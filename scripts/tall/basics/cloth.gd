# The basics' sewing room (Dec 22, RL #5): the shared builders for plain clothes and their one shader. A piece (tee_angel.gd
# and the others) is a short list of options over these; cut.gd gives each body's shape, trim.gd the trims (belts, piping,
# patches, layers, buckles), fit.gd settles a top over whatever lower is worn with it. More versions: copy a piece,
# change its options.
#   top(sk, prefix, skin_hex, o)      a T-shirt ("cut": "tee") or a hoodie ("cut": "hoodie") on the body sk is getting
#   bottom(sk, prefix, skin_hex, o)   jeans ("cut": "jeans") or shorts ("cut": "shorts"), with what is on the feet
# TEE, HOODIE, JEANS and SHORTS below list every option with its default; TRIMS those any garment may take.
# The cloth is geometry, not paint: a top is one skin of cloth lying on the shoulders that hangs from the chest and the
# shoulder blades (Shell), its folds, hems, collar, hood and pocket all shaped. Everything is a smooth function of position
# (no RNG), the same mesh on every screen. Model space at rest (tall_kit.gd), skinned by the body's own rule.
# For a trim of your own: on_top, on_sleeve, on_hips and on_leg give a garment's surface as trim.gd wants it.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Cut = preload("res://scripts/tall/basics/cut.gd")
const Fit = preload("res://scripts/tall/basics/fit.gd")
const T = preload("res://scripts/tall/basics/trim.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")

# What a vertex is made of (CUSTOM0.w). trim.gd has the trims' own (leather, rope, check, stars, satin, thread).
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
const P_WELT := 17.0            # a boot's welt: dark leather, stitched in the vertex colour
# (the second round of tops': panel.gd, knits.gd, fronts.gd, tank.gd; their colours are look_mat's "paint")
const P_WAFFLE := 18.0          # waffle knit
const P_KNIT := 19.0            # chunky stocking stitch, a band of stars knitted in. UV: (round, up)
const P_SHIRT := 20.0           # a woven shirt, striped or checked, with its yoke and armholes. UV: (round, up), UV2: (off the hem, off the front's edge)
const P_SHIRT2 := 21.0          # the same cloth cut into a collar, a cuff, a pocket. UV2.x: off its own edge
const P_ZIP := 22.0             # a zip's teeth. UV.x along
const P_CHUNK := 23.0           # thick ribbing. UV.x round
const P_NYLON := 24.0           # a bomber's shell, its shoulders quilted
const P_WASH := 25.0            # washed-out jersey, clawed
const WORN := 2.0               # UV2.y of leather that has been walked in (boots): scuffed, creased, dull

# What the shader paints, for any garment (look_mat). "" or null: none.
const TRIMS := {
	"stitch_w": 0.00055,         # half a row of topstitching's width
	"print": "",                 # on the chest: "halo" (a ring of light over spread wings), "flame" (a horned flame)
	"print_at": [0.0, 1.6, 0.1], # its middle and its size (half its width)
	"print_cols": ["#7fb0dc", "#d79a2c", "#fbf7ea"],
	"flat": "",                  # flat-lock seams at the sides (and along a raglan) in this colour
	"raglan": "",                # the sleeves' colour, cut up to the collar
	"stripe": null,              # down the outside of a leg: {"col", "edge", "w": half its width}
	"rope2": "#ffffff", "check2": "#e0b080", "star": "#d79a2c",     # second colours of ropes, checks, starry linings
}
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
	"band": 1.0,                 # the collar's width
	"neck_edge": "",             # a cord round the collar's seam in this colour
	"cuff": null,                # turned sleeve cuffs: {"col", "edge": a cord along its top, "h"}
	"hem_cut": "straight",       # or "tail" (a shirt-tail: up at the sides) or "torn" (notched)
	"under": null,               # a second layer below the hem: {"col", "drop": how far below, "edge"}
}
const HOODIE := {
	"cut": "hoodie",
	"cloth": "#a9cbe6",
	"rib": "",
	"stitch": "",
	"lining": "",                # inside the hood ("": the cloth, darker)
	"stars": false,              # stars on it ("star")
	"cord": "#f6f1e6",           # the drawstrings
	"tip": "#d9d4c8",            # their ends (metal)
	"cord_r": 0.0036,
	"hem": 1.095,
	"sleeve": 0.93,              # where the sleeve meets its cuff
	"ease": 0.021,
	"sleeve_ease": 0.02,
	"neck": [1.862, 1.897, 1.884, 0.024],
	"pocket": true,
	"pocket_col": "", "pocket_edge": "",
	"feather": null,             # an embroidered feather on the pocket: {"col", "rib"}
	"hood": 1.0,                 # the hood's size
	"hood_edge": "",             # a cord round its open edge
	"horns": null,               # two stuffed horns on it: {"col", "tip"}
	"stripes": "",               # two stripes round the ribbed hem and cuffs
	"yoke": null,                # shoulders and chest in another cloth, its edge a cloud's: {"col", "edge", "y", "x"}
	"flames": null,              # flames of cloth up from the hem and cuffs: {"col", "edge"}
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
	"turnup_edge": "",           # a cord along its top
	"ease": 0.016,               # room at the knee
	"stack": -1.0,               # folds piled up over the shoe (-1: as the hem asks)
	"fray": "",                  # loose threads at the hem in this colour
	"feet": "sneaker",           # "sneaker", "boot", "sandal" or "bare"
	"shoe": "#f5f2ea", "toe": "", "sole": "#fbfaf6", "lace": "#ffffff",   # ("toe": as the sole)
	"welt": "#c8a24a",                                                    # boots: the stitched line round the sole
	"boot_top": 0.27,
	"sock": "#f7f5ef", "sock_top": 0.19,
	"sock_stripes": [],                                                   # [[how far below its top, how wide, colour], ...]
	"strap": "#8a6a48", "footbed": "#b08f66",                             # sandals
	"tail": null,                # demons: {} or demon_tail.gd's keys, over TAIL below
	# trims. The belt is a mesh of its own, hidden when a long top covers it (fit.gd).
	"belt": null,                # {"kind": "leather" or "rope", "col", "buckle": "wings" / "horns" / "frame", "metal", "gem", "studs", "chain"}
	"pocket_edge": "",           # the front pockets' mouths in this colour
	"flaps": null,               # flaps over the back pockets: {"col", "edge", "button"}
	"pipes": [],                 # cords down the outside of each leg: [{"x": off the seam, "r", "col"}, ...]
	"feather": null,             # an embroidered feather up his left leg: {"col", "rib"}
	"patch": null,               # a check patch on his right knee: {"col", "stitch"}
	"straps": null,              # buckled straps round his right thigh: {"col", "metal", "ys"}
	"cargo": null,               # thigh pockets: {"sides", "a", "y", "w", "h", "col", "edge", "stud" / "button"}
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
	"sides": 7, "n": 19,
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
	return look_mat({}, stitch)


static func v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


# The one shader with a look's own paint (TRIMS).
static func look_mat(o: Dictionary, stitch: Color) -> ShaderMaterial:
	var u := {"stitch_col": v3(stitch)}
	if o.has("stitch_w"):
		u["stitch_w"] = float(o["stitch_w"])
	var pr := str(o.get("print", ""))
	if pr != "":
		var at: Array = o.get("print_at", TRIMS["print_at"])
		var pc: Array = o.get("print_cols", TRIMS["print_cols"])
		u.merge({"print_kind": {"halo": 1, "flame": 2, "sun": 3, "claws": 4}[pr], "print_at": Vector3(at[0], at[1], at[2]), "pr1": v3(Color(pc[0])), "pr2": v3(Color(pc[1])), "pr3": v3(Color(pc[2]))})
	if str(o.get("flat", "")) != "":
		u.merge({"flat_on": 1.0, "flat_col": v3(Color(o["flat"]))})
	if str(o.get("raglan", "")) != "":
		u.merge({"rag_on": 1.0, "rag_col": v3(Color(o["raglan"]))})
	if o.get("stripe") != null:
		u.merge({"stripe_w": float(o["stripe"].get("w", 0.017)), "stripe_col": v3(Color(o["stripe"]["col"])), "stripe_edge": v3(Color(o["stripe"]["edge"]))})
	if str(o.get("stripes", "")) != "":
		u.merge({"ribs_on": 1.0, "ribs_col": v3(Color(o["stripes"]))})
	for k: String in ["rope2", "check2", "star"]:
		if o.has(k):
			u[k] = v3(Color(o[k]))
	# (anything else the shader takes, by its own name; a colour as a String)
	var paint: Dictionary = o.get("paint", {})
	for k: String in paint:
		u[k] = v3(Color(paint[k])) if paint[k] is String else paint[k]
	return K.material("basics_cloth", SHADER, u)


static func sheet(b, rows: Array, wrap: bool, out: Callable, uv: Callable, uv2: Callable, tint: Callable, part: Callable) -> int:
	return T.sheet(b, rows, wrap, out, uv, uv2, tint, part)


static func flat2(_i: int, _j: int) -> Vector2:
	return Vector2(1.0, 1.0)


# ================================================================ a garment's surfaces, for the trims (trim.gd)

const ROUND := TAU * 0.17        # a torso's girth in the trims' measure
const ARM_ROUND := TAU * 0.07
const LEG_ROUND := TAU * 0.08


# A top's body: x 0 his front's middle, + toward his left, ROUND / 2 his back's; y the height.
static func on_top(sh: Shell) -> Callable:
	return func(q: Vector2, d: float) -> Vector3: return sh.at(q.y, PI * 0.5 - q.x / 0.17, d)


# A sleeve: x 0 along its top, + toward the front; y up the arm (minus how far out along it).
static func on_sleeve(sh: Shell, side: float) -> Callable:
	return func(q: Vector2, d: float) -> Vector3:
		var phi := q.x / 0.07
		return sh.sloped(sh.c.arm(side, -q.y, phi, _sleeve_d(sh, -q.y, phi, side) + d))


# A bottom's hips: as on_top.
static func on_hips(c) -> Callable:
	return func(q: Vector2, d: float) -> Vector3:
		var a := PI * 0.5 - q.x / 0.17
		var p: Vector3 = c.torso(q.y, a, c.jeans_d + d)
		var r := Vector2(p.x, p.z - Cut.AXIS_Z)
		r += r.normalized() * 0.006 * smoothstep(1.12, 1.02, q.y)
		return Vector3(r.x, p.y, r.y + Cut.AXIS_Z)


# One leg: x 0 its front, + toward its outside, y the height.
static func on_leg(c, side: float, o: Dictionary) -> Callable:
	var pt := _leg_pt(c, side, o)
	return func(q: Vector2, d: float) -> Vector3: return pt.call(q.y, q.x / 0.08, d)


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
	var woman := false
	var hoodie := false
	var y_lo := 1.0
	var cols := COLS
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
			cols = 48
		woman = c.kind == "woman"
		y_lo = hem - 0.065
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
				var fall := lerpf(0.4, 0.3, maxf(cos(th), 0.0)) if woman else 0.21
				if hoodie:
					fall *= 0.6
				var e := ease * (0.75 + 0.25 * absf(sin(th))) * lerpf(0.55, 1.0, smoothstep(1.7, 1.55, y))
				if woman and not hoodie:
					# (over her hips it lies close: standing off them as it does off a chest, it flared like a skirt)
					e *= lerpf(1.0, 0.4, smoothstep(1.36, 1.18, y))
				var v := maxf(float(s[1][k]) * 0.75 + float(s[0][k]) * 0.25, float(s[0][k])) + e
				if i > 0:
					v = maxf(v, prev[k] - fall * DY)
				row.append(v)
			prev = row
			rows.append(row)
		# cloth pulled between the chest and the hips bridges the waist part of the way
		var span := (0.42 if woman else 0.6) if hoodie else (0.5 if woman else 0.38)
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
		var k := float(o["fold"]) * (0.72 if woman else 1.0)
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
			# (from under the arm across the chest, and down from the shoulder blade; a bust draws the cloth smooth there)
			if not woman:
				tucks.append([s * 0.95, 1.655 - q * 0.6, 0.0035 * k, 0.42, 0.018, 0.11 * s])
				tucks.append([s * 0.8, 1.6 + q * 0.4, 0.004 * k, 0.45, 0.018, 0.15 * s])
			tucks.append([s * 2.2, 1.63 - q, 0.005 * k, 0.45, 0.018, -0.12 * s])
			tucks.append([s * 2.45, 1.435 - q, 0.006 * k, 0.42, 0.016, 0.06 * s])
			tucks.append([s * 2.3, 1.355 + q * 0.5, 0.0055 * k, 0.5, 0.015, -0.04 * s])

	# How far out the folds stand at (y, th).
	func fold(y: float, th: float) -> float:
		var out := 0.0
		var low := lerpf(1.0, 0.45, smoothstep(1.4, 1.2, y)) if woman and not hoodie else 1.0
		for f: Array in folds:
			var y0: float = f[1]
			if y >= y0:
				continue
			var d := wrapf(th - float(f[0]) - float(f[4]) * (y0 - y), -PI, PI) / float(f[3])
			if absf(d) < 2.5:
				# (a fold's one side is steeper than its other)
				d *= 1.0 + 0.35 * signf(d) * signf(float(f[4]) + 0.001)
				out += float(f[2]) * low * smoothstep(y0, y0 - 0.34, y) * exp(-d * d)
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
			p = sloped(p)
			if k <= 0.0:
				return p
		var q0: Vector3 = c.torso(maxf(y, 1.45), a)
		var q := at_th(y, atan2(q0.x, q0.z - Cut.AXIS_Z), e)
		return q if k >= 1.0 else p.lerp(q, k)

	# The shoulder's slope: nothing of the body is drawn under a top there, so its cloth falls from the neck into the
	# sleeve in one line instead of standing square over the joint (a bare shoulder's cap looks stuffed under cloth).
	func sloped(p: Vector3) -> Vector3:
		var ax := absf(p.x)
		if ax < 0.115 or ax > 0.5 or p.y < 1.78:
			return p
		var end := minf(0.5, float(o["sleeve"]) - 0.05)       # (where the bare arm begins under a short sleeve)
		var k := smoothstep(0.115, 0.27, ax) * smoothstep(end, minf(0.34, end - 0.1), ax) * smoothstep(1.79, 1.88, p.y)
		return Vector3(p.x, p.y - (0.015 if hoodie else 0.019) * k, p.z)

	# How far the hem's cut takes a point of it at angle a up (or down) from a straight hem.
	func low(a: float) -> float:
		match str(o.get("hem_cut", "straight")):
			"tail":
				return lerpf(0.052, -0.016, smoothstep(0.12, 0.8, absf(sin(a))))
			"torn":
				var out := 0.0
				var step := TAU / COLS
				for t: Array in TORN:
					var d := absf(wrapf(a - step * float(t[0]), -PI, PI)) / step
					out = maxf(out, float(t[1]) * maxf(1.0 - d / float(t[2]), 0.0))
				return out - 0.004 * sin(a * 9.0)
		return 0.0

	func drop(y: float, a: float) -> float:
		return y + low(a) * smoothstep(hem + 0.19, hem, y)

	# Over the dip between the neck and the shoulder the cloth is pulled straight: how far up it stands at p (n: which way
	# the body faces there).
	func yoke(p: Vector3, n: Vector3) -> float:
		return (0.0105 if hoodie else 0.0085) * GK.g(absf(p.x) - 0.155, 0.045) * smoothstep(0.35, 0.8, n.y)

	# The direction th of the torso's angle a down where the cloth hangs.
	func th_of(a: float) -> float:
		var q0: Vector3 = c.torso(1.45, a)
		return atan2(q0.x, q0.z - Cut.AXIS_Z)


const RIB_H := 0.044             # a hoodie's ribbed hem
const COLS := 60
const YOKE_TH := 0.0045         # how far a yoke's edge stands off the cloth under it
# A torn hem's notches: [column, how high, how many columns wide each side]
const TORN := [[3, 0.03, 1.0], [8, 0.05, 1.6], [12, 0.024, 1.0], [17, 0.058, 1.8], [22, 0.034, 1.2], [28, 0.046, 1.6], [33, 0.026, 1.0], [38, 0.055, 1.8], [43, 0.03, 1.0], [48, 0.05, 1.7], [54, 0.036, 1.3]]


static func _rows_of(sh: Shell, nl) -> Array:
	# heights from the neckline (as at the shoulder) down to the hem: the body's own rings on the shoulders, even below
	var ys := []
	var top: Array = sh.c.fig.torso_ys(1.62, 1.9035)
	for i in range(top.size() - 1, -1, -1):
		if ys.is_empty() or i == 0 or float(ys[-1]) - float(top[i]) > 0.0065 + 0.009 * smoothstep(1.88, 1.8, float(top[i])):
			ys.append(float(top[i]))
	var y := 1.62 - 0.014
	var end := sh.hem + (RIB_H if sh.hoodie else 0.0)
	var n := int(ceil((1.62 - end) / (0.0215 if sh.hoodie else 0.0195)))
	for i in range(1, n + 1):
		ys.append(lerpf(1.62, end, float(i) / n))
	return ys


# A row's height on column a: drawn down with the neckline near the top.
static func _row_y(y: float, a: float, nl) -> float:
	return y + (nl.y(a) - 1.9035) * smoothstep(1.66, 1.9035, y)


# How far a top's cloth (y, a) goes in under the collar: over the shoulders it is pulled straight, clear of the neck (Shell.yoke), and
# past the collar its raised edge showed its dark underside as a line.
static func _under_collar(sh: Shell, nl, y: float, a: float, p: Vector3, n: Vector3) -> float:
	var k := smoothstep(0.016, 0.002, nl.y(a) - y)
	return (sh.yoke(p, n) + 0.0015) * k if k > 0.0 else 0.0


# The normals where the sleeve and the body meet, from the body itself: [vertex, normal, how much].
static func _settle(m: ArrayMesh, fix: Array) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var nv: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for f: Array in fix:
		nv[f[0]] = nv[f[0]].lerp(f[1], f[2]).normalized()
	arr[Mesh.ARRAY_NORMAL] = nv
	return Cut.packed(arr)


# A sleeve's light round its elbow. The arm bends within 7 cm there (every body's rule), 55 degrees as it stands and up to 90 in
# a run: the forearm turns up to the sky at once, and showed as a paler sleeve sewn on at the crease. The normals turn
# with it over the length of the arm instead (and not quite all the way), so the sleeve is one shade.
const ELBOW_TURN := 0.96         # (55 degrees)
static func _elbow(m: ArrayMesh, elbow: float) -> void:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nv: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cv: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i in v.size():
		var x := absf(v[i].x)
		if x < elbow - 0.24 or v[i].y < 1.6:
			continue
		var own := smoothstep(elbow - 0.035, elbow + 0.035, x)
		# (level where the crease hides the cloth: it is as light just above it as just below)
		var want := 0.36 * smoothstep(elbow - 0.24, elbow - 0.055, x) + 0.34 * smoothstep(elbow + 0.055, elbow + 0.25, x)
		nv[i] = nv[i].rotated(Vector3(0.0, -signf(v[i].x), 0.0), ELBOW_TURN * (want - own))
		# (what is left of the step: the forearm comes out from under the crease a little in its shade)
		var dim := 1.0 - 0.1 * smoothstep(elbow - 0.015, elbow + 0.012, x) * smoothstep(elbow + 0.13, elbow + 0.03, x)
		cv[i] = Color(cv[i].r * dim, cv[i].g * dim, cv[i].b * dim, cv[i].a)
	arr[Mesh.ARRAY_NORMAL] = nv
	arr[Mesh.ARRAY_COLOR] = cv
	var out := Cut.packed(arr)
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out.surface_get_arrays(0), [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)


# The body's normal evened out up and down (cloth lies over the collarbones' little ledges, it doesn't go into them).
static func _soft_n(c, y: float, a: float) -> Vector3:
	var n := Vector3.ZERO
	for d: float in [-0.03, -0.015, 0.0, 0.015, 0.03]:
		n += c.torso_n(y + d, a)
	return n.normalized()


# In front of the armpit the arm coming down crowds the cloth: it is shaded as one soft fold, not a dark dent.
static func _armpit(fix: Array, i: int, p: Vector3, woman: bool) -> void:
	if p.z < 0.0:
		return
	var w := g(absf(p.x) - 0.2, 0.06) * g(p.y - 1.72, 0.055) * smoothstep(0.0, 0.045, p.z) * (0.85 if woman else 0.6)
	if w > 0.02:
		fix.append([i, Vector3(0.0, 0.12, 1.0).normalized(), w])
	if woman:
		# (and the hollow above the bust, beside the arm)
		var w2 := g(absf(p.x) - 0.155, 0.06) * g(p.y - 1.785, 0.04) * smoothstep(0.0, 0.045, p.z) * 0.85
		if w2 > 0.02:
			fix.append([i, Vector3(0.12 * signf(p.x), 0.3, 1.0).normalized(), w2])


# How far a hoodie's cloth at (a row's y, a) lies under the hood's stand (1: out of sight).
static func _tucked(nl, y: float, a: float) -> float:
	var deep := lerpf(0.044, 0.012, smoothstep(2.0, 2.75, absf(wrapf(a + PI * 0.5, -PI, PI))))
	return smoothstep(deep, deep * 0.6, nl.y(a) - _row_y(y, a, nl))


static func _body(b, sh: Shell, nl, tint: Color, fix: Array, yoke = null) -> void:
	var c = sh.c
	var ys := _rows_of(sh, nl)
	var tints := []
	var cut := float(yoke["y"]) if yoke != null else -1.0
	if yoke != null:
		# (the two cloths meet in a doubled row, under the yoke's edge)
		for i in ys.size():
			if float(ys[i]) < cut:
				ys.insert(i, cut)
				ys.insert(i, cut)
				break
		var second := false
		for y: float in ys:
			tints.append(col(yoke["col"]) if y > cut or (y == cut and not second) else tint)
			second = second or y == cut
	var rows := []
	var lift := []
	for i in ys.size():
		# (a yoke's cloth comes out to its edge's height)
		lift.append(YOKE_TH * smoothstep(cut + 0.055, cut + 0.004, ys[i]) if yoke != null and (float(ys[i]) > cut or (ys[i] == cut and ys[i - 1] != cut)) else 0.0)
	for i in ys.size():
		var y: float = ys[i]
		var row := []
		for j in sh.cols:
			var a := TAU * j / sh.cols
			# (under a hood its top edge sinks into the neck: no rim of it shows inside)
			var yy := sh.drop(_row_y(y, a, nl), a)
			var in_d := 0.016 * _tucked(nl, y, a) if sh.hoodie else 0.0
			if not sh.hoodie and yy > 1.8:
				in_d = _under_collar(sh, nl, yy, a, c.torso(yy, a), c.torso_n(yy, a))
			row.append(sh.at(yy, a, lift[i] - in_d))
		rows.append(row)
	var part := P_FLEECE if sh.hoodie else P_JERSEY
	var parts := []
	var hems := []
	var torn := str(sh.o.get("hem_cut", "")) == "torn"
	for y: float in ys:
		parts.append(part)
		hems.append(y - sh.hem if not sh.hoodie and not torn else 1.0)
	if not sh.hoodie:
		# the hem, turned up inside
		for e: Array in [[-0.0012, -0.0014], [0.0004, -0.0034], [0.018, -0.0042]]:
			var row := []
			for j in sh.cols:
				var a := TAU * j / sh.cols
				row.append(sh.at(sh.drop(sh.hem, a) + float(e[0]), a, float(e[1])))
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
			var f := sh.fold(y, sh.th_of(TAU * j / sh.cols))
			ao = 0.8 + 0.2 * smoothstep(0.0, 0.0055, f)
			ao = lerpf(1.0, ao, smoothstep(Shell.FREE, 1.5, y))
		var cc: Color = tints[i] if yoke != null else tint
		return Color(cc.r, cc.g, cc.b, ao)
	var from: int = b.idx.size()
	var base := sheet(b, rows, true, func(p: Vector3) -> Vector3: return p - Vector3(0.0, minf(p.y, 1.62), Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / sh.cols * 0.17, float(ys[mini(i, ys.size() - 1)])),
			func(i: int, j: int) -> Vector2:
				var s := minf(j, sh.cols - j) if j < sh.cols / 4 or j > sh.cols * 3 / 4 else absf(j - sh.cols * 0.5)
				var d := s * TAU / sh.cols * 0.17
				return Vector2(float(hems[i]), d if d < 0.055 and not sh.hoodie and float(ys[mini(i, ys.size() - 1)]) < 1.7 else 1.0), shade, func(i: int) -> float: return parts[i])
	for i in ys.size():
		var w := smoothstep(1.7, 1.76, float(ys[i])) * 0.9
		for j in sh.cols + 1:
			if w > 0.0:
				var a := TAU * (j % sh.cols) / sh.cols
				fix.append([base + i * (sh.cols + 1) + j, _soft_n(c, _row_y(ys[i], a, nl), a), w * lerpf(smoothstep(0.06, 0.11, absf(rows[i][j % sh.cols].x)), 1.0, smoothstep(1.78, 1.83, float(ys[i])))])
			_armpit(fix, base + i * (sh.cols + 1) + j, rows[i][j % sh.cols], sh.woman)
	if sh.hoodie:
		_cut_out(b, from, b.idx.size(), func(q: Vector2) -> bool: return q.y > 1.8 and _tucked(nl, q.y, q.x / 0.17) > 0.95)
		_rib_hem(b, sh, tint)


# A second layer of cloth showing below the hem: {"col", "drop", "edge"}. A torn hem's is cut straight.
static func _under(b, sh: Shell, u: Dictionary) -> void:
	var tc := col(u["col"])
	var dr := float(u.get("drop", 0.026))
	var torn := str(sh.o["hem_cut"]) == "torn"
	var rows := []
	var prof := [[0.085, -0.0052, 0.5], [0.05, -0.005, 0.6], [0.014, -0.0046, 0.72], [-0.004, -0.004, 0.8], [-dr * 0.6, -0.003, 0.96], [-dr, -0.0025, 1.0], [-dr - 0.0012, -0.004, 0.8], [-dr, -0.006, 0.6], [-dr + 0.016, -0.0068, 0.5]]
	for e: Array in prof:
		var row := []
		for j in COLS:
			var a := TAU * j / COLS
			var y := sh.hem + float(e[0]) + (0.0 if torn else sh.low(a))
			row.append(sh.at(y, a, float(e[1])))
		rows.append(row)
	b.group()
	sheet(b, rows, true, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / COLS * 0.17, float(prof[i][0])),
			func(i: int, _j: int) -> Vector2: return Vector2(float(prof[i][0]) + dr if i < 6 else 1.0, 1.0),
			func(i: int, _j: int) -> Color: return Color(tc.r, tc.g, tc.b, prof[i][2]),
			func(_i: int) -> float: return P_JERSEY)
	if str(u.get("edge", "")) != "":
		var on := func(q: Vector2, d: float) -> Vector3:
			var a := PI * 0.5 - q.x / 0.17
			return sh.at(sh.hem - dr + 0.002 + (0.0 if torn else sh.low(a)), a, d - 0.0025)
		T.piping(b, T.ring(on, ROUND, 0.0, COLS), 0.0021, col(u["edge"]), T.P_SATIN, true)


# A hoodie's ribbed hem: a snug band under the bagging fleece.
static func _rib_hem(b, sh: Shell, tint: Color) -> void:
	var rows := []
	var prof := [[RIB_H + 0.002, -0.001, 0.8], [0.003, 0.0018, 1.0], [0.0, 0.0004, 1.0], [0.0004, -0.0036, 0.7], [0.02, -0.005, 0.5]]
	tint = col(sh.o["rib"], tint)
	for e: Array in prof:
		var row := []
		for j in sh.cols:
			row.append(sh.at(sh.hem + float(e[0]), TAU * j / sh.cols, float(e[1])))
		rows.append(row)
	b.group()
	sheet(b, rows, true, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / sh.cols * 0.17, float(prof[i][0])),
			func(i: int, _j: int) -> Vector2: return Vector2(1.0, float([0.98, 0.0, 1.0, 1.0, 1.0][i])),
			func(i: int, _j: int) -> Color: return T.shade(tint, prof[i][2]),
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
		var free := 0.45 if sh.o.get("cuff") != null else 1.0
		d += 0.007 * free * smoothstep(0.36, x1, x) * (0.6 + 0.4 * under)
		d += 0.0026 * free * k * smoothstep(0.34, x1, x) * sin(phi * 3.0 + 0.7 * side)
	return d


static func _sleeve(b, sh: Shell, side: float, tint: Color, fix: Array, yoke = null) -> void:
	var c = sh.c
	var x1 := float(sh.o["sleeve"])
	var sides := 20 if not sh.hoodie else 18
	var xs := []
	for x: float in c.fig.arm_xs(c.fig.ARM_X0, 0.32):
		# (the bare arm's root rings lie closer than thick cloth needs)
		if not sh.hoodie or xs.is_empty() or x - float(xs[-1]) > 0.0085 or x > 0.319:
			xs.append(x)
	var step := 0.0165 if not sh.hoodie else 0.0225
	var n := int(ceil((x1 - 0.32) / step))
	for i in range(1, n + 1):
		xs.append(lerpf(0.32, x1, float(i) / n))
	var tints := []
	if yoke != null:
		var cut := float(yoke["x"])
		for i in xs.size():
			if float(xs[i]) > cut:
				xs.insert(i, cut)
				xs.insert(i, cut)
				break
		var second := false
		for x: float in xs:
			tints.append(col(yoke["col"]) if x < cut or (x == cut and not second) else tint)
			second = second or x == cut
	var tab: Array = c.arm_table(side, sides)
	var rows := []
	for i in xs.size():
		var x: float = xs[i]
		var lift := 0.0
		if yoke != null and (x < float(yoke["x"]) or (x == float(yoke["x"]) and xs[i - 1] != x)):
			lift = float(yoke.get("lift", YOKE_TH)) * smoothstep(float(yoke["x"]) - 0.06, float(yoke["x"]) - 0.004, x)
		var row := []
		for j in sides:
			var phi := TAU * j / sides
			var up := 0.0
			if x < 0.34:
				up = sh.yoke(c.arm(side, x, phi), Cut.arm_nrm(tab, x, j)) * smoothstep(0.34, 0.2, x)
			if sh.hoodie and not sh.o.get("hoodless", false):
				# (its root's top edge, inside the hood, sinks into the shoulder as the body's does)
				up -= 0.018 * smoothstep(0.172, 0.15, x) * smoothstep(0.1, 0.6, cos(phi))
			else:
				# (its open end goes in under the body's cloth over the shoulder, where it lay up to 8 mm over it and showed its
				# dark inside; in front it ends flat on the chest)
				up -= 0.014 * smoothstep(0.149, 0.131, x) * smoothstep(0.25, 0.75, cos(phi))
			row.append(sh.sloped(c.arm(side, x, phi, _sleeve_d(sh, x, phi, side) + up + lift)))
		rows.append(row)
	var hem := []
	for x: float in xs:
		hem.append(x1 - x if not sh.hoodie else 1.0)
	if not sh.hoodie:
		for e: Array in [[0.0012, -0.0014], [-0.0004, -0.0034], [-0.02, -0.0042]]:
			var row := []
			for j in sides:
				var phi := TAU * j / sides
				row.append(sh.sloped(c.arm(side, x1 + float(e[0]), phi, _sleeve_d(sh, x1, phi, side) + float(e[1]))))
			rows.append(row)
			hem.append(1.0)
	b.group()
	var part := P_FLEECE if sh.hoodie else P_JERSEY
	var base := sheet(b, rows, true, func(p: Vector3) -> Vector3:
			var cc: Vector3 = c.arm_c(side, maxf(absf(p.x), 0.3))
			return Vector3(0.0, p.y - cc.y, p.z - cc.z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / sides * 0.07, float(xs[mini(i, xs.size() - 1)])),
			func(i: int, _j: int) -> Vector2: return Vector2(float(hem[i]), 1.0),
			func(i: int, j: int) -> Color:
				if i >= xs.size():
					return Color(tint.r, tint.g, tint.b, 0.6)
				var phi := TAU * j / sides
				var x: float = xs[i]
				var d := _sleeve_d(sh, x, phi, side)
				var dd := (_sleeve_d(sh, x + 0.012, phi, side) + _sleeve_d(sh, x - 0.012, phi, side)) * 0.5 - d
				var cc: Color = tints[i] if yoke != null else tint
				return Color(cc.r, cc.g, cc.b, clampf(1.0 - 60.0 * maxf(dd, 0.0) * smoothstep(0.26, 0.34, x), 0.72, 1.0) if yoke == null or absf(x - float(yoke["x"])) > 0.05 else 1.0),
			func(_i: int) -> float: return part)
	for i in xs.size():
		var w := 1.0 - smoothstep(0.15, 0.25, float(xs[i]))
		for j in sides + 1:
			if w > 0.0:
				fix.append([base + i * (sides + 1) + j, Cut.arm_nrm(tab, xs[i], j % sides), w])
			_armpit(fix, base + i * (sides + 1) + j, rows[i][j % sides], sh.woman)
	if sh.hoodie:
		# the ribbed cuff
		var rib := col(sh.o["rib"], tint)
		var prof := [[-0.003, 0.0066, 0.75], [0.012, 0.0088, 1.0], [0.044, 0.0072, 1.0], [0.0475, 0.0052, 1.0], [0.046, 0.003, 0.7], [0.03, 0.0024, 0.5]]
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
				func(i: int, j: int) -> Vector2: return Vector2(TAU * j / 20.0 * 0.045, float(prof[i][0])),
				func(i: int, _j: int) -> Vector2: return Vector2(1.0, clampf(float(prof[i][0]) / 0.044, 0.0, 0.98) if i in [1, 2] else 1.0),
				func(i: int, _j: int) -> Color: return T.shade(rib, prof[i][2]),
				func(_i: int) -> float: return P_RIB)
	elif sh.o["cuff"] != null:
		_cuff(b, sh, side, sh.o["cuff"])


# A tee's sleeve end turned up in a band: {"col", "edge", "h"}.
static func _cuff(b, sh: Shell, side: float, cf: Dictionary) -> void:
	var c = sh.c
	var x1 := float(sh.o["sleeve"])
	var h := float(cf.get("h", 0.034))
	var tc := col(cf["col"])
	var prof := [[h, 0.0002, 0.6], [h + 0.0012, 0.0028, 0.8], [h - 0.0014, 0.0052, 1.0], [h * 0.5, 0.0062, 1.0], [0.002, 0.0056, 1.0], [-0.0022, 0.0034, 0.9], [-0.0014, -0.001, 0.6], [0.014, -0.0034, 0.5]]
	var rows := []
	for e: Array in prof:
		var row := []
		for j in 24:
			var phi := TAU * j / 24.0
			row.append(c.arm(side, x1 - float(e[0]), phi, _sleeve_d(sh, x1 - float(e[0]), phi, side) + float(e[1])))
		rows.append(row)
	b.group()
	sheet(b, rows, true, func(p: Vector3) -> Vector3:
			var cc: Vector3 = c.arm_c(side, absf(p.x))
			return Vector3(0.0, p.y - cc.y, p.z - cc.z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / 24.0 * 0.07, float(prof[i][0])), flat2,
			func(i: int, _j: int) -> Color: return T.shade(tc, prof[i][2]),
			func(_i: int) -> float: return P_RIB)
	if str(cf.get("edge", "")) != "":
		T.piping(b, T.ring(on_sleeve(sh, side), ARM_ROUND, -(x1 - h - 0.0005), 24, 0.0032), 0.0024, col(cf["edge"]), T.P_SATIN, true)


# ================================================================ a crew collar

static func _crew(b, sh: Shell, nl, tint: Color) -> void:
	var c = sh.c
	var n := 42
	# [how far up the neck from the seam, how far off the skin]
	var prof := [[-0.0035, sh.lie - 0.001], [-0.001, sh.lie + 0.0016], [0.003, sh.lie + 0.0024], [0.01, sh.lie + 0.0022], [0.0155, sh.lie + 0.001], [0.0175, sh.lie - 0.0012],
			[0.0165, sh.lie - 0.0034], [0.011, -0.0005], [0.004, -0.007]]
	# (its inside runs down into the neck: no gap beside it)
	var wide := float(sh.o.get("band", 1.0))
	var rows := []
	for e: Array in prof:
		var row := []
		for j in n:
			var a := TAU * j / n
			row.append(c.torso(c.along(a, nl.y(a), float(e[0]) * wide), a, float(e[1])))
		rows.append(row)
	b.group()
	sheet(b, rows, true, func(p: Vector3) -> Vector3: return p - Vector3(0.0, 1.8, Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / n * 0.1, float(prof[i][0])), flat2,
			func(i: int, _j: int) -> Color: return Color(tint.r, tint.g, tint.b, [0.7, 0.85, 1.0, 1.0, 1.0, 0.9, 0.85, 0.8, 0.7][i]),
			func(_i: int) -> float: return P_RIB)
	if str(sh.o.get("neck_edge", "")) != "":
		var line := [[], []]
		for j in 48:
			var a := TAU * j / 48.0
			var y: float = c.along(a, nl.y(a), -0.0025)
			line[0].append(c.torso(y, a, sh.lie + 0.0012))
			line[1].append(c.torso_n(y, a))
		T.piping(b, line, 0.0024, col(sh.o["neck_edge"]), T.P_SATIN, true)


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


# A point of the hood: i steps of n round (from his left of the throat, behind, to his right), s along the cross-section
# (0 .. 14, HOOD_*'s points; -1: tucked down inside the collar onto the neck, so nothing shows between them).
static func _hood_pt(sh: Shell, nl, i: int, n: int, s: float) -> Vector3:
	var c = sh.c
	var size := float(sh.o["hood"])
	var t := float(i) / n
	var a := _hood_a(t)
	var q := absf(wrapf(a + PI * 0.5, -PI, PI))       # 0 right behind .. PI the throat
	var ws := smoothstep(0.35, 1.25, q)
	var wf := smoothstep(1.75, 2.75, q)
	var end := smoothstep(0.0, 0.05, minf(t, 1.0 - t))
	var ruck := 1.0 + 0.1 * sin(q * 6.3 + 0.7) * smoothstep(0.15, 0.6, q) + 0.05 * sin(a * 11.0 + 0.4)
	var over := 0.004 * smoothstep(0.55, 0.8, t)             # (his right front laps over his left at the throat)
	var j := clampi(int(s), 0, HOOD_BACK.size() - 2)
	var f := clampf(s - j, 0.0, 1.0)
	var at := func(tab: Array) -> Vector2: return Vector2(tab[j][0], tab[j][1]).lerp(Vector2(tab[j + 1][0], tab[j + 1][1]), f)
	var p: Vector2 = (at.call(HOOD_BACK) as Vector2).lerp(at.call(HOOD_SIDE), ws).lerp(at.call(HOOD_FRONT), wf)
	p.x *= lerpf(1.0, size, 1.0 - wf)
	# (the bag's point: longest in the middle of the back)
	p.x += 0.022 * size * g(q, 0.55) * smoothstep(0.05, 0.13, p.x)
	var e := (p.y - 0.004) * ruck * lerpf(0.55, 1.0, end) + 0.004 + over * end
	var d := sh.lie - 0.004 + e
	if s < 0.0:
		p.x += 0.007
		d = -0.005
	return c.torso(c.along(a, nl.y(a), -p.x + 0.002), a, d)


# The torso's angle t of the way round a hood (closer steps toward the throat's two ends).
static func _hood_a(t: float) -> float:
	return PI * 0.5 - 0.035 - (t - 0.035 * sin(TAU * t)) * (TAU - 0.05)


static func _hood(b, sh: Shell, nl, tint: Color, lining: Color, fix: Array) -> void:
	var n := 40
	var lined: bool = sh.o["stars"] or str(sh.o["lining"]) != ""
	# One sheet in three cloths: the stand up from the neck, the lining in the hollow, the bag behind. Where two meet the
	# points are doubled, so the change is a clean line. (The lining was a second skin a millimetre over the first: pressed
	# under hair the two showed through each other in ragged patches.) In front the lining narrows away to nothing.
	var cols := []           # [which cloth, how far across it]
	for e: Array in [[0, [-1.0, 0.0, 0.25, 0.5, 0.75, 1.0]], [1, [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]], [2, [0.0, 1.0 / 6.0, 2.0 / 6.0, 0.5, 4.0 / 6.0, 5.0 / 6.0, 1.0]]]:
		for f: float in e[1]:
			cols.append([e[0], f])
	var rows := []
	var ss := []             # each point's place along the cross-section
	for i in n + 1:
		var t := float(i) / n
		var from := lerpf(8.0, 3.0, smoothstep(0.09, 0.24, minf(t, 1.0 - t)))
		var row := []
		var sr := []
		for e: Array in cols:
			var f: float = e[1]
			var s := f if f < 0.0 else (from * f if e[0] == 0 else (lerpf(from, 8.0, f) if e[0] == 1 else 8.0 + 6.0 * f))
			sr.append(s)
			row.append(_hood_pt(sh, nl, i, n, s))
		rows.append(row)
		ss.append(sr)
	b.group()
	var base := sheet(b, rows, false, func(p: Vector3) -> Vector3: return p - Vector3(0.0, 1.8, Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2:
				var u := _hood_a(float(i) / n) * 0.12
				return Vector2(u * 1.3, 0.013 * float(ss[i][j])) if cols[j][0] == 1 and lined else Vector2(u, 0.02 * float(ss[i][j])),
			flat2,
			func(i: int, j: int) -> Color:
				var s: float = ss[i][j]
				if cols[j][0] == 1 and lined:
					return T.shade(lining, 0.95 - 0.22 * sin(PI * clampf(cols[j][1], 0.0, 1.0)))
				var hollow := 0.0 if lined else g(s - 5.6, 1.7) * smoothstep(0.62, 0.3, absf(float(i) / n - 0.5) * 2.0)
				var front := smoothstep(1.3, 2.0, absf(wrapf(_hood_a(float(i) / n) + PI * 0.5, -PI, PI)))
				return T.shade(tint.lerp(lining, hollow), (1.0 - 0.25 * hollow) * lerpf(0.6, 1.0, lerpf(smoothstep(-1.4, 0.6, s), 1.0, 0.7 * front) * smoothstep(14.4, 12.2, s))),
			func(_i: int) -> float: return P_FLEECE)
	# (in front its inner edge is a thin strip nearly side-on to the light: with its own normals it broke up in dark teeth)
	for i in n + 1:
		var a := _hood_a(float(i) / n)
		var w := smoothstep(1.3, 2.0, absf(wrapf(a + PI * 0.5, -PI, PI)))
		if w > 0.0:
			for j in 4:
				fix.append([base + i * cols.size() + j, _soft_n(sh.c, nl.y(a), a), w * [0.9, 0.9, 0.6, 0.3][j]])
	if sh.o["stars"]:
		for i in n + 1:
			for j in cols.size():
				if cols[j][0] == 1:
					b.part[base + i * cols.size() + j] = T.P_STARS
	if sh.o["horns"] != null:
		var hc := col(sh.o["horns"]["col"])
		for s: float in [-1.0, 1.0]:
			var p := _hood_pt(sh, nl, int(n * (0.5 - 0.17 * s)), n, 8.7)
			var sx := signf(p.x)
			var path := K.spline([p - Vector3(0.0, 0.007, 0.0), p + Vector3(0.009 * sx, 0.016, -0.006), p + Vector3(0.024 * sx, 0.034, -0.01), p + Vector3(0.031 * sx, 0.056, -0.008), p + Vector3(0.025 * sx, 0.077, -0.002)], 7)
			T.cone(b, path, 0.0165, hc, col(sh.o["horns"]["tip"]), P_FLEECE)
			var ring := [[], []]
			for i in 12:
				var a := TAU * i / 12.0
				ring[0].append(p + Vector3(cos(a) * 0.0172, 0.003, sin(a) * 0.0172))
				ring[1].append(Vector3(cos(a), 0.4, sin(a)).normalized())
			T.piping(b, ring, 0.003, col(sh.o["horns"]["tip"]), T.P_SATIN, true)
	# the hood's open edge: a stitched hem rolled round its lip, standing clear of the cloth all the way and diving into it at
	# both ends (lying half in it, it came and went in thin dark scratches)
	var lip := [[], []]
	for i in range(int(n * 0.05), n - int(n * 0.05) + 1):
		var p := _hood_pt(sh, nl, i, n, 8.35)
		var nn := (_hood_pt(sh, nl, mini(i + 1, n), n, 8.35) - _hood_pt(sh, nl, i - 1, n, 8.35)).cross(_hood_pt(sh, nl, i, n, 8.9) - _hood_pt(sh, nl, i, n, 7.8)).normalized()
		nn *= signf(nn.dot(p - Vector3(0.0, 1.8, Cut.AXIS_Z)))
		var t := float(i) / n
		var k := smoothstep(0.05, 0.14, minf(t, 1.0 - t))
		lip[0].append(p + nn * lerpf(-0.005, 0.0012, k))
		lip[1].append(nn)
	var ec := col(sh.o["hood_edge"], tint)
	T.piping(b, lip, 0.0046, ec, P_FLEECE if str(sh.o["hood_edge"]) == "" else T.P_SATIN)


# ================================================================ a kangaroo pocket and drawstrings

static func _pocket(b, sh: Shell, tint: Color) -> void:
	var lo := sh.hem + RIB_H + 0.002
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
	var on := func(q: Vector2, d: float) -> Vector3: return sh.at_th(q.y, q.x / 0.142, d)
	if str(sh.o["pocket_edge"]) != "":
		var ec := col(sh.o["pocket_edge"])
		var pts := []
		var ds := []
		for i in 25:
			# up one mouth, across the top, down the other
			var t := i / 24.0
			var v := lerpf(0.27, 1.0, minf(minf(t, 1.0 - t) / 0.4, 1.0))
			var sx := clampf((t - 0.4) / 0.2, 0.0, 1.0) * 2.0 - 1.0
			pts.append(Vector2(half.call(v) * sx, lerpf(lo, hi, v)))
			ds.append(0.004 + 0.0062 * smoothstep(0.25, 0.4, v) * smoothstep(1.0, 0.86, v))
		var line := [[], []]
		for i in pts.size():
			line[0].append(on.call(pts[i], ds[i]))
			line[1].append(T.nrm(on, pts[i]))
		T.piping(b, line, 0.0032, ec)
	if sh.o["feather"] != null:
		var fc: Dictionary = sh.o["feather"]
		T.feather(b, func(q: Vector2, d: float) -> Vector3: return on.call(q, d + 0.0046 + 0.002 * g(q.y - lerpf(lo, hi, 0.28), 0.06)), [Vector2(0.03, lo + 0.022), Vector2(0.021, lo + 0.06), Vector2(0.001, lo + 0.1), Vector2(-0.03, lo + 0.138)], 0.0185, col(fc["col"]), col(fc["rib"]), 0.0004, 30)


static func _strings(b, sh: Shell, nl, cord: Color, tip: Color) -> void:
	var cr := float(sh.o["cord_r"])
	var big := cr / 0.0036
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
			var p := sh.at(y, a, 0.0045 * big + 0.008 * (1.0 - t) * (1.0 - t))
			pts.append(p)
		var path := K.spline(pts, 11)
		b.group()
		b.paint(Color(cord.r, cord.g, cord.b, 1.0), P_CORD)
		b.round_tube(path, Vector3.RIGHT, 5, func(_t: float) -> float: return cr, false)
		var e: Vector3 = path[path.size() - 1]
		var d: Vector3 = (e - (path[path.size() - 3] as Vector3)).normalized()
		b.group()
		b.paint(Color(tip.r, tip.g, tip.b, 1.0), P_METAL)
		b.round_tube([e - d * 0.001, e + d * 0.003, e + d * 0.013 * big, e + d * 0.02 * big], Vector3.RIGHT, 6, func(t: float) -> float: return (0.0048 - 0.0012 * t) * big, true)
		# (the eyelet it comes out of)
		var ring := []
		var c0: Vector3 = sh.c.torso(y0, a0, sh.lie + 0.0165)
		var nn: Vector3 = sh.c.torso_n(y0, a0)
		var sx := nn.cross(Vector3.UP).normalized()
		var up := sx.cross(nn)
		for i in 11:
			var an := TAU * i / 10.0
			ring.append(c0 + (sx * cos(an) + up * sin(an)) * 0.0056 * minf(big, 1.35))
		b.group()
		b.round_tube(ring, nn, 3, func(_t: float) -> float: return 0.0014 * big, false)


# ================================================================ a top

static func top(sk: Skeleton3D, prefix: String, skin_hex: String, opts: Dictionary) -> void:
	var o: Dictionary = (HOODIE if str(opts.get("cut", "tee")) == "hoodie" else TEE).merged(opts, true)
	var c = Cut.on(sk)
	var key := "%s %s" % [c.kind, str(o)]
	var nl = c.neckline(o["neck"][0], o["neck"][1], o["neck"][2], o["neck"][3])
	var cloth := col(o["cloth"])
	if not _cache.has(key):
		_cache[key] = _top_mesh(c, o, nl)
	c.put_skin_top(sk, prefix, skin_hex, nl, float(o["sleeve"]) + (0.04 if o["cut"] == "hoodie" else 0.028))
	K.put(sk, prefix + "Cloth", _cache[key], look_mat(o, col(o["stitch"], cloth.darkened(0.16))))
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


# Where a yoke's edge goes on from the yoke's own cloth the two are lit as one.
static func _one_light(b, sh: Shell, yoke: Dictionary, fix: Array) -> void:
	var yc := col(yoke["col"])
	var y0 := float(yoke["y"])
	var x0 := float(yoke["x"])
	var ons := {0: on_top(sh), 1: on_sleeve(sh, 1.0), -1: on_sleeve(sh, -1.0)}
	for i in b.v.size():
		var cc: Color = b.col[i]
		if absf(cc.r - yc.r) + absf(cc.g - yc.g) + absf(cc.b - yc.b) > 0.002:
			continue
		var p: Vector3 = b.v[i]
		var u: Vector2 = b.uv[i]
		# (an edge's UV is its place on the surface; the cloth's own runs the other way round)
		var arm := absf(p.x) > 0.27
		var away := absf(absf(u.y) - x0) if arm else absf(u.y - y0)
		var w := smoothstep(0.034, 0.012, away)
		if w <= 0.0 or b.part[i] != P_FLEECE:
			continue
		var on: Callable = ons[int(signf(p.x)) if arm else 0]
		var q := Vector2(u.x, -absf(u.y))
		if not arm:
			q = Vector2((PI * 0.5 - atan2(p.z - Cut.AXIS_Z, p.x)) * 0.17, u.y)
		fix.append([i, T.nrm(on, q), w])


# Faces wholly under another layer of cloth, left out of the bag's triangles from..to: hid(a corner's UV) for all three.
static func _cut_out(b, from: int, to: int, hid: Callable) -> void:
	var keep := PackedInt32Array(b.idx.slice(0, from))
	for t in range(from, to, 3):
		if not (hid.call(b.uv[b.idx[t]]) and hid.call(b.uv[b.idx[t + 1]]) and hid.call(b.uv[b.idx[t + 2]])):
			keep.append_array(b.idx.slice(t, t + 3))
	keep.append_array(b.idx.slice(to))
	b.idx = keep


# Is q well under the edge line of a layer that reaches up to it?
static func _below(edge: Array, q: Vector2) -> bool:
	if q.x < float(edge[0].x) + 0.012 or q.x > float(edge[-1].x) - 0.012:
		return false
	for i in edge.size() - 1:
		var a: Vector2 = edge[i]
		var e: Vector2 = edge[i + 1]
		if maxf(a.x, e.x) > q.x - 0.012 and minf(a.x, e.x) < q.x + 0.012 and minf(a.y, e.y) < q.y + 0.011:
			return false
	return true


static func _top_mesh(c, o: Dictionary, nl) -> ArrayMesh:
	var sh := Shell.new(c, o)
	var cloth := col(o["cloth"])
	var rib := col(o["rib"], cloth)
	var b := K.Bag.new()
	var fix := []
	var yoke = o.get("yoke")
	b.use(_hem_rule(c.rule()))
	var from := [b.idx.size()]
	_body(b, sh, nl, cloth, fix, yoke)
	from.append(b.idx.size())
	if o.get("under") != null:
		_under(b, sh, o["under"])
	if sh.hoodie and o["flames"] != null:
		# (the pocket lies over the front's middle)
		var y0 := sh.hem + RIB_H
		var edge := T.flames(0.126, ROUND - 0.126, y0 + 0.014, 0.075, 0.2, 9, 1.7, 0.5, 5)
		_cut_out(b, from[0], from[1], func(q: Vector2) -> bool: return q.y > 1.0 and _below(edge, Vector2(fposmod(PI * 0.085 - q.x, ROUND), q.y)))
		T.applique(b, on_top(sh), y0 - 0.002, edge, 0.0034, col(o["flames"]["col"]), P_FLEECE, 0.0032, col(o["flames"]["edge"]), false, true)
	if sh.hoodie and o["pocket"]:
		_pocket(b, sh, col(o["pocket_col"], cloth))
	b.use(c.rule())
	for side: float in [-1.0, 1.0]:
		var at: int = b.idx.size()
		_sleeve(b, sh, side, cloth, fix, yoke)
		if sh.hoodie:
			# (the sleeve's root on top of the shoulder lies inside the hood: its rim showed there)
			_cut_out(b, at, b.idx.size(), func(q: Vector2) -> bool: return absf(q.y) < 0.166 and absf(q.y) > 0.12 and cos(q.x / 0.07) > 0.3)
		if sh.hoodie and o["flames"] != null:
			var y1 := -(float(o["sleeve"]) + 0.002)
			var edge := T.flames(0.0, ARM_ROUND, y1 + 0.02, 0.06, 0.16, 4, 4.0 + side, 0.5, 5)
			_cut_out(b, at, b.idx.size(), func(q: Vector2) -> bool: return _below(edge, Vector2(q.x, -q.y)))
			T.applique(b, on_sleeve(sh, side), y1, edge, 0.0056, col(o["flames"]["col"]), P_FLEECE, 0.003, col(o["flames"]["edge"]), true, true)
	if yoke != null:
		var yc := col(yoke["col"])
		var ye := col(yoke["edge"])
		var r := float(yoke.get("deep", 0.05))
		T.applique(b, on_top(sh), float(yoke["y"]) + 0.003, T.scallops(-ROUND * 0.5, ROUND * 0.5, float(yoke["y"]) - 0.004, r, 10, 6), YOKE_TH, yc, P_FLEECE, 0.0036, ye, true, true)
		for side: float in [-1.0, 1.0]:
			T.applique(b, on_sleeve(sh, side), -float(yoke["x"]) + 0.003, T.scallops(0.0, ARM_ROUND, -float(yoke["x"]) - 0.003, r * 0.8, 5, 6), YOKE_TH, yc, P_FLEECE, 0.0034, ye, true, true)
	if yoke != null:
		_one_light(b, sh, yoke, fix)
	if sh.hoodie:
		_hood(b, sh, nl, cloth, col(o["lining"], cloth.darkened(0.3)), fix)
		_strings(b, sh, nl, col(o["cord"]), col(o["tip"]))
	else:
		_crew(b, sh, nl, rib)
	var m := _settle(b.commit(), fix)
	if sh.hoodie:
		_elbow(m, c.fig.ELBOW_X)
	return m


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


# The figure's own rings lie closer over the hips than plain cloth needs: every other one there is passed over.
static func _thin(b, c, at: int, segs: int) -> void:
	# (a woman's own rings may have more points than asked for)
	var tris := 0
	for q in range(b.idx.size() - 1, -1, -3):
		if b.idx[q] < at:
			break
		tris += 1
	segs = b.v.size() - at - tris / 2
	var n: int = (b.v.size() - at) / maxi(segs, 1)
	if segs < 12 or n * segs != b.v.size() - at:
		return
	var keep := []
	for i in n:
		var y: float = b.v[at + i * segs + segs / 4].y
		if keep.is_empty() or i == n - 1 or y - float(b.v[at + int(keep[-1]) * segs + segs / 4].y) > (0.0185 if y > 1.0 else 0.0115):
			keep.append(i)
	var first := at
	var k := 0
	while k < b.idx.size() and (b.idx[k] < at):
		k += 1
	b.idx.resize(k)
	for r in keep.size() - 1:
		for j in segs:
			var a: int = first + int(keep[r]) * segs + j
			var a1: int = first + int(keep[r]) * segs + (j + 1) % segs
			var e: int = first + int(keep[r + 1]) * segs + j
			var e1: int = first + int(keep[r + 1]) * segs + (j + 1) % segs
			var m: Vector3 = (b.v[a] + b.v[a1] + b.v[e] + b.v[e1]) * 0.25
			var out: Vector3 = c.torso_n(maxf(m.y, 0.97), atan2(m.z - Cut.AXIS_Z, m.x))
			b.tri(a, a1, e1, out)
			b.tri(a, e1, e, out)


# How worn the cloth is at p on the hips and the top of the thighs, and how open to the light it is there.
static func _rubbed(p: Vector3) -> float:
	var seat := smoothstep(-0.03, -0.1, p.z) * g(p.y - 1.08, 0.09) * smoothstep(0.02, 0.06, absf(p.x))
	var thigh := smoothstep(0.03, 0.09, p.z) * smoothstep(1.16, 1.02, p.y) * smoothstep(0.03, 0.08, absf(p.x))
	return clampf(0.4 * seat + 0.55 * thigh, 0.0, 1.0)


static func _groin(p: Vector3) -> float:
	return 1.0 - 0.3 * smoothstep(1.03, 0.97, p.y) * smoothstep(0.07, 0.0, absf(p.x))


static func _hips(b, c, o: Dictionary, tint: Color, worn: Color) -> void:
	var part := _weave(o)
	var top: float = c.jeans_top
	var d: float = c.jeans_d
	b.group()
	b.paint(tint, part)
	var segs := 36 if c.kind == "woman" else 40
	# (its top is under the waistband)
	var at: int = c.hips(b, d, top - 0.028, segs)
	_thin(b, c, at, segs)
	# Every upper has its own hips under these, down to the same crotch: lowest down the cloth stands off further, and hangs
	# lower between the legs, so they never come through; it also laps over the thighs in one clean fold.
	# Each point moves with the body's own point under it (not with where it was moved to: at the groin that is another
	# thigh's share, and a sprint's lifted knee opened it).
	var skin := K.Bag.new()
	skin.use(c.rule())
	c.hips(skin, 0.0008, top - 0.028, 36 if c.kind == "woman" else 40)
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
		b.uv2[i] = Vector2(1.0, s if s < 0.056 else 1.0)
		var cc := tint.lerp(worn, _rubbed(p))
		b.col[i] = Color(cc.r, cc.g, cc.b, _groin(p))
	# the waistband
	var bh := 0.036
	var bd: float = d + c.waist_out
	var prof := [[-0.0012 - bh, d - 0.001], [-bh, bd], [-bh * 0.55, bd + 0.0006], [-0.004, bd + 0.0002], [-0.0008, bd - 0.0012], [0.0, bd - 0.0032], [-0.006, d - 0.005]]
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
		ribbon(b, pk[0], pk[1], 0.0115, 0.0022, col(o["pocket_edge"], tint), part)
		var yk := _on_hips(c, [[y0 - 0.05, 0.002 * s], [y0 - 0.036, 0.06 * s], [y0 - 0.026, hw * 0.92 * s]], d + 0.0002, 12, true)
		ribbon(b, yk[0], yk[1], 0.0075, 0.0009, tint, part)
		_back_pocket(b, c, o, s, y0 - 0.066, d, tint, worn)
		if str(o["cut"]) == "jeans" or str(o["weave"]) == "denim":
			for q: Array in [[pk[0][1], pk[1][1]], [pk[0][10], pk[1][10]]]:
				_rivet(b, q[0], q[1], 0.0034, col(o["metal"]), 0.0024)
		if o["flaps"] != null:
			var fl2: Dictionary = o["flaps"]
			var on := on_hips(c)
			var fa := Vector2(ROUND * 0.5 - 0.094 * s, y0 - 0.078)
			T.patch(b, on, fa, 0.108, 0.04, 0.0034, col(fl2["col"]), part, {"point": 0.014, "cut": 0.004, "nu": 8, "nv": 4, "puff": 0.001})
			if str(fl2.get("edge", "")) != "":
				var e := []
				for u: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
					e.append(fa + Vector2(u * 0.054, -0.02 + 0.004 * u * u - 0.014 * (1.0 - absf(u))))
				T.piping(b, T.run(on, e, 0, 0.002, false), 0.0024, col(fl2["edge"]))
			T.button(b, on, fa + Vector2(0, -0.016), 0.0085, col(fl2["button"]), P_METAL, 0.0038)
	# belt loops
	for e: Array in [] if o["belt"] != null else [[0.075, false], [-0.075, false], [0.13, true], [-0.13, true], [0.0, true]]:
		var lp := _on_hips(c, [[top + 0.0015, e[0]], [top - 0.006, e[0]], [top - bh * 0.6, e[0]], [top - bh - 0.004, e[0]], [top - bh - 0.009, e[0]]], bd + 0.0003, 7, e[1])
		ribbon(b, lp[0], lp[1], 0.0125, 0.0018, tint, part)
	if o["belt"] != null:
		return
	# the button
	var ab: float = c.a_at(top - bh * 0.5, 0.004)
	_rivet(b, c.torso(top - bh * 0.5 - 0.006, ab, bd + 0.0006), c.torso_n(top - bh * 0.5, ab), 0.0085, col(o["metal"]), 0.004)


static func _rivet(b, p: Vector3, n: Vector3, r: float, c: Color, h: float) -> void:
	T.dome(b, p, n, r, h, c)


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


# One leg's cloth, falling straight (garment_kit.gd's trouser_pt, on this body): (y, angle from the front toward the
# outside, off the cloth) -> the point.
static func _leg_pt(c, side: float, o: Dictionary) -> Callable:
	var jeans := str(o["cut"]) == "jeans"
	var hem := float(o["hem"])
	var ease := float(o["ease"])
	var kr: float = c.leg_point(side, c.KNEE.y, PI * 0.5).distance_to(c.leg_center(side, c.KNEE.y))
	var turn := float(o["turnup"])
	var t := {"hem": hem, "ease_top": 0.008, "ease_knee": ease, "phase": 0.9 if side > 0.0 else 2.4}
	if jeans:
		var stack := float(o["stack"])
		t.merge({"hang": kr + ease + 0.004, "taper": 0.94, "stack": stack if stack >= 0.0 else (0.0045 if turn <= 0.0 else 0.0025), "knee": 0.0024, "drop": 0.012 if turn <= 0.0 else 0.0, "fold_h": 0.15})
	return func(y: float, a: float, e: float) -> Vector3:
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


static func _leg(b, c, side: float, o: Dictionary, tint: Color, worn: Color) -> void:
	var jeans := str(o["cut"]) == "jeans"
	var hem := float(o["hem"])
	var part := _weave(o)
	var turn := float(o["turnup"])
	# (a multiple of four, so a row of points runs down each seam)
	var n := 20
	var ys := []
	# (from well up inside the hips' shell; a turned-up cuff hides the cloth behind it)
	for y: float in GK.trouser_ys(c, 1.145, hem, 0.15, jeans):
		if turn > 0.0 and y > hem + 0.0001 and y < hem + turn - 0.012:
			continue
		if ys.is_empty() or y <= hem + 0.0001 or (float(ys[-1]) - y > 0.0265 and y > hem + 0.009):
			ys.append(y)
	if turn > 0.0 and float(ys[-1]) > hem + 0.0001:
		ys.append(hem)          # (some bodies' last row stops just short of it: the cloth has to reach down into the cuff)
	var pt := _leg_pt(c, side, o)
	var rows := []
	for y: float in ys:
		var row := []
		for j in n:
			row.append(pt.call(y, TAU * j / n, 0.0))
		rows.append(row)
	for e: Array in [[-0.0012, -0.0014], [0.0004, -0.0036], [0.02, -0.0075]] if turn <= 0.0 else []:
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
				return Vector2(float(ys[i]) - hem if i < ys.size() and turn <= 0.0 and str(o["fray"]) == "" else 1.0, s if s < 0.056 and i < ys.size() else 1.0),
			func(i: int, j: int) -> Color:
				if i >= ys.size():
					return Color(tint.r, tint.g, tint.b, 0.5)
				var a := TAU * j / n
				var y: float = ys[i]
				var f := smoothstep(0.2, 0.95, cos(a)) * (0.75 * g(y - 0.86, 0.17) + 0.8 * g(y - 0.615, 0.06))
				f += 0.35 * smoothstep(-0.4, -0.95, cos(a)) * g(y - 0.95, 0.12)
				var p0: Vector3 = rows[i][j % n]
				var hip := smoothstep(0.9, 0.99, y)
				var cc := tint.lerp(worn, lerpf(clampf(f, 0.0, 1.0), _rubbed(p0), hip))
				var inn := smoothstep(0.92, 1.02, y) * smoothstep(-0.5, -0.95, sin(a))
				var q: Vector3 = c.leg_center(side, p0.y)
				var r := Vector2(p0.x - q.x, p0.z - q.z).length()
				var dent := 0.0
				if i > 1 and i < ys.size() - 2:
					var p1: Vector3 = rows[i - 2][j % n]
					var p2: Vector3 = rows[i + 2][j % n]
					dent = maxf((Vector2(p1.x - q.x, p1.z - q.z).length() + Vector2(p2.x - q.x, p2.z - q.z).length()) * 0.5 - r, 0.0)
				return Color(cc.r, cc.g, cc.b, lerpf(clampf(1.0 - 0.35 * inn - 90.0 * dent, 0.62, 1.0), _groin(p0), hip)),
			func(_i: int) -> float: return part)
	if turn > 0.0:
		var tc := col(o["turnup_col"])
		var prof := [[turn + 0.0008, 0.001], [turn - 0.0006, 0.0056], [turn * 0.5, 0.0072], [0.002, 0.0066], [-0.0022, 0.0042], [-0.0016, -0.0005], [0.02, -0.0075]]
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
				func(i: int, _j: int) -> Color: return Color(tc.r, tc.g, tc.b, [0.7, 1.0, 1.0, 1.0, 0.9, 0.7, 0.5][i]),
				func(_i: int) -> float: return part)
		if str(o["turnup_edge"]) != "":
			T.piping(b, T.ring(on_leg(c, side, o), LEG_ROUND, hem + turn + 0.0004, 28, 0.0036), 0.0026, col(o["turnup_edge"]), T.P_SATIN, true)
	_leg_trims(b, c, side, o, tint)


# A point down the outside of a leg, `x` in front of its seam: on the hips' cloth high up, the leg's lower down.
static func _outside(c, side: float, o: Dictionary) -> Callable:
	var hips := on_hips(c)
	var leg := on_leg(c, side, o)
	return func(q: Vector2, d: float) -> Vector3:
		var p: Vector3 = leg.call(Vector2(0.08 * PI * 0.5 - q.x, q.y), d)
		if q.y < 0.94:
			return p
		var h: Vector3 = hips.call(Vector2(side * (0.17 * PI * 0.5 - q.x), q.y), d)
		# (above the thigh there is no leg: only the hips)
		return p.lerp(h, maxf(clampf(0.5 + (h.x - p.x) * side / 0.006, 0.0, 1.0), smoothstep(1.07, 1.13, q.y)))


static func _leg_trims(b, c, side: float, o: Dictionary, tint: Color) -> void:
	var part := _weave(o)
	var hem := float(o["hem"])
	var on := on_leg(c, side, o)
	for e: Dictionary in o["pipes"]:
		var line := []
		var y := float(c.jeans_top) - 0.042
		var end := hem + float(o["turnup"]) + 0.002
		var n := int(ceil((y - end) / 0.026))
		for i in n + 1:
			line.append(Vector2(float(e.get("x", 0.0)), lerpf(y, end, float(i) / n)))
		T.piping(b, T.run(_outside(c, side, o), line, 0, 0.0006, false), float(e.get("r", 0.0026)), col(e["col"]))
	if str(o["fray"]) != "":
		var pt := _leg_pt(c, side, o)
		var line := [[], []]
		for i in 56:
			var a := TAU * i / 56.0
			line[0].append(pt.call(hem + 0.001, a, -0.001))
			line[1].append((pt.call(hem + 0.02, a, 0.01) as Vector3) - (pt.call(hem + 0.02, a, 0.0) as Vector3))
			line[1][-1] = (line[1][-1] as Vector3).normalized()
		T.fringe(b, line, 0.017, Vector3.DOWN, 0.0042, col(o["fray"]), T.P_SATIN, side * 3.0)
		T.fringe(b, line, 0.011, Vector3.DOWN, 0.006, tint, T.P_SATIN, side * 7.0 + 1.0)
	if o["feather"] != null and side > 0.0:
		var f: Dictionary = o["feather"]
		var y0 := hem + float(o["turnup"]) + 0.012
		T.feather(b, on, [Vector2(0.066, y0), Vector2(0.058, y0 + 0.14), Vector2(0.034, y0 + 0.3), Vector2(0.044, y0 + 0.47), Vector2(0.074, y0 + 0.6)], 0.037, col(f["col"]), col(f["rib"]), 0.0016, 40)
		T.feather(b, on, [Vector2(0.076, y0 + 0.01), Vector2(0.1, y0 + 0.09), Vector2(0.108, y0 + 0.18), Vector2(0.1, y0 + 0.27)], 0.021, col(f.get("col2", f["col"])), col(f["rib"]), 0.0016, 20)
	if o["patch"] != null and side < 0.0:
		var q: Dictionary = o["patch"]
		var at := Vector2(0.008, c.KNEE.y + 0.012)
		T.patch(b, on, at, 0.112, 0.122, 0.0026, col(q["col"]), T.P_CHECK, {"nu": 8, "nv": 9, "tilt": 0.09, "puff": 0.001})
		var ring := []
		for e: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1], [-1, -1]]:
			ring.append(at + Vector2(0.056 * e[0], 0.061 * e[1]).rotated(0.09))
		T.stitches(b, func(p: Vector2, d: float) -> Vector3: return on.call(p, d + 0.0028), ring, 0.016, 0.0085, 0.0021, col(q["stitch"]), PI * 0.5 - 0.35)
	if o["straps"] != null and side < 0.0:
		var s: Dictionary = o["straps"]
		var prof := [[-0.0135, 0.0, 0.7], [-0.0128, 0.0032, 0.95], [0.0, 0.004, 1.0], [0.0128, 0.0032, 0.95], [0.0135, 0.0, 0.7]]
		for i in s["ys"].size():
			var y := float(s["ys"][i])
			var tilt := 0.05 if i % 2 == 0 else -0.04
			var up := func(x: float) -> float: return y + tilt * 0.35 * sin(x / 0.08)
			T.band(b, T.ring(on, LEG_ROUND, up, 26, 0.0008), prof, col(s["col"]), T.P_LEATHER, true, true)
			# (the buckle, and the strap's loose end through it)
			var bx := 0.045
			var by: float = up.call(bx)
			T.frame(b, on, Vector2(bx, by), 0.03, 0.036, 0.0031, col(s["metal"]), 0.0044)
			T.band(b, T.run(on, [Vector2(bx - 0.008, by), Vector2(bx - 0.035, by - 0.001), Vector2(bx - 0.056, by - 0.007)], 5, 0.0042), prof, col(s["col"]), T.P_LEATHER, false, true, 0.86)
			for k in 2:
				T.stud(b, on, Vector2(bx - 0.026 - 0.013 * k, by - 0.001 - 0.002 * k), 0.0024, 0.0016, col(s["metal"]), true, 0.0076)
	if o["cargo"] != null and side in o["cargo"]["sides"]:
		var q: Dictionary = o["cargo"]
		var w := float(q.get("w", 0.1))
		var h := float(q.get("h", 0.12))
		var at := Vector2(float(q.get("a", 0.9)) * 0.08, float(q.get("y", 0.8)))
		var pc := col(q["col"])
		T.patch(b, on, at, w, h, 0.0058, pc, part, {"nu": 8, "nv": 7, "puff": 0.004, "cut": 0.01})
		var fa := at + Vector2(0.0, h * 0.5 - 0.018)
		T.patch(b, func(p: Vector2, d: float) -> Vector3: return on.call(p, d + 0.0066), fa, w * 1.07, 0.044, 0.0036, col(q.get("flap", ""), pc), part, {"nu": 8, "nv": 4, "point": 0.013, "puff": 0.0015})
		if str(q.get("edge", "")) != "":
			var e := []
			for p: Array in [[-1.0, 1.0], [-1.0, -1.0], [-0.5, -1.3], [0.0, -1.59], [0.5, -1.3], [1.0, -1.0], [1.0, 1.0]]:
				e.append(fa + Vector2(float(p[0]) * w * 0.535, float(p[1]) * 0.022))
			T.piping(b, T.run(on, e, 0, 0.0086, false), 0.0025, col(q["edge"]))
		if q.has("stud"):
			T.stud(b, on, fa + Vector2(0, -0.017), 0.0105, 0.007, col(q["stud"]), true, 0.0102)
		if q.has("button"):
			T.button(b, on, fa + Vector2(0, -0.017), 0.0098, col(q["button"]), P_METAL, 0.0104)


# ================================================================ belts

# A belt of its own mesh over the waistband: {"kind": "leather" or "rope", "col", "col2", "metal", "gem", "buckle", "studs",
# "chain", "tassel"}. At most about 7 mm proud, its buckle a little more; fit.gd hides it under a long top.
static func _belt_mesh(c, o: Dictionary) -> ArrayMesh:
	var e: Dictionary = o["belt"]
	var b := K.Bag.new()
	b.use(c.rule())
	var top: float = c.jeans_top
	var dip := 0.0 if c.demon() else 0.006
	# (q.y from the waistband's middle)
	var on := func(q: Vector2, d: float) -> Vector3:
		var a := PI * 0.5 - q.x / 0.17
		return c.torso(top - 0.018 + q.y - dip * maxf(sin(a), 0.0), a, c.jeans_d + c.waist_out + d)
	var tc := col(e["col"])
	var metal := col(e.get("metal", "#d9a640"))
	var rope := str(e["kind"]) == "rope"
	var prof := [[-0.0175, -0.0008, 0.65], [-0.0155, 0.003, 0.98], [0.0, 0.0034, 1.0], [0.0155, 0.003, 0.98], [0.0175, -0.0008, 0.65]]
	if rope:
		T.rope(b, T.ring(on, ROUND, 0.0, 60, 0.0036), 0.0092, tc, true)
	else:
		T.band(b, T.ring(on, ROUND, 0.0, 48, 0.0), prof, tc, T.P_LEATHER, true, true)
	# the loops it runs through
	var cloth := col(o["cloth"])
	var over := 0.0118 if rope else 0.0036
	for x: float in [0.088, -0.088, 0.235, -0.235, 0.39, -0.39, ROUND * 0.5]:
		var line := T.run(on, [Vector2(x, 0.0225), Vector2(x, 0.019), Vector2(x, 0.0), Vector2(x, -0.019), Vector2(x, -0.0235)], 0, over, false)
		line[0][0] = on.call(Vector2(x, 0.021), 0.0)
		line[0][4] = on.call(Vector2(x, -0.022), 0.0)
		T.band(b, line, [[-0.0072, -0.0005, 0.7], [-0.0066, 0.0018, 1.0], [0.0, 0.0021, 1.0], [0.0066, 0.0018, 1.0], [0.0072, -0.0005, 0.7]], cloth, _weave(o), false, true)
	var hips := on_hips(c)
	var drop := top - 0.018 - dip
	if rope:
		# knotted in front, its two ends hanging
		var kx := 0.03
		for s: float in [-1.0, 1.0]:
			T.rope(b, T.run(on, [Vector2(kx - 0.012 * s, 0.011 * s), Vector2(kx + 0.006 * s, 0.006), Vector2(kx + 0.013 * s, -0.007 * s), Vector2(kx - 0.004 * s, -0.013)], 7, 0.0095), 0.0088, tc)
			var len := 0.115 if s > 0.0 else 0.075
			var x1 := kx + 0.018 * s
			var line := T.run(hips, [Vector2(kx + 0.003 * s, drop - 0.004), Vector2(kx + 0.012 * s, drop - 0.03), Vector2(x1, drop - len * 0.6), Vector2(x1 + 0.003 * s, drop - len)], 9, 0.013)
			T.rope(b, line, 0.0072, tc)
			T.tassel(b, (line[0][-1] as Vector3) + Vector3(0, 0.008, 0.0), 0.062 if s > 0.0 else 0.05, 0.0125, col(e.get("tassel", e["col"])), metal)
		return b.commit()
	if e.get("studs", false):
		var m := 36
		for i in m:
			var x := ROUND * (float(i) / m - 0.5) + ROUND * 0.5 / m
			var near := absf(x) < 0.05
			for l: float in [0.088, 0.235, 0.39, ROUND * 0.5]:
				near = near or absf(absf(x) - l) < 0.013
			if not near:
				T.stud(b, on, Vector2(x, 0.0), 0.0098, 0.0062, metal, false, 0.0034)
	match str(e.get("buckle", "frame")):
		"wings":
			for s: float in [-1.0, 1.0]:
				for f: Array in [[-0.5, 0.034, 0.0055], [-0.18, 0.045, 0.0064], [0.12, 0.056, 0.007], [0.42, 0.064, 0.0072]]:
					var u := Vector2(cos(f[0]) * s, sin(f[0]))
					var a := u * 0.011
					var q := a + u * float(f[1])
					var hw := float(f[2])
					T.blade(b, on, [a, a.lerp(q, 0.5) + Vector2(0.0, 0.0035), q], 7, func(t: float) -> float: return hw * smoothstep(-0.1, 0.35, t) * sqrt(maxf(1.0 - pow(t, 4.0), 0.0)) + 0.0004, 0.0034 + 0.0006 * float(f[0]), metal, P_METAL, metal.darkened(0.25), 0.0036)
			T.plate(b, on, T.oval(Vector2.ZERO, 0.0195, 0.0195, 18), 0.0052, metal, P_METAL, 0.0016, 0.0034)
			T.piping(b, T.run(on, T.oval(Vector2.ZERO, 0.0145, 0.0145, 16), 0, 0.0088, false), 0.0021, metal.lightened(0.25), P_METAL, true)
			T.button(b, on, Vector2.ZERO, 0.0098, col(e.get("gem", "#7fc0ee")), P_RUBBER, 0.0084)
		"horns":
			for s: float in [-1.0, 1.0]:
				T.blade(b, on, [Vector2(0.017 * s, 0.006), Vector2(0.034 * s, 0.013), Vector2(0.043 * s, 0.029), Vector2(0.036 * s, 0.047)], 9, func(t: float) -> float: return 0.0088 * pow(1.0 - t, 0.75) + 0.0003, 0.0052, metal, P_METAL, metal.darkened(0.3), 0.0036)
			var face := []
			for q: Array in [[0.0, -0.027], [0.012, -0.022], [0.022, -0.009], [0.026, 0.006], [0.021, 0.018], [0.009, 0.0165], [0.0, 0.014], [-0.009, 0.0165], [-0.021, 0.018], [-0.026, 0.006], [-0.022, -0.009], [-0.012, -0.022]]:
				face.append(Vector2(q[0], q[1]))
			T.plate(b, on, face, 0.0062, metal, P_METAL, 0.0018, 0.0034)
			for s: float in [-1.0, 1.0]:
				T.blade(b, on, [Vector2(0.0045 * s, -0.0015), Vector2(0.011 * s, 0.0025), Vector2(0.0175 * s, 0.0085)], 6, func(t: float) -> float: return 0.0044 * sin(PI * clampf(t, 0.03, 0.97)), 0.0012, col(e.get("gem", "#ff6a1e")), P_RUBBER, null, 0.0097)
		"frame":
			T.frame(b, on, Vector2(0.0, 0.0), 0.05, 0.044, 0.0038, metal, 0.004)
	if e.get("chain", false):
		for f: Array in [[-0.115, -0.33, 0.13]]:
			var path := []
			for i in 7:
				var t := i / 6.0
				var q := Vector2(lerpf(f[0], f[1], t), drop - 0.012 - float(f[2]) * 4.0 * t * (1.0 - t))
				var p: Vector3 = hips.call(q, 0.0105)
				path.append(p)
			T.chain(b, path, 0.0215, 0.0027, metal.lightened(0.1))
	return b.commit()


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
	for i in 14:
		var t := i / 13.0
		ts.append(lerpf(t, 0.5 - 0.5 * cos(t * PI), 0.75))
	ts.append_array([0.846, 0.852])
	ts.sort()
	var ns := 11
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
	for i in 15:
		var a := TAU * i / 14.0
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
		var pts := [[], []]
		for q in 5:
			var u := q / 4.0
			var th := lerpf(PI * 0.27, PI * 0.73, u)
			var lt: float = zt.call(z + 0.006 * (u - 0.5) * (1.0 if i % 2 == 0 else -1.0))
			pts[0].append(_shoe_pt(c, side, lt, th, 0.0058 + 0.0028 * sin(PI * u)))
			pts[1].append((_shoe_pt(c, side, lt, th, 0.02) - _shoe_pt(c, side, lt, th)).normalized())
		T.piping(b, pts, 0.0028, lace, P_LACE)
	var kn := _shoe_pt(c, side, zt.call(0.002), PI * 0.5, 0.012)
	for s: float in [-1.0, 1.0]:
		var loop := [kn, kn + Vector3(0.012 * s, 0.006, 0.002), kn + Vector3(0.025 * s, 0.0, 0.007), kn + Vector3(0.026 * s, -0.007, 0.014), kn + Vector3(0.013 * s, -0.003, 0.009), kn]
		b.group()
		b.round_tube(K.spline(loop, 7), Vector3.FORWARD, 3, func(_t: float) -> float: return 0.0022, true)
		var tail := [kn, kn + Vector3(0.008 * s, -0.001, 0.011), kn + Vector3(0.019 * s, -0.013, 0.024), kn + Vector3(0.024 * s, -0.021, 0.03)]
		b.group()
		b.round_tube(K.spline(tail, 4), Vector3.UP, 3, func(_t: float) -> float: return 0.002, true)
	b.group()
	b.blob(kn, 4, 6, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.006, d.y * 0.0045, d.z * 0.005))


# A worn leather boot: a stacked heel and a lugged sole with a stitched welt standing out round it, a capped toe, creases
# where the foot and the ankle bend, laces up its front, a plain stitched top at "boot_top".
static func _boot(b, c, side: float, o: Dictionary) -> void:
	var shoe := col(o["shoe"])
	var sole := col(o["sole"])
	var lace := col(o["lace"])
	var metal := col(o["metal"])
	var y1 := float(o["boot_top"])
	var sz: Array = SHOE[c.kind]
	var cx := float(c.HIP_X) * side * (0.985 if c.demon() else 1.0)
	b.use(c.rule())
	# the foot (creased across behind the toe cap, where it bends)
	var ts := [0.0, 0.035, 0.12, 0.25, 0.38, 0.47, 0.53, 0.575, 0.62, 0.665, 0.715, 0.752, 0.76, 0.85, 0.93, 0.98, 1.0]
	var ns := 10
	var rows := []
	for t: float in ts:
		var row := []
		for j in ns:
			var th := PI * j / (ns - 1)
			var fold := 0.0021 * cos((t - 0.53) / 0.09 * TAU + 0.5 * cos(th)) * smoothstep(0.42, 0.52, t) * smoothstep(0.74, 0.69, t) * (0.35 + 0.65 * sin(th))
			row.append(_shoe_pt(c, side, t, th, 0.005 + fold + (0.0035 if t > 0.755 else 0.0)) + Vector3(0, 0.006, 0))
		rows.append(row)
	# (its tip closes down behind the welt)
	ts.append(1.0)
	var tip := []
	for p: Vector3 in rows[-1]:
		tip.append(Vector3(lerpf(cx, p.x, 0.75), minf(p.y, 0.03), p.z + 0.004))
	rows.append(tip)
	b.group()
	sheet(b, rows, false, func(p: Vector3) -> Vector3: return p - Vector3(cx, 0.03, clampf(p.z, -0.07, 0.15)),
			func(i: int, j: int) -> Vector2: return Vector2(0.009 * j, 0.33 * float(ts[i])),
			func(i: int, _j: int) -> Vector2: return Vector2(absf(float(ts[i]) - 0.756) * 0.33, WORN),
			func(i: int, j: int) -> Color:
				var dent := 0.5 - 0.5 * cos((float(ts[i]) - 0.53) / 0.09 * TAU)
				return T.shade(shoe, 0.65 if j == 0 or j == ns - 1 or i == 11 else 1.0 - 0.28 * dent * smoothstep(0.45, 0.52, ts[i]) * smoothstep(0.74, 0.69, ts[i])),
			func(_i: int) -> float: return T.P_LEATHER)
	# the shaft, spreading over the instep; it has sunk into folds round the ankle and is a little lower at its sides
	var fold := func(y: float, a: float) -> float: return sin((y + 0.006 * cos(a) + 0.004 * sin(a * 2.0 + side)) / 0.026 * TAU) * smoothstep(0.112, 0.128, y) * smoothstep(0.202, 0.178, y)
	var on := func(q: Vector2, d: float) -> Vector3:
		var a := q.x / 0.05
		var e: float = 0.0085 + 0.004 * smoothstep(0.17, y1, q.y) + 0.034 * smoothstep(0.155, 0.075, q.y) * smoothstep(0.1, 0.95, cos(a)) + 0.0026 * float(fold.call(q.y, a)) * (1.0 - 0.45 * smoothstep(0.7, 1.0, cos(a)))
		return c.leg_point(side, q.y + 0.006 * cos(2.0 * a) * smoothstep(y1 - 0.05, y1, q.y), a, e + d)
	var prof := []
	for y: float in [0.074, 0.105, 0.1255, 0.132, 0.1385, 0.145, 0.1515, 0.158, 0.1645, 0.171, 0.1775, 0.19]:
		if y < y1 - 0.02:
			prof.append([y, 0.0, 1.0])
	prof.append_array([[y1 - 0.018, 0.0, 1.0], [y1 - 0.001, 0.0012, 1.0], [y1 + 0.0012, -0.0004, 0.85], [y1 - 0.016, -0.0052, 0.5]])
	rows = []
	for e: Array in prof:
		var row := []
		for j in 14:
			row.append(on.call(Vector2(TAU * j / 14.0 * 0.05, e[0]), e[1]))
		rows.append(row)
	b.group()
	sheet(b, rows, true, func(p: Vector3) -> Vector3:
			var q: Vector3 = c.leg_center(side, p.y)
			return Vector3(p.x - q.x, 0.0, p.z - q.z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / 14.0 * 0.05, 0.0),
			func(i: int, _j: int) -> Vector2: return Vector2(maxf(y1 - float(prof[i][0]), 0.0), WORN),
			func(i: int, j: int) -> Color: return T.shade(shoe, float(prof[i][2]) * (0.86 + 0.14 * float(fold.call(float(prof[i][0]), TAU * j / 14.0)))), func(_i: int) -> float: return T.P_LEATHER)
	# laces across, between two rows of eyelets, and a bow
	var y := 0.122
	var k := 0
	while y < y1 - 0.018:
		for s: float in [-1.0, 1.0]:
			T.stud(b, on, Vector2(0.0165 * s, y), 0.004, 0.0024, metal, false, 0.0012)
		T.piping(b, T.run(on, [Vector2(-0.0165, y + 0.003 * (k % 2)), Vector2(0.0, y + 0.002), Vector2(0.0165, y + 0.003 * ((k + 1) % 2))], 3, 0.0034), 0.0029, lace, P_LACE)
		y += 0.0185
		k += 1
	y -= 0.012
	for s: float in [-1.0, 1.0]:
		T.piping(b, T.run(on, [Vector2(0.0, y), Vector2(0.013 * s, y + 0.008), Vector2(0.023 * s, y - 0.001), Vector2(0.012 * s, y - 0.006), Vector2(0.0, y)], 9, 0.0062), 0.0025, lace, P_LACE)
		T.piping(b, T.run(on, [Vector2(0.0, y), Vector2(0.01 * s, y - 0.014), Vector2(0.014 * s, y - 0.03)], 4, 0.005), 0.0023, lace, P_LACE)
	# the sole: a lugged tread under a thinner edge, cut away under the arch in front of the heel
	var srows := []
	var hh := 0.034
	var sp := [[0.97, 0.0], [0.99, 0.5], [0.955, 0.56], [0.99, 0.62], [0.985, 1.0], [0.8, 1.0]]
	var nr := 28
	var tz := []
	for i in nr:
		tz.append(0.5 - 0.5 * cos(TAU * i / nr))
	for q in sp.size():
		var e: Array = sp[q]
		var row := []
		for i in nr:
			var a := TAU * i / nr
			var t: float = tz[i]
			var re := sqrt(maxf(1.0 - pow(absf(2.0 * t - 1.0), 5.0), 0.0))
			var lug := 0.95 if q < 2 and i % 2 == 0 else 1.0
			var arch := smoothstep(0.27, 0.29, t) * smoothstep(0.56, 0.4, t)
			var w := (K.curve(SHOE_W, t) * float(sz[2]) + 0.0105) * re * float(e[0]) * lug * (1.0 - 0.07 * arch)
			var zz := lerpf(float(sz[0]) - 0.01, float(sz[1]) + 0.011, 0.5 + (t - 0.5) * float(e[0]) * lug)
			row.append(Vector3(cx + side * (w * signf(sin(a)) - 0.004 * smoothstep(0.55, 0.9, t)), maxf(float(e[1]) * hh + 0.006 * smoothstep(0.88, 1.0, t) * (1.0 - float(e[1])), 0.0125 * arch * (1.0 - 0.3 * float(e[1]))), zz))
		srows.append(row)
	b.group()
	sheet(b, srows, true, func(p: Vector3) -> Vector3: return Vector3(p.x - cx, 0.0, p.z - clampf(p.z, -0.06, 0.14)),
			func(i: int, j: int) -> Vector2: return Vector2(0.02 * j, 0.004 * i), flat2,
			func(i: int, j: int) -> Color: return T.shade(sole, [0.4, 0.8, 0.35, 1.0, 1.0, 0.25][i] * (0.6 if i < 2 and j % 2 == 0 else 1.0)),
			func(_i: int) -> float: return P_RUBBER)
	# the welt: a flat strip of leather on the sole's edge, big stitches along it
	var weltl := [[], []]
	for i in nr:
		var p: Vector3 = srows[4][i]
		weltl[0].append(p + Vector3(0.0, 0.0012, 0.0))
		weltl[1].append((Vector3(p.x - cx, 0.0, p.z - clampf(p.z, -0.06, 0.14)).normalized() * 0.55 + Vector3.UP).normalized())
	T.band(b, weltl, [[-1.0, -0.4, 0.7], [-0.75, 0.4, 1.0], [0.75, 0.4, 1.0], [1.0, -0.5, 0.7]], col(o["welt"]), P_WELT, true, false, 0.0046)


# stripes: [[how far below its top, how wide, colour], ...]
# y0: from where (a boot hides the rest)
static func _sock(b, c, side: float, tint: Color, y1: float, stripes := [], y0 := 0.0) -> void:
	var prof := []
	for y: float in [0.07, 0.1, 0.14, 0.19, 0.24, 0.3, 0.36]:
		if y >= y0 and y < y1 - 0.012:
			prof.append([y, 0.0034, tint])
	prof.append_array([[y1 - 0.008, 0.0036, tint], [y1 - 0.0015, 0.0036, tint], [y1, 0.0022, tint], [y1 - 0.001, 0.0004, tint]])
	for s: Array in stripes:
		# (a doubled row at each edge: crisp)
		var hi := y1 - float(s[0])
		var lo := hi - float(s[1])
		var sc := col(s[2])
		prof = prof.filter(func(e: Array) -> bool: return e[0] < lo - 0.002 or e[0] > hi + 0.002)
		var at := 0
		while at < prof.size() and float(prof[at][0]) < lo:
			at += 1
		prof = prof.slice(0, at) + [[lo, 0.0035, tint], [lo, 0.0042, sc], [hi, 0.0042, sc], [hi, 0.0035, tint]] + prof.slice(at)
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
			func(i: int, _j: int) -> Color: return T.shade(prof[i][2], 1.0 if i < prof.size() - 1 else 0.7), func(_i: int) -> float: return P_SOCK)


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
	var bare := not str(o["feet"]) in ["sneaker", "boot"]
	var y_top := float(o["hem"]) + 0.075 if str(o["cut"]) == "shorts" else (float(o["hem"]) + 0.06 if bare else 0.0)
	c.put_skin_low(sk, prefix, skin_hex, y_top, bare, tail, 0.0 if bare else float(o["sock_top"]) - 0.035)
	var m := look_mat(o, col(o["stitch"]))
	K.put(sk, prefix + "Cloth", _cache[key], m)
	if o["belt"] != null:
		if not _cache.has(key + " belt"):
			_cache[key + " belt"] = _belt_mesh(c, o)
		K.put(sk, prefix + "Belt", _cache[key + " belt"], m)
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
				_sock(b, c, side, col(o["sock"]), float(o["sock_top"]), o["sock_stripes"])
				_sneaker(b, c, side, o)
			"boot":
				_sock(b, c, side, col(o["sock"]), float(o["sock_top"]), o["sock_stripes"], float(o["boot_top"]) - 0.07)
				_boot(b, c, side, o)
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
# UV2.x how far from a stitched edge, UV2.y how far from a plain seam (1: none). The rest are a look's own paint (look_mat):
# a print on the chest, a raglan's sleeves, a stripe down the leg; all anti-aliased by their own width on the screen.
const SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec3 stitch_col;
uniform float stitch_w = 0.00055;
uniform int print_kind = 0;
uniform vec3 print_at = vec3(0.0, 1.6, 0.1);
uniform vec3 pr1; uniform vec3 pr2; uniform vec3 pr3;
uniform float flat_on = 0.0;
uniform vec3 flat_col;
uniform float rag_on = 0.0;
uniform vec3 rag_col;
uniform float stripe_w = 0.0;
uniform vec3 stripe_col; uniform vec3 stripe_edge;
uniform vec3 rope2 = vec3(1.0);
uniform vec3 check2 = vec3(0.88, 0.7, 0.5);
uniform vec3 star = vec3(0.84, 0.6, 0.17);
uniform float ribs_on = 0.0;
uniform vec3 ribs_col;
uniform vec3 col2 = vec3(1.0);          // a woven or knitted cloth's second and third colours
uniform vec3 col3 = vec3(1.0);
uniform int weave_kind = 0;           // 1 stripes, 2 a check
uniform float weave_p = 0.0267;       // its repeat
uniform vec2 yoke_y = vec2(9.0);      // a shirt's yoke: how low it comes in front, behind
uniform float arm_x = 9.0;            // where the armholes are
uniform float singe = 0.0;            // how far up the hem is burnt
uniform vec3 ember = vec3(1.0, 0.42, 0.08);
uniform vec2 band_at = vec2(-9.0);    // where a knitted band starts, on the body and on the sleeves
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
// how much of a pixel lies inside d < 0
float cover(float d) { float w = max(fwidth(d) * 0.75, 1e-5); return 1.0 - smoothstep(-w, w, d); }
// a tapered leaf from a to b: w its half width, bent sideways by `bend`; sharp 0 a round tip, 1 a point
float leaf(vec2 p, vec2 a, vec2 b, float w, float bend, float sharp) {
	vec2 u = b - a;
	float L = length(u);
	u /= L;
	vec2 q = p - a;
	float t = dot(q, u) / L;
	float s = dot(q, vec2(-u.y, u.x));
	float tc = clamp(t, 0.0, 1.0);
	s -= bend * 4.0 * tc * (1.0 - tc);
	float k = min(tc * 4.0, 1.0);
	float prof = w * sqrt(max(k * (2.0 - k), 0.0)) * mix(sqrt(max(1.0 - tc * tc * tc * tc, 0.0)), pow(max(1.0 - tc, 0.0), 0.8), sharp);
	return max(abs(s) - prof, max(-t, t - 1.0) * L);
}
// ink laid on the cloth: a touch raised
void ink(inout vec3 c, inout float h, vec3 col, float d) {
	float k = cover(d);
	c = mix(c, col, k);
	h = mix(h, h * 0.5 + 0.00045, k);
}
// a ring of light over a pair of spread wings (q: 1 = half the print's width)
void halo_print(vec2 q, inout vec3 c, inout float h) {
	vec2 m = vec2(abs(q.x), q.y);
	for (int i = 0; i < 5; i++) {
		float f = float(i);
		float an = -0.72 + 0.36 * f;
		vec2 dir = vec2(cos(an), sin(an));
		vec2 a = vec2(0.055, -0.3) + dir * 0.05;
		vec2 b = a + dir * (0.4 + 0.135 * f);
		float d = leaf(m, a, b, 0.085 + 0.006 * f, 0.05, 0.0);
		ink(c, h, pr2, d - 0.03);
		vec3 fe = mix(pr1, pr3, smoothstep(0.35, 0.95, length(m - a) / length(b - a)) * 0.75);
		ink(c, h, fe, d);
		ink(c, h, mix(pr1, pr2, 0.35), leaf(m, a, mix(a, b, 0.8), 0.011, 0.05, 1.0));
	}
	ink(c, h, pr2, length((q - vec2(0.0, -0.33)) / vec2(0.8, 1.25)) - 0.105);
	ink(c, h, pr3, length((q - vec2(0.0, -0.33)) / vec2(0.8, 1.25)) - 0.055);
	// the ring, seen a little from below, and its rays
	vec2 e = (q - vec2(0.0, 0.3)) / vec2(0.36, 0.15);
	float r = (length(e) - 1.0) * mix(0.15, 0.36, smoothstep(0.2, 1.0, abs(normalize(e + vec2(1e-4)).x)));
	ink(c, h, pr2, abs(r) - 0.052);
	ink(c, h, mix(pr2, pr3, 0.75), abs(r + 0.006) - 0.017);
	for (int i = 0; i < 4; i++) {
		float an = 1.5708 - 0.42 * float(i);
		vec2 dir = vec2(cos(an), sin(an));
		vec2 o = vec2(0.0, 0.3) + dir * vec2(0.46, 0.27);
		ink(c, h, pr2, leaf(m, o, o + dir * (i == 0 ? 0.24 : (i == 2 ? 0.2 : 0.14)), 0.026, 0.0, 1.0));
	}
}
float flame_d(vec2 q, float k) {
	float d = leaf(q, vec2(0.0, -0.86), vec2(0.07, 0.98), 0.36 * k, -0.1, 1.0);
	d = min(d, leaf(q, vec2(-0.12, -0.8), vec2(-0.4, 0.42), 0.24 * k, 0.1, 1.0));
	d = min(d, leaf(q, vec2(0.12, -0.8), vec2(0.45, 0.3), 0.23 * k, -0.09, 1.0));
	return min(d, length((q - vec2(0.0, -0.44)) / vec2(1.0, 0.86)) * 0.93 - 0.44 * k);
}
// a grinning flame with horns
void flame_print(vec2 q, inout vec3 c, inout float h) {
	float sx = q.x < 0.0 ? -1.0 : 1.0;
	vec2 m = vec2(abs(q.x), q.y);
	float hd = leaf(m, vec2(0.3, -0.34), vec2(0.8, 0.5), 0.135, -0.17, 1.0);
	ink(c, h, pr3, hd);
	ink(c, h, mix(pr3, vec3(0.25, 0.1, 0.06), 0.55), max(hd + 0.02, 0.016 - abs(fract(dot(m, vec2(3.2, 5.6))) - 0.5) * 0.12));
	ink(c, h, pr1, flame_d(q, 1.0));
	ink(c, h, mix(pr1, pr2, 0.75), flame_d(q * vec2(1.22, 1.3) + vec2(0.0, 0.2), 1.0) );
	ink(c, h, mix(pr2, vec3(1.0, 0.86, 0.4), 0.75), flame_d(q * vec2(1.85, 1.95) + vec2(0.0, 0.62), 1.0));
	vec3 dk = vec3(0.09, 0.03, 0.03);
	ink(c, h, dk, leaf(m, vec2(0.07, -0.43), vec2(0.29, -0.25), 0.07, 0.025, 0.4));
	float gr = length((q - vec2(0.0, -0.45)) / vec2(1.0, 0.92)) - 0.25;
	ink(c, h, dk, max(abs(gr) - 0.03, q.y + 0.56));
	ink(c, h, pr3, leaf(m, vec2(0.13, -0.63), vec2(0.115, -0.77), 0.032, 0.0, 1.0));
}
// a small sun inside a ring of light
void sun_print(vec2 q, inout vec3 c, inout float h) {
	float r = length(q);
	float a = atan(q.x, q.y);
	float k = 6.28318 / 12.0;
	float id = floor(a / k + 0.5);
	float aa = a - id * k;
	vec2 m = r * vec2(sin(aa), cos(aa));
	bool big = mod(id + 24.0, 2.0) < 0.5;
	ink(c, h, pr1, leaf(m, vec2(0.0, 0.44), vec2(0.0, big ? 0.76 : 0.64), big ? 0.075 : 0.055, 0.0, 1.0));
	ink(c, h, pr1, r - 0.38);
	ink(c, h, pr2, r - 0.31);
	ink(c, h, mix(pr2, pr3, 0.6), length(q - vec2(-0.09, 0.1)) - 0.12);
	ink(c, h, pr1, abs(r - 0.93) - 0.05);
	ink(c, h, pr3, abs(r - 0.93) - 0.015);
}
// three rakes of a claw: what is under the cloth shows dark red, the torn edges are pale and frayed
void claw_print(vec2 q, inout vec3 c, inout float h) {
	for (int i = 0; i < 3; i++) {
		float f = float(i) - 1.0;
		vec2 a = vec2(0.42 + f * 0.36, 0.78 - abs(f) * 0.12 - f * 0.1);
		vec2 b = vec2(-0.62 + f * 0.36, -0.66 + abs(f) * 0.14 - f * 0.1);
		vec2 u = normalize(b - a);
		vec2 v = vec2(-u.y, u.x);
		float along = dot(q - a, u);
		float across = dot(q - a, v);
		// (its edges ragged thread by thread)
		float rag = (n3(vec3(along * 17.0, across * 2.0, f * 3.0)) - 0.5) * 0.05 + (n3(vec3(along * 55.0, 0.0, f + 9.0)) - 0.5) * 0.022;
		rag *= smoothstep(-0.05, 0.3, along) * smoothstep(0.0, 0.55, length(b - a) - along);
		float d = leaf(q, a, b, 0.105 - 0.018 * abs(f), 0.05, 1.0) + rag;
		float lip = exp(-pow(max(d, 0.0) / 0.045, 2.0)) * smoothstep(-0.02, 0.0, d);
		h += 0.0013 * lip * print_at.z / 0.17;
		float fray = (1.0 - smoothstep(0.0, 0.07, d)) * (0.35 + 0.65 * n3(vec3(along * 70.0, across * 6.0, f)));
		c = mix(c, pr3, 0.6 * fray);
		float in_c = cover(d);
		// (threads left across it)
		float t = along / 0.115 + 0.6 * f + 0.12 * sin(across * 24.0 + f);
		float th = 1.0 - smoothstep(0.07, 0.07 + max(fwidth(t), 0.03), abs(fract(t) - 0.5));
		th *= step(0.5, h3(vec3(floor(t), f, 1.0)));
		// (the shade of its upper edge on the cloth under it)
		float shade = smoothstep(0.0, 0.05, -d) * 0.6 + 0.4 * smoothstep(-0.03, 0.05, across * sign(v.y) * -1.0);
		vec3 under = mix(pr2, pr1, clamp(shade, 0.0, 1.0));
		c = mix(c, mix(under, pr3, th * 0.75), in_c);
	}
}
// a woven cloth's colour at p (metres), the thread's own ridge in tw
vec3 woven(vec2 p, vec3 c, out float tw) {
	vec2 k = p / weave_p;
	vec2 w = max(fwidth(k), vec2(1e-4));
	vec2 b = smoothstep(vec2(0.25) - w * 0.7, vec2(0.25) + w * 0.7, abs(fract(k) - 0.5));
	tw = 0.5 + 0.5 * sin((p.x + p.y) * 2600.0);
	tw = mix(0.5, tw, fine(p.x + p.y, 0.0024));
	if (weave_kind == 1) {
		c = mix(c, col2, b.x);
		float e = abs(abs(fract(k.x) - 0.5) - 0.25);
		c = mix(c, col3, 0.5 * (1.0 - smoothstep(0.035 - w.x * 0.5, 0.035 + w.x, e)) * min(1.0, 0.07 / w.x));
	} else if (weave_kind == 2) {
		float d = 0.5 * (b.x + b.y);
		c = mix(c, col2, clamp(d * 0.94 + (d > 0.1 && d < 0.9 ? 0.16 * (tw - 0.5) : 0.0), 0.0, 1.0));
		vec2 ln = (1.0 - smoothstep(vec2(0.022) - w * 0.4, vec2(0.022) + w * 0.8, abs(fract(k) - 0.5))) * min(vec2(1.0), vec2(0.06) / w);
		c = mix(c, col3, 0.85 * max(ln.x * (1.0 - 0.45 * b.y), ln.y * (1.0 - 0.45 * b.x)));
	}
	return c;
}
float star5(vec2 p, float r) {
	float a = atan(p.x, p.y);
	float k = 6.28318 / 5.0;
	a = abs(mod(a + k * 0.5, k) - k * 0.5);
	vec2 q = length(p) * vec2(cos(a), sin(a));
	vec2 e = vec2(0.45 * r * cos(k * 0.5), 0.45 * r * sin(k * 0.5)) - vec2(r, 0.0);
	vec2 w = q - vec2(r, 0.0);
	return (w.x * -e.y + w.y * e.x) * -1.0 / length(e);
}
// a five-pointed star, stitch by stitch, from its feet up: how far out from its middle each row goes, and how far in it starts
const float STAR_OUT[10] = { 4.0, 3.0, 3.0, 2.0, 2.0, 3.0, 4.0, 2.0, 1.0, 1.0 };
const float STAR_IN[10] = { 2.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 };
// the colour of one stitch of the knitted band (cell: which stitch, r rows up from the band's foot)
vec3 star_band(vec2 cell, float r, vec3 c) {
	// (12 stitches from star to star, one of them right in front)
	float u = mod(cell.x + 6.0, 12.0) - 5.5;
	// clouds along its foot
	float puff = floor(3.4 * sqrt(max(1.0 - u * u / 34.0, 0.0)) + 0.2);
	if (r < 0.0 || r > 17.5) { return c; }
	if (r < 3.5) { return r >= 3.0 - puff ? col2 : c; }
	if (r > 16.5) { return col3; }
	if (r > 15.5) { return col2; }
	int i = int(r + 0.5) - 5;
	if (i < 0 || i > 9) { return col2; }
	return abs(u) < STAR_OUT[i] && abs(u) > STAR_IN[i] ? col3 : col2;
}
// flames sewn up a sleeve in satin stitch. q: how far round it (0 .. 1), how far up from its end; print_at: that end, how high the
// tallest is, how many. Returns how much of the place is thread.
float sleeve_flames(vec2 q, inout vec3 c, inout float h) {
	float on = 0.0;
	for (int l = 0; l < 2; l++) {
		float inner = float(l);
		float d = 1.0;
		for (int i = 0; i < 9; i++) {
			if (float(i) >= print_at.z) { break; }
			float f = float(i);
			float r1 = h3(vec3(f, 2.0, 5.0));
			float tall = print_at.y * mix(0.42, 1.0, h3(vec3(f, 7.0, 1.0)) * 0.45 + 0.55 * mod(f, 2.0)) * mix(1.0, 0.56, inner);
			float t = clamp(q.y / tall, 0.0, 1.3);
			float mid = (f + 0.5 + 0.3 * (r1 - 0.5)) / print_at.z + (0.05 * sin(t * 4.2 + r1 * 1.2) * t);
			float dx = abs(fract(q.x - mid + 0.5) - 0.5);
			float wide = (0.62 / print_at.z) * (1.0 - t) * (1.0 + 0.75 * t) * mix(1.0, 0.62, inner);
			d = min(d, (dx - wide) * 0.27 * 0.75);
		}
		float k = cover(d);
		float rim = cover(d - 0.0024) * (1.0 - cover(d + 0.0004));
		float th = 0.5 + 0.5 * sin(TAU * (q.y + abs(fract(q.x * print_at.z) - 0.5) * 0.02) / 0.0026);
		th = mix(0.5, th, fine(q.y, 0.0026));
		c = mix(c, (inner > 0.5 ? pr2 : pr1) * (0.86 + 0.22 * th), k);
		c = mix(c, pr3, rim * (inner > 0.5 ? 0.0 : 1.0));
		h += k * (0.0011 + th * 0.0003) + rim * 0.0008;
		on = max(on, k);
	}
	return on;
}
void fragment() {
	vec3 c = vc.rgb;
	vec3 n = normalize(NORMAL);
	if (UV2.y > 2.5) {
		// a skirt (skirt.gd's pleats) pulled from one knee to the other lies quite another way than its bones turn its normals:
		// lit by those, it shone where it faced away from the sun and broke up in its own shadow. There, by how it lies.
		vec3 ng = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)) + vec3(0.0, 0.0, 1e-9));
		ng *= dot(ng, VERTEX) > 0.0 ? -1.0 : 1.0;
		n = normalize(mix(n, ng, smoothstep(0.88, 0.6, dot(n, ng))) + ng * 0.001);
	}
	float h = 0.0;
	float rough = 0.88;
	float spec = 0.25;
	float metal = 0.0;
	float sheen = 0.0;
	float st = 0.0;
	vec3 back = c * 0.1;
	vec3 lit = vec3(0.0);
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
		// ribbing: raised lines the long way, two stripes across it (UV2.y 0 .. 1 over the band)
		if (ribs_on > 0.5 && UV2.y < 0.99) {
			c = mix(c, ribs_col * mix(0.7, 1.0, vc.a), cover(min(abs(UV2.y - 0.27), abs(UV2.y - 0.7)) - 0.1));
		}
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
	} else if (part > 10.5) {
		if (part < 11.5) {
			// leather: a fine grain, a soft shine, a line stitched inside each edge
			float gr = n3(rp * 520.0) * 0.6 + n3(rp * 210.0) * 0.4;
			h += gr * 0.00022 * (1.0 - smoothstep(0.3, 1.0, length(fwidth(rp)) * 260.0));
			c *= 0.9 + 0.16 * n3(rp * 55.0);
			float e = UV2.x;
			if (e < 0.03) {
				c *= mix(0.72, 1.0, smoothstep(0.0, 0.0022, e));
				st = max(st, stitch(e - 0.0042, UV.x + UV.y, stitch_w));
				h -= 0.0003 * exp(-pow(abs((e - 0.0042) / 0.0012), 2.0));
			}
			rough = 0.48;
			spec = 0.45;
			if (UV2.y > 1.5) {
				// walked in: dull, wrinkled fine across the bends, rubbed pale in patches
				float ck = 1.0 - abs(2.0 * n3(vec3(rp.x * 26.0, rp.y * 75.0, rp.z * 62.0)) - 1.0);
				ck = smoothstep(0.35, 1.0, ck) * smoothstep(0.35, 0.65, n3(rp * 24.0 + 5.0));
				h -= ck * 0.0006;
				c *= 1.0 - 0.18 * ck;
				float rub = smoothstep(0.5, 0.8, n3(rp * vec3(34.0, 48.0, 26.0) + 2.0)) * (0.55 + 0.45 * n3(rp * 260.0));
				c = mix(c, c * 1.35 + vec3(0.055, 0.045, 0.04), rub * 0.75);
				rough = 0.66 + 0.14 * rub;
				spec = 0.32;
			}
		} else if (part < 12.5) {
			// a rope of two colours, twisted
			float t = UV.x / 0.03 + UV.y * 0.36;
			float w = max(fwidth(t), 1e-4);
			float k = abs(fract(t) - 0.5) * 2.0;
			c = mix(c, rope2, smoothstep(0.5 - w, 0.5 + w, k));
			float r = abs(sin(TAU * t));
			h += r * 0.0016;
			c *= 0.72 + 0.28 * sqrt(r);
			c *= 0.94 + 0.06 * sin((UV.x * 900.0 - UV.y * 4.0) * 1.0) * fine(UV.x, 0.007);
			rough = 0.7;
			sheen = 0.2;
		} else if (part < 13.5) {
			// a woven check
			vec2 k = UV / 0.028;
			vec2 w = max(fwidth(k), vec2(1e-4));
			vec2 b2 = smoothstep(vec2(0.25) - w, vec2(0.25) + w, abs(fract(k) - 0.5));
			vec2 ln = 1.0 - smoothstep(vec2(0.045) - w * 0.5, vec2(0.045) + w, abs(fract(k + 0.0) - 0.5));
			float tw = 0.5 + 0.5 * sin((UV.x + UV.y) * 2400.0);
			tw = mix(0.5, tw, fine(UV.x + UV.y, 0.0026));
			c = mix(c, vec3(0.07, 0.05, 0.06), 0.42 * (b2.x + b2.y) * (0.85 + 0.3 * tw));
			c = mix(c, check2, 0.6 * max(ln.x, ln.y));
			h += tw * 0.00012 + wr * 0.0012;
			float e = UV2.x;
			c *= mix(0.7, 1.0, smoothstep(0.0, 0.003, e));
			rough = 0.9;
			sheen = 0.15;
		} else if (part < 14.5) {
			// a brushed lining strewn with stars, every other row between
			c *= 0.97 + 0.05 * n3(rp * 260.0);
			vec2 k = UV / 0.021;
			k.x += 0.5 * mod(floor(k.y), 2.0);
			vec2 id = floor(k);
			vec2 f = fract(k) - 0.5;
			float a = h3(vec3(id, 1.0)) * 1.2 - 0.6;
			f = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * f;
			float d = star5(f, 0.3) * 0.021;
			float in_s = cover(d);
			c = mix(c, star, in_s);
			h += 0.0004 * in_s;
			rough = 0.9;
			sheen = 0.2;
		} else if (part < 15.5) {
			c *= 0.96 + 0.05 * n3(rp * 300.0);
			rough = 0.5;
			spec = 0.4;
			sheen = 0.25;
		} else if (part > 17.5) {
			if (part < 18.5) {
				// waffle knit: raised ridges round small square hollows
				h += wr * 0.002;
				vec2 k = UV / 0.0089;
				vec2 r = abs(fract(k) - 0.5) * 2.0;
				float f = fine(UV.x, 0.0089) * fine(UV.y, 0.0089);
				float ridge = smoothstep(0.35, 0.95, max(r.x, r.y));
				h += ridge * 0.0011 * f;
				c *= mix(0.93, 0.8 + 0.24 * ridge, f);
				float t = 0.5 + 0.5 * cos(TAU * UV.x / 0.0022);
				c *= 1.0 - 0.05 * t * fine(UV.x, 0.0022);
				sheen = 0.14;
			} else if (part < 19.5) {
				// stocking stitch in thick wool: columns of v's
				vec2 k = UV / vec2(0.01271, 0.0094);
				float fx = fract(k.x) - 0.5;
				float v = k.y - abs(fx) * 1.15;
				vec2 cell = vec2(floor(k.x), floor(v + 0.6));
				if (band_at.x > -8.0) {
					bool arm = abs(rp.x) > 0.27 && UV.y < 0.0;
					c = star_band(cell, cell.y - floor((arm ? band_at.y : band_at.x) / 0.0094 + 0.5), c);
				}
				float f = fine(UV.x, 0.01271);
				float leg = sqrt(max(1.0 - pow(abs((abs(fx) - 0.25) / 0.25), 2.0), 0.0));
				float ply = 0.5 + 0.5 * cos(TAU * (v + 0.1));
				float k2 = leg * (0.62 + 0.38 * ply);
				h += k2 * 0.0026 * f + wr * 0.0014;
				c *= mix(0.9, 0.66 + 0.4 * sqrt(max(k2, 0.0)), f);
				c *= 0.95 + 0.1 * n3(rp * 420.0);
				rough = 0.95;
				sheen = 0.35;
			} else if (part < 21.5) {
				float tw;
				vec3 c0 = c;
				c = woven(UV, c0, tw);
				float sew = 1.0;
				if (part < 20.5) {
					if (rp.y > 1.6 && abs(rp.x) < arm_x + 0.0002) {
						// the yoke is cut the other way of the cloth
						float dy = rp.y - (rp.z > -0.012 ? yoke_y.x : yoke_y.y);
						float tw2;
						// (along the slope, over the shoulder's top)
						float down = rp.z > -0.012 ? rp.z + 0.012 + 1.88 - rp.y : rp.z + 0.012 - 1.88 + rp.y;
						vec3 cy = woven(vec2(down * 0.8, rp.x), c0, tw2);
						if (dy > 0.0) { c = cy; tw = tw2; }
						sew = min(sew, abs(dy));
						st = max(st, stitch(dy - 0.004, rp.x, stitch_w));
						st = max(st, stitch(dy - 0.008, rp.x + 0.002, stitch_w));
					}
					if (rp.y > 1.6) {
						float dx = abs(rp.x) - arm_x;
						sew = min(sew, abs(dx));
						st = max(st, stitch(dx + 0.005, rp.z + rp.y, stitch_w));
					}
					float e = UV2.x;
					if (e < 0.05) {
						st = max(st, stitch(e - 0.0095, UV.x, stitch_w));
						h += 0.0005 * (1.0 - smoothstep(0.0099, 0.0112, e));
					}
					float d = UV2.y;
					if (d < 0.034) {
						st = max(st, stitch(d - 0.003, UV.y, stitch_w));
						st = max(st, stitch(d - 0.0265, UV.y, stitch_w));
						h += 0.0006 * (1.0 - smoothstep(0.028, 0.0292, d));
						c *= 1.0 - 0.16 * exp(-pow(abs((d - 0.0296) / 0.0011), 2.0));
					}
					if (singe > 0.0 && e < 0.12) {
						// (the same all the way up, or the fire leaves islands)
						float n1 = n3(vec3(rp.x * 34.0, 4.0, rp.z * 34.0)) * 0.74 + n3(vec3(rp.x * 110.0, rp.y * 12.0, rp.z * 110.0)) * 0.26;
						float t = e - singe * (0.2 + 1.35 * n1);
						c = mix(c, c * 0.42, smoothstep(0.022, 0.0, t));
						c = mix(c, vec3(0.055, 0.045, 0.045) * (0.8 + 0.5 * n3(rp * 260.0)), smoothstep(0.004, -0.001, t));
						float g = exp(-pow(abs(t / 0.0017), 2.0)) * smoothstep(0.25, 0.6, n3(rp * 45.0 + 3.0));
						c = mix(c, ember, g);
						lit = ember * g * 0.9;
						st *= smoothstep(0.0, 0.004, t);
					}
				} else {
					float e = UV2.x;
					if (e < 0.03) {
						st = max(st, stitch(e - 0.0052, UV.x + UV.y, stitch_w));
						h += 0.0004 * (1.0 - smoothstep(0.0055, 0.0066, e));
					}
				}
				c *= 1.0 - 0.3 * exp(-pow(sew / 0.0011, 2.0)) * min(1.0, 0.0022 / max(fwidth(sew), 1e-5));
				h -= 0.0008 * exp(-pow(sew / 0.0014, 2.0));
				h += tw * 0.00008 + wr * 0.0021;
				c *= 0.97 + 0.04 * n3(rp * 210.0);
				rough = weave_kind == 2 ? 0.92 : 0.78;
				sheen = weave_kind == 2 ? 0.22 : 0.08;
			} else if (part < 22.5) {
				// a zip's teeth on their tape
				float k = fract(UV.x / 0.0062);
				float t = smoothstep(0.04, 0.14, k) * smoothstep(0.66, 0.56, k);
				t = mix(0.6, t, fine(UV.x, 0.0062));
				c = mix(vec3(0.05), c, t);
				h += t * 0.0011;
				metal = 0.85 * t;
				rough = 0.32;
				spec = 0.5;
			} else if (part < 23.5) {
				// thick ribbing, stitch over stitch
				if (ribs_on > 0.5 && UV2.y < 0.99) {
					c = mix(c, ribs_col * mix(0.7, 1.0, vc.a), cover(min(abs(UV2.y - 0.27), abs(UV2.y - 0.7)) - 0.1));
				}
				float u = UV.x / 0.0109;
				float f = fine(UV.x, 0.0109);
				float k = pow(0.5 + 0.5 * cos(TAU * u), 0.7);
				float s = 0.5 + 0.5 * cos(TAU * (UV.y / 0.0082 + abs(fract(u + 0.5) - 0.5) * 1.3));
				h += k * (0.0021 + 0.0006 * s) * f;
				c *= mix(0.86, 0.6 + 0.36 * k + 0.07 * s, f);
				rough = 0.95;
				sheen = 0.3;
			} else if (part < 24.5) {
				// smooth lined nylon; over the shoulders a quilted panel in another colour, corded round
				h += wr * 0.0036;
				float d = 1.0;
				if (rp.y > 1.55 && arm_x < 1.0) {
					// (its edge curves down from the collar to under the arm)
					vec2 q2 = (vec2(min(abs(rp.x), 0.21), rp.y) - vec2(0.21, 1.9)) / vec2(0.118, 0.172);
					float low = mix(1.728, 1.5, smoothstep(0.235, 0.26, abs(rp.x)));
					d = abs(rp.x) < 0.21 ? (length(q2) - 1.0) * 0.14 : low - rp.y;
					d = max(d, abs(rp.x) - arm_x);
					float k = cover(d);
					float ph = atan(rp.z, rp.y - 1.8) * 0.085;
					vec2 g = vec2(abs(rp.x) + ph, abs(rp.x) - ph) / 0.034;
					vec2 e = 0.5 - abs(fract(g) - 0.5);
					float puff = 1.0 - (1.0 - smoothstep(0.0, 0.3, e.x)) - (1.0 - smoothstep(0.0, 0.3, e.y)) * smoothstep(0.0, 0.3, e.x);
					float line = min(e.x, e.y) * 0.034 * 0.7;
					c = mix(c, col2 * (0.72 + 0.34 * puff), k);
					h = mix(h, puff * 0.0042, k);
					if (k > 0.5) { st = max(st, stitch(line, abs(rp.x) - ph, stitch_w) * 0.7); }
					float pipe = cover(abs(d) - 0.0026);
					c = mix(c, col3, pipe);
					h += pipe * 0.0012;
				}
				float s = 0.5 + 0.5 * sin(TAU * (UV.x + UV.y) / 0.0019);
				c *= 1.0 - 0.04 * s * fine(UV.x + UV.y, 0.0019);
				float sewn = 0.0;
				if (print_kind == 5 && rp.x > 0.5) { sewn = sleeve_flames(vec2(UV.x / 0.4272, print_at.x + UV.y), c, h); }
				float e = UV2.y;
				if (e < 0.03) {
					st = max(st, stitch(e - 0.0125, UV.y, stitch_w));
					h += 0.0005 * (1.0 - smoothstep(0.013, 0.0142, e));
				}
				rough = mix(0.5, 0.62, sewn);
				spec = 0.42;
				sheen = 0.35;
			} else {
				// old jersey, washed until it is blotched
				h += wr * 0.0024;
				float u = UV.x / 0.0021;
				float f = fine(UV.x, 0.0021);
				h += (0.5 + 0.5 * cos(TAU * u)) * 0.00014 * f;
				float fade = n3(rp * vec3(11.0, 8.0, 11.0)) * 0.65 + n3(rp * 31.0) * 0.35;
				c *= 0.84 + 0.26 * smoothstep(0.25, 0.75, fade);
				c *= 0.96 + 0.07 * n3(vec3(rp.x * 420.0, rp.y * 90.0, rp.z * 420.0));
				c = mix(c, c * 1.12, wr * 0.5);
				if (print_kind == 4 && rp.z > 0.0 && abs(rp.x) < 0.2 && rp.y > 1.2) {
					vec2 q2 = (rp.xy - print_at.xy) / print_at.z;
					if (abs(q2.x) < 1.25 && abs(q2.y) < 1.2) { claw_print(q2, c, h); }
				}
				sheen = 0.12;
			}
		} else if (part > 16.5) {
			float k = fract(UV.x / 0.0125);
			float on = smoothstep(0.06, 0.16, k) * smoothstep(0.78, 0.68, k) * smoothstep(0.0036, 0.0026, abs(UV.y));
			on = mix(0.5, on, fine(UV.x, 0.0125));
			c = mix(vec3(0.15, 0.125, 0.12), c, on);
			h += on * 0.0008;
			rough = 0.7;
		} else {
			// satin stitch: threads slanting back from the rib, darker where they dive in
			float u = UV.x;
			float t = UV.y + abs(u) * -0.012;
			float s = t / 0.0032;
			float f = fine(t, 0.0032);
			float k = 0.5 + 0.5 * sin(TAU * s);
			h += k * 0.00035 * f;
			c *= mix(0.95, 0.82 + 0.22 * k, f);
			float barb = 0.5 + 0.5 * sin(TAU * t / 0.021);
			c *= 0.9 + 0.12 * barb;
			c *= 1.0 - 0.22 * exp(-pow(abs(u / 0.07), 2.0)) - 0.16 * smoothstep(0.8, 1.0, abs(u));
			rough = 0.42;
			spec = 0.45;
			sheen = 0.2;
		}
	} else {
		float u = UV.x * 34.0;
		float f = 1.0 - smoothstep(0.2, 0.5, fwidth(u));
		float k = 0.5 + 0.5 * cos(TAU * u);
		h += k * 0.0006 * f;
		c *= mix(0.95, 0.86 + 0.14 * k, f);
		rough = 0.95;
		sheen = 0.2;
	}
	// a raglan's sleeves run up to the collar, front and back, in their own colour
	if (part < 2.5 && (part < 0.5 || part > 1.5)) {
		if (rag_on > 0.5 && rp.y > 1.63) {
			vec2 a = vec2(0.098, 1.9);
			vec2 u = normalize(vec2(0.226, 1.64) - a);
			vec2 q2 = vec2(abs(rp.x), rp.y) - a;
			float d = dot(q2, vec2(-u.y, u.x)) + 0.012 * sin(clamp(dot(q2, u) / 0.29, 0.0, 1.0) * PI);
			float w = max(fwidth(d), 1e-5);
			c = mix(c, rag_col * (0.985 + 0.03 * n3(rp * 60.0)), smoothstep(-w, w, d));
			if (flat_on > 0.5) {
				float s = dot(q2, u);
				float k = cover(abs(d) - 0.0042);
				float z = 0.5 + 0.5 * sin(TAU * s / 0.0052);
				c = mix(c, flat_col * mix(0.85, 0.7 + 0.35 * z, fine(s, 0.0052)), k);
				h += k * (0.0009 + 0.0003 * z * fine(s, 0.0052));
			}
		}
		if (print_kind > 0 && print_kind < 5 && rp.z > 0.0 && abs(rp.x) < 0.2 && rp.y > 1.3) {
			vec2 q2 = (rp.xy - print_at.xy) / print_at.z;
			if (abs(q2.x) < 1.25 && abs(q2.y) < 1.3) {
				if (print_kind == 1) { halo_print(q2, c, h); }
				else if (print_kind == 3) { sun_print(q2, c, h); }
				else { flame_print(q2, c, h); }
			}
		}
		if (flat_on > 0.5 && abs(UV2.y) < 0.02) {
			float k = cover(abs(UV2.y) - 0.0042);
			float z = 0.5 + 0.5 * sin(TAU * UV.y / 0.0052);
			c = mix(c, flat_col * mix(0.85, 0.7 + 0.35 * z, fine(UV.y, 0.0052)), k);
			h += k * 0.0009 * fine(UV2.y, 0.008);
		}
	}
	// a stripe down the outside of a leg, corded at its edges
	if (stripe_w > 0.0 && part > 2.5 && part < 4.5 && abs(rp.x) > 0.115 && UV2.y < 0.05) {
		float d = UV2.y;
		c = mix(c, stripe_col * (0.96 + 0.05 * n3(rp * 90.0)), cover(d - stripe_w));
		float e = abs(d - stripe_w);
		c = mix(c, stripe_edge, cover(e - 0.0024));
		h += 0.0014 * exp(-pow(abs(e / 0.0024), 2.0));
	}
	// hems: two rows of stitching, the turned cloth a little thicker inside them
	bool jersey = part < 2.5 || (part > 17.5 && part < 18.5);
	if (part < 4.5 || jersey) {
		float e = UV2.x;
		if (e < 0.05) {
			float s1 = jersey ? 0.0165 : 0.0085;
			float s2 = jersey ? 0.0135 : 0.0035;
			st = max(stitch(e - s1, UV.x + (jersey ? 0.0 : UV.y), stitch_w), stitch(e - s2, UV.x + (jersey ? 0.0 : UV.y) + 0.0021, stitch_w));
			h += 0.0006 * (1.0 - smoothstep(s1 + 0.0004, s1 + 0.0018, e));
			h -= 0.0005 * exp(-pow(abs((e - s1) / 0.0012), 2.0));
			c *= 1.0 - 0.13 * exp(-pow(abs((e - s1 - 0.0012) / 0.0016), 2.0));
		}
		float d = UV2.y;
		if (abs(d) < 0.02 && flat_on < 0.5) {
			// a sewn seam: a fine valley, its two lips
			float v = exp(-pow(abs(d / 0.0011), 2.0));
			h += (-0.0011 * v + 0.0005 * exp(-pow(abs((abs(d) - 0.003) / 0.002), 2.0))) * fine(d, 0.004);
			c *= 1.0 - 0.2 * v * min(1.0, 0.0022 / max(fwidth(d), 1e-5));
			if (!jersey) { st = max(st, stitch(d - 0.0045, UV.y, stitch_w)); }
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
	if (fr < 0.5) { c *= 0.7; back = vec3(0.0); }
	NORMAL = n;
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	EMISSION = lit;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	AO = mix(0.6, 1.0, ao);
	AO_LIGHT_AFFECT = 0.25;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
}
"""
