# The Pegasus Maiden angel (NAME "PegasusKnight", the Hellhound's twin; rebuilt from scratch Dec 8 on Ted's note 3: "The
# pegasus angel isn't at all what I was thinking. Can you use this image as a starting point?": his picture is
# tools/previews/concepts/prismatic/pegasus_ref.png, a unicorn-pegasus maiden; reference only). Soft, pretty and a little
# whimsical: pastel, pearlescent, gold and sparkle.
#   - head (pegasus_knight_head.gd): fair rosy face, aqua eyes, long wavy silver-lavender hair to her waist with a plait
#     on her right and little white flowers and gold star pins on her left; white horse's ears standing out of her
#     hair; a spiral pearly horn rising from her brow out of a gold circlet with a teal gem;
#   - a white-and-gold armoured bodice (the figure's torso, painted: SHADER): pearl-white plate scrolled with gold
#     filigree, a gold rim along the sweetheart neckline, a teal gem in a gold star under her bust; a gold choker with a
#     star at her throat; pearl pauldrons in three lames, scalloped and gold-edged, each with a little feathered wing
#     rising from it; bare arms with a gold armlet; pearl bracers with gold rims and a star;
#   - a gold belt, a pointed pearl stomacher over the skirt's top with a teal gem at its point, pearl tassets over her
#     hips with a gold star each, a gold chain swagged between them;
#   - a long iridescent skirt, white at the waist blushing to lilac at the hem, sparkling, slit high up the front (its
#     edges and hem banded in gold), so her legs show as she walks;
#   - pale stockings with gold-banded tops, pearl knee cops (a gold horseshoe on each, for luck) and greaves, furry white
#     fetlocks, gold hooves;
#   - a long flowing lilac horse's tail from the small of her back, swaying on helper bones (H.ManeSway);
#   - her spear across her back (a pearl shaft wound with gold, a crystal blade on a gold winged guard with a teal gem),
#     slung from a sling of lavender leather stitched with gold: over her left shoulder, down across her chest under a
#     gold buckle and into her belt at her right hip; behind her it runs to a band round the shaft, buckled (Dec 14);
#   - crown (crown()): a gold star-and-thorn halo, a ring of fine thorny twigs set with twinkling stars;
#   - wings (wings()): big white wings with a pearly rainbow sheen, in span sections (Arm, Forearm, Hand) for the
#     articulated wing system (built as rising_phoenix.gd's; the innermost feathers shorter, so they end above her tail).
# Her figure is tall_figure.gd's (F): everything on the body is placed with F's surface helpers and skinned by F.rule;
# the skirt and what lies on it by F.skirt_rule. Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her
# left, the T-pose), skinned by K's Bag. One shader paints the body from each vertex's rest position and part id.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/pegasus_knight_head.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")
const NAME := "PegasusKnight"
const LABEL := "Pegasus Maiden"
const ROLE := "angel"
const CROWN := "pegasus_halo"
const CROWN_LABEL := "Maiden's Star & Thorns"

# Her crouch (TallRig.crouch): the skirt is open in front, so her knees may come forward further than under a closed
# gown; the heels stay well inside its back.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -30.0], "upperleg.r": [Vector3.RIGHT, -30.0],
		"lowerleg.l": [Vector3.RIGHT, 56.0], "lowerleg.r": [Vector3.RIGHT, 56.0],
		"foot.l": [Vector3.RIGHT, -26.0], "foot.r": [Vector3.RIGHT, -26.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.11,
}

# Colours as seen (the shaders turn them linear). Her skin is her head's (H.PALETTE).
const PALETTE := {
	"skin": "#f8e0d4",
	"pearl": "#fbf8f6", "pearl_shade": "#d6cfe4",
	"gold": "#f0c45c", "gold_dark": "#9a6a1e", "gold_hi": "#fff2c0",
	"gem": "#2fd6c8",
	"skirt": "#fefdff", "skirt_low": "#e0d2f6", "skirt_blush": "#f8e8f6", "lining": "#f6f0fc",
	"stockings": "#faf6f8",
	"tail": "#ebe4f4", "tail_dark": "#9f94c2", "tail_tip": "#f4d6ee",
	"fur": "#fdfbff", "crystal": "#d2f2ff",
	"strap": "#cbbbe9", "strap_dark": "#8d7cbc",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_GOLD := 1.0       # gold: COLOR.a says which (A_*)
const P_BODICE := 2.0     # the torso: pearl plate and gold filigree below the neckline, skin above
const P_SKIRT := 3.0      # COLOR.a: how far out on a flute
const P_GEM := 4.0
const P_STOCK := 5.0
const P_PLATE := 6.0      # pearl plate: COLOR.a says which (A_*); UV across / along it
const P_HOOF := 7.0
const P_FUR := 8.0        # the fetlocks (UV: round, down)
const P_TAIL := 9.0       # the tail's hair (UV: round, along 0 root .. 1 end; COLOR.r a lock's seed)
const P_SPEAR := 10.0     # COLOR.a 1 the shaft (UV: round, along), 0.5 the crystal blade (UV: across -1..1, along)
const P_FEATHER := 11.0   # the pauldrons' little wings (UV: across -1..1, along 0..1)
const P_STRAP := 12.0     # the spear's sling, leather (UV: across -1..1, along it in metres)

const A_RIM := 0.1        # gold rims, rolls, settings, the choker, the chain
const A_BELT := 0.4
const A_PAUL := 0.9       # a pauldron's cap and lames (UV: across -1..1, down 0..1)
const A_BRACER := 0.7     # (UV.y along it)
const A_STOM := 0.6       # the stomacher (UV: across -1..1, down 0..1)
const A_TASSET := 0.5     # (UV: across -1..1, down 0..1)
const A_KNEE := 0.35      # knee cops (UV.y toward the rim)
const A_GREAVE := 0.25    # (UV.y down it)
const A_LAME := 0.15      # the lame under a knee cop (UV.y toward its edges)

static var _cache := {}


# ================================================================ the pieces Characters asks for

# Her neckline: a soft sweetheart scoop (its lowest point at her middle, its half width where it rises, its shape), a
# little cleavage showing above the bodice.
const NECK_V := [1.688, 0.1, 2.2]


static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var tail := H.ManeSway.ensure_bones(sk)    # (before the first K.put makes the skin, whichever slot comes first)
	_figure()
	_add(sk, slot, role, skin_hex, tail)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String, tail: bool) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Pegasus_Body", _body_mesh(), material(skin, false))
			# (the skin above the neckline is its own piece taking no shadows, as her head's neck does (F.split_bare). Dec 10:
			# with the choker gone, a shadowless neck over a chest in its own shadow (sun behind her) met in a line)
			K.put(sk, "Pegasus_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Pegasus_Armour", _armour_mesh(), material(skin, true))
			K.put(sk, "Pegasus_Spear", _spear_mesh(), material(skin, false))
		"lower":
			K.put(sk, "Pegasus_Skirt", _skirt_mesh(), material(skin, true))
			K.put(sk, "Pegasus_Legs", _legs_mesh(), material(skin, false))
			K.put(sk, "Pegasus_Hips", _hips_mesh(), material(skin, false))
			K.put(sk, "Pegasus_Tail", H.ManeSway.remapped(_tail_mesh(), sk, tail), material(skin, true))
			# (her skirt is open in front, so her legs keep more of their swing than under a closed gown; the knee's bend
			# is held in, so a heel kicked up behind stays inside the skirt's back)
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			gown.set("keep", {"upperleg.l": 0.55, "upperleg.r": 0.55, "lowerleg.l": 0.3, "lowerleg.r": 0.3})
			gown.set("crouched", {"upperleg.l": 0.1, "upperleg.r": 0.1, "lowerleg.l": 0.04, "lowerleg.r": 0.04})
			sk.add_child(gown)   # (before the rig's crouch: it softens the animation's swing, not the crouch)
			if tail and not sk.get_children().any(func(n): return n.get_script() == H.ManeSway):
				var sway = H.ManeSway.new()
				sway.name = "PegasusTail"
				sk.add_child(sway)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ small tools

# A round tube along a closed loop (no point repeated), its section's up away from `up_of(p)`.
static func _loop_tube(b, path: Array, up_of: Callable, sides: int, r: float) -> void:
	var n := path.size()
	var rings := []
	for i in n + 1:
		var k := i % n
		var p: Vector3 = path[k]
		var t: Vector3 = ((path[(k + 1) % n] as Vector3) - (path[(k + n - 1) % n] as Vector3)).normalized()
		var up: Vector3 = up_of.call(p)
		up = (up - t * up.dot(t)).normalized()
		var sd := t.cross(up).normalized()
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(p + (sd * cos(a) + up * sin(a)) * r)
		rings.append(ring)
	b.tube(rings, false)


# A faceted gem (an oval, rx by ry) on the plane through c facing n, `ax` its width's way: a crown of facets round a
# table and a point (each facet its own smoothing group, so they flash), a flat back.
static func _gem_at(b, c: Vector3, n: Vector3, ax: Vector3, rx: float, ry: float, h: float) -> void:
	n = n.normalized()
	ax = (ax - n * ax.dot(n)).normalized()
	var ay := n.cross(ax).normalized()
	var cnt := 10
	var rim := []
	var tab := []
	for j in cnt:
		var a := TAU * j / cnt
		var d := ax * cos(a) * rx + ay * sin(a) * ry
		rim.append(c + d + n * h * 0.2)
		tab.append(c + d * 0.52 + n * h * 0.85)
	var tip := c + n * h
	b.paint(Color(1, 1, 1, 1), P_GEM)
	for j in cnt:
		var j2 := (j + 1) % cnt
		b.group()
		var o: Vector3 = ((rim[j] + rim[j2]) * 0.5 - c).normalized() + n
		var i0: int = b.add(rim[j])
		var i1: int = b.add(rim[j2])
		var i2: int = b.add(tab[j2])
		var i3: int = b.add(tab[j])
		b.tri(i0, i1, i2, o)
		b.tri(i0, i2, i3, o)
		b.group()
		b.tri(b.add(tab[j]), b.add(tab[j2]), b.add(tip), n)
	b.group()
	var back: int = b.add(c - n * h * 0.1)
	for j in cnt:
		b.tri(back, b.add(rim[(j + 1) % cnt]), b.add(rim[j]), -n)


# A gold bezel ring round a gem's place.
static func _bezel(b, c: Vector3, n: Vector3, ax: Vector3, rx: float, ry: float) -> void:
	n = n.normalized()
	ax = (ax - n * ax.dot(n)).normalized()
	var ay := n.cross(ax).normalized()
	var rows := []
	for e in [[1.0, -0.002], [1.22, 0.0], [1.2, 0.0024], [1.0, 0.003]]:
		var ring := []
		for j in 20:
			var a := TAU * j / 20.0
			ring.append(c + (ax * cos(a) * rx + ay * sin(a) * ry) * float(e[0]) + n * float(e[1]))
		rows.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	b.tube(rows, false)


# A star of gold (pts points; the long ones `r`, the short ones `r * inner`), raised and faceted, facing n with its
# first point along `up`.
static func _star(b, c: Vector3, n: Vector3, up: Vector3, r: float, pts := 4, inner := 0.36, h := 0.25) -> void:
	n = n.normalized()
	up = (up - n * up.dot(n)).normalized()
	var sd := n.cross(up).normalized()
	var ring := []
	for k in pts * 2:
		var a := TAU * k / (pts * 2)
		var rr := r if k % 2 == 0 else r * inner
		ring.append(c + (up * cos(a) + sd * sin(a)) * rr)
	var top := c + n * r * h
	var bot := c - n * r * 0.08
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	for k in pts * 2:
		var k2 := (k + 1) % (pts * 2)
		b.group()
		b.tri(b.add(top), b.add(ring[k]), b.add(ring[k2]), n)
		b.group()
		b.tri(b.add(bot), b.add(ring[k2]), b.add(ring[k]), -n)


# A small feather: a cupped vane from root along dir (its face toward n), hw its half width. UV (across -1..1, along).
static func _feather(b, root: Vector3, dir: Vector3, n: Vector3, len: float, hw: float, curl: float) -> void:
	dir = dir.normalized()
	n = (n - dir * n.dot(dir)).normalized()
	var perp := n.cross(dir).normalized()
	var rows := []
	var uvs := []
	for i in 7:
		var u := float(i) / 6.0
		var w := hw * (0.45 + 0.55 * smoothstep(0.0, 0.25, u)) * sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.55, 0.0) / 0.45, 2.0))) + 0.0005
		var row := []
		var uvr := []
		for j in 5:
			var v := -1.0 + 2.0 * j / 4.0
			row.append(root + dir * len * u + perp * w * v + n * (len * curl * u * u - 0.12 * w * (1.0 - v * v)))
			uvr.append(Vector2(v, u))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FEATHER)
	b.grid(rows, func(_p: Vector3) -> Vector3: return n, false, uvs)


# ================================================================ the body: bodice (torso), arms, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the torso, one piece: the figure's fitted-cloth surface; the shader paints the bodice and the skin above it
	b.paint(Color(1, 1, 1), P_BODICE)
	# (under the belt and the skirt the torso is never seen: coarser there, as glass_saint.gd's)
	F.torso(b, 48, 1.0, 0.0, 1.395, F.TOP_Y)
	b.group()
	F.torso(b, 12, 1.0, 0.0, F.CROTCH_Y, 1.395)
	# bare arms and hands (the figure's); the arm's root painted as the torso, so the bodice carries on over the shoulder
	# under the pauldron
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		F.arm(b, side, P_BODICE, 16)
		b.group()
		F.hand(b, side)
	var both := F.split_bare(F.true_normals(b, b.commit(), true), P_BODICE, NECK_V)
	# (Dec 14, the triangle trim: round the top of each arm's root, under the pauldron, the bodice is never seen in any
	# pose: not drawn. trim_hidden.gd)
	_cache["body"] = TH.cull(both[0], func(_c: Vector3, part: float, cs: Array) -> bool:
		return part == P_BODICE and cs.all(func(p: Vector3) -> bool: return p.y > SHOULDER_HIDDEN[0] and p.y < SHOULDER_HIDDEN[1] and p.z < 0.05))
	# (Dec 14, the triangle trim: the bare skin up her neck under her head's own neck mesh is never seen in any pose: not
	# drawn. trim_hidden.gd)
	_cache["bare"] = TH.cull(both[1], func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool: return p.y > NECK_HIDDEN))
	return _cache["body"]


const NECK_HIDDEN := 1.93      # (the head's neck mesh stands outside her skin above ~1.93: pegasus_knight_head.gd)
const SHOULDER_HIDDEN := [1.825, 1.855] # (...nor the bodice round the arm's root between these, behind z 0.05)
const TAIL_HIDDEN := -0.145    # (the tail in front of this is inside her gown)
const THIGH_HIDDEN := 1.05     # (her stockings above this never come out from under the skirt's top)
const SHIN_HIDDEN := [0.185, 0.55]  # (...nor from inside the greaves between these)


static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


# ================================================================ armour on the upper body: choker, gem, pauldrons, bracers

static func _armour_mesh() -> ArrayMesh:
	if _cache.has("armour"):
		return _cache["armour"]
	var b := K.Bag.new()
	b.use(F.rule())
	# (no choker any more: Ted, Dec 10, "still have the grey rectangle across their necks". In the Wardrobe's light the
	# thin gold band read as a dull grey bar across her neck; the neck is one piece of skin down to her chest now, its
	# join hidden by matched shading in the head (pegasus_knight_head.gd _neck_mesh). _choker() is kept, unused.)
	_breast_gem(b)
	_belt(b)
	for side: float in [-1.0, 1.0]:
		_pauldron(b, side)
		_shoulder_wing(b, side)
		_bracer(b, side)
		_armlet(b, side)
	_cache["armour"] = b.commit()
	return _cache["armour"]


# Her choker (unused since Dec 10): a slim gold band round her neck where the head meets the body, a gold star
# hanging from it at her throat with a teal gem at its heart.
const CHOKER_Y := 1.921


static func _neck_at(y: float) -> Vector3:
	var r := maxf(K.curve(H.NECK, y), F.neck_skin_r(y))
	return Vector3(r, F.neck_zc(y), r * 1.05)


static func _choker(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	var rings := []
	for e in [[-0.0105, 0.0004], [-0.0088, 0.003], [0.0088, 0.003], [0.0105, 0.0004]]:
		var y := CHOKER_Y + float(e[0])
		var n := _neck_at(y)
		var ring := []
		for j in 33:
			var a := TAU * j / 32.0
			ring.append(Vector3(sin(a) * (n.x + float(e[1])), y, n.y + cos(a) * (n.z + float(e[1]))))
		rings.append(ring)
	b.tube(rings, false)
	# the star: hanging just under the band, on her throat
	var nf := _neck_at(CHOKER_Y - 0.02)
	var c := Vector3(0.0, CHOKER_Y - 0.023, nf.y + nf.z + 0.0045)
	var fwd := Vector3(0, -0.18, 1).normalized()
	_star(b, c, fwd, Vector3.UP, 0.016, 4, 0.34, 0.3)
	_gem_at(b, c + fwd * 0.0042, fwd, Vector3.RIGHT, 0.0042, 0.0042, 0.0032)
	# (its loop to the band)
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	b.round_tube([c + Vector3(0, 0.014, -0.001), c + Vector3(0, 0.02, -0.0015)], Vector3(0, 0, 1), 6,
			func(_t: float) -> float: return 0.0022, true)


# Under her bust, at the middle of her bodice: a teal gem in a gold four-pointed star.
const BREAST_GEM_Y := 1.535


static func _breast_gem(b) -> void:
	var c := F.torso_front(BREAST_GEM_Y, 0.0, 0.0035, 1.0)
	var n := F.torso_normal(BREAST_GEM_Y, PI * 0.5, 1.0)
	_star(b, c, n, Vector3.UP, 0.034, 4, 0.3, 0.12)
	_bezel(b, c + n * 0.004, n, Vector3.RIGHT, 0.0092, 0.0118)
	_gem_at(b, c + n * 0.0045, n, Vector3.RIGHT, 0.0092, 0.0118, 0.0085)


# The belt: a band of gold at her natural waist, over the top of the skirt (its fitted top eased a few millimetres out).
const BELT_Y := F.WAIST_Y - 0.012


static func _belt(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_BELT), P_GOLD)
	var belt := []
	var segs := 48
	for yg in [[-0.017, 0.012], [-0.014, 0.0175], [0.012, 0.0175], [0.015, 0.012]]:
		belt.append(F.torso_ring(BELT_Y + float(yg[0]), segs, float(yg[1]), 1.0))
	b.tube(belt, false)


# ---------------------------------------------------------------- the pauldrons: pearl, three lames, scalloped and gold-edged

# [x from, x to, off the arm at its top edge, at its lower edge, how far round from the top it reaches at its top and at
# its lower edge (radians), cap?]
const PAULDRON := [
	[0.19, 0.31, 0.007, 0.047, 1.12, 1.9, true],
	[0.29, 0.366, 0.02, 0.047, 1.85, 1.85, false],
	[0.345, 0.418, 0.019, 0.041, 1.75, 1.75, false],
]
const CAP_KNEE := 0.4
const SCALLOP := 0.011     # how far the lower edge's lobes reach past its hollows


static func _paul_d(r: Array, u: float, v: float) -> float:
	var along := u
	if r[6]:
		along = 0.78 * minf(u / CAP_KNEE, 1.0) + 0.22 * maxf(u - CAP_KNEE, 0.0) / (1.0 - CAP_KNEE)
	return lerpf(float(r[2]), float(r[3]), along) * (1.0 - 0.3 * v * v)


# Its lower edge scalloped in rounded lobes across it.
static func _paul_x(r: Array, u: float, v: float) -> float:
	var tips := pow(absf(cos(v * PI * 1.25)), 0.7)
	return lerpf(float(r[0]), float(r[1]) + SCALLOP * tips, u)


static func _paul_pt(side: float, r: Array, u: float, v: float, lift := 0.0) -> Vector3:
	var reach := lerpf(float(r[4]), float(r[5]), u)
	return F.arm_point(side, _paul_x(r, u, v), v * reach, _paul_d(r, u, v) + lift)


static func _pauldron(b, side: float) -> void:
	var cx := Vector3(0.28 * side, F.ARM_Y, 0.0)
	for r: Array in PAULDRON:
		var cap: bool = r[6]
		b.group()
		b.paint(Color(1, 1, 1, A_PAUL), P_PLATE)
		var nu := 7 if cap else 5
		var nv := 12
		var rows := []
		var uvs := []
		for i in nu + 1:
			var u := float(i) / nu
			var row := []
			var uvr := []
			for j in nv + 1:
				var v := -1.0 + 2.0 * j / nv
				row.append(_paul_pt(side, r, u, v))
				uvr.append(Vector2(v, u))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return p - cx, false, uvs)
		# a gold roll along its scalloped lower edge and down its sides
		b.group()
		b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
		var u0 := 0.25 if cap else 0.1
		var path := []
		for j in 7:
			path.append(_paul_pt(side, r, lerpf(u0, 1.0, float(j) / 6.0), -1.0))
		for j in range(1, 21):
			path.append(_paul_pt(side, r, 1.0, -1.0 + 2.0 * j / 20.0))
		for j in range(1, 7):
			path.append(_paul_pt(side, r, lerpf(1.0, u0, float(j) / 6.0), 1.0))
		var clean := [path[0]]
		for p: Vector3 in path:
			if p.distance_to(clean[clean.size() - 1]) > 0.0075:
				clean.append(p)
		b.round_tube(clean, Vector3(0, 1, 0), 4, func(_t: float) -> float: return 0.0032, true)


# A little white wing on each pauldron: five feathers fanned from the top of its cap, sweeping up and back (a wing's
# shape seen from the side: the front feather the longest). Built for the arm at rest (out to her side); "up" there is
# "out and a little up" with her arms down at her sides, so they stand out from her shoulders like the picture's.
static func _shoulder_wing(b, side: float) -> void:
	var r: Array = PAULDRON[0]
	for i in 5:
		var f := float(i) / 4.0
		var root := _paul_pt(side, r, lerpf(0.42, 0.62, f), lerpf(0.05, -0.55, f), 0.002)
		var dir := (Vector3(0, 1, 0) * lerpf(0.9, 0.55, f) + Vector3(0, 0, -1) * lerpf(0.35, 0.9, f)
				+ Vector3(side, 0, 0) * 0.28).normalized()
		var len := lerpf(0.115, 0.07, f)
		_feather(b, root, dir, Vector3(side, 0.15, 0.25), len, lerpf(0.017, 0.013, f), 0.16)


# A smaller wing at each ankle, on the outside, over the fetlock: three feathers sweeping back and up.
static func _ankle_wing(b, side: float) -> void:
	for i in 3:
		var f := float(i) / 2.0
		var root := F.leg_point(side, 0.2 - 0.025 * f, PI * 0.5 + 0.35 * f, 0.03)
		var dir := (Vector3(side * 0.35, 0, 0) + Vector3(0, 1, 0) * lerpf(0.6, 0.25, f) + Vector3(0, 0, -1) * lerpf(0.75, 0.95, f)).normalized()
		_feather(b, root, dir, Vector3(side, 0.2, 0.1), lerpf(0.075, 0.05, f), lerpf(0.013, 0.01, f), 0.18)


# ---------------------------------------------------------------- bracers and armlets

# A bracer's profile along the forearm: [x, off the arm]: a rolled lip at the elbow end, slimming and swelling to a
# flared cuff over the wrist, rolled back in at its end.
const BRACER := [[0.735, 0.002], [0.738, 0.009], [0.744, 0.012], [0.751, 0.011], [0.79, 0.0105], [0.86, 0.011], [0.915, 0.0125],
		[0.946, 0.0165], [0.958, 0.022], [0.966, 0.023], [0.971, 0.017], [0.972, 0.006]]


static func _bracer(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_BRACER), P_PLATE)
	var rings := []
	var n := 16
	for e: Array in BRACER:
		var ring := []
		for j in n:
			ring.append(F.arm_point(side, float(e[0]), TAU * j / n, float(e[1])))
		rings.append(ring)
	var b0: int = b.v.size()
	b.tube(rings, false)
	for i in rings.size():
		for j in n:
			b.uv[b0 + i * n + j] = Vector2(float(j) / n, (float(BRACER[i][0]) - 0.735) / (0.972 - 0.735))
	# a gold star on its back (the top of the forearm at rest: the outside as her arm hangs)
	var x := 0.85
	var c := F.arm_point(side, x, 0.0, 0.0118)
	var nn := (c - F.arm_center(side, x)).normalized()
	_star(b, c, nn, Vector3(side, 0, 0), 0.022, 4, 0.32, 0.14)


static func _armlet(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	var rings := []
	for e in [[0.448, 0.0008], [0.4505, 0.0036], [0.4665, 0.0036], [0.469, 0.0008]]:
		var ring := []
		for j in 22:
			ring.append(F.arm_point(side, float(e[0]), TAU * j / 22.0, float(e[1])))
		rings.append(ring)
	b.tube(rings, false)


# ================================================================ the skirt: long, iridescent, slit high up the front

# The bell below the hips: [y, half width, half depth], flowing to the floor. Above it the skirt is fitted: her own
# waist and hips, eased out. In front it is open from SLIT's top down (its half-angle by height, round from her front).
const BELL := [[0.0, 0.44, 0.39], [0.12, 0.43, 0.38], [0.3, 0.405, 0.355], [0.6, 0.36, 0.31], [0.9, 0.318, 0.272],
		[1.05, 0.297, 0.25], [1.15, 0.285, 0.232], [1.25, 0.262, 0.205]]
const SKIRT_TOP := 1.405
const SKIRT_EASE := [[1.12, 0.032], [1.25, 0.017], [1.35, 0.009], [1.42, 0.007]]
const FLUTES := 12.0
const SLIT := [[0.0, 0.66], [0.3, 0.55], [0.6, 0.41], [0.85, 0.24], [1.0, 0.09], [1.07, 0.0]]


# The slit's half-angle at height y (straight lines between the rows: the shader's slit() is the same).
static func _slit(y: float) -> float:
	if y >= SLIT[SLIT.size() - 1][0]:
		return 0.0
	for i in SLIT.size() - 1:
		if y <= float(SLIT[i + 1][0]):
			var t := (y - float(SLIT[i][0])) / (float(SLIT[i + 1][0]) - float(SLIT[i][0]))
			return lerpf(float(SLIT[i][1]), float(SLIT[i + 1][1]), clampf(t, 0.0, 1.0))
	return 0.0


static func _flute(y: float, th: float) -> float:
	var k := smoothstep(1.12, 0.25, y) * (1.0 + 0.7 * smoothstep(0.45, 0.05, y))
	return 0.011 * k * (0.5 + 0.5 * cos(th * FLUTES + 0.5 * sin(th * 3.0)))


# The hem's height round her (a = atan2(x, z) of the cloth there): it flows, lifting and dipping in soft waves, its
# edges at the slit lifting most (the shader's hem() is the same).
const HEM_Y := 0.03
static func _hem(a: float) -> float:
	var w := 0.5 + 0.5 * sin(a * 5.0 + 0.6)
	var edge := smoothstep(1.2, 0.66, absf(a))
	return HEM_Y + 0.045 * w * w + 0.05 * edge


# The skirt's surface at height y, `th` round from her front toward her left.
static func _skirt_pt(y: float, th: float, flutes := true) -> Vector3:
	var hw := K.curve(F._col(BELL, 1), y)
	var hd := K.curve(F._col(BELL, 2), y)
	var bell := Vector3(sin(th) * hw, y, cos(th) * hd - 0.02 - 0.03 * pow(maxf(1.0 - y / 1.25, 0.0), 2.0))
	var k := smoothstep(1.2, 1.0, y)
	var p := bell
	if k < 1.0:
		var yf := maxf(y, F.HIP_Y)
		var fit := F.torso_th(yf, th, K.curve(SKIRT_EASE, yf), 1.0)
		fit.y = y
		p = fit.lerp(bell, k)
	if not flutes:
		return p
	var out := Vector3(p.x, 0.0, p.z).normalized()
	return p + out * _flute(y, th)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	var m := 54
	var ys := []
	for i in 7:
		ys.append(lerpf(SKIRT_TOP, 1.15, float(i) / 6.0))
	var n_low := 24
	var fs := []
	for i in range(1, n_low + 1):
		var f := pow(float(i) / n_low, 0.92)
		ys.append(lerpf(1.15, HEM_Y, f))
		fs.append(f)
	# (each column's own hem height: the hem flows in waves)
	var s_hem := _slit(HEM_Y)
	var hems := []
	for j in m + 1:
		var th := lerpf(s_hem, TAU - s_hem, float(j) / m)
		var p := _skirt_pt(HEM_Y, th)
		hems.append(_hem(atan2(p.x, p.z)))
	var rows := []
	var uvs := []
	var cols := []
	for i in ys.size():
		var y0: float = ys[i]
		var s := _slit(y0)
		var row := []
		var uvr := []
		var cr := []
		for j in m + 1:
			var th := lerpf(s, TAU - s, float(j) / m)
			var y := y0
			if i >= 7:
				y = lerpf(1.15, float(hems[j]), float(fs[i - 7]))
			row.append(_skirt_pt(y, th))
			uvr.append(Vector2(float(j) / m, y))
			cr.append(minf(_flute(maxf(y, HEM_Y), th) / 0.0187, 1.0))
		rows.append(row)
		uvs.append(uvr)
		cols.append(cr)
	# the hem turns under a little, so its edge is round, not a cut
	for e in [[0.008, 0.985], [0.014, 0.95]]:
		var row := []
		var uvr := []
		var cr := []
		for j in m + 1:
			var th := lerpf(s_hem, TAU - s_hem, float(j) / m)
			var hy: float = hems[j]
			var p := _skirt_pt(hy, th)
			row.append(Vector3(p.x * float(e[1]), hy - float(e[0]), (p.z + 0.02) * float(e[1]) - 0.02))
			uvr.append(Vector2(float(j) / m, hy - float(e[0])))
			cr.append(0.0)
		rows.append(row)
		uvs.append(uvr)
		cols.append(cr)
	b.paint(Color(1, 1, 1, 1), P_SKIRT)
	var base := b.v.size()
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.02), false, uvs)
	for i in rows.size():
		for j in m + 1:
			b.col[base + i * (m + 1) + j] = Color(1, 1, 1, float(cols[i][j]))
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# ================================================================ over the skirt's top: stomacher, tassets, chain, tail cuff

static func _hips_mesh() -> ArrayMesh:
	if _cache.has("hips"):
		return _cache["hips"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	_stomacher(b)
	for side: float in [-1.0, 1.0]:
		_tasset(b, side)
	_chain(b)
	_cache["hips"] = b.commit()
	return _cache["hips"]


# A point `off` out from the skirt at height y, x across her front (found by angle round the skirt).
static func _on_skirt(y: float, x: float, off: float) -> Vector3:
	var lo := -PI * 0.5
	var hi := PI * 0.5
	for k in 18:
		var mid := (lo + hi) * 0.5
		if _skirt_pt(y, mid, false).x < x:
			lo = mid
		else:
			hi = mid
	var th := (lo + hi) * 0.5
	var p := _skirt_pt(y, th, false)
	return p + Vector3(p.x, 0.0, p.z + 0.02).normalized() * off


# The stomacher: a pointed pearl plate from under the belt down over the skirt's top, its point a teal gem in gold.
const STOM_TOP := BELT_Y - 0.012
const STOM_TIP := 1.255


static func _stomacher(b) -> void:
	var rows := []
	var uvs := []
	var nu := 9
	for i in nu + 1:
		var u := float(i) / nu
		var y := lerpf(STOM_TOP, STOM_TIP, u)
		var w := 0.118 * pow(1.0 - u, 0.85) + 0.003
		var row := []
		var uvr := []
		for j in 11:
			var v := -1.0 + 2.0 * j / 10.0
			row.append(_on_skirt(y, w * v, 0.0075 + 0.003 * (1.0 - v * v)))
			uvr.append(Vector2(v, u))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color(1, 1, 1, A_STOM), P_PLATE)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x * 0.4, 0.0, 1.0), false, uvs)
	# its gold roll down both sides to the point
	var path := []
	for i in nu + 1:
		path.append(rows[i][0])
	for i in range(nu - 1, -1, -1):
		path.append(rows[i][10])
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	b.round_tube(path, Vector3(0, 0, 1), 5, func(_t: float) -> float: return 0.003, true)
	# the gem at its point
	var c := _on_skirt(STOM_TIP + 0.028, 0.0, 0.012)
	var n := Vector3(0, -0.1, 1).normalized()
	_star(b, c - n * 0.001, n, Vector3.UP, 0.026, 4, 0.3, 0.1)
	_bezel(b, c + n * 0.002, n, Vector3.RIGHT, 0.0075, 0.0105)
	_gem_at(b, c + n * 0.0025, n, Vector3.RIGHT, 0.0075, 0.0105, 0.0075)


# A tasset over each hip: a rounded pearl plate from under the belt, its lower edge in three lobes, gold-edged (the
# shader puts a gold star with a teal heart on it).
static func _tasset(b, side: float) -> void:
	var th0 := 0.62
	var th1 := 1.42
	var rows := []
	var uvs := []
	var nu := 8
	var nv := 12
	for i in nu + 1:
		var u := float(i) / nu
		var row := []
		var uvr := []
		for j in nv + 1:
			var v := -1.0 + 2.0 * j / nv
			var lobes := pow(absf(cos(v * PI * 1.5)), 0.6)
			var y := lerpf(STOM_TOP + 0.004, 1.2 - 0.022 * lobes, u)
			var th := side * lerpf(th0, th1, (v + 1.0) * 0.5)
			var p := _skirt_pt(y, th, false)
			var out := Vector3(p.x, 0.0, p.z + 0.02).normalized()
			row.append(p + out * (0.0115 + 0.006 * sin(PI * u) * (1.0 - 0.6 * v * v)))
			uvr.append(Vector2(v * side, u))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color(1, 1, 1, A_TASSET), P_PLATE)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.02), false, uvs)
	# the gold roll round its sides and lobed lower edge
	var path := []
	for i in nu + 1:
		path.append(rows[i][0])
	for j in range(1, nv + 1):
		path.append(rows[nu][j])
	for i in range(nu - 1, -1, -1):
		path.append(rows[i][nv])
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	b.round_tube(path, Vector3(0, 1, 0), 5, func(_t: float) -> float: return 0.0029, true)


# A gold chain swagged across her front between the tassets, below the stomacher's point.
static func _chain(b) -> void:
	var pts := []
	var n := 44
	for i in n + 1:
		var t := float(i) / n
		var x := lerpf(-0.18, 0.18, t)
		var y := 1.3 - 0.085 * sin(PI * t)
		pts.append(_on_skirt(y, x, 0.018 + 0.006 * sin(PI * t)))
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	b.round_tube(pts, Vector3(0, 0, 1), 4, func(t: float) -> float: return 0.0028 * (0.7 + 0.3 * absf(sin(t * PI * 14.0))), true)


# ================================================================ legs: stockings, knee cops, greaves, fetlocks, hooves

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_STOCK)
		F.leg_tube(b, side, F.LEG_TOP, 0.13, 0.0, 12, true)
		_garter(b, side)
		_knee_cop(b, side)
		_greave(b, side)
		_tuft(b, side)
		_ankle_wing(b, side)
		b.use(_hoof_rule)
		_hoof(b, side)
		b.use(F.rule())
	# (Dec 14: her stockings' tops under the skirt and their shins inside the closed greaves are never seen in any pose:
	# not drawn. trim_hidden.gd)
	_cache["legs"] = TH.cull(b.commit(), func(_c: Vector3, part: float, cs: Array) -> bool:
		return part == P_STOCK and (cs.all(func(p: Vector3) -> bool: return p.y > THIGH_HIDDEN)
				or cs.all(func(p: Vector3) -> bool: return p.y > SHIN_HIDDEN[0] and p.y < SHIN_HIDDEN[1])))
	return _cache["legs"]


# The stockings' tops: a gold band round each thigh (the shader paints a lace scallop under it and skin above).
const GARTER_Y := 0.965


static func _garter(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	var rows := []
	for e in [[GARTER_Y - 0.009, 0.0006], [GARTER_Y - 0.007, 0.0034], [GARTER_Y + 0.007, 0.0034], [GARTER_Y + 0.009, 0.0006]]:
		var row := []
		for j in 22:
			row.append(F.leg_point(side, float(e[0]), TAU * j / 22.0, float(e[1])))
		rows.append(row)
	b.tube(rows, false)


# The knee cop: a domed pearl plate over the knee, gold-rimmed, a gold horseshoe standing on its point (opening up, for
# luck); a lame below it over the top of the greave.
static func _knee_cop(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_KNEE), P_PLATE)
	var rows := []
	var uvs := []
	for i in 10:
		var t := float(i) / 9.0
		var y := lerpf(0.712, 0.55, t)
		var row := []
		var uvr := []
		for j in 11:
			var s := float(j) / 10.0
			var a := lerpf(-1.45, 1.45, s)
			var e := maxf(absf(t * 2.0 - 1.0) * 0.9, absf(s * 2.0 - 1.0))
			# (its top rises to a point over the kneecap)
			var top_pt := 0.018 * (1.0 - absf(s * 2.0 - 1.0)) * (1.0 - t)
			row.append(F.leg_point(side, y + top_pt, a, 0.021 + 0.012 * (1.0 - e * e)))
			uvr.append(Vector2(s * 2.0 - 1.0, 0.15 + 0.85 * pow(e, 3.5)))
		rows.append(row)
		uvs.append(uvr)
	var c := F.leg_center(side, 0.63) - Vector3(0, 0, 0.03)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, false, uvs)
	# the horseshoe
	var pts := []
	for k in 19:
		var tt := float(k) / 18.0
		var an := lerpf(-0.4, PI + 0.4, tt)
		var y := 0.632 - sin(an) * 0.022
		var a := cos(an) * 0.32
		pts.append(F.leg_point(side, y, a, 0.0335 * (1.0 - 0.2 * pow(a / 0.5, 2.0)) + 0.0018))
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	b.sweep(pts, Vector3(0, 0, 1), 6, func(_i: int, j: int) -> Vector2:
		var an := TAU * j / 6.0
		return Vector2(cos(an) * 0.0045, sin(an) * 0.0024), true)
	# the lame below
	b.group()
	b.paint(Color(1, 1, 1, A_LAME), P_PLATE)
	var lrows := []
	var luvs := []
	for i in 5:
		var t := float(i) / 4.0
		var y := lerpf(0.566, 0.53, t)
		var row := []
		var uvr := []
		for j in 11:
			var s := float(j) / 10.0
			var a := lerpf(-1.25, 1.25, s)
			row.append(F.leg_point(side, y, a, 0.0185 + 0.002 * sin(PI * t) - 0.003 * pow(absf(s * 2.0 - 1.0), 6.0)))
			uvr.append(Vector2(s * 2.0 - 1.0, maxf(absf(t * 2.0 - 1.0), pow(absf(s * 2.0 - 1.0), 3.0))))
		lrows.append(row)
		luvs.append(uvr)
	var lc := F.leg_center(side, 0.55)
	b.grid(lrows, func(p: Vector3) -> Vector3: return Vector3(p.x - lc.x, 0.0, p.z - lc.z), false, luvs)


# The greave: closed round the calf, a soft keel down the shin, flared over the ankle (into the fetlock's hair).
static func _greave_d(y: float, a: float) -> float:
	var keel := 0.005 * exp(-pow(wrapf(a, -PI, PI) / 0.3, 2.0))
	return 0.0115 + 0.0028 * exp(-pow((y - 0.2) / 0.05, 2.0)) + keel + 0.004 * smoothstep(0.17, 0.12, y)


static func _greave(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_GREAVE), P_PLATE)
	var rows := []
	var ys: Array = F.leg_ys(0.6, 0.15)
	for y: float in ys:
		var row := []
		for j in 14:
			var a := TAU * j / 14.0
			row.append(F.leg_point(side, y, a, _greave_d(y, a)))
		rows.append(row)
	var b0: int = b.v.size()
	b.tube(rows, false)
	for i in rows.size():
		for j in 14:
			b.uv[b0 + i * 14 + j] = Vector2(float(j) / 14.0, (0.6 - float(ys[i])) / 0.45)
	# a gold ridge down the shin
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	var ridge := []
	for k in 14:
		var y := lerpf(0.575, 0.2, k / 13.0)
		ridge.append(F.leg_point(side, y, 0.0, _greave_d(y, 0.0) + 0.0008))
	b.round_tube(ridge, Vector3(side, 0, 0), 6, func(t: float) -> float: return 0.0028 * (1.0 - 0.35 * t))
	# a gold band round its top
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	var brows := []
	for e in [[0.574, -0.002], [0.579, 0.0022], [0.594, 0.0022], [0.599, -0.002]]:
		var row := []
		for j in 14:
			var a := TAU * j / 14.0
			row.append(F.leg_point(side, float(e[0]), a, _greave_d(float(e[0]), a) + float(e[1])))
		brows.append(row)
	var bc := F.leg_center(side, 0.587)
	b.grid(brows, func(p: Vector3) -> Vector3: return Vector3(p.x - bc.x, 0.0, p.z - bc.z), true)


# White horsehair over the ankle, like a heavy horse's feathering: thick, fluffy fur flaring out from round the foot of
# the greave and down over the top of the hoof, longest behind. Three layers, each fuller and shorter than the last,
# each bulging out as it falls and curling in a touch at its hem, the hem in soft pointed tufts (the shader shades the
# tufts' clumps across it).
static func _tuft(b, side: float) -> void:
	for layer in 3:
		b.group()
		b.paint(Color(float(layer) * 0.33, 1.0 if side > 0.0 else 0.0, 1, 1.0 - 0.3 * layer), P_FUR)
		var segs := 24
		var rows := []
		var uvs := []
		var nr := 5
		var ph0 := side * 0.7 + layer * 1.9
		for i in nr + 1:
			var t := float(i) / nr
			var row := []
			var uvr := []
			for j in segs + 1:
				var a := TAU * j / segs
				var behind := 0.5 - 0.5 * cos(a)       # 0 in front .. 1 behind
				var tufts := pow(0.5 + 0.5 * cos(a * 6.0 + ph0), 1.4)
				var hem := 0.07 - 0.022 * behind - 0.03 * tufts + 0.016 * layer
				var y := lerpf(0.25 - 0.04 * layer, hem, t)
				# (bulging out as it falls, the hem turning in a little)
				var bulge := sin(PI * minf(t * 1.1, 1.0)) * 0.02 + 0.008 * tufts * t
				var d := 0.016 + 0.008 * layer + (0.044 + 0.018 * behind + 0.01 * layer) * pow(t, 0.9) + bulge
				d -= 0.012 * smoothstep(0.75, 1.0, t)
				row.append(F.leg_point(side, maxf(y, 0.12), a, d) + Vector3(0.0, y - maxf(y, 0.12), 0.0))
				uvr.append(Vector2(float(j) / segs, t))
			rows.append(row)
			uvs.append(uvr)
		var c := F.leg_center(side, 0.16)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - c.x, 0.0, p.z - c.z), false, uvs)


# The hooves: rigid on the foot (the toes' share given to the foot, so the hoof never creases), the ankle blended as
# the greave is.
static func _hoof_rule(p: Vector3) -> Dictionary:
	var w := F.body_weights(p)
	var out := {}
	for k in w:
		var key := str(k).replace("toes.", "foot.")
		out[key] = float(out.get(key, 0.0)) + float(w[k])
	return out


# A small gold hoof under the fur: round in plan, a little longer than wide, its wall sloping in to a domed top under
# the fetlock's hair, a flat sole. Sections across it heel to toe, each a D: flat below, rounded over the top.
const HOOF_H := [[-0.126, 0.04], [-0.11, 0.07], [-0.085, 0.086], [-0.05, 0.09], [-0.015, 0.084], [0.01, 0.072], [0.028, 0.05]]
const HOOF_W := 0.05
const HOOF_Z0 := -0.128
const HOOF_Z1 := 0.03


static func _hoof_w(z: float) -> float:
	# (round in plan: an ellipse heel to toe, a little fuller toward the toe)
	var m := (HOOF_Z0 + HOOF_Z1) * 0.5 + 0.008
	var hl := (HOOF_Z1 - HOOF_Z0) * 0.5
	var e := clampf((z - m) / hl, -1.0, 1.0)
	return maxf(HOOF_W * sqrt(maxf(1.0 - e * e, 0.0)), 0.0015)


static func _hoof(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_HOOF)
	var x0 := F.HIP_X * side
	var rings := []
	var zs := []
	var n := 12
	for i in n + 1:
		var t := float(i) / n
		zs.append(lerpf(HOOF_Z0, HOOF_Z1, 0.5 - 0.5 * cos(PI * t)))
	var secn := 12
	for z: float in zs:
		var w := _hoof_w(z)
		var h := K.curve(HOOF_H, clampf(z, -0.126, 0.028)) * (0.4 + 0.6 * sqrt(clampf(w / HOOF_W, 0.0, 1.0)))
		var ring := []
		for j in secn:
			var a := TAU * j / secn
			var ca := cos(a)
			var sa := sin(a)
			var y := 0.003 + (h - 0.003) * pow(maxf(sa, 0.0), 0.6)
			var x := w * signf(ca) * pow(absf(ca), 0.8) * (1.0 + 0.1 * (1.0 - clampf(y / maxf(h, 0.01), 0.0, 1.0)))
			ring.append(Vector3(x0 + x, y, z))
		rings.append(ring)
	b.tube(rings, true)


# ================================================================ her tail: long lilac horsehair (sways: H.ManeSway)

const TAIL_LOCKS := 9
const TAIL_STEPS := 38


# The tail's centre line, finely sampled, and the length along it.
static func _tail_line() -> Array:
	if _cache.has("tail_line"):
		return _cache["tail_line"]
	var path := K.spline(H.TAIL_GUIDE, TAIL_STEPS)
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	_cache["tail_line"] = [path, acc]
	return _cache["tail_line"]


# Where along the tail (0 root .. 1 end) a point lies: its nearest point on the centre line.
static func _tail_t(p: Vector3) -> float:
	var tl := _tail_line()
	var path: Array = tl[0]
	var acc: Array = tl[1]
	var best := INF
	var bt := 0.0
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var ab: Vector3 = (path[i + 1] as Vector3) - a
		var h := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		var d := p.distance_to(a + ab * h)
		if d < best:
			best = d
			bt = lerpf(float(acc[i]), float(acc[i + 1]), h)
	return bt / float(acc[acc.size() - 1])


# Where the tail comes out of her gown: the first point of its centre line on the skirt's back surface, and the
# cloth's outward normal there (the gown flares below, so out and a little up). The cuff sits on it, square to the
# cloth and just into it (CUFF_IN), so the tail grows out of the gown wherever the gown really is.
const CUFF_IN := 0.004
const CUFF_LEN := 0.024
static func _tail_root() -> Array:
	if _cache.has("tail_root"):
		return _cache["tail_root"]
	var path: Array = _tail_line()[0]
	var s: Vector3 = path[0]
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var c: Vector3 = path[i + 1]
		var da := a.z - _skirt_pt(a.y, PI, false).z
		var dc := c.z - _skirt_pt(c.y, PI, false).z
		if da >= 0.0 and dc < 0.0:
			s = a.lerp(c, da / (da - dc))
			break
	var up := _skirt_pt(s.y + 0.01, PI, false)
	var dn := _skirt_pt(s.y - 0.01, PI, false)
	var n := Vector3(1, 0, 0).cross(up - dn).normalized()
	if n.z > 0.0:
		n = -n
	_cache["tail_root"] = [s, n]
	return _cache["tail_root"]


# The tail's skin weights: the hips over the root and the cuff (so they stay on the gown, which rides the hips there),
# then the four helper bones' stand-ins along it, each blended across its pivot (H.ManeSway.BONES; the first pivot is
# at the cuff's outer end).
static func _tail_joints() -> Array:
	if _cache.has("tail_joints"):
		return _cache["tail_joints"]
	var r := _tail_root()
	var j := [_tail_t((r[0] as Vector3) + (r[1] as Vector3) * (CUFF_LEN - CUFF_IN))]
	for k in range(1, 4):
		j.append(_tail_t(H.ManeSway.BONES[k][3]))
	_cache["tail_joints"] = j
	return j


static func _tail_w(p: Vector3) -> Dictionary:
	var t := _tail_t(p)
	var tj := _tail_joints()
	var names: Array = []
	for e in H.ManeSway.BONES:
		names.append(e[2])
	var w := {}
	var t0: float = tj[0]
	var root := 1.0 - smoothstep(t0, t0 + 0.025, t)
	if root > 0.0:
		w["hips"] = root
	for k in 4:
		var on := smoothstep(float(tj[k]) - 0.04, float(tj[k]) + 0.04, t) if k > 0 else smoothstep(t0, t0 + 0.025, t)
		var off := smoothstep(float(tj[k + 1]) - 0.04, float(tj[k + 1]) + 0.04, t) if k < 3 else 0.0
		var v := on - off
		if v > 0.001:
			w[names[k]] = v
	return w


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	b.use(_tail_w)
	var tl := _tail_line()
	var path: Array = tl[0]
	var np := path.size()
	var fr: Array = K.frames(path, Vector3(1, 0, 0))
	# the body of the tail: a soft core under the locks, thickest a third of the way down
	b.group()
	b.paint(Color(0.5, 0, 0, 1), P_TAIL)
	b.round_tube(path, Vector3(1, 0, 0), 6, func(t: float) -> float:
		return 0.03 * (0.7 + 0.5 * sin(PI * minf(t * 1.6, 1.0))) * (1.0 - 0.85 * smoothstep(0.55, 1.0, t)), true)
	# the locks: laid round the core, spreading as they fall, waving nearly in step, each its own length (the ends
	# drawn to points on a soft curve), the outer ones curling out a little at their ends
	for li in TAIL_LOCKS:
		var seed := K.hash1(li * 5.1 + 2.3)
		var ang := TAU * (float(li) + 0.37 * seed) / TAIL_LOCKS
		var end_t := 0.86 + 0.14 * (0.5 + 0.5 * cos(ang * 1.0 - 0.8)) - 0.04 * seed
		var pts := []
		var steps := 24
		for k in steps + 1:
			var t := float(k) / steps * end_t
			var f := t * (np - 1)
			var i := mini(int(f), np - 2)
			var s := f - i
			var c: Vector3 = (path[i] as Vector3).lerp(path[i + 1], s)
			var sd: Vector3 = fr[i][0]
			var up: Vector3 = fr[i][1]
			var spread := lerpf(0.018, 0.06, smoothstep(0.0, 0.45, t)) + 0.035 * smoothstep(0.55, 1.0, t)
			var wave := 0.026 * smoothstep(0.08, 0.4, t) * sin(t * 13.0 + seed * 1.5 + ang * 0.25)
			var off := sd * (cos(ang) * spread + wave) + up * sin(ang) * spread * 0.75
			pts.append(c + off)
		var lp := K.spline(pts, 20)
		var pc := lp.size()
		var wide := lerpf(0.05, 0.066, seed)
		var thick := lerpf(0.012, 0.016, 1.0 - seed)
		var outd := (fr[0][0] as Vector3) * cos(ang) + (fr[0][1] as Vector3) * sin(ang)
		b.group()
		b.paint(Color(seed, 0, 0, 1), P_TAIL)
		var b0: int = b.v.size()
		b.sweep(lp, outd, 6, func(i: int, j: int) -> Vector2:
			var t := float(i) / (pc - 1)
			var w := wide * (0.6 + 0.4 * smoothstep(0.0, 0.3, t)) * (1.0 - 0.94 * pow(smoothstep(0.6, 1.0, t), 1.2))
			var h := thick * (0.5 + 0.5 * smoothstep(0.0, 0.2, t)) * lerpf(1.0, 0.4, smoothstep(0.5, 1.0, t))
			var an := TAU * j / 6.0
			return Vector2(cos(an) * w * 0.5, sin(an) * h * 0.5 * (1.0 + 0.25 * cos(2.0 * an))), true)
		for k in range(b0, b0 + pc * 6):
			var ring := (k - b0) / 6
			b.uv[k] = Vector2(float((k - b0) % 6) / 6.0, float(ring) / (pc - 1) * end_t)
	# a gold cuff round its root where it comes out of the gown: square to the cloth, its inner rim just into it
	var rt := _tail_root()
	var tg: Vector3 = rt[1]
	var r0: Vector3 = (rt[0] as Vector3) + tg * (CUFF_LEN * 0.5 - CUFF_IN)
	var s1 := Vector3(1, 0, 0)
	var s2 := tg.cross(s1).normalized()
	var rings := []
	for e in [[-0.012, 0.022], [-0.01, 0.026], [0.01, 0.026], [0.012, 0.022]]:
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			ring.append(r0 + tg * float(e[0]) + (s1 * cos(a) + s2 * sin(a)) * float(e[1]))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	b.tube(rings, false)
	# (Dec 14, the triangle trim: the tail's root inside her gown, on the hips with it, is never seen in any pose: not
	# drawn. trim_hidden.gd)
	_cache["tail"] = TH.cull(b.commit(), func(_c: Vector3, part: float, cs: Array) -> bool:
		return part == P_TAIL and cs.all(func(p: Vector3) -> bool: return p.z > TAIL_HIDDEN))
	return _cache["tail"]


# ================================================================ her spear, across her back (rides her chest)

# (Dec 14, Ted: "Can the Pegasus Maiden have her spear look attached to her back, rather than free floating?": it hung
# 14 cm behind her, held by nothing. It lies nearer now (2.3 cm off the back of her hair) and hangs from a sling: _sling.)
const SPEAR_BUTT := Vector3(-0.2, 1.2, -0.24)
const SPEAR_TIP := Vector3(0.33, 2.52, -0.24)
const BLADE := 0.2         # the blade's length
const GUARD := 0.05        # the guard's place below the blade


static func _spear_mesh() -> ArrayMesh:
	if _cache.has("spear"):
		return _cache["spear"]
	var b := K.Bag.new()
	b.use(["chest"])
	var ax := (SPEAR_TIP - SPEAR_BUTT).normalized()
	var length := SPEAR_TIP.distance_to(SPEAR_BUTT)
	var s1 := Vector3(0, 0, 1)
	var s2 := ax.cross(s1).normalized()
	s1 = s2.cross(ax).normalized()
	var shaft_end := length - BLADE - GUARD
	# the shaft: pearl (the shader winds a gold ribbon round it)
	var rings := []
	var n := 10
	var nr := 1   # (straight: one length of tube; the shader winds the ribbon by UV. Dec 14, paying for the sling)
	for i in nr + 1:
		var t := float(i) / nr * shaft_end
		var ring := []
		for j in n:
			var a := TAU * j / n
			ring.append(SPEAR_BUTT + ax * t + (s1 * cos(a) + s2 * sin(a)) * 0.0095)
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SPEAR)
	var b0: int = b.v.size()
	b.tube(rings, false)
	for i in nr + 1:
		for j in n:
			b.uv[b0 + i * n + j] = Vector2(float(j) / n, float(i) / nr * shaft_end)
	# gold: the butt's cap, rings along the shaft, the socket and the guard's collar
	var lathe := func(t0: float, prof: Array) -> void:
		var rr := []
		for e: Array in prof:
			var ring := []
			for j in 10:
				var a := TAU * j / 10.0
				ring.append(SPEAR_BUTT + ax * (t0 + float(e[0])) + (s1 * cos(a) + s2 * sin(a)) * float(e[1]))
			rr.append(ring)
		b.group()
		b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
		b.tube(rr, true)
	lathe.call(-0.03, [[0.0, 0.002], [0.006, 0.009], [0.02, 0.0125], [0.034, 0.0115], [0.04, 0.0098]])
	for t0: float in [0.36, 0.78]:
		lathe.call(t0, [[0.0, 0.0098], [0.004, 0.0122], [0.014, 0.0122], [0.018, 0.0098]])
	lathe.call(shaft_end - 0.04, [[0.0, 0.0098], [0.006, 0.0128], [0.03, 0.0118], [0.045, 0.014], [0.05, 0.0105]])
	# the guard: two gold wings curving up from the collar either side, a teal gem in a star at its heart
	var gc := SPEAR_BUTT + ax * (shaft_end + 0.012)
	for sd: float in [-1.0, 1.0]:
		var pts := []
		for k in 9:
			var f := float(k) / 8.0
			pts.append(gc + s2 * sd * (0.012 + 0.05 * f) + ax * (0.004 + 0.034 * f * f) + s1 * 0.002 * sin(PI * f))
		b.group()
		b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
		b.sweep(pts, s1, 6, func(i: int, j: int) -> Vector2:
			var t := float(i) / 8.0
			var an := TAU * j / 6.0
			return Vector2(cos(an) * 0.007 * (1.0 - 0.75 * t), sin(an) * 0.0035 * (1.0 - 0.5 * t)), true)
	_star(b, gc + s1 * 0.012, s1, ax, 0.024, 4, 0.34, 0.18)
	_gem_at(b, gc + s1 * 0.0145, s1, s2, 0.0062, 0.0062, 0.0055)
	# the blade: a leaf of crystal, diamond in section, from the socket to its point
	var bb := SPEAR_BUTT + ax * (length - BLADE)
	var brows := []
	var buvs := []
	for i in 9:
		var u := float(i) / 8.0
		var w := 0.024 * sin(PI * minf(0.18 + u * 0.95, 1.0)) * (1.0 - 0.25 * u) + 0.002
		var th := 0.0055 * (1.0 - u * 0.8) + 0.0008
		var c := bb + ax * BLADE * u
		brows.append([c + s2 * w, c + s1 * th, c - s2 * w, c - s1 * th])
		buvs.append(u)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_SPEAR)
	var ids := []
	for i in brows.size():
		var row := []
		for j in 4:
			var v: float = [1.0, 0.0, -1.0, 0.0][j]
			row.append(b.add(brows[i][j], Vector2(v, float(buvs[i]))))
		ids.append(row)
	for i in brows.size() - 1:
		for j in 4:
			var j2 := (j + 1) % 4
			var mid: Vector3 = bb + ax * BLADE * float(buvs[i])
			var o: Vector3 = (b.v[ids[i][j]] + b.v[ids[i][j2]]) * 0.5 - mid
			b.group()
			b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
			b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)
	_sling(b)
	_cache["spear"] = b.commit()
	return _cache["spear"]


# Her spear's sling: a strap of leather from a band round the shaft just below its upper gold ring, forward through her
# hair (under it) to the top of her left shoulder, over it, and down across her chest (over the left of her bust, between
# it and the right, under the right) to her right hip, where it goes in under her belt. A gold buckle on it high on her
# chest, another on the band at the back of the shaft, facing whoever is behind her. On her the strap is skinned as the
# bodice under it (F.rule), so it moves with her; off her, from her shoulder to the spear, it eases onto her chest bone,
# as the spear. It reaches the band over the shaft's upper side and wraps round it.
# (Her wings are clear of it: their roots are 19 cm below where it leaves her shoulder, and it stays inside the gap between
# her neck and the wings' leading edges. Every figure below is a first guess, set by eye from renders.)
const SLING_AT := 0.74         # the band's place along the spear (metres from the butt): behind the top of her back
const SLING_X := 0.13          # where it goes over her left shoulder
const SLING_END := Vector2(-0.14, -0.006)   # its end on her right hip: x, and y from BELT_Y (under the belt)
const SLING_W := 0.028         # its width
const SLING_T := 0.0032        # its thickness
const SLING_OFF := 0.0045      # its middle, off her bodice


static func _sling(b) -> void:
	# on her: from her belt up across her chest to the top of her left shoulder, then over to its back
	var pts := []
	var nrm := []
	var y0 := BELT_Y + SLING_END.y
	var y1 := 1.875
	var n := 20
	for i in n + 1:
		var f := float(i) / n
		var y := lerpf(y0, y1, f)
		var x := lerpf(SLING_END.x, SLING_X, f)
		pts.append(F.torso_front(y, x, SLING_OFF, 1.0))
		nrm.append(F.torso_normal(y, F.front_a(y, x), 1.0))
	# over the top: the front and back of her shoulder at SLING_X meet a little below the torso's top there
	var top := _shoulder_top(SLING_X)
	var front_hi: Vector3 = pts[pts.size() - 1]
	var tp := Vector3(SLING_X, top.y + SLING_OFF, top.z)
	for k in [0.35, 0.7]:
		var q := front_hi.lerp(tp, k)
		var yq := lerpf(y1, top.y, k)
		var a := F.front_a(minf(yq, top.y - 0.002), SLING_X)
		var on := F.torso_out(minf(yq, top.y - 0.002), a, SLING_OFF, 1.0)
		pts.append(Vector3(SLING_X, maxf(on.y, q.y), on.z))
		nrm.append(F.torso_normal(minf(yq, top.y - 0.002), a, 1.0).lerp(Vector3.UP, k).normalized())
	pts.append(tp)
	nrm.append(Vector3.UP)
	# off her: straight back from the top of her shoulder to the band on the shaft, the strap's face turning to the band
	var ax := (SPEAR_TIP - SPEAR_BUTT).normalized()
	var band_c := SPEAR_BUTT + ax * SLING_AT
	var band_r := 0.0095 + SLING_T * 0.5 + 0.0004
	var pu := (Vector3.UP - ax * ax.y).normalized()          # the shaft's upper side
	var into := band_c + pu * band_r                          # where it reaches the band
	var off := []
	var off_n := []
	var m := 8
	for i in range(1, m + 1):
		var f := float(i) / m
		var p := tp.lerp(into, f)
		p.y += 0.012 * sin(PI * f) * (1.0 - f)                # (a little lift where it leaves her shoulder)
		off.append(p)
		off_n.append(Vector3.UP.lerp(pu, smoothstep(0.3, 1.0, f)).normalized())
	b.group()
	b.use(F.rule())
	b.paint(Color(1, 1, 1, 1), P_STRAP)
	_strap(b, pts, nrm, 0.0)
	var len_on := 0.0
	for i in pts.size() - 1:
		len_on += (pts[i + 1] as Vector3).distance_to(pts[i])
	b.group()
	var w0: Dictionary = F.body_weights(tp)
	b.use(func(p: Vector3) -> Dictionary:
		var t := clampf(p.distance_to(tp) / 0.05, 0.0, 1.0)
		var w := {"chest": t}
		for k in w0:
			w[k] = w.get(k, 0.0) + float(w0[k]) * (1.0 - t)
		return w)
	_strap(b, [tp] + off, [Vector3.UP] + off_n, len_on)
	# the band round the shaft
	b.use(["chest"])
	var s1 := Vector3(0, 0, 1)
	var s2 := ax.cross(s1).normalized()
	s1 = s2.cross(ax).normalized()
	var rings := []
	for e in [[-0.5, 0.0095], [-0.42, band_r + SLING_T * 0.5], [0.42, band_r + SLING_T * 0.5], [0.5, 0.0095]]:
		var ring := []
		for j in 10:
			var a := TAU * j / 10.0
			ring.append(band_c + ax * float(e[0]) * SLING_W * 1.1 + (s1 * cos(a) + s2 * sin(a)) * float(e[1]))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_STRAP)
	var b0: int = b.v.size()
	b.tube(rings, false)
	for i in 4:
		for j in 10:
			b.uv[b0 + i * 10 + j] = Vector2([-1.0, -0.8, 0.8, 1.0][i], float(j) / 10.0 * 0.07)
	# the buckles: one high on her chest, one on the band at the back of the shaft
	b.use(F.rule())
	var kf := 0.82
	var bi := int(kf * n)
	_buckle(b, pts[bi], nrm[bi], (pts[bi + 1] as Vector3) - (pts[bi - 1] as Vector3))
	b.use(["chest"])
	_buckle(b, band_c + Vector3(0, 0, -1) * (band_r + SLING_T * 0.5), Vector3(0, 0, -1), pu, 0.0075)


# The top of her shoulder at x: where the torso's front and back at x meet (the highest y the figure reaches there, and
# its z there).
static func _shoulder_top(x: float) -> Vector3:
	var lo := 1.8
	var hi := F.TOP_Y
	for k in 24:
		var mid := (lo + hi) * 0.5
		if K.curve(F._col(F.TORSO, 1), mid) >= x:
			lo = mid
		else:
			hi = mid
	var pf := F.torso_front(lo, x)
	var pb := F.torso_out(lo, F.back_a(lo, x), 0.0, 1.0)
	return Vector3(x, lo, (pf.z + pb.z) * 0.5)


# A flat strap along pts, its face out along nrm (rounded edges: six points round), UV.x across -1..1, UV.y along in metres
# from u0.
static func _strap(b, pts: Array, nrm: Array, u0: float) -> void:
	var sec := [Vector2(1.0, 0.0), Vector2(0.82, 1.0), Vector2(-0.82, 1.0), Vector2(-1.0, 0.0), Vector2(-0.82, -1.0), Vector2(0.82, -1.0)]
	var rings := []
	var us := []
	var u := u0
	for i in pts.size():
		var p: Vector3 = pts[i]
		var t: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var nn: Vector3 = nrm[i]
		nn = (nn - t * nn.dot(t)).normalized()
		var sd := t.cross(nn).normalized()
		if i > 0:
			u += p.distance_to(pts[i - 1])
		var ring := []
		for q: Vector2 in sec:
			ring.append(p + sd * q.x * SLING_W * 0.5 + nn * q.y * SLING_T * 0.5)
		rings.append(ring)
		us.append(u)
	var b0: int = b.v.size()
	b.tube(rings, true)
	for i in rings.size():
		for j in sec.size():
			b.uv[b0 + i * sec.size() + j] = Vector2((sec[j] as Vector2).x, us[i])


# A gold buckle lying on the strap at c (its face out along n, the strap running along t): a rounded frame wider than the
# strap, and its tongue across it.
static func _buckle(b, c: Vector3, n: Vector3, t: Vector3, hl := 0.011) -> void:
	t = t.normalized()
	n = (n - t * n.dot(t)).normalized()
	var sd := t.cross(n).normalized()
	var o := c + n * (SLING_T * 0.5 + 0.0016)
	var path := []
	var hw := SLING_W * 0.5 + 0.0035
	for k in 12:
		var a := TAU * k / 12.0 + PI / 12.0
		var q := Vector2(cos(a), sin(a))
		q = q.sign() * Vector2(pow(absf(q.x), 0.45), pow(absf(q.y), 0.45))
		path.append(o + sd * q.x * hw + t * q.y * hl)
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	_loop_tube(b, path, func(_p: Vector3) -> Vector3: return n, 4, 0.0016)
	b.group()
	b.round_tube([o - t * hl * 0.9, o + t * hl * 0.25], n, 4, func(_t: float) -> float: return 0.0012, true)


# ================================================================ her crown: a gold star-and-thorn halo

# A ring floating over her head, tipped back a little: a fine gold ring wound with a thinner thorny twig, thorns
# standing off it, and stars set round it (the largest over her brow) that twinkle. Fitted to the head's hull (any
# angel's head). In the head bone's space.
const HALO_TILT := 0.3
const HALO_STARS := 7


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "PegasusHalo"
	var top := -INF
	var hs := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	for p in hull_pts:
		if p.y > top - 0.08:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	var k := hs / 0.15
	var cz := (z0 + z1) * 0.5 if z1 > z0 else 0.0
	var c := Vector3(0, top + 0.06 * k, cz - 0.045 * k)
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = _halo_mesh(k)
	mi.position = c
	mi.rotation = Vector3(-HALO_TILT, 0, 0)
	mi.material_override = K.material("pegasus_halo", HALO_SHADER, {"gold_col": Color(PALETTE["gold"]),
			"gold_hi_col": Color(PALETTE["gold_hi"]), "gold_dark_col": Color(PALETTE["gold_dark"])})
	n.add_child(mi)
	var l := OmniLight3D.new()
	l.name = "HaloLight"
	l.light_color = Color(1.0, 0.9, 0.7)
	l.light_energy = 0.3
	l.omni_range = 1.0 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = c
	n.add_child(l)
	return n


# The halo in its own space (the ring in the xz plane round the origin). UV2.x: 0 the ring and twig, 0.5 a thorn,
# 1 + i a star (its own twinkle).
static func _halo_mesh(k: float) -> ArrayMesh:
	var key := "halo_%.3f" % k
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(1, 1, 1), 0.0)
	var R := 0.13 * k
	var segs := 40
	# the ring
	var rings := []
	for s in segs + 1:
		var a := TAU * s / segs
		var out := Vector3(sin(a), 0, cos(a))
		var ring := []
		for j in 5:
			var ph := TAU * j / 5.0
			ring.append(out * R + (out * cos(ph) + Vector3.UP * sin(ph)) * 0.0042 * k)
		rings.append(ring)
	b.group()
	b.tube(rings, false)
	# the twig wound round it
	var tw := []
	var tsegs := 48
	for s in tsegs + 1:
		var a := TAU * s / tsegs
		var out := Vector3(sin(a), 0, cos(a))
		var ph := a * 16.0
		tw.append(out * (R + 0.0062 * k * cos(ph)) + Vector3.UP * 0.0062 * k * sin(ph))
	b.group()
	b.round_tube(tw, Vector3.UP, 4, func(_t: float) -> float: return 0.0022 * k, false)
	# thorns: small curved cones off the twig, alternately up-and-out and down-and-out
	var rng := RandomNumberGenerator.new()
	rng.seed = 40231
	for i in 20:
		var a := TAU * (float(i) + rng.randf_range(-0.2, 0.2)) / 20.0
		var out := Vector3(sin(a), 0, cos(a))
		var along := Vector3(cos(a), 0, -sin(a))
		var e := 0.75 if i % 2 == 0 else -0.45
		var dir := (out * cos(e) + Vector3.UP * sin(e) + along * rng.randf_range(-0.4, 0.4)).normalized()
		var foot := out * R + Vector3.UP * 0.0035 * k * signf(e)
		var len := rng.randf_range(0.012, 0.019) * k
		var pts := []
		for q in 4:
			var f := float(q) / 3.0
			pts.append(foot + dir * len * f + along * 0.003 * k * f * f)
		b.group()
		var t0: int = b.v.size()
		b.round_tube(pts, Vector3.UP, 4, func(t: float) -> float: return 0.0026 * k * (1.0 - 0.92 * t), true)
		for q in range(t0, b.v.size()):
			b.uv2[q] = Vector2(0.5, 0.0)
	# stars round it, standing up out of the ring and facing out (the largest over her brow)
	for i in HALO_STARS:
		var a := TAU * float(i) / HALO_STARS
		var out := Vector3(sin(a), 0, cos(a))
		var r := (0.03 if i == 0 else 0.019) * k
		var c := out * R + Vector3.UP * r * 0.55
		var s0: int = b.v.size()
		_star(b, c, out, Vector3.UP, r, 4, 0.3, 0.22)
		# (and a fine second cross of short rays between its points)
		_star(b, c + out * 0.0008, out, Vector3(0.7071, 0.7071, 0).rotated(Vector3.UP, a), r * 0.55, 4, 0.35, 0.18)
		for q in range(s0, b.v.size()):
			b.uv2[q] = Vector2(1.0 + i, 0.0)
	_cache[key] = b.commit_rigid()
	return _cache[key]


const HALO_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, shadows_disabled;
uniform vec3 gold_col; uniform vec3 gold_hi_col; uniform vec3 gold_dark_col;
varying vec2 who;

void vertex() {
	who = UV2;
}

void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	vec3 c = mix(gold_col, gold_hi_col, 0.35 * env) * (0.85 + 0.25 * env);
	vec3 emit = gold_col * 0.12;
	if (who.x > 0.9) {
		// a star: brighter, twinkling on its own clock
		float tw = 0.5 + 0.5 * sin(TIME * 2.6 + who.x * 2.3) * sin(TIME * 1.1 + who.x * 4.1);
		c = mix(c, gold_hi_col, 0.35);
		emit = mix(gold_col, gold_hi_col, 0.6) * (0.35 + 0.65 * tw);
	} else if (who.x > 0.4) {
		c *= 0.92;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	METALLIC = 0.4;
	ROUGHNESS = 0.25;
	SPECULAR = 0.7;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
}
"""


# ================================================================ her wings: big, white, a pearly rainbow sheen

# Built as rising_phoenix.gd's (from lightkeeper.gd's): three sections for the articulated wing system, "Arm" (from the
# shoulder), its child "Forearm" (pivot at the elbow) and its child "Hand" (pivot at the wrist), each its own "Feathers"
# mesh. The leading edge is one smooth curve wrapped in a soft rounded edge; coverts in rows like roof tiles;
# secondaries and tertials along the arm (the innermost shorter, ending above her tail); ten primaries fanned from the
# hand. Every feather is a cupped vane (_vane); WING_SHADER draws them white with a pearly rainbow sheen.
const WING_ROOT := Vector3(0.085, 1.70, -0.135)
const WING_SCALE := 1.38
const G_ELBOW := Vector2(0.2, 0.3)
const G_WRIST := Vector2(0.44, 0.66)
const G_HAND := Vector2(0.67, 0.6)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("pegasus_wing", WING_SHADER, {"white_col": Color("#fdfbfa"), "shade_col": Color("#ddd6e6"),
			"under_col": Color("#efeaf3"), "sheen_col": Color("#c9b6ff"), "silver_col": Color("#d9d3e6"),
			"gold_col": Color(PALETTE["gold"])})
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var meshes := _wing_meshes(side)
		var joints := [Vector3.ZERO, _wj(G_ELBOW, side), _wj(G_WRIST, side)]
		var parent: Node3D = wing
		var at := Vector3.ZERO
		for k in 3:
			var sec := Node3D.new()
			sec.name = ["Arm", "Forearm", "Hand"][k]
			sec.position = (joints[k] as Vector3) - at
			at = joints[k]
			parent.add_child(sec)
			var mi := MeshInstance3D.new()
			mi.name = "Feathers"
			mi.mesh = meshes[k]
			mi.material_override = mat
			mi.position = -(joints[k] as Vector3)
			sec.add_child(mi)
			parent = sec
	return n


static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0), side) * WING_SCALE


static func _wing_warp(p: Vector3, side: float) -> Vector3:
	var out := absf(p.x)
	var z := -0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out
	# (the wing rides the chest, the skirt the hips and thighs: any feather hanging past her waist lies back over the
	# skirt, WING_CLEAR behind it, never in it; the whole thickness of the wing moves together)
	var w := Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z) + Vector3(p.x, p.y, z) * WING_SCALE
	var push := _gown_push(w.x, w.y, w.z) / WING_SCALE
	return Vector3(p.x + side * WING_OUT * push, p.y, p.z + z - push)


const WING_CLEAR := 0.035
const WING_OUT := 0.75
const CLEAR_SOFT := 0.025


static func _gown_push(x: float, y: float, z: float) -> float:
	if y > 1.44 or y < 0.9:
		return 0.0
	if not _cache.has("gown_back"):
		var g := PackedFloat32Array()
		for i in 46:
			for j in 28:
				g.append(_gown_back(-0.45 + 0.02 * i, 0.9 + 0.02 * j))
		_cache["gown_back"] = g
	var gb: PackedFloat32Array = _cache["gown_back"]
	var fx := clampf((x + 0.45) / 0.02, 0.0, 44.999)
	var fy := clampf((y - 0.9) / 0.02, 0.0, 26.999)
	var i0 := int(fx)
	var j0 := int(fy)
	var tx := fx - i0
	var ty := fy - j0
	var b := lerpf(lerpf(gb[i0 * 28 + j0], gb[i0 * 28 + j0 + 1], ty), lerpf(gb[(i0 + 1) * 28 + j0], gb[(i0 + 1) * 28 + j0 + 1], ty), tx)
	var s := z - (b - WING_CLEAR)
	if s <= -CLEAR_SOFT:
		return 0.0
	if s >= CLEAR_SOFT:
		return s
	return (s + CLEAR_SOFT) * (s + CLEAR_SOFT) / (4.0 * CLEAR_SOFT)


# The skirt's back surface (z) behind the point (x, y) (the tassets' 2 cm over it included); 1 (nothing to clear)
# beyond its side.
static func _gown_back(x: float, y: float) -> float:
	var sd := 1.0 if x >= 0.0 else -1.0
	var lo := PI
	var hi := PI - sd * PI * 0.5
	if absf(_skirt_pt(y, hi).x) < absf(x):
		return 1.0
	for k in 12:
		var m := (lo + hi) * 0.5
		if absf(_skirt_pt(y, m).x) < absf(x):
			lo = m
		else:
			hi = m
	return _skirt_pt(y, (lo + hi) * 0.5).z - 0.02


static func _edge(t: float) -> Vector2:
	var pts := [Vector2.ZERO, G_ELBOW, G_WRIST, G_HAND]
	var f := clampf(t, 0.0, 1.0) * 3.0
	var i := mini(int(f), 2)
	var s := f - i
	var p0: Vector2 = pts[i - 1] if i > 0 else (pts[0] as Vector2) * 2.0 - pts[1]
	var p1: Vector2 = pts[i]
	var p2: Vector2 = pts[i + 1]
	var p3: Vector2 = pts[i + 2] if i + 2 < 4 else (pts[3] as Vector2) * 2.0 - pts[2]
	return 0.5 * (2.0 * p1 + (p2 - p0) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s * s * s)


static func _edge_dn(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


static func _dir_a(t: float) -> float:
	if t < T_WRIST:
		return lerpf(-1.56, -1.34, t / T_WRIST)
	return lerpf(-1.36, -0.56, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


# One feather: UV = (across -1..1, along 0..1), UV2 = (seed, length), COLOR.r = where along the wing it is, part = kind
# (0 primary, 1 secondary, 2 covert (2.25 the rows that carry the sheen), 3 the leading edge).
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
	b.paint(Color(pos, 0.0, 0.0, 1.0), kind)
	var perp := Vector2(-dir.y, dir.x)
	var idx := []
	for u: float in us:
		var w: float
		if shape == 0:
			w = hw * (0.5 + 0.5 * smoothstep(0.0, 0.16, u)) * (1.0 - 0.32 * em * smoothstep(0.42, 0.72, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.7, 0.0) / 0.3, 2.0)))
		elif shape == 1:
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.14, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.8, 0.0) / 0.2, 2.0)))
		else:
			w = hw * (0.62 + 0.38 * smoothstep(0.0, 0.3, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.5, 0.0) / 0.5, 2.0)))
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz), side) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.12, 0.28, 0.44, 0.58, 0.7, 0.8, 0.88, 0.94, 0.98, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.8, 0.9, 0.96, 1.0]
const US_COVERT := [0.0, 0.55, 0.86, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# primaries: ten, from the hand, fanned and separate at their tips
	for i in 10:
		var s := float(i) / 9.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.38, -0.56, pow(s, 0.95))
		var len := lerpf(0.56, 0.92, s) - 0.07 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.04, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.03, smoothstep(0.6, 1.0, s))
	# secondaries and tertials, hanging from the forearm and arm (the innermost shorter: they end above her tail)
	for i in 18:
		var f := float(i) / 17.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := (lerpf(0.5, 0.45, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)) * lerpf(1.0, 0.6, smoothstep(0.55, 1.0, f))
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.044, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	# coverts above (face 1) and beneath (face -1): [row, offset behind the edge, length, half width, count, t from, t to,
	# layer depth]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.21, 0.035, 21, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.045, 0.2, 0.027, 10, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.068, 0.135, 0.031, 17, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.088, 0.028, 15, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.062, 0.022, 20, 0.0, 0.975, 0.037],
		]
		for r: Array in rows:
			# (underneath, seen only in flight: the median and lesser rows left out, the rest sparser)
			if face < 0.0 and (r[0] == "median" or r[0] == "lesser"):
				continue
			var cnt: int = r[4] if face > 0.0 else int(r[4] * 0.6)
			for i in cnt:
				var t := lerpf(float(r[5]), float(r[6]), (float(i) + 0.5) / cnt)
				var dn := _edge_dn(t)
				var root := _edge(t) + dn * float(r[1])
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else 0.0)
				var len: float = float(r[2]) * lerpf(1.0, 0.8, smoothstep(T_WRIST, 1.0, t))
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t)
				var kind := 2.0 + (0.25 if (r[0] == "greater" or r[0] == "primary") and face > 0.0 else 0.0)
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, kind,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face)
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.078 - 0.012 * i, 0.015,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 2.0, K.hash1(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(TH.drop_flat(bg.commit_rigid()))
	_cache[key] = out
	return out


static func _edge_tube(bags: Array, side: float) -> void:
	var sides := 8
	var n := 8
	for k in 3:
		var b = bags[k]
		b.group()
		var ids := []
		var cens := []
		for i in n:
			var t := (float(k) + float(i) / (n - 1)) / 3.0
			var e := _edge(t)
			var dn := _edge_dn(t)
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))
			var aw := 0.022 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.048 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				b.paint(Color(t, 0.0, 0.0, smoothstep(0.35, -0.35, sin(ph))), 3.0)
				row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, az * sin(ph)), side) * WING_SCALE, Vector2(float(j) / sides, t),
						Vector2(0.37 + 0.1 * k, 0.1)))
			ids.append(row)
			cens.append(_wing_warp(Vector3(cen.x * side, cen.y, 0.0), side) * WING_SCALE)
		for i in n - 1:
			for j in sides:
				var j2 := (j + 1) % sides
				var o: Vector3 = (b.v[ids[i][j]] as Vector3) - (cens[i] as Vector3)
				b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
				b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 white_col; uniform vec3 shade_col; uniform vec3 under_col; uniform vec3 sheen_col; uniform vec3 silver_col;
uniform vec3 gold_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

uint hu(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h1(float n) { return float(hu(uint(n * 4096.0 + 77.0)) & 65535u) / 65535.0; }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	bool dorsal = FRONT_FACING;
	vec3 col = dorsal ? white_col : under_col;
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	float sheen = 0.0;
	float gold = 0.0;
	if (kind > 2.9) {
		// the leading edge: small scalloped feathers, a fine gold lip along its top
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.95 + 0.06 * smoothstep(0.15, 0.5, sc), 0.98, scf);
		gold = vc.a * 0.35 * (1.0 - scf);
	} else {
		float av = abs(v);
		if (kind < 0.5) {
			// primaries: white, the pearly sheen gathering toward the tips
			col = mix(col, shade_col, smoothstep(0.75, 1.0, u) * 0.18);
			sheen = 0.6 * smoothstep(0.5, 0.98, u);
		} else if (kind < 1.5) {
			col = mix(col, shade_col, smoothstep(0.85, 1.0, u) * 0.12);
			sheen = 0.45 * smoothstep(0.6, 0.98, u);
		} else {
			// coverts: each with a soft pearly edge, the greater and primary coverts above a little more
			float e = max(av, smoothstep(0.55, 1.0, u));
			sheen = smoothstep(0.7, 0.98, e) * (step(2.1, kind) > 0.5 ? 0.6 : 0.35);
		}
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.97 + 0.045 * barbs;
		float rw = mix(0.05, 0.012, u);
		float rl = (1.0 - smoothstep(rw, rw + 1.5 * fwidth(v), av)) * (1.0 - smoothstep(0.8, 0.97, u));
		// the rachis: a fine pale line
		col = mix(col, silver_col, rl * 0.5);
		col *= 1.0 - 0.1 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.05 * smoothstep(0.7, 1.0, av);
		col *= 0.975 + 0.045 * h1(seed * 29.0);
		// the sheen: pearly, a soft rainbow (lilac, pink, aqua) shifting with the angle and along the barbs, stronger seen
		// glancingly
		float glint = 0.5 + 0.5 * sin(ph * 0.5 + seed * 9.0);
		vec3 irid = 0.5 + 0.5 * cos(6.2832 * (fres * 1.1 + u * 0.35 + seed * 0.2 + glint * 0.15 + vec3(0.0, 0.33, 0.67)));
		vec3 sh = mix(sheen_col, mix(vec3(1.0), irid, 0.7), 0.5);
		col = mix(col, sh, sheen * (0.3 + 0.5 * fres));
	}
	col = mix(col, gold_col, gold);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = mix(0.8, 0.42, sheen);
	METALLIC = sheen * 0.15 + gold * 0.5;
	SPECULAR = 0.3 + 0.2 * sheen;
	EMISSION = pow(sheen_col, vec3(2.2)) * sheen * 0.04;
	BACKLIGHT = vec3(0.14, 0.13, 0.15);
}
"""


# ================================================================ the body's material and shader

static func material(skin_hex: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]
	var sl := []
	for e in SLIT:
		sl.append("vec2(%.4f, %.4f)" % [float(e[0]), float(e[1])])
	var code := SHADER.replace("$NECKLINE", _neckline_code()).replace("$SLIT_N", str(SLIT.size())).replace("$SLIT", ", ".join(sl)) \
			.replace("$GARTER", "%.4f" % GARTER_Y).replace("$GEM_Y", "%.4f" % BREAST_GEM_Y).replace("$BELT_Y", "%.4f" % BELT_Y)
	return K.material("pegasus_knight" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + code, params)


# The bodice's neckline for the shader (the figure's line for NECK_V, whatever is set when this is asked).
static func _neckline_code() -> String:
	var was := [F._oy, F._ow, F._op]
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])
	var code := F.neckline_code()
	F.use_open(was[0], was[1], was[2])
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 pearl_col; uniform vec3 pearl_shade_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 gem_col;
uniform vec3 skirt_col; uniform vec3 skirt_low_col; uniform vec3 skirt_blush_col; uniform vec3 lining_col;
uniform vec3 stockings_col;
uniform vec3 tail_col; uniform vec3 tail_dark_col; uniform vec3 tail_tip_col;
uniform vec3 fur_col; uniform vec3 crystal_col;
uniform vec3 strap_col; uniform vec3 strap_dark_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
$NECKLINE
const vec2 SLIT[$SLIT_N] = vec2[$SLIT_N]($SLIT);
const float GARTER = $GARTER;
const float GEM_Y = $GEM_Y;
const float BELT_Y = $BELT_Y;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	// the skirt sways a little: slow swells running round it, strongest low down and on the flutes
	if (part > 2.5 && part < 3.5) {
		float k = smoothstep(1.15, 0.15, rp.y);
		float a = atan(rp.x, rp.z);
		float w = 0.6 * sin(TIME * 0.8 + rp.y * 8.0 + a * 2.0) + 0.4 * sin(TIME * 1.23 - rp.y * 11.0 + a * 3.0 + 1.3);
		VERTEX += NORMAL * w * 0.005 * k * (0.4 + 0.6 * COLOR.a);
	}
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

float hem(float a) {
	float w = 0.5 + 0.5 * sin(a * 5.0 + 0.6);
	return 0.03 + 0.045 * w * w + 0.05 * smoothstep(1.2, 0.66, abs(a));
}

float slit(float y) {
	if (y >= SLIT[$SLIT_N - 1].x) { return 0.0; }
	for (int i = 0; i < $SLIT_N - 1; i++) {
		if (y <= SLIT[i + 1].x) {
			return mix(SLIT[i].y, SLIT[i + 1].y, clamp((y - SLIT[i].x) / (SLIT[i + 1].x - SLIT[i].x), 0.0, 1.0));
		}
	}
	return 0.0;
}

// A spiral scroll of gold line round c (q in metres): an Archimedean curl from r0 out to r1, `pitch` between turns.
float scroll(vec2 q, vec2 c, float r0, float r1, float pitch, float w, float turn) {
	vec2 d = q - c;
	float r = length(d);
	float a = atan(d.y, d.x) * turn;
	float t = r / pitch - a / 6.2832;
	float dd = abs(fract(t + 0.5) - 0.5) * pitch;
	return band(dd, w) * smoothstep(r0 - 0.002, r0, r) * (1.0 - smoothstep(r1, r1 + 0.002, r));
}

// A four-pointed star (an astroid), q from its middle over its size: inside below 1.
float star4(vec2 q) { q = abs(q); return sqrt(q.x) + sqrt(q.y); }

// Pearl: white with a soft lilac shade where it turns away, and a faint rainbow play of light seen glancingly.
vec3 pearl(float fres, float ndl, vec3 p) {
	vec3 c = mix(pearl_col, pearl_shade_col, 0.25 * fres);
	vec3 irid = 0.5 + 0.5 * cos(6.2832 * (fres * 1.2 + p.y * 1.5 + vec3(0.0, 0.33, 0.67)));
	return mix(c, c * mix(vec3(1.0), irid, 0.35), fres * 0.6 + 0.05);
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.6;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 nv = normalize(NORMAL);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float ndv = clamp(dot(nv, normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	// polished gold: the sky's light from the reflected direction (so it reads as gold indoors too)
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	vec3 gold = mix(gold_col, gold_hi_col, 0.3 * env) * (0.84 + 0.24 * env);
	bool is_gold = false;
	bool is_pearl = false;
	float ax = abs(rp.x);
	if (part < 0.5) {
		// skin (her head's: pegasus_knight_head.gd draws it the same), a faint rosy glow at its edges
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		// (up her chest and neck the skin's fill eases to her face's, so face, neck and chest share one shade tone:
		// Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
		back = mix(skin_col * vec3(0.55, 0.25, 0.16) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		c = mix(c, c * vec3(1.04, 0.98, 1.02) + vec3(0.02, 0.0, 0.02), fres * 0.3);
		rough = 0.5;
		spec = 0.4;
	} else if (part < 1.5) {
		is_gold = true;
		c = gold;
		float kind = vcol.a;
		if (kind > 0.3 && kind < 0.5) {
			// the belt: a running scroll engraved round it, two bright beads of rim
			float s = atan(rp.x, rp.z) * 0.18;
			float wv2 = sin(s / 0.012 * 3.1416);
			float line = band(rp.y - BELT_Y - 0.006 * wv2, 0.0011);
			c = mix(c, gold_dark_col, line * 0.6);
			c = mix(c, gold_hi_col, (band(rp.y - BELT_Y - 0.0125, 0.0012) + band(rp.y - BELT_Y + 0.0125, 0.0012)) * 0.5);
			rough = 0.3;
		} else {
			c = mix(gold, gold_hi_col, 0.22);
			rough = 0.22;
		}
		spec = 0.62;
	} else if (part < 2.5) {
		// the bodice: pearl plate scrolled with gold below the neckline (the figure's line: NECK_V), skin above it
		float front = smoothstep(-0.01, 0.03, rp.z);
		float neck = mix(mix(1.765, min(neck_line(ax), 1.895), front), 1.895, smoothstep(0.085, 0.1, ax));
		float dn = rp.y - neck;
		if (dn > 0.0) {
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
			back = mix(skin_col * vec3(0.55, 0.25, 0.16) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			rough = 0.5;
			spec = 0.4;
		} else {
			is_pearl = true;
			c = pearl(fres, 0.0, rp);
			vec2 q = vec2(ax, rp.y);
			float fr = smoothstep(-0.02, 0.03, rp.z);
			float g = 0.0;
			// gold filigree on the front: a line under the bust sweeping down to a point at her waist, scrolls curling
			// either side of it, a fine border down her sides
			float ub = 1.572 - 0.075 * pow(clamp(ax / 0.17, 0.0, 1.0), 1.6) + 0.02 * smoothstep(0.0, 0.05, ax) * 0.0;
			float vline = 1.572 - (0.17 - ax) * 0.0;
			g = max(g, band(rp.y - (1.585 - 0.06 * pow(clamp(ax / 0.16, 0.0, 1.0), 1.7)), 0.0016) * step(ax, 0.16));
			g = max(g, band(ax - 0.006 - (rp.y - 1.39) * 0.42, 0.0015) * step(rp.y, 1.585) * step(1.405, rp.y));
			// two vines each side, sweeping out from the middle and curling at their ends
			float xa = 0.022 + 0.085 * smoothstep(1.43, 1.535, rp.y);
			g = max(g, band(ax - xa, 0.0014) * step(1.43, rp.y) * step(rp.y, 1.535));
			g = max(g, scroll(q, vec2(0.116, 1.535), 0.004, 0.0125, 0.0085, 0.0013, 1.0));
			float yb = 1.405 + 0.045 * smoothstep(0.035, 0.15, ax);
			g = max(g, band(rp.y - yb, 0.0014) * step(0.035, ax) * step(ax, 0.15));
			g = max(g, scroll(q, vec2(0.157, 1.455), 0.004, 0.012, 0.0085, 0.0013, -1.0));
			// a gold rim round each cup's lower edge, and a little star between them over the breastbone
			g = max(g, band(rp.y - (1.592 - 0.06 * pow(clamp(ax / 0.16, 0.0, 1.0), 1.7)), 0.0011) * step(ax, 0.16));
			g = max(g, inside(star4((q - vec2(0.0, 1.62)) / vec2(0.011, 0.016)) - 1.0));
			g = max(g, band(ax - 0.165 - (1.6 - rp.y) * 0.05, 0.0016) * step(rp.y, 1.6));
			g *= fr;
			// over the bust: a faint quilted sheen of fine curving lines, the plate's own pattern
			float lines = band(fract((rp.y + ax * ax * 4.0) / 0.018) - 0.5, 0.05) * smoothstep(1.57, 1.6, rp.y) * fr;
			c = mix(c, pearl_shade_col, lines * 0.18);
			// round the back: a gold border along the top edge and down the spine
			float bk = 1.0 - fr;
			g = max(g, band(rp.y - 1.75, 0.0016) * bk + band(ax - 0.005, 0.0015) * bk * step(rp.y, 1.75));
			c = mix(c, gold * 1.05, clamp(g, 0.0, 1.0));
			// the rim along the neckline: raised and bright, a fine dark line under it
			float rim = band(dn + 0.0055, 0.0038);
			float under = band(dn + 0.011, 0.0007);
			c = mix(c, mix(gold, gold_hi_col, 0.5), rim * 0.9);
			c = mix(c, gold_dark_col, under * 0.6);
			rough = mix(0.28, 0.3, g);
			spec = 0.6;
			metal = 0.3 * max(g, rim);
			float fold = fold_ao(rp);
			c *= fold;
		}
	} else if (part < 3.5) {
		// the skirt: white at her waist blushing to lilac at the hem, its flutes lit on their crowns, a thin-film
		// rainbow seen glancingly, sparkles twinkling in it; gold bands along the slit's edges and round the hem
		float fl = vcol.a;
		float a = atan(rp.x, rp.z);
		float hgt = clamp((rp.y - 0.02) / 1.3, 0.0, 1.0);
		vec3 base = mix(skirt_low_col, skirt_blush_col, smoothstep(0.0, 0.3, hgt));
		base = mix(base, skirt_col, smoothstep(0.22, 0.6, hgt));
		c = base * mix(0.86, 1.05, smoothstep(0.1, 0.9, fl));
		vec3 irid = 0.5 + 0.5 * cos(6.2832 * (fres * 1.4 + rp.y * 0.8 + a * 0.15 + vec3(0.0, 0.33, 0.67)));
		c = mix(c, c * mix(vec3(1.0), irid, 0.45), 0.1 + 0.4 * fres);
		// sparkles: tiny cells in the cloth, each winking on its own clock
		vec3 sp = rp * 140.0;
		vec3 ci = floor(sp);
		float sh = h3(ci + 7.1);
		vec3 so = vec3(h3(ci + 1.3), h3(ci + 2.9), h3(ci + 5.7)) * 0.6 + 0.2;
		float dot_s = (1.0 - smoothstep(0.05, 0.16, length(fract(sp) - so))) * step(0.9, sh);
		float tw = pow(0.5 + 0.5 * sin(TIME * (1.5 + 2.0 * h3(ci + 3.3)) + sh * 40.0), 6.0);
		c = mix(c, vec3(1.0), dot_s * (0.4 + 0.6 * tw));
		emit += vec3(1.0, 0.95, 1.0) * dot_s * tw * 0.6;
		// the gold bands: along the slit's edges and round the hem, a running scroll in each
		float r = length(rp.xz + vec2(0.0, 0.02));
		float sw = slit(rp.y);
		float de = sw > 0.0001 ? (abs(a) - sw) * r : 9.0;
		float dh = rp.y - hem(a);
		float d = min(de, dh);
		float trim = 1.0 - smoothstep(0.024, 0.026 + fwidth(d), d);
		if (trim > 0.0) {
			float along = de < dh ? rp.y : a * r;
			float sc = sin(along / 0.02 * 3.1416);
			float vine = band(d - 0.0125 - 0.006 * sc, 0.0012);
			vec3 tc = mix(gold, gold_hi_col, 0.2);
			tc = mix(tc, gold_dark_col, vine * 0.55);
			tc = mix(tc, gold_dark_col, band(d - 0.0235, 0.0007) * 0.6);
			c = mix(c, tc, trim);
			is_gold = trim > 0.5;
		}
		// the sheer edge: inside the gold, a band of the cloth gone thin and pearly, the rainbow strong in it and the
		// light coming through it
		float sheer = (1.0 - smoothstep(0.028, 0.17, d)) * (1.0 - trim);
		vec3 irid2 = 0.5 + 0.5 * cos(6.2832 * (fres * 1.1 + d * 9.0 + a * 0.3 + vec3(0.0, 0.33, 0.67)));
		c = mix(c, mix(lining_col, vec3(0.98, 0.97, 1.0), 0.5) * mix(vec3(1.0), 0.7 + 0.5 * irid2, 0.75), sheer * 0.85);
		emit += (lining_col * 0.1 + irid2 * 0.07) * sheer;
		rough = mix(mix(0.5, 0.28, trim), 0.22, sheer);
		spec = mix(mix(0.45, 0.6, trim), 0.7, sheer);
		back = mix(base * 0.35, vec3(0.75, 0.72, 0.8), sheer);
		if (!FRONT_FACING) {
			// (the inside, seen through the slit: pale and softly lit, the light coming through the cloth)
			c = mix(lining_col, c, trim);
			emit = emit * 0.3 + lining_col * 0.16;
		}
	} else if (part < 4.5) {
		// a teal gem: deep and clear, lit from within, its facets flashing as she turns
		float f = pow(max(dot(nv, normalize(VIEW)), 0.0), 4.0);
		c = mix(gem_col * 0.55, vec3(0.85, 1.0, 1.0), f * 0.5);
		emit = gem_col * (0.24 + 0.1 * sin(TIME * 2.0)) + vec3(0.6, 1.0, 1.0) * f * 0.2;
		rough = 0.05;
		spec = 0.9;
	} else if (part < 5.5) {
		// pale stockings, a soft sheen; a lace scallop at the top under the gold band; skin above it
		if (rp.y > GARTER + 0.006) {
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
			back = mix(skin_col * vec3(0.55, 0.25, 0.16) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			rough = 0.5;
			spec = 0.4;
		} else {
			c = stockings_col * (0.96 + 0.04 * n3(rp * 200.0));
			c = mix(c, pearl_shade_col, fres * 0.3);
			float ang = atan(rp.x - sign(rp.x) * 0.145, rp.z) / 6.2832 * 28.0;
			float sc = abs(fract(ang) - 0.5);
			float lace = (1.0 - smoothstep(GARTER - 0.03 + sc * 0.03, GARTER - 0.028 + sc * 0.03, rp.y)) * 0.0 + step(GARTER - 0.032 + 0.03 * (0.25 - sc * sc * 4.0 * 0.25), rp.y);
			float holes = step(0.75, h3(floor(vec3(ang * 3.0, rp.y * 300.0, 1.0))));
			c = mix(c, c * 0.9, lace * holes * 0.5);
			c = mix(c, stockings_col * 1.02, lace * 0.3);
			rough = 0.42;
			spec = 0.5;
		}
	} else if (part < 6.5) {
		// pearl plate: rims of gold by its own UVs, stars and scrolls on the bigger pieces
		is_pearl = true;
		c = pearl(fres, 0.0, rp);
		float kind = vcol.a;
		float g = 0.0;
		float gem = 0.0;
		vec2 uv = UV;
		if (kind > 0.8) {
			// a pauldron's lame: a gold band along its lower edge, a fine line above it
			g = max(g, smoothstep(0.86, 0.9, uv.y));
			g = max(g, band(uv.y - 0.78, 0.012));
		} else if (kind > 0.65) {
			// a bracer: gold bands near both ends, a line of scroll between
			g = max(g, 1.0 - smoothstep(0.08, 0.1, uv.y));
			g = max(g, smoothstep(0.85, 0.87, uv.y));
			g = max(g, band(uv.y - 0.15, 0.008) + band(uv.y - 0.8, 0.008));
		} else if (kind > 0.55) {
			// the stomacher: a gold edge band, a scroll either side of its middle line
			// the stomacher: a gold edge band, a fine line inside it following the point, a line down its middle
			g = max(g, smoothstep(0.78, 0.86, abs(uv.x)));
			g = max(g, band(abs(uv.x) - 0.62, 0.02) * step(uv.y, 0.8));
			g = max(g, band(uv.x, 0.02) * step(0.12, uv.y) * step(uv.y, 0.62));
			g = max(g, band(uv.y - 0.06, 0.02));
		} else if (kind > 0.45) {
			// a tasset: a gold edge band, a gold four-pointed star with a teal heart in its middle
			g = max(g, smoothstep(0.82, 0.9, abs(uv.x)));
			g = max(g, smoothstep(0.84, 0.92, uv.y));
			vec2 q = (uv - vec2(0.0, 0.45)) / vec2(0.55, 0.5);
			float st = star4(q);
			g = max(g, inside(st - 1.0));
			gem = inside(length(q) - 0.14);
		} else if (kind > 0.3) {
			// a knee cop: a gold rim round it
			g = max(g, smoothstep(0.86, 0.92, uv.y));
		} else if (kind > 0.2) {
			// a greave: gold bands at its foot, fine lines down its sides
			g = max(g, smoothstep(0.88, 0.92, uv.y));
			g = max(g, band(fract(uv.x * 2.0 + 0.25) - 0.5, 0.012) * step(0.05, uv.y) * step(uv.y, 0.85));
		} else {
			g = max(g, smoothstep(0.84, 0.92, uv.y));
		}
		g = clamp(g, 0.0, 1.0);
		c = mix(c, gold * 1.05, g);
		c = mix(c, gem_col * 0.8, gem);
		emit += gem_col * gem * 0.25;
		rough = mix(0.28, 0.24, g);
		spec = 0.6;
		metal = 0.3 * g;
		if (!FRONT_FACING) { c *= 0.5; }
	} else if (part < 7.5) {
		// the hooves: polished gold, a darker band where the wall meets the sole, a fine gold horseshoe rim under it
		is_gold = true;
		c = gold * (0.9 + 0.12 * smoothstep(0.0, 0.08, rp.y));
		c = mix(c, gold_dark_col, (1.0 - smoothstep(0.004, 0.012, rp.y)) * 0.6);
		c = mix(c, gold_hi_col, band(rp.y - 0.016, 0.0015) * 0.5);
		rough = 0.24;
		spec = 0.65;
	} else if (part < 8.5) {
		// the fetlocks: soft white hair, strands down it, the tips lighter and a little lilac
		float s = UV.x * 90.0;
		float st = h3(vec3(floor(s), vcol.a * 10.0, 2.0));
		st = mix(st, 0.5, smoothstep(0.3, 0.9, fwidth(s)));
		// (the tufts: soft clumps across each layer, shaded between them, the strands gathering into their points)
		float cl = 0.5 + 0.5 * cos(UV.x * 6.2832 * 6.0 + vcol.r * 5.7 + (vcol.g > 0.5 ? 0.7 : -0.7));
		c = fur_col * (0.86 + 0.16 * st) * (0.78 + 0.22 * smoothstep(0.0, 0.5, UV.y)) * mix(0.84, 1.03, cl);
		c = mix(c, tail_tip_col, smoothstep(0.6, 1.0, UV.y) * 0.25);
		rough = 0.75;
		spec = 0.25;
		back = vec3(0.35, 0.33, 0.37);
	} else if (part < 9.5) {
		// the tail: silky lilac horsehair, fine strands along each lock, a soft sheen across, blushing pink at the ends
		float seed = vcol.r;
		float along = UV.y;
		float s = UV.x * 30.0 + sin(along * 22.0 + seed * 9.0) * 0.4;
		float fw = fwidth(s);
		float sv = h3(vec3(floor(s), seed * 31.0, 1.0));
		sv = mix(sv, 0.5, smoothstep(0.3, 0.9, fw));
		float expo = smoothstep(-0.85, 0.75, sin(UV.x * 6.2832));
		c = mix(tail_dark_col, tail_col, 0.5 + 0.5 * expo) * (0.86 + 0.2 * sv) * (0.92 + 0.12 * h3(vec3(seed * 17.0, 3.0, 1.0)));
		c = mix(c, tail_tip_col, smoothstep(0.55, 1.0, along) * 0.55);
		vec3 lv = normalize((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz);
		vec3 hv = normalize(lv + normalize(VIEW));
		float shine = pow(max(dot(nv, hv), 0.0), 18.0) * expo;
		c += vec3(1.0, 0.96, 1.0) * shine * 0.25;
		c = min(c, vec3(0.95));
		rough = 0.45;
		spec = 0.28;
		back = tail_col * 0.3;
	} else if (part < 10.5) {
		if (vcol.a > 0.75) {
			// the shaft: pearl, a gold ribbon wound round it
			is_pearl = true;
			c = pearl(fres, 0.0, rp);
			float wind = fract(UV.x - UV.y / 0.06);
			float rib = band(wind - 0.5, 0.11);
			c = mix(c, gold * 1.05, rib);
			rough = 0.28;
			spec = 0.6;
			metal = 0.3 * rib;
		} else {
			// the blade: pale crystal, glowing a little along its edges, clear light down its middle
			float edge = smoothstep(0.55, 1.0, abs(UV.x));
			c = mix(crystal_col * 0.85, vec3(1.0), edge * 0.5 + fres * 0.3);
			emit = crystal_col * (0.12 + 0.25 * edge + 0.2 * fres);
			rough = 0.08;
			spec = 0.85;
		}
	} else if (part < 11.5) {
		// the pauldrons' little wings: white feathers, a pearly sheen toward the tips
		float av = abs(UV.x);
		float ph = UV.y * 90.0 - av * 6.0;
		float barbs = 0.5 + 0.5 * sin(ph);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		c = vec3(0.99, 0.98, 0.98) * (0.95 + 0.05 * barbs);
		c = mix(c, pearl_shade_col, (1.0 - smoothstep(0.02, 0.06, av)) * 0.4);
		vec3 irid = 0.5 + 0.5 * cos(6.2832 * (fres * 1.1 + UV.y * 0.5 + vec3(0.0, 0.33, 0.67)));
		c = mix(c, c * mix(vec3(1.0), irid, 0.5), 0.35 * smoothstep(0.4, 1.0, UV.y) + 0.2 * fres);
		rough = 0.6;
		spec = 0.3;
		back = vec3(0.4);
	} else {
		// the spear's sling: soft lilac-white leather, darker toward its edges, a row of gold stitches along each
		float av = abs(UV.x);
		c = mix(strap_col, strap_dark_col, 0.45 * smoothstep(0.55, 1.0, av)) * (0.95 + 0.05 * n3(rp * 300.0));
		float sp = fract(UV.y / 0.008);
		float stitch = band(av - 0.7, 0.07) * smoothstep(0.15, 0.3, sp) * smoothstep(0.85, 0.7, sp);
		stitch *= 1.0 - smoothstep(0.3, 0.6, fwidth(UV.y / 0.008));
		c = mix(c, gold, stitch * 0.9);
		rough = 0.55;
		spec = 0.3;
		back = strap_col * 0.15;
	}
	if (is_gold) {
		c *= 1.1;
		metal = 0.32;
		emit += gold_hi_col * env * 0.05;
	}
	if (is_pearl) {
		emit += pearl_col * env * 0.025;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = is_gold ? 0.15 : 0.22;
	RIM_TINT = 0.5;
}
"""
