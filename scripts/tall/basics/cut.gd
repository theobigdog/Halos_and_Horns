# The basics' pattern-cutter (Dec 22, RL #5: plain tops and bottoms that go on EVERY body of a team). One adapter over the
# four figures a basic piece may be put on, so cloth.gd builds each garment once:
#   "man"            tall_figure_m.gd (M)          "woman"          tall_figure.gd (F, the C cup, no open neckline)
#   "angel_starter"  starter/angel_body.gd (AB)    "demon_starter"  starter/demon_body.gd (DB: M's figure through DB.bulk)
# `of(kind)` gives the Cut for a body (one each, kept). What it answers, all at rest in model space:
#   torso(y, a, d) / torso_n(y, a)   the clothed torso (a: 0 the left, PI / 2 the front), d off it; its outward normal
#   dip(y, a)                        how far a torso sheet is drawn in under the arms' roots (they lie over it)
#   arm(side, x, phi, d)             the arm from the torso out (phi 0 its top, PI / 2 its front)
#   leg_point / leg_center / leg_ys / KNEE   garment_kit.gd's names, so its trouser legs take a Cut as their `fig`
#   neckline(front, side, back, v)   a line round the neck (Neckline.y(a)) through those heights, `v` deeper in a V in front
#   along(a, y, s)                   the height `s` further up the torso along its surface from y
#   slice(y)                         the outline there, torso and thighs, as radii round AXIS_Z (what loose cloth hangs from)
#   seams                            JEANS_TOP, JEANS_D, WAIST_OUT: where a lower tops out and how far off the body it may stand
# The bare skin a piece shows is the body's own parts, painted by the body's own rules (`put_skin_top`, `put_skin_low`):
#   man, woman: the skin every men's and women's body draws (SKIN below: the woman's neck patch takes no shadows, as her
#   head's neck does); the starters: AB.material / DB.material themselves. Demon starters get their claws and their tail.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const AB = preload("res://scripts/tall/starter/angel_body.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")

const AXIS_Z := -0.012        # the upright axis loose cloth is measured round (x 0)
const NTH := 96               # directions in a slice

static var _cuts := {}

var kind := "man"
var fig: Script = M
var KNEE := Vector3.ZERO
var LEG_TOP := 1.2
var HIP_X := 0.1453
# The seams (measured over every set of each body, Dec 22): most uppers paint the hips themselves, 0-4 mm off the body, and
# hang their coats 8 mm or more off it, so a basic lower lies between. An angel starter's upper ends at 1.285, 11 mm out,
# over a lower that reaches 1.42; a demon starter's lower tops out low (1.285) with its band 14 mm out over the upper's foot.
var jeans_top := 1.395
var jeans_d := 0.0052
var waist_out := 0.0032       # the waistband, further out than that
var _slices := {}
var _lines := {}


static func of(k: String) -> RefCounted:
	if not k in ["man", "woman", "angel_starter", "demon_starter"]:
		k = "man"
	if k == "woman":
		F.use_cup(F.CUP_C)       # (another skin may have left its own cup and neckline set)
		F.use_open(-1.0)
	if not _cuts.has(k):
		var c = load("res://scripts/tall/basics/cut.gd").new()
		c.kind = k
		c.fig = {"man": M, "woman": F, "angel_starter": AB, "demon_starter": M}[k]
		c.KNEE = c.fig.KNEE
		c.HIP_X = c.fig.HIP_X
		match k:
			"woman":
				c.jeans_top = 1.345
			"angel_starter":
				c.jeans_top = 1.325
				c.jeans_d = 0.0035
				c.waist_out = 0.0014
			"demon_starter":
				c.jeans_top = DB.WAIST_HI + 0.004
				c.jeans_d = 0.0075
				c.waist_out = 0.0045
		_cuts[k] = c
	return _cuts[k]


# The body this skeleton is getting (Characters says).
static func on(sk: Skeleton3D) -> RefCounted:
	return of(str(sk.get_meta("hh_body", "man")))


# Whether the top being built bares the collarbones (F.use_bones, M.use_bones): the body it lies on is another shape then,
# so what is measured and kept here is kept apart.
func bared() -> bool:
	return F._bones > 0.0 if kind == "woman" else M._bones > 0.0


func demon() -> bool:
	return kind == "demon_starter"


func rule() -> Callable:
	return AB.rule() if kind == "angel_starter" else (F.rule() if kind == "woman" else M.rule())


# ---------------------------------------------------------------- the surface

func torso(y: float, a: float, d := 0.0) -> Vector3:
	match kind:
		"demon_starter":
			return DB.tp(y, a, d)
		"angel_starter":
			return AB.torso_out(y, a, d)
	return fig.torso_out(y, a, d, 1.0)


func torso_n(y: float, a: float) -> Vector3:
	if kind == "demon_starter":
		return DB.tn(y, a)
	return fig.torso_normal(y, a, 1.0)


func dip(y: float, a: float) -> float:
	return fig._root_dip(y, a)


func arm(side: float, x: float, phi: float, d := 0.0) -> Vector3:
	return DB.ap(side, x, phi, d) if kind == "demon_starter" else fig.arm_point(side, x, phi, d)


func arm_c(side: float, x: float) -> Vector3:
	return DB.bulk(M.arm_center(side, x)) if kind == "demon_starter" else fig.arm_center(side, x)


func leg_point(side: float, y: float, a: float, d := 0.0) -> Vector3:
	return DB.lp(side, y, a, d) if kind == "demon_starter" else fig.leg_point(side, y, a, d)


func leg_center(side: float, y: float) -> Vector3:
	return DB.leg_c(side, y) if kind == "demon_starter" else fig.leg_center(side, y)


func leg_ys(y0: float, y1: float) -> Array:
	return fig.leg_ys(y0, y1)


func neck_zc(y: float) -> float:
	return DB.zc(y) if kind == "demon_starter" else fig.neck_zc(y)


func neck_r(y: float) -> float:
	return K.curve(fig.NECK, y) * (DB.NECK_K if kind == "demon_starter" else 1.0)


# torso()'s angle where the torso is `x` across at y, in front (or behind).
func a_at(y: float, x: float, behind := false) -> float:
	var lo := 0.0            # his left
	var hi := PI             # his right
	for i in 18:
		var mid := (lo + hi) * 0.5
		if torso(y, -mid if behind else mid).x > x:
			lo = mid
		else:
			hi = mid
	var a := (lo + hi) * 0.5
	return -a if behind else a


# The height `s` along the surface up from y on column a (down for s < 0).
func along(a: float, y: float, s: float) -> float:
	var st := signf(s) * 0.002
	var left := absf(s)
	var p := torso(y, a)
	for i in 60:
		if left <= 0.0:
			break
		var y2 := clampf(y + st, 1.0, 1.955)
		var q := torso(y2, a)
		var l := maxf(q.distance_to(p), 1e-6)
		if l >= left:
			return lerpf(y, y2, left / l)
		left -= l
		y = y2
		p = q
	return y


# A line round the neck: Neckline.y(a) for torso()'s angle a.
class Neckline:
	var ys := PackedFloat32Array()      # 72 round, from a = 0

	func y(a: float) -> float:
		var f := fposmod(a, TAU) / TAU * ys.size()
		var i := int(f) % ys.size()
		return lerpf(ys[i], ys[(i + 1) % ys.size()], f - floorf(f))


# Heights in front, at the sides and behind, with `v` more in front in a V (0: round).
func neckline(front := 1.85, side := 1.897, back := 1.886, v := 0.0) -> Neckline:
	var key := "%.4f %.4f %.4f %.4f" % [front, side, back, v]
	if _lines.has(key):
		return _lines[key]
	var n := Neckline.new()
	for i in 72:
		var s := sin(TAU * i / 72.0)
		var y := side + (front - side) * pow(maxf(s, 0.0), 1.6) + (back - side) * pow(maxf(-s, 0.0), 1.3)
		if s > 0.0:
			y -= v * maxf(1.0 - absf(cos(TAU * i / 72.0)) / 0.5, 0.0)
		n.ys.append(y)
	_lines[key] = n
	return n


# The outline at height y as radii in NTH directions round (0, AXIS_Z) (0 straight ahead, on toward the left): the torso,
# and under 1.2 the thighs too, `extra` off them; and the same outline's hull (what a cloth pulled round it follows).
func slice(y: float) -> Array:
	var key := roundi(y * 2000.0) + (1000000 if bared() else 0)
	if _slices.has(key):
		return _slices[key]
	var polys := []
	var ring := PackedVector2Array()
	for j in 72:
		var p := torso(y, TAU * j / 72.0)
		ring.append(Vector2(p.x, p.z - AXIS_Z))
	polys.append(ring)
	if y < 1.2:
		for side: float in [-1.0, 1.0]:
			var lr := PackedVector2Array()
			for j in 32:
				var p := leg_point(side, y, TAU * j / 32.0)
				lr.append(Vector2(p.x, p.z - AXIS_Z))
			polys.append(lr)
	var all := PackedVector2Array()
	for pl in polys:
		all.append_array(pl)
	var hull := Geometry2D.convex_hull(all)
	var out := [_rays(polys), _rays([hull])]
	_slices[key] = out
	return out


# The furthest each direction's ray meets the outlines.
static func _rays(polys: Array) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(NTH)
	for pl: PackedVector2Array in polys:
		var n := pl.size()
		for i in n:
			var p := pl[i]
			var q := pl[(i + 1) % n]
			var a0 := atan2(p.x, p.y)
			var da := wrapf(atan2(q.x, q.y) - a0, -PI, PI)
			var lo := minf(a0, a0 + da) / TAU * NTH
			var hi := maxf(a0, a0 + da) / TAU * NTH
			for k in range(ceili(lo - 0.001), floori(hi + 0.001) + 1):
				var th := TAU * k / NTH
				var u := Vector2(sin(th), cos(th))
				var e := q - p
				var den := u.cross(e)
				if absf(den) < 1e-9:
					continue
				r[posmod(k, NTH)] = maxf(r[posmod(k, NTH)], p.cross(e) / den)
	return r


# The body's own shading normals on its arm (the arm's root lies on the torso: cloth over the join takes these, so no line
# shows there): a table over x (0.13 .. 0.42) and `sides` round, read with arm_nrm().
func arm_table(side: float, sides: int) -> Array:
	var key := "arm %d %d %s" % [int(side), sides, bared()]
	if _lines.has(key):
		return _lines[key]
	var b := K.Bag.new()
	b.use(rule())
	var m: ArrayMesh
	if kind == "angel_starter":
		AB.arm_tube(b, side, AB.ARM_X0, 0.42, func(_x: float, _p: float) -> float: return 0.0, sides, false)
		m = AB.true_normals(b, b.commit())
	else:
		fig.arm_tube(b, side, fig.ARM_X0, 0.42, 0.0, sides, false)
		m = DB.bulked(b) if demon() else fig.true_normals(b, b.commit())
	_lines[key] = [fig.arm_xs(fig.ARM_X0, 0.42), m.surface_get_arrays(0)[Mesh.ARRAY_NORMAL], sides]
	return _lines[key]


static func arm_nrm(table: Array, x: float, j: int) -> Vector3:
	var xs: Array = table[0]
	var nv: PackedVector3Array = table[1]
	var i := 0
	while i < xs.size() - 2 and float(xs[i + 1]) < x:
		i += 1
	var t := clampf((x - float(xs[i])) / maxf(float(xs[i + 1]) - float(xs[i]), 1e-6), 0.0, 1.0)
	return nv[i * int(table[2]) + j].lerp(nv[(i + 1) * int(table[2]) + j], t).normalized()


# The hips' shell `d` off the body from the crotch to y1 (`segs` round), into the bag as the body builds its own (a demon
# starter's is moved onto its body here). Returns the bag's first new vertex.
func hips(b, d: float, y1: float, segs := 48) -> int:
	var at: int = b.v.size()
	if kind == "angel_starter":
		AB.torso_garment(b, AB.CROTCH_Y, y1, segs, func(_p: Vector3, _y: float, _a: float) -> Vector2: return Vector2(d, -1.0))
	else:
		fig.torso(b, segs, 0.0 if demon() else 1.0, d, fig.CROTCH_Y, y1, false)
		if demon():
			for i in range(at, b.v.size()):
				b.v[i] = DB.bulk(b.v[i])
	return at


# ---------------------------------------------------------------- the bare skin

# An upper's skin: up the neck from just under `nl`, the arms from `sleeve_x` out (from a little inside the sleeve) and the
# hands. The rest of the body is under cloth, and left out: nothing can come through.
func put_skin_top(sk: Skeleton3D, prefix: String, skin_hex: String, nl: Neckline, sleeve_x: float) -> void:
	var b := K.Bag.new()
	# (a long sleeve's cuff is snug: nothing to see far up it)
	var x0 := maxf(sleeve_x - (0.075 if sleeve_x < 0.9 else 0.015), fig.ARM_X0)
	match kind:
		"man":
			_man_neck(b, nl)
			for side: float in [-1.0, 1.0]:
				b.group()
				M.arm_tube(b, side, x0, 0.985, 0.0, 22, false)
				b.group()
				M.hand(b, side)
			_put_skin(sk, prefix + "Skin", _drop(M.true_normals(b, b.commit()), nl), "man", skin_hex)
		"woman":
			b.use(F.rule())
			b.paint(Color.WHITE, 0.0)
			F.torso(b, 38, 1.0, 0.0, 1.82, F.TOP_Y, false)
			_put_skin(sk, prefix + "Bare", _drop(F.true_normals(b, b.commit(), true), nl), "woman_neck", skin_hex)
			b = K.Bag.new()
			b.use(F.rule())
			b.paint(Color.WHITE, 0.0)
			for side: float in [-1.0, 1.0]:
				b.group()
				F.arm_tube(b, side, x0, 0.985, 0.0, 20, false)
				b.group()
				F.hand(b, side)
			_put_skin(sk, prefix + "Skin", F.true_normals(b, b.commit()), "woman", skin_hex)
		"angel_starter":
			b.use(AB.rule())
			b.group()
			b.paint(Color.WHITE, AB.P_SKIN)
			var bare := func(_p: Vector3, _y := 0.0, _a := 0.0) -> Vector2: return Vector2(0.0, 1.0)
			AB.torso_garment(b, 1.8, AB.TOP_Y, 40, bare)
			for side: float in [-1.0, 1.0]:
				b.group()
				AB.arm_garment(b, side, x0, 0.985, 18, bare)
				b.group()
				AB.hand(b, side)
			K.put(sk, prefix + "Skin", _drop(AB.true_normals(b, b.commit()), nl), AB.material("basics", skin_hex))
		"demon_starter":
			b.use(M.rule())
			b.group()
			b.paint(Color(1, 1, 1, 0.6), DB.P_SKIN)      # (0.6: plain skin, none of the four sets' own paint)
			M.torso(b, 40, 0.0, 0.0, 1.82, M.TOP_Y, false)
			for side: float in [-1.0, 1.0]:
				b.group()
				b.paint(Color(1, 1, 1, 0.6), DB.P_SKIN)
				M.arm_tube(b, side, x0, 0.985, 0.0, 22, false)
				DB.hand(b, side)
			K.put(sk, prefix + "Skin", _drop(DB.bulked(b), nl), DB.material({}, skin_hex, 0))


func _man_neck(b, _nl: Neckline) -> void:
	b.use(M.rule())
	b.paint(Color.WHITE, 0.0)
	M.torso(b, 40, 0.0, 0.0, 1.82, M.TOP_Y, false)


# The torso's triangles well under the cloth, left out (the arms' and hands' stay).
func _drop(m: ArrayMesh, nl: Neckline) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var keep := PackedByteArray()
	keep.resize(v.size())
	for i in v.size():
		var p := v[i]
		# (and nothing past the collar on the shoulders, where the cloth slopes under the bare shoulder's line)
		var ok := absf(p.x) > 0.24
		if not ok and absf(p.x) < 0.15:
			var a := atan2(p.z - neck_zc(p.y), p.x)
			ok = p.y > nl.y(a) - 0.05
		keep[i] = 1 if ok else 0
	var out := PackedInt32Array()
	for t in idx.size() / 3:
		if keep[idx[t * 3]] + keep[idx[t * 3 + 1]] + keep[idx[t * 3 + 2]] > 0:
			out.append_array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
	arr[Mesh.ARRAY_INDEX] = out
	return packed(arr)


# A lower's skin: the legs from y_top down to y_bot (socks cover the rest; 0: to the ankle); the feet if they are bare; a demon starter's tail with them.
func put_skin_low(sk: Skeleton3D, prefix: String, skin_hex: String, y_top: float, feet: bool, tail: bool, y_bot := 0.0) -> void:
	var b := K.Bag.new()
	y_bot = maxf(y_bot, fig.LEG_BOT)
	if kind == "demon_starter":
		b.use(M.rule())
		if y_top > 0.0:
			for side: float in [-1.0, 1.0]:
				b.group()
				b.paint(Color(1, 1, 1, 0.5), DB.P_SKIN)
				var rings := []
				for y: float in M.leg_ys(y_top, y_bot):
					var ring := []
					for j in 20:
						ring.append(M.leg_point(side, y, TAU * j / 20.0))
					rings.append(ring)
				b.tube(rings, false)
		var nb: int = b.v.size()
		if feet:
			for side: float in [-1.0, 1.0]:
				DB.foot(b, side)
		if tail:
			DB.tail(b)
		if b.v.size() > 0:
			K.put(sk, prefix + "Skin", DB.bulked(b, 0, nb), DB.material({}, skin_hex, 0))
		return
	if y_top <= 0.0:
		return
	b.use(rule())
	b.paint(Color.WHITE, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		if kind == "angel_starter":
			AB.leg_tube(b, side, y_top, y_bot, func(_y: float, _a: float) -> float: return 0.0, 18, false)
		else:
			fig.leg_tube(b, side, y_top, y_bot, 0.0, 20, false)
		if feet:
			b.group()
			fig.foot(b, side)
	if kind == "angel_starter":
		K.put(sk, prefix + "Skin", b.commit(), AB.material("basics", skin_hex))
	else:
		_put_skin(sk, prefix + "Skin", b.commit(), kind, skin_hex)


static func packed(arr: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# The men's and women's skin, as their bodies draw it (boop.gd's and season_spring.gd's: the uniform a plain Color, as every
# head's is, so the neck matches).
static func skin_mat(who: String, skin_hex: String) -> ShaderMaterial:
	return skin_mat_of(who, Color(skin_hex))


# `who`: "man" or "woman", with "_bones" (a neckline that bares the collarbones: their shade), "_neck" (the woman's: no
# shadows) or "_tail" (a glossier skin; vertex colours that aren't
# white show as they are: the tail's tip). `value`: the colour as a head's own shader holds it (a Color or a Vector3; fit.gd).
static func skin_mat_of(who: String, value) -> ShaderMaterial:
	var flat := who.ends_with("_neck")
	var bones := who.contains("_bones")
	return K.material("basics_skin_" + who,
			"shader_type spatial;\nrender_mode diffuse_burley%s;\n#define WOMAN %d\n#define TAIL %d\n#define BONES %d\n" % [", shadows_disabled" if flat else "",
			1 if who.begins_with("woman") else 0, 1 if who.ends_with("_tail") else 0, 1 if bones else 0] + (M.bone_code() if bones else "") + SKIN, {"skin_col": value})


# A mesh of bare skin (fit.gd finds it by its meta).
func _put_skin(sk: Skeleton3D, name: String, m: ArrayMesh, who: String, skin_hex: String) -> void:
	K.put(sk, name, m, skin_mat(who, skin_hex)).set_meta("basics_skin", who)


const SKIN := """
uniform vec3 skin_col;
varying vec3 rp;
varying vec3 vc;
void vertex() { rp = CUSTOM0.xyz; vc = COLOR.rgb; }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float ax = abs(rp.x);
#if WOMAN
	vec3 c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
	vec3 back = mix(skin_col * vec3(0.55, 0.28, 0.16) * 0.45, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, ax)));
	RIM = 0.2;
#else
	vec3 c = skin_col * (0.97 + 0.05 * n3(rp * 120.0));
	vec3 back = skin_col * vec3(0.55, 0.22, 0.16) * 0.3;
	RIM = 0.15;
#endif
#if BONES && WOMAN
	c *= bone_ao(rp);
#elif BONES
	c *= bone_ao_m(rp);
#endif
	// (warmth where the skin is thin: knuckles, elbows, knees)
	c = mix(c, c * vec3(1.03, 0.9, 0.86), 0.5 * smoothstep(1.06, 1.09, ax) * step(rp.y, 1.83) * step(1.7, rp.y));
	c = mix(c, c * vec3(1.03, 0.92, 0.89), 0.3 * exp(-pow(abs((ax - 0.63) / 0.03), 2.0)) * step(1.7, rp.y));
	c = mix(c, c * vec3(1.03, 0.92, 0.89), 0.35 * exp(-pow(abs((rp.y - 0.62) / 0.04), 2.0)));
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
#if TAIL
	float own = 1.0 - step(0.97, min(vc.r, min(vc.g, vc.b)));
	ALBEDO = mix(ALBEDO, pow(max(vc, vec3(0.0)), vec3(2.2)), own);
	back *= 1.0 - own;
	ROUGHNESS = 0.42;
#endif
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM_TINT = 0.5;
}
"""
