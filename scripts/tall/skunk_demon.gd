# The Skunk Diva (demon), REBUILT FROM SCRATCH on Dec 17 to the owner's picture (Ted and the owner: "completely shred
# the current model, start from scratch and please make her look as close to this as possible"). An anthropomorphic
# skunk demon sorceress, on the SHARED women's body (tall_figure.gd, F) so her head, upper and lower mix with every
# women's set (Ted, Dec 11: no bodies of their own). Ids kept from the first build (NAME, crown id) so saved outfits,
# loot tiers and grant codes still work.
# Her files (each owns its part):
#   - skunk_fur.gd (SF): the one fur look every furry part shares (black with a cool sheen, cream where asked).
#   - skunk_demon_head.gd (SH): her head and hair, hull().
#   - skunk_demon.gd (this file): the wiring, her body in fur (cream chest, belly, inner thighs), her outfit (teal crop
#     top, leather harness with an O-ring, two leather belts with a teal gem buckle, potion bottles, the ragged teal
#     loincloth), her furry legs and big black paws, the tail's Sway bones. No wings (the picture has none).
#   - skunk_demon_props.gd (SPR): the huge striped tail and its teal smoke wisps, the iron lantern on its chain in her
#     right hand with teal ghost fire, the teal flame over her left hand, and her crown (teal runed crescent horns).
# Her body, all on the shared figure's surfaces and weights (F.rule()), so every joint bends as the other women's do:
#   - black fur everywhere, cream down her throat, chest and belly and on her inner thighs (painted per vertex for
#     SF: COLOR.r cream, COLOR.g fluff); smooth silhouettes, the fur all in the shader: one fur all over her, her
#     belly's fine streaks (Ted, round 6: the geometry tufts read as blobs, the belly "actually looks like fur");
#   - her arms the figure's contoured arms, black hands with dark claws;
#   - thick furry legs with a digitigrade LOOK on the shared legs (fuller thighs, a big calf, a hock standing out
#     behind above a thick furred ankle) and big black paws over the shared feet: four toes, dark claws, planted flat,
#     bending at the toes as the shared feet do (the paws and toes take the figure's weights by position);
#   - the top: a teal bandeau-bra in two cups on the figure's fitted surface (F.use_open with her own V line, so her
#     cleavage shows above it), torn at its outer edges; a leather harness: an under-bust band, straps over her
#     shoulders with buckles, leather trim down the V to an iron O-ring at her breastbone, rivets;
#   - two leather belts low and slanting on her hips (crossing at her left), stitched, a teal diamond gem glowing
#     faintly in a silver setting on the upper one, an iron buckle on the lower; a teal potion at her right hip, an
#     amber one at her left (round flasks, corks, glowing liquid), tied to the lower belt;
#   - a long ragged teal loincloth in front to about her knees and a shorter one behind (the tail comes out above the
#     belts, over it), worn, torn, a few holes, on Krampus's coat panels (GK.panel_rule) so they ride her thighs.
# Model space at rest (tall_kit.gd: +Z her front, +X her LEFT, so her right hand is side -1), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const SF = preload("res://scripts/tall/skunk_fur.gd")
const SH = preload("res://scripts/tall/skunk_demon_head.gd")
const SPR = preload("res://scripts/tall/skunk_demon_props.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")

const NAME := "SkunkDemon"
const LABEL := "Skunk Diva"
const ROLE := "demon"
const CROWN := "horns_skunk"
const CROWN_LABEL := "Skunk Diva horns"
const PALETTE := {"skin": SF.BLACK}

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, _role: String, _skin_hex: String) -> void:
	var tail := Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var panels: bool = GK.KR.CoatPanels.ensure_bones(sk)   # (and the loincloth's coat panels, likewise)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	match slot:
		"head":
			SH.add(sk)
		"upper":
			_figure()
			K.put(sk, "SkunkDemon_Body", _upper_mesh(), SF.material())
			_put_upper_outfit(sk)
			_reset_figure()
			SPR.put_upper(sk)
		"lower":
			_figure()
			K.put(sk, "SkunkDemon_Legs", _lower_mesh(), SF.material())
			_put_lower_outfit(sk, panels)
			_reset_figure()
			SPR.put_lower(sk, tail)
			if tail and sk.get_node_or_null("SkunkDemonSway") == null:
				var s := Sway.new()
				s.name = "SkunkDemonSway"
				sk.add_child(s)


static func hull() -> PackedVector3Array:
	return SH.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return SPR.crown(hull_pts)


# No wings: the picture has none (an empty node, so the rig has nothing to flap).
static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	return n


# ---------------- her figure: the fitted surface and her top's V ----------------

const BRIDGE := 1.0
const SPAN := 0.035
const V_Y := 1.588          # the V's point between her cups (just over the O-ring)
const CUP_TOP := 1.705      # the cups' top, at CUP_X
const CUP_X := 0.085
const BAND_Y := 1.553       # the under-bust band's middle
const BACK_Y := 1.618       # the top's top edge round her back


# Her bust and the top's V (F.use_open: the fitted surface under the cups, her cleavage above the V).
static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(V_Y, 0.15, 1.0, _front_line, SPAN)
	F.use_bones(0.0)      # (fur: no collarbones in it)


static func _reset_figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	F.use_bones()


static func _front_line(ax: float) -> float:
	return _cup_line(ax, 0.1)


# The top's top edge (before its rags) at x across her; z says front (> 0.06) or back (< -0.03).
static func _cup_line(x: float, z: float) -> float:
	var ax := absf(x)
	var front := smoothstep(-0.03, 0.06, z)
	var nf: float
	if ax < CUP_X:
		var t := ax / CUP_X
		nf = V_Y + (CUP_TOP - V_Y) * (2.0 * t - t * t)
	else:
		nf = CUP_TOP - 0.045 * smoothstep(CUP_X, 0.19, ax)
	return lerpf(BACK_Y, nf, front)


# The line at torso angle a (its x and z found on the surface there).
static func _top_line(a: float) -> float:
	var p0 := F.torso_point(1.66, a, BRIDGE)
	var y := _cup_line(p0.x, p0.z)
	var p1 := F.torso_point(y, a, BRIDGE)
	return _cup_line(p1.x, p1.z)


# ---------------- small helpers ----------------

const P_FUR := 0.0
const P_TEAL := 1.0
const P_LOIN := 2.0
const P_LEATHER := 3.0
const P_IRON := 4.0
const P_GEM := 5.0
const P_POTION_T := 6.0
const P_POTION_A := 7.0
const P_CORK := 8.0
const P_CLAW := 9.0
const P_SILVER := 10.0
const P_GLASS := 11.0


# An integer hash, 0..1 (deterministic: every screen builds the same).
static func _h(i: int) -> float:
	var x := (i * 374761393 + 668265263) & 0x7fffffff
	x = ((x ^ (x >> 13)) * 1274126177) & 0x7fffffff
	x = x ^ (x >> 16)
	return float(x & 0xffff) / 65535.0


# A sorted list of heights (or xs): `base` plus close steps over each [from, to, step] span.
static func _dense(base: Array, spans: Array, descending: bool) -> Array:
	var all := base.duplicate()
	for s: Array in spans:
		var v: float = s[0]
		while v <= float(s[1]) + 1e-6:
			all.append(v)
			v += float(s[2])
	all.sort()
	var out := []
	for v in all:
		if out.is_empty() or float(v) - float(out[-1]) > 0.0025:
			out.append(v)
	if descending:
		out.reverse()
	return out


# [point, normal] on her fitted torso at angle a, height y, d out; on her front / back at x.
static func _ts(y: float, a: float, d: float) -> Array:
	return [F.torso_out(y, a, d, BRIDGE), F.torso_normal(y, a, BRIDGE)]


static func _tf(y: float, x: float, d: float) -> Array:
	return _ts(y, F.front_a(y, x), d)


static func _tb(y: float, x: float, d: float) -> Array:
	return _ts(y, F.back_a(y, x), d)


# A mesh with its COLOR rewritten per vertex by fn(rest position) -> Color.
static func _recolor(m: ArrayMesh, fn: Callable) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var col := PackedColorArray()
	col.resize(v.size())
	for i in v.size():
		col[i] = fn.call(v[i])
	arr[Mesh.ARRAY_COLOR] = col
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# ---------------- her fur: where it is cream, where it is fluffy ----------------

# The cream down her front: its half width by height (throat, chest between and over her cups, a wide belly, the groin).
const CREAM_W := [[0.93, 0.05], [1.0, 0.075], [1.1, 0.095], [1.25, 0.112], [1.4, 0.104], [1.5, 0.095], [1.56, 0.06],
		[1.62, 0.04], [1.7, 0.05], [1.78, 0.068], [1.86, 0.062], [1.94, 0.052], [2.0, 0.05]]


static func _cream(p: Vector3) -> float:
	var ax := absf(p.x)
	var c := 0.0
	# her front: throat, chest, belly, ending under the upper belt
	if p.y > 1.15 and ax < 0.2:
		var w := K.curve(CREAM_W, p.y)
		c = smoothstep(w + 0.018, w - 0.018, ax) * smoothstep(0.004, 0.045, p.z) * smoothstep(1.165, 1.205, p.y)
	# a soft patch of its own on each inner thigh, fading out above the knee
	if p.y < 1.06 and p.y > 0.6 and ax > 0.005:
		var s := signf(p.x)
		var yy := clampf(p.y, F.LEG_BOT, F.LEG_TOP)
		var lc := F.leg_center(s, yy)
		var r := F.leg_r(yy)
		var dx := (p.x - lc.x) * s / r
		var dz := (p.z - lc.z) / r
		var inner := smoothstep(-0.15, -0.7, dx) * smoothstep(-0.55, -0.05, dz)
		c = maxf(c, 0.92 * inner * smoothstep(0.68, 0.82, p.y) * smoothstep(1.03, 0.96, p.y))
	return c


# How fluffy her fur is (COLOR.g), everywhere: her belly's, the fur Ted likes (round 6); the tail uses it too.
const FUR_FLUFF := 0.12


static func _fur_col(p: Vector3) -> Color:
	return Color(_cream(p), FUR_FLUFF, 0.0, 1.0)


# ---------------- the upper body: torso, arms, hands ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.group()
	b.paint(Color(0, 0, 0, 1), P_FUR)
	F.torso(b, 30, BRIDGE)
	for side: float in [-1.0, 1.0]:
		b.group()
		_arm(b, side)
		b.group()
		F.hand(b, side)
	var m := _recolor(F.true_normals(b, b.commit(), true), _fur_col)
	# (the fur under her top: never seen)
	m = TH.cull(m, func(_c: Vector3, _part: float, cs: Array) -> bool:
		for q: Vector3 in cs:
			if absf(q.x) > 0.24 or q.y < BAND_Y + 0.004 or q.y > _cup_line(q.x, q.z) - 0.024:
				return false
		return true)
	_cache["upper"] = SF.with_rest_normals(m)
	return _cache["upper"]


# Her arm: the figure's root, then its contoured tube.
const ARM_SIDES := 20
static func _arm(b, side: float) -> void:
	F.arm_tube(b, side, F.ARM_X0, F.ARM_JOIN, 0.0, ARM_SIDES, false)
	var xs: Array = F.arm_xs(F.ARM_JOIN, 0.985)
	var rings := []
	for x: float in xs:
		var ring := []
		for j in ARM_SIDES:
			ring.append(F.arm_point(side, x, TAU * j / float(ARM_SIDES), 0.0))
		rings.append(ring)
	b.tube(rings, false)


# ---------------- the lower body: furry legs, big paws ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(0, 0, 0, 1), P_FUR)
	for side: float in [-1.0, 1.0]:
		b.group()
		_leg(b, side)
		b.group()
		_paw(b, side)
	_cache["lower"] = SF.with_rest_normals(_recolor(b.commit(), _fur_col))
	return _cache["lower"]


const LEG_SIDES := 22


# How far her fur stands off the shared leg at (y, a). Smooth: no tufts.
# Round 11 (Ted, twice: a "tumor" on her hip): proven with the layers off (belts, loincloth, tail hidden; then this
# shell at zero) and against another skin's bare legs on the same body: the lump was this shell's big thigh fur (up
# to 13 cm on her outside), not the shared body; it is gone.
# Round 12 (Ted: "her thighs and hips look bizarre next to those popeye calves"): one smooth taper on the shared
# leg's own proportions, just fuller from the fur: about 3 cm even all round the thigh, fading out under her hips
# (gone by the hip joint, so no lump), under 2 cm round the knee and shank with no swell, a little more calf behind,
# then the hock and the thick ankle into the paw as before.
static func _leg_d(y: float, a: float) -> float:
	var cz := cos(a)
	var inn := smoothstep(0.0, -0.8, sin(a))                        # between her thighs
	var d := 0.03 * F.g(y - 0.76, 0.14) * smoothstep(1.02, 0.9, y) * lerpf(1.0, 0.55, inn)   # the thigh, even all round
	d += 0.016 * F.g(y - 0.45, 0.2) * lerpf(1.0, 0.7, inn)          # the knee and shank, even all round
	d += 0.015 * F.g(y - 0.42, 0.1) * smoothstep(0.3, -0.7, cz)     # a little more calf behind
	d += 0.018 * F.g(y - 0.24, 0.05) * smoothstep(0.1, -0.8, cz)    # the hock: a heel high off the ground
	d += 0.03 * F.g(y - 0.17, 0.07)                                 # a thick ankle into the paw
	return d


static func _leg(b, side: float) -> void:
	# (rings every 2 cm at most, so the knee, calf, hock and ankle swells stay round in outline)
	var ys := _dense(F.leg_ys(F.LEG_TOP, F.LEG_BOT), [[0.1, 1.2, 0.02]], true)
	var rings := []
	for y: float in ys:
		var ring := []
		for j in LEG_SIDES:
			var a := TAU * j / LEG_SIDES
			ring.append(F.leg_point(side, y, a, _leg_d(y, a)))
		rings.append(ring)
	b.tube(rings, false, [], true)


# A big black paw over the shared foot (heel to toe, flat on the floor), four fat toes in front.
static func _paw(b, side: float) -> void:
	var x := F.HIP_X * side
	var path := K.spline([Vector3(x, 0.07, -0.12), Vector3(x, 0.082, -0.05), Vector3(x, 0.066, 0.035),
			Vector3(x, 0.048, 0.108), Vector3(x, 0.036, 0.152)], 10)
	var n := path.size()
	b.sweep(path, Vector3.UP, 16, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var w := 0.062 + 0.024 * smoothstep(0.25, 0.85, t)
		var h := lerpf(0.07, 0.035, smoothstep(0.15, 1.0, t))
		var a := TAU * j / 16.0
		var heel := sqrt(smoothstep(0.0, 0.14, t))
		var yy := sin(a) * h * lerpf(0.75, 1.0, heel)
		yy = maxf(yy, -((path[i] as Vector3).y - 0.003))
		var round_end := (1.0 - 0.3 * smoothstep(0.88, 1.0, t)) * lerpf(0.6, 1.0, heel)
		return Vector2(cos(a) * w * round_end, yy))
	for k in 4:
		var c := _toe(side, k)
		b.group()
		b.blob(c, 5, 8, func(d: Vector3) -> Vector3:
			var q := Vector3(d.x * 0.0205, d.y * 0.025, d.z * 0.032)
			q.y = maxf(q.y, 0.003 - c.y)
			return q)


# A toe's middle (k 0..3 from her right to her left across the paw).
static func _toe(side: float, k: int) -> Vector3:
	var ox: float = [-0.048, -0.0162, 0.0162, 0.048][k]
	var tz: float = [0.155, 0.174, 0.174, 0.155][k]
	return Vector3(F.HIP_X * side + ox, 0.025, tz)


# ---------------- her outfit: shared builders ----------------

# A leather strap along points on her ([point, outward normal] each): a band w wide and t thick, its edges rounded.
# COLOR: r across it (0..1), g its outer face, b stitched; UV2.x metres along it (the stitches).
const SS := 6      # the straps' section: corners round it
static func _strap(b, pts: Array, w: float, t: float, stitched := true, closed := false) -> void:
	var cnt := pts.size()
	var n := cnt + (1 if closed else 0)
	var base: int = b.v.size()
	var along := 0.0
	var mids := []
	b.group()
	for i in n:
		var e: Array = pts[i % cnt]
		var p: Vector3 = e[0]
		var nrm: Vector3 = e[1]
		var prev: Vector3 = pts[(i - 1 + cnt) % cnt][0] if (closed or i > 0) else p
		var nxt: Vector3 = pts[(i + 1) % cnt][0] if (closed or i < cnt - 1) else p
		var tg := (nxt - prev).normalized()
		var across := tg.cross(nrm).normalized()
		var up := across.cross(tg).normalized()
		if up.dot(nrm) < 0.0:
			up = -up
		if i > 0:
			along += p.distance_to(pts[(i - 1) % cnt][0])
		mids.append(p + up * t * 0.5)
		for j in SS:
			var a := TAU * j / float(SS)
			var ca := cos(a)
			var sa := sin(a)
			var sx := signf(ca) * pow(absf(ca), 0.35)
			var sy := signf(sa) * pow(absf(sa), 0.35)
			b.paint(Color(0.5 + 0.5 * sx, maxf(sy, 0.0), 1.0 if stitched else 0.0, 1.0), P_LEATHER)
			b.add(p + across * sx * w * 0.5 + up * (t * 0.5 + sy * t * 0.5), Vector2(float(j) / float(SS), 0.0), Vector2(along, 0.0))
	for i in n - 1:
		var mid: Vector3 = (mids[i] + mids[i + 1]) * 0.5
		for j in SS:
			var j2 := (j + 1) % SS
			var q0 := base + i * SS + j
			var q1 := base + i * SS + j2
			var q2 := base + (i + 1) * SS + j2
			var q3 := base + (i + 1) * SS + j
			var o: Vector3 = (b.v[q0] + b.v[q1] + b.v[q2] + b.v[q3]) * 0.25 - mid
			b.tri(q0, q1, q2, o)
			b.tri(q0, q2, q3, o)
	if not closed:
		for e2 in [0, n - 1]:
			var o2: int = 1 if e2 == 0 else n - 2
			var out: Vector3 = (mids[e2] as Vector3) - (mids[o2] as Vector3)
			b.paint(Color(0.5, 0.0, 0.0, 1.0), P_LEATHER)
			var m: int = b.add(mids[e2], Vector2(0.5, 0.5), Vector2(0.0, 0.0))
			for j in SS:
				b.tri(m, base + e2 * SS + j, base + e2 * SS + (j + 1) % SS, out)


# A torus round c (axis ax), radius R, tube radius r.
static func _torus(b, c: Vector3, ax: Vector3, R: float, r: float, segs := 16, sides := 6) -> void:
	var u := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := ax.cross(u).normalized()
	var rings := []
	for i in segs:
		var a := TAU * i / segs
		var cc := c + (u * cos(a) + v * sin(a)) * R
		var out := (cc - c).normalized()
		var ring := []
		for j in sides:
			var q := TAU * j / sides
			ring.append(cc + (out * cos(q) + ax * sin(q)) * r)
		rings.append(ring)
	rings.append(rings[0])
	b.group()
	b.tube(rings, false)


# A closed loop of points (in a plane facing nrm) as a round tube r thick.
static func _loop(b, pts: Array, nrm: Vector3, r: float, sides := 6) -> void:
	var rings := []
	var cnt := pts.size()
	for i in cnt + 1:
		var p: Vector3 = pts[i % cnt]
		var tg: Vector3 = ((pts[(i + 1) % cnt] as Vector3) - (pts[(i - 1 + cnt) % cnt] as Vector3)).normalized()
		var side := tg.cross(nrm).normalized()
		var ring := []
		for j in sides:
			var q := TAU * j / sides
			ring.append(p + (side * cos(q) + nrm * sin(q)) * r)
		rings.append(ring)
	b.group()
	b.tube(rings, false)


# A small domed rivet at p on a surface facing n.
static func _rivet(b, p: Vector3, n: Vector3, r := 0.0042) -> void:
	b.group()
	b.blob(p, 3, 6, func(d: Vector3) -> Vector3: return (d - n * d.dot(n) * 0.45) * r)


# A rounded rectangle (half sizes hw across `rt`, hh along `up`) round c: a buckle's frame.
static func _rect_pts(c: Vector3, rt: Vector3, up: Vector3, hw: float, hh: float) -> Array:
	var out := []
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		var ca := cos(a)
		var sa := sin(a)
		out.append(c + rt * signf(ca) * pow(absf(ca), 0.3) * hw + up * signf(sa) * pow(absf(sa), 0.3) * hh)
	return out


# One flat facet (its own smoothing group: gems).
static func _facet(b, p0: Vector3, p1: Vector3, p2: Vector3, out: Vector3) -> void:
	b.group()
	var i0: int = b.add(p0)
	var i1: int = b.add(p1)
	var i2: int = b.add(p2)
	b.tri(i0, i1, i2, out)


# A curved claw along the points (UV.y along it: its tip paler).
static func _claw(b, pts: Array, r: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CLAW)
	b.round_tube(K.spline(pts, 4), Vector3.UP, 5, func(t: float) -> float: return r * (1.0 - pow(t, 1.15) * 0.9))


# ---------------- the upper outfit: the top, the harness, her claws ----------------

const D_TOP := 0.0028       # the top's cloth off her fitted surface
const D_STRAP := 0.0052     # the harness off it


static func _put_upper_outfit(sk: Skeleton3D) -> void:
	K.put(sk, "SkunkDemon_Top", _top_mesh(), _material(false))


static func _upper_outfit_meshes() -> Array:
	return [_top_mesh()]


static func _top_mesh() -> ArrayMesh:
	if _cache.has("top"):
		return _cache["top"]
	var b := K.Bag.new()
	b.use(F.rule())
	_bra(b)
	_harness(b)
	for side: float in [-1.0, 1.0]:
		_hand_claws(b, side)
	_cache["top"] = b.commit()
	return _cache["top"]


const TOP_N := 88


# The rags along the cups' outer top edges and round her back: torn notches of every depth (none down the V).
static func _rag(a: float, ax: float) -> float:
	var u := (a + PI) / TAU * 34.0
	var k := floori(u)
	var f := u - k
	var depth := 0.0035 + 0.0085 * _h(k * 7 + 3)
	return depth * pow(1.0 - absf(f * 2.0 - 1.0), 0.75) * smoothstep(0.05, 0.075, ax)


# The bandeau-bra: two cups on her fitted surface, the V between them, torn along the top; its top edge rolls in to
# her (a lip, so it has a thickness). UV.y 0 at the top edge.
static func _bra(b) -> void:
	var rows := []
	var R := 8
	for i in R + 2:
		rows.append([])
	for j in TOP_N:
		var a := TAU * j / TOP_N - PI * 0.5
		var p0 := F.torso_point(1.66, a, BRIDGE)
		var yt := _top_line(a) - _rag(a, absf(p0.x))
		rows[0].append(F.torso_out(yt + 0.0006, a, 0.0008, BRIDGE))
		for i in R + 1:
			var t := float(i) / R
			var y := lerpf(yt, BAND_Y - 0.006, t)
			rows[i + 1].append(F.torso_out(y, a, D_TOP, BRIDGE))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TEAL)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.01), true)


# The harness: the under-bust band, wide straps over her shoulders (buckled) down to her cups' outer tops and on round
# their outer sides to the band (the brown frame the picture shows), leather down the V to a bright O-ring, rivets.
# (Round 2: the straps sit out at x 0.148 over the shoulder, wider and lighter, so they show beside her hair.)
const STRAP_X := 0.148
const STRAP_X0 := 0.1


static func _strap_x(y: float, y0: float) -> float:
	return lerpf(STRAP_X0, STRAP_X, smoothstep(y0, 1.81, y))


static func _harness(b) -> void:
	# the band
	var band := []
	for k in 56:
		band.append(_ts(BAND_Y, TAU * k / 56.0, D_STRAP))
	_strap(b, band, 0.028, 0.005, true, true)
	# the O-ring under her bust, between the cups
	# (in front of her cups' inner faces: the fitted surface sinks into her cleavage just under the V, and hid it)
	var ry := BAND_Y + 0.022
	var rz := maxf(F.torso_front(ry, 0.0, 0.0, BRIDGE).z, maxf(F.torso_front(ry, 0.03, 0.0, BRIDGE).z, F.torso_front(ry, -0.03, 0.0, BRIDGE).z))
	var rc := [Vector3(0.0, ry, rz + 0.008), Vector3(0.0, 0.2, 1.0).normalized()]
	b.paint(Color(1, 1, 1, 1), P_IRON)
	_torus(b, rc[0], rc[1], 0.026, 0.0066, 16, 6)
	for side: float in [-1.0, 1.0]:
		# down the V: from the cup's top to the ring
		var v := []
		for i in 8:
			var ax := lerpf(0.012, CUP_X - 0.006, pow(float(i) / 7.0, 1.15))
			v.append(_tf(_cup_line(ax, 0.1) - 0.004, ax * side, D_STRAP - 0.0005))
		v.reverse()
		_strap(b, v, 0.015, 0.004, false)
		# over the shoulder: up from the cup's outer top, over the trapezius, down her back to the top's back
		var lo := 1.84
		var hi := 1.96
		for k in 24:
			var ym := (lo + hi) * 0.5
			if F.torso_point(ym, 0.0, BRIDGE).x > STRAP_X:
				lo = ym
			else:
				hi = ym
		var ytop := lo
		var y0 := _cup_line(STRAP_X0, 0.1) - 0.007
		var s := []
		for i in 12:
			var t := float(i) / 11.0
			var y := lerpf(y0, ytop, 1.0 - pow(1.0 - t, 2.2))
			s.append(_tf(y, _strap_x(y, y0) * side, D_STRAP + 0.0012))
		for i in range(1, 10):
			var t := float(i) / 9.0
			var y := lerpf(ytop, BACK_Y - 0.004, pow(t, 2.2))
			var x := lerpf(STRAP_X, 0.11, smoothstep(1.8, BACK_Y, y))
			s.append(_tb(y, x * side, D_STRAP + 0.0012))
		_strap(b, s, 0.032, 0.005, true)
		# on round the cup's outer side to the band
		var o := []
		for i in 7:
			var t := float(i) / 6.0
			var ax := lerpf(STRAP_X0, 0.168, t)
			var y := lerpf(y0 + 0.004, BAND_Y + 0.01, pow(t, 0.8))
			o.append(_tf(y, ax * side, D_STRAP))
		_strap(b, o, 0.018, 0.0045, true)
		# its buckle, up on her chest
		var yb := 1.765
		var e := _tf(yb, _strap_x(yb, y0) * side, D_STRAP + 0.0065)
		var e2 := _tf(yb + 0.01, _strap_x(yb + 0.01, y0) * side, D_STRAP + 0.0065)
		var up: Vector3 = ((e2[0] as Vector3) - (e[0] as Vector3)).normalized()
		var nrm: Vector3 = e[1]
		var rt := up.cross(nrm).normalized()
		b.paint(Color(1, 1, 1, 1), P_SILVER)
		_loop(b, _rect_pts(e[0], rt, up, 0.021, 0.012), nrm, 0.0028, 5)
		b.paint(Color(1, 1, 1, 1), P_SILVER)
		b.group()
		b.round_tube([(e[0] as Vector3) - up * 0.011 + nrm * 0.0015, (e[0] as Vector3) + up * 0.011 + nrm * 0.0015], rt, 4,
				func(_t: float) -> float: return 0.0018)
		# rivets: where the strap meets the cup, and along the band
		var rv := _tf(y0 + 0.008, (STRAP_X0 + 0.002) * side, D_STRAP + 0.0065)
		b.paint(Color(1, 1, 1, 1), P_SILVER)
		_rivet(b, rv[0], rv[1], 0.005)
		for ax: float in [0.06, 0.12]:
			var rb := _tf(BAND_Y, ax * side, D_STRAP + 0.005)
			b.paint(Color(1, 1, 1, 1), P_SILVER)
			_rivet(b, rb[0], rb[1], 0.0045)


# Dark claws on her fingertips and thumb (the hand's rule: they close with her fingers).
static func _hand_claws(b, side: float) -> void:
	var z0 := K.curve(F.ARM_ZS, 1.0) + 0.004
	for f in 4:
		var z := z0 + lerpf(0.026, -0.025, f / 3.0)
		var tip: float = 1.072 + [0.08, 0.09, 0.085, 0.068][f]
		_claw(b, [Vector3((tip - 0.006) * side, F.ARM_Y - 0.0165, z), Vector3((tip + 0.004) * side, F.ARM_Y - 0.0185, z),
				Vector3((tip + 0.011) * side, F.ARM_Y - 0.026, z), Vector3((tip + 0.014) * side, F.ARM_Y - 0.035, z)], 0.0048)
	var t0 := Vector3(1.062 * side, F.ARM_Y - 0.02, z0 + 0.06)
	var dir := Vector3(0.032 * side, -0.008, 0.008).normalized()
	_claw(b, [t0 - dir * 0.006, t0 + dir * 0.006, t0 + dir * 0.013 + Vector3(0, -0.006, 0), t0 + dir * 0.015 + Vector3(0, -0.014, 0)], 0.0052)


# ---------------- the lower outfit: belts, gem buckle, potions, paw claws, the loincloth ----------------

static func _put_lower_outfit(sk: Skeleton3D, panels := false) -> void:
	K.put(sk, "SkunkDemon_Belts", _belts_mesh(), _material(false))
	GK.put_paneled(sk, "SkunkDemon_Loincloth", _loin_mesh(), _material(true), panels)


static func _lower_outfit_meshes() -> Array:
	return [_belts_mesh(), _loin_mesh()]


# The belts' middle line at th (from her front toward her left): the upper one higher at her right, the lower one
# higher at her left, so they slant across each other and cross at her left hip.
static func _belt_y(k: int, th: float) -> float:
	if k == 0:
		return 1.205 - 0.03 * sin(th)
	return 1.135 + 0.03 * sin(th)


const BELT_D := [0.0065, 0.0115]


# A belt (rigid on her hips: a thigh swinging under it doesn't bend it).
static func _belt_rule(p: Vector3) -> Dictionary:
	return F.body_weights(Vector3(p.x, maxf(p.y, 1.21), p.z))


static func _belts_mesh() -> ArrayMesh:
	if _cache.has("belts"):
		return _cache["belts"]
	var b := K.Bag.new()
	b.use(_belt_rule)
	for k in 2:
		var pts := []
		for i in 56:
			var th := TAU * i / 56.0
			var y := _belt_y(k, th)
			pts.append(_ts(y, PI * 0.5 - th, BELT_D[k]))
		_strap(b, pts, 0.036, 0.0062, true, true)
	_gem_buckle(b)
	_iron_buckle(b, 0.62)
	b.use(["hips"])
	_potion(b, -1.2, P_POTION_T)
	_potion(b, 1.2, P_POTION_A)
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		for k in 4:
			var c := _toe(side, k)
			_claw(b, [Vector3(c.x, 0.034, c.z + 0.019), Vector3(c.x, 0.033, c.z + 0.035), Vector3(c.x, 0.02, c.z + 0.048),
					Vector3(c.x, 0.006, c.z + 0.054)], 0.0068)
	_cache["belts"] = b.commit()
	return _cache["belts"]


# The big buckle on the upper belt: a silver diamond setting holding a faceted teal gem (it glows faintly).
static func _gem_buckle(b) -> void:
	var e := _ts(_belt_y(0, 0.0), PI * 0.5, BELT_D[0] + 0.0065)
	var c: Vector3 = e[0]
	var nrm: Vector3 = e[1]
	var up := (Vector3.UP - nrm * nrm.dot(Vector3.UP)).normalized()
	var rt := up.cross(nrm).normalized()
	var hh := 0.037
	var hw := 0.031
	# the backing plate (a diamond slab)
	var rims := []
	for z: float in [-0.004, 0.002]:
		var ring := []
		for q in [up * hh * 1.08, rt * hw * 1.08, -up * hh * 1.08, -rt * hw * 1.08]:
			ring.append(c + (q as Vector3) + nrm * z)
		rims.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SILVER)
	b.tube(rims, true)
	# the setting's frame
	var fr := []
	for k in 16:
		var a := TAU * k / 16.0
		var ca := cos(a)
		var sa := sin(a)
		# (a diamond with its corners eased: |x| / hw + |y| / hh = 1, rounded)
		var s := 1.0 / pow(pow(absf(ca), 1.15) + pow(absf(sa), 1.15), 1.0 / 1.15)
		fr.append(c + nrm * 0.004 + (rt * ca * hw + up * sa * hh) * s)
	b.paint(Color(1, 1, 1, 1), P_SILVER)
	_loop(b, fr, nrm, 0.0034, 6)
	# little prongs at its four points
	for q in [up * hh, rt * hw, -up * hh, -rt * hw]:
		b.paint(Color(1, 1, 1, 1), P_SILVER)
		_rivet(b, c + nrm * 0.006 + (q as Vector3) * 0.86, nrm, 0.0038)
	# the gem: a rim, a crown of eight facets, a table
	var g0 := c + nrm * 0.003
	var rim := []
	var crown := []
	for k in 8:
		var a := TAU * k / 8.0 + PI * 0.5
		var ca := cos(a)
		var sa := sin(a)
		var s := 1.0 / pow(pow(absf(ca), 1.15) + pow(absf(sa), 1.15), 1.0 / 1.15)
		rim.append(g0 + (rt * ca * hw + up * sa * hh) * s * 0.84)
		crown.append(g0 + nrm * 0.0095 + (rt * ca * hw + up * sa * hh) * s * 0.5)
	var table := g0 + nrm * 0.0125
	b.paint(Color(1, 1, 1, 1), P_GEM)
	for k in 8:
		var k2 := (k + 1) % 8
		var mid: Vector3 = (rim[k] + rim[k2] + crown[k] + crown[k2]) * 0.25
		_facet(b, rim[k], rim[k2], crown[k], mid - g0 + nrm * 0.01)
		_facet(b, rim[k2], crown[k2], crown[k], mid - g0 + nrm * 0.01)
		_facet(b, crown[k], crown[k2], table, nrm)


# The iron buckle on the lower belt at th (her front-left), its prong across.
static func _iron_buckle(b, th: float) -> void:
	var e := _ts(_belt_y(1, th), PI * 0.5 - th, BELT_D[1] + 0.0068)
	var e2 := _ts(_belt_y(1, th + 0.05), PI * 0.5 - th - 0.05, BELT_D[1] + 0.0068)
	var nrm: Vector3 = e[1]
	var along: Vector3 = ((e2[0] as Vector3) - (e[0] as Vector3)).normalized()
	var up := nrm.cross(along).normalized()
	if up.y < 0.0:
		up = -up
	b.paint(Color(1, 1, 1, 1), P_IRON)
	_loop(b, _rect_pts(e[0], along, up, 0.017, 0.023), nrm, 0.003, 5)
	b.paint(Color(1, 1, 1, 1), P_IRON)
	b.group()
	b.round_tube([(e[0] as Vector3) - along * 0.016, (e[0] as Vector3) + along * 0.014], up, 4,
			func(_t: float) -> float: return 0.0019)


# A round potion flask hung from the lower belt at th: its bulb of glowing liquid, a glass neck, a cork, tied on.
static func _potion(b, th: float, part: float) -> void:
	var yb := _belt_y(1, th)
	var a := PI * 0.5 - th
	var base := F.torso_out(yb - 0.075, a, 0.0, BRIDGE)
	var nrm := F.torso_normal(yb - 0.075, a, BRIDGE)
	nrm = Vector3(nrm.x, 0.0, nrm.z).normalized()
	var c := base + nrm * 0.085
	var R := 0.035
	# the bulb (UV.y 0 at its bottom .. 1 its top: the shader fills it to a level)
	b.group()
	b.paint(Color(1, 1, 1, 1), part)
	b.blob(c, 8, 12, func(d: Vector3) -> Vector3: return d * R * Vector3(1.0, 0.96, 1.0))
	# the neck
	var nk := []
	for k in 4:
		var y := c.y + R * 0.8 + k * 0.012
		var r := lerpf(0.0125, 0.0105, k / 3.0) + (0.0025 if k == 3 else 0.0)
		var ring := []
		for j in 10:
			var q := TAU * j / 10.0
			ring.append(Vector3(c.x + cos(q) * r, y, c.z + sin(q) * r))
		nk.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GLASS)
	b.tube(nk, false)
	# the cork
	var ck := []
	for k in 3:
		var y := c.y + R * 0.8 + 0.028 + k * 0.011
		var r: float = [0.0098, 0.0118, 0.0122][k]
		var ring := []
		for j in 10:
			var q := TAU * j / 10.0
			ring.append(Vector3(c.x + cos(q) * r, y, c.z + sin(q) * r))
		ck.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CORK)
	b.tube(ck, true)
	# tied on: a cord round the neck and a leather tab up to the belt
	var cy := c.y + R * 0.8 + 0.017
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	_torus(b, Vector3(c.x, cy, c.z), Vector3.UP, 0.0128, 0.0022, 10, 4)
	var top := _ts(yb, a, BELT_D[1] + 0.0065)
	var mid := ((top[0] as Vector3) + Vector3(c.x, cy, c.z)) * 0.5 + nrm * 0.004
	_strap(b, [top, [mid, nrm], [Vector3(c.x, cy, c.z) - nrm * 0.012, nrm]], 0.012, 0.003, false)


# ---------------- the loincloth: a long ragged panel in front, a shorter one behind ----------------

const LOIN_TOP := 1.217
const LOIN_ROWS := 18
const LOIN_COLS := 18


# Torn teeth along a hem at x: 0 at each point, up to a notch's depth between them.
static func _teeth(x: float, wdt: float, depth: float, seed: int) -> float:
	var u := x / wdt + 40.0
	var k := floori(u)
	var f := u - k
	var dd := depth * (0.3 + 0.7 * _h(k * 13 + seed))
	return dd * pow(1.0 - absf(f * 2.0 - 1.0), 0.8)


# Her legs' fur surface at height y nearest x: the front-most (or back-most) z of either leg there (nan: none).
static func _leg_z(x: float, y: float, front: bool) -> float:
	var best := NAN
	var yy := clampf(y, 0.45, 1.05)
	for s: float in [-1.0, 1.0]:
		for k in 36:
			var a := TAU * k / 36.0
			if (cos(a) > -0.2) != front:
				continue
			var p := F.leg_point(s, yy, a, _leg_d(yy, a) + 0.012)
			if absf(p.x - x) < 0.014:
				best = p.z if is_nan(best) else (maxf(best, p.z) if front else minf(best, p.z))
	return best


# What the front panel must clear at (x, y): her front, then her thighs (with their fur).
static func _front_need(x: float, y: float) -> float:
	var z := -1.0
	if y >= 1.0:
		z = F.torso_front(y, x, 0.0, BRIDGE).z
	if y < 1.08:
		var lz := _leg_z(x, y, true)
		if not is_nan(lz):
			z = maxf(z, lz)
	return z


# ...and the back panel: her seat, then the backs of her thighs.
static func _back_need(x: float, y: float) -> float:
	var z := 1.0
	if y >= 1.02:
		z = F.torso_out(y, F.back_a(y, x), 0.0, BRIDGE).z
	if y < 1.08:
		var lz := _leg_z(x, y, false)
		if not is_nan(lz):
			z = minf(z, lz)
	return z


static func _loin_mesh() -> ArrayMesh:
	if _cache.has("loin"):
		return _cache["loin"]
	var b := K.Bag.new()
	b.use(GK.panel_rule(F.rule(), 1.15, 0.95, 0.0, false, 0.3))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_LOIN)
	_panel(b, true)
	b.group()
	b.paint(Color(0, 1, 1, 1), P_LOIN)
	_panel(b, false)
	_cache["loin"] = b.commit()
	return _cache["loin"]


# One panel: columns straight down from under the belts to its own torn hem, resting on whatever it must clear above
# (it falls straight from the fullest), soft folds growing toward the hem.
static func _panel(b, front: bool) -> void:
	var rows := []
	for i in LOIN_ROWS + 1:
		rows.append([])
	for j in LOIN_COLS + 1:
		var u := float(j) / LOIN_COLS * 2.0 - 1.0
		var top: float
		var hem: float
		var hw: float
		if front:
			hw = 0.072
			top = LOIN_TOP
			var xh := u * 0.066
			hem = 0.615 - 0.06 * F.g(xh + 0.014, 0.03) + 0.035 * smoothstep(0.03, 0.066, absf(xh)) + _teeth(xh, 0.016, 0.04, 11)
		else:
			hw = 0.092
			var xa := absf(u * hw)
			# its top tucked under the lower belt, whole (round 9: the tail now comes out above the belts)
			top = 1.142
			hem = 0.72 - 0.04 * F.g(u * hw - 0.02, 0.04) + 0.03 * smoothstep(0.04, 0.09, xa) + _teeth(u * hw, 0.018, 0.045, 23)
		var zr := -1.0 if front else _back_need(clampf(u * hw, -0.08, 0.08), 1.06) - 0.012
		for i in LOIN_ROWS + 1:
			var t := float(i) / LOIN_ROWS
			var y := lerpf(top, hem, pow(t, 1.15))
			var w := hw * lerpf(1.0, 0.88, smoothstep(1.1, 0.65, y))
			var x := u * w
			var clear := lerpf(0.0045, 0.012, smoothstep(1.13, 1.0, y))
			var z: float
			if front:
				z = _front_need(x, y) + clear
				zr = maxf(zr, z)
				z = zr
			else:
				z = _back_need(x, y) - clear
				zr = minf(zr, z)
				z = zr
			# soft folds (more toward the hem), and the hem flaring a touch
			var fold := smoothstep(1.08, 0.7, y)
			var dz := 0.0045 * fold * sin(u * 7.5 + (0.7 if front else 2.1)) + 0.002 * fold * sin(u * 15.0 + 1.3)
			x += 0.006 * fold * u
			rows[i].append(Vector3(x, y, z + (dz if front else -dz)))
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1) if front else Vector3(0, 0, -1))


# ---------------- her outfit's shader ----------------

static func _material(two_sided: bool) -> ShaderMaterial:
	var code := OUTFIT_SHADER.replace("$CULL", ", cull_disabled" if two_sided else "").replace("$CLOTH", GK.CLOTH)
	return K.material("skunk_outfit" + ("2" if two_sided else ""), code)


const OUTFIT_SHADER := """
shader_type spatial;
render_mode diffuse_burley$CULL;

varying vec3 rp;
varying float pidv;
varying vec4 vc;

void vertex() {
	rp = CUSTOM0.xyz;
	pidv = CUSTOM0.w;
	vc = COLOR;
}

uint so_ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float so_h3(vec3 p) {
	ivec3 c = ivec3(floor(p));
	uint h = so_ih(uint(c.x) ^ so_ih(uint(c.y) ^ so_ih(uint(c.z) + 2654435769u)));
	return float(h & 16777215u) / 16777215.0;
}
float so_n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(so_h3(i), so_h3(i + vec3(1, 0, 0)), f.x), mix(so_h3(i + vec3(0, 1, 0)), so_h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(so_h3(i + vec3(0, 0, 1)), so_h3(i + vec3(1, 0, 1)), f.x), mix(so_h3(i + vec3(0, 1, 1)), so_h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float so_aa(float v, vec3 q) { vec3 w = fwidth(q); return mix(v, 0.5, smoothstep(0.35, 1.0, max(w.x, max(w.y, w.z)))); }
$CLOTH

void fragment() {
	int pid = int(pidv + 0.5);
	vec3 N = NORMAL;
	if (!FRONT_FACING) { N = -N; }
	vec3 c = vec3(0.5);
	float rough = 0.7;
	float metal = 0.0;
	float spec = 0.4;
	vec3 em = vec3(0.0);
	float fres = pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 3.0);
	if (pid == 1 || pid == 2) {
		// teal cloth, worn and faded in patches
		vec3 teal = pid == 1 ? vec3(0.16, 0.5, 0.52) : vec3(0.12, 0.43, 0.45);
		float w1 = so_aa(so_n3(rp * 22.0), rp * 22.0);
		float w2 = so_aa(so_n3(rp * 85.0 + vec3(3.1, 0.0, 1.7)), rp * 85.0);
		c = teal * (0.78 + 0.36 * w1);
		c = mix(c, teal * 1.3 + vec3(0.04), smoothstep(0.64, 0.9, w2) * 0.4);
		c *= 0.9 + 0.1 * gk_weave(rp, 900.0);
		float e = UV.y;
		if (pid == 2) {
			// grime toward the torn hem, a few holes worn through near it (their edges dark), stitching under the belt
			c *= mix(1.0, 0.55, smoothstep(0.5, 1.0, e) * (0.55 + 0.45 * w1));
			float hole = so_n3(rp * vec3(34.0, 15.0, 34.0) + vec3(vc.r * 7.0, 0.0, 0.0)) * smoothstep(0.62, 0.9, e) * smoothstep(1.0, 0.94, e);
			if (hole > 0.7) { discard; }
			c *= 1.0 - 0.5 * smoothstep(0.6, 0.7, hole);
			c = mix(c, vec3(0.6, 0.53, 0.4), 0.8 * gk_stitch(e - 0.06, UV.x * 0.15, 0.004, 0.008));
			c = mix(c, teal * 1.5, smoothstep(0.985, 1.0, e) * 0.5);
		} else {
			c *= mix(0.72, 1.0, smoothstep(0.0, 0.2, e));
		}
		c = gk_cloth(c, N, VIEW, 0.3);
		rough = 0.86;
		spec = 0.3;
	} else if (pid == 3) {
		// brown leather: grain, darker worn edges, pale stitching along both edges of its face
		float gr = so_aa(so_n3(rp * 170.0), rp * 170.0);
		float sc = so_aa(so_n3(rp * vec3(30.0, 90.0, 30.0)), rp * 90.0);
		c = vec3(0.5, 0.32, 0.19) * (0.82 + 0.3 * gr);
		c = mix(c, vec3(0.62, 0.43, 0.28), smoothstep(0.7, 0.9, sc) * 0.5);
		float across = abs(vc.r - 0.5) * 2.0;
		c *= mix(1.0, 0.6, smoothstep(0.82, 1.0, across));
		float st = gk_stitch(across - 0.7, UV2.x, 0.06, 0.0075) * step(0.5, vc.b) * smoothstep(0.4, 0.7, vc.g);
		c = mix(c, vec3(0.78, 0.66, 0.46), st * 0.85);
		c = gk_cloth(c, N, VIEW, 0.45);
		rough = 0.58;
		spec = 0.38;
	} else if (pid == 4) {
		// blackened iron
		float gr = so_aa(so_n3(rp * 140.0), rp * 140.0);
		c = vec3(0.26, 0.245, 0.23) * (0.75 + 0.4 * gr);
		metal = 0.8;
		rough = 0.3;
		spec = 0.5;
	} else if (pid == 10) {
		c = vec3(0.74, 0.74, 0.72);
		metal = 0.92;
		rough = 0.28;
		spec = 0.5;
	} else if (pid == 5) {
		// the teal gem: a faint glow, slower than a breath
		vec3 g = vec3(0.24, 0.86, 0.84);
		c = g * 0.55 + vec3(0.5) * fres;
		em = pow(g, vec3(2.2)) * (0.42 + 0.08 * sin(TIME * 1.4));
		rough = 0.08;
		spec = 0.8;
	} else if (pid == 6 || pid == 7) {
		// a flask of glowing liquid, filled to a level that sways a little
		vec3 liq = pid == 6 ? vec3(0.22, 0.86, 0.78) : vec3(0.95, 0.66, 0.2);
		float lvl = 0.66 + 0.02 * sin(UV.x * 6.2832 + TIME * 1.3);
		float fill = smoothstep(lvl + 0.015, lvl - 0.015, UV.y);
		vec3 glass = vec3(0.08, 0.1, 0.1);
		c = mix(glass, liq * (0.55 + 0.25 * (1.0 - UV.y)), fill);
		em = pow(liq, vec3(2.2)) * 0.5 * fill;
		c += vec3(0.45) * fres;
		rough = 0.07;
		spec = 0.7;
	} else if (pid == 11) {
		c = vec3(0.1, 0.13, 0.13) + vec3(0.5) * fres;
		rough = 0.07;
		spec = 0.7;
	} else if (pid == 8) {
		float gr = so_aa(so_n3(rp * 300.0), rp * 300.0);
		c = vec3(0.62, 0.47, 0.31) * (0.75 + 0.35 * gr);
		rough = 0.9;
		spec = 0.25;
	} else if (pid == 9) {
		// dark glossy claws, paler at the tip
		c = mix(vec3(0.07, 0.065, 0.07), vec3(0.24, 0.22, 0.23), smoothstep(0.5, 1.0, UV.y));
		rough = 0.32;
		spec = 0.55;
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = em;
	NORMAL = N;
}
"""


# What sways: the tail, on four helper bones in a chain off her hips (each at rest exactly on the hips, so without Sway
# the tail just follows them). Every frame, after the animation and the crouch, Sway turns each about its pivot: a slow
# sway side to side that runs up the plume (each bone a beat behind the one below), a damped spring pushed by her
# motion (it streams back as she runs, swings on as she stops), held up off her back when she bends forward.
# (hellhound.gd's Sway, for a tail held up.)
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, side range (radians), pitch range (+ forward),
	#  stiffness, damping, sway amplitude, phase lag]
	const BONES := [
		# (round 9: the tail stands up behind her, its rise 11 cm behind her hair: it may lean back a long way but forward
		# only a little; side to side it swings clear of her elbows, which are well in front of it)
		["skunk.tail0", "hips", "kneeIK.l", Vector2(-0.25, 0.25), Vector2(-0.5, 0.08), 34.0, 5.0, 0.05, 0.0],
		["skunk.tail1", "skunk.tail0", "kneeIK.r", Vector2(-0.3, 0.3), Vector2(-0.35, 0.08), 26.0, 4.0, 0.07, 0.7],
		["skunk.tail2", "skunk.tail1", "elbowIK.l", Vector2(-0.35, 0.35), Vector2(-0.35, 0.1), 20.0, 3.2, 0.09, 1.4],
		["skunk.tail3", "skunk.tail2", "elbowIK.r", Vector2(-0.4, 0.4), Vector2(-0.4, 0.12), 16.0, 2.8, 0.11, 2.1],
	]

	var _b := []
	var _th := []
	var _om := []
	var _last := Vector3.ZERO
	var _vel := Vector3.ZERO
	var _acc := Vector3.ZERO
	var _t := 0.0
	var _ph := 0.0
	var _known := false
	var _ordered := false

	# Adds the helper bones (once; false if the skin was made already without them: the tail then follows the hips).
	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0][0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		if sk.find_bone("hips") < 0:
			return false
		for e in BONES:
			var i := sk.add_bone(e[0])
			sk.set_bone_parent(i, sk.find_bone(e[1]))
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	# A mesh with its stand-in bones swapped for the helper bones (or for the hips).
	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, have: bool) -> ArrayMesh:
		var key := "sway" if have else "plain"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for e in BONES:
			swap[K.bone_index(e[2])] = sk.find_bone(e[0]) if have else K.bone_index("hips")
		var arr := mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		for i in bones.size():
			if swap.has(bones[i]):
				bones[i] = swap[bones[i]]
		arr[Mesh.ARRAY_BONES] = bones
		var fmt := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		if arr[Mesh.ARRAY_CUSTOM1] != null:
			fmt |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
		mesh.set_meta(key, out)
		return out

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _ordered:
			# (after the crouch and anything else that bends her: the rig adds those after the body is built)
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			var piv: Array = load("res://scripts/tall/skunk_demon_props.gd").tail_pivots()
			for i in BONES.size():
				var e: Array = BONES[i]
				var bi := sk.find_bone(e[0])
				var pi := sk.find_bone(e[1])
				if bi < 0 or pi < 0:
					_b.clear()
					return
				_b.append([bi, sk.get_bone_global_rest(pi).affine_inverse() * (piv[i] as Vector3)])
				_th.append(Vector2.ZERO)
				_om.append(Vector2.ZERO)
			_ph = float(get_instance_id() % 1000) * 0.37
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var g := sk.global_transform
		var gb := g.basis.orthonormalized()
		var hips := sk.find_bone("hips")
		var hp := sk.get_bone_global_pose(hips)
		var turn := (hp.basis * sk.get_bone_global_rest(hips).basis.inverse()).orthonormalized()
		var at := g * hp.origin
		var vl := Vector3.ZERO
		var al := Vector3.ZERO
		if _known and dt > 0.0:
			var v := (at - _last) / dt
			var nv := _vel.lerp(v, 1.0 - exp(-dt * 6.0))
			_acc = _acc.lerp((nv - _vel) / dt, 1.0 - exp(-dt * 6.0))
			_vel = nv
			vl = turn.inverse() * (gb.inverse() * _vel)
			al = turn.inverse() * (gb.inverse() * _acc)
			if not vl.is_finite() or vl.length() > 40.0:
				vl = Vector3.ZERO
			if not al.is_finite() or al.length() > 80.0:
				al = Vector3.ZERO
		_last = at
		var speed := Vector2(vl.x, vl.z).length() / maxf(g.basis.get_scale().x, 0.01)
		var run := clampf(speed / 7.0, 0.0, 1.0)
		# (the hips' pitch: bent forward the plume leans back, so it stays off her back and head)
		var bend := clampf(-(turn * Vector3.UP).z, -1.0, 1.0)
		for i in BONES.size():
			var e: Array = BONES[i]
			var bi: int = _b[i][0]
			var piv: Vector3 = _b[i][1]
			var sw := float(e[7]) * (1.0 - 0.4 * run) * (sin(_t * 1.5 + _ph - float(e[8])) + 0.35 * sin(_t * 0.61 + _ph * 1.7 - float(e[8])))
			var pitch := -(0.32 if i == 0 else 0.12) * run - (0.55 if i == 0 else 0.0) * maxf(bend, 0.0)
			pitch += 0.03 * sin(_t * 0.9 + _ph - float(e[8]))
			var push := Vector2(al.x * 0.01, -al.z * 0.008) * (1.0 + i * 0.4)
			var lo := Vector2((e[3] as Vector2).x, (e[4] as Vector2).x)
			var hi := Vector2((e[3] as Vector2).y, (e[4] as Vector2).y)
			var aim := (Vector2(sw, pitch) + push).clamp(lo, hi)
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (float(e[5]) * (aim - th) - float(e[6]) * om) * dt
			th += om * dt
			th = th.clamp(lo, hi)
			_th[i] = th
			_om[i] = om
			var b := Basis(Vector3.BACK, th.x) * Basis(Vector3.RIGHT, th.y)
			sk.set_bone_pose_position(bi, piv - b * piv)
			sk.set_bone_pose_rotation(bi, b.get_rotation_quaternion())
		_known = true


