# Circuit halo, try A (work in progress, not chosen yet: theo_angel_halo.gd TRY): a ring of circuit board with a chunky snake of light
# playing its game on it. It hunts the gold data chips, grows with every one, until it goes all the way round, takes the gold tip of
# its own tail for one more chip and bites it: the ring closes, blazes up gold as one whole halo, pops from the tail on, and a small
# new snake sets off. The whole game is written down in MOVES and played from TIME in the shader, so every screen shows the same.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")

const R := 0.166               # the middle lane's radius
const COLS := 44               # cells round the ring, three lanes of them on a slope falling outward
const CELL := 0.0237
const SLOPE := 0.36
const BASE := 4                # how long it starts out
# F a cell onward, U a lane inward, D a lane outward, * a chip lay there
const MOVES := "FFFFFDFF*FFFUUFF*FFFFFDFF*FFFFDFFF*FFFFFUFFF*FFFFUFFFF*FFFFDFFFF*FFFFDFFFF*FFFFUFFFF*FFFFFFFFF"

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("CircuitHalo", hull, 0.095, -0.12)
	var g := game()
	C.put(h[1], "Board", _board(), C.mat("circuit_snake_board", _numbers(g) + PLACE + BOARD))
	C.put(h[1], "Snake", _snake(g), C.mat("circuit_snake", _numbers(g) + PLACE + SNAKE)).extra_cull_margin = 0.2
	(h[0] as Node3D).set_meta("card_lift", 0.8)
	return h[0]


# The game: every cell its head visits, the steps it eats at, how much each chip adds, and how long it is when it bites.
static func game() -> Dictionary:
	var cells := [Vector2(0, 1)]
	var eats := []
	for ch in MOVES:
		if ch == "*":
			eats.append(cells.size() - 1)
		else:
			cells.append((cells[-1] as Vector2) + {"F": Vector2(1, 0), "U": Vector2(0, -1), "D": Vector2(0, 1)}[ch])
	var last := cells.size() - 1
	var was := last - 1
	while fposmod((cells[last] as Vector2).x - (cells[was] as Vector2).x, COLS) > 0.5 or (cells[last] as Vector2).y != (cells[was] as Vector2).y:
		was -= 1
	var need := last - was - BASE
	var adds := []
	for i in eats.size():
		adds.append(need / eats.size() + (1 if i < need % eats.size() else 0))
	return {"cells": cells, "eats": eats, "adds": adds, "long": last - was}


static func _numbers(g: Dictionary) -> String:
	var n: int = g["cells"].size()
	var e: int = g["eats"].size()
	return "const int STEPS = %d;\nconst vec2 PATH[%d] = vec2[](%s);\nconst int CHIPS = %d;\nconst float EATS[%d] = float[](%s);\nconst float ADDS[%d] = float[](%s);\nconst float LONG = %.1f;\n" % [
			n - 1, n, ", ".join(g["cells"].map(func(c): return "vec2(%.1f, %.1f)" % [c.x, c.y])), e, e,
			", ".join(g["eats"].map(func(x): return "%.1f" % x)), e, ", ".join(g["adds"].map(func(x): return "%.1f" % x)), float(g["long"])] \
			+ "const float R = %.4f;\nconst float COLS = %.1f;\nconst float CELL = %.4f;\nconst float SLOPE = %.3f;\nconst float BASE = %.1f;\n" % [R, COLS, CELL, SLOPE, BASE]


# The board: a sloping band, its lanes on top, a gold bead along both edges. UV2: x cells round, y lanes across (-0.5 .. 2.5).
static func _board() -> ArrayMesh:
	if not _cache.has("board"):
		var b = C.bag()
		var sec := [[-0.72, -0.25], [-0.72, 0.0], [-0.62, 0.12], [-0.5, 0.0], [2.5, 0.0], [2.58, 0.12], [2.85, 0.0], [2.85, -0.25], [-0.72, -0.25]]
		var n := 88
		for k in sec.size() - 1:
			var rows := []
			var u2 := []
			for s: Array in [sec[k], sec[k + 1]]:
				var row := []
				var ur := []
				for j in n + 1:
					row.append(at(float(j) * COLS / n, float(s[0]), float(s[1]) * CELL))
					ur.append(Vector2(float(j) * COLS / n, float(s[0])))
				rows.append(row)
				u2.append(ur)
			b.group()
			b.paint(Color.WHITE, 0.0 if k == 3 else 1.0)
			var mid: float = (float(sec[k][0]) + float(sec[k + 1][0])) * 0.5
			var dx: float = float(sec[k + 1][0]) - float(sec[k][0])
			var dy: float = float(sec[k + 1][1]) - float(sec[k][1])
			b.grid(rows, func(p: Vector3) -> Vector3:
				var ph := atan2(p.z, p.x)
				return (C.radial(ph) * cos(SLOPE) - Vector3(0, sin(SLOPE), 0)) * -dy + (C.radial(ph) * sin(SLOPE) + Vector3(0, cos(SLOPE), 0)) * dx, false, [], u2)
		_cache["board"] = b.commit_rigid()
	return _cache["board"]


static func at(col: float, lane: float, up: float) -> Vector3:
	var a := TAU * col / COLS
	var o := C.radial(a)
	return o * (R + (lane - 1.0) * CELL * cos(SLOPE) + up * sin(SLOPE)) + Vector3(0, -(lane - 1.0) * CELL * sin(SLOPE) + up * cos(SLOPE), 0)


# The snake's blocks and the chips, all built at the origin (x onward, y up off the board, z inward) and put in place by the
# shader. UV2.x which block (0 the head) or chip.
static func _snake(g: Dictionary) -> ArrayMesh:
	if not _cache.has("snake"):
		var b = C.bag()
		var put := func(part: float, i: int, c: Vector3, size: Vector3, bev: float, col := Color.WHITE) -> void:
			var from: int = b.v.size()
			b.paint(col, part)
			Q.box(b, Transform3D(Basis(), c * CELL), size * CELL, bev * CELL, true)
			for k in range(from, b.v.size()):
				b.uv2[k] = Vector2(i, 0)
		# the head: a lower jaw, an upper one that opens (part 1), two big eyes on it (2) with pupils (3)
		put.call(0.0, 0, Vector3(0.02, -0.28, 0), Vector3(1.5, 0.46, 1.44), 0.1)
		put.call(1.0, 0, Vector3(0.02, 0.26, 0), Vector3(1.56, 0.72, 1.5), 0.12)
		for s: float in [-1.0, 1.0]:
			put.call(2.0, 0, Vector3(0.1, 0.86, s * 0.46), Vector3(0.74, 0.8, 0.68), 0.09)
			put.call(3.0, 0, Vector3(0.36, 0.9, s * 0.5), Vector3(0.32, 0.5, 0.7), 0.04)
		for i in range(1, int(g["long"])):
			put.call(0.0, i, Vector3.ZERO, Vector3(0.9, 1.0, 1.0), 0.1)
		for i in g["eats"].size():
			put.call(4.0, i, Vector3.ZERO, Vector3(0.88, 0.88, 0.88), 0.1)
		_cache["snake"] = b.commit_rigid()
	return _cache["snake"]


# What both shaders know of the game. The round: born, STEPS steps at RATE a second, the bite at BITE, dazed, ablaze, popped, gone.
const PLACE := """
uniform float clk = -1.0;       // (a tool can hold the clock still)
const float ROUND = 15.0;
const float BORN = 0.5;
const float RATE = 8.6;
const float BITE = BORN + (float(STEPS) - 0.45) / RATE;
const float BLAZE = BITE + 0.75;
const float POPS = BLAZE + 1.7;
const float GONE = POPS + 1.25;
float now() { return clk < 0.0 ? mod(TIME, ROUND) : clk; }
// how many steps have been made (whole: standing in a cell)
float steps(float t) { return clamp((min(t, BITE) - BORN) * RATE, 0.0, float(STEPS)) ; }
float long_(float s) {
	float l = BASE;
	for (int j = 0; j < CHIPS; j++) { l += clamp(s - EATS[j], 0.0, ADDS[j]); }
	return min(l, LONG);
}
vec2 cell(float s) { return PATH[clamp(int(s + 0.5), 0, STEPS)]; }
// where the block i places behind the head is, the head having made s steps: a quick move, then a moment's rest, as old games do
vec2 spot(float s, float i) {
	float w = floor(s);
	return mix(cell(w - i), cell(w + 1.0 - i), smoothstep(0.0, 0.7, s - w));
}
vec3 radial(float a) { return vec3(cos(a), 0.0, sin(a)); }
"""

const BOARD := """
varying flat vec3 st;           // the head's column and lane, how far the blaze has run round (0..1)
varying flat float dead;
void vertex() {
	rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb;
	float t = now();
	st = vec3(spot(steps(t), 0.0), smoothstep(BLAZE, BLAZE + 0.7, t) * (1.0 - smoothstep(POPS, GONE, t)));
	dead = t;
}
void fragment() {
	vec2 q = UV2;
	vec2 f = fract(vec2(q.x, q.y + 0.5)) - 0.5;
	vec2 id = floor(vec2(q.x, q.y + 0.5));
	float d = max(abs(f.x), abs(f.y));
	float fw = max(fwidth(q.x), fwidth(q.y));
	float near = clamp(1.4 - fw * 2.2, 0.0, 1.0);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	vec3 col = vec3(0.045, 0.17, 0.115);
	vec3 glow = vec3(0.0);
	float dx = abs(mod(q.x - st.x + 0.5 * COLS, COLS) - 0.5 * COLS);
	float lamp = exp(-dx * dx * 0.12) * step(BORN, dead) * step(dead, POPS);
	if (pt < 0.5) {
		// a pad in every cell, thin gold lines from one to the next, a drilled hole here and there
		float pad = smoothstep(0.40 + fw, 0.40 - fw, d);
		col = mix(col, vec3(0.075, 0.25, 0.17), pad * near);
		float k = rnd(ivec3(int(mod(id.x, COLS)), int(id.y), 3));
		float line = smoothstep(0.05 + fw, 0.05, abs(k < 0.5 ? f.x : f.y));
		col = mix(col, vec3(0.8, 0.58, 0.2), line * step(0.3, k) * step(k, 0.75) * near);
		float hole = length(f);
		col = mix(col, vec3(0.9, 0.68, 0.28), smoothstep(0.2 + fw, 0.2, hole) * step(0.62, k) * near);
		col = mix(col, vec3(0.02), smoothstep(0.1 + fw, 0.1, hole) * step(0.62, k) * near);
		glow = vec3(1.0, 0.16, 0.08) * lamp * 0.5;
		// ablaze: the light runs round from the bite both ways
		float run = smoothstep(st.z + 0.06, st.z, dx / (0.5 * COLS)) * step(0.001, st.z) * smoothstep(0.0, 0.2, st.z);
		glow += vec3(1.0, 0.62, 0.16) * run * 0.55;
	} else {
		// the edges: gold, the outer one cut into contact fingers
		float cut = q.y > 2.0 ? smoothstep(0.12 - fw, 0.12 + fw, abs(fract(q.x * 2.0) - 0.5) - 0.2) : 0.0;
		col = mix(gilt(rr), vec3(0.04, 0.15, 0.1), cut * near);
		glow = gilt(rr) * 0.12 + vec3(1.0, 0.3, 0.1) * lamp * 0.25 + vec3(1.0, 0.65, 0.2) * st.z * 0.5;
	}
	ALBEDO = lin(col);
	EMISSION = lin(col) * 0.12 + lin(glow);
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
}
"""

const SNAKE := """
varying flat vec4 st;           // x how gold it has turned, y how lit, z white for a blink, w its place along the snake (0..1)
void vertex() {
	rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb;
	float i = UV2.x;
	float t = now();
	float s = steps(t);
	vec3 v = VERTEX; vec3 n = NORMAL;
	vec2 at; float turn = 0.0; float size = 1.0; float up = 0.52;
	st = vec4(0.0, 1.0, 0.0, i / LONG);
	if (pt > 3.5) {
		// a chip: there from a while before it is eaten, turning over its cell
		int j = int(i + 0.5);
		at = cell(EATS[j]);
		float from = j < 2 ? 0.0 : EATS[j - 2] + 1.5;
		size = smoothstep(from, from + 1.5, s) * step(BORN * 0.5, t) * (1.0 - smoothstep(EATS[j] - 0.62, EATS[j] - 0.3, s));
		size *= 1.0 + 0.16 * sin(TIME * 7.0 + i * 2.0);
		up = 1.0 + 0.14 * sin(TIME * 5.0 + i);
		float a = TIME * 3.0 + i;
		mat2 m = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071));
		v.xy = m * v.xy; n.xy = m * n.xy;
		m = mat2(vec2(0.8165, 0.5774), vec2(-0.5774, 0.8165));
		v.zy = m * v.zy; n.zy = m * n.zy;
		spin(v, n, a);
		st.x = 1.0;
	} else {
		at = spot(s, i);
		float l = long_(s);
		float shown = step(i, l - 0.5);
		// the lump of every chip it has swallowed runs down it
		for (int j = 0; j < CHIPS; j++) {
			float d = i - (s - EATS[j]) * 1.7;
			size += 0.42 * exp(-d * d * 0.7) * step(EATS[j], s);
		}
		if (i > 0.5) {
			// thinner toward the tail; the very tip shines like a chip (that is what it falls for)
			size *= mix(1.0, 0.74, smoothstep(l - 5.0, l - 0.5, i));
			float tip = step(l - 1.5, i);
			st.x = tip * smoothstep(8.0, 14.0, l);
			up += tip * 0.25 * max(sin(TIME * 9.0), 0.0) * smoothstep(12.0, 25.0, l);
		} else {
			float w = floor(s);
			vec2 was = cell(w) - cell(w - 1.0);
			vec2 is = cell(w + 1.0) - cell(w);
			float a0 = atan(-was.y, was.x);
			float a1 = atan(-is.y, is.x);
			turn = mix(a0, a1, smoothstep(0.0, 0.35, s - w));
			// the jaw drops as a chip comes near
			float hungry = 0.0;
			for (int j = 0; j < CHIPS; j++) { hungry = max(hungry, smoothstep(2.6, 1.2, EATS[j] - s) * step(s, EATS[j] - 0.25)); }
			hungry = max(hungry, smoothstep(BITE - 0.5, BITE - 0.25, t) * step(t, BITE - 0.02));
			if (pt > 0.5) {
				float a = 0.75 * hungry;
				vec2 h = vec2(-0.62, 0.0) * CELL;
				mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
				v.xy = m * (v.xy - h) + h;
				n.xy = m * n.xy;
			}
			if (pt > 1.5) {
				// it blinks; bitten, its eyes pop
				float shut = smoothstep(0.93, 0.97, sin(TIME * 2.1));
				float wide = smoothstep(BITE, BITE + 0.08, t) * 0.35;
				v.y = mix(0.6 * CELL, v.y, 1.0 - 0.85 * shut * (1.0 - step(BITE, t))) * (1.0 + wide);
			}
			up += 0.12 * abs(sin(s * 3.14159));
		}
		size *= shown * smoothstep(0.0, BORN, t);
		// the bite: it freezes, blinks white, turns gold from the bite on, and pops from its tail
		st.z = step(BITE, t) * step(t, BLAZE) * step(0.5, fract((t - BITE) * 5.4));
		float along = min(i, LONG - i) / (0.5 * LONG);
		float lit = smoothstep(along - 0.05, along + 0.05, (t - BLAZE) / 0.7);
		st.x = max(st.x, lit);
		st.y += 0.9 * lit;
		float wave = (t - BLAZE) * 9.0 - along * 6.0;
		up += lit * 0.5 * exp(-wave * wave * 0.25);
		float pop = (t - POPS - (1.0 - i / LONG) * 0.95) / 0.22;
		size *= 1.0 + 0.7 * smoothstep(0.0, 0.5, pop) - 1.7 * smoothstep(0.5, 1.0, pop);
		up += 1.6 * smoothstep(0.0, 1.0, pop);
	}
	float c = cos(turn); float sn = sin(turn);
	v.xz = mat2(vec2(c, sn), vec2(-sn, c)) * v.xz;
	n.xz = mat2(vec2(c, sn), vec2(-sn, c)) * n.xz;
	float a = at.x / COLS * TAU;
	vec3 o = radial(a);
	vec3 fw = vec3(-o.z, 0.0, o.x);
	vec3 nn = o * sin(SLOPE) + vec3(0.0, cos(SLOPE), 0.0);
	vec3 in_ = -(o * cos(SLOPE) - vec3(0.0, sin(SLOPE), 0.0));
	v *= max(size, 0.0);
	VERTEX = o * (R + (at.y - 1.0) * CELL * cos(SLOPE)) - vec3(0.0, (at.y - 1.0) * CELL * sin(SLOPE), 0.0) + nn * up * CELL + fw * v.x + nn * v.y + in_ * v.z;
	NORMAL = normalize(fw * n.x + nn * n.y + in_ * n.z);
}
void fragment() {
	float i = floor(UV2.x + 0.5);
	vec3 col = mix(vec3(0.98, 0.06, 0.05), vec3(1.0, 0.27, 0.1), mod(i, 2.0));
	if (pt > 0.5 || i < 0.5) { col = vec3(1.0, 0.1, 0.06); }
	float glow = 0.62;
	vec3 gold = mix(vec3(1.0, 0.72, 0.16), vec3(1.0, 0.86, 0.42), mod(i, 2.0));
	if (pt > 1.5 && pt < 2.5) { col = vec3(1.0); gold = vec3(1.0); glow = 0.6; }
	else if (pt > 2.5 && pt < 3.5) { col = vec3(0.03, 0.0, 0.02); gold = col; glow = 0.0; }
	else {
		col = mix(col, gold, st.x);
		glow *= st.y;
		if (pt > 3.5) { glow = 1.0; }
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		col = mix(col, vec3(1.0, 0.95, 0.8), 0.25 * pow(1.0 - face, 2.0) + 0.75 * st.z);
	}
	ALBEDO = lin(col) * 0.8;
	EMISSION = lin(col) * glow;
	ROUGHNESS = 0.35;
	SPECULAR = 0.4;
}
"""
