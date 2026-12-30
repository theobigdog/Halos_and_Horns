# Courts for the net games (Dec 25), "building" kinds, structures you can't be: tennis, badminton, pickleball, each as a whole
# court with its net and as the net on its own feet; a table tennis table, and its little net alone.
# As volley_net.gd has it: the net runs along x, its middle over the origin, the court along z; a piece's "size" is a scale on
# each axis and nothing is stretched by it, whoever scales the node gets one made again at that size (Fitted), its box the unit's
# times the scale, with the same mesh in the net, posts as thick and lines as wide as ever. x: how wide it is, y: how high the net
# hangs, z: how long the court (a net on its own: its feet; the table: its top) is.
# The measures are the real rules' (RULES): courts to the outside of their lines, nets lower in the middle than at the posts.
# Only the run-off round a court is less than a tournament's, or it would fill a small map.
# A floor is one slab with a slope all round, its lines drawn by the floor's own shader (nothing lies on it that could flicker).
# A ball meets the net's true lines (hoop_play.gd, meta "hoop"), a body a thin solid, a throw and the camera go through.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
const MS = preload("res://scripts/medieval_shapes.gd")
const Play = preload("res://scripts/hoop_play.gd")

const KINDS := {
	"tennis_court": "Tennis court", "tennis_net": "Tennis net (on its own feet)",
	"badminton_court": "Badminton court", "badminton_net": "Badminton net (on its own feet)",
	"pickle_court": "Pickleball court", "pickle_net": "Pickleball net (on its own feet)",
	"pong_table": "Table tennis table", "pong_net": "Table tennis net (for any table)",
}
const LOOKS := {
	"tennis_court": ["Hard court, blue and green", "Hard court, green and red", "Clay", "Grass"],
	"tennis_net": ["Green posts", "Black posts", "White posts"],
	"badminton_court": ["Green mat", "Blue mat, gray surround", "Maple floor"],
	"badminton_net": ["Blue stands", "Black stands", "Yellow stands"],
	"pickle_court": ["Blue, green kitchen", "Purple, gray kitchen", "Green, terracotta kitchen"],
	"pickle_net": ["Black frame", "White frame", "Red frame"],
	"pong_table": ["Blue", "Green", "Concrete, for a park"],
	"pong_net": ["Blue posts", "Black posts"],
}
# (m) court: x, z to the outside of its lines. out: floor past them. mid, side: the net's top at its middle and its posts. deep: from
# there down. post: from the sideline out to a post. line: how wide the lines are. cell: the net's squares. marks: what the
# shader's lines need: half the singles court, the service line (from the net), the long doubles line (from the back).
const RULES := {
	"tennis": {"court": Vector2(10.97, 23.77), "out": Vector2(2.3, 3.2), "mid": 0.914, "side": 1.07, "deep": 0.0, "post": 0.914, "line": 0.05, "cell": 0.045, "marks": Vector3(4.115, 6.40, 0.0)},
	"badminton": {"court": Vector2(6.10, 13.40), "out": Vector2(1.25, 1.5), "mid": 1.524, "side": 1.55, "deep": 0.76, "post": 0.03, "line": 0.04, "cell": 0.02, "marks": Vector3(2.59, 1.98, 0.76)},
	"pickle": {"court": Vector2(6.10, 13.41), "out": Vector2(1.5, 2.1), "mid": 0.864, "side": 0.914, "deep": 0.76, "post": 0.305, "line": 0.05, "cell": 0.045, "marks": Vector3(0.0, 2.134, 0.0)},
}
const HIGH := 0.045       # a court's floor
const SLOPE := 0.18       # how wide the slope at its edge is
const SUNK := 0.05
const HEAD := {"tennis": 0.05, "badminton": 0.03, "pickle": 0.045}    # how far a post stands over the net
const FEET := {"tennis": Vector2(0.1, 0.62), "badminton": Vector2(0.33, 0.29), "pickle": Vector2(0.045, 0.46)}   # past the post's middle: x out, z fore and aft
const TABLE := Vector3(1.525, 0.76, 2.74)
const PONG_NET := 0.1525  # high, and as far out past the table's sides
const KEPT := 24

const WHITE := Color(0.95, 0.95, 0.93, 0.35)
const STEEL := Color(0.7, 0.71, 0.73, 0.25)
const BLACK := Color(0.09, 0.09, 0.1, 0.4)

static var _cache := {}
static var _sized := []
static var _mats := {}
static var _shaders := {}


class Fitted extends Node3D:
	@export var kind := ""
	@export var look := 0
	@export var made_at := Vector3.ONE

	func _init() -> void:
		set_notify_local_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and kind != "" and not scale.is_equal_approx(made_at):
			load("res://scripts/net_courts.gd").fit(self)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func sport(kind: String) -> String:
	return kind.get_slice("_", 0)


static func is_court(kind: String) -> bool:
	return kind.ends_with("_court")


static func floor_y(kind: String) -> float:
	return HIGH if is_court(kind) else 0.0


# Is this spot (x, z from the court's middle, in meters) on its flat floor? `s`: the piece's size.
static func on_floor(kind: String, at: Vector2, s := Vector3.ONE) -> bool:
	if not is_court(kind):
		return false
	var h: Vector2 = dims(kind, s)["half"]
	return absf(at.x) <= h.x and absf(at.y) <= h.y


# Every measure of a court or net at size `s`, in meters (the table's: _table()).
static func dims(kind: String, s := Vector3.ONE) -> Dictionary:
	var sp := sport(kind)
	var r: Dictionary = RULES[sp]
	var c: Vector2 = r["court"]
	var y := floor_y(kind)
	var top: float = y + float(r["side"]) + float(HEAD[sp])   # (size 1's own box, as high as its posts)
	var side := maxf(top * s.y - y - float(HEAD[sp]), 0.2)
	var f: float = side / float(r["side"])
	var d := {"f": f, "side": side, "mid": float(r["mid"]) * f, "slope": SLOPE, "foot": FEET[sp], "marks": r["marks"]}
	if is_court(kind):
		var full := (c * 0.5 + (r["out"] as Vector2) + Vector2.ONE * SLOPE) * Vector2(s.x, s.z)
		var slope := minf(SLOPE, minf(full.x, full.y) * 0.3)
		var half := full - Vector2.ONE * slope
		var g: Vector2 = half / (c * 0.5 + (r["out"] as Vector2))
		d["slope"] = slope
		d["half"] = half
		d["court"] = c * g
		d["marks"] = Vector3(r["marks"].x * g.x, r["marks"].y * g.y, r["marks"].z * g.y)
		d["px"] = c.x * g.x * 0.5 + minf(float(r["post"]) * clampf(g.x, 0.3, 1.25), (half.x - c.x * g.x * 0.5) * 0.7)
	else:
		var foot: Vector2 = FEET[sp]
		var px: float = c.x * 0.5 + float(r["post"])
		var now := maxf((px + foot.x) * s.x - foot.x, 0.3)
		d["px"] = now
		d["foot"] = Vector2(foot.x, maxf(foot.y * s.z, 0.12))
		d["court"] = Vector2((now - float(r["post"]) * clampf(now / px, 0.3, 1.25)) * 2.0, c.y)
		d["half"] = Vector2.ZERO
	# the net: tennis's reaches the floor and its posts, the others hang between theirs
	d["w"] = float(d["px"]) - (0.045 if sp == "tennis" else (0.03 if sp == "badminton" else 0.035))
	d["low"] = 0.012 if float(r["deep"]) == 0.0 else maxf(float(d["mid"]) - float(r["deep"]) * f, 0.03)
	return d


static func size(kind: String) -> Vector3:
	return _built(kind, 0)[2]


static func make(kind: String, look := 0) -> Node3D:
	var root := Fitted.new()
	root.name = "NetCourt"
	root.kind = kind
	root.look = clampi(look, 0, looks(kind).size() - 1)
	_fill(root, kind, root.look, Vector3.ONE)
	return root


static func fit(root: Fitted) -> void:
	var s := root.scale
	root.made_at = s
	for c in root.get_children():
		if c.has_meta(&"court_part"):
			root.remove_child(c)
			if root.is_inside_tree():
				c.queue_free()
			else:
				c.free()
	if root.has_meta(&"hoop"):
		root.remove_meta(&"hoop")
	if root.is_in_group(Play.GROUP):
		root.remove_from_group(Play.GROUP)
	if s.is_equal_approx(Vector3.ONE):
		_fill(root, root.kind, root.look, Vector3.ONE)
		return
	var real := Node3D.new()
	real.name = "Fit"
	real.set_meta(&"court_part", true)
	real.scale = Vector3.ONE / Vector3(maxf(s.x, 0.001), maxf(s.y, 0.001), maxf(s.z, 0.001))
	_fill(real, root.kind, root.look, s)
	root.add_child(real)


static func _fill(root: Node3D, kind: String, look: int, at: Vector3) -> void:
	var c: Array = _built(kind, look, at)
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.material_override = e[2]
		mi.set_meta(&"court_part", true)
		if str(e[0]) == "mesh":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("no_grime", true)
		elif FK.owns(e[0]):
			FK.dress(mi, e[0])
		else:
			mi.set_meta("clean", true)
		root.add_child(mi)
	var bodies := {}
	for part: String in ["Body", "Head"]:
		var body := StaticBody3D.new()
		body.name = part
		body.collision_layer = 1
		body.set_meta(&"court_part", true)
		root.add_child(body)
		bodies[part] = body
	for s: Array in c[1]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		(bodies["Head" if s.size() > 2 else "Body"] as StaticBody3D).add_child(cs)
	(bodies["Head"] as StaticBody3D).collision_layer = 2 | Play.NET_LAYER
	root.set_meta("hoop", c[3])
	root.add_to_group(Play.GROUP)


# The net's lines, for a ball: a plate (as high as the net's middle) and a rounded bar along each half of its top.
static func _lines(w: float, low: float, mid: float, side: float) -> Dictionary:
	var c := Vector3(0, (low + mid) * 0.5, 0)
	var half := Vector2(w, (mid - low) * 0.5)
	return {"sheet": [c, Vector3.RIGHT, Vector3.UP, Vector2(w, maxf(half.y - 0.01, 0.01)), 0.012],
			"bars": [[Vector3(-w, side - 0.02, 0), Vector3(0, mid - 0.02, 0), 0.02], [Vector3(0, mid - 0.02, 0), Vector3(w, side - 0.02, 0), 0.02]],
			"ring": c, "near": w + 0.8 + maxf(half.length() - w - 0.05, 0.0), "net": half.y, "wide": w, "front": 0.05}


# ---------------------------------------------------------------- the materials

# (fx_warmup.gd draws each once: every floor is one shader, and so is every net)
static func materials() -> Array:
	return [_net_material("tennis"), _floor_material("tennis_court", 0, {}), _floor_material("pong_table", 0, {})]


static func _shader(name: String, code: String) -> Shader:
	if not _shaders.has(name):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[name] = sh
	return _shaders[name]


static func _net_material(sp: String) -> Material:
	var key := "net " + sp
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader("net", NET_SHADER)
		m.set_shader_parameter("cell", 0.02 if sp == "pong" else float(RULES[sp]["cell"]))
		m.set_shader_parameter("cord", {"tennis": 0.0034, "badminton": 0.0012, "pickle": 0.003, "pong": 0.0014}[sp])
		m.set_shader_parameter("col", {"tennis": Color(0.07, 0.07, 0.075), "badminton": Color(0.3, 0.17, 0.11), "pickle": Color(0.07, 0.07, 0.075), "pong": Color(0.1, 0.13, 0.2)}[sp])
		_mats[key] = m
	return _mats[key]


# what a floor is made of (SHADER's `stuff`): 0 acrylic, 1 clay, 2 grass, 3 vinyl mat, 4 maple, 5 the table's top, 6 concrete
# [stuff, court, surround, the kitchen or another part, its lines]
const PAINT := {
	"tennis_court": [[0, Color("2c5c9c"), Color("3c7a50"), Color("2c5c9c"), Color("f1f1ec")], [0, Color("33704a"), Color("9a4534"), Color("33704a"), Color("f1f1ec")],
			[1, Color("b8593a"), Color("ad5034"), Color("b8593a"), Color("f0e9e0")], [2, Color("5b8f3a"), Color("4b7d34"), Color("5b8f3a"), Color("eef0e8")]],
	"badminton_court": [[3, Color("2a7a50"), Color("22684a"), Color("2a7a50"), Color("f4f4f0")], [3, Color("2a5fa4"), Color("7e858c"), Color("2a5fa4"), Color("f4f4f0")],
			[4, Color("d9aa6c"), Color("d2a164"), Color("d9aa6c"), Color("f4f4f0")]],
	"pickle_court": [[0, Color("2f66a8"), Color("55606a"), Color("4d9a5a"), Color("f1f1ec")], [0, Color("5b4690"), Color("8d9298"), Color("a9adb2"), Color("f1f1ec")],
			[0, Color("3d7a52"), Color("35604a"), Color("b4643f"), Color("f1f1ec")]],
	"pong_table": [[5, Color("1d4a86"), Color("1d4a86"), Color("1d4a86"), Color("f3f3f0")], [5, Color("1f6146"), Color("1f6146"), Color("1f6146"), Color("f3f3f0")],
			[6, Color("7d8f86"), Color("7d8f86"), Color("7d8f86"), Color("efefe9")]],
}


static func _floor_material(kind: String, look: int, d: Dictionary) -> Material:
	var own := not d.is_empty()
	var key := "%s%d" % [kind, look]
	if not own and _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = _shader("court", COURT_SHADER)
	var paint: Array = PAINT[kind][look]
	m.set_shader_parameter("stuff", paint[0])
	for i in 4:
		m.set_shader_parameter(["inside", "around", "kitchen", "line_col"][i], paint[i + 1])
	var sp := sport(kind)
	m.set_shader_parameter("game", ["tennis", "badminton", "pickle", "pong"].find(sp))
	if sp == "pong":
		m.set_shader_parameter("line_w", 0.02)
		m.set_shader_parameter("court", d["half"] if own else Vector2(TABLE.x, TABLE.z) * 0.5)
	else:
		var q: Dictionary = d if own else dims(kind)
		m.set_shader_parameter("line_w", RULES[sp]["line"])
		m.set_shader_parameter("court", (q["court"] as Vector2) * 0.5)
		m.set_shader_parameter("marks", q["marks"])
	if not own:
		_mats[key] = m
	return m


# ---------------------------------------------------------------- putting one together

# [[bucket, mesh, material], ...], [[shape, transform, head?], ...], size, the ball's lines
static func _built(kind: String, look: int, s := Vector3.ONE) -> Array:
	var unit := s.is_equal_approx(Vector3.ONE)
	var key := "%s%d" % [kind, look] if unit else "%s%d %.4f %.4f %.4f" % [kind, look, s.x, s.y, s.z]
	if _cache.has(key):
		return _cache[key]
	var k := {}
	var shapes := []
	var sp := sport(kind)
	var fl: Mesh = null
	var paint: Material = null
	var lines := {}
	if sp == "pong":
		var t := _pong(k, shapes, kind, look, s)
		fl = t["floor"]
		lines = t["lines"]
		if fl != null:
			paint = _floor_material(kind, look, {} if unit else t)
	else:
		var d := dims(kind, s)
		var y := floor_y(kind)
		_net(k, shapes, sp, d, y)
		for sx: float in [-1.0, 1.0]:
			match sp:
				"tennis": _tennis_post(k, shapes, kind, look, sx, y, d)
				"badminton": _badminton_post(k, shapes, look, sx, y, d, is_court(kind))
				_: _pickle_post(k, shapes, kind, look, sx, y, d)
		if kind == "pickle_net":
			_pickle_frame(k, shapes, look, d)
		if is_court(kind):
			fl = _floor_mesh(d)
			paint = _floor_material(kind, look, {} if unit else d)
			_floor_shape(shapes, d)
		lines = _lines(d["w"], y + float(d["low"]), y + float(d["mid"]), y + float(d["side"]))
	var meshes := []
	var names := k.keys()
	names.sort()
	var box := AABB()
	for b: String in names:
		var mesh := CP._end(k[b], true)
		if mesh.get_surface_count() == 0:
			continue
		box = mesh.get_aabb() if meshes.is_empty() else box.merge(mesh.get_aabb())
		meshes.append([b, mesh, _net_material(sp) if b == "mesh" else load("res://scripts/firepit.gd").material(b)])
	if fl != null:
		box = box.merge(fl.get_aabb())
		meshes.append(["floor", fl, paint])
	_cache[key] = [meshes, shapes, Vector3(maxf(-box.position.x, box.end.x) * 2.0, box.end.y, maxf(-box.position.z, box.end.z) * 2.0), lines]
	if not unit:
		_sized.append(key)
		if _sized.size() > KEPT:
			_cache.erase(_sized.pop_front())
	return _cache[key]


static func _s(k: Dictionary, b: String) -> SurfaceTool:
	return FK.s(k, b)


static func _solid(shapes: Array, c: Vector3, s: Vector3, bas := Basis()) -> void:
	var bs := BoxShape3D.new()
	bs.size = s
	shapes.append([bs, Transform3D(bas, c)])


static func _drum(shapes: Array, c: Vector3, r: float, h: float) -> void:
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = h
	shapes.append([cy, Transform3D(Basis(), c)])


static func _rod(k: Dictionary, b: String, pts: Array, r: float, col: Color, n := 8, seed := 0.3) -> void:
	var radii := []
	for i in pts.size():
		radii.append(r)
	var up := Vector3.UP if absf(((pts[-1] as Vector3) - (pts[0] as Vector3)).normalized().y) < 0.9 else Vector3.RIGHT
	FK.sweep(_s(k, b), pts, radii, col, n, seed, up, true)


# A soft-edged bar from a to b, `w` across (along `side`) and `t` thick.
static func _bar(k: Dictionary, b: String, p: Vector3, q: Vector3, w: float, t: float, col: Color, side := Vector3.BACK, r := 0.004, seed := 0.4) -> void:
	var along := (q - p).normalized()
	var sd := (side - along * side.dot(along)).normalized()
	FK.chunk(_s(k, b), (p + q) * 0.5, Vector3(w, p.distance_to(q), t), r, col, Basis(sd, along, sd.cross(along)), seed, 2)


# ---------------------------------------------------------------- a net

static func _net(k: Dictionary, shapes: Array, sp: String, d: Dictionary, y: float) -> void:
	var w: float = d["w"]
	var px: float = d["px"]
	var low: float = y + float(d["low"])
	var mid: float = y + float(d["mid"])
	# (how high its top is at the tape's own end: on the line from the post's height to the middle's)
	var side: float = y + float(d["side"])
	var tape_h: float = {"tennis": 0.055, "badminton": 0.0375, "pickle": 0.05}[sp]
	_sheet(k, w, low, mid, side, tape_h * 0.5)
	for sx: float in [-1.0, 1.0]:
		# the band folded over the cable, in two lengths that meet under the strap
		_bar(k, "x_cloth", Vector3(0, mid - tape_h * 0.5, 0), Vector3(sx * w, side - tape_h * 0.5, 0), tape_h, 0.014 if sp != "badminton" else 0.009, WHITE, Vector3.UP, 0.004, 0.3 + sx * 0.1)
		# a hem up each end
		var hem := Color(0.12, 0.12, 0.13, 0.3) if sp != "badminton" else WHITE
		FK.chunk(_s(k, "x_cloth"), Vector3(sx * (w - 0.012), (low + side - tape_h) * 0.5, 0), Vector3(0.026, side - tape_h - low + 0.004, 0.008), 0.003, hem, Basis(), 0.6, 2)
		# the cable on to the post, and the cords that lace the end to it
		_rod(k, "x_steel", [Vector3(sx * (w - 0.01), side - tape_h * 0.5, 0), Vector3(sx * px, side - tape_h * 0.5, 0)], 0.0035, STEEL, 6)
		for i in 4:
			var ly := lerpf(low + 0.03, side - tape_h - 0.03, i / 3.0)
			_rod(k, "x_rope", [Vector3(sx * (w - 0.012), ly, 0), Vector3(sx * px, ly + 0.01, 0)], 0.0028, Color(0.86, 0.85, 0.8, 0.2), 5)
		# solid: thin, its top a ridge so nobody comes to stand on the tape
		var pts := PackedVector3Array()
		for e: Array in [[0.0, mid], [sx * w, side]]:
			for z: float in [-0.025, 0.025]:
				pts.append(Vector3(e[0], low, z))
				pts.append(Vector3(e[0], e[1] - 0.05, z))
			pts.append(Vector3(e[0], e[1], 0))
		var cv := ConvexPolygonShape3D.new()
		cv.points = pts
		shapes.append([cv, Transform3D(), true])
	# the hem along the foot
	FK.chunk(_s(k, "x_cloth"), Vector3(0, low + 0.008, 0), Vector3(w * 2.0 - 0.05, 0.016, 0.007), 0.003, Color(0.12, 0.12, 0.13, 0.3) if sp != "badminton" else WHITE, Basis(), 0.5, 2)
	if sp == "tennis":   # the strap that holds the middle down: over the band, a buckle, a ring in the floor
		FK.chunk(_s(k, "x_cloth"), Vector3(0, (low + mid) * 0.5 + 0.002, 0), Vector3(0.05, mid - low + 0.008, 0.022), 0.004, WHITE, Basis(), 0.71, 2)
		FK.chunk(_s(k, "x_steel"), Vector3(0, low + 0.14 * float(d["f"]), 0), Vector3(0.062, 0.034, 0.03), 0.005, STEEL, Basis(), 0.5, 2)
		FK.chunk(_s(k, "x_steel"), Vector3(0, y + 0.006, 0), Vector3(0.07, 0.016, 0.05), 0.005, STEEL.darkened(0.2), Basis(), 0.55, 2)


# The mesh: one see-through sheet in two halves, its uv in metres from the middle and from the floor.
static func _sheet(k: Dictionary, w: float, low: float, mid: float, side: float, under: float) -> void:
	var st := _s(k, "mesh")
	FK.grp(st)
	for sx: float in [-1.0, 1.0]:
		var a := Vector2(0, mid - under)
		var b := Vector2(sx * (w - 0.01), side - under)
		var c := Vector2(b.x, low + 0.004)
		var e := Vector2(0, low + 0.004)
		for p: Vector2 in ([a, b, c, a, c, e] if sx > 0.0 else [b, a, e, b, e, c]):
			st.set_color(Color.WHITE)
			st.set_uv(p)
			st.add_vertex(Vector3(p.x, p.y, 0))


# ---------------------------------------------------------------- the posts

static func _wheel(k: Dictionary, c: Vector3, axle: Vector3, r: float, wide: float, hub := STEEL) -> void:
	var xf := Transform3D(MS._to(axle), c - axle * wide * 0.5)
	MS._turn(_s(k, "x_plastic"), xf, [[r * 0.6, 0.0, Color(0.1, 0.1, 0.105, 0.2)], [r * 0.93, 0.0], [r, wide * 0.18], [r, wide * 0.82], [r * 0.93, wide], [r * 0.6, wide]], 28, 0.4)
	MS._turn(_s(k, "x_steel"), xf, [[0.0, wide * 0.1, hub], [r * 0.62, wide * 0.1], [r * 0.62, wide * 0.9], [0.0, wide * 0.9]], 20, 0.45)


# A stout round post with a cap, a winder with its crank on the outside; in a sleeve in the court, or on a long steel foot.
static func _tennis_post(k: Dictionary, shapes: Array, kind: String, look: int, sx: float, y: float, d: Dictionary) -> void:
	var c := Vector3(sx * float(d["px"]), y, 0)
	var top: float = float(d["side"]) + float(HEAD["tennis"])
	var col: Color = [Color(0.08, 0.27, 0.17, 0.4), Color(0.08, 0.27, 0.17, 0.4), Color(0.1, 0.24, 0.17, 0.4), Color(0.08, 0.27, 0.17, 0.4)][look] if is_court(kind) \
			else [Color(0.08, 0.27, 0.17, 0.4), BLACK, Color(0.88, 0.88, 0.86, 0.4)][look]
	var out := Vector3(sx, 0, 0)
	var foot := 0.0
	if is_court(kind):
		MS._turn(_s(k, "x_steel"), MS._at(c), [[0.0, -0.01, STEEL], [0.085, -0.01], [0.085, 0.004], [0.08, 0.01], [0.046, 0.012], [0.0, 0.012]], 32, 0.3)
	else:
		var fz: float = (d["foot"] as Vector2).y
		foot = 0.05
		FK.chunk(_s(k, "x_paint"), c + Vector3(0, 0.03, 0), Vector3(0.2, 0.05, fz * 2.0 - 0.06), 0.008, col, Basis(), 0.33, 3)
		for sz: float in [-1.0, 1.0]:
			FK.chunk(_s(k, "x_plastic"), c + Vector3(0, 0.03, sz * (fz - 0.03)), Vector3(0.2, 0.06, 0.06), 0.012, Color(0.1, 0.1, 0.1, 0.25), Basis(), 0.5, 3)
			var reach := minf(fz * 0.62, 0.42)
			_bar(k, "x_paint", c + Vector3(0, 0.05, sz * reach), c + Vector3(0, minf(top * 0.45, 0.46), sz * 0.03), 0.045, 0.012, col, Vector3.RIGHT, 0.004, 0.6)
			MS._turn(_s(k, "x_steel"), MS._at(c + Vector3(0, 0.054, sz * (reach + 0.07))), [[0.0, 0.0, STEEL], [0.016, 0.0], [0.016, 0.008], [0.0, 0.012]], 12, 0.4)
		_solid(shapes, c + Vector3(0, 0.03, 0), Vector3(0.2, 0.06, fz * 2.0))
	MS._turn(_s(k, "x_paint"), MS._at(c), [[0.0, foot - 0.01, col], [0.038, foot - 0.01], [0.038, top - 0.03], [0.0, top - 0.03]], 24, 0.35)
	MS._turn(_s(k, "x_plastic"), MS._at(c + Vector3(0, top - 0.034, 0)), [[0.034, -0.03, Color(0.1, 0.1, 0.105, 0.3)], [0.042, -0.028], [0.042, 0.02], [0.035, 0.031], [0.0, 0.034]], 24, 0.6)
	_drum(shapes, c + Vector3(0, top * 0.5, 0), 0.042, top)
	var f: float = d["f"]
	var side: float = d["side"]
	# the pulley the cable runs over, on the net's side
	MS._turn(_s(k, "x_steel"), Transform3D(MS._to(Vector3.BACK), c + Vector3(0, side - 0.028, -0.014) - out * 0.012), [[0.0, 0.0, STEEL], [0.042, 0.0], [0.044, 0.004], [0.038, 0.01], [0.038, 0.018], [0.044, 0.024], [0.042, 0.028], [0.0, 0.028]], 24, 0.5)
	if f < 0.55:
		return
	var wy := side - 0.3
	FK.chunk(_s(k, "x_paint"), c + Vector3(0, wy, 0) + out * 0.058, Vector3(0.05, 0.12, 0.06), 0.008, BLACK, Basis(), 0.5, 3)
	MS._turn(_s(k, "x_steel"), Transform3D(MS._to(Vector3.BACK), c + Vector3(0, wy + 0.01, 0.028) + out * 0.06), [[0.0, 0.0, STEEL], [0.026, 0.0], [0.026, 0.012], [0.0, 0.012]], 18, 0.4)
	_rod(k, "x_steel", [c + Vector3(0, side - 0.05, 0) + out * 0.04, c + Vector3(0, wy + 0.05, 0) + out * 0.058], 0.0035, STEEL, 6)
	_rod(k, "x_steel", [c + Vector3(0, wy + 0.01, 0.035) + out * 0.06, c + Vector3(0, wy + 0.01, 0.06) + out * 0.06, c + Vector3(0, wy - 0.004, 0.068) + out * 0.06, c + Vector3(0, wy - 0.11, 0.068) + out * 0.06], 0.006, STEEL, 8)
	_rod(k, "x_plastic", [c + Vector3(0, wy - 0.11, 0.062) + out * 0.06, c + Vector3(0, wy - 0.11, 0.13) + out * 0.06], 0.012, Color(0.1, 0.1, 0.1, 0.3), 10)
	for hy: float in [0.15, 0.4, 0.65]:   # (the eyes the lacing goes to)
		MS._ring(k, c + Vector3(0, side * hy, 0) - out * 0.045, 0.009, 0.0025, Basis(Vector3.RIGHT, PI * 0.5), "", 10)


# A slim post on a weighted base that stands outside the court on two wheels, a brace from it.
static func _badminton_post(k: Dictionary, shapes: Array, look: int, sx: float, y: float, d: Dictionary, on_court: bool) -> void:
	var c := Vector3(sx * float(d["px"]), y, 0)
	var top: float = float(d["side"]) + float(HEAD["badminton"])
	var col: Color = [Color(0.09, 0.2, 0.3, 0.4), Color(0.12, 0.13, 0.15, 0.4), Color(0.1, 0.24, 0.5, 0.4)][look] if on_court else [Color(0.1, 0.24, 0.5, 0.4), BLACK, Color(0.92, 0.7, 0.08, 0.4)][look]
	var foot: Vector2 = d["foot"]
	var out := Vector3(sx, 0, 0)
	# the plate the post stands on, the box of weights out behind it
	FK.chunk(_s(k, "x_paint"), c + out * (foot.x * 0.5 - 0.02) + Vector3(0, 0.02, 0), Vector3(foot.x + 0.04, 0.03, foot.y * 1.5), 0.006, col, Basis(), 0.3, 3)
	var bx := out * (foot.x * 0.62)
	FK.chunk(_s(k, "x_paint"), c + bx + Vector3(0, 0.125, 0), Vector3(foot.x * 0.62, 0.18, foot.y * 1.5), 0.018, col, Basis(), 0.36, 4)
	FK.chunk(_s(k, "x_steel"), c + bx + Vector3(0, 0.218, 0), Vector3(foot.x * 0.5, 0.012, foot.y * 1.2), 0.004, STEEL.darkened(0.15), Basis(), 0.42, 2)
	_rod(k, "x_plastic", [c + bx + Vector3(0, 0.216, -0.06), c + bx + Vector3(0, 0.25, -0.05), c + bx + Vector3(0, 0.25, 0.05), c + bx + Vector3(0, 0.216, 0.06)], 0.009, Color(0.1, 0.1, 0.1, 0.3), 8)
	for sz: float in [-1.0, 1.0]:
		_wheel(k, c + out * (foot.x - 0.06) + Vector3(0, 0.06, sz * (foot.y * 0.75 + 0.022)), Vector3(0, 0, sz), 0.06, 0.035)
		MS._turn(_s(k, "x_plastic"), MS._at(c + Vector3(0, 0, sz * foot.y * 0.62) + out * 0.02), [[0.0, 0.0, Color(0.1, 0.1, 0.1, 0.2)], [0.02, 0.0], [0.018, 0.008], [0.0, 0.008]], 14)
	_solid(shapes, c + bx + Vector3(0, 0.11, 0), Vector3(foot.x * 0.66, 0.22, foot.y * 1.56))
	# the post, square, a slider with a knob at the net's height, a cap with the cord's notch
	MS._turn(_s(k, "x_paint"), MS._at(c), [[0.0, 0.03, col], [0.021, 0.03], [0.021, top * 0.55], [0.0, top * 0.55]], 20, 0.35)
	MS._turn(_s(k, "x_steel"), MS._at(c), [[0.0, top * 0.55 - 0.002, STEEL], [0.0165, top * 0.55 - 0.002], [0.0165, top - 0.02], [0.0, top - 0.02]], 20, 0.35)
	MS._turn(_s(k, "x_plastic"), MS._at(c + Vector3(0, top * 0.55 - 0.05, 0)), [[0.02, 0.0, Color(0.1, 0.1, 0.105, 0.3)], [0.028, 0.004], [0.028, 0.06], [0.018, 0.066]], 20, 0.5)
	MS._turn(_s(k, "x_plastic"), Transform3D(MS._to(out), c + Vector3(0, top * 0.55 - 0.02, 0) + out * 0.026), [[0.0, 0.0, Color(0.1, 0.1, 0.105, 0.3)], [0.008, 0.0], [0.008, 0.012], [0.02, 0.014], [0.02, 0.026], [0.0, 0.028]], 14, 0.5)
	MS._turn(_s(k, "x_plastic"), MS._at(c + Vector3(0, top - 0.024, 0)), [[0.016, -0.02, Color(0.1, 0.1, 0.105, 0.3)], [0.021, -0.018], [0.021, 0.012], [0.013, 0.022], [0.0, 0.024]], 18, 0.6)
	_drum(shapes, c + Vector3(0, top * 0.5, 0), 0.026, top)
	# the brace down to the weights
	if top > 0.6:
		_bar(k, "x_paint", c + Vector3(0, minf(0.62, top * 0.5), 0), c + bx + Vector3(0, 0.21, 0), 0.03, 0.01, col, Vector3.BACK, 0.003, 0.65)


# In a court: a round post in a sleeve. On its own: the upright of the frame, on a foot fore and aft.
static func _pickle_post(k: Dictionary, shapes: Array, kind: String, look: int, sx: float, y: float, d: Dictionary) -> void:
	var c := Vector3(sx * float(d["px"]), y, 0)
	var top: float = float(d["side"]) + float(HEAD["pickle"])
	var side: float = d["side"]
	var col: Color = BLACK if is_court(kind) else [BLACK, Color(0.88, 0.88, 0.86, 0.4), Color(0.7, 0.1, 0.08, 0.4)][look]
	var out := Vector3(sx, 0, 0)
	var r := 0.036 if is_court(kind) else 0.024
	if is_court(kind):
		MS._turn(_s(k, "x_steel"), MS._at(c), [[0.0, -0.01, STEEL], [0.08, -0.01], [0.08, 0.004], [0.075, 0.01], [0.04, 0.012], [0.0, 0.012]], 32, 0.3)
	else:
		_foot(k, shapes, c, (d["foot"] as Vector2).y, col)
	MS._turn(_s(k, "x_paint"), MS._at(c), [[0.0, 0.0 if is_court(kind) else 0.03, col], [r, 0.0 if is_court(kind) else 0.03], [r, top - 0.02], [0.0, top - 0.02]], 22, 0.35)
	MS._turn(_s(k, "x_plastic"), MS._at(c + Vector3(0, top - 0.026, 0)), [[r - 0.004, -0.022, Color(0.1, 0.1, 0.105, 0.3)], [r + 0.004, -0.02], [r + 0.004, 0.014], [r - 0.002, 0.023], [0.0, 0.026]], 22, 0.6)
	_drum(shapes, c + Vector3(0, top * 0.5, 0), r + 0.004, top)
	# the ratchet that draws the cable tight, its strap
	if float(d["f"]) > 0.5 and is_court(kind):
		var ry := side - 0.19
		FK.chunk(_s(k, "x_steel"), c + Vector3(0, ry, 0) + out * (r - 0.004), Vector3(0.012, 0.09, 0.05), 0.004, STEEL, Basis(), 0.5, 2)
		FK.chunk(_s(k, "x_cloth"), c + Vector3(0, ry + 0.09, 0) + out * (r + 0.001), Vector3(0.004, 0.11, 0.025), 0.0015, Color(0.85, 0.5, 0.05, 0.3), Basis(), 0.6, 2)
		_rod(k, "x_steel", [c + Vector3(0, ry + 0.02, -0.03) + out * (r + 0.008), c + Vector3(0, ry + 0.02, 0.03) + out * (r + 0.008)], 0.009, STEEL, 10)


# A bent tube foot, a rubber cap at each end.
static func _foot(k: Dictionary, shapes: Array, c: Vector3, fz: float, col: Color) -> void:
	_rod(k, "x_paint", [c + Vector3(0, 0.024, -(fz - 0.03)), c + Vector3(0, 0.03, -fz * 0.5), c + Vector3(0, 0.036, 0), c + Vector3(0, 0.03, fz * 0.5), c + Vector3(0, 0.024, fz - 0.03)], 0.02, col, 14)
	for sz: float in [-1.0, 1.0]:
		_rod(k, "x_plastic", [c + Vector3(0, 0.0245, sz * (fz - 0.075)), c + Vector3(0, 0.0245, sz * (fz - 0.008))], 0.0243, Color(0.1, 0.1, 0.1, 0.2), 14)
	_solid(shapes, c + Vector3(0, 0.025, 0), Vector3(0.045, 0.05, fz * 2.0))


# The rest of the portable one: a rail along the floor in jointed lengths, a third foot in the middle, an upright under the band.
static func _pickle_frame(k: Dictionary, shapes: Array, look: int, d: Dictionary) -> void:
	var col: Color = [BLACK, Color(0.88, 0.88, 0.86, 0.4), Color(0.7, 0.1, 0.08, 0.4)][look]
	var px: float = d["px"]
	_foot(k, shapes, Vector3.ZERO, (d["foot"] as Vector2).y * 0.72, col)
	for sx: float in [-1.0, 1.0]:
		_rod(k, "x_paint", [Vector3(0, 0.06, 0), Vector3(sx * px, 0.06, 0)], 0.018, col, 14)
		for e: float in [0.02, 0.34, 0.67, 0.985]:
			var at := Vector3(sx * px * e, 0.06, 0)
			_rod(k, "x_plastic", [at - Vector3(0.035, 0, 0), at + Vector3(0.035, 0, 0)], 0.0225, Color(0.1, 0.1, 0.1, 0.3), 14)
			MS._turn(_s(k, "x_steel"), MS._at(at + Vector3(0, 0.02, 0)), [[0.006, 0.0, STEEL], [0.006, 0.004], [0.0, 0.006]], 10)
	_solid(shapes, Vector3(0, 0.055, 0), Vector3(px * 2.0, 0.045, 0.045))
	var mid: float = d["mid"]
	_rod(k, "x_paint", [Vector3(0, 0.06, -0.022), Vector3(0, mid - 0.06, -0.022)], 0.011, col, 12)
	FK.chunk(_s(k, "x_plastic"), Vector3(0, mid - 0.05, -0.016), Vector3(0.05, 0.06, 0.018), 0.005, Color(0.1, 0.1, 0.1, 0.3), Basis(), 0.6, 2)


# ---------------------------------------------------------------- table tennis

# The table (or only its net, on y = 0) at size s: {"floor": its top's playing face, "half", "lines"}.
static func _pong(k: Dictionary, shapes: Array, kind: String, look: int, s: Vector3) -> Dictionary:
	var full := kind == "pong_table"
	var y := 0.0
	var h := Vector2(TABLE.x, TABLE.z) * 0.5
	var nh := PONG_NET
	var out := PONG_NET
	if full:
		# (its box: the net's posts stand out past the sides; as high as the net's top)
		h.x = maxf((h.x + out) * s.x - out, 0.2)
		h.y = maxf(h.y * s.z, 0.25)
		y = maxf((TABLE.y + PONG_NET + 0.006) * s.y - PONG_NET - 0.006, 0.15)
	else:
		h.x = maxf((h.x + out) * s.x - out, 0.05)
		nh = maxf((PONG_NET + 0.006) * s.y - 0.006, 0.05)
	var hard := full and look == 2   # (concrete: a plate of steel for a net, nothing for the weather to take)
	if hard:
		out = 0.0
	var w := h.x + out - 0.012 if not hard else h.x - 0.03
	var post: Color = [Color(0.1, 0.25, 0.55, 0.4), BLACK, STEEL][look] if full else [Color(0.1, 0.25, 0.55, 0.4), BLACK][look]
	if hard:
		FK.chunk(_s(k, "x_steel"), Vector3(0, y + nh * 0.5 + 0.012, 0), Vector3(w * 2.0, nh - 0.024, 0.008), 0.003, STEEL, Basis(), 0.4, 2)
		var holes := maxi(int(w * 2.0 / 0.3), 1)
		for i in holes + 1:   # (feet bolted down)
			var x := lerpf(-w + 0.06, w - 0.06, float(i) / holes)
			FK.chunk(_s(k, "x_steel"), Vector3(x, y + 0.006, 0), Vector3(0.05, 0.012, 0.075), 0.003, STEEL.darkened(0.1), Basis(), 0.5, 2)
			FK.chunk(_s(k, "x_steel"), Vector3(x, y + 0.03, 0), Vector3(0.03, 0.05, 0.02), 0.003, STEEL.darkened(0.1), Basis(), 0.5, 2)
			for sz: float in [-1.0, 1.0]:
				MS._turn(_s(k, "x_steel"), MS._at(Vector3(x, y + 0.012, sz * 0.026)), [[0.0085, 0.0, STEEL], [0.0085, 0.005], [0.0, 0.007]], 6)
		FK.chunk(_s(k, "x_steel"), Vector3(0, y + nh, 0), Vector3(w * 2.0, 0.012, 0.02), 0.005, STEEL, Basis(), 0.45, 3)
	else:
		_sheet(k, w, y + 0.006, y + nh, y + nh, 0.007)
		FK.chunk(_s(k, "x_cloth"), Vector3(0, y + nh - 0.0075, 0), Vector3(w * 2.0, 0.015, 0.0076), 0.0025, WHITE, Basis(), 0.3, 2)
		FK.chunk(_s(k, "x_cloth"), Vector3(0, y + 0.009, 0), Vector3(w * 2.0, 0.008, 0.0074), 0.0015, Color(0.12, 0.13, 0.2, 0.3), Basis(), 0.35, 2)
		for sx: float in [-1.0, 1.0]:
			var c := Vector3(sx * (h.x + out - 0.012), y, 0)
			_rod(k, "x_paint", [c + Vector3(0, 0.0, 0) if not full else c + Vector3(0, -0.02, 0), c + Vector3(0, nh + 0.001, 0)], 0.0062, post, 12)
			if full:   # an arm in to the clamp, its two jaws round the edge of the top, the screw under it
				var e := Vector3(sx * h.x, y, 0)
				_bar(k, "x_paint", c + Vector3(0, -0.018, 0), e + Vector3(sx * 0.012, -0.018, 0), 0.05, 0.012, post, Vector3.BACK, 0.004)
				FK.chunk(_s(k, "x_paint"), e + Vector3(sx * 0.016, -0.026, 0), Vector3(0.024, 0.066, 0.06), 0.005, post, Basis(), 0.5, 3)
				FK.chunk(_s(k, "x_paint"), e + Vector3(-sx * 0.02, 0.0045, 0), Vector3(0.06, 0.005, 0.056), 0.002, post, Basis(), 0.52, 2)
				FK.chunk(_s(k, "x_paint"), e + Vector3(-sx * 0.015, -0.055, 0), Vector3(0.055, 0.008, 0.056), 0.003, post, Basis(), 0.54, 2)
				MS._turn(_s(k, "x_steel"), MS._at(e + Vector3(-sx * 0.02, -0.095, 0)), [[0.0, 0.0, STEEL], [0.014, 0.0], [0.016, 0.004], [0.014, 0.012], [0.005, 0.014], [0.005, 0.05], [0.0, 0.05]], 16)
			else:      # a flat foot with rubber under it
				FK.chunk(_s(k, "x_paint"), c + Vector3(-sx * 0.024, 0.009, 0), Vector3(0.07, 0.009, 0.075), 0.003, post, Basis(), 0.5, 3)
				FK.chunk(_s(k, "x_plastic"), c + Vector3(-sx * 0.024, 0.0025, 0), Vector3(0.066, 0.005, 0.07), 0.002, Color(0.1, 0.1, 0.1, 0.2), Basis(), 0.5, 2)
				MS._turn(_s(k, "x_plastic"), MS._at(c + Vector3(0, nh * 0.55, 0)), [[0.006, 0.0, Color(0.1, 0.1, 0.1, 0.3)], [0.011, 0.002], [0.011, 0.02], [0.006, 0.022]], 14)
	var ridge := PackedVector3Array()
	for x: float in [-w, w]:
		for z: float in [-0.012, 0.012]:
			ridge.append(Vector3(x, y, z))
			ridge.append(Vector3(x, y + nh - 0.03, z))
		ridge.append(Vector3(x, y + nh, 0))
	var cv := ConvexPolygonShape3D.new()
	cv.points = ridge
	shapes.append([cv, Transform3D(), true])
	var lines := _lines(w, y + 0.004, y + nh, y + nh)
	if not full:
		return {"floor": null, "half": h, "lines": lines}
	return {"floor": (_park_table if hard else _hall_table).call(k, shapes, look, h, y), "half": h, "lines": lines}


# The playing face: flat, its uv unused (COURT_SHADER goes by where it is); the edge under it is `_hall_table`'s.
static func _face(h: Vector2, y: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	CP._quad(st, Vector3(-h.x, y, -h.y), Vector3(h.x, y, -h.y), Vector3(h.x, y, h.y), Vector3(-h.x, y, h.y), Color.WHITE, Vector3.UP)
	# (thicker than paint, down into the board under it: two faces a hair apart flicker from afar)
	var c := [Vector3(-h.x, y, -h.y), Vector3(h.x, y, -h.y), Vector3(h.x, y, h.y), Vector3(-h.x, y, h.y)]
	for i in 4:
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i + 1) % 4]
		CP._quad(st, a, b, b + Vector3.DOWN * 0.012, a + Vector3.DOWN * 0.012, Color.WHITE, Vector3(a.x + b.x, 0, a.z + b.z))
	CP._quad(st, c[0] + Vector3.DOWN * 0.012, c[1] + Vector3.DOWN * 0.012, c[2] + Vector3.DOWN * 0.012, c[3] + Vector3.DOWN * 0.012, Color.WHITE, Vector3.DOWN)
	return CP._end(st, false)


# Indoors: a board in two halves on a steel apron, each half on folding legs with wheels.
static func _hall_table(k: Dictionary, shapes: Array, look: int, h: Vector2, y: float) -> ArrayMesh:
	var t := 0.025
	var edge: Color = [Color(0.08, 0.2, 0.4, 0.35), Color(0.09, 0.27, 0.19, 0.35)][look]
	for sz: float in [-1.0, 1.0]:   # (the two boards, a hair's gap where they meet under the net)
		FK.chunk(_s(k, "x_plastic"), Vector3(0, y - t * 0.5 - 0.0023, sz * (h.y * 0.5 - 0.0008)), Vector3(h.x * 2.0 - 0.008, t - 0.0045, h.y - 0.0064), 0.002, edge, Basis(), 0.3 + sz * 0.05, 2)
	_solid(shapes, Vector3(0, y - 0.035, 0), Vector3(h.x * 2.0, 0.07, h.y * 2.0))
	var steel := Color(0.16, 0.17, 0.19, 0.4)
	var ax := h.x - 0.035
	for sz: float in [-1.0, 1.0]:
		var z0 := 0.02
		var z1 := h.y - 0.035
		# the apron, 5 cm of folded steel set in from the edge
		for sx: float in [-1.0, 1.0]:
			FK.chunk(_s(k, "x_paint"), Vector3(sx * ax, y - t - 0.026, sz * (z0 + z1) * 0.5), Vector3(0.022, 0.05, z1 - z0), 0.003, steel, Basis(), 0.4, 2)
		for z: float in [z0 + 0.011, z1 - 0.011]:
			FK.chunk(_s(k, "x_paint"), Vector3(0, y - t - 0.0265, sz * z), Vector3(ax * 2.0 - 0.024, 0.048, 0.02), 0.003, steel, Basis(), 0.45, 2)
		if h.y > 0.6:
			FK.chunk(_s(k, "x_paint"), Vector3(0, y - t - 0.022, sz * (z0 + z1) * 0.5), Vector3(ax * 2.0 - 0.024, 0.038, 0.02), 0.003, steel, Basis(), 0.45, 2)
		# the legs: a U of tube near the end, one near the net on wheels, a stay between them
		var ly := y - t - 0.05
		var lx := maxf(ax - 0.16, 0.06)
		var zo := h.y - minf(0.24, h.y * 0.25)
		var zi := minf(0.17, h.y * 0.2)
		for e: Array in [[zo, false], [zi, true]]:
			var z: float = sz * float(e[0])
			for sx: float in [-1.0, 1.0]:
				var foot := 0.05 if e[1] else 0.03
				FK.chunk(_s(k, "x_paint"), Vector3(sx * lx, (ly + foot) * 0.5 + 0.005, z), Vector3(0.04, ly - foot + 0.01, 0.04), 0.006, steel, Basis(), 0.5, 3)
				_solid(shapes, Vector3(sx * lx, ly * 0.5, z), Vector3(0.045, ly, 0.045))
				if e[1]:
					FK.chunk(_s(k, "x_paint"), Vector3(sx * lx, 0.09, z), Vector3(0.05, 0.05, 0.05), 0.008, steel, Basis(), 0.5, 3)
					for sw: float in [-1.0, 1.0]:
						_wheel(k, Vector3(sx * lx + sw * 0.022, 0.045, z), Vector3(sw, 0, 0), 0.045, 0.02)
				else:
					MS._turn(_s(k, "x_plastic"), MS._at(Vector3(sx * lx, 0.0, z)), [[0.0, 0.0, Color(0.1, 0.1, 0.1, 0.25)], [0.028, 0.0], [0.03, 0.008], [0.026, 0.02], [0.012, 0.024], [0.012, 0.04], [0.0, 0.04]], 20)
			if ly > 0.25:
				FK.chunk(_s(k, "x_paint"), Vector3(0, ly * (0.3 if e[1] else 0.42), z), Vector3(lx * 2.0 - 0.036, 0.03, 0.03), 0.005, steel, Basis(), 0.55, 2)
		if ly > 0.35 and zo - zi > 0.3:
			for sx: float in [-1.0, 1.0]:
				_bar(k, "x_steel", Vector3(sx * (lx - 0.026), ly * 0.42, sz * zo), Vector3(sx * (lx - 0.026), ly - 0.01, sz * (zo - minf(0.32, (zo - zi) * 0.6))), 0.02, 0.006, STEEL, Vector3.FORWARD, 0.002)
	return _face(h, y)


# In a park: a thick slab with eased edges on two solid feet.
static func _park_table(k: Dictionary, shapes: Array, _look: int, h: Vector2, y: float) -> ArrayMesh:
	var t := minf(0.09, y * 0.3)
	var col := Color(0.6, 0.605, 0.6)
	FK.chunk(_s(k, "p_paver"), Vector3(0, y - t * 0.5 - 0.0045, 0), Vector3(h.x * 2.0, t, h.y * 2.0), 0.012, col, Basis(), 0.3, 3)
	_solid(shapes, Vector3(0, y - t * 0.5, 0), Vector3(h.x * 2.0, t, h.y * 2.0))
	for sz: float in [-1.0, 1.0]:
		var z := sz * h.y * 0.55
		var leg := y - t
		FK.chunk(_s(k, "p_paver"), Vector3(0, leg * 0.5 + 0.02, z), Vector3(h.x * 1.15, leg - 0.03, 0.17), 0.02, col.darkened(0.05), Basis(), 0.5 + sz * 0.1, 3)
		FK.chunk(_s(k, "p_paver"), Vector3(0, 0.035, z), Vector3(h.x * 1.35, 0.07, 0.34), 0.02, col.darkened(0.09), Basis(), 0.6 + sz * 0.1, 3)
		FK.chunk(_s(k, "p_paver"), Vector3(0, leg - 0.03, z), Vector3(h.x * 1.35, 0.062, 0.3), 0.02, col.darkened(0.05), Basis(), 0.7 + sz * 0.1, 3)
		_solid(shapes, Vector3(0, leg * 0.5, z), Vector3(h.x * 1.15, leg, 0.17))
		_solid(shapes, Vector3(0, 0.035, z), Vector3(h.x * 1.35, 0.07, 0.34))
	return _face(h - Vector2.ONE * 0.012, y)


# ---------------------------------------------------------------- the floors

static func _floor_mesh(d: Dictionary) -> ArrayMesh:
	var h: Vector2 = d["half"]
	var o := h + Vector2.ONE * float(d["slope"])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := [Vector3(-h.x, HIGH, -h.y), Vector3(h.x, HIGH, -h.y), Vector3(h.x, HIGH, h.y), Vector3(-h.x, HIGH, h.y)]
	var foot := [Vector3(-o.x, -SUNK, -o.y), Vector3(o.x, -SUNK, -o.y), Vector3(o.x, -SUNK, o.y), Vector3(-o.x, -SUNK, o.y)]
	CP._quad(st, top[0], top[1], top[2], top[3], Color.WHITE, Vector3.UP)
	for i in 4:
		var j := (i + 1) % 4
		CP._quad(st, top[i], top[j], foot[j], foot[i], Color.BLACK, Vector3.UP)
	return CP._end(st, false)


static func _floor_shape(shapes: Array, d: Dictionary) -> void:
	var h: Vector2 = d["half"]
	var o := h + Vector2.ONE * float(d["slope"])
	var pts := PackedVector3Array()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			pts.append(Vector3(sx * h.x, HIGH, sz * h.y))
			pts.append(Vector3(sx * o.x, -SUNK, sz * o.y))
			pts.append(Vector3(sx * o.x, -SUNK - 0.1, sz * o.y))
	var cv := ConvexPolygonShape3D.new()
	cv.points = pts
	shapes.append([cv, Transform3D()])


# ---------------------------------------------------------------- shaders (colours as seen, turned linear once)

# Square mesh, each cord as wide as it is, or a pixel wide and that much thinner in tone: an even veil far off (volley_net.gd's).
const NET_SHADER := """shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, shadows_disabled, specular_schlick_ggx;
uniform float cell = 0.045;
uniform float cord = 0.003;
uniform vec4 col : source_color = vec4(0.07, 0.07, 0.075, 1.0);
float strand(float x, float px) {
	float d = cell * 0.5 - abs(fract(x / cell) - 0.5) * cell;
	float hw = max(cord * 0.5, px * 0.5);
	float a = (1.0 - smoothstep(max(hw - px * 0.5, 0.0), hw + px * 0.5, d)) * (cord * 0.5 / hw);
	return mix(a, cord / cell, smoothstep(cell * 0.35, cell * 0.8, px));
}
void fragment() {
	vec2 px = max(fwidth(UV), vec2(0.00005));
	float ax = strand(UV.x, px.x);
	float ay = strand(UV.y, px.y);
	vec2 k = (fract(UV / cell + 0.5) - 0.5) * cell;
	float m = max(px.x, px.y);
	float knot = (1.0 - smoothstep(cord, cord * 1.3 + m, length(k))) * (1.0 - smoothstep(cord * 1.2, cell * 0.12 + cord, m));
	ALPHA = max(1.0 - (1.0 - ax) * (1.0 - ay), knot);
	ALBEDO = col.rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
"""

const COURT_SHADER := """shader_type spatial;
render_mode diffuse_burley;
uniform int stuff = 0;    // 0 acrylic, 1 clay, 2 grass, 3 vinyl mat, 4 maple, 5 a table's board, 6 concrete
uniform int game = 0;     // 0 tennis, 1 badminton, 2 pickleball, 3 table tennis
uniform vec4 inside : source_color = vec4(0.17, 0.36, 0.61, 1.0);
uniform vec4 around : source_color = vec4(0.24, 0.48, 0.31, 1.0);
uniform vec4 kitchen : source_color = vec4(0.17, 0.36, 0.61, 1.0);
uniform vec4 line_col : source_color = vec4(1.0);
uniform vec2 court = vec2(5.485, 11.885);   // half of it, to the outside of its lines
uniform vec3 marks = vec3(4.115, 6.4, 0.0);
uniform float line_w = 0.05;
varying vec3 lp;
float h21(vec2 p) {
	uint h = uint(int(p.x)) * 374761393u + uint(int(p.y)) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
// how much of a pixel (px across) lies between a and b, and how much of it below a
float band(float x, float a, float b, float px) { return clamp((x - a) / px + 0.5, 0.0, 1.0) - clamp((x - b) / px + 0.5, 0.0, 1.0); }
float less(float x, float a, float px) { return 1.0 - clamp((x - a) / px + 0.5, 0.0, 1.0); }
float lines(vec2 p, vec2 px) {
	vec2 a = abs(p);
	float w = line_w;
	float in_x = less(a.x, court.x, px.x);
	float in_z = less(a.y, court.y, px.y);
	float l = max(band(a.x, court.x - w, court.x, px.x) * in_z, band(a.y, court.y - w, court.y, px.y) * in_x);
	if (game == 0) {
		float sx = less(a.x, marks.x, px.x);
		l = max(l, band(a.x, marks.x - w, marks.x, px.x) * in_z);
		l = max(l, band(a.y, marks.y - w, marks.y, px.y) * sx);
		l = max(l, band(p.x, -w * 0.5, w * 0.5, px.x) * less(a.y, marks.y, px.y));
		l = max(l, band(p.x, -w * 0.5, w * 0.5, px.x) * band(a.y, court.y - w - 0.1, court.y, px.y));
	} else if (game == 1) {
		l = max(l, band(a.x, marks.x - w, marks.x, px.x) * in_z);
		l = max(l, band(a.y, marks.y, marks.y + w, px.y) * in_x);
		l = max(l, band(a.y, court.y - marks.z - w, court.y - marks.z, px.y) * in_x);
		l = max(l, band(p.x, -w * 0.5, w * 0.5, px.x) * band(a.y, marks.y, court.y, px.y));
	} else if (game == 2) {
		l = max(l, band(a.y, marks.y - w, marks.y, px.y) * in_x);
		l = max(l, band(p.x, -w * 0.5, w * 0.5, px.x) * band(a.y, marks.y - w, court.y, px.y));
	} else {
		l = max(l, band(p.x, -0.0015, 0.0015, px.x) * in_z);
	}
	return l;
}
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 p = lp.xz;
	vec2 pw = max(fwidth(p), vec2(0.0002));
	float px = max(pw.x, pw.y);
	float near = 1.0 - smoothstep(0.002, 0.010, px);
	float mid = 1.0 - smoothstep(0.012, 0.06, px);
	vec2 a = abs(p);
	float in_c = less(a.x, court.x, pw.x) * less(a.y, court.y, pw.y);
	vec3 paint = pow(mix(around.rgb, inside.rgb, in_c), vec3(1.0 / 2.2));
	if (game == 2) {
		paint = mix(paint, pow(kitchen.rgb, vec3(1.0 / 2.2)), in_c * less(a.y, marks.y, pw.y));
	}
	float ln = lines(p, pw);
	vec3 white = pow(line_col.rgb, vec3(1.0 / 2.2));
	float big = vn(p * 0.35 + 40.0) * 0.6 + vn(p * 1.1 + 90.0) * 0.4;
	float fine = mix(0.5, vn(p * 260.0) * 0.55 + vn(p * 120.0 + 7.0) * 0.45, near);
	float height = 0.0;
	float rough = 0.85;
	float spec = 0.3;
	vec3 col = paint;
	// where they stand and run: behind the baseline, and at the net
	float base = exp(-pow(abs((a.y - court.y - 0.25) / 0.9), 2.0)) * exp(-pow(abs(p.x / (court.x * 0.55)), 2.0));
	if (stuff == 0) {            // acrylic with sand in it: matt, a little bleached and scuffed
		col *= (0.95 + 0.09 * big) * (0.95 + 0.1 * fine);
		vec2 q = vec2(p.x * 1.3 + p.y * 0.25, p.y * 0.5);
		float scuff = smoothstep(0.66, 0.9, vn(q * 2.6 + 11.0)) * (0.25 + base);
		col = mix(col, col * 1.12 + 0.02, scuff * 0.6 * mid);
		float marksb = smoothstep(0.86, 0.95, vn(p * 6.5 + 31.0)) * in_c;    // (where balls have skidded)
		col = mix(col, col * 0.86, marksb * 0.45 * mid);
		col = mix(col, white * (0.95 + 0.07 * fine) * (1.0 - 0.1 * scuff), ln);
		height = (fine - 0.5) * 0.0007 * near;
		rough = 0.82;
	} else if (stuff == 1) {     // clay: crumbs of brick, dragged smooth with a net, slid across
		float drag = sin(p.x * 52.0 + vn(p * 0.8) * 5.0 + vn(vec2(p.x * 9.0, p.y * 0.4)) * 6.0) * mid;
		float crumb = near * smoothstep(0.70, 0.86, vn(p * 150.0 + 3.0));
		vec2 cid = floor(p / 0.9);
		float slide = 0.0;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 g = cid + vec2(float(i), float(j));
				vec2 at = (g + 0.2 + 0.6 * vec2(h21(g + 101.0), h21(g + 205.0))) * 0.9;
				float an = (h21(g + 308.0) - 0.5) * 1.3;
				vec2 d = p - at;
				d = vec2(d.x * cos(an) + d.y * sin(an), -d.x * sin(an) + d.y * cos(an)) / vec2(0.42, 0.055);
				float some = step(0.72 - 0.5 * base, h21(g + 409.0));
				slide = max(slide, (1.0 - smoothstep(0.45, 1.0, length(d) + (vn(p * 19.0) - 0.5) * 0.5)) * some);
			}
		}
		col *= (0.88 + 0.2 * big) * (0.92 + 0.16 * fine) * (1.0 + 0.025 * drag);
		col = mix(col, col * 0.80, slide * 0.75 * mid);
		col = mix(col, col * 1.28 + 0.03, crumb * 0.55);
		float dust = smoothstep(0.45, 0.8, vn(p * 5.0 + 60.0) * 0.6 + vn(p * 24.0) * 0.4) * mid;
		float tape = ln * (1.0 - 0.62 * dust);
		col = mix(col, white * (0.94 + 0.08 * fine), tape);
		height = (drag * 0.0012 - slide * 0.004 * mid + crumb * 0.0012 + (fine - 0.5) * 0.0012 * near) * (1.0 - ln);
		rough = 0.97;
		spec = 0.12;
	} else if (stuff == 2) {     // mown grass: stripes of the roller, blades, worn bare where they serve
		float stripe = smoothstep(-0.12, 0.12, sin(p.x * 3.14159 / 1.05)) * 2.0 - 1.0;
		float blade = mix(0.5, vn(vec2(p.x * 210.0 + vn(p * 30.0) * 5.0, p.y * 60.0)) * 0.6 + vn(vec2(p.x * 95.0, p.y * 34.0) + 13.0) * 0.4, near);
		float clump = mix(0.5, vn(p * 17.0 + 5.0) * 0.5 + vn(p * 41.0) * 0.5, mid);
		col *= (0.90 + 0.2 * big) * (1.0 + 0.085 * stripe) * (0.72 + 0.56 * blade) * (0.86 + 0.28 * clump);
		col = mix(col, col * vec3(1.14, 1.0, 0.72), smoothstep(0.5, 0.9, vn(p * 0.8 + 77.0) * 0.7 + vn(p * 3.7) * 0.3) * 0.45);
		float bare = smoothstep(0.42, 0.9, base * (0.55 + 0.9 * (vn(p * 3.1 + 21.0) * 0.6 + vn(p * 13.0) * 0.4)));
		col = mix(col, vec3(0.60, 0.50, 0.33) * (0.85 + 0.25 * fine) * (0.9 + 0.2 * clump), bare * 0.8);
		float chalk = ln * (0.78 + 0.22 * smoothstep(0.25, 0.6, blade)) * (1.0 - 0.35 * bare);
		col = mix(col, white * (0.86 + 0.16 * blade), chalk);
		height = ((blade - 0.5) * 0.006 * near + (clump - 0.5) * 0.004 * mid) * (1.0 - 0.7 * bare);
		rough = 0.95;
		spec = 0.15;
	} else if (stuff == 3) {     // a vinyl mat: rolls side by side, a pressed grain, a soft sheen
		float roll = p.x / 1.8 + 0.5;
		float seam = (1.0 - smoothstep(0.0008, 0.0022 + pw.x, min(fract(roll), 1.0 - fract(roll)) * 1.8)) * mid;
		vec2 g = p * 330.0;
		float grain = mix(0.0, sin(g.x + sin(g.y * 0.5) * 1.2) * sin(g.y + sin(g.x * 0.5) * 1.2), near);
		col *= (0.97 + 0.05 * big) * (1.0 + 0.05 * grain) * (0.985 + 0.03 * h21(vec2(floor(roll), 3.0)));
		col = mix(col, white * (0.99 + 0.02 * grain), ln);
		col *= 1.0 - 0.3 * seam;
		height = grain * 0.00025;
		rough = 0.5 + 0.1 * vn(p * 3.0);
		spec = 0.4;
	} else if (stuff == 4) {     // maple strips laid the long way
		float strip = p.x / 0.057;
		float si = floor(strip);
		float len = 0.7 + 0.8 * h21(vec2(si, 4.0));
		float run = p.y / len + h21(vec2(si, 9.0)) * 7.0;
		vec2 id = vec2(si, floor(run));
		float tone = mix(0.5, h21(id), 1.0 - smoothstep(0.04, 0.2, px));
		float gx = min(fract(strip), 1.0 - fract(strip)) * 0.057;
		float gy = min(fract(run), 1.0 - fract(run)) * len;
		float seam = (1.0 - smoothstep(0.0004, 0.0012 + px, min(gx, gy))) * mid;
		vec2 g = vec2(p.x, p.y * 0.06) + h21(id + 50.0) * 31.0;
		float fig = mix(0.5, vn(g * 46.0) * 0.55 + vn(g * vec2(190.0, 70.0)) * 0.45, near);
		col *= (0.86 + 0.2 * tone) * (0.93 + 0.14 * fig) * (1.0 - 0.24 * seam);
		col = mix(col, white * (0.97 + 0.03 * tone) * (1.0 - 0.2 * seam), ln);
		rough = 0.26 + 0.16 * vn(p * 2.3) + 0.25 * seam;
		spec = 0.5;
	} else if (stuff == 5) {     // the board: rolled paint, dead even, the faintest wear
		col *= 0.98 + 0.04 * fine;
		col = mix(col, white, ln);
		rough = 0.46 + 0.06 * vn(p * 9.0);
		spec = 0.35;
		height = (fine - 0.5) * 0.00012 * near;
	} else {                     // painted concrete: worn, pocked
		float pock = near * smoothstep(0.80, 0.9, vn(p * 85.0 + 9.0));
		float worn = smoothstep(0.55, 0.8, vn(p * 2.4 + 8.0) * 0.6 + vn(p * 9.0) * 0.4);
		vec3 raw = vec3(0.63, 0.62, 0.59) * (0.88 + 0.2 * fine) * (0.93 + 0.12 * big);
		col = mix(col * (0.93 + 0.12 * fine), raw, worn * 0.55 * mid);
		col = mix(col, white * (0.92 + 0.1 * fine), ln * (1.0 - 0.6 * worn * mid));
		col *= 1.0 - 0.35 * pock;
		height = (fine - 0.5) * 0.0006 * near - pock * 0.0014;
		rough = 0.92;
	}
	if (game != 3) {   // the slope at the edge
		float ramp = 1.0 - COLOR.r;
		vec3 edge = stuff == 1 ? pow(around.rgb, vec3(1.0 / 2.2)) * vec3(0.72) * (0.85 + 0.3 * fine) : (stuff == 2 ? col * 0.9 : vec3(0.15, 0.15, 0.155) * (0.85 + 0.3 * mix(0.5, vn(p * 60.0), near)));
		col = mix(col, edge, ramp);
		rough = mix(rough, 0.92, ramp);
		spec = mix(spec, 0.2, ramp);
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	grad *= min(1.0, abs(det) * 0.5 / max(length(grad), 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad * mid);
}
"""
