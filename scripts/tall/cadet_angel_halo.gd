# The Oddest Cadet's crown, the angel (cadet_angel.gd's CROWN "waveform_halo", "Waveform halo"): a line of light that runs round
# the head as a slowly traveling sound wave, ten waves to the round. Over twenty seconds it goes from a sine to a triangle,
# a square and a saw, and back. It runs round a slim instrument hoop, its zero line: graphite between brushed metal rims, fine
# ticks, a small light at every half wave that comes up as the crest passes it, and at the back a little box with two knobs.
# Built round the origin, placed over the head from the hull like the other halos (crown_kit.gd).
#
# The wave is bent in the vertex shader. Its mesh turns with it, so every wave keeps its own points, close together where the
# square and the saw have their edges: the edges stay clean and nothing crawls.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const L = preload("res://scripts/tall/cadet_look.gd")

const WAVES := 10
const WAVE_R := 0.161          # the ring the wave runs on
const AMP := 0.031             # how far it swings up and down
const CORE := 0.0043           # the line's radius, and how far its soft glow reaches
const GLOW := 0.019
const HOOP_R := 0.145          # the hoop's middle, its half width and half height
const HOOP_W := 0.0036
const HOOP_H := 0.0088
const CLEAR := 0.092           # over the top of the head
const TILT := -0.2
# where along one wave the line has its points
const AT := [0.0, 0.017, 0.034, 0.1, 0.175, 0.25, 0.325, 0.4, 0.466, 0.483, 0.5, 0.517, 0.534, 0.6, 0.675, 0.75, 0.825, 0.9, 0.966, 0.983]

static var _cache := {}


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var h := C.halo("WaveformHalo", hull_pts, CLEAR, TILT)
	h[0].set_meta("card_lift", 0.62)   # (its Wardrobe card seen from a little higher, so the ring opens and the waves still stand up)
	C.put(h[1], "Cadet_Hoop", _hoop_mesh(), _mat("hoop"))
	C.put(h[1], "Cadet_Wave", _wave_mesh(), _mat("wave")).extra_cull_margin = AMP + 0.03
	C.put(h[1], "Cadet_Glow", _glow_mesh(), _mat("glow"))
	return h[0]


static func materials() -> Array:
	return [_mat("hoop"), _mat("wave"), _mat("glow")]


static func _mat(what: String) -> ShaderMaterial:
	var p := {}
	for k: String in ["light", "light2", "light3"] + (["panel", "panel_hi", "metal", "metal_dark", "knob", "wood", "wood_dark"] if what == "hoop" else []):
		p[k + "_col"] = C.c3(L.VARIANTS["angel"][k])
	var lib := L.WAVE + SIGNAL % [float(WAVES), WAVE_R, AMP, CORE, GLOW, HOOP_H]
	match what:
		"wave":
			return C.mat("cadet_wave", lib + LINE, p, "unshaded, shadows_disabled")
		"glow":
			return C.mat("cadet_wave_glow", lib + HAZE, p, "unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")
	return C.mat("cadet_hoop", lib + HOOP, p)


# The line: a tube of five sides. Its points stand on the plain ring; the shader lifts them.
# UV: once round the ring, round the tube; UV2: the neighbors' places round the ring.
static func _wave_mesh() -> ArrayMesh:
	if _cache.has("wave"):
		return _cache["wave"]
	var b = C.bag()
	var n := AT.size() * WAVES
	var at := func(i: int) -> float: return (floorf(float(i) / AT.size()) + float(AT[posmod(i, AT.size())])) / WAVES
	b.group()
	b.paint(Color.WHITE, 0.0)
	for i in n + 1:
		var u: float = at.call(i)
		for j in 6:
			b.add(C.radial(TAU * u) * WAVE_R, Vector2(u, j / 5.0), Vector2(at.call(i - 1), at.call(i + 1)))
	for i in n:
		for j in 5:
			var a := i * 6 + j
			b.idx.append_array([a, a + 6, a + 7, a, a + 7, a + 1])
	_cache["wave"] = b.commit_rigid()
	return _cache["wave"]


# The line's soft glow: a plain band standing where the wave runs; the shader finds how far each spot of it is from the line.
# (A strip along the line itself stuck out in spikes at every corner.) UV: once round the ring, meters up.
static func _glow_mesh() -> ArrayMesh:
	if _cache.has("glow"):
		return _cache["glow"]
	var b = C.bag()
	var n := 60
	var y := AMP + GLOW
	b.group()
	b.paint(Color.WHITE, 0.0)
	for i in n + 1:
		for s: float in [-1.0, 1.0]:
			b.add(C.radial(TAU * i / n) * WAVE_R + Vector3(0, s * y, 0), Vector2(float(i) / n, s * y))
	for i in n:
		b.idx.append_array([i * 2, i * 2 + 2, i * 2 + 3, i * 2, i * 2 + 3, i * 2 + 1])
	_cache["glow"] = b.commit_rigid()
	return _cache["glow"]


# The hoop. UV.x round it, UV.y which part of its section; UV2 the point in its section (out, up), -1..1.
# parts: 0 the hoop, 1 the four metal sleeves, 2 the box's graphite, 3 its walnut cheeks, 4 the knobs.
static func _hoop_mesh() -> ArrayMesh:
	if _cache.has("hoop"):
		return _cache["hoop"]
	var b = C.bag()
	var sec := [Vector2(1.0, 0.72), Vector2(1.0, -0.72), Vector2(0.45, -1.0), Vector2(-0.45, -1.0), Vector2(-1.0, -0.72), Vector2(-1.0, 0.72), Vector2(-0.45, 1.0), Vector2(0.45, 1.0)]
	_arc(b, sec, 0.0, TAU, 50, Vector2(HOOP_W, HOOP_H), 0.0)
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * k
		_arc(b, sec, a - 0.052, a + 0.052, 2, Vector2(HOOP_W + 0.0016, HOOP_H + 0.0016), 1.0)
	# the box at the back, inside the hoop: graphite between two walnut cheeks, two ivory knobs on top
	var r := HOOP_R - HOOP_W - 0.0085
	_arc(b, sec, -PI * 0.5 - 0.105, -PI * 0.5 + 0.105, 3, Vector2(0.0092, 0.0078), 2.0, r)
	for s: float in [-1.0, 1.0]:
		var a := -PI * 0.5 + s * 0.122
		_arc(b, sec, a - 0.019, a + 0.019, 1, Vector2(0.0106, 0.0094), 3.0, r)
		b.group()
		b.paint(Color(0.35 if s > 0.0 else 0.8, 0, 0), 4.0)
		var p: Vector3 = C.radial(-PI * 0.5 + s * 0.052) * r + Vector3(0, 0.0072, 0)
		var rings := []
		for q: Array in [[0.0056, 0.0], [0.0054, 0.0022], [0.0043, 0.003], [0.004, 0.0066], [0.0032, 0.0074]]:
			var ring := []
			for j in 9:
				ring.append(p + C.radial(TAU * j / 9) * float(q[0]) + Vector3(0, q[1], 0))
			rings.append(ring)
		b.tube(rings, true)
	_cache["hoop"] = b.commit_rigid()
	return _cache["hoop"]


# A piece of a hoop: `sec` (-1..1) times `half` carried from a0 to a1 at radius r, its ends closed unless it goes all round.
static func _arc(b, sec: Array, a0: float, a1: float, segs: int, half: Vector2, part: float, r := HOOP_R) -> void:
	b.group()
	b.paint(Color.WHITE, part)
	var n := sec.size()
	var base: int = b.v.size()
	for i in segs + 1:
		var a := lerpf(a0, a1, float(i) / segs)
		for j in n:
			b.add(C.radial(a) * (r + sec[j].x * half.x) + Vector3(0, sec[j].y * half.y, 0), Vector2(a / TAU, float(j) / n), sec[j])
	for i in segs:
		for j in n:
			var j2 := (j + 1) % n
			var m: Vector2 = (sec[j] as Vector2) + sec[j2]
			var out: Vector3 = C.radial(lerpf(a0, a1, (i + 0.5) / segs)) * m.x * half.y + Vector3(0, m.y * half.x, 0)
			var a := base + i * n
			b.tri(a + j, a + j2, a + n + j2, out)
			b.tri(a + j, a + n + j2, a + n + j, out)
	if a1 - a0 < TAU - 0.01:
		for e in 2:
			b.group()
			var a := a0 if e == 0 else a1
			var ids := []
			for j in n:
				ids.append(b.add(C.radial(a) * (r + sec[j].x * half.x) + Vector3(0, sec[j].y * half.y, 0), Vector2(a / TAU, 0.0), sec[j]))
			for j in range(1, n - 1):
				b.tri(ids[0], ids[j], ids[j + 1], C.around(a) * (-1.0 if e == 0 else 1.0))


# ---------------- the shaders ----------------

# What all three share: the wave as it is now. (Every period divides an hour, when TIME starts over.)
const SIGNAL := """
uniform vec3 light_col; uniform vec3 light2_col; uniform vec3 light3_col;
const float WAVES = %.1f;
const float WAVE_R = %.4f;
const float AMP = %.4f;
const float CORE = %.4f;
const float GLOW = %.4f;
const float HOOP_H = %.4f;
// which shape (cad_wave's 0 sine .. 3 saw): out and back in 20 s, resting on each for a moment
float shape_now(float t) {
	float x = mod(t, 20.0) * 0.3;
	float s = x < 3.0 ? x : 6.0 - x;
	return floor(s) + smoothstep(0.25, 0.75, fract(s));
}
float turn_now(float t) { return t * 0.20943951; }        // the whole ring once in 30 s: a wave goes by every 3
vec3 on_wave(float u, float shape) {
	float a = u * 6.2831853;
	return vec3(cos(a) * WAVE_R, cad_wave(u * WAVES, shape) * AMP, sin(a) * WAVE_R);
}
// the light's color at height h (-1..1): amber, cooler toward the troughs
vec3 tint(float h) { return mix(light_col, light2_col, 0.85 * smoothstep(-0.3, -1.0, h)); }
"""

const LINE := """
varying float h;
void vertex() {
	float s = shape_now(TIME);
	vec3 p = on_wave(UV.x, s);
	vec3 t0 = normalize(p - on_wave(UV2.x, s));
	vec3 t1 = normalize(on_wave(UV2.y, s) - p);
	vec3 t = normalize(t0 + t1);
	vec3 out_v = vec3(p.x, 0.0, p.z) / WAVE_R;
	vec3 up = normalize(cross(t, out_v));
	float fat = 1.0 / clamp(dot(t, t1), 0.62, 1.0);          // (as wide round a corner as along the straight)
	float w = UV.y * 6.2831853;
	// never thinner than about two pixels, however far away
	float sc = max(length(MODEL_MATRIX[0].xyz), 1e-4);
	float d = length((MODELVIEW_MATRIX * vec4(p, 1.0)).xyz);
	float px = 2.0 * d / (PROJECTION_MATRIX[1][1] * max(VIEWPORT_SIZE.y, 1.0));
	float rad = max(CORE, px * 1.1 / sc);
	VERTEX = p + (out_v * cos(w) + up * sin(w) * fat) * rad;
	NORMAL = out_v * cos(w) + up * sin(w);
	h = p.y / AMP;
	spin(VERTEX, NORMAL, turn_now(TIME));
}
void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	vec3 c = tint(h);
	// a hot middle, its color deepest at the edge
	vec3 e = mix(c * c * 0.92, c, smoothstep(0.1, 0.6, face));
	e = mix(e, vec3(1.0, 0.97, 0.9), 0.72 * smoothstep(0.6, 0.98, face));
	ALBEDO = lin(e) * 1.25;
}
"""

const HAZE := """
void fragment() {
	float s = shape_now(TIME);
	float u = (UV.x - turn_now(TIME) / 6.2831853) * WAVES;
	float len = 6.2831853 * WAVE_R / WAVES;          // one wave, in meters
	// the nearest of thirteen short pieces of the line to either side of this spot, thirty to a wave: their ends are always the
	// same places on it, the square's corners among them
	float d = 1.0;
	float x0 = (floor(u * 30.0) - 6.0) / 30.0 - u;
	vec2 a = vec2(x0 * len, cad_wave(u + x0, s) * AMP - UV.y);
	for (int i = 1; i <= 13; i++) {
		float x = x0 + float(i) / 30.0;
		vec2 b = vec2(x * len, cad_wave(u + x, s) * AMP - UV.y);
		vec2 ab = b - a;
		d = min(d, length(a + ab * clamp(-dot(a, ab) / dot(ab, ab), 0.0, 1.0)));
		a = b;
	}
	float soft = clamp(1.0 - (d - CORE * 0.6) / (GLOW - CORE * 0.6), 0.0, 1.0);
	ALBEDO = lin(tint(UV.y / AMP)) * 1.1;
	ALPHA = 0.5 * soft * soft;
}
"""

const HOOP := """
uniform vec3 panel_col; uniform vec3 panel_hi_col; uniform vec3 metal_col; uniform vec3 metal_dark_col; uniform vec3 knob_col;
uniform vec3 wood_col; uniform vec3 wood_dark_col;
void fragment() {
	vec3 n = NORMAL;
	vec3 r = mirror(INV_VIEW_MATRIX, VIEW, n);
	float sky = smoothstep(-0.2, 0.9, r.y);
	float px = max(length(fwidth(rp)), 1e-5);
	vec3 steel = metal(metal_dark_col * 0.75, metal_col * 0.9, vec3(0.98), r);
	vec3 c;
	vec3 e = vec3(0.0);
	float rough = 0.42;
	float met = 0.0;
	// the wave beside this spot, and the light it throws on it
	float u = UV.x - turn_now(TIME) / 6.2831853;
	float s = shape_now(TIME);
	float wy = cad_wave(u * WAVES, s);
	float dy = (rp.y - wy * AMP) / 0.0165;
	vec3 spill = lin(tint(wy)) * exp(-dy * dy) * (UV2.x > 0.0 ? 0.42 : 0.12);
	if (pt < 0.5) {
		float y = UV2.y;
		float flat_face = step(0.9, abs(UV2.x));
		float rim = smoothstep(0.6 - px / HOOP_H * 0.5, 0.6 + px / HOOP_H * 0.5, abs(y));
		c = mix(panel_col, panel_hi_col, 0.15 + 0.5 * sky);
		// ticks up from the lower rim, ten to a wave, every fifth one longer; a light over each long one
		float k = UV.x * WAVES * 10.0;
		float near = abs(fract(k + 0.5) - 0.5) * 0.0091;
		float five = 1.0 - step(0.5, mod(floor(k + 0.5) + 0.25, 5.0));
		float w = 0.00055;
		float tick = (1.0 - smoothstep(w, w + px, near)) * (1.0 - smoothstep(mix(-0.3, -0.08, five), mix(-0.3, -0.08, five) + 0.08, y)) * step(-0.6, y);
		tick *= 1.0 - smoothstep(0.0012, 0.0035, px);
		c = mix(c, knob_col, 0.85 * tick);
		c = mix(c, steel, rim);
		c *= 1.0 - 0.35 * smoothstep(0.1, 0.0, abs(abs(y) - 0.56)) * (1.0 - rim);
		float m = floor(UV.x * WAVES * 2.0 + 0.5);
		vec2 q = vec2((UV.x * WAVES * 2.0 - m) * 0.0455, (y - 0.24) * HOOP_H);
		float dist = length(q);
		float on_w = cad_wave((m / (WAVES * 2.0) - turn_now(TIME) / 6.2831853) * WAVES, s);
		vec3 lc = tint(on_w);
		float on = 0.3 + 0.7 * smoothstep(0.1, 0.95, abs(on_w));
		float dot_l = (1.0 - smoothstep(0.0021 - px * 0.5, 0.0021 + px * 0.5, dist)) * flat_face;
		c *= 1.0 - 0.5 * (1.0 - smoothstep(0.0032, 0.0032 + px, dist)) * flat_face;
		c = mix(c, mix(lc, vec3(1.0), 0.3 * on), dot_l);
		e = lin(lc) * (dot_l * (0.15 + 0.95 * on) + 0.16 * on * exp(-dist * dist * 60000.0) * flat_face);
		spill *= 1.0 - dot_l;
		met = 0.3 * rim;
	} else if (pt < 1.5) {
		c = steel;
		c *= 1.0 - 0.35 * smoothstep(0.0006 + px, 0.0, abs(abs(fract(UV.x * 4.0) - 0.5) - 0.02) * 0.23) ;
		met = 0.3;
	} else if (pt < 2.5) {
		c = mix(panel_col, panel_hi_col, 0.2 + 0.5 * sky);
		rough = 0.5;
	} else if (pt < 3.5) {
		float g = n3(vec3(rp.x * 90.0, rp.y * 420.0, rp.z * 200.0)) * 0.6 + n3(vec3(rp.x * 260.0, rp.y * 900.0, rp.z * 500.0)) * 0.4;
		c = mix(wood_dark_col, wood_col * 1.15, smoothstep(0.2, 0.75, g)) * (0.86 + 0.3 * sky);
		rough = 0.45;
	} else {
		c = knob_col * (0.82 + 0.18 * sky);
		c = mix(c, steel, 1.0 - smoothstep(0.28, 0.34, UV.y));
		rough = 0.45;
	}
	ALBEDO = lin(clamp(c, 0.0, 1.0));
	EMISSION = lin(clamp(c, 0.0, 1.0)) * 0.05 + e + spill;
	METALLIC = met;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
"""
