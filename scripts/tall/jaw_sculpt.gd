# The women's lower jaw (Sara, Dec 7: "The model chins are still too weak. It looks like the mouth goes straight into
# the neck ... Please add a visible chin, but don't make it pointy"; a female jawline defined from the side and the
# front without looking boxy or heavy, the gonial angle about 125-128 degrees, the chin's projection balanced).
#
# A head's surface function (its _head_r: the point the way d points, from the head's centre) is reshaped below the
# cheeks by a solid jaw, along the same ray from the centre, so every grid built on it keeps its rows and columns:
#   - the mandible: in profile a lower border from the menton back to the gonion (under the ear), the back edge of the
#     ramus from there up to the condyle in front of the ear; from below an arch narrowing from the jaw's angles to
#     the chin; its sides lean out a little going up, so from the front the face tapers into the jaw in one line;
#   - the chin: a soft ellipsoid (a broad U from the front and from below, never a point), blended into the arch;
#   - under it the old lower face is cut level with the lower border (a clean under-chin running back to the neck),
#     and optionally behind the ramus below a line rising back from the gonion (a head whose underside bulged).
# The face itself (lips, the fold under them, cheeks) stays the head's own: the jaw rises inside it and only shows
# where it stands out. Everything is in the head's own design units, relative to its centre, +Z front, +Y up.
#
#   sculpt(p, J)          p = the head's point (from its centre) -> the reshaped point on the same ray
#   field(q, J)           the jaw solid's (signed, roughly a distance) value at q: > 0 inside
#   gonial_angle(J)       the angle (degrees) between the ramus's back edge and the lower border, in profile
#
# J (a Dictionary):
#   gon, con   Vector2(z, y): the gonion and the condyle (the ramus's back edge runs between them)
#   chin       Vector3(0, y, z): the chin's centre; chin_r Vector3: its half sizes (its bottom is the menton)
#   gw         the jaw's half width at the gonion; cw: the arch's half width where it meets the chin
#   cheek_w    the face's half width at the cheeks, cheek_h above the lower border: the jaw's sides lean out going
#              up and reach it there in one easy curve (and the old face is held inside that curve: no jowls)
#   k          the rounding of the jaw's edges (lower border, angle); kc: the chin into the arch; ko: the jaw into
#              the face (and the cut into the old surface)
#   nape       (optional) radians: behind the ramus, the old surface below a line rising back from the gonion at
#              this slope is cut too (to the neck); nape_back: how far back of the gonion that cut reaches
#   top        nothing above this height changes; back: nothing behind this z changes
extends RefCounted


static func _smin(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


static func _smax(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return maxf(a, b) + h * h * k * 0.25


static func gonial_angle(J: Dictionary) -> float:
	var gon: Vector2 = J["gon"]
	var con: Vector2 = J["con"]
	var c: Vector3 = J["chin"]
	var men := Vector2(c.z, c.y - (J["chin_r"] as Vector3).y)
	return absf(rad_to_deg((con - gon).angle_to(men - gon)))


# The lower border's upward normal and the ramus's forward normal (profile plane: x = z, y = y).
static func _frame(J: Dictionary) -> Array:
	var gon: Vector2 = J["gon"]
	var con: Vector2 = J["con"]
	var c: Vector3 = J["chin"]
	var men := Vector2(c.z, c.y - (J["chin_r"] as Vector3).y)
	var bd := (men - gon).normalized()
	var nb := Vector2(-bd.y, bd.x)            # up (and a little forward)
	var u := (con - gon).normalized()
	var nr := Vector2(u.y, -u.x)              # forward (and a little up)
	return [nb, nr]


# The arch's half width at depth z, b1 above the lower border: from the angles of the jaw narrowing to the chin as a
# parabola (a rounded U from below, never a V), its sides leaning out going up to the cheeks' width (a gentle convex
# line from the front: the cheek runs down into the jaw).
static func arch_w(z: float, b1: float, J: Dictionary, u_max := 9.0) -> float:
	var gon: Vector2 = J["gon"]
	var c: Vector3 = J["chin"]
	var t := clampf((z - gon.x) / (c.z - gon.x), 0.0, 1.0)
	var cw: float = J["cw"]
	var gw: float = J["gw"]
	var u := minf(maxf(b1, 0.0) / float(J["cheek_h"]), u_max)
	var s := u * (1.3 - 0.3 * u) if u < 1.0 else 1.0 + 0.7 * (u - 1.0) + 2.0 * (u - 1.0) * (u - 1.0)
	return cw + (gw - cw) * sqrt(1.0 - t) * (1.0 - 0.15 * t) + (float(J["cheek_w"]) - gw) * s


# The mandible and chin, > 0 inside.
static func field(q: Vector3, J: Dictionary, fr := []) -> float:
	if fr.is_empty():
		fr = _frame(J)
	var gon: Vector2 = J["gon"]
	var con: Vector2 = J["con"]
	var c: Vector3 = J["chin"]
	var cr: Vector3 = J["chin_r"]
	var k: float = J["k"]
	var kc: float = J["kc"]
	var zy := Vector2(q.z, q.y) - gon
	var ax := absf(q.x)
	var b1 := zy.dot(fr[0])                   # above the lower border
	var b2 := zy.dot(fr[1])                   # in front of the ramus
	# inside the arch (a little inside the face's own side higher up, where the two would run together; the bone
	# itself stops leaning out halfway up: above that the face, held to the same curve, carries the line on)
	var b3 := (arch_w(q.z, b1, J, 0.6) - 0.004 * smoothstep(0.15, 0.6, b1 / float(J["cheek_h"])) - ax) * 0.95
	var b4 := con.y + 0.004 - q.y             # (its top: always inside the face)
	var b5 := c.z - q.z                        # (the arch ends at the chin's middle: the chin rounds its front)
	var body := _smin(b1, b2, k)
	body = _smin(body, b3, k)
	body = minf(body, b4)
	body = _smin(body, b5, kc)
	# the chin: an ellipsoid (a close distance estimate)
	var e := Vector3(ax, q.y - c.y, q.z - c.z)
	var k0 := (e / cr).length()
	var k1 := (e / (cr * cr)).length()
	var ball := -k0 * (k0 - 1.0) / maxf(k1, 1e-9)
	return _smax(body, ball, kc)


# Where the old surface is kept (> 0): above the lower border, or behind the ramus (above the nape line, if any).
static func keep(q: Vector3, J: Dictionary, fr := []) -> float:
	if fr.is_empty():
		fr = _frame(J)
	var gon: Vector2 = J["gon"]
	var zy := Vector2(q.z, q.y) - gon
	var b1 := zy.dot(fr[0])
	var b2 := zy.dot(fr[1])
	var behind := -b2
	# (in front of the ramus the old face may not stand out of the jaw's sides: it tapers with the jaw, up to the
	# cheeks, where it is the face's own again)
	var side := arch_w(q.z, b1, J) - absf(q.x) + 0.002
	b1 = minf(b1, side)
	if J.has("nape"):
		var a: float = J["nape"]
		var b6 := zy.dot(Vector2(sin(a), cos(a)))
		b6 += 2.0 * smoothstep(-float(J.get("nape_back", 0.05)), -float(J.get("nape_back", 0.05)) - 0.03, zy.x)
		behind = minf(behind, b6)
	return maxf(b1, behind)


static func _f(dir: Vector3, t: float, r0: float, J: Dictionary, fr: Array) -> float:
	var q := dir * t
	var ko: float = J["ko"]
	return _smax(_smin(r0 - t, keep(q, J, fr), ko), field(q, J, fr), ko)


static func sculpt(p: Vector3, J: Dictionary) -> Vector3:
	if p.y > float(J["top"]) or p.z < float(J["back"]):
		return p
	var r0 := p.length()
	if r0 < 1e-6:
		return p
	var dir := p / r0
	var fr := _frame(J)
	var step := 0.003
	var f0 := _f(dir, r0, r0, J, fr)
	var lo := r0
	var hi := r0
	if f0 >= 0.0:
		# out: to where it turns negative
		var found := false
		for i in 40:
			hi = r0 + step * (i + 1)
			if _f(dir, hi, r0, J, fr) < 0.0:
				found = true
				break
			lo = hi
		if not found:
			return dir * hi
	else:
		var found := false
		for i in 60:
			lo = r0 - step * (i + 1)
			if lo <= 0.01:
				break
			if _f(dir, lo, r0, J, fr) >= 0.0:
				found = true
				break
			hi = lo
		if not found:
			return p
	for i in 14:
		var mid := (lo + hi) * 0.5
		if _f(dir, mid, r0, J, fr) >= 0.0:
			lo = mid
		else:
			hi = mid
	return dir * ((lo + hi) * 0.5)
