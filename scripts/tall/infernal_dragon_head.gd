# The Infernal Dragon's head (the Rising Phoenix / Infernal Dragon pair's demon, Dec 8: Ted's "Some kind of
# Dragon/Phoenix combo?"), his crown, and the one shader every part of him is painted with. An ORIGINAL design (the SDXL
# pictures in tools/previews/concepts/beasts/dragon_demon_* were mood only): a dragon-man from the pit, menacing but a
# game character, a cheeky glint in him, not gore.
#   - a dragon's head held up and forward on a long, serpentine, scaled neck (Dec 13: belly plates down its front, small
#     spines down its back; neck_mesh(), HEAD_OFF): a domed, armoured skull, a long snout with a ridge down its bridge and
#     flared nostrils that glow and breathe embers, heavy brow ridges slanting down over molten eyes (slit pupils, a
#     slow blink), a row of ivory teeth hanging over the lower jaw with two long fangs, spikes swept back off the cheeks;
#   - the muzzle (rebuilt Dec 10, Ted's T9: "a little too flat, especially the lower jaw... more like a crocodile's"):
#     a deep, arched nasal bridge to two nostril bosses at a blunt, rounded tip, a thick upper lip; under it a heavy
#     lower jaw, deepest under the eye, one convex curve forward into a deep rounded chin;
#   - the lower jaw is its own rigid piece on a hinge (scripts/mouth_rig.gd drops it now and then standing about): open,
#     it shows a dark red mouth and a throat glowing like a furnace (brighter the wider it opens);
#   - his crown (horns_dragon): two great ridged horns swept back over his skull, a smaller pair below them, and a frill
#     of webbed spines either side of the back of his head, its membrane veined with fire.
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left), skinned by the Bag. One shader (SHADER)
# paints everything from the rest position (CUSTOM0.xyz), part id (CUSTOM0.w), the rest normal (CUSTOM1.xyz, finish()),
# COLOR and the UVs: scales from an integer-hash cell lattice (never the sin hash), the ventral plates and the molten
# seams between them, ember cracks, horn and claw, eye, teeth, mouth. Colours are written as seen and turned linear once.
#   - his colours follow the Wardrobe's skin colour (Dec 13, Ted: "add skin-color options to the Infernal Dragon"):
#     palette_for(); his own (PALETTE "skin", the hide) and "" leave him as drawn. The moving skins too (Dec 16: rainbow,
#     ember; skin_cycle.gd): his shaders work the same colours out from the moment's colour (TONES_GLSL, live()).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")
const SkinCycle = preload("res://scripts/skin_cycle.gd")

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"hide": "#94201e", "hide_dark": "#22090b", "hide_rim": "#d8452a",
	"belly": "#7a3a1c", "belly_dark": "#2a0d08",
	"ember": "#ff4a0c", "ember_hot": "#ffc548",
	"horn": "#1d1416", "horn_tip": "#8a7462",
	"claw": "#100b0c",
	"eye": "#ff8a10", "eye_hot": "#fff1a8",
	"tooth": "#eadfc4", "mouth": "#3e070a", "gum": "#7a1a1e",
	"frill": "#7a1216",
	# (Dec 13, Ted: "add skin-color options to the Infernal Dragon"): his own colour on the Wardrobe's Skin tab, the hide
	"skin": "#94201e",
}
# The colours a Wardrobe skin colour recolours (palette_for); the rest (horns, claws, embers, eyes, teeth, mouth) stay.
const SKIN_KEYS := ["hide", "hide_dark", "hide_rim", "belly", "belly_dark", "frill"]

# The head lifted and brought forward on his long neck (Dec 13: "it currently has no neck"). The head's meshes are built
# where they always were and moved by this (their rest position in CUSTOM0, which the shader paints from, stays as
# built: the scales, eyes, nostrils and mouth are painted exactly as before).
const HEAD_OFF := Vector3(0.0, 0.12, 0.1)

# Part ids (CUSTOM0.w)
const P_HIDE := 0.0        # scaled hide (body, limbs, neck, tail); the front of the torso and neck: the ventral plates
const P_HEAD := 1.0        # the head's hide (finer scales); COLOR.r how much of it is mouth (palate, tongue, throat)
const P_PLATE := 2.0       # armour scale plates (UV2.x along from its root, UV2.y across -1..1); COLOR.a 0.3 the fauld
const P_SPIKE := 3.0       # spikes, horns, claws (UV2.x along to the tip); COLOR.a 1 a claw, 0.6 a horn, 0.3 a spike
const P_EYE := 4.0         # UV: the eye's own coordinates (-1..1 along, -1..1 up)
const P_TOOTH := 5.0       # UV2.x along to the tip
const P_FLAME := 6.0       # the tail's ember blade (UV2.x along, UV2.y across)
const P_FRILL := 7.0       # the frill's membrane (COLOR.r 0 at a spine .. 1 between; UV2.x out from the root)

# ---------------- the head's shape (model space, at rest) ----------------
const Z_BACK := -0.13          # the back of his skull
const Z_TIP := 0.32            # the tip of his snout
const HINGE := Vector3(0.0, 2.042, -0.065)    # the jaw's hinge: the back corner of the mouth, under and behind the eye
const JAW_OPEN := 0.28         # radians, its widest
# the top of the head (y) along z
# (Dec 10, Ted's T9: "a little too flat, especially the lower jaw... more like a crocodile's mouth": the muzzle in front
# of the eyes rebuilt as a dragon's: a short stop under the brows, then a deep, arched nasal bridge that stays high to
# the nostril bosses, a blunt rounded tip; the lower jaw below is a heavy one of its own)
const TOP := [[-0.13, 2.105], [-0.1, 2.145], [-0.06, 2.166], [-0.01, 2.17], [0.04, 2.16], [0.09, 2.136], [0.13, 2.113],
		[0.17, 2.104], [0.21, 2.098], [0.25, 2.093], [0.28, 2.089], [0.305, 2.08], [0.32, 2.066]]
# the bottom of the upper head (y) behind the snout (in front of it the palate, just under the mouth line)
const BOT := [[-0.13, 2.08], [-0.1, 2.02], [-0.06, 1.988], [-0.01, 1.985], [0.03, 2.0], [0.07, 2.024], [0.11, 2.032]]
# its half width along z
const WID := [[-0.13, 0.042], [-0.1, 0.064], [-0.06, 0.079], [-0.01, 0.085], [0.03, 0.084], [0.08, 0.074], [0.13, 0.062],
		[0.18, 0.055], [0.23, 0.053], [0.27, 0.054], [0.3, 0.05], [0.32, 0.04]]
# the lower jaw: its bottom (y) along z (smooth through the points): a heavy mandible, deepest under the eye where the
# jaw muscles pull, its underside one long convex curve forward into a deep, rounded chin (a dragon's, not a
# crocodile's flat strap); its back rising to the hinge
const JAW_BOT := [[-0.09, 2.03], [-0.065, 1.992], [-0.03, 1.968], [0.02, 1.954], [0.08, 1.95], [0.14, 1.953], [0.2, 1.96],
		[0.245, 1.968], [0.28, 1.979], [0.302, 1.993], [0.317, 2.014]]
const JAW_Z0 := -0.09
const JAW_Z1 := 0.317
# the eye (his left; the right mirrors it): where on the head, and its half sizes (along, up, out)
const EYE_Z := 0.09
const EYE_A := 0.5             # the angle round the head's section (0 his left side, PI/2 the top)
const EYE_R := Vector3(0.023, 0.0105, 0.008)
const EYE_TILT := -0.32        # its long axis turned (the front end lower: a scowl)

static var _cache := {}
static var _tabs := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial, with_mouth: bool) -> void:
	K.put(sk, "Dragon_Head", head_mesh(), mat)
	K.put(sk, "Dragon_Neck", neck_mesh(), mat)
	var jaw := K.hang(sk, "head", "DragonJaw", jaw_mesh(), mat).get_child(0) as MeshInstance3D
	K.hang(sk, "head", "DragonMouthWeb", web_mesh(), mat)
	if with_mouth:
		MouthRig.hinge_jaw(sk, jaw, HINGE + HEAD_OFF, JAW_OPEN)


# A head mesh moved by HEAD_OFF (its vertices only: CUSTOM0, the rest position the shader paints from, stays).
static func _moved(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] += HEAD_OFF
	arr[Mesh.ARRAY_VERTEX] = v
	var out := ArrayMesh.new()
	# (every head mesh comes through finish(): CUSTOM0 and CUSTOM1 as floats)
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# The skin at each corner of the mouth: a fan about the hinge from the upper jaw's line down to where the lower jaw's
# top edge is at its widest open, just inside the jaw's walls (hidden in the jaw while it is shut; as it drops, the
# part above the jaw shows: no gap from any side). Its free edge sags in toward the hinge (the corner of a mouth).
# Two-faced: hide outside, mouth inside. On the head bone (rigid), like the jaw.
static func web_mesh() -> ArrayMesh:
	if _cache.has("web"):
		return _cache["web"]
	var b := K.Bag.new()
	b.use(["head"])
	var ph0 := -0.035
	var ph1 := atan2(HINGE.y - (mouth_y(0.1) - 0.0125), 0.1 - HINGE.z) + JAW_OPEN + 0.03
	var reach := 0.172
	var nr := 8
	var na := 8
	for s: float in [-1.0, 1.0]:
		for face in 2:
			var rows := []
			for i in nr + 1:
				var row := []
				var f := float(i) / nr
				for j in na + 1:
					var u := float(j) / na
					var ph := lerpf(ph0, ph1, u)
					var r := lerpf(0.02, reach * (1.0 - 0.3 * sin(PI * u)), f)
					var y := HINGE.y - sin(ph) * r
					var z := HINGE.z + cos(ph) * r
					row.append(Vector3(s * _wid(z) * 0.7, y, z))
				rows.append(row)
			b.paint(Color(0.0 if face == 0 else 0.6, 0, 0, 1), P_HEAD)
			b.group()
			var out := Vector3(s, 0, 0) if face == 0 else Vector3(-s, 0, 0)
			b.grid(rows, func(_p: Vector3) -> Vector3: return out)
	_cache["web"] = _moved(finish(b.commit_rigid()))
	return _cache["web"]


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for i in 25:
		var z := lerpf(Z_BACK + 0.02, 0.12, float(i) / 24.0)
		for j in 13:
			var a := PI * float(j) / 12.0
			out.append(to_bone * (head_point(z, a) + HEAD_OFF))
	_cache["hull"] = out
	return out


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func _c(table: Array, x: float) -> float:
	return K.curve(table, x)


# The same table read smoothly (Catmull-Rom through its points: no creases where the profile turns).
static func _cs(table: Array, x: float) -> float:
	var n := table.size()
	if x <= float(table[0][0]):
		return table[0][1]
	if x >= float(table[n - 1][0]):
		return table[n - 1][1]
	var i := 0
	while x > float(table[i + 1][0]):
		i += 1
	var x0: float = table[i][0]
	var x1: float = table[i + 1][0]
	var t := (x - x0) / (x1 - x0)
	var p0: float = table[maxi(i - 1, 0)][1]
	var p1: float = table[i][1]
	var p2: float = table[i + 1][1]
	var p3: float = table[mini(i + 2, n - 1)][1]
	# (tangents scaled to the knots' own spacing, so uneven steps don't overshoot)
	var xa: float = table[maxi(i - 1, 0)][0]
	var xb: float = table[mini(i + 2, n - 1)][0]
	var m1 := (p2 - p0) / maxf(x1 - xa, 1e-6) * (x1 - x0)
	var m2 := (p3 - p1) / maxf(xb - x0, 1e-6) * (x1 - x0)
	var t2 := t * t
	var t3 := t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * p1 + (t3 - 2.0 * t2 + t) * m1 + (-2.0 * t3 + 3.0 * t2) * p2 + (t3 - t2) * m2


# The muzzle's tables read smoothly in front of the eyes (behind them exactly as before).
static func _top(z: float) -> float:
	return lerpf(_c(TOP, z), _cs(TOP, z), smoothstep(0.1, 0.14, z))


static func _wid(z: float) -> float:
	return lerpf(_c(WID, z), _cs(WID, z), smoothstep(0.1, 0.14, z))


# A mesh with its rest normals in CUSTOM1 (the shader reads which way a surface faced at rest: the belly plates, the
# palate, the tops of things).
static func finish(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c1 := PackedFloat32Array()
	c1.resize(nrm.size() * 4)
	for i in nrm.size():
		c1[i * 4] = nrm[i].x
		c1[i * 4 + 1] = nrm[i].y
		c1[i * 4 + 2] = nrm[i].z
		c1[i * 4 + 3] = 1.0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# Rings (closed loops, all the same length) joined into a tube with ONE winding for all of it (a vote of its quads
# against the outward direction from each ring's middle), each end closed with a fan. Vertex colours from col(i, j).
static func loft(b, rings: Array, col: Callable, caps := true) -> void:
	var n: int = rings[0].size()
	var base: int = b.v.size()
	var cen := []
	for r in rings:
		var c := Vector3.ZERO
		for p in r:
			c += p / n
		cen.append(c)
	for i in rings.size():
		for j in n:
			b.paint(col.call(i, j), b.cur_part)
			b.add(rings[i][j], Vector2(float(j) / n, float(i) / maxf(rings.size() - 1, 1)), Vector2(float(i) / maxf(rings.size() - 1, 1), float(j) / n))
	var vote := 0.0
	for i in rings.size() - 1:
		var mid: Vector3 = (cen[i] + cen[i + 1]) * 0.5
		for j in n:
			var a: int = base + i * n + j
			var bb: int = base + i * n + (j + 1) % n
			var c: int = base + (i + 1) * n + (j + 1) % n
			var o: Vector3 = (b.v[a] + b.v[c]) * 0.5 - mid
			vote += signf((b.v[bb] - b.v[a]).cross(b.v[c] - b.v[a]).dot(o))
	for i in rings.size() - 1:
		for j in n:
			var a: int = base + i * n + j
			var bb: int = base + i * n + (j + 1) % n
			var c: int = base + (i + 1) * n + (j + 1) % n
			var d: int = base + (i + 1) * n + j
			if vote > 0.0:
				b.idx.append_array([a, c, bb, a, d, c])
			else:
				b.idx.append_array([a, bb, c, a, c, d])
	if caps:
		for e in [0, rings.size() - 1]:
			b.paint(col.call(e, 0), b.cur_part)
			var m: int = b.add(cen[e], Vector2(0.5, 0.5), Vector2(float(e) / maxf(rings.size() - 1, 1), 0.0))
			var out: Vector3 = (cen[e] as Vector3) - (cen[1 if e == 0 else rings.size() - 2] as Vector3)
			for j in n:
				b.tri(m, base + e * n + j, base + e * n + (j + 1) % n, out)


# n + 1 values from lo to hi, spaced 1 / dens(value) apart (closer where dens is bigger).
static func spread(n: int, lo: float, hi: float, dens: Callable) -> Array:
	var steps := 600
	var cum := [0.0]
	for k in steps:
		cum.append(float(cum[k]) + float(dens.call(lerpf(lo, hi, (k + 0.5) / steps))))
	var total: float = cum[steps]
	var out := []
	var kk := 0
	for i in n + 1:
		var want := total * i / n
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		var f := clampf((want - float(cum[kk])) / maxf(float(cum[kk + 1]) - float(cum[kk]), 1e-9), 0.0, 1.0)
		out.append(lerpf(lo, hi, (kk + f) / steps))
	return out


# A curved cone (a spike, horn or claw): from `root` along `dir` for `len`, bending toward `bend` as it goes, radius
# r at the root to a point. UV2.x along it (the shader darkens and polishes the tip).
static func spike(b, root: Vector3, dir: Vector3, len: float, r: float, bend := Vector3.ZERO, sides := 7, segs := 6, flat := 1.0) -> void:
	var pts := []
	var d := dir.normalized()
	for i in segs + 1:
		var t := float(i) / segs
		pts.append(root + d * len * t + bend * len * t * t)
	var fr := K.frames(pts, Vector3.UP if absf(d.y) < 0.9 else Vector3.FORWARD)
	var rings := []
	for i in pts.size():
		var t := float(i) / segs
		var rr := r * pow(1.0 - t, 1.1) + 0.0006
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((pts[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * rr * flat + (fr[i][1] as Vector3) * sin(a) * rr)
		rings.append(ring)
	b.group()
	var base: int = b.v.size()
	b.tube(rings, true)
	for k in range(base, b.v.size()):
		b.uv2[k] = Vector2(b.uv2[k].x, 0.0)


# ---------------- the head ----------------

# The mouth line (y) at z: the lips' meeting, curling up at the back into a smirk.
static func mouth_y(z: float) -> float:
	return 2.045 + 0.016 * smoothstep(0.09, -0.01, z)


# How round the ends are: the ring at z shrinks toward its middle near the back of the skull and the snout's tip.
static func _end_k(z: float) -> float:
	var tb := clampf((z - Z_BACK) / 0.05, 0.0, 1.0)
	var tf := clampf((Z_TIP - z) / 0.032, 0.0, 1.0)
	return sqrt(maxf(1.0 - (1.0 - tb) * (1.0 - tb), 0.0)) * sqrt(maxf(1.0 - (1.0 - tf) * (1.0 - tf), 0.0))


# A point on the upper head at z, angle a round its section (0 his left, PI/2 the top, -PI/2 the palate underneath).
static func head_point(z: float, a: float) -> Vector3:
	var ym := mouth_y(z)
	var top := _top(z)
	var snout := smoothstep(0.04, 0.11, z)
	var bot := lerpf(_c(BOT, clampf(z, Z_BACK, 0.11)), ym - 0.012, snout)
	var w := _wid(z)
	var c := cos(a)
	var s := sin(a)
	# (the muzzle's section a rounded arch, not a box: its sides fall steeply to the lips, its top a full curve)
	var muz := smoothstep(0.12, 0.18, z)
	var et := lerpf(2.9, 2.35, muz)
	var eb := lerpf(2.2, 6.0, snout)
	var e := et if s > 0.0 else eb
	var x := signf(c) * pow(absf(c), 2.0 / e) * w
	# (the bridge narrower than the lips: an arch, not a box)
	x *= 1.0 - 0.14 * pow(maxf(s, 0.0), 1.5) * muz
	var y := ym + (top - ym) * pow(absf(s), 2.0 / et) if s > 0.0 else ym - (ym - bot) * pow(absf(s), 2.0 / eb)
	# the jaw muscles: the lower sides fuller just in front of the hinge
	x *= 1.0 + 0.045 * g(z - 0.0, 0.05) * smoothstep(0.4, -0.5, s)
	var ax := absf(x)
	var up := smoothstep(0.0, 0.5, s)
	# the brow ridges: a heavy ridge over each eye, slanting down toward the snout (a scowl)
	var bq := _seg_d(Vector2(ax, z), Vector2(0.038, 0.125), Vector2(0.08, 0.05))
	var brow := 0.02 * g(bq.x, 0.011) * smoothstep(-0.1, 0.3, bq.y) * smoothstep(1.15, 0.85, bq.y)
	y += brow * up * 0.9
	x += signf(x) * brow * 0.55 * smoothstep(0.0, 0.6, c * signf(c)) * smoothstep(-0.2, 0.5, s)
	# a hollow under the brow for the eye
	y -= 0.006 * g2(ax - 0.064, z - EYE_Z, 0.022, 0.03) * smoothstep(0.1, 0.4, s) * smoothstep(0.95, 0.6, s)
	# the ridge down the bridge of the snout, a low crest over the skull
	y += 0.0055 * g(x, 0.011) * smoothstep(0.1, 0.14, z) * smoothstep(0.3, 0.26, z) * up
	y += 0.007 * g(x, 0.022) * smoothstep(0.08, 0.0, z) * smoothstep(-0.12, -0.06, z) * up
	# the nostril bosses: two rounded knobs of bone on top at the tip, a shallow saddle between them, flaring the snout's
	# sides out under them
	y += 0.015 * g2(ax - 0.026, z - 0.288, 0.013, 0.016) * up
	y -= 0.003 * g2(x, z - 0.29, 0.008, 0.02) * up
	x += signf(x) * 0.007 * g2(ax - 0.042, z - 0.284, 0.02, 0.02) * smoothstep(-0.3, 0.3, s)
	# the upper lip: a thick rim of scale along the mouth's edge, overhanging the lower jaw a little
	x += signf(x) * 0.0035 * g(s + 0.12, 0.2) * snout * smoothstep(0.32, 0.27, z)
	# the cheeks of the muzzle: full under the eye, toward the jaw muscles
	x += signf(x) * 0.004 * g2(z - 0.13, s + 0.1, 0.05, 0.35) * snout
	# the ends rounded off
	var k := _end_k(z)
	var cy := (top + bot) * 0.5
	return Vector3(x * k, cy + (y - cy) * k, z)


# Distance from p to the segment a-b, and how far along it (0..1, unclamped).
static func _seg_d(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var ab := b - a
	var t := (p - a).dot(ab) / ab.length_squared()
	return Vector2(p.distance_to(a + ab * clampf(t, 0.0, 1.0)), t)


# How much of the head's surface there is mouth (the palate under the snout, the throat behind it): COLOR.r.
static func _mouthness(z: float, a: float) -> float:
	var s := sin(a)
	var c := absf(cos(a))
	var palate := smoothstep(-0.55, -0.85, s) * smoothstep(0.05, 0.1, z) * smoothstep(0.98, 0.85, c)
	var throat := smoothstep(-0.6, -0.9, s) * smoothstep(-0.07, -0.02, z) * (1.0 - smoothstep(0.05, 0.1, z))
	return clampf(palate + throat, 0.0, 1.0)


static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 1), P_HEAD)
	var zs := spread(70, Z_BACK, Z_TIP, func(z: float) -> float:
		return 1.0 + 1.4 * g(z - EYE_Z, 0.05) + 1.6 * g(z - Z_TIP, 0.03) + 1.2 * g(z - Z_BACK, 0.03) + 0.6 * g(z - 0.29, 0.02))
	var na := 60
	var ang := []
	for j in na:
		# (denser round the lips' edge and the brow)
		var u := float(j) / na
		ang.append(TAU * u - PI * 0.5)
	var rings := []
	for z: float in zs:
		var ring := []
		for j in na:
			ring.append(head_point(z, ang[j]))
		rings.append(ring)
	b.group()
	loft(b, rings, func(i: int, j: int) -> Color: return Color(_mouthness(zs[i], ang[j]), 0, 0, 1))
	# the eyes, the cheek spikes, the teeth (no nubs on the snout: from three-quarters they read as dark marks)
	for s: float in [-1.0, 1.0]:
		_eye(b, s)
		b.paint(Color(0, 0, 0, 0.3), P_SPIKE)
		for k in 3:
			var z := lerpf(-0.01, -0.085, k / 2.0)
			var root := head_point(z, (0.05 - 0.22 * k) if s > 0.0 else (PI - 0.05 + 0.22 * k))
			root.x -= s * 0.006
			var dir := Vector3(0.55 * s, 0.12 + 0.12 * k, -1.0)
			spike(b, root, dir, 0.055 - 0.008 * k, 0.012 - 0.0015 * k, Vector3(0.1 * s, 0.25, 0.0), 6, 5)
	_upper_teeth(b)
	_cache["head"] = _moved(finish(b.commit()))
	return _cache["head"]


# An almond eye on the side of his head under the brow: an ellipsoid with its own coordinates in UV (the shader draws
# the molten iris, the slit pupil and the blink from them).
static func eye_frame(s: float) -> Array:
	var a := EYE_A if s > 0.0 else PI - EYE_A
	var p := head_point(EYE_Z, a)
	var n := (head_point(EYE_Z, a + 0.01) - head_point(EYE_Z, a - 0.01)).cross(head_point(EYE_Z + 0.004, a) - head_point(EYE_Z - 0.004, a)).normalized()
	if n.x * s < 0.0:
		n = -n
	var fwd := (Vector3(0, 0, 1) - n * n.z).normalized()
	var upv := n.cross(fwd).normalized()
	if upv.y < 0.0:
		upv = -upv
	var tilt := Basis(n, EYE_TILT * s)
	fwd = tilt * fwd
	upv = tilt * upv
	return [p - n * 0.003, fwd, upv, n]


static func _eye(b, s: float) -> void:
	var f := eye_frame(s)
	var c: Vector3 = f[0]
	var lat := 10
	var lon := 18
	var rows := []
	var uvs := []
	for i in lat + 1:
		var th := PI * float(i) / lat
		var row := []
		var urow := []
		for j in lon:
			var ph := TAU * float(j) / lon
			var d := Vector3(sin(th) * cos(ph), sin(th) * sin(ph), -cos(th))     # x along, y up, z out
			# (pointed at both ends: an almond)
			var along := d.x * EYE_R.x
			var pinch := 1.0 - 0.45 * pow(absf(d.x), 3.0)
			var p := c + (f[1] as Vector3) * along + (f[2] as Vector3) * d.y * EYE_R.y * pinch + (f[3] as Vector3) * d.z * EYE_R.z * pinch
			# (bent round the head as it curves away, so its pointed ends stay under the skin from any side)
			p -= (f[3] as Vector3) * 0.0075 * d.x * d.x
			row.append(p)
			urow.append(Vector2(d.x * s, d.y))
		rows.append(row)
		uvs.append(urow)
	b.paint(Color(0, 0, 0, 1), P_EYE)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true, uvs)


# Ivory teeth hanging from the upper jaw's edge along each side, outside the lower jaw (a dragon's overbite), a long fang
# toward the front either side and two small ones at the tip.
static func _upper_teeth(b) -> void:
	b.paint(Color(0, 0, 0, 1), P_TOOTH)
	for s: float in [-1.0, 1.0]:
		var n := 12
		for k in n:
			var z := lerpf(0.05, 0.292, float(k) / (n - 1))
			var w := _wid(z)
			var fang := g(z - 0.232, 0.013)
			var len := lerpf(0.011, 0.016, float(k) / (n - 1)) + 0.02 * fang
			var x := (w * 0.86) * s
			var root := Vector3(x, mouth_y(z) - 0.006, z)
			var r := 0.0042 + 0.0022 * fang
			spike(b, root, Vector3(0.12 * s, -1.0, 0.05), len, r, Vector3(0, 0, -0.25), 6, 4)
	for s: float in [-1.0, 1.0]:
		spike(b, Vector3(0.016 * s, mouth_y(0.31) - 0.004, 0.305), Vector3(0.0, -1.0, 0.25), 0.011, 0.0035, Vector3.ZERO, 6, 3)


# ---------------- the lower jaw (rigid on the head bone; hinged by MouthRig) ----------------

static func jaw_point(z: float, a: float) -> Vector3:
	var ym := mouth_y(z) - 0.0125
	var bot := _cs(JAW_BOT, z)
	var w := _wid(z) * lerpf(0.86, 0.8, smoothstep(0.0, 0.1, z))
	var c := cos(a)
	var s := sin(a)
	var x := 0.0
	var y := 0.0
	if s > 0.0:
		x = signf(c) * pow(absf(c), 0.4) * w
		y = ym + 0.006 * pow(absf(s), 0.4)
	else:
		# below the lips: the jaw's walls drop steeply (under the upper teeth), swell out a little lower down where the
		# jaw muscles and the bone are thickest, and turn under in a broad, full U (not a flat strap)
		var e := 2.6
		x = signf(c) * pow(absf(c), 2.0 / e) * w * (1.0 + 0.075 * smoothstep(0.15, 0.6, -s))
		y = ym - (ym - bot) * pow(absf(s), 2.0 / e)
	# the floor of the mouth sunk between the tooth rows, a tongue lying along it
	var xn := absf(x) / maxf(w, 0.001)
	var inner := smoothstep(0.2, 0.6, s) * smoothstep(0.02, 0.06, z) * smoothstep(0.3, 0.26, z)
	y -= inner * (0.013 * (1.0 - smoothstep(0.5, 0.78, xn)) - 0.008 * g(x, 0.016) * smoothstep(0.26, 0.2, z))
	# the chin: a broad, rounded boss under the front (the two halves of the jaw fused), and a ridge along each side of
	# the jaw's lower edge running back to the angle of the jaw
	var under := smoothstep(-0.2, -0.7, s)
	y -= 0.007 * g(z - 0.255, 0.04) * under * g(x, 0.026)
	x += signf(x) * 0.004 * g(s + 0.55, 0.25) * smoothstep(0.0, 0.1, z) * smoothstep(0.3, 0.22, z)
	# the jaw muscle bulging over the back of the jaw, below and in front of the hinge
	x += signf(x) * 0.006 * g2(z + 0.03, s + 0.25, 0.045, 0.45)
	# the ends rounded: the back into the hinge, the front a round chin curling up into the lip
	var tb := clampf((z - JAW_Z0) / 0.03, 0.0, 1.0)
	var tf := clampf((JAW_Z1 - z) / 0.042, 0.0, 1.0)
	var kb := sqrt(maxf(1.0 - (1.0 - tb) * (1.0 - tb), 0.0))
	var kf := sqrt(maxf(1.0 - (1.0 - tf) * (1.0 - tf), 0.0))
	var k := kb * kf
	var cy := lerpf((ym + bot) * 0.5, ym - 0.008, 1.0 - kf)
	return Vector3(x * k, cy + (y - cy) * k, z)


static func jaw_mesh() -> ArrayMesh:
	if _cache.has("jaw"):
		return _cache["jaw"]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(0, 0, 0, 1), P_HEAD)
	var zs := spread(34, JAW_Z0, JAW_Z1, func(z: float) -> float: return 1.0 + 1.2 * g(z - JAW_Z1, 0.03) + 0.8 * g(z - JAW_Z0, 0.03))
	var na := 40
	var rings := []
	var ang := []
	for j in na:
		ang.append(TAU * float(j) / na - PI * 0.5)
	for z: float in zs:
		var ring := []
		for j in na:
			ring.append(jaw_point(z, ang[j]))
		rings.append(ring)
	b.group()
	loft(b, rings, func(i: int, j: int) -> Color:
		var s := sin(ang[j])
		return Color(smoothstep(0.5, 0.85, s) * smoothstep(0.98, 0.8, absf(cos(ang[j]))) * smoothstep(-0.04, 0.01, zs[i]), 0, 0, 1))
	# lower teeth along the jaw's top edge (hidden inside the upper jaw when shut), two fangs up front
	b.paint(Color(0, 0, 0, 1), P_TOOTH)
	for s: float in [-1.0, 1.0]:
		for k in 8:
			var z := lerpf(0.07, 0.285, float(k) / 7.0)
			var w := _wid(z) * 0.8
			var fang := g(z - 0.265, 0.012)
			spike(b, Vector3(w * 0.8 * s, mouth_y(z) - 0.012, z), Vector3(0.05 * s, 1.0, 0.1), 0.009 + 0.012 * fang, 0.0036 + 0.0015 * fang, Vector3.ZERO, 6, 3)
	# two short spikes under the chin
	b.paint(Color(0, 0, 0, 0.3), P_SPIKE)
	for s: float in [-1.0, 1.0]:
		var root := jaw_point(0.22, -PI * 0.5 + 0.35 * s) + Vector3(0, 0.003, 0)
		spike(b, root, Vector3(0.25 * s, -0.7, -1.0), 0.03, 0.007, Vector3(0, 0.3, 0), 6, 4)
	_cache["jaw"] = _moved(finish(b.commit_rigid()))
	return _cache["jaw"]


# ---------------- the neck: a dragon's, long, scaled and serpentine ----------------
# (Dec 13, the note with the picture: "it currently has no neck". The head is lifted and brought forward by HEAD_OFF on a
# longer neck: the old short neck's rings (its foot in the torso's sheath, its top tucked into the skull and clear of the
# mouth) are kept, and the stretch between is carried up by the lift, bowed back a little low down and swept forward into
# the skull (an S), a little slimmer through the middle; belly plates down its front (the shader's), a ridge of small
# spines down its back. Skinned like the old one at its foot (the figure's rule), easing wholly onto the head where it
# meets the skull, so it follows the head bone smoothly.)
# (Dec 14, Ted: "It's nice that the Infernal Dragon now has a neck, but it almost looks broken to me because it bends so
# weirdly. Can you smooth it out a bit and make it look better?") The lift was crammed into 7.5 cm of the old neck with a
# bow BACK through its middle (the S) and a pinched waist: from the side it rose straight, kinked back into a hump under
# the skull and snapped forward into the head. Now the lift and the reach forward are one easing (smootherstep) over the
# whole free length (LIFT_LO..LIFT_HI; the reach forward from Z_LO, above where the torso's sheath ends inside the neck,
# so the sheath never shows behind it), so the neck rises from the shoulders, leans forward through its middle and comes
# up into the skull in one smooth curve; no back bow, only a hint of a waist, and its skin eases onto the head over a
# longer stretch (HEAD_EASE) so it bends evenly when the head turns.
const LIFT_LO := 1.875
const LIFT_HI := 2.012
const Z_LO := 1.915
const WAIST := 0.07
const HEAD_EASE := Vector2(1.94, 2.025)
# (Dec 16, Ted: "the Infernal Dragon looks like he has Goiter or a giant Adam's Apple... can we thin its neck, front-to-back,
# closest to where it attaches to the dragon's head?") The front of the throat swelled forward 5 cm (model) under the jaw
# and tucked back up into it: a lump. Now the front of each ring follows THROAT (its z at the middle, by the ring's height
# y0 on the old neck; Catmull-Rom, _cs): level up the neck, then a short concave sweep forward into the jaw's underside
# (which it meets at y0 1.97, z ~0.16), so the jaw runs on into the throat in one curve. Above that it is inside the jaw
# and back to the old line by y0 2.0. Only the front half of each ring moves (_throat_k); the back, the sides and the
# skin weights are as they were. Eased in from the old front over THROAT_FROM.
const THROAT := [[1.9, 0.1413], [1.92, 0.1392], [1.94, 0.1375], [1.95, 0.138], [1.955, 0.1398], [1.96, 0.1442], [1.965, 0.151],
		[1.97, 0.1615], [1.975, 0.156], [1.98, 0.142], [1.99, 0.128], [2.0, 0.1245], [2.01, 0.1262]]
const THROAT_FROM := Vector2(1.88, 1.92)


static func _ease(x: float) -> float:
	var t := clampf(x, 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)

# How far the head's lift has carried the old neck's ring at height y0 (0 at its foot .. 1 where it meets the skull).
static func _lift(y0: float) -> float:
	return _ease((y0 - LIFT_LO) / (LIFT_HI - LIFT_LO))


# The old neck's point at height y0, angle a round it (rest, on the figure, before bulk()).
static func _neck_raw(y0: float, a: float) -> Vector3:
	var r := K.curve(M.NECK, y0) + 0.026 * smoothstep(1.86, 1.94, y0) * (1.0 - smoothstep(1.985, 2.045, y0))
	# its top goes up under the back of the jaw and into the skull: the throat ends behind the mouth (the front pulled
	# back and flattened), so nothing of the neck stands in the mouth when the jaw drops
	var up := smoothstep(1.94, 2.0, y0)
	var kf := lerpf(1.0, 0.15, up) if sin(a) > 0.0 else 1.0
	return Vector3(cos(a) * r, y0, sin(a) * r * 1.08 * kf + _neck_zc0(y0))


static func _neck_zc0(y0: float) -> float:
	return M.neck_zc(y0) + 0.02 * smoothstep(1.92, 2.04, y0) - 0.03 * smoothstep(1.94, 2.0, y0)


# Where the ring at y0 moves: up and forward with the head, together (one curve: no back bow).
static func _neck_shift(y0: float) -> Vector3:
	var w := _lift(y0)
	return Vector3(0.0, HEAD_OFF.y * w, HEAD_OFF.z * _ease((y0 - Z_LO) / (LIFT_HI - Z_LO)))


# How much the front half of the ring at y0 is drawn in (or let out) so that its front follows THROAT.
static func _throat_k(y0: float, c0: Vector3, kr: float, zk: float) -> float:
	var w := smoothstep(THROAT_FROM.x, THROAT_FROM.y, y0) * (1.0 - smoothstep(2.0, 2.01, y0))
	if w <= 0.0:
		return 1.0
	var front := (bulk(_neck_raw(y0, PI * 0.5)) - c0).z * kr * zk
	var mid := c0.z + _neck_shift(y0).z
	return (lerpf(mid + front, _cs(THROAT, y0), w) - mid) / maxf(front, 1e-4)


# A point of the neck at y0, angle a: [where it is on him, where it was on the old neck (for its skin weights)].
static func _neck_point(y0: float, a: float) -> Array:
	var p0 := bulk(_neck_raw(y0, a))
	var c0 := bulk(Vector3(0.0, y0, _neck_zc0(y0)))
	var w := _lift(y0)
	# slimmer through the stretch; deeper front to back where it slopes, so it keeps its girth across the slope
	var e := 0.004
	var dz0 := (bulk(Vector3(0.0, y0 + e, _neck_zc0(y0 + e))).z - bulk(Vector3(0.0, y0 - e, _neck_zc0(y0 - e))).z) / (2.0 * e)
	var d1 := _neck_shift(y0 + e) - _neck_shift(y0 - e)
	var slope := (dz0 * 2.0 * e + d1.z) / (2.0 * e + d1.y)
	var zk := sqrt(1.0 + slope * slope) / sqrt(1.0 + dz0 * dz0)
	var kr := 1.0 - WAIST * sin(PI * w)
	var rel := p0 - c0
	if rel.z > 0.0:
		rel.z *= _throat_k(y0, c0, kr, zk)
	return [c0 + _neck_shift(y0) + Vector3(rel.x * kr, rel.y, rel.z * kr * zk), p0]


static func neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	var b := K.Bag.new()
	var wmap := {}
	b.use(func(p: Vector3) -> Dictionary: return wmap.get(p, {"head": 1.0}))
	b.paint(Color(0, 0, 0, 1), P_HIDE)
	var ys := spread(26, 1.84, 2.045, func(y: float) -> float: return 1.0 + 2.6 * g(y - 1.95, 0.06))
	var rings := []
	var olds := []
	for y0: float in ys:
		var ring := []
		var old := []
		for j in 30:
			var q := _neck_point(y0, TAU * j / 30.0)
			ring.append(q[0])
			old.append(q[1])
		rings.append(ring)
		olds.append(old)
	b.group()
	var base: int = b.v.size()
	b.tube(rings, false)
	for i in ys.size():
		for j in 30:
			wmap[b.v[base + i * 30 + j]] = _neck_weights(olds[i][j], ys[i])
	# a ridge of small spines down the back of the neck, raking down, smaller toward the skull
	b.paint(Color(0, 0, 0, 0.3), P_SPIKE)
	var n := 6
	for k in n:
		var u := float(k) / (n - 1)
		var y0 := lerpf(1.925, 2.02, u)
		var q := _neck_point(y0, -PI * 0.5)
		var root: Vector3 = (q[0] as Vector3) + Vector3(0.0, 0.0, 0.006)
		var s0: int = b.v.size()
		spike(b, root, Vector3(0.0, -0.3 + 0.25 * u, -1.0), lerpf(0.05, 0.032, u), lerpf(0.015, 0.011, u), Vector3(0, -0.25, 0), 6, 4, 0.45)
		var wr := _neck_weights(q[1], y0)
		for v in range(s0, b.v.size()):
			wmap[b.v[v]] = wr
	_cache["neck"] = finish(b.commit())
	return _cache["neck"]


# The old neck's skin weights at its point p0 (the figure's rule), eased wholly onto the head toward the skull.
static func _neck_weights(p0: Vector3, y0: float) -> Dictionary:
	var w: Dictionary = M.body_weights(p0)
	var t := smoothstep(HEAD_EASE.x, HEAD_EASE.y, y0)
	var out := {}
	for k in w:
		out[k] = float(w[k]) * (1.0 - t)
	out["head"] = float(out.get("head", 0.0)) + t
	return out


# ---------------- his build: the men's figure (M) made a dragon's ----------------
# (infernal_dragon.gd builds the body, plates and fauld on M's surfaces, then moves every point through bulk(); the
# weights stay those of the figure's own points, so he bends exactly as it does): a deep chest and broad back, heavy
# shoulders and a thick neck, big forearms and clawed paws, powerful thighs and calves.
const ARM_F := [[0.17, 1.0], [0.28, 1.4], [0.4, 1.48], [0.52, 1.36], [0.63, 1.28], [0.74, 1.58], [0.86, 1.52], [0.95, 1.32],
		[1.0, 1.42], [1.2, 1.45]]
# down the leg (y): [y, out, in, front, back]
const LEG_F := [[0.0, 1.4, 1.25, 1.35, 1.3], [0.1, 1.35, 1.22, 1.3, 1.28], [0.2, 1.3, 1.12, 1.2, 1.35], [0.38, 1.42, 1.12, 1.22, 1.7],
		[0.5, 1.42, 1.12, 1.22, 1.6], [0.62, 1.32, 1.08, 1.3, 1.3], [0.75, 1.6, 1.12, 1.45, 1.5], [0.9, 1.68, 1.12, 1.5, 1.6],
		[1.05, 1.5, 1.06, 1.35, 1.5], [1.2, 1.25, 1.0, 1.15, 1.15]]
static var _zct := PackedFloat32Array()


static func _tab(t: Array, x: float, col: int) -> float:
	if x <= float(t[0][0]):
		return t[0][col]
	for i in t.size() - 1:
		var x1: float = t[i + 1][0]
		if x <= x1:
			var x0: float = t[i][0]
			return lerpf(t[i][col], t[i + 1][col], (x - x0) / (x1 - x0))
	return t[t.size() - 1][col]


static func _zc(y: float) -> float:
	if _zct.is_empty():
		_zct.resize(121)
		for i in 121:
			var yy := clampf(0.9 + 0.01 * i, M.CROTCH_Y + 0.005, M.TOP_Y - 0.005)
			_zct[i] = 0.5 * (M.torso_point(yy, PI * 0.5).z + M.torso_point(yy, -PI * 0.5).z)
	var f := clampf((y - 0.9) / 0.01, 0.0, 119.999)
	var i := int(f)
	var zc := lerpf(_zct[i], _zct[i + 1], f - i)
	return lerpf(zc, M.neck_zc(clampf(y, 1.84, 2.04)), smoothstep(1.86, 1.95, y))


static func _torso_f(p: Vector3) -> Vector3:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	var sx := 1.12 + 0.13 * g(y - 1.7, 0.15) + 0.04 * g(y - 1.12, 0.1) + 0.12 * smoothstep(1.87, 1.96, y)
	var sz := (1.12 + 0.3 * g(y - 1.66, 0.13) + 0.12 * g(y - 1.32, 0.12)) if dz > 0.0 else (1.1 + 0.22 * g(y - 1.72, 0.14) + 0.06 * g(y - 1.06, 0.08))
	sz = lerpf(sz, sx, smoothstep(1.88, 1.96, y))
	var q := Vector3(p.x * sx, y, zc + dz * sz + 0.02 * smoothstep(1.5, 1.95, y))
	# the trapezius heaped up round the thick neck
	q.y += 0.03 * smoothstep(1.76, 1.9, y) * g(absf(p.x) - 0.15, 0.08)
	return q


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var f := _tab(ARM_F, ax, 1)
	if d.y < 0.0:
		f = lerpf(1.0 + (f - 1.0) * 0.3, f, smoothstep(0.3, 0.48, ax))
	var q := c + d * f
	q.x = p.x
	q.z += 0.016 * smoothstep(0.55, 0.28, ax)
	return q


static func _leg_f(p: Vector3) -> Vector3:
	var side := 1.0 if p.x >= 0.0 else -1.0
	var c := M.leg_center(side, clampf(p.y, M.LEG_BOT, M.LEG_TOP))
	var d := p - c
	var fx := _tab(LEG_F, p.y, 1) if d.x * side > 0.0 else lerpf(1.0, _tab(LEG_F, p.y, 2), smoothstep(0.0, 0.06, absf(p.x)))
	var fz := _tab(LEG_F, p.y, 3 if d.z > 0.0 else 4)
	return Vector3(c.x + d.x * fx, p.y, c.z + d.z * fz)


# A point of the figure (rest, model space) moved to where it is on him.
static func bulk(p: Vector3) -> Vector3:
	var ax := absf(p.x)
	var q := _torso_f(p)
	if p.y > 1.45:
		var wa := smoothstep(0.17, 0.32, ax) * lerpf(smoothstep(1.6, 1.72, p.y), 1.0, smoothstep(0.3, 0.42, ax))
		if wa > 0.0:
			q = q.lerp(_arm_f(p, 1.0 if p.x >= 0.0 else -1.0), wa)
	var wl := smoothstep(1.08, 0.94, p.y)
	if wl > 0.0:
		q = q.lerp(_leg_f(p), wl)
	return q


# ---------------- the crown: dragon horns with a frill ----------------

# Two great ridged horns swept back over his skull (the tips lifting), a smaller pair below them from behind the eyes,
# and either side of the back of his head a frill: five spines fanned back and out with fire-veined membrane between.
# Any demon can wear it: built for his head and fitted to whatever head the hull describes (scaled to its width, set on
# its top), as Krampus's horns are.
# A dragon's favorite trick (BREATH, a round of 9 s from TIME): he draws breath, the frill folds back and the heat climbs the
# rings of his horns; then the frill snaps open and quivers, and two smoke rings puff off each horn's tip and drift away, growing.
static func crown(hull_pts: PackedVector3Array, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "DragonHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = crown_mesh()
	mi.material_override = mat
	var own := hull()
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
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	# (the mesh is built on his lifted head, HEAD_OFF: on his own head it stands as built; on any other it sits where it
	# always did, set on that head's top, not HEAD_OFF.z in front of it)
	var mine := hull_pts.size() == own.size() and not own.is_empty() and hull_pts[0].is_equal_approx(own[0]) \
			and hull_pts[own.size() - 1].is_equal_approx(own[own.size() - 1])
	if mine:
		mi.position = Vector3.ZERO
	else:
		mi.position = Vector3(0, top - top0 * k, -HEAD_OFF.z * k) if top > -INF else -HEAD_OFF
	mi.extra_cull_margin = 0.05
	n.set_meta("card_time", 1.7)
	n.add_child(mi)
	var smoke := MeshInstance3D.new()
	smoke.name = "SmokeRings"
	smoke.mesh = _smoke_mesh()
	smoke.material_override = smoke_material()
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.extra_cull_margin = 0.4 * k
	smoke.scale = mi.scale
	smoke.position = mi.position
	n.add_child(smoke)
	return n


static func smoke_material() -> ShaderMaterial:
	return K.material("dragon_smoke", SMOKE_SHADER.replace("$BREATH", BREATH), {"tip": K.space("head") * (BIG_HORN[-1] as Vector3) + HEAD_OFF})


# The smoke rings: two to a horn, each laid out by its shader (UV: round the ring, round its section; COLOR.r which horn, g which puff).
static func _smoke_mesh() -> ArrayMesh:
	if _cache.has("smoke"):
		return _cache["smoke"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip: Vector3 = K.space("head") * BIG_HORN[-1] + HEAD_OFF
	var base := 0
	for i in 4:
		st.set_color(Color(float(i % 2), float(i / 2), 0.0))
		for a in 25:
			for c in 9:
				st.set_uv(Vector2(a / 24.0, c / 8.0))
				var p := TAU * a / 24.0
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(tip.x * (1.0 if i % 2 == 0 else -1.0), tip.y, tip.z) + Vector3(cos(p), 0.0, sin(p)) * (0.002 + 0.0002 * c))      # (tiny: the crouch measures a crown by its meshes' boxes)
		for a in 24:
			for c in 8:
				var q := base + a * 9 + c
				for j in [q, q + 1, q + 10, q, q + 10, q + 9]:
					st.add_index(j)
		base += 25 * 9
	_cache["smoke"] = st.commit()
	return _cache["smoke"]


# The great horns' line, his left.
const BIG_HORN := [Vector3(0.04, 2.128, -0.018), Vector3(0.048, 2.163, -0.035), Vector3(0.064, 2.19, -0.095), Vector3(0.082, 2.203, -0.17), Vector3(0.096, 2.21, -0.25),
		Vector3(0.104, 2.228, -0.32), Vector3(0.1, 2.265, -0.37)]

const BREATH := """
float breath_() { return mod(TIME, 9.0); }
// how far the frill stands out: under 0 folded back as he breathes in, 1 snapped open, quivering
float flare() {
	float t = breath_();
	float open_ = smoothstep(1.62, 1.8, t) * (1.0 - smoothstep(4.9, 7.0, t));
	float quiver = 0.16 * sin(t * 58.0) * smoothstep(1.7, 1.8, t) * exp(-max(t - 1.8, 0.0) * 2.0);
	float twitch = 0.3 * smoothstep(7.7, 7.8, t) * (1.0 - smoothstep(7.85, 8.2, t));
	return -0.45 * smoothstep(0.1, 1.4, t) * (1.0 - smoothstep(1.6, 1.7, t)) + open_ + quiver + twitch + 0.05 * sin(TIME * TAU / 3.0);
}
// how hot a horn is at `along` (0 root .. 1 tip)
float heat(float along) {
	float t = breath_();
	return smoothstep(along * 1.35, along * 1.35 + 0.3, t) * (1.0 - smoothstep(1.9 + 0.9 * (1.0 - along), 3.4 + 0.9 * (1.0 - along), t));
}
"""

const SMOKE_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back, depth_draw_never, shadows_disabled;
uniform vec3 tip;
varying float age;
$BREATH
void vertex() {
	float sd = COLOR.r < 0.5 ? 1.0 : -1.0;
	age = (breath_() - 1.72 - 0.22 * COLOR.r - 0.85 * COLOR.g) / 3.6;
	float a = clamp(age, 0.0, 1.0);
	float gone = 1.0 - (1.0 - a) * (1.0 - a);
	vec3 up = normalize(vec3(0.16 * sd, 1.0, -0.3));
	// (they lean over as they go, so the hole shows from in front)
	vec3 ax = normalize(mix(up, vec3(0.35 * sd, 0.75, 0.75), smoothstep(0.0, 0.5, a)));
	vec3 e1 = normalize(cross(ax, vec3(0.0, 0.0, 1.0)));
	vec3 e2 = cross(ax, e1);
	float p = UV.x * TAU;
	float c = UV.y * TAU;
	// (a real one wobbles like a dropped hoop)
	float big = (0.016 + 0.062 * sqrt(a)) * (1.0 + 0.09 * a * sin(p * 2.0 + TIME * 2.6 + COLOR.g * 2.0) + 0.025 * a * sin(p * 3.0 - TIME * 1.7));
	float fat = mix(0.0075, 0.0165, a) * (1.0 + 0.14 * sin(p * 2.0 + COLOR.g * 5.0 + TIME) + 0.05 * sin(p * 9.0 - TIME * 1.3));
	vec3 out_ = e1 * cos(p) + e2 * sin(p);
	vec3 n = out_ * cos(c) + ax * sin(c);
	vec3 at = vec3(tip.x * sd, tip.yz) + up * (0.012 + 0.3 * gone) + vec3(0.012 * sin(TIME * 1.1 + sd), 0.0, -0.05 * a * a);
	float on = step(0.0, age) * step(age, 1.0);
	VERTEX = at + (out_ * big + ax * 0.02 * a * sin(p + TIME * 1.9) + n * fat) * on;
	NORMAL = n;
}
void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float a = clamp(age, 0.0, 1.0);
	float lit = 1.0 - smoothstep(0.0, 0.3, a);
	ALBEDO = mix(vec3(0.62, 0.6, 0.6), vec3(0.9, 0.3, 0.08), 0.6 * lit);
	EMISSION = vec3(1.0, 0.24, 0.03) * lit * lit * 1.4 + vec3(0.02);
	ALPHA = pow(face, 1.4) * smoothstep(0.0, 0.04, age) * (1.0 - smoothstep(0.4, 1.0, age)) * 0.85;
}
"""


static func crown_mesh() -> ArrayMesh:
	if _cache.has("crown"):
		return _cache["crown"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for s: float in [-1.0, 1.0]:
		# the great horns: from the top of the skull behind the brows, back, out a little and up at the tips
		_horn(b, BIG_HORN, s, 0.03, 40, to_bone, 22)
		# the lesser pair, low, from behind the eyes
		var small := [Vector3(0.058, 2.112, 0.016), Vector3(0.077, 2.12, -0.0), Vector3(0.1, 2.123, -0.055), Vector3(0.122, 2.13, -0.11), Vector3(0.132, 2.145, -0.16)]
		_horn(b, small, s, 0.017, 28, to_bone, 16)
		_frill(b, s, to_bone)
	_cache["crown"] = _moved(finish(b.commit_rigid()))
	return _cache["crown"]


static func _horn(b, pts: Array, s: float, r0: float, n: int, to_bone: Transform3D, sides := 12) -> void:
	var p := []
	for q: Vector3 in pts:
		p.append(to_bone * Vector3(q.x * s, q.y, q.z))
	var path := K.spline(p, n)
	var cnt := path.size()
	b.paint(Color(0, 0, 1, 0.6), P_SPIKE)      # (color.b: a part of the crown, which moves)
	b.group()
	b.sweep(path, to_bone.basis * Vector3.UP, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / float(sides)
		# ridged rings, thinning to a point; a little flattened across (a blade-like dragon horn)
		var r := lerpf(r0, 0.0015, pow(t, 0.9)) * (1.0 + 0.09 * pow(absf(sin(t * 40.0)), 3.0) * (1.0 - t))
		r *= 1.0 + 0.3 * smoothstep(0.16, 0.02, t)     # flared where it grows out of the skull
		return Vector2(cos(a) * r * 0.82, sin(a) * r), true)


# The frill: five spines fanned from a line round the back of the skull, back and out, the membrane between them
# scalloped toward the root between the tips.
static func _frill(b, s: float, to_bone: Transform3D) -> void:
	var roots := []
	var tips := []
	for k in 5:
		var u := float(k) / 4.0
		var z := lerpf(-0.03, -0.115, u)
		var root := head_point(z, lerpf(0.25, 0.75, u) if s > 0.0 else PI - lerpf(0.25, 0.75, u))
		root.x -= s * 0.004
		var dir := Vector3(s * lerpf(0.75, 0.35, u), lerpf(-0.15, 0.45, u), -1.0).normalized()
		var len := lerpf(0.075, 0.105, sin(PI * u))
		roots.append(root)
		tips.append(root + dir * len + Vector3(0, 0.01, 0))
	# the spines
	b.paint(Color(0, 0, 1, 0.3), P_SPIKE)
	for k in 5:
		var r: Vector3 = to_bone * (roots[k] as Vector3)
		var t: Vector3 = to_bone * (tips[k] as Vector3)
		spike(b, r, t - r, (t - r).length(), 0.0065, Vector3.ZERO, 5, 5)
	# the membrane between neighbouring spines (two-sided in the shader's frill branch: drawn both ways round)
	b.paint(Color(0, 0, 0, 1), P_FRILL)
	for k in 4:
		var rows := []
		var cols := 6
		var steps := 6
		var uv2s := []
		for i in steps + 1:
			var f := float(i) / steps
			var a: Vector3 = (roots[k] as Vector3).lerp(tips[k], f)
			var c: Vector3 = (roots[k + 1] as Vector3).lerp(tips[k + 1], f)
			var row := []
			var urow := []
			for j in cols + 1:
				var v := float(j) / cols
				var p := a.lerp(c, v)
				# scalloped: the edge sags in toward the root between the spines
				var mid: Vector3 = ((roots[k] as Vector3) + (roots[k + 1] as Vector3)) * 0.5
				p = p.lerp(mid, 0.32 * sin(PI * v) * pow(f, 2.5))
				row.append(to_bone * p)
				urow.append(Vector2(f, sin(PI * v)))
			rows.append(row)
			uv2s.append(urow)
		b.group()
		var base: int = b.v.size()
		b.grid(rows, func(p: Vector3) -> Vector3: return (to_bone.basis * Vector3(s, 0.2, -0.2)), false, [], uv2s)
		for q in range(base, b.v.size()):
			b.col[q] = Color(b.uv2[q].y, 0, 1, 1)
		# the back face (its own vertices, so the normals face the other way)
		b.group()
		var base2: int = b.v.size()
		b.grid(rows, func(p: Vector3) -> Vector3: return -(to_bone.basis * Vector3(s, 0.2, -0.2)), false, [], uv2s)
		for q in range(base2, b.v.size()):
			b.col[q] = Color(b.uv2[q].y, 0, 1, 1)


# ---------------- the material ----------------

static func material(two_sided := false, skin_hex := "") -> ShaderMaterial:
	var params := {}
	var pal := palette_for(skin_hex)
	for k in pal:
		params[k + "_col"] = Color(pal[k])
	params.merge(live_params(skin_hex))
	return K.material("infernal_dragon" + ("2" if two_sided else ""), ("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + _code(), params)


# Whether a Wardrobe skin colour changes his look ("" and his own colour don't).
static func recolours(skin_hex: String) -> bool:
	return skin_hex != "" and Color.html_is_valid(skin_hex) and not Color(skin_hex).is_equal_approx(Color(PALETTE["skin"]))


# His colours for a Wardrobe skin colour (Dec 13, Ted: "add skin-color options to the Infernal Dragon"): the hide takes
# the colour, and each of SKIN_KEYS keeps the turn of hue, the share of saturation and of brightness it has from his own
# crimson hide (the dark between the scales, the bright scale rims, the warmer belly plates, the frill and wing
# membrane), so a coal, ash, green or violet dragon is shaded as the crimson one is. Horns, claws, teeth, eyes, mouth and
# the fire in him stay as they are. "" or his own colour: PALETTE as it is (his default look). A very pale colour is
# deepened a little (a pale-pink or bone dragon read as unscaled rubber).
static func palette_for(skin_hex: String) -> Dictionary:
	var pal := {}
	for k in PALETTE:
		if k != "skin":
			pal[k] = PALETTE[k]
	if not recolours(skin_hex):
		return pal
	var t := Color(skin_hex)
	var tv := t.v - 0.35 * maxf(t.v - 0.62, 0.0)
	# (a grey has only its brightness to tell it apart: ash came out as dark as coal under the scales' shading)
	tv *= 1.0 + 0.35 * (1.0 - smoothstep(0.1, 0.3, t.s))
	var h0 := Color(PALETTE["hide"])
	for k in SKIN_KEYS:
		var c0 := Color(PALETTE[k])
		var h := wrapf(t.h + wrapf(c0.h - h0.h, -0.5, 0.5), 0.0, 1.0)
		if k.begins_with("belly"):
			# (the belly plates warm toward amber whatever the hide, as his are: not the hide's hue turned on round)
			h = wrapf(h + wrapf(0.07 - h, -0.5, 0.5) * 0.35, 0.0, 1.0)
		var s := clampf(t.s * c0.s / h0.s, 0.0, 1.0)
		var v := clampf(tv * c0.v / h0.v, 0.0, 1.0)
		pal[k] = "#" + Color.from_hsv(h, s, v).to_html(false)
	return pal


# A moving skin on him (Dec 16, Ted: "Can the Rainbow (cycling) skin color apply to the Infernal Dragon?"). skin_cycle.gd
# moves a skin by setting ONE colour on a body every frame, and his skin is six colours worked out from one (palette_for),
# so for a moving skin his shaders work them out themselves: built in SkinCycle.KEY, his materials carry `skin_col` (KEY:
# SkinCycle finds it and drives it as it does any skin's colour) and `skin_live` on, and each fragment takes his hide,
# belly and frill from skin_col by palette_for's own sums (TONES_GLSL: keep the two in step). Horns, claws, eyes, teeth,
# mouth and fire stay his. Any other colour is worked out by palette_for as before (skin_live off, the uniforms as given).
static func live(skin_hex: String) -> bool:
	return Color.html_is_valid(skin_hex) and Color(skin_hex).is_equal_approx(Color(SkinCycle.KEY))


static func live_params(skin_hex: String) -> Dictionary:
	return {"skin_col": Color(skin_hex), "skin_live": 1.0} if live(skin_hex) else {}


# TONES_GLSL with his own colours (as hue, saturation, value) put in: shared by his shader and his wings'.
static func tones_glsl() -> String:
	var code := TONES_GLSL
	for k in ["hide"] + SKIN_KEYS:
		var c := Color(PALETTE[k])
		code = code.replace("$" + k.to_upper() + "$", _v3(Vector3(c.h, c.s, c.v)))
	return code


const TONES_GLSL := """
uniform vec3 skin_col = vec3(1.0);
uniform float skin_live = 0.0;
vec3 rgb_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 hsv_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
float wrap_to(float x, float lo, float hi) { return lo + mod(x - lo, hi - lo); }
// one of his skin colours (own: its hue, saturation, value in PALETTE) for the skin t (hsv), tv its value as palette_for
// deepens it
vec3 skin_tone(vec3 t, float tv, vec3 own, bool belly) {
	vec3 h0 = $HIDE$;
	float h = wrap_to(t.x + wrap_to(own.x - h0.x, -0.5, 0.5), 0.0, 1.0);
	if (belly) { h = wrap_to(h + wrap_to(0.07 - h, -0.5, 0.5) * 0.35, 0.0, 1.0); }
	return hsv_rgb(vec3(h, clamp(t.y * own.y / h0.y, 0.0, 1.0), clamp(tv * own.z / h0.z, 0.0, 1.0)));
}
// (Godot hands a Color given to a plain vec3 uniform over made linear: measured, Dec 16. So skin_col is turned back to
// the colour as seen for palette_for's sums, and what they give is made linear again, as his other colours arrive.)
vec3 to_seen(vec3 l) { return mix(l * 12.92, 1.055 * pow(max(l, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), l)); }
vec3 to_lin(vec3 s) { return mix(s / 12.92, pow((max(s, vec3(0.0)) + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), s)); }
void skin_tones(inout vec3 hide, inout vec3 hide_dark, inout vec3 hide_rim, inout vec3 belly, inout vec3 belly_dark, inout vec3 frill) {
	if (skin_live < 0.5) { return; }
	vec3 t = rgb_hsv(to_seen(skin_col));
	float tv = t.z - 0.35 * max(t.z - 0.62, 0.0);
	tv *= 1.0 + 0.35 * (1.0 - smoothstep(0.1, 0.3, t.y));
	hide = to_lin(skin_tone(t, tv, $HIDE$, false));
	hide_dark = to_lin(skin_tone(t, tv, $HIDE_DARK$, false));
	hide_rim = to_lin(skin_tone(t, tv, $HIDE_RIM$, false));
	belly = to_lin(skin_tone(t, tv, $BELLY$, true));
	belly_dark = to_lin(skin_tone(t, tv, $BELLY_DARK$, true));
	frill = to_lin(skin_tone(t, tv, $FRILL$, false));
}
"""


# A material of one body's own, the same shader and values (the mouth's glow brightens on it alone).
static func own(shared: ShaderMaterial) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		o.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return o


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var f := eye_frame(1.0)
	var fold: Vector3 = K.space("head") * head_point(-0.0725, 0.5) + HEAD_OFF      # (the middle of the frill's roots, his left)
	var code := tones_glsl() + SHADER.replace("$BREATH", BREATH).replace("$FRILL_X", "%.5f" % absf(fold.x)).replace("$FRILL_Z", "%.5f" % fold.z).replace("$EYE_C", _v3(f[0])).replace("$EYE_F", _v3(f[1])).replace("$EYE_U", _v3(f[2])) \
			.replace("$EYE_N", _v3(f[3])).replace("$HINGE", _v3(HINGE))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 hide_col; uniform vec3 hide_dark_col; uniform vec3 hide_rim_col;
uniform vec3 belly_col; uniform vec3 belly_dark_col;
uniform vec3 ember_col; uniform vec3 ember_hot_col;
uniform vec3 horn_col; uniform vec3 horn_tip_col; uniform vec3 claw_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col;
uniform vec3 tooth_col; uniform vec3 mouth_col; uniform vec3 gum_col;
uniform vec3 frill_col;
uniform float mouth_open = 0.0;   // (0 shut .. 1 his jaw dropped its widest: scripts/mouth_rig.gd, on his own copy)
varying vec3 rp;
varying vec3 rn;
varying float part;
varying vec4 vc;
varying vec2 uvv;
varying vec2 uv2v;

const vec3 EYE_C = $EYE_C;
const vec3 EYE_F = $EYE_F;
const vec3 EYE_U = $EYE_U;
const vec3 EYE_N = $EYE_N;
const vec3 HINGE = $HINGE;

$BREATH
void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	vc = COLOR;
	uvv = UV;
	uv2v = UV2;
	if (COLOR.b > 0.5 && (part > 6.5 || part > 2.5 && part < 3.5 && COLOR.a < 0.45)) {
		// the frill: its spines swing out from the back of his head, their roots stay
		float sd = VERTEX.x < 0.0 ? -1.0 : 1.0;
		float a = -0.62 * flare() * smoothstep(0.0, 0.55, UV2.x) * sd;
		vec3 p = vec3($FRILL_X * sd, 0.0, $FRILL_Z);
		vec3 q = VERTEX - p;
		VERTEX = p + vec3(q.x * cos(a) + q.z * sin(a), q.y * (1.0 + 0.2 * max(flare(), 0.0) * UV2.x), q.z * cos(a) - q.x * sin(a));
		NORMAL = vec3(NORMAL.x * cos(a) + NORMAL.z * sin(a), NORMAL.y, NORMAL.z * cos(a) - NORMAL.x * sin(a));
	}
}

// ---- integer-hash lattice noise
uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
uint ih3(ivec3 c) { return ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 2654435769u))); }
float h3(vec3 p) { return float(ih3(ivec3(floor(p))) & 16777215u) / 16777215.0; }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return 0.5 * n3(p) + 0.27 * n3(p * 2.03 + 7.1) + 0.15 * n3(p * 4.11 + 3.3) + 0.08 * n3(p * 8.3 + 1.7); }
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 bump(vec3 N, vec3 V, float h) {
	vec3 dpx = dFdx(V);
	vec3 dpy = dFdy(V);
	vec3 r1 = cross(dpy, N);
	vec3 r2 = cross(N, dpx);
	float det = dot(dpx, r1);
	vec3 gv = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	// (edge-on, the screen-space slope blows up in 2x2 pixel blocks: dark squares on the far brow; let it go there)
	vec3 nb = normalize(abs(det) * N - gv + N * 1e-9);
	return normalize(mix(N, nb, smoothstep(0.35, 0.75, dot(nb, N))));
}

// Scales: cells of a jittered lattice (squashed in y so they lie in rows), each a low dome that is fullest toward its
// lower edge and tucked under the one above at its top (overlapping, like roof tiles). x: its height 0..1, y: the
// edge (0 on the line between two), z: the cell's own random number.
vec3 scales(vec3 p, float size) {
	vec3 q = p / size * vec3(1.0, 1.35, 1.0);
	vec3 i = floor(q);
	vec3 f = fract(q);
	float d1 = 9.0; float d2 = 9.0; float id = 0.0; vec3 cc = vec3(0.0);
	for (int x = -1; x <= 1; x++) { for (int y = -1; y <= 1; y++) { for (int z = -1; z <= 1; z++) {
		vec3 o = vec3(float(x), float(y), float(z));
		ivec3 c = ivec3(i + o);
		uint h = ih3(c);
		vec3 jit = vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1023.0;
		vec3 r = o + 0.15 + 0.7 * jit - f;
		float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; id = float(h & 65535u) / 65535.0; cc = r; }
		else if (d < d2) { d2 = d; }
	}}}
	d1 = sqrt(d1); d2 = sqrt(d2);
	float edge = d2 - d1;
	// the dome, fuller below its middle (cc.y > 0: this point is below the cell's centre)
	float dome = clamp(1.0 - d1 * 1.25, 0.0, 1.0);
	dome = mix(dome, sqrt(dome), 0.5) * (0.7 + 0.45 * smoothstep(-0.3, 0.4, cc.y));
	return vec3(dome, edge, id);
}

// The ventral plates down his front (the chest, belly and throat): broad rows across him, each lipped over the one
// below; the seams between glow molten, hottest over his chest. x: the plate's shade, y: the seam (1 in it), z: height.
vec3 plates_t(float t) {
	float f = fract(t);
	float row = floor(t);
	float seam = 1.0 - smoothstep(0.0, 0.12, f) * smoothstep(1.0, 0.9, f);
	float h = smoothstep(0.0, 0.85, f) * (1.0 - smoothstep(0.88, 1.0, f));
	return vec3(0.75 + 0.25 * h + 0.1 * (h3(vec3(row, 3.0, 7.0)) - 0.5), seam, h);
}
vec3 plates(float y, float x, float pitch) { return plates_t((y + 4.0 * x * x) / pitch); }

// Ember cracks: lines between big cells, only where a slow noise lets them through, flickering.
float embers(vec3 p, float amount) {
	vec3 s = scales(p, 0.085);
	float m = smoothstep(0.55 - 0.25 * amount, 0.8 - 0.25 * amount, fbm(p * 7.0 + 3.0));
	return (1.0 - smoothstep(0.0, 0.07, s.y)) * m;
}

void fragment() {
	// his skin's colours: the uniforms, or worked out from a moving skin (skin_tones, TONES_GLSL)
	vec3 hide_c = hide_col; vec3 hide_dark_c = hide_dark_col; vec3 hide_rim_c = hide_rim_col;
	vec3 belly_c = belly_col; vec3 belly_dark_c = belly_dark_col; vec3 frill_c = frill_col;
	skin_tones(hide_c, hide_dark_c, hide_rim_c, belly_c, belly_dark_c, frill_c);
	vec3 c = hide_c;
	vec3 emit = vec3(0.0);
	float rough = 0.6;
	float spec = 0.45;
	float h = 0.0;
	float pulse = 0.75 + 0.25 * sin(TIME * 1.7 + rp.y * 6.0) * sin(TIME * 0.63 + rp.x * 5.0 + 1.0);
	if (part < 1.5) {
		// ---- hide (body and head): scales, darker along his back and over the top, crimson on the flanks
		bool head = part > 0.5;
		float size = head ? 0.009 : 0.02;
		vec3 sc = scales(rp, size);
		float dark = clamp(0.45 * smoothstep(-0.2, -0.9, rn.z) + 0.3 * smoothstep(0.3, 0.95, rn.y), 0.0, 0.85);
		vec3 base = mix(hide_c, hide_dark_c, dark * 0.7);
		c = mix(hide_dark_c, base, 0.55 + 0.45 * sc.x);
		c = mix(c, hide_rim_c, 0.35 * smoothstep(0.55, 1.0, sc.x) * (1.0 - dark));
		c *= 0.85 + 0.3 * sc.z;
		c = mix(c, hide_dark_c * 0.6, 1.0 - smoothstep(0.0, 0.1, sc.y));
		h += 0.0018 * sc.x * (head ? 0.6 : 1.0);
		rough = 0.42 + 0.25 * (1.0 - sc.x);
		// the ventral plates: down the front of his torso and neck, and under his jaw
		float bw = head ? 0.034 : mix(mix(0.075, 0.115, smoothstep(1.2, 1.62, rp.y)) * smoothstep(0.95, 1.08, rp.y), 0.06, smoothstep(1.76, 1.92, rp.y));
		float front = head ? smoothstep(-0.45, -0.75, rn.y) * step(0.0, rp.z) * step(rp.y, 2.04) * (1.0 - smoothstep(0.2, 0.5, vc.r))
				: smoothstep(0.35, 0.65, rn.z) * step(1.0, rp.y) * step(rp.y, 2.24) * step(abs(rp.x), 0.3);
		float bm = front * (1.0 - smoothstep(bw * 0.85, bw, abs(rp.x)));
		if (bm > 0.001) {
			// (the body's rows: one continuous count down him, closer together up the neck, the change on a seam)
			vec3 pl = head ? plates(rp.z, rp.x, 0.024) : plates_t((rp.y < 1.84 ? -rp.y / 0.04 : -46.0 - (rp.y - 1.84) / 0.026) + 4.0 * rp.x * rp.x / 0.033);
			vec3 bc = mix(belly_dark_c, belly_c, pl.x) * (0.85 + 0.2 * n3(rp * 160.0));
			// the plates darken and lighten in a band across their faces, scuffed
			bc *= 0.9 + 0.15 * n3(rp * vec3(30.0, 4.0, 30.0));
			float hot = head ? 0.35 : mix(0.4, 1.0, exp(-pow(abs((rp.y - 1.62) / 0.16), 2.0))) * mix(1.0, 0.6, smoothstep(1.78, 1.92, rp.y));
			float seam = pl.y * (1.0 - smoothstep(bw * 0.7, bw, abs(rp.x)));
			vec3 molten = mix(ember_col, ember_hot_col, 0.4 + 0.4 * n3(rp * 60.0 + TIME * 0.3));
			bc = mix(bc, molten * 0.6, seam);
			emit += lin(molten) * seam * hot * 2.2 * pulse;
			// a faint heat glowing through the thin plates over his chest
			emit += lin(ember_col) * 0.08 * hot * (1.0 - pl.z) * (head ? 0.0 : 1.0);
			c = mix(c, bc, bm);
			h = mix(h, 0.0025 * pl.z, bm);
			rough = mix(rough, 0.35, bm);
		}
		// ember cracks over the hide: the forearms, knees, shoulders and thighs most
		float amount = 0.6 * exp(-pow(abs((abs(rp.x) - 0.75) / 0.18), 2.0)) * step(1.6, rp.y) + 0.6 * exp(-pow(abs((rp.y - 0.62) / 0.1), 2.0))
				+ 0.35 * exp(-pow(abs((rp.y - 0.92) / 0.14), 2.0)) + 0.4 * exp(-pow(abs((abs(rp.x) - 0.33) / 0.1), 2.0)) * step(1.7, rp.y);
		if (!head && bm < 0.5) {
			float e = embers(rp, amount);
			vec3 molten = mix(ember_col, ember_hot_col, n3(rp * 40.0 + TIME * 0.2));
			c = mix(c, molten * 0.5, e);
			emit += lin(molten) * e * 1.6 * pulse;
		}
		if (head) {
			// the mouth: palate ridges, the tongue, the throat glowing like a furnace (brighter as the jaw drops)
			float m = vc.r;
			if (m > 0.001) {
				float ridge = 0.5 + 0.5 * sin(rp.z * 260.0);
				vec3 mc = mix(mouth_col, gum_col, 0.3 * ridge + 0.4 * smoothstep(0.02, 0.0, abs(rp.x)) * step(rp.y, 2.035));
				float throat = smoothstep(0.08, -0.02, rp.z);
				mc = mix(mc, ember_col * 0.6, throat * 0.6);
				c = mix(c, mc, m);
				emit += lin(mix(ember_col, ember_hot_col, throat * 0.5)) * m * (0.025 + 1.6 * throat) * (0.35 + 0.65 * mouth_open) * pulse;
				rough = mix(rough, 0.3, m);
				h *= 1.0 - m;
			}
			// the nostrils: dark slots that glow and breathe embers
			for (int k = 0; k < 2; k++) {
				float sx = k == 0 ? 1.0 : -1.0;
				vec2 q = vec2(rp.x * sx - 0.026, rp.z - 0.298);
				float slot = exp(-pow(abs(q.x / 0.0045), 2.0) - pow(abs((q.y + q.x * 0.6) / 0.009), 2.0)) * smoothstep(2.07, 2.08, rp.y);
				float breath = 0.5 + 0.5 * sin(TIME * 1.3 + sx * 0.4);
				c = mix(c, vec3(0.02, 0.0, 0.0), slot);
				emit += lin(ember_col) * slot * (0.1 + 0.7 * breath * breath * breath);
			}
			// a soot shadow round each eye under the brow
			vec3 ev = rp - EYE_C * vec3(sign(rp.x), 1.0, 1.0);
			c *= 1.0 - 0.45 * exp(-dot(ev, ev) / (0.024 * 0.024)) * step(0.0, rp.y - 2.0);
		}
	} else if (part < 2.5) {
		// ---- armour scale plates: dark polished, crimson toward the edge, a glowing line along the rim; the fauld is
		// rows of smaller overlapping scales
		float along = uv2v.x;
		float across = abs(uv2v.y);
		float fauld = step(abs(vc.a - 0.3), 0.05);
		float rim = max(smoothstep(0.75, 0.98, across), smoothstep(0.82, 0.99, along));
		if (fauld > 0.5) {
			vec3 sc = scales(vec3(rp.x * 0.8, rp.y * 0.7, rp.z), 0.03);
			c = mix(hide_dark_c, hide_c * 1.15, 0.3 + 0.7 * sc.x);
			c = mix(c, hide_dark_c * 0.5, 1.0 - smoothstep(0.0, 0.08, sc.y));
			h += 0.002 * sc.x;
			float e = (1.0 - smoothstep(0.0, 0.05, sc.y)) * smoothstep(0.55, 0.75, fbm(rp * 9.0));
			emit += lin(ember_col) * e * 1.2 * pulse;
			c *= mix(0.55, 1.0, smoothstep(-0.2, 0.3, rn.z));
		} else {
			float ridge = exp(-pow(abs(uv2v.y / 0.18), 2.0)) * smoothstep(0.0, 0.3, along);
			c = mix(hide_dark_c * 1.4, hide_c * 1.25, 0.25 + 0.5 * along + 0.25 * ridge);
			c *= 0.85 + 0.25 * n3(rp * 90.0);
			// growth lines following its outline
			float gl = 0.5 + 0.5 * sin((along * 0.6 + across * 0.4) * 70.0);
			c *= 0.9 + 0.12 * gl;
			h += 0.0012 * ridge + 0.0004 * gl;
			c = mix(c, hide_rim_c * 0.8, rim * 0.6);
			emit += lin(ember_col) * smoothstep(0.92, 1.0, max(across, along)) * 0.9 * pulse;
		}
		rough = fauld > 0.5 ? 0.62 : 0.3;
		spec = fauld > 0.5 ? 0.3 : 0.55;
	} else if (part < 3.5) {
		// ---- spikes, horns, claws: dark at the root to a polished tip; horns ringed, an ember warmth at a spike's root
		float t = uv2v.x;
		bool claw = vc.a > 0.8;
		bool horn = abs(vc.a - 0.6) < 0.1;
		c = mix(horn_col, claw ? claw_col : horn_col * 0.7, t);
		if (horn) {
			float ring = 0.5 + 0.5 * sin(t * 60.0);
			c = mix(c, horn_tip_col, smoothstep(0.55, 1.0, t) * 0.7);
			c *= 0.85 + 0.2 * ring;
			h += 0.0008 * ring;
			c *= mix(0.75, 1.0, smoothstep(0.0, 0.2, t));
			if (vc.b > 0.5) {
				// (his breath's heat, out of the grooves between the rings; the tip glows through)
				float hot = heat(t);
				float w = clamp(1.6 - fwidth(t) * 40.0, 0.0, 1.0);
				float gr = mix(0.4, pow(max(1.0 - ring, 0.0), 1.6), w);
				vec3 molten = mix(ember_col, ember_hot_col, 0.35 + 0.5 * t);
				c = mix(c, molten * 0.6, hot * max(gr, smoothstep(0.7, 1.0, t)) * 0.8);
				emit += lin(molten) * hot * (gr * 1.9 + 1.6 * smoothstep(0.7, 1.0, t));
			}
		} else if (!claw) {
			c = mix(c, hide_rim_c * 0.5, smoothstep(0.25, 0.0, t) * 0.4);
			emit += lin(ember_col) * 0.07 * smoothstep(0.1, 0.0, t) * pulse;
		}
		c *= 0.9 + 0.15 * n3(rp * 300.0);
		rough = mix(0.45, 0.15, t);
		spec = 0.65;
	} else if (part < 4.5) {
		// ---- the eyes: molten gold, hotter at the middle, a black slit pupil; a slow blink now and then
		vec2 e = uvv;
		float r = length(e * vec2(1.0, 1.6));
		vec3 ec = mix(eye_hot_col, eye_col, smoothstep(0.0, 0.85, r));
		ec = mix(ec, ember_col * 0.5, smoothstep(0.75, 1.0, r));
		float slit = exp(-pow(abs(e.x / 0.09), 2.0)) * smoothstep(0.95, 0.4, abs(e.y));
		ec = mix(ec, vec3(0.01, 0.0, 0.0), slit);
		float cyc = mod(TIME + 1.7, 5.3);
		float lid = smoothstep(0.0, 0.08, cyc) * (1.0 - smoothstep(0.12, 0.22, cyc));
		float shut = step(1.0 - 2.0 * lid, e.y);
		c = mix(ec * 0.35, hide_dark_c, shut);
		emit += lin(ec) * (1.0 - slit) * 2.4 * (1.0 - shut);
		rough = 0.15;
		spec = 0.8;
	} else if (part < 5.5) {
		// ---- teeth: ivory, darker at the gum, paler at the point
		float t = uv2v.x;
		c = mix(tooth_col * 0.6, tooth_col * 1.05, smoothstep(0.0, 0.6, t));
		c *= 0.92 + 0.1 * n3(rp * 400.0);
		rough = 0.35;
		spec = 0.5;
	} else if (part < 6.5) {
		// ---- the tail's ember blade: molten, flickering, black crust at its root and along its edges
		float t = uv2v.x;
		float flick = 0.7 + 0.3 * sin(TIME * 7.0 + t * 9.0) * sin(TIME * 3.1 + t * 5.0);
		float f = fbm(rp * 30.0 + vec3(0.0, -TIME * 0.8, 0.0));
		vec3 molten = mix(ember_col, ember_hot_col, smoothstep(0.3, 0.8, f) * (0.5 + 0.5 * t));
		float crust = smoothstep(0.55, 0.75, fbm(rp * 22.0)) * (1.0 - t) * 0.8;
		c = mix(molten * 0.5, hide_dark_c, crust);
		emit += lin(molten) * (1.0 - crust) * 2.6 * flick;
		rough = 0.5;
	} else {
		// ---- the frill's membrane: thin crimson skin, veins of fire along its spines, the light through it
		float v = vc.r;
		float vein = 1.0 - smoothstep(0.0, 0.2, abs(fract(v * 2.5 + 0.3 * n3(rp * 60.0)) - 0.5) * 2.0);
		c = mix(frill_c, hide_dark_c, 0.4 * (1.0 - v));
		c *= 0.85 + 0.25 * n3(rp * 120.0);
		emit += lin(mix(ember_col, ember_hot_col, 0.3)) * (vein * 0.9 * smoothstep(0.1, 0.5, uv2v.x) + 0.15 * v) * pulse;
		BACKLIGHT = lin(ember_col) * 0.5 * v;
		rough = 0.55;
	}
	NORMAL = bump(NORMAL, VERTEX, h * 1.3 * smoothstep(0.06, 0.3, abs(dot(NORMAL, VIEW))));
	ALBEDO = lin(c);
	EMISSION = emit;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"""
