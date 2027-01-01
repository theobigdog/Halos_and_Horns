# The Sugarwing Seraph (angel; Dec 13): a pastry-chef angel, half of the bakery pair (her demon is
# brimstone_saucier.gd). Dec 15: reworked as a friendly, stylized nod to the tester the skin is for (a bakery chef),
# from the picture Ted's wife sent: a game character carrying her recognisable traits, never a portrait, nothing taken
# from a film, game or brand. On the shared women's figure (tall_figure.gd, F), so her head, upper and lower mix with
# every other woman's:
#   - her head (sugarwing_head.gd): a round, cheerful face with a big open smile, light brown hair drawn back into a
#     bun with loose locks round her face, bold rainbow cat-eye glasses, little white heart earrings;
#   - a pink double-breasted chef's jacket (Dec 16, Ted: "a pink top instead"; it was red): a black stand collar with a small gold winged-whisk emblem each side, the
#     left front lapped over the right with its edge standing proud, two rows of four dark buttons, gold piping down
#     the front over the bust, black bands at the cuffs, a hem round her hips, a patch pocket on her left sleeve;
#   - white cotton gloves;
#   - a long black bistro apron tied at her waist (the strings round her, a bow at the front, its tails hanging), past
#     her knees, two patch pockets low on its front: a chef's knife and a whisk stand up out of her right one;
#   - baker's-check trousers (Dec 17, Ted: darker: dusty blue with a navy check; were cream and sky blue), white
#     kitchen clogs on cork-brown soles;
#   - her crown ("toque_halo", crown()): a tall pleated white chef's toque (Dec 17: 54 pleat lines drawn on its folds),
#     its puffed top crowned by a halo that floats just above it (the hat itself is the halo's stand): since Dec 17
#     (Ted: "a halo with a ring of croissants ... or frosted") a ring of eight little glazed croissants threaded on a
#     thin gold ring, iced pink between them; fitted to any head by its hull;
#   - wings: the Summer angel's feather kit (season_summer.gd's meshes) in soft white, iced (Dec 16, Ted: "icing and
#     sprinkles"): pink icing poured over the coverts, dripping down over the flight feathers' roots, with rainbow
#     sprinkles on it, on both faces since Dec 17 (all in WING_SHADER).
# The apron is the lower's and hangs on the coat panels (GK.panel_rule: the hips, easing onto the thighs toward its
# hem), so it swings with her stride; everything else lies on the body with F.rule().
# brimstone_saucier.gd borrows the small geometry helpers here (lathe, ring, clog, apron_slab, bow, towel, fit).
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/sugarwing_head.gd")
const SW = preload("res://scripts/tall/season_summer.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")

const NAME := "SugarwingSeraph"
const LABEL := "Sugarwing Seraph"
const ROLE := "angel"
const CROWN := "toque_halo"
const CROWN_LABEL := "Sugarwing's Toque"

# Colours as seen (the shader turns them linear once). Her skin is her head's.
const PALETTE := {
	"skin": "#efc6a6",
	"jacket": "#ec74a6", "jacket_shade": "#a8446f",   # (Dec 16, Ted: a pink top; was red #c8232c / #7c1219)
	"gold": "#e4b24c", "gold_dark": "#8e621c",
	"black": "#1d1b1f", "button": "#221c1e", "glove": "#f6f5f1", "toque": "#fbf9f4",
	"apron": "#26252a", "apron_shade": "#100f12", "thread": "#4a4850", "string": "#222126",
	# (the trousers, Dec 17, Ted: "darker pants", told apart from the black apron; were cream #f6f3ec / sky #6f9ccf)
	"trouser": "#7d8fae", "check": "#26324c", "clog": "#f8f6f2", "sole": "#a87a4e",
	"handle": "#1b1819", "steel": "#c9ced5",
}

const P_SKIN := 0.0
const P_JACKET := 1.0      # the torso and sleeves (the trousers painted on the torso below HEM_Y, gloves past the cuffs)
const P_TRIM := 2.0        # COLOR.a: 1 the collar, 0.8 the lapped front's edge, 0.5 a cuff, 0.7 the sleeve's pocket
const P_GOLD := 3.0        # COLOR.a: 1 gold, 0.5 the dark buttons
const P_APRON := 4.0       # COLOR.a: 1 the apron, 0.5 its pockets (UV: across, down)
const P_STRING := 5.0      # the apron strings and bow
const P_TROUSER := 6.0     # UV.x round the leg
const P_CLOG := 7.0        # COLOR.a: 1 the upper, 0.5 the sole
const P_TOOL := 11.0       # the tools in her apron pocket: COLOR.a 1 the knife's handle, 0.5 steel
const P_GLOVE := 12.0      # her white gloves

const HEM_Y := 1.095       # the jacket's hem
const CUFF_X := 0.905      # the cuffs' inner edge (out from her middle); gloved wrist from CUFF_X + CUFF_W
const CUFF_W := 0.045
const PANEL_X := 0.074     # the lapped left front's edge (x, her left)
const BTN_X := 0.046       # the buttons' columns (both sides)
const BTN_YS := [1.79, 1.68, 1.56, 1.445]
const BELT_Y := 1.372      # the apron strings round her waist
const APRON_HEM := 0.5     # (Dec 15: long, past her knees; was 0.6)
const POCKET_Y := [0.905, 0.75]    # the apron pockets' top and bottom
const POCKET_TH := [0.3, 0.8]      # and their reach round her (from her front, each side)
const APRON_TH := 1.62     # the apron's reach round her from the front (radians each way)
const TROUSER_HEM := 0.165
const TROUSERS := {"hem": TROUSER_HEM, "ease_top": 0.005, "ease_knee": 0.016, "hang": 0.071, "taper": 0.92, "stack": 0.0042,
		"knee": 0.0024, "drop": 0.014, "fold_h": 0.17}

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var panels: bool = GK.KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin: the apron's panels)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Sugarwing_Body", _body_mesh(), material(skin))
			K.put(sk, "Sugarwing_Trim", _trim_mesh(), material(skin))
			K.put(sk, "Sugarwing_Shell", _shell_mesh(), material(skin, true))
		"lower":
			K.put(sk, "Sugarwing_Legs", _legs_mesh(), material(skin))
			GK.put_paneled(sk, "Sugarwing_Apron", _apron_mesh(), material(skin, true), panels)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ small geometry helpers (brimstone_saucier.gd uses them too)

# A surface of revolution round `ax` through c: prof rows [radius, height along ax].
static func lathe(b, c: Vector3, ax: Vector3, prof: Array, segs: int) -> void:
	var a := ax.normalized()
	var u := a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := a.cross(u)
	var rows := []
	for e in prof:
		var row := []
		for j in segs:
			var t := TAU * j / segs
			row.append(c + a * float(e[1]) + (u * cos(t) + v * sin(t)) * float(e[0]))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - c
		var o := f - a * f.dot(a)
		return o if o.length() > 1e-5 else a * signf(f.dot(a) + 1e-6), true)


# The croissants round the halo (part 2: UV.x along one, 0 .. 1 horn to horn; UV.y round its section, 0 on top):
# each a crescent lying along the ring, fat in the middle and rolled (CROISSANT_ROLLS fat rolls, grooves between),
# narrowing to its horns, which curl in toward the ring's middle and down a little; a little flattened, as baked.
static func _croissants(b, c: Vector3, nrm: Vector3) -> void:
	var a := nrm.normalized()
	var u := a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := a.cross(u)
	var seg := 40
	var sides := 16
	for k in CROISSANTS:
		var a0 := TAU * (k + 0.5) / CROISSANTS
		var half := PI * CROISSANT_SPAN / CROISSANTS
		var rows := []
		var uvs := []
		var cen := []
		for i in seg + 1:
			var t := float(i) / seg
			var th := a0 + lerpf(-half, half, t)
			var e := absf(t - 0.5) * 2.0                      # 0 its middle, 1 a horn
			var rad := HALO_R - 0.022 * pow(e, 2.2)           # (the horns curl in)
			var q := c + (u * cos(th) + v * sin(th)) * rad - a * 0.006 * pow(e, 2.0)
			var d := (u * cos(th) + v * sin(th))
			# its thickness: full through the middle, the rolls, tapering to rounded horns
			var roll := 0.5 + 0.5 * cos(TAU * (t - 0.5) * CROISSANT_ROLLS)
			var r := CROISSANT_R * (0.28 + 0.72 * pow(maxf(1.0 - e * e, 0.0), 0.7)) * (0.86 + 0.14 * roll)
			if i == 0 or i == seg:
				r = 0.0012
			cen.append(q)
			var row := []
			var urow := []
			for j in sides + 1:
				var s := TAU * float(j % sides) / sides
				# (flattened underneath, as it sat on the tray)
				var up := sin(s)
				var hgt := r * (0.95 if up > 0.0 else 0.62)
				row.append(q + d * cos(s) * r + a * up * hgt)
				urow.append(Vector2(t, float(j) / sides))
			rows.append(row)
			uvs.append(urow)
		b.group()
		b.paint(Color(1, 1, 1, 1), 2.0)
		var base: int = b.v.size()
		var w := sides + 1
		for i in seg + 1:
			for j in w:
				b.add(rows[i][j], uvs[i][j])
		for i in seg:
			for j in sides:
				var i0 := base + i * w + j
				var i1 := base + i * w + j + 1
				var i2 := base + (i + 1) * w + j + 1
				var i3 := base + (i + 1) * w + j
				var o: Vector3 = (b.v[i0] + b.v[i2]) * 0.5 - ((cen[i] as Vector3) + (cen[i + 1] as Vector3)) * 0.5
				if o.length() < 1e-5:
					o = (cen[i + 1] as Vector3) - (cen[i] as Vector3) if i == 0 else (cen[i] as Vector3) - (cen[i - 1] as Vector3)
				b.tri(i0, i1, i2, o)
				b.tri(i0, i2, i3, o)


# A ring (a torus) round c facing `nrm`.
static func ring(b, c: Vector3, nrm: Vector3, R: float, r: float, n := 32, m := 8) -> void:
	var a := nrm.normalized()
	var u := a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := a.cross(u)
	var rows := []
	for i in n:
		var t := TAU * i / n
		var q := c + (u * cos(t) + v * sin(t)) * R
		var d := (q - c).normalized()
		var row := []
		for j in m:
			var s := TAU * j / m
			row.append(q + d * cos(s) * r + a * sin(s) * r)
		rows.append(row)
	rows.append(rows[0])
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - c
		var fp := f - a * f.dot(a)
		return p - (c + fp.normalized() * R), true)


# A kitchen clog round a foot at x (fig: tall_figure.gd or tall_figure_m.gd): a deep rounded upper over the foot, an
# open heel, on a thick flat sole. Paint part `p` (COLOR.a 1 the upper, 0.5 the sole).
static func clog(b, fig, side: float, p: float, k := 1.0) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), p)
	fig.foot(b, side, 0.012 * k)
	# the sole: a rounded slab under it, heel to toe
	var x: float = fig.HIP_X * side
	var z0 := -0.122 * k
	var z1 := 0.222 * k
	var rows := []
	var n := 14
	for i in n + 1:
		var t := float(i) / n
		var z := lerpf(z0, z1, t)
		var w := (0.046 + 0.012 * sin(PI * clampf(t * 1.2, 0.0, 1.0)) - 0.03 * pow(smoothstep(0.82, 1.0, t), 1.6)) * k
		w *= lerpf(0.75, 1.0, sqrt(smoothstep(0.0, 0.12, t)))
		var top := 0.034 * k - 0.006 * smoothstep(0.55, 1.0, t)
		var row := []
		for j in 16:
			var an := TAU * j / 16.0
			var cx := cos(an)
			var sy := sin(an)
			var yy := (top * 0.5 + sy * top * 0.55)
			yy = clampf(yy, 0.0, top)
			row.append(Vector3(x + cx * w, yy, z))
		rows.append(row)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), p)
	b.tube(rows, true)


# ================================================================ the body: jacket (torso, sleeves), hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1, 1), P_JACKET)
	# (Dec 14) the jacket's body hangs as its own shell from under her bust (_shell_mesh): the figure is drawn only where
	# it shows (above the shell's top; her hips and seat in the trousers under its hem)
	F.torso(b, 48, 1.0, 0.0, SHELL_TOP - 0.03, F.TOP_Y)
	b.group()
	F.torso(b, 40, 1.0, 0.0, F.CROTCH_Y, HEM_Y + 0.06)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_JACKET)
		# (the arm under the sleeve's shell is left out: only its root and the wrist out of the cuff are drawn)
		F.arm_tube(b, side, F.ARM_X0, F.ARM_JOIN + 0.03, 0.0, 22, false)
		F.arm_tube(b, side, CUFF_X - 0.03, 0.985, 0.0, 22, false)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GLOVE)
		F.hand(b, side)
	_cache["body"] = F.true_normals(b, b.commit())
	return _cache["body"]


# ================================================================ (Dec 14) the jacket's shell and sleeves

const SHELL_TOP := 1.55       # the hanging jacket from just under her bust to HEM_Y


# How far the jacket stands off her at (y, th): lying on her under the bust, bloused a little over the apron strings and
# drawn in under them (gathered there), then easing out over her hips to the hem; held inside the apron where the
# apron covers it, and inside the strings at the waist.
static func _shell_d(y: float, th: float) -> float:
	var thw := wrapf(th, -PI, PI)
	var d := 0.0015
	if y >= BELT_Y:
		d += 0.0058 * smoothstep(SHELL_TOP, BELT_Y + 0.05, y)
		d = lerpf(d, 0.0034, smoothstep(BELT_Y + 0.035, BELT_Y + 0.004, y))
	else:
		d = lerpf(0.0034, 0.0118, smoothstep(BELT_Y - 0.004, HEM_Y + 0.02, y))
	# gathers either side of the strings
	var near := absf(y - BELT_Y)
	d += 0.0022 * GK.g(near, 0.045) * smoothstep(0.006, 0.018, near) * (0.5 + 0.5 * sin(thw * 26.0 + 0.7 * sin(thw * 5.0)))
	# under the apron: inside its own ease there
	if y < BELT_Y:
		var ease := lerpf(0.0065, 0.012, smoothstep(BELT_Y - 0.004, F.HIP_Y, y))
		var w := smoothstep(APRON_TH + 0.3, APRON_TH + 0.06, absf(thw))
		d = lerpf(d, minf(d, ease - 0.0032), w)
	return d


static func _sleeve_d(x: float, phi: float) -> float:
	var t := smoothstep(F.ARM_JOIN, 0.46, x)
	var gather := smoothstep(CUFF_X - 0.1, CUFF_X, x)
	var d := 0.0015 + 0.0088 * t * (1.0 - 0.62 * gather)
	return d + GK.sleeve_folds(F, x, phi, CUFF_X, 1.0) * t * (1.0 - smoothstep(CUFF_X - 0.035, CUFF_X - 0.005, x))


# A point on the jacket's front at (y, x), `lift` off it (on the shell below SHELL_TOP): for the lapped edge and buttons.
static func _on_jacket(y: float, x: float, lift: float) -> Vector3:
	var d := lift
	if y < SHELL_TOP:
		d += _shell_d(y, PI * 0.5 - F.front_a(y, x))
	return F.torso_front(y, x, d, 1.0)


static func _shell_mesh() -> ArrayMesh:
	if _cache.has("shell"):
		return _cache["shell"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1, 0.95), P_JACKET)
	b.group()
	GK.shell(b, F, SHELL_TOP, HEM_Y, 48, _shell_d, 22, 0.016)
	for side: float in [-1.0, 1.0]:
		b.paint(Color(1, 1, 1, 0.6), P_JACKET)
		b.group()
		GK.sleeve(b, F, side, F.ARM_JOIN, CUFF_X + 0.004, 18, _sleeve_d)
	_sleeve_pocket(b, 1.0)
	_cache["shell"] = b.commit()
	return _cache["shell"]


# A patch pocket on her left sleeve's upper arm (the outside when her arm hangs).
static func _sleeve_pocket(b, side: float) -> void:
	b.paint(Color(1, 1, 1, 0.7), P_TRIM)
	var rows := []
	for i in 7:
		var u := float(i) / 6.0
		var x := lerpf(0.39, 0.49, u)
		var row := []
		for j in 9:
			var v := float(j) / 8.0
			var phi := lerpf(-0.42, 0.38, v)
			var lift := (0.0068 * (1.0 - 0.6 * u)) * sqrt(maxf(1.0 - pow(absf(2.0 * v - 1.0), 6.0), 0.0)) * sqrt(maxf(1.0 - pow(u, 8.0), 0.0)) + 0.0007
			row.append(F.arm_point(side, x, phi, _sleeve_d(x, phi) + lift))
		rows.append(row)
	b.group()
	var c := F.arm_center(side, 0.44)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0.0, p.y - c.y, p.z - c.z), false)


# ================================================================ the jacket's trim: collar, lapped front, buttons, cuffs, hem

static func _trim_mesh() -> ArrayMesh:
	if _cache.has("trim"):
		return _cache["trim"]
	var b := K.Bag.new()
	b.use(F.rule())
	_collar(b)
	_panel_edge(b)
	_buttons(b)
	for side: float in [-1.0, 1.0]:
		_cuff(b, side)
	# (the hem is the shell's own now, turned in: _shell_mesh)
	_cache["trim"] = b.commit()
	return _cache["trim"]


# The neck's ellipse at y (the head's neck or the torso's sheath over it), `d` out, `a` round (0 her left, PI/2 front).
static func neck_at(y: float, d: float, a: float) -> Vector3:
	var r := F.neck_skin_r(y) + d
	return Vector3(cos(a) * r, y, F.neck_zc(y) + sin(a) * r * 1.05)


# The stand collar: a black band round the foot of her neck, its front edges meeting under her chin, a small gold
# emblem painted each side (the shader).
static func _collar(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TRIM)
	var rows := []
	var segs := 56
	for e in [[1.872, 0.0015], [1.876, 0.006], [1.895, 0.0068], [1.915, 0.0068], [1.93, 0.0062], [1.936, 0.0052],
			[1.937, 0.0026], [1.934, 0.0004]]:
		var row := []
		for k in segs:
			row.append(neck_at(float(e[0]), float(e[1]), TAU * k / segs))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - F.neck_zc(p.y)), true)


# The lapped left front's edge: a strip standing a little proud down her front at PANEL_X, rounded over.
static func _panel_edge(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 0.8), P_TRIM)
	var rows := []
	var n := 40
	for i in n + 1:
		var y := lerpf(1.872, BELT_Y + 0.006, float(i) / n)    # (Dec 15: stops under the apron strings: it stood out through the apron)
		# (up top it curves round toward her neck, where the collar takes over)
		var x := PANEL_X - 0.03 * smoothstep(1.8, 1.875, y)
		var row := []
		for j in 7:
			var v := -1.0 + 2.0 * j / 6.0
			var lift := 0.0026 * sqrt(maxf(1.0 - pow(absf(v), 4.0), 0.0)) + 0.0009
			row.append(_on_jacket(y, x + v * 0.006, lift))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.2), false)


# Two rows of four dark buttons: little glossy domes with a rim.
static func _buttons(b) -> void:
	for y: float in BTN_YS:
		for s: float in [-1.0, 1.0]:
			var x := BTN_X * s
			var a := F.front_a(y, x)
			var nrm := F.torso_normal(y, a, 1.0)
			var c := _on_jacket(y, x, 0.0005)
			b.group()
			b.paint(Color(1, 1, 1, 0.5), P_GOLD)
			lathe(b, c, nrm, [[0.0, -0.001], [0.0085, -0.001], [0.0092, 0.0012], [0.0085, 0.0028], [0.006, 0.0042], [0.0, 0.0048]], 14)


# A black band round each cuff.
static func _cuff(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_TRIM)
	var rings := []
	var n := 24
	for e in [[CUFF_X - 0.002, 0.001], [CUFF_X + 0.002, 0.0065], [CUFF_X + 0.02, 0.0072], [CUFF_X + CUFF_W - 0.004, 0.0068],
			[CUFF_X + CUFF_W, 0.0045], [CUFF_X + CUFF_W + 0.001, 0.0008]]:
		var r := []
		for j in n:
			r.append(F.arm_point(side, float(e[0]), TAU * j / n, float(e[1])))
		rings.append(r)
	b.tube(rings, false)


# The jacket's hem: a soft band round her hips.
static func _hem(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 0.3), P_TRIM)
	var rows := []
	var segs := 72
	for e in [[0.012, 0.001], [0.009, 0.0045], [-0.004, 0.0052], [-0.009, 0.0044], [-0.011, 0.001]]:
		var row := []
		for k in segs:
			row.append(F.torso_th(HEM_Y + float(e[0]), TAU * k / segs, float(e[1]), 1.0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true)


# ================================================================ the legs: check trousers, clogs

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_TROUSER)
		# (Dec 14) baggy baker's trousers: falling straight from the knee, breaking over the clogs in stacked folds
		# (lower behind), ripples behind the knee (garment_kit.gd); they were leggings
		GK.trouser_leg(b, F, side, F.LEG_TOP, TROUSERS.merged({"phase": 0.4 if side > 0.0 else 1.9}), 18)
		# (Dec 16, Ted: "missing ankles!!") the bare ankle between the hem and the clog: the leg itself, from inside the
		# trousers down into the clog (they stopped at TROUSER_HEM and the clog's foot at ~0.09: nothing between)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		F.leg_tube(b, side, TROUSER_HEM + 0.05, F.LEG_BOT, 0.0, 16, false)
		clog(b, F, side, P_CLOG)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ the apron, its strings and bow, the piping bag

# Where the apron hangs at height y, `th` round from her front toward her left, `d` off it: on her waist and hips
# above HIP_Y, then straight down from the hips' widest, easing a little out toward the hem.
static func apron_pt(fig, y: float, th: float, d: float, top: float, hem: float) -> Vector3:
	var ease := lerpf(0.0065, 0.012, smoothstep(top, fig.HIP_Y, y))
	# (Dec 14) soft folds hanging from the strings, growing toward the hem (only ever outward: what is under it stays under)
	var fold := 0.0062 * pow(smoothstep(top, hem, y), 0.85) * (0.5 + 0.5 * sin(th * 6.2 + 0.9 * sin(th * 2.5) + 0.5))
	if y >= fig.HIP_Y:
		var p: Vector3 = fig.torso_th(y, th, ease + d + fold, 1.0)
		return p
	var q: Vector3 = fig.torso_th(fig.HIP_Y, th, ease + d, 1.0)
	var o := Vector3(q.x, 0.0, q.z + 0.01).normalized()
	# (out a little toward the hem, the front most: it falls over her thighs, clear of their swing)
	var k := smoothstep(fig.HIP_Y, hem, y)
	var front := maxf(cos(th), 0.0)
	return Vector3(q.x, y, q.z) + o * (0.018 * k + 0.004 + fold) + Vector3(0.0, 0.0, 0.028 * k * front * front)


# The apron's cloth as a thin slab (outer face, inner face a cloth's thickness in, pinched shut along its hem), from
# `top` to `hem`, `th1` each way round from the front. UV: x across (0..1 from her right to her left), y the height.
# off(y, th): further off her (optional; Brimstone's stands clear of his thighs).
static func apron_slab(b, fig, top: float, hem: float, th1: float, cols := 44, rows_n := 20, thick := 0.003,
		off: Callable = Callable()) -> void:
	var rows := []
	var uv2s := []
	for i in rows_n + 1:
		var t := float(i) / rows_n
		var y := lerpf(top, hem, t)
		var outer := []
		var inner := []
		for j in cols + 1:
			var th := lerpf(-th1, th1, float(j) / cols)
			var p := apron_pt(fig, y, th, float(off.call(y, th)) if off.is_valid() else 0.0, top, hem)
			var o := Vector3(p.x, 0.0, p.z).normalized()
			outer.append(p)
			inner.append(p - o * thick)
		inner.reverse()
		rows.append(outer + inner)
		uv2s.append(Vector2(y, 0.0))
	# (its hem: the two faces meet)
	var last: Array = rows[rows.size() - 1]
	var hemrow := []
	var nn := last.size()
	for j in nn:
		hemrow.append(((last[j] as Vector3) + (last[nn - 1 - j] as Vector3)) * 0.5 + Vector3(0, -0.002, 0))
	rows.append(hemrow)
	uv2s.append(Vector2(hem, 0.0))
	b.tube(rows, false, uv2s)


static func _apron_mesh() -> ArrayMesh:
	if _cache.has("apron"):
		return _cache["apron"]
	var b := K.Bag.new()
	b.use(GK.panel_rule(F.rule(), 1.22, 1.0, 0.75))   # (Dec 14: on the coat panels: a lifted knee carries it, not through it)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_APRON)
	apron_slab(b, F, BELT_Y - 0.004, APRON_HEM, APRON_TH, 36, 18)
	# the strings: a band right round her waist over the apron's top
	b.use(F.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_STRING)
	var rows := []
	var segs := 72
	for e in [[0.011, 0.007], [0.009, 0.0105], [-0.009, 0.0105], [-0.011, 0.007]]:
		var row := []
		for k in segs:
			row.append(F.torso_th(BELT_Y + float(e[0]), TAU * k / segs, float(e[1]), 1.0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true)
	# (Dec 15) the bow at the front, a little to her left, its tails long
	bow(b, F, BELT_Y, 0.12, 1.2, APRON_HEM)
	b.use(GK.panel_rule(F.rule(), 1.22, 1.0, 0.75))   # (the pockets and tools go with the apron they're on)
	for s: float in [-1.0, 1.0]:
		_apron_pocket(b, s)
	_knife(b, -0.69)
	_whisk(b, -0.47)
	_cache["apron"] = b.commit()
	return _cache["apron"]


# A point on the apron's front at height y, `th` round, `d` off it (the apron's own top and hem).
static func _on_apron(y: float, th: float, d: float) -> Vector3:
	return apron_pt(F, y, th, d, BELT_Y - 0.004, APRON_HEM)


# How far a pocket's cloth stands off the apron at (u across 0..1 from her middle out, v down 0..1): sewn flat at its
# sides and bottom, its open top standing a little off, fuller where the tools are in it (her right).
static func _pocket_lift(s: float, u: float, v: float) -> float:
	var edge := sqrt(maxf(1.0 - pow(absf(2.0 * u - 1.0), 6.0), 0.0)) * sqrt(maxf(1.0 - pow(v, 6.0), 0.0))
	var full := 0.0024 + (0.0085 if s < 0.0 else 0.0) * (1.0 - v * 0.6)
	return 0.0011 + full * edge


# A patch pocket low on the apron's front, side s (her left +1): one sheet sewn on round its sides and bottom.
static func _apron_pocket(b, s: float) -> void:
	b.paint(Color(1, 1, 1, 0.5), P_APRON)
	var rows := []
	var uvs := []
	var nu := 12
	var nv := 10
	for i in nv + 1:
		var v := float(i) / nv
		var y := lerpf(POCKET_Y[0], POCKET_Y[1], v)
		var row := []
		var uvr := []
		for j in nu + 1:
			var u := float(j) / nu
			var th: float = lerpf(POCKET_TH[0], POCKET_TH[1], u) * s
			row.append(_on_apron(y, th, _pocket_lift(s, u, v)))
			uvr.append(Vector2(u, v))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.02), false, uvs)


# A chef's knife in her right pocket, its black handle standing up out of it (three steel rivets, a steel bolster where
# it goes in), tipped a little out.
static func _knife(b, th: float) -> void:
	var base := _on_apron(POCKET_Y[0] - 0.035, th, 0.0035)
	var o := Vector3(base.x, 0.0, base.z).normalized()
	var up := (Vector3.UP + Vector3(base.x, 0.0, 0.0).normalized() * 0.16 + o * 0.05).normalized()
	var across := up.cross(o).normalized()
	b.paint(Color(1, 1, 1, 0.5), P_TOOL)
	b.group()
	# (the bolster)
	lathe(b, base, up, [[0.0, 0.0], [0.0062, 0.0], [0.0066, 0.006], [0.0058, 0.012], [0.0, 0.0125]], 10)
	b.paint(Color(1, 1, 1, 1), P_TOOL)
	b.group()
	# (the handle: flattened front to back, its broad faces out, swelling a little toward its end, rounded off)
	var rows := []
	var prof := [[0.011, 0.0055], [0.03, 0.0058], [0.06, 0.0064], [0.078, 0.0066], [0.088, 0.006], [0.094, 0.0042], [0.097, 0.0]]
	for e: Array in prof:
		var row := []
		for j in 12:
			var an := TAU * j / 12.0
			var r: float = e[1]
			row.append(base + up * float(e[0]) + o * cos(an) * r * 0.62 + across * sin(an) * r * 1.25)
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - base
		return f - up * f.dot(up), true)
	# (the rivets, through its broad faces)
	b.paint(Color(1, 1, 1, 0.5), P_TOOL)
	for h: float in [0.028, 0.052, 0.076]:
		b.group()
		var rc := base + up * h + o * 0.0035
		lathe(b, rc, o, [[0.0, -0.0004], [0.0017, -0.0004], [0.0017, 0.0004], [0.0, 0.0009]], 8)


# A balloon whisk in her right pocket: its steel handle down in the pocket, the wire loops standing up out of it.
static func _whisk(b, th: float) -> void:
	var base := _on_apron(POCKET_Y[0] - 0.05, th, 0.0045)
	var o := Vector3(base.x, 0.0, base.z).normalized()
	var up := (Vector3.UP - Vector3(base.x, 0.0, 0.0).normalized() * 0.1 + o * 0.06).normalized()
	var across := up.cross(o).normalized()
	b.paint(Color(1, 1, 1, 0.5), P_TOOL)
	b.group()
	lathe(b, base, up, [[0.0, 0.0], [0.0046, 0.0], [0.005, 0.03], [0.0056, 0.05], [0.0048, 0.056], [0.0, 0.058]], 10)
	# the loops: four wires, each up one side and down the other, crossing at the top
	var top := base + up * 0.056
	var hb := 0.088
	var rb := 0.0195
	for k in 4:
		var an := PI * k / 4.0
		var dir := o * cos(an) + across * sin(an)
		var pts := []
		for i in 25:
			var t := float(i) / 24.0
			var a := TAU * t
			var h := hb * (1.0 - cos(a)) * 0.5
			var w := rb * sin(a) * (0.35 + 0.65 * pow(h / hb, 0.7))
			pts.append(top + up * h + dir * w)
		b.group()
		b.round_tube(pts, up, 4, func(_t: float) -> float: return 0.00075, false)


# A folded kitchen towel hanging over the apron strings at `th` (fig's body, strings at height y): rounded over the
# strings at its top, hanging down past the hip in a soft fold, its corners a little apart. Two-faced, closed (COLOR.a 1;
# UV.y 0 its top .. 1 its end, for stripes). Brimstone_saucier.gd hangs one too.
static func towel(b, fig, y: float, th: float, hem: float, part: float, k := 1.0) -> void:
	b.paint(Color(1, 1, 1, 1), part)
	var rows := []
	var n := 9
	var m := 14
	var half := 0.27 * k
	for i in m + 1:
		var t := float(i) / m
		var yy := y + 0.016 * k - t * 0.24 * k
		var outer := []
		var inner := []
		for j in n + 1:
			var u := float(j) / n * 2.0 - 1.0
			# (it widens a little toward its end, and bellies out in a soft fold down its middle)
			var w := half * (0.92 + 0.08 * t)
			var dd := 0.0105 + 0.004 * (1.0 - absf(u)) * smoothstep(0.1, 0.6, t) + 0.004 * smoothstep(0.08, 0.0, t)
			# (its top rolled over the strings)
			var p: Vector3 = fig.torso_th(maxf(yy, y), th + u * w, 0.0105 + 0.0045, 1.0) if yy > y else apron_pt(fig, yy, th + u * w, dd, y - 0.004, hem)
			if yy > y:
				p.y = yy
			var o := Vector3(p.x, 0.0, p.z).normalized()
			outer.append(p)
			inner.append(p - o * 0.0045 * k)
		inner.reverse()
		rows.append(outer + inner)
	# (its fold at the top and its end: the two faces meet)
	for e: Array in [[rows.size() - 1, -0.0015], [0, 0.0025]]:
		var src: Array = rows[int(e[0])]
		var cap := []
		var nn := src.size()
		for j in nn:
			cap.append(((src[j] as Vector3) + (src[nn - 1 - j] as Vector3)) * 0.5 + Vector3(0, float(e[1]), 0))
		if int(e[0]) == 0:
			rows.insert(0, cap)
		else:
			rows.append(cap)
	b.group()
	b.tube(rows, false)


# The bow at `th` round the body (two soft loops and two tails hanging down the apron), on fig's body at height y.
static func bow(b, fig, y: float, th: float, k: float, hem: float) -> void:
	var c: Vector3 = fig.torso_th(y, th, 0.019, 1.0)
	var o := Vector3(c.x, 0.0, c.z).normalized()
	var across := Vector3.UP.cross(o).normalized()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_STRING)
	# the knot
	lathe(b, c - o * 0.006, o, [[0.0, 0.0], [0.011 * k, 0.0], [0.0125 * k, 0.005], [0.011 * k, 0.01], [0.0, 0.012]], 12)
	# the loops: flattened rings either side of the knot, tipped a little down
	for s: float in [-1.0, 1.0]:
		var lc := c + across * s * 0.024 * k + Vector3(0, 0.004, 0)
		var pts := []
		for i in 25:
			var t := TAU * i / 24.0
			pts.append(lc + across * s * (cos(t) * 0.02 * k) + Vector3(0, sin(t) * 0.011 * k - 0.004 * s * cos(t), 0) + o * (0.002 * sin(t)))
		b.group()
		b.sweep(pts, o, 8, func(_i: int, j: int) -> Vector2:
			var an := TAU * j / 8.0
			return Vector2(cos(an) * 0.0045 * k, sin(an) * 0.0016 * k), false)
	# the tails: down over the apron, flaring a touch, their ends cut on a slant
	for s: float in [-1.0, 1.0]:
		var pts := []
		for i in 13:
			var t := float(i) / 12.0
			var yy := y - 0.01 - t * 0.13 * k
			pts.append(apron_pt(fig, yy, th + s * (0.06 + 0.09 * t), 0.006 + 0.002 * sin(t * PI), y, hem))
		b.group()
		var cnt := pts.size()
		b.sweep(pts, o, 8, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var an := TAU * j / 8.0
			return Vector2(cos(an) * lerpf(0.0055, 0.0075, t) * k, sin(an) * 0.0014 * k), true)


# ================================================================ her crown: the toque and its halo

const TOQUE_TILT := 0.1          # leaning back (radians)
const TOQUE_BAND := 0.056        # the band's height
const TOQUE_H := 0.255           # the column's height to the puff's top
const PLEATS := 18               # the column's soft folds (its shape)
const PLEAT_LINES := 54          # (Dec 17, the owner-only note: "50-60 pleats") shadow lines drawn on them, three a fold
const HALO_UP := 0.045           # the halo's gap above the puff
const HALO_R := 0.118
const HALO_TUBE := 0.0072        # the gold ring the croissants are threaded on (was 0.0085, the halo itself)
const HALO_TILT := Vector3(0.0, 0.0, 0.08)
# (Dec 17, Ted: "a halo with a ring of croissants") the croissants on it: how many, each one's share of the ring, its
# thickness at the middle, its rolls
const CROISSANTS := 8
const CROISSANT_SPAN := 0.8
const CROISSANT_R := 0.0205
const CROISSANT_ROLLS := 5.0

# The hat's frame (model space): [the band's foot (on her forehead), up, front, her left].
static func toque_frame() -> Array:
	var up := Vector3(0.0, cos(TOQUE_TILT), -sin(TOQUE_TILT))
	var fr := (Vector3.BACK - up * up.z).normalized()
	var lf := up.cross(fr).normalized()
	return [H.HEAD_C + Vector3(0.0, 0.074, -0.006), up, fr, lf]


# The band's radius by angle (0 her front, toward her left): just outside her hair there, smoothed round.
static func _band_r() -> PackedFloat32Array:
	if _cache.has("band_r"):
		return _cache["band_r"]
	var hf := toque_frame()
	var o: Vector3 = hf[0]
	var up: Vector3 = hf[1]
	var raw := PackedFloat32Array()
	raw.resize(64)
	var pts := PackedVector3Array()
	for m in [H._skin_mesh(), H._hair_mesh(), H._bun_mesh()]:
		pts.append_array((m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	for p in pts:
		var f := p - o
		var h := f.dot(up)
		if h < -0.012 or h > 0.07:
			continue
		var fp := f - up * h
		var a := atan2(fp.dot(hf[3]), fp.dot(hf[2]))
		var bin := int(roundf(fposmod(a, TAU) / TAU * 64.0)) % 64
		raw[bin] = maxf(raw[bin], fp.length())
	var out := PackedFloat32Array()
	out.resize(64)
	for k in 64:
		var s := 0.0
		for m in range(-4, 5):
			s += maxf(raw[(k + m + 64) % 64], 0.09)
		out[k] = s / 9.0 + 0.007
	_cache["band_r"] = out
	return out


static func _r0(a: float) -> float:
	var t := _band_r()
	var f := fposmod(a / TAU, 1.0) * 64.0
	var i := int(f) % 64
	return lerpf(t[i], t[(i + 1) % 64], f - floorf(f))


# The toque's radius at h up its axis (a share of the band's): the band, the pleated column flaring a little, the puff
# billowing out over it and rounding over to the top.
static func _toque_k(h: float) -> float:
	return K.curve([[0.0, 1.0], [TOQUE_BAND, 1.01], [0.1, 1.06], [0.16, 1.12], [0.19, 1.2], [0.215, 1.27], [0.235, 1.26],
			[0.248, 1.13], [0.254, 0.85], [TOQUE_H, 0.0]], h)


static func toque_point(a: float, h: float, d := 0.0) -> Vector3:
	var hf := toque_frame()
	var dir: Vector3 = (hf[2] as Vector3) * cos(a) + (hf[3] as Vector3) * sin(a)
	var r := _r0(a) * _toque_k(h)
	# the pleats: soft folds round the column, fading into the band below and the puff above
	var pl := smoothstep(TOQUE_BAND + 0.004, TOQUE_BAND + 0.03, h) * (1.0 - smoothstep(0.2, 0.235, h))
	r *= 1.0 + 0.032 * pl * cos(a * PLEATS)
	# the puff's own soft lumps where the pleats gather into it
	var pf := smoothstep(0.19, 0.22, h) * (1.0 - smoothstep(0.245, TOQUE_H, h))
	r *= 1.0 + 0.025 * pf * cos(a * PLEATS * 0.5 + 0.7)
	return (hf[0] as Vector3) + (hf[1] as Vector3) * h + dir * (r + d)


static func toque_mesh() -> ArrayMesh:
	if _cache.has("toque"):
		return _cache["toque"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var n := PLEATS * 4
	var hs := [-0.006, 0.0, 0.008, 0.02, 0.034, 0.046, TOQUE_BAND, TOQUE_BAND + 0.012, 0.085, 0.11, 0.135, 0.16, 0.18,
			0.195, 0.207, 0.218, 0.228, 0.236, 0.243, 0.248, 0.252, 0.2545, TOQUE_H - 0.0004, TOQUE_H]
	var rows := []
	var uvs := []
	for h: float in hs:
		var row := []
		var uvr := []
		# (the band's foot tucked in a touch under the hair line)
		var dd := -0.004 if h < 0.0 else 0.0
		# (Dec 17) one column more than round: the last closes onto a copy of the first at UV.x 1, so the pleat lines
		# (drawn by UV.x) don't all squeeze into the one strip where it wrapped back to 0
		for k in n + 1:
			row.append(toque_point(TAU * (k % n) / n, h, dd))
			uvr.append(Vector2(float(k) / n, h))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color(1, 1, 1, 1), 0.0)
	var hf := toque_frame()
	var axis_o: Vector3 = hf[0]
	var axis_u: Vector3 = hf[1]
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - axis_o
		var r := f - axis_u * f.dot(axis_u)
		return r + axis_u * 0.2 * smoothstep(0.2, 0.25, f.dot(axis_u)), false, uvs)
	# the inside of the band (seen from below)
	var inner := []
	for h: float in [-0.006, 0.03]:
		var row := []
		for k in n:
			row.append(toque_point(TAU * k / n, h, -0.004 if h < 0.0 else -0.006))
		inner.append(row)
	b.group()
	b.grid(inner, func(p: Vector3) -> Vector3:
		var f := p - axis_o
		return -(f - axis_u * f.dot(axis_u)), true)
	# the halo: a gold ring floating just above the puff, the faintest tilt
	b.group()
	b.paint(Color(1, 1, 1, 1), 1.0)
	var hc: Vector3 = axis_o + axis_u * (TOQUE_H + HALO_UP)
	var an := (axis_u + HALO_TILT).normalized()
	ring(b, hc, an, HALO_R, HALO_TUBE, 56, 10)
	_croissants(b, hc, an)
	var m := b.commit_rigid()
	# (in head-bone space: the crown hangs on the head bone)
	var to_bone := K.space("head")
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		v[i] = to_bone * v[i]
		nn[i] = (to_bone.basis * nn[i]).normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_cache["toque"] = out
	return out


# Fitted to any head the hull describes (scaled to its width, its top set on that head's top), as the shako is.
static func fit(mi: Node3D, own: PackedVector3Array, hull_pts: PackedVector3Array) -> void:
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := clampf(hs / hs0, 0.6, 2.2) if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "ToqueHalo"
	var mi := MeshInstance3D.new()
	mi.name = "Toque"
	mi.mesh = toque_mesh()
	var hf := toque_frame()
	mi.material_override = K.material("sugarwing_toque", TOQUE_SHADER.replace("$LINES", "%.1f" % PLEAT_LINES).replace("$ROLLS", "%.1f" % CROISSANT_ROLLS), {
			"cloth_col": Color(PALETTE["toque"]).linear_to_srgb(), "gold_col": Color(PALETTE["gold"]).linear_to_srgb(),
			"icing_col": Color(WING_PALETTE["icing"]).linear_to_srgb(), "icing_hi_col": Color(WING_PALETTE["icing_hi"]).linear_to_srgb(),
			"halo_c": (hf[0] as Vector3) + (hf[1] as Vector3) * (TOQUE_H + HALO_UP),
			"halo_n": ((hf[1] as Vector3) + HALO_TILT).normalized(), "halo_r": Vector2(HALO_R, HALO_TUBE)})
	fit(mi, H.hull(), hull_pts)
	n.add_child(mi)
	return n


const TOQUE_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 cloth_col;
uniform vec3 gold_col;
uniform vec3 icing_col;
uniform vec3 icing_hi_col;
uniform vec3 halo_c;      // the halo's centre, its axis and [ring radius, tube radius] (model space, as rp)
uniform vec3 halo_n;
uniform vec2 halo_r;
varying vec3 rp;
varying float part;
void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
}
float h1(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float lin(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
// sprinkles on the halo's icing: one or none per cell of p (model units), a little rod each, its own turn and colour
vec4 sprinkles(vec2 p) {
	float cell = 0.0075;
	vec2 g = floor(p / cell);
	vec2 f = p / cell - g;
	float r = h1(g.x * 7.13 + g.y * 31.7 + 5.3);
	if (r > 0.6) { return vec4(0.0); }
	vec2 c = vec2(0.3 + 0.4 * h1(r * 91.0 + 1.7), 0.3 + 0.4 * h1(r * 53.0 + 4.1));
	float an = 6.2832 * h1(r * 23.0 + 9.2);
	vec2 d = (f - c) * cell;
	vec2 q = vec2(dot(d, vec2(cos(an), sin(an))), dot(d, vec2(-sin(an), cos(an))));
	q.x = max(abs(q.x) - 0.0019, 0.0);
	float dist = length(q) - 0.0008;
	float aa = max(fwidth(dist), 1e-5);
	float k = 1.0 - smoothstep(-aa, aa, dist);
	float ci = floor(h1(r * 71.0 + 0.6) * 6.0);
	vec3 col = ci < 0.5 ? vec3(0.91, 0.29, 0.36) : ci < 1.5 ? vec3(0.96, 0.6, 0.24) : ci < 2.5 ? vec3(0.97, 0.85, 0.29)
			: ci < 3.5 ? vec3(0.36, 0.77, 0.43) : ci < 4.5 ? vec3(0.31, 0.56, 0.88) : vec3(0.64, 0.42, 0.84);
	return vec4(col, k);
}
void fragment() {
	vec3 c;
	float rough;
	float spec;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	if (part < 0.5) {
		// crisp white cotton: a faint weave, the folds' hollows a little cool; a gold stitched line round the band's top
		float h = UV.y;
		c = cloth_col * (0.96 + 0.05 * n3(rp * 600.0));
		c = mix(c, c * vec3(0.9, 0.92, 0.97), 0.25 * (1.0 - smoothstep(0.0, 0.03, h)));
		float st = lin(h - 0.05, 0.0016);
		float dash = step(0.35, fract(UV.x * 220.0));
		dash = mix(dash, 0.65, smoothstep(0.3, 1.0, fwidth(UV.x * 220.0)));
		c = mix(c, gold_col, st * dash * 0.9);
		// (Dec 17, the owner-only note: "add some vertical shadow lines to give the illusion of pleats ... 50-60") the
		// pleats: $LINES knife pleats round the column, each lit from its fold across to the next (a soft ramp), a shadow
		// line in each fold with a bright lip beside it; three to each of the column's own soft folds, one in every
		// fold's hollow. From just over the band up into the puff, where they gather and fade.
		float pl = smoothstep(0.058, 0.07, h) * (1.0 - smoothstep(0.2, 0.243, h));
		float x = UV.x * $LINES;
		float sd = fract(x) - 0.5;                 // across a pleat, its fold (the line) at 0
		float w = fwidth(x);
		float near = 1.0 - smoothstep(0.3, 0.75, w);    // (under ~2 px a pleat: an even, slightly darker grey instead)
		float shadow = exp(-pow(abs(sd / 0.11), 2.0));
		float lip = exp(-pow(abs((sd - 0.16) / 0.07), 2.0));
		float ramp = fract(x + 0.5);
		float k = 1.0 - pl * near * (0.34 * shadow + 0.07 * (1.0 - ramp)) - pl * (1.0 - near) * 0.09;
		c = c * k + vec3(0.05) * pl * near * lip;
		rough = 0.78;
		spec = 0.25;
	} else if (part > 1.5) {
		// (Dec 17, Ted: "a halo with a ring of croissants") a croissant: golden crust browning toward its top and the
		// crowns of its rolls, paler in the grooves between them, flaky, an egg-wash glaze catching the light
		float t = UV.x;
		float roll = 0.5 + 0.5 * cos(6.2831853 * (t - 0.5) * $ROLLS);
		float top = 0.5 + 0.5 * cos(6.2831853 * UV.y);    // 1 on top, 0 underneath
		vec3 pale = vec3(0.95, 0.76, 0.42);
		vec3 gold = vec3(0.86, 0.56, 0.2);
		vec3 brown = vec3(0.6, 0.32, 0.1);
		c = mix(pale, gold, smoothstep(0.1, 0.6, top));
		c = mix(c, brown, smoothstep(0.55, 1.0, top) * (0.35 + 0.65 * roll) * 0.75);
		c = mix(c, pale * 1.05, (1.0 - roll) * 0.5 * smoothstep(0.2, 0.7, top));
		// (the flakes: thin layers along it)
		float fl = n3(vec3(t * 90.0, UV.y * 28.0, 0.0) + rp * 300.0);
		c *= 0.9 + 0.18 * fl;
		// (the horns, thinner, bake darker)
		c = mix(c, brown * 0.9, smoothstep(0.72, 0.98, abs(t - 0.5) * 2.0) * 0.5);
		rough = 0.42;
		spec = 0.45;
	} else {
		// (Dec 17, Ted: "a halo with ... or it can be frosted") the halo: polished gold, iced over the top like her wings,
		// the icing dripping down its sides in rounded drips, rainbow sprinkles on it
		c = gold_col;
		rough = 0.22;
		spec = 0.6;
		metal = 0.65;
		emit = pow(gold_col, vec3(2.2)) * 0.3;
		vec3 f = rp - halo_c;
		float hy = dot(f, halo_n);
		vec3 fp = f - halo_n * hy;
		vec3 ex = normalize(cross(halo_n, vec3(1.0, 0.0, 0.0)));
		vec3 ey = cross(halo_n, ex);
		float th = atan(dot(fp, ey), dot(fp, ex));          // round the ring
		float s = hy / halo_r.y;                            // up its tube: 1 on top, -1 underneath
		float ox = (length(fp) - halo_r.x) / halo_r.y;      // out from the ring's line: 1 its outer edge
		// the icing's edge: round the outside low, the inside higher, with drips (a narrow neck, a round bead)
		float cells = 22.0;
		float xi = th / 6.2832 * cells;
		float id = floor(xi);
		float fx = fract(xi);
		float l = h1(id * 3.7 + 1.3);
		l = l < 0.6 ? 0.4 + 0.6 * l / 0.6 : 0.0;
		float drip = l * sqrt(max(sin(3.14159 * fx) * 1.25 - 0.25, 0.0));
		float edge = mix(0.15, -0.25, smoothstep(-1.0, 1.0, ox)) - 0.7 * drip * smoothstep(-0.3, 0.6, ox);
		float dd = s - edge;
		float aa = max(fwidth(s), 1e-4);
		float ice = smoothstep(-aa, aa, dd);
		// a thin shadow on the gold just under the icing's edge, for definition
		c *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.18, -dd)) * (1.0 - ice);
		if (ice > 0.0) {
			vec3 ic = mix(icing_col, icing_hi_col, 0.6 * (1.0 - smoothstep(0.0, 0.16, dd)));   // its thick rounded rim
			ic *= 0.97 + 0.05 * h1(floor(th * 60.0) + floor(s * 6.0) * 13.0);
			vec4 sp = sprinkles(vec2(th * halo_r.x, (s + ox * 0.6) * halo_r.y));
			float nr = 1.0 - smoothstep(0.0016, 0.0028, max(fwidth(th * halo_r.x), fwidth(s * halo_r.y)));
			ic = mix(ic, sp.rgb, sp.a * nr * smoothstep(0.05, 0.2, dd));
			c = mix(c, ic, ice);
			rough = mix(rough, 0.38, ice);
			spec = mix(spec, 0.42, ice);
			metal = mix(metal, 0.0, ice);
			emit = mix(emit, vec3(0.0), ice);
		}
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emit;
}
"""


# ================================================================ wings: the Summer angel's feathers, soft white

const WING_ROOT := Vector3(0.085, 1.7, -0.14)    # (the women's: friskers.gd's, choir_cherub.gd's)
# (Dec 15: white, as in the picture; were cream warming to gold. The keys keep their old names: "honey" is now the soft
# warm grey of the shading toward the tips, "gold" and "tip" the flight feathers' ends)
const WING_PALETTE := {"cream": "#fdfcf9", "honey": "#e6e2dc", "gold": "#d9d5cf", "tip": "#c9c4bd", "under": "#ffffff",
		"icing": "#f48fbb", "icing_hi": "#fde2ee"}    # (Dec 16) the icing, and its thick rim (Dec 17: deeper, was #f7a6c7)


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var pal := {}
	for k in WING_PALETTE:
		pal[k + "_col"] = Color(WING_PALETTE[k]).linear_to_srgb()
	var mat := K.material("sugarwing_wing", WING_SHADER, pal)
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var meshes: Array = SW._wing_meshes(side)
		var joints := [Vector3.ZERO, SW._wj(SW.G_ELBOW, side), SW._wj(SW.G_WRIST, side)]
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


# (season_summer.gd's feather meshes: UV.x across the vane -1..1, UV.y along it 0 root .. 1 tip, UV2 (seed, length),
# CUSTOM0.w the kind: 0 primaries, 1 secondaries, 2 coverts, 3 the leading edge; COLOR.g pale, COLOR.b how deep.)
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 cream_col; uniform vec3 honey_col; uniform vec3 gold_col; uniform vec3 tip_col; uniform vec3 under_col;
uniform vec3 icing_col; uniform vec3 icing_hi_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;
const float COVERT_LEN = 0.3;    // (Dec 16) feathers shorter than this (m) are coverts (and the leading edge)

void vertex() {
	sl = UV2;
	vc = COLOR;
}

float h1(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }

// (Dec 16, Ted: "icing and sprinkles") Where the icing poured over a feather stops: rounded drips across the vane (three
// lobes, each its own length from the feather's seed), u below it iced. base: the icing's edge between drips; amp: how
// far the longest drip runs on; some: the share of lobes that drip at all.
float drip_edge(float v, float seed, float base, float amp, float some) {
	float x = (v + 1.0) * 1.5;
	float i = floor(x);
	float f = fract(x);
	float l = h1(seed * 17.0 + i * 3.1);
	l = l < some ? 0.35 + 0.65 * l / some : 0.0;
	// a drip: a narrow neck widening into a round bead at its end
	float w = sin(3.14159 * f);
	return base + amp * l * sqrt(max(w * 1.25 - 0.25, 0.0));
}

// Sprinkles: little rods on the icing, one or none per cell of `p` (metres on the feather), each its own turn and colour.
// Returns (colour, coverage).
vec4 sprinkles(vec2 p, float seed) {
	float cell = 0.015;
	vec2 g = floor(p / cell);
	vec2 f = p / cell - g;
	float r = h1(g.x * 7.13 + g.y * 31.7 + seed * 3.3);
	if (r > 0.78) { return vec4(0.0); }
	vec2 c = vec2(0.3 + 0.4 * h1(r * 91.0 + 1.7), 0.3 + 0.4 * h1(r * 53.0 + 4.1));
	float an = 6.2832 * h1(r * 23.0 + 9.2);
	vec2 d = (f - c) * cell;
	vec2 q = vec2(dot(d, vec2(cos(an), sin(an))), dot(d, vec2(-sin(an), cos(an))));
	// a capsule 12 mm long, 3.6 mm thick (Dec 17: were 10 x 3)
	q.x = max(abs(q.x) - 0.0042, 0.0);
	float dist = length(q) - 0.0018;
	float aa = max(fwidth(dist), 1e-5);
	float k = 1.0 - smoothstep(-aa, aa, dist);
	float ci = floor(h1(r * 71.0 + 0.6) * 6.0);
	vec3 col = ci < 0.5 ? vec3(0.91, 0.29, 0.36) : ci < 1.5 ? vec3(0.96, 0.6, 0.24) : ci < 2.5 ? vec3(0.97, 0.85, 0.29)
			: ci < 3.5 ? vec3(0.36, 0.77, 0.43) : ci < 4.5 ? vec3(0.31, 0.56, 0.88) : vec3(0.64, 0.42, 0.84);
	return vec4(col, k);
}

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float pale = vc.g;
	float deep = vc.b;
	vec3 cream = pow(cream_col, vec3(2.2));
	vec3 honey = pow(honey_col, vec3(2.2));
	vec3 gold = pow(gold_col, vec3(2.2));
	vec3 tipc = pow(tip_col, vec3(2.2));
	vec3 under = pow(under_col, vec3(2.2));
	vec3 col = cream;
	float metal = 0.0;
	if (kind > 2.5) {
		// the leading edge: little white feathers in offset scallops
		col = mix(cream, honey, 0.12);
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		col *= mix(0.9 + 0.12 * smoothstep(0.15, 0.5, sc), 0.97, smoothstep(0.25, 0.9, fwidth(sp.x)));
	} else {
		float av = abs(v);
		// white, a soft grey wash deepening toward the tips, the flight feathers' ends a shade deeper
		float wash = (kind > 1.5 ? 0.35 : 0.25 + 0.3 * deep) * (1.0 - pale * 0.6);
		col = mix(cream, honey, wash * smoothstep(0.2, 0.8, u));
		if (kind < 1.5) {
			float g = smoothstep(0.74, 0.95, u) * (kind < 0.5 ? 0.6 : 0.4);
			col = mix(col, mix(gold, tipc, smoothstep(0.92, 1.0, u) * 0.6), g);
		} else {
			col = mix(col, honey, smoothstep(0.8, 0.97, u) * 0.4);
		}
		if (!FRONT_FACING) {
			col = mix(col, under, 0.5);
		}
		float bph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(bph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(bph) / 6.2832));
		col *= 0.94 + 0.09 * barbs;
		float rw = mix(0.03, 0.008, u);
		float rl = (1.0 - smoothstep(rw, rw + 2.0 * fwidth(v), av)) * (1.0 - smoothstep(0.75, 0.95, u));
		col = mix(col, cream * 1.05, rl * 0.5);
		col *= 1.0 - 0.18 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.07 * smoothstep(0.7, 1.0, av);
		col *= 0.96 + 0.08 * h1(seed * 29.0);
	}
	// (Dec 16) the icing: over the coverts and the leading edge, dripping on down a few flight feathers' roots.
	// (Dec 17, Ted: "frosting and sprinkles on the front-side of the wings too, with just a little better definition")
	// on both faces now: the top (front faces) and the side she faces forward with (the back faces), each its own drips.
	// Definition: a deeper pink, a brighter rounded rim along the edge, a soft shadow cast on the feather just past it,
	// and bigger, denser sprinkles.
	float ice = 0.0;
	{
		float sd2 = FRONT_FACING ? seed : fract(seed * 1.618 + 0.37);
		// (the coverts all iced, one coat over them; the drips hang on down the flight feathers past them. Coverts are
		// told by their length too: in a game CUSTOM0 arrives as 0 on these feathers, UV2 doesn't)
		float edge = (kind > 1.5 || len < COVERT_LEN) ? 2.0 : drip_edge(v, sd2, 0.3, 0.06 / max(len, 0.05), 0.6);
		float dd = edge - u;
		float aa = max(fwidth(u), 1e-4);
		ice = smoothstep(-aa, aa, dd);
		// the icing's shadow on the feather just past its edge
		col *= 1.0 - 0.22 * (1.0 - smoothstep(0.0, 0.035, -dd)) * (1.0 - ice);
		if (ice > 0.0) {
			vec3 icing = pow(icing_col, vec3(2.2));
			vec3 ic = mix(icing, pow(icing_hi_col, vec3(2.2)), 0.7 * (1.0 - smoothstep(0.0, 0.045, dd)));   // its thick rim
			ic *= 1.0 - 0.1 * smoothstep(0.03, 0.05, dd) * (1.0 - smoothstep(0.05, 0.1, dd));   // a dip behind the rim
			ic *= 0.97 + 0.05 * h1(sd2 * 5.0 + floor(u * 40.0));
			// sprinkles, faded out where a cell is under ~4 px (they would only twinkle there)
			vec2 sp = vec2(v * 0.022, u * max(len, 0.05));
			vec4 s = sprinkles(sp + vec2(sd2 * 0.37, sd2 * 0.71), sd2);
			float near = 1.0 - smoothstep(0.0035, 0.0055, max(fwidth(sp.x), fwidth(sp.y)));
			// (none on the leading edge's little feathers: too narrow, they stretch into blobs)
			ic = mix(ic, pow(s.rgb, vec3(2.2)), s.a * near * smoothstep(0.02, 0.06, dd) * smoothstep(0.09, 0.12, len));
			col = mix(col, ic, ice);
		}
	}
	ALBEDO = clamp(col, 0.0, 1.0);
	ROUGHNESS = mix(mix(0.72, 0.4, metal * 2.0), 0.38, ice);
	SPECULAR = 0.3 + metal * 0.4 + 0.12 * ice;
	METALLIC = metal;
	BACKLIGHT = honey * 0.18 * (1.0 - 0.6 * ice);
	RIM = 0.25;
	RIM_TINT = 0.4;
}
"""


# ================================================================ the material

static func material(skin: String, two_sided := false) -> ShaderMaterial:
	# (a Color sent to a vec3 uniform arrives linearised: send it as seen, the shader turns it linear once)
	var params := {"skin_col": Color(skin).linear_to_srgb()}
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s;\n" % [", cull_disabled" if two_sided else ""]
	var code := SHADER.replace("$HEM_Y", "%.4f" % HEM_Y).replace("$CUFF_X", "%.4f" % CUFF_X).replace("$CUFF_W", "%.4f" % CUFF_W) \
			.replace("$PANEL_X", "%.4f" % PANEL_X).replace("$APRON_HEM", "%.4f" % APRON_HEM).replace("$BELT_Y", "%.4f" % BELT_Y) \
			.replace("$CLOTH", GK.CLOTH)
	return K.material("sugarwing" + ("2" if two_sided else ""), head + code, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 jacket_col; uniform vec3 jacket_shade_col; uniform vec3 gold_col; uniform vec3 gold_dark_col;
uniform vec3 black_col; uniform vec3 button_col; uniform vec3 glove_col; uniform vec3 toque_col;
uniform vec3 apron_col; uniform vec3 apron_shade_col; uniform vec3 thread_col; uniform vec3 string_col;
uniform vec3 trouser_col; uniform vec3 check_col; uniform vec3 clog_col; uniform vec3 sole_col;
uniform vec3 handle_col; uniform vec3 steel_col;
varying vec3 rp;
varying float part;
varying vec4 vc;

const float HEM_Y = $HEM_Y;
const float CUFF_X = $CUFF_X;
const float CUFF_W = $CUFF_W;
const float PANEL_X = $PANEL_X;
const float APRON_HEM = $APRON_HEM;
const float BELT_Y = $BELT_Y;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
}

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
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float aa(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float lin(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

// baker's check: a fine two-way stripe in the check colour over cream (faded out where it would shimmer)
float check(vec2 q) {
	vec2 g = abs(fract(q) - 0.5);
	vec2 s = smoothstep(0.32, 0.2, g);
	float m = max(s.x, s.y) * 0.55 + s.x * s.y * 0.45;
	return mix(m, 0.32, smoothstep(0.25, 0.9, length(fwidth(q))));
}

// The collar's emblem: a little whisk with a wing either side (q metres from its middle, y up; drawn at 1/3 size).
float whisk(vec2 q) {
	float d = seg(q, vec2(0.0, -0.05), vec2(0.0, -0.012));
	// the wire balloon: three loops as thin ellipse outlines
	for (int k = 0; k < 3; k++) {
		float rx = 0.0045 + 0.0085 * float(k);
		vec2 e = vec2(q.x / rx, (q.y - 0.018) / 0.032);
		float r = length(e);
		float ed = abs(r - 1.0) * min(rx, 0.032);
		if (q.y < -0.012) { ed = 9.0; }
		d = min(d, ed);
	}
	return d;
}
float wing(vec2 q) {
	// three feather lobes fanning out and up from the whisk's handle
	float d = 9.0;
	for (int k = 0; k < 3; k++) {
		float a = 0.35 + 0.42 * float(k);
		vec2 dir = vec2(cos(a), sin(a));
		vec2 o = vec2(0.012, -0.004) + dir * (0.018 - 0.002 * float(k));
		vec2 lq = vec2(dot(q - o, dir), dot(q - o, vec2(-dir.y, dir.x)));
		float r = length(lq / vec2(0.016 - 0.002 * float(k), 0.0055));
		d = min(d, (r - 1.0) * 0.005);
	}
	return d;
}

$CLOTH

// white cotton gloves: a fine knit, a soft sheen
vec3 glove(vec3 p, vec3 nv, vec3 view, out float rough, out float spec) {
	float kn = n3(p * 2200.0);
	kn = mix(kn, 0.5, smoothstep(0.3, 1.0, length(fwidth(p)) * 2200.0));
	vec3 c = glove_col * (0.93 + 0.07 * kn);
	rough = 0.82;
	spec = 0.22;
	return gk_cloth(c, nv, view, 0.25);
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.6;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	float ax = abs(rp.x);
	vec3 nv = normalize(NORMAL);
	if (part < 0.5) {
		c = skin_col * (0.985 + 0.03 * n3(rp * 140.0));
		rough = 0.55;
		spec = 0.35;
	} else if (part < 1.5) {
		bool shell = vc.a > 0.9 && vc.a < 0.99;
		if (rp.y < HEM_Y && ax < 0.3 && !shell && vc.a > 0.9) {
			// below the jacket's hem: the trousers
			float m = check(vec2(rp.x * 55.0, rp.y * 55.0));
			c = mix(trouser_col, check_col, m * 0.85);
			c = gk_cloth(c, nv, VIEW, 0.1);
			rough = 0.85;
			spec = 0.2;
		} else if (ax > CUFF_X + CUFF_W - 0.002) {
			// past the cuff: her glove
			c = glove(rp, nv, VIEW, rough, spec);
		} else {
			// red cotton twill: a faint diagonal weave, deeper in the shade
			float tw = 0.5 + 0.5 * sin((rp.x + rp.y + rp.z) * 1400.0);
			tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth((rp.x + rp.y + rp.z) * 1400.0) / 3.0));
			c = jacket_col * (0.94 + 0.06 * tw);
			// the lapped front: a soft shadow just right of its edge (on her right of it), down from the collar
			if (rp.z > 0.0 && ax < 0.3) {
				float ex = rp.x - (PANEL_X - 0.03 * smoothstep(1.8, 1.875, rp.y));
				c = mix(c, jacket_shade_col, smoothstep(0.012, 0.0, -ex) * step(ex, 0.0) * 0.45 * step(HEM_Y, rp.y));
			}
			// (Dec 14) the seams: princess seams curving over her bust front and back, the side seams, a seam over each
			// shoulder, the sleeve set in round the armhole; each a pressed line with a row of stitches beside it.
			// (Dec 15) down the front the princess seams are piped in gold, shoulder to hem
			if (ax < 0.3) {
				float px = 0.105 + 0.022 * exp(-pow(abs((rp.y - 1.645) / 0.07), 2.0)) - 0.012 * smoothstep(1.5, 1.4, rp.y) * smoothstep(1.2, 1.35, rp.y);
				float ps = ax - px;
				float below = 1.0 - smoothstep(1.855, 1.862, rp.y);
				float ang = atan(rp.x, rp.z);
				float sd = (abs(abs(ang) - 1.5708)) * 0.15;
				float sh = rp.y - (1.872 - 0.45 * max(ax - 0.07, 0.0));
				float shm = step(0.07, ax);
				float front = step(0.02, rp.z);
				// (each line drawn on its own smooth distance: a jump in one makes fwidth flash a line along the jump)
				float back_ps = below * (1.0 - front) * step(0.02, abs(rp.z));
				c *= 1.0 - 0.18 * max(max(lin(ps, 0.0009) * back_ps, lin(sd, 0.0009)), lin(sh, 0.0009) * shm);
				c = mix(c, jacket_shade_col, max(max(gk_stitch(abs(ps) - 0.003, rp.y + rp.x, 0.0005, 0.005) * back_ps, gk_stitch(sd - 0.003, rp.y + rp.x, 0.0005, 0.005)), gk_stitch(abs(sh) - 0.003, rp.y + rp.x, 0.0005, 0.005) * shm) * 0.5);
				float pipe = lin(ps, 0.0011) * front * below * step(HEM_Y + 0.01, rp.y);
				c = mix(c, gold_col * (0.85 + 0.25 * clamp(dot(nv, VIEW), 0.0, 1.0)), pipe);
				metal = 0.45 * pipe;
			} else {
				// the sleeve's head: set in round the armhole
				float arm = (ax - 0.262) * step(ax, 0.35);
				c *= 1.0 - 0.18 * lin(arm, 0.0009);
				c = mix(c, jacket_shade_col, gk_stitch(arm - 0.003, rp.y + rp.z, 0.0005, 0.005) * 0.5);
				// (a soft crease in the crook of the elbow)
				float ex = ax - 0.629;
				c *= 1.0 - 0.1 * gk_crease(ex - (rp.y - 1.82) * 0.3, 0.006) * smoothstep(-0.02, 0.03, rp.z) * exp(-pow(abs(ex / 0.05), 2.0));
			}
			// the hem's turn: a pressed line a finger's width up, the inside a shade deeper
			if (shell) {
				c = mix(c, jacket_shade_col, lin(rp.y - (HEM_Y + 0.016), 0.0008) * 0.6);
				c = mix(c, jacket_shade_col, gk_stitch(rp.y - (HEM_Y + 0.012), rp.x + rp.z, 0.0005, 0.005) * 0.5);
			}
			// (Dec 15) under the apron, where a stride can push the jacket through it: the apron's own black, so nothing red
			// flashes through the black apron
			float under = step(rp.y, BELT_Y - 0.008) * step(abs(atan(rp.x, rp.z)), 1.5) * step(ax, 0.3);
			c = mix(c, apron_col * 0.9, under);
			metal *= 1.0 - under;
			if (!FRONT_FACING) { c = mix(jacket_shade_col, c, 0.4); }
			c = gk_cloth(c, nv, VIEW, 0.15);
			rough = mix(0.7, rough, metal * 2.0);
			spec = 0.3;
		}
	} else if (part < 2.5) {
		rough = 0.7;
		spec = 0.28;
		if (vc.a > 0.9) {
			// the collar: black, a small gold emblem (a winged whisk) on each side of the front
			c = black_col * (0.94 + 0.08 * n3(rp * 500.0));
			if (rp.z > 0.0) {
				vec2 q = vec2(ax - 0.041, rp.y - 1.906) * 3.1;
				float dw = whisk(q) - 0.0013;
				float ins = max(aa(dw), max(aa(wing(vec2(-q.x, q.y))), aa(wing(q))));
				c = mix(c, gold_col, ins);
				metal = 0.5 * ins;
				rough = mix(rough, 0.35, ins);
			}
			c = mix(c, black_col * 1.6, lin(rp.y - 1.934, 0.0008) * 0.5);
		} else if (vc.a > 0.4 && vc.a < 0.6) {
			// a cuff: a black band, stitched along both edges
			c = black_col * (0.94 + 0.08 * n3(rp * 500.0));
			c = mix(c, black_col * 1.9, gk_stitch(ax - (CUFF_X + 0.004), rp.y + rp.z, 0.0005, 0.005) * 0.5);
			c = mix(c, black_col * 1.9, gk_stitch(ax - (CUFF_X + CUFF_W - 0.005), rp.y + rp.z, 0.0005, 0.005) * 0.5);
		} else if (vc.a > 0.65 && vc.a < 0.75) {
			// the sleeve's pocket: red, stitched round, its open top turned
			c = jacket_col * (0.96 + 0.04 * n3(rp * 500.0));
			float e = min(min(UV.x, 1.0 - UV.x) * 0.032, (1.0 - UV.y) * 0.1);
			c = mix(c, jacket_shade_col, gk_stitch(e - 0.003, UV.x * 0.032 + UV.y * 0.1, 0.0005, 0.005) * 0.6);
			c = mix(c, jacket_shade_col, lin(UV.y * 0.1 - 0.0015, 0.001) * 0.6);
		} else {
			// the lapped front's edge
			c = jacket_col * (0.96 + 0.04 * n3(rp * 500.0));
		}
		c = gk_cloth(c, nv, VIEW, 0.15);
	} else if (part < 3.5) {
		float f = clamp(dot(nv, VIEW), 0.0, 1.0);
		if (vc.a > 0.75) {
			// gold: polished, a soft warm sheen
			c = gold_col * (0.9 + 0.1 * n3(rp * 2000.0));
			c = mix(gold_dark_col, c, 0.55 + 0.45 * f);
			rough = 0.25;
			spec = 0.6;
			metal = 0.7;
		} else {
			// the buttons: dark and glossy
			c = button_col * (0.85 + 0.3 * f);
			rough = 0.2;
			spec = 0.55;
		}
	} else if (part < 4.5) {
		// the apron: black cotton drill, its hem stitched; the pockets stitched round, their open tops in shadow
		float wv = n3(vec3(rp.x * 900.0, rp.y * 300.0, rp.z * 900.0));
		wv = mix(wv, 0.5, smoothstep(0.3, 1.0, length(fwidth(rp)) * 900.0));
		c = apron_col * (0.92 + 0.12 * wv);
		c = mix(c, apron_shade_col, smoothstep(APRON_HEM + 0.02, APRON_HEM, rp.y) * 0.35);
		c = mix(c, thread_col, gk_stitch(rp.y - (APRON_HEM + 0.012), rp.x + rp.z, 0.0006, 0.006) * 0.55);
		if (vc.a < 0.75) {
			// a pocket (UV: across, down): stitched round its sides and bottom, its top hemmed
			float e = min(min(UV.x, 1.0 - UV.x) * 0.13, (1.0 - UV.y) * 0.155);
			c = mix(c, thread_col, gk_stitch(e - 0.004, UV.x * 0.13 + UV.y * 0.155, 0.0006, 0.006) * 0.6);
			c = mix(c, thread_col, gk_stitch(UV.y * 0.155 - 0.007, UV.x * 0.13, 0.0006, 0.006) * 0.5);
			c *= 1.0 + 0.25 * lin(UV.y * 0.155 - 0.0012, 0.0012);
		}
		if (!FRONT_FACING) { c *= 0.85; }
		c = gk_cloth(c, nv, VIEW, 0.22);
		rough = 0.78;
		spec = 0.25;
	} else if (part < 5.5) {
		c = string_col * (0.92 + 0.12 * n3(rp * 700.0));
		c = gk_cloth(c, nv, VIEW, 0.25);
		rough = 0.75;
		spec = 0.25;
	} else if (part < 6.5) {
		// (Dec 14) the check bolder (it read as plain white at any distance), seams down both sides, cloth shading
		float m = check(vec2(UV.x * 30.0, rp.y * 55.0));
		c = mix(trouser_col, check_col, m * 0.85);
		c *= 0.94 + 0.06 * n3(rp * 300.0);
		float sd = min(abs(UV.x - 0.25), abs(UV.x - 0.75)) * 0.45;
		c *= 1.0 - 0.15 * lin(sd, 0.0008);
		c = gk_cloth(c, nv, VIEW, 0.1);
		rough = 0.85;
		spec = 0.2;
	} else if (part < 7.5) {
		if (vc.a > 0.75) {
			c = clog_col * (0.97 + 0.04 * n3(rp * 400.0));
			rough = 0.3;
			spec = 0.5;
		} else {
			c = sole_col * (0.85 + 0.2 * n3(rp * vec3(200.0, 900.0, 200.0)));
			rough = 0.9;
			spec = 0.15;
		}
	} else if (part < 11.5) {
		if (vc.a > 0.75) {
			// the knife's handle: black, glossy
			c = handle_col * (0.9 + 0.2 * clamp(dot(nv, VIEW), 0.0, 1.0));
			rough = 0.25;
			spec = 0.5;
		} else {
			// steel: the bolster, rivets, the whisk
			c = steel_col;
			rough = 0.22;
			spec = 0.6;
			metal = 0.85;
		}
	} else {
		c = glove(rp, nv, VIEW, rough, spec);
	}
	ALBEDO = L(clamp(c, 0.0, 1.0));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emit;
}
"""
