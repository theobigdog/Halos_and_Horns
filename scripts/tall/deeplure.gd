# The DEEP LURE (the surprise pair's demon): an abyssal siren, anglerfish meets jellyfish. Beautiful first, unsettling
# second, playful third. deeplure_head.gd is her face and hair; this is everything else:
#   - a dark abyss-navy bodice of fine iridescent scales with a sweetheart top piped in coral, its seams traced by
#     photophores that glow cyan in one SLOW wave travelling down her (and out along her arms): never blinking together;
#   - bare deep-teal shoulders with a few bioluminescent freckles, a lateral line of tiny lights along each arm;
#   - pearls: a choker with a drop and a coral-capped teardrop pearl swinging under it, pearl strands over her shoulders,
#     a pearl belt with a spray of coral at her left hip, a coral brooch in the sweetheart's V, pearl bracelets;
#   - translucent fin membranes on her forearms (coral to teal, spined like a lionfish), fluttering a little;
#   - a layered jellyfish-bell skirt, translucent pearl-violet, that breathes (a slow pulse swelling toward the hem),
#     radial canals glowing with the same travelling lights, a glowing rim; frilly tentacle ribbons and fine beaded
#     threads trailing from under it, swaying;
#   - sheer indigo stockings with a back seam of lights; pearly fin slippers on coral heels, a translucent fan fin at
#     each heel and ankle;
#   - crown: an anglerfish lure arching from her forehead over her head, dangling a glowing, pulsing bulb in front of
#     her brow (it sways and the bulb swings), and two small fin-crests at her temples;
#   - wings: lionfish fin wings, long separate striped spines with banded translucent membranes between, in span
#     sections (Arm, Forearm, Hand) for the articulated wing system.
# Her body is tall_figure.gd's hourglass (F). Everything is built in model space at rest (tall_kit.gd: +Z her front,
# +X her left, the T-pose) and skinned by a Bag; the rigid bits that move (the pendant, the lure) are moved in
# BITS_SHADER's vertex() by TIME, the translucent veils (VEIL_SHADER: the bell, ribbons, fins, membranes) see what is
# behind them through the screen texture (one surface deep, so they never sort wrongly). No particles, no instance
# uniforms, no script per frame.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")
const NAME := "DeepLure"
const LABEL := "Deep Lure"
const ROLE := "demon"
const CROWN := "anglers_lure"
const CROWN_LABEL := "Angler's Lure"
const LURE_LIFT := 0.075     # bulb lift on a head without ANCHORS (Vesper)

const HEAD_SCRIPT := "res://scripts/tall/deeplure_head.gd"
const STAND_IN := "res://scripts/tall/treetopper.gd"   # (a head until hers is there)

# Colours as seen (the shaders turn them linear).
const PALETTE := {
	"skin": "#3f8fab",
	"abyss": "#1a2860", "abyss_deep": "#070b26", "scale_hi": "#4f7fd0", "teal": "#2fc4bd", "violet": "#8a6ae6",
	"glow": "#8afcff", "glow_deep": "#1fc8e0",
	"jelly": "#dccdf7", "jelly_deep": "#6f55c0", "rim": "#a8f6ff",
	"pearl": "#f5f0ea", "pearl_pink": "#f7d2dd",
	"coral": "#ff7f8f", "coral_deep": "#d9475f",
	"stocking": "#141c48", "sole": "#0b0d1c",
	"indigo": "#2c2c86", "cream": "#f7ead9",
	"bulb": "#e8ffff",
}

# Body parts (CUSTOM0.w, BODY_SHADER)
const P_SKIN := 0.0
const P_TORSO := 1.0      # skin above the neckline, the scaled bodice, the bodysuit under the skirt
const P_CORAL := 2.0
const P_PEARL := 3.0
const P_LEG := 4.0        # sheer stockings
const P_SHOE := 5.0
const P_SPINE := 6.0      # fin spines (banded)
const P_BAND := 7.0       # the satin waistband
# Veils (VEIL_SHADER)
const V_BELL := 0.0       # the upper bell
const V_BELL2 := 1.0      # the long frilled under-bell
const V_RIBBON := 2.0
const V_THREAD := 3.0
const V_FIN := 4.0        # forearm, shoe and crest fins
const V_WING := 5.0       # the lionfish wing membranes
# Bits (BITS_SHADER)
const B_PEARL := 0.0
const B_CORAL := 1.0
const B_STALK := 2.0
const B_BULB := 3.0
const B_RAY := 4.0        # striped spines (wings, crests)
const B_GLOW := 5.0       # little glowing beads
const B_FLESH := 6.0
# Bits' motions (UV2.y's whole part)
const M_STILL := 0
const M_SWING := 1        # a pendulum about its pivot (UV.xy, UV2.x), COLOR.a how much
const M_STALK := 2        # the lure's stalk: sways more toward its tip (COLOR.a = along)
const M_BULB := 3         # the bulb: rides the stalk's tip and swings from it

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func _head():
	if not ResourceLoader.exists(HEAD_SCRIPT):
		return null
	var h = load(HEAD_SCRIPT)
	if h == null or not (h as Script).can_instantiate():
		return null
	return h


static func _skin(skin_hex: String) -> String:
	# (one skin for body and head: the head is handed this same colour in add())
	if skin_hex != "":
		return skin_hex
	return str(PALETTE["skin"])


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	_figure()
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


# Her figure (Sara, S5: a fuller bust, a little cleavage showing): a D cup; the bodice's cloth (BRIDGE 1) spans her
# bust and opens above the sweetheart's point (1.672, _neck_line) to a soft cleavage line.
static func _figure() -> void:
	F.use_cup(F.CUP_D)
	F.use_open(1.672, 0.15, 1.0, _front_line, SPAN)


# Her sweetheart in front, as the figure's neckline. Its two cups each hold their own round (SPAN: the cloth only
# bridges her cleavage between them, straight across from SPAN out each side, not from the fullest of each).
const SPAN := 0.03
static func _front_line(ax: float) -> float:
	return _neck_line(ax, 0.1)


# Sara, Dec 13: "All demons should have tails." An eel's tail from the small of her back above the bell skirt, arching out over it and down: abyss navy
# going teal, glossy, a violet fin along its top and a coral fluke on its end with a faint glow.
const DEMON_TAIL := {
	"pts": [Vector3(0, 1.37, -0.115), Vector3(0, 1.36, -0.2), Vector3(-0.01, 1.3, -0.33), Vector3(-0.04, 1.18, -0.45), Vector3(-0.09, 1.02, -0.53), Vector3(-0.16, 0.9, -0.57), Vector3(-0.24, 0.86, -0.57), Vector3(-0.3, 0.9, -0.53)],
	"r": [[0.0, 0.03], [0.2, 0.026], [1.0, 0.008]],
	"flat": 0.75,
	"sides": 9,
	"n": 40,
	"part": DT.P_GLOSS,
	"col": "#1a2860",
	"col2": "#2fc4bd",
	"grad": [0.35, 1.0],
	"under": "#4f7fd0",
	"fin": [0.25, 0.92, 0.04, "#8a6ae6", DT.P_GLOSS, 0.12],
	"tip": ["fluke", 0.09, "#ff7f8f", DT.P_GLOSS, 0.25],
}


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var tail := DT.Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var skin := _skin(skin_hex)
	match slot:
		"head":
			var head = _head()
			if head != null:
				head.add(sk, role, {"skin": skin})
			else:
				load(STAND_IN).add(sk, "head", role, skin_hex)
		"upper":
			var nk := _neck_table()
			K.put(sk, "DeepLure_Body", _body_mesh(), body_mat(skin))
			K.put(sk, "DeepLure_Neck", _choker_mesh(nk), body_mat(skin))
			K.put(sk, "DeepLure_Fins", _fin_mesh(), veil_mat())
			K.hang(sk, "chest", "DeepLure_Pendant", _pendant_mesh(nk), bits_mat())
		"lower":
			DT.put(sk, "DeepLure_Tail", DEMON_TAIL, tail)
			K.put(sk, "DeepLure_Legs", _legs_mesh(), body_mat(skin))
			K.put(sk, "DeepLure_Bell", _bell_mesh(), veil_mat())
			K.put(sk, "DeepLure_Ribbons", _ribbon_mesh(), veil_mat())
			K.put(sk, "DeepLure_ShoeFins", _shoe_fin_mesh(), veil_mat())


# Her head's points in head-bone space (crowns sit on it).
static func hull() -> PackedVector3Array:
	var h = _head()
	if h != null:
		return h.hull()
	return load(STAND_IN).hull()


# Her head's neck ([y, radius] rows, sara_head.gd's convention), so the choker fits whichever head she wears.
static func _neck_table() -> Array:
	var h = _head()
	if h != null:
		var consts: Dictionary = (h as Script).get_script_constant_map()
		if consts.has("NECK"):
			return consts["NECK"]
	return F.NECK


# ---------------- small tools ----------------

static func _rigid(_p: Vector3) -> Dictionary:
	return {"hips": 1.0}


static func _const_w(_p: Vector3, w: Dictionary) -> Dictionary:
	return w


static func _pearl(b, c: Vector3, r: float, lat := 3, lon := 6) -> void:
	b.group()
	b.blob(c, lat, lon, func(d: Vector3) -> Vector3: return d * r)


# Pearls strung along a path (dense points), `r` each, touching.
static func _pearl_string(b, path: Array, r: float, gap := 0.0008, lat := 3, lon := 6) -> void:
	var along := [0.0]
	for i in range(1, path.size()):
		along.append(float(along[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	var total: float = along[-1]
	var step := 2.0 * r + gap
	var n := maxi(int(total / step), 1)
	var k := 0
	for pi in n + 1:
		var s := minf(float(pi) * total / n, total)
		while k < path.size() - 2 and float(along[k + 1]) < s:
			k += 1
		var f := (s - float(along[k])) / maxf(float(along[k + 1]) - float(along[k]), 1e-6)
		_pearl(b, (path[k] as Vector3).lerp(path[k + 1], f), r, lat, lon)


# The vertices from `start` on: their COLOR alpha from a function of the vertex index.
static func _alpha(b, start: int, fn: Callable) -> void:
	var col: PackedColorArray = b.col
	for i in range(start, b.v.size()):
		var c := col[i]
		c.a = float(fn.call(i))
		col[i] = c
	b.col = col


static func _set_uv2(b, start: int, fn: Callable) -> void:
	var u2: PackedVector2Array = b.uv2
	for i in range(start, b.v.size()):
		u2[i] = fn.call(i)
	b.uv2 = u2


# Marks the vertices from `start` on as moving in BITS_SHADER (pivot in UV / UV2.x for the swinging kinds).
static func _mode(b, start: int, mode: int, piv := Vector3.ZERO, phase := 0.0) -> void:
	var uv: PackedVector2Array = b.uv
	var uv2: PackedVector2Array = b.uv2
	for i in range(start, b.v.size()):
		if mode == M_SWING or mode == M_BULB:
			uv[i] = Vector2(piv.x, piv.y)
			uv2[i] = Vector2(piv.z, float(mode) + clampf(phase, 0.0, 0.99))
		else:
			uv2[i] = Vector2(uv2[i].x, float(mode) + clampf(phase, 0.0, 0.99))
	b.uv = uv
	b.uv2 = uv2


# A ring round c in the plane of ax and ay: radius R1 along ax, R2 along ay, wire r.
static func _ring(b, c: Vector3, ax: Vector3, ay: Vector3, R1: float, R2: float, r: float, n := 10, m := 4) -> void:
	var nrm := ax.cross(ay).normalized()
	var rows := []
	for i in n + 1:
		var a := TAU * float(i % n) / n
		var q := c + ax * cos(a) * R1 + ay * sin(a) * R2
		var d := (q - c).normalized()
		var row := []
		for j in m:
			var bb := TAU * float(j) / m
			row.append(q + d * cos(bb) * r + nrm * sin(bb) * r)
		rows.append(row)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - c
		var phi := atan2(f.dot(ay) / R2, f.dot(ax) / R1)
		return p - (c + ax * cos(phi) * R1 + ay * sin(phi) * R2), true)


# A branching sprig of coral from `base` toward `dir` (`size` long), knobbly tips. Deterministic from `seed`.
static func _coral(b, base: Vector3, dir: Vector3, side: Vector3, size: float, seed: float, depth := 2) -> void:
	var d := dir.normalized()
	var s := (side - d * side.dot(d)).normalized()
	var up := d.cross(s).normalized()
	var bend := s * (K.hash1(seed) - 0.5) * 0.5 + up * (K.hash1(seed + 3.0) - 0.5) * 0.3
	var tip := base + (d + bend).normalized() * size
	var mid := base.lerp(tip, 0.5) + s * size * 0.08 * (K.hash1(seed + 7.0) - 0.5)
	var r0 := size * 0.11
	b.group()
	b.round_tube(K.spline([base, mid, tip], 3), up, 5, func(t: float) -> float: return lerpf(r0, r0 * 0.55, t), false)
	b.group()
	b.blob(tip, 3, 5, func(q: Vector3) -> Vector3: return q * r0 * 0.75)
	if depth > 0:
		for k in 2:
			var sg := -1.0 if k == 0 else 1.0
			var f := 0.4 + 0.3 * K.hash1(seed + k * 11.0)
			var from := base.lerp(tip, f)
			var nd := (d * 0.8 + s * sg * 0.75 + up * (K.hash1(seed + k * 5.0) - 0.5) * 0.4).normalized()
			_coral(b, from, nd, s, size * (0.55 + 0.15 * K.hash1(seed + k * 2.0)), seed * 1.7 + k * 13.0 + 1.0, depth - 1)


# A fan of fin rays with membrane panels between them. `vb` gets the membrane (veil, V_FIN unless given), `sb` the
# spines (painted `spine_part`, alpha = along). roots / tips: the rays (in order round the fan). The membrane reaches
# `reach` of each ray, dipping in a scallop between them; UV = (along the rays, panel + across), COLOR.r = 1 at its edge,
# COLOR.a = how much it flutters.
static func _fan(vb, sb, roots: Array, tips: Array, reach: float, spine_r: float, spine_part: float, rows := 6, cols := 5,
		vpart := V_FIN, bow := Vector3.ZERO, beads := false) -> void:
	var n := roots.size()
	var paths := []
	for i in n:
		var r0: Vector3 = roots[i]
		var t0: Vector3 = tips[i]
		var mid := r0.lerp(t0, 0.5) + bow * r0.distance_to(t0) * 0.06
		paths.append(K.spline([r0, mid, t0], 6))
	# the spines
	if sb != null:
		for i in n:
			sb.group()
			sb.paint(Color(1, 1, 1, 1), spine_part)
			sb.round_tube(paths[i], bow if bow != Vector3.ZERO else Vector3.UP, 5, func(t: float) -> float: return spine_r * lerpf(1.0, 0.3, t))
			if beads:
				sb.paint(Color(1, 1, 1, 1), B_GLOW)
				var tp: Vector3 = (paths[i] as Array)[-1]
				sb.group()
				sb.blob(tp, 3, 5, func(q: Vector3) -> Vector3: return q * spine_r * 1.5)
	# the membranes
	for i in n - 1:
		vb.group()
		var grid := []
		var uvs := []
		var start: int = vb.v.size()
		for r in rows + 1:
			var u := float(r) / rows
			var row := []
			var urow := []
			for c in cols + 1:
				var v := float(c) / cols
				var e := reach * (1.0 - 0.28 * pow(sin(PI * v), 0.8))
				var pa := _along(paths[i], u * e)
				var pb := _along(paths[i + 1], u * e)
				var p := pa.lerp(pb, v)
				if bow != Vector3.ZERO:
					p += bow * 0.015 * sin(PI * v) * u * pa.distance_to(pb) * 4.0
				row.append(p)
				urow.append(Vector2(u * e, float(i) + v * 0.999))
			grid.append(row)
			uvs.append(urow)
		var c0: Vector3 = roots[i]
		var nrm := ((tips[i] as Vector3) - c0).cross((tips[i + 1] as Vector3) - c0).normalized()
		vb.paint(Color(0, 0, 0, 0), vpart)
		vb.grid(grid, func(_p: Vector3) -> Vector3: return nrm, false, uvs)
		var uvp: PackedVector2Array = vb.uv
		var col: PackedColorArray = vb.col
		for k in range(start, vb.v.size()):
			var row_i := (k - start) / (cols + 1)
			var uu := float(row_i) / rows
			var vv := float((k - start) % (cols + 1)) / cols
			col[k] = Color(uu, 0.0, 0.0, uu * sin(PI * vv))
		vb.col = col
		vb.uv = uvp


# A point a fraction `f` along a polyline.
static func _along(pts: Array, f: float) -> Vector3:
	var x := clampf(f, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(x), pts.size() - 2)
	return (pts[i] as Vector3).lerp(pts[i + 1], x - i)


# ---------------- the figure (tall_figure.gd's hourglass) ----------------

const BRIDGE := 1.0
const BELT_Y := 1.41


# The bodice's top (BODY_SHADER draws the same line): a sweetheart over the bust in front, straight across the back.
static func _neck_line(x: float, z: float) -> float:
	var ax := absf(x)
	var front := smoothstep(-0.03, 0.05, z)
	var nf: float
	if ax < 0.085:
		var t := ax / 0.085
		nf = 1.672 + 0.048 * sqrt(maxf(1.0 - (1.0 - t) * (1.0 - t), 0.0))
	else:
		nf = 1.72 - 0.014 * smoothstep(0.085, 0.17, ax)
	return lerpf(1.685, nf, front)


# The neckline all round her, `d` out from the cloth (from her left, round by the front).
static func _neckline_loop(d: float, n := 128) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		var p0 := F.torso_point(1.7, a, BRIDGE)
		var y := _neck_line(p0.x, p0.z)
		var p1 := F.torso_point(y, a, BRIDGE)
		y = _neck_line(p1.x, p1.z)
		out.append(F.torso_out(y, a, d, BRIDGE))
	return out


# A point on the torso's cloth at (x, y), on her front or her back, `d` out.
static func _on_torso(x: float, y: float, front: bool, d: float) -> Vector3:
	if front:
		return F.torso_front(y, x, d, BRIDGE)
	return F.torso_out(y, F.back_a(y, x), d, BRIDGE)


# The arm's weights for things standing off it (fins, bracelets): the skin's own rule at the arm's middle there.
static func _arm_w(p: Vector3, side: float) -> Dictionary:
	return F.body_weights(F.arm_center(side, clampf(absf(p.x), 0.3, 0.975)))


static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the torso, one piece: BODY_SHADER paints her skin above the neckline, the bodice and the bodysuit under the skirt
	b.paint(Color(PALETTE["abyss"]), P_TORSO)
	F.torso(b, 36, BRIDGE)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["skin"]), P_SKIN)
		F.arm(b, side, P_TORSO)    # (its root is the torso's: skin above the neckline, the bodice round the armpit)
		b.group()
		F.hand(b, side)
	# coral piping round the bodice's top
	b.group()
	b.paint(Color(PALETTE["coral"]), P_CORAL)
	var loop := _neckline_loop(0.0028)
	loop.append(loop[0])
	b.sweep(loop, Vector3.UP, 5, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 5.0
		return Vector2(cos(a), sin(a)) * 0.0034, false)
	# seed pearls along the sweetheart, one at each scallop of the piping
	b.paint(Color(PALETTE["pearl"]), P_PEARL)
	for k in 9:
		var x := lerpf(-0.15, 0.15, float(k) / 8.0)
		if absf(x) < 0.01:
			continue
		var y := _neck_line(x, 0.1) - 0.0005
		_pearl(b, F.torso_front(y, x, 0.0085, BRIDGE), 0.0042, 3, 6)
	# the brooch in the sweetheart's V: a pearl in a little sprig of coral
	var vpt := F.torso_front(1.664, 0.0, 0.006, BRIDGE)
	b.paint(Color(PALETTE["coral"]), P_CORAL)
	for k in 4:
		var a := [-2.4, -0.75, 0.75, 2.4][k] as float
		var dir := Vector3(sin(a) * 0.9, cos(a) * 0.6 - 0.25, 0.25)
		_coral(b, vpt + Vector3(0, -0.004, 0), dir, Vector3.RIGHT, 0.024, 3.0 + k * 1.7, 1)
	b.paint(Color(PALETTE["pearl"]), P_PEARL)
	_pearl(b, vpt + Vector3(0, 0.0, 0.009), 0.0095, 5, 10)
	# pearl strands over her shoulders, from the bodice's top in front to its top behind
	for side: float in [-1.0, 1.0]:
		var pts := []
		for e in [[0.104, 1.714], [0.113, 1.77], [0.123, 1.83], [0.131, 1.873]]:
			pts.append(_on_torso(float(e[0]) * side, float(e[1]), true, 0.0062))
		pts.append(Vector3(0.137 * side, 1.903, -0.008))
		for e in [[0.131, 1.873], [0.12, 1.8], [0.11, 1.73], [0.104, 1.69]]:
			pts.append(_on_torso(float(e[0]) * side, float(e[1]), false, 0.0062))
		_pearl_string(b, K.spline(pts, 60), 0.0055, 0.0007, 3, 5)
	# the waistband: deep indigo satin over the skirt's top, a row of pearls along it
	b.group()
	b.paint(Color(PALETTE["indigo"]), P_BAND)
	var band := []
	for e in [[-0.02, 0.008], [-0.017, 0.0125], [0.017, 0.0125], [0.02, 0.008]]:
		band.append(F.torso_ring(BELT_Y + float(e[0]), 56, float(e[1]), BRIDGE))
	b.tube(band, false)
	b.paint(Color(PALETTE["pearl"]), P_PEARL)
	var belt: Array = F.torso_ring(BELT_Y, 96, 0.0125 + 0.0075, BRIDGE)
	belt.append(belt[0])
	_pearl_string(b, belt, 0.0078, 0.0012, 3, 5)
	# a spray of coral at her left hip, over the belt, pearls clustered at its foot
	var th := 0.62
	var hp := F.torso_th(BELT_Y - 0.004, th, 0.024, BRIDGE)
	var hn := F.torso_normal(BELT_Y, PI * 0.5 - th, BRIDGE)
	var hs := Vector3(cos(th), 0.0, -sin(th))
	b.paint(Color(PALETTE["coral"]), P_CORAL)
	_coral(b, hp, hn * 0.55 + Vector3.DOWN * 0.7 + hs * 0.25, hs, 0.06, 21.0, 2)
	_coral(b, hp + hs * 0.012, hn * 0.5 + Vector3.UP * 0.55 + hs * 0.5, hs, 0.042, 34.0, 2)
	_coral(b, hp - hs * 0.012, hn * 0.6 + Vector3.DOWN * 0.3 - hs * 0.6, hs, 0.04, 47.0, 1)
	b.paint(Color(PALETTE["pearl"]), P_PEARL)
	for e in [[0.0, 0.0, 0.0105], [0.016, -0.008, 0.0075], [-0.013, 0.01, 0.007], [0.004, 0.017, 0.0055]]:
		_pearl(b, hp + hn * 0.008 + hs * float(e[0]) + Vector3.UP * float(e[1]), float(e[2]), 4, 8)
	# the arms: fin spines along the back of each forearm, a pearl bracelet at each wrist
	for side: float in [-1.0, 1.0]:
		b.use(_arm_w.bind(side))
		var fr := _forearm_fin(side)
		b.paint(Color(PALETTE["coral"]), P_SPINE)
		for i in (fr[0] as Array).size():
			var r0: Vector3 = fr[0][i]
			var t0: Vector3 = fr[1][i]
			var mid := r0.lerp(t0, 0.5) + Vector3(0, 0.003, 0)
			b.group()
			b.round_tube(K.spline([r0, mid, t0], 6), Vector3.UP, 5, func(t: float) -> float: return 0.0027 * lerpf(1.0, 0.3, t))
		b.paint(Color(PALETTE["pearl"]), P_PEARL)
		for j in 13:
			var phi := TAU * j / 13.0
			_pearl(b, F.arm_point(side, 0.952, phi, 0.0062), 0.0056, 3, 5)
		b.use(F.rule())
	_cache["body"] = F.true_normals(b, b.commit())
	return _cache["body"]


# The forearm fin's rays: [roots, tips], from the wrist back toward the elbow, rising from the outer edge of the
# forearm (its top in the rest pose: out to her side when her arms hang, so it reads from the front) and raking back.
static func _forearm_fin(side: float) -> Array:
	var roots := []
	var tips := []
	var lens := [0.078, 0.118, 0.142, 0.136, 0.108, 0.07]
	for i in 6:
		var f := float(i) / 5.0
		var x := lerpf(0.93, 0.665, f)
		var root := F.arm_point(side, x, -0.55, -0.002)
		var dir := Vector3(side * lerpf(0.3, -0.6, f), 0.85, -0.6).normalized()
		roots.append(root)
		tips.append(root + dir * float(lens[i]))
	return [roots, tips]


# The forearm fins' membranes (veil, skinned to the forearm).
static func _fin_mesh() -> ArrayMesh:
	if _cache.has("fins"):
		return _cache["fins"]
	var b := K.Bag.new()
	for side: float in [-1.0, 1.0]:
		b.use(_arm_w.bind(side))
		var fr := _forearm_fin(side)
		_fan(b, null, fr[0], fr[1], 0.86, 0.0, 0.0, 6, 5, V_FIN)
	_cache["fins"] = b.commit()
	return _cache["fins"]


# Her choker: a row of pearls round her neck, a short drop of pearls down to the pendant (which swings: _pendant_mesh).
const CHOKER_Y := 1.917


static func _neck_at(nk: Array, y: float) -> Vector3:
	# (the head's neck or the figure's sheath over it, whichever is outside)
	var r := maxf(K.curve(nk, y), F.neck_skin_r(y))
	return Vector3(r, F.neck_zc(y), r * 1.05)


static func _choker_mesh(nk: Array) -> ArrayMesh:
	var key := "choker_%d" % str(nk).hash()
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(PALETTE["pearl"]), P_PEARL)
	var pr := 0.0064
	var n := _neck_at(nk, CHOKER_Y)
	var ring := []
	for j in 61:
		var a := TAU * j / 60.0
		ring.append(Vector3(sin(a) * (n.x + pr + 0.0006), CHOKER_Y, n.y + cos(a) * (n.z + pr + 0.0006)))
	_pearl_string(b, ring, pr, 0.0006, 4, 7)
	# the drop: from under the choker's front down her breastbone
	var top := Vector3(0.0, CHOKER_Y - 0.013, n.y + n.z + 0.004)
	var pts := [top]
	for y in [1.89, 1.87, 1.85, 1.835]:
		pts.append(F.torso_front(float(y), 0.0, 0.0052, BRIDGE))
	_pearl_string(b, K.spline(pts, 20), 0.0042, 0.0006, 3, 6)
	_cache[key] = b.commit()
	return _cache[key]


# A point on her breastbone's line at least `clear` in front of the cloth at its height.
static func _off_chest(p: Vector3, clear: float) -> Vector3:
	return Vector3(p.x, p.y, maxf(p.z, F.torso_front(p.y, p.x, 0.0, BRIDGE).z + clear))


# The pendant under the drop: a coral cap and a teardrop pearl, swinging a little (rigid on the chest).
static func _pendant_mesh(nk: Array) -> ArrayMesh:
	var key := "pendant_%d" % str(nk).hash()
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(_rigid)
	var hook := F.torso_front(1.828, 0.0, 0.007, BRIDGE)
	var out := F.torso_normal(1.80, PI * 0.5, BRIDGE)
	b.paint(Color(PALETTE["coral"], 0.5), B_CORAL)
	_ring(b, hook + Vector3(0, -0.004, 0), Vector3.DOWN, Vector3.RIGHT, 0.0045, 0.0042, 0.0011, 10, 4)
	var cap := hook + Vector3(0, -0.012, 0) + out * 0.004
	# (the cap and the pearl kept clear of her chest, which comes forward under the collarbones: _off_chest)
	cap = _off_chest(cap, 0.0062 + 0.0015)
	b.group()
	b.blob(cap, 4, 8, func(d: Vector3) -> Vector3:
		var q := d * Vector3(0.0062, 0.0045, 0.0062)
		return q + Vector3(0, 0.002 * pow(maxf(d.y, 0.0), 2.0), 0))
	b.paint(Color(PALETTE["pearl"], 0.5), B_PEARL)
	var pc := _off_chest(cap + Vector3(0, -0.012, 0) + out * 0.002, 0.0085 + 0.002)
	b.group()
	b.blob(pc, 6, 10, func(d: Vector3) -> Vector3:
		# a teardrop, its point up into the cap
		var r := 0.0085 * (1.0 - 0.45 * pow(maxf(d.y, 0.0), 1.4))
		return Vector3(d.x * r, d.y * 0.0115, d.z * r))
	_mode(b, 0, M_SWING, hook, 0.3)
	_cache[key] = b.commit_rigid()
	return _cache[key]


# ---------------- lower: the jellyfish bell, ribbons, stockings, slippers ----------------

const SKIRT_TOP := 1.4
const T2_TOP := 1.36
const SLIT_Y := 1.25      # below this each half of the bell rides its own thigh (split at her front and back)


static func _back(th: float) -> float:
	return smoothstep(0.35, 0.95, absf(wrapf(th, -PI, PI)) / PI)


# The hem of a tier at th (0 her front, + toward her left): rounded lappets, a notch at her front and back middles.
static func _hem(tier: int, th: float) -> float:
	var bk := _back(th)
	if tier == 0:
		return lerpf(1.07, 0.995, bk) + 0.045 * (1.0 - sqrt(absf(sin(th * 6.0))))
	return lerpf(0.875, 0.8, bk) + 0.028 * (1.0 - sqrt(absf(sin(th * 10.0))))


# A point of a tier: v 0 at its top to 1 at its hem, th round her. It follows her waist and hips and below them flares
# out in a dome (the upper bell, its margin curling in a little) or a frilled cone (the under-bell).
static func _bell_pt(tier: int, v: float, th: float, inset := 0.0) -> Vector3:
	var top := SKIRT_TOP if tier == 0 else T2_TOP
	var y := lerpf(top, _hem(tier, th), v)
	var ys := maxf(y, F.HIP_Y)
	var a := PI * 0.5 - th
	var base := F.torso_point(ys, a, BRIDGE)
	var n := F.torso_normal(ys, a, BRIDGE)
	var dir := Vector3(n.x, 0.0, n.z).normalized()
	var bk := _back(th)
	var out: float
	if tier == 0:
		# (Ted, Dec 7: her hips "look a little wide": the bell stands out less at her sides, about as far behind)
		out = 0.009 + (0.06 + 0.065 * bk) * pow(sin(v * PI * 0.5), 1.3) - 0.016 * smoothstep(0.78, 1.0, v)
		out += 0.009 * pow(absf(sin(th * 6.0)), 2.0) * v
	else:
		out = 0.004 + (0.07 + 0.08 * bk) * pow(v, 1.15)
		out += 0.011 * sin(th * 26.0 + 0.8 * sin(th * 5.0)) * v * v
	out -= inset
	return Vector3(base.x, y, base.z) + dir * out


# Each half runs OV past her front middle (OVB past her back) under / over the other half, so at rest the bell reads
# closed; it parts only as a thigh comes forward.
const OV := 0.32
const OVB := 0.2


# The bell's weights by half (side +1 her left): the trunk above the slits, below them nearly all its own thigh; the
# part of a half that runs over the other half's side follows that thigh halfway.
static func _skirt_w(p: Vector3, side: float) -> Dictionary:
	var t := 0.88 * smoothstep(SLIT_Y, SLIT_Y - 0.09, p.y)
	var out := {}
	var u := side * atan2(p.x, p.z)
	if u < -PI * 0.5:
		u += TAU
	var own := minf(lerpf(0.5, 1.0, smoothstep(-OV, OV * 0.6, u)), lerpf(0.5, 1.0, smoothstep(-OVB, OVB * 0.6, PI - u)))
	if t * own > 0.0005:
		out["upperleg.l" if side > 0.0 else "upperleg.r"] = t * own
	if t * (1.0 - own) > 0.0005:
		out["upperleg.r" if side > 0.0 else "upperleg.l"] = t * (1.0 - own)
	var hips := smoothstep(1.33, 1.2, p.y)
	var chest := smoothstep(1.5, 1.64, p.y)
	var spine := maxf(1.0 - hips - chest, 0.0)
	for k in [["hips", hips], ["spine", spine], ["chest", chest]]:
		if float(k[1]) * (1.0 - t) > 0.0005:
			out[k[0]] = float(k[1]) * (1.0 - t)
	return out


static func _bell_mesh() -> ArrayMesh:
	if _cache.has("bell"):
		return _cache["bell"]
	var b := K.Bag.new()
	# the under-bell first (it is inside), then the upper bell
	for tier in [1, 0]:
		var rows := 16 if tier == 1 else 12
		var cols := 52 if tier == 1 else 36
		for side: float in [-1.0, 1.0]:
			b.use(_skirt_w.bind(side))
			b.group()
			b.paint(Color(PALETTE["jelly"]), V_BELL2 if tier == 1 else V_BELL)
			var start: int = b.v.size()
			var grid := []
			var uvs := []
			var uv2s := []
			for i in rows + 1:
				var v := pow(float(i) / rows, 0.85)
				var row := []
				var urow := []
				var u2row := []
				for j in cols + 1:
					var th := side * lerpf(-OV, PI + OVB, float(j) / cols)
					# her left half lies over her right where they overlap, a few mm apart
					var at := absf(th)
					var lay := maxf(1.0 - smoothstep(OV, OV + 0.35, at), smoothstep(PI - OVB - 0.3, PI - OVB, at))
					row.append(_bell_pt(tier, v, th, -side * 0.0035 * lay * smoothstep(0.0, 0.15, v)))
					urow.append(Vector2(float(j) / cols, v))
					u2row.append(Vector2(th, float(tier)))
				grid.append(row)
				uvs.append(urow)
				uv2s.append(u2row)
			b.grid(grid, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - 0.01), false, uvs, uv2s)
			_alpha(b, start, func(i: int) -> float: return b.uv[i].y)
	_cache["bell"] = b.commit()
	return _cache["bell"]


# Ribbons and threads: the bell's weights at the top, the thigh to the knee, then the shin (so a leg never meets one).
static func _rib_w(p: Vector3, side: float) -> Dictionary:
	var s := "l" if side > 0.0 else "r"
	var kn := smoothstep(0.72, 0.58, p.y)
	var t := 0.88 * (1.0 - kn)
	var out := {"upperleg." + s: t}
	if kn > 0.0005:
		out["lowerleg." + s] = kn
	if 0.12 * (1.0 - kn) > 0.0005:
		out["hips"] = 0.12 * (1.0 - kn)
	return out


# Frilly tentacle ribbons and fine beaded threads trailing from under the bell: each from just inside the under-bell's
# hem, drawing in toward her leg as it falls (never between her legs), swaying (VEIL_SHADER).
static func _ribbon_mesh() -> ArrayMesh:
	if _cache.has("ribbons"):
		return _cache["ribbons"]
	var b := K.Bag.new()
	for side: float in [-1.0, 1.0]:
		b.use(_rib_w.bind(side))
		for k in 9:
			var f := float(k) / 8.0
			var th := side * lerpf(0.42, 2.8, f)
			var thread := k % 2 == 1
			var seed := K.hash1(k * 3.7 + side * 5.1)
			var p0 := _bell_pt(1, 0.92, th, 0.012)
			var y1 := (0.3 - 0.1 * seed) if thread else (0.47 - 0.12 * seed - 0.06 * sin(PI * f))
			var lc0 := F.leg_center(side, p0.y)
			var d := Vector3(p0.x - lc0.x, 0.0, p0.z - lc0.z).normalized()
			var sd := Vector3.UP.cross(d).normalized()
			var pts := []
			for q in 6:
				var t := float(q) / 5.0
				var y := lerpf(p0.y, y1, t)
				var lc := F.leg_center(side, y)
				var near := lc + d * (F.leg_r(y) + (0.06 if not thread else 0.05))
				var e := smoothstep(0.0, 0.75, t)
				var p := Vector3(lerpf(p0.x, near.x, e), y, lerpf(p0.z, near.z, e))
				p += sd * 0.013 * sin(t * TAU * 1.3 + seed * TAU) * t
				pts.append(p)
			var path := K.spline(pts, 30 if not thread else 26)
			var cnt := path.size()
			var start: int = b.v.size()
			b.group()
			if thread:
				b.paint(Color(PALETTE["jelly"]), V_THREAD)
				b.round_tube(path, d, 4, func(t: float) -> float: return 0.0034 * lerpf(1.0, 0.45, t), true)
			else:
				b.paint(Color(PALETTE["jelly"]), V_RIBBON)
				var rows := []
				for i in cnt:
					var t := float(i) / (cnt - 1)
					var c: Vector3 = path[i]
					var w := 0.03 * (1.0 - 0.72 * t) + 0.004
					var ru := 0.0065 * sin(t * 44.0 + seed * 9.0) * (0.3 + 0.7 * t)
					rows.append([c - sd * w * 0.5 + d * ru, c, c + sd * w * 0.5 - d * ru])
				b.grid(rows, func(_p: Vector3) -> Vector3: return d, false)
			var len := 0.0
			for i in range(1, cnt):
				len += (path[i] as Vector3).distance_to(path[i - 1])
			var ph := seed * TAU
			_alpha(b, start, func(i: int) -> float: return clampf((p0.y - b.v[i].y) / maxf(p0.y - y1, 0.01), 0.0, 1.0))
			_set_uv2(b, start, func(_i: int) -> Vector2: return Vector2(ph, len))
	_cache["ribbons"] = b.commit()
	return _cache["ribbons"]


const SHOE_W := [[0.0, 0.03], [0.12, 0.037], [0.35, 0.038], [0.62, 0.04], [0.84, 0.029], [1.0, 0.006]]


# Sheer indigo stockings (a seam of lights up the back) and pearly fin slippers on slender coral heels.
static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["stocking"]), P_LEG)
		F.leg_tube(b, side, F.LEG_TOP, 0.1, 0.0015, 18, false)
		# the slipper: the heel raised, an almond toe
		b.group()
		b.paint(Color(PALETTE["pearl_pink"]), P_SHOE)
		var x0 := F.HIP_X * side
		var frings := []
		var nf := 16
		for i in nf + 1:
			var u := float(i) / nf
			var z := lerpf(-0.1, 0.178, u)
			var bot := lerpf(0.072, 0.008, smoothstep(0.14, 0.6, u))
			var tp := K.curve([[0.0, 0.132], [0.2, 0.17], [0.42, 0.14], [0.62, 0.075], [0.82, 0.042], [1.0, 0.021]], u)
			var w := K.curve(SHOE_W, u)
			var cy := (bot + tp) * 0.5
			var h := (tp - bot) * 0.5
			var ring := []
			for j in 16:
				var a := TAU * j / 16.0
				var yy := sin(a)
				yy = yy if yy > 0.0 else -pow(-yy, 0.45)
				ring.append(Vector3(x0 + cos(a) * w, cy + yy * h, z))
			frings.append(ring)
		b.tube(frings, true)
		# the heel: a slender coral spike under it
		b.group()
		b.paint(Color(PALETTE["coral"]), P_CORAL)
		b.round_tube(K.spline([Vector3(x0, 0.076, -0.082), Vector3(x0, 0.04, -0.079), Vector3(x0, 0.003, -0.072)], 6), Vector3.FORWARD, 8,
				func(t: float) -> float: return lerpf(0.016, 0.0068, pow(t, 0.8)))
		# a pearl on the vamp
		b.paint(Color(PALETTE["pearl"]), P_PEARL)
		_pearl(b, Vector3(x0, 0.077, 0.058), 0.0075, 4, 8)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# A translucent fan fin at each heel, sweeping back and up, and a small one at each outer ankle.
static func _shoe_fin_mesh() -> ArrayMesh:
	if _cache.has("shoefins"):
		return _cache["shoefins"]
	var b := K.Bag.new()
	for side: float in [-1.0, 1.0]:
		var s := "l" if side > 0.0 else "r"
		var x0 := F.HIP_X * side
		b.use(_const_w.bind({"foot." + s: 1.0}))
		var root := Vector3(x0, 0.118, -0.093)
		var roots := []
		var tips := []
		for k in 4:
			var a := deg_to_rad(lerpf(28.0, 80.0, float(k) / 3.0))
			var l := [0.07, 0.092, 0.098, 0.074][k] as float
			roots.append(root + Vector3(0, 0.008 * k - 0.01, 0.004 * k))
			tips.append(root + Vector3(side * 0.012, sin(a) * l, -cos(a) * l))
		_fan(b, null, roots, tips, 1.0, 0.0, 0.0, 5, 4, V_FIN)
		var ar := F.leg_point(side, 0.165, PI * 0.5, 0.004)
		b.use(_const_w.bind(F.body_weights(ar)))
		roots = []
		tips = []
		for k in 3:
			var a := deg_to_rad(lerpf(20.0, 70.0, float(k) / 2.0))
			roots.append(ar + Vector3(0, 0.012 * (k - 1), 0.006 * (1 - k)))
			tips.append(ar + Vector3(side * 0.024, sin(a) * 0.05, -cos(a) * 0.05))
		_fan(b, null, roots, tips, 1.0, 0.0, 0.0, 4, 3, V_FIN)
	_cache["shoefins"] = b.commit()
	return _cache["shoefins"]


# ---------------- the crown: the anglerfish lure ----------------

# Where the lure and crests go, model space: brow (the middle of her brow), root (the stalk's root on her forehead),
# bulb (the bulb's middle), temples [left, right] and k (the head's size against hers). From her head's ANCHORS when
# it is her head, else fitted to the hull (any demon can wear it).
static func _lure_fit(hl: PackedVector3Array) -> Dictionary:
	var key := "fit_%d_%d" % [hl.size(), str(hl.slice(0, 8)).hash()]
	if _cache.has(key):
		return _cache[key]
	var to_model := K.rest("head")
	var pts := []
	var top := -INF
	var ymin := INF
	var hs := 0.0
	for p in hl:
		var q := to_model * p
		pts.append(q)
		top = maxf(top, q.y)
		ymin = minf(ymin, q.y)
		hs = maxf(hs, absf(q.x))
	if pts.is_empty():
		pts = [Vector3(0, 2.3, 0), Vector3(0.12, 2.12, 0), Vector3(-0.12, 2.12, 0), Vector3(0, 2.12, 0.13)]
		top = 2.3
		ymin = 1.97
		hs = 0.12
	var k := hs / 0.13
	var fit := {}
	var head = _head()
	var anchors := {}
	if head != null:
		var consts: Dictionary = (head as Script).get_script_constant_map()
		if consts.has("ANCHORS") and (head.hull() as PackedVector3Array).size() == hl.size():
			anchors = consts["ANCHORS"]
	var brow: Vector3
	if anchors.has("brow"):
		brow = anchors["brow"]
	else:
		# the front of the face a little above its middle
		var ym := lerpf(ymin, top, 0.42)
		brow = Vector3(0, ym, -INF)
		for q: Vector3 in pts:
			if absf(q.x) < 0.25 * hs and absf(q.y - ym) < 0.06 * (top - ymin):
				brow.z = maxf(brow.z, q.z)
		if brow.z == -INF:
			brow.z = 0.1 * k
	# the front of the head (hair included) above the brow: the bulb hangs clear of it
	var front := brow.z
	for q: Vector3 in pts:
		if absf(q.x) < 0.3 * hs and q.y > brow.y and q.y < brow.y + 0.12 * k:
			front = maxf(front, q.z)
	# the stalk's root: the surface nearest a point on her forehead, sunk in a little
	var want := Vector3(0, brow.y + 0.085 * k, front)
	var best := want
	var bd := INF
	for q: Vector3 in pts:
		var dd := q.distance_squared_to(want)
		if dd < bd and absf(q.x) < 0.2 * hs:
			bd = dd
			best = q
	fit["brow"] = brow
	fit["front"] = front
	fit["root"] = best + Vector3(0, 0, -0.004 * k)
	fit["top"] = top
	fit["k"] = k
	fit["bulb"] = Vector3(0.01 * k, brow.y - 0.012 * k, maxf(front, brow.z) + 0.108 * k)
	if anchors.is_empty():
		# another head (Vesper's set wears it since Dec 11): the guessed brow lands near the nose, so the bulb
		# hangs above the eyes instead of over the face
		fit["bulb"].y += LURE_LIFT * k
	for s in ["temple_l", "temple_r"]:
		var side := 1.0 if s == "temple_l" else -1.0
		var t: Vector3
		if anchors.has(s):
			t = anchors[s]
		else:
			var yt := brow.y + 0.05 * k
			t = Vector3(0, yt, brow.z - 0.07 * k)
			for q: Vector3 in pts:
				if absf(q.y - yt) < 0.02 * k and q.z > brow.z - 0.12 * k and q.x * side > t.x * side:
					t = q
		# out to the hull's surface there (hair included), a little inside it
		var dir := Vector3(t.x, 0.0, (t.z - brow.z + 0.06 * k) * 0.4).normalized()
		var reach := 0.0
		for q: Vector3 in pts:
			if absf(q.y - t.y) < 0.02 * k and (q - t).normalized().dot(dir) > 0.9:
				reach = maxf(reach, (q - t).dot(dir))
		fit[s] = t + dir * maxf(reach - 0.006 * k, 0.0)
	_cache[key] = fit
	return fit


static func crown(hl: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "AnglersLure"
	var fit := _lure_fit(hl)
	var to_bone := K.space("head")
	var mi := MeshInstance3D.new()
	mi.name = "Lure"
	mi.mesh = _lure_mesh(fit)
	mi.material_override = bits_mat()
	n.add_child(mi)
	var cr := MeshInstance3D.new()
	cr.name = "Crests"
	cr.mesh = _crest_mesh(fit, false)
	cr.material_override = veil_mat()
	cr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(cr)
	var sp := MeshInstance3D.new()
	sp.name = "CrestSpines"
	sp.mesh = _crest_mesh(fit, true)
	sp.material_override = bits_mat()
	n.add_child(sp)
	var l := OmniLight3D.new()
	l.name = "LureLight"
	l.light_color = Color(0.55, 0.95, 1.0)
	l.light_energy = 0.2
	l.omni_range = 0.32 * float(fit["k"])
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = to_bone * (fit["bulb"] as Vector3)
	n.add_child(l)
	return n


# The stalk, the bulb on its filament and the whiskers under it, in the head bone's space.
static func _lure_mesh(fit: Dictionary) -> ArrayMesh:
	var key := "lure_%s" % str(fit).hash()
	if _cache.has(key):
		return _cache[key]
	var to_bone := K.space("head")
	var k: float = fit["k"]
	var root: Vector3 = fit["root"]
	var bulb: Vector3 = fit["bulb"]
	var top: float = fit["top"]
	var tip := bulb + Vector3(0, 0.046 * k, 0)
	var apex_y := maxf(top + 0.045 * k, root.y + 0.1 * k)
	# (leaning a little to her left as it arches, so from the front it reads as a hook, not a stick)
	var ctrl := [root, root + Vector3(0.004 * k, 0.045 * k, -0.006 * k), Vector3(0.016 * k, apex_y - 0.012 * k, root.z + 0.004 * k),
		Vector3(0.034 * k, apex_y, lerpf(root.z, tip.z, 0.5)), Vector3(0.032 * k, apex_y - 0.024 * k, tip.z + 0.008 * k),
		tip + Vector3(0.012 * k, 0.04 * k, 0.004 * k), tip]
	var path := K.spline(ctrl, 40)
	var b := K.Bag.new()
	b.use(_rigid)
	# the stalk: slender, a little thicker at its root (a fleshy collar where it grows from her forehead)
	b.group()
	b.paint(Color(PALETTE["indigo"], 0.0), B_STALK)
	var s0: int = b.v.size()
	var bp := []
	for p: Vector3 in path:
		bp.append(to_bone * p)
	b.round_tube(bp, Vector3.FORWARD, 7, func(t: float) -> float: return k * (0.0062 * (1.0 - t) + 0.0022 * t + 0.003 * exp(-t * 30.0)), true)
	# along the stalk (COLOR.a): how far it sways
	var cnt := bp.size()
	_alpha(b, s0, func(i: int) -> float:
		var best := 0
		var bd := INF
		var q: Vector3 = b.v[i]
		for m in range(0, cnt, 2):
			var dd := q.distance_squared_to(bp[m])
			if dd < bd:
				bd = dd
				best = m
		return float(best) / (cnt - 1))
	b.paint(Color(PALETTE["indigo"], 0.0), B_FLESH)
	b.group()
	b.blob(to_bone * root, 4, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.011, 0.008, 0.011) * k)
	_mode(b, s0, M_STALK)
	# the bulb: a glowing teardrop on a fine filament, whiskers under it (all swinging from the stalk's tip)
	var s1: int = b.v.size()
	var tb := to_bone * tip
	b.paint(Color(PALETTE["indigo"], 1.0), B_FLESH)
	b.group()
	b.round_tube([tb, to_bone * (bulb + Vector3(0, 0.014 * k, 0))], Vector3.FORWARD, 5, func(_t: float) -> float: return 0.0016 * k, false)
	b.paint(Color(PALETTE["bulb"], 1.0), B_BULB)
	b.group()
	var bc := to_bone * bulb
	b.blob(bc, 10, 14, func(d: Vector3) -> Vector3:
		var r := 0.021 * k * (1.0 - 0.42 * pow(maxf(d.y, 0.0), 1.6))
		return Vector3(d.x * r, d.y * 0.025 * k, d.z * r))
	for w in 3:
		var a := TAU * w / 3.0 + 0.4
		var w0 := bc + Vector3(sin(a) * 0.006, -0.022, cos(a) * 0.006) * k
		var w1 := w0 + Vector3(sin(a) * 0.009, -0.01, cos(a) * 0.009) * k
		b.paint(Color(PALETTE["indigo"], 1.0), B_FLESH)
		b.group()
		b.round_tube(K.spline([w0, w0.lerp(w1, 0.5) + Vector3(0, 0, 0.002 * k), w1], 4), Vector3.FORWARD, 4,
				func(t: float) -> float: return 0.0012 * k * (1.0 - 0.5 * t), false)
		b.paint(Color(PALETTE["glow"], 1.0), B_GLOW)
		b.group()
		b.blob(w1, 3, 5, func(d: Vector3) -> Vector3: return d * 0.0026 * k)
	_mode(b, s1, M_BULB, tb, 0.2)
	_cache[key] = b.commit_rigid()
	return _cache[key]


# The two fin-crests at her temples: little fans of striped spines sweeping up and back with membrane between
# (spines = the bits, membrane = the veil), in the head bone's space.
static func _crest_mesh(fit: Dictionary, spines: bool) -> ArrayMesh:
	var key := "crest_%s_%s" % [str(fit).hash(), spines]
	if _cache.has(key):
		return _cache[key]
	var to_bone := K.space("head")
	var k: float = fit["k"]
	var vb := K.Bag.new()
	var sb := K.Bag.new()
	vb.use(_rigid)
	sb.use(_rigid)
	for s in ["temple_l", "temple_r"]:
		var side := 1.0 if s == "temple_l" else -1.0
		var t: Vector3 = to_bone * (fit[s] as Vector3)
		var out := Vector3(side, 0.0, 0.0)
		var roots := []
		var tips := []
		var lens := [0.06, 0.082, 0.09, 0.078, 0.056]
		for i in 5:
			var f := float(i) / 4.0
			var a := deg_to_rad(lerpf(12.0, 78.0, f))     # from up, round toward her back
			var dir := (Vector3(0.0, cos(a), -sin(a)) + out * 0.42).normalized()
			roots.append(t + Vector3(0, -0.006 * f, -0.012 * f) * k)
			tips.append(t + Vector3(0, -0.006 * f, -0.012 * f) * k + dir * float(lens[i]) * k)
		_fan(vb, sb, roots, tips, 0.82, 0.0026 * k, B_RAY, 6, 4, V_FIN, out * 0.5, true)
	_cache[key] = (sb if spines else vb).commit_rigid()
	return _cache[key]


# ---------------- the wings: lionfish fins ----------------

# The wing's frame (like the other wings: a "Wings" node with "L" and "R", each at WING_ROOT; x out from her back, y up,
# z toward her front). Each wing is in three span sections, each a child of the one before at its joint: "Arm" (the
# shoulder to the elbow), "Forearm" (the elbow to the wrist) and "Hand" (the wrist's fan): each section's spines and
# membranes are on it, so the wing system can fold it at the elbow and the wrist.
const WING_ROOT := Vector3(0.09, 1.68, -0.135)
const WS := Vector2(0.0, 0.0)
const WE := Vector2(0.27, 0.27)
const WW := Vector2(0.52, 0.5)
# The leading arm is one curve, s 0..1 the arm (shoulder to elbow), 1..2 the forearm (to the wrist), 2..3 the hand's
# arc on past the wrist. Every ray springs from its own place along it, so they splay like a lionfish's pectoral or a
# bat's fingers. [section, s, angle (degrees, in the wing's plane from straight out), length]; the last is no spine,
# only the membrane's edge running down her back to the body.
const RAYS := [
	["Hand", 3.0, 82.0, 0.5], ["Hand", 2.75, 63.0, 0.62], ["Hand", 2.5, 44.0, 0.72], ["Hand", 2.25, 25.0, 0.76],
	["Hand", 2.02, 6.0, 0.72],
	["Forearm", 1.72, -14.0, 0.64], ["Forearm", 1.4, -33.0, 0.6], ["Forearm", 1.08, -51.0, 0.55],
	["Arm", 0.68, -68.0, 0.48], ["Arm", 0.32, -84.0, 0.38],
	["Arm", 0.0, -96.0, 0.27],
]
const SECTIONS := ["Arm", "Forearm", "Hand"]
const WH := Vector2(0.59, 0.66)    # the end of the hand's arc


static func _wing_c(s: float) -> Vector2:
	if s <= 1.0:
		return WS.lerp(WE, s) + Vector2(-0.02, 0.02) * sin(PI * s)
	if s <= 2.0:
		return WE.lerp(WW, s - 1.0) + Vector2(-0.02, 0.02) * sin(PI * (s - 1.0))
	return WW.lerp(WH, s - 2.0) + Vector2(0.028, -0.012) * sin(PI * (s - 2.0))


# How thick the fleshy leading arm is at s: a fat fin base at her shoulder blade, tapering out to the hand.
static func _wing_r(s: float) -> float:
	if s <= 1.0:
		return lerpf(0.03, 0.016, s) + 0.012 * exp(-s * 6.0)
	if s <= 2.0:
		return lerpf(0.016, 0.011, s - 1.0)
	return lerpf(0.011, 0.005, s - 2.0)


static func _w3(q: Vector2, side: float) -> Vector3:
	return Vector3(q.x * side, q.y, -0.12 * q.x * q.x - 0.04 * q.x + 0.02 * q.y - 0.05 * maxf(-q.y, 0.0))


static func _pivot(sec: String, side: float) -> Vector3:
	match sec:
		"Forearm":
			return _w3(WE, side)
		"Hand":
			return _w3(WW, side)
	return Vector3.ZERO


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var parts := _wing_parts(side)
		var parent: Node3D = wing
		var prev := Vector3.ZERO
		for sec: String in SECTIONS:
			var node := Node3D.new()
			node.name = sec
			var pv := _pivot(sec, side)
			node.position = pv - prev
			prev = pv
			parent.add_child(node)
			var rays := MeshInstance3D.new()
			rays.name = "Spines"
			rays.mesh = parts[sec][0]
			rays.material_override = bits_mat()
			node.add_child(rays)
			var mem := MeshInstance3D.new()
			mem.name = "Membrane"
			mem.mesh = parts[sec][1]
			mem.material_override = veil_mat()
			node.add_child(mem)
			parent = node
	return n


# Each section's [spines, membranes] meshes, in that section's own space (its joint at the origin).
static func _wing_parts(side: float) -> Dictionary:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var sbs := {}
	var vbs := {}
	for sec: String in SECTIONS:
		sbs[sec] = K.Bag.new()
		vbs[sec] = K.Bag.new()
		(sbs[sec] as RefCounted).call("use", _rigid)
		(vbs[sec] as RefCounted).call("use", _rigid)
	# the rays (in the wing's plane, then lifted into its gentle cup)
	var paths := []
	for r: Array in RAYS:
		var root2 := _wing_c(float(r[1]))
		var a := deg_to_rad(float(r[2]))
		var dir := Vector2(cos(a), sin(a))
		var perp := Vector2(-dir.y, dir.x)
		var len: float = r[3]
		var pts := []
		for i in 11:
			var t := float(i) / 10.0
			var q := root2 + dir * len * t - perp * len * 0.13 * t * t   # (swept: each ray curves back toward the tip)
			pts.append(_w3(q, side))
		paths.append(pts)
	# the leading arm: fleshy, fat where it grows from her shoulder blade, tapering out along the hand's arc; a knuckle
	# at the elbow and the wrist on the outer section (a ball turning about its own middle, so a fold never opens it)
	var lead := [["Arm", 0.0, 1.0, 12], ["Forearm", 1.0, 2.0, 9], ["Hand", 2.0, 3.0, 9]]
	for e in lead:
		var sb = sbs[e[0]]
		var pv := _pivot(e[0], side)
		var s0: float = e[1]
		var s1: float = e[2]
		var n: int = e[3]
		var pts := []
		for i in n + 1:
			pts.append(_w3(_wing_c(lerpf(s0, s1, float(i) / n)), side) - pv)
		sb.group()
		sb.paint(Color(PALETTE["indigo"], 0.0), B_FLESH)
		sb.round_tube(pts, Vector3.BACK, 8, func(t: float) -> float: return _wing_r(lerpf(s0, s1, t)), e[0] == "Hand")
		if e[0] != "Arm":
			sb.group()
			var kr := _wing_r(s0) * 1.22
			sb.blob(Vector3.ZERO, 5, 8, func(d: Vector3) -> Vector3: return d * kr)
	# the fin's root: a fleshy lobe growing out of her shoulder blade
	var ab = sbs["Arm"]
	ab.group()
	ab.paint(Color(PALETTE["indigo"], 0.0), B_FLESH)
	ab.blob(_w3(Vector2(0.012, -0.03), side), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.036, 0.062, 0.026))
	# each ray (not the last: that is only the membrane's edge down her back): a spine, a glowing bead at its tip
	for i in RAYS.size() - 1:
		var sec: String = RAYS[i][0]
		var sb = sbs[sec]
		var pv := _pivot(sec, side)
		var pts := []
		for p: Vector3 in paths[i]:
			pts.append(p - pv)
		var thick := 0.009 if sec == "Hand" else 0.0085
		sb.group()
		sb.paint(Color(1, 1, 1, 1), B_RAY)
		sb.round_tube(pts, Vector3.BACK, 6, func(t: float) -> float: return thick * lerpf(1.0, 0.22, pow(t, 0.9)))
		sb.paint(Color(1, 1, 1, 1), B_GLOW)
		sb.group()
		sb.blob(pts[-1], 3, 5, func(d: Vector3) -> Vector3: return d * 0.0062)
	# the membranes between neighbouring rays, each on the section of the second (nearer her) ray, its root edge along
	# the leading arm between the two rays' roots (no bare stalk anywhere). Where a panel meets a ray of the next
	# section it runs on past that ray a little (and the panel beyond runs back past it), each a hair apart, so a fold
	# at the elbow or wrist slides one over the other before any gap opens.
	var nr := RAYS.size()
	for i in nr - 1:
		var sec: String = RAYS[i + 1][0]
		var vb = vbs[sec]
		var pv := _pivot(sec, side)
		var rows := 8
		var cols := 6
		var grid := []
		var uvs := []
		var reach := 0.92 if i == nr - 2 else 0.74
		var v0 := -0.2 if RAYS[i][0] != sec else 0.0
		var v1 := 1.2 if i + 2 < nr and RAYS[i + 2][0] != sec else 1.0
		var sa: float = RAYS[i][1]
		var sbb: float = RAYS[i + 1][1]
		var ra: Vector3 = paths[i][0]
		var rb: Vector3 = paths[i + 1][0]
		var lift := 0.0016 * (1.0 if i % 2 == 0 else -1.0)
		for r in rows + 1:
			var u := float(r) / rows
			var row := []
			var urow := []
			for c in cols + 1:
				var v := lerpf(v0, v1, float(c) / cols)
				var vs := clampf(v, 0.0, 1.0)
				var e := reach * (1.0 - 0.3 * pow(sin(PI * vs), 0.8))
				var pa := _along(paths[i], u * e)
				var pb := _along(paths[i + 1], u * e)
				var bend := _w3(_wing_c(lerpf(sa, sbb, vs)), side) - ra.lerp(rb, vs)
				var p := pa.lerp(pb, v) + bend * pow(1.0 - u, 2.0) + Vector3(0, 0, -0.022 * sin(PI * vs) * u + lift)
				row.append(p - pv)
				urow.append(Vector2(u * e, float(i) + vs * 0.999))
			grid.append(row)
			uvs.append(urow)
		var start: int = vb.v.size()
		vb.group()
		vb.paint(Color(0, 0, 0, 0), V_WING)
		vb.grid(grid, func(_p: Vector3) -> Vector3: return Vector3.BACK, false, uvs)
		var col: PackedColorArray = vb.col
		for kk in range(start, vb.v.size()):
			col[kk] = Color(float((kk - start) / (cols + 1)) / rows, 0.0, 0.0, 0.0)
		vb.col = col
	var out := {}
	for sec: String in SECTIONS:
		out[sec] = [sbs[sec].commit_rigid(), vbs[sec].commit_rigid()]
	_cache[key] = out
	return out


# ---------------- materials ----------------

static func body_mat(skin: String) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	params["skin_col"] = Color(skin)
	return K.material("deeplure_body", BODY_SHADER.replace("$WAVE", WAVE_GLSL + F.bone_code()), params)


static func veil_mat() -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return K.material("deeplure_veil", VEIL_SHADER.replace("$WAVE", WAVE_GLSL), params)


static func bits_mat() -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return K.material("deeplure_bits", BITS_SHADER, params)


# The slow wave of light every photophore shares: it travels down her (and out along her arms) about every five and a
# half seconds, a few crests on her at once, so no two lights at different places are ever lit together.
const WAVE_GLSL := """
float wave_at(vec3 p, float jit) {
	float ax = abs(p.x);
	float arm = smoothstep(0.17, 0.26, ax) * step(1.6, p.y);
	float s = (-p.y + arm * (ax - 0.2)) * 1.35 + jit;
	return pow(0.5 + 0.5 * sin(6.28318 * (s - TIME / 5.5)), 4.0);
}
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
// a row of lights along a line: perp (across it) and along it in model units, P apart, r each; halo: a soft glow round
float photo(float perp, float along, float P, float r, out float halo) {
	float f = (fract(along / P) - 0.5) * P;
	float d = length(vec2(perp, f));
	float fw = max(fwidth(d), 1e-5);
	halo = exp(-d * d / (r * r * 9.0));
	return 1.0 - smoothstep(r - fw, r + fw, d);
}
"""

const BODY_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 skin_col; uniform vec3 abyss_col; uniform vec3 abyss_deep_col; uniform vec3 scale_hi_col; uniform vec3 teal_col;
uniform vec3 violet_col; uniform vec3 glow_col; uniform vec3 pearl_col; uniform vec3 pearl_pink_col; uniform vec3 coral_col;
uniform vec3 coral_deep_col; uniform vec3 stocking_col; uniform vec3 sole_col; uniform vec3 indigo_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}
$WAVE

float neckline(vec3 p) {
	float ax = abs(p.x);
	float front = smoothstep(-0.03, 0.05, p.z);
	float t = clamp(ax / 0.085, 0.0, 1.0);
	float nf = ax < 0.085 ? 1.672 + 0.048 * sqrt(max(1.0 - (1.0 - t) * (1.0 - t), 0.0)) : 1.72 - 0.014 * smoothstep(0.085, 0.17, ax);
	return mix(1.685, nf, front);
}

// fine overlapping scales round her (ang: 0 her front), iridescent teal to violet with the view
vec3 scales(vec3 p, float ang, vec3 base, float fresv, out float rough) {
	vec2 q = vec2(ang * 0.16, p.y) / 0.0105;
	float far = smoothstep(0.35, 0.9, length(fwidth(q)));
	vec2 g = floor(q);
	float ox = 0.5 * mod(g.y, 2.0);
	vec2 f = vec2(fract(q.x + ox), fract(q.y));
	vec2 gi = vec2(floor(q.x + ox), g.y);
	float d = length((f - vec2(0.5, 1.0)) * vec2(1.0, 1.15));
	float edge = band(d - 0.62, 0.07);
	float shade = 1.0 - smoothstep(0.1, 0.65, d);
	float hs = h3(vec3(gi, 3.0));
	vec3 irid = mix(teal_col, violet_col, 0.5 + 0.5 * sin(fresv * 7.0 + hs * 4.0 + p.y * 30.0));
	vec3 c = base * (0.78 + 0.45 * shade) ;
	c = mix(c, base * 0.45, edge * 0.8);
	c += irid * (0.2 + 0.5 * fresv) * (0.35 + 0.65 * shade) + irid * 0.12 * hs * shade;
	vec3 smooth_c = base * 1.05 + irid * (0.2 + 0.5 * fresv) * 0.6;
	rough = mix(0.32, 0.4, far);
	return mix(c, smooth_c, far);
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.6;
	float spec = 0.4;
	float metal = 0.0;
	float rim = 0.15;
	vec3 emit = vec3(0.0);
	vec3 inner = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float ndv = clamp(dot(wn, wv), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	float sky = smoothstep(-0.3, 0.8, reflect(-wv, wn).y);
	float ax = abs(rp.x);
	float ang = atan(rp.x, rp.z - 0.005);
	float lit = 0.0;      // photophore cores
	float glowh = 0.0;    // their halos
	if (part < 0.5 || (part < 1.5 && rp.y > neckline(rp))) {
		// her skin: deep teal-indigo, a soft sheen; a few bioluminescent freckles on her shoulders, a lateral line of
		// lights along each arm
		c = skin_col * (1.04 + 0.1 * n3(rp * 140.0)) * bone_ao(rp);
		c = mix(c, teal_col * 0.95, fres * 0.4);
		rough = 0.45;
		spec = 0.38;
		rim = 0.4;
		back = skin_col * 0.18;
		// a faint light from within (she glows a little, like something from the deep)
		inner = skin_col * vec3(0.55, 0.95, 1.0) * (0.45 + 0.25 * fres);
		if (part > 0.5 || ax < 0.3) {
			vec2 g = floor(vec2(rp.x, rp.y + rp.z * 0.5) / 0.017);
			float hr = h3(vec3(g, 7.0));
			if (hr > 0.8 && rp.y > 1.69 && ax > 0.045) {
				vec2 cc = (g + 0.5 + (vec2(h3(vec3(g, 1.0)), h3(vec3(g, 2.0))) - 0.5) * 0.5) * 0.017;
				float d = length(vec2(rp.x, rp.y + rp.z * 0.5) - cc);
				float fw = max(fwidth(d), 1e-5);
				float w = 0.4 + 0.6 * wave_at(rp, hr * 0.3);
				lit = max(lit, (1.0 - smoothstep(0.0024 - fw, 0.0024 + fw, d)) * w);
				glowh = max(glowh, exp(-d * d / 0.00006) * w * 0.6);
			}
		} else if (ax > 0.28 && ax < 0.93) {
			float azc = ax < 0.629 ? -0.0215 * smoothstep(0.254, 0.629, ax) : mix(-0.0215, -0.0028, smoothstep(0.629, 0.979, ax));
			float ayc = 1.821 - 0.012 * smoothstep(0.34, 0.2, ax);
			float ar = atan(rp.y - ayc, rp.z - azc);
			float rr = length(vec2(rp.y - ayc, rp.z - azc));
			float h;
			float pc = photo((ar - 2.15) * rr, ax, 0.034, 0.0034, h);
			float w = 0.3 + 0.7 * wave_at(rp, 0.0);
			lit = max(lit, pc * w);
			glowh = max(glowh, h * w * 0.7);
			// a sparse scatter of freckle-lights over her shoulders and upper arms, thinning toward the elbow
			if (ax < 0.66) {
				vec2 fq = vec2(ax, ar * rr);
				vec2 g = floor(fq / 0.016);
				float hr = h3(vec3(g, 11.0));
				if (hr > 0.78 + 0.16 * smoothstep(0.36, 0.64, ax)) {
					vec2 cc = (g + 0.5 + (vec2(h3(vec3(g, 4.0)), h3(vec3(g, 5.0))) - 0.5) * 0.5) * 0.016;
					float d = length(fq - cc);
					float fw = max(fwidth(d), 1e-5);
					float fwv = 0.4 + 0.6 * wave_at(rp, hr * 0.3);
					lit = max(lit, (1.0 - smoothstep(0.0022 - fw, 0.0022 + fw, d)) * fwv);
					glowh = max(glowh, exp(-d * d / 0.00005) * fwv * 0.55);
				}
			}
		}
		if (part < 0.5 && ax > 0.97) {
			// coral nails (tall_figure.gd's hand: fingers from x 1.072, lengths 0.08 / 0.09 / 0.085 / 0.068 front to back)
			float fl = rp.z > 0.0187 ? 0.08 : (rp.z > 0.0017 ? 0.09 : (rp.z > -0.0153 ? 0.085 : 0.068));
			float nail = step(1.072 + fl - 0.016, ax) + step(1.046, ax) * step(0.044, rp.z);
			if (nail > 0.5) { c = coral_col * (0.8 + 0.3 * sky) + vec3(1.0, 0.85, 0.9) * 0.3 * pow(sky, 6.0); rough = 0.15; spec = 0.6; back = vec3(0.0); emit += coral_col * 0.08; }
		}
	} else if (part < 1.5) {
		// the bodice: abyss-navy scales; photophores along its seams (princess seams front and back, the side seams,
		// a row under the neckline); below the waistband the same scales, darker (her bodysuit under the bell)
		float nl = neckline(rp);
		float r2;
		c = scales(rp, ang, abyss_col, fres, r2);
		rough = r2;
		spec = 0.5;
		rim = 0.3;
		if (rp.y < 1.39) {
			c = mix(c * 0.8, violet_col * 0.35, 0.25);
		} else {
			float top = nl - 0.012;
			float on = step(1.43, rp.y) * step(rp.y, top);
			float h;
			float pc = 0.0;
			float hh = 0.0;
			if (rp.z > 0.0) {
				float sx = 0.068 + 0.036 * smoothstep(1.43, 1.66, rp.y);
				pc = photo(ax - sx, rp.y, 0.03, 0.0052, h) * on;
				hh = h * on;
				c = mix(c, glow_col * 0.25, band(ax - sx, 0.0007) * on * 0.6);
			} else {
				float sx = 0.072 + 0.02 * smoothstep(1.43, 1.66, rp.y);
				pc = photo(ax - sx, rp.y, 0.03, 0.0052, h) * on;
				hh = h * on;
				c = mix(c, glow_col * 0.25, band(ax - sx, 0.0007) * on * 0.6);
			}
			float sa = (abs(ang) - 1.5708) * 0.17;
			float ps = photo(sa, rp.y, 0.03, 0.0052, h) * on * step(abs(sa), 0.03);
			pc = max(pc, ps);
			hh = max(hh, h * on * step(abs(sa), 0.03));
			float pn = photo(rp.y - (nl - 0.013), ang * 0.16, 0.026, 0.0046, h) * step(rp.y, nl);
			pc = max(pc, pn);
			hh = max(hh, h * step(rp.y, nl));
			float w = 0.25 + 0.75 * wave_at(rp, 0.0);
			lit = max(lit, pc * w);
			glowh = max(glowh, hh * w);
		}
	} else if (part < 2.5) {
		// coral: pink, finely pitted, a faint inner glow
		float pores = smoothstep(0.55, 0.75, n3(rp * 900.0));
		c = mix(coral_col, coral_deep_col, 0.35 * n3(rp * 160.0) + 0.3 * pores);
		c = mix(c, vec3(1.0, 0.86, 0.86), fres * 0.25);
		rough = 0.7;
		spec = 0.3;
		emit += coral_col * 0.08;
		rim = 0.3;
	} else if (part < 3.5) {
		// pearl: milky white with a soft pink-and-blue orient that moves with the view
		float o = 0.5 + 0.5 * sin(ndv * 9.0 + n3(rp * 260.0) * 5.0);
		c = mix(pearl_col, pearl_pink_col, o * 0.55);
		c = mix(c, vec3(0.78, 0.9, 1.0), fres * 0.4 * (1.0 - o));
		c *= 0.86 + 0.18 * sky;
		rough = 0.17;
		spec = 0.7;
		rim = 0.5;
		emit += pearl_col * 0.05;
	} else if (part < 4.5) {
		// sheer indigo stockings: her skin through them face on, deeper at the edges; a seam of lights up the back
		c = mix(skin_col * 0.9, stocking_col, 0.42 + 0.45 * fres);
		vec2 q = vec2(atan(rp.x - sign(rp.x) * 0.14, rp.z) * 0.05, rp.y) / 0.004;
		float net = max(band(fract(q.x + q.y) - 0.5, 0.06), band(fract(q.x - q.y) - 0.5, 0.06));
		net *= 1.0 - smoothstep(0.2, 0.6, length(fwidth(q)));
		c = mix(c, stocking_col * 0.6, net * 0.4);
		rough = 0.5;
		spec = 0.4;
		rim = 0.3;
		float side = sign(rp.x);
		float lcx = (0.1453 - 0.016 * smoothstep(0.72, 1.08, rp.y)) * side;
		float lcz = rp.y > 0.6138 ? mix(0.0197, 0.0, clamp((rp.y - 0.6138) / 0.5672, 0.0, 1.0)) : mix(-0.0637, 0.0197, clamp((rp.y - 0.1505) / 0.4633, 0.0, 1.0));
		vec2 dl = vec2(rp.x - lcx, rp.z - lcz);
		float la = atan(dl.x, dl.y);
		float r = length(dl);
		float sd = (3.14159 - abs(la)) * r;
		float h;
		float on = step(0.2, rp.y) * step(rp.y, 1.1);
		float pc = photo(sd, rp.y, 0.034, 0.0042, h) * on;
		c = mix(c, glow_col * 0.25, band(sd, 0.0006) * on * 0.6);
		float w = 0.25 + 0.75 * wave_at(rp, 0.0);
		lit = max(lit, pc * w);
		glowh = max(glowh, h * on * w);
	} else if (part < 5.5) {
		// the slippers: coral satin with a pearly sheen, deepening toward the toe, her stocking showing over the instep
		float u = clamp((rp.z + 0.1) / 0.278, 0.0, 1.0);
		float o = 0.5 + 0.5 * sin(ndv * 7.0 + rp.z * 40.0);
		c = mix(coral_col * 0.92, coral_deep_col, 0.2 + 0.35 * smoothstep(0.6, 0.98, u));
		c = mix(c, pearl_pink_col, 0.22 + o * 0.2 + fres * 0.25);
		c *= 0.8 + 0.25 * sky;
		rough = 0.3;
		spec = 0.6;
		rim = 0.4;
		float instep = step(0.12, u) * step(u, 0.55) * step(0.098, rp.y);
		if (instep > 0.5) { c = mix(skin_col * 0.85, stocking_col, 0.6 + 0.35 * fres); rough = 0.5; spec = 0.4; }
		c = mix(c, coral_col, band(rp.y - 0.098, 0.0012) * step(0.12, u) * step(u, 0.55));
		if (rp.y < 0.011) { c = sole_col; rough = 0.6; }
	} else if (part < 6.5) {
		// fin spines: coral, banded with indigo
		float t = UV.y;
		float bd = step(0.5, fract(t * 4.0 + 0.25));
		c = mix(coral_col, indigo_col * 1.3, bd * 0.85);
		c *= 0.85 + 0.25 * sky;
		rough = 0.35;
		spec = 0.5;
		rim = 0.3;
	} else {
		// the waistband: deep indigo satin
		c = indigo_col * (0.7 + 0.3 * n3(rp * vec3(40.0, 140.0, 40.0)));
		c = mix(c, violet_col * 0.8, fres * 0.5 + 0.12 * pow(sky, 3.0));
		rough = 0.35;
		spec = 0.55;
	}
	// the lights: a pale core, a cyan halo glowing out over whatever they're on
	c = mix(c, mix(glow_col, vec3(1.0), 0.4), clamp(lit, 0.0, 1.0));
	emit += glow_col * (lit * 2.4 + glowh * 0.55);
	ALBEDO = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) + pow(inner, vec3(2.2)) * (1.0 - clamp(lit, 0.0, 1.0));
	BACKLIGHT = pow(back, vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""

# The translucent veils: what is behind shows through (the screen texture: opaque things only, so veils never sort
# wrongly against each other; the nearest one wins), tinted, with their own colour, glow and a little refraction.
const VEIL_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_always, diffuse_burley;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec3 jelly_col; uniform vec3 jelly_deep_col; uniform vec3 rim_col; uniform vec3 glow_col; uniform vec3 coral_col;
uniform vec3 indigo_col; uniform vec3 teal_col; uniform vec3 cream_col; uniform vec3 violet_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 u2;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	u2 = UV2;
	float w = COLOR.a;
	if (part < 1.5) {
		// the bell breathes: a slow swell travelling from the hips to the hem, rippling round it
		float pulse = 0.5 + 0.5 * sin(TIME * 1.2 - w * 2.2 + 0.6 * sin(UV2.x * 3.0));
		VERTEX += NORMAL * 0.0085 * w * w * pulse;
	} else if (part < 3.5) {
		// ribbons and threads sway, more toward their tips, a ripple running down them
		float ph = UV2.x;
		vec3 off = vec3(sin(TIME * 1.05 + ph), 0.0, cos(TIME * 0.83 + ph * 1.7)) * 0.018 * pow(max(w, 0.0), 1.5);
		off += vec3(cos(ph), 0.0, -sin(ph)) * sin(TIME * 2.1 - w * 8.0 + ph) * 0.006 * w;
		VERTEX += off;
	} else if (part < 4.5) {
		// fins flutter at their edges
		VERTEX += NORMAL * 0.0035 * w * sin(TIME * 2.4 + UV.x * 9.0 + floor(UV.y) * 1.7);
	}
}
$WAVE

void fragment() {
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float ndv = abs(dot(wn, wv));
	float fres = pow(abs(1.0 - ndv), 2.0);
	vec3 c = jelly_col;
	float op = 0.4;
	vec3 emit = vec3(0.0);
	float refr = 0.01;
	if (part < 1.5) {
		// the bell: pearl-violet jelly, clearer toward the hem, radial canals glowing with the travelling lights, a ring
		// canal near the margin and a softly glowing rim
		float v = vcol.a;
		float th = u2.x;
		bool under = part > 0.5;
		c = mix(jelly_col, jelly_deep_col, 0.25 + 0.3 * v + (under ? 0.15 : 0.0));
		op = (under ? 0.34 : 0.42) + 0.25 * (1.0 - v) + 0.3 * fres;
		float n = under ? 20.0 : 12.0;
		float R = 0.3;
		float cd = (fract(th * n / 6.28318) - 0.5) * 6.28318 / n * R;
		float h;
		float line = band(cd, 0.0011) * smoothstep(0.08, 0.2, v);
		float pc = photo(cd, rp.y, 0.034, 0.0048, h) * smoothstep(0.1, 0.2, v) * step(v, 0.86);
		float w = 0.25 + 0.75 * wave_at(rp, 0.0);
		emit += glow_col * (line * 0.35 * (0.4 + 0.6 * w) + pc * w * 2.2 + h * w * 0.4 * smoothstep(0.1, 0.2, v) * step(v, 0.86));
		c = mix(c, mix(glow_col, vec3(1.0), 0.4), pc * w);
		op = max(op, pc * 0.9);
		float ring = band(v - 0.9, 0.006);
		emit += rim_col * ring * (0.25 + 0.5 * w);
		emit += rim_col * smoothstep(0.93, 1.0, v) * (0.35 + 0.4 * w);
		emit += rim_col * fres * 0.22;
		// faint motes in the under-bell
		if (under) {
			vec3 g = floor(rp / 0.014);
			float hr = h3(g);
			float d = length(rp - (g + 0.5) * 0.014);
			emit += glow_col * step(0.86, hr) * (1.0 - smoothstep(0.0012, 0.0025, d)) * (0.5 + 0.5 * sin(TIME * 0.9 + hr * 30.0));
		}
		if (!FRONT_FACING) { c *= 0.8; }
	} else if (part < 2.5) {
		// a ribbon: frilled jelly, its middle a glowing line of lights, its edges rimmed, its tip aglow
		float t = vcol.a;
		float x = UV.x;
		c = mix(jelly_col, jelly_deep_col, 0.35 + 0.35 * abs(x - 0.5) * 2.0);
		op = 0.36 + 0.3 * fres;
		float h;
		float pc = photo((x - 0.5) * 0.02, rp.y, 0.03, 0.0036, h);
		float w = 0.25 + 0.75 * wave_at(rp, 0.0);
		emit += glow_col * (pc * w * 2.0 + h * w * 0.4);
		c = mix(c, mix(glow_col, vec3(1.0), 0.4), pc * w);
		op = max(op, pc * 0.9);
		emit += rim_col * smoothstep(0.38, 0.5, abs(x - 0.5)) * 0.35;
		emit += rim_col * smoothstep(0.85, 1.0, t) * 0.5;
	} else if (part < 3.5) {
		// a thread: fine, beaded with little lights
		float t = vcol.a;
		c = jelly_col;
		op = 0.5 + 0.3 * fres;
		float h;
		float pc = photo(0.0, UV.y * u2.y, 0.045, 0.0055, h);
		float w = 0.25 + 0.75 * wave_at(rp, 0.0);
		emit += glow_col * (pc * w * 2.2 + 0.25 * w);
		c = mix(c, mix(glow_col, vec3(1.0), 0.4), pc);
		op = max(op, pc);
		emit += rim_col * smoothstep(0.9, 1.0, t) * 0.8;
	} else if (part < 4.5) {
		// a fin: coral at its root to teal at its edge, fine rays, a glowing rim
		float u = vcol.r;
		float v = fract(UV.y);
		c = mix(coral_col, teal_col, smoothstep(0.1, 0.95, u));
		float rays = band(fract(v * 3.0) - 0.5, 0.06) * smoothstep(0.1, 0.3, u);
		c = mix(c, coral_col * 1.1, rays * 0.5);
		float stripe = step(0.5, fract(u * 3.5 + 0.15 * sin(v * 6.28)));
		c *= 0.85 + 0.2 * stripe;
		op = 0.46 + 0.22 * (1.0 - u) + 0.3 * fres;
		emit += rim_col * smoothstep(0.84, 1.0, u) * 0.7 + c * 0.1;
	} else {
		// a lionfish wing membrane: deep indigo at the root clearing through teal toward the edge, soft coral bands
		// arching across the fan, rows of little dark spots along the rays, a faint glowing margin
		float u = UV.x;
		float pan = floor(UV.y);
		float v = fract(UV.y);
		float e = vcol.r;
		vec3 base = mix(indigo_col * 1.15, teal_col * 0.9, smoothstep(0.04, 0.5, u));
		base = mix(base, cream_col * 0.9, smoothstep(0.45, 0.85, u) * 0.45);
		float bw = u * 6.2 + 0.3 * sin(v * 3.14159 + pan * 1.3) + 0.2 * sin(pan * 2.1);
		float k = fract(bw);
		float bm = smoothstep(0.0, 0.1, k) * (1.0 - smoothstep(0.3, 0.42, k)) * smoothstep(0.08, 0.2, u);
		c = mix(base, coral_col, bm * 0.7);
		vec2 sq = vec2(v * 7.0, u * 26.0 + v * 2.0);
		vec2 sf = fract(sq) - 0.5;
		float spot = (1.0 - smoothstep(0.18, 0.26, length(sf))) * step(0.5, h3(vec3(floor(sq), pan))) * smoothstep(0.15, 0.3, u) * (1.0 - bm);
		c = mix(c, indigo_col * 0.5, spot * 0.6);
		float vein = band(fract(v * 4.0) - 0.5, 0.03) * smoothstep(0.05, 0.2, u);
		c = mix(c, c * 0.75, vein);
		op = 0.16 + 0.38 * (1.0 - smoothstep(0.0, 0.7, u)) + bm * 0.22 + spot * 0.3 + 0.18 * fres;
		emit += rim_col * smoothstep(0.9, 1.0, e) * 0.4 + c * 0.06;
		refr = 0.006;
	}
	vec3 lc = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	op = clamp(op, 0.0, 1.0);
	vec2 suv = clamp(SCREEN_UV + NORMAL.xy * refr * (1.0 - op), vec2(0.001), vec2(0.999));
	vec3 behind = textureLod(screen_tex, suv, 0.0).rgb;
	ALBEDO = lc * op;
	ROUGHNESS = 0.3;
	SPECULAR = 0.4;
	RIM = 0.25;
	RIM_TINT = 0.6;
	EMISSION = behind * (1.0 - op) * mix(vec3(1.0), lc * 1.3 + 0.15, 0.4) + pow(max(emit, vec3(0.0)), vec3(2.2));
	ALPHA = 1.0;
}
"""

const BITS_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 pearl_col; uniform vec3 pearl_pink_col; uniform vec3 coral_col; uniform vec3 coral_deep_col; uniform vec3 indigo_col;
uniform vec3 glow_col; uniform vec3 bulb_col; uniform vec3 cream_col; uniform vec3 teal_col; uniform vec3 rim_col;
uniform vec3 skin_col;
varying vec3 lp;
varying float part;
varying vec4 vcol;

mat3 turn(vec3 a, float t) {
	a = normalize(a);
	float c = cos(t);
	float s = sin(t);
	float ic = 1.0 - c;
	return mat3(vec3(c + a.x * a.x * ic, a.y * a.x * ic + a.z * s, a.z * a.x * ic - a.y * s),
			vec3(a.x * a.y * ic - a.z * s, c + a.y * a.y * ic, a.z * a.y * ic + a.x * s),
			vec3(a.x * a.z * ic + a.y * s, a.y * a.z * ic - a.x * s, c + a.z * a.z * ic));
}

vec3 sway(float t) {
	return vec3(0.011 * sin(t * 0.83), 0.004 * sin(t * 1.21 + 1.0), 0.006 * sin(t * 0.67 + 2.0));
}

void vertex() {
	lp = VERTEX;
	part = CUSTOM0.w;
	vcol = COLOR;
	vec3 p = VERTEX;
	float mode = floor(UV2.y + 0.0001);
	if (mode > 0.5) {
		vec3 piv = vec3(UV.x, UV.y, UV2.x);
		float ph = fract(UV2.y) * 10.0;
		float w = COLOR.a;
		mat3 R = mat3(1.0);
		vec3 add = vec3(0.0);
		if (mode < 1.5) {
			R = turn(vec3(1.0, 0.0, 0.0), w * 0.2 * sin(TIME * 2.0 + ph)) * turn(vec3(0.0, 0.0, 1.0), w * 0.3 * sin(TIME * 1.45 + ph * 1.7));
		} else if (mode < 2.5) {
			piv = vec3(0.0);
			add = sway(TIME) * w * w;
		} else {
			R = turn(vec3(1.0, 0.0, 0.0), 0.16 * sin(TIME * 1.55 + 0.5)) * turn(vec3(0.0, 0.0, 1.0), 0.22 * sin(TIME * 1.15 + ph));
			add = sway(TIME);
		}
		p = piv + R * (p - piv) + add;
		NORMAL = R * NORMAL;
	}
	VERTEX = p;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float ndv = clamp(dot(wn, wv), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	float sky = smoothstep(-0.3, 0.8, reflect(-wv, wn).y);
	vec3 c = vec3(0.5);
	float rough = 0.3;
	float spec = 0.6;
	float rim = 0.25;
	vec3 emit = vec3(0.0);
	if (part < 0.5) {
		float o = 0.5 + 0.5 * sin(ndv * 9.0 + n3(lp * 260.0) * 5.0);
		c = mix(pearl_col, pearl_pink_col, o * 0.55);
		c = mix(c, vec3(0.78, 0.9, 1.0), fres * 0.4 * (1.0 - o));
		c *= 0.86 + 0.18 * sky;
		rough = 0.17;
		spec = 0.7;
		rim = 0.5;
		emit = pearl_col * 0.05;
	} else if (part < 1.5) {
		float pores = smoothstep(0.55, 0.75, n3(lp * 900.0));
		c = mix(coral_col, coral_deep_col, 0.35 * n3(lp * 160.0) + 0.3 * pores);
		rough = 0.7;
		spec = 0.3;
		emit = coral_col * 0.08;
	} else if (part < 2.5) {
		// the stalk: glossy deep indigo shading to teal, a few tiny lights running up it toward the bulb
		float t = UV.y;
		c = mix(indigo_col * 0.7, teal_col * 0.7, smoothstep(0.3, 1.0, t)) * (0.8 + 0.35 * sky);
		c += rim_col * fres * 0.25;
		rough = 0.25;
		spec = 0.6;
		rim = 0.45;
		float k = fract(t * 9.0);
		float dotm = (1.0 - smoothstep(0.08, 0.2, abs(k - 0.5))) * step(0.12, t) * step(t, 0.95);
		float run = pow(0.5 + 0.5 * sin(6.28318 * (t * 1.6 - TIME / 2.6)), 4.0);
		emit = glow_col * dotm * (0.3 + 1.6 * run);
	} else if (part < 3.5) {
		// the bulb: glowing cyan-white, brightest in its heart, breathing slowly
		float pulse = 0.5 + 0.5 * sin(TIME * 1.7);
		pulse = pulse * pulse * (3.0 - 2.0 * pulse);
		float core = pow(ndv, 2.0);
		vec3 heart = mix(glow_col, bulb_col, 0.45);
		c = mix(glow_col * 0.8, heart, core);
		emit = mix(glow_col * 0.55, heart, core) * (0.42 + 0.42 * pulse) * (0.35 + 0.5 * core) + rim_col * fres * 0.3;
		rough = 0.12;
		spec = 0.8;
		rim = 0.6;
	} else if (part < 4.5) {
		// a spine (wings, crests): deep indigo melting to teal toward its tip, a few soft coral rings (a lionfish's
		// banding, kept gentle), a glowing teal thread at the tip
		float t = UV.y;
		float b = fract(t * 5.0 + 0.3);
		vec3 bc = mix(indigo_col * 1.15, teal_col * 0.8, smoothstep(0.15, 0.95, t));
		float ring = 1.0 - smoothstep(0.12, 0.3, abs(b - 0.5));
		bc = mix(bc, coral_col * 0.85, ring * 0.5 * (1.0 - smoothstep(0.7, 0.95, t)));
		c = bc * (0.8 + 0.3 * sky);
		c += rim_col * fres * 0.2;
		emit += glow_col * smoothstep(0.8, 1.0, t) * 0.35;
		rough = 0.3;
		spec = 0.55;
		rim = 0.35;
	} else if (part < 5.5) {
		// a glowing bead: pulsing softly, each by where it is
		float pulse = 0.5 + 0.5 * sin(TIME * 1.3 - length(lp) * 7.0);
		c = mix(glow_col, vec3(1.0), 0.5);
		emit = glow_col * (0.9 + 1.4 * pulse);
		rough = 0.2;
	} else {
		// the fleshy collar at the stalk's root
		c = mix(skin_col, indigo_col, 0.4) * (0.85 + 0.25 * sky);
		rough = 0.45;
		spec = 0.4;
	}
	ALBEDO = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.6;
}
"""
