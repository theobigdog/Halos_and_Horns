extends RefCounted
# Skeleton Mage details: a necromancer from the pit.
#   head  - hat: a hellfire trident inlaid in the front of the hat band (iron-set, glowing), spiked iron studs
#           round the band, two melting candles standing in their own wax on the brim, and a tiny copy of the
#           mage's own skull sitting on a pair of crossed bones on the other side of the brim.
#           bare: an ember crack running down the skull, charred at its edges, and a candle stub melted onto it.
#   upper - a cord necklace of little bones and fangs lying on the collar with a skull pendant, a sash over the
#           left shoulder to the right hip with ember sigils (a flame, a spiral, a crescent) stitched into it,
#           and a grimoire chained to the right hip with a glowing eye on its cover.
#   lower - bone toe-caps with claws, bandages wound round the shins with ember cross-stitches, iron anklets.
# (KayKit model space: the character faces +Z, +X is its left. Torso bones aren't rotated.)
#
# Ted, Dec 2: no flat boxes stuck on, nothing floating. Everything here is laid ON a surface it measures: the
# hat, skull, robe and leg meshes are ray-cast (kit below) and strokes, cloth and wax follow them.
# The kit (Geo, lathe, tube, extrude, stroke, blob, the places and pulse) is used by skeleton_warrior.gd too.

const BONE := Color(0.88, 0.84, 0.72)
const CHAR := Color(0.09, 0.07, 0.07)
const IRON := Color(0.33, 0.2, 0.15)
const DARK_IRON := Color(0.16, 0.14, 0.14)
const EMBER := Color(1.0, 0.38, 0.08)
const WAX := Color(0.86, 0.8, 0.64)
const SASH := Color(0.28, 0.05, 0.07)
const LEATHER := Color(0.36, 0.17, 0.1)
const PAGES := Color(0.8, 0.74, 0.58)
const BANDAGE := Color(0.62, 0.55, 0.44)
const C := "Skeleton_Mage"
# The jaw opens and closes standing about (Ted, Dec 6; scripts/mouth_rig.gd): its hinge (model space at rest) and
# widest turn (radians).
const MouthRig = preload("res://scripts/mouth_rig.gd")
const JAW_HINGE := Vector3(0.0, 1.43, -0.04)
const JAW_OPEN := 0.34


# ---------------------------------------------------------------- head

static func head(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	if role == "demon":
		MouthRig.kaykit_jaw(sk, att, JAW_HINGE, JAW_OPEN)
	var wax := _mat(WAX, 0.45)
	if bare:
		var tm := surface(C, "_Skull", rest(sk, "head").affine_inverse())
		var place := dome_place(tm, Vector3(0, 0.5, 0), 0.44)
		# An ember crack from the crown down the left side of the skull, with a fork: a charred groove with
		# the glow down its middle
		var cr := [Vector2(0.05, 0.6), Vector2(0.1, 0.53), Vector2(0.08, 0.47), Vector2(0.14, 0.41), Vector2(0.13, 0.36),
				Vector2(0.2, 0.31), Vector2(0.22, 0.24), Vector2(0.28, 0.2), Vector2(0.3, 0.13), Vector2(0.36, 0.08), Vector2(0.37, 0.02), Vector2(0.43, -0.03)]
		var cw := [0.004, 0.014, 0.02, 0.026, 0.024, 0.03, 0.026, 0.024, 0.02, 0.016, 0.01, 0.002]
		var fork := [Vector2(0.2, 0.31), Vector2(0.25, 0.34), Vector2(0.28, 0.31), Vector2(0.33, 0.33), Vector2(0.37, 0.3)]
		var fw := [0.016, 0.014, 0.011, 0.007, 0.002]
		var burnt := Geo.new()
		stroke(burnt, place, cr, cw.map(func(w): return w + 0.02), 0.001, 0.0008, 0.01, true, false, false)
		stroke(burnt, place, fork, fw.map(func(w): return w + 0.016), 0.001, 0.0008, 0.01, true, false, false)
		put(att, burnt, _mat(CHAR, 0.9))
		var hot := Geo.new()
		stroke(hot, place, cr, cw, 0.005, 0.0016, 0.01, true, false, false)
		stroke(hot, place, fork, fw, 0.004, 0.0016, 0.01, true, false, false)
		put(att, hot, pulse(EMBER, 3.0, true))
		# A candle stub melted onto the skull (goofy), standing in its own wax
		_candle(att, tm, Vector2(-0.1, -0.08), 0.17, 1.1, wax)
		return
	var tm := surface(C, "_Hat")
	# The hat band, measured: a ring of rays at band height toward the hat's middle
	var band_y := 0.915
	var mid := Vector3(0, band_y, -0.04)
	var front = hit(tm, Vector3(0, band_y, 2.0), Vector3.FORWARD)
	var p0: Vector3 = front[0] if front else Vector3(0, band_y, 0.36)
	var n0: Vector3 = front[1] if front else Vector3(0, 0.44, 0.9).normalized()
	# Spiked iron studs round the band (not at the front, where the trident is)
	var iron := Geo.new()
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		if a < 0.75 or a > TAU - 0.75 or absf(a - 1.13) < 0.3 or absf(a - 1.48) < 0.25:
			continue   # (the trident's at the front, the candles stand on the left)
		var d := Vector3(sin(a), 0, cos(a))
		var h = hit(tm, mid + d * 2.0, -d)
		if h:
			lathe(iron, [Vector2(0.036, -0.012), Vector2(0.036, 0.004), Vector2(0.028, 0.014), Vector2(0.0, 0.06)], 8,
					Transform3D(align_y(h[1]), h[0]))
	put(att, iron, _iron())
	# The trident: an iron setting let into the band, the glowing inlay in it
	var place := plane_place(tm, p0, n0)
	var tri := _trident(0.2)
	var bed := Geo.new()
	for s in tri:
		stroke(bed, place, s[0], (s[1] as Array).map(func(w): return w + 0.016), 0.003, 0.001, 0.012)
	put(att, bed, _mat(DARK_IRON, 0.5, 0.6))
	var hot := Geo.new()
	for s in tri:
		stroke(hot, place, s[0], s[1], 0.005, 0.0035, 0.012)
	put(att, hot, pulse(EMBER, 3.0, true))
	# Melting candles on the brim (the character's left), standing in wax puddles that run over the brim
	_candle(att, tm, Vector2(0.55, 0.26), 0.26, 1.35, wax)
	_candle(att, tm, Vector2(0.69, 0.06), 0.13, 1.0, wax)
	# A tiny skull on the brim (the right), sitting on a pair of crossed bones
	var spot := Vector2(-0.58, 0.26)
	var bones := Geo.new()
	for sgn in [-1.0, 1.0]:
		var dir := Vector2(cos(0.6 * sgn), sin(0.6 * sgn)) * 0.17
		var a3 = hit(tm, Vector3(spot.x - dir.x, 3, spot.y - dir.y), Vector3.DOWN)
		var b3 = hit(tm, Vector3(spot.x + dir.x, 3, spot.y + dir.y), Vector3.DOWN)
		if a3 and b3:
			var lift := 0.026 + (0.02 if sgn > 0 else 0.0)
			bone(bones, a3[0] + a3[1] * lift, b3[0] + b3[1] * lift, 0.022)
	put(att, bones, _mat(BONE, 0.7))
	var seat = hit(tm, Vector3(spot.x, 3, spot.y), Vector3.DOWN)
	if seat:
		var up: Vector3 = seat[1]
		var face := Vector3(-0.5, 0, 0.85)
		var xb := up.cross(face).normalized()
		var basis := Basis(xb, up, xb.cross(up).normalized())
		mini_skull(att, C, Transform3D(basis.scaled_local(Vector3.ONE * 0.2), seat[0] + up * 0.035), pulse(EMBER, 3.0))


# A trident drawn as strokes ([path, widths]), `s` tall, its middle at the origin, +y up.
static func _trident(s: float) -> Array:
	var k := s / 1.0
	var out := []
	# the shaft, with a flame-tongue tail
	out.append([[Vector2(0, -0.5), Vector2(0, -0.32), Vector2(0, -0.05), Vector2(0, 0.24)], [0.0, 0.085, 0.085, 0.08]])
	out.append([[Vector2(0, -0.5), Vector2(-0.07, -0.43), Vector2(-0.05, -0.36)], [0.04, 0.03, 0.0]])
	out.append([[Vector2(0, -0.5), Vector2(0.07, -0.43), Vector2(0.05, -0.36)], [0.04, 0.03, 0.0]])
	# the crosspiece sweeping up into the two outer prongs
	out.append([[Vector2(-0.3, 0.2), Vector2(-0.3, 0.06), Vector2(-0.24, -0.06), Vector2(-0.12, -0.12), Vector2(0, -0.13),
			Vector2(0.12, -0.12), Vector2(0.24, -0.06), Vector2(0.3, 0.06), Vector2(0.3, 0.2)],
			[0.07, 0.072, 0.075, 0.08, 0.085, 0.08, 0.075, 0.072, 0.07]])
	# a barbed head on every prong: a leaf point and two barbs hooking back down
	for x: float in [-0.3, 0.0, 0.3]:
		var b := 0.24 if x == 0.0 else 0.2
		var lean := x * 0.25
		out.append([[Vector2(x, b - 0.02), Vector2(x + lean * 0.3, b + 0.1), Vector2(x + lean, b + 0.26)], [0.15, 0.1, 0.0]])
		for sgn in [-1.0, 1.0]:
			out.append([[Vector2(x + sgn * 0.02, b + 0.04), Vector2(x + sgn * 0.09, b + 0.0), Vector2(x + sgn * 0.1, b - 0.06)], [0.05, 0.035, 0.0]])
	for o in out:
		o[0] = (o[0] as Array).map(func(p): return p * k)
		o[1] = (o[1] as Array).map(func(w): return w * k)
	return out


# ---------------------------------------------------------------- upper

static func upper(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	var to_chest := rest(sk, "chest").affine_inverse()
	var to_hips := rest(sk, "hips").affine_inverse()
	var body := surface(C, "_Body")            # model space; meshes go on with the bone's inverse rest
	var bone_m := _mat(BONE, 0.7)
	# The necklace: a cord lying round the collar, little bones and fangs threaded on it, a skull pendant
	var cord := []
	var cord_n := []
	for i in 17:
		var t := float(i) / 16.0 * 2.0 - 1.0
		var a := t * 1.2
		var y := 0.985 + 0.2 * t * t   # (dips 5 cm lower in front than it did: the opening jaw passed through it)
		var d := Vector3(sin(a), 0.6 * t * t, cos(a)).normalized()
		var h = hit(body, Vector3(0, y, 0) + d * 2.0, -d)
		if h:
			cord.append(h[0] + h[1] * 0.012)
			cord_n.append(h[1])
	var g_cord := Geo.new()
	if cord.size() > 2:
		tube(g_cord, cord, 0.011, 5)
	put(att, g_cord, _mat(LEATHER, 0.85), to_chest)
	var g_bone := Geo.new()
	for i in range(1, cord.size() - 1):
		var p: Vector3 = cord[i]
		var n: Vector3 = cord_n[i]
		var tng: Vector3 = (cord[i + 1] - cord[i - 1]).normalized()
		if i == cord.size() / 2:
			continue
		if i % 2 == 1:
			bone(g_bone, p - tng * 0.035, p + tng * 0.035, 0.014, 5)
		else:
			# a fang hanging from the cord, lying against the chest, curving a little
			var down := (Vector3.DOWN - n * n.dot(Vector3.DOWN)).normalized()
			var side := n.cross(down)
			tube(g_bone, [p, p + down * 0.035 + n * 0.004, p + down * 0.065 + side * 0.008, p + down * 0.085 + side * 0.02],
					[0.018, 0.015, 0.009, 0.0], 6)
	put(att, g_bone, bone_m, to_chest)
	if cord.size() > 2:
		# the pendant hangs from the cord's lowest point, its back lying on the robe (measured at its middle)
		var low: Vector3 = cord[cord.size() / 2]
		var ph := hit(body, Vector3(0, low.y - 0.075, 2.0), Vector3.FORWARD)
		if not ph.is_empty():
			var n: Vector3 = ph[1]
			var xb := Vector3.UP.cross(n).normalized()
			var basis := Basis(xb, n.cross(xb), n)
			var at: Vector3 = (ph[0] as Vector3) + n * 0.03 - basis.y * 0.07
			mini_skull(att, C, to_chest * Transform3D(basis.scaled_local(Vector3(0.15, 0.15, 0.09)), at), pulse(EMBER, 2.6))
	# The sash: over the left shoulder from the back, across the robe to the right hip
	var sash_ctrl := [
		[Vector3(0.2, 0.98, -0.2), Vector3(0, 0, 1)],
		[Vector3(0.23, 1.17, -0.12), Vector3(0, -0.6, 0.8)],
		[Vector3(0.24, 1.22, 0.05), Vector3(0, -1, 0)],
		[Vector3(0.21, 1.12, 0.2), Vector3(0, -0.4, -0.9)],
		[Vector3(0.15, 0.98, 0.25), Vector3(0, 0, -1)],
		[Vector3(0.0, 0.8, 0.25), Vector3(0, 0, -1)],
		[Vector3(-0.18, 0.64, 0.22), Vector3(0.15, 0, -1)],
		[Vector3(-0.3, 0.55, 0.2), Vector3(0.35, 0, -1)],
	]
	var sp := path_place(body, sash_ctrl)
	var L: float = sp[1]
	var g_sash := Geo.new()
	stroke(g_sash, sp[0], [Vector2(0, 0), Vector2(L, 0)], 0.12, 0.012, 0.004, 0.03, false, true)
	put(att, g_sash, _mat(SASH, 0.9), to_chest)
	# sigils stitched into it: a flame, a spiral, a crescent with a dot
	var on_sash: Callable = sp[0]
	var top := func(v: Vector2) -> Array:
		var r: Array = on_sash.call(v)
		return [r[0] + r[1] * 0.016, r[1]]
	var g_sig := Geo.new()
	for sg in _sigils([L * 0.5, L * 0.66, L * 0.82]):
		stroke(g_sig, top, sg[0], sg[1], 0.003, 0.0005, 0.009)
	put(att, g_sig, pulse(EMBER, 2.6, true), to_chest)
	# The knot at the right hip and its two tattered ends (on the hips, so they swing with the legs)
	var hips := _bone_att(sk, "hips")
	var g_knot := Geo.new()
	var kdir := Vector3(0.3, 0, -1).normalized()
	var kh = hit(body, Vector3(-0.3, 0.55, 0.2) - kdir * 2.0, kdir)
	if kh:
		var n: Vector3 = kh[1]
		var xb := Vector3.UP.cross(n).normalized()
		var kb := Basis(xb, n.cross(xb), n)
		sphere(g_knot, 1.0, Transform3D(kb.scaled_local(Vector3(0.075, 0.06, 0.035)), kh[0] + n * 0.02), 10, 6)
		var tails := [
			[[Vector3(-0.29, 0.53, 0.2), Vector3(0.3, 0, -1)], [Vector3(-0.31, 0.45, 0.2), Vector3(0.3, 0, -1)],
					[Vector3(-0.33, 0.36, 0.2), Vector3(0.3, -0.2, -1)]],
			[[Vector3(-0.27, 0.53, 0.2), Vector3(0.2, 0, -1)], [Vector3(-0.22, 0.46, 0.2), Vector3(0.2, 0, -1)],
					[Vector3(-0.2, 0.4, 0.2), Vector3(0.2, -0.2, -1)]],
		]
		for tl in tails:
			var tp := path_place(body, tl)
			var tl_len: float = tp[1]
			stroke(g_knot, tp[0], [Vector2(0, 0), Vector2(tl_len * 0.75, 0), Vector2(tl_len, 0.015)], [0.07, 0.06, 0.0], 0.008, 0.004, 0.02, false, true)
	put(hips, g_knot, _mat(SASH, 0.9), to_hips)
	_grimoire(hips, body, to_hips)


# Three sigils at these distances along the sash: [path, widths] strokes in the sash's (along, across) space.
static func _sigils(at: Array) -> Array:
	var out := []
	# a flame: two curling tongues
	var f: float = at[0]
	out.append([[Vector2(f - 0.035, -0.0), Vector2(f - 0.015, -0.03), Vector2(f + 0.01, -0.02), Vector2(f + 0.03, 0.0), Vector2(f + 0.045, 0.03)],
			[0.004, 0.012, 0.014, 0.01, 0.0]])
	out.append([[Vector2(f - 0.035, 0.0), Vector2(f - 0.015, 0.025), Vector2(f + 0.005, 0.015), Vector2(f + 0.02, -0.005)], [0.004, 0.01, 0.008, 0.0]])
	# a spiral
	var s: float = at[1]
	var sp := []
	var sw := []
	for i in 16:
		var a := i * 0.62
		var r := 0.004 + i * 0.0027
		sp.append(Vector2(s + cos(a) * r, sin(a) * r))
		sw.append(0.004 + i * 0.0006)
	out.append([sp, sw])
	# a crescent and a dot
	var c: float = at[2]
	var cp := []
	var cw := []
	for i in 9:
		var a := -1.9 + i * 3.8 / 8.0
		cp.append(Vector2(c + cos(a) * 0.035, sin(a) * 0.035))
		cw.append(0.003 + 0.011 * sin(PI * i / 8.0))
	out.append([cp, cw])
	out.append([[Vector2(c + 0.006, 0.0), Vector2(c + 0.012, 0.0)], [0.012, 0.012]])
	return out


# A grimoire chained to the right hip: leather covers, a page block, iron corners and a glowing eye.
static func _grimoire(hips: Node3D, body: TriangleMesh, to_hips: Transform3D) -> void:
	var h = hit(body, Vector3(-2.0, 0.5, -0.07), Vector3.RIGHT)
	if not h:
		return
	var n: Vector3 = h[1]
	var yb := (Vector3.UP - n * n.dot(Vector3.UP)).normalized()
	var xb := yb.cross(n).normalized()
	var W := 0.2
	var H := 0.25
	var T := 0.075
	var bx := Transform3D(Basis(xb, yb, n).rotated(n, 0.08), h[0] + n * (T * 0.5 + 0.002))
	var leather := Geo.new()
	var cover := rrect(W, H, 0.014)
	extrude(leather, cover, 0.014, bx * Transform3D(Basis(), Vector3(0, 0, -T * 0.5 + 0.007)), 0.004)
	extrude(leather, cover, 0.014, bx * Transform3D(Basis(), Vector3(0, 0, T * 0.5 - 0.007)), 0.004)
	# the spine: a rounded back along one edge (toward the front of the body)
	var sx := -W * 0.5 + 0.004
	var spine := []
	for i in 7:
		var a := -PI / 2 + PI * i / 6.0
		spine.append(Vector2(sx - cos(a) * 0.014, sin(a) * (T * 0.5)))
	var sp_line := PackedVector2Array()
	for p in spine:
		sp_line.append(p)
	extrude(leather, sp_line, H - 0.002, bx * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO))
	put(hips, leather, _mat(LEATHER, 0.8), to_hips)
	var pages := Geo.new()
	extrude(pages, rrect(W - 0.014, H - 0.016, 0.006), T - 0.026, bx * Transform3D(Basis(), Vector3(0.004, 0, 0)), 0.003)
	put(hips, pages, _mat(PAGES, 0.9), to_hips)
	# iron corners on the front cover, and a strap with a stud over the fore-edge
	var metal := Geo.new()
	var corner := PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0, 0.05)])
	for cx in [-1.0, 1.0]:
		for cy in [-1.0, 1.0]:
			var cb := Basis(Vector3(-cx, 0, 0), Vector3(0, -cy, 0), Vector3(0, 0, cx * cy))
			extrude(metal, corner, 0.02, bx * Transform3D(cb, Vector3(cx * (W * 0.5 + 0.002), cy * (H * 0.5 + 0.002), T * 0.5 - 0.007)), 0.004, true)
	var face_z := T * 0.5 + 0.0005
	var eye_at := Vector3(0.012, 0.0, face_z)
	var cover_place := func(v: Vector2) -> Array:
		return [bx * Vector3(eye_at.x + v.x, eye_at.y + v.y, face_z), bx.basis.z.normalized()]
	# the eye: lids, an iris, a slit pupil, and little flame lashes round it
	var g_eye := Geo.new()
	var upper_lid := []
	var lower_lid := []
	var lw := []
	for i in 11:
		var x := -0.06 + 0.012 * i
		var k := 1.0 - pow(x / 0.06, 2.0)
		upper_lid.append(Vector2(x, 0.036 * k))
		lower_lid.append(Vector2(x, -0.03 * k))
		lw.append(0.003 + 0.008 * sqrt(maxf(k, 0.0)))
	stroke(g_eye, cover_place, upper_lid, lw, 0.004, 0.001)
	stroke(g_eye, cover_place, lower_lid, lw, 0.003, 0.001)
	for i in 5:
		var a := 0.5 + i * (PI - 1.0) / 4.0
		var d := Vector2(cos(a), sin(a))
		stroke(g_eye, cover_place, [Vector2(d.x * 0.055, d.y * 0.05), Vector2(d.x * 0.075, d.y * 0.068), Vector2(d.x * 0.08 + d.y * 0.008, d.y * 0.082)], [0.01, 0.006, 0.0], 0.002, 0.001)
	put(hips, g_eye, pulse(EMBER, 2.8, true), to_hips)
	var iris := Geo.new()
	blob(iris, cover_place, 0.026, 0.008, 3, 14)
	put(hips, iris, pulse(Color(1.0, 0.55, 0.1), 3.0), to_hips)
	var pupil := Geo.new()
	var lifted := func(v: Vector2) -> Array:
		var r: Array = cover_place.call(v)
		var f := clampf(v.length() / 0.026, 0.0, 1.0)
		return [r[0] + r[1] * (0.0015 + 0.008 * (1.0 - f * f)), r[1]]
	stroke(pupil, lifted, [Vector2(0, -0.022), Vector2(0, 0), Vector2(0, 0.022)], [0.0, 0.011, 0.0], 0.002, 0.0)
	put(hips, pupil, _mat(CHAR, 0.4), to_hips)
	# the chain: from an iron ring on the robe straight down to the top of the spine
	var hook: Vector3 = bx * Vector3(-W * 0.5 + 0.02, H * 0.5 + 0.008, 0)
	var ah = hit(body, Vector3(-2.0, hook.y + 0.15, hook.z), Vector3.RIGHT)
	if ah:
		var anchor: Vector3 = ah[0] + ah[1] * 0.012
		var dvec := hook - anchor
		var nl := maxi(2, roundi(dvec.length() / 0.036))
		var ax := dvec.normalized()
		var rn: Vector3 = ah[1]
		for k in nl + 1:
			var c := anchor.lerp(hook, float(k) / nl)
			var other: Vector3 = rn if k % 2 == 0 else rn.cross(ax).normalized()
			link(metal, c, ax, other, 0.05, 0.03, 0.0055)
		# the staple it hangs from, driven into the robe
		var rx := Vector3.UP.cross(rn).normalized()
		tube(metal, [ah[0] - rx * 0.018 - rn * 0.01, ah[0] - rx * 0.018 + rn * 0.012, ah[0] + rn * 0.018, ah[0] + rx * 0.018 + rn * 0.012, ah[0] + rx * 0.018 - rn * 0.01],
				0.006, 5)
	put(hips, metal, _mat(Color(0.52, 0.46, 0.4), 0.4, 0.7), to_hips)


# ---------------------------------------------------------------- lower

static func lower(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	var bone_m := _mat(BONE, 0.65)
	for side in [1.0, -1.0]:
		var sfx := ".l" if side > 0 else ".r"
		var leg := surface(C, "_LegLeft" if side > 0 else "_LegRight")
		var x: float = 0.171 * side
		# Bone toe-caps: a shell laid over the toes, with three little claws curling down off its front
		var toes := _bone_att(sk, "toes" + sfx)
		var g_toe := Geo.new()
		var foot_top := func(v: Vector2) -> Array:
			var r = hit(leg, Vector3(x + v.x, 0.22, 0.16 + v.y), Vector3.DOWN)
			return r if r else [Vector3(x + v.x, 0.12, 0.16 + v.y), Vector3.UP]
		blob(g_toe, foot_top, 0.085, 0.028, 4, 14)
		for c in 3:
			var cx: float = (c - 1) * 0.05
			var r: Array = foot_top.call(Vector2(cx, 0.075))
			var p: Vector3 = r[0] + r[1] * 0.012
			tube(g_toe, [p, p + Vector3(cx * 0.2, 0.0, 0.035), p + Vector3(cx * 0.3, -0.03, 0.05), p + Vector3(cx * 0.3, -0.065, 0.045)],
					[0.016, 0.013, 0.008, 0.0], 6)
		put(toes, g_toe, bone_m, rest(sk, "toes" + sfx).affine_inverse())
		# Bandages wound round the shin bone, a loose end, and ember cross-stitches on the front
		var shin := _bone_att(sk, "lowerleg" + sfx)
		var to_shin := rest(sk, "lowerleg" + sfx).affine_inverse()
		var a := Vector3(x, 0.15, -0.016)
		var b := Vector3(x, 0.29, 0.006)
		var wrap := cyl_place(leg, a, b)
		var g_wrap := Geo.new()
		var turns := 2.6
		var helix := []
		for i in 41:
			var t := float(i) / 40.0
			helix.append(Vector2(TAU * turns * t * 0.05 * side, 0.015 + t * 0.082))
		# (the place measures around the shin in metres at a nominal 5 cm radius)
		stroke(g_wrap, wrap, helix, 0.026, 0.007, 0.004, 0.02, false, true)
		var e0: float = TAU * turns * 0.05 * side
		var flap := [Vector2(e0, 0.097), Vector2(e0 + 0.012 * side, 0.075), Vector2(e0 + 0.02 * side, 0.05), Vector2(e0 + 0.022 * side, 0.03)]
		stroke(g_wrap, wrap, flap, [0.026, 0.024, 0.02, 0.0], 0.006, 0.012, 0.015, false, true)
		var wrap_mesh := put(shin, g_wrap, _mat(BANDAGE, 0.95), to_shin)
		var wtm: TriangleMesh = wrap_mesh.mesh.generate_triangle_mesh() if wrap_mesh else null
		var g_st := Geo.new()
		var front := func(v: Vector2) -> Array:
			var r := hit(wtm, Vector3(x + v.x, 0.15 + v.y, 1.0), Vector3.FORWARD)
			return r if not r.is_empty() else [Vector3(x + v.x, 0.15 + v.y, 0.06), Vector3.BACK]
		for k in 2:
			var y := 0.04 + k * 0.045
			stroke(g_st, front, [Vector2(-0.013, y - 0.011), Vector2(0.013, y + 0.011)], [0.003, 0.007, 0.003], 0.003, 0.0015, 0.006)
			stroke(g_st, front, [Vector2(-0.013, y + 0.011), Vector2(0.013, y - 0.011)], [0.003, 0.007, 0.003], 0.003, 0.0015, 0.006)
		put(shin, g_st, pulse(EMBER, 2.4, true), to_shin)
		# A rusted iron anklet hugging the ankle, with three spikes on the outside
		var foot := _bone_att(sk, "foot" + sfx)
		var g_ank := Geo.new()
		var ring := []
		var ring_n := []
		var ac := Vector3(x, 0.155, -0.01)
		for k in 16:
			var an := TAU * k / 16.0
			var d := Vector3(sin(an), 0, cos(an))
			var r = hit(leg, ac + d * 1.0, -d)
			var p: Vector3 = r[0] if r else ac + d * 0.08
			ring.append(p + d * 0.016)
			ring_n.append(d)
		tube(g_ank, ring, 0.017, 6, true)
		for k in 3:
			var i: int = (4 if side > 0 else 12) + (k - 1) * 2
			var d: Vector3 = ring_n[i]
			lathe(g_ank, [Vector2(0.022, -0.01), Vector2(0.02, 0.0), Vector2(0.0, 0.055)], 6, Transform3D(align_y(d), ring[i] + d * 0.01))
		put(foot, g_ank, _iron(), rest(sk, "foot" + sfx).affine_inverse())


# ---------------------------------------------------------------- pieces

# A melting candle standing upright on whatever the downward ray at (x, z) finds: its wax puddle spreads over
# that surface, drips run down the candle, a wick and a flickering flame.
static func _candle(att: Node3D, tm: TriangleMesh, at: Vector2, h: float, s: float, wax: Material) -> void:
	var r = hit(tm, Vector3(at.x, 3.0, at.y), Vector3.DOWN)
	var base: Vector3 = r[0] if r else Vector3(at.x, 0.7, at.y)
	var rad := 0.052 * s
	var g := Geo.new()
	var seed := at.x * 13.0 + at.y * 7.0
	var prof := [Vector2(rad * 1.04, -0.04), Vector2(rad * 1.02, 0.0), Vector2(rad, h * 0.4), Vector2(rad * 0.97, h * 0.82),
			Vector2(rad * 1.03, h * 0.95), Vector2(rad * 0.96, h), Vector2(rad * 0.7, h - 0.01 * s), Vector2(rad * 0.25, h - 0.02 * s),
			Vector2(0.0, h - 0.018 * s)]
	var wob := func(ang: float, i: int) -> Vector2:
		if i < 4:
			return Vector2(1.0, 0.0)
		return Vector2(1.0 + 0.025 * sin(ang * 3.0 + seed), (0.012 * sin(ang * 2.0 + seed) + 0.005 * sin(ang * 3.0 + seed * 2.0)) * s)
	lathe(g, prof, 18, Transform3D(Basis(), base), 0.0, TAU, wob)
	# drips running down the side, thin at the rim, a bead at the bottom
	for k in 4:
		var an := seed + k * 1.7
		var d := Vector3(sin(an), 0, cos(an))
		var len := h * (0.25 + 0.17 * k) * (0.9 if k % 2 else 1.0)
		var dr := 0.015 * s
		var top := base + Vector3(0, h + 0.004 * s, 0) + d * rad * 0.85
		tube(g, [top, base + Vector3(0, h - 0.006, 0) + d * (rad + dr * 0.2), base + Vector3(0, h - len * 0.6, 0) + d * (rad + dr * 0.35),
				base + Vector3(0, h - len, 0) + d * (rad + dr * 0.6), base + Vector3(0, h - len - dr * 0.9, 0) + d * (rad + dr * 0.4)],
				[dr * 0.5, dr * 0.7, dr * 0.8, dr * 1.15, 0.0], 6)
	# the puddle, following the surface it lies on
	var puddle := func(v: Vector2) -> Array:
		var q = hit(tm, base + Vector3(v.x, 0.5, v.y), Vector3.DOWN)
		return q if q else [base + Vector3(v.x, 0, v.y), Vector3.UP]
	blob(g, puddle, rad * 1.7, 0.014 * s, 3, 16, 0.3, seed)
	put(att, g, wax)
	var wick := Geo.new()
	var wt := base + Vector3(0, h - 0.016 * s, 0)
	tube(wick, [wt, wt + Vector3(0, 0.02 * s, 0), wt + Vector3(0.004, 0.034 * s, 0.002)], [0.0055 * s, 0.005 * s, 0.002], 5)
	put(att, wick, _mat(CHAR, 0.8))
	var f := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.045 * s
	fm.height = 0.16 * s
	fm.radial_segments = 10
	fm.rings = 6
	f.mesh = fm
	f.material_override = _flame()
	f.position = wt + Vector3(0, 0.1 * s, 0)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	att.add_child(f)


# A tiny copy of a skeleton's own skull (KayKit's head and jaw, its own colours) with glowing eyes. `xf` puts
# the bottom of its jaw; at scale 1 it is the full 0.97-unit head.
static func mini_skull(parent: Node3D, c: String, xf: Transform3D, eye_mat: Material) -> void:
	var foot := Transform3D(Basis(), Vector3(0, -1.19, -0.02))
	for suf in ["_Skull", "_Head", "_Jaw", "_Eyes"]:
		var p := kk(c, suf)
		if p.is_empty() or (suf == "_Head" and c == "Skeleton_Mage"):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		mi.transform = xf * foot * (p[1] as Transform3D)
		if suf == "_Eyes":
			mi.material_override = eye_mat
		parent.add_child(mi)


# A cartoon bone from a to b: a shaft with a pair of knobs at each end.
static func bone(g: Geo, a: Vector3, b: Vector3, r: float, segs := 6) -> void:
	var d := b - a
	var ax := d.normalized()
	var side := ax.cross(Vector3.UP)
	if side.length() < 0.1:
		side = ax.cross(Vector3.RIGHT)
	side = side.normalized()
	tube(g, [a + ax * r, a + ax * r * 2.0, a.lerp(b, 0.5), b - ax * r * 2.0, b - ax * r], [r * 0.95, r * 0.8, r * 0.7, r * 0.8, r * 0.95], segs + 1, false, false)
	for e in [a + ax * r * 0.9, b - ax * r * 0.9]:
		for k in [-1.0, 1.0]:
			sphere(g, r * 1.3, Transform3D(Basis(), (e as Vector3) + side * k * r * 0.95), segs, maxi(3, segs - 2))


# A chain link centred at c, its long way along `ax`, lying in the plane of ax and `wide`.
static func link(g: Geo, c: Vector3, ax: Vector3, wide: Vector3, l: float, w: float, r: float) -> void:
	var wv := (wide - ax * ax.dot(wide)).normalized()
	var pts := []
	for i in 8:
		var a := TAU * i / 8.0
		pts.append(c + ax * cos(a) * (l * 0.5 - r) + wv * sin(a) * (w * 0.5 - r))
	tube(g, pts, r, 4, true)


# ================================================================ kit (skeleton_warrior.gd uses it too)

# Triangles built by hand, wound so their fronts face `out`; smooth normals within a smoothing group.
class Geo:
	var st := SurfaceTool.new()
	var grp := 1
	var n := 0

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(grp)

	func group() -> void:
		grp += 1
		st.set_smooth_group(grp)

	func tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
		# (Godot's front is clockwise: the right-handed cross of a front face points inward)
		if (b - a).cross(c - a).dot(out) > 0.0:
			var t := b
			b = c
			c = t
			var tu := ub
			ub = uc
			uc = tu
		st.set_uv(ua)
		st.add_vertex(a)
		st.set_uv(ub)
		st.add_vertex(b)
		st.set_uv(uc)
		st.add_vertex(c)
		n += 1

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, ud := Vector2.ZERO) -> void:
		tri(a, b, c, out, ua, ub, uc)
		tri(a, c, d, out, ua, uc, ud)

	func mesh() -> ArrayMesh:
		if n == 0:
			return null
		st.generate_normals()
		return st.commit()


static var _meshes := {}
static var _tms := {}


# A KayKit skeleton part: [mesh, its transform (model space for skinned parts, bone space for hung ones)].
static func kk(c: String, suffix: String) -> Array:
	var key := c + suffix
	if _meshes.has(key):
		return _meshes[key]
	var found := []
	var scene := load("res://assets/kaykit_characters/skeletons/%s.glb" % c) as PackedScene
	if scene:
		var root := scene.instantiate()
		var sks := root.find_children("*", "Skeleton3D", true, false)
		if not sks.is_empty():
			for ch in sks[0].get_children():
				if ch is MeshInstance3D and ch.name.ends_with(suffix):
					found = [ch.mesh, Transform3D()]
				elif ch is BoneAttachment3D:
					for m in ch.get_children():
						if m is MeshInstance3D and m.name.ends_with(suffix):
							found = [m.mesh, m.transform]
		root.free()
	_meshes[key] = found
	return found


# A part's triangles, moved by `xf` (after its own transform): what rays are cast at. Cached.
static func surface(c: String, suffix: String, xf := Transform3D()) -> TriangleMesh:
	var key := "%s%s %s" % [c, suffix, xf]
	if _tms.has(key):
		return _tms[key]
	var p := kk(c, suffix)
	var tm: TriangleMesh = null
	if not p.is_empty():
		var st := SurfaceTool.new()
		st.append_from(p[0], 0, xf * (p[1] as Transform3D))
		tm = st.commit().generate_triangle_mesh()
	_tms[key] = tm
	return tm


# Several parts of one character as one surface (e.g. body, arm and cloak for a pauldron). Cached.
static func surfaces(c: String, suffixes: Array, xf := Transform3D()) -> TriangleMesh:
	var key := "%s%s %s" % [c, suffixes, xf]
	if _tms.has(key):
		return _tms[key]
	var st := SurfaceTool.new()
	var any := false
	for suf in suffixes:
		var p := kk(c, suf)
		if not p.is_empty():
			st.append_from(p[0], 0, xf * (p[1] as Transform3D))
			any = true
	var tm: TriangleMesh = st.commit().generate_triangle_mesh() if any else null
	_tms[key] = tm
	return tm


# The surface of a part actually worn on this skeleton (name ending in suffix), in model space: for details
# that sit on whatever body is there (a belt buckle on any upper body). Cached per mesh.
static func worn_surface(sk: Skeleton3D, suffix: String) -> TriangleMesh:
	for ch in sk.get_children():
		if ch is MeshInstance3D and ch.name.ends_with(suffix) and ch.mesh:
			var key := "worn %d %s" % [ch.mesh.get_instance_id(), ch.transform]
			if not _tms.has(key):
				var st := SurfaceTool.new()
				st.append_from(ch.mesh, 0, ch.transform)
				_tms[key] = st.commit().generate_triangle_mesh()
			return _tms[key]
	return null


# Where a ray first meets the surface: [point, normal facing back up the ray], or [] if it misses.
static func hit(tm: TriangleMesh, from: Vector3, dir: Vector3) -> Array:
	if tm == null:
		return []
	var r := tm.intersect_ray(from, dir.normalized())
	if r.is_empty():
		return []
	var n: Vector3 = (r["normal"] as Vector3).normalized()
	if n.dot(dir) > 0.0:
		n = -n
	return [r["position"], n]


static func rest(sk: Skeleton3D, bone: String) -> Transform3D:
	var i := sk.find_bone(bone)
	return sk.get_bone_global_rest(i) if i >= 0 else Transform3D()


# Places: Callable(Vector2 design point, metres) -> [point on the surface, its normal].
# A patch facing along n at p (rays cast straight in along -n): design x runs to the viewer's right.
static func plane_place(tm: TriangleMesh, p: Vector3, n: Vector3) -> Callable:
	var tx := n.cross(Vector3.UP)
	if tx.length() < 0.01:
		tx = Vector3.RIGHT
	tx = tx.normalized()
	var ty := tx.cross(n).normalized()
	return func(v: Vector2) -> Array:
		var o := p + tx * v.x + ty * v.y
		var r := hit(tm, o + n * 0.25, -n)
		return r if not r.is_empty() else [o, n]


# A round thing seen from its middle: design x = metres round from the front toward +X, y = metres up from
# the middle's level (as on a globe of radius R).
static func dome_place(tm: TriangleMesh, centre: Vector3, R: float) -> Callable:
	return func(v: Vector2) -> Array:
		var pitch := v.y / R
		var yaw := v.x / (R * maxf(cos(pitch), 0.3))
		var d := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		var r := hit(tm, centre + d * 3.0, -d)
		return r if not r.is_empty() else [centre + d * R, d]


# Round a limb from a (design y = 0) toward b: design x = metres round at a nominal 5 cm radius, from the front.
static func cyl_place(tm: TriangleMesh, a: Vector3, b: Vector3) -> Callable:
	var ax := (b - a).normalized()
	var f := (Vector3.BACK - ax * ax.dot(Vector3.BACK)).normalized()
	var s := ax.cross(f)
	return func(v: Vector2) -> Array:
		var ang := v.x / 0.05
		var c := a + ax * v.y
		var d := (f * cos(ang) - s * sin(ang)).normalized()
		var r := hit(tm, c + d * 1.0, -d)
		return r if not r.is_empty() else [c + d * 0.05, d]


# A cap round `axis` from `centre` (a shoulder, a knee): design point v (metres) is |v| / R away from the axis,
# in the direction atan2(v.y, v.x) round it. Rays come in toward the centre.
static func cap_place(tm: TriangleMesh, centre: Vector3, axis: Vector3, R: float) -> Callable:
	var ax := axis.normalized()
	var e1 := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.BACK).normalized()
	var e2 := ax.cross(e1).normalized()
	return func(v: Vector2) -> Array:
		var th := v.length() / R
		var ph := atan2(v.y, v.x)
		var d := (ax * cos(th) + (e1 * cos(ph) + e2 * sin(ph)) * sin(th)).normalized()
		var r := hit(tm, centre + d * 2.0, -d)
		return r if not r.is_empty() else [centre + d * R, d]


# A plate following a surface (a pauldron, a knee guard): `r` across, riding `lift` off it, `thick` thick, with a
# rolled rim. Returns the place of its outer face, for things set on it.
static func plate(g: Geo, place: Callable, r: float, lift: float, thick: float, rings := 4, segs := 14) -> Callable:
	var outer := []
	var inner := []
	var ns := []
	for k in rings + 1:
		var f := float(k) / rings
		var ro := []
		var ri := []
		var rn := []
		for s in (1 if k == 0 else segs):
			var a := TAU * s / segs
			var q: Array = place.call(Vector2(cos(a), sin(a)) * r * f)
			ro.append((q[0] as Vector3) + (q[1] as Vector3) * (lift + thick))
			ri.append((q[0] as Vector3) + (q[1] as Vector3) * lift)
			rn.append(q[1])
		outer.append(ro)
		inner.append(ri)
		ns.append(rn)
	for k in rings:
		for s in segs:
			var s1 := (s + 1) % segs
			var n: Vector3 = ns[k + 1][s]
			if k == 0:
				g.tri(outer[0][0], outer[1][s], outer[1][s1], n)
				g.tri(inner[0][0], inner[1][s], inner[1][s1], -n)
			else:
				g.quad(outer[k][s], outer[k][s1], outer[k + 1][s1], outer[k + 1][s], n)
				g.quad(inner[k][s], inner[k][s1], inner[k + 1][s1], inner[k + 1][s], -n)
	g.group()
	var rim := []
	for s in segs:
		rim.append(((outer[rings][s] as Vector3) + (inner[rings][s] as Vector3)) * 0.5)
	tube(g, rim, thick * 0.75, 6, true)
	g.group()
	return func(v: Vector2) -> Array:
		var q: Array = place.call(v)
		return [(q[0] as Vector3) + (q[1] as Vector3) * (lift + thick), q[1]]


# A smooth shell over something round `axis` from `centre` (a pauldron over a shoulder): for every ring of rays
# the farthest hit (no farther than `clip`: an arm reaching out is not a shoulder), so the shell clears what is
# under it and touches the highest points. Same design space as cap_place.
static func shell_place(tm: TriangleMesh, centre: Vector3, axis: Vector3, R: float, r: float, clip := 1.0, rings := 6, segs := 16) -> Callable:
	var cap := cap_place(tm, centre, axis, R)
	var reach := []
	for k in rings + 1:
		var f := float(k) / rings
		var far := 0.0
		for s in (1 if k == 0 else segs):
			var a := TAU * s / segs
			var q: Array = cap.call(Vector2(cos(a), sin(a)) * r * f)
			far = maxf(far, minf(((q[0] as Vector3) - centre).length(), clip))
		reach.append(far)
	var ax := axis.normalized()
	var e1 := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.BACK).normalized()
	var e2 := ax.cross(e1).normalized()
	return func(v: Vector2) -> Array:
		var th := v.length() / R
		var ph := atan2(v.y, v.x)
		var d := (ax * cos(th) + (e1 * cos(ph) + e2 * sin(ph)) * sin(th)).normalized()
		var fk := clampf(v.length() / r, 0.0, 1.0) * rings
		var k0 := mini(int(fk), rings - 1)
		var dist := lerpf(reach[k0], reach[k0 + 1], fk - k0)
		return [centre + d * dist, d]


# A band laid over a body along control points [aim, ray direction]: returns [place, length]. Design x =
# metres along, y = metres across. Rays come in along the (interpolated) direction through the aim points.
static func path_place(tm: TriangleMesh, ctrl: Array) -> Array:
	var dist := [0.0]
	for i in range(1, ctrl.size()):
		dist.append(dist[i - 1] + (ctrl[i][0] as Vector3).distance_to(ctrl[i - 1][0]))
	var total: float = dist[dist.size() - 1]
	var place := func(v: Vector2) -> Array:
		var s := clampf(v.x, 0.0, total)
		var i := 0
		while i < ctrl.size() - 2 and dist[i + 1] < s:
			i += 1
		var t: float = (s - dist[i]) / maxf(dist[i + 1] - dist[i], 0.0001)
		var aim: Vector3 = (ctrl[i][0] as Vector3).lerp(ctrl[i + 1][0], t)
		var dir: Vector3 = (ctrl[i][1] as Vector3).normalized().slerp((ctrl[i + 1][1] as Vector3).normalized(), t).normalized()
		var tang: Vector3 = (ctrl[i + 1][0] - ctrl[i][0])
		var side := dir.cross(tang).normalized()
		var o := aim + side * v.y
		var r := hit(tm, o - dir * 1.5, dir)
		return r if not r.is_empty() else [o, -dir]
	return [place, total]


static func _cr(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


# A stroke lying on a surface: a smooth path through design points, `w` wide (one width, or one per point),
# its middle `h` proud and its edges `lift` off the surface. Rounded ends unless they taper to nothing.
# flat = a band of cloth (a square edge `h` thick) instead of a rounded bead; curve = false: straight between points
# (jagged, for cracks). UV.x runs across (0..1), UV.y along.
static func stroke(g: Geo, place: Callable, path: Array, w, h := 0.004, lift := 0.0015, step := 0.01, ends := true, flat := false, curve := true) -> void:
	var n := path.size()
	var pts := []
	var ws := []
	var wmax := 0.0
	for i in n:
		wmax = maxf(wmax, _wd(w, i))
	for i in n - 1:
		var p1: Vector2 = path[i]
		var p2: Vector2 = path[i + 1]
		var p0: Vector2 = path[maxi(i - 1, 0)]
		var p3: Vector2 = path[mini(i + 2, n - 1)]
		var k := maxi(1, ceili(p1.distance_to(p2) / step))
		for s in k:
			var t := float(s) / k
			pts.append(_cr(p0, p1, p2, p3, t) if curve else p1.lerp(p2, t))
			ws.append(lerpf(_wd(w, i), _wd(w, i + 1), t))
	pts.append(path[n - 1])
	ws.append(_wd(w, n - 1))
	if ends and pts.size() > 1:
		for e in [0, 1]:
			var i0 := 0 if e == 0 else pts.size() - 1
			var i1 := 1 if e == 0 else pts.size() - 2
			var r: float = ws[i0] * 0.5
			if r < 0.0015:
				continue
			var t: Vector2 = ((pts[i0] as Vector2) - (pts[i1] as Vector2)).normalized()
			var base: Vector2 = pts[i0]
			for c in [0.5, 0.82, 1.0]:
				var q: Vector2 = base + t * r * c
				var wq: float = ws[i0] * sqrt(maxf(1.0 - c * c, 0.0))
				if e == 0:
					pts.push_front(q)
					ws.push_front(wq)
				else:
					pts.append(q)
					ws.append(wq)
	var across := [-1.0, -1.0, -0.5, 0.0, 0.5, 1.0, 1.0] if flat else [-1.0, -0.55, 0.0, 0.55, 1.0]
	var rows := []
	var along := 0.0
	for i in pts.size():
		var tv: Vector2 = ((pts[mini(i + 1, pts.size() - 1)] as Vector2) - (pts[maxi(i - 1, 0)] as Vector2))
		tv = tv.normalized() if tv.length() > 0.0 else Vector2.RIGHT
		var perp := Vector2(-tv.y, tv.x)
		if i > 0:
			along += (pts[i] as Vector2).distance_to(pts[i - 1])
		var hs := h * clampf(ws[i] / maxf(wmax, 0.0001) * 1.5, 0.3, 1.0)
		var row := []
		for j in across.size():
			var a: float = across[j]
			var r: Array = place.call((pts[i] as Vector2) + perp * a * ws[i] * 0.5)
			var up: float
			if flat:
				up = lift + (h if j > 0 and j < across.size() - 1 else 0.0)
			else:
				up = lift + hs * sqrt(maxf(1.0 - a * a, 0.0))
			row.append([(r[0] as Vector3) + (r[1] as Vector3) * up, r[1], Vector2((a + 1.0) * 0.5, along * 10.0)])
		rows.append(row)
	for i in rows.size() - 1:
		for j in across.size() - 1:
			var A: Array = rows[i][j]
			var B: Array = rows[i][j + 1]
			var Cc: Array = rows[i + 1][j + 1]
			var D: Array = rows[i + 1][j]
			g.quad(A[0], B[0], Cc[0], D[0], (A[1] as Vector3) + (Cc[1] as Vector3), A[2], B[2], Cc[2], D[2])


static func _wd(w, i: int) -> float:
	if w is Array:
		return w[mini(i, (w as Array).size() - 1)]
	return w


# A raised round patch on a surface (a puddle, a shell, a rivet): `r` across, `h` high in the middle.
static func blob(g: Geo, place: Callable, r: float, h: float, rings := 3, segs := 12, lumpy := 0.0, seed := 0.0) -> void:
	var c: Array = place.call(Vector2.ZERO)
	var cp: Vector3 = (c[0] as Vector3) + (c[1] as Vector3) * (h + 0.001)
	var prev := []
	for k in range(1, rings + 1):
		var f := float(k) / rings
		var ring := []
		for s in segs:
			var a := TAU * s / segs
			var rr := r * f * (1.0 + lumpy * (0.6 * sin(a * 3.0 + seed) + 0.4 * sin(a * 5.0 + seed * 2.0)))
			var q: Array = place.call(Vector2(cos(a), sin(a)) * rr)
			ring.append((q[0] as Vector3) + (q[1] as Vector3) * (0.001 + h * (1.0 - f * f)))
		for s in segs:
			var s1 := (s + 1) % segs
			if k == 1:
				g.tri(cp, ring[s], ring[s1], c[1])
			else:
				g.quad(prev[s], prev[s1], ring[s1], ring[s], c[1])
		prev = ring


# A surface of revolution round +y (profile points (radius, height), bottom to top so it faces out), placed by
# xf. wob(angle, profile index) -> Vector2(radius scale, height added) bends it.
static func lathe(g: Geo, prof: Array, segs: int, xf: Transform3D, a0 := 0.0, span := TAU, wob := Callable()) -> void:
	var pts := []
	for i in prof.size():
		var row := []
		for s in segs + 1:
			var a := a0 + span * s / segs
			var p: Vector2 = prof[i]
			var k := Vector2(1.0, 0.0)
			if wob.is_valid():
				k = wob.call(a, i)
			row.append(xf * Vector3(sin(a) * p.x * k.x, p.y + k.y, cos(a) * p.x * k.x))
		pts.append(row)
	for i in prof.size() - 1:
		var d: Vector2 = (prof[i + 1] as Vector2) - (prof[i] as Vector2)
		for s in segs:
			var am := a0 + span * (s + 0.5) / segs
			var out := xf.basis * (Vector3(sin(am), 0, cos(am)) * d.y - Vector3.UP * d.x)
			g.quad(pts[i][s], pts[i][s + 1], pts[i + 1][s + 1], pts[i + 1][s], out,
					Vector2(float(s) / segs, float(i) / prof.size()), Vector2(float(s + 1) / segs, float(i) / prof.size()),
					Vector2(float(s + 1) / segs, float(i + 1) / prof.size()), Vector2(float(s) / segs, float(i + 1) / prof.size()))


static func sphere(g: Geo, r: float, xf: Transform3D, segs := 10, rings := 6) -> void:
	var prof := []
	for i in rings + 1:
		var ph := -PI / 2 + PI * i / rings
		prof.append(Vector2(cos(ph) * r, sin(ph) * r))
	lathe(g, prof, segs, xf)


# A tube through points (radius per point or one radius), `sides` round; closed = a loop.
static func tube(g: Geo, pts: Array, radii, sides := 6, closed := false, caps := true) -> void:
	var n := pts.size()
	if n < 2:
		return
	var frames := []
	var nrm := Vector3.ZERO
	for i in n:
		var t: Vector3
		if closed:
			t = (pts[(i + 1) % n] as Vector3) - (pts[(i - 1 + n) % n] as Vector3)
		else:
			t = (pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)
		t = t.normalized()
		if i == 0:
			nrm = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
		else:
			nrm = (nrm - t * nrm.dot(t)).normalized()
		frames.append([pts[i], t, nrm, t.cross(nrm)])
	var rings := []
	for i in n:
		var r: float = _wd(radii, i)
		var ring := []
		for s in sides:
			var a := TAU * s / sides
			ring.append((frames[i][0] as Vector3) + ((frames[i][2] as Vector3) * cos(a) + (frames[i][3] as Vector3) * sin(a)) * r)
		rings.append(ring)
	var segs_n := n if closed else n - 1
	for i in segs_n:
		var j := (i + 1) % n
		var mid: Vector3 = ((frames[i][0] as Vector3) + (frames[j][0] as Vector3)) * 0.5
		for s in sides:
			var s1 := (s + 1) % sides
			var a: Vector3 = rings[i][s]
			var b: Vector3 = rings[i][s1]
			var c: Vector3 = rings[j][s1]
			var d: Vector3 = rings[j][s]
			g.quad(a, b, c, d, (a + b + c + d) * 0.25 - mid, Vector2(float(s) / sides, float(i) / n), Vector2(float(s + 1) / sides, float(i) / n),
					Vector2(float(s + 1) / sides, float(i + 1) / n), Vector2(float(s) / sides, float(i + 1) / n))
	if caps and not closed:
		for e in [0, n - 1]:
			if _wd(radii, e) < 0.0005:
				continue
			g.group()
			var dir: Vector3 = -(frames[e][1] as Vector3) if e == 0 else frames[e][1]
			for s in sides:
				g.tri(frames[e][0], rings[e][s], rings[e][(s + 1) % sides], dir)
		g.group()


# A rounded rectangle outline, w x h, corners of radius r.
static func rrect(w: float, h: float, r: float, k := 3) -> PackedVector2Array:
	var out := PackedVector2Array()
	var cs := [Vector2(w * 0.5 - r, h * 0.5 - r), Vector2(-w * 0.5 + r, h * 0.5 - r), Vector2(-w * 0.5 + r, -h * 0.5 + r), Vector2(w * 0.5 - r, -h * 0.5 + r)]
	for q in 4:
		for i in k + 1:
			var a := PI / 2 * q + PI / 2 * i / k
			out.append((cs[q] as Vector2) + Vector2(cos(a), sin(a)) * r)
	return out


# An outline (in x, y) pushed `depth` deep along z, centred, placed by xf; its edges rounded off by `bevel`.
# sharp = every side its own smoothing group (for outlines with corners).
static func extrude(g: Geo, outline: PackedVector2Array, depth: float, xf: Transform3D, bevel := 0.0, sharp := false) -> void:
	var m := outline.size()
	var area := 0.0
	for i in m:
		area += outline[i].cross(outline[(i + 1) % m])
	var sgn := 1.0 if area > 0.0 else -1.0
	var inset := PackedVector2Array()
	for i in m:
		var p0 := outline[(i - 1 + m) % m]
		var p1 := outline[i]
		var p2 := outline[(i + 1) % m]
		var e0 := (p1 - p0).normalized()
		var e1 := (p2 - p1).normalized()
		var n0 := Vector2(-e0.y, e0.x) * sgn
		var n1 := Vector2(-e1.y, e1.x) * sgn
		var nn := (n0 + n1).normalized()
		inset.append(p1 + nn * bevel / maxf(nn.dot(n0), 0.4))
	var z0 := -depth * 0.5
	var z1 := depth * 0.5
	var rings := [[inset, z0], [outline, z0 + bevel], [outline, z1 - bevel], [inset, z1]] if bevel > 0.0 else [[outline, z0], [outline, z1]]
	g.group()
	for i in m:
		var j := (i + 1) % m
		var e := outline[j] - outline[i]
		var on := Vector2(e.y, -e.x) * sgn
		if sharp:
			g.group()
		for r in rings.size() - 1:
			var A: PackedVector2Array = rings[r][0]
			var B: PackedVector2Array = rings[r + 1][0]
			var za: float = rings[r][1]
			var zb: float = rings[r + 1][1]
			var out := xf.basis * Vector3(on.x, on.y, (zb + za) * 2.0 if bevel > 0.0 and r != 1 else 0.0)
			g.quad(xf * Vector3(A[i].x, A[i].y, za), xf * Vector3(A[j].x, A[j].y, za), xf * Vector3(B[j].x, B[j].y, zb), xf * Vector3(B[i].x, B[i].y, zb), out)
	var cap := inset if bevel > 0.0 else outline
	var tris := Geometry2D.triangulate_polygon(cap)
	if tris.is_empty():
		cap = outline
		tris = Geometry2D.triangulate_polygon(cap)
	for side in [[z1, 1.0], [z0, -1.0]]:
		g.group()
		var out := xf.basis * Vector3(0, 0, side[1])
		for t in range(0, tris.size(), 3):
			var a := cap[tris[t]]
			var b := cap[tris[t + 1]]
			var c := cap[tris[t + 2]]
			g.tri(xf * Vector3(a.x, a.y, side[0]), xf * Vector3(b.x, b.y, side[0]), xf * Vector3(c.x, c.y, side[0]), out)
	g.group()


static func align_y(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, y, x.cross(y))


# Puts a Geo's mesh on a node with a material (and a transform, e.g. model space -> the bone's).
static func put(parent: Node3D, g: Geo, mat: Material, xf := Transform3D()) -> MeshInstance3D:
	var m := g.mesh()
	if m == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.transform = xf
	if mat is ShaderMaterial:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _bone_att(sk: Skeleton3D, bone_name: String) -> BoneAttachment3D:
	var a := BoneAttachment3D.new()
	a.bone_name = bone_name
	sk.add_child(a)
	return a


static func _mat(c: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func _iron() -> StandardMaterial3D:
	return _mat(IRON, 0.55, 0.5)


# Glowing ember that breathes slowly (a shader using TIME, so no scripts). strip = a stroke from stroke():
# white-hot along its middle, dark red at its edges (UV.x runs across it, UV.y along).
static var _pulse_sh: Shader
static var _flame_sh: Shader


static func pulse(c: Color, e: float, strip := false) -> ShaderMaterial:
	if _pulse_sh == null:
		_pulse_sh = Shader.new()
		_pulse_sh.code = """
shader_type spatial;
uniform vec4 col : source_color;
uniform float energy = 3.0;
uniform bool strip = false;
""" + load("res://scripts/skin_details/ember_glsl.gd").GLSL + """
void fragment() {
	vec3 e = ember(col.rgb, strip ? vec3(UV.x - 0.5, 0.0, UV.y * 0.6) : vec3(0.0), NORMAL, VIEW);
	ALBEDO = e * 0.3;
	EMISSION = e * energy;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _pulse_sh
	m.set_shader_parameter("col", c)
	m.set_shader_parameter("energy", e)
	m.set_shader_parameter("strip", strip)
	return m


# A flickering candle flame: teardrop-shaped, swaying, yellow core to ember-red tip.
static func _flame() -> ShaderMaterial:
	if _flame_sh == null:
		_flame_sh = Shader.new()
		_flame_sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying float h;
void vertex() {
	h = clamp(VERTEX.y / 0.08 * 0.5 + 0.5, 0.0, 1.0);
	VERTEX.xz *= 1.0 - 0.75 * h * h;
	float t = TIME * 9.0 + NODE_POSITION_WORLD.x * 7.0;
	VERTEX.x += sin(t) * 0.012 * h;
	VERTEX.z += cos(t * 1.3) * 0.008 * h;
	VERTEX.y *= 1.0 + 0.12 * sin(t * 0.7);
}
void fragment() {
	vec3 core = vec3(1.0, 0.85, 0.35);
	vec3 tip = vec3(1.0, 0.25, 0.05);
	ALBEDO = mix(core, tip, h) * 2.5;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _flame_sh
	return m
