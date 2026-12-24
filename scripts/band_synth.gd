# The band's synthesizer (Ted, Dec 11: a tribute to a friend, "Odd Cadet", whose true passion is making synth
# music: "Maybe a keyboard/synth added to the musical repertoire?"). An analogue-style synth on an X stand: four
# octaves of keys, a pitch and a mod wheel, a sloping panel of knobs and sliders, a row of step lights, three
# glowing patch cables, and a little display reading ODD CADET in our own stroke lettering. It is an instrument,
# nobody's likeness.
#
# Built with band.gd's kit into band.gd's buckets ("part|material"). Moving parts: three keys (key1..key3) go
# down on the notes, the mod wheel rocks, and everything in "lights" (the step lights, the cables, the display)
# is drawn with band.gd's "led" shader: band_player.gd flashes it on each note and runs the step light along
# the row (the shader's `pulse` and `note_i`).
extends RefCounted

const B = preload("res://scripts/band.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")

const CASE := Color(0.12, 0.115, 0.12)
const WALNUT := Color(0.38, 0.2, 0.1)
const PANEL := Color(0.17, 0.16, 0.17)
const AMBER := Color(1.0, 0.6, 0.16)
const LED_ROW := 16   # step lights (the shader counts them by their vertex alpha: i / 32)

const YS := 0.7       # the top of the stand's arms
const Y0 := 0.716     # the underside of the synth
const W := 0.88       # between the cheeks
const D := 0.4
const KEYS := 29      # white keys: four octaves and a top C
const KEY_PARTS := {9: "key1", 16: "key2", 23: "key3"}   # white keys that go down on the notes


static func g_synth(k: Dictionary) -> void:
	var Gear: GDScript = load("res://scripts/finish2_b18_gear.gd")   # (the stand, the case and its back: Dec 23)
	Gear.synth_stand(k)
	Gear.synth_case(k)
	Gear.synth_back(k)
	_keyboard(k)
	_wheels(k)
	_panel(k)
	k["@notes"] = Vector3(0.0, Y0 + 0.27, -0.06)


# ---------------------------------------------------------------- the X stand

static func _stand(k: Dictionary) -> void:
	var iron := B._s(k, "iron")
	var matte := B._s(k, "matte")
	var steel := Color(0.24, 0.24, 0.26)
	for z: float in [-0.11, 0.11]:
		B._rod(iron, Vector3(-0.32, 0.016, z), Vector3(0.3, YS - 0.01, z), 0.013, steel, 8)
		B._rod(iron, Vector3(0.32, 0.016, z + 0.028 * signf(z)), Vector3(-0.3, YS - 0.01, z + 0.028 * signf(z)), 0.013, steel, 8)
	for x: float in [-0.32, 0.32]:   # the feet, rubber-capped
		B._rod(iron, Vector3(x, 0.016, -0.18), Vector3(x, 0.016, 0.18), 0.015, steel, 8)
		for z: float in [-0.195, 0.195]:
			B._rod(matte, Vector3(x, 0.016, z - 0.015 * signf(z)), Vector3(x, 0.016, z), 0.016, B.EBONY, 8)
	for x: float in [-0.3, 0.3]:     # the arms the synth sits on
		B._rod(iron, Vector3(x, YS, -0.17), Vector3(x, YS, 0.17), 0.014, steel, 8)
		for z: float in [-0.19, 0.19]:
			B._rod(matte, Vector3(x, YS, z - 0.02 * signf(z)), Vector3(x, YS, z), 0.016, B.EBONY, 8)
	# the pivot: a bolt through the crossing, a knob to tighten it at the front
	var mid := YS * 0.5 + 0.003
	B._rod(iron, Vector3(0.0, mid, -0.14), Vector3(0.0, mid, 0.14), 0.008, B.CHROME, 8)
	B._turn(matte, [[0.0, 0.0, B.EBONY], [0.022, 0.0], [0.022, 0.016], [0.012, 0.022], [0.0, 0.024]], Vector3(0.0, mid, 0.142), B.Z, 10)


# ---------------------------------------------------------------- the case

# A block with a sloping top: across x0..x1, from front zf (top yf) back to zb (top yb), standing on y.
static func _prism(st: SurfaceTool, x0: float, x1: float, zf: float, zb: float, y: float, yf: float, yb: float, col: Color) -> void:
	var c := Vector3((x0 + x1) * 0.5, (y + yb) * 0.5, (zf + zb) * 0.5)
	var f0 := Vector3(x0, y, zf)
	var f1 := Vector3(x1, y, zf)
	var b0 := Vector3(x0, y, zb)
	var b1 := Vector3(x1, y, zb)
	var tf0 := Vector3(x0, yf, zf)
	var tf1 := Vector3(x1, yf, zf)
	var tb0 := Vector3(x0, yb, zb)
	var tb1 := Vector3(x1, yb, zb)
	for q: Array in [[f0, f1, tf1, tf0, 0.04], [b0, b1, tb1, tb0, 0.1], [tf0, tf1, tb1, tb0, 0.0],
			[f0, b0, tb0, tf0, 0.07], [f1, b1, tb1, tf1, 0.07], [f0, f1, b1, b0, 0.2]]:
		P.grp(st)
		var mid: Vector3 = ((q[0] as Vector3) + (q[2] as Vector3)) * 0.5
		CP._quad(st, q[0], q[1], q[2], q[3], col.darkened(float(q[4])), mid - c)
	P.grp0(st)


static func _case(k: Dictionary) -> void:
	var paint := B._s(k, "paint")
	var wood := B._s(k, "wood")
	# under the keys, and the raised back the panel slopes up on
	_prism(paint, -W * 0.5, W * 0.5, D * 0.5, 0.04, Y0, Y0 + 0.058, Y0 + 0.058, CASE)
	_prism(paint, -W * 0.5, W * 0.5, 0.04, -D * 0.5, Y0, Y0 + 0.1, Y0 + 0.17, CASE)
	# a strip behind the keys, the walnut cheeks
	P.hbox(paint, Vector3(0.0, Y0 + 0.09, 0.045), Vector3(W, 0.02, 0.012), CASE.lightened(0.05))
	for sx: float in [-1.0, 1.0]:
		var x := sx * (W * 0.5 + 0.015)
		_prism(wood, x - 0.015, x + 0.015, D * 0.5 + 0.004, 0.06, Y0, Y0 + 0.095, Y0 + 0.11, WALNUT)
		_prism(wood, x - 0.015, x + 0.015, 0.06, -D * 0.5 - 0.004, Y0, Y0 + 0.11, Y0 + 0.19, WALNUT.darkened(0.05))


# ---------------------------------------------------------------- keys and wheels

static func _keyboard(k: Dictionary) -> void:
	var matte := B._s(k, "matte")
	var x0 := -0.33
	var step := (W * 0.5 - 0.01 - x0) / KEYS
	var top := Y0 + 0.08
	for i in KEYS:
		var c := Vector3(x0 + step * (i + 0.5), top - 0.01, 0.125)
		var size := Vector3(step - 0.0022, 0.02, 0.15)
		if KEY_PARTS.has(i):
			var part: String = KEY_PARTS[i]
			P.hbox(B._s(k, part + "|matte"), c, size, B.IVORY.darkened(0.03 * (i % 2)))
			B._hinge(k, part, Vector3(c.x, top, 0.05))
		else:
			P.hbox(matte, c, size, B.IVORY.darkened(0.03 * (i % 2)))
		if i < KEYS - 1 and i % 7 in [0, 1, 3, 4, 5]:
			P.hbox(matte, Vector3(x0 + step * (i + 1.0), top + 0.006, 0.095), Vector3(step * 0.56, 0.014, 0.09), B.EBONY)


static func _wheels(k: Dictionary) -> void:
	var paint := B._s(k, "paint")
	P.hbox(paint, Vector3(-0.385, Y0 + 0.059, 0.125), Vector3(0.09, 0.004, 0.13), Color(0.05, 0.05, 0.055))
	for j in 2:
		var x := -0.405 + j * 0.04
		var part := "wheel" if j == 1 else "body"
		var st := B._s(k, part + "|matte")
		var c := Vector3(x, Y0 + 0.058, 0.125)
		B._turn(st, [[0.0, 0.0, B.EBONY.lightened(0.06)], [0.032, 0.0], [0.032, 0.018], [0.0, 0.018]], c - B.X * 0.009, B.X, 18)
		P.hbox(st, c + Vector3(0.0, 0.0315, 0.0), Vector3(0.0185, 0.003, 0.004), B.IVORY)   # (a stripe to see it turn)
		if j == 1:
			B._hinge(k, "wheel", c)


# ---------------------------------------------------------------- the panel

const PANEL_TILT := 0.2838    # atan(0.07 / 0.24): the slope of the raised back
static var _v := Vector3(0.0, sin(PANEL_TILT), -cos(PANEL_TILT))
static var _n := Vector3(0.0, cos(PANEL_TILT), sin(PANEL_TILT))


# A point on the panel: u across, v up the slope from its front edge, h out of it.
static func _at(u: float, v: float, h := 0.0) -> Vector3:
	return Vector3(u, Y0 + 0.1, 0.04) + _v * v + _n * h


static func _pbas(along := Vector3.RIGHT) -> Basis:
	var x := along.normalized()
	return Basis(x, _n, x.cross(_n))


static func _knob(st: SurfaceTool, ptr: SurfaceTool, at: Vector3, r: float, h: float, col: Color, turn: float) -> void:
	B._turn(st, [[r * 1.2, 0.0, B.EBONY], [r * 1.2, h * 0.2], [r, h * 0.26, col], [r, h * 0.9], [r * 0.82, h, col.lightened(0.08)], [0.0, h]], at, _n, 10)
	var d := (B.X * sin(turn) + _v * cos(turn))
	P.hbox(ptr, at + _n * (h + 0.0006) + d * r * 0.45, Vector3(0.0022, 0.0012, r * 0.85), B.IVORY, _pbas(d.cross(_n)))


static func _panel(k: Dictionary) -> void:
	var paint := B._s(k, "paint")
	var matte := B._s(k, "matte")
	var brass := B._s(k, "brass")
	var lights := B._s(k, "lights|led")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11122026
	B._hinge(k, "lights", _at(0.0, 0.1, 0.0))   # (they don't move: band_player.gd lights them)
	# the face plate, a brass rule along its foot
	P.hbox(paint, _at(0.0, 0.125, 0.002), Vector3(W - 0.01, 0.004, 0.246), PANEL, _pbas())
	P.hbox(brass, _at(0.0, 0.006, 0.005), Vector3(W - 0.02, 0.003, 0.004), B.BRASS_D, _pbas())
	# the display: ODD CADET glowing in amber on dark glass, a brass bezel round it
	var dc := _at(-0.33, 0.05, 0.0)
	P.hbox(brass, dc + _n * 0.0045, Vector3(0.188, 0.003, 0.054), B.BRASS, _pbas())
	P.hbox(paint, dc + _n * 0.0062, Vector3(0.176, 0.002, 0.044), Color(0.03, 0.07, 0.07), _pbas())
	_letters(lights, "ODD CADET", dc + _n * 0.0075 - B.X * 0.0755 - _v * 0.011, 0.0175, 0.022, 0.0028, AMBER)
	# big knobs over the display (tune, volume), brass
	for j in 2:
		_knob(brass, matte, _at(-0.375 + j * 0.09, 0.15, 0.004), 0.019, 0.026, B.BRASS, rng.randf_range(-2.4, 2.4))
	# two rows of knobs: oscillators (cream) and the filter (red)
	for row in 2:
		for i in 8:
			var col := B.CREAM if row == 0 else B.RED
			if row == 1 and i >= 6:
				col = B.CREAM
			_knob(matte, matte, _at(-0.19 + i * 0.056, 0.105 + row * 0.07, 0.004), 0.0115, 0.019, col, rng.randf_range(-2.4, 2.4))
	# the step lights: a little amber lamp in a chrome bezel for each step
	for i in LED_ROW:
		var at := _at(-0.19 + i * (0.392 / (LED_ROW - 1)), 0.04, 0.004)
		P.hbox(brass, at, Vector3(0.0105, 0.003, 0.0105), B.CHROME, _pbas())
		var lit := Color(AMBER.r, AMBER.g * (0.85 if i % 4 == 0 else 1.0), AMBER.b, float(i) / 32.0)
		P.hbox(lights, at + _n * 0.0028, Vector3(0.0065, 0.004, 0.0065), lit, _pbas())
	# the envelope's four sliders
	for i in 4:
		var u := 0.265 + i * 0.044
		P.hbox(paint, _at(u, 0.12, 0.0045), Vector3(0.006, 0.002, 0.13), Color(0.02, 0.02, 0.02), _pbas())
		var v: float = 0.07 + 0.1 * float([0.15, 0.7, 0.45, 0.9][i])
		P.hbox(matte, _at(u, v, 0.011), Vector3(0.022, 0.012, 0.012), B.IVORY.darkened(0.05), _pbas())
		P.hbox(matte, _at(u, v, 0.0172), Vector3(0.022, 0.0006, 0.0025), B.EBONY, _pbas())
	# patch jacks along the top, three cables looped between them
	var jacks := []
	for i in 11:
		var at := _at(-0.2 + i * 0.062, 0.222, 0.004)
		B._turn(brass, [[0.0075, 0.0, B.CHROME], [0.0075, 0.004], [0.004, 0.0045, B.EBONY], [0.0, 0.003]], at, _n, 8)
		jacks.append(at)
	var cables := [[0, 4, Color(0.15, 0.95, 0.85), 0.08], [3, 9, Color(0.72, 0.32, 1.0), 0.1], [7, 10, Color(1.0, 0.42, 0.22), 0.065]]
	for c: Array in cables:
		var a: Vector3 = jacks[c[0]]
		var b: Vector3 = jacks[c[1]]
		var col: Color = c[2]
		var pts := []
		for j in 11:
			var t := j / 10.0
			pts.append(a.lerp(b, t) + _n * (0.02 + float(c[3]) * sin(PI * t)) - _v * 0.035 * sin(PI * t) * sin(PI * t))
		for e: Array in [[a, pts[0]], [b, pts[10]]]:   # the plugs
			B._rod(matte, e[0], e[1] - _n * 0.008, 0.0062, B.EBONY.lightened(0.1), 8)
			B._rod(lights, e[1] - _n * 0.0085, e[1], 0.0045, col, 6)
		B._pipe(lights, pts, 0.0034, col, 6)


# ---------------------------------------------------------------- the lettering

# Our own stroke letters on a 2 x 4 grid (just the ones the nameplate needs).
const STROKES := {
	"O": [[[0, 0], [2, 0], [2, 4], [0, 4], [0, 0]]],
	"D": [[[0, 0], [0, 4], [1.3, 4], [2, 3.2], [2, 0.8], [1.3, 0], [0, 0]]],
	"C": [[[2, 4], [0, 4], [0, 0], [2, 0]]],
	"A": [[[0, 0], [0, 3], [1, 4], [2, 3], [2, 0]], [[0, 1.8], [2, 1.8]]],
	"E": [[[2, 4], [0, 4], [0, 0], [2, 0]], [[0, 2], [1.5, 2]]],
	"T": [[[0, 4], [2, 4]], [[1, 4], [1, 0]]],
}


# Left foot of the first letter at `at`, each letter `adv` along, `h` tall, strokes `w` wide.
static func _letters(st: SurfaceTool, text: String, at: Vector3, adv: float, h: float, w: float, col: Color) -> void:
	var s := h / 4.0
	for i in text.length():
		for line: Array in STROKES.get(text[i], []):
			for j in line.size() - 1:
				var p0: Array = line[j]
				var p1: Array = line[j + 1]
				var a := at + B.X * (i * adv + float(p0[0]) * s) + _v * float(p0[1]) * s
				var b := at + B.X * (i * adv + float(p1[0]) * s) + _v * float(p1[1]) * s
				var along := (b - a).normalized()
				P.hbox(st, (a + b) * 0.5, Vector3(a.distance_to(b) + w, 0.0012, w), col, _pbas(along))
