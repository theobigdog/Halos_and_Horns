# The Harpist (angel; Dec 22, one of the six new angels Ted asked for: "a golden lap harp" by name). A Grecian musician
# of heaven on the tall women's shared figure (tall_figure.gd, F):
#   - her head (harpist_head.gd): long wavy blonde hair swept to her right, a gold laurel band with small roses,
#     sky-blue eyes;
#   - her HARP (harpist_harp.gd, HP): a proper gold lap harp leaning on her left shoulder, the left arm round it with
#     its fist on the pillar in every gait and through a throw, the right hand at the strings (HoldHarp);
#   - an off-the-shoulder ivory gown: a draped bodice (its own cloth over the figure, gathered on the bias), a deep soft
#     fold of cloth round the neckline that carries on as a band round each upper arm, gold piping along both; a teal
#     sash from under her right arm down across to her left hip, front and back;
#   - a gold girdle with a laurel clasp, gold armlets and slim bracelets;
#   - a floor-length skirt in fine Grecian pleats (_gown_pt), a gold laurel hem, a little train; over it a teal drape
#     slung round her hips (_drape_pt), its swags gathered at a gold brooch on her left hip, one long gold-edged point
#     hanging over the left thigh;
#   - bare feet in gold sandals;
#   - white wings with coverts of gold (harpist_wings.gd), and her crown (harpist_halo.gd): "lyre_halo", a gold laurel
#     ring strung with fine strings of light.
# The skirt and the drape are skinned by F.skirt_rule and a GownModifier shortens the legs' swing (as glass_saint.gd), so
# no knee or heel comes through. The gold (piping, girdle, bands, brooch) is drawn by the harp's own material.
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/harpist_head.gd")
const HP = preload("res://scripts/tall/harpist_harp.gd")
const HALO = preload("res://scripts/tall/harpist_halo.gd")
const WINGS = preload("res://scripts/tall/harpist_wings.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")

const NAME := "Harpist"
const LABEL := "Harpist"
const ROLE := "angel"
const CROWN := "lyre_halo"
const CROWN_LABEL := "Halo of the Harpist"

# Her crouch (TallRig.crouch): a sinking curtsey, as the other floor-length gowns': the thighs come forward only 22
# degrees, so the knees stay inside the skirt; the hips drop as far as the bent legs shorten, feet flat. (She bows a
# little less than they do: her harp leans forward with her.)
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -22.0], "upperleg.r": [Vector3.RIGHT, -22.0],
		"lowerleg.l": [Vector3.RIGHT, 50.0], "lowerleg.r": [Vector3.RIGHT, 50.0],
		"foot.l": [Vector3.RIGHT, -28.0], "foot.r": [Vector3.RIGHT, -28.0],
		"spine": [Vector3.RIGHT, 12.0], "chest": [Vector3.RIGHT, 6.0], "head": [Vector3.RIGHT, -12.0],
	},
	"drop": 0.095,
}

# Colours as seen (the shaders turn them linear). Her skin is her head's (H.PALETTE).
const PALETTE := {
	"skin": "#f6d9c6",
	"ivory": "#f3e9d3", "ivory_shade": "#b89f78",
	"teal": "#1fa8a4", "teal_shade": "#0b5560", "teal_light": "#7fe0d6",
	"gold": "#f3b63e", "gold_dark": "#96611a", "gold_hi": "#fff0c0",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_TORSO := 1.0      # the figure's torso: skin above the neckline, ivory lining below
const P_IVORY := 2.0      # the bodice's cloth, the neckline's fold, the arm bands: COLOR.r how high on a fold
const P_TEAL := 3.0       # the sash and the drape: COLOR.r the fold; UV2 (off its lower edge, along it), COLOR.g 1 the drape
const P_SKIRT := 4.0      # COLOR.r the pleat; UV2.y round it
const P_FOOT := 5.0

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(NL_MID, 0.15, 1.0, _front_line, SPAN)


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	_figure()
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Harpist_Body", _body_mesh(), material(skin, false))
			# (the skin above the neckline takes no shadows, as her head's neck: sun_priestess.gd)
			K.put(sk, "Harpist_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Harpist_Bodice", _bodice_mesh(), material(skin, true))
			K.put(sk, "Harpist_Gold", _gold_mesh(), HP.material())
			K.put(sk, "Harpist_Harp", HP.mesh(), HP.material())
			K.put(sk, "Harpist_Strings", HP.string_mesh(), HP.material()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sk.add_child(HP.hold())   # (after the animation, before the rig's crouch)
		"lower":
			K.put(sk, "Harpist_Skirt", _skirt_mesh(), material(skin, true))
			K.put(sk, "Harpist_Drape", _drape_mesh(), material(skin, true))
			K.put(sk, "Harpist_Brooch", _brooch_mesh(), HP.material())
			K.put(sk, "Harpist_Legs", _legs_mesh(), material(skin, false))
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			gown.set("keep", {"upperleg.l": 0.4, "upperleg.r": 0.4, "lowerleg.l": 0.26, "lowerleg.r": 0.26})
			gown.set("crouched", {"upperleg.l": 0.06, "upperleg.r": 0.06, "lowerleg.l": 0.04, "lowerleg.r": 0.04})
			sk.add_child(gown)


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HALO.crown(hull_pts)


static func wings(skin := "") -> Node3D:
	return WINGS.wings(skin)


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _ang(a: float) -> float:
	return wrapf(a, -PI, PI)


# ================================================================ the neckline and the body under the cloth

# Off the shoulder: nearly straight across her bust, a breath lower at her middle, level under the arms and behind.
const NL_MID := 1.69
const NL_BACK := 1.698
const SPAN := 0.03


static func _neck_line(x: float, z: float) -> float:
	var ax := absf(x)
	var nf := NL_MID + 0.013 * smoothstep(0.0, 0.085, ax) - 0.011 * smoothstep(0.11, 0.18, ax)
	return lerpf(NL_BACK, nf, smoothstep(-0.03, 0.05, z))


static func _front_line(ax: float) -> float:
	return _neck_line(ax, 0.1)


static func _line_at(a: float) -> float:
	var p := F.torso_point(NL_MID, a, 1.0)
	return _neck_line(p.x, p.z)


static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1), P_TORSO)
	F.torso(b, 48, 1.0, 0.0, 1.42, F.TOP_Y)
	b.group()
	F.torso(b, 20, 1.0, 0.0, F.CROTCH_Y, 1.42)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		F.arm(b, side, P_TORSO, 16)
	b.paint(Color(1, 1, 1), P_SKIN)
	HP.hands(b)
	var both := _split_bare(F.true_normals(b, b.commit(), true))
	# (the figure under the bodice's own cloth is never seen)
	_cache["body"] = TH.cull(both[0], func(_c: Vector3, part: float, cs: Array) -> bool:
		return part == P_TORSO and cs.all(func(p: Vector3) -> bool: return p.y > 1.43 and p.y < 1.665))
	_cache["bare"] = TH.cull(both[1], func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool: return p.y > 1.935))
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


# The skin above her neckline apart from the rest (sun_priestess.gd's, for this line): [the rest, the bare skin].
static func _split_bare(m: ArrayMesh) -> Array:
	var arr := m.surface_get_arrays(0)
	var custom: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bare := PackedByteArray()
	bare.resize(custom.size() / 4)
	for i in bare.size():
		var p := Vector3(custom[i * 4], custom[i * 4 + 1], custom[i * 4 + 2])
		var front := p.z > 0.04 and _neck_line(p.x, p.z) - p.y < 0.012
		bare[i] = 1 if absf(custom[i * 4 + 3] - P_TORSO) < 0.5 and (p.y > 1.897 or front) else 0
	var keep := PackedInt32Array()
	var skin := PackedInt32Array()
	for t in idx.size() / 3:
		var tri := PackedInt32Array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
		if bare[tri[0]] + bare[tri[1]] + bare[tri[2]] > 0:
			skin.append_array(tri)
		else:
			keep.append_array(tri)
	var out := []
	for list: PackedInt32Array in [keep, skin]:
		arr[Mesh.ARRAY_INDEX] = list
		var mm := ArrayMesh.new()
		mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.append(mm)
	return out


# ================================================================ the bodice, its fold and the arm bands, the sash

# A grid with its own fold heights: rows of [point, fold 0..1, UV2, COLOR.g].
static func _cloth(b, rows: Array, part: float, out: Callable, wrapped := true) -> void:
	b.group()
	var ids := []
	for row: Array in rows:
		var r := []
		for e: Array in row:
			b.paint(Color(e[1], e[3], 0.0), part)
			r.append(b.add(e[0], Vector2(float(r.size()) / row.size(), float(ids.size()) / (rows.size() - 1)), e[2]))
		if wrapped:
			# (its first column again: what is painted along the cloth would else run all the way back in one quad)
			var e: Array = row[0]
			b.paint(Color(e[1], e[3], 0.0), part)
			r.append(b.add(e[0], Vector2(1.0, float(ids.size()) / (rows.size() - 1)), e[4] if e.size() > 4 else e[2]))
		ids.append(r)
	var n: int = rows[0].size()
	for i in rows.size() - 1:
		for j in (n if wrapped else n - 1):
			var j2 := j + 1
			var o: Vector3 = out.call((b.v[ids[i][j]] + b.v[ids[i + 1][j2]]) * 0.5, i, j)
			b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
			b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


# A point `d` out from her, as cloth lies: straight out from her middle, and drawn straight over the hollows (under her
# bust, down her sides) instead of being pressed into them.
static func _over_at(y: float, a: float, d: float) -> Vector3:
	var p := F.torso_point(y, a, 1.0)
	var q := Vector2(p.x, p.z)
	var r0 := q.length()
	var up := F.torso_point(minf(y + 0.03, 1.72), a, 1.0)
	var dn := F.torso_point(y - 0.03, a, 1.0)
	var r1 := Vector2(up.x, up.z).length()
	var r2 := Vector2(dn.x, dn.z).length()
	q = q / r0 * (maxf(r0, (r0 + r1 + r2) / 3.0) + d)
	return Vector3(q.x, y, q.y)


const BODICE_LO := 1.4
# the neckline's fold: [up from the line, out from her], from inside its top, over and down to its free edge, turned in
const FOLD := [[0.001, 0.0015], [0.006, 0.006], [0.0055, 0.0125], [-0.004, 0.0185], [-0.018, 0.0225], [-0.033, 0.0235], [-0.047, 0.0215],
		[-0.0535, 0.0185], [-0.0545, 0.0145], [-0.05, 0.012]]


static func _fold_pt(a: float, up: float, d: float) -> Vector3:
	# (it hangs fuller in front and behind than under her arms, in a few soft uneven swags)
	var k := lerpf(0.42, 1.0, smoothstep(0.05, 0.6, absf(sin(a))))
	var wv := 0.6 * sin(a * 7.0 + 1.6 * sin(a * 2.0)) + 0.4 * sin(a * 12.0 + 1.0)
	var low := smoothstep(0.0, -0.05, up)
	return _over_at(_line_at(a) + up + 0.0055 * low * wv, a, maxf(d * k + 0.0035 * wv * low, 0.0085 if d > 0.01 else 0.001))
const SASH_N := 64


# The sash's middle and half width at a (F's way round: 0 her left, PI / 2 her front).
static func _sash_at(a: float) -> Vector2:
	return Vector2(1.555 - 0.1 * cos(a), 0.041 + 0.006 * cos(a))


static func _bodice_mesh() -> ArrayMesh:
	if _cache.has("bodice"):
		return _cache["bodice"]
	var b := K.Bag.new()
	b.use(F.rule())
	var n := 72
	var radial := func(p: Vector3, _i: int, _j: int) -> Vector3: return Vector3(p.x, 0.0, p.z)
	# ---- the bodice: smooth cloth; its gathers, on the bias as the sash runs, are the shader's (COLOR.g 1)
	var rows := []
	for i in 9:
		var v := float(i) / 8.0
		var row := []
		for j in n:
			var a := TAU * j / n
			row.append([_over_at(lerpf(_line_at(a) - 0.008, BODICE_LO, v), a, 0.0055), 1.0, Vector2.ZERO, 1.0])
		rows.append(row)
	_cloth(b, rows, P_IVORY, radial)
	# ---- the deep soft fold round the neckline, its lower edge free
	rows = []
	for e: Array in FOLD:
		var row := []
		for j in n:
			row.append([_fold_pt(TAU * j / n, float(e[0]), float(e[1])), 1.0, Vector2.ZERO, 0.5])
		rows.append(row)
	_cloth(b, rows, P_IVORY, radial)
	# ---- the bands round her upper arms (the same fold, carried on off the shoulder)
	for side: float in [-1.0, 1.0]:
		rows = []
		for e: Array in BAND:
			var row := []
			for j in 22:
				var phi := TAU * j / 22.0
				row.append([_band_pt(side, phi, float(e[0]), float(e[1])), 1.0, Vector2.ZERO, 0.5])
			rows.append(row)
		_cloth(b, rows, P_IVORY, func(p: Vector3, _i: int, _j: int) -> Vector3: return p - F.arm_center(side, absf(p.x)))
	# ---- the sash
	rows = []
	var sn := 8
	for i in sn + 4:
		var row := []
		for j in SASH_N:
			var a := TAU * j / SASH_N
			var c := _sash_at(a)
			var v := clampf(float(i - 2) / (sn - 1), 0.0, 1.0) * 2.0 - 1.0
			var y := c.x - c.y * v
			# (its upper edge stays under the neckline's fold; near the girdle it lies flat, to go in under it)
			y = minf(y, _line_at(a) - 0.02 - 0.004 * (v + 1.0))
			var flat := smoothstep(1.41, 1.47, y)
			var f := pow(0.5 + 0.5 * cos(TAU * (v * 1.25 + 0.12 * sin(a * 3.0))), 0.8)
			var d := 0.0118 + (0.0035 + 0.0055 * f) * flat
			if i < 1 or i > sn + 2:
				d = 0.0085
				y += 0.003 * signf(v)
			elif i < 2 or i > sn + 1:
				d = 0.0095
			row.append([_over_at(y, a, d), f, Vector2((v + 1.0) * c.y, (1.0 - v) * c.y), 0.0])
		rows.append(row)
	_cloth(b, rows, P_TEAL, radial)
	# (the bodice well under the sash is never seen)
	_cache["bodice"] = TH.cull(b.commit(), func(_c: Vector3, part: float, cs: Array) -> bool:
		return part == P_IVORY and cs.all(func(p: Vector3) -> bool:
			var a := atan2(p.z, p.x)
			var c := _sash_at(a)
			return absf(p.x) < 0.24 and absf(p.y - c.x) < c.y - 0.02 and p.y < _line_at(a) - 0.066))
	return _cache["bodice"]


# A band's profile: [along it (-1 its shoulder edge .. 1 its elbow edge), off the arm].
const BAND := [[-0.86, 0.002], [-0.98, 0.0055], [-0.97, 0.0115], [-0.7, 0.0165], [-0.2, 0.02], [0.35, 0.0205], [0.8, 0.018],
		[0.99, 0.0145], [1.0, 0.009], [0.86, 0.004]]


static func _band_pt(side: float, phi: float, s: float, d: float) -> Vector3:
	var x := 0.358 + 0.036 * s + 0.012 * cos(phi)
	return F.arm_point(side, x, phi, d + (0.0018 * sin(phi * 8.0 + 0.8 * side) if d > 0.01 else 0.0))


# ================================================================ her gold: piping, girdle, armlets, bracelets

static func _loop(b, pts: Array, r: float, up := Vector3.UP) -> void:
	pts.append(pts[0])
	pts.append(pts[1])
	b.group()
	b.round_tube(pts, up, 3, func(_t: float) -> float: return r, false)


const ARMLET := [[0.0, 0.0012], [0.002, 0.0056], [0.007, 0.0074], [0.012, 0.0056], [0.0145, 0.0044], [0.029, 0.0044],
		[0.0315, 0.0056], [0.0365, 0.0074], [0.0415, 0.0056], [0.0435, 0.0012]]
const BRACELET := [[0.0, 0.001], [0.001, 0.0045], [0.0045, 0.0062], [0.008, 0.0045], [0.0095, 0.003], [0.011, 0.0045],
		[0.0145, 0.0062], [0.018, 0.0045], [0.019, 0.001]]
const GIRDLE := [[1.3885, 0.003], [1.389, 0.0165], [1.3935, 0.0205], [1.399, 0.0185], [1.402, 0.0165], [1.413, 0.0178], [1.424, 0.0165],
		[1.427, 0.0185], [1.4325, 0.0205], [1.437, 0.0165], [1.4375, 0.003]]


static func _gold_mesh() -> ArrayMesh:
	if _cache.has("gold"):
		return _cache["gold"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1, 1), HP.P_GOLD)
	# piping along the neckline's fold: its top, and its free lower edge
	for e: Array in [[0.0065, 0.0095, 0.0028], [-0.0545, 0.0168, 0.0028]]:
		var pts := []
		for j in 48:
			pts.append(_fold_pt(TAU * j / 48.0, float(e[0]), float(e[1])))
		_loop(b, pts, float(e[2]))
	for side: float in [-1.0, 1.0]:
		for e: Array in [[-0.99, 0.009], [1.01, 0.0125]]:
			var pts := []
			for j in 22:
				pts.append(_band_pt(side, TAU * j / 22.0, float(e[0]), float(e[1])))
			_loop(b, pts, 0.003, Vector3.RIGHT)
		for r: Array in [[0.462, ARMLET, 16], [0.936, BRACELET, 12]]:
			b.group()
			var rings := []
			for e: Array in r[1]:
				var ring := []
				for j in int(r[2]):
					ring.append(F.arm_point(side, float(r[0]) + float(e[0]), TAU * j / int(r[2]), float(e[1])))
				rings.append(ring)
			b.tube(rings, false)
	# the girdle
	b.group()
	var gr := []
	for e: Array in GIRDLE:
		gr.append(F.torso_ring(float(e[0]), 32, float(e[1]), 1.0))
	b.tube(gr, false)
	# its clasp: a teal stone in a wreath of laurel
	var cn := F.torso_normal(1.413, PI * 0.5, 1.0)
	_wreath(b, F.torso_front(1.413, 0.0, 0.0185, 1.0), cn, 0.0145)
	_cache["gold"] = TH.drop_flat(b.commit())
	return _cache["gold"]


static func _wreath(b, c: Vector3, n: Vector3, r: float) -> void:
	var ax := Vector3.UP.cross(n).normalized()
	var ay := n.cross(ax).normalized()
	for k in 14:
		var up := k % 2 == 0
		for sd: float in [-1.0, 1.0]:
			if k >= 7:
				continue
			var a := -PI * 0.5 + sd * lerpf(0.25, 2.75, k / 6.0)
			var out := ax * cos(a) + ay * sin(a)
			var tn := (-ax * sin(a) + ay * cos(a)) * sd
			b.paint(Color(1, 1, 1, 1), HP.P_GOLD)
			H.leaf(b, c + out * r * 1.35 + n * (0.0015 if up else 0.0), tn * 0.8 + out * (0.75 if up else 0.2) + n * 0.12, n, r * 1.35, r * 0.3, 0.1)
	HP._boss(b, c, n, r)


# ================================================================ the skirt: fine Grecian pleats to the floor

const SKIRT := [[0.0, 0.385, 0.345], [0.1, 0.372, 0.332], [0.3, 0.35, 0.308], [0.6, 0.324, 0.28], [0.9, 0.303, 0.253],
		[1.05, 0.29, 0.238], [1.15, 0.28, 0.222], [1.25, 0.26, 0.2]]
const SKIRT_TOP := 1.405
const SKIRT_EASE := [[1.12, 0.026], [1.25, 0.013], [1.35, 0.007], [1.42, 0.005]]
const PLEATS := 22
const SK_COLS := 100


# The pleats: 0 in the valley .. 1 on the crown.
static func _pleat(y: float, th: float) -> float:
	var ph := th * PLEATS + 0.9 * sin(th * 3.0 + 0.6) + 0.5 * sin(th * 5.0 + y * 3.0)
	return pow(0.5 + 0.5 * cos(ph), 0.75)


static func _gown_pt(y: float, th: float, extra := 0.0, pleats := true) -> Vector3:
	var amp := lerpf(0.003, 0.0185, smoothstep(1.35, 0.1, y))
	# (a few broad falls under the fine pleats)
	var fall := 0.012 * smoothstep(1.0, 0.1, y) * sin(th * 6.0 + 0.7 * sin(th * 2.0))
	var out := extra + fall + (amp * _pleat(y, th) if pleats else amp)
	var hw := K.curve(SKIRT.map(func(r): return [r[0], r[1]]), y) + out
	var hd := K.curve(SKIRT.map(func(r): return [r[0], r[2]]), y) + out
	var bell := Vector3(sin(th) * hw, y, cos(th) * hd - 0.025 - 0.03 * pow(maxf(1.0 - y / 1.25, 0.0), 2.0))
	if cos(th) < 0.0:
		bell.z *= 1.0 + 0.24 * smoothstep(0.7, 0.0, y) * smoothstep(0.0, -0.8, cos(th))   # the train
	var k := smoothstep(1.2, 1.0, y)
	if k >= 1.0:
		return bell
	var yf := maxf(y, F.HIP_Y)
	var fit := F.torso_th(yf, th, K.curve(SKIRT_EASE, yf) + out, 1.0)
	fit.y = y
	return fit.lerp(bell, k)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	var rows := []
	var n_rows := 18
	for i in n_rows + 3:
		var row := []
		var y := lerpf(SKIRT_TOP, 0.012, pow(minf(float(i) / n_rows, 1.0), 0.9))
		for j in SK_COLS:
			var th := TAU * j / SK_COLS
			var p := _gown_pt(y, th)
			if i > n_rows:
				# (the hem turned in: the cloth has a thickness)
				p = _gown_pt(y, th, -0.006 if i == n_rows + 1 else -0.008)
				p.y += 0.001 if i == n_rows + 1 else 0.022
			row.append([p, _pleat(y, th), Vector2(y, th), 0.0, Vector2(y, TAU)])
		rows.append(row)
	_cloth(b, rows, P_SKIRT, func(p: Vector3, i: int, _j: int) -> Vector3: return Vector3(p.x, 0.0, p.z) if i != n_rows else Vector3.DOWN)
	# (well under the teal drape the skirt is never seen)
	_cache["skirt"] = TH.cull(b.commit(), func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool:
			var th := atan2(p.x, p.z)
			return p.y < _drape_top(th) - 0.022 and p.y > _drape_lo(th) + 0.06))
	return _cache["skirt"]


# ================================================================ the teal drape slung round her hips

const BROOCH_TH := 0.95


static func _drape_top(th: float) -> float:
	return 1.326 + 0.046 * sin(th + 0.25)


static func _drape_lo(th: float) -> float:
	var w := _ang(th - 0.6)
	return 1.065 - 0.47 * exp(-pow(absf(w) / 0.66, 2.2)) - 0.12 * g(_ang(th + 2.5), 0.75)


# v 0 its top edge .. 1 its hem.
static func _drape_y(v: float, th: float) -> float:
	return lerpf(_drape_top(th), _drape_lo(th), v)


static func _drape_fold(v: float, th: float) -> float:
	# swags: they follow its two edges, so they fan out from where it is narrow and gathered; low on the long point they
	# give way to soft upright falls
	var sw := pow(0.5 + 0.5 * cos(TAU * (4.6 * pow(v, 0.8) + 0.16 * sin(th * 2.0 + 0.5))), 0.8)
	var up := 0.5 + 0.5 * cos(th * 15.0 + 2.0 * v)
	return lerpf(sw, up, smoothstep(0.45, 0.85, v) * smoothstep(1.3, 0.6, absf(_ang(th - 0.6))))


static func _drape_pt(v: float, th: float, extra := 0.0) -> Vector3:
	var y := _drape_y(v, th)
	var amp := 0.013 * (1.0 - 0.35 * v)
	var d := 0.0115 + 0.013 * g(v - 0.03, 0.06) + amp * _drape_fold(v, th) + extra
	return _gown_pt(y, th, d, false)


static func _drape_mesh() -> ArrayMesh:
	if _cache.has("drape"):
		return _cache["drape"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	var n := 72
	var nv := 18
	# how far along the hem each column is, and how steep the hem is there
	var along := [0.0]
	var cosine := []
	for j in n + 1:
		var th := TAU * j / n
		var p := _drape_pt(1.0, th)
		var q := _drape_pt(1.0, th + TAU / n)
		along.append(float(along[-1]) + p.distance_to(q))
		cosine.append(Vector2(p.x - q.x, p.z - q.z).length() / maxf(p.distance_to(q), 1e-5))
	# (a whole number of the border's leaf pairs, so the laurel meets itself)
	var cell := 0.034 * 1.15
	var fit: float = roundf(along[n] / cell) * cell / along[n]
	for j in n + 1:
		along[j] *= fit
	var rows := []
	for i in nv + 5:
		var row := []
		var v := clampf(float(i - 2) / nv, 0.0, 1.0)
		for j in n:
			var th := TAU * j / n
			var p := _drape_pt(v, th)
			if i == 0:
				p = _drape_pt(v, th, -0.034) - Vector3(0, 0.012, 0)      # (its top edge rolled in to the skirt)
			elif i == 1:
				p = _drape_pt(v, th, -0.012) + Vector3(0, 0.003, 0)
			elif i == nv + 3:
				p = _drape_pt(v, th, -0.0055) + Vector3(0, 0.0005, 0)
			elif i == nv + 4:
				p = _drape_pt(v, th, -0.007) + Vector3(0, 0.02, 0)
			var off := (_drape_y(v, th) - _drape_lo(th)) * float(cosine[j])
			row.append([p, _drape_fold(v, th), Vector2(off, along[j]), 1.0, Vector2(off, along[n])])
		rows.append(row)
	_cloth(b, rows, P_TEAL, func(p: Vector3, i: int, _j: int) -> Vector3: return Vector3(p.x, 0.0, p.z) if i != nv + 2 else Vector3.DOWN)
	_cache["drape"] = b.commit()
	return _cache["drape"]


# The gold brooch on her left hip where the drape is caught up, and its gold cord round the top edge.
static func _brooch_mesh() -> ArrayMesh:
	if _cache.has("brooch"):
		return _cache["brooch"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	var c := _drape_pt(0.06, BROOCH_TH, 0.004)
	var n := Vector3(sin(BROOCH_TH), 0.1, cos(BROOCH_TH)).normalized()
	_wreath(b, c, n, 0.0165)
	_cache["brooch"] = TH.drop_flat(b.commit())
	return _cache["brooch"]


# The furthest the lower half stands out at (y, th): what the wings must clear.
static func outer_pt(y: float, th: float) -> Vector3:
	var top := _drape_top(th)
	var lo := _drape_lo(th)
	var on := smoothstep(lo - 0.02, lo + 0.01, y) * smoothstep(top + 0.02, top, y)
	return _gown_pt(y, th, 0.03 * on, false)


# ================================================================ legs and sandals

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		F.leg(b, side)
		b.group()
		b.paint(Color(1, 1, 1), P_FOOT)
		F.foot(b, side)
	_cache["legs"] = TH.cull(b.commit(), func(_c: Vector3, part: float, cs: Array) -> bool:
		return part == P_SKIN and cs.all(func(p: Vector3) -> bool: return p.y > 0.42))
	return _cache["legs"]


# ================================================================ the cloth's and the skin's material

static func material(skin_hex: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	# (the skin sent just as her head's shader gets it, so the two are one tone)
	params["skin_col"] = Color(skin_hex)
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]
	if not _cache.has("code"):
		_cache["code"] = "const float NL_MID = %.4f;\nconst float NL_BACK = %.4f;\n" % [NL_MID, NL_BACK] + F.neckline_code() + SHADER
	return K.material("harpist" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + str(_cache["code"]), params)


const SHADER := """
uniform vec3 skin_col; uniform vec3 ivory_col; uniform vec3 ivory_shade_col;
uniform vec3 teal_col; uniform vec3 teal_shade_col; uniform vec3 teal_light_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	// the skirt and the drape stir a little: slow swells round them, only ever outward
	float hang = part > 3.5 && part < 4.5 ? smoothstep(1.0, 0.1, rp.y) : ((part > 2.5 && part < 3.5) ? COLOR.g * smoothstep(1.2, 0.5, rp.y) : 0.0);
	if (hang > 0.0) {
		float a = atan(rp.x, rp.z);
		float w = 0.6 * sin(TIME * 0.8 + rp.y * 6.0 + a * 2.0) + 0.4 * sin(TIME * 1.21 - rp.y * 9.0 + a * 3.0 + 1.3);
		VERTEX += NORMAL * (0.5 + 0.5 * w) * 0.005 * hang;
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

float nl_line(vec3 p) {
	float ax = abs(p.x);
	float nf = NL_MID + 0.013 * smoothstep(0.0, 0.085, ax) - 0.011 * smoothstep(0.11, 0.18, ax);
	return mix(NL_BACK, nf, smoothstep(-0.03, 0.05, p.z));
}

// Relief from a height field h (model units): the normal tipped by its slope across the screen (sun_priestess.gd's).
vec3 bump(vec3 n, vec3 pos, float h, float k) {
	vec3 dpx = dFdx(pos);
	vec3 dpy = dFdy(pos);
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec3 gr = sign(det) * (dFdx(h) * k * r1 + dFdy(h) * k * r2);
	vec3 nn = abs(det) * n - gr;
	return length(nn) > 1e-12 ? normalize(nn) : n;
}

vec3 skin_shade(vec3 p) {
	return mix(skin_col * vec3(0.55, 0.3, 0.18) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, p.y) * (1.0 - smoothstep(0.14, 0.22, abs(p.x))));
}

// A leaf along the direction (cos an, sin an) from its root at the origin.
float leaf(vec2 p, float an, float len, float w) {
	float c = cos(an); float s = sin(an);
	vec2 q = vec2(p.x * c + p.y * s, -p.x * s + p.y * c);
	float t = clamp(q.x / len, 0.0, 1.0);
	return inside(abs(q.y) - w * sin(3.14159 * pow(t, 0.8))) * step(0.0, q.x) * step(q.x, len);
}

// The gold border of a hem: `d` above the edge, `s` along it (model units): a solid band, a fine line, and over them a
// running laurel stitched in gold. Returns how much is gold.
float border(float d, float s, float bw, float lh) {
	float m = inside(d - bw);
	m = max(m, band(d - bw - 0.0065, 0.0014));
	float cell = lh * 1.15;
	float mid = bw + 0.0135 + lh * 0.5;
	vec2 p = vec2((fract(s / cell) - 0.35) * cell, d - mid);
	float lf = max(leaf(p, 0.75, lh * 0.72, lh * 0.13), leaf(p, -0.75, lh * 0.72, lh * 0.13));
	vec2 p2 = p + vec2(cell, 0.0);
	lf = max(lf, max(leaf(p2, 0.75, lh * 0.72, lh * 0.13), leaf(p2, -0.75, lh * 0.72, lh * 0.13)));
	lf = max(lf, band(d - mid, 0.0011));
	m = max(m, lf);
	return m;
}

void fragment() {
	vec3 nv = dot(NORMAL, NORMAL) > 1e-12 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	NORMAL = nv;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float ndv = clamp(dot(nv, normalize(VIEW)), 0.0, 1.0);
	float graze = 1.0 - ndv;
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	vec3 gold = mix(gold_col, gold_hi_col, 0.34 * env) * (0.8 + 0.26 * env);
	vec3 c = vec3(1.0);
	float rough = 0.7;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.12;
	bool skin = part < 0.5 || (part < 1.5 && rp.y > nl_line(rp) - 0.004);
	if (skin) {
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		if (part > 0.5) { c *= cleave_ao(rp); }
		back = skin_shade(rp);
		rough = 0.5;
		spec = 0.4;
		rim = 0.2;
	} else if (part < 1.5) {
		c = ivory_col * 0.92;
	} else if (part < 2.5) {
		// ivory wool-silk: warm shade down in the folds, light on their crowns
		float ca = rp.x / max(length(rp.xz), 0.001);
		float a = atan(rp.x, rp.z);
		float s;
		float hgt;
		if (vcol.g > 0.75) {
			// (the gathers run as the sash does, down from under her right arm to her left hip, a few longer than others)
			s = (rp.y - 1.555 + 0.1 * ca) / 0.038 + 0.4 * sin(a * 2.0 + rp.y * 11.0) + 0.2 * sin(a * 5.0 - rp.y * 15.0 + 1.0);
			hgt = 0.0024 * mix(0.3, 1.0, n3(vec3(a * 2.5, rp.y * 24.0, 8.0)));
		} else {
			// (the fold and the bands: long soft folds lying round them)
			s = UV.y * 3.1 + 0.42 * sin(UV.x * 18.849556 + 1.0) + 0.2 * sin(UV.x * 43.982297);
			hgt = 0.0034;
		}
		float f = pow(0.5 + 0.5 * cos(6.28318 * s), 0.8);
		f = mix(f, 0.6, smoothstep(0.25, 0.7, fwidth(s)));
		NORMAL = bump(NORMAL, VERTEX, f * hgt, 1.0 - smoothstep(0.003, 0.009, length(fwidth(rp))));
		c = mix(ivory_shade_col, ivory_col, 0.84 + 0.16 * smoothstep(0.0, 1.0, f));
		c *= 0.985 + 0.03 * n3(rp * vec3(260.0, 260.0, 260.0));
		c *= 0.86 + 0.14 * pow(ndv, 0.7);
		// (a little warm light of its own: the sky turned the cloth's shade to steel)
		emit = c * vec3(0.4, 0.34, 0.26);
		back = ivory_shade_col * 0.55;
		rough = 0.8;
		spec = 0.15;
		if (!FRONT_FACING) { c *= 0.7; }
	} else if (part < 3.5) {
		// teal silk: deep in the folds, a soft satin light along them
		float f = vcol.r;
		c = mix(teal_shade_col, teal_col, 0.25 + 0.75 * smoothstep(0.0, 0.8, f));
		c = mix(c, teal_light_col, pow(max(f, 0.0), 3.0) * 0.16 + 0.22 * pow(graze, 3.0));
		c *= 0.97 + 0.05 * n3(rp * vec3(300.0, 90.0, 300.0));
		rough = 0.46;
		spec = 0.42;
		back = teal_col * 0.18;
		float gk;
		if (vcol.g > 0.5) {
			gk = border(UV2.x, UV2.y, 0.013, 0.034);
		} else {
			gk = inside(min(UV2.x, UV2.y) - 0.0048);
		}
		c = mix(c, gold * mix(0.88, 1.0, f), gk);
		metal = 0.4 * gk;
		rough = mix(rough, 0.34, gk);
		spec = mix(spec, 0.55, gk);
		emit = c * 0.4 * gk;
		if (!FRONT_FACING) { c *= 0.6; metal = 0.0; emit = vec3(0.0); }
	} else if (part < 4.5) {
		// the skirt: ivory in fine pleats
		float f = vcol.r;
		float low = smoothstep(1.3, 0.2, rp.y);
		c = mix(ivory_shade_col, ivory_col, mix(0.55, 0.2, low) + mix(0.45, 0.8, low) * smoothstep(0.0, 0.85, f));
		c *= 0.985 + 0.03 * n3(rp * vec3(260.0, 120.0, 260.0));
		c *= 0.88 + 0.12 * pow(ndv, 0.7);
		back = ivory_shade_col * 0.32;
		rough = 0.6;
		float gk = border(rp.y - 0.01, UV2.y * 0.362030, 0.022, 0.046);
		c = mix(c, gold * mix(0.78, 1.0, f), gk);
		metal = 0.4 * gk;
		rough = mix(rough, 0.34, gk);
		spec = mix(spec, 0.55, gk);
		emit = c * 0.4 * gk;
		if (!FRONT_FACING) { c *= 0.6; metal = 0.0; emit = vec3(0.0); }
	} else {
		// bare feet in gold sandals: the sole, a T-strap to a toe strap, a strap round the heel
		float lx = abs(rp.x) - 0.145303;
		float sole = inside(rp.y - 0.013);
		float tstrap = inside(abs(lx) - 0.0055) * step(-0.03, rp.z) * step(rp.z, 0.125) * step(0.03, rp.y);
		float toe = inside(abs(rp.z - 0.122) - 0.0065) * step(0.012, rp.y);
		float heel = inside(abs(rp.y - 0.04) - 0.005) * step(rp.z, -0.05);
		float gk = clamp(sole + tstrap + toe + heel, 0.0, 1.0);
		c = mix(skin_col, gold, gk);
		back = skin_shade(rp) * (1.0 - gk);
		metal = 0.42 * gk;
		emit = c * 0.4 * gk;
		rough = mix(0.5, 0.28, gk);
		spec = mix(0.4, 0.6, gk);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(clamp(emit, 0.0, 1.0), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
