# Ceiling lamps for the two everyday styles, beside the heavenly and hellish chandeliers: holy_lights.gd's KINDS list them, and it makes,
# lights and sizes them like its own (one small steady OmniLight, a soft fill on the fixture). This file only shapes them. They hang:
# their top is the ceiling mount, the origin is the bottom middle.
#   chandelier_wheel    medieval: a wagon wheel (eight pegged felloes, an iron tyre, spokes, a banded hub) on four chains of real
#                       links, a candle on each felloe, short chains with rings under the joints, a longer one with a pull ring
#   ceiling_enamel      contemporary: a teal enamel shade on a black cord, white inside, a round opal bulb in it
#   ceiling_globes      contemporary: five globes of smoky glass at five heights under a plate of brushed brass
# Buckets: "oak" is board_grain.gd's wood (each timber knows its own grain), "x_iron" fine_kit.gd's forged iron, the flame is the shared
# one, "opal", "satin" and "pitch" are the wall sconces'. This file's own:
#   wax_lit    candle wax with the flame's light in it (alpha: how near the flame)
#   enamel     the shade's glossy coat (its shader chips it in three places at the rim); enamel_in its white inside, brightest round the bulb
#   globe      a globe of smoky glass with an opal one glowing inside: one skin, the inner globe is worked out from the way one looks
#              at it, so nothing has to be drawn through anything
#   brushed    turned brass (UV as Kit.lathe gives it: x once round, y along the profile)
# Nothing blinks; every glow is under the glow threshold (graphics.gd: 0.95).
extends RefCounted

const FlameFX = preload("res://scripts/flame_fx.gd")
const WS = preload("res://scripts/wall_sconces.gd")
const FK = preload("res://scripts/fine_kit.gd")
const FS = preload("res://scripts/fine_shaders.gd")
const MS = preload("res://scripts/medieval_shapes.gd")
const Grain = preload("res://scripts/board_grain.gd")

const KINDS := {
	"chandelier_wheel": "Medieval chandelier (wagon wheel, candles)",
	"ceiling_enamel": "Contemporary ceiling lamp (enamel shade)",
	"ceiling_globes": "Contemporary ceiling lamp (glass globes)",
}
const BUCKETS := ["x_iron", "oak", "wax_lit", "enamel", "enamel_in", "globe", "brushed"]   # (drawn by material() here)

const IRON := Color(0.265, 0.25, 0.235, 0.85)
const WORN := Color(0.345, 0.33, 0.315, 0.45)     # (rubbed: links, edges, rings)
const OAK := Color(0.48, 0.37, 0.265)
const WAX := Color(0.93, 0.83, 0.6)
const TEAL := Color(0.035, 0.335, 0.35)
const RIM := Color(0.06, 0.075, 0.08, 0.8)     # (alpha 0.8: the shader knows it by that, whatever color the shade has)
const WHITE := Color(0.9, 0.88, 0.82)
const BRASS := Color(0.7, 0.615, 0.4)
const CANDLES := Color(1.0, 0.78, 0.5)           # the lights they give
const SOFT := Color(1.0, 0.88, 0.7)

# the wheel: its underside, how thick, the wood's inner and outer radius, the tyre's
const FOOT := 0.345
const THICK := 0.088
const R_IN := 0.6
const R_OUT := 0.742
const R_TYRE := 0.75
const MID := 0.672
const R_GLOBE := 0.09
const BOWL := Vector3(0.2425, 0.1775, 2.6)      # the enamel shade: how wide, how high, how square its curve (ENAMEL knows them too)

static var _own := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func material(bucket: String) -> Material:
	if bucket == "oak":
		if not _own.has(bucket):
			_own[bucket] = _lit_oak()
		return _own[bucket]
	if FK.owns(bucket):
		return FK.material(bucket)
	if not _own.has(bucket):
		var m := ShaderMaterial.new()
		var code: String = {"wax_lit": WAX_LIT, "enamel": ENAMEL, "enamel_in": ENAMEL_IN, "globe": GLOBE, "brushed": BRUSHED}[bucket]
		m.shader = load("res://scripts/shader_ahead.gd").of(code.replace("NOISE", FS.NOISE))
		_own[bucket] = m
	return _own[bucket]


# The wood, with the candles' light on it: a pool on the rim's top round each, past the shade of its own pan.
static func _lit_oak() -> ShaderMaterial:
	var code := Grain.SHADER.replace("void vertex() {", "varying vec3 lp;\nvarying vec3 lup;\nvoid vertex() {\n\tlp = VERTEX;\n\tlup = NORMAL;")
	code = code.replace("\tROUGHNESS = clamp(rough_base", POOL + "\tROUGHNESS = clamp(rough_base").replace("NOISE", FS.NOISE)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/shader_ahead.gd").of(code)
	m.set_shader_parameter("rough_base", 0.72)
	m.set_meta("vc", true)
	return m


# Fill Kit k; returns the light: [where, colour, energy, range, the fill's reach].
static func build(kind: String, k) -> Array:
	match kind:
		"chandelier_wheel": return _wheel(k)
		"ceiling_enamel": return _enamel(k)
	return _globes(k)


# The Kit's SurfaceTool for a bucket, carrying UV2 from its first corner (fine_kit's shapes write it).
static func _s(k, bucket: String) -> SurfaceTool:
	if not k.sts.has(bucket):
		var st: SurfaceTool = k.st(bucket)
		st.set_uv(Vector2.ZERO)
		st.set_uv2(Vector2.ZERO)
	return k.st(bucket)


static func _dir(a: float) -> Vector3:
	return Vector3(cos(a), 0.0, sin(a))


# ---------------------------------------------------------------- the wagon wheel

static func _wheel(k) -> Array:
	var top := 1.86
	for i in 8:
		var a := TAU * i / 8.0
		_felloe(k, a, i)
		_spoke(k, a, i)
		_candle(k, _dir(a) * MID + Vector3(0, FOOT + THICK - 0.002, 0), 0.095 + 0.055 * MS._h(i, 0.37), i)
	_tyre(k)
	_hub(k)
	var crown := top - 0.098   # (the ring the chains hang from)
	_mount(k, top, crown)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		_strap(k, a)
		if i % 2 == 0:
			var d := _dir(a)
			var foot := d * MID + Vector3(0, FOOT + THICK, 0)
			var from := d * 0.06 + Vector3(0, crown, 0)
			var up := (from - foot).normalized()
			var eye := foot + up * 0.039
			_staple(k, foot + up * 0.021, up, d, 0.018, 0.0058, 0.034)
			_chain(k, from, eye, d.cross(Vector3.UP), 16, 0.0067, 0.009, 0.0058, i)
		else:
			_dangle(k, a, i / 2)
	k.cyl_shape(Vector3(0, FOOT + THICK * 0.5, 0), 0.75, THICK)
	k.cyl_shape(Vector3(0, top - 0.05, 0), 0.085, 0.1)
	return [Vector3(0, 0.02, 0), CANDLES, 1.35, 7.5, 2.0]   # (a little under it: what is seen from the floor is lit)


# A piece of oak of its own: make(st) draws it, and every corner is told its place in the timber (board_grain.gd: across it, along its
# grain, through it, measured from c; which timber it is), so a face, a side and a sawn end are one piece of wood.
static func _oak(k, c: Vector3, along: Vector3, through: Vector3, seed: float, make: Callable) -> void:
	if not k.sts.has("oak"):
		k.st("oak").set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var st: SurfaceTool = k.st("oak")
	var tmp := FK.begin()
	make.call(tmp)
	var arr := tmp.commit_to_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var g: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var across := along.cross(through)
	for i in v.size():
		var p := v[i] - c
		st.set_smooth_group(int(g[i].x))
		st.set_color(col[i])
		st.set_custom(1, Color(p.dot(across), p.dot(along), p.dot(through), 1.0 + seed * 0.97))
		st.add_vertex(v[i])


# One of the rim's eight timbers, its middle at angle a: sawn from a plank, so its grain runs straight while it bends. A V where it
# meets the next, whose end it goes a hair into.
static func _felloe(k, a: float, i: int) -> void:
	var half := PI / 8.0
	var rows := [[-half - 0.0018, 0.0045], [-half + 0.0045, 0.0]]
	for j in range(1, 5):
		rows.append([lerpf(-half, half, j / 5.0), 0.0])
	rows.append_array([[half - 0.0045, 0.0], [half + 0.0018, 0.0045]])
	var tone := 0.2 * (MS._h(i, 0.7) - 0.5)
	var col := OAK.lightened(tone) if tone > 0.0 else OAK.darkened(-tone)
	var lift := 0.0018 * (MS._h(i, 0.2) - 0.5)
	var c := 0.008
	# round its section: [radius, height]; every other face an arris, rubbed round
	var sec := [[R_IN + c, 0.0], [R_OUT - c, 0.0], [R_OUT, c], [R_OUT, THICK - c], [R_OUT - c, THICK], [R_IN + c, THICK], [R_IN, THICK - c], [R_IN, c]]
	var at := func(e: Array, r: int) -> Vector3:
		var s: float = rows[r][1]
		return _dir(a + float(rows[r][0])) * clampf(float(e[0]), R_IN + s, R_OUT - s) + Vector3(0, FOOT + clampf(float(e[1]), s, THICK - s) + lift, 0)
	_oak(k, _dir(a) * MID + Vector3(0, FOOT + THICK * 0.5, 0), _dir(a + PI * 0.5), Vector3.UP, MS._h(i, 0.5), func(st: SurfaceTool) -> void:
		for f in 8:
			var worn := f % 2 == 1
			MS._sheet(st, rows.size() - 1, 1, func(r: int, j: int) -> Array:
				var end: bool = float(rows[r][1]) > 0.0
				var cc := col.darkened(0.45) if end else (col if f == 4 or worn else col.darkened(0.2))
				return [at.call(sec[(f + j) % 8], r), Color(cc.r, cc.g, cc.b, 0.25 if worn and not end else 1.0), Vector2.ZERO],
				_dir(a) * float([0, 1, 1, 1, 0, -1, -1, -1][f]) + Vector3.UP * float([-1, -1, 0, 1, 1, 1, 0, -1][f]))
		for e: Array in [[0, -1.0], [rows.size() - 1, 1.0]]:   # (its sawn ends, inside the next one)
			FK.grp(st)
			for f in range(1, 7):
				FK.tri(st, [at.call(sec[0], e[0]), col, Vector2.ZERO], [at.call(sec[f], e[0]), col, Vector2.ZERO], [at.call(sec[f + 1], e[0]), col, Vector2.ZERO], _dir(a + PI * 0.5) * float(e[1])))
	# two oak pegs beside the joints: they hold the dowel in there
	for s: float in [-1.0, 1.0]:
		var p := _dir(a + s * (half - 0.066)) * (MID + 0.012 * s) + Vector3(0, FOOT + THICK - 0.003 + lift, 0)
		_oak(k, p, Vector3.UP, Vector3.RIGHT, MS._h(i, s), func(st: SurfaceTool) -> void: _dome(st, p, Vector3.UP, 0.0085, 0.0052, OAK.darkened(0.3), 6, 1.0))


# A little dome standing on p, facing d: a nail's hammered head, a peg's end.
static func _dome(st: SurfaceTool, p: Vector3, d: Vector3, r: float, h: float, col: Color, n: int, flat := 0.8) -> void:
	var b := MS._to(d)
	MS._sheet(st, 2, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n + p.x * 9.0
		var rr: float = [0.0, r * 0.76, r][i]
		return [p + b * Vector3(cos(a) * rr, [h, h * flat, 0.0][i], sin(a) * rr), col, Vector2.ZERO], func(q: Vector3) -> Vector3: return (q - p) + d * 0.001, 0.4)


static func _nail(k, p: Vector3, d: Vector3, r: float) -> void:
	_dome(_s(k, "x_iron"), p, d, r, r * 0.65, WORN, 6)


static func _spoke(k, a: float, i: int) -> void:
	var d := _dir(a)
	var side := d.cross(Vector3.UP)
	var secs := [[0.04, 0.0155, 0.0175], [0.16, 0.0145, 0.0155], [0.46, 0.0125, 0.0135], [R_IN + 0.02, 0.0165, 0.018]]
	var col := OAK.darkened(0.06 + 0.12 * MS._h(i, 0.9))
	var y := FOOT + THICK * 0.5
	_oak(k, d * 0.33 + Vector3(0, y, 0), d, Vector3.UP, MS._h(i, 0.6), func(st: SurfaceTool) -> void:
		MS._sheet(st, 3, 6, func(r: int, j: int) -> Array:
			var e: Array = secs[r]
			var t := TAU * (j % 6) / 6.0
			return [d * float(e[0]) + side * cos(t) * float(e[1]) + Vector3(0, y + sin(t) * float(e[2]), 0), col, Vector2.ZERO],
			func(p: Vector3) -> Vector3: return p - d * p.dot(d) - Vector3(0, y, 0)))


# The iron tyre, shrunk on round the felloes, a nail in each.
static func _tyre(k) -> void:
	var st := _s(k, "x_iron")
	var y0 := FOOT + 0.016
	var y1 := FOOT + 0.06
	var sec := [[R_OUT - 0.006, y0], [R_TYRE, y0], [R_TYRE, y1], [R_OUT - 0.006, y1]]
	for f in 3:
		MS._sheet(st, 1, 48, func(i: int, j: int) -> Array:
			return [_dir(TAU * (j % 48) / 48.0) * float(sec[f + i][0]) + Vector3(0, sec[f + i][1], 0), IRON if f == 1 else WORN, Vector2.ZERO],
			func(p: Vector3) -> Vector3: return [Vector3.DOWN, p * Vector3(1, 0, 1), Vector3.UP][f], 0.3)
	for i in 8:
		var d := _dir(TAU * i / 8.0 + 0.03 * sin(i * 5.0))
		_nail(k, d * (R_TYRE - 0.0045) + Vector3(0, (y0 + y1) * 0.5 + 0.002 * sin(i * 3.0), 0), d, 0.0085)


# An iron strap over a joint, up the inside, across the top and down to the tyre, nailed.
static func _strap(k, a: float) -> void:
	var st := _s(k, "x_iron")
	var d := _dir(a)
	var side := d.cross(Vector3.UP)
	var t := 0.0042
	var c := 0.008
	var path := [[R_IN, 0.012, -1.0, 0.0], [R_IN, THICK - c, -1.0, 0.4], [R_IN + c, THICK, -0.4, 1.0], [R_OUT - c, THICK, 0.4, 1.0], [R_OUT, THICK - c, 1.0, 0.4], [R_OUT, 0.056, 1.0, 0.0]]
	var at := func(i: int, out: float, w: float) -> Vector3:
		var e: Array = path[i]
		return d * (float(e[0]) + float(e[2]) * out) + Vector3(0, FOOT + float(e[1]) + float(e[3]) * out, 0) + side * w
	var hw := 0.019
	for i in 5:   # (each bend crisp)
		var n: Vector3 = d * (float(path[i][2]) + float(path[i + 1][2])) + Vector3.UP * (float(path[i][3]) + float(path[i + 1][3]))
		MS._sheet(st, 1, 1, func(r: int, j: int) -> Array: return [at.call(i + r, t, hw if j == 0 else -hw), IRON, Vector2.ZERO], n, 0.3)
	for s: float in [-1.0, 1.0]:
		MS._sheet(st, 5, 1, func(r: int, j: int) -> Array: return [at.call(r, t if j == 0 else -0.004, hw * s), WORN, Vector2.ZERO], side * s, 0.3)
	for e: Array in [[0, Vector3.DOWN], [5, Vector3.DOWN]]:
		MS._sheet(st, 1, 1, func(r: int, j: int) -> Array: return [at.call(e[0], t if r == 0 else -0.004, hw if j == 0 else -hw), WORN, Vector2.ZERO], e[1], 0.3)
	for r: float in [R_IN + 0.026, R_OUT - 0.024]:
		_nail(k, d * r + Vector3(0, FOOT + THICK + t - 0.0012, 0), Vector3.UP, 0.0072)


# The hub: turned oak, two iron bands, an iron cap with a knob on top, one with an eye below: the long chain hangs from it.
static func _hub(k) -> void:
	var y0 := FOOT - 0.032
	var n := 12
	var prof := [[0.03, 0.0], [0.043, 0.004], [0.047, 0.03], [0.058, 0.044], [0.058, 0.11], [0.047, 0.124], [0.043, 0.15], [0.03, 0.154]]
	_oak(k, Vector3(0.05, y0, 0.02), Vector3.UP, Vector3.BACK, 0.7, func(st: SurfaceTool) -> void:
		MS._sheet(st, 7, n, func(i: int, j: int) -> Array:
			return [_dir(TAU * (j % n) / n) * float(prof[i][0]) + Vector3(0, y0 + float(prof[i][1]), 0), OAK.darkened(0.12), Vector2.ZERO],
			func(p: Vector3) -> Vector3: return p * Vector3(1, 0, 1)))
	var ir := _s(k, "x_iron")
	for y: float in [0.012, 0.127]:
		k.lathe(ir, [[0.042, y0 + y, WORN], [0.0505, y0 + y, null, true], [0.0505, y0 + y + 0.016, IRON, true], [0.042, y0 + y + 0.016]], n)
	k.lathe(ir, [[0.034, y0 + 0.151, IRON], [0.034, y0 + 0.158, null, true], [0.012, y0 + 0.164], [0.009, y0 + 0.17], [0.0145, y0 + 0.18], [0.011, y0 + 0.19], [0.0, y0 + 0.193]], 10)
	k.lathe(ir, [[0.0, y0 - 0.012, IRON], [0.034, y0 - 0.004, null, true], [0.034, y0 + 0.003]], 10)
	_staple(k, Vector3(0, y0 - 0.017, 0), Vector3.DOWN, Vector3.RIGHT, 0.0135, 0.0056, 0.016)
	_hang(k, Vector3(0, y0 - 0.0305, 0), 0.0056, Vector3.BACK, [[0.0878, 0.05, 0.0064], [0.095, 0.051, 0.0064], [0.092, 0.05, 0.0064]], 0.044, 0.0072, 0.5)


# The round plate on the ceiling, its stem, and the ring the four chains are linked to, held by four short arms.
static func _mount(k, top: float, y: float) -> void:
	var ir := _s(k, "x_iron")
	k.lathe(ir, [[0.0, y - 0.02, IRON], [0.013, y - 0.012], [0.017, y], [0.0115, y + 0.017], [0.0115, top - 0.038], [0.023, top - 0.028], [0.066, top - 0.018, null, true], [0.082, top - 0.0165], [0.086, top - 0.012, null, true], [0.086, top], [0.0, top]], 18)
	k.torus(ir, Vector3(0, y, 0), Vector3.UP, 0.06, 0.009, WORN, 18, 5)
	for i in 4:
		var d := _dir(TAU * (i * 2 + 1.5) / 8.0)
		k.tube(ir, [d * 0.008 + Vector3(0, y + 0.002, 0), d * 0.035 + Vector3(0, y + 0.009, 0), d * 0.06 + Vector3(0, y + 0.001, 0)], 0.0072, IRON, 5, false)
		_nail(k, d * 0.0735 + Vector3(0, top - 0.0165, 0), Vector3.DOWN, 0.0078)


# A staple: a loop of bar whose two legs go into what it is driven into. c the loop's middle, up the way it stands, side the way it is wide.
static func _staple(k, c: Vector3, up: Vector3, side: Vector3, r: float, bar: float, leg: float) -> void:
	side = (side - up * side.dot(up)).normalized()
	var pts := [c + side * r - up * leg]
	for j in 5:
		var a := PI * j / 4.0
		pts.append(c + (side * cos(a) + up * sin(a)) * r)
	pts.append(c - side * r - up * leg)
	k.tube(_s(k, "x_iron"), pts, bar, WORN, 5, false)


# One link: an oval of round bar, its middle at c, `along` the chain, l long and w wide over all, r its bar.
static func _link(k, c: Vector3, along: Vector3, side: Vector3, l: float, w: float, r: float, seed: float, n := 5) -> void:
	var nrm := along.cross(side)
	var rw := w * 0.5 - r
	var s := l * 0.5 - r - rw
	var pts := []
	for e: float in [1.0, -1.0]:
		for j in 4:
			var a := PI * j / 3.0
			pts.append([(side * cos(a) * rw + along * (sin(a) * rw + s)) * e, (side * cos(a) + along * sin(a)) * e, 1.03 if j % 3 == 0 else 1.13])
	var col := WORN.darkened(0.16 * MS._h(seed, 0.3))
	MS._sheet(_s(k, "x_iron"), 8, n, func(i: int, j: int) -> Array:
		var e: Array = pts[i % 8]
		var b := TAU * (j % n) / n
		return [c + (e[0] as Vector3) + (e[1] as Vector3) * cos(b) * r * float(e[2]) + nrm * sin(b) * r, col, Vector2.ZERO],
		func(p: Vector3) -> Vector3:
			var q := p - c
			var x := q.dot(side)
			var y := q.dot(along)
			var core := side * signf(x) * rw + along * clampf(y, -s, s) if absf(y) <= s else along * signf(y) * s + (side * x + along * (y - signf(y) * s)).normalized() * rw
			return q - core, MS._h(seed, 0.8))


# A taut chain of n links from the ring's bar at a (bar_a thick) to the eye's at b. `across`: which way the ring's bar runs there. Each
# link a quarter turn from the last and sitting in it; no two hang quite alike.
static func _chain(k, a: Vector3, b: Vector3, across: Vector3, n: int, r: float, bar_a: float, bar_b: float, seed: int) -> void:
	var d := (b - a).normalized()
	var flat := across.cross(d).normalized()
	var bite := 0.0008   # (they press into each other a little: never a gap)
	var l := (a.distance_to(b) + 4.0 * r + bar_a + bar_b + (n - 1) * (4.0 * r - bite) - 2.0 * bite) / n
	for i in n:
		var c := a + d * (l * 0.5 - 2.0 * r - bar_a + bite + i * (l - 4.0 * r + bite))
		var turn := 0.22 * (MS._h(i + seed * 31, 0.4) - 0.5)
		_link(k, c, d, (flat if i % 2 == 0 else across).rotated(d, turn), l, 0.053 + 0.003 * (MS._h(i + seed * 17, 0.9) - 0.5), r, i + seed * 19)


# Links hanging from a bar at p (rb thick), `side` the first one's width, a ring at the end; each link [long, wide, bar].
static func _hang(k, p: Vector3, rb: float, side: Vector3, links: Array, ring: float, bar: float, seed: float) -> void:
	var s := side
	for i in links.size():
		var e: Array = links[i]
		var r: float = e[2]
		var c := p + Vector3(0, rb + r - 0.0006 - (float(e[0]) * 0.5 - r), 0)
		_link(k, c, Vector3.UP, s.rotated(Vector3.UP, 0.3 * (MS._h(i, seed) - 0.5)), e[0], e[1], r, i + seed * 7.0, 5 if r > 0.005 else 4)
		p = c - Vector3(0, float(e[0]) * 0.5 - r, 0)
		rb = r
		s = s.cross(Vector3.UP)
	k.torus(_s(k, "x_iron"), p + Vector3(0, rb + bar - 0.0006 - ring, 0), s.cross(Vector3.UP).rotated(Vector3.UP, 0.35 * (MS._h(seed, 0.2) - 0.5)), ring, bar, WORN, 16 if ring > 0.03 else 12, 5)


# What hangs under a joint: something else at each of the four (pots and herbs once hung here).
static func _dangle(k, a: float, which: int) -> void:
	var d := _dir(a)
	var t := d.cross(Vector3.UP)
	var c := d * MID + Vector3(0, FOOT - 0.008, 0)
	_staple(k, c, Vector3.DOWN, t, 0.0115, 0.0046, 0.016)
	var p := c - Vector3(0, 0.0115, 0)
	match which:
		0: _hang(k, p, 0.0046, d, [[0.056, 0.032, 0.0048]], 0.05, 0.006, 0.21)
		1: _hang(k, p, 0.0046, d, [[0.054, 0.031, 0.0046], [0.056, 0.031, 0.0046]], 0.022, 0.0046, 0.55)
		2: _hang(k, p, 0.0046, d, [[0.06, 0.033, 0.0048], [0.058, 0.033, 0.0048]], 0.037, 0.0054, 0.83)
		3: _hang(k, p, 0.0046, d, [[0.054, 0.031, 0.0046]], 0.026, 0.005, 0.37)


# A candle standing at p, h tall: an iron foot and drip pan, wax with its runs, a wick and the flame.
static func _candle(k, p: Vector3, h: float, i: int) -> void:
	k.lathe(_s(k, "x_iron"), [[0.039, 0.0, WORN], [0.039, 0.007, null, true], [0.0155, 0.013, IRON], [0.0225, 0.027], [0.015, 0.039], [0.059, 0.054], [0.0645, 0.063, WORN, true], [0.0605, 0.0635, IRON], [0.032, 0.0565]], 12, p)
	var c := p + Vector3(0, 0.0545, 0)
	var r := 0.036
	var st := _s(k, "wax_lit")
	var ph := MS._h(i, 0.11) * TAU
	var near := func(y: float) -> Color: return Color(WAX.r, WAX.g, WAX.b, clampf(1.0 - (h - y) / 0.1, 0.0, 1.0))
	var prof := [[1.03, 0.0], [0.99, h - 0.032], [0.97, h - 0.005], [0.86, h], [0.62, h - 0.006], [0.0, h - 0.0085]]
	MS._sheet(st, 5, 12, func(q: int, j: int) -> Array:
		var a := TAU * (j % 12) / 12.0
		var y: float = prof[q][1]
		if q >= 2 and q < 5:   # (its rim has melted down unevenly)
			y -= 0.005 * (0.5 + 0.5 * sin(a + ph)) + 0.0014 * sin(a * 3.0 + ph)
		return [c + _dir(a) * r * float(prof[q][0]) + Vector3(0, y, 0), near.call(y), Vector2.ZERO],
		func(v: Vector3) -> Vector3: return (v - c) * Vector3(1, 0, 1) + Vector3.UP * 0.0001, MS._h(i, 0.4))
	# wax that ran over where the rim is lowest, and down to where it set
	for j in 2 + i % 2:
		var a: float = PI * 0.5 - ph + float([0.0, 2.3, -1.7][j]) + 0.5 * (MS._h(i * 3 + j, 0.6) - 0.5)
		var ln: float = (h - 0.006) * (float([0.85, 0.5, 0.36][j]) + 0.2 * (MS._h(i * 3 + j, 0.2) - 0.5))
		var w := 0.0048 - 0.0006 * j
		var d := _dir(a)
		var pts := [c + d * r * 0.86 + Vector3(0, h - 0.0075, 0), c + d * r * 1.0 + Vector3(0, h - 0.0105, 0), c + d * r * 1.02 + Vector3(0, h - ln * 0.7, 0), c + d * r * 1.03 + Vector3(0, h - ln, 0)]
		FK.sweep(st, pts, [w * 0.7, w, w * 0.8, w * 1.25], [near.call(h), near.call(h), near.call(h - ln * 0.7), near.call(h - ln)], 4, MS._h(j), d.cross(Vector3.UP))
	var bend := _dir(ph) * 0.002
	k.tube(k.st("pitch"), [c + Vector3(0, h - 0.012, 0), c + Vector3(0, h + 0.004, 0), c + bend + Vector3(0, h + 0.013, 0)], 0.0018, Color(0.1, 0.08, 0.07), 4)
	FlameFX.add(k.st("flame_candle"), c + bend * 0.5 + Vector3(0, h + 0.001, 0), 0.074 + 0.01 * MS._h(i, 0.77), 0.0175, {"seed": MS._h(i, 0.93), "wild": 0.04, "cards": 1})


# ---------------------------------------------------------------- the enamel shade

# A point on the enamel bowl's curve, a superellipse: t 0 at the rim, up to PI / 2 in the middle of its top; a wide, b high, y0 its foot.
static func _bowl(t: float, a: float, b: float, y0: float) -> Array:
	return [a * pow(cos(t), 2.0 / BOWL.z), y0 + b * pow(sin(t), 2.0 / BOWL.z)]


static func _enamel(k) -> Array:
	var top := 1.0
	var e: SurfaceTool = k.st("enamel")
	# the bowl, spun from steel (a curve the shader knows too: alpha 0), its edge rolled round a wire and dipped dark
	var bowl := []
	for i in 11:
		bowl.append(_bowl(PI * 0.434 * i / 10.0, BOWL.x, BOWL.y, 0.007))
	bowl[0].append(Color(TEAL.r, TEAL.g, TEAL.b, 0.0))
	k.lathe(e, bowl, 48)
	var roll := []
	for j in 7:
		var a := PI + TAU * j / 6.0
		roll.append([0.2445 + cos(a) * 0.0055, 0.0055 + sin(a) * 0.0055])
	roll[0].append(RIM)
	k.lathe(e, roll, 48)
	# the neck: a step, then up in a taper
	k.lathe(e, [[0.079, 0.176, TEAL], [0.0775, 0.1855], [0.074, 0.189], [0.066, 0.1905, null, true], [0.0565, 0.1955], [0.0525, 0.204], [0.0455, 0.288], [0.0425, 0.2925], [0.036, 0.294], [0.0, 0.294]], 26)
	# the inside: white
	var inner := [[0.0, 0.1787]]
	for i in 7:
		inner.append(_bowl(PI * 0.45 * (6 - i) / 6.0, BOWL.x - 0.0022, BOWL.y - 0.005, 0.0065))
	inner[0].append(WHITE)
	k.lathe(k.st("enamel_in"), inner, 48)
	var b: SurfaceTool = k.st("satin")
	k.lathe(b, [[0.0, 0.108, Color(0.16, 0.155, 0.15)], [0.019, 0.108, null, true], [0.0205, 0.112], [0.0205, 0.15, null, true], [0.027, 0.152], [0.027, 0.18]], 16)   # (the lamp holder)
	k.blob(k.st("opal"), Vector3(0, 0.0635, 0), Vector3(0.05, 0.05, 0.05), Color.WHITE, 10, 18)
	# a black cap, the cord grip with its ribs, the cord
	k.lathe(b, [[0.0325, 0.29, WS.BLACK], [0.0335, 0.297], [0.031, 0.305], [0.024, 0.3115], [0.0145, 0.3145, null, true], [0.0125, 0.3165, null, true], [0.0125, 0.321], [0.011, 0.3225], [0.0118, 0.324], [0.0118, 0.329], [0.0104, 0.3305], [0.011, 0.332], [0.0108, 0.3405], [0.0085, 0.3445, null, true], [0.0, 0.3445]], 16)
	k.bar(b, Vector3(0, 0.335, 0), Vector3(0, top - 0.03, 0), 0.0058, WS.BLACK.lightened(0.03), 10, false)
	k.lathe(b, [[0.0, top - 0.039, WS.BLACK], [0.0095, top - 0.0385, null, true], [0.011, top - 0.028], [0.02, top - 0.0255], [0.044, top - 0.0215], [0.0515, top - 0.016], [0.053, top - 0.01, null, true], [0.053, top], [0.0, top]], 24)
	k.cyl_shape(Vector3(0, 0.09, 0), 0.22, 0.18)
	k.cyl_shape(Vector3(0, 0.24, 0), 0.05, 0.14)
	return [Vector3(0, -0.75, 0), SOFT, 1.35, 7.5, 2.0]   # (well under the shade: metal, so the table and floor get the light, not the ceiling)


# ---------------------------------------------------------------- the glass globes

static func _globes(k) -> Array:
	var top := 0.9
	var g: SurfaceTool = k.st("brushed")
	var under := top - 0.045
	k.lathe(g, [[0.0, under, BRASS], [0.244, under, null, true], [0.25, under + 0.005, null, true], [0.25, top, null, true], [0.0, top]], 56)
	k.lathe(g, [[0.0, under - 0.0145, BRASS], [0.007, under - 0.0132], [0.0118, under - 0.0092], [0.0138, under - 0.003], [0.0138, under + 0.002]], 16)   # (the nut that holds it)
	# where each hangs (from the front, going round) and how high its middle is: at least 3 cm of air between any two
	for e: Array in [[90.0, 0.18, 0.09], [17.0, 0.184, 0.225], [-54.0, 0.178, 0.37], [-128.0, 0.182, 0.475], [163.0, 0.18, 0.3]]:
		var p := _dir(deg_to_rad(e[0])) * float(e[1])
		_globe(k, p + Vector3(0, e[2], 0), under)
		k.cyl_shape(p + Vector3(0, e[2], 0), 0.085, 0.17)
	k.cyl_shape(Vector3(0, top - 0.0225, 0), 0.25, 0.045)
	return [Vector3(0, 0.16, 0), SOFT, 1.3, 7.5, 1.4]


static func _globe(k, c: Vector3, under: float) -> void:
	# the glass (told where its middle is: UV its x and y, UV2.x its z)
	var s := _s(k, "globe")
	s.set_uv2(Vector2(c.z, 0.0))
	var at := func(i: int, j: int) -> Vector3:
		var t := PI * i / 14.0
		return c + Vector3(cos(TAU * j / 28.0) * sin(t), -cos(t), sin(TAU * j / 28.0) * sin(t)) * R_GLOBE
	k.grp(s)
	for i in 13:   # (its top is in the cup)
		for j in 28:
			var q := [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)]
			var mid := Vector2(c.x, c.y)
			k.tri(s, q[0], q[1], q[2], Color.WHITE, (q[0] as Vector3) + q[2] - c * 2.0, mid, mid, mid)
			if i > 0:
				k.tri(s, q[0], q[2], q[3], Color.WHITE, (q[0] as Vector3) + q[2] - c * 2.0, mid, mid, mid)
	# the cup on its shoulders, the lamp holder in it, a grommet where the cord comes out of the plate
	var g: SurfaceTool = k.st("brushed")
	k.lathe(g, [[0.03, 0.08, BRASS], [0.0465, 0.0755, null, true], [0.0475, 0.0785], [0.0445, 0.0875], [0.036, 0.0955], [0.024, 0.1005], [0.0165, 0.102, null, true], [0.0165, 0.134], [0.0145, 0.1365, null, true], [0.006, 0.1375], [0.0025, 0.144]], 20, c)
	k.bar(k.st("satin"), c + Vector3(0, 0.138, 0), Vector3(c.x, under - 0.02, c.z), 0.0034, WS.BLACK, 7, false)
	k.lathe(g, [[0.002, under - 0.03, BRASS], [0.0075, under - 0.029, null, true], [0.0088, under - 0.0265], [0.0088, under - 0.0095, null, true], [0.014, under - 0.0085], [0.0155, under - 0.005, null, true], [0.0155, under + 0.002]], 14, Vector3(c.x, 0, c.z))


# ---------------------------------------------------------------- substances

const POOL := """
	float tn = atan(lp.z, lp.x) / 0.785398;
	float da = abs(fract(tn + 0.5) - 0.5) * 0.785398 * length(lp.xz);
	float dr = length(lp.xz) - 0.672;
	float dc = da * da + dr * dr;
	float pool = pow(0.034 / (0.034 + dc), 1.5) * smoothstep(0.045, 0.115, sqrt(dc)) * step(0.55, length(lp.xz));
	EMISSION = ALBEDO * vec3(1.0, 0.6, 0.27) * max(lup.y, 0.0) * (0.12 + 0.9 * pool);
"""

# Wax: the flame shines down into the top of it.
const WAX_LIT := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	float near = pow(clamp(COLOR.a, 0.0, 1.0), 1.4);   // (clamped: a hair under nothing at an edge would be a white spark)
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = base * (0.9 + 0.12 * n3(lp * 55.0)) * mix(0.82, 0.3, near);
	ROUGHNESS = 0.5;
	SPECULAR = 0.35;
	EMISSION = mix(vec3(0.62, 0.24, 0.05), vec3(0.76, 0.46, 0.15), near) * near * (0.6 + 0.4 * f);
}
"""

# Stoved enamel, glossy: what it shows of a room (light from above, a dark horizon, one tall window and a lesser one) is drawn on, strong
# enough to read as gloss and never white; the sun's own glint stays small. Three chips at the rim, a pale ground coat round the dark steel.
const ENAMEL := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
float chip(vec3 at, float r) { return length(lp - at) - r - 0.0026 * (n3(lp * 340.0) - 0.5) - 0.003 * (n3(lp * 130.0 + 5.0) - 0.5); }
float window(vec2 q, vec2 half_) { vec2 d = abs(q) - half_; return 1.0 - smoothstep(-0.03, 0.03, length(max(d + 0.05, vec2(0.0))) - 0.05); }
void fragment() {
	if (COLOR.a < 0.5) {   // (the bowl's own curve, not its facets': the window on it has clean edges)
		vec2 at = max(vec2(length(lp.xz) / 0.2425, (lp.y - 0.007) / 0.1775), vec2(0.0));
		vec2 up = pow(at, vec2(1.6)) / vec2(0.2425, 0.1775);
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(lp.x / length(lp.xz) * up.x, up.y, lp.z / length(lp.xz) * up.x, 0.0)).xyz);
	}
	vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float az = atan(rv.x, rv.z);
	float el = asin(clamp(rv.y, -1.0, 1.0));
	float to = mod(az + 0.85 + 3.14159, 6.28318) - 3.14159;
	float to2 = mod(az - 1.9 + 3.14159, 6.28318) - 3.14159;
	float win = window(vec2(to, el - 0.44), vec2(0.56, 0.42)) * (0.7 + 0.3 * smoothstep(0.0, 0.8, el)) + window(vec2(to2, el - 0.42), vec2(0.13, 0.36)) * 0.45;
	win *= abs(COLOR.a - 0.8) < 0.05 ? 0.15 : 1.0;   // (little of it on the dark rim)
	float hor = exp(-pow((rv.y + 0.1) / 0.22, 2.0));
	vec3 c = COLOR.rgb * (0.96 + 0.07 * n3(lp * 11.0));
	c *= mix(0.66, 1.16, smoothstep(-0.5, 0.9, rv.y)) - 0.24 * hor;
	c = mix(c, 0.53 + 0.32 * COLOR.rgb / max(max(COLOR.r, COLOR.g), max(COLOR.b, 0.05)), win * 0.62);   // (the window, in the glaze's own hue)
	c += vec3(0.6, 0.72, 0.75) * fres * 0.14;
	float d = min(min(chip(vec3(0.1575, 0.011, 0.1845), 0.0052), chip(vec3(0.172, 0.0105, 0.171), 0.0026)), chip(vec3(-0.2335, 0.012, -0.0645), 0.0045));
	float px = fwidth(lp.y) + fwidth(lp.x) + 0.0003;
	float bare = 1.0 - smoothstep(0.0, px, d);
	float ground = 1.0 - smoothstep(0.0011, 0.0011 + px, d);
	c = mix(c, vec3(0.7, 0.72, 0.7), ground);
	c = mix(c, vec3(0.13, 0.115, 0.11) * (0.8 + 0.5 * n3(lp * 420.0)), bare);
	ALBEDO = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = mix(0.3, 0.8, ground);
	SPECULAR = 0.12;
}
"""

# White enamel with the bulb's light on it.
const ENAMEL_IN := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	float near = clamp(1.25 - (distance(vec2(length(lp.xz), lp.y), vec2(0.0, 0.066)) - 0.05) / 0.19, 0.0, 1.0);   // (how near the bulb)
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = base * mix(0.42, 0.2, near);
	ROUGHNESS = 0.45;
	SPECULAR = 0.3;
	EMISSION = mix(vec3(0.34, 0.275, 0.195), vec3(0.76, 0.66, 0.49), near * near) * (0.92 + 0.08 * f);
}
"""

# How far a sight line passes from the globe's middle says what it goes through: under CORE of its radius the opal globe inside. Round
# that smoky glass, lit from within, deeper toward the rim, a window's gleam on it.
const GLOBE := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
const float CORE = 0.6;
const float R = 0.09;
varying vec3 off;        // from the globe's middle, in its own space (as the eye)
varying vec3 eye;
void vertex() {
	vec3 mid = vec3(UV, UV2.x);
	off = VERTEX - mid;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - mid;
}
void fragment() {
	vec3 rd = normalize(off - eye);
	float b = dot(eye, rd);
	float s = sqrt(max(dot(eye, eye) - b * b, 0.0)) / R;
	float px = fwidth(s);
	float in_core = 1.0 - smoothstep(CORE - 0.015 - px, CORE + 0.015 + px, s);
	float deep = sqrt(max(1.0 - (s * s) / (CORE * CORE), 0.0));
	vec3 opal = mix(vec3(0.86, 0.66, 0.4), vec3(0.93, 0.84, 0.66), smoothstep(0.0, 0.65, deep));
	float halo = exp(-max(s - CORE, 0.0) / 0.17);
	vec3 smoke = mix(vec3(0.17, 0.135, 0.1), vec3(0.62, 0.46, 0.29), halo);
	smoke += vec3(0.3, 0.26, 0.21) * smoothstep(0.88, 1.0, s);
	// where the line meets the skin, and what that shows of a room
	vec3 n = normalize(eye + rd * (-b - sqrt(max(R * R * (1.0 - min(s * s, 1.0)), 0.0))));
	vec3 rv = normalize((MODEL_MATRIX * vec4(reflect(rd, n), 0.0)).xyz);
	float el = asin(clamp(rv.y, -1.0, 1.0));
	float to = mod(atan(rv.x, rv.z) + 0.85 + 3.14159, 6.28318) - 3.14159;
	vec2 q = abs(vec2(to, el - 0.62)) - vec2(0.42, 0.33);
	float win = 1.0 - smoothstep(-0.03, 0.05, max(q.x, q.y));
	vec3 c = mix(smoke, opal, in_core);
	ALBEDO = mix(c, vec3(0.9, 0.86, 0.78), win * 0.42);
}
"""

# Brass brushed on the lathe: fine rings round its axis, and the bright fans they throw toward the light (a gleam wherever the
# rings run square to the half-way direction).
const BRUSHED := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 tw;
NOISE
void vertex() {
	float a = UV.x * 6.28318;
	tw = (MODEL_MATRIX * vec4(-sin(a), 0.0, cos(a), 0.0)).xyz;
}
void fragment() {
	float a = UV.x * 6.28318;
	float w = fwidth(UV.y);
	float gr = mix(0.5, n3(vec3(UV.y * 1500.0, cos(a) * 3.0, sin(a) * 3.0)), 1.0 - smoothstep(0.0004, 0.0012, w));
	float wide = n3(vec3(UV.y * 260.0, cos(a) * 1.5, sin(a) * 1.5 + 7.0));
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 t = normalize(tw);
	float fan = 0.0;
	for (int i = 0; i < 2; i++) {
		vec3 l = i == 0 ? normalize(vec3(-0.55, 0.25, 0.8)) : normalize(vec3(0.8, 0.1, -0.6));
		float th = dot(t, normalize(l + v));
		fan += pow(max(1.0 - th * th, 0.0), 22.0) * (i == 0 ? 1.0 : 0.6);
	}
	vec3 rv = reflect(-v, n);
	float sky = smoothstep(-0.7, 0.8, rv.y);
	float under = smoothstep(0.3, 0.9, -n.y);   // (a wide flat face: there the fans show; a round thing has its own gleam)
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	base *= (0.7 + 0.28 * sky + mix(0.3, 0.75, under) * fan) * (0.86 + 0.16 * gr + 0.12 * wide);
	ALBEDO = min(base, vec3(0.8));
	METALLIC = 0.35;
	ROUGHNESS = 0.42 + 0.12 * gr;
	SPECULAR = 0.45;
	EMISSION = base * vec3(0.16, 0.135, 0.1);   // (the globes' light on it)
}
"""
