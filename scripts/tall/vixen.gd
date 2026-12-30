# The Foxfire Swindler (demon; the match for the animal-keeper angel, Dec 10: Ted's "An animal-keeper/lover Angel
# named 'Friskers' and maybe some Trickster demon to match?"). An ORIGINAL design: a sly, grinning fox trickster out of
# a hellish carnival, a dandy con-man on two legs; the joke is the stolen pet collar and leash coiled at his hip (he is
# the one the animals run from).
#   - a build of his own (mixable since Dec 17: Characters.TALL_FIGURE "man", so his head, upper and lower go with any man's; tried on the plain men's body), shaped on the tall
#     men's figure (tall_figure_m.gd, M: its torso, arms and legs, so every joint bends as theirs do) and moved through
#     vixen_head.gd's `bulk`: slim, light-footed, a neck carried a little forward;
#   - ember-red fur all over (the shader's: strands, clumps, a sheen at the edges), white down his throat and chest and
#     on his muzzle and cheeks, charcoal "socks" from below the elbows and the knees down; tufts at the elbows and hocks;
#   - a carnival trickster's waistcoat (plum and black harlequin diamonds edged in gold, gold piping, brass buttons,
#     a crimson lining at the armholes) open in a V over his white chest, a fan of playing cards in its breast pocket and
#     one peeking out of the lower pocket on the other side; a crimson velvet neckband with a bow tie;
#   - charcoal knee breeches with a gold pinstripe, buckled cuffs at the knees; a crimson belt with a brass buckle;
#   - at his left hip, clipped to the belt: a coiled red leash with a little studded pet collar and a gold bell on it;
#   - slim clawed hands (four fingers and a thumb, small black claws), neat fox paws high on their toes;
#   - a big bushy tail with a white tip ending in a flicker of flame: out from under the waistcoat's back, on helper
#     bones of its own (Sway: a lazy swish, trailing as he sets off, streaming back as he runs);
#   - demon wings dressed like his waistcoat (harlequin, card suits, gold coins, fox-fire edge; Dec 11);
#   - his head and crown (small ringed horns with a bell): vixen_head.gd.
# Model space at rest (tall_kit.gd), skinned by the Bag; one material (the head file's) for all of him but his flame
# and his wings. Started from a copy of hellhound.gd (its body tools); nothing is shared at run time.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const HH = preload("res://scripts/tall/vixen_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "FoxfireSwindler"
const LABEL := "Foxfire Swindler"
const ROLE := "demon"
const CROWN := "horns_foxfire"
const CROWN_LABEL := "Ringed fox horns"
const PALETTE := HH.PALETTE

const P_FUR := HH.P_FUR
const P_LOCK := HH.P_LOCK
const P_CLAW := HH.P_CLAW
const P_LEATHER := HH.P_LEATHER
const P_IRON := HH.P_IRON
const P_CLOTH := HH.P_CLOTH
const P_PAD := HH.P_PAD
const P_VEST := HH.P_VEST
const P_CARD := HH.P_CARD
const P_TAIL := HH.P_TAIL
const P_VELVET := HH.P_VELVET

const BELT_Y := 1.13
const VEST_TOP := 1.93

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var tail := Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var m := HH.material(skin_hex)
	var fire := HH.flame_material()
	match slot:
		"head":
			var mat := m
			if role in MOUTH_ROLES:
				# standing about his jaw drops now and then (scripts/mouth_rig.gd sets `mouth_open` on his own copy)
				mat = HH.own(m)
				MouthRig.mouth_material(sk, mat)
			HH.add(sk, mat)
		"upper":
			K.put(sk, "Vixen_Body", _upper_mesh(), m)
			K.put(sk, "Vixen_Vest", _vest_mesh(), m)
			K.put(sk, "Vixen_Fur", _fur_mesh(), m)
		"lower":
			K.put(sk, "Vixen_Legs", _lower_mesh(), m)
			K.put(sk, "Vixen_Breeches", _breeches_mesh(), m)
			K.put(sk, "Vixen_Belt", _belt_mesh(), m)
			K.put(sk, "Vixen_Leash", _leash_mesh(), m)
			K.put(sk, "Vixen_Tail", Sway.remapped(_tail_mesh(), sk, tail), m)
			_unshadowed(K.put(sk, "Vixen_TailFire", Sway.remapped(_tail_flames(), sk, tail), fire))
			if tail and sk.get_node_or_null("VixenSway") == null:
				var s := Sway.new()
				s.name = "VixenSway"
				sk.add_child(s)


static func _unshadowed(mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	return HH.hull()


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# The bag's mesh with its first `count` points moved through HH.bulk (his build), skinned as they were where the
# figure put them; normals from the moved shape, rest normals in CUSTOM1 (HH.finish).
static func _bulked(b, count := -1) -> ArrayMesh:
	var n: int = b.v.size() if count < 0 else count
	var m0: ArrayMesh = b.commit()
	for i in n:
		b.v[i] = HH.bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return HH.finish(out)


# A rule that skins everything to the body's weights at one point (a lock, a spike, a flame: rigid on the skin there).
static func _at(p: Vector3) -> Callable:
	var w: Dictionary = M.body_weights(p)
	return func(_q: Vector3) -> Dictionary: return w


# Points on him (after his build): the torso's surface `d` out at height y, angle a / at front x; the arm's.
static func torso_out(y: float, a: float, d: float) -> Vector3:
	return HH.bulk(M.torso_out(y, a, d, 0.0))


static func torso_nrm(y: float, a: float) -> Vector3:
	return (HH.bulk(M.torso_out(y, a, 0.02, 0.0)) - HH.bulk(M.torso_out(y, a, 0.0, 0.0))).normalized()


static func arm_out(side: float, x: float, phi: float, d: float) -> Vector3:
	return HH.bulk(M.arm_point(side, x, phi, d))


static func arm_nrm(side: float, x: float, phi: float) -> Vector3:
	return (arm_out(side, x, phi, 0.02) - arm_out(side, x, phi, 0.0)).normalized()


# Rings joined into a tube, each ring painted its own colour (the tail's fur lies along it).
static func _tube_col(b, rings: Array, cols: Array, part: float, uv2s := []) -> void:
	var n: int = rings[0].size()
	var cen := []
	for r in rings:
		var c := Vector3.ZERO
		for p in r:
			c += p / n
		cen.append(c)
	var base: int = b.v.size()
	for i in rings.size():
		b.paint(cols[i], part)
		for j in n:
			b.add(rings[i][j], Vector2(float(j) / n, float(i) / maxf(rings.size() - 1, 1)), uv2s[i] if i < uv2s.size() else Vector2.ZERO)
	for i in rings.size() - 1:
		var mid: Vector3 = (cen[i] + cen[i + 1]) * 0.5
		for j in n:
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var d := base + (i + 1) * n + j
			var o: Vector3 = (b.v[a] + b.v[bb] + b.v[c] + b.v[d]) * 0.25 - mid
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)


# A strap along points on him ([point, its outward normal] each, on the surface): a flat band `w` wide and `t` thick,
# its edges rounded, lying on the surface. UV.x round its section (0.25 the middle of its outer face), UV2.x metres
# along it (rivets and stitching). closed: the last point joins the first.
static func _strap(b, pts: Array, w: float, t: float, closed := false, rivets := true) -> void:
	var rings := []
	var u2 := []
	var along := 0.0
	var cnt := pts.size()
	for i in cnt + (1 if closed else 0):
		var e: Array = pts[i % cnt]
		var p: Vector3 = e[0]
		var nrm: Vector3 = e[1]
		var prev: Vector3 = pts[(i - 1 + cnt) % cnt][0] if (closed or i > 0) else p
		var nxt: Vector3 = pts[(i + 1) % cnt][0] if (closed or i < cnt - 1) else p
		var tg := (nxt - prev).normalized()
		var across := tg.cross(nrm).normalized()
		var up := across.cross(tg).normalized()
		if up.dot(nrm) < 0.0:
			up = -up
		if i > 0:
			along += p.distance_to(pts[(i - 1) % cnt][0])
		var ring := []
		for j in 8:
			var a := TAU * j / 8.0
			var ca := cos(a)
			var sa := sin(a)
			var sx := signf(ca) * pow(absf(ca), 0.35)
			var sy := signf(sa) * pow(absf(sa), 0.35)
			ring.append(p + across * sx * w * 0.5 + up * (t * 0.5 + sy * t * 0.5))
		rings.append(ring)
		u2.append(Vector2(along, 0.0))
	b.group()
	b.paint(Color(0, 0, 1.0 if rivets else 0.0, 1), P_LEATHER)
	b.tube(rings, not closed, u2)


# A torus round `c` (axis `ax`), radius R, tube radius r.
static func _ring(b, c: Vector3, ax: Vector3, R: float, r: float, segs := 14, sides := 6) -> void:
	var u := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := ax.cross(u).normalized()
	var rings := []
	for i in segs:
		var a := TAU * i / segs
		var cc := c + (u * cos(a) + v * sin(a)) * R
		var out := (cc - c).normalized()
		var ring := []
		for j in sides:
			var bq := TAU * j / sides
			ring.append(cc + (out * cos(bq) + ax * sin(bq)) * r)
		rings.append(ring)
	rings.append(rings[0])
	b.group()
	b.tube(rings, false)


# ---------------- the upper body: torso, arms, hands ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(0, 0, 0, 1), P_FUR)
	M.torso(b, 48, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_FUR)
		M.arm(b, side)
	var n := b.v.size()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		_hand(b, side)
	_cache["upper"] = _bulked(b, n)
	return _cache["upper"]


# A clawed hand (at his build: the wrist bulked): a broad palm, four fingers a little curled, a thumb forward, each
# with a long black claw hooking down; leathery pads under it (the shader's, by the rest normal).
static func _claw(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 7)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CLAW)
	b.round_tube(path, Vector3.UP, 7, func(t: float) -> float: return r * (1.0 - pow(t, 1.2) * 0.95))


static func _finger(b, pts: Array, r: float, claw_len: float, curl: Vector3) -> void:
	var path := K.spline(pts, 8)
	var cnt := path.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), P_FUR)
	b.round_tube(path, Vector3.UP, 8, func(t: float) -> float:
		return r * (1.0 - 0.2 * t) * (1.0 + 0.12 * g(t - 0.45, 0.08) + 0.1 * g(t - 0.78, 0.07)))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	_claw(b, [last - dir * r * 0.8, last + dir * claw_len * 0.5 + curl * claw_len * 0.1, last + dir * claw_len * 0.85 + curl * claw_len * 0.55], r * 0.8)


static func _hand(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	var rings := []
	for i in 8:
		var t := float(i) / 7.0
		var x := lerpf(0.962, 1.075, t)
		var hw := lerpf(0.043, 0.047, smoothstep(0.0, 0.45, t)) - 0.004 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.031, 0.019, smoothstep(0.0, 0.7, t))
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			var knuck := 0.003 * g(t - 0.88, 0.1) * maxf(up, 0.0)
			ring.append(Vector3(x * side, y0 + up * (hh + knuck) - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_FUR)
	b.tube(rings, false)
	b.group()
	b.blob(Vector3(1.07 * side, y0 - 0.004, z0), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.014, 0.018, 0.043))
	for f in 4:
		var z := z0 + lerpf(0.032, -0.032, f / 3.0)
		var len: float = [0.085, 0.095, 0.09, 0.075][f]
		var x0 := 1.064
		var spread := (z - z0) * 1.3
		var pts := [Vector3(x0 * side, y0 - 0.001, z), Vector3((x0 + len * 0.42) * side, y0 - 0.005, z0 + spread),
				Vector3((x0 + len * 0.78) * side, y0 - 0.016, z0 + spread * 1.15), Vector3((x0 + len) * side, y0 - 0.032, z0 + spread * 1.2)]
		_finger(b, pts, 0.0112 if f < 3 else 0.0102, 0.042, Vector3.DOWN)
	var thumb := [Vector3(0.982 * side, y0 - 0.006, z0 + 0.034), Vector3(1.025 * side, y0 - 0.014, z0 + 0.058),
			Vector3(1.058 * side, y0 - 0.025, z0 + 0.066)]
	_finger(b, thumb, 0.0122, 0.034, Vector3.DOWN)


# ---------------- the waistcoat ----------------

# A point of the waistcoat at height y, angle th round him (0 his front middle, + toward his left), `extra` further out:
# on the figure (the pectorals bridged), a little off his fur, flaring over the belt at the front points; then his build.
static func vest_d(y: float) -> float:
	return 0.009 + 0.016 * smoothstep(1.18, 1.12, y)


static func vest_pt(y: float, th: float, extra := 0.0) -> Vector3:
	var a := PI * 0.5 - th
	var dip := M._root_dip(y, a) * 2.5
	return HH.bulk(M.torso_out(y, a, vest_d(y) + extra - dip, 1.0))


static func vest_nrm(y: float, th: float) -> Vector3:
	return (vest_pt(y, th, 0.01) - vest_pt(y, th, 0.0)).normalized()


# Its hem by th: two points either side of the front, a shallow notch between them, rising at his sides, a touch
# lower again behind (clear of the tail, which comes out under the belt).
static func vest_hem(th: float) -> float:
	var at := absf(th)
	return 1.168 - 0.088 * g(at - 0.17, 0.11) + 0.024 * smoothstep(2.0, 2.9, at)


# The V down his front: open where |th| < v_open(y) (above V_BOT, the top of the buttoning).
const V_BOT := 1.5
static func v_open(y: float) -> float:
	return 0.6 * pow(clampf((y - V_BOT) / (VEST_TOP - V_BOT), 0.0, 1.0), 0.8)


# The armholes: an ellipse round each arm's root in (angle from his side, height), cut wide of the root (M's FOOT_*).
const ARMHOLE_A := 1.24
const ARMHOLE_Y := 1.792
const ARMHOLE_H := 0.118


static func _side_a(th: float) -> Vector2:
	# [angle from the nearer side (0 at his side), which side: 1 left, -1 right] for th
	var a := wrapf(PI * 0.5 - th, -PI, PI)
	if absf(a) <= PI * 0.5:
		return Vector2(absf(a), signf(a) if a != 0.0 else 1.0)
	return Vector2(PI - absf(a), -signf(a) if a != 0.0 else -1.0)


static func _th_from(sa: float, which: float, sign_a: float) -> float:
	# back from an angle off a side to th (sign_a: the original a's sign, front or back of that side)
	var a := sa * sign_a if which > 0.0 else sign_a * (PI - sa)
	return PI * 0.5 - a


static func _hole(th: float, y: float) -> float:
	# > 0 inside an opening (the V or an armhole)
	var v := v_open(y) - absf(th) if y > V_BOT else -1.0
	var s := _side_a(th)
	var e := 1.0 - (pow(s.x / ARMHOLE_A, 2.0) + pow((y - ARMHOLE_Y) / ARMHOLE_H, 2.0))
	return maxf(v, e)


# A lattice point inside an opening moved onto its edge (the V across to its line; an armhole out along the ellipse).
static func _snap(th: float, y: float) -> Vector2:
	if y > V_BOT and absf(th) < v_open(y):
		return Vector2(signf(th) * v_open(y) if th != 0.0 else v_open(y), y)
	var a := wrapf(PI * 0.5 - th, -PI, PI)
	var s := _side_a(th)
	var u := Vector2(s.x / ARMHOLE_A, (y - ARMHOLE_Y) / ARMHOLE_H)
	var l := u.length()
	if l < 1e-4:
		u = Vector2(0.0, 1.0)
		l = 1.0
	u /= l
	var sa := u.x * ARMHOLE_A
	var yy := ARMHOLE_Y + u.y * ARMHOLE_H
	var sgn := 1.0 if a >= 0.0 else -1.0
	return Vector2(_th_from(sa, s.y, sgn), yy)


static func _vest_mesh() -> ArrayMesh:
	if _cache.has("vest"):
		return _cache["vest"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(0, 0, 0, 1), P_VEST)
	var cols := 80
	var nr := 34
	# the lattice in (th, y): every column from its hem to the top, rows closer near the top (the shoulders' slope)
	var lat := []
	for i in nr + 1:
		var row := []
		var v := 1.0 - pow(1.0 - float(i) / nr, 1.25)
		for j in cols:
			var th := -PI + TAU * (float(j) + 0.5) / cols
			row.append(Vector2(th, lerpf(vest_hem(th), VEST_TOP, v)))
		lat.append(row)
	# keep the quads whose middle is out of the openings; snap their corners that are in one onto its edge
	var keep := {}
	var used := {}
	for i in nr:
		for j in cols:
			var j2 := (j + 1) % cols
			var mid: Vector2 = ((lat[i][j] as Vector2) + (lat[i][j2] as Vector2) + (lat[i + 1][j] as Vector2) + (lat[i + 1][j2] as Vector2)) * 0.25
			if j == cols - 1:
				mid.x = PI     # (the seam's quad straddles th = +-PI: behind him)
			if _hole(mid.x, mid.y) > 0.0:
				continue
			keep[Vector2i(i, j)] = true
			for k: Vector2i in [Vector2i(i, j), Vector2i(i, j2), Vector2i(i + 1, j), Vector2i(i + 1, j2)]:
				used[k] = true
	var idx := {}
	for k: Vector2i in used:
		var q: Vector2 = lat[k.x][k.y]
		if _hole(q.x, q.y) > 0.0:
			q = _snap(q.x, q.y)
		idx[k] = b.add(vest_pt(q.y, q.x), Vector2(q.x / TAU + 0.5, q.y))
	for k: Vector2i in keep:
		var i := k.x
		var j := k.y
		var j2 := (j + 1) % cols
		var a: int = idx[Vector2i(i, j)]
		var bb: int = idx[Vector2i(i, j2)]
		var c: int = idx[Vector2i(i + 1, j2)]
		var d: int = idx[Vector2i(i + 1, j)]
		var q: Vector2 = lat[i][j]
		var o := vest_nrm(q.y, q.x)
		b.tri(a, bb, c, o)
		b.tri(a, c, d, o)
	# gold piping along every edge: the hem, the V and the buttoning's join, the top round the neck, the armholes
	var pip := func(pts: Array, closed: bool) -> void:
		b.group()
		b.paint(Color(1, 0, 0, 1), P_VEST)
		var path := pts.duplicate()
		if closed:
			path.append(pts[0])
		b.round_tube(path, Vector3.UP, 5, func(_t: float) -> float: return 0.0026, not closed)
	var hem := []
	for j in 81:
		var th := lerpf(-PI, PI, float(j) / 80.0)
		hem.append(vest_pt(vest_hem(th) + 0.002, th, 0.001))
	hem.remove_at(hem.size() - 1)
	pip.call(hem, true)
	for side: float in [-1.0, 1.0]:
		var vl := []
		for k in 25:
			var y := lerpf(V_BOT, VEST_TOP, float(k) / 24.0)
			vl.append(vest_pt(y, side * maxf(v_open(y), 0.004), 0.001))
		pip.call(vl, false)
		var ah := []
		for k in 32:
			var ang := TAU * k / 32.0
			var sa := cos(ang) * ARMHOLE_A
			var yy := ARMHOLE_Y + sin(ang) * ARMHOLE_H
			var sgn := 1.0 if sa >= 0.0 else -1.0
			ah.append(vest_pt(yy, _th_from(absf(sa), side, sgn), 0.001))
		pip.call(ah, true)
	var low := []
	for k in 9:
		var y := lerpf(vest_hem(0.0) + 0.002, V_BOT, float(k) / 8.0)
		low.append(vest_pt(y, 0.0, 0.0015))
	pip.call(low, false)
	var top := []
	for k in 41:
		var th := lerpf(v_open(VEST_TOP), TAU - v_open(VEST_TOP), float(k) / 40.0)
		top.append(vest_pt(VEST_TOP - 0.001, th, 0.001))
	pip.call(top, false)
	# brass buttons down the buttoning
	b.paint(Color(0, 0, 0, 1), P_IRON)
	for y: float in [1.2, 1.275, 1.35, 1.425]:
		var p := vest_pt(y, 0.0, 0.003)
		var n := vest_nrm(y, 0.0)
		b.group()
		b.blob(p, 5, 10, func(d: Vector3) -> Vector3: return d * 0.0072 + n * (d.dot(n) * -0.0045))
	# the breast pocket on his left (a welt, a fan of three cards standing out of it) and the lower pocket on his right
	# (one card peeking out, its back showing)
	_pocket(b, 1.605, 0.42, 0.062)
	_pocket(b, 1.275, -0.5, 0.056)
	var cards := [[0.42 - 0.02, 1.605, -0.36, 1.0, false], [0.42 - 0.002, 1.61, -0.05, 0.0, false], [0.42 + 0.02, 1.603, 0.28, 2.0, false],
			[-0.5, 1.275, 0.22, 3.0, true]]
	for e: Array in cards:
		var th: float = e[0]
		var y: float = e[1]
		var p := vest_pt(y - 0.006, th, 0.0012)
		var n := vest_nrm(y, th)
		var up := (vest_pt(y + 0.01, th, 0.0) - vest_pt(y - 0.01, th, 0.0)).normalized()
		var right := up.cross(n).normalized()
		var tilt: float = e[2]
		var up2 := (up * cos(tilt) + right * sin(tilt)).normalized()
		var right2 := up2.cross(n).normalized()
		_card(b, p, up2, right2, n.rotated(right2, -0.12), 0.036, 0.052 if not e[4] else 0.03, e[3], e[4])
	# the velvet neckband round the foot of his neck, and the bow tie at its front
	var segs := 40
	var rings := []
	var secs := [[-0.5, -0.001], [-0.5, 0.004], [-0.4, 0.006], [0.4, 0.006], [0.5, 0.004], [0.5, -0.001]]
	for sec: Array in secs:
		var ring := []
		for i in segs:
			var a := TAU * i / segs
			ring.append(_collar_point(a, sec[0] * COLLAR_H, sec[1]))
		rings.append(ring)
	rings.append(rings[0])
	b.group()
	b.paint(Color(0, 0, 0, 1), P_VELVET)
	b.tube(rings, false)
	var front := _collar_point(PI * 0.5, 0.0, 0.009)
	var fo := (front - _collar_point(PI * 0.5, 0.0, 0.0)).normalized()
	b.use(_at(front))
	b.group()
	b.blob(front, 6, 10, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.0085, d.y * 0.01, d.z * 0.0075))
	for side: float in [-1.0, 1.0]:
		var lc := front + Vector3(side * 0.027, 0.0, -0.004) - fo * 0.002
		b.group()
		b.blob(lc, 8, 12, func(d: Vector3) -> Vector3:
			# a lobe pinched at the knot, flaring to its outer end, a fold across its middle
			var t := clampf(d.x * side * 0.5 + 0.5, 0.0, 1.0)
			var hh := 0.0075 + 0.012 * smoothstep(0.0, 0.85, t)
			return Vector3(d.x * 0.024, d.y * hh * (1.0 - 0.18 * exp(-pow(d.y / 0.25, 2.0)) * t), d.z * 0.0065))
	_cache["vest"] = HH.finish(b.commit())
	return _cache["vest"]


# A pocket's welt at height y, angle th: a raised band 'w' wide, a hair proud of the waistcoat.
static func _pocket(b, y: float, th: float, w: float) -> void:
	var rows := []
	for k in 3:
		var row := []
		var yy := y + (float(k) - 1.0) * 0.0055
		for j in 9:
			var x := (float(j) / 8.0 - 0.5) * w
			var r := maxf(vest_pt(yy, th, 0.0).distance_to(Vector3(0.0, yy, vest_pt(yy, th, 0.0).z)), 0.1)
			var tt := th + x / r
			row.append(vest_pt(yy + x * 0.12, tt, 0.0022 * sin(PI * (float(k) / 2.0 * 0.6 + 0.2))))
		rows.append(row)
	b.group()
	b.paint(Color(0, 0, 1, 1), P_VEST)
	b.grid(rows, func(p: Vector3) -> Vector3: return vest_nrm(y, th), false)


# A playing card: a thin slab standing at `base` (its bottom edge's middle), up `up`, across `right`, its face toward
# `n`; suit 0 spades, 1 hearts, 2 diamonds, 3 clubs; back: the back faces out.
static func _card(b, base: Vector3, up: Vector3, right: Vector3, n: Vector3, w: float, h: float, suit: float, back: bool) -> void:
	var t := 0.0009
	var nn := (n - up * n.dot(up)).normalized()
	var corners := []
	for k in 4:
		var u: float = [0.0, 1.0, 1.0, 0.0][k]
		var v: float = [0.0, 0.0, 1.0, 1.0][k]
		corners.append([base + right * ((u - 0.5) * w) + up * (v * h), Vector2(u, v)])
	for face in 2:
		var s := 1.0 if face == 0 else -1.0
		var is_back := (face == 1) != back
		b.group()
		b.paint(Color(suit / 4.0, 1.0 if is_back else 0.0, 0, 1), P_CARD)
		var ids := []
		for e: Array in corners:
			var uv: Vector2 = e[1]
			ids.append(b.add((e[0] as Vector3) + nn * (t * s), Vector2(uv.x if s > 0.0 else 1.0 - uv.x, uv.y)))
		b.tri(ids[0], ids[1], ids[2], nn * s)
		b.tri(ids[0], ids[2], ids[3], nn * s)
	# its edges (a plain ivory rim)
	b.group()
	b.paint(Color(suit / 4.0, 0, 0, 1), P_CARD)
	for k in 4:
		var p0: Vector3 = corners[k][0]
		var p1: Vector3 = corners[(k + 1) % 4][0]
		var o := ((p0 + p1) * 0.5 - (base + up * h * 0.5)).normalized()
		var i0: int = b.add(p0 + nn * t, Vector2(0.02, 0.02))
		var i1: int = b.add(p1 + nn * t, Vector2(0.02, 0.02))
		var i2: int = b.add(p1 - nn * t, Vector2(0.02, 0.02))
		var i3: int = b.add(p0 - nn * t, Vector2(0.02, 0.02))
		b.tri(i0, i1, i2, o)
		b.tri(i0, i2, i3, o)


# The neckband's middle at angle a round his neck (a = 0 his left, PI / 2 his front): just over the waistcoat's top.
const COLLAR_H := 0.024
static func _collar_y(a: float) -> float:
	return 1.968 - 0.008 * sin(a)


static func _neck_surface(y: float, a: float) -> Vector3:
	# the neck's skin (the head file's neck, bulked) or the torso round it, whichever is outside
	var pn := HH.neck_point(y, a, 0.0)
	var pt := HH.bulk(M.torso_point(minf(y, M.TOP_Y - 0.005), a, 0.0))
	var c := HH.bulk(Vector3(0.0, y, M.neck_zc(clampf(y, 1.84, 2.04))))
	return pn if (pn - c).length() > (pt - c).length() or y > 1.95 else pt


static func _collar_point(a: float, dy: float, d: float) -> Vector3:
	var y := _collar_y(a) + dy
	var s := _neck_surface(y, a)
	var c := HH.bulk(Vector3(0.0, y, M.neck_zc(clampf(y, 1.84, 2.04))))
	var out := Vector3(s.x - c.x, 0.0, s.z - c.z).normalized()
	return s + out * d


# ---------------- fur: tufts at the elbows, the white fluff of his chest ----------------

static func _fur_mesh() -> ArrayMesh:
	if _cache.has("fur"):
		return _cache["fur"]
	var b := K.Bag.new()
	for side: float in [-1.0, 1.0]:
		# the elbows: a few long red locks out of the back of each arm, swept back toward the elbow's point
		for k in 4:
			var u := float(k) / 3.0
			var phi := lerpf(-2.3, -0.8, u) + 0.12 * sin(k * 2.3)
			var root := arm_out(side, 0.655 + 0.01 * sin(k * 1.7), phi, -0.004)
			var nrm := arm_nrm(side, 0.655, phi)
			var back := Vector3(-side, 0.0, 0.0)
			var L := 0.06 + 0.025 * sin(PI * u)
			var pts := [root, root + back * L * 0.35 + nrm * 0.012, root + back * L * 0.72 + nrm * 0.024, root + back * L + nrm * 0.036]
			b.use(_at(root))
			HH.lock(b, pts, nrm, 0.02, 0.007, 0.0)
	# the chest: white fluff spilling down from under the bow tie into the waistcoat's V
	for k in 7:
		var u := float(k) / 6.0 - 0.5
		var y0 := 1.915 - 0.012 * absf(u)
		var x0 := u * 0.075
		var L := 0.04 + 0.016 * (1.0 - absf(u) * 2.0) + 0.005 * sin(k * 2.1)
		var pts := []
		for s in 4:
			var t := float(s) / 3.0
			var y := y0 - L * t
			var x := x0 * (1.0 - 0.35 * t) + 0.006 * sin(k * 1.3 + t * 3.0)
			var a := M.front_a(y, x)
			pts.append(HH.bulk(M.torso_out(y, a, 0.004 + 0.012 * sin(PI * minf(t * 1.3, 1.0)), 1.0)))
		var nrm := torso_nrm(y0 - L * 0.5, M.front_a(y0 - L * 0.5, x0))
		b.use(_at(pts[0]))
		HH.lock(b, pts, nrm, 0.03, 0.011, 1.0)
	_cache["fur"] = HH.finish(b.commit())
	return _cache["fur"]


# ---------------- flames: the tail's tip ----------------

# A tongue of flame: a ribbon of points up its axis (from `root` up `dir`, curling out along `out` as it rises), `wid`
# wide; the flame shader turns it to face the camera about the axis and draws the fire in it (see HH.FLAME_SHADER).
static func _tongue(b, root: Vector3, dir: Vector3, out: Vector3, L: float, wid: float, seed: float) -> void:
	var axis := (dir + out * 0.15).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized() * 0.0006
	var nr := 9
	var base: int = b.v.size()
	b.group()
	b.paint(Color(axis.x * 0.5 + 0.5, axis.y * 0.5 + 0.5, axis.z * 0.5 + 0.5, fposmod(seed * 0.618, 1.0)), 0.0)
	for i in nr + 1:
		var t := float(i) / nr
		var c := root + dir * (L * t) + out * (L * 0.18 * t * t)
		b.add(c - side, Vector2(0.0, t), Vector2(-wid * 0.5, L))
		b.add(c + side, Vector2(1.0, t), Vector2(wid * 0.5, L))
	for i in nr:
		var a := base + i * 2
		b.idx.append_array([a, a + 1, a + 3, a, a + 3, a + 2])


# ---------------- the lower body: legs, paws ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_FUR)
		M.leg_tube(b, side, 0.78, 0.16, 0.0, 20, true)
	var n := b.v.size()
	for side: float in [-1.0, 1.0]:
		_paw(b, side)
	_cache["lower"] = _bulked(b, n)
	return _cache["lower"]


# A fox's paw, standing high on its toes: from the slim ankle the foot runs down and forward to four neat toes (small
# black claws), the heel off the floor with a tuft behind it, a dewclaw inside, a pad under the toes.
static func _paw(b, side: float) -> void:
	var x := M.HIP_X * side
	b.use(K.LEG_L if side > 0.0 else K.LEG_R)
	var path := K.spline([Vector3(x, 0.235, -0.055), Vector3(x, 0.165, -0.058), Vector3(x, 0.1, -0.028), Vector3(x, 0.056, 0.025),
			Vector3(x, 0.04, 0.072)], 12)
	var cnt := path.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), P_FUR)
	b.sweep(path, Vector3.FORWARD, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 14.0
		var w := lerpf(0.03, 0.042, smoothstep(0.35, 1.0, t))
		var h := lerpf(0.032, 0.03, t)
		var heel := 0.013 * g(t - 0.3, 0.14) * maxf(-sin(a), 0.0)
		return Vector2(cos(a) * w, sin(a) * h - heel), true)
	for k in 4:
		var u := float(k) / 3.0 - 0.5
		var tz := 0.104 - 0.02 * absf(u) * 2.0
		var tx := x + u * 0.062 * side
		var c := Vector3(tx, 0.021, tz)
		b.group()
		b.paint(Color(0, 0, 0, 1), P_FUR)
		b.blob(c, 7, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.0138, 0.019, 0.026))
		var fwd := Vector3(u * 0.5 * side, 0.0, 1.0).normalized()
		var tip := c + fwd * 0.022 + Vector3(0, 0.005, 0)
		_claw(b, [tip - fwd * 0.005, tip + fwd * 0.012 + Vector3(0, -0.002, 0), tip + fwd * 0.022 + Vector3(0, -0.016, 0)], 0.0058)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_PAD)
	b.blob(Vector3(x, 0.013, 0.062), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.032, 0.011, 0.026))
	var dw := Vector3(x - side * 0.026, 0.105, -0.008)
	_claw(b, [dw, dw + Vector3(-side * 0.007, -0.009, 0.005), dw + Vector3(-side * 0.008, -0.021, 0.003)], 0.0052)
	for k in 3:
		var u := float(k) - 1.0
		var root := Vector3(x + u * 0.011 * side, 0.2 - 0.012 * absf(u), -0.08)
		var dir := Vector3(u * 0.3 * side, -0.55, -1.0).normalized()
		HH.lock(b, [root, root + dir * 0.028, root + dir * 0.05 + Vector3(0, -0.006, 0), root + dir * 0.064 + Vector3(0, -0.013, 0)],
				Vector3(0, 0.4, -1).normalized(), 0.018, 0.0065, 0.0)


# ---------------- the breeches and the belt ----------------

# Charcoal knee breeches (gold pinstripe in the shader) over his hips and thighs, from the waist (under the waistcoat)
# to buttoned cuffs just under the knee, where his socks begin; a crimson belt with a brass buckle.
const CUFF_Y := 0.66
static func _breeches_mesh() -> ArrayMesh:
	if _cache.has("breeches"):
		return _cache["breeches"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(0, 0, 0, 1), P_CLOTH)
	M.torso(b, 40, 1.0, 0.008, M.CROTCH_Y, 1.21)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_CLOTH)
		M.leg_tube(b, side, M.LEG_TOP, CUFF_Y, 0.008, 24, false)
		# the cuff: a band round the leg's foot, a little fuller, its edge rolled
		var cr := []
		var ys := [CUFF_Y + 0.045, CUFF_Y + 0.044, CUFF_Y + 0.004, CUFF_Y - 0.002, CUFF_Y + 0.006]
		var ds := [0.008, 0.013, 0.013, 0.009, 0.001]
		for k in ys.size():
			var ring := []
			for j in 24:
				ring.append(M.leg_point(side, ys[k], TAU * j / 24.0, ds[k]))
			cr.append(ring)
		b.group()
		b.paint(Color(1, 0, 0, 1), P_CLOTH)
		b.tube(cr, false)
	_cache["breeches"] = _bulked(b, b.v.size())
	return _cache["breeches"]


# The belt (a crimson strap with a brass buckle) and the brass buttons on the breeches' cuffs.
static func _belt_mesh() -> ArrayMesh:
	if _cache.has("belt"):
		return _cache["belt"]
	var b2 := K.Bag.new()
	b2.use(M.rule())
	for side: float in [-1.0, 1.0]:
		var p := HH.bulk(M.leg_point(side, CUFF_Y + 0.024, PI * 0.5, 0.017))
		var nn := (HH.bulk(M.leg_point(side, CUFF_Y + 0.024, PI * 0.5, 0.03)) - p).normalized()
		b2.group()
		b2.paint(Color(0, 0, 0, 1), P_IRON)
		b2.blob(p, 5, 10, func(d: Vector3) -> Vector3: return d * 0.0062 + nn * (d.dot(nn) * -0.0036))
	# the belt
	var pts := []
	for i in 48:
		var a := TAU * i / 48.0
		pts.append([HH.bulk(M.torso_out(BELT_Y, a, 0.013, 1.0)), torso_nrm(BELT_Y, a)])
	_strap(b2, pts, 0.03, 0.005, true, false)
	var bc := HH.bulk(M.torso_out(BELT_Y, PI * 0.5, 0.0, 1.0)) + Vector3(0, 0, 0.022)
	b2.use(["hips"])
	b2.group()
	b2.paint(Color(0, 0, 0, 1), P_IRON)
	b2.blob(bc, 6, 12, func(d: Vector3) -> Vector3:
		var sq := Vector3(signf(d.x) * pow(absf(d.x), 0.3), signf(d.y) * pow(absf(d.y), 0.3), d.z)
		return Vector3(sq.x * 0.026, sq.y * 0.021, sq.z * 0.005))
	_cache["belt"] = HH.finish(b2.commit())
	return _cache["belt"]


# ---------------- the stolen leash and collar (at his left hip) ----------------

# A red leash coiled in three loops, clipped to the belt on his left hip with a brass snap, its handle loop hanging
# out of the coil, and on its end a little studded pet collar with a gold bell (whoever wore it ran). The coil rides
# his left thigh (it hangs against it), the snap his hips; held clear of the thigh's outside.
static func _leash_weights(p: Vector3) -> Dictionary:
	var t := smoothstep(BELT_Y - 0.01, BELT_Y - 0.06, p.y)
	return {"hips": 1.0 - t, "upperleg.l": t}


static func _leash_mesh() -> ArrayMesh:
	if _cache.has("leash"):
		return _cache["leash"]
	var b := K.Bag.new()
	b.use(_leash_weights)
	# how far out the thigh's outside reaches at these heights (after his build)
	var reach := 0.0
	for y: float in [0.9, 0.95, 1.0, 1.05, 1.1]:
		for k in 24:
			reach = maxf(reach, HH.bulk(M.leg_point(1.0, y, TAU * k / 24.0, 0.008)).x)
	for k in 13:
		reach = maxf(reach, HH.bulk(M.torso_out(BELT_Y, -0.6 + 0.1 * k, 0.02, 1.0)).x)
	var x0 := reach + 0.012
	var cz := 0.005
	var cy := BELT_Y - 0.085
	# the snap on the belt (a brass ring and a hook down to the coil)
	var top := Vector3(x0 - 0.002, BELT_Y, cz)
	b.paint(Color(0, 0, 0, 1), P_IRON)
	_ring(b, top + Vector3(0, -0.008, 0), Vector3(1, 0, 0), 0.011, 0.0026, 14, 6)
	b.group()
	b.round_tube(K.spline([top + Vector3(0.002, -0.02, 0), top + Vector3(0.004, -0.032, 0.0), top + Vector3(0.006, -0.042, 0)], 4),
			Vector3.FORWARD, 6, func(_t: float) -> float: return 0.0032)
	# three loops, each an oval lying against his thigh, a little apart and turned
	for k in 3:
		var pts := []
		var ry := 0.06 - 0.004 * k
		var rz := 0.048 + 0.003 * k
		var tw := 0.25 * (float(k) - 1.0)
		var c := Vector3(x0 + 0.006 + 0.006 * k, cy - 0.006 * k, cz + 0.006 * (float(k) - 1.0))
		for i in 20:
			var a := TAU * i / 20.0
			var q := Vector2(cos(a) * rz, sin(a) * ry).rotated(tw)
			pts.append([c + Vector3(0.002 * sin(a * 2.0 + k), q.y, q.x), Vector3(1, 0, 0)])
		_strap(b, pts, 0.014, 0.004, true, false)
	# the handle loop hanging out of the coil's foot, and the strand down to the collar
	var foot := Vector3(x0 + 0.014, cy - 0.055, cz + 0.02)
	var strand := []
	for p: Vector3 in K.spline([foot, foot + Vector3(0.004, -0.03, 0.012), foot + Vector3(0.006, -0.05, 0.03)], 6):
		strand.append([p, Vector3(1, 0, 0)])
	_strap(b, strand, 0.011, 0.0035, false, false)
	var hl := []
	for i in 16:
		var a := TAU * i / 16.0
		hl.append([Vector3(x0 + 0.01, cy - 0.06 + sin(a) * 0.028, cz - 0.03 + cos(a) * 0.014), Vector3(1, 0, 0)])
	_strap(b, hl, 0.01, 0.0035, true, false)
	# the collar: a small band of crimson velvet with gold studs, hung in a loop off the strand's end, its buckle and the
	# bell at its foot
	var cc := foot + Vector3(0.012, -0.085, 0.036)
	var col := []
	for i in 22:
		var a := TAU * i / 22.0
		col.append([cc + Vector3(0.004 * sin(a), sin(a) * 0.032, cos(a) * 0.024), Vector3(1, 0, 0)])
	var col_b := b.v.size()
	_strap(b, col, 0.013, 0.004, true, true)
	for i in range(col_b, b.v.size()):
		b.part[i] = P_VELVET
	b.paint(Color(0, 0, 0, 1), P_IRON)
	_ring(b, cc + Vector3(0.006, 0.032, 0.0), Vector3(0, 0, 1), 0.007, 0.002, 12, 6)
	var bell := cc + Vector3(0.008, -0.044, 0.0)
	b.group()
	b.blob(bell, 7, 12, func(d: Vector3) -> Vector3:
		var w := 0.011 * (0.62 + 0.42 * smoothstep(0.4, -0.85, d.y))
		return Vector3(d.x * w, d.y * 0.012, d.z * w))
	b.group()
	b.blob(bell + Vector3(0, -0.012, 0), 4, 8, func(d: Vector3) -> Vector3: return d * 0.0032)
	b.group()
	b.round_tube([cc + Vector3(0.006, -0.031, 0), cc + Vector3(0.008, -0.029, 0), bell + Vector3(0, 0.011, 0)], Vector3.FORWARD, 5,
			func(_t: float) -> float: return 0.0014)
	_cache["leash"] = HH.finish(b.commit())
	return _cache["leash"]


# ---------------- the tail (its own bones: Sway) ----------------

# Out from under the belt at the small of his back, sweeping down and back behind him and out to his left, its tip
# lifting: a big fox's brush, slim at the root, full through the middle, white at the tip, the very end flickering into a
# small flame. Skinned to four bones in a chain (Sway).
const TAIL := [Vector3(0.0, 1.06, -0.1), Vector3(0.0, 1.04, -0.2), Vector3(0.01, 0.99, -0.31), Vector3(0.04, 0.93, -0.42),
		Vector3(0.09, 0.9, -0.53), Vector3(0.15, 0.9, -0.62), Vector3(0.21, 0.94, -0.69), Vector3(0.25, 1.0, -0.73),
		Vector3(0.27, 1.06, -0.74)]
const TAIL_SPLIT := [0.22, 0.46, 0.7]


static func _tail_path() -> Array:
	if not _cache.has("tail_path"):
		_cache["tail_path"] = K.spline(TAIL, 44)
	return _cache["tail_path"]


static func _tail_weights(t: float) -> Dictionary:
	var w := {}
	var ks := []
	for s in TAIL_SPLIT:
		ks.append(smoothstep(float(s) - 0.07, float(s) + 0.07, t))
	var ws := [1.0 - ks[0], ks[0] - ks[1], ks[1] - ks[2], ks[2]]
	for i in 4:
		if ws[i] > 0.001:
			w[Sway.BONES[i][2]] = ws[i]
	return w


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	var path := _tail_path()
	var cnt := path.size()
	var fr: Array = K.frames(path, Vector3(1.0, 0.0, 0.0))
	var sides := 22
	var rings := []
	var cols := []
	var ts := []
	for i in cnt:
		var t := float(i) / (cnt - 1)
		# bushy: slim at the root, fullest a little past the middle, then tapering all the way to a point
		var r := K.curve([[0.0, 0.034], [0.1, 0.056], [0.3, 0.09], [0.52, 0.104], [0.72, 0.094], [0.86, 0.07], [0.95, 0.036],
				[1.0, 0.004]], t)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			# tufts: soft ridges of fur spiralling a little along it, their crests standing out (a ragged outline)
			var x := float(j) / sides * 7.0 + t * 4.5
			var tooth := 1.0 - absf(fposmod(x, 1.0) * 2.0 - 1.0)
			var lobe := (0.26 * tooth * tooth - 0.08) * smoothstep(0.04, 0.25, t) * (1.0 - smoothstep(0.9, 1.0, t))
			var rr := r * (1.0 + lobe)
			ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * rr + (fr[i][1] as Vector3) * sin(a) * rr * 0.94)
		rings.append(ring)
		var tg: Vector3 = fr[i][2]
		cols.append(Color(tg.x * 0.5 + 0.5, tg.y * 0.5 + 0.5, tg.z * 0.5 + 0.5, 1.0))
		ts.append(t)
	var base: int = b.v.size()
	b.group()
	b.use(func(_p: Vector3) -> Dictionary: return {})
	_tube_col(b, rings, cols, P_TAIL)
	var wv := []
	for i in cnt:
		wv.append(_tail_weights(ts[i]))
	for i in cnt:
		b.use(_const_w(wv[i]))
		var ri: int = b.cur_rule
		for j in sides:
			b.wfn[base + i * sides + j] = ri
	_cache["tail"] = HH.finish(b.commit())
	return _cache["tail"]


static func _const_w(w: Dictionary) -> Callable:
	return func(_p: Vector3) -> Dictionary: return w


# The tip's flames: tongues round the last stretch of the tail, rising off it.
static func _tail_flames() -> ArrayMesh:
	if _cache.has("tail_flames"):
		return _cache["tail_flames"]
	var b := K.Bag.new()
	var path := _tail_path()
	var cnt := path.size()
	var fr: Array = K.frames(path, Vector3(1.0, 0.0, 0.0))
	# the flame at the tip: three tongues out of the last of it, along it and up, the biggest in the middle
	var spots := [[0.975, 0.0, 0.13, 0.085], [0.955, 2.1, 0.08, 0.055], [0.955, -2.1, 0.08, 0.055]]
	var seed := 70.0
	for e in spots:
		var t: float = e[0]
		var i := int(t * (cnt - 1))
		var tg: Vector3 = fr[i][2]
		var a: float = e[1]
		var out: Vector3 = ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)).normalized()
		var root: Vector3 = path[i]
		var dir := (tg + Vector3.UP * 0.5 + out * 0.2 * absf(signf(a))).normalized()
		b.use(_const_w(_tail_weights(t)))
		_tongue(b, root, dir, out, e[2], e[3], seed)
		seed += 1.0
	_cache["tail_flames"] = b.commit()
	return _cache["tail_flames"]


# What wags: the tail, on four helper bones in a chain off his hips (each at rest exactly on the hips, so without Sway
# the tail just follows them). Every frame, after the animation and the crouch, Sway turns each about its pivot: a lazy
# wag side to side that runs down the tail (each bone a beat behind the one above), a damped spring pushed by his
# motion (it trails as he sets off, streams back and up as he runs, swings on as he stops), never in through his legs.
# (hellhound.gd's Sway, with a fox's lazy swish: slower, wider at the tip.)
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, pivot (model space at rest), yaw range, pitch range,
	#  stiffness, damping, wag amplitude (radians), wag phase lag]
	const BONES := [
		["fox.tail0", "hips", "kneeIK.l", Vector3(0.0, 1.06, -0.1), Vector2(-0.4, 0.4), Vector2(-0.2, 0.7), 34.0, 4.6, 0.12, 0.0],
		["fox.tail1", "fox.tail0", "kneeIK.r", Vector3(0.008, 1.002, -0.284), Vector2(-0.5, 0.5), Vector2(-0.3, 0.6), 26.0, 3.6, 0.16, 0.9],
		["fox.tail2", "fox.tail1", "elbowIK.l", Vector3(0.074, 0.91, -0.495), Vector2(-0.55, 0.55), Vector2(-0.35, 0.5), 20.0, 3.0, 0.2, 1.8],
		["fox.tail3", "fox.tail2", "elbowIK.r", Vector3(0.186, 0.924, -0.662), Vector2(-0.6, 0.6), Vector2(-0.4, 0.5), 16.0, 2.6, 0.24, 2.7],
	]

	var _b := []
	var _th := []
	var _om := []
	var _last := Vector3.ZERO
	var _vel := Vector3.ZERO
	var _acc := Vector3.ZERO
	var _t := 0.0
	var _ph := 0.0
	var _known := false
	var _ordered := false

	# Adds the helper bones (once; false if the skin was made already without them: the tail then follows the hips).
	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0][0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		if sk.find_bone("hips") < 0:
			return false
		for e in BONES:
			var i := sk.add_bone(e[0])
			sk.set_bone_parent(i, sk.find_bone(e[1]))
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	# A mesh with its stand-in bones swapped for the helper bones (or for the hips).
	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, have: bool) -> ArrayMesh:
		var key := "sway" if have else "plain"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for e in BONES:
			swap[K.bone_index(e[2])] = sk.find_bone(e[0]) if have else K.bone_index("hips")
		var arr := mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		for i in bones.size():
			if swap.has(bones[i]):
				bones[i] = swap[bones[i]]
		arr[Mesh.ARRAY_BONES] = bones
		var fmt := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		if arr[Mesh.ARRAY_CUSTOM1] != null:
			fmt |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
		mesh.set_meta(key, out)
		return out

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _ordered:
			# (after the crouch and anything else that bends him: the rig adds those after the body is built)
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			for e in BONES:
				var bi := sk.find_bone(e[0])
				var pi := sk.find_bone(e[1])
				if bi < 0 or pi < 0:
					return
				_b.append([bi, sk.get_bone_global_rest(pi).affine_inverse() * (e[3] as Vector3)])
				_th.append(Vector2.ZERO)
				_om.append(Vector2.ZERO)
			_ph = float(get_instance_id() % 1000) * 0.37
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var g := sk.global_transform
		var gb := g.basis.orthonormalized()
		var hips := sk.find_bone("hips")
		var hp := sk.get_bone_global_pose(hips)
		var turn := (hp.basis * sk.get_bone_global_rest(hips).basis.inverse()).orthonormalized()
		var at := g * hp.origin
		var vl := Vector3.ZERO
		var al := Vector3.ZERO
		if _known and dt > 0.0:
			var v := (at - _last) / dt
			var nv := _vel.lerp(v, 1.0 - exp(-dt * 6.0))
			_acc = _acc.lerp((nv - _vel) / dt, 1.0 - exp(-dt * 6.0))
			_vel = nv
			vl = turn.inverse() * (gb.inverse() * _vel)
			al = turn.inverse() * (gb.inverse() * _acc)
			if not vl.is_finite() or vl.length() > 40.0:
				vl = Vector3.ZERO
			if not al.is_finite() or al.length() > 80.0:
				al = Vector3.ZERO
		_last = at
		var speed := Vector2(vl.x, vl.z).length() / maxf(g.basis.get_scale().x, 0.01)
		var run := clampf(speed / 7.0, 0.0, 1.0)
		# (the hips' pitch: bent forward in a crouch the tail lifts so it stays off the floor)
		var bend := clampf(-(turn * Vector3.UP).z, -1.0, 1.0)
		for i in BONES.size():
			var e: Array = BONES[i]
			var bi: int = _b[i][0]
			var piv: Vector3 = _b[i][1]
			var sw := float(e[8]) * (1.0 - 0.5 * run) * (sin(_t * 1.55 + _ph - float(e[9])) + 0.3 * sin(_t * 0.83 + _ph * 1.7 - float(e[9])))
			var lift := (0.45 if i == 0 else 0.2) * run + (0.5 if i == 0 else 0.0) * maxf(bend, 0.0)
			var push := Vector2(-al.x * 0.012, al.z * 0.01) * (1.0 + i * 0.4)
			var lo := Vector2((e[4] as Vector2).x, (e[5] as Vector2).x)
			var hi := Vector2((e[4] as Vector2).y, (e[5] as Vector2).y)
			var aim := (Vector2(sw, lift) + push).clamp(lo, hi)
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (float(e[6]) * (aim - th) - float(e[7]) * om) * dt
			th += om * dt
			th = th.clamp(lo, hi)
			_th[i] = th
			_om[i] = om
			var b := Basis(Vector3.UP, th.x) * Basis(Vector3.RIGHT, th.y)
			sk.set_bone_pose_position(bi, piv - b * piv)
			sk.set_bone_pose_rotation(bi, b.get_rotation_quaternion())
		_known = true


# ---------------- his crown: small ringed horns with a bell ----------------

# Any demon can wear them: built for his head and fitted to whatever head the hull describes (scaled to its width,
# set on its top), as the gargoyle's are.
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "FoxfireHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = HH.horn_mesh()
	mi.material_override = HH.material()
	var own := hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


# ---------------- wings: a swindler's (Dec 11, Ted: "his wings just don't match his seeming personality, or other
# clothing") ----------------
# demon_wings.gd's wing, a little bigger, dressed like his waistcoat: the membrane in its plum-and-black harlequin with
# gold hairlines, a card suit on every panel (spade, heart, diamond, club, gold-edged), gold piping down every bone, the
# trailing edge hemmed with a row of gold coins and, past them, fox-fire licking off the edge; the bones black lacquer,
# the claws gold. Showy and sleek: a con man's cape, not a bat's.

const WING_ROOT := Vector3(0.095, 1.71, -0.142)
const WING_SCALE := 0.64

static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := wing_materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


static func wing_materials() -> Array:
	if _cache.has("wing_mats"):
		return _cache["wing_mats"]
	# (Godot turns a Color sent to a vec3 uniform linear, and the shader does it again: send them as seen, pre-undone)
	var cols := {
		"vest_col": PALETTE["vest"], "vest_dark_col": PALETTE["vest_dark"], "gold_col": PALETTE["iron"],
		"gold_dark_col": PALETTE["iron_dark"], "velvet_col": PALETTE["velvet"], "ink_col": PALETTE["card_black"],
		"fire_deep_col": PALETTE["ember_deep"], "fire_col": PALETTE["ember"], "fire_hot_col": PALETTE["ember_hot"],
		"ebony_col": PALETTE["horn"]}
	var params := {}
	for k in cols:
		params[k] = Color(cols[k]).linear_to_srgb()
	var skin := K.material("vixen_wing2", WING_SHADER, params)
	var bone := K.material("vixen_wing_bone", WING_BONE_SHADER, params)
	_cache["wing_mats"] = [skin, bone]
	return _cache["wing_mats"]


# demon_wings.gd's membrane: UV.x along the fingers (0 at the wrist, 1 at the trailing edge), UV.y panel + across,
# COLOR.r how far from a bone (0 on one).
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform vec3 vest_col; uniform vec3 vest_dark_col; uniform vec3 gold_col; uniform vec3 gold_dark_col;
uniform vec3 velvet_col; uniform vec3 ink_col;
uniform vec3 fire_deep_col; uniform vec3 fire_col; uniform vec3 fire_hot_col;
varying vec2 pv;
varying float thin;
uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h2(vec2 p) {
	ivec2 c = ivec2(floor(p));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) + 2654435769u));
	return float(h & 16777215u) / 16777215.0;
}
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
// a playing card's suits in a unit box (q from the middle, y up): < 0 inside (as vixen_head.gd's cards)
float pip(vec2 q, float suit) {
	if (suit < 0.5) {
		vec2 s = vec2(abs(q.x), -q.y + 0.12) * 1.25;
		float b = s.x * s.x + s.y * s.y - 0.25;   // (under 0 inside the shape, so never pow())
		float hr = b * b * b - s.x * s.x * s.y * s.y * s.y * 0.6;
		float stem = max(abs(q.x) - 0.03 - 0.12 * smoothstep(-0.15, -0.42, q.y), max(q.y + 0.05, -q.y - 0.42));
		return min(hr * 40.0, stem);
	} else if (suit < 1.5) {
		vec2 s = vec2(abs(q.x), q.y + 0.05) * 1.2;
		float b = s.x * s.x + s.y * s.y - 0.25;
		return (b * b * b - s.x * s.x * s.y * s.y * s.y * 0.6) * 40.0;
	} else if (suit < 2.5) {
		return abs(q.x) / 0.62 + abs(q.y) - 0.42;
	}
	float a = length(q - vec2(0.0, 0.17)) - 0.15;
	float b = length(vec2(abs(q.x) - 0.15, q.y + 0.04)) - 0.15;
	float stem = max(abs(q.x) - 0.03 - 0.1 * smoothstep(-0.1, -0.4, q.y), max(q.y, -q.y - 0.42));
	return min(min(a, b), stem);
}
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	float x = pv.x;
	vec3 c;
	vec3 emit = vec3(0.0);
	float metal = 0.0;
	float rough = 0.42;
	float spec = 0.5;
	// where the cloth ends: a row of coins hangs across it; past them, to the mesh's own end, fox-fire
	float hem = 0.83;
	float cu = across * 8.0 + 0.5 * mod(panel, 2.0);
	vec2 cq = vec2(fract(cu) - 0.5, (x - hem) / 0.075);
	float cd = length(cq);
	float far_ = smoothstep(0.15, 0.5, fwidth(cu));
	if (cd < 0.47) {
		// ---- a gold coin: a raised milled rim, a diamond pip struck in its face, worn bright on the high spots
		float rim = smoothstep(0.33, 0.37, cd);
		float mill = 0.5 + 0.5 * sin(atan(cq.y, cq.x) * 28.0);
		float dia = 1.0 - step(0.0, pip(cq / 0.42, 2.0));
		float wear = n2(vec2(floor(cu) * 7.1, panel * 3.3) + cq * 9.0);
		c = mix(gold_dark_col, gold_col, 0.55 + 0.3 * wear);
		c = mix(c, gold_col * 1.15, rim * (0.6 + 0.4 * mill * (1.0 - far_)));
		c = mix(c, gold_col * 1.2, dia * 0.7);
		c *= 1.0 - 0.35 * smoothstep(0.42, 0.47, cd);
		metal = 0.6;
		rough = 0.32;
		spec = 0.65;
		emit = lin(gold_col) * 0.05;
	} else if (x > hem) {
		// ---- fox-fire: tongues of flame licking off the edge, each its own height, flickering and swaying
		float f = (x - hem) / (1.0 - hem);
		float t = across * 11.0 + panel * 3.3;
		float wav = sin(f * 4.5 - TIME * 5.0 + floor(t) * 1.9) * 0.2 * f;
		float k = floor(t + wav);
		float col = fract(t + wav) - 0.5;
		float hgt = 0.55 + 0.45 * n2(vec2(k * 1.7, TIME * 1.6));
		float hw = 0.48 * (1.0 - f / hgt);
		if (f > hgt || abs(col) > hw) { discard; }
		float heat = (1.0 - f / hgt) * (0.55 + 0.45 * (1.0 - abs(col) / max(hw, 0.001)));
		c = mix(fire_deep_col, fire_col, smoothstep(0.05, 0.5, heat));
		c = mix(c, fire_hot_col, smoothstep(0.55, 0.95, heat));
		emit = lin(c) * (1.6 + 0.4 * sin(TIME * 9.0 + k * 2.3));
		c *= 0.4;
		rough = 0.9;
		spec = 0.1;
	} else {
		// ---- the cloth: his waistcoat's harlequin (plum and black diamonds, gold hairlines), satin
		vec2 dd = vec2(across * 4.0, x * 7.0);
		float da = dd.x + dd.y;
		float db = dd.x - dd.y;
		float chk = mod(floor(da) + floor(db), 2.0);
		float fw = max(fwidth(da), fwidth(db));
		chk = mix(chk, 0.5, smoothstep(0.3, 0.9, fw));
		float ed = min(min(fract(da), 1.0 - fract(da)), min(fract(db), 1.0 - fract(db)));
		float gl = (1.0 - smoothstep(0.025, 0.06, ed)) * (1.0 - smoothstep(0.25, 0.7, fw));
		float sat = n2(vec2(x * 14.0, across * 9.0 + panel * 5.0));
		c = mix(vest_col, vest_dark_col, chk) * (0.88 + 0.2 * sat);
		c = mix(c, gold_col * 0.85, gl * 0.65);
		// a card suit on every panel, gold-edged (hearts and diamonds crimson, spades and clubs ink)
		float suit = mod(panel, 4.0);
		float w = max(0.4 * x, 0.05);
		vec2 sq = vec2((across - 0.5) * w, (0.56 - x) * 0.7) / 0.11;
		float s_in = pip(sq, suit);
		float s_out = pip(sq * 0.8, suit);
		bool red = suit > 0.5 && suit < 2.5;
		if (s_out < 0.0) {
			c = gold_col * 0.95;
			metal = 0.55;
			rough = 0.35;
			if (s_in < 0.0) {
				c = red ? velvet_col : ink_col;
				metal = 0.0;
				rough = 0.3;
				spec = 0.6;
			}
		}
		// gold piping down every bone, and a gold hem line just above the coins
		float pipe = 1.0 - smoothstep(0.035, 0.06, thin);
		float hl = 1.0 - smoothstep(0.004, 0.008, abs(x - hem + 0.045));
		float g = max(pipe, hl);
		c = mix(c, mix(gold_dark_col, gold_col, 0.7), g);
		metal = mix(metal, 0.6, g);
		rough = mix(rough, 0.3, g);
	}
	ALBEDO = lin(c);
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = emit;
	BACKLIGHT = lin(velvet_col) * 0.15 * thin;
}
"""

# The bones (demon_wings.gd: COLOR its shade, the claws pale): black lacquer, the claws gold.
const WING_BONE_SHADER := """
shader_type spatial;
uniform vec3 ebony_col; uniform vec3 gold_col; uniform vec3 gold_dark_col;
varying vec3 vc;
void vertex() { vc = COLOR.rgb; }
void fragment() {
	bool claw = vc.r > 0.4;
	vec3 c = claw ? mix(gold_dark_col, gold_col, 0.75) : ebony_col;
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	METALLIC = claw ? 0.6 : 0.0;
	ROUGHNESS = claw ? 0.32 : 0.2;
	SPECULAR = claw ? 0.6 : 0.7;
}
"""
