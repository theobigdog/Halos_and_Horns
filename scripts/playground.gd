# Park and playground pieces (a map builder's Creative notes, Dec 10: "Add a fountain, please.", "Add a picnic table.",
# "Add a slide, a swingset, and a jungle gym.", "Add a rope swing that can be hung from a tree.").
# Map pieces of type "building" (HollowBuildings.PLAYGROUND), placed, turned and moved in Creative like the curbs:
#   fountain       a tiered stone fountain with running water (fountain.gd)
#   picnic_table   a wooden picnic table, benches joined on, A-frame legs, carriage bolts
#   slide          a slide: a leaning ladder you can climb (a real ladder marker, ladders.gd), a roofed platform, the chute
#                  (collision: a ramp of boxes, so you walk up or down it)
#   swingset       an A-frame swingset with three belt swings on chains, swaying gently
#   jungle_gym     a climbing frame: decks stepping up 0.45 m at a time (the step-up height) to a top deck at 1.8 m, a
#                  lattice of bars round them, and its left side a ladder you can climb
#   monkey_bars    (Ted, Dec 13: "Add a set of monkey bars") a horizontal ladder overhead on two leaning end ladders
#                  you can climb (real ladder markers) or walk up (solid rungs 0.45 m apart); stand under the bars, or
#                  walk along on top of them
#   rope_swing     a plank on two ropes tied round a short branch stub, to hang under a branch of any tree: its "look"
#                  is how high the branch is (ROPE_HEIGHTS), so the rope is as long as it needs to be
# "look": the usual wear looks (Models.LOOK_NAMES, the grime overlay) on all but the rope swing. "color": paint() (the
# piece's own colour part takes it: the stone, the table's wood, the slide's plastic, the swing, gym and monkey bars'
# frames, the rope swing's plank; white = as it comes).
# Origin = bottom centre, front +z. Meshes and shapes are built once per kind/look and shared. Swings sway from the
# system clock (Sway: every screen shows the same swing at the same moment; nothing is sent, nobody pushes them).
# No particles; any randomness is a RandomNumberGenerator with a fixed seed.
extends RefCounted

const Surfaces = preload("res://scripts/surfaces.gd")
const WoodGrain = preload("res://scripts/wood_grain.gd")

const KINDS := {
	"fountain": "Fountain (tiered stone)",
	"picnic_table": "Picnic table",
	"slide": "Playground slide",
	"swingset": "Swingset",
	"jungle_gym": "Jungle gym (climbing frame)",
	"rope_swing": "Rope swing (hang it under a branch)",
	"monkey_bars": "Monkey bars",
}
const SIZES := {
	"fountain": Vector3(4.84, 3.05, 4.84),
	"picnic_table": Vector3(2.0, 0.78, 1.6),
	"slide": Vector3(1.36, 3.85, 4.4),
	"swingset": Vector3(3.9, 2.62, 2.1),
	"jungle_gym": Vector3(3.68, 2.76, 2.48),
	"rope_swing": Vector3(1.1, 2.6, 0.3),
	"monkey_bars": Vector3(4.3, 2.3, 2.16),
}
# The rope swing's looks: how high the branch is (m, the middle of the stub). The seat stays 0.53 m off the ground.
const ROPE_HEIGHTS := [2.5, 3.0, 3.5, 4.0, 4.5, 5.0, 6.0, 7.0]

# Parts: name -> [material, its own colour, takes the piece's "color"]. Paint and plastic take the colour as it is;
# stone and wood are multiplied by it (a stain), so their grain and veins still show.
const PARTS := {
	"stone": ["stone", Color.WHITE, true],
	"table": ["wood", Color.WHITE, true],
	"deck": ["wood", Color.WHITE, false],
	"plank": ["wood", Color.WHITE, true],
	"swing_frame": ["paint", Color(0.17, 0.45, 0.3), true],
	"gym_frame": ["paint", Color(0.14, 0.34, 0.7), true],
	"bars_frame": ["paint", Color(0.8, 0.22, 0.13), true],
	"rungs": ["paint", Color(0.97, 0.75, 0.15), false],
	"slide_frame": ["paint", Color(0.16, 0.42, 0.28), false],
	"chute": ["plastic", Color(0.97, 0.7, 0.1), true],
	"panel": ["plastic", Color(0.85, 0.19, 0.13), true],
	"caps": ["plastic", Color(0.98, 0.79, 0.14), false],
	"steel": ["steel", Color.WHITE, false],
	"rubber": ["rubber", Color.WHITE, false],
	"chain": ["chain", Color.WHITE, false],
	"rope": ["rope", Color.WHITE, false],
	"bark": ["bark", Color.WHITE, false],
}

static var _cache := {}
static var _mats := {}
static var _shaders := {}
static var _models: GDScript
static var _fountain: GDScript
static var _fountains: GDScript


static func _fs() -> GDScript:
	if _fountains == null:
		_fountains = load("res://scripts/fountains.gd")
	return _fountains


static func size(kind: String, look := 0) -> Vector3:
	if kind.begins_with("fountain_"):
		return _fs().size(kind)   # (the nine fountains, fountains.gd)
	if kind == "rope_swing":
		return Vector3(1.1, _branch_y(look) + 0.1, 0.3)
	return SIZES.get(kind, Vector3.ONE)


static func _branch_y(look: int) -> float:
	return ROPE_HEIGHTS[clampi(look, 0, ROPE_HEIGHTS.size() - 1)]


static func looks(kind: String) -> Array:
	if kind == "rope_swing":
		return ROPE_HEIGHTS.map(func(h: float) -> String: return "Branch at %s m" % str(h))
	return _m().LOOK_NAMES


static func _m() -> GDScript:
	if _models == null:
		_models = load("res://scripts/models.gd")
	return _models


# The fountain flowing or off (a piece's "dry": true; fountain.gd set_flowing). Other kinds: nothing.
static func set_flowing(root: Node, on: bool) -> void:
	if root != null and root.name == "Fountain":
		if _fountain == null:
			_fountain = load("res://scripts/fountain.gd")
		_fountain.set_flowing(root, on)
	elif root != null and root.has_meta("fountains"):
		_fs().set_flowing(root, on)


static func make(kind: String, look := 0) -> Node3D:
	if kind.begins_with("fountain_"):   # (Ted, Dec 10: nine more fountains, fountains.gd)
		var ff: Node3D = _fs().make(kind, look)
		_m()._add_grime(ff, clampi(look, 0, 7))
		return ff
	if not KINDS.has(kind):
		kind = "picnic_table"
	if kind == "fountain":
		if _fountain == null:
			_fountain = load("res://scripts/fountain.gd")
		var f: Node3D = _fountain.make(look)
		_m()._add_grime(f, clampi(look, 0, 7))
		return f
	var key := "%s|%d" % [kind, look if kind == "rope_swing" else 0]
	if not _cache.has(key):
		var k := Kit.new()
		match kind:
			"picnic_table": _picnic(k)
			"slide": _slide(k)
			"swingset": _swingset(k)
			"jungle_gym": _jungle_gym(k)
			"monkey_bars": _monkey_bars(k)
			"rope_swing": _rope_swing(k, _branch_y(look))
		_cache[key] = k.done()
	var b: Dictionary = _cache[key]
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	for e: Array in b["parts"]:
		root.add_child(_mesh_node(e[0], e[1]))
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in b["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	if not b["swings"].is_empty():
		var sway := Sway.new()
		sway.name = "Sway"
		root.add_child(sway)
		for sw: Array in b["swings"]:   # [where it hangs from, amplitude, phase, period, [[part, mesh], ...]]
			var pivot := Node3D.new()
			pivot.name = "Swing%d" % sway.get_child_count()
			pivot.position = sw[0]
			sway.add_child(pivot)
			for e: Array in sw[4]:
				pivot.add_child(_mesh_node(e[0], e[1]))
			sway.pivots.append([pivot, float(sw[1]), float(sw[2]), float(sw[3])])
	for l: Array in b["ladders"]:   # [where, yaw, base, top, half width, stand, exits]
		var mk := Marker3D.new()
		mk.name = "Ladder"
		mk.position = l[0]
		mk.rotation.y = l[1]
		mk.set_meta("ladder", {"base": l[2], "top": l[3], "half_w": l[4], "stand": l[5], "two": false, "exits": l[6]})
		mk.add_to_group("ladder")
		root.add_child(mk)
	if kind != "rope_swing":
		_m()._add_grime(root, clampi(look, 0, 7))
	return root


static func _mesh_node(part: String, mesh: Mesh) -> MeshInstance3D:
	var d: Array = PARTS[part]
	var mi := MeshInstance3D.new()
	mi.name = part.to_pascal_case()
	mi.mesh = mesh
	mi.material_override = mat(d[0], d[1])
	mi.set_meta("mat", d[0])
	if d[2]:
		mi.set_meta("paint", d[1])
	if d[0] == "chain":
		mi.set_meta("no_grime", true)   # (an alpha-cut card: the grime overlay would draw its whole square)
	return mi


# A piece in a chosen colour (Creative's "color"): its own colour part takes it (white = as it comes). Also the
# fountain's stone (fountain.gd marks its stone the same way).
static func paint(node: Node, color: Color) -> void:
	for c in node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if not mi.has_meta("paint"):
			continue
		var key := str(mi.get_meta("mat"))
		var own: Color = mi.get_meta("paint")
		var col := own
		if not color.is_equal_approx(Color.WHITE):
			col = color if key in ["paint", "plastic"] else Color(own.r * color.r, own.g * color.g, own.b * color.b)
		# (the nine fountains' stone has its own shader: fountains.gd mat(), its mode in "fmode")
		mi.material_override = _fs().mat(int(mi.get_meta("fmode")), col) if mi.has_meta("fmode") else mat(key, col)


# ---------------------------------------------------------------- materials

static func mat(key: String, col := Color.WHITE) -> Material:
	var id := "%s|%s" % [key, col.to_html(false)]
	if _mats.has(id):
		return _mats[id]
	var m: Material
	match key:
		"wood", "rope", "bark", "chain":
			var sm := ShaderMaterial.new()
			sm.shader = _shader(key)
			sm.set_shader_parameter("tint", Vector3(col.r, col.g, col.b))
			m = sm
		_:
			var s := StandardMaterial3D.new()
			s.vertex_color_use_as_albedo = true
			s.vertex_color_is_srgb = true
			match key:
				"stone":
					Surfaces.apply(s, "ground")   # (cast stone: soft mottling, not the cellular cobbles)
					s.roughness = 0.9
				"paint":
					Surfaces.apply(s, "glossy")
					s.roughness = 0.36
					s.metallic = 0.25
					s.clearcoat_enabled = true
					s.clearcoat_roughness = 0.25
				"plastic":
					Surfaces.apply(s, "glossy")
					s.roughness = 0.5
					s.metallic = 0.0
				"steel":
					Surfaces.apply(s, "metal")
					s.roughness = 0.42
					s.metallic = 0.7
				"rubber":
					Surfaces.apply(s, "leather")
					s.roughness = 0.82
			s.albedo_color = col
			m = s
	_mats[id] = m
	return m


static func _shader(key: String) -> Shader:
	if not _shaders.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of({"wood": WOOD_SHADER, "rope": ROPE_SHADER, "bark": BARK_SHADER, "chain": CHAIN_SHADER}[key])
		_shaders[key] = sh
	return _shaders[key]


const _BUMP := """
void bump(float height, inout vec3 normal, vec3 vertex) {
	vec3 dpx = dFdx(vertex);
	vec3 dpy = dFdy(vertex);
	vec3 r1 = cross(dpy, normal);
	vec3 r2 = cross(normal, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	normal = normalize(abs(det) * normal - grad);
}
float ih(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ih(i), ih(i + vec2(1.0, 0.0)), f.x), mix(ih(i + vec2(0.0, 1.0)), ih(i + vec2(1.0, 1.0)), f.x), f.y);
}
"""

# Boards: the game's one wood grain (wood_grain.gd), run along each board (UV: x along it, y across, in metres, each
# board starting somewhere of its own). Colours come in as seen and are turned linear once.
const WOOD_SHADER := """
shader_type spatial;
uniform vec3 tint = vec3(1.0);
uniform float wood_age = 0.45;
""" + WoodGrain.GLSL + _BUMP + """
void fragment() {
	vec3 g = wood_grain(UV, wood_age);
	vec3 col = COLOR.rgb * tint * g.x;
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = g.z;
	vec3 n = NORMAL;
	bump(g.y, n, VERTEX);
	NORMAL = n;
}
"""

# Rope: three strands twisted round it, fibres along them (UV: x round it 0..1, y along it in metres).
const ROPE_SHADER := """
shader_type spatial;
uniform vec3 tint = vec3(1.0);
""" + _BUMP + """
void fragment() {
	float s = fract(UV.x * 3.0 + UV.y / 0.05);
	float strand = sin(s * 3.14159);
	float fibre = vn(vec2(UV.x * 60.0 + UV.y * 20.0, UV.y * 400.0 - UV.x * 30.0));
	float shade = mix(0.45, 1.0, pow(max(strand, 0.0), 0.6)) * (0.82 + 0.25 * fibre);
	vec3 col = COLOR.rgb * tint * shade;
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.95;
	vec3 n = NORMAL;
	bump(strand * 0.004 + fibre * 0.0005, n, VERTEX);
	NORMAL = n;
}
"""

# Bark: furrows running along the branch, plates between them, lichen here and there (UV: x round it 0..1, y along
# it in metres). A sawn end (UV.y < -0.5; UV.x its radius 0..1) shows rings.
const BARK_SHADER := """
shader_type spatial;
uniform vec3 tint = vec3(1.0);
""" + _BUMP + """
void fragment() {
	vec3 col;
	float h;
	if (UV.y < -0.5) {
		float r = UV.x;
		float ring = 0.5 + 0.5 * sin(r * 70.0 + vn(vec2(r * 9.0, 2.0)) * 4.0);
		col = mix(vec3(0.78, 0.64, 0.45), vec3(0.62, 0.47, 0.3), ring * 0.6) * (r > 0.9 ? 0.55 : 1.0);
		h = ring * 0.0006;
	} else {
		float a = UV.x * 9.0;
		float furrow = vn(vec2(a + vn(vec2(UV.y * 3.0, a)) * 1.5, UV.y * 2.2));
		float plate = smoothstep(0.3, 0.55, furrow);
		float lichen = smoothstep(0.72, 0.8, vn(vec2(UV.x * 5.0 + 7.0, UV.y * 4.0)));
		col = COLOR.rgb * mix(0.42, 1.08, plate) * (0.9 + 0.2 * vn(vec2(UV.x * 40.0, UV.y * 30.0)));
		col = mix(col, vec3(0.55, 0.6, 0.4), lichen * 0.6);
		h = plate * 0.006;
	}
	ALBEDO = pow(max(col * tint, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.92;
	vec3 n = NORMAL;
	bump(h, n, VERTEX);
	NORMAL = n;
}
"""

# Chain, drawn on two crossed cards: each card shows every other link face-on (an O) and the ones between edge-on
# (a bar), the other card the other way round, so from any side it reads as links. Cut out (alpha scissor),
# both sides drawn. UV: x across the card (0..1 on the first card, 2..3 on the second), y down it in metres.
const CHAIN_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint = vec3(1.0);
const float PITCH = 0.052;
float link(vec2 p, float face) {
	// p: across (m, 0 in the middle), along (m, 0 at this link's middle). A link is a stadium 0.03 wide, 0.07 long,
	// its wire 0.008 thick; edge-on it is a bar the wire's width.
	if (face > 0.5) {
		vec2 q = vec2(abs(p.x), max(abs(p.y) - 0.02, 0.0));
		float d = abs(length(q) - 0.0115);
		return 1.0 - smoothstep(0.0035, 0.0045, d);
	}
	return (1.0 - smoothstep(0.0035, 0.0045, abs(p.x))) * (1.0 - smoothstep(0.033, 0.036, abs(p.y)));
}
void fragment() {
	float card = step(1.5, UV.x);
	float u = (UV.x - card * 2.0 - 0.5) * 0.04;
	float i = floor(UV.y / PITCH);
	float best = 0.0;
	float shade = 0.0;
	for (int k = -1; k <= 1; k++) {
		float j = i + float(k);
		float face = mod(j + card, 2.0);
		float m = link(vec2(u, UV.y - (j + 0.5) * PITCH), face);
		if (m > best) {
			best = m;
			shade = face;
		}
	}
	vec3 col = vec3(0.62, 0.63, 0.65) * tint * (0.75 + 0.25 * shade);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	METALLIC = 0.85;
	ROUGHNESS = 0.38;
	ALPHA = best;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
"""


# ---------------------------------------------------------------- the kit

# One builder: a SurfaceTool per part (PARTS), collision shapes, swings and ladders. Every vertex gets a colour and a
# UV (boards: grain coordinates; tubes: round and along), and faces are wound as Godot draws them (clockwise from
# the front). Smoothing: each flat face is its own group (crisp edges, bevels that catch the light), a tube or a
# turned band is one group.
class Kit:
	var sts := {}
	var shapes := []
	var swings := []
	var ladders := []
	var group := 0
	# the grain frame for boards: on = UVs from it (x along the board, y across), else from `uv_at`
	var grain_on := false
	var g_c := Vector3.ZERO
	var g_l := Vector3.RIGHT
	var g_off := Vector2.ZERO

	func st(part: String) -> SurfaceTool:
		if not sts.has(part):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			sts[part] = s
		return sts[part]

	func grp(s: SurfaceTool) -> void:
		group += 1
		s.set_smooth_group(group)

	func done() -> Dictionary:
		var parts := []
		for p in sts:
			var s: SurfaceTool = sts[p]
			s.generate_normals()
			s.index()
			parts.append([p, s.commit()])
		return {"parts": parts, "shapes": shapes, "swings": swings, "ladders": ladders}

	# Commit the parts made so far into a list (for a swing: its own meshes) and start afresh.
	func take() -> Array:
		var out: Array = done()["parts"]
		sts = {}
		return out

	func box_shape(c: Vector3, s: Vector3, bas := Basis()) -> void:
		var b := BoxShape3D.new()
		b.size = s
		shapes.append([b, Transform3D(bas, c)])

	func cyl_shape(c: Vector3, r: float, h: float) -> void:
		var cy := CylinderShape3D.new()
		cy.radius = r
		cy.height = h
		shapes.append([cy, Transform3D(Basis(), c)])

	func _uv(p: Vector3, out: Vector3) -> Vector2:
		if not grain_on:
			return Vector2.ZERO
		var across := out.cross(g_l)
		if across.length() < 0.2:   # (an end: the grain seen end-on)
			across = g_l.cross(Vector3.UP if absf(g_l.y) < 0.9 else Vector3.RIGHT)
		across = across.normalized()
		var d := p - g_c
		return Vector2(d.dot(g_l), d.dot(across)) + g_off

	func tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3, ua = null, ub = null, uc = null) -> void:
		var uva: Vector2 = ua if ua != null else (_uv(a, out) if grain_on else Vector2.ZERO)
		var uvb: Vector2 = ub if ub != null else (_uv(b, out) if grain_on else Vector2.ZERO)
		var uvc: Vector2 = uc if uc != null else (_uv(c, out) if grain_on else Vector2.ZERO)
		if (b - a).cross(c - a).dot(out) > 0.0:
			var t := b
			b = c
			c = t
			var tu := uvb
			uvb = uvc
			uvc = tu
		s.set_color(col)
		s.set_uv(uva)
		s.add_vertex(a)
		s.set_uv(uvb)
		s.add_vertex(b)
		s.set_uv(uvc)
		s.add_vertex(c)

	func quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3, ua = null, ub = null, uc = null, ud = null) -> void:
		tri(s, a, b, c, col, out, ua, ub, uc)
		tri(s, a, c, d, col, out, ua, uc, ud)

	# A box with chamfered edges and corners (centre, full size, chamfer), turned by bas: 44 triangles.
	func cbox(s: SurfaceTool, c: Vector3, sz: Vector3, ch: float, col: Color, bas := Basis()) -> void:
		var ax: Array[Vector3] = [bas.x.normalized(), bas.y.normalized(), bas.z.normalized()]
		var h := sz * 0.5
		ch = minf(ch, minf(h.x, minf(h.y, h.z)) * 0.9)
		var at := func(v: Vector3) -> Vector3:
			return c + ax[0] * v.x + ax[1] * v.y + ax[2] * v.z
		for i in 3:
			var j := (i + 1) % 3
			var k := (i + 2) % 3
			for sg: float in [-1.0, 1.0]:
				var pts := []
				for ab: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var v := Vector3.ZERO
					v[i] = sg * h[i]
					v[j] = ab.x * (h[j] - ch)
					v[k] = ab.y * (h[k] - ch)
					pts.append(at.call(v))
				grp(s)
				quad(s, pts[0], pts[1], pts[2], pts[3], col, ax[i] * sg)
		for k in 3:
			var i := (k + 1) % 3
			var j := (k + 2) % 3
			for si: float in [-1.0, 1.0]:
				for sj: float in [-1.0, 1.0]:
					var pts := []
					for e: Array in [[h[i], h[j] - ch, -1.0], [h[i], h[j] - ch, 1.0], [h[i] - ch, h[j], 1.0], [h[i] - ch, h[j], -1.0]]:
						var v := Vector3.ZERO
						v[i] = si * float(e[0])
						v[j] = sj * float(e[1])
						v[k] = float(e[2]) * (h[k] - ch)
						pts.append(at.call(v))
					grp(s)
					quad(s, pts[0], pts[1], pts[2], pts[3], col, ax[i] * si + ax[j] * sj)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				for sz2: float in [-1.0, 1.0]:
					var sgn := Vector3(sx, sy, sz2)
					var pts := []
					for i in 3:
						var v := Vector3(sx * h.x, sy * h.y, sz2 * h.z)
						for j in 3:
							if j != i:
								v[j] -= sgn[j] * ch
						pts.append(at.call(v))
					grp(s)
					tri(s, pts[0], pts[1], pts[2], col, ax[0] * sx + ax[1] * sy + ax[2] * sz2)

	# A board: a chamfered box whose wood grain runs along its longest side, starting somewhere of its own.
	func board(s: SurfaceTool, c: Vector3, sz: Vector3, col: Color, bas := Basis(), ch := 0.008) -> void:
		var axes := [bas.x.normalized(), bas.y.normalized(), bas.z.normalized()]
		var li := 0
		for i in 3:
			if sz[i] > sz[li]:
				li = i
		grain_on = true
		g_c = c
		g_l = axes[li]
		var hsh := absf(sin(c.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453)
		g_off = Vector2(fmod(hsh, 1.0) * 40.0, fmod(hsh * 7.13, 1.0) * 3.0)
		cbox(s, c, sz, ch, col, bas)
		grain_on = false

	# A round bar along pts (bends where the points bend), radius r, n sides, ends capped flat; UV round and along.
	func tube(s: SurfaceTool, pts: Array, r: float, col: Color, n := 10, caps := true, closed := false) -> void:
		var rings := []
		var side := Vector3.ZERO
		var m := pts.size()
		var along := 0.0
		var lens := []
		for i in m:
			var t: Vector3
			if closed:
				t = ((pts[(i + 1) % m] as Vector3) - (pts[(i - 1 + m) % m] as Vector3)).normalized()
			elif i == 0:
				t = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
			elif i == m - 1:
				t = ((pts[i] as Vector3) - (pts[i - 1] as Vector3)).normalized()
			else:
				t = ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
			if i == 0:
				side = t.cross(Vector3.UP if absf(t.y) < 0.95 else Vector3.RIGHT).normalized()
			else:
				side = (side - t * side.dot(t)).normalized()
				along += (pts[i] as Vector3).distance_to(pts[i - 1])
			var up := t.cross(side)
			var ring := []
			for j in n + 1:
				var a := TAU * j / n
				ring.append((pts[i] as Vector3) + (side * cos(a) + up * sin(a)) * r)
			rings.append(ring)
			lens.append(along)
		grp(s)
		var segs := m if closed else m - 1
		for i in segs:
			var i1 := (i + 1) % m
			var l1: float = lens[i1] if i1 > 0 else float(lens[m - 1]) + (pts[m - 1] as Vector3).distance_to(pts[0])
			for j in n:
				var a: Vector3 = rings[i][j]
				var b: Vector3 = rings[i1][j]
				var c: Vector3 = rings[i1][j + 1]
				var d: Vector3 = rings[i][j + 1]
				var mid := ((pts[i] as Vector3) + (pts[i1] as Vector3)) * 0.5
				quad(s, a, b, c, d, col, (a + c) * 0.5 - mid, Vector2(float(j) / n, lens[i]), Vector2(float(j) / n, l1),
						Vector2(float(j + 1) / n, l1), Vector2(float(j + 1) / n, lens[i]))
		if caps and not closed:
			for e in [0, m - 1]:
				var t2: Vector3 = ((pts[1] as Vector3) - (pts[0] as Vector3)) if e == 0 else ((pts[m - 1] as Vector3) - (pts[m - 2] as Vector3))
				var out := -t2 if e == 0 else t2
				grp(s)
				for j in n:
					var a: Vector3 = rings[e][j]
					var b: Vector3 = rings[e][j + 1]
					tri(s, pts[e], a, b, col, out, Vector2(0.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, -1.0))

	func bar(s: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, n := 10, caps := true) -> void:
		tube(s, [a, b], r, col, n, caps)

	# Turned round the axis `ax` (default up) at `at`: prof = [[radius, height, colour?, crisp?], ...]; a point marked
	# crisp starts a new smoothing group (a sharp edge in a moulding). Faces point away from the axis on the way up.
	# `wave(angle) -> float` (optional) pushes the radius out by radius * amp * wave, amp the profile point's 5th value.
	func lathe(s: SurfaceTool, prof: Array, n: int, at := Vector3.ZERO, wave := Callable(), bas := Basis()) -> void:
		var col := Color.WHITE
		grp(s)
		var ring := func(p: Array, a: float) -> Vector3:
			var r: float = p[0]
			if wave.is_valid() and p.size() > 4:
				r *= 1.0 + float(p[4]) * float(wave.call(a))
			return at + bas * Vector3(cos(a) * r, float(p[1]), sin(a) * r)
		var along := 0.0
		for i in prof.size() - 1:
			var p0: Array = prof[i]
			var p1: Array = prof[i + 1]
			if p0.size() > 2 and p0[2] != null:
				col = p0[2]
			if p0.size() > 3 and p0[3] and i > 0:
				grp(s)
			var dl := Vector2(float(p1[0]) - float(p0[0]), float(p1[1]) - float(p0[1])).length()
			for j in n:
				var a0 := TAU * j / n
				var a1 := TAU * (j + 1) / n
				var am := (a0 + a1) * 0.5
				var v00: Vector3 = ring.call(p0, a0)
				var v01: Vector3 = ring.call(p0, a1)
				var v10: Vector3 = ring.call(p1, a0)
				var v11: Vector3 = ring.call(p1, a1)
				var out := bas * (Vector3(cos(am), 0.0, sin(am)) * (float(p1[1]) - float(p0[1])) - Vector3.UP * (float(p1[0]) - float(p0[0])))
				if out.length() < 0.000001:
					continue
				var u0 := Vector2(float(j) / n, along)
				var u1 := Vector2(float(j + 1) / n, along)
				var u2 := Vector2(float(j + 1) / n, along + dl)
				var u3 := Vector2(float(j) / n, along + dl)
				if float(p0[0]) < 0.00001:
					tri(s, v00, v10, v11, col, out, u0, u3, u2)
				elif float(p1[0]) < 0.00001:
					tri(s, v00, v10, v01, col, out, u0, u3, u1)
				else:
					quad(s, v00, v10, v11, v01, col, out, u0, u3, u2, u1)
			along += dl

	# A lump (an ellipsoid at c, half-sizes r); `lump` roughens it (fixed-seed noise from its place).
	func blob(s: SurfaceTool, c: Vector3, r: Vector3, col: Color, lat := 6, lon := 10, lump := 0.0) -> void:
		grp(s)
		var pt := func(i: int, j: int) -> Vector3:
			var t := PI * i / lat
			var a := TAU * j / lon
			var k := 1.0 + lump * sin(a * 3.0 + t * 2.0 + c.x * 17.0) * sin(t)
			return c + Vector3(cos(a) * sin(t) * r.x * k, -cos(t) * r.y, sin(a) * sin(t) * r.z * k)
		for i in lat:
			for j in lon:
				var v00: Vector3 = pt.call(i, j)
				var v01: Vector3 = pt.call(i, j + 1)
				var v10: Vector3 = pt.call(i + 1, j)
				var v11: Vector3 = pt.call(i + 1, j + 1)
				var out := (v00 + v11) * 0.5 - c
				if i == 0:
					tri(s, v00, v10, v11, col, out)
				elif i == lat - 1:
					tri(s, v00, v10, v01, col, out)
				else:
					quad(s, v00, v10, v11, v01, col, out)

	# A ring of round bar (a torus) round `axis` through c: big radius R, bar radius r.
	func torus(s: SurfaceTool, c: Vector3, axis: Vector3, big: float, r: float, col: Color, nb := 12, nr := 6) -> void:
		axis = axis.normalized()
		var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
		var v := axis.cross(u)
		grp(s)
		for i in nb:
			for j in nr:
				var pts := []
				for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var a := TAU * (i + e.x) / nb
					var b := TAU * (j + e.y) / nr
					var radial := u * cos(a) + v * sin(a)
					pts.append(c + radial * (big + r * cos(b)) + axis * r * sin(b))
				var am := TAU * (i + 0.5) / nb
				var cm: Vector3 = c + (u * cos(am) + v * sin(am)) * big
				quad(s, pts[0], pts[1], pts[2], pts[3], col, (pts[0] + pts[2]) * 0.5 - cm)

	# A profile swept along a path: prof = Vector2s round its outline (counter-clockwise, x to the path's side, y up
	# from it), path = Vector3s, ups = the up at each; the two ends closed flat. `crisp` = indices of outline edges
	# that start a new smoothing group.
	func sweep(s: SurfaceTool, prof: Array, path: Array, ups: Array, col: Color, caps := true) -> void:
		var rings := []
		var frames := []
		for i in path.size():
			var t: Vector3 = ((path[mini(i + 1, path.size() - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
			var up: Vector3 = ups[i]
			var side := up.cross(t).normalized()
			up = t.cross(side).normalized()
			frames.append([side, up, t])
			var ring := []
			for p: Vector2 in prof:
				ring.append((path[i] as Vector3) + side * p.x + up * p.y)
			rings.append(ring)
		var np := prof.size()
		for k in np:
			var k1 := (k + 1) % np
			var e: Vector2 = (prof[k1] as Vector2) - (prof[k] as Vector2)
			var n2 := Vector2(e.y, -e.x).normalized()
			grp(s)
			for i in path.size() - 1:
				var f: Array = frames[i]
				var out: Vector3 = (f[0] as Vector3) * n2.x + (f[1] as Vector3) * n2.y
				quad(s, rings[i][k], rings[i + 1][k], rings[i + 1][k1], rings[i][k1], col, out)
		if caps:
			var idx := Geometry2D.triangulate_polygon(PackedVector2Array(prof))
			for e in [0, path.size() - 1]:
				var f: Array = frames[e]
				var out: Vector3 = -(f[2] as Vector3) if e == 0 else f[2]
				grp(s)
				for t in range(0, idx.size(), 3):
					tri(s, rings[e][idx[t]], rings[e][idx[t + 1]], rings[e][idx[t + 2]], col, out)


# ---------------------------------------------------------------- the swing's sway

# Every swing hanging from this piece: pivots = [[node, amplitude (rad), phase, period (s)], ...]. Angles come from
# the system clock (like the traffic lights and the day cycle), so every screen agrees; a piece's own phase comes
# from where it stands, so two swingsets don't move in step. Periods divide an hour exactly, so the hour wrap is seamless.
class Sway extends Node3D:
	var pivots := []
	var _phase := 0.0

	func _ready() -> void:
		var p := global_position.snapped(Vector3.ONE * 0.25)
		_phase = fposmod(p.x * 1.37 + p.z * 2.11 + p.y * 0.71 + global_rotation.y * 3.3, TAU)
		_process(0.0)

	func _process(_delta: float) -> void:
		if not is_visible_in_tree():
			return
		var t := fposmod(Time.get_unix_time_from_system(), 3600.0)
		for e: Array in pivots:
			var period: float = e[3]
			var ph: float = float(e[2]) + _phase
			var amp: float = float(e[1]) * (0.7 + 0.3 * sin(TAU * t / 40.0 + ph * 0.7))   # (breezes come and go)
			(e[0] as Node3D).rotation.x = amp * sin(TAU * t / period + ph)


# A swing's period (2 pi root(L / g)), nudged so a whole number of them fit in an hour.
static func _period(length: float) -> float:
	var p := TAU * sqrt(length / 9.8)
	return 3600.0 / roundf(3600.0 / p)


# ---------------------------------------------------------------- picnic table

# 2 m long; top 0.78 m high, five boards; a bench along each side at 0.46 m on its own beam; two A-frames of
# crossed legs bolted to the beams and to cleats under the top; a brace from each beam's middle up to a cleat under
# the middle of the top. Carriage bolts at every joint.
static func _picnic(k: Kit) -> void:
	var s := k.st("table")
	var st := k.st("steel")
	var rng := RandomNumberGenerator.new()
	rng.seed = 6810
	var wood := Color(0.66, 0.46, 0.29)
	var board_col := func() -> Color:
		return wood.darkened(rng.randf_range(-0.06, 0.08)).lerp(Color(0.6, 0.5, 0.38), rng.randf_range(0.0, 0.15))
	# the top
	for i in 5:
		var z := -0.296 + i * 0.148
		k.board(s, Vector3(0, 0.7575, z), Vector3(2.0, 0.045, 0.14), board_col.call())
	# the benches
	for side: float in [-1.0, 1.0]:
		for i in 2:
			k.board(s, Vector3(0, 0.4375, side * (0.5775 + i * 0.13)), Vector3(2.0, 0.045, 0.12), board_col.call())
	for ex: float in [-0.62, 0.62]:
		var sx := signf(ex)
		# cleat under the top, beam under the benches
		k.board(s, Vector3(ex, 0.69, 0), Vector3(0.045, 0.09, 0.7), board_col.call())
		k.board(s, Vector3(ex, 0.37, 0), Vector3(0.045, 0.09, 1.58), board_col.call())
		# the A: two legs, outside the cleat and the beam, from the ground under the bench to under the top
		for side: float in [-1.0, 1.0]:
			var foot := Vector3(ex + sx * 0.045, 0.0, side * 0.76)
			var top := Vector3(ex + sx * 0.045, 0.735, side * 0.1)
			var d := (top - foot).normalized()
			var bas := Basis(Vector3.RIGHT, d, Vector3.RIGHT.cross(d))
			var len := foot.distance_to(top)
			k.board(s, (foot + top) * 0.5, Vector3(0.045, len, 0.14), board_col.call(), bas)
			k.box_shape((foot + top) * 0.5, Vector3(0.045, len, 0.14), bas)
			# carriage bolts: where the leg crosses the beam and the cleat (domed heads on the outside, nuts inside)
			for y: float in [0.37, 0.69]:
				var z := lerpf(foot.z, top.z, y / 0.735)
				for dz: float in [-0.035, 0.035]:
					_bolt(k, st, Vector3(ex + sx * 0.0675, y + dz * 0.6, z + dz), Vector3(sx, 0, 0))
					_nut(k, st, Vector3(ex - sx * 0.0225, y + dz * 0.6, z + dz), Vector3(-sx, 0, 0))
		# the brace, from the beam's middle up to the middle cleat
		var b0 := Vector3(ex * 0.97, 0.33, 0.0)
		var b1 := Vector3(sx * 0.06, 0.66, 0.0)
		var bd := (b1 - b0).normalized()
		k.board(s, (b0 + b1) * 0.5, Vector3(b0.distance_to(b1), 0.07, 0.04), board_col.call(), Basis(bd, Vector3.FORWARD.cross(bd), Vector3.FORWARD))
	k.board(s, Vector3(0, 0.69, 0), Vector3(0.09, 0.045, 0.7), board_col.call())
	# what you bump into: the top, the benches (the legs went in above)
	k.box_shape(Vector3(0, 0.7575, 0), Vector3(2.0, 0.045, 0.74))
	for side: float in [-1.0, 1.0]:
		k.box_shape(Vector3(0, 0.4375, side * 0.6425), Vector3(2.0, 0.045, 0.25))


static func _bolt(k: Kit, s: SurfaceTool, at: Vector3, out: Vector3) -> void:
	var bas := Basis(out.cross(Vector3.UP).normalized() if absf(out.y) < 0.9 else Vector3.RIGHT, out, Vector3.ZERO)
	bas.z = bas.x.cross(bas.y)
	var c := Color(0.42, 0.42, 0.42)
	k.lathe(s, [[0.0105, 0.0, c], [0.0105, 0.002], [0.009, 0.006], [0.005, 0.0095], [0.0, 0.0105]], 8, at, Callable(), bas)


static func _nut(k: Kit, s: SurfaceTool, at: Vector3, out: Vector3) -> void:
	var bas := Basis(out.cross(Vector3.UP).normalized() if absf(out.y) < 0.9 else Vector3.RIGHT, out, Vector3.ZERO)
	bas.z = bas.x.cross(bas.y)
	var c := Color(0.38, 0.38, 0.39)
	k.lathe(s, [[0.011, 0.0, c], [0.011, 0.008, null, true], [0.006, 0.008, null, true], [0.006, 0.014], [0.0, 0.014]], 6, at, Callable(), bas)


# ---------------------------------------------------------------- slide

const SL_DECK := 1.6       # the platform's top
const SL_BACK := -1.4      # its back edge (z)
const SL_FRONT := -0.4     # its front edge, where the chute starts
const SL_HALF := 0.5       # half its width
const SL_EAVES := 3.42     # the roof's eaves (2 m over the platform: room to stand)


# The chute's line: the bed's top, from the platform's front edge, flat for a moment, down, and out flat again.
static func _chute_path() -> Array:
	var a := Vector2(SL_FRONT, SL_DECK)
	var b := Vector2(0.3, SL_DECK)
	var c := Vector2(1.4, 0.38)
	var d := Vector2(2.55, 0.38)
	var out := []
	for i in 23:
		var t := float(i) / 22.0
		var u := 1.0 - t
		var p := a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t
		out.append(Vector3(0, p.y, p.x))
	return out


static func _slide(k: Kit) -> void:
	var fr := k.st("slide_frame")
	var steel := k.st("steel")
	var white := Color(0.96, 0.96, 0.95)
	var zc := (SL_BACK + SL_FRONT) * 0.5
	# four posts up to the roof, on footplates; a frame of bars round under the deck
	for px: float in [-SL_HALF, SL_HALF]:
		for pz: float in [SL_BACK, SL_FRONT]:
			var top := SL_EAVES + (0.68 - SL_HALF) * 0.588 - 0.03
			k.bar(fr, Vector3(px, 0.0, pz), Vector3(px, top, pz), 0.045, white, 12)
			k.cbox(steel, Vector3(px, 0.01, pz), Vector3(0.2, 0.02, 0.2), 0.006, Color(0.6, 0.6, 0.6))
			k.box_shape(Vector3(px, top * 0.5, pz), Vector3(0.09, top, 0.09))
			k.lathe(steel, [[0.044, SL_DECK - 0.11, Color(0.62, 0.62, 0.63)], [0.052, SL_DECK - 0.11, null, true], [0.058, SL_DECK - 0.1, null, true], [0.058, SL_DECK - 0.03], [0.052, SL_DECK - 0.02, null, true], [0.044, SL_DECK - 0.02, null, true]], 12, Vector3(px, 0, pz))
	for pz: float in [SL_BACK, SL_FRONT]:
		k.bar(fr, Vector3(-SL_HALF, SL_DECK - 0.06, pz), Vector3(SL_HALF, SL_DECK - 0.06, pz), 0.03, white, 10, false)
	for px: float in [-SL_HALF, SL_HALF]:
		k.bar(fr, Vector3(px, SL_DECK - 0.06, SL_BACK), Vector3(px, SL_DECK - 0.06, SL_FRONT), 0.03, white, 10, false)
	# the deck: five boards across
	var deck := k.st("deck")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7721
	for i in 5:
		var z := SL_BACK + 0.1 + i * 0.2
		k.board(deck, Vector3(0, SL_DECK - 0.0175, z), Vector3(1.04, 0.035, 0.19), Color(0.62, 0.44, 0.28).darkened(rng.randf_range(-0.05, 0.08)))
	k.box_shape(Vector3(0, SL_DECK - 0.04, zc), Vector3(1.04, 0.08, 1.04))
	# side panels (moulded plastic, a porthole in each) on the posts
	var pan := k.st("panel")
	for side: float in [-1.0, 1.0]:
		var x := side * (SL_HALF + 0.06)
		var outline := []
		for q in 4:
			var cx := 0.33 if q == 0 or q == 3 else -0.33
			var cy := 0.24 if q < 2 else -0.24
			for j in 5:
				var a := PI * 0.5 * q + PI * 0.5 * j / 4.0
				outline.append(Vector2(cx + cos(a) * 0.12, cy + sin(a) * 0.12))
		var c := Vector3(x, SL_DECK + 0.48, zc)
		var bas := Basis(Vector3(0, 0, -side), Vector3.UP, Vector3(side, 0, 0))
		_panel(k, pan, c, bas, outline, 0.03, white)
		k.torus(pan, c + Vector3(side * 0.02, 0.02, 0), Vector3(side, 0, 0), 0.15, 0.022, white, 20, 6)
		k.lathe(pan, [[0.135, 0.0, Color(0.72, 0.72, 0.7)], [0.0, 0.0]], 20, c + Vector3(side * 0.02, 0.02, 0), Callable(), Basis(Vector3(0, 0, 1), Vector3(side, 0, 0), Vector3(0, side, 0)))
		for pz: float in [SL_BACK + 0.06, SL_FRONT - 0.06]:
			for py: float in [SL_DECK + 0.3, SL_DECK + 0.68]:
				k.cbox(steel, Vector3(side * (SL_HALF + 0.035), py, pz), Vector3(0.05, 0.05, 0.12), 0.01, Color(0.6, 0.6, 0.62))
		k.box_shape(c, Vector3(0.04, 0.72, 0.9))
	# the roof: two moulded slopes and a ridge
	var rise := 0.4
	var run := 0.68
	var slope := atan2(rise, run)
	for side: float in [-1.0, 1.0]:
		var mid := Vector3(side * run * 0.5, SL_EAVES + rise * 0.5 + 0.02, zc)
		var bas := Basis(Vector3.BACK, -side * slope)
		k.cbox(pan, mid, Vector3(sqrt(rise * rise + run * run) + 0.04, 0.04, 1.36), 0.015, white, bas)
		k.box_shape(mid, Vector3(sqrt(rise * rise + run * run), 0.05, 1.36), bas)
		# a rolled edge along the eaves
		k.bar(pan, Vector3(side * (run + 0.01), SL_EAVES + 0.01, zc - 0.68), Vector3(side * (run + 0.01), SL_EAVES + 0.01, zc + 0.68), 0.028, white, 10)
	k.bar(pan, Vector3(0, SL_EAVES + rise + 0.05, zc - 0.7), Vector3(0, SL_EAVES + rise + 0.05, zc + 0.7), 0.04, white, 12)
	# the chute
	var path := _chute_path()
	var ups := []
	for i in path.size():
		var t: Vector3 = ((path[mini(i + 1, path.size() - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		ups.append(Vector3(0, t.z, -t.y))
	var prof := [Vector2(-0.33, -0.045), Vector2(0.33, -0.045), Vector2(0.34, -0.02), Vector2(0.34, 0.23), Vector2(0.325, 0.258),
			Vector2(0.295, 0.258), Vector2(0.28, 0.23), Vector2(0.28, 0.035), Vector2(0.245, 0.0), Vector2(-0.245, 0.0),
			Vector2(-0.28, 0.035), Vector2(-0.28, 0.23), Vector2(-0.295, 0.258), Vector2(-0.325, 0.258), Vector2(-0.34, 0.23),
			Vector2(-0.34, -0.02)]
	k.sweep(k.st("chute"), prof, path, ups, white)
	# collision: the bed as a ramp of boxes, its top on the bed
	for i in range(0, path.size() - 1, 2):
		var p0: Vector3 = path[i]
		var p1: Vector3 = path[mini(i + 2, path.size() - 1)]
		var t := (p1 - p0).normalized()
		var up := Vector3(0, t.z, -t.y)
		var bas := Basis(Vector3.RIGHT, up, t)
		k.box_shape((p0 + p1) * 0.5 - up * 0.03, Vector3(0.62, 0.06, p0.distance_to(p1) + 0.03), bas)
	# handles at the top of the chute, from the front posts
	for side: float in [-1.0, 1.0]:
		var pts := []
		for j in 7:
			var a := PI * float(j) / 6.0
			pts.append(Vector3(side * (SL_HALF - 0.04 - 0.1 * sin(a) * 0.0), SL_DECK + 0.2 + 0.5 * sin(a), SL_FRONT + 0.3 * (1.0 - cos(a)) * 0.5 + 0.02))
		k.tube(fr, pts, 0.024, white, 8)
	# legs under the chute; the last metre hangs free: at a pool it reaches out over the rim (Dec 28: the front pair stood in the stone)
	for e: Array in [[0.6, 0.03], [1.5, 0.03]]:
		var z: float = e[0]
		var y := 0.0
		for i in path.size() - 1:
			var p0: Vector3 = path[i]
			var p1: Vector3 = path[i + 1]
			if z >= p0.z and z <= p1.z:
				y = lerpf(p0.y, p1.y, (z - p0.z) / (p1.z - p0.z))
		for side: float in [-0.24, 0.24]:
			k.bar(fr, Vector3(side, 0.0, z), Vector3(side, y - 0.045, z), e[1] + 0.012, white, 10)
			k.cbox(steel, Vector3(side, 0.008, z), Vector3(0.12, 0.016, 0.12), 0.005, Color(0.6, 0.6, 0.6))
		k.bar(fr, Vector3(-0.26, y - 0.06, z), Vector3(0.26, y - 0.06, z), 0.022, white, 8)
	# the ladder at the back, leaning in: rails up to the deck and on up as handrails, flat steel treads
	var foot_z := -1.86
	var top_z := SL_BACK - 0.02
	for side: float in [-1.0, 1.0]:
		var x := side * 0.27
		k.tube(fr, [Vector3(x, 0.0, foot_z), Vector3(x, SL_DECK, top_z), Vector3(x, SL_DECK + 0.6, top_z + 0.015), Vector3(x, SL_DECK + 0.82, top_z + 0.12), Vector3(x, SL_DECK + 0.84, top_z + 0.3)], 0.03, white, 10)
		var d := Vector3(0, SL_DECK, top_z - foot_z).normalized()
		k.box_shape(Vector3(x, SL_DECK * 0.5, (foot_z + top_z) * 0.5), Vector3(0.06, Vector2(SL_DECK, top_z - foot_z).length(), 0.06), Basis(Vector3.RIGHT, d, Vector3.RIGHT.cross(d)))
		k.cbox(steel, Vector3(x, 0.008, foot_z), Vector3(0.12, 0.016, 0.12), 0.005, Color(0.6, 0.6, 0.6))
	for i in range(1, 6):
		var y := 0.29 * i
		var z := lerpf(foot_z, top_z, y / SL_DECK)
		k.cbox(steel, Vector3(0, y - 0.015, z + 0.01), Vector3(0.52, 0.03, 0.09), 0.008, Color(0.7, 0.7, 0.72))
	# a climbable ladder (ladders.gd): climbed from behind (-z), leaning in toward the platform; off onto the deck
	k.ladders.append([Vector3(0, 0, foot_z), PI, Vector3.ZERO, Vector3(0, SL_DECK, -(top_z - foot_z)), 0.24, 0.07, [0.3, 0.55, 0.85]])


# A flat moulded panel: an outline (Vector2s, x along bas.x, y along bas.y) given thickness along bas.z.
static func _panel(k: Kit, s: SurfaceTool, c: Vector3, bas: Basis, outline: Array, t: float, col: Color) -> void:
	var idx := Geometry2D.triangulate_polygon(PackedVector2Array(outline))
	var at := func(p: Vector2, z: float) -> Vector3:
		return c + bas.x * p.x + bas.y * p.y + bas.z * z
	for zs: float in [-1.0, 1.0]:
		k.grp(s)
		for i in range(0, idx.size(), 3):
			k.tri(s, at.call(outline[idx[i]], zs * t * 0.5), at.call(outline[idx[i + 1]], zs * t * 0.5), at.call(outline[idx[i + 2]], zs * t * 0.5), col, bas.z * zs)
	k.grp(s)
	var n := outline.size()
	var mid := Vector2.ZERO
	for p: Vector2 in outline:
		mid += p
	mid /= n
	for i in n:
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % n]
		var o := (a + b) * 0.5 - mid
		k.quad(s, at.call(a, -t * 0.5), at.call(b, -t * 0.5), at.call(b, t * 0.5), at.call(a, t * 0.5), col, bas.x * o.x + bas.y * o.y)


# ---------------------------------------------------------------- swingset

const SW_BEAM := 2.55     # the top beam's middle
const SW_LEN := 1.95      # from where a swing hangs to its seat


static func _swingset(k: Kit) -> void:
	var fr := k.st("swing_frame")
	var steel := k.st("steel")
	var white := Color(0.96, 0.96, 0.95)
	var grey := Color(0.62, 0.62, 0.64)
	k.bar(fr, Vector3(-1.86, SW_BEAM, 0), Vector3(1.86, SW_BEAM, 0), 0.055, white, 14, false)
	k.box_shape(Vector3(0, SW_BEAM, 0), Vector3(3.72, 0.11, 0.11))
	var caps := k.st("caps")
	for sx: float in [-1.0, 1.0]:
		k.lathe(caps, [[0.0, 0.0, white], [0.062, 0.0], [0.062, 0.025, null, true], [0.05, 0.045], [0.0, 0.055]], 14, Vector3(sx * 1.86, SW_BEAM, 0), Callable(), Basis(Vector3(0, 1, 0), Vector3(sx, 0, 0), Vector3(0, 0, 1)).orthonormalized())
		# the A-frame: two legs from the bracket out to the feet, a bar across them
		var top := Vector3(sx * 1.7, SW_BEAM - 0.05, 0)
		var feet := []
		for sz: float in [-1.0, 1.0]:
			var foot := Vector3(sx * 1.84, 0.0, sz * 1.0)
			var tp := top + Vector3(0, 0, sz * 0.07)
			k.bar(fr, foot, tp, 0.044, white, 12)
			var d := (tp - foot).normalized()
			k.box_shape((foot + tp) * 0.5, Vector3(0.09, foot.distance_to(tp), 0.09), Basis(d.cross(Vector3.BACK).normalized(), d, d.cross(Vector3.BACK).normalized().cross(d)))
			k.cbox(steel, foot + Vector3(0, 0.01, 0), Vector3(0.16, 0.02, 0.16), 0.006, grey)
			k.blob(steel, foot + Vector3(0, 0.02, 0), Vector3(0.05, 0.02, 0.05), grey, 3, 10)
			feet.append([foot, tp])
		var y := 0.85
		var ends := []
		for f: Array in feet:
			ends.append((f[0] as Vector3).lerp(f[1], y / (SW_BEAM - 0.05)))
		k.bar(fr, ends[0], ends[1], 0.03, white, 10, false)
		k.box_shape((ends[0] + ends[1]) * 0.5, Vector3(0.06, 0.06, (ends[0] as Vector3).distance_to(ends[1])))
		# the bracket the beam sits in: a cast block with a sleeve round the beam, the legs into it
		k.cbox(steel, top + Vector3(0, -0.02, 0), Vector3(0.12, 0.2, 0.26), 0.02, grey)
		k.lathe(steel, [[0.054, -0.08, grey], [0.064, -0.08, null, true], [0.072, -0.07], [0.072, 0.07], [0.064, 0.08], [0.054, 0.08, null, true]], 14, top + Vector3(0, 0.05, 0), Callable(), Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)))
		for b in [-0.04, 0.04]:
			k.blob(steel, top + Vector3(sx * 0.062, -0.02 + b, 0.08), Vector3(0.01, 0.01, 0.01), grey.darkened(0.2), 3, 6)
			k.blob(steel, top + Vector3(sx * 0.062, -0.02 + b, -0.08), Vector3(0.01, 0.01, 0.01), grey.darkened(0.2), 3, 6)
	# three swings: clamps on the beam (still), chains and a belt seat (swaying)
	var xs := [-1.08, 0.0, 1.08]
	for i in 3:
		for hx: float in [-0.22, 0.22]:
			var at := Vector3(xs[i] + hx, SW_BEAM, 0)
			k.lathe(steel, [[0.054, -0.04, grey], [0.06, -0.04, null, true], [0.066, -0.032], [0.066, 0.032], [0.06, 0.04], [0.054, 0.04, null, true]], 12, at, Callable(), Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)))
			k.cbox(steel, at + Vector3(0, -0.075, 0), Vector3(0.03, 0.05, 0.03), 0.006, grey)
	var parts := _belt_swing(k)
	var period := _period(SW_LEN)
	for i in 3:
		k.swings.append([Vector3(xs[i], SW_BEAM - 0.11, 0), [0.07, 0.05, 0.085][i], [0.0, 2.1, 4.0][i], period, parts])


# One swing, in its own space (its pivot at the origin): two chains and a belt seat.
static func _belt_swing(k: Kit) -> Array:
	var keep := k.sts
	k.sts = {}
	var steel := k.st("steel")
	var grey := Color(0.64, 0.64, 0.66)
	var seat_y := -SW_LEN
	for hx: float in [-1.0, 1.0]:
		var top := Vector3(hx * 0.22, 0.0, 0)
		var low := Vector3(hx * 0.255, seat_y + 0.075, 0)
		# shackle eyes at both ends
		k.torus(steel, top + Vector3(0, -0.01, 0), Vector3(0, 0, 1), 0.016, 0.005, grey, 10, 5)
		k.torus(steel, low, Vector3(0, 0, 1), 0.016, 0.005, grey, 10, 5)
		_chain(k, top + Vector3(0, -0.03, 0), low + Vector3(0, 0.02, 0))
		# the seat's end clamp: a steel strap round the belt end
		k.cbox(steel, Vector3(hx * 0.255, seat_y + 0.035, 0), Vector3(0.03, 0.07, 0.07), 0.008, grey)
	# the belt: a rubber strap sagging between the clamps, its ends turned up into them
	var path := []
	var ups := []
	for j in 17:
		var t := float(j) / 16.0
		var x := lerpf(-0.255, 0.255, t)
		var y := seat_y - 0.05 * (1.0 - pow(2.0 * t - 1.0, 2.0))
		path.append(Vector3(x, y, 0))
		var dy := 0.05 * 2.0 * (2.0 * t - 1.0) * 2.0 / 0.51
		ups.append(Vector3(-dy, 1.0, 0).normalized())
	var prof := []
	for j in 12:
		var a := TAU * j / 12.0
		prof.append(Vector2(cos(a) * 0.09, sin(a) * 0.011 + 0.0))
	# (the sweep's "side" runs across the belt: z here)
	var belt := k.st("rubber")
	_belt_sweep(k, belt, path, ups)
	var out := k.take()
	k.sts = keep
	return out


# The seat's belt: a flat rounded strip, its outline swept along the sag (x along it, z across it).
static func _belt_sweep(k: Kit, s: SurfaceTool, path: Array, ups: Array) -> void:
	var prof := []
	for j in 14:
		var a := TAU * j / 14.0
		var c := cos(a)
		prof.append(Vector2(signf(c) * pow(absf(c), 0.35) * 0.088, sin(a) * 0.012))
	var dark := Color(0.13, 0.13, 0.14)
	k.sweep(s, prof, path, ups, dark)
	# ribs moulded across its top for grip
	for j in range(2, 15, 2):
		var p: Vector3 = path[j]
		k.cbox(s, p + Vector3(0, 0.011, 0), Vector3(0.012, 0.006, 0.15), 0.002, dark.lightened(0.05))


# A chain between two points, on two crossed cards (CHAIN_SHADER).
static func _chain(k: Kit, a: Vector3, b: Vector3) -> void:
	var s := k.st("chain")
	var d := (b - a).normalized()
	var len := a.distance_to(b)
	var w := 0.02
	for card in 2:
		var side := (Vector3(0, 0, 1) if card == 0 else Vector3(1, 0, 0))
		side = (side - d * side.dot(d)).normalized()
		var u0 := float(card) * 2.0
		var n := d.cross(side)
		k.grp(s)
		k.quad(s, a - side * w, a + side * w, b + side * w, b - side * w, Color.WHITE, n,
				Vector2(u0, 0.0), Vector2(u0 + 1.0, 0.0), Vector2(u0 + 1.0, len), Vector2(u0, len))


# ---------------------------------------------------------------- jungle gym

const JG_CELL := 1.2
const JG_NX := 3
const JG_NZ := 2
const JG_TOP := 2.7
const JG_RUNG := 0.45     # the lattice's spacing: the step-up height, and too tight for even a demon to slip through
# deck heights per cell [ix][iz] (iz 0 = back, 1 = front): up in steps of 0.45 from the front left to the top deck
const JG_DECKS := [[1.8, 0.45], [1.8, 0.9], [1.8, 1.35]]


static func _jx(i: int) -> float:
	return -JG_CELL * JG_NX * 0.5 + i * JG_CELL


static func _jz(j: int) -> float:
	return -JG_CELL * JG_NZ * 0.5 + j * JG_CELL


static func _deck_at(i: int, j: int) -> float:
	if i < 0 or j < 0 or i >= JG_NX or j >= JG_NZ:
		return -1.0
	return JG_DECKS[i][j]


static func _jungle_gym(k: Kit) -> void:
	var fr := k.st("gym_frame")
	var caps := k.st("caps")
	var steel := k.st("steel")
	var white := Color(0.96, 0.96, 0.95)
	var grey := Color(0.62, 0.62, 0.64)
	var under := 0.057   # a bar's middle under the level it belongs to (its top just under the deck boards)
	# posts at every node: round the outside up to the top rail, inside only as high as the decks they hold up
	for i in JG_NX + 1:
		for j in JG_NZ + 1:
			var x := _jx(i)
			var z := _jz(j)
			var outside := i == 0 or j == 0 or i == JG_NX or j == JG_NZ
			var h := JG_TOP
			if not outside:
				h = maxf(maxf(_deck_at(i - 1, j - 1), _deck_at(i, j - 1)), maxf(_deck_at(i - 1, j), _deck_at(i, j))) - 0.04
			k.bar(fr, Vector3(x, 0, z), Vector3(x, h, z), 0.036, white, 10, false)
			k.box_shape(Vector3(x, h * 0.5, z), Vector3(0.072, h, 0.072))
			k.lathe(caps, [[0.045, -0.03, white], [0.045, 0.0, null, true], [0.04, 0.03], [0.022, 0.05], [0.0, 0.055]], 10, Vector3(x, h, z))
			k.cbox(steel, Vector3(x, 0.008, z), Vector3(0.14, 0.016, 0.14), 0.005, grey)
	# decks of boards on a frame
	var deck := k.st("deck")
	var rng := RandomNumberGenerator.new()
	rng.seed = 9041
	for i in JG_NX:
		for j in JG_NZ:
			var d: float = JG_DECKS[i][j]
			var cx := _jx(i) + JG_CELL * 0.5
			var cz := _jz(j) + JG_CELL * 0.5
			for b in 5:
				var bz := _jz(j) + 0.12 + b * 0.24
				k.board(deck, Vector3(cx, d - 0.0175, bz), Vector3(JG_CELL - 0.04, 0.035, 0.225), Color(0.6, 0.43, 0.27).darkened(rng.randf_range(-0.05, 0.09)))
			k.box_shape(Vector3(cx, d - 0.03, cz), Vector3(JG_CELL, 0.06, JG_CELL))
	# bars along the cells' edges. An edge (between two nodes) gets: a bar under each deck that meets it; on the
	# outside, the lattice from the ground up to its deck, then a hip rail (decks of 1.35 m and up) and the top rail;
	# inside, between two decks of different heights, the lattice between them (the lower deck's step up).
	var done := {}
	var add_bar := func(a: Vector3, b: Vector3, r: float, solid: bool) -> void:
		var key := "%.2f,%.2f,%.2f,%.2f,%.2f,%.2f" % [a.x, a.y, a.z, b.x, b.y, b.z]
		if done.has(key):
			return
		done[key] = true
		k.bar(fr, a, b, r, white, 8, false)
		if solid:
			var mid := (a + b) * 0.5
			var l := a.distance_to(b)
			k.box_shape(mid, Vector3(l if absf(b.x - a.x) > 0.01 else 0.05, 0.05, l if absf(b.z - a.z) > 0.01 else 0.05))
		# a clamp at each end of a rail, on the post (the lattice's rungs are welded on)
		for p: Vector3 in ([a, b] if r > 0.024 else []):
			var dir := (b - a).normalized() if p == a else (a - b).normalized()
			k.cbox(steel, p + dir * 0.05, Vector3(0.05, 0.05, 0.05) + dir.abs() * 0.02, 0.012, grey)
	var ladder_edge := [Vector2i(0, 0), Vector2i(0, 1), 0]   # the left side of the back left cell: a ladder (no rails over it)
	for i in JG_NX + 1:
		for j in JG_NZ + 1:
			for dirn in 2:   # 0: an edge along x from (i, j), 1: along z
				var i2 := i + (1 if dirn == 0 else 0)
				var j2 := j + (1 if dirn == 1 else 0)
				if i2 > JG_NX or j2 > JG_NZ:
					continue
				var a := Vector3(_jx(i), 0, _jz(j))
				var b := Vector3(_jx(i2), 0, _jz(j2))
				# the two cells beside this edge
				var d1: float
				var d2: float
				if dirn == 0:
					d1 = _deck_at(i, j - 1)
					d2 = _deck_at(i, j)
				else:
					d1 = _deck_at(i - 1, j)
					d2 = _deck_at(i, j)
				var lo := minf(d1, d2)
				var hi := maxf(d1, d2)
				var outside := lo < 0.0
				var is_ladder := dirn == 1 and i == 0 and j == 0
				if outside:
					var n := int(round(hi / JG_RUNG))
					for r in range(1, n + 1):
						var y := r * JG_RUNG - under
						add_bar.call(a + Vector3.UP * y, b + Vector3.UP * y, 0.022, r < n)   # (the top one is under the deck)
					if not is_ladder:
						if hi >= 1.3 and hi + 0.9 < JG_TOP - 0.1:
							add_bar.call(a + Vector3.UP * (hi + 0.9), b + Vector3.UP * (hi + 0.9), 0.026, true)
						add_bar.call(a + Vector3.UP * (JG_TOP - 0.04), b + Vector3.UP * (JG_TOP - 0.04), 0.028, hi >= 1.3)
				else:
					var n0 := int(round(lo / JG_RUNG))
					var n1 := int(round(hi / JG_RUNG))
					add_bar.call(a + Vector3.UP * (lo - under), b + Vector3.UP * (lo - under), 0.022, false)
					for r in range(n0 + 1, n1 + 1):
						var y := r * JG_RUNG - under
						add_bar.call(a + Vector3.UP * y, b + Vector3.UP * y, 0.022, r < n1)
	# the ladder side: grab handles curving over from the posts beside it, and the climbing marker (ladders.gd):
	# climbed from the left (-x), straight up, off onto the top deck
	for z: float in [_jz(0), _jz(1)]:
		var x := _jx(0)
		var pts := []
		for q in 7:
			var a := PI * float(q) / 6.0
			pts.append(Vector3(x - 0.02 * sin(a), 1.8 + 0.55 * sin(a), z + (0.1 if z < 0 else -0.1) + (0.18 if z < 0 else -0.18) * (1.0 - cos(a)) * 0.5))
		k.tube(fr, pts, 0.022, white, 8)
	k.ladders.append([Vector3(_jx(0), 0, _jz(0) + JG_CELL * 0.5), -PI * 0.5, Vector3.ZERO, Vector3(0, 1.8, 0), 0.48, 0.04, [0.35, 0.6, 0.9]])
	# a steering wheel, for show, on the top deck's back rail (Sara, Dec 13: it floated over the inside edge, where
	# there is no rail): a collar clamped round the rail, a column down from it bent toward the deck, the wheel on it
	# facing whoever stands on the top deck
	var rail := Vector3(_jx(1) + 0.6, JG_TOP - 0.04, _jz(0))
	var wc := Vector3(rail.x, 2.5, rail.z + 0.1)
	k.cbox(steel, rail, Vector3(0.07, 0.066, 0.066), 0.012, grey)
	k.tube(fr, [rail + Vector3(0, -0.03, 0), Vector3(rail.x, 2.54, rail.z), Vector3(rail.x, 2.505, rail.z + 0.03), wc + Vector3(0, 0, -0.03)], 0.016, white, 8)
	k.torus(caps, wc, Vector3(0, 0, 1), 0.17, 0.02, white, 18, 6)
	for q in 3:
		var a := TAU * q / 3.0 + 0.5
		k.bar(caps, wc, wc + Vector3(cos(a), sin(a), 0) * 0.16, 0.012, white, 6, false)
	k.lathe(caps, [[0.0, -0.03, white], [0.04, -0.03], [0.045, 0.0, null, true], [0.035, 0.02], [0.0, 0.025]], 10, wc, Callable(), Basis(Vector3.RIGHT, Vector3(0, 0, 1), Vector3(0, -1, 0)))


# ---------------------------------------------------------------- monkey bars

const MB_TOP := 2.25      # the rails' and overhead rungs' middle (a standing angel's head clears it by half a metre)
const MB_HALF := 0.33     # the rails stand this far either side of the middle
const MB_FOOT := 2.05     # each end ladder's foot (x), leaning in toward the bars
const MB_LEAN := 0.185    # in per metre up
const MB_RUNG := 0.45     # the end ladders' rung spacing: the step-up height, so they can be walked up as well as climbed
const MB_SPAN := 1.32     # the outermost overhead rungs (x); nine of them, 0.33 apart


# Where an end ladder's rung line is at height y (side -1 the left end, +1 the right).
static func _mb_x(side: float, y: float) -> float:
	return side * (MB_FOOT - MB_LEAN * y)


# A horizontal ladder overhead on two leaning ladders: each rail one bent tube, from one end's foot up its ladder,
# over in a bend, across the top and down the other end. Nine overhead rungs to swing along (or walk on: they are
# solid), four rungs up each end ladder (solid, 0.45 apart: walk straight up them, or climb them as a real ladder,
# ladders.gd's marker). A splayed pair of legs either side holds the middle up, outside the space under the bars
# (you can stand under them), joined low along each side by a stretcher; clamps where legs meet rails, collars where
# rungs go through, plates and bolts at every foot.
static func _monkey_bars(k: Kit) -> void:
	var fr := k.st("bars_frame")
	var rungs := k.st("rungs")
	var steel := k.st("steel")
	var white := Color(0.96, 0.96, 0.95)
	var grey := Color(0.62, 0.62, 0.64)
	var y_bend := MB_TOP - 0.25
	for sz: float in [-MB_HALF, MB_HALF]:
		var pts := []
		for side: float in [-1.0, 1.0]:
			var end := [Vector3(_mb_x(side, 0.0), 0.0, sz), Vector3(_mb_x(side, y_bend * 0.5), y_bend * 0.5, sz), Vector3(_mb_x(side, y_bend), y_bend, sz)]
			for q in range(1, 5):   # the bend: a quarter-round from the ladder's lean to level
				var a := PI * 0.5 * float(q) / 4.0
				end.append(Vector3(side * (absf(_mb_x(side, y_bend)) - 0.21 * (1.0 - cos(a)) - 0.02 * sin(a)), y_bend + 0.25 * sin(a), sz))
			if side < 0.0:
				pts.append_array(end)
			else:
				end.reverse()
				pts.append_array(end)
		k.tube(fr, pts, 0.04, white, 12)
		# collision: up each ladder, round the bend, across the top
		for side: float in [-1.0, 1.0]:
			var a := Vector3(_mb_x(side, 0.0), 0.0, sz)
			var b := Vector3(_mb_x(side, y_bend), y_bend, sz)
			var d := (b - a).normalized()
			k.box_shape((a + b) * 0.5, Vector3(0.08, a.distance_to(b), 0.08), Basis(d.cross(Vector3.BACK).normalized(), d, Vector3.BACK))
			var c := Vector3(side * (absf(b.x) - 0.12), MB_TOP - 0.08, sz)
			var e := (Vector3(side * (absf(b.x) - 0.23), MB_TOP, sz) - b).normalized()
			k.box_shape(c, Vector3(0.08, 0.3, 0.08), Basis(e.cross(Vector3.BACK).normalized(), e, Vector3.BACK))
		var top_x := absf(_mb_x(1.0, y_bend)) - 0.23
		k.box_shape(Vector3(0, MB_TOP, sz), Vector3(top_x * 2.0, 0.08, 0.08))
		# feet: a plate and four bolts under each rail's end
		for side: float in [-1.0, 1.0]:
			var f := Vector3(_mb_x(side, 0.0), 0.0, sz)
			k.cbox(steel, f + Vector3(0, 0.008, 0), Vector3(0.16, 0.016, 0.16), 0.005, grey)
			for bx: float in [-0.055, 0.055]:
				for bz: float in [-0.055, 0.055]:
					_bolt(k, steel, f + Vector3(bx, 0.016, bz), Vector3.UP)
	# overhead rungs, and the rungs up each end ladder; a welded collar where each goes into a rail
	var rung_y := []
	for i in 9:
		rung_y.append([Vector3(-MB_SPAN + 0.33 * i, MB_TOP, 0), true])
	for side: float in [-1.0, 1.0]:
		for r in range(1, 5):
			var y := MB_RUNG * r
			rung_y.append([Vector3(_mb_x(side, y), y, 0), false])
	for e: Array in rung_y:
		var c: Vector3 = e[0]
		k.bar(rungs, c + Vector3(0, 0, -MB_HALF), c + Vector3(0, 0, MB_HALF), 0.021, white, 10, false)
		k.box_shape(c, Vector3(0.05, 0.05, MB_HALF * 2.0))
		for sz: float in [-1.0, 1.0]:
			k.torus(steel, c + Vector3(0, 0, sz * (MB_HALF - 0.044)), Vector3.BACK, 0.025, 0.007, grey, 10, 4)
	# the legs: a splayed pair each side, clamped to the rail, feet on plates; a stretcher low along each side
	for sz: float in [-1.0, 1.0]:
		var ends := []
		for sx: float in [-1.0, 1.0]:
			var tp := Vector3(sx * 0.66, MB_TOP - 0.02, sz * (MB_HALF + 0.07))
			var foot := Vector3(sx * 0.98, 0.0, sz * 1.0)
			k.bar(fr, foot, tp, 0.036, white, 12)
			var d := (tp - foot).normalized()
			var ax := d.cross(Vector3.RIGHT).normalized()
			k.box_shape((foot + tp) * 0.5, Vector3(0.072, foot.distance_to(tp), 0.072), Basis(d.cross(ax), d, ax).orthonormalized())
			# the clamp: a block round the rail with a lug down to the leg, two bolts through it
			k.cbox(steel, Vector3(tp.x, MB_TOP, sz * MB_HALF), Vector3(0.12, 0.1, 0.1), 0.012, grey)
			k.cbox(steel, tp + Vector3(0, -0.04, 0), Vector3(0.09, 0.08, 0.08), 0.01, grey)
			for bx: float in [-0.035, 0.035]:
				_bolt(k, steel, Vector3(tp.x + bx, MB_TOP, sz * (MB_HALF + 0.05)), Vector3(0, 0, sz))
			k.cbox(steel, foot + Vector3(0, 0.008, 0), Vector3(0.16, 0.016, 0.16), 0.005, grey)
			k.blob(steel, foot + Vector3(0, 0.016, 0), Vector3(0.05, 0.02, 0.05), grey, 3, 10)
			ends.append(foot.lerp(tp, 0.32 / tp.y))
		k.bar(fr, ends[0], ends[1], 0.026, white, 10, false)
		var mid: Vector3 = (ends[0] + ends[1]) * 0.5
		k.box_shape(mid, Vector3((ends[0] as Vector3).distance_to(ends[1]), 0.052, 0.052))
		for p: Vector3 in ends:   # (a clamp round the leg at each end)
			k.cbox(steel, p, Vector3(0.075, 0.075, 0.075), 0.015, grey)
	# the climbing markers (ladders.gd): each end climbed from outside, leaning in, off onto the bars at the top
	for side: float in [-1.0, 1.0]:
		var top := absf(_mb_x(1.0, 0.0) - _mb_x(1.0, MB_TOP + 0.02))
		k.ladders.append([Vector3(_mb_x(side, 0.0), 0, 0), side * PI * 0.5, Vector3.ZERO, Vector3(0, MB_TOP + 0.02, -top), MB_HALF - 0.05, 0.05, [0.3, 0.55, 0.85]])


# ---------------------------------------------------------------- rope swing

# A plank on two ropes, each tied with a few turns round a short branch stub, the stub's middle at `bh` (it is meant
# to meet a real branch of the tree it is placed under: Creative's look picks the height).
static func _rope_swing(k: Kit, bh: float) -> void:
	var bark := k.st("bark")
	var rope_c := Color(0.8, 0.7, 0.5)
	# the stub: a little crooked, thicker at one end, its ends sawn
	var pts := []
	var radii := []
	for i in 9:
		var t := float(i) / 8.0
		pts.append(Vector3(lerpf(-0.55, 0.55, t), bh + 0.02 * sin(t * 2.4 + 0.5), 0.015 * sin(t * 4.0)))
		radii.append(lerpf(0.095, 0.075, t))
	_branch(k, bark, pts, radii, Color(0.45, 0.36, 0.28))
	# a bud of a side shoot, cut short
	k.lathe(bark, [[0.03, 0.0, Color(0.45, 0.36, 0.28)], [0.026, 0.09], [0.0, 0.1]], 8, Vector3(0.18, bh + 0.06, -0.02), Callable(), Basis(Vector3.RIGHT, Vector3(0.3, 0.9, -0.3).normalized(), Vector3(0, 0, 1)).orthonormalized())
	var rope := k.st("rope")
	# turns round the stub (still) and the knot under it
	for hx: float in [-0.2, 0.2]:
		var r := 0.088 + 0.017
		for w in 3:
			k.torus(rope, Vector3(hx + (w - 1) * 0.034, bh, 0), Vector3.RIGHT, r, 0.016, rope_c, 14, 6)
		k.blob(rope, Vector3(hx, bh - 0.115, 0), Vector3(0.03, 0.028, 0.03), rope_c, 5, 8, 0.15)
	# the plank, the ropes and their stopper knots swing together from the knots
	var keep := k.sts
	k.sts = {}
	var pivot := Vector3(0, bh - 0.115, 0)
	var seat_y := 0.53 - pivot.y   # (its top, in the pivot's space)
	var r2 := k.st("rope")
	for hx: float in [-1.0, 1.0]:
		var top := Vector3(hx * 0.2, -0.02, 0)
		var low := Vector3(hx * 0.245, seat_y - 0.045 - 0.03, 0)
		k.tube(r2, [top, low], 0.015, rope_c, 7, false)
		k.blob(r2, low, Vector3(0.028, 0.026, 0.028), rope_c, 5, 8, 0.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3305
	k.board(k.st("plank"), Vector3(0, seat_y - 0.0225, 0), Vector3(0.64, 0.045, 0.2), Color(0.64, 0.46, 0.3), Basis(), 0.012)
	var parts := k.take()
	k.sts = keep
	k.swings.append([pivot, 0.05, 1.0, _period(-seat_y), parts])
	# something to stand on or click: the seat at rest
	k.box_shape(Vector3(0, 0.5075, 0), Vector3(0.64, 0.045, 0.2))


# A branch: a tube of varying radius along pts, bark round it (UV x round, y along) and sawn ends.
static func _branch(k: Kit, s: SurfaceTool, pts: Array, radii: Array, col: Color) -> void:
	var n := 12
	var m := pts.size()
	var rings := []
	var along := 0.0
	var lens := []
	for i in m:
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := t.cross(Vector3.UP).normalized()
		var up := side.cross(t)
		if i > 0:
			along += (pts[i] as Vector3).distance_to(pts[i - 1])
		lens.append(along)
		var ring := []
		for j in n + 1:
			var a := TAU * j / n
			var wob := 1.0 + 0.06 * sin(a * 3.0 + i * 1.3)
			ring.append((pts[i] as Vector3) + (side * cos(a) + up * sin(a)) * float(radii[i]) * wob)
		rings.append(ring)
	k.grp(s)
	for i in m - 1:
		for j in n:
			var mid := ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
			var a: Vector3 = rings[i][j]
			var c: Vector3 = rings[i + 1][j + 1]
			k.quad(s, a, rings[i + 1][j], c, rings[i][j + 1], col, (a + c) * 0.5 - mid,
					Vector2(float(j) / n, lens[i]), Vector2(float(j) / n, lens[i + 1]), Vector2(float(j + 1) / n, lens[i + 1]), Vector2(float(j + 1) / n, lens[i]))
	for e in [0, m - 1]:
		var out: Vector3 = ((pts[0] as Vector3) - (pts[1] as Vector3)) if e == 0 else ((pts[m - 1] as Vector3) - (pts[m - 2] as Vector3))
		k.grp(s)
		for j in n:
			k.tri(s, pts[e], rings[e][j], rings[e][j + 1], col, out, Vector2(0.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, -1.0))
