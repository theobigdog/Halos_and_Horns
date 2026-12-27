# The shapes of town_props.gd. build(id, k) fills k: buckets as fine_kit.gd's and finish_street.gd's (":Part" for what moves, "@Part"
# where it goes, "!Part" hidden till E, "~Name" a spare mesh, "fire" cards for flame_fx.gd). Metres, front to +z.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FS = preload("res://scripts/finish_street.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")

const STEEL := Color(0.8, 0.785, 0.77)      # brushed stainless
const BRIGHT := Color(0.9, 0.91, 0.93)      # polished
const SOOT := Color(0.085, 0.08, 0.078)
const RUBBER := Color(0.06, 0.06, 0.065, 0.0)


static func build(id: String, k: Dictionary) -> void:
	match id:
		"town_grill": _grill(k)
		"town_bin": _park_bin(k)
		"beehive_hanging": _hive(k)
		"trash_can": _garbage_can(k)


static func _a(c: Color, al: float) -> Color:
	c.a = al
	return c


# A strip along the profile (z, y), from x0 to x1, one smooth face, seen from the side that `out` (z, y) points to.
static func _ribbon(st: SurfaceTool, prof: Array, x0: float, x1: float, col: Color, out: Callable, seed := 0.2) -> void:
	FK.grp(st, seed)
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		var n: Vector2 = out.call((a + b) * 0.5)
		FK.quad(st, [Vector3(x0, a.y, a.x), col, Vector2(x0, a.y)], [Vector3(x1, a.y, a.x), col, Vector2(x1, a.y)], [Vector3(x1, b.y, b.x), col, Vector2(x1, b.y)], [Vector3(x0, b.y, b.x), col, Vector2(x0, b.y)], Vector3(0, n.y, n.x))


# A flat plate standing across x: the outline (z, y) filled from `mid`, facing sg along x.
static func _plate(st: SurfaceTool, prof: Array, mid: Vector2, x: float, sg: float, col: Color, seed := 0.2) -> void:
	FK.grp(st, seed)
	for i in prof.size():
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[(i + 1) % prof.size()]
		FK.tri(st, [Vector3(x, mid.y, mid.x), col, mid], [Vector3(x, a.y, a.x), col, a], [Vector3(x, b.y, b.x), col, b], Vector3(sg, 0, 0))


# A bent sheet closed on itself: the outline (z, y), run along x and shut at both ends. Its corners are crisp.
static func _bar(st: SurfaceTool, prof: Array, x0: float, x1: float, col: Color, seed := 0.2) -> void:
	var mid := Vector2.ZERO
	for p: Vector2 in prof:
		mid += p / prof.size()
	for i in prof.size():
		_ribbon(st, [prof[i], prof[(i + 1) % prof.size()]], x0, x1, col, func(m: Vector2) -> Vector2:
			var d: Vector2 = (prof[(i + 1) % prof.size()] as Vector2) - prof[i]
			var n := Vector2(d.y, -d.x)
			return n if n.dot(m - mid) > 0.0 else -n, seed)
	_plate(st, prof, mid, x0, -1.0, col, seed)
	_plate(st, prof, mid, x1, 1.0, col, seed)


# A sheet-metal box with its edges broken by a chamfer of r: 44 triangles, uv in metres.
static func _box(st: SurfaceTool, c: Vector3, size: Vector3, r: float, col: Color) -> void:
	var h := size * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.9)
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		for sg: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = sg
			var q := []
			for e: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var p := Vector3.ZERO
				p[ax] = h[ax] * sg
				p[u] = (h[u] - r) * float(e[0])
				p[v] = (h[v] - r) * float(e[1])
				q.append([c + p, col, Vector2(p.x + p.z, p.y) if ax != 1 else Vector2(p.x, p.z)])
			FK.grp(st, 0.2)
			FK.quad(st, q[0], q[1], q[2], q[3], n)
			for sh: float in [-1.0, 1.0]:   # (the edge between this face and the next one round)
				var m := n
				m[u] = sh
				var k := []
				for e: Array in [[0, -1.0], [0, 1.0], [1, 1.0], [1, -1.0]]:
					var p := Vector3.ZERO
					p[ax] = (h[ax] - (r if e[0] == 1 else 0.0)) * sg
					p[u] = (h[u] - (r if e[0] == 0 else 0.0)) * sh
					p[v] = (h[v] - r) * float(e[1])
					k.append([c + p, col, Vector2(p.x + p.z, p.y)])
				FK.grp(st, 0.2)
				FK.quad(st, k[0], k[1], k[2], k[3], m)
	for i in 8:
		var s := Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)
		var t := []
		for ax in 3:
			var p := (h - Vector3.ONE * r) * s
			p[ax] = h[ax] * s[ax]
			t.append([c + p, col, Vector2(p.x, p.y)])
		FK.grp(st, 0.2)
		FK.tri(st, t[0], t[1], t[2], s)


# A bent round bar from a to b standing `off` out along `out`: two elbows, a straight run, a collar at each joint, a foot on each end.
static func _handle(st: SurfaceTool, a: Vector3, b: Vector3, out: Vector3, off: float, r: float, collars := true, n := 8) -> void:
	var d := (b - a).normalized()
	var bend := minf(off, a.distance_to(b) * 0.25)
	var pts := [a]
	for i in 5:
		var t := PI * 0.5 * i / 4.0
		pts.append(a + out * (off - bend + bend * sin(t)) + d * bend * (1.0 - cos(t)))
	for i in 5:
		var t := PI * 0.5 * (1.0 - i / 4.0)
		pts.append(b + out * (off - bend + bend * sin(t)) - d * bend * (1.0 - cos(t)))
	pts.append(b)
	var rad := []
	for i in pts.size():
		rad.append(r)
	FK.sweep(st, pts, rad, _a(BRIGHT, 0.9), n, 0.3, d, false)
	for e: Array in [[a, 1.0], [b, -1.0]]:
		var foot: Vector3 = e[0]
		FK.sweep(st, [foot - out * 0.001, foot + out * 0.004, foot + out * 0.007], [r * 1.75, r * 1.7, r * 1.15], _a(BRIGHT, 0.7), n + 2, 0.1, d)
		if collars:
			var c: Vector3 = foot + out * off + d * float(e[1]) * (bend + r * 0.9)
			FK.sweep(st, [c - d * r * 0.7, c - d * r * 0.35, c + d * r * 0.35, c + d * r * 0.7], [r * 1.02, r * 1.2, r * 1.2, r * 1.02], _a(BRIGHT, 0.7), n, 0.5, out, false)


# ---------------------------------------------------------------- the gas grill
const LID_PIVOT := Vector3(0, 1.0, -0.2)

static func _grill(k: Dictionary) -> void:
	var st := FK.s(k, "x_steel")
	var hw := 0.375
	var flat := _a(STEEL.lightened(0.15), 0.22)
	var back := -0.28
	# the cabinet: two sides, a back and a floor in one, its front a frame with two doors in it
	_box(st, Vector3(0, 0.41, -0.015), Vector3(hw * 2.0, 0.56, 0.51), 0.005, _a(STEEL.darkened(0.02), 0.22))
	var fz := 0.24
	for x: float in [-1.0, 1.0]:
		_box(st, Vector3(x * (hw - 0.02), 0.41, fz + 0.011), Vector3(0.042, 0.56, 0.024), 0.003, flat)
	for e: Array in [[0.669, 0.042], [0.152, 0.044]]:
		_box(st, Vector3(0, e[0], fz + 0.0108), Vector3(hw * 2.0 - 0.0828, e[1], 0.0232), 0.003, flat)
	var gap := FK.s(k, "x_ware_rubber")
	_box(gap, Vector3(0, 0.411, fz + 0.002), Vector3(hw * 2.0 - 0.07, 0.49, 0.03), 0.001, _a(SOOT, 1.0))   # (the dark in the gaps round the doors)
	for x: float in [-1.0, 1.0]:
		_box(st, Vector3(x * 0.1665, 0.411, fz + 0.0115), Vector3(0.3275, 0.466, 0.024), 0.004, flat)
		_handle(FK.s(k, "x_steel"), Vector3(x * 0.036, 0.345, fz + 0.023), Vector3(x * 0.036, 0.49, fz + 0.023), Vector3.BACK, 0.034, 0.0075)
		for y: float in [0.24, 0.58]:   # (the doors' hinge knuckles)
			FK.sweep(st, [Vector3(x * 0.3335, y - 0.018, fz + 0.026), Vector3(x * 0.3335, y + 0.018, fz + 0.026)], [0.0045, 0.0045], _a(STEEL, 0.3), 6, 0.2)
	# pressed louvres in its sides, six up and six down, and the screws that hold it together
	for sg: float in [-1.0, 1.0]:
		for y: float in [0.23, 0.265, 0.55, 0.585]:
			for z: float in [-0.13, -0.03, 0.07]:
				_louvre(k, Transform3D(Basis(Vector3.UP, sg * PI * 0.5), Vector3(sg * hw, y, z)))
		for p: Vector2 in [Vector2(-0.24, 0.16), Vector2(0.21, 0.16), Vector2(-0.24, 0.665), Vector2(0.21, 0.665), Vector2(-0.24, 0.76), Vector2(0.2, 0.76)]:
			FK.into(FK.s(k, "x_steel"), Transform3D(Basis(Vector3.BACK, -sg * PI * 0.5), Vector3(sg * (hw if p.y < 0.7 else 0.38), p.y, p.x)), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.0065, -0.001, _a(BRIGHT, 0.5)], [0.006, 0.0022], [0.0, 0.0036]], 8, 0.4))
	# the grease tray's slot, dark, and the tray's front in it
	_box(gap, Vector3(0, 0.713, -0.02), Vector3(0.72, 0.06, 0.48), 0.002, _a(SOOT, 1.0))
	_box(st, Vector3(0, 0.7175, 0.235), Vector3(0.7, 0.034, 0.05), 0.004, _a(STEEL.darkened(0.06), 0.22))
	# the firebox: outer sides and back, a rim turned in all round, the sooty inside
	var y0 := 0.742
	var rim := 0.935
	for sg: float in [-1.0, 1.0]:
		_box(st, Vector3(sg * 0.371, (y0 + rim) * 0.5, -0.015), Vector3(0.018, rim - y0, 0.53), 0.003, flat)
	_box(st, Vector3(0, (y0 + 0.985) * 0.5, back + 0.009), Vector3(0.724, 0.985 - y0, 0.018), 0.003, flat)
	_box(st, Vector3(0, y0 + 0.008, -0.015), Vector3(0.724, 0.016, 0.51), 0.003, flat)
	var iron := _a(SOOT, 1.0)
	for sg: float in [-1.0, 1.0]:
		_plate(gap, [Vector2(-0.262, y0 + 0.017), Vector2(0.238, y0 + 0.017), Vector2(0.238, rim - 0.004), Vector2(-0.262, rim - 0.004)], Vector2(-0.01, 0.84), sg * 0.361, -sg, iron)
	_ribbon(gap, [Vector2(-0.261, rim + 0.03), Vector2(-0.261, y0 + 0.017)], -0.361, 0.361, iron, func(_m): return Vector2(1, 0))
	_ribbon(gap, [Vector2(-0.261, y0 + 0.017), Vector2(0.238, y0 + 0.017)], -0.361, 0.361, iron, func(_m): return Vector2(0, 1))
	_ribbon(gap, [Vector2(0.238, y0 + 0.017), Vector2(0.238, rim - 0.005)], -0.361, 0.361, iron, func(_m): return Vector2(-1, 0))
	for sg: float in [-1.0, 1.0]:   # (the sides rise to the back, as the lid's edge does)
		_bar(st, [Vector2(-0.262, 0.925), Vector2(0.235, 0.925), Vector2(0.235, 0.9425), Vector2(-0.262, 0.992)], minf(sg * 0.3625, sg * 0.3785), maxf(sg * 0.3625, sg * 0.3785), flat)
	for i in 4:   # the burners' covers, bent like little roofs
		var x := -0.27 + 0.18 * i
		var hot := _a(Color(0.2, 0.17, 0.15), 1.0)
		for sg: float in [-1.0, 1.0]:
			FK.grp(gap, 0.3)
			FK.quad(gap, [Vector3(x, 0.875, -0.22), hot, Vector2(0, 0)], [Vector3(x, 0.875, 0.2), hot, Vector2(0.4, 0)], [Vector3(x + sg * 0.05, 0.835, 0.2), hot, Vector2(0.4, 0.06)], [Vector3(x + sg * 0.05, 0.835, -0.22), hot, Vector2(0, 0.06)], Vector3(sg * 0.6, 0.8, 0))
	# the grates: three of them, round bars front to back in a frame
	var bars := _a(Color(0.34, 0.33, 0.32), 1.0)
	for g in 3:
		var cx := -0.238 + 0.238 * g
		for i in 9:
			var x := cx - 0.104 + 0.026 * i
			FK.sweep(gap, [Vector3(x, 0.92, -0.247), Vector3(x, 0.92, 0.224)], [0.0042, 0.0042], bars, 5, 0.1 * i, Vector3.RIGHT, false)
		for z: float in [-0.247, 0.224]:
			FK.sweep(gap, [Vector3(cx - 0.111, 0.919, z), Vector3(cx + 0.111, 0.919, z)], [0.0052, 0.0052], bars, 6, 0.4, Vector3.UP)
	for i in 5:   # the warming rack behind, over them
		var z := -0.235 + 0.026 * i
		FK.sweep(gap, [Vector3(-0.358, 1.045, z), Vector3(0.358, 1.045, z)], [0.003, 0.003], _a(Color(0.62, 0.61, 0.59), 1.0), 5, 0.2, Vector3.UP, false)
	for sg: float in [-1.0, 1.0]:
		FK.sweep(gap, [Vector3(sg * 0.34, 0.93, -0.25), Vector3(sg * 0.34, 1.045, -0.25), Vector3(sg * 0.34, 1.045, -0.12)], [0.004, 0.004, 0.004], bars, 6, 0.6)
	_control_panel(k)
	for sg: float in [-1.0, 1.0]:
		_side_shelf(k, sg)
	_spit(k)
	for x: float in [-0.31, 0.31]:
		for z: float in [-0.2, 0.18]:
			_caster(k, Vector3(x, 0, z), 0.5 if x * z > 0.0 else -0.35, z > 0.0)
	FK.place(k, Transform3D(Basis(), -LID_PIVOT), _grill_lid, "Lid")
	k["@Lid"] = LID_PIVOT
	# the fire: tongues of every height all over the grates, tallest in the middle
	var fs := FlameFX.begin()
	for i in 22:
		var x := -0.3 + 0.6 * fmod(0.13 + i * 0.618034, 1.0)
		var z := lerpf(-0.17, 0.15, fmod(0.4 + i * 0.7549, 1.0))
		var mid := 1.0 - absf(x) / 0.36
		var h := lerpf(0.3, 0.78, mid * fmod(0.55 + i * 0.4142, 1.0) + 0.12)
		FlameFX.add(fs, Vector3(x, -0.02, z), h, h * 0.15 + 0.012, {"seed": 0.31 + 0.137 * i, "wild": 1.0, "embers": 0.9 if i % 4 == 0 else 0.0, "bright": 0.6, "cards": 1})
	k["fire"] = fs
	k["@Fire"] = Vector3(0, 0.905, -0.01)
	k["!Fire"] = true


static func _louvre(k: Dictionary, xf: Transform3D) -> void:   # (a slit with its upper lip pushed out: facing +z)
	FK.into(FK.s(k, "x_steel"), xf, func(t: SurfaceTool) -> void:
		FK.sheet(t, 2, 8, func(i: int, j: int) -> Array:
			var u := 1.0 - j / 4.0
			var w := i / 2.0
			var out := 0.0105 * sqrt(maxf(1.0 - u * u, 0.0)) * sin(w * PI * 0.5)
			return [Vector3(u * 0.034, 0.011 - 0.021 * w, out + 0.0002), _a(STEEL.lightened(0.25 * w), 0.3), Vector2(u * 0.03, w * 0.02)], false, 0.3))
	FK.into(FK.s(k, "x_ware_rubber"), xf, func(t: SurfaceTool) -> void:
		FK.grp(t, 0.1)
		for j in 8:
			var u0 := j / 4.0 - 1.0
			var u1 := (j + 1) / 4.0 - 1.0
			FK.tri(t, [Vector3(0, -0.0102, 0.0003), _a(SOOT, 1.0), Vector2.ZERO], [Vector3(u0 * 0.034, -0.0102, 0.0102 * sqrt(1.0 - u0 * u0) + 0.0002), _a(SOOT, 1.0), Vector2.ZERO], [Vector3(u1 * 0.034, -0.0102, 0.0102 * sqrt(1.0 - u1 * u1) + 0.0002), _a(SOOT, 1.0), Vector2.ZERO], Vector3.DOWN))


# The panel the knobs are on: it leans out toward the cook under a rolled bullnose with a row of vents in it.
static func _control_panel(k: Dictionary) -> void:
	var st := FK.s(k, "x_steel")
	var hw := 0.38
	var flat := _a(STEEL.lightened(0.15), 0.22)
	var prof := [Vector2(0.236, 0.742), Vector2(0.318, 0.742), Vector2(0.325, 0.752), Vector2(0.292, 0.888)]
	for i in 7:   # the bullnose, over and back to the firebox
		var t := lerpf(-0.24, PI * 0.5, i / 6.0)
		prof.append(Vector2(0.272 + 0.024 * cos(t), 0.911 + 0.024 * sin(t)))
	prof.append(Vector2(0.236, 0.935))
	var out := func(m: Vector2) -> Vector2: return m - Vector2(0.24, 0.84)
	_ribbon(st, prof.slice(0, 2), -hw, hw, _a(STEEL.darkened(0.1), 0.22), func(_m): return Vector2(0, -1))
	_ribbon(st, prof.slice(1, 3), -hw, hw, _a(STEEL, 0.2), out)
	_ribbon(st, prof.slice(2, 4), -hw, hw, flat, out)
	_ribbon(st, prof.slice(3), -hw, hw, _a(STEEL, 0.7), out)
	for sg: float in [-1.0, 1.0]:
		_plate(st, prof, Vector2(0.27, 0.84), sg * hw, sg, flat)
	var lean := atan2(0.033, 0.136)
	var face := func(x: float, up: float) -> Transform3D:   # (on the panel's face, `up` from its lower edge, z out of it)
		return Transform3D(Basis(Vector3.RIGHT, -lean), Vector3(x, 0.752, 0.325) + Vector3(0, cos(lean), -sin(lean)) * up)
	for i in 7:
		var x := -0.27 + 0.09 * i
		FK.into(FK.s(k, "x_ware_rubber"), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(x, 0.905, 0.2946)), func(t: SurfaceTool) -> void:
			FK.chunk(t, Vector3.ZERO, Vector3(0.058, 0.0075, 0.004), 0.0035, _a(SOOT, 1.0), Basis(), 0.2, 2))
	for e: Array in [[-0.255, 1.0], [-0.06, 1.0], [0.035, 0.76], [0.13, 1.0], [0.285, 1.0]]:
		FK.into(FK.s(k, "x_steel"), (face.call(e[0], 0.066) as Transform3D) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), _knob.bind(float(e[1])))
		FK.into(FK.s(k, "x_enamel"), (face.call(e[0], 0.066) as Transform3D) * Transform3D(Basis(), Vector3(0, 0.0125 * float(e[1]), 0.0442 * float(e[1]))), func(t: SurfaceTool) -> void:
			FK.chunk(t, Vector3.ZERO, Vector3(0.0032, 0.013, 0.0022) * float(e[1]), 0.0008, _a(Color(0.72, 0.05, 0.05), 1.0), Basis(), 0.1, 1))
	FK.into(FK.s(k, "x_steel"), (face.call(-0.335, 0.05) as Transform3D) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(t: SurfaceTool) -> void:   # the igniter's button
		FK.turn(t, [[0.0115, 0.0, _a(BRIGHT, 0.6)], [0.0115, 0.003], [0.008, 0.0045], [0.0076, 0.0025], [0.0072, 0.0025], [0.007, 0.007], [0.0, 0.008]], 14, 0.2))
	# the maker's badge: ours, a red plate with a halo hung on a pair of horns
	var badge: Transform3D = face.call(-0.158, 0.066)
	FK.into(FK.s(k, "x_steel"), badge, func(t: SurfaceTool) -> void: FK.chunk(t, Vector3(0, 0, 0.002), Vector3(0.088, 0.034, 0.006), 0.0165, _a(BRIGHT, 0.7), Basis(), 0.2, 2))
	FK.into(FK.s(k, "x_enamel"), badge, func(t: SurfaceTool) -> void: FK.chunk(t, Vector3(0, 0, 0.0035), Vector3(0.081, 0.027, 0.006), 0.013, _a(Color(0.62, 0.045, 0.05), 1.0), Basis(), 0.2, 2))
	FK.into(FK.s(k, "x_steel"), badge * Transform3D(Basis(), Vector3(0, 0, 0.0068)), func(t: SurfaceTool) -> void:
		var ring := []
		for i in 17:
			ring.append(Vector3(cos(TAU * i / 16.0) * 0.0095, 0.0055 + sin(TAU * i / 16.0) * 0.0033, 0))
		var thin := []
		thin.resize(17)
		thin.fill(0.0011)
		FK.sweep(t, ring, thin, _a(BRIGHT, 0.5), 5, 0.1, Vector3.BACK, false)
		for sg: float in [-1.0, 1.0]:
			FK.sweep(t, [Vector3(sg * 0.003, -0.0075, 0), Vector3(sg * 0.012, -0.0065, 0), Vector3(sg * 0.0185, -0.001, 0), Vector3(sg * 0.0195, 0.0065, 0)], [0.0014, 0.0022, 0.0015, 0.0003], _a(BRIGHT, 0.5), 6, 0.1, Vector3.BACK))


static func _knob(t: SurfaceTool, s: float) -> void:   # (standing on y = 0, up)
	FK.turn(t, [[0.036 * s, 0.0, _a(BRIGHT, 0.5)], [0.036 * s, 0.004 * s], [0.033 * s, 0.008 * s], [0.0275 * s, 0.009 * s, _a(BRIGHT.darkened(0.45), 0.4)], [0.0255 * s, 0.006 * s]], 20, 0.2)
	FK.turn(t, [[0.025 * s, 0.005 * s, _a(BRIGHT.darkened(0.08), 0.3)], [0.0252 * s, 0.029 * s]], 32, 0.3, func(_v: float, a: float) -> float: return 1.0 - 0.04 * (0.5 + 0.5 * cos(a * 16.0)))   # (gripped)
	FK.turn(t, [[0.0252 * s, 0.029 * s, _a(BRIGHT, 1.0), true], [0.0262 * s, 0.032 * s], [0.0245 * s, 0.0385 * s], [0.016 * s, 0.0425 * s], [0.0, 0.0437 * s]], 20, 0.4)


static func _side_shelf(k: Dictionary, sg: float) -> void:
	var st := FK.s(k, "x_steel")
	var x0 := 0.3815
	var x1 := 0.7
	var flat := _a(STEEL.lightened(0.15), 0.22)
	_box(st, Vector3(sg * (x0 + x1) * 0.5, 0.914, 0.0), Vector3(x1 - x0, 0.032, 0.46), 0.007, flat)
	for z: float in [-0.213, 0.213]:   # its skirts, cut away toward the end, a slot in each for tongs to hang in
		var fr := signf(z)
		var y := 0.8985
		var cut := [Vector2(x0, y), Vector2(x0, y - 0.075), Vector2(x0 + 0.1, y - 0.075), Vector2(x0 + 0.1, y - 0.048), Vector2(x0 + 0.128, y - 0.048), Vector2(x0 + 0.128, y - 0.075), Vector2(x0 + 0.185, y - 0.075),
				Vector2(x0 + 0.185, y - 0.048), Vector2(x0 + 0.213, y - 0.048), Vector2(x0 + 0.213, y - 0.069), Vector2(x1 - 0.02, y)]
		# (the plate in upright strips from one corner of the cut to the next, front, back and edges)
		var low := func(x: float, right: bool) -> float:
			for i in cut.size() - 1:
				var a: Vector2 = cut[i]
				var b: Vector2 = cut[i + 1]
				if absf(a.x - b.x) > 0.0001 and (x > a.x - 0.0001 and x < b.x - 0.0001 if right else x > a.x + 0.0001 and x < b.x + 0.0001):
					return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
			return y
		var xs := [x0, x0 + 0.1, x0 + 0.128, x0 + 0.185, x0 + 0.213, x1 - 0.02]
		for face: float in [-1.0, 1.0]:
			FK.grp(st, 0.3)
			var zz := z + face * 0.0012
			for i in xs.size() - 1:
				var a := Vector2(xs[i], low.call(xs[i], true))
				var b := Vector2(xs[i + 1], low.call(xs[i + 1], false))
				FK.quad(st, [Vector3(sg * a.x, y, zz), flat, Vector2(a.x, y)], [Vector3(sg * b.x, y, zz), flat, Vector2(b.x, y)], [Vector3(sg * b.x, b.y, zz), flat, b], [Vector3(sg * a.x, a.y, zz), flat, a], Vector3(0, 0, face))
		for i in range(1, cut.size() - 1):
			var a: Vector2 = cut[i]
			var b: Vector2 = cut[i + 1]
			var n := Vector2(b.y - a.y, a.x - b.x)
			FK.grp(st, 0.3)
			var edge := _a(STEEL, 0.3)
			FK.quad(st, [Vector3(sg * a.x, a.y, z - 0.0012), edge, a], [Vector3(sg * b.x, b.y, z - 0.0012), edge, b], [Vector3(sg * b.x, b.y, z + 0.0012), edge, b], [Vector3(sg * a.x, a.y, z + 0.0012), edge, a], Vector3(sg * n.x, n.y, 0))
		if fr > 0.0 and sg > 0.0:
			_tongs(k, Vector3(sg * (x0 + 0.2), y - 0.053, z))
	_handle(FK.s(k, "x_steel"), Vector3(sg * 0.699, 0.914, -0.19), Vector3(sg * 0.699, 0.914, 0.19), Vector3(sg, 0, 0), 0.04, 0.0105)   # the rail a towel hangs on


# A pair of tongs hung from a shelf's slot by a ring.
static func _tongs(k: Dictionary, at: Vector3) -> void:
	var st := FK.s(k, "x_steel")
	for sg: float in [-1.0, 1.0]:
		var pts := []
		var rad := []
		for i in 9:
			var t := i / 8.0
			pts.append(at + Vector3(sg * (0.004 + 0.019 * sin(t * PI * 0.72)), -0.012 - 0.29 * t, 0.014))
			rad.append(Vector2(0.0075 + 0.004 * smoothstep(0.75, 1.0, t), 0.0016))
		FK.sweep(st, pts, rad, _a(BRIGHT, 0.6), 6, 0.2, Vector3.BACK)
	var ring := []
	var thin := []
	for i in 13:
		ring.append(at + Vector3(0, 0.001 + 0.013 * cos(TAU * i / 12.0), 0.006 + 0.013 * sin(TAU * i / 12.0)))
		thin.append(0.0016)
	FK.sweep(st, ring, thin, _a(BRIGHT, 0.6), 5, 0.2, Vector3.RIGHT, false)


# The rotisserie: a rod across the fire, its motor on a bracket at one side with the lead wound up under it, a grip at the other.
static func _spit(k: Dictionary) -> void:
	var y := 0.99
	var z := -0.03
	var st := FK.s(k, "x_steel")
	FK.sweep(st, [Vector3(-0.43, y, z), Vector3(0.44, y, z)], [0.0055, 0.0055], _a(BRIGHT, 0.5), 8, 0.2, Vector3.UP, false)
	for x: float in [-0.12, 0.12]:   # (its two forks)
		FK.sweep(st, [Vector3(x - 0.012, y, z), Vector3(x + 0.012, y, z)], [0.011, 0.011], _a(BRIGHT, 0.4), 8, 0.2, Vector3.UP)
		for sg: float in [-1.0, 1.0]:
			FK.sweep(st, [Vector3(x, y, z), Vector3(x, y, z + sg * 0.028), Vector3(x - signf(x) * 0.075, y, z + sg * 0.033)], [0.003, 0.003, 0.0012], _a(BRIGHT, 0.4), 5, 0.2, Vector3.UP)
	FK.sweep(FK.s(k, "x_ware_rubber"), [Vector3(0.425, y, z), Vector3(0.43, y, z), Vector3(0.5, y, z), Vector3(0.505, y, z)], [0.013, 0.017, 0.0165, 0.013], RUBBER, 14, 0.3, Vector3.UP)
	var sheet := FK.s(k, "x_steel")
	_box(sheet, Vector3(-0.3835, 0.965, z), Vector3(0.003, 0.09, 0.075), 0.001, _a(STEEL, 0.8))
	_box(sheet, Vector3(-0.449, y + 0.012, z), Vector3(0.066, 0.115, 0.1), 0.016, _a(STEEL.darkened(0.1), 0.22))
	_box(FK.s(k, "x_ware_rubber"), Vector3(-0.412, y + 0.012, z), Vector3(0.012, 0.106, 0.092), 0.004, _a(SOOT, 0.0))
	FK.chunk(FK.s(k, "x_enamel"), Vector3(-0.462, y + 0.04, z + 0.0505), Vector3(0.017, 0.011, 0.006), 0.002, _a(Color(0.6, 0.05, 0.04), 1.0), Basis(), 0.1, 2)
	var lead := []
	for i in 41:   # wound round and round, then off to its plug
		var a := TAU * i / 8.0
		lead.append(Vector3(-0.476 + 0.045 * (i / 40.0 - 0.5), 0.957 - 0.036 + 0.034 * cos(a), z + 0.034 * sin(a)))
	lead.push_front(Vector3(-0.47, 0.965, z + 0.01))
	lead.append_array([Vector3(-0.46, 0.94, z + 0.03), Vector3(-0.462, 0.9335, z + 0.055)])
	var thin := []
	thin.resize(lead.size())
	thin.fill(0.0037)
	FK.sweep(FK.s(k, "x_ware_rubber"), lead, thin, RUBBER, 4, 0.2, Vector3.RIGHT)
	FK.chunk(FK.s(k, "x_ware_rubber"), Vector3(-0.463, 0.9405, z + 0.069), Vector3(0.018, 0.0165, 0.034), 0.005, RUBBER, Basis(), 0.2, 2)


# A caster: a plate, a swivelling fork, a rubber tire on a pale hub, and in front a brake to step on.
static func _caster(k: Dictionary, at: Vector3, turned: float, brake: bool) -> void:
	var xf := Transform3D(Basis(Vector3.UP, turned), at)
	_box(FK.s(k, "x_steel"), at + Vector3(0, 0.1245, 0), Vector3(0.078, 0.006, 0.078), 0.0015, _a(STEEL, 0.6))
	var make := func(kk: Dictionary) -> void:
		var s := FK.s(kk, "x_steel")
		var c := _a(BRIGHT.darkened(0.1), 0.35)
		FK.turn(s, [[0.024, 0.106, c], [0.026, 0.11], [0.026, 0.119], [0.022, 0.1225]], 14, 0.2)
		var ax := Vector3(0, 0.0475, -0.018)
		for sg: float in [-1.0, 1.0]:
			var x := sg * 0.0185
			var cheek := [Vector2(-0.026, 0.111), Vector2(0.026, 0.111), Vector2(0.012, 0.075), Vector2(-0.006, 0.0355), Vector2(-0.03, 0.0355), Vector2(-0.034, 0.075)]
			_bar(s, cheek, x - 0.0013, x + 0.0013, c, 0.2)
			FK.into(s, Transform3D(Basis(Vector3.BACK, -sg * PI * 0.5), Vector3(sg * 0.0198, ax.y, ax.z)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.009, 0.0, c], [0.009, 0.005], [0.0, 0.0065]], 6, 0.1))
		FK.sweep(s, [Vector3(0, 0.111, -0.026), Vector3(0, 0.111, 0.026)], [Vector2(0.0195, 0.0018), Vector2(0.0195, 0.0018)], c, 6, 0.1)
		var wheel := Transform3D(Basis(Vector3.BACK, PI * 0.5), ax)
		FK.into(FK.s(kk, "x_ware_rubber"), wheel, func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.031, -0.0125, RUBBER], [0.042, -0.0125], [0.046, -0.0095], [0.0475, -0.004], [0.0475, 0.004], [0.046, 0.0095], [0.042, 0.0125], [0.031, 0.0125]], 20, 0.2))
		FK.into(FK.s(kk, "x_plastic"), wheel, func(t: SurfaceTool) -> void:
			var hub := Color(0.74, 0.78, 0.6, 0.3)
			FK.turn(t, [[0.0, -0.0115, hub], [0.012, -0.0115], [0.014, -0.0085, hub.darkened(0.12)], [0.027, -0.0085], [0.0315, -0.012, hub]], 14, 0.2)
			FK.turn(t, [[0.0315, 0.012, hub], [0.027, 0.0085, hub.darkened(0.12)], [0.014, 0.0085], [0.012, 0.0115, hub], [0.0, 0.0115]], 14, 0.2))
		if brake:
			FK.sweep(s, [Vector3(0, 0.09, 0.012), Vector3(0, 0.092, 0.03), Vector3(0, 0.083, 0.047), Vector3(0, 0.07, 0.056)], [Vector2(0.012, 0.0022), Vector2(0.013, 0.0022), Vector2(0.012, 0.002), Vector2(0.009, 0.0016)], c, 8, 0.2)
	FK.place(k, xf, make)


# The lid: one sheet rolled from the lip in front up over the top and down the back, two ends, its handle, a thermometer.
static func _lid_line(d: float) -> Array:   # ((z, y) from the front lip to the back one, d inside the skin)
	var out := [Vector2(0.285 - d, 0.941), Vector2(0.285 - d, 1.03)]
	for i in range(1, 18):
		var t := PI * i / 17.0
		var fr := t < PI * 0.5
		out.append(Vector2(-0.03 + ((0.315 if fr else 0.24) - d) * cos(t), 1.03 + (0.228 - d) * pow(sin(t), 0.92)))
	out.append(Vector2(-0.27 + d, 0.995))
	return out


static func _grill_lid(k: Dictionary) -> void:
	var st := FK.s(k, "x_steel")
	var hw := 0.384
	var flat := _a(STEEL.lightened(0.15), 0.22)
	var skin := _lid_line(0.0)
	var lining := _lid_line(0.012)
	var c := Vector2(-0.03, 1.03)
	_ribbon(st, skin.slice(1), -hw, hw, flat, func(m): return m - c)
	_ribbon(st, skin.slice(0, 2), -hw, hw, flat, func(_m): return Vector2(1, 0))
	var dull := _a(STEEL.darkened(0.38).lerp(Color(0.42, 0.33, 0.24), 0.3), 0.1)   # (browned by smoke)
	_ribbon(st, lining, -hw + 0.012, hw - 0.012, dull, func(m): return c - m)
	for e: Array in [[skin[0], lining[0]], [skin[-1], lining[-1]]]:
		_ribbon(st, e, -hw, hw, _a(STEEL, 0.3), func(_m): return Vector2(0, -1))
	for sg: float in [-1.0, 1.0]:
		_plate(st, skin, Vector2(-0.0, 1.02), sg * hw, sg, flat)
		_plate(st, lining, Vector2(-0.0, 1.02), sg * (hw - 0.012), -sg, dull)
		_ribbon(st, [Vector2(-0.258, 0.9948), Vector2(0.273, 0.9412)], minf(sg * hw, sg * (hw - 0.012)), maxf(sg * hw, sg * (hw - 0.012)), _a(STEEL, 0.3), func(_m): return Vector2(0, -1))
		var seam := []
		var thin := []
		for p: Vector2 in skin:
			seam.append(Vector3(sg * (hw - 0.001), p.y, p.x))
			thin.append(0.0045)
		FK.sweep(st, seam, thin, _a(STEEL.lightened(0.15), 0.22), 5, 0.3, Vector3.RIGHT)
	_handle(FK.s(k, "x_steel"), Vector3(-0.27, 0.99, 0.2845), Vector3(0.27, 0.99, 0.2845), Vector3.BACK, 0.05, 0.012, true, 10)
	# the thermometer, let into the round of the lid
	var t := 0.82
	var on := Vector2(-0.03 + 0.315 * cos(t), 1.03 + 0.228 * pow(sin(t), 0.92))
	var n := Vector2(cos(t) / 0.315, sin(t) / 0.228).normalized()
	var xf := Transform3D(Basis(Vector3.RIGHT, -atan2(n.y, n.x)), Vector3(0, on.y, on.x))
	FK.into(FK.s(k, "x_steel"), xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(s: SurfaceTool) -> void:
		FK.turn(s, [[0.044, -0.012, _a(BRIGHT, 0.6)], [0.043, 0.007], [0.039, 0.015, _a(BRIGHT, 1.0)], [0.034, 0.0175], [0.0325, 0.0145]], 30, 0.2))
	FK.into(FK.s(k, "x_enamel"), xf, func(s: SurfaceTool) -> void:
		FK.into(s, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(q: SurfaceTool) -> void: FK.disc(q, 0.0332, 0.0148, _a(Color(0.93, 0.92, 0.88), 1.0), 30))
		for i in 13:
			var a := deg_to_rad(-120.0 + 20.0 * i)
			var red := i > 9
			FK.card(s, Vector3(sin(a) * 0.0262, cos(a) * 0.0262, 0.0153), Vector2(0.0016 if i % 3 else 0.0026, 0.007), "", Basis(Vector3.BACK, -a), _a(Color(0.75, 0.08, 0.05) if red else Color(0.1, 0.1, 0.1), 1.0))
		FK.card(s, Vector3(-0.0072, -0.0042, 0.0158) * Vector3(1, 1, 1), Vector2(0.0022, 0.026), "", Basis(Vector3.BACK, deg_to_rad(120.0)), _a(Color(0.8, 0.06, 0.04), 1.0)))
	FK.into(FK.s(k, "x_steel"), xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.0148)), func(s: SurfaceTool) -> void: FK.turn(s, [[0.0035, 0.0, _a(BRIGHT, 0.5)], [0.003, 0.0022], [0.0, 0.003]], 8, 0.2))


# ---------------------------------------------------------------- the garbage can
# Galvanized sheet, drawn smooth: upright flutes pressed into it between two pairs of round ribs. The dents (E, or its start in
# Creative) are the same sheet knocked in: shallow bowls with a crease, never through a rib's line cleanly.
const FLUTES := 26
const DENTS := [[1.25, 0.43, 0.42, 0.13, 0.036], [2.35, 0.27, 0.3, 0.09, 0.022], [4.2, 0.52, 0.36, 0.1, 0.03], [5.05, 0.24, 0.5, 0.12, 0.034], [0.55, 0.66, 0.26, 0.07, 0.018], [3.72, 0.7, 0.3, 0.06, 0.02]]   # angle, height, half widths (radians, m), depth


static func _garbage_can(k: Dictionary) -> void:
	_can(FK.s(k, "x_steel:Can"), false)
	_can(FK.s(k, "~Dents"), true)
	k["@Can"] = Vector3.ZERO


static func _dent(a: float, y: float) -> float:
	var d := 0.0
	for e: Array in DENTS:
		var u := wrapf(a - float(e[0]), -PI, PI) / float(e[2])
		var v := (y - float(e[1])) / float(e[3])
		var r := sqrt(u * u + v * v + 0.5 * u * v)   # (struck aslant)
		if r < 1.0:
			d = maxf(d, 1.25 * float(e[4]) * pow(1.0 - r, 0.8) * (1.0 - 0.25 * absf(sin(u * 4.0 + v * 2.0))))
	return d


static func _can(st: SurfaceTool, dented: bool) -> void:
	var zinc := Color(0.8, 0.91, 1.0, 0.8)
	var rows := [[0.0, 0.236], [0.004, 0.2425], [0.014, 0.2425], [0.02, 0.2385], [0.045, 0.24]]   # [height, radius], foot to rim
	var wall := func(y: float) -> float: return lerpf(0.237, 0.268, y / 0.76)
	for c: float in [0.085, 0.13]:
		for e: Array in [[-0.02, 0.0], [-0.011, 0.004], [0.0, 0.0085], [0.011, 0.004], [0.02, 0.0]]:
			rows.append([c + float(e[0]), float(wall.call(c)) + float(e[1])])
	for y: float in [0.17, 0.188, 0.212, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5, 0.55, 0.588, 0.612, 0.63]:
		rows.append([y, wall.call(y)])
	for c: float in [0.668, 0.713]:
		for e: Array in [[-0.02, 0.0], [-0.011, 0.004], [0.0, 0.0085], [0.011, 0.004], [0.02, 0.0]]:
			rows.append([c + float(e[0]), float(wall.call(c)) + float(e[1])])
	rows.append([0.765, wall.call(0.765)])
	FK.sheet(st, rows.size() - 1, FLUTES * 4, func(i: int, j: int) -> Array:
		var a := TAU * (j % (FLUTES * 4)) / (FLUTES * 4)
		var y: float = rows[i][0]
		var r: float = rows[i][1]
		var amt := smoothstep(0.17, 0.215, y) * (1.0 - smoothstep(0.585, 0.63, y))
		var p := 0.5 - 0.5 * cos(a * FLUTES)
		r -= 0.0085 * smoothstep(1.0 - amt, 1.6 - amt * 0.6, p + 0.001) * amt * 1.6   # (each runs out to a point)
		# (drawn sheet shines in soft upright bands)
		var band := 0.5 + 0.25 * sin(a * 3.0 + 0.8) + 0.25 * sin(a * 7.0 + 2.1)
		var tone := Color(0.78, 0.89, 0.97).lerp(Color(0.95, 1.0, 1.0), smoothstep(0.25, 0.85, band))
		tone.a = 0.45 if amt > 0.0 else 0.65
		if dented:
			var d := _dent(a, y) * smoothstep(0.03, 0.1, y)
			r -= d
			tone = tone.darkened(minf(d * 4.0, 0.12))
			tone.a = 0.45 if amt > 0.0 else 0.65
		if y < 0.02:
			tone = zinc.darkened(0.12)
			tone.a = 0.3
		return [Vector3(cos(a) * r, y, sin(a) * r), tone, Vector2(a * 0.25, y)], true, 0.31)
	FK.into(st, Transform3D(), func(t: SurfaceTool) -> void: FK.disc(t, 0.236, 0.0, zinc.darkened(0.3), 40, false, 0.1))
	# the seam up its back
	FK.sweep(st, [Vector3(0, 0.03, -0.2385), Vector3(0, 0.06, -0.2405)], [Vector2(0.008, 0.002), Vector2(0.008, 0.002)], zinc, 6, 0.2)
	# the lid: a deep lip over the rim, a low dome with three round steps pressed in it
	var lift := func(a: float, r: float) -> float:
		if not dented:
			return 0.0
		var p := Vector2(cos(a), sin(a)) * r
		return -0.022 * pow(maxf(1.0 - p.distance_to(Vector2(0.13, 0.13)) / 0.14, 0.0), 0.9) - 0.012 * pow(maxf(1.0 - p.distance_to(Vector2(-0.19, 0.05)) / 0.1, 0.0), 0.9)
	var lid := [[0.268, 0.7475], [0.2975, 0.7455], [0.3, 0.7485], [0.2985, 0.7525], [0.2945, 0.7555], [0.293, 0.779], [0.289, 0.785], [0.28, 0.7875], [0.262, 0.7895], [0.25, 0.7965], [0.232, 0.7985], [0.204, 0.8], [0.193, 0.8065], [0.175, 0.8085],
			[0.147, 0.81], [0.136, 0.816], [0.118, 0.8175], [0.06, 0.8205], [0.0, 0.8215]]
	FK.sheet(st, lid.size() - 1, 64, func(i: int, j: int) -> Array:
		var a := TAU * (j % 64) / 64.0
		var r: float = lid[i][0]
		return [Vector3(cos(a) * r, float(lid[i][1]) + float(lift.call(a, r)) * smoothstep(0.293, 0.26, r), sin(a) * r), zinc, Vector2(a * 0.25, float(i) * 0.02)], true, 0.77)
	# the strap handle on it: a flat strip bent into an arch, its feet turned out and riveted
	var strap := [Vector3(-0.092, 0.8205, 0), Vector3(-0.066, 0.8215, 0)]
	for i in 9:
		var t := PI * (1.0 - i / 8.0)
		strap.append(Vector3(signf(cos(t)) * pow(absf(cos(t)), 0.55) * 0.056, 0.828 + 0.0298 * pow(sin(t), 0.6), 0))
	strap.append_array([Vector3(0.066, 0.8215, 0), Vector3(0.092, 0.8205, 0)])
	var flat := []
	flat.resize(strap.size())
	flat.fill(Vector2(0.0155, 0.0019))
	FK.sweep(st, strap, flat, Color(0.8, 0.83, 0.86, 0.75), 8, 0.4, Vector3.BACK)
	for sg: float in [-1.0, 1.0]:
		FK.into(st, Transform3D(Basis(), Vector3(sg * 0.079, 0.8222, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0062, 0.0, zinc], [0.005, 0.0028], [0.0, 0.0036]], 8, 0.3))
		# a drop handle: a plate folded over a wire, riveted under the ribs, the wire hanging in a wide loop
		var bas := Basis(Vector3.UP, sg * PI * 0.5)
		var on := Transform3D(bas, Vector3(sg * 0.2665, 0.62, 0))
		FK.into(st, on, func(t: SurfaceTool) -> void:
			_box(t, Vector3(0, 0.0, 0.001), Vector3(0.078, 0.042, 0.004), 0.0015, zinc)
			FK.sweep(t, [Vector3(-0.034, -0.016, 0.0075), Vector3(0.034, -0.016, 0.0075)], [0.0078, 0.0078], Color(0.8, 0.83, 0.86, 0.7), 10, 0.2, Vector3.UP)
			for x: float in [-0.026, 0.026]:
				FK.into(t, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.009, 0.0028)), func(q: SurfaceTool) -> void: FK.turn(q, [[0.0055, 0.0, zinc], [0.0045, 0.0025], [0.0, 0.0032]], 8, 0.3))
			var wire := [Vector3(-0.03, -0.016, 0.008), Vector3(-0.041, -0.018, 0.0085), Vector3(-0.047, -0.03, 0.0095), Vector3(-0.052, -0.062, 0.012), Vector3(-0.049, -0.077, 0.013), Vector3(-0.038, -0.0825, 0.0135), Vector3(-0.018, -0.079, 0.0135)]
			for i in range(wire.size() - 1, -1, -1):
				wire.append((wire[i] as Vector3) * Vector3(-1, 1, 1))
			var r := []
			r.resize(wire.size())
			r.fill(0.0042)
			FK.sweep(t, wire, r, Color(0.84, 0.86, 0.88, 0.85), 8, 0.2, Vector3.BACK))


# ---------------------------------------------------------------- the park's trash can
# Flat steel slats, black, straight up from a ring at the foot to a band, and out from there to a round rim; a flat lid with a round
# hole sits down inside the rim, over a liner that shows dark between the slats.
static func _park_bin(k: Dictionary) -> void:
	var st := FK.s(k, "x_enamel")
	var black := Color(0.145, 0.165, 0.185, 0.6)
	var line := [[0.03, 0.2505], [0.56, 0.2875], [0.59, 0.2895], [0.64, 0.2955], [0.7, 0.3085], [0.76, 0.3245], [0.835, 0.3435]]   # [height, radius]: the slats' middle
	for i in 24:
		var a := TAU * (i + 0.5) / 24.0
		var r := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a))
		var tone := black.lightened(0.02 * ((i * 7) % 5) / 4.0)
		tone.a = 0.6
		for face in 4:   # outside, inside, two edges
			FK.grp(st, 0.05 + 0.037 * i)
			for j in line.size() - 1:
				var q := []
				for e: Array in [[j, 0], [j, 1], [j + 1, 1], [j + 1, 0]]:
					var l: Array = line[e[0]]
					var c: Vector3 = r * float(l[1]) + Vector3(0, l[0], 0)
					var w := 0.0215
					var th := 0.0024
					var s := -1.0 if e[1] == 0 else 1.0
					match face:
						0: c += side * w * s + r * th
						1: c += side * w * s - r * th
						2: c += side * w + r * th * s
						3: c += -side * w + r * th * s
					q.append([c, tone, Vector2(s * 0.02, l[0])])
				FK.quad(st, q[0], q[1], q[2], q[3], [r, -r, side, -side][face])
	# the band round them, the ring at the foot, the rim
	for e: Array in [[[[0.2885, 0.55], [0.2935, 0.55], [0.2975, 0.601], [0.2925, 0.601], [0.2885, 0.55]], 0.2], [[[0.247, 0.002], [0.254, 0.0], [0.2565, 0.004], [0.2595, 0.062], [0.2575, 0.066], [0.2545, 0.066], [0.247, 0.002]], 0.6]]:
		var prof := []
		for p: Array in e[0]:
			prof.append([p[0], p[1], black, true])
		FK.turn(st, prof, 56, e[1])
	var bolt := FK.s(k, "x_steel")
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var r := Vector3(sin(a), 0, cos(a))
		FK.into(bolt, Transform3D(Basis(Vector3(r.z, 0, -r.x), PI * 0.5), r * 0.2952 + Vector3(0, 0.576, 0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0075, -0.002, Color(0.5, 0.51, 0.53, 0.3)], [0.007, 0.003], [0.0, 0.0045]], 8, 0.2))
	var ring := []
	for i in 13:
		var t := TAU * i / 12.0 - PI * 0.5
		ring.append([0.341 + 0.014 * cos(t), 0.846 + 0.014 * sin(t), black.lightened(0.03)])
	FK.turn(st, ring, 56, 0.4)
	# the lid: its edge turned down, the hole's lip turned down too
	FK.turn(st, [[0.299, 0.772, black, true], [0.3125, 0.772], [0.3125, 0.8, black, true], [0.3095, 0.8045, black.lightened(0.04)], [0.305, 0.806, black.lightened(0.02), true], [0.123, 0.806, black.lightened(0.02), true], [0.1185, 0.8045, black.lightened(0.05)], [0.116, 0.8, black, true], [0.116, 0.765],
			[0.119, 0.765, black, true], [0.119, 0.797, black, true], [0.299, 0.797, black, true], [0.299, 0.772]], 48, 0.9)
	# three arms carry the lid on the rim
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var r := Vector3(sin(a), 0, cos(a))
		FK.sweep(st, [r * 0.3 + Vector3(0, 0.79, 0), r * 0.318 + Vector3(0, 0.791, 0), r * 0.331 + Vector3(0, 0.842, 0)], [Vector2(0.012, 0.0025), Vector2(0.012, 0.0025), Vector2(0.012, 0.0025)], black, 6, 0.3, Vector3(r.z, 0, -r.x))
	# the liner, plastic, open at the top; what has been thrown in shows through the hole
	var pl := Color(0.06, 0.068, 0.076, 0.25)
	FK.turn(FK.s(k, "x_plastic"), [[0.0, 0.012, pl, true], [0.222, 0.012, pl, true], [0.257, 0.745, pl], [0.265, 0.749], [0.265, 0.757], [0.255, 0.759, pl], [0.249, 0.745, pl.darkened(0.3)], [0.219, 0.03, pl.darkened(0.6), true], [0.0, 0.03]], 40, 0.2)
	for e: Array in [[Vector3(-0.09, 0.53, 0.05), 0.055, 3], [Vector3(0.05, 0.525, -0.07), 0.062, 8], [Vector3(0.08, 0.535, 0.075), 0.05, 15], [Vector3(-0.03, 0.55, -0.03), 0.05, 21]]:
		_paper(FK.s(k, "x_towel"), e[0], e[1], e[2], Color(0.72, 0.7, 0.66) if int(e[2]) % 2 else Color(0.62, 0.5, 0.36))
	FK.disc(FK.s(k, "x_plastic"), 0.239, 0.5, pl.darkened(0.2), 28, true, 0.4, Callable(), 0.03)   # (the bag they lie in, and its underside)
	FK.disc(FK.s(k, "x_plastic"), 0.232, 0.49, pl.darkened(0.2), 28, false, 0.4)
	_paper(FK.s(k, "x_towel:Paper"), Vector3.ZERO, 0.058, 5, Color(0.9, 0.89, 0.85))
	k["@Paper"] = Vector3(0, 0.6, 0)
	k["!Paper"] = true


# A sheet of paper screwed up into a ball: flat facets, every one a way of its own.
static func _paper(st: SurfaceTool, at: Vector3, r: float, seed: int, col: Color) -> void:
	var lat := 6
	var lon := 9
	var p := func(i: int, j: int) -> Vector3:
		j = j % lon
		if i == 0 or i == lat:
			j = 0
		var th := PI * i / lat
		var a := TAU * (j + (0.5 if i % 2 else 0.0)) / lon + 0.3 * FS._nz(Vector3(i, j, 1), seed)
		var rr := r * (0.88 + 0.3 * FS._nz(Vector3(i * 1.7, j * 2.3, 0.5), seed))
		return at + Vector3(cos(a) * sin(th), -cos(th), sin(a) * sin(th)) * minf(rr, r)
	for i in lat:
		for j in lon:
			var a: Vector3 = p.call(i, j)
			var b: Vector3 = p.call(i + 1, j)
			var c: Vector3 = p.call(i + 1, j + 1)
			var d: Vector3 = p.call(i, j + 1)
			for t: Array in [[a, b, c], [a, c, d]]:
				if ((t[1] as Vector3) - t[0]).cross((t[2] as Vector3) - t[0]).length() < 0.000001:
					continue
				FK.grp(st, 0.1)
				var tone := col.darkened(0.14 * absf(FS._nz(Vector3(i * 3.1, j * 1.9, (t[1] as Vector3).x * 40.0), seed + 4)))
				var mid: Vector3 = ((t[0] as Vector3) + t[1] + t[2]) / 3.0 - at
				FK.tri(st, [t[0], tone, Vector2(0.0, 0.0)], [t[1], tone, Vector2(0.03, 0.0)], [t[2], tone, Vector2(0.03, 0.03)], mid)


# ---------------------------------------------------------------- the hanging beehive
# An egg of fat golden coils, drawn in to a blunt point below, a round doorway with a raised lip low on its front (Dec 26: it was the skep
# off its stool, flat underneath). A stub of the branch it hangs from stands out of its crown, bound with cord.
const HIVE_TALL := 0.6
const HIVE_WIDE := 0.262
const HIVE_COILS := 10

static func _hive_wall(u: float) -> Vector2:   # (how wide and how high, u 0 at its foot to 1 at its crown)
	var t := pow(u, 0.93)
	var r := HIVE_WIDE * pow(sin(PI * clampf(t, 0.0, 1.0)), 0.7) * (1.0 - 0.05 * cos(TAU * t))
	var c := absf(sin(PI * u * HIVE_COILS))
	return Vector2(r * (0.905 + 0.095 * pow(c, 0.55)) - 0.004 * (1.0 - c) * smoothstep(0.0, 0.05, r), HIVE_TALL * u)


static func _hive(k: Dictionary) -> void:
	var straw := FK.s(k, "s_stalk:Straw")
	var rows := HIVE_COILS * 8
	var cols := 52
	FK.sheet(straw, rows, cols, func(i: int, j: int) -> Array:
		var u := float(i) / rows
		var a := TAU * (j % cols) / cols
		var w := _hive_wall(u)
		var q := absf(sin(PI * u * HIVE_COILS))
		var n := int(u * HIVE_COILS * 0.9999)
		var lump := 1.0 + 0.012 * sin(a * 2.0 + n * 1.9) + 0.006 * sin(a * 5.0 + n * 3.1)
		var tone := Color(0.93, 0.66, 0.25).lerp(Color(0.84, 0.54, 0.17), 0.5 + 0.5 * sin(n * 2.4 + a * 1.0)).darkened(0.5 * pow(1.0 - q, 2.2))
		return [Vector3(cos(a) * w.x * lump, w.y + 0.004 * sin(a + n * 1.3) * smoothstep(0.0, 0.1, w.x), sin(a) * w.x * lump), tone, Vector2(float(j) / cols * TAU * 0.24, u * 0.8)], true, 0.3)
	# the doorway: dark, a lip of the same stuff round it
	var u0 := 0.35
	var at := _hive_wall(u0)
	var lean := Basis(Vector3.RIGHT, PI * 0.5 + 0.24)   # (its axis straight out of the wall there)
	var mid := Vector3(0, at.y, at.x + 0.004)
	FK.into(FK.s(k, "x_plastic"), Transform3D(lean, mid), func(t: SurfaceTool) -> void:
		FK.disc(t, 0.05, 0.0075, Color(0.035, 0.018, 0.008), 28, true, 0.2))
	FK.sheet(straw, 32, 12, func(i: int, j: int) -> Array:   # (a ring of it, all round without a seam)
		var a := TAU * (i % 32) / 32.0
		var b := TAU * (j % 12) / 12.0
		var r := 0.054 + 0.019 * cos(b)
		return [mid + lean * Vector3(cos(a) * r, 0.004 + 0.021 * sin(b), sin(a) * r * 0.9), Color(0.9, 0.63, 0.24).darkened(0.3 * maxf(-cos(b), 0.0)), Vector2(i / 32.0 * 0.34, j / 12.0 * 0.12)], false, 0.5)
	var top := 0.73
	var crown := 0.575
	var limb := 0.56   # (where the stub comes out)
	# the stub: gnarled, thickest where it was sawn from its branch
	var bark := Color(0.5, 0.38, 0.27)
	var stub := [Vector3(0.0, limb - 0.045, 0.0), Vector3(0.002, limb + 0.02, 0.0), Vector3(0.006, limb + 0.06, 0.003), Vector3(0.004, limb + 0.1, 0.004), Vector3(-0.004, limb + 0.135, 0.001), Vector3(0.0, top - 0.012, 0.0), Vector3(0.0, top, 0.0)]
	var st := FK.s(k, "x_bark")
	var wide := [0.03, 0.03, 0.0285, 0.029, 0.031, 0.036, 0.041]
	FK.sweep(st, stub, wide, bark, 12, 0.3, Vector3.RIGHT, false)
	FK.disc(FK.s(k, "x_rings"), 0.041, top - 0.0002, Color(0.72, 0.56, 0.36), 12, true, 0.3)
	FK.sweep(st, [Vector3(0.02, limb + 0.092, 0.004), Vector3(0.05, limb + 0.106, 0.012), Vector3(0.085, limb + 0.102, 0.022), Vector3(0.108, limb + 0.112, 0.026)], [0.011, 0.0075, 0.0055, 0.0022], bark.lightened(0.06), 7, 0.6)
	# a collar of it drawn up round the stub, and the cord that holds it
	FK.into(FK.s(k, "s_stalk:Straw"), Transform3D(), func(t: SurfaceTool) -> void:
		FK.turn(t, FK.curve([[0.0, crown - 0.02, Color(0.86, 0.58, 0.2)], [0.07, crown - 0.002], [0.056, crown + 0.01], [0.045, crown + 0.02], [0.044, crown + 0.04], [0.05, crown + 0.054], [0.034, crown + 0.058], [0.0, crown + 0.056]], 3), 22, 0.4))
	var cord := []
	for i in 49:
		var a := TAU * i / 14.0
		cord.append(Vector3(cos(a) * 0.0475, crown + 0.012 + 0.024 * i / 48.0, sin(a) * 0.0475))
	FS.rope(FK.s(k, "x_rope"), cord, 0.0046, Color(0.62, 0.5, 0.33), 5, 0.3, Vector3.UP)
	# two leaves still on the twig
	for e: Array in [[Vector3(0.105, limb + 0.111, 0.026), 0.35, 0.3], [Vector3(0.082, limb + 0.102, 0.021), -1.0, -0.35]]:
		var bas := Basis(Vector3.UP, e[1]) * Basis(Vector3.BACK, e[2])
		FK.into(FK.s(k, "x_leaf"), Transform3D(bas, e[0]), func(t: SurfaceTool) -> void:
			FK.sheet(t, 6, 4, func(i: int, j: int) -> Array:
				var u := i / 6.0
				var v := j / 2.0 - 1.0
				var w := 0.02 * pow(sin(PI * clampf(u * 0.96 + 0.03, 0.0, 1.0)), 0.8)
				return [Vector3(u * 0.075, 0.012 * sin(u * 2.6) + 0.006 * absf(v) - 0.02 * u * u, v * w), Color(0.34, 0.5, 0.2).lightened(0.1 * u), Vector2(u, v * 0.5 + 0.5)], false, 0.4))
