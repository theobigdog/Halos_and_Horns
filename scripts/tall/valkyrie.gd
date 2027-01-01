# The Valkyrie (angel; Dec 31): she sings as she goes into battle, and she shoots from far off. Her head is valkyrie_head.gd (white
# skin, blue eyes, blue hair in two thick battle braids and a loose back, a silver helm-circlet with swept feather crests), her
# materials, sword, crossbow and quiver are valkyrie_gear.gd; this file is the rest:
#   - a silver cuirass over a blue doublet: a smooth breastplate and a pointed plate over her waist, engraved all round with a flowing
#     staff of five lines and round notes in blue enamel;
#   - pauldrons whose lower plates are rows of silver feathers: one on her left, three on the right, her shooting side;
#   - vambraces with a song cut round them, blue gloves;
#   - a skirt of feather scales, silver to deep blue, long over her hips and short in front, over a white skirt split over both
#     thighs (the staff sewn round its hem in silver), quilted blue leggings, silver greaves and shoes;
#   - a burning sword at her left hip, a loaded crossbow with a lyre for its bow across her back, a quiver at her right hip;
#   - wings: valkyrie_wings.gd; crown "Battle Hymn": valkyrie_crown.gd.
# The cuirass, shoulders, arms and crossbow are the UPPER; belt, skirts, legs, sword and quiver the LOWER (it brings its own hips).
# Her figure is tall_figure.gd's (F). Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/valkyrie_head.gd")
const G = preload("res://scripts/tall/valkyrie_gear.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")
const Over = preload("res://scripts/tall/valkyrie_over.gd")
const HALO = preload("res://scripts/tall/valkyrie_crown.gd")
const WINGS = preload("res://scripts/tall/valkyrie_wings.gd")

const NAME := "Valkyrie"
const LABEL := "Valkyrie"
const ROLE := "angel"
const CROWN := "hymn_halo"
const CROWN_LABEL := "Battle Hymn"

# (the rest of her colors: valkyrie_gear.gd, valkyrie_head.gd, valkyrie_wings.gd)
const PALETTE := {"skin": "#fbf1ef"}

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(NECK_MID, 0.13, 1.0, _front_line, 0.05)


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	_figure()
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			H.add(sk, role, {"skin": skin})
		"upper":
			K.put(sk, "Valk_Body", _body_mesh(), G.material(skin))
			# (the skin above her neckline takes no shadows, as her head's neck: tall_figure.gd split_bare)
			K.put(sk, "Valk_Bare", _bare_mesh(), G.material(skin, false, true))
			K.put(sk, "Valk_Cuirass", _cuirass_mesh(), G.material(skin))
			K.put(sk, "Valk_Arms", _arms_mesh(), G.material(skin))
			K.put(sk, "Valk_Feathers", _feathers_mesh(), G.material(skin, true))
			K.hang(sk, "chest", "Valk_Crossbow", G.crossbow_mesh(), G.material(skin))
		"lower":
			K.put(sk, "Valk_Legs", _legs_mesh(), G.material(skin))
			GK.put_paneled(sk, "Valk_Skirt", _skirt_mesh(), G.material(skin, true), panels)
			GK.put_paneled(sk, "Valk_Scales", _scales_mesh(), G.material(skin, true), panels)
			K.put(sk, "Valk_Belt", _belt_mesh(), G.material(skin))
			G.put_sword(sk, G.material(skin))
			K.hang(sk, "hips", "Valk_Quiver", G.quiver_mesh(), G.material(skin))
			# (her skirts lie over whatever another set's top brings down past the waist, but for a coat or apron of its own)
			Over.put(sk, ["Valk_Skirt", "Valk_Scales", "Valk_Belt"], "Valk_", 1.2)


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HALO.crown(hull_pts)


static func wings(_skin := "") -> Node3D:
	return WINGS.wings(func(y: float, th: float) -> Vector3: return _skirt_pt(y, th, 0.03))


# ================================================================ her neckline

const NECK_MID := 1.738        # the cuirass's top edge at her middle
const NECK_BACK := 1.885       # and behind


# A soft scoop in front, rising to the straps; level behind. (valkyrie_gear.gd SHADER neck_y draws the same line.)
static func _front_line(ax: float) -> float:
	return NECK_MID + 0.165 * pow(absf(ax) / 0.13, 2.3)


static func _neck_y(p: Vector3) -> float:
	return lerpf(NECK_BACK, _front_line(p.x), smoothstep(-0.03, 0.02, p.z))


# The height of the cuirass's top edge at th (round from her front), standing d off her.
static func _top_y(th: float, d: float) -> float:
	var key := "top_%.3f_%.4f" % [absf(wrapf(th, -PI, PI)), d]
	if _cache.has(key):
		return _cache[key]
	var lo := 1.62
	var hi := 1.93
	for k in 22:
		var m := (lo + hi) * 0.5
		if m < _neck_y(F.torso_th(m, th, d, 1.0)):
			lo = m
		else:
			hi = m
	_cache[key] = (lo + hi) * 0.5
	return _cache[key]


# ================================================================ the body under it: doublet, arms, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1), G.P_UNDER)
	F.torso(b, 36, 1.0, 0.0, 1.34, F.TOP_Y, false)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), G.P_SKIN)
		F.arm(b, side, G.P_UNDER, 16)
		b.group()
		F.hand(b, side)
	var both := _split(F.true_normals(b, b.commit(), true))
	# (what lies under the plate, the sleeves and the vambraces is never seen: not drawn)
	_cache["body"] = TH.cull(both[0], func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool:
			var ax := absf(p.x)
			if ax > 0.185:
				return ax < SLEEVE_END - 0.03 or (ax > 0.745 and ax < 0.94)
			return p.y > WAIST + 0.012 and p.y < _neck_y(p) - 0.02))
	_cache["bare"] = both[1]
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


# F.split_bare for her own neckline: [the rest, the bare skin above the line].
static func _split(m: ArrayMesh) -> Array:
	var arr := m.surface_get_arrays(0)
	var custom: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bare := PackedByteArray()
	bare.resize(custom.size() / 4)
	for i in bare.size():
		var p := Vector3(custom[i * 4], custom[i * 4 + 1], custom[i * 4 + 2])
		bare[i] = 1 if absf(custom[i * 4 + 3] - G.P_UNDER) < 0.5 and p.y > _neck_y(p) - 0.005 else 0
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


# ================================================================ the cuirass

const WAIST := 1.388           # its bottom edge (inside the belt when both are worn)
const CUIR_D := 0.0105
const PLACK_D := 0.0165        # the second plate over her waist


static func _cuir_d(y: float) -> float:
	return CUIR_D + 0.005 * smoothstep(1.44, WAIST, y)


# The upper edge of the plate over her waist: up to a point between her ribs in front, low round her sides, a lower point behind.
static func _plack_y(th: float) -> float:
	var a := absf(wrapf(th, -PI, PI))
	return 1.462 + 0.088 * exp(-pow(a / 0.42, 1.5)) + 0.05 * exp(-pow(maxf(PI - a, 0.0) / 0.6, 1.6)) + 0.012 * sin(a * 2.0)


static func _cuirass_mesh() -> ArrayMesh:
	if _cache.has("cuirass"):
		return _cache["cuirass"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1, G.A_CUIRASS), G.P_PLATE)
	# the breast and back: one smooth shell
	var cols := 42
	var nr := 13
	var rows := []
	for i in nr + 1:
		var row := []
		for j in cols:
			var th := TAU * j / cols
			var t := float(i) / nr
			var y := lerpf(_plack_y(th) - 0.014, _top_y(th, CUIR_D), t)
			row.append(F.torso_th(y, th, _cuir_d(y), 1.0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.15 if p.y > 1.8 else 0.0, p.z), true)
	# the plate over her waist, its keel down the middle (COLOR.r 0.5: enameled)
	b.group()
	b.paint(Color(0.5, 1, 1, G.A_CUIRASS), G.P_PLATE)
	rows = []
	for i in 8:
		var row := []
		for j in cols:
			var th := TAU * j / cols
			var y := lerpf(WAIST, _plack_y(th), i / 7.0)
			var a := absf(wrapf(th, -PI, PI))
			row.append(F.torso_th(y, th, PLACK_D + 0.004 * smoothstep(1.43, WAIST, y) + 0.0035 * exp(-pow(a / 0.1, 2.0)), 1.0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true)
	# its rolled edge, and the edge of the whole round her neck
	var edge := []
	for j in 43:
		var th := TAU * j / 42.0
		edge.append(F.torso_th(_plack_y(th), th, PLACK_D, 1.0))
	edge[-1] = edge[0]
	G.cord(b, edge, 0.0042, 6)
	edge = []
	for j in 43:
		var th := TAU * j / 42.0
		edge.append(F.torso_th(_top_y(th, CUIR_D), th, CUIR_D + 0.0005, 1.0))
	edge[-1] = edge[0]
	G.cord(b, edge, 0.0058, 7)
	var low := []
	for j in 31:
		var th := TAU * j / 30.0
		low.append(F.torso_th(WAIST, th, PLACK_D + 0.004, 1.0))
	low[-1] = low[0]
	G.cord(b, low, 0.0042, 6)
	# a blue stone where the plate's point meets her breast, a silver feather swept out to each side of it
	var gy := _plack_y(0.0) + 0.004
	var gp := F.torso_th(gy, 0.0, PLACK_D + 0.004, 1.0)
	var gn := F.torso_normal(gy, PI * 0.5, 1.0)
	gn = (gn + Vector3(0, 0, 0.8)).normalized()
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var d := Vector3(s * (0.92 if k == 0 else 0.7), 0.35 if k == 0 else 0.85, 0.0)
			var n := (gn + Vector3(s * 0.3, 0, 0)).normalized()
			G.plume(b, gp + Vector3(s * 0.006, 0.0, 0.001), d, n, 0.066 - 0.014 * k, 0.0098, 0.28 * s, 0.2 + 0.3 * k, 0.45, 0.3, false)
	G.gem(b, gp + gn * 0.001, gn, Vector3.UP, 0.0115, 0.0155, 0.009)
	# the armholes' rolled edges, round the root of each arm
	for side: float in [-1.0, 1.0]:
		var hole := []
		for j in 19:
			hole.append(F.arm_point(side, 0.152, TAU * j / 18.0, 0.0125))
		hole[-1] = hole[0]
		G.cord(b, hole, 0.0052, 6)
	_cache["cuirass"] = b.commit()
	return _cache["cuirass"]


# ================================================================ arms: doublet sleeves, pauldrons, vambraces

const SLEEVE_END := 0.395


# The pauldrons: the cap's [x from, x to, phi from, phi to, how far off her at its root, at its edge, how high its dome].
const CAP_R := [0.146, 0.268, -2.65, 2.75, 0.021, 0.034, 0.017]
const CAP_L := [0.148, 0.262, -2.6, 2.7, 0.02, 0.028, 0.012]


static func _cap_pt(side: float, r: Array, u: float, v: float, lift := 0.0) -> Vector3:
	var phi := lerpf(r[2], r[3], u * 0.5 + 0.5)
	# (its lower edge comes down to a soft point over the middle of her arm)
	var x := lerpf(r[0], r[1], v) + 0.022 * v * pow(maxf(1.0 - absf(u * 1.05), 0.0), 1.2)
	var d := lerpf(r[4], r[5], v) + float(r[6]) * sin(PI * clampf(v * 0.9 + 0.08, 0.0, 1.0)) * (1.0 - pow(absf(u), 3.0))
	d -= 0.009 * pow(absf(u), 5.0)
	return F.arm_point(side, x, phi, d + lift)


static func _pauldron(b, side: float, r: Array) -> void:
	b.group()
	b.paint(Color(1, 1, 1, G.A_CAP), G.P_PLATE)
	var rows := []
	var uvs := []
	for i in 9:
		var row := []
		var uvr := []
		for j in 17:
			var u := -1.0 + j / 8.0
			row.append(_cap_pt(side, r, u, i / 8.0))
			uvr.append(Vector2(u, i / 8.0))
		rows.append(row)
		uvs.append(uvr)
	var c := Vector3(0.24 * side, 1.79, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, false, uvs)
	var rim := []
	for j in 17:
		rim.append(_cap_pt(side, r, -1.0 + j / 8.0, 1.0))
	for i in range(5, -1, -1):
		rim.append(_cap_pt(side, r, 1.0, i / 6.0))
	for j in range(15, -1, -1):
		rim.append(_cap_pt(side, r, -1.0 + j / 8.0, 0.0))
	for i in range(1, 7):
		rim.append(_cap_pt(side, r, -1.0, i / 6.0))
	rim[-1] = rim[0]
	G.cord(b, rim, 0.004, 6)


static func _arms_mesh() -> ArrayMesh:
	if _cache.has("arms"):
		return _cache["arms"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		# the doublet's short sleeve: quilted blue, a silver-white edge
		b.group()
		b.paint(Color(0.5, 1, 1), G.P_LEATHER)
		var rings := []
		var xs := []
		for x: float in F.arm_xs(0.15, SLEEVE_END):
			if xs.is_empty() or x - float(xs[-1]) > 0.02 or x >= SLEEVE_END - 0.001:
				xs.append(x)
		for x: float in xs:
			var ring := []
			for j in 16:
				ring.append(F.arm_point(side, x, TAU * j / 16.0, lerpf(0.009, 0.0125, smoothstep(0.2, 0.34, x)) + 0.0022 * sin(TAU * j / 16.0 * 4.0) * smoothstep(0.27, 0.33, x)))
			rings.append(ring)
		var from: int = b.v.size()
		b.tube(rings, false)
		for i in range(from, b.v.size()):
			b.uv[i] = Vector2(0.0, 0.0)
		_ring(b, side, [[SLEEVE_END - 0.012, 0.011], [SLEEVE_END - 0.01, 0.0165], [SLEEVE_END + 0.004, 0.0165], [SLEEVE_END + 0.007, 0.011], [SLEEVE_END + 0.006, 0.002]], G.A_PLAIN)
		_pauldron(b, side, CAP_R if side < 0.0 else CAP_L)
		# the vambrace: flared over the elbow to a point outside, narrow at the wrist, a rolled edge at each end
		b.group()
		b.paint(Color(1, 1, 1, G.A_TUBE), G.P_PLATE)
		rings = []
		var ix := 0
		for x: float in VAMB:
			var ring := []
			for j in 18:
				ring.append(_vamb_pt(side, ix, TAU * j / 18.0))
			rings.append(ring)
			ix += 1
		b.tube(rings, false, [], true)
		for e in [0, VAMB.size() - 1]:
			var rim := []
			for j in 19:
				rim.append(_vamb_pt(side, e, TAU * j / 18.0))
			rim[-1] = rim[0]
			G.cord(b, rim, 0.0046, 6)
		# (its inside at the elbow, dark)
		b.group()
		b.paint(Color(0.1, 1, 1), G.P_LEATHER)
		var inn := []
		for e in [[0, 0.0], [2, 0.006]]:
			var ring := []
			for j in 18:
				ring.append(F.arm_point(side, _vamb_x(side, e[0], TAU * j / 18.0), TAU * j / 18.0, lerpf(0.0225, 0.001, float(e[0]) / 2.0)))
			inn.append(ring)
		b.grid(inn, func(p: Vector3) -> Vector3: return F.arm_center(side, 0.72) - p, true)
	_cache["arms"] = b.commit()
	return _cache["arms"]


const VAMB := [0.7, 0.718, 0.745, 0.785, 0.83, 0.875, 0.915, 0.94, 0.955]
const VAMB_D := [0.024, 0.018, 0.0125, 0.0105, 0.0105, 0.0105, 0.0105, 0.0125, 0.0165]


static func _vamb_x(_side: float, i: int, phi: float) -> float:
	# (phi PI is under the arm at rest: behind her elbow once the arm hangs and bends. The point covers the elbow)
	var k := pow(maxf(-cos(phi + 0.5), 0.0), 2.0)
	return float(VAMB[i]) - 0.05 * k * pow(1.0 - float(i) / (VAMB.size() - 1), 3.0)


static func _vamb_pt(side: float, i: int, phi: float) -> Vector3:
	return F.arm_point(side, _vamb_x(side, i, phi), phi, VAMB_D[i])


static func _ring(b, side: float, prof: Array, kind: float, n := 16) -> void:
	b.group()
	b.paint(Color(1, 1, 1, kind), G.P_PLATE)
	var rings := []
	for e: Array in prof:
		var ring := []
		for j in n:
			ring.append(F.arm_point(side, float(e[0]), TAU * j / n, float(e[1])))
		rings.append(ring)
	b.tube(rings, false, [], true)


# The rows of silver feathers under each pauldron's cap: [x of their roots, phi from, phi to, count, length, half width, off her].
const ROWS_R := [[0.238, -2.25, 2.35, 15, 0.084, 0.0215, 0.0355], [0.28, -2.1, 2.2, 13, 0.076, 0.0215, 0.0245], [0.325, -1.95, 2.05, 12, 0.072, 0.0205, 0.0165]]
const ROWS_L := [[0.23, -2.2, 2.3, 15, 0.08, 0.0205, 0.0315]]


static func _feathers_mesh() -> ArrayMesh:
	if _cache.has("feathers"):
		return _cache["feathers"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		var rows: Array = ROWS_R if side < 0.0 else ROWS_L
		for k in rows.size():
			var r: Array = rows[k]
			var cnt: int = r[3]
			for i in cnt:
				var u := (i + (0.5 if k % 2 == 0 else 0.0) + 0.25) / cnt
				var phi := lerpf(r[1], r[2], u)
				var p := F.arm_point(side, r[0], phi, r[6])
				var q := F.arm_point(side, float(r[0]) + 0.05, phi, r[6])
				var n := p - F.arm_center(side, r[0])
				n.x = 0.0
				var mid := 1.0 - 0.28 * absf(u * 2.0 - 1.0)
				G.scale(b, p, q - p, n.normalized() + Vector3(0.1 * side, 0, 0), float(r[4]) * mid, r[5], K.hash1(i * 3.1 + k * 17.0 + side), 0.55 + 0.45 * float(k + 1) / rows.size(), 0.1)
	# a collar of the same feathers round her neckline, before and behind: two rows, the upper over the lower
	for r in 2:
		var cnt := 32
		for i in cnt:
			var th := TAU * (i + 0.5 * r) / cnt
			var y := _top_y(th, CUIR_D) - 0.003 - 0.03 * r
			var p := F.torso_th(y, th, 0.0165 - 0.003 * r, 1.0)
			if absf(p.x) > 0.152:
				continue
			var q := F.torso_th(y - 0.045, th * 1.0, 0.0165 - 0.003 * r, 1.0)
			G.scale(b, p, q - p, F.torso_normal(y - 0.02, PI * 0.5 - th, 1.0), 0.058, 0.0185, K.hash1(i * 5.3 + r * 7.0), 0.45 + 0.45 * r, 0.06)
	_cache["feathers"] = b.commit()
	return _cache["feathers"]


# ================================================================ the skirts

const SKIRT_TOP := 1.398
const ZC := -0.018
# Below her hips: [y, half width, half depth in front, half depth behind].
const COLUMN := [[0.3, 0.37, 0.3, 0.37], [0.45, 0.35, 0.285, 0.335], [0.6, 0.328, 0.268, 0.3], [0.8, 0.303, 0.246, 0.262], [0.95, 0.289, 0.226, 0.238],
		[1.08, 0.28, 0.205, 0.222], [1.2, 0.264, 0.186, 0.21]]
const EASE := [[1.12, 0.032], [1.22, 0.022], [1.32, 0.012], [1.4, 0.0085]]

static var _tabs := []


static func _skirt_pt(y: float, th: float, extra := 0.0) -> Vector3:
	if _tabs.is_empty():
		_tabs = [1, 2, 3].map(func(k): return COLUMN.map(func(r): return [r[0], r[k]]))
	var c := cos(th)
	var p := Vector3(sin(th) * K.curve(_tabs[0], y), y, ZC + c * lerpf(K.curve(_tabs[2], y), K.curve(_tabs[1], y), smoothstep(-0.6, 0.6, c)))
	# (soft pleats, deeper toward the hem)
	var fk := smoothstep(1.18, 0.5, y)
	var fold := 1.0 + fk * (0.045 * sin(th * 11.0 + 0.6 * sin(th * 3.0)) + 0.007 * sin(th * 23.0 + 1.0))
	p.x *= fold
	p.z = ZC + (p.z - ZC) * fold
	var k := smoothstep(1.2, 1.02, y)
	if k < 1.0:
		var yf := maxf(y, F.HIP_Y)
		var fit := F.torso_th(yf, th, K.curve(EASE, yf), 1.0)
		fit.y = y
		p = fit.lerp(p, k)
	if extra != 0.0:
		p += Vector3(p.x, 0.0, p.z - ZC).normalized() * extra
	return p


static func _skirt_rule() -> Callable:
	var fore: Callable = GK.panel_rule(F.rule(), 1.22, 1.0, 0.35, false, 0.5)
	var aft: Callable = GK.panel_rule(F.rule(), 1.22, 1.0, 0.0, false, 0.7)
	return func(p: Vector3) -> Dictionary: return fore.call(p) if p.z > 0.02 else aft.call(p)


# One panel of the white skirt between the angles edge(y) gives ([from, to] at height y), its hem at hem(f), f 0..1 across.
static func _panel(b, cols: int, nr: int, span: Callable, hem: Callable) -> void:
	b.group()
	b.paint(Color(1, 1, 1), G.P_SKIRT)
	var rows := []
	var uvs := []
	var uv2s := []
	for i in nr + 1:
		var row := []
		var uvr := []
		var u2 := []
		for j in cols + 1:
			var f := float(j) / cols
			var hy: float = hem.call(f)
			var y := lerpf(SKIRT_TOP, hy, pow(float(i) / nr, 0.9))
			var e: Array = span.call(y)
			var th := lerpf(e[0], e[1], f)
			row.append(_skirt_pt(y, th))
			var width := (float(e[1]) - float(e[0])) * 0.3
			uvr.append(Vector2((th - PI) * 0.3 if float(e[1]) > 3.0 else th * 0.3, (y - hy) * 0.94))
			u2.append(Vector2(minf(f, 1.0 - f) * width, 0.0))
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(u2)
	# (the hem turned in, so the cloth has a thickness)
	var lip := []
	for p: Vector3 in rows[-1]:
		var d := Vector3(p.x, 0.0, p.z - ZC).normalized() * 0.006
		lip.append(p - d + Vector3(0, 0.012, 0))
	rows.append(lip)
	uvs.append((uvs[-1] as Array).duplicate())
	uv2s.append((uv2s[-1] as Array).duplicate())
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - ZC), false, uvs, uv2s)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(_skirt_rule())
	# in front a long narrow panel, to a point under her knees; the rest round behind her from split to split, longest behind
	_panel(b, 14, 14, func(y: float) -> Array:
		var w := lerpf(0.5, 0.62, smoothstep(1.2, 1.4, y)) - 0.06 * smoothstep(1.0, 0.5, y)
		return [-w, w],
		func(f: float) -> float: return 0.47 + 0.11 * pow(absf(f * 2.0 - 1.0), 1.3))
	_panel(b, 46, 15, func(y: float) -> Array:
		var w := 0.6 + 0.34 * smoothstep(1.2, 0.5, y)
		return [w, TAU - w],
		func(f: float) -> float: return 0.345 + 0.25 * pow(absf(f * 2.0 - 1.0), 1.7))
	# (never seen behind the belt and the upper scales)
	_cache["skirt"] = TH.cull(b.commit(), func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool: return p.y > 1.3))
	return _cache["skirt"]


# How far down the scales reach at th: to a long point over each hip, short in front and behind.
static func _scale_hem(th: float) -> float:
	var a := absf(wrapf(th, -PI, PI))
	return 1.215 - 0.27 * exp(-pow((a - 1.3) / 0.52, 2.0)) - 0.09 * exp(-pow((PI - a) / 0.5, 2.0)) - 0.03 * exp(-pow(a / 0.22, 2.0))


# Rows of feather scales from under her belt, the upper over the lower, bluer toward the lowest.
static func _scales_mesh() -> ArrayMesh:
	if _cache.has("scales"):
		return _cache["scales"]
	var b := K.Bag.new()
	var rule := _skirt_rule()
	var n := 32
	var step := 0.042
	for r in 11:
		for i in n:
			var th := TAU * (i + 0.5 * (r % 2)) / n
			var y := 1.387 - step * r
			var low := _scale_hem(th)
			if y - 0.03 < low - 0.012:
				continue
			var p := _skirt_pt(y, th, 0.0075)
			var q := _skirt_pt(y - 0.04, th, 0.0085)
			var nn := Vector3(p.x, 0.0, p.z - ZC).normalized()
			var w: Dictionary = rule.call(p.lerp(q, 0.5))
			b.use(func(_p: Vector3) -> Dictionary: return w)     # (each rides whole)
			var near := clampf((y - 0.05 - low) / 0.2, 0.0, 1.0)
			G.scale(b, p, q - p, nn, 0.066, 0.0302 * (1.0 + 0.1 * smoothstep(1.35, 1.1, y)), K.hash1(i * 2.3 + r * 11.0), lerpf(1.0, 0.25, near), 0.15)
	_cache["scales"] = b.commit()
	return _cache["scales"]


# ================================================================ the belt

const BELT_Y := 1.392


static func _belt_mesh() -> ArrayMesh:
	if _cache.has("belt"):
		return _cache["belt"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.group()
	b.paint(Color(1, 1, 1, G.A_BAND), G.P_PLATE)
	var rows := []
	var uvs := []
	for e in [[-0.021, 0.012, -1.05], [-0.0205, 0.0265, -1.0], [-0.0165, 0.029, -0.88], [-0.0125, 0.0265, -0.74], [0.0125, 0.0265, 0.74], [0.0165, 0.029, 0.88], [0.0205, 0.0265, 1.0], [0.021, 0.012, 1.05]]:
		var ring := []
		var ur := []
		for j in 41:
			var th := TAU * j / 40.0
			var dip := 0.014 * pow(maxf(cos(th), 0.0), 3.0)
			ring.append(F.torso_th(BELT_Y + float(e[0]) * (1.0 + 0.15 * maxf(cos(th), 0.0)) - dip, th, e[1], 1.0))
			ur.append(Vector2(th * 0.18, e[2]))
		rows.append(ring)
		uvs.append(ur)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false, uvs)
	# the buckle: a little golden lyre on a round blue shield, feathers swept out from under it
	var c := F.torso_th(BELT_Y - 0.014, 0.0, 0.03, 1.0)
	var n := Vector3(0, 0.05, 1).normalized()
	var X := Transform3D(Basis(Vector3.UP.cross(n).normalized(), n.cross(Vector3.UP.cross(n)).normalized(), n), c)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var an: float = [0.12, -0.28, -0.72][k]
			G.plume(b, X * Vector3(0.02 * s, -0.004 * k, 0.0), Vector3(cos(an) * s, sin(an), -0.12), n, 0.094 - 0.014 * k, 0.0125, 0.18 * s, 0.25 * k, 0.35 + 0.25 * k, 0.28, false)
	b.group()
	b.paint(Color(1, 1, 1, G.A_PLAIN), G.P_PLATE)
	var R := X * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	G.lathe(b, R, [[-0.004, 0.036, 0.036], [0.006, 0.0385, 0.0385], [0.011, 0.0365, 0.0365], [0.012, 0.0325, 0.0325], [0.008, 0.031, 0.031]], 18, 2.0, false)
	b.group()
	b.paint(Color(1, 1, 1), G.P_GEM)
	b.grid([0.0, 0.5, 0.85, 1.0].map(func(u: float) -> Array:
		var ring := []
		for j in 18:
			ring.append(X * Vector3(cos(TAU * j / 18.0) * 0.0315 * u, sin(TAU * j / 18.0) * 0.0315 * u, 0.0125 - 0.004 * u * u))
		return ring), func(_p: Vector3) -> Vector3: return n, true)
	var L := X * Transform3D(Basis(), Vector3(0, -0.0215, 0.0155))
	for s: float in [-1.0, 1.0]:
		G.lyre_arm(b, L, 0.0385, s, 0.0028, 5, 13)
	b.group()
	b.paint(Color(1, 1, 1), G.P_GOLD)
	G.lathe(b, L, [[-0.005, 0.002, 0.002], [-0.002, 0.0062, 0.0036], [0.003, 0.0058, 0.0036], [0.006, 0.002, 0.002]], 10, 2.0)
	b.group()
	b.round_tube([L * Vector3(-0.0128, 0.03, 0), L * Vector3(0, 0.031, 0), L * Vector3(0.0128, 0.03, 0)], n, 6, func(_t: float) -> float: return 0.0017)
	for i in 4:
		var u := (i - 1.5) / 1.5
		b.group()
		b.round_tube([L * Vector3(u * 0.003, 0.004, 0), L * Vector3(u * 0.0075, 0.03, 0)], n, 4, func(_t: float) -> float: return 0.0008)
	# a stud with a stone over each hip
	for s: float in [-1.0, 1.0]:
		var th := 0.92 * s
		var p := F.torso_th(BELT_Y - 0.003, th, 0.027, 1.0)
		G.gem(b, p, F.torso_normal(BELT_Y, PI * 0.5 - th, 1.0), Vector3.UP, 0.0095, 0.0095, 0.0075, true)
	_cache["belt"] = b.commit()
	return _cache["belt"]


# ================================================================ hips, leggings, greaves, shoes

const GREAVE_TOP := 0.585


static func _greave_d(y: float, a: float) -> float:
	var keel := 0.0055 * exp(-pow(wrapf(a, -PI, PI) / 0.28, 2.0))
	return 0.0105 + keel + 0.0035 * smoothstep(0.17, 0.11, y) + 0.004 * smoothstep(0.54, 0.6, y)


# How high its top edge stands at `a` round the leg: a point in front, low behind the knee.
static func _greave_top(a: float) -> float:
	return GREAVE_TOP - 0.055 * smoothstep(0.7, 2.2, absf(wrapf(a, -PI, PI))) + 0.014 * exp(-pow(wrapf(a, -PI, PI) / 0.4, 2.0))


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	# (her hips stand 4 mm off the body, so another set's top never shows through them)
	b.paint(Color(1, 1, 1), G.P_LEG)
	F.torso(b, 22, 1.0, 0.004, F.CROTCH_Y, 1.395)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), G.P_LEG)
		F.leg_tube(b, side, F.LEG_TOP, 0.51, 0.003, 16, false)
		b.group()
		F.leg_tube(b, side, 0.13, 0.085, 0.003, 12, false)
		_greave(b, side)
		_knee(b, side)
		b.group()
		b.paint(Color(1, 1, 1, G.A_FOOT), G.P_PLATE)
		F.foot(b, side, 0.0055)
	# (her hips and the tops of her legs are never seen behind scales and skirt)
	_cache["legs"] = TH.cull(b.commit(), func(_c: Vector3, part: float, cs: Array) -> bool:
		return absf(part - G.P_LEG) < 0.5 and cs.all(func(p: Vector3) -> bool: return p.y < 1.385 and (p.y > 1.2 or (p.y > 1.03 and p.z < -0.03))))
	return _cache["legs"]


static func _greave(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, G.A_GREAVE), G.P_PLATE)
	var n := 16
	var rows := []
	var uvs := []
	var top := []
	for i in 9:
		var t := i / 8.0
		var row := []
		var ur := []
		for j in n + 1:
			var a := TAU * j / n - PI
			var y := lerpf(_greave_top(a), 0.105, t)
			var p := F.leg_point(side, y, a, _greave_d(y, a))
			row.append(p)
			ur.append(Vector2(a * 0.062, y))
		rows.append(row)
		uvs.append(ur)
		if i == 0:
			top = row
	b.grid(rows, func(p: Vector3) -> Vector3:
		var c := F.leg_center(side, p.y)
		return Vector3(p.x - c.x, 0.0, p.z - c.z), false, uvs)
	top = top.duplicate()
	top[-1] = top[0]
	G.cord(b, top, 0.0045, 6)
	var bot := []
	for j in 17:
		bot.append(F.leg_point(side, 0.107, TAU * j / 16.0, _greave_d(0.107, TAU * j / 16.0)))
	bot[-1] = bot[0]
	G.cord(b, bot, 0.004, 6)


# The knee: a domed cop with a keel, a feather of silver swept back from it on her outer side, and a lame under it.
static func _knee(b, side: float) -> void:
	for lame in 2:
		b.group()
		b.paint(Color(1, 1, 1, G.A_CAP if lame == 0 else G.A_PLAIN), G.P_PLATE)
		var rows := []
		var uvs := []
		var y0 := 0.708 if lame == 0 else 0.6
		var y1 := 0.586 if lame == 0 else 0.555
		var nr := 6 if lame == 0 else 2
		for i in nr + 1:
			var t := float(i) / nr
			var row := []
			var ur := []
			for j in 11:
				var s := -1.0 + j / 5.0
				var a := s * 1.5
				var y := lerpf(y0, y1, t) + (0.02 * (1.0 - absf(s)) * (1.0 - t) - 0.016 * (1.0 - absf(s)) * t if lame == 0 else 0.0)
				var e := maxf(absf(t * 2.0 - 1.0), absf(s))
				var d := 0.019 + 0.016 * (1.0 - e * e) + 0.003 * exp(-pow(s / 0.12, 2.0)) if lame == 0 else 0.0175 + 0.003 * sin(PI * t)
				row.append(F.leg_point(side, y, a, d))
				ur.append(Vector2(s, t))
			rows.append(row)
			uvs.append(ur)
		var c := F.leg_center(side, 0.63) - Vector3(0, 0, 0.03)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - c.x, (p.y - c.y) * 0.5, p.z - c.z), false, uvs)
		if lame == 0:
			var rim := []
			for j in 11:
				rim.append(rows[0][j])
			for i in range(1, nr + 1):
				rim.append(rows[i][10])
			for j in range(9, -1, -1):
				rim.append(rows[nr][j])
			for i in range(nr - 1, 0, -1):
				rim.append(rows[i][0])
			rim.append(rows[0][0])
			G.cord(b, rim, 0.0036, 6)
	for k in 3:
		var p := F.leg_point(side, 0.645 - 0.016 * k, 1.28, 0.022)
		G.plume(b, p, Vector3(0.28 * side, 0.55 - 0.42 * k, -0.85), Vector3(side, 0, 0.25), 0.088 - 0.012 * k, 0.0125, 0.1 * side, 0.3 * k, 0.45 + 0.2 * k, 0.26)
