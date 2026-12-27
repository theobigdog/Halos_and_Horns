# The hotel's pool (kind resort_pool, see resort_hotel.gd): a kidney of little glass tiles behind a broad stone rim, its bay to the front (+z).
# As it comes one wades in it ankle deep: the floor is at 0.03 m, the water (or thin lava) at 0.2 is no solid, the rim's top is at 0.28.
#
# Any size (Dec 25): it is made again at its size, never stretched (Basin, fit()), as the hot tub and the nets are. x and z are how
# big it is with its rim, y how deep: the rim goes up, everything on it goes up with it as it is, and there is more water in it.
#   deep enough (WADES) its water is water_deep.gd's: one sinks in it, swims up holding Jump, and at the top leaps as high as from
#     the ground. The surface is never more than UNDER below the rim, so there is a way out all round, bars or no bars.
#   the bars reach down to the floor then, with a tread every 0.3 m: a real ladder (ladders.gd)
# Map keys (map_data.gd; left out: as it comes): "no_bars": true, "no_sign": true. What isn't there can't be bumped into either.
extends RefCounted

const S = preload("res://scripts/resort_hotel_shapes.gd")
const SH = preload("res://scripts/resort_hotel_shaders.gd")
const UP := Vector3.UP

const BED := 0.03
const LEVEL := 0.2
const RIM := 0.28
const HALF := Vector2(4.85, 2.6)   # the water, from the middle to its edge
const BROAD := 0.665               # the rim round it
const UNDER := RIM - LEVEL         # the water's surface under the rim
const DEEPEST := 2.35              # m: the most water (water_deep.gd MOST); a higher rim has a higher floor
const WADES := 0.25                # m: from here on it is water one really gets into
const NO_STEP := 0.45              # m from the floor to the rim: from here on one leaps out and doesn't step out
const TREAD := 0.3
const KEPT := 12
const LOOKS := [
	{"stone": "#f2e8d6", "sign": "#a5683a", "board": "#1fa9a6", "ink": "#fff5e2", "chrome": "#dde2e6", "tiles": ["#eafcf6", "#1fbcc6", "#c4140a", "#ffc21f", "#1f6f9a"]},
	{"stone": "#5a4a47", "sign": "#3a2a25", "board": "#a3241a", "ink": "#ffd9a0", "chrome": "#8d8078", "tiles": ["#d9a07a", "#4a1512", "#ff5a1f", "#ffa53a", "#1c1112"]},
]

static var _parts := {}      # "basin|look|size", "bars|look|how far down", "sign|look" -> what was made
static var _sized := []      # (those of an odd size: the last KEPT)
static var _shaders := {}


static func has(kind: String) -> bool:
	return kind == "resort_pool"


# Its two switches, from a map's piece.
static func set_up(n: Node, p: Dictionary) -> void:
	if n is Basin:
		var bars: bool = p.get("no_bars", false) != true
		var board: bool = p.get("no_sign", false) != true
		if bars != n.bars or board != n.board:
			n.bars = bars
			n.board = board
			fit(n)


static func make(look := 0) -> Node3D:
	var root := Basin.new()
	root.name = "ResortPool"
	root.look = clampi(look, 0, LOOKS.size() - 1)
	_fill(root, root, Vector3.ONE)
	return root


static func fit(root: Basin) -> void:
	var s := root.scale
	root.made_at = s
	for c in root.get_children():
		if c.has_meta(&"pool_part"):
			root.remove_child(c)
			if root.is_inside_tree():
				c.queue_free()
			else:
				c.free()
	if s.is_equal_approx(Vector3.ONE):
		_fill(root, root, Vector3.ONE)
	else:
		var real := Node3D.new()
		real.name = "Fit"
		real.set_meta(&"pool_part", true)
		real.scale = Vector3.ONE / s.max(Vector3.ONE * 0.001)
		_fill(root, real, s)
		root.add_child(real)


class Basin extends Node3D:
	@export var look := 0
	@export var made_at := Vector3.ONE
	@export var bars := true
	@export var board := true

	func _init() -> void:
		set_notify_local_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and get_child_count() > 0 and not scale.is_equal_approx(made_at):
			load("res://scripts/resort_hotel_pool.gd").fit(self)


# The outline of deep water (what water_deep.gd asks of one).
class Plan:
	var poly := PackedVector2Array()
	var rounded := true

	func out(x: float, z: float) -> float:
		return -1.0 if Geometry2D.is_point_in_polygon(Vector2(x, z), poly) else 1.0


# ---------------------------------------------------------------- its measures

# At this size, in meters. small: a little one has a narrower rim and smaller bars and sign (never out of shape), 1 from its own size up.
static func dims(s: Vector3) -> Dictionary:
	var small := minf(1.0, minf(s.x, s.z))
	var flat := minf(small, s.y)
	var h := RIM * s.y
	var top := h - UNDER * flat
	var bed := maxf(BED * s.y, top - DEEPEST)
	var half := HALF if s.x == 1.0 and s.z == 1.0 else (HALF + Vector2.ONE * BROAD) * Vector2(s.x, s.z) - Vector2.ONE * BROAD * small
	return {"small": small, "flat": flat, "h": h, "top": top, "bed": bed, "half": half, "deep": top - bed >= WADES}


# The pool's edge as [core, normal], n points round (from +x toward +z).
static func _edge(n: int, d: Dictionary) -> Array:
	var f: Vector2 = (d["half"] as Vector2) / HALF
	var bay := minf(0.95, pow(1.55 * f.x, 2.0) / (1.6 * float(d["small"]) * f.y))   # (never so sharp that the rim's outer edge would cross itself)
	var at := func(t: float) -> Vector3:
		var x := 4.85 * signf(cos(t)) * pow(absf(cos(t)), 0.88)
		var z := 2.6 * signf(sin(t)) * pow(absf(sin(t)), 0.94)
		if z > 0.0:
			z -= bay * exp(-pow(x / 1.55, 2.0)) * smoothstep(0.0, 1.6, z)
		return Vector3(x * f.x, 0.0, z * f.y)
	var out := []
	for i in n + 1:
		var t := TAU * (i % n) / n
		var e: Vector3 = at.call(t + 0.02) - at.call(t - 0.02)
		out.append([at.call(t), Vector3(e.z, 0.0, -e.x).normalized()])
	return out


static func _colors(look: int) -> Dictionary:
	var P := {}
	for key: String in LOOKS[look]:
		var v = LOOKS[look][key]
		P[key] = Color(v) if v is String else (v as Array).map(func(c): return Color(c))
	return P


# ---------------------------------------------------------------- putting it together

static func _fill(root: Basin, to: Node3D, s: Vector3) -> void:
	var d := dims(s)
	var look := root.look
	var basin := _basin(look, s)
	var part := func(n: Node, name: String) -> void:
		n.name = name
		n.set_meta(&"pool_part", true)
		to.add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = basin["mesh"]
	part.call(mi, "Mesh")
	var body := StaticBody3D.new()
	body.collision_layer = 1
	_solid(body, basin["shapes"])
	var small: float = d["small"]
	var half: Vector2 = d["half"]
	# (they are made where they are on a pool of its own size; on any other each goes along with the bit of rim it stands on)
	if root.bars:
		var far := snappedf((float(d["h"]) - float(d["bed"])) / small, 0.001)
		var b := _bars(look, far)
		var xf := _moved(Vector3(-HALF.x, RIM, 0.0), Vector3(-half.x, d["h"], 0.0), small)
		_put(part, body, b, xf, small, "Bars")
		if b["ladder"]:
			var mk := Marker3D.new()
			mk.position = Vector3(-half.x + 0.14 * small, d["bed"], 0.0)
			mk.rotation.y = PI * 0.5
			mk.set_meta("ladder", {"base": Vector3.ZERO, "top": Vector3(0.0, float(d["h"]) - float(d["bed"]), 0.0), "half_w": 0.3 * small, "stand": 0.06, "two": false,
					"exits": [0.45 * small, 0.6 * small, 0.9 * small]})
			mk.add_to_group("ladder")
			part.call(mk, "Ladder")
	if root.board:
		_put(part, body, _sign(look), _moved(Vector3(0.0, RIM, -HALF.y), Vector3(0.0, d["h"], -half.y), small), small, "Sign")
	part.call(body, "Body")
	if float(d["h"]) - float(d["bed"]) > NO_STEP:   # (hot_tub.gd's: no step up out of the water, or one ran straight across to the far rim)
		var lining := StaticBody3D.new()
		lining.collision_layer = 1
		lining.set_meta("no_step", true)
		_solid(lining, basin["lining"])
		part.call(lining, "Lining")
	if d["deep"]:
		part.call(_water(look, d, basin["plan"]), "Water")


static func _moved(from: Vector3, to: Vector3, k: float) -> Transform3D:
	return Transform3D() if k == 1.0 and from.is_equal_approx(to) else Transform3D(Basis().scaled(Vector3.ONE * k), to - from * k)


static func _put(part: Callable, body: StaticBody3D, made: Dictionary, xf: Transform3D, k: float, name: String) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = made["mesh"]
	mi.transform = xf
	part.call(mi, name)
	for e: Array in made["shapes"]:   # (boxes, all of them)
		var b := BoxShape3D.new()
		b.size = (e[0] as BoxShape3D).size * k
		_solid(body, [[b, Transform3D(Basis(), xf * (e[1] as Transform3D).origin)]])


static func _solid(body: StaticBody3D, shapes: Array) -> void:
	for e: Array in shapes:
		var cs := CollisionShape3D.new()
		cs.shape = e[0]
		cs.transform = e[1]
		body.add_child(cs)


static func _water(look: int, d: Dictionary, plan: Plan) -> Node3D:
	var Deep: GDScript = load("res://scripts/water_deep.gd")
	var half: Vector2 = d["half"]
	var w = Deep.make(Vector3(half.x * 2.0, 0.0, half.y * 2.0), 0, float(d["top"]) - float(d["bed"]) + Deep.DOWN, true, true, plan)
	if w.has_node("Pick"):
		w.get_node("Pick").free()   # (a click on it means the pool)
	w.position.y = d["bed"]
	if look == 1:
		var m := deep_lava()
		for u in ["top_y", "bed_y"]:
			m[0].set_shader_parameter(u, w.surface.get_shader_parameter(u))
			m[1].set_shader_parameter(u, w.surface.get_shader_parameter(u))
		w._mesh.material_override = m[0]
		w.surface = m[1]
	w._mesh.set_meta("no_grime", true)
	return w


static func _keep(key: String, odd: bool, made: Dictionary) -> Dictionary:
	_parts[key] = made
	if odd:
		_sized.append(key)
		if _sized.size() > KEPT:
			_parts.erase(_sized.pop_front())
	return made


static func _mesh(k: S.K, look: int, more: SurfaceTool = null) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	k.s.index()
	k.s.generate_normals()
	k.s.commit(mesh)
	mesh.surface_set_material(0, _tiles_mat(look))
	if more != null:
		more.index()
		more.commit(mesh)
		mesh.surface_set_material(1, SH.lava() if look == 1 else SH.water())
	return mesh


# The basin and its rim, and the thin water of a shallow one.
static func _basin(look: int, s: Vector3) -> Dictionary:
	var key := "basin|%d|%.4f|%.4f|%.4f" % [look, s.x, s.y, s.z]
	if _parts.has(key):
		return _parts[key]
	var odd := not s.is_equal_approx(Vector3.ONE)
	var d := dims(s)
	var P := _colors(look)
	var k := S.K.new()
	var st: SurfaceTool = k.s
	var ink := Color.WHITE
	var half: Vector2 = d["half"]
	var wide := maxf(half.x / HALF.x, half.y / HALF.y)
	var plan := _edge(clampi(roundi(80.0 * wide), 80, 200), d)
	var u: float = d["small"]
	var v: float = d["flat"]
	var h: float = d["h"]
	var bed: float = d["bed"]
	k.band(plan, [[0.6 * u, -0.02, ink, false, SH.TESSERA, 1.0 if odd else 0.0], [0.6 * u, h - 0.085 * v, P["stone"], true, SH.COPING], [0.645 * u, h - 0.08 * v], [0.665 * u, h - 0.058 * v],
			[0.665 * u, h - 0.03 * v], [0.645 * u, h - 0.008 * v], [0.61 * u, h], [0.02 * u, h], [-0.015 * u, h - 0.008 * v], [-0.032 * u, h - 0.03 * v],
			[-0.032 * u, h - 0.052 * v], [-0.015 * u, h - 0.068 * v], [0.0, h - 0.07 * v, ink, true, SH.TESSERA], [0.0, bed - 0.01]])
	var flat := PackedVector2Array()
	for i in plan.size() - 1:
		var p: Vector3 = plan[i][0]
		flat.append(Vector2(p.x, p.z))
	var idx := Geometry2D.triangulate_polygon(flat)
	var wt: SurfaceTool = null
	if not d["deep"]:
		wt = SurfaceTool.new()
		wt.begin(Mesh.PRIMITIVE_TRIANGLES)
	k.m(SH.POOL_FLOOR, minf(half.x / HALF.x, half.y / HALF.y) if odd else 0.0)   # (how big its picture is)
	k.grp(st)
	for i in range(0, idx.size(), 3):
		var t := [flat[idx[i]], flat[idx[i + 1]], flat[idx[i + 2]]]
		k.tri(st, Vector3(t[0].x, bed, t[0].y), Vector3(t[1].x, bed, t[1].y), Vector3(t[2].x, bed, t[2].y), ink, UP, t[0], t[1], t[2])
		if wt == null:
			continue
		if (t[1] - t[0]).cross(t[2] - t[0]) < 0.0:   # (clockwise seen from above)
			t = [t[0], t[2], t[1]]
		for c: Vector2 in t:
			wt.set_normal(UP)
			wt.add_vertex(Vector3(c.x, d["top"], c.y))
	# solids: the rim piece by piece, the floor in strips that are nearly convex
	var rough := _edge(clampi(roundi(40.0 * wide), 40, 100), d)
	k.wall(rough, -0.02 * u, 0.655 * u, -0.1, h)
	var far := half.x + 0.1
	var n := clampi(roundi(12.0 * half.x / HALF.x), 12, 40)
	for i in n:
		var x0 := lerpf(-far, far, float(i) / n)
		var x1 := lerpf(-far, far, (i + 1.0) / n)
		var z := half.y * 4.0
		for bit: PackedVector2Array in Geometry2D.intersect_polygons(flat, PackedVector2Array([Vector2(x0, -z), Vector2(x1, -z), Vector2(x1, z), Vector2(x0, z)])):
			var p := []
			for c in bit:
				p.append(Vector3(c.x, bed, c.y))
				p.append(Vector3(c.x, -0.15, c.y))
			k.hull(p)
	var shapes: Array = k.shapes
	k.shapes = []
	if h - bed > NO_STEP:
		k.wall(rough, -0.035 * u, 0.01, bed, h)
	var o := Plan.new()
	o.poly = flat
	return _keep(key, odd, {"mesh": _mesh(k, look, wt), "shapes": shapes, "lining": k.shapes, "plan": o})


# The way in for the dignified: two chrome rails over the left end, down to the floor (`far` below the rim), and a step nobody needs. A deep
# pool has one every TREAD m, and then they are a ladder.
static func _bars(look: int, far: float) -> Dictionary:
	var key := "bars|%d|%.3f" % [look, far]
	if _parts.has(key):
		return _parts[key]
	var k := S.K.new()
	var s: SurfaceTool = k.s
	var chrome: Color = _colors(look)["chrome"]
	var foot := RIM - far
	k.m(SH.CHROME)
	for sg: float in [-1.0, 1.0]:
		var z := sg * 0.43
		var line := [Vector3(-5.3, RIM - 0.02, z), Vector3(-5.3, 0.76, z)]
		for i in range(1, 9):
			var a := PI - PI * i / 8.0
			line.append(Vector3(-5.005 + cos(a) * 0.295, 0.76 + sin(a) * 0.24, z))
		line.append(Vector3(-4.71, foot - 0.01, z))
		k.tube(s, line, 0.026, chrome, 10)
		k.lathe(s, [[0.06, RIM - 0.005, chrome], [0.06, RIM + 0.012], [0.045, RIM + 0.022], [0.026, RIM + 0.024]], 12, Vector3(-5.3, 0.0, z))
		k.box_shape(Vector3(-5.005, 0.62, z), Vector3(0.64, 0.8, 0.06))
		if far > NO_STEP:
			k.box_shape(Vector3(-4.71, (foot + 0.22) * 0.5, z), Vector3(0.05, 0.22 - foot, 0.05))
	var y := maxf(0.115, foot + 0.05)
	while true:
		k.cbox(s, Vector3(-4.71, y, 0.0), Vector3(0.1, 0.022, 0.84), 0.006, chrome)
		y -= TREAD
		if y < foot + 0.08:
			break
	return _keep(key, absf(far - RIM + BED) > 0.002, {"mesh": _mesh(k, look), "shapes": k.shapes, "ladder": far > 0.75})


# The sign on the far rim.
static func _sign(look: int) -> Dictionary:
	var key := "sign|%d" % look
	if _parts.has(key):
		return _parts[key]
	var k := S.K.new()
	var s: SurfaceTool = k.s
	var P := _colors(look)
	var at := Vector3(0.0, 0.0, -2.9)
	k.m(SH.WOOD)
	for sg: float in [-1.0, 1.0]:
		k.board(s, at + Vector3(sg * 0.6, 0.76, -0.03), Vector3(0.07, 1.0, 0.07), P["sign"].darkened(0.1), Basis(), 0.012)
	k.board(s, at + Vector3(0.0, 0.95, 0.03), Vector3(1.5, 0.62, 0.05), P["sign"], Basis(), 0.016)
	k.m(SH.PAINT)
	k.bx(at + Vector3(0.0, 0.95, 0.045), Vector3(1.4, 0.53, 0.032), P["board"])
	var y := 1.075
	for w: String in ["NO", "AFTERLIFEGUARD", "ON DUTY"]:
		k.words(w, Transform3D(Basis(), at + Vector3(0.0, y, 0.061)), 0.105, 0.1, 0.006, P["ink"], null, 0.16, false, 16.0)
		y -= 0.165
	for sg: float in [-1.0, 1.0]:
		k.torus(s, at + Vector3(sg * 0.42, 1.13, 0.066), Vector3(0.0, 0.55, 1.0), 0.06, 0.009, (P["tiles"] as Array)[3], 14, 5)
	k.box_shape(at + Vector3(0.0, 0.77, 0.0), Vector3(1.5, 0.98, 0.13))
	return _keep(key, false, {"mesh": _mesh(k, look), "shapes": k.shapes})


# ---------------------------------------------------------------- materials

static func materials() -> Array:
	var out := [SH.water(), SH.lava(), deep_lava()[0]]
	for look in 2:
		out.append(_tiles_mat(look))
	return out


static func _tiles_mat(look: int) -> ShaderMaterial:   # (map_cache.gd asks for it by its look)
	return SH.solid("pool%d" % look, _colors(look)["tiles"], 0.0, Vector3.ZERO, Vector3.ZERO, float(look))


# Lava one gets into: water_deep.gd's own two passes in other colors, as clear as its water is and with the same ripples, or a demon would
# be safer in it than in water. [what it swallows, its surface]. A pair of its own for each pool: how deep it is is in them.
static func deep_lava() -> Array:
	var W: GDScript = load("res://scripts/water_shaders.gd")
	if _shaders.is_empty():
		for e: Array in [["swallow", W.SWALLOW, SWALLOWS], ["surface", W.SURFACE, SURFACES]]:
			var sh := Shader.new()
			sh.code = recolored(e[1], e[2])
			_shaders[e[0]] = sh
	var first := ShaderMaterial.new()
	first.shader = _shaders["swallow"]
	first.render_priority = -1
	var second := ShaderMaterial.new()
	second.shader = _shaders["surface"]
	second.set_shader_parameter("rings", 0)
	first.next_pass = second
	return [first, second]


static func recolored(code: String, swaps: Array) -> String:
	code = code.replace("\r\n", "\n")
	for e: Array in swaps:
		code = code.replace(e[0], (e[1] as String).replace("\r\n", "\n"))
	return code


# [what is in water_shaders.gd (once: tests/test_resort_pool.gd), what is in its place here]
const SWALLOWS := [["max(exp(-path * vec3(0.90, 0.27, 0.20)), vec3(0.07, 0.19, 0.25))", "max(exp(-path * vec3(0.12, 0.62, 1.30)), vec3(0.30, 0.13, 0.05))"]]
const SURFACES := [
	["mix(vec3(0.24, 0.58, 0.62), vec3(0.05, 0.27, 0.36), 1.0 - exp(-path * 0.7))", "mix(vec3(1.0, 0.56, 0.16), vec3(0.80, 0.22, 0.05), 1.0 - exp(-path * 0.7))"],
	["(h - 0.5) * vec3(0.05, 0.09, 0.09) * top", "(h - 0.5) * vec3(0.10, 0.16, 0.05) * top"],
	["mix(vec3(0.50, 0.70, 0.80), vec3(0.56, 0.72, 0.80), calm)", "vec3(0.98, 0.52, 0.18)"],
	["col += vec3(0.05, 0.08, 0.08) * smoothstep(0.52, 0.66, h)", "col += vec3(0.10, 0.16, 0.06) * smoothstep(0.52, 0.66, h)"],
	["col = mix(col, vec3(0.72, 0.88, 0.92), clamp(wet * 0.62, 0.0, 0.6));", "col = mix(col, vec3(1.0, 0.86, 0.46), clamp(wet * 0.62, 0.0, 0.6));"],
	["col = mix(col, vec3(0.88, 0.94, 0.95), froth * 0.7);", "col = mix(col, vec3(1.0, 0.82, 0.42), froth * 0.7);"],
	["col = mix(vec3(0.42, 0.68, 0.72), vec3(0.12, 0.36, 0.43), max(lid, murk * 0.7));", "col = mix(vec3(1.0, 0.62, 0.24), vec3(0.62, 0.16, 0.04), max(lid, murk * 0.7));"],
	["	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));", """	// flakes of dark crust adrift on it, thin enough to see through
	if (FRONT_FACING && top > 0.0) {
		vec2 cp = wp.xz * 1.15 + vec2(vn(wp.xz * 0.8 + TIME * 0.05), vn(wp.xz * 0.8 + 17.0 - TIME * 0.04)) * 1.4;
		float cr = vn(cp + TIME * 0.03) * 0.65 + vn(cp * 3.1 - TIME * 0.02) * 0.35;
		float crust = smoothstep(0.56, 0.66, cr) * top * (1.0 - froth);
		float rim = smoothstep(0.49, 0.56, cr) * (1.0 - smoothstep(0.56, 0.64, cr)) * top;
		col = mix(col + vec3(0.22, 0.20, 0.06) * rim, vec3(0.16, 0.07, 0.05), crust * 0.8);
		a = max(a, crust * 0.55);
	}
	EMISSION = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2)) * 0.85;
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2)) * 0.5;"""],
]
