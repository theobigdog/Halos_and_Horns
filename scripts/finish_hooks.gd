# hooks.gd's seven hooks at close-up finish (Dec 23): forged iron with square bars, twists and rubbed arrises, polished brass,
# an oak peg rail, a butcher's steel. hooks.gd keeps their kinds, sizes, hanging points and collision (its SPOTS lie in the bends
# made here). The kit is finish_switches.gd's: read its head first.
extends RefCounted

const F = preload("res://scripts/finish_switches.gd")

const IRON := Color(0.17, 0.17, 0.18)
const IRON_L := Color(0.25, 0.25, 0.27)
const BRASS := Color(0.86, 0.66, 0.29)
const STEEL := Color(0.74, 0.755, 0.78, 0.35)
const OAK := Color(0.5, 0.34, 0.19)
const OAK_L := Color(0.62, 0.45, 0.27)

const IRONED := {"bev": 0.0011, "fade": 0.004}


static func build(kind: String) -> Array:
	var k := {}
	match kind:
		"hook_wall": _wall(k)
		"hook_coat": _coat(k)
		"hook_pegs": _pegs(k)
		"hook_nail": _nail(k)
		"hook_bracket": _bracket(k)
		"hook_ceiling": _ceiling(k)
		"hook_rail": _rail(k)
	return F._end(k)


# A smooth curve through pts, n steps a stretch.
static func _bend(pts: Array, n: int) -> Array:
	var out := []
	var m := pts.size()
	for i in m - 1:
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p0: Vector3 = pts[i - 1] if i > 0 else p1 * 2.0 - p2
		var p3: Vector3 = pts[i + 2] if i < m - 2 else p2 * 2.0 - p1
		for j in n:
			out.append(p1.cubic_interpolate(p2, p0, p3, float(j) / n))
	out.append(pts[m - 1])
	return out


# hooks.gd's J, in the y-z plane: out of the wall, down, round a bend of radius r whose inside is at the hanging point, up again.
static func _j(from: Vector3, out: float, r: float, lift: float, bar: float) -> Array:
	var c := Vector3(from.x, r + bar, from.z + out)
	var pts := _bend([from, from + Vector3(0, 0, out * 0.3), Vector3(from.x, from.y - (from.y - c.y) * 0.12, c.z - r * 1.15), Vector3(from.x, from.y - (from.y - c.y) * 0.5, c.z - r * 1.02)], 4)
	pts.append_array(F._arc3(c, Vector3(0, 0, 1), Vector3.UP, r, PI, TAU, 10))
	return pts


# A screw with a slot across it (its head two halves with the cut between), standing on y = 0 of xf.
static func _slotted(k: Dictionary, bucket: String, xf: Transform3D, r: float, col: Color) -> void:
	var b := F._b(k, bucket)
	var steel := bucket == "x_steel"
	var o := {"al": 0.4, "bev": 0.0, "metres": true} if steel else {"bev": 0.0, "fade": 0.0}
	F._spin(b, xf, [[r, -0.0004], [r, r * 0.16], [r * 0.93, r * 0.24], [0.0, r * 0.24, col.darkened(0.6)]], 16, col, o)
	for s: float in [-1.0, 1.0]:
		var half := []
		for i in 9:
			var a := lerpf(0.17, PI - 0.17, i / 8.0)
			half.append(Vector2(cos(a), sin(a) * s) * r * 0.92)
		F._cast(b, xf, F._outline(half), [[0.0, r * 0.22], [r * 0.1, r * 0.4], [r * 0.3, r * 0.5]], col, o)


# A backplate `w` wide and `h` high drawn out to an ogee point top and bottom, its middle at height y, its face at z.
static func _spear(k: Dictionary, w: float, h: float, y: float, z: float, tip: float, col: Color) -> void:
	var pts := []
	var hw := w * 0.5
	var hh := h * 0.5
	var one := [Vector2(hw, hh - tip * 1.35), Vector2(hw * 0.86, hh - tip * 1.08), Vector2(hw * 0.62, hh - tip * 0.92), Vector2(hw * 0.38, hh - tip * 0.68), Vector2(hw * 0.17, hh - tip * 0.32), Vector2(0.0, hh)]
	for p: Vector2 in one:
		pts.append(p)
	for i in range(one.size() - 2, -1, -1):
		pts.append(Vector2(-(one[i] as Vector2).x, (one[i] as Vector2).y))
	for p: Vector2 in one:
		pts.append(-p)
	for i in range(one.size() - 2, -1, -1):
		pts.append(Vector2((one[i] as Vector2).x, -(one[i] as Vector2).y))
	F._cast(F._b(k, "x_iron"), Transform3D(F.WALL, Vector3(0, y, 0)), F._outline(pts), [[0.0, 0.0], [0.0, z], [0.0034, z]], col, {"bev": 0.0014, "fade": 0.005, "seed": 0.4})


static func _wall(k: Dictionary) -> void:
	var b := F._b(k, "x_iron")
	_spear(k, 0.07, 0.13, 0.105, 0.0078, 0.026, IRON)
	for y: float in [0.0655, 0.1445]:
		F._clavo(b, Transform3D(F.WALL, Vector3(0, y, 0)) * F._at(0, 0, 0, 0.12 if y > 0.1 else -0.2), 0.0078, 0.0075, 0.0068, IRON_L)
	F._cast(b, Transform3D(F.WALL, Vector3(0, 0.109, 0)), F._rect(0.03, 0.026), [[0.0, 0.007], [0.0, 0.0115], [0.004, 0.0135]], IRON, IRONED)
	# the hook: a square bar drawn down to a rat's tail and curled over at the tip
	var pts := _j(Vector3(0.0, 0.109, 0.006), 0.062, 0.026, 0.035, 0.0085)
	pts.append_array([Vector3(0, 0.0475, 0.0915), Vector3(0, 0.0605, 0.0935)])
	pts.append_array(F._arc3(Vector3(0, 0.066, 0.1008), Vector3(0, 0, -1), Vector3.UP, 0.0068, 0.1, PI * 1.35, 8))
	var half := []
	for i in pts.size():
		var u := float(i) / (pts.size() - 1)
		half.append(Vector2(lerpf(0.0092, 0.0052, smoothstep(0.35, 1.0, u)), lerpf(0.0078, 0.0021, smoothstep(0.55, 1.0, u))))
	F._forge(b, Transform3D(), pts, half, 0.0019, IRON, {"side": Vector3.RIGHT, "seed": 0.7})


static func _coat(k: Dictionary) -> void:
	var b := F._b(k, "x_steel")
	var brass := {"al": 0.5, "bev": 0.0005, "metres": true}
	F._cast(b, Transform3D(F.WALL, Vector3(0, 0.09, 0)), F._scooped(0.16, 0.1, 0.017), [[0.0, 0.0], [0.0, 0.0042], [0.0014, 0.0056], [0.0042, 0.0056], [0.0052, 0.0046], [0.0068, 0.0046], [0.0092, 0.0072], [0.016, 0.0072]], BRASS, brass)
	for x: float in [-0.0645, 0.0645]:
		_slotted(k, "x_steel", Transform3D(F.WALL, Vector3(x, 0.09, 0.0072)) * F._at(0, 0, 0, 0.5 if x < 0.0 else -0.9), 0.0062, BRASS.darkened(0.08))
	_slotted(k, "x_steel", Transform3D(F.WALL, Vector3(0, 0.09, 0.0072)) * F._at(0, 0, 0, 1.3), 0.0062, BRASS.darkened(0.08))
	for hx: float in [-0.05, 0.05]:
		F._spin(b, Transform3D(F.WALL, Vector3(hx, 0.1, 0.0068)), [[0.0165, 0.0], [0.0165, 0.0018], [0.0148, 0.0036], [0.0118, 0.0042], [0.0102, 0.0062], [0.0092, 0.0098], [0.0, 0.0098]], 24, BRASS, brass)
		var pts := _j(Vector3(hx, 0.1, 0.008), 0.047, 0.022, 0.04, 0.007)
		pts.append_array([Vector3(hx, 0.042, 0.0785), Vector3(hx, 0.0525, 0.081)])
		var rr := []
		for i in pts.size():
			rr.append(lerpf(0.0074, 0.0056, float(i) / (pts.size() - 1)))
		F._round(b, Transform3D(), pts, rr, 14, Color(BRASS, 0.55), {"uv": 1})
		# a turned knob at its tip
		F._spin(b, F._axis(Vector3(hx, 0.0515, 0.0808), Vector3(0, 0.0105, 0.0025)), [[0.0056, -0.0004], [0.0086, 0.0004], [0.0086, 0.0026], [0.0062, 0.004], [0.0062, 0.0052], [0.0098, 0.0076], [0.0126, 0.0116], [0.0132, 0.0158], [0.0122, 0.0205], [0.0092, 0.0245], [0.0048, 0.0268], [0.0, 0.0274]], 20, BRASS, brass)


static func _pegs(k: Dictionary) -> void:
	var b := F._b(k, "sw_wood")
	F._cast(b, Transform3D(F.WALL, Vector3(0, 0.065, 0)), F._rect(0.84, 0.11, 0.12), [[0.0, 0.0], [0.0, 0.0135], [0.0032, 0.0135], [0.0036, 0.0165], [0.0058, 0.0196], [0.0092, 0.0212], [0.0092, 0.0212], [0.0122, 0.0212], [0.0132, 0.0248], [0.03, 0.025]], OAK, {"bev": 0.0008, "fade": 0.004, "seed": 0.36})
	for i in 4:
		var x := -0.3 + 0.2 * i
		F._spin(b, Transform3D(F.WALL, Vector3(x, 0.0625, 0.0248)), [[0.0215, 0.0], [0.0215, 0.0022], [0.0195, 0.0038], [0.0, 0.0038]], 24, OAK.lightened(0.05), {"bev": 0.0004, "fade": 0.002, "seed": 0.2 * i})
		var p := F._b(k, "x_beam")
		F._spin(p, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.22), Vector3(x, 0.06, 0.02)), [[0.0152, 0.004], [0.0152, 0.0105], [0.0136, 0.0125], [0.0112, 0.0165], [0.0102, 0.027], [0.0098, 0.044], [0.0102, 0.06], [0.0118, 0.0715], [0.0152, 0.0785], [0.0196, 0.0835], [0.0212, 0.089], [0.0212, 0.0935], [0.0198, 0.0985], [0.0162, 0.1025], [0.01, 0.105], [0.0, 0.106]],
				20, OAK_L.lerp(OAK_L.lightened(0.08), F._h(i, 0.4)), {"bev": 0.0005, "seed": 0.15 + 0.2 * i})
	for x: float in [-0.39, 0.39]:
		F._spin(F._b(k, "x_iron"), Transform3D(F.WALL, Vector3(x, 0.065, 0.0248)), [[0.0115, 0.0], [0.0115, 0.0012], [0.0095, 0.0018], [0.0, 0.0018]], 18, IRON_L, {"bev": 0.0003, "fade": 0.001})
		_slotted(k, "x_iron", Transform3D(F.WALL, Vector3(x, 0.065, 0.0264)) * F._at(0, 0, 0, 0.7 if x < 0.0 else -0.35), 0.0076, IRON_L.lightened(0.05))


# A smith's nail: a square shank drawn to a taper, a rose head struck to five uneven facets.
static func _nail(k: Dictionary) -> void:
	var b := F._b(k, "x_iron")
	var xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.3), Vector3(0.0, 0.018, 0.0))
	var pts := []
	var half := []
	for i in 8:
		var u := i / 7.0
		pts.append(Vector3(0.0003 * sin(u * 9.0), 0.0004 + 0.0656 * u, 0.0))
		half.append(Vector2(0.0036, 0.0036) * lerpf(0.82, 1.18, u) + Vector2(0.0003, -0.0002) * sin(u * 23.0))
	F._forge(b, xf, pts, half, 0.0009, IRON_L, {"seed": 0.2})
	var N := 10
	var rim := []
	for i in N:
		var a := TAU * (i + 0.35 * (F._h(i, 0.2) - 0.5)) / N
		rim.append(Vector2(cos(a), sin(a)) * (0.0126 + 0.0011 * (F._h(i, 0.6) - 0.5)))
	F._cast(b, xf, F._poly(rim), [[0.0095, 0.0652], [0.0008, 0.0648], [0.0, 0.0658], [0.0002, 0.0672]], IRON_L, {"bev": 0.0, "cap": false, "seed": 0.2})
	var peak := Vector3(0.0011, 0.0722, -0.0007)
	var flat := []   # (five facets, two rim points each, meeting in a small flat the last blow left)
	for f in 5:
		var a := TAU * (f * 2.0 + 1.0) / N
		flat.append(peak + Vector3(cos(a) * 0.0034, -0.0003 * F._h(f, 0.3), sin(a) * 0.0034))
	for i in N:
		var p0: Vector2 = rim[i]
		var p1: Vector2 = rim[(i + 1) % N]
		var f := i / 2
		var fm: Vector3 = (Vector3(rim[f * 2].x, 0.0672, rim[f * 2].y) + Vector3(rim[(f * 2 + 2) % N].x, 0.0672, rim[(f * 2 + 2) % N].y)) * 0.5
		var n: Vector3 = ((flat[(f + 1) % 5] as Vector3) - flat[f]).cross(fm - flat[f]).normalized()
		var mid := Vector3(cos(TAU * (f * 2 + 1.0) / N), 0.0, sin(TAU * (f * 2 + 1.0) / N))
		n = (mid * 0.5 + Vector3.UP).normalized() if n.length() < 0.5 else (n * signf(n.y)).lerp((mid * 0.5 + Vector3.UP).normalized(), 0.6).normalized()
		var q0 := [Vector3(p0.x * 0.985, 0.0672, p0.y * 0.985), n, Color(IRON_L, 0.0), Vector2.ZERO]
		var q1 := [Vector3(p1.x * 0.985, 0.0672, p1.y * 0.985), n, Color(IRON_L, 0.0), Vector2.ZERO]
		b.tri(xf, q0, q1, [flat[f], n, Color(IRON_L.lightened(0.05), 0.3), Vector2.ZERO], 0.2)
		var nx: int = f if i % 2 == 0 else (f + 1) % 5
		var pv: int = (f + 4) % 5 if i % 2 == 0 else f
		if nx != pv and i % 2 == 0:
			b.tri(xf, q0, [flat[f], n, Color(IRON_L, 0.2), Vector2.ZERO], [flat[pv], n, Color(IRON_L, 0.2), Vector2.ZERO], 0.2)
	for f in range(1, 4):
		b.tri(xf, [flat[0], Vector3.UP, Color(IRON_L.lightened(0.1), 0.0), Vector2.ZERO], [flat[f], Vector3.UP, Color(IRON_L.lightened(0.1), 0.0), Vector2.ZERO], [flat[f + 1], Vector3.UP, Color(IRON_L.lightened(0.1), 0.0), Vector2.ZERO], 0.2)


static func _bracket(k: Dictionary) -> void:
	var b := F._b(k, "x_iron")
	_spear(k, 0.08, 0.34, 0.25, 0.0098, 0.034, IRON)
	for y: float in [0.128, 0.372, 0.25]:
		F._clavo(b, Transform3D(F.WALL, Vector3(0, y, 0)) * F._at(0, 0, 0, 0.25 * (F._h(y * 50.0) - 0.5)), 0.0098, 0.0095, 0.0085, IRON_L)
	# the arm: square, a twist in it, drawn out and curled over at the end
	var arm := _bend([Vector3(0, 0.33, 0.006), Vector3(0, 0.333, 0.12), Vector3(0, 0.338, 0.26), Vector3(0, 0.346, 0.4), Vector3(0, 0.36, 0.5)], 9)
	arm.append_array(F._arc3(Vector3(0, 0.385, 0.5), Vector3(0, 0, 1), Vector3.UP, 0.025, -PI * 0.42, PI * 0.72, 10))
	arm.append_array(F._arc3(Vector3(0, 0.3895, 0.4925), Vector3(0, 0, 1), Vector3.UP, 0.0155, PI * 0.95, PI * 1.55, 5))
	var half := []
	var tw := []
	for p: Vector3 in arm:
		var i := half.size()
		var u := smoothstep(33.0, float(arm.size() - 1), float(i))
		half.append(Vector2(lerpf(0.0105, 0.0075, u), lerpf(0.0105, 0.0032, u)))
		tw.append(TAU * clampf((p.z - 0.11) / 0.12, 0.0, 1.0) if i < 36 else TAU)
	F._forge(b, Transform3D(), arm, half, 0.0022, IRON, {"twist": tw, "seed": 0.15})
	F._cast(b, Transform3D(F.WALL, Vector3(0, 0.33, 0)), F._rect(0.034, 0.034), [[0.0, 0.0095], [0.0, 0.0145], [0.005, 0.017]], IRON, IRONED)
	# the brace: a flat bar bowed up under it, a scroll at its end, two collars round the pair
	var br := _bend([Vector3(0, 0.135, 0.004), Vector3(0, 0.138, 0.05), Vector3(0, 0.158, 0.112), Vector3(0, 0.2, 0.168), Vector3(0, 0.255, 0.21), Vector3(0, 0.302, 0.256), Vector3(0, 0.3205, 0.3)], 3)
	br.append_array(F._arc3(Vector3(0, 0.2935, 0.305), Vector3(0, 0, 1), Vector3.UP, 0.0265, PI * 0.42, -PI * 0.75, 11))
	br.append_array(F._arc3(Vector3(0, 0.2915, 0.299), Vector3(0, 0, 1), Vector3.UP, 0.0155, -PI * 0.85, -PI * 1.6, 6))
	var h2 := []
	for i in br.size():
		var u := smoothstep(16.0, float(br.size() - 1), float(i))
		h2.append(Vector2(lerpf(0.0092, 0.0068, u), lerpf(0.0055, 0.0024, u)))
	F._forge(b, Transform3D(), br, h2, 0.0013, IRON, {"seed": 0.5})
	F._cast(b, Transform3D(F.WALL, Vector3(0, 0.135, 0)), F._rect(0.03, 0.022), [[0.0, 0.0095], [0.0, 0.0135], [0.004, 0.0155]], IRON, IRONED)
	F._cast(b, Transform3D(F.WALL, Vector3(0, 0.3315, 0.288)), F._soft_rect(0.031, 0.044, 0.003, 2), [[0.006, 0.0], [0.0, 0.0], [0.0, 0.016], [0.006, 0.016]], IRON_L, {"bev": 0.0013, "fade": 0.003, "foot": true})
	# an eye through the arm, a ring, the hook hanging in it
	var ring := F._arc3(Vector3(0, 0.3345, 0.49), Vector3.RIGHT, Vector3.UP, 0.0205, 0.0, TAU, 18)
	ring.pop_back()
	F._round(b, Transform3D(), ring, 0.0042, 8, Color(IRON_L, 0.7), {"closed": true, "side": Vector3.BACK})
	var hook := F._arc3(Vector3(0, 0.3035, 0.4945), Vector3(0, 0, 1), Vector3.UP, 0.0115, -PI * 0.5, PI * 1.15, 12)
	hook.reverse()
	hook.append_array(_bend([Vector3(0, 0.279, 0.4985), Vector3(0, 0.235, 0.5), Vector3(0, 0.15, 0.5), Vector3(0, 0.085, 0.5)], 3))
	var low := hook.size()
	hook.append_array(F._arc3(Vector3(0.028, 0.045, 0.5), Vector3.RIGHT, Vector3.UP, 0.028, PI, TAU, 12))
	hook.append_array([Vector3(0.0572, 0.06, 0.5), Vector3(0.0592, 0.0745, 0.5)])
	hook.append_array(F._arc3(Vector3(0.0665, 0.0795, 0.5), Vector3.LEFT, Vector3.UP, 0.0062, 0.1, PI * 1.2, 7))
	var rr := []
	for i in hook.size():
		rr.append(0.0052 if i < 8 else lerpf(0.0078, 0.0026, smoothstep(float(low), float(hook.size() - 1), float(i))))
	F._round(b, Transform3D(), hook, rr, 10, Color(IRON, 0.8), {"ends": [2, 2], "side": Vector3.RIGHT})


static func _ceiling(k: Dictionary) -> void:
	var b := F._b(k, "x_iron")
	F._spin(b, Transform3D(), [[0.0, 0.5915], [0.0135, 0.5915], [0.0165, 0.5955], [0.0265, 0.5985], [0.0465, 0.6005], [0.05, 0.604], [0.0655, 0.6085], [0.07, 0.612], [0.07, 0.62], [0.0, 0.62]], 36, IRON, {"bev": 0.0009, "fade": 0.004})
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		F._dome(b, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(cos(a) * 0.037, 0.5998, sin(a) * 0.037)), 0.0062, 0.0044, IRON_L, 9)
	F._round(b, Transform3D(), F._arc3(Vector3(0, 0.587, 0), Vector3(0, 0, 1), Vector3.UP, 0.0095, -PI * 1.12, PI * 0.12, 12), 0.0045, 8, Color(IRON, 0.8), {"side": Vector3.RIGHT})
	var y := 0.565
	for i in 9:
		var s := Vector3.RIGHT if i % 2 == 0 else Vector3.BACK
		var pts := []
		for j in 14:   # (an oval link, its long sides straight)
			var a := TAU * j / 14.0
			var c := cos(a)
			pts.append(Vector3(0, y, 0) + s * signf(c) * pow(absf(c), 0.72) * 0.0138 + Vector3.UP * sin(a) * 0.0268)
		F._round(b, Transform3D(), pts, 0.0053, 7, Color(IRON_L, 0.75), {"closed": true, "side": s.cross(Vector3.UP), "seed": F._h(i)})
		y -= 0.043
	# the hook: an eye, a shank, a bend drawn down to a ball
	var top := y + 0.03
	var hk := F._arc3(Vector3(0, top - 0.0035, 0), Vector3.RIGHT, Vector3.UP, 0.0115, -PI * 0.42, PI * 1.5, 12)
	hk.append_array(_bend([Vector3(0, top - 0.021, 0), Vector3(0, 0.13, 0), Vector3(0, 0.085, 0)], 3))
	var low := hk.size()
	hk.append_array(F._arc3(Vector3(0, 0.05, 0.036), Vector3(0, 0, -1), Vector3.UP, 0.036, -0.35, -PI, 12))
	hk.append_array([Vector3(0, 0.068, 0.0732), Vector3(0, 0.088, 0.0762)])
	var rr := []
	for i in hk.size():
		rr.append(lerpf(0.0058, 0.0096, smoothstep(9.0, 15.0, float(i))) if i < low else lerpf(0.0098, 0.0058, smoothstep(float(low) + 5.0, float(hk.size() - 1), float(i))))
	F._round(b, Transform3D(), hk, rr, 12, Color(IRON, 0.8), {"ends": [2, 0], "side": Vector3.BACK})
	F._spin(b, F._axis(Vector3(0, 0.0875, 0.0762), Vector3(0, 0.02, 0.003)), [[0.0058, 0.0], [0.0084, 0.0012], [0.0084, 0.0032], [0.0066, 0.0045], [0.0104, 0.0078], [0.0126, 0.0128], [0.0122, 0.0182], [0.0088, 0.0228], [0.0044, 0.0246], [0.0, 0.0248]], 16, IRON_L, {"bev": 0.0004, "fade": 0.002})


static func _rail(k: Dictionary) -> void:
	var b := F._b(k, "x_iron")
	var st := F._b(k, "x_steel")
	var bright := {"al": 0.35, "bev": 0.0005, "metres": true}
	for x: float in [-0.5, 0.5]:
		var out := []
		out.append_array(F._arc2(Vector2(0, 0.026), 0.029, 0.0, PI, 8))   # (a plate with round ends)
		out.append_array(F._arc2(Vector2(0, -0.026), 0.029, PI, TAU, 8))
		F._cast(b, Transform3D(F.WALL, Vector3(x, 0.24, 0)), F._outline(out), [[0.0, 0.0], [0.0, 0.0072], [0.012, 0.0072]], IRON, {"bev": 0.0013, "fade": 0.004, "seed": x + 0.6})
		for y: float in [0.2065, 0.2735]:
			_slotted(k, "x_iron", Transform3D(F.WALL, Vector3(x, y, 0.0072)) * F._at(0, 0, 0, x * 2.0 + y * 9.0), 0.0068, IRON_L)
		F._spin(b, Transform3D(F.WALL, Vector3(x, 0.24, 0)), [[0.0165, 0.0068], [0.0165, 0.0095], [0.0125, 0.0125], [0.0, 0.0125]], 20, IRON, IRONED)
		F._round(b, Transform3D(), _bend([Vector3(x, 0.24, 0.006), Vector3(x, 0.241, 0.05), Vector3(x, 0.2465, 0.082), Vector3(x, 0.2595, 0.104)], 4), [0.0102, 0.0096, 0.009, 0.0086, 0.0084, 0.0082, 0.0082, 0.0082, 0.0082, 0.0084, 0.0086, 0.0088, 0.0092], 12, Color(IRON, 0.8))
		F._spin(b, F._axis(Vector3(x - 0.0095, 0.265, 0.11), Vector3.RIGHT), [[0.0112, 0.0], [0.0158, 0.0], [0.0158, 0.019], [0.0112, 0.019]], 20, IRON_L, {"bev": 0.0012, "fade": 0.003, "cap": false})
	F._round(st, Transform3D(), [Vector3(-0.546, 0.265, 0.11), Vector3(-0.2, 0.265, 0.11), Vector3(0.2, 0.265, 0.11), Vector3(0.546, 0.265, 0.11)], 0.011, 18, STEEL, {"uv": 1})
	for s: float in [-1.0, 1.0]:
		F._spin(st, F._axis(Vector3(s * 0.5395, 0.265, 0.11), Vector3(s, 0, 0)), [[0.0108, 0.0], [0.0142, 0.0008], [0.0142, 0.0036], [0.0102, 0.0052], [0.0132, 0.0084], [0.0168, 0.0148], [0.0172, 0.0195], [0.0152, 0.0252], [0.0102, 0.0292], [0.0042, 0.0306], [0.0, 0.0308]], 14, STEEL, bright)
	for x: float in [-0.32, 0.0, 0.32]:
		# an S over the rail, its low end drawn to a point
		var pts := F._arc3(Vector3(x, 0.2655, 0.11), Vector3(0, 0, -1), Vector3.UP, 0.0195, -0.75, PI - 0.05, 10)
		pts.append_array(_bend([Vector3(x, 0.238, 0.1302), Vector3(x, 0.19, 0.1312), Vector3(x, 0.12, 0.1306), Vector3(x, 0.075, 0.1302)], 3))
		var low := pts.size()
		pts.append_array(F._arc3(Vector3(x, 0.05, 0.09), Vector3(0, 0, 1), Vector3.UP, 0.04, -0.15, -PI, 12))
		pts.append_array([Vector3(x, 0.066, 0.0488), Vector3(x, 0.086, 0.0468), Vector3(x, 0.105, 0.0458)])
		var rr := []
		for i in pts.size():
			rr.append(0.0066 if i < low + 7 else lerpf(0.0066, 0.0011, smoothstep(float(low) + 7.0, float(pts.size() - 1), float(i))))
		F._round(st, Transform3D(), pts, rr, 9, STEEL, {"ends": [1, 2], "uv": 1, "side": Vector3.RIGHT})
