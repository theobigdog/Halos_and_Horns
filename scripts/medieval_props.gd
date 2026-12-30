# Medieval things you can be (Ted, Dec 20: "probably more medieval style props as well. Battleground has a more medieval theme, and
# I'm having a hard time finding good props with which to fill it"). Our own shapes, all of them; Quaternius's CC0 Fantasy Props kit
# was looked at for what a village needs and how big things are, and nothing of it is in the game. Made as the tools are
# (tool_props.gd: read its header for Act_ nodes, "@" places and "!" hidden parts); the shapes are in medieval_shapes.gd.
# E: pose(id, acts, t) puts every Act_ node where it is t seconds in, and at the start and the end exactly as built.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
const Ale = preload("res://scripts/ale_tankard.gd")   # (Dec 28: the tankard, its foam)

# id: [label, size (measured: built_size()), E kind, its other palette section beside Castle]
const SPECS := {
	"med_cauldron": ["Cauldron of stew", Vector3(0.85, 1.08, 0.84), "m_bubble", "Kitchen"],
	"med_dummy": ["Training dummy", Vector3(1.2, 1.8, 0.72), "m_spin", "Weapons"],
	"med_handcart": ["Handcart of straw", Vector3(1.75, 0.99, 0.94), "m_roll", "Street/Road"],
	"med_stall": ["Market stall", Vector3(2.04, 2.21, 1.14), "m_flap", "Street/Road"],
	"med_lectern": ["Lectern with an open book", Vector3(0.7, 1.22, 0.53), "m_page", "Furniture"],
	"med_cage": ["Iron cage", Vector3(0.9, 1.04, 0.92), "m_door", "Dungeon"],
	"med_bucket": ["Wooden bucket of water", Vector3(0.6, 0.75, 0.51), "m_handle", "Kitchen"],
	"med_sack": ["Sack of grain", Vector3(0.64, 0.83, 0.55), "m_squash", "Food"],
	"med_apples": ["Barrel of apples", Vector3(0.72, 0.87, 0.71), "m_pop", "Food"],
	"med_casks": ["Ale casks on a rack", Vector3(1.12, 1.2, 0.73), "m_wobble", "Food"],
	"med_rope": ["Coil of rope", Vector3(0.93, 0.27, 1.01), "m_uncoil", "Tools"],
	"med_jar": ["Big clay oil jar", Vector3(0.64, 1.03, 0.64), "m_teeter", "Kitchen"],
	"med_workbench": ["Joiner's workbench", Vector3(1.6, 0.9, 0.75), "m_vice", "Tools"],
	"med_candles": ["Iron candle stand", Vector3(0.65, 1.62, 0.66), "light", "Lighting"],
	"med_banner": ["Banner on a stand", Vector3(0.93, 2.2, 0.6), "m_wave", "Decorations"],
	"med_tankard": ["Giant tankard of ale", Vector3(0.58, 0.56, 0.43), "m_cheers", "Kitchen"],
	"med_scarecrow": ["Scarecrow", Vector3(1.41, 1.8, 0.72), "m_look", "Plants/landscaping"],
	"med_churn": ["Butter churn", Vector3(0.43, 1.21, 0.43), "m_churn", "Kitchen"],
	"med_wheel": ["Spinning wheel", Vector3(0.99, 1.14, 0.41), "m_whirl", "Furniture"],
	"med_throne": ["Oak throne", Vector3(0.76, 1.74, 0.67), "m_wobble", "Furniture"],
}

# How high the box goes that others bump into and stand on, where that is not its whole height: the bench top, not the peg and the shavings
# on it (Dec 29: 6 cm of nothing, and a demon who was a tankard up there could not change back). Health, speed and weight go by SPECS.
const TOP := {"med_workbench": 0.84}

static var _cache := {}


static func has(t: String) -> bool:
	return SPECS.has(t)


static func act(id: String) -> String:
	return SPECS[id][2]


static func cats(id: String) -> Array:
	return ["Castle", SPECS[id][3]] if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[id] = {"shape": "box", "size": Vector3(s.x, TOP.get(id, s.y), s.z), "label": SPECS[id][0], "cat": "Castle", "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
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
		if e[0].begins_with("ale_"):
			mi.material_override = Ale.material(e[0])
			Ale.dress(mi, e[0])
		else:
			mi.material_override = FK.material(e[0]) if e[0] != "r_laid" else load("res://scripts/rope_coil.gd").material()   # (rope_coil.gd: Dec 27)
			FK.dress(mi, e[0])
		(nodes[e[1]] as Node3D).add_child(mi)
	if not (c[4] as Array).is_empty():
		root.set_meta("flame_spots", (c[4] as Array).duplicate())
	return root


# [[bucket, part, mesh], ...], where the body goes (on the ground, centred), {part: [its transform, hidden?]}, size, flames
static func _put_together(id: String) -> Array:
	var k := {}
	load("res://scripts/medieval_shapes.gd").build(id, k)
	var out := []
	var names := k.keys()
	names.sort()
	for b: String in names:
		if b[0] == "x" or b.begins_with("r_laid") or b.begins_with("ale_"):   # (r_laid: rope_coil.gd; ale_: ale_tankard.gd)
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
	var base := -Vector3(box.get_center().x, box.position.y, box.get_center().z)
	return [out, base, at, box.size, k.get("flames", []).map(func(p: Vector3) -> Vector3: return p + base)]


static func _at(k: Dictionary, part: String) -> Transform3D:
	var a = k.get("@" + part, Vector3.ZERO)
	return a if a is Transform3D else Transform3D(Basis(), a)


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][3]


# ---------------------------------------------------------------- E

const TIME := {"m_bubble": 2.8, "m_spin": 2.6, "m_roll": 2.4, "m_flap": 1.8, "m_page": 1.8, "m_door": 2.4, "m_handle": 1.8, "m_squash": 1.2, "m_pop": 1.4, "m_wobble": 1.3,
	"m_uncoil": 1.5, "m_teeter": 2.2, "m_vice": 2.6, "m_wave": 2.6, "m_cheers": 5.4, "m_look": 2.8, "m_churn": 2.4, "m_whirl": 3.0}
const VERBS := {"m_bubble": "stir and bubble", "m_spin": "take a hit", "m_roll": "roll on the spot", "m_flap": "flap its awning", "m_page": "turn a page", "m_door": "swing its door", "m_handle": "swing its handle",
	"m_squash": "slump", "m_pop": "juggle its apples", "m_wobble": "creak and wobble", "m_uncoil": "flick its end", "m_teeter": "teeter round", "m_vice": "work its vice", "m_wave": "wave", "m_cheers": "say cheers",
	"m_look": "look about", "m_churn": "churn", "m_whirl": "spin its wheel"}


# [when, sound (prop_anim_sounds.gd), dB]
static func sounds(kind: String) -> Array:
	match kind:
		"m_bubble": return [[0.1, "t_slosh", -12.0], [1.3, "t_slosh", -14.0]]
		"m_spin": return [[0.02, "dummy_struck", -5.0], [0.32, "dummy_creak_a", -5.0], [0.92, "dummy_creak_b", -5.0], [1.5, "dummy_creak_c", -9.0]]
		"m_roll": return [[0.05, "handcart_creak_a", -9.0], [1.2, "handcart_creak_b", -9.0]]
		"m_flap": return [[0.1, "t_whish", -15.0], [0.7, "t_whish", -17.0]]
		"m_page": return [[0.1, "t_brush", -14.0], [0.9, "t_brush", -14.0]]
		"m_door": return [[0.05, "cage_opens", -9.0], [1.44, "cage_shut", -9.0]]
		"m_handle": return [[0.1, "t_slosh", -13.0], [1.0, "t_slosh", -16.0]]
		"m_squash": return [[0.05, "t_thud", -14.0], [0.3, "t_brush", -16.0]]
		"m_pop": return [[0.12, "t_whish", -17.0], [0.75, "t_tap", -13.0], [0.9, "t_tap", -14.0], [1.05, "t_tap", -15.0]]
		"m_wobble": return [[0.05, "casks_lean", -9.0], [0.615, "casks_land", -5.0], [0.995, "casks_settle", -9.0]]
		"m_uncoil": return [[0.15, "t_whish", -14.0], [0.7, "t_whish", -17.0]]
		"m_teeter": return [[0.1, "t_grind", -20.0], [1.7, "t_tap", -12.0]]
		"m_vice": return [[0.1, "t_crank", -14.0]]
		"m_wave": return [[0.1, "t_whish", -16.0], [0.9, "t_whish", -17.0], [1.6, "t_whish", -18.0]]
		"m_cheers": return [[0.35, "t_slosh", -11.0], [0.9, "t_tap", -11.0], [1.0, "foam_spray", -25.0], [1.15, "p_slosh", -17.0], [2.3, "p_slosh", -21.0]]
		"m_look": return [[0.1, "scarecrow_turns", -9.0], [1.45, "scarecrow_back", -5.0]]
		"m_churn": return [[0.1, "t_slosh", -13.0], [0.9, "t_slosh", -13.0], [1.7, "t_slosh", -14.0]]
		"m_whirl": return [[0.03, "wheel_spins", -5.0]]
	return []


static func _hump(t: float, a: float, b: float) -> float:   # (0 outside a..b, a smooth 0 > 1 > 0 inside)
	return sin(PI * clampf((t - a) / (b - a), 0.0, 1.0))


# Turned by `b` round the point `at` (in the parent's space).
static func _about(at: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, at - b * at)


static func pose(id: String, acts: Dictionary, t: float) -> void:
	var kind := act(id)
	for n: String in acts:   # (everything home first)
		var nd: Node3D = acts[n]
		nd.transform = nd.get_meta("rest")
		nd.visible = nd.get_meta("shown", true)
	if not TIME.has(kind):
		return
	if kind == "m_cheers":
		Ale.pour(acts, t)
	var T: float = TIME[kind]
	if t <= 0.0 or t >= T:
		return
	var rest := func(n: String) -> Transform3D: return (acts[n] as Node3D).get_meta("rest")
	var body: Transform3D = rest.call("Body")
	var ease := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(T - 0.2, T, t))
	var size: Vector3 = SPECS[id][1]
	match kind:
		"m_bubble":
			acts["Ladle"].transform = _about(rest.call("Ladle").origin, Basis(Vector3.UP, ease * 1.1 * sin(t * 4.5))) * rest.call("Ladle")
			for i in 7:
				var q := fposmod(t * 1.5 + i * 0.37, 1.0)
				var b: Transform3D = rest.call("Bub%d" % i)
				acts["Bub%d" % i].visible = q < 0.92 and ease > 0.5
				acts["Bub%d" % i].transform = b * Transform3D(Basis().scaled(Vector3.ONE * (0.25 + 0.75 * q)), Vector3(0, 0.012 * q, 0))
		"m_spin":   # knocked round, and swinging back
			var a := 1.9 * sin(t * 5.2) * exp(-t * 1.5) * (1.0 - smoothstep(T - 0.4, T, t))
			acts["Dummy"].transform = rest.call("Dummy") * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.1 * _hump(t, 0.0, 0.5)), Vector3.ZERO)
		"m_roll":
			var x := 0.16 * sin(t * TAU / T * 2.0) * ease
			acts["Body"].transform = Transform3D(body.basis, body.origin + Vector3(x, 0, 0))
			acts["Wheels"].transform = rest.call("Wheels") * Transform3D(Basis(Vector3.BACK, -x / 0.36), Vector3.ZERO)
		"m_flap":
			acts["Awning"].transform = rest.call("Awning") * Transform3D(Basis(Vector3.RIGHT, 0.13 * sin(t * 13.0) * _hump(t, 0.0, T)), Vector3.ZERO)
		"m_page":   # two leaves, one after the other
			var q := fposmod(t, 0.9) / 0.9
			acts["Page"].visible = q > 0.03 and q < 0.97
			acts["Page"].transform = rest.call("Page") * Transform3D(Basis(Vector3.BACK, PI * smoothstep(0.0, 1.0, q)), Vector3.ZERO)
		"m_door":
			acts["Door"].transform = rest.call("Door") * Transform3D(Basis(Vector3.UP, -1.75 * smoothstep(0.0, 0.8, t) * (1.0 - smoothstep(1.4, 2.15, t))), Vector3.ZERO)
		"m_handle":
			acts["Handle"].transform = rest.call("Handle") * Transform3D(Basis(Vector3.RIGHT, -1.2 * sin(t * 7.0) * exp(-t * 1.3) * ease), Vector3.ZERO)
		"m_squash":
			var s := 0.16 * sin(t * 11.0) * exp(-t * 3.0) * ease
			acts["Body"].transform = Transform3D(body.basis * Basis().scaled(Vector3(1.0 + s * 0.55, 1.0 - s, 1.0 + s * 0.55)), body.origin)
		"m_pop":
			for i in 5:
				var u := clampf((t - 0.08 - i * 0.07) / 0.75, 0.0, 1.0)
				acts["Apple%d" % i].transform = Transform3D(Basis(), Vector3(0, (0.34 - 0.03 * i) * 4.0 * u * (1.0 - u), 0)) * rest.call("Apple%d" % i) * Transform3D(Basis(Vector3.RIGHT, TAU * u), Vector3.ZERO)
		"m_wobble":   # up on one side, down, up a little on the other
			var a := 0.09 * sin(PI * clampf(t / 0.62, 0.0, 1.0)) - 0.045 * _hump(t, 0.62, 1.0)
			acts["Body"].transform = _about(Vector3(size.x * 0.5 * -signf(a), 0, 0), Basis(Vector3.BACK, a)) * body
		"m_uncoil":
			acts["End"].transform = rest.call("End") * Transform3D(Basis(Vector3.UP, 0.7 * sin(t * 9.0) * exp(-t * 1.6) * ease) * Basis(Vector3.BACK, 0.5 * _hump(t, 0.05, 0.7)), Vector3.ZERO)
		"m_teeter":   # round on the edge of its foot
			var tilt := 0.13 * _hump(t, 0.0, T)
			var dir := t * 6.4
			acts["Body"].transform = _about(Vector3(sin(dir), 0, -cos(dir)) * 0.16, Basis(Vector3(cos(dir), 0, sin(dir)), -tilt)) * body
		"m_vice":
			var q := smoothstep(0.0, 1.1, t) * (1.0 - smoothstep(1.4, 2.5, t))
			acts["Jaw"].transform = Transform3D(Basis(), Vector3(0, 0, 0.075 * q)) * rest.call("Jaw")
			acts["Screw"].transform = Transform3D(Basis(), Vector3(0, 0, 0.075 * q)) * rest.call("Screw") * Transform3D(Basis(Vector3.BACK, -9.0 * q), Vector3.ZERO)
		"m_wave":   # (out from its staff, never back through it)
			acts["Cloth"].transform = rest.call("Cloth") * Transform3D(Basis(Vector3.RIGHT, (-0.17 * (1.0 - cos(t * 4.8)) - 0.04 * sin(t * 11.0)) * _hump(t, 0.0, T)) * Basis(Vector3.UP, 0.05 * sin(t * 6.0) * ease), Vector3.ZERO)
		"m_cheers":
			var up := _hump(t, 0.0, 1.0)
			acts["Body"].transform = Transform3D(body.basis * Basis(Vector3.BACK, -0.3 * _hump(t, 0.12, 0.95)), body.origin + Vector3(0, 0.2 * up, 0))
		"m_look":   # its head comes round one way, then the other
			acts["Head"].transform = rest.call("Head") * Transform3D(Basis(Vector3.UP, 0.95 * sin(t * TAU / T) * ease) * Basis(Vector3.BACK, 0.16 * sin(t * 5.0) * ease), Vector3.ZERO)
		"m_churn":
			acts["Dasher"].transform = Transform3D(Basis(), Vector3(0, 0.15 * (0.5 - 0.5 * cos(t * TAU * 5.0 / T)), 0)) * rest.call("Dasher")
		"m_whirl":
			var turns := TAU * 3.0 * smoothstep(0.0, 1.0, t / T)
			acts["Wheel"].transform = rest.call("Wheel") * Transform3D(Basis(Vector3.BACK, -turns), Vector3.ZERO)
			acts["Bobbin"].transform = rest.call("Bobbin") * Transform3D(Basis(Vector3.BACK, -turns * 4.0), Vector3.ZERO)
			acts["Treadle"].transform = rest.call("Treadle") * Transform3D(Basis(Vector3.RIGHT, 0.13 * sin(turns) * ease), Vector3.ZERO)
