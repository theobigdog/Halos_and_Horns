# The Gate to Hell (Ted, Dec 20: "We have Pearly Gates but no Gate to Hell? Where is Karen supposed to work then?"):
# the Pearly Gates checkpoint's counterpart (pearly_checkpoint.gd). A "building" kind ("hell_gate"), NOT walk-in, made to
# the same plan: the same opening, piers, railings, causeway and queue lane in the same places, the gates standing wide
# open for good, collision that matches what you see, not resizable. Front +z, origin the bottom middle. Four looks:
#   0 Classic        two towers of black basalt courses, fire showing in every joint; on each face a great ram-horned
#                    skull in an iron sunburst with a knocker ring in its teeth, a row of fangs under the cap, a brazier
#                    on top. Two huge horns grow in from the towers and cross over the gate behind a bat-winged horned
#                    skull; under them an iron thorn arch, and on its chains, hung a little crooked, the sign: ALL OTHER
#                    ARRIVALS (on the back: NO EXIT). Iron gates of barbed bars, tridents and skulls. The causeway is
#                    flagstones over lava. Where heaven has clouds, basalt columns stand round the towers' feet in lava.
#                    A queue lane of horned iron posts and chains.
#                    KAREN'S DESK: the reception desk under a bat-wing canopy, turned to face whoever comes up the
#                    causeway: RECEPTION, NOW SERVING 0003, and her name on the counter. Its back is open, so whoever
#                    plays her can stand behind it. Across the lane a take-a-number machine (its next ticket is
#                    666,613) and a bench where somebody has been waiting a very long time.
#   1 Modern         the same place run as an office: polished black stone, steel, red light strips and red glass, a
#                    horned ring of light over a lit board, belts, a horned scanner arch, a glass screen on the desk.
#   2 Ossuary        pale bone-coloured stone, rust, white horns.
#   3 Frozen over    it finally happened: frosted stone, columns of ice, icicles, blue fire.
# Nothing here looks usable that isn't: no handles, no bell; the counter is bare but for the fixed name plate, so a map
# can set its own props on it (Ted's Market rule).
#
# Light: one red OmniLight over the causeway (Lamp: comes on with the dark; look 3's is blue), no shadows, no glint, no
# fog haze. Letters, strips and lava glow under the glow threshold and hold steady; the fires are the shared flame.
# Collision: boxes, cylinders and hulls for everything you can bump into; the back of the desk is open.
# Materials: the Demon Den's stone, iron, bone, tooth, wood and leather, the lava moat's lava, the checkpoint's globe
# and steel, holy_lights' coals, flame_fx.gd's fire; its own polished stone, ice and red glass here.
extends RefCounted

const PG = preload("res://scripts/playground.gd")
const HL = preload("res://scripts/holy_lights.gd")
const CH = preload("res://scripts/cloud_houses.gd")
const PC = preload("res://scripts/pearly_checkpoint.gd")
const DD = preload("res://scripts/demon_den.gd")
const DS = preload("res://scripts/den_skull.gd")
const SK = preload("res://scripts/den_skeleton.gd")
const BB = preload("res://scripts/bone_bridge.gd")
const Cobweb = preload("res://scripts/cobweb.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const Lamp = preload("res://scripts/lamp.gd")
const LET = preload("res://scripts/hell_gate_lettering.gd")

const KINDS := {"hell_gate": "Gate to Hell (hellish)"}
const LOOKS := ["Classic: basalt, fire and horns", "Modern: black stone and red glass office", "Ossuary: bone stone and rust",
		"Frozen over: ice and blue fire"]

# The plan (metres): the Pearly Gates' own
const PX := 2.05         # the towers' middles
const PAVE_Y := 0.08     # the causeway's top
const LEAF_W := 1.5
const SCAN_Z := 0.95
const DESK := Vector3(3.15, 0, 3.0)
const DESK_YAW := -0.9   # (its front turned from +z toward the lane)

const RED := Color(1.0, 0.2, 0.1)
const EMBER := Color(1.0, 0.42, 0.12)
const STEEL := Color(0.5, 0.5, 0.53)
const PAPER := Color(0.93, 0.9, 0.82)
const SLATE := Color(0.13, 0.12, 0.135)   # (the office's polished stone)

const DEN := ["stone", "iron", "bone", "tooth", "wood", "leather"]
const OTHERS := {"steel": ["pc", "steel"], "paint": ["ch", "paint"], "brass": ["ch", "gilt"]}
const OWN := {"ice": 0, "slab": 1, "sign": 2}   # (this file's shader: what mode)

static var _built := {}
static var _mats := {}
static var _size := Vector3.ZERO


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(_kind := "") -> Array:
	return LOOKS


# The widest look's box.
static func size(_kind := "") -> Vector3:
	if _size == Vector3.ZERO:
		for look in LOOKS.size():
			var s: Vector3 = _data(look)["size"]
			_size = Vector3(maxf(_size.x, s.x), maxf(_size.y, s.y), maxf(_size.z, s.z))
	return _size


static func make(_kind := "hell_gate", look := 0) -> Node3D:
	look = clampi(look, 0, LOOKS.size() - 1)
	var d := _data(look)
	var root := Node3D.new()
	root.name = "HellGate"
	root.set_meta("hell_gate", look)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = d["mesh"]
	root.add_child(mi)
	var fl := MeshInstance3D.new()
	fl.name = "Flames"
	fl.mesh = d["flames"]
	fl.material_override = flame_material(look)
	FlameFX.dress(fl)
	root.add_child(fl)
	var w := MeshInstance3D.new()
	w.name = "Cobweb"
	w.mesh = d["web"]
	Cobweb.dress(w)
	w.material_override = Cobweb.material()
	root.add_child(w)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in d["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	var l := OmniLight3D.new()
	l.name = "Light"
	l.light_color = _pal(look)["light"]
	l.light_energy = 1.3
	l.omni_range = 8.5
	l.shadow_enabled = false
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	var lamp := Lamp.new()
	lamp.name = "Lamp"
	lamp.position = Vector3(0, 3.4, 1.9)
	lamp.setup(l, true, 0.0)
	root.add_child(lamp)
	return root


# Every material it uses (fx_warmup.gd compiles them before a round).
static func materials() -> Array:
	var out := []
	for b in DEN + OTHERS.keys() + OWN.keys() + ["coals", "redglass"]:
		out.append(material(b))
	for look in LOOKS.size():
		out.append(material("lava", look))
	out.append(flame_material(0))
	out.append(flame_material(3))
	return out


static func flame_material(look: int) -> ShaderMaterial:
	if look == 3:
		return FlameFX.material_rgb(Color(0.86, 0.96, 1.0), Color(0.25, 0.6, 1.0), Color(0.08, 0.2, 0.75))
	return FlameFX.material("hell")


static func material(bucket: String, look := 0) -> Material:
	if bucket in DEN:
		return DD.part_material(bucket, false)
	if OTHERS.has(bucket):
		var o: Array = OTHERS[bucket]
		return PC.material(o[1]) if o[0] == "pc" else CH.material(o[1])
	if bucket == "coals":
		return HL.material("coals")
	if bucket == "lava" and look != 3:
		return BB.lava_material([0, 1, 3][look])
	if _mats.has(bucket):
		return _mats[bucket]
	var m: Material
	match bucket:
		"redglass":
			var g := StandardMaterial3D.new()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.62, 0.06, 0.07, 0.5)
			g.roughness = 0.12
			g.metallic_specular = 0.6
			m = g
		"lava":   # (look 3: what was lava, slowed to a crawl and gone blue)
			var f: ShaderMaterial = BB.lava_material(0).duplicate()
			f.set_shader_parameter("hot", Vector3(0.75, 0.93, 1.0))
			f.set_shader_parameter("warm", Vector3(0.2, 0.5, 0.85))
			f.set_shader_parameter("crust", Vector3(0.5, 0.64, 0.74))
			f.set_shader_parameter("open", 0.42)
			f.set_shader_parameter("glow", 0.4)
			f.set_shader_parameter("speed", 0.004)
			m = f
		_:
			var sm := ShaderMaterial.new()
			if not _mats.has("shader"):
				var sh: Shader = load("res://scripts/shader_ahead.gd").of(OWN_SHADER)
				_mats["shader"] = sh
			sm.shader = _mats["shader"]
			sm.set_shader_parameter("mode", OWN.get(bucket, 1))
			m = sm
	_mats[bucket] = m
	return m


static func _data(look: int) -> Dictionary:
	if not _built.has(look):
		_built[look] = _build(look)
	return _built[look]


# stone: the towers' courses; dark: plinths and caps; iron; hot: the points that glow (alpha under 1 on the Den's iron);
# horn / tip; sign: the letters; col: the columns round the feet
static func _pal(look: int) -> Dictionary:
	match look:
		1:
			return {"stone": SLATE, "dark": Color(0.08, 0.075, 0.085), "iron": Color(0.16, 0.16, 0.175), "hot": 1.0, "horn": Color(0.2, 0.16, 0.16),
					"tip": Color(0.55, 0.08, 0.07), "sign": RED, "wood": Color(0.2, 0.15, 0.13), "burnt": 0.0, "wing": Color(0.45, 0.05, 0.06),
					"col": Color(0.15, 0.14, 0.15), "top": Color(0.3, 0.05, 0.055), "light": Color(1.0, 0.26, 0.16)}
		2:
			return {"stone": Color(0.76, 0.69, 0.55), "dark": Color(0.6, 0.52, 0.4), "iron": Color(0.36, 0.2, 0.14), "hot": 0.62, "horn": Color(0.88, 0.82, 0.68),
					"tip": Color(0.4, 0.27, 0.17), "sign": EMBER, "wood": Color(0.36, 0.24, 0.15), "burnt": 0.3, "wing": Color(0.5, 0.27, 0.19),
					"col": Color(0.66, 0.58, 0.45), "top": Color(0.42, 0.12, 0.09), "light": Color(1.0, 0.45, 0.2)}
		3:
			return {"stone": Color(0.5, 0.58, 0.66), "dark": Color(0.38, 0.45, 0.53), "iron": Color(0.3, 0.34, 0.4), "hot": 1.0, "horn": Color(0.55, 0.62, 0.7),
					"tip": Color(0.92, 0.97, 1.0), "sign": Color(0.6, 0.88, 1.0), "wood": Color(0.4, 0.38, 0.37), "burnt": 0.0, "wing": Color(0.3, 0.4, 0.55),
					"col": Color(0.66, 0.84, 0.95), "top": Color(0.2, 0.32, 0.48), "light": Color(0.45, 0.7, 1.0)}
	return {"stone": Color(0.2, 0.17, 0.175), "dark": Color(0.13, 0.11, 0.115), "iron": Color(0.16, 0.155, 0.17), "hot": 0.62, "horn": Color(0.42, 0.3, 0.2),
			"tip": Color(0.06, 0.04, 0.04), "sign": EMBER, "wood": Color(0.24, 0.14, 0.09), "burnt": 0.85, "wing": Color(0.4, 0.06, 0.055),
			"col": Color(0.17, 0.15, 0.155), "top": Color(0.3, 0.045, 0.05), "light": Color(1.0, 0.33, 0.14)}


static func _build(look: int) -> Dictionary:
	var k := PG.Kit.new()
	var P := _pal(look)
	P["look"] = look
	_causeway(k, P)
	for s: float in [-1.0, 1.0]:
		if look == 1:
			_tower_modern(k, P, s)
			_leaf_glass(k, s)
			_wing_glass(k, P, s)
		else:
			_tower(k, P, s)
			_leaf(k, P, s)
			_wing(k, P, s)
		_columns(k, P, s)
	if look == 1:
		_lintel(k)
		_scanner(k, P)
		for s: float in [-1.0, 1.0]:
			var posts := [Vector3(s * 0.95, PAVE_Y, 3.55), Vector3(s * 0.95, PAVE_Y, 2.35)]
			for p: Vector3 in posts:
				_belt_post(k, p)
			_belt(k, posts[0], posts[1])
			_belt(k, posts[1], Vector3(s * 0.66, PAVE_Y, SCAN_Z + 0.26))
	else:
		_arch(k, P)
		for s: float in [-1.0, 1.0]:
			var posts := [Vector3(s * 1.22, PAVE_Y, 1.3), Vector3(s * 1.22, PAVE_Y, 2.6), Vector3(s * 1.22, PAVE_Y, 3.9)]
			for p: Vector3 in posts:
				_queue_post(k, P, p)
			for j in 2:
				_queue_chain(k, P, posts[j], posts[j + 1])
	_reception(k, P)
	_ticket_machine(k, P, Vector3(-2.1, 0, 3.35), 0.45)
	_waiting(k, P, Transform3D(Basis(Vector3.UP, 1.05), Vector3(-3.2, 0, 2.2)))
	var flames: ArrayMesh = null
	var web: ArrayMesh = null
	var mesh := ArrayMesh.new()
	var names: Array = k.sts.keys()
	names.sort()
	for b: String in names:
		var st: SurfaceTool = k.sts[b]
		if b == "flame_hell":
			flames = st.commit()
			continue
		st.generate_normals()
		st.index()
		if b == "cobweb":
			web = st.commit()
			continue
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(b, look))
		mesh.surface_set_name(mesh.get_surface_count() - 1, b)
	var box := mesh.get_aabb()
	var hx := maxf(absf(box.position.x), absf(box.end.x))
	var hz := maxf(absf(box.position.z), absf(box.end.z))
	return {"mesh": mesh, "flames": flames, "web": web, "shapes": k.shapes, "size": Vector3(hx * 2.0, box.end.y, hz * 2.0)}


# ---------------------------------------------------------------- ground

# The causeway: flagstones over lava that shows in every joint (the office: one polished slab, a red strip each side).
static func _causeway(k, P: Dictionary) -> void:
	var w := 2.9
	var z0 := -2.4
	var z1 := 4.6
	k.box_shape(Vector3(0, PAVE_Y * 0.5, (z0 + z1) * 0.5), Vector3(w, PAVE_Y, z1 - z0))
	if P["look"] == 1:
		_box(k, "slab", Vector3(0, PAVE_Y * 0.5, 1.1), Vector3(w, PAVE_Y, 7.0), 0.012, SLATE.lightened(0.04), Basis(), false)
		for s: float in [-1.0, 1.0]:
			_box(k, "sign", Vector3(s * 1.36, PAVE_Y - 0.004, 1.1), Vector3(0.05, 0.02, 6.7), 0.004, RED, Basis(), false)
		return
	_box(k, "lava", Vector3(0, 0.024, 1.1), Vector3(w - 0.1, 0.048, 6.9), 0.004, Color.WHITE, Basis(), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 66613
	var gap := 0.045
	var z := z0
	var row := 0
	while z < z1 - 0.2:
		var d := minf(rng.randf_range(0.5, 0.72), z1 - z)
		if z1 - z - d < 0.35:
			d = z1 - z
		var n := 3 if row % 2 == 0 else 4
		var cuts := []
		for i in n + 1:
			cuts.append(-w * 0.5 + w * (i + (rng.randf_range(-0.16, 0.16) if i > 0 and i < n else 0.0)) / n)
		for i in n:
			var a: float = cuts[i] + (gap * 0.5 if i > 0 else 0.0)
			var b: float = cuts[i + 1] - (gap * 0.5 if i < n - 1 else 0.0)
			var ga := gap * 0.5 if z > z0 else 0.0
			var gb := gap * 0.5 if z + d < z1 else 0.0
			# (each stone a slightly skewed four-sided block, its top a hair higher or lower than the next)
			var j := func() -> float: return rng.randf_range(0.0, 0.018)
			var pts := [Vector2(a + j.call(), -(z + ga + j.call())), Vector2(b - j.call(), -(z + ga + j.call())),
					Vector2(b - j.call(), -(z + d - gb - j.call())), Vector2(a + j.call(), -(z + d - gb - j.call()))]
			var c: Color = (P["stone"] as Color).lightened(rng.randf_range(0.0, 0.1))
			_prism(k, "stone", pts, 0.0, PAVE_Y - rng.randf_range(0.0, 0.007), 0.016, c)
		z += d
		row += 1


# Basalt columns (or ice) round the feet of a tower, its railing and end post, standing in lava: tall by the wall, low at
# the rim, some missing so the lava shows. Six-sided, close-packed; their own numbers, the same on every screen.
static func _columns(k, P: Dictionary, s: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 81307 + (3 if s > 0.0 else 0)
	var c := Vector2(4.05, 0.02)
	var rad := Vector2(1.85, 1.2)
	var R := 0.183
	var stepx := R * 1.7321 + 0.022
	var stepz := stepx * 0.866
	var part: String = {1: "slab", 3: "ice"}.get(P["look"], "stone")
	var pool := []
	for i in 22:
		var a := TAU * i / 22.0
		pool.append(Vector2(s * (c.x + cos(a) * (rad.x - 0.32)), -(c.y + sin(a) * (rad.y - 0.16))))
	_prism(k, "lava", pool, 0.0, 0.055, 0.0, Color.WHITE)
	var hull := PackedVector3Array()
	for p: Vector2 in pool:
		hull.append(Vector3(p.x, 0.0, -p.y))
		hull.append(Vector3(p.x, 0.055, -p.y))
	_hull(k, hull)
	for iz in range(-7, 8):
		for ix in range(-7, 8):
			var x := ix * stepx + (0.5 * stepx if iz % 2 != 0 else 0.0)
			var z := iz * stepz
			var r1 := rng.randf()
			var r2 := rng.randf()
			var r3 := rng.randf()
			var d := Vector2(x / rad.x, z / rad.y).length()
			if d > 1.0:
				continue
			var px := c.x + x
			var pz := c.y + z
			if absf(px - PX) < 0.61 + R and absf(pz) < 0.61 + R:
				continue   # (the tower's plinth)
			if absf(px - 4.72) < 0.33 + R and absf(pz) < 0.33 + R:
				continue   # (the end post)
			if absf(pz) < 0.24 + R:
				continue   # (the wall)
			if pz < 0.0 and px < 2.0 + R:
				continue   # (behind the tower: clear of the open leaf)
			if d < 0.93 and r1 < 0.16:
				continue   # (one gone: the lava shows)
			var h := 0.07 + 0.95 * pow(1.0 - d, 0.8) * (0.35 + 0.85 * r2)
			var col: Color = (P["col"] as Color).lightened(r3 * 0.12) if r3 > 0.5 else (P["col"] as Color).darkened(r3 * 0.24)
			var hex := []
			for i in 6:
				var a := TAU * (i + 0.5) / 6.0
				hex.append(Vector2(s * px + cos(a) * R, -(pz + sin(a) * R)))
			_prism(k, part, hex, 0.0, h, 0.018 if h > 0.16 else 0.0, col)
			if h > 0.1:
				k.cyl_shape(Vector3(s * px, h * 0.5, pz), R * 0.95, h)


# ---------------------------------------------------------------- the towers

static func _half(y: float) -> float:
	return lerpf(0.475, 0.405, clampf((y - 0.5) / 3.1, 0.0, 1.0))


static func _tower(k, P: Dictionary, s: float) -> void:
	var x := s * PX
	var st: Color = P["stone"]
	var iron: SurfaceTool = k.st("iron")
	var I: Color = P["iron"]
	_box(k, "stone", Vector3(x, 0.17, 0), Vector3(1.2, 0.34, 1.2), 0.035, P["dark"])
	_box(k, "stone", Vector3(x, 0.42, 0), Vector3(1.06, 0.2, 1.06), 0.03, st, Basis(), false)
	# the courses, each turned a hair from the last, and the fire between them
	_box(k, "lava", Vector3(x, 2.05, 0), Vector3(0.7, 3.2, 0.7), 0.0, Color.WHITE, Basis(), false)
	var y := 0.545
	var rng := RandomNumberGenerator.new()
	rng.seed = 4104 + int(s)
	for i in 6:
		var h := 0.485
		var hf := _half(y + h * 0.5)
		_box(k, "stone", Vector3(x, y + h * 0.5, 0), Vector3(hf * 2.0, h, hf * 2.0), 0.035, st.lightened(rng.randf_range(0.0, 0.09)),
				Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)), false)
		y += h + 0.028
	k.box_shape(Vector3(x, 2.1, 0), Vector3(0.9, 3.2, 0.9))
	# iron bands with studs, low and high
	for yb: float in [0.92, 3.3]:
		var hb := _half(yb) + 0.028
		_box(k, "iron", Vector3(x, yb, 0), Vector3(hb * 2.0, 0.1, hb * 2.0), 0.012, I, Basis(), false)
		for f: float in [-1.0, 1.0]:
			for i in 3:
				k.blob(iron, Vector3(x + lerpf(-hb + 0.1, hb - 0.1, i / 2.0), yb, f * hb), Vector3(0.028, 0.028, 0.022), I.lightened(0.1), 3, 5)
	# the cap: a neck, a slab, a thinner slab; fangs all round under it
	_box(k, "stone", Vector3(x, 3.68, 0), Vector3(0.94, 0.14, 0.94), 0.02, P["dark"], Basis(), false)
	_box(k, "stone", Vector3(x, 3.84, 0), Vector3(1.22, 0.2, 1.22), 0.035, st)
	_box(k, "stone", Vector3(x, 3.985, 0), Vector3(1.1, 0.1, 1.1), 0.025, P["dark"])
	for side in 4:
		var b := Basis(Vector3.UP, side * PI * 0.5)
		for i in 5:
			var u := -0.46 + i * 0.23
			var ln := 0.25 if i == 0 or i == 3 else (0.17 if i % 2 == 0 else 0.12)
			var at := Vector3(x, 3.75, 0) + b * Vector3(u, 0, 0.545)
			var tip := at + b * Vector3(0, -ln, 0.012)
			if P["look"] == 3:
				_taper(k, k.st("ice"), [at, at.lerp(tip, 0.5), tip + Vector3(0, -ln * 0.5, 0)], [0.036, 0.022, 0.0], P["col"], 5)
			else:
				_taper(k, k.st("tooth"), [at, at.lerp(tip, 0.5) + b * Vector3(0, 0, 0.012), tip], [0.042, 0.03, 0.0], Color(0.9, 0.84, 0.68), 5)
	# the skull on the front and the back: an iron sunburst, ram's horns, a knocker ring in its teeth
	for f: float in [1.0, -1.0]:
		var turn := Basis(Vector3.UP, 0.0 if f > 0.0 else PI)
		var xf := Transform3D(turn, Vector3(x, 2.36, f * _half(2.35)))
		_sunburst(k, P, xf, 0.3, 0.52)
		var sx := xf * Transform3D(Basis(), Vector3(0, 0.02, 0.11))
		if f < 0.0:   # (the back's has a spiked boss instead)
			_boss(k, P, xf, 1.0)
			continue
		DS.skull(k.sts, sx, 2.35, 0)
		for h: float in [-1.0, 1.0]:   # ram's horns: out of the temples, back round the ears and forward
			_horn(k, P, sx, [Vector3(h * 0.12, 0.13, 0.03), Vector3(h * 0.25, 0.2, 0.0), Vector3(h * 0.36, 0.12, 0.0), Vector3(h * 0.38, -0.03, 0.03),
					Vector3(h * 0.3, -0.13, 0.09), Vector3(h * 0.21, -0.1, 0.16), Vector3(h * 0.2, -0.02, 0.19)], 0.058, 7)
		k.torus(iron, sx * Vector3(0, -0.3, 0.19), turn * Vector3(0, 0.18, 1).normalized(), 0.105, 0.018, I.lightened(0.06), 16, 5)
		k.box_shape(xf * Vector3(0, 0, 0.14), Vector3(0.62, 0.6, 0.28), turn)
	_brazier(k, P, Vector3(x + s * 0.13, 4.035, 0), 1.0)


# An iron plate with long and short spikes round it (the hellish answer to the sunburst on heaven's piers). xf: its
# middle on the wall, +z out.
static func _sunburst(k, P: Dictionary, xf: Transform3D, r: float, reach: float) -> void:
	var iron: SurfaceTool = k.st("iron")
	var I: Color = P["iron"]
	var t := r / 0.3
	k.lathe(iron, [[0.0, -0.02 * t, I], [r, -0.02 * t, null, true], [r, 0.03 * t, null, true], [r * 0.9, 0.045 * t], [r * 0.8, 0.03 * t, null, true], [0.0, 0.03 * t]], 18,
			xf.origin, Callable(), xf.basis * Basis(Vector3.RIGHT, PI * 0.5))
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0
		var d := Vector3(cos(a), sin(a), 0)
		var ln := reach if i % 2 == 0 else reach * 0.78
		_blade(k, iron, xf, d * r * 0.93, d * ln, 0.036 * t, 0.02 * t, I)


# A round iron boss drawn out to a spike. xf: its middle on the wall, +z out.
static func _boss(k, P: Dictionary, xf: Transform3D, sc: float) -> void:
	k.lathe(k.st("iron"), [[0.0, 0.0, P["iron"]], [0.19 * sc, 0.0, null, true], [0.17 * sc, 0.05 * sc], [0.1 * sc, 0.09 * sc], [0.055 * sc, 0.11 * sc, null, true], [0.0, 0.3 * sc]], 16,
			xf.origin, Callable(), xf.basis * Basis(Vector3.RIGHT, PI * 0.5))


# A flat blade from a to b (in xf's plane, a few cm proud of it): four faces, a ridge down its middle.
static func _blade(k, s: SurfaceTool, xf: Transform3D, a: Vector3, b: Vector3, w: float, t: float, col: Color) -> void:
	var d := (b - a).normalized()
	var side := Vector3(-d.y, d.x, 0) * w
	var up := Vector3(0, 0, t)
	var p := [xf * (a + side), xf * (a - side), xf * (a + up), xf * (a - up * 0.5), xf * b]
	for f: Array in [[0, 2, side + up], [2, 1, up - side], [1, 3, -side - up], [3, 0, side - up]]:
		k.grp(s)
		k.tri(s, p[f[0]], p[f[1]], p[4], col, xf.basis * (f[2] as Vector3))
	k.grp(s)
	k.quad(s, p[0], p[2], p[1], p[3], col, xf.basis * -d)


# A horn through `pts` (in xf's space), r thick at its root, ringed, dark or pale at the tip by the look. Returns its
# path and its radii.
static func _horn(k, P: Dictionary, xf: Transform3D, pts: Array, r: float, sides := 8, per := 3, ridge := 0.1) -> Array:
	var path := []
	for i in pts.size() - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for q in per:
			path.append(xf * p1.cubic_interpolate(p2, p0, p3, float(q) / per))
	path.append(xf * (pts[-1] as Vector3))
	var radii := []
	var n := path.size()
	for i in n:
		var u := float(i) / (n - 1)
		radii.append(r * pow(1.0 - u, 0.72) * (1.0 + (ridge if i % 2 == 1 and u < 0.9 else 0.0)))
	var c0: Color = P["horn"]
	var c1: Color = P["tip"]
	_taper(k, k.st("bone"), path, radii, c0, sides, c1, 0.16)
	return [path, radii]


# A brazier: three clawed legs, a wide spiked bowl of coals, a fire.
static func _brazier(k, P: Dictionary, at: Vector3, sc: float) -> void:
	var iron: SurfaceTool = k.st("iron")
	var I: Color = P["iron"]
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var d := Vector3(cos(a), 0, sin(a)) * sc
		_taper(k, iron, [at + d * 0.27, at + d * 0.23 + Vector3(0, 0.07 * sc, 0), at + d * 0.12 + Vector3(0, 0.17 * sc, 0), at + d * 0.17 + Vector3(0, 0.27 * sc, 0)],
				[0.012 * sc, 0.028 * sc, 0.026 * sc, 0.03 * sc], I, 7)
	var prof := []
	for p: Array in [[0.0, 0.17, I], [0.08, 0.17, null, true], [0.2, 0.24], [0.29, 0.35], [0.32, 0.42, null, true], [0.3, 0.435, null, true], [0.26, 0.37], [0.0, 0.33]]:
		var q := p.duplicate()
		q[0] *= sc
		q[1] *= sc
		prof.append(q)
	k.lathe(iron, prof, 18, at)
	for i in 7:
		var a := TAU * i / 7.0
		var d := Vector3(cos(a), 0, sin(a)) * sc
		_taper(k, iron, [at + d * 0.3 + Vector3(0, 0.4 * sc, 0), at + d * 0.35 + Vector3(0, 0.47 * sc, 0), at + d * 0.345 + Vector3(0, 0.6 * sc, 0)], [0.024 * sc, 0.018 * sc, 0.0], I, 5)
	for i in 7:   # the coals: one in the middle, six round it, the middle hottest
		var a := TAU * i / 6.0 + at.x
		var d := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 6 else 0.165) * sc
		k.blob(k.st("coals"), at + d + Vector3(0, (0.4 if i == 6 else 0.375) * sc, 0), Vector3(0.095, 0.07, 0.085) * sc, Color(HL.COAL.r, HL.COAL.g, HL.COAL.b, 1.0 if i == 6 else 0.5 + 0.12 * (i % 3)), 4, 7, 0.2)
	HL._fire(k, "flame_hell", at + Vector3(0, 0.4 * sc, 0), 0.2 * sc, 0.72 * sc, 0.13 + at.x * 0.1, 0.6)
	k.cyl_shape(at + Vector3(0, 0.25 * sc, 0), 0.3 * sc, 0.5 * sc)


# ---------------------------------------------------------------- the gates (standing wide open: they never close)

static func _leaf_top(u: float) -> float:
	return 2.7 + 0.5 * pow(u / LEAF_W, 2.0)


# An iron leaf: stiles, rails, barbed bars ending in tridents and hot spear tips by turns, a spiked ring with a skull
# looking out of each side.
static func _leaf(k, P: Dictionary, s: float) -> void:
	var xf: Transform3D = PC._leaf_xf(s)
	var g: SurfaceTool = k.st("iron")
	var I: Color = P["iron"]
	var hot := Color(I.r, I.g, I.b, P["hot"])
	var y0 := 0.14
	var W := LEAF_W
	var L := func(u: float, y: float, z := 0.0) -> Vector3: return xf * Vector3(u, y, z)
	k.cbox(g, L.call(0.04, (y0 + 2.86) * 0.5), Vector3(0.08, 2.86 - y0, 0.08), 0.012, I, xf.basis)
	k.cbox(g, L.call(W - 0.035, (y0 + 3.26) * 0.5), Vector3(0.07, 3.26 - y0, 0.07), 0.012, I, xf.basis)
	for top: Vector3 in [L.call(0.04, 2.85), L.call(W - 0.035, 3.25)]:
		_taper(k, g, [top, top + Vector3(0, 0.05, 0), top + Vector3(0, 0.11, 0), top + Vector3(0, 0.34, 0)], [0.03, 0.055, 0.045, 0.0], I, 8)
	for y: float in [0.3, 1.08, 2.22]:
		k.cbox(g, L.call(W * 0.5, y), Vector3(W - 0.06, 0.065, 0.05), 0.01, I, xf.basis)
		for i in 2:   # rivets
			for f: float in [-1.0, 1.0]:
				k.blob(g, L.call(0.12 + i * (W - 0.24), y, f * 0.026), Vector3(0.016, 0.016, 0.013), I.lightened(0.1), 3, 5)
	var uc := W * 0.5
	var yc := 1.65
	var R := 0.4
	k.torus(g, L.call(uc, yc), xf.basis.z, R, 0.028, I, 28, 5)
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var d := Vector3(cos(a), sin(a), 0)
		_blade(k, g, xf, Vector3(uc, yc, 0) + d * (R - 0.015), Vector3(uc, yc, 0) + d * (R - (0.17 if i % 2 == 0 else 0.1)), 0.024, 0.016, I)
	DS.skull(k.sts, xf * Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(uc, yc, 0)), 1.5, 2)   # (it looks across the way through)
	for i in 4:   # (the stays that hold the skulls in the ring)
		var d := Vector3(cos(i * PI * 0.5), sin(i * PI * 0.5), 0)
		_taper(k, g, [xf * (Vector3(uc, yc, 0) + d * 0.06), xf * (Vector3(uc, yc, 0) + d * R)], [0.013, 0.013], I, 5)
	var n := 9
	for i in range(1, n + 1):
		var u := lerpf(0.04, W - 0.035, float(i) / (n + 1))
		var top := _leaf_top(u) + (0.0 if i % 2 == 0 else -0.16)
		var du := absf(u - uc)
		if du < R + 0.02:
			var h := sqrt(maxf((R + 0.01) * (R + 0.01) - du * du, 0.0))
			_taper(k, g, [L.call(u, y0), L.call(u, yc - h)], [0.017, 0.017], I, 6)
			_taper(k, g, [L.call(u, yc + h), L.call(u, top)], [0.017, 0.017], I, 6)
		else:
			_taper(k, g, [L.call(u, y0), L.call(u, top)], [0.017, 0.017], I, 6)
		if i % 2 == 0:
			_trident(k, g, xf, Vector3(u, top, 0), 0.3, I, hot)
		else:
			_taper(k, g, [L.call(u, top - 0.01), L.call(u, top + 0.05), L.call(u, top + 0.2)], [0.014, 0.034, 0.0], hot, 6)
		for q3 in 3:   # barbs, crossed, by turns
			if (i + q3) % 2 == 0:
				continue
			var y: float = [0.55, 0.82, 2.42][q3]
			var q := 1.0 if (i / 2 + q3) % 2 == 0 else -1.0
			_taper(k, g, [L.call(u - q * 0.05, y - 0.03, -0.012), L.call(u, y, 0.0), L.call(u + q * 0.06, y + 0.035, 0.012)], [0.0, 0.012, 0.0], I, 4)
	k.box_shape(L.call(W * 0.5, (y0 + 3.2) * 0.5), Vector3(W, 3.2 - y0, 0.09), xf.basis)
	k.box_shape(L.call(uc, yc), Vector3(0.24, 0.28, 0.34), xf.basis)


# A trident's head standing at `at` (in xf's space), h tall: a straight middle prong and two that bow out and up.
static func _trident(k, g: SurfaceTool, xf: Transform3D, at: Vector3, h: float, col: Color, tip: Color) -> void:
	_taper(k, g, [xf * (at + Vector3(0, -0.01, 0)), xf * (at + Vector3(0, h * 0.62, 0))], [0.0155, 0.013], col, 5)
	_taper(k, g, [xf * (at + Vector3(0, h * 0.62, 0)), xf * (at + Vector3(0, h * 0.7, 0)), xf * (at + Vector3(0, h, 0))], [0.013, 0.025, 0.0], tip, 5)
	for q: float in [-1.0, 1.0]:
		_taper(k, g, [xf * (at + Vector3(0, h * 0.14, 0)), xf * (at + Vector3(q * h * 0.2, h * 0.22, 0)), xf * (at + Vector3(q * h * 0.23, h * 0.56, 0))], [0.012, 0.013, 0.012], col, 5)
		_taper(k, g, [xf * (at + Vector3(q * h * 0.23, h * 0.56, 0)), xf * (at + Vector3(q * h * 0.23, h * 0.63, 0)), xf * (at + Vector3(q * h * 0.22, h * 0.86, 0))], [0.012, 0.023, 0.0], tip, 5)


# ---------------------------------------------------------------- over the gate

# Two great horns growing in from the towers' caps to cross over the gate; a thorned iron arch under them; the sign on
# its chains; the winged skull at the crossing (to the front; the back has a spiked boss).
static func _arch(k, P: Dictionary) -> void:
	var iron: SurfaceTool = k.st("iron")
	var I: Color = P["iron"]
	for s: float in [-1.0, 1.0]:
		var z := s * 0.1
		var made := _horn(k, P, Transform3D(), [Vector3(s * 1.66, 3.98, 0), Vector3(s * 1.72, 4.45, z * 0.5), Vector3(s * 1.45, 4.98, z), Vector3(s * 0.86, 5.27, z),
				Vector3(s * 0.2, 5.42, z), Vector3(-s * 0.38, 5.78, z), Vector3(-s * 0.55, 6.2, z)], 0.235, 11, 6, 0.17)
		var path: Array = made[0]
		var radii: Array = made[1]
		k.lathe(iron, [[0.0, 0.0, I], [0.29, 0.0, null, true], [0.29, 0.09], [0.25, 0.13, null, true], [0.0, 0.13]], 16, Vector3(s * 1.66, 4.03, 0))   # (an iron socket)
		for i in range(0, path.size() - 6, 6):
			var hp := PackedVector3Array()
			for q: int in [i, i + 3, i + 6]:
				for o: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
					hp.append((path[q] as Vector3) + o * maxf(radii[q], 0.01))
			_hull(k, hp)
	# the thorned arch
	var e := Vector2(1.42, 0.92)
	var arc := []
	for i in 21:
		var t := PI * i / 20.0
		arc.append(Vector3(cos(t) * e.x, 4.02 + sin(t) * e.y, 0))
	k.tube(iron, arc, 0.036, I, 6)
	for i in range(1, 20):
		var p: Vector3 = arc[i]
		var out := Vector3(p.x / e.x, (p.y - 4.02) / e.y, 0).normalized()
		_taper(k, iron, [p, p + out * (0.17 if i % 2 == 0 else 0.11)], [0.024, 0.0], I, 4)
		if i % 2 == 1 and absf(p.x) < 0.5:
			_taper(k, iron, [p, p - out * 0.13], [0.022, 0.0], I, 5)
	# the sign, one chain a link short
	var tilt := Basis(Vector3.BACK, 0.05)
	var bx := Transform3D(tilt, Vector3(0, 4.3, 0))
	for i in 3:
		var off: float = [0.015, -0.02, 0.01][i]
		_plank(k, P, bx * Vector3(-1.02 + off, -0.18 + i * 0.18, 0), bx * Vector3(1.02 + off, -0.18 + i * 0.18, 0), tilt.z, 0.171, 0.064, i * 2.3 + 0.4)
	for y: float in [-0.09, 0.09]:   # (a strip in each joint: nothing shows through)
		DD._box(DD._st(k.sts, "iron"), bx * Vector3(0, y, 0), Vector3(1.9, 0.03, 0.03), I, tilt)
	for u: float in [-0.9, 0.9]:
		_box(k, "iron", bx * Vector3(u, 0, 0), Vector3(0.09, 0.62, 0.084), 0.008, I, tilt, false)
		for y: float in [-0.18, 0.18]:
			for f: float in [-1.0, 1.0]:
				k.blob(iron, bx * Vector3(u, y, f * 0.042), Vector3(0.018, 0.018, 0.012), I.lightened(0.1), 3, 6)
		var ring := bx * Vector3(u * 0.8, 0.29, 0)
		var ay := 4.02 + e.y * sqrt(1.0 - pow(ring.x / e.x, 2.0))
		k.torus(iron, ring, Vector3.RIGHT, 0.036, 0.009, I, 10, 4)
		DD._chain(iron, ring + Vector3(0, 0.02, 0), Vector3(ring.x, ay - 0.02, 0), I, 0.075, 0.01)
	k.box_shape(bx.origin, Vector3(2.08, 0.56, 0.08), tilt)
	_letters(k, "sign", "ALL OTHER", bx * Transform3D(Basis(), Vector3(0, 0.178, 0.0325)), 0.12, P["sign"])
	_letters(k, "sign", "ARRIVALS", bx * Transform3D(Basis(), Vector3(0, -0.075, 0.0325)), 0.29, P["sign"])
	_letters(k, "sign", "NO EXIT", bx * Transform3D(Basis(Vector3.UP, PI), Vector3(0, -0.01, -0.0325)), 0.3, P["sign"])
	# the winged skull
	var c := Vector3(0, 5.42, 0)
	var sx := Transform3D(Basis(Vector3.RIGHT, 0.12), c + Vector3(0, 0, 0.24))
	DS.skull(k.sts, sx, 2.9, 0)
	k.blob(k.st("bone"), sx * (Vector3(0, -0.066, 0.045) * 2.9), Vector3(0.034, 0.03, 0.034) * 2.9, Color(0.05, 0.03, 0.03), 4, 7)   # (its mouth, dark: from below you saw past the teeth)
	for h: float in [-1.0, 1.0]:
		_horn(k, P, sx, [Vector3(h * 0.13, 0.17, 0.02), Vector3(h * 0.25, 0.27, 0.0), Vector3(h * 0.33, 0.43, 0.0), Vector3(h * 0.29, 0.6, 0.05)], 0.06, 8, 4)
	_boss(k, P, Transform3D(Basis(Vector3.UP, PI), c + Vector3(0, 0, -0.17)), 1.25)
	for s: float in [-1.0, 1.0]:
		_bat_wing(k, P, c + Vector3(s * 0.2, 0.02, 0), s, 0.92)
	k.box_shape(c + Vector3(0, 0.03, 0), Vector3(0.44, 0.56, 0.78))
	k.box_shape(c + Vector3(0, 0.25, 0), Vector3(2.0, 0.62, 0.1))


# A spread bat's wing in the plane z = root.z: an iron arm and four fingers, a leather web between them (a closed sheet,
# scalloped), claws at the wrist and the tips. sx = the side it's on.
static func _bat_wing(k, P: Dictionary, root: Vector3, sx: float, size: float) -> void:
	var iron: SurfaceTool = k.st("iron")
	var I: Color = P["iron"]
	var at := func(p: Vector2) -> Vector3: return root + Vector3(p.x * sx, p.y, 0) * size
	var wrist := Vector2(0.36, 0.46)
	var tips := [Vector2(1.08, 0.72), Vector2(1.12, 0.22), Vector2(0.84, -0.16), Vector2(0.45, -0.3)]
	var body := Vector2(0.02, -0.26)
	_taper(k, iron, [at.call(Vector2(0, 0)), at.call(Vector2(0.17, 0.14)), at.call(wrist)], [0.045 * size, 0.034 * size, 0.034 * size], I, 8)
	_taper(k, iron, [at.call(wrist), at.call(wrist + Vector2(-0.02, 0.1)), at.call(wrist + Vector2(0.05, 0.2))], [0.028 * size, 0.022 * size, 0.0], I, 7)
	var outline := [Vector2(0.0, 0.03), wrist]
	var last := wrist
	for i in 5:
		var tip: Vector2 = tips[i] if i < 4 else body
		if i > 0:
			for q: float in [0.25, 0.5, 0.75]:
				outline.append(last.lerp(tip, q).lerp(wrist, 0.3 * sin(q * PI)))
		if i < 4:
			var mid := wrist.lerp(tip, 0.5) + Vector2(0.0, 0.07 - 0.03 * i)
			_taper(k, iron, [at.call(wrist), at.call(mid), at.call(tip), at.call(tip + (tip - mid).normalized() * 0.08)], [0.024 * size, 0.017 * size, 0.013 * size, 0.0], I, 6)
			if i == 0:
				outline.append(mid)
		outline.append(tip)
		last = tip
	var pts := []
	for p: Vector2 in outline:
		pts.append(Vector2(p.x * sx, p.y) * size)
	_slab(k, "leather", pts, Transform3D(Basis(), root), 0.016, P["wing"])


# ---------------------------------------------------------------- the railings

# A railing from the tower out to an end post: a wall of rough blocks, spears of uneven height on two rails, somebody's
# skull on one of them; the end post in courses, a horned skull on top.
static func _wing(k, P: Dictionary, s: float) -> void:
	var x0 := PX + 0.46
	var x1 := 4.47
	var iron: SurfaceTool = k.st("iron")
	var I: Color = P["iron"]
	var hot := Color(I.r, I.g, I.b, P["hot"])
	var st: Color = P["stone"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 911 + int(s * 3.0)
	var x := x0 - 0.05
	for i in 4:
		var w := (x1 - x0 + 0.1) / 4.0
		_box(k, "stone", Vector3(s * (x + w * 0.5), 0.2 - i * 0.002, 0), Vector3(w - 0.012, 0.4 - rng.randf_range(0.0, 0.03), 0.46 - rng.randf_range(0.0, 0.03)), 0.03, st.lightened(rng.randf_range(0.0, 0.08)), Basis(), false)
		x += w
	k.box_shape(Vector3(s * (x0 + x1) * 0.5, 0.2, 0), Vector3(x1 - x0, 0.4, 0.45))
	for y: float in [0.58, 1.5]:
		k.cbox(iron, Vector3(s * (x0 + x1) * 0.5, y, 0), Vector3(x1 - x0 + 0.06, 0.055, 0.05), 0.008, I)
	var n := 10
	for i in range(1, n + 1):
		var px := s * lerpf(x0, x1, float(i) / (n + 1))
		var top: float = 1.72 + [0.0, 0.2, 0.06, 0.3, 0.12, 0.34, 0.02, 0.22, 0.1, 0.0][i - 1]
		_taper(k, iron, [Vector3(px, 0.36, 0), Vector3(px, top, 0)], [0.017, 0.017], I, 5)
		if i == 6 and s < 0.0:
			DS.skull(k.sts, Transform3D(Basis(Vector3.UP, s * 0.5) * Basis(Vector3.BACK, -0.16) * Basis(Vector3.RIGHT, 0.1), Vector3(px, top + 0.02, 0.0)), 1.15, 3)
			_taper(k, iron, [Vector3(px, top + 0.06, 0), Vector3(px, top + 0.17, 0)], [0.016, 0.0], hot, 6)
		else:
			_taper(k, iron, [Vector3(px, top - 0.01, 0), Vector3(px, top + 0.05, 0), Vector3(px, top + 0.2, 0)], [0.014, 0.034, 0.0], hot, 6)
	k.box_shape(Vector3(s * (x0 + x1) * 0.5, 1.15, 0), Vector3(x1 - x0, 1.6, 0.08))
	# the end post
	var ex := s * 4.72
	_box(k, "stone", Vector3(ex, 0.16, 0), Vector3(0.64, 0.32, 0.64), 0.03, P["dark"])
	_box(k, "lava", Vector3(ex, 0.95, 0), Vector3(0.36, 1.3, 0.36), 0.0, Color.WHITE, Basis(), false)
	var y := 0.346
	for i in 3:
		var h := 0.444
		_box(k, "stone", Vector3(ex, y + h * 0.5, 0), Vector3(0.52 - i * 0.02, h, 0.52 - i * 0.02), 0.03, st.lightened(rng.randf_range(0.0, 0.08)), Basis(Vector3.UP, rng.randf_range(-0.04, 0.04)), false)
		y += h + 0.026
	_box(k, "stone", Vector3(ex, 1.81, 0), Vector3(0.64, 0.13, 0.64), 0.025, P["dark"], Basis(), false)
	k.box_shape(Vector3(ex, 0.95, 0), Vector3(0.54, 1.85, 0.54))
	var sk := 2.0
	var rest: float = -DS.on_surface(Vector3.DOWN, 2).y * sk
	var sxf := Transform3D(Basis(Vector3.UP, s * 0.35), Vector3(ex, 1.875 + rest - 0.02, 0))
	DS.skull(k.sts, sxf, sk, 2)
	for h: float in [-1.0, 1.0]:
		_horn(k, P, sxf, [Vector3(h * 0.1, 0.1, 0.0), Vector3(h * 0.21, 0.15, 0.0), Vector3(h * 0.28, 0.27, 0.01), Vector3(h * 0.25, 0.41, 0.06)], 0.046, 8)
	k.box_shape(sxf.origin, Vector3(0.3, 0.38, 0.36), sxf.basis)


# ---------------------------------------------------------------- the queue

# An iron queue post: a clawed foot, a twisted square bar, a knob with little horns.
static func _queue_post(k, P: Dictionary, at: Vector3) -> void:
	var g: SurfaceTool = k.st("iron")
	var I: Color = P["iron"]
	k.lathe(g, [[0.0, 0.0, I], [0.13, 0.0, null, true], [0.12, 0.03], [0.05, 0.06], [0.03, 0.1], [0.0, 0.1]], 10, at)
	for i in 3:
		var a := TAU * (i + 0.5) / 3.0
		var d := Vector3(cos(a), 0, sin(a))
		_taper(k, g, [at + d * 0.07 + Vector3(0, 0.03, 0), at + d * 0.13 + Vector3(0, 0.035, 0), at + d * 0.2], [0.026, 0.024, 0.0], I, 4)
	_twist(k, [at + Vector3(0, 0.06, 0), at + Vector3(0, 0.9, 0)], 0.031, I, 7.0, 9)
	k.blob(g, at + Vector3(0, 0.955, 0), Vector3(0.056, 0.056, 0.056), I.lightened(0.05), 5, 9)
	for h: float in [-1.0, 1.0]:
		_horn(k, P, Transform3D(Basis(), at + Vector3(0, 0.955, 0)), [Vector3(h * 0.035, 0.025, 0), Vector3(h * 0.075, 0.05, 0), Vector3(h * 0.09, 0.1, 0), Vector3(h * 0.07, 0.145, 0.0)], 0.02, 5, 2)
	k.cyl_shape(at + Vector3(0, 0.5, 0), 0.05, 1.0)
	k.cyl_shape(at + Vector3(0, 0.03, 0), 0.15, 0.06)


# A square bar twisted along its length (forged iron).
static func _twist(k, ends: Array, r: float, col: Color, turn: float, n: int) -> void:
	var pts := []
	var radii := []
	for i in n + 1:
		pts.append((ends[0] as Vector3).lerp(ends[1], float(i) / n))
		radii.append(r)
	DD._sweep(DD._st(k.sts, "iron"), pts, radii, 4, col, {"twist": turn, "hard": true})


# A chain hanging in a soft curve from post to post; a thin box along it to bump into.
static func _queue_chain(k, P: Dictionary, a: Vector3, b: Vector3) -> void:
	var g: SurfaceTool = DD._st(k.sts, "iron")
	var pa := a + Vector3(0, 0.88, 0)
	var pb := b + Vector3(0, 0.88, 0)
	var dir := (pb - pa).normalized()
	pa += dir * 0.045
	pb -= dir * 0.045
	var n := 10
	var side := Vector3.UP.cross(dir).normalized()
	for i in n:
		var t := (i + 0.5) / n
		var c := pa.lerp(pb, t) + Vector3(0, -0.2 * 4.0 * t * (1.0 - t), 0)
		var u := (dir * pa.distance_to(pb) + Vector3(0, -0.8 * (1.0 - 2.0 * t), 0)).normalized()
		DD._ring(g, c, u, side if i % 2 == 0 else u.cross(side), 0.026, 0.0085, (P["iron"] as Color).lightened(0.05), 6, 3, 0.052)
	k.box_shape((pa + pb) * 0.5 + Vector3(0, -0.1, 0), Vector3(0.05, 0.26, pa.distance_to(pb)), Basis(side, Vector3.UP, dir))


# The take-a-number machine on its post: a red drum with horns, the next ticket hanging out of its mouth (666,613), an
# arrow sign over it. Fixed scenery: nothing to press.
static func _ticket_machine(k, P: Dictionary, at: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	var modern: bool = P["look"] == 1
	var g: SurfaceTool = k.st("steel" if modern else "iron")
	var I: Color = STEEL if modern else P["iron"]
	k.lathe(g, [[0.0, 0.0, I], [0.19, 0.0, null, true], [0.19, 0.025, null, true], [0.09, 0.05], [0.04, 0.08], [0.0, 0.09]], 24, at)
	k.bar(g, at + Vector3(0, 0.06, 0), at + Vector3(0, 1.62, 0), 0.026, I, 12)
	# the drum, from the side: a snail with its mouth at the front, low down
	var red := Color(0.72, 0.07, 0.06)
	var prof := []
	for i in 19:
		var a := lerpf(-0.95, PI * 1.36, i / 18.0)
		prof.append(Vector2(cos(a), sin(a)) * 0.115)
	prof.append(Vector2(0.06, -0.15))
	prof.append(Vector2(0.17, -0.165))
	prof.append(Vector2(0.17, -0.125))
	var side := Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0))   # (its x runs forward, its +z to the left)
	var dc := Vector3(0, 1.2, 0.12)
	_slab(k, "paint", prof, xf * Transform3D(side, dc), 0.15, red)
	for q: float in [-1.0, 1.0]:   # its side plates, and its horns
		k.lathe(k.st("steel"), [[0.082, -0.01, STEEL.lightened(0.2)], [0.08, 0.008, null, true], [0.0, 0.014]], 18, xf * (dc + Vector3(q * 0.075, 0, 0)), Callable(),
				xf.basis * Basis(Vector3.BACK, -q * PI * 0.5))
		_horn(k, P, xf * Transform3D(Basis(), dc), [Vector3(q * 0.045, 0.1, 0.03), Vector3(q * 0.085, 0.15, 0.035), Vector3(q * 0.1, 0.21, 0.04), Vector3(q * 0.075, 0.26, 0.05)], 0.022, 6, 2)
	k.bar(g, xf * Vector3(0, 1.2, 0), xf * Vector3(0, 1.2, 0.06), 0.03, I, 10)
	# the ticket: a strip curling down out of the mouth
	var strip := [Vector3(0, 1.052, 0.27), Vector3(0, 1.05, 0.31), Vector3(0, 1.03, 0.335), Vector3(0, 0.985, 0.35), Vector3(0, 0.93, 0.352)]
	var ups := []
	for i in strip.size():
		strip[i] = xf * (strip[i] as Vector3)
		ups.append(xf.basis * Vector3(0, 1, 0).lerp(Vector3(0, 0.05, 1), clampf(i / 3.0, 0.0, 1.0)).normalized())
	k.sweep(k.st("paint"), [Vector2(-0.036, -0.001), Vector2(0.036, -0.001), Vector2(0.036, 0.001), Vector2(-0.036, 0.001)], strip, ups, PAPER)
	_letters(k, "paint", "office:666,613", xf * Transform3D(Basis(Vector3.RIGHT, -0.03), Vector3(0, 0.96, 0.3525)), 0.0145, Color(0.1, 0.08, 0.08))
	# the sign over it: a board ending in an arrow that points at the drum
	var bd := Vector3(0, 1.62, 0.034)
	var arrow := [Vector2(-0.23, 0.17), Vector2(-0.23, -0.1), Vector2(-0.07, -0.1), Vector2(0.0, -0.17), Vector2(0.07, -0.1), Vector2(0.23, -0.1), Vector2(0.23, 0.17)]
	_slab(k, "paint", arrow, xf * Transform3D(Basis(), bd), 0.024, Color(0.1, 0.09, 0.1))
	_slab(k, "paint", arrow.map(func(p: Vector2) -> Vector2: return Vector2(p.x * 1.07, p.y * 1.1 + 0.001)), xf * Transform3D(Basis(), bd), 0.014, red)
	_letters(k, "paint", "office:TAKE A", xf * Transform3D(Basis(), bd + Vector3(0, 0.1, 0.012)), 0.066, PAPER, true)
	_letters(k, "paint", "office:NUMBER", xf * Transform3D(Basis(), bd + Vector3(0, -0.01, 0.012)), 0.066, PAPER, true)
	k.cyl_shape(at + Vector3(0, 0.85, 0), 0.06, 1.7)
	k.cyl_shape(at + Vector3(0, 0.03, 0), 0.19, 0.06)
	k.box_shape(xf * Vector3(0, 1.2, 0.12), Vector3(0.18, 0.28, 0.3), xf.basis)
	k.box_shape(xf * (bd + Vector3(0, 0.0, 0)), Vector3(0.48, 0.36, 0.04), xf.basis)


# The bench across from the desk, and the one who took a number: one hand on its knee, the ticket still in the other.
static func _waiting(k, P: Dictionary, xf: Transform3D) -> void:
	var modern: bool = P["look"] == 1
	var iron: SurfaceTool = k.st("steel" if modern else "iron")
	var I: Color = STEEL if modern else P["iron"]
	for i in 3:
		_plank(k, P, xf * Vector3(-0.72, 0.435, -0.16 + i * 0.15), xf * Vector3(0.72, 0.435, -0.16 + i * 0.15), xf.basis.y, 0.136, 0.04, 3.1 + i * 1.7)
	for i in 2:
		var bk := xf.basis * Basis(Vector3.RIGHT, -0.18)
		var c := xf * Vector3(0, 0.62 + i * 0.19, -0.255 - i * 0.035)
		_plank(k, P, c - bk.x * 0.72, c + bk.x * 0.72, bk.z, 0.15, 0.036, 9.3 + i * 2.2)
	for sx: float in [-0.6, 0.6]:
		k.tube(iron, [xf * Vector3(sx, 0.0, 0.17), xf * Vector3(sx, 0.2, 0.13), xf * Vector3(sx, 0.4, 0.17)], 0.02, I, 6)
		k.tube(iron, [xf * Vector3(sx, 0.0, -0.33), xf * Vector3(sx, 0.2, -0.25), xf * Vector3(sx, 0.4, -0.26), xf * Vector3(sx, 0.93, -0.355)], 0.02, I, 6)
		k.bar(iron, xf * Vector3(sx, 0.398, 0.19), xf * Vector3(sx, 0.398, -0.27), 0.02, I, 8)
	k.box_shape(xf * Vector3(0, 0.225, -0.02), Vector3(1.44, 0.45, 0.46), xf.basis)
	k.box_shape(xf * Vector3(0, 0.7, -0.28), Vector3(1.44, 0.46, 0.1), xf.basis)
	Cobweb.web(k, xf * Vector3(-0.585, 0.415, 0.16), xf.basis.x, xf.basis * Vector3(0, -0.2, -0.03), 0.34, 0.2)
	# the skeleton (den_skeleton.gd's bones), sitting at the +x end
	var b := xf * Transform3D(Basis(), Vector3(0.26, 0.457, -0.06))
	SK.K = DD
	var st: SurfaceTool = DD._st(k.sts, "bone")
	var pf := b * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.1, -0.02))
	SK._pelvis(st, pf)
	var rb := b.basis * Basis(Vector3.RIGHT, 0.36)
	var lt := b * Vector3(0, 0.36, -0.03)
	var rf := Transform3D(rb, lt - rb * Vector3(0, 0, SK._zs(0.0)))
	SK._thorax(st, rf)
	var top: Vector3 = rf * Vector3(0, SK.TH + 0.004, SK._zs(SK.TH))
	var nod := b.basis * Basis(Vector3.UP, 0.25) * Basis(Vector3.BACK, -0.2) * Basis(Vector3.RIGHT, 0.2)
	var neck := top + b.basis * Vector3(0.0, 0.1, 0.045)
	# (its spine: one knobbly rod, thick and thin by turns, from the pelvis up through the ribs to the skull)
	var line := []
	for i in 4:
		line.append((pf * Vector3(0, 0.1, -0.048)).lerp(lt, i / 4.0))
	for i in 7:
		line.append(rf * Vector3(0, SK.TH * i / 6.0, SK._zs(SK.TH * i / 6.0)))
	line.append(top.lerp(neck, 0.5))
	line.append(neck + nod.y * 0.01)
	var spine := []
	var thick := []
	for i in line.size() - 1:
		for q in 2:
			spine.append((line[i] as Vector3).lerp(line[i + 1], q * 0.5))
			thick.append(lerpf(0.024, 0.014, float(i) / line.size()) * (1.0 if q == 0 else 0.62))
	spine.append(line[-1])
	thick.append(0.013)
	_taper(k, st, spine, thick, DD.OLD_BONE.lightened(0.15), 6)
	var seat: Vector3 = DS.on_surface(Vector3(0, -1, -0.3), 0)
	var sk := Transform3D(nod, neck - nod * seat * 0.94)
	DS.skull(k.sts, sk, 1.0, 0)
	for sx: float in [1.0, -1.0]:
		SK._leg(st, pf * Vector3(sx * 0.1, 0, 0.004), b * Vector3(sx * 0.13, 0.05, 0.4), b * Vector3(sx * 0.12, -0.35, 0.4 + 0.03 * sx), sx, 0.1)
		var ank := b * Vector3(sx * 0.12, -0.35, 0.4 + 0.03 * sx)   # (its instep: drawn hanging in the Den, the foot shows a gap there when it is flat)
		DD._blob(st, ank + b.basis * Vector3(0, -0.03, 0.055), Vector3(0.027, 0.021, 0.072), DD.OLD_BONE.lightened(0.15), {"lat": 4, "lon": 6}, b.basis * Basis(Vector3.RIGHT, 0.2))
	# the right hand lying on its thigh
	var el := b * Vector3(-0.22, 0.33, -0.02)
	var wr := b * Vector3(-0.14, 0.16, 0.2)
	SK._arm(st, rf * Vector3(-0.168, 0.235, -0.04), el, wr, b.basis.x)
	var hy := -((wr - el) * Vector3(1, 0.25, 1)).normalized()
	var hz := (b.basis.y - hy * b.basis.y.dot(hy)).normalized()
	SK._hand(st, Transform3D(Basis(hy.cross(hz), hy, hz), wr), 0.45, 1.0)
	# the left forearm out over the other, a ticket held up between finger and thumb
	var el2 := b * Vector3(0.24, 0.33, 0.02)
	var wr2 := b * Vector3(0.17, 0.27, 0.27)
	SK._arm(st, rf * Vector3(0.168, 0.235, -0.04), el2, wr2, Vector3.UP)
	var d2 := (wr2 - el2).normalized()
	hy = -d2
	var hz2 := (b.basis.x - hy * b.basis.x.dot(hy)).normalized()
	var hx := hy.cross(hz2)
	SK._hand(st, Transform3D(Basis(hx, hy, hz2), wr2), 0.7, 1.0 if hx.y > 0.0 else -1.0)
	SK.K = null
	var tc := wr2 + d2 * 0.12 + Vector3(0, 0.05, 0)
	var tb := b.basis * Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, -0.35)
	k.cbox(k.st("paint"), tc, Vector3(0.05, 0.085, 0.0016), 0.0004, PAPER, tb)
	k.cbox(k.st("paint"), tc + tb.y * 0.02 + tb.z * 0.0011, Vector3(0.034, 0.012, 0.0008), 0.0002, Color(0.1, 0.08, 0.08), tb)
	k.box_shape(b * Vector3(0, 0.4, 0.0), Vector3(0.4, 0.7, 0.3), b.basis)
	k.box_shape(b * Vector3(0, -0.1, 0.37), Vector3(0.36, 0.7, 0.16), b.basis)


# ---------------------------------------------------------------- Karen's desk

# The reception desk under its canopy (local +z its front). The back is open: a player fits behind the counter.
static func _reception(k, P: Dictionary) -> void:
	var xf := Transform3D(Basis(Vector3.UP, DESK_YAW), DESK)
	var look: int = P["look"]
	var modern := look == 1
	var iron: SurfaceTool = k.st("steel" if modern else "iron")
	var I: Color = STEEL if modern else P["iron"]
	var body := "slab" if modern else "stone"
	var W := 0.95   # half the desk's length
	# the floor behind and under it
	_box(k, body, xf * Vector3(0, 0.035, 0.03), Vector3(2.16, 0.07, 1.7), 0.02, P["dark"], xf.basis)
	# the front: a plinth, upright boards (the office: polished stone), straps
	_box(k, body, xf * Vector3(0, 0.12, 0.56), Vector3(W * 2.0 + 0.04, 0.12, 0.5), 0.015, P["stone"], xf.basis, false)
	if modern:
		_box(k, "slab", xf * Vector3(0, 0.6, 0.56), Vector3(W * 2.0, 0.88, 0.44), 0.01, SLATE.lightened(0.05), xf.basis, false)
		for y: float in [0.3, 0.95]:
			_box(k, "sign", xf * Vector3(0, y, 0.781), Vector3(W * 2.0 - 0.1, 0.03, 0.014), 0.004, RED, xf.basis, false)
	else:
		var n := 9
		var bw := W * 2.0 / n
		_box(k, "iron", xf * Vector3(0, 0.6, 0.56), Vector3(W * 2.0 - 0.06, 0.88, 0.36), 0.01, I.darkened(0.3), xf.basis, false)
		for f: float in [-1.0, 1.0]:
			for i in n:
				var u := -W + bw * (i + 0.5)
				_plank(k, P, xf * Vector3(u, 0.17, 0.56 + f * 0.2), xf * Vector3(u, 1.04, 0.56 + f * 0.2), xf.basis.z, bw - 0.01, 0.06, i * 1.9 + f * 5.0 + 7.0)
		for y: float in [0.3, 0.92]:
			k.cbox(iron, xf * Vector3(0, y, 0.795), Vector3(W * 2.0 + 0.03, 0.06, 0.016), 0.004, I, xf.basis)
			for i in n:
				if y < 0.5:
					break
				k.blob(iron, xf * Vector3(-W + bw * (i + 0.5), y, 0.803), Vector3(0.016, 0.016, 0.012), I.lightened(0.1), 3, 5)
		# her emblem: a small horned skull on a plate between the straps
		var em := xf * Transform3D(Basis(), Vector3(0, 0.61, 0.795))
		var es := em * Transform3D(Basis(), Vector3(0, 0.0, 0.03))
		DS.skull(k.sts, es, 1.25, 2)
		for h: float in [-1.0, 1.0]:
			_horn(k, P, es, [Vector3(h * 0.05, 0.055, 0.01), Vector3(h * 0.1, 0.08, 0.01), Vector3(h * 0.125, 0.135, 0.015), Vector3(h * 0.105, 0.19, 0.03)], 0.021, 7, 3)
	for sx: float in [-1.0, 1.0]:   # the ends, running back
		_box(k, body, xf * Vector3(sx * (W - 0.09), 0.545, -0.06), Vector3(0.16, 0.96, 0.78), 0.02, P["stone"], xf.basis)
	k.box_shape(xf * Vector3(0, 0.55, 0.56), Vector3(W * 2.0, 1.0, 0.48), xf.basis)
	# the counter: one thick polished slab, and one along each end
	_box(k, "slab", xf * Vector3(0, 1.07, 0.585), Vector3(W * 2.0 + 0.16, 0.08, 0.6), 0.018, P["top"], xf.basis)
	for sx: float in [-1.0, 1.0]:
		_box(k, "slab", xf * Vector3(sx * (W - 0.09), 1.068, -0.09), Vector3(0.24, 0.07, 0.74), 0.018, P["top"], xf.basis)
	# her name plate
	var np := xf * Transform3D(Basis(Vector3.RIGHT, -0.32), Vector3(0.5, 1.152, 0.72))
	_box(k, "brass", np.origin, Vector3(0.34, 0.085, 0.02), 0.004, Color(0.72, 0.5, 0.26), np.basis, false)
	_box(k, "paint", np * Vector3(0, 0, 0.004), Vector3(0.31, 0.062, 0.018), 0.002, Color(0.08, 0.05, 0.05), np.basis, false)
	_letters(k, "brass", "office:KAREN", np * Transform3D(Basis(), Vector3(0, 0, 0.0125)), 0.042, Color(0.95, 0.78, 0.45))
	_box(k, "brass", xf * Vector3(0.5, 1.125, 0.695), Vector3(0.3, 0.05, 0.05), 0.004, Color(0.6, 0.42, 0.22), xf.basis, false)
	# the posts
	var posts := [Vector3(-W + 0.05, 0, 0.72), Vector3(W - 0.05, 0, 0.72), Vector3(-W + 0.05, 0, -0.62), Vector3(W - 0.05, 0, -0.62)]
	for p: Vector3 in posts:
		var y0 := 1.1 if p.z > 0.0 else 0.06
		if modern:
			k.bar(iron, xf * (p + Vector3(0, y0, 0)), xf * (p + Vector3(0, 2.56, 0)), 0.03, I, 12)
		else:
			_twist(k, [xf * (p + Vector3(0, y0, 0)), xf * (p + Vector3(0, 2.62, 0))], 0.042, I, 6.0 * (2.62 - y0), 14)
			k.lathe(iron, [[0.0, 0.0, I], [0.07, 0.0, null, true], [0.065, 0.04], [0.04, 0.07, null, true], [0.0, 0.07]], 9, xf * (p + Vector3(0, y0, 0)))
		k.cyl_shape(xf * (p + Vector3(0, (y0 + 2.56) * 0.5, 0)), 0.04, 2.56 - y0)
	# the name board across the front posts
	var bd := xf * Transform3D(Basis(), Vector3(0, 2.36, 0.79))
	if modern:
		_box(k, "slab", bd.origin, Vector3(W * 2.0 + 0.1, 0.32, 0.08), 0.008, P["dark"], xf.basis)
		_letters(k, "sign", "office:RECEPTION", bd * Transform3D(Basis(), Vector3(0, 0, 0.04)), 0.15, P["sign"])
	else:
		for i in 2:
			_plank(k, P, bd * Vector3(-W - 0.08, -0.08 + i * 0.16, 0), bd * Vector3(W + 0.08, -0.08 + i * 0.16, 0), xf.basis.z, 0.152, 0.06, 21.0 + i * 3.0)
		DD._box(DD._st(k.sts, "iron"), bd.origin, Vector3(1.9, 0.03, 0.03), I, xf.basis)
		for u: float in [-0.93, 0.93]:
			k.cbox(iron, bd * Vector3(u, 0, 0), Vector3(0.06, 0.35, 0.076), 0.006, I, xf.basis)
		k.box_shape(bd.origin, Vector3(W * 2.0 + 0.16, 0.32, 0.08), xf.basis)
		_letters(k, "sign", "RECEPTION", bd * Transform3D(Basis(), Vector3(0, 0, 0.0305)), 0.215, P["sign"])
	# NOW SERVING: a lit counter hung under the board, off to one side of where she stands
	var ns := xf * Transform3D(Basis(), Vector3(-0.55, 1.97, 0.79))
	for u: float in [-0.2, 0.2]:
		k.bar(iron, ns * Vector3(u, 0.13, 0), ns * Vector3(u, 0.25, 0), 0.009, I, 7)
	_box(k, "paint", ns.origin, Vector3(0.56, 0.28, 0.09), 0.012, Color(0.09, 0.08, 0.085), xf.basis)
	_letters(k, "paint", "office:NOW SERVING", ns * Transform3D(Basis(), Vector3(0, 0.088, 0.045)), 0.044, PAPER)
	for i in 4:
		_digit(k, ns * Transform3D(Basis(), Vector3(-0.153 + i * 0.102, -0.045, 0.047)), [0, 0, 0, 3][i], 0.135, RED if look != 3 else P["sign"])
	if not modern:
		_canopy(k, P, xf, posts)
		return
	for sx: float in [-1.0, 1.0]:   # the screen, with a gap to talk through
		k.cbox(k.st("redglass"), xf * Vector3(sx * 0.62, 1.64, 0.7), Vector3(0.48, 1.0, 0.012), 0.002, Color.WHITE, xf.basis)
		k.bar(iron, xf * Vector3(sx * 0.365, 1.1, 0.7), xf * Vector3(sx * 0.365, 2.24, 0.7), 0.014, I, 8)
		k.box_shape(xf * Vector3(sx * 0.62, 1.64, 0.7), Vector3(0.52, 1.02, 0.04), xf.basis)
	_box(k, "slab", xf * Vector3(0, 2.6, 0.05), Vector3(2.3, 0.12, 1.66), 0.02, P["dark"], xf.basis)
	_box(k, "sign", xf * Vector3(0, 2.6, 0.05), Vector3(2.33, 0.03, 1.69), 0.004, RED, xf.basis, false)
	_horned_ring(k, xf * Transform3D(Basis(), Vector3(0, 3.02, 0.4)), 0.2)


# One seven-segment digit, h tall, standing on a board (xf: its middle on the face, +z out).
static func _digit(k, xf: Transform3D, n: int, h: float, col: Color) -> void:
	var on: String = ["abcdef", "bc", "abged", "abgcd", "fgbc", "afgcd", "afgedc", "abc", "abcdefg", "abcdfg"][n]
	var w := h * 0.52
	var t := h * 0.13
	var places := {"a": [0.0, h * 0.5 - t * 0.5, true], "g": [0.0, 0.0, true], "d": [0.0, -h * 0.5 + t * 0.5, true],
			"f": [-w * 0.5 + t * 0.5, h * 0.25, false], "b": [w * 0.5 - t * 0.5, h * 0.25, false], "e": [-w * 0.5 + t * 0.5, -h * 0.25, false], "c": [w * 0.5 - t * 0.5, -h * 0.25, false]}
	for s: String in on:
		var p: Array = places[s]
		var ln := (w if p[2] else h * 0.5) * 0.5 - t * 0.45
		var q := t * 0.42
		_slab(k, "sign", [Vector2(-ln, 0), Vector2(-ln + q, -q), Vector2(ln - q, -q), Vector2(ln, 0), Vector2(ln - q, q), Vector2(-ln + q, q)],
				xf * Transform3D(Basis() if p[2] else Basis(Vector3.BACK, PI * 0.5), Vector3(p[0], p[1], 0)), 0.008, col)


# The canopy: a bat's wing stretched over eight iron ribs, scalloped between them, a claw at every tip.
static func _canopy(k, P: Dictionary, xf: Transform3D, posts: Array) -> void:
	var iron: SurfaceTool = k.st("iron")
	var I: Color = P["iron"]
	var apex := Vector3(0, 3.25, 0.05)
	var rim := []   # the middle of a side, a corner, by turns
	for i in 8:
		var a := TAU * i / 8.0
		var sx := signf(roundf(cos(a) * 10.0))
		var sz := signf(roundf(sin(a) * 10.0))
		var far := 1.0 if i % 2 == 1 else 1.03
		rim.append(Vector3(sx * 1.2 * far, 2.58 if i % 2 == 1 else 2.69, 0.05 + sz * 1.0 * far))
	var rib := func(i: int, t: float) -> Vector3:
		var r: Vector3 = rim[i % 8]
		var p := apex.lerp(r, t)
		p.y = lerpf(apex.y, r.y, 1.0 - pow(1.0 - t, 1.7)) + 0.06 * sin(t * PI)   # (steep at the top, flaring out)
		return p
	var at := func(i: int, t: float, v: float, under: bool) -> Vector3:
		var sag := sin(v * PI)
		var tt := t * (1.0 - 0.14 * sag * t)   # (the scallop)
		var p: Vector3 = (rib.call(i, tt) as Vector3).lerp(rib.call(i + 1, tt), v)
		p.y -= 0.05 * sag * t + (0.016 if under else 0.0)
		return p
	var rows := 3
	var cols := 3
	var leather: SurfaceTool = k.st("leather")
	for under: bool in [false, true]:
		k.grp(leather)
		for i in 8:
			for r in rows:
				var t0 := lerpf(0.04, 1.0, float(r) / rows)
				var t1 := lerpf(0.04, 1.0, float(r + 1) / rows)
				for c in cols:
					var v0 := float(c) / cols
					var v1 := float(c + 1) / cols
					k.quad(leather, xf * at.call(i, t0, v0, under), xf * at.call(i, t1, v0, under), xf * at.call(i, t1, v1, under), xf * at.call(i, t0, v1, under),
							P["wing"], xf.basis * (Vector3.DOWN if under else Vector3.UP))
	k.grp(leather)
	for i in 8:
		for c in cols:
			for e: float in [0.04, 1.0]:   # (its edges: the scalloped rim, and the little hole under the finial)
				var a: Vector3 = at.call(i, e, float(c) / cols, false)
				var b: Vector3 = at.call(i, e, float(c + 1) / cols, false)
				var out := Vector3(a.x + b.x, 0, a.z + b.z - 0.1) * (1.0 if e == 1.0 else -1.0)
				k.quad(leather, xf * a, xf * b, xf * at.call(i, e, float(c + 1) / cols, true), xf * at.call(i, e, float(c) / cols, true), P["wing"], xf.basis * out)
	for i in 8:
		var pts := []
		var radii := []
		for q in 5:
			pts.append(xf * ((rib.call(i, lerpf(0.02, 1.0, q / 4.0)) as Vector3) + Vector3(0, 0.004, 0)))
			radii.append(lerpf(0.03, 0.022, q / 4.0))
		var out: Vector3 = (rim[i] as Vector3) - apex
		out.y = 0.0
		out = out.normalized()
		pts.append(xf * ((rim[i] as Vector3) + out * 0.09 + Vector3(0, 0.03, 0)))
		radii.append(0.02)
		pts.append(xf * ((rim[i] as Vector3) + out * 0.13 + Vector3(0, 0.15, 0)))
		radii.append(0.0)
		_taper(k, iron, pts, radii, I, 5)
	# the frame it stands on, and a skull finial
	for e: Array in [[0, 1], [2, 3], [0, 2], [1, 3]]:
		k.bar(iron, xf * ((posts[e[0]] as Vector3) + Vector3(0, 2.6, 0)), xf * ((posts[e[1]] as Vector3) + Vector3(0, 2.6, 0)), 0.026, I, 8)
	k.lathe(iron, [[0.0, 0.0, I], [0.1, 0.0, null, true], [0.085, 0.05], [0.045, 0.09], [0.0, 0.1]], 16, xf * (apex + Vector3(0, -0.03, 0)))
	var rest: float = -DS.on_surface(Vector3.DOWN, 2).y * 1.2
	var fx := xf * Transform3D(Basis(), apex + Vector3(0, 0.055 + rest, 0))
	DS.skull(k.sts, fx, 1.2, 2)
	for h: float in [-1.0, 1.0]:
		_horn(k, P, fx, [Vector3(h * 0.06, 0.065, 0.0), Vector3(h * 0.13, 0.09, 0.0), Vector3(h * 0.17, 0.16, 0.0), Vector3(h * 0.15, 0.25, 0.03)], 0.027, 7, 3)
	var hp := PackedVector3Array([xf * apex])
	for r: Vector3 in rim:
		hp.append(xf * r)
		hp.append(xf * (r + Vector3(0, -0.05, 0)))
	_hull(k, hp)


# ---------------------------------------------------------------- the office (look 1)

static func _tower_modern(k, P: Dictionary, s: float) -> void:
	var x := s * PX
	_box(k, "steel", Vector3(x, 0.07, 0), Vector3(1.0, 0.14, 1.0), 0.01, STEEL)
	_box(k, "slab", Vector3(x, 1.99, 0), Vector3(0.86, 3.7, 0.86), 0.02, P["stone"])
	_box(k, "steel", Vector3(x, 3.9, 0), Vector3(1.04, 0.12, 1.04), 0.01, STEEL)
	for f: float in [-1.0, 1.0]:
		_box(k, "sign", Vector3(x, 1.95, f * 0.445), Vector3(0.07, 3.0, 0.03), 0.008, RED, Basis(), false)
		_box(k, "steel", Vector3(x, 1.95, f * 0.434), Vector3(0.13, 3.08, 0.03), 0.008, STEEL, Basis(), false)
	_brazier(k, P, Vector3(x + s * 0.13, 3.955, 0), 0.9)


# A ring of light in a steel ring with two horns: the office's logo. xf: its middle, +z its face.
static func _horned_ring(k, xf: Transform3D, r: float) -> void:
	k.torus(k.st("sign"), xf.origin, xf.basis.z, r, r * 0.1, RED, 36, 8)
	k.torus(k.st("steel"), xf.origin, xf.basis.z, r * 1.2, r * 0.07, STEEL, 36, 6)
	for h: float in [-1.0, 1.0]:
		var pts := []
		for p: Vector3 in [Vector3(h * 0.72, 0.95, 0), Vector3(h * 1.02, 1.25, 0), Vector3(h * 1.18, 1.68, 0), Vector3(h * 1.0, 2.15, 0)]:
			pts.append(xf * (p * r))
		_taper(k, k.st("sign"), pts, [r * 0.17, r * 0.16, r * 0.1, 0.0], RED, 9)
	k.bar(k.st("steel"), xf * Vector3(0, -r * 1.2, 0), xf * Vector3(0, -r * 1.95, 0), 0.024, STEEL, 10)


static func _lintel(k) -> void:
	_box(k, "steel", Vector3(0, 4.14, 0), Vector3(3.2, 0.36, 0.5), 0.015, STEEL)
	_box(k, "paint", Vector3(0, 4.6, 0), Vector3(3.0, 0.56, 0.1), 0.012, Color(0.05, 0.045, 0.055))
	_box(k, "steel", Vector3(0, 4.6, 0), Vector3(3.08, 0.64, 0.07), 0.008, STEEL, Basis(), false)
	_letters(k, "sign", "office:ALL OTHER ARRIVALS", Transform3D(Basis(), Vector3(0, 4.6, 0.05)), 0.19, RED)
	_letters(k, "sign", "office:NO EXIT", Transform3D(Basis(Vector3.UP, PI), Vector3(0, 4.6, -0.05)), 0.27, RED)
	_horned_ring(k, Transform3D(Basis(), Vector3(0, 5.4, 0)), 0.3)
	k.box_shape(Vector3(0, 5.45, 0), Vector3(0.75, 1.0, 0.1))


static func _leaf_glass(k, s: float) -> void:
	var xf: Transform3D = PC._leaf_xf(s)
	var st: SurfaceTool = k.st("steel")
	var y0 := 0.12
	var top := 3.0
	var W := LEAF_W
	var L := func(u: float, y: float) -> Vector3: return xf * Vector3(u, y, 0)
	k.cbox(st, L.call(0.03, (y0 + top) * 0.5), Vector3(0.06, top - y0, 0.06), 0.008, STEEL, xf.basis)
	k.cbox(st, L.call(W - 0.03, (y0 + top) * 0.5), Vector3(0.06, top - y0, 0.06), 0.008, STEEL, xf.basis)
	for y: float in [y0 + 0.04, top - 0.04]:
		k.cbox(st, L.call(W * 0.5, y), Vector3(W - 0.07, 0.08, 0.05), 0.008, STEEL, xf.basis)
	k.cbox(k.st("redglass"), L.call(W * 0.5, (y0 + top) * 0.5), Vector3(W - 0.1, top - y0 - 0.12, 0.016), 0.003, Color.WHITE, xf.basis)
	k.torus(st, L.call(W * 0.5, 1.6), xf.basis.z, 0.3, 0.02, STEEL.lightened(0.2), 36, 6)
	for h: float in [-1.0, 1.0]:
		_taper(k, st, [L.call(W * 0.5 + h * 0.2, 1.84), L.call(W * 0.5 + h * 0.3, 1.94), L.call(W * 0.5 + h * 0.36, 2.08), L.call(W * 0.5 + h * 0.31, 2.24)], [0.034, 0.032, 0.021, 0.0], STEEL.lightened(0.2), 8)
	for y: float in [0.45, 2.65]:
		k.cbox(st, L.call(0.065, y), Vector3(0.14, 0.12, 0.07), 0.008, STEEL, xf.basis)
	k.box_shape(L.call(W * 0.5, (y0 + top) * 0.5), Vector3(W, top - y0, 0.07), xf.basis)


static func _wing_glass(k, P: Dictionary, s: float) -> void:
	var x0 := PX + 0.43
	var x1 := 4.5
	var st: SurfaceTool = k.st("steel")
	_box(k, "slab", Vector3(s * (x0 + x1) * 0.5, 0.15, 0), Vector3(x1 - x0 + 0.06, 0.3, 0.42), 0.015, P["stone"])
	_box(k, "slab", Vector3(s * 4.72, 0.95, 0), Vector3(0.46, 1.9, 0.46), 0.015, P["stone"])
	_box(k, "steel", Vector3(s * 4.72, 1.94, 0), Vector3(0.52, 0.08, 0.52), 0.008, STEEL)
	_box(k, "sign", Vector3(s * 4.72, 1.0, 0.232), Vector3(0.05, 1.5, 0.014), 0.004, RED, Basis(), false)
	_horned_ring(k, Transform3D(Basis(), Vector3(s * 4.72, 2.23, 0)), 0.13)
	for i in 3:
		var x := s * lerpf(x0 + 0.04, x1 - 0.04, i / 2.0)
		k.cbox(st, Vector3(x, 0.78, 0), Vector3(0.05, 0.96, 0.05), 0.006, STEEL)
	for i in 2:
		var xa := lerpf(x0 + 0.04, x1 - 0.04, i / 2.0) + 0.04
		var xb := lerpf(x0 + 0.04, x1 - 0.04, (i + 1) / 2.0) - 0.04
		k.cbox(k.st("redglass"), Vector3(s * (xa + xb) * 0.5, 0.78, 0), Vector3(xb - xa + 0.03, 0.86, 0.014), 0.003, Color.WHITE)
	k.bar(st, Vector3(s * x0, 1.29, 0), Vector3(s * (x1 - 0.02), 1.29, 0), 0.03, STEEL, 12)
	k.box_shape(Vector3(s * (x0 + x1) * 0.5, 0.8, 0), Vector3(x1 - x0, 1.0, 0.08))


# The scanner: a walk-through arch like heaven's, with horns.
static func _scanner(k, P: Dictionary) -> void:
	var at := Vector3(0, PAVE_Y, SCAN_Z)
	for sx: float in [-1.0, 1.0]:
		_box(k, "slab", at + Vector3(sx * 0.62, 1.12, 0), Vector3(0.24, 2.2, 0.5), 0.02, P["stone"])
		_box(k, "sign", at + Vector3(sx * 0.497, 1.1, 0), Vector3(0.03, 1.7, 0.08), 0.006, RED, Basis(), false)
		_box(k, "steel", at + Vector3(sx * 0.62, 0.03, 0), Vector3(0.3, 0.06, 0.56), 0.006, STEEL, Basis(), false)
		_horn(k, P, Transform3D(Basis(), at), [Vector3(sx * 0.42, 2.42, 0), Vector3(sx * 0.66, 2.55, 0), Vector3(sx * 0.8, 2.78, 0), Vector3(sx * 0.7, 3.05, 0)], 0.075, 10)
	_box(k, "slab", at + Vector3(0, 2.33, 0), Vector3(1.48, 0.26, 0.52), 0.02, P["stone"])
	_box(k, "steel", at + Vector3(0, 2.33, 0), Vector3(1.52, 0.1, 0.54), 0.006, STEEL, Basis(), false)


static func _belt_post(k, at: Vector3) -> void:
	var st: SurfaceTool = k.st("steel")
	k.lathe(st, [[0.0, 0.0, STEEL], [0.16, 0.0, null, true], [0.16, 0.025, null, true], [0.05, 0.05], [0.0, 0.055]], 20, at)
	k.bar(st, at + Vector3(0, 0.04, 0), at + Vector3(0, 0.86, 0), 0.03, STEEL, 12)
	k.lathe(st, [[0.0, 0.84, STEEL], [0.045, 0.84, null, true], [0.045, 0.97, null, true], [0.0, 0.97]], 14, at)
	k.cyl_shape(at + Vector3(0, 0.5, 0), 0.05, 1.0)
	k.cyl_shape(at + Vector3(0, 0.03, 0), 0.16, 0.06)


static func _belt(k, a: Vector3, b: Vector3) -> void:
	var pa := a + Vector3(0, 0.92, 0)
	var pb := b + Vector3(0, 0.92, 0)
	var dir := (pb - pa).normalized()
	pa += dir * 0.04
	var bas := Basis(Vector3.UP.cross(dir).normalized(), Vector3.UP, dir)
	k.cbox(k.st("paint"), (pa + pb) * 0.5, Vector3(0.008, 0.05, pa.distance_to(pb)), 0.002, Color(0.62, 0.06, 0.06), bas)
	k.box_shape((pa + pb) * 0.5 + Vector3(0, -0.06, 0), Vector3(0.05, 0.2, pa.distance_to(pb)), bas)


# ---------------------------------------------------------------- shared

# A chamfered box, and its collision unless told not.
static func _box(k, part: String, c: Vector3, sz: Vector3, ch: float, col: Color, bas := Basis(), solid := true) -> void:
	k.cbox(k.st(part), c, sz, maxf(ch, 0.0005), col, bas)
	if solid:
		k.box_shape(c, sz, bas.orthonormalized())


# A plank from a to b (the middles of its ends), w wide and t thick, `face` the way its broad side looks. The Den's
# charred timber, or raw where the look says; `at` = where along the grain it starts.
static func _plank(k, P: Dictionary, a: Vector3, b: Vector3, face: Vector3, w: float, t: float, at: float) -> void:
	var c: Color = P["wood"]
	c.a = P["burnt"]
	var y := (b - a).normalized()
	DD._block(DD._st(k.sts, "wood"), a, Vector2(w, t) * 0.5, b, Vector2(w, t) * 0.5, c, Basis(y.cross(face).normalized(), y, face), true, at)


# A round bar through pts, its own radius at each, n sides: a point (one triangle a side) where the radius is 0, closed
# flat elsewhere. col to `tip` along it. UV: round it, and 0..1 along (the bone shader's growth lines).
static func _taper(k, s: SurfaceTool, pts: Array, radii: Array, col: Color, n := 8, tip := Color(-1, 0, 0), rings_dark := 0.0) -> void:
	k.grp(s)
	var rings := []
	var side := Vector3.ZERO
	var last := pts.size() - 1
	for i in last + 1:
		var t: Vector3 = (pts[mini(i + 1, last)] - pts[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT)
		side = (side - t * side.dot(t)).normalized()
		var up := t.cross(side)
		var ring := []
		for j in n:
			var a := TAU * j / n
			ring.append(pts[i] + (side * cos(a) + up * sin(a)) * float(radii[i]))
		rings.append(ring)
	for i in last:
		var c := col if tip.r < 0.0 else col.lerp(tip, smoothstep(0.35, 1.0, (i + 0.5) / last))
		if i % 2 == 1:   # (a horn's growth rings: every other band, falling away from a ridge, darker)
			c = c.darkened(rings_dark)
		var mid: Vector3 = (pts[i] + pts[i + 1]) * 0.5
		var v0 := float(i) / last
		var v1 := float(i + 1) / last
		for j in n:
			var j1 := (j + 1) % n
			var u0 := float(j) / n
			var u1 := float(j + 1) / n
			if float(radii[i + 1]) < 0.0004:
				k.tri(s, rings[i][j], rings[i][j1], pts[i + 1], c, (rings[i][j] + rings[i][j1]) * 0.5 - mid + (pts[i + 1] - pts[i]) * 0.5, Vector2(u0, v0), Vector2(u1, v0), Vector2(u0, v1))
			else:
				k.quad(s, rings[i][j], rings[i][j1], rings[i + 1][j1], rings[i + 1][j], c, (rings[i][j] + rings[i + 1][j1]) * 0.5 - mid,
						Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1))
	for e: int in [0, last]:
		if float(radii[e]) > 0.0004:
			k.grp(s)
			var out: Vector3 = (pts[0] - pts[1]) if e == 0 else (pts[last] - pts[last - 1])
			var c := col if tip.r < 0.0 or e == 0 else tip
			for j in range(1, n - 1):
				k.tri(s, rings[e][0], rings[e][j], rings[e][j + 1], c, out)


static func _hull(k, pts: PackedVector3Array) -> void:
	var s := ConvexPolygonShape3D.new()
	s.points = pts
	k.shapes.append([s, Transform3D()])


# An upright prism from a convex outline given as (x, -z), its top edge chamfered; no underside (it stands on the ground).
static func _prism(k, part: String, pts: Array, y0: float, y1: float, ch: float, col: Color) -> void:
	var s: SurfaceTool = k.st(part)
	var mid := Vector2.ZERO
	for p: Vector2 in pts:
		mid += p
	mid /= pts.size()
	var n := pts.size()
	var at := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, -p.y)
	var inn := []
	for p: Vector2 in pts:
		inn.append(p + (mid - p).normalized() * ch * 1.3)
	k.grp(s)
	for i in n:
		k.tri(s, at.call(mid, y1), at.call(inn[i], y1), at.call(inn[(i + 1) % n], y1), col, Vector3.UP)
	for i in n:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % n]
		var o := (p + q) * 0.5 - mid
		var out := Vector3(o.x, 0, -o.y).normalized()
		k.grp(s)
		k.quad(s, at.call(p, y0), at.call(q, y0), at.call(q, y1 - ch), at.call(p, y1 - ch), col, out)
		if ch > 0.0:
			k.grp(s)
			k.quad(s, at.call(p, y1 - ch), at.call(q, y1 - ch), at.call(inn[(i + 1) % n], y1), at.call(inn[i], y1), col, out + Vector3.UP)


# A flat shape cut from a sheet: its outline in xf's plane, `t` thick about it. Closed all round.
static func _slab(k, part: String, pts: Array, xf: Transform3D, t: float, col: Color) -> void:
	var s: SurfaceTool = k.st(part)
	var poly := PackedVector2Array(pts)
	var idx := Geometry2D.triangulate_polygon(poly)
	for f: float in [1.0, -1.0]:
		k.grp(s)
		for i in range(0, idx.size(), 3):
			var v := []
			for e in 3:
				var p := poly[idx[i + e]]
				v.append(xf * Vector3(p.x, p.y, f * t * 0.5))
			k.tri(s, v[0], v[1], v[2], col, xf.basis.z * f)
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	k.grp(s)
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		var before := poly[(i + poly.size() - 1) % poly.size()]
		if absf((p - before).angle_to(q - p)) > 0.6:
			k.grp(s)   # (a corner stays crisp; a curve runs smooth)
		var out := Vector3(q.y - p.y, p.x - q.x, 0) * signf(area)
		k.quad(s, xf * Vector3(p.x, p.y, -t * 0.5), xf * Vector3(q.x, q.y, -t * 0.5), xf * Vector3(q.x, q.y, t * 0.5), xf * Vector3(p.x, p.y, t * 0.5), col, xf.basis * out)


# Solid lettering (hell_gate_lettering.gd) standing on a board: xf's origin is the middle of the line on the board's
# face, its +z out of the board; h the capitals' height. As the Pearly Gates'
# (`_letters`); `back` closes their backs too.
static func _letters(k, part: String, text: String, xf: Transform3D, h: float, col: Color, back := false) -> void:
	var tris: PackedVector3Array = LET.tris(text)
	var s: SurfaceTool = k.st(part)
	k.grp(s)
	var face: int = k.group
	k.grp(s)
	var side: int = k.group
	xf.origin -= xf.basis.z.normalized() * 0.0015   # (their open backs a hair inside the board)
	var lift: float = LET.DEPTH * 0.5
	for i in range(0, tris.size() - 2, 3):
		var a := xf * (Vector3(tris[i].x, tris[i].y, tris[i].z + lift) * h)
		var b := xf * (Vector3(tris[i + 1].x, tris[i + 1].y, tris[i + 1].z + lift) * h)
		var c := xf * (Vector3(tris[i + 2].x, tris[i + 2].y, tris[i + 2].z + lift) * h)
		var local := (tris[i + 1] - tris[i]).cross(tris[i + 2] - tris[i])
		var is_face := -local.z > local.length() * 0.9
		s.set_smooth_group(face if is_face else side)
		k.tri(s, a, b, c, col, -(b - a).cross(c - a))
		if back and is_face:
			var o := Vector3(0, 0, LET.DEPTH)
			k.tri(s, xf * ((tris[i] + Vector3(0, 0, lift) - o) * h), xf * ((tris[i + 1] + Vector3(0, 0, lift) - o) * h), xf * ((tris[i + 2] + Vector3(0, 0, lift) - o) * h), col, -xf.basis.z)


# mode 0, ice: cloudy blue, brighter toward its edges as you look along it, white cracks inside, a faint light of its own.
# mode 1, polished stone: the vertex colour with soft clouds and thin veins of a brighter shade of it, a hard polish.
# mode 2, letters and digits lit from inside: their own colour whatever the daylight, under the glow threshold.
# None of them moves or pulses. Whole-number hashes.
const OWN_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
varying vec3 lp;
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
// a thin line where c is near 0: never thinner than about a pixel (drawn wider and dimmer instead), gone far off
float line(float c, float wide) {
	float w = fwidth(c);
	return (1.0 - smoothstep(0.0, wide + w * 1.5, c)) * wide / (wide + w * 1.5);
}
void vertex() {
	lp = VERTEX;
}
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	if (mode == 0) {
		// (the cracks are looked for a little way in, along the eye's line, so they sit inside the ice)
		vec3 q = lp + (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz * 0.06;
		float crack = line(abs(n3(q * vec3(5.0, 2.2, 5.0)) - 0.5), 0.02);
		float cloud = n3(q * 2.1 + 9.0) * 0.6 + n3(lp * 6.0) * 0.4;
		ALBEDO = clamp(base * (0.55 + 0.5 * cloud) + vec3(0.35, 0.45, 0.5) * crack * 0.5 + rim * 0.12, vec3(0.0), vec3(1.0));
		EMISSION = base * (0.05 + 0.1 * rim);
		ROUGHNESS = 0.12 + 0.25 * cloud;
		SPECULAR = 0.7;
	} else if (mode == 2) {
		ALBEDO = base * 0.5;
		EMISSION = base * 0.72 * (0.85 + 0.15 * (1.0 - rim));
		ROUGHNESS = 0.6;
		SPECULAR = 0.2;
	} else {
		float cloud = n3(lp * 2.3) * 0.6 + n3(lp * 6.1 + 5.0) * 0.4;
		float warp = n3(lp * 1.7 + 11.0) * 2.2;
		float vein = line(abs(fract(dot(lp, vec3(0.9, 0.7, 0.55)) * 1.3 + warp) - 0.5), 0.018) * smoothstep(0.35, 0.65, n3(lp * 3.1 + 2.0));
		ALBEDO = clamp(base * (0.7 + 0.6 * cloud) + (base * 2.5 + 0.03) * vein, vec3(0.0), vec3(1.0));
		ROUGHNESS = 0.16 + 0.12 * cloud;
		SPECULAR = 0.55;
	}
}
"""
