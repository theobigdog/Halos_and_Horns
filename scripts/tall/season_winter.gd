# Winter (angel; Dec 8 night, the Four Seasons: Ted's pick, "Mother Nature as Spring, Summer, Autumn, Winter"). An
# ORIGINAL design (the SDXL pictures in tools/previews/concepts/beasts/season_winter_*.png were mood only): a noble,
# kindly old frost king on the tall men's figure (tall_figure_m.gd, M).
#   - his head (season_winter_head.gd): silver hair swept back, a well-groomed silver beard, frost on his brows, ice-blue
#     eyes, a gentle smile;
#   - a long pale-blue coat: fitted over his chest to a sash at the waist, then a long skirt open down the front to
#     mid-calf, its front edges and hem faced in white and embroidered in silver frost (ferns of rime, little
#     snowflakes); the skirt swings on Krampus's four coat panels (krampus.gd CoatPanels: the helper bones every
#     skeleton already has), and the legs keep a little less of their swing under it (gown_modifier.gd);
#   - a white fur mantle over his shoulders and upper back (the coat's own surface pushed out, so the two are one piece:
#     a rounded fur hem, a V at his throat), carried out over the tops of his sleeves, with a thick fur collar round the
#     back of his neck and a little snow lying on his shoulders;
#   - a silver snowflake brooch with an ice stone where the mantle closes; a sash with an ice-stone buckle; white fur
#     cuffs; slate trousers in tall dark boots with silver toe caps;
#   - his crown (crown(), "ice_spire_crown"): a silver circlet with a ring of ice spires, the tallest at the front;
#   - wings of frosted feathers, white to ice blue, their flight feathers tipped with clear ice and a few icicles hanging
#     from the trailing edge, in span sections (Arm, Forearm, Hand) for the articulated wing system (the Pearly-gates
#     Bouncer's structure, copied).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag; one
# shader (SHADER) paints everything but his face and his wings from the rest position, part id, COLOR and UVs.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/season_winter_head.gd")
const KR = preload("res://scripts/tall/krampus.gd")

const NAME := "SeasonWinter"
const LABEL := "Winter"
const ROLE := "angel"
const CROWN := "ice_spire_crown"
const CROWN_LABEL := "Crown of ice spires"
# (his skin as drawn: another man's upper or lower under his head takes it)
const PALETTE := {
	"skin": "#eccdb8",
	"coat": "#a9c8e6", "coat_dark": "#5f83ad", "facing": "#f4f7fb", "lining": "#dce8f4",
	"silver": "#d7e0ea", "silver_dark": "#69798c", "silver_hi": "#ffffff",
	"fur": "#f2eee6", "fur_shade": "#bab6af", "snow": "#ffffff",
	"ice": "#c6ecff", "ice_deep": "#3f8fd0",
	"sash": "#3d6293", "trouser": "#4f5d72", "boot": "#2c3341", "sole": "#1c2029",
}

# Part ids (CUSTOM0.w, SHADER).
const P_SKIN := 0.0
const P_COAT := 1.0        # COLOR.a: 1 the body, 0.8 the skirt (UV: around from its right front edge, in m; UV2.x the row's length), 0.7 white facing, 0.6 a sleeve
const P_FUR := 2.0         # COLOR.a: 1 the mantle, 0.6 a cuff, 0.4 the collar
const P_SILVER := 3.0
const P_ICE := 4.0
const P_TROUSER := 5.0
const P_BOOT := 6.0        # COLOR.a: 1 the leather, 0.5 the sole, 0.3 the toe cap
const P_SASH := 7.0

const LEG_SWING := {
	"keep": {"upperleg.l": 0.8, "upperleg.r": 0.8, "lowerleg.l": 0.8, "lowerleg.r": 0.8},
	"crouched": {"upperleg.l": 0.5, "upperleg.r": 0.5, "lowerleg.l": 0.65, "lowerleg.r": 0.65},
}

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(H.PALETTE["skin"])
	var m := material(skin, false)
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "WT_Body", _body_mesh(), m)
			K.put(sk, "WT_Coat", _coat_mesh(), m)
			K.put(sk, "WT_Skirt", KR.CoatPanels.remapped(_skirt_mesh(), sk, panels), material(skin, true))
			K.put(sk, "WT_Trims", _trims_mesh(), m)
			if panels:
				var cp: SkeletonModifier3D = KR.CoatPanels.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)
			# (the long coat shortens his stride a little: gown_modifier.gd, before the rig's crouch)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "CoatStride"
			swing.keep = LEG_SWING["keep"]
			swing.crouched = LEG_SWING["crouched"]
			sk.add_child(swing)
		"lower":
			K.put(sk, "WT_Legs", _legs_mesh(), m)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ small tools

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _smaxf(a: float, b: float, k: float) -> float:
	return 0.5 * (a + b + sqrt((a - b) * (a - b) + k * k))


# The torso angle (M.torso_point's a) of a point near the torso.
static func _surf_a(p: Vector3) -> float:
	var y := clampf(p.y, M.CROTCH_Y, M.TOP_Y)
	var hw := K.curve(M._col(M.TORSO, 1), y)
	var hd := K.curve(M._col(M.TORSO, 2), y)
	var zc := K.curve(M._col(M.TORSO, 3), y)
	return atan2((p.z - zc) / hd, p.x / hw)


static func _surf_n(p: Vector3) -> Vector3:
	return M.torso_normal(clampf(p.y, 1.0, 1.94), _surf_a(p), 1.0)


# A lathe round `axis` through c: prof = [[r, h], ...] (bottom middle, out, up, back in at the top).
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


# A ring round c in the plane facing `nrm`: radius R, wire r.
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


# A flat-faceted gem (an ice stone) at c facing n: a crown of facets over a girdle, a short pavilion behind.
static func _gem(b, c: Vector3, n: Vector3, r: float, h: float, segs := 8) -> void:
	var nn := n.normalized()
	var x0 := Vector3.UP.cross(nn)
	if x0.length_squared() < 0.01:
		x0 = Vector3.RIGHT
	b.group()
	_lathe(b, c - nn * h * 0.5, nn, x0, [[0.0, 0.0], [r * 0.7, h * 0.25], [r, h * 0.5], [r * 0.62, h * 0.9], [r * 0.001, h]], segs)


# ================================================================ the coat's shape

const WAIST := 1.3             # the coat body's bottom (inside the skirt's top, under the sash)
const SASH_Y := Vector2(1.318, 1.392)
const SKIRT_TOP := 1.37
const HEM_Y := 0.45            # the skirt's hem
const FUR := 0.024             # the mantle's thickness
const BROOCH_Y := 1.79         # the mantle's V closes here at his throat


# How far the coat stands off his body at (y, a): a little room over the chest, falling straight past the belly.
const FRONT_FILL := [[1.25, 0.008], [1.36, 0.014], [1.45, 0.018], [1.55, 0.017], [1.64, 0.014], [1.72, 0.011], [1.8, 0.007],
		[1.87, 0.002], [1.95, 0.0]]
static func coat_d(y: float, a: float) -> float:
	var s := sin(a)
	var front := smoothstep(0.15, 0.8, s)
	var back := smoothstep(0.2, 0.85, -s)
	return 0.01 + K.curve(FRONT_FILL, y) * front + 0.004 * back * g(y - 1.68, 0.12)


# The mantle's hem by the angle from his front (th, 0 his front, PI his back) and x: lowest down his back, up under
# his arms, a V at his throat closing at the brooch; tufted.
const MANTLE_HEM := [[0.0, 1.63], [0.6, 1.636], [1.0, 1.665], [1.35, 1.705], [1.57, 1.718], [1.8, 1.7], [2.2, 1.64],
		[2.7, 1.575], [3.1416, 1.56]]
static func mantle_hem(th: float, x: float) -> float:
	var at := absf(wrapf(th, -PI, PI))
	var h := K.curve(MANTLE_HEM, at)
	var v := BROOCH_Y - 2.0 * absf(x)
	h = _smaxf(h, v, 0.012) * (1.0 if absf(x) < 0.12 else 0.0) + h * (0.0 if absf(x) < 0.12 else 1.0)
	# the fur's tufts along its edge (soft scallops)
	h -= 0.006 * (0.5 + 0.5 * sin(at * 23.0 + 0.7)) * smoothstep(0.02, 0.06, absf(x) + at * 0.1)
	return h


static func _th(a: float) -> float:
	return PI * 0.5 - a


# The mantle's fur over the coat at height y, `over` metres above its hem: a rounded fur roll at the hem, full above.
static func _fur_t(over: float) -> float:
	if over <= 0.0:
		return 0.0
	var t := clampf(over / 0.03, 0.0, 1.0)
	return FUR * sqrt(1.0 - (1.0 - t) * (1.0 - t))


# A point on the coat at (y, a): `extra` further out. The mantle's fur is added above its hem.
static func coat_pt(y: float, a: float, extra := 0.0, fur := true) -> Vector3:
	var d := coat_d(y, a) + extra
	if fur:
		var p0 := M.torso_point(minf(y, M.TOP_Y), a, 1.0)
		d += _fur_t(y - mantle_hem(_th(a), p0.x))
	var dip := M._root_dip(y, a) * 2.5
	return M.torso_out(y, a, d - dip, 1.0)


# ================================================================ the body: hands and the hips under the skirt

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the trousers over his hips (seen up the open front of the skirt), up inside the coat
	b.paint(Color(1, 1, 1, 1), P_TROUSER)
	M.torso(b, 32, 1.0, 0.004, M.CROTCH_Y, 1.33)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.arm_tube(b, side, 0.86, 0.985, 0.0, 16, false)
		b.group()
		M.hand(b, side)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# ================================================================ the coat: body, mantle, sleeves, collar

static func _coat_mesh() -> ArrayMesh:
	if _cache.has("coat"):
		return _cache["coat"]
	var b := K.Bag.new()
	b.use(M.rule())
	var cols := 60
	var angs := []
	for j in cols + 1:
		angs.append(-PI * 0.5 + TAU * float(j) / cols)     # (from his back round by his left, his front, his right)
	# ---- the coat's body from the waist up to the mantle's hem (closed down the front)
	b.paint(Color(1, 1, 1, 1), P_COAT)
	var hems := []
	for a: float in angs:
		var p0 := M.torso_point(1.7, a, 1.0)
		hems.append(mantle_hem(_th(a), p0.x))
	var nb := 22
	var grid := []
	for i in nb + 1:
		var v := float(i) / nb
		var row := []
		for j in cols + 1:
			var y := lerpf(WAIST, float(hems[j]), v)
			row.append(coat_pt(y, angs[j], 0.0, false))
		grid.append(row)
	b.grid(grid, func(p: Vector3) -> Vector3: return _surf_n(p))
	# ---- the mantle: from its hem (the coat's top row) up round his neck, the fur rising in a rounded roll
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FUR)
	var nm := 20
	var mg := []
	for i in nm + 1:
		var v := float(i) / nm
		var row := []
		for j in cols + 1:
			var a: float = angs[j]
			var h0: float = hems[j]
			var top := lerpf(1.905, 1.895, smoothstep(0.5, 0.0, absf(_th(a))))
			# (rows crowd at the hem, where the fur rolls over)
			var y := lerpf(h0, top, pow(v, 1.6))
			var p := coat_pt(y, a)
			row.append(p)
		mg.append(row)
	b.grid(mg, func(p: Vector3) -> Vector3:
		var n := _surf_n(p)
		return (n + Vector3(0, 0.6 * smoothstep(1.8, 1.9, p.y), 0)).normalized())
	# ---- the sleeves (each grown out of the coat at its root; the mantle's fur over its top)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_COAT)
		var rings := []
		var furs := []
		for x: float in _sleeve_xs():
			var ring := []
			for j in 26:
				ring.append(_sleeve_pt(side, x, TAU * j / 26.0))
				# (COLOR.r: 0.5 on the mantle's edge, more on the fur, linear in x so it interpolates true)
				furs.append(clampf(0.5 + (_arm_edge(TAU * j / 26.0) - x) * 25.0, 0.0, 1.0))
			rings.append(ring)
		var base: int = b.v.size()
		b.tube(rings, false)
		for k in furs.size():
			b.col[base + k] = Color(furs[k], 1, 1, 0.6)
	_cache["coat"] = b.commit()
	return _cache["coat"]


# The sleeve's ring positions: close at the root and round the mantle's edge on the arm.
static func _sleeve_xs() -> Array:
	var out := []
	var x := M.ARM_X0
	while x < SLEEVE_END - 0.002:
		out.append(x)
		var step := 0.026
		step = minf(step, lerpf(0.026, 0.005, g(x - M.ARM_X0, 0.025)))
		step = minf(step, lerpf(0.026, 0.006, g(x - 0.3, 0.06)))
		step = minf(step, lerpf(0.026, 0.014, g(x - M.ELBOW_X, 0.05)))
		x += step
	out.append(SLEEVE_END)
	return out


const SLEEVE_END := 0.9
# Where the mantle's fur ends on the arm (x) by phi round it from its top: over the shoulder's cap on top, back to the
# armpit underneath.
static func _arm_edge(phi: float) -> float:
	return lerpf(0.13, 0.35, smoothstep(-0.8, 0.3, cos(phi))) + 0.006 * sin(phi * 9.0)


# The fur's thickness on the sleeve at x, phi (a rounded roll at its edge).
static func _arm_fur(x: float, phi: float) -> float:
	return _fur_t(_arm_edge(phi) - x)


# The sleeve at x, phi: out of the coat at the root (the coat's distance out, fur and all, where each part of the
# root's foot loop lies), then a roomy sleeve that stops following the arm's muscles, widening a little to the cuff.
static func _sleeve_raw(side: float, x: float, phi: float) -> Vector3:
	var s := clampf((x - M.ARM_X0) / (M.ARM_JOIN - M.ARM_X0), 0.0, 1.0)
	var f: Array = M._foot(phi)
	var fy := float(f[4].x)
	var fa := float(f[4].y)
	var fp := M.torso_point(fy, fa, 1.0)
	var at_foot := coat_d(fy, fa) + _fur_t(fy - mantle_hem(_th(fa), fp.x)) - M._root_dip(fy, fa) * 2.5
	var d := lerpf(at_foot, 0.015 + _arm_fur(x, phi), smoothstep(0.0, 1.0, s))
	if s >= 1.0:
		d = 0.015 + _arm_fur(x, phi)
	d += 0.004 * smoothstep(0.4, 0.9, x)
	return M.arm_point(side, x, phi, d)


static func _sleeve_pt(side: float, x: float, phi: float) -> Vector3:
	var here := _sleeve_raw(side, x, phi)
	var stiff := smoothstep(0.36, 0.48, x)
	if stiff <= 0.0:
		return here
	var c := M.arm_center(side, x)
	var x0 := 0.46
	var r0 := (_sleeve_raw(side, x0, phi) - M.arm_center(side, x0)).length()
	var r1 := r0 + 0.008
	var a := lerpf(r0, r1, clampf((x - x0) / (SLEEVE_END - x0), 0.0, 1.0))
	var m := (M.arm_point(side, x, phi) - c).length() + 0.009
	var r := _smaxf(a, m, 0.006)
	var fold := 0.004 * pow(sin(clampf((x - 0.56) / 0.15, 0.0, 1.0) * PI * 2.5), 2.0) * smoothstep(0.54, 0.58, x) \
			* smoothstep(0.72, 0.68, x) * smoothstep(-0.4, 0.7, sin(phi))
	var stiffp := c + (here - c).normalized() * (r + fold)
	return here.lerp(stiffp, stiff)


# ================================================================ the skirt: on Krampus's four coat panels

# [y, half width, half depth, centre z]: from the waist (inside the coat's body there) flaring to the hem; it hangs
# straighter behind than at the sides (the wings fold down his back).
const SKIRT := [[0.45, 0.33, 0.24, -0.005], [0.62, 0.305, 0.222, -0.004], [0.8, 0.282, 0.205, -0.002], [0.98, 0.258, 0.186, 0.0],
		[1.1, 0.24, 0.168, -0.003], [1.2, 0.226, 0.152, -0.004], [1.29, 0.213, 0.137, -0.002], [1.37, 0.203, 0.128, 0.004]]


static func _skirt_col(k: int) -> Array:
	var key := "skirt_col_%d" % k
	if not _cache.has(key):
		_cache[key] = SKIRT.map(func(r): return [r[0], r[k]])
	return _cache[key]


# Half the opening down the skirt's front (radians round him): wider toward the hem, so a knee coming forward goes out
# through it rather than hauling the panel up.
static func _gap(y: float) -> float:
	return lerpf(0.06, 0.62, pow(smoothstep(SKIRT_TOP - 0.02, HEM_Y, y), 1.1))


static func _skirt_point(y: float, a: float) -> Vector3:
	var hw := K.curve(_skirt_col(1), y)
	var hd := K.curve(_skirt_col(2), y)
	var zc := K.curve(_skirt_col(3), y)
	var c := cos(a)
	var s := sin(a)
	var p := Vector3(signf(c) * pow(absf(c), 0.85) * hw, y, signf(s) * pow(absf(s), 0.85) * hd + zc)
	# soft folds, deepening toward the hem
	var fold := 1.0 + 0.03 * sin(a * 7.0 + 1.1) * smoothstep(1.25, 0.6, y) + 0.012 * sin(a * 13.0 + 0.4) * smoothstep(1.1, 0.5, y)
	return Vector3(p.x * fold, y, zc + (p.z - zc) * fold)


static func _skirt_weights(p: Vector3) -> Dictionary:
	var dz := p.z - 0.02
	var a := absf(atan2(p.x, dz))
	var h := smoothstep(1.35, 1.02, p.y)
	var fr := smoothstep(2.05, 1.05, a)
	var sl := smoothstep(-0.22, 0.22, p.x / maxf(Vector2(p.x, dz).length(), 0.001))
	var out := {}
	var base := M.body_weights(p)
	for k in base:
		out[k] = base[k] * (1.0 - h)
	var st: Array = KR.CoatPanels.STANDINS
	out[st[0]] = h * sl * fr + 0.0001
	out[st[1]] = h * (1.0 - sl) * fr + 0.0001
	out[st[2]] = h * sl * (1.0 - fr) + 0.0001
	out[st[3]] = h * (1.0 - sl) * (1.0 - fr) + 0.0001
	return M._top4(out)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(_skirt_weights)
	b.paint(Color(1, 1, 1, 0.8), P_COAT)
	var rows := []
	var uvs := []
	var uv2s := []
	var cols := 60
	var nr := 30
	for i in nr + 1:
		var t := float(i) / nr
		var y := lerpf(SKIRT_TOP, HEM_Y, t)
		var gp := _gap(y)
		var row := []
		for j in cols + 1:
			var a := PI * 0.5 - gp - (TAU - 2.0 * gp) * float(j) / cols
			var p := _skirt_point(y, a)
			if i == nr:
				p.y -= 0.006 * K.noise2(j * 0.6, 2.0)
			row.append(p)
		# arc length round the row, from his right front edge (UV.x, metres) and the row's whole length (UV2.x)
		var arc := [0.0]
		for j in cols:
			arc.append(float(arc[j]) + (row[j + 1] as Vector3).distance_to(row[j]))
		var u := []
		var u2 := []
		for j in cols + 1:
			u.append(Vector2(arc[j], y))
			u2.append(Vector2(arc[cols], 0.0))
		rows.append(row)
		uvs.append(u)
		uv2s.append(u2)
	# (the row order runs his left edge to his right going round behind him: reversed below, so UV.x starts at his
	# right front edge)
	for i in rows.size():
		rows[i].reverse()
		var L: float = (uv2s[i][0] as Vector2).x
		var u: Array = uvs[i]
		u.reverse()
		for j in u.size():
			u[j] = Vector2(L - (u[j] as Vector2).x, (u[j] as Vector2).y)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - 0.02), false, uvs, uv2s)
	# a rolled edge down each front (a little thickness where the facing turns: COLOR.a 0.7, all white)
	b.paint(Color(1, 1, 1, 0.7), P_COAT)
	for side: float in [-1.0, 1.0]:
		var pts := []
		for i in 25:
			var y := lerpf(SKIRT_TOP - 0.01, HEM_Y + 0.004, float(i) / 24.0)
			var a := PI * 0.5 - _gap(y) * side
			var p := _skirt_point(y, a)
			pts.append(p)
		b.group()
		b.round_tube(pts, Vector3.BACK, 6, func(_t: float) -> float: return 0.0032)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# ================================================================ the trims: collar, cuffs, sash, brooch

# A point on max(the torso, his neck) at height y, th round from his front toward his left, `off` out.
static func _neck_base(y: float, th: float, off: float) -> Vector3:
	var a := PI * 0.5 - th
	var zc := M.neck_zc(y)
	var pt := M.torso_point(minf(y, M.TOP_Y), a, 1.0)
	var v := Vector2(pt.x, (pt.z - zc) / 1.05)
	var rt := v.length()
	var rn := M.neck_skin_r(y)
	var ex := maxf(rt * (1.0 - smoothstep(1.872, 1.9, y)) - rn, 0.0)
	var r := rn + 0.01 * (1.0 - exp(-ex / 0.01))
	return Vector3(sin(th) * (r + off), y, zc + cos(th) * (r * 1.05 + off))


# A fur roll along a path: clumped (the radius wobbles round it and along it), a little flatter underneath.
static func _fur_tube(b, path: Array, up0: Vector3, sides: int, r: Callable, seed: float) -> void:
	var n := path.size()
	b.sweep(path, up0, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / maxf(n - 1, 1)
		var a := TAU * j / sides
		var rr: float = r.call(t)
		var clump := 1.0 + 0.13 * pow(K.noise2(i * 0.8 + seed, j * 1.1), 1.5) + 0.05 * sin(j * 2.3 + i * 1.9 + seed)
		var q := Vector2(cos(a), sin(a)) * rr * clump
		if q.y < 0.0:
			q.y *= 0.75
		return q, true)


static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	# ---- the fur collar: a thick roll round the back of his neck, lower and thinner toward the front, open at his
	# throat (riding the chest: the neck turns inside it)
	b.use(["chest"])
	b.paint(Color(1, 1, 1, 0.4), P_FUR)
	var path := []
	var n := 40
	for i in n + 1:
		var t := float(i) / n
		var th := lerpf(0.9, TAU - 0.9, t)
		var back := 0.5 - 0.5 * cos(th)
		var y := lerpf(1.875, 1.905, back)
		var p := _neck_base(y, th, 0.022 + 0.012 * back)
		path.append(p)
	b.group()
	_fur_tube(b, path, Vector3.UP, 14, func(t: float) -> float:
		var back := 0.5 - 0.5 * cos(lerpf(0.9, TAU - 0.9, t))
		return lerpf(0.014, 0.03, back) * (0.2 + 0.8 * smoothstep(0.0, 0.2, minf(t, 1.0 - t))), 3.0)
	# ---- fur cuffs at the sleeves' ends
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.paint(Color(1, 1, 1, 0.6), P_FUR)
		var rings := []
		var xs := [0.835, 0.84, 0.855, 0.875, 0.895, 0.912, 0.918]
		var ds := [0.0, 0.009, 0.015, 0.017, 0.015, 0.008, 0.0]
		for k in xs.size():
			var ring := []
			for j in 22:
				var phi := TAU * j / 22.0
				var p := _sleeve_pt(side, minf(float(xs[k]), SLEEVE_END), phi)
				var c := M.arm_center(side, float(xs[k]))
				var tuft := 1.0 + 0.25 * K.noise2(j * 0.9 + side * 5.0, k * 1.3)
				ring.append(p + (p - c).normalized() * (float(ds[k]) * tuft - (0.004 if k == xs.size() - 1 else 0.0)))
			rings.append(ring)
		b.group()
		b.tube(rings, false)
	# ---- the sash round his waist, its ends hanging at his left hip, an ice-stone buckle in a silver frame
	b.paint(Color(1, 1, 1, 1), P_SASH)
	var srings := []
	for k in 6:
		var t := float(k) / 5.0
		var y := lerpf(SASH_Y.x, SASH_Y.y, t)
		var bulge := 0.003 * sin(t * PI)
		var ring := []
		for j in 64:
			var a := -PI * 0.5 + TAU * j / 64.0
			var p := M.torso_point(y, a, 1.0)
			var nrm := M.torso_normal(y, a, 1.0)
			# (outside both the coat's body and the skirt's top there)
			var sp := _skirt_point(y, a)
			var dsk := Vector2(sp.x, sp.z).length() - Vector2(p.x, p.z).length()
			var d := maxf(coat_d(y, a), dsk) + 0.005 + bulge
			ring.append(p + nrm * d)
		srings.append(ring)
	b.group()
	b.tube(srings, false)
	# the buckle: a silver oval frame with the stone in it
	var bc := M.torso_point(1.355, PI * 0.5, 1.0) + Vector3(0, 0, maxf(coat_d(1.355, PI * 0.5), 0.0) + 0.012)
	var bsk := _skirt_point(1.355, PI * 0.5)
	bc.z = maxf(bc.z, bsk.z + 0.012)
	b.paint(Color(1, 1, 1, 1), P_SILVER)
	var frame := []
	for i in 33:
		var a := TAU * float(i % 32) / 32.0
		frame.append(bc + Vector3(cos(a) * 0.034, sin(a) * 0.026, -0.002))
	b.group()
	b.round_tube(frame, Vector3.BACK, 6, func(_t: float) -> float: return 0.0045, false)
	b.group()
	_lathe(b, bc - Vector3(0, 0, 0.006), Vector3.BACK, Vector3.RIGHT, [[0.0, 0.0], [0.031, 0.0], [0.031, 0.004], [0.0, 0.004]], 20)
	b.paint(Color(1, 1, 1, 1), P_ICE)
	b.group()
	_gem_oval(b, bc + Vector3(0, 0, 0.002), 0.022, 0.016, 0.012)
	# ---- the brooch: a silver snowflake where the mantle closes, an ice stone at its heart
	var fc := coat_pt(BROOCH_Y - 0.004, PI * 0.5) + Vector3(0, 0, 0.006)
	_snowflake(b, fc, Vector3(0, 0.25, 1).normalized(), 0.05)
	# ---- small snowflake buttons down the coat's front between the sash and the mantle's V
	for y: float in [1.46, 1.55, 1.63]:
		var p := coat_pt(y, M.front_a(y, 0.012), 0.0, false) + Vector3(0, 0, 0.004)
		_snowflake(b, p, Vector3(0, 0.1, 1).normalized(), 0.016, true)
	_cache["trims"] = b.commit()
	return _cache["trims"]


# An oval faceted stone facing +z at c.
static func _gem_oval(b, c: Vector3, rx: float, ry: float, h: float) -> void:
	var prof := [[0.0, 0.0], [0.62, 0.32], [1.0, 0.55], [0.6, 0.88], [0.001, 1.0]]
	var segs := 10
	var base: int = b.v.size()
	for i in prof.size():
		for j in segs:
			var a := TAU * (j + 0.5 * (i % 2)) / segs
			var r := float(prof[i][0])
			b.add(c + Vector3(cos(a) * rx * r, sin(a) * ry * r, (float(prof[i][1]) - 0.4) * h), Vector2(cos(a) * r, sin(a) * r))
	for i in prof.size() - 1:
		for j in segs:
			var j2 := (j + 1) % segs
			var o := Vector3(cos(TAU * j / segs), sin(TAU * j / segs), 0.0) * (1.0 - float(i) / prof.size()) + Vector3(0, 0, float(i) / prof.size() - 0.3)
			b.tri(base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, o)
			b.tri(base + i * segs + j, base + (i + 1) * segs + j2, base + (i + 1) * segs + j, o)


# A six-armed silver snowflake at c facing n, r its reach (each arm a bar with two pairs of branches); an ice stone at
# its heart, or a silver boss for the small ones.
static func _snowflake(b, c: Vector3, n: Vector3, r: float, small := false) -> void:
	var nn := n.normalized()
	var xa := Vector3.UP.cross(nn).normalized()
	var ya := nn.cross(xa).normalized()
	b.paint(Color(1, 1, 1, 1), P_SILVER)
	var w := r * (0.085 if not small else 0.12)
	var th := r * (0.07 if not small else 0.1)
	for k in 6:
		var ang := PI * 0.5 + TAU * k / 6.0
		var dv := xa * cos(ang) + ya * sin(ang)
		var pv := xa * -sin(ang) + ya * cos(ang)
		_bar(b, c + dv * r * 0.12, c + dv * r, pv, nn, w, th)
		if not small:
			for e: Array in [[0.45, 0.32], [0.7, 0.22]]:
				var at: Vector3 = c + dv * r * float(e[0])
				for s: float in [-1.0, 1.0]:
					var bd := (dv * 0.55 + pv * s * 0.83).normalized()
					_bar(b, at, at + bd * r * float(e[1]), (pv * 0.83 * -s + dv * 0.55).normalized().cross(nn).normalized(), nn, w * 0.8, th * 0.9)
			# a little ice bead at each tip
			b.paint(Color(1, 1, 1, 1), P_ICE)
			b.group()
			b.blob(c + dv * r * 1.04 + nn * th * 0.5, 3, 6, func(d: Vector3) -> Vector3: return d * w * 1.3)
			b.paint(Color(1, 1, 1, 1), P_SILVER)
	if small:
		b.group()
		_lathe(b, c, nn, xa, [[0.0, 0.0], [r * 0.3, 0.0], [r * 0.28, th * 1.2], [r * 0.001, th * 1.8]], 8)
	else:
		b.group()
		_lathe(b, c - nn * 0.001, nn, xa, [[0.0, 0.0], [r * 0.3, 0.0], [r * 0.3, th * 1.1], [r * 0.001, th * 1.1]], 12)
		b.paint(Color(1, 1, 1, 1), P_ICE)
		_gem(b, c + nn * th * 1.4, nn, r * 0.22, r * 0.22, 6)


# A flat bar from a to e: `pv` across it, `nn` its face; w half its width, h its thickness.
static func _bar(b, a: Vector3, e: Vector3, pv: Vector3, nn: Vector3, w: float, h: float) -> void:
	b.group()
	var path := [a, e]
	var dirv := (e - a).normalized()
	var side := dirv.cross(nn).normalized()
	var rings := []
	for k in 2:
		var t := float(k)
		var p: Vector3 = a.lerp(e, t)
		var ww := w * lerpf(1.0, 0.55, t)
		rings.append([p + side * ww, p + side * ww * 0.6 + nn * h, p - side * ww * 0.6 + nn * h, p - side * ww])
	b.tube(rings, true)


# ================================================================ trousers and boots

const BOOT_TOP := 0.47


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		# the trousers, down into the boots
		b.group()
		b.paint(Color(1, 1, 1, 1), P_TROUSER)
		var rings := []
		for y: float in M.leg_ys(M.LEG_TOP, BOOT_TOP - 0.05):
			var ring := []
			for j in 22:
				ring.append(M.leg_point(side, y, TAU * j / 22.0, 0.007 + 0.004 * smoothstep(0.9, 0.7, y)))
			rings.append(ring)
		b.tube(rings, false)
		# the boot's shaft: from its folded top (a silver-trimmed cuff) down to the foot, inside the shoe's top
		b.group()
		b.paint(Color(1, 1, 1, 1), P_BOOT)
		var shaft := []
		var ys := [BOOT_TOP + 0.012, BOOT_TOP + 0.01, BOOT_TOP, 0.44, 0.4, 0.34, 0.28, 0.22, 0.17, 0.13, 0.1, 0.075]
		var dd := [0.004, 0.019, 0.021, 0.021, 0.017, 0.015, 0.014, 0.013, 0.012, 0.012, 0.012, 0.011]
		for k in ys.size():
			var ring := []
			var y: float = ys[k]
			for j in 22:
				var a := TAU * j / 22.0
				# (the top a little higher at the front, as a riding boot's)
				var yy := y + (0.018 * (0.5 + 0.5 * cos(a)) if k < 4 else 0.0)
				ring.append(M.leg_point(side, yy, a, float(dd[k])))
			shaft.append(ring)
		b.tube(shaft, false)
		_boot_foot(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# The boot's foot (the Pearly-gates Bouncer's shoe, a touch fuller): rings round it, the sole a slab under it with a
# raised heel and a gap under the arch. COLOR.a 0.3 where the silver toe cap is (the shader draws its edge by rp).
const SHOE_Z0 := -0.13
const SHOE_Z1 := 0.224
const SHOE_W := [[0.0, 0.036], [0.2, 0.04], [0.45, 0.048], [0.62, 0.051], [0.78, 0.048], [0.9, 0.04], [1.0, 0.027]]
const SHOE_TOP := [[0.0, 0.11], [0.1, 0.12], [0.28, 0.122], [0.42, 0.11], [0.58, 0.082], [0.74, 0.064], [0.88, 0.055], [1.0, 0.042]]
const SOLE_TOP := [[0.0, 0.03], [0.22, 0.03], [0.3, 0.022], [0.45, 0.017], [0.6, 0.014], [1.0, 0.013]]


static func _shoe_end(t: float) -> float:
	return pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0), 0.5)


static func _boot_foot(b, side: float) -> void:
	var x0 := M.HIP_X * side
	var nr := 24
	var ns := 18
	var rings := []
	var srings := []
	for i in nr + 1:
		var t := float(i) / nr
		t = 0.5 - 0.5 * cos(t * PI)
		var z := lerpf(SHOE_Z0, SHOE_Z1, t)
		var re := _shoe_end(t)
		var w := K.curve(SHOE_W, t) * re + 0.0004
		var top := K.curve(SHOE_TOP, t)
		var bot := K.curve(SOLE_TOP, t) - 0.001
		var mid := (top + bot) * 0.5
		var hh := (top - bot) * 0.5 * lerpf(0.4, 1.0, re) + 0.0004
		var xin := 0.004 * smoothstep(0.5, 1.0, t)
		var ring := []
		for j in ns:
			var a := TAU * j / ns
			var cx := cos(a)
			var sy := sin(a)
			var e := 2.0 / 2.7
			var px := signf(cx) * pow(absf(cx), e) * w
			var py := signf(sy) * pow(absf(sy), e if sy > 0.0 else 0.45) * hh
			ring.append(Vector3(x0 + px - xin * side, mid + py, z))
		rings.append(ring)
		var sw := K.curve(SHOE_W, t) * re + 0.0034 * lerpf(0.3, 1.0, re)
		var arch := smoothstep(0.24, 0.3, t) * smoothstep(0.5, 0.42, t)
		var s0 := 0.0 + 0.012 * arch
		var s1 := K.curve(SOLE_TOP, t) + 0.0015
		var sring := []
		for j in 10:
			var corner: Vector2 = [Vector2(1, -1), Vector2(1, -0.2), Vector2(1, 0.6), Vector2(0.92, 1), Vector2(0.5, 1),
					Vector2(-0.5, 1), Vector2(-0.92, 1), Vector2(-1, 0.6), Vector2(-1, -0.2), Vector2(-1, -1)][j]
			sring.append(Vector3(x0 + corner.x * sw - xin * side, lerpf(s0, s1, corner.y * 0.5 + 0.5), z))
		srings.append(sring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BOOT)
	b.tube(rings, true)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_BOOT)
	b.tube(srings, true)


# ================================================================ his crown: a silver circlet and a ring of ice spires

const CROWN_DROP := 0.048      # the circlet's middle this far under the top of his head (hair and all)
const BAND_H := 0.02
const BAND_T := 0.0045


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "IceCrown"
	var top := -INF
	for p in hull:
		top = maxf(top, p.y)
	if hull.is_empty():
		top = 0.38
	var yb := top - CROWN_DROP
	# the head's radius round the circlet's height, every 1/48 of a turn (the hair's shell), and its middle
	var z0 := INF
	var z1 := -INF
	for p in hull:
		if absf(p.y - yb) < 0.012:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	var zc := (z0 + z1) * 0.5 if z1 > z0 else 0.0
	var radii := []
	radii.resize(48)
	radii.fill(0.0)
	for p in hull:
		if absf(p.y - yb) < 0.012:
			var a := atan2(p.x, p.z - zc)
			var k := posmod(roundi(a / TAU * 48.0), 48)
			radii[k] = maxf(radii[k], Vector2(p.x, p.z - zc).length())
	for k in 48:
		if radii[k] == 0.0:
			radii[k] = 0.105
	# (smoothed twice round, so a stray hair point doesn't dent the band)
	for pass_i in 2:
		var sm := []
		for k in 48:
			sm.append(0.25 * radii[(k + 47) % 48] + 0.5 * radii[k] + 0.25 * radii[(k + 1) % 48])
		radii = sm
	var holder := Node3D.new()
	holder.name = "Circlet"
	holder.position = Vector3(0, yb, zc)
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Ice"
	mi.mesh = _crown_mesh(radii)
	mi.material_override = material(str(H.PALETTE["skin"]), false)
	holder.add_child(mi)
	var l := OmniLight3D.new()
	l.name = "Frostlight"
	l.light_color = Color(0.72, 0.88, 1.0)
	l.light_energy = 0.22
	l.omni_range = 0.8
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = Vector3(0, yb + 0.08, zc + 0.04)
	n.add_child(l)
	return n


static func _band_r(radii: Array, a: float) -> float:
	var f := fposmod(a / TAU * 48.0, 48.0)
	var i := int(floorf(f)) % 48
	return lerpf(float(radii[i]), float(radii[(i + 1) % 48]), f - floorf(f))


# A six-sided ice crystal standing on `base` along `axis`: r its girth, h its height, the last `tip` of it a point.
# Each face its own smoothing group (flat facets). COLOR.a: 0 at its root, 1 at its point.
static func _crystal(b, base: Vector3, axis: Vector3, r: float, h: float, tip: float, turn: float) -> void:
	var ax := axis.normalized()
	var xa := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	if absf(ax.y) >= 0.9:
		xa = ax.cross(Vector3.RIGHT).normalized()
	var ya := ax.cross(xa)
	var lo := []
	var hi := []
	for k in 6:
		var a := turn + TAU * k / 6.0
		var d := xa * cos(a) + ya * sin(a)
		lo.append(base + d * r * 0.8)
		hi.append(base + ax * (h - tip) + d * r)
	var apex := base + ax * h
	for k in 6:
		var k2 := (k + 1) % 6
		var am := turn + TAU * (k + 0.5) / 6.0
		var out := xa * cos(am) + ya * sin(am)
		b.group()
		b.paint(Color(1, 1, 1, 0.0), P_ICE)
		var i0: int = b.add(lo[k], Vector2(0, 0))
		var i1: int = b.add(lo[k2], Vector2(1, 0))
		b.paint(Color(1, 1, 1, 0.75), P_ICE)
		var i2: int = b.add(hi[k2], Vector2(1, 0.8))
		var i3: int = b.add(hi[k], Vector2(0, 0.8))
		b.paint(Color(1, 1, 1, 1.0), P_ICE)
		var i4: int = b.add(apex, Vector2(0.5, 1))
		b.tri(i0, i1, i2, out)
		b.tri(i0, i2, i3, out)
		b.tri(i3, i2, i4, out + ax * 0.6)


static func _crown_mesh(radii: Array) -> ArrayMesh:
	var key := "crown_%s" % str(radii.map(func(r): return snappedf(r, 0.001)))
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["head"])
	# ---- the circlet: a rounded silver band following his head, a bead along its top and bottom edges
	b.paint(Color(1, 1, 1, 1), P_SILVER)
	var sec := [Vector2(0.0, -0.5), Vector2(0.6, -0.5), Vector2(1.0, -0.38), Vector2(1.0, 0.38), Vector2(0.6, 0.5), Vector2(0.0, 0.5)]
	var rings := []
	var segs := 48
	for j in segs + 1:
		var a := TAU * float(j % segs) / segs
		var r := _band_r(radii, a) + 0.003
		var d := Vector3(sin(a), 0, cos(a))
		var ring := []
		for s: Vector2 in sec:
			ring.append(d * (r + s.x * BAND_T) + Vector3(0, s.y * BAND_H, 0))
		rings.append(ring)
	b.group()
	b.tube(rings, false)
	for e: float in [0.5, -0.5]:
		var bead := []
		for j in segs + 1:
			var a := TAU * float(j % segs) / segs
			bead.append(Vector3(sin(a), 0, cos(a)) * (_band_r(radii, a) + 0.003 + BAND_T * 0.7) + Vector3(0, BAND_H * e, 0))
		b.group()
		b.round_tube(bead, Vector3.UP, 4, func(_t: float) -> float: return 0.002, false)
	# ---- the spires: fourteen round him, tallest at his brow, falling away to the back; shorter ones between
	var rng := RandomNumberGenerator.new()
	rng.seed = 41213
	var n := 14
	for i in n:
		var a := TAU * float(i) / n
		var back := smoothstep(0.0, PI, absf(wrapf(a, -PI, PI)))
		var r0 := _band_r(radii, a) + 0.003 + BAND_T * 0.45
		var d := Vector3(sin(a), 0, cos(a))
		var h := lerpf(0.1, 0.034, pow(back, 0.7)) * (1.0 + 0.12 * rng.randf_range(-1.0, 1.0))
		if i == 0:
			h = 0.13
		var lean := 0.16 + 0.06 * back
		var axis := (Vector3.UP + d * lean + Vector3(rng.randf_range(-0.04, 0.04), 0, rng.randf_range(-0.04, 0.04))).normalized()
		var r := lerpf(0.0105, 0.0075, back) * (1.25 if i == 0 else 1.0)
		_crystal(b, d * r0 - Vector3(0, BAND_H * 0.35, 0), axis, r, h, r * 2.2, rng.randf() * TAU)
		# a small one between this and the next
		var a2 := a + TAU * 0.5 / n
		var back2 := smoothstep(0.0, PI, absf(wrapf(a2, -PI, PI)))
		var d2 := Vector3(sin(a2), 0, cos(a2))
		var axis2 := (Vector3.UP + d2 * (lean + 0.1) + Vector3(rng.randf_range(-0.06, 0.06), 0, 0)).normalized()
		_crystal(b, d2 * (_band_r(radii, a2) + 0.003 + BAND_T * 0.45) - Vector3(0, BAND_H * 0.2, 0), axis2, 0.0062,
				lerpf(0.05, 0.022, back2) * (1.0 + 0.15 * rng.randf_range(-1.0, 1.0)), 0.014, rng.randf() * TAU)
	# two little crystals leaning out either side of the tallest
	for s: float in [-1.0, 1.0]:
		var a := 0.085 * s
		var d := Vector3(sin(a), 0, cos(a))
		var axis := (Vector3.UP + d * 0.3 + Vector3(0.32 * s, 0, 0)).normalized()
		_crystal(b, d * (_band_r(radii, a) + 0.003 + BAND_T * 0.6), axis, 0.0068, 0.062, 0.015, 0.4 * s)
	# ---- the stone at his brow: an ice stone in a silver setting
	var fr := _band_r(radii, 0.0) + 0.003 + BAND_T
	b.paint(Color(1, 1, 1, 1), P_SILVER)
	b.group()
	var claw := []
	for i in 25:
		var a := TAU * float(i % 24) / 24.0
		claw.append(Vector3(cos(a) * 0.0105, sin(a) * 0.0125 - 0.001, fr + 0.0015))
	b.round_tube(claw, Vector3.BACK, 6, func(_t: float) -> float: return 0.0019, false)
	b.paint(Color(1, 1, 1, 0.5), P_ICE)
	b.group()
	_gem_oval(b, Vector3(0, -0.001, fr + 0.003), 0.0095, 0.0115, 0.008)
	_cache[key] = b.commit_rigid()
	return _cache[key]


# ================================================================ his wings: frosted feathers tipped with ice

const WING_ROOT := Vector3(0.09, 1.72, -0.2)
const WING_SCALE := 1.32
const G_ELBOW := Vector2(0.2, 0.32)
const G_WRIST := Vector2(0.44, 0.68)
const G_HAND := Vector2(0.68, 0.64)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("season_winter_wing", WING_SHADER, {"white_col": Color("#fbfdff"), "frost_col": Color("#cfe3f4"),
			"shade_col": Color("#b6c8da"), "ice_col": Color(PALETTE["ice"]), "ice_deep_col": Color(PALETTE["ice_deep"]),
			"silver_col": Color(PALETTE["silver"])})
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
	return _wing_warp(Vector3(q.x * side, q.y, 0.0)) * WING_SCALE


static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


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


static var _edge_pts := PackedVector2Array()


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
	return Vector2(0.75 * (1.0 - smoothstep(0.015, 0.13, d)) + 0.12 * smoothstep(0.1, 0.0, q.x) * smoothstep(-0.2, 0.1, q.y),
			smoothstep(0.08, 0.38, d))


# One feather (the Pearly-gates Bouncer's vane): UV = (across -1..1, along 0..1), UV2 = (seed, length),
# COLOR = (pos, paleness above, depth in the wing, 1), part = kind (0 primary, 1 secondary, 2 covert).
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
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
			var f := _fields(q)
			b.paint(Color(pos, f.x, f.y, 1.0), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz)) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


# An icicle hanging on from a feather's tip: a six-sided cone along `dir` from `root` (the wing's plane), kind 4.
static func _icicle(b, side: float, root: Vector2, dir: Vector2, len: float, r: float, z: float) -> void:
	var path := []
	for k in 5:
		var t := float(k) / 4.0
		var q := root + dir * len * t
		path.append(_wing_warp(Vector3(q.x * side, q.y, z)) * WING_SCALE)
	b.paint(Color(0, 0, 0, 1), 4.0)
	b.group()
	b.round_tube(path, Vector3.BACK, 6, func(t: float) -> float: return r * WING_SCALE * (1.0 - t * 0.94) * (1.0 + 0.18 * sin(t * 17.0)))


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
	# ---- primaries: ten, from the hand, fanned, the outer ones longest
	for i in 10:
		var s := float(i) / 9.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.38, -0.56, pow(s, 0.95))
		var len := lerpf(0.52, 0.84, s) - 0.07 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.045, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.03, smoothstep(0.6, 1.0, s))
	# ---- secondaries and tertials, with an icicle hanging from every third one's tip
	for i in 21:
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.5, 0.45, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		var dir := Vector2(cos(a), sin(a))
		_vane(bags[_sec(t)], side, root, dir, len, 0.05, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
		if i % 3 == 1 and i < 17:
			var perp := Vector2(-dir.y, dir.x)
			var tip := root + dir * len * 0.93 - perp * len * 0.015 * 0.86
			_icicle(bags[_sec(t)], side, tip, (dir + Vector2(0, -0.25)).normalized(), 0.05 + 0.04 * K.hash1(i * 3.1),
					0.0055, z + 0.035 * len * out * 0.9)
	# ---- coverts, above (face 1) and beneath (face -1)
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.2, 0.034, 21, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.045, 0.19, 0.026, 10, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.068, 0.13, 0.03, 19, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.085, 0.027, 18, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.06, 0.021, 26, 0.0, 0.975, 0.037],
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
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t)
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, 2.0,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face)
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.075 - 0.012 * i, 0.014,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 2.0, K.hash1(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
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
			var aw := 0.021 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.047 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				var f := _fields(q)
				b.paint(Color(t, f.x, f.y, smoothstep(0.35, -0.35, sin(ph))), 3.0)
				row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, az * sin(ph))) * WING_SCALE, Vector2(float(j) / sides, t),
						Vector2(0.37 + 0.1 * k, 0.1)))
			ids.append(row)
			cens.append(_wing_warp(Vector3(cen.x * side, cen.y, 0.0)) * WING_SCALE)
		for i in n - 1:
			for j in sides:
				var j2 := (j + 1) % sides
				var o: Vector3 = (b.v[ids[i][j]] as Vector3) - (cens[i] as Vector3)
				b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
				b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


# Frosted white feathers going ice blue toward their ends, the flight feathers' last stretch clear ice (deep blue in its
# heart, white at its rim, glinting), rime along the vanes' edges, icicles (kind 4) hanging from the trailing edge.
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 white_col; uniform vec3 frost_col; uniform vec3 shade_col; uniform vec3 ice_col; uniform vec3 ice_deep_col;
uniform vec3 silver_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;
varying vec3 lp;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
	lp = CUSTOM0.xyz;
}

float h1(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }

float glint(vec3 p, vec3 n, vec3 v, float scale) {
	vec3 cell = floor(p * scale);
	vec3 f = fract(p * scale) - 0.5;
	float h = h3(cell);
	vec3 axis = normalize(vec3(h3(cell + 3.1), h3(cell + 7.7), h3(cell + 1.3)) - 0.5);
	float facing = pow(clamp(abs(dot(reflect(-v, n), axis)), 0.0, 1.0), 24.0);
	float dot_ = 1.0 - smoothstep(0.08, 0.3, length(f));
	float far_ = 1.0 - smoothstep(0.4, 1.2, length(fwidth(p * scale)));
	return dot_ * step(0.6, h) * facing * far_;
}

vec3 icec(vec3 n, vec3 v, mat4 ivm, float depth) {
	vec3 rv = (ivm * vec4(reflect(-v, n), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.9, rv.y);
	float fres = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), 2.0);
	vec3 c = mix(ice_deep_col, ice_col, 0.45 + 0.35 * sky - 0.25 * depth);
	return mix(c, vec3(1.0), fres * 0.55);
}

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float deep = vc.b;
	bool top = FRONT_FACING;
	vec3 nv = normalize(NORMAL);
	vec3 col;
	float ice = 0.0;
	vec3 emit = vec3(0.0);
	float gl = 0.0;
	if (kind > 3.5) {
		// an icicle: clear ice, bluer in its thick root
		col = icec(nv, VIEW, INV_VIEW_MATRIX, 1.0 - u);
		ice = 1.0;
		emit = ice_col * (0.25 + 0.3 * u);
		gl = glint(lp, nv, VIEW, 400.0);
	} else if (kind > 2.5) {
		// the leading edge: soft white with a frosted sparkle, tiny feathers over it in offset scallops
		col = mix(white_col, frost_col, 0.15);
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.95 + 0.06 * smoothstep(0.15, 0.5, sc), 0.98, scf);
		gl = glint(lp, nv, VIEW, 500.0) * 0.8;
	} else {
		float av = abs(v);
		// white at the root to a cold blue toward the end; flight feathers bluer
		float cool = smoothstep(0.25, 1.0, u) * (kind < 1.5 ? 0.75 : 0.35) + 0.25 * deep;
		col = mix(white_col, frost_col, clamp(cool, 0.0, 1.0));
		if (!top) { col = mix(col, shade_col, 0.2 + 0.25 * deep); }
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.97 + 0.04 * barbs;
		// the quill: a fine silver line
		float rw = mix(0.03, 0.008, u);
		float rl = (1.0 - smoothstep(rw, rw + 2.0 * fwidth(v), av)) * (1.0 - smoothstep(0.75, 0.95, u));
		col = mix(col, silver_col * 0.92, rl * 0.55);
		// rime along the vane's edge: whiter and glinting
		float rime = smoothstep(0.72, 0.98, av) * (0.5 + 0.5 * smoothstep(0.3, 0.8, u));
		col = mix(col, vec3(1.0), rime * 0.5);
		gl = glint(lp, nv, VIEW, 700.0) * (0.35 + 0.65 * rime);
		col *= 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 0.975 + 0.04 * h1(seed * 29.0);
		if (kind < 1.5) {
			// the ice tip: the last stretch of each flight feather frozen clear, its edge ragged with crystals
			float edge = (kind < 0.5 ? 0.8 : 0.84) - 0.04 * h1(seed * 13.0) + 0.025 * sin(av * 9.0 + seed * 20.0);
			ice = smoothstep(edge - 0.015, edge + 0.015, u);
			// the freeze line itself: a band of bright rime
			float line = exp(-pow((u - edge) / 0.018, 2.0));
			col = mix(col, vec3(1.0), line * 0.6);
			gl = max(gl, glint(lp, nv, VIEW, 900.0) * line);
			vec3 ic = icec(nv, VIEW, INV_VIEW_MATRIX, 0.5 - 0.5 * av);
			// facets: flat planes catching the light at different angles
			float fc = h1(floor(u * 18.0 + v * 2.5) + seed * 61.0);
			ic *= 0.88 + 0.22 * fc;
			col = mix(col, ic, ice);
			emit = ice_col * ice * (0.22 + 0.2 * smoothstep(0.9, 1.0, u));
		}
	}
	col = mix(col, vec3(1.0), gl);
	emit += vec3(0.85, 0.95, 1.0) * gl * 0.3;
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = mix(0.82, 0.08, ice);
	SPECULAR = mix(0.3, 0.85, ice);
	METALLIC = 0.0;
	EMISSION = pow(emit, vec3(2.2));
	BACKLIGHT = mix(vec3(0.3, 0.31, 0.33), pow(ice_col, vec3(2.2)) * 0.6, ice);
	RIM = 0.25;
	RIM_TINT = 0.5;
}
"""


# ================================================================ the material

static func material(skin: String, two_sided: bool) -> ShaderMaterial:
	var params := {"skin_col": Color(skin)}
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = Color(PALETTE[k])
	return K.material("season_winter" + ("2" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + SHADER, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 coat_col; uniform vec3 coat_dark_col; uniform vec3 facing_col; uniform vec3 lining_col;
uniform vec3 silver_col; uniform vec3 silver_dark_col; uniform vec3 silver_hi_col;
uniform vec3 fur_col; uniform vec3 fur_shade_col; uniform vec3 snow_col;
uniform vec3 ice_col; uniform vec3 ice_deep_col;
uniform vec3 sash_col; uniform vec3 trouser_col; uniform vec3 boot_col; uniform vec3 sole_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float h1(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
// a thread line d metres from its middle, w its half width: fades to a faint average where it would shimmer
float thread(float d, float w) {
	float fw = max(fwidth(d), 1e-5);
	float l = 1.0 - smoothstep(w - fw, w + fw, d);
	return mix(l, 0.25 * (1.0 - smoothstep(0.0, w * 30.0, d)), smoothstep(w * 0.8, w * 3.0, fw));
}

float glint(vec3 p, vec3 n, vec3 v, float scale) {
	vec3 cell = floor(p * scale);
	vec3 f = fract(p * scale) - 0.5;
	float h = h3(cell);
	vec3 axis = normalize(vec3(h3(cell + 3.1), h3(cell + 7.7), h3(cell + 1.3)) - 0.5);
	float facing = pow(clamp(abs(dot(reflect(-v, n), axis)), 0.0, 1.0), 24.0);
	float dot_ = 1.0 - smoothstep(0.08, 0.3, length(f));
	float far_ = 1.0 - smoothstep(0.4, 1.2, length(fwidth(p * scale)));
	return dot_ * step(0.55, h) * facing * far_;
}

// polished silver: the room's light faked from the reflected view (no mirror of the flat preview sky)
vec3 silverc(vec3 n, vec3 view, mat4 ivm) {
	vec3 rv = (ivm * vec4(reflect(-view, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 c = mix(silver_dark_col, silver_col, 0.3 + 0.7 * sky);
	return mix(c, silver_hi_col, fres * 0.5 + 0.35 * pow(sky, 6.0));
}

vec3 icec(vec3 n, vec3 v, mat4 ivm, float depth) {
	vec3 rv = (ivm * vec4(reflect(-v, n), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.9, rv.y);
	float fres = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), 2.0);
	vec3 c = mix(ice_deep_col, ice_col, 0.45 + 0.35 * sky - 0.3 * depth);
	return mix(c, vec3(1.0), fres * 0.6);
}

// a six-armed snowflake: the distance from q (metres from its middle) to its lines; r its reach
float flake_d(vec2 q, float r) {
	float seg = 3.14159265 / 3.0;
	float ang = atan(q.y, q.x);
	ang = mod(ang + seg * 0.5, seg) - seg * 0.5;
	float len = length(q);
	vec2 p = vec2(cos(ang), abs(sin(ang))) * len;
	float d = seg_d(p, vec2(0.0), vec2(r, 0.0));
	d = min(d, seg_d(p, vec2(r * 0.42, 0.0), vec2(r * 0.66, r * 0.2)));
	d = min(d, seg_d(p, vec2(r * 0.68, 0.0), vec2(r * 0.84, r * 0.12)));
	return d;
}

// frost ferns growing out of a line: q.x out from it (>= 0), q.y along it; `reach` the fronds' length; the distance to
// the lines (a branch every `per`, angled out and along, twigs either side of it)
float fern_d(vec2 q, float per, float reach) {
	float d = 1.0;
	float cell = floor(q.y / per);
	for (int k = 0; k < 3; k++) {
		float ck = cell - float(k);
		float hs = h1(ck * 3.17 + 11.0);
		float L = reach * (0.55 + 0.45 * hs);
		vec2 o = vec2(0.0, ck * per + per * 0.3 * h1(ck * 7.1 + 2.0));
		vec2 dir = normalize(vec2(1.0, 0.55 + 0.35 * h1(ck * 5.3 + 4.0)));
		vec2 nrm = vec2(-dir.y, dir.x);
		d = min(d, seg_d(q, o, o + dir * L));
		for (int j = 1; j <= 3; j++) {
			float t = float(j) * 0.24;
			vec2 at = o + dir * L * t;
			float tl = L * 0.32 * (1.0 - t * 0.7);
			d = min(d, seg_d(q, at, at + normalize(dir + nrm * 1.1) * tl));
			d = min(d, seg_d(q, at, at + normalize(dir - nrm * 1.1) * tl * 0.8));
		}
	}
	return d;
}

// fine wool, a twill on the diagonal (faded where it would shimmer)
vec3 wool(vec3 base, vec3 p) {
	float tw = 0.5 + 0.5 * sin((p.y * 0.7 + (p.x + p.z) * 0.7) * 2400.0);
	tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth(p.y * 1700.0)));
	float blot = n3(p * 26.0);
	return base * (0.955 + 0.03 * tw + 0.03 * blot);
}

vec3 coatc(vec3 p, vec3 n, vec3 view, mat4 ivm) {
	float facing = clamp(dot(n, view), 0.0, 1.0);
	vec3 wn = (ivm * vec4(n, 0.0)).xyz;
	vec3 c = wool(coat_col, p);
	c = mix(coat_dark_col, c, 0.55 + 0.45 * pow(facing, 0.5));
	c *= 0.86 + 0.14 * smoothstep(-0.7, 0.6, wn.y);
	c += vec3(0.05, 0.07, 0.09) * pow(1.0 - facing, 3.0);
	return c;
}

float crease(float d, float w) { return exp(-pow(d / w, 2.0)) - 0.5 * exp(-pow((d - w * 1.6) / w, 2.0)); }

// where snow lies on the fur: over his shoulders (the mantle, the sleeves' tops: a 1), along the collar's top (a 0.4)
float snow_place(vec3 p, float a) {
	float ax = abs(p.x);
	if (a < 0.5) { return smoothstep(1.89, 1.93, p.y) * 0.8; }
	return smoothstep(1.83, 1.865, p.y) * smoothstep(0.05, 0.1, ax) * smoothstep(0.36, 0.28, ax);
}

// fur: soft clumps, strands running down it, bright at its edges; snow (`place`) lying on top in patches, glinting.
// o = (roughness, specular, glint)
vec3 furc(vec3 p, vec3 nv, vec3 view, vec3 wn, float facing, float place, out vec3 o) {
	float clump = 0.6 * n3(p * vec3(160.0, 90.0, 160.0)) + 0.4 * n3(p * vec3(45.0, 30.0, 45.0));
	float sp = 600.0;
	float strands = n3(vec3(p.x * sp, p.y * 110.0, p.z * sp));
	strands = mix(strands, 0.5, smoothstep(0.3, 1.0, fwidth(p.x * sp)));
	vec3 c = mix(fur_shade_col, fur_col, 0.68 + 0.32 * smoothstep(0.25, 0.75, clump)) * (0.9 + 0.13 * strands);
	c = mix(c, vec3(1.0), pow(1.0 - facing, 1.6) * 0.4);
	c *= 0.85 + 0.15 * smoothstep(-0.6, 0.6, wn.y);
	o = vec3(0.95, 0.15, 0.0);
	if (place > 0.0) {
		float patch = smoothstep(0.42, 0.62, n3(p * 38.0) * 0.7 + n3(p * 110.0) * 0.3);
		float snow = place * patch * smoothstep(0.3, 0.75, wn.y);
		vec3 sc = snow_col * (0.95 + 0.07 * n3(p * 500.0));
		sc = mix(sc * vec3(0.76, 0.85, 0.98), sc, 0.4 + 0.6 * pow(facing, 0.4));
		c = mix(c, sc, snow);
		o = vec3(mix(0.95, 0.6, snow), mix(0.15, 0.5, snow), glint(p, nv, view, 1100.0) * snow * 0.9);
	}
	return c;
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.8;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.1;
	vec3 nv = normalize(NORMAL);
	vec3 wn = (INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz;
	float a = vcol.a;
	float facing = clamp(dot(nv, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - facing, 2.0);
	float gl = 0.0;
	if (part < 0.5) {
		c = skin_col * (0.97 + 0.05 * n3(rp * 120.0));
		float knuck = smoothstep(1.06, 1.09, abs(rp.x)) * step(rp.y, 1.83);
		c = mix(c, c * vec3(1.03, 0.88, 0.86), knuck * 0.55);
		rough = 0.55;
		spec = 0.4;
		back = skin_col * vec3(0.55, 0.22, 0.16) * 0.3;
		rim = 0.15;
	} else if (part < 1.5) {
		if (!FRONT_FACING) {
			// the lining: pale ice-blue satin quilted in small diamonds
			vec2 dq = vec2(rp.x + rp.y, rp.x - rp.y) * 55.0 + vec2(rp.z * 55.0);
			float quilt = min(abs(fract(dq.x) - 0.5), abs(fract(dq.y) - 0.5));
			quilt = mix(smoothstep(0.0, 0.08, quilt), 1.0, smoothstep(0.2, 0.8, fwidth(dq.x)));
			c = lining_col * (0.8 + 0.12 * quilt + 0.2 * fres);
			rough = 0.42;
			spec = 0.45;
			back = vec3(0.15);
		} else {
			c = coatc(rp, nv, VIEW, INV_VIEW_MATRIX);
			float emb = 0.0;      // silver thread
			float face_w = 0.0;   // white facing
			if (a > 0.9) {
				// the body: a white placket down his front, piped in silver, frost ferns growing out of it over his chest
				float px = abs(rp.x) - 0.016;
				float front = step(0.03, rp.z) * step(rp.y, 1.79);
				face_w = inside(px) * front;
				emb = max(emb, thread(abs(px + 0.0006), 0.0011) * front);
				float reach = 0.05 * smoothstep(1.36, 1.45, rp.y) * smoothstep(1.72, 1.6, rp.y);
				if (reach > 0.001) {
					emb = max(emb, thread(fern_d(vec2(px - 0.002, rp.y), 0.022, reach), 0.0007) * front * step(0.0, px));
				}
				// a seam down his back
				c *= 1.0 - 0.12 * band(rp.x, 0.0006) * step(rp.z, -0.02);
			} else if (a > 0.75) {
				// the skirt: white facing down its front edges and round its hem, piped in silver; frost ferns creep
				// out of it, tallest toward the hem; a row of snowflakes over the hem
				float L = UV2.x;
				float e = min(UV.x, L - UV.x);
				float hh = rp.y - 0.45;
				float m = min(e - 0.052, hh - 0.07);
				face_w = inside(m);
				emb = max(emb, thread(abs(m - 0.003), 0.0012));
				float reach_f = mix(0.03, 0.075, smoothstep(1.25, 0.55, rp.y));
				emb = max(emb, thread(fern_d(vec2(e - 0.056, rp.y), 0.026, reach_f), 0.0008) * step(0.055, e) * step(0.07, hh));
				emb = max(emb, thread(fern_d(vec2(hh - 0.074, UV.x), 0.03, 0.08), 0.0008) * step(0.07, hh) * step(0.052, e));
				float sp = 0.13;
				float fx = UV.x - sp * (floor(UV.x / sp) + 0.5);
				float fd = flake_d(vec2(fx, hh - 0.2), 0.028);
				float fx2 = UV.x + sp * 0.5 - sp * (floor((UV.x + sp * 0.5) / sp) + 0.5);
				fd = min(fd, flake_d(vec2(fx2, hh - 0.31), 0.016));
				emb = max(emb, thread(fd, 0.0011) * step(0.11, e));
				c *= 1.0 - 0.06 * smoothstep(0.3, 1.0, sin(UV.x * 40.0 + 1.3)) * smoothstep(1.3, 0.7, rp.y);
			} else if (a > 0.65) {
				face_w = 1.0;
			} else if (a > 0.55) {
				// a sleeve: frost ferns growing up the arm out of the cuff, soft folds in the crook of the elbow
				float cu = 0.835 - abs(rp.x);
				float ar = atan(rp.z, rp.y - 1.82) * 0.05;
				emb = max(emb, thread(fern_d(vec2(cu, ar), 0.022, 0.05), 0.0007) * step(0.0, cu));
				float ex = abs(rp.x) - 0.629;
				float f = 0.0;
				for (int k = -1; k <= 1; k++) {
					float kk = float(k);
					f += crease(ex - kk * 0.022 - (rp.y - 1.82) * 0.35 * kk, 0.0035) * (1.0 - 0.3 * abs(kk));
				}
				c *= 1.0 - 0.12 * f * smoothstep(-0.02, 0.03, rp.z) * exp(-pow(ex / 0.05, 2.0));
			}
			vec3 fw = wool(facing_col, rp * 1.3);
			fw = mix(fw * vec3(0.84, 0.89, 0.96), fw, 0.5 + 0.5 * pow(facing, 0.5));
			c = mix(c, fw, face_w);
			vec3 sv = silverc(nv, VIEW, INV_VIEW_MATRIX) * 0.95;
			c = mix(c, sv, emb);
			metal = 0.5 * emb;
			rough = mix(0.84, 0.3, emb);
			spec = mix(0.28, 0.6, emb);
			gl = glint(rp, nv, VIEW, 1400.0) * emb * 0.6;
			back = vec3(0.16);
			rim = 0.15;
			if (a > 0.55 && a < 0.65) {
				// the mantle's fur carried out over the top of the sleeve (COLOR.r 0.5 on its edge)
				float fwr = max(fwidth(vcol.r), 1e-4);
				float fm = smoothstep(0.5 - fwr, 0.5 + fwr, vcol.r);
				if (fm > 0.0) {
					vec3 fo;
					vec3 fc = furc(rp, nv, VIEW, wn, facing, snow_place(rp, 1.0), fo);
					c = mix(c, fc, fm);
					rough = mix(rough, fo.x, fm);
					spec = mix(spec, fo.y, fm);
					metal *= 1.0 - fm;
					gl = mix(gl, fo.z, fm);
					back = mix(back, fur_col * 0.3, fm);
					rim = mix(rim, 0.45, fm);
				}
			}
		}
	} else if (part < 2.5) {
		vec3 fo;
		c = furc(rp, nv, VIEW, wn, facing, (a > 0.9 || a < 0.5) ? snow_place(rp, a) : 0.0, fo);
		rough = fo.x;
		spec = fo.y;
		gl = fo.z;
		back = fur_col * 0.3;
		rim = 0.45;
	} else if (part < 3.5) {
		c = silverc(nv, VIEW, INV_VIEW_MATRIX);
		metal = 0.6;
		rough = 0.22;
		spec = 0.65;
		emit = silver_col * 0.05;
		gl = glint(rp, nv, VIEW, 900.0) * 0.4;
	} else if (part < 4.5) {
		// ice: deep blue in its heart, clear toward its points and white at its rims, a few flaws inside, glinting
		c = icec(nv, VIEW, INV_VIEW_MATRIX, 1.0 - a);
		float fl = n3(rp * 160.0);
		c += vec3(0.07, 0.09, 0.11) * smoothstep(0.62, 0.8, fl);
		emit = ice_col * (0.2 + 0.25 * a);
		rough = 0.06;
		spec = 0.9;
		back = ice_col * 0.5;
		rim = 0.3;
		gl = glint(rp, nv, VIEW, 700.0);
	} else if (part < 5.5) {
		c = wool(trouser_col, rp) * (0.85 + 0.15 * smoothstep(-0.6, 0.6, wn.y));
		c = mix(trouser_col * 0.7, c, 0.6 + 0.4 * pow(facing, 0.5));
		rough = 0.85;
		back = vec3(0.12);
	} else if (part < 6.5) {
		if (a > 0.75) {
			// tall boots: dark blue-black leather, polished; a silver band round the top, a silver snowflake stud on the
			// outside of each, silver toe caps
			float ax = abs(rp.x);
			float front = smoothstep(-0.07, 0.07, rp.z);
			float topd = (0.482 + 0.018 * front) - rp.y;
			c = boot_col * (0.95 + 0.08 * n3(rp * 90.0));
			float ankle = smoothstep(0.17, 0.12, rp.y) * smoothstep(0.08, 0.11, rp.y);
			c *= 1.0 - 0.15 * ankle * smoothstep(0.4, 1.0, sin(rp.y * 520.0 + rp.x * 40.0));
			c = mix(c, c * 1.6 + 0.04, fres * 0.6);
			rough = 0.24;
			spec = 0.6;
			float trim = inside(topd - 0.013) * step(-0.01, topd);
			float out_side = step(0.1453 + 0.02, ax);
			float stud = inside(flake_d(vec2(rp.z, rp.y - 0.43), 0.02) - 0.0016) * out_side;
			float cap = inside(0.168 - rp.z) * step(rp.y, 0.115);
			float sil = max(max(trim, stud), cap);
			c = mix(c, silverc(nv, VIEW, INV_VIEW_MATRIX), sil);
			metal = 0.55 * sil;
			rough = mix(rough, 0.2, sil);
			c *= 1.0 - 0.3 * band(topd - 0.013, 0.0008);
		} else {
			c = sole_col;
			rough = 0.6;
			spec = 0.25;
		}
	} else {
		// the sash: deep blue satin with a sheen along its folds, two silver stripes
		c = mix(sash_col * 0.75, sash_col * 1.55, pow(1.0 - facing, 1.5) * 0.7 + 0.15 * n3(rp * 200.0));
		float st = max(band(rp.y - 1.326, 0.0016), band(rp.y - 1.384, 0.0016));
		c = mix(c, silverc(nv, VIEW, INV_VIEW_MATRIX), st);
		metal = 0.4 * st;
		rough = 0.3;
		spec = 0.6;
	}
	c = mix(c, vec3(1.0), gl);
	emit += vec3(0.85, 0.95, 1.0) * gl * 0.25;
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(max(back, vec3(0.0)), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.6;
}
"""
