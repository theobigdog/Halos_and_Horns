# Knitted basics (Dec 22): a waffle henley and a cable sweater, over panel.gd. A piece is a list of options over HENLEY or SWEATER:
#   top(sk, prefix, skin_hex, o)   o["cut"]: "henley" or "sweater"; cloth.gd's TEE and HOODIE options hold where they make sense
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Cut = preload("res://scripts/tall/basics/cut.gd")
const Cloth = preload("res://scripts/tall/basics/cloth.gd")
const T = preload("res://scripts/tall/basics/trim.gd")
const P = preload("res://scripts/tall/basics/panel.gd")

const HENLEY := {
	"cut": "henley",
	"cloth": "#9db694",
	"stitch": "#d9a036",
	"rib": "", "cuff": null,
	"trim": "#f3e9d2",           # the collar, the placket, the cuffs
	"cord": "#d9a036",           # round them
	"button": "#dba63c",
	"feather": {"col": "#e0a83c", "rib": "#fff0c8"},      # on his heart
	"patch": {"col": "#f3e9d2", "stitch": "#d9a036"},     # at the elbows
	"hem": 1.085, "hem_cut": "tail",
	"sleeve": 0.925,
	"ease": 0.014, "sleeve_ease": 0.016,
	"neck": [1.864, 1.904, 1.89, 0.0],
	"slit": 0.037,               # how far the placket stands open
	"fold": 1.25,
}
const SWEATER := {
	"cut": "sweater",
	"cloth": "#d9a13c",
	"stitch": "",
	"rib": "",
	"hem": 1.09,
	"sleeve": 0.915,
	"ease": 0.024, "sleeve_ease": 0.024,
	"neck": [1.862, 1.902, 1.888, 0.0],
	"fold": 0.75,
	"cables": true,
	"stripes": "",
	"band": [1.578, 0.5],        # where the knitted stars start: how high on the body, how far out on the sleeves
	"paint": {},
}
const WALE := 0.01271            # (the shader's stitch)

static var _cache := {}


static func top(sk: Skeleton3D, prefix: String, skin_hex: String, opts: Dictionary) -> void:
	var henley := str(opts["cut"]) == "henley"
	var o: Dictionary = (HENLEY if henley else SWEATER).merged(opts, true)
	var c = Cut.on(sk)
	var key := "%s %s" % [c.kind, str(o)]
	var nl = c.neckline(o["neck"][0], o["neck"][1], o["neck"][2], o["neck"][3])
	if henley:
		nl = _slit(nl, float(o["slit"]))
	if not _cache.has(key):
		_cache[key] = _henley(c, o, nl) if henley else _sweater(c, o, nl)
	P.put(sk, prefix, skin_hex, o, nl, float(o["sleeve"]) + 0.04, _cache[key])


# ================================================================ a henley

const SLIT := [1.0, 0.72, 0.36, 0.0]      # (every 5 degrees from the front's middle)

static func _slit(nl, deep: float) -> Cut.Neckline:
	var n := Cut.Neckline.new()
	n.ys = nl.ys.duplicate()
	for i in range(-3, 4):
		n.ys[18 + i] = nl.ys[18 + i] - deep * float(SLIT[absi(i)])
	return n


static func _henley(c, o: Dictionary, nl) -> ArrayMesh:
	var so := o.merged({"cut": "tee", "rib": o["trim"]}, true)
	var sh := Cloth.Shell.new(c, so)
	var sl := P.Long.new(c, so, sh.lie)
	var weave := P.Weave.new(sh)
	var tint := Cloth.col(o["cloth"])
	var trim := Cloth.col(o["trim"])
	var cord := Cloth.col(o["cord"])
	var b := K.Bag.new()
	var fix := []
	b.use(Cloth._hem_rule(c.rule()))
	var d5 := deg_to_rad(5.0)
	var cols := P.closed_cols(52, [-3 * d5, -2 * d5, -d5, 0.0, d5, 2 * d5, 3 * d5])
	P.body(b, sh, nl, P.rows(sh, sh.hem), func(_i: int) -> Array: return cols, {"part": Cloth.P_WAFFLE, "tint": tint}, fix, weave)
	b.use(c.rule())
	for side: float in [-1.0, 1.0]:
		P.sleeve(b, sl, side, tint, fix, Cloth.P_WAFFLE, 0.0089, 50)
		var on := Cloth.on_sleeve(sl, side)
		var cuff := -float(o["sleeve"]) + 0.004
		T.piping(b, T.ring(on, Cloth.ARM_ROUND, cuff, 20, 0.0012), 0.0024, cord, T.P_SATIN, true)
		if o["patch"] != null:
			var at := Vector2(-Cloth.ARM_ROUND * 0.25, -(c.fig.ELBOW_X + 0.004))
			P.disc(b, on, at, 0.037, 0.054, 0.0026, Cloth.col(o["patch"]["col"]), Cloth.P_FLEECE)
			var ring := []
			for i in 17:
				ring.append(at + Vector2(cos(TAU * i / 16.0) * 0.0365, sin(TAU * i / 16.0) * 0.0535))
			T.stitches(b, func(q: Vector2, d: float) -> Vector3: return on.call(q, d + 0.0022), ring, 0.0135, 0.004, 0.0018, Cloth.col(o["patch"]["stitch"]), PI * 0.5 - 0.3)
	# the collar band, open in front
	var lie: float = sh.lie
	var prof := [[-0.0035, lie - 0.001, 0.7], [-0.001, lie + 0.0018, 0.85], [0.005, lie + 0.0028, 1.0], [0.016, lie + 0.0024, 1.0], [0.0215, lie + 0.0008, 1.0], [0.0228, lie - 0.0014, 0.9],
			[0.02, lie - 0.0038, 0.85], [0.014, 0.0012, 0.75], [0.002, -0.006, 0.6]]
	P.ring(b, c, nl, prof, 40, trim, Cloth.P_RIB, P.FRONT - 3 * d5, P.FRONT + 3 * d5 - TAU)
	# the placket: his right strip under, his left one over it and on down
	var on := Cloth.on_top(sh)
	var y0 := float(o["neck"][0])
	var foot := y0 - 0.165
	var under := [Vector2(-0.047, y0 + 0.004), Vector2(-0.031, y0 - 0.0145), Vector2(-0.015, y0 - 0.034), Vector2(-0.003, y0 - 0.056)]
	var over := [Vector2(0.047, y0 + 0.004), Vector2(0.031, y0 - 0.0145), Vector2(0.014, y0 - 0.034), Vector2(0.002, y0 - 0.056), Vector2(0.0, y0 - 0.08), Vector2(0.0, foot + 0.02), Vector2(0.0, foot)]
	_strip(b, on, under, 6, 0.0118, 0.0008, trim, cord)
	_strip(b, on, over, 15, 0.0128, 0.0018, trim, cord)
	var end := P.spot(on, Vector2(0.0, foot), 0.0014)
	T.piping(b, T.run(end, [Vector2(-0.0138, 0.0), Vector2.ZERO, Vector2(0.0138, 0.0)], 0, 0.0, false), 0.0024, cord)
	var bc := Cloth.col(o["button"])
	P.button(b, on, Vector2(-0.0275, y0 - 0.018), 0.0078, bc, Cloth.P_METAL, 0.0036)
	P.buttonhole(b, on, Vector2(0.0275, y0 - 0.019), 0.014, cord, Vector2(0.5, 0.86), 0.0046)
	for y: float in [y0 - 0.082, y0 - 0.13]:
		P.button(b, on, Vector2(0.0, y), 0.0078, bc, Cloth.P_METAL, 0.0046)
	if o["feather"] != null:
		T.feather(b, on, [Vector2(0.066, 1.6), Vector2(0.072, 1.635), Vector2(0.087, 1.668), Vector2(0.11, 1.697)], 0.0165, Cloth.col(o["feather"]["col"]), Cloth.col(o["feather"]["rib"]), 0.0008, 20)
	return P.finish(b, fix, c.fig.ELBOW_X)


# A strip of cloth sewn down, corded along both sides.
static func _strip(b, on: Callable, pts: Array, n: int, half: float, d: float, tint: Color, cord: Color) -> void:
	var line := T.run(on, pts, n, d)
	T.band(b, line, [[-1.0, -0.12, 0.7], [-0.94, 0.2, 1.0], [0.0, 0.23, 1.0], [0.94, 0.2, 1.0], [1.0, -0.12, 0.7]], tint, Cloth.P_TWILL, false, true, half)
	for s: float in [-1.0, 1.0]:
		var e := [[], []]
		for i in line[0].size():
			var dir: Vector3 = (line[0][mini(i + 1, line[0].size() - 1)] as Vector3) - line[0][maxi(i - 1, 0)]
			e[0].append((line[0][i] as Vector3) + dir.cross(line[1][i]).normalized() * half * s + (line[1][i] as Vector3) * half * 0.1)
			e[1].append(line[1][i])
		T.piping(b, e, 0.002, cord)


# ================================================================ a cable sweater

static func _sweater(c, o: Dictionary, nl) -> ArrayMesh:
	var sh := Cloth.Shell.new(c, o.merged({"cut": "hoodie", "hoodless": true}, true))
	var weave := P.Weave.new(sh)
	var tint := Cloth.col(o["cloth"])
	var rib := Cloth.col(o["rib"], tint.darkened(0.06))
	var b := K.Bag.new()
	var fix := []
	b.use(Cloth._hem_rule(c.rule()))
	var cols := P.closed_cols(48)
	P.body(b, sh, nl, P.rows(sh, sh.hem + Cloth.RIB_H, 0.0225, 0.0095), func(_i: int) -> Array: return cols, {"part": Cloth.P_KNIT, "tint": tint, "hem": false}, fix, weave)
	var from: int = b.v.size()
	Cloth._rib_hem(b, sh, rib)
	for i in range(from, b.v.size()):
		b.part[i] = Cloth.P_CHUNK
	if o["cables"]:
		var on := Cloth.on_top(sh)
		var y0: float = sh.hem + Cloth.RIB_H + 0.01
		var y1 := float(o["band"][0]) - 0.008
		_cable(b, on, 0.0, y0, y1, 3, 0.02, 0.0118, tint)
		for s: float in [-1.0, 1.0]:
			_cable(b, on, 0.088 * s, y0, y1, 2, 0.0105 * s, 0.0118, tint)
	b.use(c.rule())
	for side: float in [-1.0, 1.0]:
		P.sleeve(b, sh, side, tint, fix, Cloth.P_KNIT, WALE, 36, null, 0.0, Cloth.P_CHUNK)
	# a thick rolled collar
	var lie: float = sh.lie
	var prof := [[-0.0065, lie - 0.002, 0.6], [-0.0045, lie + 0.0045, 0.8], [0.004, lie + 0.0085, 1.0], [0.015, lie + 0.0088, 1.0], [0.026, lie + 0.0068, 1.0], [0.0325, lie + 0.0022, 0.95],
			[0.0325, lie - 0.0035, 0.8], [0.024, 0.0012, 0.65], [0.01, -0.006, 0.5]]
	P.ring(b, c, nl, prof, 44, rib, Cloth.P_CHUNK)
	return P.finish(b, fix, c.fig.ELBOW_X)


# Ropes of stitches crossing over and under each other up the front: `n` of them, `wide` to each side of x, each `r` half as wide.
static func _cable(b, on: Callable, x: float, y0: float, y1: float, n: int, wide: float, r: float, tint: Color) -> void:
	var turn := 0.094 if n == 2 else 0.125
	var m := int(ceil((y1 - y0) / 0.0112))
	for s in n:
		var line := [[], []]
		for i in m + 1:
			var y := lerpf(y0, y1, float(i) / m)
			var w := TAU * (y - y0) / turn + TAU * s / n
			var deep := cos(w) * signf(wide) if n == 2 else sin(2.0 * w)
			var q := Vector2(x + wide * sin(w), y)
			# (its two ends go in under the ribbing and the stars)
			var end := smoothstep(0.0, 0.02, minf(y - y0, y1 - y))
			line[0].append(on.call(q, lerpf(-0.004, 0.0024 + 0.0036 * deep, end)))
			line[1].append(T.nrm(on, q))
		var from: int = b.v.size()
		T.band(b, line, [[-1.0, -0.42, 0.45], [-0.6, 0.55, 0.92], [0.0, 0.82, 1.0], [0.6, 0.55, 0.92], [1.0, -0.42, 0.45]], tint, Cloth.P_KNIT, false, false, r)
		for i in range(from, b.v.size()):
			var u: Vector2 = b.uv[i]
			b.uv[i] = Vector2(u.y * 1.05 + WALE * 0.5, u.x)
