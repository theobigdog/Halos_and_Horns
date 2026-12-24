# The wayside shrine (Ted's holy and unholy buildings, Dec 13: "1) wayside shrine"): a small roadside shrine, not
# walk-in, that suits a medieval lane or a modern street corner. A "building" kind ("wayside_shrine": the map's older
# "shrine" piece, the Wardrobe one, is something else), one palette entry with four looks, matched in pairs:
#   0 holy stone     white limestone: two steps, a square shaft with a golden halo set in it, a moulded offering
#                    ledge on two corbels, a niche under a round arch holding a marble angel at prayer, golden wings and
#                    halo, a keystone, a gabled stone roof with a ridge roll and a golden halo and star on its gable
#   1 holy timber    an oak post on a stone footing, a braced plank ledge, a board box with an arched face frame; in it,
#                    on sky blue scattered with gold stars, a golden halo with rays and a pair of golden wings; a plank
#                    roof with the same golden halo on its gable
#   2 unholy iron    blackened basalt (embers faint in its cracks): two crooked steps and a rough crag for a shaft, an
#                    iron ledge on curled brackets with horns at its corners, a crooked riveted iron niche with a
#                    pointed arch banded in iron, a small horned skull over it, a twisted iron spire with bone horns at
#                    its eaves; inside, a squat horned idol (iron body, horned bone skull, ember eyes) over a cup of coals
#   3 unholy bone    a charred, leaning post on a basalt lump, braced by long bones, a charred ledge, a crooked charred
#                    box lined in oxblood and framed by two pairs of arching ribs, the same idol and coals, a charred
#                    plank roof with bone teeth along its ridge and a great horned skull on its gable
# The offering ledge is level and bare (Ted's Market rule: map-makers put real candles and flowers on it as props).
#
# Light: as holy_lights.gd's fixtures. ONE small OmniLight in front of the niche (always on, steady, no shadows, no
# specular glint, no fog haze) that skips the shrine's own meshes (HolyLights.FIXTURE_LAYER), so it never blows the
# gold or marble out a few centimetres away; it lights the ledge, the ground and whatever is put there. A soft flat
# "Fill" (a child of it, attenuation 0) lights the shrine alone at 0.4 / 0.55: warm in the holy niche, red in the
# unholy. Flicker safety: the basalt's cracks glow at 0.15 of the fountains' (alpha 0.85, under 0.35 linear), the coals
# and the little flame over them are HolyLights' (under the glow threshold, slow: 0.25 to 0.45 a second), the idol's
# eyes its eye glow; no two faces lie in one plane (each part sinks a centimetre or two into the next).
# Collision: boxes for every step, shaft, ledge, niche wall, roof slab and spire, a cylinder for a crag; the niche's
# hollow stays open (a hand's depth, too small to stand in). About 6,000 to 8,100 triangles a look.
# Built once per look with playground.gd's Kit and the fountains' and holy lights' parts (the angel's gown, horned skull, wings,
# stars, coals, flame), shared by every copy. Front +z, origin the bottom middle.
extends RefCounted

const PG = preload("res://scripts/playground.gd")
const FT = preload("res://scripts/fountains.gd")
const HL = preload("res://scripts/holy_lights.gd")
const Lamp = preload("res://scripts/lamp.gd")
const B12 = preload("res://scripts/finish2_b12.gd")   # (its back and sides: Dec 24)

const KINDS := {"wayside_shrine": "Wayside shrine (holy or unholy)"}
const LOOKS := ["Holy: white stone, golden angel", "Holy: timber, golden halo", "Unholy: black iron, horned idol",
		"Unholy: bone and char, horned idol"]

# Vertex colours, as seen. Basalt's alpha is how little its cracks glow (the fountains' stone shader: 0 = fully).
const LIME := Color(0.88, 0.86, 0.81)
const OAK := Color(0.62, 0.45, 0.3)
const OAK_ROOF := Color(0.5, 0.39, 0.29)
const CHAR := Color(0.2, 0.17, 0.15)
const BASALT := Color(0.27, 0.25, 0.26, 0.85)
const IRON := Color(0.25, 0.24, 0.25)
const SKY := Color(0.5, 0.68, 0.88)
const OXBLOOD := Color(0.26, 0.06, 0.05)
const HOLY_LIGHT := Color(1.0, 0.86, 0.66)
const HELL_LIGHT := Color(1.0, 0.36, 0.14)

# bucket -> how it is drawn: the fountains' stone shader (marble, limestone, basalt, gold, iron, bone), playground's
# wood and paint, holy_lights' coals, flame and eye glow. ("stone" is the angel's marble: fountains._angel's bucket.)
const STONE_MODES := {"stone": 1, "lime": 0, "basalt": 2, "gold": 3, "iron": 4, "bone": 7}
const HL_BUCKETS := ["coals", "flame_hell", "glow"]

static var _built := {}
static var _size := Vector3.ZERO


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(_kind := "") -> Array:
	return LOOKS


# The footprint of the widest look (each look is about 1.1 x 2.8 x 0.95 m).
static func size(_kind := "") -> Vector3:
	if _size == Vector3.ZERO:
		for look in LOOKS.size():
			var s: Vector3 = _data(look)["size"]
			_size = Vector3(maxf(_size.x, s.x), maxf(_size.y, s.y), maxf(_size.z, s.z))
	return _size


static func make(_kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, LOOKS.size() - 1)
	var b := _data(look)
	var root := Node3D.new()
	root.name = "WaysideShrine"
	root.set_meta("wayside_shrine", look)
	for e: Array in b["parts"]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.material_override = material(e[0])
		mi.layers = HL.FIXTURE_LAYER
		if e[0] in HL_BUCKETS:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("no_grime", true)
		root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in b["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	var spec: Dictionary = b["light"]
	var l := OmniLight3D.new()
	l.name = "Light"
	l.light_color = spec["color"]
	l.light_energy = spec["energy"]
	l.omni_range = spec["range"]
	l.shadow_enabled = false
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.light_cull_mask = 0xFFFFF & ~HL.FIXTURE_LAYER
	var fl := OmniLight3D.new()
	fl.name = "Fill"
	fl.light_color = spec["color"]
	fl.light_energy = spec["fill"]
	fl.omni_range = 1.4
	fl.omni_attenuation = 0.0
	fl.shadow_enabled = false
	fl.light_specular = 0.0
	fl.light_volumetric_fog_energy = 0.0
	fl.light_cull_mask = HL.FIXTURE_LAYER
	fl.position = spec["fill_at"] - spec["at"]
	l.add_child(fl)
	var lamp := Lamp.new()
	lamp.name = "Lamp"
	lamp.position = spec["at"]
	lamp.setup(l, false, 0.0)
	root.add_child(lamp)
	return root


# Every material the shrine uses (fx_warmup.gd can compile them before a round).
static func materials() -> Array:
	var out := []
	for bk in STONE_MODES.keys() + HL_BUCKETS + ["wood", "paint"]:
		out.append(material(bk))
	return out


static func material(bucket: String) -> Material:
	if STONE_MODES.has(bucket):
		return FT.mat(STONE_MODES[bucket])
	if bucket in HL_BUCKETS:
		return HL.material(bucket)
	return PG.mat(bucket)   # ("wood", "paint": colours from the vertices)


static func _data(look: int) -> Dictionary:
	if not _built.has(look):
		_built[look] = _build(look)
	return _built[look]


static func _build(look: int) -> Dictionary:
	var k := PG.Kit.new()
	var lt := {}
	match look:
		0: _holy_stone(k, lt)
		1: _holy_timber(k, lt)
		2: _unholy_iron(k, lt)
		_: _unholy_bone(k, lt)
	var d: Dictionary = k.done()
	var box := AABB()
	var first := true
	for e: Array in d["parts"]:
		var bb: AABB = (e[1] as ArrayMesh).get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	var hx := maxf(absf(box.position.x), absf(box.end.x))
	var hz := maxf(absf(box.position.z), absf(box.end.z))
	return {"parts": d["parts"], "shapes": d["shapes"], "light": lt, "size": Vector3(hx * 2.0, box.end.y, hz * 2.0)}


# The light in front of the niche (at) and the centre of its soft fill over the shrine itself.
static func _light(lt: Dictionary, at: Vector3, fill_at: Vector3, col: Color, energy: float, rng: float, fill: float) -> void:
	lt["at"] = at
	lt["fill_at"] = fill_at
	lt["color"] = col
	lt["energy"] = energy
	lt["range"] = rng
	lt["fill"] = fill


# ---------------------------------------------------------------- the four looks

static func _holy_stone(k, lt: Dictionary) -> void:
	var I := Transform3D()
	_box(k, "lime", I, Vector3(0, 0.09, 0), Vector3(1.12, 0.18, 0.92), 0.025, LIME.darkened(0.05))
	_box(k, "lime", I, Vector3(0, 0.245, 0), Vector3(0.86, 0.15, 0.7), 0.02, LIME.darkened(0.02))
	_box(k, "lime", I, Vector3(0, 0.68, 0), Vector3(0.46, 0.76, 0.4), 0.035, LIME)          # the shaft, 0.30 .. 1.06
	k.torus(k.st("gold"), Vector3(0, 0.7, 0.2), Vector3.BACK, 0.085, 0.014, FT.GOLD, 28, 6)   # (half set into it)
	HL._star(k, k.st("gold"), Vector3(0, 0.7, 0.2), Vector3.RIGHT, Vector3.UP, 0.055, FT.GOLD)
	# two corbels under the ledge: a quarter-round swelling out from the shaft
	var corbel := [Vector2(0.19, 0.84), Vector2(0.25, 0.86), Vector2(0.31, 0.9), Vector2(0.36, 0.95), Vector2(0.4, 1.0),
			Vector2(0.43, 1.05), Vector2(0.19, 1.05)]
	for sx: float in [-1.0, 1.0]:
		k.sweep(k.st("lime"), corbel, [Vector3(0.15 * sx + 0.05, 0, 0), Vector3(0.15 * sx - 0.05, 0, 0)], [Vector3.UP, Vector3.UP], LIME)
	_box(k, "lime", I, Vector3(0, 1.085, 0.1), Vector3(0.94, 0.09, 0.74), 0.02, LIME)        # the ledge, top at 1.13
	# the niche: a round arch 0.54 wide, 0.34 deep
	var nx := Transform3D(Basis(), Vector3(0, 1.12, 0))
	_arch_block(k, "lime", nx, 0.8, 1.0, 0.5, 0.54, 0.56, 0.34, LIME)
	_niche_shapes(k, nx, 0.8, 1.0, 0.5, 0.54, 0.83, 0.34)
	_box(k, "lime", nx, Vector3(0, 0.865, 0.255), Vector3(0.1, 0.13, 0.03), 0.008, LIME.lightened(0.03), Basis(), false)   # keystone
	_box(k, "lime", I, Vector3(0, 2.14, 0), Vector3(0.92, 0.07, 0.6), 0.015, LIME)          # cornice, 2.105 .. 2.175
	_gable(k, "lime", Transform3D(Basis(), Vector3(0, 2.165, 0)), 0.42, 0.32, 0.27, LIME)
	_roof(k, "lime", Transform3D(Basis(), Vector3(0, 2.165, 0)), 0.42, 0.32, 0.74, 0.06, 0.1, LIME.darkened(0.08))
	var apex := 2.165 + 0.32
	k.bar(k.st("lime"), Vector3(0, apex + 0.05, -0.38), Vector3(0, apex + 0.05, 0.38), 0.04, LIME.darkened(0.08), 10)
	_halo_finial(k, Vector3(0, apex + 0.06, 0.3))
	# the angel, marble with golden wings and halo, at prayer
	_angel(k, Vector3(0, 1.13, 0.07), 0.38)
	B12.shrine_back(load("res://scripts/wayside_shrine.gd"), k, 0, nx, Transform3D(Basis(), Vector3(0, 2.165, 0)))
	_light(lt, Vector3(0, 1.85, 0.48), Vector3(0, 1.6, 0.1), HOLY_LIGHT, 0.55, 3.5, 0.4)


static func _holy_timber(k, lt: Dictionary) -> void:
	var I := Transform3D()
	_box(k, "lime", I, Vector3(0, 0.13, 0), Vector3(0.5, 0.26, 0.44), 0.04, LIME.darkened(0.12))
	_post_and_ledge(k, OAK, false)
	var bx := Transform3D(Basis(), Vector3(0, 1.12, 0))
	_box_niche(k, bx, OAK, SKY)
	# the face frame: a board with a round arch cut in it, on the box's front
	k.grain_on = true
	k.g_c = bx * Vector3(0, 0.5, 0.23)
	k.g_l = Vector3.RIGHT
	k.g_off = Vector2(13.0, 1.4)
	_arch_block(k, "wood", Transform3D(Basis(), bx * Vector3(0, 0, 0.23)), 0.8, 0.99, 0.04, 0.6, 0.6, 0.04, OAK.darkened(0.06))
	k.grain_on = false
	# on the sky blue: gold stars, a golden halo with rays, and wings
	var g: SurfaceTool = k.st("gold")
	var stars := [Vector2(-0.24, 0.12), Vector2(0.22, 0.2), Vector2(-0.18, 0.4), Vector2(0.25, 0.47), Vector2(-0.26, 0.7),
			Vector2(0.2, 0.8), Vector2(-0.08, 0.86), Vector2(0.09, 0.08)]
	for st: Vector2 in stars:
		HL._star(k, g, bx * Vector3(st.x, st.y, -0.166), Vector3.RIGHT, Vector3.UP, 0.026, FT.GOLD)
	var hc := bx * Vector3(0, 0.6, -0.13)
	k.torus(g, hc, Vector3.BACK, 0.11, 0.016, FT.GOLD, 32, 6)
	for i in 16:
		var a := TAU * i / 16.0 + PI / 16.0
		var d := Vector3(cos(a), sin(a), 0)
		var ln := 0.24 if i % 2 == 0 else 0.19
		FT._taper(k, g, [hc + d * 0.14 + Vector3(0, 0, -0.02), hc + d * ln + Vector3(0, 0, -0.03)], [0.009, 0.0], FT.GOLD, 5)
	for sx: float in [-1.0, 1.0]:
		HL._wing(k, g, hc + Vector3(0.06 * sx, -0.12, 0.01), Vector3(0.8 * sx, 0.6, 0), Vector3(-0.6 * sx, 0.8, 0), 0.3, FT.GOLD)
	# the roof: a board gable and two plank slabs
	var rx := Transform3D(Basis(), bx * Vector3(0, 0.97, 0))
	k.grain_on = true
	k.g_c = rx.origin
	k.g_l = Vector3.RIGHT
	k.g_off = Vector2(3.0, 0.7)
	_gable(k, "wood", rx, 0.4, 0.34, 0.24, OAK.darkened(0.04))
	k.grain_on = false
	_roof(k, "wood", rx, 0.4, 0.34, 0.66, 0.035, 0.1, OAK_ROOF, true)
	var apex := rx * Vector3(0, 0.34, 0)
	k.board(k.st("wood"), apex + Vector3(0, 0.035, 0), Vector3(0.07, 0.05, 0.7), OAK_ROOF.darkened(0.1))
	_halo_finial(k, apex + Vector3(0, 0.06, 0.26))
	B12.shrine_back(load("res://scripts/wayside_shrine.gd"), k, 1, bx, rx)
	_light(lt, Vector3(0, 1.85, 0.48), Vector3(0, 1.6, 0.1), HOLY_LIGHT, 0.55, 3.5, 0.4)


static func _unholy_iron(k, lt: Dictionary) -> void:
	_box(k, "basalt", Transform3D(), Vector3(0, 0.09, 0), Vector3(1.1, 0.18, 0.9), 0.02, BASALT, Basis(Vector3.UP, 0.07))
	_box(k, "basalt", Transform3D(), Vector3(0.02, 0.245, 0.01), Vector3(0.84, 0.15, 0.68), 0.02, BASALT, Basis.from_euler(Vector3(0, -0.09, 0.025)))
	FT._crag(k, k.st("basalt"), 0.3, 1.0, 0.27, 0.2, BASALT, 2.7)
	k.cyl_shape(Vector3(0, 0.66, 0), 0.24, 0.74)
	# the ledge: an iron plate, level (candles stand on it), riveted along its front, on two curled brackets, a
	# horn curling down from each front corner
	var i: SurfaceTool = k.st("iron")
	_box(k, "iron", Transform3D(), Vector3(0, 1.085, 0.1), Vector3(0.92, 0.05, 0.74), 0.01, IRON)
	for j in 7:
		k.blob(i, Vector3(-0.39 + j * 0.13, 1.085, 0.471), Vector3(0.013, 0.013, 0.008), IRON.lightened(0.05), 4, 8)
	for sx: float in [-1.0, 1.0]:
		FT._taper(k, i, [Vector3(0.14 * sx, 0.76, 0.08), Vector3(0.23 * sx, 0.84, 0.2), Vector3(0.29 * sx, 0.95, 0.33),
				Vector3(0.3 * sx, 1.04, 0.42), Vector3(0.27 * sx, 1.0, 0.46), Vector3(0.26 * sx, 0.95, 0.43)], [0.024, 0.021, 0.019, 0.017, 0.014, 0.0], IRON, 8)
		FT._taper(k, k.st("bone"), [Vector3(0.43 * sx, 1.07, 0.44), Vector3(0.5 * sx, 1.02, 0.5), Vector3(0.54 * sx, 0.93, 0.5),
				Vector3(0.52 * sx, 0.86, 0.45)], [0.03, 0.024, 0.014, 0.0], FT.HORN, 8)
	# the niche, crooked: riveted black iron, a pointed arch banded in iron, a small horned skull over it
	var nx := Transform3D(Basis.from_euler(Vector3(0, -0.08, 0.05)), Vector3(0, 1.09, -0.01))
	_arch_block(k, "iron", nx, 0.8, 1.05, 0.5, 0.52, 0.5, 0.32, IRON, true)
	_niche_shapes(k, nx, 0.8, 1.05, 0.5, 0.52, 0.92, 0.32)
	var arch := _arch(0.56, 0.5, true)
	var band := []
	for p: Vector2 in arch:
		band.append(nx * Vector3(p.x, maxf(p.y, 0.03), 0.252))
	k.tube(i, band, 0.016, IRON.lightened(0.04), 8)
	for sx: float in [-1.0, 1.0]:
		for j in 6:
			k.blob(i, nx * Vector3(0.355 * sx, 0.1 + j * 0.17, 0.252), Vector3(0.014, 0.014, 0.008), IRON.lightened(0.05), 4, 8)
	FT._skull(k, nx * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.975, 0.27)), HL.EYE, 0.15)
	_box(k, "iron", nx, Vector3(0, 1.08, 0), Vector3(0.9, 0.05, 0.6), 0.01, IRON)
	# the spire: four twisted faces flaring at the eaves, its tip bent over, bone horns at the corners
	var sp := nx * Transform3D(Basis(), Vector3(0, 1.1, 0))
	_spire(k, "iron", sp, [[0.0, 0.47], [0.045, 0.44], [0.12, 0.33], [0.3, 0.22], [0.5, 0.14], [0.7, 0.07], [0.86, 0.025], [0.95, 0.0]], 0.75, 0.1, IRON)
	for j in 4:
		var a := PI * 0.25 + PI * 0.5 * j
		var d := Vector3(cos(a), 0, sin(a))
		var c := d * 0.47 * sqrt(2.0)
		FT._taper(k, k.st("bone"), [sp * (c - d * 0.04 + Vector3(0, 0.01, 0)), sp * (c + d * 0.05 + Vector3(0, 0.03, 0)), sp * (c + d * 0.1 + Vector3(0, 0.12, 0)),
				sp * (c + d * 0.08 + Vector3(0, 0.22, 0)), sp * (c + d * 0.02 + Vector3(0, 0.27, 0))], [0.035, 0.03, 0.022, 0.012, 0.0], FT.HORN, 8)
	k.box_shape(sp * Vector3(0, 0.08, 0), Vector3(0.94, 0.16, 0.94), sp.basis)
	k.box_shape(sp * Vector3(0.03, 0.42, 0), Vector3(0.46, 0.52, 0.46), sp.basis)
	# the idol and its coals
	_idol(k, Transform3D(Basis(Vector3.UP, -0.08), Vector3(0, 1.11, 0.015)))
	_coal_cup(k, Vector3(0.0, 1.11, 0.215), 17)
	B12.shrine_back(load("res://scripts/wayside_shrine.gd"), k, 2, nx, sp)
	_light(lt, Vector3(0, 1.5, 0.52), Vector3(0, 1.5, 0.1), HELL_LIGHT, 0.5, 3.2, 0.55)


static func _unholy_bone(k, lt: Dictionary) -> void:
	FT._crag(k, k.st("basalt"), 0.0, 0.18, 0.32, 0.27, BASALT, 5.1)
	k.cyl_shape(Vector3(0, 0.14, 0), 0.3, 0.28)
	_post_and_ledge(k, CHAR, true)
	var bx := Transform3D(Basis.from_euler(Vector3(0, 0.07, -0.045)), Vector3(0, 1.12, 0))
	_box_niche(k, bx, CHAR, OXBLOOD)
	# two pairs of ribs arching over the front, meeting at a knuckle of spine
	var b: SurfaceTool = k.st("bone")
	for e: Array in [[0.4, 0.98, 0.25, 0.032], [0.33, 0.86, 0.3, 0.026]]:
		var w: float = e[0]
		var top: float = e[1]
		var z: float = e[2]
		for sx: float in [-1.0, 1.0]:
			var pts := []
			for j in 9:
				var t := j / 8.0
				var a := t * PI * 0.5
				pts.append(bx * Vector3(sx * (w * cos(a) + 0.03 * sin(t * PI)), top * sin(a) * (0.94 + 0.06 * t), z + 0.05 * sin(t * PI)))
			FT._taper(k, b, pts, [float(e[3]) * 1.2, e[3], e[3], e[3], e[3], float(e[3]) * 0.9, float(e[3]) * 0.85, float(e[3]) * 0.8, float(e[3]) * 0.9], FT.BONE, 8)
		k.blob(b, bx * Vector3(0, top, z), Vector3(0.05, 0.04, 0.045), FT.BONE, 6, 10)
	# the roof: charred boards, bone teeth along the ridge, a great horned skull on the gable
	var rx := bx * Transform3D(Basis(), Vector3(0, 0.97, 0))
	_gable(k, "wood", rx, 0.4, 0.36, 0.24, CHAR.lightened(0.04))
	_roof(k, "wood", rx, 0.4, 0.36, 0.66, 0.035, 0.1, CHAR, true)
	var apex := rx * Vector3(0, 0.36, 0)
	k.board(k.st("wood"), apex + rx.basis * Vector3(0, 0.035, 0), Vector3(0.07, 0.05, 0.7), CHAR.darkened(0.15), rx.basis)
	for j in 6:
		var p := rx * Vector3(0, 0.42, -0.27 + j * 0.09)
		var up := rx.basis * Vector3.UP
		FT._taper(k, b, [p, p + up * 0.04 + rx.basis * Vector3(0, 0, 0.01), p + up * 0.085 + rx.basis * Vector3(0, 0, 0.025)], [0.018, 0.012, 0.0], FT.BONE, 6)
	FT._skull(k, rx * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.34, 0.3)), HL.EYE, 0.3)
	k.box_shape(rx * Vector3(0, 0.38, 0.33), Vector3(0.3, 0.3, 0.2), rx.basis)
	_idol(k, Transform3D(Basis(Vector3.UP, 0.07), Vector3(0.01, 1.14, -0.02)))
	_coal_cup(k, Vector3(0.02, 1.14, 0.2), 29)
	B12.shrine_back(load("res://scripts/wayside_shrine.gd"), k, 3, bx, rx)
	_light(lt, Vector3(0, 1.5, 0.52), Vector3(0, 1.5, 0.1), HELL_LIGHT, 0.5, 3.2, 0.55)


# ---------------------------------------------------------------- shared parts

# The post looks (1 and 3): a post (oak; or charred and leaning, braced with bones) under a plank ledge, top at 1.14.
static func _post_and_ledge(k, col: Color, bones: bool) -> void:
	var w: SurfaceTool = k.st("wood")
	var post := Transform3D(Basis(Vector3.BACK, -0.05 if bones else 0.0), Vector3(0, 0.22, 0))
	k.board(w, post * Vector3(0, 0.45, 0), Vector3(0.18, 0.92, 0.18), col, post.basis, 0.012)
	k.box_shape(post * Vector3(0, 0.45, 0), Vector3(0.18, 0.92, 0.18), post.basis)
	var braces := [[Vector3(-0.08, 0.74, 0), Vector3(-0.37, 1.09, 0)], [Vector3(0.11, 0.74, 0), Vector3(0.39, 1.09, 0)],
			[Vector3(0.02, 0.72, 0.08), Vector3(0.03, 1.09, 0.36)]]
	for br: Array in braces:
		var a: Vector3 = br[0]
		var e: Vector3 = br[1]
		if bones:
			_bone(k, a, e, 0.026)
		else:
			var d := (e - a).normalized()
			var bas := Basis(d.cross(Vector3.BACK if absf(d.z) < 0.5 else Vector3.RIGHT).normalized(), d, Vector3.ZERO)
			bas.z = bas.x.cross(bas.y).normalized()
			bas.x = bas.y.cross(bas.z).normalized()
			k.board(w, (a + e) * 0.5, Vector3(0.07, a.distance_to(e) + 0.08, 0.07), col.darkened(0.05), bas, 0.008)
		k.box_shape((a + e) * 0.5, Vector3(0.06, a.distance_to(e), 0.06), _along(e - a))
	k.board(w, Vector3(0, 1.11, 0.08), Vector3(0.92, 0.06, 0.66), col.lightened(0.03), Basis(), 0.01)   # 1.08 .. 1.14
	k.box_shape(Vector3(0, 1.11, 0.08), Vector3(0.92, 0.06, 0.66))


# A board box open at the front (local: bottom middle at the origin, inside 0.66 x 0.92 x 0.4), a painted panel on its
# back wall. Boards stagger by a centimetre where they meet, so no two faces share a plane.
static func _box_niche(k, xf: Transform3D, col: Color, back: Color) -> void:
	var w: SurfaceTool = k.st("wood")
	var parts := [[Vector3(0, 0.4625, -0.205), Vector3(0.7, 0.925, 0.04)],           # back, 0.0 .. 0.925 (0.005 up)
			[Vector3(-0.35, 0.475, -0.01), Vector3(0.04, 0.95, 0.44)],               # sides, 0.0 .. 0.95
			[Vector3(0.35, 0.475, -0.01), Vector3(0.04, 0.95, 0.44)],
			[Vector3(0, 0.95, -0.005), Vector3(0.82, 0.04, 0.47)]]                   # top, 0.93 .. 0.97
	parts[0][0].y += 0.005
	for p: Array in parts:
		k.board(w, xf * (p[0] as Vector3), p[1], col.darkened(0.03 * parts.find(p)), xf.basis, 0.008)
		k.box_shape(xf * (p[0] as Vector3), p[1], xf.basis)
	k.cbox(k.st("paint"), xf * Vector3(0, 0.47, -0.179), Vector3(0.64, 0.88, 0.012), 0.003, back, xf.basis)


# A golden halo standing on a stem, a star in it (the holy looks' gable).
static func _halo_finial(k, base: Vector3) -> void:
	var g: SurfaceTool = k.st("gold")
	k.bar(g, base, base + Vector3(0, 0.12, 0), 0.013, FT.GOLD, 8)
	k.blob(g, base + Vector3(0, 0.01, 0), Vector3(0.028, 0.02, 0.028), FT.GOLD, 5, 10)
	k.torus(g, base + Vector3(0, 0.22, 0), Vector3.BACK, 0.09, 0.014, FT.GOLD, 28, 6)
	HL._star(k, g, base + Vector3(0, 0.22, 0), Vector3.RIGHT, Vector3.UP, 0.055, FT.GOLD)


# A marble angel at prayer (local: feet at the origin, facing +z; sc 1 is about 1.6 m to the halo): a flared, folded
# gown (the fountains' angel's), head bowed, hands pressed together at her breast, golden wings half raised (holy
# lights' wings: each feather tilted from the next, so none share a plane), a golden halo behind her head.
static func _angel(k, at: Vector3, sc: float) -> void:
	var s: SurfaceTool = k.st("stone")
	var g: SurfaceTool = k.st("gold")
	var M := FT.MARBLE
	var xf := Transform3D(Basis.from_scale(Vector3.ONE * sc), at)
	var robe := func(a: float) -> float: return absf(sin(a * 7.0)) - 0.5
	var squash := Basis.from_scale(Vector3(sc, sc, sc * 0.78))
	k.lathe(s, [[0.0, 0.0, M], [0.3, 0.0, null, true, 0.1], [0.295, 0.05, null, false, 0.1], [0.24, 0.32, null, false, 0.08],
			[0.19, 0.62, null, false, 0.05], [0.158, 0.8, null, false, 0.03], [0.128, 0.88, null, false, 0.02], [0.142, 0.98, null, false, 0.01],
			[0.158, 1.07, null, false, 0.0], [0.155, 1.15], [0.1, 1.215], [0.0, 1.23]], 32, at, robe, squash)
	for sx: float in [-1.0, 1.0]:
		FT._blob(k, s, xf, Vector3(0.07 * sx, 0.025, 0.215), Vector3(0.04, 0.025, 0.06), M, 4, 8)
	k.lathe(g, [[0.122, 0.85, FT.GOLD], [0.136, 0.862], [0.136, 0.895], [0.122, 0.907]], 32, at, Callable(), squash)
	FT._blob(k, s, xf, Vector3(0, 1.165, -0.005), Vector3(0.19, 0.06, 0.1), M, 6, 14)
	k.lathe(s, [[0.045, 1.19, M], [0.042, 1.25], [0.041, 1.33]], 12, at, Callable(), Basis.from_scale(Vector3.ONE * sc))
	# the head, bowed a little: face, hair gathered back into a fall, nose and chin
	var hx := xf * Transform3D(Basis(Vector3.RIGHT, 0.24), Vector3(0, 1.3, 0))
	FT._blob(k, s, hx, Vector3(0, 0.09, 0.006), Vector3(0.075, 0.095, 0.085), M, 10, 14)
	FT._blob(k, s, hx, Vector3(0, 0.115, -0.016), Vector3(0.085, 0.09, 0.09), M.darkened(0.05), 9, 14)
	FT._blob(k, s, xf, Vector3(0, 1.28, -0.07), Vector3(0.09, 0.15, 0.05), M.darkened(0.05), 8, 12)
	FT._blob(k, s, hx, Vector3(0, 0.085, 0.086), Vector3(0.012, 0.022, 0.018), M, 4, 8)
	FT._blob(k, s, hx, Vector3(0, 0.025, 0.062), Vector3(0.028, 0.02, 0.02), M, 4, 8)
	# arms in wide sleeves, forearms rising to the hands pressed together
	for sx: float in [-1.0, 1.0]:
		var shp := xf * Vector3(0.16 * sx, 1.15, -0.01)
		var elb := xf * Vector3(0.19 * sx, 0.96, 0.06)
		var wri := xf * Vector3(0.04 * sx, 1.04, 0.19)
		FT._taper(k, s, [shp, elb], [0.05 * sc, 0.056 * sc], M, 10)
		FT._taper(k, s, [elb, elb.lerp(wri, 0.6), wri], [0.055 * sc, 0.062 * sc, 0.066 * sc], M, 10)
		FT._blob(k, s, xf, Vector3(0.014 * sx, 1.11, 0.205), Vector3(0.016, 0.06, 0.034), M, 5, 8)
	# halo and wings
	k.torus(g, hx * Vector3(0, 0.13, -0.11), hx.basis * Vector3(0, 0.3, 1.0), 0.13 * sc, 0.014 * sc, FT.GOLD, 28, 6)
	for sx: float in [-1.0, 1.0]:
		HL._wing(k, g, xf * Vector3(0.07 * sx, 1.16, -0.1), Vector3(0.62 * sx, 0.4, -0.67), Vector3(0.1 * sx, 1.0, -0.2), 1.1 * sc, FT.GOLD)
	k.box_shape(xf * Vector3(0, 0.7, 0), Vector3(0.5, 1.4, 0.45) * sc)


# The horned idol (local: sitting on the origin, facing +z, about 0.76 m to its horn tips): a squat iron body with
# crossed legs, a pot belly, heavy shoulders and clawed hands on its knees; a horned bone skull with ember eyes.
static func _idol(k, xf: Transform3D) -> void:
	var s: SurfaceTool = k.st("iron")
	var b: SurfaceTool = k.st("bone")
	FT._blob(k, s, xf, Vector3(0, 0.055, 0.02), Vector3(0.17, 0.055, 0.12), IRON, 6, 12)
	for sx: float in [-1.0, 1.0]:
		FT._blob(k, s, xf, Vector3(0.095 * sx, 0.065, 0.075), Vector3(0.075, 0.052, 0.095), IRON, 6, 10)
	FT._blob(k, s, xf, Vector3(0, 0.21, -0.015), Vector3(0.12, 0.155, 0.085), IRON, 8, 12)
	FT._blob(k, s, xf, Vector3(0, 0.15, 0.03), Vector3(0.1, 0.08, 0.075), IRON, 6, 12)
	FT._blob(k, s, xf, Vector3(0, 0.35, 0.0), Vector3(0.05, 0.05, 0.05), IRON, 5, 8)
	for sx: float in [-1.0, 1.0]:
		FT._blob(k, s, xf, Vector3(0.12 * sx, 0.31, -0.02), Vector3(0.065, 0.055, 0.06), IRON, 6, 10)
		FT._taper(k, s, [xf * Vector3(0.13 * sx, 0.3, -0.01), xf * Vector3(0.165 * sx, 0.19, 0.04), xf * Vector3(0.115 * sx, 0.105, 0.11)],
				[0.04, 0.034, 0.03], IRON, 8)
		FT._blob(k, s, xf, Vector3(0.11 * sx, 0.1, 0.125), Vector3(0.036, 0.026, 0.04), IRON, 5, 8)
		for c in 3:
			var cx := 0.11 * sx + (c - 1) * 0.02
			FT._taper(k, b, [xf * Vector3(cx, 0.1, 0.15), xf * Vector3(cx, 0.08, 0.175), xf * Vector3(cx, 0.05, 0.18)], [0.008, 0.006, 0.0], FT.HORN, 5)
	FT._skull(k, xf * Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 0.45, 0.01)), HL.EYE, 0.42)


# A little iron cup of glowing coals with a low flame over them (holy_lights' coals and flame: slow, under the glow).
static func _coal_cup(k, at: Vector3, seed: int) -> void:
	k.lathe(k.st("iron"), [[0.0, 0.0, IRON], [0.045, 0.0, null, true], [0.06, 0.03], [0.066, 0.055, null, true], [0.058, 0.06],
			[0.05, 0.036, null, true], [0.0, 0.03]], 16, at)
	HL._coals(k, at + Vector3(0, 0.03, 0), 0.042, 6, 0.017, seed)
	HL._flame(k, "flame_hell", at + Vector3(0, 0.045, 0), 0.1, 0.022, 0.37, 8)


# A long bone from a to b: a shaft, knobbed at both ends.
static func _bone(k, a: Vector3, e: Vector3, r: float) -> void:
	var s: SurfaceTool = k.st("bone")
	var d := (e - a).normalized()
	var side := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	FT._taper(k, s, [a, a.lerp(e, 0.15), a.lerp(e, 0.5), a.lerp(e, 0.85), e], [r * 1.1, r * 0.8, r * 0.7, r * 0.8, r * 1.1], FT.BONE, 8)
	for p: Vector3 in [a, e]:
		for sg: float in [-1.0, 1.0]:
			k.blob(s, p + side * r * 0.7 * sg, Vector3.ONE * r * 1.15, FT.BONE.darkened(0.04), 5, 8)


# A basis whose y runs along v (for a box shape along a brace).
static func _along(v: Vector3) -> Basis:
	var y := v.normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y).normalized())


# A box (chamfered), and its collision unless told not.
static func _box(k, part: String, xf: Transform3D, c: Vector3, sz: Vector3, ch: float, col: Color, bas := Basis(), solid := true) -> void:
	k.cbox(k.st(part), xf * c, sz, ch, col, xf.basis * bas)
	if solid:
		k.box_shape(xf * c, sz, (xf.basis * bas).orthonormalized())


# The opening of an arch from (-ow/2, 0) up its left side to `spring`, over (round, or pointed: two arcs of 0.9 ow)
# and down to (ow/2, 0).
static func _arch(ow: float, spring: float, pointed: bool, n := 12) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(-ow * 0.5, 0.0)])
	if not pointed:
		for i in n + 1:
			var a := PI - PI * i / n
			pts.append(Vector2(cos(a), sin(a)) * ow * 0.5 + Vector2(0, spring))
	else:
		var R := ow * 0.9
		var cx := R - ow * 0.5
		var top := acos(-cx / R)
		var h := n / 2
		var left := PackedVector2Array()
		for i in h + 1:
			var a := PI - (PI - top) * i / h
			left.append(Vector2(cx + cos(a) * R, spring + sin(a) * R))
		pts.append_array(left)
		for i in range(h - 1, -1, -1):
			pts.append(Vector2(-left[i].x, left[i].y))
	pts.append(Vector2(ow * 0.5, 0.0))
	return pts


# A block w x h x d (local: its bottom middle at the origin, front +z) with an arched opening ow wide cut into its
# front from the bottom, `recess` deep (as deep as the block: right through it).
static func _arch_block(k, part: String, xf: Transform3D, w: float, h: float, d: float, ow: float, spring: float, recess: float,
		col: Color, pointed := false) -> void:
	var s: SurfaceTool = k.st(part)
	var arch := _arch(ow, spring, pointed)
	var zf := d * 0.5
	var zb := zf - recess
	var through := recess >= d - 0.0001
	var P := func(p: Vector2, z: float) -> Vector3: return xf * Vector3(p.x, p.y, z)
	var poly := func(pts: PackedVector2Array, z: float, out: Vector3) -> void:
		var idx := Geometry2D.triangulate_polygon(pts)
		k.grp(s)
		for t in range(0, idx.size(), 3):
			k.tri(s, P.call(pts[idx[t]], z), P.call(pts[idx[t + 1]], z), P.call(pts[idx[t + 2]], z), col, xf.basis * out)
	var front := PackedVector2Array([Vector2(-w * 0.5, 0.0)])
	front.append_array(arch)
	front.append_array(PackedVector2Array([Vector2(w * 0.5, 0.0), Vector2(w * 0.5, h), Vector2(-w * 0.5, h)]))
	poly.call(front, zf, Vector3.BACK)
	if through:
		poly.call(front, -zf, Vector3.FORWARD)
	else:
		poly.call(PackedVector2Array([Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0), Vector2(w * 0.5, h), Vector2(-w * 0.5, h)]), -zf, Vector3.FORWARD)
		poly.call(arch, zb, Vector3.BACK)
	# the reveal round the opening (one smooth run)
	k.grp(s)
	for i in arch.size() - 1:
		var a: Vector2 = arch[i]
		var b: Vector2 = arch[i + 1]
		var e := b - a
		var n2 := Vector2(e.y, -e.x).normalized()
		k.quad(s, P.call(a, zf), P.call(b, zf), P.call(b, zb), P.call(a, zb), col, xf.basis * Vector3(n2.x, n2.y, 0))
	# sides, top, bottom
	for sx: float in [-1.0, 1.0]:
		k.grp(s)
		k.quad(s, xf * Vector3(sx * w * 0.5, 0, -zf), xf * Vector3(sx * w * 0.5, 0, zf), xf * Vector3(sx * w * 0.5, h, zf),
				xf * Vector3(sx * w * 0.5, h, -zf), col, xf.basis * Vector3(sx, 0, 0))
		k.grp(s)
		var x0 := sx * w * 0.5
		var x1 := sx * ow * 0.5
		k.quad(s, xf * Vector3(x0, 0, -zf), xf * Vector3(x1, 0, -zf), xf * Vector3(x1, 0, zf), xf * Vector3(x0, 0, zf), col, xf.basis * Vector3.DOWN)
	k.grp(s)
	k.quad(s, xf * Vector3(-w * 0.5, h, -zf), xf * Vector3(w * 0.5, h, -zf), xf * Vector3(w * 0.5, h, zf), xf * Vector3(-w * 0.5, h, zf), col, xf.basis * Vector3.UP)
	if not through:
		k.grp(s)
		k.quad(s, xf * Vector3(-ow * 0.5, 0, -zf), xf * Vector3(ow * 0.5, 0, -zf), xf * Vector3(ow * 0.5, 0, zb), xf * Vector3(-ow * 0.5, 0, zb), col, xf.basis * Vector3.DOWN)


# The niche block's collision: its back, its two sides and the stone over the opening (`top` = the arch's top);
# the hollow stays open.
static func _niche_shapes(k, xf: Transform3D, w: float, h: float, d: float, ow: float, top: float, recess: float) -> void:
	var zb := d * 0.5 - recess
	var back := zb + d * 0.5
	k.box_shape(xf * Vector3(0, h * 0.5, (-d * 0.5 + zb) * 0.5), Vector3(w, h, back), xf.basis)
	var sw := (w - ow) * 0.5
	for sx: float in [-1.0, 1.0]:
		k.box_shape(xf * Vector3(sx * (ow * 0.5 + sw * 0.5), h * 0.5, (zb + d * 0.5) * 0.5), Vector3(sw, h, recess), xf.basis)
	k.box_shape(xf * Vector3(0, (top + h) * 0.5, (zb + d * 0.5) * 0.5), Vector3(ow, h - top, recess), xf.basis)


# The gable under a roof (local: its foot at the origin): a triangle hw each side, ph high, from -hz to hz.
static func _gable(k, part: String, xf: Transform3D, hw: float, ph: float, hz: float, col: Color) -> void:
	var up := xf.basis * Vector3.UP
	k.sweep(k.st(part), [Vector2(-hw, 0.0), Vector2(hw, 0.0), Vector2(0.0, ph)], [xf * Vector3(0, 0, -hz), xf * Vector3(0, 0, hz)], [up, up], col)
	k.box_shape(xf * Vector3(0, ph * 0.35, 0), Vector3(hw * 1.3, ph * 0.7, hz * 2.0), xf.basis)


# Two roof slabs on a gable (its foot at the origin of xf: eaves hw out, the ridge ph up), `depth` front to back,
# `over` past the eaves; they stop at the ridge (a ridge piece covers the join), so they never cross in one plane.
static func _roof(k, part: String, xf: Transform3D, hw: float, ph: float, depth: float, thick: float, over: float, col: Color, boards := false) -> void:
	var apex := Vector2(0, ph)
	for sg: float in [-1.0, 1.0]:
		var eave := Vector2(sg * hw, 0.0)
		var u := (eave - apex).normalized()
		var n := Vector2(sg * ph, hw).normalized()
		var ln := apex.distance_to(eave) + over
		var c2 := apex + u * (ln * 0.5) + n * (thick * 0.5 + 0.004)
		var bas := xf.basis * Basis(Vector3(u.x, u.y, 0), Vector3(n.x, n.y, 0), Vector3(0, 0, sg))
		var c := xf * Vector3(c2.x, c2.y, 0)
		var sz := Vector3(ln, thick, depth)
		if boards:
			k.board(k.st(part), c, sz, col, bas, 0.006)
		else:
			k.cbox(k.st(part), c, sz, 0.012, col, bas)
		k.box_shape(c, sz, bas.orthonormalized())


# A four-sided spire (local: its foot at the origin): rows = [[height, half width], ...], the faces turning by `twist`
# (radians) on the way up and its tip leaning `lean` toward +x. Its flat underside closes the eaves.
static func _spire(k, part: String, xf: Transform3D, rows: Array, twist: float, lean: float, col: Color) -> void:
	var s: SurfaceTool = k.st(part)
	var y0: float = rows[0][0]
	var y1: float = rows[rows.size() - 1][0]
	var rings := []
	var mids := []
	for r: Array in rows:
		var t := (float(r[0]) - y0) / (y1 - y0)
		var ring := []
		for j in 4:
			var a := PI * 0.25 + PI * 0.5 * j + twist * t
			ring.append(xf * Vector3(cos(a) * float(r[1]) * sqrt(2.0) + lean * t * t, float(r[0]), sin(a) * float(r[1]) * sqrt(2.0)))
		rings.append(ring)
		mids.append(xf * Vector3(lean * t * t, float(r[0]), 0))
	for j in 4:
		var j1 := (j + 1) % 4
		k.grp(s)
		for i in rows.size() - 1:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i][j1]
			var c: Vector3 = rings[i + 1][j1]
			var d: Vector3 = rings[i + 1][j]
			var out: Vector3 = (a + b + c + d) * 0.25 - ((mids[i] as Vector3) + (mids[i + 1] as Vector3)) * 0.5
			if c.distance_to(d) < 0.0001:
				k.tri(s, a, b, c, col, out)
			else:
				k.quad(s, a, b, c, d, col, out)
	k.grp(s)
	k.quad(s, rings[0][0], rings[0][1], rings[0][2], rings[0][3], col, xf.basis * Vector3.DOWN)
