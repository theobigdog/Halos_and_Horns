# The village's bought-in buildings, second lot, rebuilt by hand (Ted, Dec 6: the remaining KayKit art "too cartoony";
# bring it up to the chapel and music store). Same catalog size and footprint as each KayKit model, the same silhouette
# and the same heights to stand on (bridge decks, building-site platforms), but real proportions and real materials:
# coursed limestone, blue Welsh-type slate, oak framing in lime plaster, iron, rope and cloth.
#
#   towers     a hexagonal stone tower (A: a framed upper storey; B: a gallery round it under a wide roof; base: a
#              crenellated top you stand on; catapult: the base with a mangonel on its roof)
#   mills      windmill (a stone base, a gallery, a plastered smock and a turning cap with four sails: they stand still),
#              watermill (a framed mill on a stone undercroft, an overshot wheel on its own pier),
#              lumbermill (a framed saw tower, a lean-to over the saw bench, a jib crane with a log in its tongs)
#   mine       an outcrop of bedded rock with a timbered adit, rails coming out of it, crates and a bucket
#   bridges    a two-arched stone bridge with a humped deck (A and B run the two hex diagonals)
#   building   stages A to C of a house going up, scaffolding, a burnt-out house; grain (a standing wheat field) and dirt
#
# Buckets (materials, by name): "stone" (refined_masonry's ashlar; vertex alpha 0.75 coursed, 0.5 one stone, 0 dressed),
# "flag" / "earth" / "planks" (refined_stonework's floor shader), "lumber" (refined_models' board grain: every timber is
# RM._board, UV in metres), "slate" and "plaster" (SHADER here, UV in metres), "wheat" (cards, WHEAT_SHADER), "iron",
# "glass", "cloth", "rope". "wheat", "leaf" and "loose" (small clutter) are marked no_collide; everything else is solid
# and is what Models.faces() collides with.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const RM = preload("res://scripts/refined_models.gd")
const M = preload("res://scripts/refined_masonry.gd")
const S = preload("res://scripts/refined_stonework.gd")
const Rubble = preload("res://scripts/refined_rubble.gd")
const G = preload("res://scripts/stone_glsl.gd")
const MossGL = preload("res://scripts/moss_glsl.gd")   # (Dec 14: fuzzy moss)
const T = preload("res://scripts/refined_timber.gd")

const BUILDERS := {
	"medieval/building_tower_A_blue": "_tower",
	"medieval/building_tower_B_blue": "_tower",
	"medieval/building_tower_base_blue": "_tower",
	"medieval/building_tower_catapult_blue": "_tower",
	"medieval/building_windmill_blue": "_windmill",
	"medieval/building_watermill_blue": "_watermill",
	"medieval/building_lumbermill_blue": "_lumbermill",
	"medieval/building_mine_blue": "_mine",
	"medieval/building_grain": "_grain",
	"medieval/building_scaffolding": "_scaffolding",
	"medieval/building_stage_A": "_stage",
	"medieval/building_stage_B": "_stage",
	"medieval/building_stage_C": "_stage",
	"medieval/building_destroyed": "_destroyed",
	"medieval/building_dirt": "_dirt",
}

# colours (as seen; the shaders turn them linear)
const LIME := Color(0.64, 0.63, 0.6)         # the masonry shader's stone (it lightens and mottles it)
const LIME_D := Color(0.54, 0.53, 0.5)
const OAK := Color(0.5, 0.4, 0.31)           # old oak in the board shader (it darkens the grain)
const OAK_D := Color(0.38, 0.3, 0.23)
const GREY_WOOD := Color(0.47, 0.44, 0.4)   # timber left out in the weather
const PINE := Color(0.8, 0.66, 0.46)         # new sawn pine (the building sites)
const SLATE := Color(0.3, 0.36, 0.46)         # blue slate
const PLASTER := Color(0.8, 0.77, 0.7)     # lime-washed render
const IRON := Color(0.2, 0.2, 0.21)
const RUST := Color(0.33, 0.22, 0.16)
const BLUE := Color(0.13, 0.22, 0.43)        # woad-dyed cloth
const ROPE := Color(0.62, 0.53, 0.38)
const ROWS := 0.75
const SLAB := 0.5
const CUT := 0.0

const NO_COLLIDE := ["wheat", "leaf", "loose", "cloth", "bounds", "rope"]
const OWN_NORMALS := ["lumber", "slate", "plaster", "wheat", "timber"]   # (written with their normals and UVs: not re-smoothed)

static var _mats := {}
static var _seed := 0.0


static func _mat(m: String) -> Material:
	match m:
		"stone", "unseen", "bounds": return M._mat("stone")
		"flag", "earth", "planks", "leaf": return S._mat(m)
		"lumber": return RM.lumber_mat()
		"slate", "plaster", "land": return _vb(m)
		"wheat": return _wheat_mat()
		"timber": return T.material()
		"iron", "loose": return RM._paint(Color.WHITE, 0.55, 0.55)
		"glass": return RM._paint(Color.WHITE, 0.1, 0.25)
		"cloth": return CP._vmat("cloth", 0.95, -1.0, true)
		"rope": return CP._vmat("cloth", 0.9)
		"water": return RM._paint(Color.WHITE, 0.05, 0.1)
	return CP._vmat("", 0.8)


static func _vb(m: String) -> ShaderMaterial:
	if not _mats.has(m):
		if not _mats.has("vb"):
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
			_mats["vb"] = sh
		var sm := ShaderMaterial.new()
		sm.shader = _mats["vb"]
		sm.set_shader_parameter("mode", {"slate": 0, "plaster": 1, "land": 2}[m])
		_mats[m] = sm
	return _mats[m]


static func _wheat_mat() -> ShaderMaterial:
	if not _mats.has("wheat"):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(WHEAT_SHADER)
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_mats["wheat"] = sm
	return _mats["wheat"]


# One cached set of meshes per id; each mesh named after its bucket (the same on every copy).
static func _make(root: Node3D, id: String, build: Callable, at := Transform3D.IDENTITY) -> void:
	var made: Array = RM._cached("vb_" + id, func() -> Array:
		var k := {}
		_seed = 0.0
		build.call(k)
		var out := []
		for m: String in k:
			var st: SurfaceTool = k[m]
			var mesh: ArrayMesh = st.commit() if m in OWN_NORMALS else CP._end(st, true)
			if mesh.get_surface_count() > 0:
				out.append([m, mesh])
		out = load("res://scripts/refined_village_a.gd").unfight(out, ["unseen", "bounds", "water"])   # (same-plane faces apart)
		var so: ArrayMesh = load("res://scripts/refined_village_a.gd").sole(out, ["unseen", "bounds", "wheat", "cloth", "water", "rope", "loose"])
		if so != null:   # (closed from below: refined_village_a.gd `sole`)
			out.append(["sole", so])
		return out)
	for e: Array in made:
		var m: String = e[0]
		if m == "sole":
			load("res://scripts/refined_village_a.gd").put_sole(root, e[1], at)
			continue
		var mi := RM._put(root, e[1], _mat(m), not m in NO_COLLIDE, at)
		mi.name = "m_" + m
		mi.visible = not m in ["unseen", "bounds"]


static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		if m in OWN_NORMALS:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			k[m] = st
		else:
			k[m] = P.begin()
	return k[m]


static func _c(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)


static func _next_seed() -> float:
	_seed += 1.618034
	return fposmod(_seed * 7.31, 50.0)


static func _h(a: float, b := 0.0) -> float:
	return float(hash(Vector2(a, b)) & 0xffff) / 65535.0


# ---------------------------------------------------------------- the kit

# A squared timber from a to b, w wide and h deep (h along `up`, made square to the length).
# While set, every beam is a plain square stick (for the many small members of a wheel).
static var _plain := false


static func _beam(k: Dictionary, a: Vector3, b: Vector3, w: float, h: float, tint := OAK, up := Vector3.UP) -> void:
	var x := b - a
	var ln := x.length()
	if ln < 0.005:
		return
	x /= ln
	var y := up - x * up.dot(x)
	if y.length() < 0.05:
		y = Vector3.BACK - x * x.z
		if y.length() < 0.05:
			y = Vector3.RIGHT - x * x.x
	y = y.normalized()
	var z := x.cross(y)
	if minf(w, h) <= 0.05 or _plain:
		_bar(_s(k, "lumber"), Transform3D(Basis(x, y, z), (a + b) * 0.5), ln, w, h, tint, _next_seed())
	else:
		RM._board(_s(k, "lumber"), Transform3D(Basis(x, y, z), (a + b) * 0.5), ln, w, h, tint, _next_seed())


# A plain square-edged stick (battens, laths, sail bars, rails): RM._board's surface, without the eased corners.
# A diagonal brace let into what it meets (note #25, Dec 18: "the diagonal ones all look like shit and clip badly"):
# RM.brace's timber (its ends cut along the members it meets and run 6 mm into them), a square bar in _plain parts.
# `seed` >= 0: its own grain, leaving the running seeds alone (a brace added where there was none).
static func _brace(k: Dictionary, o: Vector3, u: Vector3, v: Vector3, out: Vector3, p: Vector2, q: Vector2, cut_p: Vector2, cut_q: Vector2, w: float, d: float, z: float, tint: Color, seed := -1.0) -> void:
	var b := RM.brace_xf(o, u, v, out, p, q, cut_p, cut_q, z)
	var sd := seed if seed >= 0.0 else _next_seed()
	if _plain:
		_bar(_s(k, "lumber"), b[0], b[1], w, d, tint, sd, b[2], b[3])
	else:
		RM._board(_s(k, "lumber"), b[0], b[1], w, d, tint, sd, b[2], b[3])


# shear_a / shear_b: the -x / +x end cut on a slant (RM._board's).
static func _bar(st: SurfaceTool, xf: Transform3D, len: float, wide: float, thick: float, tint: Color, seed: float, shear_a := 0.0, shear_b := 0.0) -> void:
	var hz := wide * 0.5
	var hy := thick * 0.5
	var sec := [Vector2(hz, hy), Vector2(-hz, hy), Vector2(-hz, -hy), Vector2(hz, -hy)]
	var run := 0.0
	for i in 4:
		var p0: Vector2 = sec[i]
		var p1: Vector2 = sec[(i + 1) % 4]
		var nrm := xf.basis * Vector3(0, (p0.y + p1.y) * 0.5, (p0.x + p1.x) * 0.5).normalized()
		var step := p0.distance_to(p1)
		var q := [[-0.5, p0, run], [0.5, p0, run], [0.5, p1, run + step], [-0.5, p1, run + step]]
		for j: int in [0, 2, 1, 0, 3, 2]:
			var v: Array = q[j]
			var pp: Vector2 = v[1]
			st.set_normal(nrm)
			st.set_color(Color(tint.r, tint.g, tint.b, 1.0))
			st.set_uv(Vector2((float(v[0]) + 0.5) * len, float(v[2])))
			st.set_uv2(Vector2(seed, 0.0))
			st.add_vertex(xf * Vector3(float(v[0]) * len + pp.x * (shear_b if float(v[0]) > 0.0 else shear_a), pp.y, pp.x))
		run += step
	for e: float in [-1.0, 1.0]:
		var tri := [[0, 1, 2], [0, 2, 3]] if e > 0.0 else [[0, 2, 1], [0, 3, 2]]
		var sh := shear_b if e > 0.0 else shear_a
		for t: Array in tri:
			for i: int in t:
				var pp: Vector2 = sec[i]
				st.set_normal((xf.basis * Vector3(e, 0, -e * sh)).normalized())
				st.set_color(Color(tint.r, tint.g, tint.b, 0.0))
				st.set_uv(pp)
				st.set_uv2(Vector2(seed, 0.0))
				st.add_vertex(xf * Vector3(e * len * 0.5 + pp.x * sh, pp.y, pp.x))


# A quad of lumber facing `out` (a board's face where its thickness never shows).
static func _lq(k: Dictionary, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, out: Vector3, seed := -1.0) -> void:
	if (b - a).cross(d - a).dot(out) > 0.0:
		_wquad(k, a, b, c, d, tint, seed)
	else:
		_wquad(k, a, d, c, b, tint, seed)


# An upright post from the ground point a, h tall, square s.
static func _post(k: Dictionary, a: Vector3, h: float, s: float, tint := OAK) -> void:
	_beam(k, a, a + Vector3.UP * h, s, s, tint, Vector3.FORWARD)


# A board laid flat: centre, length along `dir` (horizontal), width, thickness.
static func _plank(k: Dictionary, c: Vector3, dir: Vector3, ln: float, w: float, t: float, tint := OAK) -> void:
	_beam(k, c - dir * ln * 0.5, c + dir * ln * 0.5, w, t, tint)


# A quad of lumber faces (a, b, c, d round it), UV in metres: u along the grain (a -> b), v across. `seed`: its grain's
# offset (a quad given one leaves the running seeds alone: Dec 14, so added faces don't shift every later grain).
static func _wquad(k: Dictionary, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, seed := -1.0) -> void:
	var st := _s(k, "lumber")
	var n := (b - a).cross(d - a).normalized()
	var u := (b - a).normalized()
	var s := _next_seed() if seed < 0.0 else seed
	var uv := func(p: Vector3) -> Vector2: return Vector2((p - a).dot(u), (p - a).dot(n.cross(u)))
	for tri: Array in [[a, c, b], [a, d, c]]:
		for p: Vector3 in tri:
			st.set_normal(n)
			st.set_color(_c(tint, 1.0))
			st.set_uv(uv.call(p))
			st.set_uv2(Vector2(s, 0))
			st.add_vertex(p)


# A rod (iron bars, pins, axles): pts along it, radius r, a smoothing group of its own; P.tube closes its ends.
static func _rod(st: SurfaceTool, pts: Array, r: float, col: Color, sides := 8) -> void:
	P.grp(st)
	P.tube(st, pts, r, col, sides)


# A crisp box in any bucket that is smoothed (stone, iron...).
static func _box(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, bas := Basis(), bottom := true) -> void:
	S._bx(st, c, s, col, bas, bottom)


# Points round a polygon in the x-z plane: n corners on radius r, the first at angle a0.
static func _poly(r: float, n: int, a0: float, sx := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := a0 + TAU * i / n
		out.append(Vector2(cos(a) * r * sx, sin(a) * r))
	return out


static func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


# A flat face in a vertical (or any) plane, from `o` along u (w metres) and v (h metres), with holes cut through it
# (each a PackedVector2Array in (u, v) metres). Faces `out`. The holes' sides are drawn `depth` deep into the wall.
static func _face(st: SurfaceTool, o: Vector3, u: Vector3, v: Vector3, w: float, h: float, holes: Array, col: Color, depth := 0.0, reveal := Color(-1, 0, 0)) -> void:
	var out := u.cross(v).normalized()
	var strips := [0.0, w]
	for hole: PackedVector2Array in holes:
		var c := 0.0
		for p in hole:
			c += p.x / hole.size()
		strips.append(c)
	strips.sort()
	var at := func(p: Vector2) -> Vector3: return o + u * p.x + v * p.y
	for i in strips.size() - 1:
		var x0: float = strips[i]
		var x1: float = strips[i + 1]
		if x1 - x0 < 0.0005:
			continue
		var polys: Array = [PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, h), Vector2(x0, h)])]
		for hole: PackedVector2Array in holes:
			var next := []
			for pg: PackedVector2Array in polys:
				next.append_array(Geometry2D.clip_polygons(pg, hole))
			polys = next
		for pg: PackedVector2Array in polys:
			if Geometry2D.is_polygon_clockwise(pg):
				continue   # (a hole left whole inside a strip: never, they are all cut at their middles)
			var idx := Geometry2D.triangulate_polygon(pg)
			P.grp(st)
			for t in range(0, idx.size() - 2, 3):
				CP._tri(st, at.call(pg[idx[t]]), at.call(pg[idx[t + 1]]), at.call(pg[idx[t + 2]]), col, out)
	if depth <= 0.0:
		return
	if reveal.r < 0.0:
		reveal = col.darkened(0.12)
	for hole: PackedVector2Array in holes:
		var hc := Vector2.ZERO
		for p in hole:
			hc += p / hole.size()
		for i in hole.size():
			var a: Vector2 = hole[i]
			var b: Vector2 = hole[(i + 1) % hole.size()]
			var inward: Vector2 = hc - (a + b) * 0.5
			var nrm: Vector3 = u * inward.x + v * inward.y
			var e: Vector2 = b - a
			var en := Vector2(-e.y, e.x)
			if en.dot(inward) < 0.0:
				en = -en
			nrm = (u * en.x + v * en.y).normalized()
			# (Dec 15: a doorway cut down to the foot of a wall that stands on the ground (the watermill's) had its
			# threshold exactly at y = 0, in the plane of the ground the model is placed on: it z-fought the ground.
			# A threshold there sits 6 mm up)
			var lift := Vector3.ZERO
			if absf(at.call(a).y) < 0.0005 and absf(at.call(b).y) < 0.0005 and nrm.y > 0.9:
				lift = Vector3.UP * 0.006
			P.grp(st)
			CP._quad(st, at.call(a) + lift, at.call(b) + lift, at.call(b) - out * depth + lift, at.call(a) - out * depth + lift, reveal, nrm)


# Like _face, but the face's outline is any polygon `shape` in (u, v) metres (an arch bridge's side, a gable).
static func _face_shape(st: SurfaceTool, o: Vector3, u: Vector3, v: Vector3, shape: PackedVector2Array, holes: Array, col: Color, depth := 0.0, reveal := Color(-1, 0, 0)) -> void:
	var out := u.cross(v).normalized()
	var lo := INF
	var hi := -INF
	var vlo := INF
	var vhi := -INF
	for p in shape:
		lo = minf(lo, p.x)
		hi = maxf(hi, p.x)
		vlo = minf(vlo, p.y)
		vhi = maxf(vhi, p.y)
	var strips := [lo, hi]
	for hole: PackedVector2Array in holes:
		var c := 0.0
		for p in hole:
			c += p.x / hole.size()
		strips.append(c)
	strips.sort()
	var at := func(p: Vector2) -> Vector3: return o + u * p.x + v * p.y
	for i in strips.size() - 1:
		var x0: float = strips[i]
		var x1: float = strips[i + 1]
		if x1 - x0 < 0.0005:
			continue
		var rect := PackedVector2Array([Vector2(x0, vlo - 1.0), Vector2(x1, vlo - 1.0), Vector2(x1, vhi + 1.0), Vector2(x0, vhi + 1.0)])
		var polys: Array = Geometry2D.intersect_polygons(shape, rect)
		for hole: PackedVector2Array in holes:
			var next := []
			for pg: PackedVector2Array in polys:
				next.append_array(Geometry2D.clip_polygons(pg, hole))
			polys = next
		for pg: PackedVector2Array in polys:
			var idx := Geometry2D.triangulate_polygon(pg)
			P.grp(st)
			for t in range(0, idx.size() - 2, 3):
				CP._tri(st, at.call(pg[idx[t]]), at.call(pg[idx[t + 1]]), at.call(pg[idx[t + 2]]), col, out)
	if depth <= 0.0:
		return
	if reveal.r < 0.0:
		reveal = col.darkened(0.12)
	for hole: PackedVector2Array in holes:
		var hc := Vector2.ZERO
		for p in hole:
			hc += p / hole.size()
		for i in hole.size():
			var a: Vector2 = hole[i]
			var b: Vector2 = hole[(i + 1) % hole.size()]
			var e: Vector2 = b - a
			var en := Vector2(-e.y, e.x)
			if en.dot(hc - (a + b) * 0.5) < 0.0:
				en = -en
			if a.y <= vlo + 0.001 and b.y <= vlo + 0.001:
				continue   # (an opening down to the ground: no sill)
			a.y = maxf(a.y, vlo)
			b.y = maxf(b.y, vlo)
			P.grp(st)
			CP._quad(st, at.call(a), at.call(b), at.call(b) - out * depth, at.call(a) - out * depth, reveal, (u * en.x + v * en.y).normalized())


# A six-faced block from its bottom ring a0..a3 and top ring b0..b3 (each round the same way); every face looks out
# from the middle. skip: faces to leave out ("b" bottom, "t" top, "0".."3" the side from corner i to i+1).
static func _hexa(st: SurfaceTool, a: Array, b: Array, col: Color, skip := "") -> void:
	var c := Vector3.ZERO
	for p: Vector3 in a + b:
		c += p / 8.0
	var q := func(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, cc: Color) -> void:
		var m := (p0 + p1 + p2 + p3) * 0.25
		var n := (p2 - p0).cross(p3 - p1)
		if n.dot(m - c) < 0.0:
			n = -n
		P.grp(st)
		CP._quad(st, p0, p1, p2, p3, cc, n)
	if not "b" in skip:
		q.call(a[0], a[1], a[2], a[3], col.darkened(0.25))
	if not "t" in skip:
		q.call(b[0], b[1], b[2], b[3], col)
	for i in 4:
		if not str(i) in skip:
			q.call(a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i], col.darkened(0.05))


# An opening's outline in (u, v): w wide from v0 to v1, its head round (arch), pointed or square.
static func _opening(cu: float, w: float, v0: float, v1: float, head := "round") -> PackedVector2Array:
	var pts := PackedVector2Array()
	var r := w * 0.5
	match head:
		"round":
			pts.append(Vector2(cu - r, v0))
			pts.append(Vector2(cu + r, v0))
			for i in 9:
				var a := PI * i / 8.0
				pts.append(Vector2(cu + cos(a) * r, v1 - r + sin(a) * r))
			pts.append(Vector2(cu - r, v1 - r))
		"point":
			pts.append(Vector2(cu - r, v0))
			pts.append(Vector2(cu + r, v0))
			pts.append(Vector2(cu + r, v1 - r * 1.3))
			for i in range(1, 5):
				var t := i / 5.0
				pts.append(Vector2(cu + r * (1.0 - t) * (1.0 - t * 0.3), v1 - r * 1.3 * (1.0 - t) * (1.0 - t * 0.2) * 1.0))
			pts.append(Vector2(cu, v1))
			for i in range(1, 5):
				var t := 1.0 - i / 5.0
				pts.append(Vector2(cu - r * (1.0 - t) * (1.0 - t * 0.3), v1 - r * 1.3 * (1.0 - t) * (1.0 - t * 0.2)))
			pts.append(Vector2(cu - r, v1 - r * 1.3))
		_:
			pts.append_array([Vector2(cu - r, v0), Vector2(cu + r, v0), Vector2(cu + r, v1), Vector2(cu - r, v1)])
	# (clip_polygons wants them one way round)
	if Geometry2D.is_polygon_clockwise(pts):
		pts.reverse()
	return pts


# Slates on one roof plane: the eave from e0 to e1, the top edge from t0 to t1 (t0 == t1 for a pyramid face). Courses
# of `gauge` metres up the slope, each lying on the one below it (its tail 2 cm proud), its tail drawn as a thin edge.
# The underside is boarded. moss: how much moss at the eave.
static func _slates(k: Dictionary, e0: Vector3, e1: Vector3, t0: Vector3, t1: Vector3, tint := SLATE, gauge := 0.2, moss := 1.0, under := true) -> void:
	var st := _s(k, "slate")
	# keep the courses facing out: eaves run so that (out x along) points down, else swap the ends
	var hz := (e0 + e1) * 0.5 - (t0 + t1) * 0.5
	hz.y = 0.0
	if hz.cross(e1 - e0).y > 0.0:
		var sw := e0
		e0 = e1
		e1 = sw
		sw = t0
		t0 = t1
		t1 = sw
	var up_slope := ((t0 + t1) * 0.5 - (e0 + e1) * 0.5)
	var slant := up_slope.length()
	var along := (e1 - e0).normalized()
	var nrm := along.cross(up_slope.normalized()).normalized()
	if nrm.y < 0.0:
		nrm = -nrm
	var n := maxi(1, int(round(slant / gauge)))
	var lift := 0.022
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, col: Color, nn: Vector3) -> void:
		for tri: Array in [[0, 2, 1], [0, 3, 2]]:
			for i: int in tri:
				st.set_normal(nn)
				st.set_color(col)
				st.set_uv([ua, ub, uc, ud][i])
				st.add_vertex([a, b, c, d][i])
	for i in n:
		var f0 := float(i) / n
		var f1 := float(i + 1) / n
		var la := e0.lerp(t0, f0)
		var lb := e1.lerp(t1, f0)
		var ha := e0.lerp(t0, f1)
		var hb := e1.lerp(t1, f1)
		var m := _c(tint, clampf(moss * (1.0 - f0 * 1.6), 0.0, 1.0))
		var c := n - i   # (course number counted from the ridge, so courses line up across faces)
		var ua := (la - e0).dot(along)
		var ub := (lb - e0).dot(along)
		var ha_u := (ha - e0).dot(along)
		var hb_u := (hb - e0).dot(along)
		# the slates' faces: from the line under the next course down to their tails, lifted
		var face_n := (nrm + up_slope.normalized() * (lift / (slant / n))).normalized()
		quad.call(ha, hb, lb + nrm * lift, la + nrm * lift, Vector2(ha_u, c - 1.0 + 0.0), Vector2(hb_u, c - 1.0), Vector2(ub, c - 0.001), Vector2(ua, c - 0.001), m, face_n)
		# the tails' edge
		var down := (la - ha).normalized()
		quad.call(la + nrm * lift, lb + nrm * lift, lb, la, Vector2(ua, c - 0.03), Vector2(ub, c - 0.03), Vector2(ub, c - 0.002), Vector2(ua, c - 0.002), _c(tint.darkened(0.35), m.a), down)
		# (Dec 14, test_faces: each course closed, its underside on the roof's plane and its two ends; it was a
		# single sheet, and wherever the boards under it left a gap its back showed)
		var dark := _c(tint.darkened(0.35), m.a)
		quad.call(ha, la, lb, hb, Vector2(ha_u, c - 1.0), Vector2(ua, c - 0.001), Vector2(ub, c - 0.001), Vector2(hb_u, c - 1.0), dark, -nrm)
		for tri: Array in [[la + nrm * lift, ha, la], [hb, lb + nrm * lift, lb]]:
			var tn: Vector3 = ((tri[2] as Vector3) - (tri[0] as Vector3)).cross((tri[1] as Vector3) - (tri[0] as Vector3)).normalized()
			for p: Vector3 in tri:
				st.set_normal(tn)
				st.set_color(dark)
				st.set_uv(Vector2((p - e0).dot(along), c - 0.002))
				st.add_vertex(p)
	if under:   # boards under the eaves (seen from below)
		_lq(k, e1 - nrm * 0.03, e0 - nrm * 0.03, t0 - nrm * 0.03, t1 - nrm * 0.03, OAK_D, -nrm)
		# (Dec 14: their backs too, on the same corners: a gap between the slates and them showed through from above)
		_lq(k, e1 - nrm * 0.03, e0 - nrm * 0.03, t0 - nrm * 0.03, t1 - nrm * 0.03, OAK_D, nrm, 7.0)


# A ridge or hip covered with a lead roll from a to b.
static func _roll(k: Dictionary, a: Vector3, b: Vector3, r := 0.045) -> void:
	_rod(_s(k, "iron"), [a, b], r, Color(0.42, 0.44, 0.45), 8)


# A pyramid roof over a regular polygon: n sides, eave radius re at height ye, apex at height ya; slates, hips and
# a finial post. a0: the angle of the first corner.
static func _cone_roof(k: Dictionary, n: int, re: float, ye: float, ya: float, a0: float, tint := SLATE) -> void:
	var apex := Vector3(0, ya, 0)
	for i in n:
		var a := a0 + TAU * i / n
		var b := a0 + TAU * (i + 1) / n
		var pa := Vector3(cos(a) * re, ye, sin(a) * re)
		var pb := Vector3(cos(b) * re, ye, sin(b) * re)
		_slates(k, pa, pb, apex, apex, tint, 0.2, 1.0)
		_roll(k, pa.lerp(apex, 0.02) + Vector3.UP * 0.04, apex + Vector3.UP * 0.04)
		# the fascia board round the eave
		var out := Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5))
		_beam(k, pa + Vector3.DOWN * 0.08 - out * 0.025, pb + Vector3.DOWN * 0.08 - out * 0.025, 0.04, 0.16, OAK_D, Vector3.UP)


# A window in a wall (the hole is cut by whoever draws the wall): a dressed stone surround proud of the face, the
# glazing set back with lead cames (or a dark slit), a sill. o = the bottom middle of the opening on the wall face.
static func _window(k: Dictionary, o: Vector3, u: Vector3, w: float, h: float, depth: float, head := "round", glazed := true) -> void:
	var out := u.cross(Vector3.UP).normalized()
	var stone := _s(k, "stone")
	var hole := _opening(0.0, w, 0.0, h, head)
	# the surround: a band of dressed stone round the opening, 3 cm proud
	var ring := _opening(0.0, w + 0.24, -0.1, h + 0.14, head)
	var at := func(p: Vector2, d: float) -> Vector3: return o + u * p.x + Vector3.UP * p.y + out * d
	P.grp(stone)
	var col := _c(LIME.lightened(0.08), CUT)
	_face(stone, o + out * 0.03 + u * -(w * 0.5 + 0.12) + Vector3.DOWN * 0.1, u, Vector3.UP, w + 0.24, h + 0.24, [_shift(hole, w * 0.5 + 0.12, 0.1)], col, 0.0)
	# its outer edge (the band's thickness)
	for i in ring.size():
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i + 1) % ring.size()]
		var e := b - a
		var en := Vector2(e.y, -e.x).normalized()
		if en.dot((a + b) * 0.5 - Vector2(0, h * 0.5)) < 0.0:
			en = -en
		if a.y < -0.05 and b.y < -0.05:
			continue
		P.grp(stone)
		CP._quad(stone, at.call(a, 0.0), at.call(b, 0.0), at.call(b, 0.03), at.call(a, 0.03), col.darkened(0.08), u * en.x + Vector3.UP * en.y)
	# the reveal into the wall, then the glass or the dark
	for i in hole.size():
		var a: Vector2 = hole[i]
		var b: Vector2 = hole[(i + 1) % hole.size()]
		var e := b - a
		var en := Vector2(-e.y, e.x).normalized()
		if en.dot(Vector2(0, h * 0.5) - (a + b) * 0.5) < 0.0:
			en = -en
		P.grp(stone)
		CP._quad(stone, at.call(a, 0.03), at.call(b, 0.03), at.call(b, -depth), at.call(a, -depth), _c(LIME.darkened(0.1), CUT), u * en.x + Vector3.UP * en.y)
	# a sill that sheds the rain
	_box(stone, o + out * 0.06 + Vector3.DOWN * 0.04, Vector3(0.12, 0.08, w + 0.3) * Vector3(1, 1, 1), col, Basis(out, Vector3.UP, u))
	var g := _s(k, "glass")
	var back := depth * 0.6
	var pane := []
	for p in hole:
		pane.append(at.call(p, -back))
	var tri := Geometry2D.triangulate_polygon(hole)
	P.grp(g)
	for t in range(0, tri.size() - 2, 3):
		CP._tri(g, pane[tri[t]], pane[tri[t + 1]], pane[tri[t + 2]], Color(0.09, 0.1, 0.11) if glazed else Color(0.02, 0.02, 0.02), out)
	if glazed:   # lead cames in diamonds
		var iron := _s(k, "iron")
		var step := 0.14
		var nx := int(ceil(w / step)) + int(ceil(h / step)) + 2
		for i in range(-nx, nx):
			for sgn: float in [1.0, -1.0]:
				var p0 := Vector2(i * step, 0.0)
				var dirv := Vector2(sgn, 1.0).normalized()
				var seg := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([p0 - dirv * 5.0, p0 + dirv * 5.0]), hole)
				for s: PackedVector2Array in seg:
					if s.size() >= 2 and s[0].distance_to(s[s.size() - 1]) > 0.03:
						_box(iron, (at.call(s[0], -back + 0.006) + at.call(s[s.size() - 1], -back + 0.006)) * 0.5, Vector3(s[0].distance_to(s[s.size() - 1]), 0.008, 0.006), Color(0.2, 0.2, 0.21),
								Basis((at.call(s[s.size() - 1], 0) - at.call(s[0], 0)).normalized(), out.cross((at.call(s[s.size() - 1], 0) - at.call(s[0], 0)).normalized()), out))


static func _shift(pts: PackedVector2Array, dx: float, dy: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for p in pts:
		o.append(p + Vector2(dx, dy))
	return o


# A plank door, ledged and braced, with strap hinges and a ring handle, standing in an opening w x h whose bottom middle
# is o, set `back` into the wall facing `out`.
static func _door(k: Dictionary, o: Vector3, u: Vector3, w: float, h: float, back: float, tint := OAK, head := "square") -> void:
	var out := u.cross(Vector3.UP).normalized()
	var n := maxi(3, int(round(w / 0.17)))
	for i in n:
		var x0 := -w * 0.5 + w * i / n
		var x1 := -w * 0.5 + w * (i + 1) / n
		# the board's top follows the head
		var top := h
		if head == "round":
			var xm := (x0 + x1) * 0.5
			top = h - w * 0.5 + sqrt(maxf(0.0, w * w * 0.25 - xm * xm))
		var c := o + u * ((x0 + x1) * 0.5) + Vector3.UP * (top * 0.5) - out * back
		_beam(k, c - Vector3.UP * top * 0.5, c + Vector3.UP * top * 0.5, x1 - x0 - 0.004, 0.045, tint.darkened(_h(i, w) * 0.12), out)
	var iron := _s(k, "iron")
	for y: float in [0.25, h - w * 0.5 - 0.2 if head == "round" else h - 0.3]:
		_box(iron, o + Vector3.UP * y - out * (back - 0.028) - u * w * 0.12, Vector3(w * 0.72, 0.05, 0.008), IRON, Basis(u, Vector3.UP, out))
		_rod(iron, [o + Vector3.UP * y - out * (back - 0.035) - u * w * 0.49, o + Vector3.UP * y - out * (back - 0.035) - u * w * 0.47], 0.012, IRON)
	_rod(iron, [o + Vector3.UP * 1.0 + u * w * 0.3 - out * (back - 0.03), o + Vector3.UP * 1.0 + u * w * 0.3 - out * (back - 0.07)], 0.012, IRON)
	var ring := []
	for q in 13:
		var a := TAU * q / 12.0
		ring.append(o + Vector3.UP * (0.95 + cos(a) * 0.05) + u * (w * 0.3 + sin(a) * 0.05) - out * (back - 0.075))
	P.tube(iron, ring, 0.007, IRON, 5)


# ---------------------------------------------------------------- surfaces

# mode 0 slates: UV.x metres along the course, UV.y = course number + 0 (under the course above) .. 1 (its tail);
#        COLOR.a how much moss (1 at the eaves).
# mode 1 lime plaster on a framed panel: UV metres across and up the panel, UV2 the panel's size.
const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
// Condition (note #25, Dec 18; as refined_village_a.gd's): 0 the village as it is; -1 pristine (no moss, lichen,
// grime, damp or cracks, a polished finish, glazed fish-scale slates); +1 decrepit (soot, char, structural cracks,
// plaster fallen to the daub, slates missing and slipped down to the battens, scorched ground)
uniform float cond = 0.0;
varying vec3 lp;
varying vec3 ln;
""" + G.LIB + MossGL.LIB + """
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.5 + vn(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 7.1) * 0.3 + vn(p * 4.1 + 3.3) * 0.2; }
// decay (cond > 0, refined_village_a.gd): soot streaks rising, darkest high up; char in patches crazed into blocks
float soot_of(vec2 qs, float y) {
	return smoothstep(0.35, 0.85, vn(vec2(qs.x * 1.8, y * 0.22) + 3.0) * 0.7 + vn(vec2(qs.x * 6.0, y * 0.5) + 8.0) * 0.3) * smoothstep(0.2, 2.6, y);
}
float char_of(vec2 qs) { return smoothstep(0.6, 0.7, vn(qs * 0.55 + 40.0) * 0.75 + vn(qs * 3.0 + 41.0) * 0.25); }
vec3 charred(vec2 qs, float fine) {
	vec2 g = qs * vec2(11.0, 7.0);
	vec2 f = fract(g + vec2(0.5 * floor(g.y), 0.0));
	float seam = 1.0 - smoothstep(0.0, 0.1, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	return vec3(0.06, 0.055, 0.05) * (0.7 + 0.6 * fine) * (1.0 - 0.6 * seam) + vec3(0.05, 0.05, 0.055) * (1.0 - seam) * h21(floor(g) + 2.0);
}
float dots(vec2 p, float share, float r0, float r1) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float o = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			float h = h21(c + 17.0);
			if (h < share) {
				vec2 at = vec2(h21(c + 3.1), h21(c + 8.7)) + vec2(float(x), float(y));
				float r = mix(r0, r1, h21(c + 5.3));
				o = max(o, smoothstep(r, r * 0.45, length(f - at)));
			}
		}
	}
	return o;
}
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
void fragment() {
	vec3 tint = COLOR.rgb;
	float px = max(fwidth(UV.x), fwidth(UV.y) * 0.2);
	vec3 col = tint;
	float height = 0.0;
	float rough = 0.9;
	float spec = 0.3;
	float metal = 0.0;
	float cav = 0.0;                            // 1 down in a joint or under a slate's tail
	float pr = max(-cond, 0.0);                 // pristine (heaven)
	float dc = max(cond, 0.0);                  // decrepit (hell)
	float keep = 1.0 - step(cond, -0.01);       // 0 in heaven: no weather at all
	if (mode == 0) {
		float course = floor(UV.y);
		float f = fract(UV.y);
		float w = mix(0.24, 0.33, h21(vec2(course, 3.0)));
		float x = UV.x / w + h21(vec2(course, 7.0)) * 9.0 + 0.5 * mod(course, 2.0);
		float i = floor(x);
		float fx = fract(x);
		float id = h21(vec2(i, course) + 11.0);
		float d = min(fx, 1.0 - fx) * w;
		// a tail corner knocked off here and there (the slate under it shows, in shadow)
		float tail = (1.0 - f) * 0.2;
		float chip = step(0.82 - 0.2 * dc, h21(vec2(i, course) + 5.0)) * (0.045 - (d + tail * 1.3)) + step(0.97 - 0.12 * dc, h21(vec2(i, course) + 9.0)) * (0.2 - tail * 1.4);
		float gone = smoothstep(0.0, 0.003 + px, chip) * keep;
		// heaven: fish-scale slates, the tail rounded so the course below shows between them
		float under2 = 0.0;
		if (cond < -0.8) {   // (not the Clean look, -0.6: that is this same roof, new)
			float lim = 1.0 - 0.32 * (2.0 * fx - 1.0) * (2.0 * fx - 1.0);
			under2 = smoothstep(lim - 0.025, lim + 0.025, f);
		}
		float face = smoothstep(0.0015, 0.0035 + px, d) * (1.0 - gone);
		vec3 s = tint * (0.8 + 0.34 * id);
		s *= mix(vec3(1.0), vec3(1.07, 0.98, 0.95), step(0.72, fract(id * 7.3)) * 0.7);
		s *= mix(vec3(1.0), vec3(0.93, 1.0, 1.06), step(0.6, fract(id * 3.1)) * 0.6);
		float grain = vn(vec2(UV.x * 5.0 + id * 9.0, f * 40.0 + course * 3.0)) * 0.6 + vn(vec2(UV.x * 23.0, f * 90.0 + id * 5.0)) * 0.4;
		s *= 0.9 + 0.18 * mix(0.5, grain, 1.0 - smoothstep(0.003, 0.012, px));
		vec2 lq = vec2(UV.x, (course + f) * 0.2);
		float fade = 1.0 - smoothstep(0.004, 0.014, px);
		float lich = dots(lq * 9.0, 0.16, 0.18, 0.42) * fade * keep;
		s = mix(s, vec3(0.62, 0.65, 0.56), lich * 0.3 * (1.0 + 0.6 * dc));
		float yel = dots(lq * 15.0 + 3.0, 0.035, 0.1, 0.3) * fade * keep;
		s = mix(s, vec3(0.7, 0.6, 0.32), yel * 0.4);
		float moss = smoothstep(0.58 - 0.08 * dc, 0.8, fbm(lq * 1.4) + COLOR.a * 0.3 - 0.05) * (0.35 + 0.65 * smoothstep(0.55, 0.05, f)) * keep;
		float mzh;   // (Dec 14: fuzzy, moss_glsl.gd)
		vec4 mzf = moss_fuzz(lq, moss, px, vec3(0.15, 0.19, 0.08), vec3(0.25, 0.3, 0.12), mzh);
		moss = mzf.a;
		s = mix(s, mzf.rgb, moss * 0.85);
		// streaks the rain leaves down the roof
		s *= mix(0.92 + 0.12 * vn(vec2(UV.x * 3.0, lq.y * 0.4)), 1.0, pr);
		s *= mix(0.55, 1.0, smoothstep(0.0, 0.3, f));
		col = mix(tint * 0.22, s, face);
		col = mix(col, tint * 0.3, gone);
		height = f * 0.004 * face + grain * 0.0008 * fade - gone * 0.003 + mzh * 0.85 * face;
		rough = mix(0.76 - 0.1 * id + moss * 0.2, 0.22 + 0.1 * id, pr);
		spec = mix(0.34, 0.6, pr);
		cav = max(1.0 - face, 1.0 - smoothstep(0.0, 0.16, 1.0 - f)) * 0.9;
		if (cond < -0.8) {
			col = mix(col, s * 0.5, under2 * face);
			height -= under2 * 0.004;
		}
		if (cond > 0.0) {
			col *= 1.0 - 0.5 * soot_of(vec2(UV.x, 0.0), lp.y + 2.0) * cond;
			// slates missing in clusters, down to the dark battens; slipped ones leave a gap at their head
			float miss = step(0.62 - 0.12 * cond, vn(vec2(i * w * 1.3, course * 0.25) + 60.0)) * step(0.35, h21(vec2(i, course) + 61.0));
			float slip = step(0.86, h21(vec2(i, course) + 62.0)) * (1.0 - miss);
			float hole = max(miss, slip * step(f, 0.24));
			float bat = step(0.32, f) * step(f, 0.52) * miss;
			vec3 hc = mix(vec3(0.015, 0.012, 0.01), vec3(0.2, 0.14, 0.09) * (0.7 + 0.5 * grain), bat);
			col = mix(col, hc, hole);
			height -= hole * 0.01;
		}
	} else if (mode == 2) {
		// ground: COLOR.a 1 grass, 0.7 soil, 0.4 rock, 0.15 scree; all in the model's metres, projected three ways
		vec3 an = abs(ln) + 0.001;
		an /= an.x + an.y + an.z;
		float kind = COLOR.a;
		float fade = 1.0 - smoothstep(0.004, 0.016, px);
		float n1 = fbm(lp.xz * 1.3) * an.y + fbm(lp.xy * 1.3 + 3.0) * an.z + fbm(lp.zy * 1.3 + 7.0) * an.x;
		float n2 = vn(lp.xz * 9.0) * an.y + vn(lp.xy * 9.0 + 3.0) * an.z + vn(lp.zy * 9.0 + 7.0) * an.x;
		if (kind > 0.85) {
			col = tint * (0.8 + 0.35 * n1) * (0.9 + 0.2 * mix(0.5, n2, fade));
			col = mix(col, vec3(0.42, 0.38, 0.22), smoothstep(0.6, 0.8, n1) * 0.5);
			rough = 0.95;
			height = n2 * 0.004;
		} else if (kind > 0.55) {
			// soil: clods, a few pebbles, damp darker in the hollows
			float clod = vn(lp.xz * 6.0 + n1) * 0.6 + vn(lp.xz * 17.0) * 0.4;
			col = tint * (0.78 + 0.4 * n1) * (0.88 + 0.24 * mix(0.5, clod, fade));
			float peb = dots(lp.xz * 7.0 + lp.y, 0.18, 0.1, 0.22) * fade;
			col = mix(col, vec3(0.52, 0.49, 0.44) * (0.8 + 0.4 * vn(lp.xz * 40.0)), peb * 0.8);
			float straw = step(0.94, vn(vec2(lp.x * 60.0 + lp.z * 20.0, lp.z * 4.0))) * fade * step(0.75, an.y);
			col = mix(col, vec3(0.62, 0.53, 0.33), straw * 0.6);
			height = clod * 0.012 + peb * 0.006;
			rough = 0.97;
			spec = 0.15;
		} else {
			// rock: bedded in layers, jointed, lichen in rosettes, scree a finer broken stone
			// (the beds dip a little and pinch and swell, so they never ring a crag like hoops)
			float bed = (lp.y + 0.19 * lp.x - 0.08 * lp.z) * (kind > 0.25 ? 1.7 : 9.0) + n1 * 1.9;
			float layer = floor(bed);
			float lt = h21(vec2(layer, 3.0));
			col = tint * (0.84 + 0.2 * lt) * (0.85 + 0.3 * n1);
			col *= mix(vec3(1.0), vec3(1.05, 1.0, 0.93), step(0.75, lt) * 0.7);
			float seam = 1.0 - smoothstep(0.0, 0.03 + px * 4.0, min(fract(bed), 1.0 - fract(bed)));
			seam *= smoothstep(0.35, 0.6, vn(lp.xz * 0.8 + lp.y * 0.3 + layer));
			col *= 1.0 - 0.3 * seam;
			vec2 tq = lp.xz * an.y + lp.xy * an.z + lp.zy * an.x;
			float crk = st_crack(tq + layer * 3.1, 0.9, 0.35, 0.004 + px * 0.5);
			col *= 1.0 - 0.45 * crk;
			float lich = dots(tq * 3.0 + layer, 0.2, 0.12, 0.35) * fade * keep;
			col = mix(col, vec3(0.66, 0.68, 0.58), lich * 0.45 * an.y + lich * 0.25);
			float moss = smoothstep(0.55, 0.75, n1 + an.y * 0.25 - 0.1) * an.y * keep;
			float mzh;   // (Dec 14: fuzzy, moss_glsl.gd)
			vec4 mzf = moss_fuzz(tq, moss, max(fwidth(tq.x), fwidth(tq.y)), vec3(0.16, 0.21, 0.09), vec3(0.26, 0.32, 0.13), mzh);
			moss = mzf.a;
			col = mix(col, mzf.rgb, moss * 0.8);
			col *= 0.92 + 0.16 * mix(0.5, n2, fade);
			height = n2 * 0.01 - seam * 0.01 - crk * 0.004 + mzh * 0.8;
			cav = max(seam, crk);
			rough = 0.88 - lich * 0.1 + moss * 0.1;
			spec = 0.3;
		}
		if (cond > 0.0) {
			// scorched: grass and soil browned and ashen, burnt black in patches
			float sc = (kind > 0.55 ? 0.65 : 0.3) * cond;
			col = mix(col, vec3(0.3, 0.26, 0.19) * (0.75 + 0.5 * n1), sc);
			vec2 tq2 = lp.xz * an.y + lp.xy * an.z + lp.zy * an.x;
			col = mix(col, vec3(0.06, 0.055, 0.05) * (0.7 + 0.6 * mix(0.5, n2, fade)), char_of(tq2 + 13.0) * 0.8 * cond);
		}
	} else {
		vec2 q = UV;
		vec2 sz = max(UV2, vec2(0.05));
		float edge = min(min(q.x, sz.x - q.x), min(q.y, sz.y - q.y));
		vec2 wq = q + lp.xz * 0.7 + lp.y * 0.3;
		float n = fbm(wq * 2.2);
		col = tint * (0.9 + 0.13 * n) * (0.96 + 0.06 * mix(0.5, vn(wq * 45.0), 1.0 - smoothstep(0.003, 0.01, px)));
		// grime in against the timbers, runs down from the ones above, damp low on the wall (none in heaven)
		col *= mix(mix(0.74, 1.0, smoothstep(0.0, 0.08, edge + 0.025 * (vn(wq * 9.0) - 0.5))), 1.0, pr);
		float run = smoothstep(0.6, 0.9, vn(vec2(wq.x * 7.0, wq.y * 0.5))) * smoothstep(sz.y - 0.8, sz.y, q.y + 0.4 * vn(wq * 3.0)) * keep;
		col *= 1.0 - 0.16 * run;
		col *= mix(mix(0.8, 1.0, smoothstep(0.2 + 0.8 * dc, 1.4 + 0.8 * dc, lp.y + 0.3 * vn(wq * 2.0))), 1.0, pr);
		float green = smoothstep(0.62 - 0.1 * dc, 0.8, fbm(wq * 1.3 + 9.0)) * smoothstep(1.6, 0.2, lp.y) * keep;
		col = mix(col, vec3(0.42, 0.46, 0.3), green * 0.35);
		// a patch where it has come away, the daub under it (straw in clay); in hell much of it, the daub rotten dark
		float fall = smoothstep(0.7 - 0.14 * dc, 0.73 - 0.14 * dc, fbm(wq * 1.1 + 5.0)) * smoothstep(0.04, 0.12, edge) * keep;
		vec3 daub = vec3(0.5, 0.41, 0.3) * (0.8 + 0.35 * vn(wq * 30.0)) * (0.9 + 0.2 * step(0.8, vn(vec2(wq.x * 80.0, wq.y * 12.0)))) * (1.0 - 0.5 * dc);
		col = mix(col, daub, fall);
		float crk = st_crack(wq, 1.4, 0.3, 0.003 + px * 0.5) * (1.0 - fall) * smoothstep(0.02, 0.06, edge) * keep;
		if (cond > 0.0) {
			// structural cracks: long, open, branching, out of the fallen patches
			crk = max(crk, st_crack(wq * 0.45 + 17.0, 1.4, 0.45, 0.004 + px * 0.5) * smoothstep(0.45, 0.6, vn(wq * 0.35 + 9.0)) * cond);
		}
		col *= 1.0 - (0.32 + 0.25 * dc) * crk;
		if (cond > 0.0) {
			col *= 1.0 - 0.6 * soot_of(wq, lp.y) * cond;
			col = mix(col, charred(wq, n), char_of(wq + 3.0) * 0.75 * cond);
		}
		height = n * 0.003 - fall * 0.007 - crk * 0.002;
		rough = mix(0.93, 0.6, pr);
		spec = mix(0.2, 0.4, pr);
	}
#ifdef LOOK
	lk_wear(lk_lp, lk_ln, lk_at, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, cav, px, col, height, rough, spec, metal);   // (moss, soot, ice, blood: look_layer.gd)
#endif
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	grad *= min(1.0, abs(det) * 0.55 / max(length(grad), 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.006, 0.03, px)));
}
"""

# Standing wheat on upright cards: UV.x 0..1 across a card, UV.y 0..1 up it; COLOR its colour, COLOR.a its seed.
# Stalks, ears with their grains, awns; the gaps discarded. Fine things never get thinner than a pixel.
const WHEAT_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
float h1(float x) { x = fract(x * 0.1031 + 0.37); x *= x + 33.33; x *= x + x; return fract(x); }
void fragment() {
	float pw = fwidth(UV.x);
	float a = 0.0;
	float shade = 1.0;
	float ear_k = 0.0;
	float sd = COLOR.a * 97.0;
	for (int s = 0; s < 9; s++) {
		float fs = float(s) + sd;
		float hgt = 0.8 + 0.18 * h1(fs * 3.1);
		float x0 = (float(s) + 0.5) / 9.0 + (h1(fs) - 0.5) * 0.08;
		float lean = (h1(fs * 7.7) - 0.5) * 0.2;
		float y = UV.y;
		float x = x0 + lean * y * y;
		float dx = abs(UV.x - x);
		float stalk = step(dx, max(0.006, pw * 0.7)) * step(y, hgt - 0.1);
		// the ear: a slim spindle of grains, nodding a little
		float ey = (y - (hgt - 0.08)) / 0.085;
		float ex = (UV.x - x - lean * 0.06 * ey) / (0.022 * (1.0 - ey * ey * 0.6));
		float grains = 0.75 + 0.25 * abs(sin(ey * 14.0 + float(s)));
		float ear = step(length(vec2(ex * grains, ey)), 1.0);
		// awns: hair-fine bristles from the ear
		float aw = 0.0;
		for (int b = 0; b < 3; b++) {
			float fb = float(b) - 1.0;
			float ay = y - (hgt - 0.01);
			float axl = UV.x - x - fb * 0.012 - ay * fb * 0.35;
			aw = max(aw, step(abs(axl), max(0.0015, pw * 0.5)) * step(0.0, ay) * step(ay, 0.06));
		}
		float here = max(max(stalk, ear), aw);
		if (here > a) { a = here; shade = 0.75 + 0.35 * h1(fs * 5.3) ; ear_k = max(ear, aw); }
	}
	if (a < 0.5) { discard; }
	vec3 col = COLOR.rgb * shade;
	col = mix(col * vec3(0.92, 0.95, 0.78), col * vec3(1.08, 0.98, 0.8), ear_k);
	col *= 0.55 + 0.45 * smoothstep(0.0, 0.6, UV.y);   // (darker down among the stalks)
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = vec3(0.25, 0.2, 0.08);
}
"""


# ---------------------------------------------------------------- towers

const TR := 2.95        # the body's corner radius (a hexagon, a corner pointing +z: the KayKit footprint)
const TR_FOOT := 3.12   # its battered foot
const TR_PAR := 3.2     # the parapet, out on its corbels
const HEX0 := PI * 0.5


static func _hc(r: float, i: int, y: float) -> Vector3:
	var a := HEX0 + TAU * i / 6.0
	return Vector3(cos(a) * r, y, sin(a) * r)


static func _tower(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var kind := id.get_slice("_", 2)   # A, B, base, catapult
		var top := 7.6 if kind == "base" or kind == "catapult" else 7.3
		_tower_body(k, top, kind)
		if kind == "A" or kind == "B":
			_tower_storey(k, kind == "B")
		else:
			_parapet(k)
		if kind == "catapult":
			_mangonel(k))


# The stone body: a battered foot, coursed walls with windows and slits, the porch with its door at the front corner.
static func _tower_body(k: Dictionary, top: float, kind: String) -> void:
	var st := _s(k, "stone")
	var col := _c(LIME, ROWS)
	# the battered foot, and a chamfered string course on it
	for i in 6:
		var a0 := _hc(TR_FOOT, i, 0.0)
		var a1 := _hc(TR_FOOT, i + 1, 0.0)
		var b0 := _hc(TR + 0.03, i, 0.75)
		var b1 := _hc(TR + 0.03, i + 1, 0.75)
		P.grp(st)
		CP._quad(st, a0, a1, b1, b0, _c(LIME_D, ROWS), (a0 + a1) * 0.5 * Vector3(1, 0, 1) + Vector3.UP * 0.6)
	# the walls, face by face (o at the next corner, running back to this one so the face looks out)
	var windows := {0: [[3.4, "round"], [5.6, "round"]], 1: [[1.7, "slit"], [5.6, "round"]], 2: [[3.4, "round"]], 3: [[1.7, "slit"], [5.0, "slit"]], 4: [[3.4, "round"], [5.6, "slit"]], 5: [[5.6, "round"]]}
	for i in 6:
		var c0 := _hc(TR, i, 0.75)
		var c1 := _hc(TR, i + 1, 0.75)
		var u := (c0 - c1).normalized()
		var holes := []
		var wins: Array = windows[i]
		for wd: Array in wins:
			var y: float = wd[0]
			if y + 1.2 > top:
				continue
			if wd[1] == "slit":
				holes.append(_opening(TR * 0.5, 0.13, y - 0.75, y - 0.75 + 0.95, "square"))
			else:
				holes.append(_opening(TR * 0.5, 0.52, y - 0.75, y - 0.75 + 1.05, "round"))
		_face(st, c1, u, Vector3.UP, TR, top - 0.75, holes, col, 0.0)
		for wd: Array in wins:
			var y: float = wd[0]
			if y + 1.2 > top:
				continue
			var o := c1 + u * (TR * 0.5) + Vector3.UP * (y - 0.75)
			if wd[1] == "slit":
				_window(k, o, u, 0.13, 0.95, 0.45, "square", false)
			else:
				_window(k, o, u, 0.52, 1.05, 0.45, "round", true)
	# the porch on the front corner: a stone block with a round-headed door and a weathered top
	var pz0 := 2.15
	var pz1 := 3.382
	var px := 1.05
	var ph := 2.75
	var door := _opening(0.0, 0.95, 0.12, 2.15, "round")
	_face(st, Vector3(-px, 0, pz1), Vector3.RIGHT, Vector3.UP, px * 2.0, ph, [_shift(door, px, 0.0)], _c(LIME, ROWS), 0.0)
	for sx: float in [-1.0, 1.0]:
		# (Dec 14: each runs so it faces out; they faced into the porch)
		_face(st, Vector3(sx * px, 0, pz1 if sx > 0.0 else pz0), Vector3(0, 0, -1) if sx > 0.0 else Vector3(0, 0, 1), Vector3.UP, pz1 - pz0, ph, [], _c(LIME, ROWS))
	# the top: a stone slab falling to the front, with a drip edge
	P.grp(st)
	CP._quad(st, Vector3(-px - 0.06, ph + 0.22, pz0), Vector3(px + 0.06, ph + 0.22, pz0), Vector3(px + 0.06, ph, pz1 + 0.06), Vector3(-px - 0.06, ph, pz1 + 0.06), _c(LIME_D, SLAB), Vector3(0, 1, 0.2))
	P.grp(st)
	CP._quad(st, Vector3(-px - 0.06, ph - 0.1, pz1 + 0.06), Vector3(px + 0.06, ph - 0.1, pz1 + 0.06), Vector3(px + 0.06, ph, pz1 + 0.06), Vector3(-px - 0.06, ph, pz1 + 0.06), _c(LIME_D, SLAB), Vector3.BACK)
	P.grp(st)
	CP._quad(st, Vector3(-px - 0.06, ph - 0.1, pz1 + 0.06), Vector3(px + 0.06, ph - 0.1, pz1 + 0.06), Vector3(px + 0.06, ph - 0.1, pz0), Vector3(-px - 0.06, ph - 0.1, pz0), _c(LIME_D, SLAB), Vector3.DOWN)
	for sx: float in [-1.0, 1.0]:
		P.grp(st)
		CP._tri(st, Vector3(sx * (px + 0.06), ph - 0.1, pz0), Vector3(sx * (px + 0.06), ph + 0.22, pz0), Vector3(sx * (px + 0.06), ph - 0.1, pz1 + 0.06), _c(LIME_D, SLAB), Vector3(sx, 0, 0))
		P.grp(st)
		CP._tri(st, Vector3(sx * (px + 0.06), ph, pz1 + 0.06), Vector3(sx * (px + 0.06), ph + 0.22, pz0), Vector3(sx * (px + 0.06), ph - 0.1, pz1 + 0.06), _c(LIME_D, SLAB), Vector3(sx, 0, 0))
	# the door's dressed surround, the door set back in it, a worn step
	_window_surround(k, Vector3(0, 0.12, pz1), Vector3.RIGHT, 0.95, 2.03)
	_door(k, Vector3(0, 0.12, pz1), Vector3.RIGHT, 0.95, 2.03, 0.32, OAK, "round")
	_reveal(k, Vector3(0, 0.12, pz1), Vector3.RIGHT, door, 0.34)
	P.grp(st)
	_box(st, Vector3(0, 0.06, pz1 - 0.16), Vector3(1.3, 0.12, 0.32), _c(LIME_D, SLAB))
	# a banner from an iron rod on the right front face
	var bf := 5
	var c0 := _hc(TR, bf, 0.0)
	var c1 := _hc(TR, bf + 1, 0.0)
	var u := (c0 - c1).normalized()
	var out := u.cross(Vector3.UP).normalized()
	var mid := (c0 + c1) * 0.5 + out * 0.09
	_banner(k, mid + Vector3.UP * 6.6, u, out, 0.95, 2.6)


static func _window_surround(k: Dictionary, o: Vector3, u: Vector3, w: float, h: float) -> void:
	var st := _s(k, "stone")
	var out := u.cross(Vector3.UP).normalized()
	var hole := _opening(0.0, w, 0.0, h, "round")
	# (as a band 4 cm proud: the face with the door cut out, then its outer edge)
	var col := _c(LIME.lightened(0.1), CUT)
	_face(st, o + out * 0.04 - u * (w * 0.5 + 0.15), u, Vector3.UP, w + 0.3, h + 0.05, [_shift(hole, w * 0.5 + 0.15, 0.0)], col)
	var at := func(p: Vector2, d: float) -> Vector3: return o + u * p.x + Vector3.UP * p.y + out * d
	# the arch above the band's square: voussoirs on the face
	var n := 9
	for i in n:
		var a0 := PI * i / n
		var a1 := PI * (i + 1) / n
		var r0 := w * 0.5
		var r1 := w * 0.5 + 0.17
		var cy := h - w * 0.5
		var q := [Vector2(cos(a0) * r0, cy + sin(a0) * r0), Vector2(cos(a1) * r0, cy + sin(a1) * r0), Vector2(cos(a1) * r1, cy + sin(a1) * r1), Vector2(cos(a0) * r1, cy + sin(a0) * r1)]
		var tone := _c(LIME.lightened(0.04 + 0.08 * _h(i, w)), SLAB)
		P.grp(st)
		CP._quad(st, at.call(q[0], 0.045), at.call(q[1], 0.045), at.call(q[2], 0.045), at.call(q[3], 0.045), tone, out)
		P.grp(st)
		CP._quad(st, at.call(q[3], 0.0), at.call(q[2], 0.0), at.call(q[2], 0.045), at.call(q[3], 0.045), tone.darkened(0.1), Vector3.UP)
	for sx: float in [-1.0, 1.0]:
		P.grp(st)
		CP._quad(st, at.call(Vector2(sx * (w * 0.5 + 0.15), 0.0), 0.0), at.call(Vector2(sx * (w * 0.5 + 0.15), h - w * 0.5), 0.0), at.call(Vector2(sx * (w * 0.5 + 0.15), h - w * 0.5), 0.04), at.call(Vector2(sx * (w * 0.5 + 0.15), 0.0), 0.04), col.darkened(0.08), u * sx)


# The sides of an opening, `depth` into the wall behind o.
static func _reveal(k: Dictionary, o: Vector3, u: Vector3, hole: PackedVector2Array, depth: float) -> void:
	var st := _s(k, "stone")
	var out := u.cross(Vector3.UP).normalized()
	var hc := Vector2.ZERO
	for p in hole:
		hc += p / hole.size()
	for i in hole.size():
		var a: Vector2 = hole[i]
		var b: Vector2 = hole[(i + 1) % hole.size()]
		if a.y < 0.13 and b.y < 0.13:
			continue
		var e := b - a
		var en := Vector2(-e.y, e.x).normalized()
		if en.dot(hc - (a + b) * 0.5) < 0.0:
			en = -en
		var pa := o + u * a.x + Vector3.UP * (a.y - 0.12)
		var pb := o + u * b.x + Vector3.UP * (b.y - 0.12)
		P.grp(st)
		CP._quad(st, pa + out * 0.04, pb + out * 0.04, pb - out * depth, pa - out * depth, _c(LIME.darkened(0.08), CUT), u * en.x + Vector3.UP * en.y)


# A hanging banner: woad blue with a pale border and a device, from an iron rod on two brackets; it hangs in soft folds
# and ends in two tails.
static func _banner(k: Dictionary, top: Vector3, u: Vector3, out: Vector3, w: float, h: float) -> void:
	var iron := _s(k, "iron")
	_rod(iron, [top - u * (w * 0.5 + 0.08), top + u * (w * 0.5 + 0.08)], 0.015, IRON)
	for e: float in [-0.5, 0.5]:
		_rod(iron, [top + u * w * e * 1.04 - out * 0.09, top + u * w * e * 1.04 + Vector3.UP * 0.005], 0.012, IRON)
	var cl := _s(k, "cloth")
	var cols := 10
	var rows := 12
	var pt := func(i: int, j: int) -> Vector3:
		var fx := float(i) / cols
		var fy := float(j) / rows
		var fold := sin(fx * TAU * 2.5 + 0.6) * 0.035 * (0.4 + fy)
		var y := -fy * h
		if fy > 0.86:   # the tails: a V cut up the middle
			var cut := (fy - 0.86) / 0.14
			if absf(fx - 0.5) < cut * 0.22:
				y = -0.86 * h - (absf(fx - 0.5) / 0.22) * 0.14 * h
		return top + u * ((fx - 0.5) * w) + Vector3.UP * (y - 0.02) + out * (fold + 0.01 + fy * 0.03)
	for i in cols:
		for j in rows:
			var fx := (i + 0.5) / cols
			var fy := (j + 0.5) / rows
			var col := BLUE
			if fx < 0.08 or fx > 0.92 or fy < 0.06:
				col = Color(0.78, 0.7, 0.48)
			# a pale saltire-ish device: a star of eight points in the middle
			var d := Vector2((fx - 0.5) * w, (fy - 0.42) * h)
			var ang := atan2(d.y, d.x)
			var rr := 0.16 + 0.07 * cos(ang * 8.0)
			if d.length() < rr:
				col = Color(0.85, 0.78, 0.55)
			col = col.darkened(0.08 * sin(fx * TAU * 2.5 + 0.6) + 0.06)
			P.grp0(cl)
			CP._quad(cl, pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1), col, out)


# The crenellated top of the base tower: corbels, the parapet (a merlon on every corner, an embrasure between), the
# wall walk boarded at 8.4 with a hatch.
static func _parapet(k: Dictionary) -> void:
	var st := _s(k, "stone")
	var y0 := 7.0
	var y1 := 7.6
	var lo := 8.7
	var hi := 9.0
	var rin := TR_PAR - 0.42
	# the underside of the overhang, and the corbels under it
	for i in 6:
		var a0 := _hc(TR, i, y1)
		var a1 := _hc(TR, i + 1, y1)
		var b0 := _hc(TR_PAR, i, y1)
		var b1 := _hc(TR_PAR, i + 1, y1)
		P.grp(st)
		CP._quad(st, a0, a1, b1, b0, _c(LIME_D, SLAB), Vector3.DOWN)
		var u := (a1 - a0).normalized()
		var out := u.cross(Vector3.DOWN).normalized()
		if out.dot(a0 + a1) < 0.0:
			out = -out
		for c in 6:
			var t := (c + 0.5) / 6.0
			var p := a0.lerp(a1, t) * Vector3(1, 0, 1)
			for s in 3:   # three stones, each stepping out further
				var proud := (TR_PAR - TR) * 0.866 * (s + 1) / 3.0
				var ys := y1 - 0.2 * (3 - s)
				_box(st, p + out * (proud * 0.5) + Vector3.UP * (ys + 0.1), Vector3(0.26, 0.19, proud + 0.02), _c(LIME.darkened(_h(c, s) * 0.1), SLAB), Basis(u, Vector3.UP, out))
	# the parapet, segment by segment round each face
	var segs := [[0.0, 0.24, hi], [0.24, 0.76, lo], [0.76, 1.0, hi]]
	for i in 6:
		for sg: Array in segs:
			var t0: float = sg[0]
			var t1: float = sg[1]
			var o0 := _hc(TR_PAR, i, 0).lerp(_hc(TR_PAR, i + 1, 0), t0)
			var o1 := _hc(TR_PAR, i, 0).lerp(_hc(TR_PAR, i + 1, 0), t1)
			var i0 := _hc(rin, i, 0).lerp(_hc(rin, i + 1, 0), t0)
			var i1 := _hc(rin, i, 0).lerp(_hc(rin, i + 1, 0), t1)
			S._prism(st, PackedVector2Array([Vector2(o0.x, o0.z), Vector2(o1.x, o1.z), Vector2(i1.x, i1.z), Vector2(i0.x, i0.z)]), y1, float(sg[2]), _c(LIME, ROWS), PackedVector2Array(), 0.0, null, Color.WHITE, false)
			# a coping stone on top, a hair wider
			var cw := 0.025
			var oo0 := _hc(TR_PAR + cw, i, 0).lerp(_hc(TR_PAR + cw, i + 1, 0), t0)
			var oo1 := _hc(TR_PAR + cw, i, 0).lerp(_hc(TR_PAR + cw, i + 1, 0), t1)
			var ii0 := _hc(rin - cw, i, 0).lerp(_hc(rin - cw, i + 1, 0), t0)
			var ii1 := _hc(rin - cw, i, 0).lerp(_hc(rin - cw, i + 1, 0), t1)
			# (Ted, Dec 7: its top flickered. It sat exactly level with the parapet's own top, and neighbouring faces'
			# copings overlap at each corner: now a stone 5 cm thick, every other face's a little higher.)
			var ctop := float(sg[2]) + 0.05 + 0.014 * float(i % 2)
			S._prism(st, PackedVector2Array([Vector2(oo0.x, oo0.z), Vector2(oo1.x, oo1.z), Vector2(ii1.x, ii1.z), Vector2(ii0.x, ii0.z)]), float(sg[2]) - 0.006, ctop, _c(LIME.lightened(0.06), CUT), PackedVector2Array(), 0.0, null, Color.WHITE, true)   # (Dec 14: its underside drawn: it overhangs)
	# the wall walk: boards on the vault, a hatch with an iron ring
	var floor_pts := PackedVector2Array()
	for i in 6:
		var c := _hc(rin + 0.01, i, 0)
		floor_pts.append(Vector2(c.x, c.z))
	S._prism(_s(k, "planks"), floor_pts, 8.2, 8.4, _c(OAK, 1.0), PackedVector2Array(), 0.0, null, Color.WHITE, false)
	_beam(k, Vector3(-0.45, 8.415, -0.9), Vector3(0.45, 8.415, -0.9), 0.1, 0.03, OAK_D, Vector3.UP)
	_beam(k, Vector3(-0.45, 8.415, -0.1), Vector3(0.45, 8.415, -0.1), 0.1, 0.03, OAK_D, Vector3.UP)
	for sx: float in [-0.45, 0.45]:
		_beam(k, Vector3(sx, 8.418, -0.95), Vector3(sx, 8.418, -0.05), 0.08, 0.036, OAK_D, Vector3.UP)
	var iron := _s(k, "iron")
	var ring := []
	for q in 11:
		var a := TAU * q / 10.0
		ring.append(Vector3(0.25 + cos(a) * 0.06, 8.44, -0.5 + sin(a) * 0.06))
	P.tube(iron, ring, 0.008, IRON, 5)


# A plaster panel (lime on daub), its corner at o, w along u and h along v, facing `out`.
static func _panel(k: Dictionary, o: Vector3, u: Vector3, v: Vector3, w: float, h: float, tint := PLASTER) -> void:
	if w < 0.02 or h < 0.02:
		return
	var st := _s(k, "plaster")
	var out := u.cross(v).normalized()
	var pts := [o, o + u * w, o + u * w + v * h, o + v * h]
	var uvs := [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]
	var tris := [[0, 1, 2], [0, 2, 3]]
	if (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot(out) > 0.0:
		tris = [[0, 2, 1], [0, 3, 2]]
	for t: Array in tris:
		for i: int in t:
			st.set_normal(out)
			st.set_color(tint)
			st.set_uv(uvs[i])
			st.set_uv2(Vector2(w, h))
			st.add_vertex(pts[i])
	# (Dec 14: its back too, on the same corners (a closed sheet), for the inside: a single sheet showed nothing from in there)
	for t: Array in tris:
		for j in [0, 2, 1]:
			var i: int = t[j]
			st.set_normal(-out)
			st.set_color(tint)
			st.set_uv(uvs[i])
			st.set_uv2(Vector2(w, h))
			st.add_vertex(pts[i])


# One face of a timber-framed wall: o its bottom corner on the face plane, running w along u, h up. The timbers stand
# 2 cm proud of the plaster; `kind`: "plain" (a mid rail and two braces), "window" (a window between studs), "door".
static func _framed(k: Dictionary, o: Vector3, u: Vector3, w: float, h: float, kind := "plain", tint := OAK) -> void:
	var out := u.cross(Vector3.UP).normalized()
	var t := 0.15   # timber face width
	var d := 0.16   # its depth
	var at := func(x: float, y: float, z := 0.0) -> Vector3: return o + u * x + Vector3.UP * y + out * z
	var zc := 0.02 - d * 0.5
	# (Dec 17, Ted saw the lumber mill flicker round its windows: the rails lay in the plaster's own plane. Faces now
	# step out: plaster 0, rails 7 mm, braces 13 mm, posts 20 mm. The plates of a wall along z sit 6 mm further out of
	# the wall (the sole lower, the head higher), so two walls' plates crossing at a corner don't share their tops.)
	var zr := zc + 0.007
	var dp := 0.006 if absf(u.z) > 0.5 else 0.0
	# sole plate, head plate, the end posts
	var e8 := dp * 1.4   # (and they stop 8 mm short of the corner, inside the other wall's plates)
	_beam(k, at.call(e8, t * 0.5 - dp, zc), at.call(w - e8, t * 0.5 - dp, zc), d, t, tint, out)
	_beam(k, at.call(e8, h - t * 0.5 + dp, zc), at.call(w - e8, h - t * 0.5 + dp, zc), d, t, tint, out)
	for x: float in [t * 0.5, w - t * 0.5]:
		_beam(k, at.call(x, t, zc), at.call(x, h - t, zc), t, d, tint, out)
	var hx0 := t
	var hx1 := w - t
	var y0 := t
	var y1 := h - t
	match kind:
		"window", "door":
			var ww := minf(0.7, w - 0.8) if kind == "window" else minf(0.95, w - 0.6)
			var sill := 0.95 if kind == "window" else y0
			var head := minf(sill + 1.0, y1 - 0.35) if kind == "window" else minf(2.05, y1 - 0.3)
			var cx := w * 0.5
			for x: float in [cx - ww * 0.5 - t * 0.5, cx + ww * 0.5 + t * 0.5]:
				_beam(k, at.call(x, y0, zc), at.call(x, y1, zc), t * 0.85, d, tint, out)
			if kind == "window":
				_beam(k, at.call(hx0, sill - t * 0.4, zr), at.call(hx1, sill - t * 0.4, zr), d, t * 0.8, tint, out)
			_beam(k, at.call(hx0, head + t * 0.4, zr), at.call(hx1, head + t * 0.4, zr), d, t * 0.8, tint, out)
			var sx0 := cx - ww * 0.5 - t * 0.925
			var sx1 := cx + ww * 0.5 + t * 0.925
			# panels: the two sides, the strip under the sill, the strip above the head
			_panel(k, at.call(hx0, y0), u, Vector3.UP, sx0 - hx0, y1 - y0)
			_panel(k, at.call(sx1, y0), u, Vector3.UP, hx1 - sx1, y1 - y0)
			if kind == "window":
				_panel(k, at.call(sx0 + t * 0.85, y0), u, Vector3.UP, ww, sill - t * 0.8 - y0)
				# the casement: a dark pane behind a lattice, a little sill board
				_window_light(k, at.call(cx, sill, -0.1), u, ww, head - sill)
				_beam(k, at.call(cx - ww * 0.5 - 0.06, sill - 0.04, 0.05), at.call(cx + ww * 0.5 + 0.06, sill - 0.04, 0.05), 0.1, 0.04, tint.darkened(0.1), Vector3.UP)
			else:
				_door(k, at.call(cx, y0 - t, 0.02), u, ww, head - y0 + t, 0.06, tint.lightened(0.05))
			_panel(k, at.call(sx0 + t * 0.85, head + t * 0.8), u, Vector3.UP, ww, y1 - head - t * 0.8)
		_:
			var mid := y0 + (y1 - y0) * 0.48
			_beam(k, at.call(hx0, mid, zr), at.call(hx1, mid, zr), d, t * 0.8, tint, out)
			if w > 1.6:
				_beam(k, at.call(w * 0.5, y0, zc), at.call(w * 0.5, mid - t * 0.4, zc), t * 0.8, d, tint, out)
				_beam(k, at.call(w * 0.5, mid + t * 0.4, zc), at.call(w * 0.5, y1, zc), t * 0.8, d, tint, out)
			# braces from the posts' feet up to the rail (note #25, Dec 18: their square ends ran past the post, hung
			# over the sole and below the rail, and they stood proud of the rail. Now the foot is cut along the sole's
			# top, its edge in the corner of post and sole, the head along the rail's underside 3 cm short of the
			# middle stud, both let in; its face 7 mm behind the rail's, the plaster 7 mm further back again.)
			var wb := t * 0.7
			var ysl := t * 0.5 - dp + d * 0.5
			var xfar := w * 0.5 - (t * 0.4 + 0.03 if w > 1.6 else 0.03)
			for e in 2:
				var p := Vector2(hx0, ysl)
				var q := Vector2(xfar, mid - t * 0.4)
				for it in 4:
					var s := maxf(absf((q - p).normalized().y), 0.2)
					p.x = hx0 + wb * 0.5 / s
					q.x = xfar - wb * 0.5 / s
				_brace(k, o if e == 0 else o + u * w, u if e == 0 else -u, Vector3.UP, out, p, q, Vector2(1, 0), Vector2(1, 0), wb, d * 0.9, -d * 0.45, tint.darkened(0.04))
			_panel(k, at.call(hx0, y0, -0.007), u, Vector3.UP, hx1 - hx0, mid - t * 0.4 - y0)
			_panel(k, at.call(hx0, mid + t * 0.4, -0.007), u, Vector3.UP, hx1 - hx0, y1 - mid - t * 0.4)


# A small leaded casement set into a frame: the dark glass, lead cames in squares, the frame.
static func _window_light(k: Dictionary, c: Vector3, u: Vector3, w: float, h: float) -> void:
	var out := u.cross(Vector3.UP).normalized()
	var g := _s(k, "glass")
	P.grp(g)
	CP._quad(g, c - u * w * 0.5, c + u * w * 0.5, c + u * w * 0.5 + Vector3.UP * h, c - u * w * 0.5 + Vector3.UP * h, Color(0.08, 0.09, 0.1), out)
	var iron := _s(k, "iron")
	var nx := maxi(2, int(round(w / 0.12)))
	var ny := maxi(2, int(round(h / 0.15)))
	for i in range(1, nx):
		_box(iron, c + u * (-w * 0.5 + w * i / nx) + Vector3.UP * (h * 0.5) + out * 0.009, Vector3(0.008, h, 0.006), IRON, Basis(u, Vector3.UP, out))
	for j in range(1, ny):
		_box(iron, c + Vector3.UP * (h * j / ny) + out * 0.009, Vector3(w, 0.008, 0.006), IRON, Basis(u, Vector3.UP, out))
	# the reveal from the frame out to the timbers
	for e: float in [-1.0, 1.0]:
		_lq(k, c + u * (w * 0.5 * e), c + u * (w * 0.5 * e) + Vector3.UP * h, c + u * (w * 0.5 * e) + Vector3.UP * h + out * 0.12, c + u * (w * 0.5 * e) + out * 0.12, OAK_D, -u * e)
	_lq(k, c + Vector3.UP * h - u * w * 0.5, c + Vector3.UP * h + u * w * 0.5, c + Vector3.UP * h + u * w * 0.5 + out * 0.12, c + Vector3.UP * h - u * w * 0.5 + out * 0.12, OAK_D, Vector3.DOWN)
	# (Dec 14: the glass's and the reveal's backs on the same corners (closed sheets), for the inside: single sheets showed
	# nothing from there)
	P.grp(g)
	CP._quad(g, c - u * w * 0.5, c + u * w * 0.5, c + u * w * 0.5 + Vector3.UP * h, c - u * w * 0.5 + Vector3.UP * h, Color(0.08, 0.09, 0.1), -out)
	for e: float in [-1.0, 1.0]:
		var s := u * (w * 0.5 * e)
		_lq(k, c + s, c + s + Vector3.UP * h, c + s + Vector3.UP * h + out * 0.12, c + s + out * 0.12, OAK_D, u * e, 7.0)
	var top := c + Vector3.UP * h
	_lq(k, top - u * w * 0.5, top + u * w * 0.5, top + u * w * 0.5 + out * 0.12, top - u * w * 0.5 + out * 0.12, OAK_D, Vector3.UP, 7.0)


# The towers' framed upper storey. A: on the wall head, under a pyramid roof. B: inside a gallery that runs right round
# on cantilevered joists, with a balustrade, under one wide roof carried on corner posts; a flag on top.
static func _tower_storey(k: Dictionary, gallery: bool) -> void:
	var st := _s(k, "stone")
	var wall := 7.3
	# a moulded string course on the wall head, and its weathered top
	var rs := TR + 0.12
	for i in 6:
		var a0 := _hc(TR, i, wall - 0.3)
		var a1 := _hc(TR, i + 1, wall - 0.3)
		var b0 := _hc(rs, i, wall - 0.15)
		var b1 := _hc(rs, i + 1, wall - 0.15)
		var c0 := _hc(rs, i, wall)
		var c1 := _hc(rs, i + 1, wall)
		var mo := (a0 + a1) * 0.5 * Vector3(1, 0, 1)
		P.grp(st)
		CP._quad(st, a0, a1, b1, b0, _c(LIME, CUT), mo.normalized() - Vector3.UP)
		P.grp(st)
		CP._quad(st, b0, b1, c1, c0, _c(LIME.lightened(0.05), CUT), mo)
	var rt := 2.62 if gallery else 2.72
	var deck := 8.0 if gallery else wall
	var pts := PackedVector2Array()
	for i in 6:
		var c := _hc(rs, i, 0)
		pts.append(Vector2(c.x, c.z))
	S._prism(st, pts, wall - 0.002, wall + 0.0, _c(LIME_D, SLAB), PackedVector2Array(), 0.0, null, Color.WHITE, false)
	var top := 11.85 if gallery else 10.9
	if gallery:
		_gallery(k, deck)
	# the framed walls
	var kinds := ["window", "plain", "window", "plain", "door" if gallery else "window", "plain"]
	for i in 6:
		var c0 := _hc(rt, i, deck)
		var c1 := _hc(rt, i + 1, deck)
		var u := (c0 - c1).normalized()
		_framed(k, c1, u, rt, top - deck, kinds[i])
	# corner posts (one each, turned to bisect the corner)
	for i in 6:
		var c := _hc(rt + 0.005, i, deck)
		var out := Vector3(c.x, 0, c.z).normalized()
		_beam(k, c + Vector3.UP * 0.0 - out * 0.06, c + Vector3.UP * (top - deck) - out * 0.06, 0.2, 0.2, OAK, out)
	if gallery:
		_cone_roof(k, 6, 4.14, 10.9, 13.6, HEX0)
		_flag(k, Vector3(0, 13.5, 0), 14.91)
	else:
		_cone_roof(k, 6, 3.44, 10.9, 13.0, HEX0)
		# the soffit under the eaves, boarded
		for i in 6:
			var a0 := _hc(rt, i, top - 0.03)
			var a1 := _hc(rt, i + 1, top - 0.03)
			var b0 := _hc(3.4, i, top - 0.03)
			var b1 := _hc(3.4, i + 1, top - 0.03)
			_lq(k, a1, a0, b0, b1, OAK_D, Vector3.DOWN)
			_lq(k, a1, a0, b0, b1, OAK_D, Vector3.UP, 7.0)   # (Dec 14: its top too: the roof space over it shows from the storey)
		var iron := _s(k, "iron")
		P.lathe(iron, [[0.0, 12.88, Color(0.4, 0.42, 0.43)], [0.09, 12.92], [0.09, 12.96], [0.05, 13.0], [0.075, 13.04], [0.05, 13.08], [0.012, 13.1], [0.0, 13.15]], Vector3.ZERO, 12)


# B's gallery: joists out of the wall on braces, a boarded deck, posts at the corners up to the roof plate, a rail.
static func _gallery(k: Dictionary, deck: float) -> void:
	var rg := 3.56
	var pts := PackedVector2Array()
	for i in 6:
		var c := _hc(rg, i, 0)
		pts.append(Vector2(c.x, c.z))
	S._prism(_s(k, "planks"), pts, deck - 0.12, deck, _c(OAK, 1.0))
	for i in 6:
		var a0 := _hc(rg, i, deck - 0.12)
		var a1 := _hc(rg, i + 1, deck - 0.12)
		var out := ((a0 + a1) * 0.5 * Vector3(1, 0, 1)).normalized()
		# an edge board and the joists' ends
		_beam(k, a0 + out * 0.03 + Vector3.DOWN * 0.07, a1 + out * 0.03 + Vector3.DOWN * 0.07, 0.05, 0.26, OAK_D, out)
		for j in 3:
			var p := _hc(TR, i, 0).lerp(_hc(TR, i + 1, 0), (j + 0.5) / 3.0)
			var dir := Vector3(p.x, 0, p.z).normalized()
			var foot := Vector3(p.x, deck - 1.1, p.z) + dir * 0.02
			var tip := Vector3(p.x, deck - 0.2, p.z) + dir * (rg * 0.866 - TR * 0.866 * 0.92)
			_beam(k, Vector3(p.x, deck - 0.2, p.z) - dir * 0.2, tip, 0.12, 0.16, OAK)
			# its brace (note #25: square ends, one hanging under the joist and one over the corbel): the foot cut along
			# the corbel's top, its edge 2 cm off the wall, the head along the joist's underside, both let in
			var bq := Vector2(rg * 0.866 - TR * 0.866 * 0.92 - 0.12, deck - 0.28)
			var bp := Vector2(0.09, deck - 1.1)
			for it in 4:
				bp.x = 0.02 + 0.06 / maxf(absf((bq - bp).normalized().y), 0.2)
			_brace(k, Vector3(p.x, 0, p.z), dir, Vector3.UP, dir.cross(Vector3.UP), bp, bq, Vector2(1, 0), Vector2(1, 0), 0.12, 0.1, 0.0, OAK_D)
			_box(_s(k, "stone"), foot + Vector3.DOWN * 0.08 + dir * 0.06, Vector3(0.22, 0.16, 0.18), _c(LIME, CUT), Basis(dir.cross(Vector3.UP), Vector3.UP, -dir))
	# the posts at the corners, the roof plate, the balustrade
	var rp := 3.42
	for i in 6:
		var c := _hc(rp, i, deck)
		_post(k, c, 11.25 - deck, 0.18)
		var c1 := _hc(rp, i + 1, deck)
		_beam(k, c + Vector3.UP * (11.25 - deck - 0.09), c1 + Vector3.UP * (11.25 - deck - 0.09), 0.16, 0.18, OAK)
		# knee braces from post to plate (note #25: the head's square end hung under the plate. Now cut along the
		# plate's underside and the post, let into both; the foot 7 cm out from the post's axis, inside it whichever
		# way the hexagon's side runs past the square post)
		var along := (c1 - c).normalized()
		var hk := 11.25 - deck
		for e in 2:
			_brace(k, c if e == 0 else c1, along if e == 0 else -along, Vector3.UP, Vector3.UP.cross(along), Vector2(0.07, hk - 0.68), Vector2(0.59, hk - 0.18), Vector2(0, 1), Vector2(1, 0), 0.1, 0.1, 0.0, OAK_D)
		# hand rail, bottom rail, balusters
		_beam(k, c + Vector3.UP * 1.0 + along * 0.09, c1 + Vector3.UP * 1.0 - along * 0.09, 0.12, 0.07, OAK)
		_beam(k, c + Vector3.UP * 0.12 + along * 0.09, c1 + Vector3.UP * 0.12 - along * 0.09, 0.08, 0.07, OAK)
		var n := 12
		for j in range(1, n):
			var p := c.lerp(c1, float(j) / n)
			_beam(k, p + Vector3.UP * 0.155, p + Vector3.UP * 0.965, 0.045, 0.045, OAK.darkened(0.05), along)


# A flagpole from `base` up to y = top, with a blue swallowtail pennant.
static func _flag(k: Dictionary, base: Vector3, top: float) -> void:
	_beam(k, base, Vector3(base.x, top - 0.06, base.z), 0.07, 0.07, OAK_D, Vector3.FORWARD)
	P.lathe(_s(k, "iron"), [[0.0, top - 0.07, Color(0.42, 0.42, 0.4)], [0.06, top - 0.05], [0.06, top - 0.03], [0.0, top]], Vector3(base.x, 0, base.z), 10)
	var cl := _s(k, "cloth")
	var n := 12
	for i in n:
		var f0 := float(i) / n
		var f1 := float(i + 1) / n
		var y := top - 0.15
		var hgt0 := 0.5 * (1.0 - f0 * 0.55)
		var hgt1 := 0.5 * (1.0 - f1 * 0.55)
		var w0 := sin(f0 * 7.0) * 0.06 * f0
		var w1 := sin(f1 * 7.0) * 0.06 * f1
		var p0 := Vector3(base.x + 0.04 + f0 * 1.1, y, base.z + w0)
		var p1 := Vector3(base.x + 0.04 + f1 * 1.1, y, base.z + w1)
		var cut0 := 0.0 if f0 < 0.75 else (f0 - 0.75) * 4.0 * 0.5
		var cut1 := 0.0 if f1 < 0.75 else (f1 - 0.75) * 4.0 * 0.5
		var col := BLUE if (i % 6) != 1 else Color(0.8, 0.72, 0.5)
		for half: Array in [[0.0, 0.5 - cut0 * 0.5, 0.5 - cut1 * 0.5], [0.5 + cut0 * 0.5, 1.0, 1.0]]:
			var a0: float = half[0]
			var b0: float = half[1]
			var b1: float = half[2]
			var a1 := a0 if a0 < 0.1 else 0.5 + cut1 * 0.5
			CP._quad(cl, p0 + Vector3.DOWN * hgt0 * a0, p1 + Vector3.DOWN * hgt1 * a1, p1 + Vector3.DOWN * hgt1 * b1, p0 + Vector3.DOWN * hgt0 * b0, col, Vector3.BACK)


# A mangonel on the base tower's roof, cocked: two trestles, a torsion skein of rope between them, the arm wound down
# toward the back with its cup out past the parapet, a windlass at the front with two hand wheels. On sole beams that
# spread its weight over the boards.
static func _mangonel(k: Dictionary) -> void:
	var y := 8.4
	var fx := 0.72
	for sx: float in [-fx, fx]:
		_beam(k, Vector3(sx, y + 0.12, -1.7), Vector3(sx, y + 0.12, 1.7), 0.22, 0.24, OAK)
		# the upright, the raking struts, a short cross piece
		_beam(k, Vector3(sx, y + 0.24, 0.3), Vector3(sx, 11.6, 0.3), 0.22, 0.22, OAK, Vector3.FORWARD)
		# (note #25: their square ends hung off the sole's top and short of the upright's face; now cut along both)
		for e: float in [-1.0, 1.0]:
			_brace(k, Vector3(sx, 0, 0.3), Vector3.BACK * e, Vector3.UP, Vector3.RIGHT, Vector2(1.85 if e < 0.0 else 1.25, y + 0.24), Vector2(0.11, 10.6), Vector2(1, 0), Vector2(0, 1), 0.16, 0.16, 0.0, OAK_D)
		_beam(k, Vector3(sx, 9.55, -0.9), Vector3(sx, 9.55, 1.1), 0.14, 0.14, OAK_D)
	for z: float in [-1.45, 1.45]:
		_beam(k, Vector3(-fx - 0.11, y + 0.2, z), Vector3(fx + 0.11, y + 0.2, z), 0.2, 0.16, OAK_D)
	# the stop beam on top, padded where the arm strikes
	_beam(k, Vector3(-fx - 0.2, 11.68, 0.3), Vector3(fx + 0.2, 11.68, 0.3), 0.22, 0.2, OAK)
	var cl := _s(k, "rope")
	P.blob(cl, Vector3(0, 11.38, 0.3), Vector3(0.32, 0.13, 0.17), Color(0.55, 0.48, 0.36), 0.15)
	# the skein: rope wound round and round between the uprights, a bar through it each side (the windlass that twists it)
	var piv := Vector3(0, 10.45, 0.3)
	var rope := _s(k, "rope")
	P.grp(rope)
	for j in 9:
		var r := 0.2 + 0.006 * (j % 3)
		var pts := []
		var x := -fx + 0.12 + (fx * 2.0 - 0.24) * j / 8.0
		for q in 15:
			var a := TAU * q / 14.0
			pts.append(piv + Vector3(x + sin(a) * 0.02, cos(a) * r, sin(a) * r))
		P.tube(rope, pts, 0.03, ROPE.darkened(0.06 * (j % 2)), 6)
	var iron := _s(k, "iron")
	for sx: float in [-1.0, 1.0]:
		_rod(iron, [piv + Vector3(sx * (fx - 0.1), 0, 0), piv + Vector3(sx * (fx + 0.22), 0, 0)], 0.07, IRON, 12)
		_beam(k, piv + Vector3(sx * (fx + 0.16), -0.35, -0.35), piv + Vector3(sx * (fx + 0.16), 0.35, 0.35), 0.08, 0.1, OAK_D, Vector3.RIGHT)
	# the arm, wound down: from the skein back and a little up to the cup, which overhangs the back of the tower
	var cup := Vector3(0, 10.78, -3.92)
	_beam(k, piv + Vector3(0, 0.02, 0.18), cup + Vector3(0, -0.02, 0.32), 0.2, 0.22, OAK, Vector3.UP)
	for f: float in [0.2, 0.45, 0.7]:   # iron bands round it
		var p := (piv + Vector3(0, 0.02, 0.18)).lerp(cup + Vector3(0, -0.02, 0.32), f)
		_box(iron, p, Vector3(0.23, 0.25, 0.05), IRON, Basis.looking_at((cup - piv).normalized(), Vector3.UP))
	# the cup: a turned oak bowl on the arm's end, iron-strapped
	P.lathe(iron, [[0.0, -0.18, RUST], [0.3, -0.16], [0.44, -0.02], [0.46, 0.08], [0.42, 0.09, IRON], [0.36, 0.0], [0.2, -0.08], [0.0, -0.1]], cup + Vector3(0, 0.12, 0), 20)
	# the windlass at the front: a drum on the sole beams, a hand wheel each end, the rope up to the arm
	var dr := Vector3(0, y + 0.85, 1.15)
	_rod(rope, [dr + Vector3(-fx + 0.1, 0, 0), dr + Vector3(fx - 0.1, 0, 0)], 0.13, ROPE.darkened(0.1), 14)
	for sx: float in [-1.0, 1.0]:
		_beam(k, Vector3(sx * fx, y + 0.24, 1.15), Vector3(sx * fx, dr.y + 0.12, 1.15), 0.14, 0.16, OAK_D, Vector3.FORWARD)
		_rod(iron, [dr + Vector3(sx * (fx - 0.12), 0, 0), dr + Vector3(sx * (fx + 0.32), 0, 0)], 0.045, IRON, 10)
		var hub := dr + Vector3(sx * (fx + 0.24), 0, 0)
		var rim := []
		for q in 25:
			var a := TAU * q / 24.0
			rim.append(hub + Vector3(0, cos(a) * 0.5, sin(a) * 0.5))
		P.tube(_s(k, "rope"), rim, 0.035, OAK_D, 6)
		for s in 6:
			var a := TAU * s / 6.0
			_beam(k, hub + Vector3(0, cos(a), sin(a)) * 0.08, hub + Vector3(0, cos(a), sin(a)) * 0.48, 0.05, 0.05, OAK_D, Vector3.RIGHT)
	P.tube(rope, [dr + Vector3(0, 0.13, 0), dr + Vector3(0, 0.3, -0.4), cup + Vector3(0, -0.1, 2.2)], 0.018, ROPE, 6)
	# a few stones ready by it
	for i in 4:
		var at := Vector3(-1.35 + 0.12 * i, y + 0.17, -0.6 + 0.33 * (i % 2))
		P.blob(_s(k, "stone"), at + Vector3.DOWN * 0.17, Vector3(0.19, 0.17, 0.18), _c(LIME_D.darkened(0.1 * (i % 3)), SLAB), 0.12, i * 1.7)


# ---------------------------------------------------------------- (still to come)


# ---------------------------------------------------------------- bridges

# Built along x (12 m) and turned to KayKit's diagonal. The deck's height along it is KayKit's, measured: flat over
# the middle 6 m, then falling to the ends; the parapets' coping stands 30 cm over it.
const DECK := [[0.0, 7.2], [3.0, 7.2], [3.46, 7.1], [3.92, 6.9], [4.38, 6.7], [4.85, 6.4], [5.31, 6.1], [5.77, 5.8], [6.0, 5.65]]
const BL := 6.0        # half its length
const BW := 1.155      # half its width: the string course and the plinth
const BF := 1.08       # the spandrel walls' faces
const BP0 := 0.74      # the parapets' inner faces
const BP1 := 1.1       # ...and outer
const ARCH_X := 1.9    # two tall arches through it, as KayKit's
const ARCH_R := 0.85
const ARCH_SPRING := 5.4


static func _deck(x: float) -> float:
	x = absf(x)
	for i in DECK.size() - 1:
		if x <= DECK[i + 1][0]:
			return lerpf(DECK[i][1], DECK[i + 1][1], (x - DECK[i][0]) / (DECK[i + 1][0] - DECK[i][0]))
	return DECK[DECK.size() - 1][1]


static func _bridge_body(k: Dictionary, worn: bool) -> void:
	var st := _s(k, "stone")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4021 if worn else 1187
	var wall := _c(LIME, ROWS)
	var n := 48
	var xs := []
	for i in n + 1:
		xs.append(-BL + 2.0 * BL * i / n)
	var spandrel := func(x: float) -> float: return _deck(x) - 0.28
	# the spandrel walls, the arches cut through (their soffits drawn from the +z face right through)
	for sgn: float in [1.0, -1.0]:
		var shape := PackedVector2Array([Vector2(0, 0), Vector2(2.0 * BL, 0)])
		for i in range(n, -1, -1):
			shape.append(Vector2(xs[i] + BL, spandrel.call(xs[i])))
		var holes := []
		for ax: float in [-ARCH_X, ARCH_X]:
			holes.append(_opening(BL + ax, ARCH_R * 2.0, -0.3, ARCH_SPRING + ARCH_R, "round"))
		var o := Vector3(-BL * sgn, 0, BF * sgn)
		_face_shape(st, o, Vector3.RIGHT * sgn, Vector3.UP, shape, holes, wall, 2.0 * BF if sgn > 0.0 else 0.0, _c(LIME_D, ROWS))
	# the ends (against the banks), up to the deck
	for sx: float in [1.0, -1.0]:
		_face(st, Vector3(BL * sx, 0, BF * sx), Vector3(0, 0, -sx), Vector3.UP, 2.0 * BF, _deck(BL), [], wall)
	# under it, between the arches
	for seg: Array in [[-BL, -ARCH_X - ARCH_R], [-ARCH_X + ARCH_R, ARCH_X - ARCH_R], [ARCH_X + ARCH_R, BL]]:
		P.grp(st)
		CP._quad(st, Vector3(seg[0], 0, -BF), Vector3(seg[1], 0, -BF), Vector3(seg[1], 0, BF), Vector3(seg[0], 0, BF), wall.darkened(0.3), Vector3.DOWN)
	var dressed := _c(LIME.lightened(0.06), SLAB)
	for sgn: float in [1.0, -1.0]:
		# a chamfered plinth course along the foot, broken by the arches
		for seg: Array in [[-BL, -ARCH_X - ARCH_R], [-ARCH_X + ARCH_R, ARCH_X - ARCH_R], [ARCH_X + ARCH_R, BL]]:
			var x0: float = seg[0]
			var x1: float = seg[1]
			_hexa(st, [Vector3(x0, 0, BF * sgn), Vector3(x1, 0, BF * sgn), Vector3(x1, 0, BW * sgn), Vector3(x0, 0, BW * sgn)],
					[Vector3(x0, 0.5, BF * sgn), Vector3(x1, 0.5, BF * sgn), Vector3(x1, 0.42, BW * sgn), Vector3(x0, 0.42, BW * sgn)], _c(LIME_D, ROWS), "b0")
		# the arches' rings of voussoirs, a key at the crown, imposts at the springing
		for ax: float in [-ARCH_X, ARCH_X]:
			var c := Vector3(ax, ARCH_SPRING, 0)
			var nv := 13
			for i in nv:
				var a0 := PI * i / nv + 0.004
				var a1 := PI * (i + 1) / nv - 0.004
				var key := i == nv / 2
				var r1 := ARCH_R + (0.5 if key else 0.38 + 0.06 * rng.randf())
				var proud := (0.06 if key else 0.035)
				var ring := func(a: float, r: float, z: float) -> Vector3: return c + Vector3(cos(a) * r, sin(a) * r, z * sgn)
				_hexa(st, [ring.call(a0, ARCH_R, BF), ring.call(a1, ARCH_R, BF), ring.call(a1, r1, BF), ring.call(a0, r1, BF)],
						[ring.call(a0, ARCH_R, BF + proud), ring.call(a1, ARCH_R, BF + proud), ring.call(a1, r1, BF + proud), ring.call(a0, r1, BF + proud)],
						_c(LIME.lightened(0.04 + 0.05 * rng.randf()), SLAB), "b")
			for sx: float in [-1.0, 1.0]:
				_box(st, Vector3(ax + sx * (ARCH_R + 0.17), ARCH_SPRING - 0.1, (BF + 0.03) * sgn), Vector3(0.44, 0.2, 0.06), dressed)
		# the string course under the parapet: stones half a metre long, a hair apart
		var sc := []
		var at := -BL
		while at < BL - 0.01:
			var l := minf(0.5 + 0.2 * rng.randf(), BL - at)
			if BL - (at + l) < 0.2:
				l = BL - at
			sc.append([at, at + l])
			at += l
		for p: Array in sc:
			var x0: float = p[0] + (0.004 if p[0] > -BL + 0.01 else 0.0)
			var x1: float = p[1] - (0.004 if p[1] < BL - 0.01 else 0.0)
			var y0: float = spandrel.call(x0)
			var y1: float = spandrel.call(x1)
			_hexa(st, [Vector3(x0, y0, 0.9 * sgn), Vector3(x1, y1, 0.9 * sgn), Vector3(x1, y1, BW * sgn), Vector3(x0, y0, BW * sgn)],
					[Vector3(x0, y0 + 0.15, 0.9 * sgn), Vector3(x1, y1 + 0.15, 0.9 * sgn), Vector3(x1, y1 + 0.12, BW * sgn), Vector3(x0, y0 + 0.12, BW * sgn)], dressed)   # (Dec 14: its back drawn too: it shows where B has lost a coping stone)
		# the parapet wall
		for i in n:
			var x0: float = xs[i]
			var x1: float = xs[i + 1]
			if absf(x0) > BL - 0.45 + 0.01 and absf(x1) > BL - 0.45 + 0.01:
				continue
			x0 = clampf(x0, -BL + 0.45, BL - 0.45)
			x1 = clampf(x1, -BL + 0.45, BL - 0.45)
			var b0: float = spandrel.call(x0) + 0.12
			var b1: float = spandrel.call(x1) + 0.12
			var t0 := _deck(x0) + 0.18
			var t1 := _deck(x1) + 0.18
			_hexa(st, [Vector3(x0, b0, BP0 * sgn), Vector3(x1, b1, BP0 * sgn), Vector3(x1, b1, BP1 * sgn), Vector3(x0, b0, BP1 * sgn)],
					[Vector3(x0, t0, BP0 * sgn), Vector3(x1, t1, BP0 * sgn), Vector3(x1, t1, BP1 * sgn), Vector3(x0, t0, BP1 * sgn)], wall, "b13" + ("" if worn else "t"))
		# its coping, stone by stone, weathered to shed the rain outward
		var cs := []
		at = -BL + 0.45
		while at < BL - 0.46:
			var l := minf(0.55 + 0.25 * rng.randf(), BL - 0.45 - at)
			if BL - 0.45 - (at + l) < 0.25:
				l = BL - 0.45 - at
			cs.append([at, at + l])
			at += l
		for j in cs.size():
			var p: Array = cs[j]
			if worn and ((sgn > 0.0 and (j == 3 or j == 4)) or (sgn < 0.0 and j == cs.size() - 6)):
				continue   # (gone: one lies in the grass under the bridge)
			var x0: float = p[0] + 0.005
			var x1: float = p[1] - 0.005
			var y0 := _deck(x0)
			var y1 := _deck(x1)
			var tilt := -rng.randf() * 0.012
			_hexa(st, [Vector3(x0, y0 + 0.18, (BP0 - 0.03) * sgn), Vector3(x1, y1 + 0.18, (BP0 - 0.03) * sgn), Vector3(x1, y1 + 0.18, (BP1 + 0.035) * sgn), Vector3(x0, y0 + 0.18, (BP1 + 0.035) * sgn)],
					[Vector3(x0, y0 + 0.3 + tilt, (BP0 - 0.03) * sgn), Vector3(x1, y1 + 0.3, (BP0 - 0.03) * sgn), Vector3(x1, y1 + 0.27, (BP1 + 0.035) * sgn), Vector3(x0, y0 + 0.27 + tilt, (BP1 + 0.035) * sgn)],
					_c(LIME.lightened(0.03 * rng.randf()), SLAB))
		# a terminal pier at each end of the parapet, capped
		for sx: float in [-1.0, 1.0]:
			var xa := (BL - 0.45) * sx
			var xb := BL * sx
			var y0 := _deck(BL) - 0.4
			var y1 := 6.12
			var z0 := 0.72 * sgn
			var z1 := BW * sgn
			_hexa(st, [Vector3(xa, y0, z0), Vector3(xb, y0, z0), Vector3(xb, y0, z1), Vector3(xa, y0, z1)],
					[Vector3(xa, y1, z0), Vector3(xb, y1, z0), Vector3(xb, y1, z1), Vector3(xa, y1, z1)], wall)   # (Dec 14: its foot drawn: it stands proud of the wall)
			var m := Vector3((xa + xb) * 0.5, y1 + 0.1, (z0 + z1) * 0.5)
			var inset := 0.03
			_hexa(st, [Vector3(xa - sx * inset, y1, z0 - sgn * inset), Vector3(xb + sx * 0.0, y1, z0 - sgn * inset), Vector3(xb, y1, z1), Vector3(xa - sx * inset, y1, z1)],
					[m + Vector3(-0.12 * sx, 0, -0.1 * sgn), m + Vector3(0.12 * sx, 0, -0.1 * sgn), m + Vector3(0.12 * sx, 0, 0.1 * sgn), m + Vector3(-0.12 * sx, 0, 0.1 * sgn)], dressed)   # (Dec 14: its underside drawn, it overhangs the pier; its top ring turned the way its foot runs, three of the four were twisted)
		# iron tie plates on the spandrel over the middle pier (the walls tied through against spreading)
		var iron := _s(k, "iron")
		for d: float in [-1.0, 1.0]:
			_box(iron, Vector3(0, 4.25, (BF + 0.012) * sgn), Vector3(0.62, 0.05, 0.02), RUST, Basis(Vector3(0, 0, 1), deg_to_rad(45.0 * d)))
		_rod(iron, [Vector3(0, 4.25, (BF + 0.005) * sgn), Vector3(0, 4.25, (BF + 0.05) * sgn)], 0.03, RUST)
	# the deck: flagstones between the parapets, following its rise and fall
	var fl := _s(k, "flag")
	for i in n:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		P.grp(fl)
		CP._quad(fl, Vector3(x0, _deck(x0), -BP0), Vector3(x1, _deck(x1), -BP0), Vector3(x1, _deck(x1), BP0), Vector3(x0, _deck(x0), BP0), Color(0.47, 0.44, 0.4), Vector3.UP)
	# weeds in the arches' shade and along the deck's edges; on B one in the gap of a lost coping stone, and that
	# stone lying under an arch
	var leaf_seed := 11 if worn else 3
	for e: Array in [[-ARCH_X - 0.3, 0.0, 0.62, 0.42], [-ARCH_X + 0.35, 0.0, -0.55, 0.3], [ARCH_X + 0.2, 0.0, 0.7, 0.38], [ARCH_X - 0.4, 0.0, -0.8, 0.28], [-3.6, _deck(3.6), BP0 - 0.04, 0.2], [2.2, 7.2, -BP0 + 0.04, 0.18], [4.9, _deck(4.9), -BP0 + 0.04, 0.16]]:
		S._weed(k, Vector3(e[0], e[1], e[2]), e[3], leaf_seed)
		leaf_seed += 7
	if worn:
		S._weed(k, Vector3(-2.9, _deck(2.9) + 0.18, 0.92), 0.14, 41)
		_box(st, Vector3(-ARCH_X + 0.15, 0.06, 0.25), Vector3(0.62, 0.12, 0.42), _c(LIME, SLAB), Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.1))


# ---------------------------------------------------------------- the yard: things a building site has lying about

const NEW_OAK := Color(0.58, 0.47, 0.35)     # oak hewn this year: the building sites' frames
const ASHLAR := Color(0.6, 0.58, 0.54)      # fresh-dressed stone from the quarry
const SOIL := Color(0.36, 0.27, 0.19, 0.7)  # (the land shader: soil)
const GRASS := Color(0.31, 0.43, 0.18, 1.0)
const ROCK := Color(0.55, 0.55, 0.54, 0.4)
const SCREE := Color(0.5, 0.48, 0.45, 0.15)
const UP := Vector3.UP


# Copy every bucket of `src` into k, moved by xf (normals, UVs and smoothing groups kept).
static func _merge(k: Dictionary, src: Dictionary, xf: Transform3D) -> void:
	for m: String in src:
		var arr: Array = (src[m] as SurfaceTool).commit_to_arrays()
		if arr[Mesh.ARRAY_VERTEX] == null:
			continue
		var dst := _s(k, m)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nr = arr[Mesh.ARRAY_NORMAL]
		var cl = arr[Mesh.ARRAY_COLOR]
		var uv = arr[Mesh.ARRAY_TEX_UV]
		var uv2 = arr[Mesh.ARRAY_TEX_UV2]
		var order = arr[Mesh.ARRAY_INDEX]
		var count: int = (order as PackedInt32Array).size() if order != null else v.size()
		for q in count:
			var i: int = (order as PackedInt32Array)[q] if order != null else q
			if m in OWN_NORMALS:
				if nr != null:
					dst.set_normal((xf.basis * (nr as PackedVector3Array)[i]).normalized())
				if uv != null:
					dst.set_uv((uv as PackedVector2Array)[i])
				if uv2 != null:
					dst.set_uv2((uv2 as PackedVector2Array)[i])
			else:
				var g := int((uv2 as PackedVector2Array)[i].x) if uv2 != null else 0
				dst.set_smooth_group(g)
				dst.set_uv2(Vector2(g, 0))
			if cl != null:
				dst.set_color((cl as PackedColorArray)[i])
			dst.add_vertex(xf * v[i])
		if not m in OWN_NORMALS:
			P.grp0(dst)


# A rubble heap (refined_rubble.gd), its ridge along x from ridge[0][0], `size.z` across; moved by xf.
static func _rubble(k: Dictionary, kind: String, size: Vector3, ridge: Array, seed: int, xf: Transform3D) -> void:
	var tmp := {}
	Rubble.build(tmp, kind, size, ridge, seed)
	_merge(k, tmp, xf)


# Squared timbers stacked flat along `dir`: ln long, `wid` across, from `base` up to `top`, layer on layer with
# stickers between (to let the air through as they season), on two bearers if they lie on the ground.
static func _timber_stack(k: Dictionary, c: Vector3, dir: Vector3, ln: float, wid: float, top: float, rng: RandomNumberGenerator, tint := NEW_OAK, base := 0.0) -> void:
	dir = dir.normalized()
	var side := UP.cross(dir).normalized()
	var y := base
	var stick := 0.03
	if base <= 0.0:
		for f: float in [-0.33, 0.33]:
			_beam(k, c + dir * ln * f - side * wid * 0.5 + UP * 0.05, c + dir * ln * f + side * wid * 0.5 + UP * 0.05, 0.12, 0.1, GREY_WOOD.darkened(0.2))
		y = 0.1
	else:
		for f: float in [-0.38, 0.0, 0.38]:
			_beam(k, c + dir * ln * f - side * wid * 0.5 + UP * (y + stick * 0.5), c + dir * ln * f + side * wid * 0.5 + UP * (y + stick * 0.5), 0.045, stick, PINE.darkened(0.15))
		y += stick
	var n := maxi(1, int(round((top - y) / 0.26)))
	var t := (top - y - (n - 1) * stick) / n
	for L in n:
		var cnt := maxi(1, int(round(wid / (t * 1.1))))
		var bw := wid / cnt
		for i in cnt:
			var ctr := c + side * (-wid * 0.5 + bw * (i + 0.5)) + dir * rng.randf_range(-0.05, 0.05) + UP * (y + t * 0.5)
			_beam(k, ctr - dir * ln * 0.5, ctr + dir * ln * 0.5, bw - 0.014, t, tint.darkened(rng.randf() * 0.14))
		y += t
		if L < n - 1:
			for f: float in [-0.38, 0.0, 0.38]:
				_beam(k, c + dir * ln * f - side * wid * 0.5 + UP * (y + stick * 0.5), c + dir * ln * f + side * wid * 0.5 + UP * (y + stick * 0.5), 0.045, stick, PINE.darkened(0.15))
			y += stick


# Round logs with their bark on, stacked: n_per[layer] logs a layer, each layer bedded in the hollows of the last.
static func _log_stack(k: Dictionary, c: Vector3, dir: Vector3, ln: float, r: float, n_per: Array, rng: RandomNumberGenerator) -> void:
	dir = dir.normalized()
	var side := UP.cross(dir).normalized()
	var y := r
	for L in n_per.size():
		var n: int = n_per[L]
		for i in n:
			var off := (i - (n - 1) * 0.5) * r * 2.0
			var rr := r * rng.randf_range(0.9, 1.0)
			var ctr := c + side * off + UP * (y - (r - rr)) + dir * rng.randf_range(-0.12, 0.12)
			_log(k, ctr - dir * ln * 0.5, ctr + dir * ln * rng.randf_range(0.42, 0.5), rr)
		y += r * 1.732


# A log from a to b, bark on, sawn ends.
static func _log(k: Dictionary, a: Vector3, b: Vector3, r: float, dead := false) -> void:
	var st := _s(k, "timber")
	var seed := _next_seed()
	var col := Color(0.33, 0.25, 0.18, 0.5 if dead else 1.0)
	var mid := (a + b) * 0.5 + Vector3(0, 0.01, 0)
	var last: Array = T.trunk(st, [a, mid, b], [r, r * 0.97, r * 0.93], col, seed, 12, 0.0, 5, 0.05)
	T.cap(st, a, a - b, T.first_ring, col, seed)
	T.cap(st, b, b - a, last, col, seed + 0.5)


# Dressed blocks stacked in courses: footprint sx by sz round c (on the ground or on `base`), turned yaw, up to `top`;
# each course `inset` in from the one under it. A few gone from the top course.
static func _ashlar(k: Dictionary, c: Vector3, yaw: float, sx: float, sz: float, top: float, courses: int, rng: RandomNumberGenerator, inset := 0.0, base := 0.0) -> void:
	var st := _s(k, "stone")
	var bas := Basis(UP, yaw)
	var h := (top - base) / courses
	for L in courses:
		var w := sx - inset * L * 2.0
		var d := sz - inset * L * 2.0
		var nx := maxi(1, int(round(w / 0.66)))
		var nz := maxi(1, int(round(d / 0.46)))
		for i in nx:
			for j in nz:
				if L == courses - 1 and courses > 1 and rng.randf() < 0.12:
					continue
				var p := Vector3(-w * 0.5 + w * (i + 0.5) / nx, base + h * (L + 0.5), -d * 0.5 + d * (j + 0.5) / nz)
				Rubble._stone(st, Transform3D(bas * Basis(UP, rng.randf_range(-0.025, 0.025)), c + bas * p), Vector3(w / nx - 0.02, h - 0.006, d / nz - 0.02), _c(ASHLAR.darkened(rng.randf() * 0.14), CUT), rng, 0.014)


# A board crate standing on the ground at c: s its size, turned yaw. Its sides and lid board by board (faces only:
# a crate is closed), corner battens and a middle one.
static func _crate(k: Dictionary, c: Vector3, s: Vector3, yaw: float, tint := PINE) -> void:
	var bas := Basis(UP, yaw)
	var hx := bas.x * s.x * 0.5
	var hz := bas.z * s.z * 0.5
	var n := maxi(2, int(round(s.y / 0.16)))
	for i in n:
		var y0 := s.y * i / n
		var y1 := s.y * (i + 1) / n
		var tn := tint.darkened(_h(i, s.x) * 0.14)
		for f in 4:
			var out: Vector3 = [hz, -hz, hx, -hx][f]
			var side: Vector3 = [hx, hx, hz, hz][f]
			var o := c + out
			_lq(k, o - side + UP * y0, o + side + UP * y0, o + side + UP * y1, o - side + UP * y1, tn.darkened(0.05 * (f / 2)), out)
	var nl := maxi(2, int(round(s.z / 0.17)))
	for j in nl:
		var z0 := -1.0 + 2.0 * j / nl
		var z1 := -1.0 + 2.0 * (j + 1) / nl
		var o := c + UP * s.y
		_lq(k, o - hx + hz * z0, o + hx + hz * z0, o + hx + hz * z1, o - hx + hz * z1, tint.darkened(_h(j, 3.0) * 0.12), UP)
	# (Dec 14, test_faces: its bottom too; a barrow's tray stood open underneath)
	_lq(k, c - hx - hz, c + hx - hz, c + hx + hz, c - hx + hz, tint.darkened(0.3), Vector3.DOWN, 9.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := c + hx * sx * (1.0 - 0.09 / s.x) + hz * sz + bas.z * sz * 0.011
			_beam(k, p + UP * 0.01, p + UP * (s.y - 0.01), 0.07, 0.022, tint.darkened(0.2), bas.z * sz)
		var m := c + hx * sx + bas.x * sx * 0.011
		_beam(k, m + UP * 0.03, m + UP * (s.y - 0.03), 0.07, 0.022, tint.darkened(0.2), bas.x * sx)


# A coopered barrel standing at c: staves bellied out, iron hoops, a head.
static func _barrel(k: Dictionary, c: Vector3, r: float, h: float, tint := OAK, hoops := 4) -> void:
	var n := 16
	var bul := r * 1.1
	var ring := func(i: int, rr: float, y: float) -> Vector3: return c + Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)) * rr + UP * y
	for i in n:
		var tn := tint.darkened(_h(i, r) * 0.16)
		var out := Vector3(cos(TAU * (i + 0.5) / n), 0, sin(TAU * (i + 0.5) / n))
		var ys := [0.0, h * 0.25, h * 0.5, h * 0.75, h]
		for j in 4:
			var ra := lerpf(r, bul, sin(PI * float(ys[j]) / h))
			var rb := lerpf(r, bul, sin(PI * float(ys[j + 1]) / h))
			_lq(k, ring.call(i, ra, ys[j]), ring.call(i + 1, ra, ys[j]), ring.call(i + 1, rb, ys[j + 1]), ring.call(i, rb, ys[j + 1]), tn, out)
	var head := []
	for i in n:
		head.append(ring.call(i, r - 0.025, h - 0.03))
	_wpoly(k, head, tint.darkened(0.1))
	for i in n:   # (the chime: the staves' ends standing above the head)
		_lq(k, ring.call(i, r - 0.025, h - 0.03), ring.call(i + 1, r - 0.025, h - 0.03), ring.call(i + 1, r - 0.025, h), ring.call(i, r - 0.025, h), tint.darkened(0.25), -Vector3(cos(TAU * (i + 0.5) / n), 0, sin(TAU * (i + 0.5) / n)))
		_lq(k, ring.call(i, r - 0.025, h), ring.call(i + 1, r - 0.025, h), ring.call(i + 1, r, h), ring.call(i, r, h), tint.darkened(0.1), UP)
	var iron := _s(k, "iron")
	for j in hoops:
		var f: float = [0.08, 0.3, 0.7, 0.92][j] if hoops == 4 else [0.15, 0.85][j]
		var rr := lerpf(r, bul, sin(PI * f)) + 0.006
		var hp := []
		for i in 21:
			var a := TAU * i / 20.0
			hp.append(c + Vector3(cos(a) * rr, h * f, sin(a) * rr))
		P.grp(iron)
		P.tube(iron, hp, 0.008, IRON, 4)
	P.grp0(iron)


# A flat polygon of lumber (a barrel's head, a table top): pts round it, facing up (or `n`).
static func _wpoly(k: Dictionary, pts: Array, tint: Color, n := Vector3.UP) -> void:
	var st := _s(k, "lumber")
	var c := Vector3.ZERO
	for p: Vector3 in pts:
		c += p / pts.size()
	var u := ((pts[0] as Vector3) - c).normalized()
	var s := _next_seed()
	for i in pts.size():
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % pts.size()]
		var tri := [c, a, b] if (a - c).cross(b - c).dot(n) < 0.0 else [c, b, a]
		for p: Vector3 in tri:
			st.set_normal(n)
			st.set_color(_c(tint, 1.0))
			st.set_uv(Vector2((p - c).dot(u), (p - c).dot(n.cross(u))))
			st.set_uv2(Vector2(s, 0))
			st.add_vertex(p)


# A ladder from foot a to top b, w wide: two rails and rungs every 28 cm.
static func _ladder(k: Dictionary, a: Vector3, b: Vector3, w: float, tint := GREY_WOOD) -> void:
	var along := (b - a).normalized()
	var side := along.cross(UP).normalized() if absf(along.y) < 0.99 else Vector3.RIGHT
	var face := side.cross(along).normalized()
	for sg: float in [-1.0, 1.0]:
		_beam(k, a + side * sg * w * 0.5, b + side * sg * w * 0.5, 0.055, 0.075, tint, face)
	var n := int((b - a).length() / 0.28)
	for i in range(1, n):
		var p := a + (b - a) * (float(i) / n)
		_beam(k, p - side * w * 0.5, p + side * w * 0.5, 0.035, 0.035, tint.darkened(0.08), face)


# A trestle: a top beam on four splayed legs, at c (on the ground), along dir.
static func _sawhorse(k: Dictionary, c: Vector3, dir: Vector3, ln := 1.1, h := 0.72) -> void:
	dir = dir.normalized()
	var side := UP.cross(dir)
	_beam(k, c - dir * ln * 0.5 + UP * (h - 0.05), c + dir * ln * 0.5 + UP * (h - 0.05), 0.1, 0.1, GREY_WOOD)
	for e: float in [-0.38, 0.38]:
		for sg: float in [-1.0, 1.0]:
			_beam(k, c + dir * ln * e + side * sg * 0.3 + dir * signf(e) * 0.06, c + dir * ln * e + UP * (h - 0.08) + side * sg * 0.04, 0.06, 0.06, GREY_WOOD.darkened(0.1), dir)


# A sack of something, slumped where it was dropped.
static func _sack(k: Dictionary, c: Vector3, r: float, seed: float) -> void:
	var st := _s(k, "cloth")
	P.grp(st)
	P.blob(st, c, Vector3(r * 1.05, r * 0.66, r * 0.92), Color(0.6, 0.53, 0.4), 0.25, seed)
	P.blob(st, c + UP * r * 1.15, Vector3(r * 0.32, r * 0.3, r * 0.3), Color(0.56, 0.49, 0.37), 0.3, seed + 1.0)
	P.grp0(st)
	# (cloth is pushed through, but a full sack is not: what you bump into, not drawn. Dec 24)
	P.blob(_s(k, "unseen"), c, Vector3(r * 0.98, r * 0.62, r * 0.86), Color.WHITE, 0.0, 0.0, Color(-1, 0, 0), 5)


# A spade (or a shovel) leaning from its blade at a toward its grip at b.
static func _spade(k: Dictionary, a: Vector3, b: Vector3) -> void:
	var d := (b - a).normalized()
	_beam(k, a + d * 0.24, b, 0.035, 0.035, GREY_WOOD.lightened(0.1), UP)
	var side := d.cross(UP).normalized()
	_box(_s(k, "iron"), a + d * 0.12, Vector3(0.2, 0.26, 0.012), Color(0.28, 0.27, 0.26), Basis(side, d, side.cross(d)))
	_beam(k, b - side * 0.08, b + side * 0.08, 0.035, 0.035, GREY_WOOD, d)


# A stone base: dressed walls from the ground to `top`, a plank floor on joists (or flags) at `top`.
static func _base(k: Dictionary, x0: float, x1: float, z0: float, z1: float, top: float, floor := "planks", rim := 0.15) -> void:
	var st := _s(k, "stone")
	var pts := PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)])
	if floor == "planks":
		S._prism(st, pts, 0.0, top - rim, _c(LIME_D, ROWS), PackedVector2Array(), 0.0, null, Color.WHITE, false)
		var ins := 0.08
		S._prism(_s(k, "planks"), PackedVector2Array([Vector2(x0 + ins, z0 + ins), Vector2(x1 - ins, z0 + ins), Vector2(x1 - ins, z1 - ins), Vector2(x0 + ins, z1 - ins)]), top - rim, top, Color(0.52, 0.4, 0.28, 1.0), PackedVector2Array(), 0.0, null, Color.WHITE, false)
		# the ends of the joists under the boards, showing along the front and back
		var n := int((x1 - x0) / 0.5)
		for i in n + 1:
			var x := lerpf(x0 + ins + 0.06, x1 - ins - 0.06, float(i) / n)
			for zz: float in [z0 + ins, z1 - ins]:
				_box(_s(k, "iron"), Vector3(x, top - rim - 0.0, zz), Vector3(0.008, 0.008, 0.008), IRON)   # (nail heads in the rim joist)
	else:
		S._prism(st, pts, 0.0, top - 0.01, _c(LIME_D, ROWS), PackedVector2Array(), 0.0, null, Color.WHITE, false)
		S._prism(_s(k, "flag"), pts, top - 0.01, top, _c(Color(0.47, 0.44, 0.4), 1.0), PackedVector2Array(), 0.0, null, Color.WHITE, false)


# Stone steps down from a landing: from z_top (at height `hi`) toward +z, `n` steps of `rise`, `going` deep, x0..x1.
static func _flight(k: Dictionary, x0: float, x1: float, z_top: float, hi: float, n: int, rise: float, going: float, rng: RandomNumberGenerator) -> void:
	var st := _s(k, "stone")
	for i in n:
		var top := hi - rise * (i + 1)
		var za := z_top + going * i
		var zb := za + going
		# (Dec 15, Ted: "flickers very badly". Each step used to start 2 cm back under the one above, so for those 2 cm
		# both stones' ends stood in one plane, each its own shade. Now a step only starts where the one above ends;
		# the first still runs 2 cm into what it leads up to)
		var back := 0.02 if i == 0 else 0.0
		var nb := maxi(1, int(round((x1 - x0) / 0.7)))
		for b in nb:
			var xa := lerpf(x0, x1, float(b) / nb)
			var xb := lerpf(x0, x1, float(b + 1) / nb)
			Rubble._stone(st, Transform3D(Basis(), Vector3((xa + xb) * 0.5, top * 0.5, (za - back + zb) * 0.5)), Vector3(xb - xa - 0.012, top, zb - za + back), _c(LIME.darkened(rng.randf() * 0.1), SLAB), rng, 0.01)


# ---------------------------------------------------------------- dirt and grain (hexagonal land tiles)

# A six-sided outline, pointed along z: half-widths hx (x, across the flats) and hz (z, to the points).
static func _hex(hx: float, hz: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, -hz), Vector2(hx, -hz * 0.5), Vector2(hx, hz * 0.5), Vector2(0, hz), Vector2(-hx, hz * 0.5), Vector2(-hx, -hz * 0.5)])


# A slab of land on a hexagon: sides from the ground, a rounded lip, a gently uneven top (never above `top`).
static func _land_slab(k: Dictionary, hx: float, hz: float, top: float, top_col: Color, side_col: Color, rng: RandomNumberGenerator) -> void:
	var st := _s(k, "land")
	var outer := _hex(hx, hz)
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.35
	var lip := 0.16
	var scales := [1.0, 0.988, 0.972, 0.94, 0.78, 0.56, 0.34, 0.14, 0.0]
	var drops := [1.0, 0.42, 0.14, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var rings := []
	for r in scales.size():
		var row := []
		for i in 6:
			for j in 4:
				var e: Vector2 = outer[i].lerp(outer[(i + 1) % 6], j / 4.0)
				var p: Vector2 = e * float(scales[r])
				var y: float = top - lip * float(drops[r])
				if r >= 2:
					y -= 0.035 * (noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5)
				row.append(Vector3(p.x, y, p.y))
		rings.append(row)
	var m: int = (rings[0] as Array).size()
	P.grp(st)
	for r in scales.size() - 1:
		for i in m:
			var a: Vector3 = rings[r][i]
			var b: Vector3 = rings[r][(i + 1) % m]
			var c: Vector3 = rings[r + 1][(i + 1) % m]
			var d: Vector3 = rings[r + 1][i]
			var col := top_col if r > 0 else top_col.lerp(side_col, 0.5)
			if r == scales.size() - 2:
				CP._tri(st, a, b, d, col, UP)
			else:
				CP._quad(st, a, b, c, d, col, UP)
	for i in m:
		var a: Vector3 = rings[0][i]
		var b: Vector3 = rings[0][(i + 1) % m]
		if i % 4 == 0:
			P.grp(st)
		CP._quad(st, Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z), b, a, side_col, Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5))


static func _dirt(root: Node3D, id: String) -> void:
	_make(root, id, _dirt_body)


static func _dirt_body(k: Dictionary) -> void:
	_bounds(k, Vector3(10.769, 0.52, 12.041))
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	_land_slab(k, 10.769 * 0.5, 12.041 * 0.5, 0.42, SOIL, SOIL.darkened(0.15), rng)
	# stones turned up in it, a few tufts where the grass is coming back
	var st := _s(k, "stone")
	for i in 26:
		var p := Vector2(rng.randf_range(-4.6, 4.6), rng.randf_range(-5.0, 5.0))
		if not Geometry2D.is_point_in_polygon(p, _hex(4.9, 5.5)):
			continue
		var r := rng.randf_range(0.05, 0.11) if i > 3 else rng.randf_range(0.12, 0.16)
		S._rock(st, Vector3(p.x, 0.42 - r * 0.4, p.y), Vector3(r * 1.3, r * 0.6, r), Color(0.5, 0.47, 0.42), rng)
	for i in 16:
		var p := Vector2(rng.randf_range(-4.8, 4.8), rng.randf_range(-5.4, 5.4))
		if not Geometry2D.is_point_in_polygon(p, _hex(4.7, 5.3)) or Geometry2D.is_point_in_polygon(p, _hex(3.3, 3.8)):
			continue
		S._weed(k, Vector3(p.x, 0.38, p.y), rng.randf_range(0.14, 0.24), 300 + i)



# The model's box held to the catalog's (two invisible specks at its corners), so standing it never moves it.
static func _bounds(k: Dictionary, size: Vector3) -> void:
	var st := _s(k, "bounds")
	for p: Vector3 in [Vector3(-size.x * 0.5, 0, -size.z * 0.5), Vector3(size.x * 0.5, size.y, size.z * 0.5)]:
		st.set_color(Color.WHITE)
		st.add_vertex(p)
		st.add_vertex(p)
		st.add_vertex(p)


# A field of ripe wheat on its tilled bed, walked through (the stalks are no obstacle), and a scarecrow in it.
static func _grain(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 515
		var hx := 11.242 * 0.5
		var hz := 12.562 * 0.5
		_bounds(k, Vector3(11.242, 2.363, 12.562))
		_land_slab(k, hx, hz, 0.22, SOIL, SOIL.darkened(0.15), rng)
		var crow := Vector2(1.6, -1.3)
		var wst := _s(k, "wheat")
		var inner := _hex(hx - 0.4, hz - 0.46)
		var step := 0.33
		var x := -hx
		while x < hx:
			var z := -hz
			while z < hz:
				var p := Vector2(x + rng.randf_range(-0.12, 0.12), z + rng.randf_range(-0.12, 0.12))
				if Geometry2D.is_point_in_polygon(p, inner) and p.distance_to(crow) > 0.55:
					for card in 2:
						var a := rng.randf() * PI + card * PI * 0.5
						_wheat_card(wst, Vector3(p.x, 0.16, p.y), Vector3(cos(a), 0, sin(a)), 0.56, rng.randf_range(1.02, 1.2), rng.randf(), rng)
				z += step
			x += step
		_scarecrow(k, Vector3(crow.x, 0.2, crow.y), 0.4))


# One card of nine stalks (the wheat shader draws them): foot at c, across `d`, w wide, h tall, leaning a little.
static func _wheat_card(st: SurfaceTool, c: Vector3, d: Vector3, w: float, h: float, seed: float, rng: RandomNumberGenerator) -> void:
	var lean := Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08))
	var n := d.cross(UP).normalized()
	var a := c - d * w * 0.5
	var b := c + d * w * 0.5
	var corners := [a, b, b + UP * h + lean, a + UP * h + lean]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var tint := Color(0.8, 0.68, 0.4).lerp(Color(0.72, 0.62, 0.36), rng.randf())
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal((UP * 0.7 + n * 0.3).normalized())
		st.set_color(Color(tint.r, tint.g, tint.b, seed))
		st.set_uv(uvs[i])
		st.add_vertex(corners[i])


# A scarecrow: a post and a cross-arm, an old coat on it, a sacking head, a battered hat (its crown the top of the
# model, 2.363 m).
static func _scarecrow(k: Dictionary, c: Vector3, yaw: float) -> void:
	var bas := Basis(UP, yaw)
	var ax := bas.x
	_beam(k, c + UP * -0.05, Vector3(c.x, 2.02, c.z), 0.07, 0.07, GREY_WOOD, bas.z)
	_beam(k, Vector3(c.x, 1.62, c.z) - ax * 0.7, Vector3(c.x, 1.62, c.z) + ax * 0.7, 0.05, 0.05, GREY_WOOD.darkened(0.1))
	var cl := _s(k, "cloth")
	var coat := Color(0.32, 0.3, 0.26)
	# the coat: a lathe-turned shell, hanging slack, and sleeves along the arm
	P.lathe(cl, [[0.0, 0.98], [0.2, 0.98, coat], [0.21, 1.1], [0.19, 1.4], [0.17, 1.6], [0.08, 1.7], [0.0, 1.72]], Vector3(c.x, 0, c.z), 9, Vector2(1.0, 0.72))
	for sg: float in [-1.0, 1.0]:
		P.grp(cl)
		P.tube(cl, [Vector3(c.x, 1.6, c.z) + ax * sg * 0.12, Vector3(c.x, 1.6, c.z) + ax * sg * 0.4, Vector3(c.x, 1.57, c.z) + ax * sg * 0.62], 0.075, coat.darkened(0.08), 7)
		# straw out of the cuff
		for j in 5:
			var dj := Vector3(_h(j, sg) - 0.5, -0.4 - _h(sg, j) * 0.5, _h(j + 3.0, sg) - 0.5).normalized()
			_rod(_s(k, "loose"), [Vector3(c.x, 1.57, c.z) + ax * sg * 0.64, Vector3(c.x, 1.57, c.z) + ax * sg * 0.66 + (ax * sg * 0.6 + dj) * 0.11], 0.006, Color(0.78, 0.66, 0.38), 3)
	# the head: sacking tied at the neck
	P.grp(cl)
	P.blob(cl, Vector3(c.x, 1.86, c.z), Vector3(0.13, 0.15, 0.12), Color(0.62, 0.55, 0.42), 0.2, 2.0)
	P.lathe(cl, [[0.0, 1.73], [0.05, 1.74, Color(0.58, 0.5, 0.38)], [0.06, 1.8], [0.0, 1.86]], Vector3(c.x, 0, c.z), 8)
	# the hat
	var hat := Color(0.24, 0.2, 0.15)
	P.lathe(cl, [[0.0, 2.12], [0.27, 2.11, hat], [0.28, 2.13], [0.13, 2.165], [0.12, 2.33], [0.06, 2.358], [0.0, 2.363]], Vector3(c.x, 0, c.z) + ax * 0.01, 12)


# ---------------------------------------------------------------- building sites

# A wall frame from a to b (their x, z): a sill on y0, posts, a plate whose top is y1, a brace in from each end.
static func _frame(k: Dictionary, a: Vector3, b: Vector3, y0: float, y1: float, posts: int, tint := NEW_OAK, sill := true, plate := true, rail := 0.0) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var ln := d.length()
	d /= ln
	var side := UP.cross(d)
	var sz := 0.18
	var A := Vector3(a.x, y0, a.z)
	var B := Vector3(b.x, y0, b.z)
	if sill:
		_beam(k, A + UP * sz * 0.5, B + UP * sz * 0.5, sz, sz, tint.darkened(0.1))
	var pb := y0 + (sz if sill else 0.0)
	var pt := y1 - (sz if plate else 0.0)
	if plate:
		_beam(k, Vector3(A.x, y1 - sz * 0.5, A.z), Vector3(B.x, y1 - sz * 0.5, B.z), sz, sz, tint)
	for i in posts:
		var f := float(i) / maxf(1.0, posts - 1)
		var p := A.lerp(B, f) + d * (sz * 0.5 if i == 0 else (-sz * 0.5 if i == posts - 1 else 0.0))
		_beam(k, Vector3(p.x, pb, p.z), Vector3(p.x, pt, p.z), sz * 0.92, sz * 0.92, tint.darkened(_h(i, ln) * 0.12), d)
	if rail > 0.0:
		_beam(k, Vector3(A.x, rail, A.z) + d * sz, Vector3(B.x, rail, B.z) - d * sz, 0.12, 0.15, tint.darkened(0.05))
	if posts >= 2 and pt - pb > 1.2:
		var bl := minf(0.9, (pt - pb) * 0.45)
		# (note #25: the braces' square ends stood off the post and poked through the plate; now cut along the end
		# post's face and the plate's underside, let into both)
		for e in 2:
			var sg := 1.0 if e == 0 else -1.0
			var xp := sz * 0.5 + sz * 0.46
			_brace(k, Vector3(a.x, 0, a.z) if e == 0 else Vector3(b.x, 0, b.z), d * sg, UP, side, Vector2(xp, pt - bl), Vector2(xp + bl, pt), Vector2(0, 1), Vector2(1, 0), 0.11, 0.11, 0.0, tint.darkened(0.06))


# A floor of boards on joists: boards (along x) from top - 0.04 to top over the rectangle, joists along z under them.
static func _boarded(k: Dictionary, x0: float, x1: float, z0: float, z1: float, top: float, tint := Color(0.56, 0.44, 0.31, 1.0)) -> void:
	S._prism(_s(k, "planks"), PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]), top - 0.04, top, tint)
	var n := maxi(2, int((x1 - x0) / 0.5) + 1)
	for i in n:
		var x := lerpf(x0 + 0.08, x1 - 0.08, float(i) / (n - 1))
		_beam(k, Vector3(x, top - 0.14, z0 + 0.02), Vector3(x, top - 0.14, z1 - 0.02), 0.12, 0.2, NEW_OAK.darkened(0.12))


static func _stage(root: Node3D, id: String) -> void:
	var kind := id.right(1)
	_make(root, id, func(k: Dictionary) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = {"A": 61, "B": 62, "C": 63}[kind]
		if kind == "A":
			_bounds(k, Vector3(6.28, 1.715, 5.25))
			_stage_a(k, rng)
		elif kind == "B":
			_bounds(k, Vector3(6.123, 3.815, 6.783))
			_stage_b(k, rng)
		else:
			_bounds(k, Vector3(6.96, 5.915, 6.762))
			_stage_c(k, rng)
		)


# The first stage: materials brought to the site. Timbers stacked to season, dressed stone, a crate, mortar.
static func _stage_a(k: Dictionary, rng: RandomNumberGenerator) -> void:
	_timber_stack(k, Vector3(-1.08, 0, -1.64), Vector3.RIGHT, 3.96, 1.92, 0.67, rng)
	_timber_stack(k, Vector3(-1.08, 0, -1.4), Vector3.RIGHT, 3.9, 1.45, 1.3, rng, NEW_OAK, 0.67)
	_ashlar(k, Vector3(2.4, 0, -1.05), 0.0, 1.45, 1.4, 1.3, 3, rng)
	_ashlar(k, Vector3(0.75, 0, 1.28), 0.03, 2.4, 2.5, 1.715, 4, rng, 0.12)
	_crate(k, Vector3(2.45, 0, 0.3), Vector3(0.8, 0.88, 1.05), 0.08)
	# the mortar trough, a bucket, a spade in the sand heap
	_crate(k, Vector3(-2.45, 0, -0.25), Vector3(1.1, 0.32, 0.55), 0.05, GREY_WOOD)
	_box(_s(k, "stone"), Vector3(-2.45, 0.29, -0.25), Vector3(1.0, 0.02, 0.45), _c(Color(0.62, 0.6, 0.56), CUT), Basis(UP, 0.05))
	_barrel(k, Vector3(-1.6, 0, 0.05), 0.15, 0.32, GREY_WOOD, 2)
	var sand := _s(k, "earth")
	P.grp(sand)
	P.blob(sand, Vector3(-2.45, 0.0, 0.95), Vector3(0.55, 0.3, 0.48), Color(0.62, 0.52, 0.36), 0.15, 3.0)
	_spade(k, Vector3(-2.4, 0.16, 0.9), Vector3(-2.15, 1.05, 1.15))
	_sack(k, Vector3(-0.9, 0, 0.4), 0.26, 4.0)


# The second stage: the stone base laid and its floor down, the first wall frame up; more timber and stone waiting.
static func _stage_b(k: Dictionary, rng: RandomNumberGenerator) -> void:
	_base(k, -3.06, 0.25, -3.39, 0.85, 1.3)
	_frame(k, Vector3(-2.72, 0, -3.15), Vector3(-2.72, 0, 0.55), 1.3, 3.815, 4, NEW_OAK, true, true, 2.5)
	_frame(k, Vector3(-2.72, 0, 0.42), Vector3(0.1, 0, 0.42), 1.3, 3.815, 3, NEW_OAK, false, true)
	for z: float in [-3.0, -1.45]:
		_beam(k, Vector3(-2.85, 3.725, z), Vector3(-1.55, 3.725, z), 0.16, 0.18, NEW_OAK.darkened(0.05))
	# boards and a crate on the floor, a barrel by the door
	_timber_stack(k, Vector3(-1.85, 1.3, -1.55), Vector3.FORWARD, 1.95, 0.8, 1.9, rng, PINE, 1.3)
	_crate(k, Vector3(-0.3, 1.3, -1.45), Vector3(0.6, 0.6, 1.0), 0.1)
	_barrel(k, Vector3(-1.25, 1.3, -0.05), 0.26, 0.6)
	_sawhorse(k, Vector3(-0.9, 1.3, -2.6), Vector3.RIGHT)
	# timbers along the right, stone in front
	_timber_stack(k, Vector3(2.1, 0, -0.85), Vector3.BACK, 3.9, 1.9, 0.67, rng)
	_timber_stack(k, Vector3(2.15, 0, -0.85), Vector3.BACK, 3.7, 1.1, 1.3, rng, NEW_OAK, 0.67)
	_ashlar(k, Vector3(-1.25, 0, 2.45), 0.06, 2.3, 1.6, 1.7, 4, rng, 0.14)
	_ashlar(k, Vector3(0.95, 0, 2.1), -0.05, 1.3, 1.4, 0.9, 2, rng)
	_crate(k, Vector3(2.45, 0, 2.2), Vector3(0.85, 0.9, 0.8), -0.1)
	_barrel(k, Vector3(0.75, 0, 3.05), 0.2, 0.48, GREY_WOOD, 2)
	_spade(k, Vector3(1.75, 0.12, 3.1), Vector3(1.4, 1.05, 3.3))


# The third stage: a storey framed, the floor over it laid and the upper frame going up; steps to the door.
static func _stage_c(k: Dictionary, rng: RandomNumberGenerator) -> void:
	_base(k, -3.48, -0.1, -3.38, 0.85, 1.3)
	_flight(k, -2.65, -0.9, 0.85, 1.3, 3, 0.3, 0.55, rng)
	var xl := -3.05
	var xr := -0.42
	var zb := -2.98
	var zf := 0.47
	# the ground storey: four walls of frame to the floor above (3.82)
	_frame(k, Vector3(xl, 0, zb), Vector3(xl, 0, zf), 1.3, 3.66, 4, NEW_OAK, true, true, 2.5)
	_frame(k, Vector3(xl, 0, zb), Vector3(xr, 0, zb), 1.3, 3.66, 3, NEW_OAK, true, true, 2.5)
	_frame(k, Vector3(xr, 0, zb), Vector3(xr, 0, zf), 1.3, 3.66, 3, NEW_OAK, true, true)
	_frame(k, Vector3(xl, 0, zf), Vector3(-2.3, 0, zf), 1.3, 3.66, 2, NEW_OAK, true, true)
	_frame(k, Vector3(-1.2, 0, zf), Vector3(xr, 0, zf), 1.3, 3.66, 2, NEW_OAK, true, true)
	_beam(k, Vector3(xl, 3.57, zf), Vector3(xr, 3.57, zf), 0.18, 0.18, NEW_OAK)   # (the door head)
	_boarded(k, xl - 0.09, xr + 0.09, zb - 0.09, zf + 0.09, 3.815)
	# the upper storey's frame on three sides, its plates the top of it all
	_frame(k, Vector3(xl, 0, zb), Vector3(xl, 0, zf), 3.815, 5.915, 4, NEW_OAK, true, true)
	_frame(k, Vector3(xl, 0, zb), Vector3(-0.75, 0, zb), 3.815, 5.915, 3, NEW_OAK, true, true)
	_frame(k, Vector3(xl, 0, zf), Vector3(-0.75, 0, zf), 3.815, 5.915, 3, NEW_OAK, true, true)
	_crate(k, Vector3(-1.7, 3.815, -1.6), Vector3(0.7, 0.85, 0.6), 0.3)
	_crate(k, Vector3(-1.45, 3.815, -0.4), Vector3(0.55, 0.85, 0.75), -0.2)
	_ladder(k, Vector3(-0.15, 1.3, -2.2), Vector3(-0.33, 3.95, -2.2), 0.45)
	# outside: timbers lying where they were dropped, stone, crates
	for i in 4:
		var a := Vector3(0.75 + i * 0.32, 0.0, -2.75 + i * 0.12)
		var b := a + Vector3(1.5, 0, 3.2)
		_beam(k, a + UP * 0.12 + UP * (0.24 if i == 3 else 0.0), b + UP * 0.12 + UP * (0.24 if i == 3 else 0.0), 0.22, 0.24, NEW_OAK.darkened(rng.randf() * 0.12))
	_beam(k, Vector3(0.6, 0.46 + 0.12, -2.4), Vector3(2.6, 0.46 + 0.12, 0.6), 0.2, 0.24, NEW_OAK)
	_ashlar(k, Vector3(2.35, 0, -2.4), 0.0, 1.0, 1.5, 1.3, 3, rng)
	_ashlar(k, Vector3(0.55, 0, 2.1), 0.35, 1.6, 1.3, 0.9, 2, rng)
	_ashlar(k, Vector3(0.05, 0, 3.0), 0.1, 0.8, 0.7, 0.9, 2, rng)
	_crate(k, Vector3(2.9, 0, -0.45), Vector3(1.1, 0.9, 0.7), 1.2)
	_crate(k, Vector3(2.35, 0, 1.2), Vector3(0.8, 0.88, 0.8), 0.35)
	_sack(k, Vector3(0.95, 0, 3.15), 0.22, 7.0)
	_sawhorse(k, Vector3(1.8, 0, 2.6), Vector3(1, 0, 0.4))


# ---------------------------------------------------------------- the burnt-out house

# A stone house that burned: its stone ground storey stands (blackened over the openings), the upper floor's boards
# mostly still there, the upper walls broken off raggedly; rubble on its stone base and spilled round it.
static func _destroyed(root: Node3D, id: String) -> void:
	_make(root, id, _destroyed_body)


static func _destroyed_body(k: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	_bounds(k, Vector3(9.236, 5.963, 7.836))
	_base(k, -3.1, 2.45, -1.98, 2.25, 1.3, "flag")
	_flight(k, 0.3, 1.9, 2.25, 1.3, 3, 0.3, 0.556, rng)
	var st := _s(k, "stone")
	var wall := _c(LIME_D, ROWS)
	var x0 := -0.62
	var x1 := 2.22
	var z0 := -1.9
	var z1 := 1.95
	var t := 0.42
	var soot := _c(Color(0.2, 0.19, 0.18), ROWS)
	# each wall: its outer face and inner face as outlines (u along the wall, v up from the base at 1.3) with openings
	# and a broken top; the wall's thickness closed along the top and the ends
	var walls := [
		# [outer corner a, direction u, length, out normal, top outline [[u, v], ...] (left to right seen from outside), openings]
		[Vector3(x1, 1.3, z1), Vector3.LEFT, x1 - x0, Vector3.BACK, [[0.0, 4.663], [1.3, 4.663], [1.42, 3.9], [1.7, 3.4], [2.0, 2.65], [2.4, 2.75], [2.84, 2.6]], [_opening(1.12, 1.0, 0.0, 2.1, "square")]],   # (Dec 10: its upper window stood above the broken top, a frame in mid-air)
		[Vector3(x0, 1.3, z0), Vector3.RIGHT, x1 - x0, Vector3.FORWARD, [[0.0, 2.6], [0.45, 2.55], [0.7, 3.4], [0.95, 4.663], [2.84, 4.663]], [_opening(1.7, 0.55, 3.3, 4.2, "square"), _opening(0.55, 0.5, 0.9, 1.8, "square")]],
		[Vector3(x1, 1.3, z0), Vector3.BACK, z1 - z0, Vector3.RIGHT, [[0.0, 4.663], [3.85, 4.663]], [_opening(1.0, 0.6, 0.9, 2.0, "square"), _opening(2.6, 0.6, 0.9, 2.0, "square"), _opening(1.9, 0.6, 3.1, 4.1, "square")]],
		[Vector3(x0, 1.3, z1), Vector3.FORWARD, z1 - z0, Vector3.LEFT, [[0.0, 2.6], [0.9, 2.45], [1.5, 2.6], [2.3, 2.5], [3.0, 2.6], [3.85, 2.6]], [_opening(1.9, 0.6, 0.9, 2.0, "square")]],
	]
	for w: Array in walls:
		var o: Vector3 = w[0]
		var u: Vector3 = w[1]
		var ln: float = w[2]
		var out: Vector3 = w[3]
		var tops: Array = w[4]
		var holes: Array = w[5]
		var shape := PackedVector2Array([Vector2(0, 0), Vector2(ln, 0)])
		for i in range(tops.size() - 1, -1, -1):
			shape.append(Vector2(tops[i][0], tops[i][1]))
		# (shape runs ccw seen from outside when u runs left to right seen from outside: o at the left corner)
		var oo := o
		var uu := u
		if u.cross(UP).dot(out) < 0.0:
			# u runs right to left seen from outside: mirror the outline so the face still looks out
			oo = o + u * ln
			uu = -u
			var m := PackedVector2Array()
			for p in shape:
				m.append(Vector2(ln - p.x, p.y))
			m.reverse()
			shape = m
			var hm := []
			for h: PackedVector2Array in holes:
				var q := PackedVector2Array()
				for p in h:
					q.append(Vector2(ln - p.x, p.y))
				q.reverse()
				hm.append(q)
			holes = hm
		_face_shape(st, oo, uu, UP, shape, holes, wall, t, _c(LIME_D.darkened(0.1), ROWS))
		# the inner face, sooted
		_face_shape(st, oo + uu * ln - out * t, -uu, UP, _mirror(shape, ln), _mirror_all(holes, ln), soot, 0.0)
		# the broken top: the wall's thickness along it, rough
		# (Dec 15, Ted: "flickers very badly". The right-hand wall's top ran on over both corners, where the front and
		# back walls' tops already were, at the same 4.663: two tops in one plane. It stops at their inner faces now)
		var trim := absf(u.z) > 0.5 and o.x > 0.0
		for i in shape.size():
			var a: Vector2 = shape[i]
			var b: Vector2 = shape[(i + 1) % shape.size()]
			if a.y < 0.01 and b.y < 0.01:
				continue
			if absf(a.x - b.x) < 0.001 and (absf(a.x) < 0.001 or absf(a.x - ln) < 0.001):
				continue   # (the wall's ends: hidden in the corners)
			if trim and absf(a.x - b.x) > 0.001:
				if maxf(a.x, b.x) <= t or minf(a.x, b.x) >= ln - t:
					continue
				var a0 := a
				for lim: float in [t, ln - t]:
					if (a.x - lim) * (b.x - lim) < 0.0:
						var cut := a0.lerp(b, (lim - a0.x) / (b.x - a0.x))
						if (a.x < lim) == (lim == t):
							a = cut
						else:
							b = cut
			var pa := oo + uu * a.x + UP * a.y
			var pb := oo + uu * b.x + UP * b.y
			var e := (b - a).normalized()
			var nrm := uu * e.y - UP * e.x   # (the outline runs anticlockwise: its outside is on the right)
			P.grp(st)
			CP._quad(st, pa, pb, pb - out * t, pa - out * t, _c(LIME_D.darkened(0.05), SLAB), nrm)
	# the ends of the broken walls at the corners where one stands higher than the next
	# (each corner is filled by the taller wall's thickness: the outer faces meet at the corners, inner faces stop t short)
	# soot over the openings outside: dark streaks up from the window heads
	# the upper floor: boards on joists, a hole burned through toward the back
	var fl := _s(k, "planks")
	var fx0 := x0 + t
	var fx1 := x1 - t
	var fz0 := z0 + t
	var fz1 := z1 - t
	var hole := PackedVector2Array([Vector2(0.1, -1.2), Vector2(0.75, -1.3), Vector2(1.05, -0.75), Vector2(0.62, -0.35), Vector2(0.2, -0.55)])
	S._prism(fl, PackedVector2Array([Vector2(fx0, fz0), Vector2(fx1, fz0), Vector2(fx1, fz1), Vector2(fx0, fz1)]), 3.86, 3.9, Color(0.34, 0.27, 0.2, 1.0), hole, 3.86, null)
	for i in 5:
		var x := lerpf(fx0 + 0.1, fx1 - 0.1, i / 4.0)
		if i == 1 or i == 2:
			# a joist burned through: two charred ends hanging into the room
			_beam(k, Vector3(x, 3.76, fz0 - 0.1), Vector3(x, 3.72, -1.35), 0.14, 0.2, Color(0.16, 0.13, 0.11))
			_beam(k, Vector3(x, 3.76, fz1 + 0.1), Vector3(x, 3.7, -0.3), 0.14, 0.2, Color(0.16, 0.13, 0.11))
		else:
			_beam(k, Vector3(x, 3.76, fz0 - 0.1), Vector3(x, 3.76, fz1 + 0.1), 0.14, 0.2, Color(0.24, 0.19, 0.15))
	# the floor of the ground storey under it (its flags are the base's), blackened rubble in it
	_heap(k, Vector3(1.4, 0.0, 1.6), [[0.0, 0.05], [0.7, 0.55], [1.4, 0.05]], 33, 40, Transform3D(Basis(), Vector3(0.0, 1.3, -0.9)))
	# rubble on the upper floor against the standing wall, and a charred rafter leaning
	_heap(k, Vector3(1.1, 0.0, 1.9), [[0.0, 0.1], [0.6, 1.2], [1.1, 1.45]], 34, 50, Transform3D(Basis(), Vector3(0.68, 3.9, -0.3)))
	_beam(k, Vector3(0.1, 3.92, 0.9), Vector3(1.7, 5.8, -0.2), 0.14, 0.16, Color(0.17, 0.14, 0.12))
	# outside: the left part of the base heaped with fallen stone, and spills all round
	_heap(k, Vector3(2.2, 0.0, 2.9), [[0.0, 0.1], [1.0, 0.8], [2.2, 0.45]], 35, 110, Transform3D(Basis(), Vector3(-3.0, 1.3, 0.35)))
	_heap(k, Vector3(3.0, 0.0, 1.5), [[0.0, 0.0], [1.2, 1.3], [3.0, 0.0]], 36, 90, Transform3D(Basis(), Vector3(-2.5, 0.0, -3.15)))
	_heap(k, Vector3(1.9, 0.0, 4.2), [[0.0, 0.05], [0.9, 0.8], [1.9, 0.0]], 37, 90, Transform3D(Basis(), Vector3(2.62, 0.0, 0.35)))
	_heap(k, Vector3(1.4, 0.0, 1.7), [[0.0, 0.05], [0.7, 0.8], [1.4, 0.05]], 38, 45, Transform3D(Basis(), Vector3(-4.6, 0.0, 1.2)))
	_heap(k, Vector3(1.8, 0.0, 1.1), [[0.0, 0.05], [0.8, 1.25], [1.8, 0.05]], 39, 60, Transform3D(Basis(), Vector3(-2.95, 0.0, 3.2)))
	# a door, burned and hanging, in the doorway; weeds coming through
	S._weed(k, Vector3(-1.0, 1.3, 1.9), 0.3, 71)
	S._weed(k, Vector3(2.35, 0.0, 2.6), 0.35, 72)
	S._weed(k, Vector3(-3.25, 0.0, -1.5), 0.4, 73)


static func _mirror(shape: PackedVector2Array, ln: float) -> PackedVector2Array:
	var m := PackedVector2Array()
	for p in shape:
		m.append(Vector2(ln - p.x, p.y))
	m.reverse()
	return m


static func _mirror_all(holes: Array, ln: float) -> Array:
	var out := []
	for h: PackedVector2Array in holes:
		out.append(_mirror(h, ln))
	return out



# A heap of what a burnt stone house leaves: its cut stones whole and broken, lumps, a few charred boards, on a core
# of dust (refined_rubble.gd's way of growing a heap, with fewer and bigger pieces). Along x from ridge[0][0].
static func _brng(seed: int, n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed * 7919 + n
	return r


static func _heap(k: Dictionary, size: Vector3, ridge: Array, seed: int, count: int, xf: Transform3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var x0 := float(ridge[0][0])
	var hp = Rubble._heap(size, x0, ridge)
	var tmp := {"earth": P.begin(), "stone": P.begin()}
	Rubble._core(tmp["earth"], hp, Color(0.3, 0.27, 0.23), 0.72)
	var placed := 0
	var tries := count * 14
	for t in tries:
		if placed >= count:
			break
		var x := rng.randf_range(x0 + 0.15, x0 + size.x - 0.15)
		var z := rng.randf_range(-size.z * 0.5 + 0.15, size.z * 0.5 - 0.15)
		var big := 1.0 - float(t) / tries * 1.4
		var pick := rng.randf()
		if pick < 0.5 and big > 0.0 or pick < 0.25:
			var half := rng.randf() < 0.3
			var s := Vector3(rng.randf_range(0.42, 0.6) * (0.55 if half else 1.0), 0.25, 0.3)
			var dims := s if rng.randf() < 0.75 else Vector3(s.x, s.z, s.y)
			var at = Rubble._jiggle(Rubble._drop(hp, x, z, rng.randf() * TAU, dims.x, dims.z, dims.y), rng)
			if at != null:
				var col := LIME.darkened(rng.randf_range(0.0, 0.2))
				if rng.randf() < 0.3:
					col = col.lerp(Color(0.14, 0.13, 0.12), rng.randf_range(0.3, 0.7))   # (sooted)
				Rubble._burn(rng, 36)   # (Dec 14: broken, not boxes; its own generator so the heap lies as before)
				Rubble._broken(tmp["stone"], at, dims, _c(col, SLAB), _brng(seed, placed), 0.05 if half else 0.03, 0.008, "half" if half else "block")
				placed += 1
		elif pick < 0.88:
			var s := Vector3(rng.randf_range(0.14, 0.3), rng.randf_range(0.1, 0.18), rng.randf_range(0.12, 0.26))
			var at = Rubble._jiggle(Rubble._drop(hp, x, z, rng.randf() * TAU, s.x * 0.9, s.z * 0.9, s.y * 0.9, 0.1), rng)
			if at != null:
				var lc := LIME_D.darkened(rng.randf_range(0.0, 0.25))
				Rubble._burn(rng, 36)
				Rubble._broken(tmp["stone"], at, s, _c(lc, SLAB), _brng(seed, placed), minf(s.x, s.z) * 0.35, 0.02, "lump")
				placed += 1
		else:
			var ln := rng.randf_range(0.6, 1.6)
			var at = Rubble._jiggle(Rubble._drop(hp, x, z, rng.randf() * TAU, ln, 0.18, 0.05, 0.14), rng)
			if at != null:
				if not tmp.has("lumber"):
					var w := SurfaceTool.new()
					w.begin(Mesh.PRIMITIVE_TRIANGLES)
					tmp["lumber"] = w
				RM._board(tmp["lumber"], at, ln, 0.18, 0.05, Color(0.2, 0.16, 0.13), rng.randf() * 50.0)
				placed += 1
	_merge(k, tmp, xf.translated(Vector3(0, 0.025, 0)))



# ---------------------------------------------------------------- the big building site

# A peeled pole (scaffolding's standards, ledgers and putlogs: silver-grey, checked, a few strips of bark left).
static func _pole(k: Dictionary, a: Vector3, b: Vector3, r := 0.06) -> void:
	var st := _s(k, "timber")
	var seed := _next_seed()
	var col := Color(0.52, 0.48, 0.42, 0.5)
	var last: Array = T.trunk(st, [a, b], [r, r * 0.88], col, seed, 6, 0.0, 5, 0.06)
	T.cap(st, a, a - b, T.first_ring, col, seed)
	T.cap(st, b, b - a, last, col, seed + 0.5)


# Rope lashed round a joint of two poles at p.
static func _lash(k: Dictionary, p: Vector3, along: Vector3, r := 0.075) -> void:
	var st := _s(k, "rope")
	along = along.normalized()
	var u := along.cross(UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := along.cross(u)
	for t in 2:
		var ring := []
		for i in 9:
			var a := TAU * i / 8.0
			ring.append(p + along * (t - 0.5) * 0.035 + (u * cos(a) + v * sin(a)) * r)
		P.grp(st)
		P.tube(st, ring, 0.011, ROPE.darkened(0.1 * t), 4)
	P.grp0(st)


# A scaffold of poles: standards round x0..x1, z0..z1 (every ~1.7 m along each side) up to `top`, ledgers and
# putlogs at each deck height in `decks`, a board deck on each, a guard ledger a metre over the top deck, diagonal
# braces on the long faces.
static func _scaffold(k: Dictionary, x0: float, x1: float, z0: float, z1: float, decks: Array, top: float, rng: RandomNumberGenerator, rail := true) -> void:
	var nx := maxi(1, int(round((x1 - x0) / 1.7)))
	var nz := maxi(1, int(round((z1 - z0) / 1.7)))
	var xs := []
	var zs := []
	for i in nx + 1:
		xs.append(lerpf(x0 + 0.14, x1 - 0.14, float(i) / nx))
	for j in nz + 1:
		zs.append(lerpf(z0 + 0.14, z1 - 0.14, float(j) / nz))
	var ring := []
	for x: float in xs:
		ring.append(Vector2(x, zs[0]))
		ring.append(Vector2(x, zs[zs.size() - 1]))
	for j in range(1, zs.size() - 1):
		ring.append(Vector2(xs[0], zs[j]))
		ring.append(Vector2(xs[xs.size() - 1], zs[j]))
	for p: Vector2 in ring:
		var lean := Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03))
		_pole(k, Vector3(p.x, 0.0, p.y), Vector3(p.x, top - rng.randf_range(0.0, 0.08), p.y) + lean, 0.065)
	var levels: Array = decks.duplicate()
	if rail:
		levels.append(float(decks[decks.size() - 1]) + 1.0)
	for L in levels.size():
		var y: float = levels[L]
		var is_deck: bool = L < decks.size()
		var ly := y - (0.14 if is_deck else 0.0)
		for z: float in [zs[0], zs[zs.size() - 1]]:
			_pole(k, Vector3(x0 + 0.06, ly, z + 0.08 * signf(z - (z0 + z1) * 0.5)), Vector3(x1 - 0.06, ly + rng.randf_range(-0.02, 0.02), z + 0.08 * signf(z - (z0 + z1) * 0.5)), 0.05)
		for x: float in [xs[0], xs[xs.size() - 1]]:
			_pole(k, Vector3(x + 0.08 * signf(x - (x0 + x1) * 0.5), ly - 0.1, z0 + 0.06), Vector3(x + 0.08 * signf(x - (x0 + x1) * 0.5), ly - 0.1, z1 - 0.06), 0.05)
		if is_deck:
			# putlogs across, the boards on them
			var n := maxi(2, int((x1 - x0) / 0.9) + 1)
			for i in n:
				var x := lerpf(x0 + 0.1, x1 - 0.1, float(i) / (n - 1))
				_pole(k, Vector3(x, y - 0.1, z0 + 0.05), Vector3(x, y - 0.1, z1 - 0.05), 0.045)
			S._prism(_s(k, "planks"), PackedVector2Array([Vector2(x0 + 0.1, z0 + 0.12), Vector2(x1 - 0.1, z0 + 0.12), Vector2(x1 - 0.1, z1 - 0.12), Vector2(x0 + 0.1, z1 - 0.12)]), y - 0.05, y, Color(0.5, 0.44, 0.36, 1.0))
			for c in 4:
				var px: float = xs[0] if c % 2 == 0 else xs[xs.size() - 1]
				var pz: float = zs[0] if c < 2 else zs[zs.size() - 1]
				_lash(k, Vector3(px, ly, pz), UP)
	# braces up the long faces
	var lo := 0.3
	var hi := float(levels[levels.size() - 1])
	if x1 - x0 >= z1 - z0:
		for z: float in [zs[0], zs[zs.size() - 1]]:
			_pole(k, Vector3(xs[0] + 0.1, lo, z + 0.06 * signf(z - (z0 + z1) * 0.5)), Vector3(xs[xs.size() - 1] - 0.1, hi - 0.2, z + 0.06 * signf(z - (z0 + z1) * 0.5)), 0.045)
	else:
		for x: float in [xs[0], xs[xs.size() - 1]]:
			_pole(k, Vector3(x + 0.06 * signf(x - (x0 + x1) * 0.5), lo, zs[0] + 0.1), Vector3(x + 0.06 * signf(x - (x0 + x1) * 0.5), hi - 0.2, zs[zs.size() - 1] - 0.1), 0.045)


# A hipped roof of shingles over x0..x1, z0..z1: eaves at ye, its ridge (along the longer side, `ridge` long) at ya.
static func _hip_roof(k: Dictionary, x0: float, x1: float, z0: float, z1: float, ye: float, ya: float, ridge: float, tint: Color) -> void:
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var along_z := z1 - z0 > x1 - x0
	var r0 := Vector3(cx, ya, cz - ridge * 0.5) if along_z else Vector3(cx - ridge * 0.5, ya, cz)
	var r1 := Vector3(cx, ya, cz + ridge * 0.5) if along_z else Vector3(cx + ridge * 0.5, ya, cz)
	var c := [Vector3(x0, ye, z0), Vector3(x1, ye, z0), Vector3(x1, ye, z1), Vector3(x0, ye, z1)]
	# each eave and the ridge end(s) over it
	var tops := [[r0, r0], [r0, r1], [r1, r1], [r0, r1]] if along_z else [[r0, r1], [r1, r1], [r0, r1], [r0, r0]]
	for i in 4:
		var e0: Vector3 = c[i]
		var e1: Vector3 = c[(i + 1) % 4]
		var t: Array = tops[i]
		var t0: Vector3 = t[0]
		var t1: Vector3 = t[1]
		# (the top edge must run the same way as the eave)
		if (t1 - t0).dot(e1 - e0) < 0.0:
			var sw := t0
			t0 = t1
			t1 = sw
		_slates(k, e0, e1, t0, t1, tint, 0.18, 0.6)
		_roll(k, e0.lerp(t0, 0.02) + UP * 0.03, t0 + UP * 0.03, 0.035)
	_roll(k, r0 + UP * 0.03, r1 + UP * 0.03, 0.04)


static func _scaffolding(root: Node3D, id: String) -> void:
	_make(root, id, _scaffolding_body)


static func _scaffolding_body(k: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	_bounds(k, Vector3(11.403, 7.792, 12.656))
	var shingle := Color(0.42, 0.33, 0.25)
	# the tall tower on the right: two decks, a shingled roof over its top, a hoist beam out over the yard
	_scaffold(k, 2.45, 5.68, -3.4, 2.7, [2.7, 5.2], 6.95, rng, false)
	for x: float in [2.6, 5.55]:
		for z: float in [-3.25, 2.55]:
			_pole(k, Vector3(x, 5.15, z), Vector3(x, 7.15, z), 0.07)
	_beam(k, Vector3(2.5, 7.05, -3.3), Vector3(2.5, 7.05, 2.6), 0.14, 0.14, GREY_WOOD)
	_beam(k, Vector3(5.6, 7.05, -3.3), Vector3(5.6, 7.05, 2.6), 0.14, 0.14, GREY_WOOD)
	_hip_roof(k, 2.85, 5.62, -3.3, 2.4, 7.18, 7.7, 1.1, shingle)
	_beam(k, Vector3(2.65, 5.65, -0.4), Vector3(0.9, 5.65, -0.4), 0.16, 0.2, OAK)
	var pul := Vector3(1.05, 5.45, -0.4)
	_box(_s(k, "iron"), pul, Vector3(0.12, 0.26, 0.2), Color(0.3, 0.24, 0.18))
	var rope := _s(k, "rope")
	P.grp(rope)
	P.tube(rope, [pul + Vector3(-0.05, -0.12, 0), Vector3(1.0, 1.05, -0.4)], 0.016, ROPE, 5)
	P.tube(rope, [pul + Vector3(0.05, -0.12, 0), Vector3(1.6, 1.0, -0.2), Vector3(2.4, 0.9, 0.3)], 0.016, ROPE, 5)
	P.grp0(rope)
	Rubble._stone(_s(k, "stone"), Transform3D(Basis(UP, 0.2), Vector3(1.0, 0.75, -0.4)), Vector3(0.6, 0.42, 0.42), _c(ASHLAR, CUT), rng, 0.01)
	for sg: float in [-1.0, 1.0]:
		_rod(_s(k, "iron"), [Vector3(1.0, 0.98, -0.4 + sg * 0.1), Vector3(1.0, 0.75, -0.4 + sg * 0.22)], 0.012, IRON)
	_ladder(k, Vector3(2.7, 0.0, 3.4), Vector3(2.7, 2.75, 2.75), 0.48)
	_ladder(k, Vector3(3.3, 2.7, 2.2), Vector3(3.3, 5.3, 1.6), 0.45)
	# the lookout behind: one high deck with a guard rail, its ladder
	_scaffold(k, -2.6, 0.7, -6.25, -3.75, [4.5], 5.3, rng)
	_ladder(k, Vector3(0.2, 0.0, -2.75), Vector3(0.2, 4.6, -3.7), 0.48)
	# the low scaffold on the left
	_scaffold(k, -5.65, -2.95, -3.6, -0.8, [2.7], 3.9, rng)
	# the canopy over the masons' bench, at a slant across the front
	var cb := Basis(UP, 0.45)
	var cc := Vector3(-2.65, 0, 3.88)
	var ch := [Vector3(-2.5, 0, -1.25), Vector3(2.5, 0, -1.25), Vector3(2.5, 0, 1.25), Vector3(-2.5, 0, 1.25)]
	for p: Vector3 in ch:
		var q := cc + cb * p
		_post(k, q, 2.62, 0.14, GREY_WOOD)
	for i in 4:
		var a: Vector3 = cc + cb * (ch[i] as Vector3) + UP * 2.62
		var b: Vector3 = cc + cb * (ch[(i + 1) % 4] as Vector3) + UP * 2.62
		_beam(k, a, b, 0.14, 0.16, GREY_WOOD.darkened(0.08))
	var rc: Array = []
	for p: Vector3 in [Vector3(-2.65, 0, -1.38), Vector3(2.65, 0, -1.38), Vector3(2.65, 0, 1.38), Vector3(-2.65, 0, 1.38)]:
		rc.append(cc + cb * p + UP * 2.7)
	var ra := cc + cb * Vector3(-1.2, 0, 0) + UP * 3.1
	var rb := cc + cb * Vector3(1.2, 0, 0) + UP * 3.1
	_slates(k, rc[0], rc[1], ra, rb, shingle, 0.18, 0.5)
	_slates(k, rc[2], rc[3], rb, ra, shingle, 0.18, 0.5)
	_slates(k, rc[1], rc[2], rb, rb, shingle, 0.18, 0.5)
	_slates(k, rc[3], rc[0], ra, ra, shingle, 0.18, 0.5)
	_roll(k, ra + UP * 0.03, rb + UP * 0.03, 0.035)
	# under it: the bench with a block on it being dressed, blocks waiting
	var bench := cc + cb * Vector3(-0.6, 0, 0.2)
	_crate(k, bench, Vector3(1.8, 0.82, 0.7), 0.45, GREY_WOOD)
	Rubble._stone(_s(k, "stone"), Transform3D(cb, bench + UP * 1.03), Vector3(0.62, 0.4, 0.42), _c(ASHLAR, CUT), rng, 0.01)
	_ashlar(k, cc + cb * Vector3(1.5, 0, 0.3), 0.45, 1.2, 1.4, 0.9, 2, rng)
	_ashlar(k, cc + cb * Vector3(-2.0, 0, -0.5), 0.45, 0.8, 0.9, 0.45, 1, rng)
	_sack(k, cc + cb * Vector3(0.6, 0, -0.8), 0.24, 9.0)
	# the front right platform (a landing for the hoist), its ladder
	_scaffold(k, 0.8, 3.3, 3.1, 5.6, [2.7], 3.4, rng, false)
	_ladder(k, Vector3(1.4, 0.0, 6.3), Vector3(1.4, 2.75, 5.55), 0.46)
	# the yard: a long table with boards stacked on it, stone stacks, timbers, a barrel
	for e: float in [-1.75, 1.25]:
		_sawhorse(k, Vector3(-1.8, 0, e - 0.5), Vector3.RIGHT, 1.3, 0.72)
	_timber_stack(k, Vector3(-1.8, 0, -0.5), Vector3.BACK, 3.4, 1.2, 1.3, rng, PINE, 0.72)
	_ashlar(k, Vector3(1.05, 0, -1.4), 0.1, 2.3, 2.0, 1.7, 4, rng, 0.12)
	_ashlar(k, Vector3(1.0, 0, 1.7), -0.05, 2.0, 2.0, 1.7, 4, rng, 0.15)
	_ashlar(k, Vector3(-0.4, 0, 0.3), 0.6, 0.9, 0.7, 0.88, 2, rng)
	_timber_stack(k, Vector3(-4.5, 0, 0.5), Vector3.RIGHT, 2.0, 0.9, 0.9, rng)
	_barrel(k, Vector3(-4.9, 0, -4.6), 0.28, 0.66)
	_crate(k, Vector3(-4.2, 0, -5.1), Vector3(0.8, 0.8, 0.8), 0.3)
	_spade(k, Vector3(-0.8, 0.14, 2.2), Vector3(-0.55, 1.1, 2.5))



# ---------------------------------------------------------------- the windmill

const MZ := -0.25          # the mill's middle (its sails stand out in front, toward +z)
const HUB := Vector3(0, 5.367, 2.22)
const SAIL_R := 3.38       # (the tips: the model's width, and its top)
const OCT0 := PI / 8.0     # an octagon with a face square to each axis


static func _oc(r: float, i: int, y: float, cz := MZ) -> Vector3:
	var a := OCT0 + TAU * i / 8.0
	return Vector3(cos(a) * r, y, cz + sin(a) * r)


static func _oct_pts(r: float, cz := MZ) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 8:
		var p := _oc(r, i, 0.0, cz)
		out.append(Vector2(p.x, p.z))
	return out


static func _windmill(root: Node3D, id: String) -> void:
	_make(root, id, _windmill_body)


static func _windmill_body(k: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2121
	_bounds(k, Vector3(6.755, 8.747, 4.899))
	var st := _s(k, "stone")
	# the stone base: an octagon battered a little, a door toward the front right, two small windows
	var rb0 := 1.9
	var rb1 := 1.8
	var yb := 1.92
	for i in 8:
		var a0 := _oc(rb0, i, 0.0)
		var a1 := _oc(rb0, i + 1, 0.0)
		var b0 := _oc(rb1, i, yb)
		var b1 := _oc(rb1, i + 1, yb)
		var u := (a0 - a1).normalized()
		var mid_b := (a0 + a1) * 0.5
		var mid_t := (b0 + b1) * 0.5
		var v := (mid_t - mid_b)
		var slant := v.length()
		v /= slant
		var wb := a0.distance_to(a1)
		var wt := b0.distance_to(b1)
		var shape := PackedVector2Array([Vector2(0, 0), Vector2(wb, 0), Vector2(wb * 0.5 + wt * 0.5, slant), Vector2(wb * 0.5 - wt * 0.5, slant)])
		var holes := []
		if i == 0:
			holes.append(_opening(wb * 0.5, 0.82, -0.2, 1.78, "round"))
		elif i == 3 or i == 6:
			holes.append(_opening(wb * 0.5, 0.28, 0.95, 1.45, "square"))
		_face_shape(st, a1, u, v, shape, holes, _c(LIME, ROWS), 0.42, _c(LIME_D, ROWS))
		if i == 0:
			var o := a1 + u * (wb * 0.5)
			_door(k, o + Vector3.UP * 0.0, u, 0.82, 1.78, 0.3, OAK, "round")
			_box(st, o + u.cross(UP).normalized() * 0.15 + UP * 0.05, Vector3(0.3, 0.1, 1.1), _c(LIME_D, SLAB), Basis(u.cross(UP).normalized(), UP, u))
		elif i == 3 or i == 6:
			_box(_s(k, "glass"), a1 + u * (wb * 0.5) + v * 1.2 - u.cross(UP).normalized() * 0.25, Vector3(0.3, 0.5, 0.02), Color(0.03, 0.03, 0.03), Basis(u, UP, u.cross(UP).normalized()))
	# the stage round it: radial joists on knee braces, boards, a rail
	var rd0 := 1.55
	var rd1 := 2.3
	var yd := 2.0
	S._prism(_s(k, "planks"), _oct_pts(rd1), yd - 0.05, yd, Color(0.5, 0.42, 0.33, 1.0), _oct_pts(rd0), yd - 0.05)
	for i in 8:
		var a := OCT0 + TAU * (i + 0.5) / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		var c := Vector3(0, 0, MZ)
		_beam(k, c + d * (rb1 - 0.1) + UP * (yd - 0.14), c + d * (rd1 * 0.924 - 0.05) + UP * (yd - 0.14), 0.12, 0.18, OAK_D, UP)
		# its knee brace (note #25: it stood almost upright, its foot buried 10 cm in the base and its head's square
		# end hanging under the joist; rb1 is the octagon's corner radius, its face is 0.924 of it). Now from the
		# battered face, cut along it, out to the joist's underside, cut along that, let into both.
		var yk := 1.2
		_brace(k, c, d, UP, d.cross(UP), Vector2(lerpf(rb0, rb1, yk / yb) * 0.924, yk), Vector2(rd1 * 0.924 - 0.15, yd - 0.23), Vector2((rb1 - rb0) * 0.924, yb), Vector2(1, 0), 0.1, 0.1, 0.0, OAK_D)
	for i in 8:
		var p0 := _oc(2.17, i, yd)
		var p1 := _oc(2.17, i + 1, yd)
		_beam(k, p0, p0 + UP * 0.6, 0.09, 0.09, OAK, (p0 - Vector3(0, yd, MZ)).normalized())
		_beam(k, p0 + UP * 0.56, p1 + UP * 0.56, 0.09, 0.08, OAK)
		_beam(k, p0 + UP * 0.28, p1 + UP * 0.28, 0.06, 0.07, OAK.darkened(0.05))
		# the fascia round the deck's edge
		_beam(k, _oc(rd1, i, yd - 0.09), _oc(rd1, i + 1, yd - 0.09), 0.03, 0.16, OAK_D, UP)
	# the smock: eight weatherboarded faces leaning in, corner posts, painted white
	var r0 := 1.6
	var r1 := 1.28
	var ys0 := yd
	var ys1 := 4.62
	var paint := Color(0.86, 0.85, 0.8)
	for i in 8:
		var a0 := _oc(r0, i, ys0)
		var a1 := _oc(r0, i + 1, ys0)
		var b0 := _oc(r1, i, ys1)
		var b1 := _oc(r1, i + 1, ys1)
		var u := (a0 - a1).normalized()
		var mb := (a0 + a1) * 0.5
		var mt := (b0 + b1) * 0.5
		var v := (mt - mb).normalized()
		var out := u.cross(v).normalized()
		var n := 13
		for j in n:
			var fa := float(j) / n
			var fb := float(j + 1) / n
			var la := a1.lerp(b1, fa)
			var ra := a0.lerp(b0, fa)
			var lb := a1.lerp(b1, fb)
			var rb := a0.lerp(b0, fb)
			var tn := paint.darkened(0.03 + 0.08 * rng.randf())
			var lip := out * 0.022
			# each board's face leans out at its foot, over the one below; its lower edge shows
			_lq(k, la + lip, ra + lip, rb, lb, tn, out)
			_lq(k, la, ra, ra + lip, la + lip, tn.darkened(0.35), -v)
		# (the inside of the boards: never seen past the posts, but closed)
		_beam(k, a0 + out * 0.03, b0 + out * 0.03, 0.14, 0.14, OAK_D, out)
		if i == 2 or i == 6:
			var wo := mb.lerp(mt, 0.55) + out * 0.03
			_window_light(k, wo, u, 0.42, 0.5)
	# the curb, and the cap's storey on it, its framed and plastered faces, two windows
	for i in 8:
		_beam(k, _oc(1.36, i, 4.7), _oc(1.36, i + 1, 4.7), 0.24, 0.16, OAK_D)
	var rc := 1.55
	for i in 8:
		var c0 := _oc(rc, i, 4.78)
		var c1 := _oc(rc, i + 1, 4.78)
		var u := (c0 - c1).normalized()
		_framed(k, c1, u, c0.distance_to(c1), 1.66, "window" if i in [0, 3, 5] else "plain", OAK)
	# the cap's floor and ceiling closed off under it, inside the walls
	# (Dec 22: its underside set up inside the sill beams; it lay in one plane with theirs, 4.76 up)
	S._prism(_s(k, "planks"), _oct_pts(rc - 0.02), 4.778, 4.8, Color(0.4, 0.33, 0.25, 1.0))
	_cone_roof(k, 8, 1.96, 6.56, 8.2, OCT0, SLATE)
	P.grp(_s(k, "iron"))
	P.lathe(_s(k, "iron"), [[0.0, 8.12], [0.09, 8.13, Color(0.32, 0.33, 0.35)], [0.05, 8.24], [0.025, 8.26], [0.03, 8.36], [0.0, 8.44]], Vector3(0, 0, MZ), 10)
	# the tail pole that winds the cap round to face the wind, down to the stage's rail at the back
	var tp0 := Vector3(0, 4.95, MZ - 1.5)
	var tp1 := Vector3(0.0, 2.62, -2.2)
	_beam(k, tp0, tp1, 0.12, 0.12, OAK_D, Vector3(0, 1, -1))
	for sx: float in [-1.0, 1.0]:
		_beam(k, Vector3(sx * 0.6, 4.86, MZ - 1.35), tp0.lerp(tp1, 0.45), 0.08, 0.08, OAK_D)
	var ch := _s(k, "iron")
	_rod(ch, [tp1 + Vector3(0, -0.05, 0.02), tp1 + Vector3(0.0, -0.4, 0.12)], 0.012, RUST)
	# the windshaft out of the cap, the canister on its end, the sails
	_rod(ch, [Vector3(0, 5.28, MZ + 1.2), HUB + Vector3(0, 0, 0.06)], 0.13, Color(0.3, 0.25, 0.2), 10)
	_rod(ch, [HUB + Vector3(0, 0, -0.16), HUB + Vector3(0, 0, 0.2)], 0.2, Color(0.22, 0.22, 0.23), 10)
	for arm in 4:
		_sail(k, arm, rng)
	# outside: barrels and sacks of grain and flour, a crate, a barrow
	_barrel(k, Vector3(-2.78, 0, -0.35), 0.3, 0.84)
	_barrel(k, Vector3(-2.95, 0, 0.35), 0.26, 0.74, GREY_WOOD)
	_sack(k, Vector3(-2.75, 0, -1.05), 0.3, 1.0)
	_crate(k, Vector3(2.75, 0, -0.9), Vector3(0.7, 0.92, 0.8), 0.3)
	_sack(k, Vector3(2.8, 0, 0.3), 0.32, 2.0)
	_sack(k, Vector3(1.95, 0, 1.55), 0.26, 3.0)
	_sack(k, Vector3(2.35, 0, 1.75), 0.22, 5.0)
	_barrow(k, Vector3(-2.55, 0, 1.45), 0.7)


# One sail: its stock (from the canister out to the tip), the lattice of sail bars, its cloth spread on the trailing
# side. arm 0 points +x, then round anticlockwise seen from the front.
static func _sail(k: Dictionary, arm: int, rng: RandomNumberGenerator) -> void:
	var a := PI * 0.5 * arm
	var d := Vector3(cos(a), sin(a), 0)
	var p := Vector3(-sin(a), cos(a), 0)   # (the trailing side)
	var z := HUB.z
	_beam(k, HUB + d * 0.15 + Vector3(0, 0, 0.0), HUB + d * (SAIL_R - 0.0) + Vector3(0, 0, 0.0), 0.15, 0.13, GREY_WOOD, Vector3.BACK)
	var r0 := 0.85
	var r1 := SAIL_R - 0.08
	var lead := 0.2
	var trail := 0.66
	var zf := z + 0.09
	# hemlaths along both edges, bars across every 32 cm
	for e: float in [-lead, trail]:
		_beam(k, HUB + d * r0 + p * e + Vector3(0, 0, 0.085), HUB + d * r1 + p * e + Vector3(0, 0, 0.085), 0.045, 0.04, GREY_WOOD.darkened(0.05), Vector3.BACK)
	var n := int((r1 - r0) / 0.32)
	for i in n + 1:
		var r := lerpf(r0, r1, float(i) / n)
		_beam(k, HUB + d * r - p * lead + Vector3(0, 0, 0.1), HUB + d * r + p * trail + Vector3(0, 0, 0.1), 0.035, 0.03, GREY_WOOD.lightened(0.05), Vector3.BACK)
	# the cloth: spread in front of the bars, bellying a little between them
	var cl := _s(k, "cloth")
	var canvas := Color(0.8, 0.76, 0.66).darkened(rng.randf() * 0.08)
	var rows := 8
	P.grp(cl)
	for i in rows:
		var ra := lerpf(r0 + 0.05, r1 - 0.05, float(i) / rows)
		var rb := lerpf(r0 + 0.05, r1 - 0.05, float(i + 1) / rows)
		for j in 2:
			var ea := lerpf(0.08, trail - 0.03, j / 2.0)
			var eb := lerpf(0.08, trail - 0.03, (j + 1) / 2.0)
			var sag := func(r: float, e: float) -> Vector3:
				var s := sin(PI * (e - 0.08) / (trail - 0.11)) * 0.035
				return HUB + d * r + p * e + Vector3(0, 0, 0.13 + s)
			CP._quad(cl, sag.call(ra, ea), sag.call(rb, ea), sag.call(rb, eb), sag.call(ra, eb), canvas, Vector3.BACK)
	P.grp0(cl)


# A wooden barrow: a plank tray on two handles, a wheel in front.
static func _barrow(k: Dictionary, c: Vector3, yaw: float) -> void:
	var b := Basis(UP, yaw)
	var x := b.x
	var z := b.z
	var at := func(px: float, py: float, pz: float) -> Vector3: return c + x * px + UP * py + z * pz
	for sx: float in [-1.0, 1.0]:
		_beam(k, at.call(sx * 0.28, 0.42, -0.55), at.call(sx * 0.22, 0.32, 0.6), 0.05, 0.06, GREY_WOOD)
		_beam(k, at.call(sx * 0.27, 0.0, -0.2), at.call(sx * 0.27, 0.38, -0.25), 0.05, 0.05, GREY_WOOD, z)
	_crate(k, at.call(0, 0.36, -0.05), Vector3(0.6, 0.26, 0.75), yaw, GREY_WOOD.lightened(0.05))
	var wheel := []
	for i in 12:
		var a := TAU * i / 12.0
		wheel.append(at.call(0.0, 0.24 + sin(a) * 0.2, 0.62 + cos(a) * 0.2))
	for sx: float in [-1.0, 1.0]:
		var off := x * sx * 0.03
		var pts := []
		for q: Vector3 in wheel:
			pts.append(q + off)
		_wpoly(k, pts, OAK, x * sx)
	_rod(_s(k, "iron"), [at.call(-0.22, 0.24, 0.62), at.call(0.22, 0.24, 0.62)], 0.02, IRON)
	var rim := []
	for i in 13:
		var a := TAU * i / 12.0
		rim.append(at.call(0.0, 0.24 + sin(a) * 0.205, 0.62 + cos(a) * 0.205))
	P.grp(_s(k, "iron"))
	P.tube(_s(k, "iron"), rim, 0.035, IRON, 4)
	P.grp0(_s(k, "iron"))



# ---------------------------------------------------------------- the watermill

const WC := Vector3(0, 3.65, 0)   # the wheel's middle (x, y); it turns on an axle along z
const WR := 3.12                  # to the outer edge of its buckets
const WZ0 := -2.95                # its two rims
const WZ1 := -1.02


static func _watermill(root: Node3D, id: String) -> void:
	_make(root, id, _watermill_body)


static func _watermill_body(k: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3131
	_bounds(k, Vector3(6.3, 9.408, 7.416))
	var st := _s(k, "stone")
	var x0 := -2.62
	var x1 := 2.62
	var z0 := -0.5
	var z1 := 2.68
	var ys := 2.9     # the stone storey's top
	var ye := 7.05    # the frame's top (wall plate)
	# the stone storey: four walls with a door on the right, small windows
	var walls := [
		[Vector3(x0, 0, z1), Vector3.RIGHT, x1 - x0, [_opening(3.6, 0.5, 1.1, 1.8, "square")]],
		[Vector3(x1, 0, z0), Vector3.LEFT, x1 - x0, [_opening(1.0, 0.45, 1.2, 1.85, "square")]],
		[Vector3(x1, 0, z1), Vector3.FORWARD, z1 - z0, [_opening(1.6, 0.95, 0.0, 2.0, "round")]],
		[Vector3(x0, 0, z0), Vector3.BACK, z1 - z0, [_opening(1.6, 0.45, 1.1, 1.8, "square")]],
	]
	for w: Array in walls:
		_face(st, w[0], w[1], UP, w[2], ys, w[3], _c(LIME, ROWS), 0.5, _c(LIME_D, ROWS))
	# the door into the mill room (right side), a sill stone; dark in the windows
	_door(k, Vector3(x1, 0, z1 - 1.6), Vector3.FORWARD, 0.95, 2.0, 0.3, OAK, "round")
	for w: Array in walls:
		var u: Vector3 = w[1]
		var o: Vector3 = w[0]
		var out := u.cross(UP)
		for hole: PackedVector2Array in w[3]:
			var c := Vector2.ZERO
			for p in hole:
				c += p / hole.size()
			if c.y > 1.0:
				_box(_s(k, "glass"), o + u * c.x + UP * c.y - out * 0.35, Vector3(0.6, 0.8, 0.02), Color(0.03, 0.03, 0.03), Basis(u, UP, out))
				_box(st, o + u * c.x + UP * (c.y - 0.4) + out * 0.04, Vector3(0.62, 0.08, 0.14), _c(LIME.lightened(0.05), SLAB), Basis(u, UP, out))
	# quoins: dressed stones up the corners, a coping course on top
	for c: Vector3 in [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)]:
		var sx := signf(c.x)
		var sz := signf(c.z - (z0 + z1) * 0.5)
		for j in 7:
			var y := 0.2 + j * 0.4
			var long_x := j % 2 == 0
			_box(st, c + Vector3(-sx * (0.25 if long_x else 0.12), y, -sz * (0.12 if long_x else 0.25)) + Vector3(sx, 0, sz) * 0.015, Vector3(0.5 if long_x else 0.26, 0.38, 0.26 if long_x else 0.5), _c(LIME.lightened(0.07), SLAB))
	S._prism(st, PackedVector2Array([Vector2(x0 - 0.04, z0 - 0.04), Vector2(x1 + 0.04, z0 - 0.04), Vector2(x1 + 0.04, z1 + 0.04), Vector2(x0 - 0.04, z1 + 0.04)]), ys - 0.14, ys, _c(LIME_D, SLAB), PackedVector2Array([Vector2(x0 + 0.3, z0 + 0.3), Vector2(x1 - 0.3, z0 + 0.3), Vector2(x1 - 0.3, z1 - 0.3), Vector2(x0 + 0.3, z1 - 0.3)]), ys - 0.14, _s(k, "planks"), Color(0.5, 0.39, 0.28, 1.0))   # (Dec 14, test_faces: a boarded floor in its middle: from the frame above, the stone storey stood open and its walls are drawn outside only)
	# the stair up the front to the door of the upper floor, its landing, a rail
	var zs0 := z1
	var zs1 := 3.66
	S._prism(st, PackedVector2Array([Vector2(-2.62, zs0), Vector2(-1.25, zs0), Vector2(-1.25, zs1), Vector2(-2.62, zs1)]), 0.0, ys, _c(LIME, ROWS))
	S._prism(_s(k, "flag"), PackedVector2Array([Vector2(-2.62, zs0), Vector2(-1.25, zs0), Vector2(-1.25, zs1), Vector2(-2.62, zs1)]), ys - 0.01, ys + 0.0, _c(Color(0.47, 0.44, 0.4), 1.0))
	for i in 9:
		var top := ys - 0.29 * (i + 1)
		var xa := -1.25 + 0.3 * i
		Rubble._stone(st, Transform3D(Basis(), Vector3(xa + 0.16, top * 0.5, (zs0 + zs1) * 0.5)), Vector3(0.32, top, zs1 - zs0), _c(LIME.darkened(rng.randf() * 0.12), SLAB), rng, 0.012)
	for i in 4:
		var xa := -2.5 + i * 1.25
		var yb := ys if xa < -1.25 else ys - 0.29 * ((xa + 1.25) / 0.3)
		_post(k, Vector3(xa, yb, zs1 - 0.06), 0.95, 0.08, OAK_D)
	_beam(k, Vector3(-2.55, ys + 0.92, zs1 - 0.06), Vector3(-1.2, ys + 0.92, zs1 - 0.06), 0.07, 0.07, OAK_D)
	_beam(k, Vector3(-1.2, ys + 0.92, zs1 - 0.06), Vector3(1.3, ys + 0.92 - 0.29 * (2.55 / 0.3), zs1 - 0.06), 0.07, 0.07, OAK_D)
	# the framed storeys: two of them, the lower with the door off the landing; square timbers (their eased corners
	# would not show up there and would cost the most of the mill's triangles)
	_plain = true
	var tiers := [[ys, 4.95], [4.95, ye]]
	for t in 2:
		var ya: float = tiers[t][0]
		var yb: float = tiers[t][1]
		var hh := yb - ya
		# front (+z): four bays
		for b in 4:
			var kind := "window" if b in [1, 2] else "plain"
			if t == 0 and b == 0:
				kind = "door"
			_framed(k, Vector3(x0 + 1.31 * b, ya, z1), Vector3.RIGHT, 1.31, hh, kind)
		for b in 4:
			_framed(k, Vector3(x1 - 1.31 * b, ya, z0), Vector3.LEFT, 1.31, hh, "window" if t == 1 and b == 1 else "plain")
		for b in 3:
			_framed(k, Vector3(x1, ya, z1 - 1.06 * b), Vector3.FORWARD, 1.06, hh, "window" if b == 1 else "plain")
			_framed(k, Vector3(x0, ya, z0 + 1.06 * b), Vector3.BACK, 1.06, hh, "window" if b == 1 and t == 1 else "plain")
		# the jetty beam between the storeys
		if t == 0:
			for e: Array in [[Vector3(x0, 4.95, z1 + 0.06), Vector3(x1, 4.95, z1 + 0.06)], [Vector3(x0, 4.95, z0 - 0.06), Vector3(x1, 4.95, z0 - 0.06)]]:
				_beam(k, e[0], e[1], 0.1, 0.2, OAK_D)
	# the gables (at the ends, x): plaster up to the roof's underside, rafters along the rakes, a king post, a
	# collar, a small window; the knee walls along the front and back up to the roof
	var zr := 1.42
	var yr := 9.2
	var slope := (yr - 7.2) / (3.66 - zr)
	var yf := yr - (z1 - zr) * slope    # the roof over the front wall
	var yk := yr - (zr - z0) * slope    # over the back wall
	for sx: float in [-1.0, 1.0]:
		var xg := sx * x1
		var out := Vector3(sx, 0, 0)
		var poly := [Vector3(xg, ye, z0), Vector3(xg, yk, z0), Vector3(xg, yr, zr), Vector3(xg, yf, z1), Vector3(xg, ye, z1)]
		var pl := _s(k, "plaster")
		var cc := Vector3.ZERO
		for p: Vector3 in poly:
			cc += p / poly.size()
		cc += out * 0.01
		for i in poly.size():
			var pa: Vector3 = poly[i] + out * 0.01
			var pb: Vector3 = poly[(i + 1) % poly.size()] + out * 0.01
			var trip := [cc, pa, pb] if (pa - cc).cross(pb - cc).dot(out) < 0.0 else [cc, pb, pa]
			for p: Vector3 in trip:
				pl.set_normal(out)
				pl.set_color(PLASTER)
				pl.set_uv(Vector2(p.z - z0, p.y - ye))
				pl.set_uv2(Vector2(z1 - z0, yr - ye))
				pl.add_vertex(p)
			# (Dec 14, test_faces: its back too, on the same corners, for the roof space inside)
			for p: Vector3 in [trip[0], trip[2], trip[1]]:
				pl.set_normal(-out)
				pl.set_color(PLASTER.darkened(0.1))
				pl.set_uv(Vector2(p.z - z0, p.y - ye))
				pl.set_uv2(Vector2(z1 - z0, yr - ye))
				pl.add_vertex(p)
		var o4 := out * 0.04
		_beam(k, Vector3(xg, ye, zr) + o4, Vector3(xg, yr - 0.12, zr) + o4, 0.15, 0.14, OAK, out)
		_beam(k, Vector3(xg, ye + 1.05, zr - (yr - ye - 1.05) / slope + 0.08) + o4, Vector3(xg, ye + 1.05, zr + (yr - ye - 1.05) / slope - 0.08) + o4, 0.14, 0.14, OAK, out)
		var drop := 0.14   # (Dec 21: right under the roof's boards. At 0.07 their tops came up through the slates, a stripe of wood down each end of the roof)
		_beam(k, Vector3(xg, yk - drop, z0) + o4, Vector3(xg, yr - drop, zr) + o4, 0.14, 0.14, OAK, out)
		_beam(k, Vector3(xg, yr - drop, zr) + o4, Vector3(xg, yf - drop, z1) + o4, 0.14, 0.14, OAK, out)
		_beam(k, Vector3(xg, ye + 0.07, z0) + o4, Vector3(xg, ye + 0.07, z1) + o4, 0.16, 0.14, OAK_D, out)
		_window_light(k, Vector3(xg + sx * 0.03, ye + 0.22, zr - sx * 0.55), Vector3(0, 0, -sx), 0.45, 0.6)
	# knee walls: studs and plaster between the storey's head and the roof
	for side: Array in [[z1, yf, Vector3.RIGHT, x0], [z0, yk, Vector3.LEFT, x1]]:
		var zz: float = side[0]
		var top: float = side[1]
		var u: Vector3 = side[2]
		var o := Vector3(side[3], ye, zz)
		var out := u.cross(UP)
		_panel(k, o + u * 0.08 + out * 0.0, u, UP, x1 - x0 - 0.16, top - ye)
		var nst := 7
		for i in nst + 1:
			var xs := 0.08 + (x1 - x0 - 0.16) * i / nst
			_beam(k, o + u * xs + out * -0.06, o + u * xs + UP * (top - ye - 0.06) + out * -0.06, 0.12, 0.16, OAK, out)
		_beam(k, o + UP * (top - ye - 0.12) + out * -0.06, o + u * (x1 - x0) + UP * (top - ye - 0.12) + out * -0.06, 0.16, 0.12, OAK_D, out)
	# the roof: slates, ridge along x; barge boards and finials at the gables; a dormer each side
	var xe := 2.95
	var front_e := [Vector3(-xe, 7.2, 3.66), Vector3(xe, 7.2, 3.66)]
	var back_e := [Vector3(xe, 7.2, zr - (3.66 - zr)), Vector3(-xe, 7.2, zr - (3.66 - zr))]
	var r0 := Vector3(-xe, yr, zr)
	var r1 := Vector3(xe, yr, zr)
	_slates(k, front_e[0], front_e[1], r0, r1, SLATE, 0.2, 1.0)
	_slates(k, back_e[0], back_e[1], r1, r0, SLATE, 0.2, 1.0)
	_roll(k, r0 + UP * 0.04, r1 + UP * 0.04, 0.05)
	for sx: float in [-1.0, 1.0]:
		var xb := sx * (xe + 0.03)
		_beam(k, Vector3(xb, 7.2, 3.6), Vector3(xb, yr, zr), 0.05, 0.22, OAK_D, UP)
		_beam(k, Vector3(xb, 7.2, zr - (3.6 - zr)), Vector3(xb, yr, zr), 0.05, 0.22, OAK_D, UP)
		_beam(k, Vector3(xb, yr - 0.1, zr), Vector3(xb, 9.36, zr), 0.1, 0.1, OAK_D, Vector3.BACK)
	for sz: float in [1.0, -1.0]:
		_dormer(k, zr, yr, slope, sz)
	_plain = false
	# the wheel at the back, its pier, its axle into the mill
	_mill_wheel(k, rng)
	# the pier: a stone pillar stepped down at its sides, the axle's bearing in it
	var pz0 := -3.708
	var pz1 := -3.08
	S._prism(st, PackedVector2Array([Vector2(-0.62, pz0), Vector2(0.62, pz0), Vector2(0.62, pz1), Vector2(-0.62, pz1)]), 0.0, 4.4, _c(LIME, ROWS), PackedVector2Array(), 0.0, null, Color.WHITE, false)
	Rubble._stone(st, Transform3D(Basis(), Vector3(0, 4.5, (pz0 + pz1) * 0.5 + 0.03)), Vector3(1.3, 0.2, 0.6), _c(LIME.lightened(0.05), SLAB), rng, 0.01)
	for sx: float in [-1.0, 1.0]:
		var pts := PackedVector2Array([Vector2(sx * 0.6, pz0), Vector2(sx * 1.1, pz0), Vector2(sx * 1.1, pz1), Vector2(sx * 0.6, pz1)])
		if sx < 0.0:
			pts.reverse()
		S._prism(st, pts, 0.0, 0.9, _c(LIME, ROWS), PackedVector2Array(), 0.0, null, Color.WHITE, false)
		var a := Vector3(sx * 1.1, 0.9, pz0)
		var b := Vector3(sx * 1.1, 0.9, pz1)
		var c := Vector3(sx * 0.62, 1.4, pz1)
		var d := Vector3(sx * 0.62, 1.4, pz0)
		P.grp(st)
		CP._quad(st, a, b, c, d, _c(LIME_D, SLAB), Vector3(sx, 1.0, 0))
		for zz: float in [pz0, pz1]:
			P.grp(st)
			CP._tri(st, Vector3(sx * 1.1, 0.9, zz), Vector3(sx * 0.62, 1.4, zz), Vector3(sx * 0.62, 0.9, zz), _c(LIME_D, ROWS), Vector3(0, 0, signf(zz - (pz0 + pz1) * 0.5)))
	_beam(k, Vector3(-0.25, WC.y - 0.3, pz1 + 0.06), Vector3(0.25, WC.y - 0.3, pz1 + 0.06), 0.12, 0.2, OAK_D)
	# sacks by the door, a cart wheel against the wall
	_sack(k, Vector3(2.85, 0, 2.2), 0.24, 3.0)
	_sack(k, Vector3(2.88, 0, 1.6), 0.22, 4.0)


# A dormer on the roof's slope (sz +1 front, -1 back): a little gabled front with a casement, plastered cheeks, its
# own slated roof running back into the main one.
static func _dormer(k: Dictionary, zr: float, yr: float, slope: float, sz: float) -> void:
	var w := 0.95
	var zf := zr + sz * 1.55           # its front face
	var yf := yr - 1.55 * slope        # where the main roof meets that face
	var ye := yf + 0.72                # its eaves
	var ya := ye + 0.55                # its ridge
	var zb := zr + sz * ((yr - ya) / slope)   # where its ridge runs into the main roof
	var out := Vector3(0, 0, sz)
	var u := Vector3(sz, 0, 0)
	# the front: framed, with a low casement. (Dec 21: drawn for its own height. It was a storey's framing squeezed into 72 cm:
	# no pane, and the rail under the sill lay above the frame, its ends out through the dormer's slates.)
	var t := 0.12
	var h := ye - yf
	var W := w * 2.0
	var at := func(x: float, y: float, z := -0.06) -> Vector3: return Vector3(-sz * w, yf, zf) + u * x + UP * y + out * z
	for y: float in [t * 0.5, h - t * 0.5]:
		_beam(k, at.call(0.0, y), at.call(W, y), t, 0.16, OAK, out)
	for x: float in [t * 0.5, w - 0.35 - t * 0.5, w + 0.35 + t * 0.5, W - t * 0.5]:
		_beam(k, at.call(x, t), at.call(x, h - t), t, 0.16, OAK, out)
	_panel(k, at.call(t, t, 0.0), u, UP, w - 0.35 - t * 2.0, h - t * 2.0)
	_panel(k, at.call(w + 0.35 + t, t, 0.0), u, UP, w - 0.35 - t * 2.0, h - t * 2.0)
	_window_light(k, at.call(w, t, -0.1), u, 0.7, h - t * 2.0)
	_beam(k, at.call(w - 0.41, t - 0.02, 0.05), at.call(w + 0.41, t - 0.02, 0.05), 0.1, 0.04, OAK.darkened(0.1), UP)
	# its little gable, plastered
	var pl := _s(k, "plaster")
	var tri := [Vector3(-w, ye, zf + sz * 0.01), Vector3(w, ye, zf + sz * 0.01), Vector3(0, ya, zf + sz * 0.01)]
	if (tri[1] - tri[0]).cross(tri[2] - tri[0]).dot(out) > 0.0:
		tri = [tri[0], tri[2], tri[1]]
	for p: Vector3 in tri:
		pl.set_normal(out)
		pl.set_color(PLASTER)
		pl.set_uv(Vector2(p.x + w, p.y - ye))
		pl.set_uv2(Vector2(w * 2.0, ya - ye))
		pl.add_vertex(p)
	# (Dec 14, test_faces: the gable's and cheeks' backs too, on the same corners: they show from the roof space)
	for p: Vector3 in [tri[0], tri[2], tri[1]]:
		pl.set_normal(-out)
		pl.set_color(PLASTER.darkened(0.1))
		pl.set_uv(Vector2(p.x + w, p.y - ye))
		pl.set_uv2(Vector2(w * 2.0, ya - ye))
		pl.add_vertex(p)
	# the cheeks: triangles from the front back to where the slope comes up to the eave line
	for sx: float in [-1.0, 1.0]:
		var zc := zr + sz * ((yr - ye) / slope)
		var a := Vector3(sx * w, yf, zf)
		var b := Vector3(sx * w, ye, zf)
		var c := Vector3(sx * w, ye, zc)
		var cheek := [a, b, c] if (b - a).cross(c - a).dot(Vector3(sx, 0, 0)) < 0.0 else [a, c, b]
		for p: Vector3 in cheek:
			pl.set_normal(Vector3(sx, 0, 0))
			pl.set_color(PLASTER.darkened(0.05))
			pl.set_uv(Vector2(absf(p.z - zf), p.y - yf))
			pl.set_uv2(Vector2(absf(zc - zf), ye - yf))
			pl.add_vertex(p)
		for p: Vector3 in [cheek[0], cheek[2], cheek[1]]:
			pl.set_normal(Vector3(-sx, 0, 0))
			pl.set_color(PLASTER.darkened(0.15))
			pl.set_uv(Vector2(absf(p.z - zf), p.y - yf))
			pl.set_uv2(Vector2(absf(zc - zf), ye - yf))
			pl.add_vertex(p)
	# its roof: two slopes from the front back to the main roof
	for sx: float in [-1.0, 1.0]:
		var e0 := Vector3(sx * (w + 0.12), ye - 0.05, zf + sz * 0.15)
		var e1 := Vector3(sx * (w + 0.12), ye - 0.05, zr + sz * ((yr - ye) / slope))
		var t0 := Vector3(0, ya, zf + sz * 0.15)
		var t1 := Vector3(0, ya, zb)
		if (e1 - e0).dot(t1 - t0) < 0.0:
			var sw := t0
			t0 = t1
			t1 = sw
		_slates(k, e0, e1, t0, t1, SLATE, 0.18, 0.4)
		# (Dec 21: its barge board stands on edge outside the slates' ends, as the big roof's do; it lay flat, half in them)
		var fe := Vector3(e0.x, e0.y, zf + sz * 0.17)
		_beam(k, fe, Vector3(0, ya, zf + sz * 0.17), 0.04, 0.16, OAK_D, UP)
	_roll(k, Vector3(0, ya + 0.03, zf + sz * 0.15), Vector3(0, ya + 0.03, zb), 0.035)


# The overshot wheel: two rims of curved felloes, eight arms a side into an oak hub, buckets between the rims, the
# axle from the pier into the mill.
static func _mill_wheel(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var n := 20
	var ri := 2.78
	_plain = true
	for z: float in [WZ0, WZ1]:
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var p0 := WC + Vector3(cos(a0), sin(a0), 0) * (ri + WR - 0.04) * 0.5 + Vector3(0, 0, z)
			var p1 := WC + Vector3(cos(a1), sin(a1), 0) * (ri + WR - 0.04) * 0.5 + Vector3(0, 0, z)
			_beam(k, p0, p1, 0.1, WR - 0.04 - ri, OAK.darkened(rng.randf() * 0.1), Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0))
		for i in 8:
			var a := TAU * i / 8.0 + 0.2
			var d := Vector3(cos(a), sin(a), 0)
			_beam(k, WC + d * 0.3 + Vector3(0, 0, z), WC + d * (ri + 0.05) + Vector3(0, 0, z), 0.12, 0.16, OAK, Vector3.BACK)
		# iron straps where the arms meet the rim
	# the buckets: boards across between the rims, each a back and a sole
	for i in n * 2:
		var a := TAU * i / (n * 2)
		var d := Vector3(cos(a), sin(a), 0)
		var t := Vector3(-sin(a), cos(a), 0)
		var p := WC + d * (WR - 0.17)
		_beam(k, p + Vector3(0, 0, WZ0 + 0.05), p + Vector3(0, 0, WZ1 - 0.05), 0.3, 0.035, OAK.darkened(0.1 + rng.randf() * 0.1), t + d * 0.6)
	# the sole: the boarded drum inside the buckets
	for i in n * 2:
		var a0 := TAU * i / (n * 2)
		var a1 := TAU * (i + 1) / (n * 2)
		var pa := WC + Vector3(cos(a0), sin(a0), 0) * ri
		var pb := WC + Vector3(cos(a1), sin(a1), 0) * ri
		var outn := Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0)
		_lq(k, pa + Vector3(0, 0, WZ0 + 0.05), pb + Vector3(0, 0, WZ0 + 0.05), pb + Vector3(0, 0, WZ1 - 0.05), pa + Vector3(0, 0, WZ1 - 0.05), OAK_D, outn)
		_lq(k, pa + Vector3(0, 0, WZ0 + 0.05), pb + Vector3(0, 0, WZ0 + 0.05), pb + Vector3(0, 0, WZ1 - 0.05), pa + Vector3(0, 0, WZ1 - 0.05), OAK_D.darkened(0.3), -outn)
	# the hub and the axle
	var iron := _s(k, "iron")
	_rod(iron, [Vector3(WC.x, WC.y, -3.3), Vector3(WC.x, WC.y, -0.35)], 0.13, Color(0.3, 0.25, 0.2), 10)
	_rod(iron, [Vector3(WC.x, WC.y, WZ0 - 0.15), Vector3(WC.x, WC.y, WZ1 + 0.15)], 0.36, OAK_D, 8)
	for z: float in [WZ0 - 0.1, WZ1 + 0.1, (WZ0 + WZ1) * 0.5]:
		var ring := []
		for i in 13:
			var a := TAU * i / 12.0
			ring.append(WC + Vector3(cos(a) * 0.37, sin(a) * 0.37, z))
		P.grp(iron)
		P.tube(iron, ring, 0.02, IRON, 4)
	P.grp0(iron)
	_plain = false



# ---------------------------------------------------------------- the lumber mill

static func _rect(x0: float, x1: float, z0: float, z1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)])


static func _lumbermill(root: Node3D, id: String) -> void:
	_make(root, id, _lumbermill_body)


# A tall timber-framed mill tower on a stone plinth: a closed ground storey, an open drying loft stacked with boards,
# a gallery round the top room, a slate roof (ridge along x). A lean-to off its right side over the saw bench, a jib
# crane out over the yard lifting a log on its dogs, logs and boards about the yard.
static func _lumbermill_body(k: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	_bounds(k, Vector3(8.202, 10.247, 7.135))
	var st := _s(k, "stone")
	var x0 := -2.5
	var x1 := 0.3
	var z0 := -3.15
	var z1 := -0.45
	var yp := 1.0      # the plinth's top: the ground floor
	var yl := 3.5      # the loft floor
	var yg := 6.0      # the gallery and the top room's floor
	var ye := 8.27     # the top room's wall plate
	var yr := 9.5      # the ridge
	var zr := (z0 + z1) * 0.5
	var slope := (yr - 7.95) / (zr - (-0.1))
	slope = absf(slope)
	# the plinth, its cap; steps up to the door
	S._prism(st, _rect(x0 - 0.15, x1 + 0.15, z0 - 0.15, z1 + 0.15), 0.0, yp - 0.12, _c(LIME, ROWS), PackedVector2Array(), 0.0, null, Color.WHITE, false)
	S._prism(st, _rect(x0 - 0.2, x1 + 0.2, z0 - 0.2, z1 + 0.2), yp - 0.12, yp, _c(LIME.lightened(0.05), SLAB), PackedVector2Array(), 0.0, null, Color.WHITE, true)   # (Dec 14: underside drawn: it overhangs)
	_flight(k, -2.3, -1.3, z1 + 0.2, yp, 4, 0.25, 0.28, rng)
	_plain = true
	# the ground storey: the door at the front left, a window round each other side
	for b in 2:
		_framed(k, Vector3(x0 + 1.4 * b, yp, z1), Vector3.RIGHT, 1.4, yl - yp, "door" if b == 0 else "plain")
		_framed(k, Vector3(x1 - 1.4 * b, yp, z0), Vector3.LEFT, 1.4, yl - yp, "window" if b == 1 else "plain")
		_framed(k, Vector3(x1, yp, z1 - 1.35 * b), Vector3.FORWARD, 1.35, yl - yp, "window" if b == 0 else "plain")
		_framed(k, Vector3(x0, yp, z0 + 1.35 * b), Vector3.BACK, 1.35, yl - yp, "window" if b == 1 else "plain")
	# the drying loft: open on all sides, posts, braces, a rail; boards stacked on its floor in stickers
	S._prism(_s(k, "planks"), _rect(x0, x1, z0, z1), yl - 0.1, yl, Color(0.5, 0.39, 0.28, 1.0), PackedVector2Array(), 0.0, null, Color.WHITE, true)   # (Dec 14: underside drawn: the storey under it is open to the door)
	var corners := [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var along := (b - a).normalized()
		var out := UP.cross(along)
		var inset := -out * 0.09
		for f: float in [0.0, 0.5]:
			var p := a.lerp(b, f) + inset + along * (0.09 if f == 0.0 else 0.0)
			_beam(k, p + UP * yl, p + UP * (yg - 0.1), 0.18, 0.18, OAK, along)
		var e8 := along * 0.008   # (Dec 17: the ends 8 mm inside the corner posts, not in their faces)
		_beam(k, a + inset + e8 + UP * (yg - 0.18), b + inset - e8 + UP * (yg - 0.18), 0.18, 0.16, OAK_D, out)
		if i != 2:
			_beam(k, a + inset + e8 + UP * (yl + 0.95), b + inset - e8 + UP * (yl + 0.95), 0.1, 0.08, OAK, out)
		for f: float in [0.0, 0.5, 1.0]:
			var p := a.lerp(b, f) + inset
			for sd: float in [-1.0, 1.0]:
				if (f == 0.0 and sd < 0.0) or (f == 1.0 and sd > 0.0):
					continue
				var bw := 0.088 if f == 1.0 else 0.1   # (two braces meet at a corner: not in one plane)
				# (note #25: the corner braces' feet started on the post's outer edge and poked out of the building;
				# now each is cut along the post's face and the plate's underside and let into both)
				var xp := 0.09 if f == 0.5 else 0.18
				_brace(k, p, along * sd, UP, out, Vector2(xp, yg - 0.82), Vector2(xp + 0.42, yg - 0.27), Vector2(0, 1), Vector2(1, 0), bw, bw, 0.0, OAK_D)
	_timber_stack(k, Vector3(-1.1, 0, -2.45), Vector3.RIGHT, 2.3, 0.85, yl + 0.95, rng, PINE.darkened(0.1), yl)
	_timber_stack(k, Vector3(-1.2, 0, -1.25), Vector3.RIGHT, 2.1, 0.7, yl + 0.6, rng, PINE.darkened(0.05), yl)
	# the gallery round the top room, on brackets; its rail
	var gx0 := x0 - 0.45
	var gx1 := x1 + 0.45
	var gz0 := z0 - 0.36
	var gz1 := z1 + 0.4
	S._prism(_s(k, "planks"), _rect(gx0, gx1, gz0, gz1), yg - 0.1, yg, Color(0.5, 0.39, 0.28, 1.0), PackedVector2Array(), 0.0, null, Color.WHITE, true)   # (Dec 14: underside drawn)
	var gc := [Vector3(gx0, yg, gz0), Vector3(gx1, yg, gz0), Vector3(gx1, yg, gz1), Vector3(gx0, yg, gz1)]
	for i in 4:
		var a: Vector3 = gc[i]
		var b: Vector3 = gc[(i + 1) % 4]
		var along := (b - a).normalized()
		var out := UP.cross(along)
		var ln := a.distance_to(b)
		_beam(k, a + out * 0.025 + UP * -0.12, b + out * 0.025 + UP * -0.12, 0.05, 0.22, OAK_D, UP)
		var np := maxi(2, int(round(ln / 1.1)))
		for j in np:   # (Dec 17: the corner post at j == np was the next side's j == 0 again, drawn twice: it flickered)
			var p := a.lerp(b, float(j) / np) - out * 0.05 - along * (-0.05 if j == 0 else 0.0)
			_beam(k, p, p + UP * 0.92, 0.09, 0.09, OAK, along)
		var ry := 0.008 * (i % 2)   # (the rails cross at the corners: not in one plane)
		_beam(k, a - out * 0.05 + UP * (0.92 + ry), b - out * 0.05 + UP * (0.92 + ry), 0.11, 0.06, OAK, UP)
		_beam(k, a - out * 0.05 + UP * (0.45 + ry), b - out * 0.05 + UP * (0.45 + ry), 0.07, 0.05, OAK, out)
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var along := (b - a).normalized()
		var out := UP.cross(along)
		for f: float in [0.0, 0.5]:
			# from the loft's posts (their outer faces) out and up under the gallery's edge
			var p := a.lerp(b, f) + along * (0.09 if f == 0.0 else 0.0)
			var reach := 0.36 if absf(out.z) > 0.5 else 0.45
			# (note #25: its foot's square end ran into the post, its head hung 4 cm under the gallery's floor; now cut
			# along the post's face and the floor's underside, let into both, its outer edge by the edge board)
			var gq := Vector2(reach - 0.06, yg - 0.1)
			for it in 4:
				gq.x = reach - 0.01 - 0.05 / maxf(absf((gq - Vector2(0.0, yg - 0.9)).normalized().y), 0.2)
			_brace(k, Vector3(p.x, 0, p.z), out, UP, along, Vector2(0.0, yg - 0.9), gq, Vector2(0, 1), Vector2(1, 0), 0.1, 0.1, 0.0, OAK_D)
	# the top room
	for b in 2:
		_framed(k, Vector3(x0 + 1.4 * b, yg, z1), Vector3.RIGHT, 1.4, ye - yg, "window" if b == 0 else "door")
		_framed(k, Vector3(x1 - 1.4 * b, yg, z0), Vector3.LEFT, 1.4, ye - yg, "window" if b == 0 else "plain")
		_framed(k, Vector3(x1, yg, z1 - 1.35 * b), Vector3.FORWARD, 1.35, ye - yg, "window" if b == 1 else "plain")
		_framed(k, Vector3(x0, yg, z0 + 1.35 * b), Vector3.BACK, 1.35, ye - yg, "window" if b == 0 else "plain")
	# the gables and the roof
	for sx: float in [-1.0, 1.0]:
		var xg := x0 if sx < 0.0 else x1
		var out := Vector3(sx, 0, 0)
		var tri := [Vector3(xg, ye, z0), Vector3(xg, ye, z1), Vector3(xg, yr - 0.08, zr)]
		if (tri[1] - tri[0]).cross(tri[2] - tri[0]).dot(out) > 0.0:
			tri = [tri[0], tri[2], tri[1]]
		var pl := _s(k, "plaster")
		for p: Vector3 in tri:
			pl.set_normal(out)
			pl.set_color(PLASTER)
			pl.set_uv(Vector2(p.z - z0, p.y - ye))
			pl.set_uv2(Vector2(z1 - z0, yr - ye))
			pl.add_vertex(p + out * 0.01)
		var o4 := out * 0.04
		# (Dec 17: king post, rafters and tie beam crossed in one plane: now 6 mm apart in depth)
		_beam(k, Vector3(xg, ye, zr) + o4, Vector3(xg, yr - 0.15, zr) + o4, 0.14, 0.14, OAK, out)
		_beam(k, Vector3(xg, ye, z0 + 0.1) + o4, Vector3(xg, yr - 0.1, zr) + o4, 0.13, 0.128, OAK, out)
		_beam(k, Vector3(xg, ye, z1 - 0.1) + o4, Vector3(xg, yr - 0.1, zr) + o4, 0.13, 0.104, OAK, out)
		# (Dec 21: the tie beam ends under the roof's boards; its square ends stood up through the slates)
		var run := (yr - ye - 0.145 - 0.06) / slope
		_beam(k, Vector3(xg, ye + 0.07, maxf(z0, zr - run)) + o4, Vector3(xg, ye + 0.07, minf(z1, zr + run)) + o4, 0.15, 0.116, OAK_D, out)
	_plain = false
	var ra := Vector3(x0 - 0.22, yr, zr)
	var rb := Vector3(x1 + 0.22, yr, zr)
	for ez: float in [-0.1, zr - (-0.1 - zr)]:
		var e0 := Vector3(ra.x, 7.95, ez)
		var e1 := Vector3(rb.x, 7.95, ez)
		_slates(k, e0, e1, ra, rb, SLATE, 0.2, 1.0)
		var out := Vector3(0, 0, signf(ez - zr))
		_beam(k, e0 + Vector3(0, -0.08, 0) - out * 0.02, e1 + Vector3(0, -0.08, 0) - out * 0.02, 0.04, 0.16, OAK_D, UP)
		for xb: float in [ra.x + 0.03, rb.x - 0.03]:   # (the two slopes' verge boards cross at the ridge: 6 mm apart)
			_beam(k, Vector3(xb, 7.93, ez), Vector3(xb, yr, zr), 0.05 if ez < zr else 0.038, 0.2, OAK_D, UP)
	_roll(k, ra + UP * 0.04, rb + UP * 0.04, 0.05)
	_lean_to(k, x1, rng)
	_jib_crane(k, gz1, yg)
	# the yard: logs, the chopping block and its axe, boards stickered to dry
	_log_stack(k, Vector3(-3.42, 0, -1.0), Vector3.BACK, 2.6, 0.2, [3, 2, 1], rng)
	_log_stack(k, Vector3(-2.75, 0, 1.15), Vector3.RIGHT, 1.1, 0.17, [3, 2], rng)
	_log(k, Vector3(-3.0, 0.03, 2.3), Vector3(-3.0, 0.5, 2.3), 0.3)
	_beam(k, Vector3(-3.02, 0.46, 2.3), Vector3(-2.7, 0.95, 2.45), 0.04, 0.035, OAK, Vector3.BACK)
	_box(_s(k, "iron"), Vector3(-3.0, 0.47, 2.3), Vector3(0.16, 0.1, 0.03), IRON, Basis(Vector3(0.53, 0.8, 0.25).normalized().cross(Vector3.BACK).normalized(), Vector3(0.53, 0.8, 0.25).normalized(), Vector3.BACK))
	_timber_stack(k, Vector3(1.3, 0, 2.35), Vector3.RIGHT, 2.2, 0.9, 0.85, rng, PINE)
	_log(k, Vector3(0.5, 0.19, 1.32), Vector3(2.7, 0.2, 1.38), 0.19)
	_log(k, Vector3(2.9, 0.17, 0.9), Vector3(3.9, 0.17, 1.6), 0.17)
	for e: Array in [[-2.5, 0.0, 0.55, 0.16], [0.42, 0.0, -0.3, 0.14], [3.85, 0.0, -1.0, 0.15], [-3.9, 0.0, 0.7, 0.15]]:
		S._weed(k, Vector3(e[0], e[1], e[2]), e[3], 700 + int(e[0] * 10.0))


# The lean-to off the tower's right side over the saw bench: posts, a plate, rafters, shingles; the bench under it.
static func _lean_to(k: Dictionary, xw: float, rng: RandomNumberGenerator) -> void:
	var xo := 4.05
	var y_hi := 5.7
	var y_lo := 4.0
	var za := -3.25
	var zb := -0.33
	var ry := func(x: float) -> float: return y_hi - (x - xw) * (y_hi - y_lo) / (xo - xw)
	var shingle := Color(0.42, 0.33, 0.25)
	_slates(k, Vector3(xo, y_lo, za), Vector3(xo, y_lo, zb), Vector3(xw + 0.02, y_hi, za), Vector3(xw + 0.02, y_hi, zb), shingle, 0.18, 0.7)
	_plain = true
	var px := 3.82
	var zs := [za + 0.12, (za + zb) * 0.5, zb - 0.12]
	for zi in 3:
		var z: float = zs[zi]
		_beam(k, Vector3(px, 0, z), Vector3(px, ry.call(px) - 0.22, z), 0.18, 0.18, GREY_WOOD, Vector3.RIGHT)
		_box(_s(k, "stone"), Vector3(px, 0.08, z), Vector3(0.34, 0.16, 0.34), _c(LIME, SLAB))
		# knee braces up to the plate (note #25: one ran from each post toward the tower and stopped 6 cm under the
		# rafters, the middle one under no rafter at all; now in the plate's plane, cut along the post's face and the
		# plate's underside and let into both: the end posts' inward, the middle post's both ways)
		var yu: float = ry.call(px) - 0.24
		for sg: float in ([1.0] if zi == 0 else ([-1.0] if zi == 2 else [1.0, -1.0])):
			_brace(k, Vector3(px, 0, z), Vector3.BACK * sg, UP, Vector3.RIGHT, Vector2(0.09, yu - 0.5), Vector2(0.49, yu), Vector2(0, 1), Vector2(1, 0), 0.1, 0.1, 0.0, GREY_WOOD.darkened(0.1), 77.0 if zi == 1 and sg < 0.0 else -1.0)
	_beam(k, Vector3(px, ry.call(px) - 0.15, za), Vector3(px, ry.call(px) - 0.15, zb), 0.18, 0.16, GREY_WOOD, Vector3.RIGHT)
	_beam(k, Vector3(xw + 0.07, y_hi - 0.16, za), Vector3(xw + 0.07, y_hi - 0.16, zb), 0.14, 0.18, GREY_WOOD, Vector3.RIGHT)
	var n := 6
	for i in n:
		var z := lerpf(za + 0.08, zb - 0.08, float(i) / (n - 1))
		_beam(k, Vector3(xw + 0.05, y_hi - 0.07, z), Vector3(xo - 0.05, y_lo - 0.07, z), 0.08, 0.12, GREY_WOOD, Vector3(y_hi - y_lo, xo - xw, 0).normalized())
	# the saw bench: two stone piers, a timber table with a slot, the blade in it on its axle, the drum that drives it
	var bx := 1.55
	var bz0 := -2.9
	var bz1 := 0.5
	for sx: float in [-1.0, 1.0]:
		var xa := bx + sx * 0.06
		var xb := bx + sx * 0.6
		S._prism(_s(k, "stone"), _rect(minf(xa, xb), maxf(xa, xb), bz0 + 0.1, bz1 - 0.1), 0.0, 0.7, _c(LIME, ROWS), PackedVector2Array(), 0.0, null, Color.WHITE, false)
		_beam(k, Vector3((xa + xb) * 0.5, 0.82, bz0), Vector3((xa + xb) * 0.5, 0.82, bz1), absf(xb - xa), 0.24, OAK, UP)
	for z: float in [bz0 + 0.3, -0.9, bz1 - 0.3]:
		_beam(k, Vector3(bx - 0.66, 0.6, z), Vector3(bx + 0.66, 0.6, z), 0.14, 0.14, OAK_D, Vector3.BACK)
	_plain = false
	# (Ted, Dec 17: "could use a little more detail on the saw blade and assembly". The blade now has hooked teeth
	# with gullets, every tooth's tip set out to one side or the other, collars and a nut on the arbor; the arbor runs
	# in iron pillow blocks on the posts; a pulley on its end takes a leather belt up to the line shaft, which comes out
	# of the tower's wall under the lean-to on hangers; the log rides a carriage on iron rails, held by dogs.)
	var c := Vector3(bx, 1.5, -0.45)
	_saw_blade(k, c, 1.25, 40)
	var iron := _s(k, "iron")
	_rod(iron, [c + Vector3(-0.75, 0, 0), c + Vector3(1.12, 0, 0)], 0.05, IRON, 8)
	for sx: float in [-1.0, 1.0]:
		_beam(k, c + Vector3(sx * 0.66, -0.9, 0), c + Vector3(sx * 0.66, 0.1, 0), 0.16, 0.2, OAK_D, Vector3.RIGHT)
		# the pillow block on the post's top: a cast body, its cap, two bolts
		_box(iron, c + Vector3(sx * 0.66, -0.02, 0), Vector3(0.26, 0.17, 0.24), IRON)
		_box(iron, c + Vector3(sx * 0.66, 0.085, 0), Vector3(0.22, 0.05, 0.3), RUST)
		for bz: float in [-0.11, 0.11]:
			_rod(iron, [c + Vector3(sx * 0.66, 0.05, bz), c + Vector3(sx * 0.66, 0.15, bz)], 0.018, IRON, 6)
	# the pulley on the arbor's end, the line shaft's big pulley above it, the belt between
	var pux := bx + 1.0
	var c1 := Vector3(pux, c.y, c.z)
	var c2 := Vector3(pux, 3.22, -0.96)
	_pulley(k, c1, 0.2, 0.16)
	_pulley(k, c2, 0.46, 0.16)
	_belt(k, c1, 0.2, c2, 0.46, 0.12)
	# the line shaft: out of the tower's wall through an iron plate, on two hangers from the lean-to's rafter
	_rod(iron, [Vector3(xw - 0.08, c2.y, c2.z), Vector3(pux + 0.2, c2.y, c2.z)], 0.045, IRON, 8)
	_box(iron, Vector3(xw + 0.035, c2.y, c2.z), Vector3(0.03, 0.26, 0.3), RUST)
	for hx: float in [1.1, 2.2]:
		var top := 5.7 - (hx - xw) * (5.7 - 4.0) / (4.05 - xw) - 0.08
		_beam(k, Vector3(hx, top, c2.z), Vector3(hx, c2.y + 0.06, c2.z), 0.12, 0.12, GREY_WOOD, Vector3.RIGHT)
		_box(iron, Vector3(hx, c2.y, c2.z), Vector3(0.18, 0.16, 0.2), IRON)
	# the log carriage: two iron rails on the table, two head blocks riding them, the log on the blocks, its dogs
	for rx: float in [bx - 0.4, bx + 0.4]:
		_box(iron, Vector3(rx, 0.958, (bz0 + 0.05 - 1.75) * 0.5), Vector3(0.05, 0.035, -1.75 - bz0 - 0.05), IRON)
	var ly := 1.36
	for hz: float in [bz0 + 0.3, -2.0]:
		_beam(k, Vector3(bx - 0.48, 1.04, hz), Vector3(bx + 0.48, 1.04, hz), 0.15, 0.13, OAK_D, UP)
		for sx: float in [-1.0, 1.0]:
			var x0 := bx + sx * 0.42
			var hook := []
			for e: Vector3 in [Vector3(x0, 1.1, hz), Vector3(x0, 1.41, hz), Vector3(bx + sx * 0.255, 1.455, hz), Vector3(bx + sx * 0.2, 1.415, hz)]:
				hook.append(e)
			_rod(iron, hook, 0.016, IRON, 6)
	_log(k, Vector3(bx, ly, bz0 + 0.1), Vector3(bx, ly, -1.6), 0.26)
	# boards under the lean-to
	_timber_stack(k, Vector3(2.95, 0, -2.0), Vector3.BACK, 2.2, 0.75, 0.75, rng, PINE.darkened(0.08))


# A big circular saw in the y-z plane at c: a thin steel plate cut into hooked teeth (a steep face, a round gullet,
# a long back), each tooth's tip a little wider than the plate and set out to one side or the other (left, right,
# straight); collars either side of the plate and a hex nut on the arbor.
static func _saw_blade(k: Dictionary, c: Vector3, r: float, teeth: int) -> void:
	var st := _s(k, "iron")
	var steel := Color(0.62, 0.62, 0.63)
	var step := TAU / teeth
	var ring := []
	for i in teeth:
		var a := step * i
		for e: Vector2 in [Vector2(0.0, r), Vector2(0.07, r - 0.085), Vector2(0.16, r - 0.115), Vector2(0.3, r - 0.1), Vector2(0.55, r - 0.06)]:
			ring.append(c + Vector3(0, sin(a + e.x * step), cos(a + e.x * step)) * e.y)
	var n := ring.size()
	for sx: float in [-1.0, 1.0]:
		var off := Vector3(sx * 0.005, 0, 0)
		P.grp(st)
		for i in n:
			CP._tri(st, c + off, (ring[i] as Vector3) + off, (ring[(i + 1) % n] as Vector3) + off, steel, Vector3(sx, 0, 0))
	for i in n:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % n]
		P.grp(st)
		CP._quad(st, a + Vector3(-0.005, 0, 0), b + Vector3(-0.005, 0, 0), b + Vector3(0.005, 0, 0), a + Vector3(0.005, 0, 0), RUST, (a + b) * 0.5 - c)
	# the set tips: 14 mm wide on a 10 mm plate, 6 mm off to a side (their inner faces 4 mm inside the plate's)
	for i in teeth:
		var a := step * i
		var sd: float = [-1.0, 1.0, 0.0][i % 3]
		var tip: Vector3 = ring[i * 5]
		var dn := Vector3(0, sin(a), cos(a))
		var fw := Vector3(0, cos(a), -sin(a))
		var bas := Basis(Vector3.RIGHT, dn, Vector3.RIGHT.cross(dn))
		_box(st, tip - dn * 0.02 - fw * 0.008 + Vector3(sd * 0.006, 0, 0), Vector3(0.014 if sd != 0.0 else 0.018, 0.04, 0.02), steel.darkened(0.1), bas)
	# collars either side of the plate, a hex nut outside the near one
	_rod(st, [c + Vector3(-0.04, 0, 0), c + Vector3(-0.004, 0, 0)], 0.17, IRON, 12)
	_rod(st, [c + Vector3(0.004, 0, 0), c + Vector3(0.04, 0, 0)], 0.17, IRON, 12)
	_rod(st, [c + Vector3(0.04, 0, 0), c + Vector3(0.085, 0, 0)], 0.085, RUST, 6)
	P.grp0(st)


# A wooden pulley on an axle along x: a rim (crowned a little), flanged at both edges in iron, a hub.
static func _pulley(k: Dictionary, c: Vector3, r: float, w: float) -> void:
	_rod(_s(k, "lumber"), [c - Vector3(w * 0.5, 0, 0), c + Vector3(w * 0.5, 0, 0)], r, OAK_D, 16)
	for sx: float in [-1.0, 1.0]:
		_rod(_s(k, "iron"), [c + Vector3(sx * (w * 0.5 - 0.004), 0, 0), c + Vector3(sx * (w * 0.5 + 0.016), 0, 0)], r + 0.03, IRON, 16)
	_rod(_s(k, "iron"), [c - Vector3(w * 0.5 + 0.05, 0, 0), c + Vector3(w * 0.5 + 0.05, 0, 0)], 0.08, IRON, 8)


# An open leather belt round two pulleys on axles along x (centres c1, c2 in one x plane, radii r1 < r2), w wide.
static func _belt(k: Dictionary, c1: Vector3, r1: float, c2: Vector3, r2: float, w: float) -> void:
	var st := _s(k, "rope")
	var col := Color(0.3, 0.19, 0.12)
	var d := Vector2(c2.z - c1.z, c2.y - c1.y)
	var phi := atan2(d.y, d.x)
	var beta := acos(clampf((r1 - r2) / d.length(), -1.0, 1.0))
	var loop := []   # [point on the inner face, outward normal] (in z, y)
	var arcs := [[c1, r1, phi + beta, phi + TAU - beta], [c2, r2, phi - beta, phi + beta]]
	for e: Array in arcs:
		var cc: Vector3 = e[0]
		var nseg := maxi(4, int((float(e[3]) - float(e[2])) * float(e[1]) / 0.05))
		for i in nseg + 1:
			var a := lerpf(e[2], e[3], float(i) / nseg)
			var nr := Vector2(cos(a), sin(a))
			loop.append([Vector2(cc.z, cc.y) + nr * (float(e[1]) + 0.006), nr])
	var x0 := c1.x - w * 0.5
	var x1 := c1.x + w * 0.5
	var tb := 0.012
	var v := func(p: Vector2, x: float) -> Vector3: return Vector3(x, p.y, p.x)
	P.grp(st)
	for i in loop.size():
		var a: Array = loop[i]
		var b: Array = loop[(i + 1) % loop.size()]
		var pa: Vector2 = a[0]
		var pb: Vector2 = b[0]
		var qa: Vector2 = pa + (a[1] as Vector2) * tb
		var qb: Vector2 = pb + (b[1] as Vector2) * tb
		var nm := ((a[1] as Vector2) + (b[1] as Vector2)).normalized()
		var out := Vector3(0, nm.y, nm.x)
		CP._quad(st, v.call(qa, x0), v.call(qb, x0), v.call(qb, x1), v.call(qa, x1), col, out)
		CP._quad(st, v.call(pa, x0), v.call(pb, x0), v.call(pb, x1), v.call(pa, x1), col, -out)
		CP._quad(st, v.call(pa, x0), v.call(pb, x0), v.call(qb, x0), v.call(qa, x0), col, Vector3.LEFT)
		CP._quad(st, v.call(pa, x1), v.call(pb, x1), v.call(qb, x1), v.call(qa, x1), col, Vector3.RIGHT)
	P.grp0(st)


# A jib crane on the gallery's front edge: a mast, a rising jib out over the yard, a strut, a sheave at its head; the
# rope down to a ring, two chains to the dogs driven into a log it holds.
static func _jib_crane(k: Dictionary, gz1: float, yg: float) -> void:
	var xc := -0.9
	var zm := gz1 + 0.06
	var head := Vector3(xc, 9.98, 3.2)
	_beam(k, Vector3(xc, yg - 0.8, zm), Vector3(xc, 9.55, zm), 0.22, 0.22, OAK_D, Vector3.BACK)
	_beam(k, Vector3(xc, 9.3, zm - 0.1), head, 0.18, 0.22, OAK_D, UP)
	# the strut (note #25: its foot's square end stood out of the mast's face, its head hung under the jib): cut along
	# the mast's face and the jib's underside, let into both
	var jd := Vector2(head.z - (zm - 0.1), head.y - 9.3).normalized()
	var jq := Vector2(1.9, 9.3 + (1.9 - (zm - 0.1)) * jd.y / jd.x - 0.11 / jd.x)
	_brace(k, Vector3(xc, 0, 0), Vector3.BACK, UP, Vector3.RIGHT, Vector2(zm + 0.11, 7.4), jq, Vector2(0, 1), jd, 0.14, 0.14, 0.0, OAK)
	var iron := _s(k, "iron")
	for sx: float in [-1.0, 1.0]:
		_box(iron, head + Vector3(sx * 0.11, -0.05, -0.05), Vector3(0.02, 0.36, 0.3), IRON)
	var sheave := []
	for i in 2:
		sheave.append(head + Vector3(-0.04 + i * 0.08, -0.12, 0.0))
	_rod(iron, sheave, 0.14, IRON.lightened(0.1), 12)
	_box(iron, Vector3(xc, 9.48, zm), Vector3(0.26, 0.06, 0.26), IRON)
	var rope := _s(k, "rope")
	var ring := Vector3(xc, 8.85, head.z + 0.02)
	P.grp(rope)
	P.tube(rope, [head + Vector3(0, -0.12, 0.14), ring + UP * 0.06], 0.022, ROPE, 6)
	P.grp(rope)
	P.tube(rope, [head + Vector3(0, -0.06, -0.12), Vector3(xc, 9.4, 1.0), Vector3(xc + 0.12, 8.2, zm + 0.12)], 0.02, ROPE, 6)
	P.grp0(rope)
	var lc := Vector3(xc, 8.2, head.z - 0.15)
	_log(k, lc + Vector3(-0.95, 0, 0), lc + Vector3(0.95, 0.03, 0), 0.26)
	for sx: float in [-1.0, 1.0]:
		var dog := lc + Vector3(sx * 0.62, 0.22, 0)
		_rod(iron, [ring, dog + UP * 0.06], 0.014, IRON, 4)
		_box(iron, dog, Vector3(0.05, 0.14, 0.05), IRON)
	var tor := []
	for i in 13:
		var a := TAU * i / 12.0
		tor.append(ring + Vector3(cos(a) * 0.07, 0, sin(a) * 0.07))
	P.grp(iron)
	P.tube(iron, tor, 0.015, IRON, 4)
	P.grp0(iron)



# ---------------------------------------------------------------- the mine

static func _mine(root: Node3D, id: String) -> void:
	_make(root, id, _mine_body)


# Rebuilt from scratch (Ted, Dec 13: "does not look even slightly like a mine"). A rocky hill whose front is a cut face
# of bedded rock; driven into its foot, an adit: a heavy timbered portal standing out from the face (squared posts on
# sills, a cap over them on wedges, knee braces, lagging over and beside, broken rock heaped on its roof), a heading
# that runs back into the dark between timber sets until it is black; a plank track with iron-strapped rails out of
# it to a stop block, the hand cart standing two metres in on the rails (inside, in the gloom: part of the heading,
# not a thing to pick up); a spoil heap of broken rock beside the track, scree at the face's foot, ore glinting in the
# face round the portal, and up on the hill a timber collar over a shaft with a windlass. Same box as KayKit's.
const MN_ROCK := Color(0.46, 0.44, 0.41, 0.4)   # (the mine's rock: darker than the village's)
const MN_ZF := 1.0      # the rock face's foot, at x = 0
const MN_XO := 1.15     # the adit's opening in the face: half its width
const MN_YO := 2.6      # ...and its height
const MN_ZE := -3.4     # the heading's end (black)
const MN_HX := 4.75     # the hill's half width
const MN_ZB := -5.66    # its back foot
const MN_NY := 14       # rows up the face
const MN_OY := 5        # (the first five of them are the opening's height)


static func _mine_body(k: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5151
	_bounds(k, Vector3(9.633, 6.82, 11.52))
	var xs := _mn_xs()
	_mn_hill(k, xs)
	_mn_face(k, xs, rng)
	_mn_heading(k, rng)
	_mn_portal(k, rng)
	_mn_track(k, rng)
	_mn_cart(k, Vector3(0, 0.0, -1.15))
	_mn_shaft(k, Vector3(MN_SHAFT.x, 0, MN_SHAFT.z))
	# broken rock: the spoil heap beside the track, scree under the face either side, rock on the portal's roof
	_rubble(k, "spoil", Vector3(3.3, 1.3, 2.6), [[-1.65, 0.3], [-0.7, 1.25], [0.5, 1.3], [1.65, 0.35]], 6060, Transform3D(Basis(UP, PI * 0.5), Vector3(2.95, 0, 3.65)))
	_rubble(k, "spoil", Vector3(2.6, 0.9, 1.5), [[-1.3, 0.2], [-0.4, 0.8], [0.6, 0.7], [1.3, 0.2]], 6161, Transform3D(Basis(UP, 0.12), Vector3(-2.75, 0, MN_ZF + 0.55)))
	_rubble(k, "spoil", Vector3(1.8, 0.7, 1.2), [[-0.9, 0.2], [0.0, 0.6], [0.9, 0.2]], 6262, Transform3D(Basis(UP, -0.2), Vector3(2.2, 0, MN_ZF + 0.35)))
	_rubble(k, "spoil", Vector3(2.7, 0.45, 1.05), [[-1.35, 0.1], [-0.3, 0.4], [0.5, 0.42], [1.35, 0.1]], 6363, Transform3D(Basis(), Vector3(0, 2.885, MN_ZF + 0.62)))
	# ore in the face round the portal: copper-green and brassy glints bedded in the rock
	var ore := _s(k, "iron")
	var orng := RandomNumberGenerator.new()
	orng.seed = 909
	for i in 18:
		var x := orng.randf_range(-3.2, 3.2)
		var y := orng.randf_range(0.4, 3.9)
		if absf(x) < MN_XO + 0.5 and y < MN_YO + 0.5:
			x = (MN_XO + 0.5 + orng.randf() * 1.2) * signf(x + 0.001)
		if y > _mn_top(x) - 0.4:
			continue
		var p := Vector3(x, y, _mn_fz(x, y))
		var n := Vector3(0, 0.12, 1).normalized()
		var r := orng.randf_range(0.03, 0.065)
		var col := Color(0.6, 0.47, 0.25) if orng.randf() < 0.6 else Color(0.27, 0.44, 0.35)
		var bas := Basis(n.cross(Vector3.UP).normalized(), Vector3.UP, n).orthonormalized() * Basis(n, orng.randf() * TAU)
		Rubble._chip(ore, Transform3D(bas, p), Vector3(r * 1.6, r, r * 1.2), col, orng, r * 0.4)
	# tufts on the hill and at the yard's edges
	for e: Array in [[-3.6, 2.6, 0.2], [3.9, 2.0, 0.22], [-1.6, 4.6, 0.18], [4.3, 5.2, 0.2], [-4.2, 4.9, 0.18]]:
		S._weed(k, Vector3(e[0], 0.0, e[1]), e[2], 900 + int(e[1] * 10.0))
	for e: Array in [[1.2, -1.5], [-3.0, -3.5], [2.6, -3.9], [0.4, -4.4], [-1.0, -0.6], [3.2, -1.2]]:
		S._weed(k, Vector3(e[0], _mn_hill_y(e[0], e[1]) - 0.03, e[1]), 0.22, 950 + int(e[0] * 10.0))


# The columns of the face and the hill (both share them, and two fall on the opening's sides).
static func _mn_xs() -> PackedFloat32Array:
	var xs := PackedFloat32Array()
	for i in 10:
		xs.append(lerpf(-MN_HX, -MN_XO, i / 10.0))
	for i in 6:
		xs.append(lerpf(-MN_XO, MN_XO, i / 6.0))
	for i in 11:
		xs.append(lerpf(MN_XO, MN_HX, i / 10.0))
	return xs


static func _mn_vn(x: float, z: float, s: float) -> float:
	var i := floorf(x)
	var j := floorf(z)
	var fx := x - i
	var fz := z - j
	fx = fx * fx * (3.0 - 2.0 * fx)
	fz = fz * fz * (3.0 - 2.0 * fz)
	return lerpf(lerpf(_h(i + s, j), _h(i + 1.0 + s, j), fx), lerpf(_h(i + s, j + 1.0), _h(i + 1.0 + s, j + 1.0), fx), fz)


static func _mn_side(x: float) -> float:
	return pow(clampf(1.0 - pow(absf(x) / MN_HX, 2.2), 0.0, 1.0), 0.8)


# The hill's height along its depth: t 0 at the back foot, 1 at the top of the face.
static func _mn_rise(t: float) -> float:
	if t < 0.55:
		return 6.15 * pow(sin(PI * 0.5 * t / 0.55), 0.75)
	return lerpf(6.15, 4.25, smoothstep(0.55, 1.0, t))


static func _mn_top(x: float) -> float:
	return _mn_ht(x, 1.0)


static func _mn_ht(x: float, t: float) -> float:
	var s := _mn_side(x)
	var n := (_mn_vn(x * 0.9, t * 6.0, 3.0) - 0.5) * 0.5 + (_mn_vn(x * 2.3, t * 14.0, 11.0) - 0.5) * 0.2
	return maxf(_mn_rise(t) * s + n * s * smoothstep(0.0, 0.15, t), 0.0)


# Where the face is (its z) at (x, y): bowed back at its wings, leaning back as it rises, uneven.
static func _mn_fz(x: float, y: float) -> float:
	var n := (_mn_vn(x * 1.4, y * 1.4, 21.0) - 0.5) * 0.3 + (_mn_vn(x * 3.7, y * 3.7, 33.0) - 0.5) * 0.12
	return MN_ZF - 0.55 * pow(absf(x) / MN_HX, 2.0) - 0.13 * y + n


static func _mn_crest_z(x: float) -> float:
	return _mn_fz(x, _mn_top(x))


static func _mn_hill_y(x: float, z: float) -> float:
	var zc := _mn_crest_z(x)
	return _mn_terrace(x, z, _mn_ht(x, clampf((z - MN_ZB) / (zc - MN_ZB), 0.0, 1.0)))


# The shaft's level: dug out of the slope and made up round it, easing back into the hill.
const MN_SHAFT := Vector3(-1.8, 5.3, -2.3)

static func _mn_terrace(x: float, z: float, y: float) -> float:
	var d := Vector2(x - MN_SHAFT.x, z - MN_SHAFT.z).length()
	return lerpf(MN_SHAFT.y, y, smoothstep(1.0, 1.9, d))


# The hill: grass where it is gentle, soil between, bare rock where it is steep; smooth, one piece.
static func _mn_hill(k: Dictionary, xs: PackedFloat32Array) -> void:
	var st := _s(k, "land")
	var nt := 18
	var pts := []
	for i in xs.size():
		var col := []
		var zc := _mn_crest_z(xs[i])
		for j in nt + 1:
			var t := float(j) / nt
			var zz := lerpf(MN_ZB, zc, t)
			col.append(Vector3(xs[i], _mn_terrace(xs[i], zz, _mn_ht(xs[i], t)), zz))
		pts.append(col)
	# each corner's ground from its own slope (the land shader picks grass, soil or rock per pixel from the blend, so
	# the edges between them wander across the faces instead of following them)
	var tones := []
	for i in xs.size():
		var row := []
		for j in nt + 1:
			var px: Vector3 = pts[mini(i + 1, xs.size() - 1)][j] - pts[maxi(i - 1, 0)][j]
			var pz: Vector3 = pts[i][mini(j + 1, nt)] - pts[i][maxi(j - 1, 0)]
			var nrm := pz.cross(px).normalized()
			if nrm.y < 0.0:
				nrm = -nrm
			row.append(_mn_ground(nrm.y, pts[i][j]))
		tones.append(row)
	P.grp0(st)
	for i in xs.size() - 1:
		for j in nt:
			var q := [pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1]]
			var c := [tones[i][j], tones[i + 1][j], tones[i + 1][j + 1], tones[i][j + 1]]
			if q[0].y + q[1].y + q[2].y + q[3].y < 0.01:
				continue
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var a: int = tri[0]
				var b: int = tri[1]
				var e: int = tri[2]
				if (q[b] - q[a]).cross(q[e] - q[a]).y > 0.0:   # (clockwise seen from above is Godot's front)
					var t := b
					b = e
					e = t
				for n: int in [a, b, e]:
					st.set_color(c[n])
					st.add_vertex(q[n])
	P.grp0(st)


# What the ground is at a slope (normal's y): turf on the crown and back, soil where it steepens, rock only on the
# steepest, a little mottled.
static func _mn_ground(ny: float, at: Vector3) -> Color:
	var m := _mn_vn(at.x * 0.7, at.z * 0.7, 51.0)
	if ny > 0.6 - 0.14 * m:
		return GRASS.darkened(m * 0.15 + (0.08 if ny < 0.7 else 0.0))
	if ny > 0.42:
		return SOIL.darkened(m * 0.1)
	return MN_ROCK.darkened(m * 0.12)


# The face: a sheet of bedded rock from the ground to the hill's crest, its top row the hill's front row; the
# opening left out of its middle. Faceted (each cell its own plane), so it reads as broken rock, not a blanket.
static func _mn_face(k: Dictionary, xs: PackedFloat32Array, rng: RandomNumberGenerator) -> void:
	var st := _s(k, "land")
	var pts := []
	for i in xs.size():
		var col := []
		var top := _mn_top(xs[i])
		for j in MN_NY + 1:
			var y := float(j) / MN_NY * top
			if top > MN_YO + 0.6:
				y = MN_YO * j / MN_OY if j <= MN_OY else lerpf(MN_YO, top, float(j - MN_OY) / (MN_NY - MN_OY))
			col.append(Vector3(xs[i], y, _mn_fz(xs[i], y)))
		pts.append(col)
	for i in xs.size() - 1:
		var hole := xs[i] >= -MN_XO - 0.001 and xs[i + 1] <= MN_XO + 0.001
		for j in MN_NY:
			if hole and j < MN_OY:
				continue
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i + 1][j]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i][j + 1]
			if (a - b).length() + (c - d).length() < 0.01 or absf(c.y - b.y) + absf(d.y - a.y) < 0.005:
				continue
			var tone := MN_ROCK.darkened(rng.randf() * 0.14 + 0.1 * (1.0 - smoothstep(0.0, 0.8, a.y)))
			if absf(a.x) < 2.6 and rng.randf() < 0.18:
				tone = Color(0.5, 0.4, 0.31, MN_ROCK.a)   # (iron-stained, round the lode)
			P.grp(st)
			CP._quad(st, a, b, c, d, tone, Vector3.BACK)
	P.grp0(st)


# How dark it is this far into the heading (1 at the mouth, nearly black at the end).
static func _mn_dark(z: float) -> float:
	var f := clampf((z - MN_ZE) / (MN_ZF - MN_ZE), 0.0, 1.0)
	return lerpf(0.03, 1.0, pow(f, 1.8))


static func _mn_dim(c: Color, z: float) -> Color:
	var f := _mn_dark(z)
	return Color(c.r * f, c.g * f, c.b * f, c.a)


# The heading: rock walls and roof from the opening's edges back to the end, darkening as they go; a trodden floor;
# timber sets every 0.9 m (posts, a cap, lagging boards over the caps); black at the end.
static func _mn_heading(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := _s(k, "land")
	var nd := 7
	var ys := []
	for j in MN_OY + 1:
		ys.append(MN_YO * j / MN_OY)
	var rock := MN_ROCK
	for sx: float in [-1.0, 1.0]:
		var x0 := sx * MN_XO
		for d in nd:
			for j in MN_OY:
				var q := []
				for e: Vector2i in [Vector2i(d, j), Vector2i(d + 1, j), Vector2i(d + 1, j + 1), Vector2i(d, j + 1)]:
					var y: float = ys[e.y]
					var zf := _mn_fz(x0, y)
					var z := lerpf(zf, MN_ZE, float(e.x) / nd)
					var bulge := 0.0 if e.x == 0 else (_mn_vn(z * 2.0, y * 2.0, 70.0 + sx) - 0.3) * 0.16
					q.append(Vector3(x0 + sx * maxf(bulge, 0.0), y, z))
				P.grp(st)
				CP._quad(st, q[0], q[1], q[2], q[3], _mn_dim(rock.darkened(rng.randf() * 0.15), (q[0].z + q[1].z) * 0.5), Vector3(-sx, 0, 0))
	# the roof: the opening's columns back to the end
	var rx := []
	for i in 7:
		rx.append(lerpf(-MN_XO, MN_XO, i / 6.0))
	for d in nd:
		for i in 6:
			var q := []
			for e: Vector2i in [Vector2i(i, d), Vector2i(i + 1, d), Vector2i(i + 1, d + 1), Vector2i(i, d + 1)]:
				var x: float = rx[e.x]
				var z := lerpf(_mn_fz(x, MN_YO), MN_ZE, float(e.y) / nd)
				var lift := 0.0 if e.y == 0 or e.x == 0 or e.x == 6 else maxf(_mn_vn(x * 2.0, z * 2.0, 90.0) - 0.3, 0.0) * 0.2
				if (e.x == 0 or e.x == 6) and e.y > 0:
					# (Dec 14: out to the walls' bulge at their top, as they are: a slit along each side showed the hill's
					# underside)
					var sx := signf(x)
					x += sx * maxf((_mn_vn(z * 2.0, MN_YO * 2.0, 70.0 + sx) - 0.3) * 0.16, 0.0)
				q.append(Vector3(x, MN_YO + lift, z))
			P.grp(st)
			CP._quad(st, q[0], q[1], q[2], q[3], _mn_dim(rock.darkened(0.1 + rng.randf() * 0.15), (q[0].z + q[2].z) * 0.5), Vector3.DOWN)
	# the floor: trodden, wet, dark (3 cm up: the map's own ground is under it)
	for d in nd:
		var za := lerpf(MN_ZF + 0.25, MN_ZE, float(d) / nd)
		var zb := lerpf(MN_ZF + 0.25, MN_ZE, float(d + 1) / nd)
		P.grp(st)
		CP._quad(st, Vector3(-MN_XO - 0.1, 0.03, za), Vector3(MN_XO + 0.1, 0.03, za), Vector3(MN_XO + 0.1, 0.03, zb), Vector3(-MN_XO - 0.1, 0.03, zb), _mn_dim(Color(0.24, 0.2, 0.17, 0.7), (za + zb) * 0.5), Vector3.UP)
	# the end: black
	P.grp(st)
	CP._quad(st, Vector3(-MN_XO - 0.3, 0.0, MN_ZE), Vector3(MN_XO + 0.3, 0.0, MN_ZE), Vector3(MN_XO + 0.3, MN_YO + 0.3, MN_ZE), Vector3(-MN_XO - 0.3, MN_YO + 0.3, MN_ZE), Color(0.01, 0.01, 0.01, ROCK.a), Vector3.BACK)
	P.grp0(st)
	# the sets: posts on the floor, a cap across bearing into the rock, boards laid over the caps from set to set
	var sets := [0.15, -0.75, -1.65, -2.55]
	for z: float in sets:
		var wood := _mn_dim(GREY_WOOD.darkened(0.15 + rng.randf() * 0.1), z)
		for sx: float in [-1.0, 1.0]:
			_beam(k, Vector3(sx * 0.93, 0.0, z), Vector3(sx * 0.88, 2.3, z), 0.2, 0.2, wood, Vector3.BACK)
		_beam(k, Vector3(-1.2, 2.4, z), Vector3(1.2, 2.4, z + rng.randf_range(-0.02, 0.02)), 0.22, 0.2, wood, Vector3.UP)
	for i in 9:
		var x := lerpf(-0.95, 0.95, i / 8.0)
		var za: float = sets[0] + 0.12
		var zb: float = sets[sets.size() - 1] - 0.2
		_beam(k, Vector3(x, 2.53 + (i % 2) * 0.008, za), Vector3(x, 2.53 + (i % 2) * 0.008, zb), 0.2, 0.05, _mn_dim(GREY_WOOD.darkened(0.3), -1.2), Vector3.UP)


# The portal: two heavy sets of squared oak standing out from the face (posts on sills, splayed a little; caps over
# them on driven wedges; knee braces), tied front to back by collars and sills, lagged over and along both sides back
# into the rock. Broken rock lies on its roof (the spoil heap called from _mine_body). An iron lantern hook on the
# right-hand front post (the lantern itself is for a map to hang there).
static func _mn_portal(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var zs := [MN_ZF + 0.32, MN_ZF + 1.02]
	var post := 0.3
	var hy := 2.42
	var oak := OAK_D
	for z: float in zs:
		var front: bool = z == zs[1]
		for sx: float in [-1.0, 1.0]:
			# the post, splayed: 8 cm further out at its foot
			_beam(k, Vector3(sx * 1.04, 0.0, z), Vector3(sx * 0.96, hy, z), post, post, oak.darkened(rng.randf() * 0.1), Vector3.BACK)
			# the wedges driven between post and cap (two, opposed)
			for e: float in [-1.0, 1.0]:
				var w := Vector3(sx * 0.96 + e * 0.07, hy + 0.035, z)
				_beam(k, w + Vector3(0, 0, -0.16), w + Vector3(0, 0.0, 0.16), 0.11, 0.05, NEW_OAK.darkened(0.1), Vector3(e * 0.18, 1, 0).normalized())
			# the knee brace from the post to the cap
			# (note #25: its head's square end hung under the cap; now cut along the splayed post's face and the cap's
			# underside, let into both)
			var kp := Vector2(sx * (1.04 - 0.08 * (hy - 0.4) / hy - 0.15), hy - 0.4)
			_brace(k, Vector3(0, 0, z), Vector3.RIGHT, UP, Vector3.BACK, kp, Vector2(sx * 0.5, hy + 0.06), Vector2(-sx * 0.08, hy), Vector2(1, 0), 0.14, 0.14, 0.0, oak.lightened(0.04))
		# the cap, bearing past both posts
		_beam(k, Vector3(-1.5, hy + 0.06 + 0.17, z), Vector3(1.5, hy + 0.06 + 0.17, z + rng.randf_range(-0.02, 0.02)), 0.36 if front else 0.32, 0.34, oak, Vector3.UP)
		# the sill under each post
		for sx: float in [-1.0, 1.0]:
			_beam(k, Vector3(sx * 1.04, 0.05, z - 0.3), Vector3(sx * 1.04, 0.05, z + 0.3), 0.36, 0.1, GREY_WOOD.darkened(0.2), Vector3.UP)
	# collars along the top and the sides, front to back, and on into the rock
	for sx: float in [-1.0, 1.0]:
		_beam(k, Vector3(sx * 0.97, hy - 0.2, zs[0] - 0.55), Vector3(sx * 0.97, hy - 0.2, zs[1] + 0.12), 0.16, 0.16, oak.lightened(0.06), Vector3.UP)
	# lagging: boards over the caps, and down both sides outside the posts
	for i in 14:
		var x := lerpf(-1.36, 1.36, i / 13.0)
		var y := hy + 0.06 + 0.34 + 0.03 + (i % 2) * 0.006
		_beam(k, Vector3(x, y, MN_ZF - 0.55), Vector3(x, y, zs[1] + 0.3 + rng.randf_range(-0.06, 0.06)), 0.2, 0.05, GREY_WOOD.darkened(0.1 + rng.randf() * 0.15), Vector3.UP)
	for sx: float in [-1.0, 1.0]:
		for i in 8:
			var y := lerpf(0.12, hy + 0.1, i / 7.0)
			var x := sx * (1.04 + post * 0.5 + 0.03 + (i % 2) * 0.006)
			_beam(k, Vector3(x, y, MN_ZF - 0.45), Vector3(x, y, zs[1] - 0.16 - rng.randf_range(0.0, 0.1)), 0.05, 0.27, GREY_WOOD.darkened(0.12 + rng.randf() * 0.15), Vector3.UP)
	# the lantern hook: a forged bracket out from the right front post, a hook on its end
	var iron := _s(k, "iron")
	var at := Vector3(1.0 + post * 0.5, 1.95, zs[1])
	_box(iron, at + Vector3(0.012, 0, 0), Vector3(0.024, 0.16, 0.06), IRON)
	_rod(iron, [at + Vector3(0.02, 0.0, 0.0), at + Vector3(0.3, 0.0, 0.0), at + Vector3(0.36, -0.02, 0.0)], 0.014, IRON, 6)
	_rod(iron, [at + Vector3(0.02, -0.12, 0.0), at + Vector3(0.24, -0.01, 0.0)], 0.01, IRON, 6)
	_rod(iron, [at + Vector3(0.355, -0.02, 0), at + Vector3(0.355, -0.1, 0), at + Vector3(0.33, -0.13, 0), at + Vector3(0.31, -0.1, 0)], 0.008, IRON, 6)


# The track: sleepers every 55 cm, two timber rails capped with iron strap, from the heading's end out to a stop block.
static func _mn_track(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var z0 := MN_ZE + 0.3
	var z1 := 5.05
	var n := int((z1 - z0) / 0.55)
	for i in n + 1:
		var z := lerpf(z0, z1, float(i) / n) + rng.randf_range(-0.04, 0.04)
		_beam(k, Vector3(-0.58, 0.06, z), Vector3(0.58, 0.06, z + rng.randf_range(-0.04, 0.04)), 0.15, 0.1, _mn_dim(GREY_WOOD.darkened(0.1 + rng.randf() * 0.15), z), Vector3.UP)
	var iron := _s(k, "iron")
	for sx: float in [-1.0, 1.0]:
		var segs := 4
		for s in segs:
			var za := lerpf(z0 - 0.1, z1 + 0.1, float(s) / segs)
			var zb := lerpf(z0 - 0.1, z1 + 0.1, float(s + 1) / segs) - 0.01
			_beam(k, Vector3(sx * 0.36, 0.16, za), Vector3(sx * 0.36, 0.16, zb), 0.1, 0.1, _mn_dim(OAK_D, (za + zb) * 0.5), Vector3.UP)
			_box(iron, Vector3(sx * 0.36, 0.216, (za + zb) * 0.5), Vector3(0.06, 0.012, zb - za - 0.02), _mn_dim(Color(0.3, 0.25, 0.22), (za + zb) * 0.5))
	# the stop block at the end: two short posts and a baulk across them
	for sx: float in [-1.0, 1.0]:
		_beam(k, Vector3(sx * 0.42, 0.0, z1 + 0.22), Vector3(sx * 0.42, 0.4, z1 + 0.22), 0.15, 0.15, OAK_D, Vector3.BACK)
	_beam(k, Vector3(-0.56, 0.3, z1 + 0.12), Vector3(0.56, 0.3, z1 + 0.12), 0.17, 0.16, OAK, Vector3.UP)


# The hand cart on the track: a boarded box on a frame, four small iron-shod wheels on the rails, broken ore heaped in
# it. Inside the heading (z < 0), darkened with it.
static func _mn_cart(k: Dictionary, c: Vector3) -> void:
	var iron := _s(k, "iron")
	var dim := func(col: Color) -> Color: return _mn_dim(col, c.z)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var w := c + Vector3(sx * 0.36, 0.36, sz * 0.36)
			_rod(iron, [w - Vector3(0.03, 0, 0), w + Vector3(0.03, 0, 0)], 0.14, dim.call(IRON), 12)
		_beam(k, c + Vector3(sx * 0.29, 0.46, -0.55), c + Vector3(sx * 0.29, 0.46, 0.55), 0.09, 0.1, dim.call(OAK_D), UP)
	var y0 := 0.51
	var y1 := 1.02
	var hx := 0.44
	var hz := 0.58
	var sides := [[Vector3(-hx, 0, hz), Vector3.RIGHT, 2.0 * hx], [Vector3(hx, 0, -hz), Vector3.LEFT, 2.0 * hx], [Vector3(hx, 0, hz), Vector3.FORWARD, 2.0 * hz], [Vector3(-hx, 0, -hz), Vector3.BACK, 2.0 * hz]]
	for sd: Array in sides:
		var o: Vector3 = c + (sd[0] as Vector3)
		var u: Vector3 = sd[1]
		var w: float = sd[2]
		var out := u.cross(UP)
		for j in 3:
			var y := y0 + (y1 - y0) * (j + 0.5) / 3.0
			_beam(k, o + UP * y - out * 0.025, o + u * w + UP * y - out * 0.025, 0.05, (y1 - y0) / 3.0 - 0.008, dim.call(GREY_WOOD.darkened(0.05 + 0.08 * float(j % 2))), UP)
		for f: float in [0.08, 0.92]:
			_box(iron, o + u * w * f + UP * (y0 + y1) * 0.5 + out * 0.004, Vector3(0.05, y1 - y0 + 0.02, 0.012), dim.call(IRON), Basis(u, UP, out))
	_beam(k, c + Vector3(-hx, y0 + 0.03, 0), c + Vector3(hx, y0 + 0.03, 0), 2.0 * hz, 0.05, dim.call(GREY_WOOD.darkened(0.3)), UP)
	var st := _s(k, "stone")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 10:
		var r := rng.randf_range(0.08, 0.15)
		var p := c + Vector3(rng.randf_range(-0.26, 0.26), y1 - 0.1 + rng.randf() * 0.07, rng.randf_range(-0.36, 0.36))
		Rubble._stone(st, Transform3D(Basis(UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), p), Vector3(r * 1.4, r, r * 1.2), _c(dim.call(LIME_D.darkened(rng.randf() * 0.3)), SLAB), rng, r * 0.35)
	for i in 4:
		var p := c + Vector3(rng.randf_range(-0.22, 0.22), y1 + 0.02, rng.randf_range(-0.3, 0.3))
		Rubble._chip(iron, Transform3D(Basis(UP, rng.randf() * TAU), p), Vector3(0.08, 0.05, 0.06), dim.call(Color(0.78, 0.62, 0.3)), rng, 0.02)


# A shaft on the hill: a square timber collar on the slope (cribbing down into the ground on its low side), black
# inside, a windlass over it on two forked posts: a drum with a crank at one end, rope wound on it and down the shaft.
static func _mn_shaft(k: Dictionary, c: Vector3) -> void:
	var hs := 0.62
	var corners := []
	var y := -INF
	var low := INF
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var g := _mn_hill_y(c.x + sx * (hs + 0.2), c.z + sz * (hs + 0.2))
			y = maxf(y, g)
			low = minf(low, g)
	y = maxf(y, _mn_hill_y(c.x, c.z)) + 0.06
	var cy := y
	var courses := maxi(2, int(ceil((cy - low) / 0.18)) + 1)   # (down to the ground on the low side)
	var wood := GREY_WOOD.darkened(0.12)
	# the collar: two courses of squared logs, notched over each other at the corners, cribbing under
	for course in courses:
		var yy := cy - 0.18 * (courses - 1 - course)
		for e: float in [-1.0, 1.0]:
			if course % 2 == 0:
				_beam(k, c + Vector3(-hs - 0.16, yy, e * hs), c + Vector3(hs + 0.16, yy, e * hs), 0.18, 0.18, wood.darkened(0.04 * (course % 4)), UP)
			else:
				_beam(k, c + Vector3(e * hs, yy, -hs - 0.16), c + Vector3(e * hs, yy, hs + 0.16), 0.18, 0.18, wood.darkened(0.04 * (course % 4)), UP)
	var st := _s(k, "land")
	P.grp(st)
	var b := cy - 0.01
	CP._quad(st, c + Vector3(-hs + 0.09, b, -hs + 0.09), c + Vector3(hs - 0.09, b, -hs + 0.09), c + Vector3(hs - 0.09, b, hs - 0.09), c + Vector3(-hs + 0.09, b, hs - 0.09), Color(0.01, 0.01, 0.01, ROCK.a), Vector3.UP)
	P.grp0(st)
	# the windlass: posts either side (on x), forked at the top, the drum between them
	var top := cy + 1.0
	for sx: float in [-1.0, 1.0]:
		var foot := c + Vector3(sx * (hs + 0.08), cy + 0.09, 0)
		_beam(k, foot, foot + Vector3(0, top - cy - 0.09 + 0.05, 0), 0.14, 0.14, OAK_D, Vector3.BACK)
		for e: float in [-1.0, 1.0]:
			_beam(k, foot + Vector3(0, top - cy - 0.04, e * 0.06), foot + Vector3(0, top - cy + 0.1, e * 0.075), 0.12, 0.04, OAK_D, Vector3.RIGHT)
		_beam(k, foot + Vector3(0, -0.02, -0.4), foot + Vector3(0, -0.02, 0.4), 0.18, 0.1, wood, UP)
		_beam(k, foot + Vector3(0, 0.0, 0.32), foot + Vector3(0, 0.55, 0.02), 0.08, 0.08, OAK, Vector3.RIGHT)
	_log(k, c + Vector3(-hs - 0.18, top, 0), c + Vector3(hs + 0.18, top, 0), 0.1)
	var iron := _s(k, "iron")
	var e0 := c + Vector3(hs + 0.18, top, 0)
	_rod(iron, [e0, e0 + Vector3(0.12, 0, 0), e0 + Vector3(0.12, -0.32, 0), e0 + Vector3(0.28, -0.32, 0)], 0.018, IRON, 6)
	var rope := _s(k, "rope")
	_rod(rope, [c + Vector3(-0.3, top, 0), c + Vector3(0.3, top, 0)], 0.122, ROPE, 12)
	_rod(rope, [c + Vector3(0.05, top, 0.12), c + Vector3(0.05, cy - 0.3, 0.12)], 0.014, ROPE, 6)
