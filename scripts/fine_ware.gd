# The small goods of the dungeon and the kitchen, close-up quality (Ted, Dec 20: "Please rework 3 - 28"; and the coin and the
# keys): bottles, pewter, candles, torches, jars, sauces, the menu, kitchen paper, cutlery, macarons, snowballs, an apple,
# the catapult's stone. Each function writes one thing into the "x_" buckets of k (fine_kit.gd: read its header), standing on
# the origin, the same size as the one it replaced; FK.place(k, xf, ...) puts it somewhere.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FF = preload("res://scripts/fine_food.gd")

const GOLD := Color(0.96, 0.76, 0.2)
const BRASS := Color(0.86, 0.66, 0.3)
const PEWTER := Color(0.79, 0.79, 0.77)
const IRON := Color(0.3, 0.31, 0.33)
const SILVER := Color(0.73, 0.745, 0.78)
const WAX := Color(0.95, 0.9, 0.76)
const CORK := Color(0.8, 0.62, 0.38)
const GLASS := {"brown": Color(0.56, 0.29, 0.08), "green": Color(0.13, 0.46, 0.27)}


# ---------------------------------------------------------------- coin and keys

# A struck gold coin lying flat, r its radius: a halo on one face, horns on the other, a milled edge if `fine`.
static func coin(k: Dictionary, r := 0.105, h := 0.03, fine := false, part := "", col := GOLD, seed := 0.0) -> void:
	var st := FK.s(k, "x_coin" if part == "" else "x_coin:" + part)
	var n := 64 if fine else 14
	var face := func(what: String, y: float, up: bool) -> void:
		FK.grp(st, seed)
		var uv := func(x: float, z: float) -> Vector2: return FK.rect_uv(what, 0.5 + x * 0.497, 0.5 - z * 0.497 * (1.0 if up else -1.0))
		var c := [Vector3(0, y, 0), col, uv.call(0.0, 0.0)]
		for j in n:
			var q := []
			for jj: int in [j, (j + 1) % n]:
				var a := TAU * jj / n
				q.append([Vector3(cos(a) * r * 0.985, y, sin(a) * r * 0.985), col, uv.call(cos(a), sin(a))])
			FK.tri(st, c, q[0], q[1], Vector3.UP if up else Vector3.DOWN)
	face.call("coin_halo" if seed < 0.5 else "coin_horns", h, true)
	face.call("coin_horns" if seed < 0.5 else "coin_halo", 0.0, false)
	var edge := Color(col.r, col.g, col.b, 0.0).darkened(0.06)
	if fine:
		FK.turn(st, [[r * 0.985, 0.0, edge], [r, h * 0.12], [r, h * 0.88], [r * 0.985, h]], n * 2, seed, func(v: float, a: float) -> float:
			return 1.0 - (0.012 if int(roundf(a / TAU * n * 2.0)) % 2 == 0 else 0.0) * (1.0 if v > 0.1 and v < 0.9 else 0.0))
	else:
		FK.turn(st, [[r * 0.985, 0.0, edge], [r * 0.985, h]], n, seed)


# An iron key lying flat, its bow toward -x and its bit toward +z, len long, its middle 0.03 up.
static func key(k: Dictionary, len := 0.62, gilt := false, seed := 0.1) -> void:
	var col := Color(BRASS.r, BRASS.g, BRASS.b, 0.0) if gilt else Color(IRON.r, IRON.g, IRON.b, 0.9)
	var worn := Color(BRASS.r, BRASS.g, BRASS.b, 0.0).lightened(0.1) if gilt else Color(IRON.r, IRON.g, IRON.b, 0.35).lightened(0.12)
	FK.into(FK.s(k, "x_iron"), Transform3D(Basis(), Vector3(0, 0.03, 0)), func(t: SurfaceTool) -> void:
		var rb := len * 0.2
		var bc := Vector3(-len * 0.5 + rb, 0, 0)
		# the bow: three loops, flattened, round a little ring
		var loop := func(c: Vector3, rr: float, thick: float) -> void:
			FK.sheet(t, 20, 7, func(i: int, j: int) -> Array:
				var a := TAU * (i % 20) / 20.0
				var b := TAU * (j % 7) / 7.0
				var d := Vector3(cos(a), 0, sin(a))
				return [c + d * (rr + cos(b) * thick) + Vector3.UP * sin(b) * thick * 0.72, worn if sin(b) > 0.7 else col, Vector2(float(i) / 20.0, float(j) / 7.0)], false, seed)
		for a: float in [PI, PI * 0.42, -PI * 0.42]:
			loop.call(bc + Vector3(cos(a), 0, sin(a)) * rb * 0.47, rb * 0.4, 0.0165)
		FK.into(t, Transform3D(Basis(Vector3.BACK, PI * 0.5), bc + Vector3(rb * 0.05, 0, 0)), func(tt: SurfaceTool) -> void:
			FK.egg(tt, Vector3(0.021, 0.024, 0.024), worn, 6, 10, seed))
		# the shank, turned: collars where it leaves the bow, a bead before the bit, a pin at its end
		var x0 := -len * 0.5 + rb * 1.55
		var L := len - rb * 1.55
		FK.into(t, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(x0, 0, 0)), func(tt: SurfaceTool) -> void:
			FK.turn(tt, FK.curve([[0.0, -0.012, col], [0.02, -0.01], [0.031, 0.012, worn], [0.031, 0.026], [0.02, 0.036, col], [0.026, 0.052, worn], [0.026, 0.06], [0.0185, 0.074, col], [0.0165, L * 0.45], [0.0185, L * 0.62], [0.025, L * 0.655, worn], [0.0185, L * 0.69, col],
					[0.0185, L * 0.96], [0.012, L * 0.985], [0.0, L]], 2), 14, seed))
		# the bit: a plate with its wards filed out of it
		var bx := len * 0.5 - 0.185
		var w := [Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.15, 0.052), Vector2(0.122, 0.052), Vector2(0.122, 0.07), Vector2(0.15, 0.07), Vector2(0.15, 0.108), Vector2(0.094, 0.108), Vector2(0.094, 0.062),
				Vector2(0.073, 0.062), Vector2(0.073, 0.108), Vector2(0.044, 0.108), Vector2(0.044, 0.084), Vector2(0.024, 0.084), Vector2(0.024, 0.108), Vector2(0.0, 0.108)]
		plate_cut(t, w, 0.0105, Transform3D(Basis(Vector3.RIGHT, Vector3(0, 0, 1), Vector3.DOWN), Vector3(bx, 0, 0.004)), col, worn, seed))


# A flat plate cut to `pts` (x right, y up, any outline), `half` thick either side, its corners broken a little.
static func plate_cut(st: SurfaceTool, pts: Array, half: float, xf: Transform3D, col: Color, edge: Color, seed := 0.0) -> void:
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
	var area := 0.0
	for i in pts.size():
		area += (pts[i] as Vector2).cross(pts[(i + 1) % pts.size()])
	for sg: float in [1.0, -1.0]:
		FK.grp(st, seed)
		for t in range(0, tris.size(), 3):
			var q := []
			for j in 3:
				var p: Vector2 = pts[tris[t + j]]
				q.append([xf * Vector3(p.x, p.y, half * sg), col, p])
			FK.tri(st, q[0], q[1], q[2], xf.basis * Vector3(0, 0, sg))
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var o := Vector2(b.y - a.y, a.x - b.x) * signf(area)
		FK.grp(st, seed)
		FK.quad(st, [xf * Vector3(a.x, a.y, -half), edge, a], [xf * Vector3(b.x, b.y, -half), edge, b], [xf * Vector3(b.x, b.y, half), edge, b], [xf * Vector3(a.x, a.y, half), edge, a], xf.basis * Vector3(o.x, o.y, 0))


# A ring of iron rod lying flat round c, r its radius.
static func hoop(k: Dictionary, c: Vector3, r: float, thick: float, bas := Basis(), seed := 0.3) -> void:
	FK.sheet(FK.s(k, "x_iron"), 40, 9, func(i: int, j: int) -> Array:
		var a := TAU * (i % 40) / 40.0
		var b := TAU * (j % 9) / 9.0
		var d := Vector3(cos(a), 0, sin(a))
		var tk := thick * (1.0 + 0.45 * exp(-pow(angle_difference(a, 0.6) / 0.09, 2.0)))   # (the knuckle where it opens)
		return [c + bas * (d * (r + cos(b) * tk) + Vector3.UP * sin(b) * tk), Color(IRON.r, IRON.g, IRON.b, 0.75), Vector2(float(i) / 40.0, float(j) / 9.0)], false, seed)


# ---------------------------------------------------------------- bottles

const BOTTLES := {   # [the outside, up to the lip's top], fill height, cork radius
	"A": [[[0.0, 0.016], [0.1, 0.004], [0.122, 0.006], [0.134, 0.03], [0.135, 0.07], [0.1345, 0.32], [0.128, 0.365], [0.1, 0.41], [0.068, 0.445], [0.05, 0.485], [0.043, 0.53], [0.0415, 0.552]], 0.40, 0.036, 0.595],
	"B": [[[0.0, 0.016], [0.13, 0.004], [0.165, 0.01], [0.196, 0.05], [0.205, 0.12], [0.2, 0.2], [0.178, 0.275], [0.135, 0.34], [0.088, 0.392], [0.058, 0.438], [0.047, 0.49], [0.0445, 0.545]], 0.30, 0.038, 0.59],
	"C": [[[0.0, 0.018], [0.16, 0.004], [0.21, 0.014], [0.258, 0.07], [0.275, 0.15], [0.262, 0.225], [0.215, 0.3], [0.145, 0.355], [0.086, 0.398], [0.06, 0.445], [0.0515, 0.5], [0.0495, 0.555]], 0.24, 0.044, 0.605],
}


static func _radius_at(prof: Array, y: float) -> float:
	for i in prof.size() - 1:
		if y >= float(prof[i][1]) and y <= float(prof[i + 1][1]) and float(prof[i + 1][1]) > float(prof[i][1]) and i > 1:
			return lerpf(prof[i][0], prof[i + 1][0], (y - float(prof[i][1])) / (float(prof[i + 1][1]) - float(prof[i][1])))
	return float(prof[prof.size() - 1][0])


# A corked bottle of blown glass, something in it. shape "A" tall, "B" round-shouldered, "C" squat; tint "brown" or "green".
# The cork is at the very top and its own colour (the E action pulls it).
static func bottle(k: Dictionary, shape: String, tint: String, label := false, seed := 0.2) -> void:
	var spec: Array = BOTTLES[shape]
	var col: Color = GLASS[tint]
	col.a = 0.5
	var out := FK.curve(spec[0], 2)
	var top: float = spec[3]
	var rc: float = spec[2]
	var nk: float = spec[0][spec[0].size() - 1][0]
	var n := 32
	var g := FK.s(k, "x_glass")
	var lip := [[nk * 1.25, top - 0.036], [nk * 1.38, top - 0.024], [nk * 1.38, top - 0.012], [nk * 1.2, top], [rc * 1.02, top], [rc, top - 0.03]]
	FK.turn(g, [[0.0, 0.012, col]] + out.slice(1) + lip, n, seed)
	# the drink, a hair inside the glass, its surface dished up at the sides
	var brew := Color(0.38, 0.09, 0.04) if tint == "brown" else Color(0.32, 0.44, 0.12)
	brew.a = 1.0
	var fill: float = spec[1]
	var inn := [[0.0, 0.022, brew]]
	for e: Array in out.slice(2):
		if float(e[1]) < fill - 0.006 and float(e[1]) > 0.012:
			inn.append([maxf(float(e[0]) - 0.007, 0.0), maxf(e[1], 0.022)])
	var rf := _radius_at(out, fill) - 0.007
	inn.append_array([[rf, fill], [rf * 0.94, fill - 0.003, null, true], [0.0, fill - 0.003]])
	FK.turn(FK.s(k, "x_brew"), inn, 24, seed)
	FK.turn(FK.s(k, "x_cork"), [[0.0, top - 0.05, CORK.darkened(0.2)], [rc * 0.93, top - 0.05], [rc * 0.99, top - 0.002], [rc * 1.13, top + 0.012, CORK], [rc * 1.2, top + 0.055], [rc * 1.14, top + 0.064], [rc * 1.06, top + 0.068, CORK.lightened(0.08), true], [0.0, top + 0.07]], 16, seed)
	if label:
		FK.wrap(FK.s(k, "x_print"), func(y: float) -> float: return _radius_at(out, y), 0.09, 0.09 + 0.8 * 2.0 * 0.95 * 0.137, 0.95, "wine_" + tint)


# ---------------------------------------------------------------- pewter

# A pewter plate, 0.73 across: a reeded rim, a well worn by knives. (Its foot nests in the one under it: STACK_STEP.)
static func plate(k: Dictionary, part := "", seed := 0.1, nested := false) -> void:
	var st := FK.s(k, "x_pewter" if part == "" else "x_pewter:" + part)
	var c := PEWTER
	var prof := [[0.0, 0.006, c.darkened(0.25)], [0.2, 0.006], [0.219, 0.0], [0.249, 0.0], [0.264, 0.013, c.darkened(0.16)], [0.31, 0.043], [0.352, 0.068], [0.3645, 0.0765, c.lightened(0.04)], [0.367, 0.0825], [0.3635, 0.088], [0.357, 0.0885, c],
			[0.351, 0.0845, c.darkened(0.22)], [0.3465, 0.0845, c], [0.341, 0.0815, c.darkened(0.18)], [0.336, 0.0795, c], [0.3, 0.0535], [0.272, 0.0335], [0.255, 0.0245, c.darkened(0.12)], [0.24, 0.0222, c], [0.12, 0.0215], [0.0, 0.0215]]
	if nested:   # (one inside a stack: only its rim is ever seen)
		prof = [[0.264, 0.013, c.darkened(0.16)]] + prof.slice(6, 12) + [[0.3, 0.0535, c]]
	FK.turn(st, prof, 40, seed, func(v: float, a: float) -> float:
		return 1.0 + 0.0035 * sin(a * 3.0 + seed * 20.0) * smoothstep(0.2, 0.5, v) * (1.0 - smoothstep(0.55, 0.8, v)))


# ---------------------------------------------------------------- candles and torches

# A candle of poured wax: r its radius, h its height, its rim softened round a pool, a charred wick. No runs down it (Ted). melted:
# sunk down, its top slumped to one side over a spread foot. Returns where its flame goes.
static func candle(k: Dictionary, r: float, h: float, melted := false, seed := 0.1) -> Vector3:
	var n := clampi(int(r * 260.0) + 10, 20, 40)
	var st := FK.s(k, "x_wax")
	var c := WAX
	c.a = 0.05
	var thin := WAX.lightened(0.05)
	thin.a = 0.9
	var prof: Array
	if melted:
		prof = [[0.0, 0.0, c], [r * 1.75, 0.0], [r * 1.86, 0.007], [r * 1.72, 0.017], [r * 1.36, 0.032], [r * 1.12, 0.07], [r * 1.03, h * 0.35], [r, h * 0.72], [r * 1.02, h * 0.9, Color(c.r, c.g, c.b, 0.5)], [r * 0.99, h * 0.965, thin], [r * 0.9, h * 0.985], [r * 0.74, h * 0.955], [r * 0.42, h * 0.89], [0.0, h * 0.875]]
	else:
		prof = [[0.0, 0.0, c], [r * 0.97, 0.0], [r * 1.02, 0.006], [r * 1.0, 0.02], [r * 0.985, h * 0.4], [r * 0.985, h * 0.85, Color(c.r, c.g, c.b, 0.35)], [r * 1.0, h * 0.965, thin], [r * 0.95, h * 0.992], [r * 0.84, h * 0.996], [r * 0.68, h - r * 0.1], [r * 0.36, h - r * 0.24], [0.0, h - r * 0.27]]
	var low := seed * 30.0
	FK.turn(st, FK.curve(prof, 2), n, seed, func(v: float, a: float) -> float:
		var foot := 1.0 - smoothstep(0.0, 0.32, v)
		return 1.0 + (0.1 * sin(a * 3.0 + low) + 0.06 * sin(a * 5.0 - low)) * foot * (1.0 if melted else 0.0) + 0.012 * sin(a * 2.0 + v * 5.0 + low) + 0.014 * sin(a * 3.0 - v * 3.0),
			func(v: float, a: float) -> float:
				var up := smoothstep(0.5, 0.78, v) * (1.0 - smoothstep(0.86, 1.0, v))
				return -(0.5 + 0.5 * cos(a - low)) * up * (r * 0.3 if melted else r * 0.09))
	var y := h * 0.872 if melted else h - r * 0.28
	var ws := clampf(r / 0.05, 0.9, 1.8)
	FK.sweep(FK.s(k, "x_moist"), [Vector3(0, y, 0), Vector3(0.001, y + 0.018 * ws, 0), Vector3(0.004 * ws, y + 0.03 * ws, 0.001), Vector3(0.011 * ws, y + 0.037 * ws, 0.002)], [0.0042 * ws, 0.004 * ws, 0.0036 * ws, 0.0024 * ws],
			[Color(0.42, 0.36, 0.28, 0.1), Color(0.1, 0.08, 0.07, 0.1), Color(0.07, 0.06, 0.055, 0.1), Color(0.2, 0.09, 0.05, 0.1)], 7, seed)
	return Vector3(0.004, y + 0.04 * ws, 0.0)


# Points (or Vector2 widths) on a smooth curve through pts, `n` to a stretch.
static func smooth(pts: Array, n := 3) -> Array:
	var out := []
	var m := pts.size()
	for i in m - 1:
		for j in n:
			out.append(pts[i].cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, m - 1)], float(j) / n))
	out.append(pts[m - 1])
	return out


# A torch: a turned ash shaft with a leather grip, an iron cresset, rags bound round and soaked in pitch. Returns where its flame goes.
static func torch(k: Dictionary) -> Vector3:
	FK.turn(FK.s(k, "x_wood"), FK.curve([[0.0, 0.0, Color(0.36, 0.27, 0.18)], [0.026, 0.002], [0.036, 0.014], [0.036, 0.03], [0.029, 0.045], [0.03, 0.09], [0.0305, 0.4], [0.037, 0.47], [0.0, 0.48]], 2), 14, 0.3)
	# the grip: a thong wound round
	var hide := Color(0.3, 0.17, 0.09, 0.3)
	var pts := []
	var turns := 7.0
	for i in 85:
		var t := i / 84.0
		var a := t * turns * TAU
		pts.append(Vector3(cos(a) * 0.0325, 0.105 + t * 0.15, sin(a) * 0.0325))
	var rr := []
	for i in 85:
		rr.append(Vector2(0.0106, 0.0042))
	FK.sweep(FK.s(k, "x_moist"), pts, rr, hide, 6, 0.4, Vector3.UP)
	# the cresset: a cup, a hoop, four hooked bars riveted to both
	var ir := Color(IRON.r, IRON.g, IRON.b, 0.95)
	var st := FK.s(k, "x_iron")
	FK.turn(st, FK.curve([[0.036, 0.425, ir], [0.045, 0.43], [0.047, 0.452], [0.043, 0.47], [0.058, 0.5], [0.09, 0.56], [0.106, 0.605], [0.112, 0.618], [0.108, 0.626], [0.1, 0.62], [0.085, 0.575], [0.04, 0.5], [0.0, 0.49]], 2), 28, 0.1)
	hoop(k, Vector3(0, 0.69, 0), 0.175, 0.0105)
	for j in 4:
		var a := TAU * j / 4.0 + PI * 0.25
		var o := Vector3(cos(a), 0, sin(a))
		var sd := Vector3(-sin(a), 0, cos(a))
		var way := smooth([o * 0.082 + Vector3.UP * 0.545, o * 0.11 + Vector3.UP * 0.592, o * 0.158 + Vector3.UP * 0.645, o * 0.187 + Vector3.UP * 0.69, o * 0.193 + Vector3.UP * 0.735, o * 0.18 + Vector3.UP * 0.77, o * 0.152 + Vector3.UP * 0.79], 3)
		var thick := smooth([Vector2(0.015, 0.006), Vector2(0.0145, 0.0065), Vector2(0.013, 0.0065), Vector2(0.0125, 0.0065), Vector2(0.0105, 0.006), Vector2(0.007, 0.0055), Vector2(0.003, 0.003)], 3)
		FK.sweep(st, way, thick, ir, 8, 0.1 * j, sd)
		for y: float in [0.592, 0.69]:
			var at := o * (0.1175 if y < 0.6 else 0.1945) + Vector3.UP * y
			FK.into(st, Transform3D(Basis(sd, o, sd.cross(o)), at), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.0085, 0.006, 0.0085), Color(IRON.r, IRON.g, IRON.b, 0.2), 5, 8, 0.1))
	# the head: a wad under strips of rag, wound round and up, scorched toward the top
	var rag := Color(0.47, 0.38, 0.26)
	var head := func(t: float) -> Vector2:   # (radius and height, foot to crown)
		return Vector2(minf(0.1 * pow(sin(PI * clampf(0.13 + 0.8 * t, 0.0, 1.0)), 0.6), 0.066 + 0.16 * t), lerpf(0.572, 0.772, t))
	FK.place(k, Transform3D(Basis(), Vector3(0, 0.668, 0)), func(kk: Dictionary) -> void:
		FK.egg(FK.s(kk, "x_pitch"), Vector3(0.088, 0.098, 0.088), func(d: Vector3) -> Color: return Color(rag.r, rag.g, rag.b, 1.0 - smoothstep(0.1, 0.75, d.y)), 12, 18, 0.2, func(d: Vector3) -> float: return 0.06 * FF._wave(d, 3.0)))
	var steps := 150
	FK.sheet(FK.s(k, "x_pitch"), steps, 3, func(i: int, j: int) -> Array:
		var t := float(i) / steps
		var a := t * 5.0 * TAU
		var x := j / 3.0
		var tt := clampf(t * 0.83 + x * 0.21 - 0.03, 0.0, 1.0)
		var q: Vector2 = head.call(tt)
		var rad := q.x * (1.0 + 0.03 * sin(a * 2.3) + 0.02 * sin(a * 5.1)) + 0.003 + 0.006 * (1.0 - absf(x * 2.0 - 1.0)) + 0.012 * x * (1.0 - smoothstep(0.85, 1.0, t))
		return [Vector3(cos(a) * rad, q.y + 0.004 * sin(a * 1.7), sin(a) * rad), Color(rag.r, rag.g, rag.b, 1.0 - smoothstep(0.42, 0.85, tt + 0.08 * sin(a * 3.0))), Vector2(t * 3.2, x)], false, 0.6)
	# (its underside too: the strip's loose edge can be seen under)
	FK.sheet(FK.s(k, "x_pitch"), steps, 1, func(i: int, j: int) -> Array:
		var t := float(i) / steps
		var a := t * 5.0 * TAU
		var tt := clampf(t * 0.83 + (0.0 if j == 0 else 0.21) - 0.03, 0.0, 1.0)
		var q: Vector2 = head.call(tt)
		var rad := q.x * 0.94 if j == 0 else q.x * (1.0 + 0.03 * sin(a * 2.3) + 0.02 * sin(a * 5.1)) + 0.003 + 0.0115 * (1.0 - smoothstep(0.85, 1.0, t))
		return [Vector3(cos(a) * rad, q.y + 0.004 * sin(a * 1.7) - (0.004 if j == 0 else 0.0), sin(a) * rad), Color(rag.r, rag.g, rag.b, 0.6).darkened(0.4), Vector2(t * 3.2, float(j))], true, 0.6)
	return Vector3(0, 0.735, 0)


# ---------------------------------------------------------------- jars and sauces

# A screw lid from y0 to y1 on a neck rn wide: knurled, a turned-in foot.
static func _lid(k: Dictionary, rn: float, y0: float, y1: float, col: Color, seed := 0.1) -> void:
	var n := 44
	var c := Color(col.r, col.g, col.b, 0.75)
	FK.turn(FK.s(k, "x_plastic"), [[rn * 0.9, y0 + 0.004, c.darkened(0.25)], [rn, y0], [rn * 1.012, y0 + 0.006, c], [rn * 1.012, y0 + 0.014], [rn * 1.012, y1 - 0.018], [rn * 1.004, y1 - 0.007], [rn * 0.965, y1 - 0.001, c.lightened(0.05)], [rn * 0.88, y1], [rn * 0.86, y1 - 0.003], [0.0, y1 - 0.003]], n, seed)


# A storage jar. kind "A": a white tub with a blue lid; "B": glass, full of pepper; "C": a stoneware crock and its bung; "D":
# honey. r its radius, h its height; every one has its label.
static func jar(k: Dictionary, kind: String, r: float, h: float, seed := 0.15) -> void:
	var sh := h * 0.72
	var top := h * 0.82
	var nk := r * 0.8
	var prof := FK.curve([[0.0, 0.006], [r * 0.82, 0.0], [r * 0.95, 0.008], [r, 0.04], [r, h * 0.3], [r, sh - 0.05], [r * 0.975, sh - 0.008], [r * 0.9, top - 0.035], [nk, top - 0.012], [nk, top + 0.02]], 2)
	var body := func(y: float) -> float: return _radius_at(prof, y)
	match kind:
		"A", "C":
			if kind == "A":
				prof[0].append(Color(0.95, 0.96, 0.97, 0.92))
				FK.turn(FK.s(k, "x_plastic"), prof + [[0.0, top + 0.02]], 40, seed)
				_lid(k, nk + 0.018, top - 0.028, h, Color(0.3, 0.58, 0.86))
			else:
				var clay := Color(0.88, 0.75, 0.55)
				var dark := Color(0.4, 0.24, 0.13)
				var p := FK.curve([[0.0, 0.006, clay.darkened(0.25)], [r * 0.85, 0.0], [r * 0.95, 0.01, clay], [r, h * 0.16], [r * 1.0, h * 0.42], [r * 0.97, sh - 0.02], [r * 0.93, sh + 0.008, dark], [r * 0.86, top - 0.012], [r * 0.85, top], [r * 0.92, top + 0.012], [r * 0.93, top + 0.026], [r * 0.88, top + 0.034],
						[r * 0.79, top + 0.03], [r * 0.77, top - 0.01], [0.0, top - 0.01]], 2)
				FK.turn(FK.s(k, "x_stoneware"), p, 40, seed)
				body = func(y: float) -> float: return _radius_at(p, y)
				FK.turn(FK.s(k, "x_cork"), [[0.0, top - 0.02, CORK.darkened(0.15)], [r * 0.755, top - 0.02], [r * 0.785, top + 0.03], [r * 0.83, h - 0.012, CORK], [r * 0.8, h - 0.002], [r * 0.74, h, CORK.lightened(0.06), true], [0.0, h]], 28, seed)
				# a waxed string round its neck, tied
				var tie := []
				for i in 29:
					var a := TAU * i / 28.0
					tie.append(Vector3(cos(a) * (r * 0.862), top - 0.004 + 0.002 * sin(a * 3.0), sin(a) * (r * 0.862)))
				FK.sweep(FK.s(k, "x_moist"), tie, tie.map(func(_p): return 0.0045), Color(0.86, 0.78, 0.6, 0.1), 5, seed, Vector3.UP)
		"B", "D":
			var glass := Color(0.72, 0.8, 0.8, 0.02) if kind == "B" else Color(0.95, 0.82, 0.5, 0.05)
			prof[0].append(glass)
			FK.turn(FK.s(k, "x_glass"), prof, 40, seed)
			var fill := Color(0.17, 0.155, 0.15) if kind == "B" else Color(0.93, 0.55, 0.06)
			var up := h * 0.66 if kind == "B" else h * 0.72
			var inn := [[0.0, 0.014, Color(fill.r, fill.g, fill.b, 1.0)]]
			for e: Array in prof.slice(2):
				if float(e[1]) > 0.008 and float(e[1]) < up - 0.01:
					inn.append([float(e[0]) - 0.008, maxf(e[1], 0.014)])
			var ru := _radius_at(prof, up) - 0.008
			inn.append_array([[ru, up], [ru * 0.96, up, null, true], [0.0, up + (0.022 if kind == "B" else 0.0)]])
			if kind == "B":   # peppercorns: a lumpy heap against the glass
				FK.turn(FK.s(k, "x_corns"), inn, 40, seed)
			else:
				FK.turn(FK.s(k, "x_brew"), inn, 32, seed)
			_lid(k, nk + 0.018, top - 0.028, h, Color(0.15, 0.15, 0.17) if kind == "B" else Color(0.34, 0.22, 0.14))
	var lh := r * 0.92
	var y0 := maxf(h * 0.12, 0.05)
	FK.wrap(FK.s(k, "x_print"), body, y0, minf(y0 + lh, sh - 0.05), 0.72, "jar_" + kind)


# A squeeze bottle ("ketchup" or "mustard"): soft plastic, waisted for a hand, its label right round the front, a ribbed cap, a
# nozzle whose tip is the top.
static func squeeze_bottle(k: Dictionary, what: String, r := 0.108, h := 0.58) -> void:
	var col := Color(0.78, 0.07, 0.04, 0.85) if what == "ketchup" else Color(0.96, 0.74, 0.08, 0.85)
	var prof := FK.curve([[0.0, 0.006, col.darkened(0.25)], [r * 0.8, 0.0], [r * 0.95, 0.008, col], [r, 0.035], [r * 0.985, h * 0.16], [r * 0.945, h * 0.29], [r * 0.985, h * 0.42], [r, h * 0.5], [r * 0.95, h * 0.58], [r * 0.76, h * 0.655], [r * 0.54, h * 0.705], [r * 0.48, h * 0.725]], 2)
	FK.turn(FK.s(k, "x_plastic"), prof + [[0.0, h * 0.725]], 32, 0.2)
	var cap := col.darkened(0.25) if what == "ketchup" else col.darkened(0.2)
	cap.a = 0.6
	FK.turn(FK.s(k, "x_plastic"), [[r * 0.44, h * 0.715, cap.darkened(0.2)], [r * 0.56, h * 0.715, cap], [r * 0.58, h * 0.722], [r * 0.58, h * 0.728], [r * 0.58, h * 0.79], [r * 0.565, h * 0.8], [r * 0.47, h * 0.812], [r * 0.38, h * 0.83], [r * 0.27, h * 0.875], [r * 0.185, h * 0.93], [r * 0.13, h * 0.98], [r * 0.11, h * 0.996], [r * 0.08, h], [r * 0.05, h * 0.996, cap.darkened(0.5)], [0.0, h * 0.99]], 26, 0.3)
	FK.wrap(FK.s(k, "x_print"), func(y: float) -> float: return _radius_at(prof, y), h * 0.15, h * 0.47, 1.62, what, Color(1, 1, 1, 0.0), 5, 18, 0.0012)


# ---------------------------------------------------------------- the menu and the kitchen paper

# The menu on its little easel: an oak block, a board leaning back in it, the page under a brass clip (the page faces +z, and is the only
# pale thing on it: the E action finds it by that).
static func menu(k: Dictionary, w := 0.36, h := 0.6) -> void:
	var oak := Color(0.4, 0.25, 0.14)
	FK.chunk(FK.s(k, "x_wood"), Vector3(0, 0.027, 0), Vector3(w, 0.054, 0.19), 0.012, oak, Basis(), 0.2)
	var lean := Basis(Vector3.RIGHT, -0.18)
	var mid := Vector3(0, 0.045 + (h - 0.06) * 0.5, -0.012)
	FK.chunk(FK.s(k, "x_wood"), mid, Vector3(w - 0.02, h - 0.055, 0.016), 0.006, oak.lightened(0.1), lean, 0.5)
	var pw := w - 0.06
	var ph := h - 0.1
	var pg := FK.s(k, "x_print")
	var at := func(fx: float, fy: float, z: float) -> Vector3: return mid + lean * Vector3((fx - 0.5) * pw, (fy - 0.5) * ph - 0.012, z)
	for side: Array in [[0.0105, true], [0.0082, false]]:
		FK.sheet(pg, 8, 4, func(i: int, j: int) -> Array:
			var fx := j / 4.0
			var fy := i / 8.0
			# (its foot curls up off the board a little)
			var curl := 0.006 * pow(1.0 - fy, 4.0) * (0.4 + 1.2 * fx)
			return [at.call(fx, fy, float(side[0]) + curl), Color.WHITE if side[1] else Color(0.9, 0.88, 0.82), FK.rect_uv("menu", fx if side[1] else 0.02, fy if side[1] else 0.985)], not side[1])
	var br := FK.s(k, "x_steel")
	FK.chunk(br, mid + lean * Vector3(0, ph * 0.5 - 0.022, 0.0165), Vector3(w * 0.36, 0.03, 0.011), 0.004, Color(BRASS.r, BRASS.g, BRASS.b, 0.6), lean)
	FK.chunk(br, mid + lean * Vector3(0, ph * 0.5 - 0.002, 0.012), Vector3(w * 0.2, 0.03, 0.006), 0.0028, Color(BRASS.r, BRASS.g, BRASS.b, 0.6), lean)
	for x: float in [-w * 0.13, w * 0.13]:
		FK.into(br, Transform3D(lean * Basis(Vector3.RIGHT, PI * 0.5), mid + lean * Vector3(x, ph * 0.5 - 0.022, 0.0215)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.006, 0.004, 0.006), Color(BRASS.r, BRASS.g, BRASS.b, 1.0), 5, 10))


# Kitchen paper on its stand: a turned base, a dowel with a knob, a quilted roll on its card tube, the last sheet hanging loose.
static func paper_towel(k: Dictionary, r := 0.15, h := 0.69, stand := true) -> void:
	var y0 := 0.056
	var y1 := h - 0.08
	if stand:
		var beech := Color(0.7, 0.47, 0.27)
		var wd := FK.s(k, "x_wood")
		FK.turn(wd, FK.curve([[0.0, 0.0, beech.darkened(0.2)], [r * 1.18, 0.0], [r * 1.26, 0.008, beech], [r * 1.26, 0.022], [r * 1.2, 0.032], [r * 1.12, 0.034], [r * 1.08, 0.041], [r * 0.95, 0.05], [r * 0.5, 0.055], [0.0, 0.055]], 2), 44, 0.1)
		FK.turn(wd, FK.curve([[0.02, 0.05, beech], [0.02, h - 0.075], [0.026, h - 0.066], [0.02, h - 0.058], [0.031, h - 0.04], [0.036, h - 0.024], [0.028, h - 0.006], [0.0, h]], 2), 18, 0.6)
	var pap := Color(0.98, 0.97, 0.95, 1.0)
	var st := FK.s(k, "x_towel")
	var n := 48
	FK.sheet(st, 6, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var fy := i / 6.0
		var rr := r * (0.985 if i == 0 or i == 6 else 1.0) * (1.0 + 0.006 * sin(a * 3.0 + fy * 5.0))
		return [Vector3(cos(a) * rr, lerpf(y0, y1, fy), sin(a) * rr), pap, Vector2(TAU * r * j / n, lerpf(y0, y1, fy))], true)
	for e: Array in [[y1, true], [y0, false]]:
		FK.grp(st)
		for j in n:
			var q := []
			for v: Array in [[j, 0.045], [j + 1, 0.045], [j + 1, r * 0.985], [j, r * 0.985]]:
				var a := TAU * (int(v[0]) % n) / n
				q.append([Vector3(cos(a), 0, sin(a)) * float(v[1]) + Vector3.UP * float(e[0]), Color(pap.r, pap.g, pap.b, 0.0), Vector2(0.0, v[1])])
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3.UP if e[1] else Vector3.DOWN)
	FK.sheet(st, 1, n, func(i: int, j: int) -> Array:   # (its inside, against the card: a closed roll)
		var a := TAU * (j % n) / n
		return [Vector3(cos(a) * 0.045, y0 if i == 0 else y1, sin(a) * 0.045), Color(pap.r, pap.g, pap.b, 0.0), Vector2(0.0, 0.045)], false)
	var card := Color(0.62, 0.47, 0.31)
	FK.turn(FK.s(k, "x_cork"), [[0.047, y0, card], [0.047, y1 + 0.001], [0.041, y1 + 0.001, card, true], [0.041, y0, null, true], [0.047, y0]], 24, 0.3)
	# the loose sheet: off the roll at the front, hanging away from it, its edge curling
	for side: bool in [true, false]:
		FK.sheet(st, 6, 8, func(i: int, j: int) -> Array:
			var t := j / 8.0
			var fy := i / 6.0
			var a := PI * 0.5 - 0.28 - t * 0.55
			var rr := r + 0.0025 + 0.055 * t * t + 0.004 * sin(fy * 6.0 + t * 4.0) * t
			var p := Vector3(cos(a) * rr, lerpf(y0 + 0.004, y1 - 0.004, fy) - 0.006 * t * t, sin(a) * rr)
			return [p + (Vector3.ZERO if side or i % 6 == 0 or j % 8 == 0 else -Vector3(cos(a), 0, sin(a)) * 0.0016), pap if side else pap.darkened(0.08), Vector2(r * 6.0 + t * 0.1, p.y)], not side)


# ---------------------------------------------------------------- cutlery

# A bar of silver through stations [[place, half width, half thickness], ...], smooth from one to the next, soft-edged; `side` the way
# its width lies. dish: how much its upper face is hollowed (a share of its thickness).
static func bar(k: Dictionary, sts: Array, side := Vector3.RIGHT, polish := 1.0, steps := 4, n := 14, col := SILVER) -> void:
	var pts := []
	var hw := []
	var m := sts.size()
	for i in m - 1:
		for j in steps:
			var t := float(j) / steps
			var a: Array = sts[i]
			var b: Array = sts[i + 1]
			var p0: Array = sts[maxi(i - 1, 0)]
			var p3: Array = sts[mini(i + 2, m - 1)]
			pts.append((a[0] as Vector3).cubic_interpolate(b[0], p0[0], p3[0], t))
			hw.append(Vector2(maxf(cubic_interpolate(a[1], b[1], p0[1], p3[1], t), 0.0004), maxf(cubic_interpolate(a[2], b[2], p0[2], p3[2], t), 0.0004)))
	pts.append(sts[m - 1][0])
	hw.append(Vector2(maxf(sts[m - 1][1], 0.0004), maxf(sts[m - 1][2], 0.0004)))
	var c := Color(col.r, col.g, col.b, polish)
	var st := FK.s(k, "x_steel")
	var run := 0.0
	var rows := []
	for i in pts.size():
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		var tg := ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var sd := (side - tg * side.dot(tg)).normalized()
		var up := sd.cross(tg)
		var row := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			var x: float = signf(cos(a)) * pow(absf(cos(a)), 0.72) * hw[i].x
			var y: float = signf(sin(a)) * pow(absf(sin(a)), 0.85) * hw[i].y
			row.append([(pts[i] as Vector3) + sd * x + up * y, c, Vector2(run, x)])
		rows.append(row)
	FK.sheet(st, rows.size() - 1, n, func(i: int, j: int) -> Array: return rows[i][j], true, 0.2)
	for e: int in [0, rows.size() - 1]:
		FK.grp(st, 0.2)
		var tip := [pts[e], c, Vector2(0, 0)]
		var o: Vector3 = ((pts[0] as Vector3) - pts[1]) if e == 0 else ((pts[e] as Vector3) - pts[e - 1])
		for j in n:
			FK.tri(st, tip, rows[e][j], rows[e][j + 1], o)


# The handle all of them share, from the origin up y to y1, and on through `neck` (more stations of bar()) without a seam: waisted, a rounded end with a raised thread and a little halo struck in it.
static func _handle(k: Dictionary, y1: float, w := 0.042, neck := [], n := 14) -> void:
	bar(k, [[Vector3(0, 0.0, 0.006), w * 0.3, 0.004], [Vector3(0, 0.014, 0.004), w * 0.78, 0.0085], [Vector3(0, 0.055, 0.0), w, 0.011], [Vector3(0, 0.15, -0.002), w * 0.9, 0.0115], [Vector3(0, y1 * 0.55, 0.0), w * 0.5, 0.0095], [Vector3(0, y1 * 0.8, 0.002), w * 0.37, 0.0085], [Vector3(0, y1, 0.0), w * 0.36, 0.008]] + neck, Vector3.RIGHT, 1.0, 4, n)
	var thread := []
	for i in 25:
		var a := TAU * i / 24.0
		thread.append(Vector3(cos(a) * w * (0.66 - 0.12 * sin(a)), 0.088 + sin(a) * 0.062, 0.0105 - 0.0012 * absf(cos(a))))
	FK.sweep(FK.s(k, "x_steel"), thread, thread.map(func(_p): return 0.0021), Color(SILVER.r, SILVER.g, SILVER.b, 1.0), 6, 0.1, Vector3(0, 0, 1), false)
	var halo := []
	for i in 17:
		var a := TAU * i / 16.0
		halo.append(Vector3(cos(a) * w * 0.34, 0.1 + sin(a) * 0.0085, 0.0112))
	FK.sweep(FK.s(k, "x_steel"), halo, halo.map(func(_p): return 0.0017), Color(0.95, 0.8, 0.42, 1.0), 5, 0.1, Vector3(0, 0, 1), false)


static func fork(k: Dictionary, L := 1.0) -> void:
	_handle(k, L * 0.55, 0.042, [[Vector3(0, L * 0.61, 0.012), 0.0165, 0.0085], [Vector3(0, L * 0.655, 0.03), 0.034, 0.008], [Vector3(0, L * 0.7, 0.037), 0.062, 0.007], [Vector3(0, L * 0.745, 0.034), 0.0675, 0.0062], [Vector3(0, L * 0.77, 0.03), 0.0665, 0.005]], 18)
	for j in 4:
		var x := (j - 1.5) * 0.0368
		bar(k, [[Vector3(x, L * 0.738, 0.0335), 0.0105, 0.0035], [Vector3(x, L * 0.77, 0.0295), 0.0122, 0.0054], [Vector3(x, L * 0.8, 0.0245), 0.0118, 0.0058], [Vector3(x, L * 0.88, 0.0175), 0.0105, 0.0055], [Vector3(x, L * 0.95, 0.021), 0.008, 0.0045], [Vector3(x, L * 0.988, 0.0285), 0.0045, 0.003], [Vector3(x, L, 0.032), 0.0012, 0.0012]], Vector3.RIGHT, 1.0, 3, 10)


# A bowl of silver: an oval shell hx by hy (half sizes), deep in the middle, its mouth toward +z at the origin.
static func _shell(k: Dictionary, at: Vector3, hx: float, hy: float, deep: float, egg := 0.12, polish := 1.0) -> void:
	var st := FK.s(k, "x_steel")
	var rows := 9
	var n := 36
	for inner: bool in [true, false]:
		FK.sheet(st, rows, n, func(i: int, j: int) -> Array:
			var f := float(i) / rows
			var a := TAU * (j % n) / n
			var x := cos(a) * hx * f
			var y := sin(a) * hy * f * (1.0 + egg * sin(a) * f)
			var z := -deep * (1.0 - pow(f, 2.2)) + (0.0 if inner else -0.0045 * (1.0 - pow(f, 8.0)))
			return [at + Vector3(x, y, z), Color(SILVER.r, SILVER.g, SILVER.b, polish), Vector2(y, x)], inner, 0.3)


static func spoon(k: Dictionary, L := 1.0) -> void:
	_handle(k, L * 0.59, 0.042, [[Vector3(0, L * 0.65, 0.014), 0.0155, 0.0078], [Vector3(0, L * 0.7, 0.031), 0.02, 0.0065], [Vector3(0, L * 0.735, 0.0375), 0.032, 0.0035], [Vector3(0, L * 0.762, 0.034), 0.024, 0.0015]], 16)
	_shell(k, Vector3(0, L * 0.862, 0.0455), 0.098, 0.13, 0.044)


static func table_knife(k: Dictionary, L := 1.08) -> void:
	_handle(k, L * 0.44, 0.036)
	FK.into(FK.s(k, "x_steel"), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.62)), Vector3.ZERO), func(t: SurfaceTool) -> void:
		FK.turn(t, FK.curve([[0.0, L * 0.428, Color(SILVER.r, SILVER.g, SILVER.b, 1.0)], [0.017, L * 0.43], [0.0235, L * 0.443], [0.017, L * 0.457], [0.0, L * 0.459]], 3), 18, 0.1))
	# the blade: a flat back, ground to an edge with fine teeth near its end, the end rounded
	var st := FK.s(k, "x_steel")
	var rows := 46
	var c := Color(SILVER.r, SILVER.g, SILVER.b, 0.25)
	for sg: float in [1.0, -1.0]:
		FK.sheet(st, rows, 5, func(i: int, j: int) -> Array:
			var f := 0.88 * i / 36.0 if i <= 36 else 0.88 + 0.12 * sin(PI * 0.05 * (i - 36))   # (its end in finer steps)
			var y := lerpf(L * 0.452, L, f)
			var tip := clampf((f - 0.88) / 0.12, 0.0, 1.0)
			tip = 1.0 - sqrt(1.0 - tip * tip)   # (a rounded end)
			var back := lerpf(-0.021, -0.031, smoothstep(0.0, 0.2, f)) + 0.034 * tip
			var edge := lerpf(0.02, 0.0455, smoothstep(0.0, 0.22, f)) - 0.042 * tip
			edge += (0.0016 if i % 2 == 0 else 0.0) * smoothstep(0.5, 0.55, f) * (1.0 - tip)
			var x := lerpf(back, edge, [0.0, 0.08, 0.5, 0.86, 1.0, 1.0][j])
			var z: float = 0.0056 * [0.0, 1.0, 0.8, 0.28, 0.0, 0.0][j] * (1.0 - 0.5 * f)
			return [Vector3(x, y, z * sg), c if j < 3 else Color(0.97, 0.98, 1.0, 0.0), Vector2(y, x)], sg < 0.0, 0.5)


static func spatula(k: Dictionary, L := 1.0) -> void:
	_handle(k, L * 0.49, 0.042, [[Vector3(0, L * 0.54, 0.016), 0.0155, 0.008], [Vector3(0, L * 0.585, 0.042), 0.019, 0.0068], [Vector3(0, L * 0.62, 0.051), 0.03, 0.005], [Vector3(0, L * 0.66, 0.0505), 0.034, 0.0025]])
	# the blade: a broad leaf, one edge toothed for cutting, three hearts pierced down its middle
	var out := []
	for i in 13:   # up the plain side
		var t := i / 12.0
		out.append(Vector2(-(0.03 + 0.094 * sin(PI * pow(t, 0.62)) * (1.0 - 0.16 * t)) * (1.0 - smoothstep(0.82, 1.0, t)) - 0.0, L * lerpf(0.625, 1.0, t)))
	for i in 25:   # and down the toothed one
		var t := 1.0 - (i + 1) / 26.0
		var x := (0.03 + 0.094 * sin(PI * pow(t, 0.62)) * (1.0 - 0.16 * t)) * (1.0 - smoothstep(0.82, 1.0, t))
		out.append(Vector2(x + (0.0045 if i % 2 == 0 and t > 0.18 and t < 0.86 else 0.0), L * lerpf(0.625, 1.0, t)))
	var c := Color(SILVER.r, SILVER.g, SILVER.b, 0.35)
	plate_cut_in(FK.s(k, "x_steel"), out, 0.0024, Transform3D(Basis(), Vector3(0, 0, 0.0505)), c)
	for i in 3:   # an engraved line of hearts
		var y := L * (0.725 + 0.06 * i)
		var hp := []
		for j in 17:
			var a := TAU * j / 16.0
			hp.append(Vector3(pow(sin(a), 3.0) * 0.017, y + (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 16.0 * 0.017, 0.0532))
		FK.sweep(FK.s(k, "x_steel"), hp, hp.map(func(_p): return 0.0014), Color(SILVER.r, SILVER.g, SILVER.b, 1.0).darkened(0.15), 4, 0.1, Vector3(0, 0, 1), false)


# plate_cut for steel: its UVs in metres, up it and across.
static func plate_cut_in(st: SurfaceTool, pts: Array, half: float, xf: Transform3D, col: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
	for sg: float in [1.0, -1.0]:
		FK.grp(st, 0.4)
		for t in range(0, tris.size(), 3):
			var q := []
			for j in 3:
				var p: Vector2 = pts[tris[t + j]]
				q.append([xf * Vector3(p.x, p.y, half * sg), col, Vector2(p.y, p.x)])
			FK.tri(st, q[0], q[1], q[2], xf.basis * Vector3(0, 0, sg))
	var area := 0.0
	for i in pts.size():
		area += (pts[i] as Vector2).cross(pts[(i + 1) % pts.size()])
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var o := Vector2(b.y - a.y, a.x - b.x) * signf(area)
		FK.grp(st, 0.4)
		FK.quad(st, [xf * Vector3(a.x, a.y, -half), col, Vector2(a.y, a.x)], [xf * Vector3(b.x, b.y, -half), col, Vector2(b.y, b.x)], [xf * Vector3(b.x, b.y, half), col, Vector2(b.y, b.x)], [xf * Vector3(a.x, a.y, half), col, Vector2(a.y, a.x)], xf.basis * Vector3(o.x, o.y, 0))


# A ladle as it lies: its bowl on the table, mouth up, the handle rising away along -x to a hooked end.
static func ladle(k: Dictionary) -> void:
	var c := Color(SILVER.r, SILVER.g, SILVER.b, 1.0)
	FK.turn(FK.s(k, "x_steel"), FK.curve([[0.0, 0.0, c], [0.05, 0.002], [0.1, 0.018], [0.147, 0.066], [0.167, 0.128], [0.173, 0.163], [0.178, 0.1705], [0.176, 0.1745], [0.168, 0.172], [0.163, 0.155], [0.156, 0.12], [0.137, 0.07], [0.093, 0.025], [0.045, 0.009], [0.0, 0.007]], 2), 48, 0.2)
	bar(k, [[Vector3(-0.158, 0.12, 0), 0.024, 0.004], [Vector3(-0.176, 0.165, 0), 0.023, 0.0065], [Vector3(-0.215, 0.215, 0), 0.017, 0.0078], [Vector3(-0.34, 0.288, 0), 0.0155, 0.008], [Vector3(-0.52, 0.364, 0), 0.02, 0.008], [Vector3(-0.68, 0.422, 0), 0.028, 0.009], [Vector3(-0.77, 0.451, 0), 0.031, 0.0088],
			[Vector3(-0.812, 0.45, 0), 0.028, 0.008], [Vector3(-0.83, 0.426, 0), 0.02, 0.0065], [Vector3(-0.82, 0.397, 0), 0.007, 0.0045]], Vector3(0, 0, 1), 1.0, 4, 14)


# ---------------------------------------------------------------- fruit, snow, macarons, stone

static func apple(k: Dictionary) -> void:
	var red := Color(0.72, 0.05, 0.06)
	var prof := FK.curve([[0.0, 0.03, red], [0.022, 0.017], [0.052, 0.004], [0.088, 0.018], [0.114, 0.056], [0.1265, 0.105], [0.1275, 0.142], [0.12, 0.184], [0.1, 0.22], [0.07, 0.241], [0.042, 0.238], [0.019, 0.22], [0.0, 0.205]], 3)
	FK.turn(FK.s(k, "x_apple"), prof, 44, 0.31, func(v: float, a: float) -> float:
		return 1.0 + 0.035 * cos(a * 5.0 + 0.6) * (1.0 - 0.7 * sin(PI * v)) + 0.018 * sin(a * 2.0 + 1.0), func(v: float, a: float) -> float: return 0.005 * cos(a * 5.0 + 0.6) * smoothstep(0.6, 0.85, v))
	FK.sweep(FK.s(k, "x_moist"), [Vector3(0, 0.2, 0), Vector3(0.002, 0.232, 0), Vector3(0.009, 0.258, 0.003), Vector3(0.021, 0.279, 0.006), Vector3(0.024, 0.2845, 0.0065)], [0.0045, 0.0042, 0.0046, 0.006, 0.0066], [Color(0.36, 0.3, 0.12, 0.1), Color(0.35, 0.23, 0.11, 0.1), Color(0.33, 0.2, 0.09, 0.1), Color(0.3, 0.18, 0.09, 0.1), Color(0.45, 0.3, 0.17, 0.1)], 9, 0.2)
	FF.leaf(k, Vector3(0.0075, 0.255, 0.002), Vector3(0.9, 0.45, -0.4).normalized(), Vector3(-0.2, 1, 0.1).normalized(), 0.098, 0.052, Color(0.26, 0.5, 0.13, 0.08), 0.75, 0.35, 0.003, 9, 6, 0.3)


# A macaron lying on its back round y: two satin shells, their frilled feet, the filling between.
static func macaron(k: Dictionary, xf: Transform3D, shell: Color, fill: Color, seed := 0.1, n := 18, back := true) -> void:
	var s1 := Color(shell.r, shell.g, shell.b, 1.0)
	var ft := Color(shell.r, shell.g, shell.b, 0.5).lightened(0.1)
	ft.a = 0.5
	var fl := Color(fill.r, fill.g, fill.b, 0.0)
	var prof := ([[0.0, 0.0, s1], [0.02, 0.0]] if back else [[0.021, 0.0, s1]]) + [[0.0305, 0.0035], [0.0335, 0.0075], [0.0355, 0.0095, ft], [0.0335, 0.0118], [0.0312, 0.0125, fl], [0.0322, 0.015], [0.0312, 0.0175], [0.0335, 0.0182, ft], [0.0355, 0.0205], [0.0335, 0.0225, s1], [0.0305, 0.0265], [0.02, 0.0298], [0.0, 0.0308]]
	FK.into(FK.s(k, "x_macaron"), xf, func(t: SurfaceTool) -> void:
		FK.turn(t, prof, n, seed, func(v: float, a: float) -> float: return 1.0 + 0.022 * sin(a * float(n) * 0.5 + 0.4) * exp(-pow((v - 0.5) / 0.14, 2.0))))


# The tower: a china stand with a gilt rim, a sugar cone, macarons in rings round it, a rose on top.
static func macaron_tower(k: Dictionary) -> void:
	var shells := [[Color(0.96, 0.6, 0.71), Color(0.98, 0.93, 0.9)], [Color(0.68, 0.84, 0.55), Color(0.98, 0.95, 0.86)], [Color(0.77, 0.66, 0.93), Color(0.97, 0.92, 0.95)], [Color(0.99, 0.85, 0.45), Color(0.99, 0.95, 0.84)], [Color(0.57, 0.77, 0.95), Color(0.98, 0.97, 0.94)], [Color(0.52, 0.3, 0.19), Color(0.33, 0.19, 0.11)]]
	var r0 := 0.2
	var r1 := 0.04
	var y0 := 0.025
	var y1 := 0.74
	FK.turn(FK.s(k, "x_moist"), [[r0 - 0.016, y0, Color(0.97, 0.9, 0.89, 0.3)], [r1 - 0.008, y1 - 0.02], [0.0, y1 - 0.006]], 28, 0.1)
	var slope := atan2(r0 - r1, y1 - y0)
	var c := 0
	var rings := [[0.045, 10], [0.165, 8], [0.285, 7], [0.4, 6], [0.51, 5], [0.612, 4]]
	for q in rings.size():
		var y: float = y0 + float(rings[q][0])
		var n: int = rings[q][1]
		var r := lerpf(r0, r1, (y - y0) / (y1 - y0)) - 0.016
		var big := 1.62 - 0.05 * q
		for i in n:
			var a := TAU * (i + 0.5 * (q % 2)) / n
			var o := Vector3(cos(a), 0, sin(a))
			var up := (o * cos(slope) + Vector3.UP * sin(slope)).normalized()
			var side := Vector3.UP.cross(o).normalized()
			var sh: Array = shells[(c + q) % shells.size()]
			macaron(k, Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3.ONE * big), o * r + Vector3(0, y, 0)), sh[0], sh[1], 0.05 * (c % 17), 12, false)
			c += 1
	macaron(k, Transform3D(Basis().scaled(Vector3.ONE * 1.5), Vector3(0, y1 - 0.014, 0)), shells[0][0], shells[0][1], 0.4, 20)


# The catapult's stone: hewn roughly round, a flat or two on it, r its radius.
static func boulder(k: Dictionary, r := 0.64) -> void:
	var cuts := []
	for i in 14:
		var y := FK.CP._h(i * 1.7 + 0.2) * 2.0 - 1.0
		var a := FK.CP._h(i * 5.3 + 1.1) * TAU
		var q := sqrt(1.0 - y * y)
		cuts.append([Vector3(q * cos(a), y, q * sin(a)), 0.87 + 0.09 * FK.CP._h(i * 9.1)])
	var lat := 34
	var lon := 52
	FK.sheet(FK.s(k, "x_stone"), lat, lon, func(i: int, j: int) -> Array:
		var th := PI * i / lat
		var a := TAU * (j % lon) / lon
		var d := Vector3(cos(a) * sin(th), -cos(th), sin(a) * sin(th))
		var g := 1.0 + 0.05 * FF._wave(d * 1.2, 2.0) + 0.02 * sin(d.x * 11.0 + d.y * 7.0) * cos(d.z * 9.0)
		for c: Array in cuts:   # (each flat worked down softly: no hard facets)
			var t := (d * g).dot(c[0])
			var over := t - float(c[1])
			if over > -0.05:
				g -= smoothstep(-0.05, 0.05, over) * maxf(over + 0.02, 0.0) * 0.9
		g += 0.006 * sin(d.x * 31.0 + d.z * 17.0) * cos(d.y * 27.0)
		var p := d * g * r
		p.y = maxf(p.y, -r * 0.975)
		return [p + Vector3.UP * r, Color(0.5, 0.48, 0.45), Vector2(float(j) / lon, float(i) / lat)], true, 0.3)
