# Things out of the office you can be (Dec 26: the map Take a Number): the waiting room's chair, an office chair, a box of files, a water cooler,
# a leafy plant in a pot. Drawn with office_pen.gd, one mesh and one material for each part; laid out as yard_props.gd (Act_ nodes).
# E: pose(id, acts, t) puts every Act_ node where it is t seconds in, and at the start and the end exactly as built.
extends RefCounted

# id: [label, size (measured: built_size()), E kind, its palette sections]
const SPECS := {
	"waiting_chair": ["Waiting room chair", Vector3(0.511, 0.822, 0.553), "w_tip", ["Furniture"]],
	"office_chair": ["Office chair", Vector3(0.636, 1.048, 0.56), "w_spin", ["Furniture"]],
	"file_box": ["Box of files", Vector3(0.5, 0.395, 0.42), "w_lid", ["Furniture", "Decorations"]],
	"water_cooler": ["Water cooler", Vector3(0.385, 1.38, 0.38), "w_glug", ["Kitchen", "Furniture"]],
	"office_plant": ["Office plant", Vector3(0.723, 0.893, 0.758), "w_rustle", ["Plants/landscaping", "Decorations"]],
	# (Dec 29: snack_machine.gd, which draws the structure "tn_snack" too)
	"snack_machine": ["Snack machine", Vector3(1.0, 1.94, 0.868), "w_vend", ["Kitchen", "Furniture"]],
	"snack_machine_empty": ["Snack machine (sold out)", Vector3(1.0, 1.94, 0.868), "w_stuck", ["Kitchen", "Furniture"]],
}
const TIME := {"w_tip": 1.7, "w_spin": 2.6, "w_lid": 1.9, "w_glug": 2.3, "w_rustle": 1.5, "w_vend": 3.2, "w_stuck": 2.9}
const VERBS := {"w_tip": "tip back and drop", "w_spin": "spin round", "w_lid": "lift its lid", "w_glug": "glug", "w_rustle": "shake its leaves", "w_vend": "drop a snack", "w_stuck": "be shaken for its last bag"}
const REAR := Vector3(0, 0.0, -0.262)        # the waiting chair's back feet: it tips over them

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
		out[id] = {"shape": "box", "size": s, "label": SPECS[id][0], "cat": SPECS[id][3][0], "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
	return out


static func make(id: String) -> Node3D:
	if not _cache.has(id):
		_cache[id] = load("res://scripts/office_props_shapes.gd").build(id)
	var c: Array = _cache[id]
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Act_Body"
	body.position = c[1]
	root.add_child(body)
	for e: Array in c[0]:
		var to := body
		if e[0] != "Body":
			to = Node3D.new()
			to.name = "Act_" + str(e[0])
			to.position = e[2]
			to.visible = not str(e[0]).begins_with("Bubble")
			body.add_child(to)
		var mi := MeshInstance3D.new()
		mi.name = "m_" + str(e[0])
		mi.mesh = e[1]
		if e[0] == "Pane":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("clean", true)   # (plastic, steel and paper wear what they are painted with)
		to.add_child(mi)
	return root


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][2]


# ---------------------------------------------------------------- E

static func sounds(kind: String) -> Array:
	match kind:
		"w_tip": return [[0.05, "y_creak", -13.0], [1.1, "y_clack", -8.0], [1.32, "y_clack", -15.0]]
		"w_spin": return [[0.03, "y_creak", -16.0], [0.25, "y_scrape", -20.0], [2.25, "y_clack", -18.0]]
		"w_lid": return [[0.05, "rustle", -11.0], [0.7, "rustle", -14.0], [1.52, "thump", -13.0]]
		"w_glug": return [[0.1, "glug", -8.0], [0.95, "glug", -11.0]]
		"w_rustle": return [[0.03, "y_rustle", -10.0], [0.6, "y_rustle", -14.0]]
		# (a key, the coil, what it drops landing, the flap up, the flap down: the times are snack_machine.gd LANDS, OUT and BACK)
		"w_vend": return [[0.02, "h_click", -13.0], [0.12, "t_ratchet", -13.0], [1.32, "thump", -10.0], [1.56, "y_clack", -17.0], [2.58, "y_clack", -12.0]]
		# (the coil, three heaves, the coil back)
		"w_stuck": return [[0.02, "h_click", -13.0], [0.12, "t_ratchet", -13.0], [1.12, "thump", -12.0], [1.53, "thump", -14.0], [1.90, "thump", -18.0], [2.15, "t_ratchet", -17.0]]
	return []


static func pose(id: String, acts: Dictionary, t: float) -> void:
	for n: String in acts:   # (everything home first)
		var nd: Node3D = acts[n]
		nd.transform = nd.get_meta("rest")
		nd.visible = nd.get_meta("shown", true)
	var kind := act(id)
	var T: float = TIME[kind]
	if t <= 0.0 or t >= T:
		return
	var body: Node3D = acts["Body"]
	match kind:
		"w_tip":   # back on its hind legs, a moment of doubt, down again
			var a := -0.30 * smoothstep(0.0, 0.55, t) * (1.0 - pow(clampf((t - 0.72) / 0.4, 0.0, 1.0), 2.0))
			a -= 0.05 * sin(PI * clampf((t - 1.12) / 0.2, 0.0, 1.0))
			a -= 0.012 * sin(t * 34.0) * (smoothstep(0.35, 0.55, t) - smoothstep(0.6, 0.8, t))
			var foot := body.position + REAR
			var b := Basis(Vector3.RIGHT, minf(a, 0.0))
			body.transform = Transform3D(b, foot + b * (body.position - foot))
		"w_spin":
			var u := clampf(t / 2.3, 0.0, 1.0)
			(acts["Seat"] as Node3D).basis = Basis(Vector3.UP, TAU * 2.0 * (1.0 - pow(1.0 - u, 2.4)))
		"w_lid":
			var up := smoothstep(0.0, 0.35, t) - smoothstep(1.3, 1.55, t)
			(acts["Lid"] as Node3D).basis = Basis(Vector3.RIGHT, -(0.62 + 0.05 * sin(t * 23.0)) * up)
		"w_glug":
			for i in 4:
				var u := (t - 0.12 - 0.38 * i) / 0.75
				var bub: Node3D = acts["Bubble%d" % i]
				bub.visible = u > 0.0 and u < 1.0
				bub.position = Vector3(0.05 * sin(i * 2.6), 1.075 + 0.19 * u, 0.0)
				bub.position.z = sqrt(maxf(0.142 * 0.142 - bub.position.x * bub.position.x, 0.0)) + 0.001
			body.position.x += 0.0035 * sin(t * 47.0) * (1.0 - smoothstep(0.6, 1.9, t))
		"w_vend", "w_stuck": load("res://scripts/snack_machine.gd").pose(kind, acts, t)
		"w_rustle":
			var on := 1.0 - smoothstep(0.7, T, t)
			(acts["Leaves"] as Node3D).basis = Basis(Vector3.BACK, 0.11 * sin(t * 26.0) * on) * Basis(Vector3.RIGHT, 0.08 * sin(t * 31.0 + 1.0) * on)
