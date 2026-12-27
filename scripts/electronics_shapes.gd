# The shapes of the electronics (electronics_props.gd), first half: the desk monitor, the old TV set, the tower, the old computer and the
# laptop. The other half is electronics_shapes2.gd; the tools are electronics_kit.gd's. Finished on every side, the back and the
# underside too: all of it can be turned over in Creative. Everything they say is our own: HEREAFTER is who made them.
extends RefCounted

const K = preload("res://scripts/electronics_kit.gd")
const S = preload("res://scripts/finish2_b18.gd")
const SW = preload("res://scripts/finish_switches.gd")

const X := K.X
const Y := K.Y
const Z := K.Z
const BODY := K.BODY
const LIT := K.LIT
const P := K.P
const M := K.M
const UP := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))      # (a pod stood on end: its length up)
const SIDE := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))    # (a pod lying along x)

const ROWS := [
	[["ESC", 1.0], ["1", 1.0], ["2", 1.0], ["3", 1.0], ["4", 1.0], ["5", 1.0], ["6", 1.0], ["7", 1.0], ["8", 1.0], ["9", 1.0], ["0", 1.0], ["-", 1.0], ["+", 1.0], ["", 2.0]],
	[["", 1.5], ["Q", 1.0], ["W", 1.0], ["E", 1.0], ["R", 1.0], ["T", 1.0], ["Y", 1.0], ["U", 1.0], ["I", 1.0], ["O", 1.0], ["P", 1.0], ["", 1.0], ["", 1.0], ["", 1.5]],
	[["", 1.75], ["A", 1.0], ["S", 1.0], ["D", 1.0], ["F", 1.0], ["G", 1.0], ["H", 1.0], ["J", 1.0], ["K", 1.0], ["L", 1.0], ["", 1.0], ["", 1.0], ["", 2.25]],
	[["", 2.25], ["Z", 1.0], ["X", 1.0], ["C", 1.0], ["V", 1.0], ["B", 1.0], ["N", 1.0], ["M", 1.0], ["", 1.0], ["", 1.0], ["", 1.0], ["", 2.75]],
	[["", 1.25], ["", 1.25], ["", 1.25], ["", 6.25], ["", 1.25], ["", 1.25], ["", 1.25], ["", 1.25]],
]


# A keyboard's keys on a face at xf (y up it, away from who types): `pitch` from key to key, h how tall they stand.
static func keys(k: Dictionary, xf: Transform3D, pitch: float, row: float, h: float, gap: float, slope: float, col: Color, other: Color, first: Color, legend: Color, al: float) -> void:
	for r in ROWS.size():
		var x := -7.5 * pitch
		var y := (2.0 - r) * row
		for e: Array in ROWS[r]:
			var w: float = float(e[1]) * pitch
			var c := col if float(e[1]) == 1.0 or float(e[1]) > 6.0 else other
			if e[0] == "ESC":
				c = first
			var p := xf * K.at(x + w * 0.5, y, 0)
			K.put(k, BODY, p, SW._rect(w - gap, row - gap), [[0.0, 0.0], [slope, h - 0.0006], [slope + 0.0008, h]], c, P, al, {"bev": 0.0})
			if e[0] != "" and e[0] != "ESC":
				K.words(k, BODY, p * K.at(0, 0, h + 0.0004), e[0], pitch * 0.34, pitch * 0.6, legend)
			elif float(e[1]) == 6.25:
				K.stroke(k, BODY, p * K.at(0, 0, h + 0.0004), K.oval(pitch * 0.26, pitch * 0.09, 12), pitch * 0.028, legend, P, 0.4, true)
			x += w


# ---------------------------------------------------------------- the desk monitor

static func monitor(k: Dictionary) -> void:
	var shell := Color(0.17, 0.172, 0.19)
	var dark := Color(0.085, 0.086, 0.095)
	var w := 0.62
	var h := 0.362
	var y := 0.289
	var f := K.at(0, y, -0.004)
	# the slim part: a metal band round it, the glass let in a hair, a chin with our mark and its lamp
	K.put(k, BODY, f, K.rr(w, h, 0.012, 4), [[0.0035, 0.0], [0.001, 0.001], [0.0, 0.0035], [0.0, 0.0242], [0.0005, 0.0254], [0.0016, 0.026], [0.0062, 0.026], [0.0066, 0.0244]], shell, M, 0.3, {"foot": true, "bev": 0.0})
	K.screen(k, f * K.at(0, 0.0095, 0.0252), 0.6066, 0.3298, 0)
	var chin := f * K.at(0, -0.1645, 0.0245)
	K.put(k, BODY, chin, K.rr(0.606, 0.0188, 0.003, 2), [[0.0, 0.0], [0.0, 0.0010], [0.0008, 0.0018]], shell, M, 0.3, {"bev": 0.0})
	K.mark(k, BODY, chin * K.at(0, -0.0005, 0.0018), 0.0125, K.GOLD, K.EMBER, M, 0.8, 0.0008)
	K.words(k, BODY, chin * K.at(-0.262, 0, 0.0024), "HEREAFTER", 0.0062, 0.07, Color(0.72, 0.73, 0.76), M, 0.5)
	K.lamp(k, chin * K.at(0.283, 0, 0.0018), 0.0026, Color(1.0, 0.72, 0.24), 0.0, 0.0)
	for i in 4:   # (its buttons, under the chin)
		K.box(k, BODY, Vector3(0.196 + i * 0.018, y - h * 0.5 - 0.0004, 0.010), Vector3(0.012, 0.0016, 0.005), 0.0004, dark, P, 0.5)
	# the back: a housing with louvers, a round seat for the arm in a ring of light, sockets, screws, what it says
	var b := K.face(Vector3(0, y, -0.004), -Z)
	K.put(k, BODY, b, K.rr(0.605, 0.347, 0.010, 3), [[0.0, 0.0], [0.0015, 0.0014]], dark, P, 0.12, {"bev": 0.0})
	K.put(k, BODY, b * K.at(0, 0.004, 0.001), K.rr(0.43, 0.27, 0.035, 5), [[0.0, 0.0], [0.004, 0.009], [0.012, 0.017], [0.024, 0.0225], [0.040, 0.0245], [0.043, 0.0246]], dark, P, 0.15, {"bev": 0.0})
	var g := b * K.at(0, 0.004, 0.0256)
	K.louvers(k, g * K.at(0, 0.093, 0), 0.27, 0.036, 7, dark, P, 0.15)
	var joint := g * K.at(0, 0.004, 0)
	K.turned(k, BODY, joint, [[0.070, -0.001], [0.069, 0.0016], [0.066, 0.0026], [0.050, 0.0026], [0.048, 0.0006]], 36, shell, M, 0.3)
	K.hoop(k, LIT, joint * K.at(0, 0, 0.0024), 0.0585, 0.0044, 0.0022, 48, 7.2)
	K.turned(k, BODY, joint, [[0.036, -0.001], [0.036, 0.012], [0.034, 0.0135], [0.031, 0.0135], [0.031, 0.024], [0.0, 0.024]], 28, shell, M, 0.35)
	for e: Array in [[-0.17, 0.088], [0.17, 0.088], [-0.17, -0.09], [0.17, -0.09]]:
		K.screw(k, g * K.at(e[0], e[1], -0.0030), 0.0038, float(e[0]) * 9.0 + float(e[1]) * 5.0)
	var pl := g * K.at(0, -0.094, -0.0008)
	K.put(k, BODY, pl, K.rr(0.21, 0.030, 0.004, 2), [[0.0, 0.0], [0.0, 0.0018], [0.002, 0.0024], [0.004, 0.0012]], Color(0.05, 0.05, 0.057), P, 0.3, {"bev": 0.0})
	K.inlet(k, pl * K.at(-0.080, 0, 0.0010))
	K.port(k, pl * K.at(-0.040, 0.001, 0.0011), 0.018, 0.0072)
	K.port(k, pl * K.at(-0.014, 0.001, 0.0011), 0.018, 0.0072)
	K.port(k, pl * K.at(0.012, 0.001, 0.0011), 0.0165, 0.0066)
	K.jack(k, pl * K.at(0.032, 0.001, 0.0012), 0.0042)
	for x: float in [0.054, 0.078]:
		K.port(k, pl * K.at(x, 0.001, 0.0011), 0.0145, 0.0078)
	K.sticker(k, g * K.at(0.158, 0.042, -0.0010), 0.056, 0.038, 0.31)
	K.words(k, BODY, g * K.at(-0.148, 0.046, 0.0002), "HEREAFTER", 0.0095, 0.09, Color(0.60, 0.61, 0.64), P, 0.5)
	K.words(k, BODY, g * K.at(-0.148, 0.033, 0.0002), "VISION 27", 0.0062, 0.09, Color(0.48, 0.49, 0.52), P, 0.5)
	K.put(k, BODY, g * K.at(-0.186, -0.052, -0.0012), K.rr(0.009, 0.0045, 0.0015, 2), [[0.0, 0.0], [0.0, 0.0008]], K.SOOT, P, 0.0, {"bev": 0.0})   # (where a lock goes)
	# the foot: a flat stone of metal on rubber, a column with an eye the leads run through
	for e: Array in [[-0.088, -0.07], [0.088, -0.07], [-0.088, 0.07], [0.088, 0.07]]:
		K.rise(k, BODY, K.at(e[0], 0, e[1]), K.circle(0.011, 12), [[0.0, 0.0], [0.0, 0.003]], K.BLACK, K.R, 0.2)
	K.rise(k, BODY, K.at(0, 0.0022, 0), K.rr(0.26, 0.20, 0.055, 7), K.soft(0.0112, 0.0035, 0.0015), shell, M, 0.3, {"bev": 0.0})
	K.stroke(k, BODY, K.face(Vector3(0, 0.0138, 0.02), Y, -Z), K.oval(0.038, 0.012, 24), 0.0012, Color(0.42, 0.43, 0.46), M, 0.7, true)
	var cz := -0.0665
	K.pod(k, BODY, Vector3(0, 0.1545, cz), Vector3(0.074, 0.022, 0.283), 0.0095, 0.004, shell, M, 0.3, UP, 4)
	for s: float in [-1.0, 1.0]:
		var e := K.face(Vector3(0, 0.088, cz + s * 0.0109), Z * s)
		K.turned(k, BODY, e, [[0.0245, -0.0006], [0.0245, 0.0016], [0.0225, 0.0024], [0.0195, 0.0016], [0.0190, 0.0004]], 24, K.GOLD, M, 0.7)
		K.put(k, BODY, e, K.circle(0.0195, 20), [[0.0, 0.0], [0.0, 0.0006]], K.SOOT, P, 0.0, {"bev": 0.0})
	var from := pl * Vector3(-0.080, -0.008, 0.006)
	K.box(k, BODY, pl * Vector3(-0.080, 0, 0.009), Vector3(0.024, 0.017, 0.015), 0.002, K.BLACK, P, 0.35)
	K.cable(k, [from, Vector3(0.078, 0.15, -0.045), Vector3(0.050, 0.108, -0.040), Vector3(0.012, 0.088, -0.050), Vector3(0.006, 0.086, -0.0575)], 0.0032)
	K.box(k, BODY, pl * Vector3(-0.014, 0, 0.007), Vector3(0.019, 0.010, 0.012), 0.0015, K.BLACK, P, 0.35)
	K.cable(k, [pl * Vector3(-0.014, -0.004, 0.012), Vector3(0.020, 0.140, -0.0480), Vector3(0.012, 0.106, -0.0460), Vector3(-0.004, 0.092, -0.0575)], 0.0027)
	K.cable(k, [Vector3(0.004, 0.086, -0.0755), Vector3(0.010, 0.072, -0.090), Vector3(0.018, 0.040, -0.0935), Vector3(0.022, 0.019, -0.092)], 0.0032)
	K.cable(k, [Vector3(-0.005, 0.090, -0.0755), Vector3(-0.004, 0.068, -0.089), Vector3(0.008, 0.038, -0.0915), Vector3(0.011, 0.019, -0.0905)], 0.0027)


# ---------------------------------------------------------------- the old TV set

static func crt_tv(k: Dictionary) -> void:
	var wood := Color(0.50, 0.265, 0.135)
	var cream := Color(0.90, 0.845, 0.70)
	var teal := Color(0.16, 0.40, 0.40)
	var y := 0.293
	var zb := -0.142      # where the wood ends behind
	var f := K.at(0, y, zb)
	K.put(k, BODY, f, K.rr(0.60, 0.424, 0.042, 6), [[0.006, 0.0], [0.0015, 0.0015], [0.0, 0.006], [0.0, 0.322], [0.0015, 0.3265], [0.005, 0.328], [0.0165, 0.328], [0.0185, 0.326], [0.0190, 0.308]], wood, K.V, 0.3, {"foot": true, "bev": 0.0, "metres": true})
	var fr := f * K.at(0, 0, 0.308)
	K.put(k, BODY, fr, K.rr(0.561, 0.385, 0.024, 5), [[0.0, 0.0], [0.0, 0.006], [0.002, 0.008]], cream, P, 0.55, {"bev": 0.0})
	K.frame(k, BODY, fr * K.at(0, 0, 0.0005), K.rr(0.5605, 0.3845, 0.0235, 5), 0.0045, 0.0125, 0.004, K.GOLD, M, 0.75)
	# the tube in its mask
	var m := fr * K.at(-0.066, 0.012, 0.0078)
	K.frame(k, BODY, m, K.rr(0.404, 0.324, 0.058, 7), 0.006, 0.0085, 0.0085, K.GOLD, M, 0.8)
	K.put(k, BODY, m, K.rr(0.394, 0.314, 0.053, 7), [[0.0, 0.0], [0.0, 0.006], [0.003, 0.0072], [0.007, 0.0065], [0.019, 0.0012]], Color(0.05, 0.05, 0.055), P, 0.7, {"bev": 0.0})
	K.screen(k, m * K.at(0, 0, 0.0020), 0.3610, 0.2810, 1, 0.024, 0.05)
	K.words(k, BODY, fr * K.at(-0.066, -0.1665, 0.0086), "LIMBOVISION", 0.0135, 0.2, Color(0.62, 0.42, 0.14), M, 0.7)
	# the controls: channels, volume, a cloth for the voice behind three gold bars
	var c := fr * K.at(0.2045, 0.012, 0.0078)
	K.put(k, BODY, c, K.rr(0.110, 0.324, 0.018, 4), [[0.0, 0.0], [0.0, 0.0012], [0.001, 0.002]], teal, P, 0.55, {"bev": 0.0})
	for e: Array in [[0.105, 0.0335, 0.5], [0.024, 0.0265, -0.9]]:
		var d := c * K.at(0, e[0], 0.002)
		var r: float = e[1]
		K.turned(k, BODY, d, [[r * 1.28, -0.0005], [r * 1.28, 0.001], [r * 1.22, 0.0018], [r * 0.98, 0.0018], [r * 0.96, 0.0010]], 32, cream, P, 0.6)
		for i in 12:
			var a := TAU * i / 12.0
			K.stroke(k, BODY, d * K.at(0, 0, 0.0024) * K.turn(a), [Vector2(0, r * 1.05), Vector2(0, r * 1.18)], 0.0007, Color(0.20, 0.10, 0.06))
		K.turned(k, BODY, d, [[r * 0.95, 0.0006], [r * 0.90, 0.006], [r * 0.80, 0.0075], [r * 0.62, 0.0075], [r * 0.56, 0.019], [r * 0.52, 0.021], [r * 0.40, 0.0205], [0.0, 0.0200]], 28, Color(0.12, 0.10, 0.10), P, 0.75)
		K.turned(k, BODY, d * K.at(0, 0, 0.0203), [[r * 0.40, 0.0], [r * 0.38, 0.0012], [r * 0.10, 0.0016], [0.0, 0.0016]], 20, K.GOLD, M, 0.8)
		K.box(k, BODY, d * K.turn(e[2]) * Vector3(0, r * 0.76, 0.0088), Vector3(0.0026, r * 0.30, 0.003), 0.0, K.INK, P, 0.5, (d * K.turn(e[2])).basis)
	var sp := c * K.at(0, -0.088, 0.0022)
	K.put(k, BODY, sp, K.rr(0.086, 0.118, 0.010, 3), [[0.0, 0.0], [0.0, 0.0006]], Color(0.63, 0.50, 0.30), K.C, 0.2, {"bev": 0.0, "metres": true})
	K.frame(k, BODY, sp * K.at(0, 0, -0.0004), K.rr(0.092, 0.124, 0.012, 3), 0.0034, 0.004, 0.003, K.GOLD, M, 0.8)
	for i in 6:
		K.box(k, BODY, sp * Vector3(-0.030 + i * 0.012, 0, 0.0019), Vector3(0.0022, 0.116, 0.0024), 0.0, K.GOLD, M, 0.7)
	K.lamp(k, c * K.at(0, -0.0135, 0.002), 0.0036, Color(1.0, 0.34, 0.12), 0.0, 0.0)
	# four splayed feet with brass toes
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var top := Vector3(sx * 0.225, 0.0835, 0.014 + sz * 0.105)
			var leg := K.face(top, Vector3(sx * 0.22, -1.0, sz * 0.22).normalized(), Vector3(0, 0, 1))
			K.turned(k, BODY, leg, [[0.030, -0.004], [0.030, 0.0035], [0.026, 0.005], [0.0175, 0.005], [0.0165, 0.012], [0.0122, 0.060], [0.0134, 0.0605], [0.0118, 0.0795], [0.0095, 0.0838], [0.0, 0.0838]], 16, wood.darkened(0.35), P, 0.6)
			K.turned(k, BODY, leg, [[0.0128, 0.0600], [0.0140, 0.0605], [0.0124, 0.0800], [0.0100, 0.0840], [0.0, 0.0843]], 16, K.GOLD, M, 0.8)
	# the ears, on their own little foot, the flat lead down behind
	var top_y := y + 0.212
	K.rise(k, BODY, K.at(0.0, top_y - 0.0006, -0.02), K.rr(0.115, 0.075, 0.030, 6), [[0.0, 0.0], [0.001, 0.006], [0.006, 0.013], [0.014, 0.018], [0.022, 0.0195], [0.024, 0.0196]], Color(0.10, 0.075, 0.07), P, 0.7, {"bev": 0.0})
	for s: float in [-1.0, 1.0]:
		var foot := Vector3(s * 0.017, top_y + 0.0195, -0.02)
		var dir := Vector3(s * 0.56, 1.0, 0.05).normalized()
		K.turned(k, BODY, K.face(foot, Y, Z), [[0.0115, -0.002], [0.0110, 0.004], [0.0080, 0.0085], [0.0, 0.0100]], 14, K.STEEL, M, 0.8)
		var a := foot + dir * 0.006
		S.pipe(k, BODY, [a, a + dir * 0.080, a + dir * 0.081, a + dir * 0.150, a + dir * 0.151, a + dir * 0.212], [0.0036, 0.0036, 0.0028, 0.0028, 0.0020, 0.0020], 8, Color(0.80, 0.81, 0.83, 0.9), [1, 0], {"seed": M})
		K.turned(k, BODY, K.face(a + dir * 0.209, dir, Z), [[0.0022, 0.0], [0.0056, 0.0025], [0.0066, 0.0060], [0.0052, 0.0098], [0.0, 0.0116]], 12, K.GOLD, M, 0.85)
	# behind: a pressed board full of holes, the tube's hump, screws for the lead, the cord wound on two hooks
	var b := K.face(Vector3(0, y, zb), -Z)
	var board := Color(0.36, 0.225, 0.13)
	K.put(k, BODY, b * K.at(0, 0, -0.0008), K.rr(0.545, 0.372, 0.028, 4), [[0.0, 0.0], [0.0, 0.0030], [0.0006, 0.0036]], board, P, 0.1, {"bev": 0.0})
	K.put(k, BODY, b * K.at(0.066, 0.012, 0.0024), K.rr(0.280, 0.225, 0.055, 6), [[0.0, 0.0], [0.004, 0.010], [0.018, 0.030], [0.040, 0.050], [0.058, 0.0575], [0.068, 0.0585]], board.darkened(0.15), P, 0.15, {"bev": 0.0})
	for row in 3:
		for i in 9:
			K.put(k, BODY, b * K.at(-0.232 + i * 0.058, 0.158 - 0.0135 * row, 0.0030), K.rr(0.036, 0.0052, 0.0026, 2), [[0.0, 0.0], [0.0, 0.0006]], K.SOOT, P, 0.0, {"bev": 0.0})
			if i % 8 == 0 or row == 0:
				K.put(k, BODY, b * K.at(-0.232 + i * 0.058, -0.132 - 0.0135 * row, 0.0030), K.rr(0.036, 0.0052, 0.0026, 2), [[0.0, 0.0], [0.0, 0.0006]], K.SOOT, P, 0.0, {"bev": 0.0})
	for i in 7:
		K.put(k, BODY, b * K.at(0.066 - 0.054 + i * 0.018, 0.012, 0.0607), K.rr(0.0055, 0.060, 0.0027, 2), [[0.0, 0.0], [0.0, 0.0006]], K.SOOT, P, 0.0, {"bev": 0.0})
	for e: Array in [[-0.257, 0.168], [0.257, 0.168], [-0.257, -0.168], [0.257, -0.168], [-0.257, 0.0], [0.257, 0.0]]:
		K.screw(k, b * K.at(e[0], e[1], 0.0026), 0.0052, float(e[0]) * 7.0 + float(e[1]) * 11.0, K.GOLD)
	var t := b * K.at(-0.165, 0.078, 0.0027)
	K.put(k, BODY, t, K.rr(0.076, 0.030, 0.003, 2), [[0.0, 0.0], [0.0, 0.0035], [0.001, 0.0045]], Color(0.10, 0.06, 0.04), P, 0.6, {"bev": 0.0})
	for x: float in [-0.024, -0.008, 0.008, 0.024]:
		K.screw(k, t * K.at(x, -0.003, 0.0042), 0.0046, x * 60.0, K.STEEL)
	K.words(k, BODY, t * K.at(0, 0.0095, 0.0050), "ANTENNA", 0.0044, 0.06, K.INK)
	K.sticker(k, b * K.at(-0.165, 0.022, 0.0033), 0.090, 0.050, 0.52, Color(0.90, 0.84, 0.66))
	K.words(k, BODY, b * K.at(-0.165, -0.026, 0.0034), "HOT INSIDE. YOU WOULD", 0.0058, 0.12, Color(0.88, 0.80, 0.62))
	K.words(k, BODY, b * K.at(-0.165, -0.036, 0.0034), "KNOW ALL ABOUT THAT.", 0.0058, 0.12, Color(0.88, 0.80, 0.62))
	S.pipe(k, BODY, S.bend([Vector3(0.013, top_y + 0.004, -0.056), Vector3(0.030, top_y + 0.0035, -0.10), Vector3(0.060, top_y + 0.003, -0.136), Vector3(0.085, top_y - 0.010, -0.152), Vector3(0.130, 0.42, -0.154), t * Vector3(-0.010, 0.004, 0.009)], 4), 0.0026, 5,
			Color(0.30, 0.17, 0.10, 0.4), [2, 2], {"seed": K.R})
	for x: float in [-0.205, -0.115]:
		K.box(k, BODY, b * Vector3(x, -0.082, 0.009), Vector3(0.010, 0.014, 0.014), 0.002, Color(0.10, 0.06, 0.04), P, 0.5)
		K.box(k, BODY, b * Vector3(x, -0.076, 0.0172), Vector3(0.010, 0.026, 0.004), 0.001, Color(0.10, 0.06, 0.04), P, 0.5)
	for i in 3:
		var hx := 0.0585 + i * 0.0014
		var hy := 0.0105 + i * 0.0028
		var loop := []
		for j in 24:
			var a := TAU * j / 24.0
			loop.append(b * Vector3(-0.160 + signf(cos(a)) * (hx - hy) + cos(a) * hy, -0.082 + sin(a) * hy, 0.0072 + i * 0.0032))
		S.pipe(k, BODY, loop, 0.0027, 5, Color(0.30, 0.17, 0.10, 0.4), [0, 0], {"seed": K.R, "closed": true})
	K.cable(k, [b * Vector3(0.012, -0.100, 0.003), b * Vector3(-0.030, -0.104, 0.010), b * Vector3(-0.085, -0.098, 0.0105), b * Vector3(-0.125, -0.0955, 0.0105)], 0.0027, Color(0.30, 0.17, 0.10), 5)
	K.cable(k, [b * Vector3(-0.140, -0.0960, 0.0150), b * Vector3(-0.120, -0.110, 0.0150), b * Vector3(-0.112, -0.124, 0.0130)], 0.0027, Color(0.30, 0.17, 0.10), 5)
	K.box(k, BODY, b * Vector3(-0.110, -0.1335, 0.0125), Vector3(0.020, 0.020, 0.012), 0.002, Color(0.30, 0.17, 0.10), P, 0.4)
	for s: float in [-0.0055, 0.0055]:
		K.box(k, BODY, b * Vector3(-0.110 + s, -0.1505, 0.0125), Vector3(0.0014, 0.016, 0.006), 0.0, K.GOLD, M, 0.7)
	# underneath: a dark board with its screws
	var u := K.face(Vector3(0, y - 0.212, 0.018), Vector3(0, -1, 0), Z)
	K.put(k, BODY, u * K.at(0, 0, -0.0006), K.rr(0.36, 0.18, 0.012, 3), [[0.0, 0.0], [0.0, 0.0024]], board.darkened(0.25), P, 0.1, {"bev": 0.0})
	K.louvers(k, u * K.at(0, 0, 0.0022), 0.20, 0.08, 9, board.darkened(0.25))


# ---------------------------------------------------------------- the tower

static func tower(k: Dictionary) -> void:
	var skin := Color(0.105, 0.107, 0.118)
	var mid := Color(0.19, 0.193, 0.21)
	var W := 0.224
	var y0 := 0.022
	var y1 := 0.508
	var ym := (y0 + y1) * 0.5
	var zf := 0.222
	var zb := -0.226
	# the shell: floor, lid, the shut side, and thin posts round the glass
	K.pod(k, BODY, Vector3(0, y0 + 0.009, -0.002), Vector3(W, 0.018, 0.448), 0.005, 0.002, skin, M, 0.25, Basis(), 3)
	K.pod(k, BODY, Vector3(0, y1 - 0.009, -0.002), Vector3(W, 0.018, 0.448), 0.005, 0.002, skin, M, 0.25, Basis(), 3)
	K.box(k, BODY, Vector3(W * 0.5 - 0.004, ym, -0.002), Vector3(0.008, y1 - y0 - 0.034, 0.444), 0.0015, skin, M, 0.25)
	K.box(k, BODY, Vector3(-W * 0.5 + 0.004, ym, zf - 0.010), Vector3(0.008, y1 - y0 - 0.034, 0.020), 0.001, skin, M, 0.25)
	K.box(k, BODY, Vector3(-W * 0.5 + 0.004, ym, zb + 0.008), Vector3(0.008, y1 - y0 - 0.034, 0.014), 0.001, skin, M, 0.25)
	# its feet: two runners on rubber, an ember line along each
	for s: float in [-1.0, 1.0]:
		K.pod(k, BODY, Vector3(s * 0.076, 0.0145, 0), Vector3(0.030, 0.017, 0.40), 0.004, 0.003, mid, M, 0.35, Basis(), 2)
		for z: float in [-0.17, 0.17]:
			K.rise(k, BODY, K.at(s * 0.076, 0, z), K.rr(0.024, 0.045, 0.006, 3), [[0.001, 0.0], [0.0, 0.001], [0.0, 0.0065]], K.BLACK, K.R)
		K.box(k, BODY, Vector3(s * 0.0912, 0.0145, 0), Vector3(0.0012, 0.0035, 0.36), 0.0, K.EMBER, P, 0.6)
	# the front: three fans, each in a ring of light, between two brushed cheeks
	for i in 3:
		var c := Vector3(0, 0.1155 + 0.149 * i, zf)
		var f := K.at(c.x, c.y, c.z)
		K.mount(k, f, 0.148, 0.0655, 0.026, Color(0.07, 0.071, 0.079), 0.35)
		K.hoop(k, LIT, f * K.at(0, 0, -0.0002), 0.0690, 0.0030, 0.0022, 32, 1.05 + 0.25 * i)
		K.blades(k, "fan%d" % i, f * K.at(0, 0, -0.013), 0.0635, 9, 0.016, 0.05 + 0.25 * i)
		K.guard(k, f * K.at(0, 0, -0.0016), 0.0660, 3, 20, Color(0.15, 0.152, 0.165), 0.0010)
		K.turned(k, BODY, f * K.at(0, 0, 0.0002), [[0.0145, -0.001], [0.0145, 0.0016], [0.0130, 0.0024], [0.0, 0.0024]], 14, mid, M, 0.5)
		K.mark(k, BODY, f * K.at(0, 0, 0.0028), 0.0165, K.GOLD, K.EMBER, M, 0.8, 0.0007)
		for e: Array in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
			K.screw(k, f * K.at(float(e[0]) * 0.0655, float(e[1]) * 0.0655, 0), 0.0034, float(e[0]) * 1.3 + float(e[1]) * 0.7 + i, K.DARK_STEEL)
	for s: float in [-1.0, 1.0]:
		K.pod(k, BODY, Vector3(s * 0.0925, ym, zf - 0.006), Vector3(0.035, 0.034, y1 - y0 - 0.036), 0.008, 0.001, mid, M, 0.35, UP, 4)
		for j in 3:
			K.box(k, BODY, Vector3(s * (0.082 + j * 0.0065), ym, zf + 0.0108), Vector3(0.0016, y1 - y0 - 0.07, 0.0014), 0.0, skin, P, 0.1)
	# inside: the tray, the board and all that is plugged into it, seen through the glass
	var tray := K.face(Vector3(0.0995, 0.305, -0.055), -X)      # (x along it goes to the front)
	K.box(k, BODY, Vector3(0.1015, ym, -0.01), Vector3(0.004, y1 - y0 - 0.036, 0.42), 0.0, Color(0.05, 0.05, 0.056), P, 0.2)
	K.put(k, BODY, tray, SW._rect(0.270, 0.292), [[0.0, 0.0], [0.0, 0.004]], Color(0.075, 0.105, 0.095), K.PCB, 0.3, {"bev": 0.0, "metres": true})
	var bd := tray * K.at(0, 0, 0.0042)
	# (sinks on the board, a cooler with its own fan, four sticks of memory, a long card with our name)
	for e: Array in [[-0.100, 0.115, 0.050, 0.020], [-0.108, 0.062, 0.022, 0.080], [0.060, -0.060, 0.050, 0.040]]:
		K.put(k, BODY, bd * K.at(e[0], e[1], 0), K.rr(e[2], e[3], 0.003, 2), [[0.0, 0.0], [0.0, 0.016], [0.002, 0.018]], mid, M, 0.4, {"bev": 0.0})
		for j in 5:
			var long: bool = float(e[3]) > float(e[2])
			var step := (float(e[3]) if long else float(e[2])) / 5.0
			K.box(k, BODY, bd * Vector3(float(e[0]) + (0.0 if long else (j - 2.0) * step), float(e[1]) + ((j - 2.0) * step if long else 0.0), 0.0195), Vector3(float(e[2]) * 0.9 if long else 0.0032, 0.0032 if long else float(e[3]) * 0.9, 0.003), 0.0, mid, M, 0.4, bd.basis)
	for i in 4:
		var mx := 0.044 + i * 0.0125
		K.box(k, BODY, bd * Vector3(mx, 0.066, 0.017), Vector3(0.0042, 0.130, 0.034), 0.0, Color(0.13, 0.13, 0.145), M, 0.4, bd.basis)
		K.strip(k, LIT, bd * K.at(mx, 0.066, 0.0342), [Vector2(0, -0.064), Vector2(0, -0.021), Vector2(0, 0.021), Vector2(0, 0.064)], 0.0034, 0.0030, 1.4, i * 0.06, 0.5 + i * 0.06)
	for i in 11:
		K.box(k, BODY, bd * Vector3(-0.022, 0.0190 + i * 0.0090, 0.052), Vector3(0.056, 0.0014, 0.090), 0.0, Color(0.62, 0.64, 0.68), M, 0.6, bd.basis)
	for i in 4:
		S.pipe(k, BODY, [bd * Vector3(-0.040 + i * 0.012, 0.010, 0.040 + (i % 2) * 0.022), bd * Vector3(-0.040 + i * 0.012, 0.1185, 0.040 + (i % 2) * 0.022)], 0.0026, 6, Color(K.COPPER.r, K.COPPER.g, K.COPPER.b, 0.8), [0, 2], {"seed": M})
	K.put(k, BODY, bd * K.at(-0.022, 0.0655, 0.097), K.rr(0.060, 0.106, 0.004, 2), [[0.0, -0.002], [0.0, 0.002], [0.001, 0.003]], skin, M, 0.5, {"bev": 0.0})
	K.mark(k, LIT, bd * K.at(-0.022, 0.0655, 0.1004), 0.034, Color(1.0, 0.76, 0.28), Color(1.0, 0.30, 0.12), 2.1, 0.0, 0.0006)
	var cool := K.at(bd.origin.x - 0.052, bd.origin.y + 0.0655, -0.055 + 0.022)
	K.mount(k, cool, 0.098, 0.0450, 0.016, Color(0.07, 0.071, 0.079), 0.35, 20)
	K.hoop(k, LIT, cool * K.at(0, 0, -0.0002), 0.0466, 0.0020, 0.0016, 24, 1.6)
	K.blades(k, "fan3", cool * K.at(0, 0, -0.008), 0.0435, 9, 0.011, 0.6)
	# the card
	var g := Vector3(0.030, 0.2235, -0.088)
	K.pod(k, BODY, g, Vector3(0.118, 0.040, 0.262), 0.006, 0.003, Color(0.15, 0.152, 0.168), P, 0.45, Basis(), 1)
	K.box(k, BODY, g + Vector3(0, 0.0212, 0), Vector3(0.112, 0.0022, 0.256), 0.0, mid, M, 0.45)
	var edge := K.face(g + Vector3(-0.0594, 0, 0), -X)
	K.words(k, LIT, edge * K.at(0.012, 0.002, 0.0006), "HELLFIRE 666", 0.0125, 0.15, Color(1.0, 0.45, 0.14), 2.3, 0.0)
	K.strip(k, LIT, edge * K.at(0, -0.0145, 0), [Vector2(-0.120, 0), Vector2(-0.04, 0), Vector2(0.04, 0), Vector2(0.120, 0)], 0.0016, 0.0014, 1.1)
	for i in 2:
		var u := K.face(g + Vector3(0, -0.0202, -0.062 + i * 0.124), -Y, Z)
		K.turned(k, BODY, u, [[0.052, -0.0004], [0.052, 0.0012], [0.050, 0.0018], [0.048, 0.0006]], 18, mid, M, 0.5)
		K.put(k, BODY, u, K.circle(0.0485, 16), [[0.0, 0.0], [0.0, 0.0006]], K.SOOT, P, 0.0, {"bev": 0.0})
	# the shroud over the power supply, with our mark; sleeved leads up to the board; two drives
	K.box(k, BODY, Vector3(-0.002, 0.0815, -0.028), Vector3(0.196, 0.083, 0.386), 0.002, Color(0.085, 0.086, 0.096), M, 0.25)
	var sh := K.face(Vector3(-0.1002, 0.0815, -0.05), -X)
	K.mark(k, BODY, sh * K.at(0, 0, 0.0002), 0.050, K.GOLD, K.EMBER, M, 0.7, 0.0010)
	K.words(k, BODY, sh * K.at(0.088, -0.001, 0.0006), "HEREAFTER", 0.0125, 0.12, Color(0.55, 0.56, 0.60), M, 0.6)
	K.louvers(k, sh * K.at(-0.098, 0, 0.0002), 0.080, 0.046, 6, Color(0.085, 0.086, 0.096), M, 0.25, 0.5, 0.0018)
	for i in 5:
		var z := 0.098 + i * 0.0048
		K.cable(k, [Vector3(0.050, 0.122, z), Vector3(0.028, 0.170, z + 0.002), Vector3(0.034, 0.235, z - 0.001), Vector3(0.066, 0.272, z - 0.010), Vector3(0.090, 0.280, z - 0.026)], 0.0021, K.EMBER if i % 2 == 0 else K.BLACK.lightened(0.05), 4, 3)
	for i in 2:
		K.cable(k, [Vector3(0.030 + i * 0.005, 0.122, 0.070), Vector3(-0.012 + i * 0.005, 0.150, 0.072), Vector3(-0.004 + i * 0.005, 0.196, 0.058), Vector3(0.020 + i * 0.005, 0.2235, 0.044)], 0.0021, K.EMBER if i % 2 == 1 else K.BLACK.lightened(0.05), 4, 3)
	# the glass, held by four thumbscrews
	K.flat(k, K.GLASS, K.face(Vector3(-W * 0.5 - 0.0032, ym, -0.002), -X), 0.440, y1 - y0 - 0.012, Color(0.10, 0.10, 0.12), 0.0, 0.16)
	var gl := K.face(Vector3(-W * 0.5 - 0.0008, ym, -0.002), -X)
	K.frame(k, BODY, gl, SW._rect(0.443, y1 - y0 - 0.009), 0.0065, 0.0022, 0.0020, K.SOOT, P, 0.6, 0.0006)
	for e: Array in [[-0.207, -0.224], [0.207, -0.224], [-0.207, 0.224], [0.207, 0.224]]:
		K.turned(k, BODY, gl * K.at(e[0], e[1], 0.002), [[0.0066, 0.0], [0.0066, 0.0040], [0.0056, 0.0052], [0.0030, 0.0052], [0.0, 0.0044]], 10, K.GOLD, M, 0.8)
	# the shut side: brushed, our mark pressed into it, a field of holes low down
	var sd := K.face(Vector3(W * 0.5 - 0.0002, ym, -0.002), X)
	K.put(k, BODY, sd * K.at(0, 0, -0.0004), SW._rect(0.424, 0.436), [[0.0, 0.0], [0.0006, 0.0022], [0.0026, 0.0032]], skin.lightened(0.03), M, 0.3, {"bev": 0.0})
	K.mark(k, BODY, sd * K.at(0, 0.045, 0.0027), 0.150, mid.lightened(0.10), mid.lightened(0.02), M, 0.6, 0.0016)
	K.put(k, BODY, sd * K.at(0, -0.150, 0.0027), K.rr(0.34, 0.085, 0.008, 3), [[0.0, 0.0], [0.0, 0.0008]], mid.darkened(0.1), K.H, 0.45, {"bev": 0.0, "metres": true})
	K.frame(k, BODY, sd * K.at(0, -0.150, 0.0024), K.rr(0.348, 0.093, 0.010, 3), 0.004, 0.0022, 0.0014, skin, M, 0.4, 0.0006)
	for e: Array in [[-0.203, -0.209], [0.203, -0.209], [-0.203, 0.209], [0.203, 0.209]]:
		K.screw(k, sd * K.at(e[0], e[1], 0.0024), 0.0042, float(e[0]) * 9.0 + float(e[1]))
	# the lid: a vent, a round button in a halo, two sockets and two jacks
	var li := K.face(Vector3(0, y1, -0.002), Y, -Z)
	K.put(k, BODY, li * K.at(0, 0.040, -0.0004), K.rr(0.170, 0.300, 0.010, 3), [[0.0, 0.0], [0.0, 0.0012]], mid, K.H, 0.35, {"bev": 0.0, "metres": true})
	K.frame(k, BODY, li * K.at(0, 0.040, -0.0006), K.rr(0.178, 0.308, 0.013, 3), 0.005, 0.0030, 0.0016, skin, M, 0.4, 0.0008)
	var pw := li * K.at(0.066, -0.175, 0)
	K.turned(k, BODY, pw, [[0.0155, -0.0004], [0.0155, 0.0012], [0.0140, 0.0020], [0.0132, 0.0010]], 24, mid, M, 0.5)
	K.hoop(k, LIT, pw * K.at(0, 0, 0.0006), 0.0113, 0.0020, 0.0014, 22, 7.3)
	K.turned(k, BODY, pw, [[0.0092, 0.0], [0.0092, 0.0026], [0.0080, 0.0034], [0.0, 0.0030]], 14, K.STEEL, M, 0.7)
	for i in 2:
		K.port(k, li * K.at(0.026 - i * 0.022, -0.175, 0), 0.0150, 0.0066, true, Color(0.62, 0.40, 0.16))
		K.jack(k, li * K.at(-0.024 - i * 0.015, -0.175, 0), 0.0044)
	K.lamp(k, li * K.at(-0.060, -0.175, 0), 0.0022, Color(1.0, 0.42, 0.10), 3.4, 0.0)
	# the back: made of pieces round the hole its fan sits in
	var bz := zb + 0.005
	var hole := Vector3(-0.030, 0.406, bz - 0.005)
	for e: Array in [[-0.1035, 0.406, 0.013, 0.134], [0.0715, 0.406, 0.069, 0.134], [0.0, 0.4815, 0.208, 0.017], [0.0, 0.1845, 0.208, 0.309]]:
		K.box(k, BODY, Vector3(e[0], e[1], bz), Vector3(e[2], e[3], 0.010), 0.0, mid, M, 0.3)
	var bf := K.face(hole, -Z)
	K.mount(k, bf, 0.134, 0.058, 0.024, Color(0.12, 0.121, 0.133), 0.3, 28)
	K.blades(k, "fan4", bf * K.at(0, 0, -0.012), 0.056, 7, 0.015, 0.75)
	K.guard(k, bf * K.at(0, 0, 0.0004), 0.0585, 3, 18, Color(0.40, 0.41, 0.44), 0.0011)
	for e: Array in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
		K.screw(k, bf * K.at(float(e[0]) * 0.0565, float(e[1]) * 0.0565, 0), 0.0036, float(e[0]) + float(e[1]) * 0.4)
	var io := K.face(Vector3(0.074, 0.392, zb), -Z)      # (its sockets, in a plate, each kind in a row)
	K.put(k, BODY, io, K.rr(0.047, 0.150, 0.002, 1), [[0.0, 0.0], [0.0, 0.0014], [0.0008, 0.002]], Color(0.09, 0.091, 0.10), P, 0.4, {"bev": 0.0})
	for i in 4:
		K.port(k, io * K.at(-0.010, 0.064 - i * 0.0125, 0.002), 0.0145, 0.0068, true, Color(0.42, 0.18, 0.12) if i > 1 else K.STEEL)
		K.port(k, io * K.at(0.011, 0.064 - i * 0.0125, 0.002), 0.0145, 0.0068, true, K.STEEL)
	K.port(k, io * K.at(-0.008, 0.004, 0.002), 0.0165, 0.0140, true)
	K.port(k, io * K.at(0.012, 0.004, 0.002), 0.0175, 0.0062, true)
	for i in 6:
		K.jack(k, io * K.at(-0.0085 + (i % 2) * 0.017, -0.020 - (i / 2) * 0.0165, 0.002), 0.0052, [Color(0.25, 0.62, 0.36), Color(0.82, 0.40, 0.55), Color(0.28, 0.46, 0.80), Color(0.72, 0.50, 0.20), Color(0.20, 0.20, 0.22), Color(0.68, 0.68, 0.70)][i], P)
	for i in 6:      # (the covers of what could still be plugged in; the second is the card's)
		var sl := K.face(Vector3(-0.012, 0.305 - i * 0.0225, zb), -Z)
		K.put(k, BODY, sl, K.rr(0.122, 0.0172, 0.002, 1), [[0.0, 0.0], [0.0, 0.0012], [0.0006, 0.0018]], K.DARK_STEEL if i != 2 and i != 3 else K.STEEL, M, 0.4, {"bev": 0.0})
		K.put(k, BODY, sl * K.at(0.069, 0, -0.0002) * K.turn(i * 0.9), K.circle(0.0036, 6), [[0.0, 0.0], [0.0006, 0.0016]], K.STEEL, M, 0.6, {"bev": 0.0})
		if i == 3:
			for j in 4:
				K.port(k, sl * K.at(-0.042 + j * 0.025, 0, 0.0018), 0.0170, 0.0068)
		else:
			for j in 6:
				K.flat(k, BODY, sl * K.at(-0.040 + j * 0.016, 0, 0.0022), 0.0115, 0.0045, K.SOOT, P, 0.0)
	var ps := K.face(Vector3(-0.006, 0.0885, zb), -Z)
	K.put(k, BODY, ps, K.rr(0.158, 0.078, 0.003, 2), [[0.0, 0.0], [0.0, 0.0016], [0.001, 0.0026]], Color(0.09, 0.091, 0.10), M, 0.35, {"bev": 0.0})
	K.put(k, BODY, ps * K.at(0.026, 0, 0.0026), K.rr(0.092, 0.062, 0.004, 2), [[0.0, 0.0], [0.0, 0.0006]], K.DARK_STEEL, K.H, 0.30, {"bev": 0.0, "metres": true})
	K.inlet(k, ps * K.at(-0.050, 0.014, 0.0026))
	K.put(k, BODY, ps * K.at(-0.050, -0.018, 0.0026), K.rr(0.026, 0.017, 0.002, 2), [[0.0, 0.0], [0.0, 0.0018], [0.0015, 0.0024]], K.BLACK, P, 0.5, {"bev": 0.0})
	K.box(k, BODY, ps * Vector3(-0.050, -0.018, 0.0044), Vector3(0.019, 0.011, 0.003), 0.0006, K.EMBER, P, 0.6, ps.basis * Basis(Y, 0.16))
	K.box(k, BODY, ps * Vector3(-0.050, 0.014, 0.013), Vector3(0.025, 0.018, 0.018), 0.002, K.BLACK, P, 0.35)
	K.cable(k, [ps * Vector3(-0.050, 0.007, 0.018), ps * Vector3(-0.052, -0.022, 0.0235), ps * Vector3(-0.060, -0.055, 0.020), ps * Vector3(-0.060, -0.074, 0.014)], 0.0036)
	K.sticker(k, K.face(Vector3(-0.030, 0.1470, zb), -Z) * K.at(0, 0, 0.0006), 0.070, 0.030, 0.62)
	# underneath: a filter that slides out
	var un := K.face(Vector3(0, y0, 0), -Y, Z)
	K.put(k, BODY, un * K.at(0, -0.04, -0.0004), K.rr(0.110, 0.260, 0.006, 3), [[0.0, 0.0], [0.0, 0.0016]], mid, K.H, 0.1, {"bev": 0.0, "metres": true})
	K.frame(k, BODY, un * K.at(0, -0.04, -0.0004), K.rr(0.118, 0.268, 0.008, 3), 0.005, 0.0026, 0.0016, K.BLACK, P, 0.4, 0.0006)


# ---------------------------------------------------------------- the old computer, on its desk mat

static func computer(k: Dictionary) -> void:
	var beige := Color(0.80, 0.755, 0.645)
	var buff := Color(0.665, 0.610, 0.495)
	var brown := Color(0.29, 0.225, 0.17)
	# the mat: dark felt on rubber with a stitched edge
	K.rise(k, BODY, K.at(0, 0, 0), K.rr(0.60, 0.58, 0.022, 5), [[0.0, 0.0], [0.0, 0.0026], [0.0012, 0.0040]], Color(0.155, 0.085, 0.10), K.C, 0.2, {"bev": 0.0, "metres": true})
	var mt := K.face(Vector3(0, 0.0040, 0), Y, -Z)
	var hem := []
	for e: Array in SW._soft_rect(0.582, 0.562, 0.015, 5):
		hem.append(e[0])
	K.stroke(k, BODY, mt * K.at(0, 0, 0.0004), hem, 0.0011, K.GOLD, P, 0.3, true)
	K.mark(k, BODY, mt * K.at(0.228, -0.252, 0.0002), 0.036, K.GOLD, K.EMBER, P, 0.3, 0.0004)
	# the box: drives, a red switch, a badge, slots to breathe through
	var y := 0.0040
	for e: Array in [[-0.17, -0.25], [0.17, -0.25], [-0.17, 0.02], [0.17, 0.02]]:
		K.rise(k, BODY, K.at(e[0], y - 0.0004, e[1]), K.circle(0.011, 10), [[0.0, 0.0], [0.0, 0.008]], K.BLACK, K.R)
	y += 0.006
	var bx := K.at(0, y + 0.051, -0.281)
	K.put(k, BODY, bx, K.rr(0.41, 0.102, 0.010, 4), [[0.006, 0.0], [0.001, 0.002], [0.0, 0.006], [0.0, 0.318], [0.0006, 0.3192], [0.0006, 0.3208], [0.0, 0.322], [0.0, 0.340], [0.002, 0.3452], [0.006, 0.3470], [0.010, 0.3472]], beige, P, 0.22, {"foot": true, "bev": 0.0})
	var bf := bx * K.at(0, 0, 0.3472)
	for i in 2:
		var d := bf * K.at(0.095, 0.021 - i * 0.040, 0)
		K.put(k, BODY, d, K.rr(0.170, 0.034, 0.003, 2), [[0.0, -0.0004], [0.0, 0.0014], [0.0014, 0.0022], [0.0044, 0.0022], [0.0050, 0.0008]], buff, P, 0.3, {"bev": 0.0})
		K.put(k, BODY, d * K.at(0, 0, 0.0008), K.rr(0.158, 0.022, 0.002, 2), [[0.0, 0.0], [0.0, 0.0006]], brown.darkened(0.3), P, 0.35, {"bev": 0.0})
		K.flat(k, BODY, d * K.at(-0.012, 0.002, 0.0018), 0.122, 0.0032, K.SOOT, P, 0.0)
		K.box(k, BODY, d * Vector3(0.026, 0.002, 0.0054), Vector3(0.008, 0.019, 0.008), 0.0015, buff.lightened(0.1), P, 0.4)
		K.lamp(k, d * K.at(-0.068, -0.0055, 0.0014), 0.0022, Color(1.0, 0.28, 0.10), 3.2 + i * 0.4, 0.0)
	K.box(k, BODY, (bf * Vector3(0.080, 0.0232, 0.0062)), Vector3(0.090, 0.0014, 0.020), 0.0, Color(0.10, 0.10, 0.12), P, 0.4)      # (a disk half in the top one)
	K.flat(k, BODY, bf * K.at(0.080, 0.0232, 0.0) * K.turn(-PI * 0.5, X) * K.at(0, -0.0082, 0.0011), 0.056, 0.013, Color(0.93, 0.90, 0.80), P, 0.3)
	K.louvers(k, bf * K.at(-0.118, -0.022, 0), 0.122, 0.036, 8, beige, P, 0.22, 0.52, 0.0022)
	K.put(k, BODY, bf * K.at(-0.126, 0.026, -0.0003), K.rr(0.104, 0.020, 0.002, 2), [[0.0, 0.0], [0.0, 0.0014], [0.0008, 0.002]], brown, P, 0.6, {"bev": 0.0})
	K.mark(k, BODY, bf * K.at(-0.166, 0.0262, 0.0018), 0.0145, K.GOLD, K.EMBER, M, 0.7, 0.0008)
	K.words(k, BODY, bf * K.at(-0.118, 0.0260, 0.0024), "HEREAFTER 666", 0.0072, 0.078, Color(0.92, 0.84, 0.66))
	K.lamp(k, bf * K.at(-0.052, 0.026, 0), 0.0030, Color(0.45, 1.0, 0.35), 0.1, 0.0)
	var sw := K.face(Vector3(0.2050, y + 0.060, -0.05), X)
	K.put(k, BODY, sw, K.rr(0.040, 0.030, 0.003, 2), [[0.0, -0.0004], [0.0, 0.0020], [0.0014, 0.0030], [0.0050, 0.0030], [0.0056, 0.0010]], brown, P, 0.4, {"bev": 0.0})
	K.box(k, BODY, sw * Vector3(0, 0, 0.0038), Vector3(0.026, 0.0165, 0.0050), 0.001, K.EMBER, P, 0.6, sw.basis * Basis(X, 0.14))
	for s: float in [-1.0, 1.0]:
		K.louvers(k, K.face(Vector3(s * 0.2050, y + 0.045, -0.19), X * s), 0.110, 0.052, 7, beige, P, 0.22, 0.5, 0.0020)
	# the screen on its swivel
	y += 0.102
	K.turned(k, BODY, K.face(Vector3(0, y - 0.001, -0.105), Y, Z), [[0.088, 0.0], [0.086, 0.007], [0.080, 0.010], [0.062, 0.012], [0.054, 0.020], [0.054, 0.026]], 30, buff, P, 0.25)
	y += 0.022
	var h := 0.284
	var tv := K.at(0, y + h * 0.5, -0.060)
	K.put(k, BODY, tv, K.rr(0.350, h, 0.018, 5), [[0.0012, 0.0], [0.0, 0.004], [0.0, 0.088], [0.0006, 0.0892], [0.0006, 0.0908], [0.0, 0.092], [0.0, 0.118], [0.002, 0.1232], [0.006, 0.125], [0.014, 0.125], [0.018, 0.121]], beige, P, 0.22, {"foot": true, "bev": 0.0})
	var tf := tv * K.at(0, 0.014, 0.121)
	K.put(k, BODY, tf, K.rr(0.300, 0.222, 0.030, 5), [[0.0, -0.0004], [0.0, 0.0030], [0.003, 0.0042], [0.006, 0.0030], [0.022, -0.0002]], brown.darkened(0.25), P, 0.45, {"bev": 0.0})
	K.put(k, BODY, tf, SW._rect(0.262, 0.186), [[0.0, 0.0], [0.0, 0.0004]], K.SOOT, P, 0.2, {"bev": 0.0})      # (dark behind the corners of the tube)
	K.screen(k, tf * K.at(0, 0, 0.0028), 0.2560, 0.1840, 2, 0.013, 0.04)
	var ch := tv * K.at(0, -0.1165, 0.1212)
	K.put(k, BODY, ch * K.at(0, 0, -0.0005), K.rr(0.300, 0.022, 0.004, 2), [[0.0, 0.0], [0.0, 0.0016], [0.001, 0.0024]], buff, P, 0.3, {"bev": 0.0})
	K.words(k, BODY, ch * K.at(-0.100, 0, 0.0024), "HEREAFTER", 0.0076, 0.08, brown)
	for i in 3:
		K.turned(k, BODY, ch * K.at(0.046 + i * 0.024, 0, 0.0018), [[0.0080, 0.0], [0.0076, 0.0060], [0.0066, 0.0070], [0.0, 0.0070]], 14, brown, P, 0.5)
		K.box(k, BODY, ch * Vector3(0.046 + i * 0.024 + 0.002 * (i - 1.0), 0.0035, 0.0092), Vector3(0.0010, 0.0050, 0.0010), 0.0, K.INK)
	K.lamp(k, ch * K.at(0.130, 0, 0.0018), 0.0028, Color(1.0, 0.62, 0.14), 0.2, 0.0)
	# its tapering back, louvered on top, with sockets and what it says
	var tb := K.face(tv.origin, -Z)
	K.put(k, BODY, tb * K.at(0, 0.002, -0.0010), K.rr(0.326, h - 0.022, 0.016, 4), [[0.0, 0.0], [0.002, 0.030], [0.030, 0.105], [0.052, 0.150], [0.056, 0.1545], [0.062, 0.156]], beige.darkened(0.03), P, 0.18, {"bev": 0.0})
	K.louvers(k, K.face(Vector3(0, y + h - 0.0095, -0.078), Vector3(0, 1.0, -0.05).normalized(), -Z), 0.22, 0.030, 5, beige.darkened(0.05), P, 0.2, 0.5, 0.0022)
	var te := tb * K.at(0, 0.002, 0.155)
	K.sticker(k, te * K.at(0.030, 0.022, 0.0006), 0.078, 0.042, 0.13)
	K.louvers(k, te * K.at(-0.052, 0.022, 0), 0.052, 0.052, 7, beige.darkened(0.05), P, 0.2, 0.5, 0.0018)
	K.inlet(k, te * K.at(-0.046, -0.038, 0))
	K.port(k, te * K.at(0.020, -0.038, 0), 0.032, 0.011, false)
	K.box(k, BODY, te * Vector3(0.020, -0.038, 0.0105), Vector3(0.036, 0.015, 0.020), 0.002, buff, P, 0.3)
	var back := K.face(Vector3(0, y - 0.022 - 0.051, -0.281), -Z)
	K.cable(k, [te * Vector3(0.020, -0.042, 0.018), te * Vector3(0.022, -0.075, 0.026), te * Vector3(0.036, -0.13, 0.030), back * Vector3(0.050, 0.012, 0.018), back * Vector3(0.052, 0.006, 0.010)], 0.0042, buff)
	K.cable(k, [te * Vector3(-0.046, -0.038, 0.002), te * Vector3(-0.046, -0.050, 0.018), te * Vector3(-0.060, -0.115, 0.026), back * Vector3(-0.100, 0.026, 0.012), back * Vector3(-0.110, 0.022, 0.004)], 0.0036)
	# behind the box: slots, sockets, a plate, screws
	K.put(k, BODY, back * K.at(0, 0, -0.0002), K.rr(0.392, 0.086, 0.006, 3), [[0.0, 0.0], [0.0, 0.0012]], Color(0.66, 0.655, 0.63), M, 0.25, {"bev": 0.0})
	var pb := back * K.at(0, 0, 0.0012)
	for i in 5:
		K.put(k, BODY, pb * K.at(0.080 + i * 0.021, 0.004, 0), K.rr(0.0155, 0.070, 0.002, 1), [[0.0, 0.0], [0.0, 0.0010], [0.0006, 0.0014]], K.STEEL, M, 0.35, {"bev": 0.0})
		K.screw(k, pb * K.at(0.080 + i * 0.021, 0.0345, 0.0008), 0.0030, i * 0.8)
	K.port(k, pb * K.at(0.080, -0.006, 0.0014), 0.0095, 0.038, false)
	K.port(k, pb * K.at(0.101, -0.010, 0.0014), 0.0095, 0.030, false)
	K.box(k, BODY, pb * Vector3(0.050, 0.004, 0.006), Vector3(0.018, 0.034, 0.014), 0.002, buff, P, 0.3)
	K.put(k, BODY, pb * K.at(-0.120, 0.0, 0), K.rr(0.110, 0.072, 0.004, 2), [[0.0, 0.0], [0.0, 0.0014]], K.DARK_STEEL, M, 0.3, {"bev": 0.0})
	K.inlet(k, pb * K.at(-0.152, 0.020, 0.0014))
	K.turned(k, BODY, pb * K.at(-0.104, -0.002, 0.0014), [[0.032, 0.0], [0.032, 0.0014], [0.030, 0.0018], [0.0285, 0.0004]], 22, K.STEEL, M, 0.4)
	K.put(k, BODY, pb * K.at(-0.104, -0.002, 0.0014), K.circle(0.029, 18), [[0.0, 0.0], [0.0, 0.0005]], K.SOOT, P, 0.0, {"bev": 0.0})
	K.guard(k, pb * K.at(-0.104, -0.002, 0.0026), 0.029, 3, 18, K.STEEL, 0.0009)
	for i in 2:
		K.jack(k, pb * K.at(0.010 - i * 0.020, -0.024, 0), 0.0068, Color(0.30, 0.30, 0.32), P)
	K.sticker(k, pb * K.at(0.0, 0.016, 0.0006), 0.070, 0.036, 0.84)
	for e: Array in [[-0.187, 0.034], [0.187, 0.034], [-0.187, -0.034], [0.187, -0.034]]:
		K.screw(k, pb * K.at(e[0], e[1], -0.0002), 0.0034, float(e[0]) * 8.0)
	# the keyboard: a wedge, two kinds of key and one red one; its curly lead
	var kb := Transform3D(Basis(X, 0.085), Vector3(-0.072, 0.0160, 0.178))
	K.put(k, BODY, Transform3D(kb.basis, kb.origin) * Transform3D(Basis(X, -PI * 0.5), Vector3(0, -0.0085, 0)), K.rr(0.402, 0.160, 0.010, 4), [[0.001, 0.0], [0.0, 0.001], [0.0, 0.013], [0.0012, 0.0162], [0.004, 0.0175], [0.0078, 0.0175], [0.0086, 0.0145]], beige, P, 0.22, {"foot": true, "bev": 0.0})
	var kf := kb * K.face(Vector3(0, 0.0060, 0.0), Y, -Z)
	K.put(k, BODY, kf * K.at(0, 0, -0.0002), SW._rect(0.383, 0.141), [[0.0, 0.0], [0.0, 0.0006]], brown.darkened(0.45), P, 0.1, {"bev": 0.0})
	keys(k, kf * K.at(0, -0.006, 0.0004), 0.0248, 0.0235, 0.0125, 0.0024, 0.0028, beige.lightened(0.12), buff, K.EMBER, brown.darkened(0.3), 0.25)
	K.box(k, BODY, kf * Vector3(-0.120, 0.0610, 0.0016), Vector3(0.126, 0.008, 0.002), 0.0, buff, P, 0.3, kf.basis)
	K.words(k, BODY, kf * K.at(-0.120, 0.0610, 0.0030), "HEREAFTER", 0.0054, 0.09, brown)
	for i in 3:
		K.lamp(k, kf * K.at(0.130 + i * 0.016, 0.0610, 0.0006), 0.0017, Color(0.45, 1.0, 0.35), [0.0, 0.0, 3.7][i], 0.0)
	for s: float in [-1.0, 1.0]:      # (little legs at the back)
		K.box(k, BODY, Vector3(-0.072 + s * 0.16, 0.0085, 0.112), Vector3(0.022, 0.0088, 0.006), 0.001, buff, P, 0.3)
	var coil := []
	for i in 61:
		var u := i / 60.0
		var a := u * TAU * 10.0
		var c := Vector3(-0.150 + 0.018 * sin(u * PI), 0.0135 + 0.003 * sin(u * PI), lerpf(0.086, 0.070, u)) + Vector3(lerpf(-0.045, 0.045, u), 0, 0)
		coil.append(c + Vector3(0, cos(a) * 0.0058, sin(a) * 0.0058))
	S.pipe(k, BODY, coil, 0.0018, 4, Color(buff.r, buff.g, buff.b, 0.3), [2, 2], {"seed": K.R})
	K.cable(k, [coil[0], Vector3(-0.222, 0.012, 0.090), Vector3(-0.216, 0.014, 0.100), Vector3(-0.205, 0.0165, 0.1035)], 0.0018, buff, 4)
	K.cable(k, [coil[60], Vector3(-0.080, 0.011, 0.074), Vector3(-0.060, 0.014, 0.070), Vector3(-0.058, 0.018, 0.0655)], 0.0018, buff, 4)
	# the mouse, one big button, its lead back to the box
	var mo := K.at(0.226, 0.0044, 0.175)
	K.rise(k, BODY, mo, K.rr(0.060, 0.098, 0.018, 5), [[0.001, 0.0], [0.0, 0.002], [0.001, 0.016], [0.004, 0.023], [0.010, 0.0275], [0.018, 0.0292], [0.020, 0.0293]], beige, P, 0.25, {"bev": 0.0})
	K.rise(k, BODY, mo * K.at(0, 0.0288, -0.026), K.rr(0.034, 0.028, 0.005, 3), [[0.0, 0.0], [0.0, 0.0016], [0.0014, 0.0026]], K.EMBER, P, 0.45, {"bev": 0.0})
	K.box(k, BODY, mo * Vector3(0, 0.0150, 0.0), Vector3(0.0604, 0.0012, 0.0984), 0.0, brown, P, 0.2)
	K.cable(k, [mo * Vector3(0, 0.010, -0.047), mo * Vector3(0.002, 0.006, -0.062), mo * Vector3(0.012, 0.0032, -0.085), mo * Vector3(0.022, 0.0030, -0.125), mo * Vector3(0.012, 0.0032, -0.165), Vector3(0.216, 0.030, -0.012), Vector3(0.2065, 0.036, -0.020)], 0.0020, buff, 5)


# ---------------------------------------------------------------- the laptop, open

static func laptop(k: Dictionary) -> void:
	var skin := Color(0.80, 0.735, 0.655)      # (champagne)
	var dark := Color(0.082, 0.080, 0.090)
	var W := 0.400
	var D := 0.272
	var zc := 0.036
	# the base on four pads, vents and screws underneath
	var u := K.face(Vector3(0, 0.0040, zc), -Y, Z)
	for e: Array in [[-0.168, -0.112], [0.168, -0.112], [-0.168, 0.112], [0.168, 0.112]]:
		K.rise(k, BODY, K.at(e[0], 0, zc + float(e[1])), K.rr(0.034, 0.010, 0.005, 3), [[0.0008, 0.0], [0.0, 0.001], [0.0, 0.0045]], K.BLACK, K.R)
		K.screw(k, u * K.at(float(e[0]) * 1.10, float(e[1]) * 0.86, -0.0002), 0.0028, float(e[0]) * 20.0)
	K.rise(k, BODY, K.at(0, 0.0040, zc), K.rr(W, D, 0.014, 5), [[0.007, 0.0], [0.002, 0.002], [0.0, 0.006], [0.0, 0.0160], [0.0006, 0.0176], [0.002, 0.0182]], skin, M, 0.35, {"bev": 0.0})
	K.louvers(k, u * K.at(0, -0.066, -0.0002), 0.250, 0.040, 8, dark, P, 0.3, 0.5, 0.0014)
	K.sticker(k, u * K.at(0, 0.030, 0.0005), 0.080, 0.036, 0.41)
	K.words(k, BODY, u * K.at(0, 0.074, 0.0005), "HEREAFTER", 0.009, 0.1, dark)
	# the well the keys stand in, lit from below; a glass pad; a name
	var top := K.face(Vector3(0, 0.0222, zc), Y, -Z)
	K.put(k, BODY, top * K.at(0, 0.036, -0.0006), K.rr(0.338, 0.138, 0.005, 3), [[0.0, 0.0], [0.0, 0.0010]], dark.darkened(0.4), P, 0.2, {"bev": 0.0})
	K.frame(k, BODY, top * K.at(0, 0.036, -0.0006), K.rr(0.344, 0.144, 0.007, 3), 0.0030, 0.0019, 0.0010, skin.darkened(0.12), M, 0.7, 0.0005)
	for i in 5:
		K.pane(k, LIT, top * K.at(0, 0.0245 + (2 - i) * 0.0205, 0.0009), 0.330, 0.0200, Color(1.0, 0.52, 0.16), 0.3, 0.0)
	keys(k, top * K.at(0, 0.0245, 0.0010), 0.0218, 0.0205, 0.0042, 0.0034, 0.0006, dark, dark, K.EMBER, Color(0.90, 0.88, 0.84), 0.35)
	for i in 14:
		K.put(k, BODY, top * K.at(-0.1525 + i * 0.02346, 0.0868, 0.0010), SW._rect(0.0195, 0.0105), [[0.0, 0.0], [0.0006, 0.0036], [0.0014, 0.0042]], dark if i > 0 and i < 13 else Color(0.20, 0.19, 0.21), P, 0.35, {"bev": 0.0})
	K.put(k, BODY, top * K.at(0, -0.0815, -0.0004), K.rr(0.138, 0.086, 0.005, 3), [[0.0, 0.0], [0.0, 0.0008], [0.0004, 0.0010], [0.0012, 0.0008]], skin.darkened(0.10), M, 0.55, {"bev": 0.0})
	K.stroke(k, BODY, top * K.at(0, -0.0815, 0.0010), [Vector2(-0.066, -0.026), Vector2(0.066, -0.026)], 0.0004, skin.darkened(0.45))
	for s: float in [-1.0, 1.0]:
		K.put(k, BODY, top * K.at(s * 0.184, 0.036, -0.0003), K.rr(0.018, 0.120, 0.004, 2), [[0.0, 0.0], [0.0, 0.0006]], skin.darkened(0.18), K.H, 0.02, {"bev": 0.0, "metres": true})
	K.mark(k, BODY, top * K.at(-0.150, -0.094, 0.0002), 0.026, K.GOLD.darkened(0.25), K.EMBER, M, 0.8, 0.0006)
	K.sticker(k, top * K.at(0.152, -0.096, 0.0006), 0.036, 0.022, 0.77, Color(0.16, 0.13, 0.17))
	K.lamp(k, top * K.at(0.176, -0.0275, 0.0), 0.0019, Color(1.0, 0.80, 0.34), 0.0, 0.0)
	# its sides: sockets, a slot, jacks; a notch to open it by
	var l := K.face(Vector3(-W * 0.5, 0.0155, zc), -X)
	K.port(k, l * K.at(-0.100, 0, 0), 0.0135, 0.0056)
	K.port(k, l * K.at(-0.074, 0, 0), 0.0100, 0.0040)
	K.port(k, l * K.at(-0.052, 0, 0), 0.0100, 0.0040)
	K.jack(k, l * K.at(-0.030, 0, 0), 0.0030)
	var r := K.face(Vector3(W * 0.5, 0.0155, zc), X)
	K.port(k, r * K.at(0.098, 0, 0), 0.0160, 0.0062)
	K.port(k, r * K.at(0.072, 0, 0), 0.0135, 0.0056)
	K.put(k, BODY, r * K.at(0.030, 0, -0.0002), K.rr(0.030, 0.0030, 0.0012, 1), [[0.0, 0.0], [0.0, 0.0005]], K.SOOT, P, 0.0, {"bev": 0.0})
	K.put(k, BODY, K.face(Vector3(0, 0.0190, zc + D * 0.5), Z) * K.at(0, 0, -0.0004), K.rr(0.060, 0.0044, 0.0020, 2), [[0.0, 0.0], [0.0, 0.0007]], skin.darkened(0.45), M, 0.5, {"bev": 0.0})
	# the lid, on a long hinge
	var hz := zc - D * 0.5 + 0.010
	S.pipe(k, BODY, [Vector3(-0.150, 0.0235, hz - 0.003), Vector3(0.150, 0.0235, hz - 0.003)], 0.0068, 12, Color(dark.r, dark.g, dark.b, 0.5), [1, 1], {"seed": P})
	for s: float in [-1.0, 1.0]:
		S.pipe(k, BODY, [Vector3(s * 0.1515, 0.0235, hz - 0.003), Vector3(s * 0.176, 0.0235, hz - 0.003)], 0.0072, 12, Color(skin.r, skin.g, skin.b, 0.6), [1, 1], {"seed": M})
	var lean := deg_to_rad(17.0)
	var lid := Transform3D(Basis(X, -lean), Vector3(0, 0.0285, hz - 0.004))      # (y up the lid, z toward who types)
	var H := 0.262
	var lf := lid * K.at(0, H * 0.5, -0.0065)
	K.put(k, BODY, lf, K.rr(W, H, 0.012, 5), [[0.006, 0.0], [0.0015, 0.0014], [0.0, 0.0045], [0.0, 0.0080], [0.0006, 0.0092], [0.0016, 0.0096], [0.0050, 0.0096], [0.0054, 0.0086]], skin, M, 0.35, {"foot": true, "bev": 0.0})
	K.put(k, BODY, lf * K.at(0, 0, 0.0084), K.rr(W - 0.0112, H - 0.0112, 0.007, 4), [[0.0, 0.0], [0.0, 0.0006]], K.SOOT, P, 0.75, {"bev": 0.0})
	K.screen(k, lf * K.at(0, 0.0050, 0.0096), 0.3760, 0.2350, 3)
	K.put(k, BODY, lf * K.at(0, 0.1265 - 0.0025, 0.0088), K.circle(0.0018, 10), [[0.0, 0.0], [0.0, 0.0006]], Color(0.14, 0.16, 0.24), P, 0.95, {"bev": 0.0})
	K.words(k, BODY, lf * K.at(0, -0.1190, 0.0095), "HEREAFTER", 0.0052, 0.07, Color(0.60, 0.58, 0.56))
	for s: float in [-1.0, 1.0]:
		K.box(k, BODY, lf * Vector3(s * 0.150, 0.1275, 0.0098), Vector3(0.020, 0.0022, 0.0014), 0.0, K.BLACK, K.R, 0.2, lf.basis)
	# the back of the lid: the mark, which lights up
	var bk := lf * K.face(Vector3.ZERO, -Z)
	K.put(k, BODY, bk * K.at(0, 0.008, -0.0004), K.circle(0.036, 32), [[0.0, 0.0], [0.0, 0.0010], [0.001, 0.0014]], skin.darkened(0.20), M, 0.7, {"bev": 0.0})
	K.mark(k, LIT, bk * K.at(0, 0.0080, 0.0010), 0.048, Color(1.0, 0.76, 0.30), Color(1.0, 0.32, 0.14), 0.4, 0.0, 0.0010)
