extends RefCounted
# Skeleton Warrior details: a goofy hell-knight.
#   head  - ember cracks split across the helmet (charred edges, glowing in the middle) and two rusty spikes
#           riveted to it. bare: cracks over the skull held shut with iron staples driven into the bone, and a
#           big rusty nail hammered into the top (it doesn't seem to mind), the bone cracked round it.
#   upper - charred pauldrons shaped over each shoulder, spiked, with an ember crack, a heavy chain lying across
#           the chest from the left shoulder to the right hip and a padlock hanging off its end.
#   lower - a little copy of its own skull as the belt buckle, tattered loin flaps hanging from the belt front and
#           back, rusty knee guards shaped over the knees with a spike and rivets.
# (KayKit model space: front +Z, up +Y, the character's left +X.) Everything is laid on the surfaces it sits on,
# measured by ray (skeleton_mage.gd's kit; Ted, Dec 2: no stuck-on boxes, nothing floating).

const SM = preload("res://scripts/skin_details/skeleton_mage.gd")
const C := "Skeleton_Warrior"
# The jaw opens and closes standing about (Ted, Dec 6; scripts/mouth_rig.gd): its hinge (model space at rest) and
# widest turn (radians).
const MouthRig = preload("res://scripts/mouth_rig.gd")
const JAW_HINGE := Vector3(0.0, 1.43, -0.04)
const JAW_OPEN := 0.38
const EMBER := Color(1.0, 0.38, 0.06)
const CHAR := Color(0.2, 0.15, 0.14)
const SOOT := Color(0.07, 0.055, 0.05)


static func _iron() -> StandardMaterial3D:
	return SM._mat(Color(0.5, 0.5, 0.54), 0.5, 0.4)


static func _dark_iron() -> StandardMaterial3D:
	return SM._mat(Color(0.2, 0.19, 0.2), 0.55, 0.5)


static func _rust() -> StandardMaterial3D:
	return SM._mat(Color(0.47, 0.24, 0.13), 0.9, 0.2)


static func _char() -> StandardMaterial3D:
	return SM._mat(CHAR, 0.8, 0.2)


# A crack on a surface: a jagged charred groove with the glow down its middle. pts in the place's design space.
static func _crack(burnt: SM.Geo, hot: SM.Geo, place: Callable, pts: Array, ws: Array) -> void:
	SM.stroke(burnt, place, pts, ws.map(func(w): return w + 0.018), 0.001, 0.0008, 0.01, true, false, false)
	SM.stroke(hot, place, pts, ws, 0.004, 0.0016, 0.01, true, false, false)


# A jagged line from a to b (design space) in n steps, kinked sideways by `jag`, widest in the middle.
static func _jagged(a: Vector2, b: Vector2, n: int, jag: float, w: float, seed: float) -> Array:
	var pts := []
	var ws := []
	var perp := (b - a).normalized().orthogonal()
	for k in n + 1:
		var t := float(k) / n
		var off := 0.0
		if k > 0 and k < n:
			off = jag * (1.0 if k % 2 == 0 else -1.0) * (0.6 + 0.4 * sin(seed + k * 2.3))
		pts.append(a.lerp(b, t) + perp * off)
		ws.append(w * (0.15 + 0.85 * sin(PI * clampf(t * 1.1, 0.0, 1.0))))
	return [pts, ws]


# ---------------------------------------------------------------- head
static func head(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	if role == "demon":
		MouthRig.kaykit_jaw(sk, att, JAW_HINGE, JAW_OPEN)
	var burnt := SM.Geo.new()
	var hot := SM.Geo.new()
	if bare:
		# Bare skull: glowing cracks over the cranium, stapled shut, and a big rusty nail in the top
		var tm := SM.surface(C, "_Head", SM.rest(sk, "head").affine_inverse())
		var place := SM.dome_place(tm, Vector3(0, 0.5, 0), 0.44)
		var c1 := _jagged(Vector2(0.06, 0.48), Vector2(0.3, 0.1), 6, 0.025, 0.026, 1.0)
		var c2 := _jagged(Vector2(-0.24, 0.42), Vector2(-0.4, 0.12), 4, 0.022, 0.022, 4.0)
		_crack(burnt, hot, place, c1[0], c1[1])
		_crack(burnt, hot, place, c2[0], c2[1])
		var nail_at := Vector2(-0.08, 0.5)
		for k in 6:
			var a := 0.4 + k * 1.05
			var d := Vector2(cos(a), sin(a))
			_crack(burnt, hot, place, [nail_at + d * 0.045, nail_at + d * 0.075 + d.orthogonal() * 0.01, nail_at + d * (0.1 + 0.02 * (k % 2))],
					[0.012, 0.008, 0.0])
		SM.put(att, burnt, SM._mat(SOOT, 0.9))
		SM.put(att, hot, SM.pulse(EMBER, 3.0, true))
		var staples := SM.Geo.new()
		for spot in [[c1[0], 2], [c1[0], 4], [c2[0], 2]]:
			var pts: Array = spot[0]
			var i: int = spot[1]
			var across: Vector2 = ((pts[i + 1] as Vector2) - (pts[i - 1] as Vector2)).normalized().orthogonal()
			_staple(staples, place, pts[i], across)
		SM.put(att, staples, _dark_iron())
		var nail := SM.Geo.new()
		var top: Array = place.call(nail_at)
		var up := ((top[1] as Vector3) + Vector3(0.15, 0.3, 0)).normalized()
		var xf := Transform3D(SM.align_y(up), top[0])
		SM.lathe(nail, [Vector2(0.0, -0.06), Vector2(0.02, -0.04), Vector2(0.024, 0.0), Vector2(0.024, 0.15), Vector2(0.07, 0.165),
				Vector2(0.075, 0.18), Vector2(0.06, 0.2), Vector2(0.0, 0.21)], 12, xf)
		SM.put(att, nail, _rust())
		return
	# Helmet: ember cracks split across the dome, two rusty spikes riveted on
	var tm := SM.surface(C, "_Helmet")
	var place := SM.dome_place(tm, Vector3(0, 0.55, 0), 0.55)
	for cr in [[0.35, 1.05, 0.95, 0.55, 1.0], [-0.4, 1.0, -0.95, 0.6, 3.0], [2.7, 1.0, 2.2, 0.5, 5.0]]:
		var a := Vector2(cr[0] * 0.55 * cos(cr[1]), cr[1] * 0.55)
		var b := Vector2(cr[2] * 0.55 * cos(cr[3]), cr[3] * 0.55)
		var c := _jagged(a, b, 5, 0.028, 0.028, cr[4])
		_crack(burnt, hot, place, c[0], c[1])
	SM.put(att, burnt, SM._mat(SOOT, 0.85))
	SM.put(att, hot, SM.pulse(EMBER, 3.0, true))
	var spikes := SM.Geo.new()
	var rivets := SM.Geo.new()
	for x in [-0.42, 0.42]:
		var d := Vector3(x * 1.2, 0.1, 0.9).normalized()
		var h := SM.hit(tm, Vector3(0, 0.6, 0) + d * 2.0, -d)
		if h.is_empty():
			continue
		var n: Vector3 = h[1]
		var dir := (n + d).normalized()
		SM.lathe(spikes, [Vector2(0.05, -0.03), Vector2(0.05, 0.0), Vector2(0.038, 0.04), Vector2(0.0, 0.17)], 10, Transform3D(SM.align_y(dir), h[0]))
		var ring := []
		var e1 := dir.cross(Vector3.UP).normalized()
		var e2 := dir.cross(e1)
		for k in 10:
			var a := TAU * k / 10.0
			ring.append((h[0] as Vector3) + n * 0.006 + (e1 * cos(a) + e2 * sin(a)) * 0.062)
		SM.tube(rivets, ring, 0.012, 5, true)
	SM.put(att, spikes, _rust())
	SM.put(att, rivets, _dark_iron())


# An iron staple across a crack at design point p: two legs driven into the bone, a bar over the top.
static func _staple(g: SM.Geo, place: Callable, p: Vector2, across: Vector2) -> void:
	var a: Array = place.call(p - across * 0.035)
	var b: Array = place.call(p + across * 0.035)
	var m: Array = place.call(p)
	var na: Vector3 = a[1]
	var nb: Vector3 = b[1]
	var nm: Vector3 = m[1]
	SM.tube(g, [(a[0] as Vector3) - na * 0.015, (a[0] as Vector3) + na * 0.008, (a[0] as Vector3) + na * 0.015 + ((b[0] as Vector3) - (a[0] as Vector3)) * 0.12,
			(m[0] as Vector3) + nm * 0.017, (b[0] as Vector3) + nb * 0.015 + ((a[0] as Vector3) - (b[0] as Vector3)) * 0.12, (b[0] as Vector3) + nb * 0.008,
			(b[0] as Vector3) - nb * 0.015], 0.009, 6)


# ---------------------------------------------------------------- upper
static func upper(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	var to_chest := SM.rest(sk, "chest").affine_inverse()
	var parts := ["_Body", "_ArmLeft", "_ArmRight"]
	if not bare:
		parts.append("_Cloak")
	var tm := SM.surfaces(C, parts)
	var ember := SM.pulse(EMBER, 2.8, true)
	# Charred pauldrons shaped over each shoulder: spiked, a crack glowing in each
	for side in [1.0, -1.0]:
		var bone := "upperarm.l" if side > 0 else "upperarm.r"
		var hold := SM._bone_att(sk, bone)
		var to_arm := SM.rest(sk, bone).affine_inverse()
		var place := SM.shell_place(tm, Vector3(0.2 * side, 1.08, 0.0), Vector3(0.9 * side, 1.0, 0.0), 0.18, 0.16, 0.2)
		var shell := SM.Geo.new()
		var face := SM.plate(shell, place, 0.16, 0.006, 0.02, 5, 18)
		SM.put(hold, shell, SM._mat(Color(0.27, 0.22, 0.2), 0.55, 0.5), to_arm)
		var sp := SM.Geo.new()
		for s in [Vector2(0, 0), Vector2(0.03 * side, 0.085), Vector2(0.03 * side, -0.085)]:
			var q: Array = face.call(s)
			var dir := ((q[1] as Vector3) + Vector3(0.25 * side, 0.4, 0)).normalized()
			var big: bool = s == Vector2.ZERO
			SM.lathe(sp, [Vector2(0.045, -0.02), Vector2(0.045, 0.0), Vector2(0.033, 0.035), Vector2(0.0, 0.17 if big else 0.13)], 10,
					Transform3D(SM.align_y(dir), (q[0] as Vector3)))
		SM.put(hold, sp, _iron(), to_arm)
		var glow := SM.Geo.new()
		var c := _jagged(Vector2(-0.12, 0.05 * side), Vector2(-0.05, -0.04 * side), 3, 0.012, 0.016, side)
		var lifted := func(v: Vector2) -> Array:
			var q: Array = face.call(v)
			return [(q[0] as Vector3) + (q[1] as Vector3) * 0.0005, q[1]]
		SM.stroke(glow, lifted, c[0], c[1], 0.003, 0.0008, 0.01, true, false, false)
		SM.put(hold, glow, ember, to_arm)
	# A heavy chain lying across the chest, from the left shoulder (under the pauldron) to the right hip
	var ctrl := [
		[Vector3(0.25, 1.2, 0.02), Vector3(0, -1, -0.2)],
		[Vector3(0.18, 1.06, 0.2), Vector3(0, -0.3, -1)],
		[Vector3(0.02, 0.86, 0.25), Vector3(0, 0, -1)],
		[Vector3(-0.17, 0.66, 0.25), Vector3(0.1, 0, -1)],
		[Vector3(-0.27, 0.52, 0.25), Vector3(0.3, 0, -1)],
	]
	var pp := SM.path_place(tm, ctrl)
	var on_body: Callable = pp[0]
	var L: float = pp[1]
	var chain := SM.Geo.new()
	var link_l := 0.11
	var link_w := 0.07
	var link_r := 0.013
	var step := link_l - link_r * 3.2
	var n_links := int(L / step)
	var last_p := Vector3.ZERO
	var last_n := Vector3.FORWARD
	var last_t := Vector3.DOWN
	for k in n_links:
		var s := step * (k + 0.5)
		var q: Array = on_body.call(Vector2(s, 0))
		var p: Vector3 = q[0]
		var n: Vector3 = q[1]
		var t: Vector3 = ((on_body.call(Vector2(s + 0.01, 0))[0] as Vector3) - (on_body.call(Vector2(s - 0.01, 0))[0] as Vector3)).normalized()
		t = (t - n * n.dot(t)).normalized()
		if k % 2 == 0:
			SM.link(chain, p + n * (link_r + 0.002), t, n.cross(t), link_l, link_w, link_r)
		else:
			SM.link(chain, p + n * (link_w * 0.5 + 0.002), t, n, link_l, link_w, link_r)
		last_p = p
		last_n = n
		last_t = t
	SM.put(att, chain, _dark_iron(), to_chest)
	# a padlock hanging off the end of it at the hip: its back against the body, a glowing keyhole
	if n_links > 0:
		var lock := SM.Geo.new()
		var shackle := SM.Geo.new()
		var tip := last_p + last_t * (link_l * 0.5 - link_r)
		var lp := SM.hit(tm, tip + last_t * 0.06 + last_n * 1.0, -last_n)
		var n: Vector3 = lp[1] if not lp.is_empty() else last_n
		var down := (Vector3.DOWN - n * n.dot(Vector3.DOWN)).normalized()
		var xb := down.cross(n).normalized()
		var basis := Basis(xb, -down, n)
		var body_c: Vector3 = (lp[0] if not lp.is_empty() else tip) + n * 0.03 + down * 0.05
		SM.extrude(lock, SM.rrect(0.1, 0.085, 0.022), 0.046, Transform3D(basis, body_c), 0.009)
		SM.put(att, lock, _rust(), to_chest)
		var arc := []
		for k in 9:
			var a := PI * k / 8.0
			arc.append(body_c + n * 0.0 + basis.x * cos(a) * 0.03 + basis.y * (0.03 + sin(a) * 0.045))
		SM.tube(shackle, arc, 0.008, 6)
		SM.put(att, shackle, _iron(), to_chest)
		var key := SM.Geo.new()
		var face := func(v: Vector2) -> Array:
			return [body_c + basis * Vector3(v.x, v.y, 0.0235), n]
		SM.blob(key, face, 0.011, 0.002, 2, 10)
		SM.stroke(key, face, [Vector2(0, -0.004), Vector2(0, -0.022)], [0.008, 0.0], 0.002, 0.0015, 0.005)
		SM.put(att, key, SM.pulse(EMBER, 3.0), to_chest)


# ---------------------------------------------------------------- lower
static func lower(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	var to_hips := SM.rest(sk, "hips").affine_inverse()
	var body := SM.worn_surface(sk, "_Body")
	# A little copy of its own skull for a belt buckle, its back on the belt
	var bh := SM.hit(body, Vector3(0, 0.49, 2.0), Vector3.FORWARD)
	if not bh.is_empty():
		var n: Vector3 = bh[1]
		var xb := Vector3.UP.cross(n).normalized()
		var basis := Basis(xb, n.cross(xb), n)
		var at: Vector3 = (bh[0] as Vector3) + n * 0.024 - basis.y * 0.07
		SM.mini_skull(att, C, to_hips * Transform3D(basis.scaled_local(Vector3(0.16, 0.16, 0.08)), at), SM.pulse(EMBER, 3.0))
	# Tattered, charred loin flaps hanging from the belt, front and back: lying on the body, then hanging free
	var cloth := SM.Geo.new()
	var lens := [0.17, 0.13, 0.19, 0.12]
	for back in [false, true]:
		var zs := -1.0 if back else 1.0
		for k in lens.size():
			var x := -0.13 + k * 0.087
			var l: float = lens[k] if not back else lens[lens.size() - 1 - k]
			# the top tucked under the belt's lower edge, measured
			var th := SM.hit(body, Vector3(x, 0.45, 2.0 * zs), Vector3(0, 0, -zs))
			if th.is_empty():
				continue
			var top: Vector3 = (th[0] as Vector3) + Vector3(0, 0, zs * 0.004)
			var out := Vector3(0, 0, zs)
			var hang := func(v: Vector2) -> Array:
				var d := maxf(v.x, 0.0)
				return [top + Vector3(v.y, -d, 0) + out * (0.25 * d * d), (out - Vector3.DOWN * 0.5 * d).normalized()]
			# torn into three tatters of their own lengths
			for t in 3:
				var dx := (t - 1) * 0.027
				var tl: float = l * (0.78 + 0.22 * fposmod(sin(k * 3.1 + t * 1.7 + (2.0 if back else 0.0)) * 43.7, 1.0))
				SM.stroke(cloth, hang, [Vector2(0, dx), Vector2(tl * 0.6, dx * 1.15), Vector2(tl * 0.85, dx * 1.3 + 0.004), Vector2(tl, dx * 1.4)],
						[0.031, 0.029, 0.022, 0.0], 0.007, 0.0, 0.025, false, true)
	SM.put(att, cloth, SM._mat(Color(0.2, 0.06, 0.05), 0.95), to_hips)
	# Rusty knee guards shaped over the knees: a spike in the middle, four rivets
	for side in [1.0, -1.0]:
		var sfx := "l" if side > 0 else "r"
		var leg := SM.surface(C, "_LegLeft" if side > 0 else "_LegRight")
		var hold := SM._bone_att(sk, "lowerleg." + sfx)
		var to_leg := SM.rest(sk, "lowerleg." + sfx).affine_inverse()
		var place := SM.shell_place(leg, Vector3(0.171 * side, 0.325, -0.01), Vector3(0, 0.1, 1), 0.085, 0.062, 0.1)
		var g := SM.Geo.new()
		var face := SM.plate(g, place, 0.062, 0.004, 0.012, 4, 16)
		SM.put(hold, g, _rust(), to_leg)
		var sp := SM.Geo.new()
		var q: Array = face.call(Vector2.ZERO)
		SM.lathe(sp, [Vector2(0.032, -0.015), Vector2(0.032, 0.0), Vector2(0.024, 0.025), Vector2(0.0, 0.1)], 10,
				Transform3D(SM.align_y(((q[1] as Vector3) + Vector3(0, 0.5, 0)).normalized()), q[0]))
		SM.put(hold, sp, _iron(), to_leg)
		var rv := SM.Geo.new()
		for r in [Vector2(0.04, 0.032), Vector2(-0.04, 0.032), Vector2(0.04, -0.032), Vector2(-0.04, -0.032)]:
			var rq: Array = face.call(r)
			SM.sphere(rv, 0.011, Transform3D(Basis(), rq[0]), 8, 4)
		SM.put(hold, rv, _char(), to_leg)
