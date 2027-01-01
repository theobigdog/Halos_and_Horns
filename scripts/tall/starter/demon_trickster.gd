# The Trickster: a demon STARTER set (Dec 8 night; on demon_body.gd, so every piece goes with any other starter set's).
# A grinning prankster with a jester's flair: a half mask over the eyes, one side violet and one gold, edged in gold
# and swept up to points at the temples; short glossy plum-black hair with a curl over the brow; a patchwork vest of
# diamonds (real cloth over the shader's paint since Dec 10, bound in thick gold, hanging in folds), gold cord at its hem
# and armholes, two little gold bells at its front points; baggy striped violet pantaloons gathered at the ankles, a
# bright marigold sash knotted at the hip, teal slippers with long curled toes and gold bells on the tips; rose-red skin; plum wings.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")

const NAME := "DemonTrickster"
const LABEL := "Trickster"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const OUTFIT := 3
const PALETTE := {
	"skin": "#c8384e",
	"hair": "#3a1a4a", "hair_dark": "#120818", "hair_light": "#a070c0",
	"eye": "#ffd21c", "brow": "#24081a",
	"patch_a": "#7a3aa8", "patch_b": "#f0b42a", "patch_c": "#22a69a", "patch_d": "#d8304a", "trim": "#f0c24a",
}
const GOLD := Color("#f0c24a")
const PANTS := Color("#6a2a8e")
const SASH := Color("#ffa41c")
const SLIPPER := Color("#1c9a8c")

static var _cache := {}


static func mat(skin_hex: String, opts := {}) -> ShaderMaterial:
	return DB.material(PALETTE, skin_hex, OUTFIT, opts)


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	match slot:
		"head":
			K.put(sk, "DTrickster_Head", _head_mesh(), mat(skin_hex))
			K.put(sk, "DTrickster_Neck", DB.neck_mesh(), mat(skin_hex, {"no_shadows": true}))
		"upper":
			K.put(sk, "DTrickster_Body", DB.upper_body_mesh(), mat(skin_hex))
			K.put(sk, "DTrickster_Vest", _vest_mesh(), mat(skin_hex))
			K.put(sk, "DTrickster_Trim", _trim_mesh(), mat(skin_hex))
		"lower":
			K.put(sk, "DTrickster_Legs", _legs_mesh(), mat(skin_hex))


static func hull() -> PackedVector3Array:
	return DB.skull_hull()


# The head with its hair (the ears left out), for a crown that lies on it (Characters.crown_hull): hull() is the bare skull.
static func worn_hull() -> PackedVector3Array:
	return DB.hull_of([_head_mesh()], 2.0, 0.13)


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return DB.wings(Color("#5a1a4a"), Color("#1a0616"), Color("#360c2c"), Color("#ff3aa0"))


# ---------------- the head: short hair with a curl, the half mask ----------------

static func _line(ph: float) -> float:
	var a := absf(ph)
	# a swept fringe high on his left, lower across to his right; over the ears' roots; short at the nape
	var base := K.curve([[0.0, 0.07], [0.5, 0.068], [0.95, 0.045], [1.35, 0.02], [1.7, 0.006], [2.3, -0.02], [PI, -0.04]], a)
	return base - 0.012 * smoothstep(0.3, -0.6, ph) * smoothstep(-1.4, -0.6, ph)


static func _vol(d: Vector3) -> float:
	var top := smoothstep(-0.2, 0.8, d.y)
	var sweep := 0.006 * smoothstep(-0.2, 0.6, d.z) * smoothstep(0.0, 0.6, d.y)
	return 0.008 + 0.006 * top + sweep


static func _head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	DB.head(b, true)
	b.group()
	b.paint(Color(1, 1, 1, 1), DB.P_HAIR)
	DB.hair_shell(b, _line, _vol, 16, 72, 0.005)
	# the curl: out of the fringe on his right, over the brow, curling round
	var pts := []
	for k in 14:
		var t := float(k) / 13.0
		var ang := t * PI * 1.7
		var r := 0.016 * (1.0 - 0.45 * t)
		pts.append(DB.HEAD_C + Vector3(-0.022 + r * sin(ang) * 0.6 - 0.008 * t, 0.07 - 0.03 * t + r * cos(ang) - r, 0.13 + 0.012 * t + r * sin(ang) * 0.4))
	var path := K.spline(pts, 30)
	b.group()
	b.paint(Color(1, 1, 1, 1), DB.P_HAIR)
	var base: int = b.v.size()
	b.round_tube(path, Vector3.RIGHT, 8, func(u: float) -> float: return 0.0085 * (1.0 - 0.8 * u) + 0.0012, true)
	for k in range(base, b.v.size()):
		b.uv2[k] = Vector2(0.3 + 0.7 * b.uv[k].y, b.uv[k].x * 0.05)
	_mask(b)
	_cache["head"] = b.commit()
	return _cache["head"]


# The half mask: a band round each eye (a hole for the eye), meeting over the bridge of the nose, swept up and out to a
# point at each temple; it lies 3.5 mm off the face, its edges tucked back to the skin (UV.y 0..1 across: the shader's
# gold trim at both edges).
static func _mask(b) -> void:
	for s: float in [-1.0, 1.0]:
		var cx := DB.EYE.x * s
		var cy := DB.EYE.y
		var n_a := 44
		var ts := [-0.12, 0.0, 0.25, 0.5, 0.75, 1.0, 1.12]
		var rows := []
		for t: float in ts:
			var row := []
			for k in n_a + 1:
				var th := TAU * k / n_a
				var dx := cos(th)
				var dy := sin(th)
				# (toward his nose: dx * s < 0)
				var inner := Vector2(0.0275, 0.0235)
				var ri := 1.0 / sqrt(pow(dx / inner.x, 2.0) + pow(dy / inner.y, 2.0))
				var ro: float
				var to_nose := -dx * s
				if to_nose > 0.0:
					# reaches the middle line exactly (the two halves meet there), a little lower than the eye
					ro = minf(absf(cx) / maxf(to_nose, 0.05), 0.07)
				else:
					var up_out := maxf(-to_nose, 0.0) * maxf(dy, 0.0)
					ro = 0.038 + 0.032 * pow(up_out * 1.6, 2.2)
				ro = maxf(ro, ri + 0.008)
				if dy < -0.2 and to_nose <= 0.0:
					ro = minf(ro, ri + 0.018)
				if dy > 0.3:
					ro = minf(ro, ri + 0.022 + 0.04 * pow(maxf(-to_nose, 0.0), 2.0))
				var tt := clampf(t, 0.0, 1.0)
				var r := lerpf(ri, ro, tt)
				var qx := cx + dx * r
				if to_nose > 0.0 and tt >= 1.0:
					qx = 0.0
				var qy := cy + dy * r
				var sp := DB.surface_at(qx, qy)
				var nrm := (sp - DB.HEAD_C).normalized()
				nrm = (nrm + Vector3(0, 0, 0.6)).normalized()
				var off := 0.0035 if t >= 0.0 and t <= 1.0 else 0.0
				row.append(sp + nrm * off)
			rows.append(row)
		b.group()
		b.paint(Color(1, 1, 1, 1), DB.P_MASK)
		var base: int = b.v.size()
		DB.grid_fixed(b, rows, func(p: Vector3) -> Vector3: return (p - DB.HEAD_C).normalized() + Vector3(0, 0, 0.5), false)
		for i in rows.size():
			for k in n_a + 1:
				b.uv[base + i * (n_a + 1) + k] = Vector2(float(k) / n_a, clampf(float(ts[i]), 0.0, 1.0))


# ---------------- the upper: the vest, real cloth; gold cords at its hem and armholes, two bells ----------------
# (Ted, Dec 10: "The shirt of the Trickster is slightly too flimsy looking, can you make the fabric look slightly more
# substantial?" It was only the shader's paint on his skin.) Now a cloth shell standing VEST_D off the body over all the
# shader paints as the vest (so that paint is never seen): the same patchwork of diamonds (DB's P_CLOTH patchwork, matte
# wool), falling in soft folds that deepen toward a hem standing a little out from him; every edge (the hem, down the V,
# round the back of his neck, the armholes) bound in a thick roll of gold cloth (VEST_BIND); a seam down each side and
# down his back. The shell is the torso's surface and the arms' roots (M's, through DB.bulked, as the body itself is),
# clipped along the V and the neckline where `_vest_e` crosses 0, so the cut is a clean line the binding follows.
const VEST_HEM := 1.288
const VEST_ARM := 0.292
const VEST_D := 0.006
const VEST_BIND := 0.0062
const VEST_SEGS := 64
const VEST_SIDES := 24
const SEAM := Color("#3e1450")


static func _vest_vw(y: float) -> float:
	return 0.012 + 0.2 * smoothstep(1.3, 1.92, y)


# In the vest (> 0) or not, at a point of the bulked body: the V down his front (the paint's V drawn 4 mm narrower, so the
# paint's edge stays under the cloth) and the neckline round the back of his neck rising up its sides (over all the
# paint), blended at his sides just in front of where the paint's front and back meet.
static func _vest_e(p: Vector3) -> float:
	var ax := absf(p.x)
	var e_v := ax - (_vest_vw(p.y) - 0.004)
	var e_n := 1.883 + 0.09 * smoothstep(0.1, 0.135, ax) - p.y
	return lerpf(e_n, e_v, smoothstep(-0.004, 0.02, p.z))


# How far the cloth stands off the torso at (y, a): a little further toward the hem, and folds hanging down from the
# chest, deepening toward the hem.
static func _vest_d(y: float, a: float) -> float:
	var low := smoothstep(1.6, 1.33, y)
	return VEST_D + 0.0032 * smoothstep(1.42, 1.29, y) + 0.0026 * low * (0.5 + 0.5 * sin(a * 9.0 + 0.6 + 0.8 * sin(a * 2.0)))


static func _vest_mesh() -> ArrayMesh:
	if _cache.has("vest"):
		return _cache["vest"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 0.25), DB.P_CLOTH)
	# the torso's shell, round from his back (the seam down his back is where its columns meet)
	var rows := []
	var uvs := []
	for y: float in _vest_ys():
		var row := []
		var ru := []
		for s in VEST_SEGS + 1:
			var a := TAU * s / VEST_SEGS - PI * 0.5
			row.append(M.torso_out(y, a, _vest_d(y, a), 0.0))
			# (DB's patchwork reads UV x 16 across, x 6 up: diamonds the size of the paint's, 10 round him)
			ru.append(Vector2(float(s) / VEST_SEGS * 10.0 / 16.0, y * 3.0))
		rows.append(row)
		uvs.append(ru)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false, uvs)
	# the arms' roots over the shoulders' caps (each ring from the armpit round, so the pattern's join is under the arm)
	var inner := {}
	for side: float in [-1.0, 1.0]:
		b.group()
		var rings := []
		for x: float in M.arm_xs(M.ARM_X0, VEST_ARM):
			var ring := []
			for j in VEST_SIDES:
				ring.append(M.arm_point(side, x, PI + TAU * j / VEST_SIDES, VEST_D))
			rings.append(ring)
		var base: int = b.v.size()
		b.tube(rings, false)
		for i in rings.size():
			for j in VEST_SIDES:
				var x: float = absf((rings[i][j] as Vector3).x)
				b.uv[base + i * VEST_SIDES + j] = Vector2(float(j) / VEST_SIDES * 5.0 / 16.0, x * 3.0)
				if i == 0:
					inner[base + j] = true
	# cut along the V and the neckline
	var f := PackedFloat32Array()
	for i in b.v.size():
		f.append(_vest_e(DB.bulk(b.v[i])))
	_clip(b, f, inner)
	# bind every edge in gold cloth; the seams
	for path: Array in _borders(b, inner):
		b.group()
		b.paint(Color(GOLD.r, GOLD.g, GOLD.b, 1.0), DB.P_CLOTH)
		var t := ((path[1] as Vector3) - (path[0] as Vector3)).normalized()
		b.round_tube(path, Vector3.UP if absf(t.y) < 0.7 else Vector3.RIGHT, 6, func(_t: float) -> float: return VEST_BIND, false)
	for a0: float in [-PI * 0.5, 0.0, PI]:
		var pts := []
		var top := 1.875 if a0 < -1.0 else 1.69
		for k in 14:
			var y := lerpf(VEST_HEM + 0.004, top, float(k) / 13.0)
			pts.append(M.torso_out(y, a0, _vest_d(y, a0) + 0.0003, 0.0))
		b.group()
		b.paint(Color(SEAM.r, SEAM.g, SEAM.b, 1.0), DB.P_CLOTH)
		b.round_tube(pts, Vector3(0, 0, 1) if a0 > -1.0 else Vector3.RIGHT, 4, func(_t: float) -> float: return 0.0013, true)
	var m := DB.bulked(b)
	_cache["vest"] = m
	return m


# Keep the triangles where f >= 0; those crossing it are cut where f is 0 along their edges (each crossing made once,
# shared by the triangles on either side; its parents' weights rule, colour and part, the UVs between theirs).
# `inner` marks the arms' roots' first rings (where they rise out of the torso): a crossing between two of them is too.
static func _clip(b, f: PackedFloat32Array, inner: Dictionary) -> void:
	var old: PackedInt32Array = b.idx
	b.idx = PackedInt32Array()
	var cross := {}
	var cut := func(i: int, j: int) -> int:
		var key := Vector2i(mini(i, j), maxi(i, j))
		if cross.has(key):
			return cross[key]
		var t := f[i] / (f[i] - f[j])
		var k: int = b.v.size()
		b.v.append(b.v[i].lerp(b.v[j], t))
		b.col.append(b.col[i])
		b.uv.append(b.uv[i].lerp(b.uv[j], t))
		b.uv2.append(b.uv2[i])
		b.part.append(b.part[i])
		b.grp.append(b.grp[i])
		b.wfn.append(b.wfn[i])
		if inner.has(i) and inner.has(j):
			inner[k] = true
		cross[key] = k
		return k
	for t in old.size() / 3:
		var tr := [old[t * 3], old[t * 3 + 1], old[t * 3 + 2]]
		var ins := 0
		for q in tr:
			if f[q] >= 0.0:
				ins += 1
		if ins == 3:
			b.idx.append_array(PackedInt32Array(tr))
			continue
		if ins == 0:
			continue
		# turn the triangle round (keeping its winding) so the odd one out comes first
		var odd_in := ins == 1
		while (f[tr[0]] >= 0.0) != odd_in or (f[tr[1]] >= 0.0) == odd_in or (f[tr[2]] >= 0.0) == odd_in:
			tr = [tr[1], tr[2], tr[0]]
		var p01: int = cut.call(tr[0], tr[1])
		var p02: int = cut.call(tr[0], tr[2])
		if odd_in:
			b.idx.append_array(PackedInt32Array([tr[0], p01, p02]))
		else:
			b.idx.append_array(PackedInt32Array([p01, tr[1], tr[2]]))
			b.idx.append_array(PackedInt32Array([p01, tr[2], p02]))


# The shell's open edges (welded by place, so the seam down the back is not one; not the arms' roots' first rings) as
# paths, each smoothed a little and closed if it is a loop.
static func _borders(b, inner: Dictionary) -> Array:
	var key_of := func(i: int) -> Vector3i:
		var p: Vector3 = b.v[i] * 20000.0
		return Vector3i(roundi(p.x), roundi(p.y), roundi(p.z))
	var at := {}
	var count := {}
	for t in b.idx.size() / 3:
		for e in 3:
			var i: int = b.idx[t * 3 + e]
			var j: int = b.idx[t * 3 + (e + 1) % 3]
			var ki: Vector3i = key_of.call(i)
			var kj: Vector3i = key_of.call(j)
			at[ki] = b.v[i]
			at[kj] = b.v[j]
			var ek := [ki, kj] if str(ki) < str(kj) else [kj, ki]
			var sk := str(ek)
			if not count.has(sk):
				count[sk] = [0, ek, inner.has(i) and inner.has(j)]
			count[sk][0] += 1
	var nbr := {}
	for sk in count:
		var c: Array = count[sk]
		if c[0] != 1 or c[2]:
			continue
		for q in 2:
			var a: Vector3i = c[1][q]
			var o: Vector3i = c[1][1 - q]
			if not nbr.has(a):
				nbr[a] = []
			nbr[a].append(o)
	var used := {}
	var out := []
	# (open paths first, from their ends; then the loops)
	var starts := []
	for k in nbr:
		if (nbr[k] as Array).size() == 1:
			starts.append(k)
	for k in nbr:
		starts.append(k)
	for s in starts:
		if used.has(s):
			continue
		var path := [s]
		used[s] = true
		var cur = s
		while true:
			var nxt = null
			for o in nbr[cur]:
				if not used.has(o):
					nxt = o
					break
			if nxt == null:
				break
			used[nxt] = true
			path.append(nxt)
			cur = nxt
		if path.size() < 3:
			continue
		var closed: bool = path.size() > 3 and (nbr[path[-1]] as Array).has(path[0])
		var pts := []
		for k in path:
			pts.append(at[k])
		for it in 3:
			var sm := pts.duplicate()
			for i in pts.size():
				if not closed and (i == 0 or i == pts.size() - 1):
					continue
				var a: Vector3 = pts[(i - 1 + pts.size()) % pts.size()]
				var c: Vector3 = pts[(i + 1) % pts.size()]
				sm[i] = (pts[i] as Vector3) * 0.5 + (a + c) * 0.25
			pts = sm
		if closed:
			pts.append(pts[0])
		out.append(_resample(pts, 0.015))
	return out


# The gold cords over the hem and round the armholes, on the cloth just inside its binding; a bell at each of the V's
# points at the hem.
static func _trim_mesh() -> ArrayMesh:
	if _cache.has("trim"):
		return _cache["trim"]
	var b := K.Bag.new()
	b.use(M.rule())
	var yc := VEST_HEM + 0.012
	for s: float in [1.0, -1.0]:
		var av := _v_angle(VEST_HEM, s)
		var ac := _v_angle(yc, s) - s * 0.06
		var pts := []
		for k in 33:
			var a := lerpf(ac, -PI * 0.5 + (0.0 if s > 0.0 else TAU), float(k) / 32.0)
			pts.append(DB.bulk(M.torso_out(yc, a, _vest_d(yc, a) + 0.0026, 0.0)))
		DB.rope(b, pts, 0.0038, GOLD, 30, 6)
		var bell := DB.bulk(M.torso_out(VEST_HEM, av, _vest_d(VEST_HEM, av) + 0.004, 0.0))
		_bell(b, bell + Vector3(0, -0.017, 0.006), 0.011)
	for side: float in [-1.0, 1.0]:
		var ring := []
		for j in 29:
			ring.append(DB.bulk(M.arm_point(side, VEST_ARM - 0.012, TAU * j / 28.0, VEST_D + 0.0026)))
		DB.rope(b, ring, 0.0036, GOLD, 24, 6)
	_cache["trim"] = b.commit()
	return _cache["trim"]


# The torso angle (M's) at height y where the V's edge is on side s (+1 his left), the bulked body's x there.
static func _v_angle(y: float, s: float) -> float:
	var want := _vest_vw(y) - 0.004
	var lo := PI * 0.5
	var hi := PI * 0.5 - s * 1.2
	for k in 24:
		var mid := (lo + hi) * 0.5
		if absf(DB.bulk(M.torso_out(y, mid, VEST_D, 0.0)).x) < want:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


# A little gold jingle bell: a ball with a slot, a loop on top.
static func _bell(b, c: Vector3, r: float) -> void:
	b.group()
	b.paint(Color(GOLD.r, GOLD.g, GOLD.b, 1), DB.P_METAL)
	DB.blob_fixed(b, c, 6, 10, func(d: Vector3) -> Vector3:
		var q := d * r
		if absf(d.y + 0.25) < 0.12 and d.z > 0.0:
			q *= 0.86
		return q)
	DB.torus(b, c + Vector3(0, r * 1.05, 0), Vector3(1, 0, 0), r * 0.35, r * 0.12, GOLD, DB.P_METAL, 8)


# ---------------- the lower: pantaloons, the sash, curled slippers ----------------

static func _leg_rule(side: float) -> Callable:
	return func(p: Vector3) -> Dictionary:
		var c := M.leg_center(side, clampf(p.y, M.LEG_BOT, M.LEG_TOP))
		return M.body_weights(c + (p - c) * lerpf(0.35, 1.0, smoothstep(HIPS_LO, HIPS_HI, p.y)))


# A trouser leg runs into the hips: from HIPS_LO up its cloth draws in to the hips' own, just under it by HIPS_HI, and moves as
# they do. An open top standing off them showed as a ledge on each side at every step (Ted, Jan 1).
const PANTS_D := 0.024
const HIPS_LO := 1.0
const HIPS_HI := 1.13

static func _into_hips(p: Vector3) -> Vector3:
	var k := smoothstep(HIPS_LO, HIPS_HI, p.y)
	if k <= 0.0:
		return p
	var mid := Vector3(0.0, p.y, K.curve(M._col(M.TORSO, 3), p.y))
	var d := p - mid
	var hip := (M.torso_out(p.y, atan2(d.z, d.x), PANTS_D, 0.0) - mid).length() - 0.005
	return mid + d.normalized() * lerpf(d.length(), minf(d.length(), hip), k)


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	DB.legs(b, PANTS, DB.P_CLOTH, 0.5, 0.15)
	# baggy pantaloons: over the hips and down each leg, billowing round the knee and calf, gathered into a cuff at the
	# ankle (the figure's space, bulked); stripes running down them
	b.use(M.rule())
	b.group()
	b.paint(Color(PANTS.r, PANTS.g, PANTS.b, 0.5), DB.P_CLOTH)
	M.torso(b, 48, 0.0, PANTS_D, M.CROTCH_Y, DB.WAIST_HI + 0.01, true)
	for side: float in [-1.0, 1.0]:
		b.use(_leg_rule(side))
		var rings := []
		var n := 20
		var nr := 20
		for i in nr + 1:
			var t := float(i) / nr
			var y := lerpf(1.16, 0.2, t)
			var bil := 0.026 + 0.05 * pow(sin(PI * clampf((1.14 - y) / 0.9, 0.0, 1.0)), 0.7) * smoothstep(0.2, 0.32, y)
			var ring := []
			for j in n:
				var a := TAU * j / n
				var fold := 0.006 * sin(a * 5.0 + y * 20.0) * smoothstep(1.0, 0.6, y)
				ring.append(_into_hips(M.leg_point(side, y, a, bil + fold - 0.012 * smoothstep(0.3, 0.2, y))))
			rings.append(ring)
		b.group()
		b.paint(Color(PANTS.r, PANTS.g, PANTS.b, 0.5), DB.P_CLOTH)
		b.tube(rings, false)
		# the ankle cuff: a gold band
		var cuff := []
		for k in 4:
			var y := lerpf(0.215, 0.17, float(k) / 3.0)
			var ring := []
			for j in 20:
				ring.append(M.leg_point(side, y, TAU * j / 20.0, 0.016 + 0.004 * sin(PI * float(k) / 3.0)))
			cuff.append(ring)
		b.group()
		b.paint(Color(GOLD.r, GOLD.g, GOLD.b, 0.75), DB.P_CLOTH)
		b.tube(cuff, false)
	b.use(M.rule())
	var nb: int = b.v.size()
	DB.tail(b)
	for side: float in [-1.0, 1.0]:
		_slipper(b, side)
	# the sash: a wide bright band, knotted at his left hip, two tails hanging
	b.use(M.rule())
	b.group()
	b.paint(Color(SASH.r, SASH.g, SASH.b, 1.0), DB.P_CLOTH)
	DB.torso_band(b, func(a: float) -> float: return 1.205 + 0.008 * sin(a), func(a: float) -> float: return 1.29 + 0.008 * sin(a),
			DB.WAIST_D + 0.03, 5, 48, 0.005)
	var kc := DB.tp(1.245, 0.45, DB.WAIST_D + 0.045)
	b.group()
	b.paint(Color(SASH.r, SASH.g, SASH.b, 1.0), DB.P_CLOTH)
	DB.blob_fixed(b, kc, 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.024, 0.021, 0.018))
	b.use(func(p: Vector3) -> Dictionary: return DB.skirt_weights(p, 0.45, 0.08))
	for e in [[0.3, 0.98, 0.04], [0.55, 1.02, 0.046]]:
		var a0: float = e[0]
		var pts := [kc, DB.tp(1.18, a0, DB.WAIST_D + 0.05), DB.tp(1.1, a0 + 0.04, DB.WAIST_D + 0.06), DB.tp(float(e[1]), a0 + 0.06, DB.WAIST_D + 0.07)]
		var path := K.spline(pts, 12)
		var rr := []
		for i in path.size():
			var p: Vector3 = path[i]
			var c := Vector3(0, p.y, DB.zc(clampf(p.y, 0.95, 1.9)))
			var rad := Vector3(p.x - c.x, 0, p.z - c.z).normalized()
			var acr := rad.cross(Vector3.UP).normalized()
			var w := lerpf(0.036, float(e[2]), float(i) / path.size())
			rr.append([p - acr * w * 0.5, p + acr * w * 0.5])
		b.group()
		b.paint(Color(SASH.r, SASH.g, SASH.b, 1.0), DB.P_CLOTH)
		DB.slab(b, rr, 0.004)
	var m := DB.bulked(b, 0, nb)
	_cache["legs"] = m
	return m


# A soft slipper: the foot running out to a long pointed toe that curls up and back over itself, a gold bell on the tip;
# a gold band round its opening.
static func _slipper(b, side: float) -> void:
	b.use(M.rule())
	var x := M.HIP_X * side * 0.97
	var path := K.spline([Vector3(x, 0.062, -0.1), Vector3(x, 0.07, -0.035), Vector3(x, 0.056, 0.05), Vector3(x, 0.04, 0.12),
			Vector3(x, 0.038, 0.18), Vector3(x, 0.052, 0.232), Vector3(x, 0.085, 0.255), Vector3(x, 0.112, 0.24), Vector3(x, 0.116, 0.214)], 30)
	var cnt := path.size()
	b.group()
	b.paint(Color(SLIPPER.r, SLIPPER.g, SLIPPER.b, 1.0), DB.P_CLOTH)
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var w := 0.04 * (1.0 - 0.1 * smoothstep(0.0, 0.25, t)) * (1.0 - smoothstep(0.3, 0.98, t) * 0.9) + 0.0018
		var hh := lerpf(0.066, 0.03, smoothstep(0.1, 0.42, t)) * (1.0 - smoothstep(0.42, 0.98, t) * 0.85) + 0.0018
		hh *= lerpf(0.75, 1.0, sqrt(smoothstep(0.0, 0.08, t)))
		w *= lerpf(0.8, 1.0, sqrt(smoothstep(0.0, 0.08, t)))
		var a := TAU * j / 14.0
		var yy := sin(a) * hh
		if t < 0.5:
			yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		return Vector2(cos(a) * w, yy), true)
	var tip: Vector3 = path[cnt - 1]
	var td: Vector3 = (tip - (path[cnt - 3] as Vector3)).normalized()
	_bell(b, tip + td * 0.008 + Vector3(0, -0.004, 0), 0.0105)
	# the gold band round the opening at the ankle
	var ring := []
	for j in 25:
		ring.append(DB.lp(side, 0.1, TAU * j / 24.0, 0.012))
	DB.rope(b, ring, 0.0045, GOLD, 32, 6)


# The torso's ring heights for the vest: M's, but none closer than 12 mm (its fine steps at the neck are cut away).
static func _vest_ys() -> Array:
	var out := []
	for y: float in M.torso_ys(VEST_HEM, M.TOP_Y):
		if out.is_empty() or y - float(out[-1]) >= 0.012:
			out.append(y)
	return out


# A path redrawn with its points `ds` apart along it (its ends kept; a loop stays closed).
static func _resample(pts: Array, ds: float) -> Array:
	var total := 0.0
	for i in range(1, pts.size()):
		total += (pts[i] as Vector3).distance_to(pts[i - 1])
	var n := maxi(int(ceil(total / ds)), 2)
	var out := [pts[0]]
	var seg := 1
	var run := 0.0
	for k in range(1, n):
		var want := total * k / n
		while seg < pts.size() - 1 and run + (pts[seg] as Vector3).distance_to(pts[seg - 1]) < want:
			run += (pts[seg] as Vector3).distance_to(pts[seg - 1])
			seg += 1
		var l := maxf((pts[seg] as Vector3).distance_to(pts[seg - 1]), 1e-9)
		out.append((pts[seg - 1] as Vector3).lerp(pts[seg], clampf((want - run) / l, 0.0, 1.0)))
	out.append(pts[-1])
	return out
