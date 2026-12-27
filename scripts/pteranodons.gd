# Two pteranodons (Ted, Dec 3: "Jessique, smaller, fierce female... natural colors with blonde highlights" and
# "Father Sky, larger male, not so fierce", both able to roar, quietly, one scarier). Original designs. Each stands
# the way pterosaurs walked: on its hind feet and the knuckles of its folded wings, the long wing finger folded up
# and back along its side with the membrane furled in pleats, the neck raised in a gentle S, the long toothless beak
# level, the crest sweeping back. Jessique: warm brown over cream, blonde streaks through a short mane of fuzz on her
# nape and through her crest, a hard brow over narrowed amber eyes with slit pupils, head carried low and forward.
# Father Sky: half again her size, slate blue over pale grey, a tall crest fading from deep blue to sky to white,
# round calm eyes, head carried high.
# Everything is drawn as smooth swept sections (`_sweep`): an ellipse per spine point, dark on the back and pale on
# the belly. Parts the animator moves (prop_animator.gd "roar"): "Head*" (neck, head, crest and upper beak, pivoting
# at the neck's root), "Jaw*" (the lower beak, hinged at the back of the mouth), "WingL*" / "WingR*" (each folded
# wing, pivoting at the shoulder).
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")

const SIDES := 14   # round the body, neck and head
const LIMB := 9     # round arms, legs and the wing finger

static var _mats := {}


static func material(n: String) -> Material:
	if _mats.has(n):
		return _mats[n]
	var m: Material
	match n:
		"skin":
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(SKIN)
			var sm := ShaderMaterial.new()
			sm.shader = sh
			m = sm
		"mane":
			var sh2: Shader = load("res://scripts/shader_ahead.gd").of(MANE)
			var sm2 := ShaderMaterial.new()
			sm2.shader = sh2
			m = sm2
		"membrane":
			var w := StandardMaterial3D.new()
			w.vertex_color_use_as_albedo = true
			w.vertex_color_is_srgb = true
			w.roughness = 0.7
			w.cull_mode = BaseMaterial3D.CULL_DISABLED
			w.backlight_enabled = true
			w.backlight = Color(0.5, 0.24, 0.14)
			m = w
		"crest": m = CP._vmat("glossy", 0.38)
		"eye": m = CP._vmat("glossy", 0.04)
		_: m = CP._vmat("glossy", 0.34)   # beak, claws
	_mats[n] = m
	return m


# A whole-number hash and value noise (the sin hash breaks lattice noise up along cell edges).
const HASH := """
float h(vec3 p) {
	uvec3 q = uvec3(ivec3(p) + ivec3(4096)) * uvec3(1597334673u, 3812015801u, 2798796415u);
	uint n = (q.x ^ q.y ^ q.z) * 1597334673u;
	return float(n >> 8u) / 16777215.0;
}
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
"""

# Skin: fine pebbly scale and mottling over the vertex colour.
const SKIN := "shader_type spatial;\nrender_mode diffuse_burley;\nvarying vec3 lp;\n" + HASH + """
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 c = COLOR.rgb;
	float mot = vn(lp * 9.0) * 0.6 + vn(lp * 23.0) * 0.4;
	float sc = vn(lp * 150.0);
	c *= 0.86 + 0.24 * mot;
	c *= 0.9 + 0.14 * sc;
	ALBEDO = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = 0.7 - 0.15 * sc;
	SPECULAR = 0.3;
	vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX);
	float hgt = sc * 0.0012 + mot * 0.002;
	vec3 r1 = cross(dpy, NORMAL); vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(hgt) * r1 + dFdy(hgt) * r2));
}
"""

# The mane (pycnofibres: the fuzz pterosaurs had): fine strands along the length (UV.y), soft, matt, brighter edge-on.
const MANE := "shader_type spatial;\nrender_mode diffuse_burley;\n" + HASH + """
void fragment() {
	vec3 c = COLOR.rgb;
	float strand = vn(vec3(UV.x * 90.0, UV.y * 4.0, 0.0)) * 0.7 + vn(vec3(UV.x * 260.0, UV.y * 9.0, 3.0)) * 0.3;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	c *= 0.72 + 0.45 * strand;
	c += c * rim * 0.6;
	ALBEDO = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	float hgt = strand * 0.002;
	vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL); vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(hgt) * r1 + dFdy(hgt) * r2));
}
"""


static func palette(big: bool) -> Dictionary:
	if big:
		return {"back": Color(0.33, 0.41, 0.52), "belly": Color(0.8, 0.83, 0.86), "streak": Color(0.6, 0.7, 0.82),
				"membrane": Color(0.4, 0.48, 0.6), "edge": Color(0.26, 0.32, 0.42),
				"crest0": Color(0.14, 0.26, 0.58), "crest1": Color(0.46, 0.7, 0.94), "crest2": Color(0.97, 0.98, 1.0),
				"beak": Color(0.86, 0.82, 0.7), "tip": Color(0.4, 0.4, 0.4), "iris": Color(0.42, 0.62, 0.88),
				"claw": Color(0.2, 0.21, 0.24)}
	return {"back": Color(0.44, 0.28, 0.16), "belly": Color(0.9, 0.8, 0.62), "streak": Color(0.97, 0.84, 0.52),
			"membrane": Color(0.56, 0.36, 0.22), "edge": Color(0.32, 0.19, 0.1),
			"crest0": Color(0.3, 0.15, 0.08), "crest1": Color(0.6, 0.27, 0.12), "crest2": Color(0.86, 0.5, 0.2),
			"beak": Color(0.86, 0.74, 0.52), "tip": Color(0.24, 0.17, 0.12), "iris": Color(1.0, 0.6, 0.08),
			"claw": Color(0.18, 0.13, 0.1)}


# ---------------------------------------------------------------- the kit

# A smooth tube through `pts`, each point's section an ellipse of half-sizes `r[i]` (x across, y toward `ref`, the
# back), closed to a point at either end whose size is tiny. `colf(t along 0..1, up 0..1 (belly to back),
# side -1..1)` colours each vertex. UV.x = how far round, UV.y = how far along.
static func _sweep(st: SurfaceTool, pts: Array, r: Array, colf: Callable, ref := Vector3.UP, sides := SIDES) -> void:
	var n := pts.size()
	var rings := []
	var cols := []
	var along := [0.0]
	for i in range(1, n):
		along.append(along[i - 1] + (pts[i] - pts[i - 1]).length())
	var total: float = maxf(along[n - 1], 0.0001)
	for i in n:
		var t: Vector3
		if i == 0:
			t = pts[1] - pts[0]
		elif i == n - 1:
			t = pts[i] - pts[i - 1]
		else:
			t = pts[i + 1] - pts[i - 1]
		t = t.normalized()
		var up: Vector3 = ref - t * ref.dot(t)
		if up.length() < 0.01:
			up = Vector3.BACK - t * Vector3.BACK.dot(t)
		up = up.normalized()
		var x := up.cross(t).normalized()
		var rs: Vector2 = r[i]
		var ring := []
		var cr := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(pts[i] + x * cos(a) * rs.x + up * sin(a) * rs.y)
			cr.append(colf.call(along[i] / total, sin(a) * 0.5 + 0.5, cos(a)))
		rings.append(ring)
		cols.append(cr)
	P.grp(st)
	for i in n - 1:
		var mid: Vector3 = (pts[i] + pts[i + 1]) * 0.5
		for j in sides:
			var j2 := (j + 1) % sides
			var a: Vector3 = rings[i][j]
			var c: Vector3 = rings[i + 1][j2]
			var out := (a + c) * 0.5 - mid
			_tri_v(st, [i, j], [i + 1, j], [i + 1, j2], rings, cols, out, along, total, sides)
			_tri_v(st, [i, j], [i + 1, j2], [i, j2], rings, cols, out, along, total, sides)
	P.grp0(st)


static func _tri_v(st: SurfaceTool, a: Array, b: Array, c: Array, rings: Array, cols: Array, out: Vector3, along: Array, total: float, sides: int) -> void:
	var pa: Vector3 = rings[a[0]][a[1]]
	var pb: Vector3 = rings[b[0]][b[1]]
	var pc: Vector3 = rings[c[0]][c[1]]
	var order := [a, b, c]
	if (pb - pa).cross(pc - pa).dot(out) > 0.0:
		order = [a, c, b]
	for v: Array in order:
		st.set_uv(Vector2(float(v[1]) / sides, along[v[0]] / total))
		st.set_color(cols[v[0]][v[1]])
		st.add_vertex(rings[v[0]][v[1]])


# Catmull-Rom through the points (Vector3s or Vector2s), `per` steps a span.
static func _smooth(pts: Array, per := 3) -> Array:
	var out := []
	var n := pts.size()
	for i in n - 1:
		var p0 = pts[maxi(i - 1, 0)]
		var p1 = pts[i]
		var p2 = pts[i + 1]
		var p3 = pts[mini(i + 2, n - 1)]
		for s in per:
			var t := float(s) / per
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3))
	out.append(pts[n - 1])
	return out


# Points spaced evenly along a polyline, `n` of them.
static func _resample(pts: Array, n: int) -> Array:
	var d := [0.0]
	for i in range(1, pts.size()):
		d.append(d[i - 1] + (pts[i] - pts[i - 1]).length())
	var total: float = d[d.size() - 1]
	var out := []
	var j := 0
	for i in n:
		var want := total * i / (n - 1)
		while j < pts.size() - 2 and d[j + 1] < want:
			j += 1
		var seg: float = maxf(d[j + 1] - d[j], 0.00001)
		out.append((pts[j] as Vector3).lerp(pts[j + 1], clampf((want - d[j]) / seg, 0.0, 1.0)))
	return out


static func _ball(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, lat := 6) -> void:
	P.blob(st, c - Vector3(0, r.y, 0), r, col, 0.0, 0.0, Color(-1, 0, 0), lat)


static func _flat(col: Color) -> Callable:
	return func(_t: float, _u: float, _s: float) -> Color: return col


# Belly-to-back shading: pale below, dark above, a soft line between.
static func _counter(back: Color, belly: Color, line := 0.42) -> Callable:
	return func(_t: float, up: float, _s: float) -> Color: return belly.lerp(back, smoothstep(line - 0.18, line + 0.18, up))


# A claw: a curved cone from `at` toward `dir`, hooking down.
static func _claw(st: SurfaceTool, at: Vector3, dir: Vector3, len: float, r: float, col: Color) -> void:
	var d := dir.normalized()
	var pts := [at, at + d * len * 0.5 + Vector3(0, -len * 0.08, 0), at + d * len * 0.9 + Vector3(0, -len * 0.35, 0)]
	_sweep(st, pts, [Vector2(r, r), Vector2(r * 0.6, r * 0.7), Vector2(0.0008, 0.0008)], _flat(col), Vector3.UP, 6)


# Streaks along a part: the base colour with `streak` laid in bands round it (Jessique's blonde highlights).
static func _streaked(base: Color, dark: Color, streak: Color, amount: float) -> Callable:
	return func(tt: float, _u: float, sd: float) -> Color:
		var band := 0.5 + 0.5 * sin(sd * 9.0 + tt * 5.0)
		var c := base.lerp(streak, smoothstep(0.35, 0.85, band) * amount)
		return c.lerp(dark, smoothstep(0.85, 1.0, tt))


static func _crest_col(pal: Dictionary, big: bool) -> Callable:
	var c0: Color = pal["crest0"]
	var c1: Color = pal["crest1"]
	var c2: Color = pal["crest2"]
	var streak: Color = pal["streak"]
	return func(tt: float, up: float, _s: float) -> Color:
		var c := c0.lerp(c1, smoothstep(0.1, 0.55, tt)).lerp(c2, smoothstep(0.55, 0.95, tt))
		if not big:   # her blonde streaks run along it
			c = c.lerp(streak, smoothstep(0.6, 0.9, 0.5 + 0.5 * sin(up * 19.0 + tt * 3.0)) * 0.55 * smoothstep(0.15, 0.4, tt))
		return c


static func _beak_col(pal: Dictionary) -> Callable:
	var beak: Color = pal["beak"]
	var back: Color = pal["back"]
	var tip: Color = pal["tip"]
	return func(tt: float, up: float, _s: float) -> Color:
		var b := beak.lerp(back, (1.0 - smoothstep(0.0, 0.22, tt)) * 0.85)
		b = b.lerp(tip, smoothstep(0.78, 0.97, tt))
		return b.darkened(0.08 * (1.0 - up))


# ---------------------------------------------------------------- the creature

# Fills buckets in k (keepsake_props' scheme). big = Father Sky.
static func build(k: Dictionary, big: bool) -> void:
	var s := 1.4 if big else 1.0
	var pal := palette(big)
	var back: Color = pal["back"]
	var belly: Color = pal["belly"]
	var streak: Color = pal["streak"]
	# Pose: Jessique crouches, head low and thrust forward; Father Sky stands taller, head high.
	var lift := 0.06 if big else 0.0
	var reach := -0.02 if big else 0.05
	var neck0 := Vector3(0, 0.6, 0.17)
	var head0 := Vector3(0, 1.0 + lift, 0.36 + reach)   # the back of the skull
	var hinge := head0 + Vector3(0, -0.03, 0.07)
	var sc := Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(0, 0, -0.16 * s - (0.105 if big else 0.11)))   # (centred on its length)
	var neck_at := Transform3D(Basis(), sc * neck0)
	var hinge_at := Transform3D(Basis(), sc * hinge)
	# (each part drawn in the creature's own unscaled space, landed in its bucket's pivot space)
	var put := func(n: String, at: Transform3D, f: Callable) -> void:
		if not k.has(n):
			k[n] = P.begin()
			if at != Transform3D.IDENTITY:
				k["@" + n] = {"at": at}
		P.into(k[n], at.affine_inverse() * sc, f)
	var counter := _counter(back, belly)
	var mane_col := _streaked(back, back.darkened(0.15), streak, 0.55 if big else 0.85)
	var claw: Color = pal["claw"]

	# ---- the body: a small deep chest sloping up to the shoulders, a stub of a tail, hind legs
	put.call("Body:skin", Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		var spine := _smooth([Vector3(0, 0.36, -0.5), Vector3(0, 0.375, -0.42), Vector3(0, 0.4, -0.29), Vector3(0, 0.44, -0.16),
				Vector3(0, 0.49, -0.03), Vector3(0, 0.54, 0.07), Vector3(0, 0.59, 0.14), Vector3(0, 0.64, 0.2), Vector3(0, 0.67, 0.23)], 2)
		var rad := _smooth([Vector2(0.003, 0.003), Vector2(0.02, 0.022), Vector2(0.075, 0.08), Vector2(0.1, 0.11), Vector2(0.115, 0.13),
				Vector2(0.118, 0.13), Vector2(0.1, 0.105), Vector2(0.07, 0.07), Vector2(0.02, 0.02)], 2)
		_sweep(t, spine, rad, counter)
		for sx: float in [-1.0, 1.0]:
			var hip := Vector3(sx * 0.075, 0.39, -0.22)
			var knee := Vector3(sx * 0.15, 0.25, -0.11)
			var ankle := Vector3(sx * 0.14, 0.065, -0.21)
			# one sweep hip to ankle: a muscled thigh thinning to a slim shin
			_sweep(t, _smooth([hip + Vector3(0, 0.03, -0.02), (hip + knee) * 0.5 + Vector3(sx * 0.012, 0, 0), knee, (knee + ankle) * 0.5, ankle], 3),
					_smooth([Vector2(0.05, 0.062), Vector2(0.047, 0.05), Vector2(0.03, 0.032), Vector2(0.021, 0.023), Vector2(0.019, 0.019)], 3), counter, Vector3.BACK, LIMB)
			_ball(t, ankle, Vector3(0.022, 0.02, 0.024), back, 4)
			for toe in 4:   # a long narrow foot, four toes splayed forward
				var tip := _toe(ankle, sx, toe)
				_sweep(t, [ankle + Vector3(0, -0.02, 0), (ankle + tip) * 0.5 + Vector3(0, -0.012, 0), tip],
						[Vector2(0.014, 0.012), Vector2(0.01, 0.008), Vector2(0.007, 0.006)], _flat(back.darkened(0.1)), Vector3.UP, 6))
	put.call("Body:beak", Transform3D.IDENTITY, func(t: SurfaceTool) -> void:   # (the toe claws)
		for sx: float in [-1.0, 1.0]:
			var ankle := Vector3(sx * 0.14, 0.065, -0.21)
			for toe in 4:
				var a := (toe - 1.5) * 0.22
				_claw(t, _toe(ankle, sx, toe), Vector3(sin(a) * 0.3, 0, 1), 0.025, 0.006, claw))
	# ---- the wings, folded
	for sx: float in [-1.0, 1.0]:
		var side := "WingL" if sx < 0.0 else "WingR"
		var sh := Vector3(sx * 0.1, 0.58, 0.13)
		var at := Transform3D(Basis(), sc * sh)
		var elbow := Vector3(sx * 0.25, 0.47, 0.08)
		var wrist := Vector3(sx * 0.29, 0.25, 0.23)
		var knuckle := Vector3(sx * 0.3, 0.035, 0.31)
		var f1 := Vector3(sx * 0.315, 0.2, 0.2)
		var f2 := Vector3(sx * 0.3, 0.44, 0.0)
		var f3 := Vector3(sx * 0.26, 0.64, -0.22)
		var ftip := Vector3(sx * 0.21, 0.76 + (0.05 if big else 0.0), -0.42)
		put.call(side + ":skin", at, func(t: SurfaceTool) -> void:
			# one sweep shoulder to knuckle: a heavy upper arm, the long forearm, the long hand bone
			_sweep(t, _smooth([sh - Vector3(sx * 0.03, 0, 0), (sh + elbow) * 0.5 + Vector3(0, 0.012, 0), elbow, (elbow + wrist) * 0.5, wrist, (wrist + knuckle) * 0.5, knuckle], 3),
					_smooth([Vector2(0.052, 0.058), Vector2(0.046, 0.044), Vector2(0.034, 0.032), Vector2(0.025, 0.024), Vector2(0.025, 0.024),
					Vector2(0.018, 0.018), Vector2(0.02, 0.02)], 3), counter, Vector3.BACK, LIMB)
			_ball(t, knuckle + Vector3(0, 0.004, 0), Vector3(0.03, 0.026, 0.032), back.darkened(0.08), 5)
			var fp := _smooth([knuckle, f1, f2, f3, ftip], 3)
			var fr := []
			for i in fp.size():
				var w := lerpf(0.02, 0.004, float(i) / (fp.size() - 1))
				fr.append(Vector2(w, w))
			_sweep(t, fp, fr, _flat(back.darkened(0.05)), Vector3(sx, 0, 0), 7)
			for c in 3:   # the three little fingers at the knuckle, pointing forward
				var b := _finger(knuckle, sx, c, 0)
				var e := _finger(knuckle, sx, c, 1)
				_sweep(t, [b, (b + e) * 0.5 + Vector3(0, 0.008, 0), e], [Vector2(0.009, 0.009), Vector2(0.007, 0.007), Vector2(0.005, 0.005)],
						_flat(back.darkened(0.12)), Vector3.UP, 6))
		put.call(side + ":beak", at, func(t: SurfaceTool) -> void:   # (finger claws)
			for c in 3:
				_claw(t, _finger(knuckle, sx, c, 1), Vector3(sin((c - 1) * 0.32) * 0.4, 0.1, 1), 0.03, 0.006, claw))
		# the membrane, furled: strips from the wing finger to the trailing edge along the arm, flank and thigh,
		# pleated lengthwise
		put.call(side + ":membrane", at, func(t: SurfaceTool) -> void:
			var a_line := _resample(_smooth([knuckle + Vector3(0, 0.03, -0.01), f1, f2, f3, ftip], 3), 14)
			var b_line := _resample(_smooth([wrist + Vector3(0, -0.02, -0.03), elbow + Vector3(sx * -0.02, -0.04, -0.03),
					Vector3(sx * 0.16, 0.48, -0.08), Vector3(sx * 0.145, 0.46, -0.24), ftip + Vector3(sx * -0.015, -0.03, 0.03)], 3), 14)
			var folds := [0.0, 0.026, -0.006, 0.02, 0.0]
			var rows := []
			for r in folds.size():
				var f := float(r) / (folds.size() - 1)
				var row := []
				for i in 14:
					var taper := sin(PI * float(i) / 13.0)
					row.append((a_line[i] as Vector3).lerp(b_line[i], f) + Vector3(sx * float(folds[r]) * taper, 0, 0))
				rows.append(row)
			var mem: Color = pal["membrane"]
			var edge: Color = pal["edge"]
			P.grp(t)
			for r in folds.size() - 1:
				var ca := mem.darkened(0.12 if r % 2 else 0.0).lerp(edge, 0.6 if r == folds.size() - 2 else 0.0)
				for i in 13:
					CP._quad(t, rows[r][i], rows[r][i + 1], rows[r + 1][i + 1], rows[r + 1][i], ca, Vector3(sx, 0, 0))
			P.grp0(t))

	# ---- the neck, rising in a gentle S from the shoulders; the mane runs up the back of it
	var neck_pts := _smooth([neck0, Vector3(0, 0.72, 0.25 + reach * 0.3), Vector3(0, 0.84 + lift * 0.5, 0.29 + reach * 0.6),
			Vector3(0, 0.94 + lift, 0.32 + reach), head0 + Vector3(0, 0.02, 0.03)], 3)
	var neck_r := _smooth([Vector2(0.07, 0.075), Vector2(0.058, 0.062), Vector2(0.05, 0.054), Vector2(0.047, 0.05), Vector2(0.046, 0.05)], 3)
	put.call("Head:skin", neck_at, func(t: SurfaceTool) -> void:
		_sweep(t, neck_pts, neck_r, _counter(back, belly, 0.5), Vector3.BACK)
		# the skull behind the beak
		_sweep(t, _smooth([head0 + Vector3(0, 0.03, -0.03), head0 + Vector3(0, 0.035, 0.01), head0 + Vector3(0, 0.035, 0.06), head0 + Vector3(0, 0.03, 0.12)], 2),
				[Vector2(0.004, 0.004), Vector2(0.032, 0.03), Vector2(0.045, 0.042), Vector2(0.05, 0.046), Vector2(0.05, 0.044), Vector2(0.046, 0.04), Vector2(0.04, 0.034)],
				counter)
		for sx: float in [-1.0, 1.0]:
			# brow ridges: Jessique's hard and slanting down to the front, Father Sky's soft and level
			var tilt := (-0.5 if not big else 0.08) * sx
			var bxf := Transform3D(Basis(Vector3.BACK, tilt) * Basis(Vector3.UP, sx * 0.25), head0 + Vector3(sx * 0.04, 0.066 + (0.0 if not big else 0.008), 0.08))
			P.into(t, bxf, func(u: SurfaceTool) -> void:
				_ball(u, Vector3.ZERO, Vector3(0.022, 0.011 if not big else 0.007, 0.03), back.darkened(0.12), 5))
			# eyelids: a ring of skin round each eye, heavier on top for Jessique
			P.into(t, Transform3D(Basis(Vector3.UP, sx * 1.3), _eye_at(head0, sx)), func(u: SurfaceTool) -> void:
				_ball(u, Vector3(0, 0.009 if not big else 0.013, 0.002), Vector3(0.02, 0.008 if not big else 0.005, 0.013), back.darkened(0.06), 5)
				_ball(u, Vector3(0, -0.011 if not big else -0.014, 0.001), Vector3(0.018, 0.005, 0.012), back, 4)))
	put.call("Head:mane", neck_at, func(t: SurfaceTool) -> void:
		var pts := []
		var rr := []
		for i in neck_pts.size():
			var f := float(i) / (neck_pts.size() - 1)
			var tg: Vector3 = (neck_pts[mini(i + 1, neck_pts.size() - 1)] - neck_pts[maxi(i - 1, 0)]).normalized()
			var dorsal := (Vector3.BACK - tg * Vector3.BACK.dot(tg)).normalized()
			var nr: Vector2 = neck_r[i]
			pts.append((neck_pts[i] as Vector3) + dorsal * nr.y * 0.78)
			var w := 0.042 * sin(PI * clampf(0.35 + f * 0.7, 0.0, 1.0)) + 0.003
			rr.append(Vector2(w, w * 0.55))
		_sweep(t, pts, rr, mane_col, Vector3.BACK, 10))
	# the eyes: Jessique's amber, narrowed, slit pupils; Father Sky's round, blue, calm
	put.call("Head:eye", neck_at, func(t: SurfaceTool) -> void:
		for sx: float in [-1.0, 1.0]:
			P.into(t, Transform3D(Basis(Vector3.UP, sx * 1.3), _eye_at(head0, sx)), func(u: SurfaceTool) -> void:
				_ball(u, Vector3.ZERO, Vector3(0.016, 0.012 if not big else 0.016, 0.012), pal["iris"], 5)
				_ball(u, Vector3(0, 0, 0.0085), Vector3(0.0028 if not big else 0.007, 0.01 if not big else 0.007, 0.005), Color(0.03, 0.02, 0.02), 4)
				_ball(u, Vector3(0.005, 0.004, 0.0105), Vector3(0.0025, 0.0025, 0.0015), Color(1, 1, 1), 3)))
	# the crest: a blade sweeping back off the skull, deep at its root, coloured root to tip
	var cl := 1.15 if big else 1.0
	var ch := 1.12 if big else 0.9
	put.call("Head:crest", neck_at, func(t: SurfaceTool) -> void:
		var spine := _smooth([head0 + Vector3(0, 0.06, 0.1), head0 + Vector3(0, 0.075, 0.02), head0 + Vector3(0, 0.1 * ch, -0.08 * cl),
				head0 + Vector3(0, 0.13 * ch, -0.19 * cl), head0 + Vector3(0, 0.155 * ch, -0.3 * cl), head0 + Vector3(0, 0.165 * ch, -0.37 * cl)], 3)
		var rad := _smooth([Vector2(0.03, 0.03), Vector2(0.016, 0.05 * ch), Vector2(0.012, 0.05 * ch), Vector2(0.009, 0.042 * ch),
				Vector2(0.006, 0.028 * ch), Vector2(0.001, 0.004)], 3)
		_sweep(t, spine, rad, _crest_col(pal, big), Vector3.UP, 10))
	# the beak: the upper half rides with the head; the lower is the jaw, hinged at the back of the mouth
	var beak_col := _beak_col(pal)
	put.call("Head:beak", neck_at, func(t: SurfaceTool) -> void:
		var pts := []
		var rr := []
		for p: Array in [[0.0, 0.05, 0.05], [0.12, 0.046, 0.044], [0.3, 0.036, 0.034], [0.5, 0.027, 0.025], [0.7, 0.018, 0.017], [0.88, 0.009, 0.009], [1.0, 0.0015, 0.002]]:
			pts.append(_mouth(hinge, p[0]) + Vector3(0, float(p[2]) * 0.62, 0))
			rr.append(Vector2(p[1], p[2]))
		_sweep(t, _smooth(pts, 2), _smooth(rr, 2), beak_col))
	put.call("Jaw:beak", hinge_at, func(t: SurfaceTool) -> void:
		var pts := []
		var rr := []
		for p: Array in [[-0.02, 0.012, 0.012], [0.04, 0.04, 0.026], [0.25, 0.032, 0.021], [0.5, 0.023, 0.016], [0.72, 0.014, 0.011], [0.88, 0.007, 0.006], [0.95, 0.0015, 0.0015]]:
			pts.append(_mouth(hinge, p[0]) - Vector3(0, float(p[2]) * 0.6, 0))
			rr.append(Vector2(float(p[1]) * 0.92, p[2]))
		_sweep(t, _smooth(pts, 2), _smooth(rr, 2), beak_col))


# The mouth line: 0 at the hinge, 1 at the beak's tip.
static func _mouth(hinge: Vector3, f: float) -> Vector3:
	return hinge + Vector3(0, -0.07 * f - 0.012 * f * f, 0.56 * f)


static func _eye_at(head0: Vector3, sx: float) -> Vector3:
	return head0 + Vector3(sx * 0.043, 0.047, 0.09)


static func _toe(ankle: Vector3, sx: float, toe: int) -> Vector3:
	var a := (toe - 1.5) * 0.22
	return ankle + Vector3(sx * 0.01 + sin(a) * 0.05, -0.05, 0.1 + cos(a) * 0.01 - absf(toe - 1.5) * 0.015)


# The little fingers at the knuckle: end 0 where it leaves the hand, 1 its tip.
static func _finger(knuckle: Vector3, sx: float, c: int, end: int) -> Vector3:
	var a := (c - 1) * 0.32
	var b := knuckle + Vector3(sx * 0.012, 0.025, 0.02)
	return b if end == 0 else b + Vector3(sx * 0.01 + sin(a) * 0.035, -0.02, 0.06)
