# Mirror balls (Dec 10, the map builder's notes S1 and S2: "a slowly spinning mirrored disco ball structure that
# reflects light the same way a real one does", and "a disco ball prop that is just the shiny, mirrored sphere").
#   disco_ball         "building" kind: a mirror ball hanging on a chain from a motor on a ceiling plate. Its ORIGIN is
#                      the top of the ceiling plate, so a click on a ceiling hangs it there (a click on a floor sinks it:
#                      lift it up). "look" = how far it drops below the ceiling (DROPS).
#   disco_ball_stand   "building" kind: the same ball hanging from a crook on a tripod stand (origin on the floor), for
#                      a yard or a room with no ceiling. "look" = the stand's finish (STAND_LOOKS).
#   party_disco_ball   a prop (types() / make_prop()): just the ball, no eyelet, chain or motor. Possessable.
# Both structures take a piece "color": the colour of the light (white = white light, as a real one).
#
# How it reflects light: the ball is about 1,300 flat mirror tiles (each its own flat quad with its own tiny tilt,
# grout showing between them), drawn with MIRROR_SHADER: metallic, so outside it shows the sky, plus a made-up room
# (indoors a mirror has nothing to show) and glints where a tile's reflection lines up with one of a dozen imagined
# lamps, so tiles flash as the ball turns and as you move. The spots it throws round a room are ONE OmniLight3D at the
# ball's middle with a projector texture (a panorama of a few hundred small square spots, made once), turning with
# the ball: the spots sweep over the walls, floor and ceiling. Shadows on, so the spots stop at walls (the ball and
# its chain cast no shadow of their own; only the light rotates, so its shadow map is redrawn every frame: one light).
# Turning: from the WALL CLOCK (now(), as rides.gd does), so every screen shows the same angle with nothing sent.
# No particles, no instance uniforms; RandomNumberGenerator with fixed seeds; meshes and materials shared.
extends Node3D

const CP = preload("res://scripts/classic_props.gd")
const P = preload("res://scripts/kitchen_parts.gd")

const KINDS := {"disco_ball": "Disco ball (hanging, spins)", "disco_ball_stand": "Disco ball on a stand (spins)"}
const DROPS := [0.3, 0.6, 1.0, 1.6]          # chain from the motor to the ball's eyelet (m)
const DROP_LOOKS := ["Short drop (0.3 m chain)", "Medium drop (0.6 m chain)", "Long drop (1 m chain)", "Very long drop (1.6 m chain)"]
const STAND_LOOKS := ["Chrome stand", "Black stand", "Gold stand", "White stand"]
const BALL_R := 0.3          # the structures' ball (60 cm across)
const PROP_R := 0.25         # the prop's (50 cm across: a big club ball, findable)
const TILE := 0.027          # a mirror tile's pitch (m)
const PERIOD := 18.0         # seconds a turn (a real one turns 1 to 3 times a minute); 3600 / 18 is whole
const STAND_TOP := 2.85      # the crook's top
const ARM := 0.46            # how far out from the pole the stand's ball hangs (the pole stands at the origin)
const PROP_ID := "party_disco_ball"

# Set by preview tools to draw a moment of their choosing (wall-clock seconds); < 0 = the real clock.
static var preview_time := -1.0
static var _offset := 0.0
static var _synced_at := -1.0e9

static var _cache := {}
static var _mats := {}
static var _painted := {}   # the spots its light throws (kept on disk: map_cache.gd)
static var _filter_set := false

var _spin: Node3D


# Wall-clock seconds, smooth from frame to frame (the system clock read every 20 s, the steady tick in between).
static func now() -> float:
	if preview_time >= 0.0:
		return preview_time
	var tk := Time.get_ticks_usec() / 1000000.0
	if tk - _synced_at > 20.0:
		_offset = Time.get_unix_time_from_system() - tk
		_synced_at = tk
	return tk + _offset


static func looks(kind: String) -> Array:
	return STAND_LOOKS if kind == "disco_ball_stand" else DROP_LOOKS


static func size(kind: String, look := 0) -> Vector3:
	if kind == "disco_ball_stand":
		return Vector3(1.4, STAND_TOP + 0.05, 1.0)
	return Vector3(BALL_R * 2.0, _drop_top(look) + BALL_R * 2.0, BALL_R * 2.0)


# From the ceiling (y = 0) down to the top of the ball.
static func _drop_top(look: int) -> float:
	return 0.125 + float(DROPS[clampi(look, 0, DROPS.size() - 1)]) + 0.03


# ------------------------------------------------------------------ the structures

static func make(kind: String, look := 0, color := Color.WHITE) -> Node3D:
	if not KINDS.has(kind):
		kind = "disco_ball"
	look = clampi(look, 0, 3)
	var root = load("res://scripts/disco.gd").new()
	root.name = "DiscoBall"
	root.set_meta("disco", kind)
	var stand := kind == "disco_ball_stand"
	# where the ball's eyelet hangs from (the motor's shaft), and the chain's length
	var hang := Vector3(0.0, -0.125, 0.0)
	var chain := float(DROPS[look])
	if stand:
		hang = Vector3(ARM, STAND_TOP - 0.2, 0.0)
		chain = 0.08
	var centre := hang + Vector3(0.0, -chain - 0.03 - BALL_R, 0.0)
	var fixed := MeshInstance3D.new()
	fixed.name = "Fixture"
	fixed.mesh = _stand_mesh() if stand else _motor_mesh()
	fixed.material_override = _metal(look if stand else 0)
	root.add_child(fixed)
	if not stand:
		var motor := MeshInstance3D.new()
		motor.name = "Motor"
		motor.mesh = _cached("motor_can", func(): return _motor_can())
		motor.material_override = _metal(1)
		root.add_child(motor)
	var spin := Node3D.new()
	spin.name = "Spin"
	spin.position = Vector3(hang.x, 0.0, hang.z)
	root.add_child(spin)
	root._spin = spin
	var links := MeshInstance3D.new()
	links.name = "Chain"
	links.mesh = _cached("chain|%.2f" % chain, func(): return _chain(chain))
	links.material_override = _metal(0)
	links.position = Vector3(0.0, hang.y, 0.0)
	links.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # (the light is in the ball: no chain shadow)
	spin.add_child(links)
	_add_ball(spin, BALL_R, Vector3(0.0, centre.y, 0.0), color, true)
	# the spots: one light at the ball's middle, a panorama of spots projected round the room
	var l := OmniLight3D.new()
	l.name = "Spots"
	l.position = Vector3(0.0, centre.y, 0.0)
	l.light_color = Color(color.r, color.g, color.b) if not color.is_equal_approx(Color.WHITE) else Color(1.0, 0.98, 0.94)
	l.light_energy = SPOT_ENERGY
	root._spots_light = l
	l.light_specular = 0.25
	l.light_volumetric_fog_energy = 0.0
	l.omni_range = 13.0
	l.omni_attenuation = 1.2
	l.light_projector = spot_texture()
	if not _filter_set:
		# (Godot copies projector pictures into its decal atlas and mips them there: round the panorama's pole, straight
		# over the ball, it picked the smallest mip and the ceiling glowed with the average of every spot. Plain linear
		# filtering for projectors; these are the game's only ones.)
		_filter_set = true
		RenderingServer.light_projectors_set_filter(RenderingServer.LIGHT_PROJECTOR_FILTER_LINEAR)
	# (Its shadows stay on "cube", Godot's own. The other way, "dual paraboloid", is quicker to draw, but once one lamp has asked for it Godot makes two more
	# pipelines ready for everything there is from then on: a first visit to a map waited for hundreds of them, Dec 30.)
	l.shadow_enabled = true
	l.shadow_bias = 0.08
	spin.add_child(l)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	var ball_cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = BALL_R
	ball_cs.shape = sph
	ball_cs.position = centre
	body.add_child(ball_cs)
	if stand:
		var pole_cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.04
		cyl.height = STAND_TOP
		pole_cs.shape = cyl
		pole_cs.position = Vector3(0.0, STAND_TOP * 0.5, 0.0)
		body.add_child(pole_cs)
		var foot_cs := CollisionShape3D.new()
		var foot := CylinderShape3D.new()
		foot.radius = 0.42
		foot.height = 0.3
		foot_cs.shape = foot
		foot_cs.position = Vector3(0.0, 0.15, 0.0)
		body.add_child(foot_cs)
	root._pose(0.0)   # (it turns by the clock as soon as it stands somewhere: `_process`)
	return root


# A placed piece's "color" is the light's: the spots and the glints in the tiles (white = as a real one).
static func recolor(root: Node, color: Color) -> void:
	var tint := Color(color.r, color.g, color.b)
	for n in root.find_children("Spots", "OmniLight3D", true, false):
		(n as OmniLight3D).light_color = tint if not tint.is_equal_approx(Color.WHITE) else Color(1.0, 0.98, 0.94)
	for n in root.find_children("Tiles", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = mirror_material(tint, true)


func _process(_delta: float) -> void:
	_pose(now())


func _pose(t: float) -> void:
	if _spin != null:
		_spin.rotation.y = TAU * fposmod(t, PERIOD) / PERIOD
	# (in sunshine the spots were faint pale squares on the grass: half as bright by day, full from dusk, by the same
	# daylight sensor the lamps use; written only when it changes)
	var dark: float = Lamp.darkness
	if dark != _dark and _spots_light != null:
		_dark = dark
		_spots_light.light_energy = SPOT_ENERGY * (0.5 + 0.5 * clampf(dark * 2.0, 0.0, 1.0))


const Lamp = preload("res://scripts/lamp.gd")
const SPOT_ENERGY := 11.0
var _spots_light: OmniLight3D
var _dark := -1.0


# ------------------------------------------------------------------ the prop

static func types() -> Dictionary:
	return {PROP_ID: {"label": "Disco ball", "shape": "cylinder", "radius": PROP_R, "height": PROP_R * 2.0, "round": true,
			"hp": 60, "speed": 6.8, "mass": 0.9, "cat": "Party"}}


static func has(type_name: String) -> bool:
	return type_name == PROP_ID


# Just the ball, standing on its own bottom (origin at the bottom, as every prop): no eyelet, nothing to hang it by.
static func make_prop(_type_name := PROP_ID) -> Node3D:
	var root := Node3D.new()
	_add_ball(root, PROP_R, Vector3(0.0, PROP_R, 0.0), Color.WHITE, false)
	return root


# ------------------------------------------------------------------ the ball

static func _add_ball(parent: Node3D, r: float, at: Vector3, color: Color, eyelet: bool) -> void:
	var tiles := MeshInstance3D.new()
	tiles.name = "Tiles"
	tiles.mesh = _cached("tiles|%.3f" % r, func(): return _tiles(r))
	tiles.material_override = mirror_material(color, eyelet)
	tiles.position = at
	parent.add_child(tiles)
	var core := MeshInstance3D.new()
	core.name = "Core"
	core.mesh = _cached("core|%.3f|%s" % [r, eyelet], func(): return _core(r, eyelet))
	core.material_override = _grout()
	core.position = at
	parent.add_child(core)
	if eyelet:   # (the light sits inside: the ball must not shade its own spots)
		tiles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _cached(key: String, build: Callable) -> Mesh:
	if not _cache.has(key):
		_cache[key] = build.call()
	return _cache[key]


# Rows of flat square tiles from pole to pole: each row as many tiles as fit round it, every tile a flat quad lifted so
# its middle is on the sphere, shrunk to leave grout, tipped a little each way (no real ball is perfect: that is where
# the scattered glints come from). Vertex colour: r = the tile's own number (glint phase), g = its silvering.
static func _tiles(r: float) -> ArrayMesh:
	var st := CP._begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401
	var lat_max := deg_to_rad(84.0)
	var rows := maxi(8, int(round(2.0 * lat_max * r / TILE)))
	var dlat := 2.0 * lat_max / rows
	for i in rows:
		var la0 := -lat_max + dlat * i
		var la1 := la0 + dlat
		var lm := (la0 + la1) * 0.5
		var n := maxi(6, int(round(TAU * r * cos(lm) / TILE)))
		var shift := rng.randf() * TAU / n   # (rows don't line up their seams)
		for j in n:
			var lo0 := shift + TAU * j / n
			var lo1 := lo0 + TAU / n
			var c := [_sph(la0, lo0), _sph(la0, lo1), _sph(la1, lo1), _sph(la1, lo0)]
			var mid := ((c[0] + c[1] + c[2] + c[3]) as Vector3) * 0.25
			var nrm := ((c[1] - c[0]) as Vector3).cross(c[3] - c[0]).normalized()
			if nrm.dot(mid) < 0.0:
				nrm = -nrm
			# tip it a little
			var tip := Basis(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized(), deg_to_rad(rng.randf_range(0.0, 2.2)))
			var on := mid.normalized() * r   # the tile's middle, on the sphere
			var pts := []
			for k in 4:
				var off: Vector3 = (c[k] as Vector3) * r - mid * r
				off = off * 0.86   # grout
				off = off - nrm * off.dot(nrm)   # (flat)
				pts.append(on + tip * off)
			var col := Color(rng.randf(), rng.randf_range(0.82, 1.0), 0.0)
			CP._quad(st, pts[0], pts[1], pts[2], pts[3], col, tip * nrm)
	# a small round mirror over each pole (under the eyelet's collar at the top)
	for sg in [-1.0, 1.0]:
		var ring := []
		var n2 := 10
		for j in n2:
			var a := TAU * j / n2
			ring.append(Vector3(cos(a), 0.0, sin(a)) * r * cos(lat_max) * 0.9 + Vector3(0.0, sg * r * sin(lat_max) * 1.004, 0.0))
		var mid2 := Vector3(0.0, sg * r * 1.001, 0.0)
		for j in n2:
			CP._tri(st, mid2, ring[j], ring[(j + 1) % n2], Color(rng.randf(), 0.95, 0.0), Vector3(0.0, sg, 0.0))
	return CP._end(st, false)


static func _sph(lat: float, lon: float) -> Vector3:
	return Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))


# The dark ball under the tiles (the grout), and the eyelet collar on top of a hanging one.
static func _core(r: float, eyelet: bool) -> ArrayMesh:
	var st := P.begin()
	var prof := []
	var steps := 16
	for i in steps + 1:
		var a := -PI * 0.5 + PI * i / steps
		prof.append([maxf(cos(a), 0.0) * (r - 0.004), sin(a) * (r - 0.004)])
	P.lathe(st, prof, Vector3.ZERO, 32)
	if eyelet:
		# a turned collar and a ring for the chain's last link
		P.lathe(st, [[0.0, r - 0.006], [0.03, r - 0.006], [0.03, r + 0.004], [0.022, r + 0.012], [0.008, r + 0.016], [0.0, r + 0.016]], Vector3.ZERO, 16)
		_ring(st, Vector3(0.0, r + 0.027, 0.0), 0.011, 0.0028, Basis())
	return CP._end(st, true)


# ------------------------------------------------------------------ hardware

# The ceiling plate and the stem the motor hangs from (origin = the top of the plate, the ceiling's underside).
static func _motor_mesh() -> ArrayMesh:
	return _cached("motor_plate", func():
		var st := P.begin()
		P.lathe(st, [[0.0, -0.014], [0.075, -0.014], [0.08, -0.009], [0.08, 0.0], [0.0, 0.0]], Vector3.ZERO, 28)
		P.lathe(st, [[0.0, -0.05], [0.012, -0.05], [0.012, -0.013], [0.0, -0.013]], Vector3.ZERO, 12)
		# two screw heads in the plate
		for sx in [-0.05, 0.05]:
			P.lathe(st, [[0.0, -0.017], [0.007, -0.016], [0.008, -0.013], [0.0, -0.013]], Vector3(sx, 0.0, 0.0), 10)
		return CP._end(st, true))


# The motor's can: black, with cooling slots drawn as a ring of fins, and its shaft (y from -0.05 down to -0.125).
static func _motor_can() -> ArrayMesh:
	var st := P.begin()
	P.lathe(st, [[0.0, -0.116], [0.03, -0.116], [0.046, -0.108], [0.05, -0.098], [0.05, -0.062], [0.046, -0.054], [0.02, -0.05], [0.0, -0.05]], Vector3.ZERO, 28)
	for k in 12:
		var a := TAU * k / 12.0
		var o := Vector3(cos(a), 0.0, sin(a))
		CP._box(st, o * 0.0505 + Vector3(0.0, -0.08, 0.0), Vector3(0.004, 0.028, 0.006), Color(0.6, 0.6, 0.6), Basis(Vector3.UP, -a))
	P.lathe(st, [[0.0, -0.127], [0.004, -0.127], [0.004, -0.115], [0.0, -0.115]], Vector3.ZERO, 8)
	return CP._end(st, true)


# The stand: three splayed legs on a hub, a telescopic pole with a clamp, a crook at the top bending over, the motor
# hanging from its end over the pole's line (origin on the floor at the pole).
static func _stand_mesh() -> ArrayMesh:
	return _cached("stand", func():
		var st := P.begin()
		var hub := 0.42
		P.lathe(st, [[0.0, hub - 0.06], [0.03, hub - 0.06], [0.034, hub - 0.03], [0.034, hub + 0.05], [0.026, hub + 0.07], [0.0, hub + 0.07]], Vector3.ZERO, 16)
		for k in 3:
			var a := TAU * k / 3.0 + 0.5
			var o := Vector3(cos(a), 0.0, sin(a))
			var top := Vector3(0.0, hub - 0.02, 0.0) + o * 0.03
			var foot := o * 0.46 + Vector3(0.0, 0.025, 0.0)
			P.tube(st, [top, foot], 0.012, Color(0.6, 0.6, 0.6), 8)
			P.lathe(st, [[0.0, 0.0], [0.024, 0.0], [0.024, 0.02], [0.012, 0.035], [0.0, 0.035]], o * 0.46, 10)   # rubber foot
			# a brace from the leg to the pole
			P.tube(st, [foot * 0.55 + Vector3(0.0, 0.11, 0.0), Vector3(0.0, hub - 0.17, 0.0) + o * 0.012], 0.006, Color(0.6, 0.6, 0.6), 6)
		var mid := 1.55
		P.lathe(st, [[0.0, hub], [0.018, hub], [0.018, mid], [0.0, mid]], Vector3.ZERO, 14)                         # lower tube
		P.lathe(st, [[0.0, mid - 0.04], [0.026, mid - 0.04], [0.026, mid + 0.04], [0.0, mid + 0.04]], Vector3.ZERO, 14)   # clamp collar
		P.tube(st, [Vector3(0.026, mid, 0.0), Vector3(0.06, mid, 0.0)], 0.006, Color(0.6, 0.6, 0.6), 6)                  # its knob's screw
		P.lathe(st, [[0.0, -0.014], [0.014, -0.014], [0.016, 0.0], [0.014, 0.014], [0.0, 0.014]], Vector3(0.07, mid, 0.0), 10)   # knob
		# the upper tube rises and bends over in a crook, ending pointing down at x = 0 (the ball hangs under the pole's line
		# from a short arm: the pole stands off to -x)
		var cr := ARM * 0.5
		var pts := [Vector3(0.0, mid, 0.0), Vector3(0.0, STAND_TOP - cr, 0.0)]
		for k in 13:
			var a := PI * k / 12.0
			pts.append(Vector3(cr - cr * cos(a), STAND_TOP - cr + cr * sin(a), 0.0))
		pts.append(Vector3(ARM, STAND_TOP - cr - 0.06, 0.0))
		P.tube(st, pts, 0.014, Color(0.6, 0.6, 0.6), 12)
		# the motor under the crook's end (the same can as the hanging one)
		var can := Transform3D(Basis(), Vector3(ARM, STAND_TOP - 0.075, 0.0))
		P.into(st, can, func(s2: SurfaceTool):
			P.lathe(s2, [[0.0, -0.116], [0.03, -0.116], [0.046, -0.108], [0.05, -0.098], [0.05, -0.062], [0.046, -0.054], [0.02, -0.05], [0.0, -0.05]], Vector3.ZERO, 28)
			P.lathe(s2, [[0.0, -0.127], [0.004, -0.127], [0.004, -0.115], [0.0, -0.115]], Vector3.ZERO, 8))
		return CP._end(st, true))


# A chain of oval links from the shaft (y = 0) down `len` m, alternate links turned a quarter.
static func _chain(len: float) -> ArrayMesh:
	var st := CP._begin()
	var pitch := 0.024     # each link's inside length
	var n := maxi(1, int(ceil(len / pitch)))
	for i in n:
		var y := -pitch * (i + 0.5)
		var b := Basis(Vector3.UP, PI * 0.5 * (i % 2))
		_ring(st, Vector3(0.0, y, 0.0), 0.0, 0.0028, b, 0.0185, 0.0085)
	return CP._end(st, false)


# A ring of wire (round: rx = ry = r; an oval link: rx across, ry along), standing in the plane of b's y and x axes.
static func _ring(st: SurfaceTool, c: Vector3, r: float, wire: float, b: Basis, ry := -1.0, rx := -1.0) -> void:
	if ry < 0.0:
		ry = r
		rx = r
	var seg := 10
	var sides := 6
	for i in seg:
		for j in sides:
			var q := []
			for di in 2:
				for dj in 2:
					var a := TAU * (i + di) / seg
					var path := Vector3(cos(a) * rx, sin(a) * ry, 0.0)
					var tang := Vector3(-sin(a) * rx, cos(a) * ry, 0.0).normalized()
					var out := Vector3(cos(a) * ry, sin(a) * rx, 0.0).normalized()
					var w := TAU * (j + dj) / sides
					var off := out * cos(w) + Vector3(0.0, 0.0, 1.0) * sin(w)
					q.append([b * (path + off * wire) + c, b * off])
			var nrm: Vector3 = (q[0][1] + q[1][1] + q[2][1] + q[3][1]) as Vector3
			CP._quad(st, q[0][0], q[2][0], q[3][0], q[1][0], Color.WHITE, nrm)


# ------------------------------------------------------------------ materials

const MIRROR_SHADER := """
shader_type spatial;
render_mode cull_back;
// A disco ball's tiles. Each tile is flat, so its reflection points one way: the shader finds what that way would see
// in a made-up club (a dim room, a dozen lamps) and lights the tile by it. Colours as seen, turned linear at the end.
uniform vec3 light_col = vec3(1.0);   // the light's colour (sent as a Vector3: no conversion on the way)
uniform float glint = 1.0;            // how bright the flashes are
uniform float lobe = 380.0;           // how tight a glint is (the prop spinning: wide and soft, so none flashes)
uniform float twinkle = 0.0;          // slow twinkles of their own on the tiles (the prop spinning: Dec 13)
uniform float cap = 100.0;            // the most light a tile may give (the prop spinning: under the glow threshold)
varying float tile;
varying float silver;

void vertex() {
	tile = COLOR.r;
	silver = COLOR.g;
}

void fragment() {
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-vw, nw);
	// the made-up room: a dark floor, dim walls, a slightly brighter ceiling
	float room = 0.035 + 0.06 * smoothstep(-0.3, 0.9, r.y);
	// a dozen lamps round the ceiling and walls (Fibonacci directions, mostly above the ball)
	float g = 0.0;
	for (int k = 0; k < 14; k++) {
		float fk = float(k) + 0.5;
		float y = mix(-0.35, 0.95, fk / 14.0);
		float a = fk * 2.39996;
		float s = sqrt(1.0 - y * y);
		vec3 d = vec3(cos(a) * s, y, sin(a) * s);
		g += pow(max(dot(r, d), 0.0), lobe);
	}
	// each tile flickers on its own a little as it passes (silvering wears unevenly)
	g *= 0.55 + 0.45 * silver;
	vec3 lc = pow(light_col, vec3(2.2));
	ALBEDO = vec3(0.86, 0.88, 0.92) * silver;
	METALLIC = 1.0;
	ROUGHNESS = 0.07;
	SPECULAR = 0.6;
	// a tile now and then brightening and fading on its own (each over about two seconds, a few minutes apart)
	float tw = twinkle * pow(max(sin(TIME * (0.35 + 0.2 * fract(tile * 7.31)) + tile * 61.7), 0.0), 24.0);
	EMISSION = min(lc * (room * silver + g * glint * 7.0 + tw), vec3(cap));
}
"""


static func mirror_material(color: Color, structure: bool) -> ShaderMaterial:
	var key := "mirror|%s|%s" % [color.to_html(false), structure]
	if not _mats.has(key):
		var sh: Shader = _mats.get("_shader")
		if sh == null:
			sh = load("res://scripts/shader_ahead.gd").of(MIRROR_SHADER)
			_mats["_shader"] = sh
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("light_col", Vector3(color.r, color.g, color.b))
		m.set_shader_parameter("glint", 1.0 if structure else 0.7)   # (the prop: no spotlight on it, a little less)
		_mats[key] = m
	return _mats[key]


static func _grout() -> StandardMaterial3D:
	if not _mats.has("grout"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.05, 0.05, 0.055)
		m.roughness = 0.85
		m.metallic = 0.3
		m.vertex_color_use_as_albedo = false
		_mats["grout"] = m
	return _mats["grout"]


# 0 chrome, 1 black, 2 gold, 3 white (stand finishes; the motor can is always black, chains chrome)
static func _metal(i: int) -> StandardMaterial3D:
	var key := "metal%d" % i
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		match i:
			0:
				m.albedo_color = Color(0.82, 0.83, 0.86)
				m.metallic = 0.95
				m.roughness = 0.16
			1:
				m.albedo_color = Color(0.045, 0.045, 0.05)
				m.metallic = 0.4
				m.roughness = 0.45
			2:
				m.albedo_color = Color(0.95, 0.74, 0.36)
				m.metallic = 0.9
				m.roughness = 0.24
			_:
				m.albedo_color = Color(0.9, 0.9, 0.88)
				m.metallic = 0.0
				m.roughness = 0.35
		_mats[key] = m
	return _mats[key]


# The spots the light throws (made once). An omni light's projector is a panorama (equirectangular: across is all the
# way round, down is from straight up to straight down; checked on renders: square spots drawn as if it were two round
# pictures came out four times as wide as tall and bunched at the top). A few hundred small soft-edged squares, spread
# evenly over every direction but the poles, each drawn wider by its latitude so it lands square on a wall.
static func spot_texture() -> ImageTexture:
	if _painted.has("spots"):
		return _painted["spots"]
	var w := 2048
	var h := 1024
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color.BLACK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7307
	var count := 420
	var per_rad := h / PI
	for i in count:
		var y := 1.0 - 2.0 * (i + 0.5) / count      # (a Fibonacci spiral: even over the sphere)
		if absf(y) > 0.96:
			continue
		var lon := fposmod(i * 2.39996 + rng.randf_range(-0.2, 0.2), TAU)
		var lat := asin(y)
		var cx := lon / TAU * w
		var cy := (0.5 - lat / PI) * h
		var half := deg_to_rad(rng.randf_range(0.7, 1.0)) * per_rad
		var stretch := 1.0 / maxf(cos(lat), 0.25)
		var bright := rng.randf_range(0.55, 1.0)
		var turn := rng.randf_range(-0.4, 0.4)
		for py in range(int(cy - half * 1.5 - 3), int(cy + half * 1.5 + 4)):
			if py < 0 or py >= h:
				continue
			for px in range(int(cx - half * 1.5 * stretch - 3), int(cx + half * 1.5 * stretch + 4)):
				var dx := (px + 0.5 - cx) / stretch
				var dy := py + 0.5 - cy
				var ux := dx * cos(turn) - dy * sin(turn)
				var uy := dx * sin(turn) + dy * cos(turn)
				var e := maxf(absf(ux), absf(uy)) - half
				var val := clampf(0.5 - e / 1.2, 0.0, 1.0) * bright
				if val > 0.0:
					var xx := posmod(px, w)
					img.set_pixel(xx, py, Color.WHITE * maxf(img.get_pixel(xx, py).r, val))
	# (no mipmaps: at the panorama's poles the picture's across-coordinate spins, the renderer picked the smallest mip
	# there, and the ceiling over the ball glowed with the average of every spot)
	_painted["spots"] = ImageTexture.create_from_image(img)
	return _painted["spots"]


# ------------------------------------------------------------------ the prop switched on (Sara, Dec 13)
# prop_animator.gd's "disco" kind: the ball turns slowly, its tiles drawn with spin_material() (glints wide and soft and
# held under the glow threshold, slow twinkles of their own), sparkle_stars() round it, and a light with spot_texture()
# inside it. The flicker rule (Ted: the bus exhaust "will warrant an epilepsy warning"): nothing here flashes.

static func spin_material() -> ShaderMaterial:
	if not _mats.has("spin"):
		var m := mirror_material(Color.WHITE, false).duplicate() as ShaderMaterial
		m.set_shader_parameter("lobe", 40.0)
		m.set_shader_parameter("glint", 0.09)
		m.set_shader_parameter("twinkle", 0.6)
		m.set_shader_parameter("cap", 0.85)
		_mats["spin"] = m
	return _mats["spin"]


# (see make(): projector pictures are filtered plainly, or the pole of the panorama glows with every spot at once)
static func use_projector_filter() -> void:
	if not _filter_set:
		_filter_set = true
		RenderingServer.light_projectors_set_filter(RenderingServer.LIGHT_PROJECTOR_FILTER_LINEAR)


const STAR_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Soft four-pointed sparkles round a turning mirror ball: each fades in and out over about two seconds, a few seconds
// apart, and none comes near the glow threshold (no flashing: the flicker rule).
varying float fade;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float k = float(INSTANCE_ID);
	float s = sin(TIME * (0.5 + 0.07 * mod(k, 3.0)) + k * 2.39);
	fade = pow(max(s, 0.0), 3.0);
	VERTEX *= 0.6 + 0.4 * fade;
}
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float rays = max(0.0, 1.0 - d.x * 9.0 - d.y * 1.1) + max(0.0, 1.0 - d.y * 9.0 - d.x * 1.1);
	float core = 1.0 - smoothstep(0.0, 0.28, length(d));
	float v = clamp(rays * 0.8 + core, 0.0, 1.0) * fade;
	ALBEDO = vec3(1.0, 0.97, 0.9) * 0.55 * v;
	ALPHA = v;
}
"""


# A handful of sparkles just off the ball's surface (radius r round the origin), one MultiMesh moved by its shader.
static func sparkle_stars(r: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.13, 0.13)
	mm.mesh = q
	mm.instance_count = 9
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	for i in mm.instance_count:
		var y := 1.0 - 2.0 * (i + 0.5) / mm.instance_count
		var a := i * 2.39996 + rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(a) * sqrt(1.0 - y * y), y * 0.8, sin(a) * sqrt(1.0 - y * y)).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(), dir * r * 1.06))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Sparkles"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not _mats.has("stars"):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(STAR_SHADER)
		_mats["stars"] = m
	mmi.material_override = _mats["stars"]
	return mmi
