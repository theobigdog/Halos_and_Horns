# The Master Crafter's belts and what hangs on them (theo_angel.gd's upper): a wide double belt with a big buckle, two more slung low,
# the strap across his chest; a red lamp upright in a leather loop, a pale stone plate with three small lamps, a red glass vial on a
# clip, a little gray switch box, a pouch with a wrench over a gadget box with a red wire and a glowing crystal, a tied sack, pouches.
# The belts lie on the coat and move as it does there; each thing hanging on them is stiff: it rides on the coat at the one point it
# hangs from. (No bone's name appears here but through theo_angel.gd's _skirt_weights.)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")
const Mat = preload("res://scripts/tall/theo_angel_mat.gd")


static func _ta() -> Script:
	return load("res://scripts/tall/theo_angel.gd")


static func mesh() -> ArrayMesh:
	var b := K.Bag.new()
	_belts(b)
	_gear(b)
	return b.commit()


# The next pieces are stiff, riding on the coat at p.
static func _hang_at(b, p: Vector3) -> void:
	var w: Dictionary = _ta()._skirt_weights(p)
	b.use(func(_p: Vector3) -> Dictionary: return w)


static func _waist(y: float, th: float, off: float) -> Vector3:
	var yy := lerpf(1.34, y, 0.3)
	var a := PI * 0.5 - th
	var p := M.torso_out(yy, a, 0.05, 1.0)
	var o := Vector3(p.x, 0, p.z).normalized()
	return Vector3(p.x, y, p.z) + o * off


# A belt slung from height y0 (over his right hip) to y1 (over his left), lying on the skirts.
static func _slung(th: float, y0: float, y1: float, across: float, off: float) -> Vector3:
	var y := lerpf(y0, y1, 0.5 + 0.5 * sin(clampf(th, -PI * 0.5, PI * 0.5))) if absf(th) < PI * 0.5 else lerpf(y0, y1, 0.5 + 0.5 * signf(th) * absf(sin(th)))
	y += across
	var t := clampf((1.33 - y) / 0.45, 0.0, 1.0)
	return _ta()._r(th, y, lerpf(0.246, 0.32, t), lerpf(0.186, 0.226, t) + 0.018 * exp(-pow(th / 0.35, 2.0)), off)


# A flat stud.
static func _rivet(b, p: Vector3, n: Vector3, r: float) -> void:
	Q.lathe(b, Q.frame(p, n), [[r, -0.002], [r * 0.8, r * 0.45], [0.0, r * 0.65]], 6)


static func _belts(b) -> void:
	var ta := _ta()
	b.use(ta._skirt_weights)
	# the wide one
	b.paint(Color.WHITE, Mat.P_LEATHER)
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _waist(lerpf(1.402, 1.286, v), PI + u * TAU, 0.004 + h), 36, 1, {"thick": 0.014, "rim": 0.004, "rw": 0.01, "edges": [0, 0, 1, 1], "bl": 1.0})
	# the second, on top of it
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _waist(lerpf(1.373, 1.315, v), PI + u * TAU, 0.014 + h), 36, 1, {"thick": 0.01, "rim": 0.0028, "rw": 0.007, "edges": [0, 0, 1, 1], "g": 0.5})
	# its end, past the buckle, a keeper over it
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
		var k := smoothstep(0.86, 1.0, u)
		return _waist(1.344 + (0.5 - v) * 0.054 * (1.0 - 0.6 * k * k), lerpf(0.12, 0.62, u), 0.022 + h), 6, 1, {"thick": 0.009, "rim": 0.0026, "rw": 0.006, "g": 1.0})
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _waist(lerpf(1.383, 1.305, v), lerpf(0.4, 0.47, u), 0.03 + h), 1, 1, {"thick": 0.012, "rim": 0.002, "rw": 0.004, "g": 0.5})
	# the big buckle, a little to his right of the middle
	b.paint(Color(0, 0, 0), Mat.P_STEEL)
	ta.buckle(b, Q.frame(_waist(1.344, -0.04, 0.03), Vector3(-0.05, 0.02, 1)), 0.05, 0.047, 0.0078, 20)
	b.paint(Color(0, 1, 0), Mat.P_STEEL)
	for i in 16:
		var th := 0.75 + 0.33 * i
		if th <= TAU - 0.5:
			var p := _waist(1.344, th, 0.015)
			_rivet(b, p, Vector3(p.x, 0, p.z), 0.0068)
	# two slung low, crossing in front
	for q: Array in [[1.2, 1.292, 0.026, 0.5, 0.0], [1.3, 1.186, 0.0285, 0.0, 0.012]]:
		b.paint(Color.WHITE, Mat.P_LEATHER)
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _slung(lerpf(-PI, PI, u), q[0], q[1], (0.5 - v) * 2.0 * float(q[2]), 0.012 + float(q[4]) + h), 40, 1, {"thick": 0.01, "rim": 0.003, "rw": 0.007, "edges": [0, 0, 1, 1], "g": q[3], "bl": 1.0})
	b.paint(Color(0, 1, 0), Mat.P_STEEL)
	for i in 7:
		var th := -0.9 + 0.3 * i
		_rivet(b, _slung(th, 1.3, 1.186, 0.0, 0.026), Vector3(sin(th), 0, cos(th)), 0.0058)
	# ---- the strap across his chest, from under the gorget down round his left side
	b.use(M.rule())
	b.paint(Color.WHITE, Mat.P_LEATHER)
	var strap := func(u: float, v: float, h: float) -> Vector3:
		var th := lerpf(-0.12, 4.0, u)
		var y := 1.655 - 0.205 * sin(minf(u * 4.0 / 1.9, 1.0) * PI * 0.5) + 0.34 * smoothstep(0.5, 1.0, u) + (0.5 - v) * 0.052
		return M.torso_out(y, PI * 0.5 - th, 0.036 + h, 1.0)
	Q.plate(b, strap, 26, 1, {"thick": 0.012, "rim": 0.003, "rw": 0.007, "edges": [0, 0, 1, 1], "bl": 1.0})
	b.paint(Color(0, 0, 0), Mat.P_STEEL)
	var al: Vector3 = strap.call(0.19, 0.5, 0.006) - strap.call(0.14, 0.5, 0.006)
	ta.buckle(b, Q.frame(strap.call(0.165, 0.5, 0.006), strap.call(0.165, 0.5, 0.03) - strap.call(0.165, 0.5, 0.006), al.cross(Vector3(0, 0, -1))), 0.027, 0.032, 0.005)


# ================================================================ the gear

static func _on(th: float, y: float, out: float, lean := 0.0) -> Transform3D:
	var p := _slung(th, y, y, 0.0, out)
	return Q.frame(p, Vector3(sin(th * 0.62), lean, cos(th * 0.62)))


static func _strap(b, T: Transform3D, y0: float, y1: float, w: float, z := 0.0) -> void:
	b.paint(Color(1, 0.5, 0), Mat.P_LEATHER)
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return T * Vector3((u - 0.5) * w, lerpf(y0, y1, v), z + 0.006 * sin(PI * v) + h), 1, 2, {"thick": 0.008, "rim": 0.002, "rw": 0.004})


static func _pouch(b, T: Transform3D, w: float, h: float, d: float, flap: float) -> void:
	b.paint(Color(0.4, 0, 0), Mat.P_LEATHER)
	Q.box(b, T, Vector3(w, h, d), minf(w, d) * 0.2)
	b.paint(Color.WHITE, Mat.P_LEATHER)
	Q.plate(b, func(u: float, v: float, hh: float) -> Vector3:
		var x := (u - 0.5) * (w + 0.008)
		var k := v * (flap + d)
		var yy := h * 0.5 + 0.005 + hh
		var z := -d * 0.5 + k
		if k > d:
			yy = h * 0.5 + 0.005 - (k - d) + 0.012 * pow(absf(u - 0.5) * 2.0, 2.0) * smoothstep(d, d + flap, k)
			z = d * 0.5 + 0.005 + hh
		return T * Vector3(x, yy, z), 4, 5, {"thick": 0.006, "rim": 0.002, "rw": 0.006, "edges": [1, 1, 0, 1], "bl": 1.0})
	b.paint(Color(0, 1, 0), Mat.P_STEEL)
	_rivet(b, T * Vector3(0, h * 0.5 - flap + 0.018, d * 0.5 + 0.007), T.basis.z, 0.0075)


# A small red lamp: a glowing knob on a short stem.
static func _lamp(b, T: Transform3D, r: float, len: float) -> void:
	b.paint(Color(0, 0.5, 0), Mat.P_STEEL)
	Q.lathe(b, T, [[r * 1.35, 0.0], [r * 1.3, len * 0.4], [r * 0.9, len * 0.5]], 9)
	b.paint(Color(0.95, 0, 0), Mat.P_GLASS)
	Q.lathe(b, T, [[r * 0.95, len * 0.45], [r, len * 0.9], [r * 0.7, len * 1.45], [0.0, len * 1.6]], 9)


static func _gear(b) -> void:
	# small pouches on the wide belt
	for th: float in [-0.72, 1.18, 2.1, -2.0]:
		var p := _waist(1.338, th, 0.034)
		_hang_at(b, p)
		_pouch(b, Q.frame(p, Vector3(p.x, 0, p.z)), 0.074, 0.094, 0.036, 0.052)
	# ---- 1. the red lamp, upright in a leather loop on the wide belt, its handle hanging under
	var p1 := _waist(1.36, 0.8, 0.036)
	_hang_at(b, p1)
	var T1 := Q.frame(p1, Vector3(p1.x, 0, p1.z))
	var UP := Transform3D(T1.basis * Basis(Vector3.RIGHT, -PI * 0.5), p1)
	b.paint(Color(1, 1, 0), Mat.P_LEATHER)
	Q.lathe(b, UP, [[0.0, -0.13], [0.012, -0.127], [0.0135, -0.06], [0.0165, 0.03]], 9)
	b.paint(Color(0, 1, 0), Mat.P_STEEL)
	Q.lathe(b, UP, [[0.0165, 0.024], [0.0215, 0.026], [0.0215, 0.036], [0.018, 0.04]], 10)
	Q.lathe(b, UP, [[0.0185, 0.103], [0.0225, 0.105], [0.0215, 0.115], [0.0, 0.121]], 10)
	for i in 4:
		var a := TAU * i / 4.0 + 0.78
		var o := Vector3(cos(a), sin(a), 0) * 0.0212
		Q.tube(b, [UP * (o + Vector3(0, 0, 0.034)), UP * (o + Vector3(0, 0, 0.107))], 0.0026, 4, 0.0, false)
	b.paint(Color(1.0, 0, 0), Mat.P_GLASS)
	Q.lathe(b, UP, [[0.0165, 0.036], [0.0185, 0.05], [0.0185, 0.09], [0.0165, 0.105]], 10)
	b.paint(Color.WHITE, Mat.P_LEATHER)
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
		var a := lerpf(-1.9, 1.9, u)
		return T1 * Vector3(sin(a) * (0.0215 + h), lerpf(0.012, -0.05, v), cos(a) * (0.0215 + h) + 0.002), 8, 1, {"thick": 0.007, "rim": 0.002, "rw": 0.005, "edges": [0, 0, 1, 1], "bl": 1.0})
	# ---- 2. the pale stone plate with its three lamps, hung from a strap on his right
	var T2 := _on(-0.53, 1.105, 0.06, 0.04)
	T2.basis = T2.basis * Basis(Vector3(0, 0, 1), 0.07) * 0.94
	_hang_at(b, T2.origin)
	b.paint(Color(1, 0, 0), Mat.P_STONE)
	Q.box(b, T2, Vector3(0.122, 0.138, 0.024), 0.006)
	b.paint(Color(1, 0.6, 0), Mat.P_STONE)
	Q.box(b, T2 * Transform3D(Basis(), Vector3(0, 0, 0.0105)), Vector3(0.104, 0.12, 0.007), 0.002)
	for q: Array in [[-0.027, 0.03], [0.028, 0.03], [-0.027, -0.03]]:
		_lamp(b, T2 * Transform3D(Basis(Vector3(1, 0, 0), -0.35), Vector3(q[0], q[1], 0.0125)), 0.0115, 0.017)
	b.paint(Color(0, 0, 0), Mat.P_GLOW)
	var F2 := func(x: float, y: float, h: float) -> Vector3: return T2 * Vector3(x, y, 0.0145 + h)
	Q.trace(b, F2, [Vector2(-0.027, 0.03), Vector2(0.028, 0.03)], 0.0018, 0.6, [], 0.0, 0.0, 0.2)
	Q.trace(b, F2, [Vector2(-0.027, 0.03), Vector2(-0.027, -0.03), Vector2(0.024, -0.03), Vector2(0.024, -0.012)], 0.0018, 0.6, [3], 0.0, 0.0045, 0.2)
	_strap(b, T2, 0.165, 0.055, 0.03, 0.017)
	# ---- 3. the red vial on its clip
	var T3 := _on(0.37, 1.09, 0.045)
	_hang_at(b, T3.origin)
	var U3 := Transform3D(T3.basis * Basis(Vector3.RIGHT, -PI * 0.5), T3.origin)
	b.paint(Color(0.9, 0, 0), Mat.P_GLASS)
	Q.lathe(b, U3, [[0.0, -0.062], [0.0125, -0.058], [0.0155, -0.045], [0.0155, 0.03]], 10)
	b.paint(Color(0, 0.5, 0), Mat.P_STEEL)
	Q.lathe(b, U3, [[0.0165, 0.026], [0.0185, 0.028], [0.0185, 0.042], [0.009, 0.055], [0.0, 0.057]], 10)
	Q.lathe(b, U3, [[0.0165, -0.052], [0.0185, -0.05], [0.0185, -0.04], [0.0165, -0.038]], 10)
	for sx: float in [-1.0, 1.0]:
		Q.tube(b, [U3 * Vector3(sx * 0.0175, 0.004, -0.045), U3 * Vector3(sx * 0.0175, 0.004, 0.032)], 0.0024, 4, 0.0, false)
	b.paint(Color(0, 0, 0), Mat.P_STEEL)
	var link := []
	for i in 13:
		var a := TAU * (i % 12) / 12.0
		link.append(T3 * Vector3(cos(a) * 0.0105, 0.077 + sin(a) * 0.021, 0.004))
	Q.tube(b, link, 0.0032, 5, 0.0, false)
	_strap(b, T3, 0.135, 0.085, 0.022, 0.006)
	# ---- 4. the little gray switch box
	var T4 := _on(0.555, 1.08, 0.05)
	_hang_at(b, T4.origin)
	b.paint(Color(1, 0.35, 0), Mat.P_STONE)
	Q.box(b, T4, Vector3(0.062, 0.076, 0.03), 0.006)
	b.paint(Color(0, 0.5, 0), Mat.P_STEEL)
	Q.box(b, T4 * Transform3D(Basis(), Vector3(0, -0.017, 0.0155)), Vector3(0.026, 0.012, 0.006), 0.002)
	Q.tube(b, [T4 * Vector3(0, -0.017, 0.016), T4 * Vector3(0.009, 0.0, 0.036)], 0.0032, 5)
	b.paint(Color(0.95, 0, 0), Mat.P_GLASS)
	Q.box(b, T4 * Transform3D(Basis(), Vector3(0, 0.017, 0.0165)), Vector3(0.026, 0.017, 0.008), 0.003)
	b.group()
	b.blob(T4 * Vector3(0.0095, 0.0015, 0.0375), 4, 7, func(d: Vector3) -> Vector3: return d * 0.0058)
	_strap(b, T4, 0.1, 0.03, 0.022, 0.012)
	# ---- 5. the pouch with the wrench, the gadget box under it (it and the sack stay inside his hands as they hang: |x| < 0.335)
	var T5 := _on(0.88, 1.19, 0.056)
	_hang_at(b, T5.origin)
	_pouch(b, T5, 0.118, 0.09, 0.056, 0.046)
	b.paint(Color(0, 0, 0), Mat.P_STEEL)
	var WR := T5 * Transform3D(Basis(Vector3(0, 0, 1), -0.3) * 1.25, Vector3(0.026, 0.045, -0.008))
	Q.box(b, WR * Transform3D(Basis(), Vector3(0, 0.0375, -0.0055)), Vector3(0.024, 0.115, 0.011), 0.003, true)
	var jaw := []
	for i in 12:
		var a := lerpf(-3.95, 0.82, i / 11.0)
		jaw.append(WR * Vector3(cos(a) * 0.024, 0.124 + sin(a) * 0.024, -0.005))
	Q.tube(b, jaw, func(t: float) -> float: return 0.0125 - 0.0035 * absf(t - 0.5) * 2.0, 6, 0.0, true, 0.7, T5.basis.z)
	var T6 := _on(0.88, 1.072, 0.06)
	T6.basis = T6.basis * 0.9
	b.paint(Color(0.2, 0.5, 0), Mat.P_LEATHER)
	Q.box(b, T6, Vector3(0.14, 0.106, 0.052), 0.008)
	b.paint(Color(0, 0.5, 0), Mat.P_STEEL)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			_rivet(b, T6 * Vector3(sx * 0.058, sy * 0.041, 0.026), T6.basis.z, 0.0052)
	Q.box(b, T6 * Transform3D(Basis(), Vector3(-0.026, 0.012, 0.0265)), Vector3(0.05, 0.03, 0.007), 0.002)
	b.paint(Color(0, 0, 0), Mat.P_GLOW)
	var F6 := func(x: float, y: float, h: float) -> Vector3: return T6 * Vector3(x, y, 0.0265 + h)
	Q.trace(b, F6, [Vector2(-0.045, -0.03), Vector2(-0.045, -0.014), Vector2(-0.012, -0.014)], 0.002, 0.7, [0, 2], 0.0005, 0.005, 0.2)
	# (the red wire: out of the pouch, round, into the box)
	Q.tube(b, K.spline([T5 * Vector3(0.01, -0.012, 0.036), T5 * Vector3(0.034, -0.03, 0.05), T5 * Vector3(0.03, -0.06, 0.052), T5 * Vector3(0.0, -0.075, 0.046), T6 * Vector3(-0.005, 0.03, 0.034), T6 * Vector3(-0.02, 0.014, 0.03)], 14), 0.0036, 5, 0.6, false)
	# (the crystal, bursting out of its lower corner)
	for q: Array in [[Vector3(0.25, 0.75, 0.65), 0.062, 0.0135], [Vector3(0.95, 0.35, 0.45), 0.05, 0.011], [Vector3(-0.45, 0.45, 0.75), 0.043, 0.0105], [Vector3(0.6, -0.45, 0.7), 0.04, 0.0095], [Vector3(0.05, 0.05, 1.0), 0.046, 0.012]]:
		b.paint(Color(0.3, 0, 1), Mat.P_GLOW)
		var from: int = b.v.size()
		Q.crystal(b, Q.frame(T6 * Vector3(0.022, -0.016, 0.024), T6.basis * (q[0] as Vector3), Vector3(0.3, 0.9, 0.2)), q[1], q[2], 5)
		for i in range(from, b.v.size()):
			b.uv2[i] = Vector2(0.85, 0)
	# ---- 6. the sack on his right, tied with red cord
	var T7 := _on(-0.97, 1.135, 0.048)
	T7.basis = T7.basis * 0.9
	_hang_at(b, T7.origin)
	b.paint(Color(1, 0, 0), Mat.P_LEATHER)
	b.group()
	b.blob(T7.origin, 9, 16, func(d: Vector3) -> Vector3:
		var a := atan2(d.x, d.z)
		var nk := smoothstep(0.35, 0.85, d.y)
		var r := Vector3(0.072, 0.088, 0.062) * (1.0 + 0.05 * sin(a * 6.0) * (0.3 + nk) + 0.03 * sin(a * 3.0 + d.y * 4.0))
		var p := d * r
		p.x *= 1.0 - 0.35 * nk
		p.z *= 1.0 - 0.35 * nk
		return T7.basis * p)
	for flip: float in [1.0, -1.0]:      # (its ruff, seen from outside and from above)
		b.group()
		var ruff := []
		for i in 4:
			var row := []
			var v := i / 3.0
			for j in 15:
				var a := TAU * (j % 14) / 14.0
				var r := lerpf(0.021, 0.046, v * v) * (1.0 + 0.14 * sin(a * 7.0) * v) - (0.0015 if flip < 0.0 else 0.0)
				row.append(T7 * Vector3(sin(a) * r, 0.076 + 0.045 * v, cos(a) * r))
			ruff.append(row)
		Q.sheet(b, ruff, [], [], [], T7.basis * (Vector3(sin(TAU * 0.5), 0, cos(TAU * 0.5)) * flip))
	b.paint(Color(1, 0, 0), Mat.P_RED)
	var ring := []
	for i in 13:
		var a := TAU * (i % 12) / 12.0
		ring.append(T7 * Vector3(sin(a) * 0.0275, 0.08, cos(a) * 0.0275))
	Q.tube(b, ring, 0.0068, 5, 0.0, false)
	for k in 3:
		var x := [-0.014, 0.004, 0.02][k] as float
		Q.tube(b, K.spline([T7 * Vector3(x * 0.4, 0.078, 0.03), T7 * Vector3(x, 0.045, 0.058), T7 * Vector3(x * 1.5, 0.0, 0.068), T7 * Vector3(x * 1.8, -0.045 - 0.012 * k, 0.066)], 7), func(t: float) -> float: return 0.0038 + 0.0045 * smoothstep(0.7, 1.0, t), 5)
