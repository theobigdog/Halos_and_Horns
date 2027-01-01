# Blessed Djinn (angel; Dec 31): a djinn of smokeless fire who welds for Heaven. An original design on the shared men's body
# (tall_figure_m.gd), every slot a piece of its own that mixes with the other sets:
#   - head (djinn_angel_head.gd): sun-bronze, calm and strong, a short neat black beard, warm gold eyes; an ivory headwrap wound in
#     crossing folds, brass welding goggles pushed up on it;
#   - upper: an open ivory vest over his bare chest, lined in teal, edged in forged gold, a band of small gold flames along its borders;
#     a teal collar rolled open, two-layer caps over the shoulders; its skirts split at the sides and cut away in front; a wide teal
#     sash with a knot and two hanging ends, a belt with a brass buckle, a strap across his chest; a scarred forge apron on his right
#     hip with a coil of welding wire; a leather welding gauntlet on his left hand, a bracer with a heat-tempered plate on his right;
#   - what he carries (djinn_angel_gear.gd): a burning curved sword at his left hip, a loaded crossbow across his back;
#   - lower: wide gathered ivory trousers in soft leather boots with brass caps;
#   - wings of forged feathers, welded together (djinn_angel_wings.gd), and a halo that is still being welded (djinn_angel_crown.gd).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag. The paint is in
# djinn_angel_mat.gd. The vest's skirts, and all that hangs over them, ride Krampus's four coat panels.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")
const Mat = preload("res://scripts/tall/djinn_angel_mat.gd")
const H = preload("res://scripts/tall/djinn_angel_head.gd")
const GEAR = preload("res://scripts/tall/djinn_angel_gear.gd")
const OverFit = preload("res://scripts/tall/over_fit.gd")
const TrimHidden = preload("res://scripts/tall/trim_hidden.gd")

const NAME := "DjinnAngel"
const LABEL := "Blessed Djinn"
const ROLE := "angel"
const CROWN := "welded_halo"
const CROWN_LABEL := "Welded Halo"
const PALETTE := {"skin": "#d3a886"}   # (written lighter than it is seen, as every angel set writes it: man_head.gd PAL)

const COAT_MESHES := ["DA_Skirts", "DA_Sash"]    # (what is pushed out over another set's lower: over_fit.gd)
const COAT_HANG := 1.3
# (the skirts shorten his stride a little: gown_modifier.gd, before the rig's crouch)
const LEG_SWING := {
	"keep": {"upperleg.l": 0.84, "upperleg.r": 0.84, "lowerleg.l": 0.86, "lowerleg.r": 0.86},
	"crouched": {"upperleg.l": 0.55, "upperleg.r": 0.55, "lowerleg.l": 0.68, "lowerleg.r": 0.68},
}

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var m := Mat.main(skin)
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	match slot:
		"head":
			H.add(sk, role, skin_hex)
		"upper":
			K.put(sk, "DA_Body", _made("body", _body_mesh), m)
			K.put(sk, "DA_Vest", _made("vest", _vest_mesh), Mat.main(skin, true))      # (the collar behind his neck is seen from inside)
			K.put(sk, "DA_Arms", _made("arms", _arms_mesh), m)
			K.put(sk, "DA_Skirts", KR.CoatPanels.remapped(_made("skirts", _skirts_mesh), sk, panels), Mat.main(skin, true))
			K.put(sk, "DA_Sash", KR.CoatPanels.remapped(_made("sash", _sash_mesh), sk, panels), m)
			GEAR.add(sk, m)
			if panels and sk.get_node_or_null("CoatPanels") == null:
				var cp: SkeletonModifier3D = KR.CoatPanels.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "CoatStride"
			swing.keep = LEG_SWING["keep"]
			swing.crouched = LEG_SWING["crouched"]
			sk.add_child(swing)
			OverFit.attach(sk, COAT_MESHES, "DA_", COAT_HANG)
		"lower":
			K.put(sk, "DA_Legs", _made("legs", _legs_mesh), m)


static func _made(key: String, make: Callable) -> ArrayMesh:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return load("res://scripts/tall/djinn_angel_crown.gd").crown(hull_pts)


static func wings(skin := "") -> Node3D:
	return load("res://scripts/tall/djinn_angel_wings.gd").wings(skin)


# (fx_warmup.gd: drawn once before a round, so nobody's first sight of him makes them)
static func materials() -> Array:
	var skin := str(PALETTE["skin"])
	return [Mat.main(skin), Mat.main(skin, true), Mat.wing(), Mat.fire()] + (load("res://scripts/tall/djinn_angel_crown.gd").materials() as Array)


static func _bag():
	var b := K.Bag.new()
	b.use(M.rule())
	return b


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# ================================================================ his bare chest

static func _body_mesh() -> ArrayMesh:
	var b = _bag()
	M.use_bones(1.0)
	b.paint(Color.WHITE, Mat.P_SKIN)
	M.torso(b, 40, 0.0, 0.0, 1.38, M.TOP_Y, false)
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color.WHITE, Mat.P_SKIN)
		M.arm(b, s)
	b.group()
	M.hand(b, -1.0)
	var m := M.true_normals(b, b.commit())
	M.use_bones(0.0)
	# (what lies well under the vest, the sash, the gauntlet and the bracer is never seen)
	return TrimHidden.cull(m, func(c: Vector3, _part: float, cs: Array) -> bool:
		var ax := absf(c.x)
		if c.y < 1.395 or c.x > 0.745 or (c.x < -0.735 and c.x > -0.925):
			return true
		if ax > 0.125 or c.y > 1.86:
			return false
		for p: Vector3 in cs:
			if p.z > -0.03 and absf(p.x) < _opening(p.y) + 0.035:
				return false
		return true)


# ================================================================ the vest

# How high the vest's edge is, by the angle round him (0 his front, PI his back): down both sides of the opening, over the
# shoulders, round the back of his neck.
const EDGE := [[0.0, 1.2], [0.14, 1.335], [0.19, 1.42], [0.27, 1.52], [0.37, 1.62], [0.47, 1.71], [0.58, 1.79], [0.72, 1.855], [0.92, 1.89], [1.3, 1.9],
		[1.9, 1.905], [2.5, 1.917], [3.1416, 1.922]]
const TH0 := 0.14


static func _edge_y(th: float) -> float:
	return K.curve(EDGE, absf(wrapf(th, -PI, PI)))


# The angle the vest's edge is at there (the other way round).
static func _edge_th(y: float) -> float:
	var lo := 0.0
	var hi := 1.3
	for i in 14:
		var mid := (lo + hi) * 0.5
		if _edge_y(mid) < y:
			lo = mid
		else:
			hi = mid
	return lo


# Half how wide the opening is at height y.
static func _opening(y: float) -> float:
	var th := TH0
	while th < 0.95 and _edge_y(th) < y:
		th += 0.01
	return absf(M.torso_th(clampf(y, 1.3, 1.94), th).x)


# How far the vest stands off him: it falls straight from his chest and shoulder blades, gathered in by the sash.
static func _vest_d(y: float, th: float) -> float:
	var d := 0.0125 + 0.009 * g(y - 1.52, 0.09) + 0.0035 * sin(th * 9.0 + y * 7.0) * smoothstep(1.72, 1.55, y) * smoothstep(1.36, 1.44, y)
	d += 0.003 * sin(th * 17.0 - y * 9.0) * smoothstep(1.55, 1.42, y)
	return lerpf(d, 0.0115, smoothstep(1.42, 1.37, y))


static func _vest(u: float, v: float, h: float) -> Vector3:
	# (more columns where the edge runs steeply up)
	var t := absf(u - 0.5) * 2.0
	var a := PI - (PI - TH0) * (0.74 * t + 0.26 * t * t * (3.0 - 2.0 * t))
	var th := a if u < 0.5 else TAU - a
	var y := lerpf(_edge_y(th), 1.34, v)
	return M.torso_th(y, th, _vest_d(y, th) + h, 1.0)


# The collar, rolled open: along the vest's edge (v, by its length) from one side of the sash up, round his neck and down again; u
# from the edge outward.
static func _edge_line() -> Array:
	if not _cache.has("edge"):
		var out := []
		var s := 0.0
		var last := Vector2.ZERO
		for i in 361:
			var th := lerpf(TH0, TAU - TH0, i / 360.0)
			var y := _edge_y(th)
			var at := Vector2(th * 0.165, y)
			if i > 0:
				s += at.distance_to(last)
			last = at
			out.append([s, th, y])
		_cache["edge"] = out
	return _cache["edge"]


const COLLAR_W := [[1.3, 0.036], [1.45, 0.045], [1.62, 0.054], [1.74, 0.056], [1.82, 0.046], [1.87, 0.03], [1.9, 0.02], [1.93, 0.019]]


static func _collar(u: float, v: float, h: float) -> Vector3:
	var line := _edge_line()
	var s := clampf(v, 0.0, 1.0) * float(line[-1][0])
	var lo := 0
	var hi: int = line.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if float(line[mid][0]) <= s:
			lo = mid
		else:
			hi = mid
	var f := clampf((s - float(line[lo][0])) / maxf(float(line[hi][0]) - float(line[lo][0]), 1e-6), 0.0, 1.0)
	var th := lerpf(line[lo][1], line[hi][1], f)
	var y := lerpf(line[lo][2], line[hi][2], f)
	var i0 := maxi(lo - 3, 0)
	var i1 := mini(hi + 3, line.size() - 1)
	var tg := Vector2((float(line[i1][1]) - float(line[i0][1])) * 0.165, float(line[i1][2]) - float(line[i0][2])).normalized()
	var w := K.curve(COLLAR_W, y)
	var behind := smoothstep(1.872, 1.9, y)
	# (a small step in its outline, as a tailor cuts it)
	w *= 1.0 - 0.3 * g(y - 1.775, 0.011) * smoothstep(1.2, 0.5, absf(wrapf(th, -PI, PI)))
	var at := Vector2(th * 0.165, y) + Vector2(tg.y, -tg.x) * (w * u - 0.004)
	var y2 := at.y + 0.03 * behind * (1.0 - u) * (1.0 - u)
	var th2 := at.x / 0.165
	var d := _vest_d(y, th) + 0.0045 + 0.0085 * sin(PI * clampf(u * 0.85 + 0.12, 0.0, 1.0)) + 0.006 * behind
	return M.torso_th(minf(y2, 1.958), th2, d + h, 1.0)


static func _vest_mesh() -> ArrayMesh:
	var b = _bag()
	b.paint(Color.WHITE, Mat.P_CLOTH)
	Q.plate(b, _vest, 44, 8, {"edges": [0, 0, 0, 0]})
	Q.plate(b, _collar, 3, 56, {"thick": 0.007, "rim": 0.0026, "rw": 0.0062, "edges": [1, 1, 0, 0], "g": 1.0})
	# the caps over his shoulders: teal under ivory
	for s: float in [-1.0, 1.0]:
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _cap(u, v, h, s, 0.408, 0.0125, 0.03), 13, 4, {"thick": 0.009, "rim": 0.0028, "rw": 0.0062, "edges": [1, 1, 0, 1], "g": 1.0})
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _cap(u, v, h, s, 0.352, 0.0235, 0.046), 13, 5, {"thick": 0.01, "rim": 0.0042, "rw": 0.0085, "edges": [1, 1, 1, 1], "g": 0.5, "rolled": true})
	# ---- the strap across his chest and back, over his right shoulder; its buckle
	b.paint(Color.WHITE, Mat.P_LEATHER)
	Q.plate(b, _strap, 1, 34, {"thick": 0.008, "rim": 0.0014, "rw": 0.004, "edges": [1, 1, 0, 0], "g": 0.0, "bl": 1.0})
	var c := _strap(0.5, 0.235, 0.004)
	var nn := (_strap(0.5, 0.235, 0.02) - c).normalized()
	var along := (_strap(0.5, 0.26, 0.004) - c).normalized()
	b.paint(Color(0, 1, 0), Mat.P_GOLD)
	_ring_buckle(b, Transform3D(Basis(along.cross(nn).normalized(), along, nn), c), 0.031, 0.026, 0.0046)
	# ---- the stone at his neck on its cord
	b.paint(Color(0, 0.5, 0), Mat.P_LEATHER)
	var path := []
	for i in 21:
		var th := lerpf(-1.15, 1.15, i / 20.0)
		var k := cos(th / 1.15 * PI * 0.5)
		path.append(M.torso_th(1.9 - 0.118 * pow(k, 1.5), th, 0.0045, 0.0))
	Q.tube(b, path, 0.0033, 4)
	var p := M.torso_front(1.758, 0.0, 0.009, 0.0)
	var D := Q.frame(p, Vector3(0.0, 0.12, 1.0))
	b.use(["chest"])
	b.paint(Color(1, 0, 0), Mat.P_GOLD)
	_drop_setting(b, D)
	return b.commit()


# One of the shoulder's caps: `out` how far along the arm it comes at its middle (a point there), d0..d1 off the arm.
static func _cap(u: float, v: float, h: float, s: float, out: float, d0: float, d1: float) -> Vector3:
	var a := (u - 0.5) * 2.0
	var aa := a * a
	var phi := a * 1.72
	var x := lerpf(0.166 + 0.05 * aa, out - 0.062 * pow(absf(a), 1.35), v)
	var d := lerpf(d0, d1, v * v) + 0.01 * sin(PI * v) * (1.0 - 0.5 * aa) + h
	return M.arm_point(s, x, phi, d)


# Across (u) and along (v) the strap: up from his left hip over the chest to his right shoulder, down his back to the hip again.
const STRAP := [[0.93, 1.36], [0.72, 1.45], [0.36, 1.565], [-0.1, 1.69], [-0.42, 1.79], [-0.66, 1.86], [-1.05, 1.895], [-1.6, 1.9], [-2.2, 1.895], [-2.62, 1.84],
		[-3.0, 1.73], [-3.5, 1.6], [-4.0, 1.5], [-4.45, 1.42], [-4.75, 1.36]]


static func _strap_at(v: float) -> Vector2:
	var f := clampf(v, 0.0, 1.0) * (STRAP.size() - 1)
	var i := mini(int(f), STRAP.size() - 2)
	var t := f - i
	var q := []
	for k: int in [maxi(i - 1, 0), i, i + 1, mini(i + 2, STRAP.size() - 1)]:
		q.append(Vector2(STRAP[k][0], STRAP[k][1]))
	return (q[1] as Vector2).cubic_interpolate(q[2], q[0], q[3], t)


static func _strap(u: float, v: float, h: float) -> Vector3:
	var at := _strap_at(v)
	var tg := _strap_at(v + 0.01) - _strap_at(v - 0.01)
	tg = Vector2(tg.x * 0.17, tg.y).normalized()
	var near := smoothstep(1.9, 1.84, at.y)            # (near the neck the ring's height hardly moves across it)
	at += Vector2(tg.y / 0.17, -tg.x * lerpf(0.5, 1.0, near)) * (u - 0.5) * 0.047
	var th := wrapf(at.x, -PI, PI)
	# how far past the vest's edge it is there: on his bare chest, up over the collar's roll, then down on the vest
	var past := (absf(th) - _edge_th(at.y)) * 0.165
	var d := lerpf(0.0105, maxf(_vest_d(at.y, th) + 0.0105, 0.0235), smoothstep(-0.034, 0.004, past))
	d += 0.0125 * smoothstep(-0.036, -0.006, past) * smoothstep(0.1, 0.06, past) * smoothstep(1.88, 1.84, at.y)
	d = lerpf(d, 0.0245, smoothstep(1.84, 1.88, at.y))
	return M.torso_th(at.y, at.x, d + h, 1.0)


# A rounded oblong buckle with its pin, in T's plane (x across the strap).
static func _ring_buckle(b, T: Transform3D, hw: float, hh: float, r: float) -> void:
	var path := []
	for i in 15:
		var a := TAU * (i % 14 + 0.5) / 14.0
		path.append(T * Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.5) * hw, signf(sin(a)) * pow(absf(sin(a)), 0.5) * hh, 0))
	Q.tube(b, path, r, 5, 0.0, false, 1.0, T.basis.z)
	Q.tube(b, [T * Vector3(0, -hh, r * 0.4), T * Vector3(0, 0, r * 1.4), T * Vector3(0, hh * 1.1, r * 0.8)], r * 0.6, 5)


# The stone: a flame-shaped setting of gold, a smooth teal stone in it.
static func _flame_out(a: float, r: float) -> Vector2:
	# (a drop standing on its round end, its point leaning a little)
	var k := maxf(sin(a), 0.0)
	return Vector2(cos(a) * r * (1.0 - 0.45 * k * k) + 0.25 * r * pow(k, 6.0), sin(a) * r * (1.0 + 0.75 * pow(k, 4.0)))


static func _drop_setting(b, D: Transform3D) -> void:
	var rows := []
	for q: Array in [[0.0265, -0.008], [0.0272, 0.001], [0.0245, 0.0056], [0.0205, 0.0062], [0.0178, 0.003]]:
		var row := []
		for j in 25:
			var o := _flame_out(TAU * (j % 24) / 24.0, q[0])
			row.append(D * Vector3(o.x, o.y, q[1]))
		rows.append(row)
	b.group()
	Q.sheet(b, rows, [], [], [], D.basis.z)
	b.paint(Color.WHITE, Mat.P_STONE)
	b.group()
	rows = []
	for q: Array in [[0.0186, 0.0025], [0.0165, 0.0075], [0.011, 0.0112], [0.004, 0.0126], [0.0002, 0.0128]]:
		var row := []
		for j in 17:
			var o := _flame_out(TAU * (j % 16) / 16.0, q[0])
			row.append(D * Vector3(o.x, o.y, q[1]))
		rows.append(row)
	Q.sheet(b, rows, [], [], [], D.basis.z)


# ================================================================ his arms: the gauntlet, the bracer, an arm ring

static func _arms_mesh() -> ArrayMesh:
	var b = _bag()
	# ---- the welding gauntlet on his left hand: a wide leather cuff, dark glove leather
	b.paint(Color(0, 0, 0), Mat.P_LEATHER)
	var rows := []
	var uvs := []
	for q: Array in [[0.74, 0.008], [0.716, 0.021], [0.706, 0.031], [0.708, 0.0355], [0.718, 0.036], [0.74, 0.0315], [0.79, 0.0245], [0.85, 0.0187], [0.9, 0.0155],
			[0.94, 0.0135], [0.965, 0.0125], [0.99, 0.0115], [1.01, 0.006]]:
		var row := []
		var ur := []
		for j in 21:
			var phi := TAU * (j % 20) / 20.0
			# (its mouth cut on a slant: longer over the outside of his arm)
			var k := smoothstep(0.84, 0.71, float(q[0]))
			var x := float(q[0]) - 0.034 * k * (0.5 + 0.5 * cos(phi - 0.4)) + 0.01 * k
			var fold := 0.0016 * sin(x * 190.0 + 2.0 * sin(phi * 2.0)) * smoothstep(0.84, 0.9, x) * smoothstep(0.985, 0.95, x)
			row.append(M.arm_point(1.0, minf(x, 1.01), phi, float(q[1]) + fold))
			ur.append(Vector2(float(j) / 20.0, x))
		rows.append(row)
		uvs.append(ur)
	b.group()
	Q.sheet(b, rows, uvs, [], [], (rows[7][6] as Vector3) - M.arm_center(1.0, 0.85))
	b.group()
	b.paint(Color(0, 0.5, 0), Mat.P_LEATHER)
	M.hand(b, 1.0, 0.0052)
	# (a reinforced patch of leather sewn over the back of the hand, and down the forearm)
	b.paint(Color(0, 0, 0), Mat.P_LEATHER)
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
		var a := lerpf(-1.0, 1.0, u)
		var x := lerpf(0.985, 1.083 - 0.016 * a * a, v)
		return Vector3(x, M.ARM_Y + 0.0345 - 0.0115 * v - 0.012 * a * a + h, 0.002 + a * 0.042), 4, 3, {"thick": 0.006, "rim": 0.001, "rw": 0.0035, "bl": 1.0})
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
		var a := lerpf(-1.0, 1.0, u)
		return M.arm_point(1.0, lerpf(0.735, 0.872, v), 0.35 + a * 0.62, lerpf(0.035, 0.0195, pow(v, 0.7)) + h), 5, 5, {"thick": 0.006, "rim": 0.0012, "rw": 0.004, "bl": 1.0, "g": 0.5})
	# its brass: a band with a buckle at the wrist, studs round the cuff
	b.paint(Color(0, 0, 0), Mat.P_LEATHER)
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
		return M.arm_point(1.0, lerpf(0.9, 0.93, v), u * TAU + PI, 0.0195 + h), 18, 1, {"thick": 0.006, "rim": 0.0012, "rw": 0.004, "edges": [0, 0, 1, 1], "g": 0.5, "bl": 1.0})
	b.paint(Color(0, 1, 0), Mat.P_GOLD)
	var wp := M.arm_point(1.0, 0.915, 0.5, 0.0225)
	_ring_buckle(b, Q.frame(wp, M.arm_point(1.0, 0.915, 0.5, 0.05) - wp, Vector3(1, 0, 0)), 0.021, 0.0195, 0.0038)
	for i in 9:
		var phi := TAU * i / 9.0 + 0.1
		if absf(wrapf(phi - 0.35, -PI, PI)) < 0.7:
			continue
		var k := 0.5 + 0.5 * cos(phi - 0.4)
		var at := M.arm_point(1.0, 0.744 - 0.024 * k, phi, 0.0325)
		_stud(b, at, M.arm_point(1.0, 0.744 - 0.024 * k, phi, 0.06) - at, 0.0062)
	# ---- the bracer on his right forearm: leather laced on, a tempered steel plate welded down its middle
	b.paint(Color(0, 0, 0), Mat.P_LEATHER)
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
		var phi := PI + 0.35 + u * TAU
		return M.arm_point(-1.0, lerpf(0.69 + 0.02 * (0.5 - 0.5 * cos(phi)), 0.95, v), phi, lerpf(0.0125, 0.0095, v) + h), 20, 4, {"thick": 0.009, "rim": 0.0025, "rw": 0.0065, "edges": [0, 0, 1, 1], "bl": 1.0})
	b.paint(Color.WHITE, Mat.P_STEEL)
	for sg: float in [-1.0, 1.0]:
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _plate_r(u, v, h, sg), 5, 6, {"thick": 0.01, "rim": 0.0022, "rw": 0.0055, "g": 1.0, "bl": 1.0, "rolled": true})
	b.paint(Color.WHITE, Mat.P_BEAD)
	var path := []
	for i in 15:
		path.append(_plate_r(0.0, lerpf(0.02, 0.97, i / 14.0), 0.0005, 1.0))
	Q.tube(b, path, 0.0052, 6, 0.0, true, 0.75, Vector3.UP)
	# (two straps over it, brass keepers)
	for x: float in [0.742, 0.905]:
		b.paint(Color(0, 0, 0), Mat.P_LEATHER)
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
			var phi := PI + 0.35 + u * TAU
			var over := smoothstep(1.3, 1.05, absf(wrapf(phi - 0.35, -PI, PI)))
			return M.arm_point(-1.0, x + 0.02 * (v - 0.5), phi, lerpf(0.0165, 0.0265, over) + h), 20, 1, {"thick": 0.006, "rim": 0.001, "rw": 0.003, "edges": [0, 0, 1, 1], "g": 0.5})
		b.paint(Color(0, 1, 0), Mat.P_GOLD)
		for a: float in [-0.5, 1.2]:
			var at := M.arm_point(-1.0, x, a, 0.0265)
			_stud(b, at, M.arm_point(-1.0, x, a, 0.05) - at, 0.0066)
	# ---- a ring of twisted gold round his right upper arm
	b.paint(Color(1, 0, 0), Mat.P_GOLD)
	for k in 2:
		path = []
		for i in 29:
			var phi := TAU * (i % 28) / 28.0
			var tw := phi * 7.0 + PI * k
			path.append(M.arm_point(-1.0, 0.487 + 0.0052 * cos(tw), phi, 0.0042 + 0.0035 * sin(tw)))
		Q.tube(b, path, 0.0056, 4, 0.0, false)
	return b.commit()


# One half of the plate on his right forearm (sg which side of the weld).
static func _plate_r(u: float, v: float, h: float, sg: float) -> Vector3:
	var half := lerpf(1.02, 0.86, v) + 0.1 * sin(PI * v)
	var x := lerpf(0.708 + 0.03 * u * u, 0.938 - 0.014 * u * u, v)
	return M.arm_point(-1.0, x, 0.35 + sg * u * half, 0.0185 + 0.0045 * (1.0 - u * u) + 0.006 * pow(1.0 - v, 3.0) + h)


static func _stud(b, p: Vector3, n: Vector3, r: float) -> void:
	Q.lathe(b, Q.frame(p, n), [[r, -r * 0.4], [r * 0.94, r * 0.25], [r * 0.6, r * 0.62], [0.0, r * 0.74]], 6)


# ================================================================ how the skirts hang from the bones

static func _skirt_weights(p: Vector3) -> Dictionary:
	var dz := p.z - 0.02
	var a := absf(atan2(p.x, dz))
	var h := smoothstep(1.33, 1.02, p.y)
	var fr := smoothstep(2.05, 1.05, a)
	var sl := smoothstep(-0.22, 0.22, p.x / maxf(Vector2(p.x, dz).length(), 0.001))
	var out := {}
	var base := M.body_weights(p)
	for k in base:
		out[k] = base[k] * (1.0 - h)
	var st: Array = KR.CoatPanels.STANDINS
	out[st[0]] = h * sl * fr + 0.0001
	out[st[1]] = h * (1.0 - sl) * fr + 0.0001
	out[st[2]] = h * sl * (1.0 - fr) + 0.0001
	out[st[3]] = h * (1.0 - sl) * (1.0 - fr) + 0.0001
	return M._top4(out)


static func _both_weights(p: Vector3) -> Dictionary:
	return _skirt_weights(Vector3(p.x * 0.2, p.y, p.z))


# ================================================================ the vest's skirts

static func _round(th: float, y: float, hw: float, hd: float) -> Vector3:
	var c := cos(th)
	var sn := sin(th)
	return Vector3(signf(sn) * pow(absf(sn), 0.9) * hw, y, signf(c) * pow(absf(c), 0.9) * hd - 0.002)


const SKIRT_TOP := 1.345


# A point of the skirts: th round him, v from under the sash down to `hem`.
static func _skirt(th: float, v: float, hem: float, off := 0.0) -> Vector3:
	var a := absf(wrapf(th, -PI, PI))
	var y := lerpf(SKIRT_TOP, hem, v)
	var w := pow(maxf(v, 0.0), 0.9)
	var hw := lerpf(0.2035, 0.395, w)
	var hd := lerpf(0.131, 0.285 + 0.035 * smoothstep(1.8, 2.6, a), w)
	var f := v * (0.019 * sin(th * 9.0 + 0.8) + 0.009 * sin(th * 17.0 + 2.0)) * smoothstep(0.1, 0.5, v)
	return _round(th, y, hw + f + off, hd + f + off)


static func _with_h(at: Callable, u: float, v: float, h: float) -> Vector3:
	var p: Vector3 = at.call(u, v)
	if h != 0.0:
		var du: Vector3 = at.call(u + 0.004, v) - at.call(u - 0.004, v)
		var dv: Vector3 = at.call(u, v + 0.02) - at.call(u, v - 0.02)
		var n := du.cross(dv).normalized()
		p += (n if n.dot(Vector3(p.x, 0.0, p.z)) > 0.0 else -n) * h
	return p


# The back half, split at the middle; the two front quarters, cut away from the sash down.
static func _back_skirt(u: float, v: float) -> Vector3:
	var th := lerpf(1.62, TAU - 1.62, u)
	var mid := (PI - absf(wrapf(th, -PI, PI)))
	var hem := 0.6 + 0.03 * sin(u * PI) + 0.1 * maxf(1.0 - mid / 0.14, 0.0)
	var p := _skirt(th, v, hem)
	p.z += 0.022 * v * g(mid, 0.1)
	return p


static func _front_skirt(u: float, v: float, s: float) -> Vector3:
	var th := lerpf(lerpf(0.3, 0.66, pow(maxf(v, 0.0), 1.3)), 1.78, u)
	var hem := 0.635 - 0.065 * (1.0 - u) * (1.0 - u) + 0.05 * u * u
	var p := _skirt(th, v, hem, 0.011 * smoothstep(0.0, 0.25, v))
	return Vector3(p.x * s, p.y, p.z)


static func _skirts_mesh() -> ArrayMesh:
	var b := K.Bag.new()
	b.use(_skirt_weights)
	b.paint(Color.WHITE, Mat.P_CLOTH)
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _with_h(_back_skirt, u, v, h), 34, 8, {"thick": 0.009, "rim": 0.0036, "rw": 0.0085, "edges": [1, 1, 0, 1], "g": 0.5})
	for s: float in [-1.0, 1.0]:
		var at := func(u: float, v: float) -> Vector3: return _front_skirt(u, v, s)
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _with_h(at, u, v, h), 16, 8, {"thick": 0.009, "rim": 0.0036, "rw": 0.0085, "edges": [1, 1, 0, 1], "g": 0.5})
	# ---- the forge apron on his right hip: thick scarred hide, a turned-down top riveted over the belt
	b.paint(Color.WHITE, Mat.P_LEATHER)
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _with_h(_apron, u, v, h), 9, 7, {"thick": 0.01, "rim": 0.0028, "rw": 0.0075, "edges": [1, 1, 0, 1], "g": 1.0, "bl": 1.0})
	b.paint(Color(0, 1, 0), Mat.P_GOLD)
	for q: Array in [[0.1, 0.1], [0.37, 0.1], [0.63, 0.1], [0.9, 0.1], [0.07, 0.86], [0.93, 0.86]]:
		var p := _with_h(_apron, q[0], q[1], 0.002)
		_stud(b, p, _with_h(_apron, q[0], q[1], 0.03) - p, 0.0082)
	return b.commit()


static func _apron(u: float, v: float) -> Vector3:
	var a := (u - 0.5) * 2.0
	var th := -lerpf(0.55 + 0.02 * v, 1.3 - 0.03 * v, u)
	var y := lerpf(1.315, 0.87 + 0.05 * pow(absf(a), 5.0), v)
	var t := (SKIRT_TOP - y) / (SKIRT_TOP - 0.62)
	var p := _skirt(th, t, 0.62, 0.0)
	var n := Vector3(p.x / 0.39, 0.0, p.z / 0.29).normalized()
	return p + n * (0.027 + 0.012 * v + 0.004 * sin(u * 7.0 + 1.0) * v)


# ================================================================ the sash, its knot and ends, the belt

static func _sash_d(v: float, th: float) -> float:
	return 0.0245 + 0.0155 * pow(maxf(sin(PI * v), 0.0), 0.8) + 0.0026 * sin(v * 19.0 + 1.3 * sin(th * 2.0 + 0.7)) * sin(PI * v)


static func _sash(u: float, v: float, h: float) -> Vector3:
	var th := PI + u * TAU
	var y := lerpf(1.442, 1.283, v) + 0.006 * sin(th * 2.0 + 1.0) - 0.008 * cos(th)
	return M.torso_th(y, th, _sash_d(v, th) + h, 1.0)


static func _belt(u: float, v: float, h: float) -> Vector3:
	var th := PI + u * TAU
	var y := 1.351 - 0.008 * cos(th) + 0.034 * (0.5 - v) - 0.012 * sin(th)
	return M.torso_th(y, th, 0.0425 + h, 1.0)


# One of the sash's ends: x0 where it starts, lean how far out it swings, `len` how long.
static func _end(u: float, v: float, h: float, x0: float, lean: float, hw: float, len: float, z: float) -> Vector3:
	var a := (u - 0.5) * 2.0
	var y := 1.325 - len * v - 0.016 * a * v
	var w := hw * lerpf(0.5, 1.0, smoothstep(0.0, 0.35, v)) * (1.0 + 0.16 * smoothstep(0.8, 1.0, v))
	var x := x0 + lean * v + a * w + 0.008 * sin(v * 7.0 + 1.0) * v
	var zz := lerpf(0.168, 0.232, smoothstep(0.0, 0.7, v)) + z + 0.0065 * sin(a * 5.0 + 0.6) * smoothstep(0.02, 0.3, v) - 0.55 * x * x
	return Vector3(x, y, zz + h)


static func _sash_mesh() -> ArrayMesh:
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color.WHITE, Mat.P_SASH)
	Q.plate(b, _sash, 28, 6, {"thick": 0.014, "rim": 0.002, "rw": 0.0055, "edges": [0, 0, 1, 1]})
	# the ends, then the knot over them
	b.use(_both_weights)
	for e: Array in [[0.1, -0.005, 0.042, 0.45, -0.006], [0.07, -0.062, 0.05, 0.56, 0.008]]:
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _end(u, v, h, e[0], e[1], e[2], e[3], e[4]), 7, 10, {"thick": 0.005, "rim": 0.0012, "rw": 0.0032, "edges": [1, 1, 0, 1], "g": 1.0})
	b.use(M.rule())
	b.paint(Color(0, 0, 0), Mat.P_SASH)
	var kc := M.torso_th(1.318, 0.44, 0.05, 1.0)
	for q: Array in [[Vector3(0.0, 0.0, 0.006), Vector3(0.023, 0.03, 0.021), 0.5], [Vector3(-0.03, 0.006, -0.004), Vector3(0.028, 0.02, 0.015), -0.35], [Vector3(0.031, 0.004, -0.006), Vector3(0.026, 0.021, 0.015), 0.3]]:
		var c: Vector3 = kc + (q[0] as Vector3)
		var r: Vector3 = q[1]
		var turn := Basis(Vector3(0, 0, 1), q[2])
		b.group()
		var from: int = b.v.size()
		b.blob(c, 6, 9, func(d: Vector3) -> Vector3: return turn * (d * r * (1.0 + 0.06 * sin(d.y * 9.0 + d.x * 4.0))))
		for i in range(from, b.v.size()):      # (metres, as the silk's folds are drawn by)
			b.uv[i] = Vector2((b.v[i] as Vector3).y, (b.v[i] as Vector3).x * 0.9) + Vector2(0.0, 0.3)
	# ---- the belt and its buckle: a round brass plate, a flame of gold on it
	b.paint(Color.WHITE, Mat.P_LEATHER)
	Q.plate(b, _belt, 26, 1, {"thick": 0.009, "rim": 0.0016, "rw": 0.0045, "edges": [0, 0, 1, 1], "bl": 1.0})
	b.use(["hips", "spine"])
	var bp := M.torso_th(1.343, 0.0, 0.046, 1.0)
	var D := Q.frame(bp, Vector3(0.0, 0.05, 1.0))
	b.paint(Color(0, 1, 0), Mat.P_GOLD)
	Q.lathe(b, D, [[0.0405, -0.012], [0.0415, 0.003], [0.038, 0.0078], [0.0335, 0.0074], [0.031, 0.0042], [0.0, 0.0052]], 18)
	b.paint(Color(1, 0, 0), Mat.P_GOLD)
	for i in 8:
		var a := TAU * i / 8.0
		_stud(b, D * Vector3(cos(a) * 0.0362, sin(a) * 0.0362, 0.0068), D.basis.z, 0.0028)
	b.group()
	var rows := []
	for q: Array in [[1.0, 0.0035], [0.9, 0.0085], [0.55, 0.0115], [0.02, 0.0122]]:
		var row := []
		for j in 19:
			var o := _flame_out(TAU * (j % 18) / 18.0, 0.0145 * float(q[0]))
			row.append(D * Vector3(o.x, o.y - 0.003, q[1]))
		rows.append(row)
	Q.sheet(b, rows, [], [], [], D.basis.z)
	# ---- a coil of welding wire hung on the belt behind the apron
	b.use(["hips"])
	var hk := M.torso_th(1.335, -1.72, 0.056, 1.0)
	var wc := hk + Vector3(-0.006, -0.088, 0.0)
	b.paint(Color(0, 1, 0), Mat.P_GOLD)
	for k in 2:
		var path := []
		var r := 0.056 - 0.004 * k
		for i in 17:
			var a := TAU * (i % 16) / 16.0
			path.append(wc + Vector3(-0.0075 * (k - 0.5) + 0.006 * sin(a * 2.0 + k), cos(a) * r, sin(a) * r + 0.002 * k))
		Q.tube(b, path, 0.0052, 5, 0.0, false)
	b.paint(Color(0, 0, 0), Mat.P_LEATHER)
	Q.tube(b, [hk + Vector3(0.008, 0.01, 0), hk + Vector3(-0.014, -0.01, 0.0), wc + Vector3(-0.012, 0.05, 0.0), wc + Vector3(0.008, 0.042, 0.0), hk + Vector3(0.008, -0.012, 0)], 0.0058, 5, 0.0, true, 1.0, Vector3(0, 0, 1))
	return b.commit()


# ================================================================ the trousers and boots

const BOOT_TOP := 0.405
# how wide each leg blouses out round its middle, by height
const FULL := [[0.37, 0.068], [0.4, 0.074], [0.425, 0.094], [0.455, 0.1145], [0.5, 0.129], [0.56, 0.1365], [0.64, 0.1395], [0.74, 0.1395], [0.84, 0.132], [0.92, 0.1165], [1.0, 0.1], [1.08, 0.093], [1.16, 0.088]]


static func _leg_pt(side: float, y: float, a: float) -> Vector3:
	var c: Vector3 = M.leg_center(side, y)
	var p0: Vector3 = M.leg_point(side, y, a, 0.009)
	var off := Vector3(p0.x - c.x, 0.0, p0.z - c.z)
	var r0 := off.length()
	var dir := off / maxf(r0, 1e-6)
	var r := K.curve(FULL, y)
	# (fuller outside and behind; folds drawn up from the gathers over the boot)
	r *= 1.0 + (0.07 * sin(a) + 0.05 * smoothstep(0.2, -1.0, cos(a))) * smoothstep(1.02, 0.84, y)
	var gath := smoothstep(0.6, 0.45, y)
	r += 0.011 * gath * sin(a * 9.0 + 1.4 * sin(y * 11.0 + side) + side) * smoothstep(0.385, 0.43, y)
	r += 0.005 * sin(y * 34.0 + 2.2 * sin(a + side)) * g(y - 0.52, 0.09)
	var p := Vector3(c.x, y, c.z) + dir * maxf(r, r0)
	# (the two legs never cross at the middle)
	var mid := p.x * side
	p.x = side * (0.0035 + _soft(mid - 0.0035, 0.012))
	return p


# The long folds, let down from the waistband and running on into the legs: 0 in a valley, 1 on a ridge.
static func _fold(y: float, a: float) -> float:
	var big := 0.62 + 0.38 * sin(a * 2.7 + 1.3 + y * 2.0)        # (no two alike)
	return 0.5 + (pow(0.5 + 0.5 * sin(a * 7.0 + 1.5 * sin(a * 1.9 + 0.5) + 0.9 * sin(y * 3.4 + 0.6)), 1.2) - 0.5) * big


# A point of the trousers: each half is one cloth from the waistband to the boot. `a` runs round it from the front middle seam (-SEAM)
# past his side to the seam behind (PI + SEAM), and on along the inside of the leg. Over the crotch both halves end at x 0.
const SEAM := 0.7
const CROTCH := 0.836


static func _cloth_pt(side: float, y: float, a: float) -> Vector3:
	var near := clampf(minf(a + SEAM, PI + SEAM - a), 0.0, 9.0)       # how far round from a seam (0 all along the inside)
	var p := _leg_pt(side, y, a)
	p.x *= 1.0 - smoothstep(0.745, CROTCH, y) * smoothstep(1.0, 0.0, near)
	var k := smoothstep(0.79, 0.975, y)
	var d := 0.0125 + 0.0095 * g(y - 1.08, 0.13)
	if k > 0.0:
		# (his hips as they are over the thighs, let straight down: the cloth does not follow him in between them)
		var q: Vector3
		if near > 0.0:
			q = M.torso_th(maxf(y, 1.04), (a + SEAM) / (PI + 2.0 * SEAM) * PI, d, 1.0)
			# (it widens on its way down, so the legs grow out of it with no step)
			q.x = absf(q.x) * side * smoothstep(0.0, 0.05, near) * (1.0 + 0.17 * smoothstep(1.3, 0.95, y))
			# (off the fold of his hips, where another set's shirt tucked in there would show when he lifts a knee)
			q.z += signf(cos(a)) * 0.024 * g(y - 1.04, 0.11) * smoothstep(0.1, 0.7, absf(cos(a)))
			q.z *= 1.0 + 0.07 * smoothstep(1.28, 0.95, y) * smoothstep(0.1, 1.0, near)
		else:
			var f := clampf((a - PI - SEAM) / (PI - 2.0 * SEAM), 0.0, 1.0) if a > 0.0 else 1.0
			q = Vector3(0, y, lerpf(M.torso_th(maxf(y, 1.04), PI, d, 1.0).z, M.torso_th(maxf(y, 1.04), 0.0, d, 1.0).z, f))
		p = p.lerp(Vector3(q.x, y, q.z), k)
	var deep := 0.0135 * smoothstep(1.362, 1.22, y) * smoothstep(0.47, 0.62, y) * smoothstep(0.0, 0.5, near)
	var c := Vector3(M.leg_center(side, y).x * (1.0 - 0.75 * k), y, 0.0)
	var out := Vector3(p.x - c.x, 0.0, p.z - c.z).normalized()
	return p + out * deep * _fold(y, a)


# The thighs carry the cloth; at the middle both do, by halves, down to a little under the crotch.
static func _cloth_weights(side: float, p: Vector3) -> Dictionary:
	var own := Vector3(side * maxf(p.x * side, 0.05), p.y, p.z)
	return M.body_weights(own.lerp(p, smoothstep(0.7, CROTCH - 0.01, p.y)))


# x kept over 0, easing in over k.
static func _soft(x: float, k: float) -> float:
	return x if x > k else k * exp(minf(x / k - 1.0, 0.0))


static func _legs_mesh() -> ArrayMesh:
	var b = _bag()
	# the waistband's drawstring and a narrow belt (seen under another set's short top)
	b.paint(Color(0, 0, 0), Mat.P_LEATHER)
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
		var th := PI + u * TAU
		return M.torso_th(1.388 - 0.03 * v, th, 0.0145 + h, 1.0), 30, 1, {"thick": 0.007, "rim": 0.0012, "rw": 0.004, "edges": [0, 0, 1, 1], "bl": 1.0})
	b.paint(Color(0, 1, 0), Mat.P_GOLD)
	var bp := M.torso_th(1.373, 0.0, 0.0165, 1.0)
	_ring_buckle(b, Q.frame(bp, Vector3(0, 0, 1)), 0.021, 0.0185, 0.0034)
	b.group()
	var cloth: int = b.cur_grp          # (both halves: no crease down the seam)
	for s: float in [-1.0, 1.0]:
		b.cur_grp = cloth
		b.use(func(p: Vector3) -> Dictionary: return _cloth_weights(s, p))
		b.paint(Color.WHITE, Mat.P_TROUSER)
		# round the outside from seam to seam, then the inside of the leg (over the crotch there is none)
		_cloth(b, s, [1.395, 1.355, 1.3, 1.235, 1.17, 1.11, 1.065, 1.025, 0.985, 0.94, 0.895, CROTCH + 0.022, CROTCH, 0.795, 0.735, 0.67, 0.61, 0.565, 0.53, 0.505, 0.482, 0.46, 0.442, 0.424, 0.408, 0.39], -SEAM, PI + SEAM, 28)
		_cloth(b, s, [0.94, 0.895, CROTCH + 0.022, CROTCH, 0.795, 0.735, 0.67, 0.61, 0.565, 0.53, 0.505, 0.482, 0.46, 0.442, 0.424, 0.408, 0.39], PI + SEAM, TAU - SEAM, 6)
		b.group()
		b.use(M.rule())
		_boot(b, s)
	return b.commit()


static func _cloth(b, s: float, ys: Array, a0: float, a1: float, n: int) -> void:
	var rows := []
	var uvs := []
	var uv2s := []
	var cols := []
	for y: float in ys:
		var row := []
		var ur := []
		var u2 := []
		var cr := []
		for j in n + 1:
			var a := lerpf(a0, a1, float(j) / n)
			if n > 10:      # (closer together at the seams, where one leg's pull turns into the other's)
				var m := mini(j, n - j)
				a = lerpf(a0 + 0.46, a1 - 0.46, (j - 4.0) / (n - 8.0)) if m > 4 else (a0 + [0.0, 0.09, 0.19, 0.31, 0.46][m] if j < n - j else a1 - [0.0, 0.09, 0.19, 0.31, 0.46][m])
			row.append(_cloth_pt(s, y, a))
			ur.append(Vector2(a / TAU, y))
			u2.append(Vector2(y, s))
			cr.append(Color(lerpf(0.72, _fold(y, a), smoothstep(1.362, 1.25, y) * smoothstep(0.47, 0.62, y)), 0, 0))
		rows.append(row)
		uvs.append(ur)
		uv2s.append(u2)
		cols.append(cr)
	Q.sheet(b, rows, uvs, uv2s, cols, Vector3(s if n > 10 else -s, 0, 0))


static func _foot_ring(path: Array, fr: Array, i: int, n: int, fat: float, t_of: Callable) -> Array:
	var t: float = t_of.call(i)
	var w := 0.0515 + 0.0085 * sin(PI * clampf(t * 1.2 - 0.08, 0.0, 1.0)) - 0.032 * smoothstep(0.74, 1.0, t) + fat
	var h := lerpf(0.078, 0.03, smoothstep(0.22, 0.88, t)) * lerpf(0.74, 1.0, sqrt(smoothstep(0.0, 0.14, t))) + fat
	h *= 1.0 - 0.45 * smoothstep(0.88, 1.0, t)
	var ends := lerpf(0.6, 1.0, sqrt(smoothstep(0.0, 0.16, t)))
	var ring := []
	for j in n:
		var a := TAU * j / (n - 1.0) if j < n - 1 else 0.0
		var yy := sin(a) * h
		var xx := cos(a) * w * ends
		if yy < 0.0:
			yy = maxf(yy, -((path[i] as Vector3).y - 0.014 - 0.5 * fat - 0.03 * smoothstep(0.82, 1.0, t)))
		ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * xx + (fr[i][1] as Vector3) * yy)
	return ring


static func _boot(b, s: float) -> void:
	# ---- the shaft: soft leather, slumping into folds at the ankle; a cuff turned down over it, edged in brass
	b.paint(Color(0, 0, 1), Mat.P_BOOT)
	var rows := []
	for y: float in [0.375, 0.33, 0.285, 0.26, 0.235, 0.21, 0.187, 0.165, 0.145, 0.12, 0.085]:
		var row := []
		for j in 17:
			var a := TAU * (j % 16) / 16.0
			var d := 0.0145 + 0.004 * sin(y * 150.0 + 1.5 * sin(a * 2.0 + s)) * smoothstep(0.12, 0.16, y) * smoothstep(0.31, 0.25, y) + 0.008 * smoothstep(0.17, 0.1, y)
			row.append(M.leg_point(s, y, a, d))
		rows.append(row)
	b.group()
	Q.sheet(b, rows, [], [], [], (rows[2][8] as Vector3) - M.leg_center(s, 0.285))
	b.paint(Color.WHITE, Mat.P_LEATHER)
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
		var a := PI + u * TAU
		var low := 0.345 - 0.022 * pow(0.5 + 0.5 * cos(a), 2.0)
		return M.leg_point(s, lerpf(0.428, low, v), a, 0.0195 + 0.009 * v + h), 16, 1, {"thick": 0.01, "rim": 0.0022, "rw": 0.006, "edges": [0, 0, 1, 1], "bl": 1.0})
	# (a strap with a brass buckle at the ankle)
	b.paint(Color.WHITE, Mat.P_LEATHER)
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
		var a := PI + u * TAU
		return M.leg_point(s, lerpf(0.184, 0.158, v) - 0.014 * cos(a), a, 0.0215 + h), 14, 1, {"thick": 0.007, "rim": 0.0012, "rw": 0.0035, "edges": [0, 0, 1, 1], "g": 0.5, "bl": 1.0})
	b.paint(Color(0, 1, 0), Mat.P_GOLD)
	var at := M.leg_point(s, 0.168, 0.95, 0.0245)
	_ring_buckle(b, Q.frame(at, M.leg_point(s, 0.168, 0.95, 0.05) - at, Vector3(0, 1, 0)), 0.0165, 0.0185, 0.0034)
	# ---- the foot, its toe turned up a little under a cap of brass
	var x := M.HIP_X * s
	var n := 14
	var path: Array = K.spline([Vector3(x, 0.066, -0.118), Vector3(x, 0.074, -0.05), Vector3(x, 0.062, 0.05), Vector3(x + 0.004 * s, 0.049, 0.14), Vector3(x + 0.006 * s, 0.047, 0.2), Vector3(x + 0.006 * s, 0.062, 0.245)], n - 1)
	var fr: Array = K.frames(path, Vector3.UP)
	var t_of := func(i: int) -> float: return float(i) / (n - 1)
	b.paint(Color(1, 0, 0), Mat.P_BOOT)
	rows = []
	for i in 11:      # (on from there is the brass cap)
		rows.append(_foot_ring(path, fr, i, 15, 0.0, t_of))
	b.group()
	Q.sheet(b, rows, [], [], [], (rows[5][7] as Vector3) - (path[5] as Vector3))
	_close(b, rows[0], Vector3(0, 0, -1))
	b.paint(Color(0, 1, 0), Mat.P_GOLD)
	var cap := []
	for i in range(9, n):
		cap.append(_foot_ring(path, fr, i, 15, 0.0005 if i == 9 else 0.0042, t_of))
	cap.insert(1, _foot_ring(path, fr, 9, 15, 0.0048, t_of))
	# (past the toe under it, and rounded off)
	for k in 2:
		var c := Vector3.ZERO
		for p: Vector3 in cap[-1]:
			c += p / cap[-1].size()
		var more := []
		for p: Vector3 in cap[-1]:
			more.append(c + (p - c) * [0.92, 0.62][k] + Vector3(0, 0.001, [0.0055, 0.0045][k]))
		cap.append(more)
	b.group()
	Q.sheet(b, cap, [], [], [], (cap[4][7] as Vector3) - (cap[4][0] as Vector3))
	_close(b, cap[-1], Vector3(0, 0.5, 1))
	for a: float in [0.55, 1.57, 2.6]:
		var ring := _foot_ring(path, fr, 10, 15, 0.0042, t_of)
		var p: Vector3 = ring[int(round(a / TAU * 14.0))]
		_stud(b, p, p - (path[10] as Vector3), 0.0045)
	# ---- the sole
	b.paint(Color(0, 1, 0), Mat.P_BOOT)
	rows = []
	for k: Array in [[-0.022, 0.0235], [0.0, 0.021], [0.0035, 0.015], [0.0015, 0.001]]:
		var row := []
		for j in 23:
			var a := TAU * (j % 22) / 22.0
			var z := 0.05 + cos(a) * (0.176 + float(k[0]))
			var t := (z + 0.126) / 0.352
			var w := (0.0485 + 0.011 * sin(PI * clampf(t * 1.2 - 0.08, 0.0, 1.0)) - 0.014 * smoothstep(0.78, 1.0, t)) * pow(absf(sin(a)), 0.62) * signf(sin(a))
			row.append(Vector3(x + 0.004 * s * t + w + float(k[0]) * signf(w), float(k[1]) + 0.012 * smoothstep(0.84, 1.0, t), z))
		rows.append(row)
	b.group()
	Q.sheet(b, rows, [], [], [], Vector3(0, 0, -1))


# A fan over the end of a ring of points.
static func _close(b, ring: Array, out: Vector3) -> void:
	var c := Vector3.ZERO
	for p: Vector3 in ring:
		c += p / ring.size()
	var m: int = b.add(c)
	var base: int = b.v.size()
	for p: Vector3 in ring:
		b.add(p)
	for j in ring.size() - 1:
		b.tri(m, base + j, base + j + 1, out)
