# Playground rides (Dec 10, the map builder's notes S11 and S12): "building" kinds, placed, turned, resized,
# coloured and given a look in Creative like the waterfall.
#   merry_go_round   a classic playground roundabout that slowly spins (merry_go_round.gd)
#   carousel         a fairground carousel: it turns, its figures rise and fall on their poles (carousel.gd)
# Every copy's angle (and every figure's height) comes from the WALL CLOCK, as the band's songs and the day cycle
# do: the same angle on every screen with nothing sent, the same in Creative, a test round and a game. The bulbs
# chase from the same clock (ride_geo.gd's `clock` uniform, written here once a frame).
# Standing on them: player.gd never rides moving platforms (`platform_floor_layers = 0`: other players' bodies
# would carry you), so the collision stays still: the merry-go-round's deck is a static disc (it turns under your
# feet, you don't go round), and the carousel is a solid drum up to its canopy (nobody walks through the figures;
# you can't step onto its platform) under a roof you can stand on.
# No particles, no instance uniforms: meshes are built once per look and shared (ride_geo.gd material()).
extends Node3D

const RideGeo = preload("res://scripts/ride_geo.gd")
const MerryGoRound = preload("res://scripts/merry_go_round.gd")
const Carousel = preload("res://scripts/carousel.gd")

const KINDS := {"merry_go_round": "Merry-go-round (spins)", "carousel": "Carousel (turns; figures rise and fall)"}

# Set by preview tools to draw a moment of their choosing (wall-clock seconds); < 0 = the real clock.
static var preview_time := -1.0
static var _offset := 0.0
static var _synced_at := -1.0e9
static var _clock_frame := -1

var period := 10.0
var bob_period := 3.0
var bob := 0.0
var still := false        # a piece's "still": true (Ted, Dec 10: "a toggle for whether they are actively moving"): posed at t = 0
var _spin: Node3D
var _figs: Array = []     # [node, rest y, phase]


static func looks(kind: String) -> Array:
	return Carousel.LOOKS if kind == "carousel" else MerryGoRound.LOOKS


static func size(kind: String) -> Vector3:
	return Carousel.size() if kind == "carousel" else MerryGoRound.size()


# Wall-clock seconds, smooth from frame to frame (the system clock read every 20 s, the steady tick in between).
static func now() -> float:
	if preview_time >= 0.0:
		return preview_time
	var tk := Time.get_ticks_usec() / 1000000.0
	if tk - _synced_at > 20.0:
		_offset = Time.get_unix_time_from_system() - tk
		_synced_at = tk
	return tk + _offset


static var _built := {}


static func _parts(kind: String, look: int) -> Dictionary:
	var key := "%s|%d" % [kind, look]
	if not _built.has(key):
		_built[key] = Carousel.build(look) if kind == "carousel" else MerryGoRound.build(look)
	return _built[key]


static func make(kind: String, look := 0) -> Node3D:
	if not KINDS.has(kind):
		kind = "merry_go_round"
	look = clampi(look, 0, looks(kind).size() - 1)
	var p := _parts(kind, look)
	var root = load("res://scripts/rides.gd").new()
	root.name = "Ride"
	root.set_meta("ride", kind)
	root.period = p["period"]
	root.bob_period = p.get("bob_period", 3.0)
	root.bob = p.get("bob", 0.0)
	var wear: float = p.get("wear", 0.0)
	root.set_meta("wear", wear)
	var base := MeshInstance3D.new()
	base.name = "Base"
	base.mesh = p["base"]
	RideGeo.dress(base, base.mesh, null, wear)
	root.add_child(base)
	var spin := Node3D.new()
	spin.name = "Spin"
	root.add_child(spin)
	root._spin = spin
	var deck := MeshInstance3D.new()
	deck.name = "Deck"
	deck.mesh = p["spin"]
	RideGeo.dress(deck, deck.mesh, null, wear)
	spin.add_child(deck)
	var i := 0
	for f: Array in p["figs"]:
		var fm := MeshInstance3D.new()
		fm.name = "Figure%d" % i
		fm.mesh = f[0]
		fm.transform = f[1]
		fm.visibility_range_end = 140.0
		RideGeo.dress(fm, fm.mesh, null, wear)
		spin.add_child(fm)
		if f[3]:
			root._figs.append([fm, (f[1] as Transform3D).origin.y, float(f[2])])
		i += 1
	if p["bulbs"] != null:
		var bl: Array = p["bulbs"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = bl[0]
		mm.instance_count = (bl[1] as Array).size()
		for k in mm.instance_count:
			mm.set_instance_transform(k, bl[1][k])
			mm.set_instance_custom_data(k, Color(bl[2][k], 0, 0, 0))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Bulbs"
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 160.0
		RideGeo.dress(mmi, bl[0], null, 0.0)
		spin.add_child(mmi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in p["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	root._pose(now())
	return root


# A placed piece's "color": the merry-go-round's main wedges, the carousel's canopy stripes, valance and dome.
# White = as the look has it (as the playground pieces do). Only the parts built to take it change (UV2.x).
static func recolor(root: Node, color: Color) -> void:
	var wear: float = root.get_meta("wear", 0.0)
	var tint = null if color.is_equal_approx(Color.WHITE) else Color(color.r, color.g, color.b)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		RideGeo.dress(mi, mi.mesh, tint, wear)


# Turning or standing still (Creative's "Turning" box; the map piece's "still": true). A still ride stands at its
# t = 0 pose, so it's the same on every screen. Its bulbs still chase (lights, not motion).
static func set_still(root, on: bool) -> void:
	if root is Node and root.get_script() == load("res://scripts/rides.gd"):
		root.still = on
		root._pose(0.0 if on else now())


func _process(_delta: float) -> void:
	var t := now()
	if not still:
		_pose(t)
	var fr := Engine.get_process_frames()
	if fr != _clock_frame:   # (one write a frame for every ride on the map: they share their materials)
		_clock_frame = fr
		var c := fposmod(t, 3600.0)
		for m: ShaderMaterial in RideGeo.mats.values():
			m.set_shader_parameter("clock", c)


func _pose(t: float) -> void:
	if _spin == null:
		return
	_spin.rotation.y = TAU * fposmod(t, period) / period
	for f: Array in _figs:
		var fn: Node3D = f[0]
		fn.position.y = float(f[1]) + bob * sin(TAU * fposmod(t, bob_period) / bob_period + float(f[2]))
