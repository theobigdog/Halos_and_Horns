# The shapes of the sports props (sports_props.gd: the list, and what E does). build(id, k) fills k: buckets as fine_kit.gd's,
# "x_steel:Part" for a part of its own at k["@Part"]. Metres; a ball's middle over the origin, a bike's front +x, its wheels on
# z = 0, the ground at y = 0. All our own shapes.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const MS = preload("res://scripts/medieval_shapes.gd")
const TS = preload("res://scripts/tool_shapes.gd")
const SP = preload("res://scripts/sports_props.gd")

const ORANGE := Color(0.8, 0.33, 0.1, 0.05)            # (the basketball: pebbled rubber, nearly matt)
const SEAM := Color(0.06, 0.05, 0.045, 0.15)
const RUBBER := Color(0.085, 0.085, 0.09, 0.08)       # (moulded plastic, matt: a tyre)
const CHROME := Color(0.86, 0.87, 0.9, 1.0)           # (polished steel)
const DULL := Color(0.62, 0.63, 0.66, 0.2)            # (brushed steel)
const DARK := Color(0.2, 0.2, 0.22, 0.3)              # (a chain, a cog)
const FRAME := Color(0.08, 0.36, 0.42, 0.85)           # (the bicycle: teal enamel)
const CREAM := Color(0.92, 0.88, 0.76, 0.85)
const TRIKE := Color(0.74, 0.08, 0.07, 0.85)           # (the tricycle: red enamel)
const V_WHITE := Color(0.93, 0.925, 0.9, 0.25)         # (the volleyball: soft matt leather)
const V_BLUE := Color(0.07, 0.24, 0.62, 0.25)
const V_YELLOW := Color(0.97, 0.76, 0.1, 0.25)
const SADDLE := Color(0.16, 0.11, 0.08)


static func build(id: String, k: Dictionary) -> void:
	match id:
		"sport_basketball": _basketball(k)
		"sport_beachball": _beachball(k)
		"sport_volleyball": _volleyball(k, [V_WHITE, V_WHITE, V_WHITE])
		"sport_volleyball_color": _volleyball(k, [V_BLUE, V_WHITE, V_YELLOW])
		"sport_bicycle": _bicycle(k)
		"sport_tricycle": _tricycle(k)


static func _s(k: Dictionary, b: String, part := "") -> SurfaceTool:
	return MS._s(k, b, part)


# A tube along pts (radius r, or one per point), round, closed at its ends unless `open`.
static func _tube(k: Dictionary, b: String, pts: Array, r, col: Color, part := "", n := 8, open := false) -> void:
	var radii := []
	for i in pts.size():
		radii.append(r[i] if r is Array else r)
	var d: Vector3 = (pts[pts.size() - 1] as Vector3) - (pts[0] as Vector3)
	FK.sweep(_s(k, b, part), pts, radii, col, n, MS._h(d.x * 7.0 + d.y * 3.0 + d.z * 5.0 + (pts[0] as Vector3).x), Vector3.UP if absf(d.normalized().y) < 0.9 else Vector3.RIGHT, not open)


# A ring round the z axis at c: radius R, its section rt (or Vector2(across the ring, along z)); m round it, n round the section.
static func _torus(st: SurfaceTool, xf: Transform3D, R: float, rt, col: Color, m := 40, n := 8, seed := 0.2) -> void:
	var rr: Vector2 = rt if rt is Vector2 else Vector2(rt, rt)
	MS._sheet(st, m, n, func(i: int, j: int) -> Array:
		var a := TAU * (i % m) / m
		var b := TAU * (j % n) / n
		var d := Vector3(cos(a), sin(a), 0)
		return [xf * (d * (R + cos(b) * rr.x) + Vector3(0, 0, sin(b) * rr.y)), col, Vector2(float(i) / m, float(j) / n)],
		func(p: Vector3) -> Vector3:
			var q := xf.affine_inverse() * p
			var c := Vector3(q.x, q.y, 0).normalized() * R
			return xf.basis * (q - c), seed)


# Turned round the z axis (an axle) at c: prof [[radius, z, colour?], ...] as FK.turn's.
static func _axle_turn(k: Dictionary, b: String, c: Vector3, prof: Array, part := "", n := 24, seed := 0.3) -> void:
	MS._turn(_s(k, b, part), Transform3D(MS._to(Vector3.BACK), c), prof, n, seed)


# ---------------------------------------------------------------- the balls

# Pebbled orange hide, black channels: two great circles at right angles and a curve round each end of the ball.
static func _basketball(k: Dictionary) -> void:
	var R: float = SP.BASKETBALL_R
	k["@Ball"] = Vector3(0, R, 0)
	FK.egg(_s(k, "x_plastic", "Ball"), Vector3.ONE * R, ORANGE, 22, 36, 0.37)
	var seams := []
	var m := 56
	for which in 4:
		var pts := []
		for i in m + 1:
			var a := TAU * i / m
			var d: Vector3
			match which:
				0: d = Vector3(cos(a), sin(a), 0)
				1: d = Vector3(0, cos(a), sin(a))
				2: d = Vector3(cos(0.92), sin(0.92) * cos(a), sin(0.92) * sin(a))
				3: d = Vector3(-cos(0.92), sin(0.92) * cos(a), sin(0.92) * sin(a))
			pts.append(d * R * 0.996)
		seams.append(pts)
	for pts: Array in seams:
		_tube(k, "x_plastic", pts, 0.0042, SEAM, "Ball", 5, true)
	# (a little turn, so a ball at rest doesn't sit square on its seams)
	var turn := Basis(Vector3(0.3, 1, 0.2).normalized(), 0.6)
	k["@Ball"] = Transform3D(turn, Vector3(0, R, 0))


# Six gores, red / white / blue / white / yellow / white, each a little blown out between its seams; white caps, a valve.
static func _beachball(k: Dictionary) -> void:
	var R: float = SP.BEACHBALL_R
	var cols := [Color(0.86, 0.1, 0.08, 0.85), Color(0.95, 0.95, 0.93, 0.85), Color(0.08, 0.3, 0.8, 0.85),
			Color(0.95, 0.95, 0.93, 0.85), Color(0.98, 0.78, 0.08, 0.85), Color(0.95, 0.95, 0.93, 0.85)]
	var cap := 0.2   # (the caps' half angle)
	var tilt := Basis(Vector3.BACK, 0.42) * Basis(Vector3.RIGHT, 0.25)   # (lying a little over, as one does)
	var xf := Transform3D(tilt, Vector3(0, R * 0.985, 0))
	var at := func(th: float, ph: float, f: float) -> Vector3:   # (f: 0..1 across a gore)
		var r := R * (1.0 + 0.022 * sin(PI * f) * sin(th)) * (1.0 - 0.015 * sin(th))
		return xf * (Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)) * r)
	var st := _s(k, "x_plastic")
	for g in 6:
		var rows := 20
		var cols_n := 6
		MS._sheet(st, rows, cols_n, func(i: int, j: int) -> Array:
			var th := lerpf(cap, PI - cap, float(i) / rows)
			var f := float(j) / cols_n
			var ph := TAU * (g + f) / 6.0
			return [at.call(th, ph, f), cols[g], Vector2(f, float(i) / rows)],
			func(p: Vector3) -> Vector3: return p - xf.origin, 0.2 + 0.1 * g)
	for e: float in [1.0, -1.0]:   # the caps, and a seam ring round each
		var ring := 24
		MS._sheet(st, 3, ring, func(i: int, j: int) -> Array:
			var th := cap * float(i) / 3.0
			if e < 0.0:
				th = PI - th
			var ph := TAU * (j % ring) / ring
			return [at.call(th, ph, 0.0), Color(0.96, 0.96, 0.94, 0.85), Vector2(float(j) / ring, float(i) / 3.0)],
			func(p: Vector3) -> Vector3: return p - xf.origin, 0.9)
		var pts := []
		for i in ring + 1:
			pts.append(at.call(cap if e > 0.0 else PI - cap, TAU * i / ring, 0.0))
		_tube(k, "x_plastic", pts, 0.0035, Color(0.9, 0.9, 0.88, 0.85), "", 4, true)
	# the valve: a stub, a plug on a strap pushed into it
	var top := xf * (Vector3.UP * R * 0.99)
	var up := tilt * Vector3.UP
	MS._turn(_s(k, "x_plastic"), Transform3D(MS._to(up), top), [[0.0, 0.0, Color(0.95, 0.95, 0.93, 0.8)], [0.016, 0.0], [0.016, 0.012], [0.011, 0.016], [0.0, 0.016]], 14)
	var side := tilt * Vector3.RIGHT
	_tube(k, "x_plastic", [top + up * 0.01, top + up * 0.018 + side * 0.03, top + up * 0.008 + side * 0.055], 0.004, Color(0.95, 0.95, 0.93, 0.8), "", 4)


# Eighteen panels: six squares wrapped round the ball, each of three long strips laid across the way its neighbours' run. Every
# panel is a little pillow, darker down in the seams; `cols` are a square's three strips'. A valve in one of them.
static func _volleyball(k: Dictionary, cols: Array) -> void:
	var R: float = SP.VOLLEY_R
	var st := _s(k, "x_plastic", "Ball")
	var along := [-1.0, -0.93, -0.8, -0.6, -0.36, -0.12, 0.12, 0.36, 0.6, 0.8, 0.93, 1.0]
	var across := [-1.0, -0.84, -0.6, -0.2, 0.2, 0.6, 0.84, 1.0]
	for f in 6:
		var ax := f / 2
		var n := Vector3.ZERO
		n[ax] = 1.0 if f % 2 == 0 else -1.0
		var u := Vector3.ZERO   # (the way its strips run: x squares' along y, y squares' along z, z squares' along x)
		u[(ax + 1) % 3] = 1.0
		var w := n.cross(u)
		for s in 3:
			var col: Color = cols[s]
			FK.sheet(st, along.size() - 1, across.size() - 1, func(i: int, j: int) -> Array:
				var a: float = along[i]
				var b: float = across[j]
				var c := (float(s) * 2.0 - 2.0 + b) / 3.0
				# (even steps of angle, so the strips are as wide at a square's edge as in its middle)
				var d := (n + u * tan(a * PI * 0.25) + w * tan(c * PI * 0.25)).normalized()
				var edge := minf(1.0 - absf(a), (1.0 - absf(b)) / 3.0)   # (0 at the seam)
				var puff := 1.0 - pow(1.0 - clampf(edge / 0.13, 0.0, 1.0), 2.5)
				return [d * R * (0.982 + 0.018 * puff), col.darkened(0.6 * (1.0 - smoothstep(0.0, 0.45, puff))), Vector2(a, b)], true, 0.05 * f + 0.02 * s)
	k["@Ball"] = Transform3D(Basis(Vector3(0.25, 1, 0.35).normalized(), 0.75), Vector3(0, R, 0))
	MS._turn(st, Transform3D(MS._to(Vector3.BACK), Vector3(0, 0, R * 0.998)), [[0.0, 0.0012, Color(0.2, 0.2, 0.21, 0.2)], [0.003, 0.0012], [0.0045, 0.0008], [0.005, -0.002]], 10)


# ---------------------------------------------------------------- the bicycle

# A spoked wheel round the z axis at the origin: tyre, polished rim, hub, `spokes` laced from the two flanges.
static func _wheel(k: Dictionary, xf: Transform3D, R: float, part: String, spokes := 32, tyre := 0.021, rim_col := CHROME) -> void:
	var st := _s(k, "x_plastic", part)
	_torus(st, xf, R - tyre, Vector2(tyre, tyre * 1.05), RUBBER, 44, 8, 0.6)
	var rim := R - tyre * 2.0
	MS._turn(_s(k, "x_steel", part), xf * Transform3D(MS._to(Vector3.BACK), Vector3(0, 0, -0.012)),
			[[rim - 0.028, 0.0, rim_col], [rim - 0.022, -0.002], [rim + 0.004, 0.001], [rim + 0.006, 0.006], [rim + 0.004, 0.018], [rim - 0.022, 0.026], [rim - 0.028, 0.024], [rim - 0.028, 0.0]], 44, 0.4)
	MS._turn(_s(k, "x_steel", part), xf * Transform3D(MS._to(Vector3.BACK), Vector3(0, 0, -0.05)),
			[[0.0, 0.0, DULL], [0.008, 0.0], [0.008, 0.008], [0.03, 0.012], [0.03, 0.018], [0.016, 0.022], [0.016, 0.078], [0.03, 0.082], [0.03, 0.088], [0.008, 0.092], [0.008, 0.1], [0.0, 0.1]], 16, 0.5)
	for i in spokes:
		var side := -1.0 if i % 2 == 0 else 1.0
		var a := TAU * i / spokes
		var lace := 0.42 * (1.0 if (i / 2) % 2 == 0 else -1.0)
		var from := Vector3(cos(a) * 0.026, sin(a) * 0.026, side * 0.034)
		var to := Vector3(cos(a + lace) * (rim - 0.024), sin(a + lace) * (rim - 0.024), side * 0.003)
		FK.sweep(_s(k, "x_steel", part), [xf * from, xf * to], [0.0019, 0.0019], DULL, 3, 0.5 + i * 0.01, xf.basis * Vector3.BACK, false)


static func _bicycle(k: Dictionary) -> void:
	var R := 0.335
	var rear := Vector3(-0.52, R, 0)
	var front := Vector3(0.53, R, 0)
	var bb := Vector3(-0.05, 0.29, 0)
	var seat := Vector3(-0.19, 0.84, 0)
	var ht_top := Vector3(0.37, 0.88, 0)
	var ht_bot := Vector3(0.41, 0.73, 0)
	var steer_up := (ht_top - ht_bot).normalized()
	var en := "x_enamel"
	# the frame: a diamond of tubes, a pair of stays each side back to the rear axle
	for e: Array in [[0.0, 0.55, FRAME], [0.55, 0.75, CREAM], [0.75, 1.0, FRAME]]:
		var se := seat + (seat - bb).normalized() * 0.03
		_tube(k, en, [bb.lerp(se, e[0]), bb.lerp(se, e[1])], 0.017, e[2])
	_tube(k, en, [seat + Vector3(0.01, -0.015, 0), ht_top + Vector3(0, -0.035, 0)], 0.015, FRAME)
	_tube(k, en, [bb + Vector3(0.01, 0.01, 0), ht_bot + Vector3(-0.01, 0.025, 0)], 0.019, FRAME)
	var hb := ht_bot - steer_up * 0.015
	var ht := ht_top + steer_up * 0.012
	for e: Array in [[0.0, 0.25, FRAME], [0.25, 0.75, CREAM], [0.75, 1.0, FRAME]]:
		_tube(k, en, [hb.lerp(ht, e[0]), hb.lerp(ht, e[1])], 0.021, e[2])
	for sz: float in [-1.0, 1.0]:
		var drop := rear + Vector3(0, 0, sz * 0.058)
		_tube(k, en, [bb + Vector3(0, 0, sz * 0.03), bb + Vector3(-0.12, 0.01, sz * 0.055), drop], 0.0105, FRAME)
		_tube(k, en, [seat + Vector3(0.005, -0.03, sz * 0.015), seat + Vector3(-0.08, -0.14, sz * 0.045), drop + Vector3(0.01, 0.01, 0)], 0.0085, FRAME)
		TS._rivet(_s(k, "x_steel"), drop + Vector3(0, 0, sz * 0.008), Vector3(0, 0, sz), 0.011, DULL)
	# (cream bands on the head tube and the seat tube, as an old town bike has: each tube in three lengths)
	# the bottom bracket, cranks and pedals, the chainring and chain
	_axle_turn(k, "x_steel", bb, [[0.0, -0.04, DULL], [0.022, -0.04], [0.022, 0.04], [0.0, 0.04]], "", 16)
	var ring_z := 0.062
	_axle_turn(k, "x_steel", bb, [[0.07, ring_z - 0.002, DULL], [0.098, ring_z - 0.002], [0.101, ring_z], [0.098, ring_z + 0.002], [0.07, ring_z + 0.002], [0.07, ring_z - 0.002]], "", 40, 0.45)
	for i in 5:   # the spider
		var a := TAU * i / 5.0 + 0.3
		_tube(k, "x_steel", [bb + Vector3(0, 0, ring_z), bb + Vector3(cos(a), sin(a), 0) * 0.072 + Vector3(0, 0, ring_z)], 0.0055, DULL, "", 5)
	var crank := Vector3(cos(-0.9), sin(-0.9), 0) * 0.165
	for sz: float in [-1.0, 1.0]:
		var c := crank * sz
		var z := sz * 0.075
		_tube(k, "x_steel", [bb + Vector3(0, 0, z), bb + c + Vector3(0, 0, z)], 0.009, CHROME, "", 6)
		var p := bb + c + Vector3(0, 0, sz * 0.13)
		FK.chunk(_s(k, "x_plastic"), p, Vector3(0.09, 0.022, 0.095), 0.006, RUBBER, Basis(), 0.7)
		FK.chunk(_s(k, "x_steel"), p, Vector3(0.096, 0.012, 0.1), 0.003, DULL, Basis(), 0.7)
	var cog := 0.042
	_axle_turn(k, "x_steel", rear, [[0.015, ring_z - 0.003, DARK], [cog, ring_z - 0.003], [cog + 0.003, ring_z], [cog, ring_z + 0.003], [0.015, ring_z + 0.003]], "", 24)
	var chain := []
	for i in 13:   # round the front of the chainring, back along the bottom, round the cog, forward along the top
		var a := PI * 0.5 - PI * i / 12.0
		chain.append(bb + Vector3(cos(a), sin(a), 0) * 0.103 + Vector3(0, 0, ring_z))
	for i in 9:
		var a := -PI * 0.5 - PI * i / 8.0
		chain.append(rear + Vector3(cos(a), sin(a), 0) * (cog + 0.004) + Vector3(0, 0, ring_z))
	chain.append(chain[0])
	_tube(k, "x_steel", chain, 0.0042, DARK, "", 4, true)
	# seat post and saddle
	var post_top := seat + (seat - bb).normalized() * 0.15
	_tube(k, "x_steel", [seat - (seat - bb).normalized() * 0.02, post_top], 0.013, CHROME, "", 10)
	var sad := post_top + Vector3(0.01, 0.03, 0)
	TS._loft(_s(k, "x_leather"), [[sad + Vector3(-0.13, 0.008, 0), 0.07, 0.022], [sad + Vector3(-0.09, 0.012, 0), 0.085, 0.03], [sad + Vector3(-0.02, 0.008, 0), 0.07, 0.026],
			[sad + Vector3(0.06, 0.0, 0), 0.035, 0.022], [sad + Vector3(0.12, -0.004, 0), 0.022, 0.018], [sad + Vector3(0.145, -0.008, 0), 0.012, 0.012]], Vector3.BACK, SADDLE, 1.6, 3, 16)
	for sz: float in [-1.0, 1.0]:   # the springs under it
		MS._turn(_s(k, "x_steel"), Transform3D(Basis(), sad + Vector3(-0.1, -0.06, sz * 0.045)), [[0.0, 0.0, CHROME], [0.013, 0.0], [0.016, 0.01], [0.013, 0.02], [0.016, 0.03], [0.013, 0.04], [0.016, 0.05], [0.0, 0.05]], 10)
	_tube(k, "x_steel", [sad + Vector3(-0.1, -0.06, -0.05), sad + Vector3(-0.1, -0.06, 0.05)], 0.005, CHROME, "", 5)
	_tube(k, "x_steel", [post_top + Vector3(0, -0.01, 0), sad + Vector3(-0.1, -0.06, 0)], 0.008, CHROME, "", 6)
	# a red reflector on the seat stays, a kickstand down on the left
	FK.chunk(_s(k, "x_plastic"), seat + Vector3(-0.07, -0.1, 0), Vector3(0.012, 0.05, 0.035), 0.005, Color(0.7, 0.04, 0.03, 0.9), Basis(), 0.8)
	_tube(k, "x_steel", [bb + Vector3(-0.17, 0.0, -0.05), bb + Vector3(-0.22, -0.14, -0.13), Vector3(-0.28, 0.006, -0.2)], 0.008, DULL, "", 6)
	FK.chunk(_s(k, "x_plastic"), Vector3(-0.285, 0.006, -0.205), Vector3(0.04, 0.012, 0.03), 0.004, RUBBER, Basis(), 0.81)
	# a mudguard over the back wheel (the front one turns with the bars)
	var arc0 := []
	for i in 13:
		var a := lerpf(0.15, PI - 0.35, i / 12.0)
		arc0.append(rear + Vector3(cos(a), sin(a), 0) * (R + 0.025))
	FK.sweep(_s(k, en), arc0, arc0.map(func(_p) -> Vector2: return Vector2(0.03, 0.004)), CREAM, 6, 0.9, Vector3.BACK)
	_wheel(k, Transform3D(Basis(), rear), R, "")
	# The steering, a part of its own turned on the head tube's line: fork, front wheel, mudguard, stem, bars, grips, bell.
	var sx := Transform3D(Basis(steer_up.cross(Vector3.BACK).normalized(), steer_up, Vector3.BACK), ht_bot)
	if sx.basis.determinant() < 0.0:
		sx.basis.x = -sx.basis.x
	k["@Steer"] = sx
	FK.place(k, sx.affine_inverse(), func(kk: Dictionary) -> void:
		var crown := ht_bot - steer_up * 0.035
		FK.chunk(_s(kk, en), crown, Vector3(0.05, 0.028, 0.13), 0.01, FRAME, Basis(Vector3.BACK, -0.26), 0.3)
		for sz: float in [-1.0, 1.0]:
			_tube(kk, en, [crown + Vector3(0, 0, sz * 0.05), crown - steer_up * 0.2 + Vector3(0, 0, sz * 0.055), front + Vector3(-0.01, 0.06, sz * 0.055), front + Vector3(0, 0, sz * 0.055)], 0.011, FRAME)
			TS._rivet(_s(kk, "x_steel"), front + Vector3(0, 0, sz * 0.062), Vector3(0, 0, sz), 0.01, DULL)
		_wheel(kk, Transform3D(Basis(), front), R, "")
		var arc := []
		for i in 13:
			var a := lerpf(-0.35, PI * 0.62, i / 12.0)
			arc.append(front + Vector3(cos(a), sin(a), 0) * (R + 0.025))
		FK.sweep(_s(kk, en), arc, arc.map(func(_p) -> Vector2: return Vector2(0.03, 0.004)), CREAM, 6, 0.91, Vector3.BACK)
		var top := ht_top + steer_up * 0.07
		_tube(kk, "x_steel", [ht_top - steer_up * 0.01, top], 0.014, CHROME, "", 10)
		_tube(kk, "x_steel", [top, top + Vector3(0.07, 0.01, 0)], 0.012, CHROME, "", 8)
		var bar := top + Vector3(0.07, 0.01, 0)
		var pts := []
		for i in 9:   # swept back to the rider, as a town bike's
			var z := lerpf(-0.29, 0.29, i / 8.0)
			pts.append(bar + Vector3(-0.17 * pow(absf(z) / 0.29, 1.6), 0.03 * pow(absf(z) / 0.29, 2.0), z))
		_tube(kk, "x_steel", pts, 0.011, CHROME, "", 8)
		for sz: float in [-1.0, 1.0]:
			var e := bar + Vector3(-0.17, 0.03, sz * 0.29)
			_tube(kk, "x_plastic", [e + Vector3(0, 0, -sz * 0.115), e + Vector3(0, 0, sz * 0.012)], 0.0165, Color(0.4, 0.26, 0.15, 0.3), "", 10)
			_tube(kk, "x_steel", [e + Vector3(0.03, -0.005, -sz * 0.12), e + Vector3(0.11, -0.03, -sz * 0.09)], 0.005, DULL, "", 5)   # (a brake lever)
		var bell := bar + Vector3(-0.05, 0.012, -0.12)
		MS._turn(_s(kk, "x_steel"), Transform3D(Basis(), bell), [[0.0, 0.0, CHROME], [0.03, 0.002], [0.031, 0.012], [0.024, 0.026], [0.012, 0.032], [0.0, 0.034]], 18, 0.8)
		TS._rivet(_s(kk, "x_steel"), bell + Vector3(0, 0.034, 0), Vector3.UP, 0.006, DULL)
		_tube(kk, "x_steel", [bell + Vector3(0.0, 0.006, 0.02), bell + Vector3(0.0, 0.006, 0.05)], 0.004, DULL, "", 5)
	, "Steer")


# ---------------------------------------------------------------- the tricycle

static func _tricycle(k: Dictionary) -> void:
	var Rf := 0.205
	var Rr := 0.13
	var front := Vector3(0.27, Rf, 0)
	var head_bot := Vector3(0.245, 0.43, 0)
	var head_top := Vector3(0.21, 0.56, 0)
	var steer_up := (head_top - head_bot).normalized()
	var en := "x_enamel"
	# the frame: one bent tube from the head down and back to the rear axle, the axle between the back wheels, a step
	var back := Vector3(-0.29, Rr + 0.03, 0)
	_tube(k, en, [head_top + Vector3(-0.01, -0.03, 0), head_bot + Vector3(-0.06, 0.0, 0), Vector3(0.02, 0.33, 0), Vector3(-0.16, 0.25, 0), back], 0.021, TRIKE)
	_tube(k, en, [head_bot - steer_up * 0.01, head_top + steer_up * 0.012], 0.024, TRIKE)
	_tube(k, en, [Vector3(-0.29, Rr, -0.235), Vector3(-0.29, Rr, 0.235)], 0.016, TRIKE)
	FK.chunk(_s(k, en), back + Vector3(0, -0.01, 0), Vector3(0.07, 0.05, 0.1), 0.015, TRIKE, Basis(), 0.3)
	FK.chunk(_s(k, "x_steel"), Vector3(-0.35, Rr + 0.035, 0), Vector3(0.12, 0.012, 0.34), 0.004, CHROME, Basis(), 0.4)
	for i in 5:   # (rubber treads on the step)
		FK.chunk(_s(k, "x_plastic"), Vector3(-0.395 + i * 0.022, Rr + 0.043, 0), Vector3(0.01, 0.006, 0.3), 0.002, RUBBER, Basis(), 0.41)
	_tube(k, en, [Vector3(-0.29, Rr + 0.03, -0.12), Vector3(-0.41, Rr + 0.035, -0.16)], 0.008, TRIKE, "", 6)
	_tube(k, en, [Vector3(-0.29, Rr + 0.03, 0.12), Vector3(-0.41, Rr + 0.035, 0.16)], 0.008, TRIKE, "", 6)
	for sz: float in [-1.0, 1.0]:
		_wheel(k, Transform3D(Basis(), Vector3(-0.29, Rr, sz * 0.255)), Rr, "", 12, 0.02, CHROME)
		TS._rivet(_s(k, "x_steel"), Vector3(-0.29, Rr, sz * 0.31), Vector3(0, 0, sz), 0.024, CHROME)
	# the seat: a moulded saddle on a short post
	var sp := Vector3(-0.08, 0.27, 0)
	_tube(k, "x_steel", [sp, sp + Vector3(-0.02, 0.17, 0)], 0.012, CHROME, "", 8)
	var sad := sp + Vector3(-0.03, 0.2, 0)
	TS._loft(_s(k, "x_plastic"), [[sad + Vector3(-0.09, 0.012, 0), 0.075, 0.025], [sad + Vector3(-0.05, 0.014, 0), 0.09, 0.03], [sad + Vector3(0.02, 0.006, 0), 0.06, 0.026],
			[sad + Vector3(0.08, 0.0, 0), 0.03, 0.02], [sad + Vector3(0.11, -0.004, 0), 0.016, 0.014]], Vector3.BACK, Color(0.12, 0.12, 0.13, 0.55), 1.6, 3, 16)
	# the steering: fork, bars and grips with streamers, the horn
	var top := head_top + steer_up * 0.05
	var bar := top + Vector3(-0.02, 0.07, 0)
	FK.chunk(_s(k, en), head_bot - steer_up * 0.03, Vector3(0.06, 0.035, 0.14), 0.012, TRIKE, Basis(Vector3.BACK, 0.25), 0.33)
	for sz: float in [-1.0, 1.0]:
		_tube(k, en, [head_bot - steer_up * 0.03 + Vector3(0, 0, sz * 0.055), front + Vector3(-0.02, 0.05, sz * 0.06), front + Vector3(0, 0, sz * 0.06)], 0.012, TRIKE)
	_tube(k, "x_steel", [head_top - steer_up * 0.01, top, bar], 0.014, CHROME, "", 10)
	var pts := []
	for i in 9:
		var z := lerpf(-0.22, 0.22, i / 8.0)
		pts.append(bar + Vector3(-0.1 * pow(absf(z) / 0.22, 2.0), 0.04 * pow(absf(z) / 0.22, 2.0), z))
	_tube(k, "x_steel", pts, 0.0115, CHROME, "", 8)
	var tails := [Color(0.86, 0.12, 0.1, 0.4), Color(0.95, 0.95, 0.92, 0.4), Color(0.1, 0.3, 0.78, 0.4), Color(0.98, 0.78, 0.1, 0.4)]
	for sz: float in [-1.0, 1.0]:
		var e := bar + Vector3(-0.1, 0.04, sz * 0.22)
		_tube(k, "x_plastic", [e + Vector3(0, 0, -sz * 0.08), e + Vector3(0, 0, sz * 0.014)], 0.0175, Color(0.95, 0.95, 0.93, 0.5), "", 10)
		MS._turn(_s(k, "x_plastic"), Transform3D(MS._to(Vector3(0, 0, sz)), e + Vector3(0, 0, sz * 0.012)), [[0.0, 0.0, Color(0.95, 0.95, 0.93, 0.5)], [0.022, 0.0], [0.022, 0.006], [0.0, 0.009]], 12)
		for i in 4:   # streamers out of the grip's end, hanging down and back
			var o := e + Vector3(0, 0, sz * 0.02)
			var f := (i - 1.5) * 0.008
			var a := [o + Vector3(f, 0, 0), o + Vector3(-0.03 + f, -0.07, sz * (0.03 + 0.005 * i)), o + Vector3(-0.07 + f * 2.0, -0.15, sz * (0.04 + 0.008 * i)), o + Vector3(-0.08 + f * 3.0, -0.2 - 0.01 * i, sz * (0.04 + 0.012 * i))]
			FK.sweep(_s(k, "x_cloth"), a, [Vector2(0.006, 0.0008), Vector2(0.006, 0.0008), Vector2(0.006, 0.0008), Vector2(0.005, 0.0008)], tails[i], 4, 0.5 + i * 0.1, Vector3(1, 0, 0), false)
	# the horn on the bars' middle: a chrome trumpet, its black bulb a part of its own (E squeezes it)
	var hz := Vector3(0, 0, -0.07)
	MS._turn(_s(k, "x_steel"), Transform3D(MS._to(Vector3(1, 0.15, 0)), bar + hz + Vector3(0.005, 0.0, 0)), [[0.0, 0.0, CHROME], [0.009, 0.0], [0.009, 0.04], [0.016, 0.06], [0.03, 0.075], [0.028, 0.077], [0.0, 0.07]], 14, 0.7)
	_tube(k, "x_steel", [bar + hz + Vector3(0, -0.012, 0), bar + hz + Vector3(0, 0.0, 0)], 0.01, CHROME, "", 8)
	k["@Bulb"] = bar + hz + Vector3(-0.035, 0.005, 0)
	FK.egg(_s(k, "x_plastic", "Bulb"), Vector3(0.03, 0.026, 0.026), Color(0.07, 0.07, 0.07, 0.35), 8, 12, 0.72)
	# the front wheel with the pedals on its axle (E turns them together)
	k["@Front"] = front
	FK.place(k, Transform3D(), func(kk: Dictionary) -> void:
		_wheel(kk, Transform3D(), Rf, "", 16, 0.026, CHROME)
		MS._turn(_s(kk, en), Transform3D(MS._to(Vector3.BACK), Vector3(0, 0, -0.012)), [[0.0, -0.001, TRIKE], [0.06, -0.001], [0.07, 0.006], [0.07, 0.018], [0.06, 0.025], [0.0, 0.025]], 24, 0.35)
		_axle_turn(kk, "x_steel", Vector3.ZERO, [[0.0, -0.11, DULL], [0.01, -0.11], [0.01, 0.11], [0.0, 0.11]], "", 10)
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(cos(0.6), sin(0.6), 0) * 0.085 * sz
			_tube(kk, "x_steel", [Vector3(0, 0, sz * 0.095), c + Vector3(0, 0, sz * 0.095)], 0.009, CHROME, "", 6)
			var p := c + Vector3(0, 0, sz * 0.14)
			FK.chunk(_s(kk, "x_plastic"), p, Vector3(0.06, 0.024, 0.075), 0.007, Color(0.95, 0.95, 0.93, 0.5), Basis(), 0.74)
			FK.chunk(_s(kk, "x_plastic"), p + Vector3(0, 0.0, 0), Vector3(0.064, 0.014, 0.08), 0.004, TRIKE, Basis(), 0.75)
	, "Front")
