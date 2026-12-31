# Sarge the penguin (Ted, Dec 10: "A super cute penguin named 'Sarge'. It can flap its wings a little and squeak or
# something for an animation"; Dec 11: "remove the hat... just name her Sarge. Her feet/legs are not currently
# attached": no cap now, and short legs run from her feet up into her belly). A round little penguin about 53 cm
# tall (the old cap's code is kept below, unused): a navy egg of a body
# with a cream heart-shaped face and belly, big glossy eyes with two sparkles each, rosy cheeks, a small orange beak
# (the lower half opens), stubby flippers with cream undersides and three gold sergeant's chevrons on each, orange
# webbed feet, a little tail, and an olive patrol cap with a gold chevron badge, worn at a jaunty tilt.
#
# Built in named parts (one MeshInstance each, every mesh in the prop's own space at no offset, so at rest it draws
# as one model): Body (body, tail, cheeks), EyeL / EyeR (each with its sparkles), HappyL / HappyR (the closed, smiling
# eyes: hidden except mid-squeak), BeakUpper, BeakLower, FlipperL / FlipperR (+x is his left: he faces +z), Feet,
# Cap. Each carries meta "pivot" (what it turns about). prop_animator.gd's "squeak" kind finds them by name and calls
# pose() with the time since the press: he bobs down, pops up onto his toes with a squeak (beak open, eyes squeezed
# happy), flaps his flippers a few times, waddles a little and settles; every third press he squeaks twice. All of
# it from the press count and the time, so every screen plays the same thing. sounds() says when each sound goes.
# Colours written as seen (vertex colours, sRGB); the body's cream face and belly are painted per pixel by its own
# small shader (`_feather_code`), so the edge stays clean. No textures, no particles, no randomness. ~9,300 triangles.
extends RefCounted

const ID := "sarge_penguin"
const TYPES := {
	ID: {"shape": "cylinder", "radius": 0.22, "height": 0.53, "label": "Sarge", "hp": 60, "speed": 7.0, "mass": 0.7, "cat": "Creatures"},
}

const INK := Color(0.11, 0.14, 0.23)      # his back: navy, nearly black
const INK_TOP := Color(0.16, 0.2, 0.33)   # a little bluer on his crown
const CREAM := Color(0.98, 0.96, 0.9)
const CREAM_LOW := Color(0.92, 0.89, 0.82)
const UNDER := Color(0.86, 0.88, 0.92)    # flipper undersides
const BEAK := Color(1.0, 0.6, 0.12)
const BEAK_TIP := Color(0.96, 0.44, 0.08)
const FOOT := Color(1.0, 0.56, 0.16)
const CHEEK := Color(1.0, 0.56, 0.64)
const EYE := Color(0.035, 0.035, 0.06)
const SHINE := Color(1.0, 1.0, 1.0)
const CAP := Color(0.37, 0.43, 0.24)
const CAP_DARK := Color(0.25, 0.3, 0.16)
const GOLD := Color(1.0, 0.8, 0.24)

# The body: an egg round C, rounder up top (his head), fuller at the bottom.
const C := Vector3(0, 0.275, 0)
const R := 0.2           # its radius across at the middle
const DEPTH := 0.9       # front to back, as a share of across
const RY_UP := 0.25      # crown 0.525 up
const RY_DN := 0.245     # bottom 0.03 up (his feet are under it)
# Where things sit on the body, as (t from the crown, a round from +x; a = PI/2 is straight ahead)
const EYE_T := 0.98
const EYE_A := 0.39
const BEAK_T := 1.2
const CHEEK_T := 1.24
const CHEEK_A := 0.64
const SHOULDER_T := 1.22
const ELBOW_T := 2.08
const FLIP_A := 0.14     # flippers a little forward of his sides

const CAP_AT := Vector3(0.0, 0.498, -0.004)
const CAP_TILT := Vector3(-0.1, 0.0, -0.16)   # (back a little and over to his right: jaunty)

static var _meshes := {}
static var _mats := {}


static func has(type_name: String) -> bool:
	return type_name == ID


static func types() -> Dictionary:
	return TYPES.duplicate(true)


# ---------------------------------------------------------------- the prop

static func make(_type_name := ID) -> Node3D:
	if _meshes.is_empty():
		_build_all()
	var root := Node3D.new()
	for nm: String in ["Body", "Feet", "EyeL", "EyeR", "HappyL", "HappyR", "BeakUpper", "BeakLower", "FlipperL", "FlipperR"]:
		var mi := MeshInstance3D.new()
		mi.name = nm
		mi.mesh = _meshes[nm]
		mi.material_override = material(_mat_of(nm))
		var piv: Vector3 = _meshes["pivot:" + nm]
		mi.set_meta("pivot", piv)
		mi.visible = not nm.begins_with("Happy")   # (only while he squeezes his eyes shut)
		root.add_child(mi)
	return root


static func _mat_of(nm: String) -> String:
	match nm:
		"EyeL", "EyeR", "HappyL", "HappyR": return "eye"
		"BeakUpper", "BeakLower", "Feet": return "beak"
		"Cap": return "cap"
	return "feather"


static func material(kind: String) -> Material:
	if _mats.has(kind):
		return _mats[kind]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	match kind:
		"eye":
			m.roughness = 0.08
			m.metallic_specular = 0.9
			m.clearcoat_enabled = true
			m.clearcoat = 1.0
			m.clearcoat_roughness = 0.05
		"beak":
			m.roughness = 0.42
		"cap":
			m.roughness = 0.9
		_:
			var sm := ShaderMaterial.new()
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(_feather_code())
			sm.shader = sh
			sm.set_shader_parameter("eye_l", _eye_u(-1.0))
			sm.set_shader_parameter("eye_r", _eye_u(1.0))
			_mats[kind] = sm
			return sm
	_mats[kind] = m
	return m


# The feathers: vertex colour as drawn, except where a vertex's alpha is 0 (the body itself), which is painted here
# per pixel from its own (model-space) place by the same rule as body_color(), so the cream face's edge is a clean,
# smooth line however coarse the mesh. Colours written as seen, made linear once at the end.
static func _feather_code() -> String:
	var hx := func(c: Color) -> String: return "vec3(%.4f, %.4f, %.4f)" % [c.r, c.g, c.b]
	return """shader_type spatial;
render_mode diffuse_burley;
uniform vec3 eye_l;
uniform vec3 eye_r;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	vec3 col = COLOR.rgb;
	if (COLOR.a < 0.5) {
		vec3 d = op - %s;
		d.x /= %.4f; d.z /= %.4f; d.y /= d.y >= 0.0 ? %.4f : %.4f;
		vec3 u = normalize(d);
		float f = 1.0 - (pow(abs(u.x / %.3f), 2.0) + pow(abs((u.y + %.3f) / %.3f), 2.0)) - max(0.0, 0.2 - u.z) * 6.0;
		f = max(f, 1.0 - dot(u - eye_l, u - eye_l) / %.4f);
		f = max(f, 1.0 - dot(u - eye_r, u - eye_r) / %.4f);
		float aa = max(fwidth(f), 0.012);
		float w = smoothstep(-aa, aa, f);
		vec3 dark = mix(%s, %s, smoothstep(0.3, 0.95, u.y));
		vec3 light = mix(%s, %s, smoothstep(-0.8, 0.1, u.y));
		col = mix(dark, light, w);
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.72;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
""" % [hx.call(Color(C.x, C.y, C.z)), R, R * DEPTH, RY_UP, RY_DN, BELLY.x, BELLY.y, BELLY.z, PATCH * PATCH, PATCH * PATCH,
			hx.call(INK), hx.call(INK_TOP), hx.call(CREAM_LOW), hx.call(CREAM)]


# ---------------------------------------------------------------- the shape

# A point on the body (t from the crown, a round from +x).
static func body_point(t: float, a: float) -> Vector3:
	var ct := cos(t)
	var stt := sin(t)
	var e := 1.0 if ct >= 0.0 else 0.8   # (a superellipse below the middle: a fuller, flatter bottom)
	var y := signf(ct) * pow(absf(ct), e) * (RY_UP if ct >= 0.0 else RY_DN)
	var rr := pow(stt, e) * R * (1.0 + 0.08 * maxf(-ct, 0.0))
	var x := cos(a) * rr
	var z := sin(a) * rr * DEPTH
	if z > 0.0:
		z *= 1.0 + 0.05 * smoothstep(0.6, -0.5, ct)   # (a round little tummy)
	return C + Vector3(x, y, z)


static func body_normal(t: float, a: float) -> Vector3:
	var tt := clampf(t, 0.002, PI - 0.002)
	var dt := body_point(tt + 0.001, a) - body_point(tt - 0.001, a)
	var da := body_point(tt, a + 0.001) - body_point(tt, a - 0.001)
	var n := dt.cross(da).normalized()
	if n.dot(body_point(tt, a) - C) < 0.0:
		n = -n
	return n


# The unit direction a body point is painted by.
static func _u(t: float, a: float) -> Vector3:
	return Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a))


# The body's colour: a cream heart of a face (two round patches round the eyes, a navy point between them) running
# into a big cream belly; navy everywhere else, a little bluer on the crown.
# (Alpha 0: the feather shader paints it again per pixel; these vertex colours are only its rough copy.)
const BELLY := Vector3(0.6, 0.16, 0.76)   # the belly patch: half-width, how far down its middle is, half-height
const PATCH := 0.29                        # each eye patch's radius
static func body_color(t: float, a: float) -> Color:
	var u := _mask_u(body_point(t, a))
	var f := 1.0 - (pow(u.x / BELLY.x, 2.0) + pow((u.y + BELLY.y) / BELLY.z, 2.0)) - maxf(0.0, 0.2 - u.z) * 6.0
	for s: float in [-1.0, 1.0]:
		var ed := _eye_u(s)
		f = maxf(f, 1.0 - (u - ed).length_squared() / (PATCH * PATCH))
	var w := smoothstep(-0.07, 0.07, f)
	var dark := INK.lerp(INK_TOP, smoothstep(0.3, 0.95, u.y))
	var light := CREAM_LOW.lerp(CREAM, smoothstep(-0.8, 0.1, u.y))
	var c := dark.lerp(light, w)
	c.a = 0.0
	return c


# The direction a body point is painted by (the shader works it out the same way).
static func _mask_u(p: Vector3) -> Vector3:
	var d := p - C
	d.x /= R
	d.z /= R * DEPTH
	d.y /= RY_UP if d.y >= 0.0 else RY_DN
	return d.normalized()


# Where an eye patch is centred (s: which side).
static func _eye_u(s: float) -> Vector3:
	return _mask_u(body_point(EYE_T - 0.02, PI * 0.5 - s * EYE_A))


static func _frame_at(t: float, a: float) -> Basis:
	var n := body_normal(t, a)
	var up := (Vector3.UP - n * n.dot(Vector3.UP)).normalized()
	var x := up.cross(n).normalized()
	return Basis(x, up, n)


static func _build_all() -> void:
	var bags := {}
	for nm in ["Body", "Feet", "EyeL", "EyeR", "HappyL", "HappyR", "BeakUpper", "BeakLower", "FlipperL", "FlipperR"]:
		bags[nm] = Bag.new()
	var piv := {}
	# the body
	var body: Bag = bags["Body"]
	body.grid(36, 56, func(t: float, a: float) -> Vector3: return body_point(t, a),
			func(t: float, a: float) -> Color: return body_color(t, a), C)
	# a little tail, out the back at the bottom
	body.ellipsoid(Vector3(0, 0.075, -0.155), Basis(Vector3.RIGHT, 0.55), Vector3(0.045, 0.015, 0.045), INK, 8, 16)
	# rosy cheeks
	for s: float in [-1.0, 1.0]:
		var ta := CHEEK_T
		var aa := PI * 0.5 + s * CHEEK_A
		var fr := _frame_at(ta, aa)
		body.ellipsoid(body_point(ta, aa) + fr.z * 0.0005, fr, Vector3(0.024, 0.015, 0.005), CHEEK, 6, 16)
	# the eyes: big, glossy, two sparkles each (up and out, and a little one low and in)
	for s: float in [-1.0, 1.0]:
		var nm := "EyeL" if s < 0.0 else "EyeR"   # (a = PI/2 + EYE_A is toward -x: his right)
		var eb: Bag = bags[nm]
		var ta := EYE_T
		var aa := PI * 0.5 + s * EYE_A
		var fr := _frame_at(ta, aa)
		var rad := Vector3(0.034, 0.044, 0.013)
		var at := body_point(ta, aa) - fr.z * 0.002
		eb.ellipsoid(at, fr, rad, EYE, 10, 20)
		for sp in [[Vector2(0.4, 0.4), 0.0115], [Vector2(-0.3, -0.42), 0.0062]]:
			var d: Vector2 = sp[0]
			var depth := rad.z * sqrt(maxf(1.0 - d.x * d.x - d.y * d.y, 0.0))
			var p := at + fr.x * d.x * rad.x + fr.y * d.y * rad.y + fr.z * depth
			eb.ellipsoid(p, fr, Vector3(sp[1], sp[1] * 1.1, 0.003), SHINE, 6, 12)
		piv[nm] = at
		# ...and the happy closed eye he squeezes shut as he squeaks: an upturned arc, hidden till then
		var hn := "HappyL" if s < 0.0 else "HappyR"
		var hb: Bag = bags[hn]
		var arc := []
		for q in 11:
			var u := lerpf(-1.0, 1.0, q / 10.0)
			arc.append(Vector2(u, 0.45 - 0.75 * u * u))
		var on := func(uv: Vector2) -> Array:
			var lx := uv.x * rad.x * 0.95
			var ly := uv.y * rad.y * 0.6 - rad.y * 0.15
			var sp := body_point(ta - ly / 0.2, aa - lx / (R * sin(ta)))
			return [sp + fr.z * 0.0018, fr.z, fr.x]
		hb.ribbon(arc, on, 0.0068, EYE)
		piv[hn] = at
	# the beak: a short rounded point, a little hooked, the lower half hinged at its root
	var bf := _frame_at(BEAK_T, PI * 0.5)
	bf = bf.rotated(bf.x.normalized(), 0.22)   # (tipped down a touch)
	var broot := body_point(BEAK_T, PI * 0.5) - bf.z * 0.006
	_beak_half(bags["BeakUpper"], broot + bf.y * 0.004, bf, 0.046, Vector2(0.024, 0.013), true)
	_beak_half(bags["BeakLower"], broot - bf.y * 0.008, bf, 0.032, Vector2(0.018, 0.008), false)
	piv["BeakUpper"] = broot
	piv["BeakLower"] = broot - bf.y * 0.006
	_meshes["beak_axis"] = bf.x.normalized()
	# the flippers
	for s: float in [1.0, -1.0]:
		var nm := "FlipperL" if s > 0.0 else "FlipperR"
		piv[nm] = _flipper(bags[nm], s)
	# the feet: flat, orange, three round toes each, turned out a little
	var feet: Bag = bags["Feet"]
	for s: float in [-1.0, 1.0]:
		var fb := Basis(Vector3.UP, s * 0.28)
		feet.ellipsoid(Vector3(s * 0.07, 0.016, 0.095), fb, Vector3(0.05, 0.016, 0.08), FOOT, 8, 24,
				func(p: Vector3, r: Vector3) -> Vector3: return _toes(p, r))
		# (Dec 11: a short stout leg from the foot's heel up into her belly, its top ~6 cm inside her, so no gap
		# shows from any side, hopping or rocking: the feet rise only 0.6 of her hop)
		feet.ellipsoid(Vector3(s * 0.066, 0.064, 0.066), Basis(Vector3.RIGHT, -0.25), Vector3(0.031, 0.056, 0.03), FOOT.darkened(0.08), 8, 16)
	piv["Feet"] = Vector3.ZERO
	piv["Body"] = Vector3.ZERO
	for nm: String in bags:
		_meshes[nm] = (bags[nm] as Bag).mesh()
		_meshes["pivot:" + nm] = piv[nm]


# Toes: the front of a foot scalloped into three round toes.
static func _toes(p: Vector3, r: Vector3) -> Vector3:
	if p.z <= 0.0:
		return p
	var ang := atan2(p.x / r.x, p.z / r.z)
	var k := 1.0 + 0.16 * cos(ang * 4.5) * smoothstep(0.0, 0.9, p.z / r.z)
	return Vector3(p.x * k, p.y, p.z * k)


static func _beak_half(b: Bag, root: Vector3, fr: Basis, length: float, rad: Vector2, upper: bool) -> void:
	var lon := 18
	var lat := 10
	var pt := func(t: float, a: float) -> Vector3:
		var ct := cos(t)
		var along := ct * length if ct > 0.0 else ct * length * 0.35
		var taper := 1.0 - 0.55 * maxf(ct, 0.0)
		var x := cos(a) * sin(t) * rad.x * taper
		var y := sin(a) * sin(t) * rad.y * taper
		y += (-1.0 if upper else 0.6) * 0.3 * pow(maxf(along, 0.0) / length, 2.0) * length * (0.4 if upper else 0.2)   # (a little hook)
		return root + fr.x * x + fr.y * y + fr.z * along
	var col := func(t: float, _a: float) -> Color:
		return BEAK.lerp(BEAK_TIP, smoothstep(0.4, 0.95, cos(t)))
	var mid := root + fr.z * length * 0.3
	b.grid(lat, lon, pt, col, mid)


# A flipper hung from his shoulder down his side: a flat paddle lofted along the body (a little off it, flaring out
# towards the round tip), navy on the outside, cream underneath, three gold chevrons on the outside near the top.
# Returns the shoulder (what it flaps about).
static func _flipper(b: Bag, s: float) -> Vector3:
	var a := FLIP_A if s > 0.0 else PI - FLIP_A
	var rings := 16
	var sides := 16
	var spine := []
	var nrm := []
	var tan := []
	var wid := []
	var thick := []
	for i in rings + 1:
		var f := float(i) / rings
		var t := lerpf(SHOULDER_T, ELBOW_T, f)
		var n := body_normal(t, a)
		var off := lerpf(-0.004, 0.026, f * f)
		var p := body_point(t, a) + n * off
		spine.append(p)
		nrm.append(n)
		var w := 0.036 * (0.78 + 0.22 * f / 0.35) if f < 0.35 else 0.036 * sqrt(maxf(1.0 - pow((f - 0.35) / 0.65, 2.0), 0.0))
		wid.append(maxf(w, 0.0005))
		thick.append(maxf(0.012 * (1.0 - 0.45 * f) * (w / 0.036 if f > 0.35 else 1.0), 0.0004))
	for i in rings + 1:
		var d: Vector3 = (spine[mini(i + 1, rings)] - spine[maxi(i - 1, 0)]).normalized()
		var n: Vector3 = nrm[i]
		var tz := d.cross(n).normalized()
		var nn := tz.cross(d).normalized()
		if nn.dot(n) < 0.0:
			nn = -nn
		nrm[i] = nn
		tan.append(tz)
	var verts := []
	for i in rings + 1:
		for j in sides:
			var ph := TAU * j / sides
			var p: Vector3 = spine[i] + tan[i] * cos(ph) * wid[i] + nrm[i] * sin(ph) * thick[i]
			var gn: Vector3 = (tan[i] * cos(ph) / maxf(wid[i], 0.001) + nrm[i] * sin(ph) / maxf(thick[i], 0.0005)).normalized()
			var c := INK.lerp(UNDER, smoothstep(0.25, -0.35, sin(ph)))
			verts.append([p, gn, c])
	b.tube(verts, rings + 1, sides, spine[0], -(spine[1] - spine[0]).normalized())
	# the chevrons: three gold Vs, point up, on the outside
	for k in 3:
		var f0 := 0.1 + k * 0.085
		var pts := []
		for q in 9:
			var u := lerpf(-0.78, 0.78, q / 8.0)
			pts.append(Vector2(u, f0 + absf(u) * 0.075))
		var on := func(uv: Vector2) -> Array:
			var fi := uv.y * rings
			var i0 := clampi(int(floor(fi)), 0, rings - 1)
			var w := fi - i0
			var sp: Vector3 = (spine[i0] as Vector3).lerp(spine[i0 + 1], w)
			var tn: Vector3 = (tan[i0] as Vector3).lerp(tan[i0 + 1], w).normalized()
			var nn: Vector3 = (nrm[i0] as Vector3).lerp(nrm[i0 + 1], w).normalized()
			var wd := lerpf(wid[i0], wid[i0 + 1], w)
			var th := lerpf(thick[i0], thick[i0 + 1], w)
			var lift := sqrt(maxf(1.0 - uv.x * uv.x, 0.0))
			return [sp + tn * uv.x * wd + nn * (th * lift + 0.0012), (nn * lift + tn * uv.x * 0.6).normalized(), tn]
		b.ribbon(pts, on, 0.0085, GOLD)
	return spine[0]


# The patrol cap: a soft-cornered crown, a short dark peak at the front, a gold chevron on the front. Tilted.
# Returns where it sits (what it wobbles about).
static func _cap(b: Bag) -> Vector3:
	var tilt := Basis.from_euler(CAP_TILT)
	var xf := Transform3D(tilt, CAP_AT)
	var h := 0.064
	var crown := func(t: float, a: float) -> Vector3:
		var ct := cos(t)
		var c := signf(ct) * pow(absf(ct), 0.35)
		var sr := pow(sin(t), 0.35)
		var top := 1.0 - 0.06 * (1.0 - sr)   # (the top just domed)
		var p := Vector3(cos(a) * sr * 0.08, h * 0.5 + c * h * 0.5 * top, sin(a) * sr * 0.084)
		p.x *= 1.0 - 0.06 * (p.y / h)   # (a touch narrower at the top)
		p.z *= 1.0 - 0.06 * (p.y / h)
		return xf * p
	var ccol := func(t: float, _a: float) -> Color:
		return CAP.lerp(CAP_DARK, smoothstep(0.55, 0.95, -cos(t)) * 0.6)
	b.grid(10, 32, crown, ccol, xf * Vector3(0, h * 0.5, 0))
	# the peak (visor): a flattened half-disc out the front, angled down
	var vb := Basis(Vector3.RIGHT, 0.22)
	var vat := Vector3(0, 0.006, 0.07)
	var peak := func(p: Vector3, _r: Vector3) -> Vector3:
		var q := p
		if q.z < 0.0:
			q.z *= 0.2
		return q
	b.ellipsoid(xf * vat, tilt * vb, Vector3(0.076, 0.005, 0.058), CAP_DARK, 5, 24, peak)
	# the badge: one bold gold chevron on the front of the crown
	var pts := []
	for q in 9:
		var u := lerpf(-1.0, 1.0, q / 8.0)
		pts.append(Vector2(u * 0.018, 0.044 - absf(u) * 0.011))
	var on := func(uv: Vector2) -> Array:
		var ang := PI * 0.5 + uv.x / 0.084
		var lp := Vector3(cos(ang) * 0.08, uv.y, sin(ang) * 0.084)
		lp *= Vector3(1.0 - 0.06 * uv.y / h, 1.0, 1.0 - 0.06 * uv.y / h)
		lp += Vector3(cos(ang), 0, sin(ang)) * 0.0012
		var nn := tilt * Vector3(cos(ang), 0, sin(ang))
		return [xf * lp, nn, tilt * Vector3(-sin(ang), 0, cos(ang))]
	b.ribbon(pts, on, 0.0075, GOLD, true)
	return xf * Vector3.ZERO


# ---------------------------------------------------------------- the animation

const FLAP_HZ := 5.2
const FLAP := 0.62       # rad: how far out each flap goes
const BOUNCE := 0.024    # m: how high he pops up


# The squeaks of press n (every third press: two), as times after the press.
static func _pops(n: int) -> Array:
	return [0.14, 0.62] if n % 3 == 0 else [0.14]


static func length(n: int) -> float:
	return _pops(n)[-1] + 1.0


# [time, sound name, volume dB, where] for press n.
static func sounds(n: int) -> Array:
	var out := [[0.06, "sarge_flap", -15.0, Vector3(0, 0.3, 0)]]
	var p := _pops(n)
	for i in p.size():
		out.append([p[i] + 0.03, "sarge_squeak2" if i == 1 or n % 4 == 2 else "sarge_squeak", -7.0, Vector3(0, 0.38, 0.15)])
	return out


static func _bump(x: float, w: float) -> float:
	return sin(PI * x / w) if x > 0.0 and x < w else 0.0


# Pose every part (parts: name -> Node3D) for press n, t seconds in.
static func pose(parts: Dictionary, t: float, n: int) -> void:
	if _meshes.is_empty():   # (he came off the disk: finished_pieces.gd)
		_build_all()
	var total := length(n)
	var hop := 0.0
	var sq := 0.0
	var beak := 0.0
	var squint := 0.0
	var wob := 0.0
	for p: float in _pops(n):
		var x := t - p
		sq += -0.07 * _bump(x + 0.11, 0.11)   # (bobs down first)
		hop += BOUNCE * _bump(x, 0.3)
		sq += 0.05 * _bump(x, 0.26)           # (stretched up on the way)
		sq += -0.05 * _bump(x - 0.3, 0.13)    # (squashed as he lands)
		beak += _bump(x + 0.02, 0.3)
		squint += smoothstep(0.01, 0.05, x) * (1.0 - smoothstep(0.17, 0.23, x))
		if x > 0.3:
			wob += exp(-(x - 0.3) * 7.0) * sin((x - 0.3) * 30.0)
	var env := smoothstep(0.03, 0.12, t) * (1.0 - smoothstep(total - 0.45, total - 0.08, t))
	var flap := FLAP * env * (0.5 - 0.5 * cos(TAU * FLAP_HZ * maxf(t - 0.05, 0.0)))
	var rock := 0.045 * env * sin(TAU * 1.7 * t)
	# the body: squash about the ground, a little waddle, the hop
	var body := Transform3D(Basis(Vector3.BACK, rock) * Basis.from_scale(Vector3(1.0 - sq * 0.5, 1.0 + sq, 1.0 - sq * 0.5)), Vector3(0, hop, 0))
	var about := func(nm: String, b: Basis) -> Transform3D:
		var pv: Vector3 = (parts[nm] as Node3D).get_meta("pivot")
		return Transform3D(b, pv) * Transform3D(Basis(), -pv)
	for nm: String in parts:
		var nd := parts[nm] as Node3D
		match nm:
			"Feet": nd.transform = Transform3D(Basis(), Vector3(0, hop * 0.6, 0))
			"FlipperL": nd.transform = body * about.call(nm, Basis(Vector3.BACK, flap) * Basis(Vector3.RIGHT, -0.25 * flap))
			"FlipperR": nd.transform = body * about.call(nm, Basis(Vector3.BACK, -flap) * Basis(Vector3.RIGHT, -0.25 * flap))
			"BeakLower": nd.transform = body * about.call(nm, Basis(_meshes.get("beak_axis", Vector3.RIGHT), 0.5 * clampf(beak, 0.0, 1.0)))
			"BeakUpper": nd.transform = body * about.call(nm, Basis(_meshes.get("beak_axis", Vector3.RIGHT), -0.1 * clampf(beak, 0.0, 1.0)))
			"EyeL", "EyeR":   # (shut quickly, and the happy arcs take over)
				var k := 1.0 - 0.97 * clampf(squint, 0.0, 1.0)
				nd.transform = body * about.call(nm, Basis.from_scale(Vector3(1.0, k, 1.0)))
				nd.visible = squint < 0.75
			"HappyL", "HappyR":
				nd.transform = body
				nd.visible = squint >= 0.75
			"Cap": nd.transform = body * about.call(nm, Basis(Vector3.BACK, 0.07 * wob) * Basis(Vector3.RIGHT, -0.05 * wob))
			_: nd.transform = body


# ---------------------------------------------------------------- a mesh in the making

class Bag:
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()

	func _add(p: Vector3, n: Vector3, c: Color) -> int:
		v.append(p)
		nrm.append(n)
		col.append(c)
		return v.size() - 1

	# a triangle, wound so its front faces `out` (Godot's fronts wind clockwise seen from the front)
	func _tri(a: int, b: int, c: int, out: Vector3) -> void:
		if (v[b] - v[a]).cross(v[c] - v[a]).dot(out) > 0.0:
			idx.append_array([a, c, b])
		else:
			idx.append_array([a, b, c])

	# A closed surface over (t in 0..PI from one pole to the other, a round 0..TAU), its normals from the surface
	# itself, outward from `mid`.
	func grid(lat: int, lon: int, f: Callable, cf: Callable, mid: Vector3) -> void:
		var base := v.size()
		for i in lat + 1:
			var t := PI * i / lat
			for j in lon + 1:
				var a := TAU * j / lon
				var p: Vector3 = f.call(t, a)
				var tt := clampf(t, 0.004, PI - 0.004)
				var dt: Vector3 = f.call(tt + 0.002, a) - f.call(tt - 0.002, a)
				var da: Vector3 = f.call(tt, a + 0.002) - f.call(tt, a - 0.002)
				var n := dt.cross(da)
				if n.length_squared() < 1e-14:
					n = p - mid
				n = n.normalized()
				if n.dot(p - mid) < 0.0:
					n = -n
				_add(p, n, cf.call(t, a))
		for i in lat:
			for j in lon:
				var a := base + i * (lon + 1) + j
				var b := a + 1
				var c := a + lon + 1
				var d := c + 1
				var out := (nrm[a] + nrm[d]).normalized()
				if i != 0:
					_tri(a, c, b, out)
				if i != lat - 1:
					_tri(b, c, d, out)

	# An ellipsoid at `at`, turned by `bas`, half-sizes r; `warp(p, r)` may move each point (its own space).
	func ellipsoid(at: Vector3, bas: Basis, r: Vector3, c: Color, lat: int, lon: int, warp := Callable()) -> void:
		var f := func(t: float, a: float) -> Vector3:
			var p := Vector3(cos(a) * sin(t) * r.x, sin(a) * sin(t) * r.y, cos(t) * r.z)
			if warp.is_valid():
				p = warp.call(p, r)
			return at + bas * p
		grid(lat, lon, f, func(_t: float, _a: float) -> Color: return c, at)

	# A tube from rings of [point, normal, colour] (rings x sides), its first end closed with a fan.
	func tube(ring_verts: Array, rings: int, sides: int, end_at: Vector3, end_out: Vector3) -> void:
		var base := v.size()
		for e: Array in ring_verts:
			_add(e[0], e[1], e[2])
		for i in rings - 1:
			for j in sides:
				var a := base + i * sides + j
				var b := base + i * sides + (j + 1) % sides
				var c := a + sides
				var d := b + sides
				var out := (nrm[a] + nrm[d]).normalized()
				_tri(a, c, b, out)
				_tri(b, c, d, out)
		var ctr := _add(end_at, end_out, col[base])
		for j in sides:
			_tri(ctr, base + j, base + (j + 1) % sides, end_out)

	# A flat strip along pts (each mapped by on(uv) -> [point, normal, along-the-surface side]), w wide, raised a
	# hair on a thin rounded edge so it reads from the side too.
	func ribbon(pts: Array, on: Callable, w: float, c: Color, side_is_x := false) -> void:
		for i in pts.size() - 1:
			var p0: Vector2 = pts[i]
			var p1: Vector2 = pts[i + 1]
			var e0: Array = on.call(p0)
			var e1: Array = on.call(p1)
			var dir: Vector3 = (e1[0] - e0[0]).normalized()
			var n0: Vector3 = e0[1]
			var across := n0.cross(dir).normalized() * w * 0.5
			var a := _add(e0[0] - across, n0, c)
			var b := _add(e0[0] + across, n0, c)
			var cc := _add(e1[0] - across, e1[1], c)
			var d := _add(e1[0] + across, e1[1], c)
			_tri(a, b, cc, n0)
			_tri(b, d, cc, n0)
			# its little edges
			var dn := -n0 * 0.0012
			var a2 := _add(e0[0] - across + dn, -across.normalized(), c)
			var c2 := _add(e1[0] - across + dn, -across.normalized(), c)
			var a3 := _add(e0[0] - across, -across.normalized(), c)
			var c3 := _add(e1[0] - across, -across.normalized(), c)
			_tri(a3, c3, a2, -across)
			_tri(a2, c3, c2, -across)
			var b2 := _add(e0[0] + across + dn, across.normalized(), c)
			var d2 := _add(e1[0] + across + dn, across.normalized(), c)
			var b3 := _add(e0[0] + across, across.normalized(), c)
			var d3 := _add(e1[0] + across, across.normalized(), c)
			_tri(b3, d3, b2, across)
			_tri(b2, d3, d2, across)

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nrm
		arr[Mesh.ARRAY_COLOR] = col
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m
