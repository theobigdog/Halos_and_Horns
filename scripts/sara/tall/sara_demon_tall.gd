# Her DEMON on the tall body (the Sara set's tall pair; demon_head.gd is her face and hair, this is everything else).
# A succubus, bad-ass and whimsical, fully covered, and every piece doing something small:
#   - a fitted plum satin corset with a sweetheart top, boning seams and rose-gold criss-cross lacing front and back,
#     piped in rose gold; a little pink satin bow where the lacing ends; a sheer black net above it, flocked with tiny
#     velvet hearts, up to a velvet choker whose rose-gold heart clasp is set with a glitter stone (a tiny heart swings under it);
#   - a cropped black leather bolero (plum satin lining, rose-gold piping and topstitching), puffed leather shoulder
#     caps with three rose-gold heart studs each, long leather sleeves with turned cuffs and black lace ruffles at the
#     wrists; a fine rose-gold chain swaying across her chest between the jacket's fronts;
#   - a studded belt with a glittering heart buckle, a chain swag swaying at her left hip, a ruffled
#     plum peplum (longer at the back) bordered with rose-gold hearts over a scalloped black lace underlayer;
#   - high-waisted plum-black trousers piped down the side, tall laced patent boots with turned satin cuffs, heart
#     buckles on the ankle straps, platform soles and block heels, a little heart charm swinging from each cuff;
#   - a slender tail from the small of her back (over the peplum) that sways all the time and now and then flicks,
#     a rose-gold cuff and a pink bow near its tip, ending in a glossy heart-shaped spade;
#   - crown: glossy swept-back horns with growth ridges, curling at the tips, a rose-gold shimmer creeping up them
#     every few seconds, and a rose-gold hoop with a violet heart swinging from her left one;
#   - wings: sleek succubus bat wings, plum-black bones with rose-gold rings and claws, a rose-to-violet membrane with
#     a lacy scalloped edge and hearts of light in it that glow up one after another;
#   - head: rose-gold heart earrings that swing (hung from demon_head.gd's ANCHORS).
# Her body is tall_figure.gd's hourglass (F): the torso, arms, hands and legs are its own, and everything worn on
# them is placed with its surface helpers and skinned by its rule (F.rule; the peplum by _pep_weights).
# Everything is built in model space at rest (tall_kit.gd: +Z her front, +X her left, the T-pose) and skinned by a
# Bag, or (the bits that move: charms, chains, the tail) built rigid on one bone and moved in BITS_SHADER's vertex()
# by TIME: the pivot rides in UV / UV2.x, the kind of motion in UV2.y, how much in COLOR.a, (a stone's middle, unused now)
# (or a chain's swing axis) in CUSTOM0.xyz. No particles, no instance uniforms, no script per frame.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const NAME := "SaraDemon"
const LABEL := "Violet Vixen"
const ROLE := "demon"
const CROWN := "sara_tall_horns"
const CROWN_LABEL := "Violet Vixen's horns"

const HEAD_SCRIPT := "res://scripts/sara/tall/demon_head.gd"   # (Dec 13: Vesper's face, blue-green eyes, low pigtails; was sara_head.gd)
const STAND_IN := "res://scripts/tall/treetopper.gd"   # (a head until hers is there)

# Colours as seen (the shaders turn them linear).
const PALETTE := {
	"skin": "#f2dcc8",                                             # her skin: pale (Fair), the set's default (Dec 17)
	"satin": "#7e2a72", "satin_deep": "#30102d", "satin_hi": "#e08cc2", "lining": "#8a2f78",
	"leather": "#4a2046", "leather_hi": "#c47db4",
	"trousers": "#62285b", "patent": "#5a1d55", "sole": "#140b13",
	"gold": "#eea48e", "gold_light": "#ffe2d4",
	"net": "#140913", "lace": "#1d0d1d", "velvet": "#2c0a28", "nails": "#3a0c37",
	"heart": "#ff2f7c", "violet": "#a067f5", "bow": "#f08fb4",
	"horn": "#3a1640", "horn_crest": "#8a3a80", "horn_tip": "#b23a7d",
	"tail": "#2e1030", "spade": "#8c2468", "bone": "#1f0d1f",
	"rose": "#e0679a", "wing_violet": "#6a3cb0",
}
# What her head wears as the demon (demon_head.gd's palette keys; the skin comes from the outfit)
const HEAD_PALETTE := {"hair": "#8f4fd0", "hair_dark": "#3f1f66", "hair_light": "#c79bf2", "lips": "#b8506e",
	"blush": "#e98aa6"}

# Body parts (CUSTOM0.w, BODY_SHADER)
const P_SKIN := 0.0
const P_TORSO := 1.0      # trousers / corset / net, by height
const P_LEATHER := 2.0
const P_JACKET := 3.0     # leather outside, satin lining inside
const P_SATIN := 4.0
const P_LACE := 5.0
const P_GOLD := 6.0
const P_TROUSERS := 7.0
const P_BOOT := 8.0
const P_SOLE := 9.0
const P_VELVET := 10.0
const P_SLEEVE := 11.0     # the leather sleeves (seamed, creased at the elbow)
# Bits (BITS_SHADER)
const B_GOLD := 0.0
const B_GEM := 1.0
const B_VIOLET := 2.0
const B_SATIN := 3.0
const B_HORN := 4.0
const B_TAIL := 5.0
const B_BONE := 6.0
const B_SPADE := 7.0
# Bits' motions (UV2.y's whole part)
const M_STILL := 0
const M_SWING := 1        # a charm: a pendulum swirl about its pivot
const M_CHAIN := 2        # a chain: swings out about the line through its ends (CUSTOM0.xyz)
const M_TAIL := 3

static var _cache := {}
static var _marks := []


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	_figure()
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


# Her figure: a D cup; the corset's cloth (BRIDGE 1) spans her bust and opens above the sweetheart's point (1.68,
# _neckline) to a soft cleavage line, under the sheer net.
static func _figure() -> void:
	F.use_cup(F.CUP_D)
	F.use_open(1.68, 0.17, 1.0)


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			if ResourceLoader.exists(HEAD_SCRIPT):
				var pal := HEAD_PALETTE.duplicate()
				pal["skin"] = skin
				var head = load(HEAD_SCRIPT)
				head.add(sk, "demon", pal)
				_earrings(sk, head)
			else:
				load(STAND_IN).add(sk, "head", role, skin)
		"upper":
			K.put(sk, "SaraD_Body", _body_mesh(), _body_mat(skin, false))
			K.put(sk, "SaraD_Jacket", _jacket_mesh(), _body_mat(skin, true))
			var fit := _neck_fit(sk)
			K.put(sk, "SaraD_Choker", _choker_mesh(fit), _body_mat(skin, false))
			K.put(sk, "SaraD_Collar", _collar_mesh(fit), _body_mat(skin, true))
			var nm := _neck_at(fit, (CHOKER_LO + CHOKER_HI) * 0.5)
			K.hang(sk, "chest", "SaraD_ChestBits", _chest_bits(nm.y + nm.z), bits_mat())
		"lower":
			K.put(sk, "SaraD_Peplum", _peplum_mesh(), _body_mat(skin, true))
			K.put(sk, "SaraD_Legs", _legs_mesh(), _body_mat(skin, false))
			K.hang(sk, "spine", "SaraD_HipBits", _hip_bits(), bits_mat())
			K.hang(sk, "spine", "SaraD_Tail", _tail_mesh(), bits_mat())
			for side: float in [-1.0, 1.0]:
				K.hang(sk, "lowerleg.l" if side > 0 else "lowerleg.r", "SaraD_Charm" + ("L" if side > 0 else "R"), _boot_charm(side), bits_mat())


# Her head's points in head-bone space (her horns sit on it).
static func hull() -> PackedVector3Array:
	if ResourceLoader.exists(HEAD_SCRIPT):
		return load(HEAD_SCRIPT).hull()
	return load(STAND_IN).hull()


# ---------------- small tools ----------------

static func _col(table: Array, k: int) -> Array:
	return table.map(func(r): return [r[0], r[k]])


static func _rigid(_p: Vector3) -> Dictionary:
	return {"hips": 1.0}


# A unit heart (1 across, about 0.9 tall, its point down, the notch up), n points round it.
static func _heart2(n: int) -> Array:
	var out := []
	for i in n:
		var t := TAU * float(i) / n
		var s := sin(t)
		var x := 16.0 * s * s * s
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		out.append(Vector2(x, y + 2.65) / 32.0)
	return out


# Quads between rows of points (each row a loop if `wrap`), turned to face `ref` at row `ri` (the rest follow).
static func _sheet(b, grid: Array, wrap: bool, ref: Vector3, ri: int, uvs := []) -> void:
	var n: int = (grid[0] as Array).size()
	var base: int = b.v.size()
	for i in grid.size():
		for j in n:
			b.add(grid[i][j], uvs[i][j] if i < uvs.size() else Vector2(float(j) / maxf(n - 1, 1), float(i) / maxf(grid.size() - 1, 1)))
	var cols := n if wrap else n - 1
	var sum := 0.0
	for j in cols:
		var j2 := (j + 1) % n
		var a := base + ri * n + j
		sum += (b.v[base + (ri + 1) * n + j2] - b.v[a]).cross(b.v[base + (ri + 1) * n + j] - b.v[base + ri * n + j2]).dot(ref)
	var sgn := 1.0 if sum >= 0.0 else -1.0
	for i in grid.size() - 1:
		for j in cols:
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var d := base + (i + 1) * n + j
			var nq: Vector3 = (b.v[c] - b.v[a]).cross(b.v[d] - b.v[bb]) * sgn
			b.tri(a, bb, c, nq)
			b.tri(a, c, d, nq)


# A puffed heart in xf's XY plane, its point toward -Y, facing +Z: `w` across, `th` thick.
static func _pillow(b, xf: Transform3D, w: float, th: float, n := 28, rows := 6) -> void:
	var ol := _heart2(n)
	var grid := []
	for i in rows + 1:
		var a := PI * float(i) / rows
		var s := pow(sin(a), 0.4)
		var z := -cos(a) * th * 0.5
		var row := []
		for q: Vector2 in ol:
			row.append(xf * Vector3(q.x * w * s, q.y * w * s, z))
		grid.append(row)
	b.group()
	_sheet(b, grid, true, xf.basis.z, rows - 1)


# A ring round c in the plane of ax and ay (perpendicular unit vectors): radius R1 along ax, R2 along ay, wire r.
static func _ring(b, c: Vector3, ax: Vector3, ay: Vector3, R1: float, R2: float, r: float, n := 12, m := 5) -> void:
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


# Rings (each a loop) joined into a tube, each ring its own COLOR alpha (`alphas`).
static func _tube_a(b, rings: Array, alphas: Array, col: Color, part: float, caps := false) -> void:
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
	if caps:
		for e in [0, rings.size() - 1]:
			b.paint(Color(col.r, col.g, col.b, float(alphas[e])), part)
			var o2: int = 1 if e == 0 else rings.size() - 2
			var out: Vector3 = (cen[e] as Vector3) - (cen[o2] as Vector3)
			var m: int = b.add(cen[e])
			for j in n:
				b.tri(m, base + e * n + j, base + e * n + (j + 1) % n, out)


# Marks the vertices from `start` on as moving: pivot, kind of motion, phase (0..1), and the stone's middle / the
# chain's axis.
static func _move(b, start: int, piv: Vector3, mode: int, phase: float, c0 := Vector3.ZERO) -> void:
	var uv: PackedVector2Array = b.uv
	var uv2: PackedVector2Array = b.uv2
	for i in range(start, b.v.size()):
		uv[i] = Vector2(piv.x, piv.y)
		uv2[i] = Vector2(piv.z, float(mode) + clampf(phase, 0.0, 0.99))
	b.uv = uv
	b.uv2 = uv2
	_marks.append([start, b.v.size(), c0])


static func _commit_bits(b) -> ArrayMesh:
	var m: ArrayMesh = b.commit_rigid()
	var arr := m.surface_get_arrays(0)
	var cu: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	for mk: Array in _marks:
		var c: Vector3 = mk[2]
		for i in range(int(mk[0]), int(mk[1])):
			cu[i * 4] = c.x
			cu[i * 4 + 1] = c.y
			cu[i * 4 + 2] = c.z
	arr[Mesh.ARRAY_CUSTOM0] = cu
	_marks.clear()
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# A rose-gold heart with a stone set in it (the stone is glitter, each fleck twinkling on its own: BITS_SHADER). Facing xf's +Z, its point toward -Y.
static func _jewel(b, xf: Transform3D, w: float, th: float, stone: float, gem := B_GEM, fine := 1.0) -> Array:
	b.paint(Color(PALETTE["gold"]), B_GOLD)
	var s0: int = b.v.size()
	_pillow(b, xf, w, th, int(28 * fine), 4)
	var s1: int = b.v.size()
	b.paint(Color(PALETTE["heart"] if gem == B_GEM else PALETTE["violet"]), gem)
	var c := xf * Vector3(0, -0.02 * w, th * 0.32)
	_pillow(b, Transform3D(xf.basis, c), w * stone, th * 0.75, int(22 * fine), 3)
	return [s0, s1, c]


# A fine chain from a to e through the points `pts` (a smooth curve), each link a little oval ring, alternating.
# COLOR.a = how far the chain hangs from its ends (it swings that much).
static func _chain(b, pts: Array, link: float, wire: float, out_dir: Vector3) -> void:
	var path := K.spline(pts, 80)
	var along := [0.0]
	for i in range(1, path.size()):
		along.append(float(along[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	var total: float = along[-1]
	var nl := maxi(int(total / link), 2)
	var k := 0
	for li in nl:
		var s := (float(li) + 0.5) / nl * total
		while k < path.size() - 2 and float(along[k + 1]) < s:
			k += 1
		var f := (s - float(along[k])) / maxf(float(along[k + 1]) - float(along[k]), 1e-6)
		var c: Vector3 = (path[k] as Vector3).lerp(path[k + 1], f)
		var t: Vector3 = ((path[k + 1] as Vector3) - (path[k] as Vector3)).normalized()
		var o := (out_dir - t * out_dir.dot(t)).normalized()
		var side := t.cross(o).normalized()
		var hang := sin(PI * s / total)
		b.paint(Color(PALETTE["gold"], hang), B_GOLD)
		_ring(b, c, t, o if li % 2 == 0 else side, link * 0.62, link * 0.36, wire, 6, 3)


# ---------------- the figure (tall_figure.gd's hourglass) ----------------

# Everything she wears over the figure sits on one surface of it: the fitted cloth, opening to a soft cleavage in the
# sweetheart's V (_figure: F.use_open).
const BRIDGE := 1.0
const BELT_Y := 1.41             # the belt at her natural waist (F.WAIST_Y)
const JACKET_TOP := 1.87         # the bolero's top edge, all round (the collar rises from it)


# The corset's sweetheart top: two arcs over the bust meeting in a V (BODY_SHADER draws the same line).
static func _neckline(ax: float) -> float:
	if ax < 0.08:
		var t := ax / 0.08
		return 1.68 + 0.04 * sqrt(maxf(1.0 - (1.0 - t) * (1.0 - t), 0.0))
	return 1.72 - 0.016 * smoothstep(0.08, 0.17, ax)


# `d` out from the figure's cloth surface at height y, angle a (F.torso_point's: 0 her left, PI / 2 her front).
static func _tp(y: float, a: float, d: float) -> Vector3:
	return F.torso_out(y, a, d, BRIDGE)


static func _tn(y: float, a: float) -> Vector3:
	return F.torso_normal(y, a, BRIDGE)


# ---------------- upper: the body, the jacket, the choker ----------------

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the torso, one piece (the figure's): BODY_SHADER paints the trousers' top, the corset and the net above it
	b.paint(Color(PALETTE["satin"]), P_TORSO)
	F.torso(b, 36, BRIDGE)
	# rose-gold piping along the corset's sweetheart top
	b.group()
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	var pipe := []
	for i in 45:
		var x := lerpf(-0.17, 0.17, float(i) / 44.0)
		var y := _neckline(absf(x))
		pipe.append(_tp(y, F.front_a(y, x), 0.0025))
	b.sweep(pipe, Vector3.FORWARD, 5, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 5.0
		return Vector2(cos(a), sin(a)) * 0.0032, true)
	# the belt: a leather band round her waist, studded, with rose-gold edges (its heart buckle is a bit: _hip_bits)
	var segs := 40
	b.group()
	b.paint(Color(PALETTE["leather"]), P_LEATHER)
	var belt := []
	for e in [[-0.019, 0.009], [-0.017, 0.0145], [0.017, 0.0145], [0.019, 0.009]]:
		belt.append(F.torso_ring(BELT_Y + float(e[0]), segs, float(e[1]), BRIDGE))
	b.tube(belt, false)
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	for dy in [-0.0165, 0.0165]:
		var path: Array = F.torso_ring(BELT_Y + float(dy), segs, 0.0148, BRIDGE)
		path.append(path[0])
		b.group()
		b.sweep(path, Vector3.UP, 4, func(_i: int, j: int) -> Vector2:
			var a := TAU * j / 4.0 + PI * 0.25
			return Vector2(cos(a), sin(a)) * 0.0024, false)
	for s in 18:
		var th := TAU * (float(s) + 0.5) / 18.0      # 0 = her front
		if absf(wrapf(th, -PI, PI)) < 0.4:
			continue                                   # (room for the buckle)
		var a := PI * 0.5 - th
		var p := _tp(BELT_Y, a, 0.0145)
		var nn := _tn(BELT_Y, a)
		b.group()
		b.blob(p, 3, 6, func(d: Vector3) -> Vector3:
			var q := d * 0.0054
			return q + nn * maxf(d.dot(nn), 0.0) * 0.001)
	for side: float in [-1.0, 1.0]:
		# the sleeve: long leather over the figure's arm, bunching in soft folds inside the elbow
		b.group()
		b.paint(Color(PALETTE["leather"]), P_SLEEVE)
		var rings := []
		var n := 15
		for x: float in F.arm_xs(F.ARM_X0, 0.935):
			var fold := pow(sin(clampf((x - 0.565) / 0.13, 0.0, 1.0) * PI * 3.0), 2.0) * smoothstep(0.55, 0.58, x) * smoothstep(0.71, 0.68, x)
			var ring := []
			for j in n:
				var phi := TAU * j / n
				ring.append(F.arm_point(side, x, phi, 0.0035 + 0.0035 * fold * smoothstep(-0.3, 0.8, sin(phi))))
			rings.append(ring)
		b.tube(rings, false)
		# her wrist and hand (the figure's; BODY_SHADER gloves them in lace and paints her nails)
		b.group()
		b.paint(Color(PALETTE["skin"]), P_SKIN)
		F.arm_tube(b, side, 0.9, 0.985, 0.0, 15, false)
		b.group()
		F.hand(b, side)
		# the shoulder cap: puffed leather over the joint, three rose-gold heart studs along its top (on the figure's rule,
		# so it rounds over the shoulder with the skin as the arm comes down)
		# (a puff of the sleeve itself, laid over the arm's root: it grows out of the sleeve at both ends and is fullest
		# over the top of the joint, thin under the arm, gathered in soft pleats toward the arm; it was a ball on the
		# shoulder, which read as a separate piece)
		b.group()
		b.paint(Color(PALETTE["leather"]), P_LEATHER)
		var cap := func(x: float, phi: float) -> Vector3:
			return F.arm_point(side, x, phi, _cap_off(x, phi))
		var cap_rings := []
		var cap_n := 26
		for i in CAP_RINGS + 1:
			var x := lerpf(CAP_X0, CAP_X1, float(i) / CAP_RINGS)
			var ring := []
			for j in cap_n:
				ring.append(cap.call(x, TAU * j / cap_n))
			cap_rings.append(ring)
		b.tube(cap_rings, false)
		b.paint(Color(PALETTE["gold"]), P_GOLD)
		for k in 3:
			var x := lerpf(0.215, 0.29, float(k) / 2.0)
			var phi := 0.25 * (float(k) - 1.0)
			var p: Vector3 = cap.call(x, phi)
			var nrm: Vector3 = ((cap.call(x, phi + 0.02) as Vector3) - (cap.call(x, phi - 0.02) as Vector3)).cross(
					(cap.call(x + 0.003, phi) as Vector3) - (cap.call(x - 0.003, phi) as Vector3)).normalized()
			if nrm.y < 0.0:
				nrm = -nrm
			var along := Vector3(side, 0, 0)
			along = (along - nrm * along.dot(nrm)).normalized()
			var xb := along.cross(nrm).normalized()
			# the heart lies on the cap, its point toward her hand
			_pillow(b, Transform3D(Basis(xb, -along, nrm), p + nrm * 0.002), 0.024, 0.007, 16, 3)
	# (the torso's and the arm roots' normals from their true surfaces: the sleeve over the root shades as one piece)
	_cache["body"] = F.true_normals(b, b.commit())
	return _cache["body"]


# The puffed shoulder cap: how far it stands off the arm at x (out from her middle), phi round from its top toward
# her front. Laid on the sleeve at both ends (the sleeve is 3.5 mm off), fullest over the joint, full over the top and
# thin underneath, pleated toward the arm.
const CAP_X0 := 0.165
const CAP_X1 := 0.355
const CAP_RINGS := 16
static func _cap_off(x: float, phi: float) -> float:
	var u := clampf((x - CAP_X0) / (CAP_X1 - CAP_X0), 0.0, 1.0)
	var swell := pow(sin(PI * pow(u, 0.75)), 1.3)
	var top := 0.25 + 0.75 * smoothstep(-0.35, 0.75, cos(phi))
	var pleat := 1.0 + 0.12 * pow(0.5 + 0.5 * cos(phi * 9.0), 1.5) * smoothstep(0.35, 0.8, u)
	return 0.0042 + 0.02 * swell * top * pleat


# How far the bolero's fronts stand apart at height y (x of each front edge): framing her bust, closing toward the neck.
static func _open_x(y: float) -> float:
	return 0.066 + 0.07 * pow(clampf(1.0 - (y - 1.66) / 0.21, 0.0, 1.0), 1.3)


# The bolero's hem at s (0..1 round her from her right front edge, by the back, to her left front edge): cropped
# under her bust, curving up to the fronts.
static func _jacket_hem(s: float) -> float:
	var c := absf(s - 0.5) * 2.0
	return 1.585 + 0.085 * pow(smoothstep(0.45, 1.0, c), 1.4)


static func _jacket_point(s: float, y: float, off: float) -> Vector3:
	var ox := _open_x(y)
	var a := lerpf(F.front_a(y, -ox), F.front_a(y, ox) + TAU, s)
	return _tp(y, a, off)


# The cropped leather bolero (two-sided: plum satin lining inside), piped all round in rose gold; turned leather
# cuffs at the wrists and black lace ruffles falling from them.
static func _jacket_mesh() -> ArrayMesh:
	if _cache.has("jacket"):
		return _cache["jacket"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(PALETTE["leather"]), P_JACKET)
	var cols := 40
	var rows := 14
	var grid := []
	var uvs := []
	for i in rows + 1:
		var row := []
		var urow := []
		var t := float(i) / rows
		for j in cols + 1:
			var s := float(j) / cols
			var y := lerpf(_jacket_hem(s), JACKET_TOP, 1.0 - pow(1.0 - t, 1.35))
			row.append(_jacket_point(s, y, 0.011))
			urow.append(Vector2(s, t))
		grid.append(row)
		uvs.append(urow)
	b.grid(grid, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.2, p.z), false, uvs)
	# piping round every edge: the hem, the two fronts and the top (where the collar rises)
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	var edges := [grid[0], grid[rows]]
	for j in [0, cols]:
		var e := []
		for i in rows + 1:
			e.append(grid[i][j])
		edges.append(e)
	for e: Array in edges:
		b.group()
		b.sweep(e, Vector3.UP, 5, func(_i: int, j: int) -> Vector2:
			var a := TAU * j / 5.0
			return Vector2(cos(a), sin(a)) * 0.0042, true)
	for side: float in [-1.0, 1.0]:
		# the turned cuff: a leather bell, lined in satin
		b.group()
		b.paint(Color(PALETTE["leather"]), P_JACKET)
		var cr := []
		for e in [[0.86, 0.009], [0.9, 0.016], [0.928, 0.031], [0.94, 0.04]]:
			var ring := []
			for j in 22:
				ring.append(F.arm_point(side, float(e[0]), TAU * j / 22.0, float(e[1])))
			cr.append(ring)
		b.tube(cr, false)
		b.paint(Color(PALETTE["gold"]), P_GOLD)
		b.group()
		var ce := []
		for j in 25:
			ce.append(F.arm_point(side, 0.941, TAU * (j % 24) / 24.0, 0.04))
		b.sweep(ce, Vector3(side, 0, 0), 5, func(_i: int, j: int) -> Vector2:
			var a := TAU * j / 5.0
			return Vector2(cos(a), sin(a)) * 0.0032, false)
		# the lace ruffle falling over the back of her hand
		b.group()
		b.paint(Color(PALETTE["lace"]), P_LACE)
		var lr := []
		var m := 30
		for i in 5:
			var t := float(i) / 4.0
			var x := lerpf(0.915, 0.995, t)
			var ring := []
			for j in m:
				var a := TAU * j / m
				var xx := x
				if i == 4:
					xx += 0.009 * absf(sin(a * 7.0))
				var d := lerpf(0.006, 0.023, t) * (1.0 + 0.1 * sin(a * 9.0) * t)
				var p := F.arm_point(side, minf(xx, 0.985), a, d) + Vector3(0, 0.002, 0)
				p.x += (xx - minf(xx, 0.985)) * side
				ring.append(p)
			lr.append(ring)
		b.tube(lr, false)
	_cache["jacket"] = b.commit()
	return _cache["jacket"]


# Her neck, so the choker, the mock neck and the collar fit whichever head she wears: [y, radius (side to side),
# centre z, front-to-back radius / radius] every centimetre from 1.85 to 1.95. Sara's head says what its neck is
# (NECK); any other head is measured (the neck's own points below the jaw, a straight line through their radii).
static func _neck_fit(sk: Skeleton3D) -> Array:
	if sk.has_meta("sara_neck_fit"):
		return sk.get_meta("sara_neck_fit")
	var out := []
	var head = load(HEAD_SCRIPT) if ResourceLoader.exists(HEAD_SCRIPT) else null
	if head != null and "NECK" in head:
		var nk: Array = head.NECK
		for k in 11:
			var y := 1.85 + 0.01 * k
			# (the figure's own neck sheath flares out round her neck's foot: whichever stands further out)
			out.append([y, maxf(K.curve(nk, y), F.neck_skin_r(y)), -0.006 + 0.012 * (y - 1.84) / 0.2, 1.05])
	else:
		var meshes := []
		for ch in sk.get_children():
			if ch is MeshInstance3D and not str(ch.name).begins_with("SaraD_") and (ch as MeshInstance3D).mesh != null:
				meshes.append(ch)
		var skins := meshes.filter(func(m): return str(m.name).to_lower().contains("skin"))
		if not skins.is_empty():
			meshes = skins
		var n := 0.0
		var sy := 0.0
		var sr := 0.0
		var syy := 0.0
		var syr := 0.0
		var zf := -INF
		var zb := INF
		for mi in meshes:
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			for si in mesh.get_surface_count():
				for p: Vector3 in mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
					var r := Vector2(p.x, p.z).length()
					if p.y > 1.85 and p.y < 1.94 and r < 0.085 and r > 0.045:
						n += 1.0
						sy += p.y
						sr += r
						syy += p.y * p.y
						syr += p.y * r
						zf = maxf(zf, p.z)
						zb = minf(zb, p.z)
		var aa := 0.07
		var bb := 0.0
		if n >= 8.0 and absf(n * syy - sy * sy) > 1e-9:
			bb = (n * syr - sy * sr) / (n * syy - sy * sy)
			aa = (sr - bb * sy) / n
		var cz := (zf + zb) * 0.5 if zf > zb else 0.0
		for k in 11:
			var y := 1.85 + 0.01 * k
			out.append([y, clampf(aa + bb * y, 0.055, 0.085), cz, 1.0])
	sk.set_meta("sara_neck_fit", out)
	return out


# The neck at height y: x = radius, y = centre z, z = front-to-back radius.
static func _neck_at(fit: Array, y: float) -> Vector3:
	var k := clampi(int(floor((y - float(fit[0][0])) / 0.01)), 0, fit.size() - 2)
	var t := clampf((y - float(fit[k][0])) / (float(fit[k + 1][0]) - float(fit[k][0])), 0.0, 1.0)
	var r := lerpf(fit[k][1], fit[k + 1][1], t)
	return Vector3(r, lerpf(fit[k][2], fit[k + 1][2], t), r * lerpf(fit[k][3], fit[k + 1][3], t))


# A point `off` out from the neck at height y, `a` round it (0 = her front).
static func _neck_pt(fit: Array, y: float, a: float, off: float) -> Vector3:
	var n := _neck_at(fit, y)
	return Vector3(sin(a) * (n.x + off), y, n.y + cos(a) * (n.z + off))


# How far the figure's torso reaches from the point c (x, z) at height y, toward `dir` (x, z): where the shoulders'
# slope stands out round the neck.
static func _torso_reach(y: float, c: Vector2, dir: Vector2) -> float:
	var key := "reach_%.4f" % y
	var ring: Array = _cache.get(key, [])
	if ring.is_empty():
		ring = F.torso_ring(y, 72, 0.0, BRIDGE)
		_cache[key] = ring
	var best := 0.0
	var nrm := Vector2(-dir.y, dir.x)
	for i in ring.size():
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i + 1) % ring.size()]
		var a := Vector2(p.x, p.z) - c
		var e := Vector2(q.x, q.z) - c
		var sa := a.dot(nrm)
		var se := e.dot(nrm)
		if (sa > 0.0) == (se > 0.0):
			continue
		var t := sa / (sa - se)
		var hit := a.lerp(e, t)
		if hit.dot(dir) > best:
			best = hit.dot(dir)
	return best


# The velvet choker: a band round her neck with rose-gold edges (its heart clasp is a bit, _chest_bits), with the
# net carried up her neck under it (a mock neck), so no bare stretch of neck shows below her chin.
static func _choker_mesh(fit: Array) -> ArrayMesh:
	var key := "choker_%d" % str(fit).hash()
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(PALETTE["skin"]), P_TORSO)
	var rings := []
	for k in 5:
		var y := lerpf(1.866, CHOKER_LO + 0.003, float(k) / 4.0)
		var ring := []
		for j in 32:
			ring.append(_neck_pt(fit, y, TAU * j / 32.0, 0.0016))
		rings.append(ring)
	b.tube(rings, false)
	b.group()
	b.paint(Color(PALETTE["velvet"]), P_VELVET)
	rings = []
	for e in [[CHOKER_LO, -0.002], [CHOKER_LO + 0.002, 0.0], [CHOKER_HI - 0.002, 0.0], [CHOKER_HI, -0.002]]:
		var ring := []
		for j in 32:
			ring.append(_neck_pt(fit, float(e[0]), TAU * j / 32.0, 0.0034 + float(e[1])))
		rings.append(ring)
	b.tube(rings, false)
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	for yy in [CHOKER_LO + 0.0015, CHOKER_HI - 0.0015]:
		var path := []
		for j in 33:
			path.append(_neck_pt(fit, yy, TAU * (j % 32) / 32.0, 0.004))
		b.group()
		b.sweep(path, Vector3.UP, 5, func(_i: int, j: int) -> Vector2:
			var a := TAU * j / 5.0
			return Vector2(cos(a), sin(a)) * 0.0019, false)
	_cache[key] = b.commit()
	return _cache[key]


const CHOKER_LO := 1.913
const CHOKER_HI := 1.935


# The bolero's stand collar: leather lined in plum satin, rising from the bolero's top edge round the back and sides
# of her neck (standing clear of the shoulders' slope as well as the neck) and flaring a little, open in front (well
# clear of her chin, the choker showing between its ends), piped in rose gold.
static func _collar_mesh(fit: Array) -> ArrayMesh:
	var key := "collar_%d" % str(fit).hash()
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(PALETTE["leather"]), P_JACKET)
	var cols := 28
	var rows := 7
	var pt := func(th: float, u: float) -> Vector3:
		var e := smoothstep(1.1, 1.7, absf(th))           # 0 at the front ends, 1 round the sides and back
		var top := lerpf(1.914, 1.934, e) + 0.004 * smoothstep(2.3, PI, absf(th))
		top -= 0.01 * pow(1.0 - smoothstep(1.1, 1.28, absf(th)), 2.0)   # (the corners rounded off)
		var y := lerpf(JACKET_TOP - 0.012, top, u)
		var off := lerpf(0.013, 0.024, pow(u, 1.4))
		var p: Vector3 = _neck_pt(fit, y, th, off)
		var c := Vector2(0.0, _neck_at(fit, y).y)
		var v := Vector2(p.x, p.z) - c
		var reach := _torso_reach(y, c, v.normalized()) + lerpf(0.013, 0.011, u)
		if reach > v.length():
			v = v.normalized() * reach
		return Vector3(v.x, y, v.y + c.y)
	var grid := []
	var uvs := []
	for i in rows + 1:
		var u := float(i) / rows
		var row := []
		var urow := []
		for j in cols + 1:
			var sj := float(j) / cols
			row.append(pt.call(lerpf(1.1, TAU - 1.1, sj), u))
			urow.append(Vector2(sj, 1.0 - u))
		grid.append(row)
		uvs.append(urow)
	b.grid(grid, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false, uvs)
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	var edges := [grid[rows]]
	for j in [0, cols]:
		var e := []
		for i in rows + 1:
			e.append(grid[i][j])
		edges.append(e)
	for e: Array in edges:
		b.group()
		b.sweep(e, Vector3.UP, 5, func(_i: int, j: int) -> Vector2:
			var a := TAU * j / 5.0
			return Vector2(cos(a), sin(a)) * 0.003, true)
	_cache[key] = b.commit()
	return _cache[key]


# On her chest (rigid on the chest bone): the choker's heart clasp, a tiny heart swinging under it, the bow where
# the corset's lacing ends and the fine chain swaying between the jacket's fronts.
static func _chest_bits(nz: float) -> ArrayMesh:
	var key := "chest_%.4f" % nz
	if _cache.has(key):
		return _cache[key]
	_marks.clear()
	var b := K.Bag.new()
	b.use(_rigid)
	# the clasp: a rose-gold heart on the choker, set with a glitter stone
	var cz := nz + 0.0034 + 0.006
	var cy := (CHOKER_LO + CHOKER_HI) * 0.5
	var s0: int = b.v.size()
	var j: Array = _jewel(b, Transform3D(Basis(), Vector3(0, cy, cz)), 0.03, 0.009, 0.6)
	_move(b, s0, Vector3(0, cy, cz), M_STILL, 0.0, j[2])
	# a tiny heart on a jump ring, swinging under it
	var hook := Vector3(0, CHOKER_LO + 0.002, cz + 0.002)
	var s1: int = b.v.size()
	b.paint(Color(PALETTE["gold"]), B_GOLD)
	_ring(b, hook + Vector3(0, -0.006, 0), Vector3.DOWN, Vector3.RIGHT, 0.006, 0.005, 0.0013, 10, 4)
	b.paint(Color(PALETTE["gold"]), B_GOLD)
	_pillow(b, Transform3D(Basis(), hook + Vector3(0, -0.021, 0.001)), 0.018, 0.006, 20, 4)
	_move(b, s1, hook, M_SWING, 0.15)
	# the bow at the top of the lacing, in the sweetheart's V (pink satin, a rose-gold heart for its knot)
	var vz := _tp(1.68, PI * 0.5, 0.0).z
	_bow(b, Vector3(0, 1.684, vz + 0.006), 0.05)
	# the chain across her chest, from one front of the jacket to the other, over the top of her bust
	var ya := 1.8
	var xa := _open_x(ya) + 0.004
	var pts := []
	for i in 9:
		var t := float(i) / 8.0
		var x := lerpf(-xa, xa, t)
		var y := ya - 0.075 * sin(PI * t)
		pts.append(_tp(y, F.front_a(y, x), 0.007 + 0.008 * (1.0 - sin(PI * t))))
	var s2: int = b.v.size()
	_chain(b, pts, 0.0105, 0.0016, Vector3.BACK)
	var A: Vector3 = pts[0]
	var E: Vector3 = pts[8]
	_move(b, s2, A, M_CHAIN, 0.4, _swing_axis(A, E, pts[4], Vector3.BACK))
	_cache[key] = _commit_bits(b)
	return _cache[key]


# The axis a chain hanging from a to e swings about, turned so that a positive turn swings its middle `out`.
static func _swing_axis(a: Vector3, e: Vector3, mid: Vector3, out: Vector3) -> Vector3:
	var ax := (e - a).normalized()
	var moved := Basis(ax, 0.1) * (mid - a)
	return ax if (moved - (mid - a)).dot(out) > 0.0 else -ax


# A little satin bow facing +Z at c, `w` across: two loops, a knot (a rose-gold heart) and two tails.
static func _bow(b, c: Vector3, w: float) -> void:
	b.paint(Color(PALETTE["bow"]), B_SATIN)
	for side: float in [-1.0, 1.0]:
		var loop := []
		for k in 13:
			var a := TAU * k / 12.0
			# a teardrop from the knot out to the side and back
			var r := 0.5 * w * (0.5 - 0.5 * cos(a))
			loop.append(c + Vector3(side * r, 0.22 * w * sin(a) * (0.6 + 0.4 * (0.5 - 0.5 * cos(a))), 0.004 * sin(a * 0.5)))
		b.group()
		b.sweep(loop, Vector3.BACK, 6, func(_i: int, j: int) -> Vector2:
			var a := TAU * j / 6.0
			return Vector2(cos(a) * 0.0018, sin(a) * 0.0045), false)
		var tail := K.spline([c, c + Vector3(side * 0.12 * w, -0.25 * w, 0.002), c + Vector3(side * 0.22 * w, -0.5 * w, 0.0)], 6)
		b.group()
		b.sweep(tail, Vector3.BACK, 6, func(i: int, j: int) -> Vector2:
			var a := TAU * j / 6.0
			return Vector2(cos(a) * 0.0016, sin(a) * lerpf(0.004, 0.0055, float(i) / 6.0)), true)
	b.paint(Color(PALETTE["gold"]), B_GOLD)
	_pillow(b, Transform3D(Basis(), c + Vector3(0, 0.001, 0.004)), 0.016, 0.007, 18, 4)


# ---------------- lower: the peplum, the trousers and boots ----------------

const PEP_TOP := 1.4


# The peplum's hem: shortest in front (below her hip joints, so it rides up with a lifted thigh), longest at the back
# (over her seat).
static func _pep_hem(th: float) -> float:
	th = wrapf(th, -PI, PI)
	return lerpf(1.04, 0.92, smoothstep(0.3, 0.95, absf(th) / PI))


# A point of the peplum's outer layer at height y (or below its hem, carried on: the lace), th round her (0 = her
# front, + toward her left), `inset` in from it. It follows her waist and hips, and below the seat's fullest falls
# straight.
static func _pep_at(y: float, th: float, inset: float, folds := true) -> Vector3:
	th = wrapf(th, -PI, PI)
	var v := (PEP_TOP - y) / (PEP_TOP - _pep_hem(th))
	var ys := maxf(y, 1.1)
	var a := PI * 0.5 - th
	var base := F.torso_point(ys, a, BRIDGE)
	var n := _tn(ys, a)
	var dir := Vector3(n.x, 0.0, n.z).normalized()
	var back := smoothstep(0.3, 1.0, absf(th) / PI)
	var vv := maxf(v, 0.0)
	var out := 0.0075 + (0.06 + 0.05 * back) * pow(vv, 1.5)
	if folds:
		out += (0.012 * sin(th * 9.0 + 0.6 * sin(th * 3.0)) + 0.0045 * sin(th * 19.0)) * pow(vv, 1.2)
	out -= inset * maxf(smoothstep(0.0, 0.25, vv), 0.85)
	return Vector3(base.x, y, base.z) + dir * out


# The peplum is cut in three panels below her hip line: a tab over each thigh in front and one long panel round her
# back, slit apart at her front middle and at each side (the slits open from nothing at PEP_SLIT to PEP_GAP at the hem,
# piped in rose gold; at rest they read as the peplum's seams). Above the slits the panels meet in one band.
const PEP_SLIT := 1.24        # where the slits start (her hip line)
const PEP_SIDE := 1.45        # the side slits, round from her front (th)
const PEP_GAP := 0.07         # each slit's half-width at the hem (th)
const PEP_R := 0.2            # (about her radius there, to turn th into metres for the piping)


# The peplum's skin weights, by panel (0 her right front tab, 1 her left front tab, 2 the back). The band above the
# slits is the figure's trunk only (F.body_weights' bands: hips below 1.2 .. 1.33, spine, chest), the same on every
# panel, so it can't tear. Below the slits a front tab goes onto its own thigh, nearly all of it (0.9) within 6 cm:
# so a thigh lifted by a stride, the Run or the Crouch carries its tab up over it, through the slits, instead of coming
# out through the cloth. The back panel takes a third of the thighs (about what the seat under it takes, so the seat
# never shows through as a thigh swings forward).
static func _pep_weights(p: Vector3, panel: int) -> Dictionary:
	var t := 0.0
	var s := 0.0
	if panel < 2:
		t = 0.9 * smoothstep(PEP_SLIT, PEP_SLIT - 0.06, p.y)
		s = float(panel)
	else:
		t = 0.34 * smoothstep(PEP_SLIT, 0.98, p.y)
		s = smoothstep(-0.08, 0.08, p.x)
	var out := {}
	if t * s > 0.0005:
		out["upperleg.l"] = t * s
	if t * (1.0 - s) > 0.0005:
		out["upperleg.r"] = t * (1.0 - s)
	var hips := smoothstep(1.33, 1.2, p.y)
	var chest := smoothstep(1.5, 1.64, p.y)
	var spine := maxf(1.0 - hips - chest, 0.0)
	for k in [["hips", hips], ["spine", spine], ["chest", chest]]:
		if float(k[1]) * (1.0 - t) > 0.0005:
			out[k[0]] = float(k[1]) * (1.0 - t)
	return out


# How far a slit has opened at height y (th, each side of it).
static func _pep_gap(y: float) -> float:
	return PEP_GAP * pow(clampf((PEP_SLIT - y) / (PEP_SLIT - 0.98), 0.0, 1.0), 1.2)


# One panel of the peplum (satin, or the lace under it): th0..th1 round her, `rows` rows from its top down to the
# hem, each tab's corners rounded off at the hem.
static func _pep_panel(b, th0: float, th1: float, cols: int, rows: int, lace: bool) -> void:
	var grid := []
	var uvs := []
	var uv2s := []
	for i in rows + 1:
		var t := float(i) / rows
		var row := []
		var urow := []
		var u2row := []
		for j in cols + 1:
			var f := float(j) / cols
			# (the hem first, at this column's place in the panel, then the slit's opening at the height we reach)
			var th := lerpf(th0, th1, f)
			var edge := minf(th - th0, th1 - th)
			var corner := 0.022 * pow(1.0 - smoothstep(0.0, 0.2, edge), 2.0)
			var hem := _pep_hem(th) + corner
			var y := lerpf(PEP_TOP - (0.03 if lace else 0.0), hem - (0.034 if lace else 0.0), pow(t, 0.6) if lace else t)
			var g := _pep_gap(y) * (0.8 if lace else 1.0)
			th = lerpf(th0 + g, th1 - g, f)
			if lace and i == rows:
				y -= 0.012 * sqrt(absf(sin(th * 15.0)))    # its scallops
			row.append(_pep_at(y, th, 0.0055 if lace else 0.0))
			urow.append(Vector2(f, t))
			u2row.append(Vector2(minf(th - th0 - g, th1 - g - th) * PEP_R, 0.0))
		grid.append(row)
		uvs.append(urow)
		uv2s.append(u2row)
	b.grid(grid, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false, uvs, uv2s)


# The ruffled plum peplum (satin, bordered with rose-gold hearts) over a longer scalloped black lace layer.
static func _peplum_mesh() -> ArrayMesh:
	if _cache.has("peplum"):
		return _cache["peplum"]
	var b := K.Bag.new()
	var panels := [[-PEP_SIDE, 0.0, 12], [0.0, PEP_SIDE, 12], [PEP_SIDE, TAU - PEP_SIDE, 30]]
	for lace in [true, false]:
		b.group()
		if lace:
			b.paint(Color(PALETTE["lace"]), P_LACE)
		else:
			b.paint(Color(PALETTE["satin"]), P_SATIN)
		for k in 3:
			var pn: Array = panels[k]
			b.use(_pep_weights.bind(k))
			_pep_panel(b, float(pn[0]), float(pn[1]), int(pn[2]), 8 if lace else 14, lace)
	_cache["peplum"] = b.commit()
	return _cache["peplum"]


# A ring round her leg at height y, `d` out from the figure's leg (n points, from her front toward her outside).
static func _leg_ring(side: float, y: float, d: float, n: int) -> Array:
	var ring := []
	for j in n:
		ring.append(F.leg_point(side, y, TAU * j / n, d))
	return ring


const BOOT_D := 0.008      # how far the boot stands off her leg
const BOOT_TOP := 0.565


# Trousers, tall laced patent boots with turned satin cuffs, ankle straps with heart buckles, platform soles.
static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		# the trousers: the figure's legs, from inside her hips down into the boots
		b.group()
		b.paint(Color(PALETTE["trousers"]), P_TROUSERS)
		F.leg_tube(b, side, F.LEG_TOP, 0.52, 0.0025, 16, false)
		# the boot's shaft, from just under the knee down to the ankle, hugging her calf
		b.group()
		b.paint(Color(PALETTE["patent"]), P_BOOT)
		var shaft := []
		for i in 17:
			var y := lerpf(BOOT_TOP, 0.11, float(i) / 16.0)
			shaft.append(_leg_ring(side, y, lerpf(BOOT_D, 0.005, smoothstep(0.2, 0.11, y)), 16))
		b.tube(shaft, false)
		# the turned cuff: the satin lining folded out over the top
		b.group()
		b.paint(Color(PALETTE["satin"]), P_SATIN)
		var cuff := []
		for e in [[0.556, 0.0], [0.569, 0.004], [0.574, 0.009], [0.57, 0.013], [0.532, 0.015], [0.528, 0.009]]:
			var y: float = e[0]
			cuff.append(_leg_ring(side, minf(y, BOOT_TOP), BOOT_D + float(e[1]), 22).map(func(p: Vector3) -> Vector3: return Vector3(p.x, y, p.z)))
		b.tube(cuff, false)
		b.paint(Color(PALETTE["gold"]), P_GOLD)
		var ce := _leg_ring(side, 0.53, BOOT_D + 0.0145, 22)
		ce.append(ce[0])
		b.group()
		b.sweep(ce, Vector3.UP, 4, func(_i: int, j: int) -> Vector2:
			var a := TAU * j / 4.0 + PI * 0.25
			return Vector2(cos(a), sin(a)) * 0.003, false)
		# ankle straps, buckled with little rose-gold hearts on the outside
		for sy in [0.205, 0.262]:
			b.group()
			b.paint(Color(PALETTE["leather"]), P_LEATHER)
			var st := []
			for e in [[-0.0085, 0.001], [-0.007, 0.005], [0.007, 0.005], [0.0085, 0.001]]:
				st.append(_leg_ring(side, sy, BOOT_D + float(e[1]), 18).map(func(p: Vector3) -> Vector3: return p + Vector3(0, float(e[0]), 0)))
			b.tube(st, false)
			b.paint(Color(PALETTE["gold"]), P_GOLD)
			var pos := F.leg_point(side, sy, 1.33, BOOT_D + 0.006)
			var c := F.leg_center(side, sy)
			var out := Vector3(pos.x - c.x, 0.0, pos.z - c.z).normalized()
			_pillow(b, Transform3D(Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out), pos), 0.024, 0.007, 16, 3)
		# the foot: an almond toe, the heel raised on a block, a platform sole
		b.group()
		b.paint(Color(PALETTE["patent"]), P_BOOT)
		var x0 := F.HIP_X * side
		var frings := []
		var nf := 13
		for i in nf + 1:
			var u := float(i) / nf
			var z := lerpf(-0.1, 0.165, u)
			var bot := lerpf(0.046, 0.02, smoothstep(0.12, 0.5, u))
			var tp := K.curve([[0.0, 0.15], [0.2, 0.19], [0.42, 0.142], [0.62, 0.085], [0.82, 0.056], [1.0, 0.034]], u)
			var w := K.curve(FOOT_W, u)
			var cy := (bot + tp) * 0.5
			var h := (tp - bot) * 0.5
			var ring := []
			for j in 14:
				var a := TAU * j / 14.0
				var yy := sin(a)
				yy = yy if yy > 0.0 else -pow(-yy, 0.5)   # (flat underneath)
				ring.append(Vector3(x0 + cos(a) * w, cy + yy * h, z))
			frings.append(ring)
		b.tube(frings, true)
		# the sole: a platform under the ball of the foot running back into a block heel
		b.group()
		b.paint(Color(PALETTE["sole"]), P_SOLE)
		var srings := []
		for e in [[0.0, 0.0], [0.15, 0.004], [0.88, 0.004], [1.0, 0.0]]:
			var ring := []
			for k in 24:
				var ph := TAU * k / 24.0
				var u := 0.5 - 0.5 * cos(ph)
				var w := K.curve(FOOT_W, u)
				var z := lerpf(-0.1, 0.165, u)
				var bot := lerpf(0.046, 0.02, smoothstep(0.12, 0.5, u))
				var heel := 1.0 - smoothstep(0.17, 0.24, u)
				var arch := smoothstep(0.24, 0.5, u)
				var floor_y := lerpf(lerpf(bot - 0.017, 0.003, heel), 0.003, arch)
				var y := lerpf(floor_y, bot + 0.004, float(e[0]))
				var g := float(e[1])
				ring.append(Vector3(x0 + sin(ph) * (w + g), y, z - cos(ph) * g))
			srings.append(ring)
		b.tube(srings, true)
	_cache["legs"] = b.commit()
	return _cache["legs"]


const FOOT_W := [[0.0, 0.027], [0.12, 0.035], [0.35, 0.037], [0.62, 0.04], [0.84, 0.031], [1.0, 0.009]]


# The belt's heart buckle (a glitter stone) and the chain swag swaying at her left hip, rigid on the spine (the belt
# rides it: F.rule's trunk at the waist).
static func _hip_bits() -> ArrayMesh:
	if _cache.has("hip_bits"):
		return _cache["hip_bits"]
	_marks.clear()
	var b := K.Bag.new()
	b.use(_rigid)
	var s0: int = b.v.size()
	var bc := _tp(BELT_Y, PI * 0.5, 0.0145) + Vector3(0, 0, 0.006)
	var j: Array = _jewel(b, Transform3D(Basis(), bc), 0.054, 0.013, 0.6)
	_move(b, s0, bc, M_STILL, 0.0, j[2])
	# the swag: from beside the buckle round her left hip, hanging over the peplum
	var pts := []
	var th0 := 0.3
	var th1 := 1.85
	for i in 11:
		var t := float(i) / 10.0
		var th := lerpf(th0, th1, t)
		var y := BELT_Y - 0.018 - 0.1 * sin(PI * t)
		var env := _pep_at(y, th, 0.0, false)
		var vv := clampf((PEP_TOP - y) / (PEP_TOP - _pep_hem(th)), 0.0, 1.0)
		var dir := Vector3(env.x, 0.0, env.z).normalized()
		pts.append(env + dir * (0.006 + 0.017 * pow(vv, 1.2) + 0.012 * smoothstep(0.0, 0.2, vv)))
	var s1: int = b.v.size()
	_chain(b, pts, 0.012, 0.0019, Vector3(sin(1.0), 0, cos(1.0)))
	var A: Vector3 = pts[0]
	var E: Vector3 = pts[10]
	var mid: Vector3 = pts[5]
	_move(b, s1, A, M_CHAIN, 0.7, _swing_axis(A, E, mid, Vector3(mid.x, 0, mid.z).normalized()))
	_cache["hip_bits"] = _commit_bits(b)
	return _cache["hip_bits"]


# A little heart on a jump ring swinging from the outside of each boot's cuff (rigid on the shin).
static func _boot_charm(side: float) -> ArrayMesh:
	var key := "charm_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	_marks.clear()
	var b := K.Bag.new()
	b.use(_rigid)
	var hook := F.leg_point(side, 0.53, 1.23, BOOT_D + 0.02)
	var c := F.leg_center(side, 0.53)
	var out := Vector3(hook.x - c.x, 0.0, hook.z - c.z).normalized()
	b.paint(Color(PALETTE["gold"]), B_GOLD)
	_ring(b, hook + Vector3(0, -0.008, 0), Vector3.DOWN, Vector3.BACK, 0.008, 0.0065, 0.0016, 10, 4)
	var xf := Transform3D(Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out), hook + Vector3(0, -0.032, 0) + out * 0.002)
	var s0 := 0
	var j: Array = _jewel(b, xf, 0.034, 0.009, 0.6, B_GEM, 0.7)
	_move(b, s0, hook, M_SWING, 0.5 + 0.2 * side, j[2])
	_cache[key] = _commit_bits(b)
	return _cache[key]


# ---------------- the tail ----------------

# From the small of her back just below the belt (on her new seat), out over the peplum, down and round to her left, curling up
# behind her hip; rigid on the spine and moved by BITS_SHADER (M_TAIL: it sways all the time, now and then flicks).
const TAIL := [Vector3(0, 1.36, -0.085), Vector3(0, 1.35, -0.165), Vector3(0.005, 1.29, -0.265), Vector3(0.03, 1.18, -0.35),
	Vector3(0.08, 1.08, -0.41), Vector3(0.15, 1.035, -0.45), Vector3(0.22, 1.055, -0.48), Vector3(0.27, 1.135, -0.49),
	Vector3(0.29, 1.235, -0.48)]


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	_marks.clear()
	var b := K.Bag.new()
	b.use(_rigid)
	var path := K.spline(TAIL, 48)
	var n := path.size()
	var along := [0.0]
	for i in range(1, n):
		along.append(float(along[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	var total: float = along[-1]
	var fr := K.frames(path, Vector3.UP)
	var rings := []
	var ts := []
	for i in n:
		var t := float(along[i]) / total
		var r := lerpf(0.021, 0.0085, pow(t, 0.8)) * (1.0 + 0.4 * exp(-t * 14.0))
		var ring := []
		for j in 9:
			var a := TAU * j / 9.0
			ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * r + (fr[i][1] as Vector3) * sin(a) * r)
		rings.append(ring)
		ts.append(t)
	b.group()
	_tube_a(b, rings, ts, Color(PALETTE["tail"]), B_TAIL, true)
	var at := func(t: float) -> int: return clampi(int(round(t * (n - 1))), 1, n - 2)
	# a rose-gold cuff near the tip and a pink bow above it
	var ci: int = at.call(0.86)
	var ct := ((path[ci + 1] as Vector3) - (path[ci - 1] as Vector3)).normalized()
	var crr := lerpf(0.021, 0.0085, pow(float(along[ci]) / total, 0.8)) + 0.0035
	b.paint(Color(PALETTE["gold"], float(along[ci]) / total), B_GOLD)
	_ring(b, path[ci], fr[ci][0], fr[ci][1], crr, crr, 0.0028, 12, 5)
	b.paint(Color(PALETTE["gold"], float(along[ci]) / total), B_GOLD)
	_ring(b, (path[ci] as Vector3) + ct * 0.008, fr[ci][0], fr[ci][1], crr, crr, 0.0022, 12, 4)
	var bi: int = at.call(0.76)
	var bt := float(along[bi]) / total
	var s_bow: int = b.v.size()
	var btan := ((path[bi + 1] as Vector3) - (path[bi - 1] as Vector3)).normalized()
	var bface := (Vector3(0.6, 0.15, -1.0) - btan * Vector3(0.6, 0.15, -1.0).dot(btan)).normalized()
	var bw := 0.06
	# (the bow is built facing +Z at the origin, then turned to face out from the tail)
	var tb := K.Bag.new()
	_bow(tb, Vector3.ZERO, bw)
	var bx := btan.cross(bface).normalized()
	var bxf := Transform3D(Basis(bx, btan, bface), (path[bi] as Vector3) + bface * 0.011)
	for i in tb.v.size():
		b.paint(Color(tb.col[i].r, tb.col[i].g, tb.col[i].b, bt), tb.part[i])
		b.add(bxf * tb.v[i])
	for i in range(0, tb.idx.size(), 3):
		b.idx.append_array([s_bow + tb.idx[i], s_bow + tb.idx[i + 1], s_bow + tb.idx[i + 2]])
	# the spade: a puffed heart, the tail running into its notch, its point carrying on
	var tip: Vector3 = path[n - 1]
	var tdir := ((path[n - 1] as Vector3) - (path[n - 4] as Vector3)).normalized()
	var face := Vector3(0.55, 0.0, -1.0).normalized()
	face = (face - tdir * face.dot(tdir)).normalized()
	var xa := (-tdir).cross(face).normalized()
	b.paint(Color(PALETTE["spade"], 1.0), B_SPADE)
	_pillow(b, Transform3D(Basis(xa, -tdir, face), tip + tdir * 0.044), 0.115, 0.028, 26, 5)
	b.paint(Color(PALETTE["gold"], 1.0), B_GOLD)
	# a rose-gold rim round it
	var ol := _heart2(36)
	var rim := []
	for q: Vector2 in ol:
		rim.append(Transform3D(Basis(xa, -tdir, face), tip + tdir * 0.044) * Vector3(q.x * 0.115, q.y * 0.115, 0.0))
	rim.append(rim[0])
	b.group()
	b.sweep(rim, face, 4, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 4.0
		return Vector2(cos(a), sin(a)) * 0.0032, false)
	_move(b, 0, path[0], M_TAIL, 0.0)
	_cache["tail"] = _commit_bits(b)
	return _cache["tail"]


# ---------------- head extras: her earrings ----------------

# A rose-gold hoop through each earlobe (sara_head.gd's ANCHORS "ear_l" / "ear_r") and a heart swinging from it.
static func _earrings(sk: Skeleton3D, head) -> void:
	var anchors: Dictionary = head.ANCHORS if "ANCHORS" in head.get_script_constant_map() else {}
	if not anchors.has("ear_l") or not anchors.has("ear_r"):
		return
	var key := "ears_%s_%s" % [str(anchors["ear_l"]), str(anchors["ear_r"])]
	if not _cache.has(key):
		_marks.clear()
		var b := K.Bag.new()
		b.use(_rigid)
		for e in ["ear_l", "ear_r"]:
			var at: Vector3 = anchors[e]
			var side := signf(at.x)
			var s0: int = b.v.size()
			b.paint(Color(PALETTE["gold"]), B_GOLD)
			_ring(b, at + Vector3(0, -0.006, 0), Vector3.DOWN, Vector3.BACK, 0.0075, 0.0068, 0.0014, 12, 4)
			var face := Vector3(side * 0.55, 0, 1.0).normalized()
			var xf := Transform3D(Basis(Vector3.UP.cross(face).normalized(), Vector3.UP, face), at + Vector3(0, -0.03, 0.002))
			var j: Array = _jewel(b, xf, 0.026, 0.0075, 0.6, B_GEM, 0.7)
			_move(b, s0, at, M_SWING, 0.25 + 0.3 * side, j[2])
		_cache[key] = _commit_bits(b)
	K.hang(sk, "head", "SaraD_Earrings", _cache[key], bits_mat())


# ---------------- her horns: the crown slot ----------------

# Glossy, ridged, swept back and up from the top of her head, curling out and down at the tips; a rose-gold hoop
# with a violet heart swinging from her left one. Built from the hull (scaled to its width, set on its top), so
# any head can wear them. In the head bone's space.
const HORN_REL := [Vector3(0, 0, 0), Vector3(0.018, 0.035, -0.006), Vector3(0.042, 0.064, -0.022), Vector3(0.066, 0.082, -0.048),
	Vector3(0.084, 0.088, -0.078), Vector3(0.094, 0.086, -0.105), Vector3(0.101, 0.092, -0.128), Vector3(0.104, 0.108, -0.142)]
const HORN_RINGS := 9.0


static func _horn_r(u: float) -> float:
	return 0.027 * pow(1.0 - u, 0.75) + 0.002


static func crown(hl: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SaraTallHorns"
	var top := -INF
	var hs := 0.0
	for p in hl:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	if hl.is_empty():
		top = 0.36
		hs = 0.15
	var zf := -INF
	var zb := INF
	for p in hl:
		if p.y > top - 0.12:
			zf = maxf(zf, p.z)
			zb = minf(zb, p.z)
	var cz := (zf + zb) * 0.5 if zf > zb else 0.0
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = _horn_mesh(hl, top, hs, cz)
	mi.material_override = bits_mat()
	n.add_child(mi)
	return n


static func _horn_mesh(hl: PackedVector3Array, top: float, hs: float, cz: float) -> ArrayMesh:
	var key := "horns_%.4f_%.4f_%.4f_%d" % [top, hs, cz, hl.size()]
	if _cache.has(key):
		return _cache[key]
	_marks.clear()
	var k := hs / 0.13
	var b := K.Bag.new()
	b.use(_rigid)
	var centre := Vector3(0, top - 0.17 * k, cz)
	for side: float in [-1.0, 1.0]:
		# the root: on the head (the hull point nearest where it should be), sunk in a little
		var want := Vector3(0.065 * k * side, top - 0.035 * k, cz + 0.03 * k)
		var best := want
		var bd := INF
		for p in hl:
			var d := p.distance_squared_to(want)
			if d < bd:
				bd = d
				best = p
		var root := best + (centre - best).normalized() * _horn_r(0.0) * k * 0.9
		var pts := []
		for q: Vector3 in HORN_REL:
			pts.append(root + Vector3(q.x * side, q.y, q.z) * k)
		var path := K.spline(pts, 34)
		var cnt := path.size()
		b.group()
		b.paint(Color(PALETTE["horn"]), B_HORN)
		b.sweep(path, Vector3(side, 0.3, 0).normalized(), 12, func(i: int, j: int) -> Vector2:
			var u := float(i) / (cnt - 1)
			var ph := TAU * j / 12.0
			var ridge := 1.0 + 0.07 * pow(0.5 + 0.5 * cos(TAU * u * HORN_RINGS), 4.0) * (1.0 - smoothstep(0.78, 0.94, u))
			var tw := u * PI * 0.6
			var shape := 1.0 - 0.12 * cos(2.0 * (ph - tw)) + 0.14 * pow(maxf(cos(ph - tw), 0.0), 6.0)
			var r := _horn_r(u) * k * ridge * shape
			if i == cnt - 1:
				r *= 0.2
			return Vector2(cos(ph), sin(ph)) * r, true)
		if side > 0.0:
			# the charm: a hoop through a piercing on the underside, halfway along, and a violet heart on it
			var hi := int(cnt * 0.45)
			var c: Vector3 = path[hi]
			var tg := ((path[hi + 1] as Vector3) - (path[hi - 1] as Vector3)).normalized()
			var down := (Vector3.DOWN - tg * Vector3.DOWN.dot(tg)).normalized()
			var hook := c + down * _horn_r(0.5) * k * 0.7
			var s0: int = b.v.size()
			b.paint(Color(PALETTE["gold"]), B_GOLD)
			var R := 0.012 * k
			_ring(b, hook + down * R * 0.85, down, tg, R, R * 0.9, 0.0022 * k, 14, 5)
			var face := Vector3(1.0, 0.0, 0.7).normalized()
			face = (face - Vector3.DOWN * face.dot(Vector3.DOWN)).normalized()
			var xf := Transform3D(Basis(Vector3.UP.cross(face).normalized(), Vector3.UP, face), hook + Vector3(0, -2.0 * R - 0.021 * k, 0))
			var j: Array = _jewel(b, xf, 0.044 * k, 0.012 * k, 0.6, B_VIOLET)
			_move(b, s0, hook, M_SWING, 0.8, j[2])
	_cache[key] = _commit_bits(b)
	return _cache[key]


# ---------------- her wings ----------------

const WING_ROOT := Vector3(0.09, 1.68, -0.135)
const WING_SCALE := 0.98
# the wing's bones in its own space (x out from her back, y up, z toward her front): shoulder, elbow, wrist, and
# each finger's [middle, tip] from the wrist
const WS := Vector3(0.0, 0.0, 0.0)
const WE := Vector3(0.3, 0.32, -0.07)
const WW := Vector3(0.62, 0.6, -0.05)
const WFINGERS := [
	[Vector3(0.28, 0.24, 0.0), Vector3(0.56, 0.4, -0.04)],
	[Vector3(0.36, 0.02, -0.01), Vector3(0.74, -0.08, -0.06)],
	[Vector3(0.28, -0.26, -0.01), Vector3(0.56, -0.56, -0.06)],
	[Vector3(0.1, -0.45, -0.01), Vector3(0.15, -0.94, -0.05)],
]
# hearts of light in the membrane: [panel, along, across, size]; they light in this order
const WING_HEARTS := [[3, 0.42, 0.55, 0.05], [3, 0.72, 0.6, 0.064], [2, 0.5, 0.5, 0.058], [1, 0.44, 0.5, 0.045],
	[0, 0.6, 0.5, 0.048], [2, 0.82, 0.5, 0.044], [1, 0.78, 0.46, 0.054], [0, 0.86, 0.45, 0.034]]


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mem := MeshInstance3D.new()
		mem.name = "Membrane"
		mem.mesh = _membrane_mesh(side)
		mem.material_override = _membrane_mat()
		wing.add_child(mem)
		var bones := MeshInstance3D.new()
		bones.name = "Bones"
		bones.mesh = _wing_bones(side)
		bones.material_override = bits_mat()
		wing.add_child(bones)
	return n


static func _ribs() -> Array:
	var out := []
	for f in WFINGERS:
		out.append(K.spline([WW, WW + (f[0] as Vector3), WW + (f[1] as Vector3)], 14))
	out.append(K.spline([WW, WE, WS], 14))
	return out


static func _along(pts: Array, u: float) -> Vector3:
	var f := u * (pts.size() - 1)
	var i := mini(int(f), pts.size() - 2)
	return (pts[i] as Vector3).lerp(pts[i + 1], f - i)


# A point of the membrane: panel pi (between rib pi and pi + 1), u from the wrist out, v across.
static func _membrane_at(ribs: Array, pi: int, u: float, v: float) -> Vector3:
	var pa := _along(ribs[pi], u)
	var pb := _along(ribs[pi + 1], u)
	var p := pa.lerp(pb, v)
	var bow := sin(PI * v)
	var sag := -0.12 if pi == 3 else 0.24
	p = p.lerp((ribs[pi] as Array)[0], sag * bow * pow(u, 3.0))
	p.z -= 0.05 * bow * sin(PI * minf(u * 1.15, 1.0)) * (pa.distance_to(pb) / 0.6)
	return p


static func _membrane_mesh(side: float) -> ArrayMesh:
	var key := "membrane_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(_rigid)
	var ribs := _ribs()
	var rows := 12
	var cols := 8
	for pi in 4:
		b.group()
		var idx := []
		for r in rows + 1:
			var u := float(r) / rows
			var row := []
			for c in cols + 1:
				var v := float(c) / cols
				var p := _membrane_at(ribs, pi, u, v)
				b.paint(Color(sin(PI * v), 0, 0, 1), 0.0)
				row.append(b.add(Vector3(p.x * side, p.y, p.z) * WING_SCALE, Vector2(u, pi + v * 0.999)))
			idx.append(row)
		for r in rows:
			for c in cols:
				b.tri(idx[r][c], idx[r][c + 1], idx[r + 1][c + 1], Vector3.BACK)
				b.tri(idx[r][c], idx[r + 1][c + 1], idx[r + 1][c], Vector3.BACK)
	_cache[key] = WingMotion.tag(b.commit_rigid(), _wing_desc())
	return _cache[key]


# The wing's joints for wing_motion.gd (shoulder, elbow, wrist, the fingers), scaled as the meshes are: the membrane
# and the bones are skinned onto the same little skeleton, so they fold together like a bat's.
static func _wing_desc() -> Dictionary:
	var fingers := []
	for f in WFINGERS:
		fingers.append([(f[0] as Vector3) * WING_SCALE, (f[1] as Vector3) * WING_SCALE])
	return WingMotion.membrane(WS * WING_SCALE, WE * WING_SCALE, WW * WING_SCALE, fingers)


static func _membrane_mat() -> ShaderMaterial:
	var ribs := _ribs()
	var spots := PackedVector4Array()
	for i in WING_HEARTS.size():
		var s: Array = WING_HEARTS[i]
		var p := _membrane_at(ribs, int(s[0]), float(s[1]), float(s[2])) * WING_SCALE
		spots.append(Vector4(absf(p.x), p.y, float(s[3]) * WING_SCALE, float(i)))
	return K.material("sarad_membrane", MEMBRANE_SHADER, {"spots": spots, "rose_col": Color(PALETTE["rose"]),
			"violet_col": Color(PALETTE["wing_violet"]), "bone_col": Color(PALETTE["bone"]), "glow_col": Color("#ffb0d4")})


# The wing's bones: plum-black satin-matte leather, rose-gold rings at the elbow and wrist, rose-gold claws.
static func _wing_bones(side: float) -> ArrayMesh:
	var key := "wingbones_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	_marks.clear()
	var b := K.Bag.new()
	b.use(_rigid)
	var m := Vector3(side, 1.0, 1.0) * WING_SCALE
	var tube := func(pts: Array, n: int, r: Callable, sides: int) -> void:
		var path := []
		for p: Vector3 in K.spline(pts, n):
			path.append(p * m)
		b.group()
		b.round_tube(path, Vector3.BACK, sides, func(t: float) -> float: return float(r.call(t)) * WING_SCALE)
	b.paint(Color(PALETTE["bone"]), B_BONE)
	tube.call([Vector3(-0.09, -0.035, 0.065), Vector3(-0.02, 0.0, 0.0), WE * 0.45], 8, func(t: float) -> float: return lerpf(0.062, 0.038, t), 10)
	tube.call([WE * 0.4, WE * 0.75, WE], 8, func(t: float) -> float: return lerpf(0.038, 0.029, t), 9)
	tube.call([WE, WE.lerp(WW, 0.5) + Vector3(0, 0.02, 0.01), WW], 12, func(t: float) -> float: return lerpf(0.03, 0.023, t) + 0.006 * exp(-pow((t - 0.5) * 5.0, 2.0)), 8)
	for f in WFINGERS:
		tube.call([WW, WW + (f[0] as Vector3), WW + (f[1] as Vector3)], 12, func(t: float) -> float: return lerpf(0.018, 0.0055, t) + 0.004 * exp(-pow((t - 0.5) * 6.0, 2.0)), 6)
	# knuckles
	for c: Vector3 in [WE, WW]:
		b.group()
		b.blob(c * m, 5, 8, func(d: Vector3) -> Vector3: return d * 0.036 * WING_SCALE)
	# rose gold: rings at the elbow and wrist, the claws and a hooked thumb
	b.paint(Color(PALETTE["gold"]), B_GOLD)
	var fa := (WW - WE).normalized()
	for jn in [[WE + fa * 0.045, 0.034], [WE + fa * 0.06, 0.032], [WW - fa * 0.05, 0.028]]:
		var c: Vector3 = jn[0]
		var r: float = jn[1]
		var ax := (fa * m).normalized()
		var p1 := ax.cross(Vector3.BACK).normalized()
		var p2 := ax.cross(p1).normalized()
		_ring(b, c * m, p1, p2, r * WING_SCALE, r * WING_SCALE, 0.0045 * WING_SCALE, 12, 4)
	tube.call([WW + Vector3(0.0, 0.03, 0.02), WW + Vector3(0.02, 0.11, 0.05), WW + Vector3(0.065, 0.15, 0.025)], 8, func(t: float) -> float: return 0.018 * (1.0 - t * 0.95), 7)
	for f in WFINGERS:
		var tip: Vector3 = WW + (f[1] as Vector3)
		var dir := ((f[1] as Vector3) - (f[0] as Vector3)).normalized()
		tube.call([tip - dir * 0.01, tip + dir * 0.035 + Vector3(0, -0.008, -0.008), tip + dir * 0.05 + Vector3(0, -0.028, -0.016)], 6, func(t: float) -> float: return 0.008 * (1.0 - t * 0.95), 6)
	_cache[key] = WingMotion.tag(_commit_bits(b), _wing_desc())
	return _cache[key]


# ---------------- materials ----------------

static func _body_mat(skin: String, two_sided: bool) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	params["skin_col"] = Color(skin)
	return K.material("sarad" + ("2" if two_sided else ""), ("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + F.bone_code() + BODY_SHADER, params)


static func bits_mat() -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return K.material("sarad_bits", BITS_SHADER, params)


const BODY_SHADER := """
uniform vec3 skin_col; uniform vec3 satin_col; uniform vec3 satin_deep_col; uniform vec3 satin_hi_col; uniform vec3 lining_col;
uniform vec3 leather_col; uniform vec3 leather_hi_col; uniform vec3 trousers_col; uniform vec3 patent_col; uniform vec3 sole_col;
uniform vec3 gold_col; uniform vec3 gold_light_col; uniform vec3 net_col; uniform vec3 lace_col; uniform vec3 velvet_col;
uniform vec3 nails_col; uniform vec3 heart_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// a heart, its point at (0, 0), lobes up to about y = 1.1, about 1.2 wide (negative inside)
float sd_heart(vec2 p) {
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) { return length(p - vec2(0.25, 0.75)) - 0.35355; }
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}

// Sara's sparkly green heart: q from its middle, s its height; colour and coverage, glow out
vec4 green_heart(vec2 q, float s, vec3 at, out vec3 glow) {
	float d = sd_heart(q / s + vec2(0.0, 0.55)) * s;
	float fw = max(fwidth(d), 1e-5);
	float cov = 1.0 - smoothstep(-fw, fw, d);
	glow = vec3(0.0);
	if (d > 0.01) { return vec4(0.0); }
	float edge = 1.0 - smoothstep(0.0018 - fw, 0.0018 + fw, abs(d + 0.0018));
	float t = clamp(q.y / s + 0.55, 0.0, 1.0);
	vec3 base = mix(vec3(0.03, 0.4, 0.17), vec3(0.32, 0.92, 0.5), smoothstep(0.0, 0.9, t));
	vec3 gc = floor(at * 380.0);
	float r = h3(gc);
	float near = 1.0 - smoothstep(0.4, 1.2, length(fwidth(at * 380.0)));
	float tw = pow(max(sin(TIME * (1.3 + 2.2 * r) + r * 40.0), 0.0), 14.0) * step(0.5, r) * near;
	vec3 c = base * (0.82 + 0.36 * h3(gc + 7.0) * near) + vec3(0.75, 1.0, 0.82) * tw;
	c = mix(c, gold_col, edge);
	glow = (vec3(0.6, 1.0, 0.72) * (tw * 1.6 + 0.04) + base * 0.15) * cov;
	return vec4(c, cov);
}

// criss-cross lacing over a gap: lx across (0 = the middle), y up; W half its width, P its repeat.
// Returns [ribbon, eyelet, gap]
vec3 lacing(float lx, float y, float W, float P, float gap) {
	float u = lx / W;
	float v = y / P;
	float on = step(abs(u), 1.0);
	float la = band(fract(v + 0.5 * u) - 0.5, 0.12) * on;
	float lb = band(fract(v - 0.5 * u) - 0.5, 0.12) * on;
	// over and under: the strands take turns on top
	float top = step(0.5, fract(v * 0.5 + 0.25 * sign(u)));
	float rib = max(la * mix(0.8, 1.0, top), lb * mix(1.0, 0.8, top));
	vec2 e = vec2((abs(lx) - W) / (W * 0.24), (fract(v) - 0.5) * P / (W * 0.24));
	float ring = band(length(e) - 0.75, 0.25);
	float g = 1.0 - smoothstep(gap * 0.85, gap * 1.15, abs(lx));
	return vec3(clamp(rib, 0.0, 1.0), ring, g);
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.6;
	float spec = 0.4;
	float metal = 0.0;
	float gold = 0.0;
	float rim = 0.15;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 2.0);
	float sky = smoothstep(-0.3, 0.8, reflect(-wv, wn).y);
	float ax = abs(rp.x);
	if (part < 0.5) {
		// skin: her hands, nails painted plum
		c = skin_col * (0.96 + 0.06 * n3(rp * 140.0));
		rough = 0.72;
		spec = 0.25;
		back = skin_col * vec3(0.5, 0.2, 0.3) * 0.2;
		// (tall_figure.gd's hand: fingers from x 1.072, lengths 0.08 / 0.09 / 0.085 / 0.068 front to back, the thumb
		// forward of them reaching x 1.062)
		float fl = rp.z > 0.0187 ? 0.08 : (rp.z > 0.0017 ? 0.09 : (rp.z > -0.0153 ? 0.085 : 0.068));
		float nail = step(1.072 + fl - 0.016, ax) + step(1.046, ax) * step(0.044, rp.z);
		// fingerless gloves of black lace: a sheer net with little flowers, a scalloped edge over her knuckles, the
		// thumb bare from its middle
		float thumb = step(0.042, rp.z) * step(1.01, ax);
		float gedge = 1.064 + 0.0035 * abs(sin(rp.z * 420.0));
		if (ax < gedge && thumb < 0.5 && ax > 0.9) {
			vec2 gq = vec2(ax, atan(rp.y - 1.819, rp.z) * 0.02) / 0.0085;
			gq.y += 0.5 * mod(floor(gq.x), 2.0);
			vec2 gf = fract(gq) - 0.5;
			float gr = length(gf);
			float petals = 1.0 - smoothstep(0.0, 0.08, gr - 0.3 * (0.55 + 0.45 * cos(atan(gf.y, gf.x) * 5.0)));
			vec2 nq = vec2(ax, rp.z + rp.y) / 0.0026;
			float gnet = max(band(fract(nq.x + nq.y) - 0.5, 0.14), band(fract(nq.x - nq.y) - 0.5, 0.14));
			gnet = mix(gnet, 0.3, smoothstep(0.2, 0.5, length(fwidth(nq))));
			float rim_l = band(ax - gedge + 0.003, 0.0018);
			float cov = clamp(max(max(petals * 0.95, gnet * 0.75), rim_l) + 0.22, 0.0, 1.0);
			c = mix(c, lace_col * (0.9 + 0.5 * petals), cov);
			c = mix(c, satin_hi_col * 0.35, petals * fres * 0.5);
			rough = mix(rough, 0.6, cov);
			back *= 1.0 - cov;
		}
		if (nail > 0.5) { c = nails_col * (0.8 + 0.3 * sky) + satin_hi_col * 0.25 * pow(sky, 6.0); rough = 0.12; spec = 0.6; back = vec3(0.0); }
	} else if (part < 1.5) {
		float front = smoothstep(-0.03, 0.05, rp.z);
		float arc = sqrt(max(1.0 - pow(1.0 - clamp(ax / 0.08, 0.0, 1.0), 2.0), 0.0));
		float nf = ax < 0.08 ? 1.68 + 0.04 * arc : 1.72 - 0.016 * smoothstep(0.08, 0.17, ax);
		float neck = mix(1.7, nf, front);
		float ang = atan(rp.x, rp.z - 0.005);   // 0 = her front
		if (rp.y > neck) {
			// a sheer black net over her skin, flocked with tiny velvet hearts
			vec2 q = vec2(ang * 0.11, rp.y);
			float k = 1.0 / 0.0052;
			float fw = fwidth((q.x + q.y) * k);
			float l1 = 0.5 - abs(fract((q.x + q.y) * k) - 0.5);
			float l2 = 0.5 - abs(fract((q.x - q.y) * k) - 0.5);
			float net = max(1.0 - smoothstep(0.07 - fw, 0.07 + fw, l1), 1.0 - smoothstep(0.07 - fw, 0.07 + fw, l2));
			net = mix(net, 0.3, smoothstep(0.25, 0.7, fw));
			c = mix(skin_col * 0.8, net_col, 0.22);
			c = mix(c, net_col, net * 0.85);
			vec2 cell = vec2(0.026, 0.024);
			vec2 g = q / cell;
			g.x += 0.5 * mod(floor(g.y), 2.0);
			vec2 f = (fract(g) - 0.5) * cell;
			float hd = sd_heart(f / 0.0062 + vec2(0.0, 0.55)) * 0.0062;
			c = mix(c, net_col * 0.7, inside(hd) * 0.95);
			c *= (1.0 - 0.25 * smoothstep(1.84, 1.9, rp.y)) * bone_ao(rp);
			rough = 0.6;
			spec = 0.3;
			back = skin_col * vec3(0.4, 0.15, 0.25) * 0.2;
			// a keyhole in the net, a teardrop from the sweetheart's point up over her cleavage, piped in rose gold
			float ky = (rp.y - 1.68) / 0.1;
			if (rp.z > 0.05 && ky > 0.0 && ky < 1.0) {
				float kd = 0.027 * sin(3.14159 * pow(max(ky, 0.0), 0.72)) - ax;
				if (kd > 0.0) {
					c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
					rough = 0.5;
					spec = 0.4;
					back = skin_col * vec3(0.55, 0.22, 0.16) * 0.45;
				}
				c = mix(c, gold_col * (0.8 + 0.35 * n3(rp * 300.0)), band(kd + 0.0004, 0.0011) * smoothstep(0.0, 0.04, ky));
			}
		} else if (rp.y > 1.385) {
			// the corset: plum satin in panels with boning, laced front and back with rose-gold ribbon
			c = satin_col * (0.92 + 0.12 * n3(rp * vec3(30.0, 90.0, 30.0)));
			float seam_d = abs(fract((abs(ang) - 0.23) / 0.33 + 0.5) - 0.5) * 0.33 * 0.12;
			float bone = band(seam_d, 0.0035);
			c = mix(c, satin_hi_col * 0.55, bone * 0.25);
			c = mix(c, satin_deep_col, band(seam_d, 0.0007) * 0.8);
			c = mix(c, satin_hi_col, fres * 0.35 + 0.05 * pow(max(dot(reflect(-wv, wn), vec3(0.0, 0.6, 0.8)), 0.0), 4.0));
			// (a softer sheen than the peplum's: sharper, the sky's reflection lay across the top of her bust as a white bar)
			rough = 0.62;
			spec = 0.22;
			rim = 0.08;
			float lu = abs(ang) < 1.5708 ? ang : (ang > 0.0 ? ang - 3.14159 : ang + 3.14159);
			float lx = lu * (abs(ang) < 1.5708 ? 0.15 : 0.13);
			float gw = 0.0035 + 0.0022 * smoothstep(1.45, 1.69, rp.y) * front;
			vec3 lc = lacing(lx, rp.y, 0.012, 0.024, gw);
			c = mix(c, net_col * 1.5 + satin_deep_col * 0.5, lc.z);
			c = mix(c, gold_col * 0.95, lc.x);
			gold = max(gold, lc.y);
			rough = mix(rough, 0.4, lc.x);
			// piped along its foot, under the belt
			gold = max(gold, band(rp.y - 1.387, 0.0012));
			// Sara's green heart, low on her left side
			vec3 gl;
			vec4 gh = green_heart(vec2(rp.x - 0.09, rp.y - 1.48), 0.024, rp, gl);
			if (rp.z > 0.0) { c = mix(c, gh.rgb, gh.a); emit += gl; if (gh.a > 0.5) { rough = 0.3; spec = 0.7; } }
		} else {
			// the trousers' top: the legs' twill and sheen
			float tw = 0.5 + 0.5 * sin((rp.y * 1.0 + rp.x * 0.6 + rp.z * 0.6) * 2400.0);
			tw = mix(tw, 0.5, smoothstep(0.3, 0.8, fwidth(rp.y * 2400.0) / 6.28));
			c = trousers_col * (0.9 + 0.14 * tw);
			c = mix(c, satin_hi_col * 0.6, fres * 0.45 + 0.06 * pow(sky, 3.0));
			rough = 0.55;
			spec = 0.35;
		}
	} else if (part < 2.5) {
		// leather: sleeves, shoulder caps, the belt, straps
		c = leather_col * (0.85 + 0.25 * n3(rp * 260.0));
		c = mix(c, leather_hi_col, fres * 0.4 + 0.1 * pow(sky, 4.0));
		rough = 0.45 + 0.15 * n3(rp * 80.0);
		spec = 0.4;
		rim = 0.3;
	} else if (part < 3.5) {
		if (FRONT_FACING) {
			// the bolero: leather, topstitched in rose gold along its edges, seamed down the back
			c = leather_col * (0.85 + 0.25 * n3(rp * 260.0));
			c = mix(c, leather_hi_col, fres * 0.45 + 0.12 * pow(sky, 4.0));
			float dash = step(0.45, fract((rp.x + rp.y + rp.z) / 0.0065));
			float st = band(UV.y - 0.03, 0.004) + band(min(UV.x, 1.0 - UV.x) - 0.012, 0.0016) * step(0.02, UV.y);
			if (ax > 0.5) { st = 0.0; }
			float bs = band(ax - 0.07 - 0.05 * smoothstep(1.7, 1.87, rp.y), 0.0009) * step(rp.z, -0.03) * step(ax, 0.5);
			c = mix(c, leather_col * 0.5, bs);
			c = mix(c, gold_col * 0.9, clamp(st, 0.0, 1.0) * dash * 0.75);
			rough = 0.45 + 0.15 * n3(rp * 80.0);
			spec = 0.4;
			rim = 0.3;
		} else {
			// its plum satin lining
			c = lining_col * (0.65 + 0.3 * n3(rp * vec3(40.0, 120.0, 40.0)));
			rough = 0.35;
			spec = 0.5;
		}
	} else if (part < 4.5) {
		// satin: the peplum, the boots' turned cuffs
		c = satin_col * (0.92 + 0.12 * n3(rp * vec3(40.0, 15.0, 40.0)));
		c = mix(c, satin_hi_col, fres * 0.4 + 0.1 * pow(sky, 3.0));
		rough = 0.4;
		spec = 0.5;
		if (rp.y > 0.8 && ax < 0.45) {
			// the peplum's border: a rose-gold edge, a fine line above it and a row of little rose-gold hearts between
			float ang = atan(rp.x, rp.z);
			float edge = band(UV.y - 0.985, 0.012) + band(UV.y - 0.86, 0.0045);
			float hx = ang * 0.2 / 0.03;
			vec2 hq = vec2((fract(hx) - 0.5) * 0.03, (UV.y - 0.925) * 0.15);
			float hd = sd_heart(hq / 0.0105 + vec2(0.0, 0.55)) * 0.0105;
			gold = max(gold, clamp(edge + inside(hd), 0.0, 1.0));
			// rose-gold piping down each panel's edge (UV2.x: metres from it): the slits below her hips, a seam above
			gold = max(gold, 1.0 - smoothstep(0.0035, 0.005, UV2.x));
			if (!FRONT_FACING) { c = satin_deep_col * 0.8; gold = 0.0; }
		} else if (rp.y < 0.8) {
			// the boot cuff (Sara's green heart on her left one)
			vec3 gl;
			vec2 q = vec2(rp.x - 0.15, rp.y - 0.548);
			vec4 gh = green_heart(q, 0.022, rp, gl);
			if (rp.z > 0.0 && rp.x > 0.0) { c = mix(c, gh.rgb, gh.a); emit += gl; }
		}
		if (!FRONT_FACING) { c *= 0.6; }
	} else if (part < 5.5) {
		// black lace: a fine net with little flowers, open where there's neither (close to, cut through)
		vec2 q = rp.y > 1.5 ? vec2(atan(rp.y - 1.821, rp.z) * 0.04, rp.x) : vec2(atan(rp.x, rp.z) * 0.2, rp.y);
		vec2 g = q / 0.011;
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 f = fract(g) - 0.5;
		float r = length(f);
		float pa = atan(f.y, f.x);
		float flower = 1.0 - smoothstep(0.0, 0.06, r - 0.26 * (0.55 + 0.45 * cos(pa * 5.0)));
		float centre = 1.0 - smoothstep(0.0, 0.04, r - 0.07);
		vec2 nq = q / 0.0034;
		float alias = length(fwidth(nq));
		float nl = max(band(fract(nq.x + nq.y * 0.5) - 0.5, 0.12), band(fract(nq.y) - 0.5, 0.12));
		nl = mix(nl, 0.35, smoothstep(0.12, 0.3, alias));
		float solid = max(max(flower, centre), nl);
		float far = smoothstep(0.14, 0.28, alias);
		if (solid < 0.5 && far < 0.5) { discard; }
		c = lace_col * (0.8 + 0.5 * flower);
		c = mix(c, satin_hi_col * 0.3, flower * fres * 0.6);
		rough = 0.65;
		spec = 0.3;
		if (!FRONT_FACING) { c *= 0.7; }
	} else if (part < 6.5) {
		gold = 1.0;
	} else if (part < 7.5) {
		// trousers: plum-black twill with a sheen, rose-gold piping down the outside seam
		float tw = 0.5 + 0.5 * sin((rp.y * 1.0 + rp.x * 0.6 + rp.z * 0.6) * 2400.0);
		tw = mix(tw, 0.5, smoothstep(0.3, 0.8, fwidth(rp.y * 2400.0) / 6.28));
		c = trousers_col * (0.9 + 0.14 * tw);
		c = mix(c, satin_hi_col * 0.6, fres * 0.45 + 0.06 * pow(sky, 3.0));
		// (round tall_figure.gd's leg: its middle line drawn in toward hers up the thigh, the knee forward of the ankle)
		float lcx = 0.1453 - 0.016 * smoothstep(0.72, 1.08, rp.y);
		float lcz = rp.y > 0.6138 ? mix(0.0197, 0.0, clamp((rp.y - 0.6138) / 0.5672, 0.0, 1.0)) : mix(-0.0637, 0.0197, clamp((rp.y - 0.1505) / 0.4633, 0.0, 1.0));
		vec2 dl = vec2(ax - lcx, rp.z - lcz);
		float outer = rp.y < 1.21 ? dl.x / max(length(dl), 1e-5) : -1.0;
		float sd = acos(clamp(outer, -1.0, 1.0)) * 0.06;
		float panel = 1.0 - smoothstep(0.0085, 0.0098, sd);
		vec3 pc = satin_col * (0.95 + 0.1 * n3(rp * vec3(40.0, 15.0, 40.0)));
		pc = mix(pc, satin_hi_col, fres * 0.4 + 0.12 * pow(sky, 3.0));
		c = mix(c, pc, panel);
		gold = max(gold, band(sd - 0.0092, 0.0011));
		rough = mix(0.55, 0.38, panel);
		spec = mix(0.35, 0.5, panel);
	} else if (part < 8.5) {
		// patent leather: black with a plum depth, mirror-glossy; laced up the shin with rose-gold ribbon
		c = patent_col * (0.8 + 0.35 * sky);
		c = mix(c, satin_hi_col * 0.65, fres * 0.6);
		c += satin_hi_col * 0.2 * pow(sky, 6.0);
		rough = 0.24;
		spec = 0.4;
		rim = 0.4;
		if (rp.y > 0.282 && rp.y < 0.5) {
			float side = sign(rp.x);
			vec3 kn = vec3(0.145 * side, 0.6138, 0.0197);
			vec3 an = vec3(0.145 * side, 0.1505, -0.0637);
			vec3 lc0 = mix(an, kn, (rp.y - an.y) / (kn.y - an.y));
			vec3 l = rp - lc0;
			float a = atan(l.x * side, l.z);
			vec3 lc = lacing(a * 0.046, rp.y, 0.0105, 0.021, 0.004);
			c = mix(c, satin_deep_col * 0.7, lc.z);
			c = mix(c, gold_col * 0.95, lc.x);
			gold = max(gold, lc.y);
		}
		// the toe cap's seam
		c = mix(c, patent_col * 0.4, band(rp.z - 0.105, 0.0012) * step(rp.y, 0.1));
	} else if (part < 9.5) {
		c = sole_col;
		rough = 0.55;
		spec = 0.3;
		gold = max(gold, band(rp.y - 0.014, 0.0012) * step(0.004, rp.y));
	} else if (part < 10.5) {
		// velvet: the choker, deep plum-black, glowing a little at its edges
		c = velvet_col * (0.85 + 0.2 * n3(rp * 600.0));
		c = mix(c, satin_hi_col * 0.5, fres * 0.7);
		rough = 0.85;
		spec = 0.15;
	} else {
		// the sleeves: leather seamed along the top and underneath, each seam a raised welt with rose-gold stitching
		// either side; soft creases where the leather bunches inside the elbow. Measured round the figure's arm
		// (tall_figure.gd ARM_ZS: its middle drops back a little toward the elbow).
		c = leather_col * (0.85 + 0.25 * n3(rp * 260.0));
		c = mix(c, leather_hi_col, fres * 0.4 + 0.1 * pow(sky, 4.0));
		rough = 0.45 + 0.15 * n3(rp * 80.0);
		spec = 0.4;
		rim = 0.3;
		float azc = ax < 0.629 ? -0.0215 * smoothstep(0.254, 0.629, ax) : mix(-0.0215, -0.0028, smoothstep(0.629, 0.979, ax));
		float ayc = 1.821 - 0.012 * smoothstep(0.34, 0.2, ax);
		float ar = atan(rp.y - ayc, rp.z - azc);
		float rr = length(vec2(rp.y - ayc, rp.z - azc));
		float d = min(abs(ar - 1.5708), abs(ar + 1.5708)) * rr;
		float welt = (1.0 - smoothstep(0.0012, 0.0032, d)) * smoothstep(0.26, 0.3, ax);
		c = mix(c, leather_hi_col * 0.75, welt * 0.55);
		c = mix(c, leather_col * 0.45, band(d, 0.0005) * 0.8 * smoothstep(0.26, 0.3, ax));
		float dash = step(0.45, fract(ax / 0.0055));
		c = mix(c, gold_col * 0.9, band(d - 0.0042, 0.0006) * dash * 0.8 * smoothstep(0.26, 0.3, ax));
		float win = smoothstep(0.55, 0.58, ax) * smoothstep(0.71, 0.68, ax) * smoothstep(-0.2, 0.6, cos(ar));
		float cw = fract((ax - 0.565 + 0.004 * sin(ar * 3.0)) / (0.13 / 3.0));
		float crease = band(cw - 0.02, 0.05) * win;
		c = mix(c, leather_col * 0.4, crease * 0.6);
		c = mix(c, leather_hi_col * 0.8, band(cw - 0.5, 0.18) * win * 0.25);
	}
	if (gold > 0.001) {
		vec3 gc = gold_col * (0.72 + 0.38 * sky) + gold_light_col * pow(sky, 6.0) * 0.35;
		c = mix(c, gc, gold);
		metal = mix(metal, 0.6, gold);
		rough = mix(rough, 0.26, gold);
		spec = mix(spec, 0.6, gold);
		emit += gold_col * 0.07 * gold;
	}
	ALBEDO = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(back, vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""


const BITS_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 gold_col; uniform vec3 gold_light_col; uniform vec3 heart_col; uniform vec3 violet_col; uniform vec3 bow_col;
uniform vec3 horn_col; uniform vec3 horn_crest_col; uniform vec3 horn_tip_col; uniform vec3 tail_col; uniform vec3 spade_col;
uniform vec3 bone_col; uniform vec3 satin_hi_col;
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

void vertex() {
	part = CUSTOM0.w;
	vcol = COLOR;
	vec3 p = VERTEX;
	float mode = floor(UV2.y + 0.0001);
	// detail is drawn at the rest position (CUSTOM0.xyz: VERTEX is already skinned, so it slid over flapping wing bones
	// and bending joints); the moving bits (mode > 0) keep a pivot's data in CUSTOM0.xyz instead, so they use VERTEX
	lp = mode > 0.5 ? VERTEX : CUSTOM0.xyz;
	if (mode > 0.5) {
		vec3 piv = vec3(UV.x, UV.y, UV2.x);
		float ph = fract(UV2.y) * 10.0;
		float w = COLOR.a;
		mat3 R = mat3(1.0);
		if (mode < 1.5) {
			R = turn(vec3(1.0, 0.0, 0.0), w * 0.22 * sin(TIME * 2.2 + ph)) * turn(vec3(0.0, 0.0, 1.0), w * 0.15 * sin(TIME * 1.55 + ph * 1.7));
		} else if (mode < 2.5) {
			R = turn(CUSTOM0.xyz, w * (0.11 + 0.09 * sin(TIME * 1.5 + ph)));
		} else {
			// the tail: a wave travelling down it all the time; every 6.5 s a quick flick that curls the tip up
			float t = w;
			float ff = fract(TIME / 6.5 + 0.3);
			float flick = smoothstep(0.0, 0.035, ff) * (1.0 - smoothstep(0.05, 0.26, ff));
			float yaw = 0.24 * sin(TIME * 1.25 - t * 2.4) * pow(max(t, 0.0), 1.2) + 0.32 * flick * sin(t * 3.0) * t;
			float pitch = 0.07 * sin(TIME * 0.8 - t * 1.7) * t - 0.6 * flick * pow(max(t, 0.0), 2.5);
			R = turn(vec3(0.0, 1.0, 0.0), yaw) * turn(vec3(1.0, 0.0, 0.0), pitch);
		}
		p = piv + R * (p - piv);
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
	vec3 rv = reflect(-wv, wn);
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 2.0);
	vec3 c = vec3(0.5);
	float rough = 0.3;
	float spec = 0.6;
	float metal = 0.0;
	float rim = 0.2;
	vec3 emit = vec3(0.0);
	if (part < 0.5) {
		// rose gold
		c = gold_col * (0.72 + 0.38 * sky) + gold_light_col * pow(sky, 6.0) * 0.35;
		metal = 0.6;
		rough = 0.24;
		emit = gold_col * 0.08;
	} else if (part < 2.5) {
		// a glitter heart: packed with fine flecks, each catching the light on its own, at random (never together);
		// soft, not glossy
		vec3 hc = part < 1.5 ? heart_col : violet_col;
		vec3 gp = lp * 750.0;
		vec3 gc = floor(gp);
		float r1 = h3(gc);
		float r2 = h3(gc + 17.0);
		float r3 = h3(gc + 41.0);
		float near = 1.0 - smoothstep(0.5, 1.3, length(fwidth(gp)));
		float tw = pow(max(sin(TIME * (0.8 + 2.6 * r2) + r1 * 61.0), 0.0), 16.0) * step(0.45, r3);
		float glint = pow(max(dot(rv, normalize(vec3(r1, r2, r3) * 2.0 - 1.0 + wn * 1.2)), 0.0), 18.0);
		float fleck = clamp(tw + glint * 0.6, 0.0, 1.0) * near;
		c = hc * (0.62 + 0.3 * (r1 * near + 0.5 * (1.0 - near)) + 0.15 * fres);
		c = mix(c, mix(hc, vec3(1.0), 0.65), fleck * 0.8);
		rough = 0.5;
		spec = 0.25;
		emit = hc * 0.1 + mix(hc, vec3(1.0), 0.6) * fleck * 0.9;
		rim = 0.3;
	} else if (part < 3.5) {
		// pink satin
		c = bow_col * (0.85 + 0.15 * n3(lp * 300.0));
		c = mix(c, vec3(1.0, 0.85, 0.92), fres * 0.4);
		rough = 0.3;
		spec = 0.6;
	} else if (part < 4.5) {
		// horn: deep glossy plum-black with growth ridges, the crests a lighter plum, blushing rose toward the tip;
		// every few seconds a soft rose-gold shimmer creeps up the ridges (each horn on its own time)
		float u = UV.y;
		float ring = 0.5 + 0.5 * cos(6.28318 * u * 9.0);
		float ridge = pow(ring, 5.0) * (1.0 - smoothstep(0.78, 0.94, u));
		float groove = smoothstep(0.3, 0.0, ring) * (1.0 - smoothstep(0.78, 0.94, u));
		float g = n3(lp * 300.0);
		float fine = 0.5 + 0.5 * sin(u * 160.0 + g * 4.0);
		c = horn_col * (0.8 + 0.4 * g);
		c = mix(c, horn_crest_col, ridge * 0.3);
		c *= (1.0 - groove * 0.2) * (0.94 + 0.06 * fine);
		c = mix(c, horn_tip_col, smoothstep(0.3, 1.0, u) * 0.85);
		c *= 0.85 + 0.3 * sky;
		float ph = fract(TIME / 5.5 + step(0.0, lp.x) * 0.37);
		float bd = (u - (ph * 1.5 - 0.2)) * 9.0;
		float shimmer = exp(-bd * bd) * (0.35 + 0.5 * ridge) * smoothstep(0.0, 0.1, u);
		emit = vec3(1.0, 0.6, 0.62) * shimmer * 0.5 + horn_tip_col * pow(smoothstep(0.7, 1.0, u), 3.0) * 0.12;
		rough = mix(0.44, 0.28, ridge);
		spec = 0.45;
		rim = 0.3;
	} else if (part < 5.5) {
		// the tail: smooth, glossy plum, rosier toward the tip
		c = mix(tail_col, spade_col * 0.8, smoothstep(0.4, 1.0, vcol.a) * 0.5) * (0.85 + 0.35 * sky);
		rough = 0.22;
		spec = 0.7;
		rim = 0.35;
	} else if (part < 6.5) {
		// wing bone
		// satin-matte leather over the bone: a soft sheen at the edges, no mirror highlights
		c = bone_col * (1.05 + 0.15 * n3(lp * 120.0)) * (0.95 + 0.1 * n3(lp * 900.0));
		c = mix(c, satin_hi_col * 0.3, fres * 0.3);
		rough = 0.68;
		spec = 0.18;
		rim = 0.25;
	} else {
		// the spade: glossy plum-rose
		c = spade_col * (0.7 + 0.45 * sky) + vec3(1.0, 0.7, 0.85) * fres * 0.3;
		rough = 0.18;
		spec = 0.75;
		rim = 0.4;
	}
	ALBEDO = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.6;
}
"""


const MEMBRANE_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
uniform vec4 spots[8];
uniform vec3 rose_col; uniform vec3 violet_col; uniform vec3 bone_col; uniform vec3 glow_col;
varying vec2 pv;     // x: from the wrist (0) to the edge (1); y: panel + across (0..1)
varying float thin;  // 1 in the middle of a panel, 0 at the bones
varying vec2 wp;     // wing space (as the right wing)
float h(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + ivec2(10000));
	uint n = (q.x * 1597334677u) ^ (q.y * 3812015801u);
	n = n * 1597334677u;
	n ^= n >> 16u;
	return float(n) / 4294967295.0;
}
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float sd_heart(vec2 p) {
	p.x = abs(p.x);
	p.y += 0.55;
	if (p.y + p.x > 1.0) { return sqrt(dot(p - vec2(0.25, 0.75), p - vec2(0.25, 0.75))) - sqrt(2.0) / 4.0; }
	return sqrt(min(dot(p - vec2(0.0, 1.0), p - vec2(0.0, 1.0)), dot(p - 0.5 * max(p.x + p.y, 0.0), p - 0.5 * max(p.x + p.y, 0.0)))) * sign(p.x - p.y);
}
void vertex() {
	pv = UV;
	thin = COLOR.r;
	// the rest position (wing_motion.gd skins the wing: VERTEX moves, and the hearts would slide over the membrane)
	wp = vec2(abs(CUSTOM0.x), CUSTOM0.y);
}
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	// a lacy edge: little round scallops between the finger tips
	float edge = 1.0 - 0.045 * (1.0 - sqrt(abs(sin(across * 3.14159 * 3.0))));
	if (pv.x > edge) { discard; }
	// rose by the body and the wrist, deepening to violet toward the edge
	float k = smoothstep(0.05, 0.95, pv.x * 0.8 + (1.0 - across) * 0.1 * step(2.5, panel) + panel * 0.04);
	vec3 c = mix(rose_col, violet_col, k);
	float nv = floor(2.0 + pv.x * 3.0);
	float w = across * nv + (n2(vec2(pv.x * 6.0, panel * 3.1 + across * 2.0)) - 0.5) * 0.9;
	float vein = 1.0 - smoothstep(0.0, 0.05 + 0.03 * (1.0 - pv.x), abs(fract(w) - 0.5) * 2.0);
	vein *= smoothstep(0.04, 0.2, pv.x) * smoothstep(0.0, 0.15, thin);
	vec2 mq = vec2(pv.x * 16.0, across * 12.0 + panel * 7.0);
	float mott = 0.6 * n2(mq) + 0.4 * n2(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * mq * 2.3 + 17.0);
	c *= 0.9 + 0.14 * mott;
	c = mix(c, bone_col * 1.6, (1.0 - smoothstep(0.0, 0.3, thin)) * 0.6);
	c = mix(c, violet_col * 0.45, smoothstep(edge - 0.06, edge, pv.x) * 0.7);
	c = mix(c, violet_col * 0.4, vein * 0.5);
	// the hearts of light: always a soft glow, each lighting right up in its turn
	float glow = 0.0;
	float rimg = 0.0;
	for (int i = 0; i < 8; i++) {
		vec4 s = spots[i];
		float sz = s.z * 0.85;
		float d = sd_heart((wp - s.xy) / sz) * sz;
		float fw = max(fwidth(d), 1e-5);
		float ins = 1.0 - smoothstep(-fw, fw, d);
		float f = fract(TIME / 5.0 - s.w / 8.0);
		float pulse = 0.16 + 0.84 * smoothstep(0.0, 0.06, f) * (1.0 - smoothstep(0.08, 0.4, f));
		glow += ins * pulse * (0.55 + 0.45 * smoothstep(0.0, -sz * 0.35, d));
		rimg += (1.0 - smoothstep(0.0, 0.006 + fw, abs(d + 0.004))) * pulse;
	}
	c = mix(c, glow_col, clamp(glow, 0.0, 1.0) * 0.6);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.4 + 0.2 * mott;
	SPECULAR = 0.55;
	RIM = 0.3;
	RIM_TINT = 0.7;
	BACKLIGHT = pow(rose_col, vec3(2.2)) * thin * (1.0 - vein * 0.7) * 0.8;
	EMISSION = pow(glow_col, vec3(2.2)) * (clamp(glow, 0.0, 1.5) * 0.75 + rimg * 0.45);
}
"""
