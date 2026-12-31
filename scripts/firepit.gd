# Backyard fire pits (Dec 22): three "building" kinds, structures you can't be. A ring of stacked stone, a square one of
# pavers round a steel liner, a steel bowl on its foot; three looks each.
# The fire is burning, out, or lit from dusk to dawn: the map piece's "fire" (absent: burning; "out"; "dusk"), Creative's
# Fire row, set_fire(). Dusk is the lamps' own (lamp.gd `darkness`, which graphics.gd sets from the map's time of day or its
# clock-driven cycle), so every player's pit lights at the same moment with nothing sent. A power link turns it over
# (power_links.gd: "burns / goes out"), and back.
# It burns with the shared fire (flame_fx.gd) and hurts nobody, like the braziers, torches and campfires. One small light,
# no shadow. Out: the flames and the light are gone, the coals lie gray.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
const MS = preload("res://scripts/medieval_shapes.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const HolyLights = preload("res://scripts/holy_lights.gd")
const PG = preload("res://scripts/playground.gd")
const Curves = preload("res://scripts/street_lamps.gd")

const KINDS := {"firepit_stone": "Fire pit, stacked stone ring", "firepit_paver": "Fire pit, square paver", "firepit_bowl": "Fire pit, steel bowl"}
const LOOKS := {
	"firepit_stone": ["Gray fieldstone", "Tan sandstone", "Dark slate"],
	"firepit_paver": ["Gray pavers", "Red brick", "Tan and charcoal"],
	"firepit_bowl": ["Weathered steel", "Black steel", "Copper"],
}
const FIRES := ["", "out", "dusk"]   # (the map's "fire": what Creative's row lists as FIRE_NAMES)
const FIRE_NAMES := ["Burning", "Out", "Dusk to dawn"]

# where the coals lie, how far they spread, how high the fire stands
const BED := {"firepit_stone": [0.2, 0.34, 0.62], "firepit_paver": [0.2, 0.33, 0.6], "firepit_bowl": [0.33, 0.33, 0.56]}
const LIGHT := Color(1.0, 0.62, 0.3)
const ENERGY := 1.5        # first guesses
const RANGE := 7.0
const MODES := {"p_stone": 0, "p_paver": 1, "p_ash": 2, "p_log": 3}   # (drawn by SHADER)
const CATCH := 1.8         # s it takes to flare up or die down

static var _cache := {}
static var _cold: StandardMaterial3D
static var _mats := {}
static var _shader: Shader


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func size(kind: String) -> Vector3:
	return _built(kind, 0)[2]


# A placed piece's "fire" as the map may hold it ("" = burning: left out).
static func clean_fire(v) -> String:
	return v if typeof(v) == TYPE_STRING and v in FIRES else ""


static func set_fire(n: Node, fire) -> void:
	if n is Pit:
		(n as Pit).set_fire(clean_fire(fire))


# A power link: the other way round while it is on.
static func flip(n: Node, on: bool) -> void:
	if n is Pit:
		(n as Pit).flipped = on


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, looks(kind).size() - 1)
	var c: Array = _built(kind, look)
	var root := Pit.new()
	root.name = "Firepit"
	root.dead = cold()
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		if e[0] == "coals":
			mi.set_meta("no_grime", true)
			root.coals = mi
		elif e[0] == "flames":
			mi.material_override = FlameFX.material("fire")
			FlameFX.dress(mi)
			mi.position.y = BED[kind][0]
			root.flames = mi
		else:
			mi.material_override = material(e[0])
			if FK.owns(e[0]):
				FK.dress(mi, e[0])
		root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in c[1]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	var l := OmniLight3D.new()
	l.name = "Light"
	l.light_color = LIGHT
	l.omni_range = RANGE
	l.shadow_enabled = false
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = Vector3(0, float(BED[kind][0]) + 0.75, 0)
	root.light = l
	root.add_child(l)
	root.show_at(1.0)
	return root


# Every material of its own (fx_warmup.gd draws each once before a round).
static func materials() -> Array:
	return MODES.keys().map(material) + [cold()]


static func material(bucket: String) -> Material:
	if FK.owns(bucket):
		return FK.material(bucket)
	if not _mats.has(bucket):
		if _shader == null:
			_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("mode", MODES[bucket])
		_mats[bucket] = m
	return _mats[bucket]


static func cold() -> StandardMaterial3D:
	if _cold == null:
		_cold = StandardMaterial3D.new()
		_cold.albedo_color = Color(0.2, 0.195, 0.19)
		_cold.roughness = 1.0
		_cold.metallic_specular = 0.1
	return _cold


class Pit extends Node3D:
	const Lights = preload("res://scripts/lamp.gd")
	var fire := ""          # "", "out", "dusk"
	var flipped := false    # (a power link has turned it over)
	var coals: MeshInstance3D
	var flames: MeshInstance3D
	var light: OmniLight3D
	var dead: Material      # (the coals' look when it is out)
	var level := -1.0       # 0 out .. 1 burning
	var _shown := -1.0

	func set_fire(f: String) -> void:
		fire = f
		level = -1.0
		_process(0.0)

	func burning() -> bool:
		var on := fire != "out" and (fire != "dusk" or Lights.darkness >= Lights.DUSK)
		return on != flipped

	func _process(delta: float) -> void:
		var want := 1.0 if burning() else 0.0
		level = want if level < 0.0 else move_toward(level, want, delta / CATCH)
		show_at(level)

	# How high it burns. (The light only breathes, slowly: flicker safety, lamp.gd.)
	func show_at(v: float) -> void:
		if v <= 0.0 and _shown == 0.0:
			return
		if (v > 0.0) != (_shown > 0.0) or _shown < 0.0:
			flames.visible = v > 0.0
			light.visible = v > 0.0
			coals.material_override = HolyLights.material("coals") if v > 0.0 else dead
		if v != _shown:
			flames.scale = Vector3(lerpf(0.55, 1.0, v), maxf(v, 0.05), lerpf(0.55, 1.0, v))
		_shown = v
		if v > 0.0:
			var t := Time.get_unix_time_from_system() if is_inside_tree() else 0.0
			light.light_energy = ENERGY * v * (0.93 + 0.05 * sin(t * 1.9) + 0.02 * sin(t * 3.1 + 1.0))


# [[bucket, mesh], ...], [[shape, transform], ...], size
static func _built(kind: String, look: int) -> Array:
	var key := "%s%d" % [kind, look]
	if _cache.has(key):
		return _cache[key]
	var k := {}
	var shapes := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 122216 + KINDS.keys().find(kind) * 10
	match kind:
		"firepit_stone": _stone(k, shapes, look, rng)
		"firepit_paver": _paver(k, shapes, look, rng)
		_: _bowl(k, shapes, look, rng)
	var bed: Array = BED[kind]
	_logs(k, float(bed[0]), float(bed[1]), rng)
	_cyl(shapes, Vector3(0, float(bed[0]) + 0.1, 0), 0.2, 0.26)   # (the logs)
	var meshes := []
	var names := k.keys()
	names.sort()
	var box := AABB()
	for b: String in names:
		var mesh := CP._end(k[b], true)
		if mesh.get_surface_count() == 0:
			continue
		box = mesh.get_aabb() if meshes.is_empty() else box.merge(mesh.get_aabb())
		meshes.append([b, mesh])
	var kit = PG.Kit.new()
	HolyLights._coals(kit, Vector3(0, float(bed[0]) + 0.005, 0), float(bed[1]) * 0.8, 26, 0.05, 11)
	meshes.append(["coals", kit.done()["parts"][0][1]])
	var st := FlameFX.begin()
	FlameFX.bed(st, Vector3.ZERO, float(bed[1]) * 0.72, float(bed[1]) * 0.72, float(bed[2]), 0.37, {"embers": 0.7})
	meshes.append(["flames", st.commit()])
	_cache[key] = [meshes, shapes, Vector3(box.size.x, box.end.y, box.size.z)]
	return _cache[key]


static func _box(shapes: Array, c: Vector3, s: Vector3, bas := Basis()) -> void:
	var b := BoxShape3D.new()
	b.size = s
	shapes.append([b, Transform3D(bas, c)])


static func _cyl(shapes: Array, c: Vector3, r: float, h: float) -> void:
	var b := CylinderShape3D.new()
	b.radius = r
	b.height = h
	shapes.append([b, Transform3D(Basis(), c)])


static func _tone(col: Color, rng: RandomNumberGenerator, by := 0.14) -> Color:
	var c := col.lightened(rng.randf_range(0.0, by)) if rng.randf() < 0.5 else col.darkened(rng.randf_range(0.0, by * 1.2))
	c.a = col.a
	return c


# ---------------------------------------------------------------- the pits

# Three courses of rough stones, no joint over another, flat cap stones on top, a bed of ash inside.
static func _stone(k: Dictionary, shapes: Array, look: int, rng: RandomNumberGenerator) -> void:
	var cols: Array = [[Color(0.5, 0.49, 0.47), Color(0.42, 0.42, 0.42), Color(0.57, 0.54, 0.49)], [Color(0.71, 0.58, 0.42), Color(0.64, 0.5, 0.35), Color(0.77, 0.66, 0.5)],
			[Color(0.27, 0.28, 0.3), Color(0.22, 0.23, 0.25), Color(0.33, 0.33, 0.35)]][look]
	var st: SurfaceTool = FK.s(k, "p_stone")
	var mid := 0.52
	var y := -0.03
	for course in 3:
		var h: float = [0.15, 0.125, 0.115][course]
		var n: int = [13, 14, 13][course]
		var a := rng.randf() * TAU
		for i in n:
			var share := TAU / n
			var am := a + share * (i + 0.5)
			var deep := rng.randf_range(0.175, 0.205)
			_ring_stone(st, am + rng.randf_range(-0.006, 0.006), mid + rng.randf_range(-0.012, 0.016), y + h * 0.5, Vector3(share * 0.975, h * rng.randf_range(0.95, 0.99), deep), 0.03, _tone(cols[rng.randi() % 3], rng), rng.randf(), 0.02)
		y += h
	# the cap: broad flat stones, hanging over a little both ways
	var n := 11
	for i in n:
		_ring_stone(st, TAU * (i + 0.5) / n, mid + rng.randf_range(-0.006, 0.006), y + 0.028, Vector3(TAU / n * rng.randf_range(0.955, 0.98), 0.056, 0.25), 0.018, _tone(cols[2], rng, 0.1), rng.randf(), 0.012)
	_ash(k, 0.46, float(BED["firepit_stone"][0]))
	var top := y + 0.056
	for i in 12:
		var am := TAU * (i + 0.5) / 12.0
		var d := Vector3(cos(am), 0, sin(am))
		_box(shapes, d * mid + Vector3(0, top * 0.5, 0), Vector3(0.345, top, 0.23), Basis(Vector3(-d.z, 0, d.x), Vector3.UP, Vector3(-d.z, 0, d.x).cross(Vector3.UP)))
	_cyl(shapes, Vector3(0, 0.1, 0), 0.44, 0.2)


# A stone of a ring: FK.chunk's soft-cornered box bent round the middle, so its sides point at it and it never runs into the
# next one. arc.x: how much of the circle it takes (radians); arc.y, arc.z: its height and depth in metres.
static func _ring_stone(st: SurfaceTool, am: float, mid: float, y: float, arc: Vector3, r: float, col: Color, seed: float, wob: float) -> void:
	var h := Vector3(arc.x * mid, arc.y, arc.z) * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.98)
	FK.grp(st, seed)
	for f in 6:
		var ax := f / 2
		var sg := 1.0 if f % 2 == 0 else -1.0
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		var cuts := func(half: float) -> Array:
			var e := r / half
			return [-1.0, -1.0 + e * 0.42, -1.0 + e, 0.0, 1.0 - e, 1.0 - e * 0.42, 1.0]
		var cu: Array = cuts.call(h[u])
		var cw: Array = cuts.call(h[w])
		var pt := func(a: float, b: float) -> Array:
			var p := Vector3.ZERO
			p[ax] = sg * h[ax]
			p[u] = a * h[u]
			p[w] = b * h[w]
			var core := Vector3(clampf(p.x, -h.x + r, h.x - r), clampf(p.y, -h.y + r, h.y - r), clampf(p.z, -h.z + r, h.z - r))
			var q := core + (p - core).normalized() * r
			# rough: higher and lower, deeper and shallower, never wider (its neighbour is there)
			var n := sin(q.x * 47.0 + seed * 20.0) * cos(q.z * 39.0 + seed * 7.0) + 0.6 * sin(q.x * 23.0 + q.y * 61.0 + seed * 9.0)
			q.z *= 1.0 + wob * 3.0 * n
			q.x *= 1.0 - wob * (1.0 + 0.6 * n)
			var ang := am + q.x / mid
			return [Vector3(cos(ang) * (mid + q.z), y + q.y, sin(ang) * (mid + q.z)), col, Vector2(a, b)]
		for i in cu.size() - 1:
			for j in cu.size() - 1:
				var mm: Vector3 = pt.call((cu[i] + cu[i + 1]) * 0.5, (cw[j] + cw[j + 1]) * 0.5)[0]
				FK.quad(st, pt.call(cu[i], cw[j]), pt.call(cu[i + 1], cw[j]), pt.call(cu[i + 1], cw[j + 1]), pt.call(cu[i], cw[j + 1]), mm - Vector3(cos(am) * mid, y, sin(am) * mid))


# Square: three courses of blocks laid in running bond, a cap of smooth slabs mitred at the corners, a steel liner.
static func _paver(k: Dictionary, shapes: Array, look: int, rng: RandomNumberGenerator) -> void:
	var body: Color = [Color(0.55, 0.55, 0.54), Color(0.55, 0.23, 0.17), Color(0.72, 0.62, 0.48)][look]
	var cap: Color = [Color(0.4, 0.4, 0.41), Color(0.66, 0.6, 0.52), Color(0.25, 0.25, 0.27)][look]
	var st: SurfaceTool = FK.s(k, "p_paver")
	var half := 0.56     # to the outside of the blocks
	var deep := 0.15
	var y := -0.03
	var bond: int = 4 if look != 1 else 5
	var courses: int = 3 if look != 1 else 5
	var h := 0.42 / courses
	for course in courses:
		for side in 4:
			var turn := Basis(Vector3.UP, PI * 0.5 * side)
			# each side runs from one corner to a block short of the next: the corners lock, course by course
			var from := -half if course % 2 == 0 else -half + deep
			var ln := half * 2.0 - deep
			var x := from
			for i in bond:
				var w := ln / bond
				FK.chunk(st, turn * Vector3(x + w * 0.5, y + h * 0.5, half - deep * 0.5), Vector3(w - 0.007, h - 0.006, deep - rng.randf_range(0.0, 0.006)), 0.012, _tone(body, rng, 0.12), turn, rng.randf(), 2)
				x += w
		y += h
	# the cap
	var out := half + 0.03
	var inn := half - deep - 0.03
	for side in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * side)
		_mitred(st, turn, inn, out, y + 0.0005, 0.05, _tone(cap, rng, 0.06), 0.35 + side * 0.13)
	# the liner: a square collar of black steel, seen inside
	var r := half - deep - 0.004
	var ir: SurfaceTool = FK.s(k, "x_iron")
	for side in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * side)
		FK.chunk(ir, turn * Vector3(0, y * 0.5 + 0.03, r - 0.005), Vector3(r * 2.0 - 0.012 if side % 2 == 0 else r * 2.0 - 0.032, y + 0.05, 0.01), 0.003, Color(0.13, 0.125, 0.12, 0.5), turn, 0.2 + side * 0.1, 2)
	_ash(k, r - 0.012, float(BED["firepit_paver"][0]), true)
	var top := y + 0.05
	for side in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * side)
		_box(shapes, turn * Vector3(0, top * 0.5, half - deep * 0.5), Vector3(half * 2.0 + 0.05, top, 0.2), turn)
	_box(shapes, Vector3(0, 0.1, 0), Vector3(r * 2.0, 0.2, r * 2.0))


# One side of the cap: a slab from inner to outer, its ends cut at 45 degrees with a joint of 5 mm, its edges eased.
static func _mitred(st: SurfaceTool, turn: Basis, inn: float, out: float, y: float, h: float, col: Color, seed: float) -> void:
	var e := 0.006
	var g := 0.0035
	var ring := func(i: float, o: float, yy: float) -> Array:   # (inner left, inner right, outer right, outer left)
		return [turn * Vector3(-i + g, yy, i), turn * Vector3(i - g, yy, i), turn * Vector3(o - g, yy, o), turn * Vector3(-o + g, yy, o)]
	var lv := [ring.call(inn + e, out - e, y), ring.call(inn, out, y + e), ring.call(inn, out, y + h - e), ring.call(inn + e, out - e, y + h)]
	var mid := turn * Vector3(0, 0, (inn + out) * 0.5)
	var face := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, o: Vector3) -> void:
		FK.grp(st, seed)
		FK.quad(st, [a, col, Vector2(-1, -1)], [b, col, Vector2(1, -1)], [c, col, Vector2(1, 1)], [d, col, Vector2(-1, 1)], o)
	face.call(lv[3][0], lv[3][1], lv[3][2], lv[3][3], Vector3.UP)
	face.call(lv[0][0], lv[0][1], lv[0][2], lv[0][3], Vector3.DOWN)
	for l in 3:
		for i in 4:
			var j := (i + 1) % 4
			var a: Vector3 = lv[l][i]
			var b: Vector3 = lv[l][j]
			var c: Vector3 = lv[l + 1][j]
			var d: Vector3 = lv[l + 1][i]
			var o := (b - a).cross(d - a).normalized()
			if o.dot((a + b) * 0.5 - mid - Vector3(0, y + h * 0.5, 0)) < 0.0:
				o = -o
			face.call(a, b, c, d, o)


# A dished steel bowl with a rolled rim and two handles, on a foot of three bent straps and a ring.
static func _bowl(k: Dictionary, shapes: Array, look: int, _rng: RandomNumberGenerator) -> void:
	var b: String = ["x_iron", "x_paint", "x_steel"][look]
	var col: Color = [Color(0.47, 0.25, 0.14, 0.9), Color(0.1, 0.1, 0.105, 0.35), Color(0.78, 0.45, 0.28, 0.45)][look]
	var leg: Color = [Color(0.36, 0.2, 0.12, 0.9), Color(0.09, 0.09, 0.095, 0.35), Color(0.16, 0.14, 0.13, 0.5)][look]
	var lb: String = ["x_iron", "x_paint", "x_iron"][look]
	MS._turn(FK.s(k, b), MS._at(Vector3.ZERO), [[0.0, 0.235, col], [0.14, 0.24], [0.27, 0.268], [0.38, 0.322], [0.455, 0.395], [0.49, 0.455], [0.505, 0.462], [0.516, 0.474], [0.514, 0.49], [0.5, 0.498], [0.484, 0.49],
			[0.474, 0.468], [0.438, 0.4], [0.365, 0.334], [0.262, 0.283], [0.13, 0.256], [0.0, 0.252]], 56, 0.3)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var d := Vector3(cos(a), 0, sin(a))
		var pts := Curves._curve([d * 0.33 + Vector3(0, 0.287, 0), d * 0.375 + Vector3(0, 0.25, 0), d * 0.385 + Vector3(0, 0.15, 0), d * 0.395 + Vector3(0, 0.05, 0), d * 0.43 + Vector3(0, 0.014, 0), d * 0.47 + Vector3(0, 0.012, 0)], 5)
		var radii := []
		for p in pts:
			radii.append(0.013)
		FK.sweep(FK.s(k, lb), pts, radii, leg, 10, 0.4 + 0.1 * i, Vector3.UP, true)
	MS._ring(k, Vector3(0, 0.1, 0), 0.392, 0.01, Basis(), "", 48)
	for sx: float in [-1.0, 1.0]:
		var pts := Curves._curve([Vector3(sx * 0.508, 0.475, -0.075), Vector3(sx * 0.56, 0.478, -0.07), Vector3(sx * 0.585, 0.48, -0.03), Vector3(sx * 0.585, 0.48, 0.03), Vector3(sx * 0.56, 0.478, 0.07), Vector3(sx * 0.508, 0.475, 0.075)], 5)
		var radii := []
		for p in pts:
			radii.append(0.0085)
		FK.sweep(FK.s(k, lb), pts, radii, leg, 8, 0.7, Vector3.UP, true)
	_ash(k, 0.335, float(BED["firepit_bowl"][0]), false, true)
	_cyl(shapes, Vector3(0, 0.36, 0), 0.4, 0.24)
	for i in 12:
		var am := TAU * (i + 0.5) / 12.0
		var d := Vector3(cos(am), 0, sin(am))
		_box(shapes, d * 0.46 + Vector3(0, 0.42, 0), Vector3(0.27, 0.15, 0.1), Basis(Vector3(-d.z, 0, d.x), Vector3.UP, Vector3(-d.z, 0, d.x).cross(Vector3.UP)))
	_cyl(shapes, Vector3(0, 0.12, 0), 0.4, 0.24)


# The bed: gray ash and cinders, a little humped; round, or square to a liner. `dish`: it lies in a bowl (no side to it).
static func _ash(k: Dictionary, r: float, y: float, square := false, dish := false) -> void:
	var col := Color(0.36, 0.35, 0.34)
	if square:
		FK.chunk(FK.s(k, "p_ash"), Vector3(0, y - 0.05, 0), Vector3(r * 2.0, 0.08, r * 2.0), 0.02, col, Basis(), 0.4, 2)
		return
	var foot := [[0.0, y - 0.05, col], [r * 0.55, y - 0.05], [r, y - 0.012]] if dish else [[0.0, y - 0.09, col], [r, y - 0.09], [r, y - 0.045]]
	MS._turn(FK.s(k, "p_ash"), MS._at(Vector3.ZERO), foot + [[r * 0.75, y - (0.006 if dish else 0.02)], [r * 0.4, y - 0.003], [0.0, y]], 28, 0.4)


# Split logs leaning together over the coals, their feet out by the wall, charred toward the top.
static func _logs(k: Dictionary, y: float, r: float, rng: RandomNumberGenerator) -> void:
	for i in 5:
		var a := TAU * i / 5.0 + rng.randf_range(-0.15, 0.15)
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var foot := d * r * 0.86 + Vector3(0, y + 0.03, 0)
		var head := -d * 0.035 + side * 0.045 + Vector3(0, y + 0.27 + 0.02 * (i % 3), 0)
		var rad := rng.randf_range(0.036, 0.046)
		var bark := Color(0.34, 0.26, 0.19)
		var pts := []
		var radii := []
		var cols := []
		for j in 6:
			var f := float(j) / 5.0
			pts.append(foot.lerp(head, f) + side * 0.008 * sin(f * 5.0 + i) + Vector3(0, 0.006 * sin(f * 7.0 + i * 2.0), 0))
			radii.append(rad * lerpf(1.0, 0.8, f) * (1.0 + 0.05 * sin(f * 11.0 + i)))
			cols.append(bark.lerp(Color(0.09, 0.085, 0.08), smoothstep(0.15, 0.7, f)))
		FK.sweep(FK.s(k, "p_log"), pts, radii, cols, 10, 0.1 + 0.17 * i, Vector3.UP, true)


# Stone (split faces, faint layers, specks), cast pavers and brick (a fine even grain, small pits), ash (soft, cinders in it)
# and burnt wood (long cracks, checked into scales where it is charred). All from the piece's own place, so nothing slides,
# with no axis picked (a stone may face any way); soot over whatever is near the fire. Colors as seen, turned linear once.
const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
varying vec3 lp;
varying float sd;
void vertex() { lp = VERTEX; sd = UV2.y * 37.0; }
float h3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
float seen(float freq, float w) { return 1.0 - smoothstep(0.25, 0.7, freq * w); }
void fragment() {
	float w = max(length(dFdx(lp)), length(dFdy(lp)));
	vec3 p = lp + sd * vec3(0.71, 0.37, 0.53);
	vec3 col = COLOR.rgb;
	float hh = 0.0;
	float rough = 0.93;
	float fine = mix(0.5, n3(p * 230.0), seen(230.0, w));
	float grit = mix(0.5, n3(p * 90.0), seen(90.0, w));
	if (mode == 0) {
		float lay = mix(0.5, n3(vec3(p.x * 6.0, p.y * 62.0 + 4.0 * n3(p * 7.0), p.z * 6.0)), seen(62.0, w));
		float big = n3(p * 8.0);
		float mid = n3(p * 27.0) * 0.6 + grit * 0.4;
		col *= 0.74 + 0.24 * big + 0.2 * mid + 0.1 * lay + 0.08 * (fine - 0.5);
		col = mix(col, col * vec3(1.12, 1.0, 0.86), smoothstep(0.55, 0.8, n3(p * 5.0 + 9.0)) * 0.5);
		col = mix(col, vec3(0.8, 0.79, 0.76), smoothstep(0.86, 0.94, n3(p * 150.0 + 3.0)) * 0.35 * seen(150.0, w));
		hh = big * 0.006 + mid * 0.006 + lay * 0.0028 + fine * 0.0006;
	} else if (mode == 1) {
		float pit = smoothstep(0.8, 0.9, n3(p * 95.0)) * seen(95.0, w);
		col *= 0.86 + 0.16 * n3(p * 6.0) + 0.1 * grit + 0.1 * (fine - 0.5);
		col *= 1.0 - 0.14 * pit;
		hh = grit * 0.0011 + fine * 0.0005 - pit * 0.0016;
	} else if (mode == 2) {
		float lump = n3(p * 34.0) * 0.6 + grit * 0.4;
		col *= 0.7 + 0.5 * lump + 0.12 * (fine - 0.5);
		col = mix(col, vec3(0.09, 0.085, 0.08), smoothstep(0.6, 0.72, n3(p * 21.0 + 5.0)) * 0.75);
		hh = lump * 0.006 + fine * 0.0008;
		rough = 1.0;
	} else {
		// u once round the log, v along it: long cracks, cross checks where it is black
		float char_ = 1.0 - smoothstep(0.1, 0.26, max(col.r, max(col.g, col.b)));
		float a = UV.x * 6.28318;
		vec3 q = vec3(cos(a) * 3.2, sin(a) * 3.2, UV.y * 3.0 + sd);
		float crack = abs(n3(q * vec3(1.6, 1.6, 0.9)) - 0.5) * 2.0;
		float cross_ = abs(n3(q * vec3(0.7, 0.7, 4.2) + 9.0) - 0.5) * 2.0;
		float cut = max(1.0 - smoothstep(0.03, 0.2, crack), (1.0 - smoothstep(0.03, 0.16, cross_)) * char_);
		float strand = mix(0.5, n3(q * vec3(7.0, 7.0, 0.8) + 3.0), seen(120.0, w));
		col *= 0.7 + 0.5 * strand + 0.12 * grit;
		col = mix(col, vec3(0.42, 0.41, 0.4), char_ * smoothstep(0.56, 0.75, n3(p * 26.0 + 2.0)) * 0.5);
		col *= 1.0 - 0.6 * cut;
		hh = strand * 0.0016 - cut * 0.005;
		rough = mix(0.9, 0.75, char_);
	}
	if (mode < 2) {   // soot, on what faces the fire
		float r = mode == 1 ? max(abs(lp.x), abs(lp.z)) : length(lp.xz);
		float soot = (1.0 - smoothstep(0.39, 0.47, r + 0.05 * (n3(lp * 14.0) - 0.5))) * smoothstep(0.1, 0.3, lp.y);
		col = mix(col, col * 0.3, soot * 0.8);
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.2;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(hh) * r1 + dFdy(hh) * r2);
	grad *= min(1.0, abs(det) * 0.9 / max(length(grad), 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
"""
