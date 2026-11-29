# Placeable effects (Ted, Nov 29: "fireflies that spawn around a firefly bush, or the particles that suck into
# an ender chest... sparkly areas where there is magic afoot, or shooting stars in the sky, or other fun
# animated, but not interactable things... fireworks, fireflies, sparkles, magical shit flying in the air, music
# notes... some that center around fire and demonic stuff, and some that are more 'holy' in nature").
#
# A map piece of type "effect":
#   "kind"    one of KINDS ("fireflies", "fireworks"...)
#   "scale"   how big the whole effect is, times normal (0.25 to 8)
#   "amount"  how many sparks, times normal (0.25 to 3)
#   "color"   optional: its own colours replaced by this one
#   pos, rot  where it starts and which way it points (the exhaust blows along its -z)
# Looks only: nothing to bump into, nothing to possess, the same on every screen. Its marker (a little star
# and its name) shows only in Creative, like a light's bulb.
#
# What it costs: one draw call and a few dozen two-triangle sprites each, moved entirely by the shader from
# the clock (no particle system: those draw from the game's shared random numbers and shift seeded test
# layouts, and no script runs per frame). Low graphics draws half as many sprites. A map takes up to
# MAX_PER_MAP of them (map_data.gd).
extends RefCounted


const MAX_PER_MAP := 150
const MIN_SIZE := 0.25
const MAX_SIZE := 8.0
const MIN_AMOUNT := 0.25
const MAX_AMOUNT := 3.0

# mode: 0 drifting about in a space, 1 rising, 2 falling, 3 drawn in to a point, 4 fireworks, 5 shooting stars,
#       6 blown out one way (exhaust)
# shape: 0 glowing dot, 1 four-point twinkle, 2 music note, 3 feather / leaf, 4 puff of smoke, 5 heart,
#        6 bubble, 7 streak
# n sprites; radius / height in metres; life in seconds; size of one sprite in metres; add: glows (added to
# what's behind it) instead of covering it. All first guesses.
const KINDS := {
	"sparkles": {"label": "Magic sparkles", "mode": 0, "shape": 1, "add": true, "n": 46, "radius": 2.2, "height": 2.6, "life": 1.6, "size": 0.2, "sway": 0.12,
			"a": Color(1.0, 1.0, 1.0), "b": Color(1.0, 0.85, 0.4), "glow": 2.6},
	"fireflies": {"label": "Fireflies", "mode": 0, "shape": 0, "add": true, "n": 36, "radius": 4.0, "height": 2.2, "life": 3.5, "size": 0.09, "sway": 1.0,
			"a": Color(0.75, 1.0, 0.3), "b": Color(1.0, 0.9, 0.35), "glow": 3.2},
	"swirl": {"label": "Magic swirl", "mode": 1, "shape": 0, "add": true, "n": 60, "radius": 1.1, "height": 3.6, "life": 3.4, "size": 0.09, "sway": 0.1, "spin": 1.6,
			"a": Color(0.7, 0.35, 1.0), "b": Color(0.35, 0.9, 1.0), "glow": 2.8},
	"drawn_in": {"label": "Magic drawn in", "mode": 3, "shape": 0, "add": true, "n": 54, "radius": 2.4, "height": 0.9, "life": 2.2, "size": 0.09, "spin": 0.7,
			"a": Color(0.75, 0.3, 1.0), "b": Color(1.0, 0.45, 0.85), "glow": 3.0},
	"holy_light": {"label": "Holy light", "mode": 2, "shape": 1, "add": true, "n": 40, "radius": 1.5, "height": 5.5, "life": 7.0, "size": 0.16, "sway": 0.25,
			"a": Color(1.0, 0.92, 0.6), "b": Color(1.0, 1.0, 0.95), "glow": 2.4},
	"feathers": {"label": "Falling feathers", "mode": 2, "shape": 3, "add": false, "n": 16, "radius": 3.0, "height": 6.0, "life": 9.0, "size": 0.3, "sway": 0.9, "tumble": 0.8,
			"a": Color(1.0, 1.0, 1.0, 0.95), "b": Color(0.9, 0.93, 1.0, 0.95), "glow": 1.0},
	"embers": {"label": "Embers", "mode": 1, "shape": 0, "add": true, "n": 44, "radius": 0.8, "height": 4.2, "life": 3.0, "size": 0.06, "sway": 0.6,
			"a": Color(1.0, 0.55, 0.1), "b": Color(1.0, 0.2, 0.05), "glow": 4.0},
	"brimstone": {"label": "Brimstone smoke", "mode": 1, "shape": 4, "add": false, "n": 22, "radius": 0.6, "height": 5.0, "life": 5.0, "size": 0.9, "sway": 0.5, "grow": 2.6,
			"a": Color(0.3, 0.05, 0.03, 0.55), "b": Color(0.1, 0.07, 0.07, 0.5), "glow": 1.0},
	"souls": {"label": "Lost souls", "mode": 1, "shape": 0, "add": true, "n": 12, "radius": 2.4, "height": 4.5, "life": 6.5, "size": 0.42, "sway": 0.7,
			"a": Color(0.55, 0.85, 1.0), "b": Color(0.8, 1.0, 0.92), "glow": 1.1},
	"notes": {"label": "Music notes", "mode": 1, "shape": 2, "add": false, "n": 9, "radius": 0.5, "height": 3.2, "life": 4.0, "size": 0.36, "sway": 0.55,
			"a": Color(1.0, 0.85, 0.3, 1.0), "b": Color(0.95, 0.4, 0.75, 1.0), "glow": 1.2},
	"hearts": {"label": "Hearts", "mode": 1, "shape": 5, "add": false, "n": 9, "radius": 0.5, "height": 3.0, "life": 4.0, "size": 0.3, "sway": 0.5,
			"a": Color(1.0, 0.25, 0.4, 1.0), "b": Color(1.0, 0.55, 0.7, 1.0), "glow": 1.3},
	"bubbles": {"label": "Bubbles", "mode": 1, "shape": 6, "add": true, "n": 16, "radius": 0.9, "height": 4.0, "life": 6.0, "size": 0.24, "sway": 0.6,
			"a": Color(0.7, 0.9, 1.0), "b": Color(0.95, 0.8, 1.0), "glow": 1.0},
	"leaves": {"label": "Falling leaves", "mode": 2, "shape": 3, "add": false, "n": 18, "radius": 4.0, "height": 6.0, "life": 8.0, "size": 0.22, "sway": 1.1, "tumble": 1.6,
			"a": Color(0.9, 0.5, 0.12, 1.0), "b": Color(0.75, 0.2, 0.1, 1.0), "glow": 1.0},
	"petals": {"label": "Falling petals", "mode": 2, "shape": 3, "add": false, "n": 22, "radius": 3.0, "height": 5.0, "life": 9.0, "size": 0.12, "sway": 1.0, "tumble": 2.0,
			"a": Color(1.0, 0.72, 0.82, 1.0), "b": Color(1.0, 0.93, 0.95, 1.0), "glow": 1.0},
	"smoke": {"label": "Smoke", "mode": 1, "shape": 4, "add": false, "n": 20, "radius": 0.3, "height": 5.5, "life": 5.5, "size": 0.7, "sway": 0.6, "grow": 3.2,
			"a": Color(0.42, 0.42, 0.44, 0.5), "b": Color(0.6, 0.6, 0.62, 0.4), "glow": 1.0},
	"steam": {"label": "Steam", "mode": 1, "shape": 4, "add": false, "n": 14, "radius": 0.25, "height": 2.2, "life": 2.6, "size": 0.4, "sway": 0.3, "grow": 2.6,
			"a": Color(1.0, 1.0, 1.0, 0.35), "b": Color(0.92, 0.95, 1.0, 0.3), "glow": 1.0},
	"exhaust": {"label": "Exhaust (turn it to aim)", "mode": 6, "shape": 4, "add": false, "n": 14, "radius": 1.7, "height": 0.6, "life": 1.6, "size": 0.2, "grow": 3.4,
			"a": Color(0.5, 0.5, 0.52, 0.45), "b": Color(0.7, 0.7, 0.72, 0.35), "glow": 1.0},
	"dust": {"label": "Dust in the light", "mode": 0, "shape": 0, "add": true, "n": 60, "radius": 3.0, "height": 3.0, "life": 9.0, "size": 0.035, "sway": 0.5,
			"a": Color(1.0, 0.95, 0.8), "b": Color(1.0, 1.0, 1.0), "glow": 0.9, "steady": 1.0},
	"fireworks": {"label": "Fireworks", "mode": 4, "shape": 0, "add": true, "n": 110, "radius": 14.0, "height": 30.0, "life": 3.4, "size": 0.6, "spread": 8.0,
			"a": Color(1.0, 1.0, 1.0), "b": Color(1.0, 1.0, 1.0), "glow": 5.0, "rainbow": 1.0, "far": true},
	"shooting_stars": {"label": "Shooting stars", "mode": 5, "shape": 7, "add": true, "n": 3, "radius": 130.0, "height": 95.0, "life": 9.0, "size": 1.1, "spread": 16.0,
			"a": Color(1.0, 1.0, 1.0), "b": Color(0.75, 0.88, 1.0), "glow": 4.0, "far": true},
}

const SHADER := """
shader_type spatial;
render_mode unshaded, BLEND, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;

uniform int mode = 0;
uniform int shape = 0;
uniform float radius = 3.0;
uniform float height = 3.0;
uniform float life = 4.0;
uniform float size = 0.1;
uniform float grow = 1.0;
uniform float sway = 0.3;
uniform float spin = 0.0;
uniform float tumble = 0.0;
uniform float spread = 6.0;
uniform float rainbow = 0.0;
uniform float steady = 0.0;
uniform float glow = 1.0;
uniform vec4 col_a : source_color = vec4(1.0);
uniform vec4 col_b : source_color = vec4(1.0);
varying vec2 uv;
varying float fade;
varying vec4 tint;
varying float turn;
varying float rnd;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
vec3 any_way(float a, float b) {
	float z = a * 2.0 - 1.0;
	float r = sqrt(max(0.0, 1.0 - z * z));
	return vec3(r * cos(b * 6.2831853), z, r * sin(b * 6.2831853));
}
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }

void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	// every one of these on a map keeps its own time, from where it stands (nothing to send, nothing to store)
	vec3 home = MODEL_MATRIX[3].xyz;
	float big = length(MODEL_MATRIX[0].xyz);
	float time = TIME + hash(dot(home, vec3(12.9898, 78.233, 37.719))) * 50.0;
	float age = fract(time / life * (0.8 + 0.4 * s.w) + s.z);
	vec3 p = vec3(0.0);
	vec3 lift = vec3(0.0);      // (in the world's own up, whichever way the piece is turned)
	vec3 along = vec3(0.0);     // a streak lies along this
	float a = 1.0;
	float sz = size * (0.7 + 0.6 * s.w) * sqrt(big);
	float pick = s.x;
	vec3 col = vec3(-1.0);
	if (mode == 0) {
		p = (s.xyz * 2.0 - 1.0) * vec3(radius, height * 0.5, radius);
		p.y += height * 0.5;
		p += vec3(sin(time * 0.6 + s.w * 40.0), sin(time * 0.45 + s.x * 30.0) * 0.6, cos(time * 0.5 + s.y * 50.0)) * sway;
		float blink = sin(time * 6.2831853 / life * (0.6 + 0.8 * s.w) + s.z * 30.0);
		a = mix(smoothstep(0.1, 0.85, blink), 0.6 + 0.4 * blink, steady);
	} else if (mode == 1) {
		float ang = s.x * 6.2831853 + age * spin * 6.2831853;
		float r = sqrt(s.y) * radius;
		p = vec3(cos(ang) * r, age * height, sin(ang) * r);
		p.xz += vec2(sin(time * 1.3 + s.w * 20.0), cos(time * 1.1 + s.x * 20.0)) * sway * age;
		a = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.6, 1.0, age));
		sz *= mix(1.0, grow, age);
		pick = s.y;
	} else if (mode == 2) {
		float ang = s.x * 6.2831853;
		float r = sqrt(s.y) * radius;
		p = vec3(cos(ang) * r, (1.0 - age) * height, sin(ang) * r);
		p.xz += vec2(sin(time * 1.1 + s.w * 20.0), cos(time * 0.9 + s.x * 20.0)) * sway;
		a = smoothstep(0.0, 0.1, age) * (1.0 - smoothstep(0.85, 1.0, age));
		pick = s.y;
	} else if (mode == 3) {
		vec3 d = any_way(s.x, s.y);
		float ang = age * spin * 6.2831853;
		d.xz = vec2(d.x * cos(ang) - d.z * sin(ang), d.x * sin(ang) + d.z * cos(ang));
		p = d * radius * pow(1.0 - age, 1.6) + vec3(0.0, height, 0.0);
		a = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.88, 1.0, age));
		sz *= mix(1.0, 0.45, age);
	} else if (mode == 4) {
		float n = floor(time / life);
		float f = fract(time / life);
		float hb = hash(n * 7.3 + home.x);
		vec3 c = vec3((hash(n * 3.1 + 1.0 + home.z) - 0.5) * radius, height * (0.75 + 0.25 * hb), (hash(n * 5.7 + 2.0 + home.x) - 0.5) * radius);
		col = mix(hue(hb + 0.08 * step(0.5, s.w)), vec3(1.0), 0.25);
		if (f < 0.24) {   // the rocket going up, its sparks strung out behind it
			float u = f / 0.24;
			float lag = s.x * 0.14;
			float uu = clamp(u - lag, 0.0, 1.0);
			p = vec3(c.x * uu, c.y * (1.0 - (1.0 - uu) * (1.0 - uu)), c.z * uu);
			a = (1.0 - s.x) * step(lag, u) * step(s.y, 0.35);
			sz *= 0.55;
			col = vec3(1.0, 0.85, 0.55);
		} else {          // and the burst, drooping as it fades, twinkling
			float u = (f - 0.24) / 0.76;
			vec3 d = any_way(s.x, s.y) * (0.72 + 0.28 * s.w);
			p = c + d * spread * (1.0 - exp(-u * 5.0));
			lift = vec3(0.0, -u * u * spread * 0.5, 0.0);
			a = (1.0 - smoothstep(0.4, 1.0, u)) * (0.55 + 0.45 * sin(time * 28.0 + s.z * 50.0));
		}
	} else if (mode == 5) {
		float n = floor(time / life + s.z);
		float f = fract(time / life + s.z);
		float h1 = hash(n * 3.7 + s.x * 10.0);
		float h2 = hash(n * 9.1 + s.y * 10.0);
		float ang = h1 * 6.2831853;
		vec3 from = vec3(cos(ang) * radius * (0.3 + 0.7 * h2), height * (0.8 + 0.4 * h2), sin(ang) * radius * (0.3 + 0.7 * h2));
		float way = ang + 2.0 + h2 * 2.0;
		along = normalize(vec3(cos(way), -0.3 - 0.3 * h1, sin(way)));
		float u = f / 0.11;   // it only crosses for a tenth of its time
		p = from + along * u * radius * 0.8;
		a = step(u, 1.0) * smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.6, 1.0, u));
	} else {
		float u = age;
		vec3 d = normalize(vec3((s.x - 0.5) * 0.45, (s.y - 0.5) * 0.45, -1.0));
		p = d * u * radius * (0.7 + 0.3 * s.w);
		lift = vec3(0.0, u * u * height * big, 0.0);
		sz *= mix(0.6, grow, u);
		a = smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.25, 1.0, u));
		pick = s.y;
	}
	vec3 wp = (MODEL_MATRIX * vec4(p, 1.0)).xyz + lift;
	tint = mix(col_a, col_b, pick);
	if (col.x >= 0.0 && rainbow > 0.5) {
		tint.rgb = col;
	}
	// never smaller than a pixel or so: fainter instead (far fireflies used to twinkle on and off as snow did)
	float dist = length(wp - CAMERA_POSITION_WORLD);
	float least = dist * 0.0016;
	float shown = max(sz, least);
	fade = a * clamp((sz * sz) / (shown * shown), 0.2, 1.0) * smoothstep(0.5, 1.6, dist);
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	vec2 q = UV - 0.5;
	uv = UV;
	rnd = s.w;
	turn = tumble * (s.w * 6.2831853 + time * (s.x - 0.5) * 3.0);
	if (dot(along, along) > 0.5) {
		vec3 wd = normalize(mat3(MODEL_MATRIX) * along);
		vec3 side = normalize(cross(wd, wp - CAMERA_POSITION_WORLD));
		VERTEX = wp - wd * (1.0 - UV.x) * spread * big + side * q.y * shown;
	} else {
		VERTEX = wp + right * q.x * shown + up * q.y * shown;
	}
}

float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = hash(i.x + i.y * 57.0); float b = hash(i.x + 1.0 + i.y * 57.0);
	float c = hash(i.x + (i.y + 1.0) * 57.0); float d = hash(i.x + 1.0 + (i.y + 1.0) * 57.0);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 d = uv - 0.5;
	if (turn != 0.0) {
		d = vec2(d.x * cos(turn) - d.y * sin(turn), d.x * sin(turn) + d.y * cos(turn));
	}
	float a = 0.0;
	float shade = 1.0;
	float r = length(d);
	if (shape == 0) {
		a = exp(-r * r * 60.0) + 0.35 * exp(-r * r * 14.0);
		a *= 1.0 - smoothstep(0.4, 0.5, r);
	} else if (shape == 1) {
		a = max(0.0, 1.0 - (abs(d.x) * abs(d.y) * 260.0 + r * 2.2)) + exp(-r * r * 90.0);
		a *= 1.0 - smoothstep(0.4, 0.5, r);
	} else if (shape == 2) {
		// a quaver: a slanted head, a stem up its right side, a flag curling off the top
		vec2 h = d - vec2(-0.1, -0.26);
		h = vec2(h.x * 0.9 + h.y * 0.42, h.y * 0.9 - h.x * 0.42);
		float head = 1.0 - smoothstep(0.9, 1.0, length(h / vec2(0.15, 0.105)));
		float stem = step(abs(d.x - 0.035), 0.022) * step(-0.26, d.y) * step(d.y, 0.38);
		float fx = d.x - 0.035;
		float fy = 0.38 - d.y;
		float flag = step(0.0, fx) * step(fx, 0.2) * step(abs(fy - (0.06 + fx * 1.1 - fx * fx * 1.6)), 0.05 - fx * 0.12);
		a = max(head, max(stem, flag));
	} else if (shape == 3) {
		float e = length(d / vec2(0.17, 0.46));
		a = 1.0 - smoothstep(0.85, 1.0, e + 0.12 * abs(sin(d.y * 60.0)) * step(0.3, abs(d.x) / 0.17));
		shade = 0.82 + 0.18 * smoothstep(0.0, 0.03, abs(d.x)) - 0.12 * step(0.5, fract(d.y * 14.0 + abs(d.x) * 20.0));
	} else if (shape == 4) {
		float edge = r + (n2(uv * 5.0 + rnd * 40.0) - 0.5) * 0.22;
		a = 1.0 - smoothstep(0.16, 0.46, edge);
		shade = 0.85 + 0.3 * n2(uv * 3.0 + rnd * 9.0);
	} else if (shape == 5) {
		vec2 q = vec2(abs(d.x), d.y + 0.1) * 2.6;
		float hrt = q.x * q.x + pow(q.y - sqrt(q.x) * 0.75, 2.0);
		a = 1.0 - smoothstep(0.82, 1.0, hrt);
		shade = 1.0 - 0.25 * smoothstep(0.2, 1.0, hrt);
	} else if (shape == 6) {
		a = smoothstep(0.3, 0.44, r) * (1.0 - smoothstep(0.44, 0.48, r)) * 0.9 + 0.12 * (1.0 - smoothstep(0.4, 0.46, r));
		a += exp(-dot(d - vec2(-0.16, 0.18), d - vec2(-0.16, 0.18)) * 260.0);
	} else {
		// bright and wide at the head (uv.x = 1), thinning and fading down the tail
		a = (1.0 - smoothstep(0.0, 0.5 * (0.2 + 0.8 * uv.x), abs(d.y))) * pow(uv.x, 2.0) * (1.0 - smoothstep(0.94, 1.0, uv.x));
	}
	ALBEDO = tint.rgb * shade * glow;
	ALPHA = clamp(a, 0.0, 1.0) * tint.a * fade;
}
"""

static var _shaders := {}
static var _mats := {}
static var _meshes := {}
static var _marker_mesh: ArrayMesh
static var _marker_mat: StandardMaterial3D


static func names() -> Array:
	return KINDS.keys()


static func label(kind: String) -> String:
	return str(KINDS.get(kind, {}).get("label", kind))


static func _shader(add: bool) -> Shader:
	if not _shaders.has(add):
		var sh := Shader.new()
		sh.code = SHADER.replace("BLEND", "blend_add" if add else "blend_mix")
		_shaders[add] = sh
	return _shaders[add]


# One material per kind and colour (never per-instance shader values on things Creative places: CLAUDE.md).
static func material(kind: String, color := "") -> ShaderMaterial:
	var key := kind + "|" + color
	if not _mats.has(key):
		var d: Dictionary = KINDS[kind]
		var m := ShaderMaterial.new()
		m.shader = _shader(d.get("add", true))
		for u in ["mode", "shape", "radius", "height", "life", "size", "grow", "sway", "spin", "tumble", "spread", "rainbow", "steady", "glow"]:
			if d.has(u):
				m.set_shader_parameter(u, d[u])
		var a: Color = d["a"]
		var b: Color = d["b"]
		if color != "":
			var c := Color(color)
			a = Color(c.r, c.g, c.b, a.a)
			b = Color(c.lightened(0.3).r, c.lightened(0.3).g, c.lightened(0.3).b, b.a)
			m.set_shader_parameter("rainbow", 0.0)
		m.set_shader_parameter("col_a", a)
		m.set_shader_parameter("col_b", b)
		_mats[key] = m
	return _mats[key]


# How many sprites one draws: its kind's own count, times the piece's amount, halved on Low graphics.
static func count(kind: String, amount := 1.0) -> int:
	var n := float(KINDS[kind]["n"]) * clampf(amount, MIN_AMOUNT, MAX_AMOUNT)
	if load("res://scripts/graphics.gd").quality == 0:   # (loaded here, not preloaded: map_data.gd reads this file)
		n *= 0.5
	return maxi(1, int(round(n)))


static func _multimesh(kind: String, n: int) -> MultiMesh:
	var key := "%s|%d" % [kind, n]
	if not _meshes.has(key):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		mm.mesh = quad
		mm.instance_count = n
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(kind)   # (its own numbers, never the game's: the same on every screen)
		for i in n:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		_meshes[key] = mm
	return _meshes[key]


# The effect for a map piece. `marker`: Creative's little star and name, so it can be found and picked.
static func make(p: Dictionary, marker := false) -> Node3D:
	var kind := str(p.get("kind", "sparkles"))
	if not KINDS.has(kind):
		kind = "sparkles"
	var d: Dictionary = KINDS[kind]
	var root := Node3D.new()
	root.name = "Effect"
	root.set_meta("effect", kind)
	var big := clampf(float(p.get("scale", 1.0)), MIN_SIZE, MAX_SIZE)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Sprites"
	mmi.multimesh = _multimesh(kind, count(kind, float(p.get("amount", 1.0))))
	mmi.material_override = material(kind, str(p.get("color", "")))
	mmi.scale = Vector3.ONE * big
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reach := float(d["radius"]) * (2.0 if int(d["mode"]) == 5 else 1.0) + float(d.get("spread", 0.0)) + 3.0
	var tall := float(d["height"]) + float(d.get("spread", 0.0)) + 4.0
	mmi.custom_aabb = AABB(Vector3(-reach, -tall * 0.25 - 2.0, -reach), Vector3(reach * 2.0, tall * 1.25 + 4.0, reach * 2.0))
	if not d.get("far", false):
		mmi.visibility_range_end = 70.0 + 25.0 * big   # (small stuff isn't drawn from across the map)
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	root.add_child(mmi)
	if marker:
		var star := MeshInstance3D.new()
		star.name = "Marker"
		star.mesh = _marker()
		star.material_override = _marker_material()
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(star)
		var tag := Label3D.new()
		tag.name = "Tag"
		tag.text = label(kind)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.fixed_size = true
		tag.pixel_size = 0.0014
		tag.font_size = 30
		tag.outline_size = 10
		tag.modulate = Color(1.0, 0.9, 1.0)
		tag.position.y = 0.4
		root.add_child(tag)
	return root


# Creative's marker: an eight-pointed star (two crossed four-pointed ones), small enough to sit on a table.
static func _marker() -> ArrayMesh:
	if _marker_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for turn: Basis in [Basis(), Basis(Vector3.UP, PI * 0.5), Basis(Vector3.RIGHT, PI * 0.5)]:
			for i in 8:
				var a0 := TAU * i / 8.0
				var a1 := TAU * (i + 1) / 8.0
				var r0 := 0.22 if i % 2 == 0 else 0.07
				var r1 := 0.07 if i % 2 == 0 else 0.22
				st.add_vertex(turn * Vector3.ZERO)
				st.add_vertex(turn * Vector3(cos(a0) * r0, sin(a0) * r0, 0.0))
				st.add_vertex(turn * Vector3(cos(a1) * r1, sin(a1) * r1, 0.0))
		_marker_mesh = st.commit()
	return _marker_mesh


static func _marker_material() -> StandardMaterial3D:
	if _marker_mat == null:
		_marker_mat = StandardMaterial3D.new()
		_marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_marker_mat.albedo_color = Color(1.0, 0.55, 1.0)
		_marker_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _marker_mat
