# The Rainbow Keeper (angel; Dec 13: one of a family tester pair, a sweet and simple angel who loves rainbows more than
# anything and loves animals). An ORIGINAL design (a nod through theme only, never anyone's likeness or name): heaven's
# keeper of rainbows, a bright candy rainbow on everything she wears (Dec 15, Ted: "she needs bright, rich colors"; it
# was all pastels), loose, flowing, playful clothes, and two little friends riding along. On the tall women's figure
# (tall_figure.gd, F), shared body only:
#   - her head (rainbow_keeper_head.gd, on woman_face.gd): big brown/hazel eyes, rosy cheeks, a wide happy smile, long
#     wavy light brown hair melting into bright rainbow tips (Dec 14; her first, honey-blonde head is archived), and
#     (Dec 15) a rainbow flower tucked in her hair above her right ear;
#   - a sky-blue cotton sundress printed with little white clouds: a fitted bodice with a soft scoop neckline edged in a
#     hot-pink frill (FRILL), a rainbow stitched on the front above her waist on a clear patch of sky (a cloud at each
#     end); (Dec 15) loose flutter sleeves opening wide off her upper arms, hems bound in pink with white pin dots
#     (they replaced short puffed sleeves); rainbow bangles stacked at her wrists; (Dec 16, Ted, once her skin stopped
#     cycling: "some other transitioning rainbow effect ... Maybe her shirt, or the wrist-bands?") the shirt's cotton
#     fades slowly round her rainbow, one colour into the next (sky-blue among them; the clouds stay white), and the
#     bangles turn with it, each a step apart (SHIRT_PERIOD);
#   - a sunshine-yellow satin sash at her natural waist tied in a bow at her left hip;
#   - a knee-length skirt of six gathered tiers, one rainbow colour each (cherry red, tangerine, sunshine, grass, azure,
#     violet: rainbow()), each a full ruffle over the next with a row of white pin dots along its hem; on Krampus's coat
#     panels (krampus.gd CoatPanels) so it swings off her thighs and the knee never comes through;
#   - (Dec 15) the tiers and the sleeves ripple softly toward their hems in the vertex shader (a slow wave round them,
#     only ever outward along the cloth's normal);
#   - white knee socks with three rainbow stripes at the top, hot-pink patent Mary-Jane shoes with a strap and a pearl
#     button;
#   - a little cream felt satchel at her right hip, hung from the sash on two short straps, a rainbow and cloud sewn on
#     its front; a baby hedgehog peeking out of it, and a fluffy yellow duckling sitting on her left shoulder
#     (rainbow_keeper_pets.gd: rigid on the hips and chest bones, alive in their shader on their own clock);
#   - her crown (crown(), "rainbow_halo", "Rainbow Crown": rainbow_keeper_halo.gd): a ring of rainbow bands with two
#     puffy clouds on it and a little butterfly resting on its front, slowly opening and closing its wings;
#   - wings that are all rainbow (Dec 16, Ted: "no white at all"; they had soft white coverts): one bright rainbow ARC
#     across the whole wing, cherry red at every flight feather's tip to violet along the leading edge, so the bands
#     follow the wing's trailing edge (_wing_field, WING_ALL / WING_FADE) (season_summer.gd's feather layout and joints,
#     as Friskers' wings; her own paint, WING_SHADER);
#   - (Dec 14, Ted) while she moves, a rainbow streams out behind her and dissipates in about a second
#     (rainbow_trail.gd, added by SetAuras.dress with her full set only since Dec 17; its colours are this rainbow()).
# Kept apart from the Prismatic Seraph (white pearlescent armour and surcoat, a pure-hue spectrum running along her
# wings' span with a sheen, crossed orbits) by colourful soft cotton, clouds, round shapes, candy colours that start at a
# hot pink, and wings banded across the feathers; and from Friskers (a kitten, a bunny, a bluebird; flannel and canvas)
# by her animals and her dress.
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose), skinned by K's Bag; one
# shader (SHADER) paints everything but her face, her friends, her crown and her wings, from the rest position, part id,
# COLOR and UVs.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/rainbow_keeper_head.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const SS = preload("res://scripts/tall/season_summer.gd")
const TallRigS = preload("res://scripts/tall_rig.gd")
const PETS = preload("res://scripts/tall/rainbow_keeper_pets.gd")
const HALO = preload("res://scripts/tall/rainbow_keeper_halo.gd")

const NAME := "RainbowKeeper"
const LABEL := "Rainbow Keeper"
const ROLE := "angel"
const CROWN := "rainbow_halo"
const CROWN_LABEL := "Rainbow Crown"

# Colours as seen (the shaders turn them linear). Her skin is her head's (so nothing parts at the neck or wrists): an even
# sun-kissed tan (Dec 16). "dress" / "dress_shade" are her shirt's old sky-blue (the shader's shirt() goes through it). Dec 15: the
# dress colours go to the shader as Vector3 (a Color sent to a vec3 uniform arrives already linear, and was turned linear
# again: darker and deeper than these); bright and rich (Ted): a sky-blue bodice and sleeves printed with little white
# clouds, hot-pink trims, a sunshine-yellow satin sash.
const PALETTE := {
	# (Dec 16, Ted: "a nice even tan, maybe somewhere between Peach and Tan": #e8bf9f and #c98e62 on the Skin tab, CIEDE2000
	# 7.3 and 6.3 from this; her own card folds into Tan, Characters.SKIN_TWINS. Was #f5d8c4 under a cycling rainbow.)
	"skin": "#d9a47c",
	"dress": "#4fb0ff", "dress_shade": "#2a6fcf", "trim": "#ff4f9a", "trim_dark": "#c22468",
	"sash": "#ffd02e", "sash_dark": "#e3870a",
	"sock": "#fffaf6", "shoe": "#ff4392", "shoe_dark": "#a3164f", "pearl": "#fff6ee",
	"bag": "#fff1de", "bag_dark": "#d6b896",
}

# Part ids (CUSTOM0.w, SHADER)
const P_SKIN := 0.0
const P_BODICE := 1.0     # the torso: cotton, skin above neck_y, the stitched rainbow on her front
const P_ARM := 2.0        # the arm: cotton in to PUFF_X1, skin beyond
const P_PUFF := 3.0       # a puffed sleeve (UV.x round it, UV.y along it)
const P_SKIRT := 4.0      # a tier: COLOR.r which (0 .. 1), UV (round her 0..1, down the tier 0..1)
const P_SASH := 5.0       # satin; COLOR.a 1 plain, 0.6 the bow
const P_LEG := 6.0        # skin, the knee sock below SOCK_Y
const P_SHOE := 7.0       # the foot: the shoe, the sock over the instep, the strap
const P_BAG := 8.0        # felt; UV over its front (-1..1)
const P_PAINT := 9.0      # COLOR.rgb as seen (pearls, the satchel's piping)
const P_FRILL := 10.0     # the neckline's frill and the sleeves' bands: pink cotton
const P_BANGLE := 11.0    # a bangle: COLOR.r its place round her rainbow (0 .. 1), turning with SHIRT_PERIOD

# (Dec 16, Ted: "Please make some other transitioning rainbow effect ... Maybe her shirt, or the wrist-bands?", once her
# skin stopped cycling) her shirt (the bodice, under-sleeves and flutter sleeves: the cloud-printed cotton) fades slowly
# round her own rainbow, one colour into the next, and her bangles turn with it, each a step apart. TIME-driven, nothing
# sent, the same on every body. SHIRT_PERIOD seconds a turn (first guess: the rate Ted liked on the moving skin, 24 s);
# SHIRT_LIGHT how much lighter than the skirt's tiers the shirt is (so it never reads as one more tier). 0 period: still.
const SHIRT_PERIOD := 24.0
const SHIRT_LIGHT := 0.16

const PUFF_X0 := 0.18
const PUFF_X1 := 0.4         # (the arm is cotton in to here, under the sleeve; bare beyond)
const SLEEVE_X1 := 0.49
const SOCK_Y := 0.5
const SASH_LO := 1.382
const SASH_HI := 1.44
const SASH_D := 0.0075
const SKIRT_TOP := 1.4
const HEM_Y := 0.6
# the tiers' tops (the last number is the hem), each a gathered ruffle over the top of the next
const TIERS := [1.4, 1.245, 1.105, 0.98, 0.865, 0.735, 0.6]
const OVERLAP := 0.026
const FLARE := 0.95         # (Dec 15: fuller, flowier; was 0.82)
const SK_EASE := [[1.12, 0.02], [1.25, 0.013], [1.35, 0.009], [1.42, 0.007]]
const FRONT_FOLLOW := 0.8
# the satchel: round from her front toward her right, its middle's height
const BAG_TH := -1.0
const BAG_Y := 1.27
const BAG_W := 0.078       # half width, half height, half depth
const BAG_H := 0.06
const BAG_D := 0.026

# The legs keep a little less of their swing under the skirt (as Friskers' apron).
const LEG_SWING := {
	"keep": {"upperleg.l": 0.85, "upperleg.r": 0.85, "lowerleg.l": 0.85, "lowerleg.r": 0.85},
	"crouched": {"upperleg.l": 0.55, "upperleg.r": 0.55, "lowerleg.l": 0.7, "lowerleg.r": 0.7},
}

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	F.use_bones(1.0, 0.09)      # (as far out as her scoop bares her collarbones)
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	F.use_bones()


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var m := material(skin, false)
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Rainbow_Body", _body_mesh(), m)
			K.put(sk, "Rainbow_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Rainbow_Trims", _trims_mesh(), material(skin, true))
			K.put(sk, "Rainbow_Bag", _bag_mesh(), m)
			# the duckling on her left shoulder, the hedgehog in her satchel
			PETS.add(sk, perch(), bag_seat())
		"lower":
			K.put(sk, "Rainbow_Skirt", KR.CoatPanels.remapped(_skirt_mesh(), sk, panels), material(skin, true))
			K.put(sk, "Rainbow_Legs", _legs_mesh(), m)
			if panels and sk.get_node_or_null("CoatPanels") == null:
				var cp: SkeletonModifier3D = KR.CoatPanels.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "SkirtStride"
			swing.set("keep", LEG_SWING["keep"])
			swing.set("crouched", LEG_SWING["crouched"])
			sk.add_child(swing)
			# (Dec 14, Ted: a dissipating rainbow where she moves: never while hidden or disguised; rainbow_trail.gd.
			# Dec 17, Ted: "make it so the rainbow only comes out with the full outfit": SetAuras.dress attaches it to
			# her full set only, as part of her aura)


static func hull() -> PackedVector3Array:
	return H.hull()


# Where the duckling sits: on top of her left shoulder, on the puff of her sleeve (model space at rest; her shoulders are
# drawn WOMAN_IN nearer her middle than they are built, so the seat comes in by its arm share, as Friskers' kitten's).
static func perch() -> Vector3:
	var p := _sleeve_pt(1.0, (0.215 - PUFF_X0) / (_sleeve_end(-0.15) - PUFF_X0), -0.15)
	var w: Dictionary = F.body_weights(p)
	return p - Vector3(TallRigS.WOMAN_IN * float(w.get("upperarm.l", 0.0)), 0.0, 0.0)


# The satchel's mouth: [its middle on top, the way out of her side (level)], model space at rest (hips space for pets).
static func bag_seat() -> Array:
	var f := _bag_frame()
	var c: Vector3 = f[0]
	var od: Vector3 = f[1]
	return [c + Vector3.UP * (BAG_H * 0.86), od]


# ================================================================ small tools

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# The neckline's height by the plain angle round her (0 her front): a soft scoop. The shader's neck_y is the same.
static func neck_y(th: float) -> float:
	return 1.902 - 0.072 * exp(-(th / 0.78) * (th / 0.78))


# The torso's point at height y that lies at the plain angle th round her (atan2(x, z)), `d` off it.
static func _at_angle(y: float, th: float, d: float) -> Vector3:
	var t := th
	for i in 5:
		var p := F.torso_th(y, t, d, 1.0)
		t += wrapf(th - atan2(p.x, p.z), -PI, PI)
	return F.torso_th(y, t, d, 1.0)


# A section carried round a CLOSED loop (no point repeated), so there is no seam where it starts.
static func _loop_sweep(b, path: Array, up_of: Callable, sec_n: int, sec: Callable) -> void:
	var n := path.size()
	var rings := []
	for i in n + 1:
		var k := i % n
		var p: Vector3 = path[k]
		var t: Vector3 = ((path[(k + 1) % n] as Vector3) - (path[(k + n - 1) % n] as Vector3)).normalized()
		var up: Vector3 = up_of.call(p)
		up = (up - t * up.dot(t)).normalized()
		var side := t.cross(up).normalized()
		var ring := []
		for j in sec_n:
			var q: Vector2 = sec.call(k, j)
			ring.append(p + side * q.x + up * q.y)
		rings.append(ring)
	b.tube(rings, false)


# A flat ribbon along a path: w(s) its half width, t its half thickness. Its flat faces `up0` (held square to the path:
# a strap lying on her), or with width_up its width runs along `up0` (a bow's loop, standing out from her).
static func _ribbon(b, path: Array, up0: Vector3, w: Callable, t: float, width_up := false) -> void:
	var fr: Array = K.frames(path, up0)
	var rings := []
	var n := path.size()
	for i in n:
		var s := float(i) / (n - 1)
		var ww: float = w.call(s)
		var across: Vector3 = fr[i][1] if width_up else fr[i][0]
		var thick: Vector3 = fr[i][0] if width_up else fr[i][1]
		var ring := []
		for q: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(0, 1.7), Vector2(1, 1), Vector2(1, -1)]:
			ring.append((path[i] as Vector3) + across * q.x * ww + thick * q.y * t)
		rings.append(ring)
	b.tube(rings, true)


# ================================================================ the body: bodice, arms, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1, 1), P_BODICE)
	# (under the sash and the skirt the torso is never seen: coarser there, the join hidden under the sash)
	F.torso(b, 40, 1.0, 0.0, 1.405, F.TOP_Y)
	b.group()
	F.torso(b, 10, 1.0, 0.0, F.CROTCH_Y, 1.405)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_ARM)
		F.arm(b, side, P_BODICE, 22)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		F.hand(b, side)
	var both := _split_bare(F.true_normals(b, b.commit(), true))
	_cache["body"] = both[0]
	_cache["bare"] = both[1]
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	_body_mesh()
	return _cache["bare"]


# The skin above her neckline (and the torso's top up the neck) as its own mesh, drawn taking no shadows as her head's
# neck is (F.split_bare's way, on her own scoop): [the rest, the bare skin].
static func _split_bare(m: ArrayMesh) -> Array:
	var arr := m.surface_get_arrays(0)
	var custom: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bare := PackedByteArray()
	bare.resize(custom.size() / 4)
	for i in bare.size():
		var p := Vector3(custom[i * 4], custom[i * 4 + 1], custom[i * 4 + 2])
		var ok := absf(custom[i * 4 + 3] - P_BODICE) < 0.5 and (p.y > 1.897 or neck_y(atan2(p.x, p.z)) - p.y < 0.004)
		bare[i] = 1 if ok else 0
	var keep := PackedInt32Array()
	var skin := PackedInt32Array()
	for t in idx.size() / 3:
		if bare[idx[t * 3]] + bare[idx[t * 3 + 1]] + bare[idx[t * 3 + 2]] > 0:
			skin.append_array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
		else:
			keep.append_array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
	var out := []
	for list: PackedInt32Array in [keep, skin]:
		arr[Mesh.ARRAY_INDEX] = list
		var mm := ArrayMesh.new()
		mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.append(mm)
	return out


# ================================================================ trims: the frill, the puffed sleeves, the sash and bow

# The flutter sleeve (Dec 15; it replaced short puffed sleeves). Its hem's place along the arm by phi (0 the arm's top,
# PI/2 its front, PI under it): longest over the top of her arm, shortest underneath, softly scalloped.
const SLEEVE_FLUTES := 5.0
static func _sleeve_end(phi: float) -> float:
	return SLEEVE_X1 + 0.085 * (0.5 + 0.5 * cos(phi)) + 0.014 * sin(phi * SLEEVE_FLUTES + 0.6)


# How far it stands off the arm at t (0 the shoulder .. 1 the hem), phi: hugging the shoulder with a little rounded cap,
# then opening wide toward the hem in soft flutes; much less underneath (the cloth falls away there, clear of her side).
static func _sleeve_off(t: float, phi: float) -> float:
	var under := 0.5 - 0.5 * cos(phi)
	var flare := 0.072 * pow(t, 1.6) * (1.0 - 0.75 * under)
	var flute := 0.011 * sin(phi * SLEEVE_FLUTES + 0.6) * smoothstep(0.2, 1.0, t) * (1.0 - 0.6 * under)
	var cap := 0.007 * sin(PI * clampf(t * 1.7, 0.0, 1.0)) * (1.0 - under)
	return maxf(0.0028 + flare + flute + cap, 0.0028)


static func _sleeve_pt(side: float, t: float, phi: float, extra := 0.0) -> Vector3:
	var x := lerpf(PUFF_X0, _sleeve_end(phi), t)
	return F.arm_point(side, x, phi, _sleeve_off(t, phi) + extra)


static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the frill round the neckline: a little ruffle lying down over her chest, its edge waving in and out
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FRILL)
	var n := 84
	var rows := [[], [], [], []]
	for k in n:
		var th := -PI + TAU * k / n
		var y0 := neck_y(th)
		var wave := 0.5 + 0.5 * sin(th * 21.0)
		var deep := 0.4 + 0.6 * g(th, 1.2)
		rows[0].append(_at_angle(y0 + 0.001, th, 0.0022))
		rows[1].append(_at_angle(y0 - 0.0045 * deep, th, 0.0042 + 0.0012 * wave))
		rows[2].append(_at_angle(y0 - 0.0095 * deep, th, 0.005 + 0.0036 * wave))
		rows[3].append(_at_angle(y0 - 0.013 * deep, th, 0.0042 + 0.0055 * wave))
	for r in rows:
		r.append(r[0])
	var uvs := []
	for i in 4:
		var row := []
		for k in n + 1:
			row.append(Vector2(float(k) / n, float(i) / 3.0))
		uvs.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.25, p.z + 0.01), false, uvs)
	# a piped edge along the neckline over the frill's top
	b.group()
	var path := []
	for k in 60:
		var th := -PI + TAU * k / 60.0
		path.append(_at_angle(neck_y(th) - 0.0005, th, 0.0032))
	_loop_sweep(b, path, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.01).normalized() + Vector3.UP * 0.4,
			6, func(_k: int, j: int) -> Vector2:
				var a := TAU * j / 6.0
				return Vector2(cos(a) * 0.0024, sin(a) * 0.0028))
	# (Dec 15, Ted: "a bit more flair... loose, flowy clothes") loose flutter sleeves: one sheet each from the shoulder,
	# hugging it at the top and opening into a wide, fluted bell that flows off her upper arm (it stands off least
	# underneath, so it never presses into her side), a scalloped hem bound in pink, a turned-in edge for a thickness
	var segs := 24
	var nr := 11
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_PUFF)
		var srows := []
		var suvs := []
		for i in nr + 1:
			var t := float(i) / nr
			var srow := []
			var surow := []
			for j in segs + 1:
				var phi := TAU * j / segs
				srow.append(_sleeve_pt(side, t, phi))
				surow.append(Vector2(float(j) / segs, t))
			srows.append(srow)
			suvs.append(surow)
		var sinner := []
		var siu := []
		for j in segs + 1:
			var phi := TAU * j / segs
			sinner.append(_sleeve_pt(side, 0.96, phi, -0.0035))
			siu.append(Vector2(float(j) / segs, 1.0))
		srows.append(sinner)
		suvs.append(siu)
		b.grid(srows, func(p: Vector3) -> Vector3:
			var c := F.arm_center(side, absf(p.x))
			return Vector3(0.0, p.y - c.y, p.z - c.z), false, suvs)
	# rainbow bangles stacked loose at her wrists (three on her right, two on her left), each a little tilted; each its
	# own place round her rainbow (COLOR.r, sixths: red, sunshine, azure / grass, violet), which the shader turns slowly
	# (Dec 16: P_BANGLE, with her shirt)
	var bangles := [[-1.0, 0.905, 0.0, 0.0], [-1.0, 0.925, 2.0, 1.3], [-1.0, 0.944, 4.0, 2.4],
			[1.0, 0.915, 3.0, 0.7], [1.0, 0.937, 5.0, 1.9]]
	for bg: Array in bangles:
		b.group()
		b.paint(Color(float(bg[2]) / 6.0, 1, 1, 1), P_BANGLE)
		var bs: float = bg[0]
		var bpath := []
		for k in 14:
			var phi := TAU * k / 14.0
			var x: float = float(bg[1]) + 0.006 * cos(phi + float(bg[3]))
			bpath.append(F.arm_point(bs, x, phi, 0.0075))
		_loop_sweep(b, bpath, func(p: Vector3) -> Vector3:
			var c := F.arm_center(bs, absf(p.x))
			return Vector3(0.0, p.y - c.y, p.z - c.z).normalized(), 5, func(_k: int, j: int) -> Vector2:
				var a := TAU * j / 5.0
				return Vector2(cos(a) * 0.0024, sin(a) * 0.0032))
	# the sash: a satin band round her natural waist (over the skirt's top), its edges rolled
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SASH)
	var sash := []
	for yd in [[SASH_LO, 0.0035], [SASH_LO + 0.003, SASH_D], [(SASH_LO + SASH_HI) * 0.5, SASH_D + 0.0012], [SASH_HI - 0.003, SASH_D], [SASH_HI, 0.0035]]:
		sash.append(F.torso_ring(float(yd[0]), 72, float(yd[1]), 1.0))
	b.tube(sash, false)
	_bow(b)
	# the satchel's two short straps, from under the sash down to the satchel's top
	var bf := _bag_frame()
	var bc: Vector3 = bf[0]
	var od: Vector3 = bf[1]
	var tg: Vector3 = bf[2]
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_SASH)
		var top := _at_angle(SASH_LO + 0.012, BAG_TH + s * 0.17, SASH_D + 0.003)
		var bot := bc + tg * s * BAG_W * 0.7 + Vector3.UP * (BAG_H * 0.55) + od * (BAG_D * 0.35)
		var mid := (top + bot) * 0.5 + od * 0.006
		_ribbon(b, K.spline([top, mid, bot], 6), od, func(_s: float) -> float: return 0.0055, 0.0012)
	_cache["trims"] = b.commit()
	return _cache["trims"]


# The bow at her left hip: two plump loops and a knot, two short tails (they stop above the skirt's swinging tiers).
const BOW_TH := 0.95
static func _bow(b) -> void:
	var y := (SASH_LO + SASH_HI) * 0.5
	var c := _at_angle(y, BOW_TH, SASH_D + 0.008)
	var nrm := F.torso_normal(y, BOW_TH, 1.0)
	nrm = Vector3(sin(BOW_TH), 0.0, cos(BOW_TH)).lerp(nrm, 0.5).normalized()
	var tg := Vector3.UP.cross(nrm).normalized()      # (toward her front from the knot)
	var up := nrm.cross(tg).normalized()
	b.paint(Color(1, 1, 1, 0.6), P_SASH)
	# the loops: each a flat ribbon round a tilted ellipse, out either side of the knot, puffed toward the front
	for s: float in [-1.0, 1.0]:
		b.group()
		var path := []
		var m := 18
		for i in m + 1:
			var a := TAU * float(i) / m
			var lx := 0.034 * (0.5 - 0.5 * cos(a))
			var ly := 0.017 * sin(a) * (0.6 + 0.4 * (0.5 - 0.5 * cos(a)))
			var lz := 0.009 * sin(PI * (0.5 - 0.5 * cos(a)))
			path.append(c + tg * s * (lx + 0.004) + up * (ly + 0.004 * (0.5 - 0.5 * cos(a))) + nrm * lz)
		_ribbon(b, path, nrm, func(t: float) -> float: return 0.0075 + 0.0035 * sin(PI * t), 0.0011, true)
	# the tails: from under the knot, down and out a little, cut in a V (narrowing)
	for s: float in [-1.0, 1.0]:
		b.group()
		var p0 := c - up * 0.004 + nrm * 0.002
		var tail := K.spline([p0, p0 + tg * s * 0.012 - up * 0.03 + nrm * 0.004, p0 + tg * s * 0.022 - up * 0.062 + nrm * 0.006], 10)
		_ribbon(b, tail, nrm, func(t: float) -> float: return 0.0068 * (1.0 - 0.25 * t), 0.001)
	# the knot
	b.group()
	b.blob(c + nrm * 0.004, 6, 12, func(d: Vector3) -> Vector3:
		return tg * d.x * 0.0085 + up * d.y * 0.0085 + nrm * d.z * 0.0065)


# ================================================================ the satchel (rigid on the hips)

# [its middle, out (level, from her side), across (toward her front)]
static func _bag_frame() -> Array:
	var od := Vector3(sin(BAG_TH), 0.0, cos(BAG_TH))
	var s := _skirt_base(BAG_Y, BAG_TH)
	var r := Vector2(s.x, s.z + 0.015).length()
	var c := Vector3(od.x * r, BAG_Y, od.z * r - 0.015) + od * (BAG_D + 0.02)
	var tg := Vector3.UP.cross(od).normalized()
	return [c, od, tg]


# A soft rounded pouch (a superellipsoid, puffier in front than behind), a piped rim round its mouth, the dark mouth
# itself on top (the hedgehog's body is in there), a little pearl button on its front under the rainbow patch.
static func _bag_mesh() -> ArrayMesh:
	if _cache.has("bag"):
		return _cache["bag"]
	var f := _bag_frame()
	var c: Vector3 = f[0]
	var od: Vector3 = f[1]
	var tg: Vector3 = f[2]
	var b := K.Bag.new()
	b.use(["hips"])
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BAG)
	var lat := 10
	var lon := 18
	var rows := []
	var uvs := []
	for i in lat + 1:
		var th := PI * float(i) / lat
		var row := []
		var urow := []
		for j in lon + 1:
			var ph := TAU * float(j) / lon
			var dx := sin(th) * sin(ph)
			var dy := -cos(th)
			var dz := sin(th) * cos(ph)
			var e := 0.55
			var px := signf(dx) * pow(absf(dx), e) * BAG_W
			var py := signf(dy) * pow(absf(dy), 0.7) * BAG_H
			var pz := signf(dz) * pow(absf(dz), 0.8) * BAG_D * (1.25 if dz > 0.0 else 0.7)
			# (its top pressed a little flatter and dipped, the mouth)
			if dy > 0.6:
				py -= 0.006 * smoothstep(0.6, 1.0, dy) * (1.0 - absf(dx))
			row.append(c + tg * px + Vector3.UP * py + od * pz)
			urow.append(Vector2(px / BAG_W, py / BAG_H))
		rows.append(row)
		uvs.append(urow)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, false, uvs)
	# the piped rim round its mouth
	b.group()
	b.paint(Color(Color(PALETTE["sash"]), 1.0), P_PAINT)
	var rim := []
	for j in 32:
		var a := TAU * j / 32.0
		rim.append(c + tg * cos(a) * BAG_W * 0.86 + od * sin(a) * BAG_D * (1.05 if sin(a) > 0.0 else 0.6) + Vector3.UP * (BAG_H * 0.83))
	_loop_sweep(b, rim, func(_p: Vector3) -> Vector3: return Vector3.UP, 6, func(_k: int, j: int) -> Vector2:
		var a := TAU * j / 6.0
		return Vector2(cos(a), sin(a)) * 0.0032)
	# a pearl button low on the front
	b.group()
	b.paint(Color(Color(PALETTE["pearl"]), 1.0), P_PAINT)
	var fp := c + od * (BAG_D * 1.22) - Vector3.UP * (BAG_H * 0.55)
	b.blob(fp, 5, 10, func(d: Vector3) -> Vector3: return d * 0.0042)
	_cache["bag"] = b.commit()
	return _cache["bag"]


# ================================================================ the skirt: six pastel tiers (on the coat panels)

# The skirt's base surface at height y, `th` round from her front toward her left: her own waist and hips eased out
# above them, flaring out below them into a soft bell.
static func _skirt_base(y: float, th: float) -> Vector3:
	var yf := maxf(y, F.HIP_Y)
	var p := F.torso_th(yf, th, K.curve(SK_EASE, yf), 1.0)
	var zc := -0.015
	if y < F.HIP_Y:
		var fl := FLARE * pow(F.HIP_Y - y, 1.1)
		p.x *= 1.0 + fl
		p.z = zc + (p.z - zc) * (1.0 + fl * 0.85)
	p.y = y
	return p


# Tier i at v (0 its top .. 1 its hem) round th: off the base surface by a little, growing toward its hem (each tier a
# ruffle standing out over the next), gathered into soft pleats that deepen toward the hem.
static func _tier_pt(i: int, v: float, th: float) -> Vector3:
	var y0: float = TIERS[i]
	var y1: float = float(TIERS[i + 1]) - (OVERLAP if i < TIERS.size() - 2 else 0.0)
	var y := lerpf(y0, y1, v)
	var nf := 8.0 + 1.5 * i
	var ph := 0.7 * i
	var fold := (0.006 + 0.0012 * i) * sin(th * nf + ph + 0.45 * sin(th * 3.0 + i)) * pow(v, 0.8)
	var off := 0.004 + 0.022 * pow(v, 1.5) + fold
	if v >= 0.999:
		y += 0.007 * sin(th * nf + ph + 1.2)
	var p := _skirt_base(y, th)
	var o := Vector3(p.x, 0.0, p.z + 0.015).normalized()
	return p + o * off


# The skirt's skinning: the body's at the sash, the four coat panels below (front or back by the angle round her, left
# or right by the side), as the Prismatic Seraph's coat (closed all round here: the front panels follow her thighs most
# of the way, the rest stays with her hips).
static func _skirt_w(p: Vector3) -> Dictionary:
	var dz := p.z + 0.01
	var a := absf(atan2(p.x, dz))
	var h := smoothstep(1.36, 1.04, p.y)
	var fr := smoothstep(2.05, 1.05, a)
	var sl := smoothstep(-0.22, 0.22, p.x / maxf(Vector2(p.x, dz).length(), 0.001))
	var out := {}
	var base := F.body_weights(p)
	for k in base:
		out[k] = base[k] * (1.0 - h)
	var st: Array = KR.CoatPanels.STANDINS
	out[st[0]] = h * sl * fr * FRONT_FOLLOW + 0.0001
	out[st[1]] = h * (1.0 - sl) * fr * FRONT_FOLLOW + 0.0001
	out[st[2]] = h * sl * (1.0 - fr) + 0.0001
	out[st[3]] = h * (1.0 - sl) * (1.0 - fr) + 0.0001
	out["hips"] = float(out.get("hips", 0.0)) + h * fr * (1.0 - FRONT_FOLLOW)
	return F._top4(out)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(_skirt_w)
	var cols := 60
	var nt := TIERS.size() - 1
	for i in nt:
		b.group()
		b.paint(Color(float(i) / (nt - 1), 0, 0, 1), P_SKIRT)
		var rows := []
		var uvs := []
		var nr := 6 if i > 0 else 7
		for r in nr + 1:
			var v := float(r) / nr
			var row := []
			var urow := []
			for j in cols:
				var th := TAU * j / cols
				row.append(_tier_pt(i, v, th))
				urow.append(Vector2(float(j) / cols, v))
			rows.append(row)
			uvs.append(urow)
		# (a turned-in edge at the hem, so each tier has a thickness seen from below)
		var inner := []
		var iu := []
		for j in cols:
			var p: Vector3 = rows[nr][j]
			var o := Vector3(p.x, 0.0, p.z + 0.015).normalized()
			inner.append(p - o * 0.004 + Vector3.UP * 0.012)
			iu.append(Vector2(float(j) / cols, 1.0))
		rows.append(inner)
		uvs.append(iu)
		# (closed round: repeat the first column with u 1)
		for r in rows.size():
			rows[r].append(rows[r][0])
			uvs[r].append(Vector2(1.0, (uvs[r][0] as Vector2).y))
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.015), false, uvs)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# ================================================================ legs, socks, shoes

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_LEG)
		F.leg(b, side)
		# the sock's folded-over cuff: a soft roll round the top
		b.group()
		var cuff := []
		for e in [[SOCK_Y - 0.03, 0.0008], [SOCK_Y - 0.026, 0.0035], [SOCK_Y - 0.004, 0.004], [SOCK_Y + 0.001, 0.0028], [SOCK_Y + 0.002, 0.0]]:
			var ring := []
			for j in 16:
				ring.append(F.leg_point(side, float(e[0]), TAU * j / 16.0, float(e[1])))
			cuff.append(ring)
		b.tube(cuff, false)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SHOE)
		F.foot(b, side, 0.0035)
		# the strap's pearl button on the outside of the instep
		b.group()
		b.paint(Color(Color(PALETTE["pearl"]), 1.0), P_PAINT)
		var x := F.HIP_X * side
		b.blob(Vector3(x + 0.037 * side, 0.068, 0.045), 4, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.0022, 0.0032, 0.0032))
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ her crown: the rainbow halo (rainbow_keeper_halo.gd)

static func crown(hull: PackedVector3Array) -> Node3D:
	return HALO.crown(hull)


# ================================================================ her wings: soft white feathers, rainbow tips
# (season_summer.gd's feather layout and joints, rooted where the women's wings are; her own paint)

const WING_ROOT := Vector3(0.085, 1.7, -0.14)    # (the women's: choir_cherub.gd's, season_spring.gd's)
const WING_PALETTE := {"white": "#fffcf6", "shade": "#e4dcea", "under": "#fbf6fb"}
# (season_summer.gd's rule, against her own skirt: the long inner feathers lie back over her flared skirt, WING_CLEAR
# behind it in the standing fold, never in it: the wing rides the chest, the skirt her hips and thighs)
const WING_CLEAR := 0.035
const WING_FOLD := 0.7
# (Dec 16, Ted: "can I see what she would look like if there is no white at all, and the whole thing is rainbow? It could
# be fainter towards the spine and get super rich at the tips ... or just super rich the whole way through") WING_ALL: one
# rainbow across the whole wing (false: the Dec 15 wing, white coverts); WING_FADE 0 rich all through .. 1 pale toward her
# back and the leading edge.
const WING_ALL := true
const WING_FADE := 0.6


# Summer's three wing meshes, moved back where they hang over her skirt. The push is one smooth field over the wing's
# (x, y) (each 2 cm cell the most any vertex in it needs, spread to its neighbours and blurred), so every layer of
# feathers at a place moves together and none come to lie in one plane.
static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var src: Array = SS._wing_meshes(side)
	var root := Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
	var fold := Basis(Vector3.UP, side * WING_FOLD)
	var bk := _skirt_back_grid()
	var need := PackedFloat32Array()
	need.resize(46 * 28)
	var arrs := []
	for m: ArrayMesh in src:
		var a := m.surface_get_arrays(0)
		arrs.append(a)
		for p: Vector3 in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var f := root + fold * p
			var c := _cell(f.x, f.y)
			if c < 0:
				continue
			var s := f.z - (bk[c] - WING_CLEAR)
			need[c] = maxf(need[c], s)
	_wing_field(arrs)
	# spread to the neighbours, then blur (a blur of the spread is never under what a cell needed)
	var grow := PackedFloat32Array()
	grow.resize(need.size())
	for pass_i in 2:
		var srcg := need if pass_i == 0 else grow.duplicate()
		for i in 46:
			for j in 28:
				var acc := 0.0
				var mx := 0.0
				for di in [-1, 0, 1]:
					for dj in [-1, 0, 1]:
						var ii := clampi(i + di, 0, 45)
						var jj := clampi(j + dj, 0, 27)
						mx = maxf(mx, srcg[ii * 28 + jj])
						acc += srcg[ii * 28 + jj]
				grow[i * 28 + j] = mx if pass_i == 0 else acc / 9.0
	var out := []
	for k in src.size():
		var a: Array = arrs[k]
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for vi in vs.size():
			var f := root + fold * vs[vi]
			var push := _grid_at(grow, f.x, f.y)
			if push > 0.0:
				vs[vi] += Vector3(side * sin(WING_FOLD) * push, 0.0, -cos(WING_FOLD) * push)
		a[Mesh.ARRAY_VERTEX] = vs
		var mm := ArrayMesh.new()
		var fmt: int = (src[k] as ArrayMesh).surface_get_format(0)
		mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fmt & ~Mesh.ARRAY_FORMAT_VERTEX & ~Mesh.ARRAY_FORMAT_INDEX)
		out.append(mm)
	_cache[key] = out
	return out


# (Dec 16) Where each point of the wing lies across it, into COLOR.a (Summer's 1, or 0.5 on the leading edge's feathers:
# nothing reads it): 0 on the trailing edge (every flight feather's tip) .. 1 on the leading edge, so one rainbow can run
# across the whole wing with its bands parallel to the trailing edge. A flight feather's point: its way to its own tip
# against its way back to the leading edge (exactly 0 at every tip, as the arc was). A covert or leading-edge point
# (over the flight feathers' roots): its way from the leading edge against how deep the flight feathers there reach,
# measured off them along the leading edge, so a covert's colour matches the feathers it lies on. Arrays as built, in the
# wing's own plane (Summer's units: x out, y up, WING_SCALE); moved straight back later, which changes none of this.
static func _wing_field(arrs: Array) -> void:
	var edge := PackedVector2Array()
	for i in 61:
		edge.append(SS._edge(float(i) / 60.0))
	var near := func(q: Vector2) -> Vector2:   # [way from the leading edge, where along it 0..1]
		var d := INF
		var at := 0.0
		for i in 60:
			var ab := edge[i + 1] - edge[i]
			var h := clampf((q - edge[i]).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var dd := q.distance_to(edge[i] + ab * h)
			if dd < d:
				d = dd
				at = (i + h) / 60.0
		return Vector2(d, at)
	var info := []   # per mesh, per vertex: [kind, from the edge, along, to the tip]
	var depth := PackedFloat32Array()
	var wsum := PackedFloat32Array()
	depth.resize(31)
	wsum.resize(31)
	for a: Array in arrs:
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var cu: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		var rows := []
		for vi in vs.size():
			var q := Vector2(absf(vs[vi].x), vs[vi].y) / SS.WING_SCALE
			var e: Vector2 = near.call(q)
			var kind := cu[vi * 4 + 3]
			var tip := (1.0 - uv[vi].y) * uv2[vi].y
			rows.append([kind, e.x, e.y, tip])
			if kind < 1.5:
				var bi := clampi(int(roundf(e.y * 30.0)), 0, 30)
				depth[bi] += e.x + tip
				wsum[bi] += 1.0
		info.append(rows)
	# (bins with no flight feather: the nearest one that has)
	for bi in 31:
		if wsum[bi] > 0.0:
			depth[bi] /= wsum[bi]
	for bi in 31:
		if wsum[bi] == 0.0:
			for r in 31:
				if bi - r >= 0 and wsum[bi - r] > 0.0:
					depth[bi] = depth[bi - r]
					break
				if bi + r <= 30 and wsum[bi + r] > 0.0:
					depth[bi] = depth[bi + r]
					break
	for k in arrs.size():
		var a: Array = arrs[k]
		var cols: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var rows: Array = info[k]
		for vi in cols.size():
			var r: Array = rows[vi]
			var f: float
			if float(r[0]) < 1.5:
				f = float(r[3]) / maxf(float(r[1]) + float(r[3]), 1e-4)
			else:
				var fb := clampf(float(r[2]) * 30.0, 0.0, 30.0)
				var b0 := int(fb)
				var dep := lerpf(depth[b0], depth[mini(b0 + 1, 30)], fb - b0)
				f = 1.0 - float(r[1]) / maxf(dep, 1e-4)
			var c := cols[vi]
			cols[vi] = Color(c.r, c.g, c.b, clampf(f, 0.0, 1.0))
		a[Mesh.ARRAY_COLOR] = cols


# The grid: x -0.45 .. 0.45 and y 0.9 .. 1.44, every 2 cm.
static func _cell(x: float, y: float) -> int:
	if y < 0.9 or y > 1.44 or absf(x) > 0.45:
		return -1
	return clampi(int(roundf((x + 0.45) / 0.02)), 0, 45) * 28 + clampi(int(roundf((y - 0.9) / 0.02)), 0, 27)


static func _grid_at(g: PackedFloat32Array, x: float, y: float) -> float:
	if y < 0.86 or y > 1.48:
		return 0.0
	var fx := clampf((x + 0.45) / 0.02, 0.0, 44.999)
	var fy := clampf((y - 0.9) / 0.02, 0.0, 26.999)
	var i0 := int(fx)
	var j0 := int(fy)
	var tx := fx - i0
	var ty := fy - j0
	var v := lerpf(lerpf(g[i0 * 28 + j0], g[i0 * 28 + j0 + 1], ty), lerpf(g[(i0 + 1) * 28 + j0], g[(i0 + 1) * 28 + j0 + 1], ty), tx)
	# (fading out past the grid's top and bottom, no step)
	return v * smoothstep(1.48, 1.44, y) * smoothstep(0.86, 0.9, y)


# The back of her skirt (its outermost ruffles) as z at each grid (x, y); far forward where the skirt isn't.
static func _skirt_back_grid() -> PackedFloat32Array:
	if _cache.has("skirt_back"):
		return _cache["skirt_back"]
	var g := PackedFloat32Array()
	g.resize(46 * 28)
	for j in 28:
		var y := 0.9 + 0.02 * j
		var pts := []
		for k in 97:
			var th := lerpf(PI * 0.5, PI * 1.5, k / 96.0)
			var p := _skirt_base(y, th)
			var o := Vector3(p.x, 0.0, p.z + 0.015).normalized()
			pts.append(p + o * 0.04)    # (the most a tier stands off: 0.004 + 0.022 + its fold, 0.012)
		for i in 46:
			var x := -0.45 + 0.02 * i
			var z := 10.0
			if y <= SKIRT_TOP + 0.01:
				for k in 96:
					var a: Vector3 = pts[k]
					var b2: Vector3 = pts[k + 1]
					if (a.x - x) * (b2.x - x) <= 0.0 and absf(b2.x - a.x) > 1e-6:
						z = minf(z, lerpf(a.z, b2.z, (x - a.x) / (b2.x - a.x)))
			g[i * 28 + j] = z
	_cache["skirt_back"] = g
	return g


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var pal := {}
	for k in WING_PALETTE:
		var c := Color(WING_PALETTE[k])
		pal[k + "_col"] = Vector3(c.r, c.g, c.b)
	var mat := K.material("rainbow_keeper_wing", WING_SHADER.replace("$RAINBOW", H.RAINBOW_CODE)
			.replace("$WING_ALL", "1.0" if WING_ALL else "0.0").replace("$WING_FADE", "%.3f" % WING_FADE), pal)
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var meshes: Array = _wing_meshes(side)
		var joints := [Vector3.ZERO, SS._wj(SS.G_ELBOW, side), SS._wj(SS.G_WRIST, side)]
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


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 white_col; uniform vec3 shade_col; uniform vec3 under_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

float h1(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }
$RAINBOW
const float WING_ALL = $WING_ALL;
const float WING_FADE = $WING_FADE;

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float pale = vc.g;
	float deep = vc.b;
	// (how far out along the wing, 0 her back .. 1 the tip: COLOR.r is each row's own place, season_summer.gd _vane)
	float span = kind < 0.5 ? mix(0.667, 1.0, vc.r) : (kind < 1.5 ? mix(0.65, 0.03, vc.r) : vc.r);
	bool top = FRONT_FACING;
	vec3 col = white_col;
	float av = abs(v);
	// (Dec 15, Ted: the wings "far too faded") a bright rainbow ARC across each open wing, its six bands parallel to the
	// wing's trailing edge and round its fanned tip like a rainbow drawn on it (red outermost, violet inside).
	// Dec 16 (Ted: "no white at all, and the whole thing is rainbow ... fainter towards the spine and get super rich at the
	// tips ... or just super rich the whole way through"): with WING_ALL the arc spans the whole wing, trailing edge to
	// leading edge (vc.a, _wing_field), coverts and leading edge too; WING_FADE how far it pales toward her back and the
	// leading edge (0: rich all through). Without it, the Dec 15 wing: the arc on the flight feathers, white coverts.
	// (Not the Prismatic Seraph's way: hers run along the span, red at the tips to violet at the root, with a sheen.)
	vec3 rc = white_col;
	float tint = 0.0;
	if (WING_ALL > 0.5) {
		float f = vc.a;
		// (the red and orange a touch narrower, as at the tips before; the blues and violet wider over the coverts)
		rc = rainbow(clamp(pow(max(f, 0.0), 0.85) * 1.04 - 0.02, 0.0, 1.0));
		// paler toward the leading edge and her back: f across, span along (0 at her back)
		float pale_by = WING_FADE * smoothstep(0.25, 1.0, f) * (0.55 + 0.45 * (1.0 - smoothstep(0.0, 0.6, span)));
		rc = mix(rc, vec3(1.0, 0.97, 1.0), pale_by * 0.6);
		tint = 1.0;
	} else if (kind < 1.5) {
		// (smooth from band to band: hard bands stair-stepped from feather to feather)
		float d = (1.0 - u) * len;
		rc = rainbow(clamp(d / 0.28 - 0.04, 0.0, 1.0));
		tint = 0.97 * smoothstep(0.08, 0.3, u);
	} else if (kind < 2.5) {
		// the coverts: soft white, the lowest ones with the faintest violet blush at their ends
		rc = rainbow(1.0);
		tint = smoothstep(0.6, 1.0, u) * 0.12 * (1.0 - pale);
	}
	col = mix(white_col, rc, tint);
	vec3 light = WING_ALL > 0.5 ? mix(rc, vec3(1.0), 0.4) : white_col;
	if (kind > 2.5) {
		// the leading edge: little feathers in offset scallops
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.9 + 0.12 * smoothstep(0.15, 0.5, sc), 0.97, scf);
	} else {
		if (!top) {
			// beneath: a little paler, still bright
			col = mix(col, WING_ALL > 0.5 ? light : under_col, 0.2);
		}
		// barbs sweeping out from the quill (faded where they would shimmer)
		float bph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(bph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(bph) / 6.2832));
		col *= 0.94 + 0.08 * barbs;
		// the quill: a fine pale line
		float rw = mix(0.03, 0.008, u);
		float rl = (1.0 - smoothstep(rw, rw + 2.0 * fwidth(v), av)) * (1.0 - smoothstep(0.75, 0.95, u));
		col = mix(col, light, rl * 0.6);
		// soft shading: the covered root a cool lilac grey, the vane's edge a touch darker, each feather a hair different
		col = mix(col, col * shade_col, (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.45 : 0.6));
		col *= 1.0 - 0.06 * smoothstep(0.7, 1.0, av);
		col *= 0.96 + 0.08 * h1(seed * 29.0);
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
	BACKLIGHT = pow(max(white_col, vec3(0.0)), vec3(2.2)) * 0.22;
	RIM = 0.3;
	RIM_TINT = 0.3;
}
"""


# ================================================================ the material

static func material(skin: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {"skin_col": Color(skin)}
	for k in PALETTE:
		if k != "skin":
			var c := Color(PALETTE[k])
			params[k + "_col"] = Vector3(c.r, c.g, c.b)
	return K.material("rainbow_keeper_w" + ("2" if two_sided else "") + ("n" if no_shadows else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "", ", shadows_disabled" if no_shadows else ""]) + _code(), params)


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var s := F.bone_code() + SHADER.replace("$RAINBOW", H.RAINBOW_CODE).replace("$PUFF_X1", "%.4f" % PUFF_X1).replace("$SOCK_Y", "%.4f" % SOCK_Y) \
			.replace("$SHIRT_RATE", "%.6f" % (1.0 / SHIRT_PERIOD if SHIRT_PERIOD > 0.0 else 0.0)).replace("$SHIRT_LIGHT", "%.4f" % SHIRT_LIGHT)
	_cache["code"] = s
	return s


const SHADER := """
uniform vec3 skin_col;
uniform vec3 dress_col; uniform vec3 dress_shade_col; uniform vec3 trim_col; uniform vec3 trim_dark_col;
uniform vec3 sash_col; uniform vec3 sash_dark_col;
uniform vec3 sock_col; uniform vec3 shoe_col; uniform vec3 shoe_dark_col; uniform vec3 pearl_col;
uniform vec3 bag_col; uniform vec3 bag_dark_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

const float PUFF_X1 = $PUFF_X1;
const float SOCK_Y = $SOCK_Y;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	// (Dec 15: flow) the skirt's tiers and the flutter sleeves ripple softly toward their hems, a slow wave running
	// round each (about a third of a beat a second); only ever outward along the cloth's own normal, never in onto her
	if (part > 2.5 && part < 4.5) {
		float v = UV.y;
		bool sk = part > 3.5;
		float ph = sk ? COLOR.r * 7.0 : 2.0;
		float w = 0.5 + 0.5 * sin(UV.x * 6.2832 * (sk ? 4.0 : 2.0) - TIME * 1.9 + ph);
		w = 0.7 * w + 0.3 * (0.5 + 0.5 * sin(UV.x * 6.2832 * 3.0 + TIME * 1.1 + ph * 1.7));
		VERTEX += NORMAL * (sk ? 0.0065 : 0.0055) * pow(max(v, 0.0), 1.6) * w;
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
$RAINBOW
const float SHIRT_RATE = $SHIRT_RATE;
const float SHIRT_LIGHT = $SHIRT_LIGHT;
// her rainbow as a loop, t in turns (0 cherry red .. 5/6 violet, which fades back into the red)
vec3 rainbow_loop(float t) {
	float x = fract(t) * 6.0;
	if (x < 5.0) { return rainbow(x / 5.0); }
	return mix(rainbow(1.0), rainbow(0.0), smoothstep(0.0, 1.0, x - 5.0));
}
// (Dec 16) the shirt's colour this moment, as seen: `at` turns round from cherry red, plus the time (4/6 is the azure
// her sky-blue was), a little lighter than the tiers; its shade the colour deepened (squared: rich, never muddy)
vec3 shirt(float at) { return mix(rainbow_loop(at + TIME * SHIRT_RATE), vec3(1.0), SHIRT_LIGHT); }
vec3 shirt_shade(vec3 c) { return c * c * 0.88; }

float neck_y(float th) { return 1.902 - 0.072 * exp(-(th / 0.78) * (th / 0.78)); }

vec3 skin(vec3 p) { return skin_col * (0.98 + 0.03 * n3(p * 140.0)) * bone_ao(p); }
// (up her chest and neck the skin's fill eases to her face's, as the Saint's body does: one shade tone)
vec3 skin_back(vec3 p) {
	return mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, p.y) * (1.0 - smoothstep(0.14, 0.22, abs(p.x))));
}

// cloth shading: toward its shade at turning edges and undersides, so pale cloth never blows out flat
vec3 shade(vec3 c, vec3 dark, vec3 n, vec3 view, mat4 ivm) {
	float facing = clamp(dot(n, view), 0.0, 1.0);
	vec3 wn = (ivm * vec4(n, 0.0)).xyz;
	c = mix(dark, c, 0.62 + 0.38 * pow(facing, 0.55));
	return c * (0.88 + 0.12 * smoothstep(-0.7, 0.6, wn.y));
}

// soft cotton: a fine plain weave, a few soft blotches
vec3 cotton(vec3 p, vec3 base) {
	float k = 2600.0;
	float tw = 0.5 + 0.5 * sin(p.x * k) * sin(p.y * k + p.z * k * 0.7);
	tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth(p.y * k)));
	return base * (0.965 + 0.04 * tw + 0.035 * (n3(p * 30.0) - 0.5));
}

// a little stitched rainbow with a cloud at each end: q in metres from the arc's middle (x across, y up). Returns the
// colour as seen in rgb and how much of it there is in a.
vec4 patch(vec2 q, float r0, float r1) {
	float r = length(q);
	float arc = inside(r0 - r) * inside(r - r1) * step(0.0, q.y);
	float t = clamp((r1 - r) / (r1 - r0), 0.0, 1.0);
	vec3 c = rainbow(t);
	// (stitched: fine stitches running round the arc)
	float ang = atan(q.y, q.x);
	float st = 0.5 + 0.5 * sin(ang * 120.0);
	st = mix(st, 0.5, smoothstep(0.3, 1.0, fwidth(ang * 120.0)));
	c *= 0.92 + 0.1 * st;
	// the cloud at each end: three round puffs
	float cl = 0.0;
	for (int s = -1; s <= 1; s += 2) {
		vec2 cq = vec2(abs(q.x) - (r0 + r1) * 0.5, q.y);
		if (float(s) * q.x < 0.0) { continue; }
		float k = (r1 - r0) * 0.55;
		float d = min(min(length(cq - vec2(-k * 0.75, k * 0.15)) - k * 0.6, length(cq - vec2(k * 0.75, k * 0.12)) - k * 0.62), length(cq - vec2(0.0, k * 0.55)) - k * 0.8);
		d = min(d, max(abs(cq.y + k * 0.05) - k * 0.35, abs(cq.x) - k * 1.2));
		cl = max(cl, inside(d));
	}
	c = mix(c, vec3(1.0), cl);
	return vec4(c, max(arc, cl));
}

// (Dec 15) a print of little white clouds scattered over sky-blue cotton: q in metres over the cloth, `cell` apart,
// every other row shifted, each a little jittered and sized. Returns how much cloud is there.
float clouds(vec2 q, float cell) {
	vec2 g = q / cell;
	float row = floor(g.y);
	g.x += 0.5 * mod(row, 2.0);
	vec2 id = vec2(floor(g.x), row);
	vec2 f = fract(g) - 0.5;
	f += (vec2(h3(vec3(id, 1.0)), h3(vec3(id, 2.0))) - 0.5) * 0.3;
	float k = 0.13 + 0.05 * h3(vec3(id, 3.0));
	f.x *= h3(vec3(id, 4.0)) > 0.5 ? 1.0 : -1.0;
	float d = min(min(length(f - vec2(-k * 0.8, -k * 0.1)) - k * 0.62, length(f - vec2(k * 0.8, -k * 0.15)) - k * 0.55),
			length(f - vec2(0.0, k * 0.35)) - k * 0.85);
	d = min(d, max(abs(f.y + k * 0.3) - k * 0.38, abs(f.x) - k * 1.3));
	float fw = max(fwidth(d), 1e-4);
	float cl = 1.0 - smoothstep(-fw, fw, d);
	// (faded to a soft lightening where it would shimmer far off)
	return mix(cl, 0.12, smoothstep(0.08, 0.3, fwidth(g.x)));
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.85;
	float spec = 0.3;
	float metal = 0.0;
	vec3 back = vec3(0.0);
	float rim = 0.12;
	vec3 nv = normalize(NORMAL);
	float a = vcol.a;
	vec3 skn = skin(rp);
	if (part < 0.5) {
		c = skn;
		back = skin_back(rp);
		rough = 0.55;
		spec = 0.4;
		rim = 0.2;
	} else if (part < 1.5) {
		// the bodice: sky-blue cotton printed with little white clouds, a soft dart under each breast, the stitched
		// rainbow over her waist (on a clear patch of sky); the skin above the neckline. (Dec 16) The cotton's colour fades
		// slowly round her rainbow (shirt()); the clouds stay white.
		vec3 shc = shirt(0.6667);
		vec3 dc = shc;
		float clear = 1.0 - (1.0 - smoothstep(0.07, 0.085, length(vec2(rp.x, (rp.y - 1.475) * 1.3)))) * step(0.0, rp.z);
		dc = mix(dc, vec3(1.0, 0.995, 0.985), clouds(vec2(atan(rp.x, rp.z + 0.01) * 0.13, rp.y), 0.042) * 0.92 * clear);
		c = shade(cotton(rp, dc), shirt_shade(shc), nv, VIEW, INV_VIEW_MATRIX);
		c *= 1.0 - 0.05 * band(abs(rp.x) - 0.078, 0.0012) * step(rp.y, 1.56) * step(1.43, rp.y) * step(0.0, rp.z);
		if (rp.z > 0.02 && rp.y < 1.6 && rp.y > 1.44) {
			vec4 pt = patch(vec2(rp.x, rp.y - 1.462), 0.026, 0.062);
			c = mix(c, pt.rgb * (0.9 + 0.1 * dot(c, vec3(0.33))), pt.a);
		}
		back = shc * 0.12;
		float th = atan(rp.x, rp.z);
		float sk = smoothstep(neck_y(th) - 0.0015, neck_y(th) + 0.0015, rp.y);
		if (sk > 0.0) {
			c = mix(c, skn, sk);
			back = mix(back, skin_back(rp), sk);
			rough = mix(rough, 0.55, sk);
			spec = mix(spec, 0.4, sk);
			rim = mix(rim, 0.2, sk);
		}
	} else if (part < 2.5) {
		// the arm: cotton in under the puff, bare from the sleeve's band on
		float ax = abs(rp.x);
		float sl = 1.0 - smoothstep(PUFF_X1 - 0.002, PUFF_X1 + 0.002, ax);
		vec3 shc = shirt(0.6667);
		c = mix(skn, shade(cotton(rp, shc), shirt_shade(shc), nv, VIEW, INV_VIEW_MATRIX), sl);
		back = mix(skin_back(rp), shc * 0.12, sl);
		rough = mix(0.55, 0.85, sl);
		spec = mix(0.4, 0.3, sl);
		rim = mix(0.2, 0.12, sl);
	} else if (part < 3.5) {
		// a flutter sleeve: the bodice's cloud-printed sky cotton, a soft shade in each flute, its hem bound in hot pink
		// with a row of white pin dots (as the skirt's tiers), the inside of it a shade deeper
		vec3 shc = shirt(0.6667);
		vec3 dc = mix(shc, vec3(1.0, 0.995, 0.985), clouds(vec2(UV.x * 0.36, UV.y * 0.2), 0.042) * 0.92);
		c = shade(cotton(rp * 1.3, dc), shirt_shade(shc), nv, VIEW, INV_VIEW_MATRIX);
		float flute = 0.5 + 0.5 * sin(UV.x * 6.2832 * 5.0 + 0.6 - 1.5708);
		c *= 1.0 - 0.08 * flute * smoothstep(0.2, 0.9, UV.y);
		float hem = smoothstep(0.9, 0.915, UV.y);
		vec3 bind = shade(cotton(rp * 1.4, trim_col), trim_dark_col, nv, VIEW, INV_VIEW_MATRIX);
		float du = UV.x * 64.0;
		float dt = inside(length(vec2(fract(du) - 0.5, (UV.y - 0.948) * 160.0)) - 0.24) * (1.0 - smoothstep(0.25, 0.6, fwidth(du)));
		bind = mix(bind, vec3(1.0, 0.99, 0.97), dt * 0.9);
		c = mix(c, bind, hem);
		if (!FRONT_FACING) { c *= 0.8; }
		back = mix(shc, trim_col, hem) * 0.2;
	} else if (part < 4.5) {
		// a tier of the skirt: its own pastel, cotton, a row of white pin dots along its hem, the inside of the turned
		// hem a shade deeper
		float tier = vcol.r;
		vec3 base = rainbow(tier);
		c = shade(cotton(rp, base), base * vec3(0.72, 0.68, 0.78), nv, VIEW, INV_VIEW_MATRIX);
		// (a soft shade down each pleat's valley: the normal does most of it)
		float ru = UV.x * (90.0 + 18.0 * tier * 5.0);
		float dv = (1.0 - UV.y) * 9.0;
		vec2 dc = vec2(fract(ru) - 0.5, (dv - 0.55) * 1.0);
		float dot_ = inside(length(dc) - 0.22) * step(UV.y, 0.995);
		dot_ *= 1.0 - smoothstep(0.25, 0.6, fwidth(ru));
		c = mix(c, vec3(1.0, 0.99, 0.97), dot_ * 0.9);
		if (!FRONT_FACING) { c *= 0.82; }
		back = base * 0.2;
		rim = 0.15;
	} else if (part < 5.5) {
		// lilac satin: a soft sheen along the band, deeper in its folds
		float facing = clamp(dot(nv, VIEW), 0.0, 1.0);
		c = mix(sash_dark_col, sash_col, 0.35 + 0.65 * pow(facing, 0.7));
		c *= 0.97 + 0.05 * n3(rp * 300.0);
		rough = 0.32;
		spec = 0.55;
		back = sash_col * 0.15;
		rim = 0.25;
	} else if (part < 6.5) {
		// the leg: skin, then the knee sock (fine ribs, three pastel stripes under the cuff)
		float sock = 1.0 - smoothstep(SOCK_Y - 0.001, SOCK_Y + 0.001, rp.y);
		float rib = 0.5 + 0.5 * sin(atan(rp.x - sign(rp.x) * 0.1453, rp.z) * 28.0);
		rib = mix(rib, 0.5, smoothstep(0.3, 1.0, fwidth(rib * 6.0)));
		vec3 sc = sock_col * (0.94 + 0.06 * rib);
		float yy = SOCK_Y - 0.036 - rp.y;
		if (yy > 0.0 && yy < 0.045) {
			float k = floor(yy / 0.015);
			float inb = inside(abs(fract(yy / 0.015) - 0.5) - 0.3);
			sc = mix(sc, rainbow(k == 0.0 ? 0.0 : (k == 1.0 ? 0.42 : 0.8)), inb * 0.95);
		}
		sc = shade(sc, sock_col * vec3(0.82, 0.8, 0.86), nv, VIEW, INV_VIEW_MATRIX);
		c = mix(skn, sc, sock);
		back = mix(skin_back(rp), sock_col * 0.12, sock);
		rough = mix(0.55, 0.9, sock);
		spec = mix(0.4, 0.25, sock);
		rim = mix(0.2, 0.12, sock);
	} else if (part < 7.5) {
		// the foot: a pink patent Mary-Jane (the toe and heel and sides), the sock over the instep, the strap across
		float sd = rp.x > 0.0 ? 1.0 : -1.0;
		float lx = rp.x - 0.1453 * sd;
		float edge = mix(0.05, 0.072, smoothstep(-0.02, 0.1, rp.z)) + 0.008 * smoothstep(0.03, 0.0, abs(lx));
		float topline = mix(0.062, 0.05, smoothstep(0.02, 0.09, rp.z));
		float shoe = max(1.0 - smoothstep(topline - 0.001, topline + 0.001, rp.y), smoothstep(0.075, 0.085, rp.z));
		float strap = band(rp.z - 0.042, 0.0075) * step(0.04, rp.y);
		shoe = max(shoe, strap);
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nv), 0.0)).xyz;
		float sky = smoothstep(-0.2, 0.8, rv.y);
		vec3 pat = mix(shoe_dark_col, shoe_col, 0.45 + 0.55 * sky);
		pat += vec3(1.0, 0.92, 0.95) * pow(sky, 8.0) * 0.35;
		vec3 sc = shade(sock_col, sock_col * vec3(0.82, 0.8, 0.86), nv, VIEW, INV_VIEW_MATRIX);
		c = mix(sc, pat, shoe);
		// the sole's edge
		c = mix(c, shoe_dark_col * 0.6, 1.0 - smoothstep(0.008, 0.011, rp.y));
		rough = mix(0.9, 0.18, shoe);
		spec = mix(0.25, 0.65, shoe);
		rim = 0.1;
	} else if (part < 8.5) {
		// the satchel: cream felt; a pastel rainbow and a cloud sewn on its front; the dark mouth on top
		c = shade(bag_col * (0.95 + 0.06 * n3(rp * 900.0) + 0.04 * (n3(rp * 60.0) - 0.5)), bag_dark_col, nv, VIEW, INV_VIEW_MATRIX);
		vec2 q = UV;
		vec4 pt = patch(vec2(q.x, q.y + 0.1) * vec2(0.078, 0.06), 0.02, 0.046);
		// (only on its front: UV is the same behind)
		vec3 wn = nv;
		float front = step(0.0, dot(rp.xz - vec2(0.0, -0.015), vec2(sin(-1.0), cos(-1.0))) - 0.27);
		c = mix(c, pt.rgb, pt.a * front * smoothstep(0.0, 0.3, dot(nv, VIEW) + 0.3));
		float mouth = smoothstep(0.78, 0.86, q.y) * inside(length(vec2(q.x * 1.15, 0.0)) - 0.8);
		c = mix(c, bag_dark_col * 0.25, mouth);
		back = bag_col * 0.12;
	} else if (part < 9.5) {
		// painted bits: pearls (a soft sheen), the satchel's piping
		c = vcol.rgb;
		float facing = clamp(dot(nv, VIEW), 0.0, 1.0);
		c *= 0.8 + 0.25 * pow(facing, 0.6);
		rough = 0.35;
		spec = 0.6;
		rim = 0.3;
	} else if (part < 10.5) {
		// the frill and the sleeves' bands: pink cotton, a soft shade in each ruffle
		c = shade(cotton(rp * 1.4, trim_col), trim_dark_col, nv, VIEW, INV_VIEW_MATRIX);
		back = trim_col * 0.2;
		rim = 0.2;
	} else {
		// (Dec 16) a bangle: glossy enamel in its own place round her rainbow, turning with her shirt (a step apart, so
		// the stack always reads as a little rainbow)
		c = rainbow_loop(vcol.r + TIME * SHIRT_RATE);
		float facing = clamp(dot(nv, VIEW), 0.0, 1.0);
		c *= 0.8 + 0.25 * pow(facing, 0.6);
		rough = 0.3;
		spec = 0.6;
		rim = 0.3;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
