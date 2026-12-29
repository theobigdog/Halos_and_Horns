# The Squirrel Angel's head (the Squirrel Angel / Skunk Demon pair, Dec 10: Ted's "A squirrel angel and a matching skunk
# demon for mr squirrel tail and his wife", a tribute to a friend who DJs: a nod through theme and props, never a
# portrait), the one shader every part of him is painted with, his glasses' lenses and his crown. An ORIGINAL design:
#   - (Dec 15, Ted: "his head is a little too round for a squirrel, and the neck should flow more into the head, rather
#     than the head suddenly bulging out, and his muzzle needs to be extended out slightly as well. His head should end
#     up almost an 'ovaloid' kind of shape. Overall, the skull just needs work") the skull REBUILT from a red squirrel's
#     proportions: the skull is about 46-55 mm long, 27-32 mm across the cheekbones and ~20 mm high, the snout about a
#     third of its length, eyes high on the sides where the braincase meets the snout, ears on the back of the crown,
#     and the neck entering under the back of the skull with no step (a squirrel's thick furred neck). In fur and
#     stylized: an egg about 1 : 0.7 : 0.62 (long : wide : high), its broad end the braincase, tapering down a longer
#     snout to the nose. Low and long: the braincase is tipped down toward the back (BRAIN_TILT), so ONE gently convex line
#     runs from the brow over the crown and down the nape into the neck, no bump behind the ears (the neck's top is buried
#     in the skull and rounded, and blends in softer at the back: K_NAPE); the throat curves down into the neck from the
#     jaw. Every number in sdf() is a first guess, tuned on renders and side silhouettes.
#     The surface is ONE signed-distance shape (sdf(): braincase, snout, cheek pads, jaw, neck, smooth-unioned), met
#     by rays from one middle (C) so the mesh is one seamless shell from the collarbones to the nose (the neck is the
#     shell's own lower part now, skinned from the body's neck up to the head bone: _shell_w);
#   - big dark glossy eyes with a cream ring round each; a cheeky smile curling up at the corners and two buck teeth;
#   - tall tufted ears (dark tufts of fur off their tips), pink-tan inside; whiskers (all kept as they were);
#   - round black glasses (lenses: their own see-through material);
#   - (Dec 13: "His head should be larger") everything is BUILT at the old size in design space and drawn GROW times
#     bigger about GROW_PIVOT (grow(): only the drawn points move, CUSTOM0 keeps the built ones, so every mask in the
#     shader is measured in design space). Since Dec 15 the growth is uniform (no easing up the neck): sdf() is written
#     in drawn (model) space and the rays are cast in design space through grow();
#   - the acorn halo (squirrel_angel_acorn.gd, a crown of its own since Dec 13) is drawn from halo_mesh() here.
# Fur (body, head, locks, the tail) is drawn in the shader from the REST position and the rest normal (CUSTOM1, from
# HH.finish): strands along a flow, clumps, a soft sheen at the edges; russet with a cream belly. Lattice noise uses
# an integer hash (never the sin hash). Model space at rest (tall_kit.gd: +Z his front, +X his left), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const HH = preload("res://scripts/tall/hellhound_head.gd")

# The head's middle (every part of the shell contains it).
const C := Vector3(0.0, 2.08, 0.03)

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#b5582a", "fur": "#b5582a", "fur_dark": "#6a2c12", "fur_tip": "#e79a5c", "sheen": "#f6c28e",
	"cream": "#f4e4c6", "cream_dark": "#d8bc94",
	"nose": "#5a3330", "eye": "#140c09", "iris": "#4a2a14", "mouth": "#3a1a14", "tooth": "#f6ecd6",
	"claw": "#3a2820", "claw_tip": "#a08a78", "pad": "#4c3430", "ear_in": "#d9a08a",
	"gold": "#f4c55a", "gold_dark": "#94621a", "dark": "#18161b", "cup": "#ff7a14", "silver": "#d2d6dc",
	# (Dec 15) the House DJ clothes: the black camp shirt, its Dutch-orange records (and the joggers' piping, the tee's
	# label), the tee, the charcoal joggers
	"shirt": "#1c1b20", "rec": "#ff7a14", "tee": "#dedbd3", "jog": "#34343a",
}

# Part ids (CUSTOM0.w)
const P_FUR := 0.0        # the body's own shell
const P_FACE := 1.0       # the head's shell
const P_NOSE := 2.0
const P_EYE := 3.0
const P_TOOTH := 4.0
const P_CLAW := 5.0       # UV.y along it
const P_GOLD := 7.0       # COLOR.g 1: an acorn cap's scales
const P_DARK := 9.0       # black: the glasses, the headphones' band and cushions, whiskers
const P_EAR := 10.0       # UV.x round it: the front quarter its pink inside
const P_LOCK := 11.0      # a lock of fur: COLOR.rgb its direction, COLOR.a its tone (0 russet, 0.5 dark, 1 cream)
const P_PAD := 12.0
const P_CUP := 13.0       # the headphones' orange cups
const P_SILVER := 14.0
const P_TAIL := 15.0      # the tail's shell: COLOR.rgb along it, COLOR.a a tuft's crest (frosted)
const P_CLOTH := 16.0     # his clothes (Dec 15): COLOR.a the piece (1 the shirt's body, 0.8 its sleeves, 0.7 its collar,
                          # placket and hem, 0.6 the joggers, 0.4 ribbed knit, 0.2 the tee); on the joggers COLOR.r is
                          # metres from the outside seam x STRIPE_K (1: none near: the piping); ribbed: UV.x round the
                          # band, COLOR.b its ribs / 400, COLOR.g 0 charcoal / 0.5 the tee's white

const STRIPE_K := 8.0
const GROW := 1.18        # the head drawn this much bigger than it is built (Dec 13), uniformly (Dec 15)
const GROW_PIVOT_Y := 1.975   # about this point in his neck
# (the crowns' measure of the head they were made for: the round head's hull before Dec 15, [top, half width], so a
# crown keeps its size on every other head)
const OWN_HULL_W := 0.1211

const EYE_DIR := Vector3(0.56, 0.2, 0.8)
const EYE_R := 0.021
const EYE_SINK := 0.009
const MOUTH_DY := -0.025      # the mouth's middle below the nose's

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial) -> void:
	K.put(sk, "SquirrelAngel_Head", head_mesh(), mat)
	var lm := K.put(sk, "SquirrelAngel_Lenses", lens_mesh(), lens_material())
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	head_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["head_pts"] as PackedVector3Array):
		if p.y > C.y + 0.07:
			out.append(to_bone * grow(p))
	_cache["hull"] = out
	return out


# ---------------- growing it (Dec 13) ----------------

static func grow_pivot() -> Vector3:
	return Vector3(0.0, GROW_PIVOT_Y, M.neck_zc(GROW_PIVOT_Y))


static func grow(p: Vector3) -> Vector3:
	var pv := grow_pivot()
	return pv + (p - pv) * GROW


# Skin weights for the shell (built points): the body's own neck weights low down (so it bends with the chest as every
# man's neck does, and fits any man's torso), all the head bone from the jaw up.
static func _shell_w(p: Vector3) -> Dictionary:
	var q := grow(p)
	var hd := smoothstep(1.945, 2.03, q.y)
	if hd >= 0.999:
		return {"head": 1.0}
	var w: Dictionary = M.body_weights(q)
	var out := {}
	for k in w:
		out[k] = float(w[k]) * (1.0 - hd)
	out["head"] = float(out.get("head", 0.0)) + hd
	if out.size() > 4:
		var ks := out.keys()
		ks.sort_custom(func(x, y): return out[x] > out[y])
		var keep := {}
		var s := 0.0
		for i in 4:
			keep[ks[i]] = out[ks[i]]
			s += out[ks[i]]
		for k in keep:
			keep[k] /= s
		return keep
	return out


# A built mesh drawn grown: only ARRAY_VERTEX moves (CUSTOM0 keeps the built points the shader measures from).
static func _grown(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vv.size():
		vv[i] = grow(vv[i])
	arr[Mesh.ARRAY_VERTEX] = vv
	var fmt := 0
	var shifts := [Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT]
	for c in 2:
		if arr[Mesh.ARRAY_CUSTOM0 + c] != null:
			fmt |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << int(shifts[c])
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# ---------------- the head's surface ----------------

# ---- the shape, in DRAWN (model) space: metres-ish at the figure's scale, +Z his front, the head's bone at rest ----
# The braincase: the egg's broad end. Low and long, as a squirrel's is, its long axis tipped down toward the back by
# BRAIN_TILT, so the crown runs on over the back of the head and down into the nape in one long line (no bump behind
# the ears: the coordinator's look at the Dec 15 rebuild, "the back of the head is a big round dome that overhangs").
const BRAIN_C := Vector3(0.0, 2.132, -0.004)
const BRAIN_R := Vector3(0.101, 0.094, 0.116)
const BRAIN_TILT := 0.5     # radians (about 29 degrees)
# The snout: a round cone from under the brow down and forward to the nose (narrowed across by SNOUT_X).
const SNOUT_A := Vector3(0.0, 2.122, 0.03)
const SNOUT_RA := 0.08
const SNOUT_B := Vector3(0.0, 2.086, 0.19)
const SNOUT_RB := 0.042
const SNOUT_X := 0.9
# The cheek pads (a squirrel's full cheeks, widest under and behind the eyes) and the jaw under the snout.
const CHEEK_C := Vector3(0.064, 2.064, 0.04)
const CHEEK_R := Vector3(0.073, 0.06, 0.076)
const JAW_C := Vector3(0.0, 2.034, 0.1)
const JAW_R := Vector3(0.062, 0.04, 0.1)
# The neck: the men's neck (thickened as the hound's, HH.neck_r) up into the head, leaning back under the braincase.
const NECK_BOT := 1.836
const NECK_TOP := 2.12     # (its top buried in the skull and rounded off: a flat cap's rim made a point at the nape)
const NECK_LEAN := 0.016    # (the neck's top leans back a little, up under the low back of the skull)
const NECK_TOP_R := 0.076   # (the neck narrows a little under the head across, so the cheeks and jaw still read in front)
const NECK_DEEP := 1.2      # (... but its back half stays deep at its top, so the nape fills up to the skull's back; the throat
                            # side narrows to 0.9 as before)
# How softly each joins the rest (the bigger, the more it flows).
const K_SNOUT := 0.055
const K_CHEEK := 0.035
const K_JAW := 0.04
const K_NECK := 0.07       # (at the throat, as before ...)
const K_NAPE := 0.08       # (... and softer at the back, so the nape runs into the skull with no corner)


static func _sd_ell(p: Vector3, c: Vector3, r: Vector3) -> float:
	var q := p - c
	var k0 := (q / r).length()
	var k1 := (q / (r * r)).length()
	return k0 * (k0 - 1.0) / maxf(k1, 1e-6)


# A cone with round ends (radius ra at a, rb at b).
static func _sd_round_cone(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var ba := b - a
	var l2 := ba.dot(ba)
	var rr := ra - rb
	var a2 := l2 - rr * rr
	var il2 := 1.0 / l2
	var pa := p - a
	var y := pa.dot(ba)
	var z := y - l2
	var xv := pa * l2 - ba * y
	var x2 := xv.dot(xv)
	var y2 := y * y * l2
	var z2 := z * z * l2
	var k := signf(rr) * rr * rr * x2
	if signf(z) * a2 * z2 > k:
		return sqrt(x2 + z2) * il2 - rb
	if signf(y) * a2 * y2 < k:
		return sqrt(x2 + y2) * il2 - ra
	return (sqrt(x2 * a2 * il2) + y * rr) * il2 - ra


static func _smin(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


static func neck_zc(y: float) -> float:
	return M.neck_zc(clampf(y, 1.84, 2.04)) - NECK_LEAN * smoothstep(1.95, 2.08, y)


static func _sd_neck(p: Vector3) -> float:
	var r := lerpf(HH.neck_r(minf(p.y, 1.97)), NECK_TOP_R, smoothstep(1.94, 2.04, p.y))
	var zz := p.z - neck_zc(p.y)
	var d := Vector2(p.x, zz / lerpf(1.05, NECK_DEEP if zz < 0.0 else 0.9, smoothstep(1.95, 2.06, p.y))).length() - r
	return -_smin(-maxf(d, NECK_BOT - p.y), -(p.y - NECK_TOP), 0.05)


# The head and neck as one signed distance (drawn space; negative inside).
static func sdf(p: Vector3) -> float:
	var q := p - BRAIN_C
	var ct := cos(BRAIN_TILT)
	var st := sin(BRAIN_TILT)
	var d := _sd_ell(Vector3(q.x, q.y * ct - q.z * st, q.z * ct + q.y * st), Vector3.ZERO, BRAIN_R)
	var ps := Vector3(p.x / SNOUT_X, p.y, p.z)
	d = _smin(d, _sd_round_cone(ps, SNOUT_A, SNOUT_B, SNOUT_RA, SNOUT_RB) * SNOUT_X, K_SNOUT)
	var pc := Vector3(absf(p.x), p.y, p.z)
	d = _smin(d, _sd_ell(pc, CHEEK_C, CHEEK_R), K_CHEEK)
	d = _smin(d, _sd_ell(p, JAW_C, JAW_R), K_JAW)
	d = _smin(d, _sd_neck(p), lerpf(K_NECK, K_NAPE, smoothstep(0.02, -0.05, p.z - neck_zc(p.y))))
	return d


# How far from C (design space) along d the surface lies: the OUTERMOST crossing, found by marching in from outside
# (sphere tracing on sdf, in drawn units, so a step of s drawn is s / GROW in design), then halving the last step.
const T_MAX := 0.36

static func _radius(d: Vector3) -> float:
	var t := T_MAX
	var prev := T_MAX
	var guard := 0
	while t > 0.0 and guard < 200:
		guard += 1
		var s := sdf(grow(C + d * t))
		if s <= 0.0:
			break
		prev = t
		t -= maxf(s * 0.85 / GROW, 0.0015)
	if t <= 0.0:
		return 0.01
	var lo := t        # inside
	var hi := prev     # outside
	for i in 16:
		var m := (lo + hi) * 0.5
		if sdf(grow(C + d * m)) <= 0.0:
			lo = m
		else:
			hi = m
	return (lo + hi) * 0.5


static func surf(d: Vector3) -> Vector3:
	return C + d * _radius(d)


static func normal_at(d: Vector3) -> Vector3:
	var u := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
	var v := d.cross(u).normalized()
	var e := 0.01
	var a := surf((d + u * e).normalized()) - surf((d - u * e).normalized())
	var bb := surf((d + v * e).normalized()) - surf((d - v * e).normalized())
	var n := a.cross(bb).normalized()
	return -n if n.dot(d) < 0.0 else n


# The front-facing surface point at (x, y) from C.
static func surf_xy(x: float, y: float) -> Vector3:
	var z := 0.12
	for i in 8:
		var r := _radius(Vector3(x, y, z).normalized())
		z = sqrt(maxf(r * r - x * x - y * y, 1e-6))
	return C + Vector3(x, y, z)


static func eye_axis(s: float) -> Vector3:
	return normal_at(Vector3(EYE_DIR.x * s, EYE_DIR.y, EYE_DIR.z).normalized())


static func eye_center(s: float) -> Vector3:
	var d := Vector3(EYE_DIR.x * s, EYE_DIR.y, EYE_DIR.z).normalized()
	return surf(d) - eye_axis(s) * EYE_SINK


static func nose_point() -> Vector3:
	return surf_xy(0.0, -0.012) + Vector3(0.0, 0.0, 0.003)


static func mouth_y() -> float:
	return nose_point().y - C.y + MOUTH_DY


# ---------------- the mesh ----------------

const ROWS := 66
const COLS := 72


static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	# the shell, head and neck in one: rows from straight down the neck (th 0) up over the crown (th PI), columns round
	# from his front; denser over the face (the eyes' band, the snout and mouth) and round the front
	b.use(_shell_w)
	b.paint(Color(0, 0, 0, 1), P_FACE)
	var ths := HH.spread(ROWS, 0.0, PI, func(th: float) -> float:
		return 0.75 + 0.5 * smoothstep(0.5, 0.9, th) + 2.4 * exp(-pow((th - 1.78) / 0.2, 2.0)) \
				+ 2.0 * exp(-pow((th - 1.38) / 0.2, 2.0)))
	var phs := HH.spread(COLS, -PI, PI, func(ph: float) -> float:
		return 1.0 + 3.0 * exp(-pow(ph / 0.55, 2.0)))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in COLS:
			var ph: float = phs[j]
			var p := surf(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)))
			row.append(p)
			pts.append(p)
		rows.append(row)
	HH.grid_col(b, rows, [], func(p: Vector3) -> Vector3: return p - C, true)
	_cache["head_pts"] = pts
	b.use(K.HEAD)
	for s: float in [-1.0, 1.0]:
		_ear(b, s)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_EYE)
		var ec := eye_center(s)
		HH.blob_fixed(b, ec, 12, 16, func(d: Vector3) -> Vector3: return d * EYE_R)
		_cheek_locks(b, s)
		_whiskers(b, s)
	_nose(b)
	_teeth(b)
	_glasses(b)
	_cache["head"] = _grown(HH.finish(b.commit()))
	return _cache["head"]


# The nose: a small rounded triangle of rosy-brown leather on the end of the muzzle, wider at the top.
static func _nose(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_NOSE)
	HH.blob_fixed(b, nose_point(), 8, 14, func(d: Vector3) -> Vector3:
		return d * Vector3(0.0165 * (0.72 + 0.32 * (d.y * 0.5 + 0.5)), 0.0105, 0.0095))


# Two buck teeth under the middle of his smile.
static func _teeth(b) -> void:
	var my := mouth_y()
	for s: float in [-1.0, 1.0]:
		var c := surf_xy(0.0058 * s, my - 0.0095) + Vector3(0.0, 0.0, -0.0008)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_TOOTH)
		HH.blob_fixed(b, c, 6, 10, func(d: Vector3) -> Vector3:
			var sq := Vector3(d.x, signf(d.y) * pow(absf(d.y), 0.6), d.z)
			return sq * Vector3(0.0054, 0.0092, 0.0036))


# A tall ear standing up off the top corner of his skull: rounded to a point, thick at the root, its front cupped
# (pink-tan inside: the shader's, by UV.x), a dark tuft of fur off its tip.
static func _ear(b, s: float) -> void:
	var de := Vector3(0.5 * s, 0.82, -0.2).normalized()
	var root := surf(de) - normal_at(de) * 0.014
	var ed := Vector3(0.26 * s, 1.0, -0.1).normalized()
	var side := Vector3(s, 0.0, 0.0)
	var pts := [root, root + ed * 0.035, root + ed * 0.07 + side * 0.004, root + ed * 0.098 + side * 0.01]
	var path := K.spline(pts, 12)
	var cnt := path.size()
	var fwd := Vector3(0.4 * s, 0.0, 1.0).normalized()
	b.group()
	b.paint(Color(0, 0, 0, 1), P_EAR)
	b.sweep(path, fwd, 16, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 16.0
		var w := 0.043 * pow(sin(PI * (0.25 + 0.75 * t)), 0.7) + 0.0008
		var th := 0.0115 * (1.0 - 0.6 * t) + 0.0008
		var y := th * sin(a)
		if sin(a) > 0.0:
			y = th * 0.45 * sin(a) - th * 0.6 * (1.0 - cos(a) * cos(a)) * (1.0 - t * 0.5)
		return Vector2(cos(a) * w, y), true)
	# the tuft: dark locks off the tip, up and a little out
	var tipp: Vector3 = path[cnt - 1]
	for k in 5:
		var u := float(k) / 4.0 - 0.5
		var r0 := tipp - ed * (0.012 + 0.008 * absf(u)) + side * u * 0.012
		var dir := (ed + side * (0.2 + u * 0.5) - fwd * 0.1).normalized()
		var L := 0.05 - 0.018 * absf(u)
		HH.lock(b, [r0, r0 + dir * L * 0.4, r0 + dir * L * 0.75 + side * 0.004, r0 + dir * L + side * 0.008 - fwd * 0.004],
				fwd, 0.0085, 0.003, 0.5, P_LOCK, 6, 6)


# Fluffy cream tufts off his cheeks, swept out and back.
static func _cheek_locks(b, s: float) -> void:
	for k in 4:
		var u := float(k) / 3.0 - 0.5
		var d := Vector3(0.95 * s, -0.36 + u * 0.22, 0.02 - u * 0.12).normalized()
		var n := normal_at(d)
		var r0 := surf(d) - n * 0.006
		var dir := (n * 0.35 + Vector3(0.0, -0.4 - 0.2 * u, -0.75)).normalized()
		var L := 0.034 - 0.008 * absf(u)
		HH.lock(b, [r0, r0 + dir * L * 0.4, r0 + dir * L * 0.75 - n * 0.003, r0 + dir * L - n * 0.008], n, 0.017, 0.006, 1.0, P_LOCK, 6, 6)


# Three whiskers each side off the muzzle, out and back.
static func _whiskers(b, s: float) -> void:
	for k in 3:
		var y := -0.028 - 0.006 * k
		var r0 := surf_xy(0.032 * s, y) - Vector3(0, 0, 0.003)
		var dir := Vector3(s, 0.12 - 0.12 * k, -0.28).normalized()
		var path := K.spline([r0, r0 + dir * 0.03, r0 + dir * 0.06 + Vector3(0, -0.004, 0), r0 + dir * 0.085 + Vector3(0, -0.011, 0)], 6)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_DARK)
		b.round_tube(path, Vector3.UP, 4, func(t: float) -> float: return 0.0011 * (1.0 - 0.75 * t))


# ---------------- the glasses ----------------

# Each lens: [centre, axis, across (toward his outside), up].
static func lens_frame(s: float) -> Array:
	var d := Vector3(EYE_DIR.x * s, EYE_DIR.y, EYE_DIR.z).normalized()
	var ax := (eye_axis(s) + Vector3(0, 0, 1.1)).normalized()
	var c := surf(d) + ax * 0.021
	var across := Vector3.UP.cross(ax).normalized() * -s
	if across.x * s < 0.0:
		across = -across
	var up := ax.cross(across).normalized()
	if up.y < 0.0:
		up = -up
	return [c, ax, across, up]


const LENS_R := 0.03

# Round black frames (a ring round each eye), a bridge over the muzzle, arms back along his head into the fur.
static func _glasses(b) -> void:
	b.paint(Color(1, 1, 1, 1), P_DARK)
	var inner := []
	for s: float in [-1.0, 1.0]:
		var f := lens_frame(s)
		var c: Vector3 = f[0]
		var ax: Vector3 = f[1]
		var across: Vector3 = f[2]
		var up: Vector3 = f[3]
		var rings := []
		for i in 33:
			var a := TAU * i / 32.0
			var o := across * cos(a) + up * sin(a)
			var cc := c + o * LENS_R
			var ring := []
			for j in 6:
				var bq := TAU * j / 6.0
				ring.append(cc + (o * cos(bq) * 0.0032 + ax * sin(bq) * 0.0026))
			rings.append(ring)
		b.group()
		b.tube(rings, false)
		inner.append(c - across * LENS_R * 0.97 + up * 0.004)
		# the arm: from the frame's outer side back along his head, just off the fur, sinking into it behind the eye
		var arm := [c + across * LENS_R * 0.97 + up * 0.003]
		for k in 4:
			var ph := lerpf(1.0, 1.85, float(k) / 3.0)
			var dd := Vector3(sin(ph) * s, EYE_DIR.y * 0.9, cos(ph)).normalized()
			arm.append(surf(dd) + normal_at(dd) * lerpf(0.007, -0.006, float(k) / 3.0))
		b.group()
		b.round_tube(K.spline(arm, 12), Vector3.UP, 6, func(_t: float) -> float: return 0.0022)
	var mid := surf_xy(0.0, EYE_DIR.y * 0.11)
	var bridge := [inner[0], (inner[0] as Vector3).lerp(mid, 0.6) + Vector3(0, 0.004, 0.011), mid + Vector3(0, 0.006, 0.012),
			(inner[1] as Vector3).lerp(mid, 0.6) + Vector3(0, 0.004, 0.011), inner[1]]
	b.group()
	b.round_tube(K.spline(bridge, 12), Vector3.UP, 6, func(_t: float) -> float: return 0.0024)


# The lenses: a disc in each frame, a little domed.
static func lens_mesh() -> ArrayMesh:
	if _cache.has("lens"):
		return _cache["lens"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	for s: float in [-1.0, 1.0]:
		var f := lens_frame(s)
		var c: Vector3 = f[0]
		var ax: Vector3 = f[1]
		var across: Vector3 = f[2]
		var up: Vector3 = f[3]
		var rows := []
		for i in 5:
			var rr := LENS_R * float(i) / 4.0
			var row := []
			for j in 24:
				var a := TAU * j / 24.0
				row.append(c + (across * cos(a) + up * sin(a)) * rr + ax * 0.0025 * (1.0 - pow(float(i) / 4.0, 2.0)))
			rows.append(row)
		b.group()
		b.grid(rows, func(_p: Vector3) -> Vector3: return ax, true)
	_cache["lens"] = _grown(b.commit())
	return _cache["lens"]


static func lens_material() -> ShaderMaterial:
	return K.material("squirrel_lens", LENS_SHADER, {"tint_col": Color("#dfeaf2").linear_to_srgb()})


const LENS_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
uniform vec3 tint_col;
void fragment() {
	float fr = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = pow(tint_col, vec3(2.2));
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	ALPHA = 0.08 + 0.55 * fr;
}
"""


# ---------------- the materials ----------------

static func material(skin_hex := "") -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "" and not Color(skin_hex).is_equal_approx(Color(PALETTE["fur"])):
		# a skin colour from the Wardrobe tints his fur (a grey squirrel, a black one), the cream stays
		var tint := Color(skin_hex)
		for k in ["fur", "fur_dark", "fur_tip", "sheen"]:
			var c0: Color = params[k + "_col"]
			params[k + "_col"] = c0.lerp(tint * (c0.get_luminance() / maxf(tint.get_luminance(), 0.05)), 0.6)
	# (a Color sent to a vec3 uniform arrives linearised: send it as seen, the shader converts once itself)
	for k in params:
		params[k] = (params[k] as Color).linear_to_srgb()
	return K.material("squirrel_angel", _shader_code(), params)


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _shader_code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var code := SHADER.replace("$C", _v3(C)).replace("$EYE", _v3(eye_center(1.0))).replace("$EAX", _v3(eye_axis(1.0)))
	code = code.replace("$NOSE", _v3(nose_point())).replace("$MY", "%.5f" % mouth_y()).replace("$ER", "%.5f" % EYE_R)
	_cache["code"] = code
	return code


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 fur_col; uniform vec3 fur_dark_col; uniform vec3 fur_tip_col; uniform vec3 sheen_col;
uniform vec3 cream_col; uniform vec3 cream_dark_col;
uniform vec3 nose_col; uniform vec3 eye_col; uniform vec3 iris_col; uniform vec3 mouth_col; uniform vec3 tooth_col;
uniform vec3 claw_col; uniform vec3 claw_tip_col; uniform vec3 pad_col; uniform vec3 ear_in_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 dark_col; uniform vec3 cup_col; uniform vec3 silver_col;
uniform vec3 shirt_col; uniform vec3 rec_col; uniform vec3 tee_col; uniform vec3 jog_col;
varying vec3 rp;
varying vec3 rn;
varying float part;
varying vec4 vcol;
varying vec2 uvv;
varying vec2 uv2v;

const vec3 HC = $C;
const vec3 EYE_C = $EYE;
const vec3 EYE_AX = $EAX;
const vec3 NOSE_P = $NOSE;
const float MOUTH_Y = $MY;
const float EYE_R = $ER;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	vcol = COLOR;
	uvv = UV;
	uv2v = UV2;
}

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h3(vec3 p) {
	ivec3 c = ivec3(floor(p));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 2654435769u)));
	return float(h & 16777215u) / 16777215.0;
}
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
bool pk(float k) { return abs(part - k) < 0.5; }
float g1(float x, float w) { return exp(-x * x / (w * w)); }


// Fur: strands along the flow, gathered in clumps (the hound's, hellhound_head.gd); its height for the bump in h.
float aa3(float v, vec3 q) { vec3 w = fwidth(q); return mix(v, 0.5, smoothstep(0.35, 1.0, max(w.x, max(w.y, w.z)))); }
vec3 fur(vec3 p, vec3 anchor, vec3 n, vec3 flow, float tip, vec3 base, float graze, float squeeze, out float h) {
	vec3 f = flow - n * dot(flow, n);
	if (dot(f, f) < 1e-5) { f = cross(n, vec3(0.0, 0.0, 1.0)); }
	f = normalize(f);
	vec3 pl = p - anchor;
	float along = dot(pl, f);
	vec3 q1 = pl * 58.0 + f * along * (mix(58.0, 13.0, squeeze) - 58.0);
	vec3 q2 = pl * 190.0 + f * along * (mix(190.0, 42.0, squeeze) - 190.0);
	float clump = aa3(n3(q1 + vec3(1.3, 0.0, 0.0)), q1 * 1.6);
	float strand = aa3(n3(q2 + vec3(4.1, 0.0, 0.0)), q2 * 1.4);
	float calm = mix(1.0, 0.35, graze);
	clump = mix(0.5, clump, calm);
	strand = mix(0.5, strand, calm);
	float v = 0.72 * clump + 0.28 * strand;
	h = (strand * 0.0003 + clump * 0.0012) * calm;
	// (on the cream the dark between the clumps is only a warm shade darker: no grey blotches)
	vec3 dk = mix(fur_dark_col, base * vec3(0.84, 0.76, 0.66), smoothstep(0.25, 0.5, dot(base, vec3(0.333))));
	dk = mix(dk, base * vec3(0.9, 0.85, 0.78), smoothstep(0.6, 0.8, dot(base, vec3(0.333))));
	vec3 c = mix(dk, base, smoothstep(0.08, 0.62, v));
	c = mix(c, mix(fur_tip_col, cream_col, step(0.7, dot(base, vec3(0.333)))), tip * smoothstep(0.45, 0.95, v) * 0.6);
	return c;
}

void fragment() {
	vec3 p = rp;
	vec3 n0 = normalize(rn);
	vec3 c = fur_col;
	vec3 emit = vec3(0.0);
	float h = 0.0;
	float rough = 0.78;
	float spec = 0.3;
	float metal = 0.0;
	float fuzz = 0.0;
	vec3 q = p - HC;
	bool inner_ear = pk(10.0) && abs(uvv.x - 0.25) < 0.19 && uvv.y < 0.92;
	if ((pk(0.0) || pk(1.0) || pk(10.0) || pk(11.0) || pk(15.0)) && !inner_ear) {
		vec3 flow = vec3(0.0, -1.0, 0.0);
		vec3 base = fur_col;
		float tip = 0.25;
		float graze = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
		graze = graze * graze;
		float squeeze = 1.0;
		vec3 anchor = vec3(0.0, 1.5, 0.0);
		if (pk(0.0)) {
			// the body: down the trunk and legs, out along the arms; a cream front from the throat to the crotch, the
			// insides of the arms and legs paler, the hands and feet a shade darker
			float ax = abs(p.x);
			if (p.y > 1.6 && ax > 0.24) { flow = mix(flow, vec3(sign(p.x), -0.15, 0.0), smoothstep(0.24, 0.34, ax)); }
			float bw = mix(0.08, 0.125, smoothstep(1.45, 1.7, p.y));
			bw = mix(bw, 0.075, smoothstep(1.86, 1.95, p.y));
			float front = smoothstep(-0.25, 0.3, n0.z) * step(-0.02, p.z);
			float belly = smoothstep(bw + 0.035, bw - 0.015, ax) * smoothstep(0.95, 1.02, p.y) * front * step(ax, 0.25);
			float arm_in = smoothstep(0.32, 0.42, ax) * step(1.6, p.y) * smoothstep(-0.1, -0.6, n0.y) * step(ax, 0.95);
			float leg_in = step(p.y, 1.05) * step(0.14, p.y) * smoothstep(-0.05, -0.6, n0.x * sign(p.x)) * smoothstep(0.6, 0.0, abs(n0.y));
			base = mix(fur_col, cream_col, clamp(max(belly, max(arm_in, leg_in) * 0.7), 0.0, 1.0));
			float paws = smoothstep(0.95, 1.0, ax) * step(1.6, p.y) + smoothstep(0.13, 0.09, p.y);
			base = mix(base, fur_dark_col, clamp(paws, 0.0, 1.0) * 0.4);
		} else if (pk(1.0)) {
			// the head: back over the skull and down the cheeks; cream on the muzzle, the lower cheeks, the chin and
			// throat, and a ring round each eye
			flow = normalize(vec3(sign(q.x) * 0.45 * smoothstep(0.02, 0.08, abs(q.x)), -0.3 - 0.6 * smoothstep(0.0, -0.06, q.y), -1.0));
			// (Dec 15: the neck is the head's own shell now) down the neck, from the jaw and the nape
			flow = normalize(mix(flow, vec3(0.0, -1.0, -0.15), smoothstep(-0.075, -0.125, q.y)));
			anchor = HC;
			float ny = NOSE_P.y - HC.y;
			float muzzle = smoothstep(0.1, 0.13, q.z) * smoothstep(ny + 0.008, ny - 0.006, q.y);
			float low = smoothstep(-0.028, -0.052, q.y) * smoothstep(-0.07, -0.01, q.z);
			// the throat's cream runs down the front of the neck into his chest's (narrowing to the chest's band)
			float neck_y = smoothstep(-0.07, -0.11, q.y);
			low = max(low * (1.0 - neck_y), neck_y * smoothstep(0.0, 0.4, n0.z) * smoothstep(0.058, 0.038, abs(p.x)) * step(-0.03, q.z));
			vec3 qe = vec3(abs(q.x), q.y, q.z) - (EYE_C - HC);
			float de = length(qe);
			float ring = smoothstep(EYE_R - 0.002, EYE_R + 0.003, de) * smoothstep(EYE_R + 0.016, EYE_R + 0.009, de);
			base = mix(fur_col, cream_col, clamp(max(max(muzzle, low), ring * 0.9), 0.0, 1.0));
			squeeze = 0.7;
		} else if (pk(10.0)) {
			flow = vec3(0.0, 1.0, 0.0);
			anchor = HC;
			graze = max(graze, 0.6);
			squeeze = 0.0;
			base = mix(fur_col, fur_dark_col, 0.12);
		} else if (pk(11.0)) {
			flow = vcol.rgb * 2.0 - 1.0;
			tip = 0.3 + 0.6 * smoothstep(0.3, 1.0, uvv.y);
			// (russet locks, the tail's wisps, frosted toward their tips)
			base = vcol.a > 0.75 ? cream_col : (vcol.a > 0.25 ? mix(fur_dark_col, fur_col, 0.3) : mix(fur_col, fur_tip_col, 0.6 * smoothstep(0.35, 1.0, uvv.y)));
			graze = max(graze, 0.45);
		} else {
			// the tail: russet, darker in the troughs between its tufts, the crests frosted
			flow = vcol.rgb * 2.0 - 1.0;
			base = mix(mix(fur_col, fur_dark_col, 0.2 * (1.0 - vcol.a)), fur_tip_col, 0.4 * vcol.a);
			tip = 0.35 + 0.5 * vcol.a;
			graze = max(graze, 0.3);
		}
		c = fur(p, anchor, n0, flow, tip, base, graze, squeeze, h);
		fuzz = 1.0;
		rough = 0.74;
		if (pk(1.0)) {
			// the mouth: a short line down from the nose, then a smile curling up at the corners
			float ax = abs(q.x);
			float ln = (1.0 - smoothstep(0.0007, 0.0016, ax)) * step(q.y, NOSE_P.y - HC.y - 0.008) * step(MOUTH_Y, q.y);
			float cy = MOUTH_Y - 0.0042 * sin(3.1416 * min(ax / 0.018, 1.0)) + 0.009 * smoothstep(0.017, 0.031, ax);
			float smile = (1.0 - smoothstep(0.0008, 0.0017, abs(q.y - cy))) * step(ax, 0.031);
			float m = max(ln, smile) * smoothstep(0.08, 0.105, q.z);
			c = mix(c, mouth_col, m);
			h *= 1.0 - m;
			// a hint of rosy cheek under each eye
			vec2 ck = vec2(ax - 0.07, q.y + 0.03);
			c = mix(c, vec3(0.93, 0.6, 0.5), 0.18 * exp(-dot(ck, ck) / 0.0004) * step(0.0, q.z));
		}
	} else if (inner_ear) {
		float hair = n3(vec3(uvv.x * 240.0, uvv.y * 26.0, p.y * 40.0));
		c = mix(ear_in_col, cream_col, 0.4 * smoothstep(0.45, 0.9, hair));
		c *= 0.8 + 0.2 * smoothstep(0.0, 0.35, uvv.y);
		rough = 0.6;
	} else if (pk(2.0)) {
		c = nose_col * (0.85 + 0.25 * n3(p * 700.0));
		rough = 0.28;
		spec = 0.6;
	} else if (pk(3.0)) {
		// the eye: dark and glossy, a brown iris ring, two catchlights
		float sx = sign(p.x);
		vec3 e = vec3(EYE_C.x * sx, EYE_C.y, EYE_C.z);
		vec3 ax = vec3(EYE_AX.x * sx, EYE_AX.y, EYE_AX.z);
		vec3 d = normalize(p - e);
		float ca = dot(d, ax);
		c = eye_col;
		float iris = smoothstep(0.5, 0.7, ca) * (1.0 - smoothstep(0.84, 0.88, ca));
		c = mix(c, iris_col, iris * 0.85);
		vec3 l1 = normalize(ax + vec3(-0.3 * sx, 0.55, 0.15));
		vec3 l2 = normalize(ax + vec3(0.25 * sx, -0.35, 0.0));
		float cl = smoothstep(0.972, 0.985, dot(d, l1)) + 0.7 * smoothstep(0.99, 0.995, dot(d, l2));
		c = mix(c, vec3(1.0), clamp(cl, 0.0, 1.0));
		emit += vec3(0.9) * cl;
		rough = 0.06;
		spec = 0.7;
	} else if (pk(4.0)) {
		c = tooth_col * (0.95 + 0.06 * n3(p * 800.0));
		rough = 0.25;
		spec = 0.55;
	} else if (pk(5.0)) {
		c = mix(claw_col, claw_tip_col, smoothstep(0.4, 1.0, uvv.y));
		rough = 0.35;
		spec = 0.5;
	} else if (pk(16.0)) {
		// (Dec 15) his House DJ clothes. COLOR.a the piece: 1 the shirt's body, 0.8 its sleeves, 0.7 its collar, placket
		// and hem; 0.6 the joggers; 0.4 ribbed knit (COLOR.g 0 the joggers' charcoal, 0.5 the tee's; COLOR.b its ribs /
		// 400, UV.x round it); 0.2 the tee. On the joggers COLOR.r is metres from the outside seam x 8 (the piping).
		float kind = vcol.a;
		float fold = n3(p * vec3(14.0, 6.0, 14.0));
		float grain = aa3(n3(p * 900.0), p * 900.0);
		h = fold * 0.004;
		if (kind > 0.65) {
			// the shirt: black rayon, soft sheen; a scatter of small Dutch-orange records (body and sleeves)
			c = shirt_col * (0.92 + 0.12 * fold) * (0.97 + 0.05 * grain);
			rough = 0.5;
			spec = 0.42;
			if (kind > 0.75) {
				vec2 pc = kind > 0.9 ? vec2(atan(p.x, p.z) * 0.17, p.y) : vec2(abs(p.x), atan(p.y - 1.82, p.z) * 0.07);
				vec2 gp = pc / 0.075;
				gp.x += 0.5 * mod(floor(gp.y), 2.0);
				vec2 cell = floor(gp);
				vec2 f = fract(gp) - 0.5 + (vec2(h3(vec3(cell, 1.0)), h3(vec3(cell, 2.0))) - 0.5) * 0.18;
				float r = length(f);
				float wdt = max(fwidth(gp.x), fwidth(gp.y));
				float disc = 1.0 - smoothstep(0.21 - wdt, 0.21 + wdt, r);
				float label = 1.0 - smoothstep(0.075 - wdt, 0.075 + wdt, r);
				float hole = 1.0 - smoothstep(0.017 - wdt, 0.017 + wdt, r);
				float groove = 0.85 + 0.15 * sin(r * 230.0);
				groove = mix(groove, 0.92, smoothstep(0.2, 0.6, wdt * 230.0 / 6.28));
				vec3 rec = mix(rec_col * groove, shirt_col, label);
				rec = mix(rec, rec_col, hole * 0.0);
				rec = mix(rec, rec_col, (1.0 - smoothstep(0.034 - wdt, 0.034 + wdt, r)) * (1.0 - hole));
				float far = smoothstep(0.25, 0.6, wdt);
				c = mix(c, mix(rec, mix(shirt_col, rec_col, 0.2), far), disc);
				// the chest pocket on his left, outlined in orange stitching
				if (kind > 0.9) {
					vec2 pk2 = vec2(p.x - 0.122, p.y - 1.6);
					vec2 bx = abs(pk2) - vec2(0.038, 0.045);
					float edge = abs(max(bx.x, bx.y));
					float st = (1.0 - smoothstep(0.0012, 0.0024, edge)) * step(0.02, p.z) * step(pk2.y, 0.046);
					float top = (1.0 - smoothstep(0.0012, 0.0024, abs(pk2.y - 0.036))) * step(abs(pk2.x), 0.038) * step(0.02, p.z);
					c = mix(c, rec_col * 0.8, max(st, top) * 0.8);
				}
			}
		} else if (kind > 0.5) {
			// the joggers: charcoal brushed fleece, a fine Dutch-orange piping down each outside seam, a cargo pocket on
			// each thigh (flap and gusset in darker stitching)
			vec3 qa = p * vec3(15.0, 5.0, 15.0);
			float lf = n3(qa);
			h = lf * 0.005 * (0.6 + 0.4 * g1(p.y - 0.55, 0.08) + 0.5 * smoothstep(0.32, 0.22, p.y));
			c = jog_col * (0.88 + 0.16 * lf) * (0.95 + 0.08 * grain);
			rough = 0.88;
			spec = 0.22;
			float sd = vcol.r / 8.0;
			float fw = max(fwidth(sd), 0.0004);
			float pipe = (1.0 - smoothstep(0.0017 - fw, 0.0017 + fw, sd)) * step(vcol.r, 0.99);
			c = mix(c, rec_col, pipe);
			h *= 1.0 - pipe;
			float outside = smoothstep(0.35, 0.7, n0.x * sign(p.x));
			vec2 cp = vec2(p.z + 0.004, p.y - 0.69);
			vec2 bx = abs(cp) - vec2(0.05, 0.075);
			float box = max(bx.x, bx.y);
			float pocket = step(box, 0.0) * outside;
			float line = (1.0 - smoothstep(0.0012, 0.0026, abs(box))) + (1.0 - smoothstep(0.0012, 0.0026, abs(cp.y - 0.045))) * step(abs(cp.x), 0.05);
			c = mix(c, c * 0.82, pocket * smoothstep(0.045, 0.04, cp.y) * 0.0 + step(0.045, cp.y) * pocket * 0.25);
			c = mix(c, jog_col * 0.45, clamp(line, 0.0, 1.0) * outside * step(box, 0.003));
		} else if (kind > 0.3) {
			// ribbed knit (the joggers' cuffs, the tee's crew neck)
			float rx = uvv.x * vcol.b * 400.0;
			float rib = aa3(0.5 + 0.5 * cos(rx * 6.2832), vec3(rx, 0.0, 0.0) * 0.5);
			vec3 base = vcol.g > 0.25 ? tee_col : jog_col;
			c = base * (0.8 + 0.25 * rib);
			h = rib * 0.0009;
			rough = 0.85;
			spec = 0.25;
		} else {
			// the tee: soft white cotton; on its chest a print: a black record with a Dutch-orange label over a row of
			// little equalizer bars in the halo's spectrum
			c = tee_col * (0.93 + 0.08 * fold) * (0.96 + 0.06 * grain);
			rough = 0.9;
			spec = 0.25;
			float front = step(0.02, p.z) * smoothstep(0.15, 0.4, n0.z);
			vec2 rp2 = vec2(p.x, p.y - 1.615);
			float r = length(rp2);
			float wdt = max(fwidth(r), 0.0003);
			float disc = (1.0 - smoothstep(0.052 - wdt, 0.052 + wdt, r)) * front;
			float grooves = 0.9 + 0.1 * sin(r * 1400.0);
			grooves = mix(grooves, 0.95, smoothstep(0.3, 0.8, wdt * 1400.0 / 6.28));
			vec3 rec = vec3(0.07, 0.065, 0.075) * grooves;
			rec += vec3(0.12) * smoothstep(0.8, 1.0, dot(normalize(rp2 + vec2(1e-5)), normalize(vec2(-1.0, 1.0)))) * step(0.02, r);
			rec = mix(rec, rec_col, 1.0 - smoothstep(0.018 - wdt, 0.018 + wdt, r));
			rec = mix(rec, tee_col, 1.0 - smoothstep(0.0025 - wdt, 0.0025 + wdt, r));
			c = mix(c, rec, disc);
			// the bars: seven, each its colour of the spectrum, standing on a line under the record
			float bi = floor((p.x + 0.0525) / 0.015);
			float bxc = (bi + 0.5) * 0.015 - 0.0525;
			float bh = 0.012 + 0.026 * h3(vec3(bi, 7.0, 3.0));
			float inbar = step(0.0, bi) * step(bi, 6.0) * (1.0 - smoothstep(0.0045 - wdt, 0.0045 + wdt, abs(p.x - bxc)))
					* step(1.512, p.y) * step(p.y, 1.512 + bh) * front;
			vec3 bc = clamp(abs(fract(bi / 6.0 * 0.8 + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
			c = mix(c, bc * 0.9, inbar);
			h *= 1.0 - max(disc, inbar);
		}
	} else if (pk(7.0)) {
		c = gold_col * (0.9 + 0.12 * n3(p * 300.0));
		if (vcol.g > 0.5) {
			float sc = abs(sin(p.x * 700.0 + p.z * 300.0) * sin(p.y * 900.0 - p.z * 400.0));
			c = mix(gold_dark_col, c, smoothstep(0.05, 0.5, sc));
		}
		metal = 0.9;
		rough = 0.3;
		spec = 0.5;
	} else if (pk(9.0)) {
		c = dark_col * (0.9 + 0.2 * n3(p * 500.0));
		rough = 0.4;
		spec = 0.45;
	} else if (pk(12.0)) {
		c = pad_col * (0.85 + 0.25 * n3(p * 400.0));
		rough = 0.6;
	} else if (pk(13.0)) {
		c = cup_col * (0.95 + 0.06 * n3(p * 600.0));
		rough = 0.25;
		spec = 0.6;
	} else if (pk(14.0)) {
		c = silver_col;
		metal = 0.9;
		rough = 0.22;
		spec = 0.6;
	}
	NORMAL = bump(NORMAL, VERTEX, h * 1.6);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	c += sheen_col * rim * 0.25 * fuzz;
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
}
"""


# ---------------- the crown: a halo wreathed in oak leaves, with acorns ----------------

# In head-bone space (rigid), round the origin: squirrel_angel.gd's crown() sets it over any head the hull describes.
const HALO_R := 0.15
const HALO_TUBE := 0.0085

static func halo_mesh() -> ArrayMesh:
	if _cache.has("halo"):
		return _cache["halo"]
	var b := K.Bag.new()
	b.use(["head"])
	# the ring (part 0: glowing gold)
	b.paint(Color(1, 1, 1, 1), 0.0)
	var rings := []
	for i in 49:
		var a := TAU * i / 48.0
		var o := Vector3(sin(a), 0.0, cos(a))
		var ring := []
		for j in 8:
			var bq := TAU * j / 8.0
			ring.append(o * (HALO_R + cos(bq) * HALO_TUBE) + Vector3.UP * sin(bq) * HALO_TUBE)
		rings.append(ring)
	b.group()
	b.tube(rings, false)
	# oak leaves (part 1) round it, in pairs, lying out from the ring and tipped up
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		for k in 2:
			var o := Vector3(sin(a), 0.0, cos(a))
			var tg := Vector3(cos(a), 0.0, -sin(a))
			var lean := (0.55 if k == 0 else -0.55)
			var dir := (o * 0.75 + tg * lean + Vector3.UP * 0.35).normalized()
			var root := o * (HALO_R + 0.004)
			_leaf(b, root, dir, (Vector3.UP - dir * dir.y).normalized(), 0.045 - 0.006 * k, 0.017)
	# three acorns (nut part 2, gilded cap part 3) sitting on the ring: front, and back to each side
	for a: float in [0.0, 2.25, -2.25]:
		var o := Vector3(sin(a), 0.0, cos(a))
		var nut := o * HALO_R + Vector3(0, 0.024, 0) + o * 0.006
		b.group()
		b.paint(Color(1, 1, 1, 1), 2.0)
		HH.blob_fixed(b, nut, 8, 12, func(d: Vector3) -> Vector3:
			return d * Vector3(0.0115, 0.0145 * (1.0 + 0.25 * minf(d.y, 0.0) * -1.0), 0.0115))
		b.group()
		b.paint(Color(0, 1, 0, 1), 3.0)
		var cap := nut + Vector3(0, 0.009, 0)
		HH.blob_fixed(b, cap, 6, 12, func(d: Vector3) -> Vector3:
			return Vector3(d.x * 0.0135, maxf(d.y, -0.35) * 0.0085, d.z * 0.0135))
		b.group()
		b.round_tube(K.spline([cap + Vector3(0, 0.006, 0), cap + Vector3(0, 0.012, 0) + o * 0.002, cap + Vector3(0, 0.016, 0) + o * 0.005], 4),
				Vector3.RIGHT, 5, func(t: float) -> float: return 0.0022 * (1.0 - 0.4 * t))
	_cache["halo"] = b.commit_rigid()
	return _cache["halo"]


# An oak leaf: a lobed blade along its midrib (UV.y along, UV.x round its thin section).
static func _leaf(b, root: Vector3, dir: Vector3, nrm: Vector3, L: float, W: float) -> void:
	var path := K.spline([root, root + dir * L * 0.5 + nrm * 0.003, root + dir * L], 9)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), 1.0)
	b.sweep(path, nrm, 4, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 4.0
		var w := W * 0.5 * sin(PI * pow(t, 0.8)) * (0.72 + 0.28 * absf(cos(t * PI * 3.5))) + 0.0005
		var y := sin(a) * 0.0012 + (1.0 - absf(cos(a))) * 0.0
		return Vector2(cos(a) * w, y - absf(cos(a)) * w * 0.15), true)


static func halo_material() -> ShaderMaterial:
	var pal := {}
	for key in ["gold", "gold_dark"]:
		pal[key + "_col"] = Color(PALETTE[key])
	pal["leaf_col"] = Color("#d9c25a")
	pal["nut_col"] = Color("#a8602a")
	for k in pal:
		pal[k] = (pal[k] as Color).linear_to_srgb()
	return K.material("squirrel_halo", HALO_SHADER, pal)


const HALO_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 leaf_col; uniform vec3 nut_col;
varying float part;
varying vec3 rp;
varying vec2 uvv;
void vertex() {
	part = CUSTOM0.w;
	rp = CUSTOM0.xyz;
	uvv = UV;
}
void fragment() {
	vec3 c = gold_col;
	vec3 e = vec3(0.0);
	float rough = 0.25;
	float metal = 0.85;
	if (part < 0.5) {
		e = gold_col * 0.9;
	} else if (part < 1.5) {
		// a leaf: pale gold-green, its midrib and veins darker
		float vein = 1.0 - smoothstep(0.0, 0.08, abs(fract(uvv.x * 2.0) - 0.5) - 0.42);
		float side = abs(sin(uvv.y * 30.0));
		c = mix(leaf_col, gold_dark_col, 0.25 * smoothstep(0.85, 1.0, side));
		e = leaf_col * 0.3;
		metal = 0.6;
		rough = 0.35;
	} else if (part < 2.5) {
		// the nut: polished brown, paler toward its point
		c = mix(nut_col, gold_col, 0.25 * smoothstep(-0.2, 0.5, -uvv.y + 0.5));
		metal = 0.2;
		rough = 0.18;
		e = nut_col * 0.08;
	} else {
		float sc = abs(sin(rp.x * 900.0 + rp.z * 400.0) * sin(rp.y * 1200.0 - rp.z * 500.0));
		c = mix(gold_dark_col, gold_col, smoothstep(0.05, 0.5, sc));
		e = gold_col * 0.25;
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(e, vec3(0.0)), vec3(2.2)) * 0.6;
	ROUGHNESS = rough;
	METALLIC = metal;
}
"""
