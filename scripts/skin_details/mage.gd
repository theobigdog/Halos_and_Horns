# Mage details: a celestial star-mage. (Called from characters.gd, see _add_details.)
#   head  - hat: gold piping, stars and a crescent moon EMBROIDERED into the hat itself (Ted, Dec 2: the stars and
#           loops floated round the hat), and a twinkling star hanging on a cord from the real tip of the hat's
#           curl. bare: a gold circlet that hugs the hair, with a crescent moon and a crystal on the brow.
#   upper - glowing constellations and star buttons stitched into the robe, a glowing star clasp at the collar,
#           gold sparkles round the hem, a crystal hanging from the belt, a scroll strapped to the hip, gold
#           sleeve trims and, on the cape, an embroidered moon, stars and a gold hem.
#   lower - gold boot cuffs, gold toe caps and stars stitched on the boots.
# Model space: +Z is the character's front, +Y up, +X the character's left.
#
# The bottom half of this file is a small toolkit the Knight and Barbarian use too (preload this script):
# everything that sits on a character is measured from the KayKit part it sits on, in that part's own space,
# so it lies ON the surface instead of floating at an eyeballed offset (Ted, Dec 2: "accessories tightened up
# against their bodies").
#   part(c, suffix)            the triangles of one KayKit part (model space, or its bone's space if it's hung)
#   hit(part, from, to)        where a segment first meets that surface: [point, normal]
#   section(part, o, axis...)  the outline where a plane cuts it (radii round an axis): bands that hug a limb
#   shell(...)                 a copy of some of a part's triangles, a hair proud of it, skinned like it, drawn by
#                              DECAL_SHADER: embroidery, piping, painted emblems that follow the cloth exactly
extends RefCounted

const EmberGLSL = preload("res://scripts/skin_details/ember_glsl.gd")

static var _cache := {}


# ---------------------------------------------------------------- palette

static func _pal(role: String) -> Dictionary:
	if role == "demon":
		return {"gold": Color(0.55, 0.42, 0.3), "star": Color(1.0, 0.45, 0.12), "glow": Color(1.0, 0.35, 0.08),
			"gem": Color(0.95, 0.25, 0.1), "thread": Color(0.85, 0.5, 0.25), "moon": Color(1.0, 0.6, 0.25),
			"paper": Color(0.75, 0.68, 0.55), "ribbon": Color(0.5, 0.1, 0.08)}
	return {"gold": Color(0.98, 0.78, 0.32), "star": Color(1.0, 0.86, 0.42), "glow": Color(0.5, 0.82, 1.0),
		"gem": Color(0.5, 0.85, 1.0), "thread": Color(0.82, 0.9, 1.0), "moon": Color(1.0, 0.93, 0.7),
		"paper": Color(0.98, 0.95, 0.85), "ribbon": Color(0.45, 0.65, 0.95)}


# ---------------------------------------------------------------- head

static func head(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	var p := _pal(role)
	if bare:
		_circlet(sk, att, p)
		return
	var hat := part("Mage", "_Hat")
	if hat.is_empty():
		return
	var key := "mage_hat_shapes_" + role
	if not _cache.has(key):
		_cache[key] = _hat_shapes(hat, p)
	var all := func(_c: Vector3, _n: Vector3, _uv: Vector2) -> bool: return true
	shell(sk, att, hat, all, decal(key, _cache[key], 0.005))
	_hanging_star(att, hat, p)


# The hat band's axis and centre (head space; measured: the band's vertices fit a ring tilted back 15 degrees)
const BAND_C := Vector3(0, 0.813, -0.072)
const BAND_AXIS := Vector3(0, 0.9656, -0.2602)


static func _hat_shapes(hat: Dictionary, p: Dictionary) -> PackedVector4Array:
	var s := PackedVector4Array()
	var gold: Color = p["gold"]
	var ax := BAND_AXIS.normalized()
	var fwd := Vector3(0, ax.z, -ax.y) * -1.0   # the band's own "front" (perpendicular to the axis, toward +Z)
	var side := ax.cross(fwd)
	# Gold piping along both edges of the band (it spans -0.105..0.065 along the axis)
	band_shape(s, BAND_C + ax * -0.085, ax, 0.011, 0.56, gold, MODE_GOLD)
	band_shape(s, BAND_C + ax * 0.047, ax, 0.011, 0.56, gold, MODE_GOLD)
	# Little gold stars stitched round the band between the piping (not over the buckle)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		if absf(wrapf(a, -PI, PI)) < 0.6:
			continue
		var dir := fwd * cos(a) + side * sin(a)
		var c := BAND_C + ax * -0.02
		_on(s, hat, c + dir * 1.0, c, SHAPE_STAR, 0.034, 2.6, gold, MODE_GOLD, ax)
	# A glowing star on the buckle
	_on(s, hat, BAND_C + ax * -0.01 + fwd * 1.0, BAND_C + ax * -0.01, SHAPE_STAR, 0.05, 2.8, p["star"], MODE_GLOW, ax)
	# The cone: a crescent moon on its front, stars and sparkles all over it. Rays aim at the cone's own axis,
	# which runs from the band up and back to the bend (measured from the hat's vertices).
	var c0 := Vector3(0, 0.9, -0.12)
	var c1 := Vector3(0, 1.38, -0.42)
	var cone := [[0.3, 0.55, SHAPE_MOON, 0.085, p["moon"], MODE_GLOW],
		[0.22, 1.9, SHAPE_STAR, 0.052, gold, MODE_GOLD], [0.3, -1.7, SHAPE_STAR, 0.06, p["star"], MODE_GLOW],
		[0.55, -0.5, SHAPE_STAR, 0.045, gold, MODE_GOLD], [0.6, 2.5, SHAPE_STAR, 0.045, p["star"], MODE_GLOW],
		[0.42, 3.3, SHAPE_STAR, 0.055, gold, MODE_GOLD], [0.18, -2.7, SHAPE_STAR, 0.05, gold, MODE_GOLD],
		[0.68, 1.2, SHAPE_SPARKLE, 0.04, p["star"], MODE_GLOW], [0.45, -1.0, SHAPE_SPARKLE, 0.035, gold, MODE_GOLD],
		[0.15, 1.15, SHAPE_SPARKLE, 0.03, gold, MODE_GOLD], [0.5, 1.75, SHAPE_DOT, 0.013, gold, MODE_GOLD],
		[0.38, -0.2, SHAPE_DOT, 0.012, gold, MODE_GOLD], [0.25, -1.05, SHAPE_DOT, 0.012, gold, MODE_GOLD],
		[0.62, -1.4, SHAPE_DOT, 0.011, gold, MODE_GOLD], [0.33, 2.7, SHAPE_DOT, 0.012, gold, MODE_GOLD]]
	for e in cone:
		var c := c0.lerp(c1, e[0])
		var a: float = e[1]
		var dir := Vector3(sin(a), 0.25, cos(a)).normalized()
		_on(s, hat, c + dir, c, e[2], e[3], 0.45 if e[2] == SHAPE_MOON else 2.6, e[4], e[5],
			(c1 - c0).normalized().rotated(dir, 0.35 * (1.0 if e[2] == SHAPE_MOON else float(int(a * 3.0) % 3 - 1))))
	# Stars on the brim, a dotted ring of stitches between them
	for i in 9:
		var a := TAU * (i + 0.2) / 9.0
		if absf(wrapf(a, -PI, PI)) < 0.45:
			continue   # not right over the face
		var dir := fwd * cos(a) + side * sin(a)
		var r := 0.74 + 0.08 * (i % 2)
		var c := BAND_C + dir * r + ax * -0.7
		_on(s, hat, c + ax * 1.45, c, SHAPE_STAR if i % 2 == 0 else SHAPE_SPARKLE, 0.06 if i % 2 == 0 else 0.05,
			2.6, p["star"] if i % 3 == 0 else gold, MODE_GLOW if i % 3 == 0 else MODE_GOLD, dir)
	return s


# The cord and star hang from the end of the hat's curl. The curl's end, measured on the hat mesh in head space:
# the lowest vertex of the little cluster the curl closes in (0, 1.137, -0.63) (the curl tops out at y 1.474).
const HAT_TIP := Vector3(0, 1.137, -0.63)


static func _hanging_star(att: Node3D, hat: Dictionary, p: Dictionary) -> void:
	# Check the tip against the hat actually loaded (a sanity fallback if KayKit's mesh ever changes)
	var tip := HAT_TIP
	var low := INF
	for v in hat["verts"]:
		if v.y > 1.0 and v.z < -0.55 and v.y < low:
			low = v.y
			tip = v
	var holder := Node3D.new()
	holder.name = "HatTipStar"
	holder.position = tip + Vector3(0, 0.012, 0)
	att.add_child(holder)
	# A gold cap sewn over the very end of the curl, the cord coming out of it
	var cap := lathe([Vector2(0.0, -0.035), Vector2(0.022, -0.03), Vector2(0.036, -0.012), Vector2(0.04, 0.008),
		Vector2(0.03, 0.03), Vector2(0.0, 0.04)], 12)
	var cord := tube([Vector3(0, -0.02, 0), Vector3(0.0, -0.06, -0.006), Vector3(0, -0.1, -0.01), Vector3(0, -0.13, -0.008)],
		[0.009, 0.008, 0.008, 0.008], 6)
	var ring := torus_mesh(0.012, 0.0045, 10, 6)
	var metal := merge([[cap, Transform3D.IDENTITY], [cord, Transform3D.IDENTITY],
		[ring, Transform3D(Basis(Vector3.RIGHT, PI / 2.0).rotated(Vector3.UP, PI / 2.0), Vector3(0, -0.14, -0.008))]])
	var star := puffy_star(0.085, 0.04, 0.04)
	var both := merge([[star, Transform3D(Basis(), Vector3(0, -0.225, -0.008))],
		[star, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, -0.225, -0.008))]])
	# They sway together about the tip (vertex shader, no scripts)
	add_mesh(holder, metal, hang_mat(p["gold"], false))
	add_mesh(holder, both, hang_mat(p["star"], true))


# A gold circlet round the hair (bare head), with a crescent moon holding a crystal on the brow
static func _circlet(sk: Skeleton3D, att: Node3D, p: Dictionary) -> void:
	var headp := part("Mage", "_Head")
	if headp.is_empty():
		return
	var piv := pivot(sk, att)
	var key := "mage_circlet"
	if not _cache.has(key):
		# Measured on the head (hair included): the plane cuts just under the hairline at the front, tilted so the
		# front sits a little lower than the back, as circlets do
		var axis := Vector3(0, 1, 0.16).normalized()
		var o := Vector3(0, 1.93, 0.0)
		var ref := Vector3(0, 0, 1)
		var radii := section(headp, o, axis, ref, 32)
		var thick := 0.026
		var gold := [[band_mesh(o, axis, ref, radii, 0.004, 0.05, thick), Transform3D.IDENTITY]]
		var gems := []
		var glow := []
		var fwd := (ref - axis * ref.dot(axis)).normalized()
		var side := axis.cross(fwd)
		var front := o + fwd * (radii[0] + 0.004 + thick)
		var fb := Basis(axis.cross(fwd), axis, fwd)
		# a crescent (horns up) rising from the band, a crystal held in it
		gold.append([moon_mesh(0.075, 0.04, 0.03), Transform3D(fb * Basis(Vector3(0, 0, 1), PI / 2.0), front + axis * 0.045 + fwd * 0.005)])
		gems.append([gem_mesh(0.026, 0.075), Transform3D(fb, front + axis * 0.05 + fwd * 0.012)])
		# little stars set into the band at the temples
		for i: int in [4, 28]:
			var a := TAU * i / 32.0
			var dir := fwd * cos(a) + side * sin(a)
			var pos := o + dir * (radii[i] + 0.004 + thick)
			glow.append([puffy_star(0.036, 0.017, 0.016), Transform3D(Basis(axis.cross(dir), axis, dir), pos)])
		_cache[key] = [merge(gold), merge(gems), merge(glow)]
	var c: Array = _cache[key]
	add_mesh(piv, c[0], gold_mat(p["gold"]))
	add_mesh(piv, c[1], glow_mat(p["gem"], 1.0))
	add_mesh(piv, c[2], glow_mat(p["star"], 1.0))


# ---------------------------------------------------------------- upper

static func upper(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	var p := _pal(role)
	var body := part("Mage", "_Body")
	if body.is_empty():
		return
	var key := "mage_robe_" + role
	if not _cache.has(key):
		_cache[key] = _robe_shapes(body, p)
	# (only the triangles that can carry embroidery: the front, and the hem all round)
	var robe := func(c: Vector3, n: Vector3, _uv: Vector2) -> bool: return (n.z > 0.0 and c.y > 0.74) or (c.y < 0.56 and c.y > 0.33)
	shell(sk, att, body, robe, decal(key, _cache[key], 0.004))
	var piv := bone_pivot(sk, "hips")
	var mk := "mage_robe_bits"
	if not _cache.has(mk):
		_cache[mk] = _robe_bits(body)
	var bits: Dictionary = _cache[mk]
	add_mesh(piv, bits["metal"], gold_mat(p["gold"]))
	add_mesh(piv, bits["gem"], glow_mat(p["gem"], 1.0))
	add_mesh(piv, bits["paper"], plain_mat(p["paper"], 0.9))
	add_mesh(piv, bits["ribbon"], plain_mat(p["ribbon"], 0.7))
	# Gold trims stitched round the sleeves, just above the grey cuffs (part of the sleeve itself, so they bend
	# with it: a separate ring floated off the cloth whenever the elbow and wrist moved)
	for side: String in ["l", "r"]:
		var arm := part("Mage", "_ArmLeft" if side == "l" else "_ArmRight")
		if arm.is_empty():
			continue
		var sx := 1.0 if side == "l" else -1.0
		var tk: String = "mage_sleeve_%s_%s" % [side, role]
		if not _cache.has(tk):
			var s := PackedVector4Array()
			var ax := Vector3(sx, 0, 0)
			band_shape(s, Vector3(sx * 0.672, 1.107, 0), ax, 0.017, 0.3, p["gold"], MODE_GOLD)
			band_shape(s, Vector3(sx * 0.632, 1.107, 0), ax, 0.0055, 0.3, p["gold"], MODE_GOLD)
			for i in 6:
				var a := TAU * (i + 0.5) / 6.0
				var dir := Vector3(0, cos(a), sin(a))
				_on(s, arm, Vector3(sx * 0.6, 1.107, 0) + dir * 0.5, Vector3(sx * 0.6, 1.107, 0), SHAPE_SPARKLE, 0.022, 2.3,
					p["star"], MODE_GLOW, ax)
			_cache[tk] = s
		var cuff := func(c: Vector3, _n: Vector3, _uv: Vector2) -> bool: return absf(c.x) > 0.55 and absf(c.x) < 0.71
		shell(sk, att, arm, cuff, decal(tk, _cache[tk], 0.004))
	if bare:
		return
	var cape := part("Mage", "_Cape")
	if cape.is_empty():
		return
	var ck := "mage_cape_" + role
	if not _cache.has(ck):
		_cache[ck] = _cape_shapes(cape, p)
	var outer := func(_c: Vector3, n: Vector3, _uv: Vector2) -> bool: return n.z < 0.0
	shell(sk, att, cape, outer, decal(ck, _cache[ck], 0.004))


static func _robe_shapes(body: Dictionary, p: Dictionary) -> PackedVector4Array:
	var s := PackedVector4Array()
	var gold: Color = p["gold"]
	# Constellations stitched in glowing thread on each side of the chest: dots joined by fine lines, a bright
	# sparkle on the first star of each
	for con in [[Vector2(0.11, 1.07), Vector2(0.19, 1.0), Vector2(0.155, 0.91), Vector2(0.245, 0.85)],
			[Vector2(-0.12, 1.05), Vector2(-0.2, 0.97), Vector2(-0.135, 0.88), Vector2(-0.235, 0.82)]]:
		var pts: Array[Vector3] = []
		var nrm: Array[Vector3] = []
		for v in con:
			var h := hit(body, Vector3(v.x, v.y, 1.0), Vector3(v.x, v.y, 0.0))
			if h.is_empty():
				continue
			pts.append(h[0])
			nrm.append(h[1])
		for i in pts.size() - 1:
			stroke_shape(s, pts[i], pts[i + 1], (nrm[i] + nrm[i + 1]).normalized(), 0.0055, 0.0055, p["glow"], MODE_GLOW)
		for i in pts.size():
			if i == 0:
				flat_shape(s, SHAPE_SPARKLE, pts[i], nrm[i], 0.036, Vector3.UP, 2.3, p["glow"], MODE_GLOW)
			else:
				flat_shape(s, SHAPE_DOT, pts[i], nrm[i], 0.017, Vector3.UP, 0.0, p["glow"], MODE_GLOW)
	# Star buttons: the robe's own three grey buttons (islands of the button swatch at x = 0, y 0.80, 0.91, 1.03)
	# turned gold, each with a glowing star
	for y in [0.799, 0.914, 1.029]:
		_on(s, body, Vector3(0, y, 1.0), Vector3(0, y, 0.0), SHAPE_DOT, 0.047, 0.0, gold, MODE_METAL, Vector3.UP)
		_on(s, body, Vector3(0, y, 1.0), Vector3(0, y, 0.0), SHAPE_STAR, 0.034, 2.8, p["star"], MODE_GLOW, Vector3.UP)
	# Gold sparkles and dots stitched all round the grey hem
	for i in 18:
		var a := TAU * i / 18.0
		var dir := Vector3(sin(a), 0, cos(a))
		var y := 0.445
		_on(s, body, Vector3(0, y, 0) + dir, Vector3(0, y, 0), SHAPE_SPARKLE if i % 2 == 0 else SHAPE_DOT,
			0.035 if i % 2 == 0 else 0.011, 2.3, gold, MODE_GOLD, Vector3.UP)
	return s


# The crystal on the belt and the scroll on the hip (model space), measured against the robe
static func _robe_bits(body: Dictionary) -> Dictionary:
	var metal := []
	var gem := []
	var paper := []
	var ribbon := []
	# Crystal: hangs from the bottom of the belt by a short chain, resting on the robe
	var top := hit(body, Vector3(0.12, 0.575, 1.0), Vector3(0.12, 0.575, 0.0))
	var low := hit(body, Vector3(0.12, 0.47, 1.0), Vector3(0.12, 0.47, 0.0))
	if not top.is_empty() and not low.is_empty():
		var t: Vector3 = top[0]
		var l: Vector3 = low[0] + low[1] * 0.032
		var mid := (t + l) * 0.5 + Vector3(0, 0, 0.01)
		metal.append([tube([t + Vector3(0, 0, 0.004), mid, l + Vector3(0, 0.05, 0)], [0.006, 0.006, 0.006], 5), Transform3D.IDENTITY])
		metal.append([lathe([Vector2(0.0, -0.012), Vector2(0.02, -0.008), Vector2(0.022, 0.006), Vector2(0.0, 0.014)], 8),
			Transform3D(Basis(), l + Vector3(0, 0.038, 0))])
		gem.append([gem_mesh(0.03, 0.1), Transform3D(Basis(), l)])
	# Scroll: strapped upright against the right hip, a little behind the pouch
	var dir := Vector3(-1.0, 0, -0.75).normalized()
	var hp := hit(body, Vector3(0, 0.66, 0) + dir, Vector3(0, 0.66, 0))
	if not hp.is_empty():
		var n: Vector3 = hp[1]
		n.y = 0.0
		n = n.normalized()
		var up := Vector3(0, 1, 0).rotated(n, 0.25)
		var xf := Transform3D(Basis(up.cross(n), up, n).orthonormalized(), hp[0] + n * 0.036)
		paper.append([lathe([Vector2(0.0, -0.11), Vector2(0.034, -0.11), Vector2(0.034, 0.11), Vector2(0.0, 0.11)], 10), xf])
		paper.append([lathe([Vector2(0.0, -0.02), Vector2(0.02, -0.02), Vector2(0.02, 0.02), Vector2(0.0, 0.02)], 8),
			xf * Transform3D(Basis(), Vector3(0, 0.125, 0))])
		for e in [-0.115, 0.115]:
			metal.append([lathe([Vector2(0.0, -0.014), Vector2(0.04, -0.012), Vector2(0.044, 0.0), Vector2(0.04, 0.012), Vector2(0.0, 0.014)], 10),
				xf * Transform3D(Basis(), Vector3(0, e, 0))])
		ribbon.append([torus_mesh(0.037, 0.008, 12, 5), xf])
		ribbon.append([tube([Vector3(0, 0, 0.04), Vector3(0.025, -0.05, 0.043), Vector3(0.02, -0.09, 0.04)], [0.007, 0.006, 0.004], 4), xf])
	return {"metal": merge(metal), "gem": merge(gem), "paper": merge(paper), "ribbon": merge(ribbon)}


static func _cape_shapes(cape: Dictionary, p: Dictionary) -> PackedVector4Array:
	var s := PackedVector4Array()
	var gold: Color = p["gold"]
	# A gold hem stitched along the bottom of the cape
	band_shape(s, Vector3(0, -0.84, 0), Vector3.UP, 0.014, 2.0, gold, MODE_GOLD)
	band_shape(s, Vector3(0, -0.795, 0), Vector3.UP, 0.005, 2.0, gold, MODE_GOLD)
	# Crescent moon and stars embroidered low on the back
	_on(s, cape, Vector3(0, -0.52, -1.0), Vector3(0, -0.52, 0.0), SHAPE_MOON, 0.12, 0.42, gold, MODE_GOLD, Vector3(0.6, 0.8, 0))
	for e in [[0.22, -0.4, 0.055, 1], [-0.21, -0.34, 0.06, 0], [-0.26, -0.64, 0.05, 1], [0.27, -0.68, 0.055, 0],
			[0.04, -0.72, 0.045, 1], [0.12, -0.24, 0.03, 2], [-0.08, -0.2, 0.025, 2], [0.32, -0.15, 0.03, 2]]:
		var kind := SHAPE_STAR if e[3] < 2 else SHAPE_SPARKLE
		_on(s, cape, Vector3(e[0], e[1], -1.0), Vector3(e[0], e[1], 0.0), kind, e[2], 2.6,
			p["star"] if e[3] == 1 else gold, MODE_GLOW if e[3] == 1 else MODE_GOLD, Vector3.UP)
	return s


# ---------------------------------------------------------------- lower

static func lower(sk: Skeleton3D, att: BoneAttachment3D, role: String, _bare: bool) -> void:
	var p := _pal(role)
	for side: String in ["l", "r"]:
		var leg := part("Mage", "_LegLeft" if side == "l" else "_LegRight")
		if leg.is_empty():
			continue
		var sx := 1.0 if side == "l" else -1.0
		var key := "mage_boot_%s_%s" % [side, role]
		if not _cache.has(key):
			var s := PackedVector4Array()
			var axis := Vector3(0, 0.984, 0.177)
			# a gold band round the top of the boot with a glowing star on its front, gold piping round the sole,
			# a gold sparkle on the toe
			band_shape(s, Vector3(sx * 0.171, 0.262, 0.01), axis, 0.02, 0.3, p["gold"], MODE_GOLD)
			band_shape(s, Vector3(sx * 0.171, 0.222, 0.01), axis, 0.005, 0.3, p["gold"], MODE_GOLD)
			band_shape(s, Vector3(sx * 0.171, 0.03, 0.06), Vector3.UP, 0.009, 0.4, p["gold"], MODE_GOLD)
			_on(s, leg, Vector3(sx * 0.17, 0.262, 1.0), Vector3(sx * 0.17, 0.262, 0.0), SHAPE_STAR, 0.034, 2.7, p["star"], MODE_GLOW, axis)
			_on(s, leg, Vector3(sx * 0.17, 0.5, 0.6), Vector3(sx * 0.17, 0.0, 0.1), SHAPE_SPARKLE, 0.05, 2.3, p["gold"], MODE_GOLD, Vector3(0, 0, 1))
			_cache[key] = s
		var boot := func(c: Vector3, _n: Vector3, _uv: Vector2) -> bool: return c.y < 0.3
		shell(sk, att, leg, boot, decal(key, _cache[key], 0.004))


# ================================================================ toolkit (shared with knight.gd, barbarian.gd)

const SHAPE_STAR := 0      # a: radius, b: sharpness (2 = thin points .. 5 = fat)
const SHAPE_SPARKLE := 1   # 4-pointed
const SHAPE_DOT := 2
const SHAPE_RING := 3      # a: radius, b: half width
const SHAPE_MOON := 4      # a: radius, b: how far the bite is (0.3 thick .. 0.6 thin); opens toward "up"
const SHAPE_STROKE := 5    # a tapered line between two points
const SHAPE_BAND := 6      # a ring round an axis: the plane through pos, normal = axis; a: half width, b: reach
const SHAPE_SUN := 7       # a: radius, b: rays
const SHAPE_BOX := 8       # a: half width, b: half height (rounded corners), "up" = height direction
const SHAPE_SHIELD := 9    # a: half width, b: half height: a heater shield / tabard (flat top, pointed bottom)
const SHAPE_FLAME := 10    # a: size; a little flame pointing "up"
const SHAPE_FILL := 11     # everything within a of pos, whichever way it faces (gilding a whole piece)
const SHAPE_SPIRAL := 12   # a: outer radius, b: half width of the line (two and a half turns)

const MODE_GOLD := 0       # gold thread, satin stitches
const MODE_GLOW := 1       # glowing thread (ember: hot core, dark rim)
const MODE_THREAD := 2     # coloured thread
const MODE_METAL := 3      # a smooth metal plate, edges rolled
const MODE_CLOTH := 4      # sewn-on cloth: fine weave, stitched edge

const MAX_SHAPES := 48

const DECAL_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform float lift = 0.005;
uniform int count = 0;
uniform vec4 shp[192];
varying vec3 rp;
varying vec3 rn;
varying vec3 smooth_n;

void vertex() {
	rp = CUSTOM0.xyz;
	rn = CUSTOM1.xyz;
	smooth_n = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
	VERTEX += TANGENT * lift;   // (TANGENT holds the welded normal: split vertices lift together, no cracks)
}

float sd_star(vec2 p, float r, float n, float m) {
	float an = PI / n;
	float en = PI / m;
	vec2 acs = vec2(cos(an), sin(an));
	vec2 ecs = vec2(cos(en), sin(en));
	float bn = mod(atan(p.x, p.y), 2.0 * an) - an;
	p = length(p) * vec2(cos(bn), abs(sin(bn)));
	p -= r * acs;
	p += ecs * clamp(-dot(p, ecs), 0.0, r * acs.y / ecs.y);
	return length(p) * sign(p.x);
}

float sd_moon(vec2 p, float d, float ra, float rb) {
	p.y = abs(p.y);
	float a = (ra * ra - rb * rb + d * d) / (2.0 * d);
	float b = sqrt(max(ra * ra - a * a, 0.0));
	if (d * (p.x * b - p.y * a) > d * d * max(b - p.y, 0.0)) {
		return length(p - vec2(a, b));
	}
	return max(length(p) - ra, -(length(p - vec2(d, 0.0)) - rb));
}

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sd_shield(vec2 p, float w, float h) {
	// flat top, straight sides, then curving in to a point at the bottom
	float top = p.y - h;
	float sides = abs(p.x) - w;
	float body = max(top, sides);
	if (p.y < 0.0) {
		float k = clamp(-p.y / h, 0.0, 1.0);
		float half_w = w * sqrt(max(1.0 - k * k, 0.0));
		body = max(max(abs(p.x) - half_w, -p.y - h), top);
	}
	return body;
}

float sd_spiral(vec2 p, float r, float w) {
	float l = length(p);
	float a = atan(p.y, p.x);
	float k = r / (2.5 * TAU);
	float n = floor((l / k - a) / TAU);
	float d = min(abs(l - k * (a + TAU * n)), abs(l - k * (a + TAU * (n + 1.0))));
	return max(d - w, l - r);
}

float sd_flame(vec2 p, float s) {
	p /= s;
	float r = length(p - vec2(0.0, -0.25)) - 0.42;
	float tip = abs(p.x) + (p.y - 0.95) * 0.48;
	float d = max(r, tip);
	d = min(d, max(length(p - vec2(0.0, -0.25)) - 0.42, p.y - 0.0));
	return min(d, max(tip, length(p - vec2(0.0, 0.1)) - 0.62)) * s;
}
""" + EmberGLSL.GLSL + """
void fragment() {
	float best = 1.0;
	int bi = -1;
	vec2 buv = vec2(0.0);
	float bsize = 1.0;
	for (int i = 0; i < count; i++) {
		vec4 a = shp[i * 4];
		vec4 b = shp[i * 4 + 1];
		vec4 c = shp[i * 4 + 2];
		int ty = int(a.w + 0.5);
		vec3 q = rp - a.xyz;
		vec3 n = b.xyz;
		float sd = 1.0;
		vec2 uv = vec2(0.0);
		float size = b.w;
		if (ty == 11) {
			sd = length(q) - b.w;
			uv = q.xy + q.z;
		} else if (ty == 6) {
			float dn = dot(q, n);
			vec3 radial = q - n * dn;
			float rl = length(radial);
			if (rl > c.w || dot(rn, radial) < 0.2 * rl) {
				continue;
			}
			sd = abs(dn) - b.w;
			uv = vec2(rl * atan(radial.x, radial.z), dn);
		} else {
			if (dot(rn, n) < 0.2) {
				continue;
			}
			if (ty == 5) {
				vec3 ab = c.xyz - a.xyz;
				float t = clamp(dot(q, ab) / dot(ab, ab), 0.0, 1.0);
				vec3 off = q - ab * t;
				if (abs(dot(off, n)) > 0.05) {
					continue;
				}
				off -= n * dot(off, n);
				sd = length(off) - mix(b.w, c.w, t);
				uv = vec2(t * length(ab), dot(off, normalize(cross(n, ab))));
				size = max(b.w, c.w);
			} else {
				float dn = dot(q, n);
				if (abs(dn) > b.w * 0.8 + 0.03) {
					continue;
				}
				vec3 t = c.xyz;
				vec3 s = normalize(cross(t, n));
				uv = vec2(dot(q, s), dot(q, t));
				float r = b.w;
				if (ty == 0) {
					sd = sd_star(uv, r, 5.0, c.w) - r * 0.06;
				} else if (ty == 1) {
					sd = sd_star(uv, r, 4.0, c.w) - r * 0.04;
				} else if (ty == 2) {
					sd = length(uv) - r;
				} else if (ty == 3) {
					sd = abs(length(uv) - r) - c.w;
				} else if (ty == 4) {
					sd = sd_moon(vec2(uv.y, uv.x), r * c.w * 0.6, r, r * 0.9);
				} else if (ty == 7) {
					sd = min(length(uv) - r * 0.55, sd_star(uv, r, c.w, 2.4));
				} else if (ty == 8) {
					sd = sd_box(uv, vec2(r, c.w), min(r, c.w) * 0.3);
					size = min(r, c.w);
				} else if (ty == 9) {
					sd = sd_shield(uv, r, c.w);
					size = min(r, c.w);
				} else if (ty == 10) {
					sd = sd_flame(uv, r);
				} else if (ty == 12) {
					sd = sd_spiral(uv, r, c.w);
					size = c.w * 2.5;
				}
			}
		}
		if (sd < 0.0) {
			best = sd;
			bi = i;
			buv = uv;
			bsize = size;
		}
	}
	if (bi < 0) {
		discard;
	}
	vec4 d4 = shp[bi * 4 + 3];
	int mode = int(d4.w + 0.5);
	vec3 col = d4.rgb;
	float e = -best;
	float rim = smoothstep(0.0, 0.007, e);
	// satin stitches: fine ridges running across the shape (fade out where they'd shimmer)
	float k = dot(buv, vec2(0.7071, 0.7071)) * 700.0;
	float st = 0.5 + 0.5 * sin(k);
	st = mix(0.5, st, clamp(1.0 - fwidth(k) * 0.35, 0.0, 1.0));
	float h = 0.0;
	if (mode == 1) {
		float tw = 0.8 + 0.2 * sin(TIME * 2.3 + float(bi) * 1.7);
		vec3 ep = vec3(0.5 - clamp(e / min(bsize * 0.4, 0.014), 0.0, 1.0) / 3.5, 0.0, dot(rp, vec3(5.1, 3.7, 4.3)));
		vec3 em = ember(col, ep, NORMAL, VIEW) * tw;
		ALBEDO = em * 0.3;
		EMISSION = em * 1.6;
		ROUGHNESS = 0.4;
		h = rim * 0.003;
	} else if (mode == 3) {
		ALBEDO = col * mix(0.6, 1.05, rim);
		METALLIC = 0.55;
		ROUGHNESS = 0.28;
		EMISSION = col * mix(0.08, 0.22, rim);
		h = smoothstep(0.0, 0.012, e) * 0.006;
	} else if (mode == 4) {
		NORMAL = normalize(mix(NORMAL, smooth_n, 0.75));   // (sewn cloth drapes over the armour's creases)
		float wv = 0.5 + 0.25 * (sin(rp.x * 900.0) + sin(rp.y * 900.0));
		wv = mix(0.5, wv, clamp(1.0 - fwidth(rp.x * 900.0) * 0.3, 0.0, 1.0));
		float seam = 1.0 - smoothstep(0.006, 0.009, e) * (1.0 - smoothstep(0.009, 0.012, e));
		ALBEDO = col * (0.9 + 0.12 * wv) * mix(0.72, 1.0, rim) * mix(0.8, 1.0, seam);
		ROUGHNESS = 0.85;
		h = smoothstep(0.0, 0.01, e) * 0.004;
	} else {
		ALBEDO = col * (0.8 + 0.35 * st) * mix(0.55, 1.0, rim);
		METALLIC = mode == 0 ? 0.35 : 0.0;
		ROUGHNESS = mode == 0 ? 0.3 + 0.25 * (1.0 - st) : 0.65;
		EMISSION = mode == 0 ? col * (0.12 + 0.1 * st) * rim : vec3(0.0);
		h = rim * (0.003 + 0.0015 * st);
	}
	// relief: the stitching stands off the cloth (screen-space bump)
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	float hx = dFdx(h);
	float hy = dFdy(h);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 g = sign(det) * (hx * r1 + hy * r2);
	NORMAL = normalize(abs(det) * NORMAL - g * 1.5);
}
"""

# Glowing solid bits (gems, hanging stars): ember with the rim from how far each face turns away from you
const GLOW_SHADER := """
shader_type spatial;
uniform vec4 col : source_color = vec4(0.5, 0.82, 1.0, 1.0);
uniform float energy = 1.0;
uniform float sway = 0.0;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	if (sway > 0.0) {
		float a = sin(TIME * 1.7 + NODE_POSITION_WORLD.x * 3.0) * sway;
		float b = sin(TIME * 1.1 + NODE_POSITION_WORLD.z * 3.0) * sway * 0.6;
		VERTEX.yz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.yz;
		VERTEX.xy = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))) * VERTEX.xy;
		NORMAL.yz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * NORMAL.yz;
		NORMAL.xy = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))) * NORMAL.xy;
	}
}
""" + EmberGLSL.GLSL + """
void fragment() {
	vec3 e = ember(col.rgb, clamp(lp * 1.5, vec3(-0.2), vec3(0.2)), NORMAL, VIEW) * energy;
	ALBEDO = e * 0.3;
	EMISSION = e * 1.6;
	ROUGHNESS = 0.35;
}
"""

# Gold (or any metal) that sways like GLOW_SHADER's sway (for things hanging off a tip)
const SWAY_METAL_SHADER := """
shader_type spatial;
uniform vec4 col : source_color = vec4(0.98, 0.78, 0.32, 1.0);
uniform float sway = 0.0;
void vertex() {
	if (sway > 0.0) {
		float a = sin(TIME * 1.7 + NODE_POSITION_WORLD.x * 3.0) * sway;
		float b = sin(TIME * 1.1 + NODE_POSITION_WORLD.z * 3.0) * sway * 0.6;
		VERTEX.yz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.yz;
		VERTEX.xy = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))) * VERTEX.xy;
		NORMAL.yz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * NORMAL.yz;
		NORMAL.xy = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))) * NORMAL.xy;
	}
}
void fragment() {
	ALBEDO = col.rgb;
	METALLIC = 0.6;
	ROUGHNESS = 0.32;
	EMISSION = col.rgb * 0.15;
}
"""


# ---------------------------------------------------------------- measuring the KayKit parts

# The triangles of one KayKit part of character `c` (its name ends with `suffix`): positions and normals in
# model space for skinned parts, in its bone's space for parts hung on a bone (hats, capes)
static func part(c: String, suffix: String) -> Dictionary:
	var key := "part_%s%s" % [c, suffix]
	if _cache.has(key):
		return _cache[key]
	var Characters = load("res://scripts/characters.gd")
	var mi: MeshInstance3D = null
	var bone := ""
	var src: Node = Characters._source(c)
	var sk: Skeleton3D = Characters._skeleton_of(src) if src else null
	if sk:
		for ch in sk.get_children():
			if ch is MeshInstance3D and ch.name.ends_with(suffix):
				mi = ch
			elif ch is BoneAttachment3D:
				for m in ch.get_children():
					if m is MeshInstance3D and m.name.ends_with(suffix):
						mi = m
						bone = ch.bone_name
	var out := {}
	if mi and mi.mesh:
		var arr := mi.mesh.surface_get_arrays(0)
		var xf := mi.transform
		var verts := PackedVector3Array()
		var nrms := PackedVector3Array()
		for v in arr[Mesh.ARRAY_VERTEX]:
			verts.append(xf * v)
		for n in arr[Mesh.ARRAY_NORMAL]:
			nrms.append((xf.basis * n).normalized())
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
		var tri := PackedVector3Array()
		for i in idx:
			tri.append(verts[i])
		out = {"mi": mi, "arr": arr, "xf": xf, "bone": bone, "verts": verts, "nrms": nrms, "idx": idx, "tri": tri,
			"skin": mi.skin}
	_cache[key] = out
	return out


# Where the segment from -> to first meets the part's surface: [point, normal facing back along the segment],
# or [] if it misses
static func hit(d: Dictionary, from: Vector3, to: Vector3) -> Array:
	var tri: PackedVector3Array = d["tri"]
	var best := INF
	var bp := Vector3.ZERO
	var bn := Vector3.ZERO
	for i in range(0, tri.size(), 3):
		var r = Geometry3D.segment_intersects_triangle(from, to, tri[i], tri[i + 1], tri[i + 2])
		if r != null:
			var dd: float = from.distance_squared_to(r)
			if dd < best:
				best = dd
				bp = r
				bn = (tri[i + 1] - tri[i]).cross(tri[i + 2] - tri[i]).normalized()
	if best == INF:
		return []
	if bn.dot(to - from) > 0.0:
		bn = -bn
	return [bp, bn]


# The outline where the plane through `o` (normal `axis`) cuts the part: the distance from `o` to the outermost
# surface at n angles round the axis, starting at `ref` and turning toward axis x ref
static func section(d: Dictionary, o: Vector3, axis: Vector3, ref: Vector3, n := 24) -> PackedFloat32Array:
	axis = axis.normalized()
	ref = (ref - axis * ref.dot(axis)).normalized()
	var side := axis.cross(ref)
	var radii := PackedFloat32Array()
	radii.resize(n)
	radii.fill(-1.0)
	var tri: PackedVector3Array = d["tri"]
	for i in range(0, tri.size(), 3):
		var pts: Array[Vector3] = []
		for e in 3:
			var a := tri[i + e]
			var b := tri[i + (e + 1) % 3]
			var da := (a - o).dot(axis)
			var db := (b - o).dot(axis)
			if (da < 0.0) != (db < 0.0):
				pts.append(a.lerp(b, da / (da - db)))
		if pts.size() < 2:
			continue
		for k in 9:
			var x := pts[0].lerp(pts[1], k / 8.0) - o
			var r := Vector2(x.dot(ref), x.dot(side))
			var bin := posmod(int(roundf(atan2(r.y, r.x) / TAU * n)), n)
			radii[bin] = maxf(radii[bin], r.length())
	# fill the gaps, then never dip between neighbours (a band must clear every facet)
	for i in n:
		if radii[i] < 0.0:
			var a := -1.0
			var b := -1.0
			for k in range(1, n):
				if a < 0.0 and radii[posmod(i - k, n)] >= 0.0:
					a = radii[posmod(i - k, n)]
				if b < 0.0 and radii[(i + k) % n] >= 0.0:
					b = radii[(i + k) % n]
			radii[i] = maxf(maxf(a, b), 0.0)
	return radii


# A rounded band lying on that outline (gap: how far off the surface its inner face is)
static func band_mesh(o: Vector3, axis: Vector3, ref: Vector3, radii: PackedFloat32Array, gap: float, width: float,
		thick: float, sides := 8) -> ArrayMesh:
	axis = axis.normalized()
	ref = (ref - axis * ref.dot(axis)).normalized()
	var side := axis.cross(ref)
	var n := radii.size()
	var segs := n * 2
	var rows := []
	var nrows := []
	for i in segs + 1:
		var t := float(i % segs) / segs * n
		var i0 := int(t) % n
		var f := t - floorf(t)
		# smooth the outline (cubic through neighbours) and keep it outside the measured points
		var r := lerpf(radii[i0], radii[(i0 + 1) % n], f)
		r = maxf(r, lerpf(radii[i0], radii[(i0 + 1) % n], smoothstep(0.0, 1.0, f)))
		var a := TAU * t / n
		var dir := ref * cos(a) + side * sin(a)
		var c := o + dir * (r + gap + thick * 0.5)
		var row := PackedVector3Array()
		var nrow := PackedVector3Array()
		for j in sides + 1:
			var b := TAU * j / sides
			var nn := dir * cos(b) + axis * sin(b)
			row.append(c + dir * cos(b) * thick * 0.5 + axis * sin(b) * width * 0.5)
			nrow.append((dir * cos(b) / thick + axis * sin(b) / width).normalized())
		rows.append(row)
		nrows.append(nrow)
	return grid_mesh(rows, nrows)


# ---------------------------------------------------------------- decal shells

# Copies the part's triangles that `keep(centre, normal, uv)` accepts (uv: the triangle's palette swatch spot) into a mesh drawn by `mat` (a decal): skinned
# like the part (a child of the skeleton) or hung on the same bone, with each vertex's rest position and
# normal in CUSTOM0/CUSTOM1 so the shapes stay put while it moves
static func shell(sk: Skeleton3D, att: Node3D, d: Dictionary, keep: Callable, mat: Material) -> MeshInstance3D:
	var key := "shell_%d_%s" % [d["mi"].get_instance_id(), (mat as ShaderMaterial).get_meta("key", "")]
	# (cached per part and decal: the same decal always uses the same filter)
	var mesh: ArrayMesh = _cache.get(key)
	if mesh == null:
		var arr: Array = d["arr"]
		var src_v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var src_n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var bones = arr[Mesh.ARRAY_BONES]
		var weights = arr[Mesh.ARRAY_WEIGHTS]
		var per := 0
		if bones != null and src_v.size() > 0:
			per = (bones as PackedInt32Array).size() / src_v.size()
		var idx: PackedInt32Array = d["idx"]
		var rest: PackedVector3Array = d["verts"]
		var rn: PackedVector3Array = d["nrms"]
		var uvs = arr[Mesh.ARRAY_TEX_UV]
		# the normal averaged over every vertex at the same spot (KayKit splits vertices at hard edges)
		var welded := {}
		for i in rest.size():
			var wk := (rest[i] * 2000.0).round()
			welded[wk] = welded.get(wk, Vector3.ZERO) + rn[i]
		var remap := {}
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		var c0 := PackedFloat32Array()
		var c1 := PackedFloat32Array()
		var tg := PackedFloat32Array()
		var bo := PackedInt32Array()
		var we := PackedFloat32Array()
		var out_idx := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var a := rest[idx[t]]
			var b := rest[idx[t + 1]]
			var c := rest[idx[t + 2]]
			var fn := (rn[idx[t]] + rn[idx[t + 1]] + rn[idx[t + 2]]).normalized()
			var uv: Vector2 = (uvs as PackedVector2Array)[idx[t]] if uvs != null else Vector2.ZERO
			if not keep.call((a + b + c) / 3.0, fn, uv):
				continue
			for k in 3:
				var i := idx[t + k]
				if not remap.has(i):
					remap[i] = v.size()
					v.append(src_v[i])
					nn.append(src_n[i])
					c0.append_array([rest[i].x, rest[i].y, rest[i].z, 0.0])
					c1.append_array([rn[i].x, rn[i].y, rn[i].z, 0.0])
					# (the lift direction, in the mesh's own space: undo the part's transform)
					var wn: Vector3 = welded[(rest[i] * 2000.0).round()]
					wn = (d["xf"].basis.inverse() * wn).normalized() if wn.length() > 0.001 else src_n[i]
					tg.append_array([wn.x, wn.y, wn.z, 1.0])
					for j in per:
						bo.append(bones[i * per + j])
						we.append(weights[i * per + j])
				out_idx.append(remap[i])
		mesh = ArrayMesh.new()
		if not out_idx.is_empty():
			var na := []
			na.resize(Mesh.ARRAY_MAX)
			na[Mesh.ARRAY_VERTEX] = v
			na[Mesh.ARRAY_NORMAL] = nn
			na[Mesh.ARRAY_CUSTOM0] = c0
			na[Mesh.ARRAY_CUSTOM1] = c1
			na[Mesh.ARRAY_TANGENT] = tg
			na[Mesh.ARRAY_INDEX] = out_idx
			var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | \
				(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
			if per > 0:
				na[Mesh.ARRAY_BONES] = bo
				na[Mesh.ARRAY_WEIGHTS] = we
				if per == 8:
					flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na, [], {}, flags)
		_cache[key] = mesh
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if d["bone"] == "":
		mi.name = "Shell"
		sk.add_child(mi)
		mi.skeleton = NodePath("..")
		mi.skin = d["skin"]
	else:
		var holder: Node3D = att
		if (att as BoneAttachment3D) == null or (att as BoneAttachment3D).bone_name != d["bone"]:
			holder = BoneAttachment3D.new()
			(holder as BoneAttachment3D).bone_name = d["bone"]
			sk.add_child(holder)
		holder.add_child(mi)
		mi.transform = d["xf"]
	# (the rest positions in CUSTOM0 were already moved by the part's own transform)
	return mi


# A decal material for one list of shapes (cached by key)
static func decal(key: String, shapes: PackedVector4Array, lift := 0.005) -> ShaderMaterial:
	var k := "decal_" + key
	if _cache.has(k):
		return _cache[k]
	if not _cache.has("_decal_shader"):
		var sh := Shader.new()
		sh.code = DECAL_SHADER
		_cache["_decal_shader"] = sh
	var m := ShaderMaterial.new()
	m.shader = _cache["_decal_shader"]
	var arr := PackedVector4Array(shapes)
	var cnt := mini(arr.size() / 4, MAX_SHAPES)
	if cnt < arr.size() / 4:
		push_warning("skin_details: too many decal shapes in %s (%d)" % [key, arr.size() / 4])
	arr.resize(MAX_SHAPES * 4)
	m.set_shader_parameter("shp", arr)
	m.set_shader_parameter("count", cnt)
	m.set_shader_parameter("lift", lift)
	m.set_meta("key", key)
	_cache[k] = m
	return m


# Shapes for DECAL_SHADER, 4 vec4 each: [pos, type] [normal, a] [up, b] [colour, mode]
static func flat_shape(s: PackedVector4Array, type: int, pos: Vector3, n: Vector3, a: float, up: Vector3, b: float,
		col: Color, mode: int) -> void:
	n = n.normalized()
	up = (up - n * up.dot(n))
	up = up.normalized() if up.length() > 0.001 else n.cross(Vector3.RIGHT).normalized()
	s.append(Vector4(pos.x, pos.y, pos.z, type))
	s.append(Vector4(n.x, n.y, n.z, a))
	s.append(Vector4(up.x, up.y, up.z, b))
	s.append(Vector4(col.r, col.g, col.b, mode))


static func stroke_shape(s: PackedVector4Array, a: Vector3, b: Vector3, n: Vector3, wa: float, wb: float, col: Color, mode: int) -> void:
	n = n.normalized()
	s.append(Vector4(a.x, a.y, a.z, SHAPE_STROKE))
	s.append(Vector4(n.x, n.y, n.z, wa))
	s.append(Vector4(b.x, b.y, b.z, wb))
	s.append(Vector4(col.r, col.g, col.b, mode))


static func band_shape(s: PackedVector4Array, pos: Vector3, axis: Vector3, half_w: float, reach: float, col: Color, mode: int) -> void:
	axis = axis.normalized()
	s.append(Vector4(pos.x, pos.y, pos.z, SHAPE_BAND))
	s.append(Vector4(axis.x, axis.y, axis.z, half_w))
	s.append(Vector4(0, 0, 0, reach))
	s.append(Vector4(col.r, col.g, col.b, mode))


# A flat shape where the segment from -> to meets the part (nothing if it misses); returns the point or null
static func _on(s: PackedVector4Array, d: Dictionary, from: Vector3, to: Vector3, type: int, a: float, b: float,
		col: Color, mode: int, up := Vector3.UP):
	var h := hit(d, from, to)
	if h.is_empty():
		return null
	flat_shape(s, type, h[0], h[1], a, up, b, col, mode)
	return h[0]


static func on_surface(s: PackedVector4Array, d: Dictionary, from: Vector3, to: Vector3, type: int, a: float, b: float,
		col: Color, mode: int, up := Vector3.UP):
	return _on(s, d, from, to, type, a, b, col, mode, up)


# ---------------------------------------------------------------- meshes

# Quads between rows of points (each row the same length), smooth normals given per point. Each triangle is
# turned to face the way its normals point (Godot's front faces wind clockwise).
static func grid_mesh(rows: Array, nrows: Array, crows := []) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := not crows.is_empty()
	for i in rows.size() - 1:
		var r0: PackedVector3Array = rows[i]
		var r1: PackedVector3Array = rows[i + 1]
		var n0: PackedVector3Array = nrows[i]
		var n1: PackedVector3Array = nrows[i + 1]
		var c0: Color = crows[i] if cols else Color.WHITE
		var c1: Color = crows[i + 1] if cols else Color.WHITE
		for j in r0.size() - 1:
			_tri(st, r0[j], r1[j], r1[j + 1], n0[j], n1[j], n1[j + 1], [c0, c1, c1] if cols else [])
			_tri(st, r0[j], r1[j + 1], r0[j + 1], n0[j], n1[j + 1], n0[j + 1], [c0, c1, c0] if cols else [])
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, cols := []) -> void:
	var f := (b - a).cross(c - a)
	if f.length_squared() < 1e-14:
		return
	var o := [0, 1, 2]
	if f.dot(na + nb + nc) > 0.0:
		o = [0, 2, 1]
	var p := [a, b, c]
	var n := [na, nb, nc]
	for k in o:
		if not cols.is_empty():
			st.set_color(cols[k])
		st.set_normal(n[k])
		st.add_vertex(p[k])


# A lathe: profile points (radius, height), from the bottom up, turned round +Y
static func lathe(profile: Array, segs := 12) -> ArrayMesh:
	var rows := []
	var nrows := []
	var pn := profile.size()
	for j in segs + 1:
		var a := TAU * j / segs
		var dir := Vector3(sin(a), 0, cos(a))
		var row := PackedVector3Array()
		var nrow := PackedVector3Array()
		for i in pn:
			var p: Vector2 = profile[i]
			var prev: Vector2 = profile[maxi(i - 1, 0)]
			var next: Vector2 = profile[mini(i + 1, pn - 1)]
			var tg := (next - prev).normalized()
			var n2 := Vector2(tg.y, -tg.x)   # outward for a bottom-to-top profile
			row.append(dir * p.x + Vector3(0, p.y, 0))
			nrow.append((dir * n2.x + Vector3(0, n2.y, 0)).normalized())
		rows.append(row)
		nrows.append(nrow)
	return grid_mesh(rows, nrows)


# A tube through points with a radius at each (ends closed by shrinking to a point when the radius there is 0)
static func tube(pts: Array, radii: Array, sides := 6) -> ArrayMesh:
	var rows := []
	var nrows := []
	var n := pts.size()
	var prev_x := Vector3.ZERO
	for i in n:
		var p: Vector3 = pts[i]
		var tg: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var x := prev_x - tg * prev_x.dot(tg)
		if x.length() < 0.01:
			x = tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT)
		x = x.normalized()
		prev_x = x
		var y := tg.cross(x)
		var row := PackedVector3Array()
		var nrow := PackedVector3Array()
		for j in sides + 1:
			var a := TAU * j / sides
			var nn := x * cos(a) + y * sin(a)
			row.append(p + nn * float(radii[i]))
			nrow.append(nn)
		rows.append(row)
		nrows.append(nrow)
	# round end caps
	var m := grid_mesh(rows, nrows)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(m, 0, Transform3D.IDENTITY)
	for e in [0, n - 1]:
		var row: PackedVector3Array = rows[e]
		var p: Vector3 = pts[e]
		var out: Vector3 = (p - (pts[1] if e == 0 else pts[n - 2])).normalized()
		var tip := p + out * float(radii[e]) * 0.6
		for j in sides:
			var na := (row[j] - p).normalized()
			var nb := (row[j + 1] - p).normalized()
			_tri(st, row[j], row[j + 1], tip, (na + out).normalized(), (nb + out).normalized(), out)
	return st.commit()


static func torus_mesh(r: float, tube_r: float, rings := 16, sides := 6) -> ArrayMesh:
	var rows := []
	var nrows := []
	for i in rings + 1:
		var a := TAU * i / rings
		var dir := Vector3(cos(a), 0, sin(a))
		var row := PackedVector3Array()
		var nrow := PackedVector3Array()
		for j in sides + 1:
			var b := TAU * j / sides
			var nn := dir * cos(b) + Vector3(0, sin(b), 0)
			row.append(dir * r + nn * tube_r)
			nrow.append(nn)
		rows.append(row)
		nrows.append(nrow)
	return grid_mesh(rows, nrows)


# A plump star (bevelled both sides), in the XY plane facing +Z, one point up
static func puffy_star(r_out: float, r_in: float, depth: float, points := 5) -> ArrayMesh:
	var k := "puffy_%.3f_%.3f_%.3f_%d" % [r_out, r_in, depth, points]
	if _cache.has(k):
		return _cache[k]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline: Array[Vector3] = []
	for i in points * 2:
		var a := TAU * i / (points * 2.0)
		var r := r_out if i % 2 == 0 else r_in
		outline.append(Vector3(sin(a) * r, cos(a) * r, 0))
	for side in [1.0, -1.0]:
		var top := Vector3(0, 0, depth * 0.5 * side)
		for i in outline.size():
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			var ma := a * 0.5 + Vector3(0, 0, depth * 0.38 * side)
			var mb := b * 0.5 + Vector3(0, 0, depth * 0.38 * side)
			var na := (a.normalized() * 0.8 + Vector3(0, 0, side * 0.6)).normalized()
			var nb := (b.normalized() * 0.8 + Vector3(0, 0, side * 0.6)).normalized()
			var nm := Vector3(0, 0, side)
			_tri(st, a, b, mb, na, nb, (nb + nm).normalized())
			_tri(st, a, mb, ma, na, (nb + nm).normalized(), (na + nm).normalized())
			_tri(st, ma, mb, top, (na + nm).normalized(), (nb + nm).normalized(), nm)
	var m := st.commit()
	_cache[k] = m
	return m


# A crescent moon in the XY plane, facing +Z, horns toward +X, rounded edges
static func moon_mesh(r: float, w: float, depth: float) -> ArrayMesh:
	var segs := 16
	var a0 := deg_to_rad(40.0)
	var a1 := deg_to_rad(320.0)
	var rows := []
	var nrows := []
	for i in segs + 1:
		var t := float(i) / segs
		var a := lerpf(a0, a1, t)
		var dir := Vector3(cos(a), sin(a), 0)
		var ww := w * (0.12 + 0.88 * sin(PI * t))
		var c := dir * (r - ww * 0.5)
		var row := PackedVector3Array()
		var nrow := PackedVector3Array()
		for j in 9:
			var b := TAU * j / 8.0
			var nn := (dir * cos(b) + Vector3(0, 0, sin(b))).normalized()
			row.append(c + dir * cos(b) * ww * 0.5 + Vector3(0, 0, sin(b) * depth * 0.5))
			nrow.append(nn)
		rows.append(row)
		nrows.append(nrow)
	return grid_mesh(rows, nrows)


# A feather: a leaf pointing +Y from the origin (length l), cupped and curling a little toward +Z at the tip,
# with a ridge down its quill; vertex colours run from a golden root to a white tip (use feather_mat)
static func feather_mesh(l: float) -> ArrayMesh:
	var k := "feather_%.3f" % l
	if _cache.has(k):
		return _cache[k]
	var rows := []
	var nrows := []
	var crows := []
	var segs := 9
	var sides := 10
	for i in segs + 1:
		var t := float(i) / segs
		var w := l * 0.19 * sin(PI * pow(t, 0.75)) + 0.003
		var y := t * l
		var bend := 0.08 * l * t * t
		var row := PackedVector3Array()
		var nrow := PackedVector3Array()
		for j in sides + 1:
			var a := TAU * j / sides
			var x := cos(a) * w
			row.append(Vector3(x, y, sin(a) * w * 0.28 + bend - 0.25 * x * x / maxf(w, 0.01)))
			nrow.append(Vector3(cos(a) * 0.3, 0.0, sin(a)).normalized())
		rows.append(row)
		nrows.append(nrow)
		crows.append(Color(1.0, 0.84, 0.5).lerp(Color.WHITE, smoothstep(0.0, 0.45, t)))
	var m := grid_mesh(rows, nrows, crows)
	_cache[k] = m
	return m


static func feather_mat(c: Color) -> Material:
	var k := "feather_mat_%s" % c.to_html()
	if not _cache.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.75
		m.rim_enabled = true
		m.rim = 0.4
		_cache[k] = m
	return _cache[k]


# A crystal: a long hexagonal gem pointed at both ends (centre at the origin, along Y)
static func gem_mesh(r: float, h: float) -> ArrayMesh:
	return lathe([Vector2(0.0, -h * 0.55), Vector2(r * 0.8, -h * 0.2), Vector2(r, 0.0), Vector2(r * 0.8, h * 0.18), Vector2(0.0, h * 0.45)], 6)


# Pieces [mesh, transform] merged into one mesh
static func merge(pieces: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for pc in pieces:
		var m: Mesh = pc[0]
		if m == null or m.get_surface_count() == 0:
			continue
		st.append_from(m, 0, pc[1])
		any = true
	if not any:
		return ArrayMesh.new()
	return st.commit()


static func add_mesh(parent: Node3D, mesh: Mesh, mat: Material, xf := Transform3D.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# A node under `att` whose children are placed in model space at the bone's rest pose
static func pivot(sk: Skeleton3D, att: Node3D) -> Node3D:
	var p := Node3D.new()
	p.transform = sk.get_bone_global_rest(sk.find_bone((att as BoneAttachment3D).bone_name)).affine_inverse()
	att.add_child(p)
	return p


static func bone_pivot(sk: Skeleton3D, bone: String) -> Node3D:
	var a := BoneAttachment3D.new()
	a.bone_name = bone
	sk.add_child(a)
	return pivot(sk, a)


# ---------------------------------------------------------------- materials

static func gold_mat(c: Color) -> Material:
	var k := "gold_%s" % c.to_html()
	if not _cache.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.metallic = 0.6
		m.roughness = 0.3
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.15
		_cache[k] = m
	return _cache[k]


static func plain_mat(c: Color, rough := 0.7, metal := 0.0) -> Material:
	var k := "plain_%s_%.2f_%.2f" % [c.to_html(), rough, metal]
	if not _cache.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		m.metallic = metal
		_cache[k] = m
	return _cache[k]


static func glow_mat(c: Color, energy := 1.0, sway := 0.0) -> Material:
	var k := "glow_%s_%.2f_%.2f" % [c.to_html(), energy, sway]
	if not _cache.has(k):
		if not _cache.has("_glow_shader"):
			var sh := Shader.new()
			sh.code = GLOW_SHADER
			_cache["_glow_shader"] = sh
		var m := ShaderMaterial.new()
		m.shader = _cache["_glow_shader"]
		m.set_shader_parameter("col", c)
		m.set_shader_parameter("energy", energy)
		m.set_shader_parameter("sway", sway)
		_cache[k] = m
	return _cache[k]


# Materials for things hanging off a tip: they sway about their node's origin
static func hang_mat(c: Color, glowing: bool) -> Material:
	if glowing:
		return glow_mat(c, 1.0, 0.16)
	var k := "hang_%s" % c.to_html()
	if not _cache.has(k):
		var sh := Shader.new()
		sh.code = SWAY_METAL_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("col", c)
		m.set_shader_parameter("sway", 0.16)
		_cache[k] = m
	return _cache[k]
