# "HP", a desk printer prop (Ted, Dec 11: "My German friend, username HP2004, needs a printer prop named after him.
# The name HP will do, and if possible, it will say HP on it?"). A chunky, friendly office laser printer in warm
# off-white plastic: a paper cassette drawer at the bottom (handle recess, paper-level window), a front access door
# with "HP" in bold upright cobalt letters of our own (plain block letters built as geometry: not any company's logo),
# a power button, side vents, a raised back where the page comes out of a slot onto a dark output tray with a
# flip-up paper stop, and a tilted control panel on the right (a little screen, three buttons, a status light).
# A printed page lies in the tray.
#
# E (PropAnims kind "print", prop_animator `_print`): the page goes back inside, the printer whirrs and clicks, and
# a fresh page slides out of the slot onto the tray with a soft chunk. Its parts by name: "Sheet*" (the page, which
# moves), "Led*" (the status light, which blinks while it prints). Built like sandbox_props.gd (kitchen_parts' kit):
# buckets "Part:material", one MeshInstance each, named the same on every copy. Stands on its origin, front +z.
# Colours as seen (vertex colours, sRGB). No textures, no particles, no randomness.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")

const ID := "printer_hp"
const SIZE := Vector3(0.5, 0.415, 0.47)
const TYPES := {
	ID: {"label": "HP", "shape": "box", "size": SIZE, "hp": 70, "speed": 6.6, "mass": 1.6, "cat": "Furniture"},
}

const SHELL := Color(0.93, 0.92, 0.89)
const SHELL_D := Color(0.84, 0.83, 0.8)
const GREY := Color(0.74, 0.75, 0.77)
const SEAM := Color(0.5, 0.5, 0.5)
const DARK := Color(0.12, 0.12, 0.13)
const TRAY := Color(0.28, 0.29, 0.31)
const LETTER := Color(0.13, 0.31, 0.66)
const LCD := Color(0.56, 0.84, 0.72)
const GO := Color(0.2, 0.78, 0.36)
const STOP := Color(0.86, 0.2, 0.16)
const LED := Color(0.35, 1.0, 0.5)
const PAPER := Color(0.97, 0.97, 0.95)
const INK := Color(0.55, 0.56, 0.6)

# The page: where it lies, and where it starts from inside the printer when one is printed.
const SHEET_X := -0.05
const SHEET_W := 0.2
const SHEET_Z0 := -0.025   # (its back edge, tucked under the slot)
const SHEET_L := 0.2
const SHEET_Y := 0.3395    # (on the tray)
const SHEET_IN := Vector3(0, 0.013, -0.19)   # (fully inside the raised back)

static var _mats := {}
static var _cache := []


static func has(type_name: String) -> bool:
	return type_name == ID


static func types() -> Dictionary:
	return TYPES.duplicate(true)


static func make(_type_name := ID) -> Node3D:
	var root := Node3D.new()
	if _cache.is_empty():
		var k := {}
		_build(k)
		var names: Array = k.keys()
		names.sort()
		for n: String in names:
			_cache.append([n, CP._end(k[n], true)])
	for e: Array in _cache:
		var n: String = e[0]
		var mi := MeshInstance3D.new()
		mi.name = n.get_slice(":", 0) + n.get_slice(":", 1).capitalize().replace(" ", "")
		mi.mesh = e[1]
		mi.material_override = material(n.get_slice(":", 1))
		root.add_child(mi)
	return root


static func material(n: String) -> Material:
	if _mats.has(n):
		return _mats[n]
	var m: Material
	match n:
		"plastic": m = _plain(0.48)   # (smooth moulded plastic: the shared "glossy" surface reads as mottled stone here)
		"trim": m = _plain(0.36)
		"rubber": m = CP._vmat("leather", 0.9)
		"paper": m = _plain(0.9, true)
		"screen": m = _plain(0.12)
		"led":
			var s := StandardMaterial3D.new()
			s.vertex_color_use_as_albedo = true
			s.vertex_color_is_srgb = true
			s.emission_enabled = true
			s.emission = LED
			s.emission_energy_multiplier = 1.2
			m = s
		_: m = CP._vmat("glossy", 0.45)
	_mats[n] = m
	return m


static func _s(k: Dictionary, n: String) -> SurfaceTool:
	if not k.has(n):
		k[n] = P.begin()
	return k[n]


static func _sb(st: SurfaceTool, c: Vector3, s: Vector3, r: float, col: Color, bas := Basis(), n := 3) -> void:
	P.grp(st)
	P.sb(st, c, s, r, col, bas, n)
	P.grp0(st)


# ---------------------------------------------------------------- the printer

static func _build(k: Dictionary) -> void:
	var pl := _s(k, "Body:plastic")
	var tr := _s(k, "Trim:trim")
	# rubber feet
	var rb := _s(k, "Feet:rubber")
	for sx: float in [-0.2, 0.2]:
		for sz: float in [-0.18, 0.18]:
			P.lathe(rb, [[0.0, 0.0, DARK], [0.022, 0.0], [0.022, 0.009], [0.0, 0.009]], Vector3(sx, 0, sz), 12)
	# the paper cassette: its housing, the drawer front standing a little proud, a handle recess, a paper-level window
	_sb(pl, Vector3(0, 0.055, -0.005), Vector3(0.5, 0.092, 0.45), 0.014, GREY)
	_sb(pl, Vector3(0, 0.055, 0.226), Vector3(0.45, 0.08, 0.02), 0.008, SHELL_D)
	P.hbox(tr, Vector3(0, 0.077, 0.2365), Vector3(0.15, 0.015, 0.004), DARK)
	P.hbox(tr, Vector3(-0.17, 0.042, 0.2365), Vector3(0.045, 0.013, 0.003), DARK)
	P.hbox(tr, Vector3(-0.178, 0.042, 0.2385), Vector3(0.014, 0.009, 0.002), PAPER)   # (the stack, about a third full)
	# the main body
	_sb(pl, Vector3(0, 0.215, -0.01), Vector3(0.5, 0.232, 0.44), 0.03, SHELL, Basis(), 4)
	# the front access door: seams round it and a finger pull along its top
	for y: float in [0.122, 0.307]:
		P.hbox(tr, Vector3(0, y, 0.2108), Vector3(0.43, 0.003, 0.003), SEAM)
	for x: float in [-0.215, 0.215]:
		P.hbox(tr, Vector3(x, 0.2145, 0.2108), Vector3(0.003, 0.188, 0.003), SEAM)
	P.hbox(tr, Vector3(0, 0.292, 0.2108), Vector3(0.13, 0.012, 0.004), DARK)
	_letters(_s(k, "Letters:trim"), Vector3(-0.1, 0.2, 0.209))
	# the power button and its light
	var pwr := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.175, 0.17, 0.209))
	P.into(tr, pwr, func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.0, TRAY], [0.02, 0.0], [0.02, 0.004], [0.017, 0.008, DARK], [0.0, 0.009]], Vector3.ZERO, 16))
	P.into(tr, pwr * Transform3D(Basis(), Vector3(0, 0.0092, 0)), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0062, 0.0, SHELL_D], [0.0078, 0.0], [0.0078, 0.0006], [0.0062, 0.0006]], Vector3.ZERO, 12))
	# side vents
	for sx: float in [-1.0, 1.0]:
		for i in 6:
			P.hbox(tr, Vector3(sx * 0.2505, 0.17 + i * 0.019, -0.06), Vector3(0.003, 0.008, 0.16), TRAY)
	# the raised back the page comes out of, its slot
	_sb(pl, Vector3(0, 0.37, -0.125), Vector3(0.5, 0.09, 0.21), 0.03, SHELL, Basis(), 4)
	P.hbox(tr, Vector3(SHEET_X, 0.353, -0.0195), Vector3(0.27, 0.014, 0.004), DARK)
	P.hbox(tr, Vector3(SHEET_X, 0.3635, -0.018), Vector3(0.29, 0.006, 0.008), SHELL_D)   # (a lip over the slot)
	# the output tray, set into the top, and its flip-up paper stop
	P.hbox(tr, Vector3(SHEET_X, 0.3345, 0.09), Vector3(0.31, 0.006, 0.21), TRAY)
	P.hbox(tr, Vector3(SHEET_X, 0.349, 0.192), Vector3(0.11, 0.028, 0.004), TRAY, Basis(Vector3.RIGHT, -0.35))
	# the control panel, tilted toward whoever stands in front
	var pan := Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(0.18, 0.335, 0.095))   # (a wedge: its back foot sunk in the top)
	_sb(tr, pan * Vector3.ZERO, Vector3(0.11, 0.06, 0.2), 0.012, TRAY, pan.basis)
	var sc := _s(k, "Screen:screen")
	P.hbox(sc, pan * Vector3(0, 0.0305, -0.045), Vector3(0.075, 0.003, 0.05), LCD, pan.basis)
	P.hbox(sc, pan * Vector3(-0.012, 0.0318, -0.05), Vector3(0.04, 0.001, 0.005), Color(0.25, 0.42, 0.36), pan.basis)   # (a line of text)
	P.hbox(sc, pan * Vector3(-0.004, 0.0318, -0.036), Vector3(0.055, 0.001, 0.005), Color(0.25, 0.42, 0.36), pan.basis)
	for b: Array in [[-0.028, GO], [0.0, SHELL], [0.028, STOP]]:
		var at := pan * Transform3D(Basis(), Vector3(float(b[0]), 0.0295, 0.03))
		P.into(tr, at, func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0, 0.0, b[1]], [0.0095, 0.0], [0.0095, 0.004], [0.007, 0.0065], [0.0, 0.007]], Vector3.ZERO, 14))
	var lamp := pan * Transform3D(Basis(), Vector3(0.0, 0.0295, 0.072))
	P.into(_s(k, "Led:led"), lamp, func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.0, LED], [0.0055, 0.0], [0.0055, 0.002], [0.0035, 0.0045], [0.0, 0.005]], Vector3.ZERO, 10))
	_sheet(_s(k, "Sheet:paper"))


# The page in the tray: flat on it, rising at the back into the slot, a few lines of grey print on it.
static func _sheet(st: SurfaceTool) -> void:
	var y_at := func(z: float) -> float:
		var u := clampf((z - SHEET_Z0) / 0.05, 0.0, 1.0)
		return SHEET_Y + 0.0125 * pow(1.0 - u, 2.0)
	var rows := 8
	P.grp(st)
	for i in rows:
		var za := SHEET_Z0 + SHEET_L * i / rows
		var zb := SHEET_Z0 + SHEET_L * (i + 1) / rows
		var x0 := SHEET_X - SHEET_W * 0.5
		var x1 := SHEET_X + SHEET_W * 0.5
		CP._quad(st, Vector3(x0, y_at.call(za), za), Vector3(x1, y_at.call(za), za), Vector3(x1, y_at.call(zb), zb), Vector3(x0, y_at.call(zb), zb), PAPER, Vector3.UP)
	# the print: a heading and lines of text on the flat part (the page reads from the slot end: it came out head first)
	P.grp(st)
	var lines := [[0.06, 0.09, 0.009], [0.085, 0.16, 0.004], [0.097, 0.15, 0.004], [0.109, 0.16, 0.004], [0.121, 0.12, 0.004],
			[0.139, 0.16, 0.004], [0.151, 0.14, 0.004], [0.163, 0.09, 0.004]]
	for ln: Array in lines:
		var z := SHEET_Z0 + float(ln[0])
		var x0 := SHEET_X - SHEET_W * 0.5 + 0.02
		var x1 := x0 + float(ln[1])
		var h := float(ln[2]) * 0.5
		var y := SHEET_Y + 0.0006
		CP._quad(st, Vector3(x0, y, z - h), Vector3(x1, y, z - h), Vector3(x1, y, z + h), Vector3(x0, y, z + h), INK, Vector3.UP)
	P.grp0(st)


# "HP" in bold upright block letters of our own, raised off the door: an H of three bars, a P of a stem and a bowl.
# `at` is the bottom left of the H on the face (z its back, the letters stand 6 mm proud).
static func _letters(st: SurfaceTool, at: Vector3) -> void:
	var h := 0.075
	var s := 0.016
	var d := 0.0065
	var zc := at.z + d * 0.5
	var r := 0.0035
	# H
	var hw := 0.062
	var x := at.x - 0.064
	_sb(st, Vector3(x + s * 0.5, at.y + h * 0.5, zc), Vector3(s, h, d), r, LETTER)
	_sb(st, Vector3(x + hw - s * 0.5, at.y + h * 0.5, zc), Vector3(s, h, d), r, LETTER)
	_sb(st, Vector3(x + hw * 0.5, at.y + h * 0.5, zc), Vector3(hw - s * 1.6, s * 0.95, d * 0.96), 0.002, LETTER)
	# P
	x += hw + 0.016
	_sb(st, Vector3(x + s * 0.5, at.y + h * 0.5, zc), Vector3(s, h, d), r, LETTER)
	var ro := 0.025
	var ri := ro - s
	var cy := at.y + h - ro
	var cx := x + s + 0.013
	_sb(st, Vector3((x + s * 0.6 + cx) * 0.5, at.y + h - s * 0.5, zc), Vector3(cx - x - s * 0.6, s, d * 0.96), 0.002, LETTER)
	_sb(st, Vector3((x + s * 0.6 + cx) * 0.5, cy - ro + s * 0.5, zc), Vector3(cx - x - s * 0.6, s, d * 0.96), 0.002, LETTER)
	_arc_slab(st, Vector3(cx, cy, at.z), ri, ro, PI * 0.5, -PI * 0.5, d * 0.96, LETTER, 14)


# A flat ring sector (radii ri..ro, angles a0..a1 in the xy plane round c) pushed out `d` along +z.
static func _arc_slab(st: SurfaceTool, c: Vector3, ri: float, ro: float, a0: float, a1: float, d: float, col: Color, steps: int) -> void:
	var pt := func(r: float, a: float, z: float) -> Vector3:
		return c + Vector3(cos(a) * r, sin(a) * r, z)
	P.grp(st)
	for i in steps:
		var aa := lerpf(a0, a1, float(i) / steps)
		var ab := lerpf(a0, a1, float(i + 1) / steps)
		CP._quad(st, pt.call(ri, aa, d), pt.call(ro, aa, d), pt.call(ro, ab, d), pt.call(ri, ab, d), col, Vector3.BACK)
	P.grp(st)
	for i in steps:
		var aa := lerpf(a0, a1, float(i) / steps)
		var ab := lerpf(a0, a1, float(i + 1) / steps)
		var am := (aa + ab) * 0.5
		CP._quad(st, pt.call(ro, aa, 0.0), pt.call(ro, ab, 0.0), pt.call(ro, ab, d), pt.call(ro, aa, d), col.darkened(0.06), Vector3(cos(am), sin(am), 0))
	P.grp(st)
	for i in steps:
		var aa := lerpf(a0, a1, float(i) / steps)
		var ab := lerpf(a0, a1, float(i + 1) / steps)
		var am := (aa + ab) * 0.5
		CP._quad(st, pt.call(ri, aa, 0.0), pt.call(ri, ab, 0.0), pt.call(ri, ab, d), pt.call(ri, aa, d), col.darkened(0.06), -Vector3(cos(am), sin(am), 0))
	P.grp0(st)


# ---------------------------------------------------------------- printing (prop_animator's "print" kind)

const PRINT_TIME := 2.3   # s, the whole job
const FEED_FROM := 0.55   # s, when the page starts to come out
const FEED_TO := 1.85     # s, when it lands


# Where the page is at time t into a print (an offset from where it lies), and whether the light is lit.
static func sheet_at(t: float) -> Vector3:
	if t <= 0.0 or t >= FEED_TO:
		return Vector3.ZERO
	if t < FEED_FROM:
		return SHEET_IN
	var f := (t - FEED_FROM) / (FEED_TO - FEED_FROM)
	f = 1.0 - pow(1.0 - f, 1.6)
	var off := SHEET_IN.lerp(Vector3.ZERO, f)
	off.y = SHEET_IN.y * (1.0 - smoothstep(0.82, 1.0, f))   # (rides level out of the slot, drops onto the tray at the end)
	return off


static func led_on(t: float) -> bool:
	if t <= 0.0 or t >= PRINT_TIME:
		return true
	return fmod(t, 0.36) < 0.18


static func _plain(rough: float, two_sided := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	if two_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
