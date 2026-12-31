# The Road Captain's wings (Dec 30; the white ones he came with, Dec 22, were theo_angel_wings.gd's build): dark steel
# feathers going rusty brown, in patches all over and most of all low down; piston bones with a bolted elbow, an armored cap
# with three spikes over a sprocket, motorcycle chains over the feathers. In span sections (Arm > Forearm > Hand) for
# wing_motion.gd. Laid out in the pixels of the picture they were drawn from (P()): his right wing.
#   - Light: a feather is a roof of two bent halves (its quill, barbs and splits painted), a chain one flat plate a link
#     (road_captain_metal.gd). Each section also carries a plainer mesh of itself for far away (Mt.with_far), which the
#     engine takes by itself where a pixel is as wide as COARSE.
#   - The tailpipes and their flames between them are a piece of their own on his back: road_captain_pipes.gd.
# Everything stays under WingMotion.glow_guard's caps.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Mt = preload("res://scripts/tall/road_captain_metal.gd")

const ROOT := Vector3(0.11, 1.755, -0.228)
const SWEPT := 0.645            # standing, the wings are swept back: this much of their span shows from the front
const PX := 355.0
const ELBOW := Vector2(393, 328)
const WRIST := Vector2(330, 186)
const COARSE := 0.016           # (about 9 m away at 1080p, 18 m at 4K)
enum { FLIGHT, COVERT, TUBE, GEAR, CHAIN, CAP }

static var _cache := {}


# One section's triangles, near and far.
class Sec:
	var b
	var far := PackedInt32Array()
	var cut := 0

	func _init() -> void:
		b = K.Bag.new()
		b.use(["chest"])

	# (a triangle only the far mesh draws, of points the near one has)
	func far_tri(i: int, j: int, k: int, out: Vector3) -> void:
		b.tri(i, j, k, out)
		var n: int = b.idx.size()
		far.append_array(b.idx.slice(n - 3))
		b.idx.resize(n - 3)


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("road_captain_wing", SHADER.replace("$METAL", Mt.GLSL + Mt.CHAIN_GLSL), {})
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(ROOT.x * side, ROOT.y, ROOT.z)
		n.add_child(wing)
		var meshes := _meshes(side)
		var joints := [Vector3.ZERO, W(ELBOW, 0.0, side), W(WRIST, 0.0, side)]
		var parent: Node3D = wing
		var at := Vector3.ZERO
		for k in 3:
			var sec := Node3D.new()
			sec.name = ["Arm", "Forearm", "Hand"][k]
			sec.position = (joints[k] as Vector3) - at
			at = joints[k]
			parent.add_child(sec)
			var mi := MeshInstance3D.new()
			mi.name = "Feathers"
			mi.mesh = meshes[k]
			mi.material_override = mat
			mi.position = -(joints[k] as Vector3)
			sec.add_child(mi)
			parent = sec
	return n


# A spot in the picture -> the wing's own space (its root at 0, the plane it lies in bent back a little toward the tip).
static func P(q: Vector2) -> Vector2:
	return Vector2(((548.0 - q.x) / PX - ROOT.x) / SWEPT, (1030.0 - q.y) / PX - ROOT.y)


static func W(q: Vector2, z: float, side: float) -> Vector3:
	var p := P(q)
	var out := maxf(p.x, 0.0)
	return Vector3(p.x * side, p.y, z - 0.10 * out * out)


static func _col(rust: float, ao: float, b: float, kind: int) -> Color:
	return Color(clampf(rust, 0, 1), clampf(ao, 0, 1), b, float(kind) / 8.0)


# How rusty a feather is there: a good breath of it everywhere (more on some feathers than on others), then more and more
# toward the tips and the feathers behind his back.
static func _rust(q: Vector2, u: float, seed: float) -> float:
	var r := 0.09 + 0.22 * fposmod(seed * 5.7, 1.0) + 0.10 * smoothstep(0.35, 0.8, u)
	r += 0.62 * smoothstep(480.0, 690.0, q.y + 50.0 * (seed - 0.5))
	r += 0.36 * smoothstep(400.0, 452.0, q.x) * smoothstep(400.0, 520.0, q.y)
	r += 0.4 * smoothstep(0.72, 1.0, u) * (0.35 + seed * 0.65)
	return r


# One steel feather from `a` to `t` (the picture's pixels), half as wide as hw: a roof of two halves, notched like a real
# one. UV (across -1..1, along 0..1), UV2 (its own number, its length).
static func _feather(s: Sec, side: float, a: Vector2, t: Vector2, hw: float, z: float, face: float, kind: int, seed: float, bow: float, notches: Array, shade := 1.0) -> void:
	var b = s.b
	var ax := t - a
	var len := ax.length()
	var dir := ax / len
	var perp := Vector2(-dir.y, dir.x)
	if perp.x > 0.0:
		perp = -perp                          # (v > 0: the outer edge, away from his body)
	var roof := hw * (0.34 if kind == FLIGHT else 0.36) / PX
	for h: float in [-1.0, 1.0]:
		var us := [0.0, 0.12, 0.34, 0.56, 0.68, 0.79, 0.90, 1.0] if kind == FLIGHT else [0.0, 0.2, 0.48, 0.72, 0.88, 1.0]
		for no: Array in notches:
			if signf(no[1]) == h:
				us.append(float(no[0]) - 0.001)
				us.append(float(no[0]) + 0.006)
		us.sort()
		b.group()
		var idx := []
		for u: float in us:
			var c := a + dir * len * u + perp * len * bow * 4.0 * u * (1.0 - u)
			var w := 0.5 + 0.5 * smoothstep(0.0, 0.2, u)
			var t0 := 0.56 if kind == FLIGHT else 0.42
			if u > t0:
				w *= pow(maxf((1.0 - u) / (1.0 - t0), 0.0), 0.82)
			for no: Array in notches:
				if signf(no[1]) == h and u > float(no[0]):
					w *= 1.0 - absf(no[1]) * (1.0 - smoothstep(0.0, 0.10, u - float(no[0])))
				elif signf(no[1]) == h:
					w *= 1.0 + 0.10 * smoothstep(0.07, 0.0, float(no[0]) - u)
			w *= hw * (0.82 if h > 0.0 else 1.0)
			var ao := lerpf(0.34, 1.0, smoothstep(0.05, 0.5, u)) * shade
			var row := []
			for e: float in [0.0, 1.0]:
				# (each row runs back along the barbs, so a split in the vane is cut slantwise)
				var q := c + perp * w * h * e + dir * e * w * 1.05
				b.paint(_col(_rust(q, u, seed), ao, 0.0, kind), 0.0)
				row.append(b.add(W(q, z + face * roof * (1.0 - e) * (1.0 - 0.4 * u), side), Vector2(h * e, u), Vector2(seed, len / PX)))
			idx.append(row)
		var last := idx.size() - 1
		for i in last:
			b.tri(idx[i][0], idx[i][1], idx[i + 1][1], Vector3(0, 0, face))
			if i < last - 1:                     # (the tip is one point)
				b.tri(idx[i][0], idx[i + 1][1], idx[i + 1][0], Vector3(0, 0, face))
		# far away: the root, the widest place, a last one before the tip
		var keep := [0]
		for u: float in ([0.34, 0.79] if kind == FLIGHT else [0.48]):
			var best := 0
			for i in us.size():
				if absf(us[i] - u) < absf(us[best] - u):
					best = i
			keep.append(best)
		keep.append(last)
		for i in keep.size() - 1:
			var p: Array = idx[keep[i]]
			var r: Array = idx[keep[i + 1]]
			s.far_tri(p[0], p[1], r[1], Vector3(0, 0, face))
			if keep[i + 1] != last:
				s.far_tri(p[0], r[1], r[0], Vector3(0, 0, face))


# [root, tip, half width, bow, z, section, shade] : the long ones, from the cap's own out and round to his back
static func _flights() -> Array:
	return [
		[Vector2(303, 163), Vector2(238, 175), 8.5, 0.02, 0.012, 2, 1.0],
		[Vector2(300, 182), Vector2(208, 205), 11.0, 0.03, 0.006, 2, 1.0],
		[Vector2(290, 196), Vector2(170, 248), 13.0, 0.03, 0.000, 2, 1.0],
		[Vector2(275, 208), Vector2(142, 313), 16.0, 0.03, 0.006, 2, 1.0],
		[Vector2(262, 226), Vector2(98, 399), 20.0, 0.03, 0.000, 2, 1.0],
		[Vector2(250, 262), Vector2(94, 595), 25.0, 0.075, -0.006, 2, 1.0],
		[Vector2(248, 285), Vector2(165, 604), 20.0, 0.05, -0.010, 2, 0.8],
		[Vector2(245, 290), Vector2(143, 697), 23.0, 0.055, 0.002, 2, 1.0],
		[Vector2(262, 290), Vector2(195, 656), 22.0, 0.035, 0.008, 2, 1.0],
		[Vector2(278, 295), Vector2(217, 560), 17.0, 0.03, -0.010, 2, 0.7],
		[Vector2(285, 290), Vector2(239, 600), 19.0, 0.025, 0.001, 2, 1.0],
		[Vector2(298, 285), Vector2(269, 545), 17.0, 0.02, 0.008, 2, 1.0],
		[Vector2(310, 280), Vector2(292, 510), 15.0, 0.015, 0.000, 2, 1.0],
		[Vector2(322, 270), Vector2(311, 480), 14.0, 0.01, 0.007, 2, 0.95],
		# (dark ones behind, so nothing shows through between the bone and the rows)
		[Vector2(335, 205), Vector2(326, 430), 19.0, 0.0, -0.008, 1, 0.5],
		[Vector2(352, 225), Vector2(350, 455), 19.0, 0.0, -0.012, 1, 0.5],
		[Vector2(368, 265), Vector2(372, 480), 18.0, 0.0, -0.008, 1, 0.5],
		[Vector2(362, 300), Vector2(325, 482), 14.0, 0.02, 0.005, 1, 0.95],
		[Vector2(372, 312), Vector2(338, 509), 15.0, 0.02, -0.001, 1, 1.0],
		[Vector2(383, 325), Vector2(355, 543), 16.0, 0.02, 0.006, 1, 1.0],
		[Vector2(394, 338), Vector2(377, 569), 16.0, 0.015, -0.001, 1, 1.0],
		[Vector2(406, 348), Vector2(398, 592), 17.0, 0.01, 0.006, 0, 1.0],
		[Vector2(420, 356), Vector2(420, 604), 17.0, 0.0, -0.001, 0, 1.0],
		[Vector2(436, 362), Vector2(442, 596), 17.0, -0.01, 0.006, 0, 1.0],
		[Vector2(452, 368), Vector2(462, 580), 17.0, -0.015, -0.001, 0, 0.95],
		[Vector2(468, 374), Vector2(481, 545), 16.0, -0.02, 0.006, 0, 0.9],
	]


# The rows over them, both faces: [root, tip, half width, bow, z, section]
static func _coverts() -> Array:
	return [
		[Vector2(243, 272), Vector2(160, 362), 14.0, 0.03, 0.020, 2],
		[Vector2(250, 275), Vector2(182, 388), 14.5, 0.03, 0.023, 2],
		[Vector2(258, 272), Vector2(210, 407), 15.5, 0.03, 0.020, 2],
		[Vector2(272, 268), Vector2(241, 395), 15.0, 0.02, 0.024, 2],
		[Vector2(287, 262), Vector2(273, 378), 14.0, 0.02, 0.020, 2],
		[Vector2(302, 256), Vector2(294, 357), 13.5, 0.01, 0.024, 2],
		[Vector2(316, 250), Vector2(313, 345), 13.0, 0.0, 0.020, 2],
		[Vector2(268, 218), Vector2(196, 292), 11.0, 0.03, 0.032, 2],
		[Vector2(275, 218), Vector2(215, 300), 11.5, 0.03, 0.035, 2],
		[Vector2(284, 222), Vector2(239, 299), 11.5, 0.02, 0.032, 2],
		[Vector2(295, 224), Vector2(262, 299), 11.5, 0.02, 0.036, 2],
		[Vector2(306, 226), Vector2(284, 289), 11.0, 0.01, 0.032, 2],
		[Vector2(317, 226), Vector2(306, 287), 11.0, 0.0, 0.036, 2],
		[Vector2(292, 200), Vector2(228, 262), 9.5, 0.03, 0.040, 2],
		[Vector2(301, 204), Vector2(252, 240), 9.0, 0.02, 0.043, 2],
		[Vector2(310, 208), Vector2(284, 256), 9.0, 0.02, 0.041, 2],
		[Vector2(298, 192), Vector2(252, 203), 7.5, 0.02, 0.030, 2],
		[Vector2(352, 245), Vector2(320, 286), 9.0, 0.02, 0.030, 1],
		[Vector2(357, 268), Vector2(318, 309), 10.5, 0.02, 0.027, 1],
		[Vector2(364, 290), Vector2(320, 331), 11.5, 0.02, 0.030, 1],
		[Vector2(371, 310), Vector2(325, 358), 12.5, 0.02, 0.027, 1],
		[Vector2(380, 328), Vector2(335, 384), 13.0, 0.02, 0.030, 1],
		[Vector2(389, 344), Vector2(347, 407), 13.0, 0.02, 0.027, 1],
		[Vector2(399, 356), Vector2(361, 427), 13.0, 0.02, 0.030, 1],
		[Vector2(408, 362), Vector2(377, 443), 13.0, 0.015, 0.027, 0],
		[Vector2(418, 368), Vector2(393, 462), 13.5, 0.01, 0.030, 0],
		[Vector2(430, 374), Vector2(414, 476), 14.0, 0.0, 0.027, 0],
		[Vector2(443, 380), Vector2(436, 486), 14.0, 0.0, 0.030, 0],
		[Vector2(457, 384), Vector2(458, 488), 14.0, -0.01, 0.027, 0],
		[Vector2(471, 388), Vector2(478, 478), 13.0, -0.01, 0.030, 0],
	]


const LINK_R := 6.0 / PX
# [section, height over the wing at its start and further on, the points it hangs through]
const CHAINS := [
	[2, 0.054, 0.046, [Vector2(253, 211), Vector2(238, 221), Vector2(224, 236), Vector2(207, 258)]],
	[2, 0.056, 0.048, [Vector2(306, 203), Vector2(290, 222), Vector2(272, 243), Vector2(250, 260), Vector2(222, 281), Vector2(193, 299)]],
	[2, 0.046, 0.022, [Vector2(226, 288), Vector2(214, 316), Vector2(202, 342), Vector2(190, 368), Vector2(177, 402), Vector2(167, 437), Vector2(159, 472), Vector2(153, 507), Vector2(149, 542), Vector2(146, 582), Vector2(146, 632)]],
	[1, 0.052, 0.048, [Vector2(329, 216), Vector2(335, 235), Vector2(343, 254), Vector2(352, 282), Vector2(362, 312), Vector2(372, 345), Vector2(384, 371), Vector2(400, 391), Vector2(420, 407), Vector2(444, 418)]],
]


static func _meshes(side: float) -> Array:
	var key := "w%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var secs := [Sec.new(), Sec.new(), Sec.new()]
	var i := 0
	for f: Array in _flights():
		var seed := K.hash1(i * 3.7 + 0.5)
		var no := []
		if float(f[2]) > 12.0 and float(f[6]) > 0.6:
			var u := 0.30 + 0.1 * K.hash1(i + 9.1)
			for k in 3:
				no.append([u, (0.34 + 0.20 * K.hash1(i * 5.1 + k)) * (-1.0 if (k + i) % 3 != 0 else 1.0)])
				u += 0.125 + 0.05 * K.hash1(i * 2.3 + k)
		_feather(secs[f[5]], side, f[0], f[1], f[2], f[4], 1.0, FLIGHT, seed, f[3], no, f[6])
		i += 1
	for face: float in [1.0, -1.0]:
		i = 0
		for f: Array in _coverts():
			var seed := K.hash1(i * 5.3 + 60.5 + face)
			var no := []
			if float(f[2]) > 11.0:
				no = [[0.5 + 0.12 * K.hash1(i + 3.3), -0.3 if i % 2 == 0 else 0.3]]
			_feather(secs[f[5]], side, f[0], f[1], f[2], float(f[4]) * face, face, COVERT, seed, f[3], no)
			i += 1
	_bones(secs, side)
	var strands := []
	for c: Array in CHAINS:
		for face: float in [1.0, -1.0]:
			var ctl := []
			var pts: Array = c[3]
			for k in pts.size():
				var f := float(k) / (pts.size() - 1)
				ctl.append(W(pts[k], lerpf(c[1], c[2], smoothstep(0.15, 0.6, f)) * face, side))
			var pins := Mt.pins(K.spline(ctl, 60), LINK_R * Mt.PITCH)
			strands.append([c[0], pins, face])
			secs[c[0]].b.paint(_col(0.3, 1.0, 0.0, CHAIN), 0.0)
			Mt.chain(secs[c[0]].b, pins, Vector3(0, 0, face), LINK_R, 0.0125, strands.size() * 0.37)
	for s: Sec in secs:
		s.cut = s.b.idx.size()
	# ---- only for far away: the chains as ribbons, the bones as plain bars
	for c: Array in strands:
		secs[c[0]].b.paint(_col(0.3, 1.0, 0.0, CHAIN), 0.0)
		Mt.ribbon(secs[c[0]].b, c[1], Vector3(0, 0, c[2]), LINK_R, 0.010)
	_bones_far(secs, side)
	var out := []
	for s: Sec in secs:
		out.append(Mt.with_far(s.b, s.cut, s.far, COARSE))
	_cache[key] = out
	return out


# A sprocket: teeth cut out of its rim, a turned hub; its lightening holes are painted (UV: its own plane, in radii).
static func _gear(b, c: Vector3, face: float, r: float, teeth: int, th: float, hub := true) -> void:
	var n := Vector3(0, 0, face)
	var keep: Color = b.cur_col
	var rim := []
	for i in teeth:
		for k: Array in [[0.0, 0.88], [0.34, 1.05], [0.62, 1.05]]:
			var a := TAU * (i + float(k[0])) / teeth
			rim.append(Vector3(cos(a), sin(a), 0) * r * float(k[1]))
	var cnt := rim.size()
	b.group()
	var base: int = b.v.size()
	for h: float in [-th, th]:
		for p: Vector3 in rim:
			b.add(c + p + n * h, Vector2(2.0, 0.0))
	for j in cnt:
		var j2 := (j + 1) % cnt
		b.tri(base + j, base + j2, base + cnt + j2, rim[j])
		b.tri(base + j, base + cnt + j2, base + cnt + j, rim[j])
	b.group()
	var mid: int = b.add(c + n * th, Vector2.ZERO)
	base = b.v.size()
	for p: Vector3 in rim:
		b.add(c + p + n * th, Vector2(p.x, p.y) / r)
	for j in cnt:
		b.tri(mid, base + j, base + (j + 1) % cnt, n)
	if not hub:
		return
	b.paint(Color(keep.r, keep.g, 1.0, keep.a), 0.0)
	Mt.disc(b, c, n, [[r * 0.34, th], [r * 0.32, th * 1.8], [r * 0.20, th * 1.9], [r * 0.18, th * 2.7], [0.0, th * 3.1]], 10)
	b.paint(keep, 0.0)


static func _bones(secs: Array, side: float) -> void:
	var F := Vector3(0, 0, 1)
	var arm = secs[0].b
	var fore = secs[1].b
	var hand = secs[2].b
	var elbow := W(ELBOW, 0.0, side)
	var wrist := W(WRIST, 0.0, side)
	# ---- the arm: a fat stepped cylinder from his back to the elbow, a thin piston under it
	arm.paint(_col(0.55, 1.0, 0.0, TUBE), 0.0)
	var root := Vector3(-0.012 * side, -0.004, 0.0)
	Mt.tube(arm, root, elbow, [[0.0, 0.0], [0.046, 0.0], [0.046, 0.075], [0.034, 0.09], [0.034, 0.30], [0.042, 0.315], [0.042, 0.37],
			[0.0375, 0.385], [0.0375, 0.66], [0.044, 0.675], [0.044, 0.725], [0.039, 0.74], [0.037, 0.93]], 12)
	arm.paint(_col(0.3, 0.9, 0.0, TUBE), 0.0)
	Mt.tube(arm, W(Vector2(405, 352), 0.0, side), W(Vector2(478, 402), 0.0, side), [[0.011, 0.0], [0.011, 0.36], [0.018, 0.38], [0.018, 0.93], [0.0, 0.95]], 7)
	# the elbow: a drum with a turned, bolted face each side
	arm.paint(_col(0.2, 1.0, 0.0, TUBE), 0.0)
	Mt.disc(arm, elbow, F, [[0.047, -0.026], [0.047, 0.026]], 16)
	for face: float in [1.0, -1.0]:
		var n := F * face
		arm.paint(_col(0.1, 1.0, 0.0, TUBE), 0.0)
		Mt.disc(arm, elbow + n * 0.026, n, [[0.0495, -0.003], [0.0495, 0.006], [0.041, 0.010], [0.039, 0.005], [0.029, 0.005], [0.021, 0.014], [0.012, 0.012], [0.011, 0.019], [0.0, 0.0215]], 14)
		for k in 5:
			var a := TAU * k / 5.0 + 0.4
			Mt.bolt(arm, elbow + n * 0.031 + Vector3(cos(a), sin(a), 0) * 0.0345, n, 0.0042)
		for up: float in [-0.5, 0.5]:
			var w := (elbow - root).normalized().cross(n)
			Mt.bolt(arm, root.lerp(elbow, 0.70) + (n * cos(up) + w * sin(up)) * 0.0425, n * cos(up) + w * sin(up), 0.0046)
	# ---- the forearm: the bright cylinder up to the cap, its rod beside it
	fore.paint(_col(0.25, 1.0, 0.0, TUBE), 0.0)
	var f0 := W(Vector2(400, 316), 0.0, side)
	var f1 := W(Vector2(364, 182), 0.0, side)
	Mt.tube(fore, f0, f1, [[0.030, 0.0], [0.030, 0.13], [0.038, 0.145], [0.038, 0.19], [0.034, 0.205], [0.034, 0.62], [0.041, 0.635], [0.041, 0.68],
			[0.0395, 0.69], [0.044, 0.705], [0.044, 0.99]], 12)
	fore.paint(_col(0.1, 0.8, 0.0, TUBE), 0.0)
	Mt.tube(fore, W(Vector2(381, 300), 0.0, side), W(Vector2(350, 206), 0.0, side), [[0.0, 0.0], [0.015, 0.02], [0.015, 0.4], [0.009, 0.42], [0.009, 1.0]], 7)
	for face: float in [1.0, -1.0]:
		var n := F * face
		for t: float in [0.165, 0.655]:
			for up: float in [-0.55, 0.55]:
				var w := (f1 - f0).normalized().cross(n)
				Mt.bolt(fore, f0.lerp(f1, t) + (n * cos(up) + w * sin(up)) * (0.0375 if t < 0.5 else 0.0405), n * cos(up) + w * sin(up), 0.0046)
	# ---- the cap: a thick arched plate over the sprocket, three spikes
	fore.paint(_col(0.0, 1.0, 0.0, CAP), 0.0)
	var arch := [[Vector2(286, 160), 2.5], [Vector2(297, 154), 6.0], [Vector2(312, 149), 7.5], [Vector2(330, 148), 8.0], [Vector2(346, 152), 9.0], [Vector2(359, 163), 10.0], [Vector2(367, 178), 10.5], [Vector2(372, 193), 10.0]]
	var sec := [Vector2(1.0, 0.62), Vector2(0.72, 1.0), Vector2(-0.75, 1.0), Vector2(-1.0, 0.84),
			Vector2(-1.0, -0.84), Vector2(-0.75, -1.0), Vector2(0.72, -1.0), Vector2(1.0, -0.62)]
	var rings := []
	for k in arch.size():
		var q: Vector2 = arch[k][0]
		var tg := ((arch[mini(k + 1, arch.size() - 1)][0] as Vector2) - (arch[maxi(k - 1, 0)][0] as Vector2)).normalized()
		var nn := Vector2(tg.y, -tg.x)      # (up and out in the picture)
		var ring := []
		for s: Vector2 in sec:
			ring.append(W(q + nn * s.x * float(arch[k][1]), 0.060 * s.y * (0.7 + 0.3 * smoothstep(0.0, 3.0, float(k))), side))
		rings.append(ring)
	for j in sec.size():      # (each face of the plate its own group: hard, forged edges)
		fore.group()
		var j2 := (j + 1) % sec.size()
		var ids := []
		for k in rings.size():
			ids.append([fore.add(rings[k][j], Vector2(0, float(k))), fore.add(rings[k][j2], Vector2(1, float(k)))])
		for k in rings.size() - 1:
			var mid := W(arch[k][0], 0.0, side)
			var o: Vector3 = ((rings[k][j] as Vector3) + (rings[k][j2] as Vector3)) * 0.5 - mid
			fore.tri(ids[k][0], ids[k][1], ids[k + 1][1], o)
			fore.tri(ids[k][0], ids[k + 1][1], ids[k + 1][0], o)
			secs[1].far.append_array(fore.idx.slice(fore.idx.size() - 6))
	for e in [0, rings.size() - 1]:
		fore.group()
		var b0: int = fore.v.size()
		for p: Vector3 in rings[e]:
			fore.add(p)
		for j in range(1, sec.size() - 1):
			fore.tri(b0, b0 + j, b0 + j + 1, Vector3(side if e == 0 else 0.0, 0.0 if e == 0 else -1.0, 0))
	fore.paint(_col(0.0, 1.0, 1.0, CAP), 0.0)
	for sp: Array in [[Vector2(304, 151), Vector2(268, 137), 6.5], [Vector2(325, 145), Vector2(306, 122), 6.5], [Vector2(362, 158), Vector2(353, 124), 7.5]]:
		Mt.tube(fore, W(sp[0], 0.0, side), W(sp[1], 0.0, side), [[float(sp[2]) / PX, 0.0], [float(sp[2]) * 0.66 / PX, 0.35], [float(sp[2]) * 0.26 / PX, 0.78], [0.0, 1.0]], 7)
	for face: float in [1.0, -1.0]:
		for q: Vector2 in [Vector2(301, 153), Vector2(328, 148), Vector2(356, 160), Vector2(363, 185)]:
			Mt.bolt(fore, W(q, 0.0600 * face, side), F * face, 0.0056)
		# the sprocket, and a smaller, darker one under it
		fore.paint(_col(0.05, 1.0, 0.0, GEAR), 0.0)
		_gear(fore, wrist + F * face * 0.048, face, 28.0 / PX, 18, 0.0066)
		fore.paint(_col(0.45, 0.6, 0.0, GEAR), 0.0)
		_gear(fore, W(Vector2(319, 231), 0.036 * face, side), face, 16.0 / PX, 12, 0.005, false)
		fore.paint(_col(0.0, 1.0, 1.0, CAP), 0.0)
	# (a drum between the two sprockets)
	fore.paint(_col(0.1, 0.5, 0.0, TUBE), 0.0)
	Mt.disc(fore, wrist, F, [[0.05, -0.044], [0.05, 0.044]], 12)
	# ---- the hand: a thin steel rod out over the top feathers
	hand.paint(_col(0.1, 1.0, 0.0, TUBE), 0.0)
	for z: float in [0.046, -0.046]:
		Mt.tube(hand, W(Vector2(308, 187), z, side), W(Vector2(254, 210), z, side), [[0.0, 0.0], [0.013, 0.02], [0.0115, 0.12], [0.0115, 0.86], [0.014, 0.88], [0.0, 1.0]], 7)


static func _bones_far(secs: Array, side: float) -> void:
	var F := Vector3(0, 0, 1)
	var arm = secs[0].b
	var fore = secs[1].b
	arm.paint(_col(0.55, 1.0, 0.0, TUBE), 0.0)
	Mt.tube(arm, Vector3(-0.012 * side, -0.004, 0.0), W(ELBOW, 0.0, side), [[0.044, 0.0], [0.038, 1.0]], 6)
	arm.paint(_col(0.15, 1.0, 0.0, TUBE), 0.0)
	Mt.disc(arm, W(ELBOW, 0.0, side), F, [[0.0, -0.044], [0.049, -0.032], [0.049, 0.032], [0.0, 0.044]], 8)
	fore.paint(_col(0.25, 1.0, 0.0, TUBE), 0.0)
	Mt.tube(fore, W(Vector2(400, 316), 0.0, side), W(Vector2(364, 182), 0.0, side), [[0.034, 0.0], [0.040, 1.0]], 6)
	fore.paint(_col(0.0, 1.0, 1.0, CAP), 0.0)
	for sp: Array in [[Vector2(304, 151), Vector2(268, 137), 6.5], [Vector2(325, 145), Vector2(306, 122), 6.5], [Vector2(362, 158), Vector2(353, 124), 7.5]]:
		Mt.tube(fore, W(sp[0], 0.0, side), W(sp[1], 0.0, side), [[float(sp[2]) / PX, 0.0], [0.0, 1.0]], 4)
	fore.paint(_col(0.05, 0.85, 0.0, GEAR), 0.0)
	var c := W(WRIST, 0.0, side)
	var r := 27.0 / PX
	fore.group()
	Mt.disc(fore, c, F, [[r, -0.052], [r, 0.052]], 9)
	for face: float in [1.0, -1.0]:
		fore.group()
		var m: int = fore.add(c + F * face * 0.056, Vector2.ZERO)
		var b0: int = fore.v.size()
		for j in 9:
			var a := TAU * j / 9.0
			fore.add(c + Vector3(cos(a) * r, sin(a) * r, 0.052 * face), Vector2(cos(a), sin(a)))
		for j in 9:
			fore.tri(m, b0 + j, b0 + (j + 1) % 9, F * face)


const SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 rp;
varying vec4 vc;
varying flat int kind;
varying flat float seed;
varying flat float flen;
$METAL
void vertex() {
	rp = CUSTOM0.xyz;
	vc = COLOR;
	kind = int(COLOR.a * 8.0 + 0.5);
	seed = UV2.x;
	flen = UV2.y;
}

void fragment() {
	vec3 n = munit(NORMAL, vec3(0.0, 0.0, 1.0));
	vec3 vv = munit(VIEW, vec3(0.0, 0.0, 1.0));
	// across the feather, in view space (worked out for every pixel)
	vec2 dux = dFdx(UV);
	vec2 duy = dFdy(UV);
	vec3 tv = dFdx(VERTEX) * duy.y - dFdy(VERTEX) * dux.y;
	tv *= sign(dux.x * duy.y - duy.x * dux.y + 1e-20);
	tv = munit(tv, vec3(1.0, 0.0, 0.0));
	float v = UV.x;
	float u = UV.y;
	float av = abs(v);
	float fv = max(fwidth(v), 1e-4);
	float ph = (u * flen - av * 0.012) * 1500.0;
	float fph = fwidth(ph);
	float px = length(fwidth(rp));
	bool feather = kind < 2;
	// the quill: a raised rib down the middle, thinner toward the tip
	float qw = 0.085 * mix(1.35, 0.7, u);
	float quill = feather ? (1.0 - smoothstep(qw - fv * 0.7, qw + fv * 0.7, av)) * smoothstep(0.985, 0.94, u) * (1.0 - smoothstep(0.12, 0.4, fv)) : 0.0;
	vec4 link = kind == 4 && vc.b > 0.6 ? chain_relief(UV) : vec4(0.0);
	float grime = mn3(rp * 46.0) * 0.6 + mn3(rp * 118.0) * 0.4;
	float strand = mn3(vec3((u * flen - av * 0.012) * 380.0, v * 1.6 + seed * 50.0, seed * 9.0));
	float scr = mn3(rp * vec3(260.0, 24.0, 90.0));
	float patchy = mn3(rp * 15.0 + 3.0);
	float barb = 0.5 + 0.5 * sin(ph + seed * 40.0);
	barb = mix(barb, 0.5, smoothstep(0.25, 0.9, fph / 6.2832));
	if (feather) {
		// each half bent like sheet metal: rolling over toward its edge, a ripple or two along it
		n = munit(n + tv * (v * 0.34 + 0.16 * sin(u * 9.0 + seed * 30.0 + v * 2.0)), n);
		n = munit(n + tv * ((barb - 0.5) * 0.05 + (strand - 0.5) * 0.30) * sign(v) * (1.0 - quill), n);
		n = munit(n + tv * clamp(v / qw, -1.0, 1.0) * 0.8 * quill, n);
	} else {
		n = munit(n + (vec3(scr, grime, patchy) - 0.5) * (kind == 2 ? 0.045 : 0.09), n);
		if (kind == 4) {
			vec3 bv = dFdy(VERTEX) * dux.x - dFdx(VERTEX) * duy.x;
			bv *= sign(dux.x * duy.y - duy.x * dux.y + 1e-20);
			n = munit(n + tv * link.x + munit(bv, vec3(0.0, 1.0, 0.0)) * link.y, n);
		}
	}
	vec3 rr = (INV_VIEW_MATRIX * vec4(reflect(-vv, n), 0.0)).xyz;
	float s = seen(rr);
	float fr = pow(max(1.0 - clamp(dot(n, vv), 0.0, 1.0), 0.0), 3.0);
	float rust = vc.r;
	vec3 dark = vec3(0.05); vec3 light = vec3(0.6);
	float edge = 0.0;
	if (feather) {
		// gunmetal: a soft streak of light down one half, the engraved barbs, a hard bright edge, a pale steel quill
		dark = vec3(0.052, 0.046, 0.044);
		light = vec3(0.60, 0.575, 0.555);
		float streak = exp(-pow(abs((v + 0.42 + 0.14 * sin(u * 6.0 + seed * 20.0)) / 0.24), 2.0)) * (0.35 + 0.95 * patchy);
		s = min(s, 0.72) * 0.44 + streak * 0.44 + 0.04;
		s *= 0.90 + 0.14 * barb;
		s *= 0.70 + 0.52 * strand;
		s *= 0.78 + 0.40 * grime;
		s *= 0.80 + 0.36 * fract(seed * 7.31);
		// (a few splits between the barbs)
		float sp = fract((u - av * 0.10) * 7.0 + seed * 3.0);
		s *= 1.0 - 0.5 * smoothstep(0.035, 0.0, abs(sp - 0.5)) * smoothstep(0.25, 0.9, av) * (1.0 - smoothstep(0.02, 0.08, fwidth(u * 7.0)));
		edge = smoothstep(0.90 - fv, 0.90 + fv, av) * (1.0 - smoothstep(0.10, 0.35, fv));
		s = mix(s, 0.62, edge * 0.55 * (0.5 + 0.8 * patchy));
		s *= 1.0 - 0.35 * smoothstep(0.66, 0.88, av) * (1.0 - edge);
		s = mix(s, clamp(seen((INV_VIEW_MATRIX * vec4(reflect(-vv, n), 0.0)).xyz) * 0.5 + 0.34, 0.0, 0.85), 0.7 * quill);
		s *= 1.0 - 0.45 * smoothstep(qw + 0.13, qw, av) * (1.0 - quill) * (1.0 - smoothstep(0.12, 0.4, fv));
		if (kind == 1) { s *= 1.08; }
	} else if (kind == 2) {
		dark = vec3(0.070, 0.066, 0.066); light = vec3(0.72, 0.71, 0.70);
		s = s * (0.62 + 0.55 * grime) + 0.1 * fr;
		s *= 1.0 - 0.18 * smoothstep(0.55, 0.8, scr);
	} else if (kind == 3) {
		dark = vec3(0.055, 0.055, 0.06); light = vec3(0.58, 0.58, 0.59);
		s = s * (0.72 + 0.4 * grime) + 0.05;
		// (six holes through it, a turned groove inside the teeth; the hub is a piece of its own)
		float gr = length(UV);
		float ga = atan(UV.y, abs(UV.x) < 1e-5 ? 1e-5 : UV.x) / 6.2831853 * 6.0 - 0.25;
		float hd = length(vec2(gr - 0.55, (fract(ga + 0.5) - 0.5) * 1.0472 * 0.55));
		float gp = max(length(fwidth(UV)), 1e-4);
		if (vc.b < 0.5 && gr < 1.5) {
			s *= 1.0 - 0.93 * (1.0 - smoothstep(0.125 - gp, 0.125 + gp, hd));
			s *= 1.0 - 0.6 * smoothstep(0.045 + gp, 0.015, abs(gr - 0.76));
			s += 0.22 * smoothstep(0.03 + gp, 0.0, abs(gr - 0.70)) * (1.0 - smoothstep(0.1, 0.3, gp));
		}
	} else if (kind == 4) {
		// the chain: bright worn plates, darker rollers between them
		dark = vec3(0.075, 0.073, 0.073); light = vec3(0.66, 0.65, 0.63);
		s = min(s, 0.78) * (0.60 + 0.60 * grime) + 0.07;
		if (vc.b > 0.6) {
			s *= (vc.b > 0.9 ? 1.16 : 0.84) * (1.0 - 0.72 * link.w);
			s = mix(s, min(s * 1.25 + 0.10, 0.9), link.z);
		} else if (vc.b > 0.4) {
			s *= 0.30;
		} else {
			// (the ribbon of far away: the links' light and dark along it, as long as there is room for it)
			float lk = mix(0.5 + 0.5 * cos(UV.x * 6.2831853), 0.5, smoothstep(0.25, 0.7, fwidth(UV.x)));
			s = mix(0.30, 0.52, lk) * (0.8 + 0.3 * grime);
		}
		rust = 0.34 * smoothstep(0.35, 0.75, patchy);
	} else if (kind == 5) {
		// forged plates: dark, seams across them, bright where the edges are worn
		dark = vec3(0.050, 0.049, 0.052); light = vec3(0.55, 0.548, 0.552);
		s = min(s, 0.8) * (0.62 + 0.26 * grime) + 0.05 + 0.10 * fr;
		s *= 1.0 - 0.14 * smoothstep(0.55, 0.8, scr);
		float ce = min(UV.x, 1.0 - UV.x);
		float cw = max(fwidth(UV.x), 1e-4);
		float seam = abs(UV.y - 2.45);
		seam = min(seam, abs(UV.y - 4.6));
		float sw = max(fwidth(UV.y), 1e-4);
		if (vc.b < 0.5) {
			s *= 1.0 - 0.7 * smoothstep(0.05 + sw, 0.02, seam);
			s += 0.16 * smoothstep(0.05 + sw, 0.0, abs(seam - 0.075)) * (1.0 - smoothstep(0.1, 0.4, sw));
			s = mix(s, 0.66, (0.35 + 0.5 * patchy) * smoothstep(0.05 + cw, 0.02, ce));
		}
		rust = 0.42 * smoothstep(0.40, 0.75, patchy);
	}
	vec3 c = mix(dark, light, clamp(s, 0.0, 1.0));
	// rusty bronze: the same light in warm metal, in patches first, then all of it
	float rk = smoothstep(0.10, 0.95, rust * 1.05 + (grime - 0.5) * 0.6 + (patchy - 0.5) * 0.6) * smoothstep(0.02, 0.2, rust);
	vec3 rc = mix(vec3(0.088, 0.050, 0.036), vec3(0.72, 0.43, 0.255), clamp(s * 1.05 + 0.03, 0.0, 1.0));
	if (!feather) { rc = mix(vec3(0.16, 0.085, 0.055), vec3(0.84, 0.62, 0.47), clamp(s, 0.0, 1.0)); }
	c = mix(c, rc, rk * (feather ? 0.88 : 0.75));
	c *= mix(0.30, 1.0, vc.g);
	vec3 lin = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	ALBEDO = lin * 0.66;
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	METALLIC = 0.0;
	// its own light: part of the painted picture, and at the rusty tips an ember line that breathes slowly
	float em = feather ? edge * smoothstep(0.55, 1.0, rust) * smoothstep(0.55, 0.95, u) * smoothstep(0.35, 0.7, patchy) : 0.0;
	em *= 0.6 + 0.4 * sin(TIME * 1.1 + seed * 40.0);
	EMISSION = lin * 0.42 + vec3(1.0, 0.24, 0.03) * em * 0.55;
}
"""
