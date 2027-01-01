# The big floppy pickle, made anew from a picture of real dill pickles (Dec 27; the fourth try, so nothing of the older ones is kept).
# A fat dill lying on its side, in a gentle curve and a little settled where it lies: the same thickness nearly all the way and round, blunt
# ends (a superellipse, not a point), the stem's scar at one end and the blossom's at the other. Warts of all sizes, each with a low collar
# round it, are shaped into the mesh; the skin between them, wrinkled lengthwise and finely pebbled, is the shader's. Olive to yellow-green,
# and damp, not varnished: a thin film in patches, broken up by the skin's own grain (Dec 30). classic_props.gd "pickle" asks here. Its box (0.54 x 0.42 x 1.5; 0.5 wide till Dec 30), its slime trail and
# how it slides are where they were (prop_library.gd CLASSIC, slime_trail.gd).
extends RefCounted

const FS = preload("res://scripts/fine_shaders.gd")

const HALF := 0.725        # from its middle to the tip of an end (m)
const WIDE := 0.212        # half its width and half its height
const TALL := 0.198
const CAP := 0.185         # how much of its length an end takes to close
const BLUNT := 2.5         # 2: a ball's end; more: flatter across, rounder at the shoulder
const BEND := 0.160        # how far its middle stands to the side of its ends
const RINGS := 50          # (38 along the body, 6 to an end)
const AROUND := 32
const WARTS := [[42, 0.029, 0.040, 12, 5], [72, 0.019, 0.028, 12, 3], [58, 0.012, 0.018, 10, 2]]   # how many, their radius from and to (m), sides, rings

static var _mesh: ArrayMesh
static var _mat: ShaderMaterial


static func make(root: Node3D) -> void:
	if _mesh == null:
		_mesh = _build()
	var mi := MeshInstance3D.new()
	mi.name = "Pickle"
	mi.mesh = _mesh
	mi.material_override = material()
	mi.set_meta("clean", true)   # (no grime blotches: its skin has its own)
	root.add_child(mi)


static func materials() -> Array:
	return [material()]


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		var code: String = SKIN.replace("NOISE", FS.NOISE)
		for n: String in INKS:
			code = code.replace("ink(%s)" % n, "ink(vec3(%.3f, %.3f, %.3f))" % [INKS[n].r, INKS[n].g, INKS[n].b])
		sh.code = code
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat


# ---------------------------------------------------------------- its shape

# The line through its middle: bent to one side, its ends hanging down a little.
static func _middle(z: float) -> Vector3:
	var v := z / HALF
	return Vector3(BEND * (1.0 - v * v) - 0.123 + 0.004 * sin(v * 2.6 + 0.7), TALL + 0.006 - 0.012 * v * v, z)


# Which way is across it there (it is cut square to that line, so a bent one is as thick as a straight one).
static func _across(z: float) -> Vector3:
	var on := Vector3(-2.0 * BEND * z / (HALF * HALF), 0.0, 1.0).normalized()
	return Vector3(on.z, 0.0, -on.x)


# How thick it is there, 0 (the tip) to about 1. The stem's end (z > 0) is a shade slimmer.
static func _thick(z: float) -> float:
	var in_: float = clampf((HALF - absf(z)) / CAP, 0.0, 1.0)
	var end := pow(maxf(1.0 - pow(1.0 - in_, BLUNT), 0.0), 1.0 / BLUNT)
	var v := z / HALF
	return end * (0.985 + 0.03 * sin(z * 5.3 + 1.1) + 0.012 * sin(z * 13.0) - 0.05 * v - 0.03 * v * v)


# A point of the skin: z along it, a round it (0 to its side, a quarter turn on top).
static func _skin(z: float, a: float) -> Vector3:
	var t := _thick(z)
	var body := smoothstep(0.0, 0.7, t)
	# three-sided, as every cucumber is a little, with shallow furrows down its length that wander
	var r := 1.0 + body * (0.017 * cos(3.0 * a + 0.8 + z * 0.9) + 0.007 * sin(8.0 * a + 1.7 * sin(z * 3.1)) + 0.006 * sin(5.0 * a - z * 4.0 + 2.0))
	r -= body * 0.05 * _bump(z - 0.21, wrapf(a - 2.35, -PI, PI) * 0.2, 0.13, 0.055)    # (two places where it has gone a little slack)
	r -= body * 0.04 * _bump(z + 0.33, wrapf(a - 0.75, -PI, PI) * 0.2, 0.16, 0.05)
	var up := sin(a)
	var y := up * TALL * t * r
	y = maxf(y, -TALL * 0.965 * t) if up < 0.0 else y      # (settled where it lies)
	return _middle(z) + _across(z) * (cos(a) * WIDE * t * r) + Vector3(0.0, y, 0.0)


static func _bump(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x * x) / (sx * sx) - (y * y) / (sy * sy))


static func _normal(z: float, a: float) -> Vector3:
	if absf(z) > HALF - 0.0004:
		return _across(z).cross(Vector3.UP) * signf(z)
	var e := minf(0.004, (HALF - absf(z)) * 0.4)
	var dz := _skin(z + e, a) - _skin(z - e, a)
	var da := _skin(z, a + 0.02) - _skin(z, a - 0.02)
	return da.cross(dz).normalized() * (1.0 if da.cross(dz).dot(_skin(z, a) - _middle(z)) > 0.0 else -1.0)


# Where the rings stand: close together where an end turns over, even steps down the body.
static func _rows() -> Array:
	var out := []
	for i in 6:   # (by the angle round the shoulder, so its facets stay even)
		out.append(-HALF + CAP * (1.0 - pow(cos(PI * 0.5 * i / 6.0), 2.0 / BLUNT)))
	var body := RINGS - 12
	for i in body + 1:
		out.append(lerpf(-HALF + CAP, HALF - CAP, float(i) / body))
	for i in 6:
		out.append(-out[5 - i])
	return out


static func _build() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := _rows()
	var n := 0
	for z: float in rows:
		for j in AROUND + 1:
			var a := TAU * (j % AROUND) / AROUND
			_corner(st, _skin(z, a), _normal(z, a), z, a, float(j) / AROUND, 0.0)
		n += 1
	for i in n - 1:
		for j in AROUND:
			var p := i * (AROUND + 1) + j
			var q := p + AROUND + 1
			if i > 0:
				for k: int in [p, q + 1, p + 1]:
					st.add_index(k)
			if i < n - 2:
				for k: int in [p, q, q + 1]:
					st.add_index(k)
	var at := n * (AROUND + 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var spots := []
	for kind: Array in WARTS:   # (the big ones first; loose rows down its length, as they grow; none on another)
		var got := 0
		var tries := 0
		while got < int(kind[0]) and tries < 3000:
			tries += 1
			var row := rng.randi() % 11
			var a := TAU * (row + rng.randf_range(-0.42, 0.42)) / 11.0
			var z := rng.randf_range(-0.63, 0.64)
			var size := rng.randf_range(kind[1], kind[2])
			var here := _skin(z, a)
			if spots.any(func(s: Array) -> bool: return (s[0] as Vector3).distance_to(here) < (float(s[1]) + size) * 1.02):
				continue
			spots.append([here, size])
			got += 1
			var high := rng.randf_range(0.34, 0.50) * size
			at = _wart(st, at, z, a, size, minf(high, 0.006) if sin(a) < -0.6 else high, rng.randf_range(0.95, 1.22), int(kind[3]), int(kind[4]), rng.randf() * TAU)
	return st.commit()


# How high a wart stands at q of its radius (0 its middle, 1 its rim): a round knob, and a low collar that runs out into the skin.
static func _knob(q: float) -> float:
	var k := maxf(1.0 - q * q / 0.56, 0.0)
	var c := maxf(1.0 - q * q, 0.0)
	return 0.76 * k * sqrt(k) + 0.24 * c * c


# One wart, drawn as a patch over the skin (its rim just under it).
static func _wart(st: SurfaceTool, at: int, z: float, a: float, size: float, high: float, long: float, sides: int, rings: int, turn: float) -> int:
	var r0: float = maxf((_skin(z, a) - _middle(z)).length(), 0.02)
	var here := func(x: float, y: float) -> Array:   # (x along, y round, meters from its middle)
		var zz := z + x
		var aa := a + y / r0
		var d := Vector2(x / long, y) / size
		var q := d.length()
		var way := d.angle() + turn
		var lumpy := 1.0 + (0.13 * sin(2.0 * way) + 0.09 * sin(3.0 * way + turn * 5.0)) * smoothstep(0.0, 0.3, q) * (1.0 - smoothstep(0.75, 1.0, q))   # (no two alike, none quite round)
		var p: Vector3 = _skin(zz, aa) + _normal(zz, aa) * high * _knob(minf(q * lumpy, 1.0)) * (1.0 + 0.22 * d.dot(Vector2.from_angle(turn * 3.0)))
		p.y = maxf(p.y, 0.001)   # (it lies on some of them)
		return [p, zz, aa]
	for i in rings + 1:
		for j in sides:
			var q := float(i) / rings
			var d := Vector2.RIGHT.rotated(TAU * j / sides + i * 0.3) * q * size
			d.x *= long
			var c: Array = here.call(d.x, d.y)
			var e := size * 0.05
			var dx: Vector3 = here.call(d.x + e, d.y)[0] - here.call(d.x - e, d.y)[0]
			var dy: Vector3 = here.call(d.x, d.y + e)[0] - here.call(d.x, d.y - e)[0]
			var nn := dy.cross(dx).normalized()
			var flat := _normal(c[1], c[2])
			nn = nn if nn.dot(flat) > 0.0 else -nn
			nn = nn if nn.length() > 0.5 else flat
			_corner(st, (c[0] as Vector3) - (flat * 0.0007 if i == rings else Vector3.ZERO), nn, c[1], c[2], float(c[2]) / TAU, 1.0 - q)
			if i == 0:
				break
	for i in rings:
		for j in sides:
			var j1 := (j + 1) % sides
			var b0 := at + 1 + (i - 1) * sides
			var b1 := at + 1 + i * sides
			if i == 0:
				_face(st, at, b1 + j, b1 + j1)
			else:
				_face(st, b0 + j, b1 + j, b1 + j1)
				_face(st, b0 + j, b1 + j1, b0 + j1)
	return at + 1 + rings * sides


static func _face(st: SurfaceTool, a: int, b: int, c: int) -> void:
	for k: int in [a, b, c]:
		st.add_index(k)


# COLOR.r how far in from a wart's rim (1 its top); UV round it (0 to 1) and along it (m); UV2 from the line through its middle, across
# and up (m); the tips' share in COLOR.g.
static func _corner(st: SurfaceTool, p: Vector3, n: Vector3, z: float, _a: float, u: float, wart: float) -> void:
	st.set_color(Color(wart, clampf((absf(z) - (HALF - CAP * 0.9)) / (CAP * 0.9), 0.0, 1.0), 1.0 if z > 0.0 else 0.0))
	st.set_uv(Vector2(u, z))
	st.set_uv2(Vector2((p - _middle(z)).dot(_across(z)), p.y - _middle(z).y))
	st.set_normal(n)
	st.add_vertex(p)


# ---------------------------------------------------------------- its skin

# (as seen on screen: halfway between the green it had and the picture's gold)
const INKS := {"OLIVE": Color(0.325, 0.440, 0.125), "GOLD": Color(0.560, 0.575, 0.150), "DEEP": Color(0.205, 0.285, 0.075), "PALE": Color(0.680, 0.685, 0.310),
		"SPECK": Color(0.790, 0.775, 0.390), "WART": Color(0.545, 0.585, 0.215), "TIPS": Color(0.590, 0.605, 0.225)}

const SKIN := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
vec3 bump(vec3 nn, vec3 v, float h) {
	vec3 dx = dFdx(v); vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, nn); vec3 r2 = cross(nn, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * nn - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
vec3 ink(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }   // (written as seen on screen)
// the normal nn tilted by the slope g of a height drawn over q (meters round and along)
vec3 tip(vec3 nn, vec3 p, vec2 q, vec2 g) {
	vec3 px = dFdx(p); vec3 py = dFdy(p);
	vec2 qx = dFdx(q); vec2 qy = dFdy(q);
	float d = qx.x * qy.y - qx.y * qy.x;
	if (abs(d) < 1e-14) { return nn; }
	vec3 t = (px * qy.y - py * qx.y) / d;
	vec3 b = (py * qx.x - px * qy.x) / d;
	vec3 r1 = cross(b, nn); vec3 r2 = cross(nn, t);
	float k = dot(t, r1);
	if (abs(k) < 1e-10) { return nn; }
	vec3 lean = (g.x * r1 + g.y * r2) / k;
	float l = length(lean);
	return l < 1e4 ? normalize(nn - lean * min(1.0, 2.0 / max(l, 1e-6))) : nn;
}
// the skin's folds: long soft furrows that run down its length, fork and die out, in some places and not in others (0 to 1, 1 the bottom)
float folds(float a, float z, float fine) {
	vec2 rd = vec2(cos(a), sin(a));
	float wob = n3(vec3(rd * 1.6, z * 3.4)) * 1.5;
	float where = smoothstep(0.32, 0.62, n3(vec3(rd * 2.1 + 9.0, z * 2.0)));
	float f1 = 1.0 - abs(n3(vec3(rd * 6.0 + wob, z * 2.3)) * 2.0 - 1.0);
	float f2 = 1.0 - abs(n3(vec3(rd * 15.0 + wob * 1.6, z * 5.0 + 4.0)) * 2.0 - 1.0);
	f1 = smoothstep(0.62, 1.0, f1); f2 = smoothstep(0.60, 1.0, f2);
	return f1 * f1 * (0.18 + 0.82 * where) + f2 * f2 * 0.34 * fine * (1.0 - 0.7 * where);
}
// tiny things strewn through a block of cells: how much of one is here
float strewn(vec3 p, float big, float share) {
	vec3 i = floor(p); vec3 f = fract(p) - 0.5;
	vec3 at = (vec3(h3(i + 0.5), h3(i + 17.3), h3(i + 41.9)) - 0.5) * 0.5;
	float has = step(h3(i + 71.7), share);
	float r = big * (0.55 + 0.45 * h3(i + 5.1));
	return has * (1.0 - smoothstep(r * 0.55, r, length(f - at)));
}
void fragment() {
	float w = max(length(dFdx(lp)), length(dFdy(lp)));
	float ang = UV.x * 6.28318;
	vec2 rd = vec2(cos(ang), sin(ang));
	float z = UV.y;
	float wart = COLOR.r;
	float end = COLOR.g;

	// broad color: olive, ripening to yellow-green in long soft patches, greener toward the stem
	float broad = fb(vec3(lp.xy * 7.5, z * 1.7) + 3.0);
	float ripe = smoothstep(0.38, 0.72, broad + 0.05 * rd.y - 0.02);
	vec3 olive = ink(OLIVE);
	vec3 gold = ink(GOLD);
	vec3 deep = ink(DEEP);
	vec3 col = mix(olive, gold, ripe);
	// pale stripes from the blossom's end, fading out halfway
	float st = n3(vec3(rd * 4.2, z * 0.5 + 8.0));
	float stripe = smoothstep(0.52, 0.80, st) * smoothstep(0.35, -0.6, z);
	col = mix(col, ink(PALE), stripe * 0.36 * (1.0 - 0.75 * end));

	// wrinkles (their slope is worked out, not taken from the neighboring pixels: those come in squares)
	float calm = (1.0 - smoothstep(0.25, 0.85, end)) * (1.0 - 0.8 * wart);
	float k2 = seen(90.0, w);
	float e = 0.0016;
	float c0 = folds(ang, z, k2);
	float ca = folds(ang + e / 0.2, z, k2);
	float cz = folds(ang, z + e * 3.0, k2);
	float crease = c0 * calm;
	vec2 g = -vec2((ca - c0) / e, (cz - c0) / (e * 3.0)) * 0.0021 * calm * seen(50.0, w);
	col = mix(col, deep, crease * 0.28);

	// the grain of the skin: pebbles you feel more than see, and crowds of tiny pale specks in bands
	float near = seen(230.0, w);
	float peb = n3(lp * 230.0);
	float peb2 = n3(lp * 95.0 + 7.0);
	float crowd = smoothstep(0.42, 0.70, n3(vec3(rd * 2.4 + 5.0, z * 1.1)) + 0.16 * (n3(lp * 21.0) - 0.5));
	float specks = max(max(strewn(lp * 70.0, 0.27, 0.6), strewn(lp * 88.0 + 1.9, 0.27, 0.7)), strewn(lp * 130.0 + 3.3, 0.28, 0.75) * 0.85);
	specks = mix(0.09, specks, seen(110.0, w)) * crowd * (1.0 - 0.6 * crease);
	col = mix(col, ink(SPECK), specks * 0.58);
	col *= 0.93 + 0.09 * mix(0.5, peb2, seen(95.0, w)) + 0.05 * mix(0.5, peb, near);

	// warts: a shade paler on top, a soft darker ring where the knob rises, a paler one round that on its collar
	float ring = smoothstep(0.16, 0.32, wart) * (1.0 - smoothstep(0.32, 0.62, wart));
	float collar = smoothstep(0.06, 0.18, wart) * (1.0 - smoothstep(0.18, 0.30, wart));
	col = mix(col, ink(PALE), collar * 0.07);
	col = mix(col, deep, ring * 0.24);
	col = mix(col, ink(WART), smoothstep(0.50, 0.95, wart) * 0.38);

	// the ends: paler, with the stem's round corky scar at one and the blossom's small brown one at the other
	col = mix(col, ink(TIPS), end * end * 0.30);
	float stem = COLOR.b;
	vec2 out_ = UV2;
	float rr = length(out_) * (1.0 + 0.22 * (n3(vec3(normalize(out_ + 1e-5) * 2.2, 2.0)) - 0.5));
	float size = stem > 0.5 ? 0.031 : 0.016;
	float scar = (1.0 - smoothstep(size * 0.80, size, rr)) * smoothstep(0.55, 0.75, end);
	float lip = exp(-pow(abs((rr - size * 1.2) / (size * 0.30)), 2.0)) * smoothstep(0.55, 0.75, end);
	vec3 cork = mix(ink(vec3(0.560, 0.500, 0.300)), ink(vec3(0.360, 0.300, 0.160)), n3(lp * 130.0));
	col = mix(col, cork, scar * (stem > 0.5 ? 0.92 : 0.8));
	col = mix(col, deep, lip * 0.22);

	vec3 nn = normalize(NORMAL);
	float edge = pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 3.0);
	nn = tip(nn, VERTEX, vec2(ang * 0.2, z), g);
	nn = bump(nn, VERTEX, peb * 0.00030 * near + peb2 * 0.0007 * seen(95.0, w) + specks * 0.0002 - scar * 0.003 + lip * 0.0016);
	NORMAL = nn;
	ALBEDO = col;
	// damp: a thin film that lies in patches and on the warts, and has dried between them. Far off, where the grain can't be drawn, the
	// grain's scatter goes into the roughness instead, or it would look varnished from there
	float film = smoothstep(0.30, 0.66, n3(vec3(lp.xy * 9.0, z * 5.0) + 21.0) + 0.22 * (n3(lp * 34.0) - 0.5));
	film = max(film, 0.8 * smoothstep(0.35, 0.8, wart)) * (1.0 - scar);
	float grainy = 0.12 * mix(0.5, peb2, seen(95.0, w)) + 0.05 * (1.0 - near);
	ROUGHNESS = clamp(mix(0.54, 0.27, film) + grainy + 0.16 * scar + 0.06 * crease, 0.0, 1.0);
	SPECULAR = mix(mix(0.40, 0.52, film), 0.12, scar);
	EMISSION = col * edge * 0.05;   // (the light goes a little way in at the edges, as it does in anything steeped)
}
"""
