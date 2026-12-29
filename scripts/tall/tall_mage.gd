# The tall Mage angel (Ted, Dec 6 night: the original KayKit skins rebuilt on the tall body; "whimsy is just as important
# as beauty"). The chibi Mage reimagined as a bookish young star-mage on the tall women's figure (tall_figure.gd, F); her
# head is tall_mage_head.gd. She keeps the Mage's identity: the big periwinkle pointed hat with its crooked tip, the
# orange band and silver star buckle, embroidered stars and a crescent moon, a twinkling star dangling from the tip; the
# violet robe with star buttons, constellations and a grey-blue hem; the orange belt; the magenta of the old cape; brown
# boots with gold cuffs; the teal spellbook at her hip and the glowing crystal on her belt.
#   - the robe: the bodice IS the figure's torso (its fitted-cloth surface, painted: tiny stitched stars), open in a V
#     neckline faced in magenta and piped in gold, a glowing star clasp at its point and three gold star buttons under
#     it, a magenta petal collar standing round the back of her neck; fitted sleeves (painted on the figure's
#     own contoured arms) opening below the elbow into wizard's bell sleeves lined in magenta, a grey-blue cuff trimmed
#     with gold at each opening;
#   - the robe's skirt: two panels from under the belt to just below the knee, opening at the front in a long inverted V
#     over a magenta underskirt (gold stars and a crescent moon), its hem a grey-blue band of gold-stitched runes between
#     gold piping, constellations in glowing thread on its front panels;
#   - an orange leather belt with a silver star buckle; hanging from it, each swinging by gravity off the hips bone
#     (HANG in SHADER): her spellbook (left hip, a ribbon marking her place), a leather satchel stuffed with scrolls
#     (right hip) and a glowing crystal on a little chain;
#   - navy tights, brown boots with gold-banded cuffs, pointed toes curling up at the tips;
#   - the hat, tipped back a little, its brim lined in magenta (hat = true; tall_mage_bare.gd is the same Mage
#     bare-headed, her auburn hair under a gold circlet with a crescent moon holding a glowing crystal);
#   - wings (wings()): white, feather by feather, the primaries' tips washed lavender, the coverts streaked with gold,
#     a few tiny stars twinkling at the tips (tagged for wing_motion.gd).
# Everything that lies on her takes F.rule (or the skirts' weights, from height and the angle round her, as
# lightkeeper.gd's, with the hem's front partly on the shins), so it moves as the skin under it; a GownModifier
# (gown_modifier.gd) trims the legs' swing a little standing, more crouched. Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X
# her left, the T-pose).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/tall_mage_head.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const NAME := "TallMage"
const LABEL := "Mage"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""

# Her crouch (TallRig.crouch): knees forward 32 degrees, so the robe's skirt (on the thighs in front) isn't levered up
# into a shelf; the hips sink as far as the bent legs shorten (thigh 0.567 * (1 - cos 32) + shin 0.463 * (1 - cos 30):
# 0.148), boots flat.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -32.0], "upperleg.r": [Vector3.RIGHT, -32.0],
		"lowerleg.l": [Vector3.RIGHT, 62.0], "lowerleg.r": [Vector3.RIGHT, 62.0],
		"foot.l": [Vector3.RIGHT, -30.0], "foot.r": [Vector3.RIGHT, -30.0],
		"spine": [Vector3.RIGHT, 15.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -15.0],
	},
	"drop": 0.148,
}

# Colours as seen (the shaders turn them linear).
const PALETTE := {
	"skin": "#f4d3c0",
	"robe": "#9a5ecf", "robe_dark": "#4a2a80", "robe_light": "#cbaaf6",
	"magenta": "#c4337f", "magenta_dark": "#6c1446",
	"trim": "#a9b9d8", "trim_dark": "#66779e",
	"gold": "#e8bb52", "gold_light": "#fff1b6",
	"glow": "#a6dcff", "star": "#ffe08a",
	"leather": "#cf6c27", "leather_dark": "#6e3210",
	"silver": "#d9e0ea",
	"book": "#2b9a98", "book_dark": "#11504f", "paper": "#f6eed8", "ribbon": "#c4337f",
	"tights": "#272552",
	"boot": "#8c4b2c", "boot_dark": "#47220f", "sole": "#2a1d1c",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_ROBE := 1.0       # the bodice (the torso): skin above the collar
const P_ARM := 2.0        # the fitted sleeve (the figure's arm, painted)
const P_BELL := 3.0       # the bell sleeves: robe outside, magenta inside; COLOR.a 0.5 the cuff's rolled edge
const P_COLLAR := 4.0
const P_METAL := 5.0      # COLOR.rgb its metal; COLOR.a 0.5 a star button (its face from UV)
const P_UNDER := 6.0      # the magenta underskirt
const P_SKIRT := 7.0      # the robe's skirt panels (UV2 = edge distance, height over the hem)
const P_LEATHER := 8.0    # COLOR.rgb its leather
const P_PLAIN := 9.0      # COLOR.rgb (paper, ribbon, cord)
const P_TIGHTS := 10.0
const P_BOOT := 11.0      # COLOR.a 1 leather, 0.5 the cuff's gold band
const P_HAT := 12.0
const P_BAND := 13.0
const P_GLOW := 14.0      # COLOR.rgb glowing (crystals, the dangling star, the clasp)
const P_BOOK := 15.0      # COLOR.a 1 the cover, 0.5 the pages' edges

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	add_body(sk, slot, role, skin_hex, true)


static func hull() -> PackedVector3Array:
	return hull_for(true)


# How much further back than her hull says a disc behind the head has to stand (Characters.tilt_crown), in meters: her hat's
# brim.
static func crown_behind() -> float:
	return 0.019


# Her body for a slot; `hat`: the pointed hat, else her hair bare (tall_mage_bare.gd).
static func add_body(sk: Skeleton3D, slot: String, role: String, skin_hex: String, hat: bool) -> void:
	_figure()
	_add_body(sk, slot, role, skin_hex, hat)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


# Her figure (Sara, S5: a fuller bust, a neckline that shows a little cleavage): a C cup; the robe opens from the
# collar's ends in a V (NECK_V: its point, half width at the top, shape) to just above the bust's fullest.
const NECK_V := [1.676, 0.082, 1.1]


static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])


static func _add_body(sk: Skeleton3D, slot: String, role: String, skin_hex: String, hat: bool) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
			var att: Node3D
			if hat:
				att = K.hang(sk, "head", "Mage_Hat", _hat_mesh(), material(skin, false))
				var tf := _tip_frame()
				K.hang(sk, "head", "Mage_HatStar", _tip_star_mesh(), _hang_mat(skin, tf[0], tf[1], 0.9))
			# (bare-headed: no circlet any more. Dec 17, the owner's note: the gold band read as a necklace round her
			# head; it was never meant as one, so it is gone. `_circlet_mesh()` is kept, unused.)
		"upper":
			K.put(sk, "Mage_Body", _body_mesh(), material(skin, false))
			K.put(sk, "Mage_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Mage_Cloth", _cloth_mesh(), material(skin, true))
			K.put(sk, "Mage_Trims", _trims_mesh(), material(skin, false))
		"lower":
			K.put(sk, "Mage_Under", _under_mesh(), material(skin, true))
			K.put(sk, "Mage_Skirt", _skirt_mesh(), material(skin, true))
			K.put(sk, "Mage_Legs", _legs_mesh(), material(skin, false))
			# The robe's long front (on the thighs) kicked up into a sail on the run and a shelf in the crouch: the
			# legs keep most of their swing standing (her boots show under the hem, so a shuffle would show), much less
			# crouched (gown_modifier.gd, as treetopper.gd's floor-length gown, with her own amounts).
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			gown.set("keep", {"upperleg.l": 0.8, "upperleg.r": 0.8, "lowerleg.l": 0.9, "lowerleg.r": 0.9})
			gown.set("crouched", {"upperleg.l": 0.3, "upperleg.r": 0.3, "lowerleg.l": 0.5, "lowerleg.r": 0.5})
			sk.add_child(gown)   # (before the rig's crouch: it softens the animation's swing, not the crouch)
			var hangs := [["Mage_Book", _book_mesh(), _book_frame(), 0.4], ["Mage_Satchel", _satchel_mesh(), _satchel_frame(), 2.1],
					["Mage_Crystal", _crystal_mesh(), _crystal_frame(), 4.4]]
			for e in hangs:
				var fr: Array = e[2]
				var a := K.hang(sk, "hips", e[0], e[1], _hang_mat(skin, fr[0], fr[1], float(e[3])))
				# (they swing in the shader, so their shadows would stay put: none)
				for mi in a.find_children("*", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Her head's points (and the hat's) in head-bone space: crowns and halos sit on them.
static func hull_for(hat: bool) -> PackedVector3Array:
	var key := "hull_%s" % hat
	if _cache.has(key):
		return _cache[key]
	var out := PackedVector3Array(H.hull())
	if hat:
		# the cone and band, not the brim: the halo is sized to what it floats over (a ring as wide as the brim hung
		# well clear above the tip, out of scale with her)
		var to_bone := K.space("head")
		var fr := _hat_frame()
		var c: Vector3 = fr[0]
		var ax: Vector3 = fr[1]
		var rmax: float = (fr[3] as Vector2).x * 1.15
		for p: Vector3 in _hat_mesh().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var q := p - c
			if p.y > 1.97 and (q.dot(ax) > 0.02 or (q - ax * q.dot(ax)).length() < rmax):
				out.append(to_bone * p)
	_cache[key] = out
	return out


# The team's halos sit on the hull (Characters._crown); she brings no crown of her own.
static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


# ================================================================ small tools (as lightkeeper.gd's)

static func _surf_a(p: Vector3) -> float:
	var y := clampf(p.y, F.CROTCH_Y, F.TOP_Y)
	var hw := K.curve(F._col(F.TORSO, 1), y)
	var hd := K.curve(F._col(F.TORSO, 2), y)
	var zc := K.curve(F._col(F.TORSO, 3), y)
	return atan2((p.z - zc) / hd, p.x / hw)


static func _surf_n(p: Vector3) -> Vector3:
	return F.torso_normal(clampf(p.y, 1.0, 1.94), _surf_a(p), 1.0)


# A point `off` out from her neck at height y, `a` round it from her front toward her left.
static func _neck_pt(y: float, a: float, off: float) -> Vector3:
	var r := maxf(K.curve(F.NECK, y), F.neck_skin_r(y))
	var zc := F.neck_zc(y)
	return Vector3(sin(a) * (r + off), y, zc + cos(a) * (r * 1.05 + off))


static func _lathe(b, c: Vector3, axis: Vector3, x0: Vector3, prof: Array, segs: int, local_uv := false) -> void:
	var ax := axis.normalized()
	var xa := (x0 - ax * x0.dot(ax)).normalized()
	var ya := ax.cross(xa)
	var base: int = b.v.size()
	var m := prof.size()
	var rmax := 0.0
	for e in prof:
		rmax = maxf(rmax, float(e[0]))
	for i in m:
		for j in segs:
			var a := TAU * j / segs
			var r := float(prof[i][0])
			var uv := Vector2(cos(a), sin(a)) * r / maxf(rmax, 1e-5) if local_uv else Vector2(float(j) / segs, float(i) / (m - 1))
			b.add(c + ax * float(prof[i][1]) + (xa * cos(a) + ya * sin(a)) * r, uv)
	for i in m - 1:
		var dr := float(prof[i + 1][0]) - float(prof[i][0])
		var dh := float(prof[i + 1][1]) - float(prof[i][1])
		for j in segs:
			var j2 := (j + 1) % segs
			var a := TAU * (j + 0.5) / segs
			var o := (xa * cos(a) + ya * sin(a)) * dh - ax * dr
			b.tri(base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, o)
			b.tri(base + i * segs + j, base + (i + 1) * segs + j2, base + (i + 1) * segs + j, o)


static func _torus(b, c: Vector3, nrm: Vector3, R: float, r: float, n := 12, m := 5) -> void:
	var nn := nrm.normalized()
	var xa := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
	var ya := nn.cross(xa)
	var rows := []
	for i in n + 1:
		var a := TAU * float(i % n) / n
		var q := c + (xa * cos(a) + ya * sin(a)) * R
		var d := (q - c).normalized()
		var row := []
		for j in m:
			var bb := TAU * float(j) / m
			row.append(q + d * cos(bb) * r + nn * sin(bb) * r)
		rows.append(row)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - c
		var fp := f - nn * f.dot(nn)
		return p - (c + fp.normalized() * R), true)


# A domed gold button facing n (UV = its face, -1..1: SHADER stamps a star there).
static func _button(b, c: Vector3, n: Vector3, r: float) -> void:
	var nn := n.normalized()
	var x0 := Vector3.UP.cross(nn)
	if x0.length_squared() < 0.01:
		x0 = Vector3.RIGHT
	b.group()
	b.paint(Color(PALETTE["gold"], 0.5), P_METAL)
	_lathe(b, c - nn * 0.002, nn, x0, [[0.0, 0.0], [r, 0.0], [r * 1.02, r * 0.22], [r * 0.9, r * 0.38], [r * 0.6, r * 0.48],
			[r * 0.001, r * 0.52]], 12, true)


# A puffy star (a five-pointed cushion) facing n, `up` its top point.
static func _star(b, c: Vector3, n: Vector3, up: Vector3, R: float, th: float, points := 5) -> void:
	var nn := n.normalized()
	var ya := (up - nn * up.dot(nn)).normalized()
	var xa := ya.cross(nn)
	b.group()
	b.blob(c, 6, points * 6, func(d: Vector3) -> Vector3:
		var lx := d.dot(xa)
		var ly := d.dot(ya)
		var lz := d.dot(nn)
		var ang := atan2(lx, ly)
		var arm := pow(0.5 + 0.5 * cos(ang * points), 2.2)
		var rr := R * (0.42 + 0.58 * arm)
		var pl := Vector2(lx, ly)
		var plen := pl.length()
		var q := Vector2.ZERO if plen < 1e-5 else pl / plen * rr * pow(plen, 0.85)
		var t := th * (1.0 - plen * 0.55) * (0.7 + 0.3 * (1.0 - arm))
		return xa * q.x + ya * q.y + nn * lz * t)


# Per point of a row: UV2 = (metres to the nearer end of the row, `hem`).
static func _edge_dist(row: Array, hem: float) -> Array:
	var acc := [0.0]
	for j in range(1, row.size()):
		acc.append(float(acc[j - 1]) + (row[j] as Vector3).distance_to(row[j - 1]))
	var total: float = acc[-1]
	var out := []
	for j in row.size():
		out.append(Vector2(minf(float(acc[j]), total - float(acc[j])), hem))
	return out


# ================================================================ weights (the skirts: as lightkeeper.gd's)

# The skirts' weights, from the height and the angle round her only, so the robe (further out) moves exactly as the
# underskirt beneath it: the trunk at the top easing onto the thighs lower down, in front nearly all of the nearer thigh
# (a thigh lifted by a stride, the run or the Throw comes straight through anything less), a little less behind. `side`
# (+1 / -1) puts a whole robe panel on one thigh; 0 parts left from right sharply at the front and back middles.
static func _skirt_w(p: Vector3, side := 0.0) -> Dictionary:
	var th := atan2(p.x, p.z + 0.015)
	var c := cos(th)
	var y := p.y
	var hips := smoothstep(1.33, 1.2, y)
	var chest := smoothstep(1.5, 1.64, y)
	var spine := maxf(1.0 - hips - chest, 0.0)
	var leg := maxf(smoothstep(1.2, 0.35, y) * 0.6, 0.33 * smoothstep(1.2, 1.08, y))
	var front := smoothstep(-0.15, 0.6, c) * smoothstep(1.38, 1.1, y)
	leg = lerpf(leg, 0.94, front)
	leg *= lerpf(1.0, 0.8, smoothstep(-0.3, -0.8, c))
	var sl := (side * 0.5 + 0.5) if side != 0.0 else smoothstep(-0.06, 0.06, sin(th))
	# Below the knee's height the front also takes some of the shin: crouched (the knee bent 62 degrees) the hem then
	# falls from the knee instead of riding the thigh out into a shelf, and on the run it trails back with the shin.
	var shin := leg * 0.5 * smoothstep(0.86, 0.56, y) * smoothstep(-0.1, 0.5, c)
	var thigh := leg - shin
	var out := {}
	if hips > 0.0:
		out["hips"] = hips * (1.0 - leg)
	if spine > 0.0:
		out["spine"] = spine * (1.0 - leg)
	if chest > 0.0:
		out["chest"] = chest * (1.0 - leg)
	if leg > 0.0:
		if sl > 0.0:
			out["upperleg.l"] = thigh * sl
			if shin > 0.0:
				out["lowerleg.l"] = shin * sl
		if sl < 1.0:
			out["upperleg.r"] = thigh * (1.0 - sl)
			if shin > 0.0:
				out["lowerleg.r"] = shin * (1.0 - sl)
	return F._top4(out)


static func _panel_rule(side: float) -> Callable:
	return func(p: Vector3) -> Dictionary: return _skirt_w(p, side)


# ================================================================ the body: bodice, arms (the fitted sleeves), hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1), P_ROBE)
	# (under the belt and the skirts the torso is never seen: coarser there, as lightkeeper.gd's)
	F.torso(b, 44, 1.0, 0.0, 1.395, F.TOP_Y)
	b.group()
	F.torso(b, 20, 1.0, 0.0, F.CROTCH_Y, 1.395)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_ARM)
		F.arm(b, side, P_ROBE, 20)
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		F.hand(b, side)
	# (the skin above the collar is its own mesh, taking no shadows as her head's neck does: F.split_bare)
	var both := F.split_bare(F.true_normals(b, b.commit(), true), P_ROBE, NECK_V)
	_cache["body"] = both[0]
	_cache["bare"] = both[1]
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


# ================================================================ the cloth: bell sleeves and the petal collar

const BELL_X0 := 0.55         # the bell sleeve starts here (above the elbow, a gold cord round its top)...
const BELL_X1 := 0.985        # ...and opens here, at the wrist


# How far the bell stands off the arm at x, phi (0 the arm's top, PI/2 its front, PI under it): close at its top,
# opening below the elbow into a wide bell, a little deeper under the arm (it hangs), gathered in soft folds.
static func _bell_off(x: float, phi: float) -> float:
	var t := smoothstep(0.6, BELL_X1, x)
	var under := 0.5 - 0.5 * cos(phi)              # 0 on top .. 1 under the arm
	var fold := 0.0045 * sin(phi * 7.0 + 0.6) * smoothstep(0.66, 0.95, x)
	return 0.0035 + 0.046 * pow(t, 1.35) * (0.8 + 0.4 * under) + fold


static func _bell_pt(side: float, x: float, phi: float, extra := 0.0) -> Vector3:
	var p := F.arm_point(side, minf(x, 0.985), phi, _bell_off(x, phi) + extra)
	if x > 0.985:
		p.x += (x - 0.985) * side
	return p


static func _cloth_mesh() -> ArrayMesh:
	if _cache.has("cloth"):
		return _cache["cloth"]
	var b := K.Bag.new()
	b.use(F.rule())
	var n := 28
	for side: float in [-1.0, 1.0]:
		# the bell: one sheet (robe outside, magenta lining inside: SHADER by the face's side)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_BELL)
		var rings := []
		var xs := []
		for i in 15:
			xs.append(lerpf(BELL_X0, BELL_X1 + 0.012, float(i) / 14.0))
		for x: float in xs:
			var ring := []
			for j in n:
				ring.append(_bell_pt(side, x, TAU * j / n))
			rings.append(ring)
		b.tube(rings, false)
		# the cuff's rolled edge at the opening (grey-blue, gold piped in SHADER)
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_BELL)
		var lip := []
		var xe := BELL_X1 + 0.012
		for e in [[xe - 0.03, 0.0], [xe - 0.028, 0.004], [xe - 0.004, 0.0048], [xe + 0.002, 0.0025], [xe + 0.001, -0.0005]]:
			var ring := []
			for j in n:
				ring.append(_bell_pt(side, float(e[0]), TAU * j / n, float(e[1])))
			lip.append(ring)
		b.tube(lip, false)
		# a gold cord round the bell's top
		b.group()
		b.paint(Color(PALETTE["gold"], 1.0), P_METAL)
		var cord := []
		for e in [[BELL_X0 - 0.004, 0.0], [BELL_X0, 0.004], [BELL_X0 + 0.012, 0.0045], [BELL_X0 + 0.016, 0.0]]:
			var ring := []
			for j in 20:
				ring.append(_bell_pt(side, float(e[0]), TAU * j / 20.0, float(e[1])))
			cord.append(ring)
		b.tube(cord, false)
	# the petal collar: standing round the back and sides of her neck and flaring out a little, six soft points round
	# its top, open at the front where the robe's V neckline starts from its ends
	b.group()
	b.paint(Color(1, 1, 1, 1), P_COLLAR)
	var cols := 44
	var rows := 9
	var grid := []
	var uvs := []
	for i in rows + 1:
		var v := float(i) / rows
		var row := []
		var ur := []
		for j in cols + 1:
			var u := float(j) / cols
			var a := lerpf(1.05, TAU - 1.05, u)
			var top := 1.936 + 0.011 * pow(absf(cos(a * 3.0)), 3.0) - 0.008 * smoothstep(1.6, 1.05, absf(wrapf(a, -PI, PI)))
			var y := lerpf(1.862, top, v)
			var off := 0.0045 + 0.019 * pow(v, 1.6)
			row.append(_neck_pt(y, a, off))
			ur.append(Vector2(u, v))
		grid.append(row)
		uvs.append(ur)
	b.grid(grid, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - F.neck_zc(p.y)), false, uvs)
	_cache["cloth"] = b.commit()
	return _cache["cloth"]


# ================================================================ the trims: buttons, clasp, belt and buckle

const BELT_LO := 1.381
const BELT_HI := 1.449
const BELT_D := 0.027


static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	b.use(F.rule())
	# three gold star buttons down the bodice, under the V
	for y: float in [1.606, 1.543, 1.48]:
		var p := F.torso_front(y, 0.0, 0.0035, 1.0)
		_button(b, p, F.torso_normal(y, PI * 0.5, 1.0), 0.0082)
	# the clasp: a gold star at the V's point, a glowing heart in it
	var cy := float(NECK_V[0]) - 0.006
	var cn := F.torso_normal(cy, PI * 0.5, 1.0)
	var cp := F.torso_front(cy, 0.0, 0.0045, 1.0)
	b.paint(Color(PALETTE["gold"], 1.0), P_METAL)
	_star(b, cp, cn, Vector3.UP, 0.019, 0.007)
	b.paint(Color(PALETTE["glow"], 1.0), P_GLOW)
	_star(b, cp + cn * 0.0035, cn, Vector3.UP, 0.0095, 0.006)
	# the belt: orange leather round her waist over the robe, a silver buckle with a star at the front
	b.group()
	b.paint(Color(PALETTE["leather"], 1.0), P_LEATHER)
	var belt := []
	var segs := 64
	for e in [[BELT_LO, 0.0], [BELT_LO + 0.003, 0.0065], [BELT_HI - 0.003, 0.0065], [BELT_HI, 0.0]]:
		belt.append(F.torso_ring(float(e[0]), segs, BELT_D + float(e[1]), 1.0))
	b.tube(belt, false)
	# the buckle: a rounded silver frame lying on the belt, the strap's end through it
	var by := (BELT_LO + BELT_HI) * 0.5
	var bc := F.torso_front(by, 0.0, BELT_D + 0.0085, 1.0)
	var bn := F.torso_normal(by, PI * 0.5, 1.0)
	var bx := Vector3.UP.cross(bn).normalized() * -1.0
	var hw := 0.029
	var hh := 0.03
	var frame := []
	for k in 25:
		var a := TAU * k / 24.0
		var sx := signf(cos(a)) * pow(absf(cos(a)), 0.45)
		var sy := signf(sin(a)) * pow(absf(sin(a)), 0.45)
		frame.append(bc + bx * sx * hw + Vector3.UP * sy * hh)
	b.group()
	b.paint(Color(PALETTE["silver"], 1.0), P_METAL)
	b.round_tube(frame, bn, 6, func(_t: float) -> float: return 0.0035, false)
	b.paint(Color(PALETTE["star"], 1.0), P_GLOW)
	_star(b, bc + bn * 0.001, bn, Vector3.UP, 0.016, 0.006)
	_cache["trims"] = b.commit()
	return _cache["trims"]


# ================================================================ the skirts

const SKIRT_TOP := 1.405
const UNDER_HEM := 0.565
const ROBE_TOP := 1.42
const ROBE_HEM := 0.53
const SKIRT_EASE := [[1.12, 0.02], [1.25, 0.012], [1.36, 0.007], [1.45, 0.005]]
const UNDER_FLARE := [[0.5, 0.11], [0.6, 0.094], [0.72, 0.068], [0.85, 0.044], [0.95, 0.026], [1.05, 0.01], [1.12, 0.0]]
const ROBE_FLARE := [[0.5, 0.15], [0.6, 0.128], [0.75, 0.094], [0.9, 0.061], [1.0, 0.04], [1.1, 0.02], [1.2, 0.007], [1.3, 0.0]]


static func _flared(y: float, th: float, out: float, flare: float) -> Vector3:
	var yf := maxf(y, F.HIP_Y)
	var p := F.torso_th(yf, th, K.curve(SKIRT_EASE, yf) + out, 1.0)
	if y < F.HIP_Y:
		p.y = y
	if flare != 0.0:
		var d := Vector2(p.x, p.z + 0.015).normalized()
		p.x += d.x * flare
		p.z += d.y * flare
	return p


static func _under_surf(y: float, th: float) -> Vector3:
	var fold := 0.005 * sin(th * 11.0 + 0.7 * sin(th * 2.0)) * smoothstep(1.12, 0.8, y)
	return _flared(y, th, 0.0, K.curve(UNDER_FLARE, y) + fold)


static func _robe_surf(y: float, th: float, extra := 0.0) -> Vector3:
	var fold := 0.009 * sin(th * 6.0 + 1.1) * smoothstep(1.15, 0.75, y)
	return _flared(y, th, 0.012 + 0.006 * smoothstep(1.41, 1.3, y), K.curve(ROBE_FLARE, y) + fold + extra)


# How far round from her front the robe's front edge is at height y: closed under the belt, opening toward the hem in a
# long inverted V over the underskirt.
static func _gap(y: float) -> float:
	return 0.05 + 0.52 * pow(clampf((ROBE_TOP - 0.05 - y) / (ROBE_TOP - 0.05 - ROBE_HEM), 0.0, 1.0), 1.25)


static func _under_mesh() -> ArrayMesh:
	if _cache.has("under"):
		return _cache["under"]
	var b := K.Bag.new()
	b.use(_skirt_w)
	b.paint(Color(1, 1, 1), P_UNDER)
	var rings := []
	var rows := 22
	var m := 64
	for i in rows + 1:
		var t := float(i) / rows
		var y := lerpf(SKIRT_TOP, UNDER_HEM, pow(t, 0.9))
		var ring := []
		for j in m:
			ring.append(_under_surf(y, TAU * j / m))
		rings.append(ring)
	var last: Array = rings[-1]
	var inner := []
	for p: Vector3 in last:
		var d := Vector2(p.x, p.z + 0.015).normalized() * 0.006
		inner.append(Vector3(p.x - d.x, p.y + 0.012, p.z - d.y))
	rings.append(inner)
	b.tube(rings, false)
	_cache["under"] = b.commit()
	return _cache["under"]


# The robe's skirt: two panels (side +1 her left), from under the belt to the hem, from the front edge round to the back
# middle (overlapping the other there, the left on top); UV2 = (metres from the front edge, height over the hem).
static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	for side: float in [-1.0, 1.0]:
		b.use(_panel_rule(side))
		b.group()
		b.paint(Color(1, 1, 1), P_SKIRT)
		var cols := 28
		var rows := 20
		var grid := []
		var u2 := []
		for i in rows + 1:
			var t := float(i) / rows
			var y := lerpf(ROBE_TOP, ROBE_HEM, pow(t, 0.95))
			var row := []
			for j in cols + 1:
				var s := float(j) / cols
				var th := lerpf(_gap(y), PI + 0.04, s)
				var lap := 0.0025 * smoothstep(0.85, 1.0, s) if side > 0.0 else 0.0
				var p := _robe_surf(y, th, lap)
				row.append(Vector3(p.x * side, p.y, p.z))
			grid.append(row)
			var d: Array = _edge_dist(row, 0.0)
			for j in d.size():
				var acc := 0.0 if j == 0 else (d[j] as Vector2).x
				d[j] = Vector2(acc if j < d.size() / 2 else 10.0, y - ROBE_HEM)
			u2.append(d)
		b.grid(grid, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.015), false, [], u2)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# ================================================================ legs and boots

const BOOT_TOP := 0.47


static func _boot_r(y: float) -> float:
	return maxf(F.leg_r(y) + 0.009, K.curve([[0.06, 0.046], [0.14, 0.05], [0.3, 0.056], [0.47, 0.062]], y))


static func _boot_pt(side: float, y: float, a: float, extra := 0.0) -> Vector3:
	var c := F.leg_center(side, y)
	var r := _boot_r(minf(y, BOOT_TOP)) + extra
	return c + Vector3(sin(a) * side * r, 0.0, cos(a) * r * 1.08 - 0.004)


# A level ring round the boot's foot at height y, from z0 (heel) to z1 (toe), narrowing to a point toward the toe.
static func _foot_ring(side: float, y: float, z0: float, z1: float, w: float, point: float, n: int) -> Array:
	var lc := F.leg_center(side, maxf(y, 0.15))
	var cx := lc.x
	var r := _boot_r(maxf(y, 0.15))
	z0 = minf(z0, lc.z - 0.004 - r * 1.08)
	z1 = maxf(z1, lc.z - 0.004 + r * 1.08)
	w = maxf(w, r)
	var zc := (z0 + z1) * 0.5
	var hl := (z1 - z0) * 0.5
	var ring := []
	for j in n:
		var a := TAU * j / n
		var s := sin(a)
		var c := cos(a)
		var ss := signf(s) * pow(absf(s), 0.9)
		var ww := w * (1.0 - point * pow(maxf(c, 0.0), 1.6))
		ring.append(Vector3(cx + side * ss * ww, y, zc + c * hl))
	return ring


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_TIGHTS)
		F.leg_tube(b, side, F.LEG_TOP, 0.42, 0.0, 16, true)
		# the boot: a fitted shaft, then level rings growing forward into a slim foot and a pointed toe
		b.group()
		b.paint(Color(PALETTE["boot"], 1.0), P_BOOT)
		var rings := []
		var n := 22
		for k in 8:
			var y := lerpf(BOOT_TOP - 0.01, 0.22, float(k) / 7.0)
			var ring := []
			for j in n:
				ring.append(_boot_pt(side, y, TAU * j / n))
			rings.append(ring)
		# [y, back, front, half-width, how pointed]
		for e in [[0.19, -0.115, -0.005, 0.047, 0.2], [0.155, -0.12, 0.03, 0.049, 0.3], [0.122, -0.123, 0.085, 0.05, 0.45],
				[0.097, -0.124, 0.135, 0.05, 0.6], [0.075, -0.124, 0.18, 0.049, 0.72], [0.055, -0.123, 0.215, 0.048, 0.8],
				[0.036, -0.122, 0.235, 0.047, 0.85], [0.02, -0.122, 0.242, 0.047, 0.86], [0.01, -0.124, 0.244, 0.048, 0.86],
				[0.0015, -0.12, 0.238, 0.046, 0.86]]:
			rings.append(_foot_ring(side, float(e[0]), float(e[1]), float(e[2]), float(e[3]), float(e[4]), n))
		b.tube(rings, true)
		# the toe's tip curling up and back (a wizard's boot)
		var tip0 := Vector3(F.HIP_X * side, 0.03, 0.236)
		var curl := K.spline([tip0 + Vector3(0, 0.0, -0.02), tip0, tip0 + Vector3(0, 0.014, 0.022), tip0 + Vector3(0, 0.042, 0.03),
				tip0 + Vector3(0, 0.058, 0.014), tip0 + Vector3(0, 0.05, 0.002)], 16)
		b.group()
		b.round_tube(curl, Vector3.UP, 8, func(t: float) -> float: return lerpf(0.017, 0.0035, pow(t, 0.8)), true)
		# a gold bead on the curl's end
		b.group()
		b.paint(Color(PALETTE["gold"], 1.0), P_METAL)
		b.blob(curl[curl.size() - 1] + Vector3(0, -0.002, -0.001), 4, 8, func(d: Vector3) -> Vector3: return d * 0.0058)
		# the cuff: turned down over the top, leather outside, a gold band round it
		var prof := [[0.452, 0.0, 1.0], [0.484, 0.001, 1.0], [0.492, 0.004, 1.0], [0.497, 0.0085, 1.0], [0.493, 0.013, 1.0],
				[0.478, 0.0152, 0.5], [0.452, 0.0168, 0.5], [0.44, 0.0162, 1.0], [0.433, 0.0115, 1.0]]
		var crings := []
		var alphas := []
		for e in prof:
			var ring := []
			for j in 22:
				ring.append(_boot_pt(side, float(e[0]), TAU * j / 22.0, float(e[1])))
			crings.append(ring)
			alphas.append(float(e[2]))
		b.group()
		_tube_a(b, crings, alphas, Color(PALETTE["boot"]), P_BOOT)
	_cache["legs"] = b.commit()
	return _cache["legs"]


static func _tube_a(b, rings: Array, alphas: Array, col: Color, part: float) -> void:
	var n: int = (rings[0] as Array).size()
	var base: int = b.v.size()
	var cen := []
	for i in rings.size():
		b.paint(Color(col.r, col.g, col.b, float(alphas[i])), part)
		var c := Vector3.ZERO
		for p: Vector3 in rings[i]:
			b.add(p, Vector2(0.0, float(i) / maxf(rings.size() - 1, 1)))
			c += p / n
		cen.append(c)
	for i in rings.size() - 1:
		var mid: Vector3 = ((cen[i] as Vector3) + (cen[i + 1] as Vector3)) * 0.5
		for j in n:
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var d := base + (i + 1) * n + j
			var o: Vector3 = (b.v[a] + b.v[c]) * 0.5 - mid
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)


# ================================================================ the hanging things (rigid on the hips, HANG)

# A pivot on the belt's lower edge `th` round from her front toward her left, and the outward direction there.
static func _belt_pivot(th: float) -> Array:
	var od := Vector3(sin(th), 0.0, cos(th))
	return [F.torso_th(BELT_LO + 0.004, th, BELT_D + 0.007, 1.0), od]


const BOOK_S := 1.45          # the book and satchel are drawn at their small sizes and grown by these about their middles
const SATCHEL_S := 1.3        # (at first size they read as a pin and a coin purse)


# Grows the bag's vertices from `from` on by s about c.
static func _grow_from(b, from: int, c: Vector3, s: float) -> void:
	for i in range(from, b.v.size()):
		b.v[i] = c + (b.v[i] - c) * s


# [pivot, outward, the book's middle]
static func _book_frame() -> Array:
	var bp := _belt_pivot(1.02)
	var piv: Vector3 = bp[0]
	var od: Vector3 = bp[1]
	var yc := piv.y - 0.06 - 0.05 * BOOK_S
	var rs := _robe_surf(yc, 1.02)
	return [piv, od, Vector3(rs.x, yc, rs.z) + od * 0.016 * BOOK_S]


# A box from its middle c: half sizes along xa (across), up, od (thickness), corners rounded by `rr`.
static func _box(b, c: Vector3, xa: Vector3, up: Vector3, od: Vector3, hx: float, hy: float, hz: float, rr: float) -> void:
	b.group()
	b.blob(c, 8, 16, func(d: Vector3) -> Vector3:
		var lx := d.dot(xa)
		var ly := d.dot(up)
		var lz := d.dot(od)
		# a superellipsoid: flat faces, rounded edges
		var k := 6.0
		var m := pow(pow(absf(lx), k) + pow(absf(ly), k) + pow(absf(lz), k), 1.0 / k)
		m = maxf(m, 1e-4)
		var q := Vector3(lx, ly, lz) / m
		return xa * q.x * hx + up * q.y * hy + od * q.z * hz)


static func _book_mesh() -> ArrayMesh:
	if _cache.has("book"):
		return _cache["book"]
	var f := _book_frame()
	var piv: Vector3 = f[0]
	var od: Vector3 = f[1]
	var c: Vector3 = f[2]
	var xa := Vector3.UP.cross(od).normalized()
	var b := K.Bag.new()
	b.use(["hips"])
	# the pages (cream edges), then the cover wrapped round them a little proud
	b.paint(Color(PALETTE["paper"], 0.5), P_BOOK)
	_box(b, c, xa, Vector3.UP, od, 0.032, 0.044, 0.0095, 0.002)
	b.paint(Color(PALETTE["book"], 1.0), P_BOOK)
	_box(b, c + od * 0.0105, xa, Vector3.UP, od, 0.036, 0.048, 0.0022, 0.002)
	_box(b, c - od * 0.0105, xa, Vector3.UP, od, 0.036, 0.048, 0.0022, 0.002)
	# the spine (toward her front) and the gold corners and a star on the front cover
	var fwd := xa if xa.z > 0.0 else -xa
	var sp := c + fwd * 0.034
	b.group()
	b.round_tube([sp + Vector3.UP * 0.047, sp - Vector3.UP * 0.047], xa, 8, func(_t: float) -> float: return 0.0118, true)
	b.paint(Color(PALETTE["gold"], 1.0), P_METAL)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var cc := c + od * 0.0128 + xa * sx * 0.03 + Vector3.UP * sy * 0.042
			b.group()
			b.blob(cc, 4, 8, func(d: Vector3) -> Vector3: return xa * d.x * 0.007 + Vector3.UP * d.y * 0.007 + od * d.z * 0.0018)
	_star(b, c + od * 0.0125, od, Vector3.UP, 0.016, 0.0035)
	# the ribbon marking her place, hanging out of the bottom
	b.paint(Color(PALETTE["ribbon"], 1.0), P_PLAIN)
	var r0 := c - Vector3.UP * 0.042 - fwd * 0.01
	b.group()
	b.sweep(K.spline([r0, r0 - Vector3.UP * 0.02 - fwd * 0.003, r0 - Vector3.UP * 0.042 + fwd * 0.002 + od * 0.003], 8), od, 4,
			func(i: int, j: int) -> Vector2:
				var a := TAU * j / 4.0
				return Vector2(cos(a) * 0.0035, sin(a) * 0.0006), true)
	_grow_from(b, 0, c, BOOK_S)
	# the strap from the belt to the book's top, a ring through it
	b.paint(Color(PALETTE["leather_dark"], 1.0), P_LEATHER)
	b.group()
	b.round_tube([piv + od * 0.002, piv - Vector3.UP * 0.02 + od * 0.006, c + Vector3.UP * 0.046 * BOOK_S + od * 0.004], xa, 6,
			func(_t: float) -> float: return 0.0034, true)
	b.paint(Color(PALETTE["silver"], 1.0), P_METAL)
	_torus(b, piv, xa, 0.007, 0.0016, 10, 4)
	_cache["book"] = b.commit_rigid()
	return _cache["book"]


static func _satchel_frame() -> Array:
	var bp := _belt_pivot(-1.05)
	var piv: Vector3 = bp[0]
	var od: Vector3 = bp[1]
	var yc := piv.y - 0.025 - 0.045 * SATCHEL_S
	var rs := _robe_surf(yc, -1.05)
	return [piv, od, Vector3(rs.x, yc, rs.z) + od * 0.022 * SATCHEL_S]


static func _satchel_mesh() -> ArrayMesh:
	if _cache.has("satchel"):
		return _cache["satchel"]
	var f := _satchel_frame()
	var piv: Vector3 = f[0]
	var od: Vector3 = f[1]
	var c: Vector3 = f[2]
	var xa := Vector3.UP.cross(od).normalized()
	var b := K.Bag.new()
	b.use(["hips"])
	# three scrolls standing up out of it, leaning apart, each tied with a ribbon
	var tilts := [[-0.016, -0.25, 0.085, Color(PALETTE["ribbon"])], [0.004, 0.08, 0.1, Color("#4f7fd8")], [0.021, 0.32, 0.075, Color("#e3b23c")]]
	for e in tilts:
		var base: Vector3 = c + xa * float(e[0]) + Vector3.UP * 0.0 - od * 0.003
		var dir := (Vector3.UP + xa * float(e[1]) * 0.6 - od * 0.08).normalized()
		var top: Vector3 = base + dir * float(e[2])
		b.paint(Color(PALETTE["paper"], 0.9), P_PLAIN)
		b.group()
		b.round_tube([base - dir * 0.02, top], od, 10, func(_t: float) -> float: return 0.0085, true)
		# the rolled end (a darker spiral painted on the cap: a ring of paper a touch proud)
		b.group()
		_torus(b, top - dir * 0.001, dir, 0.0062, 0.0021, 10, 4)
		b.paint(e[3], P_PLAIN)
		b.group()
		_torus(b, base + dir * float(e[2]) * 0.62, dir, 0.0092, 0.0018, 12, 4)
	# the satchel: a soft leather pouch, a flap over its top with a silver star stud
	b.paint(Color(PALETTE["leather"], 1.0), P_LEATHER)
	_box(b, c - Vector3.UP * 0.012, xa, Vector3.UP, od, 0.04, 0.034, 0.016, 0.004)
	b.paint(Color(PALETTE["leather_dark"], 1.0), P_LEATHER)
	var flap_c := c + Vector3.UP * 0.006 + od * 0.0165
	b.group()
	var rows := []
	for i in 6:
		var t := float(i) / 5.0
		var row := []
		for j in 9:
			var s := float(j) / 8.0 * 2.0 - 1.0
			var drop := 0.008 * (1.0 - s * s)
			row.append(flap_c + xa * s * 0.041 - Vector3.UP * (0.004 + t * 0.03 + drop * t) + od * (0.002 * sin(t * PI) - 0.005 * (1.0 - t) * 0.0))
		rows.append(row)
	b.grid(rows, func(_p: Vector3) -> Vector3: return od, false)
	b.paint(Color(PALETTE["silver"], 1.0), P_METAL)
	_star(b, flap_c - Vector3.UP * 0.03 + od * 0.003, od, Vector3.UP, 0.009, 0.004)
	_grow_from(b, 0, c, SATCHEL_S)
	# its strap up to the belt
	b.paint(Color(PALETTE["leather_dark"], 1.0), P_LEATHER)
	for sx: float in [-1.0, 1.0]:
		b.group()
		b.round_tube([piv + xa * sx * 0.012, c + (xa * sx * 0.03 + Vector3.UP * 0.016 + od * 0.004) * SATCHEL_S], od, 5,
				func(_t: float) -> float: return 0.0028, true)
	b.paint(Color(PALETTE["silver"], 1.0), P_METAL)
	_torus(b, piv, xa, 0.008, 0.0016, 10, 4)
	_cache["satchel"] = b.commit_rigid()
	return _cache["satchel"]


static func _crystal_frame() -> Array:
	var bp := _belt_pivot(0.42)
	var piv: Vector3 = bp[0]
	var od: Vector3 = bp[1]
	var yc := piv.y - 0.06
	var rs := _robe_surf(yc, 0.42)
	return [piv, od, Vector3(rs.x, yc, rs.z) + od * 0.012]


static func _crystal_mesh() -> ArrayMesh:
	if _cache.has("crystal"):
		return _cache["crystal"]
	var f := _crystal_frame()
	var piv: Vector3 = f[0]
	var od: Vector3 = f[1]
	var c: Vector3 = f[2]
	var b := K.Bag.new()
	b.use(["hips"])
	b.paint(Color(PALETTE["gold"], 1.0), P_METAL)
	# a short chain of links down to a little gold cap
	var top := c + Vector3.UP * 0.028
	for k in 3:
		var t := (float(k) + 0.5) / 3.0
		var p := piv.lerp(top, t)
		_torus(b, p, od if k % 2 == 0 else Vector3.UP.cross(od), 0.0042, 0.0011, 8, 4)
	b.group()
	_lathe(b, top - Vector3.UP * 0.006, Vector3.UP, od, [[0.0, -0.002], [0.007, 0.0], [0.0062, 0.006], [0.002, 0.009], [0.0, 0.0095]], 8)
	# the crystal: a long six-sided point, glowing pale blue
	b.paint(Color(PALETTE["glow"], 1.0), P_GLOW)
	var prof := [[0.0, -0.034], [0.0072, -0.016], [0.0078, 0.012], [0.0055, 0.02], [0.0, 0.022]]
	for i in prof.size() - 1:
		b.group()
		_lathe(b, c, Vector3.UP, od, [prof[i], prof[i + 1]], 6)
	_cache["crystal"] = b.commit_rigid()
	return _cache["crystal"]


# ================================================================ the hat (rigid on the head)

const HAT_TILT := 0.1         # radians: tipped back a little, its brim's front lifted off her face (at 0.2 the brim's
                              # front hid the band and buckle from anyone at her eye level)
const HAT_LEN := 0.54         # the cone's length along its line, band to tip
const BRIM_R := Vector2(0.265, 0.255)    # the brim's reach (sideways, front to back)
const BAND_H := 0.042


# [the band ring's middle, the hat's axis, its front (square to the axis), half widths (x, z)], fitted to the hair:
# the ring's plane is cut through her hair (the bangs and the locks over her head) and the ring set just outside it.
static func _hat_frame() -> Array:
	if _cache.has("hat_frame"):
		return _cache["hat_frame"]
	var ax := Vector3(0, cos(HAT_TILT), -sin(HAT_TILT))
	var za := Vector3(0, sin(HAT_TILT), cos(HAT_TILT))
	var c0 := H.grow(H.DC + Vector3(0.0, 0.074, -0.01))
	var rx := 0.0
	var zf := -INF
	var zb := INF
	for m in [H._hair_mesh(), H._skin_mesh()]:
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var q := p - c0
			if absf(q.dot(ax)) < 0.007:
				rx = maxf(rx, absf(q.x))
				zf = maxf(zf, q.dot(za))
				zb = minf(zb, q.dot(za))
	rx += 0.006
	zf += 0.006
	zb -= 0.006
	var cz := (zf + zb) * 0.5
	var out := [c0 + za * cz, ax, za, Vector2(rx, (zf - zb) * 0.5)]
	_cache["hat_frame"] = out
	return out


# The cone's centre line and its frames: [points, frames, radii scale]: straight up from the band for a little under
# half its length, then bending back and a touch to her right, drooping to a crooked tip.
static func _hat_line() -> Array:
	if _cache.has("hat_line"):
		return _cache["hat_line"]
	var fr := _hat_frame()
	var c: Vector3 = fr[0]
	var ax: Vector3 = fr[1]
	var za: Vector3 = fr[2]
	var n := 30
	var pts := []
	var p := c
	var dt := HAT_LEN / n
	for i in n + 1:
		var t := float(i) / n
		pts.append(p)
		var bend := 1.95 * pow(smoothstep(0.4, 1.0, t), 1.5)
		var lean := 0.35 * smoothstep(0.45, 1.0, t)
		var dir := (ax * cos(bend) - za * sin(bend)).rotated(ax, -lean).normalized()
		p += dir * dt
	var frames := K.frames(pts, za)
	_cache["hat_line"] = [pts, frames]
	return _cache["hat_line"]


# The cone's ring at t (0 the band .. 1 the tip), j of n round from her front: its section the band's oval shrinking to
# a point, a little soft dent and crease where it bends (felt, not sheet metal).
static func _cone_pt(i: int, a: float, extra := 0.0) -> Vector3:
	var hl := _hat_line()
	var pts: Array = hl[0]
	var frames: Array = hl[1]
	var fr := _hat_frame()
	var r0: Vector2 = fr[3]
	var t := float(i) / (pts.size() - 1)
	var w := pow(1.0 - t, 1.05) * (1.0 + 0.05 * sin(t * PI)) + 0.012 * (1.0 - t)
	w = maxf(w, 0.008)
	var crease := 1.0 - 0.07 * smoothstep(0.35, 0.6, t) * smoothstep(0.85, 0.6, t) * pow(maxf(-cos(a), 0.0), 2.0)
	var f: Array = frames[i]
	var side: Vector3 = f[0]
	var up: Vector3 = f[1]
	return (pts[i] as Vector3) + (up * cos(a) * r0.y + side * sin(a) * r0.x) * w * crease + (up * cos(a) + side * sin(a)) * extra


static func _tip_frame() -> Array:
	var hl := _hat_line()
	var pts: Array = hl[0]
	var tip: Vector3 = pts[pts.size() - 1]
	var prev: Vector3 = pts[pts.size() - 3]
	var od := Vector3(tip.x - prev.x, 0.0, tip.z - prev.z).normalized()
	return [tip + (tip - prev).normalized() * 0.004, od]


static func _hat_mesh() -> ArrayMesh:
	if _cache.has("hat"):
		return _cache["hat"]
	var fr := _hat_frame()
	var c: Vector3 = fr[0]
	var ax: Vector3 = fr[1]
	var za: Vector3 = fr[2]
	var r0: Vector2 = fr[3]
	var xa := Vector3.RIGHT
	var b := K.Bag.new()
	b.use(["head"])
	# the cone
	b.paint(Color(1, 1, 1, 1), P_HAT)
	var pts: Array = _hat_line()[0]
	var n := 32
	var rings := []
	for i in pts.size():
		var ring := []
		for j in n:
			ring.append(_cone_pt(i, TAU * j / n))
		rings.append(ring)
	b.tube(rings, true)
	# the brim: one closed surface, its section [radial, height] traced round (top out to the rolled edge, under back
	# in); flat with a soft wave, drooping a little toward the edge, its front lifted
	b.group()
	var cols := 64
	var prof := 9
	var base: int = b.v.size()
	var sec := []
	for k in prof:
		sec.append(k)
	var pt := func(s: float, side_h: float, a: float) -> Vector3:
		var dir := za * cos(a) + xa * sin(a)
		var rin := Vector2(r0.x * sin(a), r0.y * cos(a)).length() * 0.97
		var rout := Vector2(BRIM_R.x * sin(a), BRIM_R.y * cos(a)).length()
		var r := lerpf(rin, rout, s)
		var h := -0.02 * s * s + 0.006 * s * s * sin(a * 3.0 + 0.8) + 0.004 * s * s * maxf(cos(a), 0.0)
		return c + dir * r + ax * (h + side_h)
	var th := 0.0042
	var outline := [[0.0, th], [0.35, th], [0.7, th], [0.93, th * 0.9], [1.0, th * 0.45], [1.01, 0.0], [1.0, -th * 0.45],
			[0.93, -th * 0.9], [0.7, -th], [0.35, -th], [0.0, -th]]
	var m := outline.size()
	for j in cols:
		var a := TAU * j / cols
		for k in m:
			var s := float(outline[k][0])
			var hh := float(outline[k][1])
			b.add(pt.call(minf(s, 1.0) + maxf(s - 1.0, 0.0) * 0.0, hh, a), Vector2(float(j) / cols, s), Vector2(s, 1.0 if hh > 0.0 else 0.0))
	# (the rolled edge: the 1.01 point pushed out a little further)
	for j in cols:
		var a := TAU * j / cols
		var idx := base + j * m + 5
		var dir := za * cos(a) + xa * sin(a)
		b.v[idx] += dir * 0.004
	for j in cols:
		var j2 := (j + 1) % cols
		for k in m - 1:
			var p0: Vector3 = b.v[base + j * m + k]
			var p1: Vector3 = b.v[base + j * m + k + 1]
			var a := TAU * (j + 0.5) / cols
			var dir := za * cos(a) + xa * sin(a)
			var dr := (p1 - p0).dot(dir)
			var dh := (p1 - p0).dot(ax)
			var o := dir * (-dh) + ax * dr
			# (the section is traced top outward then under inward: (-dh, dr) points out of it)
			o = dir * dh * -1.0 + ax * dr if true else o
			b.tri(base + j * m + k, base + j2 * m + k, base + j2 * m + k + 1, -o)
			b.tri(base + j * m + k, base + j2 * m + k + 1, base + j * m + k + 1, -o)
	# the band: orange leather round the cone's foot
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BAND)
	var bi := int(round(BAND_H / HAT_LEN * (pts.size() - 1)))
	var band := []
	var bring := [[0, 0.0], [0, 0.0055]]
	for i in range(1, bi + 1):
		bring.append([i, 0.0055])
	bring.append([bi, 0.0])
	for e in bring:
		var ring := []
		for j in n:
			ring.append(_cone_pt(int(e[0]), TAU * j / n, float(e[1])))
		band.append(ring)
	b.tube(band, false)
	# the buckle on the band's front-left: a silver frame, a glowing star in it
	var ba := 0.42
	var bc := (_cone_pt(0, ba, 0.0085) + _cone_pt(bi, ba, 0.0085)) * 0.5
	var bn := (bc - ((pts[0] as Vector3) + (pts[bi] as Vector3)) * 0.5)
	bn = (bn - ax * bn.dot(ax)).normalized()
	var bx := ax.cross(bn).normalized()
	var frame := []
	for k in 25:
		var a := TAU * k / 24.0
		var sx := signf(cos(a)) * pow(absf(cos(a)), 0.45)
		var sy := signf(sin(a)) * pow(absf(sin(a)), 0.45)
		frame.append(bc + bx * sx * 0.024 + ax * sy * 0.0175)
	b.group()
	b.paint(Color(PALETTE["silver"], 1.0), P_METAL)
	b.round_tube(frame, bn, 6, func(_t: float) -> float: return 0.0034, false)
	b.paint(Color(PALETTE["star"], 1.0), P_GLOW)
	_star(b, bc + bn * 0.001, bn, ax, 0.0135, 0.007)
	# a gold cap over the very tip, where the dangling star's cord comes out
	var tf := _tip_frame()
	b.paint(Color(PALETTE["gold"], 1.0), P_METAL)
	b.group()
	b.blob(tf[0], 5, 10, func(d: Vector3) -> Vector3: return d * 0.0105)
	_cache["hat"] = b.commit_rigid()
	return _cache["hat"]


# The star dangling from the hat's tip on a gold cord (HANG: it hangs and swings from the tip).
static func _tip_star_mesh() -> ArrayMesh:
	if _cache.has("tip_star"):
		return _cache["tip_star"]
	var tf := _tip_frame()
	var piv: Vector3 = tf[0]
	var od: Vector3 = tf[1]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(PALETTE["gold"], 1.0), P_METAL)
	var sc := piv - Vector3.UP * 0.085
	b.group()
	b.round_tube(K.spline([piv, piv - Vector3.UP * 0.03 + od * 0.003, sc + Vector3.UP * 0.028], 8), od, 5,
			func(_t: float) -> float: return 0.0018, true)
	_torus(b, sc + Vector3.UP * 0.026, od.cross(Vector3.UP), 0.0045, 0.0013, 10, 4)
	b.paint(Color(PALETTE["star"], 1.0), P_GLOW)
	_star(b, sc, od, Vector3.UP, 0.026, 0.011)
	_star(b, sc, od.cross(Vector3.UP), Vector3.UP, 0.026, 0.011)
	_cache["tip_star"] = b.commit_rigid()
	return _cache["tip_star"]


# ================================================================ the circlet (bare-headed: tall_mage_bare.gd)

# A fine gold band round her head over the hair (its front across the top of her bangs), a crescent moon rising from it
# at the front and holding a glowing crystal, a little star at each temple.
static func _circlet_mesh() -> ArrayMesh:
	if _cache.has("circlet"):
		return _cache["circlet"]
	var tilt := -0.32
	var ax := Vector3(0, cos(tilt), -sin(tilt))
	var za := Vector3(0, sin(tilt), cos(tilt))
	var xa := Vector3.RIGHT
	var c0 := H.grow(H.DC + Vector3(0.0, 0.07, 0.0))
	# fit to the hair cut by the band's plane, per angle round
	var nb := 48
	var radii := []
	radii.resize(nb)
	radii.fill(0.0)
	for m in [H._hair_mesh(), H._skin_mesh()]:
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var q := p - c0
			if absf(q.dot(ax)) < 0.006:
				var u := q.dot(xa)
				var v := q.dot(za)
				var a := atan2(u, v)
				var bi := posmod(int(round(a / TAU * nb)), nb)
				radii[bi] = maxf(float(radii[bi]), Vector2(u, v).length())
	# (smoothed, never in from a neighbour)
	var sm := []
	for i in nb:
		sm.append(maxf(float(radii[i]), maxf(float(radii[(i + 1) % nb]), float(radii[(i + nb - 1) % nb])) * 0.985) + 0.003)
	var at := func(a: float, grow: float, h: float) -> Vector3:
		var f := a / TAU * nb
		var i0 := posmod(int(floor(f)), nb)
		var r := lerpf(float(sm[i0]), float(sm[(i0 + 1) % nb]), f - floor(f))
		return c0 + (za * cos(a) + xa * sin(a)) * (r + grow) + ax * h
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(PALETTE["gold"], 1.0), P_METAL)
	var band := []
	var segs := 64
	for e in [[0.0, -0.0055], [0.0028, -0.0045], [0.0028, 0.0045], [0.0, 0.0055]]:
		var ring := []
		for s in segs:
			ring.append(at.call(TAU * s / segs, float(e[0]), float(e[1])))
		band.append(ring)
	b.tube(band, false)
	# the crescent (horns up) at the front, the crystal held in it
	var fc: Vector3 = at.call(0.0, 0.004, 0.012)
	var fn := (za * 1.0 + ax * 0.1).normalized()
	var moon := []
	for k in 21:
		var a := lerpf(-2.3, 2.3, float(k) / 20.0)
		moon.append(fc + (xa * sin(a) - ax * cos(a)) * 0.017 + ax * 0.012)
	b.group()
	b.round_tube(moon, fn, 7, func(t: float) -> float: return 0.0042 * sin(PI * clampf(t, 0.04, 0.96)) + 0.0006, true)
	b.paint(Color(PALETTE["glow"], 1.0), P_GLOW)
	var gc := fc + ax * 0.012 + fn * 0.003
	var prof := [[0.0, -0.013], [0.0062, -0.004], [0.0058, 0.006], [0.0, 0.015]]
	for i in prof.size() - 1:
		b.group()
		_lathe(b, gc, ax, xa, [prof[i], prof[i + 1]], 6)
	# little stars at the temples
	b.paint(Color(PALETTE["star"], 1.0), P_GLOW)
	for s: float in [-1.0, 1.0]:
		var a := s * 1.15
		var p: Vector3 = at.call(a, 0.003, 0.0)
		var nrm := (za * cos(a) + xa * sin(a)).normalized()
		_star(b, p + nrm * 0.002, nrm, ax, 0.0085, 0.004)
	_cache["circlet"] = b.commit_rigid()
	return _cache["circlet"]


# ================================================================ her wings: white, feather by feather, starlit tips

const WING_ROOT := Vector3(0.09, 1.70, -0.2)
const WING_SCALE := 1.26
const W_ELBOW := Vector2(0.16, 0.32)
const W_WRIST := Vector2(0.34, 0.6)
const W_HAND := Vector2(0.5, 0.5)


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Feathers"
		mi.mesh = _wing_mesh(side)
		mi.material_override = K.material("mage_wing", WING_SHADER, {"main_col": Color("#fffdfa"), "tip_col": Color("#c9bdf4"),
				"shade_col": Color("#e2dcef"), "gold_col": Color(PALETTE["gold"]), "star_col": Color(PALETTE["star"])})
		wing.add_child(mi)
	return n


# One feather: a vane round a quill from `root` along `dir` (in the wing's plane), cupped a little; WING_SHADER rounds
# its tip. UV = (across -1..1, along 0..1); UV2 = (seed, length); part = its kind (0 primary, 1 secondary, 2 covert,
# 3 small).
static func _feather(b, side: float, root: Vector2, dir: Vector2, len: float, wid: float, z: float, kind: float, seed: float, outer := 1.0) -> void:
	b.group()
	b.paint(Color(1, 1, 1), kind)
	var perp := Vector2(-dir.y, dir.x)
	var n := 8
	var idx := []
	for i in n:
		var u := pow(float(i) / (n - 1), 0.75)
		var c := root + dir * len * u + perp * len * 0.05 * u * u
		var w := wid * (0.45 + 0.55 * smoothstep(0.0, 0.25, u)) * lerpf(1.0, 0.85, smoothstep(0.7, 1.0, u))
		var row := []
		for v in [-1.0, 0.0, 1.0]:
			var ww: float = w * (outer if v > 0.0 else 1.0)
			var q: Vector2 = c + perp * ww * v
			var cup := 0.004 * len * (1.0 - absf(v))
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, z - cup)) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in n - 1:
		for j in 2:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


static func _edge(t: float) -> Vector2:
	var pts := [Vector2.ZERO, W_ELBOW, W_WRIST, W_HAND]
	var f := t * 3.0
	var i := mini(int(f), 2)
	return (pts[i] as Vector2).lerp(pts[i + 1], f - i)


static func _wing_mesh(side: float) -> ArrayMesh:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["chest"])
	for i in 10:
		var t := float(i) / 9.0
		var root := W_WRIST.lerp(W_HAND, t)
		var a := lerpf(-1.5, -0.98, t)
		_feather(b, side, root, Vector2(cos(a), sin(a)), lerpf(0.98, 1.12, t) - 0.12 * t * t, 0.1, 0.004 * i, 0.0, K.hash1(i + 0.5), 0.6)
	for i in 12:
		var t := float(i) / 11.0
		var root := W_WRIST.lerp(Vector2(0.02, 0.05), t)
		var a := lerpf(-1.5, -1.66, t)
		_feather(b, side, root, Vector2(cos(a), sin(a)), lerpf(0.96, 0.6, t), 0.11, -0.006 - 0.002 * i, 1.0, K.hash1(i + 20.5), 0.85)
	for face in [-1.0, 1.0]:
		var rows := [[0.42, 0.085, 15, 0.26], [0.26, 0.08, 14, 0.14], [0.14, 0.065, 13, 0.05]]
		for r in rows.size():
			var len: float = rows[r][0]
			var wid: float = rows[r][1]
			var cnt: int = rows[r][2]
			var down: float = rows[r][3]
			for i in cnt:
				var t := (float(i) + 0.5 * (r % 2)) / cnt
				var e := _edge(t * 0.98 + 0.02)
				var root := e + Vector2(0, -down * 0.6 - 0.01)
				var a := lerpf(-1.62, -1.3, t)
				var z: float = -(0.018 + 0.012 * r + 0.0008 * i) * face
				_feather(b, side, root, Vector2(cos(a), sin(a)), len * lerpf(0.85, 1.0, t), wid, z, 2.0, K.hash1(i * 7.3 + r * 31.0 + face + 5.0), 0.9)
	for face in [-1.0, 1.0]:
		for i in 18:
			var t := float(i) / 17.0
			var e := _edge(t)
			var a := lerpf(-1.75, -1.2, t) + 0.25
			_feather(b, side, e + Vector2(0, 0.02), Vector2(cos(a), sin(a)), 0.1, 0.05, -0.045 * face, 3.0, K.hash1(i * 3.7 + face * 9.0 + 2.0), 1.0)
	var k := WING_SCALE
	_cache[key] = WingMotion.tag(b.commit_rigid(), WingMotion.feathered(Vector3.ZERO, Vector3(W_ELBOW.x, W_ELBOW.y, 0) * k,
			Vector3(W_WRIST.x, W_WRIST.y, 0) * k, Vector3(W_HAND.x, W_HAND.y, 0) * k))
	return _cache[key]


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 main_col; uniform vec3 tip_col; uniform vec3 shade_col; uniform vec3 gold_col; uniform vec3 star_col;
varying float kind;
varying vec2 sl;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
}

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float hv(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv(i), hv(i + vec2(1, 0)), f.x), mix(hv(i + vec2(0, 1)), hv(i + vec2(1, 1)), f.x), f.y); }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float tip = sqrt(max(0.0, 1.0 - pow(max(u - 0.72, 0.0) / 0.28, 2.0)));
	float av = abs(v) / max(tip, 0.001);
	float edge = 0.95 - 0.06 * vn(vec2(u * 24.0 * len + seed * 50.0, sign(v) * 3.0));
	if (av > edge) { discard; }
	float barbs = 0.5 + 0.5 * sin((u * len - av * 0.03) * 700.0);
	barbs = mix(barbs, 0.5, smoothstep(0.15, 0.6, fwidth(u * len * 700.0) / 6.2832));
	// white, the flight feathers' tips washed lavender (the evening sky she reads her stars in)
	float wash = (kind < 0.5 ? 0.85 : (kind < 1.5 ? 0.55 : 0.15)) * smoothstep(0.5, 1.0, u);
	vec3 col = mix(main_col, tip_col, wash);
	col *= 0.96 + 0.04 * barbs;
	col = mix(col, shade_col, (1.0 - smoothstep(0.0, 0.35, u)) * 0.45);
	col = mix(col, shade_col, smoothstep(0.55, 0.9, av) * 0.25);
	col = mix(col, shade_col * 0.9, smoothstep(0.8, 0.95, av) * 0.35);
	col *= 0.97 + 0.05 * h1(seed * 29.0);
	float quill = 1.0 - smoothstep(0.02, 0.06 * (1.0 - u * 0.7), av);
	col = mix(col, vec3(0.96, 0.93, 0.86), quill * 0.8);
	float gold = 0.0;
	if (kind > 1.5 && kind < 2.5 && h1(seed * 17.0) > 0.35) {
		gold = (1.0 - smoothstep(0.04, 0.13 + 0.07 * h1(seed * 3.0), av)) * smoothstep(0.1, 0.3, u) * (1.0 - smoothstep(0.75, 0.95, u));
	}
	float glit = step(0.72, hv(floor(vec2(u * len * 320.0, v * 14.0)) + seed * 91.0));
	gold *= 0.55 + 0.45 * glit;
	col = mix(col, gold_col * (0.85 + 0.4 * glit), gold * 0.85);
	// a few tiny stars twinkling near the primaries' and secondaries' tips
	vec3 emit = pow(gold_col, vec3(2.2)) * gold * glit * 0.3;
	if (kind < 1.5) {
		vec2 sp = vec2(v * 0.05, u * len) / 0.016;
		vec2 cell = floor(sp);
		float hs = hv(cell + seed * 13.0);
		vec2 o = sp - cell - 0.5 - (vec2(hv(cell + 3.1), hv(cell + 7.7)) - 0.5) * 0.5;
		float r = length(o);
		float ang = atan(o.y, o.x);
		float spark = max(0.0, 1.0 - r / (0.18 + 0.1 * pow(abs(cos(ang * 2.0)), 8.0)));
		float on = step(0.86, hs) * smoothstep(0.55, 0.8, u);
		float tw = 0.55 + 0.45 * sin(TIME * (1.5 + 2.0 * hs) + hs * 40.0);
		float st = spark * on;
		col = mix(col, star_col, st * 0.8);
		emit += pow(star_col, vec3(2.2)) * st * tw * 1.4;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.85, 0.3, gold);
	METALLIC = gold * 0.5;
	SPECULAR = 0.3;
	EMISSION = emit;
	BACKLIGHT = vec3(0.3, 0.29, 0.31);
}
"""


# ================================================================ the materials

static func material(skin_hex: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	return K.material("tall_mage" + ("2" if two_sided else "") + ("n" if no_shadows else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "", ", shadows_disabled" if no_shadows else ""]) + _code(), params)


# The hanging pieces: the same shader, hung from `pivot` by gravity and swinging (HANG).
static func _hang_mat(skin_hex: String, pivot: Vector3, out_dir: Vector3, phase: float) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	params["skin_col"] = Color(skin_hex)
	params["pivot"] = pivot
	params["out_dir"] = out_dir
	params["phase"] = phase
	return K.material("tall_mage_hang", "shader_type spatial;\n#define HANG\nrender_mode diffuse_burley;\n" + _code(), params)


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var fr := _hat_frame()
	var code := SHADER.replace("$HAT_C", _v3(fr[0])).replace("$HAT_AX", _v3(fr[1])).replace("$HAT_ZA", _v3(fr[2])) \
			.replace("$ROBE_HEM", "%.4f" % ROBE_HEM).replace("$NECKLINE", F.neckline_code())
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 robe_col; uniform vec3 robe_dark_col; uniform vec3 robe_light_col;
uniform vec3 magenta_col; uniform vec3 magenta_dark_col; uniform vec3 trim_col; uniform vec3 trim_dark_col;
uniform vec3 gold_col; uniform vec3 gold_light_col; uniform vec3 glow_col; uniform vec3 star_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col; uniform vec3 silver_col;
uniform vec3 book_col; uniform vec3 book_dark_col; uniform vec3 paper_col; uniform vec3 ribbon_col;
uniform vec3 tights_col; uniform vec3 boot_col; uniform vec3 boot_dark_col; uniform vec3 sole_col;
#ifdef HANG
uniform vec3 pivot; uniform vec3 out_dir; uniform float phase;
#endif
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 u2;
varying vec3 mn;          // the normal in model space (the hat's brim: top or underside)

const vec3 HAT_C = $HAT_C;
const vec3 HAT_AX = $HAT_AX;
const vec3 HAT_ZA = $HAT_ZA;
const float ROBE_HEM = $ROBE_HEM;
$NECKLINE

vec3 rot(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	u2 = UV2;
#ifdef HANG
	// hung from its pivot the way the world's down is (the hips lean, run and turn under it; never in through her), and
	// swaying a little, fore and aft, and twisting
	vec3 down = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, -1.0, 0.0));
	vec3 od = normalize(vec3(out_dir.x, 0.0, out_dir.z));
	float inw = dot(down, od);
	if (inw < 0.0) { down = normalize(down - od * inw * 0.85); }
	vec3 d0 = vec3(0.0, -1.0, 0.0);
	vec3 ax = cross(d0, down);
	float s = length(ax);
	float ang = min(atan(s, dot(d0, down)), 1.0);
	float sw = 0.12 * sin(TIME * 2.3 + phase) + 0.05 * sin(TIME * 3.9 + phase * 1.7);
	float tw = 0.1 * sin(TIME * 1.3 + phase * 0.7);
	vec3 q = VERTEX - pivot;
	vec3 nn = NORMAL;
	q = rot(q, od, sw);
	nn = rot(nn, od, sw);
	q = rot(q, vec3(0.0, 1.0, 0.0), tw);
	nn = rot(nn, vec3(0.0, 1.0, 0.0), tw);
	if (s > 1e-5) {
		q = rot(q, ax / s, ang);
		nn = rot(nn, ax / s, ang);
	}
	VERTEX = pivot + q;
	NORMAL = nn;
#endif
	mn = NORMAL;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

float sd_star(vec2 p, float r, float n, float m) {
	float an = 3.14159 / n;
	float en = 3.14159 / m;
	vec2 acs = vec2(cos(an), sin(an));
	vec2 ecs = vec2(cos(en), sin(en));
	float bn = mod(at2(p.x, p.y), 2.0 * an) - an;
	p = length(p) * vec2(cos(bn), abs(sin(bn)));
	p -= r * acs;
	p += ecs * clamp(-dot(p, ecs), 0.0, r * acs.y / ecs.y);
	return length(p) * sign(p.x);
}

// a crescent (its opening toward +y)
float sd_moon(vec2 p, float r, float bite) {
	float d1 = length(p) - r;
	float d2 = length(p - vec2(0.0, r * bite)) - r * 0.86;
	return max(d1, -d2);
}

// Stitched stars scattered over a surface (p in metres on it): coverage, and which kind (0 gold thread, 1 glowing).
// (the edge's softness is taken once, here: fwidth inside the loop's branches is garbage where neighbouring pixels
// take different branches, and drew every cell's outline)
float star_field(vec2 p, float cell, float dens, float rad, float seed, out float kind) {
	float aa = max(max(fwidth(p.x), fwidth(p.y)), 1e-6);
	vec2 c = floor(p / cell);
	float cov = 0.0;
	kind = 0.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 cc = c + vec2(float(i), float(j));
			float h = h3(vec3(cc, seed));
			if (h < dens) {
				vec2 o = (cc + 0.5 + (vec2(h3(vec3(cc, seed + 3.0)), h3(vec3(cc, seed + 7.0))) - 0.5) * 0.6) * cell;
				float r = rad * mix(0.6, 1.25, h3(vec3(cc, seed + 11.0)));
				float ro = h3(vec3(cc, seed + 13.0)) * 6.28;
				vec2 q = p - o;
				q = vec2(q.x * cos(ro) - q.y * sin(ro), q.x * sin(ro) + q.y * cos(ro));
				float pick = h3(vec3(cc, seed + 17.0));
				float sd = pick > 0.45 ? sd_star(q, r, 5.0, 2.5) : (pick > 0.12 ? sd_star(q, r * 0.85, 4.0, 3.4) : length(q) - r * 0.3);
				float cv = 1.0 - smoothstep(-aa, aa, sd);
				if (cv > cov) { cov = cv; kind = step(0.8, h3(vec3(cc, seed + 19.0))); }
			}
		}
	}
	return cov;
}

// fine cloth (a twill) and its shading toward the folds
vec3 cloth(vec3 base, vec3 p, float scale) {
	float k = (p.x * 0.7 + p.y + p.z * 0.7) * scale;
	float tw = 0.5 + 0.5 * sin(k);
	tw = mix(tw, 0.5, smoothstep(0.4, 1.2, fwidth(k)));
	return base * (0.93 + 0.1 * tw) * (0.96 + 0.06 * n3(p * 60.0));
}

// a constellation: dots joined by fine lines (p, and five points; n how many)
float constellation(vec2 p, vec2 a, vec2 b, vec2 c, vec2 d, vec2 e, out float dots) {
	float l = 0.0;
	l = max(l, inside(seg_d(p, a, b) - 0.0009));
	l = max(l, inside(seg_d(p, b, c) - 0.0009));
	l = max(l, inside(seg_d(p, c, d) - 0.0009));
	l = max(l, inside(seg_d(p, d, e) - 0.0009));
	dots = max(max(inside(length(p - a) - 0.0042), inside(length(p - b) - 0.0032)), max(inside(length(p - c) - 0.0036), max(inside(length(p - d) - 0.003), inside(length(p - e) - 0.0038))));
	dots = max(dots, inside(sd_star(p - a, 0.009, 4.0, 3.0)));
	return l;
}

// a rune: a few gold strokes in a cell (cu across 0..1, cv up 0..1), picked by its seed
float rune(vec2 q, float seed, float aa) {
	float r = 0.0;
	vec2 pts[6] = vec2[6](vec2(0.2, 0.1), vec2(0.8, 0.1), vec2(0.5, 0.5), vec2(0.2, 0.9), vec2(0.8, 0.9), vec2(0.5, 0.1));
	for (int k = 0; k < 4; k++) {
		float h1 = h3(vec3(seed, float(k), 1.0));
		float h2 = h3(vec3(seed, float(k), 2.0));
		int ia = int(h1 * 5.99);
		int ib = int(h2 * 5.99);
		if (ia == ib) { ib = (ib + 2) % 6; }
		r = max(r, 1.0 - smoothstep(-aa, aa, seg_d(q, pts[ia], pts[ib]) - 0.07));
	}
	r = max(r, (1.0 - smoothstep(-aa, aa, seg_d(q, vec2(0.5, 0.05), vec2(0.5, 0.95)) - 0.07)) * step(0.5, h3(vec3(seed, 9.0, 3.0))));
	return r;
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.8;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float tw = 0.7 + 0.3 * sin(TIME * 2.1 + dot(rp, vec3(31.0, 17.0, 23.0)));
	if (part < 0.5) {
		// hands
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
		// (up her chest and neck the skin's fill eases to her face's, so face, neck and chest share one shade tone:
		// Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
		back = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		rough = 0.55;
		spec = 0.4;
	} else if (part < 2.5) {
		// the robe's bodice and fitted sleeves: violet twill, tiny stitched stars; skin above the collar
		bool body = part < 1.5;
		float nd = body && rp.z > 0.02 ? neck_d(rp) : 1.0;
		if (body && (rp.y > 1.9 || nd < 0.0)) {
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
			back = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			rough = 0.55;
			spec = 0.4;
		} else {
			c = cloth(robe_col, rp, 1100.0);
			vec2 sp = body ? vec2(at2(rp.x, rp.z + 0.01) * 0.14, rp.y) : vec2(rp.x, at2(rp.z, rp.y - 1.82) * 0.04);
			float sk;
			float st = star_field(sp, 0.045, 0.3, 0.0045, 3.0, sk);
			// the V's facing: a magenta band along the neckline, gold piped at its edge and inside
			float facing = 1.0 - smoothstep(0.0085, 0.0095, nd);
			st *= 1.0 - facing;
			c = mix(c, cloth(magenta_col, rp, 1500.0), facing);
			c = mix(c, gold_col, max(band(nd - 0.0012, 0.0011), band(nd - 0.0092, 0.0007)));
			emit += star_col * st * sk * 0.3 * tw;
			c = mix(c, mix(gold_col, star_col, sk), st * 0.85);
			// (the fitted sleeve's own grey-blue cuff at the wrist, under the bell)
			if (!body && abs(rp.x) > 0.945) {
				c = cloth(trim_col, rp, 1300.0);
				c = mix(c, gold_col, band(abs(rp.x) - 0.95, 0.0016));
			}
			rough = 0.82;
			spec = 0.28;
			if (st > 0.5) { rough = 0.4; spec = 0.5; metal = 0.3 * (1.0 - sk); }
		}
	} else if (part < 3.5) {
		// the bell sleeves: robe outside, magenta satin inside, a grey-blue cuff with gold piping at the opening
		float ax = abs(rp.x);
		if (FRONT_FACING || vcol.a < 0.75) {
			c = cloth(robe_col, rp, 1100.0);
			float sk;
			float st = star_field(vec2(ax, at2(rp.z, rp.y - 1.82) * 0.07), 0.04, 0.32, 0.0042, 5.0, sk);
			c = mix(c, mix(gold_col, star_col, sk), st * 0.85);
			emit += star_col * st * sk * 0.3 * tw;
			float cuff = smoothstep(0.952, 0.955, ax);
			if (vcol.a < 0.75) { cuff = 1.0; }
			vec3 cc = cloth(trim_col, rp, 1300.0);
			cc = mix(cc, gold_col * 1.05, max(band(ax - 0.958, 0.0015), band(ax - 0.988, 0.0013)));
			// gold sparkles round the cuff
			float a = at2(rp.z, rp.y - 1.82);
			vec2 cq = vec2(fract(a * 3.0) - 0.5, (ax - 0.973) / 0.06);
			cc = mix(cc, gold_col, inside(sd_star(cq * vec2(0.3, 1.0) * 2.0, 0.1, 4.0, 3.6)) * 0.9);
			c = mix(c, cc, cuff);
			if (!FRONT_FACING) { c *= 0.75; }
			rough = mix(0.82, 0.7, cuff);
			spec = 0.28;
		} else {
			c = cloth(magenta_col, rp, 1500.0) * 0.92;
			float sheen = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
			c = mix(c, magenta_col * 1.3 + 0.05, sheen * 0.3);
			rough = 0.45;
			spec = 0.5;
		}
	} else if (part < 4.5) {
		// the petal collar: magenta, edged in gold, lined darker
		c = cloth(magenta_col, rp, 1500.0);
		float e = UV.y;
		c = mix(c, gold_col, smoothstep(0.86, 0.9, e));
		c = mix(c, gold_col, band(UV.x - 0.0, 0.004) + band(UV.x - 1.0, 0.004));
		if (!FRONT_FACING) { c = mix(magenta_dark_col, c, 0.4); }
		rough = e > 0.88 ? 0.35 : 0.6;
		spec = 0.4;
		metal = e > 0.88 ? 0.5 : 0.0;
	} else if (part < 5.5) {
		// metal: gold or silver; a button's face stamped with a star
		c = vcol.rgb;
		float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c = mix(c, c * 0.6, pow(ndv, 4.0) * 0.25);
		c = mix(c, vec3(1.0, 0.97, 0.88), pow(1.0 - ndv, 3.0) * 0.4);
		if (vcol.a < 0.75) {
			float sd = sd_star(UV * vec2(1.0, -1.0), 0.62, 5.0, 2.6);
			c = mix(c * 0.72, c * 1.1 + 0.05, inside(sd));
			emit += star_col * inside(sd) * 0.15;
		}
		metal = 0.85;
		rough = 0.28;
		spec = 0.6;
		emit += vcol.rgb * 0.04;
	} else if (part < 6.5) {
		// the magenta underskirt: satin, gold stars, a gold crescent moon low at the front
		c = cloth(magenta_col, rp, 1500.0);
		float sheen = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
		c = mix(c, magenta_col * 1.25 + 0.04, sheen * 0.25);
		vec2 sp = vec2(at2(rp.x, rp.z + 0.015) * 0.3, rp.y);
		float sk;
		float st = star_field(sp, 0.05, 0.45, 0.0075, 7.0, sk);
		c = mix(c, gold_col, st * 0.9);
		emit += star_col * st * sk * 0.35 * tw;
		vec2 mq = vec2(sp.x, rp.y - 0.84);
		float moon = inside(sd_moon(vec2(mq.x, mq.y) , 0.045, 0.42));
		c = mix(c, gold_col * 1.05, moon);
		emit += gold_col * moon * 0.08;
		if (!FRONT_FACING) { c *= 0.6; }
		rough = (st + moon) > 0.5 ? 0.35 : 0.5;
		spec = 0.45;
		metal = (st + moon) > 0.5 ? 0.4 : 0.0;
	} else if (part < 7.5) {
		// the robe's skirt: violet twill, stitched stars thicker toward the hem; a grey-blue hem of gold runes between gold
		// piping; grey-blue facings with gold piping up the front edges; a constellation on each front panel; magenta lining
		float hem = u2.y;
		float edge = u2.x;
		vec2 sp = vec2(at2(rp.x, rp.z + 0.015) * 0.3, rp.y);
		if (FRONT_FACING) {
			c = cloth(robe_col, rp, 1100.0);
			c *= 1.0 - 0.1 * smoothstep(0.0, 0.5, hem) * (1.0 - smoothstep(0.5, 0.9, hem)) * 0.0;
			float sk;
			float st = star_field(sp, 0.042, mix(0.55, 0.18, smoothstep(0.05, 0.6, hem)), 0.0055, 11.0, sk);
			c = mix(c, mix(gold_col, star_col, sk), st * 0.85);
			emit += star_col * st * sk * 0.35 * tw;
			// a constellation on each front panel
			float side = rp.x < 0.0 ? -1.0 : 1.0;
			vec2 cp = vec2(rp.x * side, rp.y);
			float dots;
			float lines = side > 0.0
					? constellation(cp, vec2(0.075, 1.17), vec2(0.105, 1.11), vec2(0.095, 1.04), vec2(0.135, 0.98), vec2(0.125, 0.9), dots)
					: constellation(cp, vec2(0.085, 1.15), vec2(0.13, 1.12), vec2(0.15, 1.05), vec2(0.115, 1.0), vec2(0.14, 0.93), dots);
			float con = max(lines * 0.85, dots) * step(0.0, rp.z);
			c = mix(c, glow_col, con);
			emit += glow_col * con * (0.9 + 0.6 * tw) * 0.8;
			// the hem: grey-blue, gold piping, runes between
			float hb = 1.0 - smoothstep(0.056, 0.058, hem);
			float fb = 1.0 - smoothstep(0.0115, 0.0135, edge);
			vec3 tc = cloth(trim_col, rp, 1300.0);
			float pip = max(band(hem - 0.009, 0.0017), band(hem - 0.049, 0.0017));
			float cell = sp.x / 0.032;
			vec2 rq = vec2(fract(cell), (hem - 0.017) / 0.024);
			float raa = max(max(fwidth(cell), fwidth(hem / 0.024)), 1e-5);
			float ru = (rq.y > 0.0 && rq.y < 1.0) ? rune(rq, floor(cell) + 0.5, raa) : 0.0;
			tc = mix(tc, gold_col, max(pip, ru) * 0.95);
			float fpip = band(edge - 0.0105, 0.0013);
			c = mix(c, tc, max(hb, fb));
			c = mix(c, gold_col, fpip * (1.0 - hb));
			rough = (pip + ru + fpip) > 0.5 ? 0.4 : 0.82;
			metal = (pip + ru + fpip) > 0.5 ? 0.35 : 0.0;
			spec = 0.3;
		} else {
			c = cloth(magenta_col, rp, 1500.0) * 0.82;
			rough = 0.5;
			spec = 0.4;
		}
	} else if (part < 8.5) {
		// leather: grain, darker edges, a stitched line
		c = vcol.rgb * (0.9 + 0.15 * n3(rp * 400.0)) * (0.94 + 0.08 * n3(rp * 90.0));
		rough = 0.6;
		spec = 0.35;
		float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c *= mix(0.75, 1.0, smoothstep(0.0, 0.5, ndv));
		if (abs(rp.y - 1.415) < 0.04 && rp.y > 1.37) {
			float st = band(rp.y - 1.387, 0.0008) + band(rp.y - 1.443, 0.0008);
			float dash = step(0.45, fract(at2(rp.x, rp.z) * 60.0));
			c = mix(c, leather_dark_col * 0.7 + 0.2, st * dash * 0.7);
		}
	} else if (part < 9.5) {
		c = vcol.rgb * (0.92 + 0.1 * n3(rp * 300.0));
		rough = 0.85;
		spec = 0.25;
	} else if (part < 10.5) {
		// navy tights: a fine knit
		float k = rp.y * 2400.0;
		float rib = 0.5 + 0.5 * sin(at2(rp.x - sign(rp.x) * 0.145, rp.z) * 40.0);
		c = tights_col * (0.9 + 0.12 * rib) * (0.95 + 0.05 * sin(k));
		rough = 0.8;
		spec = 0.25;
	} else if (part < 11.5) {
		// boots: brown leather, the sole dark, a gold band round the cuff, a stitched star on the shaft's outside
		c = boot_col * (0.9 + 0.12 * n3(rp * 300.0));
		c = mix(c, sole_col, smoothstep(0.016, 0.006, rp.y));
		float side = rp.x < 0.0 ? -1.0 : 1.0;
		if (vcol.a < 0.75) {
			c = gold_col;
			metal = 0.6;
			rough = 0.3;
		} else {
			vec2 sq = vec2((rp.z + 0.004) , rp.y - 0.32);
			float sx = (rp.x - side * 0.145) * side;
			if (sx > 0.02) {
				float st = inside(sd_star(sq, 0.024, 5.0, 2.4)) * (1.0 - inside(sd_star(sq, 0.017, 5.0, 2.4)));
				c = mix(c, gold_col, st);
				metal = st * 0.5;
			}
			rough = 0.5;
		}
		spec = 0.4;
		float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c = mix(c, c * 1.3 + 0.03, pow(1.0 - ndv, 3.0) * 0.4);
	} else if (part < 12.5) {
		// the hat: periwinkle felt, fine speckles, gold-stitched stars and a crescent moon on the cone, stars round the brim
		vec3 q = rp - HAT_C;
		float h = dot(q, HAT_AX);
		vec3 xa = vec3(1.0, 0.0, 0.0);
		float a = at2(dot(q, xa), dot(q, HAT_ZA));
		vec3 rad = q - HAT_AX * h;
		float r = length(rad);
		c = robe_col * 1.05 * (0.9 + 0.12 * n3(rp * 260.0)) * (0.96 + 0.06 * n3(rp * 40.0));
		c = mix(c, robe_light_col, step(0.985, h3(floor(rp * 900.0))) * 0.5);
		float deco = 0.0;
		float glow = 0.0;
		if (h > 0.04 && h < 0.3) {
			// on the cone: (round, up) in metres on its surface
			vec2 cp = vec2(a * r, h);
			vec2 mq = cp - vec2(0.0, 0.135);
			deco = max(deco, inside(sd_moon(vec2(mq.y, -mq.x) * vec2(1.0, 1.0), 0.032, 0.42)));
			float sk;
			float st = star_field(cp + vec2(0.3, 0.0), 0.05, 0.42, 0.0085, 21.0, sk);
			st *= 1.0 - inside(length(mq) - 0.05);
			deco = max(deco, st);
			glow = st * sk;
		} else if (h < 0.01 && r > 0.15) {
			// round the brim's top
			vec2 bp = vec2(a * 0.2, r);
			float sk;
			float top = step(0.0, dot(normalize(mn), HAT_AX));
			float st = star_field(bp, 0.055, 0.5, 0.0085, 23.0, sk) * top;
			deco = max(deco, st);
			glow = st * sk;
			// (the underside lined in the sleeves' magenta, a little sheen on it)
			vec3 lining = cloth(magenta_col, rp, 1500.0) * 0.85;
			float sheen = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
			lining = mix(lining, magenta_col * 1.3 + 0.04, sheen * 0.3);
			c = mix(lining, c, top);
		}
		c = mix(c, mix(gold_col, star_col, glow), deco);
		emit += star_col * glow * 0.45 * tw;
		rough = deco > 0.5 ? 0.35 : 0.88;
		spec = deco > 0.5 ? 0.55 : 0.2;
		metal = deco > 0.5 ? 0.4 * (1.0 - glow) : 0.0;
	} else if (part < 13.5) {
		// the hat's band: orange leather, gold piping top and bottom
		vec3 q = rp - HAT_C;
		float h = dot(q, HAT_AX);
		c = leather_col * (0.9 + 0.14 * n3(rp * 400.0));
		float pip = max(band(h - 0.004, 0.002), band(h - 0.032, 0.002));
		c = mix(c, gold_col, pip);
		rough = pip > 0.5 ? 0.35 : 0.6;
		metal = pip * 0.5;
		spec = 0.35;
	} else if (part < 14.5) {
		// glowing: crystals and stars
		float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 hot = mix(vcol.rgb, vec3(1.0), 0.55);
		c = mix(vcol.rgb, hot, pow(ndv, 2.0));
		emit = mix(vcol.rgb * 0.9, hot, pow(ndv, 3.0)) * (0.75 + 0.25 * tw);
		rough = 0.15;
		spec = 0.8;
	} else {
		// the spellbook: teal leather tooled with a gold border; cream page edges
		if (vcol.a < 0.75) {
			c = paper_col * (0.85 + 0.15 * sin(dot(rp, vec3(0.0, 1.0, 0.0)) * 3000.0));
			rough = 0.9;
		} else {
			c = vcol.rgb * (0.88 + 0.16 * n3(rp * 350.0));
			rough = 0.55;
		}
		spec = 0.3;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	EMISSION = pow(clamp(emit, 0.0, 4.0), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
}
"""
