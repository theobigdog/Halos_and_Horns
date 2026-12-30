# The tall Skeleton Warrior (round 4, D; Ted, Dec 6: the KayKit characters rebuilt on the tall body): KayKit's
# Skeleton_Warrior drawn out to the tall skeleton figure (tall_skeleton.gd, SKF), keeping who it is: the grey steel helm
# with its crest, nasal and little brown brow horns over a bone face; a maroon scarf; battered armour bits (a dented
# breastplate over the upper ribs, charred spiked pauldrons, a rusty belt with a tiny skull for a buckle, a tattered
# dark red loin cloth, rusty tassets and spiked knee guards, grey greaves and sabatons with the toe bones sticking out);
# a chain with a padlock on its chest; a notched short sword in its right fist and a battered round buckler on its left
# forearm with crossed bones painted on it. Glowing ember cracks in the helm's dome, like KayKit's. Whimsy first: it is
# a goofy, rattly old soldier, not a horror (Ted: "whimsy is just as important as beauty").
#
# The bones are SKF's; everything here is its own mesh in the gear material (GEAR_SHADER), each piece rigid on the one
# bone it would move with (a bracer on the forearm, a knee guard on the thigh, the boot's greave on the shin and its
# sabaton on the foot), so nothing bends where a bone doesn't. Only the loin cloth blends: hips at its top, both thighs
# evenly toward its hem (so a stride leaves it hanging and a crouch lifts it). The helm is a hat: the bare variant
# (tall_skeleton_warrior_bare.gd) shows the skull with KayKit's stapled, glowing crack and a rusty nail in its crown.
# Model space as tall_kit.gd: +Z its front, +X its left. Demons are drawn at 60%.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const SKF = preload("res://scripts/tall/tall_skeleton.gd")
const M = preload("res://scripts/tall/tall_skeleton_minion.gd")   # the skull, its teeth and the bone colouring

const NAME := "TallSkeletonWarrior"
const LABEL := "Skeleton Warrior"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""

# Colours as seen (the shader turns them linear). The KayKit Warrior's grey steel, maroon, rust and dark red.
const PALETTE := {
	"steel": "#777d85", "steel_dark": "#555a61", "blade": "#aab0b7",
	"rust": "#8f4a26", "rust_dark": "#6a3519",
	"leather": "#6e4429", "leather_dark": "#4a2b19",
	"scarf": "#8c1d3c", "loin": "#5e1616",
	"horn": "#7a4422", "char": "#3a2f2b", "iron": "#34302f",
	"wood": "#7b5532", "paint_bone": "#e9dcc0", "paint_red": "#7d1a2a",
}

# Part ids (CUSTOM0.w) in the gear shader.
const G_STEEL := 10.0
const G_RUST := 11.0
const G_LEATHER := 12.0
const G_CLOTH := 13.0
const G_HORN := 14.0
const G_CHAR := 15.0
const G_IRON := 16.0
const G_DOME := 17.0      # the helm's dome: steel with the glowing cracks
const G_BLADE := 18.0
const G_WOOD := 19.0      # the shield's face and back

# The sword's grip in the right fist, at rest: chosen so that in the idle the blade points forward and down
# (tools/_r4d_grip.gd); every animation checked keeps it out of the body.
const GRIP_AT := Vector3(-1.083, 1.8, 0.0)
const GRIP_DIR := Vector3(-0.506, 0.225, 0.833)
const GRIP_R := 0.013
const OPTS := {"grip_r": {"at": GRIP_AT, "dir": GRIP_DIR, "r": GRIP_R}}
const OPTS_BARE := {"grip_r": {"at": GRIP_AT, "dir": GRIP_DIR, "r": GRIP_R}, "crack": 1.0}

# The helm: the skull's own shape grown about HELM_C (skull tables), so it fits like it was made for that head.
const HELM_C := Vector3(0.0, 2.17, -0.008)
const HELM_GROW := 1.1
const BAND := 0.032               # the steel band round its lower edge (tables' height)
const SHIELD_C := Vector3(0.835, 1.886, -0.004)   # the buckler's middle on the left forearm, at rest (its face +Y)
const SHIELD_R := 0.12          # (as drawn; then grown SHIELD_K about its middle)
const SHIELD_K := 1.25          # (the lead, round 4: a quarter bigger, so it reads as a real shield)
const BUCKLE := Vector3(0.0, 1.206, 0.131)        # where the belt's little skull sits

static var _cache := {}


# ---------------------------------------------------------------- the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	add_body(sk, slot, role, skin_hex, true)


# The warrior with its helm on, or bare-headed (the bare variant's add).
static func add_body(sk: Skeleton3D, slot: String, role: String, skin_hex: String, helmet: bool) -> void:
	# the Minion's skull, jaw and teeth, and its old-bone colouring on every bone (Ted, Dec 11: all the skulls alike)
	var o: Dictionary = OPTS if helmet else OPTS_BARE
	if slot == "head":
		M.add_head(sk, role, skin_hex, o)
	else:
		(SKF.add(sk, slot, role, skin_hex, o)["mesh"] as MeshInstance3D).material_override = M.bone_material(skin_hex, o)
	var gm := gear_material()
	match slot:
		"head":
			K.hang(sk, "head", "WarriorHelm" if helmet else "WarriorStaples", helm_mesh() if helmet else staples_mesh(), gm)
		"upper":
			K.put(sk, "WarriorUpper", upper_mesh(), gm)
			K.hang(sk, "hand.r", "WarriorSword", sword_mesh(), gm)
			K.hang(sk, "lowerarm.l", "WarriorShield", shield_mesh(), gm)
		"lower":
			K.put(sk, "WarriorLower", lower_mesh(), gm)
			_buckle(sk, skin_hex)


# The helm's dome (head-bone space): the team horns grow out of the helmet, as on KayKit's Warrior.
static func hull() -> PackedVector3Array:
	return hull_for(true)


static func hull_for(helmet: bool) -> PackedVector3Array:
	if not helmet:
		return M.hull(OPTS_BARE)
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for j in 24:
		var a := TAU * j / 24.0
		for i in 6:
			var y := lerpf(_yb(a) + BAND, SKF.SKULL_TOP, float(i) / 5.0)
			out.append(to_bone * _hp(y, a))
	_cache["hull"] = out
	return out


static func crown(h: PackedVector3Array) -> Node3D:
	return load("res://scripts/characters.gd")._crown("horns", ROLE, false, h)


static func wings(skin := "") -> Node3D:
	var n := SKF.wings(skin, OPTS)
	var bm: ShaderMaterial = M.bone_material(SKF.skin_hex(skin), OPTS)   # (the Minion's old bone, as the rest of it)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).set_surface_override_material(0, bm)
	return n


static func gear_material() -> ShaderMaterial:
	return K.material("tall_skel_warrior_gear", "shader_type spatial;\nrender_mode diffuse_burley;\n" + GEAR_SHADER,
			{"shield_c": SHIELD_C, "shield_k": SHIELD_K})


# ---------------------------------------------------------------- helpers

static func _pp(b, key: String, part: float, lit := 1.0) -> void:
	var c := Color(PALETTE[key])
	c.a = lit
	b.paint(c, part)


# A tube round a loop (or an open line) of points: its section an ellipse (superellipse `e` < 1 squarer) `rn` along
# nrm(p) (the surface's outward direction there) and `rb` across it. Open ends capped.
static func _loop(b, pts: Array, nrm: Callable, rn: float, rb: float, sides := 6, closed := true, e := 1.0) -> void:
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
			b.add(p + nn * SKF._sp(cos(a), e) * rn + bb * SKF._sp(sin(a), e) * rb)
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


# A shell: rows of points (outer), and the same rows `th` in along -out (inner), joined round their edge.
static func _shell(b, rows: Array, out: Callable, th: float, wrap := false) -> void:
	var inner := []
	for row in rows:
		var r2 := []
		for p: Vector3 in row:
			r2.append(p - (out.call(p) as Vector3).normalized() * th)
		inner.append(r2)
	b.group()
	b.grid(rows, out, wrap)
	b.group()
	b.grid(inner, func(p: Vector3) -> Vector3: return -(out.call(p) as Vector3), wrap)
	# the edges: the first and last rows (loops when wrapped), and (if not wrapped) the first and last columns
	var edges := [[rows[0], inner[0], wrap], [rows[-1], inner[-1], wrap]]
	if not wrap:
		edges.append([rows.map(func(r: Array) -> Vector3: return r[0]), inner.map(func(r: Array) -> Vector3: return r[0]), false])
		edges.append([rows.map(func(r: Array) -> Vector3: return r[-1]), inner.map(func(r: Array) -> Vector3: return r[-1]), false])
	var mid_all := _rows_mid(rows)
	for ed in edges:
		var o: Array = ed[0]
		var ii: Array = ed[1]
		b.group()
		var base: int = b.v.size()
		for p: Vector3 in o:
			b.add(p)
		for p: Vector3 in ii:
			b.add(p)
		var n := o.size()
		var cnt := n if ed[2] else n - 1
		for k in cnt:
			var k2 := (k + 1) % n
			var mid: Vector3 = ((o[k] as Vector3) + (ii[k2] as Vector3)) * 0.5
			# (the edge strip faces away from the shell's middle row)
			var away: Vector3 = mid - mid_all
			b.tri(base + k, base + k2, base + n + k2, away)
			b.tri(base + k, base + n + k2, base + n + k, away)


static func _rows_mid(rows: Array) -> Vector3:
	var c := Vector3.ZERO
	var n := 0
	for row in rows:
		for p: Vector3 in row:
			c += p
			n += 1
	return c / n


# ---------------------------------------------------------------- the helm

static func _xf() -> Transform3D:
	return SKF._skull_xf({})


# The helm's lower edge (tables' y) round the head (a as SKF._skull_pt: 0 its left, PI/2 its face): just over the brow
# in front, dropping behind the eyes to guards over the ears and round the back of the skull.
static func _yb(a: float) -> float:
	var s := sin(a)
	if s >= 0.0:
		return lerpf(2.074, 2.214, smoothstep(0.2, 0.52, s))
	return lerpf(2.074, 2.066, smoothstep(0.0, 0.6, -s))


# A point of the helm's surface (model space) at the skull's height y and angle a, grown `grow` about HELM_C.
static func _hp(y: float, a: float, grow := HELM_GROW) -> Vector3:
	return _xf() * (HELM_C + (SKF._skull_pt(y, a) - HELM_C) * grow)


static func helm_mesh() -> ArrayMesh:
	if _cache.has("helm"):
		return _cache["helm"]
	var b := K.Bag.new()
	b.use(SKF.rigid("head"))
	var cen := _xf() * HELM_C
	var outward := func(p: Vector3) -> Vector3: return p - cen
	var cols := 60
	# the band: bright steel round the lower edge, its inside showing under it
	var band := []
	var band_in := []
	for i in 4:
		var row := []
		var row_in := []
		for j in cols:
			var a := TAU * j / cols
			var y := _yb(a) + BAND * i / 3.0
			row.append(_hp(y, a))
			row_in.append(_hp(y, a, 1.065))
		band.append(row)
		band_in.append(row_in)
	_pp(b, "steel", G_STEEL)
	b.group()
	b.grid(band, outward, true)
	_pp(b, "steel_dark", G_STEEL, 0.45)
	b.group()
	b.grid(band_in, func(p: Vector3) -> Vector3: return cen - p, true)
	# the dome: darker, its glowing cracks drawn by the shader
	var dome := []
	for i in 15:
		var row := []
		var u := float(i) / 14.0
		for j in cols:
			var a := TAU * j / cols
			var y0 := _yb(a) + BAND
			row.append(_hp(lerpf(y0, SKF.SKULL_TOP, sin(u * PI * 0.5)), a))
		dome.append(row)
	_pp(b, "steel_dark", G_DOME)
	b.group()
	b.grid(dome, outward, true)
	# the rolled lower edge, and a raised rib where the band meets the dome
	var rim := []
	var rib := []
	for j in cols:
		var a := TAU * j / cols
		rim.append(_hp(_yb(a) - 0.002, a, 1.083))
		rib.append(_hp(_yb(a) + BAND, a, 1.104))
	_pp(b, "steel", G_STEEL)
	_loop(b, rim, outward, 0.0085, 0.0075, 6)
	_loop(b, rib, outward, 0.004, 0.0045, 5)
	# rivets along the band, clear of the nasal and the brow horns
	_pp(b, "iron", G_IRON)
	for j in 20:
		var a := TAU * (j + 0.5) / 20.0
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.85:
			continue
		var p := _hp(_yb(a) + BAND * 0.5, a, 1.108)
		SKF.knob(b, p, Vector3.ONE * 0.0055, Basis(), 3, 5)
	# the crest: a fin from the brow over the top and down the back
	var crest := []
	for y: float in [2.252, 2.285, 2.315, 2.34, 2.357]:
		crest.append(_hp(y, PI * 0.5))
	crest.append(_hp(SKF.SKULL_TOP, PI * 0.5))
	for y: float in [2.357, 2.34, 2.315, 2.285, 2.25, 2.21, 2.165, 2.12]:
		crest.append(_hp(y, PI * 1.5))
	crest = crest.map(func(p: Vector3) -> Vector3: return p + (p - cen).normalized() * 0.002)
	var cpath := K.spline(crest, 36)
	var cc := cpath.size()
	_pp(b, "steel", G_STEEL)
	b.group()
	b.sweep(cpath, Vector3.BACK, 6, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cc - 1)
		var h := 0.006 + 0.016 * pow(sin(PI * clampf(t * 1.15, 0.0, 1.0)), 0.6)
		var sec := [Vector2(-0.0068, -0.003), Vector2(-0.0058, h * 0.5), Vector2(-0.0016, h), Vector2(0.0016, h),
				Vector2(0.0058, h * 0.5), Vector2(0.0068, -0.003)]
		return sec[j], true)
	# its spike, up and forward off the top of the brow
	var sp := _hp(2.338, PI * 0.5)
	var sn := ((sp - cen).normalized() + Vector3.UP * 1.2).normalized()
	SKF.shaft(b, [sp - sn * 0.004, sp + sn * 0.03, sp + sn * 0.062 + Vector3(0, 0, 0.004)], Vector3.RIGHT,
			func(t: float) -> float: return 0.0125 * pow(1.0 - t, 1.1) + 0.0006, 4, 1.0, 6)
	# little spikes along the band's top at the sides and back
	for a: float in [-0.35, -0.95, -PI * 0.5, -PI + 0.95, -PI + 0.35]:
		var p := _hp(_yb(a) + BAND, a, 1.1)
		var dn := ((p - cen).normalized() * 0.8 + Vector3.UP * 0.6).normalized()
		SKF.shaft(b, [p - dn * 0.004, p + dn * 0.013, p + dn * 0.026], Vector3.UP if absf(dn.y) < 0.9 else Vector3.RIGHT,
				func(t: float) -> float: return 0.0085 * (1.0 - t) + 0.0005, 4, 1.0, 4)
	# the nasal: down the middle of the face to an arrowhead between the eyes
	var nasal := []
	for y: float in [2.246, 2.222, 2.192, 2.162, 2.136, 2.121]:
		var f: Vector3 = SKF._skull_features(Vector3(0.0, y, SKF._skull_front(0.0, y)))[0]
		nasal.append(_xf() * (f + Vector3(0, 0, 0.0095)))
	var npath := K.spline(nasal, 16)
	var nc := npath.size()
	b.group()
	b.sweep(npath, Vector3.BACK, 8, func(i: int, j: int) -> Vector2:
		var t := float(i) / (nc - 1)
		var w := K.curve([[0.0, 0.012], [0.45, 0.0078], [0.74, 0.0108], [0.9, 0.006], [1.0, 0.0006]], t)
		var a := TAU * (j + 0.5) / 8.0
		return Vector2(SKF._sp(cos(a), 0.6) * w, SKF._sp(sin(a), 0.6) * 0.0036 + 0.0012), true)
	# the brow horns: two little brown horns, each set in a black iron ring on the band over an eye
	for side: float in [-1.0, 1.0]:
		var a := PI * 0.5 - 0.62 * side
		var p := _hp(_yb(a) + BAND * 0.5, a, 1.1)
		var n := (p - cen).normalized()
		var u := n.cross(Vector3.UP).normalized()
		var v := n.cross(u)
		var ring := []
		for k in 12:
			var ang := TAU * k / 12.0
			ring.append(p + n * 0.003 + (u * cos(ang) + v * sin(ang)) * 0.0145)
		_pp(b, "iron", G_IRON)
		_loop(b, ring, func(_q: Vector3) -> Vector3: return n, 0.0035, 0.0035, 5)
		_pp(b, "horn", G_HORN)
		var hd := (n + Vector3.UP * 0.25 + Vector3(side * 0.25, 0, 0)).normalized()
		SKF.shaft(b, [p - n * 0.004, p + hd * 0.018, p + hd * 0.032 + Vector3.UP * 0.008, p + hd * 0.04 + Vector3.UP * 0.022],
				Vector3.UP, func(t: float) -> float: return 0.0118 * pow(1.0 - t, 0.85) + 0.0008, 7, 1.0, 8)
	_cache["helm"] = b.commit_rigid()
	return _cache["helm"]


# The bare skull's mending (the bare variant): rusty staples across the long crack and a rusty nail driven into the
# crown, like the KayKit Warrior's bare head. On the head bone.
static func staples_mesh() -> ArrayMesh:
	if _cache.has("staples"):
		return _cache["staples"]
	var b := K.Bag.new()
	b.use(SKF.rigid("head"))
	_pp(b, "rust", G_RUST)
	for y: float in [2.232, 2.272, 2.315, 2.344]:
		var on: Array = M.skull_surface(SKF.crack_yaw(0, y), y, OPTS_BARE)
		var p: Vector3 = on[0]
		var n: Vector3 = on[1]
		var up: Array = M.skull_surface(SKF.crack_yaw(0, y + 0.006), y + 0.006, OPTS_BARE)
		var along := ((up[0] as Vector3) - p).normalized()
		var across := along.cross(n).normalized()
		# a U of wire: two legs into the bone either side of the crack, its back standing just proud across it
		var legs := [p - across * 0.013 - n * 0.006, p - across * 0.013 + n * 0.0035, p - across * 0.009 + n * 0.0055,
				p + across * 0.009 + n * 0.0055, p + across * 0.013 + n * 0.0035, p + across * 0.013 - n * 0.006]
		SKF.shaft(b, legs, along, func(_t: float) -> float: return 0.0022, 5, 1.0, 10)
	# the nail: its head bent a little, driven in at a slant near the top of the crown
	var on2: Array = M.skull_surface(-0.5, 2.36, OPTS_BARE)
	var np: Vector3 = on2[0]
	var nn: Vector3 = (on2[1] as Vector3 + Vector3(-0.25, 0.3, 0.1)).normalized()
	_pp(b, "rust_dark", G_RUST)
	SKF.shaft(b, [np - nn * 0.01, np + nn * 0.024, np + nn * 0.05], Vector3.FORWARD, func(t: float) -> float: return 0.0046 - t * 0.0008, 6, 1.0, 4)
	SKF.knob(b, np + nn * 0.052, Vector3(0.013, 0.013, 0.013), Basis(Vector3.FORWARD.cross(nn).normalized(), acos(clampf(Vector3.FORWARD.dot(nn), -1, 1))) * Basis.from_scale(Vector3(1, 1, 0.3)), 4, 8)
	_cache["staples"] = b.commit_rigid()
	return _cache["staples"]


# ---------------------------------------------------------------- the upper body's gear

static func upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(SKF.rigid("chest"))
	_scarf(b)
	_breastplate(b)
	_straps(b)
	_chain(b)
	for side: float in [-1.0, 1.0]:
		_pauldron(b, side)
		_bracer(b, side)
	_cache["upper"] = b.commit()
	return _cache["upper"]


# The maroon scarf: a fat, lumpy roll of cloth round the neck, sagging a little in front, its end hanging down the chest.
static func _scarf(b) -> void:
	b.use(SKF.rigid("chest"))
	_pp(b, "scarf", G_CLOTH)
	var path := []
	for i in 28:
		var ang := TAU * i / 28.0     # (0 its front, + round to its left)
		var c := cos(ang)
		var rz := 0.108 if c > 0.0 else 0.078
		path.append(Vector3(sin(ang) * 0.104, 1.868 - 0.02 * maxf(c, 0.0) + 0.004 * sin(ang * 3.0), -0.01 + c * rz))
	var mid := Vector3(0, 1.86, -0.01)
	b.group()
	var base: int = b.v.size()
	var sides := 10
	for i in path.size():
		var p: Vector3 = path[i]
		var t := ((path[(i + 1) % path.size()] as Vector3) - (path[(i - 1 + path.size()) % path.size()] as Vector3)).normalized()
		var nn := Vector3(p.x - mid.x, 0.0, p.z - mid.z).normalized()
		nn = (nn - t * nn.dot(t)).normalized()
		var bb := t.cross(nn)
		var lump := 0.029 + 0.005 * sin(i * 2.3) + 0.003 * sin(i * 5.1)
		for j in sides:
			var a := TAU * j / sides
			# (folds round the roll: a few soft creases)
			var r := lump * (1.0 + 0.07 * sin(a * 3.0 + i * 0.9))
			b.add(p + nn * cos(a) * r * 1.05 + bb * sin(a) * r * 0.9)
	var n := path.size()
	for i in n:
		var i2 := (i + 1) % n
		var m2 := ((path[i] as Vector3) + (path[i2] as Vector3)) * 0.5
		for j in sides:
			var j2 := (j + 1) % sides
			var a0 := base + i * sides + j
			var a1 := base + i * sides + j2
			var a2 := base + i2 * sides + j2
			var a3 := base + i2 * sides + j
			var o: Vector3 = (b.v[a0] + b.v[a2]) * 0.5 - m2
			b.tri(a0, a1, a2, o)
			b.tri(a0, a2, a3, o)
	# its end, hanging down the left of the chest, frayed at the bottom
	var tail := [Vector3(0.055, 1.842, 0.118), Vector3(0.066, 1.8, 0.132), Vector3(0.074, 1.755, 0.138), Vector3(0.078, 1.712, 0.137)]
	var tp := K.spline(tail, 8)
	var tc := tp.size()
	b.group()
	b.sweep(tp, Vector3.BACK, 8, func(i: int, j: int) -> Vector2:
		var t := float(i) / (tc - 1)
		var a := TAU * (j + 0.5) / 8.0
		var w := lerpf(0.02, 0.026, t)
		return Vector2(SKF._sp(cos(a), 0.5) * w, SKF._sp(sin(a), 0.5) * 0.005), true)
	for k in 4:
		var x0 := 0.078 + (k - 1.5) * 0.0115
		SKF.shaft(b, [Vector3(x0, 1.716, 0.137), Vector3(x0 + 0.002 * (k - 1.5), 1.7 - k % 2 * 0.006, 0.136)], Vector3.BACK,
				func(t: float) -> float: return 0.0042 * (1.0 - t * 0.5), 4, 0.6, 2)


# The breastplate's surface at angle th round the chest (0 its middle front) and height y, `off` outside the ribcage.
static func _plate_pt(th: float, y: float, off: float) -> Vector3:
	var c: Array = SKF.cage(y)
	var w: float = c[0]
	var zm: float = (float(c[1]) + float(c[2])) * 0.5
	var rz: float = (float(c[1]) - float(c[2])) * 0.5
	var keel := 0.006 * exp(-pow(th / 0.16, 2.0))
	var dent := 0.005 * exp(-pow((th - 0.55) / 0.14, 2.0) - pow((y - 1.762) / 0.02, 2.0)) \
			+ 0.004 * exp(-pow((th + 0.85) / 0.12, 2.0) - pow((y - 1.73) / 0.016, 2.0))
	var o := off + keel - dent
	return Vector3(sin(th) * (w + o), y, zm + cos(th) * (rz + o))


static func _plate_top(th: float) -> float:
	var a := absf(th)
	return 1.802 + 0.03 * smoothstep(0.15, 0.9, a) - 0.075 * smoothstep(1.05, 1.55, a)


static func _plate_bottom(th: float) -> float:
	return 1.7 + 0.012 * (1.0 - cos(th))


# A dented steel breastplate over the upper ribs (the lower ones still show under it), a keel down its middle.
static func _breastplate(b) -> void:
	b.use(SKF.rigid("chest"))
	var rows := []
	for i in 9:
		var row := []
		for j in 27:
			var th := lerpf(-1.55, 1.55, float(j) / 26.0)
			row.append(_plate_pt(th, lerpf(_plate_bottom(th), _plate_top(th), float(i) / 8.0), 0.012))
		rows.append(row)
	_pp(b, "steel", G_STEEL)
	_shell(b, rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.004), 0.005)
	# its rolled edge
	var border := []
	for j in 27:
		var th := lerpf(-1.55, 1.55, float(j) / 26.0)
		border.append(_plate_pt(th, _plate_bottom(th), 0.0095))
	for i in range(1, 8):
		border.append(_plate_pt(1.55, lerpf(_plate_bottom(1.55), _plate_top(1.55), float(i) / 8.0), 0.0095))
	for j in range(26, -1, -1):
		var th := lerpf(-1.55, 1.55, float(j) / 26.0)
		border.append(_plate_pt(th, _plate_top(th), 0.0095))
	for i in range(7, 0, -1):
		border.append(_plate_pt(-1.55, lerpf(_plate_bottom(-1.55), _plate_top(-1.55), float(i) / 8.0), 0.0095))
	_loop(b, border, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.004), 0.0042, 0.0042, 5)
	# rivets at its corners
	_pp(b, "iron", G_IRON)
	for th: float in [-1.35, -0.95, 0.95, 1.35]:
		SKF.knob(b, _plate_pt(th, _plate_top(th) - 0.012, 0.0135), Vector3.ONE * 0.0045, Basis(), 3, 5)


# Leather straps holding it on: over each shoulder, down the back past the wings' roots, round under the arm to its side.
static func _straps(b) -> void:
	b.use(SKF.rigid("chest"))
	_pp(b, "leather", G_LEATHER)
	for side: float in [-1.0, 1.0]:
		var m := Vector3(side, 1, 1)
		var top := _plate_pt(1.0 * side, _plate_top(1.0) - 0.004, 0.016)
		var pts := [top, Vector3(0.124, 1.872, 0.034) * m, Vector3(0.132, 1.89, -0.03) * m, Vector3(0.136, 1.866, -0.106) * m,
				Vector3(0.137, 1.8, -0.15) * m, Vector3(0.137, 1.724, -0.15) * m]
		var path := K.spline(pts, 18)
		b.group()
		b.sweep(path, Vector3.BACK, 8, func(_i: int, j: int) -> Vector2:
			var a := TAU * (j + 0.5) / 8.0
			return Vector2(SKF._sp(cos(a), 0.5) * 0.0095, SKF._sp(sin(a), 0.5) * 0.0026), true)
		var side_pts := [Vector3(0.137, 1.722, -0.15) * m, Vector3(0.172, 1.722, -0.104) * m, Vector3(0.192, 1.722, -0.04) * m,
				_plate_pt(1.53 * side, 1.722, 0.014)]
		var sp := K.spline(side_pts, 10)
		b.group()
		b.sweep(sp, Vector3.UP, 8, func(_i: int, j: int) -> Vector2:
			var a := TAU * (j + 0.5) / 8.0
			return Vector2(SKF._sp(cos(a), 0.5) * 0.0026, SKF._sp(sin(a), 0.5) * 0.0095), true)
		# a rusty buckle where they meet
		_pp(b, "rust", G_RUST)
		SKF.knob(b, Vector3(0.138, 1.724, -0.154) * m, Vector3(0.013, 0.013, 0.004), Basis(), 3, 6, 0.5)
		_pp(b, "leather", G_LEATHER)


# A chain hung across the breastplate from scarf to strap, a rusty padlock dangling from its lowest link.
static func _chain(b) -> void:
	b.use(SKF.rigid("chest"))
	var a := _plate_pt(-0.72, 1.798, 0.0)
	var c := _plate_pt(0.98, 1.79, 0.0)
	var n := 15
	var pts := []
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(c, t) - Vector3(0, 0.07 * 4.0 * t * (1.0 - t), 0)
		var th := asin(clampf(p.x / (float(SKF.cage(p.y)[0]) + 0.012), -1.0, 1.0))
		pts.append(_plate_pt(th, p.y, 0.019))
	_pp(b, "iron", G_IRON)
	var low := 0
	for i in n:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var mid := (p0 + p1) * 0.5
		var along := (p1 - p0).normalized()
		var nrm := Vector3(mid.x, 0.0, mid.z + 0.004).normalized()
		# (links alternate: one lying on the plate, the next standing up off it)
		var across := along.cross(nrm).normalized() if i % 2 == 0 else nrm
		var ring := []
		for k in 8:
			var ang := TAU * k / 8.0
			ring.append(mid + along * cos(ang) * 0.0105 + across * sin(ang) * 0.0058)
		var axis := along.cross(across).normalized()
		_loop(b, ring, func(_q: Vector3) -> Vector3: return axis, 0.0019, 0.0019, 4)
		if mid.y < (pts[low] as Vector3).y:
			low = i
	# the padlock: a shackle through the lowest link, a fat rusty body, a keyhole
	var lp: Vector3 = ((pts[low] as Vector3) + (pts[low + 1] as Vector3)) * 0.5
	var ln := Vector3(lp.x, 0.0, lp.z + 0.004).normalized()
	var body := lp + Vector3(0, -0.036, 0) + ln * 0.003
	var arc := []
	for k in 9:
		var ang := PI * k / 8.0
		arc.append(body + Vector3(cos(ang) * 0.0095, 0.012 + sin(ang) * 0.017, 0))
	SKF.shaft(b, arc, ln, func(_t: float) -> float: return 0.0026, 5, 1.0, 10)
	_pp(b, "rust", G_RUST)
	SKF.knob(b, body, Vector3(0.0175, 0.016, 0.008), Basis(Vector3.UP, atan2(ln.x, ln.z)), 4, 8, 0.6)
	_pp(b, "iron", G_IRON, 0.3)
	SKF.knob(b, body + ln * 0.0075 + Vector3(0, -0.002, 0), Vector3(0.0028, 0.0048, 0.0015), Basis(Vector3.UP, atan2(ln.x, ln.z)), 3, 5)


# A charred, spiked pauldron capping the shoulder (on the upper arm), its rim rusty.
static func _pauldron(b, side: float) -> void:
	var m := Vector3(side, 1, 1)
	var s := ".l" if side > 0 else ".r"
	b.use(SKF.rigid("upperarm" + s))
	var c := Vector3(0.268, 1.836, -0.004) * m
	var rad := Vector3(0.074, 0.06, 0.082)
	var rows := []
	for i in 9:
		var th := lerpf(0.0, 1.78, float(i) / 8.0)
		var row := []
		for j in 18:
			var ph := TAU * j / 18.0
			row.append(c + Vector3(sin(th) * cos(ph) * rad.x * side, cos(th) * rad.y, sin(th) * sin(ph) * rad.z))
		rows.append(row)
	_pp(b, "char", G_CHAR)
	var out := func(p: Vector3) -> Vector3: return p - c
	b.group()
	b.grid(rows, out, true)
	var inner := []
	for row in rows:
		inner.append(row.map(func(p: Vector3) -> Vector3: return c + (p - c) * 0.88))
	_pp(b, "char", G_CHAR, 0.35)
	b.group()
	b.grid(inner, func(p: Vector3) -> Vector3: return c - p, true)
	var rim: Array = (rows[-1] as Array).map(func(p: Vector3) -> Vector3: return c + (p - c) * 0.94)
	_pp(b, "rust", G_RUST)
	_loop(b, rim, out, 0.0075, 0.0075, 6)
	# three spikes along its top, the middle one tallest
	_pp(b, "iron", G_IRON)
	for k in 3:
		var th: float = [-0.62, 0.05, 0.66][k]
		var ln: float = [0.042, 0.058, 0.044][k]
		var d := Vector3(sin(th) * side, cos(th), 0.0)
		var base := c + Vector3(d.x * rad.x, d.y * rad.y, 0.0)
		var dn := Vector3(d.x / rad.x, d.y / rad.y, 0.0).normalized()
		SKF.shaft(b, [base - dn * 0.006, base + dn * ln * 0.5, base + dn * ln], Vector3.FORWARD,
				func(t: float) -> float: return 0.0135 * pow(1.0 - t, 1.15) + 0.0006, 5, 1.0, 5)


# A leather bracer on the forearm with two rusty bands and studs.
static func _bracer(b, side: float) -> void:
	var m := Vector3(side, 1, 1)
	var s := ".l" if side > 0 else ".r"
	b.use(SKF.rigid("lowerarm" + s))
	var rows := []
	var x0 := 0.742
	var x1 := 0.94
	for i in 7:
		var t := float(i) / 6.0
		var x := lerpf(x0, x1, t)
		var flare := 1.0 + 0.07 * (exp(-pow(t / 0.12, 2.0)) + exp(-pow((1.0 - t) / 0.12, 2.0)))
		var ry := lerpf(0.0305, 0.026, t) * flare
		var rz := lerpf(0.042, 0.036, t) * flare
		var row := []
		for j in 14:
			var a := TAU * j / 14.0
			row.append(Vector3(x * side, 1.8213 + sin(a) * ry, -0.004 + cos(a) * rz))
		rows.append(row)
	var axis_out := func(p: Vector3) -> Vector3: return Vector3(0.0, p.y - 1.8213, p.z + 0.004)
	_pp(b, "leather", G_LEATHER)
	_shell(b, rows, axis_out, 0.004, true)
	_pp(b, "rust", G_RUST)
	for t: float in [0.18, 0.82]:
		var x := lerpf(x0, x1, t)
		var ry := lerpf(0.0305, 0.026, t) + 0.0018
		var rz := lerpf(0.042, 0.036, t) + 0.0018
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			ring.append(Vector3(x * side, 1.8213 + sin(a) * ry, -0.004 + cos(a) * rz))
		_loop(b, ring, axis_out, 0.0028, 0.0055, 4, true, 0.6)
	_pp(b, "iron", G_IRON)
	for k in 3:
		var x := lerpf(x0, x1, 0.36 + k * 0.14)
		SKF.knob(b, Vector3(x * side, 1.8213 + 0.0295 - k * 0.0006, -0.004), Vector3.ONE * 0.0042, Basis(), 3, 5)


# ---------------------------------------------------------------- held: the sword and the buckler

# A broad, notched, much-used short sword (the lead, round 4: the first, slim one read as a rapier on the sheet), its
# grip in the right fist (GRIP_AT along GRIP_DIR), built at rest and hung on the hand: a leather grip, a fat rusty
# pommel with a rivet, a chunky crossguard whose ends curl up toward the blade, and a wide blade with a fuller down its
# middle, nicked along both edges, rust creeping up from the guard (the shader), to a leaf-shaped point.
const BLADE_END := 0.75          # the point, along GRIP_DIR from GRIP_AT
const BLADE_TWIST := 0.55        # radians the blade is turned about the grip from square to the palm

static func sword_mesh() -> ArrayMesh:
	if _cache.has("sword"):
		return _cache["sword"]
	var b := K.Bag.new()
	b.use(SKF.rigid("hand.r"))
	var d := GRIP_DIR.normalized()
	var g := GRIP_AT
	var ee := (Vector3.DOWN - d * d.dot(Vector3.DOWN)).normalized()    # the edges' way (toward the palm)
	# (turned a little in the fist so the flat shows from three-quarters and in the run too: square to the palm it was
	# edge-on in every view but the front, and read as a needle again)
	ee = ee.rotated(d, BLADE_TWIST)
	var ef := d.cross(ee).normalized()                                 # the flat's
	_pp(b, "leather_dark", G_LEATHER)
	SKF.shaft(b, [g - d * 0.05, g, g + d * 0.05], ee, func(t: float) -> float: return 0.0122 + 0.001 * sin(PI * t), 8, 1.0, 6)
	# a cord binding wound round the grip's ends
	for e: float in [-1.0, 1.0]:
		SKF.knob(b, g + d * 0.047 * e, Vector3(0.0145, 0.0145, 0.006), Basis.looking_at(-d, ee), 3, 8)
	_pp(b, "rust", G_RUST)
	# the pommel: a fat ball on a short neck, a rivet through it
	SKF.knob(b, g - d * 0.058, Vector3(0.015, 0.015, 0.012), Basis.looking_at(-d, ee), 4, 8)
	SKF.knob(b, g - d * 0.08, Vector3(0.025, 0.025, 0.022), Basis.looking_at(-d, ee), 6, 10, 0.85)
	_pp(b, "iron", G_IRON)
	for e: float in [-1.0, 1.0]:
		SKF.knob(b, g - d * 0.08 + ef * 0.021 * e, Vector3(0.0065, 0.0065, 0.004), Basis.looking_at(-ef * e, d), 3, 6)
	# the crossguard: a chunky bar, a block in its middle, its ends curling up toward the blade into knobs
	_pp(b, "rust", G_RUST)
	var gc := g + d * 0.064
	SKF.knob(b, gc + d * 0.004, Vector3(0.03, 0.018, 0.016), Basis(ee, d, ef), 5, 8, 0.7)
	SKF.shaft(b, [gc - ee * 0.098 + d * 0.026, gc - ee * 0.082 + d * 0.006, gc - ee * 0.045, gc, gc + ee * 0.045,
			gc + ee * 0.082 + d * 0.006, gc + ee * 0.098 + d * 0.026], ef,
			func(t: float) -> float: return 0.0105 + 0.004 * pow(absf(t - 0.5) * 2.0, 2.0), 7, 1.25, 14)
	for e: float in [-1.0, 1.0]:
		SKF.knob(b, gc + ee * 0.1 * e + d * 0.031, Vector3.ONE * 0.0155, Basis(), 5, 8)
	# the blade: a fuller down the middle of each flat, a bevel to the edges, nicked along them, to a leaf-shaped point
	_pp(b, "blade", G_BLADE)
	var rings := []
	var s0 := 0.07
	var s1 := BLADE_END
	var steps := 44
	for i in steps + 1:
		var t := float(i) / steps
		var s := lerpf(s0, s1, t)
		# (broad, swelling a little past the middle like a leaf blade, then curving in to the point)
		var w := 0.054 + 0.007 * sin(PI * clampf(t / 0.85, 0.0, 1.0)) - 0.005 * t
		w *= sqrt(maxf(1.0 - pow(smoothstep(0.72, 1.0, t), 1.6), 0.0))
		w = maxf(w, 0.0008)
		var nick := func(c: float, depth: float, wd: float) -> float: return depth * exp(-pow((s - c) / wd, 2.0))
		var wp: float = w - nick.call(0.23, 0.009, 0.008) - nick.call(0.4, 0.005, 0.006) - nick.call(0.58, 0.007, 0.007)
		var wm: float = w - nick.call(0.31, 0.008, 0.008) - nick.call(0.5, 0.006, 0.006)
		wp = maxf(wp, 0.0008)
		wm = maxf(wm, 0.0008)
		var th := 0.0105 * (1.0 - 0.55 * t) + 0.0008                 # (a chunky toy blade: edge-on it still reads)
		var fu := th * 0.42 * (1.0 - smoothstep(0.62, 0.8, t))      # how deep the fuller is (it runs out before the point)
		var fw := 0.3                                               # its width, times the half width
		var p := g + d * s
		var ring := []
		for face: float in [1.0, -1.0]:
			var pts := [[1.0, 0.0], [0.62, 1.0], [fw + 0.06, 1.0], [fw - 0.02, 1.0 - fu / th], [0.0, 1.0 - fu / th],
					[-(fw - 0.02), 1.0 - fu / th], [-(fw + 0.06), 1.0], [-0.62, 1.0]]
			for q: Array in pts:
				var x: float = float(q[0]) * face
				var hw := wp if x > 0.0 else wm
				ring.append(p + ee * x * hw + ef * float(q[1]) * th * face)
		rings.append(ring)
	b.group()
	b.tube(rings, true)
	_cache["sword"] = b.commit_rigid()
	return _cache["sword"]


# The battered round buckler on the left forearm (its face +Y at rest: out to the side as the arm hangs): planks with
# crossed bones painted on them (the shader), a steel boss, a rusty rim with a dent, rivets.
static func shield_mesh() -> ArrayMesh:
	if _cache.has("shield"):
		return _cache["shield"]
	var b := K.Bag.new()
	b.use(SKF.rigid("lowerarm.l"))
	var c := SHIELD_C
	var lon := 28
	var dent := func(ph: float) -> float: return 1.0 - 0.06 * exp(-pow(wrapf(ph - 0.7, -PI, PI) / 0.18, 2.0))
	var face_h := func(r: float) -> float: return 0.017 * (1.0 - pow(r / SHIELD_R, 2.0))
	# the wooden face, domed
	var rows := []
	for r: float in [0.036, 0.05, 0.065, 0.08, 0.094, 0.106, 0.114]:
		var row := []
		for j in lon:
			var ph := TAU * j / lon
			var rr: float = r * (dent.call(ph) if r > 0.1 else 1.0)
			row.append(c + Vector3(cos(ph) * rr, face_h.call(r), sin(ph) * rr))
		rows.append(row)
	_pp(b, "wood", G_WOOD)
	b.group()
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3.UP, true)
	# the back: flat, plain
	var back := []
	for r: float in [0.0, 0.06, 0.114]:
		var row := []
		for j in lon:
			var ph := TAU * j / lon
			var rr: float = r * (dent.call(ph) if r > 0.1 else 1.0)
			row.append(c + Vector3(cos(ph) * rr, -0.006, sin(ph) * rr))
		back.append(row)
	_pp(b, "wood", G_WOOD, 0.6)
	b.group()
	b.grid(back, func(_p: Vector3) -> Vector3: return Vector3.DOWN, true)
	# the rim: a fat rusty roll, dented in one place, closing face to back
	var rim := []
	for j in lon:
		var ph := TAU * j / lon
		var rr: float = 0.117 * dent.call(ph)
		rim.append(c + Vector3(cos(ph) * rr, 0.002, sin(ph) * rr))
	_pp(b, "rust", G_RUST)
	_loop(b, rim, func(p: Vector3) -> Vector3: return Vector3(p.x - c.x, 0.0, p.z - c.z), 0.0085, 0.0098, 6)
	# the boss
	_pp(b, "steel", G_STEEL)
	SKF.knob(b, c + Vector3(0, face_h.call(0.0) - 0.004, 0), Vector3(0.038, 0.026, 0.038), Basis(), 6, 14)
	_loop(b, (range(16) as Array).map(func(k: int) -> Vector3: return c + Vector3(cos(TAU * k / 16.0) * 0.038, face_h.call(0.038), sin(TAU * k / 16.0) * 0.038)),
			func(_p: Vector3) -> Vector3: return Vector3.UP, 0.003, 0.005, 4)
	_pp(b, "iron", G_IRON)
	for k in 8:
		var ph := TAU * (k + 0.5) / 8.0
		SKF.knob(b, c + Vector3(cos(ph) * 0.1, face_h.call(0.1) + 0.001, sin(ph) * 0.1), Vector3(0.0048, 0.003, 0.0048), Basis(), 3, 5)
	# grown about its middle (the shader paints its face in the same grown units: shield_k)
	var grown := PackedVector3Array()
	for p: Vector3 in b.v:
		grown.append(c + (p - c) * SHIELD_K)
	b.v = grown
	_cache["shield"] = b.commit_rigid()
	return _cache["shield"]


# ---------------------------------------------------------------- the lower body's gear

static func lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	_belt(b)
	_loincloth(b)
	for side: float in [-1.0, 1.0]:
		_tasset(b, side)
		_knee_guard(b, side)
		_boot(b, side)
	_cache["lower"] = b.commit()
	return _cache["lower"]


# The belt round the hips, sitting over the hip bones' crests, lower in front; rusty studs, a plate for the buckle.
static func _belt_pt(ang: float, off := 0.0) -> Vector3:
	var c := cos(ang)
	var rz := 0.122 if c > 0.0 else 0.13
	# (slung: low in front, a little dip to the buckle)
	return Vector3(sin(ang) * (0.217 + off), 1.237 - 0.022 * c - 0.008 * pow(maxf(c, 0.0), 6.0), -0.004 + c * (rz + off))


static func _belt(b) -> void:
	b.use(SKF.rigid("hips"))
	var pts := []
	for i in 44:
		pts.append(_belt_pt(TAU * i / 44.0))
	var out := func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.004)
	_pp(b, "leather_dark", G_LEATHER)
	_loop(b, pts, out, 0.0075, 0.025, 8, true, 0.55)
	_pp(b, "rust", G_RUST)
	for i in 12:
		var ang := TAU * (i + 0.5) / 12.0
		if absf(wrapf(ang, -PI, PI)) < 0.4:
			continue
		var p := _belt_pt(ang, 0.0075)
		SKF.knob(b, p, Vector3(0.0075, 0.0075, 0.0075), Basis(Vector3.UP, ang) * Basis.from_scale(Vector3(1, 1, 0.45)), 3, 6, 0.6)
	# the buckle's plate, behind the little skull
	SKF.knob(b, BUCKLE + Vector3(0, -0.001, -0.007), Vector3(0.03, 0.026, 0.0065), Basis(), 4, 10, 0.45)


# The little skull on the belt buckle: the figure's own skull (coarse), in the bone's material, its eyes glowing.
static func _buckle(sk: Skeleton3D, skin_hex: String) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = "hips"
	att.name = "BuckleSkullMount"
	sk.add_child(att)
	var mi := MeshInstance3D.new()
	mi.name = "BuckleSkull"
	mi.mesh = _mini_skull()
	mi.material_override = SKF.material(skin_hex)
	var xf := _xf()
	var s0 := xf * Vector3(0.0, 2.14, 0.02)
	var k := 0.15
	mi.transform = K.space("hips") * Transform3D(Basis().scaled(Vector3.ONE * k), BUCKLE + Vector3(0, 0, 0.012) - s0 * k)
	att.add_child(mi)


# A coarse copy of the skull (its rest positions the full-size skull's, so the bone shader paints its face and eyes).
static func _mini_skull() -> ArrayMesh:
	if _cache.has("mini_skull"):
		return _cache["mini_skull"]
	var xf := _xf()
	var b := K.Bag.new()
	b.use(SKF.rigid("hips"))
	var ys := []
	var y := 2.01
	while y < SKF.SKULL_TOP:
		ys.append(y)
		y += 0.012 if (y > 2.03 and y < 2.21) else 0.03
	ys.append(SKF.SKULL_TOP)
	var cols := 22
	var rows := []
	var shades := []
	for yy: float in ys:
		var row := []
		var sh := []
		for j in cols:
			var u := -1.0 + 2.0 * j / cols
			var f: Array = SKF._skull_features(SKF._skull_pt(yy, PI * 0.5 + PI * signf(u) * pow(absf(u), 1.4)))
			row.append(xf * (f[0] as Vector3))
			sh.append(f[1])
		rows.append(row)
		shades.append(sh)
	var cen := xf * Vector3(0, 2.17, SKF.SKULL_ZC)
	b.group()
	var base: int = b.v.size()
	for i in rows.size():
		for j in cols:
			b.paint(Color(shades[i][j], 1, 1, 0), SKF.P_SKULL)
			b.add(rows[i][j])
	for i in rows.size() - 1:
		for j in cols:
			var j2 := (j + 1) % cols
			var a0 := base + i * cols + j
			var a1 := base + i * cols + j2
			var a2 := base + (i + 1) * cols + j2
			var a3 := base + (i + 1) * cols + j
			var o: Vector3 = (b.v[a0] + b.v[a2]) * 0.5 - cen
			b.tri(a0, a1, a2, o)
			b.tri(a0, a2, a3, o)
	var ec := SKF.eye_center()
	for sx: float in [-1.0, 1.0]:
		b.paint(Color(1, 1, 1, 0), SKF.P_EYE)
		SKF.knob(b, xf * Vector3(ec.x * sx, ec.y, ec.z + 0.006), Vector3(SKF.EYE_R, SKF.EYE_R * 1.05, SKF.EYE_R * 0.6) * 1.25, Basis(), 4, 8)
	_cache["mini_skull"] = b.commit_rigid()
	return _cache["mini_skull"]


# The tattered dark red loin cloth: a flap in front and one behind, hanging from under the belt. Skinned hips at the top
# and both thighs evenly toward the hem (a stride's swing cancels out; a crouch lifts it forward).
static func _loincloth(b) -> void:
	b.use(func(p: Vector3) -> Dictionary:
		var t := clampf((1.205 - p.y) / 0.22, 0.0, 1.0)
		t = t * t * (3.0 - 2.0 * t) * 0.9
		return {"hips": 1.0 - t, "upperleg.l": t * 0.5, "upperleg.r": t * 0.5})
	_pp(b, "loin", G_CLOTH)
	for fb: float in [1.0, -1.0]:
		# (its top tucked up inside the belt)
		var top := 1.2 if fb > 0.0 else 1.248
		var z0 := 0.113 if fb > 0.0 else -0.134
		var rows := []
		var nc := 13
		var nr := 9
		for i in nr + 1:
			var v := float(i) / nr
			var row := []
			for j in nc + 1:
				var u := float(j) / nc
				var hw := 0.084 + 0.022 * v
				var x := (u * 2.0 - 1.0) * hw
				# a ragged hem: zigzag teeth of different lengths
				var z := u * 4.5
				var tooth := absf(z - floorf(z) - 0.5) * 2.0
				var length := 0.19 + 0.045 * tooth + 0.012 * sin(u * 17.0 + fb)
				var y := top - v * length
				var bulge := 0.012 * (1.0 - pow(u * 2.0 - 1.0, 2.0)) + 0.004 * sin(u * TAU * 2.0 + v * 2.0)
				row.append(Vector3(x, y, (z0 + (0.014 * v + bulge) * fb)))
			rows.append(row)
		_shell(b, rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, fb), 0.005)


# A tasset: a leather hanger from under the belt and two overlapping rusty plates over the outside front of the thigh.
# Hung from the belt: the hips at its top, the thigh from a little way down (it swings with the leg like a real one,
# and never comes away from the belt).
static func _tasset(b, side: float) -> void:
	var s := ".l" if side > 0 else ".r"
	b.use(func(p: Vector3) -> Dictionary:
		var t := clampf((1.2 - p.y) / 0.07, 0.0, 1.0)
		t = t * t * (3.0 - 2.0 * t)
		return {"hips": 1.0 - t, "upperleg" + s: t})
	var ax := Vector3(0.184, 0.0, 0.004)
	var hang := []
	for i in 3:
		var y := lerpf(1.214, 1.15, float(i) / 2.0)
		var row := []
		for j in 7:
			var ph := lerpf(0.55, 1.45, float(j) / 6.0)
			row.append(Vector3((ax.x + sin(ph) * 0.058) * side, y, ax.z + cos(ph) * 0.058))
		hang.append(row)
	_pp(b, "leather_dark", G_LEATHER)
	_shell(b, hang, func(p: Vector3) -> Vector3: return Vector3(p.x - ax.x * side, 0.0, p.z - ax.z), 0.003)
	for lame in 2:
		var y0: float = [1.162, 1.096][lame]
		var y1: float = [1.09, 1.018][lame]
		var r: float = [0.062, 0.066][lame]
		var rows := []
		for i in 4:
			var y := lerpf(y0, y1, float(i) / 3.0)
			var row := []
			for j in 11:
				var ph := lerpf(0.1, 1.8, float(j) / 10.0)
				var rr := r + 0.004 * float(i) / 3.0
				row.append(Vector3((ax.x + sin(ph) * rr) * side, y, ax.z + cos(ph) * rr))
			rows.append(row)
		_pp(b, "rust", G_RUST)
		_shell(b, rows, func(p: Vector3) -> Vector3: return Vector3(p.x - ax.x * side, 0.0, p.z - ax.z), 0.0035)
		_pp(b, "iron", G_IRON)
		for ph: float in [0.35, 1.0, 1.6]:
			var rr := r + 0.0055
			SKF.knob(b, Vector3((ax.x + sin(ph) * rr) * side, y0 - 0.008, ax.z + cos(ph) * rr), Vector3.ONE * 0.004, Basis(), 3, 5)


# A rusty knee guard over the kneecap with a spike, on the thigh (the shin turns away under it as the knee bends).
static func _knee_guard(b, side: float) -> void:
	var m := Vector3(side, 1, 1)
	var s := ".l" if side > 0 else ".r"
	b.use(SKF.rigid("upperleg" + s))
	var c := Vector3(SKF.KNEE.x, SKF.KNEE.y + 0.016, SKF.KNEE.z + 0.04) * m
	var rad := Vector3(0.046, 0.054, 0.034)
	var rows := []
	for i in 7:
		var al := lerpf(0.0, 1.5, float(i) / 6.0)
		var row := []
		for j in 16:
			var ph := TAU * j / 16.0
			row.append(c + Vector3(sin(al) * cos(ph) * rad.x, sin(al) * sin(ph) * rad.y, cos(al) * rad.z))
		rows.append(row)
	_pp(b, "rust", G_RUST)
	_shell(b, rows, func(p: Vector3) -> Vector3: return p - c, 0.004, true)
	_pp(b, "iron", G_IRON)
	SKF.shaft(b, [c + Vector3(0, 0, rad.z - 0.006), c + Vector3(0, 0.004, rad.z + 0.02), c + Vector3(0, 0.012, rad.z + 0.042)], Vector3.UP,
			func(t: float) -> float: return 0.0125 * pow(1.0 - t, 1.1) + 0.0006, 5, 1.0, 5)
	for k in 4:
		var ph := TAU * (k + 0.5) / 4.0
		var al := 1.15
		SKF.knob(b, c + Vector3(sin(al) * cos(ph) * (rad.x + 0.002), sin(al) * sin(ph) * (rad.y + 0.002), cos(al) * (rad.z + 0.002)),
				Vector3.ONE * 0.0042, Basis(), 3, 5)


# The boot: a grey greave round the shin with a folded leather cuff (on the shin), and a sabaton over the heel and
# instep (on the foot), the toe bones sticking out of its front.
static func _boot(b, side: float) -> void:
	var m := Vector3(side, 1, 1)
	var s := ".l" if side > 0 else ".r"
	b.use(SKF.rigid("lowerleg" + s))
	# (it comes down over the ankle, flaring, so the sabaton's top tucks up inside it: no gap at the ankle as the foot turns)
	var spine := [Vector3(0.152, 0.148, -0.068), Vector3(0.157, 0.25, -0.047), Vector3(0.16, 0.35, -0.026)]
	var rows := []
	for i in 7:
		var t := float(i) / 6.0
		var cc: Vector3 = K.spline(spine, 6)[i]
		var flare := 1.0 + 0.16 * pow(1.0 - t, 3.0)
		var rx := lerpf(0.055, 0.05, t) * flare
		var rz := lerpf(0.053, 0.046, t) * flare
		var row := []
		for j in 16:
			var a := TAU * j / 16.0
			var keel := 0.006 * exp(-pow(wrapf(a - PI * 0.5, -PI, PI) / 0.3, 2.0))
			row.append(Vector3(cc.x + cos(a) * rx, cc.y, cc.z + sin(a) * (rz + keel)) * m)
		rows.append(row)
	var gout := func(p: Vector3) -> Vector3:
		var t := clampf((p.y - 0.148) / 0.2, 0.0, 1.0)
		var cc := (spine[0] as Vector3).lerp(spine[2], t) * m
		return Vector3(p.x - cc.x, 0.0, p.z - cc.z)
	_pp(b, "steel", G_STEEL)
	_shell(b, rows, gout, 0.004, true)
	# the folded cuff at its top, and a rolled rim at the bottom
	var top := []
	var bot := []
	for j in 16:
		var a := TAU * j / 16.0
		top.append(Vector3(0.16 + cos(a) * 0.056, 0.346, -0.026 + sin(a) * 0.052) * m)
		bot.append(Vector3(0.152 + cos(a) * 0.0655, 0.149, -0.068 + sin(a) * 0.0635) * m)
	_pp(b, "leather", G_LEATHER)
	_loop(b, top, gout, 0.0075, 0.022, 7, true, 0.7)
	_pp(b, "steel_dark", G_STEEL)
	_loop(b, bot, gout, 0.0045, 0.0045, 5)
	# the sabaton (on the foot): a squarish shoe over the heel and instep, flat underneath
	b.use(SKF.rigid("foot" + s))
	var fc := Vector3(0.1453, 0.012, -0.034) * m
	_pp(b, "steel", G_STEEL)
	b.group()
	b.blob(fc, 8, 16, func(dd: Vector3) -> Vector3:
		var y := dd.y * 0.15 if dd.y > 0.0 else dd.y * 0.012
		# (narrowing toward its top, where it goes up inside the greave)
		var nar := 1.0 - 0.3 * smoothstep(0.55, 1.0, dd.y)
		var z := SKF._sp(dd.z, 0.72) * (0.1 if dd.z > 0.0 else 0.116) * nar
		var w := (0.054 + 0.006 * maxf(dd.z, 0.0)) * nar
		return Vector3(SKF._sp(dd.x, 0.7) * w, y, z))
	# rivet down its front
	_pp(b, "iron", G_IRON)
	for k in 2:
		SKF.knob(b, Vector3(0.1453, 0.1 - k * 0.032, -0.0 + k * 0.032) * m, Vector3.ONE * 0.0045, Basis(), 3, 5)


# ---------------------------------------------------------------- the gear's shader

const GEAR_SHADER := """
uniform vec3 shield_c = vec3(0.835, 1.886, -0.004);
uniform float shield_k = 1.0;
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

// one glowing crack in the helm's dome: a straight zigzag (never a noise's level line: those curl)
float seg(float yaw, float y, float rad, float y0, float y1, float a0, float a1, float zig, float i) {
	float t = clamp((y - y0) / (y1 - y0), 0.0, 1.0);
	float z = y * 40.0 + i * 0.41;
	float a = mix(a0, a1, t) + zig * 2.0 * (abs(fract(z) - 0.5) * 2.0 - 0.5);
	return max(abs(yaw - a) * rad, max(y0 - y, y - y1));
}
float helm_crack(vec3 q) {
	float yaw = atan(q.x, q.z + 0.03);
	float rad = length(vec2(q.x, q.z + 0.03));
	float d = seg(yaw, q.y, rad, 2.29, 2.395, 0.5, 0.85, 0.05, 0.0);
	d = min(d, seg(yaw, q.y, rad, 2.22, 2.37, -2.35, -2.0, 0.05, 1.0));
	d = min(d, seg(yaw, q.y, rad, 2.15, 2.3, 1.75, 1.45, 0.045, 2.0));
	return min(d, seg(yaw, q.y, rad, 2.335, 2.37, 0.84, 1.05, 0.03, 3.0));
}

// the buckler's emblem: two crossed bones, painted (q: across its face from its middle, metres)
float bones_d(vec2 q) {
	float d = 1.0;
	for (int i = 0; i < 2; i++) {
		float a = i == 0 ? 0.785 : -0.785;
		vec2 dir = vec2(cos(a), sin(a));
		vec2 nr = vec2(-dir.y, dir.x);
		float t = clamp(dot(q, dir), -0.052, 0.052);
		d = min(d, length(q - dir * t) - 0.0062);
		for (int e = -1; e <= 1; e += 2) {
			for (int k = -1; k <= 1; k += 2) {
				d = min(d, length(q - dir * (0.056 * float(e)) - nr * (0.0078 * float(k))) - 0.0092);
			}
		}
	}
	return d;
}

void fragment() {
	vec3 col = to_linear(vcol.rgb);
	float lit = vcol.a;
	float n1 = n3(rp * 14.0);
	float n2 = n3(rp * 52.0);
	float n4 = n3(rp * 160.0);
	float metal = 0.0;
	float rough = 0.75;
	float spec = 0.5;
	vec3 emit = vec3(0.0);
	float height = 0.0;
	vec3 ember = vec3(1.0, 0.2, 0.03);
	float fl = 0.85 + 0.15 * sin(TIME * 2.3 + rp.y * 70.0) * sin(TIME * 1.3 + rp.x * 40.0);
	float steel = max(max(is(10.0), is(17.0)), is(18.0));
	if (steel > 0.5) {
		// old steel: hammered and dull, grimy in patches, spots of rust, bright straight scratches
		col *= 0.85 + 0.28 * n1;
		float grime = smoothstep(0.5, 0.8, n3(rp * 6.0 + 5.0));
		col = mix(col, col * vec3(0.55, 0.5, 0.45), grime * 0.6);
		float rust = smoothstep(0.66, 0.82, n3(rp * 11.0 + 9.0)) * (1.0 - is(18.0) * 0.45);
		col = mix(col, vec3(0.16, 0.055, 0.02), rust * 0.75);
		float sc = 1.0 - smoothstep(0.0, 0.07, abs(fract(dot(rp, vec3(37.0, 23.0, -29.0)) + n1 * 1.5) - 0.5));
		sc *= smoothstep(0.6, 0.7, n3(rp * 20.0 + 2.0));
		col += vec3(0.1) * sc * (1.0 - rust);
		metal = 0.3 * (1.0 - rust);
		rough = mix(0.46 + 0.2 * n2, 0.85, rust);
		height = (n2 - 0.5) * 0.0016 - sc * 0.0005 + rust * n4 * 0.0014;
		if (is(18.0) > 0.5) {
			metal = 0.5;
			rough = 0.26 + 0.12 * n2;
			col *= 1.15;
		}
		if (is(17.0) > 0.5) {
			float cd = helm_crack(rp);
			float gap = aa(cd - 0.0013);
			float halo = exp(-pow(abs(cd / 0.005), 2.0));
			col = mix(col * (1.0 - 0.55 * halo), vec3(0.015, 0.005, 0.0), gap);
			emit += ember * (gap * 3.0 + halo * 0.4) * fl;
			height -= gap * 0.0012;
		}
	}
	if (is(11.0) > 0.5) {
		// rust: blotchy orange-brown, flaking, a little bare metal rubbed through
		col = mix(col, col * vec3(0.55, 0.45, 0.4), n1) * (0.8 + 0.35 * n4);
		float bare = smoothstep(0.7, 0.85, n3(rp * 9.0 + 1.0));
		col = mix(col, to_linear(vec3(0.45, 0.45, 0.47)), bare * 0.45);
		metal = 0.2 + 0.35 * bare;
		rough = 0.86 - 0.35 * bare;
		height = n4 * 0.0016 + n2 * 0.001;
	}
	if (is(12.0) > 0.5) {
		// leather: worn lighter in patches, a fine grain
		col *= 0.82 + 0.25 * n2;
		col = mix(col, col * 1.35, smoothstep(0.6, 0.85, n1) * 0.5);
		rough = 0.7 - 0.12 * n1;
		height = n4 * 0.0008;
	}
	if (is(13.0) > 0.5) {
		// cloth: a coarse weave, faded in patches
		float wv = sin((rp.x + rp.z) * 1300.0) * sin(rp.y * 1300.0);
		col *= 0.84 + 0.14 * n1 + 0.05 * wv;
		col = mix(col, col * vec3(1.15, 1.05, 1.05), smoothstep(0.55, 0.8, n3(rp * 8.0)) * 0.4);
		rough = 0.92;
		spec = 0.3;
		height = wv * 0.0003 + n2 * 0.0008;
	}
	if (is(14.0) > 0.5) {
		// horn: banded, polished at the tip
		col *= 0.75 + 0.3 * n1 + 0.12 * sin(rp.y * 500.0);
		rough = 0.42;
		height = sin(rp.y * 500.0) * 0.0004;
	}
	if (is(15.0) > 0.5) {
		// charred iron: near black, ashy, embers smouldering in it here and there
		col *= 0.6 + 0.55 * n1;
		col = mix(col, vec3(0.06, 0.055, 0.05), smoothstep(0.5, 0.75, n2) * 0.5);
		float sp = smoothstep(0.76, 0.84, n3(rp * 38.0)) * smoothstep(0.45, 0.65, n3(rp * 7.0 + 4.0));
		emit += ember * sp * 1.8 * fl;
		col = mix(col, vec3(0.3, 0.08, 0.02), sp);
		rough = 0.88;
		metal = 0.15;
		height = n4 * 0.002 - sp * 0.001;
	}
	if (is(16.0) > 0.5) {
		col *= 0.8 + 0.3 * n1;
		metal = 0.45;
		rough = 0.5 + 0.2 * n2;
		height = n4 * 0.0006;
	}
	if (is(19.0) > 0.5) {
		// the buckler's planks: grain along them, dark seams between, the painted bones and a red ring on its face
		vec2 q = vec2(rp.x - shield_c.x, rp.z - shield_c.z) / shield_k;
		float pl = q.x / 0.043 + 0.5;
		float seam = 1.0 - smoothstep(0.02, 0.06, abs(fract(pl) - 0.5) - 0.42);
		float grain = 0.5 + 0.5 * sin(q.y * 170.0 + n2 * 4.0 + floor(pl) * 2.3);
		col *= (0.75 + 0.35 * grain) * (0.85 + 0.25 * n1);
		col *= 1.0 - seam * 0.55;
		rough = 0.8;
		height = grain * 0.0006 - seam * 0.0015;
		if (rp.y > shield_c.y + 0.002) {
			float wear = smoothstep(0.58, 0.75, n3(rp * 34.0));
			float ring = aa(abs(length(q) - 0.093) - 0.0085);
			col = mix(col, to_linear(vec3(0.49, 0.1, 0.16)) * (0.85 + 0.2 * n2), ring * (1.0 - wear));
			float bones = aa(bones_d(q));
			col = mix(col, to_linear(vec3(0.91, 0.86, 0.75)) * (0.9 + 0.12 * n2), bones * (1.0 - wear));
			rough = mix(rough, 0.6, max(ring, bones) * (1.0 - wear));
		}
	}
	col *= mix(0.3, 1.0, lit);
	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = emit;
	AO = mix(0.4, 1.0, lit);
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
