extends RefCounted
# Skeleton Minion: an impish little gremlin of hell.
# head: a glowing crack branching over the brow, and a crest of charred spikes down the back of the skull with
#       ember streaks running up them (like the horns), the bone scorched and glowing where each bursts out.
# upper: a glowing "horned grin" brand burned into the mantle (or across the ribs when bare), charred spikes down
#        the spine, studded iron wristbands.
# lower: a swishing devil tail with a glowing spade, a scrappy loincloth (front and a split back flap round the
#        tail) with a smouldering hem, hooked black toe talons, an iron ankle cuff.
# Dec 2 (Ted: stuck-on slabs, floating bits): nothing here is placed by eyeballed offsets any more. Every piece is
# measured off the KayKit part it sits on (rays cast at the part's mesh in the bone's rest space, `_surface`):
# brands and cracks are strokes painted ON that surface a few mm proud, spikes are rooted inside it, bands are
# sized round the limb. Things on the torso and hips are skinned with the body's own bone weights, so they bend
# with it (see _built). The nose-ring, earring and snaggle fang (the floating white shapes) are gone.
# (Bone spaces in KayKit units: +Z is the front, +Y up, +X the character's left.)

const CH := "res://scripts/characters.gd"
const C_NAME := "Skeleton_Minion"
# The jaw opens and closes standing about (Ted, Dec 6; scripts/mouth_rig.gd): its hinge (model space at rest) and
# widest turn (radians).
const MouthRig = preload("res://scripts/mouth_rig.gd")
const JAW_HINGE := Vector3(0.0, 1.43, -0.04)
const JAW_OPEN := 0.42

const CHAR := Color(0.16, 0.08, 0.07)      # charred black-red (matches the horns)
const IRON := Color(0.36, 0.22, 0.14)      # rusted iron
const CLOTH := Color(0.36, 0.17, 0.12)     # scorched rag
const EMBER := Color(1.0, 0.22, 0.03)      # ember glow

static var _cache := {}


# ================================================================ head

static func head(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	if role == "demon":
		MouthRig.kaykit_jaw(sk, att, JAW_HINGE, JAW_OPEN)
	_place(sk, att, _built("head", bare, func(b: Dictionary) -> void: _head_parts(b)))


static func _head_parts(b: Dictionary) -> void:
	var tm := _surface(C_NAME, ["_Head"], "head")
	if tm == null:
		return
	var centre := Vector3(0, 0.52, -0.02)
	var proj := {"tm": tm, "c": centre}
	# The crack: from just over the right eye socket up over the brow toward the crown, jagged, with two forks.
	# (yaw, pitch) round the skull's middle; yaw < 0 is the character's right.
	var glow := _bucket(b, "", "glow")
	var soot := _bucket(b, "", "soot")
	var main := [Vector2(-0.4, 0.1), Vector2(-0.31, 0.22), Vector2(-0.37, 0.34), Vector2(-0.25, 0.47),
			Vector2(-0.3, 0.6), Vector2(-0.17, 0.74), Vector2(-0.21, 0.86), Vector2(-0.1, 0.98)]
	var forks := [[Vector2(-0.37, 0.34), Vector2(-0.48, 0.4), Vector2(-0.53, 0.52)],
			[Vector2(-0.25, 0.47), Vector2(-0.12, 0.5), Vector2(-0.06, 0.6)],
			[Vector2(-0.17, 0.74), Vector2(-0.3, 0.8)]]
	var main_path := _path(main, 4, false)
	_stroke(soot, proj, main_path, 0.064, 1, 0.002, 0.0)
	_stroke(glow, proj, main_path, 0.034, 1, 0.004, 0.005)
	for f in forks:
		var fp := _path(f, 4, false)
		_stroke(soot, proj, fp, 0.04, 2, 0.002, 0.0)
		_stroke(glow, proj, fp, 0.02, 2, 0.004, 0.004)
	# The crest: five charred spikes from the crown down to the nape, biggest in the middle, raked back
	var hell := _bucket(b, "", "hell")
	var crest := [[0.5, 0.12, 0.042], [0.82, 0.18, 0.055], [1.14, 0.21, 0.062], [1.46, 0.17, 0.054], [1.76, 0.11, 0.04]]
	for s in crest:
		var a: float = s[0]   # from straight up toward the back
		var h := _hit(tm, centre + Vector3(0, cos(a), -sin(a)) * 3.0, -Vector3(0, cos(a), -sin(a)))
		if h.is_empty():
			continue
		_spike(hell, h[0], h[1], Vector3(0, -0.35, -1.0), s[1], s[2], 0.72)
		# the bone scorched round its root, with an ember seam where the spike bursts out of it
		var fr := _frame(tm, centre + Vector3(0, cos(a), -sin(a)) * 3.0, -Vector3(0, cos(a), -sin(a)))
		if fr.is_empty():
			continue
		var r0: float = s[2]
		var scorch := []
		var seam := []
		for k in 14:
			var t := TAU * k / 14.0
			scorch.append(Vector2(cos(t) * 0.78, sin(t)) * r0 * (1.2 + (0.14 if k % 2 == 0 else 0.0)))
		for k in 17:
			var t := TAU * k / 16.0
			seam.append(Vector2(cos(t) * 0.74, sin(t)) * r0 * 1.0)
		_blob(soot, fr, Vector2.ZERO, scorch, 0.0015, 0.001)
		_stroke(glow, fr, seam, 0.011, 0, 0.003, 0.002)


# ================================================================ upper

static func upper(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	_place(sk, att, _built("upper", bare, func(b: Dictionary) -> void: _upper_parts(b, bare)))


static func _upper_parts(b: Dictionary, bare: bool) -> void:
	var body := _surface(C_NAME, ["_Body"], "chest")
	# (skinned, so they bend with the mantle / ribs / spine exactly as those do: see _built)
	var glow := _bucket(b, "@_Body" if bare else "@_Cloak", "glow")
	var soot := _bucket(b, "@_Body" if bare else "@_Cloak", "soot")
	# The brand: a "horned grin" burned into the mantle's front (or seared across the ribs when bare)
	var on := body if bare else _surface(C_NAME, ["_Cloak"], "chest")
	if on != null:
		var proj := {"tm": on, "o": Vector3(0, 0.035 if not bare else 0.0, 0), "u": Vector3.RIGHT, "v": Vector3.UP,
				"d": Vector3.FORWARD}
		var k := 0.8 if bare else 1.0
		var strokes := _brand_design(k)
		for s in strokes:
			_stroke(soot, proj, s[0], s[1] * 2.0, s[2], 0.002, 0.0)
		for s in strokes:
			_stroke(glow, proj, s[0], s[1], s[2], 0.004, 0.005)
	# Charred spikes down the spine, low on the back under the wings
	var hell := _bucket(b, "@_Body", "hell")
	if body != null:
		for i in 3:
			var y := -0.4 + i * 0.1
			var h := _hit(body, Vector3(0, y, -2.0), Vector3.BACK)
			if not h.is_empty():
				_spike(hell, h[0], h[1], Vector3(0, -0.6, -0.4), 0.12 + 0.015 * i, 0.04, 0.75)
	# Studded iron wristbands, sized round each forearm
	for side in ["l", "r"]:
		var bone: String = "lowerarm." + side
		var arm := _surface(C_NAME, ["_ArmLeft" if side == "l" else "_ArmRight"], bone)
		if arm == null:
			continue
		var iron := _bucket(b, bone, "iron")
		var y := 0.17
		var rads := _girth(arm, y, 16)
		_band(iron, rads, y, 0.08, 0.022)
		for k in 3:
			var a := TAU * k / 3.0 + 0.5
			var i := int(round(a / TAU * 16.0)) % 16
			var r: float = rads[i] + 0.022
			var d := Vector3(cos(a), 0, sin(a))
			var pts := [Vector3(0, y, 0) + d * (r - 0.01), Vector3(0, y, 0) + d * (r + 0.025), Vector3(0, y, 0) + d * (r + 0.05)]
			_tube(iron, pts, [0.022, 0.014, 0.0], 6, Vector3.UP)


# The horned grin, in metres on the brand's plane (x right, y up): [path, width, taper]
static func _brand_design(k: float) -> Array:
	var out := []
	var ring := []
	for i in 25:
		var a := TAU * i / 24.0
		ring.append(Vector2(sin(a), cos(a)) * 0.085 * k)
	out.append([ring, 0.022 * k, 0])
	for sd in [-1.0, 1.0]:
		# a horn sweeping up and out from the face, its tip hooking in
		out.append([_path([Vector2(sd * 0.055, 0.065) * k, Vector2(sd * 0.1, 0.11) * k, Vector2(sd * 0.115, 0.17) * k,
				Vector2(sd * 0.09, 0.205) * k], 5, true), 0.034 * k, 2])
		# a slanted, angry eye
		out.append([_path([Vector2(sd * 0.052, 0.038) * k, Vector2(sd * 0.018, 0.014) * k], 4, false), 0.024 * k, 1])
	# the grin, turned up at the corners, with two little fangs
	out.append([_path([Vector2(-0.058, -0.006) * k, Vector2(-0.03, -0.038) * k, Vector2(0, -0.048) * k,
			Vector2(0.03, -0.038) * k, Vector2(0.058, -0.006) * k], 4, true), 0.018 * k, 1])
	for sd in [-1.0, 1.0]:
		out.append([_path([Vector2(sd * 0.022, -0.04) * k, Vector2(sd * 0.018, -0.068) * k], 3, false), 0.016 * k, 2])
	return out


# ================================================================ lower

static func lower(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	_place(sk, att, _built("lower", bare, func(b: Dictionary) -> void: _lower_parts(b)))


static func _lower_parts(b: Dictionary) -> void:
	# (the hips belong to the upper body: measure on the Minion's own, which every skeleton's matches closely)
	var hips := _surface(C_NAME, ["_Body", "_LegLeft", "_LegRight"], "hips")
	if hips == null:
		return
	# Devil tail out of the small of the back
	var root := _hit(hips, Vector3(0, 0.03, -2.0), Vector3.BACK)
	var p0: Vector3 = root[0] if not root.is_empty() else Vector3(0, 0.03, -0.2)
	_tail(_bucket(b, "@_Body", "tail"), p0 + Vector3(0, 0, 0.04))
	# Scrappy loincloth: a front flap and a back flap split round the tail, draped over the hips and thighs
	var cloth := _bucket(b, "@_Body", "cloth")
	_drape(cloth, hips, 1.0, -0.17, 0.17, 0.1, 0.36, 11)
	_drape(cloth, hips, -1.0, -0.17, -0.035, 0.1, 0.27, 23)
	_drape(cloth, hips, -1.0, 0.035, 0.17, 0.1, 0.25, 29)
	# Hooked black talons on the toes (toes bone: local +Y = forward, +Z = up)
	for side in ["l", "r"]:
		var bone: String = "toes." + side
		var foot := _surface(C_NAME, ["_LegLeft" if side == "l" else "_LegRight"], bone)
		if foot == null:
			continue
		var claws := _bucket(b, bone, "talon")
		for k in 3:
			var x := (k - 1) * 0.065
			var h := _hit(foot, Vector3(x, 1.0, 0.035), Vector3.DOWN)
			if h.is_empty():
				continue
			var at: Vector3 = h[0] - Vector3(0, 0.02, 0)
			var pts := []
			var rr := []
			for i in 7:
				var t := i / 6.0
				pts.append(at + Vector3(x * 0.25 * t, 0.085 * t, 0.015 - 0.075 * t * t))
				rr.append(0.03 * pow(1.0 - t, 0.8))
			_tube(claws, pts, rr, 6, Vector3.UP)
	# Iron cuff above the right ankle (lowerleg: local +Y runs down the leg)
	var leg := _surface(C_NAME, ["_LegRight"], "lowerleg.r")
	if leg != null:
		var iron := _bucket(b, "lowerleg.r", "iron")
		var y := 0.11
		var rads := _girth(leg, y, 16)
		_band(iron, rads, y, 0.065, 0.022)
		# rivets
		for k in 4:
			var a := TAU * k / 4.0 + PI / 4.0
			var i := int(round(a / TAU * 16.0)) % 16
			var d := Vector3(cos(a), 0, sin(a))
			var c := Vector3(0, y, 0) + d * (float(rads[i]) + 0.02)
			_tube(iron, [c, c + d * 0.012, c + d * 0.02], [0.014, 0.011, 0.0], 6, Vector3.UP)


# The tail: a tapering tube from inside the back, out, down and up into an S, then a plump spade.
# UV.y runs 0 at the root to 1 at the spade's tip (the shader heats the last stretch).
static func _tail(st: SurfaceTool, root: Vector3) -> void:
	var path := Curve3D.new()
	var r := root
	path.add_point(r, Vector3.ZERO, Vector3(0, -0.04, -0.1))
	path.add_point(r + Vector3(0.03, -0.1, -0.22), Vector3(0, 0.03, 0.08), Vector3(0, -0.03, -0.1))
	path.add_point(r + Vector3(0.1, -0.02, -0.46), Vector3(-0.03, -0.08, 0.06), Vector3(0.03, 0.08, -0.06))
	path.add_point(r + Vector3(0.16, 0.16, -0.54), Vector3(-0.02, -0.08, -0.02), Vector3.ZERO)
	var length := path.get_baked_length()
	var pts := []
	var rr := []
	var n := 18
	for i in n + 1:
		var t := float(i) / n
		pts.append(path.sample_baked(t * length))
		rr.append(lerpf(0.058, 0.022, pow(t, 0.8)))
	_tube(st, pts, rr, 8, Vector3.RIGHT, 1.0, 0.0, 0.88)
	# Spade: a plump arrowhead, thickest along its spine, lying in the tail's bending plane
	var end: Vector3 = pts[-1]
	var dir: Vector3 = (end - pts[-2]).normalized()
	var side := dir.cross(Vector3(1, 0, 0.3).normalized()).normalized()
	var flat := dir.cross(side).normalized()
	var outline := []   # (across, along)
	var shape := [Vector2(0, -0.02), Vector2(0.045, -0.04), Vector2(0.1, 0.03), Vector2(0.055, 0.1), Vector2(0, 0.2),
			Vector2(-0.055, 0.1), Vector2(-0.1, 0.03), Vector2(-0.045, -0.04)]
	for i in shape.size():
		var a: Vector2 = shape[i]
		var b2: Vector2 = shape[(i + 1) % shape.size()]
		for k in 3:
			outline.append(a.lerp(b2, k / 3.0))
	var mid := Vector2(0, 0.05)
	for f in [1.0, -1.0]:
		for i in outline.size():
			var a: Vector2 = outline[i]
			var c2: Vector2 = outline[(i + 1) % outline.size()]
			var pts3 := []
			var uvs := []
			for q in [a, a.lerp(mid, 0.5), mid, c2.lerp(mid, 0.5), c2]:
				var v: Vector2 = q
				var edge := clampf(1.0 - (v - mid).length() / 0.12, 0.0, 1.0)
				pts3.append(end + side * v.x + dir * v.y + flat * f * (0.004 + 0.026 * pow(edge, 0.7)))
				uvs.append(Vector2(0.5, 0.9 + 0.1 * clampf(v.y / 0.2, 0.0, 1.0)))
			var o: Vector3 = flat * f
			_tri(st, pts3[0], pts3[1], pts3[3], o, uvs[0], uvs[1], uvs[3])
			_tri(st, pts3[0], pts3[3], pts3[4], o, uvs[0], uvs[3], uvs[4])
			_tri(st, pts3[1], pts3[2], pts3[3], o, uvs[1], uvs[2], uvs[3])
	# the rim between the two faces
	for i in outline.size():
		var a: Vector2 = outline[i]
		var c2: Vector2 = outline[(i + 1) % outline.size()]
		var pa := end + side * a.x + dir * a.y
		var pc := end + side * c2.x + dir * c2.y
		var o := (side * (a.x + c2.x) + dir * (a.y + c2.y - 2.0 * mid.y)).normalized()
		var u := Vector2(0.5, 1.0)
		_tri(st, pa + flat * 0.004, pa - flat * 0.004, pc - flat * 0.004, o, u, u, u)
		_tri(st, pa + flat * 0.004, pc - flat * 0.004, pc + flat * 0.004, o, u, u, u)


# A ragged cloth flap draped from y = top down `drop`, from x0 to x1, on the front (face = 1) or back (-1):
# every point sits just off the hips / thighs where they bulge, and hangs straight where they don't.
# Colour red marks the smouldering hem.
static func _drape(st: SurfaceTool, tm: TriangleMesh, face: float, x0: float, x1: float, top: float, drop: float, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var cols := 8
	var rows := 7
	var hem := []
	for i in cols + 1:
		hem.append(drop * (0.85 + (rng.randf_range(0.0, 0.25) if i % 2 == 1 else 0.0)) * (1.0 - 0.18 * absf(float(i) / cols - 0.5) * 2.0))
	var grid := []
	var hang := 0.0
	for i in cols + 1:
		var x := lerpf(x0, x1, float(i) / cols)
		var h := _hit(tm, Vector3(x, top, face * 2.0), Vector3(0, 0, -face))
		if not h.is_empty():
			hang = maxf(hang, (h[0] as Vector3).z * face)
	for j in rows + 1:
		var row := []
		for i in cols + 1:
			var x := lerpf(x0, x1, float(i) / cols)
			var y: float = top - hem[i] * float(j) / rows
			# (soft folds that deepen toward the hem)
			var z := hang + 0.012 + 0.025 * float(j) / rows + 0.01 * sin(x * 55.0 + sd) * float(j) / rows
			var h := _hit(tm, Vector3(x, y, face * 2.0), Vector3(0, 0, -face))
			if not h.is_empty():
				z = maxf(z, (h[0] as Vector3).z * face + 0.014)
			if j == rows:
				x += rng.randf_range(-0.008, 0.008)
			row.append(Vector3(x, y, z * face))
		grid.append(row)
	for j in rows:
		for i in cols:
			var a: Vector3 = grid[j][i]
			var b2: Vector3 = grid[j][i + 1]
			var c: Vector3 = grid[j + 1][i]
			var d: Vector3 = grid[j + 1][i + 1]
			var o := Vector3(0, 0, face)
			var g0 := _hem_glow(j, rows)
			var g1 := _hem_glow(j + 1, rows)
			var ua := Vector2(a.x, a.y)
			_tri(st, a, c, d, o, Vector2(a.x, a.y), Vector2(c.x, c.y), Vector2(d.x, d.y), Color(g0, 0, 0), Color(g1, 0, 0), Color(g1, 0, 0))
			_tri(st, a, d, b2, o, ua, Vector2(d.x, d.y), Vector2(b2.x, b2.y), Color(g0, 0, 0), Color(g1, 0, 0), Color(g0, 0, 0))


static func _hem_glow(j: int, rows: int) -> float:
	return clampf((float(j) / rows - 0.62) / 0.38, 0.0, 1.0)


# ================================================================ toolkit
# (the same in skeleton_rogue.gd)

# A part's surface (meshes named ...suffix, and anything hung on bone `hung`) in `bone`'s rest space, to cast
# rays at. Cached: the KayKit meshes never change.
static func _surface(c: String, suffixes: Array, bone: String, hung := "") -> TriangleMesh:
	var key := "srf|%s|%s|%s|%s" % [c, ",".join(suffixes), bone, hung]
	if _cache.has(key):
		return _cache[key]
	var CS = load(CH)
	var tm: TriangleMesh = null
	var src: Node = CS._source(c)
	var sk: Skeleton3D = CS._skeleton_of(src) if src else null
	if sk != null and sk.find_bone(bone) >= 0:
		var to_bone := sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse()
		var parts := []
		for p in CS._parts(c, suffixes):
			parts.append([p, to_bone * (p as Node3D).transform])
		if hung != "" and sk.find_bone(hung) >= 0:
			for m in CS._attached(c, hung):
				parts.append([m, to_bone * sk.get_bone_global_rest(sk.find_bone(hung)) * (m as Node3D).transform])
		var faces := PackedVector3Array()
		for pr in parts:
			var xf: Transform3D = pr[1]
			for v in (pr[0] as MeshInstance3D).mesh.get_faces():
				faces.append(xf * v)
		if not faces.is_empty():
			tm = TriangleMesh.new()
			tm.create_from_faces(faces)
	_cache[key] = tm
	return tm


# A ray at a surface: [point, outward normal], or [] if it misses
static func _hit(tm: TriangleMesh, from: Vector3, dir: Vector3) -> Array:
	if tm == null:
		return []
	var r := tm.intersect_ray(from, dir.normalized())
	if r.is_empty():
		return []
	var n: Vector3 = (r["normal"] as Vector3).normalized()
	if n.dot(dir) > 0.0:
		n = -n
	return [r["position"], n]


# A flat painting frame where a ray meets a surface: o on it, u to the viewer's right and v up as seen facing it,
# d into it (for _land)
static func _frame(tm: TriangleMesh, from: Vector3, dir: Vector3) -> Dictionary:
	var h := _hit(tm, from, dir)
	if h.is_empty():
		return {}
	var n: Vector3 = h[1]
	var u := Vector3.UP.cross(n)
	u = u.normalized() if u.length() > 0.01 else Vector3.RIGHT
	return {"tm": tm, "o": h[0], "u": u, "v": n.cross(u).normalized(), "d": -n}


# Where a design point lands. proj {"tm", "c"}: p is (yaw, pitch) round centre c, cast inward.
# proj {"tm", "o", "u", "v", "d"}: p is metres along u and v from o, cast along d from well outside.
static func _land(proj: Dictionary, p: Vector2) -> Array:
	if proj.has("c"):
		var dir := Vector3(sin(p.x) * cos(p.y), sin(p.y), cos(p.x) * cos(p.y))
		return _hit(proj["tm"], (proj["c"] as Vector3) + dir * 3.0, -dir)
	var d: Vector3 = proj["d"]
	var from: Vector3 = (proj["o"] as Vector3) + (proj["u"] as Vector3) * p.x + (proj["v"] as Vector3) * p.y - d * 2.0
	return _hit(proj["tm"], from, d)


# Points along a path through pts, `per` to each stretch: a smooth curve, or straight (jagged) stretches
static func _path(pts: Array, per: int, smooth: bool) -> Array:
	var out := []
	for i in pts.size() - 1:
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p0: Vector2 = pts[maxi(i - 1, 0)]
		var p3: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		for k in per:
			var t := float(k) / per
			out.append(p1.cubic_interpolate(p2, p0, p3, t) if smooth else p1.lerp(p2, t))
	out.append(pts[-1])
	return out


# A stroke painted on a surface: a rounded bead w wide, `lift` proud of it plus `bead` higher along its middle,
# edges tucked just under the surface. taper 0 = even, 1 = to a point at both ends, 2 = to a point at the end.
# flat = a strap instead: `lift` thick with a flat top, every point across it set on the surface (it bends
# round the body). UV.x runs -0.5..0.5 across (the ember's rim), UV.y along in metres. It breaks where the
# surface jumps (a gap between ribs) or the ray misses.
static func _stroke(st: SurfaceTool, proj: Dictionary, path: Array, w: float, taper := 1, lift := 0.004, bead := 0.005, flat := false) -> void:
	var n := path.size()
	if flat and not proj.has("c"):
		_strap(st, proj, path, w, taper, lift)
		return
	var run := []
	var scale := 0.45 if proj.has("c") else 1.0   # (radians round a head to metres, roughly)
	for i in n:
		var h := _land(proj, path[i])
		var t := float(i) / maxf(n - 1, 1)
		if not h.is_empty() and not run.is_empty():
			var last: Array = run[-1]
			var ds: float = (path[i] as Vector2).distance_to(path[i - 1]) * scale
			if (last[0] as Vector3).distance_to(h[0]) > ds * 3.0 + 0.02 or (last[1] as Vector3).dot(h[1]) < 0.2:
				_stroke_run(st, proj, run, w, taper, lift, bead, flat)
				run = []
		if h.is_empty():
			_stroke_run(st, proj, run, w, taper, lift, bead, flat)
			run = []
			continue
		run.append([h[0], h[1], t])
	_stroke_run(st, proj, run, w, taper, lift, bead, flat)


# A strap laid along a path (a frame projection): never breaks; where the surface dips away under it (a hole,
# the gap between ribs) it spans straight across from the high points either side, as a strap would.
static func _strap(st: SurfaceTool, proj: Dictionary, path: Array, w: float, taper: int, thick: float) -> Array:
	var d: Vector3 = proj["d"]
	var od: float = (proj["o"] as Vector3).dot(d)
	var hits := []
	var depth := []
	for q in path:
		var h := _land(proj, q)
		hits.append(h)
		depth.append(INF if h.is_empty() else (h[0] as Vector3).dot(d))
	var reach := 7
	var run := []
	for i in path.size():
		if hits[i].is_empty():
			continue
		var lo_l := INF
		var lo_r := INF
		for j in range(maxi(i - reach, 0), i + 1):
			lo_l = minf(lo_l, depth[j])
		for j in range(i, mini(i + reach + 1, path.size())):
			lo_r = minf(lo_r, depth[j])
		var dd: float = minf(depth[i], maxf(lo_l, lo_r))
		var q: Vector2 = path[i]
		var base: Vector3 = (proj["o"] as Vector3) + (proj["u"] as Vector3) * q.x + (proj["v"] as Vector3) * q.y
		var nrm: Vector3 = hits[i][1]
		if dd < float(depth[i]) - 0.003:
			nrm = -d
		run.append([base + d * (dd - od), nrm, float(i) / maxf(path.size() - 1, 1)])
	return _stroke_run(st, proj, run, w, taper, thick, 0.0, true)


static func _taper(t: float, mode: int) -> float:
	match mode:
		1:
			return maxf(pow(sin(PI * t), 0.55), 0.06)
		2:
			return maxf(pow(1.0 - t, 0.6), 0.05) * minf(1.0, 0.55 + t * 6.0)
	return 1.0


static func _stroke_run(st: SurfaceTool, proj: Dictionary, run: Array, w: float, taper: int, lift: float, bead: float, flat: bool) -> Array:
	if run.size() < 2:
		return []
	var lat := [-1.0, -1.0, -0.5, 0.0, 0.5, 1.0, 1.0] if not flat else [-1.0, -1.0, -0.85, 0.0, 0.85, 1.0, 1.0]
	if not flat and w < 0.03:
		lat = [-1.0, -1.0, 0.0, 1.0, 1.0]   # (thin strokes: a plain ridge is enough)
	var rows := []
	var bases := []
	var dist := 0.0
	for i in run.size():
		var p: Vector3 = run[i][0]
		var nn: Vector3 = run[i][1]
		var nb: Vector3 = (run[maxi(i - 1, 0)][1] as Vector3) + nn * 2.0 + (run[mini(i + 1, run.size() - 1)][1] as Vector3)
		nn = nb.normalized()
		var tg: Vector3 = (run[mini(i + 1, run.size() - 1)][0] as Vector3) - (run[maxi(i - 1, 0)][0] as Vector3)
		var side := tg.cross(nn).normalized()
		if i > 0:
			dist += p.distance_to(run[i - 1][0])
		var ww := w * 0.5 * _taper(run[i][2], taper)
		var row := []
		for k in lat.size():
			var s: float = lat[k]
			var edge := k == 0 or k == lat.size() - 1
			var hgt := -0.004 if edge else (lift + bead * (1.0 - s * s) if not flat else lift * (0.75 if absf(s) > 0.99 else 1.0))
			var q := p + side * s * ww
			var qn := nn
			if flat:
				var hq := _hit(proj["tm"], q + nn * 0.12, -nn)
				if not hq.is_empty() and ((hq[0] as Vector3) - q).dot(nn) > -0.012 and (hq[0] as Vector3).distance_to(q) < 0.08:
					q = hq[0]
					qn = ((hq[1] as Vector3) + nn).normalized()
			row.append([q + qn * hgt, Vector2(s * 0.5, dist)])
		rows.append(row)
		bases.append(p - nn * 0.05)
	for i in rows.size() - 1:
		for k in lat.size() - 1:
			var a: Array = rows[i][k]
			var b: Array = rows[i][k + 1]
			var c: Array = rows[i + 1][k]
			var d: Array = rows[i + 1][k + 1]
			var o: Vector3 = ((a[0] as Vector3) + (d[0] as Vector3)) * 0.5 - (bases[i] as Vector3)
			_tri(st, a[0], b[0], d[0], o, a[1], b[1], d[1])
			_tri(st, a[0], d[0], c[0], o, a[1], d[1], c[1])
	return rows


# Running stitches along a strap's top (rows from _stroke_run, flat): a short raised dash every other stretch at
# each place across in `lat` (-0.85..0.85). UV.x runs across the dash (an ember thread's rim).
static func _stitches(st: SurfaceTool, rows: Array, lat: Array) -> void:
	for i in range(0, rows.size() - 1, 2):
		for L in lat:
			var ends := []
			for r in [rows[i], rows[i + 1]]:
				var x := (float(L) + 0.85) / 1.7 * 2.0   # 0..2 over the top points 2, 3, 4
				var k := 2 + mini(int(x), 1)
				var f := x - float(k - 2)
				ends.append((r[k][0] as Vector3).lerp(r[k + 1][0], f))
			var a: Vector3 = ends[0]
			var b: Vector3 = ends[1]
			var along := b - a
			var top: Vector3 = (rows[i][4][0] as Vector3) - (rows[i][2][0] as Vector3)
			var n := top.cross(along).normalized()
			if n.dot((rows[i][3][0] as Vector3) - (rows[i][0][0] as Vector3)) < 0.0:
				n = -n
			var sd := top.normalized() * 0.0028
			a += along * 0.15 + n * 0.0012
			b -= along * 0.15 - n * 0.0012
			_tri(st, a - sd, a + sd, b + sd + n * 0.0008, n, Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1))
			_tri(st, a - sd, b + sd + n * 0.0008, b - sd, n, Vector2(-0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1))


# A strap's top middle: [point, outward normal] per row
static func _strap_top(rows: Array) -> Array:
	var out := []
	for i in rows.size():
		var r: Array = rows[i]
		var nxt: Array = rows[mini(i + 1, rows.size() - 1)]
		var prv: Array = rows[maxi(i - 1, 0)]
		var across := (r[4][0] as Vector3) - (r[2][0] as Vector3)
		var along := (nxt[3][0] as Vector3) - (prv[3][0] as Vector3)
		var n := across.cross(along).normalized()
		if n.dot((r[3][0] as Vector3) - (r[0][0] as Vector3)) < 0.0:
			n = -n
		out.append([r[3][0], n])
	return out


# The point (and normal) s metres along a strap's top
static func _along(top: Array, arc: Array, s: float) -> Array:
	for i in range(1, top.size()):
		if float(arc[i]) >= s or i == top.size() - 1:
			var f := clampf((s - float(arc[i - 1])) / maxf(float(arc[i]) - float(arc[i - 1]), 0.0001), 0.0, 1.0)
			return [(top[i - 1][0] as Vector3).lerp(top[i][0], f), ((top[i - 1][1] as Vector3) + (top[i][1] as Vector3)).normalized()]
	return top[0]


# A filled shape painted on a surface round design point c: outline is points relative to c, in order round it.
# A low dome `lift` + `bead` proud in the middle, edge tucked under; UV.x 0 in the middle to 0.5 at the edge.
static func _blob(st: SurfaceTool, proj: Dictionary, c: Vector2, outline: Array, lift := 0.004, bead := 0.004) -> void:
	var ch := _land(proj, c)
	if ch.is_empty():
		return
	var cn: Vector3 = ch[1]
	var fr := [0.55, 1.0, 1.0]
	var hgt := [lift + bead * 0.7, lift, -0.004]
	var grid := []
	for r in fr.size():
		var row := []
		for k in outline.size():
			var h := _land(proj, c + (outline[k] as Vector2) * float(fr[r]))
			if h.is_empty():
				h = ch
			row.append([(h[0] as Vector3) + (h[1] as Vector3) * float(hgt[r]), Vector2(float(fr[r]) * 0.5, 0.0)])
		grid.append(row)
	var top: Vector3 = (ch[0] as Vector3) + cn * (lift + bead)
	var base: Vector3 = (ch[0] as Vector3) - cn * 0.05
	var m := outline.size()
	for k in m:
		var k2 := (k + 1) % m
		_tri(st, top, grid[0][k][0], grid[0][k2][0], cn, Vector2.ZERO, grid[0][k][1], grid[0][k2][1])
		for r in fr.size() - 1:
			var a: Array = grid[r][k]
			var b: Array = grid[r][k2]
			var cc: Array = grid[r + 1][k]
			var d: Array = grid[r + 1][k2]
			var o: Vector3 = ((a[0] as Vector3) + (d[0] as Vector3)) * 0.5 - base
			_tri(st, a[0], b[0], d[0], o, a[1], b[1], d[1])
			_tri(st, a[0], d[0], cc[0], o, a[1], d[1], cc[1])


# A curved spike rooted in a surface at p (normal nrm), raking toward `rake`: L long, r0 thick at the root,
# `flat` its side-to-side squash. UV.x round it, UV.y 0 at the root to 1 at the tip.
static func _spike(st: SurfaceTool, p: Vector3, nrm: Vector3, rake: Vector3, L: float, r0: float, flat := 1.0, sides := 8, segs := 8) -> void:
	var bend := rake - nrm * rake.dot(nrm)
	bend = bend.normalized() if bend.length() > 0.001 else Vector3.ZERO
	var root := p - nrm * 0.035
	var pts := []
	var rr := []
	for i in segs + 1:
		var t := float(i) / segs
		pts.append(root + nrm * (L + 0.035) * t + bend * L * 0.45 * t * t)
		rr.append(r0 * (pow(1.0 - t, 0.9) + 0.3 * pow(1.0 - t, 6.0)))
	_tube(st, pts, rr, sides, bend if bend != Vector3.ZERO else Vector3.UP, flat)


# A tube along pts (Vector3) with radii (a 0 closes it to a point), `sides` round; up picks where UV.x = 0
# and which way `flat` squashes. UV.y runs v0..v1 along. The far end is capped.
static func _tube(st: SurfaceTool, pts: Array, radii: Array, sides: int, up: Vector3, flat := 1.0, v0 := 0.0, v1 := 1.0) -> void:
	var n := pts.size()
	var rings := []
	var x := Vector3.ZERO
	for i in n:
		var t: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		if i == 0:
			x = up.cross(t)
			if x.length() < 0.01:
				x = t.cross(Vector3.RIGHT if absf(t.x) < 0.9 else Vector3.UP)
		x = (x - t * x.dot(t)).normalized()
		var y := t.cross(x)
		var ring := []
		for k in sides + 1:
			var a := TAU * k / sides
			ring.append((pts[i] as Vector3) + (x * cos(a) * flat + y * sin(a)) * float(radii[i]))
		rings.append(ring)
	for i in n - 1:
		var va := lerpf(v0, v1, float(i) / (n - 1))
		var vb := lerpf(v0, v1, float(i + 1) / (n - 1))
		for k in sides:
			var ua := float(k) / sides
			var ub := float(k + 1) / sides
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][k + 1]
			var c: Vector3 = rings[i + 1][k]
			var d: Vector3 = rings[i + 1][k + 1]
			var o := (a + d) * 0.5 - ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
			if float(radii[i + 1]) < 0.0001:
				_tri(st, a, b, c, o, Vector2(ua, va), Vector2(ub, va), Vector2((ua + ub) * 0.5, vb))
			else:
				_tri(st, a, b, d, o, Vector2(ua, va), Vector2(ub, va), Vector2(ub, vb))
				_tri(st, a, d, c, o, Vector2(ua, va), Vector2(ub, vb), Vector2(ua, vb))
	if float(radii[n - 1]) >= 0.0001:
		var e: Vector3 = pts[n - 1]
		var t: Vector3 = (e - (pts[n - 2] as Vector3)).normalized()
		for k in sides:
			_tri(st, rings[n - 1][k], rings[n - 1][k + 1], e + t * float(radii[n - 1]) * 0.4, t,
					Vector2(0.5, v1), Vector2(0.5, v1), Vector2(0.5, v1))


# A lathe round xf's Y axis: prof is (radius, height) points, bottom to top on the outside (it faces outward
# that way). UV.x = radius / widest * 0.5 (an ember's hot middle to its rim), UV.y = height.
static func _lathe(st: SurfaceTool, prof: Array, sides: int, xf: Transform3D) -> void:
	var rmax := 0.0001
	for q in prof:
		rmax = maxf(rmax, (q as Vector2).x)
	for j in prof.size() - 1:
		var q0: Vector2 = prof[j]
		var q1: Vector2 = prof[j + 1]
		var e := Vector2(q1.y - q0.y, -(q1.x - q0.x))
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var p00 := xf * (d0 * q0.x + Vector3(0, q0.y, 0))
			var p10 := xf * (d1 * q0.x + Vector3(0, q0.y, 0))
			var p01 := xf * (d0 * q1.x + Vector3(0, q1.y, 0))
			var p11 := xf * (d1 * q1.x + Vector3(0, q1.y, 0))
			var o := xf.basis * ((d0 + d1).normalized() * e.x + Vector3(0, e.y, 0))
			var u0 := Vector2(q0.x / rmax * 0.5, q0.y)
			var u1 := Vector2(q1.x / rmax * 0.5, q1.y)
			if q0.x > 0.00001:
				_tri(st, p00, p10, p11, o, u0, u0, u1)
			if q1.x > 0.00001:
				_tri(st, p00, p11, p01, o, u0, u1, u1)


# A basis whose Y is n
static func _basis_y(n: Vector3) -> Basis:
	var y := n.normalized()
	var x := Vector3.UP.cross(y) if absf(y.y) < 0.95 else Vector3.RIGHT.cross(y)
	x = x.normalized()
	return Basis(x, y, x.cross(y))


# How far a limb's surface is from the bone's axis (local Y) at height y (the most over y +- span), at n angles
static func _girth(tm: TriangleMesh, y: float, n: int, span := 0.03) -> Array:
	var out := []
	for k in n:
		var a := TAU * k / n
		var d := Vector3(cos(a), 0, sin(a))
		var best := 0.0
		for j in 5:
			var h := _hit(tm, Vector3(0, y + span * (j / 2.0 - 1.0), 0) + d * 1.5, -d)
			if not h.is_empty():
				best = maxf(best, Vector2((h[0] as Vector3).x, (h[0] as Vector3).z).length())
		out.append(best if best > 0.0 else 0.1)
	# a knee, a heel or a boot's flare reaching out in one direction would balloon the band out into a slanted
	# hoop: cap every reading at a little over the usual one, then smooth out what's left (never inside it)
	var sorted := out.duplicate()
	sorted.sort()
	var cap: float = float(sorted[n / 2]) * 1.22
	for k in n:
		out[k] = minf(out[k], cap)
	var sm := []
	for k in n:
		sm.append(maxf(out[k], (float(out[(k + n - 1) % n]) + float(out[(k + 1) % n])) * 0.5))
	return sm


# A band round a limb (bone axis Y) at height y, h tall and `thick` thick, following its girth rads, its inner
# face just inside the skin, rounded top and bottom edges. UV.x runs -0.5..0.5 up it (an ember seam's rim).
static func _band(st: SurfaceTool, rads: Array, y: float, h: float, thick: float) -> void:
	var n := rads.size()
	var prof := [Vector2(-0.006, -0.5), Vector2(0.5, -0.5), Vector2(0.85, -0.42), Vector2(1.0, -0.25),
			Vector2(1.0, 0.25), Vector2(0.85, 0.42), Vector2(0.5, 0.5), Vector2(-0.006, 0.5)]
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var r0: float = float(rads[k]) - 0.004
		var r1: float = float(rads[(k + 1) % n]) - 0.004
		for j in prof.size() - 1:
			var q0: Vector2 = prof[j]
			var q1: Vector2 = prof[j + 1]
			var p00 := d0 * (r0 + q0.x * thick) + Vector3(0, y + q0.y * h, 0)
			var p01 := d0 * (r0 + q1.x * thick) + Vector3(0, y + q1.y * h, 0)
			var p10 := d1 * (r1 + q0.x * thick) + Vector3(0, y + q0.y * h, 0)
			var p11 := d1 * (r1 + q1.x * thick) + Vector3(0, y + q1.y * h, 0)
			var e := Vector2(q1.y - q0.y, -(q1.x - q0.x)).normalized()
			var o := (d0 + d1).normalized() * e.x + Vector3(0, e.y, 0)
			var u0 := float(k) / n
			var u1 := float(k + 1) / n
			_tri(st, p00, p10, p11, o, Vector2(q0.y, u0), Vector2(q0.y, u1), Vector2(q1.y, u1))
			_tri(st, p00, p11, p01, o, Vector2(q0.y, u0), Vector2(q1.y, u1), Vector2(q1.y, u0))


# One triangle, wound to face `out` (Godot's front faces are clockwise)
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO,
		uc := Vector2.ZERO, ca := Color(0, 0, 0), cb := Color(0, 0, 0), cc := Color(0, 0, 0)) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
		var tu := ub
		ub = uc
		uc = tu
		var tc := cb
		cb = cc
		cc = tc
	st.set_color(ca)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_color(cb)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_color(cc)
	st.set_uv(uc)
	st.add_vertex(c)


# ---------------- building, caching, placing

# Material buckets drawn with hard facets (blades)
const FLAT := ["steel"]


static func _bucket(b: Dictionary, bone: String, mat: String) -> SurfaceTool:
	var key := bone + "|" + mat
	if not b.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if mat in FLAT:
			st.set_smooth_group(0xFFFFFFFF)
		b[key] = st
	return b[key]


# The slot's meshes, built once: [[bone ("" = the slot's own), material name, mesh, skin, transform], ...].
# A bucket whose bone is "@<part suffix>[:<bone>]" is skinned: built in the slot bone's rest space like the rest, then moved
# into that KayKit part's own mesh space and given the bone weights of the part's nearest vertex, so it bends
# with the body exactly as the body does (straps across chest and belly, a belt, a loincloth: on one rigid bone
# they sank into the belly or stood off it as the spine bent).
static func _built(slot: String, bare: bool, make: Callable) -> Array:
	var key := "mesh|%s|%s" % [slot, bare]
	if not _cache.has(key):
		var b := {}
		make.call(b)
		var out := []
		for k in b:
			var bone := (k as String).get_slice("|", 0)
			var st: SurfaceTool = b[k]
			st.generate_normals()
			var m := st.commit()
			if m.get_surface_count() == 0:
				continue
			if bone.begins_with("@"):
				# "@<part>" (built in the slot's bone space) or "@<part>:<bone>" (built in that bone's space)
				var spec := bone.substr(1)
				var space: String = spec.get_slice(":", 1) if spec.contains(":") else SLOT_BONES[slot]
				var sk_m := _skinned(m, spec.get_slice(":", 0), space)
				if not sk_m.is_empty():
					out.append([bone, (k as String).get_slice("|", 1), sk_m[0], sk_m[1], sk_m[2]])
				continue
			out.append([bone, (k as String).get_slice("|", 1), m, null, Transform3D.IDENTITY])
		_cache[key] = out
	return _cache[key]


const SLOT_BONES := {"head": "head", "upper": "chest", "lower": "hips"}


# m (in `bone`'s rest space) as a skinned mesh riding on part `suffix` of this character: [mesh, skin, transform]
static func _skinned(m: ArrayMesh, suffix: String, bone: String) -> Array:
	var CS = load(CH)
	var src: Node = CS._source(C_NAME)
	var sk: Skeleton3D = CS._skeleton_of(src) if src else null
	var parts: Array = CS._parts(C_NAME, [suffix])
	if sk == null or parts.is_empty() or sk.find_bone(bone) < 0:
		return []
	var p: MeshInstance3D = parts[0]
	var xf := (sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse() * p.transform).affine_inverse()
	var src_arr := p.mesh.surface_get_arrays(0)
	var sv: PackedVector3Array = src_arr[Mesh.ARRAY_VERTEX]
	var sb: PackedInt32Array = src_arr[Mesh.ARRAY_BONES]
	var sw: PackedFloat32Array = src_arr[Mesh.ARRAY_WEIGHTS]
	if sv.is_empty() or sb.is_empty():
		return []
	var per := sb.size() / sv.size()
	var cell := 0.06
	var grid := {}
	for i in sv.size():
		var c := Vector3i((sv[i] / cell).floor())
		if not grid.has(c):
			grid[c] = []
		grid[c].append(i)
	var arr := m.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for i in verts.size():
		var v := xf * verts[i]
		verts[i] = v
		norms[i] = (xf.basis * norms[i]).normalized()
		var c := Vector3i((v / cell).floor())
		var best := -1
		var reach := 1
		while best < 0 and reach < 6:
			var bd := INF
			for dx in range(-reach, reach + 1):
				for dy in range(-reach, reach + 1):
					for dz in range(-reach, reach + 1):
						var cc := c + Vector3i(dx, dy, dz)
						if grid.has(cc):
							for j in grid[cc]:
								var d := v.distance_squared_to(sv[j])
								if d < bd:
									bd = d
									best = j
			reach += 1
		if best < 0:
			best = 0
		for k in per:
			bones.append(sb[best * per + k])
			weights.append(sw[best * per + k])
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	return [out, p.skin, p.transform]


static func _place(sk: Skeleton3D, att: BoneAttachment3D, parts: Array) -> void:
	var atts := {"": att}
	for p in parts:
		var bone: String = p[0]
		var mi := MeshInstance3D.new()
		mi.name = C_NAME + "_" + p[1]
		mi.mesh = p[2]
		mi.material_override = _material(p[1])
		if p[1] in ["glow", "soot", "patch"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if bone.begins_with("@"):
			mi.name += "_skinned"
			mi.skin = p[3]
			mi.transform = p[4]
			sk.add_child(mi)
			mi.skeleton = NodePath("..")
			continue
		if not atts.has(bone):
			var a := BoneAttachment3D.new()
			a.bone_name = bone
			sk.add_child(a)
			atts[bone] = a
		(atts[bone] as Node).add_child(mi)


# How many triangles each slot's extras cost (for the report / budget checks)
static func triangles(slot: String, bare: bool) -> int:
	var n := 0
	for p in _cache.get("mesh|%s|%s" % [slot, bare], []):
		var m: ArrayMesh = p[2]
		for s in m.get_surface_count():
			n += m.surface_get_array_len(s) / 3
	return n


# ---------------- materials

static func _material(name: String) -> Material:
	var key := "mat|" + name
	if _cache.has(key):
		return _cache[key]
	var m: ShaderMaterial
	match name:
		"glow":
			m = _shader_mat("glow", GLOW_SHADER)
			m.set_shader_parameter("col", Vector3(EMBER.r, EMBER.g, EMBER.b))
			m.set_shader_parameter("energy", 2.4)
		"hell":
			m = _hell(Color(0.035, 0.02, 0.02), Color(0.16, 0.045, 0.035), Color(1.0, 0.14, 0.02), 4.0, 0.55, 0.7, 0.7, 1.25, 0.0)
		"tail":
			m = _hell(Color(0.17, 0.025, 0.02), Color(0.3, 0.05, 0.035), Color(1.0, 0.2, 0.03), 3.0, 0.7, 0.35, 0.7, 0.0, 0.22)
		"talon":
			m = _hell(Color(0.03, 0.02, 0.02), Color(0.1, 0.05, 0.04), Color(0.08, 0.05, 0.04), 5.0, 0.0, 0.0, 0.8, 0.0, 0.0)
		"iron":
			m = _solid(IRON, 0.5, 0.55, 0.0)
		"soot":
			m = _solid(CHAR * 0.6, 0.95, 0.0, 4.0, true)
		_:   # cloth
			m = _solid(CLOTH, 0.92, 0.0, 2.0)
			m.set_shader_parameter("glow", 2.2)
	_cache[key] = m
	return m


static func _shader_mat(key: String, code: String) -> ShaderMaterial:
	var sk := "shader|" + key
	if not _cache.has(sk):
		var sh := Shader.new()
		sh.code = code.replace("//EMBER", load("res://scripts/skin_details/ember_glsl.gd").GLSL)
		_cache[sk] = sh
	var m := ShaderMaterial.new()
	m.shader = _cache[sk]
	return m


static func _hell(base: Color, crest: Color, tip: Color, rings: float, heat: float, cracks: float, gloss: float, streaks: float, sway: float) -> ShaderMaterial:
	var m := _shader_mat("hell", HELL_SHADER)
	m.set_shader_parameter("base_col", Vector3(base.r, base.g, base.b))
	m.set_shader_parameter("crest_col", Vector3(crest.r, crest.g, crest.b))
	m.set_shader_parameter("tip_col", Vector3(tip.r, tip.g, tip.b))
	m.set_shader_parameter("rings", rings)
	m.set_shader_parameter("heat_amount", heat)
	m.set_shader_parameter("crack_glow", cracks)
	m.set_shader_parameter("gloss", gloss)
	m.set_shader_parameter("streaks", streaks)
	m.set_shader_parameter("sway", sway)
	return m


# kind: 0 forged metal, 1 leather, 2 cloth, 3 bone, 4 soot, 5 polished steel
# (one_sided: for paint on a surface that is itself one-sided, like the cape: seen through its back it vanishes too)
static func _solid(c: Color, rough: float, metal: float, kind: float, one_sided := false) -> ShaderMaterial:
	var m := _shader_mat("solid1", SOLID_SHADER.replace("render_mode cull_disabled;", "")) if one_sided else _shader_mat("solid", SOLID_SHADER)
	m.set_shader_parameter("col", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("glow_col", Vector3(EMBER.r, EMBER.g, EMBER.b))
	return m


# Painted strokes: the shared ember (hot core, dark rim across the stroke's width, fire moving along it)
const GLOW_SHADER := """
shader_type spatial;
uniform vec3 col = vec3(1.0, 0.3, 0.05);
uniform float energy = 2.4;
varying vec3 sp;
//EMBER
void vertex() { sp = vec3(UV.x, 0.0, UV.y * 4.0); }
void fragment() {
	vec3 e = ember(col, sp, NORMAL, VIEW);
	ALBEDO = e * 0.3;
	EMISSION = e * energy;
	ROUGHNESS = 0.5;
}
"""

# Spikes: horn_crowns.gd's horn shader (dark keratin, growth rings, cracks, heat toward the tip, glowing streaks
# spiralling up), plus a swish for a tail. UV.x round, UV.y root (0) to tip (1).
const HELL_SHADER := """
shader_type spatial;
uniform vec3 base_col;
uniform vec3 crest_col;
uniform vec3 tip_col;
uniform float rings = 9.0;
uniform float heat_amount = 1.0;
uniform float crack_glow = 0.5;
uniform float gloss = 0.5;
uniform float streaks = 0.0;
uniform float sway = 0.0;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	if (sway > 0.0) {
		float t = UV.y;
		VERTEX.x += sin(TIME * 2.6 + t * 4.0) * t * t * sway;
		VERTEX.y += sin(TIME * 1.7 + t * 3.0) * t * t * sway * 0.35;
	}
}
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float u = UV.y;
	float ring = rings > 0.0 ? 0.5 + 0.5 * cos(6.28318 * u * rings) : 0.5;
	float ridge = pow(ring, 6.0);
	float groove = smoothstep(0.3, 0.0, ring) * step(0.5, rings);
	float g = n3(lp * 60.0);
	float g2 = n3(lp * 180.0);
	float fine = 0.5 + 0.5 * sin(u * 70.0 + g * 5.0);
	vec3 col = mix(base_col * 0.7, base_col * 1.3, g);
	col = mix(col, crest_col, ridge * 0.7 * (1.0 - smoothstep(0.75, 0.95, u)));
	col *= (1.0 - groove * 0.5) * (0.84 + 0.16 * fine) * (0.75 + 0.25 * g2);
	float crack = 1.0 - smoothstep(0.0, 0.05, abs(n3(lp * vec3(28.0, 90.0, 28.0) + vec3(0.0, u * 6.0, 0.0)) - 0.5));
	crack *= smoothstep(0.45, 0.6, n3(lp * 18.0 + 3.0)) * crack_glow;
	col *= 1.0 - crack * 0.7;
	float tipw = smoothstep(0.55, 1.0, u);
	col = mix(col, tip_col * (heat_amount > 0.0 ? 0.3 : 1.0), tipw * 0.85);
	float flick = 0.85 + 0.15 * sin(TIME * 3.0 + u * 12.0) * sin(TIME * 1.7 + 2.0);
	float glow = heat_amount * (pow(tipw, 3.0) * 2.0 + groove * tipw) + crack * (0.4 + heat_amount) * 1.4;
	if (streaks > 0.0) {
		float sv = fract(UV.x * 3.0 - u * streaks + 0.06 * sin(u * 40.0 + g * 6.0));
		float streak = 1.0 - smoothstep(0.0, 0.08, abs(sv - 0.5));
		streak *= 0.35 + 0.65 * smoothstep(0.0, 0.7, u);
		col = mix(col, tip_col * 0.35, streak * 0.8);
		glow += streak * 1.8;
	}
	ALBEDO = col;
	EMISSION = tip_col * glow * flick;
	ROUGHNESS = mix(0.9, 0.35, gloss * (0.5 + 0.5 * ridge));
	SPECULAR = 0.25 + 0.3 * gloss;
	float height = fine * 0.001 - groove * 0.003 - crack * 0.004 + g2 * 0.0015;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
"""

# Iron, leather, cloth, bone, soot, steel: a colour with its own fine detail and relief. Colour red in the mesh
# = a smouldering edge (dark scorch, then embers).
const SOLID_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 col = vec3(0.5);
uniform float rough = 0.7;
uniform float metal = 0.0;
uniform float kind = 0.0;
uniform vec3 glow_col = vec3(1.0, 0.22, 0.03);
uniform float glow = 0.0;
varying vec3 lp;
varying float gl;
//EMBER
void vertex() { lp = VERTEX; gl = COLOR.r; }
void fragment() {
	float n1 = em_n(lp * 38.0);
	float n2 = em_n(lp * 150.0);
	vec3 c = pow(max(col, vec3(0.0)), vec3(2.2));
	float h = 0.0;
	float r = rough;
	if (kind < 0.5) {
		float pit = smoothstep(0.62, 0.75, n2);
		float rust = smoothstep(0.45, 0.8, em_n(lp * 14.0 + 7.0));
		c = mix(c * (0.8 + 0.4 * n1), pow(vec3(0.42, 0.2, 0.09), vec3(2.2)), rust * 0.6) * (1.0 - pit * 0.45);
		h = n1 * 0.003 - pit * 0.003;
		r = mix(rough, 0.92, rust);
	} else if (kind < 1.5) {
		c *= 0.82 + 0.3 * n1;
		h = n2 * 0.002 + n1 * 0.002;
	} else if (kind < 2.5) {
		float wv = sin(UV.x * 520.0) * sin(UV.y * 520.0);
		c *= 0.8 + 0.3 * n1 + 0.08 * wv;
		h = wv * 0.001 + n1 * 0.002;
	} else if (kind < 3.5) {
		c *= 0.9 + 0.15 * n1;
		h = n1 * 0.002 - smoothstep(0.7, 0.8, n2) * 0.003;
	} else if (kind < 4.5) {
		c *= 0.6 + 0.7 * n2;
		h = n2 * 0.002;
	} else {
		float brush = em_n(vec3(UV.x * 40.0, UV.y * 400.0, 0.0));
		c *= 0.88 + 0.12 * brush;
		r = rough + 0.1 * brush;
	}
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = metal;
	if (gl > 0.001 && glow > 0.0) {
		float burn = gl + (n1 - 0.5) * 0.35;
		vec3 e = ember(glow_col, vec3(0.5 - 0.5 * clamp(burn, 0.0, 1.0), 0.0, lp.x * 3.0 + lp.y * 2.0), NORMAL, VIEW);
		ALBEDO = mix(c, c * 0.12, smoothstep(0.05, 0.5, burn));
		EMISSION = e * glow * smoothstep(0.45, 0.85, burn);
	}
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
"""
