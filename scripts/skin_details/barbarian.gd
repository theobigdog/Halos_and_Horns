extends RefCounted
# Barbarian details: a heavenly warrior of the sky clans. (Called from characters.gd, see _add_details.)
#   head  - bear hood: a glowing sun on its brow and sky-blue spirals beside it (painted on the hood), a gold
#           ring pierced through the bear's right ear, feathers tucked into a gold clasp on its left side;
#           gold hoops through his ear lobes, gold cuffs on the corners of his beard.
#           bare: a gold circlet that hugs the head, a sun medallion on the brow, feathers at the temples.
#   upper - a bead necklace lying on the chest with a sun pendant and two feathers, a glowing sun on the belt
#           and its two studs gilded, a sky-blue sash tied round the belt with its tails down the left hip,
#           gold arm rings with glowing spiral and flame marks, gilded bracers.
#   lower - the bands at the tops of the boots gilded, with glowing marks, gold toe caps.
# Everything is measured on the KayKit parts (mage.gd's toolkit): painted ON the cloth and leather, or resting on
# the surface (Ted, Dec 2: nothing floating in front of the body). Marks are spirals, flames, suns and circles.
# (Demons get the same shapes in rusted iron, bone and embers.) Model space: +Z front, +X the character's left.

const K = preload("res://scripts/skin_details/mage.gd")

static var _cache := {}


static func _pal(role: String) -> Dictionary:
	if role == "demon":
		return {"gold": Color(0.5, 0.36, 0.26), "cloth": Color(0.35, 0.08, 0.06), "feather": Color(0.2, 0.17, 0.16),
			"rune": Color(1.0, 0.38, 0.08), "bead": Color(0.85, 0.8, 0.68), "sun": Color(1.0, 0.45, 0.12)}
	return {"gold": Color(1.0, 0.8, 0.32), "cloth": Color(0.5, 0.76, 0.98), "feather": Color(1.0, 1.0, 0.98),
		"rune": Color(0.55, 0.9, 1.0), "bead": Color(0.45, 0.72, 1.0), "sun": Color(1.0, 0.86, 0.45)}


static func _swatch(uv: Vector2) -> Vector2i:
	return Vector2i(int(uv.x * 8.0), int(uv.y * 4.0))


# ---------------------------------------------------------------- head

static func head(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	var p := _pal(role)
	_face_bits(sk, att, p, role)
	if bare:
		_circlet(sk, att, p, role)
		return
	var hood := K.part("Barbarian", "_Hat")
	if hood.is_empty():
		return
	var key := "barb_hood_" + role
	if not _cache.has(key):
		var s := PackedVector4Array()
		var sun_from := Vector3(0, 0.98, 1.5)
		K.on_surface(s, hood, sun_from, Vector3(0, 0.95, 0.0), K.SHAPE_SUN, 0.09, 10.0, p["sun"], K.MODE_GLOW)
		K.on_surface(s, hood, sun_from, Vector3(0, 0.95, 0.0), K.SHAPE_RING, 0.052, 0.007, p["gold"], K.MODE_METAL)
		for sx in [-1.0, 1.0]:
			K.on_surface(s, hood, Vector3(sx * 0.22, 0.9, 1.5), Vector3(sx * 0.2, 0.88, 0.0), K.SHAPE_SPIRAL, 0.05, 0.0075, p["rune"], K.MODE_GLOW)
		_cache[key] = s
	var all := func(_c: Vector3, _n: Vector3, _uv: Vector2) -> bool: return true
	K.shell(sk, att, hood, all, K.decal(key, _cache[key], 0.004))
	# Hood bits (head space): a ring through the bear's right ear, feathers in a clasp on its left side
	var hk := "barb_hood_bits"
	if not _cache.has(hk):
		var gold := []
		var glow := []
		var feathers := []
		var e := K.hit(hood, Vector3(-1.2, 1.1, 0.03), Vector3(-0.2, 1.1, 0.03))
		if not e.is_empty():
			# the ring's centre on the ear's outer face, so half of it goes through the ear
			var at: Vector3 = e[0]
			gold.append([K.torus_mesh(0.052, 0.011, 18, 6), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0, -0.01, 0))])
			glow.append([K.gem_mesh(0.022, 0.06), Transform3D(Basis(), at + Vector3(0, -0.085, 0))])
		var c := K.hit(hood, Vector3(1.2, 0.68, -0.06), Vector3(0.0, 0.68, -0.06))
		if not c.is_empty():
			var at: Vector3 = c[0]
			var n: Vector3 = c[1]
			var up := (Vector3.UP - n * n.dot(Vector3.UP)).normalized()
			var back := n.cross(up)
			if back.z > 0.0:
				back = -back
			gold.append([K.lathe([Vector2(0.0, -0.01), Vector2(0.05, -0.01), Vector2(0.052, 0.012), Vector2(0.036, 0.028),
				Vector2(0.0, 0.032)], 12), Transform3D(Basis(n.cross(up), n, up), at)])
			glow.append([K.lathe([Vector2(0.0, 0.0), Vector2(0.022, 0.004), Vector2(0.018, 0.02), Vector2(0.0, 0.026)], 8),
				Transform3D(Basis(n.cross(up), n, up), at + n * 0.02)])
			# (tipped out from the hood a little: it bulges out above the clasp)
			for i in 3:
				var ang := deg_to_rad(12.0 + 26.0 * i)
				var dir := (up * cos(ang) + back * sin(ang) + n * 0.45).normalized()
				var side := dir.cross(n).normalized()
				var fn := side.cross(dir)
				feathers.append([K.feather_mesh(0.34 - 0.05 * i), Transform3D(Basis(side, dir, fn), at + n * (0.026 - 0.005 * i) + dir * 0.02)])
		_cache[hk] = [K.merge(gold), K.merge(glow), K.merge(feathers)]
	var bits: Array = _cache[hk]
	K.add_mesh(att, bits[0], K.gold_mat(p["gold"]))
	K.add_mesh(att, bits[1], K.glow_mat(p["rune"], 1.0))
	K.add_mesh(att, bits[2], K.feather_mat(p["feather"]))


# Gold hoops through his ear lobes, gold cuffs with a bead on the corners of his beard (model space)
static func _face_bits(sk: Skeleton3D, att: Node3D, p: Dictionary, _role: String) -> void:
	var headp := K.part("Barbarian", "_Head")
	if headp.is_empty():
		return
	var key := "barb_face_bits"
	if not _cache.has(key):
		var gold := []
		var beads := []
		for sx in [-1.0, 1.0]:
			# (measured: each lobe's lowest point is (0.436..0.489, 1.367); the hoop's top runs through it)
			gold.append([K.torus_mesh(0.042, 0.0085, 16, 6), Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(sx * 0.462, 1.334, -0.008))])
			# beard cuffs: found from below, the cuff's top sunk into the beard's underside
			var b := K.hit(headp, Vector3(sx * 0.1, 0.95, 0.455), Vector3(sx * 0.1, 1.4, 0.455))
			if b.is_empty():
				continue
			var at: Vector3 = b[0]
			gold.append([K.lathe([Vector2(0.0, -0.045), Vector2(0.02, -0.045), Vector2(0.027, -0.038), Vector2(0.029, -0.026),
				Vector2(0.024, -0.02), Vector2(0.024, 0.0), Vector2(0.029, 0.006), Vector2(0.026, 0.014), Vector2(0.0, 0.014)], 14), Transform3D(Basis(), at)])
			beads.append([K.lathe([Vector2(0.0, -0.026), Vector2(0.015, -0.022), Vector2(0.024, -0.01), Vector2(0.025, 0.0),
				Vector2(0.022, 0.01), Vector2(0.012, 0.016), Vector2(0.0, 0.018)], 12), Transform3D(Basis(), at + Vector3(0, -0.064, 0))])
		_cache[key] = [K.merge(gold), K.merge(beads)]
	var piv := K.pivot(sk, att)
	var c: Array = _cache[key]
	K.add_mesh(piv, c[0], K.gold_mat(p["gold"]))
	K.add_mesh(piv, c[1], K.plain_mat(p["bead"], 0.35, 0.1))


static func _circlet(sk: Skeleton3D, att: Node3D, p: Dictionary, _role: String) -> void:
	var headp := K.part("Barbarian", "_Head")
	if headp.is_empty():
		return
	var key := "barb_circlet"
	if not _cache.has(key):
		var axis := Vector3(0, 1, 0.12).normalized()
		var o := Vector3(0, 1.96, 0.0)
		var ref := Vector3(0, 0, 1)
		var radii := K.section(headp, o, axis, ref, 32)
		var thick := 0.026
		var fwd := (ref - axis * ref.dot(axis)).normalized()
		var side := axis.cross(fwd)
		var front := o + fwd * (radii[0] + 0.004 + thick)
		var fb := Basis(axis.cross(fwd), axis, fwd)
		var gold := [[K.band_mesh(o, axis, ref, radii, 0.004, 0.055, thick), Transform3D.IDENTITY],
			[K.puffy_star(0.085, 0.055, 0.024, 10), Transform3D(fb * Basis(Vector3(0, 0, 1), PI / 10.0), front + axis * 0.01 + fwd * 0.006)]]
		var glow := [[K.lathe([Vector2(0.0, -0.01), Vector2(0.036, -0.008), Vector2(0.032, 0.008), Vector2(0.0, 0.018)], 12),
			Transform3D(Basis(fb.x, fb.z, -fb.y), front + axis * 0.01 + fwd * 0.02)]]
		var feathers := []
		for sx in [-1.0, 1.0]:
			var i := 5 if sx > 0 else 27
			var a := TAU * i / 32.0
			var dir := fwd * cos(a) + side * sin(a)
			var at := o + dir * (radii[i] + 0.004 + thick)
			var back := axis.cross(dir) * (1.0 if axis.cross(dir).z < 0.0 else -1.0)
			for k in 2:
				var ang := deg_to_rad(20.0 + 28.0 * k)
				var fd := (axis * cos(ang) + back * sin(ang)).normalized()
				feathers.append([K.feather_mesh(0.27 - 0.06 * k), Transform3D(Basis(fd.cross(dir).normalized(), fd, dir), at + dir * 0.004 * (1 - k))])
			gold.append([K.lathe([Vector2(0.0, -0.008), Vector2(0.03, -0.008), Vector2(0.03, 0.01), Vector2(0.0, 0.022)], 10),
				Transform3D(Basis(dir.cross(axis), dir, axis), at)])
		_cache[key] = [K.merge(gold), K.merge(glow), K.merge(feathers)]
	var piv := K.pivot(sk, att)
	var c: Array = _cache[key]
	K.add_mesh(piv, c[0], K.gold_mat(p["gold"]))
	K.add_mesh(piv, c[1], K.glow_mat(p["sun"], 1.0))
	K.add_mesh(piv, c[2], K.feather_mat(p["feather"]))


# ---------------------------------------------------------------- upper

static func upper(sk: Skeleton3D, att: BoneAttachment3D, role: String, _bare: bool) -> void:
	var p := _pal(role)
	var body := K.part("Barbarian", "_Body")
	if body.is_empty():
		return
	var key := "barb_body_" + role
	if not _cache.has(key):
		_cache[key] = _body_shapes(body, p)
	# the belt with its studs and fur trim (not the hidden inner swatch (7,1))
	var belt := func(c: Vector3, _n: Vector3, uv: Vector2) -> bool:
		var sw := _swatch(uv)
		return c.y < 0.84 and c.y > 0.45 and sw != Vector2i(7, 1)
	K.shell(sk, att, body, belt, K.decal(key, _cache[key], 0.004))
	# The necklace, resting on the chest (chest space via the pivot)
	var nk := "barb_necklace"
	if not _cache.has(nk):
		_cache[nk] = _necklace(body)
	var neck: Array = _cache[nk]
	var piv := K.pivot(sk, att)
	K.add_mesh(piv, neck[0], K.gold_mat(p["gold"]))
	K.add_mesh(piv, neck[1], K.plain_mat(p["bead"], 0.35, 0.1))
	K.add_mesh(piv, neck[2], K.glow_mat(p["sun"], 1.0))
	K.add_mesh(piv, neck[3], K.feather_mat(p["feather"]))
	K.add_mesh(piv, neck[4], K.plain_mat(Color(0.35, 0.22, 0.14), 0.8))
	# Arm rings with glowing marks, gilded bracers
	for side: String in ["l", "r"]:
		var arm := K.part("Barbarian", "_ArmLeft" if side == "l" else "_ArmRight")
		if arm.is_empty():
			continue
		var sx := 1.0 if side == "l" else -1.0
		var ak: String = "barb_arm_%s_%s" % [side, role]
		if not _cache.has(ak):
			var s := PackedVector4Array()
			var ax := Vector3(sx, 0, 0)
			var o := Vector3(sx * 0.34, 1.107, 0)
			K.band_shape(s, o, ax, 0.024, 0.3, p["gold"], K.MODE_METAL)
			K.band_shape(s, o + ax * 0.037, ax, 0.005, 0.3, p["gold"], K.MODE_METAL)
			K.band_shape(s, o - ax * 0.037, ax, 0.005, 0.3, p["gold"], K.MODE_METAL)
			var marks := [K.SHAPE_SPIRAL, K.SHAPE_FLAME, K.SHAPE_SPIRAL, K.SHAPE_RING]
			for i in 4:
				var a := TAU * i / 4.0 + 0.4
				var dir := Vector3(0, cos(a), sin(a))
				var m: int = marks[i]
				K.on_surface(s, arm, o + dir * 0.5, o, m, 0.026 if m != K.SHAPE_FLAME else 0.03,
					0.005 if m != K.SHAPE_RING else 0.006, p["rune"], K.MODE_GLOW, ax)
			_cache[ak] = s
		var armk := func(c: Vector3, _n: Vector3, _uv: Vector2) -> bool: return absf(c.x) > 0.25 and absf(c.x) < 0.43
		K.shell(sk, att, arm, armk, K.decal(ak, _cache[ak], 0.004))
		# the bracer (palette swatch (2,1), x 0.54-0.61) gilded, a spiral on its back
		var bk: String = "barb_bracer_%s_%s" % [side, role]
		if not _cache.has(bk):
			var s := PackedVector4Array()
			K.flat_shape(s, K.SHAPE_FILL, Vector3(sx * 0.575, 1.107, 0), Vector3.UP, 0.3, Vector3.FORWARD, 0.0, p["gold"], K.MODE_METAL)
			K.on_surface(s, arm, Vector3(sx * 0.575, 1.6, 0.0), Vector3(sx * 0.575, 1.107, 0.0), K.SHAPE_SPIRAL, 0.03, 0.0055, p["rune"], K.MODE_GLOW, Vector3.FORWARD)
			_cache[bk] = s
		var bracer := func(_c: Vector3, _n: Vector3, uv: Vector2) -> bool: return _swatch(uv) == Vector2i(2, 1)
		K.shell(sk, att, arm, bracer, K.decal(bk, _cache[bk], 0.004))


static func _body_shapes(body: Dictionary, p: Dictionary) -> PackedVector4Array:
	var s := PackedVector4Array()
	var gold: Color = p["gold"]
	# The two grey studs on the belt (swatch (3,0), at x +-0.21, y 0.6) gilded
	for sx in [-1.0, 1.0]:
		K.flat_shape(s, K.SHAPE_FILL, Vector3(sx * 0.21, 0.602, 0.29), Vector3.FORWARD, 0.06, Vector3.UP, 0.0, gold, K.MODE_METAL)
	# A sky-blue sash tied round the belt, low: the knot on the left hip, its tails hanging down the side
	var cloth: Color = p["cloth"]
	K.band_shape(s, Vector3(0, 0.51, 0), Vector3.UP, 0.026, 0.6, cloth, K.MODE_CLOTH)
	var kh := K.hit(body, Vector3(1.0, 0.51, 0.6), Vector3(0, 0.51, 0.0))
	if not kh.is_empty():
		var knot: Vector3 = kh[0]
		var n: Vector3 = kh[1]
		for e in [[Vector3(0.0, -0.12, 0.03), 0.026], [Vector3(0.02, -0.1, -0.05), 0.022]]:
			var t := K.hit(body, knot + e[0] + n * 0.3, knot + e[0] - n * 0.2)
			var tp: Vector3 = t[0] if not t.is_empty() else knot + e[0]
			K.stroke_shape(s, knot, tp, n, e[1], e[1] * 0.8, cloth, K.MODE_CLOTH)
			K.flat_shape(s, K.SHAPE_DOT, tp, n, 0.012, Vector3.UP, 0.0, gold, K.MODE_METAL)
		K.flat_shape(s, K.SHAPE_DOT, knot, n, 0.04, Vector3.UP, 0.0, cloth, K.MODE_CLOTH)
		K.flat_shape(s, K.SHAPE_RING, knot, n, 0.028, Vector3.UP, 0.004, cloth * 0.8, K.MODE_THREAD)
	# A glowing sun on the front of the belt, in a gold ring, between the studs
	K.on_surface(s, body, Vector3(0, 0.635, 1.0), Vector3(0, 0.635, 0.0), K.SHAPE_SUN, 0.088, 10.0, p["sun"], K.MODE_GLOW)
	K.on_surface(s, body, Vector3(0, 0.635, 1.0), Vector3(0, 0.635, 0.0), K.SHAPE_RING, 0.052, 0.007, gold, K.MODE_METAL)
	# Little glowing marks on the belt round the sides and back
	var marks := [K.SHAPE_SPIRAL, K.SHAPE_FLAME, K.SHAPE_SPIRAL, K.SHAPE_FLAME, K.SHAPE_SPIRAL]
	for i in marks.size():
		var a := lerpf(1.25, TAU - 1.25, i / float(marks.size() - 1))
		var dir := Vector3(sin(a), 0, cos(a))
		var m: int = marks[i]
		K.on_surface(s, body, Vector3(0, 0.665, 0) + dir, Vector3(0, 0.665, 0), m, 0.035 if m == K.SHAPE_SPIRAL else 0.04,
			0.006, p["rune"], K.MODE_GLOW)
	return s


# Beads on a cord lying on the chest in a U below the beard, a sun pendant, two feathers hanging from it.
# Each bead is placed by a ray straight in at its spot, then lifted off the cloth by its own radius.
static func _necklace(body: Dictionary) -> Array:
	var gold := []
	var beads := []
	var glow := []
	var feathers := []
	var cord_pts := []
	var cord_r := []
	var n := 11
	var bottom := Vector3.ZERO
	for i in n:
		var t := float(i) / (n - 1) * 2.0 - 1.0
		var x := t * 0.25
		var y := 1.06 + 0.13 * t * t
		var h := K.hit(body, Vector3(x, y, 1.0), Vector3(x, y, 0.0))
		if h.is_empty():
			continue
		var at: Vector3 = h[0]
		var nn: Vector3 = h[1]
		var big := i % 2 == 0
		var r := 0.03 if big else 0.022
		var c := at + nn * r * 0.9
		cord_pts.append(at + nn * 0.008)
		cord_r.append(0.006)
		var mesh := K.lathe([Vector2(0.0, -r * 0.8), Vector2(r * 0.55, -r * 0.72), Vector2(r * 0.9, -r * 0.4), Vector2(r, 0.0),
			Vector2(r * 0.9, r * 0.4), Vector2(r * 0.55, r * 0.72), Vector2(0.0, r * 0.8)], 12)
		if big:
			beads.append([mesh, Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), c)])
		else:
			gold.append([mesh, Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), c)])
		if i == n / 2:
			bottom = at
		if i == 2 or i == n - 3:
			# a feather hanging from the cord, lying on the chest, pointing down
			var down := (Vector3.DOWN - nn * nn.dot(Vector3.DOWN)).normalized()
			var side := down.cross(nn).normalized()
			feathers.append([K.feather_mesh(0.16), Transform3D(Basis(side, down, nn).rotated(nn, 0.25 * signf(x)), at + nn * 0.012)])
	# the sun pendant just under the middle bead, flat on the chest
	var ph := K.hit(body, bottom + Vector3(0, -0.07, 1.0), bottom + Vector3(0, -0.07, -0.3))
	if not ph.is_empty():
		var at: Vector3 = ph[0]
		var nn: Vector3 = ph[1]
		var up := (Vector3.UP - nn * nn.dot(Vector3.UP)).normalized()
		var b := Basis(up.cross(nn), up, nn)
		gold.append([K.puffy_star(0.062, 0.042, 0.02, 10), Transform3D(b, at + nn * 0.011)])
		glow.append([K.lathe([Vector2(0.0, -0.006), Vector2(0.03, -0.004), Vector2(0.026, 0.01), Vector2(0.0, 0.016)], 12),
			Transform3D(Basis(b.x, b.z, -b.y), at + nn * 0.016)])
	var cord := K.tube(cord_pts, cord_r, 5) if cord_pts.size() > 1 else ArrayMesh.new()
	return [K.merge(gold), K.merge(beads), K.merge(glow), K.merge(feathers), cord]


# ---------------------------------------------------------------- lower

static func lower(sk: Skeleton3D, att: BoneAttachment3D, role: String, _bare: bool) -> void:
	var p := _pal(role)
	for side: String in ["l", "r"]:
		var leg := K.part("Barbarian", "_LegLeft" if side == "l" else "_LegRight")
		if leg.is_empty():
			continue
		var sx := 1.0 if side == "l" else -1.0
		var key: String = "barb_leg_%s_%s" % [side, role]
		if not _cache.has(key):
			var s := PackedVector4Array()
			# the band at the top of the boot (swatch (2,1), y 0.22-0.26) gilded, with glowing marks round it
			K.flat_shape(s, K.SHAPE_FILL, Vector3(sx * 0.17, 0.24, 0.0), Vector3.UP, 0.3, Vector3.FORWARD, 0.0, p["gold"], K.MODE_METAL)
			var marks := [K.SHAPE_SPIRAL, K.SHAPE_FLAME, K.SHAPE_SPIRAL]
			for i in 3:
				var a := (i - 1) * 1.1
				var dir := Vector3(sin(a), 0, cos(a))
				var m: int = marks[i]
				K.on_surface(s, leg, Vector3(sx * 0.17, 0.24, 0) + dir, Vector3(sx * 0.17, 0.24, 0), m, 0.022 if m == K.SHAPE_SPIRAL else 0.024,
					0.0045, p["rune"], K.MODE_GLOW)
			_cache[key] = s
		var band := func(_c: Vector3, _n: Vector3, uv: Vector2) -> bool: return _swatch(uv) == Vector2i(2, 1)
		K.shell(sk, att, leg, band, K.decal(key, _cache[key], 0.004))
		# gold toe caps (on the boot itself, swatch (3,2))
		var tk: String = "barb_toe_%s_%s" % [side, role]
		if not _cache.has(tk):
			var s := PackedVector4Array()
			K.on_surface(s, leg, Vector3(sx * 0.17, 0.45, 0.75), Vector3(sx * 0.17, 0.0, 0.15), K.SHAPE_DOT, 0.06, 0.0, p["gold"], K.MODE_METAL)
			K.on_surface(s, leg, Vector3(sx * 0.17, 0.45, 0.75), Vector3(sx * 0.17, 0.0, 0.15), K.SHAPE_SPIRAL, 0.034, 0.0055, p["rune"], K.MODE_GLOW)
			_cache[tk] = s
		var boot := func(c: Vector3, n: Vector3, _uv: Vector2) -> bool: return c.y < 0.2 and n.z > -0.2
		K.shell(sk, att, leg, boot, K.decal(tk, _cache[tk], 0.004))
