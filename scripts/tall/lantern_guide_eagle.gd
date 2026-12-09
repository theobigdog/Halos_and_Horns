# The Lantern Guide's golden eagle: his hunting companion, perched on the falconer's pad over his right shoulder (Ted:
# "can we make it look like a human-bonded flying hunting companion... Maybe a golden eagle to match the other golden
# highlights?"). Rebuilt from scratch (Dec 9): the first one read as a blocky owl.
#   - The body, neck and head are ONE smooth surface: an SDF (smooth-unioned ellipsoids and cones: a forward-leaning
#     teardrop body, full breast, broad shoulders, feathered thighs, a thick hackled neck, a long FLAT-topped head with
#     a brow ridge over each eye) sampled in rings round a spine (rays from the spine out to the surface) with a cap at
#     each end. No seams, no facets.
#   - The folded wings are shells wrapped onto that surface (rays from the wing's own axis, pushed out to a set height
#     over the body and tail SDF), thick at the shoulder's coverts, lying along the body; past the body the primaries
#     carry on as a band over the tail and cross behind it, the left wing over the right. Primary tips are cut out in
#     the shader.
#   - A long tail under them, a big hooked beak (dark horn, yellow cere with a nostril, a yellow gape line back under
#     the eye), amber-irised eyes under the brows, feathered legs to yellow scaly toes and black talons gripping the pad
#     (the toes follow the pad's curve).
#   - The shader draws every feather: overlapping scalloped rows (log-spaced, so they grow from tiny on the crown to
#     big on the body with no seam), a little bump and sheen; the golden-tawny crown, nape and hackles streaked with
#     dark shafts; a darker face; tawny trousers; coverts with a golden-tawny wash; long dark flight feathers.
# Alive in its shader, from TIME on its own clock: it breathes, looks round in quick turns and holds, cocks and dips
# its head, blinks, flicks its tail, and now and then rouses (feathers lift and shake, wings shift). Breathing and the
# rouse are ONE smooth field moving every part by its rest position (so nothing passes through anything); the head
# turn twists the neck above the shoulders only. Each eagle gets its own time (`phase`, from a fixed-seed
# RandomNumberGenerator stepped once an eagle, a material per phase, six at most): two eagles never move in step.
# Rigid on the chest bone (with its own frame): the pad under its feet is all chest at the perch, so it never sinks
# into the pad as he runs. Built in its own frame (y up from the perch, +z its front), then set on the perch, turned
# out a little. About 4,000 triangles.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const YAW := -0.3              # turned this much toward his right (radians about up)
const SIZE := 1.2
const SHIFT := Vector3(-0.008, -0.001, 0.0)     # (model space) a little further out along the pad, clear of his hair

# Written as seen (sRGB); sent as plain vectors (a Color into a vec3 uniform arrives darker) and turned linear once.
const PALETTE := {
	"dark": "#1d1209", "brown": "#3f2817", "rufous": "#5a381f", "tawny": "#9c6d38", "gold": "#cf9f4e",
	"gold_hi": "#eccb84", "pale": "#c9b392", "horn": "#5e5a57", "beak": "#1f1c1b", "yellow": "#e8b632",
	"talon": "#141110", "iris": "#45220a", "iris_hi": "#8f5519", "lid": "#3b3532",
}

# Part ids (CUSTOM0.w)
const P_BODY := 0.0     # UV = (round from the breast's middle, down from the crown) in m
const P_WING := 1.0     # UV = (across from the leading edge, along from the shoulder) in m, UV2 = (u, v) 0..1,
                        # COLOR.r its side (1 left), COLOR.a 1 the top, 0 underneath, 0.5 an edge
const P_TAIL := 2.0     # UV2.x along (0 root, 1 tip)
const P_BEAK := 3.0     # UV.y along (0 base, 1 the hook), UV.x round
const P_JAW := 4.0
const P_FOOT := 5.0
const P_TALON := 6.0
const P_EYE := 7.0
const P_LEG := 8.0

const EYE := Vector3(0.0278, 0.3728, 0.0725)
const EYE_R := 0.0108
# The head is designed at one size and drawn HS times bigger about HA (the top of the neck).
const HA := Vector3(0, 0.345, 0.03)
const HS := 1.27
const HD_OFF := Vector3(0, -0.014, 0.004)    # (and set this much lower: a shorter neck)


static func _hd(v: Vector3) -> Vector3:
	return HA + (v - HA) * HS + HD_OFF

static var _cache := {}
static var _count := 0


static func add(sk: Skeleton3D, perch: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4096 + _count * 7919
	_count += 1
	var phase := snappedf(rng.randf() * 100.0, 100.0 / 6.0)
	var att := BoneAttachment3D.new()
	att.bone_name = "chest"
	att.name = "LG_EagleMount"
	sk.add_child(att)
	var mi := MeshInstance3D.new()
	mi.name = "LG_Eagle"
	mi.mesh = _mesh()
	mi.material_override = material(phase)
	mi.transform = K.space("chest") * Transform3D(Basis(Vector3.UP, YAW).scaled(Vector3.ONE * SIZE), perch + SHIFT)
	att.add_child(mi)


# ================================================================ the shape (its own frame, an SDF)

static func _ell(q: Vector3, r: Vector3) -> float:
	var k0 := Vector3(q.x / r.x, q.y / r.y, q.z / r.z).length()
	var k1 := Vector3(q.x / (r.x * r.x), q.y / (r.y * r.y), q.z / (r.z * r.z)).length()
	return k0 * (k0 - 1.0) / maxf(k1, 1e-9)


# q in a frame leaning forward by a (its y up the lean)
static func _lean(q: Vector3, a: float) -> Vector3:
	return Vector3(q.x, q.y * cos(a) + q.z * sin(a), -q.y * sin(a) + q.z * cos(a))


static func _cone(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return (p - (a + ab * t)).length() - lerpf(ra, rb, t)


static func _smin(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


static func _smax(a: float, b: float, k: float) -> float:
	return -_smin(-a, -b, k)


static func head_sd(p0: Vector3) -> float:
	var p := HA + (p0 - HA - HD_OFF) / HS
	var h := _ell(p - Vector3(0, 0.371, 0.046), Vector3(0.0355, 0.035, 0.053))
	# a flat crown, the forehead falling away to the cere
	h = _smax(h, p.y - 0.398 + 4.0 * p.x * p.x + 0.3 * maxf(p.z - 0.066, 0.0), 0.014)
	# the brow ridge over each eye (the fierce look; an owl's head is round)
	var xs := absf(p.x)
	return _smin(h, _ell(Vector3(xs - 0.0225, p.y - 0.3835, p.z - 0.0755), Vector3(0.0135, 0.0085, 0.027)), 0.008) * HS


static func body_sd(p: Vector3) -> float:
	# a teardrop body leaning forward, the breast fuller, broad shoulders
	var d := _ell(_lean(p - Vector3(0, 0.165, -0.02), 0.36), Vector3(0.056, 0.115, 0.07))
	d = _smin(d, _ell(p - Vector3(0, 0.218, 0.022), Vector3(0.066, 0.072, 0.06)), 0.03)
	d = _smin(d, _ell(p - Vector3(0, 0.256, -0.02), Vector3(0.077, 0.044, 0.056)), 0.028)
	# the lower back into the tail's root
	d = _smin(d, _cone(p, Vector3(0, 0.11, -0.042), Vector3(0, 0.04, -0.074), 0.04, 0.025), 0.02)
	# the feathered thighs ("trousers"), down to the toes
	d = _smin(d, _ell(Vector3(absf(p.x) - 0.027, p.y - 0.07, p.z - 0.014), Vector3(0.029, 0.056, 0.035)), 0.032)
	# a thick neck (the hackles)
	d = _smin(d, _cone(p, Vector3(0, 0.262, -0.004), Vector3(0, 0.338, 0.028), 0.05, 0.04), 0.022)
	return _smin(d, head_sd(p), 0.022)


# The tail: a flat fan along its path, its edges a little forward (a shallow curve seen from behind).
const TAIL := [Vector3(0, 0.062, -0.066), Vector3(0, -0.02, -0.097), Vector3(0, -0.098, -0.126), Vector3(0, -0.152, -0.144)]
const TAIL_CURVE := 0.005


static func _tail_w(t: float) -> Vector2:
	return Vector2(lerpf(0.022, 0.046, t), lerpf(0.0068, 0.0026, t))


static func _seg_front(a: Vector3, b: Vector3) -> Vector3:
	var tg := (b - a).normalized()
	return (Vector3.BACK - tg * tg.dot(Vector3.BACK)).normalized()


static var _tail_lens := []
static var _tail_total := 0.0


static func tail_sd(p: Vector3) -> float:
	if _tail_lens.is_empty():
		for i in TAIL.size() - 1:
			var l: float = ((TAIL[i + 1] as Vector3) - (TAIL[i] as Vector3)).length()
			_tail_lens.append(l)
			_tail_total += l
	var lens := _tail_lens
	var total := _tail_total
	var best := 1e9
	var acc := 0.0
	for i in TAIL.size() - 1:
		var a: Vector3 = TAIL[i]
		var b: Vector3 = TAIL[i + 1]
		var ab := b - a
		var raw := (p - a).dot(ab) / ab.length_squared()
		var s := clampf(raw, 0.0, 1.0)
		var tg := ab.normalized()
		var fr := _seg_front(a, b)
		var t := (acc + s * float(lens[i])) / total
		var w := _tail_w(t)
		var q := p - (a + ab * s)
		var qx := q.x
		var qf := q.dot(fr) - TAIL_CURVE * minf(qx * qx / (w.x * w.x), 1.0)
		var rr := w.y * 0.95
		var q2 := Vector2(absf(qx) - (w.x - rr), absf(qf) - (w.y - rr))
		var d := Vector2(maxf(q2.x, 0.0), maxf(q2.y, 0.0)).length() + minf(maxf(q2.x, q2.y), 0.0) - rr
		# past the ends: rounded off
		var beyond := 0.0
		if (i == 0 and raw < 0.0) or (i == TAIL.size() - 2 and raw > 1.0):
			beyond = absf(q.dot(tg))
		best = minf(best, maxf(d, beyond))
		acc += float(lens[i])
	return best


static func _wrap(p: Vector3, tail: bool) -> float:
	return minf(body_sd(p), tail_sd(p)) if tail else body_sd(p)


static func _grad(p: Vector3, tail: bool) -> Vector3:
	var e := 0.0006
	return Vector3(_wrap(p + Vector3(e, 0, 0), tail) - _wrap(p - Vector3(e, 0, 0), tail),
			_wrap(p + Vector3(0, e, 0), tail) - _wrap(p - Vector3(0, e, 0), tail),
			_wrap(p + Vector3(0, 0, e), tail) - _wrap(p - Vector3(0, 0, e), tail)).normalized()


# How far from o along dir the surface `off` outside the shape lies: from inside, the first crossing out; from
# outside, the first met coming in from `far` (0 if none).
static func _cast(o: Vector3, dir: Vector3, off: float, tail: bool, far := 0.16) -> float:
	var d0 := _wrap(o, tail) - off
	var lo := 0.0
	var hi := 0.0
	if d0 < 0.0:
		var t := 0.0
		var d := d0
		while true:
			var t2 := t + maxf(-d * 0.6, 0.0008)
			if t2 > 0.3:
				return 0.3
			var d2 := _wrap(o + dir * t2, tail) - off
			if d2 >= 0.0:
				lo = t
				hi = t2
				break
			t = t2
			d = d2
		for k in 12:
			var m := (lo + hi) * 0.5
			if _wrap(o + dir * m, tail) - off < 0.0:
				lo = m
			else:
				hi = m
		return (lo + hi) * 0.5
	var t := far
	var d := _wrap(o + dir * t, tail) - off
	if d <= 0.0:
		return far
	while true:
		var t2 := t - maxf(d * 0.6, 0.0008)
		if t2 <= 0.0:
			return 0.0
		var d2 := _wrap(o + dir * t2, tail) - off
		if d2 <= 0.0:
			lo = t2
			hi = t
			break
		t = t2
		d = d2
	for k in 12:
		var m := (lo + hi) * 0.5
		if _wrap(o + dir * m, tail) - off <= 0.0:
			lo = m
		else:
			hi = m
	return (lo + hi) * 0.5


# Points along a path at the given arc lengths, with their tangents.
static func _along(path: Array, ss: Array) -> Array:
	var cum := [0.0]
	for i in path.size() - 1:
		cum.append(float(cum[-1]) + ((path[i + 1] as Vector3) - (path[i] as Vector3)).length())
	var out := []
	var k := 0
	for s: float in ss:
		while k < path.size() - 2 and float(cum[k + 1]) < s:
			k += 1
		var f := clampf((s - float(cum[k])) / maxf(float(cum[k + 1]) - float(cum[k]), 1e-9), 0.0, 1.0)
		var p: Vector3 = (path[k] as Vector3).lerp(path[k + 1], f)
		var tg: Vector3 = ((path[mini(k + 2, path.size() - 1)] as Vector3) - (path[maxi(k - 1, 0)] as Vector3)).normalized()
		out.append([p, tg])
	return out


static func _arc(path: Array) -> float:
	var l := 0.0
	for i in path.size() - 1:
		l += ((path[i + 1] as Vector3) - (path[i] as Vector3)).length()
	return l


# The front (toward +z) square to a tangent in the yz plane.
static func _front(tg: Vector3) -> Vector3:
	return (Vector3.BACK - tg * tg.dot(Vector3.BACK)).normalized()


# A sheet of quads: rows of points, out(i, j, centre) says which way each quad faces.
static func _sheet(b, rows: Array, uvs: Array, uv2s: Array, outf: Callable) -> void:
	var n: int = rows[0].size()
	var ids := []
	for i in rows.size():
		var r := []
		for j in n:
			r.append(b.add(rows[i][j], uvs[i][j], uv2s[i][j]))
		ids.append(r)
	for i in rows.size() - 1:
		for j in n - 1:
			var cen: Vector3 = ((rows[i][j] as Vector3) + (rows[i][j + 1] as Vector3) + (rows[i + 1][j + 1] as Vector3)
					+ (rows[i + 1][j] as Vector3)) * 0.25
			var o: Vector3 = outf.call(i, j, cen)
			b.tri(ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], o)
			b.tri(ids[i][j], ids[i + 1][j + 1], ids[i + 1][j], o)


# ================================================================ the bird

static func _mesh() -> ArrayMesh:
	if _cache.has("mesh"):
		return _cache["mesh"]
	var b := K.Bag.new()
	b.use(["chest"])
	_body(b)
	for s: float in [-1.0, 1.0]:
		_wing(b, s)
	_tail(b)
	_beak(b)
	_eyes(b)
	_legs(b)
	_cache["mesh"] = b.commit_rigid()
	return _cache["mesh"]


# ---- the body, neck and head: one surface, in rings round the spine, a cap at each end
const SPINE := [Vector3(0, 0.045, -0.066), Vector3(0, 0.105, -0.045), Vector3(0, 0.175, -0.019), Vector3(0, 0.245, 0.0),
		Vector3(0, 0.302, 0.016), Vector3(0, 0.343, 0.031), Vector3(0, 0.371, 0.046)]
const AROUND := 24


static func _body(b) -> void:
	var sp := SPINE.duplicate()
	sp[-1] = _hd(sp[-1])
	var path := K.spline(sp, 90)
	var L := _arc(path)
	var ss := []
	var s := 0.0
	while s < L - 0.004:
		ss.append(s)
		s += lerpf(0.0165, 0.0088, smoothstep(L - 0.12, L - 0.07, s))
	ss.append(L)
	var spine := _along(path, ss)
	var rows := []
	# the bottom cap (the vent), from its pole
	var p0: Vector3 = spine[0][0]
	var t0: Vector3 = spine[0][1]
	for th: float in [0.0, 35.0, 65.0]:
		rows.append(_cap_row(p0, -t0, _front(t0), deg_to_rad(th)))
	for e in spine:
		var p: Vector3 = e[0]
		var tg: Vector3 = e[1]
		rows.append(_cap_row(p, tg, _front(tg), PI * 0.5))
	# the top cap (the crown), to its pole
	var pe: Vector3 = spine[-1][0]
	var te: Vector3 = spine[-1][1]
	for th: float in [72.0, 54.0, 36.0, 18.0, 0.0]:
		rows.append(_cap_row(pe, te, _front(te), deg_to_rad(th)))
	# UVs: round from the breast's middle (the same both ways), down from the crown
	var n := AROUND
	var uvs := []
	for i in rows.size():
		var row: Array = rows[i]
		var cum := [0.0]
		for j in n - 1:
			cum.append(float(cum[-1]) + ((row[j + 1] as Vector3) - (row[j] as Vector3)).length())
		var lr: float = float(cum[-1]) + ((row[0] as Vector3) - (row[n - 1] as Vector3)).length()
		var r := []
		for j in n:
			r.append(Vector2(minf(float(cum[j]), lr - float(cum[j])), 0.0))
		uvs.append(r)
	for j in n:
		var dn := 0.0
		for i in range(rows.size() - 1, -1, -1):
			if i < rows.size() - 1:
				dn += ((rows[i + 1][j] as Vector3) - (rows[i][j] as Vector3)).length()
			var w: Vector2 = uvs[i][j]
			w.y = dn
			uvs[i][j] = w
	b.paint(Color(1, 1, 1, 1), P_BODY)
	b.group()
	b.grid(rows, func(q: Vector3) -> Vector3: return _grad(q, false), true, uvs)


# A ring of surface points round p: th from the axis ax (PI/2: the plane square to it), the ring starting at the front.
static func _cap_row(p: Vector3, ax: Vector3, fr: Vector3, th: float) -> Array:
	var side := ax.cross(fr).normalized()
	if side.x < 0.0:
		side = -side
	var row := []
	for j in AROUND:
		var ph := TAU * j / AROUND
		var dir := (ax * cos(th) + (fr * cos(ph) + side * sin(ph)) * sin(th)).normalized()
		row.append(p + dir * _cast(p, dir, 0.0, false))
	return row


# ---- the folded wings: shells wrapped on the body (and over the tail past it)
const WING_AXIS := [Vector3(0, 0.292, 0.006), Vector3(0, 0.215, -0.016), Vector3(0, 0.13, -0.04), Vector3(0, 0.05, -0.068),
		Vector3(0, -0.035, -0.1), Vector3(0, -0.118, -0.13)]
const WU := 20
const WV := 8
const WVI := 3
# where each row of the wing starts and ends round its axis (degrees from the front toward its side)
const PHI_LO := [[0.0, 40.0], [0.15, 52.0], [0.3, 66.0], [0.45, 80.0], [0.6, 106.0], [0.75, 140.0], [0.9, 160.0], [1.0, 168.0]]
const PHI_HI := [[0.0, 148.0], [0.15, 165.0], [0.3, 175.0], [0.45, 182.0], [0.6, 188.0], [0.75, 192.0], [0.9, 192.0], [1.0, 189.0]]
const OFF_IN := 0.0009


# How thick the wing stands at (u, v): the coverts bulk up the shoulder toward the leading edge; nothing at the root.
static func _thick(u: float, v: float) -> float:
	var bulge := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.3, 0.6, u)) * smoothstep(0.0, 0.16, v) * (1.0 - smoothstep(0.35, 0.9, v))
	return (0.0036 + 0.0135 * bulge) * smoothstep(0.0, 0.1, u)


# The left wing lies over the right where they meet behind: its back edge lifted, the right's kept thin and low.
static func _lift(s: float, phi_deg: float) -> float:
	return 0.0055 * smoothstep(160.0, 176.0, phi_deg) if s > 0.0 else 0.0


static func _thin(s: float, phi_deg: float) -> float:
	return 1.0 if s > 0.0 else 1.0 - 0.5 * smoothstep(170.0, 180.0, phi_deg)


static func _wing(b, s: float) -> void:
	var path := K.spline(WING_AXIS, 60)
	var L := _arc(path)
	var ss := []
	for i in WU + 1:
		ss.append(L * i / WU)
	var ax := _along(path, ss)
	var outer := []
	var inner := []
	var ouv := []
	var ouv2 := []
	var iuv := []
	var iuv2 := []
	for i in WU + 1:
		var u := float(i) / WU
		var a: Vector3 = ax[i][0]
		var fr := _front(ax[i][1])
		var c := 0.1 * smoothstep(0.45, 0.85, u)
		var o := a + fr * c
		var rmin := c + 0.009 * smoothstep(0.4, 0.6, u)
		var lo := K.profile(PHI_LO, u)
		var hi := K.profile(PHI_HI, u)
		for pass_i in 2:
			var nv := WV if pass_i == 0 else WVI
			var row := []
			var r2 := []
			for j in nv + 1:
				var v := float(j) / nv
				var phd := lerpf(lo, hi, v)
				var ph := deg_to_rad(phd)
				var dir := fr * cos(ph) + Vector3(s, 0, 0) * sin(ph)
				var lift := _lift(s, phd)
				var t_in := maxf(_cast(o, dir, OFF_IN + lift, true), rmin + lift)
				var p := o + dir * t_in
				if pass_i == 0:
					var th := _thick(u, v) * _thin(s, phd)
					var t_out := maxf(_cast(o, dir, OFF_IN + lift + th, true), t_in + th)
					p = o + dir * t_out
				row.append(p)
				r2.append(Vector2(u, v))
			if pass_i == 0:
				outer.append(row)
				ouv2.append(r2)
			else:
				inner.append(row)
				iuv2.append(r2)
	# metres across (from the leading edge) and along (from the shoulder), for the feathers
	var along := [0.0]
	for i in WU:
		along.append(float(along[-1]) + ((outer[i + 1][WV / 2] as Vector3) - (outer[i][WV / 2] as Vector3)).length())
	for pass_i in 2:
		var rows: Array = outer if pass_i == 0 else inner
		var dst: Array = ouv if pass_i == 0 else iuv
		for i in rows.size():
			var r := [Vector2(0.0, along[i])]
			for j in range(1, rows[i].size()):
				r.append(Vector2((r[-1] as Vector2).x + ((rows[i][j] as Vector3) - (rows[i][j - 1] as Vector3)).length(), along[i]))
			dst.append(r)
	var side01 := 1.0 if s > 0.0 else 0.0
	b.paint(Color(side01, 0, 0, 1.0), P_WING)
	b.group()
	_sheet(b, outer, ouv, ouv2, func(_i: int, _j: int, q: Vector3) -> Vector3: return _grad(q, true))
	b.paint(Color(side01, 0, 0, 0.0), P_WING)
	b.group()
	_sheet(b, inner, iuv, iuv2, func(_i: int, _j: int, q: Vector3) -> Vector3: return -_grad(q, true))
	# its two long edges (the root closes by itself: no thickness there)
	b.paint(Color(side01, 0, 0, 0.5), P_WING)
	for e in 2:
		var jo := 0 if e == 0 else WV
		var ji := 0 if e == 0 else WVI
		var jn := 1 if e == 0 else WV - 1
		var rows := [[], []]
		var uv1 := [[], []]
		var uv2 := [[], []]
		for i in WU + 1:
			rows[0].append(outer[i][jo])
			rows[1].append(inner[i][ji])
			uv1[0].append(ouv[i][jo])
			uv1[1].append(ouv[i][jo])
			uv2[0].append(ouv2[i][jo])
			uv2[1].append(ouv2[i][jo])
		b.group()
		_sheet(b, rows, uv1, uv2, func(_r: int, i: int, _q: Vector3) -> Vector3:
			return (outer[i][jo] as Vector3) - (outer[i][jn] as Vector3))


# ---- the tail: a flat fan under the wingtips (matches tail_sd)
static func _tail(b) -> void:
	var path := K.spline(TAIL, 24)
	var L := _arc(path)
	var ss := []
	for i in 8:
		ss.append(L * i / 7.0)
	var pts := _along(path, ss)
	var rings := []
	var u2 := []
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		var c: Vector3 = pts[i][0]
		var fr := _front(pts[i][1])
		var w := _tail_w(t) * 0.97
		var ring := []
		for j in 12:
			var a := TAU * j / 12.0
			var cx := signf(cos(a)) * pow(absf(cos(a)), 0.4)
			var sz := signf(sin(a)) * pow(absf(sin(a)), 0.8)
			var x := w.x * cx
			ring.append(c + Vector3(x, 0, 0) + fr * (w.y * sz + TAIL_CURVE * minf(x * x / (w.x * w.x), 1.0)))
		rings.append(ring)
		u2.append(Vector2(t, 0.0))
	b.paint(Color(1, 1, 1, 1), P_TAIL)
	b.group()
	b.tube(rings, true, u2)


# ---- the beak: the upper mandible hooked down over the lower, deep at the base
const BEAK := [Vector3(0, 0.369, 0.086), Vector3(0, 0.3705, 0.101), Vector3(0, 0.367, 0.1155), Vector3(0, 0.3585, 0.1265),
		Vector3(0, 0.3465, 0.1315), Vector3(0, 0.335, 0.129)]
# how far the cutting edge hangs below the culmen's middle line along it
const BEAK_DOWN := [[0.0, 0.0155], [0.2, 0.0175], [0.4, 0.016], [0.6, 0.0115], [0.8, 0.005], [1.0, 0.0012]]
const JAW := [Vector3(0, 0.3525, 0.084), Vector3(0, 0.352, 0.099), Vector3(0, 0.3495, 0.112), Vector3(0, 0.3455, 0.1225)]


static func _beak(b) -> void:
	var bp := []
	for q: Vector3 in BEAK:
		bp.append(_hd(q))
	var path := K.spline(bp, 8)
	var n := path.size()
	b.paint(Color(1, 1, 1, 1), P_BEAK)
	b.group()
	b.sweep(path, Vector3.UP, 10, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var a := TAU * j / 10.0
		var w := (0.0135 * pow(1.0 - t, 0.7) + 0.0012) * HS
		var up := (0.009 * (1.0 - t) + 0.001) * HS
		var dn := K.profile(BEAK_DOWN, t) * HS
		var sn := sin(a)
		var x := w * cos(a) * ((1.0 + 0.55 * sn) if sn < 0.0 else 1.0)
		return Vector2(x, up * sn if sn > 0.0 else dn * sn), true)
	var jq := []
	for q: Vector3 in JAW:
		jq.append(_hd(q))
	var jp := K.spline(jq, 5)
	var jn := jp.size()
	b.paint(Color(1, 1, 1, 1), P_JAW)
	b.group()
	b.sweep(jp, Vector3.UP, 8, func(i: int, j: int) -> Vector2:
		var t := float(i) / (jn - 1)
		var a := TAU * j / 8.0
		var w := (0.0108 * pow(1.0 - t, 0.6) + 0.001) * HS
		var sn := sin(a)
		return Vector2(w * cos(a), ((0.0045 * (1.0 - t) + 0.0025) * sn if sn > 0.0 else (0.0058 * (1.0 - t) + 0.0008) * sn) * HS), true)


static func _eyes(b) -> void:
	b.paint(Color(1, 1, 1, 1), P_EYE)
	for s: float in [-1.0, 1.0]:
		b.group()
		b.blob(_hd(Vector3(EYE.x * s, EYE.y, EYE.z)), 6, 10, func(d: Vector3) -> Vector3: return d * EYE_R * HS)


# ---- the legs, feathered to the toes ("booted": a golden eagle's are), the toes gripping the pad round his shoulder
# The pad falls away under the feet: in front quickly (round his upper arm), behind slowly. In its frame, eagle units.
static func _pad_drop(x: float, z: float) -> float:
	var dz := 0.2955 * x + 0.955 * z    # (toward his front: its frame is turned YAW from his)
	return dz * dz / (2.0 * (0.058 if dz > 0.0 else 0.14))


static func _legs(b) -> void:
	for s: float in [-1.0, 1.0]:
		b.paint(Color(1, 1, 1, 1), P_LEG)
		b.group()
		b.round_tube(K.spline([Vector3(0.028 * s, 0.07, 0.016), Vector3(0.026 * s, 0.04, 0.021), Vector3(0.023 * s, 0.012, 0.026)], 4),
				Vector3.FORWARD, 8, func(t: float) -> float: return lerpf(0.016, 0.0112, t))
		var f0 := Vector3(0.023 * s, 0.0, 0.026)
		# three toes forward (spread), the hallux back; each ends in a black talon curving down into the pad
		for td: Array in [[-0.5, 0.032, 1.0], [0.0, 0.037, 1.05], [0.5, 0.03, 1.0], [PI, 0.024, 1.3]]:
			var yaw: float = float(td[0]) * s if float(td[0]) != PI else PI
			var ln: float = td[1]
			var dv := Vector3(sin(yaw), 0, cos(yaw))
			var pts := []
			for kk in 4:
				var u := float(kk) / 3.0
				var q := f0 + dv * ln * u
				q.y = 0.0055 + 0.004 * (1.0 - u) - _pad_drop(q.x, q.z)
				pts.append(q)
			b.paint(Color(1, 1, 1, 1), P_FOOT)
			b.group()
			b.round_tube(pts, Vector3.UP, 5, func(t: float) -> float: return 0.0058 * (1.0 - 0.25 * t), false)
			var e: Vector3 = pts[3]
			var k: float = td[2]
			var dn := Vector3.DOWN
			b.paint(Color(1, 1, 1, 1), P_TALON)
			b.group()
			b.round_tube(K.spline([e - dv * 0.002, e + dv * 0.007 * k + dn * 0.002 * k, e + dv * 0.0095 * k + dn * 0.01 * k,
					e + dv * 0.006 * k + dn * 0.0165 * k], 4), dv.cross(Vector3.UP), 4,
					func(t: float) -> float: return (0.0044 * (1.0 - t) + 0.0004) * (1.1 if k > 1.0 else 1.0), false)


# ================================================================ the material

static func material(phase: float) -> ShaderMaterial:
	var params := {"phase": phase}
	for k in PALETTE:
		var c := Color(PALETTE[k])
		params[k + "_col"] = Vector3(c.r, c.g, c.b)
	return K.material("lantern_guide_eagle", SHADER, params)


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 dark_col; uniform vec3 brown_col; uniform vec3 rufous_col; uniform vec3 tawny_col; uniform vec3 gold_col;
uniform vec3 gold_hi_col; uniform vec3 pale_col; uniform vec3 horn_col; uniform vec3 beak_col; uniform vec3 yellow_col;
uniform vec3 talon_col; uniform vec3 iris_col; uniform vec3 iris_hi_col; uniform vec3 lid_col;
uniform float phase;
uniform vec4 pose = vec4(0.0);     // (review renders) w > 0.5 holds the head's yaw, cock and the rouse at x, y, z
varying vec3 lp;
varying float part;
varying vec2 fuv;
varying vec2 fuv2;
varying vec4 vc;

const vec3 NECK = vec3(0.0, 0.31, 0.02);
const vec3 EYE = vec3(0.0278, 0.3728, 0.0725);
const vec3 HA = vec3(0.0, 0.345, 0.03);
const float HS = 1.27;
const vec3 HD_OFF = vec3(0.0, -0.014, 0.004);

uint hu(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float hf(float n) { return float(hu(uint(int(floor(n)) + 100000))) / 4294967295.0; }
float h2(vec2 c) { ivec2 i = ivec2(floor(c)) + ivec2(50000); return float(hu(uint(i.x) * 73856093u ^ hu(uint(i.y) * 19349663u))) / 4294967295.0; }
float h3(vec3 p) { ivec3 i = ivec3(floor(p)) + ivec3(50000); return float(hu(uint(i.x) * 73856093u ^ hu(uint(i.y) * 19349663u ^ hu(uint(i.z) * 83492791u)))) / 4294967295.0; }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 rot_x(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c); }
vec3 rot_y(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c); }
vec3 rot_z(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z); }

// holds, then a quick turn to the next: one value (-1..1) a look, from a hash
float look(float t, float per, float seed) {
	float k = floor(t / per);
	float f = fract(t / per);
	float a0 = hf(k * 7.0 + seed) * 2.0 - 1.0;
	float a1 = hf((k + 1.0) * 7.0 + seed) * 2.0 - 1.0;
	return mix(a0, a1, smoothstep(0.88, 0.95, f));
}

float rouse_at(float t) {
	float rc = floor(t / 18.0);
	float rt = t - rc * 18.0 - hf(rc * 3.0 + 5.0) * 5.0;
	return smoothstep(0.0, 0.3, rt) * (1.0 - smoothstep(1.1, 1.7, rt));
}

void vertex() {
	lp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	fuv = UV;
	fuv2 = UV2;
	vc = COLOR;
	float t = TIME + phase;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float rouse = rouse_at(t);
	float tw = t + 0.5 * sin(t * 0.31);
	float yaw = -0.2 + 0.5 * look(tw, 2.7, 3.0) - 0.85 * smoothstep(0.55, 0.9, look(tw + 0.9, 6.1, 29.0));
	yaw = clamp(yaw + rouse * 0.14 * sin(t * 34.0), -1.25, 0.42);
	float ck = look(tw + 1.3, 3.9, 11.0);
	float cock = 0.3 * sign(ck) * ck * ck;
	float pitch = 0.17 * max(look(tw + 2.1, 3.3, 41.0), -0.35);
	if (pose.w > 0.5) { yaw = pose.x; cock = pose.y; rouse = pose.z; pitch = 0.0; }
	// breathing and the rouse: the body swells out from its middle. One field for every part (by rest position), so
	// nothing passes through anything.
	float br = 0.5 + 0.5 * sin(t * 1.7);
	float zc = -0.02 + 0.3 * (lp.y - 0.17);
	vec2 rd = vec2(lp.x, lp.z - zc);
	float rl = length(rd);
	vec2 rdir = rl > 0.0001 ? rd / rl : vec2(0.0);
	float wb = smoothstep(0.04, 0.12, lp.y) * (1.0 - smoothstep(0.27, 0.33, lp.y));
	float sh = 0.5 + 0.5 * sin(t * 41.0 + lp.y * 90.0);
	float swell = 0.0016 * br * wb * (0.5 + 0.5 * max(rdir.y, 0.0)) + rouse * (0.0022 + 0.0024 * sh) * smoothstep(0.03, 0.12, lp.y);
	v.xz += rdir * swell;
	// the wings lift off the body a little as it rouses
	if (part > 0.5 && part < 1.5) {
		float side = vc.r * 2.0 - 1.0;
		v.x += side * rouse * 0.007 * (1.0 - smoothstep(0.12, 0.32, lp.y)) * (0.6 + 0.4 * sh);
	}
	// the tail: a flick now and then, fanned in the rouse (in its own plane, under the wingtips)
	if (part > 1.5 && part < 2.5) {
		float k = clamp(-(lp.y - 0.04) / 0.19, 0.0, 1.0);
		float fc = floor(t / 7.0);
		float ft = t - fc * 7.0 - hf(fc + 9.0) * 4.0;
		float flick = smoothstep(0.0, 0.1, ft) * (1.0 - smoothstep(0.5, 0.9, ft));
		v.x = v.x * (1.0 + 0.25 * rouse * k) + 0.006 * k * k * sin(ft * 22.0) * flick;
	}
	// the head: quick looks and holds, a cock and a dip now and then; the neck twists under it
	float hw = smoothstep(0.295, 0.335, lp.y);
	if (hw > 0.0) {
		vec3 q = v - NECK;
		q = rot_z(q, cock * hw); n = rot_z(n, cock * hw);
		q = rot_x(q, pitch * hw); n = rot_x(n, pitch * hw);
		q = rot_y(q, yaw * hw); n = rot_y(n, yaw * hw);
		v = NECK + q;
	}
	VERTEX = v;
	NORMAL = n;
}

// Feathers in staggered rows, tips toward +y (g in cells; hw the feather's half width). Returns how far inside the
// top-most feather's outline (0 on it, 1 its middle; -1 in a gap, the layer beneath shows): h runs 0 (where it comes
// out from under the row above) to 1 (its tip); id its hash; sx across it (-1..1).
float plume(vec2 g, float hw, out float h, out float id, out float sx) {
	float best = -1e9;
	float e = -1.0;
	h = 0.0; id = 0.0; sx = 0.0;
	float r0 = floor(g.y);
	for (int k = 0; k < 2; k++) {
		float r = r0 - float(k);
		float off = 0.5 * mod(r, 2.0);
		float c0 = floor(g.x - off);
		for (int m = -1; m <= 1; m++) {
			float col = c0 + float(m);
			float hh = h2(vec2(col, r));
			float hj = fract(hh * 37.13);
			vec2 c = vec2(col + 0.5 + off + (hh - 0.5) * 0.26, r + 0.42 + (hj - 0.5) * 0.24);
			vec2 d = (g - c) / (vec2(hw, 0.98) * (0.9 + 0.2 * hj));
			float L = length(d);
			float pri = -r * 8.0 + hh;
			if (L < 1.0 && pri > best) {
				best = pri; e = 1.0 - L; h = clamp(0.5 + 0.5 * d.y, 0.0, 1.0); id = hh; sx = d.x;
			}
		}
	}
	return e;
}

// rows of feathers growing from size s0 by k a metre of y up to s1 (rows log-spaced while growing: no seams)
vec2 grow(vec2 c, float s0, float k, float s1, out float s) {
	float y1 = (s1 - s0) / k;
	s = min(s0 + k * max(c.y, 0.0), s1);
	float gy = c.y < y1 ? log(s0 + k * max(c.y, 0.0)) / k : log(s1) / k + (c.y - y1) / s1;
	return vec2(c.x / s, gy);
}

vec3 bumped(vec3 nv, vec3 pos, float H) {
	vec3 dpx = dFdx(pos);
	vec3 dpy = dFdy(pos);
	float dhx = dFdx(H);
	float dhy = dFdy(H);
	vec3 r1 = cross(dpy, nv);
	vec3 r2 = cross(nv, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
	return normalize(abs(det) * nv - grad);
}

void fragment() {
	vec3 nv = normalize(NORMAL);
	vec3 c = brown_col;
	float rough = 0.62;
	float spec = 0.32;
	float rim = 0.22;
	float H = 0.0;
	float hs = 0.0;
	float t = TIME + phase;
	if (part < 0.5 || part > 7.5) {
		// ---- body, neck, head, legs: small feathers in overlapping rows
		float dface = 0.0;
		float gm = 0.0;
		float trousers = 0.0;
		vec2 cc = fuv;
		if (part > 7.5) {
			// the feathered tarsus: round it, down it (in m)
			cc = vec2(fuv.x * 0.075, 0.16 + fuv.y * 0.07);
			trousers = 1.0;
		} else {
			vec3 hp = HA + (lp - HA - HD_OFF) / HS;
			float facef = smoothstep(0.052, 0.07, hp.z) * (1.0 - smoothstep(0.379, 0.388, hp.y)) * smoothstep(0.32, 0.34, hp.y);
			float throat = smoothstep(0.035, 0.06, hp.z) * smoothstep(0.3, 0.33, hp.y) * (1.0 - smoothstep(0.355, 0.37, hp.y));
			dface = max(facef, throat);
			gm = smoothstep(0.29, 0.335, lp.y + 0.5 * max(0.01 - lp.z, 0.0)) * (1.0 - 0.9 * dface);
			trousers = (1.0 - smoothstep(0.1, 0.14, lp.y)) * smoothstep(-0.03, -0.005, lp.z) * smoothstep(0.004, 0.018, abs(lp.x));
		}
		float s;
		vec2 g = grow(cc, 0.0038, 0.045, 0.0098, s);
		float h; float id; float sx;
		float e = plume(g, mix(mix(0.62, 0.47, gm), 0.55, trousers), h, id, sx);
		float fade = smoothstep(0.25, 0.7, length(fwidth(g)));
		vec3 base = mix(dark_col, brown_col, 0.3 + 0.6 * id);
		base = mix(base, rufous_col, 0.3 * step(0.7, hf(id * 977.0)));
		vec3 goldc = mix(gold_col, gold_hi_col, clamp(smoothstep(0.36, 0.4, lp.y) * 0.7 + 0.35 * id - 0.1, 0.0, 1.0));
		vec3 trc = mix(rufous_col, tawny_col, 0.1 + 0.3 * id + 0.25 * float(part > 7.5));
		vec3 fc = mix(base, goldc, gm);
		// a dark streak down each hackle's middle (faint on the body's feathers)
		float shaft = (1.0 - smoothstep(0.06, 0.2 + 0.12 * gm, abs(sx))) * smoothstep(0.1, 0.5, h);
		fc = mix(fc, dark_col * 0.9, shaft * mix(0.16, 0.6, gm));
		fc = mix(fc, trc, trousers * 0.8);
		fc = mix(fc, mix(dark_col, brown_col, 0.45 + 0.3 * id), dface * 0.85);
		// the vane: fine barbs angled off the shaft, a soft sheen across it
		fc *= 0.92 + 0.1 * n3(vec3(sx * 7.0 + (1.0 - h) * 3.0 * sign(sx), h * 2.0, id * 50.0));
		// lighter toward its tip, a soft dark line where it lies over the next
		float shade = (0.8 + 0.24 * h) * mix(0.86, 1.0, smoothstep(0.0, 0.16, e));
		vec3 under = mix(dark_col * 0.7, goldc * 0.5, gm);
		vec3 pat = e < 0.0 ? under : fc * shade;
		vec3 avg = mix(mix(dark_col, brown_col, 0.62), mix(gold_col, gold_hi_col, 0.3) * 0.92, gm);
		avg = mix(avg, mix(rufous_col, tawny_col, 0.3), trousers * 0.8);
		avg = mix(avg, mix(dark_col, brown_col, 0.6), dface * 0.85);
		c = mix(pat, avg, fade);
		H = (e < 0.0 ? 0.0 : 0.6 * h + 0.4 * smoothstep(0.0, 0.2, e)) * s * 0.3;
		hs = 1.0 - fade;
		if (part < 0.5) {
			vec3 hp = HA + (lp - HA - HD_OFF) / HS;
			// the gape: yellow, from the corner of the beak back under the eye
			vec3 a = vec3(sign(hp.x) * 0.021, 0.3565, 0.088);
			vec3 bb = vec3(sign(hp.x) * 0.03, 0.3585, 0.07);
			vec3 ab = bb - a;
			float tg = clamp(dot(hp - a, ab) / dot(ab, ab), 0.0, 1.0);
			float gd = length(hp - (a + ab * tg));
			float gape = 1.0 - smoothstep(0.0014 - 0.0008 * tg, 0.0024 - 0.001 * tg, gd);
			c = mix(c, yellow_col * 0.92, gape * step(0.008, abs(hp.x)));
			hs *= 1.0 - gape;
			// the skin round the eye: dark, bare
			float ring = 1.0 - smoothstep(0.0012, 0.0026, length(hp - vec3(sign(hp.x) * EYE.x, EYE.y, EYE.z)) - 0.0108);
			c = mix(c, lid_col * 0.8, ring);
		}
	} else if (part < 1.5) {
		// ---- the folded wing
		float u = fuv2.x;
		float v = fuv2.y;
		// the primaries' tips, cut out of the band's end (each its own length, rounded to a point)
		float pv = v * 5.0;
		float pk = floor(pv);
		float pf = fract(pv);
		float tipu = 0.955 + 0.045 * hf(pk + 31.0) - 0.07 * pow(abs(pf - 0.5) * 2.0, 1.6);
		if (u > tipu) { discard; }
		float fade = smoothstep(0.25, 0.7, length(fwidth(fuv / 0.012)));
		vec3 avg = mix(dark_col, brown_col, 0.55);
		if (vc.a > 0.75) {
			float cov = 0.34 + 0.12 * v + 0.03 * (1.0 - pow(abs(fract(v * 5.0 + 0.5) * 2.0 - 1.0), 2.0));
			if (u < cov) {
				// coverts: tiny at the shoulder and the leading edge, big at the greater coverts; the golden-tawny wash
				// (the pale bar of a golden eagle's upperwing) across the median coverts, tawny fringes
				float s;
				vec2 g = grow(fuv, 0.0052, 0.06, 0.016, s);
				float h; float id; float sx;
				float e = plume(g, 0.6, h, id, sx);
				fade = smoothstep(0.25, 0.7, length(fwidth(g)));
				vec3 fc = mix(dark_col, brown_col, 0.35 + 0.55 * id);
				float bar = smoothstep(0.08, 0.2, u) * (1.0 - smoothstep(0.3, 0.42, u)) * smoothstep(0.04, 0.3, v);
				fc = mix(fc, mix(tawny_col, gold_col, 0.3 + 0.35 * id), bar * (0.4 + 0.4 * id));
				float fringe = (1.0 - smoothstep(0.0, 0.22, e)) * smoothstep(0.4, 0.9, h);
				fc = mix(fc, mix(tawny_col, pale_col, 0.25), fringe * (0.22 + 0.4 * bar));
				// the "golden shoulder": tawny lesser coverts along the leading edge near the wrist
				fc = mix(fc, mix(tawny_col, gold_col, 0.3) * (0.75 + 0.3 * id), (1.0 - smoothstep(0.06, 0.2, v)) * (1.0 - smoothstep(0.14, 0.3, u)) * 0.6);
				float shaft = (1.0 - smoothstep(0.05, 0.14, abs(sx))) * smoothstep(0.2, 0.6, h);
				fc = mix(fc, dark_col, shaft * 0.3);
				float shade = (0.72 + 0.36 * h) * mix(0.78, 1.0, smoothstep(0.0, 0.1, e));
				vec3 pat = e < 0.0 ? dark_col * 0.7 : fc * shade;
				avg = mix(mix(dark_col, brown_col, 0.6), mix(tawny_col, gold_col, 0.4), bar * 0.5);
				c = mix(pat, avg, fade);
				H = (e < 0.0 ? 0.0 : 0.55 * h + 0.45 * smoothstep(0.0, 0.15, e)) * s * 0.5;
				hs = 1.0 - fade;
			} else {
				// flight feathers along the wing, each lying over the next toward the leading edge; the secondaries'
				// rounded tips, then only the primaries, near black toward their ends
				float sk = floor(v * 6.0);
				float sf = fract(v * 6.0);
				float us = 0.64 + 0.04 * hf(sk + 3.0) - 0.05 * pow(abs(sf - 0.5) * 2.0, 2.0);
				bool sec = u < us;
				float fv = sec ? v * 6.0 : v * 5.0 + 0.37;
				float kk = floor(fv);
				float f = fract(fv);
				float id = hf(kk + (sec ? 50.0 : 0.0));
				vec3 fc = mix(dark_col, brown_col, 0.35 + 0.35 * id);
				float bars = smoothstep(0.55, 0.85, sin(fuv.y * 480.0 + id * 6.0) * 0.5 + 0.5) * (1.0 - smoothstep(0.5, 0.64, u));
				fc = mix(fc, mix(pale_col, brown_col, 0.55), bars * 0.16 * (1.0 - fade));
				if (!sec) { fc = mix(fc, dark_col * 0.62, smoothstep(0.7, 0.95, u)); }
				// the quill
				float q = 1.0 - smoothstep(0.03, 0.09, abs(f - 0.55));
				fc = mix(fc, dark_col * 0.8, q * 0.35 * (1.0 - fade));
				float shade = mix(0.78, 1.06, smoothstep(0.0, 0.85, 1.0 - f)) * mix(0.75, 1.0, smoothstep(0.0, 0.06, f));
				// where a secondary ends over the primaries: its rounded tip's shadow
				shade *= sec ? 1.0 : mix(0.7, 1.0, smoothstep(0.0, 0.03, u - us));
				c = mix(fc * shade, avg, fade);
				H = (1.0 - f) * 0.004;
				hs = 1.0 - fade;
			}
			spec = 0.36;
			rough = 0.55;
		} else {
			// underneath and its edges: plain dark brown, the vanes faintly lined
			float fv = fract(v * 6.0);
			c = mix(dark_col, brown_col, 0.45) * (0.85 + 0.15 * smoothstep(0.0, 0.2, fv)) * (vc.a > 0.25 ? 0.7 : 1.0);
			c = mix(c, avg, fade);
		}
	} else if (part < 2.5) {
		// ---- the tail: dark brown, faint grey-brown bars, a dark end band; each feather's tip rounded off
		float al = fuv2.x;
		float hw = 0.022 + 0.024 * al;
		float ac = clamp(lp.x / hw, -1.0, 1.0);
		float rk = floor((ac + 1.0) * 6.0);
		float rf = fract((ac + 1.0) * 6.0);
		if (al > 1.0 - 0.045 * pow(abs(rf - 0.5) * 2.0, 1.5) - 0.012 * hf(rk + 7.0)) { discard; }
		float bars = smoothstep(0.35, 0.65, sin(al * 34.0 + 0.6 * sin(ac * 3.0)) * 0.5 + 0.5);
		c = mix(dark_col, mix(brown_col, pale_col, 0.3), bars * 0.4);
		c *= 0.85 + 0.15 * smoothstep(0.0, 0.12, rf) * (1.0 - smoothstep(0.88, 1.0, rf));
		c = mix(c, dark_col * 0.6, smoothstep(0.78, 0.86, al));
	} else if (part < 4.5) {
		// ---- the beak: a yellow cere at the base (a dark nostril in it), dark horn, a black hook
		float tb = fuv.y;
		float a = fuv.x * 6.2832;
		float up = sin(a);
		c = mix(horn_col, beak_col, smoothstep(0.3, 0.8, tb));
		if (part < 3.5) {
			float cere = (1.0 - smoothstep(0.22, 0.28, tb + 0.06 * (1.0 - up))) * smoothstep(-0.55, -0.25, up);
			c = mix(c, yellow_col, cere);
			vec2 nd = vec2((tb - 0.1) / 0.05, (up - 0.38) / 0.22);
			c = mix(c, vec3(0.05, 0.035, 0.02), 1.0 - smoothstep(0.75, 1.0, length(nd)));
			// the cutting edge a shade lighter
			c = mix(c, horn_col * 1.2, (1.0 - smoothstep(-0.97, -0.85, up)) * (1.0 - smoothstep(0.4, 0.8, tb)));
		} else {
			c = mix(c, yellow_col * 0.95, 1.0 - smoothstep(0.12, 0.25, tb));
		}
		rough = 0.3;
		spec = 0.5;
		rim = 0.1;
	} else if (part < 5.5) {
		// ---- the toes: yellow, scaled across the top, rough underneath
		float scl = smoothstep(0.0, 0.14, fract(fuv.y * 4.5)) * (1.0 - smoothstep(0.86, 1.0, fract(fuv.y * 4.5)));
		c = mix(yellow_col, vec3(0.62, 0.5, 0.3), 0.22) * (0.6 + 0.28 * scl) * (0.88 + 0.12 * n3(lp * 1500.0));
		rough = 0.62;
		spec = 0.3;
	} else if (part < 6.5) {
		c = mix(talon_col * 2.0, talon_col, smoothstep(0.0, 0.35, fuv.y));
		rough = 0.22;
		spec = 0.6;
	} else {
		// ---- the eye: an amber iris darker at its edge, a black pupil; a wet catch-light; it blinks now and then
		float sd = sign(lp.x);
		vec3 ec = vec3(sd * EYE.x, EYE.y, EYE.z);
		vec3 d = normalize(HA + (lp - HA - HD_OFF) / HS - ec);
		vec3 ld = normalize(vec3(sd * 0.52, 0.02, 0.86));
		float r = acos(clamp(dot(d, ld), -1.0, 1.0));
		float ang = atan(d.y, d.z * sd);
		vec3 ir = mix(iris_hi_col, iris_col, smoothstep(0.2, 0.62, r));
		ir *= 0.82 + 0.2 * h2(vec2(ang * 9.0, 0.0)) * smoothstep(0.25, 0.4, r);
		c = mix(ir, vec3(0.012), 1.0 - smoothstep(0.25, 0.29, r));
		c = mix(c, dark_col * 0.35, smoothstep(0.64, 0.72, r));
		c = mix(c, lid_col, smoothstep(0.98, 1.08, r));
		float bc = floor(t / 4.3);
		float bt = t - bc * 4.3 - hf(bc * 3.0 + 1.0) * 3.0;
		float blink = smoothstep(0.0, 0.05, bt) * (1.0 - smoothstep(0.12, 0.2, bt));
		c = mix(c, vec3(0.6, 0.6, 0.64), blink * 0.85 * (1.0 - smoothstep(0.98, 1.08, r)));
		rough = 0.06;
		spec = 0.8;
		rim = 0.0;
	}
	if (hs > 0.0) {
		NORMAL = bumped(nv, VERTEX, H * hs);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
