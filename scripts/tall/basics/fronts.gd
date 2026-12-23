# Basics that open down the front (Dec 22): shirts and a bomber jacket over a plain T-shirt, over panel.gd. A piece is a list of
# options over SHIRT or JACKET:
#   top(sk, prefix, skin_hex, o)   o["cut"]: "shirt" (woven, a folded collar, sleeves rolled up) or "jacket" (nylon, ribbed, a zip)
# The T-shirt is the shirt's own shell a few mm further in, only where it can be seen, so the two never cross and settle over
# whatever is under them together (fit.gd moves both by the same amount).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Cut = preload("res://scripts/tall/basics/cut.gd")
const Cloth = preload("res://scripts/tall/basics/cloth.gd")
const T = preload("res://scripts/tall/basics/trim.gd")
const P = preload("res://scripts/tall/basics/panel.gd")

const INNER := 0.0035            # the T-shirt off the skin
const SHIRT := {
	"cut": "shirt",
	"cloth": "#f8f5ec",          # (its stripes or checks: "paint", cloth.gd's look_mat; weave_p their repeat, "turns" repeats round a sleeve)
	"stitch": "",
	"plain": "",                 # the collar and the rolled cuffs in a plain color
	"turns": 16,
	"tee": "#f3eee1", "tee_rib": "",
	"tee_hem": 1.1,              # how far down it goes (0: only as far as the opening)
	# the front's two edges from the top down: [height, how far to his left, how far to his right]
	"edges": [[1.85, 0.05, 0.05], [1.76, 0.062, 0.066], [1.6, 0.066, 0.08], [1.4, 0.078, 0.104], [1.25, 0.088, 0.112], [1.05, 0.102, 0.122]],
	"lift": [[1.05, 0.013], [1.25, 0.009], [1.45, 0.006], [1.65, 0.005], [1.78, 0.007], [1.86, 0.002]],      # how far they stand off
	"over": 0.0,                 # buttoned: how far his left front lies over his right
	"button": "#dba63c", "metal": true,
	"buttons": [1.765, 1.68, 1.595, 1.51, 1.425, 1.34, 1.255, 1.17],
	"hole": "#dba63c",
	"collar": {"stand": [0.03, 0.02], "leaf": [0.02, 0.03, 0.07], "out": 0.3},
	"pockets": [1.0],            # which sides have one
	"pocket": [0.098, 1.615, 0.088, 0.1],       # where, and how big
	"flap": false,
	"ragged": 0.0,
	"hem": 1.085, "hem_cut": "tail",
	"sleeve": 0.585, "roll": 0.066,
	"ease": 0.023, "sleeve_ease": 0.021,
	"neck": [1.848, 1.9, 1.888, 0.0],
	"tee_neck": [1.857, 1.904, 1.89, 0.0],
	"fold": 1.15,
	"cuff": null, "rib": "", "band": 1.0, "neck_edge": "",
	"paint": {},
}
const JACKET := {
	"cut": "jacket",
	"cloth": "#4a2452",
	"stitch": "",
	"rib": "#1f1c22",
	"stripes": "",
	"tee": "#232127", "tee_rib": "",
	"metal": "#c9c6c2",
	"edges": [[1.85, 0.052, 0.052], [1.79, 0.046, 0.045], [1.72, 0.03, 0.028], [1.67, 0.0098, 0.0094], [1.64, 0.0064, 0.0064], [1.3, 0.0064, 0.0064], [1.05, 0.0064, 0.0064]],
	"lift": [[1.05, 0.0004], [1.64, 0.0004], [1.72, 0.004], [1.8, 0.0075], [1.86, 0.003]],
	"open": 1.652,               # where the zip is
	# (flames stitched up his left sleeve: "paint" {"print_kind": 5, "print_at": (the sleeve's end, how high, how many), "pr1" .. "pr3"})
	"studs": "",
	"hem": 1.095,
	"sleeve": 0.92,
	"ease": 0.026, "sleeve_ease": 0.023,
	"neck": [1.85, 1.9, 1.888, 0.0],
	"tee_neck": [1.857, 1.904, 1.89, 0.0],
	"fold": 1.0,
	"band": 1.0, "neck_edge": "",
	"paint": {},
}

static var _cache := {}


static func top(sk: Skeleton3D, prefix: String, skin_hex: String, opts: Dictionary) -> void:
	var jacket := str(opts["cut"]) == "jacket"
	var o: Dictionary = (JACKET if jacket else SHIRT).merged(opts, true)
	var c = Cut.on(sk)
	var key := "%s %s" % [c.kind, str(o)]
	var tn: Array = o["tee_neck"]
	var inner = c.neckline(tn[0], tn[1], tn[2], tn[3])
	if not _cache.has(key):
		var nl = c.neckline(o["neck"][0], o["neck"][1], o["neck"][2], o["neck"][3])
		_cache[key] = _jacket(c, o, nl, inner) if jacket else _shirt(c, o, nl, inner)
	P.put(sk, prefix, skin_hex, o, inner, float(o["sleeve"]) + (0.04 if jacket else 0.03), _cache[key])


# What shows of the T-shirt between the two fronts, from its collar down to y1.
static func _tee(b, sh, front: P.Front, nl, o: Dictionary, y1: float, hem: bool, weave, fix: Array) -> void:
	var tint := Cloth.col(o["tee"])
	var deep: float = sh.lie - INNER
	var ys := P.rows(sh, y1, 0.026, 0.012)
	while float(ys[-2]) < y1 + 0.004:
		ys.remove_at(ys.size() - 2)
	var i0 := 0
	while i0 < ys.size() and float(ys[i0]) >= y1 - 0.0001:
		i0 += 1
	ys = ys.slice(0, i0)
	var n := 13
	var cols := func(i: int) -> Array:
		var y: float = Cloth._row_y(ys[i], P.FRONT, nl)
		var m: float = 0.05 / P.Front.per(y)
		var a0: float = minf(front.a_left(y), P.FRONT) - m
		var a1: float = maxf(front.a_right(y), P.FRONT) + m
		var out := []
		for j in n + 1:
			out.append([lerpf(a0, a1, float(j) / n), -deep, 1.0, false])
		return out
	P.body(b, sh, nl, ys, cols, {"part": Cloth.P_JERSEY, "tint": tint, "hem": hem, "hem_y": y1, "u0": 0.0}, fix, weave)


static func _tee_collar(b, sh, nl, o: Dictionary) -> void:
	var was: float = sh.lie
	sh.lie = INNER
	Cloth._crew(b, sh, nl, Cloth.col(o["tee_rib"], Cloth.col(o["tee"])))
	sh.lie = was


# ================================================================ a shirt

static func _shirt(c, o: Dictionary, nl, inner) -> ArrayMesh:
	var sh := P.Outer.new(c, o.merged({"cut": "tee"}, true), 0.0118)
	var weave := P.Weave.new(sh)
	var tint := Cloth.col(o["cloth"])
	# (its collar and rolled cuffs: the same cloth, or a plain one)
	var trim := Cloth.col(o["plain"], tint)
	var trim_part := Cloth.P_SHIRT2 if str(o["plain"]) == "" else Cloth.P_TWILL
	var p := float(o["paint"].get("weave_p", 0.0267))
	var arm_x := float(o["paint"].get("arm_x", 0.205))
	var b := K.Bag.new()
	var fix := []
	var lifts: Array = o["lift"]
	var front := P.Front.new(sh, nl, o["edges"], func(y: float, side: float) -> float:
			# (his left front swings a little further out than his right)
			return K.curve(lifts, y) * (1.0 + 0.25 * side * smoothstep(1.7, 1.2, y)), float(o["over"]))
	b.use(Cloth._hem_rule(c.rule()))
	var short := float(o["tee_hem"]) <= 0.0
	_tee(b, sh, front, inner, o, 1.665 if short else float(o["tee_hem"]), not short, weave, fix)
	front.ys = P.rows(sh, sh.hem, 0.0225, 0.0095)
	P.body(b, sh, nl, front.ys, front.cols, {"part": Cloth.P_SHIRT, "tint": tint, "u0": 0.0, "arm_x": arm_x}, fix, weave)
	for side: float in o["pockets"]:
		_pocket(b, front, o, side, weave, tint)
	var bc := Cloth.col(o["button"])
	var bp := Cloth.P_METAL if o["metal"] else Cloth.P_RUBBER
	var shut := float(o["over"]) > 0.0
	for y: float in o["buttons"]:
		if shut:
			P.button(b, front.on(1.0), Vector2(0.0148, y), 0.0066, bc, bp, 0.0012)
		else:
			P.button(b, front.on(-1.0), Vector2(0.0148, y), 0.0066, bc, bp, 0.0012)
			P.buttonhole(b, front.on(1.0), Vector2(0.0148, y), 0.0125, Cloth.col(o["hole"]))
	b.use(c.rule())
	for side: float in [-1.0, 1.0]:
		P.sleeve(b, sh, side, tint, fix, Cloth.P_SHIRT, p, int(o["turns"]), weave, arm_x)
		P.roll(b, sh, side, float(o["roll"]), trim, trim_part, p, int(o["turns"]))
	_tee_collar(b, sh, inner, o)
	var y0: float = Cloth._row_y(1.9035, P.FRONT, nl)
	P.collar(b, sh, nl, front.a_left(y0) - 0.02, front.a_right(y0) + 0.02 - TAU, (o["collar"] as Dictionary).merged({"d": 0.0105, "tint": trim, "part": trim_part}))
	return P.finish(b, fix)


# A chest pocket, its stripes meeting the shirt's; "flap": with a buttoned flap over it.
static func _pocket(b, front: P.Front, o: Dictionary, side: float, weave, tint: Color) -> void:
	var q: Array = o["pocket"]
	var at := Vector2(float(q[0]) * side, float(q[1]))
	var w := float(q[2])
	var h := float(q[3])
	var from: int = b.v.size()
	T.patch(b, front.skin, at, w, h, 0.0034, tint, Cloth.P_SHIRT2, {"nu": 6, "nv": 6, "point": 0.014, "puff": 0.0016})
	var flap: int = b.v.size()
	if o["flap"]:
		T.patch(b, front.skin, at + Vector2(0.0, h * 0.5 - 0.008), w + 0.008, 0.036, 0.0066, tint, Cloth.P_SHIRT2, {"nu": 6, "nv": 3, "point": 0.013, "puff": 0.001})
	for i in range(from, b.v.size()):
		var p: Vector3 = b.v[i]
		b.uv[i] = Vector2(weave.u(p), p.y)
		if i >= flap:
			b.uv[i] = b.uv[i].rotated(PI * 0.25)      # (cut across the cloth, as a flap is)
	if o["flap"]:
		P.button(b, front.skin, at + Vector2(0.0, h * 0.5 - 0.026), 0.0072, Cloth.col(o["button"]), Cloth.P_METAL if o["metal"] else Cloth.P_RUBBER, 0.0074)


# ================================================================ a bomber jacket

static func _jacket(c, o: Dictionary, nl, inner) -> ArrayMesh:
	var sh := P.Outer.new(c, o.merged({"cut": "hoodie", "hoodless": true}, true), 0.0118)
	var weave := P.Weave.new(sh)
	var tint := Cloth.col(o["cloth"])
	var rib := Cloth.col(o["rib"], tint)
	var metal := Cloth.col(o["metal"])
	var b := K.Bag.new()
	var fix := []
	var lifts: Array = o["lift"]
	var front := P.Front.new(sh, nl, o["edges"], func(y: float, _side: float) -> float: return K.curve(lifts, y))
	front.n = 38
	b.use(Cloth._hem_rule(c.rule()))
	_tee(b, sh, front, inner, o, float(o["open"]) - 0.03, false, weave, fix)
	front.ys = P.rows(sh, sh.hem + Cloth.RIB_H, 0.0225, 0.0095)
	P.body(b, sh, nl, front.ys, front.cols, {"part": Cloth.P_NYLON, "tint": tint, "hem": false, "u0": 0.0}, fix, weave)
	Cloth._rib_hem(b, sh, rib)
	# the zip: a row of teeth along each edge; where they meet it is shut
	var y0: float = Cloth._row_y(1.9035, P.FRONT, nl)
	for side: float in [-1.0, 1.0]:
		var line := [[], []]
		var n := 58
		for i in n + 1:
			var y := lerpf(y0 - 0.004, sh.hem + 0.004, float(i) / n)
			var p := front.at(side, y, -0.0031, 0.0004)
			line[0].append(p)
			line[1].append((front.at(side, y, -0.0031, 0.006) - p).normalized())
		_teeth(b, line, 0.0035, metal, 0.0031 if side > 0.0 else 0.0)
	var open := float(o["open"])
	T.plate(b, front.skin, T.oval(Vector2(0.0, open), 0.0082, 0.0115, 12), 0.0062, metal, Cloth.P_METAL, 0.0016)
	_pull(b, front.skin, Vector2(0.0, open - 0.008), 1.0, metal, 0.0066)
	for side: float in [-1.0, 1.0]:
		_slant(b, front.skin, [Vector2(0.088 * side, 1.4), Vector2(0.104 * side, 1.335), Vector2(0.124 * side, 1.27)], rib, metal)
	b.use(c.rule())
	for side: float in [-1.0, 1.0]:
		P.sleeve(b, sh, side, tint, fix, Cloth.P_NYLON, 0.0534, 8)
	if str(o["studs"]) != "":
		for side: float in [-1.0, 1.0]:
			for q: Vector2 in [Vector2(0.109, 1.848), Vector2(0.126, 1.803), Vector2(0.153, 1.767)]:
				var a: float = c.a_at(q.y, q.x * side)
				T.stud(b, front.skin, Vector2((P.FRONT - a) * 0.17, q.y), 0.0074, 0.0068, Cloth.col(o["studs"]), false, 0.0034)
	_tee_collar(b, sh, inner, o)
	var lie: float = sh.lie
	var prof := [[-0.005, lie - 0.002, 0.6, 1.0], [-0.0015, lie + 0.0036, 0.85, 0.0], [0.02, lie + 0.0062, 1.0, 0.5], [0.039, lie + 0.0062, 1.0, 0.98], [0.0445, lie + 0.0032, 0.95, 1.0],
			[0.0435, lie - 0.0016, 0.8, 1.0], [0.02, lie - 0.0032, 0.65, 1.0], [0.002, lie - 0.0045, 0.5, 1.0]]
	P.ring(b, c, nl, prof, 38, rib, Cloth.P_RIB, front.a_left(y0) - 0.012, front.a_right(y0) + 0.012 - TAU, func(t: float) -> Array:
			var near := smoothstep(0.0, 0.3, minf(t, 1.0 - t) * 2.0)
			return [lerpf(0.86, 1.0, near), lerpf(0.004, 0.0, near)])
	return P.finish(b, fix, c.fig.ELBOW_X)


# Teeth along a line of points; `shift`: the other side's fall between them.
static func _teeth(b, line: Array, r: float, metal: Color, shift: float) -> void:
	var from: int = b.v.size()
	T.band(b, line, [[-1.0, -0.35, 0.7], [-0.75, 0.55, 1.0], [0.75, 0.55, 1.0], [1.0, -0.35, 0.7]], metal, Cloth.P_ZIP, false, false, r)
	for i in range(from, b.v.size()):
		b.uv[i].x += shift


# A zip's pull: a link and a demon's little spade tail.
static func _pull(b, on: Callable, at: Vector2, k: float, metal: Color, d: float) -> void:
	var out := []
	for e: Array in [[0.0022, 0.0], [0.002, -0.02], [0.0062, -0.0215], [0.0104, -0.0265], [0.0064, -0.0325], [0.0, -0.0445], [-0.0064, -0.0325], [-0.0104, -0.0265], [-0.0062, -0.0215], [-0.002, -0.02], [-0.0022, 0.0]]:
		out.append(at + Vector2(e[0], e[1]) * k)
	T.plate(b, on, out, 0.003, metal, Cloth.P_METAL, 0.0009, d)


# A slanted pocket: a welt with a zip along it.
static func _slant(b, on: Callable, pts: Array, welt: Color, metal: Color) -> void:
	T.band(b, T.run(on, pts, 8, 0.0004), [[-1.0, -0.12, 0.65], [-0.9, 0.26, 1.0], [0.0, 0.2, 0.9], [0.9, 0.26, 1.0], [1.0, -0.12, 0.65]], welt, Cloth.P_TWILL, false, false, 0.0092)
	_teeth(b, T.run(on, pts, 8, 0.0022), 0.0034, metal, 0.0)
	_pull(b, on, (pts[0] as Vector2) - Vector2(0.0, 0.004), 0.62, metal, 0.0046)
