# The Master Crafter's blessing (Dec 23): "circuit_block", open to every angel like the others; his matching set brings it
# (Characters.OWN_TRAILS). Looks only: projectile.gd flies it, hits with it and hurts with it exactly as it does every other
# blessing; this file only draws it.
#  - in flight: a small block of dark hewn stone (~0.16 m), its edges beveled, worn pale and chipped, four of its corners shod in his
#    engraved green metal with a steel rivet on each plate, one corner broken off with raw red crystals growing out of the break.
#    A cut red crystal sits in an iron collar in the middle of every face, and lines of the same crystal run out from it along
#    grooves in the stone, jog at 45 degrees as the lines on his coat do, end in round studs or fold over the edge into the next
#    face. Their light runs outward as his does (theo_angel_mat.gd). A few loose grains float round it, as round his Circuit halo;
#  - behind it (projectile.gd RIBBON_SHADER style 25): the lines it lays in the air, jogs and studs and all, going out one by one;
#    motes: short bits of lit line, slow sparks;
#  - where it lands: it breaks into chips of stone and shards of crystal, and a circuit runs out over the surface from the spot,
#    line by line, and goes dark.
# Nothing flashes: every light swells and fades over a third of a second or more. No per-instance uniforms (projectile.gd
# _plain_mat). Visual randomness: each throw's own generator. Sounds: blessing_sounds.gd _circuit_throw / _circuit_impact.
extends RefCounted

const RollingPin = preload("res://scripts/rolling_pin.gd")   # (its flight frame)
const HALF := 0.078                        # half the block's edge (m). Everything below is in half-edges: a face lies at 1
const BEVEL := 0.1
const LINE := 0.043                        # half the width of a line of crystal...
const LINE_UP := 0.024                     # ...and how far it stands off the stone
const RED := Color("#ff2a1c")              # the lit wire's red, as seen
const EMBER := Color("#ff6a4a")            # ...where it is hottest
const STONE := Color("#57545c")            # stone dust

const FACES := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
# What crosses the edge between two faces: 1 a line down the middle with a branch, 2 a pair of lines, 0 nothing (the lines there end in
# studs before it).
const EDGES := {"0_2": 2, "0_3": 1, "0_4": 2, "0_5": 0, "1_2": 1, "1_3": 2, "1_4": 0, "1_5": 2, "2_4": 1, "2_5": 2, "3_4": 2, "3_5": 1}
const SHOD := [Vector3(-1, -1, -1), Vector3(-1, 1, 1), Vector3(1, -1, 1), Vector3(1, 1, -1)]   # (the corners in metal)
const LIGHT_LINES := 160                   # room in the shader for the pieces of line whose light lies on the stone
const PAIR := 0.25                         # how far each of a pair of lines runs from the middle of the edge

# parts (UV2.x): what the shader paints
const P_STONE := 0
const P_GREEN := 1
const P_IRON := 2
const P_STEEL := 3
const P_LINE := 4
const P_GEM := 5
const P_CHIP := 6      # (a loose chip of the stone: no lines on it)

static var _cache := {}


static func _P():
	return load("res://scripts/projectile.gd")


static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func sprite_mat(shape: int, c: Color, boost := 1.0, face_cam := true) -> ShaderMaterial:
	return _P()._plain_mat("circuit", SHAPES, shape, c, boost, face_cam)


# ---------------------------------- in flight ----------------------------------

static func make(p: Node3D) -> void:
	p.call("_mesh_child", p.get("_body"), mesh(), material())
	var grains: MeshInstance3D = p.call("_mesh_child", p, _cached("grains", _grains_mesh), material())
	(p.get("_extras") as Array).append(grains)
	# (its glow stands behind the block, whichever way you look: in the block's middle it lay as a red film over the far corners)
	var glow: MeshInstance3D = p.call("_mesh_child", p, _cached("behind", func():
		var q := QuadMesh.new()
		q.center_offset = Vector3(0, 0, -0.28)
		return q), sprite_mat(0, Color(RED.r, RED.g, RED.b, 0.34), 1.0))
	glow.scale = Vector3.ONE * 0.6


# Each frame: tumbling end over end and turning a little as it goes, its grains drifting round it.
static func spin(p: Node3D, dir: Vector3) -> void:
	var t: float = p.get("_t")
	var fr: Basis = RollingPin.frame(dir)
	(p.get("_body") as Node3D).basis = fr * Basis(Vector3.BACK, -t * 6.5) * Basis(Vector3(0.36, 0.86, 0.36).normalized(), t * 2.1)
	((p.get("_extras") as Array)[0] as Node3D).basis = fr * Basis(Vector3(0.3, 1.0, 0.0).normalized(), t * 2.6)


# A mote shed behind it: a bit of lit line that runs along its own length and goes out, or a slow spark.
static func mote(p: Node3D, parent: Node, at: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var jit: Vector3 = p.call("_rand_dir") * 0.09
	if rng.randf() < 0.42:
		P._fly(parent, P._quad(), sprite_mat(2, Color(RED.r, RED.g, RED.b, 0.95), 1.35), at + jit * 1.2, {"plain": true,
			"vel": p.call("_rand_dir") * 0.12, "drag": 1.5, "life": rng.randf_range(0.7, 1.0),
			"s0": rng.randf_range(0.13, 0.2), "s1": 0.17, "par": [0.05, 1.0], "spin0": PI * 0.25 * rng.randi_range(0, 7)})
	else:
		P._fly(parent, P._quad(), sprite_mat(1, Color(EMBER.r, EMBER.g, EMBER.b, 1.0), 1.4), at + jit, {"plain": true,
			"vel": p.call("_rand_dir") * 0.3, "grav": 0.7, "drag": 1.6, "life": rng.randf_range(0.6, 0.95),
			"s0": rng.randf_range(0.045, 0.07), "s1": 0.012, "spin": rng.randf_range(-2.0, 2.0), "spin0": rng.randf() * TAU})


# ---------------------------------- where it lands ----------------------------------

static func impact(p: Node3D, parent: Node, pos: Vector3, n: Vector3, on_demon: bool, count: float) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var q: Mesh = P._quad()
	var flat: Basis = P._flat_basis(n)
	var at := pos + n * 0.07
	P._fly(parent, q, sprite_mat(0, Color(RED.r, RED.g, RED.b, 0.42), 1.2), pos + n * 0.14, {"plain": true, "life": 0.6, "s0": 0.45, "s1": 1.0})
	for i in int(4 * count) + 2:   # stone dust, low over the surface
		var a := rng.randf() * TAU
		P._fly(parent, q, sprite_mat(3, Color(STONE.r, STONE.g, STONE.b, 0.5)), at, {"plain": true,
			"vel": (flat.x * cos(a) + flat.y * sin(a)) * rng.randf_range(0.5, 1.0) + n * rng.randf_range(0.2, 0.5), "drag": 2.4, "grav": 0.3,
			"life": rng.randf_range(0.6, 0.85), "s0": 0.14, "s1": rng.randf_range(0.34, 0.5), "spin": rng.randf_range(-0.5, 0.5), "spin0": rng.randf() * TAU})
	for i in int(9 * count) + 3:   # what it was made of: chips of stone and shards of crystal by turns, bouncing off
		var shard := i % 2 == 1
		P._fly(parent, piece(i % 3 + (3 if shard else 0)), material(), at + _rdir(rng) * 0.05, {"solid": true,
			"vel": (_rdir(rng) + n * 1.3).normalized() * rng.randf_range(1.3, 2.7), "grav": 9.0, "life": rng.randf_range(0.5, 0.75),
			"s0": rng.randf_range(0.7, 1.1), "rot": _rdir(rng) * 8.0, "basis": Basis.from_euler(_rdir(rng) * 3.0)})
	for i in int(6 * count) + 2:
		P._fly(parent, q, sprite_mat(1, Color(EMBER.r, EMBER.g, EMBER.b, 1.0), 1.4), at + _rdir(rng) * 0.08, {"plain": true,
			"vel": (_rdir(rng) + n) * rng.randf_range(0.5, 1.2), "grav": 0.5, "drag": 1.8, "life": rng.randf_range(0.8, 1.25),
			"s0": rng.randf_range(0.05, 0.075), "s1": 0.012, "sway": 0.03, "spin": rng.randf_range(-2.0, 2.0), "spin0": rng.randf() * TAU})
	if not on_demon:
		P._fly(parent, q, sprite_mat(4, Color(RED.r, RED.g, RED.b, 1.0), 1.3, false), pos + n * 0.012, {"plain": true,
			"basis": flat, "life": 1.7, "s0": 1.5, "s1": 1.5, "par": [0.03, 1.0], "spin0": rng.randf() * TAU})


static func _rdir(rng: RandomNumberGenerator) -> Vector3:
	var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.01 else Vector3.UP


# ---------------------------------- the block ----------------------------------

# One mesh, one surface. UV2: x the part, y how far along a line from the middle of its face (half-edges). UV: x how far from the
# nearest edge of its own flat (half-edges), y a number of its own.
static func mesh() -> Mesh:
	return _cached("mesh", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_solid(st, _stone_planes(), Transform3D.IDENTITY, P_STONE)
		for s: Vector3 in SHOD:
			_shoe(st, s)
		_raw_crystals(st)
		var lines := _lines()
		for l: Dictionary in lines["runs"]:
			_line(st, l["pts"], l["ups"], l["s"])
		for f in 6:
			_jewel(st, f)
		for s: Array in lines["studs"]:
			_stud(st, s[0], s[1], s[2])
		return st.commit())


# The block: six faces, twelve beveled edges, eight cut corners, and the chips knocked off it since.
static func _stone_planes() -> Array:
	var out := []
	for f: Vector3 in FACES:
		out.append(Plane(f, 1.0))
	for i in 6:
		for j in range(i + 1, 6):
			if absf(FACES[i].dot(FACES[j])) < 0.5:
				out.append(_cut(FACES[i] + FACES[j], 2.0 - BEVEL))
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				var c := Vector3(x, y, z)
				if c == Vector3.ONE:
					out.append(_cut(Vector3(1.0, 1.0, 1.0), 2.42))        # the broken one, in three planes
					out.append(_cut(Vector3(1.0, 0.55, 0.8), 1.93))
					out.append(_cut(Vector3(0.6, 1.0, 0.65), 1.86))
				else:
					out.append(_cut(c, 2.74 if SHOD.has(c) else 2.62))
	# (chips: well clear of the lines, which stand on the faces near the middle of each edge)
	out.append(_cut(Vector3(-1.0, -0.62, 0.3), 1.75))
	out.append(_cut(Vector3(1.0, -0.8, -0.42), 2.0))
	out.append(_cut(Vector3(0.75, -1.0, -0.5), 2.03))
	out.append(_cut(Vector3(-0.45, 1.0, -0.8), 2.04))
	out.append(_cut(Vector3(-0.8, 0.42, -1.0), 2.02))
	out.append(_cut(Vector3(-0.7, -0.4, 1.0), 1.93))
	return out


static func _cut(n: Vector3, d: float) -> Plane:
	return Plane(n.normalized(), d / n.length())


# A corner's shoe: a plate over each of its three faces, folded over the bevels, a rivet in each.
static func _shoe(st: SurfaceTool, s: Vector3) -> void:
	var up := 0.026
	var ax := [Vector3(s.x, 0, 0), Vector3(0, s.y, 0), Vector3(0, 0, s.z)]
	var pl := [_cut(s, 2.76 + up * 1.73), Plane(-s.normalized(), -(3.0 - 0.6) / sqrt(3.0))]
	for i in 3:
		pl.append(Plane(ax[i], 1.0 + up))
		var e: Plane = _cut(ax[i] + ax[(i + 1) % 3], 2.0 - BEVEL)
		pl.append(Plane(e.normal, e.d + up))
	_solid(st, pl, Transform3D.IDENTITY, P_GREEN)
	for i in 3:
		var at: Vector3 = ax[i] * (1.0 + up) + (ax[(i + 1) % 3] + ax[(i + 2) % 3]) * 0.795
		_dome(st, at, ax[i], 0.05, 0.035, 8, P_STEEL, 0.0)


# The crystals growing out of the broken corner: a tall one and its brood, each a six-sided prism with a cut point.
static func _raw_crystals(st: SurfaceTool) -> void:
	var out := Vector3.ONE.normalized()
	var side := out.cross(Vector3.UP).normalized()
	var over := side.cross(out).normalized()
	var rows := [[0.0, 0.0, 0.0, 0.135, 0.62], [0.2, 0.09, 0.32, 0.092, 0.46], [0.19, 2.2, 0.36, 0.1, 0.5], [0.21, 4.1, 0.3, 0.085, 0.42],
			[0.3, 1.2, 0.6, 0.062, 0.33], [0.3, 3.2, 0.62, 0.058, 0.31], [0.31, 5.2, 0.6, 0.066, 0.34]]
	for i in rows.size():
		var r: Array = rows[i]
		var d := side * cos(r[1]) + over * sin(r[1])
		_crystal(st, out * 1.3 + d * r[0], (out + d * r[2]).normalized(), r[3], r[4], i)


static func _crystal(st: SurfaceTool, at: Vector3, dir: Vector3, r: float, ln: float, seed_n: int) -> void:
	var x := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.8 else Vector3.UP).normalized()
	var xf := Transform3D(Basis(x, dir, x.cross(dir)), at)
	var pl := [Plane(Vector3.DOWN, 0.0)]
	for k in 6:
		var a := TAU * k / 6.0 + seed_n
		var wob := 0.86 + 0.14 * absf(sin(k * 2.3 + seed_n * 1.7))
		pl.append(Plane(Vector3(cos(a), 0.0, sin(a)), r * wob))
		# (the point: six facets of their own heights, so it comes to a chisel, not a pencil)
		var n := Vector3(cos(a), 0.62 + 0.2 * absf(cos(k * 1.9 + seed_n)), sin(a)).normalized()
		pl.append(Plane(n, n.y * ln * (0.94 + 0.06 * sin(k * 3.1 + seed_n * 2.0))))
	_solid(st, pl, xf, P_GEM, 0.15 * seed_n)


# The cut crystal in the middle of a face: a six-sided collar of iron with three claws, the stone in it with its table and two rows
# of facets.
static func _jewel(st: SurfaceTool, f: int) -> void:
	var xf := _face(f)
	var t0 := 0.26 * (f % 2)
	var pl := [Plane(Vector3.BACK, 0.125), Plane(Vector3.FORWARD, 0.03)]
	for k in 6:
		var a := TAU * k / 6.0 + t0
		var b := a + TAU / 12.0
		pl.append(_cut(Vector3(cos(a), sin(a), 0.22), 0.262))
		pl.append(_cut(Vector3(cos(a), sin(a), 1.35), 0.335))
		pl.append(_cut(Vector3(cos(b), sin(b), 2.4), 0.443))
	_solid(st, pl, xf, P_GEM, 0.0)
	_ring(st, xf, 6, t0 + TAU / 12.0, [[0.4, -0.02], [0.385, 0.045], [0.35, 0.066], [0.315, 0.05], [0.285, 0.0]], P_IRON)
	for k in 3:
		var a := TAU * k / 3.0 + t0 + TAU / 12.0
		var c := Transform3D(Basis(Vector3.BACK, a), Vector3.ZERO)
		var claw := [Plane(Vector3.RIGHT, 0.345), _cut(Vector3(-1.0, 0.0, 0.0), -0.225), Plane(Vector3.UP, 0.034), Plane(Vector3.DOWN, 0.034),
				_cut(Vector3(0.75, 0.0, 1.0), 0.343), _cut(Vector3(-1.0, 0.0, 1.2), -0.103), Plane(Vector3.FORWARD, 0.0)]
		_solid(st, claw, xf * c, P_IRON)


# A round stud a line ends in: a ring of iron, a bead of crystal in it.
static func _stud(st: SurfaceTool, at: Vector3, f: int, s: float) -> void:
	var xf := _face(f)
	xf.origin = at
	_ring(st, xf, 8, 0.0, [[0.102, -0.02], [0.09, 0.035], [0.066, 0.0]], P_IRON)
	_dome(st, at - FACES[f] * 0.004, FACES[f], 0.07, 0.056, 8, P_GEM, s)


# A face's own frame: z out of it, its origin in the middle of it.
static func _face(f: int) -> Transform3D:
	var n: Vector3 = FACES[f]
	var x := Vector3.UP.cross(n).normalized() if absf(n.y) < 0.5 else Vector3.RIGHT
	return Transform3D(Basis(x, n.cross(x), n), n)


# Every line of crystal: {"runs": [{pts, ups, s}], "studs": [[place, face, s]], "segs": [face -> [[from, s], [to, s], ...]]}.
static func _lines() -> Dictionary:
	return _cached("lines", func():
		var runs := []
		var studs := []
		var segs := [[], [], [], [], [], []]
		var add := func(f: int, pts: Array, ups: Array, s0: float) -> float:
			var ss := [s0]
			for k in range(1, pts.size()):
				ss.append(ss[k - 1] + (pts[k] as Vector3).distance_to(pts[k - 1]))
				segs[f].append([pts[k - 1], ss[k - 1], pts[k], ss[k]])
			runs.append({"pts": pts, "ups": ups, "s": ss})
			return ss[ss.size() - 1]
		for f in 6:
			var n: Vector3 = FACES[f]
			for g in 6:
				if absf(n.dot(FACES[g])) > 0.5:
					continue
				var out: Vector3 = FACES[g]
				var side := n.cross(out)
				var key := "%d_%d" % [mini(f, g), maxi(f, g)]
				var end := 1.0 - BEVEL
				var fold := (n + (n + out).normalized()).normalized()
				fold /= fold.dot(n)
				var at := func(x: float, y: float) -> Vector3:
					return n + side * x + out * y
				var way := 1.0 if (f + g) % 2 == 0 else -1.0
				match int(EDGES[key]):
					1:
						var e: float = add.call(f, [at.call(0, 0.33), at.call(0, end)], [n, fold], 0.33)
						_fold(runs, segs, f, g, at.call(0, end), 0.0, e)
						add.call(f, [at.call(0, 0.47), at.call(0.23 * way, 0.7)], [n * 0.9, n * 0.9], 0.47)
						studs.append([at.call(0.23 * way, 0.7), f, 0.8])
					2:
						for sd in [-1.0, 1.0]:
							var e: float = add.call(f, [at.call(0.105 * sd, 0.32), at.call(0.105 * sd, 0.47), at.call(PAIR * sd, 0.47 + PAIR - 0.105),
									at.call(PAIR * sd, end)], [n, n, n, fold], 0.33)
							_fold(runs, segs, f, g, at.call(PAIR * sd, end), PAIR * sd, e)
						if f < g:
							studs.append([at.call(0.0, 0.79), f, 0.79])
					_:
						for sd in [-1.0, 1.0]:
							add.call(f, [at.call(0.09 * sd, 0.32), at.call(0.09 * sd, 0.44), at.call(0.27 * sd, 0.62)], [n, n, n], 0.33)
							studs.append([at.call(0.27 * sd, 0.62), f, 0.72])
						add.call(f, [at.call(0.0, 0.33), at.call(0.0, 0.8)], [n * 0.9, n * 0.9], 0.33)
						studs.append([at.call(0.0, 0.8), f, 0.8])
		return {"runs": runs, "studs": studs, "segs": segs})


# The bit of a line that folds over the bevel from face f to face g (made once, by the lower face; both faces' grooves know it).
static func _fold(runs: Array, segs: Array, f: int, g: int, from: Vector3, _x: float, s: float) -> void:
	var n: Vector3 = FACES[f]
	var o: Vector3 = FACES[g]
	var to := from + (o - n) * BEVEL
	var mid := (from + to) * 0.5
	segs[f].append([from, s, mid, s + BEVEL * 0.7])
	if f < g:
		var b := (n + o).normalized()
		var u0 := (n + b).normalized()
		var u1 := (o + b).normalized()
		runs.append({"pts": [from, to], "ups": [u0 / u0.dot(n), u1 / u1.dot(o)], "s": [s, s]})


# A line of crystal along `pts`, standing up along `ups`: a flat-topped ridge, its corners mitered.
static func _line(st: SurfaceTool, pts: Array, ups: Array, ss: Array) -> void:
	var rows := []
	for i in pts.size():
		var m := Vector3.ZERO
		var up: Vector3 = ups[i]
		var u := up.normalized()
		var sa := Vector3.ZERO
		var sb := Vector3.ZERO
		if i > 0:
			sa = (pts[i] - pts[i - 1]).normalized().cross(u).normalized()
		if i < pts.size() - 1:
			sb = (pts[i + 1] - pts[i]).normalized().cross(u).normalized()
		if i == 0:
			m = sb
		elif i == pts.size() - 1:
			m = sa
		else:
			m = (sa + sb) / (1.0 + sa.dot(sb))
		var p: Vector3 = pts[i]
		rows.append([p - m * LINE - up * 0.012, p - m * LINE * 0.52 + up * LINE_UP, p + m * LINE * 0.52 + up * LINE_UP, p + m * LINE - up * 0.012])
	for i in rows.size() - 1:
		for k in 3:
			var a: Vector3 = rows[i][k]
			var b: Vector3 = rows[i][k + 1]
			var c: Vector3 = rows[i + 1][k + 1]
			var d: Vector3 = rows[i + 1][k]
			var out: Vector3 = [(rows[i][0] - rows[i][3]).normalized() + ups[i].normalized() * 0.6, ups[i], (rows[i][3] - rows[i][0]).normalized() + ups[i].normalized() * 0.6][k]
			var across := [[1.0, 0.0], [0.0, 0.0], [0.0, 1.0]][k] as Array
			_tri(st, [a, Vector2(across[0], ss[i])], [b, Vector2(across[1], ss[i])], [c, Vector2(across[1], ss[i + 1])], out, P_LINE)
			_tri(st, [a, Vector2(across[0], ss[i])], [c, Vector2(across[1], ss[i + 1])], [d, Vector2(across[0], ss[i + 1])], out, P_LINE)


# Where the light falls on the stone: every line as [from, how far along][to, how far along], face by face (the shader's seg_a,
# seg_b, seg_from).
static func _light_lines() -> Array:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	var from := PackedInt32Array()
	for f in 6:
		from.append(a.size())
		for s: Array in _lines()["segs"][f]:
			a.append(Vector4(s[0].x, s[0].y, s[0].z, s[1]))
			b.append(Vector4(s[2].x, s[2].y, s[2].z, s[3]))
	from.append(a.size())
	return [a, b, from]


# The loose grains round it: small cut cubes and slivers, their own mesh so they can drift against its tumble.
static func _grains_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a := TAU * i / 7.0 + 0.4 * sin(i * 5.1)
		var r := 1.95 + 0.3 * sin(i * 3.7)
		var at := Vector3(cos(a) * r, 0.75 * sin(i * 2.3 + 0.6), sin(a) * r)
		var s := 0.062 + 0.045 * absf(sin(i * 4.1 + 0.5))
		var b := Basis(Vector3(1.0, 0.7, 0.2).normalized(), i * 1.3)
		var pl := []
		for f: Vector3 in FACES:
			pl.append(Plane(f, s))
		for x in [-1.0, 1.0]:
			for y in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					pl.append(_cut(Vector3(x, y, z), s * 2.35))
		_solid(st, pl, Transform3D(b, at), P_GEM, i * 0.2)
	return st.commit()


# What it breaks into: 0 to 2 chips of its stone (~2 to 4 cm), 3 to 5 shards of its crystal.
static func piece(i: int) -> Mesh:
	return _cached("piece_%d" % i, func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if i < 3:
			var pl := []
			for k in 11:
				var y := 1.0 - 2.0 * (k + 0.5) / 11.0
				var a := k * 2.39996 + i * 1.7
				var h := sqrt(1.0 - y * y)
				pl.append(Plane(Vector3(cos(a) * h, y, sin(a) * h), (0.17 + 0.05 * i) * (0.75 + 0.3 * absf(sin(k * 3.3 + i * 2.1)))))
			_solid(st, pl, Transform3D(Basis.from_scale(Vector3(1.25, 0.8, 1.0)), Vector3.ZERO), P_CHIP)
		else:
			var ln := 0.3 + 0.1 * (i - 3)
			_crystal(st, Vector3(0, -ln * 0.5, 0), Vector3.UP, 0.075 + 0.012 * (i - 3), ln, i)
		return st.commit())


# ---------------------------------- shapes ----------------------------------

# The solid inside `planes` (all normals out), flat by flat; UV.x is how far from the edge of its own flat each point lies.
static func _solid(st: SurfaceTool, planes: Array, xf: Transform3D, part: int, s := 0.0) -> void:
	for i in planes.size():
		var pl: Plane = planes[i]
		var u := pl.normal.cross(Vector3.UP if absf(pl.normal.y) < 0.9 else Vector3.RIGHT).normalized()
		var v := pl.normal.cross(u)
		var o := pl.normal * pl.d
		var poly := [o + (u + v) * 9.0, o + (v - u) * 9.0, o - (u + v) * 9.0, o + (u - v) * 9.0]
		for j in planes.size():
			if j == i:
				continue
			poly = _clip(poly, planes[j])
			if poly.size() < 3:
				break
		if poly.size() < 3:
			continue
		var c := Vector3.ZERO
		for p: Vector3 in poly:
			c += p / poly.size()
		var out: Vector3 = (xf.basis * pl.normal).normalized()
		for k in poly.size():
			var a: Vector3 = poly[k]
			var b: Vector3 = poly[(k + 1) % poly.size()]
			if a.distance_to(b) < 1e-4:
				continue
			var d := (c - a).cross((b - a).normalized()).length()
			_tri(st, [xf * c, Vector2(d, s)], [xf * a, Vector2(0.0, s)], [xf * b, Vector2(0.0, s)], out, part)


static func _clip(poly: Array, pl: Plane) -> Array:
	var out := []
	for k in poly.size():
		var a: Vector3 = poly[k]
		var b: Vector3 = poly[(k + 1) % poly.size()]
		var da := pl.distance_to(a)
		var db := pl.distance_to(b)
		if da <= 1e-6:
			out.append(a)
		if (da < -1e-6 and db > 1e-6) or (da > 1e-6 and db < -1e-6):
			out.append(a.lerp(b, da / (da - db)))
	return out


# A ring of n flat sides round z ([radius, height] from its outside over to its inside).
static func _ring(st: SurfaceTool, xf: Transform3D, n: int, turn: float, prof: Array, part: int) -> void:
	for i in n:
		var a0 := TAU * i / n + turn
		var a1 := TAU * (i + 1) / n + turn
		for k in prof.size() - 1:
			var q := []
			for c in [[a0, k], [a1, k], [a1, k + 1], [a0, k + 1]]:
				var pr: Array = prof[c[1]]
				q.append(xf * Vector3(cos(c[0]) * pr[0], sin(c[0]) * pr[0], pr[1]))
			var am := (a0 + a1) * 0.5
			var dr: float = prof[k + 1][0] - prof[k][0]
			var dh: float = prof[k + 1][1] - prof[k][1]
			var out := xf.basis * Vector3(cos(am) * dh, sin(am) * dh, -dr)
			var e0 := 0.0 if k == 0 or k == prof.size() - 2 else 0.02
			_tri(st, [q[0], Vector2(e0, 0)], [q[1], Vector2(e0, 0)], [q[2], Vector2(0.02, 0)], out, part)
			_tri(st, [q[0], Vector2(e0, 0)], [q[2], Vector2(0.02, 0)], [q[3], Vector2(0.02, 0)], out, part)


# A little dome standing on `at` along `up`, smooth.
static func _dome(st: SurfaceTool, at: Vector3, up: Vector3, r: float, h: float, n: int, part: int, s: float) -> void:
	var x := up.cross(Vector3.UP if absf(up.y) < 0.8 else Vector3.RIGHT).normalized()
	var y := up.cross(x)
	var pt := func(i: int, j: int) -> Array:
		var th := PI * 0.5 * j / 2.0
		var a := TAU * i / n
		var o := x * cos(a) + y * sin(a)
		return [at + o * r * cos(th) + up * h * sin(th), Vector2(0.02, s), (o * cos(th) * h + up * sin(th) * r).normalized()]
	for i in n:
		for j in 2:
			var q := [pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1)]
			_tri(st, q[0], q[1], q[2], q[0][2], part)
			if j < 1:
				_tri(st, q[0], q[2], q[3], q[0][2], part)


# A triangle facing `out`, written so its front faces out (Godot's front faces wind clockwise). Each corner: [place, UV, normal or none].
static func _tri(st: SurfaceTool, a: Array, b: Array, c: Array, out: Vector3, part: int) -> void:
	var face: Vector3 = (b[0] - a[0]).cross(c[0] - a[0])
	if face.length() < 1e-9:
		return
	var nrm := face.normalized()
	if nrm.dot(out) < 0.0:
		nrm = -nrm
	for v: Array in ([a, c, b] if face.dot(out) > 0.0 else [a, b, c]):
		st.set_normal(v[2] if v.size() > 2 else nrm)
		st.set_uv(Vector2(v[1].x, 0.0))
		st.set_uv2(Vector2(part, v[1].y))
		st.add_vertex(v[0] * HALF)


# ---------------------------------- paint ----------------------------------

static func light_line_count() -> int:
	return (_light_lines()[0] as PackedVector4Array).size()


static func material() -> ShaderMaterial:
	return _cached("mat", func():
		var m := ShaderMaterial.new()
		var s: Shader = load("res://scripts/shader_ahead.gd").of(BLOCK_SHADER.replace("LIGHT_LINES", str(LIGHT_LINES)))
		m.shader = s
		m.set_shader_parameter("half_edge", HALF)
		var ll := _light_lines()
		m.set_shader_parameter("seg_a", ll[0])
		m.set_shader_parameter("seg_b", ll[1])
		m.set_shader_parameter("seg_from", ll[2])
		return m)


# Its surfaces, colors as seen, made linear once (L). The red light is the Master Crafter's (theo_angel_mat.gd redlight): a swell running
# outward along every line, once in PERIOD seconds, never quite dark.
const BLOCK_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;
uniform float half_edge = 0.078;
uniform vec4 seg_a[LIGHT_LINES];
uniform vec4 seg_b[LIGHT_LINES];
uniform int seg_from[7];
const float PERIOD = 1.5;
varying flat float part;
varying float along;
varying float edge;
varying vec3 lp;       // half-edges
varying vec3 ln;
varying vec3 eye;      // toward the camera, in the block's own frame
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float h3(ivec3 c) {
	uvec3 u = uvec3(c + ivec3(4096));
	uint h = (u.x * 1597334677u) ^ (u.y * 3812015801u) ^ (u.z * 2798796415u);
	h = (h ^ (h >> 16u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h) / 4294967295.0;
}
float n3(vec3 x) {
	ivec3 i = ivec3(floor(x));
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	vec4 a = vec4(h3(i), h3(i + ivec3(0, 1, 0)), h3(i + ivec3(0, 0, 1)), h3(i + ivec3(0, 1, 1)));
	vec4 b = vec4(h3(i + ivec3(1, 0, 0)), h3(i + ivec3(1, 1, 0)), h3(i + ivec3(1, 0, 1)), h3(i + ivec3(1, 1, 1)));
	vec4 m = mix(a, b, f.x);
	return mix(mix(m.x, m.y, f.y), mix(m.z, m.w, f.y), f.z);
}
float swell(float s) {
	float w = fract(s * 0.5 - TIME / PERIOD);
	return exp(-pow(abs((w - 0.5) * 4.4), 2.0));
}
vec3 bump(vec3 n, vec3 pos, float h) {
	vec3 dx = dFdx(pos);
	vec3 dy = dFdy(pos);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * n - g);
}
void vertex() {
	part = UV2.x + 0.5;
	along = UV2.y;
	edge = UV.x;
	lp = VERTEX / half_edge;
	ln = NORMAL;
	eye = transpose(mat3(MODEL_MATRIX)) * (CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
void fragment() {
	int pt = int(part);
	vec3 n = normalize(NORMAL);
	float face_on = clamp(dot(n, VIEW), 0.0, 1.0);
	float px = max(length(fwidth(lp)), 1e-4);        // (a pixel, in half-edges: fine patterns fade to their average by it)
	float fine = 1.0 - smoothstep(0.03, 0.12, px);
	float wide = n3(lp * 2.6 + 3.0);
	float mid = n3(lp * 9.0);
	float grain = mix(0.5, n3(lp * 34.0), fine);
	float h = 0.0;
	vec3 c = vec3(0.5);
	vec3 glow = vec3(0.0);
	float metal = 0.0;
	float rough = 0.8;
	float spec = 0.4;
	float ao = 1.0;
	if (pt == 0 || pt == 6) {
		// the stone: near black, a cool gray bloom on it in patches, a fine pale grain, tool marks along it; its edges worn pale
		float strike = mix(0.5, n3(vec3(dot(lp, vec3(7.0, 3.0, 5.0)), dot(lp, vec3(-16.0, 24.0, 9.0)), 2.0)), fine);
		c = mix(vec3(0.14, 0.136, 0.158), vec3(0.265, 0.257, 0.282), smoothstep(0.3, 0.8, wide * 0.55 + mid * 0.45));
		c *= 0.8 + 0.28 * grain + 0.16 * strike;
		c = mix(c, vec3(0.5, 0.49, 0.5), smoothstep(0.78, 0.88, n3(lp * 26.0 + 7.0)) * 0.42 * fine);
		float worn = 1.0 - smoothstep(0.012, 0.036 + 0.05 * mid, edge);
		c = mix(c, vec3(0.6, 0.58, 0.58), worn * (0.35 + 0.5 * grain));
		h = (grain * 0.5 + strike * 0.7 + mid * 0.8) * 0.02 - worn * 0.012;
		rough = 0.86 - 0.14 * wide;
		if (pt == 0) {
			// the lines' grooves, and their light lying on the stone beside them
			vec3 al = abs(lp);
			int f = al.x >= al.y && al.x >= al.z ? (lp.x > 0.0 ? 0 : 1) : (al.y >= al.z ? (lp.y > 0.0 ? 2 : 3) : (lp.z > 0.0 ? 4 : 5));
			float d = 9.0;
			float s = 0.0;
			for (int i = seg_from[f]; i < seg_from[f + 1]; i++) {
				vec3 pa = lp - seg_a[i].xyz;
				vec3 ba = seg_b[i].xyz - seg_a[i].xyz;
				float k = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
				float di = length(pa - ba * k);
				if (di < d) {
					d = di;
					s = mix(seg_a[i].w, seg_b[i].w, k);
				}
			}
			float groove = 1.0 - smoothstep(0.07, 0.09, d);
			float lip = smoothstep(0.07, 0.09, d) * (1.0 - smoothstep(0.095, 0.12, d));
			c = mix(c, vec3(0.05, 0.03, 0.035), groove * 0.9);
			c = mix(c, vec3(0.52, 0.5, 0.5), lip * 0.4 * grain);
			h -= groove * 0.03;
			float hub = max(length(lp * vec3(f < 2 ? 0.0 : 1.0, f == 2 || f == 3 ? 0.0 : 1.0, f > 3 ? 0.0 : 1.0)) - 0.36, 0.0);
			float raw = max(distance(lp, vec3(0.86)) - 0.12, 0.0);
			glow = vec3(1.0, 0.012, 0.01) * (exp(-max(d - 0.05, 0.0) * 13.0) * (0.13 + 0.34 * swell(s)) + exp(-hub * 9.0) * (0.05 + 0.1 * swell(0.3))
					+ exp(-raw * 5.0) * 0.34) * (0.55 + 0.6 * grain);
			ao = 1.0 - 0.5 * groove;
		}
	} else if (pt == 1) {
		// his engraved green metal: a cut line inside its rim, a pale rolled edge, wear
		float wear = wide * 0.35 + mid * 0.65;
		c = mix(vec3(0.165, 0.35, 0.185), vec3(0.37, 0.58, 0.31), smoothstep(0.25, 0.8, wear));
		float cut = smoothstep(0.052, 0.062, edge) * (1.0 - smoothstep(0.078, 0.088, edge)) * fine;
		float rim = 1.0 - smoothstep(0.02, 0.042, edge);
		c = mix(c, vec3(0.045, 0.13, 0.085), cut * 0.85);
		c = mix(c, vec3(0.64, 0.78, 0.52), rim * (0.5 + 0.42 * wear));
		h = -cut * 0.02 + rim * 0.008 + mid * 0.006;
		metal = 0.72;
		rough = mix(0.38, 0.27, rim) + 0.12 * (1.0 - wear);
		spec = 0.6;
	} else if (pt == 2 || pt == 3) {
		// dark iron and steel
		c = pt == 2 ? vec3(0.27, 0.26, 0.275) : vec3(0.72, 0.72, 0.73);
		c *= 0.72 + 0.4 * mid + 0.12 * grain;
		c = mix(c, vec3(0.62, 0.61, 0.62), pt == 2 ? (1.0 - smoothstep(0.0, 0.012, edge)) * 0.45 : 0.0);
		h = grain * 0.006;
		metal = 0.8;
		rough = 0.36 + 0.18 * grain;
		spec = 0.6;
	} else if (pt == 4) {
		// a line of crystal: lit from within, brightest along its flat top, the swell running out along it
		float p = swell(along);
		c = vec3(0.4, 0.02, 0.018);
		float top = 1.0 - edge;
		glow = mix(vec3(0.13, 0.001, 0.002), vec3(0.72, 0.012, 0.008), smoothstep(0.3, 0.95, top)) * (0.7 + 0.9 * p);
		glow += vec3(0.75, 0.16, 0.07) * (0.12 + 0.6 * p) * smoothstep(0.8, 1.0, top);
		rough = 0.25;
		spec = 0.6;
	} else {
		// a cut crystal: each facet takes the light its own way, dark red and clear inside, pale flaws lying deep in it, a thin hot
		// edge where two facets meet
		float fl = clamp(dot(n, normalize(vec3(-0.45, 0.6, 0.65))), 0.0, 1.0);
		float p = swell(along * 0.6);
		vec3 inward = normalize(normalize(eye) * 0.55 + normalize(ln));
		float body = n3((lp - inward * 0.16) * 6.5 + ln * 5.0);
		float flaw = n3((lp - inward * 0.09) * vec3(19.0, 11.0, 19.0) + ln * 9.0);
		c = vec3(0.4, 0.015, 0.018);
		glow = mix(vec3(0.05, 0.0006, 0.001), vec3(0.6, 0.012, 0.009), clamp(pow(fl, 2.0) * 0.8 + body * 0.55 - 0.2, 0.0, 1.0)) * (0.72 + 0.5 * p);
		glow += vec3(0.6, 0.07, 0.04) * smoothstep(0.66, 0.78, flaw) * 0.45 * fine;
		glow += vec3(0.9, 0.24, 0.14) * (1.0 - smoothstep(0.002, 0.013, edge)) * 0.5 * fine;
		glow += vec3(0.35, 0.006, 0.007) * pow(1.0 - face_on, 2.5);
		rough = 0.1;
		spec = 0.85;
	}
	NORMAL = bump(n, VERTEX / half_edge, h * fine);
	ALBEDO = L(c);
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = glow;
	AO = ao;
	RIM = pt < 1 ? 0.25 : 0.1;
	RIM_TINT = 0.6;
}
"""

# Its sprites (projectile.gd PLAIN_SPRITE: `par` 0..1 is how far each has got).
const SHAPES := """
	if (shape == 1) {
		// a slow spark: a small cut grain, a soft light round it
		float box = max(abs(p.x), abs(p.y));
		float core = 1.0 - smoothstep(0.26, 0.36, box);
		a = core + exp(-r * r * 5.0) * 0.4 * (1.0 - smoothstep(0.8, 1.0, r));
		c = mix(c * 0.8, mix(c, vec3(1.0, 0.3, 0.16), 0.6), core);
	} else if (shape == 2) {
		// a bit of lit line: straight, a jog at 45 degrees, straight again, a round stud at its end. It runs open from its start, and
		// goes dark from its start again
		vec2 q0 = vec2(-0.78, -0.2);
		vec2 q1 = vec2(-0.2, -0.2);
		vec2 q2 = vec2(0.16, 0.16);
		vec2 q3 = vec2(0.62, 0.16);
		vec3 best = vec3(9.0, 0.0, 0.0);
		vec2 pts[4] = vec2[4](q0, q1, q2, q3);
		float at = 0.0;
		for (int i = 0; i < 3; i++) {
			vec2 ba = pts[i + 1] - pts[i];
			float ln = length(ba);
			float k = clamp(dot(p - pts[i], ba) / (ln * ln), 0.0, 1.0);
			float d = length(p - pts[i] - ba * k);
			if (d < best.x) {
				best = vec3(d, at + ln * k, 0.0);
			}
			at += ln;
		}
		float s = best.y / at;
		float on = (1.0 - smoothstep(par * 2.2 - 0.12, par * 2.2 + 0.02, s)) * smoothstep(par * 2.0 - 1.35, par * 2.0 - 1.0, s + 0.02);
		float px = fwidth(p.x);
		float w = max(0.05, px);
		float line = (1.0 - smoothstep(w, w + max(px * 1.5, 0.03), best.x)) * on;
		float dot_on = smoothstep(0.42, 0.5, par);
		float stud = (1.0 - smoothstep(0.12, 0.12 + max(px * 1.5, 0.03), length(p - q3))) * dot_on;
		float halo = exp(-best.x * best.x * 60.0) * on * 0.35;
		a = max(max(line, stud), halo);
		c = mix(c, vec3(1.0, 0.2, 0.11), max(line, stud) * 0.4);
	} else if (shape == 3) {
		// a puff of stone dust
		float n = vnoise(p * 2.3 + 5.0) * 0.55 + vnoise(p * 6.0 + 17.0) * 0.45;
		a = (1.0 - smoothstep(0.3, 0.95, r + (0.5 - n) * 0.55)) * (0.55 + 0.45 * n);
	} else if (shape == 4) {
		// the circuit it leaves: a six-sided stud in the middle, lines running out from it in every direction, some jogging to one side
		// and some to the other, each with a branch, ending in studs near and far. It runs out from the middle, then the light
		// goes out of it the same way
		float reach = smoothstep(0.0, 0.36, par) * 1.08;
		float gone = smoothstep(0.42, 1.0, par) * 1.25 - 0.25;
		float sector = 6.2832 / 9.0;
		float best = 9.0;
		float studs = 9.0;
		for (int k = -1; k <= 1; k++) {
			float id = mod(floor(ang / sector + 0.5) + float(k) + 9.0, 9.0);
			float aa = ang - (floor(ang / sector + 0.5) + float(k)) * sector;
			vec2 q = r * vec2(cos(aa), sin(aa));            // (x out along this line, y to its side)
			float way = hh(vec2(id, 3.0)) > 0.5 ? 1.0 : -1.0;
			q.y *= way;
			float jog = 0.3 + 0.16 * hh(vec2(id, 7.0));
			float up = 0.05 + 0.05 * hh(vec2(id, 9.0));
			float len = 0.62 + 0.28 * hh(vec2(id, 11.0));
			vec2 b1 = vec2(jog, 0.0);
			vec2 b2 = b1 + vec2(up);
			vec2 b3 = vec2(len, up);
			vec2 e = q - vec2(clamp(q.x, 0.1, jog), 0.0);
			best = min(best, length(e));
			vec2 ba = b2 - b1;
			best = min(best, length(q - b1 - ba * clamp(dot(q - b1, ba) / dot(ba, ba), 0.0, 1.0)));
			best = min(best, length(q - vec2(clamp(q.x, b2.x, len), up)));
			// a branch off the straight part, the other way
			vec2 c1 = vec2(jog * 0.72, 0.0);
			vec2 c2 = c1 + vec2(0.075, -0.075);
			vec2 cc = c2 - c1;
			float has = step(0.35, hh(vec2(id, 21.0)));
			best = min(best, mix(9.0, length(q - c1 - cc * clamp(dot(q - c1, cc) / dot(cc, cc), 0.0, 1.0)), has));
			studs = min(studs, length(q - b3) - 0.026);
			studs = min(studs, mix(9.0, length(q - c2) - 0.02, has));
		}
		float px = fwidth(p.x) + 1e-4;
		float w = max(0.0085, px * 0.6);
		float line = 1.0 - smoothstep(w, w + max(px, 0.006), best);
		float dots = 1.0 - smoothstep(-px * 0.5, max(px, 0.006), studs);
		vec2 hq = abs(p);
		float hex = max(hq.x * 0.866 + hq.y * 0.5, hq.y) - 0.095;
		float mid = (1.0 - smoothstep(0.0, max(px, 0.008), hex)) * smoothstep(-0.05, -0.035, hex) + (1.0 - smoothstep(-0.055, -0.045, hex));
		float ink = clamp(max(line * step(0.09, r), max(dots, mid)), 0.0, 1.0);
		float near = min(best, max(studs, 0.0));
		float halo = exp(-near * near * 900.0) * 0.3 + exp(-r * r * 9.0) * 0.16;
		float on = (1.0 - smoothstep(reach - 0.09, reach, r)) * smoothstep(gone, gone + 0.25, r + 0.02);
		float front = exp(-pow(abs((r - reach + 0.06) * 9.0), 2.0)) * (1.0 - smoothstep(0.3, 0.42, par));
		a = (ink * 0.95 + halo * (1.0 - ink)) * on * (1.0 - smoothstep(0.93, 1.0, r));
		c = mix(c * 0.85, vec3(1.0, 0.3, 0.18), ink * (0.25 + 0.6 * front));
	}
"""
