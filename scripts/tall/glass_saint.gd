# The Stained-glass Saint (angel; the Dec 7 night pair with the Cathedral Gargoyle). A gentle young saint stepped out of a
# cathedral window, the sun still shining through her. Her head is glass_saint_head.gd (warm pale skin, green-hazel eyes,
# long wavy auburn hair); this file is everything else, built from the concept pictures' mood (tools/previews/concepts/
# saint/, reference only):
#   - a long gown of leaded jewel glass: every pane its own piece of coloured glass between dark lead cames, painted per
#     pixel in SHADER from the rest position (a 3D Voronoi cut by the surface, an integer hash, so no seams and nothing
#     swims as she moves). The bodice and fitted sleeves sapphire and azure; wide bell sleeves of ruby and rose lined
#     with amber; the skirt emerald and jade at the sides deepening to sapphire and amethyst at the back and hem, its
#     front a tall gothic lancet window of gold, amber and ivory glass framed in gold. The glass glows softly, as if
#     sunlight shines through it (emission), each pane breathing a little on its own time, and now and then a slow beam
#     of sunlight slides down her;
#   - gold tracery: a band of roundels and quatrefoils (glass in their openings) round the hem, the bell sleeves' cuffs,
#     the girdle and the neckline; a rose-window medallion clasping the girdle;
#   - whimsy: a tiny gothic lantern of coloured glass hanging from her girdle at her left hip (it hangs by gravity off the
#     hips bone and swings: HANG), glowing; her halo's petals slowly change colour, a wave of colour going round;
#   - legs in pale stockings, gold slippers (hidden by the floor-length gown until she runs or jumps);
#   - wings (wings()): articulated angel wings in span sections (Arm, Forearm, Hand, as lightkeeper.gd's) of leaded-glass
#     feathers: each feather a glowing pane (or two or three) of coloured glass in a dark lead outline, gold glass at the
#     coverts, ivory to jewel-coloured tips on the flight feathers, the leading edge a gold came;
#   - crown (crown()): a rose-window halo, a round disc of leaded glass petals glowing behind her head in a gold rim, a
#     soft corona round it.
# Her figure is tall_figure.gd's (F): the bodice IS the figure's torso (its fitted-cloth surface, painted), the sleeves
# sit on its arms by F's surface helpers and take F.rule; the gown's skirt is a long bell (as treetopper.gd's,
# narrower) on F.skirt_rule, and a GownModifier (gown_modifier.gd) shortens the legs' swing so no knee comes through.
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/glass_saint_head.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")
const NAME := "GlassSaint"
const LABEL := "Stained-glass Saint"
const ROLE := "angel"
const CROWN := "rose_window"
const CROWN_LABEL := "Rose-window halo"

# Her crouch (TallRig.crouch): a sinking curtsey, as treetopper.gd's floor-length gown. The thighs come forward only 22
# degrees, so the knees stay inside the skirt; the hips drop as far as the bent legs shorten, feet flat.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -22.0], "upperleg.r": [Vector3.RIGHT, -22.0],
		"lowerleg.l": [Vector3.RIGHT, 50.0], "lowerleg.r": [Vector3.RIGHT, 50.0],
		"foot.l": [Vector3.RIGHT, -28.0], "foot.r": [Vector3.RIGHT, -28.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.095,
}

# Colours as seen (the shaders turn them linear). Her skin is her head's (so nothing parts at the neck or wrists).
const PALETTE := {
	"skin": "#f6dccb",
	"ruby": "#d92c48", "rose": "#f27a98", "sapphire": "#2a5fd9", "azure": "#58aef2", "emerald": "#1aa860",
	"jade": "#35c4a4", "goldglass": "#f6be38", "amber": "#ef8a2a", "amethyst": "#8d55d8", "ivory": "#fff0cc",
	"lead": "#1b1920", "gold": "#e8bb52", "gold_light": "#fff2b8",
	"stockings": "#f7efe6",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_BODICE := 1.0     # the torso: glass, skin above the neckline
const P_ARM := 2.0        # the fitted sleeve (the figure's arm, painted)
const P_BELL := 3.0       # the bell sleeves: ruby glass outside, amber inside; COLOR.a 0.5 the cuff's tracery lip
const P_GOLD := 4.0       # gold; COLOR.a 1 plain, 0.5 the girdle's tracery
const P_SKIRT := 5.0
const P_STOCK := 6.0
const P_JEWEL := 7.0      # glowing glass, COLOR.rgb its colour; COLOR.a 0.5 a lantern pane (UV: a lead frame and arch)
const P_LEAD := 8.0
const P_ROSE := 9.0       # a rose window (UV: -1..1 over its face)

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	_figure()
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


# Her figure: a C cup; a soft scoop neckline (NECK_V: its lowest point, half width at the top, shape), edged in gold
# tracery.
const NECK_V := [1.712, 0.092, 2.4]


static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Saint_Body", _body_mesh(), material(skin, false))
			K.put(sk, "Saint_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Saint_Sleeves", _cloth_mesh(), material(skin, true))
			K.put(sk, "Saint_Trims", _trims_mesh(), material(skin, false))
		"lower":
			K.put(sk, "Saint_Skirt", _skirt_mesh(), material(skin, true))
			K.put(sk, "Saint_Legs", _legs_mesh(), material(skin, false))
			# (a floor-length gown: the legs keep less than half their swing, so a knee raised by the run never comes
			# through the front of the skirt, and the knees only a little of their bend (almost none of the crouched
			# creep's), or the heel kicked up behind pokes out through the back of the hem (Ted, Dec 8); nobody sees the
			# feet slide under the hem)
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			gown.set("keep", {"upperleg.l": 0.42, "upperleg.r": 0.42, "lowerleg.l": 0.28, "lowerleg.r": 0.28})
			gown.set("crouched", {"upperleg.l": 0.06, "upperleg.r": 0.06, "lowerleg.l": 0.04, "lowerleg.r": 0.04})
			sk.add_child(gown)   # (before the rig's crouch: it softens the animation's swing, not the crouch)
			var lf := _lamp_frame()
			var att := K.hang(sk, "hips", "Saint_Lantern", _lantern_mesh(), _hang_mat(skin, lf[0], lf[1], 0.7))
			# a little warm coloured light from it (it rides the hips; the lantern itself swings in the shader)
			var l := OmniLight3D.new()
			l.name = "LanternLight"
			l.light_color = Color(1.0, 0.8, 0.5)
			l.light_energy = 0.06
			l.omni_range = 0.28
			l.light_specular = 0.0
			l.light_volumetric_fog_energy = 0.0
			l.shadow_enabled = false
			l.position = (lf[2] as Vector3) + (lf[1] as Vector3) * 0.03
			(att.get_child(0) as Node3D).add_child(l)
			# (it swings in the shader, so its shadow would stay put: none)
			for mi in att.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ small tools (as tall_mage.gd's)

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


# ================================================================ the body: bodice, arms (the fitted sleeves), hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1), P_BODICE)
	# (under the girdle and the skirt the torso is never seen: coarser there, as tall_mage.gd's)
	F.torso(b, 48, 1.0, 0.0, 1.395, F.TOP_Y)
	b.group()
	F.torso(b, 20, 1.0, 0.0, F.CROTCH_Y, 1.395)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_ARM)
		F.arm(b, side, P_BODICE, 20)
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		F.hand(b, side)
	_split_bare(F.true_normals(b, b.commit(), true))
	# (Dec 14, the triangle trim: the bare skin up her neck under her head's own neck mesh is never seen in any pose: not
	# drawn. trim_hidden.gd)
	_cache["bare"] = TH.cull(_cache["bare"], func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool: return p.y > NECK_HIDDEN))
	return _cache["body"]


const THIGH_HIDDEN := 1.05     # (her stockings above this never come out from under the gown, in any pose)
const NECK_HIDDEN := 1.935     # (the head's neck mesh stands outside her skin above this: glass_saint_head.gd)


# Her bare skin (above the neckline and its tracery, round her neck and shoulders) is its own mesh, drawn with the same
# shader but taking no shadows, as her head's neck is: the jaw's shadow on it filtered into a grey dither, and next to
# the shadowless neck it drew a ring round the base of her neck. The triangles of the bodice with any corner in that
# skin or on the tracery band go to it, so where the two meshes part is just under the tracery, in the glass.
static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


static func _bare_at(p: Vector3) -> bool:
	if p.y > 1.897:
		return true
	var nl: float = NECK_V[0] + (F.NECK_Y - NECK_V[0]) * pow(minf(absf(p.x) / NECK_V[1], 1.0), NECK_V[2])
	return p.z > 0.0 and nl - p.y < 0.02


static func _split_bare(m: ArrayMesh) -> void:
	var arr := m.surface_get_arrays(0)
	var custom: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bare := PackedByteArray()
	bare.resize(custom.size() / 4)
	for i in bare.size():
		var part := custom[i * 4 + 3]
		var p := Vector3(custom[i * 4], custom[i * 4 + 1], custom[i * 4 + 2])
		bare[i] = 1 if (part > 0.5 and part < 1.5 and _bare_at(p)) else 0
	var keep := PackedInt32Array()
	var skin := PackedInt32Array()
	for t in idx.size() / 3:
		var a := idx[t * 3]
		var b := idx[t * 3 + 1]
		var c := idx[t * 3 + 2]
		if bare[a] + bare[b] + bare[c] > 0:
			skin.append_array([a, b, c])
		else:
			keep.append_array([a, b, c])
	for pair: Array in [["body", keep], ["bare", skin]]:
		arr[Mesh.ARRAY_INDEX] = pair[1]
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		_cache[pair[0]] = out


# ================================================================ the bell sleeves

const BELL_X0 := 0.54         # the bell starts here (above the elbow, a gold cord round its top)...
const BELL_X1 := 0.985        # ...and opens here, at the wrist


# How far the bell stands off the arm at x, phi (0 the arm's top, PI/2 its front, PI under it): close at its top,
# opening below the elbow into a wide bell, deeper under the arm (it hangs), in soft folds.
static func _bell_off(x: float, phi: float) -> float:
	var t := smoothstep(0.6, BELL_X1, x)
	var under := 0.5 - 0.5 * cos(phi)
	var fold := 0.005 * sin(phi * 7.0 + 0.6) * smoothstep(0.66, 0.95, x)
	return 0.0035 + 0.052 * pow(t, 1.3) * (0.75 + 0.55 * under) + fold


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
	var n := 24
	for side: float in [-1.0, 1.0]:
		# the bell: one sheet (ruby glass outside, amber glass inside: SHADER by the face's side)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_BELL)
		var rings := []
		for i in 16:
			var x := lerpf(BELL_X0, BELL_X1 + 0.012, float(i) / 15.0)
			var ring := []
			for j in n:
				ring.append(_bell_pt(side, x, TAU * j / n))
			rings.append(ring)
		b.tube(rings, false)
		# the cuff: a rolled lip of gold tracery round the opening
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_BELL)
		var lip := []
		var xe := BELL_X1 + 0.012
		for e in [[xe - 0.036, 0.0], [xe - 0.034, 0.0042], [xe - 0.004, 0.005], [xe + 0.002, 0.0026], [xe + 0.001, -0.0005]]:
			var ring := []
			for j in n:
				ring.append(_bell_pt(side, float(e[0]), TAU * j / n, float(e[1])))
			lip.append(ring)
		b.tube(lip, false)
		# a gold cord round the bell's top
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		var cord := []
		for e in [[BELL_X0 - 0.004, 0.0], [BELL_X0, 0.0042], [BELL_X0 + 0.012, 0.0048], [BELL_X0 + 0.016, 0.0]]:
			var ring := []
			for j in 20:
				ring.append(_bell_pt(side, float(e[0]), TAU * j / 20.0, float(e[1])))
			cord.append(ring)
		b.tube(cord, false)
	_cache["cloth"] = b.commit()
	return _cache["cloth"]


# ================================================================ the girdle and its rose clasp

const BELT_LO := F.WAIST_Y - 0.019
const BELT_HI := F.WAIST_Y + 0.017
const BELT_D := 0.0085


static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the girdle: a band of gold tracery at her natural waist, over the skirt's top
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_GOLD)
	var belt := []
	var segs := 64
	for yg in [[BELT_LO, 0.004], [BELT_LO + 0.003, BELT_D], [BELT_HI - 0.003, BELT_D], [BELT_HI, 0.004]]:
		belt.append(F.torso_ring(float(yg[0]), segs, float(yg[1]), 1.0))
	b.tube(belt, false)
	# the clasp: a round rose window in a gold rim at the girdle's front
	var cy := (BELT_LO + BELT_HI) * 0.5
	var cn := F.torso_normal(cy, PI * 0.5, 1.0)
	var cp := F.torso_front(cy, 0.0, BELT_D + 0.002, 1.0)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_ROSE)
	_lathe(b, cp, cn, Vector3.RIGHT, [[0.0275, 0.0], [0.0275, 0.0024], [0.022, 0.0034], [0.012, 0.0042], [0.0, 0.0045]], 28, true)
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	_torus(b, cp + cn * 0.0022, cn, 0.0285, 0.0032, 28, 6)
	# little gold beads round it, top and bottom and either side
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var up := Vector3.UP - cn * Vector3.UP.dot(cn)
		var rt := up.normalized().cross(cn)
		var q := cp + (up.normalized() * cos(a) + rt * sin(a)) * 0.036 + cn * 0.001
		b.group()
		b.blob(q, 4, 8, func(d: Vector3) -> Vector3: return d * 0.0045)
	_cache["trims"] = TH.drop_flat(b.commit())
	return _cache["trims"]


# ================================================================ the skirt and legs

# The bell below the hips: [y, half width, half depth], an A-line to the floor (narrower than the Tree-topper's ball
# gown: a window's long lancet), a little train behind. Above it the skirt is fitted: the figure's own waist and hips,
# eased out (SKIRT_EASE), so the gown follows her curves before it falls.
const SKIRT := [[0.0, 0.41, 0.35], [0.1, 0.4, 0.34], [0.3, 0.375, 0.315], [0.6, 0.345, 0.29], [0.9, 0.318, 0.265],
		[1.05, 0.3, 0.245], [1.15, 0.285, 0.225], [1.25, 0.26, 0.2]]
const SKIRT_TOP := 1.405      # just under the girdle
const SKIRT_EASE := [[1.12, 0.03], [1.25, 0.015], [1.35, 0.008], [1.42, 0.006]]
const HEM_H := 0.075          # the gold tracery round the hem


static func _sk_col(k: int) -> Array:
	return SKIRT.map(func(r): return [r[0], r[k]])


static func _skirt_pt(y: float, th: float) -> Vector3:
	var fold_k := smoothstep(1.12, 0.2, y)
	var fold := 1.0 + 0.04 * sin(th * 7.0 + 0.5 * sin(th * 3.0)) * fold_k + 0.014 * sin(th * 16.0 + 1.0) * fold_k * fold_k
	var hw := K.curve(_sk_col(1), y)
	var hd := K.curve(_sk_col(2), y)
	var bell := Vector3(sin(th) * hw * fold, y, cos(th) * hd * fold - 0.025 - 0.03 * pow(1.0 - y / 1.25, 2.0))
	if cos(th) < 0.0:
		bell.z *= 1.0 + 0.2 * smoothstep(0.7, 0.0, y) * smoothstep(0.0, -0.8, cos(th))   # the train
	var k := smoothstep(1.2, 1.0, y)
	if k >= 1.0:
		return bell
	var yf := maxf(y, F.HIP_Y)
	var fit := F.torso_th(yf, th, K.curve(SKIRT_EASE, yf), 1.0)
	fit.y = y
	return fit.lerp(bell, k)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	b.paint(Color(1, 1, 1), P_SKIRT)
	var rings := []
	var m := 60
	var rows := 36
	for i in rows + 1:
		var y := lerpf(SKIRT_TOP, 0.0, pow(float(i) / rows, 0.8))
		var ring := []
		for j in m:
			var th := TAU * j / m   # 0 = front
			var p := _skirt_pt(y, th)
			if i == rows:
				p.y = 0.01 + 0.005 * sin(th * 7.0)
			ring.append(p)
		rings.append(ring)
	# (a turned-in edge at the hem, so the gown has a thickness seen from below)
	var inner := []
	for p: Vector3 in rings[-1]:
		var d := Vector2(p.x, p.z + 0.025).normalized() * 0.008
		inner.append(Vector3(p.x - d.x, p.y + 0.02, p.z - d.y))
	rings.append(inner)
	b.tube(rings, false)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# Legs in pale stockings and little gold slippers (the figure's legs and feet): hidden by the gown until she runs.
static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_STOCK)
		F.leg(b, side)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		F.foot(b, side, 0.003)
	# (the thighs never come out from under the gown, in any pose: not drawn. trim_hidden.gd)
	_cache["legs"] = TH.cull(b.commit(), func(_c: Vector3, part: float, cs: Array) -> bool:
		return part == P_STOCK and cs.all(func(p: Vector3) -> bool: return p.y > THIGH_HIDDEN))
	return _cache["legs"]


# ================================================================ the lantern charm (rigid on the hips, HANG)

const LAMP_TH := 0.9          # round from her front toward her left


# [pivot (a ring under the girdle), outward, the lantern's middle]
static func _lamp_frame() -> Array:
	var od := Vector3(sin(LAMP_TH), 0.0, cos(LAMP_TH))
	var piv := F.torso_th(BELT_LO + 0.002, LAMP_TH, BELT_D + 0.006, 1.0)
	var yc := piv.y - 0.085
	var s := _skirt_pt(yc, LAMP_TH)
	return [piv, od, Vector3(s.x, yc, s.z) + od * 0.026]


# A tiny gothic lantern: four panes of coloured glass in lead between gold corner posts, a gold base, a pointed gold
# roof with a finial, a little chain up to the girdle.
static func _lantern_mesh() -> ArrayMesh:
	if _cache.has("lantern"):
		return _cache["lantern"]
	var f := _lamp_frame()
	var piv: Vector3 = f[0]
	var od: Vector3 = f[1]
	var c: Vector3 = f[2]
	var tg := Vector3.UP.cross(od).normalized()
	var up := Vector3.UP
	var b := K.Bag.new()
	b.use(["hips"])
	var hw := 0.0125      # the body's half width
	var y0 := -0.022
	var y1 := 0.016
	# the panes (each its own grid: UV 0..1 over it for the shader's lead and arch)
	var cols := [PALETTE["ruby"], PALETTE["sapphire"], PALETTE["emerald"], PALETTE["goldglass"]]
	for k in 4:
		var n := (od * cos(TAU * k / 4.0) + tg * sin(TAU * k / 4.0)).normalized()
		var s := up.cross(n).normalized()
		var rows := []
		for i in 4:
			var row := []
			var yy := lerpf(y0, y1, float(i) / 3.0)
			for j in 3:
				var xx := lerpf(-hw, hw, float(j) / 2.0)
				row.append(c + n * hw + s * xx + up * yy)
			rows.append(row)
		b.group()
		b.paint(Color(Color(cols[k]), 0.5), P_JEWEL)
		b.grid(rows, func(_p: Vector3) -> Vector3: return n, false)
	# the gold corner posts
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var d := (od * cos(a) + tg * sin(a)) * hw * sqrt(2.0)
		b.group()
		b.round_tube([c + d + up * (y0 - 0.002), c + d + up * (y1 + 0.002)], od, 5, func(_t: float) -> float: return 0.0018, true)
	# the base and the roof: square (four sides, turned to the panes)
	var x45 := (od + tg).normalized()
	b.group()
	_lathe(b, c, up, x45, [[0.0, y0 - 0.012], [0.008, y0 - 0.012], [0.019, y0 - 0.004], [0.0195, y0 - 0.001], [0.0177, y0]], 4)
	b.group()
	_lathe(b, c, up, x45, [[0.0177, y1], [0.0205, y1 + 0.002], [0.0195, y1 + 0.005], [0.006, y1 + 0.026], [0.0025, y1 + 0.031],
			[0.0, y1 + 0.032]], 4)
	# the finial: a gold bead and a ring, a chain of links up to the girdle
	var top := c + up * (y1 + 0.034)
	b.group()
	b.blob(top, 4, 8, func(d: Vector3) -> Vector3: return d * 0.004)
	_torus(b, top + up * 0.007, od, 0.0045, 0.0012, 10, 4)
	var links := 4
	for k in links:
		var t := (float(k) + 0.5) / links
		var p := (top + up * 0.012).lerp(piv, t)
		_torus(b, p, od if k % 2 == 0 else tg, 0.0042, 0.0011, 8, 4)
	_torus(b, piv, tg, 0.0065, 0.0014, 10, 4)
	_cache["lantern"] = TH.drop_flat(b.commit_rigid())
	return _cache["lantern"]


# ================================================================ her halo: a rose window behind her head

const ROSE_R := 0.2             # the disc's radius (head-bone metres, for a head of the usual width)
const ROSE_DROP := 0.1          # its middle this far under the top of her hair
const ROSE_BACK := 0.028        # and this far behind the back of her head


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "RoseWindowHalo"
	var top := -INF
	for p in hull:
		top = maxf(top, p.y)
	var rx := 0.0
	var zb := INF
	for p in hull:
		if absf(p.y - (top - 0.08)) < 0.012:
			rx = maxf(rx, absf(p.x))
		if p.y > top - 0.2:
			zb = minf(zb, p.z)
	if hull.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.12
		zb = -0.16
	var k := clampf(rx / 0.12, 0.7, 2.0)
	var holder := Node3D.new()
	holder.name = "Rose"
	n.set_meta("card_time", 10.3)      # (just open again)
	holder.position = Vector3(0.0, top - ROSE_DROP * k, zb - ROSE_BACK * k)
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var pal := {}
	for key in PALETTE:
		pal[key + "_col"] = Color(PALETTE[key])
	var mi := MeshInstance3D.new()
	mi.name = "Glass"
	mi.mesh = _rose_mesh()
	mi.material_override = K.material("saint_rose", ROSE_SHADER.replace("$ROSE", ROSE_CODE), pal)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	var glow := MeshInstance3D.new()
	glow.name = "Corona"
	glow.mesh = _corona_mesh()
	glow.material_override = K.material("saint_corona", CORONA_SHADER, {"glow_col": Color("#ffe2a0")})
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(glow)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.88, 0.7)
	l.light_energy = 0.3
	l.omni_range = 0.9 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = holder.position + Vector3(0, 0, -0.02)
	n.add_child(l)
	return n


# The disc: a thin lens of glass (front a touch domed, its back flat) in a rounded gold rim, facing her front (+Z),
# built about its middle. UV = its face, -1..1 (ROSE_CODE paints the window there).
static func _rose_mesh() -> ArrayMesh:
	if _cache.has("rose"):
		return _cache["rose"]
	var b := K.Bag.new()
	b.use(["head"])
	var R := ROSE_R
	var segs := 48
	b.paint(Color(1, 1, 1, 1), 0.0)
	var front := []
	for i in 9:
		var r := R * 0.94 * float(8 - i) / 8.0
		front.append([r, 0.004 + 0.006 * (1.0 - pow(r / R, 2.0))])
	b.group()
	_lathe(b, Vector3.ZERO, Vector3.BACK, Vector3.RIGHT, front, segs, true)
	b.group()
	_lathe(b, Vector3.ZERO, Vector3.BACK, Vector3.RIGHT, [[0.0, -0.003], [R * 0.94, -0.003]], segs, true)
	# the rim: gold, rounded, a little proud of the glass both sides
	b.paint(Color(1, 1, 1, 1), 1.0)
	b.group()
	_torus(b, Vector3.ZERO, Vector3.BACK, R * 0.965, 0.0105, segs, 6)
	# a ring of little gold beads round it
	for k in 16:
		var a := TAU * (k + 0.5) / 16.0
		b.group()
		b.blob(Vector3(cos(a), sin(a), 0.0) * (R + 0.012), 3, 6, func(d: Vector3) -> Vector3: return d * 0.0075)
	_cache["rose"] = TH.drop_flat(b.commit_rigid())
	return _cache["rose"]


# A soft glow round and behind the window (additive, a flat ring facing her front).
static func _corona_mesh() -> ArrayMesh:
	if _cache.has("corona"):
		return _cache["corona"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 48
	var rs := [ROSE_R * 0.7, ROSE_R * 1.0, ROSE_R * 1.25, ROSE_R * 1.6]
	for i in rs.size():
		for j in segs:
			var a := TAU * j / segs
			st.set_uv(Vector2(float(rs[i]) / ROSE_R, float(j) / segs))
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(cos(a), sin(a), 0.0) * float(rs[i]) + Vector3(0, 0, -0.006))
	for i in rs.size() - 1:
		for j in segs:
			var j2 := (j + 1) % segs
			var a := i * segs + j
			var bb := i * segs + j2
			var c := (i + 1) * segs + j2
			var d := (i + 1) * segs + j
			st.add_index(a)
			st.add_index(c)
			st.add_index(bb)
			st.add_index(a)
			st.add_index(d)
			st.add_index(c)
	_cache["corona"] = st.commit()
	return _cache["corona"]


# The rose window, for any shader that has the PALETTE's colours as uniforms: p over its face (-1..1), `t` the time.
# Twelve pointed petals round a golden heart, roundels between their tips, a gold rim; every piece leaded. Each petal's
# colour slowly gives way to the next jewel's, a wave of colour going round. And it is a rose: every 12 s the petals draw in to
# a bud one after another round the window, and it opens again petal by petal, a wave of light going out from its heart
# (rose_open, rose_light: `at` which petal, 0..1 round; r how far out). Returns the colour as seen; `lead` 1 on the cames,
# `glow` how bright the glass is there.
const ROSE_CODE := """
// how far a petal stands open: 1, 0 a bud, a little over 1 as it springs out
float rose_open(float at, float t) {
	float c = mod(t, 12.0);
	float shut = smoothstep(0.0, 0.8, c - 6.0 - at * 1.1);
	float x = clamp((c - 8.3 - at * 1.5) / 1.1, 0.0, 1.0);
	return 1.0 - shut * (1.0 - (1.0 - pow(1.0 - x, 3.0) + 0.42 * sin(PI * x) * x));
}
// the light that goes out over the glass as it opens
float rose_light(float r, float t) {
	float c = mod(t, 12.0) - 8.6;
	return smoothstep(0.0, 0.3, c) * (1.0 - smoothstep(2.2, 3.4, c)) * exp(-pow(abs((r - c * 0.5) / 0.2), 2.0));
}
vec3 jewel(int n) {
	int i = n % 6;
	return i == 0 ? ruby_col : (i == 1 ? sapphire_col : (i == 2 ? emerald_col : (i == 3 ? amethyst_col : (i == 4 ? goldglass_col : azure_col))));
}

vec3 rose_window(vec2 p, float t, out float lead, out float glow) {
	float r = length(p);
	float fw = max(fwidth(p.x) + fwidth(p.y), 1e-4) * 0.7;
	float a = atan(p.y, p.x) + t * 0.03;
	float N = 12.0;
	float sec = a / 6.28318 * N;
	float si = floor(sec);
	float sf = fract(sec) - 0.5;
	float sw = 6.28318 / N;
	float lw = 0.018;
	float d = 9.0;
	vec3 col;
	glow = 1.0;
	// the heart: an eight-rayed star of gold glass in an ivory ring
	if (r < 0.22) {
		float a8 = fract(a / 6.28318 * 8.0) - 0.5;
		float star = r - 0.15 * (0.6 + 0.4 * pow(abs(cos(a8 * 3.14159)), 6.0));
		d = min(d, abs(r - 0.22));
		d = min(d, abs(star));
		d = min(d, abs(r - 0.05));
		col = star < 0.0 ? goldglass_col * 1.08 : ivory_col;
		if (r < 0.05) { col = rose_col; }
		glow = 1.25;
	} else {
		// the petals: pointed lancets between radial cames, each split down its middle, a little roundel in each
		float open_ = rose_open(mod(si, N) / N, t);
		float tip = mix(0.3, 0.7, open_) - 0.36 * abs(sf) * mix(0.25, 1.0, open_);
		if (r < tip) {
			float x = sf * sw * r;
			d = min(d, abs(r - 0.22));
			d = min(d, abs(abs(sf) - 0.5) * sw * r);
			d = min(d, abs(r - tip) * 0.85);
			float oc = length(vec2(x, r - mix(0.2, 0.5, open_))) - 0.055 * smoothstep(0.55, 0.9, open_);
			d = min(d, abs(oc));
			if (oc > 0.0 && r > 0.27) { d = min(d, abs(x)); }
			float ph = t * 0.11 + si / N;
			int ci = int(floor(ph)) + int(mod(si, 2.0)) * 3;
			float fade = smoothstep(0.85, 1.0, fract(ph));
			vec3 pc = mix(jewel(ci), jewel(ci + 1), fade);
			col = oc < 0.0 ? ivory_col : (x < 0.0 ? pc : pc * 0.82 + 0.04);
		} else if (r < 0.9) {
			// between the tips and the rim: a roundel under each meeting of two petals, gold-amber glass round them
			float sf2 = fract(sec + 0.5) - 0.5;
			float x2 = sf2 * sw * r;
			float rd = length(vec2(x2, r - 0.79)) - 0.085;
			d = min(d, abs(r - tip) * 0.85);
			d = min(d, abs(r - 0.9));
			d = min(d, abs(rd));
			if (rd > 0.0) { d = min(d, abs(sf) * sw * r); }
			col = rd < 0.0 ? (mod(si, 2.0) < 0.5 ? emerald_col : jade_col) : (r > 0.79 ? amber_col : goldglass_col);
		} else {
			d = min(d, abs(r - 0.9));
			col = goldglass_col;
		}
	}
	lead = 1.0 - smoothstep(lw - fw, lw + fw, d);
	// (glass is brightest in the middle of each piece)
	glow *= mix(0.75, 1.1, smoothstep(lw, lw + 0.06, d));
	glow *= 1.0 + 1.5 * rose_light(r, t);
	return col;
}
"""


const ROSE_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 ruby_col; uniform vec3 rose_col; uniform vec3 sapphire_col; uniform vec3 azure_col; uniform vec3 emerald_col;
uniform vec3 jade_col; uniform vec3 goldglass_col; uniform vec3 amber_col; uniform vec3 amethyst_col; uniform vec3 ivory_col;
uniform vec3 lead_col; uniform vec3 gold_col; uniform vec3 gold_light_col; uniform vec3 skin_col; uniform vec3 stockings_col;
varying float part;
varying vec3 rp;

void vertex() {
	part = CUSTOM0.w;
	rp = CUSTOM0.xyz;
	// (it floats: the gentlest bob)
	VERTEX.y += 0.003 * sin(TIME * 1.1);
}

$ROSE

void fragment() {
	vec3 c;
	vec3 emit = vec3(0.0);
	float rough = 0.15;
	float spec = 0.6;
	float metal = 0.0;
	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	if (part < 0.5) {
		float lead;
		float glow;
		vec2 p = rp.xy / 0.188;
		vec3 g = rose_window(p, TIME, lead, glow);
		float tex = fract(sin(dot(floor(rp.xy * 900.0), vec2(12.9898, 78.233))) * 43758.5453);
		g *= 0.94 + 0.08 * tex;
		float shim = 0.9 + 0.1 * sin(TIME * 0.7 + length(p) * 9.0);
		c = mix(g * 0.6, lead_col, lead);
		emit = pow(g, vec3(2.2)) * (1.15 * glow * shim) * (1.0 - lead);
		rough = mix(0.08, 0.45, lead);
		metal = lead * 0.5;
		if (!FRONT_FACING) { emit *= 0.75; }
	} else {
		c = mix(gold_col, gold_light_col, pow(1.0 - ndv, 2.0) * 0.6);
		emit = pow(gold_col, vec3(2.2)) * 0.12;
		metal = 0.9;
		rough = 0.25;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emit;
}
"""


const CORONA_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 glow_col;
varying vec2 st;

void vertex() {
	st = UV;
	VERTEX.y += 0.003 * sin(TIME * 1.1);
}

void fragment() {
	float r = st.x;
	float a = smoothstep(0.7, 1.0, r) * pow(clamp((1.6 - r) / 0.6, 0.0, 1.0), 2.0);
	// faint rays turning slowly; as the rose opens they grow long and take the colors of its glass
	float rays = 0.75 + 0.25 * sin(st.y * 6.28318 * 24.0 + TIME * 0.4);
	float c = mod(TIME, 12.0) - 9.2;
	float burst = smoothstep(0.0, 0.8, c) * (1.0 - smoothstep(1.4, 2.8, c));
	float dim = smoothstep(6.0, 7.4, mod(TIME, 12.0)) * (1.0 - smoothstep(8.4, 9.4, mod(TIME, 12.0)));
	float long_ = smoothstep(0.7, 1.0, r) * pow(clamp((1.6 - r) / 0.6, 0.0, 1.0), 1.5) * pow(0.5 + 0.5 * sin(st.y * 6.28318 * 12.0 - TIME * 0.4), 5.0);
	vec3 tint = 0.5 + 0.5 * cos(6.28318 * (st.y * 3.0 + vec3(0.0, 0.33, 0.67)));
	vec3 lit = pow(glow_col, vec3(2.2)) * a * rays * 0.35 * (1.0 - 0.6 * dim) + pow(mix(glow_col, tint, 0.75), vec3(2.2)) * long_ * burst * 1.7;
	// (still light only added, the same in the game. Its alpha follows its brightness: at 1 the Wardrobe's card, which has no
	// background, came out with a black disc round the window. Added light counts its alpha twice there, hence the root)
	ALPHA = sqrt(clamp(max(lit.r, max(lit.g, lit.b)), 0.0001, 1.0));
	ALBEDO = lit / ALPHA;
}
"""


# ================================================================ her wings: leaded-glass feathers, in span sections

# Built as lightkeeper.gd's (read its notes): three sections for the articulated wing system, "Arm" (from the shoulder),
# its child "Forearm" (pivot at the elbow) and its child "Hand" (pivot at the wrist), each section's feathers its own
# "Feathers" mesh; the leading edge one smooth curve (_edge) wrapped in a rounded edge (_edge_tube: here a gold came);
# coverts in rows behind it, the flight feathers hanging from just behind the bones; every feather a cupped vane whose
# outline is geometry. A broad angel's wing (taller and rounder than the gull's). WING_SHADER makes each feather a
# glowing pane of glass (the flight feathers split into two or three panes) in a dark lead outline.
# COLOR = (pos along the wing, paleness near the leading edge, depth into the wing, the vane's half width there).
const WING_ROOT := Vector3(0.085, 1.70, -0.14)
const WING_SCALE := 1.24
const G_ELBOW := Vector2(0.17, 0.33)
const G_WRIST := Vector2(0.38, 0.62)
const G_HAND := Vector2(0.56, 0.6)
const T_WRIST := 2.0 / 3.0
const WL_UNIT := 0.08


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var pal := {}
	for key in PALETTE:
		pal[key + "_col"] = Color(PALETTE[key])
	var mat := K.material("saint_wing", WING_SHADER, pal)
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
	# (the wing rides the chest, the gown the hips and thighs: where the long inner feathers hang down past her waist
	# they lie back over the gown, WING_CLEAR behind it, never in it, or they slid in and out of its back as she ran
	# (Ted, Dec 8). Measured with the wing folded back as wing_motion.gd holds it (WING_FOLD: between standing, 0.55, and
	# running, 0.82) and moved straight back from there, so the fold never swings the moved feathers in across her spine
	# into the other wing. The whole thickness of the wing moves together, so the feathers keep their layers.)
	var root := Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
	var folded := root + Basis(Vector3.UP, side * WING_FOLD) * (Vector3(p.x, p.y, z) * WING_SCALE)
	var push := _gown_push(folded.x, folded.y, folded.z) / WING_SCALE
	return Vector3(p.x + side * sin(WING_FOLD) * push, p.y, p.z + z - cos(WING_FOLD) * push)


# How far a point of the wing's sheet at (x, y, z) (model space) must move back to be WING_CLEAR behind the gown:
# a soft ramp (no crease where the push begins), from a grid of the gown's back made once.
const WING_CLEAR := 0.035
const WING_FOLD := 0.7
const CLEAR_SOFT := 0.025


static func _gown_push(x: float, y: float, z: float) -> float:
	if y > 1.44 or y < 0.9:
		return 0.0
	# (x -0.45..0.45 every 2 cm, y 0.9..1.44 every 2 cm: the wing never reaches lower)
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


# The gown's back surface (z) behind the point (x, y); 1 (nothing to clear) where x is beyond its side.
static func _gown_back(x: float, y: float) -> float:
	var sd := 1.0 if x >= 0.0 else -1.0
	var lo := PI      # (x 0)
	var hi := PI - sd * PI * 0.5   # (her side)
	if absf(_skirt_pt(y, hi).x) < absf(x):
		return 1.0
	for k in 12:
		var m := (lo + hi) * 0.5
		if absf(_skirt_pt(y, m).x) < absf(x):
			lo = m
		else:
			hi = m
	return _skirt_pt(y, (lo + hi) * 0.5).z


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
		return lerpf(-1.58, -1.36, t / T_WRIST)
	return lerpf(-1.38, -0.62, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


static var _edge_pts := PackedVector2Array()


# [paleness near the leading edge, depth into the wing] at q.
static func _fields(q: Vector2) -> Vector2:
	if _edge_pts.is_empty():
		for i in 61:
			_edge_pts.append(_edge(float(i) / 60.0))
	var d := INF
	for i in 60:
		var a := _edge_pts[i]
		var ab := _edge_pts[i + 1] - a
		var h := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = minf(d, q.distance_to(a + ab * h))
	return Vector2(1.0 - smoothstep(0.015, 0.16, d), smoothstep(0.08, 0.42, d))


# One feather (as lightkeeper.gd's _vane): its half width at each point goes in COLOR.a, so the shader's lead outline
# keeps one width in metres all the way round.
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)
	var idx := []
	for u: float in us:
		var w: float
		if shape == 0:
			w = hw * (0.5 + 0.5 * smoothstep(0.0, 0.16, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.7, 0.0) / 0.3, 2.0)))
		elif shape == 1:
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.14, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.78, 0.0) / 0.22, 2.0)))
		else:
			w = hw * (0.62 + 0.38 * smoothstep(0.0, 0.3, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.5, 0.0) / 0.5, 2.0)))
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			var f := _fields(q)
			# (COLOR is stored in 8 bits: the width in units of WL_UNIT)
			b.paint(Color(pos, f.x, f.y, w * (outer if v > 0.0 else 1.0) * WING_SCALE / WL_UNIT), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz), side) * WING_SCALE, Vector2(v, u), Vector2(seed, len * WING_SCALE)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.12, 0.28, 0.44, 0.58, 0.7, 0.8, 0.88, 0.94, 0.98, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.78, 0.88, 0.95, 1.0]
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
	# ---- primaries: ten, from the hand, fanned and a little apart at their tips
	for i in 10:
		var s := float(i) / 9.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.42, -0.62, pow(s, 0.95))
		var len := lerpf(0.56, 0.74, s) - 0.06 * pow(s, 5.0)
		# (every other one a hair deeper: neighbours overlap at their edges, and each is its own colour, so where two
		# shared a depth they fought)
		var z := (0.001 + 0.007 * s) * _thick(t) + 0.0028 * float(i % 2)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.042, 0.55, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.04 * len * _thick(t), 0.03)
	# ---- secondaries and tertials: along the forearm and arm, hanging long (an angel's wing)
	for i in 19:
		var f := float(i) / 18.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.6, 0.5, smoothstep(0.0, 0.6, f)) + 0.04 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t) + 0.0028 * float(i % 2)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.05, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	# ---- coverts, above (face 1) and beneath (face -1): [row, offset behind the edge, length, half width, count, t from,
	# t to, layer depth]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.22, 0.04, 18, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.045, 0.2, 0.03, 9, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.068, 0.14, 0.035, 16, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.09, 0.03, 15, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.065, 0.024, 22, 0.0, 0.975, 0.037],
		]
		for r: Array in rows:
			if face < 0.0 and r[0] == "median":
				continue
			var cnt: int = r[4]
			for i in cnt:
				var t := lerpf(float(r[5]), float(r[6]), (float(i) + 0.5) / cnt)
				var dn := _edge_dn(t)
				var root := _edge(t) + dn * float(r[1])
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else 0.0)
				var len: float = float(r[2]) * lerpf(1.0, 0.8, smoothstep(T_WRIST, 1.0, t))
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t) - 0.0026 * float(i % 2) * face
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, 2.0,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face)
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.08 - 0.012 * i, 0.016,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 2.0, K.hash1(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(TH.drop_flat(bg.commit_rigid()))
	_cache[key] = out
	return out


# The leading edge: a gold came over the bones, one per section, slimmer toward the tip.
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
			var aw := 0.02 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.045 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				b.paint(Color(t, 1.0, 0.0, 1.0), 3.0)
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
uniform vec3 ruby_col; uniform vec3 rose_col; uniform vec3 sapphire_col; uniform vec3 azure_col; uniform vec3 emerald_col;
uniform vec3 jade_col; uniform vec3 goldglass_col; uniform vec3 amber_col; uniform vec3 amethyst_col; uniform vec3 ivory_col;
uniform vec3 lead_col; uniform vec3 gold_col; uniform vec3 gold_light_col; uniform vec3 skin_col; uniform vec3 stockings_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;
// (the feather's seed: flat, so it is the same int at every pixel; a constant varying still wobbles in its last bits
// across a triangle, and a big multiple of it flipped between neighbouring ints, pixel by pixel)
varying flat int seedv;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
	seedv = int(floor(UV2.x * 4096.0 + 0.5));
}

uvec3 pcg3(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v;
}
vec3 hi3(int a, int b, int c) { return vec3(pcg3(uvec3(ivec3(a, b, c)))) / 4294967295.0; }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float len = sl.y;
	int seed = seedv;
	float pos = vc.r;
	float pale = vc.g;
	float deep = vc.b;
	float wl = vc.a * 0.08;
	vec3 c;
	vec3 emit = vec3(0.0);
	float rough = 0.12;
	float spec = 0.65;
	float metal = 0.0;
	vec3 back = vec3(0.0);
	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	if (kind > 2.5) {
		// the leading edge: a gold came, beaded
		float bead = 0.5 + 0.5 * sin(UV.y * 220.0);
		c = mix(gold_col * 0.85, gold_light_col, pow(1.0 - ndv, 2.0) * 0.5 + 0.15 * bead);
		emit = pow(gold_col, vec3(2.2)) * 0.1;
		metal = 0.9;
		rough = 0.28;
	} else {
		// the panes along the feather: the flight feathers cut across into three (primaries) or two (secondaries), the
		// cuts gently chevroned like a feather's barbs
		float cuts = kind < 0.5 ? 3.0 : (kind < 1.5 ? 2.0 : 1.0);
		float uc = u + 0.06 * abs(v) - 0.03;
		float pi = clamp(floor(uc * cuts), 0.0, cuts - 1.0);
		vec3 h = hi3(seed, int(pi), int(kind + 0.5) + 7);
		float tp = (pi + 0.5) / cuts;
		vec3 g;
		// (Ted, Dec 14: back to the panes as they were before any green went in, Dec 10 and Dec 13 both: "I think I liked
		// those best". No emerald and no teal in the wings; the gown keeps its green.)
		if (kind > 1.5) {
			// coverts: gold glass toward the leading edge, amber and ivory deeper in
			g = h.x < 0.55 ? goldglass_col : (h.x < 0.82 ? amber_col : ivory_col);
			g = mix(g, ivory_col, deep * 0.35);
		} else if (kind > 0.5) {
			// secondaries: ivory glass at the root, deepening to sapphire, azure and emerald at the tips
			vec3 tipc = h.y < 0.6 ? azure_col : sapphire_col;
			g = mix(h.x < 0.7 ? ivory_col : goldglass_col, tipc, smoothstep(0.45, 0.85, tp) * 0.8);
		} else {
			// primaries: ivory at the root, rose and ruby to amethyst toward the wingtip
			vec3 tipc = mix(azure_col, sapphire_col, smoothstep(0.2, 0.9, pos));
			tipc = h.y < 0.2 ? amethyst_col : tipc;
			g = mix(h.x < 0.75 ? ivory_col : goldglass_col, tipc, smoothstep(0.4, 0.95, tp) * 0.85);
		}
		g *= 0.88 + 0.22 * h.z;
		// the lead: round the feather's outline, down its quill, across at each cut
		float ed = (1.0 - abs(v)) * wl;
		float td = (1.0 - u) * len * 0.5;
		float qd = kind < 1.5 ? abs(v) * wl + (u > 0.92 ? 1.0 : 0.0) : 1.0;
		float cd = 1.0;
		for (int k = 1; k < 3; k++) {
			if (float(k) < cuts) { cd = min(cd, abs(uc - float(k) / cuts) * len); }
		}
		float d = min(min(ed, td), min(qd, cd));
		float lw = kind > 1.5 ? 0.0028 : 0.0034;
		float fw = max(fwidth(d), 1e-5);
		float lead = 1.0 - smoothstep(lw - fw, lw + fw, d);
		float centre = smoothstep(lw, lw + 0.02, d);
		// seedy glass: a faint ripple through each pane, brightest in its middle
		float rph = u * len * 70.0 + v * 2.0 + h.x * 20.0;
		float rip = mix(0.5 + 0.5 * sin(rph), 0.5, smoothstep(0.2, 0.8, fwidth(rph) / 6.2832));
		g *= 0.93 + 0.1 * rip;
		float shim = 0.88 + 0.12 * sin(TIME * (0.6 + 0.5 * h.y) + h.x * 30.0 + pos * 4.0);
		c = mix(g * mix(0.38, 0.52, centre), lead_col, lead);
		emit = pow(max(g, vec3(0.0)), vec3(2.2)) * mix(0.45, 0.95, centre) * shim * (1.0 - lead);
		back = g * 0.5 * (1.0 - lead);
		rough = mix(0.1, 0.45, lead);
		// (Dec 14, Ted: "The Stained-glass Saint's wings look dull now". Since Dec 13 every angel's wings are drawn under
		// WingMotion.glow_guard, which keeps their gloss broad (roughness at least 0.62) so no highlight can flare: glass
		// that broad and this shiny caught the whole sky as a milky wash over its colours. So the panes keep little
		// specular now: under the guard their colours come through as deep as they were before it.)
		spec = mix(0.08, 0.1, lead);
		metal = lead * 0.4;
		if (!FRONT_FACING) { emit *= 0.8; }
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emit;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
}
"""


# ================================================================ the materials

static func material(skin_hex: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	return K.material("glass_saint" + ("2" if two_sided else "") + ("n" if no_shadows else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]) + _code(), params)


# The lantern: the same shader, hung from `pivot` by gravity and swinging (HANG).
static func _hang_mat(skin_hex: String, pivot: Vector3, out_dir: Vector3, phase: float) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	params["skin_col"] = Color(skin_hex)
	params["pivot"] = pivot
	params["out_dir"] = out_dir
	params["phase"] = phase
	return K.material("glass_saint_hang", "shader_type spatial;\n#define HANG\nrender_mode diffuse_burley, cull_disabled;\n" + _code(), params)


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var code := SHADER.replace("$NECKLINE", F.neckline_code()).replace("$ROSE", ROSE_CODE) \
			.replace("$BELT_LO", "%.4f" % BELT_LO).replace("$BELT_HI", "%.4f" % BELT_HI).replace("$HEM_H", "%.4f" % HEM_H)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 ruby_col; uniform vec3 rose_col; uniform vec3 sapphire_col; uniform vec3 azure_col; uniform vec3 emerald_col;
uniform vec3 jade_col; uniform vec3 goldglass_col; uniform vec3 amber_col; uniform vec3 amethyst_col; uniform vec3 ivory_col;
uniform vec3 lead_col; uniform vec3 gold_col; uniform vec3 gold_light_col; uniform vec3 stockings_col;
#ifdef HANG
uniform vec3 pivot; uniform vec3 out_dir; uniform float phase;
#endif
varying vec3 rp;
varying float part;
varying vec4 vcol;

const float BELT_LO = $BELT_LO;
const float BELT_HI = $BELT_HI;
const float HEM_H = $HEM_H;
$NECKLINE

vec3 rot(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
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
	float tw = 0.12 * sin(TIME * 1.3 + phase * 0.7);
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
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

$ROSE

// ---- an integer hash (pcg3d) and a 3D Voronoi cut by the surface: the panes
uvec3 pcg3(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v;
}
vec3 hash3i(ivec3 c, int salt) { return vec3(pcg3(uvec3(c + ivec3(salt * 7919, salt * 15401, salt * 31337)))) / 4294967295.0; }

// p in cell units: the distance to the nearest border between cells (cell units), and the cell's id. (The callers
// pass a point on an unrolled surface, (round, up, 0): a slice of the 3D cells square to the surface, so every border
// cuts the glass square and the lead keeps its width; a 3D slice through the surface smeared the lead wherever a
// border lay nearly along it.)
float voro(vec3 p, int salt, out ivec3 id) {
	vec3 ip = floor(p);
	vec3 fp = p - ip;
	ivec3 ic = ivec3(ip);
	vec3 mr = vec3(0.0);
	ivec3 mb = ivec3(0);
	float md = 8.0;
	for (int k = -1; k <= 1; k++) {
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				ivec3 b = ivec3(i, j, k);
				vec3 r = vec3(b) + 0.15 + 0.7 * hash3i(ic + b, salt) - fp;
				float d = dot(r, r);
				if (d < md) { md = d; mr = r; mb = b; }
			}
		}
	}
	md = 8.0;
	for (int k = -1; k <= 1; k++) {
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				ivec3 b = mb + ivec3(i, j, k);
				vec3 r = vec3(b) + 0.15 + 0.7 * hash3i(ic + b, salt) - fp;
				vec3 dd = r - mr;
				if (dot(dd, dd) > 1e-5) { md = min(md, dot(0.5 * (mr + r), normalize(dd))); }
			}
		}
	}
	id = ic + mb;
	return md;
}

// A slow beam of sunlight sliding down her now and then, and each pane breathing a little.
float sunbeam(vec3 p, float t) {
	float s = 2.9 - mod(t * 0.12, 4.2);
	return exp(-pow(abs((p.y - 0.35 * p.x - 0.15 * p.z - s) / 0.09), 2.0));
}

// A pane of glass: its colour g (as seen), how far into it from the lead (md, cell units) and the lead's half width
// there. Writes the albedo, its glow (linear) and the finish.
void glass(vec3 p, float t, vec3 g, float md, float lw, vec3 h, float lit, inout vec3 c, inout vec3 emit, inout float rough, inout float spec, inout float metal) {
	float fw = max(fwidth(md), 1e-5);
	float lead = 1.0 - smoothstep(lw - fw, lw + fw, md);
	float centre = smoothstep(lw, lw + 0.3, md);
	g *= 0.88 + 0.22 * h.z;
	// seedy glass: faint streaks and bubbles through it
	float tex = n3(p * vec3(170.0, 55.0, 170.0) + h * 17.0);
	g *= 0.92 + 0.14 * tex;
	float shim = 0.86 + 0.14 * sin(t * (0.45 + 0.5 * h.x) + h.y * 40.0);
	c = mix(g * mix(0.32, 0.46, centre), lead_col, lead);
	emit = pow(max(g, vec3(0.0)), vec3(2.2)) * mix(0.5, 1.05, centre) * shim * lit * (1.0 - lead);
	rough = mix(0.28, 0.45, lead);
	spec = mix(0.42, 0.3, lead);
	metal = lead * 0.45;
}

// Gold tracery in a band: p = (along, across) in band heights, across -0.5..0.5. A roundel holding a quatrefoil in each
// band height, rails top and bottom, a little pierced hole where two roundels meet. Returns the gold's coverage; k says
// which glass shows (0 in the quatrefoil, 1 round it, 2 the little holes).
float tracery(vec2 p, out float k) {
	float fw = max(fwidth(p.x) + fwidth(p.y), 1e-4) * 0.6;
	vec2 q = vec2(fract(p.x) - 0.5, p.y);
	float rail = smoothstep(0.37 - fw, 0.37 + fw, abs(p.y));
	float ring = length(q) - 0.33;
	float qf = min(min(length(q - vec2(0.12, 0.0)), length(q + vec2(0.12, 0.0))), min(length(q - vec2(0.0, 0.12)), length(q + vec2(0.0, 0.12)))) - 0.105;
	float hole = length(vec2(0.5 - abs(q.x), q.y)) - 0.075;
	float m = rail;
	m = max(m, 1.0 - smoothstep(0.04 - fw, 0.04 + fw, abs(ring)));
	m = max(m, 1.0 - smoothstep(0.03 - fw, 0.03 + fw, abs(qf)));
	m = max(m, smoothstep(-fw, fw, ring) * smoothstep(-fw, fw, hole));
	k = qf < 0.0 ? 0.0 : (ring < 0.0 ? 1.0 : 2.0);
	return clamp(m, 0.0, 1.0);
}

vec3 gold_metal(vec3 nrm, vec3 view) {
	float ndv = clamp(abs(dot(nrm, view)), 0.0, 1.0);
	return mix(gold_col * 0.9, gold_light_col, pow(1.0 - ndv, 2.5) * 0.55);
}

// The tracery's gold and glass together, written out.
void tracery_band(vec2 p, vec3 nrm, vec3 view, float lit, inout vec3 c, inout vec3 emit, inout float rough, inout float spec, inout float metal) {
	float k;
	float m = tracery(p, k);
	vec3 g = k < 0.5 ? ruby_col : (k < 1.5 ? sapphire_col : emerald_col);
	vec3 gc = g * 0.55;
	vec3 ge = pow(g, vec3(2.2)) * 0.6 * lit;
	c = mix(gc, gold_metal(nrm, view), m);
	emit = mix(ge, pow(gold_col, vec3(2.2)) * 0.06, m);
	rough = mix(0.12, 0.28, m);
	spec = mix(0.6, 0.55, m);
	metal = m * 0.88;
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.8;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float lit = 1.0 + 0.9 * sunbeam(rp, TIME);
	if (part < 0.5) {
		// hands
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
		// (up her chest and neck the skin's fill eases to her face's, so face, neck and chest share one shade tone:
		// Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
		back = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		rough = 0.55;
		spec = 0.4;
	} else if (part < 2.5) {
		// the bodice and the fitted sleeves: sapphire and azure glass, gold and emerald here and there; skin above the
		// neckline, a band of gold tracery along it
		bool body = part < 1.5;
		float nd = 1.0;
		if (body) { nd = rp.z > 0.0 ? neck_d(rp) : (1.9 - rp.y); }
		if (body && (rp.y > 1.905 || nd < 0.0)) {
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
			back = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			rough = 0.55;
			spec = 0.4;
		} else if (body && nd < 0.017) {
			float along = at2(rp.x, rp.z + 0.01) * 0.1 / 0.017;
			tracery_band(vec2(along, nd / 0.017 - 0.5), NORMAL, VIEW, lit, c, emit, rough, spec, metal);
		} else {
			ivec3 id;
			// (unrolled round her body; out past her shoulders round her arm, a came where the two meet)
			float sx = abs(rp.x) - 0.19;
			float md;
			if (sx > 0.0) {
				float aa = at2(rp.z, rp.y - 1.82);
				md = voro(vec3(abs(rp.x) / 0.055, aa * 0.06 / 0.06, 0.37), 4, id);
				md = min(md, (3.14159 - abs(aa)) * 0.06 / 0.06);
			} else {
				float ba = at2(rp.x, rp.z);
				md = voro(vec3(ba * 0.15 / 0.055, rp.y / 0.085, 0.37), 3, id);
				md = min(md, (3.14159 - abs(ba)) * 0.15 / 0.055);
			}
			md = min(md, abs(sx) / 0.055);
			vec3 h = hash3i(id, 11);
			vec3 g = h.x < 0.66 ? sapphire_col : (h.x < 0.9 ? azure_col : goldglass_col);
			glass(rp, TIME, g, md, 0.05, h, lit, c, emit, rough, spec, metal);
			c *= fold_ao(rp);
		}
	} else if (part < 3.5) {
		// the bell sleeves: ruby and rose glass outside, amber and gold glass inside; the cuff's lip gold tracery
		vec3 ac = rp - vec3(0.0, 1.82, 0.0);
		float around = at2(ac.z, ac.y);
		if (vcol.a < 0.75) {
			tracery_band(vec2(around / 6.28318 * 13.0, UV.y - 0.5), NORMAL, VIEW, lit, c, emit, rough, spec, metal);
		} else {
			ivec3 id;
			float md = voro(vec3(abs(rp.x) / 0.065, around * 0.075 / 0.06, 0.37), FRONT_FACING ? 5 : 6, id);
			md = min(md, (3.14159 - abs(around)) * 0.075 / 0.06);
			vec3 h = hash3i(id, FRONT_FACING ? 13 : 14);
			vec3 g;
			if (FRONT_FACING) {
				g = h.x < 0.68 ? ruby_col : (h.x < 0.9 ? rose_col : goldglass_col);
			} else {
				g = h.x < 0.5 ? amber_col : (h.x < 0.85 ? goldglass_col : ivory_col);
			}
			glass(rp, TIME, g, md, 0.06, h, lit, c, emit, rough, spec, metal);
			if (!FRONT_FACING) { c *= 0.8; emit *= 0.8; }
		}
	} else if (part < 4.5) {
		// gold: plain, or the girdle's tracery
		if (vcol.a < 0.75) {
			float along = at2(rp.x, rp.z) / 6.28318 * 30.0;
			tracery_band(vec2(along, (rp.y - BELT_LO) / (BELT_HI - BELT_LO) - 0.5), NORMAL, VIEW, lit, c, emit, rough, spec, metal);
		} else {
			c = gold_metal(NORMAL, VIEW) * (0.92 + 0.12 * n3(rp * 500.0));
			emit = pow(gold_col, vec3(2.2)) * 0.05;
			metal = 0.9;
			rough = 0.26;
			spec = 0.6;
		}
	} else if (part < 5.5) {
		// the skirt: emerald and jade at her sides, deepening to sapphire and amethyst behind and toward the hem; at her
		// front a tall gothic lancet of gold, amber and ivory glass framed in gold; gold tracery round the hem
		float th = at2(rp.x, rp.z + 0.025);
		float ux = th * 0.3;
		float A = 0.12;
		float ys = 0.95;
		float dl = A - abs(ux);
		if (rp.y > ys) {
			dl = min(dl, 2.0 * A - length(vec2(abs(ux) + A, rp.y - ys)));
		}
		float fwl = max(fwidth(dl), 1e-5);
		ivec3 id;
		float md = voro(vec3(th * 0.3 / 0.09, rp.y / 0.15, 0.37), 7, id);
		md = min(md, (3.14159 - abs(th)) * 0.3 / 0.09);
		vec3 h = hash3i(id, 17);
		vec3 g;
		if (dl > 0.0) {
			g = h.x < 0.5 ? goldglass_col : (h.x < 0.75 ? ivory_col : amber_col);
		} else {
			float backness = smoothstep(0.9, 2.6, abs(th));
			float low = smoothstep(0.75, 0.15, rp.y);
			float ps = clamp(-0.15 + 1.1 * backness + 0.35 * low, 0.0, 1.0);
			g = h.y < ps ? (h.x < 0.7 ? sapphire_col : (h.x < 0.9 ? azure_col : amethyst_col))
					: (h.x < 0.7 ? emerald_col : (h.x < 0.92 ? jade_col : goldglass_col));
		}
		glass(rp, TIME, g, md, 0.04, h, lit, c, emit, rough, spec, metal);
		// the lancet's frame: a gold bar between two leads
		float fr = abs(dl) - 0.0045;
		float frame = 1.0 - smoothstep(-fwl, fwl, fr);
		float frl = 1.0 - smoothstep(0.0075 - fwl, 0.0075 + fwl, abs(dl));
		c = mix(c, lead_col, frl * (1.0 - frame));
		emit *= 1.0 - frl;
		c = mix(c, gold_metal(NORMAL, VIEW), frame);
		metal = mix(metal, 0.88, frame);
		rough = mix(rough, 0.28, frame);
		// the hem's tracery
		if (rp.y < HEM_H) {
			float tk = 1.0 - smoothstep(HEM_H - 0.0015, HEM_H, rp.y);
			vec3 c2 = c; vec3 e2 = emit; float r2 = rough; float s2 = spec; float m2 = metal;
			tracery_band(vec2(th / 6.28318 * 34.0, (rp.y - 0.008) / (HEM_H - 0.008) - 0.5), NORMAL, VIEW, lit, c2, e2, r2, s2, m2);
			c = mix(c, c2, tk); emit = mix(emit, e2, tk); rough = mix(rough, r2, tk); spec = mix(spec, s2, tk); metal = mix(metal, m2, tk);
		}
		if (!FRONT_FACING) { c *= 0.55; emit *= 0.5; }
	} else if (part < 6.5) {
		// pale stockings: a fine knit
		float rib = 0.5 + 0.5 * sin(at2(rp.x - sign(rp.x) * 0.145, rp.z) * 40.0);
		c = stockings_col * (0.92 + 0.08 * rib);
		rough = 0.75;
		spec = 0.3;
	} else if (part < 7.5) {
		// glowing glass: COLOR.rgb; a lantern pane gets a lead frame and a little pointed arch
		vec3 g = vcol.rgb;
		float lead = 0.0;
		if (vcol.a < 0.75) {
			vec2 q = UV - 0.5;
			float fw = max(fwidth(q.x) + fwidth(q.y), 1e-4);
			float edge = 0.5 - max(abs(q.x), abs(q.y));
			float arch = 0.36 - length(vec2(abs(q.x) + 0.18, max(q.y - 0.05, 0.0)));
			float ad = q.y > 0.05 ? arch : 0.18 - abs(q.x);
			lead = max(1.0 - smoothstep(0.07 - fw, 0.07 + fw, edge), 1.0 - smoothstep(0.045 - fw, 0.045 + fw, abs(ad)));
		}
		float flick = 0.85 + 0.1 * sin(TIME * 7.3) + 0.05 * sin(TIME * 13.1);
		c = mix(g * 0.6, lead_col, lead);
		emit = pow(max(g, vec3(0.0)), vec3(2.2)) * 1.1 * flick * (1.0 - lead);
		rough = mix(0.1, 0.45, lead);
		spec = 0.6;
	} else if (part < 8.5) {
		c = lead_col;
		rough = 0.45;
		metal = 0.5;
		spec = 0.4;
	} else {
		// a rose window (the girdle's clasp)
		float lead;
		float glow;
		vec3 g = rose_window(UV * 1.02, TIME, lead, glow);
		c = mix(g * 0.6, lead_col, lead);
		emit = pow(max(g, vec3(0.0)), vec3(2.2)) * glow * 0.9 * (1.0 - lead);
		rough = mix(0.08, 0.45, lead);
		spec = 0.6;
		metal = lead * 0.5;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	EMISSION = emit;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
}
"""
