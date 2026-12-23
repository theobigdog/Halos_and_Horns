# The basics' trousers that jeans can't be (Dec 22, RL #5): joggers and cargo pants, on whichever body the head brings.
# cloth.gd is the sewing room (its shader, its surfaces, its sneakers and boots), trim.gd the trims, cut.gd the bodies;
# this file adds the legs, the waists and what goes on the feet.
#   joggers(sk, prefix, skin_hex, o)   fleece, a ribbed waist tied with a cord, legs gathered into ribbed cuffs, high-tops
#   cargo(sk, prefix, skin_hex, o)     roomy twill, bellows pockets, patched knees, a webbing belt, hems bloused over boots
# JOGGERS and CARGO list every option with its default. skirt.gd builds on the shared parts below: seat (the hips' shell),
# leg_sheet (a leg's cloth from rows of heights, colours and all), waistband, slab (a sole), wear (puts a finished bottom on).
# Everything is a function of position (no RNG). Model space at rest (tall_kit.gd), skinned by the body's own rule.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Cut = preload("res://scripts/tall/basics/cut.gd")
const Fit = preload("res://scripts/tall/basics/fit.gd")
const T = preload("res://scripts/tall/basics/trim.gd")
const Cloth = preload("res://scripts/tall/basics/cloth.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")

const JOGGERS := {
	"cut": "joggers",
	"cloth": "#e6e0d2",
	"worn": "",                  # the thighs and knees ("": the cloth, lighter)
	"rib": "#f4efe2",            # the waistband and the cuffs
	"stripes": "",               # two stripes round the ribbed cuffs
	"stitch": "#b9b2a4",
	"cord": "#fbf6e8",           # the drawcord (its second strand: "rope2"), its ends in "metal"
	"metal": "#e0a83c",
	"tape": null,                # a stripe sewn down each leg: {"col", "edge": its two cords, "w": half its width}
	"pocket_edge": "#d9a036",
	"ease": 0.024,               # room at the knee
	"cuff": [0.158, 0.236],      # the ribbed cuff, from and to (the high-tops end at 0.166)
	"shoe": "#fbf9f3", "toe": "#fbf9f3", "sole": "#fdfcf8", "lace": "#ffffff",
	"wing": null,                # a small wing at the outside of each ankle: {"col", "edge"}
	"tail": null,
}
const CARGO := {
	"cut": "cargo",
	"weave": "twill",
	"cloth": "#5b5e3c",
	"worn": "",
	"stitch": "#e0641e",
	"metal": "#a9a59a",
	"ease": 0.027,
	"hem": 0.268,                # where the hem is drawn in over the boot
	"knee": "",                  # the knees' second layer, in this colour
	"pockets": {},               # the thigh pockets: {"col", "flap", "edge", "stud"}
	"webbing": {},               # the belt: {"col", "edge", "metal", "ring": a D-ring and a chain on his left hip}
	"boot_strap": null,          # a buckled strap round each boot: {"col", "metal"}
	"boot_top": 0.285,
	"shoe": "#1f1d1f", "sole": "#29272a", "welt": "#c08a3c", "lace": "#e0641e",
	"tail": null,
}

static var _cache := {}


# ================================================================ putting a bottom on

# What cloth.gd's bottom() does with a finished mesh. make(c) -> its mesh; belt(c) -> what fit.gd hides under a long top (a
# mesh of its own), or an empty Callable. bare: the legs' skin shows between these heights ([0, 0]: none). A demon's tail comes with o["tail"].
static func wear(sk: Skeleton3D, prefix: String, skin_hex: String, o: Dictionary, make: Callable, belt := Callable(), bare := [0.0, 0.0]) -> void:
	var c = Cut.on(sk)
	var tail: bool = o.get("tail") != null
	var have := false
	if tail and not c.demon():
		have = DT.Sway.ensure_bones(sk)
	var key := "%s %s" % [c.kind, str(o)]
	if not _cache.has(key):
		_cache[key] = make.call(c)
	c.put_skin_low(sk, prefix, skin_hex, bare[0], false, tail, bare[1])
	var m := Cloth.look_mat(o, Color(o["stitch"]))
	K.put(sk, prefix + "Cloth", _cache[key], m)
	if belt.is_valid():
		if not _cache.has(key + " belt"):
			_cache[key + " belt"] = belt.call(c)
		K.put(sk, prefix + "Belt", _cache[key + " belt"], m)
	if tail and not c.demon():
		var spec: Dictionary = Cloth.TAIL.merged({"mat": Cut.skin_mat_of(c.kind + "_tail", Color(skin_hex))}, true).merged(o["tail"], true)
		DT.put(sk, prefix + "Tail", spec, have).set_meta("basics_skin", c.kind + "_tail")
	Fit.attach(sk, prefix, false)


# ================================================================ shared parts

# The hips' shell, from the crotch up to y1: cloth.gd's own (_hips), without its jeans' seams and pockets. Each point moves with
# the body's own point under it. slim: how much closer than trousers (shorts under a skirt).
static func seat(b, c, tint: Color, worn: Color, part: float, y1: float, segs := 40, seams := true, slim := 0.0) -> void:
	b.use(c.rule())
	b.group()
	b.paint(tint, part)
	var at: int = c.hips(b, c.jeans_d - slim, y1, segs)
	_thin(b, at)
	var rule: Callable = c.rule()
	for i in range(at, b.v.size()):
		var p: Vector3 = b.v[i]
		b.rules.append(func(_p: Vector3) -> Dictionary: return rule.call(p))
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
		var s := minf(minf(absf(a), PI - absf(a)) * 0.19, absf(absf(a) - PI * 0.5) * 0.12)
		b.uv2[i] = Vector2(1.0, s if seams and s < 0.056 else 1.0)
		var cc := tint.lerp(worn, Cloth._rubbed(p))
		b.col[i] = Color(cc.r, cc.g, cc.b, Cloth._groin(p))
		# (fit.gd knows a bottom with hips of its own by a triangle across the middle line: no column may stand exactly on it)
		if absf(p.x) < 0.0008:
			b.v[i] = Vector3(0.0015, p.y, p.z)


# The figure's own rings lie closer over the hips than plain cloth needs: some are passed over (cloth.gd's _thin, without asking
# the figure for a normal at every face: on a woman that took a second).
static func _thin(b, at: int) -> void:
	var k := 0
	while k < b.idx.size() and b.idx[k] < at:
		k += 1
	var all: int = b.v.size() - at
	var segs: int = all - (b.idx.size() - k) / 6
	if segs < 12 or all % segs != 0:
		return
	var n := all / segs
	var keep := []
	for i in n:
		var y: float = b.v[at + i * segs + segs / 4].y
		if keep.is_empty() or i == n - 1 or y - float(b.v[at + int(keep[-1]) * segs + segs / 4].y) > (0.0185 if y > 1.0 else 0.0115):
			keep.append(i)
	b.idx.resize(k)
	var vote := 0.0
	for j in segs:
		var i: int = at + int(keep[-2]) * segs + j
		var p: Vector3 = b.v[i]
		vote += ((b.v[at + int(keep[-1]) * segs + j] as Vector3) - p).cross((b.v[at + int(keep[-2]) * segs + (j + 1) % segs] as Vector3) - p).dot(Vector3(p.x, 0.0, p.z - Cut.AXIS_Z))
	for r in keep.size() - 1:
		for j in segs:
			var a: int = at + int(keep[r]) * segs + j
			var a1: int = at + int(keep[r]) * segs + (j + 1) % segs
			var e: int = at + int(keep[r + 1]) * segs + j
			var e1: int = at + int(keep[r + 1]) * segs + (j + 1) % segs
			b.idx.append_array([a, a1, e1, a, e1, e] if vote > 0.0 else [a, e1, a1, a, e, e1])


# Where the thighs come out of the hips' shell the two sheets take one shading (cloth.gd's _blend_hips, the hips' own
# normals from a coarse table).
static func blend_hips(c, m: ArrayMesh, part: float) -> ArrayMesh:
	const NY := 5
	const NA := 24
	var key := "nrm " + str(c.kind)
	if not _cache.has(key):
		var t := PackedVector3Array()
		for i in NY:
			for j in NA:
				t.append(c.torso_n(lerpf(1.03, 1.2, i / (NY - 1.0)), TAU * j / NA))
		_cache[key] = t
	var tab: PackedVector3Array = _cache[key]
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
		var fy := clampf((p.y - 1.03) / 0.17 * (NY - 1.0), 0.0, NY - 1.001)
		var fa := fposmod(atan2(p.z, p.x), TAU) / TAU * NA
		var i0 := int(fy) * NA
		var j0 := int(fa) % NA
		var j1 := (j0 + 1) % NA
		var u := fa - floorf(fa)
		var nh := tab[i0 + j0].lerp(tab[i0 + j1], u).lerp(tab[i0 + NA + j0].lerp(tab[i0 + NA + j1], u), fy - int(fy))
		var t := nl.lerp(nh, smoothstep(1.0, 1.15, p.y)).normalized()
		if nv[i].dot(t) > 0.2 or absf(p.x) > 0.045:
			nv[i] = nv[i].lerp(t, w).normalized()
	arr[Mesh.ARRAY_NORMAL] = nv
	return Cut.packed(arr)


# A band round the waist, `h` deep from the top down. n columns; gathers: every other one in the hollow of a gather.
static func waistband(b, c, tint: Color, part: float, h: float, n := 42, gathers := false) -> void:
	var top: float = c.jeans_top
	var d: float = c.jeans_d
	var bd: float = d + c.waist_out
	var prof := [[-0.003 - h, d - 0.0012], [-h, bd], [-h * 0.52, bd + 0.0008], [-0.004, bd + 0.0002], [-0.0008, bd - 0.0012], [0.0, bd - 0.0032], [-0.006, d - 0.005]]
	var rows := []
	for e: Array in prof:
		var row := []
		for j in n:
			var a := TAU * j / n
			row.append(c.torso(top + float(e[0]) - 0.006 * maxf(sin(a), 0.0) * (0.0 if c.demon() else 1.0), a, maxf(float(e[1]) - (0.0007 if gathers and j % 2 == 1 else 0.0), 0.0006)))
		rows.append(row)
	b.use(c.rule())
	b.group()
	Cloth.sheet(b, rows, true, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / n * 0.17, float(prof[i][0])),
			func(i: int, _j: int) -> Vector2: return Vector2([0.0, 0.0022, 0.02, 0.0042, 0.0012, 0.0, 1.0][i] if part > 1.5 else 1.0, 1.0),
			func(i: int, j: int) -> Color: return T.shade(tint, [0.55, 0.85, 1.0, 1.0, 0.9, 0.6, 0.5][i] * (0.82 if gathers and j % 2 == 1 else 1.0)),
			func(_i: int) -> float: return part)


# The surface of the waistband and of the hips under it, for what is tied, buckled or hung there: q.y a height.
static func on_waist(c, h: float) -> Callable:
	var top: float = c.jeans_top
	var hips := Cloth.on_hips(c)
	return func(q: Vector2, d: float) -> Vector3:
		var on := smoothstep(top - h - 0.008, top - h + 0.004, q.y)
		var p: Vector3 = hips.call(q, d)
		return p if on <= 0.0 else p.lerp(c.torso(q.y, PI * 0.5 - q.x / 0.17, c.jeans_d + c.waist_out + d), on)


# A leg's cloth from rows [height, off the surface, colour (its alpha: how open to the light)], top to bottom; pt(y, a, e) its surface.
# tones: [cloth, worn], where the leg takes the hips' shell's own shades high up, so the two sheets read as one.
static func leg_sheet(b, c, side: float, pt: Callable, rows: Array, n: int, part: float, seams := true, uv2x := Callable(), tones := []) -> void:
	var pts := []
	for e: Array in rows:
		var row := []
		for j in n:
			row.append(pt.call(float(e[0]), TAU * j / n, float(e[1])))
		pts.append(row)
	b.use(c.rule())
	b.group()
	Cloth.sheet(b, pts, true, func(p: Vector3) -> Vector3:
			var q: Vector3 = c.leg_center(side, p.y)
			return Vector3(p.x - q.x, 0.0, p.z - q.z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / n * 0.075, float(rows[i][0])),
			func(i: int, j: int) -> Vector2:
				var s := absf(absf(wrapf(TAU * (j % n) / n, -PI, PI)) - PI * 0.5) * 0.08
				return Vector2(uv2x.call(i) if uv2x.is_valid() else 1.0, s if seams and s < 0.056 else 1.0),
			func(i: int, j: int) -> Color:
				var t: Color = rows[i][2]
				var p: Vector3 = pts[i][j % n]
				if not tones.is_empty():
					var hip: Color = (tones[0] as Color).lerp(tones[1], Cloth._rubbed(p))
					t = Color(t.r, t.g, t.b, t.a).lerp(Color(hip.r, hip.g, hip.b, t.a), smoothstep(0.88, 0.98, p.y))
				var inn := smoothstep(0.92, 1.02, p.y) * smoothstep(-0.5, -0.95, sin(TAU * j / n))
				return Color(t.r, t.g, t.b, t.a * lerpf(1.0 - 0.35 * inn, Cloth._groin(p), smoothstep(0.9, 0.99, p.y))),
			func(_i: int) -> float: return part)


# Trousers' own rows: cloth paler where it is worn, darker in the hollows of its folds. ys: heights, top to bottom.
static func _worn_rows(c, side: float, pt: Callable, ys: Array, tint: Color, worn: Color) -> Array:
	var out := []
	for i in ys.size():
		var y: float = ys[i]
		var f := clampf(0.55 * Cloth.g(y - 0.86, 0.17) + 0.5 * Cloth.g(y - 0.615, 0.06), 0.0, 1.0) * 0.6
		var dent := 0.0
		if i > 0 and i < ys.size() - 1:
			# (how deep a row lies between its neighbours, in front)
			var r := []
			for k in [i - 1, i, i + 1]:
				var p: Vector3 = pt.call(float(ys[k]), 0.4, 0.0)
				r.append(p.distance_to(c.leg_center(side, p.y)))
			dent = maxf((r[0] + r[2]) * 0.5 - r[1], 0.0)
		var cc := tint.lerp(worn, f)
		out.append([y, 0.0, Color(cc.r, cc.g, cc.b, clampf(1.0 - 70.0 * dent, 0.65, 1.0))])
	return out


# A leg's surface falling from the hips' shell to the knee and on (garment_kit.gd's trouser_pt): t its options, more(y, a) extra room.
static func leg_pt(c, side: float, t: Dictionary, more := Callable()) -> Callable:
	return func(y: float, a: float, e: float) -> Vector3:
		var ex := e - 0.017 * smoothstep(1.0, 1.1, y) * (1.0 - 0.8 * smoothstep(0.2, 0.8, -sin(a)))
		if more.is_valid():
			ex += more.call(y, a)
		return GK.trouser_pt(c, side, y, a, t, ex)


# It as a trim's surface: x 0 its front, + toward its outside, y the height.
static func on_leg(pt: Callable) -> Callable:
	return func(q: Vector2, d: float) -> Vector3: return pt.call(q.y, q.x / 0.08, d)


# Down the outside, `x` in front of the seam: on the hips' cloth high up, the leg's lower down (cloth.gd's _outside).
static func outside(c, side: float, pt: Callable) -> Callable:
	var hips := Cloth.on_hips(c)
	return func(q: Vector2, d: float) -> Vector3:
		var p: Vector3 = pt.call(q.y, PI * 0.5 - q.x / 0.08, d)
		if q.y < 0.92:
			return p
		var h: Vector3 = hips.call(Vector2(side * (0.17 * PI * 0.5 - q.x), q.y), d)
		return p.lerp(h, maxf(clampf(0.5 + (h.x - p.x) * side / 0.006, 0.0, 1.0) * smoothstep(0.92, 1.0, q.y), smoothstep(1.07, 1.13, q.y)))


# Heights from y0 down to y1, `step` apart, closer round the knee and near the end.
static func heights(c, y0: float, y1: float, step := 0.034, fold := 0.013, fold_h := 0.1) -> Array:
	var out := [y0]
	var y := y0
	while y > y1 + 0.003:
		var s := lerpf(step, 0.021, Cloth.g(y - c.KNEE.y, 0.065))
		s = lerpf(s, fold, smoothstep(y1 + fold_h, y1 + fold_h * 0.6, y))
		y -= s
		if y < y1 + 0.004:
			y = y1
		out.append(y)
	return out


static func _knee_r(c, side: float) -> float:
	return c.leg_point(side, c.KNEE.y, PI * 0.5).distance_to(c.leg_center(side, c.KNEE.y))


# A sole: rows [how wide, how high (0 .. 1), light] of a foot's outline, `hh` high, `more` wider than cloth.gd's shoes; heel: cut away before a heel.
static func slab(b, c, side: float, prof: Array, hh: float, more: float, tint: Color, part: float, heel := 0.0, nr := 24) -> Array:
	var sz: Array = Cloth.SHOE[c.kind]
	var cx := foot_x(c, side)
	var rows := []
	for e: Array in prof:
		var row := []
		for i in nr:
			var a := TAU * i / nr
			var t := 0.5 - 0.5 * cos(a)
			var re := sqrt(maxf(1.0 - pow(absf(2.0 * t - 1.0), 5.0), 0.0))
			var arch := smoothstep(0.27, 0.3, t) * smoothstep(0.58, 0.4, t) * heel
			var w := (K.curve(Cloth.SHOE_W, t) * float(sz[2]) + more) * re * float(e[0]) * (1.0 - 0.06 * arch)
			var zz := lerpf(float(sz[0]) - more, float(sz[1]) + more, 0.5 + (t - 0.5) * float(e[0]))
			row.append(Vector3(cx + side * (w * signf(sin(a)) - 0.004 * smoothstep(0.55, 0.9, t)),
					maxf(float(e[1]) * hh + 0.005 * smoothstep(0.88, 1.0, t) * (1.0 - float(e[1])), 0.012 * arch * (1.0 - 0.3 * float(e[1]))), zz))
		rows.append(row)
	b.use(c.rule())
	b.group()
	Cloth.sheet(b, rows, true, func(p: Vector3) -> Vector3: return Vector3(p.x - cx, 0.0, p.z - clampf(p.z, -0.06, 0.14)),
			func(i: int, j: int) -> Vector2: return Vector2(0.02 * j, 0.004 * i), Cloth.flat2,
			func(i: int, _j: int) -> Color: return T.shade(tint, prof[i][2]), func(_i: int) -> float: return part)
	b.group()
	b.paint(Color(tint.r * 0.6, tint.g * 0.6, tint.b * 0.6, 0.6), part)
	var mid: int = b.add(Vector3(cx, 0.001, 0.04))
	var first: int = b.v.size()
	for p: Vector3 in rows[0]:
		b.add(p)
	for i in nr:
		b.tri(mid, first + i, first + (i + 1) % nr, Vector3.DOWN)
	return rows


static func foot_x(c, side: float) -> float:
	return float(c.HIP_X) * side * (0.985 if c.demon() else 1.0)


# The surface of a boot's or a high-top's shaft: x round the ankle from the front (0.05 a radian) toward the outside, y the height.
static func on_shaft(c, side: float, y1: float, more := 0.0) -> Callable:
	return func(q: Vector2, d: float) -> Vector3:
		var a := q.x / 0.05
		var e: float = 0.0085 + more + 0.004 * smoothstep(0.17, y1, q.y) + 0.034 * smoothstep(0.155, 0.075, q.y) * smoothstep(0.1, 0.95, cos(a))
		return c.leg_point(side, q.y, a, e + d)


# A strap with a buckle round a shaft at height y, tilted a little; the buckle at x.
static func shaft_strap(b, on: Callable, y: float, x: float, col: Color, metal: Color, k := 0.85, n := 18) -> void:
	var prof := [[-0.0118, 0.0, 0.7], [-0.011, 0.0034, 0.95], [0.0, 0.0042, 1.0], [0.011, 0.0034, 0.95], [0.0118, 0.0, 0.7]]
	var up := func(q: float) -> float: return y + 0.005 * cos(q / 0.05)
	T.band(b, T.ring(on, TAU * 0.05, up, n, 0.0012), prof, col, T.P_LEATHER, true, true, k)
	var at := Vector2(x, up.call(x))
	T.frame(b, on, at, 0.026 * k, 0.034 * k, 0.0032, metal, 0.0052)
	T.band(b, T.run(on, [at + Vector2(-0.004, 0.0), at + Vector2(0.018, -0.001), at + Vector2(0.032, -0.006)], 4, 0.0048), prof, col, T.P_LEATHER, false, true, k * 0.84)


# ================================================================ joggers

static func joggers(sk: Skeleton3D, prefix: String, skin_hex: String, opts: Dictionary) -> void:
	var o: Dictionary = JOGGERS.merged(opts, true)
	wear(sk, prefix, skin_hex, o, func(c) -> ArrayMesh: return _joggers_mesh(c, o), func(c) -> ArrayMesh: return _cord_mesh(c, o))


const RIB_H := 0.052


static func _joggers_mesh(c, o: Dictionary) -> ArrayMesh:
	var cloth := Cloth.col(o["cloth"])
	var worn := Cloth.col(o["worn"], cloth.lerp(Color.WHITE, 0.3))
	var rib := Cloth.col(o["rib"])
	var top: float = c.jeans_top
	var b := K.Bag.new()
	seat(b, c, cloth, worn, Cloth.P_FLEECE, top - RIB_H + 0.008, 36)
	waistband(b, c, rib, Cloth.P_RIB, RIB_H, 56, true)
	var cf: Array = o["cuff"]
	var y0 := float(cf[0])
	var y1 := float(cf[1])
	for side: float in [-1.0, 1.0]:
		var ease := float(o["ease"])
		var ph := 0.9 if side > 0.0 else 2.4
		var t := {"hem": y1, "ease_top": 0.009, "ease_knee": ease, "hang": _knee_r(c, side) + ease + 0.002, "taper": 0.84, "knee": 0.003, "stack": 0.006, "gather": 0.011,
				"cuff_top": y1, "phase": ph}
		# (the cloth sinks onto the cuff in a soft roll, gathered; folds where the hip bends)
		var pt := leg_pt(c, side, t, func(y: float, a: float) -> float:
			var roll := Cloth.g(y - y1 - 0.03, 0.026) * (0.0105 + 0.0022 * sin(a * 9.0 + ph))
			return roll + 0.003 * Cloth.g(y - 0.93, 0.06) * (0.5 + 0.5 * sin((y + 0.06 * a * signf(cos(a))) / 0.042 * TAU)) * smoothstep(0.1, 0.8, cos(a)))
		var ys := heights(c, 1.145, y1 + 0.002, 0.036, 0.0115, 0.12)
		var rows := _worn_rows(c, side, pt, ys, cloth, worn)
		rows.append([y1 - 0.003, -0.006, T.shade(cloth, 0.5)])
		leg_sheet(b, c, side, pt, rows, 20, Cloth.P_FLEECE, true, Callable(), [cloth, worn])
		# the ribbed cuff
		var lp := func(y: float, a: float, e: float) -> Vector3: return c.leg_point(side, y, a, e)
		var low := y0 + 0.008
		var prof := [[y1 + 0.007, 0.002, 0.5, 0.0], [y1 + 0.0035, 0.0108, 0.8, 0.0], [y1 - 0.004, 0.0128, 1.0, 0.1], [lerpf(low, y1, 0.5), 0.0112, 1.0, 0.5], [low + 0.008, 0.0088, 0.95, 0.9], [y0, 0.0045, 0.6, 1.0]]
		var cr := []
		for e: Array in prof:
			var row := []
			for j in 28:
				row.append(lp.call(float(e[0]), TAU * j / 28.0, float(e[1]) - (0.0012 if j % 2 == 1 else 0.0)))
			cr.append(row)
		b.group()
		Cloth.sheet(b, cr, true, func(p: Vector3) -> Vector3:
				var q: Vector3 = c.leg_center(side, p.y)
				return Vector3(p.x - q.x, 0.0, p.z - q.z),
				func(_i: int, j: int) -> Vector2: return Vector2(TAU * j / 28.0 * 0.05, 0.0),
				func(i: int, _j: int) -> Vector2: return Vector2(1.0, minf(float(prof[i][3]), 0.98)),
				func(i: int, j: int) -> Color: return T.shade(rib, float(prof[i][2]) * (0.86 if j % 2 == 1 else 1.0)),
				func(_i: int) -> float: return Cloth.P_RIB)
		_tape(b, c, side, pt, o, y1 + 0.03)
		_slant_pocket(b, c, side, o, cloth, top - RIB_H)
		_hightop(b, c, side, o)
	# (one small pocket behind, on his right)
	var wl := Cloth._on_hips(c, [[top - RIB_H - 0.075, -0.05], [top - RIB_H - 0.073, -0.085], [top - RIB_H - 0.075, -0.12]], c.jeans_d + 0.0004, 6, true)
	b.use(c.rule())
	Cloth.ribbon(b, wl[0], wl[1], 0.013, 0.0022, cloth, Cloth.P_FLEECE, false)
	T.piping(b, wl, 0.0032, Cloth.col(o["pocket_edge"]))
	return blend_hips(c, b.commit(), Cloth.P_FLEECE)


# A stripe sewn down the outside of a leg, a cord along each side.
static func _tape(b, c, side: float, pt: Callable, o: Dictionary, end: float) -> void:
	if o["tape"] == null:
		return
	var e: Dictionary = o["tape"]
	var w := float(e.get("w", 0.017))
	var on := outside(c, side, pt)
	var ys := heights(c, float(c.jeans_top) - RIB_H - 0.001, end, 0.03, 0.013, 0.09)
	b.use(c.rule())
	var lines := []
	for x: float in [0.0, w, -w]:
		var line := []
		for y: float in ys:
			line.append(Vector2(x, y))
		lines.append(line)
	T.band(b, T.run(on, lines[0], 0, 0.0004, false), [[-w, -0.0014, 0.8], [-w * 0.94, 0.0018, 1.0], [0.0, 0.0024, 1.0], [w * 0.94, 0.0018, 1.0], [w, -0.0014, 0.8]], Cloth.col(e["col"]), Cloth.P_JERSEY)
	for i in [1, 2]:
		T.piping(b, T.run(on, lines[i], 0, 0.0009, false), 0.0029, Cloth.col(e["edge"]))


static func _slant_pocket(b, c, side: float, o: Dictionary, cloth: Color, y0: float) -> void:
	var hw: float = c.torso(y0 - 0.14, 0.0).x
	var pk := Cloth._on_hips(c, [[y0 + 0.002, 0.096 * side], [y0 - 0.045, 0.112 * side], [y0 - 0.095, 0.133 * side], [y0 - 0.14, hw * 0.93 * side]], c.jeans_d + 0.0004, 11)
	b.use(c.rule())
	Cloth.ribbon(b, pk[0], pk[1], 0.0125, 0.0024, cloth, Cloth.P_FLEECE, false)
	var line := [[], []]
	for i in pk[0].size():
		line[0].append((pk[0][i] as Vector3) + (pk[1][i] as Vector3) * 0.0022)
		line[1].append(pk[1][i])
	T.piping(b, line, 0.003, Cloth.col(o["pocket_edge"]))


# The drawcord: out of two gold eyelets, tied in a bow, its ends tipped in metal.
static func _cord_mesh(c, o: Dictionary) -> ArrayMesh:
	var b := K.Bag.new()
	b.use(c.rule())
	var on := on_waist(c, RIB_H)
	var tint := Cloth.col(o["cord"])
	var metal := Cloth.col(o["metal"])
	var y: float = c.jeans_top - RIB_H * 0.5 - (0.0 if c.demon() else 0.006)
	for s: float in [-1.0, 1.0]:
		var ex := Vector2(0.032 * s, y + 0.004)
		T.plate(b, on, T.oval(ex, 0.0072, 0.0072, 10), 0.0022, metal, Cloth.P_METAL, 0.001)
		T.rope(b, T.run(on, [ex, Vector2(0.017 * s, y + 0.003), Vector2(0.0, y)], 5, 0.0034), 0.0038, tint)
		T.rope(b, T.run(on, [Vector2(0.0, y), Vector2(0.021 * s, y + 0.013), Vector2(0.044 * s, y + 0.004), Vector2(0.046 * s, y - 0.015), Vector2(0.024 * s, y - 0.014), Vector2(0.0, y)], 14, 0.0062), 0.0038, tint)
		var end := Vector2(0.024 * s, y - (0.118 if s > 0.0 else 0.1))
		T.rope(b, T.run(on, [Vector2(0.0, y), Vector2(0.013 * s, y - 0.028), Vector2(0.021 * s, y - 0.07), end], 10, 0.0048), 0.0038, tint)
		T.piping(b, T.run(on, [end + Vector2(-0.0004 * s, 0.004), end + Vector2(0.0003 * s, -0.006), end + Vector2(0.0008 * s, -0.018)], 3, 0.0048), 0.0052, metal, Cloth.P_METAL)
	T.button(b, on, Vector2(0.0, y), 0.0088, tint, T.P_SATIN, 0.0078)
	return b.commit()


# A canvas high-top: cloth.gd's sneaker with a padded shaft, laced on up to the ankle, a small wing at its outside.
static func _hightop(b, c, side: float, o: Dictionary) -> void:
	Cloth._sneaker(b, c, side, Cloth.JEANS.merged(o, true))
	var shoe := Cloth.col(o["shoe"])
	var metal := Cloth.col(o["metal"])
	var y1 := 0.166
	var on := on_shaft(c, side, y1, -0.0015)
	var prof := [[0.07, 0.0, 0.8], [0.088, 0.0, 1.0], [0.108, 0.0, 1.0], [0.13, 0.0, 1.0], [0.1465, 0.0003, 0.95], [0.149, 0.0006, 0.75], [0.152, 0.0036, 1.0], [0.16, 0.0046, 1.0], [y1, 0.0022, 0.95], [y1 - 0.002, -0.0016, 0.7], [y1 - 0.014, -0.004, 0.5]]
	var rows := []
	for e: Array in prof:
		var row := []
		for j in 16:
			var x := TAU * j / 16.0 * 0.05
			row.append(on.call(Vector2(x, float(e[0]) + 0.007 * cos(x / 0.05) * smoothstep(0.13, y1, e[0])), e[1]))
		rows.append(row)
	b.use(c.rule())
	b.group()
	Cloth.sheet(b, rows, true, func(p: Vector3) -> Vector3:
			var q: Vector3 = c.leg_center(side, p.y)
			return Vector3(p.x - q.x, 0.0, p.z - q.z),
			func(i: int, j: int) -> Vector2: return Vector2(TAU * j / 16.0 * 0.05, prof[i][0]), Cloth.flat2,
			func(i: int, _j: int) -> Color: return T.shade(shoe, prof[i][2]), func(_i: int) -> float: return Cloth.P_CANVAS)
	var lace := Cloth.col(o["lace"])
	for k in 3:
		var y := 0.112 + 0.0145 * k
		var tilt := 0.0018 * (1.0 if k % 2 == 0 else -1.0)
		T.piping(b, T.run(on, [Vector2(-0.018, y - tilt), Vector2(0.0, y), Vector2(0.018, y + tilt)], 4, 0.0026), 0.0029, lace, Cloth.P_LACE)
		for s: float in [-1.0, 1.0]:
			T.dome(b, on.call(Vector2(0.0195 * s, y), 0.0006), T.nrm(on, Vector2(0.0195 * s, y)), 0.0038, 0.0024, metal)
	if o["wing"] == null:
		return
	var e: Dictionary = o["wing"]
	var root: Vector3 = on.call(Vector2(0.05 * PI * 0.5, 0.118), 0.0022)
	# (it leans away from the ankle toward its tips)
	var fl := T.flat(root, Vector3(side, 0.0, 0.42), Vector3.UP)
	for f: Array in [[1.3, 0.066, 0.0112, 0.0], [1.0, 0.084, 0.0125, 0.0014], [0.7, 0.093, 0.0126, 0.0028], [0.4, 0.086, 0.0118, 0.0042], [0.1, 0.067, 0.0105, 0.0056]]:
		var u := Vector2(cos(f[0]) * side, sin(f[0]))
		var up := Vector2(-u.y, u.x) * side
		var hw := float(f[2])
		T.blade(b, fl, [u * 0.004, u * float(f[1]) * 0.5 + up * 0.004, u * float(f[1])], 6,
				func(t: float) -> float: return hw * smoothstep(-0.15, 0.4, t) * sqrt(maxf(1.0 - pow(t, 3.5), 0.0)) + 0.0004, 0.0026, Cloth.col(e["col"]), T.P_SATIN, Cloth.col(e["edge"]), float(f[3]))
	T.button(b, fl, Vector2.ZERO, 0.0112, Cloth.col(e["edge"]), Cloth.P_METAL, 0.0075)


# ================================================================ cargo pants

static func cargo(sk: Skeleton3D, prefix: String, skin_hex: String, opts: Dictionary) -> void:
	var o: Dictionary = Cloth.JEANS.merged(CARGO, true).merged(opts, true)
	wear(sk, prefix, skin_hex, o, func(c) -> ArrayMesh: return _cargo_mesh(c, o), func(c) -> ArrayMesh: return _webbing_mesh(c, o))


static func _cargo_mesh(c, o: Dictionary) -> ArrayMesh:
	var cloth := Cloth.col(o["cloth"])
	var worn := Cloth.col(o["worn"], cloth.lerp(Color(0.9, 0.9, 0.8), 0.22))
	var b := K.Bag.new()
	_cargo_hips(b, c, o, cloth, worn)
	var hem := float(o["hem"])
	for side: float in [-1.0, 1.0]:
		var ease := float(o["ease"])
		var ph := 0.9 if side > 0.0 else 2.4
		var t := {"hem": hem, "ease_top": 0.01, "ease_knee": ease, "hang": _knee_r(c, side) + ease + 0.004, "taper": 0.98, "knee": 0.004, "stack": 0.0065, "phase": ph}
		var pt := leg_pt(c, side, t, func(y: float, a: float) -> float:
			# (bloused: it bags out over the boot's top, then is drawn in under itself)
			var bag := Cloth.g(y - hem - 0.032, 0.036) * (0.006 + 0.003 * sin(a * 8.0 + ph)) + 0.004 * smoothstep(1.0, 0.85, y) * absf(sin(a))
			return bag + 0.0035 * Cloth.g(y - 0.93, 0.06) * (0.5 + 0.5 * sin((y + 0.06 * a * signf(cos(a))) / 0.042 * TAU)) * smoothstep(0.1, 0.8, cos(a)))
		var ys := heights(c, 1.145, hem + 0.004, 0.04, 0.014, 0.11)
		var rows := _worn_rows(c, side, pt, ys, cloth, worn)
		for e: Array in [[hem - 0.003, -0.004, 0.75], [hem - 0.0045, -0.011, 0.6], [hem - 0.001, -0.02, 0.45], [hem + 0.012, -0.027, 0.4]]:
			rows.append([e[0], e[1], T.shade(cloth, e[2])])
		leg_sheet(b, c, side, pt, rows, 20, Cloth.P_TWILL, true, Callable(), [cloth, worn])
		_knee(b, c, side, pt, o)
		_bellows(b, c, side, pt, o)
		Cloth._boot(b, c, side, o)
		if o["boot_strap"] != null:
			var e: Dictionary = o["boot_strap"]
			b.use(c.rule())
			shaft_strap(b, on_shaft(c, side, float(o["boot_top"]), 0.0035), 0.222, 0.042, Cloth.col(e["col"]), Cloth.col(e["metal"]), 1.0)
	return blend_hips(c, b.commit(), Cloth.P_TWILL)


# The hips: a fly, slanted pockets with an edge, a yoke behind and two flapped pockets under it.
static func _cargo_hips(b, c, o: Dictionary, cloth: Color, worn: Color) -> void:
	var top: float = c.jeans_top
	seat(b, c, cloth, worn, Cloth.P_TWILL, top - 0.028, 36)
	waistband(b, c, cloth, Cloth.P_TWILL, 0.036, 36)
	var on := Cloth.on_hips(c)
	var y0 := top - 0.04
	b.use(c.rule())
	var fl := T.run(on, [Vector2(0.021, y0), Vector2(0.0215, y0 - 0.05), Vector2(0.0185, y0 - 0.1), Vector2(0.009, y0 - 0.126), Vector2(0.0, y0 - 0.134)], 10, 0.0002)
	Cloth.ribbon(b, fl[0], fl[1], 0.007, 0.0008, cloth, Cloth.P_TWILL)
	var half := Cloth.ROUND * 0.5
	for s: float in [-1.0, 1.0]:
		var pk := T.run(on, [Vector2(0.09 * s, y0 + 0.002), Vector2(0.105 * s, y0 - 0.036), Vector2(0.142 * s, y0 - 0.074), Vector2(0.215 * s, y0 - 0.096)], 9, 0.0004)
		Cloth.ribbon(b, pk[0], pk[1], 0.0125, 0.0024, Cloth.col(o["pocket_edge"], cloth), Cloth.P_TWILL)
		var yk := T.run(on, [Vector2(half * s, y0 - 0.052), Vector2((half - 0.09) * s, y0 - 0.036), Vector2((half - 0.2) * s, y0 - 0.026)], 7, 0.0002)
		Cloth.ribbon(b, yk[0], yk[1], 0.0075, 0.0009, cloth, Cloth.P_TWILL)
		var at := Vector2((half - 0.094) * s, y0 - 0.118)
		T.patch(b, on, at, 0.1, 0.112, 0.0026, cloth, Cloth.P_TWILL, {"nu": 6, "nv": 5, "point": 0.012, "cut": 0.004, "puff": 0.0012})
		if o["flaps"] != null:
			var e: Dictionary = o["flaps"]
			var fa := at + Vector2(0.0, 0.044)
			T.patch(b, on, fa, 0.108, 0.042, 0.0056, Cloth.col(e["col"]), Cloth.P_TWILL, {"nu": 6, "nv": 3, "point": 0.014, "puff": 0.001})
			var l := []
			for u: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				l.append(fa + Vector2(u * 0.054, -0.021 - 0.014 * (1.0 - absf(u))))
			T.piping(b, T.run(on, l, 0, 0.0042, false), 0.0025, Cloth.col(e["edge"]))
			T.dome(b, on.call(fa + Vector2(0.0, -0.016), 0.0058), T.nrm(on, fa), 0.0078, 0.0036, Cloth.col(e["button"]))


# The knees' second layer: double stitched, a dart at each side.
static func _knee(b, c, side: float, pt: Callable, o: Dictionary) -> void:
	if str(o["knee"]) == "":
		return
	b.use(c.rule())
	T.patch(b, on_leg(pt), Vector2(0.004, c.KNEE.y + 0.004), 0.142, 0.17, 0.003, Cloth.col(o["knee"]), Cloth.P_TWILL, {"nu": 6, "nv": 7, "cut": 0.012, "point": 0.006, "puff": 0.0016})


# A bellows pocket on the outside of the thigh: its pleated side walls, its face, a flap piped along its edge and studded down.
static func _bellows(b, c, side: float, pt: Callable, o: Dictionary) -> void:
	var e: Dictionary = o["pockets"]
	if e.is_empty():
		return
	b.use(c.rule())
	var on := on_leg(pt)
	var w := 0.138
	var h := 0.156
	var at := Vector2(1.22 * 0.08, 0.818)
	var tint := Cloth.col(e.get("col", o["cloth"]))
	T.patch(b, on, at + Vector2(0.0, -0.002), w + 0.004, h + 0.002, 0.0075, tint.darkened(0.12), Cloth.P_TWILL, {"nu": 5, "nv": 4, "cut": 0.008})
	var up := func(q: Vector2, d: float) -> Vector3: return on.call(q, d + 0.0068)
	T.patch(b, up, at, w - 0.004, h - 0.004, 0.0085, tint, Cloth.P_TWILL, {"nu": 6, "nv": 6, "cut": 0.008, "puff": 0.004})
	# (the pleat down its middle)
	var mid := []
	for i in 5:
		mid.append(at + Vector2(0.0, h * (0.32 - 0.8 * i / 4.0)))
	T.band(b, T.run(up, mid, 0, 0.0122, false), [[-0.012, -0.002, 0.6], [-0.0108, 0.0022, 1.0], [0.0108, 0.0022, 1.0], [0.012, -0.002, 0.6]], tint, Cloth.P_TWILL, false, true)
	var fa := at + Vector2(0.0, h * 0.5 - 0.016)
	var over := func(q: Vector2, d: float) -> Vector3: return on.call(q, d + 0.0172)
	T.patch(b, over, fa, w * 1.06, 0.052, 0.0034, Cloth.col(e.get("flap", ""), tint), Cloth.P_TWILL, {"nu": 6, "nv": 3, "point": 0.014, "puff": 0.0015})
	# (its sides come down onto the pocket)
	if str(e.get("edge", "")) != "":
		var l := []
		for p: Array in [[-1.0, 1.0], [-1.0, -1.0], [-0.5, -1.27], [0.0, -1.54], [0.5, -1.27], [1.0, -1.0], [1.0, 1.0]]:
			l.append(fa + Vector2(float(p[0]) * w * 0.53, float(p[1]) * 0.026))
		T.piping(b, T.run(on, l, 0, 0.0186, false), 0.0027, Cloth.col(e["edge"]))
	for s: float in [-1.0, 1.0]:
		T.stud(b, on, fa + Vector2(0.041 * s, -0.016), 0.0082, 0.0055, Cloth.col(e.get("stud", o["metal"])), true, 0.0204)


# A webbing belt with a metal clasp, the loops it runs through, a strap and D-ring with a short chain on his left hip.
static func _webbing_mesh(c, o: Dictionary) -> ArrayMesh:
	var e: Dictionary = o["webbing"]
	var b := K.Bag.new()
	b.use(c.rule())
	var top: float = c.jeans_top
	var dip := 0.0 if c.demon() else 0.006
	var on := func(q: Vector2, d: float) -> Vector3:
		var a := PI * 0.5 - q.x / 0.17
		return c.torso(top - 0.018 + q.y - dip * maxf(sin(a), 0.0), a, c.jeans_d + c.waist_out + d)
	var tint := Cloth.col(e["col"])
	var edge := Cloth.col(e.get("edge", ""), tint)
	var metal := Cloth.col(e["metal"])
	T.band(b, T.ring(on, Cloth.ROUND, 0.0, 42, 0.0), [[-0.0165, -0.0004, 0.65], [-0.0118, 0.003, 1.0], [-0.0118, 0.003, 1.0, edge], [-0.0088, 0.0031, 1.0, edge], [-0.0088, 0.0031, 1.0],
			[0.0088, 0.0031, 1.0], [0.0088, 0.0031, 1.0, edge], [0.0118, 0.003, 1.0, edge], [0.0118, 0.003, 1.0], [0.0165, -0.0004, 0.65]], tint, Cloth.P_CANVAS, true)
	var cloth := Cloth.col(o["cloth"])
	for x: float in [0.095, -0.095, 0.235, -0.235, 0.39, -0.39, Cloth.ROUND * 0.5]:
		var line := T.run(on, [Vector2(x, 0.0225), Vector2(x, 0.019), Vector2(x, 0.0), Vector2(x, -0.019), Vector2(x, -0.0235)], 0, 0.0034, false)
		line[0][0] = on.call(Vector2(x, 0.021), 0.0)
		line[0][4] = on.call(Vector2(x, -0.022), 0.0)
		T.band(b, line, [[-0.0078, -0.0005, 0.7], [-0.0072, 0.0018, 1.0], [0.0, 0.0021, 1.0], [0.0072, 0.0018, 1.0], [0.0078, -0.0005, 0.7]], cloth, Cloth.P_TWILL, false, true)
	# the clasp: a square plate and the tongue that clicks into it
	var box := func(x0: float, x1: float, hh: float) -> Array:
		var k := 0.0035
		return [Vector2(x0 + k, -hh), Vector2(x1 - k, -hh), Vector2(x1, -hh + k), Vector2(x1, hh - k), Vector2(x1 - k, hh), Vector2(x0 + k, hh), Vector2(x0, hh - k), Vector2(x0, -hh + k)]
	T.plate(b, on, box.call(-0.034, 0.012, 0.021), 0.0052, metal, Cloth.P_METAL, 0.0018, 0.0026)
	T.plate(b, on, box.call(0.008, 0.034, 0.0175), 0.0042, metal.darkened(0.25), Cloth.P_METAL, 0.0015, 0.0026)
	T.plate(b, on, box.call(-0.024, 0.0, 0.0105), 0.0016, metal.darkened(0.5), Cloth.P_METAL, 0.001, 0.0076)
	T.dome(b, on.call(Vector2(0.022, 0.0), 0.0066), T.nrm(on, Vector2(0.022, 0.0)), 0.0055, 0.0028, metal)
	if e.get("ring", false):
		var hips := on_waist(c, 0.036)
		var y := top - 0.034 - dip
		var x := 0.142
		T.band(b, T.run(hips, [Vector2(x, y + 0.004), Vector2(x, y - 0.016), Vector2(x, y - 0.034)], 4, 0.0042), [[-0.0095, -0.0005, 0.7], [-0.0088, 0.002, 1.0], [0.0088, 0.002, 1.0], [0.0095, -0.0005, 0.7]], tint, Cloth.P_CANVAS)
		var ring := []
		for i in 11:
			var a := TAU * i / 10.0
			var q := Vector2(x + 0.0165 * cos(a), y - 0.045 + 0.0165 * minf(sin(a), 0.55))
			ring.append(hips.call(q, 0.0095))
		b.group()
		b.paint(T.shade(metal, 1.0), Cloth.P_METAL)
		b.round_tube(ring, Vector3.UP, 4, func(_t: float) -> float: return 0.0027, false)
		var path := []
		for i in 6:
			var t := i / 5.0
			path.append(hips.call(Vector2(lerpf(x, 0.27, t), lerpf(y - 0.062, y + 0.006, t) - 0.058 * 4.0 * t * (1.0 - t)), 0.0105))
		T.chain(b, path, 0.021, 0.0027, metal.lightened(0.1))
	return b.commit()
