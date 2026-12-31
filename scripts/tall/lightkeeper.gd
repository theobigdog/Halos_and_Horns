# The Lighthouse Keeper angel ("Lightkeeper"): a warm, weather-kissed young woman who keeps the light on for lost ships.
# This file is everything but her head (lightkeeper_head.gd, same contract as sara_head.gd: add(sk, role, palette),
# hull(), HEAD_C, ANCHORS, NECK):
#   - a cream cable-knit fisherman's sweater (a diamond lattice with bobbles down the middle, rope cables and twists
#     either side, moss stitch between, all carved per pixel in SHADER), a ribbed V-neck and cuffs;
#   - a sunflower-yellow oilskin coat, belted at the waist: a navy corduroy shawl collar rolling into lapels down a deep
#     V, set-in sleeves with corduroy turned cuffs, below the belt a cutaway skirt that splits at the front and the
#     back vent and flares (navy-and-cream check lining inside), patch pockets, brass anchor buttons, topstitching;
#   - a rope belt with a brass compass (its needle never quite settles), knotted at her right hip, a big brass key
#     on a ring beside the knot, and a tiny brass hurricane lantern hanging at her left hip (it hangs by gravity off
#     the hips bone and swings: HANG in SHADER), its flame glowing through the glass;
#   - a navy-and-cream striped skirt with a ric-rac hem, navy wool tights, tall red rubber boots with fold-down tops
#     (cream lining with little navy anchors);
#   - whimsy: a knitted gull pin and a starfish brooch on her right lapel, a strand of sea-glass beads;
#   - wings (wings()): a gull's, built in span sections (Arm, Forearm, Hand) for the articulated wing system;
#   - crown (crown()): a ring of Fresnel-lens glass in a brass frame, glowing warm, a soft beam slowly sweeping round.
# Her figure is tall_figure.gd's (F): the torso is the sweater, everything over it is placed with F's surface helpers
# and skinned by F.rule; the skirt and the coat's skirt share one weight rule (_skirt_w, from height and the angle
# round her), so the coat always stays outside the skirt as the legs swing.
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const NAME := "Lightkeeper"
const LABEL := "Lighthouse Keeper"
const ROLE := "angel"
const CROWN := "lighthouse_halo"
const CROWN_LABEL := "Solenne's Spotlight"

# Her crouch (TallRig.crouch): knees forward 34 degrees, not the default's deep bend, so the coat skirt and the skirt
# (on the thighs in front) aren't levered up into a shelf; the hips sink as far as the bent legs shorten (thigh 0.567
# * (1 - cos 34) + shin 0.463 * (1 - cos 32): 0.167), boots flat.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -34.0], "upperleg.r": [Vector3.RIGHT, -34.0],
		"lowerleg.l": [Vector3.RIGHT, 66.0], "lowerleg.r": [Vector3.RIGHT, 66.0],
		"foot.l": [Vector3.RIGHT, -32.0], "foot.r": [Vector3.RIGHT, -32.0],
		"spine": [Vector3.RIGHT, 15.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -15.0],
	},
	"drop": 0.167,
}

const HEAD_SCRIPT := "res://scripts/tall/lightkeeper_head.gd"
const STAND_IN := "res://scripts/tall/treetopper.gd"   # (a head until hers builds)

# Colours as seen (the shaders turn them linear).
const PALETTE := {
	"skin": "#f3d2bf",
	"sweater": "#f1e6cc", "sweater_shade": "#c9b68f", "fleck": "#9c8462",
	"coat": "#f7bf1e", "coat_dark": "#a86f06", "coat_hi": "#fff0a6",
	"navy": "#1d2b55", "cream": "#f3ead6", "cord": "#27386c", "red": "#b9343b",
	"brass": "#d6a548", "brass_dark": "#6c4a1b", "brass_hi": "#fff2bd",
	"rope": "#d2b47e", "rope_dark": "#77603c",
	"tights": "#27375f",
	"boot": "#c82c31", "boot_dark": "#5e0f14", "sole": "#2a1d1c",
	"star": "#f28a4c", "glow": "#ffcc74",
}
const SEAGLASS := ["#8fd6b9", "#bfe6e4", "#e6f2ea", "#6fae95", "#9fc8e8", "#dcb66e", "#a8d9c4"]

# Part ids (CUSTOM0.w, SHADER)
const P_SKIN := 0.0
const P_SWEATER := 1.0
const P_KNIT := 2.0       # ribbing: the cuffs (COLOR.r 1; the V-neck's band is painted on the sweater)
const P_COAT := 3.0       # oilskin outside, check lining inside; COLOR.a: 1 coat, 0.5 a pocket, 0.6 a flap, 0.3 a sleeve
const P_CORD := 4.0       # corduroy: COLOR.a 1 the collar (wales from UV2.x), 0.5 a cuff
const P_BRASS := 5.0      # COLOR.a 0.5: a button (an anchor on its face, from UV)
const P_ROPE := 6.0       # COLOR.a = the length of that piece of rope (metres)
const P_SKIRT := 7.0
const P_TIGHTS := 8.0
const P_BOOT := 9.0       # COLOR.a: 1 rubber, 0.5 the cuff's lining, 0.25 its inside
const P_SEAGLASS := 10.0
const P_STAR := 11.0
const P_GULL := 12.0      # COLOR.rgb is the colour
const P_COMPASS := 13.0
const P_LAMP := 14.0      # the lantern's glass

static var _cache := {}


# ================================================================ the pieces Characters asks for

# Her head's script, if it's there and builds.
static func _head():
	if ResourceLoader.exists(HEAD_SCRIPT):
		var s = load(HEAD_SCRIPT)
		if s != null and s.can_instantiate():
			return s
	return null


static func _skin(skin_hex: String) -> String:
	if skin_hex != "":
		return skin_hex
	var h = _head()
	if h != null:
		var pal: Dictionary = h.get_script_constant_map().get("PALETTE", {})
		if pal.has("skin"):
			return str(pal["skin"])
	return str(PALETTE["skin"])


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	_figure()
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


# Her figure (Sara, S5: a fuller bust, a little cleavage showing): a C cup; the sweater a V-neck (NECK_V: its point,
# half width at the top, shape), ribbed round the V, down between the coat's lapels.
const NECK_V := [1.68, 0.079, 1.1]


static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin := _skin(skin_hex)
	match slot:
		"head":
			var h = _head()
			if h != null:
				var pal := {}
				if skin_hex != "":
					pal["skin"] = skin_hex
				h.add(sk, role, pal)
			else:
				load(STAND_IN).add(sk, "head", role, skin_hex)
		"upper":
			K.put(sk, "LK_Body", _body_mesh(), material(skin, false))
			K.put(sk, "LK_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "LK_Coat", _coat_mesh(), material(skin, true))
			K.put(sk, "LK_Trims", _trims_mesh(), material(skin, false))
		"lower":
			K.put(sk, "LK_Skirt", _skirt_mesh(), material(skin, true))
			K.put(sk, "LK_Legs", _legs_mesh(), material(skin, false))
			var lf := _lamp_frame()
			var att := K.hang(sk, "hips", "LK_Lantern", _lantern_mesh(), _hang_mat(skin, lf[0], lf[1], 0.4, lf[2]))
			# a little warm light from the flame (it rides the hips; the lantern itself swings in the shader)
			var l := OmniLight3D.new()
			l.name = "LanternLight"
			l.light_color = Color(1.0, 0.72, 0.38)
			l.light_energy = 0.07
			l.omni_range = 0.3
			l.light_specular = 0.0
			l.light_volumetric_fog_energy = 0.0
			l.shadow_enabled = false
			l.position = (lf[2] as Vector3) + (lf[1] as Vector3) * 0.03
			(att.get_child(0) as Node3D).add_child(l)
			var kf := _key_frame()
			var katt := K.hang(sk, "hips", "LK_Key", _key_mesh(), _hang_mat(skin, kf[0], kf[1], 2.3, kf[2]))
			# (they swing in the shader, so their shadows would stay put: none, and no long streaks down the coat)
			for a in [att, katt]:
				for mi in (a as Node).find_children("*", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	var h = _head()
	if h != null:
		return h.hull()
	return load(STAND_IN).hull()


# ================================================================ small tools

# Her neck (the head's NECK: [y, radius], depth radius * 1.05, centre z -0.006 + 0.012 * (y - 1.84) / 0.2).
static func _neck_table() -> Array:
	var h = _head()
	if h != null:
		var m: Dictionary = h.get_script_constant_map()
		if m.has("NECK"):
			return m["NECK"]
	return F.NECK


# A point `off` out from her neck at height y, `a` round it from her front toward her left. The neck's skin there is
# the head's neck or the figure's sheath over it, whichever is outside (F.neck_skin_r).
static func _neck_pt(y: float, a: float, off: float) -> Vector3:
	var r := maxf(K.curve(_neck_table(), y), F.neck_skin_r(y))
	var zc := F.neck_zc(y)
	return Vector3(sin(a) * (r + off), y, zc + cos(a) * (r * 1.05 + off))


# The torso angle (F.torso_point's a) of a point near the torso.
static func _surf_a(p: Vector3) -> float:
	var y := clampf(p.y, F.CROTCH_Y, F.TOP_Y)
	var hw := K.curve(F._col(F.TORSO, 1), y)
	var hd := K.curve(F._col(F.TORSO, 2), y)
	var zc := K.curve(F._col(F.TORSO, 3), y)
	return atan2((p.z - zc) / hd, p.x / hw)


static func _surf_n(p: Vector3) -> Vector3:
	return F.torso_normal(clampf(p.y, 1.0, 1.94), _surf_a(p), 1.0)


# A lathe round `axis` through c: prof = [[r, h], ...] traced so the outside is on its right going along (bottom
# middle, out, up, back in at the top); `x0` says where round it starts (UV.x 0).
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


# Rings joined into a tube, each ring painted its own COLOR alpha.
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


# A domed brass button facing n (UV = its face, -1..1, x to the viewer's right, y up: SHADER stamps an anchor there).
static func _button(b, c: Vector3, n: Vector3, r: float) -> void:
	var nn := n.normalized()
	var x0 := Vector3.UP.cross(nn)
	if x0.length_squared() < 0.01:
		x0 = Vector3.RIGHT
	b.group()
	b.paint(Color(PALETTE["brass"], 0.5), P_BRASS)
	_lathe(b, c - nn * 0.002, nn, x0, [[0.0, 0.0], [r, 0.0], [r * 1.02, r * 0.22], [r * 0.9, r * 0.38], [r * 0.6, r * 0.48],
			[r * 0.001, r * 0.52]], 10, true)


# ================================================================ weights

# The skirt's and the coat skirt's weights, from the height and the angle round her only, so the coat (further out)
# moves exactly as the skirt under it: the trunk at the top easing onto the thighs lower down (F.skirt_weights), in
# front nearly all of the nearer thigh (or a thigh lifted by a stride, the run or the Throw comes straight through),
# a little less behind (crouched, a back that followed the thighs would swing in through her seat). `side` (+1 / -1)
# puts a whole coat panel on one thigh; 0 parts left from right sharply at the front and back middles.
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
	var out := {}
	if hips > 0.0:
		out["hips"] = hips * (1.0 - leg)
	if spine > 0.0:
		out["spine"] = spine * (1.0 - leg)
	if chest > 0.0:
		out["chest"] = chest * (1.0 - leg)
	if leg > 0.0:
		if sl > 0.0:
			out["upperleg.l"] = leg * sl
		if sl < 1.0:
			out["upperleg.r"] = leg * (1.0 - sl)
	return F._top4(out)


static func _panel_rule(side: float) -> Callable:
	return func(p: Vector3) -> Dictionary: return _skirt_w(p, side)


# ================================================================ the body: the sweater, wrists, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the torso is the sweater (its fitted-cloth surface; SHADER carves the cables); under the skirt, navy
	b.paint(Color(1, 1, 1), P_SWEATER)
	F.torso(b, 44, 1.0, 0.0, 1.395, F.TOP_Y)
	b.group()
	F.torso(b, 20, 1.0, 0.0, F.CROTCH_Y, 1.395)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["skin"]), P_SKIN)
		F.arm_tube(b, side, 0.91, 0.985, 0.0, 14, false)
		b.group()
		F.hand(b, side)
		# the sweater's ribbed cuff, peeking out of the coat's sleeve and turned in at the wrist
		b.group()
		b.paint(Color(1, 0, 0, 1), P_KNIT)
		var rings := []
		for e in [[0.86, 0.0095], [0.9, 0.0105], [0.928, 0.0098], [0.94, 0.0078], [0.944, 0.004], [0.943, 0.0005]]:
			var ring := []
			for j in 24:
				ring.append(F.arm_point(side, float(e[0]), TAU * j / 24.0, float(e[1])))
			rings.append(ring)
		b.tube(rings, false)
	# (the figure's own normals on the sweater's torso, so it shades as one surface up into the neck)
	# (the skin above the V is its own mesh, taking no shadows as her head's neck does: F.split_bare)
	var both := F.split_bare(F.true_normals(b, b.commit(), true), P_SWEATER, NECK_V)
	_cache["body"] = both[0]
	_cache["bare"] = both[1]
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


# ================================================================ the coat

const COAT_D := 0.013          # the oilskin's distance out from the sweater
const COAT_LO := 1.385         # the coat's body ends under the belt...
const COAT_TOP := 1.912        # ...and comes up to here round the back of her neck
const CS_TOP := 1.418          # the coat's skirt starts under the belt
const ROPE_D := 0.034          # the rope belt's middle, out from the sweater
const ROPE_R := 0.0115


# The coat's front edges (x) above the belt: a deep V framing the sweater.
static func _ox(y: float) -> float:
	return K.curve([[1.37, 0.036], [1.45, 0.047], [1.55, 0.067], [1.65, 0.083], [1.76, 0.093], [1.86, 0.094], [1.92, 0.09]], y)


# The coat's body at height y, s round her from her right front edge (0) by her back to her left front edge (1).
static func _coat_up(s: float, y: float, extra := 0.0) -> Vector3:
	var ox := _ox(y)
	var a := lerpf(F.front_a(y, -ox, ), F.front_a(y, ox) + TAU, s)
	var blouse := 0.006 * smoothstep(1.41, 1.46, y) * smoothstep(1.62, 1.49, y)
	# (inside the arms' foot loops it dips a little, as the figure's own skin does under the arm's root: the sleeve
	# grows out of the coat's surface there, tangent to it, and must always cover it)
	var dip := F._root_dip(y, a) * 2.5
	return F.torso_out(y, a, COAT_D + blouse + extra - dip, 1.0)


# The skirt's (and the coat skirt's) base surface: her waist and hips eased out, then holding the hips' width.
const SKIRT_EASE := [[1.12, 0.02], [1.25, 0.012], [1.36, 0.007], [1.45, 0.005]]
const SKIRT_FLARE := [[0.6, 0.075], [0.72, 0.058], [0.85, 0.038], [0.95, 0.022], [1.05, 0.008], [1.12, 0.0]]
const COAT_FLARE := [[0.6, 0.112], [0.75, 0.082], [0.9, 0.052], [1.0, 0.034], [1.1, 0.017], [1.2, 0.006], [1.3, 0.0]]
const SKIRT_TOP := 1.402
const SKIRT_HEM := 0.725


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


static func _skirt_surf(y: float, th: float) -> Vector3:
	var fold := 0.006 * sin(th * 9.0 + 0.7 * sin(th * 2.0)) * smoothstep(1.12, 0.8, y)
	return _flared(y, th, 0.0, K.curve(SKIRT_FLARE, y) + fold)


static func _coat_surf(y: float, th: float, extra := 0.0) -> Vector3:
	var fold := 0.009 * sin(th * 5.0 + 1.1) * smoothstep(1.15, 0.75, y)
	return _flared(y, th, 0.012 + 0.006 * smoothstep(1.41, 1.3, y), K.curve(COAT_FLARE, y) + fold + extra)


# How far round from her front the coat skirt's front edge is at height y: a cutaway, opening wider toward the hem.
static func _gap(y: float) -> float:
	return 0.11 + 0.78 * pow(clampf((CS_TOP - y) / 0.64, 0.0, 1.0), 1.6)


# The coat skirt's hem by s (0 its front edge .. 1 the back vent): high at the cutaway front, to the knee behind.
static func _coat_hem(s: float) -> float:
	return lerpf(0.79, 0.645, smoothstep(0.0, 0.55, s))


static func _coat_mesh() -> ArrayMesh:
	if _cache.has("coat"):
		return _cache["coat"]
	var b := K.Bag.new()
	# ---- the body, from under the belt to round her neck, open down the front
	b.use(F.rule())
	b.paint(Color(PALETTE["coat"], 1.0), P_COAT)
	var cols := 48
	var rows := 22
	var grid := []
	var u2 := []
	for i in rows + 1:
		var t := float(i) / rows
		var y := lerpf(COAT_LO, COAT_TOP, 1.0 - pow(1.0 - t, 1.3))
		var row := []
		for j in cols + 1:
			row.append(_coat_up(float(j) / cols, y))
		grid.append(row)
		u2.append(_edge_dist(row, 10.0))
	b.grid(grid, func(p: Vector3) -> Vector3: return _surf_n(p), false, [], u2)
	# ---- sleeves: oilskin over the figure's arm, creased inside the elbow, a little looser toward the cuff
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["coat"], 0.3), P_COAT)
		var srings := []
		var su2 := []
		for x: float in F.arm_xs(F.ARM_X0, 0.85):
			var ring := []
			for j in 22:
				var phi := TAU * j / 22.0
				var fold := 0.0045 * pow(sin(clampf((x - 0.56) / 0.15, 0.0, 1.0) * PI * 2.5), 2.0) * smoothstep(0.54, 0.58, x) \
						* smoothstep(0.72, 0.68, x) * smoothstep(-0.4, 0.7, sin(phi))
				# (its root grows out of the coat's body as the figure's arm grows out of her torso: at the foot loop it is
				# the coat's own surface, COAT_D out, tangent to it, so shoulder, sleeve head and armpit are one surface)
				var p := _sleeve_at(side, x, phi)
				var stiff := smoothstep(0.3, 0.4, x) * smoothstep(0.85, 0.79, x)
				if stiff > 0.0:
					p = p.lerp(_sleeve_stiff(side, x, phi), stiff)
				var c := F.arm_center(side, x)
				ring.append(p + (p - c).normalized() * fold * lerpf(1.0, 0.6, stiff))
			srings.append(ring)
			su2.append(Vector2(10.0, 10.0))
		b.tube(srings, false, su2)
		# the turned-back cuff: navy corduroy
		b.group()
		b.paint(Color(PALETTE["cord"], 0.5), P_CORD)
		var crings := []
		for e in [[0.825, 0.017], [0.831, 0.025], [0.84, 0.0275], [0.878, 0.0282], [0.889, 0.027], [0.893, 0.022], [0.892, 0.016]]:
			var ring := []
			for j in 24:
				ring.append(F.arm_point(side, float(e[0]), TAU * j / 24.0, float(e[1])))
			crings.append(ring)
		b.tube(crings, false)
	# ---- the shawl collar, rolling into the lapels (navy corduroy)
	_collar(b)
	# ---- the skirt: two panels, the cutaway front and the back vent; pockets
	for side: float in [-1.0, 1.0]:
		_coat_panel(b, side)
	_cache["coat"] = b.commit()
	return _cache["coat"]


# The sleeve as it would lie on the figure's arm at x, phi: COAT_D out at the root, 15 mm along the arm, 5 mm looser
# toward the cuff.
static func _sleeve_at(side: float, x: float, phi: float) -> Vector3:
	var d := lerpf(COAT_D, 0.015, smoothstep(F.ARM_X0, F.ARM_JOIN, x))
	return F.arm_point(side, x, phi, d + 0.005 * smoothstep(0.45, 0.85, x))


# The stiff oilskin's sleeve at x, phi (Dec 6 night: on the contoured arm the sleeve showed every muscle, the biceps,
# the elbow and the forearm's swell, as lumps on a raincoat): below the sleeve head (STIFF_X0) it no longer follows the
# arm but tapers straight from there to the cuff (how far out _sleeve_at stands at the two ends), only ever coming
# SLEEVE_CLEAR from the arm (a soft max, so no kink where that takes over); the elbow keeps its soft crease (the
# caller's fold). The caller blends the sleeve head and the cuff end back onto _sleeve_at, so the shoulder and the
# corduroy cuff meet it exactly as before.
const SLEEVE_CLEAR := 0.008
const STIFF_X0 := 0.44
const STIFF_X1 := 0.85
static func _sleeve_stiff(side: float, x: float, phi: float) -> Vector3:
	var c := F.arm_center(side, x)
	var here := _sleeve_at(side, x, phi)
	var r0 := (_sleeve_at(side, STIFF_X0, phi) - F.arm_center(side, STIFF_X0)).length()
	var r1 := (_sleeve_at(side, STIFF_X1, phi) - F.arm_center(side, STIFF_X1)).length()
	var a := lerpf(r0, r1, clampf((x - STIFF_X0) / (STIFF_X1 - STIFF_X0), 0.0, 1.0))
	if x < STIFF_X0:
		a = maxf(a, (here - c).length())
	var m := (F.arm_point(side, x, phi) - c).length() + SLEEVE_CLEAR
	var r := 0.5 * (a + m + sqrt((a - m) * (a - m) + 0.006 * 0.006))
	return c + (here - c).normalized() * r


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


# The collar's line: up her left front edge from the belt, round the back of her neck, down her right front edge.
# Each point: [point, across (out over the coat, away from the opening), normal, width].
static func _lapel() -> Array:
	if _cache.has("lapel"):
		return _cache["lapel"]
	var pts := []
	var ys := [1.412, 1.46, 1.53, 1.61, 1.69, 1.77, 1.84, 1.885]
	for y: float in ys:
		pts.append(_coat_up(1.0, y))
	for s: float in [0.9, 0.78, 0.64, 0.5, 0.36, 0.22, 0.1]:
		pts.append(_coat_up(s, COAT_TOP - 0.004))
	for k in ys.size():
		pts.append(_coat_up(0.0, float(ys[ys.size() - 1 - k])))
	var path := K.spline(pts, 100)
	var n := path.size()
	var out := []
	for i in n:
		var p: Vector3 = path[i]
		var t := ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var nrm := _surf_n(p)
		var across := nrm.cross(t).normalized()
		if across.dot(Vector3(signf(p.x), -1.0, 0.0)) < 0.0:
			across = -across
		var f := float(i) / (n - 1)
		var e := minf(f, 1.0 - f)                   # 0 at the belt ends .. 0.5 behind her neck
		var w := lerpf(0.01, 0.062, smoothstep(0.0, 0.3, e))
		out.append([p, across, nrm, w])
	_cache["lapel"] = out
	return out


# A point on the collar: along index i, v 0 (the fold) .. 1 (its outer edge).
static func _lapel_pt(L: Array, i: int, v: float, lift := 0.0) -> Vector3:
	var e: Array = L[i]
	var p: Vector3 = e[0]
	var nrm: Vector3 = e[2]
	var q := p + (e[1] as Vector3) * (v * float(e[3])) + nrm * (0.0035 + 0.0065 * pow(1.0 - v, 2.0) + lift)
	# (never into the coat: at least 3 mm over it)
	var s := F.torso_out(clampf(q.y, 1.0, COAT_TOP), _surf_a(q), COAT_D, 1.0)
	var sn := _surf_n(q)
	var d := (q - s).dot(sn)
	if d < 0.003 + lift:
		q += sn * (0.003 + lift - d)
	# (and over the sleeve's head, which stands proud of the coat's body at the shoulder)
	if absf(q.x) > F.ARM_X0 - 0.01 and q.y > 1.7:
		var ax := clampf(absf(q.x), F.ARM_X0, 0.85)
		var ac := F.arm_center(signf(q.x), ax)
		var dv := Vector3(0.0, q.y - ac.y, q.z - ac.z)
		var need := F.arm_r(ax) + 0.019 + 0.0065 + lift
		if dv.length() < need:
			q = Vector3(q.x, ac.y, ac.z) + dv.normalized() * need
	return q


static func _collar(b) -> void:
	var L := _lapel()
	b.use(F.rule())
	b.group()
	b.paint(Color(PALETTE["cord"], 1.0), P_CORD)
	var vs := [0.0, 0.12, 0.3, 0.52, 0.76, 1.0]
	var grid := []
	var uvs := []
	var u2 := []
	var along := 0.0
	for i in L.size():
		if i > 0:
			along += (L[i][0] as Vector3).distance_to(L[i - 1][0])
		var row := []
		var ur := []
		var u2r := []
		for v: float in vs:
			row.append(_lapel_pt(L, i, v))
			ur.append(Vector2(v, along))
			u2r.append(Vector2(along, v))
		grid.append(row)
		uvs.append(ur)
		u2.append(u2r)
	b.grid(grid, func(p: Vector3) -> Vector3: return _surf_n(p), false, uvs, u2)
	# the soft roll along the fold, over the coat's raw edge
	b.group()
	var roll := []
	for i in L.size():
		roll.append(_lapel_pt(L, i, 0.0) - (L[i][1] as Vector3) * 0.0015 - (L[i][2] as Vector3) * 0.002)
	var cnt := roll.size()
	b.round_tube(roll, L[0][2], 5, func(t: float) -> float:
		return 0.0042 * lerpf(0.5, 1.0, smoothstep(0.0, 0.08, minf(t, 1.0 - t))))


# One coat skirt panel (side +1 her left): from under the belt to the hem, from the cutaway front edge round to the
# back vent (overlapping the other panel there, the left one on top), the pocket on it.
static func _coat_panel(b, side: float) -> void:
	b.use(_panel_rule(side))
	b.group()
	b.paint(Color(PALETTE["coat"], 1.0), P_COAT)
	var cols := 24
	var rows := 18
	var grid := []
	var u2 := []
	for i in rows + 1:
		var t := float(i) / rows
		var row := []
		var hems := []
		for j in cols + 1:
			var s := float(j) / cols
			var hem := _coat_hem(s)
			var y := lerpf(CS_TOP, hem, t)
			var th := lerpf(_gap(y), PI + 0.035, s)
			var lap := 0.0025 * smoothstep(0.85, 1.0, s) if side > 0.0 else 0.0
			var p := _coat_surf(y, th, lap)
			row.append(Vector3(p.x * side, p.y, p.z))
			hems.append(y - hem)
		grid.append(row)
		var d: Array = _edge_dist(row, 0.0)
		for j in d.size():
			# (only the front edge counts for the stitching: the vent's edge is stitched by the other panel lying on it)
			var acc := 0.0 if j == 0 else (d[j] as Vector2).x
			d[j] = Vector2(acc if j < d.size() / 2 else 10.0, float(hems[j]))
		u2.append(d)
	b.grid(grid, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.015), false, [], u2)
	# the patch pocket and its flap (COLOR.a 0.5 / 0.6: SHADER stitches round UV's edges)
	var thc := 1.0
	b.group()
	b.paint(Color(PALETTE["coat"], 0.5), P_COAT)
	var pg := []
	var puv := []
	for i in 6:
		var t := float(i) / 5.0
		var y := lerpf(1.252, 1.112, t)
		var row := []
		var ur := []
		for j in 7:
			var s := float(j) / 6.0
			var th := thc + lerpf(-0.21, 0.21, s) * (1.0 - 0.08 * t)
			var corner := 0.004 * pow(absf(s - 0.5) * 2.0, 6.0) * smoothstep(0.7, 1.0, t)
			var p := _coat_surf(y + corner * 2.0, th, 0.0035)
			row.append(Vector3(p.x * side, p.y, p.z))
			ur.append(Vector2(s, t))
		pg.append(row)
		puv.append(ur)
	b.grid(pg, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.015), false, puv)
	b.group()
	b.paint(Color(PALETTE["coat"], 0.6), P_COAT)
	var fg := []
	var fuv := []
	for i in 4:
		var t := float(i) / 3.0
		var row := []
		var ur := []
		for j in 9:
			var s := float(j) / 8.0
			var drop := 0.008 * (1.0 - pow(absf(s - 0.5) * 2.0, 2.0))     # the flap's lower edge curves down in the middle
			var y := lerpf(1.272, 1.236 - drop, t)
			var th := thc + lerpf(-0.225, 0.225, s)
			var p := _coat_surf(y, th, 0.0075)
			row.append(Vector3(p.x * side, p.y, p.z))
			ur.append(Vector2(s, t))
		fg.append(row)
		fuv.append(ur)
	b.grid(fg, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.015), false, fuv)


# ================================================================ the trims: belt, compass, buttons, beads, brooches

static func _rope_pt(th: float, off := 0.0, dy := 0.0) -> Vector3:
	return F.torso_th(F.WAIST_Y + dy, th, ROPE_D + off, 1.0)


static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	# ---- the rope belt (one thick rope; SHADER twists its strands)
	b.use(F.rule())
	b.group()
	var path := []
	var segs := 90
	for i in segs + 1:
		path.append(_rope_pt(TAU * float(i % segs) / segs))
	var total := 0.0
	for i in range(1, path.size()):
		total += (path[i] as Vector3).distance_to(path[i - 1])
	b.paint(Color(PALETTE["rope"], total), P_ROPE)
	b.round_tube(path, Vector3.UP, 7, func(_t: float) -> float: return ROPE_R, false)
	# ---- the knot at her right hip and its two tails, whipped and frayed at the ends
	var kth := -0.66
	var kc := _rope_pt(kth, 0.012)
	b.group()
	b.paint(Color(PALETTE["rope"], 0.12), P_ROPE)
	var kn := Vector3(sin(kth), 0, cos(kth))
	var kt := Vector3(cos(kth), 0, -sin(kth))
	b.blob(kc, 6, 10, func(d: Vector3) -> Vector3:
		var lump := 1.0 + 0.18 * sin(atan2(d.y, d.dot(kt)) * 3.0 + d.dot(kn) * 2.0)
		return (kt * d.dot(kt) * 0.021 + Vector3.UP * d.y * 0.018 + kn * d.dot(kn) * 0.014) * lump)
	for k in 2:
		var tail_side := -1.0
		b.use(_panel_rule(tail_side))
		var y1: float = [1.25, 1.22][k]
		var th1: float = [-0.6, -0.76][k]
		var pts := []
		for q in 6:
			var f := float(q) / 5.0
			var y := lerpf(F.WAIST_Y - 0.012, y1, f)
			var th := lerpf(kth + (0.012 if k == 0 else -0.012), th1, f)
			var p := _coat_surf(y, -th, 0.012 + 0.004 * sin(f * PI))
			pts.append(Vector3(-p.x, p.y, p.z))
		var tp := K.spline(pts, 14)
		var tl := 0.0
		for i in range(1, tp.size()):
			tl += (tp[i] as Vector3).distance_to(tp[i - 1])
		b.group()
		b.paint(Color(PALETTE["rope"], tl), P_ROPE)
		b.round_tube(tp, kn, 7, func(t: float) -> float: return 0.0098 * (1.0 - 0.1 * t), true)
		# the whipping near its end (brass wire) and the frayed tuft
		var e: Vector3 = tp[tp.size() - 1]
		var e0: Vector3 = tp[tp.size() - 3]
		var dirn := (e - e0).normalized()
		b.group()
		b.paint(Color(PALETTE["brass"], 1.0), P_BRASS)
		b.round_tube([e - dirn * 0.016, e - dirn * 0.006], kn, 8, func(_t: float) -> float: return 0.0108, true)
		b.group()
		b.paint(Color(PALETTE["rope"], 0.04), P_ROPE)
		b.round_tube([e, e + dirn * 0.018 + Vector3(0, -0.002, 0)], kn, 8, func(t: float) -> float: return lerpf(0.0105, 0.013, t) * (1.0 - pow(t, 4.0) * 0.6), true)
	b.use(F.rule())
	# ---- the compass on the belt at her front
	_compass(b)
	# ---- brass anchor buttons: down the coat skirt's fronts, beside the lapels' tips, on the cuffs, on the pocket flaps
	for side: float in [-1.0, 1.0]:
		b.use(_panel_rule(side))
		for y: float in [1.335, 1.225]:
			var th := _gap(y) + 0.075
			var p := _coat_surf(y, th, 0.0)
			p.x *= side
			_button(b, p, Vector3(p.x, 0.0, p.z + 0.015), 0.0105)
		var fp := _coat_surf(1.244, 1.0, 0.0075)
		fp.x *= side
		_button(b, fp + Vector3(0, -0.004, 0), Vector3(fp.x, 0.0, fp.z + 0.015), 0.0085)
		b.use(F.rule())
		var by := 1.48
		var ba := F.front_a(by, side * (_ox(by) + 0.043))
		_button(b, F.torso_out(by, ba, COAT_D + 0.002, 1.0), F.torso_normal(by, ba, 1.0), 0.0105)
		var cp := F.arm_point(side, 0.858, 1.45, 0.0282)
		_button(b, cp, cp - F.arm_center(side, 0.858), 0.0075)
	# ---- the sea-glass necklace, lying on her skin in the sweater's V
	_necklace(b)
	# ---- the knitted gull pin and the starfish brooch on her right lapel (her braid lies over the left)
	_starfish(b)
	_gull_pin(b)
	_cache["trims"] = b.commit()
	return _cache["trims"]


static func _compass(b) -> void:
	var c := _rope_pt(0.0, 0.007)
	var n := F.torso_normal(F.WAIST_Y, PI * 0.5, 1.0)
	n = Vector3(n.x, n.y * 0.4, n.z).normalized()
	var x0 := Vector3.RIGHT
	var r := 0.024
	b.group()
	b.paint(Color(PALETTE["brass"], 1.0), P_BRASS)
	# the case: a short drum, a rounded back and a raised bezel round the glass
	_lathe(b, c - n * 0.004, n, x0, [[0.0, 0.0], [r * 0.9, 0.0], [r * 1.02, 0.003], [r * 1.05, 0.008], [r * 1.0, 0.0118], [r * 0.86, 0.0122],
			[r * 0.84, 0.0102]], 28)
	# the face under the glass (SHADER draws the rose and the wavering needle from UV)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_COMPASS)
	_lathe(b, c - n * 0.004, n, x0, [[r * 0.84, 0.0102], [r * 0.6, 0.0108], [r * 0.001, 0.011]], 28, true)
	# the bow on top and the lugs at its sides the rope runs through
	b.paint(Color(PALETTE["brass"], 1.0), P_BRASS)
	var up := (Vector3.UP - n * n.y).normalized()
	var side := n.cross(up).normalized()
	_torus(b, c + up * (r + 0.006) + n * 0.002, side, 0.0055, 0.0017, 10, 5)
	for s: float in [-1.0, 1.0]:
		_torus(b, c + side * s * (r + 0.004) + n * 0.002, up, 0.0085, 0.0022, 10, 5)


static func _necklace(b) -> void:
	b.use(F.rule())
	# the strand's line over her chest: from the sides of her neck down to a point under the hollow of her throat
	var ctrl := []
	for x: float in [-0.064, -0.058, -0.045, -0.025, 0.0, 0.025, 0.045, 0.058, 0.064]:
		var ax := absf(x)
		var y := 1.868 - 0.12 * pow(1.0 - ax / 0.064, 0.85) + 0.0
		ctrl.append(F.torso_front(y, x, 0.0, 1.0))
	var line := K.spline(ctrl, 60)
	# (lifted off the sweater: the bead radius plus the knit's thickness)
	for i in line.size():
		var p: Vector3 = line[i]
		line[i] = F.torso_out(p.y, _surf_a(p), 0.009, 1.0)
	var n := line.size()
	b.group()
	b.paint(Color(PALETTE["rope_dark"], 0.3), P_ROPE)
	b.round_tube(line, Vector3.FORWARD, 4, func(_t: float) -> float: return 0.0011, false)
	var beads := 17
	for k in beads:
		var f := (float(k) + 0.5) / beads
		var i := int(f * (n - 1))
		var p: Vector3 = line[i]
		var big := k == beads / 2
		var r := 0.0085 if big else lerpf(0.0052, 0.0068, K.hash1(k * 3.3))
		var tint := Color(SEAGLASS[(k * 3) % SEAGLASS.size()])
		var seed := float(k) * 1.7
		b.group()
		b.paint(tint, P_SEAGLASS)
		var nn := _surf_n(p)
		var c := p + nn * (r * 0.3) + (Vector3(0, -r * 0.6, 0) if big else Vector3.ZERO)
		b.blob(c, 4, 7 if big else 6, func(d: Vector3) -> Vector3:
			# a tumbled pebble: flattened against her, its corners worn round, each one its own shape
			var lump := 1.0 + 0.16 * sin(d.x * 5.0 + seed) * cos(d.y * 4.0 - seed * 0.7) + 0.08 * sin(d.z * 7.0 + seed * 2.0)
			var q := d * r * lump
			q -= nn * q.dot(nn) * 0.35
			if big:
				q.y *= 1.35
			return q)


# A point on a lapel at height y (side +1 her left), v across it, `lift` over it, and the lapel's normal there.
static func _on_lapel(side: float, y: float, v: float, lift: float) -> Array:
	var L := _lapel()
	var best := 0
	var bd := INF
	for i in L.size():
		var p: Vector3 = L[i][0]
		if signf(p.x) != side:
			continue
		var d := absf(p.y - y)
		if d < bd:
			bd = d
			best = i
	return [_lapel_pt(L, best, v, lift), L[best][2], L[best][1]]


static func _starfish(b) -> void:
	# (on her right lapel, under the gull: her braid falls over the left one)
	var at := _on_lapel(-1.0, 1.585, 0.55, 0.004)
	var c: Vector3 = at[0]
	var nn: Vector3 = at[1]
	var xa := Vector3.UP.cross(nn).normalized()
	var ya := nn.cross(xa)
	b.group()
	b.paint(Color(PALETTE["star"]), P_STAR)
	var R := 0.0235
	var tilt := 0.35
	b.blob(c, 7, 40, func(d: Vector3) -> Vector3:
		var lx := d.dot(xa)
		var ly := d.dot(ya)
		var lz := d.dot(nn)
		var ang := atan2(ly, lx) - PI * 0.5 + tilt
		var arm := pow(0.5 + 0.5 * cos(ang * 5.0), 1.7)
		var rr := R * (0.3 + 0.7 * arm) * (1.0 + 0.05 * sin(ang * 13.0))
		var pl := Vector2(lx, ly)
		var plen := pl.length()
		var q := Vector2.ZERO if plen < 1e-5 else pl / maxf(plen, 1e-5) * rr * pow(plen, 0.8)
		var th := (0.0035 + 0.004 * (1.0 - arm * 0.6)) * (1.0 - plen * 0.5)
		return xa * q.x + ya * q.y + nn * lz * (th * 1.6 if lz > 0.0 else th * 0.6))


static func _gull_pin(b) -> void:
	var at := _on_lapel(-1.0, 1.705, 0.5, 0.003)
	var c: Vector3 = at[0]
	var nn: Vector3 = at[1]
	var xa := Vector3.UP.cross(nn).normalized()
	var ya := nn.cross(xa)
	var white := Color("#f7f4ec")
	var grey := Color("#9aa7b2")
	var dark := Color("#3b4048")
	var orange := Color("#f2a531")
	# a plump knitted gull gliding toward her middle: body, head, two wings up in a soft "m"
	var fwd := xa      # (on her right lapel, it flies toward her left)
	b.group()
	b.paint(white, P_GULL)
	b.blob(c, 4, 8, func(d: Vector3) -> Vector3:
		return fwd * d.dot(fwd) * 0.013 + ya * d.dot(ya) * 0.0075 + nn * d.dot(nn) * 0.006 * (1.0 if d.dot(nn) > 0.0 else 0.4))
	var hc := c + fwd * 0.012 + ya * 0.004 + nn * 0.002
	b.group()
	b.blob(hc, 4, 7, func(d: Vector3) -> Vector3: return d * Vector3(0.0058, 0.0058, 0.0058))
	b.group()
	b.paint(orange, P_GULL)
	b.round_tube([hc + fwd * 0.0045, hc + fwd * 0.0105 - ya * 0.0012], nn, 5, func(t: float) -> float: return lerpf(0.0022, 0.0004, t), true)
	b.group()
	b.paint(dark, P_GULL)
	b.blob(hc + fwd * 0.0022 + ya * 0.0018 + nn * 0.0052, 2, 4, func(d: Vector3) -> Vector3: return d * 0.0011)
	for s: float in [-1.0, 1.0]:
		var root := c + fwd * 0.002 * s + ya * 0.003 + nn * 0.004
		var mid := root + fwd * 0.012 * s + ya * 0.009
		var tip := mid + fwd * 0.012 * s - ya * 0.003
		b.group()
		b.paint(grey, P_GULL)
		b.round_tube(K.spline([root, mid, tip], 6), nn, 5, func(t: float) -> float: return lerpf(0.0034, 0.0012, t), true)
		b.group()
		b.paint(dark, P_GULL)
		b.blob(tip, 2, 4, func(d: Vector3) -> Vector3: return d * 0.0016)


# ================================================================ the skirt

static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(_skirt_w)
	b.paint(Color(1, 1, 1), P_SKIRT)
	var rings := []
	var rows := 22
	var m := 64
	for i in rows + 1:
		var t := float(i) / rows
		var y := lerpf(SKIRT_TOP, SKIRT_HEM, pow(t, 0.9))
		var ring := []
		for j in m:
			ring.append(_skirt_surf(y, TAU * j / m))
		rings.append(ring)
	# the hem turned up inside a little, so it has an edge
	var last: Array = rings[-1]
	var inner := []
	for p: Vector3 in last:
		var d := Vector2(p.x, p.z + 0.015).normalized() * 0.006
		inner.append(Vector3(p.x - d.x, p.y + 0.012, p.z - d.y))
	rings.append(inner)
	b.tube(rings, false)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# ================================================================ legs and boots

const BOOT_TOP := 0.505


# The boot's shaft round the leg: a welly's loose, nearly straight shaft (never in to the calf).
static func _boot_r(y: float) -> float:
	return maxf(F.leg_r(y) + 0.012, K.curve([[0.06, 0.05], [0.14, 0.056], [0.3, 0.064], [0.5, 0.07]], y))


static func _boot_pt(side: float, y: float, a: float, extra := 0.0) -> Vector3:
	var c := F.leg_center(side, y)
	var r := _boot_r(minf(y, BOOT_TOP)) + extra
	return c + Vector3(sin(a) * side * r, 0.0, cos(a) * r * 1.1 - 0.004)


# A level ring round the boot's foot at height y, from z0 (heel) to z1 (toe), `p` how square its corners are, the toe
# a little narrower than the tread; a = 0 its front, as _boot_pt's.
static func _welly_ring(side: float, y: float, z0: float, z1: float, w: float, p: float, n: int) -> Array:
	# (never inside the shaft's own round, so the two meet without a pinch)
	var lc := F.leg_center(side, maxf(y, 0.15))
	var cx := lc.x
	var r := _boot_r(maxf(y, 0.15))
	z0 = minf(z0, lc.z - 0.004 - r * 1.1)
	z1 = maxf(z1, lc.z - 0.004 + r * 1.1)
	w = maxf(w, r)
	var zc := (z0 + z1) * 0.5
	var hl := (z1 - z0) * 0.5
	var ring := []
	for j in n:
		var a := TAU * j / n
		var s := sin(a)
		var c := cos(a)
		var ss := signf(s) * pow(absf(s), 2.0 / p)
		var cc := signf(c) * pow(absf(c), 2.0 / p)
		var ww := w * (1.0 - 0.16 * pow(maxf(cc, 0.0), 3.0))
		ring.append(Vector3(cx + side * ss * ww, y, zc + cc * hl))
	return ring


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		# navy wool tights
		b.group()
		b.paint(Color(1, 1, 1), P_TIGHTS)
		F.leg_tube(b, side, F.LEG_TOP, 0.45, 0.0, 16, true)
		# the welly, one piece: the shaft, then level rings growing forward into the instep and a chunky round toe,
		# a welt round the sole, the sole flat on the ground
		b.group()
		b.paint(Color(PALETTE["boot"], 1.0), P_BOOT)
		var rings := []
		var n := 22
		for k in 8:
			var y := lerpf(BOOT_TOP - 0.01, 0.235, float(k) / 7.0)
			var ring := []
			for j in n:
				ring.append(_boot_pt(side, y, TAU * j / n))
			rings.append(ring)
		# [y, back, front, half-width, squareness]
		for e in [[0.2, -0.121, -0.004, 0.053, 2.0], [0.165, -0.125, 0.025, 0.055, 2.1], [0.13, -0.128, 0.075, 0.056, 2.3],
				[0.104, -0.13, 0.118, 0.056, 2.5], [0.085, -0.13, 0.16, 0.056, 2.6], [0.066, -0.13, 0.19, 0.056, 2.7],
				[0.046, -0.129, 0.207, 0.0555, 2.8], [0.031, -0.128, 0.212, 0.055, 2.8], [0.022, -0.128, 0.212, 0.0555, 2.8], [0.013, -0.131, 0.217, 0.0575, 2.8],
				[0.0015, -0.127, 0.213, 0.0555, 2.8]]:
			rings.append(_welly_ring(side, float(e[0]), float(e[1]), float(e[2]), float(e[3]), float(e[4]), n))
		b.tube(rings, true)
		# the fold-down top: red inside rising over the fold, then the cream lining turned out and down
		var prof := [[0.488, 0.0, 0.25], [0.522, 0.001, 0.25], [0.53, 0.004, 0.25], [0.535, 0.0085, 0.5], [0.531, 0.0135, 0.5],
				[0.515, 0.0158, 0.5], [0.472, 0.0178, 0.5], [0.459, 0.0168, 0.5], [0.455, 0.0118, 0.5]]
		var crings := []
		var alphas := []
		for e in prof:
			var ring := []
			for j in 22:
				var a := TAU * j / 22.0
				ring.append(_boot_pt(side, float(e[0]), a, float(e[1])))
			crings.append(ring)
			alphas.append(float(e[2]))
		b.group()
		_tube_a(b, crings, alphas, Color(PALETTE["boot"]), P_BOOT)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ the lantern and the key (rigid on the hips, HANG)

# [pivot (the ring on the belt), outward, the lantern's middle]
static func _lamp_frame() -> Array:
	var th := 0.98
	var od := Vector3(sin(th), 0.0, cos(th))
	var piv := _rope_pt(th, 0.009, -0.006)
	var yc := piv.y - 0.088
	var cs := _coat_surf(yc, th, 0.0)
	var c := Vector3(cs.x, yc, cs.z) + od * 0.027
	return [piv, od, c]


static func _lantern_mesh() -> ArrayMesh:
	if _cache.has("lantern"):
		return _cache["lantern"]
	var f := _lamp_frame()
	var piv: Vector3 = f[0]
	var od: Vector3 = f[1]
	var c: Vector3 = f[2]
	var tg := Vector3.UP.cross(od).normalized()
	var b := K.Bag.new()
	b.use(["hips"])
	var up := Vector3.UP
	var brass := Color(PALETTE["brass"], 1.0)
	# the base, the glass globe, the cap and its little chimney
	b.group()
	b.paint(brass, P_BRASS)
	_lathe(b, c, up, od, [[0.0, -0.043], [0.018, -0.043], [0.0205, -0.041], [0.021, -0.034], [0.0185, -0.031], [0.016, -0.03]], 16)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_LAMP)
	_lathe(b, c, up, od, [[0.016, -0.031], [0.0192, -0.02], [0.0206, -0.005], [0.0192, 0.01], [0.0148, 0.02]], 16)
	b.group()
	b.paint(brass, P_BRASS)
	_lathe(b, c, up, od, [[0.0145, 0.018], [0.0198, 0.0205], [0.0196, 0.025], [0.0135, 0.031], [0.0088, 0.034], [0.0082, 0.043],
			[0.0098, 0.0445], [0.0096, 0.047], [0.0005, 0.049]], 16)
	# four guard wires bowed round the glass
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var rd := od * cos(a) + tg * sin(a)
		var pts := []
		for e in [[0.0195, -0.03], [0.0232, -0.018], [0.0245, -0.004], [0.0232, 0.01], [0.0185, 0.02]]:
			pts.append(c + rd * float(e[0]) + up * float(e[1]))
		b.group()
		b.round_tube(K.spline(pts, 6), od, 4, func(_t: float) -> float: return 0.0013, false)
	# the bail: a wire arch from the cap's sides up to a loop, and the ring round the belt it hangs from
	var apex := c + up * 0.066
	var bail := []
	for k in 9:
		var a := PI * float(k) / 8.0
		bail.append(c + up * (0.024 + 0.038 * sin(a)) + tg * (0.021 * cos(a)))
	b.group()
	b.round_tube(bail, od, 4, func(_t: float) -> float: return 0.0012, false)
	# the ring round the rope, one link through it at right angles, and the bail's loop through that
	_torus(b, piv, tg, 0.0105, 0.0019, 12, 5)
	_torus(b, piv - up * 0.0108, od, 0.0052, 0.0013, 10, 4)
	_torus(b, piv - up * 0.0205, tg, 0.0046, 0.0013, 10, 4)
	var _apex := apex
	_cache["lantern"] = b.commit_rigid()
	return _cache["lantern"]


# [pivot, outward, the key's middle]
static func _key_frame() -> Array:
	var th := -0.93
	var od := Vector3(sin(th), 0.0, cos(th))
	var piv := _rope_pt(th, 0.009, -0.006)
	var yc := piv.y - 0.065
	var cs := _coat_surf(yc, th, 0.0)
	return [piv, od, Vector3(cs.x, yc, cs.z) + od * 0.008]


static func _key_mesh() -> ArrayMesh:
	if _cache.has("key"):
		return _cache["key"]
	var f := _key_frame()
	var piv: Vector3 = f[0]
	var od: Vector3 = f[1]
	var c: Vector3 = f[2]
	var tg := Vector3.UP.cross(od).normalized()
	var b := K.Bag.new()
	b.use(["hips"])
	b.paint(Color(PALETTE["brass"], 1.0), P_BRASS)
	# the ring round the belt, the key's bow (a ring with a little four-petalled cut), its shaft and its bit
	_torus(b, piv, tg, 0.012, 0.0017, 12, 5)
	var bow_c := Vector3(c.x, piv.y - 0.025, c.z)
	_torus(b, bow_c, od, 0.0105, 0.0026, 14, 5)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		_torus(b, bow_c + (Vector3.UP * cos(a) + tg * sin(a)) * 0.0042, od, 0.0028, 0.0011, 8, 4)
	var s0 := bow_c - Vector3.UP * 0.012
	var s1 := s0 - Vector3.UP * 0.056
	b.group()
	b.round_tube([s0, s0 - Vector3.UP * 0.004], od, 8, func(_t: float) -> float: return 0.0042, true)
	b.group()
	b.round_tube([s0, s1], od, 7, func(_t: float) -> float: return 0.0026, true)
	b.group()
	b.round_tube([s1 + Vector3.UP * 0.002, s1 - Vector3.UP * 0.003], od, 8, func(_t: float) -> float: return 0.0034, true)
	# the bit: two steps out to the side
	for e in [[0.006, 0.0, 0.009, 0.0065], [0.019, 0.0, 0.007, 0.0055]]:
		var bc: Vector3 = s1 + Vector3.UP * (float(e[0]) + 0.003) + tg * (float(e[2]) * 0.5 + 0.002)
		var hx := float(e[2]) * 0.5
		var hy := float(e[3]) * 0.5
		var hz := 0.0016
		var corners := []
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			corners.append(bc + tg * hx * float(q[0]) + Vector3.UP * hy * float(q[1]))
		var rings := []
		for zz: float in [-hz, hz]:
			var ring := []
			for p: Vector3 in corners:
				ring.append(p + od * zz)
			rings.append(ring)
		b.group()
		b.tube(rings, true)
	_cache["key"] = b.commit_rigid()
	return _cache["key"]


# ================================================================ her halo: a Fresnel lens with a sweeping beam

const LENS_R := 0.1
const LENS_H := 0.022           # a slim band: two prism rings either side of the bullseye belt, between thin rims
const LENS_TILT := 0.13         # (radians: her front a little lower than the back)
const LENS_CLEAR := 0.034       # the band's underside over the top of her hair (head-bone metres, before the tilt)
const BEAM_SPEED := 0.72        # radians a second: once round in about nine seconds
const BEAM_LEN := 0.42


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "LighthouseHalo"
	# (sized from the head's width a little under its top, so it clears the hair whatever head wears it)
	var top := -INF
	for p in hull:
		top = maxf(top, p.y)
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull:
		if absf(p.y - (top - 0.06)) < 0.01:
			rx = maxf(rx, absf(p.x))
		if p.y > top - 0.1:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.107
	var zc := (z0 + z1) * 0.5 if z1 > z0 else 0.0
	var k := clampf(rx / 0.107, 0.6, 2.5)
	var holder := Node3D.new()
	holder.name = "Lens"
	holder.position = Vector3(0, top + LENS_CLEAR + LENS_H * 0.5 * k, zc)
	holder.rotation.x = LENS_TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var pal := {}
	for key in ["brass", "brass_dark", "brass_hi", "glow"]:
		pal[key + "_col"] = Color(PALETTE[key])
	pal["speed"] = BEAM_SPEED
	var mi := MeshInstance3D.new()
	mi.name = "Glass"
	mi.mesh = _lens_mesh()
	mi.material_override = K.material("lk_lens", LENS_SHADER, pal)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	var beam := MeshInstance3D.new()
	beam.name = "Beam"
	beam.mesh = _beam_mesh()
	beam.material_override = K.material("lk_beam", BEAM_SHADER, {"glow_col": Color(PALETTE["glow"]), "speed": BEAM_SPEED})
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.custom_aabb = AABB(Vector3(-0.6, -0.12, -0.6), Vector3(1.2, 0.24, 1.2))
	holder.add_child(beam)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.84, 0.55)
	l.light_energy = 0.35
	l.omni_range = 1.2 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = Vector3(0, top + LENS_CLEAR, zc)
	n.add_child(l)
	return n


# The outer face of the glass, bottom to top ([r, y]): two prism rings stepping in below a bulging middle belt
# (the bullseye band), two above it, like a lighthouse lens's catadioptric rings.
static func _lens_profile() -> Array:
	var R := LENS_R
	var hh := LENS_H * 0.5 - 0.0015
	var belt := 0.0035
	var rh := (hh - belt) / 2.0
	var lower := []
	for k in 2:
		var ya := -hh + k * rh
		var yb := ya + rh
		lower.append([R - 0.003 + 0.001 * k, ya])
		lower.append([R + 0.0008 + 0.0009 * k, yb - 0.0005])
	var out := lower.duplicate()
	for k in 5:
		var y := lerpf(-belt, belt, float(k) / 4.0)
		out.append([R + 0.001 + 0.003 * cos(y / belt * PI * 0.5), y])
	var upper := []
	for i in range(lower.size() - 1, -1, -1):
		upper.append([lower[i][0], -float(lower[i][1])])
	return out + upper


static func _lens_mesh() -> ArrayMesh:
	if _cache.has("lens"):
		return _cache["lens"]
	var b := K.Bag.new()
	b.use(["head"])
	var segs := 44
	var up := Vector3.UP
	# the glass: each facet its own smoothing group (crisp ridges)
	b.paint(Color(1, 1, 1, 1), 1.0)
	var prof := _lens_profile()
	for i in prof.size() - 1:
		b.group()
		_lathe(b, Vector3.ZERO, up, Vector3.BACK, [prof[i], prof[i + 1]], segs)
	var hh := LENS_H * 0.5 - 0.0015
	var ri := LENS_R - 0.0075
	b.group()
	_lathe(b, Vector3.ZERO, up, Vector3.BACK, [[ri, hh], [ri, -hh]], segs)
	# (its top and bottom faces, inside the slim brass rims)
	b.group()
	_lathe(b, Vector3.ZERO, up, Vector3.BACK, [[LENS_R - 0.0045, hh], [ri, hh]], segs)
	b.group()
	_lathe(b, Vector3.ZERO, up, Vector3.BACK, [[ri, -hh], [LENS_R - 0.0045, -hh]], segs)
	# the brass frame: a thin rounded rim top and bottom, nothing else
	b.paint(Color(1, 1, 1, 1), 0.0)
	var H := LENS_H * 0.5
	for sgn: float in [-1.0, 1.0]:
		var y0 := sgn * (H - 0.0012)
		var t := 0.003
		var r0 := LENS_R - 0.0062
		var r1 := LENS_R + 0.0052
		var ring := [[r0, -t * 0.5], [r1 - 0.001, -t * 0.5], [r1, 0.0], [r1 - 0.001, t * 0.5], [r0, t * 0.5], [r0, -t * 0.5]]
		var pr := []
		for e in ring:
			pr.append([float(e[0]), y0 + float(e[1])])
		b.group()
		_lathe(b, Vector3.ZERO, up, Vector3.BACK, pr, segs)
	# the lamp inside: a glowing ring at the lens's focus
	b.paint(Color(1, 1, 1, 1), 2.0)
	_torus(b, Vector3.ZERO, up, ri - 0.009, 0.0026, 32, 5)
	_cache["lens"] = b.commit_rigid()
	return _cache["lens"]


# The beam: a soft wedge of light from the lens outward (along +Z; BEAM_SHADER turns it), a flat fan and an upright
# one crossed, so it reads from any side. UV = (across -1..1, along 0..1).
static func _beam_mesh() -> ArrayMesh:
	if _cache.has("beam"):
		return _cache["beam"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nl := 12
	var na := 8
	for plane in 2:
		var base := plane * (nl + 1) * (na + 1)
		for i in nl + 1:
			var l := float(i) / nl
			var d := LENS_R + 0.004 + l * BEAM_LEN
			var hw := 0.012 + l * 0.15
			for j in na + 1:
				var s := -1.0 + 2.0 * j / na
				st.set_uv(Vector2(s, l))
				st.set_normal(Vector3.UP if plane == 0 else Vector3.RIGHT)
				st.add_vertex(Vector3(s * hw, 0, d) if plane == 0 else Vector3(0, s * hw * 0.55, d))
		for i in nl:
			for j in na:
				var a := base + i * (na + 1) + j
				st.add_index(a)
				st.add_index(a + 1)
				st.add_index(a + na + 2)
				st.add_index(a)
				st.add_index(a + na + 2)
				st.add_index(a + na + 1)
	_cache["beam"] = st.commit()
	return _cache["beam"]


const LENS_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 brass_col; uniform vec3 brass_dark_col; uniform vec3 brass_hi_col; uniform vec3 glow_col;
uniform float speed;
varying vec3 rp;
varying float part;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	VERTEX.y += 0.004 * sin(TIME * 1.2) + 0.0015 * sin(TIME * 2.9);
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }

void fragment() {
	float ang = atan(rp.x, rp.z);
	float da = mod(ang - TIME * speed + 3.14159, 6.28318) - 3.14159;
	float flare = exp(-da * da / 0.07);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c;
	vec3 emit = vec3(0.0);
	float rough = 0.3;
	float spec = 0.5;
	float metal = 0.0;
	if (part < 0.5) {
		c = brass_col * (0.85 + 0.25 * h3(floor(rp * 900.0)));
		c = mix(c, brass_hi_col, 0.25 * pow(1.0 - ndv, 2.0));
		metal = 0.8;
		rough = 0.28;
		emit = glow_col * 0.05 * (1.0 + 1.0 * flare);
	} else if (part < 1.5) {
		// glass: warm and clear, each prism's edge catching the light, the inner glow showing through; brightest
		// where the beam leaves it
		float r = length(rp.xz);
		float tip = smoothstep(0.0993, 0.1025, r);
		float fres = pow(1.0 - ndv, 3.0);
		float inner = r < 0.094 ? 1.0 : 0.0;
		// each prism ring a band: dim amber in its valley, bright along its edge, the bullseye belt brightest
		float belt = 1.0 - smoothstep(0.0025, 0.0045, abs(rp.y));
		c = mix(vec3(0.6, 0.66, 0.6), vec3(1.0, 0.9, 0.66), max(tip, belt * 0.8));
		emit = glow_col * (0.06 + 0.2 * tip + 0.22 * belt + 0.08 * inner + 0.1 * fres) * (1.0 + 1.6 * flare);
		emit += vec3(1.0, 0.97, 0.9) * flare * flare * 0.18 * (0.4 + tip + belt);
		// prisms split the light: a faint rainbow fringe along each ridge, shifting as you move
		vec3 bow = 0.5 + 0.5 * cos(6.28318 * (ndv * 1.3 + rp.y * 35.0 + vec3(0.0, 0.33, 0.67)));
		c = mix(c, bow * c * 1.4, 0.35 * tip);
		emit += bow * glow_col * 0.06 * tip;
		rough = 0.05;
		spec = 0.95;
	} else {
		c = glow_col;
		emit = mix(glow_col, vec3(1.0, 0.98, 0.92), 0.4) * (1.5 + 0.6 * flare) * (0.92 + 0.08 * sin(TIME * 3.1));
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(emit, vec3(2.2));
}
"""


const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 glow_col;
uniform float speed;
uniform float strength = 0.55;
varying vec2 st;

void vertex() {
	st = UV;
	float b = TIME * speed;
	float c = cos(b);
	float s = sin(b);
	VERTEX = vec3(VERTEX.x * c + VERTEX.z * s, VERTEX.y + 0.004 * sin(TIME * 1.2) + 0.0015 * sin(TIME * 2.9), -VERTEX.x * s + VERTEX.z * c);
	NORMAL = vec3(NORMAL.x * c + NORMAL.z * s, NORMAL.y, -NORMAL.x * s + NORMAL.z * c);
}

void fragment() {
	float across = st.x;
	float along = st.y;
	float a = exp(-across * across * 3.2) * pow(clamp(1.0 - along, 0.0, 1.0), 1.8) * smoothstep(0.0, 0.08, along);
	a *= smoothstep(0.06, 0.55, abs(dot(NORMAL, VIEW)));
	vec3 c = mix(vec3(1.0, 0.97, 0.88), glow_col, smoothstep(0.0, 0.5, along));
	vec3 lit = pow(max(c, vec3(0.0)), vec3(2.2)) * a * strength;
	// (still light only added, the same in the game. Its alpha follows its brightness: at 1 the Wardrobe's card, which has no
	// background, came out with a black wedge round the beam. Added light counts its alpha twice there, hence the root)
	ALPHA = sqrt(clamp(max(lit.r, max(lit.g, lit.b)), 0.0001, 1.0));
	ALBEDO = lit / ALPHA;
}
"""


# ================================================================ her wings: a gull's, in span sections

# Three sections for the articulated wing system: "Arm" (from the shoulder: the tertials and the inner coverts), its
# child "Forearm" (pivot at the elbow: the secondaries and their coverts) and its child "Hand" (pivot at the wrist:
# the primaries, primary coverts, alula). Each section's feathers are its own "Feathers" mesh, so the hand can fold.
# Laid out in the wing's own plane (x out from her back, y up; z its depth, - above, + beneath), curled back toward
# the tip by _wing_warp:
#   the leading edge is one smooth curve (_edge: a Catmull-Rom through shoulder, elbow, wrist, hand) wrapped in a soft
#   rounded edge (_edge_tube) that the small marginal coverts grow from;
#   the coverts lie in rows behind it like roof tiles (marginal, lesser, median, greater; primary coverts over the
#   hand), each row a layer above the next, tips rounded and dropping onto the row below;
#   the flight feathers hang from just behind the bones: about twenty tapered secondaries and tertials along the arm
#   and forearm (white-tipped: the trailing edge), ten primaries fanned from the hand, separated at the tips;
#   every feather is a cupped vane (_vane: its outline is geometry, so its edge is smooth at any distance), the rachis
#   and barbs drawn in WING_SHADER.
# Herring-gull colours: soft grey above, paling to white toward the leading edge; the underwing white, the flight
# feathers a pale grey beneath; black wingtips with a crisp white "mirror" on the outer two primaries. The colour of
# each point is a smooth field over the wing (COLOR.g above, .b beneath), not per row, so it never bands.
const WING_ROOT := Vector3(0.085, 1.70, -0.135)
const WING_SCALE := 1.22
const G_ELBOW := Vector2(0.2, 0.3)
const G_WRIST := Vector2(0.44, 0.62)
const G_HAND := Vector2(0.66, 0.57)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("lk_wing", WING_SHADER, {"white_col": Color("#f4f5f2"), "grey_col": Color("#a9b4be"),
			"grey_dark_col": Color("#8e9aa6"), "black_col": Color("#16181c"), "under_col": Color("#d3d9df")})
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


# A joint of the wing (its plane's point) in the wing node's space.
static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0)) * WING_SCALE


static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


# The leading edge at t (0 the shoulder, 1/3 the elbow, 2/3 the wrist, 1 the hand's tip): one smooth curve.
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


# Across the wing at t: in its plane, square to the leading edge, toward the trailing edge.
static func _edge_dn(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


# The way a feather rooted at t points (angle in the wing's plane, 0 straight out, -PI/2 straight down): the
# secondaries hang down and a little in toward her, the primaries fan out from the wrist toward the tip.
static func _dir_a(t: float) -> float:
	if t < T_WRIST:
		return lerpf(-1.56, -1.34, t / T_WRIST)
	return lerpf(-1.36, -0.56, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


# The section a feather rooted at edge fraction t belongs to.
static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


# How deep the wing's layers are at t (thick over the arm, thinner over the hand).
static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


# A layer's own small step at t (each feather a hair deeper than the one before it toward the tip, so neighbours in
# a row never share a plane). `face` 1 above, -1 beneath.
static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


static var _edge_pts := PackedVector2Array()


# The colour fields at q: [paleness above (white toward the leading edge), greyness beneath (deeper in the wing)].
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


# One feather: a vane from `root` along `dir`, `len` long, `hw` its half width (the leading vane `outer` times that),
# rows at `us` along it, columns at `vs` across. shape: 0 a primary (tapering to a rounded point, emarginated when
# `em` > 0), 1 a secondary (blunt, rounded), 2 a covert (short, round). z: its depth; cup lifts its middle, drop
# lowers its tip (toward `face`'s underside), curve bends it back along its length. UV = (across -1..1, along 0..1),
# UV2 = (seed, length), COLOR = (pos, paleness above, greyness beneath, 1), part = kind.
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)      # (toward the wing's tip / leading edge: the narrow outer vane's side)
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
	# ---- primaries: ten, from the hand, fanned and separate at their tips, the outer ones longest
	for i in 10:
		var s := float(i) / 9.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.38, -0.56, pow(s, 0.95))
		var len := lerpf(0.5, 0.8, s) - 0.07 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.036, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.03, smoothstep(0.6, 1.0, s))
	# ---- secondaries and tertials: along the forearm and arm, hanging to a white trailing edge
	for i in 21:
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)       # from the wrist in toward her
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.5, 0.45, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)       # (the innermost ones hang straight, clear of her back)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.042, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	# ---- coverts, above (face 1) and beneath (face -1): rows of [kind of row, offset behind the edge, length, half
	# width, count, t from, t to, layer depth]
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
				continue        # (beneath: greater, lesser and marginal underwing coverts)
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
		# the alula: three small stiff feathers at the wrist, lying along the hand's leading edge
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


# The wing's leading edge: a soft rounded edge over the bones, one per section, from just in front of the edge line
# back over the marginal coverts' roots (above and beneath), slimmer toward the tip. COLOR.a: 1 its upper side.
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
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))       # (closing to a point at the very tip)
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


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 white_col; uniform vec3 grey_col; uniform vec3 grey_dark_col; uniform vec3 black_col; uniform vec3 under_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }

// a crisp, antialiased oval (1 inside)
float oval(vec2 p, vec2 c, vec2 r) {
	float d = length((p - c) / r);
	float fw = max(fwidth(d), 1e-4);
	return 1.0 - smoothstep(1.0 - fw, 1.0 + fw, d);
}

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float pos = vc.r;
	float pale = vc.g;
	float ugrey = vc.b;
	bool dorsal = FRONT_FACING;
	vec3 top = mix(grey_col, white_col, pale);
	vec3 col;
	float blk = 0.0;
	if (kind > 2.5) {
		// the leading edge: its upper side the pale lip of the upper wing, white beneath
		col = mix(mix(white_col, under_col, 0.15), top, vc.a);
		// tiny feathers over it: scallops in offset rows (faded out where they would shimmer)
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.94 + 0.07 * smoothstep(0.15, 0.5, sc), 0.98, scf);
	} else {
		if (kind < 0.5) {
			// primaries: grey (paler beneath), black toward the tip on the outer six, the black reaching further on the
			// leading vane; a white mirror on the outer two; the innermost tipped white like the secondaries
			float b6 = smoothstep(0.28, 0.95, pos);
			float start = mix(1.08, 0.42, b6) + 0.07 * smoothstep(-0.2, -0.9, v) * b6;
			blk = smoothstep(start - 0.05, start + 0.05, u) * step(0.02, b6);
			vec3 base = dorsal ? top : mix(under_col, grey_col, 0.35);
			vec3 bc = dorsal ? black_col : mix(black_col, grey_dark_col, 0.3);
			col = mix(base, bc, blk);
			col = mix(col, white_col, smoothstep(0.88, 0.96, u) * (1.0 - smoothstep(0.1, 0.3, pos)));
			float mir = pos > 0.95 ? oval(vec2(v, u), vec2(-0.12, 0.865), vec2(0.62, 0.055))
					: (pos > 0.84 ? oval(vec2(v, u), vec2(-0.15, 0.9), vec2(0.42, 0.032)) : 0.0);
			col = mix(col, white_col, mir);
			blk *= 1.0 - mir;
		} else if (kind < 1.5) {
			// secondaries and tertials: grey above, a pale grey beneath, both with a broad white trailing tip
			col = dorsal ? top : mix(under_col, grey_col, 0.25 * ugrey);
			col = mix(col, white_col, smoothstep(0.8, 0.93, u));
		} else {
			// coverts: grey paling toward the leading edge above; white beneath, greying a little deeper in
			col = dorsal ? top : mix(white_col, under_col, 0.6 * ugrey);
		}
		float av = abs(v);
		// barbs sweep out from the rachis toward the tip (fading out where they would shimmer)
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.97 + 0.045 * barbs;
		// the rachis: a fine line down the middle, tapering, gone before the tip
		float rw = mix(0.05, 0.012, u);
		float rl = (1.0 - smoothstep(rw, rw + 1.5 * fwidth(v), av)) * (1.0 - smoothstep(0.8, 0.97, u));
		col = mix(col, mix(col * 0.8 + 0.1, vec3(0.42), blk * 0.5), rl * 0.65);
		// soft shading: the covered root darker, the vane's edge a touch darker, each feather a hair different
		col *= 1.0 - 0.14 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.07 * smoothstep(0.7, 1.0, av);
		col *= 0.975 + 0.045 * h1(seed * 29.0);
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	BACKLIGHT = vec3(0.1, 0.105, 0.11) * (1.0 - blk);
}
"""


# ================================================================ the materials

static func material(skin_hex: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	return K.material("lightkeeper" + ("2" if two_sided else "") + ("n" if no_shadows else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "", ", shadows_disabled" if no_shadows else ""]) + SHADER.replace("$NECKLINE", F.neckline_code()), params)


# The hanging pieces (lantern, key): the same shader, hung from `pivot` by gravity and swinging (HANG).
static func _hang_mat(skin_hex: String, pivot: Vector3, out_dir: Vector3, phase: float, lamp_c: Vector3) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	params["skin_col"] = Color(skin_hex)
	params["pivot"] = pivot
	params["out_dir"] = out_dir
	params["phase"] = phase
	params["lamp_c"] = lamp_c
	return K.material("lightkeeper_hang", "shader_type spatial;\n#define HANG\nrender_mode diffuse_burley;\n" + SHADER.replace("$NECKLINE", F.neckline_code()), params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 sweater_col; uniform vec3 sweater_shade_col; uniform vec3 fleck_col;
uniform vec3 coat_col; uniform vec3 coat_dark_col; uniform vec3 coat_hi_col;
uniform vec3 navy_col; uniform vec3 cream_col; uniform vec3 cord_col; uniform vec3 red_col;
uniform vec3 brass_col; uniform vec3 brass_dark_col; uniform vec3 brass_hi_col;
uniform vec3 rope_col; uniform vec3 rope_dark_col;
uniform vec3 tights_col;
uniform vec3 boot_col; uniform vec3 boot_dark_col; uniform vec3 sole_col;
uniform vec3 star_col; uniform vec3 glow_col;
#ifdef HANG
uniform vec3 pivot; uniform vec3 out_dir; uniform float phase; uniform vec3 lamp_c;
#endif
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 u2;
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
	// hung from its pivot: it hangs the way the world's down is (the hips lean, run and turn under it; it never swings
	// in through her), and sways a little, fore and aft, and twists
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
#else
	// a sea breeze in the coat's hem
	if (part > 2.5 && part < 3.5 && rp.y < 1.0 && vcol.a > 0.9) {
		vec3 o = normalize(vec3(rp.x, 0.0, rp.z + 0.015));
		float k = smoothstep(1.0, 0.64, rp.y);
		float a = atan(rp.x, rp.z);
		VERTEX += o * k * 0.0045 * (sin(TIME * 1.7 + a * 3.0) + 0.5 * sin(TIME * 2.9 - a * 5.0));
	}
#endif
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// a bumped normal from a height (view-space derivatives)
vec3 bump_n(vec3 n, vec3 pos, float h) {
	vec3 dpx = dFdx(pos);
	vec3 dpy = dFdy(pos);
	float dhx = dFdx(h);
	float dhy = dFdy(h);
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
	return normalize(abs(det) * n - grad);
}

// an anchor in q (-1..1, y up): ring, stock, shank, curved arms with flukes
float anchor(vec2 q) {
	float w = 0.085;
	float ring = band(length(q - vec2(0.0, 0.66)) - 0.13, w * 0.7);
	float shank = inside(abs(q.x) - w) * inside(q.y - 0.53) * inside(-0.62 - q.y);
	float stock = inside(abs(q.y - 0.36) - w * 0.8) * inside(abs(q.x) - 0.34);
	float arc = band(length(q - vec2(0.0, -0.05)) - 0.55, w) * inside(q.y + 0.18);
	vec2 fq = vec2(abs(q.x), q.y) - vec2(0.5, -0.24);
	float fluke = inside(length(fq * vec2(1.0, 1.4)) - 0.13) * inside(-fq.x - 0.02 + fq.y * 0.3);
	return clamp(max(max(ring, shank), max(max(stock, arc), fluke)), 0.0, 1.0);
}

// one rope cable: x across it (-1..1), t along it (a crossing every unit)
float rope_cable(float x, float t) {
	float ca = 0.5 * cos(3.14159 * t);
	float ha = sqrt(max(0.0, 1.0 - pow(abs((x - ca) / 0.56), 2.0)));
	float hb = sqrt(max(0.0, 1.0 - pow(abs((x + ca) / 0.56), 2.0)));
	bool a_top = fract(t * 0.5) > 0.5;
	return max(a_top ? ha : hb, (a_top ? hb : ha) * 0.6);
}

// the sweater's carving at (x across her front from the middle, y up): moss stitch, a diamond lattice with bobbles
// down the middle, rope cables either side in purl ditches, small twists, more ropes further out
float sweater_h(float x, float y) {
	float ax = abs(x);
	float moss = 0.5 + 0.5 * sin(x * 1047.0) * sin(y * 1257.0);
	float h = 0.24 + 0.14 * moss;
	if (ax < 0.03) {
		vec2 q = vec2(x, y - 1.4) / 0.04;
		float r1 = abs(fract(q.y + q.x + 0.5) - 0.5);
		float r2 = abs(fract(q.y - q.x + 0.5) - 0.5);
		float lat = 1.0 - smoothstep(0.07, 0.17, min(r1, r2));
		float bob = 1.0 - smoothstep(0.06, 0.19, length(fract(vec2(q.y + q.x, q.y - q.x)) - 0.5));
		h = max(lat * 0.85, bob) * 0.85 + 0.12;
	}
	float cx = (ax - 0.054) / 0.0185;
	if (abs(cx) < 1.4) {
		h = abs(cx) < 1.0 ? max(rope_cable(cx, (y - 1.4) / 0.03), 0.06) : 0.04;
	}
	float tx = (ax - 0.088) / 0.0075;
	if (abs(tx) < 1.45) {
		float tw = 0.5 + 0.5 * sin((y / 0.011 + tx * 0.35) * 6.2832);
		h = abs(tx) < 1.0 ? (0.3 + 0.65 * tw) * sqrt(1.0 - tx * tx) : 0.04;
	}
	float ox = (ax - 0.121) / 0.0185;
	if (abs(ox) < 1.4) {
		h = abs(ox) < 1.0 ? max(rope_cable(ox, (y - 1.385) / 0.03), 0.06) : 0.04;
	}
	return h;
}

// knit stitches: little Vs in columns
float knitv(vec2 q, float sw, float sh) {
	vec2 s = q / vec2(sw, sh);
	float cx = fract(s.x) - 0.5;
	float r = fract(s.y - abs(cx) * 0.9);
	float k = sin(r * 3.14159) * (1.0 - 0.6 * smoothstep(0.36, 0.5, abs(cx)));
	return mix(k, 0.5, smoothstep(0.25, 0.7, fwidth(s.y)));
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.6;
	float spec = 0.4;
	float metal = 0.0;
	float coat = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float h = 0.0;
	float hk = 0.0;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (part < 0.5) {
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
		// (up her chest and neck the skin's fill eases to her face's, so face, neck and chest share one shade tone:
		// Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
		back = mix(skin_col * vec3(0.5, 0.2, 0.15) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		rough = 0.55;
	} else if (part < 1.5) {
		if (rp.y < 1.39) {
			// (under the skirt: the skirt's own stripes, so a gap at a stretched waist never shows a hole)
			float sv = sin((rp.y - 0.725 - 0.034) / 0.056 * 6.2832);
			float fw = fwidth((rp.y - 0.725) / 0.056) * 6.0;
			c = mix(cream_col, navy_col, smoothstep(-0.12 - fw, 0.12 + fw, sv));
			rough = 0.9;
		} else if (rp.y > 1.9 || (rp.z > 0.02 && neck_d(rp) < 0.0)) {
			// her skin above the sweater's V-neck
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
			back = mix(skin_col * vec3(0.5, 0.2, 0.15) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			rough = 0.55;
		} else if (rp.z > 0.02 && neck_d(rp) < 0.013) {
			// the V-neck's ribbed band, its ribs running in from the edge, mitred at the point
			float nd = neck_d(rp);
			float a = abs(rp.x) < 0.004 ? rp.y : rp.y + abs(rp.x) * 0.35;
			float rib = 0.5 + 0.5 * cos(a / 0.0062 * 6.2832);
			rib = mix(rib, 0.5, smoothstep(0.3, 0.8, fwidth(a / 0.0062)));
			float kv = knitv(vec2(nd, a), 0.0036, 0.005);
			h = rib * 0.8 + kv * 0.2;
			h *= smoothstep(0.0, 0.0025, nd);
			hk = 0.003;
			c = mix(sweater_shade_col, sweater_col, 0.35 + 0.65 * h);
			c *= 1.0 - 0.18 * band(nd - 0.013, 0.0012);
			c *= fold_ao(rp);
			rough = 0.95;
			spec = 0.2;
			back = sweater_col * 0.15;
		} else {
			// the fisherman's sweater
			float x = rp.x;
			float hc = sweater_h(x, rp.y);
			float kv = knitv(vec2(x, rp.y), 0.0072, 0.006);
			h = hc * 0.85 + kv * 0.15 * (1.0 - 0.5 * hc);
			hk = 0.0042;
			c = mix(sweater_shade_col, sweater_col, 0.3 + 0.7 * h);
			c = mix(c, fleck_col, step(0.985, h3(floor(rp * 700.0))) * 0.5);
			rough = 0.95;
			spec = 0.2;
			back = sweater_col * 0.15;
		}
	} else if (part < 2.5) {
		// ribbing: round the neck or round the arm
		float a = vcol.r > 0.5 ? atan(rp.y - 1.8213, rp.z) * 0.05 : atan(rp.x, rp.z) * 0.085;
		float rib = 0.5 + 0.5 * cos(a / 0.0072 * 6.2832);
		rib = mix(rib, 0.5, smoothstep(0.3, 0.8, fwidth(a / 0.0072)));
		float kv = knitv(vec2(a, rp.y), 0.0036, 0.005);
		h = rib * 0.8 + kv * 0.2;
		hk = 0.003;
		c = mix(sweater_shade_col, sweater_col, 0.35 + 0.65 * h);
		rough = 0.95;
		spec = 0.2;
	} else if (part < 3.5) {
		if (FRONT_FACING || vcol.a < 0.4) {
			// sunflower oilskin: waxy, a fine crinkle, topstitched along its edges and hem
			float cr = n3(rp * 75.0) * 0.6 + n3(rp * 210.0) * 0.4;
			h = cr;
			hk = 0.0006;
			c = coat_col * (0.92 + 0.09 * cr);
			c = mix(c, coat_dark_col, smoothstep(0.6, 0.9, n3(rp * vec3(30.0, 6.0, 30.0))) * 0.06);
			float st = 0.0;
			float dash = step(0.45, fract(rp.y * 170.0 + rp.x * 40.0));
			if (vcol.a > 0.9) {
				st = max(st, band(u2.x - 0.008, 0.0009) * step(0.5, fract(rp.y * 150.0)));
				st = max(st, band(u2.y - 0.011, 0.0009) * step(0.5, fract(atan(rp.x, rp.z) * 28.0)));
				st = max(st, band(u2.x - 0.012, 0.0006) * 0.0);
				// the back yoke's seam
				st = max(st, band(rp.y - 1.735 - 0.01 * rp.x * rp.x * 40.0, 0.001) * step(rp.z, -0.03) * 0.9);
				st = max(st, band(rp.y - 1.728 - 0.01 * rp.x * rp.x * 40.0, 0.0007) * step(rp.z, -0.03) * step(0.5, fract(rp.x * 150.0)));
			} else if (vcol.a > 0.45) {
				// a pocket or a flap: stitched round its edges (UV 0..1)
				vec2 e = min(UV, 1.0 - UV);
				float d = min(e.x * 0.085, e.y * (vcol.a > 0.55 ? 0.035 : 0.14));
				st = band(d - 0.004, 0.0008) * step(0.5, fract((UV.x + UV.y) * 40.0));
			}
			c = mix(c, coat_dark_col * 0.85, st * 0.85);
			// the edges darken a little where the cloth turns
			rough = 0.38;
			spec = 0.55;
			coat = 0.55;
		} else {
			// the lining: navy with a cream windowpane check and a fine red line
			vec2 q = vec2(atan(rp.x, rp.z) * 0.18, rp.y);
			float chk = max(band(fract(q.x / 0.032) - 0.5, 0.035), band(fract(q.y / 0.032) - 0.5, 0.035));
			c = mix(navy_col, cream_col, chk * 0.7);
			c = mix(c, red_col, band(fract(q.x / 0.032), 0.02) * 0.7);
			rough = 0.75;
			spec = 0.3;
		}
	} else if (part < 4.5) {
		// navy corduroy: wales, a velvety sheen at grazing angles
		float w = vcol.a > 0.75 ? u2.x : atan(rp.y - 1.8213, rp.z) * 0.045;
		float wale = 0.5 + 0.5 * cos(w / 0.0045 * 6.2832);
		wale = mix(wale, 0.5, smoothstep(0.3, 0.9, fwidth(w / 0.0045)));
		h = wale;
		hk = 0.0016;
		c = cord_col * (0.72 + 0.42 * wale);
		c += cord_col * 0.6 * pow(1.0 - ndv, 3.0);
		rough = 0.85;
		spec = 0.25;
	} else if (part < 5.5) {
		c = brass_col * (0.86 + 0.24 * n3(rp * 140.0));
		c = mix(c, brass_hi_col, 0.2 * pow(1.0 - ndv, 2.0));
		metal = 0.8;
		rough = 0.27;
		if (vcol.a < 0.6) {
			// a button: an anchor stamped in its face, a rim
			float an = anchor(UV * 1.5);
			h = an;
			hk = 0.0012;
			c = mix(c * 0.72, brass_hi_col * 0.95, an * 0.55);
			c *= 1.0 - 0.3 * band(length(UV) - 0.86, 0.05);
		}
	} else if (part < 6.5) {
		// rope: strands twisting round it, fibres along them
		float L = max(vcol.a, 0.03);
		float along = UV.y * L;
		float tw = UV.x * 3.0 + along / 0.03;
		float strand = sin(fract(tw) * 3.14159);
		float fib = 0.5 + 0.5 * sin(tw * 6.2832 * 7.0 + UV.x * 50.0);
		h = strand * 0.8 + fib * 0.2;
		hk = 0.004;
		c = mix(rope_dark_col, rope_col, 0.3 + 0.7 * strand) * (0.92 + 0.12 * fib);
		rough = 0.9;
		spec = 0.2;
	} else if (part < 7.5) {
		// the skirt: navy and cream stripes, a cream hem band with navy ric-rac
		float yy = rp.y - 0.725;
		float sv = sin((yy - 0.034) / 0.056 * 6.2832);
		float fw = fwidth(yy / 0.056) * 6.0;
		float nv = smoothstep(-0.12 - fw, 0.12 + fw, sv);
		c = mix(cream_col, navy_col, nv);
		float arc = atan(rp.x, rp.z + 0.015) * 0.3;
		if (yy < 0.03) {
			c = cream_col;
			float zz = abs(fract(arc / 0.016) - 0.5) * 2.0;
			c = mix(c, navy_col, band(yy - 0.014 - 0.007 * (zz * 2.0 - 1.0), 0.0022));
			c = mix(c, navy_col, band(yy - 0.028, 0.0012));
		}
		float tw = 0.5 + 0.5 * sin((arc + yy) * 1500.0);
		h = tw;
		hk = 0.0004;
		c *= 0.95 + 0.07 * tw;
		if (!FRONT_FACING) { c *= 0.6; }
		rough = 0.88;
		spec = 0.25;
	} else if (part < 8.5) {
		float a = atan(rp.x - sign(rp.x) * 0.145, rp.z) * 0.06;
		float rib = 0.5 + 0.5 * cos(a / 0.0035 * 6.2832);
		rib = mix(rib, 0.5, smoothstep(0.3, 0.8, fwidth(a / 0.0035)));
		c = tights_col * (0.88 + 0.16 * rib);
		c += tights_col * 0.3 * pow(1.0 - ndv, 3.0);
		rough = 0.8;
		spec = 0.3;
	} else if (part < 9.5) {
		if (vcol.a > 0.4 && vcol.a < 0.6) {
			// the turned-down cuff: cream lining with little navy anchors, red where it folds over
			float a = atan(rp.x - sign(rp.x) * 0.145, rp.z + 0.06);
			vec2 q = vec2(a * 0.072, rp.y);
			vec2 g = q / vec2(0.026, 0.026);
			float row = floor(g.y);
			vec2 f = fract(vec2(g.x + 0.5 * mod(row, 2.0), g.y)) * 2.0 - 1.0;
			c = cream_col;
			c = mix(c, navy_col, anchor(f * 1.25) * 0.9);
			c = mix(c, boot_col, smoothstep(0.528, 0.533, rp.y));
			rough = 0.6;
			spec = 0.3;
		} else if (vcol.a < 0.4) {
			c = boot_dark_col;
			rough = 0.5;
		} else {
			// red rubber, glossy; a dark sole with tread and a cream line above it
			c = boot_col * (0.95 + 0.07 * n3(rp * 60.0));
			c = mix(c, boot_dark_col, smoothstep(0.17, 0.11, rp.y) * smoothstep(0.03, 0.08, rp.y) * 0.1 * (0.5 + 0.5 * sin(rp.y * 300.0)));
			if (rp.y < 0.0235) {
				c = sole_col;
				float tread = band(fract(rp.z * 55.0) - 0.5, 0.12) * step(rp.y, 0.017);
				c *= 1.0 - 0.45 * tread;
				h = tread;
				hk = 0.001;
				rough = 0.8;
			} else if (rp.y < 0.0285) {
				c = cream_col;
				rough = 0.5;
			} else {
				rough = 0.22;
				spec = 0.6;
				coat = 0.7;
			}
		}
	} else if (part < 10.5) {
		// sea glass: frosted, lit from within a little
		c = vcol.rgb;
		c = mix(c, vec3(1.0), 0.25 * pow(1.0 - ndv, 2.0));
		c *= 0.95 + 0.1 * n3(rp * 900.0);
		back = vcol.rgb * 0.6;
		emit = vcol.rgb * 0.05;
		rough = 0.45;
		spec = 0.55;
	} else if (part < 11.5) {
		// the starfish: coral orange, rows of pale little knobs
		float tub = step(0.62, h3(floor(rp * 1300.0)));
		c = mix(star_col * 0.85, vec3(1.0, 0.86, 0.66), tub * 0.55);
		h = tub;
		hk = 0.0006;
		rough = 0.7;
		spec = 0.3;
	} else if (part < 12.5) {
		float kv = knitv(rp.xy, 0.0024, 0.002);
		c = vcol.rgb * (0.86 + 0.16 * kv);
		rough = 0.95;
		spec = 0.15;
	} else if (part < 13.5) {
		// the compass: a cream dial, a ring of ticks, a navy and cream rose, the needle wavering round north
		vec2 q = UV;
		float r = length(q);
		c = cream_col;
		float a = atan(q.x, q.y);
		c = mix(c, navy_col, band(r - 0.9, 0.03));
		c = mix(c, navy_col * 1.2, band(fract(a / 6.28318 * 32.0 + 0.5) - 0.5, 0.08) * step(0.74, r) * step(r, 0.86) * 0.8);
		float pts = pow(abs(cos(a * 2.0)), 6.0);
		float pts2 = pow(abs(cos(a * 2.0 + 1.5708)), 6.0);
		float rose = inside(r - (0.12 + 0.55 * pts)) + inside(r - (0.1 + 0.3 * pts2)) * 0.6;
		float half_side = step(0.0, sin(a * 4.0));
		c = mix(c, mix(navy_col, vec3(0.75, 0.78, 0.86), half_side), clamp(rose, 0.0, 1.0) * 0.75);
		c = mix(c, red_col, inside(length(q - vec2(0.0, 0.8)) - 0.07));
		float na = 0.3 * sin(TIME * 0.8) + 0.1 * sin(TIME * 2.3 + 1.0);
		vec2 nq = vec2(q.x * cos(na) - q.y * sin(na), q.x * sin(na) + q.y * cos(na));
		float needle = inside(abs(nq.x) - 0.11 * (1.0 - abs(nq.y) / 0.64)) * step(abs(nq.y), 0.64);
		c = mix(c, nq.y > 0.0 ? red_col : navy_col, needle);
		c = mix(c, brass_col, inside(r - 0.07));
		rough = 0.06;
		spec = 0.9;
	} else {
		// the lantern's glass, its flame glowing through it
#ifdef HANG
		vec3 q = rp - lamp_c;
#else
		vec3 q = vec3(0.0);
#endif
		float fl = 0.8 + 0.2 * sin(TIME * 11.0 + 2.0 * sin(TIME * 5.3)) * sin(TIME * 7.7 + 1.0);
		float core = exp(-pow(abs((q.y + 0.004) / 0.013), 2.0)) * pow(ndv, 2.0);
		c = vec3(0.95, 0.85, 0.62);
		emit = glow_col * (0.4 + 1.8 * core * fl) + vec3(1.0, 0.96, 0.85) * core * core * fl * 0.6;
		rough = 0.05;
		spec = 0.9;
	}
	if (hk > 0.0) {
		NORMAL = bump_n(NORMAL, VERTEX, h * hk);
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.25;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(max(back, vec3(0.0)), vec3(2.2));
	RIM = 0.12;
	RIM_TINT = 0.5;
}
"""
