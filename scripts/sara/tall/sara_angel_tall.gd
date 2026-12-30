# Sara's angel on the tall body (Ted, Dec 6: her set remodelled; "I want her gorgeous", "whimsy is just as important
# as beauty with this skin"). The classic one (sara_angel.gd) is a fairy-warrior; this keeps that soul: her right side
# the warrior's, her left the fairy's.
#   figure  - the tall women's shared hourglass figure (tall_figure.gd: torso, arms, hands, legs, feet and its one
#             skinning rule; every piece worn on the body is placed on it and skinned by that rule), skin pale #f2dcc8 (Dec 17); her
#             head is sara_head.gd's (the remodelled head, shared with her demon).
#   upper   - a moss-green velvet corset bodice with a sweetheart neckline: gold-corded lacing over lilac down the
#             front (and the back), gold piping, a trim of little leaves round the neckline, vines embroidered up the
#             sides and one sparkly green heart. A rose satin sash with a bow at her left hip whose tails sway, a vine
#             wound round it whose leaves breathe. Petal cap sleeves; on her right shoulder a pauldron of three gilded
#             leaves and a leaf-scale bracer on that forearm (a glint runs over them now and then); round her left
#             forearm a living vine, its leaves stirring and a tendril at the wrist that slowly curls and lets go.
#             Fairy dust on her shoulders twinkles.
#   lower   - a high-low skirt of three layers of petals (violet under, lilac, a rose peplum on top), short in front
#             and long behind; the hems stir, and dewdrops on the petal tips twinkle. Plum leggings, brown knee boots
#             laced up the front in gold with leaf cuffs, and a little glowing bellflower swinging from each.
#   crown   - "sara_tall_halo": a fine gold halo with a vine woven round it, leaves and five flowers that close and
#             open in a wave going round, a glowing mote circling it; the halo bobs a breath.
#   wings   - two pairs of veined, iridescent fairy wings: lilac upper, rose lower, the lower ending in swallowtails
#             with a glowing drop at the tip and a sparkly green heart on each. Light pulses out along the veins, the
#             trailing edges ripple, and they flutter all the time with a quick flitter every few seconds (all in the
#             shader: the rig folds, spreads and flaps them as any wings).
#   head    - a little posy (two flowers, leaves) at each pigtail tie that nods, its hearts glowing.
# Everything moves in the vertex shader from rest data (CUSTOM1/2: a hinge and axis, or a push direction, and a
# motion code), no scripts, no particles, no instance uniforms. Model space as tall_kit.gd: +Z her front, +X her left.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const NAME := "SaraAngel"
const LABEL := "Purple Pixie"
const ROLE := "angel"
const CROWN := "sara_tall_halo"
const CROWN_LABEL := "Purple Pixie's halo"

const HEAD_SCRIPT := "res://scripts/sara/tall/angel_head.gd"
const FALLBACK := "res://scripts/tall/treetopper.gd"

# Colours as seen (the shaders turn them linear).
const PALETTE := {
	"skin": "#f2dcc8",
	"bodice": "#468a5c", "bodice_dark": "#24553a", "bodice_light": "#9fd49a", "underlay": "#c9a8f2",
	"gold": "#e6b955", "gold_light": "#fff1b8",
	"leggings": "#5a3f8c", "leggings_light": "#b89ae6",
	"leather": "#9a603a", "leather_dark": "#5a321d", "sole": "#24150e",
	"petal_deep": "#9273de", "petal_mid": "#bf9cf2", "petal_pale": "#fdf0fa", "petal_rose": "#f2a2c8",
	"satin": "#e48ab2", "satin_light": "#ffd6e8",
	"leaf": "#4f9b46", "leaf_light": "#b5dd74", "vine": "#3b6b30", "verdigris": "#3c7c65",
	"bell": "#9c7be2", "glow": "#fff0b6", "heart_glow": "#ffcf66", "fairy": "#eadcff",
}

# Part ids (CUSTOM0.w): what SHADER paints.
const P_SKIN := 0.0
const P_BODICE := 1.0     # the torso: bodice, the skin above its neckline, leggings below the sash
const P_LEGGINGS := 2.0
const P_LEATHER := 3.0
const P_GOLD := 4.0
const P_VINE := 5.0
const P_LEAF := 6.0
const P_ARMOUR := 7.0     # gilded leaves (pauldron, bracer)
const P_PETAL := 8.0      # skirt petals, sleeve caps
const P_FLOWER := 9.0     # little flowers' petals
const P_HEART := 10.0     # a flower's glowing heart, the bell's clapper
const P_SATIN := 11.0
const P_BELL := 12.0
const P_GEM := 13.0       # the emerald heart at her throat
const P_CHIFFON := 14.0   # her sheer sleeves (their own see-through material)

# Motion kinds (CUSTOM2.w = kind * 10 + phase): how the vertex shader moves a piece.
const M_BREEZE := 1       # a breath of a sway
const M_STIR := 2         # hem petals stirring
const M_BLOOM := 3        # petals closing into a bud and opening again
const M_SWING := 4        # a bell swinging
const M_CURL := 5         # a tendril curling and letting go
const M_NOD := 6          # a posy nodding

# Her crouch (TallRig.crouch): a dipped curtsey, the thighs forward only 28 degrees so the petals in front aren't
# levered up into a shelf; the hips sink as far as the bent legs shorten (thigh 0.567 * (1 - cos 28) + shin 0.463 *
# (1 - cos 30): 0.128), feet flat.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -28.0], "upperleg.r": [Vector3.RIGHT, -28.0],
		"lowerleg.l": [Vector3.RIGHT, 58.0], "lowerleg.r": [Vector3.RIGHT, 58.0],
		"foot.l": [Vector3.RIGHT, -30.0], "foot.r": [Vector3.RIGHT, -30.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.128,
}

const BOW_TH := 0.95      # the sash's bow: round from her front toward her left hip

static var _cache := {}


# ================================================================ a Bag that also carries motion

# K.Bag, plus two more channels per vertex: CUSTOM1 = a hinge point (or a push direction) + how far, CUSTOM2 = the
# hinge's axis (zero for a push) + the motion code. `mot` is null (still), [Color, Color], or Callable(p) -> that.
class MBag extends K.Bag:
	var c1 := PackedFloat32Array()
	var c2 := PackedFloat32Array()
	var mot = null

	func add(p: Vector3, t := Vector2.ZERO, t2 := Vector2.ZERO) -> int:
		var m = mot.call(p) if mot is Callable else mot
		var a := Color(0, 0, 0, 0)
		var b := Color(0, 0, 0, 0)
		if m != null:
			a = m[0]
			b = m[1]
		c1.append(a.r)
		c1.append(a.g)
		c1.append(a.b)
		c1.append(a.a)
		c2.append(b.r)
		c2.append(b.g)
		c2.append(b.b)
		c2.append(b.a)
		return super.add(p, t, t2)

	# A sheet over rows of points (all the same length), each quad facing its points' normals N; uvs U (and U2).
	func sheet(P: Array, N: Array, U: Array, U2 := []) -> void:
		var rows := P.size()
		var cols: int = (P[0] as Array).size()
		var base := v.size()
		for i in rows:
			for j in cols:
				add(P[i][j], U[i][j], U2[i][j] if i < U2.size() else Vector2.ZERO)
		for i in rows - 1:
			for j in cols - 1:
				var a := base + i * cols + j
				var o: Vector3 = (N[i][j] as Vector3) + (N[i][j + 1] as Vector3) + (N[i + 1][j] as Vector3) + (N[i + 1][j + 1] as Vector3)
				tri(a, a + 1, a + cols + 1, o)
				tri(a, a + cols + 1, a + cols, o)

	func finish(rigid := false) -> ArrayMesh:
		var m: ArrayMesh = commit_rigid() if rigid else commit()
		var arr := m.surface_get_arrays(0)
		arr[Mesh.ARRAY_CUSTOM1] = c1
		arr[Mesh.ARRAY_CUSTOM2] = c2
		var out := ArrayMesh.new()
		var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
				| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
				| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
		return out


# A swing about a hinge (rigid pieces only: their VERTEX is rest space)
static func _swing(hinge: Vector3, axis: Vector3, amount: float, kind: int, phase: float) -> Array:
	var a := axis.normalized()
	return [Color(hinge.x, hinge.y, hinge.z, amount), Color(a.x, a.y, a.z, kind * 10.0 + fposmod(phase, TAU))]


# A push along a direction (skinned pieces: small, so the direction may be the rest one)
static func _push(dir: Vector3, amount: float, kind: int, phase: float) -> Array:
	var d := dir.normalized()
	return [Color(d.x, d.y, d.z, amount), Color(0, 0, 0, kind * 10.0 + fposmod(phase, TAU))]


# Normals of a grid of points, each turned to the side `hint(p)` points.
static func _grid_n(P: Array, hint: Callable) -> Array:
	var rows := P.size()
	var cols: int = (P[0] as Array).size()
	var N := []
	for i in rows:
		var row := []
		for j in cols:
			var du: Vector3 = (P[mini(i + 1, rows - 1)][j] as Vector3) - (P[maxi(i - 1, 0)][j] as Vector3)
			var dv: Vector3 = (P[i][mini(j + 1, cols - 1)] as Vector3) - (P[i][maxi(j - 1, 0)] as Vector3)
			if du.length_squared() < 1e-12:
				var i2 := i - 1 if i == rows - 1 else i + 1
				du = (P[mini(i2 + 1, rows - 1)][j] as Vector3) - (P[maxi(i2 - 1, 0)][j] as Vector3)
			if dv.length_squared() < 1e-12:
				var i3 := i - 1 if i == rows - 1 else i + 1
				dv = (P[i3][mini(j + 1, cols - 1)] as Vector3) - (P[i3][maxi(j - 1, 0)] as Vector3)
			var n := du.cross(dv)
			n = n.normalized() if n.length_squared() > 1e-16 else Vector3.UP
			var h: Vector3 = hint.call(P[i][j])
			row.append(-n if n.dot(h) < 0.0 else n)
		N.append(row)
	return N


# A one-sheet surface pos(t, s) -> point over t 0..1 (root to tip), s -1..1 (across); UV = (across 0..1, along),
# UV2 = (across, along) in metres-ish from `size`.
static func _sheet(b: MBag, nt: int, ns: int, pos: Callable, hint: Callable, size := Vector2.ONE) -> void:
	var P := []
	var U := []
	var U2 := []
	for i in nt + 1:
		var t := float(i) / nt
		var row := []
		var ur := []
		var u2 := []
		for j in ns + 1:
			var s := -1.0 + 2.0 * j / ns
			row.append(pos.call(t, s))
			ur.append(Vector2((s + 1.0) * 0.5, t))
			u2.append(Vector2(s * size.x, t * size.y))
		P.append(row)
		U.append(ur)
		U2.append(u2)
	b.sheet(P, _grid_n(P, hint), U, U2)


# A thick leaf or plate: surf(t, s) -> [point, normal] (t 0..1 root to tip, s -1..1 across), thick(t, s); closed.
static func _slab(b: MBag, nt: int, ns: int, surf: Callable, thick: Callable) -> void:
	var top := []
	var bot := []
	var nt_ := []
	var nb := []
	var U := []
	for i in nt + 1:
		var t := float(i) / nt
		var rt := []
		var rb := []
		var n1 := []
		var n2 := []
		var ur := []
		for j in ns + 1:
			var s := -1.0 + 2.0 * j / ns
			var r: Array = surf.call(t, s)
			var p: Vector3 = r[0]
			var n: Vector3 = r[1]
			var h: float = float(thick.call(t, s)) * 0.5
			rt.append(p + n * h)
			rb.append(p - n * h)
			n1.append(n)
			n2.append(-n)
			ur.append(Vector2((s + 1.0) * 0.5, t))
		top.append(rt)
		bot.append(rb)
		nt_.append(n1)
		nb.append(n2)
		U.append(ur)
	b.sheet(top, nt_, U)
	b.sheet(bot, nb, U)
	# the two long edges
	for e in [0, ns]:
		var P := []
		var N := []
		var UU := []
		for i in nt + 1:
			var across: Vector3 = ((top[i][e] as Vector3) - (top[i][ns - e] as Vector3)).normalized()
			P.append([top[i][e], bot[i][e]])
			N.append([across, across])
			UU.append([U[i][e], U[i][e]])
		b.sheet(P, N, UU)
	# root and tip
	for e in [0, nt]:
		var along: Vector3 = ((top[e][ns / 2] as Vector3) - (top[nt - e][ns / 2] as Vector3)).normalized()
		var P2 := [top[e], bot[e]]
		var N2 := []
		for k in 2:
			var row := []
			for j in ns + 1:
				row.append(along)
			N2.append(row)
		b.sheet(P2, N2, [U[e], U[e]])


# A small flat leaf from `base` along `dir`, its face toward `nrm`.
static func _leaf(b: MBag, base: Vector3, dir: Vector3, nrm: Vector3, length: float, width: float, curl := 0.15) -> void:
	var d := dir.normalized()
	var side := d.cross(nrm).normalized()
	var n := side.cross(d).normalized()
	if n.dot(nrm) < 0.0:
		n = -n
	_sheet(b, 5, 4, func(t: float, s: float) -> Vector3:
		var w := width * pow(sin(PI * pow(t, 0.8)), 0.9) + 0.0004
		return base + d * (t * length) + side * (s * w) + n * (0.25 * w * (1.0 - s * s) - curl * length * t * t),
		func(_p: Vector3) -> Vector3: return n, Vector2(width, length))


# A five-petalled flower at `at` facing `face`, petal length `plen`; `bloom` > 0: its petals close and open (rigid
# pieces only). Petals P_FLOWER (COLOR.r = tint 0 lilac .. 1 rose), a glowing dome heart.
static func _flower(b: MBag, at: Vector3, face: Vector3, plen: float, tint: float, bloom: float, phase: float, base_mot = null) -> void:
	var f := face.normalized()
	var x := f.cross(Vector3.UP if absf(f.y) < 0.95 else Vector3.RIGHT).normalized()
	var y := f.cross(x)
	b.group()
	b.paint(Color(tint, 0, 0, 1), P_FLOWER)
	for i in 5:
		var a := TAU * i / 5.0 + phase
		var pd := x * cos(a) + y * sin(a)
		var tg := pd.cross(f).normalized()
		var hinge := at + pd * plen * 0.12
		var open := (pd * cos(0.32) + f * sin(0.32)).normalized()
		if bloom > 0.0:
			b.mot = _swing(hinge, tg, -bloom, M_BLOOM, phase)
		else:
			b.mot = base_mot
		var pw := plen * 0.5
		b.group()
		_sheet(b, 5, 4, func(t: float, s: float) -> Vector3:
			var w := pw * pow(sin(PI * clampf(pow(t, 0.62) * 0.94, 0.0, 1.0)), 0.7) + 0.0004
			return hinge + open * (t * plen) + tg * (s * w) + f * (0.3 * w * (1.0 - s * s) - 0.1 * plen * t * t),
			func(_p: Vector3) -> Vector3: return f, Vector2(pw, plen))
	b.mot = base_mot
	b.group()
	b.paint(Color(tint, 0, 0, 1), P_HEART)
	var r := plen * 0.26
	b.blob(at + f * r * 0.15, 4, 8, func(d: Vector3) -> Vector3:
		return Vector3(d.x, d.y, d.z) * r * (1.0 - 0.35 * maxf(-d.dot(f), 0.0)))


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	_figure()
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


# Her figure: a C cup; the bodice's cloth opens above the sweetheart's point (1.69, SHADER's neckline) to a soft
# cleavage line.
static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(1.69, 0.19, 1.0)


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var one := material(skin_hex, false)
	var two := material(skin_hex, true)
	match slot:
		"head":
			if ResourceLoader.exists(HEAD_SCRIPT):
				var pal := {}
				if skin_hex != "":
					pal["skin"] = skin_hex
				load(HEAD_SCRIPT).add(sk, "angel", pal)
				var hs = load(HEAD_SCRIPT)
				var anchors: Dictionary = hs.get_script_constant_map().get("ANCHORS", {})
				if anchors.has("tie_l") and anchors.has("tie_r"):
					var hc: Vector3 = hs.get_script_constant_map().get("HEAD_C", Vector3(0.0, 2.127, 0.014))
					var bf: Vector3 = hs.get_script_constant_map().get("BOW_FACE", Vector3(0.38, 0.3, 0.87))
					K.hang(sk, "head", "SaraA_Posies", _posy_mesh(anchors["tie_l"], anchors["tie_r"], hc, bf), two)
			else:
				load(FALLBACK).add(sk, "head", role, skin_hex)
		"upper":
			K.put(sk, "SaraA_Body", _body_mesh(), one)
			# (the skin above the neckline takes no shadows, as her head's neck: F.split_bare's way)
			K.put(sk, "SaraA_Bare", _bare_mesh(), material(skin_hex, false, 0.0, false, true))
			K.put(sk, "SaraA_Dress", _dress_mesh(), two)
			K.put(sk, "SaraA_Chiffon", _chiffon_mesh(), material(skin_hex, false, 0.0, true))
			K.hang(sk, "lowerarm.l", "SaraA_Tendril", _tendril_mesh(), two)
		"lower":
			K.put(sk, "SaraA_Skirt", _skirt_mesh(), two)
			K.put(sk, "SaraA_Legs", _legs_mesh(), one)
			for side: float in [-1.0, 1.0]:
				K.hang(sk, "lowerleg.l" if side > 0 else "lowerleg.r", "SaraA_Bell" + ("L" if side > 0 else "R"), _bell_mesh(side), two)


static func hull() -> PackedVector3Array:
	if ResourceLoader.exists(HEAD_SCRIPT):
		return load(HEAD_SCRIPT).hull()
	return load(FALLBACK).hull()


# ================================================================ her figure (the tall women's shared one, F)

# The skin: tall_figure.gd's torso (its fitted-cloth surface: the shader paints the bodice on it, the skin above the
# neckline and the leggings under the sash), arms and hands, all on the figure's one skinning rule.
static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := MBag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1), P_BODICE)
	# (in two: from the waist up at 40 round; below it, always under the sash and petals, at 24; the join is under the
	# sash and each piece is capped inside her)
	F.torso(b, 40, 1.0, 0.0, F.WAIST_Y, F.TOP_Y)
	b.group()
	F.torso(b, 24, 1.0, 0.0, F.CROTCH_Y, F.WAIST_Y)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		# (F.arm at 18 sides: mostly sleeved and gloved; its root, grown out of the torso, painted as the torso so the
		# bodice's line runs on round the armpit)
		F.arm(b, side, P_BODICE, 18)
		b.group()
		F.hand(b, side)
	# (the torso's and the roots' normals from their true surfaces: no shading step where the root leaves the torso)
	var both := _split_bare(F.true_normals(b, b.finish()))
	_cache["body"] = both[0]
	_cache["bare"] = both[1]
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	_body_mesh()
	return _cache["bare"]


# The skin above her neckline as its own mesh (F.split_bare, on SHADER's own line: the sweetheart in front, the low
# straight one behind), drawn taking no shadows as her head's neck is, so the two never meet in a shadowed line round
# the base of her neck. Returns [the rest, the bare skin]; the bodice's piping stays on the rest.
static func _split_bare(m: ArrayMesh, below := 0.005) -> Array:
	var arr := m.surface_get_arrays(0)
	var custom: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bare := PackedByteArray()
	bare.resize(custom.size() / 4)
	for i in bare.size():
		var p := Vector3(custom[i * 4], custom[i * 4 + 1], custom[i * 4 + 2])
		var ax := absf(p.x)
		var nf := 1.69 + 0.05 * sin(minf(ax / 0.07, 1.0) * PI * 0.5) - 0.02 * smoothstep(0.08, 0.16, ax)
		var neck := lerpf(1.742, nf, smoothstep(-0.015, 0.025, p.z))
		bare[i] = 1 if absf(custom[i * 4 + 3] - P_BODICE) < 0.5 and p.y - neck > -below else 0
	var keep := PackedInt32Array()
	var skin := PackedInt32Array()
	for t in idx.size() / 3:
		var a := idx[t * 3]
		var b := idx[t * 3 + 1]
		var c := idx[t * 3 + 2]
		if bare[a] + bare[b] + bare[c] == 3:
			skin.append_array([a, b, c])
		else:
			keep.append_array([a, b, c])
	var fmt := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if arr[Mesh.ARRAY_CUSTOM1] != null:
		fmt |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	if arr[Mesh.ARRAY_CUSTOM2] != null:
		fmt |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
	var out := []
	for list: PackedInt32Array in [keep, skin]:
		arr[Mesh.ARRAY_INDEX] = list
		var mm := ArrayMesh.new()
		mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
		out.append(mm)
	return out


# ================================================================ the skirt's shape (the sash and tails sit on it)

const SKIRT_TOP := 1.432      # the petals' tops, gathered under the sash
# Down to the hips the skirt is her own waist and hips eased out (SKIRT_EASE); below them it keeps the hips' width
# (and the seat behind) and flares out (SKIRT_FLARE), so it clears the thighs swinging under it.
const SKIRT_EASE := [[1.12, 0.02], [1.25, 0.012], [1.36, 0.007], [1.45, 0.005]]
const SKIRT_FLARE := [[0.4, 0.105], [0.6, 0.076], [0.8, 0.046], [0.95, 0.022], [1.05, 0.007], [1.12, 0.0]]


# The skirt's base surface at height y, `th` round from her front toward her left, `out` further out.
static func _skirt_pt(y: float, th: float, out := 0.0) -> Vector3:
	var yf := maxf(y, F.HIP_Y)
	var p := F.torso_th(yf, th, K.curve(SKIRT_EASE, yf) + out, 1.0)
	if y < F.HIP_Y:
		p.y = y
		var d := Vector2(p.x, p.z + 0.015).normalized()
		var f := K.curve(SKIRT_FLARE, y)
		p.x += d.x * f
		p.z += d.y * f
	return p


# How far out a layer of petals lies (0 under, 1 middle, 2 the peplum), all gathered together under the sash.
static func _lay(layer: int, y: float) -> float:
	return [0.0, 0.017, 0.032][layer] * smoothstep(1.4, 1.22, y) + 0.0028 * layer


# The skirt's weights: the figure's skirt rule, and in front of each thigh nearly all of that thigh from the hips
# down (a short skirt: with a gown's share a lifted thigh came straight out through the front petals in Walk, Run and
# the crouch; any share well under 1 leaves the petal inside the arc the thigh's surface sweeps). Behind and at her
# sides F's share stays (more there swings the back petals in under her as the thigh comes forward).
static func _skirt_weights(p: Vector3) -> Dictionary:
	var w: Dictionary = F.skirt_weights(p)
	var q := Vector2(p.x, p.z + 0.015)
	var c := q.y / maxf(q.length(), 1e-4)
	var front := smoothstep(0.25, 0.75, c) * smoothstep(1.3, 1.04, p.y)
	if front <= 0.0:
		return w
	var legs := float(w.get("upperleg.l", 0.0)) + float(w.get("upperleg.r", 0.0))
	var want := lerpf(legs, 0.92, front)
	var k := (1.0 - want) / maxf(1.0 - legs, 1e-4)
	var out := {}
	for bone in w:
		if not String(bone).begins_with("upperleg"):
			out[bone] = float(w[bone]) * k
	var sl := lerpf(smoothstep(-0.12, 0.12, p.x), smoothstep(-0.06, 0.06, p.x), front)
	out["upperleg.l"] = want * sl
	out["upperleg.r"] = want * (1.0 - sl)
	return F._top4(out)


# ================================================================ the sash, sleeves, pauldron, bracer, vine

# The sash's surface at height y (1.378 .. 1.464, round her natural waist F.WAIST_Y), round by th, `extra` further
# out: on the torso, and outside the gathered petals at its lower edge.
static func _sash_pt(y: float, th: float, extra := 0.0) -> Vector3:
	var q1 := F.torso_th(y, th, K.curve([[1.378, 0.004], [1.388, 0.012], [1.422, 0.0135], [1.452, 0.011], [1.464, 0.002]], y) + extra, 1.0)
	var q2 := _skirt_pt(y, th, K.curve([[1.378, 0.0095], [1.388, 0.0125], [1.412, 0.008], [1.432, 0.0]], y) + extra)
	var c := Vector3(0, y, 0.004)
	return q1 if (q1 - c).length() > (q2 - c).length() else q2

static func _dress_mesh() -> ArrayMesh:
	if _cache.has("dress"):
		return _cache["dress"]
	var b := MBag.new()
	_sash(b)
	for side: float in [-1.0, 1.0]:
		_sleeve_cap(b, side)
	_pauldron(b, -1.0)
	_bracer(b, -1.0)
	_arm_vine(b, 1.0)
	_glove_cuff(b, 1.0)
	_necklace(b)
	_choker(b)
	_cache["dress"] = b.finish()
	return _cache["dress"]


static func _sash(b: MBag) -> void:
	# the band
	b.group()
	b.use(F.rule())
	b.paint(Color(0, 0, 1, 1), P_SATIN)
	b.mot = null
	var rings := []
	var segs := 56
	for y: float in [1.378, 1.384, 1.394, 1.41, 1.427, 1.444, 1.456, 1.464]:
		var ring := []
		for s in segs:
			ring.append(_sash_pt(y, TAU * s / segs))
		rings.append(ring)
	b.tube(rings, false)
	# the bow at her left hip: two loops, a knot, two tails
	var n := Vector3(sin(BOW_TH), 0, cos(BOW_TH))
	var tg := Vector3(cos(BOW_TH), 0, -sin(BOW_TH))
	var c := _sash_pt(1.422, BOW_TH, 0.018)
	b.paint(Color(0, 0, 0, 1), P_SATIN)
	for sg: float in [-1.0, 1.0]:
		b.group()
		var tilt := 0.22 * sg
		var ax := (tg * sg * cos(absf(tilt)) + Vector3.UP * sin(absf(tilt)) * (1.0 if sg > 0 else 0.6)).normalized()
		var path := []
		var L := 0.052
		for i in 21:
			var ph := TAU * i / 20.0
			var u := L * (1.0 - cos(ph)) * 0.5
			var w := 0.0105 * sin(ph) * (1.0 - 0.25 * cos(ph))
			path.append(c + ax * u + n * w + n * 0.004 * pow(sin(ph * 0.5), 2.0))
		var cnt := path.size()
		b.sweep(path, Vector3.UP, 8, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var half := 0.012 + 0.006 * sin(PI * t)
			var a := TAU * j / 8.0
			return Vector2(cos(a) * 0.0016, sin(a) * half), false)
	b.group()
	b.blob(c + n * 0.002, 6, 10, func(d: Vector3) -> Vector3:
		return tg * d.dot(tg) * 0.011 + Vector3.UP * d.y * 0.013 + n * d.dot(n) * 0.009 + d * 0.0)
	# tails: down over the petals from under the knot, fanning apart, cut in a V; they sway
	b.use(_skirt_weights)
	for sg: float in [-1.0, 1.0]:
		b.group()
		var ys := [1.414, 1.36, 1.28, 1.19, 1.1, 1.02 if sg > 0 else 1.06]
		var pts := []
		for k in ys.size():
			var y: float = ys[k]
			var th := BOW_TH + sg * (0.02 + 0.045 * k)
			var out := _lay(2, y) + 0.0105 + 0.014 * smoothstep(1.32, 1.2, y) + 0.008
			var p := _skirt_pt(y, th, out)
			if k == 0:
				p = c + Vector3(0.006 * sg, -0.012, 0) * 1.0 + n * 0.0
			pts.append(p)
		var path := K.spline(pts, 14)
		var cnt := path.size()
		b.mot = func(p: Vector3) -> Array:
			var tt := clampf((1.4 - p.y) / 0.32, 0.0, 1.0)
			return _push(Vector3(cos(BOW_TH), 0, -sin(BOW_TH)) * sg + n * 0.4, 0.008 * tt * tt, M_BREEZE, sg * 1.3)
		_ribbon(b, path, n, func(t: float) -> float: return 0.026 + 0.008 * t, 0.0028, 0.012)
		b.mot = null
	# a vine wound round the sash, leaves breathing on it
	b.use(F.rule())
	b.group()
	b.paint(Color(0, 0, 0, 1), P_VINE)
	var vpath := []
	for i in 81:
		var th := BOW_TH + 0.32 + (TAU - 0.64) * i / 80.0
		var k := (th - BOW_TH) * 7.0
		vpath.append(_sash_pt(1.422 + 0.019 * sin(k), th, 0.003 + 0.0025 * cos(k)))
	b.round_tube(vpath, Vector3.UP, 4, func(t: float) -> float: return 0.0036 * (1.0 - 0.5 * smoothstep(0.9, 1.0, t) - 0.5 * smoothstep(0.1, 0.0, t)))
	b.paint(Color(0, 0, 0, 1), P_LEAF)
	for i in 12:
		var f := (float(i) + 0.5) / 12.0
		var idx := int(f * 80.0)
		var base: Vector3 = vpath[idx]
		var th := BOW_TH + 0.32 + (TAU - 0.64) * f
		var nn := Vector3(sin(th), 0, cos(th))
		var t2 := Vector3(cos(th), 0, -sin(th))
		var dir := (t2 * (1.0 if i % 2 == 0 else -1.0) + Vector3.UP * (0.55 if i % 3 == 0 else -0.45)).normalized()
		b.group()
		b.mot = _push(nn, 0.003, M_BREEZE, i * 1.9)
		_leaf(b, base + nn * 0.002, dir, nn, 0.03, 0.0115, -0.2)
	b.mot = null


# A slim rose-satin choker edged in gold, a tiny lilac flower at her throat (it breaks the long line of her neck).
# Round the head's own neck (a tube 0.076 .. 0.062 from y 1.84 to 2.07) and skinned the way it is, so it never slips.
# The head's own neck table when it has one: [y, radius] (rings centred at z -0.006 + 0.012 (y - 1.84) / 0.2, 1.05 deep)
static func _neck_table() -> Array:
	if ResourceLoader.exists(HEAD_SCRIPT):
		var nk = load(HEAD_SCRIPT).get_script_constant_map().get("NECK", null)
		if nk is Array and (nk as Array).size() >= 2:
			return nk
	return [[1.84, 0.083], [1.9, 0.078], [1.918, 0.0665], [1.95, 0.0635], [2.04, 0.063]]


const CHOKER_Y0 := 1.9215
const CHOKER_Y1 := 1.9345


static func _choker(b: MBag) -> void:
	b.use(["chest", "head"])
	b.mot = null
	b.group()
	b.paint(Color(0, 1, 0, 1), P_SATIN)
	var neck := _neck_table()
	# (edges at CHOKER_Y0 / CHOKER_Y1: the shader's gold lines sit on them)
	var prof := [[CHOKER_Y0 - 0.0004, 0.0004], [CHOKER_Y0 + 0.0008, 0.0026], [(CHOKER_Y0 + CHOKER_Y1) * 0.5, 0.0034],
			[CHOKER_Y1 - 0.0008, 0.0026], [CHOKER_Y1 + 0.0004, 0.0004]]
	var rings := []
	for e in prof:
		var y: float = e[0]
		var r := maxf(K.curve(neck, y), F.neck_skin_r(y)) + float(e[1])     # (on the figure's sheath round the neck's base)
		var ring := []
		for j in 36:
			var a := TAU * j / 36.0
			ring.append(Vector3(cos(a) * r, y, sin(a) * r * 1.05 - 0.006 + 0.012 * (y - 1.84) / 0.2))
		rings.append(ring)
	b.tube(rings, false)
	var ym := (CHOKER_Y0 + CHOKER_Y1) * 0.5
	var front := Vector3(0.0, ym, (maxf(K.curve(neck, ym), F.neck_skin_r(ym)) + 0.0034) * 1.05 - 0.006 + 0.012 * (ym - 1.84) / 0.2 + 0.002)
	_flower(b, front, Vector3(0, 0.15, 1), 0.0125, 0.0, 0.0, 0.3, null)


# A fine gold chain round the base of her neck, dipping in front to a little emerald heart.
static func _necklace(b: MBag) -> void:
	b.use(F.rule())
	b.mot = null
	b.group()
	b.paint(Color(0.8, 0, 0, 1), P_GOLD)
	var neck := _neck_table()
	# (as [y, x] down her front from her left to her right, then round the back of her neck at the top of the torso,
	# where it meets the neck: at a fixed height all the way round it lay out along her trapezius, too wide)
	var at := []
	for i in 37:
		var u := 1.0 - 2.0 * i / 36.0
		at.append(F.torso_front(1.775 + 0.15 * pow(absf(u), 1.8), 0.091 * sin(u * PI * 0.5), 0.0035, 1.0))
	for i in range(1, 25):
		at.append(F.torso_th(1.925, PI * 1.5 - PI * i / 24.0, 0.0035, 1.0))
	var pts := []
	for q: Vector3 in at:
		var p := q
		var y := p.y
		# where the head's neck stands proud of her shoulders (round the back), the chain lies on the neck instead
		var zc := -0.006 + 0.012 * (y - 1.84) / 0.2
		var r := K.curve(neck, clampf(y, 1.84, 2.04)) + 0.0035
		var d := Vector2(p.x, p.z - zc)
		var dn := d.normalized()
		var re := 1.0 / sqrt(pow(dn.x / r, 2.0) + pow(dn.y / (r * 1.05), 2.0))
		if d.length() < re:
			p = Vector3(dn.x * re, y, zc + dn.y * re)
		pts.append(p)
	b.round_tube(pts, Vector3.UP, 4, func(_t: float) -> float: return 0.0017, false)
	# the bail and the heart
	var y0 := 1.774
	var n := F.torso_normal(y0 - 0.02, PI * 0.5, 1.0)
	var top := F.torso_th(y0, 0.0, 0.0035, 1.0)
	b.group()
	var bail := []
	for i in 13:
		var a := TAU * i / 12.0
		bail.append(top + Vector3(0, -0.0045 + 0.0045 * cos(a), 0) + n * (0.0045 * sin(a) * 0.6 + 0.002))
	b.round_tube(bail, Vector3.RIGHT, 4, func(_t: float) -> float: return 0.0011, false)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_GEM)
	# (on the chest at its own height, lying along it: the upper chest slopes forward here, Dec 6 night, and a heart
	# hung straight down from the bail went into it)
	var hc := F.torso_th(y0 - 0.0205, 0.0, 0.0042, 1.0)
	var hx := Vector3.RIGHT
	var hy := n.cross(hx).normalized()
	if hy.y < 0.0:
		hy = -hy
	var size := 0.0115
	_slab(b, 5, 16, func(t: float, s: float) -> Array:
		var a := PI * s
		var hx2 := 16.0 * pow(sin(a), 3.0) / 17.0
		var hy2 := (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 17.0
		var p := hc + (hx * hx2 + hy * (hy2 + 0.2)) * size * t
		return [p + n * 0.0035 * (1.0 - t * t), n],
		func(t: float, _s: float) -> float: return 0.0015 + 0.003 * (1.0 - t * t))


# A satin ribbon along a path: width(t), thickness; its end cut in a V `notch` deep.
static func _ribbon(b: MBag, path: Array, up0: Vector3, width: Callable, thick: float, notch: float) -> void:
	var fr: Array = K.frames(path, up0)
	var rings := []
	var sides := 8
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		var w: float = width.call(t) * 0.5
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			var x := cos(a) * w
			var y := sin(a) * thick * 0.5
			var p: Vector3 = (path[i] as Vector3) + (fr[i][0] as Vector3) * x + (fr[i][1] as Vector3) * y
			if i == path.size() - 1:
				p -= (fr[i][2] as Vector3) * notch * (1.0 - absf(cos(a)))
			ring.append(p)
		rings.append(ring)
	b.tube(rings, true)


# Out from her arm's middle at p, across the arm (for facing things round it).
static func _arm_out(side: float, p: Vector3) -> Vector3:
	var c := F.arm_center(side, absf(p.x))
	return Vector3(0.0, p.y - c.y, p.z - c.z)


# Petal cap sleeves: five petals round the top of the upper arm from the shoulder, the bottom (against her side) left
# open. On the figure's rule, so they bend over the shoulder exactly as the skin under them does.
static func _sleeve_cap(b: MBag, side: float) -> void:
	b.use(F.rule())
	var thetas := [-2.0, -1.0, 0.0, 1.0, 2.0]
	for i in 5:
		var th: float = thetas[i] * 0.98
		var alt := 0.005 if i % 2 == 1 else 0.0
		b.group()
		b.paint(Color(1.0, K.hash1(i * 3.3 + side), 1.0, 1.0), P_PETAL)
		b.mot = null
		var x0 := 0.18 if th > -0.5 else 0.212     # (the back petals start further out: room for her ringlets)
		var x1 := 0.365 if side > 0 else 0.33
		var hw := 0.64
		var sc := 1.0 if side > 0 else 0.9      # (under the pauldron on her right: tucked in snug)
		_sheet(b, 8, 6, func(t: float, s: float) -> Vector3:
			var w := (0.82 + 0.18 * smoothstep(0.0, 0.5, t)) * (sqrt(maxf(1.0 - pow((t - 0.5) / 0.5, 2.0), 0.0)) if t > 0.5 else 1.0)
			var phi := th + s * hw * w
			# (the inner edge laid close on the shoulder, so the cap grows out of it rather than standing off it like a
			# box; the petals keep their order, each a little over the one before)
			var lay := smoothstep(0.0, 0.3, t)
			var d := (lerpf(0.0035, 0.011, lay) + 0.016 * sin(PI * t * 0.9) + 0.016 * t * t + alt * (0.35 + 0.65 * lay)
					+ 0.004 * (1.0 - s * s) * (1.0 - s * s) * lay) * sc
			# (each petal's inner end rounded, so the caps' inner edge is a row of petal tips, not a straight cut)
			return F.arm_point(side, lerpf(x0 + 0.04 * s * s, x1, t), phi, d),
			func(p: Vector3) -> Vector3: return _arm_out(side, p), Vector2(0.05, 0.14))


# Her right shoulder: three gilded leaves curved over the cap, the top one largest and outermost.
static func _pauldron(b: MBag, side: float) -> void:
	b.use(F.rule())
	b.mot = null
	# [round the arm from its top, x0, x1, half width, how far off the arm]
	var leaves := [[0.85, 0.215, 0.36, 0.72, 0.036], [-0.85, 0.215, 0.36, 0.72, 0.036], [0.0, 0.2, 0.385, 0.95, 0.045]]
	for li in leaves.size():
		var L: Array = leaves[li]
		var thc: float = L[0]
		var x0: float = L[1]
		var x1: float = L[2]
		var hw: float = L[3]
		var d0: float = L[4]
		b.group()
		b.paint(Color(0, float(li) / 3.0, 0, 1), P_ARMOUR)
		_slab(b, 10, 6, func(t: float, s: float) -> Array:
			var prof := maxf(pow(sin(PI * pow(t, 0.72)), 0.8), 0.3 * (1.0 - t))
			var phi := thc + s * hw * prof
			var d := d0 + 0.006 * sin(PI * t) + 0.004 * pow(1.0 - absf(s), 2.0) + 0.01 * pow(t, 3.0)
			return [F.arm_point(side, lerpf(x0, x1, t), phi, d), Vector3(0, cos(phi), sin(phi))],
			func(t: float, s: float) -> float: return 0.0022 + 0.0042 * (1.0 - s * s) * (1.0 - 0.5 * t))
	# a gold acorn of a stud where the leaves meet
	b.group()
	b.paint(Color(0.6, 1.0, 0, 1), P_GOLD)
	b.blob(F.arm_point(side, 0.207, 0.0, 0.054), 5, 8, func(d: Vector3) -> Vector3: return d * 0.011)


# Her right forearm: a bracer of gilded leaf scales (painted), rolled rims, three gilded leaves flaring at the elbow end.
static func _bracer(b: MBag, side: float) -> void:
	b.use(F.rule())
	b.mot = null
	b.group()
	b.paint(Color(0, 0, 1, 1), P_ARMOUR)
	var rings := []
	var prof := [[0.7, 0.002], [0.703, 0.0085], [0.712, 0.0095], [0.75, 0.0078], [0.8, 0.0072], [0.85, 0.0072],
			[0.89, 0.0075], [0.918, 0.0092], [0.926, 0.0092], [0.93, 0.002]]
	for e in prof:
		var ring := []
		for j in 22:
			ring.append(F.arm_point(side, float(e[0]), TAU * j / 22.0, float(e[1])))
		rings.append(ring)
	b.tube(rings, false)
	for li in 3:
		var thc: float = [0.0, 1.05, -1.05][li]
		b.group()
		b.paint(Color(0, 0.3 + 0.2 * li, 0, 1), P_ARMOUR)
		_slab(b, 7, 4, func(t: float, s: float) -> Array:
			var x := lerpf(0.722, 0.645, t)
			var prof2 := pow(sin(PI * pow(t, 0.7)), 0.8)
			var phi := thc + s * 0.42 * maxf(prof2, 0.35 * (1.0 - t))
			var d := 0.0135 + 0.009 * t * t + 0.002 * pow(1.0 - absf(s), 2.0) - (0.0005 if li != 0 else 0.0)
			return [F.arm_point(side, x, phi, d), Vector3(0, cos(phi), sin(phi))],
			func(t: float, s: float) -> float: return 0.002 + 0.0032 * (1.0 - s * s) * (1.0 - 0.6 * t))


# Her sleeves: lilac-and-rose chiffon puffed from under the petal caps and gathered just above the elbow into a satin
# band (painted). See-through, its own material; the puff breathes, a slow ripple running round it.
static func _chiffon_mesh() -> ArrayMesh:
	if _cache.has("chiffon"):
		return _cache["chiffon"]
	var b := MBag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1, 1), P_CHIFFON)
	for side: float in [-1.0, 1.0]:
		b.group()
		var x0 := 0.27
		var x1 := 0.612
		b.mot = func(p: Vector3) -> Array:
			var u := clampf((absf(p.x) - x0) / (x1 - x0), 0.0, 1.0)
			var d := _arm_out(side, p).normalized()
			var ph := fposmod(atan2(d.z, d.y) + u * 4.0 + side, TAU)
			return _push(d, 0.0028 * sin(PI * u), M_BREEZE, ph)
		var rings := []
		for i in 10:
			var u := float(i) / 9.0
			var x := lerpf(x0, x1, u)
			var puff := 0.004 + 0.019 * sin(PI * pow(u, 0.85)) * (1.0 - 0.12 * u)
			var ring := []
			for j in 24:
				var a := TAU * j / 24.0
				var fold := 0.0028 * sin(a * 6.0 + side) * (0.35 + smoothstep(0.55, 1.0, u)) * smoothstep(0.0, 0.25, u)
				ring.append(F.arm_point(side, x, a, puff + fold))
			rings.append(ring)
		b.tube(rings, false)
	b.mot = null
	_cache["chiffon"] = b.finish()
	return _cache["chiffon"]


# The petal cuff topping her left glove (on her right the bracer's gilded leaves do it): six lilac petals flaring
# back toward the elbow over the end of her chiffon; the vine rises from under it.
static func _glove_cuff(b: MBag, side: float) -> void:
	b.use(F.rule())
	for i in 6:
		var th := TAU * i / 6.0 + 0.3
		var alt := 0.0018 if i % 2 == 1 else 0.0
		b.group()
		b.paint(Color(1.0, K.hash1(i * 5.1 + 2.0), 1.0, 1.0), P_PETAL)
		b.mot = _push(Vector3(0, cos(th), sin(th)), 0.0012, M_BREEZE, i * 1.3)
		_sheet(b, 4, 3, func(t: float, s: float) -> Vector3:
			var w := sqrt(maxf(1.0 - pow((t - 0.35) / 0.65, 2.0), 0.0)) if t > 0.35 else lerpf(0.75, 1.0, t / 0.35)
			var phi := th + s * 0.62 * w
			return F.arm_point(side, lerpf(0.674, 0.606, t), phi, 0.0098 + alt + 0.011 * t * t + 0.0015 * (1.0 - s * s)),
			func(p: Vector3) -> Vector3: return _arm_out(side, p), Vector2(0.03, 0.07))
	b.mot = null


const VINE_PHI0 := -0.25 * TAU - 0.2   # (so it ends on top of the wrist, where the tendril rises)


# Her left forearm: a living vine wound round it, leaves stirring on it (the tendril at the wrist is its own piece).
static func _arm_vine(b: MBag, side: float) -> void:
	b.use(F.rule())
	b.group()
	b.paint(Color(0, 0, 0, 1), P_VINE)
	b.mot = null
	var path := []
	for i in 61:
		var f := float(i) / 60.0
		path.append(F.arm_point(side, lerpf(0.655, 0.945, f), VINE_PHI0 + f * 2.25 * TAU, 0.0052))
	b.round_tube(path, Vector3(side, 0, 0), 5, func(t: float) -> float: return 0.0042 * (1.0 - 0.55 * smoothstep(0.85, 1.0, 1.0 - t)))
	b.paint(Color(0, 0, 0, 1), P_LEAF)
	for i in 7:
		var f := (float(i) + 0.6) / 7.6
		var phi := VINE_PHI0 + f * 2.25 * TAU
		var base := F.arm_point(side, lerpf(0.655, 0.945, f), phi, 0.006)
		var nn := Vector3(0, cos(phi), sin(phi))
		var dir := (Vector3(side * (0.6 if i % 2 == 0 else -0.5), 0, 0) + Vector3(0, -sin(phi), cos(phi)) * (0.8 if i % 2 == 0 else -0.8)).normalized()
		b.group()
		b.mot = _push(nn, 0.0035, M_BREEZE, i * 2.3)
		_leaf(b, base, dir, nn, 0.034, 0.013, -0.25)
	b.mot = null


# The tendril at her left wrist: rides the forearm bone (so it can curl about its root). A coil tightening toward
# its tip, lifting off the top of the arm; the shader curls it tighter and lets it go again.
static func _tendril_mesh() -> ArrayMesh:
	if _cache.has("tendril"):
		return _cache["tendril"]
	var b := MBag.new()
	b.paint(Color(0, 0, 0, 1), P_VINE)
	var root := F.arm_point(1.0, 0.945, VINE_PHI0 + 2.25 * TAU, 0.0052)
	var pts := [root]
	var heading := 0.45            # in the arm's x-y plane: 0 = straight out along the arm, + = up
	var p := root
	var n := 28
	var ds := 0.0042
	for i in n:
		var t := float(i + 1) / n
		heading += 0.06 + 0.42 * t * t
		p += Vector3(cos(heading), sin(heading), 0.0) * ds * (1.0 - 0.45 * t)
		pts.append(p)
	var cnt := pts.size()
	b.mot = func(q: Vector3) -> Array:
		var t := clampf(q.distance_to(root) / 0.06, 0.0, 1.0)
		return _swing(root, Vector3(0, 0, 1), 0.9 * t * t, M_CURL, 0.7)
	b.round_tube(pts, Vector3(0, 0, 1), 5, func(t: float) -> float: return 0.0026 * (1.0 - 0.6 * t))
	# a curl of a leaf at its foot
	b.paint(Color(0, 0, 0, 1), P_LEAF)
	b.group()
	_leaf(b, root + Vector3(0.004, 0.002, 0.0), Vector3(0.6, 0.1, 0.8), Vector3(0, 1, 0), 0.026, 0.011, -0.15)
	b.mot = null
	_cache["tendril"] = b.finish(true)
	return _cache["tendril"]


# ================================================================ the skirt: three layers of petals

# The hem by angle round her (0 front): high in front, long behind.
static func _hem(layer: int, th: float) -> float:
	var back := pow((1.0 - cos(th)) * 0.5, 1.2)
	match layer:
		0:
			return 0.85 - 0.36 * back
		1:
			return 0.95 - 0.31 * back
	return 1.15 - 0.08 * back


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := MBag.new()
	b.use(_skirt_weights)
	for layer in 3:
		var n: int = [12, 10, 8][layer]
		var ha := PI / n * (1.34 if layer < 2 else 1.42)
		for i in n:
			var thc := TAU * (float(i) + (0.5 if layer == 1 else 0.0) + (0.25 if layer == 2 else 0.0)) / n
			var alt := 0.0045 if i % 2 == 1 else 0.0
			var y0 := SKIRT_TOP
			var y1 := _hem(layer, thc)
			var seed := K.hash1(i * 7.1 + layer * 3.3)
			var lay := layer
			b.group()
			b.paint(Color(layer * 0.5, seed, 0.0, 1.0), P_PETAL)
			var amp := [0.011, 0.011, 0.006][layer] as float
			b.mot = func(p: Vector3) -> Array:
				var t := clampf((y0 - p.y) / (y0 - y1), 0.0, 1.0)
				return _push(Vector3(sin(thc), 0.0, cos(thc)), amp * t * t, M_STIR, i * 1.7 + layer * 2.1)
			var flare: float = [0.02, 0.02, 0.013][layer]
			_sheet(b, [12, 12, 10][layer] as int, 7, func(t: float, s: float) -> Vector3:
				var y := lerpf(y0, y1, t)
				var w := (0.8 + 0.2 * smoothstep(0.0, 0.6, t)) * (sqrt(maxf(1.0 - pow((t - 0.6) / 0.4, 2.0), 0.0)) if t > 0.6 else 1.0)
				var th := thc + s * ha * w
				var out := _lay(lay, y) + alt * lerpf(0.27, 1.0, smoothstep(1.39, 1.3, y)) + 0.0045 * pow(1.0 - s * s, 2.0) * smoothstep(1.412, 1.3, y) \
						+ flare * pow(smoothstep(0.7, 1.0, t), 2.0)
				return _skirt_pt(y, th, out),
				func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z),
				Vector2(ha * 0.25, (y0 - y1)))
	b.mot = null
	_cuffs(b)
	_cache["skirt"] = b.finish()
	return _cache["skirt"]


# ================================================================ legs, boots, leaf cuffs

const BOOT_TOP := 0.565


# Plum leggings (the figure's legs, from inside her hips down into the boots) and brown knee boots: the shaft goes
# round the leg itself (F.leg_point, so the calf and knee fill it as they fill the leg), laced up the front, on into
# the figure's foot made a little fuller for the boot's.
static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := MBag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_LEGGINGS)
		F.leg_tube(b, side, F.LEG_TOP, BOOT_TOP - 0.05, 0.0, 16, true)
		# the boot's shaft: from under the knee to the ankle, on into the foot; laced at the front (UV.x 0)
		b.group()
		b.paint(Color(0, 0, 1, 1), P_LEATHER)
		var rd := [[BOOT_TOP + 0.005, 0.004], [BOOT_TOP + 0.0045, 0.0125]]     # (the rim turns in)
		for k in 17:
			rd.append([lerpf(BOOT_TOP, 0.19, float(k) / 16.0), 0.0085])
		var rings := []
		for e in rd:
			var ring := []
			for j in 16:
				ring.append(F.leg_point(side, float(e[0]), TAU * j / 16.0, float(e[1])))
			rings.append(ring)
		var ank := F.leg_center(side, 0.19)
		for e in [[Vector3(0, -0.05, 0.004), 0.041], [Vector3(0, -0.1, 0.012), 0.044]]:
			var c: Vector3 = ank + (e[0] as Vector3)
			var r: float = e[1]
			var ring := []
			for j in 16:
				var a := TAU * j / 16.0
				ring.append(c + Vector3(sin(a) * side, 0.0, cos(a)) * r)
			rings.append(ring)
		b.tube(rings, false)
		# the foot: the figure's, a little fuller; a flat sole (painted)
		b.group()
		b.paint(Color(0, 0, 0, 1), P_LEATHER)
		F.foot(b, side, 0.004)
	_cache["legs"] = b.finish()
	return _cache["legs"]


# The leaf cuffs round the boots' tops (with the skirt's two-sided material, so in the skirt mesh's bag).
static func _cuffs(b: MBag) -> void:
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		var n := 8
		for i in n:
			var thc := TAU * float(i) / n + side * 0.2
			var alt := 0.0035 if i % 2 == 1 else 0.0
			b.group()
			b.paint(Color(0, K.hash1(i * 5.1 + side), 0, 1), P_LEAF)
			b.mot = _push(Vector3(sin(thc), 0, cos(thc)), 0.0035, M_BREEZE, i * 1.3 + side)
			var L := 0.078
			_slab(b, 6, 4, func(t: float, s: float) -> Array:
				var y := BOOT_TOP + 0.008 - L * t * 0.97
				var w := 0.5 * pow(sin(PI * pow(t, 0.75)), 0.85) + 0.12 * (1.0 - t)
				var th := thc + s * (TAU / n) * 0.78 * w
				var d := 0.0085 + 0.0062 + alt + 0.013 * t * t + 0.002 * (1.0 - s * s)
				# (th is round from her front toward +x; the leg's own angle runs toward her outside)
				return [F.leg_point(side, y, th * side, d), Vector3(sin(th), 0, cos(th))],
				func(t: float, s: float) -> float: return 0.0018 + 0.0026 * (1.0 - s * s))
	b.mot = null


# A bellflower hanging from the outside of a boot's cuff: rides the shin bone, swings, glows at its mouth.
static func _bell_mesh(side: float) -> ArrayMesh:
	var key := "bell%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var b := MBag.new()
	var th := 1.25
	var dir := Vector3(sin(th) * side, 0, cos(th))
	var hinge := F.leg_point(side, BOOT_TOP - 0.006, th, 0.032)
	b.mot = _swing(hinge, Vector3(0, 0, 1) + Vector3(1, 0, 0) * 0.35, 0.32, M_SWING, 0.8 + side)
	# the stem: out and over, down
	b.group()
	b.paint(Color(0, 0, 0, 1), P_VINE)
	var top := hinge + dir * 0.022 + Vector3(0, -0.012, 0)
	var stem := K.spline([hinge - dir * 0.004, hinge + dir * 0.009 + Vector3(0, 0.004, 0), top + Vector3(0, 0.003, 0), top + Vector3(0, -0.004, 0)], 8)
	b.round_tube(stem, Vector3.UP, 5, func(t: float) -> float: return 0.0022 * (1.0 - 0.3 * t))
	# the bell: a lathe, five flared lobes at the mouth
	b.group()
	b.paint(Color(0, 0, 0, 1), P_BELL)
	var hgt := 0.036
	var P := []
	var U := []
	for i in 9:
		var u := float(i) / 8.0
		var r := 0.0035 + 0.0125 * pow(u, 0.9) + 0.005 * smoothstep(0.7, 1.0, u)
		var row := []
		var ur := []
		for j in 17:
			var a := TAU * j / 16.0
			var lobe := 1.0 + 0.14 * cos(a * 5.0) * smoothstep(0.65, 1.0, u)
			var y := -hgt * u + 0.004 * smoothstep(0.75, 1.0, u) * (1.0 + cos(a * 5.0))
			row.append(top + Vector3(cos(a) * r * lobe, y - 0.004, sin(a) * r * lobe))
			ur.append(Vector2(float(j) / 16.0, u))
		P.append(row)
		U.append(ur)
	b.sheet(P, _grid_n(P, func(p: Vector3) -> Vector3: return Vector3(p.x - top.x, 0.2, p.z - top.z)), U)
	# its clapper: a glowing bead at the mouth
	b.group()
	b.paint(Color(0, 0, 0, 1), P_HEART)
	b.blob(top + Vector3(0, -hgt * 0.92, 0), 4, 8, func(d: Vector3) -> Vector3: return d * 0.0055)
	b.mot = null
	_cache[key] = b.finish(true)
	return _cache[key]


# ================================================================ the posies at her pigtail ties

static func _posy_mesh(tie_l: Vector3, tie_r: Vector3, head_c := Vector3(0.0, 2.127, 0.014), bow_face := Vector3(0.38, 0.3, 0.87)) -> ArrayMesh:
	var key := "posy_%s_%s_%s_%s" % [tie_l, tie_r, head_c, bow_face]
	if _cache.has(key):
		return _cache[key]
	var b := MBag.new()
	for side: float in [-1.0, 1.0]:
		var t: Vector3 = tie_l if side > 0 else tie_r
		# the bow's own frame (as the head builds it): its face out, up a little and to the front; the loops rise in
		# a V either side of the knot, so the posy is tucked into the knot and sprouts up through the V
		var N := (t - head_c).normalized()
		var Bn := (bow_face * Vector3(side, 1, 1)).normalized()   # (the head's BOW_FACE)
		var kc := t + N * 0.018 + Bn * 0.012
		var at := kc + Vector3.UP * 0.009 - Bn * 0.004
		var up := (Vector3.UP + N * 0.35).normalized()
		var nodax := up.cross(Bn).normalized()
		var m := _swing(at, nodax, 0.16, M_NOD, side * 1.9)
		b.mot = m
		# two little stems, a flower on each: the big one nodding forward, the bud-sized one looking back
		var tips := []
		for k in 2:
			var dir: Vector3 = (up + Bn * ([0.35, -0.55][k] as float) + N * ([0.1, 0.35][k] as float)).normalized()
			var ln: float = [0.03, 0.022][k]
			var path := []
			for i in 5:
				var s := i / 4.0
				path.append(at + dir * ln * s + Bn * ([0.006, -0.004][k] as float) * s * s)
			b.group()
			b.paint(Color(0, 0, 0, 1), P_VINE)
			b.round_tube(path, N, 5, func(s: float) -> float: return lerpf(0.0024, 0.0016, s))
			tips.append([path[4], dir])
		b.paint(Color(0, 0, 0, 1), P_LEAF)
		for k in 3:
			var ld: Vector3 = (up * ([0.55, 0.25, 0.3][k] as float) + N * 0.6 + Bn * ([0.15, 0.9, -0.9][k] as float)).normalized()
			b.group()
			_leaf(b, at, ld, N + Vector3.UP * 0.3, [0.036, 0.03, 0.03][k] as float, 0.012, 0.12)
		_flower(b, tips[0][0] as Vector3, (tips[0][1] as Vector3) + Bn * 0.9, 0.024, 0.0, 0.0, side, m)
		_flower(b, tips[1][0] as Vector3, (tips[1][1] as Vector3) - Bn * 0.6 + N * 0.3, 0.017, 1.0, 0.0, side + 1.0, m)
		b.mot = null
	_cache[key] = b.finish(true)
	return _cache[key]


# ================================================================ her halo ("sara_tall_halo")

const RING_R := 0.118


# In the head bone's space, fitted to the head's hull (so any head can wear it): a fine gold ring floating over it.
static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SaraHalo"
	# (its size from the head's width a little under the top: pigtails, bows and hats lower down don't count)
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
	holder.name = "Ring"
	# (just over the top of her hair: the stray curl on her crown, ~4.5 cm up, peeks into the ring)
	holder.position = Vector3(0, top + 0.048, zc)
	holder.rotation.x = -0.09
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = _halo_mesh()
	mi.material_override = material("", true, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 0.05
	holder.add_child(mi)
	var mote := MeshInstance3D.new()
	mote.name = "Mote"
	mote.mesh = _mote_mesh()
	mote.material_override = K.material("sara_tall_mote", MOTE_SHADER, {"ring": RING_R + 0.016})
	mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mote.custom_aabb = AABB(Vector3(-0.2, -0.06, -0.2), Vector3(0.4, 0.12, 0.4))
	holder.add_child(mote)
	var l := OmniLight3D.new()
	l.light_color = Color(0.96, 0.9, 1.0)
	l.light_energy = 0.3
	l.omni_range = 1.2 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = Vector3(0, top + 0.04, zc)
	n.add_child(l)
	return n


static func _ring_dir(a: float) -> Vector3:
	return Vector3(sin(a), 0.0, cos(a))


static func _halo_mesh() -> ArrayMesh:
	if _cache.has("halo"):
		return _cache["halo"]
	var b := MBag.new()
	var R := RING_R
	# the gold ring: an oval section, a raised rib every eighth of the way round
	b.paint(Color(0.5, 0, 0, 1), P_GOLD)
	var rings := []
	var segs := 64
	for i in segs + 1:
		var a := TAU * i / segs
		var k := 1.0 + 0.25 * pow(absf(cos(a * 4.0)), 40.0)
		var ring := []
		for j in 7:
			var bb := TAU * j / 7.0
			ring.append(_ring_dir(a) * (R + cos(bb) * 0.0078 * k) + Vector3.UP * sin(bb) * 0.006 * k)
		rings.append(ring)
	b.tube(rings, false)
	# the vine, seven turns round it
	b.group()
	b.paint(Color(0, 0, 0, 1), P_VINE)
	var wraps := 7.0
	var vpts := []
	for i in 81:
		var a := TAU * i / 80.0
		vpts.append(_ring_dir(a) * (R + 0.0098 * cos(a * wraps)) + Vector3.UP * 0.0098 * sin(a * wraps))
	b.round_tube(vpts, Vector3.UP, 4, func(t: float) -> float: return 0.0021 + 0.0004 * sin(t * TAU * 3.0))
	# five flowers; the front one biggest. They close and open in turn, a wave going round.
	var flowers := [[0.0, 1.0, 0.0], [1.25, 0.78, 1.0], [-1.25, 0.78, 0.5], [2.5, 0.72, 0.0], [-2.5, 0.72, 1.0]]
	# leaves between them, swaying
	b.paint(Color(0, 0, 0, 1), P_LEAF)
	var nleaf := 16
	for kk in nleaf:
		var a := TAU * (kk + 0.5) / nleaf + 0.05
		var near := false
		for f in flowers:
			if absf(wrapf(a - float(f[0]), -PI, PI)) < 0.24:
				near = true
		if near:
			continue
		var base := _ring_dir(a) * (R + 0.0098 * cos(a * wraps)) + Vector3.UP * 0.0098 * sin(a * wraps)
		var outw := _ring_dir(a)
		var tang := Vector3(cos(a), 0.0, -sin(a))
		var dir := (outw * 0.7 + tang * (0.6 if kk % 2 == 0 else -0.6) + Vector3.UP * (0.35 if kk % 3 == 0 else -0.12)).normalized()
		var nrm := (Vector3.UP + outw * 0.3).normalized()
		b.group()
		b.mot = _swing(base, dir.cross(nrm), 0.16, M_BREEZE, kk * 1.7)
		_leaf(b, base, dir, nrm, 0.02 - 0.003 * (kk % 3), 0.0075, 0.1)
	b.mot = null
	var fi := 0
	for f in flowers:
		var a: float = f[0]
		var s: float = f[1]
		var at := _ring_dir(a) * (R + 0.006) + Vector3.UP * 0.0075
		var face := (_ring_dir(a) * 0.55 + Vector3.UP).normalized()
		_flower(b, at, face, 0.021 * s, float(f[2]), 1.05, float(fi) * 1.26)
		fi += 1
	b.mot = null
	_cache["halo"] = b.finish(true)
	return _cache["halo"]


# The mote: one glowing bead and four fading ones behind it, all at the origin: MOTE_SHADER flies them round.
static func _mote_mesh() -> ArrayMesh:
	if _cache.has("mote"):
		return _cache["mote"]
	var b := MBag.new()
	for i in 5:
		var lag := float(i) / 4.0
		var r := 0.0055 * (1.0 - lag * 0.6)
		b.group()
		b.paint(Color(lag, 0, 0, 1), 0.0)
		b.blob(Vector3.ZERO, 5 if i == 0 else 3, 8 if i == 0 else 5, func(d: Vector3) -> Vector3: return d * r)
	_cache["mote"] = b.finish(true)
	return _cache["mote"]


const MOTE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform float ring = 0.128;
varying float lag;
void vertex() {
	lag = COLOR.r;
	float t = TIME * 0.62 - lag * 0.22;
	float r = ring + 0.008 * sin(t * 3.7);
	vec3 c = vec3(sin(t) * r, 0.018 * sin(t * 2.3) + 0.01, cos(t) * r);
	VERTEX = VERTEX + c;
	VERTEX.y += 0.006 * sin(TIME * 1.25) + 0.002 * sin(TIME * 2.7);
}
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c = mix(vec3(0.85, 0.75, 1.0), vec3(1.0, 0.97, 0.85), f);
	float tw = 0.75 + 0.25 * sin(TIME * 9.0 + lag * 5.0);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * (2.2 - lag * 1.8) * (0.35 + 0.65 * f) * tw;
}
"""


# ================================================================ her wings

const WING_ROOT := Vector3(0.05, 1.62, -0.107)     # (just inside her back: F's back is at z -0.097 there)


# A "Wings" node with "L" and "R" (the rig turns those: fold, spread, beat). Each: the two membranes (one mesh, the
# wing shader) and the bud they grow from, sunk into her back.
static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		# the upper and the lower wing on nodes of their own at the root, so wing_motion.gd beats them a little out of
		# step (a dragonfly's pairs); the shader's flutter rides on top
		for k in 2:
			var pair := Node3D.new()
			pair.name = "Upper" if k == 0 else "Lower"
			wing.add_child(pair)
			var mi := MeshInstance3D.new()
			mi.name = "Membrane"
			mi.mesh = _wing_mesh(side, k)
			mi.material_override = K.material("sara_tall_wing", WING_SHADER, {})
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = 0.2
			pair.add_child(mi)
		var bud := MeshInstance3D.new()
		bud.name = "Bud"
		bud.mesh = _bud_mesh()
		bud.material_override = material("", false)
		wing.add_child(bud)
	return n


static func _bud_mesh() -> ArrayMesh:
	if _cache.has("bud"):
		return _cache["bud"]
	var b := MBag.new()
	b.paint(Color(0, 0, 0, 1), P_VINE)
	b.blob(Vector3(0, 0, 0.006), 7, 10, func(d: Vector3) -> Vector3:
		var a := atan2(d.y, d.x)
		var rr := 0.021 * (1.0 + 0.12 * sin(a * 5.0) * (1.0 - absf(d.z)))
		return Vector3(d.x * rr, d.y * rr, d.z * rr * 0.75))
	b.group()
	b.paint(Color(0.6, 1.0, 0, 1), P_GOLD)
	b.blob(Vector3(0, 0, -0.012), 4, 8, func(d: Vector3) -> Vector3: return d * 0.0075)
	_cache["bud"] = b.finish(true)
	return _cache["bud"]


# Both membranes of one wing, in the wing's own space (root at the origin, x out to her side, y up, -z behind her).
# UV = (along 0 root .. 1 tip, across 0 .. 1), UV2 = the same in metres (along, across from the centre line).
# COLOR.r = which (0 upper, 1 lower), COLOR.g = side (0 her right, 1 her left).
#   which: 0 the upper wing only, 1 the lower only, -1 both in one mesh.
static func _wing_mesh(side: float, which := -1) -> ArrayMesh:
	var key := "wing%d_%d" % [int(side), which]
	if _cache.has(key):
		return _cache[key]
	var b := MBag.new()
	if which != 1:
		# the upper wing: long, broad toward its rounded tip, the top edge straighter, the trailing edge softly scalloped
		b.paint(Color(0.0, 0.5 + 0.5 * side, 0, 1), 0.0)
		var up_pts := [Vector3(0.0, 0.015, 0), Vector3(0.24, 0.17, 0), Vector3(0.5, 0.37, 0), Vector3(0.72, 0.55, 0), Vector3(0.84, 0.66, 0)]
		_membrane(b, side, K.spline(up_pts, 36), 0.105, 0.2, false)
	if which != 0:
		# the lower wing: a rounder lobe sweeping down, drawn out into a swallowtail with a drop at its end
		b.group()
		b.paint(Color(1.0, 0.5 + 0.5 * side, 0, 1), 0.0)
		var lo_pts := [Vector3(0.0, -0.01, 0), Vector3(0.17, -0.16, 0), Vector3(0.31, -0.34, 0), Vector3(0.38, -0.52, 0),
				Vector3(0.4, -0.67, 0), Vector3(0.37, -0.79, 0)]
		_membrane(b, side, K.spline(lo_pts, 40), 0.115, 0.085, true)
	_cache[key] = b.finish(true)
	return _cache[key]


# One membrane along a centre line (in the wing's plane); w_out / w_in: half widths at the widest on the outer
# (leading / upper) and inner sides.
static func _membrane(b: MBag, side: float, cl: Array, w_out: float, w_in: float, lower: bool) -> void:
	var n := cl.size()
	var nv := 12
	var P := []
	var U := []
	var U2 := []
	var along := 0.0
	var lens := [0.0]
	for i in range(1, n):
		along += ((cl[i] as Vector3) - (cl[i - 1] as Vector3)).length()
		lens.append(along)
	for i in n:
		var u := float(i) / (n - 1)
		var tg: Vector3 = ((cl[mini(i + 1, n - 1)] as Vector3) - (cl[maxi(i - 1, 0)] as Vector3)).normalized()
		var pp := Vector3(-tg.y, tg.x, 0.0)      # toward the top / outer edge
		var wo: float
		var wi: float
		if lower:
			var lobe := pow(sin(PI * pow(minf(u / 0.62, 1.0), 0.75)), 0.8) if u < 0.62 else 0.0
			var tail := 0.11 * smoothstep(0.5, 0.62, u) * (1.0 - smoothstep(0.86, 0.9, u))
			var drop := 0.24 * sqrt(maxf(0.0, 1.0 - pow((u - 0.935) / 0.065, 2.0)))
			var wr := maxf(maxf(lobe, tail), drop)
			var lob := smoothstep(0.5, 0.62, u)
			wo = lerpf(w_out * wr, 0.11 * wr, lob)
			wi = lerpf(w_in * wr, 0.11 * wr, lob)
		else:
			var prof := pow(sin(PI * pow(u, 0.72)), 0.75) * (1.0 - 0.12 * u)
			prof = maxf(prof, 0.05)
			wo = w_out * prof
			wi = w_in * prof * (1.0 + 0.045 * sin(u * TAU * 3.0) * smoothstep(0.25, 0.5, u))
		wo = maxf(wo, 0.003)
		wi = maxf(wi, 0.003)
		var row := []
		var ur := []
		var u2 := []
		for j in nv + 1:
			var v := float(j) / nv
			var s := v * 2.0 - 1.0
			var off := s * (wo if s > 0.0 else wi)
			var q: Vector3 = (cl[i] as Vector3) + pp * off
			# bowed back through the middle, the tip curling back; the lower wing a touch behind the upper
			q.z = -0.045 * sin(PI * u) * (1.0 - s * s * 0.5) - 0.07 * u * u - (0.008 if lower else 0.0)
			row.append(Vector3(q.x * side, q.y, q.z))
			ur.append(Vector2(u, v))
			u2.append(Vector2(lens[i], off))
		P.append(row)
		U.append(ur)
		U2.append(u2)
	b.sheet(P, _grid_n(P, func(_p: Vector3) -> Vector3: return Vector3(0, 0, -1)), U, U2)


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
varying float lobe;
varying float side;
varying vec2 m;

float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float line(float x, float w) {
	float fw = fwidth(x);
	float ww = max(w, fw * 0.7);
	return (1.0 - smoothstep(ww - fw, ww + fw, abs(x))) * min(1.0, w / ww * 1.5);
}
float sd_heart(vec2 p) {
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) { return length(p - vec2(0.25, 0.75)) - 0.35355; }
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}

void vertex() {
	lobe = COLOR.r;
	side = COLOR.g * 2.0 - 1.0;
	m = UV2;
	// a constant small flutter, and every ~7 s a quick flitter; the lower wing a beat behind
	float t = TIME;
	float c = mod(t + 3.1, 7.3);
	float burst = smoothstep(0.0, 0.12, c) * (1.0 - smoothstep(0.5, 0.95, c));
	float ph = lobe * 1.3;
	float a = side * (0.05 * sin(t * 2.6 + ph) + 0.11 * burst * sin(t * 36.0 + ph));
	vec3 p = VERTEX;
	VERTEX.x = p.x * cos(a) + p.z * sin(a);
	VERTEX.z = -p.x * sin(a) + p.z * cos(a);
	// a ripple running out along it
	VERTEX.z += sin(t * 3.4 - UV.x * 7.0 + lobe * 2.0) * 0.008 * UV.x * UV.x * (1.0 + burst);
}

void fragment() {
	// (kept inside the wing, Dec 23: seen edge on, a triangle can touch a corner of a pixel and miss its middle, and
	// anti-aliasing then reads UV far off its end. The edge's blue went below zero there and pow() of that is no
	// number: one bad pixel, which the glow blew up into a white flash)
	float u = clamp(UV.x, 0.0, 1.0);
	float v = clamp(UV.y, 0.0, 1.0);
	float s = v * 2.0 - 1.0;
	// veins: long ones from the root out to the edge, an uneven ladder of cross veins between them
	float nv = lobe > 0.5 ? 5.0 : 6.0;
	float vy = (v + 0.05 * sin(u * 7.0 + lobe * 2.0)) * nv;
	float col_id = floor(vy);
	float lv = line(vy - floor(vy + 0.5), 0.022) * step(0.05, u);
	float cu = u * (lobe > 0.5 ? 8.0 : 10.0) + 0.45 * h21(vec2(col_id, 3.0 + lobe)) + 0.25 * sin(v * 9.0 + col_id);
	float cv = line(cu - floor(cu + 0.5), 0.018) * step(0.08, u) * step(u, 0.94);
	float edge = 1.0 - smoothstep(0.0, 0.045, min(1.0 - abs(s), (1.0 - u) * 3.0));
	float lead = (1.0 - smoothstep(0.0, 0.08, 1.0 - s)) * 0.6;
	float vein = clamp(max(max(lv * 0.8, cv * 0.5), max(edge, lead)), 0.0, 1.0);
	// a thin film's colours, turning with the angle you see it at
	float fres = 1.0 - abs(dot(NORMAL, VIEW));
	float hue = fract(0.56 + 0.5 * fres + 0.25 * u + 0.18 * lobe + 0.05 * sin(v * 6.0 + TIME * 0.3));
	vec3 irid = 0.5 + 0.5 * cos(6.2832 * (hue + vec3(0.0, 0.33, 0.67)));
	vec3 tint = mix(vec3(0.74, 0.62, 1.0), vec3(1.0, 0.66, 0.86), lobe);
	vec3 col = mix(tint, irid, 0.5);
	col = mix(col, vec3(1.0, 0.86, 0.55), smoothstep(0.2, 0.0, u) * 0.7);
	vec3 vcol = mix(vec3(1.0, 0.9, 0.6), vec3(0.88, 0.95, 1.0), u);
	// light pulses out along the veins, slowly, one wing pair after the other
	float pulse_at = fract(TIME * 0.19 + lobe * 0.5) * 1.5 - 0.2;
	float pulse = exp(-pow(abs((u - pulse_at) * 7.0), 2.0));
	// glints, twinkling
	vec2 cell = floor(vec2(u * 46.0, v * 14.0));
	float tw = step(0.93, h21(cell + floor(TIME * 2.0 + h21(cell) * 3.0)));
	vec2 fc = fract(vec2(u * 46.0, v * 14.0)) - 0.5;
	float glint = tw * exp(-dot(fc, fc) * 30.0) * (0.3 + 0.7 * pulse) * smoothstep(0.15, 0.5, u);
	vec3 c = mix(col, vcol, vein);
	float a = 0.3 + 0.32 * fres + 0.7 * vein + pulse * 0.1 + glint;
	vec3 emit = pow(max(c, vec3(0.0)), vec3(2.2)) * (0.1 + 0.55 * vein * (0.5 + 0.8 * pulse)) + pow(irid, vec3(2.2)) * pulse * 0.16
			+ vec3(1.0, 0.95, 0.85) * glint * 0.9;
	// the lower wings: a sparkly green heart on the lobe, a glowing drop at the swallowtail's end
	if (lobe > 0.5) {
		vec2 q = vec2(m.y - 0.005, -(m.x - 0.2)) / 0.058;
		float d = sd_heart(q + vec2(0.0, 0.55)) * 0.058;
		float fw = max(fwidth(d), 1e-5);
		float cov = 1.0 - smoothstep(-fw, fw, d);
		float rim = 1.0 - smoothstep(0.0024 - fw, 0.0024 + fw, abs(d + 0.0024));
		vec2 gc = floor(m * 260.0);
		float r = h21(gc);
		float sp = pow(max(sin(TIME * (1.3 + 2.2 * r) + r * 40.0), 0.0), 14.0) * step(0.55, r);
		vec3 green = mix(vec3(0.05, 0.45, 0.2), vec3(0.35, 0.95, 0.55), clamp(q.y * 0.8 + 0.3, 0.0, 1.0));
		c = mix(c, green * (0.85 + 0.3 * h21(gc + 7.0)) + vec3(0.7, 1.0, 0.8) * sp, cov);
		c = mix(c, vec3(1.0, 0.85, 0.45), rim);
		emit += (pow(vec3(0.5, 1.0, 0.65), vec3(2.2)) * (sp * 1.6 + 0.12) * cov + vec3(1.0, 0.8, 0.4) * rim * 0.25);
		a = max(a, max(cov * 0.85, rim));
		float dropf = smoothstep(0.86, 0.9, u);
		float core = dropf * (1.0 - smoothstep(0.0, 0.9, abs(s))) ;
		float beat = 0.7 + 0.3 * sin(TIME * 2.2 + side * 1.5);
		vec3 dc = mix(vec3(0.85, 0.7, 1.0), vec3(1.0, 0.97, 0.88), core);
		c = mix(c, dc, dropf);
		emit += pow(dc, vec3(2.2)) * dropf * (0.5 + 1.2 * core) * beat;
		a = max(a, dropf * 0.92);
	}
	vec3 lin = pow(max(c, vec3(0.0)), vec3(2.2));
	ALBEDO = lin * 0.45;
	ROUGHNESS = 0.18;
	SPECULAR = 0.65;
	BACKLIGHT = lin * 0.6;
	EMISSION = emit;
	ALPHA = clamp(a, 0.0, 0.96);
}
"""


# ================================================================ the material

static func material(skin_hex: String, two_sided: bool, bob := 0.0, sheer := false, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	params["bob"] = bob
	if sheer:
		# (the chiffon: see-through, outer faces only so it never sorts against itself)
		return K.material("sara_tall_sheer", "shader_type spatial;\n#define SHEER\nrender_mode diffuse_burley, cull_back, depth_draw_opaque;\n" + _neckline_code() + SHADER, params)
	return K.material("sara_tall" + ("2" if two_sided else "") + ("n" if no_shadows else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "", ", shadows_disabled" if no_shadows else ""])
			+ _neckline_code() + SHADER, params)


# The figure's neckline and cleavage shade for the shader (tall_figure.gd neckline_code: cleave_ao, fold_ao), built
# for her own figure whatever is set when it is asked (as the Pegasus Maiden's).
static func _neckline_code() -> String:
	var was := [F._oy, F._ow, F._op]
	var cup_was: float = F.cup
	F.use_cup(F.CUP_C)
	F.use_open(1.69, 0.19, 1.0)
	var code := F.neckline_code()
	F.use_open(was[0], was[1], was[2])
	F.use_cup(cup_was)
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 bodice_col; uniform vec3 bodice_dark_col; uniform vec3 bodice_light_col; uniform vec3 underlay_col;
uniform vec3 gold_col; uniform vec3 gold_light_col;
uniform vec3 leggings_col; uniform vec3 leggings_light_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col; uniform vec3 sole_col;
uniform vec3 petal_deep_col; uniform vec3 petal_mid_col; uniform vec3 petal_pale_col; uniform vec3 petal_rose_col;
uniform vec3 satin_col; uniform vec3 satin_light_col;
uniform vec3 leaf_col; uniform vec3 leaf_light_col; uniform vec3 vine_col; uniform vec3 verdigris_col;
uniform vec3 bell_col; uniform vec3 glow_col; uniform vec3 heart_glow_col; uniform vec3 fairy_col;
uniform float bob = 0.0;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 m2;

vec3 rot(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

float wave(float kind, float ph, float t) {
	if (kind < 1.5) { return sin(t * 1.3 + ph) + 0.3 * sin(t * 2.9 + ph * 1.3); }            // a breeze
	if (kind < 2.5) { return 0.6 * sin(t * 1.1 + ph) + 0.4 * sin(t * 2.3 + ph * 1.7); }      // a stir
	if (kind < 3.5) { float c = 0.5 - 0.5 * cos(t * 0.55 + ph); return smoothstep(0.45, 1.0, c); }   // bloom: 0 open
	if (kind < 4.5) { return sin(t * 1.9 + ph) + 0.35 * sin(t * 3.1 + ph * 1.7); }           // a swing
	if (kind < 5.5) { return 0.55 + 0.45 * sin(t * 0.42 + ph); }                             // curling
	return sin(t * 1.05 + ph) + 0.4 * sin(t * 2.2 + ph);                                     // a nod
}

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	m2 = UV2;
	if (CUSTOM1.w != 0.0) {
		float kind = floor(CUSTOM2.w / 10.0);
		float ph = CUSTOM2.w - kind * 10.0;
		float w = wave(kind, ph, TIME);
		if (dot(CUSTOM2.xyz, CUSTOM2.xyz) < 0.01) {
			VERTEX += CUSTOM1.xyz * (CUSTOM1.w * w);
		} else {
			float a = CUSTOM1.w * w;
			VERTEX = CUSTOM1.xyz + rot(VERTEX - CUSTOM1.xyz, CUSTOM2.xyz, a);
			NORMAL = rot(NORMAL, CUSTOM2.xyz, a);
		}
	}
	if (bob > 0.5) {
		// the halo: a breath of a bob; its gold never thinner than about two pixels (no flicker far off)
		VERTEX.y += 0.006 * sin(TIME * 1.25) + 0.002 * sin(TIME * 2.7);
		if (part > 3.5 && part < 4.5) {
			float sc = max(length(MODEL_MATRIX[0].xyz), 1e-4);
			float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
			float px = 2.0 * d / (PROJECTION_MATRIX[1][1] * max(VIEWPORT_SIZE.y, 1.0));
			VERTEX += NORMAL * max(0.0, px * 1.1 - 0.0055 * sc) / sc;
		}
	}
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// the figure's arm: its centre's z along it (F.ARM_ZS), its height F.ARM_Y
float arm_zc(float ax) {
	return ax < 0.629 ? mix(0.0, -0.0215, clamp((ax - 0.254) / 0.375, 0.0, 1.0)) : mix(-0.0215, -0.0028, clamp((ax - 0.629) / 0.35, 0.0, 1.0));
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

vec3 sparkle(vec3 p, vec3 v, float dens) {
	vec3 cell = floor(p * dens);
	float h = h3(cell);
	float s = step(0.965, h) * pow(max(dot(normalize(vec3(h3(cell + 1.0), h3(cell + 2.0), h3(cell + 3.0)) - 0.5), v), 0.0), 6.0);
	return vec3(1.0, 0.92, 0.7) * s;
}

// fairy dust: tiny specks that twinkle, each on its own beat
float dust(vec3 p, float dens, float share) {
	vec3 cell = floor(p * dens);
	float h = h3(cell);
	vec3 f = fract(p * dens) - 0.5;
	float dot_ = exp(-dot(f, f) * 22.0);
	float near = 1.0 - smoothstep(0.4, 1.0, length(fwidth(p * dens)));
	return step(1.0 - share, h) * dot_ * pow(max(sin(TIME * (1.2 + 2.4 * fract(h * 7.0)) + h * 60.0), 0.0), 8.0) * near;
}

float sd_heart(vec2 p) {
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) { return length(p - vec2(0.25, 0.75)) - 0.35355; }
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}
// a sparkly green heart: q from its middle (x across, y up), s its height
vec4 green_heart(vec2 q, float s, vec3 at, out float edge, out vec3 glow) {
	float d = sd_heart(q / s + vec2(0.0, 0.55)) * s;
	float fw = max(fwidth(d), 1e-5);
	float cov = 1.0 - smoothstep(-fw, fw, d);
	edge = 0.0;
	glow = vec3(0.0);
	if (d > 0.01) { return vec4(0.0); }
	edge = 1.0 - smoothstep(0.0018 - fw, 0.0018 + fw, abs(d + 0.0018));
	float t = clamp(q.y / s + 0.55, 0.0, 1.0);
	vec3 base = mix(vec3(0.03, 0.4, 0.17), vec3(0.32, 0.92, 0.5), smoothstep(0.0, 0.9, t));
	vec3 gc = floor(at * 500.0);
	float r = h3(gc);
	float near = 1.0 - smoothstep(0.4, 1.2, length(fwidth(at * 500.0)));
	float tw = pow(max(sin(TIME * (1.3 + 2.2 * r) + r * 40.0), 0.0), 14.0) * step(0.5, r) * near;
	vec3 c = base * (0.82 + 0.36 * h3(gc + 7.0) * near) + vec3(0.75, 1.0, 0.82) * tw;
	glow = (pow(vec3(0.6, 1.0, 0.72), vec3(2.2)) * (tw * 2.2 + 0.05) + pow(base, vec3(2.2)) * 0.18) * cov;
	return vec4(c, cov);
}

// criss-cross lacing over a panel of half width lw from y0, period per: [cord, eyelet ring, eyelet hole, edge piping]
vec4 lacing(float x, float y, float lw, float y0, float per) {
	float q = fract((y - y0) / per);
	float cx = lw * (2.0 * q - 1.0);
	float slope = sqrt(1.0 + pow(2.0 * lw / per, -2.0));
	float c1 = abs(x - cx) / slope;
	float c2 = abs(x + cx) / slope;
	float cord = max(band(c1, 0.0012), band(c2, 0.0012)) * step(abs(x), lw + 0.0005);
	vec2 e = vec2(abs(x) - lw - 0.0026, (fract((y - y0) / per + 0.5) - 0.5) * per);
	float ring = band(length(e) - 0.0018, 0.0007);
	float hole = inside(length(e) - 0.0013);
	float pipe = band(abs(x) - lw - 0.0052, 0.0008);
	return vec4(cord, ring, hole, pipe);
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.6;
	float spec = 0.4;
	float metal = 0.0;
	float rim_k = 0.15;
	float alpha_k = 1.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	int P = int(part + 0.5);
	if (P == 0) {
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = skin_col * vec3(0.55, 0.22, 0.16) * 0.45;      // (exactly the head's skin: no line at the collar)
		rough = 0.55;
		rim_k = 0.2;
		if (rp.y > 1.66 && abs(rp.x) < 0.5) {
			emit += pow(fairy_col, vec3(2.2)) * dust(rp, 380.0, 0.05) * 1.6;
		}
		// her gloves: lilac satin from the elbow to the knuckles, fingerless; a scalloped lace top, a rose ribbon
		// at the wrist, a little flower embroidered on the back of each hand
		float ax = abs(rp.x);
		if (ax > 0.64) {
			float phi = atan(rp.z - arm_zc(ax), rp.y - 1.8213);
			float top = 0.668 + 0.0045 * abs(sin(phi * 4.0));
			float cut = (rp.z > 0.04 && ax > 0.995) ? 1.03 : 1.086 + 0.0018 * sin(rp.z * 700.0);
			float gl = inside(top - ax) * inside(ax - cut);
			vec3 gcol = underlay_col * (0.84 + 0.1 * n3(rp * 400.0)) + satin_light_col * fres * fres * 0.25;
			gcol *= 0.92 + 0.08 * sin(ax * 260.0 + phi * 2.0) * smoothstep(0.75, 0.95, ax) * step(ax, 0.97);   // soft rucks
			// lace: little round holes in a band under the scalloped edge, a gold thread along it
			vec2 lf = fract(vec2(ax, phi * 0.036) / 0.0062) - 0.5;
			float hole = inside(length(lf) - 0.26) * inside(ax - top - 0.026) * inside(top + 0.004 - ax);
			gcol = mix(gcol, c, hole * 0.85);
			gcol = mix(gcol, gold_col * (0.8 + 0.4 * sky), band(ax - top - 0.0016, 0.0005));
			gcol = mix(gcol, gold_col * (0.8 + 0.4 * sky), band(ax - cut + 0.0016, 0.0005));      // (and at the knuckles)
			// the ribbon at the wrist
			float rib = band(ax - 0.968, 0.0035);
			gcol = mix(gcol, satin_col * (0.85 + 0.3 * sky), rib);
			// a five-petalled flower on the back of the hand
			vec2 fq = vec2(ax - 1.038, rp.z - 0.001);
			float fr = length(fq);
			float fa = atan(fq.y, fq.x);
			float petals = inside(fr - 0.0068 * (0.55 + 0.45 * abs(cos(2.5 * fa)))) * step(1.821 + 0.004, rp.y);
			gcol = mix(gcol, mix(petal_rose_col, petal_pale_col, fr / 0.0068), petals);
			gcol = mix(gcol, gold_col, inside(fr - 0.0016) * step(1.821 + 0.004, rp.y));
			c = mix(c, gcol, gl);
			rough = mix(rough, 0.38, gl);
			spec = mix(spec, 0.55, gl);
			back = mix(back, gcol * 0.3, gl);
			// fingertips: a touch of rose
			c = mix(c, petal_rose_col, 0.14 * smoothstep(1.11, 1.15, ax) * (1.0 - gl));
		}
	} else if (P == 1) {
		float ax = abs(rp.x);
		float front = smoothstep(-0.015, 0.025, rp.z);
		// a sweetheart neckline in front, a low straight one at the back
		float nf = 1.69 + 0.05 * sin(min(ax / 0.07, 1.0) * 1.5708) - 0.02 * smoothstep(0.08, 0.16, ax);
		float neck = mix(1.742, nf, front);
		float dn = rp.y - neck;
		if (dn > 0.0) {
			// (shaded down her cleavage as every women's skin is: cleave_ao, Dec 7)
			// (a touch deeper than the figure's own: on her warmer skin the plain shade hardly showed beside the Pegasus
			// Maiden's)
			// (her collarbones' shade counts once: it is in cleave_ao too)
			float bones = bone_ao(rp);
			float cao = cleave_ao(rp) / bones;
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cao * mix(1.0, cao, 0.6) * bones;
			// (the fill eases to her head's neutral one up her chest, so there is no step at her neck)
			back = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.45, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, ax)));
			rough = 0.55;
			rim_k = 0.2;
			// (her collarbones are the figure's own shape now: tall_figure.gd's _collarbones, no painted line)
			emit += pow(fairy_col, vec3(2.2)) * dust(rp, 380.0, 0.05) * 1.6;
		} else if (rp.y < 1.384) {
			c = leggings_col;
			rough = 0.6;
		} else {
			// moss-green velvet: deeper in the side panels, a pale sheen where it turns away
			float fz = step(0.0, rp.z);
			float seam_x = 0.055 + 0.04 * smoothstep(1.42, 1.66, rp.y);
			float panel = smoothstep(seam_x - 0.002, seam_x + 0.002, ax);
			c = mix(bodice_col, bodice_dark_col, 0.22 * panel + 0.12 * (1.0 - front));
			c *= 0.94 + 0.08 * n3(rp * 900.0);
			// embroidered vines up the side panels (tone on tone, a glint of gold in the leaves)
			float vx = 0.108 + 0.007 * sin(rp.y * 58.0);
			float stem = band(ax - vx, 0.0007) * front * step(1.47, rp.y);
			float lp = fract(rp.y / 0.034);
			float lside = mod(floor(rp.y / 0.034), 2.0) * 2.0 - 1.0;
			vec2 lq = vec2(ax - vx - lside * 0.006, (lp - 0.5) * 0.034);
			float leafm = inside(length(lq / vec2(0.0055, 0.0026)) - 1.0) * front * step(1.47, rp.y);
			c = mix(c, mix(bodice_col, bodice_light_col, 0.55), max(stem, leafm) * 0.75);
			float g = leafm * band(lq.y, 0.0005) * 0.8;
			// gold piping down the princess seams, front and back
			g = max(g, band(ax - seam_x, 0.0011) * (fz + (1.0 - fz) * 0.0));
			c += bodice_light_col * fres * fres * 0.28;
			// lacing over lilac, down the front and the back
			float lw = mix(0.009, 0.015, smoothstep(1.47, 1.68, rp.y));
			if (rp.z < 0.0) { lw = 0.008; }
			float in_panel = (1.0 - smoothstep(lw - 0.0008, lw + 0.0008, ax)) * step(0.01, abs(rp.z));
			c = mix(c, underlay_col * (0.82 + 0.18 * n3(rp * 700.0)), in_panel);
			vec4 L = lacing(rp.x, rp.y, lw, 1.466, rp.z < 0.0 ? 0.028 : 0.026) * step(0.01, abs(rp.z)) * step(rp.y, neck - 0.006);
			g = max(g, max(L.x, max(L.y, L.w)));
			c = mix(c, vec3(0.06, 0.04, 0.03), L.z * (1.0 - L.x));
			// the neckline: gold piping, a row of seed pearls, a trim of little leaves under it
			float pip = band(dn + 0.0032, 0.0016);
			g = max(g, pip);
			float xx = rp.x + (rp.z < 0.0 ? 0.37 : 0.0);
			float pc = fract(xx / 0.0075) - 0.5;
			float pearl = inside(length(vec2(pc * 0.0075, dn + 0.0075)) - 0.0018);
			float lc = fract(xx / 0.016) - 0.5;
			vec2 ll = vec2(lc * 0.016, dn + 0.0145);
			float trim = inside(length(ll / vec2(0.0055, 0.0042)) - 1.0);
			c = mix(c, mix(leaf_col, leaf_light_col, 0.35 + 0.4 * smoothstep(-0.004, 0.004, ll.y)), trim);
			g = max(g, trim * band(ll.x, 0.0004));
			c = mix(c, vec3(0.97, 0.94, 0.98) * (0.8 + 0.3 * sky), pearl);
			if (pearl > 0.5) { rough = 0.2; spec = 0.8; }
			// one sparkly green heart, over her heart
			float hedge;
			vec3 hglow;
			vec4 hc = green_heart(vec2(rp.x - 0.09, rp.y - 1.515), 0.03, rp, hedge, hglow);
			hc.a *= front;
			c = mix(c, hc.rgb, hc.a);
			g = max(g * (1.0 - hc.a), hedge * hc.a);
			emit += hglow * front;
			c = mix(c, gold_col * (0.8 + 0.35 * n3(rp * 300.0)) * (0.75 + 0.45 * sky), g);
			rough = mix(0.72, 0.3, g);
			spec = mix(0.25, 0.6, g);
			metal = g * 0.6;
			emit += sparkle(rp, v, 900.0) * g * 1.5;
			// (the fold where the bodice spans her cleavage: dark just under the line over the middle)
			c *= fold_ao(rp);
		}
	} else if (P == 2) {
		// plum leggings: a fine rib, a soft sheen
		float lx = rp.x - sign(rp.x) * 0.145;
		float rib = 0.5 + 0.5 * sin(atan(lx, rp.z + 0.01) * 26.0);
		c = leggings_col * (0.9 + 0.12 * rib);
		c += leggings_light_col * fres * fres * 0.35;
		rough = 0.55;
		spec = 0.35;
	} else if (P == 3) {
		// leather: grain, creases at the ankle, polish on the toe; the shaft laced up the front in gold
		float grain = n3(rp * 600.0) * 0.6 + n3(rp * 160.0) * 0.4;
		c = mix(leather_dark_col, leather_col, 0.62 + 0.3 * grain);
		c *= 1.0 - 0.15 * smoothstep(0.08, 0.0, abs(rp.y - 0.13)) * (0.5 + 0.5 * sin(rp.y * 300.0));
		c += vec3(0.25, 0.16, 0.1) * pow(sky, 3.0) * 0.4;
		rough = 0.42;
		spec = 0.5;
		float g = 0.0;
		if (vcol.b > 0.5) {
			float ux = UV.x > 0.5 ? UV.x - 1.0 : UV.x;
			float xm = ux * 0.36;
			float tongue = (1.0 - smoothstep(0.0095, 0.0105, abs(xm))) * smoothstep(0.19, 0.205, rp.y);
			c = mix(c, leather_dark_col * 0.9, tongue * step(rp.y, 0.548));
			// round the back: a heel counter with a scalloped top stitched in gold, a little gold leaf on it, and
			// lilac ribbon laced up the calf like her bodice's
			float ang = UV.x * 6.2832;
			float bk = 0.5 - 0.5 * cos(ang);
			float edge = 0.19 + 0.085 * bk * bk + 0.005 * abs(sin(ang * 5.0));
			float counter = inside(rp.y - edge) * step(0.17, rp.y);
			c = mix(c, mix(leather_col, leather_dark_col, 0.5), counter * 0.85);
			float cst = band(rp.y - edge + 0.0045, 0.0006) * step(0.0, sin(UV.x * 420.0)) * step(0.17, rp.y);
			c = mix(c, vec3(0.9, 0.75, 0.5), cst);
			float xb = (UV.x - 0.5) * 0.36;
			vec2 lq = vec2(xb, rp.y - 0.262);
			float lf = length(vec2(lq.x / max(0.0062 * (1.0 - clamp((lq.y + 0.011) / 0.024, 0.0, 1.0) * 0.6), 1e-4), (lq.y) / 0.012));
			float leafm = inside(lf - 1.0);
			c = mix(c, verdigris_col * 0.9, leafm);
			g = max(g, band(lf - 0.92, 0.08) * leafm + band(lq.x, 0.0006) * leafm * 0.8);
			vec4 LB = lacing(xb, rp.y, 0.0062, 0.296, 0.025) * step(0.29, rp.y) * step(rp.y, 0.53);
			c = mix(c, leather_dark_col * 0.75, (1.0 - smoothstep(0.0072, 0.0082, abs(xb))) * step(0.29, rp.y) * step(rp.y, 0.53) * 0.7);
			c = mix(c, vec3(0.05, 0.03, 0.02), LB.z * (1.0 - LB.x));
			c = mix(c, underlay_col * (0.75 + 0.35 * sky), LB.x);
			g = max(g, LB.y);
			vec4 L = lacing(xm, rp.y, 0.0085, 0.2, 0.03) * step(rp.y, 0.548) * step(0.19, rp.y);
			g = max(g, max(L.x, L.y));
			c = mix(c, vec3(0.05, 0.03, 0.02), L.z * (1.0 - L.x));
			// stitching round the top
			float st = band(rp.y - 0.545, 0.0006) * step(0.0, sin(UV.x * 360.0));
			c = mix(c, vec3(0.85, 0.7, 0.45), st);
		} else {
			// the sole and its welt
			float sole = 1.0 - smoothstep(0.013, 0.016, rp.y);
			c = mix(c, sole_col, sole);
			c = mix(c, leather_dark_col, band(rp.y - 0.018, 0.0012));
			// the heel counter carries on round the heel
			c = mix(c, mix(leather_col, leather_dark_col, 0.5), smoothstep(-0.035, -0.055, rp.z) * 0.85 * (1.0 - sole));
			c += vec3(0.2, 0.12, 0.07) * smoothstep(0.12, 0.19, rp.z) * pow(sky, 2.0) * 0.6;
		}
		c = mix(c, gold_col * (0.8 + 0.3 * sky), g);
		metal = g * 0.6;
		rough = mix(rough, 0.3, g);
	} else if (P == 4) {
		vec3 gl = mix(gold_col, gold_light_col, 0.3 * n3(rp * 90.0) + 0.25 * vcol.r);
		c = gl * (0.6 + 0.55 * sky);
		metal = 0.6;
		rough = 0.28;
		spec = 0.7;
		float a = atan(rp.z, rp.x);
		float glint = bob > 0.5 ? pow(max(0.0, sin(a - TIME * 1.4)), 8.0) : 0.0;
		emit = pow(gold_col, vec3(2.2)) * (0.08 + 0.25 * bob) + vec3(1.0, 0.85, 0.5) * glint * 0.3 + sparkle(rp * 3.0, v, 300.0) * 1.2;
	} else if (P == 5) {
		// a living vine, gilded: green bark with a thread of gold running round it
		float stripe = 0.5 + 0.5 * sin(UV.y * 60.0 + UV.x * 6.2832);
		c = mix(vine_col, leaf_light_col * 0.8, stripe * 0.45) * (0.75 + 0.35 * sky);
		c = mix(c, gold_col, smoothstep(0.86, 1.0, stripe) * 0.6);
		emit = vine_col * 0.05;
		metal = 0.2;
		rough = 0.45;
	} else if (P == 6) {
		// a leaf: lighter toward its tip, a midrib, side veins, gilded edges
		// (s and t held to the leaf here and below: see the wings' shader)
		float s = clamp(UV.x, 0.0, 1.0) * 2.0 - 1.0;
		float t = clamp(UV.y, 0.0, 1.0);
		float vein = exp(-s * s * 90.0) * smoothstep(1.0, 0.6, t);
		float side_v = pow(abs(sin((t * 7.0 - abs(s) * 2.0) * 3.1416)), 12.0) * 0.4 * (1.0 - abs(s));
		c = mix(leaf_col, leaf_light_col, t * 0.5 + abs(s) * 0.25 + 0.15 * vcol.g);
		c = mix(c, leaf_light_col * 1.1, max(vein, side_v) * 0.55);
		c = mix(c, gold_col, smoothstep(0.78, 1.0, abs(s)) * 0.45);
		if (!FRONT_FACING) { c *= 0.78; }
		emit = c * 0.04;
		back = c * 0.4;
		rough = 0.5;
		spec = 0.35;
	} else if (P == 7) {
		// gilded leaf armour: verdigris-green metal, raised veins, a gold rim; a glint sweeps across now and then
		float s = clamp(UV.x, 0.0, 1.0) * 2.0 - 1.0;
		float t = clamp(UV.y, 0.0, 1.0);
		float vein, rim, glint;
		if (vcol.b > 0.5) {
			// the bracer: rows of leaf scales pointing to the wrist
			vec2 sq = vec2(UV.x * 11.0 + 0.5 * floor(UV.y * 7.0), UV.y * 7.0);
			vec2 f = fract(sq) - vec2(0.5, 0.0);
			float sh = length(vec2(f.x * 1.6, (f.y - 0.45) * 1.1));
			vein = band(f.x, 0.035) * step(0.1, f.y);
			rim = band(sh - 0.52, 0.06) + smoothstep(0.06, 0.0, UV.y) + smoothstep(0.94, 1.0, UV.y);
			s = f.x * 2.0;
			t = f.y;
		} else {
			vein = exp(-s * s * 160.0) * (1.0 - t * 0.6);
			vein = max(vein, pow(abs(sin((t * 6.0 - abs(s) * 1.6) * 3.1416)), 10.0) * (1.0 - abs(s)) * smoothstep(0.05, 0.2, t) * 0.7);
			rim = smoothstep(0.8, 0.93, abs(s)) + smoothstep(0.94, 0.99, t);
		}
		vec3 green = mix(verdigris_col, mix(verdigris_col, leaf_light_col, 0.55), t * 0.6 + 0.3 * abs(s));
		// green enamel set in gold: the gold shows as the rim, the raised veins and a fine border inside the rim
		float enamel = (1.0 - clamp(max(vein * 1.2, rim * 1.6), 0.0, 1.0)) * (vcol.b > 0.5 ? 1.0 : smoothstep(0.88, 0.7, abs(s)));
		vec3 gold = gold_col * (0.7 + 0.6 * sky) * (0.9 + 0.2 * n3(rp * 260.0));
		c = mix(gold, green * (0.75 + 0.45 * sky) + vec3(0.05, 0.1, 0.07) * fres, enamel * 0.92);
		float gt = fract(TIME * 0.19 + vcol.g * 0.37 + rp.x * 0.5);
		glint = exp(-pow(abs((rp.y - 1.75 + rp.x * 0.3 - gt * 0.9 + 0.1 + rp.z) * 16.0), 2.0)) * smoothstep(0.3, 0.0, length(fwidth(rp)) * 100.0);
		emit = vec3(1.0, 0.93, 0.72) * glint * 0.8 + c * 0.04 + sparkle(rp * 2.0, v, 300.0) * (1.0 - enamel) * 1.2;
		metal = mix(0.65, 0.15, enamel);
		rough = mix(0.28, 0.18, enamel);
		spec = 0.7;
	} else if (P == 8) {
		// petals: deep at the root, pale at the tip; veins, a pearly sheen, the upper layers edged in gold,
		// and dewdrops on some of their tips that twinkle
		float layer = vcol.r * 2.0;
		float s = clamp(UV.x, 0.0, 1.0) * 2.0 - 1.0;
		float t = clamp(UV.y, 0.0, 1.0);
		vec3 root;
		vec3 tip;
		if (vcol.b > 0.5) {
			root = mix(petal_rose_col, petal_mid_col, 0.35);
			tip = petal_pale_col;
		} else if (layer < 0.5) {
			root = petal_deep_col;
			tip = mix(petal_mid_col, petal_pale_col, 0.45);
		} else if (layer < 1.5) {
			root = mix(petal_mid_col, petal_rose_col, 0.35 * step(0.55, vcol.g));
			tip = petal_pale_col;
		} else {
			root = petal_rose_col;
			tip = mix(petal_pale_col, petal_rose_col, 0.15);
		}
		c = mix(root, tip, smoothstep(0.05, 0.98, t));
		float mid = exp(-s * s * 110.0) * (1.0 - t * 0.5);
		float sv = pow(abs(sin((t * 6.5 - abs(s) * 2.2) * 3.1416)), 14.0) * (1.0 - abs(s)) * 0.5;
		c = mix(c, c * 1.1 + 0.03, (mid + sv) * 0.4);
		c *= 0.95 + 0.05 * sin(s * 15.0 + t * 3.0);
		c += vec3(0.12, 0.08, 0.16) * fres * fres;
		float gedge = 0.0;
		if (layer > 0.5 || vcol.b > 0.5) {
			gedge = smoothstep(0.9, 0.975, abs(s)) * step(0.06, t);
			c = mix(c, gold_col * (0.8 + 0.4 * sky), gedge * 0.85);
		}
		// a dewdrop near the tip of some petals
		if (vcol.g > 0.35 && vcol.b < 0.5 && layer > 0.5) {
			vec2 dq = vec2(m2.x, m2.y - m2.y / max(t, 1e-3) * 0.86);
			float dd = length(dq) - 0.0075;
			float drop = inside(dd);
			if (drop > 0.0) {
				vec2 hq = dq - vec2(-0.0025, 0.0025);
				float hl = inside(length(hq) - 0.0022);
				float tw = pow(max(sin(TIME * (1.1 + 1.7 * vcol.g) + vcol.g * 40.0), 0.0), 12.0);
				c = mix(c, mix(c * 0.85, vec3(0.92, 0.96, 1.0), 0.35) + vec3(1.0) * hl * 0.6, drop);
				emit += vec3(1.0, 0.97, 0.92) * drop * (hl * 0.5 + tw * 1.4 * (0.4 + hl));
				rough = mix(rough, 0.08, drop);
				spec = mix(spec, 0.9, drop);
			}
		}
		if (!FRONT_FACING) {
			// the inside of the flower: a soft blush, faintly lit from within (a lantern, not a shadow)
			c = mix(c * 0.85, vec3(1.0, 0.84, 0.94), 0.22);
			emit += pow(max(c, vec3(0.0)), vec3(2.2)) * 0.06;
		}
		back = c * 0.4;
		metal = gedge * 0.5;
		rough = mix(0.42, 0.3, gedge);
		spec = 0.45;
	} else if (P == 9) {
		float s = clamp(UV.x, 0.0, 1.0) * 2.0 - 1.0;
		vec3 base = mix(vec3(0.74, 0.58, 1.0), vec3(1.0, 0.6, 0.8), vcol.r);
		vec3 tipc = mix(vec3(0.99, 0.95, 1.0), vec3(1.0, 0.92, 0.95), vcol.r);
		c = mix(base, tipc, smoothstep(0.0, 0.75, UV.y));
		c *= 0.93 + 0.07 * sin(s * 18.0);
		c = mix(c, vec3(0.62, 0.42, 0.85), exp(-s * s * 60.0) * (1.0 - clamp(UV.y, 0.0, 1.0)) * 0.45);
		emit = pow(max(c, vec3(0.0)), vec3(2.2)) * 0.08;
		back = c * 0.4;
		rough = 0.55;
		spec = 0.3;
	} else if (P == 10) {
		c = heart_glow_col;
		float pulse = 0.8 + 0.2 * sin(TIME * 2.0 + rp.x * 40.0 + rp.y * 17.0);
		emit = pow(heart_glow_col, vec3(2.2)) * 0.9 * pulse;
		rough = 0.6;
	} else if (P == 11) {
		// rose satin: soft folds, a sheen across them; the band edged in gold
		float fold = 0.5 + 0.5 * sin((vcol.b > 0.5 ? UV.x * 138.23 : UV.y * 30.0) + n3(rp * 60.0) * 3.0);
		c = mix(satin_col * 0.82, satin_col, fold);
		float sh = pow(clamp(dot(normalize(NORMAL + VIEW), VIEW), 0.0, 1.0), 3.0);
		c += (satin_light_col - satin_col) * sh * fold * 0.8;
		c += satin_light_col * fres * fres * 0.2;
		float g = 0.0;
		if (vcol.b > 0.5) { g = band(rp.y - 1.387, 0.0011) + band(rp.y - 1.457, 0.0011); }
		if (vcol.g > 0.5) { g = band(rp.y - 1.9223, 0.0007) + band(rp.y - 1.9337, 0.0007); }   // the choker (CHOKER_Y0 / Y1)
		c = mix(c, gold_col * (0.8 + 0.4 * sky), clamp(g, 0.0, 1.0));
		metal = g * 0.6;
		rough = 0.32;
		spec = 0.6;
	} else if (P == 12) {
		// a bellflower: lilac outside, glowing from within toward its mouth
		c = mix(bell_col * 0.8, mix(bell_col, vec3(1.0), 0.5), min(UV.y * UV.y, 1.0));
		float pulse = 0.72 + 0.28 * sin(TIME * 1.6 + rp.x * 20.0);
		emit = pow(glow_col, vec3(2.2)) * smoothstep(0.45, 1.0, UV.y) * (FRONT_FACING ? 0.25 : 0.9) * pulse;
		back = c * 0.5;
		rough = 0.5;
	} else if (P == 14) {
		// chiffon: lilac and rose gauze, sheer looking straight through it and denser where it turns away, soft
		// folds, a glitter of fairy dust caught in it; a rose satin band edged in gold where it gathers at the elbow
		float ax = abs(rp.x);
		float phi = atan(rp.z - arm_zc(ax), rp.y - 1.8213);
		c = mix(underlay_col, satin_light_col, 0.45 + 0.25 * sin(phi * 6.0 + ax * 30.0));
		c *= 0.9 + 0.1 * sin(phi * 6.0);
		c += satin_light_col * fres * fres * 0.15;
		alpha_k = mix(0.3, 0.78, pow(fres, 1.6));
		emit += pow(fairy_col, vec3(2.2)) * dust(rp, 420.0, 0.07) * 2.0;
		float bandm = smoothstep(0.5955, 0.5985, ax);
		c = mix(c, satin_col * (0.85 + 0.25 * sky), bandm);
		float g = band(ax - 0.5972, 0.0006);
		c = mix(c, gold_col * (0.8 + 0.4 * sky), g);
		alpha_k = max(alpha_k, max(bandm, g));
		back = c * 0.5;
		rough = 0.5;
		spec = 0.35;
	} else {
		// an emerald heart: deep green, cut in facets that catch the light, sparkling now and then
		vec3 q = rp * 900.0;
		float facet = h3(floor(vec3(atan(NORMAL.y, NORMAL.x) * 2.5, NORMAL.z * 3.0, 0.0)));
		c = mix(vec3(0.02, 0.32, 0.14), vec3(0.3, 0.95, 0.55), 0.3 + 0.5 * facet * fres + 0.4 * sky * facet);
		float tw = pow(max(sin(TIME * 1.7 + facet * 20.0), 0.0), 10.0);
		emit = pow(vec3(0.45, 1.0, 0.62), vec3(2.2)) * (0.12 + tw * 1.6 * facet);
		rough = 0.08;
		spec = 0.9;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emit;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim_k;
	RIM_TINT = 0.5;
#ifdef SHEER
	ALPHA = alpha_k;
#endif
}
"""
