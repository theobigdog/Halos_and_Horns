# The outhouse's four country privies (outhouse.gd LOOKS 8 to 11): upright boards, a cut-out in the door, a vent, all of it straight and
# sound. Each its own shape round the same floor, doorway and hinge, so the door, the bench and the demon are the plain one's:
#   PINE    golden pine, a lean-to roof of cedar boards that falls to the back, louvres over the door, a tin stovepipe; a moon
#   GREEN   forest green board and batten, cream trim, a saltbox roof of cedar shakes, its ridge from side to side; a star
#   YELLOW  butter yellow and white on a course of bricks, a hipped gray roof with a louvred cupola on top; a heart
#   BARN    a little walnut barn with a red tin gambrel roof, crossed boards on the door; a horseshoe
# build(k, o, look) and solids(o, look) as in outhouse_looks.gd (L), whose kit draws them. All our own shapes.
# A roof is a list of slopes (_slopes): [lo, hi, thick], its underside from the eaves to the top in the plane it is seen end on
# (F: across, up, along), so what is drawn and what is solid come from the same numbers.
extends RefCounted

const OH = preload("res://scripts/outhouse.gd")
const L = preload("res://scripts/outhouse_looks.gd")
const FK = preload("res://scripts/fine_kit.gd")
const MS = preload("res://scripts/medieval_shapes.gd")

const PINE := 8
const GREEN := 9
const YELLOW := 10
const BARN := 11

# What differs from outhouse.gd SMALL and BIG. eave: the front wall's top; low: the back wall's; ridge: the underside of the roof at its
# top; at: how far forward the ridge is; ox, oz: how far the roof stands out (ob: at the back); knee: where a gambrel bends
const DIMS := {
	PINE: [{"eave": 2.16, "low": 1.74, "ox": 0.09, "oz": 0.16, "ob": 0.16}, {"eave": 2.82, "low": 2.2, "ox": 0.13, "oz": 0.24, "ob": 0.22}],
	GREEN: [{"eave": 1.92, "ridge": 2.32, "at": 0.14, "low": 1.62, "ox": 0.1, "oz": 0.13, "ob": 0.12}, {"eave": 2.46, "ridge": 3.12, "at": 0.21, "low": 2.02, "ox": 0.15, "oz": 0.18, "ob": 0.18}],
	YELLOW: [{"eave": 1.8, "ox": 0.115, "top": 0.125, "rise": 0.5}, {"eave": 2.31, "ox": 0.17, "top": 0.19, "rise": 0.76}],
	BARN: [{"eave": 1.78, "knee": Vector2(0.345, 2.12), "ridge": 2.34, "ox": 0.075, "oz": 0.12}, {"eave": 2.3, "knee": Vector2(0.53, 2.82), "ridge": 3.14, "ox": 0.11, "oz": 0.17}],
}

# (paint with an alpha of 0.94 is fresh: x_lacquer wears it through at the edges only from 0.95 up)
const HONEY := Color(0.86, 0.63, 0.37)
const CEDAR := Color(0.6, 0.37, 0.23)
const ROOF := Color(0.52, 0.32, 0.19)   # (the pine one's roof boards)
const FOREST := Color(0.17, 0.33, 0.23, 0.94)
const CREAM := Color(0.94, 0.9, 0.78, 0.94)
const BUTTER := Color(0.95, 0.8, 0.45, 0.94)
const WHITE := Color(0.96, 0.95, 0.92, 0.94)
const RED := Color(0.52, 0.14, 0.12, 0.94)
const LIMED := Color(0.87, 0.82, 0.73)   # (whitewashed boards)
const SLATE := Color(0.42, 0.45, 0.5)
const BRICK := Color(0.68, 0.34, 0.25)
const WALNUT := Color(0.43, 0.28, 0.18)
const TIN := Color(0.44, 0.1, 0.085, 0.94)
const ZINC := Color(0.62, 0.64, 0.67)
const IRON := Color(0.24, 0.24, 0.26, 0.9)


static func dims(o: Dictionary, look: int) -> Dictionary:
	var d := o.duplicate()
	d["tilt"] = 0.0
	d.merge(DIMS[look][1 if L._big(o) else 0], true)
	return d


static func build(k: Dictionary, o: Dictionary, look: int) -> void:
	k["@House"] = Transform3D()
	k["@Door"] = Transform3D(Basis(), OH._hinge(o))
	match look:
		PINE: _pine(k, o)
		GREEN: _green(k, o)
		YELLOW: _yellow(k, o)
		BARN: _barn(k, o)


# ---------------------------------------------------------------- the kit

# A roof whose ridge runs from side to side is seen end on from the right: across is front to back, along is right to left.
static func _aside() -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3.ZERO)


# [[lo, hi, thick], ...]: the roof's slopes, and F, the plane they are drawn in. half: how far it runs either way along F's z.
static func _slopes(o: Dictionary, look: int) -> Dictionary:
	var u := 1.0 if not L._big(o) else 1.4
	var W: float = float(o["w"]) * 0.5
	var D: float = float(o["d"]) * 0.5
	var E: float = o["eave"]
	match look:
		PINE:
			var m: float = (E - float(o["low"])) / (D * 2.0)
			var at := func(z: float) -> Vector2: return Vector2(z, E + m * (z - D))
			return {"f": _aside(), "half": W + float(o["ox"]), "list": [[at.call(-D - float(o["ob"])), at.call(D + float(o["oz"])), 0.03 * u]]}
		GREEN:
			var top := Vector2(o["at"], o["ridge"])
			var mf: float = (top.y - E) / (D - top.x)
			var mb: float = (top.y - float(o["low"])) / (D + top.x)
			return {"f": _aside(), "half": W + float(o["ox"]), "list": [[top + Vector2(1.0, -mf) * (D + float(o["oz"]) - top.x), top, 0.04 * u], [top + Vector2(-1.0, -mb) * (D + float(o["ob"]) + top.x), top, 0.04 * u]]}
		BARN:
			var knee: Vector2 = o["knee"]
			var top := Vector2(0, o["ridge"])
			var m: float = (knee.y - E) / (W - knee.x)
			var out := []
			for s: float in [1.0, -1.0]:
				var flip := Vector2(s, 1.0)
				out.append([(knee + Vector2(1.0, -m) * (W + float(o["ox"]) - knee.x)) * flip, knee * flip, 0.045 * u])
				out.append([knee * flip, top, 0.045 * u])
			return {"f": Transform3D(), "half": D + float(o["oz"]), "list": out}
	return {}


# How high the roof's underside is over F's x.
static func _under(sl: Dictionary, x: float) -> float:
	for s: Array in sl["list"]:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		if x >= minf(a.x, b.x) - 0.0001 and x <= maxf(a.x, b.x) + 0.0001:
			return lerpf(a.y, b.y, inverse_lerp(a.x, b.x, x))
	return 0.0


# Upright boards from x0 to x1 of xf, n of them, their faces at z = 0: from y0 up to head(x), which bends at `bends`. shade(i) colors one.
static func _boards(st: SurfaceTool, xf: Transform3D, x0: float, x1: float, n: int, y0: float, head: Callable, bends: Array, th: float, shade: Callable, inside: Color, seed: float) -> void:
	var at := xf * Transform3D(Basis(), Vector3(0, 0, -th * 0.5))
	for i in n:
		var a := lerpf(x0, x1, float(i) / n)
		var b := lerpf(x0, x1, float(i + 1) / n)
		var cuts := [a]
		for x: float in bends:
			if x > a + 0.002 and x < b - 0.002:
				cuts.append(x)
		cuts.append(b)
		var r := L._h(i, seed)
		for c in cuts.size() - 1:
			OH._plank(st, at, cuts[c], cuts[c + 1], y0, head.call(cuts[c]), head.call(cuts[c + 1]), th, shade.call(r), inside.darkened(0.12 * r), r, true)


# The four walls in upright boards, the front one round its doorway. head(i, x): how high side i goes at x; battens: strips over the joints.
static func _walls(k: Dictionary, o: Dictionary, wood: String, n: int, head: Callable, bends: Callable, shade: Callable, inside: Color, battens := Color(-1, 0, 0), edge := 0.05) -> void:
	var big := L._big(o)
	var u := 1.0 if not big else 1.4
	var st := L._s(k, wood)
	var th: float = OH.TH
	var foot: float = float(o["base"]) - 0.012
	var hw: float = float(o["dw"]) * 0.5
	var top: float = float(o["base"]) + float(o["dh"])
	for i in 4:
		var xf := L._wall(o, i)
		var hx := L._long(o, i) - (th - 0.004 if i % 2 == 1 else 0.0)   # (their ends just inside the front and back walls)
		var h := func(x: float) -> float: return head.call(i, x)
		if i % 2 == 1:   # (a skirting inside, over the crack beside the floor)
			L._box(st, xf, Vector3(-hx, foot + 0.001, -th - 0.024), Vector3(hx, foot + 0.07, -th + 0.002), inside.darkened(0.12), 0.3 + 0.1 * i, "XxZy")
		var spans := [[-hx, hx, foot, n]]
		if i == 0:
			var ns := 1 if not big else 2
			spans = [[-hx, -hw, foot, ns], [hw, hx, foot, ns], [-hw, hw, top, 3 if not big else 5]]
		for s: Array in spans:
			_boards(st, xf, s[0], s[1], s[3], s[2], h, bends.call(i), th, shade, inside, 0.31 + 0.2 * i + float(s[0]))
			if battens.r < 0.0:
				continue
			for j in range(0, int(s[3]) + 1):
				var x := lerpf(s[0], s[1], float(j) / int(s[3]))
				if absf(x) > hx - edge or (i == 0 and absf(x) < hw + edge and s[2] == foot) or (s[2] == top and absf(x) > hw - 0.02):   # (under a corner board, or the door's casing)
					continue
				var y0: float = float(s[2]) if s[2] == foot else top + 0.07 * u
				var y1: float = minf(h.call(x - 0.012 * u), h.call(x + 0.012 * u)) - 0.002
				if y1 - y0 > 0.03:
					L._strip(st, xf, Vector2(x, y0), Vector2(x, y1), 0.03 * u, 0.0, 0.011 * u, battens.darkened(0.08 * L._h(j, 0.4 + i)), L._h(j, 0.2 + i), 0, 0.003 * u)


# Square-cut shingles on a slope (xf as outhouse_looks.gd _deck gives it): rows of n, lim(y) half how wide it is there.
static func _shakes(st: SurfaceTool, xf: Transform3D, run: float, half: float, rows: int, n: int, lim: Callable, th: float, shade: Callable, seed: float, uneven := 0.0) -> void:
	var ex := (run + 0.004) / rows
	var wide := half * 2.0 / n
	for r in rows:
		var x := -half - wide * (0.5 * (r % 2) + 0.2 * L._h(r, seed))
		var j := 0
		while x < half - 0.004:
			var h := L._h(j + 13.0 * r, seed)
			var x2 := x + wide * lerpf(1.0 - uneven, 1.0 + uneven, L._h(j + 7.0 * r, seed + 0.3))
			_shake(st, xf, x + 0.0012, x2 - 0.0012, r * ex + (0.006 * uneven * (h - 0.5) if r > 0 else 0.0), minf(ex * 1.55, run - r * ex + 0.004), lim, th * (0.85 + 0.3 * h), shade.call(h), h)
			x = x2
			j += 1


static func _shake(st: SurfaceTool, xf: Transform3D, xa: float, xb: float, y: float, long: float, lim: Callable, th: float, col: Color, seed: float) -> void:
	var l0: float = lim.call(y)
	var l1: float = lim.call(y + long)
	var a := clampf(xa, -l0, l0)
	var b := clampf(xb, -l0, l0)
	var c := clampf(xb, -l1, l1)
	var d := clampf(xa, -l1, l1)
	if b - a < 0.012:
		return
	var q := func(x: float, yy: float, z: float, cc: Color) -> Array: return [xf * Vector3(x, yy, z), cc, Vector2(yy, x)]
	var foot := col.darkened(0.32)
	FK.grp(st, seed)
	if c - d > 0.001:
		FK.quad(st, q.call(a, y, th, col), q.call(b, y, th, col), q.call(c, y + long, 0.0025, col.darkened(0.1)), q.call(d, y + long, 0.0025, col.darkened(0.1)), xf.basis.z)
	else:
		FK.tri(st, q.call(a, y, th, col), q.call(b, y, th, col), q.call(c, y + long, 0.0025, col.darkened(0.1)), xf.basis.z)
	FK.grp(st, seed)
	FK.quad(st, q.call(a, y, 0.0, foot), q.call(b, y, 0.0, foot), q.call(b, y, th, foot), q.call(a, y, th, foot), -xf.basis.y)
	for s: float in [-1.0, 1.0]:
		FK.grp(st, seed)
		var e := a if s < 0.0 else b
		FK.tri(st, q.call(e, y, 0.0, foot), q.call(e, y, th, foot), q.call(d if s < 0.0 else c, y + long, 0.0, foot), xf.basis.x * s)


# A verge board along one slope at either end of the roof, mitred to a plumb line at its ends as `mitre` says (1 its lower, 2 its upper; 4 where the
# one it meets is cut longer or shorter: that end drawn too).
static func _verge(st: SurfaceTool, f: Transform3D, s: Array, half: float, w: float, th: float, over: float, col: Color, seed: float, mitre := 3, e := 0.004) -> void:
	var lo: Vector2 = s[0]
	var hi: Vector2 = s[1]
	var d := (hi - lo).normalized()
	var up := Vector2(-d.y, d.x) if d.x > 0.0 else Vector2(d.y, -d.x)
	var rise := Vector2(0, float(s[2]) + over / up.y)
	var drop := Vector2(0, -w / up.y)
	var a := lo + rise
	var b := hi + rise
	if not mitre & 1:
		a -= d * 0.012
	if not mitre & 2:
		b += d * 0.012
	var pts := [a, b, b + (drop if mitre & 2 else -up * w), a + (drop if mitre & 1 else -up * w)]
	for z: float in [1.0, -1.0]:
		var g := f * Transform3D(Basis(), Vector3(0, 0, half))
		var p := pts
		if z < 0.0:
			g = f * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -half))
			p = pts.map(func(v: Vector2) -> Vector2: return Vector2(-v.x, v.y))
		var dd := Vector2(d.x * z, d.y)
		L._hewn(st, g, p, 0.0, th, dd, col, seed + 0.1 * z, e, true, [] if mitre & 4 else ([1] if mitre & 2 else []) + ([3] if mitre & 1 else []))


# A box lying along a slope, under it (z0 to z1 below its underside), from v0 to v1 up it, at x along the eaves.
static func _tail(st: SurfaceTool, place: Transform3D, x: float, w: float, v0: float, v1: float, z0: float, z1: float, col: Color, seed: float) -> void:
	var g := place * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, 0, 0))   # (its length on x, so the grain follows it)
	L._box(st, g, Vector3(v0, -w * 0.5, z0), Vector3(v1, w * 0.5, z1), col, seed, "Z")


static func _plain_pipe(k: Dictionary, at: Vector3, r: float, h: float, big: bool) -> void:
	var st := L._s(k, "x_ware_sheet")
	var n := 10 if not big else 20
	var pale := Color(ZINC, 0.0)
	MS._turn(st, MS._at(at), [[r, 0.0, ZINC], [r, h * 0.55], [r * 1.12, h * 0.55, pale, true], [r * 1.12, h * 0.55 + 0.02, pale], [r, h * 0.55 + 0.02, ZINC, true], [r, h]], n, 0.3)
	MS._turn(st, MS._at(at + Vector3(0, h - 0.012, 0)), [[0.0, 0.036, ZINC.darkened(0.35)], [r * 0.85, 0.035], [r * 1.95, 0.022, ZINC.darkened(0.35)], [r * 1.95, 0.022, pale, true], [r * 1.95, 0.03], [r * 1.95, 0.03, ZINC, true], [0.0, 0.03 + r * 1.1]], n, 0.5)   # (its hat)


# ---------------------------------------------------------------- PINE

static func _pine(k: Dictionary, o: Dictionary) -> void:
	var big := L._big(o)
	var u := 1.0 if not big else 1.4
	var W: float = o["w"]
	var D: float = o["d"]
	var y0: float = o["base"]
	var top := y0 + float(o["dh"])
	var wood := L._s(k, "x_stave")
	var sl := _slopes(o, PINE)
	var roof: Array = sl["list"][0]
	var inside := HONEY.darkened(0.12)
	L._floor(k, o, HONEY.darkened(0.2))
	L._bench(k, o, HONEY.lightened(0.08), OH.TH + 0.001, W * 0.5 - OH.TH - 0.002)
	# it stands on two squared baulks, with a step of two boards before the door
	for sx: float in [-1.0, 1.0]:
		MS._beam(k, Vector3(sx * (W * 0.5 - 0.07), y0 * 0.5, -D * 0.5 - 0.05), Vector3(sx * (W * 0.5 - 0.07), y0 * 0.5, D * 0.5 + 0.05), 0.12, y0, CEDAR.darkened(0.25), Vector3.RIGHT, "", 0.01)
		L._box(wood, Transform3D(), Vector3(sx * float(o["dw"]) * 0.42 - 0.02, 0.0, D * 0.5 + 0.055), Vector3(sx * float(o["dw"]) * 0.42 + 0.02, 0.035, D * 0.5 + 0.055 + 0.17 * u), CEDAR.darkened(0.3), 0.4, "yY")
	for i in 2:
		L._strip(wood, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.035, D * 0.5 + 0.052 + (0.045 + 0.09 * i) * u)), Vector2(-float(o["dw"]) * 0.5 - 0.02, 0), Vector2(float(o["dw"]) * 0.5 + 0.02, 0), 0.086 * u, 0.0, 0.024, HONEY.darkened(0.16 + 0.06 * i), 0.3 + 0.3 * i, 7)
	for sz: float in [-1.0, 1.0]:   # (sills between the baulks)
		L._box(wood, Transform3D(), Vector3(-W * 0.5 + 0.13, 0.012, sz * (D * 0.5 - 0.035) - 0.03), Vector3(W * 0.5 - 0.13, y0 + 0.004, sz * (D * 0.5 - 0.035) + 0.03), CEDAR.darkened(0.3), 0.3, "xXyY")
	var lift := 0.012
	_walls(k, o, "x_stave", 6 if not big else 9, func(i: int, x: float) -> float:
		return (float(o["eave"]) if i == 0 else (float(o["low"]) + 0.004 if i == 2 else _under(sl, -x if i == 1 else x))) + lift, func(_i: int) -> Array: return [],
		func(r: float) -> Color: return HONEY.lerp(Color(0.77, 0.5, 0.27), 0.5 * smoothstep(0.55, 1.0, r)).darkened(0.09 * (1.0 - r)), inside)
	# corner boards, a belt round it, the door's casing
	var pale := HONEY.lightened(0.14)
	for i in 4:
		L._corner(wood, o, i, y0 - 0.016, (float(o["eave"]) if i in [0, 3] else float(o["low"])) - 0.004, 0.055 * u, 0.016 * u, pale.darkened(0.05 * i), 0.2 + 0.15 * i)
	for i: int in [1, 2, 3]:
		var hx := L._long(o, i) - 0.055 * u
		var y := y0 + (0.62 if not big else 0.8)
		L._strip(wood, L._wall(o, i), Vector2(-hx, y), Vector2(hx, y), 0.06 * u, 0.0, 0.0135 * u, pale.darkened(0.04 * i), 0.35 + 0.1 * i, 0, 0.003 * u)
	var cw := 0.062 if not big else 0.085
	L._casing(k, o, "x_stave", pale, cw, 0.018 * u, true)
	# louvres between the door and the roof
	var lo := top + cw + 0.055 * u
	var hi := float(o["eave"]) - 0.055 * u
	var lw: float = float(o["dw"]) * 0.8
	L._louvre(k, L._wall(o, 0), Rect2(-lw * 0.5, lo, lw, hi - lo), 7 if not big else 11, "x_stave", pale, HONEY.darkened(0.1), 0.026 * u, u, big, false)
	# the roof: cedar boards down the slope, a batten over every joint, rafters under it
	var f: Transform3D = sl["f"]
	var half: float = sl["half"]
	var place := L._deck(k, "x_stave", f, roof[0], roof[1], roof[2], half, HONEY.darkened(0.28), CEDAR.darkened(0.5), "x_stave")
	var run: float = (roof[0] as Vector2).distance_to(roof[1])
	var n := _roof_boards(o)
	var cedar := L._s(k, "x_beam")   # (duller than x_stave, which shines like tin on a slope this low)
	for i in n:
		var a := lerpf(-half, half, float(i) / n) - (0.012 if i == 0 else 0.0)
		var b := lerpf(-half, half, float(i + 1) / n) + (0.012 if i == n - 1 else 0.0)
		var g := place * Transform3D(Basis(), Vector3((a + b) * 0.5, -0.02, 0.0))
		L._slat(cedar, g, run + 0.035, b - a - 0.001, 0.015 * u, ROOF.lightened(0.1 * L._h(i, 0.8)), L._h(i, 0.5), 7, 0.003)
		if i > 0:
			L._slat(cedar, place * Transform3D(Basis(), Vector3(a, -0.024, 0.014 * u)), run + 0.043, 0.04 * u, 0.014 * u, ROOF.darkened(0.12 + 0.1 * L._h(i, 0.2)), L._h(i, 0.9), 7, 0.004)
	var t: float = roof[2]
	var down := t * cos(((roof[1] as Vector2) - roof[0]).angle())   # (the deck, square through it)
	for i in 4:   # (rafters, their tails out over the door and at the back)
		var x := lerpf(-1.0, 1.0, i / 3.0) * (W * 0.5 - 0.03)
		if big or i in [0, 3]:
			_tail(wood, place, x, 0.042 * u, 0.03, run - 0.03, -down - 0.05 * u, -down + 0.001, HONEY.darkened(0.2), 0.2 + 0.2 * i)
		else:
			_tail(wood, place, x, 0.042 * u, run - float(o["oz"]) * 1.12, run - 0.03, -down - 0.05 * u, -down + 0.001, HONEY.darkened(0.2), 0.2 + 0.2 * i)
	_verge(wood, f, roof, half, 0.08 * u, 0.02 * u, 0.0, pale.darkened(0.06), 0.4, 0)
	var brow: Vector2 = roof[1]   # (a board across its open front edge)
	L._box(wood, Transform3D(), Vector3(-half, brow.y - 0.03 * u, brow.x - 0.001), Vector3(half, brow.y + t - 0.001, brow.x + 0.012), pale.darkened(0.08), 0.6)
	# the stovepipe, up the back and out through the eaves between two battens, a tin plate and a collar where it comes out
	var at := _flue(o)
	var pr: float = at["r"]
	var px: float = at["foot"].x
	var pz: float = at["foot"].z
	var py: float = at["foot"].y
	_plain_pipe(k, at["foot"], pr, float(at["top"]) - py, big)
	var tin := L._s(k, "x_ware_sheet")
	var hole := Vector3(px, _under(sl, pz) + t + 0.016 * u, pz)
	var tilt := Transform3D(Basis(Vector3.RIGHT, -((roof[1] as Vector2) - roof[0]).angle()), hole)
	L._box(tin, tilt, Vector3(-0.056 * u, -0.004, -0.062 * u), Vector3(0.056 * u, 0.0035, 0.075 * u), Color(ZINC.lightened(0.06), 0.8), 0.4, "y")
	MS._turn(tin, tilt, [[pr * 1.42, 0.0, ZINC], [pr * 1.2, 0.016 * u], [pr * 0.98, 0.034 * u]], 10 if not big else 20, 0.5)
	var iron := L._s(k, "x_iron")
	for y: float in [py + 0.12 * u, float(o["low"]) - 0.16 * u]:   # (held by two straps)
		MS._turn(iron, MS._at(Vector3(px, y, pz)), [[pr - 0.002, 0.0, IRON], [pr + 0.004, 0.0], [pr + 0.004, 0.0, IRON, true], [pr + 0.004, 0.022 * u], [pr + 0.004, 0.022 * u, IRON, true], [pr - 0.002, 0.022 * u]], 10 if not big else 20)
		L._box(iron, L._wall(o, 2), Vector3(-px - pr * 1.6, y + 0.002, 0.0), Vector3(-px + pr * 1.6, y + 0.022 * u - 0.002, 0.022 * u), IRON, 0.3, "z")
	MS._turn(L._s(k, "x_ware_sheet"), MS._at(at["foot"], Basis(Vector3.RIGHT, PI)), [[pr, 0.0, ZINC], [0.0, 0.001]], 10 if not big else 20)   # (closed below)
	L._door(k, o, {"col": HONEY.lightened(0.05), "back": inside, "wood": "x_stave", "hole": L._moon(), "r": 0.085 if not big else 0.125, "style": "brace", "trim": pale.darkened(0.04), "metal": "x_iron", "iron": IRON, "boards": 3, "gap": -0.00005})


# How many boards wide its roof is, and its stovepipe: up the middle of one of them.
static func _roof_boards(o: Dictionary) -> int:
	return 9 if L._big(o) else 7


static func _flue(o: Dictionary) -> Dictionary:
	var u := 1.4 if L._big(o) else 1.0
	var n := _roof_boards(o)
	var r := 0.036 * u
	return {"r": r, "foot": Vector3((float(o["w"]) * 0.5 + float(o["ox"])) * (1.0 - 3.0 / n), float(o["base"]) + 0.5 * u, -float(o["d"]) * 0.5 - r - 0.022 * u), "top": float(o["eave"]) + 0.17 * u}


# ---------------------------------------------------------------- GREEN

static func _green(k: Dictionary, o: Dictionary) -> void:
	var big := L._big(o)
	var u := 1.0 if not big else 1.4
	var W: float = o["w"]
	var D: float = o["d"]
	var y0: float = o["base"]
	var top := y0 + float(o["dh"])
	var paint := L._s(k, "x_lacquer")
	var wood := L._s(k, "x_stave")
	var sl := _slopes(o, GREEN)
	var pine := Color(0.78, 0.6, 0.4)
	L._floor(k, o, pine.darkened(0.15))
	L._bench(k, o, pine, OH.TH + 0.001, W * 0.5 - OH.TH - 0.002)
	_footing(k, o, u)
	_threshold(k, o, pine.darkened(0.25))
	var bend := float(o["at"])
	_walls(k, o, "x_lacquer", 5 if not big else 8, func(i: int, x: float) -> float:
		return (float(o["eave"]) if i == 0 else (float(o["low"]) + 0.012 if i == 2 else _under(sl, -x if i == 1 else x))) + 0.016, func(i: int) -> Array: return [] if i % 2 == 0 else [-bend if i == 1 else bend],
		func(r: float) -> Color: return FOREST.darkened(0.1 * r), pine.darkened(0.08), FOREST.lightened(0.03), 0.055 * u)
	for i in 4:
		L._corner(paint, o, i, y0 - 0.016, (float(o["eave"]) if i in [0, 3] else float(o["low"])) - 0.004, 0.055 * u, 0.018 * u, CREAM.darkened(0.03 * i), 0.2 + 0.15 * i)
	var cw := 0.062 if not big else 0.085
	L._casing(k, o, "x_lacquer", CREAM, cw, 0.02 * u, true)
	L._strip(paint, L._wall(o, 0), Vector2(-W * 0.5 + 0.055 * u, float(o["eave"]) - 0.035 * u), Vector2(W * 0.5 - 0.055 * u, float(o["eave"]) - 0.035 * u), 0.06 * u, 0.0, 0.0165 * u, CREAM.darkened(0.03), 0.5, 0)
	# a louvre high in either side
	for i: int in [1, 3]:
		var x := -bend * (1.0 if i == 1 else -1.0)
		var h := 0.2 * u
		L._louvre(k, L._wall(o, i), Rect2(x - 0.085 * u, float(o["ridge"]) - 0.21 * u - h, 0.17 * u, h), 6 if not big else 9, "x_lacquer", CREAM, CREAM.darkened(0.08), 0.026 * u, u, big)
	# the roof: shakes of cedar, long at the back, rafter tails under both its eaves
	var f: Transform3D = sl["f"]
	var half: float = sl["half"]
	for i in 2:
		var s: Array = sl["list"][i]
		var place := L._deck(k, "x_stave", f, s[0], s[1], s[2], half, pine.darkened(0.2), CEDAR.darkened(0.6), "x_stave", 0.3 + 0.2 * i)
		var run: float = (s[0] as Vector2).distance_to(s[1])
		_shakes(wood, place, run, half, [6, 9][i] if not big else [9, 14][i], 7 if not big else 11, func(_y: float) -> float: return half, 0.014 * u, func(h: float) -> Color: return CEDAR.lerp(Color(0.72, 0.5, 0.31), 0.8 * h), 0.17 + 0.3 * i, 0.22)
		var down := float(s[2]) * absf(cos(((s[1] as Vector2) - s[0]).angle()))
		var stands := (float(o["oz"]) if i == 0 else float(o["ob"])) * run / absf((s[1] as Vector2).x - (s[0] as Vector2).x)
		for j in (4 if not big else 5):
			var x := lerpf(-1.0, 1.0, j / (3.0 if not big else 4.0)) * (W * 0.5 - 0.03)
			_tail(paint, place, x, 0.034 * u, 0.014, (stands + 0.03) if not big else run - 0.02, -down - 0.042 * u, -down + 0.001, CREAM.darkened(0.06) if not big else CREAM.darkened(0.12), 0.2 + 0.15 * j)
		_verge(paint, f, s, half, 0.078 * u, 0.02 * u, 0.012 * u, CREAM.darkened(0.02 * i), 0.3 + 0.2 * i, 2)
	# two boards along the ridge, one lapping over the other
	var rt: Vector2 = Vector2(o["at"], float(o["ridge"]) + 0.04 * u + 0.016 * u)
	for i in 2:
		var s: Array = sl["list"][i]
		var d: Vector2 = ((s[0] as Vector2) - s[1]).normalized()
		var n := Vector2(-d.y, d.x) if d.x < 0.0 else Vector2(d.y, -d.x)
		n = n if n.y > 0.0 else -n
		var y3 := f.basis * Vector3(0, 0, 1)
		var z3 := f.basis * Vector3(n.x, n.y, 0)
		var from: Vector2 = rt + d * (0.034 * u - (0.012 * u if i == 0 else 0.0)) + n * 0.002 * u
		L._slat(wood, Transform3D(Basis(y3.cross(z3), y3, z3), f * Vector3(from.x, from.y, -half - 0.028 * u)), (half + 0.028 * u) * 2.0, 0.075 * u, 0.015 * u, CEDAR.darkened(0.18 + 0.05 * i), 0.4 + 0.2 * i, 7)
	L._door(k, o, {"col": FOREST.lightened(0.05), "back": pine.darkened(0.1), "wood": "x_lacquer", "hole": _star(), "r": 0.092 if not big else 0.13, "style": "ledges", "trim": CREAM, "metal": "x_iron", "iron": IRON, "boards": 3, "gap": -0.00005})


# A board on edge under the floor in the doorway, or one sees the grass on the far side of the house.
static func _threshold(k: Dictionary, o: Dictionary, col: Color) -> void:
	var y0: float = o["base"]
	var hw: float = float(o["dw"]) * 0.5 + 0.01
	L._box(L._s(k, "x_stave"), L._wall(o, 0), Vector3(-hw, y0 - 0.03, -0.03), Vector3(hw, y0 + 0.004, -0.0055), col, 0.4, "xXyY")


# Squared stones under the corners, sills between them, a stone to step on.
static func _footing(k: Dictionary, o: Dictionary, u: float) -> void:
	var W: float = float(o["w"]) * 0.5
	var D: float = float(o["d"]) * 0.5
	var y0: float = o["base"]
	var stone := L._s(k, "x_ashlar", "")
	var s := 0.21 * u
	var out := 0.035 * u
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var lum := lerpf(0.66, 0.8, L._h(sx + 2.0 * sz, 0.3))
			var a := Vector3(sx * (W + out), 0, sz * (D + out))
			var b := Vector3(sx * (W + out - s), y0 - 0.013, sz * (D + out - s))
			L._slab(stone, Transform3D(), Vector3(minf(a.x, b.x), 0, minf(a.z, b.z)), Vector3(maxf(a.x, b.x), b.y, maxf(a.z, b.z)), 0.012 * u, L._dirt(0.1, 0.5), Color(lum, lum * 0.98, lum * 0.93), 0.3 + 0.2 * sx + 0.1 * sz)
	for i in 4:
		var hx := L._long(o, i) + out - s
		L._box(L._s(k, "x_stave"), L._wall(o, i), Vector3(-hx, 0.01, -0.07), Vector3(hx, y0 - 0.013, 0.008), CEDAR.darkened(0.35), 0.2 + 0.1 * i, "xXyYz")
	L._slab(stone, Transform3D(), Vector3(-float(o["dw"]) * 0.5 - 0.04, 0, D + 0.0105), Vector3(float(o["dw"]) * 0.5 + 0.04, y0 - 0.02, D + 0.17 * u), 0.016, L._dirt(0.12, 0.45), Color(0.76, 0.74, 0.7), 0.6)


static func _star() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 10:
		out.append(Vector2.from_angle(PI * 0.5 + TAU * i / 10.0) * (1.0 if i % 2 == 0 else 0.43))
	return out


# ---------------------------------------------------------------- YELLOW

# Its roof: how far out the eaves are, the cornice's top, the cupola's foot (half its width), its louvres' foot and head, the very top.
static func _hip(o: Dictionary) -> Dictionary:
	var u := 1.0 if not L._big(o) else 1.45
	var yl: float = float(o["eave"]) + 0.05 * u
	var yc: float = yl + float(o["rise"])
	return {"a": Vector2(float(o["w"]) * 0.5 + float(o["ox"]), float(o["d"]) * 0.5 + float(o["ox"])), "yl": yl, "b": float(o["top"]), "yc": yc, "lo": yc + 0.012 * u, "hi": yc + 0.17 * u, "tip": yc + 0.31 * u}


static func _yellow(k: Dictionary, o: Dictionary) -> void:
	var big := L._big(o)
	var u := 1.0 if not big else 1.45
	var W: float = o["w"]
	var D: float = o["d"]
	var y0: float = o["base"]
	var E: float = o["eave"]
	var paint := L._s(k, "x_lacquer")
	var along := func(p: Vector3) -> Vector2: return Vector2(p.x + p.z, p.y)
	var pine := Color(0.84, 0.7, 0.5)
	L._floor(k, o, pine.darkened(0.12))
	L._ceiling(k, o, WHITE.darkened(0.04), "x_lacquer")
	L._bench(k, o, pine, OH.TH + 0.001, W * 0.5 - OH.TH - 0.002)
	# a course of bricks, a stone step
	var stone := L._s(k, "x_ashlar", "")
	var pr := 0.03 * u
	for i in 4:
		var xf := L._wall(o, i)
		var hx := L._long(o, i) + (pr if i % 2 == 0 else -0.004)
		var tuck := 0.004 if i % 2 == 0 else 0.03
		L._box(stone, xf, Vector3(-hx + tuck, 0.0, -0.03), Vector3(hx - tuck, y0 - 0.017, pr - 0.007), Color(0.72, 0.69, 0.64), 0.2, "yz")
		var n := 5 if not big else 7
		for j in n:
			var a := lerpf(-hx, hx, float(j) / n)
			var b := lerpf(-hx, hx, float(j + 1) / n)
			if i == 0 and a > -float(o["dw"]) * 0.5 and b < float(o["dw"]) * 0.5:   # (behind the step)
				continue
			var h := L._h(j + 5.0 * i, 0.3)
			L._stone(stone, xf, Rect2(a + 0.003, 0.004, b - a - 0.006, y0 - 0.024), pr - 0.0075, pr + 0.002 * h, 0.005, L._dirt(0.1, 0.5), BRICK.darkened(0.25 * h).lerp(Color(0.6, 0.38, 0.3), 0.4 * L._h(j, 0.8 + i)), h)
	L._slab(stone, Transform3D(), Vector3(-float(o["dw"]) * 0.5 - 0.05, 0, D * 0.5 + 0.001), Vector3(float(o["dw"]) * 0.5 + 0.05, y0 - 0.012, D * 0.5 + 0.18 * u), 0.016, L._dirt(0.12, 0.45), Color(0.82, 0.8, 0.77), 0.6)
	_threshold(k, o, pine.darkened(0.25))
	# narrow boards, white at the corners, under the eaves and along the foot
	_walls(k, o, "x_lacquer", 9 if not big else 13, func(_i: int, _x: float) -> float: return E, func(_i: int) -> Array: return [], func(r: float) -> Color: return BUTTER.darkened(0.05 * r), WHITE.darkened(0.06))
	for i in 4:
		L._corner(paint, o, i, y0 - 0.016, E - 0.001, 0.07 * u, 0.02 * u, WHITE.darkened(0.02 * i), 0.2 + 0.15 * i)
		var hx := L._long(o, i) - 0.07 * u
		L._strip(paint, L._wall(o, i), Vector2(-hx, E - 0.045 * u), Vector2(hx, E - 0.045 * u), 0.09 * u, 0.0, 0.0165 * u, WHITE.darkened(0.03), 0.4 + 0.1 * i, 0)
		if i > 0:
			L._strip(paint, L._wall(o, i), Vector2(-hx, y0 + 0.032 * u), Vector2(hx, y0 + 0.032 * u), 0.09 * u, 0.0, 0.0165 * u, WHITE.darkened(0.05), 0.5 + 0.1 * i, 0)
	L._casing(k, o, "x_lacquer", WHITE, 0.062 if not big else 0.085, 0.022 * u, false)
	# the cornice: a small moulding, then the boxed eaves
	var hp := _hip(o)
	var a: Vector2 = hp["a"]
	var yl: float = hp["yl"]
	L._slab(paint, Transform3D(), Vector3(-W * 0.5 - 0.055 * u, E - 0.022 * u, -D * 0.5 - 0.055 * u), Vector3(W * 0.5 + 0.055 * u, E + 0.004, D * 0.5 + 0.055 * u), 0.004, along, WHITE.darkened(0.02), 0.3, true)
	L._slab(paint, Transform3D(), Vector3(-a.x, E, -a.y), Vector3(a.x, yl, a.y), 0.005 * u, along, WHITE, 0.6, true)
	# the roof: gray shingles on four sides, a board down every hip
	var wood := L._s(k, "x_stave")
	var ledge := 0.01 * u   # (it starts on the flat of the cornice, inside its rounded edge)
	var b: float = hp["b"]
	var yc: float = hp["yc"]
	for i in 4:
		var bas := Basis(Vector3.UP, i * PI * 0.5)
		var e0 := (a.x if i % 2 == 0 else a.y) - ledge
		var o0 := (a.y if i % 2 == 0 else a.x) - ledge
		var up := Vector3(0, yc - yl, b - o0)
		var run := up.length()
		up /= run
		var xf := Transform3D(bas * Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)), bas * Vector3(0, yl - 0.0005, o0))
		var bed := SLATE.darkened(0.55)
		FK.grp(wood, 0.2)
		FK.quad(wood, [xf * Vector3(-e0, 0, 0), bed, Vector2.ZERO], [xf * Vector3(e0, 0, 0), bed, Vector2.RIGHT], [xf * Vector3(b, run, 0), bed, Vector2.ONE], [xf * Vector3(-b, run, 0), bed, Vector2.DOWN], xf.basis.z)
		_shakes(L._s(k, "x_lacquer"), xf, run, e0, 6 if not big else 10, 8 if not big else 13, func(y: float) -> float: return lerpf(e0, b, clampf(y / run, 0.0, 1.0)) - 0.002, 0.012 * u, func(h: float) -> Color: return Color(SLATE.lerp(Color(0.5, 0.5, 0.53), h).darkened(0.16 * (1.0 - h)), 0.6), 0.23 + 0.17 * i, 0.12)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * (a.x - ledge + 0.004 * u), yl - 0.002, sz * (a.y - ledge + 0.004 * u))
			var q := Vector3(sx * b, yc + 0.004, sz * b)
			_hip_board(paint, p, q, 0.046 * u, 0.017 * u, 0.4 + 0.2 * sx + 0.1 * sz)
	_cupola(k, hp, u, big)
	L._door(k, o, {"col": RED, "back": WHITE.darkened(0.1), "wood": "x_lacquer", "hole": L._heart(), "r": 0.076 if not big else 0.11, "style": "frame", "trim": RED.lightened(0.05), "metal": "x_iron", "iron": IRON, "strap": false, "plain": true, "boards": 3, "gap": -0.00005})


# A board down a hip from q to p, let in so far that its edges lie on both slopes.
static func _hip_board(st: SurfaceTool, p: Vector3, q: Vector3, w: float, high: float, seed: float) -> void:
	var y := (q - p).normalized()
	var x := Vector3(p.z, 0, -p.x).normalized()
	x = (x - y * x.dot(y)).normalized()
	if x.cross(y).y < 0.0:
		x = -x
	var z := x.cross(y)
	var deep := w * 0.36
	L._slat(st, Transform3D(Basis(x, y, z), p - z * deep), p.distance_to(q) + 0.01, w, high + deep, Color(SLATE.darkened(0.22), 0.9), seed, 7)


# A small square lantern of louvres with a hipped cap, a turned knob on top: the vent.
static func _cupola(k: Dictionary, hp: Dictionary, u: float, big: bool) -> void:
	var paint := L._s(k, "x_lacquer")
	var b: float = hp["b"]
	var lo: float = hp["lo"]
	var hi: float = hp["hi"]
	var along := func(p: Vector3) -> Vector2: return Vector2(p.x + p.z, p.y)
	L._slab(paint, Transform3D(), Vector3(-b - 0.014 * u, lo - 0.05 * u, -b - 0.014 * u), Vector3(b + 0.014 * u, lo + 0.014 * u, b + 0.014 * u), 0.005 * u, along, WHITE.darkened(0.03), 0.4)
	L._box(L._s(k, "x_pitch"), Transform3D(), Vector3(-b + 0.03 * u, lo, -b + 0.03 * u), Vector3(b - 0.03 * u, hi, b - 0.03 * u), Color(0.05, 0.05, 0.05, 0.0), 0.2, "yY")
	var pw := 0.026 * u
	var n := 4 if not big else 6
	for i in 4:
		var bas := Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO)
		L._box(paint, bas, Vector3(b - pw, lo + 0.01 * u, b - pw), Vector3(b, hi + 0.004, b), WHITE.darkened(0.03 * i), 0.3 + 0.1 * i, "yY")
		for j in n:
			var y := lerpf(lo + 0.016 * u, hi, (j + 0.5) / n)
			L._box(paint, bas * Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, y, b - 0.017 * u)), Vector3(-b + pw, -0.003 * u, -0.015 * u), Vector3(b - pw, 0.003 * u, 0.015 * u), WHITE.darkened(0.06), 0.2 + 0.1 * j, "xXz")
	var e := b + 0.034 * u
	L._slab(paint, Transform3D(), Vector3(-e, hi, -e), Vector3(e, hi + 0.018 * u, e), 0.004 * u, along, WHITE, 0.5, true)
	var tip: float = hp["tip"]
	var foot := hi + 0.0178 * u
	var r := e - 0.007 * u   # (inside the rounded edge, as below)
	for i in 4:
		var bas := Basis(Vector3.UP, i * PI * 0.5)
		var up := Vector3(0, tip - 0.05 * u - foot, -r)
		var run := up.length()
		up /= run
		var xf := Transform3D(bas * Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)), bas * Vector3(0, foot, r))
		_shakes(paint, xf, run, r, 2 if not big else 3, 3 if not big else 5, func(y: float) -> float: return lerpf(r, 0.0, clampf(y / run, 0.0, 1.0)) + 0.0045, 0.009 * u, func(h: float) -> Color: return Color(SLATE.lerp(Color(0.5, 0.5, 0.53), h).darkened(0.16 * (1.0 - h)), 0.6), 0.4 + 0.13 * i)
		FK.grp(paint, 0.2)
		var bed := SLATE.darkened(0.4)
		FK.tri(paint, [xf * Vector3(-r, 0, 0), bed, Vector2.ZERO], [xf * Vector3(r, 0, 0), bed, Vector2.RIGHT], [xf * Vector3(0, run, 0), bed, Vector2.ONE], xf.basis.z)
	for s: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]:
		_hip_board(paint, Vector3(s.x * r, foot - 0.001, s.y * r), Vector3(0, tip - 0.052 * u, 0), 0.02 * u, 0.0105 * u, 0.5 + 0.2 * s.x + 0.1 * s.y)
	MS._turn(L._s(k, "x_iron"), MS._at(Vector3(0, tip - 0.075 * u, 0)), [[0.03 * u, 0.0, IRON], [0.012 * u, 0.026 * u], [0.01 * u, 0.045 * u], [0.024 * u, 0.066 * u], [0.024 * u, 0.082 * u], [0.008 * u, 0.1 * u], [0.0, 0.15 * u]], 10 if not big else 20)


# ---------------------------------------------------------------- BARN

static func _barn(k: Dictionary, o: Dictionary) -> void:
	var big := L._big(o)
	var u := 1.0 if not big else 1.4
	var W: float = o["w"]
	var D: float = o["d"]
	var y0: float = o["base"]
	var E: float = o["eave"]
	var top := y0 + float(o["dh"])
	var wood := L._s(k, "x_stave")
	var paint := L._s(k, "x_lacquer")
	var sl := _slopes(o, BARN)
	var knee: Vector2 = o["knee"]
	L._floor(k, o, WALNUT.lightened(0.2))
	L._ceiling(k, o, LIMED.darkened(0.05))
	L._bench(k, o, WALNUT.lightened(0.28), OH.TH + 0.001, W * 0.5 - OH.TH - 0.002)
	# a pad of flagstones to stand on, longer before the door
	var stone := L._s(k, "x_ashlar", "")
	var g := 0.07 * u
	for q: Array in [[-1.0, -1.0], [1.0, -1.0], [-1.0, 1.0], [1.0, 1.0]]:
		var x0 := 0.0 if q[0] > 0.0 else -W * 0.5 - g
		var z0 := (0.04 if q[0] > 0.0 else -0.05) if q[1] > 0.0 else -D * 0.5 - g
		var x1 := W * 0.5 + g if q[0] > 0.0 else 0.0
		var z1 := D * 0.5 + 0.17 * u if q[1] > 0.0 else (0.04 if q[0] > 0.0 else -0.05)
		var lum := lerpf(0.62, 0.78, L._h(q[0] + 2.0 * q[1], 0.7))
		L._slab(stone, Transform3D(), Vector3(x0 + 0.003, 0, z0 + 0.003), Vector3(x1 - 0.003, y0 - 0.014, z1 - 0.003), 0.012, L._dirt(0.1, 0.4), Color(lum, lum * 0.97, lum * 0.92), 0.3 + 0.2 * q[0] + 0.1 * q[1])
	_threshold(k, o, WALNUT.lightened(0.08))
	var bends := [-knee.x, 0.0, knee.x]
	_walls(k, o, "x_stave", 6 if not big else 9, func(i: int, x: float) -> float: return E + 0.012 if i % 2 == 1 else _under(sl, x) + 0.012, func(i: int) -> Array: return bends if i % 2 == 0 else [],
		func(r: float) -> Color: return WALNUT.darkened(0.16 * r), LIMED)
	# cream boards: the corners, a sill and a head round it, a cross on either side
	for i in 4:
		L._corner(paint, o, i, y0 - 0.016, E - 0.004, 0.06 * u, 0.018 * u, CREAM.darkened(0.03 * i), 0.2 + 0.15 * i)
	var bw := 0.055 * u
	for i: int in [1, 2, 3]:
		var xf := L._wall(o, i)
		var hx := L._long(o, i) - 0.06 * u
		var ys := [y0 + 0.02 * u, y0 + (0.74 if not big else 0.96), E - bw * 0.5 - 0.006]
		for j in 3:
			L._strip(paint, xf, Vector2(-hx, ys[j]), Vector2(hx, ys[j]), bw, 0.0, 0.0165 * u, CREAM.darkened(0.02 * j), 0.3 + 0.1 * i + 0.1 * j, 0)
		for s: float in [-1.0, 1.0]:   # (one a little thinner than the other, where they cross)
			var a := Vector2(-hx * s, ys[0] + bw * 0.5)
			var b := Vector2(hx * s, ys[1] - bw * 0.5)
			var d := (b - a).normalized()
			L._strip(paint, xf, a + d * bw * 0.42, b - d * bw * 0.42, bw * 0.8, 0.0, (0.0135 if s > 0.0 else 0.0115) * u, CREAM.darkened(0.05), 0.5 + 0.2 * s, 3)
	L._casing(k, o, "x_lacquer", CREAM, 0.062 if not big else 0.085, 0.02 * u, true)
	# a louvre in either gable
	for i: int in [0, 2]:
		var lo := top + (0.15 if not big else 0.21) + 0.045 * u
		L._louvre(k, L._wall(o, i), Rect2(-0.105 * u, lo, 0.21 * u, knee.y + 0.035 * u - lo), 8 if not big else 12, "x_lacquer", CREAM, CREAM.darkened(0.08), 0.026 * u, u, big)
	# the roof: red sheets with standing seams, bent over the ridge
	var f: Transform3D = sl["f"]
	var half: float = sl["half"]
	var tin := L._s(k, "x_lacquer")
	var seams := 6 if not big else 9
	for i in 4:
		var s: Array = sl["list"][i]
		var run: float = (s[0] as Vector2).distance_to(s[1])
		var place := L._deck(k, "x_stave", f, s[0], s[1], s[2], half, WALNUT.lightened(0.05), TIN, "x_lacquer", 0.2 + 0.1 * i)
		var low := i % 2 == 0
		for j in seams + 1:
			var x := lerpf(-half + 0.012 * u, half - 0.012 * u, float(j) / seams)
			var sw := (0.0055 if low else 0.005) * u
			L._box(tin, place, Vector3(x - sw, -0.006 if low else -0.008 * u, -0.002), Vector3(x + sw, run + (0.008 * u if low else 0.0), 0.021 * u), TIN.lightened(0.05), 0.3 + 0.05 * j, "z")
		# (a folded strip over the bend)
		var by := [run - 0.036 * u, run + 0.001] if low else [-0.001, 0.036 * u]
		L._box(tin, place, Vector3(-half + 0.0005, by[0], -0.002), Vector3(half - 0.0005, by[1], 0.0045), TIN.darkened(0.06), 0.45, "zY" if low else "zy")
		if low:   # (its edge folded down over the eaves)
			L._box(tin, place, Vector3(-half + 0.0005, -0.009, -float(s[2]) * 0.5), Vector3(half - 0.0005, 0.0012, 0.0045), TIN.darkened(0.08), 0.4)
		_verge(paint, f, s, half, 0.07 * u, 0.018 * u, 0.004 * u, CREAM.darkened(0.02 * i), 0.3 + 0.1 * i, 7 if not low else 6)
	var rt := Vector3(0, float(o["ridge"]) + 0.045 * u + 0.012 * u, 0)
	L._ridge_tile(tin, rt - Vector3(0, 0, half + 0.03 * u), rt + Vector3(0, 0, half + 0.03 * u), 0.03 * u, 0.03 * u, 0.006 * u, TIN.lightened(0.04), 0.4, 6 if not big else 12)
	L._door(k, o, {"col": WALNUT.lightened(0.06), "back": LIMED.darkened(0.06), "wood": "x_stave", "hole": _horseshoe(), "r": 0.082 if not big else 0.118, "style": "cross", "trim": CREAM, "trim_wood": "x_lacquer", "metal": "x_iron", "iron": IRON, "boards": 3, "gap": -0.00005})


static func _horseshoe() -> PackedVector2Array:   # (its ends up, for luck)
	var out := PackedVector2Array()
	for i in 17:
		var a := lerpf(-1.25, 1.25, i / 16.0) * 1.72 - PI * 0.5
		out.append(Vector2(cos(a) * 0.92, sin(a)) * (1.0 + 0.05 * absf(sin(a))))
	for i in 15:
		var a := lerpf(1.25, -1.25, i / 14.0) * 1.66 - PI * 0.5
		out.append(Vector2(cos(a) * 0.5, sin(a) * 0.62 + 0.02))
	return out


# ---------------------------------------------------------------- what is solid (the walk-in one)

# As outhouse_looks.gd solids: what isn't the floor, the bench or the door.
static func solids(o: Dictionary, look: int) -> Array:
	var out := []
	var u := 1.4
	var W: float = float(o["w"]) * 0.5
	var D: float = float(o["d"]) * 0.5
	var y0: float = o["base"]
	var E: float = o["eave"]
	var hw: float = float(o["dw"]) * 0.5
	var top := y0 + float(o["dh"])
	var th := 0.05
	var box := func(a: Vector3, b: Vector3) -> void:
		var s := BoxShape3D.new()
		s.size = (b - a).abs()
		out.append([s, Transform3D(Basis(), (a + b) * 0.5)])
	var prism := func(f: Transform3D, pts: Array, z0: float, z1: float) -> void:   # (no inward corner)
		var s := ConvexPolygonShape3D.new()
		var all := PackedVector3Array()
		for p: Vector2 in pts:
			all.append(f * Vector3(p.x, p.y, z0))
			all.append(f * Vector3(p.x, p.y, z1))
		s.points = all
		out.append([s, Transform3D()])
	var back: float = o.get("low", E)
	for sx: float in [-1.0, 1.0]:
		box.call(Vector3(sx * W, 0, D - th), Vector3(sx * hw, E, D))
	box.call(Vector3(-hw, top, D - th), Vector3(hw, E, D))
	box.call(Vector3(-W, 0, -D), Vector3(W, back, -D + th))
	var sl := _slopes(o, look)
	var side := [Vector2(-D, 0), Vector2(D, 0), Vector2(D, E), Vector2(-D, back)]
	if look == GREEN:
		side.insert(3, Vector2(o["at"], o["ridge"]))
	for sx: float in [-1.0, 1.0]:
		prism.call(_aside(), side, sx * (W - th), sx * W)
	if not sl.is_empty():
		for s: Array in sl["list"]:
			var t := Vector2(0, float(s[2]) + (0.022 if look != BARN else 0.012) * u)
			prism.call(sl["f"], [s[0], s[1], (s[1] as Vector2) + t, (s[0] as Vector2) + t], -float(sl["half"]) - 0.02, float(sl["half"]) + 0.02)
			var d: Vector2 = ((s[1] as Vector2) - s[0]).normalized()   # (and its verge boards, which hang below it)
			var hang := Vector2(0, {PINE: 0.08, GREEN: 0.066, BARN: 0.066}[look] * u / absf(d.x) - float(s[2]))
			for e: float in [-1.0, 1.0]:
				prism.call(sl["f"], [s[0], s[1], (s[1] as Vector2) - hang, (s[0] as Vector2) - hang], e * float(sl["half"]), e * (float(sl["half"]) + 0.03))
	match look:
		PINE:
			L._kerb(box, o, 0.01, y0)
			box.call(Vector3(-hw - 0.02, 0, D), Vector3(hw + 0.02, 0.059, D + 0.052 + 0.18 * u))
			var at := _flue(o)
			var p: Vector3 = at["foot"]
			var pr: float = at["r"]
			var c := CylinderShape3D.new()
			c.radius = pr * 1.1
			c.height = float(at["top"]) - p.y
			out.append([c, Transform3D(Basis(), p + Vector3(0, c.height * 0.5, 0))])
			box.call(Vector3(p.x - pr * 1.7, at["top"], p.z - pr * 1.7), Vector3(p.x + pr * 1.7, float(at["top"]) + 0.03, p.z + pr * 1.7))   # (its hat)
		GREEN:
			L._kerb(box, o, 0.035 * u, y0 - 0.013)
			box.call(Vector3(-hw - 0.04, 0, D), Vector3(hw + 0.04, y0 - 0.02, D + 0.17 * u))
		YELLOW:
			L._kerb(box, o, 0.03 * u, y0 - 0.013)
			box.call(Vector3(-hw - 0.05, 0, D), Vector3(hw + 0.05, y0 - 0.012, D + 0.18 * 1.45))
			var hp := _hip(o)
			var a: Vector2 = hp["a"]
			var b: float = hp["b"]
			var pts := []
			for s: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]:
				for e: Vector3 in [Vector3(a.x, E, a.y), Vector3(a.x, float(hp["yl"]) + 0.02, a.y), Vector3(b, float(hp["yc"]) + 0.02, b)]:
					pts.append(Vector3(e.x * s.x, e.y, e.z * s.y))
			var roof := ConvexPolygonShape3D.new()
			roof.points = PackedVector3Array(pts)
			out.append([roof, Transform3D()])
			box.call(Vector3(-b, hp["yc"], -b), Vector3(b, hp["hi"], b))
			var e := b + 0.034 * 1.45
			var cap := ConvexPolygonShape3D.new()
			pts = [Vector3(0, hp["tip"], 0)]
			for s: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]:
				for y: float in [hp["hi"], float(hp["hi"]) + 0.018 * 1.45]:
					pts.append(Vector3(e * s.x, y, e * s.y))
			cap.points = PackedVector3Array(pts)
			out.append([cap, Transform3D()])
		BARN:
			var g := 0.07 * u
			box.call(Vector3(-W - g, 0, -D - g), Vector3(W + g, y0 - 0.014, D + 0.17 * u))
			var knee: Vector2 = o["knee"]
			prism.call(Transform3D(), [Vector2(-W, E), Vector2(W, E), knee, Vector2(0, o["ridge"]), Vector2(-knee.x, knee.y)], -D, D)   # (the gables and the loft)
	return out
