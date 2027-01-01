# The Blessed Djinn's head (djinn_angel.gd): the shared men's face (basics/man_head.gd, MH) with his own numbers: sun-bronze, calm and
# level, warm gold eyes, a strong straight nose, a black beard kept short and neat. Round it an ivory headwrap: a cap of cloth and eight
# folds wound over it, each a strip of its own crossing the ones under it in front and behind, the lowest and one other threaded with
# gold, two short ends hanging at the back. Pushed up on the wrap, round brass welding goggles on a leather strap. A gold ring in his
# left ear. His skull and hair under the wrap are left out.
#
#   add(sk, role, skin_hex)   the head, ears, neck, wrap and goggles on the skeleton ("" his own skin)
#   hull()                    head and wrap points above y 1.97 in head-bone space (crowns, halos, horns fit to it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const MH = preload("res://scripts/tall/basics/man_head.gd")
const MF = preload("res://scripts/tall/man_face.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")
const Mat = preload("res://scripts/tall/djinn_angel_mat.gd")
const TrimHidden = preload("res://scripts/tall/trim_hidden.gd")

const MAN := {
	"id": "djinn_angel", "skin_seen": false,
	"pal": {
		"skin": "#d3a886", "tan": "#9a6140", "lids": "#744330", "lips": "#86493b", "lips_low": "#975a49", "blush": "#a65d3c",
		"hair": "#15100e", "hair_dark": "#070505", "hair_light": "#40332c", "eyes": "#a0651c", "eyes_ring": "#3c1d09", "hazel": "#cf9638",
		"white": "#efe8dc", "brows": "#120c0a", "lashes": "#0b0706", "stubble": "#241914", "beard": "#1b1411",
	},
	"slope": 0.003, "ridge": 0.0042, "nasion": 0.0008, "nose": 1.12, "nose_w": 0.0006, "bump": 0.0015, "tip": 0.0006,
	"jaw": -0.04, "cheek_x": 0.0012, "cheek": 0.0032, "hollow": 0.0026, "chin": 0.0005, "chin_out": 0.0005, "age": 0.3, "sun": 0.2, "contour": 0.5,
	"eye_w": 0.0242, "eye_up": 0.0078, "eye_lo": 0.0044, "eye_tilt": 0.0016, "eye_round": 0.58, "iris": 0.0112, "eye_glow": 0.12, "socket": 0.28, "lash": 1.15,
	"brow_y": 0.0188, "brow_tilt": 0.0026, "brow_arch": 0.0022, "brow_w": 0.0074, "brow_w2": 0.0028, "brow_l": 0.0295,
	"m_xr": -0.0305, "m_yr": 0.0016, "m_xl": 0.0305, "m_yl": 0.002, "m_y0": -0.0008, "lip_up": 0.0042, "lip_low": 0.0064,
	"cheek_l": 0.0006, "cheek_r": 0.0005, "fold_l": 0.4, "fold_r": 0.4,
	"beard": 0.0042, "beard_full": 1.0, "beard_soft": 0.85, "stubble": 0.35,
	"ear_k": 1.0, "hair": "buzz",
}

const DC := MH.HEAD_C
# how high the wrap's lower edge is (radians up from the head's middle), by the angle round it from his face
const LOW := [[0.0, 0.43], [0.5, 0.425], [0.95, 0.37], [1.3, 0.29], [1.75, 0.24], [2.3, 0.0], [3.1416, -0.2]]
# the folds, the innermost first: [how high (0 the edge .. 1 the crown), how it slants, turned by, half its width (radians), how far
# out, gold-threaded]
const FOLDS := [
	[0.72, 0.09, 0.6, 0.15, 0.0125, 0], [0.53, 0.11, 1.5708, 0.16, 0.0145, 0], [0.52, -0.11, 1.5708, 0.16, 0.0165, 0],
	[0.345, 0.12, 1.5708, 0.15, 0.0185, 0], [0.34, -0.12, 1.5708, 0.15, 0.021, 1], [0.185, 0.1, 1.5708, 0.135, 0.0235, 0],
	[0.175, -0.1, 1.5708, 0.135, 0.0255, 0], [0.055, 0.0, 0.0, 0.105, 0.0262, 1],
]

static var _cache := {}


static func add(sk: Skeleton3D, _role: String, skin_hex := "") -> void:
	MH._use(MAN)
	var m := MH.material(skin_hex)
	K.put(sk, "Man_Skin", _skin_mesh(), m)
	K.put(sk, "Man_Hair", _hair_mesh(), m)
	K.put(sk, "Man_Wrap", _wrap_mesh(), Mat.main(skin_hex if skin_hex != "" else str(MAN["pal"]["skin"])))


static func hull() -> PackedVector3Array:
	if not _cache.has("hull"):
		var out := PackedVector3Array()
		var to_bone := K.space("head")
		for m: ArrayMesh in [_skin_mesh(), _wrap_mesh()]:
			for p: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if p.y > 1.97:
					out.append(to_bone * p)
		_cache["hull"] = out
	return _cache["hull"]


static func _dir(az: float, el: float) -> Vector3:
	return Vector3(cos(el) * sin(az), sin(el), cos(el) * cos(az))


static func _low(az: float) -> float:
	return K.curve(LOW, absf(wrapf(az, -PI, PI)))


# (the skull and the hair well up under the wrap)
static func _under(cs: Array, by: float) -> bool:
	for p: Vector3 in cs:
		var q := p - DC
		if atan2(q.y, Vector2(q.x, q.z).length()) < _low(atan2(q.x, q.z)) + by:
			return false
	return true


static func _skin_mesh() -> ArrayMesh:
	if not _cache.has("skin"):
		MH._use(MAN)
		_cache["skin"] = TrimHidden.cull(MH._skin_mesh(), func(_c: Vector3, _part: float, cs: Array) -> bool: return _under(cs, 0.13))
	return _cache["skin"]


static func _hair_mesh() -> ArrayMesh:
	if not _cache.has("hair"):
		MH._use(MAN)
		_cache["hair"] = TrimHidden.cull(MH._hair_mesh(), func(_c: Vector3, _part: float, cs: Array) -> bool: return _under(cs, 0.13))
	return _cache["hair"]


# ================================================================ the wrap

# How far out the cloth lies that way, `off` over his skull: it rounds the head off, fuller in front and behind than on top.
static func _cloth(az: float, el: float, off: float) -> Vector3:
	var d := _dir(az, el)
	var r := MH._head_r(d, true).length()
	var full := 0.004 + 0.012 * sin(PI * clampf((el - _low(az)) / 1.9 + 0.12, 0.0, 1.0)) * (0.75 + 0.25 * absf(cos(az)))
	return DC + d * (r + full + off)


static func _fold(u: float, v: float, h: float, f: Array) -> Vector3:
	var az := PI + v * TAU
	var mid := lerpf(_low(az), 1.3, f[0]) + float(f[1]) * cos(az - float(f[2])) * 1.0
	var half: float = f[3]
	# (gathered a little narrower where the folds cross)
	half *= 0.86 + 0.14 * absf(sin(az))
	var el := mid + (0.5 - u) * 2.0 * half
	# (its lower edge drawn in, on his brow or on the fold under it)
	return _cloth(az, minf(el, 1.56), float(f[4]) - (0.018 if float(f[0]) < 0.1 else 0.006) * smoothstep(0.55, 1.0, u) + 0.0068 * sin(PI * u) + 0.0012 * sin(az * 5.0 + float(f[2]) * 3.0 + u * 4.0) + h)


static func _wrap_mesh() -> ArrayMesh:
	if _cache.has("wrap"):
		return _cache["wrap"]
	MH._use(MAN)
	var b := K.Bag.new()
	b.use(K.HEAD)
	# ---- the cap of cloth under the folds, twisted to a point on his crown
	b.paint(Color(0, 0, 0), Mat.P_WRAP)
	var rows := []
	var uvs := []
	for i in 6:
		var row := []
		var ur := []
		for j in 25:
			var az := TAU * (j % 24) / 24.0 + 0.5 * i / 5.0
			var el := lerpf(_low(az) + 0.03, PI * 0.5, pow(i / 5.0, 0.85))
			row.append(_cloth(az, el, 0.004))
			ur.append(Vector2(j / 24.0 * 0.6, i / 5.0 * 2.0 + j / 24.0 * 3.0))
		rows.append(row)
		uvs.append(ur)
	b.group()
	Q.sheet(b, rows, uvs, [], [], (rows[2][0] as Vector3) - DC)
	# ---- the folds
	for f: Array in FOLDS:
		var from: int = b.v.size()
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3: return _fold(u, v, h, f), 2, 28, {"thick": 0.009, "rim": 0.0006, "rw": 0.0045, "edges": [1, 1, 0, 0], "g": float(f[5])})
		_strip_uv(b, from, float(f[3]) * 0.3)
	# ---- the two ends at the back, under a small knot
	var kn := _cloth(2.72, _low(2.72) + 0.06, 0.03)
	for e: Array in [[0.0, 0.205, 0.024, 0.0, 1.0], [0.0, 0.205, 0.024, 0.0, -1.0], [0.02, 0.15, 0.021, -0.006, 1.0], [0.02, 0.15, 0.021, -0.006, -1.0]]:      # (each seen from both sides)
		var from: int = b.v.size()
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
			var a := (u - 0.5) * 2.0 * float(e[4])
			var w := float(e[2]) * lerpf(0.45, 1.0, smoothstep(0.0, 0.4, v))
			return kn + Vector3(-a * w + float(e[0]) * v + 0.005 * sin(v * 6.0), -float(e[1]) * v - 0.01 * a * v, 0.004 - 0.062 * pow(v, 0.7) * (1.0 - 0.35 * v) + float(e[3]) - 0.005 * sin(a * 4.0) * v - h * float(e[4])),
				2, 6, {"thick": 0.0, "rim": 0.0006, "rw": 0.003, "edges": [1, 1, 0, 1], "g": 1.0})
		_strip_uv(b, from, 0.024)
	b.paint(Color(0, 0, 0), Mat.P_WRAP)
	b.group()
	b.blob(kn, 7, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.024, 0.019, 0.015) * (1.0 + 0.07 * sin(d.x * 9.0 + d.y * 5.0)))
	_goggles(b)
	# ---- the ring in his left ear
	b.paint(Color(1, 0, 0), Mat.P_GOLD)
	var ear := DC + MF.EAR + Vector3(0.0045, -0.0345, 0.004)
	var path := []
	for i in 15:
		var a := TAU * (i % 14) / 14.0
		path.append(ear + Vector3(0.002 * sin(a), sin(a) * 0.0105, cos(a) * 0.0105))
	Q.tube(b, path, 0.0019, 5, 0.0, false)
	_cache["wrap"] = b.commit()
	return _cache["wrap"]


# A plate's metres across turned into 0..1 across it (UV.y), its length into UV.x: what the wrap's paint reads. UV2.y 1: no shade at its edges.
static func _strip_uv(b, from: int, _hw: float) -> void:
	for i in range(from, b.v.size()):
		var uv: Vector2 = b.uv[i]
		var half: float = maxf((b.uv2[i] as Vector2).x, 0.001)
		b.uv[i] = Vector2(uv.y, clampf(uv.x / half * 0.5 + 0.5, 0.0, 1.0))
		b.uv2[i] = Vector2.ZERO


# ================================================================ the goggles

const CUP := 0.0375


static func _goggles(b) -> void:
	# ---- the strap, round over the folds
	b.paint(Color(0, 0, 0), Mat.P_LEATHER)
	Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
		var az := PI + v * TAU
		var t := absf(wrapf(az, -PI, PI)) / PI
		return _cloth(az, lerpf(0.83, 0.2, smoothstep(0.1, 0.95, t)) + (0.5 - u) * 0.15, 0.0375 + h), 2, 28, {"thick": 0.006, "rim": 0.0012, "rw": 0.0035, "edges": [1, 1, 0, 0], "g": 0.5, "bl": 1.0})
	# ---- the two cups
	var ends := []
	for s: float in [-1.0, 1.0]:
		var at := _cloth(s * 0.285, 0.8, 0.034)
		var n := (_dir(s * 0.285, 0.8) * 0.75 + Vector3(s * 0.05, 0.05, 0.45)).normalized()
		var T := Q.frame(at, n)
		ends.append([at, T])
		# (a leather gasket against the wrap)
		b.paint(Color(0, 0.5, 0), Mat.P_LEATHER)
		Q.lathe(b, T, [[CUP * 0.92, -0.026], [CUP * 1.1, -0.014], [CUP * 1.08, -0.004], [CUP * 0.95, 0.0]], 14)
		b.paint(Color(0, 1, 0), Mat.P_GOLD)
		Q.lathe(b, T, [[CUP, -0.006], [CUP, 0.0075]], 14)
		Q.lathe(b, T, [[CUP * 1.0, 0.0065], [CUP * 1.1, 0.0075], [CUP * 1.12, 0.0135], [CUP * 1.07, 0.0175], [CUP * 0.9, 0.0178], [CUP * 0.84, 0.014], [CUP * 0.82, 0.0095]], 18)
		# (small knobs round the screw ring)
		for i in 6:
			var a := TAU * (i + 0.5) / 6.0
			var p := T * Vector3(cos(a) * CUP * 1.11, sin(a) * CUP * 1.11, 0.0105)
			Q.lathe(b, Q.frame(p, T.basis * Vector3(cos(a), sin(a), 0.0)), [[0.0026, -0.001], [0.0022, 0.0022], [0.0, 0.0028]], 5)
		b.paint(Color.WHITE, Mat.P_GLASS)
		var from: int = b.v.size()
		Q.lathe(b, T, [[CUP * 0.84, 0.0095], [CUP * 0.68, 0.0125], [CUP * 0.42, 0.0146], [CUP * 0.0, 0.0155]], 16)
		for i in range(from, b.v.size()):
			var a: float = TAU * (b.uv[i] as Vector2).x
			b.uv[i] = Vector2(cos(a), sin(a)) * (b.uv2[i] as Vector2).x / (CUP * 0.84)
	# ---- the bridge between them, hinges where the strap comes in
	b.paint(Color(0, 1, 0), Mat.P_GOLD)
	var a0: Vector3 = (ends[0][1] as Transform3D) * Vector3(CUP * 0.98, 0, 0.004)
	var a1: Vector3 = (ends[1][1] as Transform3D) * Vector3(-CUP * 0.98, 0, 0.004)
	var mid := (a0 + a1) * 0.5 + _dir(0.0, 0.8) * 0.007
	Q.tube(b, [a0, a0.lerp(mid, 0.6), mid, a1.lerp(mid, 0.6), a1], 0.0046, 7)
	for k in 2:
		var s := -1.0 if k == 0 else 1.0
		var T: Transform3D = ends[k][1]
		Q.box(b, T * Transform3D(Basis(), Vector3(s * CUP * 1.17, 0, -0.003)), Vector3(0.013, 0.03, 0.009), 0.002)
