# The tall Skeleton Minion (round 4, D; Ted, Dec 6: the KayKit characters rebuilt on the tall body): KayKit's
# Skeleton_Minion, the impish little gremlin of hell, drawn out to the tall skeleton figure (tall_skeleton.gd, SKF) as a
# gangly, goofy grunt: spindly bones (bulk 0.85), a big round skull a size too large for it with the glowing crack over
# its brow, a jaw that hangs open wider than the others', stubby little wings. Keeping who it is: a crest of charred,
# ember-streaked spikes down the back of the skull and a few more down its spine; a scorched rag shawl over its
# shoulders, knotted at the nape, with a glowing horned grin burned into its front (and a badly stitched patch); studded
# iron wristbands; a scrappy loin cloth on a rope belt, smouldering at the hem and split behind round its tail; a bony
# devil's tail curling up behind it with a glowing spade on the end; hooked black talons on its toes; and an iron cuff
# round one ankle with a broken chain dangling off it (it got away). Whimsy first (Ted: "whimsy is just as important
# as beauty"): an eager, rattly little dogsbody, not a horror.
#
# The bones are SKF's (and the tail's, in SKF's bone material, so it recolours with the skin slot); the gear is its own
# meshes in GEAR_SHADER, each piece rigid on the one bone it moves with (the shawl on the chest, a wristband on its
# forearm, the cuff on the shin, the talons on the toes, the tail and its spade on the hips). Only the loin cloth and
# the rope belt's loose ends blend: hips at the top, the thighs toward the hem (as the Warrior's loin cloth). Model space
# as tall_kit.gd: +Z its front, +X its left. Demons are drawn at 60%.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const SKF = preload("res://scripts/tall/tall_skeleton.gd")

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

# The figure as the Minion has it: a big goofy skull, gangly bones, a wide-open idle jaw, little wings, the cracked skull.
const OPTS := {"skull_k": 1.2, "bulk": 0.85, "jaw_open": 0.42, "wing_k": 0.7, "crack": 1.0}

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
	SKF.add(sk, slot, role, skin_hex, OPTS)
	var gm := gear_material()
	match slot:
		"head":
			K.hang(sk, "head", "MinionCrest", crest_mesh(), gm)
		"upper":
			K.put(sk, "MinionUpper", upper_mesh(), gm)
		"lower":
			K.put(sk, "MinionLower", lower_mesh(), gm)
			K.put(sk, "MinionTail", tail_mesh(), SKF.material(skin_hex, SKF.EYE_DEMON, OPTS["skull_k"], OPTS["crack"]))


# The bare skull's points (head-bone space): the team horns grow from it.
static func hull() -> PackedVector3Array:
	return SKF.hull(OPTS)


static func crown(h: PackedVector3Array) -> Node3D:
	return load("res://scripts/characters.gd")._crown("horns", ROLE, false, h)


static func wings(skin := "") -> Node3D:
	return SKF.wings(skin, OPTS)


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


# ---------------------------------------------------------------- the head: the crest down the back of the skull

static func crest_mesh() -> ArrayMesh:
	if _cache.has("crest"):
		return _cache["crest"]
	var b := K.Bag.new()
	b.use(SKF.rigid("head"))
	# [skull height (tables), length, root radius]: biggest in the middle, standing up and a little back like a mohawk, so a
	# row of teeth shows from behind (raked straight back they were dots seen from there)
	for s: Array in [[2.352, 0.05, 0.0125], [2.312, 0.068, 0.0155], [2.262, 0.076, 0.017], [2.205, 0.066, 0.015], [2.148, 0.048, 0.012]]:
		var on: Array = SKF.skull_surface(PI - 0.0005, s[0], OPTS)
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
vec3 to_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }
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
