# Things for the garden and the beach that you can be (the Running List, Dec 22): birdhouses, beach umbrellas,
# folding chairs. Made as the sports things are
# (sports_props.gd: Act_ nodes, "@" places, "!" hidden parts); the shapes are in yard_shapes.gd. Every color of a thing is a
# prop of its own, in one row of Creative's palette (creative_menus.gd FAMILIES), so it scatters, copies and hides like any other.
# E: pose(id, acts, t) puts every Act_ node where it is t seconds in, and at the start and the end exactly as built.
# The ones that stay as they were left (TOGGLES; prop_anims.gd STATEFUL): toggle(id, acts, u), u from 1 (open, as built) to 0.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
const Umbrella = preload("res://scripts/yard_umbrella.gd")
const Chair = preload("res://scripts/yard_chair.gd")
# (an umbrella's solid is its foot and pole, open or furled: nobody is shoved when it opens over them, or stands on cloth.
# It is planted: nothing knocks it over. Real or disguise. "spread": how far its cloth reaches, for the scatter: main.gd _reach)
const PLANTED := {"shape": "cylinder", "radius": 0.27, "height": 2.23, "fixed": true, "spread": 1.05}
# (one placed folded has a slim solid of its own: prop_library.gd with_state. Folded or opened with E, a chair keeps the solid it
# came with, as every prop that opens does: nobody is pushed or caught in it.)
const FOLDS := {"shut": Vector3(0.494, 0.89, 0.149)}

# id: [label, size (measured: built_size()), E kind, its palette sections, whatever more its type says]
const SPECS := {
	"yard_birdhouse_cedar": ["Birdhouse (cedar)", Vector3(0.47, 1.58, 0.44), "y_bird", ["Plants/landscaping", "Decorations"], {}],
	"yard_birdhouse_barn": ["Birdhouse (little red barn)", Vector3(0.47, 1.58, 0.44), "y_bird", ["Plants/landscaping", "Decorations"], {}],
	"yard_birdhouse_cottage": ["Birdhouse (blue cottage)", Vector3(0.47, 1.58, 0.44), "y_bird", ["Plants/landscaping", "Decorations"], {}],
	"yard_umbrella_red": ["Beach umbrella (red and white)", Vector3(0.54, 2.23, 0.54), "y_shade", ["Playground", "Decorations"], PLANTED],
	"yard_umbrella_blue": ["Beach umbrella (blue and white)", Vector3(0.54, 2.23, 0.54), "y_shade", ["Playground", "Decorations"], PLANTED],
	"yard_umbrella_yellow": ["Beach umbrella (yellow and white)", Vector3(0.54, 2.23, 0.54), "y_shade", ["Playground", "Decorations"], PLANTED],
	"yard_umbrella_rainbow": ["Beach umbrella (rainbow)", Vector3(0.54, 2.23, 0.54), "y_shade", ["Playground", "Decorations"], PLANTED],
	"yard_chair_black": ["Folding chair (black)", Vector3(0.494, 0.764, 0.4975), "y_fold", ["Furniture", "Playground"], FOLDS],
	"yard_chair_white": ["Folding chair (white)", Vector3(0.494, 0.764, 0.4975), "y_fold", ["Furniture", "Playground"], FOLDS],
	"yard_chair_red": ["Folding chair (red)", Vector3(0.494, 0.764, 0.4975), "y_fold", ["Furniture", "Playground"], FOLDS],
	"yard_chair_blue": ["Folding chair (blue)", Vector3(0.494, 0.764, 0.4975), "y_fold", ["Furniture", "Playground"], FOLDS],
}

static var _cache := {}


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
		var d := {"shape": "box", "size": s, "label": SPECS[id][0], "cat": SPECS[id][3][0], "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
		d.merge(SPECS[id][4], true)
		if d["shape"] == "cylinder":
			d.erase("size")
		out[id] = d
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
		n.transform = c[2][part][0]
		n.visible = not c[2][part][1]
		body.add_child(n)
		nodes[part] = n
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = "m_%s_%s" % [e[1], e[0]]
		mi.mesh = e[2]
		mi.material_override = FK.material(e[0])
		FK.dress(mi, e[0])
		(nodes[e[1]] as Node3D).add_child(mi)
	for part: String in c[4]:   # (what bends: a plain mesh at rest, another one while it moves)
		var mi := MeshInstance3D.new()
		mi.name = "Act_" + part
		mi.mesh = c[4][part][1][0]
		mi.material_override = FK.material(c[4][part][0])
		FK.dress(mi, c[4][part][0])
		mi.set_meta("stages", c[4][part][1])
		body.add_child(mi)
	return root


# [[bucket, part, mesh], ...], where the body goes (on the ground, centred), {part: [its transform, hidden?]}, size
static func _put_together(id: String) -> Array:
	var k := {}
	load("res://scripts/yard_shapes.gd").build(id, k)
	var out := []
	var bends := {}
	var names := k.keys()
	names.sort()
	for b: String in names:
		if b[0] == "~":
			bends[b.substr(1)] = k[b]
		if b[0] == "x":
			var mesh := CP._end(k[b], true)
			if mesh.get_surface_count() > 0:
				out.append([b.get_slice(":", 0), b.get_slice(":", 1) if ":" in b else "Body", mesh])
	var box := AABB()
	var first := true
	var at := {}
	for e: Array in out:
		var hidden: bool = k.has("!" + e[1])
		if e[1] != "Body":
			at[e[1]] = [_at(k, e[1]), hidden]
		if hidden:
			continue
		var xf := _at(k, e[1])
		for v in (e[2] as ArrayMesh).get_faces():
			box = AABB(xf * v, Vector3.ZERO) if first else box.expand(xf * v)
			first = false
	return [out, -Vector3(box.get_center().x, box.position.y, box.get_center().z), at, box.size, bends]


static func _at(k: Dictionary, part: String) -> Transform3D:
	var a = k.get("@" + part, Vector3.ZERO)
	return a if a is Transform3D else Transform3D(Basis(), a)


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][3]


# ---------------------------------------------------------------- E

const TIME := {"y_bird": 3.9, "y_shade": 0.95, "y_fold": 0.8}
const VERBS := {"y_bird": "see who's home", "y_shade": "open or close", "y_fold": "fold or unfold"}
const TOGGLES := {"y_shade": ["open", "closed"], "y_fold": ["open", "folded"]}   # what they are called at 1 and at 0


# [when, sound (prop_anim_sounds.gd), dB]
static func sounds(kind: String) -> Array:
	match kind:
		"y_bird": return [[0.12, "y_flutter", -20.0], [1.2, "y_cheep", -13.0], [2.1, "y_chirps", -11.0], [3.05, "y_flutter", -15.0]]
	return []


# The same for a toggle, `opening` or not.
static func toggle_sounds(kind: String, opening: bool) -> Array:
	match kind:
		"y_shade": return [[0.0, "y_rustle", -15.0], [0.5, "y_fwump", -9.0], [0.86, "y_latch", -12.0]] if opening else [[0.0, "y_latch", -14.0], [0.08, "y_rustle", -11.0], [0.84, "y_strap", -16.0]]
		"y_fold": return [[0.0, "y_creak", -17.0], [0.86, "y_clank", -12.0]] if opening else [[0.0, "y_creak", -16.0], [0.88, "y_clank", -10.0]]
	return []


# How far a toggle has come, x (0..1) of the way through its time: an umbrella goes up slowly and snaps out, and comes down evenly.
static func ease_of(kind: String, opening: bool, x: float) -> float:
	if kind == "y_shade" and opening:
		return lerpf(0.42 * smoothstep(0.0, 0.62, x), 1.0, smoothstep(0.42, 0.92, x))
	return smoothstep(0.0, 1.0, x)


static func toggle(id: String, acts: Dictionary, u: float) -> void:
	match act(id):
		"y_shade":
			for n: String in ["Canopy", "Frame"]:
				var mi: MeshInstance3D = acts[n]
				var st: Array = mi.get_meta("stages")
				var m: ArrayMesh = st[0] if u >= 1.0 else (st[1] if u <= 0.0 else st[2])
				if mi.mesh != m:
					mi.mesh = m
				if m == st[2]:
					var w := Umbrella.weights(u)
					for i in w.size():
						mi.set_blend_shape_value(i, w[i])
			(acts["Strap"] as Node3D).visible = u <= 0.0   # (tied up when it is all the way down)
		"y_fold":
			if u >= 1.0:
				for n: String in ["Frame", "Seat", "Rear", "Link"]:
					acts[n].transform = (acts[n] as Node3D).get_meta("rest")
				return
			var at := Chair.places(u)
			for n: String in at:
				acts[n].transform = at[n]


static func _hump(t: float, a: float, b: float) -> float:   # (0 outside a..b, a smooth 0 > 1 > 0 inside)
	return sin(PI * clampf((t - a) / (b - a), 0.0, 1.0))


# From one value to the next at each [when, to], as a bird moves its head: still, then all at once.
static func _snaps(t: float, from: float, steps: Array, quick := 0.09) -> float:
	var v := from
	for s: Array in steps:
		v = lerpf(v, s[1], smoothstep(float(s[0]), float(s[0]) + quick, t))
	return v


static func pose(id: String, acts: Dictionary, t: float) -> void:
	var kind := act(id)
	for n: String in acts:   # (everything home first)
		var nd: Node3D = acts[n]
		nd.transform = nd.get_meta("rest")
		nd.visible = nd.get_meta("shown", true)
	if t <= 0.0 or t >= float(TIME[kind]):
		return
	match kind:
		"y_bird": _bird(acts, t)


# Up from the nest to the hole, out with a hop, a look left, a look right with its head on one side, a song to the front; then
# something startles it, and it is gone. (Its looks are always the same ones: it doesn't look at anybody.)
static func _bird(acts: Dictionary, t: float) -> void:
	if t < 0.15 or t > 3.4:
		return
	var home: Transform3D = (acts["Bird"] as Node3D).get_meta("rest")   # (as far out as it comes)
	var up := smoothstep(0.2, 0.5, t) * (1.0 - smoothstep(3.14, 3.3, t))
	var out := smoothstep(0.52, 0.68, t) + 0.12 * _hump(t, 0.62, 0.84) - smoothstep(3.02, 3.14, t)
	var song := _hump(t, 2.1, 2.24) + _hump(t, 2.29, 2.41) + _hump(t, 2.46, 2.66)
	var cheep := _hump(t, 1.2, 1.34)
	var squeeze := _hump(t, 0.48, 0.84) + _hump(t, 2.96, 3.18)   # (it draws itself in to get through the door)
	# (small while it is down in the dark: there it fits on the floor, under the sill of the hole, and nobody sees it come or go)
	var bird := home * Transform3D(Basis(Vector3.RIGHT, 0.12 * song).scaled(Vector3.ONE * lerpf(0.45, 1.0, up) * (1.0 - 0.12 * squeeze)), Vector3(0, -0.11 * (1.0 - up) + 0.004 * song, -0.115 * (1.0 - out)))
	var yaw := _snaps(t, 0.0, [[0.92, 0.95], [1.12, 0.7], [1.52, -0.9], [1.8, -0.75], [2.0, 0.0], [2.78, 0.25], [2.92, 0.0]])
	var roll := _snaps(t, 0.0, [[1.16, -0.35], [1.5, 0.0], [1.62, 0.42], [1.98, 0.0], [2.76, 0.3], [2.92, 0.0]])
	var nod := -0.3 * song - 0.12 * cheep
	var neck := Vector3(0, 0.012, 0.012)
	var head := bird * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, nod) * Basis(Vector3.BACK, roll), neck)
	for n: String in ["Bird", "Head", "Jaw"]:
		acts[n].visible = true
	acts["Bird"].transform = bird
	acts["Head"].transform = head
	acts["Jaw"].transform = head * ((acts["Jaw"] as Node3D).get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, 0.55 * minf(song + cheep, 1.0)), Vector3.ZERO)
	acts["Lids"].visible = (t > 1.38 and t < 1.46) or (t > 1.9 and t < 1.98) or (t > 2.68 and t < 2.76)
	acts["Lids"].transform = head
