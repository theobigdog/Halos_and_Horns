# Circuit halo, try B (work in progress, not chosen yet: theo_angel_halo.gd TRY): the ring is a tiny living computer. Chips, coils,
# capacitors and little fans stand on it like a town, and a face of light over it shows how it feels. It works itself into a sweat,
# crashes, everything flops down dark, and a loading bar runs round the rim: 12%, 64%, 99%... 98%... 97%... OOPS, 100%, and all of it
# springs back up in a burst. All from TIME in the shader, so every screen shows the same.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")

const R := 0.158
const WIDE := 0.056            # the board's width
const BAR := 0.03              # the loading bar's height, round the board's outer edge
const PIX := 0.02            # a pixel of the face and the letters

# What the light over the ring shows: [from, until, picture] in seconds of the round
const SHOWS := [
	[-1.0, 2.6, "FACE_OK"], [2.6, 4.6, "FACE_HOT"], [4.6, 5.5, "FACE_X"], [6.1, 6.6, "12%"], [6.6, 7.1, "64%"], [7.1, 8.5, "99%"], [8.5, 9.0, "98%"],
	[9.0, 9.5, "97%"], [9.5, 10.4, "OOPS"], [10.4, 11.0, "100%"], [11.5, 16.0, "FACE_OK"],
]
const PICTURES := {
	"FACE_OK": ["..#...#..", ".#.#.#.#.", ".........", ".#.....#.", "..#####.."],
	"FACE_HOT": [".##...##.#", ".##...##.#", "..........", ".#.#.#.#..", "#.#.#.#.#."],
	"FACE_X": ["#.#...#.#", ".#.....#.", "#.#...#.#", ".........", ".#######."],
}
const FONT := {"0": ["###", "#.#", "#.#", "#.#", "###"], "1": [".#.", "##.", ".#.", ".#.", "###"], "2": ["###", "..#", "###", "#..", "###"],
		"4": ["#.#", "#.#", "###", "..#", "..#"], "6": ["###", "#..", "###", "#.#", "###"], "7": ["###", "..#", "..#", ".#.", ".#."],
		"8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "###"], "%": ["#.#", "..#", ".#.", "#..", "#.#"],
		"O": ["###", "#.#", "#.#", "#.#", "###"], "P": ["###", "#.#", "###", "#..", "#.."], "S": ["###", "#..", "###", "..#", "###"]}

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("CircuitHalo", hull, 0.09, -0.16)
	C.put(h[1], "Ring", _made("ring"), C.mat("circuit_reboot", TIMES + RING)).extra_cull_margin = 0.12
	C.put(h[1], "Light", _made("light"), C.mat("circuit_reboot_light", _shows() + TIMES + LIGHT, {}, "unshaded, cull_disabled, shadows_disabled, fog_disabled")).extra_cull_margin = 0.2
	C.put(h[1], "Burst", _made("burst"), C.mat("circuit_reboot_burst", TIMES + BURST, {}, "unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled")).extra_cull_margin = 0.3
	(h[0] as Node3D).set_meta("card_lift", 0.6)
	return h[0]


static func _shows() -> String:
	return "const vec2 SHOWS[%d] = vec2[](%s);\n" % [SHOWS.size(), ", ".join(SHOWS.map(func(s): return "vec2(%.2f, %.2f)" % [s[0], s[1]]))]


static func _made(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"ring":
				_ring(b)
			"light":
				for i in SHOWS.size():
					_picture(b, i, SHOWS[i][2])
			"burst":
				C.sheet(b, 1, 48, func(u: float, v: float) -> Vector3: return C.radial(TAU * v) * (R + (u - 0.5) * 0.02), Color.WHITE, 0.0)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# One picture as squares, built flat (x to the right, y up, its middle at the origin): UV2.x which of SHOWS it is.
static func _picture(b, which: int, name: String) -> void:
	var rows: Array = PICTURES.get(name, ["", "", "", "", ""]).duplicate()
	if not PICTURES.has(name):
		for ch in name:
			for i in 5:
				rows[i] += ("." if rows[i] != "" else "") + FONT[ch][i]
	var w: int = rows[0].length()
	for i in rows.size():
		for j in w:
			if rows[i][j] != "#":
				continue
			b.group()
			b.paint(Color.WHITE, 0.0)
			var c := Vector2(j - (w - 1) * 0.5, rows.size() * 0.5 - i - 0.5) * PIX
			var v := []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				v.append(b.add(Vector3(c.x + q.x * PIX * 0.44, c.y + q.y * PIX * 0.44, 0), q, Vector2(which, 0)))
			b.idx.append_array([v[0], v[2], v[1], v[0], v[3], v[2]])


# Parts: 0 painted, 1 bright metal, 2 a lamp, 3 a fan's blades, 4 the board, 5 the loading bar. UV2: x where round the ring the piece
# stands (0..1), y how far out (0: it isn't a piece that stands up and falls down).
static func _ring(b) -> void:
	var n := 96
	var band := func(part: float, r0: float, y0: float, r1: float, y1: float, out: Callable) -> void:
		var rows := []
		var uvs := []
		for s: Array in [[r0, y0], [r1, y1]]:
			var row := []
			var ur := []
			for j in n + 1:
				row.append(C.radial(TAU * j / n) * float(s[0]) + Vector3(0, float(s[1]), 0))
				ur.append(Vector2(float(j) / n, 0.0 if rows.is_empty() else 1.0))
			rows.append(row)
			uvs.append(ur)
		b.group()
		b.paint(Color.WHITE, part)
		b.grid(rows, out, false, uvs)
	var outward := func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z)
	var r0 := R - WIDE * 0.5
	var r1 := R + WIDE * 0.5
	band.call(4.0, r0, 0.0, r1, 0.0, func(_p): return Vector3.UP)
	band.call(1.0, r1, 0.0, r1 + 0.004, 0.003, func(_p): return Vector3.UP)
	band.call(1.0, r1 + 0.004, 0.003, r1 + 0.006, -0.001, outward)
	band.call(5.0, r1 + 0.005, -0.001, r1 + 0.005, -BAR + 0.003, outward)
	band.call(1.0, r1 + 0.006, -BAR + 0.003, r1 + 0.003, -BAR, outward)
	band.call(1.0, r1 + 0.003, -BAR, r1 - 0.004, -BAR, func(_p): return Vector3.DOWN)
	band.call(4.0, r1 - 0.004, -BAR, r1 - 0.004, -0.009, func(p): return -Vector3(p.x, 0, p.z))
	band.call(4.0, r1 - 0.004, -0.009, r0, -0.009, func(_p): return Vector3.DOWN)
	band.call(1.0, r0, -0.009, r0, 0.0, func(p): return -Vector3(p.x, 0, p.z))
	# the town: [what, where round the ring in 24ths]
	for s: Array in [["fan", 0.0], ["caps", 2.0], ["chip", 4.2], ["coil", 6.4], ["fan", 8.0], ["chip", 10.2], ["caps", 12.4], ["lamps", 14.2], ["fan", 16.0], ["coil", 18.0], ["chip", 20.0], ["lamps", 22.2]]:
		var a := TAU * float(s[1]) / 24.0 + PI * 0.5
		var o := C.radial(a)
		# x along the ring, y up, z outward
		var T := Transform3D(Basis(C.around(a) * -1.0, Vector3.UP, o), o * R)
		var from: int = b.v.size()
		match s[0]:
			"chip":
				b.paint(Color(0.09, 0.1, 0.12), 0.0)
				Q.box(b, T * Transform3D(Basis(), Vector3(0, 0.0125, 0)), Vector3(0.056, 0.015, 0.036), 0.0025, true)
				b.paint(Color(1.0, 0.16, 0.08), 2.0)
				Q.box(b, T * Transform3D(Basis(), Vector3(0, 0.021, 0)), Vector3(0.022, 0.004, 0.017), 0.001, true)
				for i in 5:
					for sd: float in [-1.0, 1.0]:
						b.paint(Color.WHITE, 1.0)
						Q.box(b, T * Transform3D(Basis(), Vector3((i - 2) * 0.0108, 0.006, sd * 0.0195)), Vector3(0.0048, 0.012, 0.006), 0.001, true)
			"caps":
				for q: Array in [[-0.017, 0.006, 0.05, 0.0115], [0.008, -0.011, 0.034, 0.0095], [0.024, 0.009, 0.024, 0.0085]]:
					var S := T * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(q[0], 0.0, q[1]))
					b.paint(Color(0.62, 0.06, 0.05), 0.0)
					Q.lathe(b, S, [[q[3], 0.0], [q[3], float(q[2]) - 0.003]], 12)
					b.paint(Color.WHITE, 1.0)
					Q.lathe(b, S, [[q[3], float(q[2]) - 0.003], [float(q[3]) * 0.8, q[2]], [0.0, q[2]]], 12, true)
			"coil":
				b.paint(Color(0.13, 0.16, 0.15), 0.0)
				Q.lathe(b, T * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-0.022, 0.0155, 0)), [[0.0, 0.0], [0.007, 0.0], [0.007, 0.044], [0.0, 0.044]], 10, true)
				var path := []
				for i in 57:
					var q := TAU * i / 8.0
					path.append(T * Vector3(lerpf(-0.018, 0.018, i / 56.0), 0.0155 + 0.0125 * cos(q), 0.0125 * sin(q)))
				b.paint(Color(0.86, 0.42, 0.17), 0.0)
				Q.tube(b, path, 0.0026, 5)
			"lamps":
				for i in 4:
					b.paint(Color(1.0, 0.16, 0.08) if i % 2 == 0 else Color(1.0, 0.62, 0.14), 2.0)
					var S := T * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3((i - 1.5) * 0.0185, 0.0, 0.006 if i % 2 == 0 else -0.006))
					Q.lathe(b, S, [[0.0074, 0.0], [0.0074, 0.017], [0.0052, 0.0225], [0.0, 0.0245]], 9)
			"fan":
				# standing up, facing out: a frame, a hub, blades
				var hub := T * Transform3D(Basis(), Vector3(0, 0.0345, 0))
				b.paint(Color(0.12, 0.13, 0.15), 0.0)
				Q.lathe(b, hub, [[0.0285, -0.009], [0.0325, -0.009], [0.0325, 0.009], [0.0285, 0.009], [0.0285, -0.009]], 20, true)
				b.paint(Color.WHITE, 1.0)
				for sd: float in [-1.0, 1.0]:
					Q.box(b, T * Transform3D(Basis(), Vector3(sd * 0.012, 0.002, 0)), Vector3(0.007, 0.006, 0.016), 0.001, true)
				var was: int = b.v.size()
				b.paint(Color(1.0, 0.3, 0.12), 3.0)
				Q.lathe(b, hub, [[0.0, -0.005], [0.0085, -0.005], [0.0085, 0.006], [0.0, 0.008]], 10, true)
				for i in 5:
					var B := hub * Transform3D(Basis(Vector3.BACK, TAU * i / 5.0), Vector3.ZERO)
					C.sheet(b, 2, 2, func(u: float, v: float) -> Vector3: return B * Vector3(lerpf(0.006, 0.0268, u), (v - 0.5) * lerpf(0.009, 0.021, u), (v - 0.5) * 0.009), Color(1.0, 0.3, 0.12), 3.0)
				for k in range(was, b.v.size()):
					b.uv[k] = Vector2(1, 0)
		for k in range(from, b.v.size()):
			b.uv2[k] = Vector2(fposmod(a / TAU, 1.0), R)


const TIMES := """
uniform float clk = -1.0;       // (a tool can hold the clock still)
const float ROUND = 15.0;
const float CRASH = 4.6;
const float OFF = 5.5;
const float LOAD = 6.1;
const float BOOT = 11.0;
float now() { return clk < 0.0 ? mod(TIME, ROUND) : clk; }
float heat(float t) { return smoothstep(1.0, CRASH, t) * step(t, OFF); }
// is it on, `a` round the ring (0..1)
float power(float t, float a) {
	float off_ = smoothstep(OFF + 0.35 * a, OFF + 0.35 * a + 0.06, t);
	float on_ = smoothstep(BOOT + 0.6 * a, BOOT + 0.6 * a + 0.1, t);
	return 1.0 - off_ + on_;
}
// how full the loading bar is
float bar(float t) {
	float l = mix(0.0, 0.12, smoothstep(LOAD, LOAD + 0.3, t));
	l = mix(l, 0.64, smoothstep(6.6, 6.85, t));
	l = mix(l, 0.985, smoothstep(7.1, 7.35, t));
	l = mix(l, 0.93, smoothstep(8.5, 8.65, t));
	l = mix(l, 0.87, smoothstep(9.0, 9.15, t));
	l = mix(l, 0.25, smoothstep(9.5, 9.75, t));
	return mix(l, 1.0, smoothstep(10.35, 10.7, t));
}
// the crash: slices of the ring jump about
vec3 torn(float t, float a) {
	if (t < CRASH || t > OFF) { return vec3(0.0); }
	int k = int(a * 15.0);
	int f = int(t * 11.0);
	return vec3(rnd(ivec3(k, f, 1)) - 0.5, rnd(ivec3(k, f, 2)) - 0.5, rnd(ivec3(k, f, 3)) - 0.5) * step(0.45, rnd(ivec3(k, f, 4)));
}
"""

const RING := """
varying flat vec4 st;           // on, heat, its number, the bar
varying flat float when_;
void vertex() {
	rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb;
	float t = now();
	float a = UV2.y > 0.0 ? UV2.x : fract(atan(rp.z, rp.x) / TAU + 1.0);
	float h = heat(t);
	st = vec4(power(t, a), h, UV2.x, bar(t));
	when_ = t;
	if (UV2.y > 0.0) {
		vec3 c = vec3(cos(a * TAU), 0.0, sin(a * TAU)) * UV2.y;
		vec3 v = VERTEX - c;
		if (UV.x > 0.5 && pt > 2.5 && pt < 3.5) {
			// the fans: faster and faster, dead when it crashes
			float w = t < BOOT ? 7.0 * min(t, CRASH) + 4.0 * pow(min(t, CRASH), 2.0) * 0.6 : 16.0 * (t - BOOT) * smoothstep(BOOT, BOOT + 1.0, t);
			vec3 out_ = c / UV2.y;
			vec3 side = vec3(-out_.z, 0.0, out_.x);
			vec2 q = vec2(dot(v, side), v.y - 0.0345);
			vec2 m = vec2(dot(NORMAL, side), NORMAL.y);
			mat2 r = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w)));
			vec2 q2 = r * q; vec2 m2 = r * m;
			v += side * (q2.x - q.x) + vec3(0.0, q2.y - q.y, 0.0);
			NORMAL += side * (m2.x - m.x) + vec3(0.0, m2.y - m.y, 0.0);
		}
		// flat on the board when the power goes, springing up again one after another; hopping about when it is hot
		float down = smoothstep(OFF + 0.35 * a, OFF + 0.35 * a + 0.16, t);
		float x = t - BOOT - 0.6 * a;
		float s = x < 0.0 ? mix(1.0, 0.1, down) : 1.0 - 0.9 * exp(-5.5 * x) * cos(17.0 * x);
		float beat = abs(sin(t * (5.0 + 2.0 * floor(h * 2.0)) + a * 40.0));
		s *= 1.0 + (0.05 + 0.2 * h) * (beat - 0.4) * step(t, CRASH);
		v *= 1.18 * vec3(1.0 + 0.25 * (1.0 - s) * step(s, 1.0), s, 1.0 + 0.25 * (1.0 - s) * step(s, 1.0));
		v.y += 0.012 * h * beat * step(t, CRASH);
		VERTEX = c + v;
	}
	vec3 j = torn(t, a);
	VERTEX += j * vec3(0.05, 0.05, 0.05);
}
void fragment() {
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	vec3 col = vc;
	vec3 glow = vec3(0.0);
	float on = st.x;
	float rough = 0.75;
	vec3 hot = mix(vec3(1.0, 0.2, 0.09), vec3(1.0, 0.5, 0.16), st.y);
	if (pt < 0.5) {
		glow = col * 0.08 + hot * 0.12 * st.y * on;
	} else if (pt < 1.5) {
		col = gilt(rr);
		glow = col * 0.12;
	} else if (pt < 2.5) {
		float blink = 0.55 + 0.45 * sin(when_ * 6.0 + st.z * 60.0);
		blink = mix(blink, step(0.0, sin(when_ * 26.0 + st.z * 90.0)), st.y);
		glow = vc * on * (0.35 + 1.1 * blink);
		col = vc * mix(0.22, 0.8, on);
	} else if (pt < 3.5) {
		col = mix(vec3(0.3, 0.09, 0.06), vc, on);
		glow = vc * 0.45 * on;
	} else if (pt < 4.5) {
		// the board: gold lines round it, light running along them
		float u = UV.x * 48.0;
		float v = UV.y * 6.0;
		float lane = floor(v);
		float jog = 0.28 * smoothstep(0.35, 0.65, abs(fract(u * 0.25 + lane * 0.37) - 0.5) * 2.0);
		float d = abs(fract(v) - 0.36 - jog);
		float fw = fwidth(v);
		float line = smoothstep(0.075 + fw, 0.075, d) * clamp(1.4 - fw * 2.0, 0.0, 1.0);
		col = mix(vec3(0.05, 0.19, 0.13), vec3(0.8, 0.58, 0.2), line);
		float run = fract(UV.x * 3.0 + lane * 0.29 - when_ * (0.5 + 0.12 * lane));
		run = smoothstep(0.55, 1.0, run);
		glow = hot * line * on * (0.35 + 2.4 * run) + hot * 0.55 * st.y * on;
	} else {
		// the bar: blocks of light in a dark slot
		float u = UV.x * 48.0;
		float fw = fwidth(u);
		float gap = smoothstep(0.42 + fw, 0.42, abs(fract(u) - 0.5)) * smoothstep(0.5, 0.42, abs(UV.y - 0.5));
		float k = (floor(u) + 0.5) / 48.0;
		float full = step(k, st.w) * step(LOAD, when_) * step(when_, BOOT + 0.9);
		float edge = step(st.w - 0.03, k) * (0.5 + 0.5 * sin(when_ * 14.0));
		vec3 c = mix(vec3(1.0, 0.24, 0.1), vec3(1.0, 0.7, 0.2), smoothstep(0.0, 1.0, k));
		// in use: a few lights chasing round
		float chase = smoothstep(0.75, 1.0, fract(k * 4.0 - when_ * (0.35 + 0.5 * st.y))) * on * (1.0 - step(CRASH, when_) * step(when_, BOOT));
		col = mix(vec3(0.05, 0.05, 0.06), vec3(0.16, 0.06, 0.05), gap);
		glow = c * gap * max(full * (0.85 + 0.6 * edge), hot.r * chase * 0.95);
	}
	ALBEDO = lin(col);
	EMISSION = lin(col) * 0.1 + lin(glow) ;
	ROUGHNESS = rough;
	SPECULAR = 0.15;
}
"""

# The face and the letters: they hang over the ring's middle and turn to whoever is looking, each on his own screen.
const LIGHT := """
varying flat float t_;
varying flat float which;
void vertex() {
	rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb;
	float t = now();
	t_ = t;
	int k = int(UV2.x + 0.5);
	which = float(k);
	float in_ = smoothstep(SHOWS[k].x, SHOWS[k].x + 0.1, t) * step(t, SHOWS[k].y);
	mat3 inv = inverse(mat3(MODEL_MATRIX));
	vec3 right = normalize(inv * INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(inv * vec3(0.0, 1.0, 0.0));
	vec3 v = VERTEX * in_;
	if (k == 0 || k == 10) { v.y += 0.006 * sin(t * 6.0); v.x *= 1.0 + 0.05 * sin(t * 3.0); }
	if (k == 1) { v += 0.006 * vec3(sin(t * 47.0), cos(t * 39.0), 0.0); }
	if (k == 5 || k == 6 || k == 7) { v *= 1.0 + 0.35 * exp(-9.0 * (t - SHOWS[k].x)); }
	if (k == 8) { v.y += 0.012 * abs(sin(t * 9.0)); v *= 1.15; }
	float shake = step(CRASH, t) * step(t, OFF);
	v.x += shake * 0.05 * (rnd(ivec3(int(rp.y * 60.0 + 40.0), int(t * 12.0), 7)) - 0.5);
	VERTEX = vec3(0.0, 0.172, 0.0) + right * v.x + up * v.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec3 c = vec3(1.0, 0.3, 0.14);
	if (which < 0.5 || which > 8.5) { c = vec3(1.0, 0.74, 0.28); }
	else if (which < 1.5) { c = vec3(1.0, 0.45, 0.16); }
	ALBEDO = lin(c) * 1.6;
}
"""

const BURST := """
varying flat float k;
void vertex() {
	rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb;
	k = clamp((now() - BOOT - 0.35) / 0.8, 0.0, 1.0);
	float o = 1.0 - (1.0 - k) * (1.0 - k);
	VERTEX.xz *= 1.0 + 1.1 * o + (UV.y - 0.5) * 0.25 * o;
	VERTEX *= step(0.001, k) * step(k, 0.999);
	VERTEX.y += 0.01;
}
void fragment() {
	float a = (1.0 - k) * smoothstep(0.0, 0.5, UV.y) * smoothstep(1.0, 0.5, UV.y);
	ALBEDO = lin(vec3(1.0, 0.7, 0.3)) * 2.0;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
