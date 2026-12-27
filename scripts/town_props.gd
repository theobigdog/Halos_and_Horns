# Things from the street and the back yard that you can be (Dec 25): a gas grill, a park trash can, the garbage can, a beehive on a
# stem. Laid out as yard_props.gd (Act_ nodes, "@" places, "!" hidden parts); the shapes are in town_shapes.gd, the sounds in
# town_sounds.gd. The garbage can's and the wheelie bin's names, sizes and numbers are extra_props.gd's, as they always were.
# E: a toggle (TOGGLES) stays as it was left, u from 1 (as built) to 0; the rest play once (pose) and end exactly as built.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var FS: GDScript:
	get:
		if FS == null:
			FS = load("res://scripts/finish_street.gd")
		return FS
const CP = preload("res://scripts/classic_props.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")

# id: [label, size (measured: built_size()), E kind, its palette sections, whatever more its type says]
const SPECS := {
	"town_grill": ["Barbecue grill", Vector3(1.5, 1.26, 0.635), "b_grill", ["Kitchen", "Party", "Decorations"], {}],
	"town_bin": ["Park trash can", Vector3(0.71, 0.86, 0.71), "b_toss", ["Street/Road", "Decorations"], {"shape": "cylinder", "radius": 0.355, "height": 0.86}],
	"beehive_hanging": ["Beehive (hanging)", Vector3(0.556, 0.73, 0.556), "swarm", ["Plants/landscaping"], {"shape": "cylinder", "radius": 0.278, "height": 0.73, "hp": 80, "speed": 6.0, "mass": 1.0}],
	"trash_can": ["Garbage can", Vector3(0.6, 0.86, 0.6), "b_dent", [], {}],
}
const LISTED_ELSEWHERE := ["trash_can"]   # (extra_props.gd TYPES)
# What hangs by its top: Creative puts it under a branch, a beam or a ceiling you point at (editor.gd _from_top).
const BY_ITS_TOP := ["beehive_hanging"]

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
		if id in LISTED_ELSEWHERE:
			continue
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
		if e[0] == "fire":
			mi.material_override = FlameFX.material("fire")
			FlameFX.dress(mi)
		else:
			mi.material_override = FS.material(e[0])
			FK.dress(mi, e[0])
		(nodes[e[1]] as Node3D).add_child(mi)
	match id:
		"town_grill":
			var l := OmniLight3D.new()
			l.name = "Act_Glow"
			l.light_color = Color(1.0, 0.62, 0.28)
			l.light_energy = 0.0
			l.omni_range = 5.5
			l.position = Vector3(0, 1.3, 0.12)
			l.visible = false
			body.add_child(l)
		"trash_can":
			(nodes["Can"] as Node3D).set_meta("stages", [nodes["Can"].get_child(0).mesh, c[4]["Dents"]])
		"beehive_hanging":
			root.set_meta("hive_centre", Vector3(0, 0.3, 0))
	return root


# [[bucket, part, mesh], ...], where the body goes (on the ground, centred), {part: [its transform, hidden?]}, size, spare meshes
static func _put_together(id: String) -> Array:
	var k := {}
	load("res://scripts/town_shapes.gd").build(id, k)
	var out := []
	var spare := {}
	var names := k.keys()
	names.sort()
	for b: String in names:
		if b[0] == "~":
			spare[b.substr(1)] = CP._end(k[b], true)
		elif b == "fire":
			out.append(["fire", "Fire", (k[b] as SurfaceTool).commit()])
		elif b[0] != "@" and b[0] != "!":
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
	# (a thing turned on a lathe stands on its own middle, whatever sticks out of it)
	var mid := box.get_center() if SPECS[id][4].is_empty() and id != "trash_can" else Vector3.ZERO
	return [out, -Vector3(mid.x, box.position.y, mid.z), at, box.size, spare]


static func _at(k: Dictionary, part: String) -> Transform3D:
	var a = k.get("@" + part, Vector3.ZERO)
	return a if a is Transform3D else Transform3D(Basis(), a)


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][3]


# ---------------------------------------------------------------- the wheelie bin's color
# classic_props.gd _wheelie_bin paints it in shades of one color; that color is its material's, so any other is one more material.
const BIN_GREEN := Color(0.168, 0.4, 0.22)   # (its own: the lid's, the lightest of its big parts)

static var _paints := {}


static func own_color(id: String) -> Color:
	return BIN_GREEN if id == "wheelie_bin" else Color.WHITE


static func bin_paint(c: Color) -> StandardMaterial3D:
	var key := c.to_html(false)
	if not _paints.has(key):
		var m: StandardMaterial3D = CP._vmat("glossy", 0.55).duplicate()
		m.albedo_color = c
		_paints[key] = m
	return _paints[key]


static func tint(node: Node, c: Color) -> void:
	for mi: MeshInstance3D in node.find_children("Paint*", "MeshInstance3D", true, false):
		mi.material_override = bin_paint(c)


# ---------------------------------------------------------------- E

const TIME := {"b_grill": 1.5, "b_dent": 0.55, "b_toss": 1.7}
const VERBS := {"b_grill": "fire it up / put it out", "b_dent": "dent it / pop the dents out", "b_toss": "toss some trash"}
const TOGGLES := {"b_grill": ["shut", "lit"], "b_dent": ["smooth", "dented"]}   # what they are called at 1 and at 0
const HUMS := {"b_grill": ["b_fire", 0.85, -13.0]}   # what goes on sounding while it is at 0: [sound, from when, dB]
const LID_OPEN := 1.36   # radians


# [when, sound (town_sounds.gd), dB]
static func sounds(kind: String) -> Array:
	match kind:
		"b_toss": return [[0.0, "b_paper", -14.0], [1.16, "b_tin", -13.0]]
	return []


# The same for a toggle, `opening` (going back to how it was built) or not; when: 0..1 of its time.
static func toggle_sounds(kind: String, opening: bool) -> Array:
	match kind:
		"b_grill": return [[0.0, "b_gasoff", -15.0], [0.36, "b_lid", -17.0], [0.95, "b_clang", -11.0]] if opening else [[0.0, "b_lid", -15.0], [0.5, "b_whoomp", -6.0]]
		"b_dent": return [[0.0, "b_pops", -11.0]] if opening else [[0.0, "b_dent", -9.0]]
	return []


static func ease_of(kind: String, opening: bool, x: float) -> float:
	if kind == "b_dent":   # (a dent comes at the blow; popping it out takes a push)
		return lerpf(0.0, 0.5, smoothstep(0.0, 0.4, x)) + 0.5 * smoothstep(0.4, 1.0, x) if opening else 0.5 * smoothstep(0.0, 0.04, x) + 0.5 * smoothstep(0.04, 1.0, x)
	return x


static func _hump(t: float, a: float, b: float) -> float:   # (0 outside a..b, a smooth 0 > 1 > 0 inside)
	return sin(PI * clampf((t - a) / (b - a), 0.0, 1.0))


static func toggle(id: String, acts: Dictionary, u: float) -> void:
	match act(id):
		"b_grill":
			var o := 1.0 - u
			var lid: Node3D = acts["Lid"]
			var up := smoothstep(0.0, 0.5, o) + 0.045 * _hump(o, 0.44, 0.62)   # (it knocks against its stop)
			lid.transform = (lid.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, -LID_OPEN * up), Vector3.ZERO)
			var f := smoothstep(0.5, 0.66, o) * (1.0 + 0.55 * _hump(o, 0.56, 0.98))   # (the gas goes up all at once, then settles)
			var fire: Node3D = acts["Fire"]
			fire.visible = f > 0.01
			fire.transform = (fire.get_meta("rest") as Transform3D) * Transform3D(Basis.from_scale(Vector3(minf(f, 1.0) * 0.5 + 0.5, f, minf(f, 1.0) * 0.5 + 0.5) if fire.visible else Vector3.ONE), Vector3.ZERO)
			var l: OmniLight3D = acts["Glow"]
			l.visible = f > 0.01
			l.light_energy = 1.5 * f
		"b_dent":
			var can: Node3D = acts["Can"]
			(can.get_child(0) as MeshInstance3D).mesh = (can.get_meta("stages") as Array)[0 if u > 0.5 else 1]
			var shake := 4.0 * u * (1.0 - u) if u > 0.0 and u < 1.0 else 0.0
			(acts["Body"] as Node3D).transform = ((acts["Body"] as Node3D).get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3(0.6, 0.0, 0.8), 0.045 * shake * sin(u * 26.0)), Vector3.ZERO)


static func pose(id: String, acts: Dictionary, t: float) -> void:
	var kind := act(id)
	for n: String in acts:   # (everything home first)
		var nd: Node3D = acts[n]
		nd.transform = nd.get_meta("rest")
		nd.visible = nd.get_meta("shown", true)
	if t <= 0.0 or t >= float(TIME[kind]):
		return
	if kind == "b_toss":   # a ball of paper leaps out of the opening, turns over in the air and drops back in; the can rocks to it
		var f := clampf(t / 1.12, 0.0, 1.0)
		var ball: Node3D = acts["Paper"]
		ball.visible = t < 1.2
		var y := 0.6 + 0.76 * 4.0 * f * (1.0 - f)
		var side := 0.05 * sin(TAU * f)
		ball.transform = Transform3D(Basis(Vector3(0.5, 0.3, 0.8).normalized(), f * 11.0), Vector3(side, y, side * 0.6))
		var r := maxf(t - 1.14, 0.0)
		var rock := 0.03 * sin(r * 24.0) * exp(-r * 6.5) * (1.0 - smoothstep(1.4, 1.7, t))
		(acts["Body"] as Node3D).transform = ((acts["Body"] as Node3D).get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, rock), Vector3.ZERO)
