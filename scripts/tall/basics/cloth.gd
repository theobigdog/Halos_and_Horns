# The basics' sewing room (Dec 22, RL #5): the shared builders for plain clothes and their one shader. A piece (tee_angel.gd
# and the others) is a short list of options over these; cut.gd gives each body's shape, fit.gd settles a top over
# whatever lower is worn with it. More versions: copy a piece, change its options.
#   top(sk, prefix, skin_hex, o)      a T-shirt ("cut": "tee") or a hoodie ("cut": "hoodie") on the body sk is getting
#   bottom(sk, prefix, skin_hex, o)   jeans ("cut": "jeans") or shorts ("cut": "shorts"), with what is on the feet
# TEE, HOODIE, JEANS and SHORTS below list every option with its default.
# The cloth is geometry, not paint: a top is one skin of cloth lying on the shoulders that hangs from the chest and the
# shoulder blades (Shell), its folds, hems, collar, hood and pocket all shaped. Everything is a smooth function of position
# (no RNG), the same mesh on every screen. Model space at rest (tall_kit.gd), skinned by the body's own rule.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Cut = preload("res://scripts/tall/basics/cut.gd")
const Fit = preload("res://scripts/tall/basics/fit.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")

# What a vertex is made of (CUSTOM0.w).
const P_JERSEY := 0.0
const P_RIB := 1.0
const P_FLEECE := 2.0
const P_DENIM := 3.0
const P_TWILL := 4.0
const P_CORD := 5.0
const P_METAL := 6.0
const P_CANVAS := 7.0
const P_RUBBER := 8.0
const P_LACE := 9.0
const P_SOCK := 10.0

const TEE := {
	"cut": "tee",
	"cloth": "#f4ecdc",          # the body and sleeves
	"rib": "",                   # the collar's band ("": as the cloth)
	"stitch": "",                # the hems' thread ("": the cloth, a little darker)
	"hem": 1.085,                # the hem's height (the waistbands top out at 1.29 .. 1.42)
	"sleeve": 0.47,              # where the sleeves end along the arm (the elbow is 0.63)
	"ease": 0.013,               # how far the cloth stands off the body
	"sleeve_ease": 0.017,
	"neck": [1.857, 1.904, 1.89, 0.0],    # the collar's seam: in front, at the sides, behind, a V's depth
	"fold": 1.35,                # how deep the folds are
}
const HOODIE := {
	"cut": "hoodie",
	"cloth": "#a9cbe6",
	"rib": "",
	"stitch": "",
	"lining": "",                # inside the hood ("": the cloth, darker)
	"cord": "#f6f1e6",           # the drawstrings
	"tip": "#d9d4c8",            # their ends (metal)
	"hem": 1.095,
	"sleeve": 0.93,              # where the sleeve meets its cuff
	"ease": 0.021,
	"sleeve_ease": 0.02,
	"neck": [1.862, 1.897, 1.884, 0.024],
	"pocket": true,
	"hood": 1.0,                 # the hood's size
	"fold": 1.0,
}
const JEANS := {
	"cut": "jeans",
	"cloth": "#8fb0cf",
	"worn": "",                  # the faded thighs and knees ("": the cloth, lighter)
	"stitch": "#e2c38c",
	"weave": "denim",            # or "twill"
	"metal": "#c9b083",          # the button and rivets
	"hem": 0.1,
	"turnup": 0.0,               # a turned-up cuff this deep (0: none)
	"turnup_col": "#dbe6ee",
	"ease": 0.016,               # room at the knee
	"feet": "sneaker",           # "sneaker", "sandal" or "bare"
	"shoe": "#f5f2ea", "toe": "", "sole": "#fbfaf6", "lace": "#ffffff",   # ("toe": as the sole)
	"sock": "#f7f5ef", "sock_top": 0.19,
	"strap": "#8a6a48", "footbed": "#b08f66",                             # sandals
	"tail": null,                # demons: {} or demon_tail.gd's keys, over TAIL below
}
const SHORTS := {
	"cut": "shorts",
	"hem": 0.6,
	"ease": 0.024,
	"weave": "twill",
}
# A plain demon tail in the wearer's own skin, out from under a shirt's hem (men and women; the demon starters' body has its own).
const TAIL := {
	"pts": [Vector3(0, 1.13, -0.09), Vector3(0, 1.075, -0.17), Vector3(-0.02, 0.975, -0.25), Vector3(-0.06, 0.86, -0.3), Vector3(-0.115, 0.77, -0.31), Vector3(-0.175, 0.725, -0.285), Vector3(-0.225, 0.74, -0.245), Vector3(-0.25, 0.8, -0.22)],
	"r": [[0.0, 0.023], [0.3, 0.016], [1.0, 0.009]],
	"sides": 8, "n": 24,
	"part": DT.P_GLOSS,
	"col": "#ffffff", "col2": "#ffffff",
	"tip": ["spade", 1.4, "#3a1210", DT.P_GLOSS],
	"swish": 1.0, "stiff": 1.0,
}

static var _cache := {}


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func col(c, other := Color.WHITE) -> Color:
	return other if c is String and c == "" else Color(c)


static func mat(stitch: Color) -> ShaderMaterial:
	return K.material("basics_cloth", SHADER, {"stitch_col": Vector3(stitch.r, stitch.g, stitch.b)})


# ================================================================ a grid of cloth

# rows of points (all as long), joined; wrap: each row's end meets its start (its first column is repeated at the end, so
# UV runs on). uv(i, j) and uv2(i, j) -> Vector2, tint(i, j) -> Color (a: how open to the light), part(i) -> its cloth.
# Faces turn toward out(p), decided once for the whole sheet: a hem's turned-in lip keeps facing its own way.
static func sheet(b, rows: Array, wrap: bool, out: Callable, uv: Callable, uv2: Callable, tint: Callable, part: Callable) -> int:
	var n: int = rows[0].size()
	var cols := n + 1 if wrap else n
	var base: int = b.v.size()
	for i in rows.size():
		var pt: float = part.call(i)
		for j in cols:
			b.paint(tint.call(i, j), pt)
			b.add(rows[i][j % n], uv.call(i, j), uv2.call(i, j))
	var vote := 0.0
	for i in range(0, rows.size() - 1):
		for j in range(0, cols - 1, 3):
			var a: Vector3 = b.v[base + i * cols + j]
			var nn: Vector3 = ((b.v[base + (i + 1) * cols + j] as Vector3) - a).cross((b.v[base + i * cols + j + 1] as Vector3) - a)
			vote += signf(nn.dot(out.call(a))) * nn.length()
	for i in rows.size() - 1:
		for j in cols - 1:
			var a := base + i * cols + j
			var a1 := a + 1
			var c := a + cols
			var c1 := c + 1
			# (Godot's front is clockwise seen from outside)
			if vote > 0.0:
				b.idx.append_array([a, a1, c1, a, c1, c])
			else:
				b.idx.append_array([a, c1, a1, a, c, c1])
	return base


static func flat2(_i: int, _j: int) -> Vector2:
	return Vector2(1.0, 1.0)


# ================================================================ the hanging body of a top

# Loose cloth on a body: over the shoulders it lies on the skin (`lie` off it); from the armpits down it hangs from the
# chest, the bust and the shoulder blades, never drawing in faster than `fall`, over the hips and thighs, in folds.
class Shell:
	const TOP := 1.72            # hanging below this,
	const FREE := 1.6            # all of it from here
	const DY := 0.01
	var c                        # the Cut
	var o := {}
	var hem := 1.085
	var lie := 0.0065
	var hoodie := false
	var y_lo := 1.0
	var r := []                  # [height][direction] radii round (0, AXIS_Z)
	var folds := []              # [th, y it starts at, how deep, how wide, slant]
	var tucks := []              # [th, y, how deep, half its length round, half its height, tilt]

	func _init(cut, opts: Dictionary) -> void:
		c = cut
		o = opts
		hem = float(o["hem"])
		hoodie = str(o["cut"]) == "hoodie"
		if hoodie:
			lie = 0.0095
		y_lo = hem - 0.03
		_hang()
		_fold()

	func _hang() -> void:
		var n: int = Cut.NTH
		var ny := int(ceil((TOP + 0.02 - y_lo) / DY)) + 1
		var ease := float(o["ease"])
		var prev := PackedFloat32Array()
		var rows := []
		for i in ny:
			var y := TOP + 0.02 - i * DY
			var s: Array = c.slice(y)
			var row := PackedFloat32Array()
			for k in n:
				var th := TAU * k / n
				# (how fast it may draw in as it falls, in metres a metre: straightest behind and over a bust)
				var fall := lerpf(0.24, 0.17, maxf(cos(th), 0.0)) if c.kind == "woman" else 0.2
				if hoodie:
					fall *= 0.6
				var e := ease * (0.75 + 0.25 * absf(sin(th))) * lerpf(0.55, 1.0, smoothstep(1.7, 1.55, y))
				var v := maxf(float(s[1][k]) * 0.75 + float(s[0][k]) * 0.25, float(s[0][k])) + e
				if i > 0:
					v = maxf(v, prev[k] - fall * DY)
				row.append(v)
			prev = row
			rows.append(row)
		# cloth pulled between the chest and the hips bridges the waist part of the way
		var span := 0.6 if hoodie else 0.38
		var i0 := int((TOP + 0.02 - 1.62) / DY)
		for k in n:
			var best := i0
			var i := i0
			while i < ny - 1:
				var steep := -INF
				best = i + 1
				for q in range(i + 1, ny):
					var sl := (float(rows[q][k]) - float(rows[i][k])) / (q - i)
					if sl > steep:
						steep = sl
						best = q
				for q in range(i + 1, best):
					var chord := lerpf(rows[i][k], rows[best][k], float(q - i) / (best - i))
					rows[q][k] = lerpf(rows[q][k], chord, span)
				i = best
		# smoothed round and down, then never closer than a little off the body
		for pass_n in 2:
			var out := []
			for i in ny:
				var row := PackedFloat32Array()
				for k in n:
					var m := 0.0
					var w := 0.0
					for di in range(-3, 4):
						var ri: PackedFloat32Array = rows[clampi(i + di, 0, ny - 1)]
						for dk in [-2, -1, 0, 1, 2]:
							var ww: float = (4.0 - absf(di)) * (3.0 - absf(dk))
							m += ri[posmod(k + dk, n)] * ww
							w += ww
					row.append(m / w)
				out.append(row)
			rows = out
		for i in ny:
			var y := TOP + 0.02 - i * DY
			var s: Array = c.slice(y)
			for k in n:
				rows[i][k] = maxf(rows[i][k], float(s[0][k]) + lie)
		r = rows

	func _fold() -> void:
		var k := float(o["fold"])
		var seed := 3.7 if hoodie else 1.3
		var n := 9 if hoodie else 12
		for i in n:
			var h1 := K.hash1(seed + i * 1.37)
			var h2 := K.hash1(seed + i * 2.71 + 9.0)
			var h3 := K.hash1(seed + i * 5.13 + 4.0)
			var th := TAU * (i + 0.7 * (h1 - 0.5)) / n
			# (long falls: deeper at the sides and behind than over the belly)
			var side := absf(sin(th))
			var back := maxf(-cos(th), 0.0)
			var deep := (0.005 + 0.0085 * maxf(side, back)) * (0.55 + 0.6 * h2)
			folds.append([th, 1.42 + 0.17 * h3, deep * k * (0.8 if hoodie else 1.0), 0.13 + 0.09 * h1, 0.35 * (h2 - 0.5)])
		# creases drawn across: at the waist's sides and behind, and slanting in from under each arm
		for s: float in [-1.0, 1.0]:
			var q := 0.03 if s > 0.0 else 0.0
			tucks.append([s * 1.62, 1.555 - q, 0.0065 * k, 0.5, 0.016, -0.075 * s])
			tucks.append([s * 1.45, 1.485 - q, 0.006 * k, 0.55, 0.015, -0.1 * s])
			tucks.append([s * 1.75, 1.40 + q * 0.6, 0.007 * k, 0.48, 0.017, 0.05 * s])
			tucks.append([s * 1.5, 1.325 + q, 0.0055 * k, 0.55, 0.015, -0.055 * s])
			# (from under the arm across the chest, and down from the shoulder blade)
			tucks.append([s * 0.95, 1.665 - q * 0.6, 0.0045 * k, 0.42, 0.017, 0.11 * s])
			tucks.append([s * 0.8, 1.6 + q * 0.4, 0.004 * k, 0.45, 0.018, 0.15 * s])
			tucks.append([s * 2.2, 1.63 - q, 0.005 * k, 0.45, 0.018, -0.12 * s])
			tucks.append([s * 2.45, 1.435 - q, 0.006 * k, 0.42, 0.016, 0.06 * s])
			tucks.append([s * 2.3, 1.355 + q * 0.5, 0.0055 * k, 0.5, 0.015, -0.04 * s])

	# How far out the folds stand at (y, th).
	func fold(y: float, th: float) -> float:
		var out := 0.0
		for f: Array in folds:
			var y0: float = f[1]
			if y >= y0:
				continue
			var d := wrapf(th - float(f[0]) - float(f[4]) * (y0 - y), -PI, PI) / float(f[3])
			if absf(d) < 2.5:
				# (a fold's one side is steeper than its other)
				d *= 1.0 + 0.35 * signf(d) * signf(float(f[4]) + 0.001)
				out += float(f[2]) * smoothstep(y0, y0 - 0.34, y) * exp(-d * d)
		for t: Array in tucks:
			var dt := wrapf(th - float(t[0]), -PI, PI)
			var e := dt / float(t[3])
			if absf(e) < 2.0:
				var dy := (y - float(t[1]) - float(t[5]) * dt - 0.02 * e * e) / float(t[4])
				if absf(dy) < 2.5:
					out += float(t[2]) * exp(-dy * dy) * exp(-e * e * e * e)
		return out

	func radius(y: float, th: float) -> float:
		var fy := clampf((TOP + 0.02 - y) / DY, 0.0, r.size() - 1.001)
		var fa := fposmod(th, TAU) / TAU * Cut.NTH
		var i := int(fy)
		var k := int(fa)
		var ty := fy - i
		var ta := fa - k
		var r0: PackedFloat32Array = r[i]
		var r1: PackedFloat32Array = r[i + 1]
		var k0 := k % Cut.NTH
		var k1 := (k + 1) % Cut.NTH
		var v := lerpf(lerpf(r0[k0], r0[k1], ta), lerpf(r1[k0], r1[k1], ta), ty)
		var f := fold(y, th)
		if hoodie:
			# the ribbed band draws in; the fleece above it bags out over it
			var band := hem + RIB_H
			var hug := smoothstep(band + 0.03, band - 0.004, y)
			var s: Array = c.slice(y)
			var body := lerpf(float(s[1][k0]), float(s[1][k1]), ta)
			v = lerpf(v + f, minf(v, body + 0.0135), hug)
			v += (0.0075 + 0.0035 * sin(th * 7.0 + 1.3 * sin(th * 2.0 + 0.6))) * GK.g(y - band - 0.036, 0.03) * (1.0 - hug * 0.8)
			return v
		return v + f

	# The point `e` out from the shell at (y, direction th), below FREE.
	func at_th(y: float, th: float, e := 0.0) -> Vector3:
		var rr := radius(y, th) + e
		return Vector3(sin(th) * rr, y, Cut.AXIS_Z + cos(th) * rr)

	# The point `e` out from the shell at (y, a: the torso's own angle).
	func at(y: float, a: float, e := 0.0) -> Vector3:
		var k := smoothstep(TOP, FREE, y)
		var p := Vector3.ZERO
		if k < 1.0:
			p = c.torso(y, a, 0.0)
			var n: Vector3 = c.torso_n(y, a)
			var f := fold(y, atan2(p.x, p.z - Cut.AXIS_Z)) if y < 1.84 else 0.0
			p += n * (lie + e - c.dip(y, a) + f + yoke(p, n))
			if k <= 0.0:
				return p
		var q0: Vector3 = c.torso(maxf(y, 1.45), a)
		var q := at_th(y, atan2(q0.x, q0.z - Cut.AXIS_Z), e)
		return q if k >= 1.0 else p.lerp(q, k)

	# Over the dip between the neck and the shoulder the cloth is pulled straight: how far up it stands at p (n: which way
	# the body faces there).
	func yoke(p: Vector3, n: Vector3) -> float:
		return (0.0105 if hoodie else 0.0085) * GK.g(absf(p.x) - 0.155, 0.045) * smoothstep(0.35, 0.8, n.y)

	# The direction th of the torso's angle a down where the cloth hangs.
	func th_of(a: float) -> float:
		var q0: Vector3 = c.torso(1.45, a)
		return atan2(q0.x, q0.z - Cut.AXIS_Z)


const RIB_H := 0.044             # a hoodie's ribbed hem
const COLS := 58


static func _rows_of(sh: Shell, nl) -> Array:
	# heights from the neckline (as at the shoulder) down to the hem: the body's own rings on the shoulders, even below
	var ys := []
	var top: Array = sh.c.fig.torso_ys(1.62, 1.9035)
	for i in range(top.size() - 1, -1, -1):
		if ys.is_empty() or i == 0 or float(ys[-1]) - float(top[i]) > 0.0065 + 0.009 * smoothstep(1.88, 1.8, float(top[i])):
			ys.append(float(top[i]))
	var y := 1.62 - 0.014
	var end := sh.hem + (RIB_H if sh.hoodie else 0.0)
	var n := int(ceil((1.62 - end) / 0.0165))
	for i in range(1, n + 1):
		ys.append(lerpf(1.62, end, float(i) / n))
	return ys


# A row's height on column a: drawn down with the neckline near the top.
static func _row_y(y: float, a: float, nl) -> float:
	return y + (nl.y(a) - 1.9035) * smoothstep(1.66, 1.9035, y)


# The normals where the sleeve and the body meet, from the body itself: [vertex, normal, how much].
static func _settle(m: ArrayMesh, fix: Array) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var nv: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for f: Array in fix:
		nv[f[0]] = nv[f[0]].lerp(f[1], f[2]).normalized()
	arr[Mesh.ARRAY_NORMAL] = nv
	return Cut.packed(arr)


# The body's normal evened out up and down (cloth lies over the collarbones' little ledges, it doesn't go into them).
static func _soft_n(c, y: float, a: float) -> Vector3:
	var n := Vector3.ZERO
	for d: float in [-0.03, -0.015, 0.0, 0.015, 0.03]:
		n += c.torso_n(y + d, a)
	return n.normalized()


static func _body(b, sh: Shell, nl, tint: Color, fix: Array) -> void:
	var c = sh.c
	var ys := _rows_of(sh, nl)
	var rows := []
	var us := []
	for y: float in ys:
		var row := []
		for j in COLS:
			var a := TAU * j / COLS
			row.append(sh.at(_row_y(y, a, nl), a))
		rows.append(row)
	var part := P_FLEECE if sh.hoodie else P_JERSEY
	var parts := []
	var hems := []
	for y: float in ys:
		parts.append(part)
		hems.append(y - sh.hem if not sh.hoodie else 1.0)
	if not sh.hoodie:
		# the hem, turned up inside
		for e: Array in [[-0.0012, -0.0014], [0.0004, -0.0034], [0.018, -0.0042]]:
			var row := []
			for j in COLS:
				row.append(sh.at(sh.hem + float(e[0]), TAU * j / COLS, float(e[1])))
			rows.append(row)
			parts.append(part)
			hems.append(1.0)
	b.group()
	var shade := func(i: int, j: int) -> Color:
		if i >= ys.size():
			return Color(tint.r, tint.g, tint.b, 0.6)
		var y: float = ys[i]
		var ao := 1.0
		if y < Shell.FREE:
			var f := sh.fold(y, sh.th_of(TAU * j / COLS))
			ao = 0.8 + 0.2 * smoothstep(0.0, 0.0055, f)
			ao = lerpf(1.0, ao, smoothstep(Shell.FREE, 1.5, y))
		return Color(tint.r, tint.g, tint.b, ao)
	var base := sheet(b, rows, true, func(p: Vector3) -> Vector3: return p - Vector3(0.0, minf(p.y, 1.62), Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / COLS * 0.17, float(ys[mini(i, ys.size() - 1)])),
			func(i: int, _j: int) -> Vector2: return Vector2(float(hems[i]), 1.0), shade, func(i: int) -> float: return parts[i])
	for i in ys.size():
		var w := smoothstep(1.7, 1.76, float(ys[i])) * 0.9
		if w > 0.0:
			for j in COLS + 1:
				var a := TAU * (j % COLS) / COLS
				fix.append([base + i * (COLS + 1) + j, _soft_n(c, _row_y(ys[i], a, nl), a), w * lerpf(smoothstep(0.06, 0.11, absf(rows[i][j % COLS].x)), 1.0, smoothstep(1.78, 1.83, float(ys[i])))])
	if sh.hoodie:
		_rib_hem(b, sh, tint)


# A hoodie's ribbed hem: a snug band under the bagging fleece.
static func _rib_hem(b, sh: Shell, tint: Color) -> void:
	var rows := []
	var prof := [[RIB_H + 0.003, -0.002], [RIB_H, 0.0018], [0.003, 0.0018], [0.0, 0.0004], [0.0004, -0.0036], [0.02, -0.005]]
	for e: Array in prof:
		var row := []
		for j in COLS:
			row.append(sh.at(sh.hem + float(e[0]), TAU * j / COLS, float(e[1])))
		rows.append(row)
	b.group()
	sheet(b, rows, true, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / COLS * 0.17, float(prof[i][0])), flat2,
			func(i: int, _j: int) -> Color: return Color(tint.r, tint.g, tint.b, [0.72, 0.9, 1.0, 1.0, 0.7, 0.5][i]),
			func(_i: int) -> float: return P_RIB)


# ================================================================ sleeves

# A hoodie's sleeve folds: [along the arm from the cuff, which way round, how deep, how wide, slant]
const SLEEVE_FOLDS := [[-0.05, 0.4, 0.007, 0.011, 0.007], [-0.078, 2.6, 0.0065, 0.012, -0.009], [-0.104, -0.9, 0.006, 0.013, 0.008], [-0.14, 1.3, 0.0045, 0.014, -0.012],
		[-0.215, 1.9, 0.0045, 0.016, 0.012], [-0.262, 1.2, 0.005, 0.018, -0.014], [-0.318, 1.7, 0.005, 0.019, 0.012],
		[-0.41, -2.4, 0.005, 0.017, 0.018], [-0.5, 2.7, 0.0055, 0.018, -0.02]]


# How far a sleeve stands off the arm at (x, phi: 0 its top, PI / 2 its front).
static func _sleeve_d(sh: Shell, x: float, phi: float, side: float) -> float:
	var x1 := float(sh.o["sleeve"])
	var under := maxf(-cos(phi), 0.0)
	# (it lies on the top of the shoulder and hangs clear of the arm below)
	var room := float(sh.o["sleeve_ease"]) * (0.85 + 0.45 * under - 0.5 * maxf(cos(phi), 0.0) * smoothstep(0.62, 0.3, x))
	var k := float(sh.o["fold"])
	var d := lerpf(sh.lie, room, smoothstep(0.19, 0.4, x))
	# the slack under the arm: folds fanning out from the armpit
	d += 0.0045 * k * smoothstep(0.2, 0.3, x) * smoothstep(0.58, 0.36, x) * (0.5 + 0.5 * sin((x - 0.3) / 0.052 * TAU + 1.7 * phi * side + 0.8)) \
			* (0.35 + 0.65 * smoothstep(0.5, -0.6, cos(phi)))
	if sh.hoodie:
		var ex: float = x - sh.c.fig.ELBOW_X
		# (the elbow's crook gathers in front; soft rings along the forearm; it all piles up over the cuff)
		var crook := smoothstep(-0.5, 0.8, sin(phi))
		for f: Array in SLEEVE_FOLDS:
			var w := wrapf(phi - float(f[1]) * side, -PI, PI)
			var dx := (x - x1 - float(f[0]) - float(f[4]) * w * side) / float(f[3])
			if absf(dx) < 2.5:
				d += float(f[2]) * k * exp(-dx * dx) * (0.5 + 0.5 * cos(w)) * (0.5 + 0.5 * cos(w))
		d += 0.003 * k * g(ex, 0.06) * crook
		d += 0.0065 * g(x - (x1 - 0.03), 0.032)
		d = lerpf(d, 0.0095, smoothstep(x1 - 0.022, x1, x))
	else:
		# a tee's sleeve opens a little toward its hem and hangs in two or three soft waves
		d += 0.007 * smoothstep(0.36, x1, x) * (0.6 + 0.4 * under)
		d += 0.0026 * k * smoothstep(0.34, x1, x) * sin(phi * 3.0 + 0.7 * side)
	return d


static func _sleeve(b, sh: Shell, side: float, tint: Color, fix: Array) -> void:
	var c = sh.c
	var x1 := float(sh.o["sleeve"])
	var sides := 20 if not sh.hoodie else 18
	var xs := []
	for x: float in c.fig.arm_xs(c.fig.ARM_X0, 0.32):
		xs.append(x)
	var step := 0.0165 if not sh.hoodie else 0.017
	var n := int(ceil((x1 - 0.32) / step))
	for i in range(1, n + 1):
		xs.append(lerpf(0.32, x1, float(i) / n))
	var tab: Array = c.arm_table(side, sides)
	var rows := []
	for x: float in xs:
		var row := []
		for j in sides:
			var phi := TAU * j / sides
			var up := 0.0
			if x < 0.34:
				up = sh.yoke(c.arm(side, x, phi), Cut.arm_nrm(tab, x, j)) * smoothstep(0.34, 0.2, x)
			row.append(c.arm(side, x, phi, _sleeve_d(sh, x, phi, side) + up))
		rows.append(row)
	var hem := []
	for x: float in xs:
		hem.append(x1 - x if not sh.hoodie else 1.0)
	if not sh.hoodie:
		for e: Array in [[0.0012, -0.0014], [-0.0004, -0.0034], [-0.02, -0.0042]]:
			var row := []
			for j in sides:
				var phi := TAU * j / sides
				row.append(c.arm(side, x1 + float(e[0]), phi, _sleeve_d(sh, x1, phi, side) + float(e[1])))
			rows.append(row)
			hem.append(1.0)
	b.group()
	var part := P_FLEECE if sh.hoodie else P_JERSEY
	var seam_x := 0.262 if sh.hoodie else 0.232
	var base := sheet(b, rows, true, func(p: Vector3) -> Vector3:
			var cc: Vector3 = c.arm_c(side, maxf(absf(p.x), 0.3))
			return Vector3(0.0, p.y - cc.y, p.z - cc.z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / sides * 0.07, float(xs[mini(i, xs.size() - 1)])),
			func(i: int, _j: int) -> Vector2: return Vector2(float(hem[i]), float(xs[mini(i, xs.size() - 1)]) - seam_x),
			func(i: int, j: int) -> Color:
				if i >= xs.size():
					return Color(tint.r, tint.g, tint.b, 0.6)
				var phi := TAU * j / sides
				var x: float = xs[i]
				var d := _sleeve_d(sh, x, phi, side)
				var dd := (_sleeve_d(sh, x + 0.012, phi, side) + _sleeve_d(sh, x - 0.012, phi, side)) * 0.5 - d
				return Color(tint.r, tint.g, tint.b, clampf(1.0 - 60.0 * maxf(dd, 0.0) * smoothstep(0.26, 0.34, x), 0.72, 1.0)),
			func(_i: int) -> float: return part)
	for i in xs.size():
		var w := 1.0 - smoothstep(0.15, 0.25, float(xs[i]))
		if w > 0.0:
			for j in sides + 1:
				fix.append([base + i * (sides + 1) + j, Cut.arm_nrm(tab, xs[i], j % sides), w])
	if sh.hoodie:
		# the ribbed cuff
		var prof := [[-0.004, 0.0068], [0.0, 0.0085], [0.012, 0.0088], [0.044, 0.0072], [0.0475, 0.0052], [0.046, 0.003], [0.03, 0.0024]]
		var cr := []
		for e: Array in prof:
			var row := []
			for j in 20:
				row.append(c.arm(side, minf(x1 + float(e[0]), 0.984), TAU * j / 20.0, float(e[1])))
			cr.append(row)
		b.group()
		sheet(b, cr, true, func(p: Vector3) -> Vector3:
				var cc: Vector3 = c.arm_c(side, absf(p.x))
				return Vector3(0.0, p.y - cc.y, p.z - cc.z),
				func(i: int, j: int) -> Vector2: return Vector2(TAU * j / 20.0 * 0.045, float(prof[i][0])), flat2,
				func(i: int, _j: int) -> Color: return Color(tint.r, tint.g, tint.b, [0.7, 0.85, 1.0, 1.0, 1.0, 0.7, 0.5][i]),
				func(_i: int) -> float: return P_RIB)


# ================================================================ a crew collar

static func _crew(b, sh: Shell, nl, tint: Color) -> void:
	var c = sh.c
	var n := 42
	# [how far up the neck from the seam, how far off the skin]
	var prof := [[-0.0035, sh.lie - 0.001], [-0.001, sh.lie + 0.0016], [0.003, sh.lie + 0.0024], [0.01, sh.lie + 0.0022], [0.0155, sh.lie + 0.001], [0.0175, sh.lie - 0.0012],
			[0.0165, sh.lie - 0.0034], [0.011, 0.0008]]
	var rows := []
	for e: Array in prof:
		var row := []
		for j in n:
			var a := TAU * j / n
			row.append(c.torso(c.along(a, nl.y(a), float(e[0])), a, float(e[1])))
		rows.append(row)
	b.group()
	sheet(b, rows, true, func(p: Vector3) -> Vector3: return p - Vector3(0.0, 1.8, Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / n * 0.1, float(prof[i][0])), flat2,
			func(i: int, _j: int) -> Color: return Color(tint.r, tint.g, tint.b, [0.7, 0.85, 1.0, 1.0, 1.0, 0.9, 0.85, 0.8][i]),
			func(_i: int) -> float: return P_RIB)


# ================================================================ a hood, down

# The hood's cross-section in points of [down the body from the neck's seam, off the body]: behind the neck it stands up,
# folds over into the hood's hollow, rises to its open edge and falls down the back in a bag; on the shoulders a soft
# roll; in front it narrows to the throat. All 15 long, blended by how far round they are.
const HOOD_BACK := [[0.004, 0.004], [-0.006, 0.014], [-0.012, 0.03], [-0.004, 0.043], [0.01, 0.043], [0.019, 0.032], [0.027, 0.022], [0.039, 0.028],
		[0.047, 0.043], [0.057, 0.053], [0.075, 0.055], [0.1, 0.05], [0.126, 0.037], [0.136, 0.018], [0.128, 0.004]]
const HOOD_SIDE := [[0.004, 0.004], [-0.004, 0.012], [-0.008, 0.024], [-0.003, 0.034], [0.008, 0.036], [0.015, 0.033], [0.021, 0.0305], [0.027, 0.032],
		[0.033, 0.034], [0.041, 0.034], [0.05, 0.03], [0.058, 0.0235], [0.064, 0.016], [0.066, 0.0085], [0.061, 0.004]]
const HOOD_FRONT := [[0.003, 0.004], [-0.003, 0.008], [-0.005, 0.0135], [-0.002, 0.0185], [0.003, 0.021], [0.007, 0.0215], [0.011, 0.0215], [0.015, 0.021],
		[0.019, 0.0205], [0.023, 0.0195], [0.027, 0.0175], [0.0305, 0.0145], [0.0325, 0.0115], [0.033, 0.0075], [0.03, 0.004]]


static func _hood(b, sh: Shell, nl, tint: Color, lining: Color) -> void:
	var c = sh.c
	var size := float(sh.o["hood"])
	var n := 44
	var m := HOOD_BACK.size()
	var rows := []           # one a step round, from his left of the throat, behind, to his right
	var u := []
	for i in n + 1:
		var t := float(i) / n
		# (closer steps toward the throat's two ends)
		var tt := t + 0.035 * sin(TAU * t) * -1.0
		var a := PI * 0.5 - 0.035 - tt * (TAU - 0.05)
		var q := absf(wrapf(a + PI * 0.5, -PI, PI))       # 0 right behind .. PI the throat
		var ws := smoothstep(0.35, 1.25, q)
		var wf := smoothstep(1.75, 2.75, q)
		var end := smoothstep(0.0, 0.05, minf(t, 1.0 - t))
		var ruck := 1.0 + 0.1 * sin(q * 6.3 + 0.7) * smoothstep(0.15, 0.6, q) + 0.05 * sin(a * 11.0 + 0.4)
		var row := []
		var over := 0.004 if i > n / 2 else 0.0             # (his right front laps over his left at the throat)
		for j in m:
			var p0 := Vector2(HOOD_BACK[j][0], HOOD_BACK[j][1])
			var p := p0.lerp(Vector2(HOOD_SIDE[j][0], HOOD_SIDE[j][1]), ws).lerp(Vector2(HOOD_FRONT[j][0], HOOD_FRONT[j][1]), wf)
			p.x *= lerpf(1.0, size, 1.0 - wf)
			# (the bag's point: longest in the middle of the back)
			p.x += 0.022 * size * g(q, 0.55) * smoothstep(0.05, 0.13, p.x)
			var e := (p.y - 0.004) * ruck * lerpf(0.55, 1.0, end) + 0.004 + over * end
			var y: float = c.along(a, nl.y(a), -p.x + 0.002)
			row.append(c.torso(y, a, sh.lie - 0.004 + e))
		rows.append(row)
		u.append(a * 0.12)
	b.group()
	sheet(b, rows, false, func(p: Vector3) -> Vector3: return p - Vector3(0.0, 1.8, Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2: return Vector2(float(u[i]), 0.02 * j),
			func(_i: int, j: int) -> Vector2: return Vector2(1.0, 1.0) if j != 8 else Vector2(1.0, 1.0),
			func(i: int, j: int) -> Color:
				var t := float(i) / n
				var q := absf(t - 0.5) * 2.0
				var hollow := g(j - 5.6, 1.7) * smoothstep(0.62, 0.3, q)
				var cc := tint.lerp(lining, hollow)
				return Color(cc.r, cc.g, cc.b, clampf((1.0 - 0.25 * hollow) * (0.6 if j == 0 or j == m - 1 else (0.8 if j == 1 or j == m - 2 else 1.0)), 0.0, 1.0)),
			func(_i: int) -> float: return P_FLEECE)
	# the hood's open edge: a stitched hem rolled round its lip
	var lip := []
	for i in range(int(n * 0.16), int(n * 0.84) + 1):
		lip.append((rows[i][8] as Vector3).lerp(rows[i][9], 0.35))
	b.group()
	b.paint(Color(tint.r, tint.g, tint.b, 0.95), P_FLEECE)
	b.round_tube(lip, Vector3.UP, 4, func(t: float) -> float: return 0.0046 * smoothstep(0.0, 0.12, minf(t, 1.0 - t)) + 0.0004, true)


# ================================================================ a kangaroo pocket and drawstrings

static func _pocket(b, sh: Shell, tint: Color) -> void:
	var lo := sh.hem + RIB_H + 0.012
	var hi := lo + 0.168
	var nu := 16
	var nv := 11
	var half := func(v: float) -> float:
		return lerpf(0.128, 0.064, smoothstep(0.28, 0.93, v) * 0.85 + 0.15 * clampf((v - 0.28) / 0.72, 0.0, 1.0)) if v > 0.28 else 0.128
	var rows := []
	for i in nv + 2:
		var row := []
		var v := clampf(float(i - 1) / (nv - 1), 0.0, 1.0) if i > 0 else 0.0
		if i == nv + 1:
			v = 1.0
		var y := lerpf(lo, hi, v)
		var hw: float = half.call(v)
		for j in nu + 1:
			var s := -1.0 + 2.0 * j / nu
			var x := s * hw
			var open := smoothstep(0.25, 0.4, v) * smoothstep(1.0, 0.86, v)
			# (its slanted mouths stand open; it sags a little with what the hands leave in it)
			var e := 0.0032 + 0.0065 * open * smoothstep(0.62, 0.97, absf(s)) + 0.0045 * g(v - 0.28, 0.24) * (1.0 - 0.5 * s * s)
			if i == 0 or i == nv + 1 or ((j == 0 or j == nu) and v < 0.27):
				e = 0.0
			row.append(sh.at_th(y, x / 0.142, e))
		rows.append(row)
	b.group()
	var edge := func(i: int, j: int) -> float:
		var v := clampf(float(i - 1) / (nv - 1), 0.0, 1.0)
		var hw: float = half.call(v)
		var s := absf(-1.0 + 2.0 * j / nu)
		return minf(minf(v, 1.0 - v) * (hi - lo), (1.0 - s) * hw * 0.93)
	sheet(b, rows, false, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1),
			func(i: int, j: int) -> Vector2: return Vector2((-1.0 + 2.0 * j / nu) * 0.128, 0.0125 * i),
			func(i: int, j: int) -> Vector2: return Vector2(float(edge.call(i, j)), 1.0),
			func(i: int, j: int) -> Color:
				return Color(tint.r, tint.g, tint.b, 0.55 if i == 0 or i == nv + 1 else (0.86 if edge.call(i, j) < 0.001 else 1.0)),
			func(_i: int) -> float: return P_FLEECE)


static func _strings(b, sh: Shell, nl, cord: Color, tip: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var pts := []
		var x0 := 0.026 * side
		var a0: float = sh.c.a_at(1.84, x0)
		var y0: float = sh.c.along(a0, nl.y(a0), -0.021)
		pts.append(sh.c.torso(y0, a0, sh.lie + 0.012))
		pts.append(sh.c.torso(y0 - 0.004, a0, sh.lie + 0.0215))
		var len := 0.2 if side > 0.0 else 0.182
		for i in range(1, 8):
			var t := i / 7.0
			var y := y0 - 0.012 - len * t
			var x := x0 + side * (0.011 * t + 0.004 * sin(t * 4.0))
			var a: float = sh.c.a_at(y, x)
			var p := sh.at(y, a, 0.0045 + 0.008 * (1.0 - t) * (1.0 - t))
			pts.append(p)
		var path := K.spline(pts, 11)
		b.group()
		b.paint(Color(cord.r, cord.g, cord.b, 1.0), P_CORD)
		b.round_tube(path, Vector3.RIGHT, 5, func(_t: float) -> float: return 0.0036, true)
		var e: Vector3 = path[path.size() - 1]
		var d: Vector3 = (e - (path[path.size() - 3] as Vector3)).normalized()
		b.group()
		b.paint(Color(tip.r, tip.g, tip.b, 1.0), P_METAL)
		b.round_tube([e - d * 0.001, e + d * 0.006, e + d * 0.013, e + d * 0.018], Vector3.RIGHT, 8, func(t: float) -> float: return 0.0044 - 0.0008 * t, true)
		# (the eyelet it comes out of)
		var ring := []
		var c0: Vector3 = sh.c.torso(y0, a0, sh.lie + 0.0165)
		var nn: Vector3 = sh.c.torso_n(y0, a0)
		var sx := nn.cross(Vector3.UP).normalized()
		var up := sx.cross(nn)
		for i in 11:
			var an := TAU * i / 10.0
			ring.append(c0 + (sx * cos(an) + up * sin(an)) * 0.0056)
		b.group()
		b.round_tube(ring, nn, 4, func(_t: float) -> float: return 0.0014, false)


# ================================================================ a top

static func top(sk: Skeleton3D, prefix: String, skin_hex: String, opts: Dictionary) -> void:
	var o: Dictionary = (HOODIE if str(opts.get("cut", "tee")) == "hoodie" else TEE).merged(opts, true)
	var c = Cut.on(sk)
	var key := "%s %s" % [c.kind, str(o)]
	var nl = c.neckline(o["neck"][0], o["neck"][1], o["neck"][2], o["neck"][3])
	var cloth := col(o["cloth"])
	if not _cache.has(key):
		_cache[key] = _top_mesh(c, o, nl)
	c.put_skin_top(sk, prefix, skin_hex, nl, float(o["sleeve"]) + (0.04 if o["cut"] == "hoodie" else 0.0))
	K.put(sk, prefix + "Cloth", _cache[key], mat(col(o["stitch"], cloth.darkened(0.16))))
	Fit.attach(sk, prefix)


# A top's hem goes with the hips and thighs under it exactly as they go (so nothing comes through it), but where the body
# parts sharply down the middle the cloth is shared softly between the two sides.
static func _hem_rule(base: Callable) -> Callable:
	return func(p: Vector3) -> Dictionary:
		var w: Dictionary = base.call(p)
		var l := float(w.get("upperleg.l", 0.0))
		var r := float(w.get("upperleg.r", 0.0))
		if l + r <= 0.0 or absf(p.x) > 0.14:
			return w
		var s := smoothstep(-0.14, 0.14, p.x)
		var out := w.duplicate()
		out["upperleg.l"] = (l + r) * s
		out["upperleg.r"] = (l + r) * (1.0 - s)
		return out


static func _top_mesh(c, o: Dictionary, nl) -> ArrayMesh:
	var sh := Shell.new(c, o)
	var cloth := col(o["cloth"])
	var rib := col(o["rib"], cloth)
	var b := K.Bag.new()
	var fix := []
	b.use(_hem_rule(c.rule()))
	_body(b, sh, nl, cloth, fix)
	if sh.hoodie and o["pocket"]:
		_pocket(b, sh, cloth)
	b.use(c.rule())
	for side: float in [-1.0, 1.0]:
		_sleeve(b, sh, side, cloth, fix)
	if sh.hoodie:
		_hood(b, sh, nl, cloth, col(o["lining"], cloth.darkened(0.3)))
		_strings(b, sh, nl, col(o["cord"]), col(o["tip"]))
	else:
		_crew(b, sh, nl, rib)
	return _settle(b.commit(), fix)


# ================================================================ bottoms

# A narrow strip of cloth sewn on along `pts` (each with its outward normal): a pocket's edge, a fly, a belt loop.
# w wide, th thick; stitched along both sides.
static func ribbon(b, pts: Array, outs: Array, w: float, th: float, tint: Color, part: float, sewn := true) -> void:
	var rows := []
	var len := 0.0
	var ls := []
	for i in pts.size():
		var t: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var n: Vector3 = outs[i]
		var s := t.cross(n).normalized() * w * 0.5
		var p: Vector3 = pts[i]
		if i > 0:
			len += p.distance_to(pts[i - 1])
		ls.append(len)
		var end := 0.15 if i == 0 or i == pts.size() - 1 else 1.0
		rows.append([p - s - n * 0.001, p - s * 0.9 + n * th * end, p + n * th * 1.1 * end, p + s * 0.9 + n * th * end, p + s - n * 0.001])
	b.group()
	sheet(b, rows, false, func(p: Vector3) -> Vector3: return outs[0] if pts.size() < 3 else _near(pts, outs, p),
			func(i: int, j: int) -> Vector2: return Vector2(w * j / 4.0, float(ls[i])),
			func(_i: int, j: int) -> Vector2: return Vector2([0.0, 0.0012, 0.0035 if w < 0.008 else 0.0058, 0.0012, 0.0][j] if sewn else 1.0, 1.0),
			func(_i: int, j: int) -> Color: return Color(tint.r, tint.g, tint.b, 0.72 if j == 0 or j == 4 else 1.0),
			func(_i: int) -> float: return part)


static func _near(pts: Array, outs: Array, p: Vector3) -> Vector3:
	var best := INF
	var o := Vector3.UP
	for i in pts.size():
		var d: float = (pts[i] as Vector3).distance_squared_to(p)
		if d < best:
			best = d
			o = outs[i]
	return o


# Points on the hips along [[y, x], ...] (x across, + his left; behind: at the back), smoothed, `d` off the body.
static func _on_hips(c, line: Array, d: float, n: int, behind := false) -> Array:
	var flat := []
	for e: Array in line:
		flat.append(Vector3(e[1], e[0], 0.0))
	var pts := []
	var outs := []
	for q: Vector3 in K.spline(flat, n):
		var a: float = c.a_at(q.y, q.x, behind)
		pts.append(c.torso(q.y, a, d))
		outs.append(c.torso_n(q.y, a))
	return [pts, outs]


static func _weave(o: Dictionary) -> float:
	return P_DENIM if str(o["weave"]) == "denim" else P_TWILL


static func _hips(b, c, o: Dictionary, tint: Color, worn: Color) -> void:
	var part := _weave(o)
	var top: float = c.jeans_top
	var d: float = c.jeans_d
	b.group()
	b.paint(tint, part)
	var at: int = c.hips(b, d, top - 0.004, 34 if c.kind == "woman" else 38)
	# Every upper has its own hips under these, down to the same crotch: lowest down the cloth stands off further, and hangs
	# lower between the legs, so they never come through; it also laps over the thighs in one clean fold.
	# Each point moves with the body's own point under it (not with where it was moved to: at the groin that is another
	# thigh's share, and a sprint's lifted knee opened it).
	var skin := K.Bag.new()
	skin.use(c.rule())
	c.hips(skin, 0.0008, top - 0.004, 34 if c.kind == "woman" else 38)
	var rule: Callable = c.rule()
	var same: bool = skin.v.size() == b.v.size() - at
	for i in range(at, b.v.size()):
		var p: Vector3 = b.v[i]
		if same:
			var q: Vector3 = skin.v[i - at]
			b.rules.append(func(_p: Vector3) -> Dictionary: return rule.call(q))
			b.wfn[i] = b.rules.size() - 1
		var low := smoothstep(1.12, 1.02, p.y)
		if low > 0.0:
			var r := Vector2(p.x, p.z - Cut.AXIS_Z)
			r += r.normalized() * minf(r.length() * 0.2, 0.006) * low
			b.v[i] = Vector3(r.x, p.y - 0.016 * smoothstep(1.08, 0.98, p.y) * smoothstep(0.17, 0.12, absf(p.x)) * lerpf(1.0, smoothstep(0.1, 0.05, absf(p.x)) * 0.7, smoothstep(0.0, -0.05, p.z)), r.y + Cut.AXIS_Z)
	for i in range(at, b.v.size()):
		var p: Vector3 = b.v[i]
		var a := atan2(p.z - Cut.AXIS_Z, p.x)
		b.uv[i] = Vector2(a * 0.17, p.y)
		# plain seams: down each side, the middle of the back and the front
		var s := minf(minf(absf(a), PI - absf(a)) * 0.19, absf(absf(a) - PI * 0.5) * 0.12)
		b.uv2[i] = Vector2(1.0, s if s < 0.03 else 1.0)
		var seat := smoothstep(-0.03, -0.1, p.z) * g(p.y - 1.08, 0.09) * smoothstep(0.02, 0.06, absf(p.x))
		var thigh := smoothstep(0.03, 0.09, p.z) * smoothstep(1.16, 1.02, p.y) * smoothstep(0.03, 0.08, absf(p.x))
		var cc := tint.lerp(worn, clampf(0.4 * seat + 0.55 * thigh, 0.0, 1.0))
		b.col[i] = Color(cc.r, cc.g, cc.b, 1.0 - 0.3 * smoothstep(1.03, 0.97, p.y) * smoothstep(0.07, 0.0, absf(p.x)))
	# the waistband
	var bh := 0.036
	var bd: float = d + c.waist_out
	var prof := [[-0.0012 - bh, d - 0.001], [-bh, bd], [-bh * 0.55, bd + 0.0006], [-0.004, bd + 0.0002], [-0.0008, bd - 0.0012], [0.0, bd - 0.0032], [-0.004, d - 0.004], [-0.02, d - 0.0055]]
	var rows := []
	var n := 42
	for e: Array in prof:
		var row := []
		for j in n:
			var a := TAU * j / n
			row.append(c.torso(top + float(e[0]) - 0.012 * maxf(sin(a), 0.0) * (0.0 if c.demon() else 1.0) * 0.5, a, maxf(float(e[1]), 0.0006)))
		rows.append(row)
	b.group()
	sheet(b, rows, true, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / n * 0.17, float(prof[i][0])),
			func(i: int, _j: int) -> Vector2: return Vector2([0.0, 0.001, 0.016, 0.004, 0.0012, 0.0, 1.0, 1.0][i], 1.0),
			func(i: int, _j: int) -> Color: return Color(tint.r, tint.g, tint.b, [0.6, 0.85, 1.0, 1.0, 1.0, 0.9, 0.6, 0.5][i]),
			func(_i: int) -> float: return part)
	var y0 := top - bh - 0.004
	# the fly, the slanted front pockets, the yoke behind
	var fl := _on_hips(c, [[y0, 0.019], [y0 - 0.05, 0.0195], [y0 - 0.105, 0.017], [y0 - 0.13, 0.008], [y0 - 0.138, 0.0]], d + 0.0002, 14)
	ribbon(b, fl[0], fl[1], 0.007, 0.0008, tint, part)
	for s: float in [-1.0, 1.0]:
		var hw: float = c.torso(y0 - 0.09, 0.0).x
		var pk := _on_hips(c, [[y0 + 0.002, 0.083 * s], [y0 - 0.03, 0.094 * s], [y0 - 0.062, 0.118 * s], [y0 - 0.086, (hw * 0.93) * s]], d + 0.0004, 12)
		ribbon(b, pk[0], pk[1], 0.0115, 0.0022, tint, part)
		var yk := _on_hips(c, [[y0 - 0.05, 0.002 * s], [y0 - 0.036, 0.06 * s], [y0 - 0.026, hw * 0.92 * s]], d + 0.0002, 12, true)
		ribbon(b, yk[0], yk[1], 0.0075, 0.0009, tint, part)
		_back_pocket(b, c, o, s, y0 - 0.066, d, tint, worn)
		if str(o["cut"]) == "jeans" or str(o["weave"]) == "denim":
			for q: Array in [[pk[0][1], pk[1][1]], [pk[0][10], pk[1][10]]]:
				_rivet(b, q[0], q[1], 0.0034, col(o["metal"]), 0.0024)
	# belt loops
	for e: Array in [[0.075, false], [-0.075, false], [0.13, true], [-0.13, true], [0.0, true]]:
		var lp := _on_hips(c, [[top + 0.0015, e[0]], [top - 0.006, e[0]], [top - bh * 0.6, e[0]], [top - bh - 0.004, e[0]], [top - bh - 0.009, e[0]]], bd + 0.0003, 7, e[1])
		ribbon(b, lp[0], lp[1], 0.0125, 0.0018, tint, part)
	# the button
	var ab: float = c.a_at(top - bh * 0.5, 0.004)
	_rivet(b, c.torso(top - bh * 0.5 - 0.006, ab, bd + 0.0006), c.torso_n(top - bh * 0.5, ab), 0.0085, col(o["metal"]), 0.004)


static func _rivet(b, p: Vector3, n: Vector3, r: float, c: Color, h: float) -> void:
	var sx := n.cross(Vector3.UP).normalized()
	var up := sx.cross(n)
	b.group()
	b.paint(Color(c.r, c.g, c.b, 1.0), P_METAL)
	b.blob(p, 4 if r > 0.005 else 3, 9 if r > 0.005 else 6, func(d: Vector3) -> Vector3: return sx * d.x * r + up * d.y * r + n * (d.z * h))


static func _back_pocket(b, c, _o: Dictionary, s: float, y1: float, d: float, tint: Color, worn: Color) -> void:
	var nu := 6
	var nv := 7
	var rows := []
	var hgt := 0.118
	for i in nv + 1:
		var row := []
		for j in nu + 1:
			var u := -1.0 + 2.0 * j / nu
			var v := float(i) / nv
			# (five-sided: straight across the top, narrowing a little, to a shallow point)
			var y := y1 - v * (hgt - 0.02 * absf(u)) - 0.005 * u * s * -1.0
			var x := s * 0.086 + u * lerpf(0.052, 0.045, v)
			var a: float = c.a_at(y, x, true)
			var rim := 0.0 if j == 0 or j == nu or i == nv else (0.0032 if i == 0 else 0.0024)
			row.append(c.torso(y, a, d + 0.0002 + rim))
		rows.append(row)
	var top := []
	for p: Vector3 in rows[0]:
		top.append(p + Vector3(0, -0.001, 0.004))
	rows.push_front(top)
	b.group()
	var part: float = b.cur_part if b.cur_part == P_TWILL else _weave(_o)
	sheet(b, rows, false, func(_p: Vector3) -> Vector3: return Vector3(0, 0, -1),
			func(i: int, j: int) -> Vector2: return Vector2(0.012 * j, 0.013 * i),
			func(i: int, j: int) -> Vector2:
				var u := 1.0 - absf(-1.0 + 2.0 * j / nu)
				return Vector2(minf(u * 0.05, minf(maxf(i - 1, 0) / float(nv), 1.0 - maxf(i - 1, 0) / float(nv)) * hgt), 1.0),
			func(i: int, j: int) -> Color:
				var cc := tint.lerp(worn, 0.35 * g(j - nu * 0.5, 3.0) * g(i - 5.0, 3.0))
				return Color(cc.r, cc.g, cc.b, 0.6 if i == 0 or j == 0 or j == nu or i == nv + 1 else 1.0),
			func(_i: int) -> float: return part)


# One leg, falling straight (garment_kit.gd's trouser_pt, on this body).
static func _leg(b, c, side: float, o: Dictionary, tint: Color, worn: Color) -> void:
	var jeans := str(o["cut"]) == "jeans"
	var hem := float(o["hem"])
	var part := _weave(o)
	var ease := float(o["ease"])
	var kr: float = c.leg_point(side, c.KNEE.y, PI * 0.5).distance_to(c.leg_center(side, c.KNEE.y))
	var turn := float(o["turnup"])
	var t := {"hem": hem, "ease_top": 0.008, "ease_knee": ease, "phase": 0.9 if side > 0.0 else 2.4}
	if jeans:
		t.merge({"hang": kr + ease + 0.004, "taper": 0.94, "stack": 0.0045 if turn <= 0.0 else 0.0025, "knee": 0.0024, "drop": 0.012 if turn <= 0.0 else 0.0, "fold_h": 0.15})
	var n := 18 if c.kind == "woman" else 20
	var ys := []
	for y: float in GK.trouser_ys(c, c.LEG_TOP - 0.02, hem, 0.15, jeans):
		if ys.is_empty() or y <= hem + 0.0001 or (float(ys[-1]) - y > 0.019 and y > hem + 0.009):
			ys.append(y)
	var pt := func(y: float, a: float, e: float) -> Vector3:
		var yy := y
		if float(t.get("drop", 0.0)) != 0.0 and y < hem + 0.06:
			yy -= float(t["drop"]) * smoothstep(hem + 0.06, hem, y) * (0.5 - 0.5 * cos(a))
		# (its top drawn in under the hips' shell)
		var ex := e - 0.017 * smoothstep(1.0, 1.1, y) * (1.0 - 0.8 * smoothstep(0.2, 0.8, -sin(a)))
		if not jeans:
			ex += 0.004 * smoothstep(0.85, hem, y) * sin(3.0 * a + 0.8 * side) + 0.012 * smoothstep(0.75, hem, y) * absf(sin(a)) * (1.0 if sin(a) > 0.0 else 0.35)
			ex += 0.0035 * g(y - 0.9, 0.07) * (0.5 + 0.5 * sin((y + 0.05 * cos(a)) / 0.05 * TAU)) * smoothstep(0.0, 0.7, cos(a))
		else:
			ex += 0.003 * g(y - 0.93, 0.06) * (0.5 + 0.5 * sin((y + 0.06 * a * signf(cos(a))) / 0.042 * TAU)) * smoothstep(0.1, 0.8, cos(a))
		return GK.trouser_pt(c, side, yy, a, t, ex)
	var rows := []
	for y: float in ys:
		var row := []
		for j in n:
			row.append(pt.call(y, TAU * j / n, 0.0))
		rows.append(row)
	for e: Array in [[-0.0012, -0.0014], [0.0004, -0.0036], [0.02, -0.0075]]:
		var row := []
		for j in n:
			row.append(pt.call(hem + float(e[0]), TAU * j / n, float(e[1])))
		rows.append(row)
	b.group()
	sheet(b, rows, true, func(p: Vector3) -> Vector3:
			var q: Vector3 = c.leg_center(side, p.y)
			return Vector3(p.x - q.x, 0.0, p.z - q.z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / n * 0.075, float(ys[mini(i, ys.size() - 1)])),
			func(i: int, j: int) -> Vector2:
				var a := TAU * (j % n) / n
				var s := absf(absf(wrapf(a, -PI, PI)) - PI * 0.5) * 0.08
				return Vector2(float(ys[i]) - hem if i < ys.size() and turn <= 0.0 else 1.0, s if s < 0.03 and i < ys.size() else 1.0),
			func(i: int, j: int) -> Color:
				if i >= ys.size():
					return Color(tint.r, tint.g, tint.b, 0.5)
				var a := TAU * j / n
				var y: float = ys[i]
				var f := smoothstep(0.2, 0.95, cos(a)) * (0.75 * g(y - 0.86, 0.17) + 0.8 * g(y - 0.615, 0.06))
				f += 0.35 * smoothstep(-0.4, -0.95, cos(a)) * g(y - 0.95, 0.12)
				var cc := tint.lerp(worn, clampf(f, 0.0, 1.0))
				var inn := smoothstep(0.92, 1.02, y) * smoothstep(-0.5, -0.95, sin(a))
				var p0: Vector3 = rows[i][j % n]
				var q: Vector3 = c.leg_center(side, p0.y)
				var r := Vector2(p0.x - q.x, p0.z - q.z).length()
				var dent := 0.0
				if i > 1 and i < ys.size() - 2:
					var p1: Vector3 = rows[i - 2][j % n]
					var p2: Vector3 = rows[i + 2][j % n]
					dent = maxf((Vector2(p1.x - q.x, p1.z - q.z).length() + Vector2(p2.x - q.x, p2.z - q.z).length()) * 0.5 - r, 0.0)
				return Color(cc.r, cc.g, cc.b, clampf(1.0 - 0.35 * inn - 90.0 * dent, 0.62, 1.0)),
			func(_i: int) -> float: return part)
	if turn > 0.0:
		var tc := col(o["turnup_col"])
		var prof := [[turn, 0.0012], [turn + 0.0012, 0.0032], [turn - 0.0006, 0.0056], [turn * 0.5, 0.0072], [0.002, 0.0066], [-0.0022, 0.0042], [-0.0016, 0.001], [0.004, -0.0025]]
		var cr := []
		for e: Array in prof:
			var row := []
			for j in n:
				row.append(pt.call(hem + float(e[0]), TAU * j / n, float(e[1])))
			cr.append(row)
		b.group()
		sheet(b, cr, true, func(p: Vector3) -> Vector3:
				var q: Vector3 = c.leg_center(side, p.y)
				return Vector3(p.x - q.x, 0.0, p.z - q.z),
				func(i: int, j: int) -> Vector2: return Vector2(TAU * j / n * 0.08, float(prof[i][0])),
				func(i: int, j: int) -> Vector2:
					var s := absf(absf(wrapf(TAU * (j % n) / n, -PI, PI)) - PI * 0.5) * 0.08
					return Vector2(1.0, s if s < 0.03 else 1.0),
				func(i: int, _j: int) -> Color: return Color(tc.r, tc.g, tc.b, [0.6, 0.8, 1.0, 1.0, 1.0, 0.9, 0.7, 0.5][i]),
				func(_i: int) -> float: return part)


# ================================================================ feet

# The shoes' size on each body: [heel, toe, width].
const SHOE := {"man": [-0.126, 0.224, 1.0], "woman": [-0.119, 0.208, 0.9], "angel_starter": [-0.121, 0.212, 0.93], "demon_starter": [-0.12, 0.218, 0.95]}
const SHOE_W := [[0.0, 0.034], [0.1, 0.0385], [0.3, 0.0395], [0.5, 0.0435], [0.68, 0.049], [0.8, 0.0485], [0.92, 0.042], [1.0, 0.032]]
const SHOE_T := [[0.0, 0.094], [0.1, 0.1], [0.24, 0.088], [0.34, 0.09], [0.46, 0.089], [0.58, 0.074], [0.72, 0.06], [0.84, 0.0535], [0.94, 0.049], [1.0, 0.043]]
const SOLE_H := 0.026


# A point on a sneaker's upper: t heel to toe, th from its outside low edge (0) over the top (PI / 2) to the inside (PI).
static func _shoe_pt(c, side: float, t: float, th: float, e := 0.0) -> Vector3:
	var z: Array = SHOE[c.kind]
	var tz := clampf(t, 0.0, 1.0)
	var re := sqrt(maxf(1.0 - pow(absf(2.0 * tz - 1.0), 7.0), 0.0))
	var w := (K.curve(SHOE_W, tz) * re) * float(z[2]) + e
	var top := K.curve(SHOE_T, tz) * lerpf(1.0, 0.95, 1.0 - float(z[2])) + e
	top = lerpf(SOLE_H, top, lerpf(0.55, 1.0, re))
	var cx := cos(th)
	var sy := sin(th)
	# (over the instep the shoe narrows to its lacing)
	var mid := smoothstep(0.25, 0.45, tz) * smoothstep(0.9, 0.7, tz)
	var px := signf(cx) * pow(absf(cx), lerpf(0.55, 0.8, mid)) * w * (1.0 - 0.1 * mid * sy)
	var lean := 0.004 * smoothstep(0.55, 0.9, tz) * -1.0       # the toe turns in a little
	return Vector3(c.HIP_X * side * (0.985 if c.demon() else 1.0) + side * (px + lean), SOLE_H - 0.006 + pow(maxf(sy, 0.0), 0.75) * (top - SOLE_H + 0.006),
			lerpf(float(z[0]), float(z[1]), tz))


static func _sneaker(b, c, side: float, o: Dictionary) -> void:
	var shoe := col(o["shoe"])
	var sole := col(o["sole"])
	var toe := col(o["toe"], sole)
	var lace := col(o["lace"])
	b.use(c.rule())
	var ts := []
	for i in 17:
		var t := i / 16.0
		ts.append(lerpf(t, 0.5 - 0.5 * cos(t * PI), 0.75))
	ts.append_array([0.846, 0.852])
	ts.sort()
	var ns := 13
	var rows := []
	for t: float in ts:
		var row := []
		for j in ns:
			row.append(_shoe_pt(c, side, t, PI * j / (ns - 1), 0.0016 if t > 0.85 else 0.0))
		rows.append(row)
	b.group()
	var out := func(p: Vector3) -> Vector3: return p - Vector3(c.HIP_X * side, 0.03, clampf(p.z, -0.07, 0.15))
	sheet(b, rows, false, out,
			func(i: int, j: int) -> Vector2: return Vector2(0.009 * j, 0.33 * float(ts[i])), flat2,
			func(i: int, j: int) -> Color:
				var cc := toe if float(ts[i]) > 0.85 else shoe
				return Color(cc.r, cc.g, cc.b, 0.7 if j == 0 or j == ns - 1 or absf(float(ts[i]) - 0.846) < 0.001 else 1.0),
			func(i: int) -> float: return P_RUBBER if float(ts[i]) > 0.85 else P_CANVAS)
	# the sole: a rounded slab all round, a line pressed along it, the toe turned up a little
	var sh: Array = SHOE[c.kind]
	var srows := []
	var sp := [[0.96, 0.0], [1.0, 0.004], [1.01, 0.4], [0.985, 0.46], [1.01, 0.52], [1.005, 0.92], [0.97, 1.0], [0.8, 1.0]]
	var nr := 24
	for e: Array in sp:
		var row := []
		for i in nr:
			var a := TAU * i / nr
			var t := 0.5 - 0.5 * cos(a)
			t = lerpf(t, 0.5 - 0.5 * cos(t * PI), 0.0)
			var re := sqrt(maxf(1.0 - pow(absf(2.0 * t - 1.0), 5.0), 0.0))
			var w := (K.curve(SHOE_W, t) * float(sh[2]) + 0.004) * re * float(e[0])
			var zz := lerpf(float(sh[0]) - 0.005, float(sh[1]) + 0.005, 0.5 + (t - 0.5) * float(e[0]))
			var hh := SOLE_H + 0.004 * smoothstep(0.88, 1.0, t)
			row.append(Vector3(c.HIP_X * side * (0.985 if c.demon() else 1.0) + side * (w * signf(sin(a)) - 0.004 * smoothstep(0.55, 0.9, t)), float(e[1]) * hh + 0.005 * smoothstep(0.9, 1.0, t) * (1.0 - float(e[1])), zz))
		srows.append(row)
	b.group()
	sheet(b, srows, true, func(p: Vector3) -> Vector3: return Vector3(p.x - c.HIP_X * side, 0.0, p.z - clampf(p.z, -0.06, 0.14)),
			func(i: int, j: int) -> Vector2: return Vector2(0.02 * j, 0.004 * i), flat2,
			func(i: int, _j: int) -> Color: return Color(sole.r, sole.g, sole.b, [0.5, 0.8, 1.0, 0.62, 1.0, 1.0, 1.0, 0.7][i]),
			func(_i: int) -> float: return P_RUBBER)
	b.group()
	b.paint(Color(sole.r * 0.7, sole.g * 0.7, sole.b * 0.7, 0.6), P_RUBBER)
	var mid: int = b.add(Vector3(c.HIP_X * side, 0.0, 0.04))
	var first: int = b.v.size()
	for p: Vector3 in srows[0]:
		b.add(p)
	for i in nr:
		b.tri(mid, first + i, first + (i + 1) % nr, Vector3.DOWN)
	# the padded collar round the ankle
	var cx := float(c.HIP_X) * side * (0.985 if c.demon() else 1.0)
	var ring := []
	var k := float(sh[2])
	for i in 19:
		var a := TAU * i / 18.0
		var y := 0.0865 + 0.012 * maxf(-cos(a), 0.0) + 0.007 * maxf(cos(a), 0.0) - 0.002 * absf(sin(a))
		ring.append(Vector3(cx + sin(a) * 0.0385 * k, y, -0.066 + cos(a) * 0.0455))
	b.group()
	b.paint(Color(shoe.r, shoe.g, shoe.b, 0.95), P_CANVAS)
	b.round_tube(ring, Vector3.UP, 5, func(_t: float) -> float: return 0.0072, false)
	# the tongue
	var tr := []
	for i in 5:
		var t := i / 4.0
		var z := lerpf(0.062, -0.012, t)
		var y := lerpf(0.079, 0.117, pow(t, 1.25))
		var hw := lerpf(0.017, 0.021, t) * k
		var th := 0.0055
		tr.append([Vector3(cx - hw, y - 0.004, z + 0.002), Vector3(cx - hw * 0.75, y + th * 0.6, z), Vector3(cx, y + th, z), Vector3(cx + hw * 0.75, y + th * 0.6, z), Vector3(cx + hw, y - 0.004, z + 0.002),
				Vector3(cx + hw * 0.7, y - 0.006, z - 0.003), Vector3(cx - hw * 0.7, y - 0.006, z - 0.003)])
	b.group()
	b.paint(Color(shoe.r, shoe.g, shoe.b, 0.92), P_CANVAS)
	b.tube(tr, true)
	# laces: five bars over the tongue, tied in a small bow
	b.paint(Color(lace.r, lace.g, lace.b, 1.0), P_LACE)
	var zt := func(z: float) -> float: return (z - float(sh[0])) / (float(sh[1]) - float(sh[0]))
	for i in 5:
		var z := 0.006 + 0.0165 * i
		var pts := []
		for q in 5:
			var u := q / 4.0
			var th := lerpf(PI * 0.27, PI * 0.73, u)
			pts.append(_shoe_pt(c, side, zt.call(z + 0.006 * (u - 0.5) * (1.0 if i % 2 == 0 else -1.0)), th, 0.0052 + 0.0028 * sin(PI * u)))
		b.group()
		b.round_tube(pts, Vector3.UP, 5, func(_t: float) -> float: return 0.0027, true)
	var kn := _shoe_pt(c, side, zt.call(0.002), PI * 0.5, 0.012)
	for s: float in [-1.0, 1.0]:
		var loop := [kn, kn + Vector3(0.012 * s, 0.006, 0.002), kn + Vector3(0.025 * s, 0.0, 0.007), kn + Vector3(0.026 * s, -0.007, 0.014), kn + Vector3(0.013 * s, -0.003, 0.009), kn]
		b.group()
		b.round_tube(K.spline(loop, 8), Vector3.FORWARD, 4, func(_t: float) -> float: return 0.0022, true)
		var tail := [kn, kn + Vector3(0.008 * s, -0.001, 0.011), kn + Vector3(0.019 * s, -0.013, 0.024), kn + Vector3(0.024 * s, -0.021, 0.03)]
		b.group()
		b.round_tube(K.spline(tail, 4), Vector3.UP, 4, func(_t: float) -> float: return 0.002, true)
	b.group()
	b.blob(kn, 4, 6, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.006, d.y * 0.0045, d.z * 0.005))


static func _sock(b, c, side: float, tint: Color, y1: float) -> void:
	var prof := []
	for y: float in [0.07, 0.1, 0.14, 0.19, 0.24, 0.3, 0.36]:
		if y < y1 - 0.012:
			prof.append([y, 0.0034])
	prof.append_array([[y1 - 0.008, 0.0036], [y1 - 0.0015, 0.0036], [y1, 0.0022], [y1 - 0.001, 0.0004]])
	var rows := []
	for e: Array in prof:
		var row := []
		for j in 16:
			row.append(c.leg_point(side, float(e[0]), TAU * j / 16.0, float(e[1])))
		rows.append(row)
	b.use(c.rule())
	b.group()
	sheet(b, rows, true, func(p: Vector3) -> Vector3:
			var q: Vector3 = c.leg_center(side, p.y)
			return Vector3(p.x - q.x, 0.0, p.z - q.z),
			func(i: int, j: int) -> Vector2: return Vector2(j / 16.0, float(prof[i][0])), flat2,
			func(i: int, _j: int) -> Color: return Color(tint.r, tint.g, tint.b, 1.0 if i < prof.size() - 1 else 0.7), func(_i: int) -> float: return P_SOCK)


# The bare foot's outline over its top at z: `n` points from its outside round to its inside, `e` off it.
static func _instep(c, side: float, foot: PackedVector3Array, z: float, n: int, e: float) -> Array:
	var x0: float = c.HIP_X * side * (0.97 if c.demon() else 1.0)
	var pts := PackedVector2Array()
	for p in foot:
		if absf(p.z - z) < 0.017:
			pts.append(Vector2(p.x - x0, p.y))
	pts.append(Vector2(-0.02, 0.0))
	pts.append(Vector2(0.02, 0.0))
	var hull := Geometry2D.convex_hull(pts)
	var out := []
	for i in n:
		var a := lerpf(-0.12, PI + 0.12, float(i) / (n - 1))
		var dir := Vector2(cos(a) * side, sin(a))
		var o := Vector2(0.0, 0.014)
		var q := o + dir * 0.04
		for k in hull.size() - 1:
			var h = Geometry2D.segment_intersects_segment(o, o + dir * 0.3, hull[k], hull[k + 1])
			if h != null:
				q = h
		q += dir * e
		out.append(Vector3(x0 + q.x, maxf(q.y, 0.004), z))
	return out


static func _sandal(b, c, side: float, o: Dictionary) -> void:
	var strap := col(o["strap"])
	var bed := col(o["footbed"])
	var fb := K.Bag.new()
	fb.use(["hips"])
	if c.demon():
		Cut.DB.foot(fb, side)
	else:
		c.fig.foot(fb, side)
	var foot: PackedVector3Array = fb.v
	var x0: float = c.HIP_X * side * (0.97 if c.demon() else 1.0)
	b.use(c.rule())
	# the sole: a contoured footbed on a dark tread
	var sh: Array = SHOE[c.kind]
	var z0 := float(sh[0]) + 0.006
	var z1 := float(sh[1]) - 0.004
	var rows := []
	var prof := [[0.94, 0.0], [1.0, 0.002], [1.0, 0.0085], [0.985, 0.0095], [1.01, 0.0105], [1.0, 0.0185], [0.95, 0.0205], [0.8, 0.0175]]
	var nr := 36
	for e: Array in prof:
		var row := []
		for i in nr:
			var a := TAU * i / nr
			var t := 0.5 - 0.5 * cos(a)
			var re := sqrt(maxf(1.0 - pow(absf(2.0 * t - 1.0), 5.0), 0.0))
			var w := (K.curve(SHOE_W, t) * 0.98 * float(sh[2]) + 0.0035) * re * float(e[0])
			row.append(Vector3(x0 + side * w * signf(sin(a)), e[1], lerpf(z0, z1, 0.5 + (t - 0.5) * float(e[0]))))
		rows.append(row)
	b.group()
	sheet(b, rows, true, func(p: Vector3) -> Vector3: return Vector3(p.x - x0, 0.0, p.z - clampf(p.z, -0.05, 0.13)),
			func(i: int, j: int) -> Vector2: return Vector2(0.02 * j, 0.004 * i), flat2,
			func(i: int, _j: int) -> Color:
				var cc := strap.darkened(0.45) if i < 4 else bed
				return Color(cc.r, cc.g, cc.b, 0.75 if i in [0, 3, 7] else 1.0),
			func(_i: int) -> float: return P_RUBBER)
	b.group()
	b.paint(Color(bed.r, bed.g, bed.b, 0.9), P_RUBBER)
	var mid: int = b.add(Vector3(x0, 0.0165, 0.04))
	var first: int = b.v.size()
	for p: Vector3 in rows[7]:
		b.add(p)
	for i in nr:
		b.tri(mid, first + i, first + (i + 1) % nr, Vector3.UP)
	# two broad straps over the foot, one round the ankle
	for e: Array in [[0.115, 0.034, 0.004], [0.048, 0.032, -0.006]]:
		var zc: float = e[0]
		var hw := float(e[1]) * 0.5
		var sr := []
		var n := 15
		var ps := [[-1.0, 0.0002], [-0.96, 0.0034], [0.0, 0.004], [0.96, 0.0034], [1.0, 0.0002]]
		var arcs := []
		for q: Array in ps:
			arcs.append(_instep(c, side, foot, zc + float(q[0]) * hw, n, float(q[1])))
		for i in n:
			var row := []
			for q in ps.size():
				var p: Vector3 = arcs[q][i]
				p.z += float(e[2]) * cos(PI * i / (n - 1.0))
				row.append(p)
			sr.append(row)
		b.group()
		sheet(b, sr, false, func(p: Vector3) -> Vector3: return Vector3(p.x - x0, p.y - 0.01, 0.0),
				func(i: int, j: int) -> Vector2: return Vector2(0.008 * j, 0.008 * i), flat2,
				func(_i: int, j: int) -> Color: return Color(strap.r, strap.g, strap.b, 0.65 if j == 0 or j == 4 else 1.0),
				func(_i: int) -> float: return P_CANVAS)
	var ar := []
	for e: Array in [[-0.009, 0.0004], [-0.008, 0.0036], [0.0, 0.0042], [0.008, 0.0036], [0.009, 0.0004]]:
		var row := []
		for j in 18:
			var a := TAU * j / 18.0
			row.append(c.leg_point(side, 0.122 + float(e[0]) - 0.006 * cos(a), a, float(e[1])))
		ar.append(row)
	b.group()
	sheet(b, ar, true, func(p: Vector3) -> Vector3: return Vector3(p.x - x0, 0.0, p.z + 0.064),
			func(i: int, j: int) -> Vector2: return Vector2(0.012 * j, 0.004 * i), flat2,
			func(i: int, _j: int) -> Color: return Color(strap.r, strap.g, strap.b, 0.65 if i == 0 or i == 4 else 1.0),
			func(_i: int) -> float: return P_CANVAS)
	_rivet(b, c.leg_point(side, 0.122, PI * 0.5, 0.0045), Vector3(side, 0, 0), 0.0055, col(o["metal"]), 0.003)


# ================================================================ a bottom

static func bottom(sk: Skeleton3D, prefix: String, skin_hex: String, opts: Dictionary) -> void:
	var o: Dictionary = JEANS.duplicate()
	if str(opts.get("cut", "jeans")) == "shorts":
		o.merge(SHORTS, true)
	o.merge(opts, true)
	var c = Cut.on(sk)
	var tail: bool = o["tail"] != null
	var have := false
	if tail and not c.demon():
		have = DT.Sway.ensure_bones(sk)
	var key := "%s %s" % [c.kind, str(o)]
	if not _cache.has(key):
		_cache[key] = _bottom_mesh(c, o)
	var bare := str(o["feet"]) != "sneaker"
	var y_top := float(o["hem"]) + 0.075 if str(o["cut"]) == "shorts" else (float(o["hem"]) + 0.06 if bare else 0.0)
	c.put_skin_low(sk, prefix, skin_hex, y_top, bare, tail)
	K.put(sk, prefix + "Cloth", _cache[key], mat(col(o["stitch"])))
	if tail and not c.demon():
		# (white where the skin's own shader paints it)
		var spec: Dictionary = TAIL.merged({"mat": Cut.skin_mat_of(c.kind + "_tail", Color(skin_hex))}, true).merged(o["tail"], true)
		DT.put(sk, prefix + "Tail", spec, have).set_meta("basics_skin", c.kind + "_tail")
	Fit.attach(sk, prefix, false)


static func _bottom_mesh(c, o: Dictionary) -> ArrayMesh:
	var cloth := col(o["cloth"])
	var worn := col(o["worn"], cloth.lerp(Color(0.95, 0.97, 1.0), 0.28))
	var b := K.Bag.new()
	b.use(c.rule())
	_hips(b, c, o, cloth, worn)
	for side: float in [-1.0, 1.0]:
		_leg(b, c, side, o, cloth, worn)
		match str(o["feet"]):
			"sneaker":
				_sock(b, c, side, col(o["sock"]), float(o["sock_top"]))
				_sneaker(b, c, side, o)
			"sandal":
				_sandal(b, c, side, o)
	return _blend_hips(c, b.commit(), _weave(o))


# Where the thighs come out of the hips' shell the two sheets cross: both take one shading there, from where they are (the
# thigh's own roundness low down, the hip's higher up), so no line runs down from the hip.
static func _blend_hips(c, m: ArrayMesh, part: float) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nv: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cu: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	for i in v.size():
		var p := v[i]
		if p.y < 0.9 or p.y > 1.2 or absf(cu[i * 4 + 3] - part) > 0.5:
			continue
		var w := smoothstep(1.2, 1.15, p.y) * smoothstep(0.9, 1.0, p.y) * smoothstep(0.015, 0.05, absf(p.x)) * 0.9
		var q: Vector3 = c.leg_center(signf(p.x), p.y)
		var nl := Vector3(p.x - q.x, 0.0, p.z - q.z).normalized()
		var nh: Vector3 = c.torso_n(maxf(p.y, 1.03), atan2(p.z, p.x))
		var t := nl.lerp(nh, smoothstep(1.0, 1.15, p.y)).normalized()
		if nv[i].dot(t) > 0.2 or absf(p.x) > 0.045:
			nv[i] = nv[i].lerp(t, w).normalized()
	arr[Mesh.ARRAY_NORMAL] = nv
	return Cut.packed(arr)


# ================================================================ the cloth's shader
# COLOR.rgb the cloth's own colour as seen, COLOR.a how open to the light (folds, hollows). UV in metres (round, along).
# UV2.x how far from a stitched edge, UV2.y how far from a plain seam (1: none).
const SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec3 stitch_col;
varying vec3 rp;
varying float part;
varying vec4 vc;
void vertex() { rp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR; }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 bump(vec3 N, vec3 V, float h) {
	vec3 dpx = dFdx(V);
	vec3 dpy = dFdy(V);
	vec3 r1 = cross(dpy, N);
	vec3 r2 = cross(N, dpx);
	float det = dot(dpx, r1);
	vec3 gv = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * N - gv);
}
// 1 where a pattern of period p metres can still be drawn, 0 where it would shimmer
float fine(float q, float p) { return 1.0 - smoothstep(0.2, 0.5, fwidth(q) / p); }
// a running stitch along `u`, `d` from it
float stitch(float d, float u, float w) {
	float fw = max(fwidth(d), 1e-5);
	float line = 1.0 - smoothstep(w - fw * 0.5, w + fw, abs(d));
	line *= min(1.0, 2.0 * w / fw);
	float k = fract(u / 0.0042);
	float dash = smoothstep(0.1, 0.22, k) * smoothstep(0.92, 0.8, k);
	return line * mix(0.65, dash, fine(u, 0.0042));
}
void fragment() {
	vec3 c = vc.rgb;
	vec3 n = normalize(NORMAL);
	float h = 0.0;
	float rough = 0.88;
	float spec = 0.25;
	float metal = 0.0;
	float sheen = 0.0;
	float st = 0.0;
	vec3 back = c * 0.1;
	float fr = FRONT_FACING ? 1.0 : 0.0;
	// soft wrinkles the mesh is too coarse for: crossing, slanted, fading in and out over the cloth
	vec3 q = vec3(rp.x * 1.0 + rp.y * 0.35, rp.y - rp.x * 0.22, rp.z);
	float w1 = n3(q * vec3(9.0, 19.0, 9.0));
	float w2 = n3(q.yxz * vec3(9.0, 15.0, 11.0) + 7.3);
	float wr = smoothstep(0.0, 1.0, 1.0 - abs(2.0 * w1 - 1.0)) * smoothstep(0.3, 0.8, w2);
	if (part < 0.5) {
		// knit jersey: fine columns of little v's
		h += wr * 0.0022;
		float u = UV.x / 0.0021;
		float v = UV.y / 0.0026 + abs(fract(u) - 0.5) * 1.0;
		float f = fine(UV.x, 0.0021) * fine(UV.y, 0.0026);
		float k = (0.5 + 0.5 * cos(TAU * u)) * 0.6 + 0.4 * (0.5 + 0.5 * sin(TAU * v));
		h += k * 0.00016 * f;
		c *= 1.0 - 0.07 * (1.0 - k) * f;
		c *= 0.985 + 0.03 * n3(rp * 60.0);
		sheen = 0.12;
	} else if (part < 1.5) {
		// ribbing: raised lines the long way
		float u = UV.x / 0.0046;
		float f = fine(UV.x, 0.0046);
		float k = smoothstep(0.15, 0.6, 0.5 + 0.5 * cos(TAU * u));
		h += k * 0.0005 * f;
		c *= mix(0.94, 0.88 + 0.12 * k, f);
		sheen = 0.12;
	} else if (part < 2.5) {
		// sweatshirt fleece: smooth, a little fuzzy, big soft wrinkles
		h += wr * 0.003;
		c *= 0.97 + 0.05 * n3(rp * 260.0);
		c *= 0.985 + 0.03 * n3(rp * 40.0);
		float u = UV.x / 0.0024;
		h += (0.5 + 0.5 * cos(TAU * u)) * 0.00007 * fine(UV.x, 0.0024);
		rough = 0.95;
		sheen = 0.3;
	} else if (part < 4.5) {
		// denim and twill: a steep diagonal, denim flecked with its white weft
		bool denim = part < 3.5;
		h += wr * (denim ? 0.0024 : 0.0022);
		float s = (UV.x + UV.y * 0.62) / 0.0031;
		float f = fine(UV.x + UV.y * 0.62, 0.0031);
		float k = 0.5 + 0.5 * sin(TAU * s);
		h += k * 0.00013 * f;
		if (denim) {
			float slub = n3(vec3(UV.x * 900.0, UV.y * 46.0, 3.0));
			float weft = n3(vec3(UV.x * 90.0, UV.y * 1100.0, 9.0));
			float pale = 0.08 + 0.26 * smoothstep(0.05, 0.6, dot(c, vec3(0.33)));
			c = mix(c, mix(c, vec3(0.95, 0.97, 1.0), pale), (1.0 - k) * 0.4 * f + 0.14 * slub);
			c *= 0.93 + 0.1 * weft;
			// (rubbed pale on every ridge)
			c = mix(c, mix(c, vec3(0.93, 0.95, 0.98), pale * 0.7), wr * 0.6);
		} else {
			c *= 0.95 + 0.06 * k * f + 0.02 * n3(rp * 90.0);
		}
		rough = 0.85;
		sheen = 0.06;
	} else if (part < 5.5) {
		float s = UV2.x * 34.0 + UV.x * 2.0;
		float k = abs(sin(TAU * 0.5 * s));
		h += k * 0.0007;
		c *= 0.8 + 0.2 * k;
		rough = 0.8;
	} else if (part < 6.5) {
		metal = 0.85;
		rough = 0.34;
		spec = 0.5;
	} else if (part < 7.5) {
		// canvas: a fine plain weave
		float a = sin(rp.z * 2600.0) * sin((rp.x + rp.y) * 2600.0);
		float f = 1.0 - smoothstep(0.3, 1.2, length(fwidth(rp)) * 2600.0 / 3.0);
		h += a * 0.00012 * f;
		c *= 0.97 + 0.04 * a * f;
		rough = 0.8;
	} else if (part < 8.5) {
		rough = 0.55;
		spec = 0.4;
		c *= 0.985 + 0.03 * n3(rp * 80.0);
	} else if (part < 9.5) {
		float k = abs(sin(UV2.x * 90.0));
		c *= 0.86 + 0.14 * k;
		rough = 0.85;
	} else {
		float u = UV.x * 34.0;
		float f = 1.0 - smoothstep(0.2, 0.5, fwidth(u));
		float k = 0.5 + 0.5 * cos(TAU * u);
		h += k * 0.0006 * f;
		c *= mix(0.95, 0.86 + 0.14 * k, f);
		rough = 0.95;
		sheen = 0.2;
	}
	// hems: two rows of stitching, the turned cloth a little thicker inside them
	if (part < 4.5) {
		float e = UV2.x;
		if (e < 0.05) {
			float s1 = part < 2.5 ? 0.0165 : 0.0085;
			float s2 = part < 2.5 ? 0.0135 : 0.0035;
			st = max(stitch(e - s1, UV.x + (part > 2.5 ? UV.y : 0.0), 0.00055), stitch(e - s2, UV.x + (part > 2.5 ? UV.y : 0.0) + 0.0021, 0.00055));
			h += 0.0006 * (1.0 - smoothstep(s1 + 0.0004, s1 + 0.0018, e));
			h -= 0.0005 * exp(-pow((e - s1) / 0.0012, 2.0));
			c *= 1.0 - 0.13 * exp(-pow((e - s1 - 0.0012) / 0.0016, 2.0));
		}
		float d = UV2.y;
		if (abs(d) < 0.02) {
			// a sewn seam: a fine valley, its two lips
			float v = exp(-pow(d / 0.0011, 2.0));
			h += -0.0011 * v + 0.0005 * exp(-pow((abs(d) - 0.003) / 0.002, 2.0));
			c *= 1.0 - 0.2 * v * min(1.0, 0.0022 / max(fwidth(d), 1e-5));
			if (part > 2.5) { st = max(st, stitch(d - 0.0045, UV.y, 0.00055)); }
		}
	}
	if (st > 0.0) {
		c = mix(c, stitch_col * (0.9 + 0.1 * n3(rp * 900.0)), st * 0.9);
		h += st * 0.0003;
	}
	n = bump(n, VERTEX, h);
	float face = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	// (cloth keeps its own colour in its folds: darker, deeper, never grey)
	float ao = vc.a;
	c = mix(c * c * 0.72, c, ao);
	if (metal < 0.5) {
		c *= 0.84 + 0.16 * pow(face, 0.6);
		c += c * sheen * pow(1.0 - face, 3.0);
	}
	if (fr < 0.5) { c *= 0.55; back = vec3(0.0); }
	NORMAL = n;
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	AO = mix(0.6, 1.0, ao);
	AO_LIGHT_AFFECT = 0.25;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
}
"""
