# The Brimstone Saucier (demon; Dec 13): a demon chef, half of the bakery pair (his angel is sugarwing_seraph.gd). A
# tribute to a friend who runs a bakery, by theme and props; his head (rebuilt Dec 15, asked for by a tester) carries a
# few features from a reference photo as a stylized game face, never a portrait; nothing taken from a film, game or
# brand. Goofy-menacing: he will absolutely feed you, and you will absolutely regret asking what is in it. On the shared
# men's figure (tall_figure_m.gd, M), so his head, upper and lower mix with every other man's; drawn at 60% like every
# demon:
#   - his head (brimstone_head.gd): fair, freckled skin, molten amber eyes behind black rectangular glasses, small
#     pointed ears, long straight ginger hair worn back, a very full, long ginger beard;
#   - a charred black double-breasted chef's jacket: a stand collar, the lapped front's edge and the cuffs piped in
#     ember red, two rows of dull black buttons ringed in red, scorch marks here and there with the faintest steady
#     ember glow in their edges (no flicker);
#   - an oven mitt on his left hand: quilted orange-red, singed black at the fingertips;
#   - a scorched canvas apron to his knees: burnt through in a few places (holes with charred, softly glowing rims), its
#     hem ragged with burns, strings round his waist tied in a bow at his right hip; a meat cleaver tucked in the
#     strings at his front-left (a steel blade with a hole, a dark wooden handle, rivets);
#   - black-and-red houndstooth trousers, black kitchen clogs;
#   - a devil's tail in his own skin with a charred spade (demon_tail.gd);
#   - his crown ("horns_toque", crown()): a slouched black toque sagging over to the back of his head, his horns coming
#     up through it (black, warming to ember at the tips), the cloth singed round where they come through;
#   - wings: demon_wings.gd's mesh, a soot-dark membrane fading to drifting grey smoke at the trailing edge, charred
#     bones.
# The apron hangs on M.skirt_weights (hips easing onto the thighs toward its hem). Geometry helpers are
# sugarwing_seraph.gd's (SW). Model space at rest (tall_kit.gd), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/brimstone_head.gd")
const SW = preload("res://scripts/tall/sugarwing_seraph.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")

const NAME := "BrimstoneSaucier"
const LABEL := "Brimstone Saucier"
const ROLE := "demon"
const CROWN := "horns_toque"
const CROWN_LABEL := "Brimstone Toque"
const PALETTE := {
	"skin": "#e9b99c",
	"jacket": "#1f1b1b", "jacket_hi": "#3b3331", "piping": "#d8391a", "ember": "#ff6a1a", "ash": "#7c7672",
	"apron": "#584a3e", "apron_dark": "#2a211b", "char": "#0f0b0a", "string": "#3e332b",
	"steel": "#b9bec6", "steel_dark": "#5a5e66", "wood": "#4a2a18",
	"mitt": "#cf5420", "mitt_dark": "#7a2a10",
	"trouser": "#1c1819", "tooth": "#8a2018", "clog": "#151314", "sole": "#3a2b22",
	"towel": "#d9d2c4", "scarf": "#b3261a",
}

const P_SKIN := 0.0
const P_JACKET := 1.0      # torso and sleeves (the trousers painted on the torso below HEM_Y)
const P_TRIM := 2.0        # COLOR.a: 1 the collar, 0.8 the lapped front's edge, 0.5 a cuff, 0.3 the hem
const P_BUTTON := 3.0
const P_APRON := 4.0
const P_STRING := 5.0
const P_TROUSER := 6.0     # UV.x round the leg
const P_CLOG := 7.0        # COLOR.a: 1 the upper, 0.5 the sole
const P_MITT := 8.0        # COLOR.a: 1 the mitt, 0.5 its cuff
const P_STEEL := 9.0       # COLOR.a: 1 the blade, 0.5 a rivet
const P_WOOD := 10.0
const P_TOWEL := 11.0      # (Dec 14) the towel over the strings (UV.y down it)
const P_SCARF := 12.0      # the neckerchief; COLOR.a 0.5 the basting brush's bristles

const HEM_Y := 1.095
const CUFF_X := 0.9
const CUFF_W := 0.045
const PANEL_X := 0.08
const BTN_X := 0.05
const BTN_YS := [1.8, 1.715, 1.63, 1.545, 1.46]
const BELT_Y := 1.37
const APRON_HEM := 0.6
# (Dec 14) how much of the animated leg swing he keeps with the apron on, standing and crouched (first guesses; the
# Alchemist's long coat keeps 0.8 and 0.5)
const LEG_SWING := {
	"keep": {"upperleg.l": 0.85, "upperleg.r": 0.85, "lowerleg.l": 0.9, "lowerleg.r": 0.9},
	"crouched": {"upperleg.l": 0.38, "upperleg.r": 0.38, "lowerleg.l": 0.6, "lowerleg.r": 0.6},
}
const APRON_TH := 1.6
const TROUSER_HEM := 0.165
const TROUSERS := {"hem": TROUSER_HEM, "ease_top": 0.006, "ease_knee": 0.017, "hang": 0.077, "taper": 0.93, "stack": 0.0045,
		"knee": 0.0026, "drop": 0.015, "fold_h": 0.17}
const MITT_SIDE := 1.0     # the oven mitt on his left hand

static var _cache := {}

# Sara, Dec 13: "All demons should have tails." His own skin, out from under the jacket's hem at the small of his
# back, a lazy S down behind his knees, a charred spade.
const DEMON_TAIL := {
	"pts": [Vector3(0, 1.17, -0.1), Vector3(0, 1.14, -0.18), Vector3(0.02, 1.06, -0.25), Vector3(0.06, 0.95, -0.29),
		Vector3(0.11, 0.84, -0.3), Vector3(0.17, 0.77, -0.27), Vector3(0.22, 0.775, -0.23), Vector3(0.245, 0.83, -0.21)],
	"r": [[0.0, 0.024], [0.3, 0.016], [1.0, 0.009]],
	"sides": 8,
	"n": 40,
	"part": DT.P_GLOSS,
	"col": "#e9b99c",
	"col2": "#cf9a7e",
	"tip": ["spade", 1.5, "#1a1210", DT.P_ROUGH],
	"swish": 1.0,
	"stiff": 1.0,
}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var tail := DT.Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var panels: bool = GK.KR.CoatPanels.ensure_bones(sk)    # (and the coat panels: Dec 14, the apron hangs on them)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Brimstone_Body", _body_mesh(), material(skin))
			K.put(sk, "Brimstone_Trim", _trim_mesh(), material(skin))
			K.put(sk, "Brimstone_Shell", _shell_mesh(), material(skin, true))
		"lower":
			K.put(sk, "Brimstone_Legs", _legs_mesh(), material(skin))
			GK.put_paneled(sk, "Brimstone_Apron", _apron_mesh(), material(skin, true), panels)
			# (Dec 14: the knee-length apron shortens his stride a little and his sneak's knee lift more, as the long coats
			# do: gown_modifier.gd, before the rig's crouch; past ~49 degrees the coat panels stop and a thigh came through)
			if sk.get_node_or_null("CoatStride") == null:
				var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
				swing.name = "CoatStride"
				swing.keep = LEG_SWING["keep"]
				swing.crouched = LEG_SWING["crouched"]
				sk.add_child(swing)
			DT.put(sk, "Brimstone_Tail", DEMON_TAIL if skin_hex == "" else DEMON_TAIL.merged({"col": skin, "col2": skin}, true), tail)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ the body: jacket, a bare right hand, the oven mitt

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 1), P_JACKET)
	# (Dec 14) the jacket's body hangs as its own shell from under his chest (_shell_mesh): the figure is drawn only where
	# it shows (above the shell's top; his hips and seat in the trousers under its hem)
	M.torso(b, 48, 1.0, 0.0, SHELL_TOP - 0.03, M.TOP_Y)
	b.group()
	M.torso(b, 36, 1.0, 0.0, M.CROTCH_Y, HEM_Y + 0.06)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_JACKET)
		# (the arm under the sleeve's shell is left out: only its root and the wrist out of the cuff are drawn)
		M.arm_tube(b, side, M.ARM_X0, M.ARM_JOIN + 0.03, 0.0, 22, false)
		M.arm_tube(b, side, CUFF_X - 0.03, 0.985, 0.0, 22, false)
		b.group()
		if side == MITT_SIDE:
			# (the mitt: the hand made fuller, quilted and singed in the shader)
			b.paint(Color(1, 1, 1, 1), P_MITT)
			M.hand(b, side, 0.013)
		else:
			b.paint(Color(1, 1, 1, 1), P_SKIN)
			M.hand(b, side)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# ================================================================ (Dec 14) the jacket's shell and sleeves

const SHELL_TOP := 1.56       # the hanging jacket from under his chest to HEM_Y


# How far the jacket stands off him at (y, th): lying on him under the chest, bloused a little over the apron strings
# and drawn in under them, then easing out over his hips to the hem; held inside the apron where it covers it.
static func _shell_d(y: float, th: float) -> float:
	var thw := wrapf(th, -PI, PI)
	var d := 0.0015
	if y >= BELT_Y:
		d += 0.0062 * smoothstep(SHELL_TOP, BELT_Y + 0.05, y)
		d = lerpf(d, 0.0036, smoothstep(BELT_Y + 0.035, BELT_Y + 0.004, y))
	else:
		d = lerpf(0.0036, 0.0125, smoothstep(BELT_Y - 0.004, HEM_Y + 0.02, y))
	var near := absf(y - BELT_Y)
	d += 0.0024 * GK.g(near, 0.045) * smoothstep(0.006, 0.018, near) * (0.5 + 0.5 * sin(thw * 23.0 + 0.7 * sin(thw * 5.0) + 1.3))
	if y < BELT_Y:
		var ease := lerpf(0.0065, 0.012, smoothstep(BELT_Y - 0.004, M.HIP_Y, y))
		var w := smoothstep(APRON_TH + 0.3, APRON_TH + 0.06, absf(thw))
		d = lerpf(d, minf(d, ease - 0.0032), w)
	return d


static func _sleeve_d(x: float, phi: float) -> float:
	var t := smoothstep(M.ARM_JOIN, 0.46, x)
	var gather := smoothstep(CUFF_X - 0.1, CUFF_X, x)
	var d := 0.0015 + 0.0095 * t * (1.0 - 0.6 * gather)
	return d + GK.sleeve_folds(M, x, phi, CUFF_X, 1.1) * t * (1.0 - smoothstep(CUFF_X - 0.035, CUFF_X - 0.005, x))


# A point on the jacket's front at (y, x), `lift` off it (on the shell below SHELL_TOP): for the lapped edge and buttons.
static func _on_jacket(y: float, x: float, lift: float) -> Vector3:
	var d := lift
	if y < SHELL_TOP:
		d += _shell_d(y, PI * 0.5 - M.front_a(y, x))
	return M.torso_front(y, x, d, 1.0)


static func _shell_mesh() -> ArrayMesh:
	if _cache.has("shell"):
		return _cache["shell"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.95), P_JACKET)
	b.group()
	GK.shell(b, M, SHELL_TOP, HEM_Y, 52, _shell_d, 24, 0.016)
	for side: float in [-1.0, 1.0]:
		b.paint(Color(1, 1, 1, 0.6), P_JACKET)
		b.group()
		GK.sleeve(b, M, side, M.ARM_JOIN, CUFF_X + 0.004, 22, _sleeve_d)
	_neckerchief(b)
	_sleeve_pocket(b, -1.0)
	_cache["shell"] = b.commit()
	return _cache["shell"]


# A rag-red neckerchief knotted at the front of his collar, its short ends fanned out over the jacket.
static func _neckerchief(b) -> void:
	b.paint(Color(1, 1, 1, 1), P_SCARF)
	var kc := neck_at(1.872, 0.018, PI * 0.5)
	b.group()
	b.blob(kc, 6, 12, func(dv: Vector3) -> Vector3:
		return Vector3(dv.x * 0.018, dv.y * 0.013, dv.z * 0.01))
	for s: float in [-1.0, 1.0]:
		var pts := []
		for i in 9:
			var t := float(i) / 8.0
			var y := 1.866 - t * 0.08
			var x := s * (0.009 + t * 0.034)
			pts.append(M.torso_front(y, x, 0.0065 + 0.004 * (1.0 - t), 1.0))
		b.group()
		var cnt := pts.size()
		b.sweep(pts, Vector3.FORWARD, 8, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var an := TAU * j / 8.0
			var w := lerpf(0.01, 0.021, sqrt(t)) * (1.0 - 0.85 * smoothstep(0.85, 1.0, t))
			return Vector2(cos(an) * w, sin(an) * 0.0019), true)


# A pocket on his right sleeve's upper arm: a probe thermometer and a basting brush stuck in it.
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
			row.append(M.arm_point(side, x, phi, _sleeve_d(x, phi) + lift))
		rows.append(row)
	b.group()
	var c := M.arm_center(side, 0.44)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0.0, p.y - c.y, p.z - c.z), false)
	var up := Vector3(-side, 0.0, 0.0)
	# the thermometer: a thin steel stem, a dial on its end
	var base := M.arm_point(side, 0.405, 0.16, _sleeve_d(0.405, 0.16) + 0.0036)
	var o := (base - M.arm_center(side, 0.405)).normalized()
	b.paint(Color(1, 1, 1, 0.5), P_STEEL)
	b.group()
	SW.lathe(b, base - up * 0.02, up, [[0.0, 0.0], [0.0022, 0.0], [0.0022, 0.071], [0.0, 0.076]], 8)
	b.group()
	SW.lathe(b, base + up * 0.055 - o * 0.002, o, [[0.0, 0.0], [0.0115, 0.0], [0.012, 0.003], [0.0105, 0.0048], [0.0, 0.0052]], 16)
	# the basting brush: a dark wooden handle, singed bristles
	base = M.arm_point(side, 0.405, -0.14, _sleeve_d(0.405, -0.14) + 0.004)
	b.paint(Color(1, 1, 1, 1), P_WOOD)
	b.group()
	SW.lathe(b, base - up * 0.02, up, [[0.0, 0.0], [0.0034, 0.0], [0.0036, 0.05], [0.0048, 0.056], [0.0048, 0.064], [0.0, 0.066]], 10)
	b.paint(Color(1, 1, 1, 0.5), P_SCARF)
	b.group()
	SW.lathe(b, base + up * 0.066, up, [[0.0, 0.0], [0.0062, 0.0], [0.0068, 0.012], [0.0052, 0.024], [0.0, 0.026]], 10)


# ================================================================ the jacket's trim, the mitt's cuff

static func neck_at(y: float, d: float, a: float) -> Vector3:
	var r := M.neck_skin_r(y) + d
	return Vector3(cos(a) * r, y, M.neck_zc(y) + sin(a) * r * 1.05)


static func _trim_mesh() -> ArrayMesh:
	if _cache.has("trim"):
		return _cache["trim"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the stand collar
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TRIM)
	var rows := []
	var segs := 56
	for e in [[1.86, 0.0015], [1.864, 0.0062], [1.885, 0.007], [1.905, 0.007], [1.92, 0.0064], [1.926, 0.0054],
			[1.927, 0.0028], [1.924, 0.0004]]:
		var row := []
		for k in segs:
			row.append(neck_at(float(e[0]), float(e[1]), TAU * k / segs))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - M.neck_zc(p.y)), true)
	# the lapped front's edge
	b.group()
	b.paint(Color(1, 1, 1, 0.8), P_TRIM)
	rows = []
	var n := 40
	for i in n + 1:
		var y := lerpf(1.865, HEM_Y - 0.004, float(i) / n)
		var x := PANEL_X - 0.034 * smoothstep(1.8, 1.868, y)
		var row := []
		for j in 7:
			var v := -1.0 + 2.0 * j / 6.0
			var lift := 0.0028 * sqrt(maxf(1.0 - pow(absf(v), 4.0), 0.0)) + 0.0009
			row.append(_on_jacket(y, x + v * 0.0065, lift))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.2), false)
	# the buttons: dull black knots, a red ring round each (painted)
	for y: float in BTN_YS:
		for s: float in [-1.0, 1.0]:
			var x := BTN_X * s
			var a := M.front_a(y, x)
			var nrm := M.torso_normal(y, a, 1.0)
			var c := _on_jacket(y, x, 0.0005)
			b.group()
			b.paint(Color(1, 1, 1, 1), P_BUTTON)
			SW.lathe(b, c, nrm, [[0.0, -0.001], [0.0092, -0.001], [0.0098, 0.0012], [0.009, 0.003], [0.0062, 0.0046], [0.0, 0.0052]], 14)
	# the cuffs (the mitt's side: its own quilted cuff over the sleeve's)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_TRIM)
		var rings := []
		for e in [[CUFF_X - 0.002, 0.001], [CUFF_X + 0.002, 0.0068], [CUFF_X + 0.02, 0.0075], [CUFF_X + CUFF_W - 0.004, 0.007],
				[CUFF_X + CUFF_W, 0.0046], [CUFF_X + CUFF_W + 0.001, 0.0008]]:
			var r := []
			for j in 24:
				r.append(M.arm_point(side, float(e[0]), TAU * j / 24.0, float(e[1])))
			rings.append(r)
		b.tube(rings, false)
		if side == MITT_SIDE:
			b.group()
			b.paint(Color(1, 1, 1, 0.5), P_MITT)
			rings = []
			for e in [[0.93, 0.004], [0.935, 0.016], [0.96, 0.019], [0.995, 0.018], [1.0, 0.012], [1.002, 0.004]]:
				var r := []
				for j in 24:
					r.append(M.arm_point(side, float(e[0]), TAU * j / 24.0, float(e[1])))
				rings.append(r)
			b.tube(rings, false)
	# (the hem is the shell's own now, turned in: _shell_mesh)
	_cache["trim"] = b.commit()
	return _cache["trim"]


# ================================================================ the legs: houndstooth trousers, black clogs

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_TROUSER)
		# (Dec 14) baggy chef's trousers: straight from the knee, breaking over the clogs in stacked folds (lower behind),
		# ripples behind the knee (garment_kit.gd); they were leggings
		GK.trouser_leg(b, M, side, M.LEG_TOP, TROUSERS.merged({"phase": 1.1 if side > 0.0 else 2.6}), 18)
		# (Dec 16, Ted: "missing ankles!!") the bare ankle between the hem and the clog: the leg itself, from inside the
		# trousers down into the clog (they stopped at TROUSER_HEM and the clog's foot at ~0.09: nothing between)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.leg_tube(b, side, TROUSER_HEM + 0.05, M.LEG_BOT, 0.0, 16, false)
		SW.clog(b, M, side, P_CLOG, 1.04)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ the apron, its strings, bow and cleaver

# (Dec 14) How much further off him the apron hangs at (y, th): across his front, from the hip joint down (a first guess,
# checked on tall_motion strips).
static func _apron_off(y: float, th: float) -> float:
	var over := smoothstep(1.5, 1.1, absf(th))
	return 0.045 * over * smoothstep(1.24, 1.12, y)


static func _apron_mesh() -> ArrayMesh:
	if _cache.has("apron"):
		return _cache["apron"]
	var b := K.Bag.new()
	# (Dec 14: on the coat panels only, no thigh share, so a lifted knee carries it and a thigh swinging back leaves it
	# be; it stands 4.5 cm further off his front below the hip joint, _apron_off, and LEG_SWING shortens his stride, so
	# a thigh at the top of its swing stays under the cloth)
	b.use(GK.panel_rule(M.rule(), 1.22, 1.0))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_APRON)
	SW.apron_slab(b, M, BELT_Y - 0.004, APRON_HEM, APRON_TH, 44, 22, 0.0035, _apron_off)
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_STRING)
	var rows := []
	for e in [[0.011, 0.0075], [0.009, 0.011], [-0.009, 0.011], [-0.011, 0.0075]]:
		var row := []
		for k in 72:
			row.append(M.torso_th(BELT_Y + float(e[0]), TAU * k / 72.0, float(e[1]), 1.0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true)
	SW.bow(b, M, BELT_Y, -1.0, 1.1, APRON_HEM)
	_cleaver(b)
	# (Dec 14) a scorched kitchen towel tucked over the strings at his left side
	b.use(GK.panel_rule(M.rule(), 1.22, 1.0))   # (with the apron it hangs over)
	SW.towel(b, M, BELT_Y, 1.85, APRON_HEM, P_TOWEL, 1.05)
	_cache["apron"] = b.commit()
	return _cache["apron"]


# A meat cleaver tucked in the strings at his front-left: the handle up through them, the blade hanging below, flat
# against the apron, its edge forward.
static func _cleaver(b) -> void:
	b.use(["hips"])
	var th := 0.62
	var at := M.torso_th(BELT_Y, th, 0.0, 1.0)
	var o := Vector3(at.x, 0.0, at.z).normalized()        # out from him
	var fwd := Vector3.UP.cross(o).normalized() * -1.0     # along his front, toward his middle
	var ln := (Vector3.UP - fwd * 0.3).normalized()          # along the cleaver, up toward its handle
	var wd := ln.cross(o).normalized()                          # across the blade, toward its spine
	# the blade: a slab (spine on top, the edge toward his middle), standing off the apron
	var bc := at + o * 0.03 - ln * 0.07
	var hw := 0.068        # half its length (along fwd)
	var hh := 0.045        # half its height
	var t := 0.0026
	b.group()
	b.paint(Color(1, 1, 1, 1), P_STEEL)
	var rows := []
	var uvs := []
	var n := 12
	for i in n + 1:
		var u := -1.0 + 2.0 * i / n
		var row := []
		var uvr := []
		# (a cross-section: thick at the spine, ground to an edge; corners a little rounded)
		var sec := [[1.0, 0.0], [1.0, t], [0.85, t * 1.05], [-0.7, t * 0.55], [-0.98, t * 0.12], [-1.0, 0.0], [-0.98, -t * 0.12],
				[-0.7, -t * 0.55], [0.85, -t * 1.05], [1.0, -t]]
		var cr := 1.0 - 0.06 * pow(absf(u), 6.0)
		for e in sec:
			var v: float = e[0]
			row.append(bc + ln * (u * hw) + wd * (v * hh * cr) + o * float(e[1]))
			uvr.append(Vector2((u + 1.0) * 0.5, (v + 1.0) * 0.5))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - bc
		return o * signf(f.dot(o) + 1e-6) + wd * f.dot(wd) * 3.0, true, uvs)
	# (its ends closed)
	for e: float in [-1.0, 1.0]:
		var c := bc + ln * (e * hw * 1.001)
		var ring := []
		for k in 10:
			ring.append(rows[0 if e < 0.0 else n][k])
		var ci: int = b.add(c, Vector2(0.5, 0.5))
		var base: int = b.v.size()
		for k in 10:
			b.add(ring[k], uvs[0 if e < 0.0 else n][k])
		for k in 10:
			b.tri(ci, base + k, base + (k + 1) % 10, ln * e)
	# the handle: from the blade's back end up and out through the strings, dark wood, two rivets
	var h0 := bc + ln * hw + wd * (hh * 0.55)
	var hd := ln
	b.group()
	b.paint(Color(1, 1, 1, 1), P_WOOD)
	SW.lathe(b, h0 - hd * 0.004, hd, [[0.0, 0.0], [0.009, 0.0], [0.0105, 0.012], [0.0098, 0.06], [0.0112, 0.09], [0.012, 0.1],
			[0.008, 0.106], [0.0, 0.107]], 12)
	b.paint(Color(1, 1, 1, 0.5), P_STEEL)
	for kk: float in [0.035, 0.07]:
		for s: float in [-1.0, 1.0]:
			var rc := h0 + hd * kk + o * (0.0103 * s)
			b.group()
			SW.lathe(b, rc, o * s, [[0.0, -0.001], [0.004, -0.001], [0.0042, 0.0008], [0.0025, 0.0018], [0.0, 0.002]], 8)
	b.use(M.skirt_rule())


# ================================================================ his crown: the slouched toque and its horns

const TOQUE_BAND := 0.048
const TOQUE_H := 0.17
const SAG := Vector3(-0.35, -0.25, -1.0)      # where the top sags toward (his back, a little to his right)
const PLEATS := 14
const HORN_DIR := Vector3(0.62, 0.72, 0.1)     # where each horn grows from, from HEAD_C (his left; mirrored)
const HORN := [Vector3(0.0, 0.0, 0.0), Vector3(0.022, 0.036, -0.005), Vector3(0.052, 0.078, -0.014), Vector3(0.077, 0.122, -0.017),
		Vector3(0.089, 0.166, -0.005), Vector3(0.086, 0.203, 0.02)]
const HORN_R := 0.026


static func toque_frame() -> Array:
	var up := Vector3(0.0, 0.995, -0.1).normalized()
	var fr := (Vector3.BACK - up * up.z).normalized()
	var lf := up.cross(fr).normalized()
	return [H.HEAD_C + Vector3(0.0, 0.072, -0.004), up, fr, lf]


static func _band_r() -> PackedFloat32Array:
	if _cache.has("band_r"):
		return _cache["band_r"]
	var hf := toque_frame()
	var o: Vector3 = hf[0]
	var up: Vector3 = hf[1]
	var raw := PackedFloat32Array()
	raw.resize(64)
	H.hull()
	var pts := PackedVector3Array()
	for m in [H._skin_mesh(), H._hair_mesh()]:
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


# The slouched toque: a band, then soft cloth sagging over toward SAG, the top a floppy puff.
static func _toque_k(h: float) -> float:
	return K.curve([[0.0, 1.0], [TOQUE_BAND, 1.01], [0.08, 1.07], [0.11, 1.16], [0.135, 1.22], [0.152, 1.18], [0.162, 1.02],
			[0.167, 0.72], [TOQUE_H, 0.0]], h)


static func toque_point(a: float, h: float, d := 0.0) -> Vector3:
	var hf := toque_frame()
	var dir: Vector3 = (hf[2] as Vector3) * cos(a) + (hf[3] as Vector3) * sin(a)
	var r := _r0(a) * _toque_k(h)
	var pl := smoothstep(TOQUE_BAND + 0.004, TOQUE_BAND + 0.025, h) * (1.0 - smoothstep(0.12, 0.15, h))
	r *= 1.0 + 0.03 * pl * cos(a * PLEATS + 0.4 * sin(a * 3.0))
	var s := smoothstep(TOQUE_BAND, TOQUE_H, h)
	var sag := SAG.normalized() * 0.075 * s * s
	return (hf[0] as Vector3) + (hf[1] as Vector3) * (h - 0.02 * s * s) + dir * (r + d) + sag


# Is p (model space) inside the toque's cloth?
static func _in_toque(p: Vector3) -> bool:
	var hf := toque_frame()
	var o: Vector3 = hf[0]
	var up: Vector3 = hf[1]
	var f := p - o
	var h := f.dot(up)
	if h < -0.006 or h > TOQUE_H:
		return false
	var s := smoothstep(TOQUE_BAND, TOQUE_H, h)
	f -= SAG.normalized() * 0.075 * s * s
	var fp := f - up * f.dot(up)
	var a := atan2(fp.dot(hf[3]), fp.dot(hf[2]))
	return fp.length() < _r0(a) * _toque_k(h)


static func _horn_path(side: float) -> Array:
	var d := Vector3(HORN_DIR.x * side, HORN_DIR.y, HORN_DIR.z).normalized()
	var surf: Vector3 = H.surface(d)
	var root := surf - d * 0.012
	var pts := []
	for q: Vector3 in HORN:
		pts.append(root + Vector3(q.x * side, q.y, q.z))
	return K.spline(pts, 28)


static func toque_mesh() -> ArrayMesh:
	if _cache.has("toque"):
		return _cache["toque"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var n := PLEATS * 6
	var hs := [-0.006, 0.0, 0.008, 0.02, 0.034, TOQUE_BAND, TOQUE_BAND + 0.012, 0.072, 0.09, 0.105, 0.118, 0.13, 0.14,
			0.148, 0.155, 0.161, 0.1655, 0.168, TOQUE_H - 0.0004, TOQUE_H]
	var rows := []
	var uvs := []
	for h: float in hs:
		var row := []
		var uvr := []
		for k in n:
			row.append(toque_point(TAU * k / n, h, -0.004 if h < 0.0 else 0.0))
			uvr.append(Vector2(float(k) / n, h))
		rows.append(row)
		uvs.append(uvr)
	var hf := toque_frame()
	var ao: Vector3 = hf[0]
	var au: Vector3 = hf[1]
	b.group()
	b.paint(Color(1, 1, 1, 1), 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - ao
		var hh := f.dot(au)
		var s := smoothstep(TOQUE_BAND, TOQUE_H, hh)
		f -= SAG.normalized() * 0.075 * s * s
		return f - au * f.dot(au) + au * 0.25 * smoothstep(0.13, 0.17, hh), true, uvs)
	var inner := []
	for h: float in [-0.006, 0.03]:
		var row := []
		for k in n:
			row.append(toque_point(TAU * k / n, h, -0.004 if h < 0.0 else -0.006))
		inner.append(row)
	b.group()
	b.grid(inner, func(p: Vector3) -> Vector3:
		var f := p - ao
		return -(f - au * f.dot(au)), true)
	# the horns, up through the cloth: black at the root, ringed, warming to an ember red at the tips
	for side: float in [-1.0, 1.0]:
		var path := _horn_path(side)
		var cnt := path.size()
		var fr: Array = K.frames(path, Vector3.BACK)
		var rings := []
		var u2 := []
		for i in cnt:
			var t := float(i) / (cnt - 1)
			var ring := []
			for j in 12:
				var an := TAU * j / 12.0
				var rg := 1.0 + 0.06 * pow(absf(sin(t * 26.0)), 0.7) * (1.0 - t)
				var r := lerpf(HORN_R, 0.0024, pow(t, 0.85)) * rg
				ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(an) + (fr[i][1] as Vector3) * sin(an)) * r)
			rings.append(ring)
			u2.append(Vector2(t, 0.0))
		b.group()
		b.paint(Color(1, 1, 1, 1), 1.0)
		b.tube(rings, true, u2)
		# where it comes out through the cloth: a singed, rolled edge round it
		for i in range(1, cnt):
			if not _in_toque(path[i]) and _in_toque(path[i - 1]):
				var t := float(i) / (cnt - 1)
				var r := lerpf(HORN_R, 0.0024, pow(t, 0.85))
				var tan: Vector3 = ((path[i] as Vector3) - (path[i - 1] as Vector3)).normalized()
				b.group()
				b.paint(Color(1, 1, 1, 0.5), 0.0)
				SW.ring(b, path[i - 1], tan, r + 0.004, 0.0035, 20, 6)
				break
	var m := b.commit_rigid()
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


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "ToqueHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Toque"
	mi.mesh = toque_mesh()
	mi.material_override = K.material("brimstone_toque", TOQUE_SHADER, {"cloth_col": Color(PALETTE["jacket"]).linear_to_srgb(),
			"piping_col": Color(PALETTE["piping"]).linear_to_srgb(), "ember_col": Color(PALETTE["ember"]).linear_to_srgb()})
	SW.fit(mi, H.hull(), hull_pts)
	n.add_child(mi)
	return n


const TOQUE_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 cloth_col;
uniform vec3 piping_col;
uniform vec3 ember_col;
varying vec3 rp;
varying float part;
varying vec4 vc;
varying vec2 u2;
void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
	u2 = UV2;
}
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float lin(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
void fragment() {
	vec3 c;
	float rough;
	float spec;
	vec3 emit = vec3(0.0);
	if (part < 0.5) {
		// black cotton gone grey with soot in patches; an ember-red piped line round the band's top
		c = cloth_col * (0.9 + 0.2 * n3(rp * 500.0));
		float soot = smoothstep(0.55, 0.8, n3(rp * 45.0));
		c = mix(c, vec3(0.32, 0.3, 0.29), soot * 0.35);
		if (vc.a > 0.75) {
			c = mix(c, piping_col, lin(UV.y - 0.045, 0.0028));
		} else {
			// singed round a horn: charred, a faint steady glow in the burnt edge
			c = mix(vec3(0.05, 0.035, 0.03), ember_col * 0.5, 0.2 * n3(rp * 900.0));
			emit = pow(ember_col, vec3(2.2)) * 0.18 * n3(rp * 600.0);
		}
		rough = 0.85;
		spec = 0.2;
	} else {
		float t = u2.x;
		c = mix(vec3(0.05, 0.035, 0.035), vec3(0.62, 0.12, 0.04), smoothstep(0.4, 1.0, t));
		float rg = pow(abs(sin(t * 26.0)), 0.7);
		rg = mix(rg, 0.6, smoothstep(0.3, 1.0, fwidth(t * 26.0) / 3.0));
		c *= 0.75 + 0.3 * rg;
		emit = pow(ember_col, vec3(2.2)) * 0.25 * smoothstep(0.85, 1.0, t);
		rough = mix(0.35, 0.2, t);
		spec = 0.6;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = emit;
}
"""


# ================================================================ his wings: demon_wings.gd's mesh, smoke at the edge

const WING_POS := Vector3(0.12, 1.71, -0.2)
const WING_SCALE := 0.86


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := _wing_materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_POS.x * side, WING_POS.y, WING_POS.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


static func _wing_materials() -> Array:
	if not _cache.has("wing_mats"):
		var out := []
		for code in [WING_SKIN, WING_BONE]:
			var sh := Shader.new()
			sh.code = code
			var m := ShaderMaterial.new()
			m.shader = sh
			out.append(m)
		_cache["wing_mats"] = out
	return _cache["wing_mats"]


# The membrane (demon_wings.gd's UV: x 0 at the bones .. 1 the trailing edge, y the panel + across): soot-dark, a dull
# ember-red where it is thin, fading into drifting grey smoke at the trailing edge (the smoke's shapes drift slowly:
# colour moving, nothing flashing).
const WING_SKIN := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
varying vec2 pv;
varying float thin;
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	vec3 skin = vec3(0.09, 0.06, 0.055);
	vec3 thinc = vec3(0.32, 0.09, 0.05);
	vec3 c = mix(skin, thinc, smoothstep(0.1, 0.6, thin) * 0.6) * (0.85 + 0.25 * n3(vec3(pv.x * 9.0, across * 7.0, panel * 3.0)));
	// smoke at the trailing edge: soft grey billows, drifting slowly along it
	float t = TIME * 0.05;
	float billow = n3(vec3(pv.x * 6.0 - t, across * 5.0 + panel * 2.0, t * 0.5)) * 0.65 + n3(vec3(pv.x * 15.0 - t * 2.0, across * 12.0, 3.0)) * 0.35;
	float smoke = smoothstep(0.6, 0.95, pv.x + 0.18 * (billow - 0.5));
	c = mix(c, vec3(0.42, 0.4, 0.4) * (0.7 + 0.5 * billow), smoke * 0.85);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.6, 0.95, smoke);
	SPECULAR = mix(0.35, 0.1, smoke);
	BACKLIGHT = pow(thinc, vec3(2.2)) * thin * 0.4 * (1.0 - smoke);
}
"""

const WING_BONE := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying vec4 vc;
void vertex() {
	lp = VERTEX;
	vc = COLOR;
}
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	vec3 c;
	float rough;
	if (vc.r > 0.4) {
		// the claws: charred, ember-hot at the points
		c = vec3(0.08, 0.05, 0.045);
		rough = 0.35;
	} else {
		c = vec3(0.1, 0.085, 0.08) * (0.7 + 0.6 * n3(lp * 60.0));
		rough = 0.6;
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
"""


# ================================================================ the material

static func material(skin: String, two_sided := false) -> ShaderMaterial:
	var params := {"skin_col": Color(skin).linear_to_srgb()}
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s;\n" % [", cull_disabled" if two_sided else ""]
	var code := SHADER.replace("$HEM_Y", "%.4f" % HEM_Y).replace("$CUFF_X", "%.4f" % CUFF_X).replace("$CUFF_W", "%.4f" % CUFF_W) \
			.replace("$PANEL_X", "%.4f" % PANEL_X).replace("$APRON_HEM", "%.4f" % APRON_HEM).replace("$CLOTH", GK.CLOTH)
	return K.material("brimstone" + ("2" if two_sided else ""), head + code, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 jacket_col; uniform vec3 jacket_hi_col; uniform vec3 piping_col; uniform vec3 ember_col; uniform vec3 ash_col;
uniform vec3 apron_col; uniform vec3 apron_dark_col; uniform vec3 char_col; uniform vec3 string_col;
uniform vec3 steel_col; uniform vec3 steel_dark_col; uniform vec3 wood_col;
uniform vec3 mitt_col; uniform vec3 mitt_dark_col;
uniform vec3 trouser_col; uniform vec3 tooth_col; uniform vec3 clog_col; uniform vec3 sole_col;
uniform vec3 towel_col; uniform vec3 scarf_col;
varying vec3 rp;
varying float part;
varying vec4 vc;

const float HEM_Y = $HEM_Y;
const float CUFF_X = $CUFF_X;
const float CUFF_W = $CUFF_W;
const float PANEL_X = $PANEL_X;
const float APRON_HEM = $APRON_HEM;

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
float lin(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }

// houndstooth: the classic broken check, built from a 4 x 4 cell (faded to its average where it would shimmer)
float hound(vec2 q) {
	vec2 c = floor(q);
	vec2 f = fract(q);
	float a = mod(c.x + c.y, 2.0);
	// (the teeth: each dark square reaches a diagonal point into its light neighbours)
	float tooth = step(f.x + f.y, 1.0) * step(0.5, f.y) * step(f.x, 0.5);
	float tooth2 = step(1.0, f.x + f.y) * step(f.y, 0.5) * step(0.5, f.x);
	float d = mod(c.x, 2.0) < 0.5 ? (mod(c.y, 2.0) < 0.5 ? 1.0 : tooth) : (mod(c.y, 2.0) < 0.5 ? tooth2 : 0.0);
	d = mix(d, a, 0.0);
	return mix(d, 0.45, smoothstep(0.15, 0.6, length(fwidth(q))));
}

// scorch marks: a few blotches by the rest position; returns [char 0..1, the burnt edge 0..1]
vec2 scorch(vec3 p, float k) {
	float s = n3(p * 9.0) * 0.6 + n3(p * 27.0) * 0.3 + n3(p * 80.0) * 0.1;
	float ch = smoothstep(k, k + 0.06, s);
	float edge = smoothstep(k - 0.03, k, s) * (1.0 - smoothstep(k + 0.01, k + 0.05, s));
	return vec2(ch, edge);
}

$CLOTH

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
		c = mix(c, c * vec3(0.8, 0.7, 0.66), 0.4 * smoothstep(1.07, 1.1, ax));
		rough = 0.5;
		spec = 0.4;
	} else if (part < 1.5) {
		bool shell = vc.a > 0.9 && vc.a < 0.99;
		if (rp.y < HEM_Y && ax < 0.3 && !shell && vc.a > 0.9) {
			float m = hound(vec2(rp.x * 60.0, rp.y * 60.0));
			c = mix(trouser_col, tooth_col, m * 0.8);
			c = gk_cloth(c, nv, VIEW, 0.1);
			rough = 0.85;
			spec = 0.2;
		} else if (ax > CUFF_X + CUFF_W - 0.002) {
			c = skin_col * (0.985 + 0.03 * n3(rp * 140.0));
			rough = 0.5;
			spec = 0.4;
		} else {
			// charred black twill, ashy where it has scorched, the faintest ember glow in a scorch's burnt edge
			float tw = 0.5 + 0.5 * sin((rp.x + rp.y - rp.z) * 1300.0);
			tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth((rp.x + rp.y - rp.z) * 1300.0) / 3.0));
			c = jacket_col * (0.9 + 0.2 * tw);
			c = mix(c, jacket_hi_col, smoothstep(0.55, 0.85, n3(rp * 30.0)) * 0.4);
			vec2 sc = scorch(rp + vec3(1.3, 0.0, 0.0), 0.74);
			c = mix(c, ash_col * 0.45, sc.y * 0.4);
			c = mix(c, vec3(0.03, 0.025, 0.02), sc.x * 0.8);
			emit += L(ember_col) * sc.y * 0.08;
			if (rp.z > 0.0 && ax < 0.3) {
				float ex = rp.x - (PANEL_X - 0.034 * smoothstep(1.8, 1.868, rp.y));
				c *= 1.0 - 0.3 * smoothstep(0.012, 0.0, -ex) * step(ex, 0.0);
			}
			// (Dec 14) the seams, each a pressed line with a row of ember-red stitches beside it: down his front and back
			// either side, the side seams, over each shoulder; the sleeve set in round the armhole, a crease in the elbow
			if (ax < 0.3) {
				float px = 0.11 - 0.012 * smoothstep(1.5, 1.4, rp.y) * smoothstep(1.2, 1.35, rp.y);
				float ps = (ax - px) * step(rp.y, 1.86);
				float ang = atan(rp.x, rp.z);
				float sd = abs(abs(ang) - 1.5708) * 0.15;
				float sh = (rp.y - (1.876 - 0.45 * max(ax - 0.07, 0.0))) * step(0.07, ax);
				float seam = min(abs(ps) * step(0.02, abs(rp.z)), min(sd, abs(sh)));
				c *= 1.0 - 0.35 * lin(seam, 0.0009);
				c = mix(c, piping_col * 0.75, gk_stitch(seam - 0.003, rp.y + rp.x, 0.0005, 0.005) * 0.55);
			} else {
				float arm = (ax - 0.262) * step(ax, 0.35);
				c *= 1.0 - 0.35 * lin(arm, 0.0009);
				c = mix(c, piping_col * 0.75, gk_stitch(arm - 0.003, rp.y + rp.z, 0.0005, 0.005) * 0.55);
				float ex = ax - 0.629;
				c *= 1.0 - 0.15 * gk_crease(ex - (rp.y - 1.82) * 0.3, 0.006) * smoothstep(-0.02, 0.03, rp.z) * exp(-pow(abs(ex / 0.05), 2.0));
			}
			if (shell) {
				// the hem's turn: a pressed line a finger's width up, piped, stitched
				c = mix(c, piping_col, lin(rp.y - (HEM_Y + 0.004), 0.0016) * 0.85);
				c = mix(c, piping_col * 0.75, gk_stitch(rp.y - (HEM_Y + 0.014), rp.x + rp.z, 0.0005, 0.005) * 0.55);
			}
			if (!FRONT_FACING) { c *= 0.55; }
			c = gk_cloth(c, nv, VIEW, 0.45);
			rough = 0.8;
			spec = 0.22;
		}
	} else if (part < 2.5) {
		c = jacket_col * (0.92 + 0.12 * n3(rp * 500.0));
		rough = 0.75;
		spec = 0.25;
		if (vc.a > 0.9) {
			c = mix(c, piping_col, smoothstep(1.919, 1.923, rp.y));
		} else if (vc.a > 0.65 && vc.a < 0.75) {
			// (Dec 14) the sleeve's pocket: stitched round in ember red, piped along its open top
			float e = min(min(UV.x, 1.0 - UV.x) * 0.032, (1.0 - UV.y) * 0.1);
			c = mix(c, piping_col * 0.75, gk_stitch(e - 0.003, UV.x * 0.032 + UV.y * 0.1, 0.0005, 0.005) * 0.6);
			c = mix(c, piping_col, lin(UV.y * 0.1 - 0.0015, 0.0012));
		} else if (vc.a > 0.7) {
			c = mix(c, piping_col, 0.85);
			rough = 0.6;
		} else if (vc.a > 0.4) {
			c = mix(c, piping_col, lin(ax - (CUFF_X + CUFF_W - 0.004), 0.003));
			c = mix(c, piping_col * 0.75, gk_stitch(ax - (CUFF_X + 0.004), rp.y + rp.z, 0.0005, 0.005) * 0.55);
		}
		c = gk_cloth(c, normalize(NORMAL), VIEW, 0.4);
	} else if (part < 3.5) {
		// buttons: dull black, a red ring round each
		vec3 nrm = normalize(NORMAL);
		c = vec3(0.06, 0.05, 0.05) * (0.85 + 0.3 * n3(rp * 3000.0));
		rough = 0.45;
		spec = 0.5;
		float rim = smoothstep(0.5, 0.25, abs(dot(nrm, normalize(VIEW))));
		c = mix(c, piping_col * 0.8, rim * 0.6);
	} else if (part < 4.5) {
		// the scorched apron: heavy canvas, sooty, darker toward a ragged burnt hem; burnt right through in places
		vec3 q = rp;
		float wv = n3(vec3(q.x * 700.0, q.y * 220.0, q.z * 700.0));
		wv = mix(wv, 0.5, smoothstep(0.3, 1.0, length(fwidth(q)) * 700.0));
		c = apron_col * (0.88 + 0.16 * wv);
		c = mix(c, apron_dark_col, smoothstep(0.5, 0.8, n3(q * 14.0)) * 0.5);
		// the hem's ragged burn (holes eaten up into it) and three burn holes
		float rag = APRON_HEM + 0.012 + 0.03 * n3(vec3(atan(q.x, q.z) * 9.0, 0.0, 1.0)) + 0.012 * n3(vec3(atan(q.x, q.z) * 40.0, 2.0, 2.0));
		float hole = rag - q.y;
		vec3 hc[3] = vec3[3](vec3(0.09, 0.82, 0.0), vec3(-0.12, 1.02, 0.0), vec3(0.03, 0.7, 0.0));
		float hr[3] = float[3](0.016, 0.011, 0.009);
		for (int k = 0; k < (q.z > 0.0 ? 3 : 0); k++) {
			vec2 d = vec2(q.x - hc[k].x, q.y - hc[k].y);
			float wob = 1.0 + 0.3 * (n3(vec3(atan(d.y, d.x) * 2.0, float(k) * 7.0, 0.0)) - 0.5);
			hole = max(hole, hr[k] * wob - length(d));
		}
		if (hole > 0.0) { discard; }
		float burnt = smoothstep(-0.018, 0.0, hole);
		c = mix(c, char_col, burnt);
		emit += L(ember_col) * smoothstep(-0.006, 0.0, hole) * 0.3;
		if (!FRONT_FACING) { c *= 0.7; }
		c = gk_cloth(c, nv, VIEW, 0.1);
		rough = 0.88;
		spec = 0.15;
	} else if (part < 5.5) {
		c = string_col * (0.9 + 0.15 * n3(rp * 600.0));
		rough = 0.85;
		spec = 0.2;
	} else if (part < 6.5) {
		// (Dec 14) the houndstooth bigger (it read as plain dark at any distance), seams down both sides, cloth shading
		float m = hound(vec2(UV.x * 28.0, rp.y * 60.0));
		c = mix(trouser_col, tooth_col, m * 0.8);
		c *= 0.92 + 0.1 * n3(rp * 300.0);
		float sd = min(abs(UV.x - 0.25), abs(UV.x - 0.75)) * 0.45;
		c *= 1.0 - 0.3 * lin(sd, 0.0008);
		c = gk_cloth(c, nv, VIEW, 0.15);
		rough = 0.85;
		spec = 0.2;
	} else if (part < 7.5) {
		if (vc.a > 0.75) {
			c = clog_col * (0.9 + 0.15 * n3(rp * 400.0));
			rough = 0.3;
			spec = 0.5;
		} else {
			c = sole_col * (0.85 + 0.2 * n3(rp * vec3(200.0, 900.0, 200.0)));
			rough = 0.9;
			spec = 0.15;
		}
	} else if (part < 8.5) {
		// the oven mitt: quilted in diamonds, singed black at the end
		vec2 qd = vec2(rp.x * 160.0 + rp.z * 160.0, rp.x * 160.0 - rp.z * 160.0 + rp.y * 160.0);
		vec2 g = abs(fract(qd) - 0.5);
		float seam = smoothstep(0.42, 0.5, max(g.x, g.y));
		seam = mix(seam, 0.2, smoothstep(0.3, 1.0, length(fwidth(qd))));
		c = mitt_col * (0.95 + 0.1 * n3(rp * 400.0));
		c = mix(c, mitt_dark_col, seam * 0.6);
		if (vc.a > 0.75) {
			float sg = smoothstep(1.05, 1.13, ax) * (0.6 + 0.4 * n3(rp * 80.0));
			c = mix(c, char_col, sg);
		}
		rough = 0.9;
		spec = 0.15;
	} else if (part < 9.5) {
		if (vc.a > 0.75) {
			// the blade: brushed steel, darker toward the spine, a bright ground edge, a hanging hole near the spine
			float br = n3(vec3(rp.x * 30.0, rp.y * 2000.0, rp.z * 30.0));
			br = mix(br, 0.5, smoothstep(0.3, 1.0, fwidth(rp.y * 2000.0) / 3.0));
			c = mix(steel_dark_col, steel_col, 0.6 + 0.3 * br);
			c = mix(c, vec3(0.92), smoothstep(0.08, 0.0, UV.y) * 0.6);
			vec2 hq = vec2(UV.x - 0.85, (UV.y - 0.82) * 0.66);
			c = mix(c, vec3(0.02), 1.0 - smoothstep(0.035, 0.045, length(hq)));
			metal = 0.85;
			rough = 0.32;
			spec = 0.6;
		} else {
			c = steel_col;
			metal = 0.9;
			rough = 0.25;
			spec = 0.6;
		}
	} else if (part < 10.5) {
		float gr = n3(vec3(rp.x * 40.0, rp.y * 400.0, rp.z * 40.0));
		gr = mix(gr, 0.5, smoothstep(0.3, 1.0, fwidth(rp.y * 400.0) / 3.0));
		c = wood_col * (0.75 + 0.45 * gr);
		rough = 0.5;
		spec = 0.35;
	} else if (part < 11.5) {
		// (Dec 14) the towel: soft terry gone grey with soot, two ember-red bands across its end, a scorched corner
		float tr = n3(rp * 1800.0);
		tr = mix(tr, 0.5, smoothstep(0.3, 1.0, length(fwidth(rp)) * 1800.0));
		c = towel_col * (0.84 + 0.18 * tr);
		c = mix(c, apron_dark_col, smoothstep(0.45, 0.8, n3(rp * 20.0)) * 0.35);
		c = mix(c, piping_col, max(lin(UV.y - 0.8, 0.018), lin(UV.y - 0.87, 0.009)) * 0.9);
		vec2 sc = scorch(rp + vec3(0.4, 0.0, 0.0), 0.7);
		c = mix(c, char_col, sc.x * 0.85 * smoothstep(0.6, 0.9, UV.y));
		c = gk_cloth(c, nv, VIEW, 0.05);
		rough = 0.95;
		spec = 0.15;
	} else {
		if (vc.a > 0.75) {
			// the neckerchief: rag-red cotton, a faint twill, soot in its folds
			float tw = 0.5 + 0.5 * sin((rp.x - rp.y) * 1600.0);
			tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth((rp.x - rp.y) * 1600.0) / 3.0));
			c = scarf_col * (0.9 + 0.1 * tw);
			c = gk_cloth(c, nv, VIEW, 0.3);
			rough = 0.65;
		} else {
			// the basting brush's bristles: singed, dark at the tips
			c = mix(towel_col * 0.8, char_col, smoothstep(0.4, 0.95, UV.y));
			rough = 0.9;
		}
	}
	ALBEDO = L(clamp(c, 0.0, 1.0));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emit;
}
"""
