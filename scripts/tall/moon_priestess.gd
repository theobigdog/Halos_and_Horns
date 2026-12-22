# The Moon Priestess (angel; RL #4, Dec 22, angel 2 of six: the Sun Priestess's counterpart, night to her day). Her head is
# moon_priestess_head.gd (very long silver-white hair, a crescent circlet); this file is everything else:
#   - a slim gown of moon-silver satin: a sweetheart bodice (the figure's D cup, the neckline Deep Lure's way: use_open's
#     `line`), fitted to the hips, falling in a narrow column to the floor; round its hem a midnight band embroidered with the
#     moon's phases in silver;
#   - an open over-robe of midnight navy: over her shoulders and down her back, wide open in front; long bell sleeves
#     that open from the elbow and fall to a point behind the wrist (SLEEVE); below the waist it hangs in one swept-back
#     train of long pointed panels (krampus.gd CoatPanels, so it swings with her stride and stays outside the gown);
#     lined in moonlit blue, edged in silver, flecked with stars that thicken toward its hem;
#   - silver flower-stars: at her breast (with three drops), at her waist on an engraved girdle (two strands with a star
#     and a crescent hanging down the gown), and a small one on a fine chain at her throat; silver cuffs;
#   - silver slippers and pale stockings under the gown;
#   - wings: moon_priestess_wings.gd; crown "Moon-phase halo": moon_priestess_halo.gd.
# Her figure is tall_figure.gd's (F). The robe's skirt and the girdle belong to the LOWER, the robe's shoulders, back and
# sleeves to the UPPER (it ends in a silver edge at the waist, under the girdle when both are worn), so either mixes.
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/moon_priestess_head.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")
const HALO = preload("res://scripts/tall/moon_priestess_halo.gd")
const WINGS = preload("res://scripts/tall/moon_priestess_wings.gd")

const NAME := "MoonPriestess"
const LABEL := "Moon Priestess"
const ROLE := "angel"
const CROWN := "moon_phase_halo"
const CROWN_LABEL := "Moon-phase halo"

# Her crouch (TallRig.crouch): the sinking curtsey of the other floor-length gowns (glass_saint.gd).
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -22.0], "upperleg.r": [Vector3.RIGHT, -22.0],
		"lowerleg.l": [Vector3.RIGHT, 50.0], "lowerleg.r": [Vector3.RIGHT, 50.0],
		"foot.l": [Vector3.RIGHT, -28.0], "foot.r": [Vector3.RIGHT, -28.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.095,
}

# Colours as seen (the shaders turn them linear). Her skin is her head's.
const PALETTE := {
	"skin": "#f3ddd6",
	"satin": "#a3acc2", "satin_shade": "#7b86a4", "satin_hi": "#d3daea",
	"navy": "#424e7c", "navy_deep": "#313b63", "navy_hi": "#4c5c98", "lining": "#687cb0",
	"silver": "#d6ddeb", "silver_dark": "#7f8bb0", "silver_hi": "#ffffff",
	"gem": "#a9c2ff", "star": "#eef3ff", "stockings": "#e4e4ee",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_BODICE := 1.0     # the torso: satin below the sweetheart, skin above
const P_GOWN := 2.0       # the gown's skirt. UV: (metres round, height)
const P_ROBE := 3.0       # the robe. UV in metres; COLOR.r how thick the stars lie, COLOR.g its soft sway
const P_SILVER := 4.0     # COLOR.a 1 polished, 0.5 the engraved girdle and cuffs (UV.x round, UV.y across), 0.25 fine chain
const P_GEM := 5.0
const P_STOCK := 6.0

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func _figure() -> void:
	F.use_cup(F.CUP_D)
	F.use_open(NL_MID, 0.15, 1.0, _front_line, SPAN)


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
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Moon_Body", _body_mesh(), material(skin, false))
			# (the skin above her neckline takes no shadows, as her head's neck: tall_figure.gd split_bare)
			K.put(sk, "Moon_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Moon_Robe", _robe_top_mesh(), material(skin, true, false, true))
			K.put(sk, "Moon_Jewels", _jewels_mesh(), material(skin, false))
		"lower":
			K.put(sk, "Moon_Gown", _gown_mesh(), material(skin, true))
			K.put(sk, "Moon_Legs", _legs_mesh(), material(skin, false))
			K.put(sk, "Moon_Girdle", _girdle_mesh(), material(skin, false))
			K.put(sk, "Moon_Train", KR.CoatPanels.remapped(_train_mesh(), sk, panels), material(skin, true))
			# (a floor-length gown: the legs keep part of their swing: gown_modifier.gd, glass_saint.gd's numbers)
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			gown.set("keep", {"upperleg.l": 0.36, "upperleg.r": 0.36, "lowerleg.l": 0.2, "lowerleg.r": 0.2})
			gown.set("crouched", {"upperleg.l": 0.06, "upperleg.r": 0.06, "lowerleg.l": 0.04, "lowerleg.r": 0.04})
			sk.add_child(gown)   # (before the rig's crouch: it softens the animation's swing, not the crouch)
			if panels and sk.get_node_or_null("CoatPanels") == null:
				var cp: SkeletonModifier3D = KR.CoatPanels.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HALO.crown(hull_pts)


static func wings(_skin := "") -> Node3D:
	return WINGS.wings(func(y: float, th: float) -> Vector3: return _train_pt(y, th))


# ================================================================ the lines

# The sweetheart: its point at her middle (NL_MID), round over each cup to NL_TOP (deeplure.gd's, a little deeper at the
# point); SHADER draws the same line (line_code).
const NL_MID := 1.664
const NL_TOP := 1.718
const NL_BACK := 1.66
const SPAN := 0.03


static func _neck_line(x: float, z: float) -> float:
	var ax := absf(x)
	var front := smoothstep(-0.03, 0.05, z)
	var nf: float
	if ax < 0.085:
		var t := ax / 0.085
		nf = NL_MID + (NL_TOP - NL_MID) * sqrt(maxf(1.0 - (1.0 - t) * (1.0 - t), 0.0))
	else:
		nf = NL_TOP - 0.012 * smoothstep(0.085, 0.17, ax)
	return lerpf(NL_BACK, nf, front)


static func _front_line(ax: float) -> float:
	return _neck_line(ax, 0.1)


# How far a point of the robe's shell is inside the robe (negative in its opening): in front the opening is a long slender
# lens, |x| under _open_x(y); behind it is the neck's round. SHADER cuts the shell on the same line (robe_d), and a rolled
# silver edge lies along it (_robe_edge).
const NECK_R := 0.112
const WAIST := 1.392           # the robe's shoulders end here, under the girdle


static func _open_x(y: float) -> float:
	return 0.112 + 0.04 * smoothstep(1.41, 1.6, y) - 0.04 * smoothstep(1.7, 1.89, y)


static func _robe_d(p: Vector3) -> float:
	var d := 1.0
	if p.z > 0.0:
		d = absf(p.x) - _open_x(p.y)
	if p.y > 1.8:
		d = minf(d, Vector2(p.x, p.z + 0.004).length() - NECK_R)
	return d


# ================================================================ the body: bodice, arms, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1), P_BODICE)
	F.torso(b, 40, 1.0, 0.0, 1.38, F.TOP_Y)
	b.group()
	F.torso(b, 20, 1.0, 0.0, F.CROTCH_Y, 1.38)   # (under the gown's waist, coarser: glass_saint.gd)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		F.arm(b, side, P_BODICE, 16)
		b.group()
		F.hand(b, side)
	var both := _split(F.true_normals(b, b.commit(), true))
	# (what the robe always covers is not drawn: it rides the same bones, and stands a centimetre outside all of it)
	var hid := func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool:
			if absf(p.x) > 0.3:
				return absf(p.x) < 0.56
			return _robe_d(p) > 0.02 and p.y > WAIST + 0.02 and p.y < 1.905)
	_cache["body"] = TH.cull(both[0], hid)
	_cache["bare"] = TH.cull(both[1], hid)
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


# F.split_bare for her own sweetheart (sun_priestess.gd _split_bare): [the rest, the bare skin above the line].
static func _split(m: ArrayMesh) -> Array:
	var arr := m.surface_get_arrays(0)
	var custom: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bare := PackedByteArray()
	bare.resize(custom.size() / 4)
	for i in bare.size():
		var p := Vector3(custom[i * 4], custom[i * 4 + 1], custom[i * 4 + 2])
		var front := p.z > 0.04 and _neck_line(p.x, p.z) - p.y < 0.005
		bare[i] = 1 if absf(custom[i * 4 + 3] - P_BODICE) < 0.5 and (p.y > 1.88 or front) else 0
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


# ================================================================ the robe's shoulders, back and sleeves

const ROBE_D := 0.0085         # how far the robe's back stands off her
const SLEEVE_D := 0.0105       # ...and its shoulders (a hair outside it: they overlap round the armhole)
const BELL_0 := 0.56           # the sleeve starts to open here (before the elbow)
const BELL_1 := 0.945          # and ends here in front (the cuff shows past it)
const BELL_LONG := 0.15        # how much further it runs behind the wrist, to its point
const BELL_DROP := 0.215        # how far its point hangs off the forearm


# How much of the bell's fall a point round the sleeve takes: 1 behind (under the forearm once the elbow bends), 0 in front.
static func _fall(phi: float) -> float:
	return pow(0.5 - 0.5 * sin(phi + 0.15), 1.5)


# The sleeve: x along the arm (before the bell's lengthening), phi round it from its top toward her front.
static func _sleeve_pt(side: float, x: float, phi: float, extra := 0.0) -> Vector3:
	var t := smoothstep(BELL_0 - 0.06, BELL_1, x) if x > BELL_0 - 0.06 else 0.0
	var f := _fall(phi)
	var xx := x + BELL_LONG * f * pow(t, 1.6)
	var d := lerpf(SLEEVE_D, 0.0135, smoothstep(0.24, 0.4, x)) + 0.046 * pow(t, 1.2) * (0.55 + 0.45 * absf(sin(phi)))
	# soft folds: long ones running down the bell, a few across the crook of the elbow
	d += 0.006 * t * sin(phi * 6.0 + 0.7) + 0.003 * exp(-pow((x - 0.6) / 0.05, 2.0)) * (0.5 + 0.5 * sin(x * 260.0 + 2.0 * cos(phi))) * smoothstep(-0.2, 0.7, sin(phi))
	var p := F.arm_point(side, minf(xx, 0.985), phi, d + extra)
	p.x = maxf(absf(p.x), xx if xx > 0.985 else 0.0) * side
	p.z -= BELL_DROP * f * pow(t, 1.35)
	p.y -= 0.02 * f * t
	return p


# The figure's rule up to the upper arm; then the upper arm and forearm only (the bell never follows the hand).
static func _sleeve_w(p: Vector3) -> Dictionary:
	var ax := absf(p.x)
	if ax < 0.45:
		return F.body_weights(p)
	var sd := ".l" if p.x > 0.0 else ".r"
	var lo := smoothstep(F.ELBOW_X - 0.045, F.ELBOW_X + 0.045, ax)
	return {"upperarm" + sd: 1.0 - lo + 0.0001, "lowerarm" + sd: lo + 0.0001}


static func _robe_top_mesh() -> ArrayMesh:
	if _cache.has("robe_top"):
		return _cache["robe_top"]
	var b := K.Bag.new()
	# the back and sides: a shell off her torso, from the waist up round the back of her neck (cut on its line in the shader)
	b.use(F.rule())
	b.group()
	b.paint(Color(0.35, 0, 0), P_ROBE)
	var rows := []
	var uvs := []
	var cols := 32
	var ys := []
	for i in 16:
		ys.append(lerpf(WAIST, 1.84, i / 15.0))
	for i in range(1, 7):
		ys.append(lerpf(1.84, 1.92, i / 6.0))
	for y: float in ys:
		var row := []
		var uvr := []
		# (starting a little inside the line, so no triangles are spent on the opening)
		var a0 := maxf(asin(clampf((_open_x(y) - 0.02) / maxf(F.torso_th(y, PI * 0.5, ROBE_D, 1.0).x, 0.05), 0.0, 0.99)) - 0.12, 0.2)
		for j in cols + 1:
			var th := lerpf(a0, TAU - a0, float(j) / cols)
			var dip: float = F._root_dip(y, PI * 0.5 - th)
			var d := lerpf(0.0068, ROBE_D, smoothstep(WAIST, WAIST + 0.06, y))
			row.append(F.torso_th(y, th, d - dip, 1.0))
			uvr.append(Vector2((th - PI) * 0.16, y))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false, uvs)
	# the sleeves
	b.use(_sleeve_w)
	var n := 20
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0.35, 0, 0), P_ROBE)
		var xs := []
		for x: float in F.arm_xs(F.ARM_X0, BELL_0 - 0.02):
			if xs.is_empty() or x - float(xs[-1]) > 0.0125:
				xs.append(x)
		for i in range(1, 15):
			xs.append(lerpf(BELL_0 - 0.02, BELL_1, i / 14.0))
		var srows := []
		var suv := []
		for x: float in xs:
			var row := []
			var uvr := []
			for j in n + 1:
				var phi := TAU * j / n + PI * 0.5     # (its seam in front of the arm)
				var t := smoothstep(0.6, BELL_1, x)
				row.append(_sleeve_pt(side, x, phi))
				uvr.append(Vector2((TAU * j / n) * lerpf(0.06, 0.12, t), x + 3.0 + side))
			srows.append(row)
			suv.append(uvr)
		var base: int = b.v.size()
		b.grid(srows, func(p: Vector3) -> Vector3:
			var c := F.arm_center(side, minf(absf(p.x), 0.985))
			var k := smoothstep(0.6, BELL_1, absf(p.x))
			return Vector3(0.0, p.y - c.y, p.z - c.z + 0.09 * k) if absf(p.x) > 0.3 else p - Vector3(0.1 * side, 1.78, 0.0), false, suv)
		# (each vertex: how thick its stars, how much it sways)
		for i in xs.size():
			for j in n + 1:
				var t := smoothstep(0.6, BELL_1, float(xs[i]))
				b.col[base + i * (n + 1) + j] = Color(0.35 + 0.5 * t, t * _fall(TAU * j / n + PI * 0.5), 0)
		# the opening's edge: a rolled silver cord
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SILVER)
		_cord(b, srows[-1], 0.0036, 6)
	# the robe's edge in front, over her shoulders and round behind her neck, and along its waist
	b.use(F.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SILVER)
	_cord(b, _robe_edge(), 0.0042, 6)
	var waist := []
	for j in 45:
		var th := lerpf(0.0, 1.0, j / 44.0)
		var a0 := _open_th(WAIST + 0.002)
		waist.append(F.torso_th(WAIST + 0.002, lerpf(a0, TAU - a0, th), 0.0068, 1.0))
	b.group()
	_cord(b, waist, 0.0026, 5)
	_cache["robe_top"] = b.commit()
	return _cache["robe_top"]


# A round cord along a path (joined up when its ends meet).
static func _cord(b, path: Array, r: float, sides: int) -> void:
	var closed: bool = (path[0] as Vector3).distance_to(path[-1]) < 1e-4
	var rings := []
	var n := path.size()
	var up := Vector3.ZERO
	for i in n:
		var p: Vector3 = path[i]
		var a: Vector3 = path[i - 1] if i > 0 else (path[n - 2] if closed else p)
		var c: Vector3 = path[i + 1] if i < n - 1 else (path[1] if closed else p)
		var t := (c - a).normalized()
		if up == Vector3.ZERO:
			up = t.cross(Vector3.UP if absf(t.y) < 0.8 else Vector3.RIGHT).normalized()
		up = (up - t * up.dot(t)).normalized()
		var s := t.cross(up)
		var ring := []
		for j in sides:
			var ph := TAU * j / sides
			ring.append(p + (up * cos(ph) + s * sin(ph)) * r)
		rings.append(ring)
	b.tube(rings, not closed)


# The angle (round from her front) where the robe's opening is at height y.
static func _open_th(y: float) -> float:
	var lo := 0.0
	var hi := PI * 0.5
	for k in 20:
		var m := (lo + hi) * 0.5
		if _robe_d(F.torso_th(y, m, ROBE_D, 1.0)) < 0.0:
			lo = m
		else:
			hi = m
	return (lo + hi) * 0.5


# (over the top of her shoulders it rides on the sleeve's head, a little further out)
static func _edge_d(i: int) -> float:
	return 0.0115 + 0.0085 * smoothstep(6.0, 0.0, float(i))


# The robe's edge from her left waist up over her left shoulder, round behind her neck and down to her right waist.
static func _robe_edge() -> Array:
	var half := []
	for i in 34:
		var y := lerpf(WAIST, 1.862, i / 33.0)
		half.append(F.torso_th(y, _open_th(y), lerpf(0.0085, 0.012, smoothstep(WAIST, WAIST + 0.08, y)) + 0.009 * smoothstep(1.765, 1.82, y) * smoothstep(1.9, 1.86, y), 1.0))
	var th0 := atan2((half[-1] as Vector3).x, (half[-1] as Vector3).z)
	for i in range(1, 19):
		var th := lerpf(th0, PI, i / 18.0)
		# (where the shell crosses the line at this angle: higher is nearer her neck)
		var lo := 1.84
		var hi := 1.93
		for k in 20:
			var m := (lo + hi) * 0.5
			if _robe_d(F.torso_th(m, th, _edge_d(i), 1.0)) > 0.0:
				lo = m
			else:
				hi = m
		half.append(F.torso_th((lo + hi) * 0.5, th, _edge_d(i), 1.0))
	var out := half.duplicate()
	for i in range(half.size() - 2, -1, -1):
		var p: Vector3 = half[i]
		out.append(Vector3(-p.x, p.y, p.z))
	for k in 2:
		var src := out.duplicate()
		for i in range(1, out.size() - 1):
			out[i] = (src[i - 1] as Vector3) * 0.25 + (src[i] as Vector3) * 0.5 + (src[i + 1] as Vector3) * 0.25
	return out


# ================================================================ silver: flower-stars, chains, cuffs, girdle

# A flower-star at c, facing n, `up` its upright: eight pointed petals, long and short by turns, each folded along a raised
# ridge, on a second row of slim leaves; a moonstone in a beaded setting at its heart. r its long petals' reach.
static func _flower(b, c: Vector3, n: Vector3, up: Vector3, r: float, low_k := 1.0) -> void:
	n = n.normalized()
	var ax := up.cross(n).normalized()
	var ay := n.cross(ax).normalized()
	b.paint(Color(1, 1, 1, 1), P_SILVER)
	for layer in 2:
		for i in 8:
			var a := TAU * (i + (0.5 if layer == 0 else 0.0)) / 8.0 + PI * 0.5
			var dv := ax * cos(a) + ay * sin(a)
			var sd := dv.cross(n).normalized()
			var long := i % 2 == 0
			var len := r * ((1.0 if long else 0.74) if layer == 1 else 0.62)
			if layer == 1 and i == 4:
				len *= low_k
			var hw := r * (0.165 if layer == 1 else 0.1)
			var lift := r * (0.1 if layer == 1 else 0.03)
			var pr := c + dv * r * 0.1 + n * lift
			var pm := c + dv * len * 0.46 + n * lift
			var pt := c + dv * len + n * lift * 0.35
			var ridge := n * r * 0.09
			b.group()
			var iv := [b.add(pr + sd * hw * 0.45), b.add(pr + ridge), b.add(pr - sd * hw * 0.45), b.add(pm + sd * hw), b.add(pm + ridge * 1.15),
					b.add(pm - sd * hw), b.add(pt), b.add(pm - n * r * 0.05)]
			b.group()
			for q in [[0, 1, 4, 1.0], [0, 4, 3, 1.0], [3, 4, 6, 1.0]]:
				b.tri(iv[q[0]], iv[q[1]], iv[q[2]], n + sd * 0.6)
			for q in [[1, 2, 4], [2, 5, 4], [5, 6, 4]]:
				b.tri(iv[q[0]], iv[q[1]], iv[q[2]], n - sd * 0.6)
			b.tri(iv[0], iv[3], iv[7], sd - n)
			b.tri(iv[3], iv[6], iv[7], sd - n)
			b.tri(iv[2], iv[7], iv[5], -sd - n)
			b.tri(iv[5], iv[7], iv[6], -sd - n)
	# the heart: a ring of beads round a domed stone
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		b.group()
		b.blob(c + (ax * cos(a) + ay * sin(a)) * r * 0.24 + n * r * 0.2, 2, 5, func(d: Vector3) -> Vector3: return d * r * 0.055)
	b.group()
	b.paint(Color(1, 1, 1), P_GEM)
	b.blob(c + n * r * 0.16, 4, 10, func(d: Vector3) -> Vector3: return ax * d.x * r * 0.19 + ay * d.y * r * 0.19 + n * d.z * r * 0.15)


# A pear-shaped drop hanging at p (its top), `s` its length.
static func _drop(b, p: Vector3, s: float, gem := true) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_SILVER)
	b.blob(p, 3, 6, func(d: Vector3) -> Vector3: return d * s * 0.2)
	b.group()
	b.paint(Color(1, 1, 1), P_GEM if gem else P_SILVER)
	b.blob(p - Vector3(0, s * 0.62, 0), 6, 8, func(d: Vector3) -> Vector3:
		return Vector3(d.x * s * 0.27, d.y * s * (0.5 if d.y > 0.0 else 0.32), d.z * s * 0.24) * (1.0 if d.y < 0.0 else 1.0))


# A beaded chain along pts (each bead a soft swell, so it reads as silver beads and never thins to a hair).
static func _chain(b, pts: Array, r: float, gap := 0.0095) -> void:
	var len := 0.0
	for i in pts.size() - 1:
		len += (pts[i] as Vector3).distance_to(pts[i + 1])
	var beads := maxi(int(len / gap), 2)
	var path: Array = K.spline(pts, beads * 3)
	b.group()
	b.paint(Color(1, 1, 1, 0.25), P_SILVER)
	var m: int = path.size() - 1
	b.round_tube(path, Vector3.BACK, 5, func(t: float) -> float: return r * (0.62 + 0.38 * absf(sin(t * m / 3.0 * PI))), true)


static func _ring_on_arm(b, side: float, prof: Array, kind: float, n := 22) -> void:
	b.group()
	b.paint(Color(1, 1, 1, kind), P_SILVER)
	var rings := []
	for e: Array in prof:
		var ring := []
		for j in n:
			ring.append(F.arm_point(side, float(e[0]), TAU * j / n, float(e[1])))
		rings.append(ring)
	b.tube(rings, false, [], true)


const CUFF := [[0.885, 0.0015], [0.887, 0.007], [0.892, 0.0095], [0.898, 0.0072], [0.93, 0.0066], [0.956, 0.0085], [0.968, 0.0125],
		[0.975, 0.0125], [0.979, 0.007], [0.979, 0.002]]


static func _on_front(x: float, y: float, d: float) -> Vector3:
	return F.torso_front(y, x, d, 1.0)


static func _jewels_mesh() -> ArrayMesh:
	if _cache.has("jewels"):
		return _cache["jewels"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		_ring_on_arm(b, side, CUFF, 0.5)
	# the sweetheart's edge: a silver cord along the neckline, as far as the robe
	var line := []
	for i in 45:
		var x := lerpf(-0.165, 0.165, i / 44.0)
		line.append(_on_front(x, _front_line(absf(x)), 0.0022))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SILVER)
	_cord(b, line, 0.0028, 6)
	# her breast: the flower-star at the sweetheart's point, three drops under it
	# (the cloth stands out a good 3 cm just under the neckline's point, so it is set on that, not on the skin above)
	var c := Vector3(0.0, NL_MID - 0.022, _on_front(0.0, NL_MID - 0.024, 0.0).z + 0.011)
	var n := Vector3(0, -0.22, 1).normalized()
	_flower(b, c, n, Vector3.UP, 0.064, 1.25)
	for e in [[0.0, 0.074, 0.036], [-0.023, 0.05, 0.028], [0.023, 0.05, 0.028]]:
		_drop(b, c + Vector3(e[0], -float(e[1]), -0.24 * float(e[1])), e[2])
	# her throat: a fine beaded chain from under the robe's edge, low on her collarbones, a small flower-star and a drop
	var pts := []
	for i in 13:
		var u := -1.0 + 2.0 * i / 12.0
		var x := u * 0.118
		var y := 1.797 + 0.082 * pow(absf(u), 1.6)
		pts.append(_on_front(x, y, 0.0035))
	_chain(b, pts, 0.0026, 0.0105)
	var tc := _on_front(0.0, 1.796, 0.0055)
	var tn := F.torso_normal(1.796, F.front_a(1.796, 0.0), 1.0)
	_flower(b, tc, tn, Vector3.UP, 0.026)
	_drop(b, _on_front(0.0, 1.769, 0.006), 0.02)
	for s: float in [-1.0, 1.0]:
		_drop(b, _on_front(0.03 * s, 1.797 + 0.082 * pow(0.03 / 0.118, 1.6) - 0.003, 0.005), 0.012)
	_cache["jewels"] = b.commit()
	return _cache["jewels"]


const BELT_Y := 1.404
const BELT_D := 0.0175


static func _girdle_mesh() -> ArrayMesh:
	if _cache.has("girdle"):
		return _cache["girdle"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the girdle: an engraved silver band, rolled at both edges, dipping a little in front
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_SILVER)
	var rings := []
	for e in [[-0.024, 0.006], [-0.0235, 0.018], [-0.019, 0.0205], [-0.0145, 0.018], [0.0145, 0.018], [0.019, 0.0205], [0.0235, 0.018], [0.024, 0.006]]:
		var ring := []
		for j in 52:
			var th := TAU * j / 52.0
			var y := BELT_Y + float(e[0]) * (1.0 + 0.2 * maxf(cos(th), 0.0)) - 0.012 * pow(maxf(cos(th), 0.0), 3.0)
			ring.append(F.torso_th(y, th, float(e[1]), 1.0))
		rings.append(ring)
	b.tube(rings, false, [], true)
	var fy := BELT_Y - 0.012
	var c := _on_front(0.0, fy, 0.026)
	_flower(b, c, Vector3(0, 0.06, 1), Vector3.UP, 0.098, 1.4)
	for s: float in [-1.0, 1.0]:
		var th := 0.78 * s
		var p := F.torso_th(BELT_Y - 0.006, th, 0.021, 1.0)
		_flower(b, p, F.torso_normal(BELT_Y, PI * 0.5 - th, 1.0), Vector3.UP, 0.036)
	# two strands down the gown, ending in a star and a crescent; and a swag on each side to the smaller stars
	b.use(F.skirt_rule())
	for s: float in [-1.0, 1.0]:
		var low := 0.84 if s > 0.0 else 0.94
		var pts := []
		for i in 15:
			var y := lerpf(fy - 0.06, low, i / 14.0)
			pts.append(_on_gown(y, s * lerpf(0.016, 0.03, i / 14.0), 0.0065))
		_chain(b, pts, 0.005, 0.022)
		var e := _on_gown(low - 0.022, s * 0.03, 0.009)
		if s > 0.0:
			_moon_charm(b, e, 0.034)
			_drop(b, _on_gown(low - 0.06, s * 0.03, 0.008), 0.022)
		else:
			_flower(b, e, Vector3(0, 0, 1), Vector3.UP, 0.036, 1.2)
			_drop(b, _on_gown(low - 0.066, s * 0.03, 0.008), 0.022)
		var swag := []
		for i in 11:
			var t := i / 10.0
			var th := lerpf(0.3, 0.78, t)
			swag.append(F.torso_th(fy - 0.03 - 0.05 * sin(PI * t) + 0.012 * t, th * s, 0.0135, 1.0))
		_chain(b, swag, 0.003, 0.014)
	_cache["girdle"] = b.commit()
	return _cache["girdle"]


# A crescent charm, horns up.
static func _moon_charm(b, c: Vector3, r: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SILVER)
	var rings := []
	for i in 17:
		var t := -1.0 + 2.0 * i / 16.0
		var a := -PI * 0.5 + t * 2.3
		var w := r * (0.19 * pow(maxf(1.0 - t * t, 0.0), 0.72) + 0.02)
		var od := Vector3(cos(a), sin(a), 0)
		var ring := []
		for j in 8:
			var ph := TAU * j / 8.0
			ring.append(c + od * (r - w + cos(ph) * w) + Vector3(0, 0, sin(ph) * (0.0015 + w * 0.5)))
		rings.append(ring)
	b.tube(rings, true)


# ================================================================ the gown's skirt

# Below the hips: [y, half width, half depth in front, half depth behind]: a slim column, opening a little at the floor.
const COLUMN := [[0.0, 0.365, 0.335, 0.37], [0.12, 0.33, 0.31, 0.325], [0.3, 0.3, 0.285, 0.28], [0.6, 0.28, 0.265, 0.24],
		[0.9, 0.278, 0.264, 0.228], [1.08, 0.276, 0.246, 0.22], [1.2, 0.264, 0.21, 0.21]]
const EASE := [[1.12, 0.042], [1.25, 0.02], [1.35, 0.008], [1.42, 0.006]]
const ZC := -0.02
const GOWN_TOP := 1.4


static var _tabs := {}


static func _column(tab: Array, y: float, th: float) -> Vector3:
	if not _tabs.has(tab):
		_tabs[tab] = [1, 2, 3].map(func(k): return tab.map(func(r): return [r[0], r[k]]))
	var t3: Array = _tabs[tab]
	var hw := K.curve(t3[0], y)
	var hf := K.curve(t3[1], y)
	var hb := K.curve(t3[2], y)
	var c := cos(th)
	return Vector3(sin(th) * hw, y, ZC + c * lerpf(hb, hf, smoothstep(-0.6, 0.6, c)))


static func _gown_pt(y: float, th: float) -> Vector3:
	var p := _column(COLUMN, y, th)
	var fk := smoothstep(1.0, 0.1, y)
	var fold := 1.0 + fk * (0.024 * sin(th * 8.0 + 0.5 * sin(th * 3.0)) + 0.008 * sin(th * 17.0 + 1.0) * fk)
	p.x *= fold
	p.z = ZC + (p.z - ZC) * fold
	var k := smoothstep(1.2, 1.0, y)
	if k >= 1.0:
		return p
	var yf := maxf(y, F.HIP_Y)
	var fit := F.torso_th(yf, th, K.curve(EASE, yf), 1.0)
	fit.y = y
	return fit.lerp(p, k)


# A point on the gown's front at x, d in front of it.
static func _on_gown(y: float, x: float, d: float) -> Vector3:
	var th := asin(clampf(x / maxf(_gown_pt(y, PI * 0.5).x, 0.1), -1.0, 1.0))
	for k in 3:
		th += (x - _gown_pt(y, th).x) / 0.25
	return _gown_pt(y, th) + Vector3(0, 0, d)


static func _gown_mesh() -> ArrayMesh:
	if _cache.has("gown"):
		return _cache["gown"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	b.paint(Color(1, 1, 1), P_GOWN)
	var m := 54
	var rows := []
	var uvs := []
	for i in 28:
		var y := lerpf(GOWN_TOP, 0.012, pow(i / 27.0, 0.85))
		var row := []
		var uvr := []
		for j in m + 1:
			var th := -PI + TAU * j / m
			row.append(_gown_pt(y, th))
			uvr.append(Vector2(th * 0.32, y))
		rows.append(row)
		uvs.append(uvr)
	# (a turned-in edge at the hem, so the gown has a thickness seen from below)
	var inner := []
	for p: Vector3 in rows[-1]:
		var d := Vector2(p.x, p.z - ZC).normalized() * 0.008
		inner.append(Vector3(p.x - d.x, p.y + 0.02, p.z - d.y))
	rows.append(inner)
	uvs.append((uvs[-1] as Array).duplicate())
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - ZC), false, uvs)
	_cache["gown"] = b.commit()
	return _cache["gown"]


const THIGH_HIDDEN := 0.42      # (her stockings above this never come out from under the gown)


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
		b.paint(Color(1, 1, 1, 1), P_SILVER)
		F.foot(b, side, 0.003)
	_cache["legs"] = TH.cull(b.commit(), func(_c: Vector3, part: float, cs: Array) -> bool:
		return part == P_STOCK and cs.all(func(p: Vector3) -> bool: return p.y > THIGH_HIDDEN))
	return _cache["legs"]


# ================================================================ the robe's train (on Krampus's four coat panels)

const TRAIN := [[0.0, 0.5, 0.385, 0.6], [0.12, 0.47, 0.375, 0.545], [0.3, 0.42, 0.35, 0.455], [0.6, 0.355, 0.31, 0.35],
		[0.9, 0.318, 0.297, 0.278], [1.08, 0.306, 0.274, 0.252], [1.2, 0.29, 0.236, 0.24]]
const TRAIN_EASE := [[1.12, 0.06], [1.2, 0.045], [1.3, 0.026], [1.41, 0.0115]]
const POINTS := 7              # its hem's long points
const FRONT_FOLLOW := 0.6


# The opening's edge (half of it, as an angle round her): narrow at her waist and hips, swept
# back toward the floor (set so the edge falls in one straight sweep, with no knee where her hips are widest).
static func _train_gap(y: float) -> float:
	return K.curve([[0.3, 1.02], [0.6, 0.94], [0.9, 0.79], [1.12, 0.65], [1.26, 0.64], [1.41, 0.72]], y)


# The hem along the train (f 0 .. 1 from edge to edge): long pointed petals, longest behind her.
static func _train_hem(f: float) -> float:
	var back := sin(PI * f)
	return lerpf(0.17, 0.03, pow(back, 0.8)) + 0.17 * _petal(f)


# How far up the side of its petal a place along the hem is: 0 at the petal's point, 1 in the notch between two (their sides
# full and rounded, like a flower's, so the hem never reads as a bat's wing).
static func _petal(f: float) -> float:
	var u := absf(fposmod(f * POINTS, 1.0) - 0.5) * 2.0
	return 0.38 * u + 0.62 * pow(u, 3.5)


static func _train_pt(y: float, th: float) -> Vector3:
	var p := _column(TRAIN, y, th)
	var fk := smoothstep(1.05, 0.2, y)
	var fold := 1.0 + fk * (0.03 * sin(th * 7.0 + 0.4) + 0.01 * sin(th * 15.0 + 2.0))
	p.x *= fold
	p.z = ZC + (p.z - ZC) * fold
	var k := smoothstep(1.22, 1.0, y)
	if k >= 1.0:
		return p
	var yf := maxf(y, F.HIP_Y)
	var fit := F.torso_th(yf, th, K.curve(TRAIN_EASE, yf), 1.0)
	fit.y = y
	return fit.lerp(p, k)


# The body's at the girdle, the four coat panels below (prismatic_seraph.gd _coat_w).
static func _train_w(p: Vector3) -> Dictionary:
	var dz := p.z + 0.01
	var a := absf(atan2(p.x, dz))
	var h := smoothstep(1.35, 1.02, p.y)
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


static func _train_mesh() -> ArrayMesh:
	if _cache.has("train"):
		return _cache["train"]
	var b := K.Bag.new()
	b.use(_train_w)
	b.group()
	b.paint(Color(1, 1, 1), P_ROBE)
	var cols := POINTS * 8
	var nr := 23
	var rows := []
	var uvs := []
	var cs := []
	for i in nr + 1:
		var row := []
		var uvr := []
		for j in cols + 1:
			var f := float(j) / cols
			var y := lerpf(BELT_Y, _train_hem(f), pow(float(i) / nr, 0.92))
			var gp := _train_gap(y)
			var th := lerpf(gp, TAU - gp, f)
			var p := _train_pt(y, th)
			# (the points lift and flick outward a little at the very end)
			var tip := smoothstep(0.75, 1.0, float(i) / nr) * (1.0 - _petal(f))
			var od := Vector3(p.x, 0, p.z - ZC).normalized()
			row.append(p + od * 0.022 * tip * tip)
			uvr.append(Vector2((th - PI) * 0.5, y))
			cs.append(Color(lerpf(0.35, 1.0, smoothstep(1.1, 0.15, y)), smoothstep(1.0, 0.1, y), 0))
		rows.append(row)
		uvs.append(uvr)
	var base: int = b.v.size()
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - ZC), false, uvs)
	for i in cs.size():
		b.col[base + i] = cs[i]
	# its edge: a rolled silver cord down each front and along the hem's points
	var edge := []
	for i in nr + 1:
		edge.append(rows[i][0])
	for j in range(1, cols + 1):
		edge.append(rows[nr][j])
	for i in range(nr - 1, -1, -1):
		edge.append(rows[i][cols])
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SILVER)
	_cord(b, edge, 0.004, 5)
	# (the cord sways with the cloth it edges)
	_cache["train"] = b.commit()
	return _cache["train"]


# ================================================================ the material

static func material(skin_hex: String, two_sided: bool, no_shadows := false, cut := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	return K.material("moon_priestess" + ("2" if two_sided else "") + ("n" if no_shadows else "") + ("c" if cut else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s%s;\n%s" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else "", "#define ROBE_CUT\n" if cut else ""]) + _code(), params)


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var lines := "const float NL_MID = %.4f;\nconst float NL_TOP = %.4f;\nconst float NL_BACK = %.4f;\nconst float NECK_R = %.4f;\n" % [
			NL_MID, NL_TOP, NL_BACK, NECK_R]
	var code := SHADER.replace("$LINES", lines).replace("$STARS", WINGS.STARS_GLSL).replace("$CLEAVE", F.cleave_code().get_slice("// the fold where", 0))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 satin_col; uniform vec3 satin_shade_col; uniform vec3 satin_hi_col;
uniform vec3 navy_col; uniform vec3 navy_deep_col; uniform vec3 navy_hi_col; uniform vec3 lining_col;
uniform vec3 silver_col; uniform vec3 silver_dark_col; uniform vec3 silver_hi_col;
uniform vec3 gem_col; uniform vec3 star_col; uniform vec3 stockings_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
$LINES

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	// the sleeves' falls stir a little in the air, slowly (their edge's cord is close by and moves the same way)
	float sway = 0.0;
	float ax = abs(rp.x);
	if (part > 2.5 && part < 4.5 && ax > 0.7 && rp.y > 1.6) {
		sway = smoothstep(0.7, 1.05, ax) * smoothstep(-0.05, -0.22, rp.z);
		VERTEX.z += 0.007 * sway * sin(TIME * 1.1 + ax * 5.0 + sign(rp.x));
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
$STARS
$CLEAVE

float neck_line(vec3 p) {
	float ax = abs(p.x);
	float front = smoothstep(-0.03, 0.05, p.z);
	float nf;
	if (ax < 0.085) {
		float t = ax / 0.085;
		nf = NL_MID + (NL_TOP - NL_MID) * sqrt(max(1.0 - (1.0 - t) * (1.0 - t), 0.0));
	} else {
		nf = NL_TOP - 0.012 * smoothstep(0.085, 0.17, ax);
	}
	return mix(NL_BACK, nf, front);
}

// moon_priestess.gd _robe_d
float robe_d(vec3 p) {
	float d = 1.0;
	if (p.z > 0.0) { d = abs(p.x) - (0.112 + 0.04 * smoothstep(1.41, 1.6, p.y) - 0.04 * smoothstep(1.7, 1.89, p.y)); }
	if (p.y > 1.8) { d = min(d, length(vec2(p.x, p.z + 0.004)) - NECK_R); }
	return d;
}

// Satin: it takes its light in long soft bands (from the reflected direction), deep in the folds that turn away.
vec3 satin(vec3 deep, vec3 mid, vec3 hi, vec3 wn, vec3 wv, float ndv) {
	float ry = reflect(-wv, wn).y;
	vec3 c = mix(deep, mid, smoothstep(0.05, 0.75, ndv));
	c = mix(c, hi, 0.4 * smoothstep(-0.1, 0.8, ry) * smoothstep(0.15, 0.6, ndv));
	return c;
}

// The moon's phases embroidered in a row: q in metres (along, up), one moon to each `cell`. Returns the thread's coverage.
float phases(vec2 q, float cell, float r) {
	float g = q.x / cell;
	float id = floor(g);
	vec2 p = vec2((g - id - 0.5) * cell, q.y) / r;
	float k = mod(id, 8.0);                      // 0 full .. 4 new .. 8 full
	float ph = 1.0 - abs(k - 4.0) / 4.0;         // how much is dark
	float s = k < 4.0 ? 1.0 : -1.0;
	float fw = max(fwidth(q.x) + fwidth(q.y), 1e-5) / r * 0.7;
	float disc = 1.0 - smoothstep(1.0 - fw, 1.0 + fw, length(p));
	float edge = cos((1.0 - ph) * 3.14159) * sqrt(max(1.0 - p.y * p.y, 0.0));
	float lit = ph < 0.01 ? 1.0 : smoothstep(edge - fw, edge + fw, p.x * s);
	float ring = 1.0 - smoothstep(0.09, 0.09 + fw, abs(length(p) - 1.0));
	return max(disc * lit, ring * 0.75);
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.6;
	float spec = 0.35;
	float metal = 0.0;
	float rim = 0.15;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 nv = dot(NORMAL, NORMAL) > 1e-12 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	NORMAL = nv;
	vec3 vv = normalize(VIEW);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(vv, 0.0)).xyz);
	float ndv = clamp(dot(nv, vv), 0.0, 1.0);
	bool skin = part < 0.5;
	if (part > 0.5 && part < 1.5) {
		// the bodice: satin, a fine seam under and up through each cup and down the ribs; skin above the sweetheart
		float nl = neck_line(rp);
		// (under the waist, where only another set's slit skirt could show it, she is bare)
		skin = rp.y > nl || rp.y < 1.3;
		if (!skin) {
			c = satin(satin_shade_col, satin_col, satin_hi_col, wn, wv, ndv);
			float ax = abs(rp.x);
			float fr = smoothstep(0.0, 0.04, rp.z);
			vec2 bq = vec2(ax - 0.087, (rp.y - 1.634) * 1.08);
			float under = band(length(bq) - 0.098, 0.0009) * smoothstep(0.02, -0.03, bq.y + 0.3 * bq.x) * smoothstep(0.004, 0.02, ax);
			c = mix(c, satin_shade_col * 0.85, clamp(under, 0.0, 1.0) * 0.6 * fr);
			// midnight panels at her sides, from under each cup down to the girdle, piped in silver
			float pd = 0.052 + 0.045 * smoothstep(1.4, 1.58, rp.y) - ax;                    // < 0 inside the panel
			pd = max(pd, 0.0985 - length(bq));
			pd = max(pd, rp.y - 1.665);
			vec3 pn = mix(navy_deep_col, navy_col, 0.35 + 0.65 * ndv);
			float ps = stars(vec2(ax, rp.y) + 2.0, 0.021, 0.0026, 0.4, 17, 0.0);
			pn = mix(pn, star_col, ps);
			float pk = rp.z > 0.0 ? inside(pd) : inside(rp.y - 1.6);
			c = mix(c, pn, pk);
			c = mix(c, silver_hi_col * 0.94, band(pd, 0.0021) * fr);
			c *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.006, nl - rp.y)) * exp(-pow(ax / 0.03, 2.0)) * fr;
			rough = 0.68; spec = 0.2;
			back = c * 0.12;
			emit = c * 0.46;
		}
	}
	if (skin) {
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		if (part > 0.5 && rp.y > 1.5) { c *= cleave_ao(rp); }
		back = mix(skin_col * vec3(0.55, 0.4, 0.38) * 0.45, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		rough = 0.52; spec = 0.4;
	} else if (part > 1.5 && part < 2.5) {
		// the gown: moon-silver satin; round its hem a midnight band with the moon's phases in silver thread
		c = satin(satin_shade_col, satin_col, satin_hi_col, wn, wv, ndv);
		c *= mix(0.93, 1.0, smoothstep(0.1, 0.6, rp.y));
		rough = 0.68; spec = 0.2;
		back = c * 0.12;
		emit = c * 0.3;
		float hb = inside(rp.y - 0.135);
		vec3 nb = mix(navy_deep_col, navy_col, 0.35 + 0.65 * ndv);
		float th = phases(vec2(UV.x, rp.y - 0.075), 0.0628, 0.021);
		float bx = abs(fract(UV.x / 0.0628 + 0.5) - 0.5) * 0.0628;
		float dots = 1.0 - smoothstep(0.0022, 0.0036, length(vec2(bx, rp.y - 0.075)));
		nb = mix(nb, silver_col, clamp(th + dots, 0.0, 1.0) * 0.92);
		// two tall midnight gores rising from the hem to a point under the girdle, piped in silver, stars thickening down them
		float ga = abs(UV.x) / 0.32;
		float gy = clamp((1.2 - rp.y) / 1.1, 0.0, 1.0);
		float gd = (abs(ga - 0.47) - 0.235 * pow(gy, 0.85)) * 0.3;
		vec3 gn = mix(navy_deep_col, navy_col, 0.35 + 0.65 * ndv);
		float gs2 = max(stars(vec2(UV.x, rp.y) + 5.0, 0.021, 0.0026, 0.15 + 0.4 * gy, 23, 0.0), stars(vec2(UV.x, rp.y) + 9.0, 0.062, 0.0085, 0.1 + 0.4 * gy, 61, 1.0));
		gn = mix(gn, star_col, gs2);
		float gk = inside(gd) * step(rp.y, 1.2);
		c = mix(c, gn, gk);
		c = mix(c, silver_hi_col * 0.94, band(gd, 0.0026) * smoothstep(1.2, 1.17, rp.y));
		emit = c * 0.36;
		c = mix(c, nb, hb);
		float ed = band(rp.y - 0.136, 0.0032) + band(rp.y - 0.018, 0.0028);
		c = mix(c, silver_hi_col * 0.94, clamp(ed, 0.0, 1.0));
		emit = max(emit, silver_col * 0.3 * th * hb);
		if (!FRONT_FACING) { c = mix(satin_shade_col, navy_col, 0.35) * 0.8; emit *= 0.0; }
	} else if (part > 2.5 && part < 3.5) {
		// the robe: midnight satin, bluer where the light runs along it, star flecks thickening toward its hems; its lining moonlit
		// blue
#ifdef ROBE_CUT
		if (robe_d(rp) < 0.0 || rp.y > 1.93) { discard; }
#endif
		if (FRONT_FACING) {
			c = satin(navy_deep_col, navy_col, navy_hi_col, wn, wv, ndv);
			// (a breath of deeper and lighter night, like thin cloud)
			c *= 0.93 + 0.16 * n3(vec3(UV * 9.0, 2.0));
			float st = stars(UV + 5.0, 0.021, 0.0025, 0.12 + 0.5 * vcol.r, 3, 0.0);
			st = max(st, stars(UV + 9.0, 0.062, 0.0085, 0.1 + 0.42 * vcol.r, 41, 1.0));
			c = mix(c, star_col, clamp(st, 0.0, 1.0));
			emit = c * 0.45 + star_col * st * 0.4;
		} else {
			c = mix(navy_col, lining_col, 0.35 + 0.65 * smoothstep(0.1, 0.8, ndv));
			emit = c * 0.4;
		}
		// (hardly any plain gloss or rim: in the sun they lay over the navy as grey patches)
		rough = 0.85; spec = 0.08; rim = 0.0;
	} else if (part > 3.5 && part < 4.5) {
		// silver: polished, its reflections painted (a bright sky over a dusk-blue ground), so it stays silver in any light: a real
		// mirror here only shows the flat sky and goes a dull grey
		float ry = reflect(-wv, wn).y;
		c = mix(silver_dark_col, silver_col, smoothstep(-0.8, 0.05, ry));
		c = mix(c, silver_hi_col, smoothstep(0.0, 0.6, ry) * 0.8);
		if (vcol.a > 0.4 && vcol.a < 0.6) {
			// engraved: a row of little crescents between two fine lines
			float across = abs(rp.x) > 0.6 ? (abs(rp.x) - 0.93) / 0.03 : (rp.y - 1.4) / 0.0145;
			float n = abs(rp.x) > 0.6 ? 14.0 : 44.0;
			float along = UV.x * n;
			float fade = 1.0 - smoothstep(0.3, 0.8, fwidth(along));
			vec2 q = vec2((fract(along) - 0.5) * (abs(rp.x) > 0.6 ? 1.5 : 1.75), across);
			float cr = inside(length(q) - 0.62) * (1.0 - inside(length(q - vec2(0.26, 0.0)) - 0.5));
			c = mix(c, silver_dark_col * 0.75, cr * 0.65 * fade * inside(abs(across) - 0.9));
		}
		emit = silver_col * 0.2;
		rough = 0.22; spec = 0.6; metal = 0.35;
	} else if (part > 4.5 && part < 5.5) {
		// moonstone: pale blue, lit softly from within
		float f = pow(ndv, 3.0);
		c = mix(gem_col * 0.9, vec3(1.0), f * 0.5);
		emit = gem_col * 0.5;
		rough = 0.1; spec = 0.8;
	} else if (part > 5.5) {
		c = stockings_col * (0.9 + 0.1 * ndv);
		rough = 0.7; spec = 0.3;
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
