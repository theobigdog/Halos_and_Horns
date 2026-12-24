# The rest of Dec 23's instruments and gear, built with finish2_b18.gd's kit: the organ, the synthesizer's stand, case and back, the
# harpsichord's lid, the server rack's back, the printer and the dynamite. (See finish2_b18.gd for what the g_ substances read.)
extends RefCounted

const S = preload("res://scripts/finish2_b18.gd")
const FK = preload("res://scripts/fine_kit.gd")
const SW = preload("res://scripts/finish_switches.gd")
const FH = preload("res://scripts/finish_home.gd")

const X := Vector3(1.0, 0.0, 0.0)
const Y := Vector3(0.0, 1.0, 0.0)
const Z := Vector3(0.0, 0.0, 1.0)
const BEHIND := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))   # (a face seen from behind: x runs to the viewer's right)
const OUT := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))       # (for a cast: its height comes out along z)

const OAK := Color(0.6, 0.385, 0.215)
const OAK_D := Color(0.44, 0.27, 0.15)
const WALNUT := Color(0.42, 0.235, 0.13)
const TIN := Color(0.83, 0.845, 0.86)
const PIN := Color(0.76, 0.77, 0.79, 0.3)


# A shape cast on a face at xf (x along it, y up it, z out of it): prof [[how far in, how far out, colour?], ...].
static func on(k: Dictionary, bucket: String, xf: Transform3D, ring: Array, prof: Array, col: Color, opt := {}) -> void:
	SW._cast(S.bag(k, bucket), xf * Transform3D(OUT, Vector3.ZERO), ring, prof, col, opt)


# A plain block (12 triangles), full size s, its middle at c.
static func slab(k: Dictionary, bucket: String, c: Vector3, s: Vector3, col: Color, seed := 0.1, bas := Basis(), al := 1.0) -> void:
	SW._cast(S.bag(k, bucket), Transform3D(bas, c - bas.y * s.y * 0.5), SW._rect(s.x, s.z), [[0.0, 0.0], [0.0, s.y]], col, {"seed": seed, "bev": 0.0, "al": al})


# A plain board (12 triangles), its grain along x: linings and such.
static func plain(k: Dictionary, bucket: String, c: Vector3, s: Vector3, col: Color, seed: float, bas := Basis()) -> void:
	SW._cast(S.bag(k, bucket), Transform3D(bas, c - bas.y * s.y * 0.5), SW._rect(s.x, s.z), [[0.0, 0.0], [0.0, s.y]], col, {"seed": seed, "bev": 0.0, "metres": true})


# A length of sawn oak on a face at xf (its grain along x), l by w and t thick, its front arrises eased.
static func stave(k: Dictionary, bucket: String, xf: Transform3D, l: float, w: float, t: float, col: Color, seed: float) -> void:
	SW._cast(S.bag(k, bucket), xf * Transform3D(OUT, Vector3.ZERO), SW._rect(l, w), [[0.0, 0.0], [0.0, t - 0.0018], [0.0018, t]], col, {"seed": seed, "metres": true, "bev": 0.0005, "foot": false})


# Turned on a lathe from `at` along `dir`: prof [[radius, height], ...], n sides.
static func turned(k: Dictionary, bucket: String, at: Vector3, dir: Vector3, prof: Array, col: Color, n: int, seed: float, n2 := 1) -> void:
	var pf := prof.duplicate(true)
	pf[0] = [prof[0][0], prof[0][1], col]
	S.fk(k, bucket, Transform3D(), func(st: SurfaceTool) -> void: FH.turned(st, at, dir, pf, n, seed, n2))


# A joined oak frame on a face at xf, w by h and t thick: stiles, rails, and a raised panel in each opening (but those in `open`,
# numbered row by row from the bottom left). Returns the openings' [middle, size].
static func framed(k: Dictionary, bucket: String, xf: Transform3D, w: float, h: float, t: float, sw: float, cols: int, rows: int, col: Color, seed: float, open := []) -> Array:
	var out := []
	var cw := (w - sw * (cols + 1)) / cols
	var ch := (h - sw * (rows + 1)) / rows
	for i in cols + 1:
		var outer := i == 0 or i == cols
		stave(k, bucket, xf * Transform3D(Basis(Y, -X, Z), Vector3(-w * 0.5 + sw * 0.5 + i * (cw + sw), 0, 0)), h if outer else h - sw * 2.0 + 0.002, sw, t if outer else t - 0.0008, col, seed + i * 0.013)
	for j in rows + 1:
		var y := -h * 0.5 + sw * 0.5 + j * (ch + sw)
		for i in (1 if j == 0 or j == rows else cols):
			var full := j == 0 or j == rows
			var rw := w - sw * 2.0 + 0.002 if full else cw + 0.002
			var x := 0.0 if full else -w * 0.5 + sw + cw * 0.5 + i * (cw + sw)
			stave(k, bucket, xf * Transform3D(Basis(), Vector3(x, y, 0)), rw, sw, t - 0.0012, col, seed + 0.05 + j * 0.017 + i * 0.007)
	for j in rows:
		for i in cols:
			var c := Vector3(-w * 0.5 + sw + cw * 0.5 + i * (cw + sw), -h * 0.5 + sw + ch * 0.5 + j * (ch + sw), 0)
			out.append([c, Vector2(cw, ch)])
			if j * cols + i in open:
				continue
			raised(k, bucket, xf * Transform3D(Basis(), c), cw + 0.004, ch + 0.004, t, col.lightened(0.035), seed + 0.2 + 0.03 * (j * cols + i))
	return out


# A fielded panel lying in its frame, the grain up it.
static func raised(k: Dictionary, bucket: String, xf: Transform3D, w: float, h: float, t: float, col: Color, seed: float) -> void:
	var up := Basis(Y, Z, X)   # (the cast's x runs up the panel, its height comes out)
	var m := minf(0.032, minf(w, h) * 0.24)
	SW._press(S.bag(k, bucket), xf * Transform3D(up, Vector3.ZERO), SW._rect(h, w), [[0.0, 0.0, 1.0, 0.9, 0.0], [0.0, t * 0.22, 1.0, 0.9, 0.0], [m, t * 0.62, 0.86, 0.9, 0.0], [m, t * 0.62, 0.3, 0.2, 0.0], [m + 0.0012, t * 0.82, 0.3, 0.0, 0.0], [m + 0.0012, t * 0.82, 1.0, 0.3, 0.0], [m + 0.006, t * 0.82, 1.0, 1.0, 0.0]], col, {"seed": seed, "metres": true})


# ---------------------------------------------------------------- the organ (181)

# A little pipe organ: a paneled case with a keyboard, a row of tin pipes above it between two posts. Behind: a door to the works,
# the bellows in their bay with the wind trunk going up from them.
static func organ(k: Dictionary) -> void:
	var W := 0.86
	var D := 0.4
	var O := "body|h_wood"
	var wood := S.bag(k, O)
	var opt := {"metres": true, "bev": 0.0014, "seed": 0.31}
	# plinth, the shelf the pipes stand on, both moulded
	SW._cast(wood, Transform3D(), SW._rect(W + 0.04, 0.44), [[0.0, 0.0], [0.0, 0.034], [0.006, 0.0395], [0.0095, 0.047], [0.0165, 0.0535], [0.0185, 0.06]], OAK_D, opt)
	SW._cast(wood, SW._at(0, 0.7155, 0.01), SW._rect(W + 0.06, 0.46), [[0.029, 0.0], [0.024, 0.0085], [0.0135, 0.0125], [0.0075, 0.0195], [0.0, 0.0215], [0.0, 0.0375], [0.007, 0.0445]], OAK_D, opt)
	# the case: frames and fielded panels on all four sides, a plain board over the front ones where the keys come out
	var front := Transform3D(Basis(), Vector3(0, 0.305, D * 0.5 - 0.016))
	framed(k, O, front, W, 0.49, 0.016, 0.052, 3, 1, OAK, 0.12)
	S.board(k, O, Vector3(0, 0.6325, D * 0.5 - 0.0085), Vector3(W - 0.001, 0.164, 0.015), 0.002, OAK_D.lightened(0.06), 0, 0.61)
	for sx: float in [-1.0, 1.0]:
		var side := Transform3D(Basis(Z * -sx, Y, X * sx), Vector3(sx * (W * 0.5 - 0.0165), 0.3875, 0.0))
		framed(k, O, side, D - 0.032, 0.655, 0.015, 0.05, 1, 2, OAK, 0.35 + sx * 0.1)
	var back := Transform3D(BEHIND, Vector3(0, 0.3875, -D * 0.5 + 0.016))
	var bays := framed(k, O, back, W, 0.655, 0.016, 0.052, 2, 1, OAK, 0.78, [0, 1])
	_organ_door(k, back * Transform3D(Basis(), bays[0][0]), bays[0][1])
	_organ_bellows(k, back * Transform3D(Basis(), bays[1][0]), bays[1][1])
	_organ_keys(k)
	# the posts: an ogee cap with a ball on it, a fielded panel to each side, two reeds up the front and the back
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * 0.4, 0.0, -0.02)
		SW._cast(wood, Transform3D(Basis(), c + Y * 0.758), SW._rect(0.086, 0.316), [[0.0, 0.0], [0.0, 0.022], [0.004, 0.027], [0.0075, 0.034]], OAK_D, opt)
		SW._cast(wood, Transform3D(Basis(X, Y, Z), c + Y * 0.79), SW._rect(0.055, 0.285), [[0.0, 0.0], [0.0, 0.575]], OAK, opt)
		for s2: float in [-1.0, 1.0]:
			framed(k, O, Transform3D(Basis(Z * -s2, Y, X * s2), c + Vector3(s2 * 0.0245, 1.0755, 0)), 0.292, 0.572, 0.0105, 0.044, 1, 2 if s2 == sx else 1, OAK, 0.2 + 0.3 * (s2 + 1.0) + 0.07 * sx)
			for dx: float in [-0.011, 0.011]:
				SW._cast(wood, Transform3D(Basis(Y, Z * s2, X * s2), c + Vector3(dx, 1.075, s2 * 0.1423)), SW._rect(0.49, 0.0135), [[0.0, 0.0], [0.0008, 0.0035], [0.0034, 0.0062]], OAK.lightened(0.06), {"seed": 0.4 + dx, "metres": true, "bev": 0.0004, "foot": false})
		SW._cast(wood, Transform3D(Basis(), c + Y * 1.3595), SW._rect(0.12, 0.35), [[0.02, 0.0], [0.0165, 0.0065], [0.0085, 0.0095], [0.006, 0.0145], [0.0, 0.016], [0.0, 0.0235], [0.0045, 0.027]], OAK_D, opt)
		SW._cast(wood, Transform3D(Basis(), c + Y * 1.3855), SW._rect(0.098, 0.328), [[0.0, 0.0], [0.0035, 0.0105], [0.0125, 0.0215], [0.0235, 0.0305], [0.0315, 0.0405], [0.0365, 0.0545], [0.0385, 0.0625]], OAK, opt)
		turned(k, O, c + Y * 1.4465, Y, [[0.0, 0.0], [0.0095, 0.0], [0.0075, 0.005], [0.0085, 0.0085], [0.0125, 0.0155], [0.0135, 0.0215], [0.0105, 0.0295], [0.005, 0.0345], [0.0, 0.036]], OAK_D, 12, 0.7)
	# the screen behind the pipes: framed panels on both faces, a cut cresting along its top
	plain(k, O, Vector3(0, 1.0105, -0.127), Vector3(0.521, 0.742, 0.055), OAK_D.darkened(0.3), 0.5, Basis(Y, -X, Z))   # (thick: the sun came through a thin one)
	framed(k, O, Transform3D(BEHIND, Vector3(0, 1.016, -0.1545)), 0.742, 0.51, 0.012, 0.046, 3, 1, OAK, 0.44)
	var crest := [Vector2(-0.371, 0.0), Vector2(0.371, 0.0), Vector2(0.371, 0.012)]
	for i in range(23, 0, -1):
		var u := (i - 12) / 12.0
		crest.append(Vector2(u * 0.371, 0.02 + 0.03 * pow(cos(u * PI * 0.5), 0.8) + 0.009 * cos(u * PI * 5.0)))
	crest.append(Vector2(-0.371, 0.012))
	on(k, O, Transform3D(Basis(), Vector3(0, 1.27, -0.1665)), SW._outline(crest.map(func(p: Vector2) -> Vector2: return Vector2(p.x, -p.y))), [[0.0, 0.0], [0.0, 0.061]], OAK_D, {"bev": 0.003, "metres": true, "seed": 0.4})
	_organ_trunk(k)
	_organ_pipes(k)
	S._hinge(k, "pipes", Vector3(0, 0.76, 0.05))
	k["@notes"] = Vector3(0.0, 1.44, 0.05)


# The door in the back: a frame of its own on two strap hinges, a turned pull, a brass plate over the keyhole.
static func _organ_door(k: Dictionary, xf: Transform3D, s: Vector2) -> void:
	var O := "body|h_wood"
	plain(k, O, xf * Vector3(0, 0, 0.0015), Vector3(s.x + 0.01, s.y + 0.01, 0.003), OAK_D.darkened(0.7), 0.2, xf.basis)
	framed(k, O, xf * Transform3D(Basis(), Vector3(0, 0, 0.0032)), s.x - 0.006, s.y - 0.006, 0.0165, 0.045, 1, 2, OAK.darkened(0.06), 0.91)
	for sy: float in [-1.0, 1.0]:
		var y := sy * (s.y * 0.5 - 0.0275)
		var strap := []
		for p: Vector2 in [Vector2(0, -0.0085), Vector2(0.04, -0.0085), Vector2(0.09, -0.0055), Vector2(0.125, -0.0045), Vector2(0.131, -0.0095), Vector2(0.1415, -0.008), Vector2(0.158, 0.0)]:
			strap.append(p)
		for i in range(5, -1, -1):
			strap.append(Vector2((strap[i] as Vector2).x, -(strap[i] as Vector2).y))
		on(k, "body|x_iron", xf * Transform3D(Basis(), Vector3(-s.x * 0.5 + 0.004, y, 0.0196)), SW._outline(strap), [[0.0, 0.0], [0.0, 0.0022]], Color(0.12, 0.115, 0.11, 0.6), {"bev": 0.0006})
		S.pipe(k, "body|x_iron", [xf * Vector3(-s.x * 0.5 - 0.001, y - 0.017, 0.0195), xf * Vector3(-s.x * 0.5 - 0.001, y + 0.017, 0.0195)], 0.0046, 8, Color(0.14, 0.135, 0.13, 0.5), [1, 1])
		for x: float in [0.018, 0.062, 0.108]:
			SW._dome(S.bag(k, "body|x_iron"), SW._axis(xf * Vector3(-s.x * 0.5 + 0.004 + x, y, 0.0216), xf.basis.z), 0.0036, 0.0022, Color(0.17, 0.165, 0.16, 0.4), 6)
	var at := Vector3(s.x * 0.5 - 0.026, 0.035, 0.0196)
	turned(k, O, xf * at, xf.basis.z, [[0.0, 0.0], [0.0085, 0.0], [0.0062, 0.0035], [0.0058, 0.0055], [0.0122, 0.0095], [0.0125, 0.0125], [0.008, 0.0155], [0.0, 0.0162]], WALNUT, 12, 0.3)
	var plate := []
	for i in 16:
		var a := TAU * i / 16.0
		plate.append(Vector2(cos(a) * (0.0088 + 0.0012 * cos(a * 4.0)), sin(a) * (0.0142 + 0.0018 * cos(a * 4.0))))
	var kh := xf * Transform3D(Basis(), at + Vector3(0, -0.062, 0))
	on(k, "body|g_brass", kh, SW._outline(plate), [[0.0, 0.0], [0.0, 0.0014]], S.BRASS, {"bev": 0.0005, "al": 1.0})
	on(k, "body|x_iron", kh * Transform3D(Basis(), Vector3(0, 0.0022, 0.0012)), SW._circle(0.0024, 8), [[0.0, 0.0], [0.0, 0.0006]], Color(0.03, 0.03, 0.03, 0.9), {"bev": 0.0, "al": 0.9})
	on(k, "body|x_iron", kh * Transform3D(Basis(), Vector3(0, -0.0022, 0.0012)), SW._rect(0.0022, 0.0062), [[0.0, 0.0], [0.0, 0.0005]], Color(0.03, 0.03, 0.03, 0.9), {"bev": 0.0, "al": 0.9})


# The bay beside it: the bellows between their boards, two irons for weight on top, a leather strap to raise them by.
static func _organ_bellows(k: Dictionary, xf: Transform3D, s: Vector2) -> void:
	var O := "body|h_wood"
	var dk := OAK_D.darkened(0.45)
	var hw := s.x * 0.5
	var hh := s.y * 0.5
	var deep := 0.096
	plain(k, O, xf * Vector3(0, 0, -deep), Vector3(s.y + 0.02, s.x + 0.02, 0.006), dk, 0.33, xf.basis * Basis(Y, -X, Z))
	for sx: float in [-1.0, 1.0]:
		plain(k, O, xf * Vector3(sx * (hw + 0.004), 0, -deep * 0.5 + 0.002), Vector3(s.y + 0.02, 0.008, deep), dk.lightened(0.05), 0.4, xf.basis * Basis(Y, -X, Z))
		plain(k, O, xf * Vector3(0, sx * (hh + 0.004), -deep * 0.5 + 0.002), Vector3(s.x + 0.02, 0.008, deep), dk.lightened(0.05), 0.45, xf.basis)
	var z := -0.047
	var bw := s.x - 0.05
	var y0 := -hh + 0.022
	S.board(k, O, xf * Vector3(0, y0, z), Vector3(bw + 0.022, 0.018, 0.084), 0.002, OAK, 0, 0.52, xf.basis)
	# the leather, folded: out at every rib, in at every crease, pinched at the corners
	var folds := 6
	var rise := 0.052
	var prof := []
	for i in folds:
		prof.append([0.014, i * rise + 0.002])
		prof.append([0.0, i * rise + rise * 0.5])
	prof.append([0.014, folds * rise - 0.002])
	SW._cast(S.bag(k, "body|x_leather"), xf * Transform3D(Basis(), Vector3(0, y0 + 0.009, z)), SW._soft_rect(bw, 0.078, 0.012, 1), prof, Color(0.62, 0.42, 0.26, 0.6), {"bev": 0.0016, "al": 0.6})
	for i in folds:   # (the ribs' pasteboard edges)
		var line := []
		for p: Array in SW._soft_rect(bw + 0.0004, 0.0784, 0.012, 1):
			line.append(xf * Vector3(p[0].x, y0 + 0.009 + (i + 0.5) * rise, z + p[0].y))
		SW._round(S.bag(k, "body|x_leather"), Transform3D(), line, 0.0022, 4, Color(0.86, 0.78, 0.6, 0.6), {"closed": true, "side": xf.basis.y})
	var top := y0 + 0.009 + folds * rise
	S.board(k, O, xf * Vector3(0, top + 0.009, z), Vector3(bw + 0.022, 0.018, 0.084), 0.002, OAK, 0, 0.58, xf.basis)
	for sx: float in [-1.0, 1.0]:
		var iron := xf * Transform3D(Basis(Y, 0.06 * sx), Vector3(sx * 0.085, top + 0.018, z + 0.002))
		SW._cast(S.bag(k, "body|x_iron"), iron, SW._soft_rect(0.092, 0.054, 0.006, 2), [[0.0, 0.0], [0.0, 0.028], [0.003, 0.031]], Color(0.2, 0.2, 0.21, 0.5), {"bev": 0.0016})
		S.pipe(k, "body|x_iron", S.bend([iron * Vector3(-0.018, 0.03, 0), iron * Vector3(-0.016, 0.046, 0), iron * Vector3(0.016, 0.046, 0), iron * Vector3(0.018, 0.03, 0)], 2), 0.0032, 5, Color(0.24, 0.24, 0.25, 0.4))
	# the strap, nailed to the top board and hanging down in front of the folds
	var st := []
	for q: Vector2 in [Vector2(0.0, 0.0435), Vector2(-0.012, 0.0475), Vector2(-0.06, 0.049), Vector2(-0.13, 0.0505), Vector2(-0.165, 0.0545), Vector2(-0.178, 0.0505), Vector2(-0.165, 0.0475)]:
		st.append([xf * Vector3(0.0, top + 0.016 + q.x, z + q.y), 0.012, 0.0014])
	S.loft(k, "body|x_leather", st, Color(0.3, 0.17, 0.1, 0.6), 0.0, 0.5, 2, 8, xf.basis.x)
	for sx: float in [-0.005, 0.005]:
		SW._dome(S.bag(k, "body|g_brass"), SW._axis(xf * Vector3(sx, top + 0.0095, z + 0.0466), xf.basis.z), 0.0028, 0.0016, S.BRASS, 8)


# The wind trunk: a square wooden pipe up the back from the bellows' bay, its joints wrapped in leather, an elbow into the screen.
static func _organ_trunk(k: Dictionary) -> void:
	var O := "body|h_wood"
	var x := -0.224
	S.board(k, O, Vector3(x, 0.968, -0.1905), Vector3(0.082, 0.42, 0.046), 0.002, OAK.lightened(0.05), 1, 0.66)
	S.board(k, O, Vector3(x, 1.169, -0.1875), Vector3(0.098, 0.03, 0.054), 0.003, OAK_D, 0, 0.71)
	S.board(k, O, Vector3(x, 0.7725, -0.1885), Vector3(0.102, 0.024, 0.053), 0.003, OAK_D, 0, 0.73)
	for y: float in [0.86, 1.06]:
		SW._cast(S.bag(k, "body|x_leather"), SW._at(x, y, -0.1905), SW._soft_rect(0.0855, 0.0495, 0.003, 2), [[0.0015, 0.0], [0.0, 0.0015], [0.0, 0.026], [0.0015, 0.0275]], Color(0.66, 0.47, 0.3, 0.6), {"bev": 0.0004, "al": 0.6})
		for dx: float in [-0.028, 0.0, 0.028]:
			SW._dome(S.bag(k, "body|g_brass"), SW._axis(Vector3(x + dx, y + 0.0137, -0.2151), -Z), 0.0025, 0.0014, S.BRASS, 7)


static func _organ_keys(k: Dictionary) -> void:
	var O := "body|h_wood"
	var P := "body|x_plastic"
	# the shelf on two scrolled brackets, a moulded slip in front of the keys, a cheek at each end
	S.board(k, O, Vector3(0, 0.6135, 0.2645), Vector3(0.7, 0.027, 0.131), 0.003, OAK_D, 0, 0.27)
	for sx: float in [-1.0, 1.0]:
		var br := [Vector2(0.0, 0.0), Vector2(0.104, 0.0), Vector2(0.106, -0.014), Vector2(0.096, -0.024), Vector2(0.078, -0.026), Vector2(0.058, -0.036), Vector2(0.044, -0.056), Vector2(0.036, -0.078), Vector2(0.022, -0.094), Vector2(0.0, -0.1)]
		var side := Transform3D(Basis(Z, Y, -X), Vector3(sx * 0.27, 0.6005, 0.2))
		on(k, O, side * Transform3D(Basis(), Vector3(0, 0, -0.015)), SW._outline(br.map(func(p: Vector2) -> Vector2: return Vector2(p.x, -p.y))), [[0.0, 0.0], [0.0, 0.03]], OAK_D, {"bev": 0.0025, "metres": true, "seed": 0.5})
		var ck := [Vector2(-0.001, -0.004), Vector2(0.127, -0.004), Vector2(0.129, 0.008), Vector2(0.122, 0.02), Vector2(0.104, 0.026), Vector2(0.086, 0.03), Vector2(0.07, 0.042), Vector2(0.052, 0.05), Vector2(-0.001, 0.052)]
		on(k, O, Transform3D(Basis(Z, Y, -X), Vector3(sx * 0.327, 0.63, 0.2)) * Transform3D(Basis(), Vector3(0, 0, -0.021)), SW._outline(ck.map(func(p: Vector2) -> Vector2: return Vector2(p.x, -p.y))), [[0.0, 0.0], [0.0, 0.042]], OAK, {"bev": 0.003, "metres": true, "seed": 0.36})
	S.board(k, O, Vector3(0, 0.6305, 0.3245), Vector3(0.608, 0.017, 0.009), 0.0025, OAK, 0, 0.83)
	plain(k, "body|x_cloth", Vector3(0, 0.6475, 0.2022), Vector3(0.61, 0.006, 0.004), Color(0.55, 0.1, 0.09), 0.2)
	# the keys: bone naturals with a line across them, ebony sharps
	var n := 22
	var step := 0.6 / n
	for i in n:
		var x := -0.3 + step * (i + 0.5)
		SW._cast(S.bag(k, P), SW._at(x, 0.62875, 0.2615), SW._rect(step - 0.0016, 0.1155), [[0.0, 0.0], [0.0, 0.0123], [0.0012, 0.0135]], S.IVORY.darkened(0.035 * ((i * 7) % 3)), {"bev": 0.0004, "al": 0.7, "foot": false})
		if i < n - 1 and i % 7 in [0, 1, 3, 4, 5]:
			SW._cast(S.bag(k, P), SW._at(x + step * 0.5, 0.6418, 0.2385), SW._rect(0.0135, 0.0715), [[0.0, 0.0], [0.0012, 0.0095], [0.0024, 0.0112]], S.BLACK, {"bev": 0.0008, "al": 0.6})
	# the stops: a turned knob on its stem, a bone face lettered by hand, a brass ring on the board
	for sx: float in [-1.0, 1.0]:
		for j in 3:
			var at := Vector3(sx * 0.385, 0.578 + j * 0.047, 0.1985)
			S.ring(k, "body|g_brass", at, Z, [[0.0128, 0.0, 1.0, 0.3], [0.0128, 0.0018, 1.0], [0.0098, 0.0032, 1.0], [0.0062, 0.0032, 1.0, 0.7]], 10, S.BRASS)
			var pull := 0.012 if (j + int(sx > 0.0)) % 3 == 1 else 0.0
			S.fk(k, "body|x_plastic", Transform3D(), func(st: SurfaceTool) -> void: FK.turn(st, [[0.0055, 0.0, Color(0.08, 0.07, 0.07, 0.7)], [0.0055, 0.0125 + pull], [0.0132, 0.0165 + pull], [0.0146, 0.0215 + pull], [0.0138, 0.0265 + pull], [0.0118, 0.0278 + pull]], 12, 0.2), 0.0)
			S.ring(k, P, at + Z * (0.0276 + pull), Z, [[0.0119, 0.0, 0.6], [0.0112, 0.0009, 0.6], [0.0, 0.0012, 0.6]], 12, S.IVORY)
			S.words(k, "body|g_shell", Transform3D(Basis(), at + Z * (0.0291 + pull)), ["FLUTE", "8 FT", "TUBA", "OBOE", "4 FT", "VOX"][j + (3 if sx > 0.0 else 0)], 0.0052, 0.018, Color(0.12, 0.08, 0.07))


# Eleven tin pipes, tallest in the middle: a tapered foot, a flattened mouth with its lips and ears, a rolled top.
static func _organ_pipes(k: Dictionary) -> void:
	var T := "pipes|g_brass"
	for i in 11:
		var off := absf(i - 5.0)
		var h := 0.66 - 0.062 * off
		var r := 0.028 - 0.0022 * off
		var at := Vector3((i - 5) * 0.066, 0.76, 0.05)
		S.ring(k, T, at, Y, [[0.0072, 0.0, 1.0, 0.6], [r * 0.62, 0.052, 1.0], [r, 0.1, 0.5, 0.2], [r * 1.012, 0.1015, 0.2, 0.5], [r, 0.103, 0.6, 0.2], [r, h - 0.0045, 1.0], [r * 1.05, h - 0.003, 1.0], [r * 1.05, h, 1.0], [r * 0.9, h, 1.0], [r * 0.9, h - 0.05, 0.8, 1.0], [0.0, h - 0.052, 0.8, 1.0]], 12, TIN, 0.1 + 0.08 * i)
		# the mouth: a dark slot, a leaf-shaped upper lip pressed flat, the lower lip, an ear at either side
		var zf := r * 0.965
		var w := r * 0.66
		var up := [Vector2(-w, 0.0), Vector2(w, 0.0), Vector2(w * 0.94, r * 0.9), Vector2(w * 0.62, r * 1.9), Vector2(0.0, r * 2.9), Vector2(-w * 0.62, r * 1.9), Vector2(-w * 0.94, r * 0.9)]
		on(k, T, Transform3D(Basis(X, 0.05), at + Vector3(0, 0.1225, zf - 0.0045)), SW._outline(up.map(func(p: Vector2) -> Vector2: return Vector2(p.x, -p.y))), [[0.0, 0.0], [0.0, 0.0056 + r - zf]], TIN, {"bev": 0.0006, "al": 1.0, "foot": false})
		on(k, T, Transform3D(Basis(X, -0.09), at + Vector3(0, 0.1045, zf - 0.0045)), SW._outline([Vector2(-w, 0.0), Vector2(-w * 0.8, r * 0.75), Vector2(0.0, r * 1.25), Vector2(w * 0.8, r * 0.75), Vector2(w, 0.0)]), [[0.0, 0.0], [0.0, 0.0056 + r - zf]], TIN, {"bev": 0.0006, "al": 1.0, "foot": false})
		on(k, "pipes|x_plastic", Transform3D(Basis(), at + Vector3(0, 0.1135, zf - 0.004)), SW._rect(w * 1.96, 0.019), [[0.0, 0.0], [0.0, 0.0046 + r - zf]], Color(0.05, 0.05, 0.055), {"bev": 0.0, "al": 0.9, "foot": false})
		for sx: float in [-1.0, 1.0]:
			slab(k, T, at + Vector3(sx * (w + 0.0012), 0.1145, zf - 0.002), Vector3(0.0018, 0.027, 0.0125), TIN, 0.0)
	# the rail that holds them, with a gilt bead
	S.board(k, "body|h_wood", Vector3(0, 1.0, 0.0165), Vector3(0.744, 0.03, 0.012), 0.002, OAK_D, 0, 0.35)
	S.board(k, "body|h_wood", Vector3(0, 0.7675, 0.05), Vector3(0.735, 0.015, 0.07), 0.003, OAK, 0, 0.47)


# ---------------------------------------------------------------- the synthesizer: stand, case, back (181)

const YS := 0.7
const Y0 := 0.716
const SW_ := 0.88
const SD := 0.4
const CASE := Color(0.105, 0.105, 0.115)


static func synth_stand(k: Dictionary) -> void:
	var R := "body|x_plastic"
	var I := R
	var col := Color(0.115, 0.116, 0.128, 0.7)
	for z: float in [-0.11, 0.11]:
		S.pipe(k, I, [Vector3(-0.32, 0.016, z), Vector3(0.3, YS - 0.01, z)], 0.013, 12, col)
		S.pipe(k, I, [Vector3(0.32, 0.016, z + 0.028 * signf(z)), Vector3(-0.3, YS - 0.01, z + 0.028 * signf(z))], 0.013, 12, col)
	for x: float in [-0.32, 0.32]:
		S.pipe(k, I, [Vector3(x, 0.016, -0.182), Vector3(x, 0.016, 0.182)], 0.0145, 12, col)
	for x: float in [-0.3, 0.3]:
		S.pipe(k, I, [Vector3(x, YS, -0.172), Vector3(x, YS, 0.172)], 0.0135, 12, col)
	for e: Array in [[-0.32, 0.016, 0.195], [0.32, 0.016, 0.195], [-0.3, YS, 0.19], [0.3, YS, 0.19]]:   # (rubber ends, ribbed)
		for sz: float in [-1.0, 1.0]:
			S.ring(k, R, Vector3(e[0], e[1], sz * (float(e[2]) - 0.036)), Z * sz, [[0.0146, 0.0, 0.5], [0.016, 0.0012, 0.5], [0.016, 0.033, 0.5], [0.0135, 0.036, 0.5], [0.0, 0.036, 0.5]], 10, S.BLACK)
	# the pivot: a bolt through all four tubes, washers, a nut behind and a star knob in front
	var mid := YS * 0.5 + 0.003
	S.pipe(k, "body|x_steel", [Vector3(0, mid, -0.158), Vector3(0, mid, 0.16)], 0.0066, 10, PIN)
	for z: float in [-0.0965, 0.0965]:
		S.ring(k, R, Vector3(0, mid, z), Z * -signf(z), [[0.016, 0.0, 0.6], [0.016, 0.008, 0.6], [0.0066, 0.0085, 0.6]], 12, S.BLACK)
	SW._hexbolt(k_of(k, "body|"), SW._axis(Vector3(0, mid, -0.1515), -Z), 0.0125)
	var star := []
	for i in 18:
		star.append(Vector2.from_angle(TAU * i / 18.0) * (0.021 + (0.0032 if i % 3 == 0 else -0.0014)))
	on(k, R, Transform3D(Basis(), Vector3(0, mid, 0.1505)), SW._outline(star), [[0.004, 0.0], [0.0, 0.004], [0.0, 0.0135], [0.006, 0.0185]], S.BLACK, {"bev": 0.001, "al": 0.6})
	SW._dome(S.bag(k, "body|x_steel"), SW._axis(Vector3(0, mid, 0.169), Z), 0.0058, 0.0022, SW.STEEL, 10)


# (finish_switches.gd names its own buckets: this puts them in part `pre`.)
static func k_of(k: Dictionary, pre: String) -> Dictionary:
	for b: String in ["x_steel", "x_plastic"]:
		S.bag(k, pre + b)
	return {"x_steel": k[pre + "x_steel"], "x_plastic": k[pre + "x_plastic"]}


# The case: a black shell (the raised back its panel slopes up on), walnut cheeks cut to one line.
static func synth_case(k: Dictionary) -> void:
	var G := "body|g_shell"
	var hw := SW_ * 0.5
	var along := Transform3D(Basis(Z, Y, -X), Vector3(hw, Y0, 0))
	var flip := func(p: Vector2) -> Vector2: return Vector2(p.x, -p.y)
	var low := [Vector2(-SD * 0.5, 0.0), Vector2(SD * 0.5, 0.0), Vector2(SD * 0.5, 0.058), Vector2(0.04, 0.058), Vector2(0.04, 0.1), Vector2(-SD * 0.5, 0.17)]
	on(k, G, along * Transform3D(Basis(), Vector3(0, 0, 0)), SW._poly(low.map(flip)), [[0.0, 0.0], [0.0, SW_]], CASE, {"bev": 0.0012, "seed": 0.27 + S.STEEL})
	S.box(k, G, Vector3(0.0, Y0 + 0.09, 0.0455), Vector3(SW_ - 0.001, 0.02, 0.012), 0.002, CASE.lightened(0.05), 0.31 + S.STEEL)
	for sx: float in [-1.0, 1.0]:
		var cheek := [Vector2(-SD * 0.5 - 0.004, 0.0), Vector2(SD * 0.5 + 0.004, 0.0), Vector2(SD * 0.5 + 0.004, 0.086), Vector2(SD * 0.5 - 0.004, 0.0955), Vector2(0.07, 0.1085), Vector2(0.045, 0.1135), Vector2(0.02, 0.1225), Vector2(-SD * 0.5 + 0.012, 0.19), Vector2(-SD * 0.5 - 0.004, 0.186)]
		on(k, "body|h_wood", Transform3D(Basis(Z, Y, -X), Vector3(sx * (hw + 0.015) + 0.015, Y0, 0)), SW._outline(cheek.map(flip)), [[0.0, 0.0], [0.0, 0.03]], WALNUT, {"bev": 0.003, "metres": true, "seed": 0.43 + 0.1 * sx})
		for z: float in [-0.15, 0.15]:   # (a brass screw in a cup washer)
			var out := X * sx
			var c := Vector3(sx * (hw + 0.03), Y0 + 0.034, z)
			S.ring(k, "body|g_brass", c, out, [[0.0068, -0.0002, 1.0, 0.4], [0.0062, 0.0011, 1.0], [0.0044, 0.0012, 1.0], [0.0038, 0.0005, 1.0, 0.7]], 9, S.BRASS)
			S.screw(k_of(k, "body|"), c - out * 0.0004, out, 0.0038, z * 9.0, S.BRASS_D)


# What the back is for: mains, MIDI, sound, control voltage; louvres over the works; and its two leads tied down the stand.
static func synth_back(k: Dictionary) -> void:
	var G := "body|g_shell"
	var B := Transform3D(BEHIND, Vector3(0, Y0 + 0.084, -SD * 0.5))   # (x to the right as you stand behind it)
	var kk := k_of(k, "body|")
	on(k, G, B, SW._soft_rect(SW_ - 0.03, 0.14, 0.005, 3), [[0.0, 0.0], [0.0, 0.0014]], Color(0.185, 0.19, 0.205), {"bev": 0.0004, "seed": 0.6 + S.STEEL})
	for x: float in [-0.4165, 0.4165]:
		for y: float in [-0.0605, 0.0605]:
			S.screw(kk, B * Vector3(x, y, 0.0013), -Z, 0.0036, x * 7.0 + y * 30.0)
	var ink := Color(0.83, 0.84, 0.85)
	var say := func(txt: String, x: float, y: float, h: float, fit: float) -> void:
		S.words(k, G, B * Transform3D(Basis(), Vector3(x, y, 0.0017)), txt, h, fit, ink, 0.2)
	var box := func(x: float, y: float, w: float, h: float) -> void:   # (a thin printed line round a group)
		for e: Array in [[x, y + h * 0.5, w, 0.0011], [x, y - h * 0.5, w, 0.0011], [x - w * 0.5, y, 0.0011, h], [x + w * 0.5, y, 0.0011, h]]:
			S.face(k, G, B * Vector3(e[0], e[1], 0.0016), e[2], e[3], ink.darkened(0.25), 0.2, BEHIND)
	# mains, at the left
	box.call(-0.345, 0.004, 0.118, 0.098)
	say.call("AC 100-240V", -0.345, 0.0435, 0.0066, 0.1)
	on(k, "body|x_plastic", B * Transform3D(Basis(), Vector3(-0.369, -0.004, 0.0012)), SW._soft_rect(0.05, 0.0365, 0.004, 3), [[0.0, 0.0], [0.0, 0.0026]], S.BLACK, {"bev": 0.0006, "al": 0.6})
	_plug(k, B * Transform3D(Basis(), Vector3(-0.369, -0.004, 0.0036)))
	on(k, "body|x_plastic", B * Transform3D(Basis(), Vector3(-0.3165, -0.004, 0.0012)), SW._soft_rect(0.022, 0.032, 0.0025, 2), [[0.0, 0.0], [0.0, 0.0024]], S.BLACK, {"bev": 0.0005, "al": 0.6})
	for s: float in [-1.0, 1.0]:   # (a rocker switch, pressed on at the top)
		on(k, "body|x_plastic", B * Transform3D(Basis(X, 0.16), Vector3(-0.3165, -0.004 + s * 0.0062, 0.0028 - s * 0.0009)), SW._rect(0.015, 0.0124), [[0.0, 0.0], [0.0, 0.0026]], Color(0.78, 0.1, 0.07), {"bev": 0.0004, "al": 0.5})
	say.call("I", -0.3165, 0.0165, 0.0055, 0.01)
	say.call("O", -0.3165, -0.0275, 0.0055, 0.01)
	S.ring(k, "body|x_plastic", B * Vector3(-0.3, 0.0265, 0.0012), -Z, [[0.0068, 0.0, 0.6], [0.0068, 0.002, 0.6], [0.0052, 0.0052, 0.6], [0.0, 0.0056, 0.6]], 12, S.BLACK)   # (the fuse)
	say.call("FUSE", -0.327, 0.0265, 0.0052, 0.03)
	# MIDI
	box.call(-0.205, 0.004, 0.122, 0.098)
	say.call("MIDI", -0.205, 0.0435, 0.0066, 0.1)
	for i in 3:
		var x := -0.244 + 0.039 * i
		S.ring(k, "body|x_plastic", B * Vector3(x, 0.0, 0.0012), -Z, [[0.0166, 0.0, 0.6], [0.0166, 0.0018, 0.6], [0.0152, 0.0024, 0.6], [0.0112, 0.0024, 0.6], [0.0106, 0.0004, 0.9], [0.0, 0.0004, 0.9]], 14, S.BLACK.lightened(0.03))
		for j in 5:
			var a := PI + PI * 0.25 * j
			S.ring(k, "body|x_steel", B * Vector3(x + cos(a) * 0.0066, -sin(a) * -0.0066, 0.0015), -Z, [[0.0011, 0.0, 0.2], [0.0, 0.0009, 0.2]], 5, SW.STEEL)
		say.call(["IN", "OUT", "THRU"][i], x, -0.0285, 0.0062, 0.03)
	# sound: two rows of quarter-inch jacks
	box.call(0.0, 0.004, 0.252, 0.098)
	say.call("AUDIO", -0.09, 0.0435, 0.0066, 0.1)
	say.call("PEDALS", 0.07, 0.0435, 0.0066, 0.1)
	for i in 6:
		var x := -0.104 + 0.0416 * i
		_jack(k, B * Vector3(x, 0.006, 0.0012), 0.0072)
		say.call(["LEFT", "RIGHT", "PHONES", "SUSTAIN", "PEDAL", "CLOCK"][i], x, -0.0185, 0.0052, 0.036)
	S.sticker(k, B * Vector3(-0.055, -0.0335, 0.0016), 0.11, 0.0115, 0.31, BEHIND, Color(0.12, 0.12, 0.13), "body|g_print")
	# control voltage, brass
	box.call(0.2, 0.004, 0.122, 0.098)
	say.call("CV / GATE", 0.2, 0.0435, 0.0066, 0.1)
	for r in 2:
		for i in 4:
			_jack(k, B * Vector3(0.155 + 0.03 * i, 0.021 - 0.034 * r, 0.0012), 0.0052, S.BRASS)
			if r == 0:
				say.call(["PITCH", "GATE", "MOD", "SYNC"][i], 0.155 + 0.03 * i, 0.0065, 0.0044, 0.026)
	# louvres over the works, and the maker's plate
	on(k, G, B * Transform3D(Basis(), Vector3(0.345, 0.018, 0.0013)), SW._soft_rect(0.128, 0.062, 0.003, 2), [[0.0, 0.0], [0.0, 0.0012]], Color(0.16, 0.165, 0.18), {"bev": 0.0003, "seed": 0.4 + S.STEEL})
	S.face(k, G, B * Vector3(0.345, 0.018, 0.0027), 0.118, 0.051, Color(0.2, 0.205, 0.22), 0.4 + S.LOUVRES, BEHIND)
	on(k, G, B * Transform3D(Basis(), Vector3(0.345, -0.0385, 0.0013)), SW._soft_rect(0.12, 0.034, 0.003, 2), [[0.0, 0.0], [0.0, 0.0011]], Color(0.72, 0.73, 0.75), {"bev": 0.0003, "seed": 0.3})
	S.words(k, G, B * Transform3D(Basis(), Vector3(0.345, -0.032, 0.0027)), "ODD CADET", 0.0092, 0.1, Color(0.1, 0.1, 0.11), 0.2)
	S.sticker(k, B * Vector3(0.345, -0.047, 0.0027), 0.08, 0.008, 0.31, BEHIND, Color(0.78, 0.79, 0.81), "body|g_print")
	_synth_leads(k, B)


# A right-angled mains plug pushed home, its lead leaving downward.
static func _plug(k: Dictionary, xf: Transform3D) -> void:
	on(k, "body|x_plastic", xf, SW._outline([Vector2(-0.0135, -0.0095), Vector2(0.0135, -0.0095), Vector2(0.0135, 0.006), Vector2(0.007, 0.0135), Vector2(0.0048, 0.021), Vector2(-0.0048, 0.021), Vector2(-0.007, 0.0135), Vector2(-0.0135, 0.006)]), [[0.0, 0.0], [0.0, 0.0062], [0.0015, 0.0072]], S.BLACK.lightened(0.02), {"bev": 0.0006, "al": 0.6})


# A jack socket: a hexagon nut on a threaded collar, dark inside.
static func _jack(k: Dictionary, at: Vector3, r: float, col := S.SILVER) -> void:
	SW._press(S.bag(k, "body|g_brass"), SW._axis(at, -Z), SW._poly(range(6).map(func(i: int) -> Vector2: return Vector2.from_angle(TAU * i / 6.0 + 0.3) * r * 1.5)), [[0.0, 0.0, 0.0, 1.0, 0.3], [0.0, r * 0.22, 0.0, 1.0, 0.0], [r * 0.12, r * 0.3, 1.0, 1.0, 0.0]], col)
	S.ring(k, "body|g_brass", at - Z * r * 0.28, -Z, [[r * 1.0, 0.0, 1.0, 0.6], [r * 0.96, r * 0.24, 1.0], [r * 0.68, r * 0.26, 1.0, 0.3], [r * 0.6, r * 0.04, 0.8, 1.0], [0.0, r * 0.02, 0.8, 1.0]], 8, col)


# The mains lead and the sound lead: out of their plugs, along the arm of the stand and down it, tied on, the loose ends coiled up.
static func _synth_leads(k: Dictionary, back: Transform3D) -> void:
	var R := "body|x_plastic"
	var z := -SD * 0.5 - 0.0065
	var p0: Vector3 = back * Vector3(-0.369, -0.0245, 0.0068)
	var rod := func(u: float, o: float) -> Vector3: return Vector3(lerpf(-0.3, 0.32, u), lerpf(YS - 0.01, 0.016, u), -0.138) + Vector3(0.74, 0.67, 0.0) * o + Vector3(0, 0, -0.017)
	var r2 := func(u: float) -> Vector3: return Vector3(lerpf(0.3, -0.32, u), lerpf(YS - 0.01, 0.016, u), -0.11) + Vector3(0.0, 0.0, -0.0165)
	var down := []
	for i in 9:
		down.append((r2.call(0.06 + 0.72 * i / 8.0) as Vector3) + Vector3(0.002 * sin(i * 2.1), 0.002 * cos(i * 1.7), 0.0))
	S.pipe(k, R, S.bend([p0, p0 + Vector3(0.002, -0.03, -0.0005), Vector3(0.355, Y0 - 0.03, z + 0.012), Vector3(0.31, YS - 0.022, -0.15), r2.call(0.05), down[0]], 4), 0.0034, 6, S.BLACK.lightened(0.015))
	S.pipe(k, R, down, 0.0034, 6, S.BLACK.lightened(0.015), [2, 0])
	for u: float in [0.12, 0.42, 0.74]:   # (ties)
		var c: Vector3 = r2.call(u)
		var dir := Vector3(-0.62, -0.684, 0).normalized()
		S.ring(k, R, c + Vector3(0, 0, 0.0165) - dir * 0.005, dir, [[0.0135, 0.0, 0.7], [0.0146, 0.0012, 0.7], [0.0146, 0.0088, 0.7], [0.0135, 0.01, 0.7]], 12, Color(0.16, 0.16, 0.17), 0.2, false, 1.0)
		S.pipe(k, R, [c + dir * -0.0045 + Vector3(0, 0, -0.0012), c + dir * 0.0045 + Vector3(0, 0, -0.0012)], 0.0052, 8, Color(0.16, 0.16, 0.17), [1, 1])
	# the coil at the foot, wound and tied to the tube, its plug hanging out of it
	var foot: Vector3 = r2.call(0.8)
	var loop := []
	for i in 3 * 12 + 1:
		var t := TAU * i / 12.0
		var rr := 0.043 + 0.0045 * sin(i * 0.9)
		loop.append(foot + Vector3(cos(t + 0.8) * rr * 0.72, -0.036 + sin(t + 0.8) * rr, -0.002 - 0.0035 * (i / 12)))
	S.pipe(k, R, loop, 0.0034, 5, S.BLACK.lightened(0.015), [2, 2])
	S.ring(k, R, foot + Vector3(0.0, 0.0125, -0.014), Vector3(0.1, -1.0, 0.0), [[0.0082, 0.0, 0.7], [0.0095, 0.001, 0.7], [0.0095, 0.008, 0.7], [0.0082, 0.009, 0.7]], 10, Color(0.16, 0.16, 0.17), 0.2, false, 1.1)
	var end: Vector3 = loop[loop.size() - 1]
	S.pipe(k, R, S.bend([end, end + Vector3(0.012, -0.03, -0.004), end + Vector3(0.008, -0.055, -0.002)], 3), 0.0034, 6, S.BLACK.lightened(0.015), [2, 0])
	var plug := end + Vector3(0.0075, -0.056, -0.002)
	S.ring(k, R, plug, Vector3(-0.12, -1, 0), [[0.0036, 0.0, 0.6], [0.0062, 0.004, 0.6], [0.0072, 0.016, 0.6], [0.0112, 0.0215, 0.6], [0.0112, 0.0335, 0.6], [0.0098, 0.035, 0.6], [0.0, 0.0352, 0.6]], 10, S.BLACK, 0.2, false, 0.75)
	for sx: float in [-0.0044, 0.0044]:
		S.pipe(k, "body|g_brass", [plug + Vector3(sx - 0.004, -0.034, 0), plug + Vector3(sx - 0.0057, -0.05, 0)], 0.0016, 6, S.BRASS, [0, 2], {"alpha": [1.0, 1.0]})
	# the sound lead: from LEFT, a slack loop to the other tube
	var j: Vector3 = back * Vector3(-0.104, 0.006, 0.0)
	S.ring(k, R, j + Vector3(0, 0.0, -0.0036), -Z, [[0.0082, 0.0, 0.6], [0.0088, 0.0008, 0.6], [0.0088, 0.0062, 0.6], [0.0078, 0.0074, 0.6], [0.0, 0.0075, 0.6]], 12, S.BLACK)
	S.ring(k, R, j + Vector3(0, -0.006, -0.0072), -Y, [[0.0036, 0.0, 0.6], [0.0036, 0.02, 0.6], [0.0024, 0.028, 0.6]], 9, S.BLACK)
	var s1 := S.bend([j + Vector3(0, -0.032, -0.0072), j + Vector3(-0.002, -0.06, -0.0062), Vector3(0.03, Y0 - 0.055, -0.196), Vector3(-0.09, Y0 - 0.105, -0.18), Vector3(-0.19, Y0 - 0.12, -0.166), rod.call(0.235, 0.0)], 5)
	S.pipe(k, R, s1, 0.003, 6, Color(0.5, 0.075, 0.06))
	var d2 := []
	for i in 8:
		d2.append(rod.call(0.235 + 0.6 * i / 7.0, 0.0015 * sin(i * 2.4)))
	S.pipe(k, R, d2, 0.003, 6, Color(0.5, 0.075, 0.06), [2, 2])
	for u: float in [0.27, 0.55, 0.8]:
		var c: Vector3 = rod.call(u, 0.0)
		var dir := Vector3(0.62, -0.684, 0).normalized()
		S.ring(k, R, c + Vector3(0, 0, 0.017) - dir * 0.005, dir, [[0.0135, 0.0, 0.7], [0.0146, 0.0012, 0.7], [0.0146, 0.0088, 0.7], [0.0135, 0.01, 0.7]], 12, Color(0.16, 0.16, 0.17))
		S.pipe(k, R, [c - dir * 0.0045 + Vector3(0, 0, -0.0012), c + dir * 0.0045 + Vector3(0, 0, -0.0012)], 0.0048, 8, Color(0.16, 0.16, 0.17), [1, 1])


# ---------------------------------------------------------------- the harpsichord's lid (181)

const JADE := Color(0.055, 0.225, 0.19)
const LID_RED := Color(0.62, 0.115, 0.075)
const LEAF := Color(0.93, 0.7, 0.27)


# (band_early.gd's small flat things: a mark of ink on a page, a flower's petal, two and four triangles each.)
static func mark(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, bas := Basis()) -> void:
	var o := c + bas.z * s.z * 0.5
	var x := bas.x * s.x * 0.5
	var y := bas.y * s.y * 0.5
	FK.CP._quad(st, o - x - y, o + x - y, o + x + y, o - x + y, col, bas.z)


static func petal(st: SurfaceTool, c: Vector3, r: float, col: Color, turn: float) -> void:
	var q := []
	for i in 6:
		q.append(c + Vector3(cos(turn + TAU * i / 6.0), 0.0, sin(turn + TAU * i / 6.0)) * r)
	for i in range(1, 5):
		FK.CP._tri(st, q[0], q[i], q[i + 1], col.lightened(0.08) if i in [2, 3] else col, Y)


# A flat brushed line on a face at xf (x along it, y up it, z out): pts [Vector2, ...], w its half width at each (one or many).
static func stroke(k: Dictionary, bucket: String, xf: Transform3D, pts: Array, w, col: Color, seed := 0.2) -> void:
	var b := S.bag(k, bucket)
	var m := pts.size()
	var l := []
	for i in m:
		var t: Vector2 = ((pts[mini(i + 1, m - 1)] as Vector2) - pts[maxi(i - 1, 0)]).normalized()
		var h: float = w[i] if w is Array else w
		var n := Vector2(-t.y, t.x) * h
		l.append([(pts[i] as Vector2) - n, (pts[i] as Vector2) + n])
	for i in m - 1:
		var q := []
		for p: Vector2 in [l[i][0], l[i + 1][0], l[i + 1][1], l[i][1]]:
			q.append([Vector3(p.x, p.y, 0), Z, S._c(col, 1.0), Vector2.ZERO])
		b.quad(xf, q[0], q[1], q[2], q[3], seed)


# A brushed leaf from a to b, `fat` its half width, curling by `curl`.
static func leaf(k: Dictionary, bucket: String, xf: Transform3D, a: Vector2, b: Vector2, fat: float, curl: float, col: Color) -> void:
	var pts := []
	var w := []
	var n := (b - a).orthogonal()
	for i in 6:
		var u := i / 5.0
		pts.append(a.lerp(b, u) + n * curl * sin(u * PI))
		w.append(fat * pow(sin(PI * (0.06 + 0.9 * u)), 0.8) * (1.0 - 0.35 * u))
	stroke(k, bucket, xf, pts, w, col)


# A scroll of acanthus: a stem that winds up on itself, leaves leaving it on both sides, a bud in its eye.
# (it lies within its corner: its foot runs out along the frame, and `up` its height on up the other side)
static func acanthus(k: Dictionary, bucket: String, xf: Transform3D, s: float, flip: float, col: Color, up := 1.05) -> void:
	var pts := []
	var w := []
	var mid := Vector2(0.62, 0.52)
	for i in 23:
		var u := i / 22.0
		var a := PI + 0.95 - u * 6.6
		var r := s * lerpf(0.6, 0.1, pow(u, 0.62))
		pts.append((mid * s + Vector2(cos(a), -sin(a) * 1.0) * r) * Vector2(1.0, flip))
		w.append(s * lerpf(0.018, 0.034, sin(PI * minf(u * 1.3, 1.0))) * (1.0 - 0.35 * u))
	stroke(k, bucket, xf, pts, w, col)
	# leaves on its outer side, laid back along it, each a little smaller; two that run out along the frame; a shoot inside
	for e: Array in [[1, 0.36], [4, 0.42], [7, 0.36], [10, 0.29], [13, 0.2]]:
		var p: Vector2 = pts[e[0]]
		var t: Vector2 = ((pts[int(e[0]) + 1] as Vector2) - p).normalized()
		var o := (p - mid * s * Vector2(1.0, flip)).normalized()
		var hand := signf(t.cross(o))
		leaf(k, bucket, xf, p, p + (t * 0.72 + o * 0.7).normalized() * s * float(e[1]), s * 0.082 * (0.6 + float(e[1])), -0.24 * hand, col)
	var foot: Vector2 = pts[0]
	leaf(k, bucket, xf, foot, foot + Vector2(0.85, -0.12 * flip) * s, s * 0.07, 0.12 * flip, col)
	if up > 0.0:
		leaf(k, bucket, xf, foot, foot + Vector2(-0.08, up * flip) * s, s * 0.07, 0.12 * flip, col)
	S.ring(k, bucket, xf * Vector3((pts[22] as Vector2).x, (pts[22] as Vector2).y, 0.0), xf.basis.z, [[s * 0.085, 0.0, 1.0], [s * 0.06, s * 0.02, 1.0], [0.0, s * 0.03, 1.0]], 8, col)


# A flower painted on: five petals and an eye, over two leaves.
static func flower(k: Dictionary, xf: Transform3D, c: Vector2, r: float, col: Color, turn: float) -> void:
	var B := "body|g_shell"
	for a: float in [turn + 0.4, turn + 2.9]:
		leaf(k, B, xf * Transform3D(Basis(), Vector3(0, 0, 0.0001)), c, c + Vector2.from_angle(a) * r * 2.1, r * 0.42, 0.16, Color(0.24, 0.42, 0.2))
	for i in 5:
		var d := Vector2.from_angle(turn + TAU * i / 5.0)
		var q := []
		for j in 6:
			var p := c + d * r * 0.56 + (d * cos(TAU * j / 6.0) * 0.52 + d.orthogonal() * sin(TAU * j / 6.0) * 0.46) * r
			q.append([Vector3(p.x, p.y, 0.0003 + 0.00006 * i), Z, S._c(col.lightened(0.25) if j in [0, 1, 5] else col, 1.0), Vector2.ZERO])
		for j in range(1, 5):
			S.bag(k, B).tri(xf, q[0], q[j], q[j + 1], 0.2)
	S.ring(k, B, xf * Vector3(c.x, c.y, 0.0007), xf.basis.z, [[r * 0.26, 0.0, 1.0], [0.0, r * 0.08, 1.0]], 6, Color(0.95, 0.76, 0.28) if col.b < 0.7 else Color(0.8, 0.3, 0.2), 0.2)


# The lid itself, from where it lies shut (`place`), open about `hinge`: outside a gilt border, a field a shade lighter in it with
# scrolls in its corners and a lyre between two sprays of laurel; inside a border of printed paper, flowers and the old motto.
static func lid(k: Dictionary, place: Transform3D, hinge: Vector3) -> void:
	var E: GDScript = load("res://scripts/band_early.gd")
	var P := "body|h_wood"
	var G := "body|g_brass"
	var plan := func(grow: float) -> Array: return E._plan(grow)
	var painted := FH.PAINTED
	# the board, its edge moulded, a bead of gilt run round it
	SW._cast(S.bag(k, P), place, SW._outline(plan.call(0.006)), [[0.0035, 0.0], [0.0, 0.0035], [0.0, 0.0085], [0.0045, 0.012]], JADE, {"seed": painted + 0.21, "metres": true, "bev": 0.0008})
	SW._cast(S.bag(k, P), place, SW._outline(plan.call(-0.012)), [[0.002, -0.0042], [0.0, -0.0022], [0.0, 0.002]], LID_RED, {"seed": painted + 0.47, "metres": true, "bev": 0.0006})
	var bead := []
	for p: Vector2 in plan.call(0.0062):
		bead.append(place * Vector3(p.x, 0.006, p.y))
	SW._round(S.bag(k, G), Transform3D(), bead, 0.0026, 6, LEAF, {"closed": true, "side": place.basis.y, "alpha": bead.map(func(_p) -> float: return 1.0)})
	# lines that follow the plan: [how far in, how wide]
	var loop := func(xf: Transform3D, y: float, up: float, grow: float, wide: float, bucket: String, col: Color, seed: float) -> void:
		var a: Array = plan.call(grow)
		var b: Array = plan.call(grow - wide)
		for i in a.size():
			var j := (i + 1) % a.size()
			var q := []
			for p: Vector2 in [a[i], b[i], b[j], a[j]]:
				q.append([Vector3(p.x, y, p.y), Vector3(0, up, 0), S._c(col, 1.0), Vector2(p.x, p.y) if bucket == P else Vector2.ZERO])
			S.bag(k, bucket).quad(xf, q[0], q[1], q[2], q[3], seed)
	var hi := 0.0122
	loop.call(place, hi, 1.0, -0.02, 0.0065, G, LEAF, 0.2)
	loop.call(place, hi, 1.0, -0.0315, 0.0018, G, LEAF, 0.2)
	loop.call(place, hi, 1.0, -0.0345, 0.026, P, JADE.darkened(0.3), painted + 0.3)
	loop.call(place, hi + 0.0001, 1.0, -0.0618, 0.0018, G, LEAF, 0.2)
	loop.call(place, hi + 0.0001, 1.0, -0.0655, 0.0045, G, LEAF, 0.2)
	# a small gilt lozenge every so often in the dark band
	var mid: Array = plan.call(-0.0475)
	var run := 0.0
	for i in mid.size():
		var a: Vector2 = mid[i]
		var b: Vector2 = mid[(i + 1) % mid.size()]
		var l := a.distance_to(b)
		var t := (b - a) / l
		while run < l:
			var c := a + t * run
			var q := []
			for d: Vector2 in [t * 0.011, t.orthogonal() * 0.0055, -t * 0.011, -t.orthogonal() * 0.0055]:
				q.append([Vector3(c.x + d.x, hi + 0.0003, c.y + d.y), Y, S._c(LEAF, 1.0), Vector2.ZERO])
			S.bag(k, G).quad(place, q[0], q[1], q[2], q[3], 0.2)
			run += 0.05
		run -= l
	# on the outside, x runs along the lid toward its tail and y toward the hinge (as you see it standing behind)
	var out := place * Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)), Vector3(0, hi + 0.0002, 0))
	for e: Array in [[Vector2(-0.17, 0.315), 0.0, -1.0, 0.115, 1.0], [Vector2(-0.17, -0.315), 0.0, 1.0, 0.115, 1.0], [Vector2(0.62, 0.316), PI, 1.0, 0.084, 0.0]]:
		acanthus(k, G, out * Transform3D(Basis(Z, float(e[1])), Vector3((e[0] as Vector2).x, (e[0] as Vector2).y, 0.0)), e[3], e[2], LEAF, e[4])
	_lyre(k, G, out * Transform3D(Basis(), Vector3(0.105, 0.125, 0.0)), 0.115)
	# strap hinges, let into the outside
	for z: float in [0.18, -0.2, -0.58]:
		var hx := place * Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(-0.41, 0.0121, z))
		on(k, G, hx, SW._outline([Vector2(0.0, -0.019), Vector2(0.03, -0.019), Vector2(0.042, -0.009), Vector2(0.07, -0.0055), Vector2(0.079, 0.0), Vector2(0.07, 0.0055), Vector2(0.042, 0.009), Vector2(0.03, 0.019), Vector2(0.0, 0.019)]), [[0.0, 0.0], [0.0, 0.0017]], S.BRASS, {"bev": 0.0005, "al": 1.0, "foot": false})
		for p: Vector2 in [Vector2(0.017, -0.0115), Vector2(0.017, 0.0115), Vector2(0.058, 0.0)]:
			SW._dome(S.bag(k, G), hx * Transform3D(OUT, Vector3(p.x, p.y, 0.0017)), 0.0034, 0.0014, S.BRASS_D, 6)
	for z: float in [0.18, -0.2, -0.58]:   # (their knuckles)
		var c := hinge + Vector3(-0.004, -0.004, z)
		S.pipe(k, G, [c - Z * 0.03, c + Z * 0.03], 0.0062, 9, S.BRASS, [1, 1], {"alpha": [1.0, 1.0]})
		for dz: float in [-0.01, 0.01]:
			S.ring(k, G, c + Z * (dz - 0.0008), Z, [[0.0062, 0.0, 0.4, 0.9], [0.0062, 0.0016, 0.4, 0.9]], 9, S.BRASS_D)
	# inside: a border of block-printed paper between gilt lines
	var lo := -0.0044
	loop.call(place, lo, -1.0, -0.0165, 0.004, G, LEAF, 0.2)
	loop.call(place, lo, -1.0, -0.0205, 0.0245, P, Color(0.88, 0.8, 0.6), painted + 0.3)
	loop.call(place, lo - 0.0001, -1.0, -0.045, 0.0045, G, LEAF, 0.2)
	mid = plan.call(-0.03275)
	run = 0.0
	var n := 0
	for i in mid.size():
		var a: Vector2 = mid[i]
		var b: Vector2 = mid[(i + 1) % mid.size()]
		var l := a.distance_to(b)
		var t := (b - a) / l
		while run < l:
			var c := a + t * run
			var s := 0.0098 if n % 2 == 0 else 0.0045
			var q := []
			for d: Vector2 in [t * s, t.orthogonal() * s * 0.85, -t * s, -t.orthogonal() * s * 0.85]:
				q.append([Vector3(c.x + d.x, lo - 0.0002, c.y + d.y), -Y, S._c(JADE.lightened(0.04) if n % 2 == 0 else LID_RED, 1.0), Vector2.ZERO])
			S.bag(k, "body|g_shell").quad(place, q[0], q[1], q[2], q[3], 0.2)
			run += 0.024
			n += 1
		run -= l
	# the motto along the hinge, and sprays of flowers in the two ends of the field (x toward the tail, y away from the hinge)
	var ins := place * Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)), Vector3(0, lo, 0))
	S.words(k, "body|g_shell", ins * Transform3D(Basis(), Vector3(0.2, -0.33, 0.0002)), "MUSICA LAETITIAE COMES", 0.03, 0.74, Color(0.98, 0.8, 0.38))
	for e: Array in [[Vector2(-0.165, 0.2), 0.35, 1.0], [Vector2(0.45, -0.21), 0.0, 1.0]]:
		_spray(k, ins * Transform3D(Basis(Z, float(e[1])), Vector3((e[0] as Vector2).x, (e[0] as Vector2).y, 0.0002)), e[2])


# A curving stem of leaves with three flowers on it.
static func _spray(k: Dictionary, xf: Transform3D, s: float) -> void:
	var B := "body|g_shell"
	var at := func(u: float) -> Vector2: return Vector2((u - 0.5) * 0.23, 0.028 * sin(u * TAU)) * s
	var pts := []
	for i in 13:
		pts.append(at.call(i / 12.0))
	stroke(k, B, xf, pts, 0.0011, Color(0.3, 0.46, 0.24))
	for i in 9:
		var u := 0.06 + 0.11 * i
		var p: Vector2 = at.call(u)
		var d := Vector2(0.8, 1.0 if i % 2 == 0 else -1.0).normalized()
		leaf(k, B, xf, p, p + d * 0.027 * s, 0.0052 * s, 0.14 * (1.0 if i % 2 == 0 else -1.0), Color(0.27, 0.45, 0.22) if i % 3 else Color(0.42, 0.55, 0.28))
	var cols := [Color(0.93, 0.86, 0.72), Color(0.88, 0.5, 0.5), Color(0.92, 0.72, 0.32)]
	for i in 3:
		flower(k, xf, at.call(0.2 + 0.3 * i) as Vector2, (0.0165 if i == 1 else 0.0125) * s, cols[i], 0.7 * i)


# A lyre in gold leaf, s its half height, between two sprays of laurel.
static func _lyre(k: Dictionary, G: String, xf: Transform3D, s: float) -> void:
	for sx: float in [-1.0, 1.0]:
		var pts := []
		var w := []
		for i in 17:
			var u := i / 16.0
			var x := 0.16 + 0.5 * pow(sin(PI * minf(u * 1.12, 1.0)), 0.8) * (1.0 - 0.45 * u) + 0.2 * smoothstep(0.7, 1.0, u)
			pts.append(Vector2(sx * x, -0.72 + 1.62 * u) * s)
			w.append(s * lerpf(0.085, 0.036, u) * (0.6 + 0.4 * smoothstep(0.0, 0.1, u)))
		stroke(k, G, xf, pts, w, LEAF)
		S.ring(k, G, xf * Vector3(sx * 0.56 * s, 0.9 * s, 0.0), xf.basis.z, [[s * 0.075, 0.0, 1.0], [s * 0.05, s * 0.02, 1.0], [0.0, s * 0.028, 1.0]], 10, LEAF)
		# laurel
		var stem := []
		for i in 11:
			var a := -1.25 + 2.1 * i / 10.0
			stem.append(Vector2(sx * cos(a) * 1.28, sin(a) * 1.12) * s)
		stroke(k, G, xf, stem, s * 0.011, LEAF)
		for i in range(1, 11, 1 if s > 0.2 else 2):
			var p: Vector2 = stem[i]
			var t: Vector2 = ((stem[i] as Vector2) - (stem[i - 1] as Vector2)).normalized()
			for f: float in [-1.0, 1.0]:
				leaf(k, G, xf, p, p + (t + t.orthogonal() * f * 0.75).normalized() * s * 0.34, s * 0.056, 0.1 * f, LEAF)
	stroke(k, G, xf, [Vector2(-0.43, 0.6) * s, Vector2(0.43, 0.6) * s], s * 0.042, LEAF)
	for i in 5:
		var x := (i - 2) * 0.1 * s
		stroke(k, G, xf, [Vector2(x * 0.8, -0.62 * s), Vector2(x, 0.6 * s)], s * 0.0085, LEAF)
	stroke(k, G, xf, [Vector2(-0.3, -0.72) * s, Vector2(-0.14, -0.82) * s, Vector2(0.14, -0.82) * s, Vector2(0.3, -0.72) * s], [s * 0.05, s * 0.1, s * 0.1, s * 0.05], LEAF)
	stroke(k, G, xf, [Vector2(-0.42, -0.98) * s, Vector2(0.42, -0.98) * s], s * 0.05, LEAF)


# Two thin gilt lines round the case, over and under, and a lozenge at the middle of its straight side and its tail.
static func harpsichord_lines(k: Dictionary) -> void:
	var E: GDScript = load("res://scripts/band_early.gd")
	var G := "body|g_brass"
	var a: Array = E._plan(0.0005)
	for y: float in [0.6465, 0.7535]:
		for i in range(1, a.size()):
			var p: Vector2 = a[i]
			var q: Vector2 = a[(i + 1) % a.size()]
			var d := (q - p).normalized()
			var o := Vector3(-d.y, 0, d.x)
			S.bag(k, G).quad(Transform3D(), [Vector3(p.x, y - 0.0016, p.y), o, S._c(LEAF, 1.0), Vector2.ZERO], [Vector3(q.x, y - 0.0016, q.y), o, S._c(LEAF, 1.0), Vector2.ZERO],
					[Vector3(q.x, y + 0.0016, q.y), o, S._c(LEAF, 1.0), Vector2.ZERO], [Vector3(p.x, y + 0.0016, p.y), o, S._c(LEAF, 1.0), Vector2.ZERO], 0.2)
	var spine := Transform3D(Basis(Z, Y, -X), Vector3(-0.4106, 0.7, -0.225))
	acanthus(k, G, spine * Transform3D(Basis(), Vector3(0.027, -0.0344, 0)), 0.055, 1.0, LEAF, 0.35)
	acanthus(k, G, spine * Transform3D(Basis(Z, PI), Vector3(-0.027, -0.0344, 0)), 0.055, -1.0, LEAF, 0.35)
	S.ring(k, G, spine * Vector3.ZERO, spine.basis.z, [[0.0085, 0.0, 1.0], [0.006, 0.0014, 1.0], [0.0, 0.002, 1.0]], 10, LEAF)
	var tail := Transform3D(BEHIND, Vector3(-0.305, 0.7, -0.7206))
	S.ring(k, G, tail * Vector3.ZERO, -Z, [[0.0085, 0.0, 1.0], [0.006, 0.0014, 1.0], [0.0, 0.002, 1.0]], 10, LEAF)
	for sx: float in [-1.0, 1.0]:
		leaf(k, G, tail, Vector2(sx * 0.012, 0), Vector2(sx * 0.062, 0.012), 0.0062, 0.16 * sx, LEAF)
		leaf(k, G, tail, Vector2(sx * 0.012, 0), Vector2(sx * 0.05, -0.016), 0.0052, -0.16 * sx, LEAF)


# ---------------------------------------------------------------- the server rack from behind (178)

const FRAME := Color(0.115, 0.118, 0.128)
const PANEL := Color(0.3, 0.31, 0.335)
const GALV := Color(0.66, 0.68, 0.71)
const WIRES := [Color(0.16, 0.36, 0.74), Color(0.78, 0.62, 0.12), Color(0.66, 0.13, 0.13), Color(0.2, 0.5, 0.25), Color(0.62, 0.63, 0.65), Color(0.44, 0.25, 0.6)]

# keepsake_props.gd's cabinet stands 0.62 by 1.94 by 0.8, its units' backs at z = 0 and the posts at z = -0.38. This is what you see
# from behind: rails with their square holes, the units' own backs (power supplies, fans, sockets, lights), a strip of mains down the
# right, a patch panel, the cables bundled down the left, and the lower half of the door in perforated sheet. units: its table.
static func rack_back(k: Dictionary, size: Vector3, units: Array) -> void:
	var G := "Rack:g_shell"
	var P := "Rack:x_plastic"
	var hw := size.x * 0.5
	var hd := size.z * 0.5
	var lights := k["Lights:led"] as SurfaceTool
	# the mounting rails, a square hole every step, and the ties across to the posts
	for sx: float in [-1.0, 1.0]:
		slab(k, G, Vector3(sx * 0.2475, 1.0, -0.192), Vector3(0.03, 1.72, 0.0022), GALV, 0.33 + S.STEEL)
		slab(k, G, Vector3(sx * 0.2618, 1.0, -0.174), Vector3(0.0022, 1.72, 0.036), GALV, 0.36 + S.STEEL)
		for i in 24:
			S.face(k, G, Vector3(sx * 0.2475, 0.175 + i * 0.0712, -0.1935), 0.0092, 0.0092, Color(0.025, 0.025, 0.03), 0.2, BEHIND)
		for y: float in [0.3, 1.0, 1.7]:
			slab(k, G, Vector3(sx * 0.2755, y, -0.272), Vector3(0.012, 0.03, 0.18), FRAME, 0.4 + S.STEEL)
	# the units' backs
	var y := size.y - 0.08
	var jacks := []
	var inlets := []
	for n in units.size():
		var h: float = units[n][0]
		y -= h + 0.012
		var c := Vector3(0, y + h * 0.5, -0.19)
		on(k, G, Transform3D(BEHIND, Vector3(0, c.y, -0.0105)), SW._rect(0.466, h + 0.0117), [[0.0, 0.0], [0.0, 0.178]], PANEL, {"bev": 0.0006, "seed": 0.12 * n + 0.05 + S.STEEL, "foot": false})
		var at := Transform3D(BEHIND, c + Z * 0.0014)
		match int(units[n][1]):
			1:   # a server: two power supplies, its fans, four network sockets, a tag to pull
				for i in 2:
					_supply(k, at * Transform3D(Basis(), Vector3(-0.187 + 0.068 * i, 0, 0)), Vector2(0.062, h - 0.022), lights, n * 7 + i)
					inlets.append(at * Vector3(-0.187 + 0.068 * i, -h * 0.5 + 0.031, 0.013))
				var fr := minf(h * 0.5 - 0.021, 0.036)
				for i in 2:
					_fan(k, at * Transform3D(Basis(), Vector3(-0.043 + 0.083 * i, 0, 0)), fr)
				for i in 4:
					var p := Vector3(0.118 + 0.0265 * i, h * 0.5 - 0.036, 0)
					_socket(k, at * Transform3D(Basis(), p), lights, n * 11 + i)
					if i % 2 == n % 2:
						jacks.append(at * (p + Vector3(0, -0.001, 0.006)))
				on(k, P, at * Transform3D(Basis(), Vector3(0.127, -h * 0.5 + 0.026, 0.0003)), SW._rect(0.034, 0.0135), [[0.0, 0.0], [0.0, 0.004]], Color(0.09, 0.2, 0.48), {"bev": 0.0006, "al": 0.6})
				S.sticker(k, at * Vector3(0.188, -h * 0.5 + 0.029, 0.0006), 0.052, 0.026, 0.13 * n + 0.05, BEHIND, Color(0.93, 0.93, 0.9), "Rack:g_print")
			2:   # a switch: a fan tray, an inlet, a ground screw
				for i in 2:
					_fan(k, at * Transform3D(Basis(), Vector3(0.085 + 0.076 * i, 0, 0)), 0.0325)
				S.face(k, G, at * Vector3(-0.05, 0, 0.0004), 0.16, h - 0.034, PANEL.darkened(0.12), 0.2 + S.PERFORATED, BEHIND)
				_inlet(k, at * Transform3D(Basis(), Vector3(-0.187, 0, 0)))
				inlets.append(at * Vector3(-0.187, 0, 0.009))
				_head(k, at * Vector3(0.215, -0.02, 0.0), 0.0042, S.BRASS)
				S.sticker(k, at * Vector3(-0.05, -h * 0.5 + 0.0115, 0.0008), 0.09, 0.0115, 0.6 + 0.07 * n, BEHIND, Color(0.93, 0.93, 0.9), "Rack:g_print")
			3:   # the storage shelf: two controllers, each with its fan, a supply at either end
				for i in 2:
					_supply(k, at * Transform3D(Basis(), Vector3(-0.184 + 0.368 * i, 0, 0)), Vector2(0.074, h - 0.03), lights, n * 7 + i)
					inlets.append(at * Vector3(-0.184 + 0.368 * i, -h * 0.5 + 0.035, 0.013))
					var b := at * Transform3D(Basis(), Vector3(0, (i - 0.5) * (h * 0.5 - 0.012), 0))
					on(k, G, b, SW._soft_rect(0.276, h * 0.5 - 0.026, 0.003, 2), [[0.0, 0.0], [0.0, 0.0042]], PANEL.lightened(0.06), {"bev": 0.0006, "seed": 0.3 * i + 0.1 + S.STEEL, "foot": false})
					_fan(k, b * Transform3D(Basis(), Vector3(-0.078, 0, 0.0042)), 0.043)
					S.face(k, G, b * Vector3(0.0, 0, 0.0046), 0.05, h * 0.5 - 0.05, PANEL, 0.2 + S.LOUVRES, BEHIND)
					for j in 3:
						var p := Vector3(0.052 + 0.0265 * j, 0.022, 0.0042)
						_socket(k, b * Transform3D(Basis(), p), lights, n * 11 + i * 3 + j)
						if j == 1:
							jacks.append(b * (p + Vector3(0, -0.001, 0.006)))
					S.pipe(k, "Rack:x_steel", S.bend([b * Vector3(0.056, -0.028, 0.004), b * Vector3(0.058, -0.028, 0.017), b * Vector3(0.118, -0.028, 0.017), b * Vector3(0.12, -0.028, 0.004)], 2), 0.0026, 5, SW.STEEL)
			4:   # the power unit: a breaker, a row of outlets, a warning
				on(k, P, at * Transform3D(Basis(), Vector3(-0.19, 0, 0)), SW._soft_rect(0.036, 0.056, 0.003, 2), [[0.0, 0.0], [0.0, 0.0045]], S.BLACK, {"bev": 0.0006, "al": 0.6})
				on(k, P, at * Transform3D(Basis(X, 0.28), Vector3(-0.19, 0.004, 0.0045)), SW._rect(0.015, 0.024), [[0.0, 0.0], [0.0, 0.006]], Color(0.78, 0.12, 0.08), {"bev": 0.0008, "al": 0.5})
				for i in 6:
					_inlet(k, at * Transform3D(Basis(), Vector3(-0.13 + 0.044 * i, 0.016, 0)))
				S.sticker(k, at * Vector3(-0.045, -0.0335, 0.0008), 0.15, 0.024, 0.41, BEHIND, Color(0.95, 0.77, 0.12), "Rack:g_print")
				S.face(k, G, at * Vector3(0.178, 0, 0.0004), 0.072, h - 0.05, PANEL, 0.2 + S.LOUVRES, BEHIND)
				var mains := at * Vector3(0.09, 0.016, 0.009)
				S.pipe(k, P, S.bend([mains, mains + Vector3(0, -0.006, -0.026), Vector3(-0.19, 0.42, -0.235), Vector3(-0.222, 0.24, -0.245), Vector3(-0.2, 0.112, -0.25)], 3), 0.0068, 6, S.BLACK)
	_rack_power(k, inlets, lights)
	_rack_cables(k, jacks)
	_rack_door(k, hw, hd)
	# the side panels: a pressed field of louvres, two quarter-turn catches
	for sx: float in [-1.0, 1.0]:
		var side := Transform3D(Basis(Z * -sx, Y, X * sx), Vector3(sx * (hw + 0.0003), 0.0, 0.0))
		for y2: float in [0.52, 1.43]:
			on(k, G, side * Transform3D(Basis(), Vector3(0, y2, -0.0012)), SW._soft_rect(0.6, 0.8, 0.012, 1), [[0.0, 0.0], [0.004, 0.0024]], FRAME.lightened(0.02), {"bev": 0.0005, "seed": 0.52 + S.STEEL, "foot": false})
		S.face(k, G, side * Vector3(0, 1.62, 0.0002), 0.4, 0.17, FRAME, 0.4 + S.LOUVRES, side.basis)
		for x: float in [-0.255, 0.255]:
			S.ring(k, "Rack:x_steel", side * Vector3(x, 1.755, -0.0003), side.basis.z, [[0.0105, 0.0, 0.3], [0.0095, 0.0014, 0.1], [0.0, 0.0018, 0.2]], 10, SW.STEEL)
			S.face(k, P, side * Vector3(x, 1.755, 0.0018), 0.0125, 0.0022, Color(0.03, 0.03, 0.03), 0.2, side.basis)
	# on the roof a fan guard over a dark well
	_fan(k, Transform3D(Basis(X, -Z, Y), Vector3(0.0, size.y + 0.0002, 0.08)), 0.095)


# A screw's head on a face looking backward: a low dome with a slot.
static func _head(k: Dictionary, at: Vector3, r: float, col: Color) -> void:
	S.ring(k, "Rack:x_steel", at, -Z, [[r, 0.0, 0.3], [r * 0.7, r * 0.36, 0.1], [0.0, r * 0.42, 0.1]], 8, col)
	S.face(k, "Rack:x_plastic", at - Z * r * 0.45, r * 1.3, r * 0.24, Color(0.03, 0.03, 0.03), 0.2, Basis(Z, at.x * 40.0 + at.y * 9.0) * BEHIND)


# A light on a face looking backward: drawn as keepsake_props.gd draws its own (alpha: when it blinks).
static func _blink(st: SurfaceTool, at: Vector3, col: Color, seed: int) -> void:
	FK.CP._quad(st, at + Vector3(-0.0042, -0.0032, 0), at + Vector3(0.0042, -0.0032, 0), at + Vector3(0.0042, 0.0032, 0), at + Vector3(-0.0042, 0.0032, 0), Color(col.r, col.g, col.b, fmod(seed * 0.0731, 1.0)), -Z)


# A fan behind its wire guard: a dark well, the blades and hub in it, three rings and four spokes of chromed wire.
static func _fan(k: Dictionary, xf: Transform3D, r: float) -> void:
	var b := S.bag(k, "Rack:x_plastic")
	var z := xf.basis.z
	var at := func(a: float, f: float, up: float) -> Vector3: return xf * Vector3(cos(a) * r * f, sin(a) * r * f, up)
	var disc := func(f: float, up: float, n: int, col: Color) -> void:
		for i in n:
			b.tri(Transform3D(), [at.call(0.0, 0.0, up), z, S._c(col, 0.8), Vector2.ZERO], [at.call(TAU * i / n, f, up), z, S._c(col, 0.8), Vector2.ZERO], [at.call(TAU * (i + 1) / n, f, up), z, S._c(col, 0.8), Vector2.ZERO], 0.3)
	disc.call(1.0, 0.0003, 12 if r > 0.034 else 9, Color(0.022, 0.023, 0.027))
	for i in 6:
		var a := TAU * i / 6.0
		var q := []
		for e: Array in [[a, 0.28, 0.0], [a - 0.18, 0.9, 0.35], [a + 0.56, 0.9, -0.35], [a + 0.66, 0.28, 0.0]]:   # (a blade, turned to the light by its normals)
			q.append([at.call(e[0], e[1], 0.0009), (z + (xf.basis.x * -sin(a) + xf.basis.y * cos(a)) * float(e[2])).normalized(), S._c(Color(0.12, 0.123, 0.137), 0.7), Vector2.ZERO])
		b.quad(Transform3D(), q[0], q[1], q[2], q[3], 0.3)
	disc.call(0.33, 0.0016, 6, Color(0.15, 0.153, 0.165))
	# the guard: rings and two crossed wires, each a strip whose normals roll over it as a round wire's do
	var w := S.bag(k, "Rack:x_steel")
	var half := maxf(0.034, 0.001 / r)
	var n := 18 if r > 0.05 else 12
	for f: float in ([0.97, 0.72, 0.47] if r > 0.05 else ([0.96, 0.6] if r > 0.026 else [0.8])):
		for i in n:
			var q := []
			for e: Array in [[i, -half], [i, half], [i + 1, half], [i + 1, -half]]:
				var a := TAU * float(e[0]) / n
				q.append([at.call(a, f + float(e[1]), 0.0052), (z + (xf.basis.x * cos(a) + xf.basis.y * sin(a)) * signf(e[1]) * 0.9).normalized(), PIN, Vector2.ZERO])
			w.quad(Transform3D(), q[0], q[1], q[2], q[3], 0.2)
	for a: float in [PI * 0.25, PI * 0.75]:
		var side := Vector3(-sin(a), cos(a), 0) * r * half
		var end := Vector3(cos(a), sin(a), 0) * r * 1.06
		var q := []
		for e: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
			q.append([xf * (end * float(e[0]) + side * float(e[1]) + Z * 0.0058), (z + xf.basis * side.normalized() * float(e[1]) * 0.9).normalized(), PIN, Vector2.ZERO])
		w.quad(Transform3D(), q[0], q[1], q[2], q[3], 0.2)


# A mains inlet with its lip and dark inside.
static func _inlet(k: Dictionary, xf: Transform3D) -> void:
	on(k, "Rack:x_plastic", xf, SW._soft_rect(0.031, 0.025, 0.003, 1), [[0.0, 0.0], [0.0, 0.0032]], S.BLACK.lightened(0.05), {"bev": 0.0004, "al": 0.6, "foot": false})
	S.face(k, "Rack:x_plastic", xf * Vector3(0, 0, 0.0034), 0.024, 0.0175, Color(0.012, 0.012, 0.014), 0.2, xf.basis)


# A power supply in its bay: a fan, an inlet, a light, a looped handle and the green lever that lets it out.
static func _supply(k: Dictionary, xf: Transform3D, s: Vector2, lights: SurfaceTool, seed: int) -> void:
	on(k, "Rack:g_shell", xf, SW._rect(s.x, s.y), [[0.0, 0.0], [0.0, 0.0052]], GALV.darkened(0.28), {"bev": 0.0006, "seed": 0.17 + 0.01 * (seed % 9) + S.STEEL, "foot": false})
	var top := xf * Transform3D(Basis(), Vector3(0, 0, 0.0052))
	var r := minf(s.x * 0.5 - 0.007, (s.y - 0.044) * 0.5)
	if r > 0.014:
		_fan(k, top * Transform3D(Basis(), Vector3(-0.002, s.y * 0.5 - r - 0.006, 0)), r)
	_inlet(k, top * Transform3D(Basis(), Vector3(-0.006, -s.y * 0.5 + 0.02, 0)))
	on(k, "Rack:x_plastic", top * Transform3D(Basis(), Vector3(s.x * 0.5 - 0.0068, -s.y * 0.5 + 0.02, 0)), SW._rect(0.0075, 0.024), [[0.0, 0.0], [0.0, 0.0052]], Color(0.12, 0.55, 0.32), {"bev": 0.0006, "al": 0.5, "foot": false})
	_blink(lights, top * Vector3(s.x * 0.5 - 0.0068, -s.y * 0.5 + 0.0385, 0.0008), Color(0.3, 1.0, 0.45), 40 + seed)


# A network socket: a bright shell, dark inside, a light in its corner.
static func _socket(k: Dictionary, xf: Transform3D, lights: SurfaceTool, seed: int) -> void:
	on(k, "Rack:x_steel", xf, SW._rect(0.0205, 0.0185), [[0.0, 0.0], [0.0, 0.0024]], SW.STEEL, {"bev": 0.0004, "al": 0.2, "foot": false})
	S.face(k, "Rack:x_plastic", xf * Vector3(0, -0.0008, 0.0026), 0.0142, 0.0118, Color(0.02, 0.02, 0.024), 0.2, xf.basis)
	_blink(lights, xf * Vector3(0.006, 0.0132, 0.0006), Color(1.0, 0.7, 0.2) if seed % 3 == 0 else Color(0.3, 1.0, 0.45), 90 + seed)


# The strip of mains down the right: outlets, a breaker at its head, and a lead from every supply plugged into it.
static func _rack_power(k: Dictionary, inlets: Array, lights: SurfaceTool) -> void:
	var P := "Rack:x_plastic"
	var c := Vector3(-0.268, 1.02, -0.305)   # (as you stand behind it, the right)
	var face := BEHIND
	S.box(k, "Rack:g_shell", c, Vector3(0.05, 1.5, 0.042), 0.003, Color(0.09, 0.092, 0.1), 0.71 + S.STEEL)
	var f := Transform3D(face, c + Vector3(0, 0, -0.0212))
	for i in 14:
		var y := 0.6 - 0.095 * i
		on(k, P, f * Transform3D(Basis(), Vector3(0, y, 0)), SW._rect(0.034, 0.029), [[0.0, 0.0], [0.0, 0.0018]], S.BLACK.lightened(0.05), {"bev": 0.0004, "al": 0.6, "foot": false})
		S.face(k, P, f * Vector3(0, y, 0.002), 0.024, 0.0185, Color(0.015, 0.015, 0.018), 0.2, face)
	on(k, P, f * Transform3D(Basis(), Vector3(0, 0.698, 0)), SW._soft_rect(0.032, 0.05, 0.003, 2), [[0.0, 0.0], [0.0, 0.003]], S.BLACK.lightened(0.08), {"bev": 0.0005, "al": 0.6, "foot": false})
	on(k, P, f * Transform3D(Basis(X, 0.3), Vector3(0, 0.698, 0.003)), SW._rect(0.013, 0.02), [[0.0, 0.0], [0.0, 0.005]], Color(0.75, 0.1, 0.07), {"bev": 0.0006, "al": 0.5, "foot": false})
	_blink(lights, f * Vector3(0, 0.658, 0.0006), Color(1.0, 0.25, 0.2), 7)
	# the leads: out of a supply, a slack loop across, into the nearest outlet
	var used := {}
	for i in inlets.size():
		var a: Vector3 = inlets[i]
		var best := -1
		for j in 14:
			if used.has(j):
				continue
			if best < 0 or absf(c.y + 0.6 - 0.095 * j - (a.y - 0.02)) < absf(c.y + 0.6 - 0.095 * best - (a.y - 0.02)):
				best = j
		used[best] = true
		var b: Vector3 = f * Vector3(0, 0.6 - 0.095 * best, 0.0)
		for e: Array in [[a, 0.0], [b, 0.0]]:   # (a plug at each end)
			var p: Vector3 = e[0]
			on(k, P, Transform3D(BEHIND, p), SW._rect(0.023, 0.018), [[0.0, -0.003], [0.0, 0.019]], S.BLACK, {"bev": 0.0008, "al": 0.6, "foot": false})
		var dip := minf(a.y, b.y) - 0.022 - 0.012 * (i % 3)
		var x := lerpf(a.x, b.x, 0.5)
		S.pipe(k, P, S.bend([a + Vector3(0, 0, -0.018), a + Vector3(-0.004, -0.007, -0.036), Vector3(x, dip, -0.3 - 0.008 * (i % 2)), Vector3(lerpf(x, b.x, 0.8), dip + 0.006, -0.35), b + Vector3(0, 0, -0.018)], 2), 0.0038, 3, S.BLACK if i % 4 else Color(0.36, 0.37, 0.4))


# The network's cables: from the units' sockets to the bundle down the left, tied every hand's breadth, and up into the patch panel.
static func _rack_cables(k: Dictionary, jacks: Array) -> void:
	var P := "Rack:x_plastic"
	var panel := Transform3D(BEHIND, Vector3(0.0, 1.803, -0.3005))
	on(k, "Rack:g_shell", panel, SW._soft_rect(0.53, 0.062, 0.002, 2), [[0.0, 0.0], [0.0, 0.0024]], PANEL.darkened(0.25), {"bev": 0.0005, "seed": 0.66 + S.STEEL})
	for sx: float in [-1.0, 1.0]:
		_head(k, panel * Vector3(sx * 0.254, 0.018, 0.0022), 0.0045, SW.STEEL)
	S.sticker(k, panel * Vector3(0, 0.0245, 0.0027), 0.42, 0.0095, 0.36, BEHIND, Color(0.93, 0.93, 0.9), "Rack:g_print")
	var trunk := Vector3(0.262, 0.0, -0.318)   # (the bundle's middle)
	var slot := func(i: int, y: float) -> Vector3:   # (where cable i lies in the bundle at height y)
		var a := i * 2.4 + 0.25 * sin(y * 7.0 + i)
		var r := 0.0062 * sqrt(i + 0.35)
		return Vector3(trunk.x + cos(a) * r, y, trunk.z + sin(a) * r)
	var n := 8
	for i in n:
		var px := 0.205 - 0.054 * i
		var a: Vector3 = panel * Vector3(px, -0.004, 0.0024)
		on(k, P, Transform3D(BEHIND, a), SW._rect(0.0172, 0.0195), [[0.0, 0.0], [0.0, 0.0012]], S.BLACK.lightened(0.06), {"bev": 0.0003, "al": 0.7, "foot": false})
		var col: Color = WIRES[[0, 0, 1, 4, 2, 0, 3, 5, 0][i]]
		on(k, P, Transform3D(BEHIND, a + Vector3(0, 0, -0.0012)), SW._rect(0.0115, 0.0092), [[0.0, 0.0], [0.0, 0.014]], col.darkened(0.15), {"bev": 0.0005, "al": 0.6, "foot": false})
		# down and across into the bundle, down it, and out again to a socket (or on through the floor)
		var way := S.bend([a + Vector3(0, 0, -0.016), a + Vector3(0.004, -0.008, -0.034), Vector3(lerpf(a.x, trunk.x, 0.45), 1.752 - 0.0036 * i, -0.342), Vector3(lerpf(a.x, trunk.x, 0.85), 1.735 - 0.005 * i, -0.335)], 2)
		var goal = jacks[i] if i < jacks.size() else null
		var low := (goal as Vector3).y + 0.05 if goal != null else 0.16
		var top := 1.66
		var steps := maxi(1, int((top - low) / 0.3))
		if top > low + 0.02:
			for j in steps + 1:
				way.append(slot.call(i, lerpf(top, low, float(j) / steps)))
		if goal != null:
			var g: Vector3 = goal
			way.append_array([Vector3(lerpf(trunk.x, g.x, 0.12), g.y + 0.016, -0.3), Vector3(lerpf(trunk.x, g.x, 0.45), g.y + 0.001, -0.284), g + Vector3(0.008, -0.004, -0.036), g + Vector3(0, 0, -0.015)])
			on(k, P, Transform3D(BEHIND, g + Vector3(0, 0, 0.002)), SW._rect(0.0115, 0.0092), [[0.0, 0.0], [0.0, 0.015]], col.darkened(0.15), {"bev": 0.0005, "al": 0.6, "foot": false})
		else:
			way.append_array([slot.call(i, 0.12)])
		S.pipe(k, P, way, 0.0034, 3, col)
	for y: float in [1.58, 1.2, 0.82, 0.42]:   # (hook-and-loop ties)
		S.ring(k, P, Vector3(trunk.x, y, trunk.z), Y, [[0.0215, 0.0, 0.8], [0.0232, 0.001, 0.8], [0.0232, 0.014, 0.8], [0.0215, 0.015, 0.8]], 8, Color(0.13, 0.13, 0.14), 0.2, false, 1.0)
	for y: float in [1.48, 0.75]:   # (and the rings they hang in)
		S.pipe(k, "Rack:x_steel", S.bend([Vector3(0.295, y, -0.34), Vector3(0.262, y, -0.349), Vector3(0.231, y, -0.338), Vector3(0.228, y, -0.302), Vector3(0.262, y, -0.288), Vector3(0.295, y, -0.296)], 2), 0.0022, 3, PIN)


# The door: its hinges and catch on the posts, a brush for the cables along the top, and below the lower leaf of perforated steel.
static func _rack_door(k: Dictionary, hw: float, hd: float) -> void:
	var G := "Rack:g_shell"
	var z := -hd + 0.0215
	var door := Transform3D(BEHIND, Vector3(0, 0.372, z))
	var w := hw * 2.0 - 0.112
	var h := 0.5
	# a frame of folded steel round the sheet
	for e: Array in [[Vector3(-w * 0.5 + 0.014, 0, 0.0), Vector3(0.028, h, 0.018)], [Vector3(w * 0.5 - 0.014, 0, 0.0), Vector3(0.028, h, 0.018)], [Vector3(0, h * 0.5 - 0.014, 0.0), Vector3(w - 0.056, 0.0278, 0.0172)], [Vector3(0, -h * 0.5 + 0.014, 0.0), Vector3(w - 0.056, 0.0278, 0.0172)]]:
		var fs: Vector3 = e[1]
		on(k, G, door * Transform3D(Basis(), (e[0] as Vector3) - Z * fs.z * 0.5), SW._rect(fs.x, fs.y), [[0.0, 0.0], [0.0, fs.z]], FRAME.lightened(0.045), {"bev": 0.0006, "seed": 0.24 + S.STEEL})
	S.face(k, G, door * Vector3(0, 0, 0.0022), w - 0.055, h - 0.054, FRAME.lightened(0.1), 0.24 + S.PERFORATED, BEHIND)
	S.face(k, G, door * Vector3(0, 0, -0.0012), w - 0.055, h - 0.054, FRAME, 0.24 + S.PERFORATED, Basis())
	for sy: float in [-1.0, 1.0]:   # lift-off hinges at one side
		var c := door * Vector3(-w * 0.5 - 0.003, sy * 0.19, 0.006)
		S.pipe(k, "Rack:x_steel", [c - Y * 0.026, c + Y * 0.026], 0.0058, 8, SW.STEEL, [1, 1])
	# the catch: a swinging handle in its dish, a keyhole under it
	var q := door * Transform3D(Basis(), Vector3(w * 0.5 - 0.0145, 0.12, 0.009))
	on(k, "Rack:x_plastic", q, SW._soft_rect(0.024, 0.11, 0.01, 2), [[0.0, 0.0], [0.0024, 0.0034]], S.BLACK, {"bev": 0.0006, "al": 0.6, "foot": false})
	on(k, "Rack:x_steel", q * Transform3D(Basis(), Vector3(0, 0.012, 0.0014)), SW._soft_rect(0.0125, 0.07, 0.006, 2), [[0.0, 0.0], [0.0016, 0.0066]], SW.STEEL, {"bev": 0.0006, "al": 0.15, "foot": false})
	S.ring(k, "Rack:x_steel", q * Vector3(0, -0.038, 0.0012), -Z, [[0.0058, 0.0, 0.3], [0.0052, 0.002, 0.1], [0.0, 0.0022, 0.3]], 12, SW.STEEL)
	S.face(k, "Rack:x_plastic", q * Vector3(0, -0.038, 0.0036), 0.0016, 0.0062, Color(0.02, 0.02, 0.02), 0.2, BEHIND)
	# along the top a slot for the cables, closed with a brush
	slab(k, G, Vector3(0, 1.8665, -hd + 0.024), Vector3(w, 0.014, 0.022), FRAME.lightened(0.04), 0.8 + S.STEEL)
	slab(k, "Rack:x_plastic", Vector3(0, 1.8495, -hd + 0.024), Vector3(w - 0.01, 0.021, 0.009), Color(0.03, 0.03, 0.033), 0.1, Basis(), 0.9)
	# a plate on the crosspiece above the leaf, and the earth lead: green and yellow, from post to door
	S.box(k, G, Vector3(0, 0.645, z), Vector3(w, 0.03, 0.02), 0.002, FRAME.lightened(0.02), 0.9 + S.STEEL)
	S.sticker(k, Vector3(-0.07, 0.645, z - 0.0106), 0.12, 0.021, 0.88, BEHIND, Color(0.93, 0.93, 0.9), "Rack:g_print")
	S.sticker(k, Vector3(0.1, 0.645, z - 0.0106), 0.05, 0.021, 0.23, BEHIND, Color(0.95, 0.77, 0.12), "Rack:g_print")
	var lead := S.bend([Vector3(hw - 0.056, 0.655, -hd + 0.044), Vector3(hw - 0.066, 0.63, -hd + 0.054), Vector3(hw - 0.072, 0.6, -hd + 0.05), Vector3(hw - 0.066, 0.585, -hd + 0.036)], 2)
	S.pipe(k, "Rack:x_plastic", lead, 0.0038, 6, Color(0.35, 0.58, 0.16), [2, 2])


# ---------------------------------------------------------------- the printer (184)

const SHELL := Color(0.9, 0.885, 0.845)
const SHELL_D := Color(0.8, 0.79, 0.755)
const GAP := Color(0.1, 0.1, 0.105)
const TRAY := Color(0.21, 0.215, 0.235)

# "HP": printer_prop.gd keeps its page, its light and its letters; this is the machine round them, 0.5 by 0.415 by 0.47: a paper
# drawer, the body with its front door, the raised back the page comes out of; and behind it another door, a grille, the sockets with
# their leads, the plate that says what it is, and screws.
static func printer(k: Dictionary, letters: Callable) -> void:
	var G := "Body:g_shell"
	var T := "Trim:x_plastic"
	var St := {"x_steel": S.bag(k, "Metal:x_steel"), "x_plastic": S.bag(k, T)}
	var pl := S.bag(k, G)
	var shell := func(c: Vector3, w: float, d: float, r: float, prof: Array, col: Color, seed: float) -> void:
		SW._cast(pl, Transform3D(Basis(), c), SW._soft_rect(w, d, r, 5), prof, col, {"bev": 0.0016, "fade": 0.012, "seed": seed})
	for sx: float in [-0.2, 0.2]:
		for sz: float in [-0.17, 0.18]:
			S.ring(k, T, Vector3(sx, 0, sz), Y, [[0.0, 0.0, 0.7], [0.02, 0.0, 0.7], [0.0225, 0.002, 0.7], [0.0225, 0.011, 0.7]], 14, S.BLACK)
	# the paper drawer's housing; the body; the raised back. A dark gap between each and the next
	shell.call(Vector3(0, 0.009, -0.004), 0.5, 0.428, 0.02, [[0.004, 0.0], [0.0, 0.004], [0.0, 0.084], [0.0035, 0.0875]], SHELL_D, 0.13)
	SW._cast(S.bag(k, T), SW._at(0, 0.0955, -0.004), SW._soft_rect(0.486, 0.414, 0.016, 4), [[0.0, 0.0], [0.0, 0.0125]], GAP, {"bev": 0.0, "al": 0.9, "cap": false})
	shell.call(Vector3(0, 0.1035, -0.004), 0.5, 0.428, 0.026, [[0.0035, 0.0], [0.0, 0.0035], [0.0, 0.208], [0.0035, 0.2185], [0.0115, 0.2262], [0.024, 0.229]], SHELL, 0.27)
	SW._cast(S.bag(k, T), SW._at(0, 0.325, -0.122), SW._soft_rect(0.478, 0.182, 0.016, 4), [[0.0, 0.0], [0.0, 0.014]], GAP, {"bev": 0.0, "al": 0.9, "cap": false})
	shell.call(Vector3(0, 0.3355, -0.125), 0.5, 0.21, 0.026, [[0.0035, 0.0], [0.0, 0.0035], [0.0, 0.055], [0.0035, 0.067], [0.0125, 0.0762], [0.027, 0.0795]], SHELL, 0.41)
	# the drawer's front: a scooped pull, a window on how much paper is left, a printed size
	var fr := Transform3D(Basis(), Vector3(0, 0.0535, 0.2098))
	on(k, T, fr, SW._soft_rect(0.462, 0.0805, 0.009, 3), [[0.0, 0.0], [0.0, 0.0012]], GAP, {"bev": 0.0, "al": 0.9, "foot": false})
	on(k, G, fr * Transform3D(Basis(), Vector3(0, 0, 0.0008)), SW._soft_rect(0.455, 0.0735, 0.007, 4), [[0.0, 0.0], [0.0, 0.0215], [0.002, 0.0245]], SHELL_D.lightened(0.12), {"bev": 0.0014, "fade": 0.01, "seed": 0.55, "foot": false})
	_scoop(k, fr * Transform3D(Basis(), Vector3(0, 0.0165, 0.0253)), 0.16, 0.021)
	on(k, T, fr * Transform3D(Basis(), Vector3(-0.17, -0.008, 0.0253)), SW._soft_rect(0.05, 0.0165, 0.003, 2), [[0.0, 0.0], [0.0, 0.0011], [0.0016, 0.0011], [0.0021, 0.0002]], TRAY, {"bev": 0.0003, "al": 0.6, "foot": false})
	S.face(k, G, fr * Vector3(-0.1805, -0.008, 0.0259), 0.021, 0.0112, Color(0.97, 0.965, 0.94), 0.2)
	for i in 3:
		S.face(k, T, fr * Vector3(-0.182 + 0.0125 * i, -0.0195, 0.0255), 0.0011, 0.0035, Color(0.35, 0.36, 0.39), 0.2)
	S.words(k, G, fr * Transform3D(Basis(), Vector3(0.166, -0.0085, 0.0255)), "LETTER  8.5 x 11", 0.0066, 0.075, Color(0.36, 0.37, 0.4))
	# the front door over its gap, its pull, the letters
	var dr := Transform3D(Basis(), Vector3(0, 0.2135, 0.2098))
	on(k, T, dr, SW._soft_rect(0.443, 0.1955, 0.012, 4), [[0.0, 0.0], [0.0, 0.0011]], GAP, {"bev": 0.0, "al": 0.9, "foot": false})
	on(k, G, dr * Transform3D(Basis(), Vector3(0, 0, 0.0004)), SW._soft_rect(0.4365, 0.189, 0.009, 4), [[0.0, 0.0], [0.0, 0.0022], [0.0016, 0.0036]], SHELL.lightened(0.04), {"bev": 0.0008, "fade": 0.012, "seed": 0.33, "foot": false})
	_scoop(k, dr * Transform3D(Basis(), Vector3(0, 0.0805, 0.004)), 0.135, 0.0165)
	letters.call(0.2136)
	S.words(k, G, dr * Transform3D(Basis(), Vector3(-0.128, -0.0285, 0.0042)), "LASER 2004", 0.0088, 0.11, Color(0.42, 0.43, 0.46))
	# the power button in its ring, with its mark
	var pw := dr * Transform3D(Basis(), Vector3(0.175, -0.0435, 0.0038))
	S.ring(k, T, pw * Vector3.ZERO, Z, [[0.0205, 0.0, 0.6], [0.0205, 0.0016, 0.5], [0.0186, 0.003, 0.5], [0.0172, 0.0028, 0.6], [0.0168, 0.0008, 0.9], [0.0156, 0.0008, 0.9], [0.0152, 0.0036, 0.5], [0.0142, 0.0052, 0.4], [0.0, 0.0044, 0.5]], 22, TRAY)
	stroke(k, G, pw * Transform3D(Basis(), Vector3(0, 0, 0.0056)), SW._arc2(Vector2.ZERO, 0.0062, PI * 0.5 + 0.55, PI * 2.5 - 0.55, 12), 0.0008, Color(0.86, 0.87, 0.88))
	stroke(k, G, pw * Transform3D(Basis(), Vector3(0, 0, 0.0056)), [Vector2(0, 0.0025), Vector2(0, 0.0078)], 0.0008, Color(0.86, 0.87, 0.88))
	# the sides: louvres in a pressed frame, a grip to lift it by, two screws
	for sx: float in [-1.0, 1.0]:
		var sd := Transform3D(Basis(Z * -sx, Y, X * sx), Vector3(sx * 0.25, 0.0, -0.004))
		on(k, G, sd * Transform3D(Basis(), Vector3(sx * 0.055, 0.2185, -0.0004)), SW._soft_rect(0.176, 0.122, 0.007, 3), [[0.0, 0.0], [0.0, 0.0022], [0.005, 0.0022], [0.0062, 0.0008]], SHELL, {"bev": 0.0006, "seed": 0.62, "foot": false, "cap": false})
		S.face(k, T, sd * Vector3(sx * 0.055, 0.2185, 0.0002), 0.165, 0.111, GAP, 0.2, sd.basis)
		for i in 9:   # (the louvres: real blades, leaning)
			on(k, G, sd * Transform3D(Basis(X, -0.5), Vector3(sx * 0.055, 0.1695 + i * 0.01225, 0.0)), SW._rect(0.1645, 0.0072), [[0.0, 0.0], [0.0, 0.0014]], SHELL_D, {"bev": 0.0003, "seed": 0.6, "foot": false})
		_scoop(k, sd * Transform3D(Basis(), Vector3(sx * -0.105, 0.2705, 0.0003)), 0.092, 0.022)
		S.screw(St, sd * Vector3(sx * -0.152, 0.125, -0.0006), sd.basis.z, 0.0038, 0.7 + sx)
		S.screw(St, sd * Vector3(sx * 0.158, 0.125, -0.0006), sd.basis.z, 0.0038, 1.9 + sx)
	# where the page comes out: a dark mouth with its rollers, a lip over it
	S.box(k, T, Vector3(-0.05, 0.3535, -0.0215), Vector3(0.272, 0.0175, 0.008), 0.001, GAP, 0.1, Basis(), 0.9)
	for i in 4:
		S.ring(k, T, Vector3(-0.15 + 0.06 * i, 0.3565, -0.0175), X, [[0.0, 0.0, 0.6], [0.0042, 0.0, 0.6], [0.0042, 0.018, 0.6], [0.0, 0.018, 0.6]], 10, Color(0.72, 0.72, 0.72))
	S.box(k, G, Vector3(-0.05, 0.3655, -0.0165), Vector3(0.292, 0.006, 0.0125), 0.0018, SHELL_D, 0.3)
	# the output tray: a shallow dish of dark plastic with ribs down it, and the stop that keeps the page in
	SW._cast(S.bag(k, T), SW._at(-0.05, 0.3285, 0.0885), SW._soft_rect(0.318, 0.212, 0.01, 4), [[0.0, 0.0], [0.0, 0.0072], [0.0026, 0.0088], [0.0052, 0.0088], [0.0066, 0.0068]], TRAY, {"bev": 0.0005, "al": 0.6, "foot": false})
	for i in 5:
		S.box(k, T, Vector3(-0.05 + (i - 2) * 0.05, 0.3358, 0.0885), Vector3(0.0035, 0.003, 0.19), 0.0008, TRAY.lightened(0.05), 0.1, Basis(), 0.6)
	on(k, T, Transform3D(Basis(X, -0.35), Vector3(-0.05, 0.3485, 0.1905)), SW._soft_rect(0.112, 0.028, 0.006, 3), [[0.0, 0.0], [0.0, 0.0032]], TRAY.lightened(0.03), {"bev": 0.0007, "al": 0.6})
	_printer_panel(k)
	_printer_back(k, St)


# A finger hold sunk in a face: a lip round a dark well, lit along its lower edge.
static func _scoop(k: Dictionary, xf: Transform3D, w: float, h: float) -> void:
	on(k, "Trim:x_plastic", xf, SW._soft_rect(w - 0.002, h - 0.002, h * 0.42, 3), [[0.0, -0.0006], [0.0, 0.0004]], Color(0.05, 0.05, 0.055), {"bev": 0.0, "al": 0.9, "foot": false})
	on(k, "Body:g_shell", xf, SW._soft_rect(w, h, h * 0.44, 3), [[0.0, -0.0004], [0.0007, 0.0015], [0.0022, 0.0015], [0.0034, 0.0005]], SHELL, {"bev": 0.0003, "seed": 0.2, "foot": false, "cap": false})
	S.face(k, "Body:g_shell", xf * Vector3(0, -h * 0.27, 0.0007), w - h, h * 0.16, SHELL_D.darkened(0.42), 0.2, xf.basis)


# The control panel, tilted toward whoever stands in front: a glass with two lines on it, three buttons with their names, a light.
static func _printer_panel(k: Dictionary) -> void:
	var T := "Trim:x_plastic"
	var pan := Transform3D(Basis(X, 0.18), Vector3(0.18, 0.335, 0.095))
	SW._cast(S.bag(k, T), pan * Transform3D(Basis(), Vector3(0, -0.03, 0)), SW._soft_rect(0.11, 0.2, 0.012, 4), [[0.0, 0.0], [0.0, 0.0555], [0.0014, 0.0588], [0.0045, 0.06]], TRAY, {"bev": 0.0006, "al": 0.6})
	var top := pan * Transform3D(Basis(X, -PI * 0.5), Vector3(0, 0.03, 0))   # (x along it, y away from you, z up)
	on(k, T, top * Transform3D(Basis(), Vector3(0, 0.045, 0)), SW._soft_rect(0.088, 0.063, 0.005, 3), [[0.0, 0.0], [0.0, 0.0013], [0.0042, 0.0013], [0.0052, 0.0004]], S.BLACK, {"bev": 0.0004, "al": 0.5, "foot": false, "cap": false})
	on(k, "Screen:screen", top * Transform3D(Basis(), Vector3(0, 0.045, 0.0)), SW._rect(0.0785, 0.0535), [[0.0, 0.0], [0.0, 0.0008]], Color(0.56, 0.84, 0.72), {"bev": 0.0, "al": 1.0, "foot": false})
	var ink := Color(0.14, 0.28, 0.24)
	S.words(k, "Screen:screen", top * Transform3D(Basis(), Vector3(-0.0105, 0.057, 0.001)), "READY", 0.0125, 0.05, ink)
	S.words(k, "Screen:screen", top * Transform3D(Basis(), Vector3(0.0, 0.036, 0.001)), "TRAY 1  LETTER", 0.0062, 0.066, ink)
	stroke(k, "Screen:screen", top * Transform3D(Basis(), Vector3(0, 0, 0.001)), [Vector2(-0.034, 0.0455), Vector2(0.034, 0.0455)], 0.0005, ink)
	for i in 3:   # (toner left)
		stroke(k, "Screen:screen", top * Transform3D(Basis(), Vector3(0, 0, 0.001)), [Vector2(0.024 + i * 0.0045, 0.053), Vector2(0.024 + i * 0.0045, 0.0615)], 0.0015, ink)
	for b: Array in [[-0.028, Color(0.16, 0.62, 0.3), "GO"], [0.0, SHELL, "MENU"], [0.028, Color(0.76, 0.15, 0.12), "STOP"]]:
		var c := top * Vector3(b[0], -0.0265, 0.0)
		S.ring(k, T, c, top.basis.z, [[0.0118, 0.0, 0.6], [0.0114, 0.0012, 0.5], [0.0102, 0.0012, 0.6], [0.0098, 0.0002, 0.9]], 16, S.BLACK)
		S.ring(k, T, c, top.basis.z, [[0.0092, 0.0, 0.8], [0.0092, 0.0038, 0.5], [0.0078, 0.0058, 0.4], [0.0, 0.0052, 0.4]], 16, b[1])
		S.words(k, "Body:g_shell", top * Transform3D(Basis(), Vector3(b[0], -0.0455, 0.0004)), b[2], 0.0048, 0.025, Color(0.84, 0.85, 0.86))
	S.ring(k, T, top * Vector3(0, -0.072, 0.0), top.basis.z, [[0.0082, 0.0, 0.6], [0.0078, 0.0012, 0.5], [0.0062, 0.0012, 0.6]], 12, S.BLACK)


# What it shows the wall: the back door over the rollers, a grille, the sockets and their leads, the plate, screws.
static func _printer_back(k: Dictionary, St: Dictionary) -> void:
	var G := "Body:g_shell"
	var T := "Trim:x_plastic"
	var b := Transform3D(BEHIND, Vector3(0, 0, -0.218))
	# the door where a jam is pulled out: its gap, its two hinges, a green lever to it
	on(k, T, b * Transform3D(Basis(), Vector3(0.082, 0.232, -0.0002)), SW._soft_rect(0.286, 0.146, 0.01, 3), [[0.0, 0.0], [0.0, 0.0012]], GAP, {"bev": 0.0, "al": 0.9, "foot": false})
	on(k, G, b * Transform3D(Basis(), Vector3(0.082, 0.232, 0.0004)), SW._soft_rect(0.28, 0.14, 0.008, 4), [[0.0, 0.0], [0.0, 0.0026], [0.0016, 0.0042]], SHELL.lightened(0.02), {"bev": 0.0008, "fade": 0.01, "seed": 0.71, "foot": false})
	for i in 7:   # (ribs pressed in it)
		on(k, G, b * Transform3D(Basis(), Vector3(0.082, 0.189 + i * 0.0105, 0.0044)), SW._soft_rect(0.21, 0.0046, 0.0022, 2), [[0.0, 0.0], [0.0006, 0.0014]], SHELL.lightened(0.02), {"bev": 0.0003, "seed": 0.72, "foot": false})
	for x: float in [-0.036, 0.2]:
		S.pipe(k, G, [b * Vector3(x - 0.013, 0.1605, 0.0035), b * Vector3(x + 0.013, 0.1605, 0.0035)], 0.0042, 9, SHELL_D, [2, 2], {"seed": 0.3})
	_scoop(k, b * Transform3D(Basis(), Vector3(0.082, 0.2865, 0.0046)), 0.07, 0.0135)
	S.sticker(k, b * Vector3(0.186, 0.276, 0.0049), 0.045, 0.031, 0.77, BEHIND, Color(0.95, 0.78, 0.14), "Print:g_print")
	# the sockets, in a dark plate: mains and a switch below, the two for the computer above, each with its name
	var p := b * Transform3D(Basis(), Vector3(-0.158, 0.206, -0.0002))
	on(k, T, p, SW._soft_rect(0.128, 0.176, 0.007, 3), [[0.0, 0.0], [0.0, 0.0024], [0.0014, 0.0036]], TRAY, {"bev": 0.0006, "al": 0.6, "foot": false})
	var face := p * Transform3D(Basis(), Vector3(0, 0, 0.0036))
	var pale := Color(0.84, 0.85, 0.86)
	on(k, "Metal:x_steel", face * Transform3D(Basis(), Vector3(-0.026, 0.055, 0)), SW._soft_rect(0.0215, 0.0205, 0.0015, 1), [[0.0, 0.0], [0.0, 0.0018]], SW.STEEL, {"bev": 0.0003, "al": 0.2, "foot": false})
	S.face(k, T, face * Vector3(-0.026, 0.0545, 0.002), 0.0155, 0.0135, GAP * 0.4, 0.2, BEHIND)
	for i in 6:
		S.face(k, "Metal:x_steel", face * Vector3(-0.026 + (i - 2.5) * 0.002, 0.0588, 0.0022), 0.0008, 0.0045, S.BRASS, 0.2, BEHIND)
	S.words(k, G, face * Transform3D(Basis(), Vector3(-0.026, 0.0375, 0.0003)), "NETWORK", 0.0052, 0.04, pale)
	on(k, "Metal:x_steel", face * Transform3D(Basis(), Vector3(0.028, 0.055, 0)), SW._outline([Vector2(-0.0078, -0.004), Vector2(-0.0052, -0.0078), Vector2(0.0052, -0.0078), Vector2(0.0078, -0.004), Vector2(0.0078, 0.0078), Vector2(-0.0078, 0.0078)]), [[0.0, 0.0], [0.0, 0.0018]], SW.STEEL, {"bev": 0.0003, "al": 0.2, "foot": false})
	S.words(k, G, face * Transform3D(Basis(), Vector3(0.028, 0.0375, 0.0003)), "USB", 0.0052, 0.04, pale)
	on(k, T, face * Transform3D(Basis(), Vector3(0.028, 0.0555, 0.0014)), SW._soft_rect(0.0135, 0.0125, 0.002, 2), [[0.0, 0.0], [0.0, 0.0058], [0.0014, 0.0068]], S.BLACK, {"bev": 0.0005, "al": 0.6, "foot": false})
	on(k, T, face * Transform3D(Basis(), Vector3(-0.0265, -0.0235, 0)), SW._soft_rect(0.034, 0.029, 0.003, 2), [[0.0, 0.0], [0.0, 0.0022]], S.BLACK, {"bev": 0.0005, "al": 0.6, "foot": false})
	on(k, T, face * Transform3D(Basis(), Vector3(-0.0265, -0.0225, 0.002)), SW._outline([Vector2(-0.0125, -0.009), Vector2(0.0125, -0.009), Vector2(0.0125, 0.006), Vector2(0.0065, 0.0135), Vector2(0.0046, 0.0205), Vector2(-0.0046, 0.0205), Vector2(-0.0065, 0.0135), Vector2(-0.0125, 0.006)]), [[0.0, 0.0], [0.0, 0.0052], [0.0014, 0.0062]], S.BLACK.lightened(0.02), {"bev": 0.0005, "al": 0.6, "foot": false})
	on(k, T, face * Transform3D(Basis(), Vector3(0.0285, -0.0235, 0)), SW._soft_rect(0.018, 0.029, 0.002, 2), [[0.0, 0.0], [0.0, 0.002]], S.BLACK, {"bev": 0.0005, "al": 0.6, "foot": false})
	for s: float in [-1.0, 1.0]:
		on(k, T, face * Transform3D(Basis(X, 0.14), Vector3(0.0285, -0.0235 + s * 0.0056, 0.0019 - s * 0.0007)), SW._rect(0.0125, 0.0111), [[0.0, 0.0], [0.0, 0.0021]], S.BLACK.lightened(0.05), {"bev": 0.0004, "al": 0.5, "foot": false})
	stroke(k, G, face * Transform3D(Basis(X, 0.14), Vector3(0.0285, -0.0179, 0.0036)), [Vector2(0, -0.0026), Vector2(0, 0.0026)], 0.0005, pale)
	stroke(k, G, face * Transform3D(Basis(X, 0.14), Vector3(0.0285, -0.0291, 0.005)), SW._arc2(Vector2.ZERO, 0.0026, 0.0, TAU, 10), 0.0005, pale)
	S.words(k, G, face * Transform3D(Basis(), Vector3(0.0, 0.0025, 0.0003)), "110-120V  60HZ", 0.0052, 0.1, pale)
	for x: float in [-0.057, 0.057]:
		for y: float in [-0.08, 0.08]:
			S.screw(St, face * Vector3(x, y, -0.0008), -Z, 0.0032, x * 40.0 + y * 9.0)
	# its leads: the mains cord down, folded and tied with a twist of wire; the grey one to the computer goes off round the side
	var pc := S.bend([face * Vector3(-0.0265, -0.043, 0.0048), face * Vector3(-0.027, -0.06, 0.0052), b * Vector3(-0.19, 0.12, 0.0068), b * Vector3(-0.182, 0.092, 0.006), b * Vector3(-0.15, 0.079, 0.005)], 4)
	var fold := []
	for i in 5:   # (back and forth)
		var y := 0.0785 - 0.0088 * i
		var way := 1.0 if i % 2 == 0 else -1.0
		fold.append_array([b * Vector3(-0.1 - 0.05 * way, y, 0.005), b * Vector3(-0.1 + 0.052 * way, y, 0.005), b * Vector3(-0.1 + 0.0585 * way, y - 0.0044, 0.005)])
	pc.append_array(S.bend(fold, 2))
	S.pipe(k, T, pc, 0.0037, 6, S.BLACK.lightened(0.015), [2, 2])
	S.box(k, T, b * Vector3(-0.1, 0.0605, 0.0052), Vector3(0.007, 0.0475, 0.0095), 0.002, Color(0.88, 0.88, 0.86), 0.1, Basis(), 0.6)
	S.pipe(k, T, S.bend([b * Vector3(-0.094, 0.06, 0.0104), b * Vector3(-0.086, 0.066, 0.0112), b * Vector3(-0.079, 0.063, 0.0106)], 3), 0.0011, 5, Color(0.88, 0.88, 0.86), [2, 2])
	S.pipe(k, T, S.bend([face * Vector3(0.028, 0.049, 0.0078), face * Vector3(0.0285, 0.03, 0.0066), face * Vector3(0.05, 0.004, 0.0058), b * Vector3(-0.09, 0.15, 0.0058), b * Vector3(-0.068, 0.105, 0.005), b * Vector3(-0.02, 0.0885, 0.0045), b * Vector3(0.1, 0.0865, 0.0045), b * Vector3(0.208, 0.0885, 0.0045), b * Vector3(0.238, 0.0875, 0.0015)], 3), 0.0031, 6, Color(0.7, 0.7, 0.69), [2, 2])
	for x: float in [0.05, 0.16]:   # (clips that hold it)
		on(k, G, b * Transform3D(Basis(), Vector3(x, 0.0872, 0.0004)), SW._soft_rect(0.007, 0.0145, 0.002, 2), [[0.0, 0.0], [0.0, 0.0072], [0.0014, 0.0082]], SHELL_D, {"bev": 0.0005, "seed": 0.2, "foot": false})
	# the plate that says what it is, on the drawer's housing; louvres in the raised back; screws
	S.sticker(k, b * Vector3(0.105, 0.048, 0.0005), 0.112, 0.05, 0.93, BEHIND, Color(0.9, 0.9, 0.89), "Print:g_print")
	var up := Transform3D(BEHIND, Vector3(0, 0.3685, -0.23))
	on(k, G, up * Transform3D(Basis(), Vector3(0.0, 0.0, -0.0004)), SW._soft_rect(0.29, 0.036, 0.005, 3), [[0.0, 0.0], [0.0, 0.002], [0.0036, 0.002], [0.0046, 0.0008]], SHELL, {"bev": 0.0005, "seed": 0.5, "foot": false, "cap": false})
	S.face(k, T, up * Vector3(0, 0, 0.0002), 0.281, 0.027, GAP, 0.2, BEHIND)
	for i in 25:   # (upright blades)
		slab(k, G, up * Vector3(-0.132 + i * 0.011, 0, 0.0006), Vector3(0.0042, 0.0275, 0.0022), SHELL_D, 0.5)
	for x: float in [-0.205, 0.205]:
		S.screw(St, up * Vector3(x, 0.0, -0.0006), -Z, 0.0042, x * 9.0)
		S.screw(St, b * Vector3(x * 1.08, 0.03, -0.0006), -Z, 0.0042, x * 5.0)


# ---------------------------------------------------------------- dynamite (183)

const STICK := Color(0.7, 0.085, 0.06)
const KRAFT := Color(0.82, 0.7, 0.5)

# Six sticks in waxed paper, their ends folded in, two leather straps buckled round them, and from each stick a fuse of its own up to
# where a turn of copper wire binds them to the long one. The metas say where the spark starts and where it goes (prop_animator.gd).
static func dynamite(root: Node3D) -> void:
	var made: Array = FH.RM._cached("b18_dynamite", func() -> Array:
		var k := {}
		_dynamite(k)
		return S.meshes(k))
	for e: Array in made:
		var mi := MeshInstance3D.new()
		mi.name = "m_" + str(e[0])
		mi.mesh = e[1]
		mi.material_override = S.material(e[0])
		S.dress(mi)
		root.add_child(mi)
	root.set_meta("fuse_tip", _fuse_at(1.0))
	root.set_meta("fuse_base", _fuse_at(0.0))


static func _fuse_at(u: float) -> Vector3:
	return Vector3(0.02 + 0.05 * sin(u * 7.0), 0.41 + 0.09 * u, 0.04 * cos(u * 7.0))


static func _dynamite(k: Dictionary) -> void:
	var PR := "g_print"
	var tops := []
	for i in 6:
		var at := Vector3((float(i % 3) - 1.0) * 0.095, 0.0, (float(i / 3) - 0.5) * 0.095)
		var up := [0.0, 0.004, -0.0025, 0.003, -0.002, 0.0015][i] as float
		var seed := 1.0 + 0.11 * i + 0.07
		var col := STICK.lightened(0.02 * (i % 3))
		var h := 0.404 + up
		at.y = 0.0
		tops.append(at + Y * h)
		# the paper: its two ends turned in over the stick, pleated to the middle
		var b := S.bag(k, PR)
		var n := 20
		var turn := i * 1.7
		var rows := [[0.0, 0.004, 0.2], [0.034, 0.0025, 0.35], [0.0425, 0.0, 0.0], [0.0458, 0.0042, 0.4], [0.046, 0.012, 1.0], [0.046, 0.14, 1.0], [0.046, 0.27, 1.0], [0.046, h - 0.012, 1.0], [0.0456, h - 0.0045, 0.4], [0.042, h, 0.0], [0.033, h - 0.0022, 0.35], [0.0, h - 0.004, 0.2]]
		for r in rows.size() - 1:
			var a: Array = rows[r]
			var c: Array = rows[r + 1]
			var d := Vector2(float(c[1]) - float(a[1]), float(a[0]) - float(c[0])).normalized()
			for j in n:
				var q := []
				for e: Array in [[a, j], [c, j], [c, j + 1], [a, j + 1]]:
					var an := TAU * float(e[1]) / n + turn
					var rr: float = e[0][0]
					var pleat := 0.0016 * (1.0 if int(e[1]) % 2 == 0 else -0.6) if rr < 0.04 and rr > 0.001 else 0.0
					var dir := Vector3(cos(an), 0, sin(an))
					var side := dir.cross(Y) * (0.55 if int(e[1]) % 2 == 0 else -0.55) * (1.0 if rr < 0.04 else 0.0)
					q.append([at + dir * rr + Y * (float(e[0][1]) + pleat * signf(d.y if absf(d.y) > 0.3 else 1.0)), (dir * d.x + Y * d.y + side).normalized(), S._c(col, e[0][2]), Vector2(float(e[1]) / n, e[0][1])])
				b.quad(Transform3D(), q[0], q[1], q[2], q[3], seed)
		# a cork-coloured disk in the pleats, with a neat hole, and a fuse in it
		S.ring(k, "x_cork", at + Y * (h - 0.0055), Y, [[0.0165, 0.0, 1.0], [0.0165, 0.0034, 1.0], [0.0148, 0.0046, 1.0], [0.0064, 0.0046, 1.0], [0.0052, 0.003, 1.0]], 14, KRAFT, 0.2, true)
	# print on the paper, running up the sticks that face out
	for e: Array in [[4, PI * 0.5, "DYNAMITE", 0.036], [1, -PI * 0.5, "DYNAMITE", 0.036], [3, PI * 0.62, "DANGER", 0.026], [2, -PI * 0.38, "DANGER", 0.026], [5, PI * 0.3, "HANDLE WITH CARE", 0.014], [0, -PI * 0.7, "HANDLE WITH CARE", 0.014]]:
		var at: Vector3 = tops[e[0]]
		_round_words(k, "g_shell", Vector3(at.x, 0.2, at.z), 0.0464, float(e[1]), e[2], e[3], 0.148, Color(0.93, 0.85, 0.66))
	# the straps: leather, tight round all six, a brass buckle in front, the end through its loop
	for y: float in [0.1, 0.3]:
		_strap(k, y)
	# the fuses
	var main := []
	var c4: Vector3 = tops[4]
	main.append_array([c4 + Y * -0.006, c4 + Y * 0.0045])
	for i in 25:
		main.append(_fuse_at(i / 24.0))
	S.pipe(k, "x_rope", main, 0.0056, 8, Color(0.52, 0.42, 0.26, 0.05), [0, 1], {"uv": 2, "seed": 0.2})
	var tie := _fuse_at(0.16)
	var t := (_fuse_at(0.2) - _fuse_at(0.12)).normalized()
	for i: int in [0, 1, 2, 3, 5]:
		var a: Vector3 = tops[i]
		var to := tie - t * 0.012 + Basis(t, TAU * i / 5.0) * t.cross(Y).normalized() * 0.0068
		var mid := a.lerp(to, 0.45) + Y * (0.024 + 0.004 * (i % 2))
		S.pipe(k, "x_rope", S.bend([a - Y * 0.006, a + Y * 0.012, mid, to, to + t * 0.024], 4), 0.0036, 6, Color(0.6, 0.49, 0.31, 0.05), [0, 1], {"uv": 2, "seed": 0.31 + 0.1 * i})
	var rows2 := []
	for i in 11:
		rows2.append([0.0118 if i % 2 == 1 else 0.0102, 0.0017 * i, 1.0, 0.0 if i % 2 == 1 else 0.7])
	S.ring(k, "g_brass", tie - t * 0.0085, t, rows2, 12, Color(0.86, 0.5, 0.3))
	S.pipe(k, "g_brass", S.bend([tie + Basis(t, 0.6) * t.cross(Y).normalized() * 0.0112, tie + Basis(t, 0.6) * t.cross(Y).normalized() * 0.019 + t * 0.004, tie + Basis(t, 0.75) * t.cross(Y).normalized() * 0.024 + t * 0.011], 3), 0.0011, 5, Color(0.86, 0.5, 0.3), [2, 2])
	# its end: cut on the slant, the black powder showing, a few threads loose
	var tip := _fuse_at(1.0)
	var dir := (_fuse_at(1.0) - _fuse_at(0.96)).normalized()
	S.ring(k, "x_rope", tip - dir * 0.0008, dir, [[0.0044, 0.0, 1.0], [0.0036, 0.0016, 1.0], [0.0, 0.002, 1.0]], 8, Color(0.05, 0.045, 0.04))
	for i in 5:
		var s := Basis(dir, TAU * i / 5.0) * dir.cross(Y).normalized()
		S.pipe(k, "x_rope", [tip + s * 0.0046 - dir * 0.003, tip + s * 0.0062 + dir * 0.004, tip + s * 0.0095 + dir * 0.0075], [0.0012, 0.001, 0.0005], 4, Color(0.5, 0.4, 0.26), [0, 1])


# Words bent round a stick (its axis up y at c, radius r), reading up it, their middle at angle `a`.
static func _round_words(k: Dictionary, bucket: String, c: Vector3, r: float, a: float, txt: String, h: float, fit: float, col: Color) -> void:
	var tmp := {}
	S.words(tmp, "t", Transform3D(), txt, h, fit, col, 0.2)
	var from: SW.Bag = tmp["t"]
	var to := S.bag(k, bucket)
	var todo := []
	for i in range(0, from.v.size(), 3):
		todo.append([from.v[i], from.v[i + 1], from.v[i + 2]])
	while not todo.is_empty():   # (cut fine enough round the stick to lie on it)
		var t: Array = todo.pop_back()
		var far := 0
		for e in 3:
			if absf(t[e].y - t[(e + 1) % 3].y) > absf(t[far].y - t[(far + 1) % 3].y):
				far = e
		if absf(t[far].y - t[(far + 1) % 3].y) > 0.0085:
			var m: Vector3 = ((t[far] as Vector3) + t[(far + 1) % 3]) * 0.5
			todo.append([t[far], m, t[(far + 2) % 3]])
			todo.append([m, t[(far + 1) % 3], t[(far + 2) % 3]])
			continue
		var q := []
		for p: Vector3 in t:
			var an := a + p.y / r
			var d := Vector3(cos(an), 0, sin(an))
			q.append([c + d * r + Y * p.x, d, S._c(col, 1.0), Vector2.ZERO])
		to.tri(Transform3D(), q[0], q[1], q[2], 0.2)


# A strap round all six sticks at height y: it lies on the outer ones and runs straight between them.
static func _strap(k: Dictionary, y: float) -> void:
	var L := "x_leather"
	var brown := Color(0.29, 0.165, 0.095, 0.6)
	var half := 0.0105
	var out := 0.0024
	var ring := SW._soft_rect(0.19 + 0.0924, 0.095 + 0.0924, 0.0462, 9)
	var rows := [[0.0004, -half, 0.6], [-out, -half, 0.35], [-out, -half + 0.0026, 1.0], [-out, half - 0.0026, 1.0], [-out, half, 0.35], [0.0004, half, 0.6]]
	var b := S.bag(k, L)
	var run := 0.0
	for i in ring.size():
		var p: Array = ring[i]
		var q: Array = ring[(i + 1) % ring.size()]
		var l := (p[0] as Vector2).distance_to(q[0])
		for r in rows.size() - 1:
			var c := []
			for e: Array in [[p, r, run], [p, r + 1, run], [q, r + 1, run + l], [q, r, run + l]]:
				var o: Vector2 = e[0][1]
				var pl: Vector2 = (e[0][0] as Vector2) - o * float(rows[e[1]][0])
				var nn := Vector3(o.x, 0, o.y)
				if r == 0:
					nn = -Y
				elif r == 4:
					nn = Y
				c.append([Vector3(pl.x, y + float(rows[e[1]][1]), pl.y), nn, S._c(brown, rows[e[1]][2]), Vector2(e[2], rows[e[1]][1])])
			b.quad(Transform3D(), c[0], c[1], c[2], c[3], 0.2 + y)
		run += l
	# the buckle in front, between two sticks: a square brass frame, its bar and tongue; the strap's end over it, through a loop
	var z := 0.0475 + 0.0462 + out
	var f := Transform3D(Basis(), Vector3(-0.0475, y, z))
	var frame := []
	for p: Vector2 in [Vector2(-0.0125, -0.0145), Vector2(0.0125, -0.0145), Vector2(0.0125, 0.0145), Vector2(-0.0125, 0.0145)]:
		frame.append(p)
	var loop := []
	for p: Array in SW._soft_rect(0.026, 0.03, 0.005, 3):
		loop.append(f * Vector3(p[0].x, p[0].y, 0.0036))
	SW._round(S.bag(k, "g_brass"), Transform3D(), loop, 0.0021, 6, S.BRASS, {"closed": true, "side": Z, "alpha": loop.map(func(_p) -> float: return 1.0)})
	S.loft(k, L, [[f * Vector3(-0.006, 0, 0.0026), half * 0.98, 0.0013], [f * Vector3(0.012, 0, 0.0072), half * 0.98, 0.0013], [f * Vector3(0.024, 0, 0.0036), half * 0.98, 0.0013], [f * Vector3(0.062, 0, 0.0018), half * 0.98, 0.0013], [f * Vector3(0.076, 0, 0.0022), half * 0.96, 0.0013], [f * Vector3(0.0855, 0, 0.0036), half * 0.3, 0.0011]], brown.lightened(0.03), 0.0, 0.5, 2, 8, Y)
	S.pipe(k, "g_brass", [f * Vector3(-0.0125, 0, 0.0058), f * Vector3(0.0, 0, 0.0085), f * Vector3(0.0135, 0, 0.0066)], [0.0016, 0.0015, 0.0011], 6, S.BRASS, [1, 2], {"alpha": [1.0, 1.0, 1.0]})
	S.box(k, L, f * Vector3(0.036, 0, 0.0028), Vector3(0.008, half * 2.0 + 0.0044, 0.0062), 0.0014, brown.darkened(0.15), 0.4, Basis(), 0.6)
	for i in 3:   # (holes punched in the end)
		S.ring(k, L, f * Vector3(0.05 + 0.009 * i, 0, 0.0036 + 0.00005 * i), Z, [[0.0016, 0.0, 0.9], [0.0, 0.0002, 0.9]], 7, Color(0.05, 0.03, 0.02))
