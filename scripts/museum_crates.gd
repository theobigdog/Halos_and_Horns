# The museum's shipping crates (museum_pieces.gd "mu_crates"): four big ones in two rows, two flat ones laid across them, and between
# them a way through to the staff hatch, 1.15 m wide and 1.5 high: a crouched angel fits, and so does a demon. Pale board panels in a frame
# of battens, stenciled by somebody who has done this before. They are half again as big as the crate you can be, and look nothing like it.
# Origin: the bottom middle; the way through runs along z.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const Things = preload("res://scripts/museum_things.gd")

const SIZE := Vector3(4.05, 1.74, 2.94)
const WAY := Vector2(1.15, 1.5)          # the way through
const ONE := Vector3(1.45, 1.5, 1.44)    # a standing crate
const FLAT := Vector3(3.1, 0.24, 1.4)    # a lying one, across the way
const BAT := Vector2(0.095, 0.028)       # a batten: how wide, how thick

const PLY := Color(0.79, 0.65, 0.45, 1.0)
const PINE := Color(0.7, 0.52, 0.31, 1.0)
const STENCIL := Color(0.09, 0.09, 0.1, 1.0)
const RED := Color(0.62, 0.1, 0.07, 1.0)

# where each stands, how its wood differs, and what is written on which side: [turned by (degrees), lines, its arrow turned by (degrees; -1 none)]
const CRATES := [
	[Vector3(-1.3, 0, 0.75), 1.0, [[0, ["THIS WAY UP", "(we think)"], 0], [270, ["FRAGILE"], -1]]],
	[Vector3(1.3, 0, 0.75), 0.93, [[0, ["DO NOT DROP", "again"], -1]]],
	[Vector3(-1.3, 0, -0.75), 0.9, [[270, ["THIS WAY UP"], 90]]],
	[Vector3(1.3, 0, -0.75), 1.04, []],
]


static func build(k: Dictionary) -> void:
	for i in CRATES.size():
		var c: Array = CRATES[i]
		_crate(k, c[0], ONE, c[1], 0.13 + 0.21 * i)
		for w: Array in c[2]:
			_stencil(k, Transform3D(Basis(Vector3.UP, deg_to_rad(w[0])), c[0]), ONE, w[1], w[2])
	for i in 2:
		_crate(k, Vector3(0.04 - 0.09 * i, ONE.y, 0.75 - 1.5 * i), FLAT, 0.97 - 0.06 * i, 0.37 + 0.3 * i)


# A crate of full size s standing at `at`: its panels, and battens round every side and across the lid.
static func _crate(k: Dictionary, at: Vector3, s: Vector3, shade: float, seed: float) -> void:
	var st := FK.s(k, "x_stave")
	var ply := Color(PLY.r * shade, PLY.g * shade, PLY.b * shade)
	var pine := Color(PINE.r * shade, PINE.g * shade, PINE.b * shade)
	var h := s * 0.5
	var t := BAT.y
	var w := minf(BAT.x, s.y * 0.36)
	F.board(st, at + Vector3(0, h.y, 0), s - Vector3.ONE * t * 2.0, ply, 1 if s.y > 1.0 else 0, 0.002, 0.0, Basis(), seed)
	for side in 4:
		var along_x := side % 2 == 0
		var sg := 1.0 if side < 2 else -1.0
		var reach := (h.x if along_x else h.z - t - 0.001)        # the long sides cover the short ones' ends
		var out := (h.z if along_x else h.x) - t * 0.5
		var top := s.y - t - 0.001                                 # (the lid's battens lie on these)
		var put := func(a: float, y: float, long: float, tall: float, n: int) -> void:
			var p := Vector3(a, y, out * sg) if along_x else Vector3(out * sg, y, a)
			var q := Vector3(long, tall, t) if along_x else Vector3(t, tall, long)
			F.board(st, at + p, q, pine, 1 if tall > long else (0 if along_x else 2), 0.003, 0.0, Basis(), fposmod(seed + 0.11 * n + 0.23 * side, 0.99))
		for e: float in [-1.0, 1.0]:
			put.call(e * (reach - w * 0.5), top * 0.5, w, top, 1 + int(e))
			put.call(0.0, w * 0.5 if e < 0.0 else top - w * 0.5, (reach - w) * 2.0 - 0.002, w, 4 + int(e))
	for e: float in [-1.0, 1.0]:
		F.board(st, at + Vector3(0, s.y - t * 0.5, e * (h.z - w * 0.5)), Vector3(s.x, t, w), pine, 0, 0.003, 0.0, Basis(), fposmod(seed + 0.4 + 0.1 * e, 0.99))
		F.board(st, at + Vector3(e * (h.x - w * 0.5), s.y - t * 0.5, 0), Vector3(w, t, s.z - w * 2.0 - 0.002), pine, 2, 0.003, 0.0, Basis(), fposmod(seed + 0.6 + 0.1 * e, 0.99))
	var steel := FK.s(k, "x_steel")
	if s.y > 1.0:
		for e: float in [-1.0, 1.0]:                               # (screws in the front's corners)
			for y: float in [w * 0.5, s.y - t - w * 0.5]:
				F.screw(steel, at + Vector3(e * (h.x - w * 0.5), y, h.z), Vector3.BACK, 0.009, Color(0.62, 0.61, 0.58, 0.4), 0.7 * e)


# Words and an arrow on the panel of the side that faces xf's +z.
static func _stencil(k: Dictionary, xf: Transform3D, s: Vector3, lines: Array, arrow: float) -> void:
	var ink := FK.s(k, "mt_ink")
	var z := (s.z if absf(xf.basis.z.z) > 0.5 else s.x) * 0.5 - BAT.y + 0.0036   # (nearer than 3 mm it flickers from afar)
	var wide := (s.x if absf(xf.basis.z.z) > 0.5 else s.z) - 0.42
	var y := s.y * (0.34 if arrow >= 0.0 else 0.52)
	for i in lines.size():
		var tall: float = 0.115 if i == 0 else 0.062
		Things._flat(ink, Things._line(lines[i], Vector2(0, y - 0.12 * i), tall, 0, wide), xf, z, RED if lines[i] == "FRAGILE" else STENCIL)
	if arrow >= 0.0:
		var pts := PackedVector2Array()
		for p: Vector2 in [Vector2(-0.05, -0.2), Vector2(0.05, -0.2), Vector2(0.05, 0.04), Vector2(-0.05, -0.2), Vector2(0.05, 0.04), Vector2(-0.05, 0.04), Vector2(-0.15, 0.04), Vector2(0.15, 0.04), Vector2(0.0, 0.22)]:
			pts.append(p.rotated(-deg_to_rad(arrow)) + Vector2(0, s.y * 0.66))
		Things._flat(ink, pts, xf, z, STENCIL)


static func solids() -> Array:
	var out := []
	for c: Array in CRATES:
		out.append(_solid((c[0] as Vector3) + Vector3(0, ONE.y * 0.5, 0), ONE))
	for i in 2:
		out.append(_solid(Vector3(0.04 - 0.09 * i, ONE.y + FLAT.y * 0.5, 0.75 - 1.5 * i), FLAT))
	return out


static func _solid(at: Vector3, s: Vector3) -> Array:
	var b := BoxShape3D.new()
	b.size = s
	return [b, at]
