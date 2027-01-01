# The Hellhound (demon; the Hellhound / Pegasus Knight pair, Dec 8: Ted's "Hellhounds vs Pegasi?"). An ORIGINAL design
# (the SDXL pictures in tools/previews/concepts/beasts/hellhound_demon_* were mood only): a lean, powerful hound-man out
# of hell, a warrior on two legs, menacing but a game character, with a grin about him.
#   - a body of his own (Characters.TALL_FIGURE has no entry: only his own pieces mix with him), shaped on the tall
#     men's figure (tall_figure_m.gd, M: its torso, arms and legs, so every joint bends as theirs do) and moved through
#     hellhound_head.gd's `bulk`: a deep chest, a hound's tucked waist, a thick neck carried forward, corded forearms,
#     haunch-like thighs, lean high calves, slim ankles;
#   - thick black fur all over (the shader's: strands, clumps, a sheen at the edges), ember cracks glowing through it in
#     patches and his heart glowing and beating through his chest; locks of fur (hellhound_head.gd's `lock`, layered,
#     never stacked strips) bristling at the elbows, the shoulders, the hocks, and a ruff round his neck;
#   - a mane of fire round his neck and shoulders and up the back of his head: tongues of flame on curved cards, licking
#     and flickering in their own shader (no particles);
#   - a spiked iron collar (spikes red-hot at the points) with a ring at the front and a broken chain hanging from it;
#     a leather dog's harness (a band round his chest, a strap down each side of his chest to it, a Y down his back
#     between the wings), riveted; leather bracers bound with iron; a wide belt with an iron buckle and a ragged,
#     smouldering kilt, front and back panels, the front's sigil (a flame in a broken ring) glowing;
#   - clawed hands (four fingers and a thumb, black claws, leathery pads), big hound paws standing high on their toes
#     (four toes, black claws, a dewclaw, a tuft at the hock);
#   - a bushy tail with a flaming tip: out from the small of his back, down and curling up out to his left, on helper
#     bones of its own (Sway: a lazy wag, trailing as he sets off, streaming back as he runs);
#   - small, ragged demon wings (demon_wings.gd's, scaled down, the membranes torn and singed: their own shader);
#   - his head and crown (short charred horns): hellhound_head.gd.
# Model space at rest (tall_kit.gd), skinned by the Bag; one material (the head file's) for all of him but his flames
# and his wings.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const HH = preload("res://scripts/tall/hellhound_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "Hellhound"
const LABEL := "Hellhound"
const ROLE := "demon"
const CROWN := "horns_hellhound"
const CROWN_LABEL := "Horns of the Hellhound"
const PALETTE := HH.PALETTE

const P_FUR := HH.P_FUR
const P_LOCK := HH.P_LOCK
const P_CLAW := HH.P_CLAW
const P_LEATHER := HH.P_LEATHER
const P_IRON := HH.P_IRON
const P_CLOTH := HH.P_CLOTH
const P_PAD := HH.P_PAD

const BELT_Y := 1.165
const CHEST_BAND_Y := 1.552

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
			_unshadowed(K.put(sk, "Hellhound_HeadFlames", _head_flames(), fire))
		"upper":
			K.put(sk, "Hellhound_Body", _upper_mesh(), m)
			K.put(sk, "Hellhound_Gear", _gear_mesh(), m)
			K.put(sk, "Hellhound_Fur", _fur_mesh(), m)
			_unshadowed(K.put(sk, "Hellhound_Mane", _mane_mesh(), fire))
		"lower":
			K.put(sk, "Hellhound_Legs", _lower_mesh(), m)
			K.put(sk, "Hellhound_Kilt", _kilt_mesh(), m)
			K.put(sk, "Hellhound_Tail", Sway.remapped(_tail_mesh(), sk, tail), m)
			_unshadowed(K.put(sk, "Hellhound_TailFire", Sway.remapped(_tail_flames(), sk, tail), fire))
			if tail and sk.get_node_or_null("HellhoundSway") == null:
				var s := Sway.new()
				s.name = "HellhoundSway"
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


# ---------------- gear: collar, chain, harness, bracers ----------------

# The collar's middle at angle a round his neck (a = 0 his left, PI / 2 his front): a band round the column of his
# neck, a little lower in front (his neck leans forward), over the mane's roots.
const COLLAR_H := 0.05
static func _collar_y(a: float) -> float:
	return 1.932 - 0.012 * sin(a)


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


static func _gear_mesh() -> ArrayMesh:
	if _cache.has("gear"):
		return _cache["gear"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the collar: a thick forged band, a raised rim along each edge
	var segs := 48
	var rings := []
	var secs := [[-0.5, -0.002], [-0.5, 0.012], [-0.46, 0.02], [-0.38, 0.021], [-0.3, 0.016], [0.3, 0.016], [0.38, 0.021],
			[0.46, 0.02], [0.5, 0.012], [0.5, -0.002]]
	for k in secs.size():
		var sec: Array = secs[k]
		var ring := []
		for i in segs:
			var a := TAU * i / segs
			ring.append(_collar_point(a, sec[0] * COLLAR_H, sec[1]))
		rings.append(ring)
	rings.append(rings[0])
	b.group()
	b.paint(Color(0, 0, 0, 1), P_IRON)
	b.tube(rings, false)
	# the spikes: iron cones standing out of the band, red-hot at the points (none at the front, where the ring hangs)
	for i in 11:
		var a := PI * 0.5 + 0.55 + (TAU - 1.1) * float(i) / 10.0
		var root := _collar_point(a, 0.0, 0.012)
		var c := HH.bulk(Vector3(0.0, _collar_y(a), M.neck_zc(_collar_y(a))))
		var out := Vector3(root.x - c.x, 0.012, root.z - c.z).normalized()
		b.use(_at(root))
		b.group()
		b.paint(Color(0, 1, 0, 1), P_IRON)
		var path := [root - out * 0.006, root + out * 0.02, root + out * 0.05]
		b.round_tube(path, Vector3.UP, 8, func(t: float) -> float: return 0.012 * (1.0 - t) + 0.0004)
	b.use(M.rule())
	# the ring at the front, and the broken chain hanging from it down his chest
	var front := _collar_point(PI * 0.5, -0.012, 0.02)
	b.use(_at(front))
	b.paint(Color(0, 0, 0, 1), P_IRON)
	_ring(b, front + Vector3(0, -0.018, 0.006), Vector3(1, 0, 0), 0.02, 0.0042, 14, 6)
	var top := front + Vector3(0, -0.038, 0.006)
	var links := 5
	for k in links:
		var y := top.y - 0.008 - k * 0.025
		var z := maxf(torso_out(y, PI * 0.5, 0.014).z + 0.006, torso_out(y, PI * 0.5, 0.0).z + 0.034 * smoothstep(1.74, 1.8, y))
		var c := Vector3(0.002 * k, y, maxf(z, top.z - 0.004 * k))
		b.use(_at(c))
		var ax := Vector3(1, 0, 0) if k % 2 == 0 else Vector3(0, 0, 1)
		_link(b, c, ax, 0.03, 0.019, 0.0052, k == links - 1)
	# the harness: a band round his chest under the pectorals, a strap down each side of his chest from the collar to
	# it, a Y down his back (from the collar each side to a ring between his shoulder blades, one strap down his spine
	# to the band, between the wings)
	b.use(M.rule())
	var band := []
	for i in 48:
		var a := TAU * i / 48.0
		band.append([torso_out(CHEST_BAND_Y, a, 0.006), torso_nrm(CHEST_BAND_Y, a)])
	_strap(b, band, 0.034, 0.006, true)
	for side: float in [-1.0, 1.0]:
		var pts := []
		for k in 12:
			var t := float(k) / 11.0
			var y := lerpf(1.858, CHEST_BAND_Y + 0.01, t)
			var x := lerpf(0.082, 0.112, t) * side
			var a := M.front_a(y, x)
			pts.append([torso_out(y, a, 0.007), torso_nrm(y, a)])
		_strap(b, pts, 0.028, 0.005)
		# the ring where it meets the band
		var ra := M.front_a(CHEST_BAND_Y + 0.004, 0.112 * side)
		b.paint(Color(0, 0, 0, 1), P_IRON)
		_ring(b, torso_out(CHEST_BAND_Y + 0.004, ra, 0.014), torso_nrm(CHEST_BAND_Y + 0.004, ra), 0.017, 0.0034, 14, 6)
		# the back: from the collar down to the ring between his shoulder blades
		var bp := []
		for k in 8:
			var t := float(k) / 7.0
			var y := lerpf(1.885, 1.79, t)
			var x := lerpf(0.105, 0.012, t) * side
			var a := M.back_a(y, x)
			bp.append([torso_out(y, a, 0.007), torso_nrm(y, a)])
		_strap(b, bp, 0.026, 0.005)
	var sp := []
	for k in 10:
		var y := lerpf(1.785, CHEST_BAND_Y + 0.01, float(k) / 9.0)
		var a := M.back_a(y, 0.0)
		sp.append([torso_out(y, a, 0.007), torso_nrm(y, a)])
	_strap(b, sp, 0.028, 0.005)
	var ba := M.back_a(1.79, 0.0)
	b.paint(Color(0, 0, 0, 1), P_IRON)
	_ring(b, torso_out(1.79, ba, 0.013), torso_nrm(1.79, ba), 0.02, 0.0038, 16, 6)
	# the bracers: leather from below the elbow to the wrist, bound with two iron bands, a rolled lip at each end
	for side: float in [-1.0, 1.0]:
		var br := []
		var xs := [0.775, 0.782, 0.8, 0.84, 0.88, 0.92, 0.94, 0.948]
		var ds := [0.003, 0.01, 0.012, 0.011, 0.01, 0.009, 0.009, 0.003]
		for k in xs.size():
			var ring := []
			for j in 20:
				ring.append(arm_out(side, xs[k], TAU * j / 20.0, ds[k]))
			br.append(ring)
		b.group()
		b.paint(Color(0, 0, 0, 1), P_LEATHER)
		b.tube(br, false)
		for xb: float in [0.808, 0.925]:
			var ir := []
			for k in 4:
				var ring := []
				var dd: float = [0.01, 0.016, 0.016, 0.01][k] + (0.0 if xb < 0.9 else -0.001)
				var xx: float = xb + [-0.007, -0.006, 0.006, 0.007][k]
				for j in 20:
					ring.append(arm_out(side, xx, TAU * j / 20.0, dd))
				ir.append(ring)
			b.group()
			b.paint(Color(0, 0, 0, 1), P_IRON)
			b.tube(ir, false)
	_cache["gear"] = HH.finish(b.commit())
	return _cache["gear"]


# A chain link round `c`, its long axis down, its plane facing `ax` (a stadium swept round); the last one broken open
# at its foot.
static func _link(b, c: Vector3, ax: Vector3, L: float, W: float, r: float, broken: bool) -> void:
	var side := ax.cross(Vector3.UP).normalized()
	var path := []
	var n := 16
	for i in n + 1:
		var a := TAU * i / n
		path.append(c + side * cos(a) * W * 0.5 - Vector3.UP * sin(a) * L * 0.5)
	if broken:
		# a gap at its foot, the two ends splayed
		path = path.slice(6, 15)
		path[0] += side * 0.002
		path[path.size() - 1] -= side * 0.002
	b.group()
	b.paint(Color(0, 0, 0, 1), P_IRON)
	b.round_tube(path, ax, 6, func(_t: float) -> float: return r, broken)


# ---------------- fur: locks at the shoulders, elbows, chest ----------------

static func _fur_mesh() -> ArrayMesh:
	if _cache.has("fur"):
		return _cache["fur"]
	var b := K.Bag.new()
	for side: float in [-1.0, 1.0]:
		# the elbows: a burst of long locks out of the back of each forearm above the bracer, swept back toward the
		# elbow and out
		for k in 6:
			var u := float(k) / 5.0
			var phi := lerpf(-2.5, -0.5, u) + 0.12 * sin(k * 2.3)
			var root := arm_out(side, 0.79 + 0.01 * sin(k * 1.7), phi, -0.004)
			var nrm := arm_nrm(side, 0.79, phi)
			var back := Vector3(-side, 0.0, 0.0)
			var L := 0.085 + 0.035 * sin(PI * u) + 0.01 * sin(k * 3.1)
			var pts := [root, root + back * L * 0.35 + nrm * 0.014, root + back * L * 0.72 + nrm * 0.03, root + back * L + nrm * 0.05]
			b.use(_at(root))
			HH.lock(b, pts, nrm, 0.022, 0.008, 0.35)
	# the mane: two layers of ruff round the foot of his neck under the collar, lying down over his shoulders and back,
	# a bib of it down his chest; ONE shell a layer, its edge in soft points (HH.ruff), ember at the points
	b.use(M.rule())
	for layer in 2:
		var roots := []
		var nrms := []
		var outs := []
		var lens := []
		var n := 72
		for j in n:
			var a := TAU * float(j) / n + PI * 0.5
			var y := _collar_y(a) - 0.032 - 0.03 * layer
			var root := _collar_point(a, y - _collar_y(a), -0.004)
			var c := HH.bulk(Vector3(0.0, y, M.neck_zc(clampf(y, 1.84, 2.04))))
			var radial := Vector3(root.x - c.x, 0.0, root.z - c.z).normalized()
			var front := maxf(sin(a), 0.0)
			var side := absf(cos(a))
			roots.append(root)
			nrms.append((radial + Vector3.UP * 0.35).normalized())
			outs.append((radial * lerpf(0.4, 0.75, side) + Vector3.DOWN * lerpf(0.92, 0.66, side)).normalized())
			lens.append((0.11 + 0.06 * front + 0.03 * maxf(-sin(a), 0.0)) * (1.0 + 0.3 * layer))
		HH.ruff(b, roots, nrms, outs, lens, 15.0 - layer, 0.5 * layer, 0.018 - 0.004 * layer, 0.45, func(p: Vector3) -> Vector3:
			return p - HH.bulk(Vector3(0.0, p.y, M.neck_zc(clampf(p.y, 1.84, 2.04)))), true, func(p: Vector3, v: float) -> Vector3:
			# (riding on him: never inside his shoulders or chest)
			if v <= 0.0 or p.y > M.TOP_Y - 0.01:
				return p
			var c := HH.bulk(Vector3(0.0, p.y, M.neck_zc(clampf(p.y, 1.84, 2.04))))
			var dxz := Vector2(p.x - c.x, (p.z - c.z) / 1.05)
			var a := atan2(dxz.y, dxz.x)
			var sp := torso_out(p.y, a, 0.01 + 0.012 * v)
			var want := Vector2(sp.x - c.x, sp.z - c.z).length()
			var have := Vector2(p.x - c.x, p.z - c.z).length()
			if have < want:
				var k := want / maxf(have, 1e-4)
				return Vector3(c.x + (p.x - c.x) * k, p.y, c.z + (p.z - c.z) * k)
			return p)
	_cache["fur"] = HH.finish(b.commit())
	return _cache["fur"]


# ---------------- flames: the mane, the back of the head, the tail's tip ----------------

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


static func _mane_mesh() -> ArrayMesh:
	if _cache.has("mane"):
		return _cache["mane"]
	var b := K.Bag.new()
	# a few big tongues growing out of the mane round the back of his neck and over his shoulders (none in front)
	var spots := [[-PI * 0.5, 0.32, 0.18], [-PI * 0.5 - 0.62, 0.27, 0.155], [-PI * 0.5 + 0.62, 0.27, 0.155],
			[-PI * 0.5 - 1.2, 0.22, 0.13], [-PI * 0.5 + 1.2, 0.22, 0.13], [PI + 0.15, 0.16, 0.11], [-0.15, 0.16, 0.11]]
	var seed := 1.0
	for e in spots:
		var a: float = e[0]
		var y := _collar_y(a) - 0.045
		var root := _collar_point(a, y - _collar_y(a), 0.012)
		var c := HH.bulk(Vector3(0.0, y, M.neck_zc(clampf(y, 1.84, 2.04))))
		var radial := Vector3(root.x - c.x, 0.0, root.z - c.z).normalized()
		var dir := (Vector3.UP + radial * 0.32 + Vector3(0, 0, -0.3)).normalized()
		b.use(_at(root))
		_tongue(b, root, dir, radial, e[1], e[2], seed)
		seed += 1.0
	_cache["mane"] = b.commit()
	return _cache["mane"]


# Up the back of his head (on the head bone): two tongues behind his ears, out of the top of the ruff.
static func _head_flames() -> ArrayMesh:
	if _cache.has("head_flames"):
		return _cache["head_flames"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var C := HH.C
	for s: float in [-1.0, 1.0]:
		var d := Vector3(0.05 * s, 0.09, -0.12).normalized()
		var root := HH.grow(C + d * HH._radius(d) * 0.95)
		var out := Vector3(0.3 * s, 0.0, -1.0).normalized()
		var dir := (Vector3.UP * 0.8 + out * 0.6).normalized()
		_tongue(b, root, dir, out, 0.17, 0.1, 40.0 + s)
	_cache["head_flames"] = b.commit()
	return _cache["head_flames"]


# ---------------- the lower body: legs, paws, belt ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0, 0, 0, 1), P_FUR)
		M.leg_tube(b, side, M.LEG_TOP, 0.16, 0.0, 20, true)
	var n := b.v.size()
	for side: float in [-1.0, 1.0]:
		_paw(b, side)
	_belt(b)
	_cache["lower"] = _bulked(b, n)
	return _cache["lower"]


# A hound's paw, standing high on its toes: from the slim ankle the foot runs down and forward to four fat toes
# (black claws), the heel off the floor with a tuft of fur behind it, a dewclaw inside, a pad under the toes.
static func _paw(b, side: float) -> void:
	var x := M.HIP_X * side
	b.use(K.LEG_L if side > 0.0 else K.LEG_R)
	var path := K.spline([Vector3(x, 0.235, -0.058), Vector3(x, 0.165, -0.062), Vector3(x, 0.1, -0.03), Vector3(x, 0.058, 0.025),
			Vector3(x, 0.042, 0.075)], 12)
	var cnt := path.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), P_FUR)
	b.sweep(path, Vector3.FORWARD, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 14.0
		# narrow at the ankle, broadening to the toes; the heel's knob behind (the frame's up is forward along the foot)
		var w := lerpf(0.034, 0.05, smoothstep(0.35, 1.0, t))
		var h := lerpf(0.036, 0.034, t)
		var heel := 0.016 * g(t - 0.3, 0.14) * maxf(-sin(a), 0.0)
		return Vector2(cos(a) * w, sin(a) * h - heel), true)
	# four toes round the front, each a fat oval with a claw hooking down to the floor
	for k in 4:
		var u := float(k) / 3.0 - 0.5
		var tz := 0.112 - 0.022 * absf(u) * 2.0
		var tx := x + u * 0.074 * side
		var c := Vector3(tx, 0.024, tz)
		b.group()
		b.paint(Color(0, 0, 0, 1), P_FUR)
		b.blob(c, 7, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.0165, 0.022, 0.03))
		var fwd := Vector3(u * 0.5 * side, 0.0, 1.0).normalized()
		var tip := c + fwd * 0.026 + Vector3(0, 0.006, 0)
		_claw(b, [tip - fwd * 0.006, tip + fwd * 0.016 + Vector3(0, -0.002, 0), tip + fwd * 0.03 + Vector3(0, -0.02, 0)], 0.0075)
	# the pad under the toes
	b.group()
	b.paint(Color(1, 1, 1, 1), P_PAD)
	b.blob(Vector3(x, 0.014, 0.066), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.038, 0.012, 0.03))
	# a dewclaw up the inside
	var dw := Vector3(x - side * 0.03, 0.11, -0.01)
	_claw(b, [dw, dw + Vector3(-side * 0.008, -0.01, 0.006), dw + Vector3(-side * 0.01, -0.025, 0.004)], 0.0065)
	# the tuft at the hock, swept back and down
	for k in 3:
		var u := float(k) - 1.0
		var root := Vector3(x + u * 0.012 * side, 0.205 - 0.012 * absf(u), -0.088)
		var dir := Vector3(u * 0.3 * side, -0.55, -1.0).normalized()
		HH.lock(b, [root, root + dir * 0.03, root + dir * 0.055 + Vector3(0, -0.006, 0), root + dir * 0.07 + Vector3(0, -0.014, 0)],
				Vector3(0, 0.4, -1).normalized(), 0.02, 0.007, 0.3)
	# locks down the back of the calf
	b.use(M.rule())
	for k in 3:
		var y := 0.5 - 0.09 * k
		var a := PI + (float(k) - 1.0) * 0.4
		var root := HH.bulk(M.leg_point(side, y, a, -0.004))
		var nrm := (HH.bulk(M.leg_point(side, y, a, 0.02)) - root).normalized()
		var dir := Vector3(0, -1.0, -0.35).normalized()
		b.use(_at(root))
		HH.lock(b, [root, root + dir * 0.04 + nrm * 0.008, root + dir * 0.075 + nrm * 0.016, root + dir * 0.095 + nrm * 0.026], nrm, 0.026, 0.008, 0.0)


# The belt: a wide leather band round his hips, riveted, an iron buckle at the front (its plate square, a ring in it).
static func _belt(b) -> void:
	b.use(M.rule())
	var pts := []
	for i in 48:
		var a := TAU * i / 48.0
		pts.append([torso_out(BELT_Y, a, 0.01), torso_nrm(BELT_Y, a)])
	_strap(b, pts, 0.048, 0.007, true)


# ---------------- the kilt ----------------

# Front and back panels of dark wool hanging from the belt (built where he is, after his build, held clear of his
# thighs), ragged at the hem (the shader tears it and makes it smoulder); the front one carries the sigil. Skinned to
# his hips at the top, easing onto both thighs lower down, so they ride his legs in a run and a crouch (the gargoyle's
# tabard's rule). The buckle on the front.
const TAB_TOP := BELT_Y - 0.01
static func _tab_weights(p: Vector3) -> Dictionary:
	var t := smoothstep(1.1, 0.86, p.y)
	var s := 0.5 + 0.22 * clampf(p.x / 0.1, -1.0, 1.0)
	return {"hips": 1.0 - t, "upperleg.l": t * s, "upperleg.r": t * (1.0 - s)}


static func _kilt_mesh() -> ArrayMesh:
	if _cache.has("kilt"):
		return _cache["kilt"]
	var b := K.Bag.new()
	b.use(_tab_weights)
	for front: bool in [true, false]:
		var sg := 1.0 if front else -1.0
		var y1 := 0.74 if front else 0.78
		var a_mid := PI * 0.5 * sg
		var belt := HH.bulk(M.torso_out(TAB_TOP, a_mid, 0.0, 0.0)).z + 0.018 * sg
		var rows := []
		var nr := 20
		var nc := 12
		for i in nr + 1:
			var t := float(i) / nr
			var front_pts := []
			var back_pts := []
			for j in nc + 1:
				var u := float(j) / nc * 2.0 - 1.0
				var ybot := y1 - 0.06 * (1.0 - absf(u))
				var y := lerpf(TAB_TOP, ybot, t)
				var w := lerpf(0.13, 0.105, t)
				var x := u * w
				var z := belt
				if y > M.CROTCH_Y + 0.01:
					var a := M.front_a(y, x) if front else M.back_a(y, x)
					var zs := HH.bulk(M.torso_out(y, a, 0.0, 0.0)).z + 0.014 * sg
					z = maxf(z * sg, zs * sg) * sg
				for side: float in [-1.0, 1.0]:
					var lp := HH.bulk(M.leg_point(side, clampf(y, M.LEG_BOT, M.LEG_TOP), 0.0 if front else PI, 0.0))
					z = maxf(z * sg, (lp.z + 0.05 * sg) * sg) * sg
				z -= sg * 0.5 * x * x
				front_pts.append(Vector3(x, y, z))
				back_pts.append(Vector3(x, y, z - 0.01 * sg))
			back_pts.reverse()
			rows.append(front_pts + back_pts)
		var last: Array = rows[rows.size() - 1]
		var closed := []
		var half := last.size() / 2
		for j in last.size():
			var k := j if j < half else last.size() - 1 - j
			closed.append(((last[k] as Vector3) + (last[last.size() - 1 - k] as Vector3)) * 0.5)
		rows.append(closed)
		b.group()
		b.paint(Color(1.0 if front else 0.0, 0, 0, 1), P_CLOTH)
		var uvs := []
		for i in rows.size():
			var ur := []
			for j in (rows[i] as Array).size():
				ur.append(Vector2(float(j) / (rows[i] as Array).size(), float(mini(i, nr)) / nr))
			uvs.append(ur)
		HH.grid_col(b, rows, [], func(p: Vector3) -> Vector3: return Vector3(0, 0, sg) if absf(p.x) < 0.1 else Vector3(signf(p.x), 0, sg * 0.5), true)
		# (UVs: the grid's own run across and down; the shader reads UV.y down the panel)
		var base: int = b.v.size() - rows.size() * (rows[0] as Array).size()
		for i in rows.size():
			for j in (rows[i] as Array).size():
				b.uv[base + i * (rows[i] as Array).size() + j] = uvs[i][j]
	# the buckle: a square iron plate on the belt's front, a raised ring on it
	var bc := HH.bulk(M.torso_out(BELT_Y, PI * 0.5, 0.0, 0.0)) + Vector3(0, 0, 0.022)
	b.use(["hips"])
	b.group()
	b.paint(Color(0, 0, 0, 1), P_IRON)
	b.blob(bc, 6, 12, func(d: Vector3) -> Vector3:
		var sq := Vector3(signf(d.x) * pow(absf(d.x), 0.3), signf(d.y) * pow(absf(d.y), 0.3), d.z)
		return Vector3(sq.x * 0.034, sq.y * 0.03, sq.z * 0.007))
	_ring(b, bc + Vector3(0, 0, 0.007), Vector3(0, 0, 1), 0.017, 0.0036, 16, 6)
	_cache["kilt"] = HH.finish(b.commit())
	return _cache["kilt"]


# ---------------- the tail (its own bones: Sway) ----------------

# Out from the small of his back over the belt, down behind him and curling up and out to his left, bushy, its last
# stretch smouldering into a flaming tip. Skinned to four bones in a chain (Sway).
const TAIL := [Vector3(0.0, 1.235, -0.1), Vector3(0.0, 1.19, -0.2), Vector3(0.01, 1.1, -0.3), Vector3(0.04, 1.0, -0.39),
		Vector3(0.09, 0.95, -0.48), Vector3(0.15, 0.96, -0.57), Vector3(0.2, 1.02, -0.64), Vector3(0.24, 1.1, -0.68),
		Vector3(0.26, 1.18, -0.69)]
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
	var sides := 18
	var rings := []
	var cols := []
	var ts := []
	for i in cnt:
		var t := float(i) / (cnt - 1)
		# bushy: slim at the root, fullest a little past the middle, then tapering all the way to a point
		var r := K.curve([[0.0, 0.034], [0.12, 0.05], [0.35, 0.076], [0.55, 0.08], [0.72, 0.064], [0.86, 0.04], [0.95, 0.017],
				[1.0, 0.002]], t)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			# tufts: soft ridges of fur spiralling a little along it, their crests standing out (a ragged outline)
			var x := float(j) / sides * 6.0 + t * 3.5
			var tooth := 1.0 - absf(fposmod(x, 1.0) * 2.0 - 1.0)
			var lobe := (0.22 * tooth * tooth - 0.07) * smoothstep(0.04, 0.25, t) * (1.0 - smoothstep(0.9, 1.0, t))
			var rr := r * (1.0 + lobe)
			ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * rr + (fr[i][1] as Vector3) * sin(a) * rr * 0.94)
		rings.append(ring)
		var tg: Vector3 = fr[i][2]
		cols.append(Color(tg.x * 0.5 + 0.5, tg.y * 0.5 + 0.5, tg.z * 0.5 + 0.5, 0.9 * smoothstep(0.66, 0.97, t)))
		ts.append(t)
	var base: int = b.v.size()
	b.group()
	b.use(func(_p: Vector3) -> Dictionary: return {})
	_tube_col(b, rings, cols, P_LOCK)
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
	var spots := [[0.93, 0.0, 0.3, 0.17], [0.88, 2.1, 0.22, 0.13], [0.88, -2.1, 0.22, 0.13]]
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
# (hell_receptionist.gd's Sway, with a hound's wag.)
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, pivot (model space at rest), yaw range, pitch range,
	#  stiffness, damping, wag amplitude (radians), wag phase lag]
	const BONES := [
		["hound.tail0", "hips", "kneeIK.l", Vector3(0.0, 1.235, -0.1), Vector2(-0.4, 0.4), Vector2(-0.2, 0.7), 38.0, 5.0, 0.14, 0.0],
		["hound.tail1", "hound.tail0", "kneeIK.r", Vector3(0.007, 1.118, -0.282), Vector2(-0.5, 0.5), Vector2(-0.3, 0.6), 30.0, 4.0, 0.18, 0.8],
		["hound.tail2", "hound.tail1", "elbowIK.l", Vector3(0.07, 0.962, -0.447), Vector2(-0.55, 0.55), Vector2(-0.35, 0.5), 24.0, 3.4, 0.22, 1.6],
		["hound.tail3", "hound.tail2", "elbowIK.r", Vector3(0.183, 0.995, -0.618), Vector2(-0.6, 0.6), Vector2(-0.4, 0.5), 20.0, 3.0, 0.26, 2.4],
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
			var sw := float(e[8]) * (1.0 - 0.5 * run) * (sin(_t * 2.1 + _ph - float(e[9])) + 0.3 * sin(_t * 0.83 + _ph * 1.7 - float(e[9])))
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


# ---------------- his crown: short charred horns ----------------

# Any demon can wear them: built for his head and fitted to whatever head the hull describes (scaled to its width,
# set on its top), as the gargoyle's are.
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "HellhoundHorns"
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


# ---------------- wings: small, ragged, singed ----------------

const WING_ROOT := Vector3(0.095, 1.71, -0.13)
const WING_SCALE := 0.62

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
	var skin := K.material("hellhound_wing", WING_SHADER, {
		"skin_col": Color("#3a1412"), "edge_col": Color("#140707"), "vein_col": Color("#5a0e08"),
		"ember_col": Color(PALETTE["ember"]), "through_col": Color("#ff4a12")})
	var bone := StandardMaterial3D.new()
	bone.vertex_color_use_as_albedo = true
	bone.vertex_color_is_srgb = true
	bone.albedo_color = Color(0.42, 0.36, 0.36)
	bone.roughness = 0.5
	bone.metallic_specular = 0.5
	_cache["wing_mats"] = [skin, bone]
	return _cache["wing_mats"]


# demon_wings.gd's membrane (UV.x along the fingers, 0 at the wrist; UV.y panel + across; COLOR.r how far from a
# bone), dark and leathery, its trailing edge torn into ragged notches between the finger tips and a hole or two
# burnt through, every torn edge singed and smouldering.
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform vec3 skin_col; uniform vec3 edge_col; uniform vec3 vein_col; uniform vec3 ember_col; uniform vec3 through_col;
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
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	float mid = sin(3.1416 * across);
	// the trailing edge torn into notches (deepest between the finger tips, none at the bones)
	float tear = 1.0 - mid * (0.1 + 0.16 * n2(vec2(across * 6.0 + panel * 3.7, panel * 1.3)) + 0.12 * pow(abs(n2(vec2(across * 17.0 + panel * 5.1, 4.0))), 2.0));
	// a hole or two burnt through the middle of a panel
	float hole = n2(vec2(pv.x * 5.0 + panel * 4.3, across * 4.0 + panel * 2.1)) * mid * smoothstep(0.25, 0.45, pv.x) * smoothstep(0.85, 0.7, pv.x);
	float edge = min(tear - pv.x, (0.62 - hole) * 0.25);
	if (edge < 0.0) { discard; }
	float singe = 1.0 - smoothstep(0.0, 0.035, edge);
	float n = floor(2.0 + pv.x * 4.0);
	float w = across * n + (n2(vec2(pv.x * 6.0, panel * 3.1 + across * 2.0)) - 0.5) * 0.9;
	float vein = 1.0 - smoothstep(0.0, 0.07 + 0.05 * (1.0 - pv.x), abs(fract(w) - 0.5) * 2.0);
	vein *= smoothstep(0.02, 0.15, pv.x) * smoothstep(0.0, 0.12, thin);
	float wr = sin(pv.x * 90.0 + n2(vec2(across * 9.0, panel)) * 6.0) * 0.5 + 0.5;
	float mott = n2(vec2(pv.x * 18.0, across * 14.0 + panel * 7.0));
	vec3 c = skin_col * (0.75 + 0.35 * mott) * (0.9 + 0.1 * wr);
	c = mix(c, edge_col, (1.0 - smoothstep(0.0, 0.35, thin)) * 0.75);
	c = mix(c, vein_col, vein * 0.7);
	c = mix(c, vec3(0.015), singe * 0.85);
	float flick = 0.75 + 0.25 * sin(TIME * 3.0 + pv.x * 20.0 + across * 13.0);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.55 + 0.25 * wr;
	SPECULAR = 0.4;
	BACKLIGHT = pow(through_col, vec3(2.2)) * thin * (1.0 - vein * 0.8) * 0.5;
	EMISSION = pow(ember_col, vec3(2.2)) * (smoothstep(0.55, 1.0, singe) * 1.6 * flick + vein * 0.12);
}
"""
