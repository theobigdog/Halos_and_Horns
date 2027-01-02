# Tools you can be (Ted, Dec 20: "some Prop tools (contemporary and medieval) like regular wood-chopping axes, chisels, large
# paint brushes, hammers, pickaxe, and anything else I'm not thinking of? Maybe some tongs that could be used as part of a
# blacksmith build"). Registered in prop_library.gd like sundry_props.gd; Creative's "Tools" section, their families in
# creative_menus.gd. The shapes are in tool_shapes.gd (built with fine_kit.gd); this file has the list, the materials, how one is
# put together, and what E does.
#
# A bit oversized, like the giant cutlery: none is under 0.14 m2 as a target (tools/prop_targets.gd; Ted's cut is 0.118).
# A long tool is shaped standing (its foot at y = 0, its head up, its face +z) and LAID along x, face up; a "stands" one as it stands.
# Everything hangs under one node, Act_Body. A bucket "x_iron:Jaw" goes into a node of its own, Act_Jaw, at k["@Jaw"] (a place or
# a Transform3D), its shape written round its own origin. k["!Jaw"] = true: hidden until E.
# E (prop_anims.gd, kinds "t_*"): pose(id, acts, t) puts every Act_ node where it is t seconds in, and at the start and the end
# exactly as built. No physics, no random numbers: every copy moves alike.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
const LAY := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))   # (across > z, along > x, its face > up)

# id: [label, size (measured: tools/prop_targets.gd), E kind, "medieval" / "smith" (medieval too) / "", stands, how much bigger than shaped (1)]
const SPECS := {
	"tool_axe_felling": ["Felling axe", Vector3(1.17, 0.08, 0.297), "t_swing", "", false],
	"tool_axe_medieval": ["Woodcutter's axe (medieval)", Vector3(1.15, 0.08, 0.313), "t_swing", "medieval", false, 1.06],
	"tool_axe_maul": ["Splitting maul (heavy axe)", Vector3(1.16, 0.105, 0.3), "t_swing", "", false],
	"tool_axe_block": ["Axe in a chopping block (medieval)", Vector3(0.71, 0.994, 0.613), "t_chop", "medieval", true],
	"tool_hammer_claw": ["Claw hammer", Vector3(0.899, 0.098, 0.359), "t_swing", "", false],
	"tool_hammer_sledge": ["Sledgehammer", Vector3(1.11, 0.134, 0.3), "t_swing", "", false],
	"tool_hammer_smith": ["Smith's hammer (cross-peen)", Vector3(0.97, 0.116, 0.3), "t_swing", "smith", false],
	"tool_hammer_mallet": ["Mallet (wooden hammer)", Vector3(0.911, 0.184, 0.36), "t_swing", "medieval", false],
	"tool_pickaxe": ["Pickaxe", Vector3(1.11, 0.088, 0.866), "t_swing", "", false],
	"tool_pickaxe_medieval": ["Miner's pickaxe (medieval)", Vector3(0.97, 0.08, 0.492), "t_swing", "medieval", false],
	"tool_tongs": ["Smith's tongs", Vector3(1.25, 0.084, 0.297), "t_snap", "smith", false, 1.1],
	"tool_tongs_hot": ["Smith's tongs with a hot horseshoe", Vector3(1.55, 0.084, 0.421), "t_snap", "smith", false, 1.1],
	"tool_tongs_rack": ["Smith's rack of tongs and hammers", Vector3(0.974, 1.19, 0.46), "t_rattle", "smith", true],
	"tool_chisel": ["Wood chisel", Vector3(1.2, 0.152, 0.18), "t_tap", "", false, 1.2],
	"tool_chisel_roll": ["Roll of chisels (medieval)", Vector3(1.05, 0.132, 0.644), "t_rattle", "medieval", true],
	"tool_brush": ["Paintbrush, wide", Vector3(0.988, 0.092, 0.321), "t_paint", "", false],
	"tool_brush_medieval": ["Paintbrush, round (medieval)", Vector3(1.01, 0.174, 0.174), "t_paint", "medieval", false],
	"tool_paint_white": ["Paint pot: Cloud White", Vector3(0.445, 0.687, 0.438), "t_stir", "", true],
	"tool_paint_red": ["Paint pot: Sinner's Scarlet", Vector3(0.445, 0.687, 0.438), "t_stir", "", true],
	"tool_saw": ["Hand saw", Vector3(1.15, 0.08, 0.368), "t_saw", "", false],
	"tool_saw_bow": ["Bow saw (medieval)", Vector3(1.32, 0.08, 0.62), "t_saw", "medieval", false],
	"tool_spade": ["Garden spade (shovel)", Vector3(1.36, 0.081, 0.282), "t_swing", "", false],
	"tool_spade_medieval": ["Wooden spade (medieval shovel)", Vector3(1.33, 0.091, 0.289), "t_swing", "medieval", false],
	"tool_wrench": ["Adjustable wrench (spanner)", Vector3(1.12, 0.085, 0.281), "t_wrench", "", false, 1.16],
	"tool_screwdriver": ["Screwdriver", Vector3(1.04, 0.166, 0.152), "t_turn", "", false],
	"tool_pliers": ["Pliers", Vector3(1.04, 0.085, 0.354), "t_snap", "", false, 1.12],
	"tool_level": ["Spirit level", Vector3(1.34, 0.203, 0.083), "t_level", "", true],
	"tool_drill": ["Cordless drill", Vector3(0.741, 0.591, 0.19), "t_drill", "", true],
	"tool_drill_brace": ["Brace and bit (medieval hand drill)", Vector3(1.17, 0.173, 0.326), "t_crank", "medieval", false],
	"tool_plane": ["Wood plane", Vector3(0.92, 0.39, 0.19), "t_shave", "medieval", true],
	"tool_crowbar": ["Crowbar", Vector3(1.31, 0.08, 0.26), "t_swing", "", false],
	"tool_trowel": ["Bricklayer's trowel", Vector3(0.95, 0.149, 0.3), "t_tap", "", false],
	"tool_bellows": ["Smith's hand bellows", Vector3(1.03, 0.198, 0.38), "t_puff", "smith", false],
	"tool_anvil": ["Smith's anvil on its stump", Vector3(0.89, 0.84, 0.568), "t_clang", "smith", true],
	"tool_grindstone": ["Smith's grindstone", Vector3(0.724, 0.971, 0.583), "t_grind", "smith", true],
	"tool_box": ["Toolbox", Vector3(0.827, 0.505, 0.421), "t_open", "", true],
	"tool_box_medieval": ["Tool tote (medieval toolbox)", Vector3(0.964, 0.479, 0.397), "t_rattle", "medieval", true],
	"tool_sawhorse": ["Sawhorse", Vector3(1.12, 0.811, 0.581), "", "medieval", true],
	"tool_nails": ["Bucket of nails", Vector3(0.445, 0.387, 0.446), "t_rattle", "", true],
	"tool_tape": ["Tape measure", Vector3(0.508, 0.467, 0.21), "t_tape", "", true],
}

const PRINT := "res://assets/textures/tools/print.png"   # (tools/make_tool_print.gd draws it into tool_shapes.gd SHEET)

static var _cache := {}
static var _mat: ShaderMaterial


static func has(t: String) -> bool:
	return SPECS.has(t)


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[id] = {"shape": "box", "size": s, "label": SPECS[id][0], "cat": "Tools", "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
	return out


static func act(id: String) -> String:
	return SPECS[id][2]


static func medieval(id: String) -> bool:
	return SPECS.has(id) and SPECS[id][3] != ""


static func material(b: String) -> Material:
	if b == "x_label":
		if _mat == null:
			_mat = ShaderMaterial.new()
			_mat.shader = FK.shader(22)
			_mat.set_shader_parameter("mode", 22)
			_mat.set_shader_parameter("sheet", load(PRINT))
		return _mat
	return FK.material(b)


static func make(id: String) -> Node3D:
	if not _cache.has(id):
		_cache[id] = _put_together(id)
	var c: Array = _cache[id]
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Act_Body"
	body.transform = c[1]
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
		mi.material_override = material(e[0])
		FK.dress(mi, e[0])
		(nodes[e[1]] as Node3D).add_child(mi)
	return root


# [[bucket, part, mesh], ...], the body's transform (laid or standing, on the ground, centred), {part: [its transform, hidden?]}, size
static func _put_together(id: String) -> Array:
	var k := {}
	load("res://scripts/tool_shapes.gd").build(id, k)
	var out := []
	var names := k.keys()
	names.sort()
	for b: String in names:
		if b[0] == "x":
			var mesh := CP._end(k[b], true)
			if mesh.get_surface_count() > 0:
				out.append([b.get_slice(":", 0), b.get_slice(":", 1) if ":" in b else "Body", mesh])
	var big: float = SPECS[id][5] if (SPECS[id] as Array).size() > 5 else 1.0
	var base := Transform3D((Basis() if SPECS[id][4] else LAY).scaled(Vector3.ONE * big), Vector3.ZERO)
	var box := AABB()
	var first := true
	var at := {}
	for e: Array in out:
		var hidden: bool = k.has("!" + e[1])
		if e[1] != "Body":
			at[e[1]] = [_at(k, e[1]), hidden]
		if hidden:
			continue
		var xf := base * _at(k, e[1])
		for v in (e[2] as ArrayMesh).get_faces():
			box = AABB(xf * v, Vector3.ZERO) if first else box.expand(xf * v)
			first = false
	base.origin = -Vector3(box.get_center().x, box.position.y, box.get_center().z)
	return [out, base, at, box.size]


static func _at(k: Dictionary, part: String) -> Transform3D:
	var a = k.get("@" + part, Vector3.ZERO)
	return a if a is Transform3D else Transform3D(Basis(), a)


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][3]


# ---------------------------------------------------------------- E

const TIME := {"t_swing": 1.5, "t_snap": 1.3, "t_chop": 2.6, "t_saw": 1.9, "t_paint": 2.8, "t_stir": 2.0, "t_drill": 2.0, "t_crank": 2.2, "t_shave": 2.4, "t_puff": 1.8,
	"t_clang": 2.0, "t_grind": 2.8, "t_open": 2.4, "t_rattle": 1.1, "t_tape": 2.6, "t_level": 2.4, "t_wrench": 1.8, "t_turn": 1.7, "t_tap": 1.1}
const VERBS := {"t_swing": "take a swing", "t_snap": "snap its jaws", "t_chop": "split a log", "t_saw": "saw away", "t_paint": "paint a stroke", "t_stir": "stir the paint", "t_drill": "rev it",
	"t_crank": "crank it", "t_shave": "shave off some curls", "t_puff": "puff", "t_clang": "ring the anvil", "t_grind": "grind up some sparks", "t_open": "peek out", "t_rattle": "rattle",
	"t_tape": "measure up", "t_level": "wobble the bubble", "t_wrench": "work its jaw", "t_turn": "give it a twist", "t_tap": "tap tap tap"}


# [when, sound (prop_anim_sounds.gd), dB]
static func sounds(kind: String) -> Array:
	match kind:
		"t_swing": return [[0.5, "t_whish", -14.0], [0.74, "t_thud", -8.0]]
		"t_snap": return [[0.3, "t_snap", -8.0], [0.62, "t_snap", -8.0], [0.94, "t_snap", -8.0]]
		"t_chop": return [[0.62, "t_whish", -14.0], [0.8, "t_chop", -5.0]]
		"t_saw": return [[0.1, "t_saw", -10.0]]
		"t_paint": return [[0.2, "t_brush", -12.0]]
		"t_stir": return [[0.1, "t_slosh", -12.0]]
		"t_drill": return [[0.02, "t_drill", -13.0]]
		"t_crank": return [[0.1, "t_crank", -13.0]]
		"t_shave": return [[0.15, "t_shave", -11.0], [1.05, "t_shave", -11.0]]
		"t_puff": return [[0.1, "t_puff", -11.0], [0.85, "t_puff", -11.0]]
		"t_clang": return [[0.45, "t_clang", -7.0], [0.95, "t_clang", -10.0], [1.3, "t_clang", -12.0]]
		"t_grind": return [[0.1, "t_grind", -13.0]]
		"t_open": return [[0.1, "toolbox_opens", -9.0], [1.68, "toolbox_swings", -9.0], [2.1, "toolbox_shut", -5.0]]
		"t_rattle": return [[0.05, "t_rattle", -10.0]]
		"t_tape": return [[0.1, "t_tape", -13.0], [2.05, "t_snap", -10.0]]
		"t_wrench": return [[0.1, "t_ratchet", -13.0], [1.0, "t_ratchet", -13.0]]
		"t_turn": return [[0.1, "t_ratchet", -14.0]]
		"t_tap": return [[0.19, "t_tap", -10.0], [0.46, "t_tap", -10.0], [0.73, "t_tap", -10.0]]
	return []


const HAMMER_UP := 0.0525   # m: how much higher the anvil's hammer is held to stand on its face than it lies on its cheek


static func _hump(t: float, a: float, b: float) -> float:   # (0 outside a..b, a smooth 0 > 1 > 0 inside)
	return sin(PI * clampf((t - a) / (b - a), 0.0, 1.0))


static func _put(acts: Dictionary, n: String, xf: Transform3D) -> void:
	(acts[n] as Node3D).transform = xf


static func _move(at: Vector3) -> Transform3D:
	return Transform3D(Basis(), at)


static func pose(id: String, acts: Dictionary, t: float) -> void:
	var kind := act(id)
	var T: float = TIME[kind]
	for n: String in acts:   # (everything home first)
		var nd: Node3D = acts[n]
		nd.transform = nd.get_meta("rest")
		nd.visible = nd.get_meta("shown", true)
	if t <= 0.0 or t >= T:
		return
	var rest := func(n: String) -> Transform3D: return (acts[n] as Node3D).get_meta("rest")
	var body: Transform3D = rest.call("Body")
	var ease := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(T - 0.15, T, t))
	var size: Vector3 = SPECS[id][1]
	match kind:
		"t_swing", "t_tap":   # up on the end of its handle, down with a bang, a little bounce
			var a := 0.0
			if kind == "t_swing":
				a = 0.95 * smoothstep(0.0, 0.5, t) * (1.0 - pow(clampf((t - 0.52) / 0.22, 0.0, 1.0), 2.0)) + 0.1 * _hump(t, 0.76, 1.0) + 0.03 * _hump(t, 1.0, 1.14)
			else:
				a = 0.22 * (_hump(t, 0.0, 0.19) + _hump(t, 0.2, 0.46) + _hump(t, 0.47, 0.73) + 0.2 * _hump(t, 0.74, 0.9))
			var foot := Vector3(-size.x * 0.5, 0.0, 0.0)
			_put(acts, "Body", Transform3D(Basis(Vector3.BACK, a), foot) * _move(-foot) * body)
		"t_snap":
			var g := 0.13 * (_hump(t, 0.0, 0.32) + _hump(t, 0.32, 0.64) + _hump(t, 0.64, 0.96))
			_put(acts, "JawA", (rest.call("JawA") as Transform3D) * Transform3D(Basis(Vector3.BACK, -g), Vector3.ZERO))
			_put(acts, "JawB", (rest.call("JawB") as Transform3D) * Transform3D(Basis(Vector3.BACK, g), Vector3.ZERO))
			_put(acts, "Body", Transform3D(Basis(Vector3.UP, 0.05 * sin(t * 19.0) * ease), Vector3.ZERO) * body)
		"t_chop":   # out of the block, over, down through the billet; its halves lean apart, and it is all put back
			var ax: Transform3D = rest.call("Axe")
			var go := smoothstep(0.0, 0.45, t) * (1.0 - smoothstep(1.7, 2.35, t))
			var up := smoothstep(0.0, 0.42, t) * (1.0 - pow(clampf((t - 0.6) / 0.2, 0.0, 1.0), 2.0))
			var high := 0.95 * up + 0.1 * go * smoothstep(0.6, 0.8, t) + 0.38 * _hump(t, 1.6, 2.4)
			_put(acts, "Axe", Transform3D(ax.basis.rotated(Vector3.BACK, -0.3 * up), ax.origin + Vector3(0.23 * go, high, 0.0)))
			var open := smoothstep(0.78, 1.0, t) * (1.0 - smoothstep(1.95, 2.4, t))
			for q: Array in [["LogL", -1.0], ["LogR", 1.0]]:
				var lg: Transform3D = rest.call(q[0])
				_put(acts, q[0], Transform3D(Basis(Vector3.BACK, -float(q[1]) * 0.36 * open), lg.origin + Vector3(float(q[1]) * 0.05 * open, 0.0, 0.0)))
		"t_saw":
			_put(acts, "Body", _move(Vector3(0.13 * sin(t * TAU * 2.1) * ease, 0.0, 0.0)) * body)
		"t_paint":   # it draws back leaving the stroke before it, then slides home as the paint goes
			var back := 0.55 * smoothstep(0.15, 1.3, t) * (1.0 - smoothstep(1.9, 2.7, t))
			_put(acts, "Body", _move(Vector3(-back, 0.0, 0.0)) * body)
			var s: Node3D = acts["Stroke"]
			s.visible = back > 0.012
			# (a child of the body, but it lies on the floor from the bristles to where they were)
			var x1 := size.x * 0.5 - 0.03
			s.transform = (acts["Body"] as Node3D).transform.affine_inverse() * Transform3D(Basis(Vector3(0, 0, 1), Vector3(maxf(back, 0.01), 0, 0), Vector3(0, 1, 0)), Vector3(x1 - back, 0.0, 0.0))
		"t_stir":
			var st: Transform3D = rest.call("Stick")
			var a := TAU * 2.0 * smoothstep(0.0, T, t)
			_put(acts, "Stick", Transform3D(Basis(Vector3.UP, a) * st.basis, Vector3(st.origin.x * cos(a), st.origin.y, -st.origin.x * sin(a))))
		"t_drill":
			_put(acts, "Chuck", (rest.call("Chuck") as Transform3D) * Transform3D(Basis(Vector3.UP, TAU * 14.0 * smoothstep(0.0, T, t)), Vector3.ZERO))
			_put(acts, "Body", Transform3D(Basis(), Vector3(0.002 * sin(t * 77.0) * ease, 0, 0.0015 * sin(t * 93.0) * ease)) * body)
		"t_crank":   # (up off the floor on its end, so the crank clears it)
			_put(acts, "Crank", (rest.call("Crank") as Transform3D) * Transform3D(Basis(Vector3.UP, TAU * 2.0 * smoothstep(0.1, T - 0.1, t)), Vector3.ZERO))
			_put(acts, "Body", _move(Vector3(0, 0.2 * smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(T - 0.3, T, t)), 0)) * body)
		"t_shave":
			var go := 0.5 - 0.5 * cos(TAU * 2.0 * clampf((t - 0.05) / 1.9, 0.0, 1.0))
			_put(acts, "Body", _move(Vector3(0.22 * go, 0, 0)) * body)
			for i in 4:
				var f := (t - (0.3 + 0.42 * i)) / 0.85
				var n: Node3D = acts["Curl%d" % i]
				n.visible = f > 0.0 and f < 1.0
				if n.visible:
					var big := (0.4 + 0.6 * minf(f * 4.0, 1.0)) * (1.0 - 0.95 * smoothstep(0.85, 1.0, f))
					n.transform = Transform3D(Basis(Vector3(0.3, 0.6, 1.0).normalized(), -7.0 * f).scaled(Vector3.ONE * big),
							(rest.call("Curl%d" % i) as Transform3D).origin + Vector3(0.1 + 0.3 * f, 0.1 + 0.7 * f - 1.05 * f * f, (0.32 if i % 2 == 0 else -0.32) * f))
		"t_puff":
			var sq := _hump(t, 0.05, 0.75) + _hump(t, 0.8, 1.55)
			_put(acts, "Lid", (rest.call("Lid") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, 0.1 * sq), Vector3.ZERO))
			_put(acts, "Hide", (rest.call("Hide") as Transform3D) * Transform3D(Basis.from_scale(Vector3(1.0 + 0.02 * sq, 1.0, 1.0 - 0.5 * sq)), Vector3.ZERO))
			for i in 3:
				var f := (t - (0.2 if i < 2 else 0.95) - 0.12 * (i % 2)) / 0.6
				var n: Node3D = acts["Puff%d" % i]
				n.visible = f > 0.0 and f < 1.0
				if n.visible:
					n.transform = (rest.call("Puff%d" % i) as Transform3D) * Transform3D(Basis.from_scale(Vector3.ONE * (0.35 + 1.3 * f) * (1.0 - 0.95 * smoothstep(0.55, 1.0, f))), Vector3(0.05 * f * (i - 1), 0.32 * f, 0.0))
		"t_clang":
			# It lies on its cheek; to strike it is picked up and turned, so that it comes down with its face (Sara, Jan 1: "like a gavel would"). Then it is laid back.
			var hm: Transform3D = rest.call("Hammer")
			var lift := 0.75 * smoothstep(0.0, 0.28, t) * (1.0 - smoothstep(0.33, 0.45, t)) + 0.5 * _hump(t, 0.47, 0.95) + 0.3 * _hump(t, 0.96, 1.3) + 0.16 * _hump(t, 1.32, 1.9)
			var turned := smoothstep(0.03, 0.26, t) * (1.0 - smoothstep(1.4, 1.84, t))
			var haft := hm.basis.y.normalized()
			_put(acts, "Hammer", Transform3D(Basis(Vector3.BACK, lift) * Basis(haft, turned * PI * 0.5) * hm.basis, hm.origin + Vector3.UP * HAMMER_UP * turned))
			_fly(acts, t, [0.45, 0.95])
		"t_grind":
			_put(acts, "Wheel", (rest.call("Wheel") as Transform3D) * Transform3D(Basis(Vector3.BACK, -TAU * 4.0 * smoothstep(0.0, T, t)), Vector3.ZERO))
			_fly(acts, t, [0.5, 1.0, 1.5, 2.0])
		"t_open":
			var a := 0.85 * smoothstep(0.1, 0.6, t) * (1.0 - smoothstep(1.7, 2.12, t))
			_put(acts, "Lid", (rest.call("Lid") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, -a), Vector3.ZERO))
		"t_rattle":
			var names := acts.keys()
			names.sort()
			var dying := ease * (1.0 - 0.65 * t / T)
			for i in names.size():
				var n: String = names[i]
				if n == "Body":
					continue
				var r: Transform3D = rest.call(n)
				if n.begins_with("Hang"):   # (swinging on its hook)
					_put(acts, n, r * Transform3D(Basis(Vector3.BACK, 0.17 * sin(t * 15.0 + i * 1.3) * dying), Vector3.ZERO))
				else:
					_put(acts, n, _move(Vector3(0, 0.05 * absf(sin(t * 14.0 + i * 0.9)) * dying, 0)) * r)
			_put(acts, "Body", Transform3D(Basis(Vector3.UP, 0.03 * sin(t * 31.0) * ease), Vector3.ZERO) * body)
		"t_tape":
			var out := 0.85 * smoothstep(0.1, 1.1, t) * (1.0 - pow(clampf((t - 1.75) / 0.3, 0.0, 1.0), 2.0))
			(acts["Blade"] as Node3D).visible = out > 0.005
			_put(acts, "Blade", (rest.call("Blade") as Transform3D) * Transform3D(Basis.from_scale(Vector3(out + 0.015, 1.0, 1.0)), Vector3.ZERO))
			_put(acts, "Hook", _move(Vector3(out, 0, 0)) * (rest.call("Hook") as Transform3D))
		"t_level":
			var a := 0.09 * sin(t * 5.2) * ease * (1.0 - 0.5 * t / T)
			_put(acts, "Body", Transform3D(Basis(Vector3.BACK, a), Vector3(0, absf(sin(a)) * size.x * 0.5, 0)) * body)
			_put(acts, "Bubble", _move(Vector3(0.034 * sin(t * 5.2 - 0.9) * ease, 0, 0)) * (rest.call("Bubble") as Transform3D))
		"t_wrench":
			var a := 0.5 - 0.5 * cos(TAU * t / T)
			_put(acts, "Slide", (rest.call("Slide") as Transform3D) * _move(Vector3(-0.055 * a, 0, 0)))
			_put(acts, "Worm", (rest.call("Worm") as Transform3D) * Transform3D(Basis(Vector3.UP, TAU * 2.0 * a), Vector3.ZERO))
		"t_turn":
			var mid := Vector3(0, size.y * 0.5, 0)
			_put(acts, "Body", Transform3D(Basis(Vector3.RIGHT, TAU * 2.0 * smoothstep(0.05, T - 0.05, t)), mid) * _move(-mid) * body)


# Sparks jumping at each strike: each its own arc, the same on every screen.
static func _fly(acts: Dictionary, t: float, when: Array) -> void:
	for i in 10:
		var n: Node3D = acts["Spark%d" % i]
		n.visible = false
		for w: float in when:
			var f := (t - w - 0.012 * (i % 4)) / (0.34 + 0.03 * (i % 5))
			if f <= 0.0 or f >= 1.0:
				continue
			var a := i * 2.4 + w * 3.0
			var v := Vector3(cos(a) * (0.5 + 0.1 * (i % 3)), 0.85 + 0.16 * (i % 4), sin(a) * 0.5)
			var d := v + Vector3(0, -2.6 * f, 0)
			n.visible = true
			n.transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT).scaled(Vector3.ONE * (1.0 - 0.7 * f)),
					(n.get_meta("rest") as Transform3D).origin + v * f * 0.4 + Vector3(0, -0.5 * f * f, 0))
			break
