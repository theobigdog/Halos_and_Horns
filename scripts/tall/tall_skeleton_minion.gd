# The tall Skeleton Minion (round 4, D; Ted, Dec 6: the KayKit characters rebuilt on the tall body): KayKit's
# Skeleton_Minion, the impish little gremlin of hell, drawn out to the tall skeleton figure (tall_skeleton.gd, SKF) as a
# gangly, goofy grunt: spindly bones (bulk 0.88), a skull a little big for it (its own, rebuilt from a real skull's anatomy on Dec 10) with the glowing crack over
# its brow, a jaw that hangs open wider than the others', stubby little wings. Keeping who it is: a crest of charred,
# ember-streaked spikes down the back of the skull and a few more down its spine; a scorched rag shawl over its
# shoulders, knotted at the nape, with a glowing horned grin burned into its front (and a badly stitched patch); studded
# iron wristbands; a scrappy loin cloth on a rope belt, smouldering at the hem and split behind round its tail; a bony
# devil's tail curling up behind it with a glowing spade on the end; hooked black talons on its toes; and an iron cuff
# round one ankle with a broken chain dangling off it (it got away). Whimsy first (Ted: "whimsy is just as important
# as beauty"): an eager, rattly little dogsbody, not a horror.
#
# The bones are SKF's (and the tail's), drawn in this file's aged-bone material (it recolours with the skin slot); the skull and its jaw are its own; the gear is its own
# meshes in GEAR_SHADER, each piece rigid on the one bone it moves with (the shawl on the chest, a wristband on its
# forearm, the cuff on the shin, the talons on the toes, the tail and its spade on the hips). Only the loin cloth and
# the rope belt's loose ends blend: hips at the top, the thighs toward the hem (as the Warrior's loin cloth). Model space
# as tall_kit.gd: +Z its front, +X its left. Demons are drawn at 60%.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const SKF = preload("res://scripts/tall/tall_skeleton.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

const NAME := "TallSkeletonMinion"
const LABEL := "Skeleton Minion"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""

# Colours as seen (the shader turns them linear): KayKit's Minion's scorched rag, charred black-red and rusty iron.
const PALETTE := {
	"rag": "#6b3526", "rag_dark": "#4d241a", "rope": "#8f6d46", "iron": "#4a4140", "rust": "#83431f",
	"char": "#2c1d19", "talon": "#1e1615",
}

# Part ids (CUSTOM0.w) in the gear shader.
const M_RAG := 20.0       # the loin cloth and the shawl's collar (UV.y: 0 its top .. 1 its hem)
const M_SHAWL := 21.0     # the shawl: the rag with the brand and the patch
const M_ROPE := 22.0
const M_IRON := 23.0
const M_RUST := 24.0
const M_CHAR := 25.0      # the crest and spine spikes, the spade's rim: charred, embers in it
const M_TALON := 26.0
const M_SPADE := 27.0     # the tail's spade (UV.x: 0 its middle .. 1 its rim): molten in the middle

# The figure as the Minion has it: a skull a little big for it, gangly bones, a wide-open idle jaw, little wings, the
# cracked skull. (SKF draws its neck and body; the skull and jaw are its own, below.)
const OPTS := {"skull_k": 1.1, "bulk": 0.88, "jaw_open": 0.42, "wing_k": 0.72, "crack": 1.0}

const BRAND := Vector2(0.0, 1.752)                 # the horned grin's middle on the shawl's front (x, y)
const PATCH := Vector2(-0.162, 1.826)              # the patch on its right shoulder (x, y)
const SHAWL_TH := 1.75                             # the shawl reaches this far round from the front (radians)
# The tail: from the bottom of the sacrum, back, then curling up behind it (kept on the middle, clear of the heels as
# they kick up behind in a run, and below the wings; low enough that the pelvis hides its glowing spade seen from the front,
# where it read as a heart glowing in its belly).
const TAIL := [Vector3(0.0, 1.104, -0.104), Vector3(0.0, 1.072, -0.168), Vector3(0.003, 1.052, -0.245), Vector3(0.01, 1.058, -0.325),
		Vector3(0.018, 1.088, -0.392), Vector3(0.024, 1.135, -0.428), Vector3(0.026, 1.182, -0.428), Vector3(0.024, 1.212, -0.405)]

const SPADE_K := 1.35                              # the spade's size

static var _cache := {}


# ---------------------------------------------------------------- the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var gm := gear_material()
	var bm := bone_material(skin_hex)
	match slot:
		"head":
			# its own skull and jaw (built from a real skull's parts, below) on SKF's neck
			add_head(sk, role, skin_hex, OPTS)
			K.hang(sk, "head", "MinionCrest", crest_mesh(), gm)
		"upper":
			(SKF.add(sk, slot, role, skin_hex, OPTS)["mesh"] as MeshInstance3D).material_override = bm
			K.put(sk, "MinionUpper", upper_mesh(), gm)
		"lower":
			(SKF.add(sk, slot, role, skin_hex, OPTS)["mesh"] as MeshInstance3D).material_override = bm
			K.put(sk, "MinionLower", lower_mesh(), gm)
			K.put(sk, "MinionTail", tail_mesh(), bm)


# This skull, its jaw (hinged on its condyles for a demon) and SKF's neck, in this file's bone material, drawn at the
# size `o` asks for (SKF's opts: skull_k, crack, jaw_open). Every skeleton head shares it (Ted, Dec 11: "make all the
# skulls the same coloring as the Minion", and their teeth the same): the Minion, the Skeleton Rogue (bandana or hood)
# and the Skeleton Warrior (mended or helmed). Returns the bone material.
static func add_head(sk: Skeleton3D, role: String, skin_hex: String, o: Dictionary) -> ShaderMaterial:
	var bm := bone_material(skin_hex, o)
	K.hang(sk, "head", "Skull", skull_mesh(o), bm)
	var jaw := K.hang(sk, "head", "SkullJaw", jaw_mesh(o), bm).get_child(0) as MeshInstance3D
	if role == "demon":
		# standing about, its jaw drops now and then (scripts/mouth_rig.gd), hinged on its condyles
		MouthRig.hinge_jaw(sk, jaw, _xf(o) * Vector3(0.0, HINGE.y, HINGE.z), float(o.get("jaw_open", SKF.JAW_OPEN)))
	K.put(sk, "SkeletonNeck", SKF.neck_mesh(o), bm)
	return bm


# The bare skull's points (head-bone space): the team horns grow from it.
static func hull(o := OPTS) -> PackedVector3Array:
	var key := "hull%.3f" % float(o.get("skull_k", 1.0))
	if _cache.has(key):
		return _cache[key]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	var xf := _xf(o)
	for i in 6:
		var y := lerpf(2.1, TOP, float(i) / 5.0)
		for j in 24:
			out.append(to_bone * (xf * _base(y, TAU * j / 24.0)))
	out.append(to_bone * (xf * Vector3(0, TOP, ZC)))
	_cache[key] = out
	return out


static func crown(h: PackedVector3Array) -> Node3D:
	return load("res://scripts/characters.gd")._crown("horns", ROLE, false, h)


# SKF's skeletal bat wings, their bones in the Minion's old-bone material.
static func wings(skin := "") -> Node3D:
	var n := SKF.wings(skin, OPTS)
	var bm := bone_material(SKF.skin_hex(skin))
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).set_surface_override_material(0, bm)
	return n


static func gear_material() -> ShaderMaterial:
	return K.material("tall_skel_minion_gear", "shader_type spatial;\nrender_mode diffuse_burley;\n" + GEAR_SHADER,
			{"brand": BRAND, "patch_at": PATCH})


# ---------------------------------------------------------------- helpers

static func _pp(b, key: String, part: float) -> void:
	b.paint(Color(PALETTE[key]), part)


# A tube along a loop (or open line) of points, its section an ellipse (superellipse `e` < 1 squarer) `rn` along nrm(p)
# and `rb` across it. Open ends capped.
static func _loop(b, pts: Array, nrm: Callable, rn: float, rb: float, sides := 6, closed := true, e := 1.0, rs := Callable()) -> void:
	var n := pts.size()
	b.group()
	var base: int = b.v.size()
	for i in n:
		var p: Vector3 = pts[i]
		var nx: Vector3 = pts[(i + 1) % n] if (closed or i < n - 1) else p
		var pv: Vector3 = pts[(i - 1 + n) % n] if (closed or i > 0) else p
		var t := (nx - pv).normalized()
		var nn: Vector3 = nrm.call(p)
		nn = (nn - t * nn.dot(t)).normalized()
		var bb := t.cross(nn)
		for j in sides:
			var a := TAU * j / sides
			var k: float = rs.call(i, a) if rs.is_valid() else 1.0
			b.add(p + (nn * SKF._sp(cos(a), e) * rn + bb * SKF._sp(sin(a), e) * rb) * k)
	var segs := n if closed else n - 1
	for i in segs:
		var i2 := (i + 1) % n
		var mid := ((pts[i] as Vector3) + (pts[i2] as Vector3)) * 0.5
		for j in sides:
			var j2 := (j + 1) % sides
			var a0 := base + i * sides + j
			var a1 := base + i * sides + j2
			var a2 := base + i2 * sides + j2
			var a3 := base + i2 * sides + j
			var o: Vector3 = (b.v[a0] + b.v[a2]) * 0.5 - mid
			b.tri(a0, a1, a2, o)
			b.tri(a0, a2, a3, o)
	if not closed:
		for e2 in [0, n - 1]:
			var c: Vector3 = pts[e2]
			var o2: Vector3 = c - (pts[1] as Vector3) if e2 == 0 else c - (pts[n - 2] as Vector3)
			var ci: int = b.add(c)
			for j in sides:
				b.tri(ci, base + e2 * sides + j, base + e2 * sides + (j + 1) % sides, o2)


# A tube along `pts` with its section's "up" given per point (`ups`), radius r: for the rope's twisted strands.
static func _tube(b, pts: Array, ups: Array, r: float, sides: int, closed: bool) -> void:
	var n := pts.size()
	b.group()
	var base: int = b.v.size()
	for i in n:
		var p: Vector3 = pts[i]
		var nx: Vector3 = pts[(i + 1) % n] if (closed or i < n - 1) else p
		var pv: Vector3 = pts[(i - 1 + n) % n] if (closed or i > 0) else p
		var t := (nx - pv).normalized()
		var u: Vector3 = ups[i]
		u = (u - t * u.dot(t)).normalized()
		var w := t.cross(u)
		for j in sides:
			var a := TAU * j / sides
			b.add(p + (u * cos(a) + w * sin(a)) * r)
	for i in (n if closed else n - 1):
		var i2 := (i + 1) % n
		var mid := ((pts[i] as Vector3) + (pts[i2] as Vector3)) * 0.5
		for j in sides:
			var j2 := (j + 1) % sides
			var a0 := base + i * sides + j
			var a1 := base + i * sides + j2
			var a2 := base + i2 * sides + j2
			var a3 := base + i2 * sides + j
			var o: Vector3 = (b.v[a0] + b.v[a2]) * 0.5 - mid
			b.tri(a0, a1, a2, o)
			b.tri(a0, a2, a3, o)


# A cloth shell: rows of points (outer; row 0 its top, the last its hem), the same rows `th` in along -out (inner),
# joined round their edges. Every vertex carries UV (across, down: 0 at the top .. 1 at the hem), so the shader can
# scorch and smoulder the hem, the edge strips included.
static func _shell(b, rows: Array, out: Callable, th: float) -> void:
	var nr := rows.size()
	var nc: int = (rows[0] as Array).size()
	var uvs := []
	var inner := []
	for i in nr:
		var ur := []
		var r2 := []
		for j in nc:
			var p: Vector3 = rows[i][j]
			ur.append(Vector2(float(j) / (nc - 1), float(i) / (nr - 1)))
			r2.append(p - (out.call(p) as Vector3).normalized() * th)
		uvs.append(ur)
		inner.append(r2)
	b.group()
	b.grid(rows, out, false, uvs)
	b.group()
	b.grid(inner, func(p: Vector3) -> Vector3: return -(out.call(p) as Vector3), false, uvs)
	var col := func(rr: Array, j: int) -> Array: return rr.map(func(r: Array) -> Variant: return r[j])
	var edges := [[rows[0], inner[0], uvs[0]], [rows[-1], inner[-1], uvs[-1]],
			[col.call(rows, 0), col.call(inner, 0), col.call(uvs, 0)], [col.call(rows, nc - 1), col.call(inner, nc - 1), col.call(uvs, nc - 1)]]
	var mid_all := Vector3.ZERO
	for row in rows:
		for p: Vector3 in row:
			mid_all += p / (nr * nc)
	for ed in edges:
		var o: Array = ed[0]
		var ii: Array = ed[1]
		var tu: Array = ed[2]
		b.group()
		var base: int = b.v.size()
		for k in o.size():
			b.add(o[k], tu[k])
		for k in ii.size():
			b.add(ii[k], tu[k])
		var n := o.size()
		for k in n - 1:
			var mid: Vector3 = ((o[k] as Vector3) + (ii[k + 1] as Vector3)) * 0.5
			var away: Vector3 = mid - mid_all
			b.tri(base + k, base + k + 1, base + n + k + 1, away)
			b.tri(base + k, base + n + k + 1, base + n + k, away)


# A charred spike: from just inside the surface at `root` (outward `n`) out along `dir`, flattened (`flat`) side to side like a
# fin, with a scorched collar of char round its foot.
static func _spike(b, root: Vector3, n: Vector3, dir: Vector3, length: float, r0: float, collar := true, flat := 0.62) -> void:
	_pp(b, "char", M_CHAR)
	var side := n.cross(dir).normalized()
	if side.length() < 0.5:
		side = Vector3.RIGHT
	var bend := (dir.cross(side)).normalized() * length * 0.08
	SKF.shaft(b, [root - n * 0.008, root + dir * length * 0.5 + bend, root + dir * length], side,
			func(t: float) -> float: return r0 * pow(1.0 - t, 1.05) + 0.0007, 6, flat, 7)
	if collar:
		SKF.knob(b, root + n * 0.0008, Vector3(r0 * 1.75, r0 * 1.75, 0.0032), Basis.looking_at(-n, side), 3, 9)


# ---------------------------------------------------------------- the skull (Dec 10: rebuilt from scratch)
# Ted, Dec 10 (third time in his notes): "the skull and the teeth in particular could use some attention. The zombie skull
# is a lot better". Built from a real skull's parts, stylized only a little (the orbits a size big, the face short):
#   - the cranium: a tall vault, a sloping forehead, the back of the head (occiput) bulging, the temples flattened into
#     a hollow (the temporal fossa) behind each orbit, an ear hole, a mastoid knob behind it;
#   - the face: brow ridges over deep, squarish orbits (their outer side lower, the upper rim sharp), the glabella
#     between them and the nasal bones running down from it; a pear-shaped nasal cavity with the septum down its middle
#     and a little spine at its foot; cheekbones standing out, each running back to the ear as a real bar of bone (the
#     zygomatic arch) with the hollow showing under it; the maxilla below, narrower, a ridge over each tooth's root and
#     its edge scalloped round the teeth (the "gum line" of a skull); the palate behind;
#   - the mandible, its own piece: the chin a soft U with its knob (the mental protuberance), the body back to the angle,
#     the ramus up to a condyle (the hinge, in front of the ear hole) and the coronoid going up under the arch;
#   - fourteen teeth a jaw, each its own: incisors (flat biting edges), canines (a touch long: a demon's), premolars (two
#     cusps), molars (four); a band of root showing above each where the bone has drawn back; one upper incisor chipped,
#     a lower premolar missing;
#   - painted (MSKULL_SHADER): old bone, yellowed and stained, pitted, grime in every hollow and run down under the eyes
#     and nose, sutures, the glowing crack over its left brow; teeth ivory going brown at the neck, a cavity or two.
# Shaped in the tall skeleton's tables' units (SKF's: y from the base of the skull at 1.99, +z its face) and drawn
# SKF.SKULL_K * skull_k bigger about SKF.SKULL_BASE, so it sits on SKF's neck as the others' do.
const ZC := -0.012
const TOP := 2.37
# [y, half width], [y, the face forward of ZC], [y, the back behind ZC], [y, how much narrower the face is (1 none)]
const SW := [[1.99, 0.0], [1.993, 0.026], [2.0, 0.05], [2.012, 0.066], [2.025, 0.078], [2.04, 0.088], [2.06, 0.099],
		[2.085, 0.111], [2.11, 0.122], [2.14, 0.131], [2.17, 0.137], [2.2, 0.14], [2.235, 0.139], [2.265, 0.133], [2.295, 0.121],
		[2.32, 0.105], [2.34, 0.086], [2.355, 0.064], [2.364, 0.042], [2.369, 0.022], [2.37, 0.0]]
const SZF := [[1.99, 0.0], [1.993, 0.03], [2.0, 0.06], [2.012, 0.09], [2.025, 0.115], [2.04, 0.128], [2.06, 0.133],
		[2.085, 0.136], [2.11, 0.139], [2.14, 0.143], [2.17, 0.146], [2.2, 0.145], [2.235, 0.139], [2.265, 0.128], [2.295, 0.11],
		[2.32, 0.092], [2.34, 0.072], [2.355, 0.052], [2.364, 0.033], [2.369, 0.017], [2.37, 0.0]]
const SZB := [[1.99, 0.0], [1.993, 0.03], [2.0, 0.058], [2.012, 0.08], [2.025, 0.098], [2.04, 0.112], [2.06, 0.13],
		[2.085, 0.146], [2.11, 0.158], [2.14, 0.166], [2.17, 0.171], [2.2, 0.172], [2.235, 0.168], [2.265, 0.158], [2.295, 0.141],
		[2.32, 0.122], [2.34, 0.098], [2.355, 0.074], [2.364, 0.048], [2.369, 0.024], [2.37, 0.0]]
const SN := [[1.99, 0.85], [2.02, 0.84], [2.045, 0.82], [2.07, 0.82], [2.095, 0.88], [2.12, 0.95], [2.15, 1.0], [2.37, 1.0]]

const ORB := Vector2(0.056, 2.153)       # the left orbit's middle on the face (x, y)
const ORB_H := Vector2(0.036, 0.0325)    # its half size: a rounded square
const ORB_TILT := 0.16                   # (its outer side lower)
const ORB_DEPTH := 0.064
const NAS_B := 2.066                     # the nasal cavity's foot and top, its half width at the widest
const NAS_T := 2.13
const NAS_W := 0.0185
const EYE_R := 0.021                     # the ember deep in each orbit
const HINGE := Vector3(0.084, 2.079, -0.036)   # the left condyle (the jaw's hinge; x mirrored)

# The teeth, middle out (one side; the other mirrors it): [kind (0 incisor, 1 canine, 2 premolar, 3 molar), width
# along the arch, depth, crown length, the neck's height (where enamel meets root)]
const UPPER := [[0, 0.0118, 0.0068, 0.022, 2.035], [0, 0.0098, 0.0064, 0.019, 2.035], [1, 0.0102, 0.0085, 0.027, 2.038],
		[2, 0.0094, 0.0092, 0.018, 2.034], [2, 0.0092, 0.0092, 0.0175, 2.033], [3, 0.0128, 0.0112, 0.0152, 2.031],
		[3, 0.0118, 0.0106, 0.0142, 2.03]]
const LOWER := [[0, 0.0088, 0.006, 0.0185, 1.9995], [0, 0.0094, 0.0062, 0.0185, 1.9995], [1, 0.0098, 0.0078, 0.023, 1.997],
		[2, 0.0094, 0.0084, 0.0165, 2.0], [2, 0.0096, 0.0088, 0.0158, 2.0], [3, 0.0136, 0.0108, 0.0135, 2.002],
		[3, 0.0126, 0.0102, 0.013, 2.0025]]
const GAP := 0.0007                      # between neighbouring teeth

# Part ids in the bone's material (SKF's numbers for the same things, so SKF's meshes paint right in it too).
const P_BONE := 0.0
const P_CART := 1.0
const P_TEETH := 2.0
const P_EYE := 3.0
const P_SKULL := 4.0


# Tables -> model space (the skull's size, about the base of the skull).
static func _xf(o := OPTS) -> Transform3D:
	return SKF._skull_xf(o)


static func _g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# The cranium's surface before its features, at height y and angle a round it (0 its left, PI/2 its face).
static func _base(y: float, a: float) -> Vector3:
	var w := K.curve(SW, y)
	var zf := K.curve(SZF, y)
	var zb := K.curve(SZB, y)
	var c := cos(a)
	var s := sin(a)
	var e := 2.2
	var x := SKF._sp(c, 2.0 / e) * w
	if s > 0.0:
		x *= lerpf(1.0, K.curve(SN, y), s * s)
	return Vector3(x, y, SKF._sp(s, 2.0 / e) * (zf if s > 0.0 else zb) + ZC)


# How far forward the bare face is at (x, y): found along its row.
static func _front(x: float, y: float) -> float:
	var lo := 0.0
	var hi := PI * 0.5
	for i in 24:
		var mid := (lo + hi) * 0.5
		if _base(y, mid).x > absf(x):
			lo = mid
		else:
			hi = mid
	return _base(y, (lo + hi) * 0.5).z


# The left orbit's outline: how far a face point (|x|, y) is outside it (< 0 inside): a rounded square, tipped.
static func _orbit_d(ax: float, y: float) -> float:
	var q := Vector2(ax - ORB.x, y - ORB.y).rotated(ORB_TILT)
	var r := 0.021
	var d := Vector2(absf(q.x), absf(q.y)) - (ORB_H - Vector2(r, r))
	return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0) - r


# The nasal cavity's half width at height y (< 0 outside it): a pear, round at its foot, narrowing up to the nasal bones.
static func _nasal_hw(y: float) -> float:
	var u := (y - NAS_B) / (NAS_T - NAS_B)
	if u <= 0.0 or u >= 1.0:
		return -1.0
	return NAS_W * sqrt(sin(PI * pow(u, 0.8))) * (1.0 - 0.6 * smoothstep(0.3, 1.0, u))


# ---- the dental arches: a half ellipse round the front of the mouth, then straight back. Tables, x >= 0.

static func _arch_table(lower: bool) -> Array:
	var key := "arch_lo" if lower else "arch_up"
	if _cache.has(key):
		return _cache[key]
	var ax := 0.056 if lower else 0.06
	var az := 0.072 if lower else 0.075
	var z0 := 0.1016 if lower else 0.108
	var pts := []
	var cum := [0.0]
	for i in 201:
		var th := float(i) / 200.0 * (PI * 0.5 + 0.8)
		var p: Vector3
		if th <= PI * 0.5:
			p = Vector3(ax * sin(th), 0.0, z0 - az * (1.0 - cos(th)))
		else:
			p = Vector3(ax, 0.0, z0 - az - (th - PI * 0.5) * az)
		if i > 0:
			cum.append(float(cum[-1]) + p.distance_to(pts[-1]))
		pts.append(p)
	_cache[key] = [pts, cum]
	return _cache[key]


# [the arch's middle line at arc length s from the middle of the mouth (y 0), along it (away from the middle), out (the
# lip / cheek side)]
static func _arch(s: float, lower: bool) -> Array:
	var t: Array = _arch_table(lower)
	var pts: Array = t[0]
	var cum: Array = t[1]
	var i := 0
	while i < pts.size() - 2 and float(cum[i + 1]) < s:
		i += 1
	var f := clampf((s - float(cum[i])) / maxf(float(cum[i + 1]) - float(cum[i]), 1e-6), 0.0, 1.0)
	var p := (pts[i] as Vector3).lerp(pts[i + 1], f)
	var along := ((pts[i + 1] as Vector3) - (pts[i] as Vector3)).normalized()
	return [p, along, Vector3(-along.z, 0.0, along.x)]


# Where each tooth of a jaw is: [arc length of its middle, its row in UPPER / LOWER].
static func _tooth_s(lower: bool) -> Array:
	var rows: Array = LOWER if lower else UPPER
	var out := []
	var s := GAP * 0.5
	for r: Array in rows:
		out.append(s + float(r[1]) * 0.5)
		s += float(r[1]) + GAP
	return out


# The nearest point of the upper arch to (x, z) (x >= 0): [arc length, distance out from it (+ the lip side)].
static func _arch_near(x: float, z: float) -> Array:
	var t: Array = _arch_table(false)
	var pts: Array = t[0]
	var best := 0
	var bd := INF
	for i in pts.size():
		var d := Vector2((pts[i] as Vector3).x - x, (pts[i] as Vector3).z - z).length_squared()
		if d < bd:
			bd = d
			best = i
	var a: Array = _arch(float(t[1][best]), false)
	return [float(t[1][best]), (Vector3(x, 0.0, z) - (a[0] as Vector3)).dot(a[2])]


# The upper jaw's bone edge over its teeth (y) at arc length s: just above each tooth's neck, the root showing below it;
# between two teeth it comes down further (the scallops of a skull's "gum line").
static func _alv_y(s: float) -> float:
	var ss: Array = _tooth_s(false)
	var best := 0
	for i in ss.size():
		if absf(float(ss[i]) - s) < absf(float(ss[best]) - s):
			best = i
	var r: Array = UPPER[best]
	var half := float(r[1]) * 0.5 + GAP * 0.5
	var k := clampf(absf(s - float(ss[best])) / half, 0.0, 1.0)
	var neck: float = r[4]
	if s > float(ss[-1]) + half:
		return neck + 0.004
	return neck + 0.0036 - 0.0032 * pow(k, 2.5)


# The face's features carved into a point of the cranium: [moved point, lit (1 open bone .. 0 deep in a hollow),
# standing out (0..1: polished), near the teeth's bone edge (0..1: the grime of the "gum line")].
static func _feat(p: Vector3) -> Array:
	var fw := smoothstep(0.03, 0.085, p.z)
	var ax := absf(p.x)
	var sx := signf(p.x) if p.x != 0.0 else 1.0
	var y := p.y
	var q := p
	var lit := 1.0
	var prom := 0.0
	var gum := 0.0
	# ---- the orbits: deep bowls, the rim standing a little proud (sharpest along the top)
	var od := _orbit_d(ax, y)
	var bowl := smoothstep(0.003, -0.022, od)
	bowl = bowl * bowl * (3.0 - 2.0 * bowl)
	q.z -= ORB_DEPTH * bowl * fw * (0.85 + 0.15 * smoothstep(ORB.y - 0.02, ORB.y + 0.02, y))
	lit -= 0.9 * bowl * fw
	var above := smoothstep(ORB.y - 0.005, ORB.y + 0.025, y)
	var rim := _g(od - 0.004, 0.006 + 0.004 * (1.0 - above))
	q.z += (0.0025 + 0.004 * above) * rim * fw
	prom += 0.5 * rim * above * fw
	# the shadow under the brow, in the top of each orbit
	lit -= 0.25 * _g(od + 0.004, 0.006) * above * fw
	# ---- the brow ridges: over each orbit, heaviest over its inner half, running down along the rim to the temple
	var by := ORB.y + ORB_H.y + 0.011 - 0.16 * maxf(ax - 0.065, 0.0)
	var ridge := _g(y - by, 0.011) * smoothstep(0.125, 0.07, ax) * (0.55 + 0.45 * _g(ax - 0.042, 0.028))
	q.z += 0.012 * ridge * fw
	prom += ridge * fw
	# the glabella between them, and a soft dip under it (the nasion) where the nasal bones start
	q.z += 0.006 * _g(ax, 0.016) * _g(y - (ORB.y + 0.03), 0.016) * fw
	q.z -= 0.004 * _g(ax, 0.012) * _g(y - (ORB.y + 0.006), 0.008) * fw
	# ---- the nasal bones: a short ridge from between the eyes down to the top of the cavity, standing out more at the bottom
	var nb := _g(ax, 0.011) * smoothstep(ORB.y + 0.004, NAS_T + 0.004, y) * smoothstep(NAS_T - 0.006, NAS_T + 0.006, y)
	q.z += 0.008 * nb * fw
	prom += 0.4 * nb * fw
	# ---- the nasal cavity: a deep pear-shaped hole, the septum standing in its middle, a little spine at its foot
	var hw := _nasal_hw(y)
	if hw > 0.0:
		var hole := smoothstep(0.004, -0.007, ax - hw)
		var septum := _g(ax, 0.0024) * smoothstep(NAS_B + 0.004, NAS_B + 0.02, y) * smoothstep(NAS_T - 0.004, NAS_T - 0.02, y)
		q.z -= 0.03 * hole * (1.0 - 0.55 * septum) * fw
		lit -= 0.9 * hole * (1.0 - 0.45 * septum) * fw
	# the sharp margin round it, a little proud
	if hw > -0.5:
		q.z += 0.0025 * _g(ax - hw - 0.003, 0.003) * fw
	q.z += 0.006 * _g(ax, 0.005) * _g(y - (NAS_B + 0.002), 0.004) * fw
	# ---- cheekbones: standing out under and outside each orbit; a hollow under the orbit beside the nose
	var ck := _g(ax - 0.093, 0.024) * _g(y - 2.106, 0.018)
	q.x += sx * 0.016 * ck * smoothstep(-0.02, 0.04, p.z)
	q.z += 0.01 * ck * fw
	prom += ck * fw
	var cf := _g(ax - 0.043, 0.015) * _g(y - 2.088, 0.013)
	q.z -= 0.006 * cf * fw
	lit -= 0.14 * cf * fw
	# ---- the side of the head: the temporal hollow behind the orbit and over the arch, the ear hole, the mastoid
	var side := smoothstep(0.075, 0.11, ax)
	var tf := _g(y - 2.135, 0.045) * _g(p.z - 0.015, 0.045) * side
	q.x -= sx * 0.012 * tf
	lit -= 0.12 * tf
	# (in the shade of the arch: a real bar of bone, arch_mesh, over the hollow)
	var under := _g(y - 2.09, 0.011) * _g(p.z - 0.005, 0.055) * side
	q.x -= sx * 0.006 * under
	lit -= 0.35 * under
	var eh := _g(y - 2.083, 0.0075) * _g(p.z + 0.06, 0.0075) * side
	q.x -= sx * 0.012 * eh
	lit -= 0.75 * eh
	var ms := _g(y - 2.045, 0.016) * _g(p.z + 0.08, 0.014) * smoothstep(0.05, 0.08, ax)
	q.x += sx * 0.006 * ms
	q.y -= 0.009 * ms
	# ---- the back of the head: the bump of the occiput, and the hollow under it where the neck's muscles held on
	var back := smoothstep(-0.1, -0.16, p.z)
	q.z -= 0.006 * _g(ax, 0.022) * _g(y - 2.118, 0.014) * back
	prom += 0.3 * _g(ax, 0.03) * _g(y - 2.12, 0.02) * back
	# ---- the upper jaw (maxilla): over its teeth, a ridge over each root (the canine's the strongest); its bone edge
	# scalloped round them, the roots showing under it; then it turns back under them into the palate, in the dark
	if y < 2.09 and p.z > 0.0:
		var near: Array = _arch_near(absf(p.x), p.z)
		var s: float = near[0]
		var ym := _alv_y(s)
		var face := smoothstep(0.0, 0.05, p.z)
		var ss: Array = _tooth_s(false)
		var jug := 0.0
		var dep := 0.0
		for i in ss.size():
			var k := 1.0 if i != 2 else 1.8
			jug = maxf(jug, k * _g(s - float(ss[i]), float(UPPER[i][1]) * 0.28))
			if absf(float(ss[i]) - s) <= float(UPPER[i][1]) * 0.5 + GAP or (i == ss.size() - 1 and s > float(ss[i])):
				dep = float(UPPER[i][2])
		var a: Array = _arch(s, false)
		var outv := Vector3(((a[2] as Vector3).x) * sx, 0.0, (a[2] as Vector3).z)
		var up := smoothstep(ym + 0.03, ym + 0.002, y) * smoothstep(ym - 0.003, ym + 0.001, y)
		# (the bone over the roots hugs them: a thin wall just outside each, a ridge over each root)
		var s_end: float = float(ss[-1]) + float(UPPER[-1][1]) * 0.5
		var fit := smoothstep(ym + 0.04, ym + 0.01, y) * face * smoothstep(s_end + 0.018, s_end, s)
		q += outv * (clampf(dep * 0.5 + 0.0017 - float(near[1]), -0.016, 0.006) * fit + 0.0022 * jug * up * face)
		# the edge: under it the bone turns back into the palate
		var m := smoothstep(ym + 0.0004, ym - 0.0035, y) * face
		var pal := Vector3(q.x * 0.72, q.y, ZC + (q.z - ZC) * 0.3)
		q = q.lerp(pal, m)
		lit = minf(lit, lerpf(1.0, 0.1, m))
		gum = maxf(gum, _g(y - ym - 0.0015, 0.0035) * face)
		lit -= 0.2 * _g(y - ym, 0.0025) * face
	# the hollow under each cheek arch (the infratemporal fossa): the side of the head steps in below the arch, behind the
	# maxilla and in front of the ear, so the jaw's ramus rises outside it and its condyle sits in a socket there
	var fos := smoothstep(2.0, 2.016, y) * smoothstep(2.093, 2.08, y) * smoothstep(0.034, 0.016, p.z) * smoothstep(-0.078, -0.062, p.z)
	var qx := absf(q.x)
	if fos > 0.0 and qx > 0.066:
		q.x = sx * lerpf(qx, 0.066 + 0.18 * (qx - 0.066), fos)
		lit -= 0.45 * fos
	# the cranial base below the face's level and under the back: in the jaw's and neck's shade
	lit -= 0.4 * smoothstep(2.04, 2.0, y) * (1.0 - fw)
	return [q, clampf(lit, 0.06, 1.0), clampf(prom, 0.0, 1.0), clampf(gum, 0.0, 1.0)]


# The skull's surface (features carved) at `yaw` round from its face and height y (tables): [model-space point, its
# outward normal]. For things that sit on it (the crest's spikes).
static func skull_surface(yaw: float, y: float, o := OPTS) -> Array:
	var lo := -PI * 0.5
	var hi := PI * 1.5
	for i in 30:   # (yaw falls as a rises: the left side, the face, then round the right)
		var mid := (lo + hi) * 0.5
		var p := _base(y, mid)
		if atan2(p.x, p.z - ZC) > yaw:
			lo = mid
		else:
			hi = mid
	var p: Vector3 = _feat(_base(y, (lo + hi) * 0.5))[0]
	return [_xf(o) * p, (p - Vector3(0.0, 2.17, ZC)).normalized()]


# An eye's middle (tables): the ember deep in the orbit.
static func eye_c() -> Vector3:
	return Vector3(ORB.x, ORB.y - 0.002, _front(ORB.x, ORB.y) - ORB_DEPTH * 0.88 + 0.015)


static func skull_mesh(o := OPTS) -> ArrayMesh:
	var ck := "skull%.3f" % float(o.get("skull_k", 1.0))
	if _cache.has(ck):
		return _cache[ck]
	var xf := _xf(o)
	var k := xf.basis.get_scale().x
	var b := K.Bag.new()
	b.use(SKF.rigid("head"))
	# rows close together over the face (orbits, nose, teeth), columns close together at the front
	var ys := []
	var y := 1.99
	while y < TOP:
		ys.append(y)
		y += 0.0042 if (y > 2.012 and y < 2.21) else (0.0035 if y < 2.012 or y > 2.355 else 0.0115)
	ys.append(TOP)
	var cols := 72
	var base: int = b.v.size()
	b.group()
	for yy: float in ys:
		for j in cols:
			var u := -1.0 + 2.0 * j / cols
			var f := _feat(_base(yy, PI * 0.5 + PI * signf(u) * pow(absf(u), 1.85)))
			b.paint(Color(f[1], f[2], f[3], 1.0), P_SKULL)
			b.add(xf * (f[0] as Vector3))
	# (every quad wound the same way round: the orbits' and the nose's walls face every which way)
	var probe := base + (ys.size() / 2) * cols
	var back_out: bool = (b.v[probe + 1] - b.v[probe]).cross(b.v[probe + cols + 1] - b.v[probe]).dot(b.v[probe] - xf * Vector3(0, 2.17, ZC)) > 0.0
	for i in ys.size() - 1:
		for j in cols:
			var j2 := (j + 1) % cols
			var a0 := base + i * cols + j
			var a1 := base + i * cols + j2
			var a2 := base + (i + 1) * cols + j2
			var a3 := base + (i + 1) * cols + j
			if back_out:
				b.idx.append_array([a0, a2, a1, a0, a3, a2])
			else:
				b.idx.append_array([a0, a1, a2, a0, a2, a3])
	_arches(b, xf)
	_teeth(b, xf, false)
	# the embers: one deep in each orbit
	var ec := eye_c()
	for sx: float in [-1.0, 1.0]:
		b.paint(Color(1, 1, 1, 1), P_EYE)
		b.group()
		var c := xf * Vector3(ec.x * sx, ec.y, ec.z)
		b.blob(c, 7, 12, func(d: Vector3) -> Vector3: return d * Vector3(EYE_R, EYE_R * 1.04, EYE_R * 0.55) * k)
	_cache[ck] = b.commit_rigid()
	return _cache[ck]


# The zygomatic arches: a flat bar of bone each side from the cheekbone back to just in front of the ear, the temporal
# hollow showing under it.
static func _arches(b, xf: Transform3D) -> void:
	var k := xf.basis.get_scale().x
	for sx: float in [-1.0, 1.0]:
		var m := Vector3(sx, 1, 1)
		var pts := [Vector3(0.097, 2.104, 0.066), Vector3(0.109, 2.1, 0.04), Vector3(0.1125, 2.097, 0.01), Vector3(0.1125, 2.094, -0.02),
				Vector3(0.1085, 2.093, -0.042), Vector3(0.099, 2.094, -0.052)]
		b.paint(Color(0.92, 0.6, 0.0, 1.0), P_BONE)
		b.group()
		var path := K.spline(pts.map(func(p: Vector3) -> Vector3: return xf * (p * m)), 16)
		var cnt := path.size()
		b.sweep(path, Vector3.UP, 9, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 9.0
			# (thin through, tall up and down; taller where it meets the cheekbone)
			var th := lerpf(0.0058, 0.0044, t)
			var h := lerpf(0.0092, 0.006, smoothstep(0.0, 0.6, t)) + 0.0015 * smoothstep(0.85, 1.0, t)
			return Vector2(SKF._sp(cos(a), 0.8) * th, SKF._sp(sin(a), 0.85) * h) * k)


# One jaw's teeth along its arch (upper on the skull, lower on the mandible).
static func _teeth(b, xf: Transform3D, lower: bool) -> void:
	var rows: Array = LOWER if lower else UPPER
	var ss: Array = _tooth_s(lower)
	for sx: float in [-1.0, 1.0]:
		for i in rows.size():
			if lower and sx > 0.0 and i == 4:
				continue          # (a lower premolar knocked out long ago)
			var r: Array = rows[i]
			var kind: int = r[0]
			var a: Array = _arch(float(ss[i]), lower)
			var c: Vector3 = a[0]
			var along: Vector3 = a[1]
			var out: Vector3 = a[2]
			var neck := Vector3(c.x * sx, float(r[4]), c.z)
			along = Vector3(along.x * sx, 0.0, along.z)
			out = Vector3(out.x * sx, 0.0, out.z)
			# the crown's way: down (up for the lower), the front teeth leaning out over the lip a little
			var lean: float = [0.24, 0.12, 0.06, 0.02][kind]
			var ax := (Vector3(0.0, 1.0 if lower else -1.0, 0.0) + out * lean * (0.7 if lower else 1.0)).normalized()
			var seed := float(i) / 7.0 * 0.5 + (0.5 if sx > 0.0 else 0.0)
			var chip := 0.0045 if (not lower and sx < 0.0 and i == 0) else 0.0
			var cavity := (lower and sx < 0.0 and i == 5) or (not lower and sx > 0.0 and i == 4) or (not lower and sx < 0.0 and i == 6)
			_tooth(b, xf, kind, neck, ax, along, out, float(r[1]), float(r[2]), float(r[3]), seed, chip, cavity)


# Upper tooth i (middle out) on side sx (+1 its left) as drawn at `o`'s size, for something fitted over it (the Rogue's
# gold cap): [its crown's middle (model space), a basis (x along the arch, y toward the tip, z its lip side, each as long
# as half the crown's width, length and depth)].
static func upper_tooth(i: int, sx: float, o := OPTS) -> Array:
	var xf := _xf(o)
	var r: Array = UPPER[i]
	var a: Array = _arch(float(_tooth_s(false)[i]), false)
	var c: Vector3 = a[0]
	var along := Vector3((a[1] as Vector3).x * sx, 0.0, (a[1] as Vector3).z).normalized()
	var out := Vector3((a[2] as Vector3).x * sx, 0.0, (a[2] as Vector3).z).normalized()
	var lean: float = [0.24, 0.12, 0.06, 0.02][int(r[0])]
	var ax := (Vector3.DOWN + out * lean).normalized()
	var L: float = r[3]
	var mid := Vector3(c.x * sx, float(r[4]), c.z) + ax * L * 0.5
	var bs := xf.basis * Basis(along * float(r[1]) * 0.5, ax * L * 0.5, along.cross(ax).normalized() * float(r[2]) * 0.5)
	return [xf * mid, bs]


# One tooth: rings round its long axis from its root (hidden in the bone) out to its tip, each its kind's section.
# neck: the middle of its neck (enamel meets root); ax: toward the tip; md: along the arch; out: its lip side; w, d, L:
# width along the arch, depth, the crown's length. Paint: COLOR.g 0.5 at the neck .. 1 at the tip (< 0.5 the root),
# b its own shade, a a cavity in it.
static func _tooth(b, xf: Transform3D, kind: int, neck: Vector3, ax: Vector3, md: Vector3, out: Vector3, w: float, d: float,
		L: float, seed: float, chip := 0.0, cavity := false) -> void:
	# [height along it (root: metres, crown: times L), width, depth (times w, d)]
	var prof: Array
	match kind:
		0:   # incisor: a spade, thin at its straight biting edge
			prof = [[-0.012, 0.6, 0.55], [0.0, 0.7, 0.78], [0.15, 0.88, 0.97], [0.42, 1.0, 0.9], [0.72, 1.0, 0.6], [0.9, 0.98, 0.38], [1.0, 0.92, 0.24]]
		1:   # canine: a long point
			prof = [[-0.012, 0.6, 0.55], [0.0, 0.7, 0.8], [0.15, 0.9, 0.98], [0.42, 1.0, 0.95], [0.7, 0.78, 0.78], [0.88, 0.42, 0.45], [1.0, 0.06, 0.08]]
		2:   # premolar: round, two cusps
			prof = [[-0.012, 0.6, 0.55], [0.0, 0.72, 0.78], [0.15, 0.9, 0.96], [0.42, 1.0, 1.0], [0.72, 0.99, 0.99], [0.9, 0.9, 0.9], [1.0, 0.58, 0.6]]
		_:   # molar: square, four cusps
			prof = [[-0.012, 0.66, 0.62], [0.0, 0.76, 0.8], [0.15, 0.93, 0.96], [0.42, 1.0, 1.0], [0.72, 1.0, 1.0], [0.9, 0.96, 0.95], [1.0, 0.8, 0.76]]
	var e: float = [0.75, 1.0, 0.9, 0.65][kind]
	var sides := 10
	var rings := []
	for pr: Array in prof:
		var f: float = pr[0]
		var h := f if f <= 0.0 else f * L
		var hw := w * 0.5 * float(pr[1])
		var hd := d * 0.5 * float(pr[2])
		var ring := []
		for j in sides:
			var a := TAU * (j + 0.5) / sides
			var ca := cos(a)
			var sa := sin(a)
			var hh := h
			if f > 0.85:
				var top := smoothstep(0.85, 1.0, f)
				match kind:
					3:
						hh -= 0.0026 * (1.0 - absf(sin(2.0 * a))) * top
					2:
						hh -= 0.0018 * (1.0 - maxf(sa, 0.0)) * top
			if chip > 0.0 and f > 0.6:
				hh -= chip * smoothstep(0.6, 1.0, f) * smoothstep(-0.2, 0.9, ca)
			# (the lip side a little fuller than the tongue side)
			var bulge := 1.0 + 0.08 * maxf(sa, 0.0)
			ring.append(neck + ax * hh + md * SKF._sp(ca, e) * hw + out * SKF._sp(sa, e) * hd * bulge)
		rings.append(ring)
	var base: int = b.v.size()
	b.paint(Color(1.0, 0.5, seed, 1.0 if cavity else 0.0), P_TEETH)
	b.group()
	b.tube(rings.map(func(rg: Array) -> Array: return rg.map(func(p: Vector3) -> Vector3: return xf * p)), true)
	# (each vertex's height along the tooth, for the paint)
	var cc: PackedColorArray = b.col
	for vi in range(base, b.v.size()):
		var lp: Vector3 = xf.affine_inverse() * b.v[vi]
		var h: float = (lp - neck).dot(ax)
		var c := cc[vi]
		c.g = 0.5 + 0.5 * clampf(h / L, -1.0, 1.0)
		cc[vi] = c
	b.col = cc


# The mandible (Dec 10, the lead's review: the first one read as a flat L-shaped bar, the same thickness all along with a
# squared ramus). One shell, rigid on the head bone, hinged at its condyles (MouthRig.hinge_jaw): a section swept along a
# centreline in plan (under the lower teeth round the U of the chin, then back and out to the hinge), each section's
# height its side outline at that place and its width the bone's thickness there:
#   - the body deep at the chin and under the molars, its lower border rounded underneath (a thick rounded edge, thin at
#     the tooth sockets on top), the chin a real U with the mental protuberance standing forward low on it;
#   - past the teeth the ramus, a thin plate rising behind them at about 115 degrees to the lower border, its front edge
#     running up into the coronoid (under the cheek's arch), the notch, then the condyle's neck up to its knob on the
#     hinge, in front of the ear hole; the angle rounded and turned out a little; the oblique ridge running down from
#     the ramus's front edge onto the body.
# Paint: COLOR.r lit (the tongue side and the underside in shade), g how prominent.
static func jaw_mesh(opts := OPTS) -> ArrayMesh:
	var ck := "jaw%.3f" % float(opts.get("skull_k", 1.0))
	if _cache.has(ck):
		return _cache[ck]
	var xf := _xf(opts)
	var k := xf.basis.get_scale().x
	var b := K.Bag.new()
	b.use(SKF.rigid("head"))
	# ---- the centreline in plan (x >= 0 side): under the teeth along their arch, then a curve back to the hinge
	var lower_ss: Array = _tooth_s(true)
	var s_end: float = float(lower_ss[-1]) + float(LOWER[-1][1]) * 0.5 + 0.003
	var line := []
	var n_arch := 24
	for i in n_arch + 1:
		var a: Array = _arch(s_end * i / n_arch, true)
		line.append(Vector2((a[0] as Vector3).x, (a[0] as Vector3).z))
	# behind the teeth the centreline swings out (the ramus stands outside the molars and the hollow under the cheek arch),
	# then runs back to the condyle
	var back := [Vector3((line[-1] as Vector2).x, 0.0, (line[-1] as Vector2).y)]
	for q: Vector2 in [Vector2(0.0625, 0.037), Vector2(0.0745, 0.022), Vector2(0.083, 0.005), Vector2(0.0875, -0.013), Vector2(0.089, -0.03), Vector2(0.089, -0.044)]:
		back.append(Vector3(q.x, 0.0, q.y))
	var bp := K.spline(back, 24)
	for i in range(1, bp.size()):
		line.append(Vector2((bp[i] as Vector3).x, (bp[i] as Vector3).z))
	var cum := [0.0]
	for i in range(1, line.size()):
		cum.append(float(cum[-1]) + (line[i] as Vector2).distance_to(line[i - 1]))
	var d_m: float = cum[n_arch]               # the end of the tooth row
	var D: float = cum[-1]                       # the back of the condyle's neck
	var at := func(d: float) -> Array:           # [plan point, plan tangent]
		var i := 0
		while i < line.size() - 2 and float(cum[i + 1]) < d:
			i += 1
		var f := clampf((d - float(cum[i])) / maxf(float(cum[i + 1]) - float(cum[i]), 1e-6), 0.0, 1.0)
		return [(line[i] as Vector2).lerp(line[i + 1], f), ((line[i + 1] as Vector2) - (line[i] as Vector2)).normalized()]
	# ---- the side outline: the landmarks along it
	var d_c := D - 0.032                         # the coronoid's tip
	var d_n := D - 0.0165                        # the bottom of the notch
	var d_a := maxf(d_m + 0.006, d_c - 0.034)    # where the ramus's front edge leaves the body
	var d_g := D - 0.046                         # the angle
	var crest := func(d: float) -> float: return 1.9992 + 0.0022 * smoothstep(0.0, d_m, d)
	var top := func(d: float) -> float:
		if d <= d_a:
			return crest.call(d)
		return K.curve([[d_a, crest.call(d_a)], [d_a + 0.012, 2.024], [d_c - 0.006, 2.064], [d_c, 2.0705], [d_c + 0.0045, 2.066],
				[d_n, 2.0495], [D - 0.0075, 2.07], [D - 0.003, 2.0815], [D, 2.081]], d)
	var border_t := [[0.0, 1.9525], [0.03, 1.9585], [d_m, 1.9655], [d_g - 0.014, 1.9755], [d_g, 1.9745], [d_g + 0.02, 1.98]]
	var border := func(d: float) -> float: return K.curve(border_t, d)
	var bottom := func(d: float) -> float:
		var bb: float = border.call(d)
		var pp: float = 1.9745 + (d - d_g) * (2.078 - 1.9745) / (D - d_g)   # the ramus's back edge
		var kk := 0.0075                                                    # (the angle rounded)
		var hh := clampf(0.5 + 0.5 * (pp - bb) / kk, 0.0, 1.0)
		return lerpf(bb, pp, hh) + kk * hh * (1.0 - hh)
	# ---- how thick, side to side (half), at d and height y; and how far the outer face stands out besides
	var thick := func(d: float, y: float, yb: float) -> float:
		var cr: float = crest.call(d)
		var vb := clampf((y - yb) / maxf(cr - yb, 1e-4), 0.0, 1.0)
		var tb := K.curve([[0.0, 0.0088], [0.035, 0.0078], [d_m, 0.0088], [d_g, 0.0056]], d)
		var tt := lerpf(0.0042, 0.006, smoothstep(0.02, d_m, d)) * (1.0 - 0.35 * smoothstep(d_m, d_a + 0.01, d))
		var t_body := lerpf(tb, tt, pow(vb, 0.9))
		var t_ram := 0.003 + 0.0016 * smoothstep(D - 0.013, D - 0.003, d) * smoothstep(2.052, 2.07, y) \
				+ 0.0013 * (1.0 - smoothstep(0.0, 0.012, y - yb))
		var w := smoothstep(d_m - 0.004, d_a + 0.006, d) * maxf(smoothstep(cr, cr + 0.016, y), smoothstep(d_g - 0.024, d_g + 0.004, d))
		return lerpf(t_body, t_ram, w)
	var outer := func(d: float, y: float, yb: float) -> float:
		var v := y - yb
		# the mental protuberance: low on the chin's front, a soft triangle
		var o := 0.0034 * _g(d, 0.013) * _g(v - 0.011, 0.009)
		# a shallow hollow above it, under the front teeth
		o -= 0.0011 * _g(d, 0.016) * _g(v - 0.03, 0.007)
		# the oblique ridge: from the ramus's front edge down and forward onto the body
		var qa := Vector2(d_a + 0.004, 2.006)
		var qb := Vector2(d_m - 0.024, 1.976)
		var pq := Vector2(d, y)
		var tq := clampf((pq - qa).dot(qb - qa) / (qb - qa).length_squared(), 0.0, 1.0)
		o += 0.0013 * _g(pq.distance_to(qa.lerp(qb, tq)), 0.0032)
		# the angle turned out a little
		o += 0.0022 * _g(d - d_g - 0.004, 0.012) * _g(v - 0.006, 0.011)
		return o
	# ---- the samples along it (both sides through the chin), denser over the ramus
	var ds := []
	for i in 22:
		ds.append(d_a * float(i) / 22.0)
	for i in 31:
		var t := float(i) / 30.0
		ds.append(lerpf(d_a, D, 1.0 - pow(1.0 - t, 1.35)))
	var all := []
	for i in range(ds.size() - 1, 0, -1):
		all.append(-float(ds[i]))
	all.append_array(ds)
	var sides := 12
	var base: int = b.v.size()
	var mids := []
	b.group()
	for dd: float in all:
		var d := absf(dd)
		var sx := signf(dd) if dd != 0.0 else 1.0
		var pl: Array = at.call(d)
		var c2: Vector2 = pl[0]
		var t2: Vector2 = pl[1]
		var outv := Vector3(-t2.y, 0.0, t2.x)
		var yb: float = bottom.call(d)
		var yt: float = maxf(top.call(d), yb + 0.0006)
		mids.append(xf * Vector3(c2.x * sx, (yb + yt) * 0.5, c2.y))
		for j in sides:
			var a := TAU * (j + 0.5) / sides
			var vy := -cos(a)
			var sa := sin(a)
			var y := lerpf(yb, yt, vy * 0.5 + 0.5)
			var lat: float = thick.call(d, y, yb)
			if sa > 0.0:
				lat += outer.call(d, y, yb)
			var p := Vector3(c2.x, y, c2.y) + outv * signf(sa) * pow(absf(sa), 0.6) * lat
			# the paint: the tongue side and the underside in shade; the chin's knob, the angle and the condyle stand out
			var lit := 1.0 if sa > 0.0 else 0.62
			lit *= lerpf(0.78, 1.0, smoothstep(-0.95, -0.6, vy))
			var prom := 0.2 + 0.5 * _g(d, 0.014) * smoothstep(0.3, -0.5, vy) * maxf(sa, 0.0) + 0.4 * _g(d - d_g, 0.012) * smoothstep(0.0, -0.7, vy)
			b.paint(Color(lit, clampf(prom, 0.0, 1.0), 0.0, 1.0), P_BONE)
			b.add(xf * Vector3(p.x * sx, p.y, p.z))
	for i in all.size() - 1:
		for j in sides:
			var j2 := (j + 1) % sides
			var a0 := base + i * sides + j
			var a1 := base + i * sides + j2
			var a2 := base + (i + 1) * sides + j2
			var a3 := base + (i + 1) * sides + j
			var o: Vector3 = b.v[a0] - (mids[i] as Vector3)
			b.tri(a0, a1, a2, o)
			b.tri(a0, a2, a3, o)
	b.paint(Color(1.0, 0.4, 0.0, 1.0), P_BONE)
	for sx: float in [-1.0, 1.0]:
		# the condyle: wide side to side, on the hinge, in its socket in front of the ear
		SKF.knob(b, xf * (Vector3(0.089, HINGE.y, HINGE.z) * Vector3(sx, 1, 1)), Vector3(0.0115, 0.0068, 0.0082) * k, Basis(), 5, 10)
	_teeth(b, xf, true)
	_cache[ck] = b.commit_rigid()
	return _cache[ck]


# The bone's material: the skin slot recolours it ("" = SKF's bone white); the Minion's skull, its jaw and teeth, and
# SKF's bones under it (they are painted the same way: part ids and COLOR.r as SKF's).
static func bone_material(skin_hex := "", o := OPTS) -> ShaderMaterial:
	var bone := Color(skin_hex) if skin_hex != "" else Color(SKF.BONE_WHITE)
	var ec := eye_c()
	var e := SKF.EYE_DEMON
	return K.material("tall_skel_minion_bone", "shader_type spatial;\nrender_mode diffuse_burley;\n" + MSKULL_SHADER,
			{"bone_col": bone, "eye_col": Vector3(e.r, e.g, e.b), "eye_c": ec, "eye_r": EYE_R,
			"skull_k": _xf(o).basis.get_scale().x, "skull_base": SKF.SKULL_BASE, "crack": float(o.get("crack", 0.0))})


# ---------------------------------------------------------------- the head: the crest down the back of the skull

static func crest_mesh() -> ArrayMesh:
	if _cache.has("crest"):
		return _cache["crest"]
	var b := K.Bag.new()
	b.use(SKF.rigid("head"))
	# [skull height (tables), length, root radius]: biggest in the middle, standing up and a little back like a mohawk, so a
	# row of teeth shows from behind (raked straight back they were dots seen from there)
	for s: Array in [[2.352, 0.05, 0.0125], [2.312, 0.068, 0.0155], [2.262, 0.076, 0.017], [2.205, 0.066, 0.015], [2.148, 0.048, 0.012]]:
		var on: Array = skull_surface(PI - 0.0005, s[0])
		var p: Vector3 = on[0]
		var n: Vector3 = on[1]
		var dir := (n * 0.7 + Vector3(0.0, 0.62, -0.2)).normalized()
		_spike(b, p, n, dir, s[1], s[2], true, 0.8)
	_cache["crest"] = b.commit_rigid()
	return _cache["crest"]


# ---------------------------------------------------------------- the upper body's gear

static func upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	_shawl(b)
	_spine_spikes(b)
	for side: float in [-1.0, 1.0]:
		_wristband(b, side)
	_cache["upper"] = b.commit()
	return _cache["upper"]


# The shawl's collar: a ring round the neck lying on the collarbones in front and well behind the neck's knobs.
static func _collar_pt(th: float) -> Vector3:
	var c := cos(th)
	var rz := 0.09 if c > 0.0 else 0.11
	return Vector3(sin(th) * 0.088, 1.872 - 0.01 * c, -0.015 + c * rz)


# Where the shawl leaves the shoulders and starts to hang (th round from the front): over the top of each shoulder, just
# clear of the collarbones and the point of the shoulder, lower in front.
static func _ridge(th: float) -> Vector3:
	var s := sin(th)
	return Vector3(s * 0.25, 1.852 + 0.037 * s * s, -0.012 + cos(th) * 0.126)


# The hem's height at th (u: 0..1 across the shawl): a long point down the front, only a lip over the shoulders; ragged.
static func _hem_y(th: float, u: float) -> float:
	var a := absf(th)
	var r := _ridge(th)
	var base := lerpf(1.645, r.y - 0.01, smoothstep(0.0, 1.45, a))
	var z := u * 9.0
	var tooth := absf(z - floorf(z) - 0.5) * 2.0
	var y := base + ((tooth - 0.5) * 0.022 + 0.005 * sin(u * 23.0)) * lerpf(1.0, 0.35, smoothstep(1.0, 1.6, a))
	return minf(y, r.y - 0.007)


# A point pushed out of the ribcage (SKF.cage, `off` outside it) if it is inside.
static func _clear_cage(p: Vector3, off: float) -> Vector3:
	if p.y > 1.88 or p.y < 1.45:
		return p
	var c: Array = SKF.cage(p.y)
	var w: float = float(c[0]) + off
	var zm: float = (float(c[1]) + float(c[2])) * 0.5
	var rz: float = (float(c[1]) - float(c[2])) * 0.5 + off
	var e := pow(p.x / w, 2.0) + pow((p.z - zm) / rz, 2.0)
	if e >= 1.0:
		return p
	var k := 1.0 / sqrt(maxf(e, 1e-4))
	return Vector3(p.x * k, p.y, zm + (p.z - zm) * k)


# The scorched rag shawl: from a rolled collar round the neck over the shoulders, hanging to a ragged point down the
# front of the ribs (the brand on it), only a lip over the shoulders, nothing behind but the collar and its knot (the
# wings come out under it). On the chest.
static func _shawl(b) -> void:
	b.use(SKF.rigid("chest"))
	var nc := 33
	var nr := 15
	var rows := []
	for i in nr:
		var row := []
		for j in nc:
			var u := float(j) / (nc - 1)
			var th := lerpf(-SHAWL_TH, SHAWL_TH, u)
			var cp := _collar_pt(th)
			var rp := _ridge(th)
			var radial := Vector3(sin(th), 0.0, cos(th))
			var p: Vector3
			# (from the collar it sags a little onto the collarbones, then rolls softly over the shoulder's edge, no
			# shelf: the first try was a flat tray round the neck)
			if i == 0:
				p = cp + radial * 0.006 - Vector3(0, 0.006, 0)
			elif i == 1:
				p = cp.lerp(rp, 0.45) + radial * 0.004 - Vector3(0, 0.002, 0)
			elif i == 2:
				p = rp - radial * 0.01 + Vector3(0, 0.002, 0)
			else:
				var t := float(i - 3) / (nr - 4)
				var y := lerpf(rp.y - 0.005, _hem_y(th, u), t)
				# (hanging a little out from where it leaves the shoulder, in soft folds that deepen toward the hem,
				# pushed clear of the ribs; over the shoulders it only just turns down, lying on the shoulder's point)
				var drop := rp.y - y
				var roll := 0.002 + 0.004 * smoothstep(0.0, 0.25, t)
				var fold := 0.0065 * sin(th * 10.0 + 0.6) * pow(t, 0.8) * (1.0 - smoothstep(1.1, 1.5, absf(th)))
				var q := Vector3(rp.x + sin(th) * (drop * 0.05 + roll + fold), y, rp.z + cos(th) * (drop * 0.1 + roll + fold))
				p = _clear_cage(q, 0.016)
			row.append(p)
		rows.append(row)
	var out := func(p: Vector3) -> Vector3: return Vector3(p.x, (p.y - 1.78) * 1.5, p.z + 0.01)
	_pp(b, "rag", M_SHAWL)
	_shell(b, rows, out, 0.0042)
	# the rolled collar, and the knot at the nape with its two short ends
	_pp(b, "rag", M_RAG)
	var ring := []
	for k in 30:
		var th := TAU * k / 30.0
		ring.append(_collar_pt(th) + Vector3(0, 0.003, 0))
	# (a lumpy, twisted roll of rag, not a smooth ring)
	_loop(b, ring, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.25, p.z + 0.015), 0.0105, 0.0135, 8, true, 0.85,
			func(i: int, a: float) -> float: return (1.0 + 0.13 * sin(a * 2.0 + i * 1.3)) * (1.0 + 0.09 * sin(i * 2.1)))
	var kn := _collar_pt(PI) + Vector3(0, 0.004, -0.01)
	SKF.knob(b, kn, Vector3(0.019, 0.016, 0.013), Basis(), 5, 8, 0.8)
	for sx: float in [-1.0, 1.0]:
		var pts := [kn + Vector3(0.006 * sx, -0.008, -0.004), kn + Vector3(0.014 * sx, -0.028, -0.011), kn + Vector3(0.019 * sx, -0.047, -0.014)]
		SKF.shaft(b, pts, Vector3.BACK, func(t: float) -> float: return lerpf(0.0085, 0.0055, t), 6, 0.45, 5)


# Charred spikes on the knobs down the small of its back (on the spine), below the wings.
static func _spine_spikes(b) -> void:
	b.use(SKF.rigid("spine"))
	var bulk: float = OPTS["bulk"]
	# [the vertebra's middle y, its height, its radius] (SKF.upper_mesh's column)
	for v: Array in [[1.379, 0.033, 0.0284], [1.461, 0.033, 0.0268], [1.5486, 0.034, 0.0241], [1.6458, 0.034, 0.0233]]:
		var yc: float = v[0]
		var r: float = float(v[2]) * bulk
		var back := Vector3(0, yc, SKF.spine_z(yc) - r * 0.6)
		var tip := back + Vector3(0, -float(v[1]) * 0.55, -r * 0.55 - 0.024)
		var n := (tip - back).normalized()
		_spike(b, tip - n * 0.002, n, (n + Vector3(0, 0.25, -0.7)).normalized(), 0.046 if yc < 1.5 else 0.04, 0.0105, false)


# A studded iron wristband round the forearm just above the wrist (on the forearm).
static func _wristband(b, side: float) -> void:
	var m := Vector3(side, 1, 1)
	var s := ".l" if side > 0 else ".r"
	b.use(SKF.rigid("lowerarm" + s))
	var c := Vector3(0.93 * side, 1.8213, -0.002)
	var ring := []
	for k in 16:
		var a := TAU * k / 16.0
		ring.append(c + Vector3(0, cos(a) * 0.0205, sin(a) * 0.0345))
	var nrm := func(p: Vector3) -> Vector3: return Vector3(0, (p.y - c.y) / 0.0205, (p.z - c.z) / 0.0345)
	_pp(b, "iron", M_IRON)
	_loop(b, ring, nrm, 0.0045, 0.016, 6, true, 0.6)
	_pp(b, "rust", M_RUST)
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		var on := c + Vector3(0, cos(a) * 0.0255, sin(a) * 0.0395)
		for dx: float in [-0.008, 0.008]:
			SKF.knob(b, on + Vector3(dx, 0, 0) * m, Vector3.ONE * 0.0036, Basis(), 3, 5)


# ---------------------------------------------------------------- the lower body's gear

static func lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	_rope_belt(b)
	_loincloth(b)
	_spade(b)
	_ankle_cuff(b)
	for side: float in [-1.0, 1.0]:
		_talons(b, side)
	_cache["lower"] = b.commit()
	return _cache["lower"]


# The rope belt's line round the hips: over the hip bones' crests, lower in front.
static func _belt_pt(ang: float, off := 0.0) -> Vector3:
	var c := cos(ang)
	var rz := 0.118 if c > 0.0 else 0.128
	return Vector3(sin(ang) * (0.212 + off), 1.236 - 0.02 * c, -0.004 + c * (rz + off))


# A three-strand rope round the hips, knotted at the front left, its two ends hanging (they swing with the left thigh).
static func _rope_belt(b) -> void:
	b.use(SKF.rigid("hips"))
	_pp(b, "rope", M_ROPE)
	var n := 132
	var turns := 26.0
	for k in 3:
		var pts := []
		var ups := []
		for i in n:
			var ang := TAU * i / n
			var p := _belt_pt(ang)
			var t := (_belt_pt(ang + 0.01) - _belt_pt(ang - 0.01)).normalized()
			var o := Vector3(p.x, 0.0, p.z + 0.004).normalized()
			o = (o - t * o.dot(t)).normalized()
			var w := t.cross(o)
			var psi := ang * turns + TAU * k / 3.0
			var off := o * cos(psi) + w * sin(psi)
			pts.append(p + off * 0.0045)
			ups.append(off)
		_tube(b, pts, ups, 0.0043, 5, true)
	# the knot, and its two ends
	var ka := 0.62
	var kp := _belt_pt(ka, 0.006)
	SKF.knob(b, kp, Vector3(0.016, 0.015, 0.012), Basis(Vector3.UP, ka), 5, 8, 0.8)
	b.use(func(p: Vector3) -> Dictionary:
		var t := clampf((1.22 - p.y) / 0.08, 0.0, 1.0)
		t = t * t * (3.0 - 2.0 * t) * 0.85
		return {"hips": 1.0 - t, "upperleg.l": t})
	var out := Vector3(sin(ka), 0, cos(ka))
	for e in 2:
		var dx := -0.008 if e == 0 else 0.009
		var ln := 0.07 if e == 0 else 0.055
		var side := Vector3(cos(ka), 0, -sin(ka))
		var pts := [kp + side * dx * 0.5 + out * 0.004, kp + side * dx + out * 0.009 + Vector3(0, -ln * 0.45, 0),
				kp + side * dx * 1.3 + out * 0.01 + Vector3(0, -ln, 0)]
		SKF.shaft(b, pts, Vector3.UP, func(t: float) -> float: return 0.0068 * (1.0 + 0.25 * smoothstep(0.85, 1.0, t)), 6, 1.0, 6)


# The scrappy loin cloth: a flap in front and two behind (split round the tail), tucked up under the rope, ragged and
# smouldering at the hem. Hips at the top, both thighs evenly toward the hem (a stride's swing cancels out).
static func _loincloth(b) -> void:
	b.use(func(p: Vector3) -> Dictionary:
		var t := clampf((1.205 - p.y) / 0.2, 0.0, 1.0)
		t = t * t * (3.0 - 2.0 * t) * 0.9
		return {"hips": 1.0 - t, "upperleg.l": t * 0.5, "upperleg.r": t * 0.5})
	_pp(b, "rag", M_RAG)
	# [front/back, middle x, half width inside, half width outside (grows down), top y, top z, hem length]
	for f: Array in [[1.0, 0.0, 0.074, 0.074, 1.206, 0.108, 0.17], [-1.0, 0.07, 0.034, 0.044, 1.246, -0.128, 0.15],
			[-1.0, -0.07, 0.034, 0.044, 1.246, -0.128, 0.155]]:
		var fb: float = f[0]
		var xm: float = f[1]
		var rows := []
		var nc := 9 if fb > 0.0 else 6
		var nr := 8
		for i in nr + 1:
			var v := float(i) / nr
			var row := []
			for j in nc + 1:
				var u := float(j) / nc
				# (the inner edge of a back flap stays put, clear of the tail; the outer edge flares)
				var x: float
				if fb > 0.0:
					x = (u * 2.0 - 1.0) * (float(f[2]) + 0.02 * v)
				else:
					var sx := signf(xm)
					var lo: float = -float(f[2])
					var hi: float = float(f[3]) + 0.016 * v
					x = xm + sx * lerpf(lo, hi, u)
				var z := u * (5.5 if fb > 0.0 else 3.5) + xm * 20.0
				var tooth := absf(z - floorf(z) - 0.5) * 2.0
				var length: float = float(f[6]) + 0.05 * tooth + 0.012 * sin(u * 13.0 + xm * 40.0)
				var y: float = float(f[4]) - v * length
				var bulge := 0.01 * (1.0 - pow(u * 2.0 - 1.0, 2.0)) + 0.004 * sin(u * TAU * 1.5 + v * 2.5)
				row.append(Vector3(x, y, float(f[5]) + (0.016 * v + bulge) * fb))
			rows.append(row)
		_shell(b, rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, fb), 0.0045)


# The point the tail ends at, and the way it is heading there.
static func _tail_end() -> Array:
	var path := K.spline(TAIL, 60)
	var e: Vector3 = path[-1]
	return [e, (e - (path[-4] as Vector3)).normalized()]


# The tail: a string of little vertebrae from the bottom of the sacrum, curling up behind it, threaded on cartilage. In
# the bone's material (it recolours with the rest); on the hips.
static func tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	b.use(SKF.rigid("hips"))
	var path := K.spline(TAIL, 60)
	var cum := [0.0]
	for i in range(1, path.size()):
		cum.append(float(cum[-1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	var total: float = cum[-1]
	b.paint(Color(0.92, 1, 1, 0), SKF.P_CART)
	SKF.shaft(b, path, Vector3.RIGHT, func(t: float) -> float: return lerpf(0.0072, 0.004, t), 6, 1.0, 40)
	b.paint(Color(1, 1, 1, 0), SKF.P_BONE)
	var beads := 18
	var k := 0
	for bi in beads:
		var at := total * (bi + 0.5) / beads
		while k < path.size() - 2 and float(cum[k + 1]) < at:
			k += 1
		var f := (at - float(cum[k])) / maxf(float(cum[k + 1]) - float(cum[k]), 1e-5)
		var c := (path[k] as Vector3).lerp(path[k + 1], f)
		var d := ((path[k + 1] as Vector3) - (path[k] as Vector3)).normalized()
		var t := float(bi) / (beads - 1)
		var r := lerpf(0.0178, 0.0084, t)
		var basis := Basis.looking_at(-d, Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.UP)
		# (a spool: waisted, knobbly at each end)
		SKF.knob(b, c, Vector3(r, r * 0.92, total / beads * 0.56), basis, 5, 8, 0.85)
		if bi < beads - 4:
			# a little knob on its back, as on the spine's
			SKF.knob(b, c + basis * Vector3(0, -r * 0.9, 0), Vector3(r * 0.32, r * 0.42, r * 0.36), basis, 3, 5)
	_cache["tail"] = b.commit()
	return _cache["tail"]


# The tail's spade: a flat heart-shaped blade on the end of it, its face to the back (seen as it runs away), molten in
# the middle with a charred rim (on the hips, with the tail).
static func _spade(b) -> void:
	b.use(SKF.rigid("hips"))
	var te := _tail_end()
	var e: Vector3 = te[0]
	var d: Vector3 = te[1]
	var across := (Vector3.RIGHT - d * d.x).normalized()
	var nrm := across.cross(d).normalized()
	if nrm.z > 0.0:
		nrm = -nrm
	# its outline (u across, v along from the tail's end), one side, from the stem round the lobe to the point
	var half := [Vector2(0.006, -0.004), Vector2(0.016, -0.014), Vector2(0.03, -0.014), Vector2(0.04, -0.002), Vector2(0.041, 0.014),
			Vector2(0.034, 0.032), Vector2(0.023, 0.05), Vector2(0.011, 0.068), Vector2(0.0, 0.084)]
	var outline := []
	for q: Vector2 in half:
		outline.append(q)
	for i in range(half.size() - 2, -1, -1):
		outline.append(Vector2(-(half[i] as Vector2).x, (half[i] as Vector2).y))
	var n := outline.size()
	var c := e + d * 0.026 * SPADE_K
	var ss := [0.0, 0.38, 0.68, 0.87, 1.0]
	_pp(b, "char", M_SPADE)
	b.group()
	var rings := []        # [front ring indices, back ring indices] per s
	for s: float in ss:
		var fr := []
		var bk := []
		var th := 0.0095 * (1.0 - s * s) + 0.0024
		for q: Vector2 in outline:
			var p := e + (across * q.x + d * q.y) * SPADE_K
			var pp := c + (p - c) * s
			fr.append(b.add(pp + nrm * th * 0.5, Vector2(s, 0)))
			bk.append(b.add(pp - nrm * th * 0.5, Vector2(s, 0)))
			if s == 0.0:
				break
		rings.append([fr, bk])
	for ri in range(1, ss.size()):
		for face in 2:
			var a: Array = rings[ri - 1][face]
			var bb: Array = rings[ri][face]
			var o := nrm if face == 0 else -nrm
			for j in n:
				var j2 := (j + 1) % n
				if a.size() == 1:
					b.tri(a[0], bb[j], bb[j2], o)
				else:
					b.tri(a[j], bb[j], bb[j2], o)
					b.tri(a[j], bb[j2], a[j2], o)
	# the rim, joining the two faces
	b.group()
	var fo: Array = rings[-1][0]
	var bo: Array = rings[-1][1]
	for j in n:
		var j2 := (j + 1) % n
		var o: Vector3 = (b.v[fo[j]] + b.v[fo[j2]]) * 0.5 - c
		b.tri(fo[j], fo[j2], bo[j2], o)
		b.tri(fo[j], bo[j2], bo[j], o)


# An iron cuff round the left ankle (on the shin) with a broken chain of three links hanging off its outside: it got away.
static func _ankle_cuff(b) -> void:
	b.use(SKF.rigid("lowerleg.l"))
	var c := Vector3(0.1525, 0.236, -0.046)
	var ring := []
	for k in 18:
		var a := TAU * k / 18.0
		ring.append(c + Vector3(cos(a) * 0.041, 0.0015 * sin(a * 3.0), sin(a) * 0.031))
	var nrm := func(p: Vector3) -> Vector3: return Vector3((p.x - c.x) / 0.041, 0, (p.z - c.z) / 0.031)
	_pp(b, "rust", M_RUST)
	_loop(b, ring, nrm, 0.0055, 0.014, 6, true, 0.55)
	_pp(b, "iron", M_IRON)
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		SKF.knob(b, c + Vector3(cos(a) * 0.0475, 0, sin(a) * 0.0375), Vector3.ONE * 0.0036, Basis(), 3, 5)
	# the chain: a loop on the cuff's outside, three links down and a little back, the last one snapped open
	var top := c + Vector3(0.047, -0.004, -0.008)
	for li in 3:
		var mid := top + Vector3(0.004 + li * 0.002, -0.012 - li * 0.0175, -0.003 - li * 0.004)
		var along := Vector3(0.1, -1.0, -0.2).normalized()
		var across := Vector3.BACK if li % 2 == 0 else Vector3.RIGHT
		across = (across - along * across.dot(along)).normalized()
		var pts := []
		var broken := li == 2
		var steps := 10
		for k in steps:
			var ang := (lerpf(0.75, TAU - 0.75, float(k) / (steps - 1)) if broken else TAU * k / steps) - PI * 0.5
			pts.append(mid + along * sin(ang) * 0.0105 + across * cos(ang) * 0.006)
		var axis := along.cross(across).normalized()
		_loop(b, pts, func(_q: Vector3) -> Vector3: return axis, 0.0021, 0.0021, 4, not broken)


# Hooked black talons on the tips of the toes (on the toes), clear of the floor.
static func _talons(b, side: float) -> void:
	var m := Vector3(side, 1, 1)
	var s := ".l" if side > 0 else ".r"
	b.use(SKF.rigid("toes" + s))
	_pp(b, "talon", M_TALON)
	var xs := [-0.032, -0.011, 0.01, 0.03]
	for f in 4:
		var x := 0.1453 + float(xs[f]) * 1.3
		var L := 0.07 if f == 0 else 0.058 - f * 0.004
		var tip := Vector3(x, 0.013, 0.076 + L)
		var r := 0.0072 if f == 0 else 0.0058
		var pts := [tip + Vector3(0, 0.001, -0.007), tip + Vector3(0, 0.0028, 0.007), tip + Vector3(0, 0.0, 0.018), tip + Vector3(0, -0.0055, 0.024)]
		SKF.shaft(b, pts.map(func(p: Vector3) -> Vector3: return p * m), Vector3.RIGHT,
				func(t: float) -> float: return r * pow(1.0 - t, 0.9) + 0.0006, 6, 1.0, 6)


# ---------------------------------------------------------------- the gear's shader

const GEAR_SHADER := """
uniform vec2 brand = vec2(0.0, 1.752);
uniform vec2 patch_at = vec2(-0.162, 1.826);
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
vec3 to_linear(vec3 c) { return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(0.04045, c)); }
float is(float p) { return 1.0 - step(0.5, abs(part - p)); }
float aa(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// the brand burned into the shawl: a horned grin (q: from its middle, model units; mirrored left and right)
float brand_d(vec2 q) {
	vec2 a = vec2(abs(q.x), q.y);
	// the grin: a wide crescent, toothed along its top edge
	float grin = max(length(q - vec2(0.0, 0.0)) - 0.04, -(length(q - vec2(0.0, 0.016)) - 0.042));
	float ytop = 0.016 - sqrt(max(0.042 * 0.042 - q.x * q.x, 0.0));
	float gap = abs(fract(q.x / 0.0135 + 0.5) - 0.5) * 0.0135 - 0.0011;
	if (q.y > ytop - 0.0075 && abs(q.x) < 0.033) {
		grin = max(grin, -gap);
	}
	// the eyes: slanted slits, their inner ends lower (a wicked squint)
	vec2 e = a - vec2(0.021, 0.022);
	float ca = cos(-0.45);
	float sa = sin(-0.45);
	e = vec2(ca * e.x - sa * e.y, sa * e.x + ca * e.y);
	float eye = (length(e / vec2(0.012, 0.0042)) - 1.0) * 0.0042;
	// the horns: tapering arcs curling up and out from over the eyes
	vec2 h = a - vec2(0.062, 0.034);
	float ang = atan(h.y, h.x);
	float t = clamp((3.1416 - ang) / 1.35, 0.0, 1.0);
	float horn = abs(length(h) - 0.043) - mix(0.0062, 0.0008, t);
	horn = max(horn, -h.y - 0.002);
	horn = max(horn, (ang < 1.79 && ang > -1.0) ? 0.01 : -1.0);
	return min(min(grin, eye), horn);
}

void fragment() {
	vec3 col = to_linear(vcol.rgb);
	float n1 = n3(rp * 14.0);
	float n2 = n3(rp * 52.0);
	float n4 = n3(rp * 160.0);
	float metal = 0.0;
	float rough = 0.8;
	float spec = 0.5;
	vec3 emit = vec3(0.0);
	float height = 0.0;
	vec3 ember = vec3(1.0, 0.22, 0.03);
	float fl = 0.8 + 0.2 * sin(TIME * 2.7 + rp.y * 60.0) * sin(TIME * 1.6 + rp.x * 45.0);
	if (part < 21.5) {
		// the rags: a coarse weave, faded in patches, scorched darker toward the hem and smouldering at its very edge
		float wv = sin((rp.x + rp.z) * 1100.0) * sin(rp.y * 1100.0);
		col *= 0.8 + 0.22 * n1 + 0.05 * wv;
		col = mix(col, col * vec3(1.3, 1.15, 1.05), smoothstep(0.55, 0.8, n3(rp * 8.0)) * 0.45);
		float hem = UV.y + (n2 - 0.5) * 0.14;
		float scorch = smoothstep(0.66, 0.96, hem);
		col = mix(col, vec3(0.028, 0.016, 0.011), scorch * 0.85);
		float burn = smoothstep(0.93, 1.02, hem) * (0.45 + 0.55 * n3(rp * 90.0 + vec3(0.0, TIME * 0.35, 0.0)));
		emit += ember * burn * 1.5 * fl;
		rough = 0.93;
		spec = 0.3;
		height = wv * 0.0003 + n2 * 0.0009;
		if (is(21.0) > 0.5 && rp.z > 0.02) {
			// a patch sewn on over a hole, in a different rag, with big clumsy stitches across its edge
			vec2 pq = rp.xy - patch_at;
			vec2 bq = abs(pq) - vec2(0.026, 0.02);
			float box = max(bq.x, bq.y) + 0.002 * sin(pq.x * 300.0 + pq.y * 200.0);
			float inside = aa(box);
			col = mix(col, to_linear(vec3(0.38, 0.31, 0.36)) * (0.82 + 0.25 * n1), inside * (1.0 - scorch));
			height += inside * 0.0006;
			float along = bq.x > bq.y ? pq.y : pq.x;
			float st = aa(abs(box) - 0.0042) * aa(abs(fract(along / 0.0085) - 0.5) - 0.13);
			col = mix(col, to_linear(vec3(0.78, 0.7, 0.52)), st);
			height += st * 0.0005;
		}
		if (is(21.0) > 0.5 && rp.z > 0.08) {
			// the brand: burned in, still glowing
			float d = brand_d((rp.xy - brand) / 0.92);
			float core = aa(d);
			float halo = exp(-pow(max(d, 0.0) / 0.006, 2.0));
			col = mix(col * (1.0 - 0.65 * halo), vec3(0.02, 0.008, 0.004), core);
			emit += ember * (core * (2.0 + 1.0 * n2) + halo * 0.3) * fl;
			height -= core * 0.0007;
		}
	}
	if (is(22.0) > 0.5) {
		// rope: fibres along each strand, dirty
		col *= (0.74 + 0.34 * n2) * (0.9 + 0.1 * sin(dot(rp, vec3(820.0, 610.0, 700.0))));
		rough = 0.9;
		spec = 0.35;
		height = n4 * 0.0009;
	}
	if (is(23.0) > 0.5) {
		// old iron: dark, dull, a little grimy
		col *= 0.78 + 0.35 * n1;
		col = mix(col, col * vec3(0.6, 0.5, 0.45), smoothstep(0.5, 0.8, n3(rp * 7.0)) * 0.5);
		metal = 0.42;
		rough = 0.52 + 0.2 * n2;
		height = n4 * 0.0007;
	}
	if (is(24.0) > 0.5) {
		// rust: blotchy, flaking, bare metal rubbed through here and there
		col = mix(col, col * vec3(0.55, 0.45, 0.4), n1) * (0.8 + 0.35 * n4);
		float bare = smoothstep(0.7, 0.85, n3(rp * 9.0 + 1.0));
		col = mix(col, to_linear(vec3(0.42, 0.41, 0.42)), bare * 0.45);
		metal = 0.2 + 0.35 * bare;
		rough = 0.86 - 0.35 * bare;
		height = n4 * 0.0016 + n2 * 0.001;
	}
	if (is(25.0) > 0.5) {
		// char: near black, ashy, ember streaks running along it and smouldering spots
		col *= 0.6 + 0.55 * n1;
		col = mix(col, vec3(0.06, 0.05, 0.045), smoothstep(0.5, 0.75, n2) * 0.5);
		float streak = smoothstep(0.72, 0.8, n3(vec3(rp.x * 90.0, rp.y * 22.0, rp.z * 90.0)));
		float sp = max(smoothstep(0.76, 0.84, n3(rp * 38.0)) * smoothstep(0.45, 0.65, n3(rp * 7.0 + 4.0)), streak * 0.8);
		emit += ember * sp * 2.0 * fl;
		col = mix(col, vec3(0.3, 0.08, 0.02), sp);
		rough = 0.85;
		height = n4 * 0.002 - sp * 0.001;
	}
	if (is(26.0) > 0.5) {
		// talons: glossy black horn, faintly banded
		col *= 0.8 + 0.3 * n1 + 0.1 * sin(rp.z * 700.0);
		rough = 0.28;
		spec = 0.6;
		height = sin(rp.z * 700.0) * 0.0002;
	}
	if (is(27.0) > 0.5) {
		// the spade: a charred rim, molten in the middle with darker crust floating on it
		float s = UV.x;
		float core = 1.0 - smoothstep(0.55, 0.78, s + (n2 - 0.5) * 0.12);
		float crust = smoothstep(0.55, 0.75, n3(rp * 70.0 + vec3(0.0, TIME * 0.15, 0.0)));
		col *= 0.6 + 0.5 * n1;
		col = mix(col, vec3(0.06, 0.02, 0.01), core);
		emit += ember * core * (2.6 * (1.0 - crust * 0.75) + 0.4) * fl;
		emit += ember * smoothstep(0.8, 0.88, n3(rp * 38.0)) * (1.0 - core) * 1.4 * fl;
		rough = mix(0.85, 0.5, core);
		height = n4 * 0.0015 * (1.0 - core) + crust * core * 0.0006;
	}
	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = emit;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
"""


# ---------------------------------------------------------------- the bone's shader (the skull, the jaw, SKF's bones)
# Old bone: a warm mottle, yellowed and browned in big soft patches, pitted, polished pale where it stands out (COLOR.g on
# the skull), grime settled in every hollow (COLOR.r: 1 open .. 0 deep), along the teeth's bone edge (COLOR.b) and run
# down in streaks under the orbits and nose; the cranium's sutures and the glowing crack over its left brow. Teeth:
# ivory, yellowing to the neck, a dark line where enamel meets root, the root above it brown, the biting edge a little
# see-through, fine crazing, a cavity in some (COLOR.a). The eyes: SKF's embers. COLOR.a 1 marks this file's bone
# (its channels as above); SKF's meshes (COLOR.a 0) paint as plain old bone. Integer-hash noise.
const MSKULL_SHADER := """
uniform vec3 bone_col : source_color = vec3(0.93, 0.89, 0.79);
uniform vec3 eye_col = vec3(1.0, 0.3, 0.06);     // (sRGB, made linear below)
uniform vec3 eye_c = vec3(0.056, 2.151, 0.09);   // the left eye's centre (in the skull's tables)
uniform float eye_r = 0.021;
uniform float skull_k = 1.21;                    // the skull's size: scaled about skull_base
uniform vec3 skull_base = vec3(0.0, 1.99, -0.03);
uniform float crack = 0.0;
varying vec3 rp;
varying vec3 sp;
varying float part;
varying vec4 vc;

void vertex() {
	rp = CUSTOM0.xyz;
	sp = skull_base + (rp - skull_base) / skull_k;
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
vec3 to_linear(vec3 c) { return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(0.04045, c)); }
float aa(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// the eye's ember (as SKF's): white-hot in the middle, an iris ring with streaks, a slit pupil, the fire moving in it
vec3 ember_eye(vec2 q, vec3 at) {
	float g = clamp(length(q), 0.0, 1.0);
	float fl = n3(at * 45.0 + vec3(0.0, -TIME * 1.3, TIME * 0.4)) * 0.6 + n3(at * 110.0 + vec3(TIME * 0.8)) * 0.4;
	vec3 mid = eye_col;
	vec3 hot = mix(mid, vec3(1.0, 0.95, 0.75), 0.75);
	vec3 deep = mid * vec3(0.55, 0.2, 0.15);
	float k = smoothstep(1.0, 0.2, g + (fl - 0.5) * 0.35);
	vec3 e = mix(deep, mid, k);
	e = mix(e, hot, smoothstep(0.42, 0.05, g + (fl - 0.5) * 0.15));
	float ring = smoothstep(0.62, 0.7, g) * (1.0 - smoothstep(0.84, 0.95, g));
	e *= 1.0 - 0.45 * ring;
	float streak = 0.75 + 0.25 * sin(atan(q.y, q.x) * 14.0 + fl * 3.0);
	e *= mix(1.0, streak, smoothstep(0.25, 0.6, g));
	float slit = 1.0 - smoothstep(0.07, 0.13, abs(q.x) / max(0.15, 1.0 - q.y * q.y));
	e = mix(e, vec3(0.03, 0.0, 0.0), slit * step(abs(q.y), 0.75));
	e *= 1.0 - 0.6 * smoothstep(0.82, 1.0, g);
	return e;
}

// the cracks (zigzag lines round the skull): how far the point at yaw / y round the skull of horizontal radius rad is
float crack_seg(float yaw, float y, float rad, float y0, float y1, float a0, float a1, float zig, float i) {
	float t = clamp((y - y0) / (y1 - y0), 0.0, 1.0);
	float z = y * 48.0 + i * 0.37;
	float a = mix(a0, a1, t) + zig * 2.0 * (abs(fract(z) - 0.5) * 2.0 - 0.5);
	return max(abs(yaw - a) * rad, max(y0 - y, y - y1));
}
float crack_d(vec3 q) {
	float yaw = atan(q.x, q.z + 0.012);
	float rad = length(vec2(q.x, q.z + 0.012));
	float d = crack_seg(yaw, q.y, rad, 2.198, 2.355, 0.36, 0.62, 0.035, 0.0);
	d = min(d, crack_seg(yaw, q.y, rad, 2.262, 2.292, 0.727, 0.507, 0.02, 1.0));
	return min(d, crack_seg(yaw, q.y, rad, 2.25, 2.33, -1.25, -1.0, 0.03, 2.0));
}

void fragment() {
	float near = 1.0 - smoothstep(0.004, 0.02, length(fwidth(rp)));
	float lit = vc.r;
	bool mine = vc.a > 0.5;
	bool skull = abs(part - 4.0) < 0.5;
	vec3 q = (part > 1.5 || mine) ? sp : rp;
	// (worked in colours as seen, turned linear once below; bone_col arrives linear)
	vec3 seen0 = pow(max(bone_col, vec3(0.0)), vec3(1.0 / 2.2)) * vec3(0.97, 0.92, 0.81);
	vec3 col = seen0;
	float m1 = n3(q * 14.0);
	float m2 = n3(q * 55.0);
	float m4 = n3(q * 5.0 + vec3(3.0));
	float rough = 0.6 + 0.12 * m1;
	float spec = 0.42;
	float rim = 0.18;
	vec3 emit = vec3(0.0);
	float height = 0.0;
	vec3 eye_lin = to_linear(eye_col);
	float prom = mine && part < 4.5 ? vc.g : 0.12;
	float gum = (mine && skull) ? vc.b : 0.0;
	if (mine && part < 0.5) {
		// the jaw's bone edge along its teeth
		gum = exp(-pow(abs((q.y - 2.0015) / 0.0035), 2.0)) * smoothstep(0.02, 0.06, q.z);
	}
	vec3 grime = seen0 * vec3(0.5, 0.42, 0.32);
	if (part < 1.5 || skull) {
		// old bone: a warm mottle, yellowed and browned in big soft patches
		col *= 0.86 + 0.17 * m1 + 0.06 * (m2 - 0.5) * near;
		float stain = smoothstep(0.32, 0.8, m4);
		col = mix(col, col * vec3(0.9, 0.8, 0.62), 0.75 * stain);
		col = mix(col, col * vec3(0.84, 0.76, 0.66), 0.5 * smoothstep(0.55, 0.85, n3(q * 30.0 + vec3(7.0))));
		// polished where it stands out: paler, glossier
		col = mix(col, min(col * 1.1 + 0.015, vec3(1.0)), prom * 0.6);
		rough -= 0.2 * prom;
		// grime: grey-brown in every hollow and along the teeth's edge...
		float dirt = (1.0 - lit) * 0.7 + gum * 0.75;
		if (skull) {
			// ...run down in streaks under the eyes and the nose...
			float streak = smoothstep(0.5, 0.85, n3(vec3(q.x * 170.0, q.y * 7.0, q.z * 170.0)));
			float face = smoothstep(0.06, 0.1, q.z) * smoothstep(2.17, 2.13, q.y) * smoothstep(2.03, 2.07, q.y);
			dirt += streak * face * 0.5 * smoothstep(0.075, 0.0, abs(abs(q.x) - 0.045));
			// ...and dustier low down, round the back and under
			dirt += 0.25 * smoothstep(2.12, 2.0, q.y) * m2;
		}
		dirt += 0.16 * smoothstep(0.55, 0.8, n3(q * 22.0 + vec3(5.0)));
		col = mix(col, grime, clamp(dirt, 0.0, 0.85));
		// pits: little dark pocks, thicker in patches
		float pit = smoothstep(0.86, 0.94, n3(q * 300.0)) * smoothstep(0.3, 0.65, n3(q * 8.0 + vec3(1.0)));
		col = mix(col, grime * 0.7, pit * 0.45 * near);
		height -= pit * 0.0005;
		// grain close up
		height += (m2 - 0.5) * 0.00025 + (n3(q * 160.0) - 0.5) * 0.0002;
		if (part > 0.5 && part < 1.5) {
			// cartilage: greyer, glossier
			col = mix(col, seen0 * vec3(0.8, 0.82, 0.84), 0.5);
			rough = 0.38;
			spec = 0.55;
		}
	}
	if (skull) {
		// the cranium's sutures: fine wiggly seams across the crown, down its middle, round the back and over each ear
		vec3 c3 = q - vec3(0.0, 2.2, -0.012);
		float wig = 0.004 * sin(c3.x * 260.0 + 2.0 * sin(c3.x * 90.0)) + 0.002 * sin(c3.x * 610.0);
		float coronal = 1.0 - smoothstep(0.0007, 0.002, abs(c3.z - 0.03 + 0.3 * c3.x * c3.x - wig));
		coronal *= smoothstep(2.215, 2.25, q.y);
		float wig2 = 0.004 * sin(c3.z * 250.0 + 2.0 * sin(c3.z * 80.0)) + 0.002 * sin(c3.z * 640.0);
		float sagittal = (1.0 - smoothstep(0.0007, 0.002, abs(c3.x - wig2))) * step(c3.z, 0.03) * smoothstep(2.29, 2.32, q.y);
		float lam = 1.0 - smoothstep(0.0007, 0.002, abs(c3.z + 0.1 - 0.5 * (q.y - 2.27) + 0.6 * c3.x * c3.x - wig));
		lam *= step(q.y, 2.34) * smoothstep(2.17, 2.21, q.y) * step(c3.z, -0.03);
		float wig3 = 0.0012 * sin(q.z * 300.0 + 2.0 * sin(q.y * 120.0));
		float sq = 1.0 - smoothstep(0.0007, 0.002, abs((length(vec2((q.z + 0.035) / 0.07, (q.y - 2.095) / 0.075)) - 1.0) * 0.07 - wig3));
		sq *= step(2.1, q.y) * smoothstep(0.1, 0.12, abs(q.x));
		float sut = max(max(coronal, sagittal), max(lam, sq));
		col = mix(col, grime * 0.6, 0.6 * sut * near);
		height -= sut * 0.0003;
		if (crack > 0.0) {
			// the crack: a dark gap with the fire inside showing through, the bone scorched round it
			float cd = crack_d(q);
			// (its coverage: a hair-thin line far off glows faint, not a blur the width of a pixel)
			float gap = aa(cd - 0.0014) * clamp(0.0014 / max(fwidth(cd), 1e-5), 0.0, 1.0);
			float halo = exp(-pow(abs(cd / 0.0045), 2.0));
			col = mix(col * (1.0 - 0.35 * halo), col * 0.1, gap);
			float fl = 0.85 + 0.15 * sin(TIME * 2.6 + q.y * 90.0);
			emit += eye_lin * (gap * 2.4 + halo * 0.3) * crack * fl;
			height -= gap * 0.0006;
		}
		// the embers' glow on the orbits' walls
		float od = length(vec2((abs(q.x) - eye_c.x) / 0.042, (q.y - eye_c.y) / 0.038));
		emit += eye_lin * (1.0 - lit) * smoothstep(1.25, 0.45, od) * smoothstep(0.06, 0.1, q.z) * 0.3 * (0.92 + 0.08 * sin(TIME * 3.0));
	}
	col = to_linear(clamp(col, 0.0, 1.0)) * mix(0.12, 1.0, lit);
	if (abs(part - 2.0) < 0.5) {
		// a tooth: ivory (each its own shade), yellowing to the neck, the root above it brown, a dark line between
		float hh = vc.g;
		float seed = vc.b * 37.0;
		vec3 ivory = mix(vec3(0.92, 0.86, 0.7), seen0, 0.3);
		vec3 c = ivory * (0.9 + 0.12 * n3(q * 240.0 + vec3(seed)));
		c *= 0.86 + 0.18 * fract(seed * 0.618);
		// (a few gone darker, tea-brown)
		c = mix(c, c * vec3(0.84, 0.72, 0.5), step(0.68, fract(seed * 1.37 + 0.11)) * 0.7);
		c = mix(c, c * vec3(0.9, 0.79, 0.56), smoothstep(0.85, 0.52, hh) * 0.85);
		float root = smoothstep(0.505, 0.47, hh);
		c = mix(c, ivory * vec3(0.62, 0.47, 0.29), root);
		c = mix(c, ivory * vec3(0.36, 0.27, 0.16), exp(-pow(abs((hh - 0.5) / 0.03), 2.0)) * 0.6);
		c = mix(c, vec3(0.8, 0.83, 0.84), smoothstep(0.9, 1.0, hh) * 0.3);
		float craze = smoothstep(0.88, 0.96, n3(vec3(q.x * 900.0, q.y * 70.0, q.z * 900.0)));
		c *= 1.0 - 0.22 * craze * near;
		if (vc.a > 0.5) {
			float cav = smoothstep(0.58, 0.68, n3(q * 260.0 + vec3(seed))) * smoothstep(0.62, 0.85, hh);
			c = mix(c, vec3(0.1, 0.06, 0.035), cav);
			height -= cav * 0.0004;
		}
		col = to_linear(clamp(c, 0.0, 1.0));
		rough = mix(0.32, 0.75, root);
		spec = 0.55;
		height = craze * -0.0001;
	}
	if (abs(part - 3.0) < 0.5) {
		vec3 e = ember_eye(vec2(abs(q.x) - eye_c.x, q.y - eye_c.y) / eye_r, q);
		col = to_linear(e) * 0.35;
		emit = to_linear(e) * 3.2 * (0.9 + 0.1 * sin(TIME * 3.0 + rp.x * 40.0));
		rough = 0.35;
		spec = 0.6;
		rim = 0.0;
		height = 0.0;
	}
	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
	RIM = rim;
	RIM_TINT = 0.4;
	AO = mix(0.35, 1.0, lit);
	AO_LIGHT_AFFECT = 0.3;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
"""
