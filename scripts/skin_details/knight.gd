extends RefCounted
# Knight details: a holy paladin of heaven. (Called from characters.gd, see _add_details.)
#   head  - helmet: gold inlay round the dome and the gorget with rivets, its crest ridge and four spikes gilded
#           (a crown of gold), little feathered wings rooted on gold bosses on its sides.
#           bare: a gold circlet that hugs the hair, a sun medallion on the brow.
#   upper - an ivory tabard with a gold border, a sky-blue stripe and a glowing sun, and its tail below the belt,
#           a gilded buckle, gold-rimmed pauldrons with a sun, gold gauntlet cuffs, and a gold
#           hem and sun on the cape. All of it painted/inlaid ON the armour and cloth (the decal shells from
#           mage.gd's toolkit), so nothing stands off the body (Ted, Dec 2).
#   lower - gilded knee-and-instep plates and little gold wings inlaid on the outside of each boot.
# Model space: +Z is the character's front, +Y up, +X the character's left. Helmet shapes: head-bone space.

const K = preload("res://scripts/skin_details/mage.gd")

const GOLD := Color(1.0, 0.78, 0.3)
const IVORY := Color(0.96, 0.93, 0.84)
const SKY := Color(0.5, 0.74, 0.98)
const SUN := Color(1.0, 0.86, 0.45)
const FEATHER := Color(0.97, 0.95, 0.9)

static var _cache := {}


static func _pal(role: String) -> Dictionary:
	if role == "demon":
		return {"gold": Color(0.55, 0.4, 0.28), "ivory": Color(0.35, 0.1, 0.08), "sky": Color(0.15, 0.12, 0.12),
			"sun": Color(1.0, 0.4, 0.1), "feather": Color(0.2, 0.17, 0.16)}
	return {"gold": GOLD, "ivory": IVORY, "sky": SKY, "sun": SUN, "feather": FEATHER}


# ---------------------------------------------------------------- head

static func head(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	var p := _pal(role)
	if bare:
		_circlet(sk, att, p)
		return
	var helm := K.part("Knight", "_Helmet")
	if helm.is_empty():
		return
	var key := "knight_helm_" + role
	if not _cache.has(key):
		_cache[key] = _helm_shapes(helm, p)
	var all := func(_c: Vector3, _n: Vector3, _uv: Vector2) -> bool: return true
	K.shell(sk, att, helm, all, K.decal(key, _cache[key], 0.004))
	# The crest ridge and the four spikes round the crown (their own palette swatch, (7,0)) gilded: a crown of
	# gold on the steel
	var ck := "knight_crest_" + role
	if not _cache.has(ck):
		var s := PackedVector4Array()
		K.flat_shape(s, K.SHAPE_FILL, Vector3(0, 1.0, 0), Vector3.UP, 1.0, Vector3.FORWARD, 0.0, p["gold"], K.MODE_METAL)
		_cache[ck] = s
	var crest := func(_c: Vector3, _n: Vector3, uv: Vector2) -> bool: return int(uv.x * 8.0) == 7 and int(uv.y * 4.0) == 0
	K.shell(sk, att, helm, crest, K.decal(ck, _cache[ck], 0.003))
	# Little wings on the helmet's sides, each rooted in a gold boss sitting on the steel
	var wk := "knight_wings"
	if not _cache.has(wk):
		var gold := []
		var feathers := []
		for sx in [-1.0, 1.0]:
			var h := K.hit(helm, Vector3(sx * 1.2, 0.72, -0.02), Vector3(0, 0.72, -0.02))
			if h.is_empty():
				continue
			var at: Vector3 = h[0]
			var n: Vector3 = h[1]
			var up := (Vector3.UP - n * n.dot(Vector3.UP)).normalized()
			var back := n.cross(up) * (1.0 if n.cross(up).z < 0.0 else -1.0)
			# the boss: a lathe whose axis (Y) comes straight out of the helmet
			gold.append([K.lathe([Vector2(0.0, -0.01), Vector2(0.068, -0.01), Vector2(0.07, 0.012), Vector2(0.05, 0.03),
				Vector2(0.0, 0.036)], 14), Transform3D(Basis(n.cross(up), n, up), at)])
			# four feathers fanned up and back from the boss, lying close along the helmet, the front one longest
			for i in 4:
				var ang := deg_to_rad(18.0 + 22.0 * i)
				var dir := (up * cos(ang) + back * sin(ang)).normalized()
				var length := 0.3 - 0.04 * i
				var side := dir.cross(n).normalized()
				var root := at + n * (0.03 - 0.004 * i) + dir * 0.03
				feathers.append([K.feather_mesh(length), Transform3D(Basis(side, dir, n), root)])
		_cache[wk] = [K.merge(gold), K.merge(feathers)]
	var wings: Array = _cache[wk]
	K.add_mesh(att, wings[1], K.feather_mat(p["feather"]))
	K.add_mesh(att, wings[0], K.gold_mat(p["gold"]))


static func _helm_shapes(helm: Dictionary, p: Dictionary) -> PackedVector4Array:
	var s := PackedVector4Array()
	var gold: Color = p["gold"]
	# Gold inlay round the base of the dome and round the bottom of the gorget
	K.band_shape(s, Vector3(0, 0.79, 0.04), Vector3.UP, 0.02, 0.9, gold, K.MODE_METAL)
	K.band_shape(s, Vector3(0, 0.035, 0.05), Vector3.UP, 0.02, 0.9, gold, K.MODE_METAL)
	# Rivets along the dome band
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		if absf(wrapf(a, -PI, PI)) < 0.4:
			continue
		var dir := Vector3(sin(a), 0, cos(a))
		K.on_surface(s, helm, Vector3(0, 0.79, 0.04) + dir * 1.2, Vector3(0, 0.79, 0.04), K.SHAPE_DOT, 0.012, 0.0, gold, K.MODE_METAL)
	return s


static func _circlet(sk: Skeleton3D, att: Node3D, p: Dictionary) -> void:
	var headp := K.part("Knight", "_Head")
	if headp.is_empty():
		return
	var piv := K.pivot(sk, att)
	var key := "knight_circlet"
	if not _cache.has(key):
		var axis := Vector3(0, 1, 0.14).normalized()
		var o := Vector3(0, 2.02, 0.0)
		var ref := Vector3(0, 0, 1)
		var radii := K.section(headp, o, axis, ref, 32)
		var thick := 0.026
		var fwd := (ref - axis * ref.dot(axis)).normalized()
		var front := o + fwd * (radii[0] + 0.004 + thick)
		var fb := Basis(axis.cross(fwd), axis, fwd)
		var gold := [[K.band_mesh(o, axis, ref, radii, 0.004, 0.05, thick), Transform3D.IDENTITY],
			[K.puffy_star(0.075, 0.048, 0.022, 8), Transform3D(fb * Basis(Vector3(0, 0, 1), PI / 8.0), front + axis * 0.02 + fwd * 0.006)]]
		var glow := [[K.lathe([Vector2(0.0, -0.01), Vector2(0.034, -0.008), Vector2(0.03, 0.008), Vector2(0.0, 0.016)], 12),
			Transform3D(Basis(fb.x, fb.z, -fb.y), front + axis * 0.02 + fwd * 0.02)]]
		_cache[key] = [K.merge(gold), K.merge(glow)]
	var c: Array = _cache[key]
	K.add_mesh(piv, c[0], K.gold_mat(p["gold"]))
	K.add_mesh(piv, c[1], K.glow_mat(p["sun"], 1.0))


# ---------------------------------------------------------------- upper

static func upper(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	var p := _pal(role)
	var body := K.part("Knight", "_Body")
	if body.is_empty():
		return
	var key := "knight_body_" + role
	if not _cache.has(key):
		_cache[key] = _body_shapes(body, p)
	# (front only, and not the rose pinned on the chest: its palette swatches are (0,1) and (1,1))
	var front := func(c: Vector3, n: Vector3, uv: Vector2) -> bool:
		var sw := Vector2i(int(uv.x * 8.0), int(uv.y * 4.0))
		return n.z > -0.6 and c.z > 0.0 and sw != Vector2i(0, 1) and sw != Vector2i(1, 1)
	K.shell(sk, att, body, front, K.decal(key, _cache[key], 0.004))
	# The belt buckle (KayKit's own, palette swatch (2,1)) gilded
	var bk := "knight_buckle_" + role
	if not _cache.has(bk):
		var s := PackedVector4Array()
		K.flat_shape(s, K.SHAPE_FILL, Vector3(0, 0.58, 0.3), Vector3.FORWARD, 0.4, Vector3.UP, 0.0, p["gold"], K.MODE_METAL)
		_cache[bk] = s
	var buckle := func(_c: Vector3, _n: Vector3, uv: Vector2) -> bool: return int(uv.x * 8.0) == 2 and int(uv.y * 4.0) == 1
	K.shell(sk, att, body, buckle, K.decal(bk, _cache[bk], 0.003))
	# Pauldrons and gauntlets: gold rims, a sun on each shoulder, rivets
	for side: String in ["l", "r"]:
		var arm := K.part("Knight", "_ArmLeft" if side == "l" else "_ArmRight")
		if arm.is_empty():
			continue
		var sx := 1.0 if side == "l" else -1.0
		var ak: String = "knight_arm_%s_%s" % [side, role]
		if not _cache.has(ak):
			var s := PackedVector4Array()
			var ax := Vector3(sx, 0, 0)
			# (measured: the pauldron is round, r 0.15-0.17, and ends at x 0.44; the gauntlet starts at x 0.56)
			K.band_shape(s, Vector3(sx * 0.405, 1.107, 0), ax, 0.02, 0.3, p["gold"], K.MODE_METAL)
			K.band_shape(s, Vector3(sx * 0.59, 1.107, 0), ax, 0.016, 0.3, p["gold"], K.MODE_METAL)
			K.band_shape(s, Vector3(sx * 0.62, 1.107, 0), ax, 0.005, 0.3, p["gold"], K.MODE_METAL)
			K.on_surface(s, arm, Vector3(sx * 0.62, 1.62, 0.0), Vector3(sx * 0.36, 1.12, 0.0), K.SHAPE_SUN, 0.055, 10.0, p["gold"], K.MODE_METAL, ax)
			for i in 5:
				var a := TAU * i / 5.0 + 0.3
				var dir := Vector3(0, cos(a), sin(a))
				K.on_surface(s, arm, Vector3(sx * 0.395, 1.107, 0) + dir * 0.6, Vector3(sx * 0.395, 1.107, 0), K.SHAPE_DOT, 0.011, 0.0, p["gold"], K.MODE_METAL)
			_cache[ak] = s
		var armk := func(c: Vector3, _n: Vector3, _uv: Vector2) -> bool: return absf(c.x) > 0.28 and absf(c.x) < 0.66
		K.shell(sk, att, arm, armk, K.decal(ak, _cache[ak], 0.004))
	if bare:
		return
	var cape := K.part("Knight", "_Cape")
	if cape.is_empty():
		return
	var ck := "knight_cape_" + role
	if not _cache.has(ck):
		var s := PackedVector4Array()
		K.band_shape(s, Vector3(0, -0.8, 0), Vector3.UP, 0.02, 2.0, p["gold"], K.MODE_GOLD)
		K.band_shape(s, Vector3(0, -0.755, 0), Vector3.UP, 0.006, 2.0, p["gold"], K.MODE_GOLD)
		K.on_surface(s, cape, Vector3(0, -0.46, -1.0), Vector3(0, -0.46, 0.0), K.SHAPE_SUN, 0.12, 12.0, p["sun"], K.MODE_GLOW)
		K.on_surface(s, cape, Vector3(0, -0.46, -1.0), Vector3(0, -0.46, 0.0), K.SHAPE_RING, 0.075, 0.009, p["gold"], K.MODE_GOLD)
		for e in [[-0.24, -0.62], [0.24, -0.62], [-0.27, -0.3], [0.27, -0.3]]:
			K.on_surface(s, cape, Vector3(e[0], e[1], -1.0), Vector3(e[0], e[1], 0.0), K.SHAPE_SPARKLE, 0.04, 2.3, p["gold"], K.MODE_GOLD)
		_cache[ck] = s
	var outer := func(_c: Vector3, n: Vector3, _uv: Vector2) -> bool: return n.z < 0.0
	K.shell(sk, att, cape, outer, K.decal(ck, _cache[ck], 0.004))


static func _body_shapes(body: Dictionary, p: Dictionary) -> PackedVector4Array:
	var s := PackedVector4Array()
	var gold: Color = p["gold"]
	# The tabard: gold border, ivory cloth, a sky-blue stripe and a glowing sun, from the collar to the belt
	# (the belt is at y 0.51-0.64; the chest's front measured by rays straight in)
	var h := K.hit(body, Vector3(0, 0.88, 1.0), Vector3(0, 0.88, 0.0))
	if not h.is_empty():
		var c: Vector3 = h[0]
		var n: Vector3 = h[1]
		K.flat_shape(s, K.SHAPE_SHIELD, c, n, 0.17, Vector3.UP, 0.22, gold, K.MODE_METAL)
		K.flat_shape(s, K.SHAPE_SHIELD, c + Vector3(0, 0.004, 0), n, 0.148, Vector3.UP, 0.2, p["ivory"], K.MODE_CLOTH)
		K.flat_shape(s, K.SHAPE_BOX, c + Vector3(0, -0.02, 0), n, 0.026, Vector3.UP, 0.18, p["sky"], K.MODE_CLOTH)
	K.on_surface(s, body, Vector3(0, 0.92, 1.0), Vector3(0, 0.92, 0.0), K.SHAPE_SUN, 0.085, 12.0, p["sun"], K.MODE_GLOW)
	K.on_surface(s, body, Vector3(0, 0.92, 1.0), Vector3(0, 0.92, 0.0), K.SHAPE_RING, 0.05, 0.007, gold, K.MODE_METAL)
	# Its tail below the belt
	var t := K.hit(body, Vector3(0, 0.45, 1.0), Vector3(0, 0.45, 0.0))
	if not t.is_empty():
		K.flat_shape(s, K.SHAPE_SHIELD, t[0], t[1], 0.12, Vector3.UP, 0.075, gold, K.MODE_METAL)
		K.flat_shape(s, K.SHAPE_SHIELD, t[0] + Vector3(0, 0.004, 0), t[1], 0.1, Vector3.UP, 0.062, p["ivory"], K.MODE_CLOTH)
		K.flat_shape(s, K.SHAPE_BOX, t[0] + Vector3(0, 0.012, 0), t[1], 0.026, Vector3.UP, 0.045, p["sky"], K.MODE_CLOTH)
	return s


# ---------------------------------------------------------------- lower

static func lower(sk: Skeleton3D, att: BoneAttachment3D, role: String, _bare: bool) -> void:
	var p := _pal(role)
	for side: String in ["l", "r"]:
		var leg := K.part("Knight", "_LegLeft" if side == "l" else "_LegRight")
		if leg.is_empty():
			continue
		var sx := 1.0 if side == "l" else -1.0
		var key: String = "knight_leg_%s_%s" % [side, role]
		if not _cache.has(key):
			var s := PackedVector4Array()
			# a little gold wing inlaid on the outside of each boot: feathers fanned back from a gold boss at the ankle
			var h := K.hit(leg, Vector3(sx * 0.8, 0.11, 0.03), Vector3(sx * 0.17, 0.11, 0.03))
			if not h.is_empty():
				var root: Vector3 = h[0]
				var n: Vector3 = h[1]
				for e in [[Vector3(0, 0.1, -0.075), 0.022], [Vector3(0, 0.065, -0.11), 0.02], [Vector3(0, 0.025, -0.125), 0.018],
						[Vector3(0, -0.012, -0.11), 0.015]]:
					var tip := K.hit(leg, root + e[0] + n * 0.3, root + e[0] - n * 0.2)
					var tp: Vector3 = tip[0] if not tip.is_empty() else root + e[0]
					K.stroke_shape(s, root, tp, n, e[1], 0.005, p["gold"], K.MODE_METAL)
				K.flat_shape(s, K.SHAPE_DOT, root, n, 0.026, Vector3.UP, 0.0, p["gold"], K.MODE_METAL)
				K.flat_shape(s, K.SHAPE_DOT, root, n, 0.013, Vector3.UP, 0.0, p["sun"], K.MODE_GLOW)
			_cache[key] = s
		var legk := func(c: Vector3, _n: Vector3, _uv: Vector2) -> bool: return c.y < 0.32
		K.shell(sk, att, leg, legk, K.decal(key, _cache[key], 0.004))
		# The knee guards (their own palette swatch, (7,0)) gilded all over
		var gk: String = "knight_knee_%s_%s" % [side, role]
		if not _cache.has(gk):
			var s := PackedVector4Array()
			K.flat_shape(s, K.SHAPE_FILL, Vector3(sx * 0.17, 0.2, 0.2), Vector3.FORWARD, 0.4, Vector3.UP, 0.0, p["gold"], K.MODE_METAL)
			_cache[gk] = s
		var plate := func(_c: Vector3, _n: Vector3, uv: Vector2) -> bool: return int(uv.x * 8.0) == 7 and int(uv.y * 4.0) == 0
		K.shell(sk, att, leg, plate, K.decal(gk, _cache[gk], 0.003))
