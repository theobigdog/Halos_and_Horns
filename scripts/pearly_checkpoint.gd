# The Pearly Gates checkpoint (Ted's holy/unholy buildings, set 2, Dec 13: "Pearly Gates checkpoint"): the gates of
# heaven as a current-day arrivals checkpoint. A "building" kind ("pearly_gates"), NOT walk-in: a solid structure under
# 40,000 triangles whose collision matches what you see, and you walk through the open gate. Front +z (the arrivals
# come up the causeway from +z and go through toward -z), origin the bottom middle. One palette entry, four looks:
#   0 Classic        two white marble piers (a gilt halo round a pearl in a sunburst on each face, a gilt
#                    band, a moulded cornice, a glowing globe under a floating golden halo on top), a pair of gilded
#                    gates standing wide open (stiles, rails, pickets with spear tips, a top rail rising to the
#                    middle, a big halo roundel with a sunburst round a pearl, pearls set along every rail), a gilt
#                    double arch between the piers strung with pearls, a winged halo and star at its crown, the
#                    "ARRIVALS" board hung in it (gilt capitals baked from Windows' Palatino Bold: pearly_lettering.gd),
#                    gilded railings on marble curbs out to two end posts, a marble causeway through the gate, a
#                    queue lane of brass posts and crimson velvet ropes, a marble check-in podium (level top, bare for
#                    a map's props), cloud banks round the feet of it all.
#   1 Modern         customs hall: white rendered piers with chrome caps and a glowing strip up each face, a floating
#                    halo lamp on each; a chrome lintel carrying a dark board with the gilt "ARRIVALS" and a chrome halo;
#                    frosted glass gate leaves in chrome frames standing open; glass balustrades; a glass-and-chrome
#                    customs booth (solid: you can't go in) with a bare steel ledge, "CHECK-IN" on its fascia and a halo
#                    lamp on its roof; a lane of chrome posts with sky-blue belts up to a walk-through halo scanner
#                    arch just in front of the gate (its halo kept low, so it never stands in front of the sign).
#   2 Cloud-wreathed rose marble and rose gold, lavender ropes, the clouds heaped higher (up round the cornices too).
#   3 Night shift    lapis marble and gold, every globe lit day and night, little lit globes along the arch where the
#                    pearls were, the lamp always on and a second one behind the gate.
# Nothing here looks usable that isn't: the gates simply stand open (they never close), there are no handles, the
# podium and ledge are bare (Ted's Market rule).
#
# Light: one warm OmniLight over the causeway in front of the gate (Lamp: comes on with the dark; look 3 always on,
# plus one behind), no shadows, no specular glint, no fog haze. The globes and strips glow under the glow threshold
# (at most 0.7 linear, steady: nothing pulses); the gilt and clouds follow the dark as cloud_houses.gd's do (its
# NightSync, with the globes added).
# Flicker safety: stacked boxes are all different sizes (no two faces of one facing in one plane), the lettering stands
# 2.6 cm proud of its board, pearls and rings are round; checked over every triangle by a scratch tool while built.
# Collision: boxes for every pier, cornice, curb, railing, leaf, board, beam, podium and booth, cylinders for posts and
# lanterns, the clouds' own convex puffs (cloud_houses.gd `_puff`), a thin box along each rope and belt.
# Materials: cloud_houses.gd's marble, gilt, render, paint, glass and cloud; its own chrome, pearl, velvet, frosted
# glass and globe shaders here.
extends RefCounted

const PG = preload("res://scripts/playground.gd")
const FT = preload("res://scripts/fountains.gd")
const HL = preload("res://scripts/holy_lights.gd")
const CH = preload("res://scripts/cloud_houses.gd")
const Lamp = preload("res://scripts/lamp.gd")
const LET = preload("res://scripts/pearly_lettering.gd")

const KINDS := {"pearly_gates": "Pearly Gates checkpoint (heavenly)"}
const LOOKS := ["Classic: white marble and gold", "Modern: glass and chrome customs", "Cloud-wreathed: rose marble, rose gold",
		"Night shift: lapis and gold, lamps lit"]

# The plan (metres)
const OPEN := 1.6        # half the clear opening between the piers
const PX := 2.05         # the piers' middles
const PIER := 0.9        # a pier's shaft
const PAVE_Y := 0.08     # the causeway's top
const LEAF_W := 1.5      # a gate leaf, hinge to meeting stile
const HINGE_X := 1.55
const SCAN_Z := 0.95     # the modern look's halo scanner: just in front of the gate (see _build)

# Vertex colours, as seen
const MARBLE := Color(0.95, 0.94, 0.92)
const ROSE := Color(0.95, 0.81, 0.79)
const LAPIS := Color(0.17, 0.22, 0.43)
const GOLD := Color(0.96, 0.8, 0.42)
const ROSE_GOLD := Color(0.93, 0.7, 0.58)
const BRASS := Color(0.84, 0.64, 0.32)
const PEARL := Color(0.96, 0.94, 0.9)
const PEARL_ROSE := Color(0.98, 0.9, 0.9)
const CRIMSON := Color(0.5, 0.05, 0.08)
const LAVENDER := Color(0.5, 0.38, 0.66)
const CHROME := Color(0.86, 0.88, 0.9)
const RENDER := Color(0.96, 0.96, 0.95)
const BOARD := Color(0.07, 0.1, 0.17)
const SKY := Color("#86baec")
const WARM := Color(1.0, 0.84, 0.6)
const COOL := Color(0.75, 0.88, 1.0)
const CLOUDS := [Color("#ffffff"), Color("#fbfdff"), Color("#fff1f1"), Color("#e9ecff")]

# bucket -> where its material comes from
const CH_BUCKETS := ["marble", "gilt", "render", "paint", "glass"]
const OWN := ["pearl", "velvet", "globe", "globe_lit", "frost", "steel"]

static var _built := {}
static var _mats := {}
static var _shaders := {}
static var _size := Vector3.ZERO


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(_kind := "") -> Array:
	return LOOKS


# The widest look's box (about 11.5 x 6.2 x 8 m).
static func size(_kind := "") -> Vector3:
	if _size == Vector3.ZERO:
		for look in LOOKS.size():
			var s: Vector3 = _data(look)["size"]
			_size = Vector3(maxf(_size.x, s.x), maxf(_size.y, s.y), maxf(_size.z, s.z))
	return _size


static func make(_kind := "pearly_gates", look := 0) -> Node3D:
	look = clampi(look, 0, LOOKS.size() - 1)
	var d := _data(look)
	var root := Node3D.new()
	root.name = "PearlyGates"
	root.set_meta("pearly_gates", look)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = d["mesh"]
	root.add_child(mi)
	if d["panes"] != null:
		var gl := MeshInstance3D.new()
		gl.name = "Panes"
		gl.mesh = d["panes"]
		gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gl.set_meta("no_grime", true)
		root.add_child(gl)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in d["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	var i := 0
	for spec: Dictionary in d["lights"]:
		var l := OmniLight3D.new()
		l.name = "Light"
		l.light_color = spec["color"]
		l.light_energy = spec["energy"]
		l.omni_range = spec["range"]
		l.shadow_enabled = false
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		var lamp := Lamp.new()
		lamp.name = "Lamp%d" % i
		lamp.position = spec["at"]
		lamp.setup(l, spec["sensor"], 0.0)
		root.add_child(lamp)
		i += 1
	var ns := CH.NightSync.new()
	ns.name = "NightSync"
	ns.mats = night_materials()
	root.add_child(ns)
	return root


# How dark it is (0 day .. 1 night), by hand (preview tools).
static func set_night(n: float) -> void:
	for m: ShaderMaterial in night_materials():
		m.set_shader_parameter("night", n)


static func night_materials() -> Array:
	return [material("globe")] + CH.night_materials()


# Every material the checkpoint uses (fx_warmup.gd can compile them before a round).
static func materials() -> Array:
	var out := []
	for b in CH_BUCKETS + OWN + ["cloud"]:
		out.append(material(b))
	return out


static func material(bucket: String) -> Material:
	if bucket in CH_BUCKETS or bucket == "cloud":
		return CH.material(bucket)
	if _mats.has(bucket):
		return _mats[bucket]
	if bucket.begins_with("h_"):
		return load("res://scripts/finish2_b19_built.gd").hall_mat(bucket)
	var m: Material
	match bucket:
		"frost":
			var g := StandardMaterial3D.new()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.9, 0.95, 1.0, 0.42)
			g.roughness = 0.38
			g.metallic_specular = 0.6
			m = g
		"steel":   # (chrome: bright and smooth; metallic kept under ~0.5, or it mirrors a flat sky and goes dark)
			var c := StandardMaterial3D.new()
			c.vertex_color_use_as_albedo = true
			c.vertex_color_is_srgb = true
			c.metallic = 0.45
			c.roughness = 0.2
			c.metallic_specular = 0.7
			m = c
		"globe", "globe_lit":
			var sm := ShaderMaterial.new()
			sm.shader = _sh("globe", GLOBE_SHADER)
			sm.set_shader_parameter("always", 1.0 if bucket == "globe_lit" else 0.0)
			m = sm
		"pearl":
			var sm := ShaderMaterial.new()
			sm.shader = _sh("pearl", PEARL_SHADER)
			m = sm
		_:
			var sm := ShaderMaterial.new()
			sm.shader = _sh("velvet", VELVET_SHADER)
			m = sm
	_mats[bucket] = m
	return m


static func _sh(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var s := Shader.new()
		s.code = code
		_shaders[key] = s
	return _shaders[key]


static func _data(look: int) -> Dictionary:
	if not _built.has(look):
		_built[look] = _build(look)
	return _built[look]


# ---------------------------------------------------------------- the looks

static func _pal(look: int) -> Dictionary:
	match look:
		1:
			return {"stone": RENDER, "pave": MARBLE, "metal": GOLD, "pearl": PEARL, "rope": SKY, "cloud": CLOUDS[1], "lamp": COOL}
		2:
			return {"stone": ROSE, "pave": ROSE.lightened(0.3), "metal": ROSE_GOLD, "pearl": PEARL_ROSE, "rope": LAVENDER, "cloud": CLOUDS[2], "lamp": WARM}
		3:
			return {"stone": LAPIS, "pave": MARBLE.darkened(0.06), "metal": GOLD, "pearl": PEARL, "rope": CRIMSON, "cloud": CLOUDS[3], "lamp": WARM}
	return {"stone": MARBLE, "pave": MARBLE.darkened(0.03), "metal": GOLD, "pearl": PEARL, "rope": CRIMSON, "cloud": CLOUDS[0], "lamp": WARM}


static func _build(look: int) -> Dictionary:
	var k: PG.Kit = PG.Kit.new() if look != 1 else load("res://scripts/finish2_b19_built.gd").WoodKit.new()
	var cl := SurfaceTool.new()
	cl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var P := _pal(look)
	P["look"] = look
	P["globe"] = "globe_lit" if look == 3 else "globe"
	if look != 1:
		_causeway(k, P)
	for s: float in [-1.0, 1.0]:
		if look != 1:
			_pier_classic(k, P, s)
			_leaf_classic(k, P, s)
			_wing_rail(k, P, s)
	if look == 1:   # (Dec 24: its parts are in finish2_b19_built.gd, at the places the plain ones had)
		# (Ted, Dec 14: from one angle the scanner's halo overlapped the ARRIVALS sign. The scanner stands just in
		# front of the gate now with its halo low over its beam, and the belted lane leads up to it: a line of sight
		# from in front passes over it to the sign unless you stand within about a metre of the scanner and look
		# steeply up. It was 3.45 m out with its halo 0.16 m higher: from about 6 m away at eye height it sat on the
		# sign.)
		load("res://scripts/finish2_b19_built.gd").modern(k, P)
	else:
		_arch(k, P)
		_podium(k, P, Vector3(2.8, 0, 2.7))
		for s: float in [-1.0, 1.0]:
			var posts := [Vector3(s * 1.22, PAVE_Y, 1.3), Vector3(s * 1.22, PAVE_Y, 2.6), Vector3(s * 1.22, PAVE_Y, 3.9)]
			for p: Vector3 in posts:
				_stanchion(k, P, p)
			for j in 2:
				_rope(k, P, posts[j], posts[j + 1])
	_clouds(cl, k.shapes, P, look)
	var mesh := ArrayMesh.new()
	var names: Array = k.sts.keys()
	names.sort()
	var panes: ArrayMesh = null      # (look 1's glass is a mesh of its own: under the grime of the rest it goes gray)
	if k.sts.has("h_glass"):
		var gs: SurfaceTool = k.sts["h_glass"]
		names.erase("h_glass")
		gs.index()
		gs.generate_normals()
		panes = gs.commit()
		panes.surface_set_material(0, material("h_glass"))
	for b: String in names:
		var st: SurfaceTool = k.sts[b]
		st.index()
		st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(b))
	cl.index()
	cl.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material("cloud"))
	var box := mesh.get_aabb()
	var hx := maxf(absf(box.position.x), absf(box.end.x))
	var hz := maxf(absf(box.position.z), absf(box.end.z))
	var lights := [{"at": Vector3(0, 3.5, 1.7), "color": P["lamp"], "energy": 1.1 if look == 3 else 0.9, "range": 8.0, "sensor": look != 3}]
	if look == 3:
		lights.append({"at": Vector3(0, 3.2, -1.8), "color": WARM, "energy": 0.8, "range": 6.5, "sensor": false})
	return {"mesh": mesh, "panes": panes, "shapes": k.shapes, "lights": lights, "size": Vector3(hx * 2.0, box.end.y, hz * 2.0)}


# ---------------------------------------------------------------- ground

# The causeway through the gate: one slab 2.9 m wide, a gilt roll along each edge.
static func _causeway(k, P: Dictionary) -> void:
	_box(k, "marble", Vector3(0, PAVE_Y * 0.5, 1.1), Vector3(2.9, PAVE_Y, 7.0), 0.015, P["pave"])
	var g: SurfaceTool = k.st("gilt")
	for s: float in [-1.0, 1.0]:
		k.bar(g, Vector3(s * 1.43, PAVE_Y - 0.012, -2.38), Vector3(s * 1.43, PAVE_Y - 0.012, 4.58), 0.022, P["metal"], 8)


# Cloud banks round the feet of the piers, curbs and end posts (never on the causeway); look 2 heaps them higher and
# lifts more round the cornices. Their own numbers (a fixed seed), the same on every screen.
static func _clouds(cl: SurfaceTool, shapes: Array, P: Dictionary, look: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 81307 + look * 7
	var tint: Color = P["cloud"]
	var big := 1.3 if look == 2 else 1.0
	var spots := [Vector3(3.0, 0.32, 0.78), Vector3(3.95, 0.28, 0.82), Vector3(4.85, 0.34, 0.62), Vector3(3.25, 0.32, -0.78),
			Vector3(4.3, 0.3, -0.72), Vector3(5.4, 0.38, 0.0), Vector3(2.6, 0.26, -0.95)]
	if look == 2:
		spots.append_array([Vector3(2.75, 0.5, 0.0), Vector3(5.3, 0.9, 0.35), Vector3(3.6, 0.55, 1.15)])
	for s: float in [-1.0, 1.0]:
		var whole := [Vector3(s * 4.0, 0.2, 0.0), Vector3(2.4, 1.0, 1.6)]
		for p: Vector3 in spots:
			var r := Vector3(rng.randf_range(0.6, 0.8), rng.randf_range(0.42, 0.55), rng.randf_range(0.5, 0.65)) * big
			if p.z < -0.5 and absf(p.x) < 2.8:
				r.x = minf(r.x, 0.5)   # (behind the pier: clear of the open leaf)
			CH._puff(cl, shapes, Vector3(s * p.x, p.y, p.z), r, 2.0, 8, 16, tint, whole, 0.06, rng.randf() * 9.0)
		if look == 2:   # round the cornice, outside, and wreathing the end post
			var hi := [Vector3(s * 2.75, 3.72, 0.3), Vector3(s * 2.55, 3.65, -0.4), Vector3(s * 5.15, 1.95, 0.1)]
			for p: Vector3 in hi:
				var r := Vector3(rng.randf_range(0.45, 0.55), rng.randf_range(0.3, 0.36), rng.randf_range(0.42, 0.5))
				CH._puff(cl, shapes, p, r, 2.0, 7, 14, tint, [p, r * 1.6], 0.05, rng.randf() * 9.0)


# ---------------------------------------------------------------- piers

# A classic pier: base, moulding, shaft with a gilt halo, pearl and little wings on its front and back, a gilt band, a
# moulded cornice, a capping slab, and on it a gilt pedestal, a glowing globe and a golden halo floating over it.
static func _pier_classic(k, P: Dictionary, s: float) -> void:
	var x := s * PX
	var st: Color = P["stone"]
	_box(k, "marble", Vector3(x, 0.25, 0), Vector3(1.16, 0.5, 1.16), 0.03, st.darkened(0.04))
	_box(k, "marble", Vector3(x, 0.55, 0), Vector3(1.02, 0.1, 1.02), 0.025, st, Basis(), false)
	_box(k, "marble", Vector3(x, 2.13, 0), Vector3(PIER, 3.06, PIER), 0.02, st)
	_box(k, "gilt", Vector3(x, 3.7, 0), Vector3(0.96, 0.08, 0.96), 0.012, P["metal"], Basis(), false)
	_box(k, "marble", Vector3(x, 3.84, 0), Vector3(1.1, 0.2, 1.1), 0.03, st)
	_box(k, "marble", Vector3(x, 3.99, 0), Vector3(1.2, 0.1, 1.2), 0.02, st.darkened(0.03))
	var g: SurfaceTool = k.st("gilt")
	for f: float in [-1.0, 1.0]:
		var c := Vector3(x, 2.55, f * (PIER * 0.5 + 0.004))
		k.torus(g, c, Vector3.BACK, 0.2, 0.022, P["metal"], 28, 6)
		k.blob(k.st("pearl"), c, Vector3(0.07, 0.07, 0.045), P["pearl"], 7, 12)
		for i in 12:   # a sunburst round the halo, long and short rays by turns
			var a := TAU * i / 12.0 + PI / 12.0
			var d := Vector3(cos(a), sin(a), 0)
			var ln := 0.36 if i % 2 == 0 else 0.29
			FT._taper(k, g, [c + d * 0.235, c + d * ln], [0.014, 0.0], P["metal"], 5)
		# two gilt fillets framing the face
		for sx: float in [-1.0, 1.0]:
			k.bar(g, Vector3(x + sx * 0.36, 0.72, f * 0.452), Vector3(x + sx * 0.36, 3.56, f * 0.452), 0.014, P["metal"], 6)
	_lantern(k, P, Vector3(x, 4.04, 0))


# The pier's lamp: a turned gilt pedestal, a glowing globe, a golden halo floating over it.
static func _lantern(k, P: Dictionary, at: Vector3) -> void:
	var g: SurfaceTool = k.st("gilt")
	k.lathe(g, [[0.0, 0.0, P["metal"]], [0.25, 0.0, null, true], [0.25, 0.05, null, true], [0.13, 0.12], [0.085, 0.24],
			[0.1, 0.32, null, true], [0.16, 0.37], [0.165, 0.4, null, true], [0.0, 0.4]], 20, at)
	k.blob(k.st(P["globe"]), at + Vector3(0, 0.58, 0), Vector3(0.2, 0.2, 0.2), WARM, 9, 16)
	k.torus(g, at + Vector3(0, 0.92, 0), Vector3.UP, 0.21, 0.02, P["metal"], 28, 6)
	k.cyl_shape(at + Vector3(0, 0.4, 0), 0.24, 0.8)


# A modern pier: a steel plinth, a rendered shaft with a glowing strip up its front and back, a chrome cap, a halo lamp
# floating over it (a glowing ring in a chrome ring).
static func _pier_modern(k, P: Dictionary, s: float) -> void:
	var x := s * PX
	_box(k, "steel", Vector3(x, 0.07, 0), Vector3(1.0, 0.14, 1.0), 0.01, CHROME)
	_box(k, "render", Vector3(x, 1.99, 0), Vector3(0.86, 3.7, 0.86), 0.02, P["stone"])
	_box(k, "steel", Vector3(x, 3.9, 0), Vector3(1.04, 0.12, 1.04), 0.01, CHROME)
	for f: float in [-1.0, 1.0]:
		_box(k, P["globe"], Vector3(x, 1.95, f * 0.445), Vector3(0.07, 3.0, 0.03), 0.008, COOL, Basis(), false)
		_box(k, "steel", Vector3(x, 1.95, f * 0.434), Vector3(0.13, 3.08, 0.03), 0.008, CHROME, Basis(), false)
	var at := Vector3(x, 3.96, 0)
	k.lathe(k.st("steel"), [[0.0, 0.0, CHROME], [0.2, 0.0, null, true], [0.2, 0.04, null, true], [0.06, 0.08], [0.0, 0.08]], 20, at)
	k.torus(k.st(P["globe"]), at + Vector3(0, 0.42, 0), Vector3.UP, 0.3, 0.04, COOL, 32, 8)
	k.torus(k.st("steel"), at + Vector3(0, 0.42, 0), Vector3.UP, 0.37, 0.022, CHROME, 32, 6)
	k.cyl_shape(at + Vector3(0, 0.25, 0), 0.38, 0.5)


# ---------------------------------------------------------------- gates (standing wide open: they never close)

# The frame of a leaf: hinge at the pier's inner face, swung back toward -z a little past square.
static func _leaf_xf(s: float) -> Transform3D:
	var d := deg_to_rad(2.0)
	var u := Vector3(s * sin(d), 0, -cos(d))
	var v := u.cross(Vector3.UP).normalized()
	return Transform3D(Basis(u, Vector3.UP, v), Vector3(s * HINGE_X, 0, -0.1))


static func _leaf_top(u: float) -> float:
	return 2.95 + 0.4 * sin(u / LEAF_W * PI * 0.5)


# A gilded leaf: stiles, three rails, a top rail rising to the meeting stile, pickets with spear tips, a halo roundel
# with a sunburst round a pearl, pearls along the rails.
static func _leaf_classic(k, P: Dictionary, s: float) -> void:
	var xf := _leaf_xf(s)
	var g: SurfaceTool = k.st("gilt")
	var pr: SurfaceTool = k.st("pearl")
	var M: Color = P["metal"]
	var y0 := 0.14
	var W := LEAF_W
	var L := func(u: float, y: float) -> Vector3: return xf * Vector3(u, y, 0)
	k.cbox(g, L.call(0.04, (y0 + 3.0) * 0.5), Vector3(0.07, 3.0 - y0, 0.07), 0.01, M, xf.basis)
	k.cbox(g, L.call(W - 0.035, (y0 + 3.35) * 0.5), Vector3(0.06, 3.35 - y0, 0.06), 0.01, M, xf.basis)
	for top: Vector3 in [L.call(0.04, 3.0), L.call(W - 0.035, 3.35)]:
		k.blob(g, top + Vector3(0, 0.05, 0), Vector3(0.05, 0.05, 0.05), M, 6, 10)
		FT._taper(k, g, [top + Vector3(0, 0.09, 0), top + Vector3(0, 0.16, 0), top + Vector3(0, 0.26, 0)], [0.035, 0.025, 0.0], M, 8)
	for y: float in [0.28, 1.12, 2.18]:
		k.cbox(g, L.call(W * 0.5, y), Vector3(W - 0.06, 0.05, 0.045), 0.008, M, xf.basis)
	var curve := []
	for i in 15:
		var u := lerpf(0.04, W - 0.035, i / 14.0)
		curve.append(L.call(u, _leaf_top(u) - 0.02))
	k.tube(g, curve, 0.026, M, 8)
	# the roundel: a halo ring between the upper rails, a sunburst round a pearl, pearls round it
	var uc := W * 0.5
	var yc := 1.65
	var R := 0.42
	k.torus(g, L.call(uc, yc), xf.basis.z, R, 0.024, M, 36, 6)
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector3(cos(a), sin(a), 0)
		var ln := R - 0.03 if i % 2 == 0 else R * 0.62
		FT._taper(k, g, [L.call(uc + d.x * 0.09, yc + d.y * 0.09), L.call(uc + d.x * ln, yc + d.y * ln)], [0.016, 0.004], M, 6)
		var pa := a + TAU / 24.0
		k.blob(pr, L.call(uc + cos(pa) * R, yc + sin(pa) * R), Vector3.ONE * 0.032, P["pearl"], 4, 7)
	k.blob(pr, L.call(uc, yc), Vector3(0.085, 0.085, 0.05), P["pearl"], 7, 12)
	# pickets (round, spear-tipped), broken by the roundel
	var n := 10
	for i in range(1, n + 1):
		var u := lerpf(0.04, W - 0.035, float(i) / (n + 1))
		var top := _leaf_top(u) - 0.02
		var du := absf(u - uc)
		if du < R + 0.02:
			var h := sqrt(maxf((R + 0.01) * (R + 0.01) - du * du, 0.0))
			k.bar(g, L.call(u, y0), L.call(u, yc - h), 0.014, M, 8)
			k.bar(g, L.call(u, yc + h), L.call(u, top), 0.014, M, 8)
		else:
			k.bar(g, L.call(u, y0), L.call(u, top), 0.014, M, 8)
		FT._taper(k, g, [L.call(u, top), L.call(u, top + 0.06), L.call(u, top + 0.13)], [0.022, 0.016, 0.0], M, 6)
	# pearls set along the rails, between the pickets
	for y: float in [0.28, 1.12, 2.18]:
		for i in range(n + 1):
			var u := lerpf(0.04, W - 0.035, (i + 0.5) / (n + 1))
			if y > 1.0 and y < 2.0 and absf(u - uc) < R:
				continue
			k.blob(pr, L.call(u, y), Vector3.ONE * 0.028, P["pearl"], 4, 7)
	k.box_shape(L.call(W * 0.5, (y0 + 3.4) * 0.5), Vector3(W, 3.4 - y0, 0.08), xf.basis)


# A modern leaf: frosted glass in a chrome frame, a gilt halo set through the glass, chrome patch fittings at the hinge.
static func _leaf_glass(k, P: Dictionary, s: float) -> void:
	var xf := _leaf_xf(s)
	var st: SurfaceTool = k.st("steel")
	var y0 := 0.12
	var top := 3.0
	var W := LEAF_W
	var L := func(u: float, y: float) -> Vector3: return xf * Vector3(u, y, 0)
	k.cbox(st, L.call(0.03, (y0 + top) * 0.5), Vector3(0.06, top - y0, 0.06), 0.008, CHROME, xf.basis)
	k.cbox(st, L.call(W - 0.03, (y0 + top) * 0.5), Vector3(0.06, top - y0, 0.06), 0.008, CHROME, xf.basis)
	for y: float in [y0 + 0.04, top - 0.04]:
		k.cbox(st, L.call(W * 0.5, y), Vector3(W - 0.07, 0.08, 0.05), 0.008, CHROME, xf.basis)
	k.cbox(k.st("frost"), L.call(W * 0.5, (y0 + top) * 0.5), Vector3(W - 0.1, top - y0 - 0.12, 0.016), 0.003, Color.WHITE, xf.basis)
	k.torus(k.st("gilt"), L.call(W * 0.5, 1.75), xf.basis.z, 0.32, 0.016, P["metal"], 36, 6)
	for y: float in [0.45, 2.65]:
		k.cbox(st, L.call(0.065, y), Vector3(0.14, 0.12, 0.07), 0.008, CHROME, xf.basis)
	k.box_shape(L.call(W * 0.5, (y0 + top) * 0.5), Vector3(W, top - y0, 0.07), xf.basis)


# ---------------------------------------------------------------- over the gate

# The classic crown: two gilt arcs from pier to pier strung with pearls (look 3: little lit globes), the ARRIVALS board
# hung in them, a winged halo and star at the top.
static func _arch(k, P: Dictionary) -> void:
	var g: SurfaceTool = k.st("gilt")
	var M: Color = P["metal"]
	var base := 3.98
	var prof := [Vector2(-0.065, -0.055), Vector2(0.065, -0.055), Vector2(0.065, 0.055), Vector2(-0.065, 0.055)]
	for e: Vector2 in [Vector2(1.74, 1.27), Vector2(1.5, 1.04)]:
		var path := []
		var ups := []
		for i in 25:
			var t := PI - PI * i / 24.0
			path.append(Vector3(cos(t) * e.x, base + sin(t) * e.y, 0))
			ups.append(Vector3(cos(t) * e.y, sin(t) * e.x, 0).normalized())
		k.sweep(g, prof, path, ups, M)
	# between the arcs: pearls (or lit globes), and collision along the middle curve
	var beads: String = "globe_lit" if P["look"] == 3 else "pearl"
	var mid := Vector2(1.62, 1.155)
	for i in range(1, 16):
		var t := PI - PI * i / 16.0
		var c := Vector3(cos(t) * mid.x, base + sin(t) * mid.y, 0)
		k.blob(k.st(beads), c, Vector3.ONE * 0.05, WARM if beads == "globe_lit" else P["pearl"], 5, 9)
	for i in 8:
		var t0 := PI - PI * i / 8.0
		var t1 := PI - PI * (i + 1) / 8.0
		var a := Vector3(cos(t0) * mid.x, base + sin(t0) * mid.y, 0)
		var b := Vector3(cos(t1) * mid.x, base + sin(t1) * mid.y, 0)
		var d := (b - a).normalized()
		k.box_shape((a + b) * 0.5, Vector3(a.distance_to(b) + 0.06, 0.38, 0.14), Basis(d, Vector3.BACK.cross(d), Vector3.BACK))
	# the board, in a gilt frame, hung from the inner arc on two rods
	var st: Color = P["stone"] if P["look"] != 3 else MARBLE
	_box(k, "marble", Vector3(0, 4.36, 0), Vector3(2.1, 0.46, 0.08), 0.012, st)
	_box(k, "gilt", Vector3(0, 4.36, 0), Vector3(2.2, 0.56, 0.06), 0.01, M, Basis(), false)
	for sx: float in [-1.0, 1.0]:
		var top := 3.98 + 1.04 * sqrt(1.0 - pow(0.7 / 1.5, 2.0)) - 0.04
		k.bar(g, Vector3(sx * 0.7, 4.6, 0), Vector3(sx * 0.7, top, 0), 0.02, M, 8)
	_letters(k, "gilt", "ARRIVALS", Transform3D(Basis(), Vector3(0, 4.355, 0.039)), 0.25, M)
	# on the back: a small halo and star
	k.torus(g, Vector3(0, 4.36, -0.045), Vector3.BACK, 0.13, 0.016, M, 24, 6)
	HL._star(k, g, Vector3(0, 4.36, -0.05), Vector3.RIGHT, Vector3.UP, 0.09, M)
	# the crown: a halo standing on the arcs' top, a star in it, wings either side
	var hc := Vector3(0, base + 1.27 + 0.4, 0)
	k.torus(g, hc, Vector3.BACK, 0.3, 0.035, M, 36, 8)
	HL._star(k, g, hc, Vector3.RIGHT, Vector3.UP, 0.2, M)
	k.blob(k.st("pearl"), hc + Vector3(0, 0, 0.0), Vector3(0.06, 0.06, 0.06), P["pearl"], 6, 10)
	for sx: float in [-1.0, 1.0]:
		HL._wing(k, g, hc + Vector3(sx * 0.3, -0.12, 0), Vector3(sx, 0.25, 0), Vector3(0, 1, 0), 0.85, M)
	k.box_shape(hc + Vector3(0, -0.05, 0), Vector3(1.6, 0.8, 0.14))


# The modern crown: a chrome lintel from pier to pier, a dark board standing on it with ARRIVALS in gilt, a chrome
# halo over it with a glowing ring inside.
static func _lintel(k, P: Dictionary) -> void:
	_box(k, "steel", Vector3(0, 4.14, 0), Vector3(3.5, 0.36, 0.5), 0.015, CHROME)   # (resting on the piers' inner halves, clear of their lamps)
	_box(k, "paint", Vector3(0, 4.6, 0), Vector3(2.5, 0.56, 0.1), 0.012, BOARD)
	_box(k, "steel", Vector3(0, 4.6, 0), Vector3(2.58, 0.64, 0.07), 0.008, CHROME, Basis(), false)
	_letters(k, "gilt", "ARRIVALS", Transform3D(Basis(), Vector3(0, 4.595, 0.049)), 0.27, P["metal"])
	var hc := Vector3(0, 5.35, 0)
	k.torus(k.st("steel"), hc, Vector3.BACK, 0.41, 0.025, CHROME, 36, 6)
	k.torus(k.st(P["globe"]), hc, Vector3.BACK, 0.34, 0.035, COOL, 36, 8)
	k.bar(k.st("steel"), Vector3(0, 4.88, 0), hc + Vector3(0, -0.39, 0), 0.03, CHROME, 10)
	k.box_shape(hc, Vector3(0.8, 0.8, 0.1))


# ---------------------------------------------------------------- the wings

# A classic railing from the pier out to an end post: a marble curb, gilt rails and spear-tipped pickets, pearls on
# the end post, capped with a gilt ball.
static func _wing_rail(k, P: Dictionary, s: float) -> void:
	var x0 := PX + PIER * 0.5
	var x1 := 4.47
	var st: Color = P["stone"]
	var M: Color = P["metal"]
	var g: SurfaceTool = k.st("gilt")
	_box(k, "marble", Vector3(s * (x0 + x1) * 0.5, 0.17, 0), Vector3(x1 - x0 + 0.06, 0.34, 0.46), 0.02, st.darkened(0.04))
	_box(k, "marble", Vector3(s * 4.72, 0.975, 0), Vector3(0.5, 1.95, 0.5), 0.02, st)
	_box(k, "marble", Vector3(s * 4.72, 2.0, 0), Vector3(0.6, 0.1, 0.6), 0.02, st.darkened(0.03))
	k.blob(g, Vector3(s * 4.72, 2.18, 0), Vector3(0.13, 0.13, 0.13), M, 8, 14)
	k.blob(k.st("pearl"), Vector3(s * 4.72, 1.4, 0.255), Vector3(0.05, 0.05, 0.03), P["pearl"], 6, 10)
	k.blob(k.st("pearl"), Vector3(s * 4.72, 1.4, -0.255), Vector3(0.05, 0.05, 0.03), P["pearl"], 6, 10)
	for y: float in [0.46, 1.72]:
		k.cbox(g, Vector3(s * (x0 + x1) * 0.5, y, 0), Vector3(x1 - x0 + 0.04, 0.05, 0.05), 0.008, M)
	var n := 12
	for i in range(1, n + 1):
		var x := s * lerpf(x0, x1, float(i) / (n + 1))
		k.bar(g, Vector3(x, 0.33, 0), Vector3(x, 1.8, 0), 0.014, M, 8)
		FT._taper(k, g, [Vector3(x, 1.8, 0), Vector3(x, 1.86, 0), Vector3(x, 1.93, 0)], [0.022, 0.016, 0.0], M, 6)
	k.box_shape(Vector3(s * (x0 + x1) * 0.5, 1.13, 0), Vector3(x1 - x0, 1.6, 0.08))


# A modern wing: a rendered curb, chrome posts, frosted glass panels and a chrome handrail, a rendered end post with a
# glowing cap.
static func _wing_glass(k, P: Dictionary, s: float) -> void:
	var x0 := PX + 0.43
	var x1 := 4.5
	var st: SurfaceTool = k.st("steel")
	_box(k, "render", Vector3(s * (x0 + x1) * 0.5, 0.15, 0), Vector3(x1 - x0 + 0.06, 0.3, 0.42), 0.015, P["stone"])
	_box(k, "render", Vector3(s * 4.72, 0.95, 0), Vector3(0.46, 1.9, 0.46), 0.015, P["stone"])
	_box(k, "steel", Vector3(s * 4.72, 1.94, 0), Vector3(0.52, 0.08, 0.52), 0.008, CHROME)
	k.torus(k.st(P["globe"]), Vector3(s * 4.72, 2.16, 0), Vector3.UP, 0.15, 0.022, COOL, 24, 6)
	for i in 3:
		var x := s * lerpf(x0 + 0.04, x1 - 0.04, i / 2.0)
		k.cbox(st, Vector3(x, 0.78, 0), Vector3(0.05, 0.96, 0.05), 0.006, CHROME)
	for i in 2:
		var xa := lerpf(x0 + 0.04, x1 - 0.04, i / 2.0) + 0.04
		var xb := lerpf(x0 + 0.04, x1 - 0.04, (i + 1) / 2.0) - 0.04
		k.cbox(k.st("frost"), Vector3(s * (xa + xb) * 0.5, 0.78, 0), Vector3(xb - xa + 0.03, 0.86, 0.014), 0.003, Color.WHITE)
	k.bar(st, Vector3(s * x0, 1.29, 0), Vector3(s * (x1 - 0.02), 1.29, 0), 0.03, CHROME, 12)
	k.box_shape(Vector3(s * (x0 + x1) * 0.5, 0.8, 0), Vector3(x1 - x0, 1.0, 0.08))


# ---------------------------------------------------------------- the checkpoint

# The classic podium (facing -x, the causeway): a plinth, a marble body with "CHECK-IN" and a winged halo on its front,
# a gilt band and a level marble top, bare for a map's props.
static func _podium(k, P: Dictionary, at: Vector3) -> void:
	var xf := Transform3D(Basis(Vector3.UP, -PI * 0.5), at)
	var st: Color = P["stone"]
	var M: Color = P["metal"]
	var g: SurfaceTool = k.st("gilt")
	_box(k, "marble", xf * Vector3(0, 0.05, 0), Vector3(0.86, 0.1, 0.66), 0.015, st.darkened(0.05), xf.basis)
	_box(k, "marble", xf * Vector3(0, 0.59, 0), Vector3(0.74, 0.98, 0.54), 0.015, st, xf.basis)
	_box(k, "gilt", xf * Vector3(0, 1.105, 0), Vector3(0.8, 0.05, 0.6), 0.008, M, xf.basis)
	_box(k, "marble", xf * Vector3(0, 1.16, 0), Vector3(0.92, 0.06, 0.7), 0.012, st.darkened(0.02), xf.basis)
	for cx: float in [-0.37, 0.37]:
		for cz: float in [-0.27, 0.27]:
			k.bar(g, xf * Vector3(cx, 0.1, cz), xf * Vector3(cx, 1.08, cz), 0.018, M, 8)
	_letters(k, "gilt", "CHECK-IN", xf * Transform3D(Basis(), Vector3(0, 0.95, 0.266)), 0.075, M)
	var hc := xf * Vector3(0, 0.6, 0.272)
	k.torus(g, hc, xf.basis.z, 0.12, 0.016, M, 24, 6)
	k.blob(k.st("pearl"), hc, Vector3(0.055, 0.055, 0.03), P["pearl"], 6, 10)
	for sx: float in [-1.0, 1.0]:
		HL._wing(k, g, hc + xf.basis * Vector3(sx * 0.12, 0.01, 0.018), xf.basis * Vector3(sx, 0.3, 0), Vector3.UP, 0.3, M)


# A brass stanchion: a weighted base, a pole, a ball with a ring under it.
static func _stanchion(k, P: Dictionary, at: Vector3) -> void:
	var g: SurfaceTool = k.st("gilt")
	var B: Color = BRASS if P["look"] != 2 else ROSE_GOLD
	k.lathe(g, [[0.0, 0.0, B], [0.17, 0.0, null, true], [0.17, 0.02, null, true], [0.12, 0.05], [0.04, 0.07], [0.0, 0.075]], 20, at)
	k.bar(g, at + Vector3(0, 0.06, 0), at + Vector3(0, 0.92, 0), 0.024, B, 10)
	k.torus(g, at + Vector3(0, 0.9, 0), Vector3.UP, 0.032, 0.01, B, 14, 5)
	k.blob(g, at + Vector3(0, 0.97, 0), Vector3(0.05, 0.05, 0.05), B, 7, 12)
	k.cyl_shape(at + Vector3(0, 0.5, 0), 0.05, 1.0)
	k.cyl_shape(at + Vector3(0, 0.03, 0), 0.17, 0.06)


# A velvet rope from post to post, hanging in a soft curve, gilt hooks at its ends; a thin box along it to bump into.
static func _rope(k, P: Dictionary, a: Vector3, b: Vector3) -> void:
	var y := 0.9
	var pa := a + Vector3(0, y, 0)
	var pb := b + Vector3(0, y, 0)
	var dir := (pb - pa).normalized()
	pa += dir * 0.05
	pb -= dir * 0.05
	var pts := []
	for i in 13:
		var t := i / 12.0
		pts.append(pa.lerp(pb, t) + Vector3(0, -0.16 * 4.0 * t * (1.0 - t), 0))
	k.tube(k.st("velvet"), pts, 0.022, P["rope"], 10)
	var B: Color = BRASS if P["look"] != 2 else ROSE_GOLD
	for e: Vector3 in [pa, pb]:
		k.blob(k.st("gilt"), e, Vector3(0.03, 0.03, 0.03), B, 5, 8)
	var mid := (pa + pb) * 0.5 + Vector3(0, -0.08, 0)
	k.box_shape(mid, Vector3(0.05, 0.22, pa.distance_to(pb)), Basis(Vector3.UP.cross(dir).normalized(), Vector3.UP, dir))


# The modern customs booth (facing -x): a rendered base to counter height, chrome corner posts, glass all round above,
# a rendered roof with a chrome fascia (CHECK-IN on its front) and a halo lamp on it; a bare steel ledge outside the
# front glass. Solid: you can't go in.
static func _booth(k, P: Dictionary, at: Vector3) -> void:
	var w := 1.5   # x
	var d := 1.6   # z
	_box(k, "render", at + Vector3(0, 0.525, 0), Vector3(w, 1.05, d), 0.02, P["stone"], Basis(), false)
	var st: SurfaceTool = k.st("steel")
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			k.cbox(st, at + Vector3(cx * (w * 0.5 - 0.03), 1.65, cz * (d * 0.5 - 0.03)), Vector3(0.06, 1.2, 0.06), 0.006, CHROME)
	var gl: SurfaceTool = k.st("glass")
	k.cbox(gl, at + Vector3(-w * 0.5 + 0.03, 1.65, 0), Vector3(0.012, 1.18, d - 0.1), 0.002, Color.WHITE)
	k.cbox(gl, at + Vector3(w * 0.5 - 0.03, 1.65, 0), Vector3(0.012, 1.18, d - 0.1), 0.002, Color.WHITE)
	k.cbox(gl, at + Vector3(0, 1.65, -d * 0.5 + 0.03), Vector3(w - 0.1, 1.18, 0.012), 0.002, Color.WHITE)
	k.cbox(gl, at + Vector3(0, 1.65, d * 0.5 - 0.03), Vector3(w - 0.1, 1.18, 0.012), 0.002, Color.WHITE)
	_box(k, "render", at + Vector3(0, 2.32, 0), Vector3(w + 0.16, 0.14, d + 0.2), 0.015, P["stone"], Basis(), false)
	_box(k, "steel", at + Vector3(0, 2.32, 0), Vector3(w + 0.2, 0.1, d + 0.24), 0.006, CHROME, Basis(), false)
	_letters(k, "gilt", "CHECK-IN", Transform3D(Basis(Vector3.UP, -PI * 0.5), at + Vector3(-(w + 0.2) * 0.5 + 0.003, 2.32, 0)), 0.075, P["metal"])
	k.torus(k.st(P["globe"]), at + Vector3(0, 2.62, 0), Vector3.UP, 0.32, 0.03, COOL, 32, 6)
	k.lathe(st, [[0.0, 0.0, CHROME], [0.12, 0.0, null, true], [0.12, 0.03, null, true], [0.03, 0.06], [0.0, 0.06]], 16, at + Vector3(0, 2.39, 0))
	k.bar(st, at + Vector3(0, 2.44, 0), at + Vector3(0, 2.58, 0), 0.02, CHROME, 8)
	_box(k, "steel", at + Vector3(-w * 0.5 - 0.15, 1.08, 0), Vector3(0.32, 0.04, 1.1), 0.006, CHROME)
	k.box_shape(at + Vector3(0, 1.2, 0), Vector3(w, 2.4, d))


# The halo scanner: a walk-through arch of two rendered pillars and a beam, blue light strips down the inside, a
# glowing halo floating over it.
static func _scanner(k, P: Dictionary, at: Vector3) -> void:
	for sx: float in [-1.0, 1.0]:
		_box(k, "render", at + Vector3(sx * 0.62, 1.12, 0), Vector3(0.24, 2.2, 0.5), 0.02, P["stone"])
		_box(k, P["globe"], at + Vector3(sx * 0.497, 1.1, 0), Vector3(0.03, 1.7, 0.08), 0.006, SKY, Basis(), false)
		_box(k, "steel", at + Vector3(sx * 0.62, 0.03, 0), Vector3(0.3, 0.06, 0.56), 0.006, CHROME, Basis(), false)
	_box(k, "render", at + Vector3(0, 2.33, 0), Vector3(1.48, 0.26, 0.52), 0.02, P["stone"])
	_box(k, "steel", at + Vector3(0, 2.33, 0), Vector3(1.52, 0.1, 0.54), 0.006, CHROME, Basis(), false)
	k.torus(k.st(P["globe"]), at + Vector3(0, 2.62, 0), Vector3.UP, 0.32, 0.035, SKY, 32, 6)
	k.torus(k.st("gilt"), at + Vector3(0, 2.62, 0), Vector3.UP, 0.39, 0.02, P["metal"], 32, 6)


# A chrome belt post (base, pole, a cassette head).
static func _belt_post(k, at: Vector3) -> void:
	var st: SurfaceTool = k.st("steel")
	k.lathe(st, [[0.0, 0.0, CHROME], [0.16, 0.0, null, true], [0.16, 0.025, null, true], [0.05, 0.05], [0.0, 0.055]], 20, at)
	k.bar(st, at + Vector3(0, 0.04, 0), at + Vector3(0, 0.86, 0), 0.03, CHROME, 12)
	k.lathe(st, [[0.0, 0.84, CHROME], [0.045, 0.84, null, true], [0.045, 0.97, null, true], [0.0, 0.97]], 14, at)
	k.cyl_shape(at + Vector3(0, 0.5, 0), 0.05, 1.0)
	k.cyl_shape(at + Vector3(0, 0.03, 0), 0.16, 0.06)


# A sky-blue belt pulled straight between two posts (a flat strap 5 cm deep).
static func _belt(k, a: Vector3, b: Vector3) -> void:
	var pa := a + Vector3(0, 0.92, 0)
	var pb := b + Vector3(0, 0.92, 0)
	var dir := (pb - pa).normalized()
	pa += dir * 0.04
	var bas := Basis(Vector3.UP.cross(dir).normalized(), Vector3.UP, dir)
	k.cbox(k.st("paint"), (pa + pb) * 0.5, Vector3(0.008, 0.05, pa.distance_to(pb)), 0.002, SKY, bas)
	k.box_shape((pa + pb) * 0.5 + Vector3(0, -0.06, 0), Vector3(0.05, 0.2, pa.distance_to(pb)), bas)


# ---------------------------------------------------------------- shared

# A chamfered box, and its collision unless told not.
static func _box(k, part: String, c: Vector3, sz: Vector3, ch: float, col: Color, bas := Basis(), solid := true) -> void:
	k.cbox(k.st(part), c, sz, ch, col, bas)
	if solid:
		k.box_shape(c, sz, bas.orthonormalized())


# Solid lettering (pearly_lettering.gd) standing on a board: xf's origin is the middle of the line on the board's
# face, its +z out of the board; h the capitals' height. The faces shade flat, the sides as one smooth run.
static func _letters(k, part: String, text: String, xf: Transform3D, h: float, col: Color) -> void:
	var tris := LET.tris(text)
	var s: SurfaceTool = k.st(part)
	k.grp(s)
	var face: int = k.group
	k.grp(s)
	var side: int = k.group
	var lift := LET.DEPTH * 0.5
	for i in range(0, tris.size() - 2, 3):
		var a := xf * (Vector3(tris[i].x, tris[i].y, tris[i].z + lift) * h)
		var b := xf * (Vector3(tris[i + 1].x, tris[i + 1].y, tris[i + 1].z + lift) * h)
		var c := xf * (Vector3(tris[i + 2].x, tris[i + 2].y, tris[i + 2].z + lift) * h)
		var out := -(b - a).cross(c - a)
		var local := (tris[i + 1] - tris[i]).cross(tris[i + 2] - tris[i])
		var is_face := -local.z > local.length() * 0.9
		s.set_smooth_group(face if is_face else side)
		k.tri(s, a, b, c, col, out)
		if is_face:   # (Dec 14: the back closed too. Open, the see-through check looked into the CHECK-IN letters from
			# below and the side, on the podium and the booth's fascia)
			var back := xf.basis * Vector3(0, 0, -1)
			k.tri(s, xf * (Vector3(tris[i].x, tris[i].y, 0.0) * h), xf * (Vector3(tris[i + 2].x, tris[i + 2].y, 0.0) * h),
					xf * (Vector3(tris[i + 1].x, tris[i + 1].y, 0.0) * h), col, back)


# ---------------------------------------------------------------- shaders

# A globe (and the modern strips and halo rings): its own colour (COLOR) lit from inside, faint by day, full after dark
# (or always, "globe_lit"). At most 0.7 linear: under the glow threshold. Steady: nothing pulses.
const GLOBE_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform float night = 0.0;
uniform float always = 0.0;
void fragment() {
	vec3 lamp = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	float on = max(always, smoothstep(0.25, 0.6, night));
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(vec3(0.82), lamp, 0.25);
	ROUGHNESS = 0.3;
	SPECULAR = 0.4;
	EMISSION = lamp * mix(0.2, 0.7, on) * (0.8 + 0.2 * ndv);
}
"""

# Pearl: soft white with a faint rainbow sheen toward its rim (from the view angle only: nothing moves).
const PEARL_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 iri = 0.5 + 0.5 * cos(6.2832 * (f * 1.1 + vec3(0.0, 0.33, 0.67)));
	ALBEDO = base * mix(vec3(1.0), mix(vec3(1.0), pow(iri, vec3(2.2)) * 1.4, 0.3), smoothstep(0.15, 0.95, f));
	ROUGHNESS = 0.22;
	SPECULAR = 0.65;
}
"""

# Velvet: deep colour that brightens toward its silhouette (the pile catching the light), no gloss.
const VELVET_SHADER := """
shader_type spatial;
render_mode diffuse_lambert_wrap;
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = min(base * (0.75 + 1.1 * f * f), vec3(1.0));
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
"""
