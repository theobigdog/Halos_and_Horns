# The toy chest and the toy train as things you can be (Dec 27). The giant nursery's own shapes (day_care_shapes.gd), a tenth as large and
# in moving parts; the giants themselves are structures and stay as they are (day_care_pieces.gd). A chest is as large as a real one. The
# engine is a big pull-along one: at the size its track would want, 19 cm, nobody could hit it (prop_library.gd SMALL).
# Laid out as yard_props.gd: Act_ nodes are what E moves. The chest stands shut and stays as it is left (TOGGLES: u 1 as built, 0 open);
# the train rolls out and back and ends as built. Every number here is a first guess.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
# (read when first asked for, not before the menu: they only make shapes)
static var Shapes: GDScript:
	get:
		if Shapes == null:
			Shapes = load("res://scripts/day_care_shapes.gd")
		return Shapes
static var Look: GDScript:
	get:
		if Look == null:
			Look = load("res://scripts/day_care_shaders.gd")
		return Look

const S := 0.1   # of the giant's size


# (One step round an edge is enough at this size, and keeps the chest inside a prop's 14,000 triangles.)
class Bag extends "res://scripts/day_care_kit.gd":
	func box(mat: String, c: Vector3, s: Vector3, r: float, col: Color, bas := Basis(), _steps := 2, rub := 0.09, grain := -1) -> void:
		super(mat, c, s, r, col, bas, 1, rub, grain)



# id: [label, size (measured: built_size()), E kind, its palette sections, whatever more its type says]
# ("shut" is the solid of one placed at #1, whatever that is called: prop_library.gd with_state. Here it is the open chest. Opened
# with E it keeps the solid it came with, as every prop that opens does.)
const SPECS := {
	"toy_chest_blue": ["Toy chest (blue)", Vector3(0.916, 0.408, 0.583), "n_lid", ["Playground", "Furniture"], {"shut": Vector3(0.916, 0.912, 0.6)}],
	"toy_chest_pink": ["Toy chest (pink)", Vector3(0.916, 0.408, 0.583), "n_lid", ["Playground", "Furniture"], {"shut": Vector3(0.916, 0.912, 0.6)}],
	"toy_train": ["Toy train", Vector3(0.21, 0.341, 0.53), "n_roll", ["Playground", "Decorations"], {}],
}
const LOOK := {"toy_chest_blue": 0, "toy_chest_pink": 1, "toy_train": 0}

static var _cache := {}
static var _mats := {}


static func has(t: String) -> bool:
	return SPECS.has(t)


static func act(id: String) -> String:
	return SPECS[id][2]


static func cats(id: String) -> Array:
	return (SPECS[id][3] as Array).duplicate() if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[id] = {"shape": "box", "size": s, "label": SPECS[id][0], "cat": SPECS[id][3][0], "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
		out[id].merge(SPECS[id][4])
	return out


static func make(id: String) -> Node3D:
	if not _cache.has(id):
		_cache[id] = _put_together(id)
	var c: Array = _cache[id]
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Act_Body"
	body.position = c[1]
	root.add_child(body)
	var nodes := {"Body": body}
	for part: String in c[2]:
		var n := Node3D.new()
		n.name = "Act_" + part
		n.transform = c[2][part]
		body.add_child(n)
		nodes[part] = n
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = "m_%s_%s" % [e[1], e[0]]
		mi.mesh = e[2]
		mi.material_override = material(e[0])
		mi.set_meta("clean", true)
		(nodes[e[1]] as Node3D).add_child(mi)
	return root


# [[material, part, mesh], ...], where the body goes (on the ground, centred), {part: where it is as built}, size
static func _put_together(id: String) -> Array:
	var bags := {"Body": Bag.new()}
	bags["Body"].seed_ = 0.41 + 0.29 * LOOK[id]
	var turn := Basis()
	var from := {}   # part -> where it is as the giant has it, in the giant's meters
	var at := {}     # part -> where it is as built, in ours
	if act(id) == "n_lid":
		for p: String in ["Lid", "StayL", "StayR"]:
			bags[p] = Bag.new()
			bags[p].seed_ = 0.13 + 0.17 * bags.size()
		Shapes._chest(bags["Body"], LOOK[id], bags)
		from["Lid"] = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-9.0)), _hinge() / S)
		# (the lid's back is its top now: a cloud and two stars on it, upright for who stands in front)
		var top: Transform3D = from["Lid"] * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 2.7, -0.305))
		bags["Lid"].plate("paint", top, Shapes.cloud(3.6), 0.05, 0.018, Shapes.WHITE)
		for q: Array in [[-3.1, 0.9, 0.36], [3.0, -0.9, 0.42]]:
			bags["Lid"].plate("paint", top * Transform3D(Basis(Vector3.BACK, float(q[0])), Vector3(q[0], q[1], 0)), Shapes.star(q[2]), 0.045, 0.016, Shapes.SUN)
		for s: float in [-1.0, 1.0]:
			from["StayL" if s < 0 else "StayR"] = _along(_foot(s) / S, from["Lid"] * (_eye(s) / S), 0.0)
		at = _places(1.0)
	else:
		turn = Basis(Vector3.UP, -PI * 0.5)   # (the giant runs toward +x; a prop looks toward +z)
		for p: String in ["AxleF", "AxleB", "Steam"]:
			bags[p] = Bag.new()
			bags[p].seed_ = 0.13 + 0.17 * bags.size()
		Shapes._train(bags["Body"], LOOK[id], bags)
		for p: String in ["AxleF", "AxleB"]:
			var x := 1.35 if p == "AxleF" else -1.35
			for s: float in [-1.0, 1.0]:   # (dots on the wheels, or nobody sees them turn)
				for i in 4:
					var a := TAU * i / 4.0
					bags[p].turn("paint", Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * s), Vector3(x + cos(a) * 0.235, 0.46 + sin(a) * 0.235, s * 0.855)), [[0.055, 0.0], [0.055, 0.03], [0.0, 0.035]], 10, Shapes.WHITE)
			from[p] = Transform3D(Basis(), Vector3(x, 0.46, 0))
		from["Steam"] = Transform3D(Basis(), Vector3(1.45, 3.3, 0))
		for p: String in from:
			at[p] = Transform3D(Basis(), turn * from[p].origin * S)
	var out := []
	var box := AABB()
	var first := true
	for p: String in bags:
		var back: Transform3D = (from[p] as Transform3D).affine_inverse() if from.has(p) else Transform3D()
		for m: Array in _small(bags[p], back, turn):
			out.append([m[0], p, m[1]])
			for v in (m[1] as ArrayMesh).get_faces():
				var w: Vector3 = at[p] * v if at.has(p) else v
				box = AABB(w, Vector3.ZERO) if first else box.expand(w)
				first = false
	return [out, -Vector3(box.get_center().x, box.position.y, box.get_center().z), at, box.size]


# A bag's meshes at our size, seen from their part's own place. (UVs stay the giant's meters: the substances are measured in those.)
static func _small(bag: RefCounted, back: Transform3D, turn: Basis) -> Array:
	for mat: String in bag.b:
		var o: Array = bag.b[mat]
		for i in o[0].size():
			o[0][i] = turn * (back * o[0][i]) * S
			o[1][i] = turn * (back.basis * o[1][i])
	return bag.meshes()


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][3]


# ---------------------------------------------------------------- the chest's lid and its two gold stays

static func _hinge() -> Vector3:
	return Vector3(0, Shapes.CHEST.y + 0.12, -Shapes.CHEST.z * 0.5 + 0.12) * S


static func _foot(s: float) -> Vector3:   # (where a stay stands on the rim)
	return Vector3(s * (Shapes.CHEST.x * 0.5 - 0.16), Shapes.CHEST.y + 0.1, 0.4) * S


static func _eye(s: float) -> Vector3:    # (where it holds the lid, from the hinge)
	return Vector3(s * (Shapes.CHEST.x * 0.5 - 0.16), 2.5, 0.02) * S


# From a to b along y; long: its own length (0: it is not drawn out or pushed together).
static func _along(a: Vector3, b: Vector3, long: float) -> Transform3D:
	var y := (b - a).normalized()
	var x := Vector3.RIGHT
	return Transform3D(Basis(x, y * (a.distance_to(b) / long if long > 0.0 else 1.0), x.cross(y)), a)


# Where the lid and its stays are, u from 1 (shut) to 0 (straight up: leaning back as the giant's does it would be in the wall behind).
# The stays slide into themselves.
static func _places(u: float) -> Dictionary:
	var lid := Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * u), _hinge())
	var out := {"Lid": lid}
	var as_made := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-9.0)), _hinge())
	for s: float in [-1.0, 1.0]:
		out["StayL" if s < 0 else "StayR"] = _along(_foot(s), lid * _eye(s), _foot(s).distance_to(as_made * _eye(s)))
	return out


# ---------------------------------------------------------------- materials

# The giant's own substances, their bumps brought down to our size (they are measured in the giant's meters).
static func material(name: String) -> Material:
	if FK.owns(name):
		return FK.material(name)
	if not _mats.has(name):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of((Look.CODE as String).replace("NOISE", Look.FS.NOISE).replace("CULL", "cull_back")
				.replace("lp = VERTEX;", "lp = VERTEX * %.1f;" % (1.0 / S)).replace("bump(nn, VERTEX, h)", "bump(nn, VERTEX, h * %.2f)" % S))
		m.set_shader_parameter("mode", Look.MODES[name])
		_mats[name] = m
	return _mats[name]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	return [material("paint"), material("beech")]


# ---------------------------------------------------------------- E

const TIME := {"n_lid": 0.75, "n_roll": 2.4}
const VERBS := {"n_lid": "open or shut", "n_roll": "roll"}
const TOGGLES := {"n_lid": ["shut", "open"]}   # what they are called at 1 and at 0
const FALL := 0.72     # of the way through, the lid lands
const WAY := 0.07      # m: how far the train rolls each way
const CLACKS := [0.12, 0.42, 0.72, 0.98, 1.24, 1.5, 1.76, 2.1]


# [when, sound (prop_anim_sounds.gd), dB]
static func sounds(kind: String) -> Array:
	return CLACKS.map(func(t: float) -> Array: return [t, "y_clack", -15.0 - 2.0 * (CLACKS.find(t) % 2)]) if kind == "n_roll" else []


# The same for a toggle (0..1 of its time); up: toward 1, so the lid comes down.
static func toggle_sounds(_kind: String, up: bool) -> Array:
	return [[FALL, "n_shut", -13.0], [0.96, "t_tap", -20.0]] if up else [[0.0, "creak", -14.0], [0.92, "t_tap", -15.0]]


# How far it has come, x of the way through: up it goes evenly, down it falls, hops once and lies.
static func ease_of(_kind: String, up: bool, x: float) -> float:
	if not up:
		return smoothstep(0.0, 1.0, x)
	return pow(x / FALL, 2.0) if x < FALL else 1.0 - 0.035 * sin(PI * clampf((x - FALL) / (0.96 - FALL), 0.0, 1.0))


static func toggle(_id: String, acts: Dictionary, u: float) -> void:
	var at := _places(u)
	for n: String in at:
		acts[n].transform = (acts[n] as Node3D).get_meta("rest") if u >= 1.0 else at[n]


static func pose(id: String, acts: Dictionary, t: float) -> void:
	for n: String in acts:   # (everything home first)
		acts[n].transform = (acts[n] as Node3D).get_meta("rest")
	var T: float = TIME[act(id)]
	if t <= 0.0 or t >= T:
		return
	# out, back past where it stood, and home; the wheels turn by what it rolls, the halo of steam hops with each half turn
	var far := WAY * sin(TAU * smoothstep(0.0, 1.0, t / T))
	var calm := sin(PI * t / T)
	acts["Body"].position += Vector3(0, 0, far)
	for n: String in ["AxleF", "AxleB"]:
		acts[n].basis = Basis(Vector3.RIGHT, far / (0.46 * S))
	acts["Steam"].position += Vector3(0, 0.022 * calm * absf(sin(TAU * t / 0.6)), 0)
