# The Trash-Talk Imp (demon; Dec 13): the in-game half of the sysadmin pair (his angel is sysop_seraph.gd), a
# pro-gamer imp who wins and lets you know it. An ORIGINAL design, a nod through theme and general traits only (tall,
# lean, wavy short blonde hair, a chin strap and goatee): no real face is modelled, no real team, brand or logo. On the
# shared men's figure (tall_figure_m.gd, M), so his head, upper and lower mix with every other man's; drawn at 60% like
# every demon:
#   - his head (sysop_head.gd, "smug"): the Sysop Seraph's own face, eyes, hair, brows and beard (the angel's dirty
#     blond, sysop_seraph.gd HAIR) on an imp's warm red skin, with gloat_face.gd's wide lopsided grin, hooded eyes,
#     one brow cocked, and short sturdy pointed ears standing out over the headset's cups (Dec 20); a gaming headset over his hair (a padded
#     band, closed cups with a slow rainbow ring round each, a boom mic swung down to the corner of his grin);
#   - an esports jersey: near black, "GG" over "EZ" in big letters on the front with a rainbow running through them
#     (Dec 20, the RL note: it replaced a sash and a small pitchfork crest), magenta collar and cuffs, a flame patch on
#     each sleeve, and the same "GG" over "EZ" across his back (SHADER draws the letters as strokes: `lettering`);
#   - a gold rope chain with a little trophy cup hanging on his chest, over the letters (first place, obviously);
#     magenta sweatbands;
#   - black joggers, a slow rainbow stripe down the outside of each leg, ribbed cuffs into white high-top sneakers
#     (black toe and heel, laces, a glowing rainbow strip round the midsole);
#   - his crown (gloat_horns.gd, "horns_gloat"): two short glossy horns up through his headset's band, each from a
#     ring of rainbow light;
#   - wings: demon_wings.gd's mesh with his own skins: a dark violet membrane with a fine hex mesh in it and a strip of
#     rainbow light along the trailing edge, carbon-weave bones, magenta claws.
# Every rainbow is the same slow hue cycle (one turn in 12 s or more), except the chest's letters (one turn in 4 s, as
# in the approved preview): colour moving, never brightness flashing.
# Model space at rest (tall_kit.gd), skinned by K's Bag; the geometry helpers are sysop_seraph.gd's (SS).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/sysop_head.gd")
const SS = preload("res://scripts/tall/sysop_seraph.gd")
const HORNS = preload("res://scripts/tall/gloat_horns.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")

const NAME := "GloatImp"
const LABEL := "Trash-Talk Imp"
const ROLE := "demon"
const CROWN := "horns_gloat"
const CROWN_LABEL := "RGB"
const PALETTE := {
	"skin": "#c9503f",
	"jersey": "#19131f", "jersey_side": "#3a1232", "magenta": "#ff2aa6", "violet": "#8a3cff", "cyan": "#22d8ff",
	"white": "#f6f2fa", "gold": "#f2c13a", "gold_dark": "#9a6a12",
	"jogger": "#17151a", "rib": "#2a2630", "shoe": "#f5f3f7", "shoe_black": "#1b181e", "sole": "#ece8f0",
	"shell": "#141218", "cushion": "#2c2832",
}

# (Dec 20, the RL note: the Sysop Seraph's face, eyes, hair and beard colours on his red skin.) His head is sysop_head.gd's
# "smug" variant: the angel's own face and hair with the imp's grin, eyes and pointed ears (gloat_face.gd), painted with the angel's HAIR
# colours (sysop_seraph.gd) and the head's own blue eyes; only the skin and what sits on it (tan, blush, lids, lips) are
# the imp's (sysop_head.gd IMP).
# He has no skin colour card of his own (Ted, Dec 19: "doesn't need to have his own skin color"): his PALETTE skin is
# folded into "hellred" by Characters.SKIN_TWINS.

const P_SKIN := 0.0
const P_JERSEY := 1.0     # COLOR.a: 1 the torso, 0.6 an arm, 0.3 a sleeve's hem, 0.5 the collar, 0.2 the jersey's hem
const P_JOGGER := 2.0      # UV.x round the leg (0.25 his outside)
const P_SHOE := 3.0        # COLOR.a: 1 the upper, 0.5 the sole
const P_GOLD := 4.0        # COLOR.a: 1 the trophy, 0.5 the rope chain (UV.y along)
const P_BAND := 5.0        # a sweatband
const P_SHELL := 6.0       # the headset's hard parts (and the mic's foam)
const P_CUSHION := 7.0
const P_RGB := 8.0         # a ring of rainbow light (UV.x round it)
const P_JSHELL := 9.0      # (Dec 14) the hanging jersey and its sleeves: COLOR.a 1 the body, 0.6 a sleeve
const P_CORD := 10.0       # the drawcord: COLOR.a 1 the cord, 0.5 an aglet

const SLEEVE_X := 0.43

static var _cache := {}

# Sara, Dec 13: "All demons should have tails." A thin devil's tail in his own red skin, out over the joggers'
# waistband, swinging down and round with a dark violet spade on the end (his wings' violet, darker).
const DEMON_TAIL := {
	"pts": [Vector3(0, 1.2, -0.105), Vector3(0, 1.185, -0.19), Vector3(-0.02, 1.12, -0.26), Vector3(-0.06, 1.0, -0.305), Vector3(-0.11, 0.885, -0.315), Vector3(-0.17, 0.81, -0.29), Vector3(-0.22, 0.815, -0.25), Vector3(-0.245, 0.875, -0.225)],
	"r": [[0.0, 0.024], [0.3, 0.016], [1.0, 0.009]],
	"sides": 8,
	"n": 40,
	"part": DT.P_GLOSS,
	"col": "#c9503f",
	"col2": "#b23e30",
	"tip": ["spade", 1.5, "#3a1a5a", DT.P_GLOSS],
	"swish": 1.0,
	"stiff": 1.0,
}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var tail := DT.Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var panels: bool = GK.KR.CoatPanels.ensure_bones(sk)    # (and the coat panels: Dec 14, the jersey's hem hangs on them)
	match slot:
		"head":
			# (Dec 20, the RL note: the Sysop Seraph's face, eyes, hair, brows and beard on his own red skin)
			var pal: Dictionary = SS.HAIR.duplicate()
			pal["skin"] = skin
			for k in ["tan", "blush", "lids", "lips", "lips_low"]:
				pal[k] = H.IMP[k]
			H.add(sk, role, pal, "smug")
			K.put(sk, "Gloat_Headset", _headset_mesh(), material(skin))
		"upper":
			K.put(sk, "Gloat_Body", _body_mesh(), material(skin))
			GK.put_paneled(sk, "Gloat_Gear", _gear_mesh(), material(skin), panels)
		"lower":
			K.put(sk, "Gloat_Legs", _legs_mesh(), material(skin))
			DT.put(sk, "Gloat_Tail", DEMON_TAIL if skin_hex == "" else DEMON_TAIL.merged({"col": skin, "col2": skin}, true), tail)


static func hull() -> PackedVector3Array:
	return H.hull("smug")


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HORNS.crown(hull_pts)


# ================================================================ the headset

const CUP := Vector3(0.131, -0.024, -0.026)      # a cup's inner face, from HEAD_C (his left; mirrored)
const BAND_Z := -0.026


static func _headset_mesh() -> ArrayMesh:
	if _cache.has("headset"):
		return _cache["headset"]
	H.hull("smug")
	var b := K.Bag.new()
	b.use(K.HEAD)
	var dc := H.HEAD_C
	for s: float in [-1.0, 1.0]:
		var c := dc + Vector3(CUP.x * s, CUP.y, CUP.z)
		var ax := Vector3(s, 0, 0)
		b.paint(Color(1, 1, 1, 1), P_CUSHION)
		b.group()
		SS._lathe(b, c - ax * 0.004, ax, Vector3.UP, [[0.0, 0.0], [0.027, 0.0], [0.034, 0.002], [0.038, 0.007], [0.039, 0.013], [0.037, 0.017]], 24)
		b.paint(Color(1, 1, 1, 1), P_SHELL)
		b.group()
		SS._lathe(b, c + ax * 0.012, ax, Vector3.UP, [[0.0414, 0.0], [0.043, 0.006], [0.042, 0.015], [0.037, 0.021], [0.03, 0.0235],
				[0.0, 0.0245]], 24)
		# the light ring round the cup's outer face
		b.paint(Color(1, 1, 1, 1), P_RGB)
		_ring(b, c + ax * 0.0345, ax, 0.031, 0.0032, 28, 6)
		# the yoke up to the band
		b.paint(Color(1, 1, 1, 1), P_SHELL)
		b.group()
		b.round_tube(K.spline([c + ax * 0.016 + Vector3.UP * 0.034, c + ax * 0.018 + Vector3.UP * 0.05, c + ax * 0.014 + Vector3.UP * 0.066], 6),
				Vector3.FORWARD, 8, func(_t: float) -> float: return 0.0048)
	# the band: over the hair from one yoke to the other, padded underneath. (Dec 20: since he wears the angel's fuller
	# hair, it clears the swept-back locks too, not only the shell under them: the hair mesh's own points within ~5
	# degrees of each spot, then eased along the band so it arcs smoothly over the top)
	var hv: PackedVector3Array = (H._cache["hair" + "smug"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var rs := []
	var dirs := []
	for k in 25:
		var th := lerpf(-1.18, 1.18, float(k) / 24.0)
		var d := Vector3(sin(th), cos(th), BAND_Z * 2.0).normalized()
		var r := maxf((H._cap_r(d)).length(), (H._head_r(d)).length())
		for p: Vector3 in hv:
			var q := p - dc
			if q.normalized().dot(d) > 0.996:
				r = maxf(r, q.length())
		rs.append(r + 0.007)
		dirs.append(d)
	var pts := []
	for k in 25:
		var r: float = rs[k]
		for n in [-2, -1, 1, 2]:
			r = maxf(r, float(rs[clampi(k + n, 0, 24)]) - 0.002 * absf(n))
		pts.append(dc + (dirs[k] as Vector3) * r)
	var ends := []
	for s: float in [-1.0, 1.0]:
		ends.append(dc + Vector3(CUP.x * s + 0.014 * s, CUP.y + 0.066, CUP.z))
	pts.insert(0, ends[0])
	pts.append(ends[1])
	var path := K.spline(pts, 40)
	var cnt := path.size()
	b.paint(Color(1, 1, 1, 1), P_SHELL)
	b.group()
	b.sweep(path, Vector3.UP, 10, func(i: int, j: int) -> Vector2:
		var a := TAU * j / 10.0
		var t := float(i) / (cnt - 1)
		var w := 0.012 * (1.0 - 0.2 * absf(2.0 * t - 1.0))
		return Vector2(cos(a) * w, sin(a) * 0.0042))
	# the boom mic: from the left cup forward and down to the corner of his mouth, a foam ball on its end
	var c0 := dc + Vector3(CUP.x + 0.02, CUP.y - 0.012, CUP.z + 0.03)
	var tip_dir := Vector3(0.42, -0.5, 0.76).normalized()   # (Dec 20: a little lower and out, clear of the grin)
	var tip := H.surface(tip_dir) + tip_dir * 0.022 + Vector3(0.006, 0.0, 0.0)
	var boom := K.spline([c0, c0 + Vector3(0.002, -0.012, 0.04), dc + Vector3(0.1, -0.08, 0.1), tip], 16)
	b.group()
	b.round_tube(boom, Vector3.UP, 6, func(_t: float) -> float: return 0.0026)
	b.paint(Color(1, 1, 1, 0.5), P_SHELL)
	SS._ellipsoid(b, tip, Basis(), Vector3(0.0085, 0.0085, 0.0085), 6, 10)
	_cache["headset"] = b.commit()
	return _cache["headset"]


# A ring round c facing `ax` (UV.x round it 0..1 for the rainbow).
static func _ring(b, c: Vector3, ax: Vector3, R: float, r: float, n: int, m: int) -> void:
	var nn := ax.normalized()
	var xa := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
	var ya := nn.cross(xa)
	var rows := []
	var uvs := []
	for i in n + 1:
		var a := TAU * float(i) / n
		var q := c + (xa * cos(a) + ya * sin(a)) * R
		var dd := (q - c).normalized()
		var row := []
		var urow := []
		for j in m:
			var bb := TAU * float(j) / m
			row.append(q + dd * cos(bb) * r + nn * sin(bb) * r)
			urow.append(Vector2(float(i) / n, float(j) / m))
		rows.append(row)
		uvs.append(urow)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - c
		var fp := f - nn * f.dot(nn)
		return p - (c + fp.normalized() * R), false, uvs)


# ================================================================ the body: jersey (the torso), arms, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 1), P_JERSEY)
	M.torso(b, 48, 1.0)
	# (Dec 14) his neck is skin above the crew collar (the torso's sheath up the neck was jersey, a wetsuit's turtleneck):
	# the shader paints it, from FOOT_A (painting it per vertex left a sawtooth along the triangles)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_JERSEY)
		M.arm(b, side)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.hand(b, side)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# ================================================================ the gear: collar, hems, chain and trophy, sweatbands

# (Dec 14) The crew collar stands on the line where his neck meets his chest and shoulders (the old one stood on a level
# ring round the neck: low at the sides the torso is far outside that ring, and the two cut each other in a sawtooth).
# _collar_r: how far out his neck-or-torso surface is at (y, th) (measured as the neck's ellipse is, from its middle);
# _collar_foot: the height, round at th, where the torso comes within FOOT_GAP of his neck; _collar_at: a point of
# the collar `dy` up from its foot, `d` off the surface there.
const FOOT_GAP := 0.004


static func _collar_r(y: float, th: float) -> Vector2:
	var zc := M.neck_zc(y)
	var p := SS.neck_at(y, 0.0, th)
	var rn := Vector2(p.x, (p.z - zc) / 1.05).length()
	# (the torso's surface in the same direction, found by turning torso_th's own angle until it points there)
	var t := th
	var q := M.torso_th(y, t, 0.0, 1.0)
	for _i in 5:
		var ang := atan2(q.x, (q.z - zc) / 1.05)
		t += wrapf(th - ang, -PI, PI)
		q = M.torso_th(y, t, 0.0, 1.0)
	return Vector2(rn, Vector2(q.x, (q.z - zc) / 1.05).length())


# (the foot line as a smooth cosine series, fitted to where his torso comes within FOOT_GAP of his neck; the shader
# has the same series to say where his neck's skin starts under the collar)
const FOOT_A := [1.89931, -0.00985, -0.02371, 0.00253, -0.00495, 0.00249]


static func _collar_foot(th: float) -> float:
	var y := 0.0
	for k in FOOT_A.size():
		y += float(FOOT_A[k]) * cos(k * th)
	return y


static func _collar_at(dy: float, d: float, th: float, foot: float) -> Vector3:
	var y := foot + dy
	var r := _collar_r(y, th)
	var rr := maxf(r.x, r.y) + d
	var zc := M.neck_zc(y)
	return Vector3(sin(th) * rr, y, cos(th) * rr * 1.05 + zc)


static func _gear_mesh() -> ArrayMesh:
	if _cache.has("gear"):
		return _cache["gear"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the crew collar: a ribbed band standing round the neck's foot, its top edge rolled (Dec 14: taller, rounder)
	b.paint(Color(1, 1, 1, 0.5), P_JERSEY)
	var rows := []
	var feet := []
	for j in 56:
		feet.append(_collar_foot(TAU * j / 56.0))
	for e: Array in [[-0.004, 0.0006], [-0.0015, 0.004], [0.006, 0.0066], [0.024, 0.0066], [0.031, 0.0056], [0.034, 0.0034],
			[0.0352, 0.0012], [0.034, 0.0006]]:
		var row := []
		for j in 56:
			row.append(_collar_at(float(e[0]), float(e[1]), TAU * j / 56.0, float(feet[j])))
		rows.append(row)
	b.group()
	b.tube(rows, false)
	# (Dec 14) the jersey hangs: from under his chest it stands off him more and more toward a loose hem over the
	# joggers' waist, in long soft folds, fuller behind; its hem turned in (the old jersey was his skin painted)
	b.paint(Color(1, 1, 1, 1), P_JSHELL)
	b.group()
	# (on the coat panels below the hip joint: a knee coming up lifts the hem instead of coming through it)
	b.use(GK.panel_rule(M.rule(), 1.2, 1.0, 1.0))
	GK.shell(b, M, SHELL_TOP, SHELL_HEM, 56, _shell_d, 26, 0.016)
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		# the short sleeves: real sleeves now, roomy and open at the end (raglan-cut: no seam over the shoulder)
		b.paint(Color(1, 1, 1, 0.6), P_JSHELL)
		b.group()
		GK.sleeve(b, M, side, M.ARM_JOIN, SLEEVE_X + 0.012, 24, _sleeve_d)
		# sweatbands
		b.paint(Color(1, 1, 1, 1), P_BAND)
		SS._arm_ring(b, side, [[0.885, -0.002], [0.889, 0.0065], [0.94, 0.0068], [0.944, -0.002]], 20)
	# the gold rope chain: round the back of his neck and down his chest to the trophy
	var pts := []
	for k in 2:
		var s := 1.0 if k == 0 else -1.0
		var seq := [M.torso_front(1.6, 0.004 * s, 0.009), M.torso_front(1.66, 0.03 * s, 0.007), M.torso_front(1.74, 0.056 * s, 0.006),
				M.torso_front(1.82, 0.074 * s, 0.0055), SS.neck_at(1.875, 0.014, 0.9 * s), SS.neck_at(1.885, 0.012, 1.7 * s),
				SS.neck_at(1.884, 0.012, 2.45 * s)]
		if k == 1:
			seq.reverse()
		pts.append_array(seq)
	pts.insert(7, SS.neck_at(1.884, 0.012, PI))
	var path := K.spline(pts, 90)
	b.paint(Color(1, 1, 1, 0.5), P_GOLD)
	b.group()
	var cnt := path.size()
	var fr: Array = K.frames(path, Vector3.FORWARD)
	var rings := []
	var u2s := []
	var along := 0.0
	for i in cnt:
		if i > 0:
			along += ((path[i] as Vector3) - (path[i - 1] as Vector3)).length()
		var ring := []
		for j in 7:
			var a := TAU * j / 7.0
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * 0.0034)
		rings.append(ring)
		u2s.append(Vector2(along, 0.0))
	var base: int = b.v.size()
	for i in cnt:
		for j in 7:
			b.add(rings[i][j], Vector2(float(j) / 7.0, float(u2s[i].x)))
	for i in cnt - 1:
		for j in 7:
			var j2 := (j + 1) % 7
			var o: Vector3 = ((rings[i][j] as Vector3) + (rings[i][j2] as Vector3)) * 0.5 - (path[i] as Vector3)
			b.tri(base + i * 7 + j, base + i * 7 + j2, base + (i + 1) * 7 + j2, o)
			b.tri(base + i * 7 + j, base + (i + 1) * 7 + j2, base + (i + 1) * 7 + j, o)
	# the trophy: a little cup on a stem and a stepped foot, two handles, hanging from the chain's clasp
	var ty := 1.545
	var tn := M.torso_normal(ty, M.front_a(ty, 0.0), 1.0)
	var tc := M.torso_front(ty, 0.0, 0.026)
	var up := (Vector3.UP - tn * Vector3.UP.dot(tn) * 0.5).normalized()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.group()
	SS._lathe(b, tc - up * 0.03, up, Vector3.RIGHT, [[0.0, 0.0], [0.016, 0.0], [0.016, 0.005], [0.012, 0.007], [0.012, 0.01],
			[0.0045, 0.013], [0.0035, 0.024], [0.0055, 0.028], [0.013, 0.032], [0.019, 0.04], [0.021, 0.05], [0.0215, 0.056],
			[0.019, 0.057], [0.0, 0.0565]], 20)
	for s: float in [-1.0, 1.0]:
		var hc := tc - up * 0.03 + up * 0.046 + Vector3.RIGHT * s * 0.022
		SS._torus(b, hc, tn, 0.0085, 0.0022, 14, 5)
	# the clasp from the chain down to the cup's rim
	SS._torus(b, tc - up * 0.03 + up * 0.064, Vector3.RIGHT, 0.006, 0.0018, 12, 5)
	_cache["gear"] = b.commit()
	return _cache["gear"]


const SHELL_TOP := 1.565      # the hanging jersey from just under his chest...
const SHELL_HEM := 0.985      # ...to its hem, over the joggers' waistband


# How far the jersey stands off him at (y, th): nothing at its top (it lies on his chest), more toward the hem, fuller
# behind, less at his sides (his arms hang there), and long soft folds that grow toward the hem.
static func _shell_d(y: float, th: float) -> float:
	var down := smoothstep(SHELL_TOP, 1.06, y)
	var side := 1.0 - 0.45 * pow(absf(sin(th)), 4.0)
	var back := maxf(-cos(th), 0.0)
	var d := 0.0015 + (0.0105 + 0.004 * back) * down * side
	d += 0.0038 * GK.drape(th, 1.0, 0.4) * smoothstep(1.38, 1.0, y) * side
	return d


# The short sleeve: lying on the arm where it starts, roomy and a little flared toward its open end, a soft fold under.
static func _sleeve_d(x: float, phi: float) -> float:
	var t := smoothstep(M.ARM_JOIN, SLEEVE_X, x)
	var under := smoothstep(0.0, -0.9, cos(phi))
	return 0.0015 + 0.0095 * t + 0.004 * under * t + 0.0018 * t * (0.5 + 0.5 * sin(phi * 3.0 + 1.0))


# ================================================================ the legs: joggers and high-tops

const CUFF_TOP := 0.205       # the ribbed cuff, from here down into the high-top
# (Dec 14) Fleece joggers that hang and gather: loose from the thigh down, bloused over a cuff gathered round the ankle
# in stacked folds, ripples behind the knee (garment_kit.gd); a drawcord out under the jersey's hem; slant pockets.
const JOG := {"hem": 0.15, "gather": 0.0065, "cuff_top": CUFF_TOP, "ease_top": 0.004, "ease_knee": 0.017, "hang": 0.079,
		"taper": 0.86, "stack": 0.0046, "knee": 0.0028, "fold_h": 0.27}


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_JOGGER)
		GK.trouser_leg(b, M, side, M.LEG_TOP, JOG.merged({"phase": 0.9 if side > 0.0 else 2.3}), 28)
		SS._sneaker(b, side, true)
	# the waistband's drawcord: two ends hanging out under the jersey's hem, knotted, white aglets
	b.use(["hips"])
	for s: float in [-1.0, 1.0]:
		var top := M.torso_front(1.02, 0.016 * s, 0.006, 1.0)
		var pts := [top, top + Vector3(0.004 * s, -0.03, 0.004), top + Vector3(0.007 * s, -0.06, 0.005), top + Vector3(0.006 * s, -0.082, 0.006)]
		var path := K.spline(pts, 12)
		b.paint(Color(1, 1, 1, 1), P_CORD)
		b.group()
		b.round_tube(path, Vector3.FORWARD, 7, func(t: float) -> float: return 0.0024 * (1.0 + 0.5 * GK.g(t - 0.12, 0.05)))
		b.paint(Color(1, 1, 1, 0.5), P_CORD)
		var e: Vector3 = path[path.size() - 1]
		SS._lathe(b, e - Vector3(0, -0.002, 0), Vector3.DOWN, Vector3.RIGHT, [[0.0, 0.0], [0.0028, 0.0], [0.0026, 0.016], [0.0, 0.0175]], 8)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ his wings: demon_wings.gd's mesh, his own skins

const WING_POS := Vector3(0.12, 1.71, -0.2)
const WING_SCALE := 0.86


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := _wing_materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_POS.x * side, WING_POS.y, WING_POS.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


static func _wing_materials() -> Array:
	if not _cache.has("wing_mats"):
		var out := []
		for code in [WING_SKIN, WING_BONE]:
			var sh := Shader.new()
			sh.code = code.replace("$COMMON", COMMON)
			var m := ShaderMaterial.new()
			m.shader = sh
			out.append(m)
		_cache["wing_mats"] = out
	return _cache["wing_mats"]


const COMMON := """
uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float hi(ivec3 c) { return float(hu(uvec3(c)) & 16777215u) / 16777215.0; }
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
// the shared rainbow (the Prismatic pair's): a hue 0..1 to a colour
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
"""

# The membrane: dark violet, a fine hexagonal mesh pressed into it, a strip of rainbow light along the trailing edge.
const WING_SKIN := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
const vec3 SKIN = vec3(0.17, 0.08, 0.24);
const vec3 DARK = vec3(0.05, 0.03, 0.08);
const vec3 THROUGH = vec3(0.5, 0.12, 0.6);
varying vec2 pv;
varying float thin;
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
$COMMON
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	vec3 c = mix(DARK, SKIN, smoothstep(0.0, 0.4, thin)) * (0.85 + 0.25 * n3(vec3(pv.x * 9.0, across * 7.0, panel * 3.0)));
	// the hex mesh (faded out where it would shimmer)
	vec2 q = vec2(pv.x * 26.0, across * 16.0 + panel * 5.0);
	vec2 r = vec2(1.0, 1.732);
	vec2 a = mod(q, r) - r * 0.5;
	vec2 bq = mod(q - r * 0.5, r) - r * 0.5;
	vec2 g = dot(a, a) < dot(bq, bq) ? a : bq;
	float hexd = 0.5 - max(abs(g.x), dot(abs(g), normalize(vec2(1.0, 1.732))));
	float fw = fwidth(hexd);
	float mesh = (1.0 - smoothstep(0.04 - fw, 0.04 + fw, hexd)) * (1.0 - smoothstep(0.05, 0.2, fw));
	c *= 1.0 - 0.35 * mesh * smoothstep(0.1, 0.4, thin);
	// the rainbow strip along the trailing edge, its colours drifting along it (one turn in 14 s)
	float strip = smoothstep(0.945, 0.965, pv.x);
	vec3 rgb = hue(fract(across * 0.5 + panel * 0.17 - TIME * 0.07));
	c = mix(c, rgb * 0.5, strip);
	ALBEDO = L(c);
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
	BACKLIGHT = L(THROUGH) * thin * 0.5;
	EMISSION = L(rgb) * strip * 0.6;
}
"""

# The bones: carbon weave, glossy; the claws (the mesh's pale ones) magenta.
const WING_BONE := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying vec4 vc;
void vertex() {
	lp = VERTEX;
	vc = COLOR;
}
$COMMON
void fragment() {
	vec3 c;
	float rough;
	if (vc.r > 0.4) {
		c = vec3(1.0, 0.16, 0.65);
		rough = 0.25;
	} else {
		vec2 w = vec2(lp.x + lp.z, lp.y - lp.z) * 110.0;
		vec2 cell = floor(w);
		float chk = mod(cell.x + cell.y, 2.0);
		float t = chk > 0.5 ? fract(w.x) : fract(w.y);
		float weave = 0.5 + 0.5 * sin(t * 3.1416);
		weave = mix(weave, 0.6, smoothstep(0.3, 1.0, length(fwidth(w))));
		c = vec3(0.07, 0.065, 0.08) * (0.7 + 0.6 * weave);
		rough = 0.3;
	}
	ALBEDO = L(c);
	ROUGHNESS = rough;
	SPECULAR = 0.55;
}
"""


# ================================================================ the material

static func material(skin: String) -> ShaderMaterial:
	# (a Color sent to a vec3 uniform arrives linearised: send it as seen, the shader turns it linear once)
	var params := {"skin_col": Color(skin).linear_to_srgb()}
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	var code := SHADER.replace("$COMMON", COMMON + GK.CLOTH).replace("$SHELL_HEM", "%.4f" % SHELL_HEM) \
			.replace("$SLEEVE_X", "%.4f" % (SLEEVE_X + 0.012)).replace("$CUFF_TOP", "%.4f" % CUFF_TOP)
	for k in FOOT_A.size():
		code = code.replace("$FOOT_A%d" % k, "%.5f" % float(FOOT_A[k]))
	return K.material("gloat_body", "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + code, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 jersey_col; uniform vec3 jersey_side_col; uniform vec3 magenta_col; uniform vec3 violet_col; uniform vec3 cyan_col;
uniform vec3 white_col; uniform vec3 gold_col; uniform vec3 gold_dark_col;
uniform vec3 jogger_col; uniform vec3 rib_col; uniform vec3 shoe_col; uniform vec3 shoe_black_col; uniform vec3 sole_col;
uniform vec3 shell_col; uniform vec3 cushion_col;
varying vec3 rp;
varying float part;
varying vec4 vc;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
}
$COMMON
float aa(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float lin(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

// block letters as strokes in a unit cell (x 0..1, y 0..1 up): the distance to the nearest stroke's middle
float glyph_g(vec2 p) {
	float d = seg(p, vec2(0.9, 1.0), vec2(0.1, 1.0));
	d = min(d, seg(p, vec2(0.1, 1.0), vec2(0.1, 0.0)));
	d = min(d, seg(p, vec2(0.1, 0.0), vec2(0.9, 0.0)));
	d = min(d, seg(p, vec2(0.9, 0.0), vec2(0.9, 0.45)));
	return min(d, seg(p, vec2(0.9, 0.45), vec2(0.52, 0.45)));
}
float glyph_e(vec2 p) {
	float d = seg(p, vec2(0.1, 0.0), vec2(0.1, 1.0));
	d = min(d, seg(p, vec2(0.1, 1.0), vec2(0.9, 1.0)));
	d = min(d, seg(p, vec2(0.1, 0.5), vec2(0.7, 0.5)));
	return min(d, seg(p, vec2(0.1, 0.0), vec2(0.9, 0.0)));
}
float glyph_z(vec2 p) {
	float d = seg(p, vec2(0.1, 1.0), vec2(0.9, 1.0));
	d = min(d, seg(p, vec2(0.9, 1.0), vec2(0.1, 0.0)));
	return min(d, seg(p, vec2(0.1, 0.0), vec2(0.9, 0.0)));
}

// the back's lettering: "GG" over "EZ" (u across as seen from behind, y up; metres)
float lettering(vec2 q, out float edge) {
	float w = 0.088;
	float h = 0.11;
	float gap = 0.026;
	float d = 9.0;
	for (int row = 0; row < 2; row++) {
		float y0 = row == 0 ? 1.68 : 1.52;
		for (int k = 0; k < 2; k++) {
			float x0 = k == 0 ? -w - gap * 0.5 : gap * 0.5;
			vec2 p = vec2((q.x - x0) / w, (q.y - y0) / h);
			// (a little italic: leaning into the win)
			p.x -= (p.y - 0.5) * 0.18;
			float g = row == 0 ? glyph_g(p) : (k == 0 ? glyph_e(p) : glyph_z(p));
			d = min(d, g * w);
		}
	}
	edge = d - 0.0125;
	return d - 0.0095;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.55;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	float ax = abs(rp.x);
	float tcyc = TIME * 0.075;
	vec3 nv = normalize(NORMAL);
	// (Dec 14) the hanging jersey and its sleeves (P_JSHELL) are painted as the jersey is
	bool shell = part > 8.5 && part < 9.5;
	float pp = shell ? 1.0 : part;
	// (Dec 14) his neck above the crew collar is skin: the torso is jersey right up its sheath, and this says where the
	// skin starts, halfway up the collar (hidden under it), by the collar's own foot line (gloat_imp.gd FOOT_A)
	if (!shell && part > 0.5 && part < 1.5 && vc.a > 0.99 && rp.y > 1.84) {
		float th = atan(rp.x, (rp.z + 0.0024) / 1.05);
		float foot = $FOOT_A0 + $FOOT_A1 * cos(th) + $FOOT_A2 * cos(2.0 * th) + $FOOT_A3 * cos(3.0 * th) + $FOOT_A4 * cos(4.0 * th)
				+ $FOOT_A5 * cos(5.0 * th);
		if (rp.y > foot + 0.017) { pp = 0.0; }
	}
	if (part > 9.5) {
		// ---- the drawcord: a white braid, its aglets black and glossy
		if (vc.a > 0.75) {
			float br = 0.5 + 0.5 * sin((UV.x * 2.0 + UV.y * 26.0) * 6.2832);
			br = mix(br, 0.5, smoothstep(0.3, 1.0, fwidth(UV.y * 26.0)));
			c = white_col * (0.78 + 0.22 * br);
			rough = 0.8;
			spec = 0.25;
		} else {
			c = shoe_black_col;
			rough = 0.2;
			spec = 0.6;
		}
	} else if (pp < 0.5) {
		c = skin_col * (0.985 + 0.03 * n3(rp * 140.0));
		c = mix(c, c * vec3(1.03, 0.9, 0.88), 0.4 * smoothstep(1.07, 1.1, ax));
	} else if (pp < 1.5) {
		// ---- the jersey: near black with a fine mesh sheen, darker magenta side panels
		float mesh = 0.5 + 0.5 * sin(rp.x * 900.0) * sin(rp.y * 900.0);
		mesh = mix(mesh, 0.5, smoothstep(0.3, 1.0, length(fwidth(rp.xy * 900.0)) / 3.0));
		c = jersey_col * (0.92 + 0.14 * mesh);
		// (Dec 14) a tone-on-tone sublimated print: his wings' hex mesh, rising from the hem and fading up his chest
		vec2 hq = vec2(rp.x * 0.8 + rp.z * 0.6, rp.y) * 46.0;
		vec2 hr = vec2(1.0, 1.732);
		vec2 ha = mod(hq, hr) - hr * 0.5;
		vec2 hb = mod(hq - hr * 0.5, hr) - hr * 0.5;
		vec2 hg = dot(ha, ha) < dot(hb, hb) ? ha : hb;
		float hexd = 0.5 - max(abs(hg.x), dot(abs(hg), normalize(vec2(1.0, 1.732))));
		float hex = lin(hexd, 0.05) * (1.0 - smoothstep(0.2, 0.6, length(fwidth(hq))));
		c = mix(c, jersey_side_col * 1.3, hex * 0.35 * smoothstep(1.62, 1.05, rp.y));
		rough = 0.5;
		spec = 0.45;
		if (vc.a > 0.9) {
			float ang = atan(rp.x, rp.z);
			float sidep = smoothstep(1.25, 1.4, abs(ang)) * smoothstep(1.95, 1.8, abs(ang));
			c = mix(c, jersey_side_col * (0.92 + 0.14 * mesh), sidep);
			if (rp.z > 0.0) {
				// (Dec 20, the RL note) "GG" over "EZ" across his chest (the back's letters, a little lower), a rainbow
				// running through them on a slant, dark edged, glowing softly; the chain and trophy hang over them
				float edge;
				float lt = lettering(vec2(rp.x, rp.y + 0.03), edge);
				vec3 rgb = hue(fract(rp.x * 2.2 - rp.y * 1.1 + TIME * 0.25));
				c = mix(c, vec3(0.01), aa(edge - 0.002));
				c = mix(c, rgb, aa(lt));
				emit += rgb * aa(lt) * 1.1;
			} else {
				float edge;
				float lt = lettering(vec2(-rp.x, rp.y), edge);
				c = mix(c, magenta_col, aa(edge));
				c = mix(c, white_col, aa(lt));
			}
			// (Dec 14) raglan seams from the collar down to each armpit, front and back, flatlock-stitched in magenta;
			// a stitched seam down each side
			vec2 rq = vec2(ax, rp.y);
			float rs = seg(rq, vec2(0.075, 1.875), vec2(0.215, 1.7));
			float rl = dot(rq - vec2(0.075, 1.875), normalize(vec2(0.14, -0.175)));
			c *= 1.0 - 0.35 * lin(rs, 0.0012);
			c = mix(c, magenta_col * 0.8, gk_stitch(rs - 0.0035, rl, 0.0007, 0.006) * 0.8);
			c = mix(c, magenta_col * 0.8, gk_stitch(rs + 0.0035, rl, 0.0007, 0.006) * 0.8);
			float sd0 = abs(abs(ang) - 1.5708);
			c *= 1.0 - 0.3 * lin(sd0 * 0.17, 0.0008) * step(rp.y, 1.68);
			if (!shell && rp.y < 1.02) {
				c = jogger_col * (0.95 + 0.06 * n3(rp * 300.0));
				rough = 0.85;
				spec = 0.2;
			}
			if (shell) {
				// the hem: a turned-up band with a magenta tipping line; its inside a little darker
				float hb = smoothstep($SHELL_HEM + 0.017, $SHELL_HEM + 0.015, rp.y);
				c = mix(c, jersey_col * 0.85, hb);
				c *= 1.0 - 0.4 * lin(rp.y - ($SHELL_HEM + 0.016), 0.0008);
				c = mix(c, magenta_col, lin(rp.y - ($SHELL_HEM + 0.008), 0.0022) * step(0.0, dot(nv, VIEW)));
				if (!FRONT_FACING) { c *= 0.55; }
			}
			c = gk_cloth(c, nv, VIEW, 0.5);
		} else if (vc.a > 0.55 && vc.a < 0.75) {
			// an arm: the short sleeve, a flame patch on its outside; bare beyond
			if (!shell && ax > 0.415) {
				c = skin_col * (0.985 + 0.03 * n3(rp * 140.0));
				c = mix(c, c * vec3(1.03, 0.9, 0.88), 0.4 * smoothstep(1.07, 1.1, ax));
				rough = 0.55;
				spec = 0.35;
			} else if (shell && ax > $SLEEVE_X - 0.008) {
				// the sleeve's end: a magenta rib with a white stripe, turned in
				float rb = 0.5 + 0.5 * sin(UV.x * 6.2832 * 70.0);
				rb = mix(rb, 0.5, smoothstep(0.3, 1.0, fwidth(UV.x * 70.0)));
				c = magenta_col * (0.82 + 0.22 * rb);
				c = mix(c, white_col, lin(ax - ($SLEEVE_X - 0.0015), 0.0018));
				rough = 0.7;
				c = gk_cloth(c, nv, VIEW, 0.3);
			} else {
				vec2 pq = vec2(ax - 0.36, rp.z);
				float top = rp.y - 1.821;
				if (top > 0.0) {
					float pr = max(abs(pq.x) - 0.026, abs(pq.y) - 0.022);
					c = mix(c, white_col, aa(pr - 0.004));
					// the flame: a teardrop, magenta to gold
					vec2 f = vec2(pq.y, -pq.x) / 0.02;
					float fl = length(vec2(f.x * (1.0 + 0.6 * max(f.y, 0.0)), f.y * 0.75)) - 0.65 + 0.25 * max(f.y, 0.0);
					c = mix(c, mix(magenta_col, gold_col, clamp(0.5 - f.y * 0.5, 0.0, 1.0)), aa(fl * 0.02) * aa(pr - 0.004));
					// (its stitched border)
					c = mix(c, jersey_col, gk_stitch(pr - 0.0015, pq.x + pq.y, 0.0005, 0.004) * 0.7);
				}
				c = gk_cloth(c, nv, VIEW, 0.5);
			}
		} else {
			// collar, sleeve hems, the jersey's hem: magenta rib with a white stripe
			float rb = 0.5 + 0.5 * sin(atan(rp.x, rp.z) * 200.0 + rp.y * 0.0);
			rb = mix(rb, 0.5, smoothstep(0.3, 1.0, fwidth(atan(rp.x, rp.z) * 200.0) / 3.0));
			c = magenta_col * (0.85 + 0.2 * rb);
			if (vc.a < 0.25) { c = jersey_col * (0.9 + 0.15 * rb); c = mix(c, magenta_col, lin(rp.y - 1.017, 0.003)); }
			if (vc.a > 0.25 && vc.a < 0.4) { c = mix(c, white_col, lin(ax - (0.43 - 0.014), 0.0025)); }
			rough = 0.7;
		}
	} else if (part < 2.5) {
		// ---- joggers: soft black fleece, ribbed cuffs, a slow rainbow stripe down the outside
		// (Dec 14: brushed fleece with a soft nap, seams stitched, slant pockets, cloth shading over the new folds)
		c = jogger_col * (0.92 + 0.1 * n3(rp * 260.0)) * (0.96 + 0.06 * gk_weave(rp, 2600.0));
		rough = 0.9;
		spec = 0.2;
		if (rp.y < $CUFF_TOP) {
			float rb = 0.5 + 0.5 * sin(UV.x * 6.2832 * 40.0);
			c = rib_col * (0.8 + 0.3 * rb);
			c = gk_cloth(c, nv, VIEW, 0.1);
		} else {
			// the inseam and the outseam (beside the stripe)
			float circ = 0.62;
			c *= 1.0 - 0.3 * lin((UV.x - 0.75) * circ, 0.0008);
			c = mix(c, rib_col * 1.6, gk_stitch((UV.x - 0.75) * circ - 0.003, rp.y, 0.0005, 0.006) * 0.6);
			// a slant pocket on each hip: the opening's dark slit, stitched round, the bag's outline stitched below
			float pv = clamp((0.99 - rp.y) / 0.13, 0.0, 1.0);
			float pd = (UV.x - mix(0.115, 0.205, pv)) * circ;
			float inside_p = step(0.86, rp.y) * step(rp.y, 0.99);
			c = mix(c, vec3(0.0), lin(pd, 0.0012) * inside_p * 0.9);
			c = mix(c, rib_col * 1.7, gk_stitch(pd + 0.005, rp.y, 0.0005, 0.006) * inside_p * 0.6);
			float bag = max(abs(rp.y - 0.92) - 0.075, abs((UV.x - 0.17) * circ) - 0.045);
			c = mix(c, rib_col * 1.5, gk_stitch(bag, (UV.x + rp.y) * circ, 0.0005, 0.006) * 0.3 * step(rp.y, 0.99));
			float sd = abs(UV.x - 0.25);
			float st = lin(sd, 0.012);
			vec3 rgb = hue(fract(rp.y * 0.9 - tcyc));
			c = mix(c, rgb * 0.55, st);
			emit += L(rgb) * st * 0.35;
			if (!FRONT_FACING) { c *= 0.5; }
			c = gk_cloth(c, nv, VIEW, 0.15);
		}
	} else if (part < 3.5) {
		// ---- high-tops: white, black toe and heel, black laces; the cupsole white with a rainbow strip round it
		float xc = rp.x - sign(rp.x) * 0.145303;
		if (vc.a > 0.75) {
			c = shoe_col * (0.95 + 0.06 * n3(rp * 300.0));
			if (rp.z > 0.16 || (rp.z < -0.095 && rp.y < 0.13)) { c = shoe_black_col; }
			if (rp.y > 0.07 && abs(xc) < 0.026 && rp.z > -0.04 && rp.z < 0.14) {
				float lz = fract((rp.z + 0.04) / 0.02);
				c = mix(c, shoe_black_col, lin(lz - 0.5, 0.14));
			}
			// a magenta lightning bolt on the outer side
			vec2 bq = vec2(rp.z + 0.02, rp.y - 0.1) / 0.04;
			float bolt = min(seg(bq, vec2(0.6, 0.9), vec2(-0.1, 0.05)), min(seg(bq, vec2(-0.1, 0.05), vec2(0.25, 0.05)), seg(bq, vec2(0.25, 0.05), vec2(-0.5, -0.9))));
			if (abs(xc) > 0.03) { c = mix(c, magenta_col, aa(bolt - 0.11)); }
			rough = 0.45;
		} else {
			c = sole_col;
			float st = lin(rp.y - 0.02, 0.004);
			vec3 rgb = hue(fract(rp.z * 3.0 + (rp.x > 0.0 ? 0.0 : 0.5) - tcyc));
			c = mix(c, rgb * 0.6, st);
			emit += L(rgb) * st * 0.6;
			c *= 1.0 - 0.35 * smoothstep(0.008, 0.0, rp.y);
			rough = 0.7;
		}
	} else if (part < 4.5) {
		// ---- gold: the trophy polished, the rope chain twisted
		c = gold_col;
		if (vc.a < 0.75) {
			float tw = fract(UV.y * 260.0 + UV.x);
			c *= 0.75 + 0.35 * smoothstep(0.0, 0.5, tw) * smoothstep(1.0, 0.5, tw);
		}
		rough = 0.22;
		metal = 0.6;
		spec = 0.6;
		emit += L(gold_col) * 0.03;
	} else if (part < 5.5) {
		c = magenta_col * (0.85 + 0.2 * n3(rp * 900.0));
		c = mix(c, white_col, lin(ax - 0.9145, 0.003));
		rough = 0.95;
		spec = 0.15;
	} else if (part < 6.5) {
		c = vc.a < 0.75 ? shell_col * (0.8 + 0.4 * n3(rp * 2000.0)) : shell_col;
		rough = vc.a < 0.75 ? 0.95 : 0.28;
		spec = 0.5;
	} else if (part < 7.5) {
		c = cushion_col * (0.9 + 0.15 * n3(rp * 600.0));
		rough = 0.8;
	} else {
		vec3 rgb = hue(fract(UV.x - tcyc));
		c = rgb * 0.6;
		emit += L(rgb) * 0.9;
		rough = 0.3;
	}
	ALBEDO = L(clamp(c, 0.0, 1.0));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emit;
}
"""
