# The Disco Angel (Dec 22, RL #4, one of six new angels; an ORIGINAL design after a mood picture of Ted's): the coolest
# man in heaven, dressed for the last dance.
#   - his head (disco_angel_head.gd): a big soft round afro, white-framed shades, a neat goatee, a half-smile;
#   - a tailored white jumpsuit on the tall men's figure (tall_figure_m.gd, M): open to mid chest, a wide pointed collar
#     lying over big gold sequin lapels, a gold zip below them to a gold sequin belt with a square white-and-gold
#     buckle, close sleeves with folds at the elbow into broad gold sequin cuffs;
#   - trousers close to the knee that fall away into wide flares, a gold sequin inset let into the outside of each;
#   - chunky gold platform boots (the platform is built up inside the figure's own foot height: the soles stand on the
#     ground);
#   - a fine gold chain with a plain sunburst medallion on his chest;
#   - wings of gold sequin feathers (disco_angel_wings.gd) and a mirror ball in a gold ring for a halo
#     (disco_angel_halo.gd).
# The jumpsuit's top is one cloth with the figure: the torso and arms are the figure's surface pushed out by cloth_h()
# (its ease and its folds; nothing in the open V), normals turned by its slope, so there is never skin a hair under it
# to come through. The lapels, collar, buckle and chain are laid on that finished surface by rays (_front, _around).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose); one shader paints all of it.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")
const H = preload("res://scripts/tall/disco_angel_head.gd")
const W = preload("res://scripts/tall/disco_angel_wings.gd")
const HALO = preload("res://scripts/tall/disco_angel_halo.gd")

const NAME := "DiscoAngel"
const LABEL := "Disco Angel"
const ROLE := "angel"
const CROWN := "mirror_ball_halo"
const CROWN_LABEL := "Mirror-ball halo"
const PALETTE := {
	"skin": "#a88067",
	"white": "#dbd8d2", "white_shade": "#868a9b", "enamel": "#f2f3f6", "sole": "#c98f28", "under": "#26262b",
}

# Part ids (CUSTOM0.w). Sequin parts carry metres on the cloth in UV.
const P_SKIN := 0.0
const P_CLOTH := 1.0       # COLOR.r how high the fold stands; COLOR.a 1 the torso, 0.6 an arm, 0.3 the collar (UV.y 0 fold .. 1 edge)
const P_LEG := 2.0         # COLOR.r the fold; UV2.x the inset's half width there, UV.x round from the front (0.25 the outside)
const P_SEQUIN := 3.0      # COLOR.r a light of its own (shade), COLOR.g 1 the bound edge
const P_GOLD := 4.0
const P_ENAMEL := 5.0
const P_BOOT := 6.0        # COLOR.a 1 the upper, 0.5 the platform

static var _cache := {}


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			H.add(sk, role, {"skin": skin_hex} if skin_hex != "" else {})
		"upper":
			M.use_bones(1.0, BARE_X)
			K.put(sk, "DiscoAngel_Body", _body_mesh(), material(skin, false))
			K.put(sk, "DiscoAngel_Trims", _trims_mesh(), material(skin, true))
			M.use_bones(0.0)
		"lower":
			K.put(sk, "DiscoAngel_Legs", _legs_mesh(), material(skin, true))


static func hull() -> PackedVector3Array:
	return H.hull()


# How much further back than his hull says a disc behind the head has to stand (Characters.tilt_crown), in meters: the fuzz
# of his afro.
static func crown_behind() -> float:
	return 0.015


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HALO.crown(hull_pts)


static func wings(skin := "") -> Node3D:
	return W.wings(skin)


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# ================================================================ the jumpsuit's cloth

const V_BOT := 1.592          # the bottom of the open V (the breastbone, under the pectorals' fullest)
const V_TOP := 1.862          # where it meets the collar
const BARE_X := 0.1           # how far out it bares his collarbones (M.use_bones)
const BELT_Y := 1.352
const CUFF_X := 0.905


# The V's half width at height y (SHADER has the same line).
static func v_x(y: float) -> float:
	var t := clampf((y - V_BOT) / (V_TOP - V_BOT), 0.0, 1.2)
	return 0.074 * pow(t, 0.86)


# How far inside the opening p is (> 0: bare skin): the V and the neck inside the collar.
static func open_d(p: Vector3) -> float:
	var d := -1.0
	if p.z > 0.0 and p.y > V_BOT - 0.02:
		d = (v_x(p.y) - absf(p.x)) * 0.94 if p.y > V_BOT else -Vector2(p.x, p.y - V_BOT).length()
	if p.y > 1.83:
		# (all of him inside the collar: its leaf lies over the edge; behind, only up in the band)
		d = maxf(d, minf(0.13 - Vector2(p.x, (p.z - M.neck_zc(p.y)) / 1.05).length(), p.y - lerpf(1.884, 1.89, smoothstep(0.03, -0.04, p.z))))
	return d


# The jacket and sleeves are tailored, not painted on: the cloth hangs in straight lines from where he is fullest, so
# the hollows under his chest, round his ribs and along his arms are bridged. Radii of that hang, by height and angle
# for the body (from HANG_C), by reach and angle for a sleeve (from the arm's middle).
const HANG_C := Vector2(0.0, -0.006)
const HANG_Y0 := 1.385        # tucked in over the belt ...
const HANG_Y1 := 1.66         # ... falling from the chest's (and the shoulder blades') fullest
const HANG_TOP := 1.82
const HANG_NY := 40
const HANG_NA := 64
const SLV_X0 := 0.32
const SLV_NX := 40
const SLV_NA := 24


static func _blur(row: PackedFloat32Array, reach: int) -> PackedFloat32Array:
	var n := row.size()
	var out := PackedFloat32Array()
	for i in n:
		var s := 0.0
		var w := 0.0
		for k in range(-reach, reach + 1):
			var q := 1.0 - absf(k) / (reach + 1.0)
			s += row[posmod(i + k, n)] * q
			w += q
		out.append(s / w)
	return out


static func _hang() -> Array:
	if _cache.has("hang"):
		return _cache["hang"]
	var body := []
	for i in HANG_NY + 1:
		var y := lerpf(HANG_Y0, HANG_TOP, float(i) / HANG_NY)
		var pol := []
		for j in 96:
			var p := M.torso_point(y, PI * 0.5 - TAU * j / 96.0, 1.0)
			pol.append(Vector2(fposmod(atan2(p.x - HANG_C.x, p.z - HANG_C.y), TAU), Vector2(p.x - HANG_C.x, p.z - HANG_C.y).length()))
		pol.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var row := PackedFloat32Array()
		var k := 0
		for a in HANG_NA:
			var th := TAU * a / HANG_NA
			while k < pol.size() and pol[k].x < th:
				k += 1
			var lo: Vector2 = pol[k - 1] if k > 0 else pol[-1] - Vector2(TAU, 0)
			var hi: Vector2 = pol[k] if k < pol.size() else pol[0] + Vector2(TAU, 0)
			row.append(lerpf(lo.y, hi.y, clampf((th - lo.x) / maxf(hi.x - lo.x, 1e-6), 0.0, 1.0)))
		# (across the spine, the breastbone and the muscles' edges the cloth goes straight)
		var soft := _blur(row, 5)
		for a in HANG_NA:
			soft[a] = maxf(row[a], soft[a])
		body.append(_blur(soft, 2))
	var i1 := roundi((HANG_Y1 - HANG_Y0) / (HANG_TOP - HANG_Y0) * HANG_NY)
	for i in range(1, i1):
		for a in HANG_NA:
			body[i][a] = maxf(body[i][a], lerpf(body[0][a], body[i1][a], float(i) / i1))
	_cache["hang"] = body
	return body


static func _sleeve() -> Array:
	if _cache.has("sleeve"):
		return _cache["sleeve"]
	var tab := []
	for i in SLV_NX + 1:
		var x := lerpf(SLV_X0, CUFF_X, float(i) / SLV_NX)
		var c := M.arm_center(1.0, x)
		var row := PackedFloat32Array()
		for a in SLV_NA:
			var p := M.arm_point(1.0, x, TAU * a / SLV_NA)
			row.append(Vector2(p.y - c.y, p.z - c.z).length())
		tab.append(_blur(row, 3))
	# each line along the arm pulled straight over its hollows (the upper hull)
	for a in SLV_NA:
		var keep := [0]
		for i in range(1, SLV_NX + 1):
			while keep.size() > 1:
				var p: int = keep[-2]
				var q: int = keep[-1]
				if (tab[q][a] - tab[p][a]) * (i - p) <= (tab[i][a] - tab[p][a]) * (q - p):
					keep.pop_back()
				else:
					break
			keep.append(i)
		for s in keep.size() - 1:
			for i in range(int(keep[s]) + 1, int(keep[s + 1])):
				tab[i][a] = lerpf(tab[keep[s]][a], tab[keep[s + 1]][a], float(i - keep[s]) / (keep[s + 1] - keep[s]))
	_cache["sleeve"] = tab
	return tab


static func _look(tab: Array, u: float, turn: float) -> float:
	var n: int = tab[0].size()
	var fu := clampf(u, 0.0, 1.0) * (tab.size() - 1)
	var i := mini(int(fu), tab.size() - 2)
	var fa := fposmod(turn, 1.0) * n
	var a := int(fa) % n
	var a2 := (a + 1) % n
	var ta := fa - floorf(fa)
	return lerpf(lerpf(tab[i][a], tab[i][a2], ta), lerpf(tab[i + 1][a], tab[i + 1][a2], ta), fu - i)


# [how far the cloth stands off him at p, how high its fold stands there (0 a hollow .. 1 a ridge)]
static func cloth_h(p: Vector3, cut := true) -> Vector2:
	var ax := absf(p.x)
	var arm := smoothstep(0.27, 0.37, ax)
	var h := 0.0
	var f := 0.0
	if arm < 1.0 and p.y > 1.33:
		var th := atan2(p.x - HANG_C.x, p.z - HANG_C.y)
		var at := absf(th)
		var sd := signf(p.x)
		var ease := 0.0066
		var hang := 0.0
		if p.y > HANG_Y0 and p.y < HANG_TOP:
			hang = _look(_hang(), (p.y - HANG_Y0) / (HANG_TOP - HANG_Y0), th / TAU) - Vector2(p.x - HANG_C.x, p.z - HANG_C.y).length()
			hang = maxf(hang, 0.0) * smoothstep(HANG_TOP, 1.74, p.y) * smoothstep(0.31, 0.23, ax)
		# bloused a little over the belt
		ease += 0.0095 * g(p.y - 1.432, 0.034)
		# folds: a few soft tucks rising out of the belt; two long drags from the side of the waist up to the lapels;
		# behind, a long soft fold either side of the spine
		var fo := 0.0042 * g(p.y - 1.425, 0.04) * sin(at * 6.0 + 1.3 * sin(at * 2.0) + sd * 0.5) * smoothstep(0.02, 0.35, at) * smoothstep(3.1, 2.7, at)
		var dr := (p.y - 1.5) - 0.16 * (1.5 - at) + 0.01 * sd
		fo += 0.0042 * g(dr, 0.075) * smoothstep(1.9, 1.35, at) * smoothstep(0.55, 0.95, at) * sin(dr / 0.074 * PI + sd * 0.4)
		if at > 1.6:
			fo += 0.0022 * smoothstep(1.4, 1.46, p.y) * smoothstep(1.7, 1.56, p.y) * smoothstep(1.7, 2.1, at) * cos(at * 7.0)
		var on := smoothstep(1.336, 1.384, p.y)
		h += (1.0 - arm) * on * (ease + hang + fo)
		f += (1.0 - arm) * on * fo
	if arm > 0.0:
		var c := M.arm_center(signf(p.x), ax)
		var phi := atan2(p.z - c.z, p.y - c.y)
		var ease := 0.0062 + 0.0035 * smoothstep(0.36, 0.5, ax)
		var hang := 0.0
		if ax < CUFF_X + 0.02:
			hang = _look(_sleeve(), (ax - SLV_X0) / (CUFF_X - SLV_X0), phi / TAU) - Vector2(p.y - c.y, p.z - c.z).length()
			hang = maxf(hang, 0.0) * smoothstep(0.325, 0.39, ax)
		# folds: three drawn round the inside of the elbow, a long one down the back of the arm; the cloth settling on
		# the cuff in two soft rings, drawn in under it
		var ex := ax - M.ELBOW_X
		var crook := smoothstep(-0.5, 0.9, sin(phi))
		var fo := 0.0062 * crook * g(ex, 0.075) * sin(ex / 0.062 * TAU + 1.2 * cos(phi))
		fo += 0.0032 * smoothstep(0.4, -0.7, cos(phi)) * g(ax - 0.47, 0.085) * sin(phi * 2.0 + ax * 30.0)
		fo += 0.0044 * g(ax - (CUFF_X - 0.048), 0.036) * sin((ax - CUFF_X) / 0.05 * TAU + 0.9 * sin(phi + 0.6))
		h += arm * ((ease + hang) * lerpf(1.0, 0.45, smoothstep(CUFF_X - 0.022, CUFF_X + 0.004, ax)) + fo)
		f += arm * fo
	if cut:
		h *= 1.0 - smoothstep(-0.006, 0.0015, open_d(p))
	return Vector2(maxf(h, 0.0), clampf(0.5 + f / 0.0105, 0.0, 1.0))


# Where his dark hips (under the jacket's hem) are drawn in to, so no stride brings them through the trousers: a raised
# thigh shears the middle of the crotch into a steep fold and closes the groin's crease, and there anything lying close
# under the cloth comes out through it. Another set's legs start inside him at M.LEG_TOP, so above that he keeps his size.
static func _tuck(p: Vector3) -> Vector3:
	var ax := absf(p.x)
	var mid := smoothstep(0.1, 0.045, ax)
	var low := smoothstep(1.17, 1.08, p.y)
	var fore := 0.05 * maxf(mid * low, (1.0 - mid) * smoothstep(1.17, 1.11, p.y))
	var aft := 0.024 * low * smoothstep(0.14, 0.09, ax)
	var q := p
	q.z -= lerpf(-aft, fore, smoothstep(-0.07, 0.07, p.z))
	q.y += 0.03 * mid * smoothstep(1.05, 0.97, p.y)       # (and its underside up, off the arch between the legs)
	return q


# The finished figure mesh with its cloth pushed out by cloth_h (vertices of P_CLOTH), its normals turned to match.
static func _dress(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cu: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var e := 0.0016
	for i in v.size():
		if absf(cu[i * 4 + 3] - P_CLOTH) > 0.1:
			continue
		var p := v[i]
		var n := nr[i]
		if p.y < 1.33:
			v[i] = _tuck(p)
			continue
		var a := cloth_h(p)
		var gx := Vector3(cloth_h(p + Vector3(e, 0, 0), false).x - cloth_h(p - Vector3(e, 0, 0), false).x,
				cloth_h(p + Vector3(0, e, 0), false).x - cloth_h(p - Vector3(0, e, 0), false).x,
				cloth_h(p + Vector3(0, 0, e), false).x - cloth_h(p - Vector3(0, 0, e), false).x) / (2.0 * e)
		gx *= 1.0 - smoothstep(-0.02, -0.004, open_d(p))        # (the V's step itself is under the lapel's roll)
		gx -= n * gx.dot(n)
		if gx.length() > 1.2:
			gx = gx.normalized() * 1.2
		v[i] = p + n * a.x
		nr[i] = (n - gx).normalized()
		col[i].r = a.y
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = col
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(0.5, 1, 1, 1), P_CLOTH)
	var base := b.v.size()
	M.torso(b, 48, 1.0)
	_seat(b, base, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0.5, 1, 1, 0.6), P_CLOTH)
		# (the figure's arm, its rings closer where the sleeve folds)
		var xs := []
		for x: float in M.arm_xs():
			if not xs.is_empty() and x > 0.36 and x < 0.92:
				var x0: float = xs[-1]
				var k := int(ceil((x - x0) / 0.0145))
				for q in range(1, k):
					xs.append(lerpf(x0, x, float(q) / k))
			xs.append(x)
		var n := 20
		var rings := []
		M._mark(b, ["r", b.v.size(), xs, n, side])
		for x: float in xs:
			var ring := []
			for j in n:
				ring.append(M.arm_point(side, x, TAU * j / n))
			rings.append(ring)
		b.tube(rings, false)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.hand(b, side)
	_cache["body"] = _dress(M.true_normals(b, b.commit()))
	return _cache["body"]


# The seat: cloth spans the cleft between the cheeks instead of following it in (sysop_seraph.gd's _tailor).
static func _seat(b, base: int, d: float) -> void:
	var back_z := {}
	for i in range(base, b.v.size()):
		var p: Vector3 = b.v[i]
		if p.z >= 0.0 or p.y > 1.395:
			continue
		var w := (1.0 - smoothstep(0.03, 0.11, absf(p.x))) * smoothstep(0.957, 1.0, p.y) * smoothstep(1.34, 1.2, p.y)
		if w <= 0.0:
			continue
		var key := snappedf(p.y, 0.0005)
		if not back_z.has(key):
			var zmin := 0.0
			for j in 64:
				zmin = minf(zmin, M.torso_point(p.y, TAU * j / 64.0, 1.0).z)
			back_z[key] = zmin - d
		var zt: float = back_z[key] + 0.0015 * smoothstep(0.0, 0.09, absf(p.x))
		if zt < p.z:
			b.v[i] = Vector3(p.x, p.y, lerpf(p.z, zt, w))


# ================================================================ laying things on him

static func _tm() -> TriangleMesh:
	if not _cache.has("tm"):
		_cache["tm"] = _body_mesh().generate_triangle_mesh()
	return _cache["tm"]


# The jumpsuit's (or his chest's) front at x, y: [point, outward normal].
static func _front(x: float, y: float) -> Array:
	var r := _tm().intersect_ray(Vector3(x, y, 1.0), Vector3(0, 0, -1))
	if r.is_empty():
		return [M.torso_front(y, x, 0.006, 1.0), Vector3(0, 0, 1)]
	var n: Vector3 = r["normal"]
	return [r["position"], n if n.z >= 0.0 else -n]


# The surface the way p lies from the middle of his upper chest: [point, distance of the surface, distance of p, way].
const HUB := Vector3(0.0, 1.79, -0.012)


static func _around(p: Vector3) -> Array:
	var d := (p - HUB).normalized()
	var r := _tm().intersect_ray(HUB + d * 0.8, -d)
	var hit: Vector3 = r["position"] if not r.is_empty() else p
	return [hit, hit.distance_to(HUB), p.distance_to(HUB), d]


static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		_lapel(b, side)
		_cuff(b, side)
	_collar(b)
	_hem_band(b)
	_chain(b)
	_cache["trims"] = b.commit()
	return _cache["trims"]


# A lapel: from the point of the V up its edge to the collar, out to a peak below the shoulder: s along it, v across.
# Rolled over at the V's edge (standing clear of the chest there), lying on the cloth at its outer edge.
const PEAK := Vector2(0.16, 1.792)
const LAP_BOT := 1.485


static func _lapel_xy(s: float, v: float) -> Vector2:
	var yi := lerpf(LAP_BOT, 1.873, s)
	var xi := maxf(v_x(yi) - 0.001, 0.0042)
	var o := Vector2(lerpf(0.0065, PEAK.x, pow(s, 0.82) * (1.0 - 0.1 * sin(PI * s))), lerpf(LAP_BOT - 0.004, PEAK.y, s))
	return Vector2(xi, yi).lerp(o, v)


static func _lapel(b, side: float) -> void:
	var ns := 24
	var vs := [0.0, 0.0, 0.05, 0.2, 0.4, 0.6, 0.8, 0.96, 1.0, 1.0]
	var off := [0.0006, 0.0072, 0.0098, 0.0088, 0.0072, 0.0064, 0.0062, 0.006, 0.0046, 0.0006]
	b.group()
	var ids := []
	for i in ns + 1:
		var s := float(i) / ns
		var row := []
		for j in vs.size():
			var q := _lapel_xy(s, vs[j])
			var h := _front(q.x * side, q.y)
			var o: float = off[j]
			# (its top row lies flat under the collar)
			o *= lerpf(1.0, 0.75, smoothstep(0.93, 1.0, s))
			var lie := lerpf(0.45, 1.0, smoothstep(0.0, 0.1, s))
			var p: Vector3 = (h[0] as Vector3) + ((h[1] as Vector3) + Vector3(0, 0, 0.6)).normalized() * o * lie
			var wide := (_lapel_xy(s, 0.0) - _lapel_xy(s, 1.0)).length()
			var ed := minf(float(vs[j]), 1.0 - float(vs[j])) * wide
			b.paint(Color(0.86 + 0.14 * smoothstep(0.0, 0.3, vs[j]), 1.0 - smoothstep(0.0, 0.004, ed), 1, 1), P_SEQUIN)
			row.append(b.add(p, Vector2(float(vs[j]) * wide * side, s * 0.37)))
		ids.append(row)
	for i in ns:
		for j in vs.size() - 1:
			var o := Vector3(0, 0, 1)
			if j == 0:
				o = Vector3(-side, 0, 0.2)
			elif j == vs.size() - 2:
				o = Vector3(side, -0.4, 0.2)
			b.tri(ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], o)
			b.tri(ids[i][j], ids[i + 1][j + 1], ids[i + 1][j], o)


# The collar: a band standing round the back of his neck and a wide leaf turned down from it, sweeping round over the
# shoulders to long points on the chest, over the lapels' tops. u 0 its front end .. 1 the middle of his back.
static func _fold_pt(side: float, u: float, off: float, dy: float) -> Vector3:
	var th := lerpf(0.72, PI, u)
	var y0 := lerpf(1.888, 1.945, smoothstep(0.0, 0.62, u))
	var key := "fold_%.4f_%d" % [u, int(side)]
	if not _cache.has(key):
		# (as far out as his neck and shoulders are at the fold's height, and a clearance)
		var d := Vector3(sin(th) * side, 0.0, cos(th))
		var c := Vector3(0, y0 - 0.004, M.neck_zc(y0))
		var hit := _tm().intersect_ray(c + d * 0.4, -d)
		var rr := 0.092
		if not hit.is_empty():
			rr = maxf(rr, Vector2(hit["position"].x, hit["position"].z - c.z).length())
		_cache[key] = [d, rr + 0.0075]
	var q: Vector3 = _cache[key][0] * (float(_cache[key][1]) + off)
	return Vector3(q.x, y0 + dy, q.z + M.neck_zc(y0))


const LEAF := [[0.0, 0.122, 1.768, 0.12], [0.09, 0.134, 1.812, 0.095], [0.22, 0.142, 1.865, 0.05], [0.42, 0.14, 1.892, -0.02],
		[0.62, 0.108, 1.885, -0.085], [0.82, 0.056, 1.872, -0.12], [1.0, 0.0, 1.866, -0.13]]


static func _leaf_edge(side: float, u: float) -> Vector3:
	var x := []
	var y := []
	var z := []
	for e in LEAF:
		x.append([e[0], e[1]])
		y.append([e[0], e[2]])
		z.append([e[0], e[3]])
	return Vector3(K.curve(x, u) * side, K.curve(y, u), K.curve(z, u))


static func _collar(b) -> void:
	var nu := 20
	b.group()
	var cols := []
	for i in nu * 2 + 1:
		var side := 1.0 if i <= nu else -1.0
		var u := float(i) / nu if i <= nu else float(nu * 2 - i) / nu
		u = pow(u, 1.25)
		var row := []
		# the band: inside, over the fold
		var pts := [[_fold_pt(side, u, 0.0, -0.05 * lerpf(0.5, 1.0, u)), -1.0], [_fold_pt(side, u, 0.0, -0.006), -0.5], [_fold_pt(side, u, 0.003, 0.0), 0.0],
				[_fold_pt(side, u, 0.0075, 0.0005), 0.04]]
		var f := _fold_pt(side, u, 0.0085, -0.001)
		var e := _leaf_edge(side, u)
		var a := _around(e)
		var clear := lerpf(0.0135, 0.008, smoothstep(0.1, 0.5, u))
		var tip: Vector3 = (a[0] as Vector3) + (a[3] as Vector3) * clear
		for t: float in [0.18, 0.42, 0.7, 0.93, 1.0]:
			var p := f.lerp(tip, t) + Vector3(0, 0.012 * sin(PI * pow(t, 0.7)) * (1.0 - t * 0.5), 0)
			var q := _around(p)
			var need: float = float(q[1]) + clear * lerpf(1.0, 0.82, smoothstep(0.9, 1.0, t))
			if float(q[2]) < need:
				p = HUB + (q[3] as Vector3) * need
			pts.append([p, t])
		# its edge's thickness, and the underside a little way back in
		var last: Vector3 = pts[-1][0]
		pts.append([last - (a[3] as Vector3) * 0.0042, 1.02])
		pts.append([(pts[-3][0] as Vector3) - (a[3] as Vector3) * 0.0045, 1.2])
		for q: Array in pts:
			b.paint(Color(0.62, 1, 1, 0.3), P_CLOTH)
			row.append(b.add(q[0], Vector2(u, q[1])))
		cols.append(row)
	# a fine gold piping round its edge, up both fronts to the fold
	var pipe := []
	for j in range(4, 8):
		pipe.append(b.v[cols[0][j]])
	for i in cols.size():
		pipe.append(b.v[cols[i][8]] + ((b.v[cols[i][8]] as Vector3) - HUB).normalized() * -0.0018)
	for j in range(7, 3, -1):
		pipe.append(b.v[cols[-1][j]])
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.round_tube(pipe, Vector3.UP, 6, func(_t: float) -> float: return 0.0024)
	b.group()
	var cb: Vector3 = b.v[cols[nu][5]]
	var turn := 1.0 if (b.v[cols[nu][6]] - cb).cross(b.v[cols[nu + 1][5]] - cb).dot(cb - HUB) > 0.0 else -1.0
	for i in cols.size() - 1:
		for j in cols[0].size() - 1:
			# (one turn for the whole sheet: up its column across to the next, so band, fold and leaf all face the way they lie)
			var o: Vector3 = (b.v[cols[i][j + 1]] - b.v[cols[i][j]]).cross(b.v[cols[i + 1][j]] - b.v[cols[i][j]]) * turn
			var o2: Vector3 = (b.v[cols[i + 1][j + 1]] - b.v[cols[i + 1][j]]).cross(b.v[cols[i + 1][j + 1]] - b.v[cols[i][j + 1]]) * turn
			if o.length() < 1e-9:
				o = o2
			b.tri(cols[i][j], cols[i + 1][j], cols[i + 1][j + 1], o)
			b.tri(cols[i][j], cols[i + 1][j + 1], cols[i][j + 1], o)


# A broad sequin cuff, flaring a little toward the hand, a smooth gold bead at each edge.
static func _cuff(b, side: float) -> void:
	var n := 28
	var rows := [[CUFF_X + 0.004, 0.006], [CUFF_X, 0.0125], [CUFF_X + 0.003, 0.0158], [CUFF_X + 0.02, 0.0168], [CUFF_X + 0.042, 0.0184],
			[CUFF_X + 0.063, 0.0205], [CUFF_X + 0.0665, 0.0175], [CUFF_X + 0.062, 0.012], [CUFF_X + 0.04, 0.009]]
	var rings := []
	for e: Array in rows:
		var ring := []
		for j in n:
			ring.append(M.arm_point(side, e[0], TAU * j / n, e[1]))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 0, 1, 1), P_SEQUIN)
	var base: int = b.v.size()
	b.tube(rings, false, [], true)
	for i in range(base, b.v.size()):
		var t: Vector2 = b.uv[i]
		var r := clampi(roundi(t.y * (rows.size() - 1)), 0, rows.size() - 1)
		b.uv[i] = Vector2(t.x * 0.385, float(rows[r][0]) - CUFF_X)
		b.col[i] = Color(1.0 if r < 6 else 0.6, 1.0 if r <= 2 or r >= 5 else 0.0, 1, 1)
	# (the tube's own turn is by the rings' middles: right for its outside; the lining turned in is two-sided cloth)


# The jacket's hem: a flat white band turned in at its lower edge (the belt, which is the trousers', goes round it).
static func _hem_band(b) -> void:
	var rows := [[1.335, 0.001], [1.3335, 0.0055], [1.3355, 0.0076], [1.35, 0.0082], [1.366, 0.0082], [1.379, 0.0074], [1.384, 0.003]]
	var rings := []
	for e: Array in rows:
		rings.append(M.torso_ring(e[0], 48, e[1], 1.0))
	b.group()
	b.paint(Color(0.55, 1, 1, 0.3), P_CLOTH)
	var base: int = b.v.size()
	b.tube(rings, false, [], true)
	for i in range(base, b.v.size()):
		b.uv[i] = Vector2(0.0, 0.5)


static func _belt(b) -> void:
	var rows := [[-0.029, 0.004], [-0.0285, 0.0098], [-0.0262, 0.0126], [-0.013, 0.0136], [0.0, 0.0138], [0.013, 0.0136], [0.0262, 0.0126],
			[0.0285, 0.0098], [0.029, 0.004]]
	var n := 48
	var rings := []
	for e: Array in rows:
		rings.append(M.torso_ring(BELT_Y + float(e[0]), n, float(e[1]), 1.0))
	b.group()
	b.paint(Color(1, 0, 1, 1), P_SEQUIN)
	var base: int = b.v.size()
	b.tube(rings, false, [], true)
	for i in range(base, b.v.size()):
		var t: Vector2 = b.uv[i]
		var r := clampi(roundi(t.y * (rows.size() - 1)), 0, rows.size() - 1)
		b.uv[i] = Vector2(t.x * 1.18, float(rows[r][0]))
		b.col[i] = Color(1.0, 1.0 if r <= 2 or r >= 6 else 0.0, 1, 1)
	# the buckle: a rounded square plate of white enamel in a heavy gold frame, a gold bar across it
	var hw := 0.041
	var hh := 0.036
	var fz := func(x: float, y: float, o: float) -> Vector3:
		return M.torso_front(clampf(BELT_Y + y * 0.75, BELT_Y - 0.027, BELT_Y + 0.027), x, 0.0149 + o, 1.0) + Vector3(0, y * 0.25, 0)
	var sq := func(a: float) -> Vector2:
		return Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.42) * hw, signf(sin(a)) * pow(absf(sin(a)), 0.42) * hh)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_ENAMEL)
	var rs := []
	for i in 4:
		var row := []
		for j in 32:
			var q: Vector2 = sq.call(TAU * j / 32.0) * maxf(i / 3.0, 0.02)
			row.append(fz.call(q.x, q.y, 0.0022))
		rs.append(row)
	b.grid(rs, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), true)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var fr := []
	var mid := []
	for j in 33:
		var q: Vector2 = sq.call(TAU * float(j % 32) / 32.0)
		var c: Vector3 = fz.call(q.x, q.y, 0.001)
		var iq := Vector3(q.x, q.y, 0).normalized()
		var ring := []
		for k in 8:
			var a := TAU * k / 8.0
			ring.append(c + iq * cos(a) * 0.0062 + Vector3(0, 0, 1) * sin(a) * 0.0056)
		fr.append(ring)
		mid.append(c)
	var fb: int = b.v.size()
	for ring in fr:
		for p in ring:
			b.add(p)
	for j in 32:
		for k in 8:
			var k2 := (k + 1) % 8
			var i0 := fb + j * 8
			var i1 := i0 + 8
			var o: Vector3 = (b.v[i0 + k] + b.v[i0 + k2] + b.v[i1 + k] + b.v[i1 + k2]) * 0.25 - ((mid[j] as Vector3) + mid[j + 1]) * 0.5
			b.tri(i0 + k, i0 + k2, i1 + k2, o)
			b.tri(i0 + k, i1 + k2, i1 + k, o)
	b.group()
	b.round_tube([fz.call(0.0, -hh, 0.0045), fz.call(0.0, -hh * 0.5, 0.006), fz.call(0.0, 0.0, 0.0064), fz.call(0.0, hh * 0.5, 0.006), fz.call(0.0, hh, 0.0045)], Vector3.RIGHT, 8,
			func(_t: float) -> float: return 0.0038)


# A fine chain down his chest from under the collar, a round medallion with a plain sunburst.
static func _chain(b) -> void:
	var low := 1.672
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	for side: float in [-1.0, 1.0]:
		var pts := []
		for i in 4:
			# (round the side of his neck, under the collar)
			var th := lerpf(1.5, 0.82, i / 3.0)
			var c0 := Vector3(0, lerpf(1.9, 1.884, i / 3.0), 0)
			c0.z = M.neck_zc(c0.y)
			var d := Vector3(sin(th) * side, 0, cos(th))
			var r := _tm().intersect_ray(c0 + d * 0.4, -d)
			if not r.is_empty():
				pts.append((r["position"] as Vector3) + d * 0.0019)
		for i in 15:
			var t := float(i) / 14.0
			var x := lerpf(0.066, 0.004, pow(t, 0.92))
			var y := lerpf(1.866, low + 0.019, pow(t, 0.9)) - 0.006 * sin(PI * t)
			var h := _front(x * side, y)
			pts.append((h[0] as Vector3) + (h[1] as Vector3) * 0.0019)
		b.group()
		b.round_tube(pts, Vector3(0, 0, 1), 6, func(t: float) -> float: return 0.0019 + 0.0004 * sin(t * 150.0))
	# the medallion: resting on the breastbone, clear of the pectorals either side
	var c: Vector3 = _front(0.0, low)[0]
	var zmax := c.z
	for e: Array in [[-0.017, 0.0], [0.017, 0.0], [0.0, 0.017], [0.0, -0.017], [0.012, 0.012], [-0.012, 0.012]]:
		zmax = maxf(zmax, (_front(e[0], low + float(e[1]))[0] as Vector3).z)
	c = Vector3(0.0, low, zmax + 0.0014)
	var prof := [[0.0, 0.0], [0.0165, 0.0], [0.0185, 0.0012], [0.0185, 0.0032], [0.0165, 0.0044], [0.0145, 0.0036], [0.0135, 0.0032], [0.0065, 0.0036],
			[0.0055, 0.0056], [0.0, 0.0066]]
	b.group()
	var rows := []
	var uvs := []
	for e: Array in prof:
		var row := []
		var uvr := []
		for j in 32:
			var a := TAU * j / 32.0
			var r := float(e[0])
			var ray := 0.0009 * (1.0 if j % 4 < 2 else -0.4) if r > 0.006 and r < 0.014 else 0.0
			row.append(c + Vector3(cos(a) * r, sin(a) * r, float(e[1]) + ray))
			uvr.append(Vector2(cos(a), sin(a)) * r / 0.0185)
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3((p.x - c.x) * 0.4, (p.y - c.y) * 0.4, p.z - c.z - 0.0008), true, uvs)


# ================================================================ the flares and the boots

const HEM_F := 0.166          # the hem in front (short, so the toe and the thick sole show) ...
const HEM_B := 0.03           # ... and behind, just off the ground
const LEG_N := 34


static func _hem(a: float) -> float:
	return lerpf(HEM_B, HEM_F, pow(0.5 + 0.5 * cos(a), 1.25))


# A point of a leg at t down from the hip (0 LEG_TOP .. 1 the hem), a round from his front toward the outside.
# Returns [point, how high its fold stands].
static func _flare_pt(side: float, t: float, a: float, extra := 0.0) -> Array:
	var hem := _hem(a)
	const TOP := 0.66         # the flare starts here (just over the knee's middle)
	var y0 := 0.655
	var y: float
	if t < TOP:
		y = lerpf(M.LEG_TOP, y0, t / TOP)
	else:
		y = lerpf(y0, hem, (t - TOP) / (1.0 - TOP))
	var ease := lerpf(0.0085, 0.0075, smoothstep(0.62, 0.95, y)) 
	var ys := maxf(y, M.LEG_BOT)
	var c := M.leg_center(side, ys)
	var p0 := M.leg_point(side, ys, a, ease)
	var off := Vector2((p0.x - c.x) * side, p0.z - c.z)
	var r := off.length()
	var dir := off / maxf(r, 1e-6)
	var f := 0.0
	# one broad soft drag across the thigh from the crotch, and the cloth drawn in at the back of the knee
	f += 0.0014 * g(y - 0.86, 0.06) * smoothstep(0.5, -0.6, sin(a)) * sin((y + 0.05 * absf(wrapf(a + 1.2, -PI, PI))) / 0.13 * TAU)
	f += 0.0022 * g(y - 0.64, 0.05) * smoothstep(0.1, -0.7, cos(a)) * sin((y - 0.6) / 0.045 * TAU + a)
	r += f
	var k := clampf((0.665 - y) / (0.665 - hem), 0.0, 1.0) if y < 0.665 else 0.0
	if k > 0.0:
		# the flare: a trumpet from the knee, wide at the hem outside, before and behind, less between the legs; hung in
		# deep soft flutes
		var s := sin(a)
		var wide := (0.166 if s > 0.0 else lerpf(0.166, 0.12, smoothstep(0.0, -0.8, s)))
		var body := lerpf(0.076, wide, pow(k, 1.55))
		var fl := cos(a * 7.0 + (0.6 if side > 0.0 else 1.9) + 0.5 * sin(a * 2.0))
		body += 0.0085 * pow(k, 1.3) * fl
		f = lerpf(f, 0.0062 * fl * smoothstep(0.1, 0.6, k), smoothstep(0.0, 0.25, k))
		var tr := smoothstep(0.0, 0.16, k)
		var ang := Vector2(sin(a), cos(a))
		dir = dir.lerp(ang, tr).normalized()
		r = lerpf(r, maxf(body, r * (1.0 - tr)), tr)
		# (the hem's middle comes forward over the boot)
		c.z += 0.05 * pow(k, 1.3)
	c.y = y
	return [Vector3(c.x + dir.x * side * (r + extra), y, c.z + dir.y * (r + extra)), clampf(0.5 + f / 0.0085, 0.0, 1.0)]


# The flares hang from the shin; their lower part goes partly with the foot (its front with the instep that lifts it,
# its back a little), so the boot never kicks through the cloth. a: round the leg from its front.
static func _flare_w(p: Vector3) -> Dictionary:
	var w := M.body_weights(Vector3(p.x, maxf(p.y, 0.215), p.z)) if p.y < 0.56 else M.body_weights(p)
	var sd := "l" if p.x >= 0.0 else "r"
	if p.y < 0.56:
		w = {"lowerleg." + sd: 1.0}
	if p.y < 0.36:
		var fr := smoothstep(-0.12, 0.07, p.z)
		var ft := smoothstep(0.36, 0.1, p.y) * lerpf(0.5, 0.86, fr)
		w = {"lowerleg." + sd: 1.0 - ft, "foot." + sd: ft}
	return w


static func _boot_w(p: Vector3) -> Dictionary:
	var sd := "l" if p.x >= 0.0 else "r"
	var shin := smoothstep(0.15, 0.215, p.y)
	var toe := smoothstep(0.055, 0.125, p.z)
	return M._top4({"lowerleg." + sd: shin, "foot." + sd: (1.0 - shin) * (1.0 - toe), "toes." + sd: (1.0 - shin) * toe})


# The trousers' hips: cloth spanning the body's section at every height (the figure's torso, whatever set it belongs to,
# stays inside), as radii round HANG_C by height and angle.
const HIP_Y0 := 0.955
const HIP_Y1 := 1.35
const HIP_NY := 44
const HIP_D := 0.0088


static func _hips() -> Array:
	if _cache.has("hips"):
		return _cache["hips"]
	var body := []
	for i in HIP_NY + 1:
		var y := lerpf(HIP_Y0, HIP_Y1, float(i) / HIP_NY)
		var row := PackedFloat32Array()
		row.resize(HANG_NA)
		row.fill(0.0)
		for j in 192:
			var p := M.torso_point(y, TAU * j / 192.0, 1.0)
			var q := Vector2(p.x - HANG_C.x, p.z - HANG_C.y)
			var a := posmod(roundi(atan2(q.x, q.y) / TAU * HANG_NA), HANG_NA)
			row[a] = maxf(row[a], q.length())
		for a in HANG_NA:
			if row[a] <= 0.0:
				row[a] = (row[posmod(a - 1, HANG_NA)] + row[posmod(a + 1, HANG_NA)]) * 0.5
		body.append(row)
	# soft: across, then up and down; never inside him
	var out := []
	for i in HIP_NY + 1:
		var row := PackedFloat32Array()
		row.resize(HANG_NA)
		row.fill(0.0)
		var w := 0.0
		for k in range(-5, 6):
			var q := 1.0 - absf(k) / 6.0
			var from: PackedFloat32Array = body[clampi(i + k, 0, HIP_NY)]
			for a in HANG_NA:
				row[a] += from[a] * q
			w += q
		for a in HANG_NA:
			row[a] /= w
		row = _blur(row, 4)
		for a in HANG_NA:
			row[a] = maxf(row[a], body[i][a] - 0.002)
		# (cloth goes straight from the middle to the thighs: the hull of the section, let go toward the crotch)
		var y := lerpf(HIP_Y0, HIP_Y1, float(i) / HIP_NY)
		var span := smoothstep(0.965, 1.07, y)
		if span > 0.0:
			var pts := PackedVector2Array()
			for a in HANG_NA:
				var th := TAU * a / HANG_NA
				pts.append(Vector2(sin(th), cos(th)) * row[a])
			var hull := Geometry2D.convex_hull(pts)
			for a in HANG_NA:
				var th := TAU * a / HANG_NA
				var far := Vector2(sin(th), cos(th)) * 0.6
				for k in hull.size() - 1:
					var hit = Geometry2D.segment_intersects_segment(Vector2.ZERO, far, hull[k], hull[k + 1])
					if hit != null:
						row[a] = lerpf(row[a], maxf(row[a], (hit as Vector2).length()), span)
						break
		row = _blur(row, 2)
		# (under the belt it lies close on him)
		var close := smoothstep(1.12, 1.25, y)
		if close > 0.0:
			var own := _blur(body[i], 1)
			for a in HANG_NA:
				row[a] = lerpf(row[a], own[a] - 0.0026, close)
		out.append(row)
	_cache["hips"] = out
	return out


# How far it is from c (in the hips) along dir to the hips' cloth at height y.
static func _hip_reach(y: float, c: Vector2, dir: Vector2) -> float:
	var u := (y - HIP_Y0) / (HIP_Y1 - HIP_Y0)
	var lo := 0.0
	var hi := 0.5
	for k in 14:
		var mid := (lo + hi) * 0.5
		var q := c + dir * mid - HANG_C
		if q.length() < _look(_hips(), u, atan2(q.x, q.y) / TAU) + HIP_D:
			lo = mid
		else:
			hi = mid
	return lo


# A leg of the trousers is one tube from the belt to the hem. Over the crotch its section is half the hips', cut at the
# fly and the seat's seam (columns 0 and SEAM_B lie on them, where the other half meets it); below, the thigh's.
const SEAM_B := 28           # column 0 .. SEAM_B from the fly round the outside to the seat's seam, on to LEG_N inside
const SPLIT_Y := 0.95        # the crotch
const CLEAR := 0.007


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	var rows := []
	for y: float in [1.35, 1.325, 1.3, 1.275, 1.25, 1.225, 1.2, 1.175, 1.15, 1.125, 1.1, 1.085, 1.07, 1.056, 1.043, 1.031, 1.02, 1.01, 1.0, 0.99, 0.98, 0.97, 0.96, 0.95,
			0.945, 0.939, 0.93, 0.918, 0.904, 0.888, 0.868, 0.845, 0.82, 0.79, 0.76, 0.73, 0.705, 0.68]:
		rows.append([(M.LEG_TOP - y) / (M.LEG_TOP - 0.655) * 0.66, 0.0, 0.0, y])
	rows.append([0.66, 0.0, 0.0, 0.655])
	for i in range(1, 17):
		rows.append([0.66 + 0.34 * float(i) / 16.0, 0.0, 0.0, 0.0])
	rows.append([1.0, -0.004, 0.0, 0.0])      # the hem turned in, a little way up the inside
	rows.append([0.985, -0.007, 1.0, 0.0])
	rows.append([0.96, -0.009, 1.0, 0.0])
	b.use(_flare_w)
	b.group()                                 # (one group: the halves share their normals along the seams)
	for side: float in [-1.0, 1.0]:
		var ids := []
		for e: Array in rows:
			var y: float = e[3]
			# where the seams are, seen from the leg's middle
			var af := deg_to_rad(-62.0)
			var ab := deg_to_rad(242.0)
			if y > 0.6:
				var yh := maxf(y, HIP_Y0)
				var c := M.leg_center(1.0, minf(yh, M.LEG_TOP))
				var fz := _look(_hips(), (yh - HIP_Y0) / (HIP_Y1 - HIP_Y0), 0.0) + HIP_D + HANG_C.y
				var bz := -_look(_hips(), (yh - HIP_Y0) / (HIP_Y1 - HIP_Y0), 0.5) - HIP_D + HANG_C.y
				var k := smoothstep(0.7, SPLIT_Y, y)
				af = lerpf(af, atan2(-c.x, fz - c.z), k)
				ab = lerpf(ab, TAU + atan2(-c.x, bz - c.z), k)
			var row := []
			for j in LEG_N + 1:
				# (over the hips the columns crowd to the seams, where a stride shears the cloth most)
				var jt := float(j) / SEAM_B
				jt -= 0.62 * smoothstep(0.84, 0.95, y) * sin(TAU * jt) / TAU
				var a := lerpf(af, ab, jt) if j <= SEAM_B else lerpf(ab, af + TAU, float(j - SEAM_B) / (LEG_N - SEAM_B))
				var q: Array
				if y > 0.8:
					q = _hip_pt(side, y, a, j == 0 or j == SEAM_B or j == LEG_N, j > SEAM_B and j < LEG_N)
				else:
					q = _flare_pt(side, e[0], a, e[1])
				if y == SPLIT_Y and (j == 0 or j >= SEAM_B):
					q[0].x = 0.0          # (the halves meet all along the arch between the legs)
				var inset := 0.048 * clampf((float(e[0]) - 0.69) / 0.31, 0.0, 1.0)
				b.paint(Color(q[1], 1, 1, 1.0 if float(e[1]) == 0.0 else 0.4), P_LEG)
				row.append(b.add(q[0], Vector2(a / TAU, maxf(e[0], 0.0)), Vector2(inset, (q[0] as Vector3).y)))
			ids.append(row)
		for i in ids.size() - 1:
			for j in LEG_N:
				if j >= SEAM_B and float(rows[i + 1][3]) >= SPLIT_Y:
					continue              # (between the halves: inside the hips)
				var m: Vector3 = (b.v[ids[i][j]] + b.v[ids[i + 1][j + 1]]) * 0.5
				var c := M.leg_center(side, clampf(m.y, 0.1, M.LEG_TOP))
				var o := Vector3(m.x - c.x, 0, m.z - c.z - 0.04 * smoothstep(0.5, 0.1, m.y))
				if j >= SEAM_B and m.y > 0.9:
					o.y = -0.2            # (the arch between the legs looks down)
				if i >= ids.size() - 3:
					o = -o
				elif i == ids.size() - 4:
					o = Vector3.DOWN
				b.tri(ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], o)
				b.tri(ids[i][j], ids[i + 1][j + 1], ids[i + 1][j], o)
	_soften_crotch(b)
	b.group()
	b.use(M.rule())
	_belt(b)
	b.use(_boot_w)
	for side: float in [-1.0, 1.0]:
		_boot(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# The crotch: where the two legs, the hips and the arch between them meet, the cloth is let settle into one smooth fold
# (each point drawn toward its neighbours', the halves' seam as one), easing out to nothing over the thighs and the fly.
static func _soften_crotch(b) -> void:
	var node := {}                            # place -> node
	var of := PackedInt32Array()              # vertex -> node
	var at := PackedVector3Array()
	for p: Vector3 in b.v:
		var key := Vector3i((p * 20000.0).round())
		if not node.has(key):
			node[key] = at.size()
			at.append(p)
		of.append(node[key])
	var near := []
	var soft := PackedFloat32Array()
	for p in at:
		near.append({})
		soft.append(0.5 * smoothstep(0.86, 0.93, p.y) * smoothstep(1.09, 1.02, p.y) * smoothstep(0.115, 0.05, absf(p.x)))
	for t in b.idx.size() / 3:
		for k in 3:
			var i := of[b.idx[t * 3 + k]]
			var j := of[b.idx[t * 3 + (k + 1) % 3]]
			if i != j:
				near[i][j] = true
				near[j][i] = true
	for step in 12:
		var next := at.duplicate()
		for i in at.size():
			if soft[i] > 0.0 and not near[i].is_empty():
				var s := Vector3.ZERO
				for j: int in near[i]:
					s += at[j]
				next[i] = at[i].lerp(s / near[i].size(), soft[i])
		at = next
	for i in of.size():
		var p := at[of[i]]
		# (and hung a little lower than it was, clear of him)
		p.y -= 0.02 * smoothstep(0.88, 0.93, p.y) * smoothstep(1.05, 0.96, p.y) * smoothstep(0.1, 0.03, absf(p.x))
		# (and in front never nearer him than CLEAR: another set's top showed through there as a dark speck)
		if p.z > 0.0 and absf(p.x) < 0.07 and p.y > M.CROTCH_Y and p.y < 1.1:
			var a := atan2((p.z - K.curve(M._col(M.TORSO, 3), p.y)) / K.curve(M._col(M.TORSO, 2), p.y), p.x / K.curve(M._col(M.TORSO, 1), p.y))
			var n := M.torso_normal(p.y, a, 1.0)
			var gap := (p - M.torso_point(p.y, a, 1.0)).dot(n)
			p += n * maxf(CLEAR - gap, 0.0) * smoothstep(0.07, 0.045, absf(p.x)) * smoothstep(1.1, 1.06, p.y)
		b.v[i] = p


# A point of the trousers over the thighs, a round the leg: the thigh and the hips in one soft surface (a smooth
# maximum of how far out each is), cut at the middle; under the crotch it lets go of the hips.
static func _hip_pt(side: float, y: float, a: float, seam: bool, inner: bool) -> Array:
	var c3 := M.leg_center(1.0, minf(y, M.LEG_TOP))
	var c := Vector2(c3.x, c3.z)
	var dir := Vector2(sin(a), cos(a))
	var f := 0.5
	var rl := 0.0
	if y < M.LEG_TOP:
		var q := _flare_pt(1.0, (M.LEG_TOP - y) / (M.LEG_TOP - 0.655) * 0.66, a)
		var o := Vector2((q[0] as Vector3).x, (q[0] as Vector3).z) - c
		rl = o.length()
		f = q[1]
		if not seam:
			dir = o / maxf(rl, 1e-6)
		rl *= lerpf(1.0, 0.85, smoothstep(1.06, 1.18, y))
	# the hips' cloth hangs straight down from their fullest; only at the middle does it go in under him with the crotch
	var own := _hip_reach(maxf(y, HIP_Y0), c, dir)
	var mid := 1.0 if (inner or seam) else 1.0 - smoothstep(0.0, 0.085, c.x + dir.x * own)
	var from := lerpf(1.06, HIP_Y0, mid)
	var rh := maxf(own, _hip_reach(from, c, dir)) if from > y else own
	var wall := c.x / maxf(-dir.x, 1e-4) if dir.x < 0.0 else 9.0
	if seam:
		rh = minf(rh, wall)
	var k := lerpf(0.04, 0.06, smoothstep(0.2, -0.5, dir.y))
	var h := maxf(k - absf(rl - rh), 0.0) / k
	var r := minf(maxf(rl, rh) + h * h * k * 0.25 * (0.0 if seam else 1.0), wall)
	# then it lets go of them: at once between the legs, slowly down the thigh everywhere else
	var let := lerpf(smoothstep(0.8, 1.05, y), 1.0 if y >= SPLIT_Y else smoothstep(0.905, SPLIT_Y, y), mid)
	r = lerpf(maxf(rl, minf(own, wall) if y >= HIP_Y0 else 0.0), r, let)
	return [Vector3((c.x + dir.x * r) * side, y, c.y + dir.y * r), lerpf(0.5, f, smoothstep(1.0, 0.85, y))]


# A platform boot (heel BT_Z0, toe BT_Z1): a tall block heel and a thick platform under a round-toed gold upper, its
# shaft going up inside the flare. t along it, heel 0 .. 1 toe.
const BT_Z0 := -0.138
const BT_Z1 := 0.236
const BT_W := [[0.0, 0.04], [0.15, 0.046], [0.3, 0.046], [0.45, 0.047], [0.62, 0.055], [0.78, 0.0565], [0.9, 0.051], [1.0, 0.038]]
const BT_TOP := [[0.0, 0.2], [0.1, 0.222], [0.26, 0.222], [0.36, 0.2], [0.46, 0.158], [0.58, 0.127], [0.72, 0.114], [0.86, 0.109], [1.0, 0.094]]
const BT_SOLE := [[0.0, 0.088], [0.25, 0.084], [0.42, 0.07], [0.58, 0.058], [1.0, 0.06]]


static func _boot(b, side: float) -> void:
	var x0 := M.HIP_X * side
	var nr := 22
	var ns := 18
	var rings := []
	for i in nr + 1:
		var t := 0.5 - 0.5 * cos(PI * float(i) / nr)
		var z := lerpf(BT_Z0, BT_Z1, t)
		var re := pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 5.0), 0.0), 0.5)
		var w := K.curve(BT_W, t) * re + 0.0004
		var top := K.curve(BT_TOP, t)
		var bot := K.curve(BT_SOLE, t) - 0.004
		var mid := bot + (top - bot) * 0.42
		var ring := []
		for j in ns:
			var a := TAU * j / ns
			var cx := cos(a)
			var sy := sin(a)
			var px := signf(cx) * pow(absf(cx), 0.72) * w
			# (narrow up the shaft, round over the toe)
			var hh := (top - mid) if sy > 0.0 else (mid - bot)
			hh *= lerpf(0.5, 1.0, re)
			var py := signf(sy) * pow(absf(sy), 0.8 if sy > 0.0 else 0.4) * hh
			if sy > 0.0:
				px *= lerpf(1.0, 0.9, smoothstep(0.12, 0.2, mid + py))
			ring.append(Vector3(x0 + px, mid + py, z))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BOOT)
	b.tube(rings, true)
	# the platform and heel: one slab with rounded ends, its underside cut up under the arch; proud of the upper
	var srings := []
	var suv := []
	for i in 27:
		var t := 0.5 - 0.5 * cos(PI * float(i) / 26.0)
		var z := lerpf(BT_Z0 - 0.004, BT_Z1 + 0.005, t)
		var re := pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0), 0.5)
		var w := (K.curve(BT_W, t) + 0.0055) * re + 0.0004
		var s1 := K.curve(BT_SOLE, t)
		var arch := smoothstep(0.31, 0.345, t) * smoothstep(0.53, 0.47, t)
		var s0 := 0.0005 + arch * (s1 - 0.024)
		var ring := []
		for q: Vector2 in [Vector2(0.94, 0.0), Vector2(1.0, 0.06), Vector2(1.0, 0.35), Vector2(1.0, 0.65), Vector2(1.0, 0.93), Vector2(0.95, 1.0), Vector2(0.4, 1.0),
				Vector2(-0.4, 1.0), Vector2(-0.95, 1.0), Vector2(-1.0, 0.93), Vector2(-1.0, 0.65), Vector2(-1.0, 0.35), Vector2(-1.0, 0.06), Vector2(-0.94, 0.0)]:
			ring.append(Vector3(x0 + q.x * w, lerpf(s0, s1, q.y), z))
		srings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_BOOT)
	b.tube(srings, true)


# ================================================================ the material

static func material(skin: String, two_sided := false) -> ShaderMaterial:
	# (the skin as every other body takes it, so a Wardrobe skin and another man's head match; the rest as seen)
	var params := W.gold_params()
	params["skin_col"] = Color(skin)
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	return K.material("disco_angel_body" + ("2" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + M.bone_code() + SHADER.replace("$SEQUIN", W.SEQUIN), params)


const SHADER := """
$SEQUIN
uniform vec3 skin_col; uniform vec3 white_col; uniform vec3 white_shade_col; uniform vec3 enamel_col; uniform vec3 sole_col; uniform vec3 under_col;
varying vec3 rp;
varying float part;
varying vec4 vc;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
}

float hi(ivec3 c) { return float(sq_u(uint(c.x + 32768) ^ sq_u(uint(c.y + 32768) ^ sq_u(uint(c.z + 32768)))) & 65535u) / 65535.0; }
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
float lin(float d, float w) { float fw = max(fwidth(d), 1e-5); return (1.0 - smoothstep(w - fw, w + fw, abs(d))) * clamp(w * 2.5 / fw, 0.0, 1.0); }

// open_d() of disco_angel.gd, line for line
float v_x(float y) { return 0.074 * pow(clamp((y - 1.592) / 0.27, 0.0001, 1.2), 0.86); }
float open_d(vec3 p) {
	float d = -1.0;
	if (p.z > 0.0 && p.y > 1.572) { d = p.y > 1.592 ? (v_x(p.y) - abs(p.x)) * 0.94 : -length(vec2(p.x, p.y - 1.592)); }
	if (p.y > 1.83) { d = max(d, min(0.13 - length(vec2(p.x, (p.z + 0.006 - 0.012 * (p.y - 1.84) / 0.2) / 1.05)), p.y - mix(1.884, 1.89, 1.0 - smoothstep(-0.04, 0.03, p.z)))); }
	return d;
}

// white gabardine: `fold` 0 in a hollow .. 1 on a ridge; it cools and darkens in the hollows and as it turns away
vec3 white_cloth(float fold, vec3 n, vec3 v) {
	float f = clamp(dot(n, v), 0.0, 1.0);
	vec3 c = mix(white_shade_col, white_col, 0.42 + 0.58 * smoothstep(0.08, 0.62, fold));
	c = mix(c, white_shade_col, 0.34 * pow(1.0 - f, 1.6));
	return c;
}

void fragment() {
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 c = skin_col;
	vec3 emit = vec3(0.0);
	float rough = 0.5;
	float spec = 0.45;
	float metal = 0.0;
	float ax = abs(rp.x);
	float lum = -1.0;                       // (a gold's light: set, it is painted gold)
	bool skin = part < 0.5;
	if (part > 0.5 && part < 1.5) {
		rough = 0.72;
		spec = 0.3;
		if (vc.a < 0.4) {
			// ---- the collar: its edge topstitched, its underside in shade
			c = white_cloth(0.75, NORMAL, VIEW);
			if (UV.y > 0.0) {
				c *= 1.0 - 0.12 * smoothstep(0.14, 0.0, UV.y);
				c = mix(c, white_shade_col, 0.5 * lin(UV.y - 0.88, 0.012));
				c = mix(c, white_shade_col, 0.4 * smoothstep(0.97, 1.01, UV.y));
			} else {
				c = mix(c, white_shade_col, 0.35);
			}
			if (!FRONT_FACING) { c = mix(c, white_shade_col, 0.7); }
		} else {
			float od = open_d(rp);
			if (vc.a > 0.8 && od > -0.0015) {
				skin = true;
			} else if (vc.a > 0.95 && rp.y < 1.338) {
				// (below the jacket's hem he is plain dark cloth: under his own trousers it is never seen, and another
				// set's go on from it)
				c = under_col;
			} else {
				c = white_cloth(vc.r, NORMAL, VIEW);
				float seam = 0.0;
				float ang = atan(rp.x, rp.z + 0.006);
				if (vc.a > 0.8) {
					// the shoulder yoke behind, the side seams, princess seams from the lapels to the belt
					if (rp.z < 0.0) { seam = lin(rp.y - (1.735 - 0.5 * ax * ax + 0.02 * smoothstep(0.03, 0.0, ax)), 0.0012) * step(ax, 0.2); }
					if (rp.y < 1.72) { seam = max(seam, lin((abs(ang) - 1.62) * 0.17, 0.0011)); }
					if (rp.z > 0.0 && rp.y > 1.37 && rp.y < 1.66) { seam = max(seam, lin(ax - (0.105 + 0.12 * (rp.y - 1.45)), 0.0011)); }
					// under the lapels, collar and belt: their soft shade on the cloth
					c = mix(c, white_shade_col, 0.4 * exp(-pow(max(abs(rp.y - 1.352) - 0.03, 0.0) / 0.012, 2.0)));
					// the zip, from the lapels' foot to the belt
					if (vc.a > 0.95 && rp.z > 0.0 && rp.y > 1.37 && rp.y < 1.592) {
						c = mix(c, white_shade_col, 0.55 * (1.0 - smoothstep(0.004, 0.009, ax)));
						float px = max(fwidth(rp.y), 1e-5) / 0.0052;
						float z = 1.0 - smoothstep(0.0026, 0.0026 + max(fwidth(rp.x), 1e-5), ax);
						if (z > 0.0) {
							float tooth = mix(0.6 + 0.4 * step(0.4, fract(rp.y / 0.0052)), 0.84, smoothstep(0.25, 0.6, px));
							c = mix(c, gold_col * tooth, z);
							metal = 0.45 * z;
							rough = 0.4;
						}
					}
				} else {
					// a sleeve: its seam underneath, the armhole's seam
					float phi = atan(rp.z, rp.y - 1.8213);
					seam = lin((abs(phi) - 2.7) * 0.05, 0.001) * step(0.3, ax);
					c = mix(c, white_shade_col, 0.35 * smoothstep(0.88, 0.905, ax));
					if (ax > 0.95) { skin = true; }
				}
				seam = max(seam, lin(ax - (0.232 - 0.3 * max(1.79 - rp.y, 0.0) * step(rp.y, 1.79)), 0.0012) * step(1.7, rp.y));
				c = mix(c, white_shade_col * 0.92, 0.6 * seam);
			}
		}
	} else if (part > 1.5 && part < 2.5) {
		// ---- the trouser legs: a pressed crease down the front, seams, the sequin inset opening from the knee
		rough = 0.72;
		spec = 0.3;
		c = white_cloth(vc.r, NORMAL, VIEW);
		float u = UV.x;                         // (round from the front: 0.25 the outside, 0.5 behind, 0.75 inside)
		float round_m = 0.42 + 0.5 * smoothstep(0.66, 1.0, UV.y);
		float dout = abs(u - 0.25) * round_m;
		float ins = UV2.x;
		if (vc.a > 0.7 && FRONT_FACING) {
			if (ins > 0.0) {
				float e = ins - dout;
				float fw = max(fwidth(e), 1e-5);
				float in_s = smoothstep(-fw, fw, e);
				float bead = 1.0 - smoothstep(0.0035, 0.0035 + fw, abs(e));
				if (in_s > 0.01 || bead > 0.01) {
					float l = sq_light(vec2((u - 0.25) * round_m, rp.y), 0.0125, nw, vw) * (0.75 + 0.4 * vc.r);
					l = mix(l, 0.62 + 0.55 * min(sq_lamps(reflect(-vw, nw), 5.0), 1.0), bead);
					float k = max(in_s, bead);
					c = mix(c, sq_gold(l), k);
					emit = sq_gold(l) * 0.3 * k;
					metal = 0.45 * k;
					rough = mix(rough, 0.42, k);
				}
			} else {
				c = mix(c, white_shade_col * 0.92, 0.55 * lin(dout, 0.0011));
			}
			c = mix(c, white_shade_col * 0.92, 0.5 * lin(abs(u - 0.75) * round_m, 0.0011));
			float cr = min(abs(u), abs(1.0 - u)) * round_m;
			c = mix(c, min(white_col * 1.05, vec3(0.96)), 0.5 * exp(-pow(cr / 0.004, 2.0)) * smoothstep(0.15, 0.3, UV.y));
			c = mix(c, white_shade_col, 0.22 * exp(-pow(abs((cr - 0.009) / 0.005), 2.0)) * smoothstep(0.15, 0.3, UV.y));
			if (rp.y > 0.98) {
				// the hips: slanted pockets, the fly, welts behind; shade under the belt
				float seam = 0.0;
				if (rp.z > 0.0) {
					vec2 pa = vec2(ax, rp.y) - vec2(0.115, 1.33), ba = vec2(0.065, -0.13);
					float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
					seam = lin(length(pa - ba * h), 0.0012);
					seam = max(seam, lin(rp.x + 0.026 - 0.026 * smoothstep(1.1, 1.02, rp.y), 0.0009) * step(1.02, rp.y));
				} else {
					seam = lin(rp.y - 1.255, 0.0013) * step(0.045, ax) * step(ax, 0.125);
				}
				c = mix(c, white_shade_col * 0.92, 0.55 * seam);
				c = mix(c, white_shade_col, 0.4 * exp(-pow(max(1.323 - rp.y, 0.0) / 0.012, 2.0)));
			}
			// the hem's stitching
			c = mix(c, white_shade_col, 0.45 * lin((1.0 - UV.y) - 0.035, 0.002) * step(metal, 0.1));
		} else {
			c = mix(c, white_shade_col * 0.55, 0.75);
		}
	} else if (part < 3.5 && part > 2.5) {
		float l = sq_light(UV, 0.0112, nw, vw);
		float pl = 0.64 + 0.55 * min(sq_lamps(reflect(-vw, nw), 6.0), 1.0);
		lum = mix(l, pl, smoothstep(0.45, 0.7, vc.g)) * vc.r;
		if (!FRONT_FACING) { lum = 0.4; }
	} else if (part < 4.5 && part > 3.5) {
		lum = 0.58 + 0.62 * min(sq_lamps(reflect(-vw, nw), 7.0), 1.05);
	} else if (part < 5.5 && part > 4.5) {
		c = enamel_col * 0.95;
		rough = 0.15;
		spec = 0.5;
	} else if (part > 5.5) {
		if (vc.a > 0.75) {
			// ---- gold leather: big smooth reflections of a made-up room, a toe-cap seam, a side zip's line
			vec3 r = reflect(-vw, nw);
			lum = 0.46 + 0.2 * smoothstep(-0.2, 0.7, r.y) + 0.5 * min(sq_lamps(r, 12.0), 1.0);
			lum -= 0.22 * smoothstep(0.1, -0.25, r.y) * smoothstep(-0.8, -0.3, r.y);
			float cap = length(vec2((abs(rp.x) - 0.1453) * 1.1, rp.z - 0.255)) - 0.092;
			lum *= 1.0 - 0.5 * lin(cap, 0.0011);
			lum *= 1.0 - 0.3 * smoothstep(0.012, 0.0, rp.y - 0.062) * step(0.0, rp.z);
		} else {
			// ---- the platform: fine gold glitter, smooth welts at its top and bottom
			float mz = clamp(rp.z, -0.1, 0.17);
			float s = mz + 0.055 * sign(rp.z) * atan(abs(rp.z - mz), abs(abs(rp.x) - 0.1453) + 0.0001);
			lum = sq_light(vec2(s, rp.y), 0.0078, nw, vw) * 0.92;
			lum *= 0.8 + 0.2 * smoothstep(0.0, 0.05, rp.y);
			if (nw.y < -0.7) { lum = 0.3; }
		}
	}
	if (skin) {
		c = skin_col * (0.97 + 0.05 * n3(rp * 140.0)) * bone_ao_m(rp);
		rough = 0.5;
		spec = 0.45;
		if (part > 0.5) {
			// his chest: light on the pectorals and the collarbones, a soft shade down the middle and along the cloth
			c = mix(c, c * vec3(1.16, 1.1, 1.04), 0.45 * exp(-pow(abs((ax - 0.05) / 0.03), 2.0) - pow(abs((rp.y - 1.70) / 0.05), 2.0)));
			c *= 1.0 - 0.2 * exp(-pow(ax / 0.007, 2.0)) * smoothstep(1.8, 1.74, rp.y);
			float od = open_d(rp);
			c *= 1.0 - 0.34 * smoothstep(0.014, 0.0, od) * step(rp.y, 1.875);
		} else {
			c = mix(c, c * vec3(1.02, 0.93, 0.9), 0.4 * smoothstep(1.07, 1.1, ax));
			// (the nails: a touch lighter)
		}
		emit = vec3(0.0);
		metal = 0.0;
	}
	if (lum >= 0.0) {
		c = sq_gold(lum);
		metal = 0.45;
		rough = part > 5.5 && vc.a > 0.75 ? 0.24 : 0.4;
		spec = 0.5;
		emit = c * 0.42;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	EMISSION = pow(clamp(emit, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	if (skin) {
		BACKLIGHT = pow(max(skin_col * vec3(0.6, 0.36, 0.28) * 0.22, vec3(0.0)), vec3(2.2));
		RIM = 0.22;
		RIM_TINT = 0.5;
	}
}
"""
