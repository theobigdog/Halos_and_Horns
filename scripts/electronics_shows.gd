# What the electronics' screens show (electronics_look.gd draws it): picture(p, t, w), p 1 high with 0 in its middle and y up, t the
# clock, w how much of it one dot on ours covers (all edges are softened by it, so nothing crawls from far off). By `program`:
#   0 the desk monitor's screen saver   1 the old TV's cartoon   2 the old computer's start-up   3 the laptop's desktop
#   4 the display telephone (locked, or somebody calls)   5 the arcade machine playing by itself
# Words are real ones in a font of 5 by 6 dots (FONT), written in the shader as T[HELLO]: never made-up letters.
extends RefCounted

const ORDER := " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.:&>?!-/,+'"
const FONT := {
	"A": "01110 10001 10001 11111 10001 10001", "B": "11110 10001 11110 10001 10001 11110", "C": "01111 10000 10000 10000 10000 01111",
	"D": "11110 10001 10001 10001 10001 11110", "E": "11111 10000 11110 10000 10000 11111", "F": "11111 10000 11110 10000 10000 10000",
	"G": "01111 10000 10000 10011 10001 01111", "H": "10001 10001 11111 10001 10001 10001", "I": "11111 00100 00100 00100 00100 11111",
	"J": "00111 00010 00010 00010 10010 01100", "K": "10001 10010 11100 10010 10001 10001", "L": "10000 10000 10000 10000 10000 11111",
	"M": "10001 11011 10101 10101 10001 10001", "N": "10001 11001 10101 10101 10011 10001", "O": "01110 10001 10001 10001 10001 01110",
	"P": "11110 10001 10001 11110 10000 10000", "Q": "01110 10001 10001 10101 10010 01101", "R": "11110 10001 10001 11110 10010 10001",
	"S": "01111 10000 01110 00001 00001 11110", "T": "11111 00100 00100 00100 00100 00100", "U": "10001 10001 10001 10001 10001 01110",
	"V": "10001 10001 10001 10001 01010 00100", "W": "10001 10001 10101 10101 11011 10001", "X": "10001 01010 00100 00100 01010 10001",
	"Y": "10001 10001 01010 00100 00100 00100", "Z": "11111 00010 00100 01000 10000 11111",
	"0": "01110 10011 10101 10101 11001 01110", "1": "00100 01100 00100 00100 00100 01110", "2": "11110 00001 00110 01000 10000 11111",
	"3": "11110 00001 01110 00001 00001 11110", "4": "00110 01010 10010 11111 00010 00010", "5": "11111 10000 11110 00001 00001 11110",
	"6": "01110 10000 11110 10001 10001 01110", "7": "11111 00001 00010 00100 00100 00100", "8": "01110 10001 01110 10001 10001 01110",
	"9": "01110 10001 10001 01111 00001 01110", ".": "00000 00000 00000 00000 00000 00100", ":": "00000 00100 00000 00000 00100 00000",
	"&": "01100 10010 01100 10101 10010 01101", ">": "01000 00100 00010 00010 00100 01000", "?": "01110 10001 00010 00100 00000 00100",
	"!": "00100 00100 00100 00100 00000 00100", "-": "00000 00000 01110 00000 00000 00000", "/": "00001 00010 00100 00100 01000 10000",
	",": "00000 00000 00000 00000 00100 01000", "+": "00000 00100 01110 00100 00000 00000", "'": "00100 00100 00000 00000 00000 00000",
}


static func code() -> String:
	var marks := PackedStringArray()
	for ch in ORDER:
		var bits := 0
		var rows := str(FONT.get(ch, "00000 00000 00000 00000 00000 00000")).split(" ")
		for y in 6:
			for x in 5:
				if rows[y][x] == "1":
					bits |= 1 << (y * 5 + x)
		marks.append("%du" % bits)
	var out := PICTURES.replace("GLYPHS", "const uint GLYPH[%d] = { %s };" % [marks.size(), ", ".join(marks)])
	var re := RegEx.create_from_string("T\\[([^\\]]*)\\]")
	while true:
		var m := re.search(out)
		if m == null:
			return out
		out = out.substr(0, m.get_start()) + _packed(m.get_string(1)) + out.substr(m.get_end())
	return out


# A line of at most 20 letters, five to a number, and how many there are.
static func _packed(txt: String) -> String:
	assert(txt.length() <= 20)
	var w := [0, 0, 0, 0]
	for i in txt.length():
		w[i / 5] |= maxi(ORDER.find(txt[i]), 0) << (6 * (i % 5))
	return "uvec4(%du, %du, %du, %du), %d" % [w[0], w[1], w[2], w[3], txt.length()]


const PICTURES := """
GLYPHS
float hash2(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
// how far outside a shape: a disc, an oval, a box with round corners, a stick
float disc(vec2 p, float r) { return length(p) - r; }
float oval(vec2 p, vec2 r) {
	float a = length(p / r);
	float b = max(length(p / (r * r)), 0.0001);
	return a * (a - 1.0) / b;
}
float box(vec2 p, vec2 h, float r) {
	vec2 d = abs(p) - h + r;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - r;
}
float stick(vec2 p, vec2 a, vec2 b, float r) {
	vec2 e = b - a;
	return length(p - a - e * clamp(dot(p - a, e) / max(dot(e, e), 0.00001), 0.0, 1.0)) - r;
}
vec2 turned(vec2 p, float a) { return vec2(p.x * cos(a) + p.y * sin(a), p.y * cos(a) - p.x * sin(a)); }
// a horn standing on the origin, s high, its tip bent over to the right
float horn(vec2 p, float s) {
	p /= s;
	float d = max(disc(p - vec2(0.62, 0.12), 0.98), -disc(p - vec2(0.98, 0.34), 0.92));
	return max(max(d, -p.y), p.x - 0.75) * s;
}
void ink(inout vec3 c, vec3 col, float d, float w) { c = mix(c, col, clamp(0.5 - d / w, 0.0, 1.0)); }
void wash(inout vec3 c, vec3 col, float d, float w, float a) { c = mix(c, col, clamp(0.5 - d / w, 0.0, 1.0) * a); }
float bump01(float a, float b, float x) { return smoothstep(a, mix(a, b, 0.35), x) * (1.0 - smoothstep(mix(a, b, 0.65), b, x)); }

float bit(ivec2 i, uvec4 s, int n) {
	if (i.x < 0 || i.y < 0 || i.y > 5) { return 0.0; }
	int ch = i.x / 6;
	int col = i.x - ch * 6;
	if (ch >= n || col > 4) { return 0.0; }
	uint word = ch < 5 ? s.x : (ch < 10 ? s.y : (ch < 15 ? s.z : s.w));
	uint mark = (word >> uint(6 * (ch - (ch / 5) * 5))) & 63u;
	return float((GLYPH[mark] >> uint(i.y * 5 + col)) & 1u);
}
// a line of words, its letters h high, starting at the origin (their foot): 1 on a letter
float say(vec2 p, float h, uvec4 s, int n, float w) {
	float px = h / 6.0;
	vec2 g = vec2(p.x / px, 6.0 - p.y / px);
	if (g.x < -1.0 || g.y < -1.0 || g.y > 7.0 || g.x > float(n * 6)) { return 0.0; }
	vec2 b = g - 0.5;
	ivec2 i = ivec2(floor(b));
	vec2 f = clamp((fract(b) - 0.5) / clamp(w / px, 0.02, 1.0) + 0.5, 0.0, 1.0);
	float c = mix(mix(bit(i, s, n), bit(i + ivec2(1, 0), s, n), f.x), mix(bit(i + ivec2(0, 1), s, n), bit(i + ivec2(1, 1), s, n), f.x), f.y);
	return mix(c, 0.40 * step(0.0, g.y) * step(g.y, 6.0), smoothstep(1.1, 2.4, w / px));
}
// the same with its middle at the origin
float says(vec2 p, float h, uvec4 s, int n, float w) { return say(p + vec2(h * (float(n) * 0.5 - 0.0833), h * 0.5), h, s, n, w); }

const vec3 GOLD = vec3(1.0, 0.80, 0.30);
const vec3 EMBER = vec3(1.0, 0.33, 0.16);

float cloud(vec2 p) {      // (0.2 wide, flat underneath)
	float d = min(disc(p - vec2(-0.058, 0.022), 0.043), disc(p - vec2(0.0, 0.045), 0.060));
	d = min(d, disc(p - vec2(0.063, 0.026), 0.042));
	return min(d, box(p - vec2(0.0, 0.002), vec2(0.105, 0.024), 0.024));
}
// our mark, 0.3 high: a pair of horns (the right one: electronics_kit.gd HORNS), a halo afloat between the tips
const vec2 HORNS[12] = { vec2(0.040, -0.450), vec2(0.200, -0.425), vec2(0.350, -0.320), vec2(0.455, -0.150), vec2(0.480, 0.030), vec2(0.440, 0.215), vec2(0.335, 0.400), vec2(0.352, 0.215), vec2(0.335, 0.060), vec2(0.275, -0.075), vec2(0.175, -0.160), vec2(0.040, -0.190) };
float mark_horns(vec2 p) {
	p = vec2(abs(p.x), p.y) / 0.3;
	if (p.x > 0.7 || abs(p.y) > 0.7) { return 0.05; }
	float d = 9.0;
	float side = 1.0;
	for (int i = 0; i < 12; i++) {
		vec2 a = HORNS[i];
		vec2 b = HORNS[i == 11 ? 0 : i + 1];
		vec2 e = b - a;
		d = min(d, length(p - a - e * clamp(dot(p - a, e) / dot(e, e), 0.0, 1.0)));
		if ((a.y > p.y) != (b.y > p.y) && p.x < a.x + e.x * (p.y - a.y) / e.y) { side = -side; }
	}
	return d * side * 0.3;
}
float mark_halo(vec2 p) { return abs(oval(p - vec2(0.0, 0.108), vec2(0.0645, 0.0275))) - 0.0080; }

// ---- 0: a screen saver: the mark drifts about in front of slow curtains of light, trailing itself
float to_and_fro(float x) { return abs(fract(x) * 2.0 - 1.0) * 2.0 - 1.0; }
vec3 saver(vec2 p, float t, float w) {
	vec3 c = mix(vec3(0.05, 0.03, 0.12), vec3(0.03, 0.06, 0.20), p.y + 0.5);
	for (int i = 0; i < 4; i++) {
		float f = float(i);
		float y = 0.13 * sin(p.x * 2.6 + t * 0.31 + f * 2.1) + 0.07 * sin(p.x * 6.3 - t * 0.23 + f * 1.3) - 0.30 + 0.19 * f;
		float d = p.y - y;
		vec3 hue = i == 0 ? vec3(0.95, 0.22, 0.12) : (i == 1 ? vec3(0.95, 0.50, 0.14) : (i == 2 ? vec3(0.42, 0.20, 0.85) : vec3(0.12, 0.45, 0.90)));
		c += hue * (0.34 * exp(-max(d, 0.0) * 6.5) * exp(-max(-d, 0.0) * 26.0)) * (0.75 + 0.25 * sin(p.x * 17.0 + t * 0.6 + f * 4.0));
	}
	vec2 cell = floor(p * 26.0);
	vec2 in_cell = fract(p * 26.0) - vec2(0.25 + 0.5 * hash2(cell), 0.25 + 0.5 * hash2(cell + 77.0));
	c += vec3(0.9, 0.92, 1.0) * step(0.80, hash2(cell + 31.0)) * smoothstep(0.10, 0.0, length(in_cell)) * (0.45 + 0.4 * sin(t * 1.5 + hash2(cell) * 40.0)) * (1.0 - smoothstep(0.004, 0.012, w));
	for (int i = 6; i >= 0; i--) {
		float s = t - float(i) * 0.16;
		vec2 q = p - vec2(0.70 * to_and_fro(s * 0.061), 0.33 * to_and_fro(s * 0.093 + 0.3));
		float a = i == 0 ? 1.0 : 0.22 - 0.03 * float(i);
		wash(c, i == 0 ? vec3(0.93, 0.20, 0.13) : vec3(0.80, 0.16, 0.24), mark_horns(q), w, a);
		wash(c, i == 0 ? vec3(1.0, 0.82, 0.34) : vec3(0.95, 0.62, 0.30), mark_halo(q), w, a);
	}
	return c;
}

// ---- 1: an old cartoon: an angel looks for somebody, and the barrel behind her has feet
vec3 cartoon(vec2 p, float t, float w) {
	float k = fract(t / 9.0);
	float s = k < 0.42 ? k : (k < 0.64 ? 0.42 : k - 0.22);
	float x = -1.05 + 2.75 * s;
	float walk = (k < 0.42 || k > 0.64) ? 1.0 : 0.0;
	float seen = step(0.46, k) * step(k, 0.62);      // (she has turned round: it stands still)
	float roll = fract(t * 0.13);
	p.y += 0.012 * step(0.93, roll) * sin(t * 90.0);
	// the room: striped paper, a picture, a skirting, boards
	float g = 0.70 + 0.07 * smoothstep(-0.2 - w * 20.0, 0.2 + w * 20.0, sin(p.x * 48.0));
	g *= 1.0 - 0.20 * smoothstep(0.1, 0.6, length(p * vec2(0.7, 1.0)));
	vec3 c = vec3(g);
	vec2 q = p - vec2(0.36, 0.20);
	ink(c, vec3(0.25), box(q, vec2(0.125, 0.100), 0.01), w);
	ink(c, vec3(0.88), box(q, vec2(0.100, 0.075), 0.004), w);
	ink(c, vec3(0.42), max(mark_horns(q * 2.6) / 2.6, 0.0 - q.y - 0.07), w);
	q = p - vec2(-0.40, 0.14);
	ink(c, vec3(0.30), box(q - vec2(0.0, -0.14), vec2(0.115, 0.29), 0.06), w);
	ink(c, vec3(0.50), box(q - vec2(0.0, -0.16), vec2(0.095, 0.29), 0.05), w);
	ink(c, vec3(0.85), disc(q - vec2(0.066, -0.17), 0.012), w);
	ink(c, vec3(0.34), p.y + 0.245, w);
	ink(c, vec3(0.52), p.y + 0.265, w);
	wash(c, vec3(0.36), abs(fract((p.x - (p.y + 0.265) * p.x * 0.9) * 5.0) - 0.5) - 0.46, w * 12.0, p.y < -0.265 ? 0.0 : 0.0);
	wash(c, vec3(0.38), min(abs(p.y + 0.32), abs(p.y + 0.41)) - 0.003, w, 0.8);
	// the barrel, a step behind; its feet and eyes only show while nobody looks
	float bx = x - 0.42 - 0.05 * seen;
	float hop = walk * abs(sin(t * 8.0)) * 0.020;
	q = p - vec2(bx, -0.215 + hop + 0.035 * (1.0 - seen));
	q.x += q.y * 0.10 * walk * sin(t * 8.0);
	for (int i = 0; i < 2; i++) {
		float side = i == 0 ? -1.0 : 1.0;
		vec2 f = p - vec2(bx + side * 0.050 + 0.025 * walk * sin(t * 8.0 + side * 1.57), -0.360 + 0.020 * max(0.0, walk * cos(t * 8.0 + side * 1.57)));
		if (seen < 0.5) {
			ink(c, vec3(0.10), stick(f, vec2(0.0, 0.0), vec2(0.0, 0.07), 0.009), w);
			ink(c, vec3(0.10), oval(f - vec2(0.016, 0.0), vec2(0.036, 0.018)), w);
		}
	}
	q.y -= 0.03 - 0.035 * seen;
	float bulge = 0.105 - 0.9 * q.y * q.y;
	float barrel = max(abs(q.x) - bulge, abs(q.y) - 0.145);
	ink(c, vec3(0.10), barrel - 0.008, w);
	ink(c, vec3(0.62), barrel, w);
	wash(c, vec3(0.40), max(barrel, abs(fract(q.x / max(bulge, 0.02) * 2.5 + 0.5) - 0.5) - 0.06), w, 0.8);
	ink(c, vec3(0.22), max(barrel, abs(abs(q.y) - 0.085) - 0.014), w);
	if (seen < 0.5) {
		for (int i = 0; i < 2; i++) {
			vec2 e = q - vec2(i == 0 ? -0.006 : 0.050, 0.030);
			ink(c, vec3(0.08), oval(e, vec2(0.026, 0.034)), w);
			ink(c, vec3(0.98), oval(e, vec2(0.020, 0.028)), w);
			ink(c, vec3(0.05), oval(e - vec2(0.008, -0.004), vec2(0.008, 0.014)), w);
		}
	}
	// the angel, with a lantern
	float way = seen > 0.5 ? -1.0 : 1.0;
	q = p - vec2(x, -0.10 + walk * abs(sin(t * 6.0)) * 0.012);
	q.x *= way;
	float flap = 0.12 * sin(t * 6.0) * walk;
	vec2 wg = turned(q - vec2(-0.045, 0.02), -0.5 - flap);
	ink(c, vec3(0.10), oval(wg - vec2(-0.085, 0.0), vec2(0.105, 0.052)) - 0.006, w);
	ink(c, vec3(0.96), oval(wg - vec2(-0.085, 0.0), vec2(0.105, 0.052)), w);
	wash(c, vec3(0.55), max(oval(wg - vec2(-0.085, 0.0), vec2(0.105, 0.052)), abs(fract(wg.x * 26.0) - 0.5) - 0.09), w * 8.0, 0.8);
	for (int i = 0; i < 2; i++) {
		float side = i == 0 ? -1.0 : 1.0;
		vec2 f = q - vec2(side * 0.030 + 0.035 * walk * sin(t * 6.0 + side * 1.57), -0.255);
		ink(c, vec3(0.10), stick(f, vec2(0.0, 0.0), vec2(-side * 0.01, 0.10), 0.010), w);
		ink(c, vec3(0.10), oval(f - vec2(0.012, 0.0), vec2(0.030, 0.014)), w);
	}
	float gown = max(max(abs(q.x + 0.004) - (0.045 - 0.33 * (q.y - 0.02)), q.y - 0.05), -0.17 - q.y);
	ink(c, vec3(0.10), gown - 0.007, w);
	ink(c, vec3(0.92), gown, w);
	wash(c, vec3(0.62), max(gown, -q.y - 0.140), w, 0.0);
	vec2 h = q - vec2(0.004, 0.115);
	ink(c, vec3(0.10), disc(h, 0.077), w);
	ink(c, vec3(0.94), disc(h, 0.070), w);
	ink(c, vec3(0.30), max(disc(h, 0.071), -max(disc(h - vec2(0.030, -0.022), 0.066), -0.2)), w);
	ink(c, vec3(0.06), oval(h - vec2(0.020, -0.006), vec2(0.007, 0.013)), w);
	ink(c, vec3(0.06), oval(h - vec2(0.050, -0.006), vec2(0.006, 0.013)), w);
	ink(c, vec3(0.06), stick(h, vec2(0.026, -0.040), vec2(0.046, seen > 0.5 ? -0.046 : -0.038), 0.0035), w);
	ink(c, vec3(0.10), abs(oval(h - vec2(-0.004, 0.110), vec2(0.056, 0.016))) - 0.012, w);
	ink(c, vec3(1.0), abs(oval(h - vec2(-0.004, 0.110), vec2(0.056, 0.016))) - 0.006, w);
	vec2 l = q - vec2(0.140, -0.02);
	ink(c, vec3(0.10), stick(q, vec2(0.02, 0.0), vec2(0.135, 0.025), 0.014), w);
	ink(c, vec3(0.92), stick(q, vec2(0.02, 0.0), vec2(0.135, 0.025), 0.008), w);
	c += vec3(0.30) * exp(-length(l - vec2(0.05, -0.02)) * 7.0);
	ink(c, vec3(0.10), box(l - vec2(0.0, -0.035), vec2(0.026, 0.034), 0.006), w);
	ink(c, vec3(1.0), box(l - vec2(0.0, -0.035), vec2(0.018, 0.026), 0.004), w);
	// a mark over the barrel's head when it has got away with it
	ink(c, vec3(0.05), min(stick(p - vec2(x + 0.03, 0.30), vec2(0.0), vec2(0.01, 0.055), 0.011), disc(p - vec2(x + 0.026, 0.272), 0.012)) + (seen > 0.5 ? 0.0 : 9.0), w);
	// the film: a flicker, dust, a rolled-off edge
	float f24 = floor(t * 14.0);
	c *= 0.94 + 0.05 * hash2(vec2(f24, 3.0));
	c += 0.05 * (hash2(p * 260.0 + f24 * 7.0) - 0.5) * (1.0 - smoothstep(0.002, 0.006, w));
	vec2 speck = p - vec2(1.3 * hash2(vec2(f24, 5.0)) - 0.65, hash2(vec2(f24, 6.0)) - 0.5);
	wash(c, vec3(0.05), oval(speck, vec2(0.006, 0.011)), w, step(0.5, hash2(vec2(f24, 9.0))));
	return clamp(c, 0.0, 1.0) * vec3(0.90, 0.94, 1.0);
}

// ---- 2: the old computer starts up, forever
float typed(vec2 p, float row, float t, uvec4 s, int n, float w) {
	int out_now = int(clamp((t - row * 1.05) * 24.0, 0.0, float(n)));
	return say(p - vec2(-0.545, 0.280 - row * 0.100), 0.057, s, out_now, w);
}
vec3 terminal(vec2 p, float t, float w) {
	float s = mod(t, 15.0);
	float a = says(p - vec2(-0.155, 0.413), 0.066, T[HALO/OS 7.77], w);
	a = max(a, typed(p, 0.0, s, T[MEMORY ...... 666K], w));
	a = max(a, typed(p, 1.0, s, T[HALOS ......... OK], w));
	a = max(a, typed(p, 2.0, s, T[HORNS ......... OK], w));
	a = max(a, typed(p, 3.0, s, T[CONSCIENCE ... N/A], w));
	a = max(a, typed(p, 5.0, s, T[> HIDE], w));
	a = max(a, typed(p, 6.0, s, T[COUNTING TO 100...], w));
	a = max(a, typed(p, 7.0, s, T[READY OR NOT!], w));
	float row = clamp(floor(s / 1.05), 0.0, 7.0);
	a = max(a, clamp(0.5 - box(p - vec2(-0.530 + (row == 7.0 ? 0.76 : -0.0), 0.308 - row * 0.100), vec2(0.0225, 0.028), 0.0) / w, 0.0, 1.0) * step(0.5, fract(t * 1.7)) * (row == 7.0 || row == 4.0 ? 1.0 : 0.0));
	a = max(a, clamp(0.5 - (abs(p.y - 0.368) - 0.0025) / w, 0.0, 1.0) * step(abs(p.x), 0.55) * 0.7);
	return vec3(1.0, 0.58, 0.12) * (a * 0.95 + 0.035) + vec3(0.16, 0.08, 0.01) * exp(-abs(fract(p.y * 0.5 - t * 0.09) - 0.5) * 9.0) * 0.35;
}

// ---- 3: a desktop: a window with the week's souls in it, a chat, a row of little pictures
vec3 desktop(vec2 p, float t, float w) {
	vec3 c = mix(vec3(0.98, 0.62, 0.38), vec3(0.24, 0.36, 0.76), smoothstep(-0.45, 0.45, p.y + 0.10 * p.x));
	float puffs = noise2(p * vec2(3.2, 7.0) + vec2(t * 0.03, 0.0)) * 0.6 + noise2(p * vec2(7.0, 15.0) + vec2(t * 0.045, 5.0)) * 0.4;
	c = mix(c, vec3(1.0, 0.90, 0.86), 0.65 * smoothstep(0.45, 0.80, puffs - p.y * 0.35));
	ink(c, vec3(0.30, 0.13, 0.26), p.y + 0.30 - 0.05 * sin(p.x * 5.0 + 1.0) - 0.03 * noise2(vec2(p.x * 14.0, 1.0)), w);
	// the souls
	vec2 q = p - vec2(-0.27, 0.075);
	wash(c, vec3(0.08, 0.05, 0.15), box(q - vec2(0.008, -0.014), vec2(0.425, 0.315), 0.02), w * 12.0, 0.45);
	ink(c, vec3(0.97, 0.97, 0.985), box(q, vec2(0.42, 0.31), 0.018), w);
	ink(c, vec3(0.20, 0.19, 0.30), max(box(q, vec2(0.42, 0.31), 0.018), 0.245 - q.y), w);
	ink(c, GOLD, disc(q - vec2(-0.385, 0.278), 0.011), w);
	ink(c, EMBER, disc(q - vec2(-0.352, 0.278), 0.011), w);
	c = mix(c, vec3(1.0), says(q - vec2(0.02, 0.278), 0.034, T[SOULS THIS WEEK], w));
	for (int i = 0; i < 7; i++) {
		float x = -0.335 + 0.108 * float(i);
		float up = 0.11 + 0.095 * hash2(vec2(float(i), 2.0)) + 0.018 * sin(t * 0.9 + float(i) * 1.7);
		float dn = 0.07 + 0.13 * hash2(vec2(float(i), 8.0)) + 0.020 * sin(t * 1.1 + float(i) * 2.3);
		ink(c, vec3(0.93, 0.66, 0.16), box(q - vec2(x - 0.020, -0.225 + up), vec2(0.018, up), 0.004), w);
		ink(c, vec3(0.83, 0.20, 0.14), box(q - vec2(x + 0.022, -0.225 + dn), vec2(0.018, dn), 0.004), w);
	}
	ink(c, vec3(0.30, 0.30, 0.38), abs(q.y + 0.227) - 0.002 + step(0.385, abs(q.x)), w);
	c = mix(c, vec3(0.32, 0.32, 0.40), says(q - vec2(0.0, -0.268), 0.028, T[S M T W T F S], w));
	// the chat: two old friends
	q = p - vec2(0.485, 0.02);
	wash(c, vec3(0.08, 0.05, 0.15), box(q - vec2(0.008, -0.014), vec2(0.265, 0.335), 0.02), w * 12.0, 0.45);
	ink(c, vec3(0.13, 0.12, 0.19), box(q, vec2(0.26, 0.33), 0.018), w);
	float s = mod(t, 12.0);
	vec2 b = q - vec2(-0.045, 0.225);
	ink(c, vec3(0.96, 0.78, 0.34), box(b, vec2(0.19, 0.045), 0.022), w);
	c = mix(c, vec3(0.16, 0.10, 0.04), says(b, 0.036, T[FOUND U?], w));
	if (s > 2.0) {
		b = q - vec2(0.075, 0.105);
		ink(c, vec3(0.80, 0.20, 0.15), box(b, vec2(0.155, 0.045), 0.022), w);
		c = mix(c, vec3(1.0), says(b, 0.036, T[NOPE], w));
	}
	if (s > 4.5) {
		b = q - vec2(-0.035, -0.015);
		ink(c, vec3(0.96, 0.78, 0.34), box(b, vec2(0.20, 0.045), 0.022), w);
		c = mix(c, vec3(0.16, 0.10, 0.04), says(b, 0.036, T[A LAMP??], w));
	}
	if (s > 6.5) {
		b = q - vec2(0.135, -0.135);
		ink(c, vec3(0.80, 0.20, 0.15), box(b, vec2(0.095, 0.045), 0.022), w);
		for (int i = 0; i < 3; i++) {
			ink(c, vec3(1.0), disc(b - vec2(-0.034 + 0.034 * float(i), 0.010 * max(0.0, sin(t * 6.0 - float(i)))), 0.010), w);
		}
	}
	ink(c, vec3(0.24, 0.23, 0.32), box(q - vec2(0.0, -0.275), vec2(0.225, 0.028), 0.028), w);
	// what lies along the foot
	q = p - vec2(0.0, -0.425);
	wash(c, vec3(0.92, 0.90, 0.98), box(q, vec2(0.275, 0.052), 0.026), w, 0.55);
	for (int i = 0; i < 5; i++) {
		vec2 e = q - vec2(-0.206 + 0.103 * float(i), 0.012 * bump01(0.0, 0.16, fract(t * 0.21 - float(i) * 0.03)));
		vec3 bg = i == 0 ? vec3(0.18, 0.40, 0.82) : (i == 1 ? vec3(0.62, 0.12, 0.12) : (i == 2 ? vec3(0.16, 0.15, 0.22) : (i == 3 ? vec3(0.36, 0.66, 0.92) : vec3(0.95, 0.93, 0.88))));
		ink(c, bg, box(e, vec2(0.038), 0.011), w);
		if (i == 0) { ink(c, GOLD, abs(oval(e, vec2(0.024, 0.010))) - 0.0045, w); }
		if (i == 1) { ink(c, vec3(1.0, 0.85, 0.70), horn(vec2(abs(e.x) - 0.007, e.y + 0.019), 0.038), w); }
		if (i == 2) { ink(c, vec3(0.55, 0.95, 0.60), stick(e, vec2(-0.020, 0.010), vec2(-0.008, 0.0), 0.004), w); ink(c, vec3(0.55, 0.95, 0.60), stick(e, vec2(-0.008, 0.0), vec2(-0.020, -0.010), 0.004), w); }
		if (i == 3) { ink(c, vec3(1.0), cloud((e + vec2(0.0, 0.007)) * 3.6) / 3.6, w); }
		if (i == 4) { ink(c, vec3(0.62, 0.40, 0.22), max(abs(e.x) - 0.017 + 12.0 * e.y * e.y, abs(e.y) - 0.023), w); ink(c, vec3(0.30, 0.26, 0.24), max(abs(e.x) - 0.017 + 12.0 * e.y * e.y, abs(abs(e.y) - 0.012) - 0.002), w); }
	}
	return c;
}

// ---- 4: a telephone: locked, and when it rings, guess who
vec3 telephone(vec2 p, float t, float w) {
	vec3 c = mix(vec3(0.99, 0.56, 0.30), vec3(0.17, 0.12, 0.38), smoothstep(-0.32, 0.40, p.y));
	if (call < 0.5) {
		c = mix(c, vec3(1.0, 0.86, 0.60), 0.8 * exp(-length(p - vec2(0.05, -0.16)) * 7.0));
		ink(c, vec3(1.0, 0.90, 0.66), disc(p - vec2(0.05, -0.16), 0.052), w);
		ink(c, vec3(1.0, 0.84, 0.42), abs(oval(p - vec2(0.05, -0.075), vec2(0.066, 0.017))) - 0.0055, w);
		ink(c, vec3(0.56, 0.22, 0.32), p.y + 0.225 - 0.035 * sin(p.x * 11.0 + 0.6), w);
		ink(c, vec3(0.34, 0.13, 0.27), p.y + 0.300 - 0.030 * sin(p.x * 15.0 + 3.0), w);
		ink(c, vec3(0.17, 0.07, 0.18), p.y + 0.385 - 0.024 * sin(p.x * 9.0 + 5.0), w);
		c = mix(c, vec3(1.0), says(p - vec2(0.0, 0.285), 0.118, T[6:66], w));
		c = mix(c, vec3(1.0, 0.94, 0.88), says(p - vec2(0.0, 0.195), 0.026, T[FRIDAY THE 13TH], w));
		wash(c, vec3(1.0), box(p - vec2(0.0, 0.055), vec2(0.205, 0.042), 0.016), w, 0.24);
		ink(c, EMBER, box(p - vec2(-0.167, 0.055), vec2(0.024), 0.008), w);
		ink(c, vec3(1.0, 0.90, 0.80), horn(vec2(abs(p.x + 0.167) - 0.004, p.y - 0.043), 0.024), w);
		c = mix(c, vec3(1.0), say(p - vec2(-0.130, 0.061), 0.018, T[LUCY], w));
		c = mix(c, vec3(1.0, 0.95, 0.92), say(p - vec2(-0.130, 0.034), 0.016, T[WHERE ARE YOU?], w));
		wash(c, vec3(1.0), box(p - vec2(0.0, -0.462), vec2(0.085, 0.0045), 0.0045), w, 0.9);
		return c;
	}
	c = mix(vec3(0.10, 0.05, 0.13), vec3(0.34, 0.07, 0.10), smoothstep(0.45, -0.45, p.y));
	c = mix(c, vec3(1.0), says(p - vec2(0.0, 0.355), 0.036, T[DOWNSTAIRS], w));
	c = mix(c, vec3(0.95, 0.72, 0.62) * (0.7 + 0.3 * sin(t * 5.0)), says(p - vec2(0.0, 0.297), 0.024, T[IS CALLING...], w));
	vec2 q = p - vec2(0.0, 0.055);
	for (int i = 0; i < 3; i++) {
		float k = fract(t * 0.7 + float(i) / 3.0);
		wash(c, vec3(1.0, 0.42, 0.22), abs(disc(q, 0.105 + 0.10 * k)) - 0.0045, w, 0.75 * (1.0 - k));
	}
	ink(c, vec3(0.98, 0.72, 0.36), disc(q, 0.104), w);
	ink(c, vec3(0.34, 0.09, 0.09), min(horn(vec2(abs(q.x) - 0.030, q.y - 0.020), 0.062), 9.0), w);
	ink(c, vec3(0.80, 0.19, 0.13), oval(q - vec2(0.0, -0.016), vec2(0.052, 0.056)), w);
	ink(c, vec3(0.12, 0.03, 0.03), oval(vec2(abs(q.x) - 0.020, q.y + 0.006), vec2(0.007, 0.010)), w);
	ink(c, vec3(0.12, 0.03, 0.03), max(abs(disc(q - vec2(0.0, -0.022), 0.024)) - 0.0035, q.y + 0.030), w);
	ink(c, vec3(0.24, 0.06, 0.06), stick(vec2(abs(q.x), q.y), vec2(0.010, 0.014), vec2(0.030, 0.022), 0.0035), w);
	for (int i = 0; i < 2; i++) {
		float side = i == 0 ? -1.0 : 1.0;
		vec2 b = p - vec2(side * 0.115, -0.315);
		float hop = i == 1 ? 0.010 * max(0.0, sin(t * 9.0)) : 0.0;
		b.y -= hop;
		ink(c, i == 0 ? vec3(0.85, 0.14, 0.12) : vec3(0.18, 0.68, 0.30), disc(b, 0.056), w);
		vec2 e = turned(b, i == 0 ? 0.0 : -2.2);
		e.y += i == 0 ? 0.006 : 0.0;
		float hand = max(abs(disc(e + vec2(0.0, 0.030), 0.038)) - 0.0075, -e.y - 0.004);
		hand = min(hand, box(vec2(abs(e.x) - 0.031, e.y + 0.003), vec2(0.0095, 0.0085), 0.003));
		ink(c, vec3(1.0), hand, w);
	}
	c = mix(c, vec3(0.92, 0.84, 0.82), says(p - vec2(-0.115, -0.398), 0.019, T[NOT NOW], w));
	c = mix(c, vec3(0.92, 0.84, 0.82), says(p - vec2(0.115, -0.398), 0.019, T[UH-OH], w));
	return c;
}

// ---- 5: an arcade machine nobody plays: an angel flies over and smites the furniture, now and then the right piece
void furniture(inout vec3 c, vec2 q, int what, float bob, float w) {
	q.y -= bob;
	if (what == 0) {
		float d = max(abs(q.x) - 0.045 + 6.0 * (q.y - 0.055) * (q.y - 0.055), abs(q.y - 0.055) - 0.055);
		ink(c, vec3(0.80, 0.46, 0.18), d, w);
		ink(c, vec3(0.45, 0.24, 0.12), max(d, abs(abs(q.y - 0.055) - 0.030) - 0.007), w);
	} else if (what == 1) {
		ink(c, vec3(0.88, 0.62, 0.26), box(q - vec2(0.0, 0.045), vec2(0.045), 0.0), w);
		ink(c, vec3(0.52, 0.32, 0.12), min(abs(box(q - vec2(0.0, 0.045), vec2(0.038), 0.0)) - 0.004, max(abs(q.x - q.y + 0.045) - 0.006, box(q - vec2(0.0, 0.045), vec2(0.038), 0.0))), w);
	} else if (what == 2) {
		ink(c, vec3(0.30, 0.72, 0.42), min(oval(q - vec2(0.0, 0.085), vec2(0.026, 0.042)), min(oval(turned(q - vec2(0.022, 0.070), 0.8), vec2(0.014, 0.032)), oval(turned(q - vec2(-0.022, 0.070), -0.8), vec2(0.014, 0.032)))), w);
		ink(c, vec3(0.92, 0.36, 0.22), max(abs(q.x) - 0.026 - 0.25 * q.y, abs(q.y - 0.024) - 0.024), w);
	} else {
		ink(c, vec3(0.75, 0.75, 0.85), min(box(q - vec2(0.0, 0.040), vec2(0.004, 0.040), 0.0), box(q - vec2(0.0, 0.004), vec2(0.026, 0.004), 0.0)), w);
		ink(c, vec3(1.0, 0.90, 0.50), max(abs(q.x) - 0.040 + 0.45 * (q.y - 0.072), abs(q.y - 0.092) - 0.020), w);
	}
}
vec3 arcade(vec2 p, float t, float w) {
	vec3 c = mix(vec3(0.02, 0.01, 0.07), vec3(0.11, 0.02, 0.15), smoothstep(0.5, -0.5, p.y));
	for (int i = 0; i < 2; i++) {      // (stars going by at two speeds)
		vec2 q = p * (18.0 + 9.0 * float(i)) + vec2(t * (0.8 + 0.7 * float(i)), 0.0);
		vec2 id = floor(q);
		c += vec3(0.42, 0.44, 0.66) * step(0.955, hash2(id + 40.0 * float(i))) * step(max(abs(fract(q.x) - 0.5), abs(fract(q.y) - 0.5)), 0.13) * (1.0 - smoothstep(0.006, 0.016, w));
	}
	c = mix(c, vec3(1.0), say(p - vec2(-0.565, 0.425), 0.036, T[1UP 001300], w));
	c = mix(c, EMBER, say(p - vec2(0.165, 0.425), 0.036, T[TOP 666000], w));
	vec3 title = mix(GOLD, EMBER, smoothstep(-0.03, 0.03, 0.300 - p.y + 0.02 * sin(t * 3.0 + p.x * 9.0)));
	c = mix(c, vec3(0.35, 0.05, 0.10), says(p - vec2(0.008, 0.288), 0.094, T[HIDE & SMITE], w));
	c = mix(c, title, says(p - vec2(0.0, 0.298), 0.094, T[HIDE & SMITE], w));
	// two shelves of furniture. One of the pieces has horns, every few seconds another one
	float T0 = 4.0;
	float turn = floor(t / T0);
	float k = fract(t / T0);
	int who = int(floor(hash2(vec2(turn, 12.0)) * 6.999));
	vec2 target = vec2(0.0);
	for (int i = 0; i < 7; i++) {
		vec2 at = i < 4 ? vec2(-0.435 + 0.29 * float(i), -0.355) : vec2(-0.29 + 0.29 * float(i - 4), -0.135);
		bool is = i == who;
		if (is) { target = at; }
		float hit = is ? smoothstep(0.60, 0.64, k) : 0.0;
		float bob = is ? 0.016 * step(0.0, sin(t * 11.0)) * (1.0 - hit) : 0.0;
		if (is) {
			ink(c, vec3(0.95, 0.16, 0.12), horn(vec2(abs(p.x - at.x) - 0.014, p.y - at.y - 0.098 - bob), 0.050) + 9.0 * step(0.5, hit), w);
		}
		if (hit < 0.5) {
			int what = i - (i / 4) * 4;
			furniture(c, p - at, i > 3 ? what + 1 : what, bob, w);
		} else {      // (gone up in stars)
			float o = (k - 0.62) / 0.38;
			for (int j = 0; j < 6; j++) {
				float a = float(j) * 1.0472 + 0.4;
				vec2 q = p - at - vec2(0.0, 0.05) - vec2(cos(a), sin(a)) * 0.14 * sqrt(max(o, 0.0));
				wash(c, j - (j / 2) * 2 == 0 ? GOLD : EMBER, min(box(q, vec2(0.016, 0.005), 0.0), box(q, vec2(0.005, 0.016), 0.0)), w, 1.0 - o);
			}
			c = mix(c, vec3(1.0), says(p - at - vec2(0.0, 0.06 + 0.06 * o), 0.040, T[+100], w) * (1.0 - o * o));
		}
	}
	for (int i = 0; i < 2; i++) {
		vec2 q = p - vec2(0.0, i == 0 ? -0.375 : -0.155);
		float half_w = i == 0 ? 0.60 : 0.42;
		ink(c, vec3(0.42, 0.18, 0.62), box(q, vec2(half_w, 0.018), 0.0), w);
		ink(c, vec3(0.80, 0.46, 0.96), box(q - vec2(0.0, 0.014), vec2(half_w, 0.004), 0.0), w);
		wash(c, vec3(0.18, 0.06, 0.32), max(box(q, vec2(half_w, 0.018), 0.0), abs(fract(q.x * 14.0) - 0.5) - 0.06), w * 8.0, 0.8);
	}
	// the angel flies to it, and drops one
	vec2 from = vec2(0.50 * sin((turn * T0) * 0.9), 0.135);
	vec2 to = vec2(target.x, 0.135);
	vec2 at = mix(from, to, smoothstep(0.0, 0.46, k));
	at = mix(at, vec2(0.50 * sin((turn + 1.0) * T0 * 0.9), 0.135), smoothstep(0.66, 1.0, k));
	at.y += 0.012 * sin(t * 5.0);
	vec2 q = p - at;
	float flap = 0.35 * sin(t * 12.0);
	vec2 wg = turned(vec2(abs(q.x) - 0.018, q.y - 0.004), 0.35 + flap);
	ink(c, vec3(0.72, 0.86, 1.0), oval(wg - vec2(0.036, 0.0), vec2(0.040, 0.015)), w);
	ink(c, vec3(1.0), max(abs(q.x) - 0.016 + 0.30 * q.y, abs(q.y + 0.012) - 0.032), w);
	ink(c, vec3(1.0, 0.80, 0.62), disc(q - vec2(0.0, 0.034), 0.018), w);
	ink(c, GOLD, abs(oval(q - vec2(0.0, 0.066), vec2(0.022, 0.007))) - 0.004, w);
	float drop = clamp((k - 0.48) / 0.13, 0.0, 1.0);
	if (k > 0.48 && k < 0.62) {
		vec2 b = p - vec2(target.x, mix(at.y - 0.05, target.y + 0.06, drop));
		ink(c, vec3(1.0, 0.95, 0.60), min(stick(b, vec2(0.010, 0.045), vec2(-0.010, 0.012), 0.006), min(stick(b, vec2(-0.010, 0.012), vec2(0.010, 0.006), 0.006), stick(b, vec2(0.010, 0.006), vec2(-0.008, -0.035), 0.006))), w);
	}
	c = mix(c, vec3(1.0, 0.92, 0.40), says(p - vec2(0.0, -0.447), 0.048, T[INSERT SOUL], w) * step(0.35, fract(t * 0.9)));
	return c;
}

vec3 picture(vec2 p, float t, float w) {
	if (program == 0) { return saver(p, t, w); }
	if (program == 1) { return cartoon(p, t, w); }
	if (program == 2) { return terminal(p, t, w); }
	if (program == 3) { return desktop(p, t, w); }
	if (program == 4) { return telephone(p, t, w); }
	return arcade(p, t, w);
}
"""
