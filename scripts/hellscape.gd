# The "Hellscape" scenery (backdrop kind "hellscape"; an RL note, built from the mock-up Ted picked on Dec 19: "I like A
# and D best. Lava falls in the distance would be a nice touch, but no green slime pools, please. If the lava moat could
# have lava bubbles that come up periodically and pop (like the moat is slowly boiling), that'd be amazing.").
# The map's square floor is a platform of rock standing in lava: its top carries on past the walls to a jagged, uneven
# rim like the floating island's (a brazier on each corner), then a cliff drops LAVA_DROP metres to a lava moat, which
# boils now and then (bubbles rise, swell and pop: one MultiMesh, none on Low). Past the moat: broken banks of basalt
# with lava channels and a few horn-like spires, then a lava sea crusting over as it goes, small volcanoes with lava
# pouring down toward the middle, big smoking volcanoes with lava running down their faces, and jagged mountains round
# the horizon, all in a glowing haze. The sky turns stormy dark red (Graphics.set_scenery_hell; main.gd sets it).
# Dec 21 (RL note): the posts and chains round the edge, the castle and the mesas went; the rim, the small volcanoes and
# the lava on the volcanoes came in (the one place lava runs down anything: Ted's Dec 19 "no drips or runs" otherwise).
# Looks only: nothing collides (the walls stop you, as on every map). Every number here is a first guess.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const Surfaces = preload("res://scripts/surfaces.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const MultiFill = preload("res://scripts/multi_fill.gd")

const LAVA_DROP := 4.0      # m from the floor down to the lava
const EDGE := 3.2           # about where the platform's edge is, past half (the moat and banks are measured from here)
const RIM_MIN := 1.6        # the rim is never nearer than this past the walls' outer faces (half + 1.5)...
const RIM_CORNER := 2.8     # ...nor than this at the corners, where the braziers stand
const BRAZIERS_AT := 2.3    # the braziers stand this far past half, on the corners
const MOAT := 14.0          # m of lava between the platform's edge and the banks

static func _low() -> bool:
	return Graphics.quality <= 0


# Rock: vertex colour (sRGB) with a grain from world-space noise; 1 - COLOR.a glows (windows, craters, coals: `_glow`); the rock
# just over the lava is scorched and glows from below. //FOG: the far pieces' own haze (Backdrop.HAZE_FOG).
const ROCK_SHADER := """
shader_type spatial;
render_mode specular_disabled;
uniform float lava_y = -4.0;
uniform float detail = 1.0;
uniform vec3 haze : source_color = vec3(0.85, 0.62, 0.62);
uniform float haze_density = 0.0;
varying vec3 wp;
float hv(vec3 p) {
	uvec3 u = uvec3(ivec3(floor(p)) + 65536);
	uint h = u.x * 1597334677u ^ u.y * 3812015801u ^ u.z * 2798796415u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h & 16777215u) / 16777215.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hv(i), hv(i + vec3(1, 0, 0)), f.x), mix(hv(i + vec3(0, 1, 0)), hv(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hv(i + vec3(0, 0, 1)), hv(i + vec3(1, 0, 1)), f.x), mix(hv(i + vec3(0, 1, 1)), hv(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));   // (a colour carried past a sliver's edge could go below 0: a pixel of nothing, that the glow makes a white blot)
	float n = n3(wp * 0.45);
	if (detail > 0.5) {
		// (the fine grain fades out before it gets smaller than a pixel: no shimmer far off)
		float px = length(fwidth(wp)) * 1.8;
		n = mix(n * 0.6 + n3(wp * 1.8 + 7.0) * 0.4, n, smoothstep(0.3, 0.9, px));
	}
	c *= 0.68 + 0.64 * n;
	float heat = 1.0 - smoothstep(0.0, 1.8, wp.y - lava_y);
	heat *= heat;
	float glow = max(1.0 - COLOR.a, heat * (0.5 + 0.5 * n));
	vec3 lava_e = vec3(0.0);
	//LAVA
	//CRACKS
	ALBEDO = c * (1.0 - 0.55 * heat);
	EMISSION = mix(vec3(0.3, 0.03, 0.006), vec3(1.0, 0.36, 0.06), glow) * glow * 1.1 + lava_e;
	ROUGHNESS = 0.93;
	//FOG
}
"""

# The platform's rocky rim (pasted into ROCK_SHADER at //CRACKS for the platform's rock): lava glowing in a net of
# cracks across its top, in patches, the rock scorched darker beside them. Cracks finer than a pixel fade to nothing.
const PLATFORM_CRACKS := """
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float up = smoothstep(0.5, 0.8, wn.y) * smoothstep(-1.4, -0.9, wp.y);
	if (up > 0.0) {
		vec2 q = wp.xz * 0.75 + (vec2(n3(wp * 0.6), n3(wp * 0.6 + 9.0)) - 0.5) * 0.7;
		vec2 i0 = floor(q);
		vec2 f0 = fract(q);
		float d1 = 9.0;
		float d2 = 9.0;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 g = vec2(float(i), float(j));
				vec2 o = vec2(hv(vec3(i0 + g, 1.0)), hv(vec3(i0 + g, 2.0))) * 0.8 + 0.1;
				float dd = length(g + o - f0);
				if (dd < d1) { d2 = d1; d1 = dd; } else if (dd < d2) { d2 = dd; }
			}
		}
		float px = fwidth(q.x) + fwidth(q.y);
		float wide = 0.008 + 0.03 * n3(wp * 1.3 + 4.0) * n3(wp * 0.4 + 1.0);   // (thin, opening up here and there)
		float patch = smoothstep(0.42, 0.62, n3(wp * 0.3 + 2.0));
		float e = d2 - d1;
		float crack = (1.0 - smoothstep(wide, wide + px + 0.012, e)) * up * patch * (1.0 - smoothstep(0.08, 0.2, px));
		float hot = 1.0 - smoothstep(0.0, wide + px + 0.012, e);   // (hottest in the middle of the crack)
		c *= 1.0 - 0.6 * (1.0 - smoothstep(0.0, 0.18, e)) * up * patch;
		glow = max(glow, crack * (0.45 + 0.35 * hot) * (0.85 + 0.15 * sin(TIME * 1.1 + n * 9.0)));
	}
"""

# Lava running down the volcanoes' faces (pasted into ROCK_SHADER at //LAVA for the volcanoes' mesh). UV.x: radians
# round the cone from the side facing the middle (unwrapped: the seam's quad runs on past TAU); UV.y: 0 at the foot to 1
# at the crater's rim, more inside the crater (no streams there), +2 on the big volcanoes; UV2: the volcano's centre.
# Each volcano throws its own dice from its centre: a few streams leave the rim, wind down the slope and stop at
# different heights, cooling and crusting toward their toes; bright streaks run down them (~3 m a second). A small
# volcano's first stream pours out of the notch in its rim facing the middle and runs all the way into the lava sea.
# Edges finer than a pixel blur instead of shimmering. On Low the streaks are one cheap wave instead of noise.
const VOLCANO_LAVA := """
	float big = step(1.5, UV.y);
	float v = UV.y - 2.0 * big;
	if (v < 1.02) {
		float r = max(length(wp.xz - UV2), 1.0);
		float sd = hv(vec3(floor(UV2 * 0.5), 7.0));
		float down = (1.0 - v) * mix(50.0, 150.0, big);   // m down from the rim (about)
		int streams = big > 0.5 ? 6 : 4;
		float lava = 0.0;
		float hot = 0.0;
		for (int k = 0; k < 6; k++) {
			if (k >= streams) {
				break;
			}
			float fk = float(k);
			float d1 = hv(vec3(fk, sd * 997.0, 3.0));
			float d2 = hv(vec3(fk, sd * 997.0, 5.0));
			bool main_flow = big < 0.5 && k == 0;
			float a0 = main_flow ? 0.0 : (big > 0.5 && k < 3 ? (fk - 1.0) * 0.6 + (d1 - 0.5) * 0.35 : (fk + 0.15 + d1 * 0.7) / float(streams) * 6.2832 + sd * 6.2832);   // (three on a big one's side facing the middle)
			float reach = main_flow ? 1.1 : mix(0.3, 0.92, d2);           // share of the slope it runs down
			float w = big > 0.5 ? mix(3.5, 15.0, 1.0 - v) : (main_flow ? mix(4.0, 9.0, 1.0 - v) : mix(1.4, 3.5, 1.0 - v));
			w *= 0.75 + 0.5 * d2;
			float wind = (sin(down * 0.05 + d1 * 20.0) * 6.0 + sin(down * 0.14 + d2 * 9.0) * 2.2) * (1.0 - v) * mix(0.5, 1.0, big);
			float da = mod(UV.x - a0 + 3.14159 - wind / r, 6.28318) - 3.14159;
			float x = da * r + (n3(vec3(down * 0.3, fk * 13.0, sd * 50.0)) - 0.5) * w * 0.55;   // m across it, ragged banks
			float px = fwidth(x) * 0.8 + 0.02;
			float along = 1.0 - v;
			float toe = 1.0 - smoothstep(reach - 0.1, reach, along + (n3(vec3(x * 0.3, fk, sd * 30.0)) - 0.5) * 0.06);
			float body = (1.0 - smoothstep(w * 0.5 - px, w * 0.5 + px, abs(x))) * toe;
			if (body <= 0.0) {
				continue;
			}
			float st;
			if (detail > 0.5) {
				st = n3(vec3(x / w * 2.5 + fk * 31.0, down * 0.12 - TIME * 0.35, sd * 40.0)) * 0.65
						+ n3(vec3(x / w * 6.0, down * 0.4 - TIME * 1.1, fk * 7.0)) * 0.35;
			} else {
				st = 0.5 + 0.4 * sin(down * 0.35 - TIME * 1.1 + x * 0.6 + fk * 2.0);
			}
			float core = 1.0 - smoothstep(0.0, w * 0.5, abs(x));
			float cool = smoothstep(reach * 0.45, reach, along);              // cooler, crusting toward the toe
			float h = (0.35 + 0.65 * st) * (0.55 + 0.45 * core) * (1.0 - 0.55 * cool);
			float crust = smoothstep(0.62, 0.78, n3(vec3(x / w * 3.0 + fk * 5.0, down * 0.2 - TIME * 0.2, sd * 70.0)) + cool * 0.25 - core * 0.15);
			h *= 1.0 - 0.8 * crust;
			hot = max(hot, h * body);
			lava = max(lava, body * (1.0 - 0.5 * crust));
		}
		vec3 lc = mix(vec3(0.5, 0.05, 0.01), vec3(1.0, 0.4, 0.05), smoothstep(0.2, 0.65, hot));
		lc = mix(lc, vec3(1.0, 0.78, 0.32), smoothstep(0.72, 0.95, hot));
		c = mix(c, vec3(0.012, 0.006, 0.004), lava);
		lava_e = pow(lc, vec3(2.2)) * lava * (0.5 + 1.3 * hot);
	}
"""

# The lava, one big sheet at LAVA_Y under everything (no UV: world places). Molten near the platform: slow swirling
# flow, plates of dark crust drifting on it with glowing seams; further out the crust closes up (a cracked orange sea
# crusting over), hazed in the fog's colour. Seams finer than a pixel become an even glow (never a shimmer).
const LAVA_SHADER := """
shader_type spatial;
render_mode specular_disabled, shadows_disabled;   // (a sheen on it read as pink patches: the sky and sun mirrored)
uniform float plat = 33.0;       // the platform's half-size (its edge)
uniform float moat = 14.0;
uniform float detail = 1.0;
uniform vec3 haze : source_color = vec3(0.85, 0.62, 0.62);
uniform float haze_density = 0.0;
varying vec3 wp;
float hh(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
vec2 h2(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint a = q.x * 1597334677u ^ q.y * 3812015801u;
	a = (a ^ (a >> 16u)) * 2246822519u;
	uint b = a * 747796405u + 2891336453u;
	return vec2(float(a & 65535u), float(b & 65535u)) / 65535.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = wp.xz;
	float t = TIME;
	float d = max(abs(p.x), abs(p.y)) - plat;                       // m past the platform's edge
	float far = smoothstep(moat * 0.8, moat * 6.0, d);              // 0 in the moat, 1 out in the lava sea
	// the molten flow: two layers of noise drifting different ways, one warping the other (slow: under 3 cm a second)
	vec2 w = vec2(vn(p * 0.09 + vec2(t * 0.011, 0.0)), vn(p * 0.09 + vec2(5.2, t * 0.009)));
	float flow = vn(p * 0.21 + w * 2.6 + vec2(0.0, t * 0.02));
	if (detail > 0.5) {
		flow = flow * 0.7 + vn(p * 0.6 - w * 1.5 + vec2(t * 0.03, 3.1)) * 0.3;
	}
	// crust plates: a cell pattern drifting very slowly; a share of the cells is crust (more of it further out)
	float cell = mix(2.4, 6.5, far);
	vec2 cp = p / cell + vec2(t * 0.004, t * 0.003) + w * 0.9;
	vec2 i0 = floor(cp);
	vec2 f0 = fract(cp);
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 best = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = h2(i0 + g) * 0.8 + 0.1;
			float dd = length(g + o - f0);
			if (dd < d1) { d2 = d1; d1 = dd; best = i0 + g; } else if (dd < d2) { d2 = dd; }
		}
	}
	float px = (fwidth(cp.x) + fwidth(cp.y));
	float seam = 1.0 - smoothstep(0.02, 0.1 + px, d2 - d1);
	seam = mix(seam, 0.35, smoothstep(0.25, 0.9, px));
	float id = h2(best + 17.0).x;
	float cover = mix(0.24, 0.0, far);                               // share of the cells crusted (rafts in the moat)
	float inner = (d2 - d1) + (vn(p * 1.4 + id * 40.0) - 0.5) * 0.22;   // (ragged, rounded edges, not the cells' straight ones)
	float raft = smoothstep(0.1, 0.3 + px, inner);
	float crust = smoothstep(cover + 0.04, cover - 0.04, id) * raft * mix(0.55, 1.0, smoothstep(0.3, 0.7, inner));
	// out in the sea: dark cracks along the cells' seams and big cooling smudges
	float smudge = smoothstep(0.5, 0.85, vn(p * 0.025 + w * 1.5)) * far;
	crust = max(crust, max(seam * far * 0.85, smudge * 0.8));
	// heat: the flow, hotter right under the platform's cliff and in the seams
	float heat = 0.45 + 0.55 * flow + 0.25 * (1.0 - smoothstep(0.0, 3.0, d));
	vec3 molten = mix(vec3(0.62, 0.07, 0.01), vec3(1.0, 0.38, 0.04), smoothstep(0.35, 0.8, heat));
	molten = mix(molten, vec3(1.0, 0.72, 0.2), smoothstep(0.85, 1.15, heat));
	vec3 cr = mix(vec3(0.075, 0.05, 0.045), vec3(0.32, 0.11, 0.05), far * 0.6) * (0.7 + 0.6 * h2(best + 3.0).y);
	float glow = 1.0 - crust;
	ALBEDO = pow(max(cr, vec3(0.0)), vec3(2.2)) * crust + pow(molten, vec3(2.2)) * 0.25 * glow;
	EMISSION = pow(molten, vec3(2.2)) * glow * mix(1.25, 0.95, far) + pow(vec3(0.5, 0.07, 0.01), vec3(2.2)) * 0.25 * crust;
	ROUGHNESS = mix(0.35, 0.9, crust);
	SPECULAR = 0.3;
	FOG = vec4(haze, 1.0 - exp(-haze_density * length(VERTEX)));
}
"""

# A bubble in the moat (one MultiMesh of domes; INSTANCE_CUSTOM: phase, period s, size m, seed). Each cycle a bubble
# comes up somewhere near its spot (a little dome swelling out of the lava as its middle rises), stretches thinner and
# brighter, wobbles, then its skin tears open from the top, the torn rim spreading and sinking back in. Then the lava
# is calm there for the rest of the cycle. UV.y: 0 at the dome's foot (under the lava) to 1 at its top.
const BUBBLE_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, shadows_disabled;
uniform vec3 haze : source_color = vec3(0.85, 0.62, 0.62);
uniform float haze_density = 0.0;
varying float open;
varying float swell;
varying float lat;
varying vec3 lp;
varying float sd;
float hv(vec3 p) {
	uvec3 u = uvec3(ivec3(floor(p)) + 65536);
	uint h = u.x * 1597334677u ^ u.y * 3812015801u ^ u.z * 2798796415u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h & 16777215u) / 16777215.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hv(i), hv(i + vec3(1, 0, 0)), f.x), mix(hv(i + vec3(0, 1, 0)), hv(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hv(i + vec3(0, 0, 1)), hv(i + vec3(1, 0, 1)), f.x), mix(hv(i + vec3(0, 1, 1)), hv(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float hu(uint x) {   // (a whole-number hash: TIME grows, and a sin hash loses its precision)
	x ^= x >> 16u;
	x *= 2246822519u;
	x ^= x >> 13u;
	x *= 3266489917u;
	x ^= x >> 16u;
	return float(x & 16777215u) / 16777215.0;
}
void vertex() {
	vec4 ic = INSTANCE_CUSTOM;
	float tt = TIME / ic.y + ic.x;
	float cyc = floor(tt);
	float u = fract(tt) / 0.42;                        // (the bubble's life is the first 42% of its cycle)
	uint k = uint(int(cyc) + 100000) * 747796405u + uint(ic.w * 65535.0) * 2891336453u;
	float size = ic.z * (0.7 + 0.6 * hu(k));
	vec3 jit = vec3(hu(k + 1u) - 0.5, 0.0, hu(k + 2u) - 0.5) * 2.4;
	swell = smoothstep(0.0, 0.72, u);
	open = smoothstep(0.74, 0.96, u);
	float r = size * (0.12 + 0.88 * pow(max(swell, 0.0), 0.7)) * (1.0 + 0.05 * sin(TIME * 8.0 + ic.w * 40.0) * swell * (1.0 - open));
	r *= 1.0 + 0.35 * open;
	float cy = -r * mix(0.85, 0.3, swell) - open * r * 0.75;
	lat = UV.y;
	lp = VERTEX;
	sd = hu(k + 5u) * 50.0;
	VERTEX = jit + vec3(0.0, cy, 0.0) + VERTEX * r;
	if (u >= 1.0) {
		VERTEX = vec3(0.0, -3.0, 0.0);              // (between bubbles: folded away under the lava)
	}
}
void fragment() {
	if (open > 0.0 && lat > 1.0 - open * 0.92) {
		discard;
	}
	float thin = swell * smoothstep(0.2, 1.0, lat);
	float rim = open * smoothstep(1.0 - open * 0.92 - 0.12, 1.0 - open * 0.92, lat);
	vec3 skin = mix(vec3(0.62, 0.08, 0.01), vec3(1.0, 0.45, 0.06), thin);
	float streak = smoothstep(0.5, 0.72, n3(lp * vec3(3.0, 1.5, 3.0) + sd)) * (1.0 - 0.7 * thin) * (1.0 - rim);
	skin *= 1.0 - 0.75 * streak;
	skin = mix(skin, vec3(1.0, 0.75, 0.25), rim);
	ALBEDO = pow(vec3(0.2, 0.05, 0.02), vec3(2.2));
	EMISSION = pow(max(skin, vec3(0.0)), vec3(2.2)) * (1.1 + 0.4 * thin + 0.6 * rim);
	ROUGHNESS = 0.25;
	SPECULAR = 0.5;
	FOG = vec4(haze, 1.0 - exp(-haze_density * length(VERTEX)));
}
"""

static var _shaders := {}


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[key] = sh
	return _shaders[key]


# `lava`: the volcanoes' streams (VOLCANO_LAVA); `cracks`: the platform's (PLATFORM_CRACKS).
static func _rock_mat(far: bool, haze, haze_k: float, lava := false, cracks := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var fog := "FOG = vec4(haze, 1.0 - exp(-haze_density * length(VERTEX)));" if far else ""
	var key := ("rock_far" if far else "rock") + ("_lava" if lava else "") + ("_cracks" if cracks else "")
	m.shader = _shader(key, ROCK_SHADER.replace("//FOG", fog).replace("//LAVA", VOLCANO_LAVA if lava else "")
			.replace("//CRACKS", PLATFORM_CRACKS if cracks else ""))
	m.set_shader_parameter("lava_y", -LAVA_DROP)
	m.set_shader_parameter("detail", 0.0 if _low() else 1.0)
	if far:
		haze.mats.append([m, haze_k])
	return m


# The scenery, into `n` (Backdrop.make's node). `B` is backdrop.gd (its noise, haze and cloud helpers); `hole` is how
# far a land map keeps clear (0 on a flat map); `ground` the map's floor colour (the platform's top carries it on).
static func build(n: Node3D, half: float, rng: RandomNumberGenerator, ground: Color, hole: float, B) -> void:
	var low := _low()
	var s := rng.randi()
	var y0 := 0.0 if hole <= 0.0 else -0.05
	var sq := half + 1.0 if hole <= 0.0 else hole
	var edge := half + EDGE
	var lava_y := -LAVA_DROP
	var haze = B.Haze.new()
	haze.name = "Haze"
	n.add_child(haze)
	var around := 200 if low else 320
	var rim := outline(half, s, around, B)
	_platform(n, half, s, y0, sq, rim, ground, B)
	_braziers(n, half, y0, low)
	var bank_in := edge + MOAT
	var bank_out := maxf(150.0, bank_in + 95.0)
	_banks(n, rng, s, bank_in, bank_out, low, B, haze)
	_moat_bubbles(n, rng, half, edge, rim, low, haze)
	# the lava, under everything (the platform's cliff and the banks stand in it)
	var lava := MeshInstance3D.new()
	lava.name = "Lava"
	var lp := PlaneMesh.new()
	lp.size = Vector2(2200, 2200)
	lava.mesh = lp
	var lm := ShaderMaterial.new()
	lm.shader = _shader("lava", LAVA_SHADER)
	lm.set_shader_parameter("plat", half + 1.5 + RIM_MIN)   # (the rim's nearest: the hot band under its cliff)
	lm.set_shader_parameter("moat", MOAT)
	lm.set_shader_parameter("detail", 0.0 if low else 1.0)
	lava.material_override = lm
	lava.position.y = lava_y
	n.add_child(lava)
	haze.mats.append([lm, 0.35])
	# far off: small volcanoes with lava pouring down toward the middle, big smoking volcanoes with lava running down
	# their faces (one mesh, VOLCANO_LAVA), and mountains round the horizon (hazed rock)
	var far := SurfaceTool.new()
	far.begin(Mesh.PRIMITIVE_TRIANGLES)
	var volc := SurfaceTool.new()
	volc.begin(Mesh.PRIMITIVE_TRIANGLES)
	var smoke := []
	# (RL note, Dec 21: no castle. Its dice are still thrown, the angle it stood at kept clear, so everything else stays
	# where it was on maps already made.)
	var castle_a := rng.randf() * TAU
	for k in 3:
		rng.randf()
	var used := [castle_a]
	var smalls := []
	var bigs := []
	for k in 3:   # small volcanoes (they were mesas with lava falls)
		var a := _free_angle(rng, used, 0.75)
		used.append(a)
		var d := rng.randf_range(bank_out + 25.0, bank_out + 110.0)
		_small_volcano(volc, smoke, Vector3(cos(a) * d, lava_y, sin(a) * d), rng, s + k, low, B)
		smalls.append(Vector3(cos(a) * d, lava_y, sin(a) * d))
	for k in 3:   # volcanoes, further out
		var a := _free_angle(rng, used, 0.6)
		used.append(a)
		var d := rng.randf_range(330.0, 470.0)
		_volcano(volc, smoke, Vector3(cos(a) * d, lava_y, sin(a) * d), rng, s + 10 + k, low, B)
		bigs.append(Vector3(cos(a) * d, lava_y, sin(a) * d))
	n.set_meta("small_volcano_at", smalls)   # (for previews and tests)
	n.set_meta("volcano_at", bigs)
	_far_ring(far, s, low, B)
	far.index()
	far.generate_normals()
	var far_mi := MeshInstance3D.new()
	far_mi.name = "FarRock"
	far_mi.mesh = far.commit()
	far_mi.material_override = _rock_mat(true, haze, 0.22)
	n.add_child(far_mi)
	volc.index()
	volc.generate_normals()
	var volc_mi := MeshInstance3D.new()
	volc_mi.name = "Volcanoes"
	volc_mi.mesh = volc.commit()
	volc_mi.material_override = _rock_mat(true, haze, 0.22, true)
	n.add_child(volc_mi)
	B._billow_field(n, "Smoke", smoke, haze, 0.3, true)


static func _free_angle(rng: RandomNumberGenerator, used: Array, gap: float) -> float:
	var a := 0.0
	for tries in 40:
		a = rng.randf() * TAU
		var ok := true
		for u: float in used:
			if absf(angle_difference(a, u)) < gap:
				ok = false
				break
		if ok:
			return a
	return a


# Emits a, b, c facing `out` (Godot's front faces wind clockwise as seen: see Backdrop._terrain).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)
	else:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)


# A flat-shaded triangle in one colour (hard-edged pieces: posts, braziers, the castle).
static func _ftri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3, col: Color) -> void:
	var nrm := (b - a).cross(c - a).normalized()
	if nrm.dot(out) < 0.0:
		nrm = -nrm
	st.set_color(col)
	st.set_normal(nrm)
	_tri(st, a, b, c, out)


static func _fquad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, col: Color) -> void:
	_ftri(st, a, b, c, out, col)
	_ftri(st, a, c, d, out, col)


# A box (centre, half sizes, turned by `yaw`), no bottom.
static func _box(st: SurfaceTool, c: Vector3, hs: Vector3, col: Color, yaw := 0.0, bottom := false) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var p := func(x: float, y: float, z: float) -> Vector3: return c + bs * Vector3(x * hs.x, y * hs.y, z * hs.z)
	var faces := [[Vector3(1, 0, 0)], [Vector3(-1, 0, 0)], [Vector3(0, 0, 1)], [Vector3(0, 0, -1)], [Vector3(0, 1, 0)]]
	if bottom:
		faces.append([Vector3(0, -1, 0)])
	for f: Array in faces:
		var nv: Vector3 = f[0]
		var u := Vector3(nv.y, nv.z, nv.x)
		var v := nv.cross(u)
		var q := []
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var l := nv + u * k.x + v * k.y
			q.append(p.call(l.x, l.y, l.z))
		_fquad(st, q[0], q[1], q[2], q[3], bs * nv, col)


# An upright prism from y0 to y1 (radius r0 at the foot, r1 at the top; r1 0 is a spire), `sides` round, a flat top.
static func _prism(st: SurfaceTool, c: Vector3, r0: float, r1: float, h: float, sides: int, col: Color, rot := 0.0, top := true) -> void:
	for i in sides:
		var a0 := rot + TAU * i / sides
		var a1 := rot + TAU * (i + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var out := (d0 + d1).normalized()
		var b0 := c + d0 * r0
		var b1 := c + d1 * r0
		var t0 := c + d0 * r1 + Vector3(0, h, 0)
		var t1 := c + d1 * r1 + Vector3(0, h, 0)
		if r1 <= 0.0001:
			_ftri(st, b0, b1, c + Vector3(0, h, 0), out + Vector3(0, r0 / h, 0), col)
		else:
			_fquad(st, b0, b1, t1, t0, out, col)
			if top:
				_ftri(st, c + Vector3(0, h, 0), t0, t1, Vector3.UP, col)


# ---------------------------------------------------------------- the platform

# The platform's rim (RL note, Dec 21: "jagged edged and uneven like the Floating Island"): for `around` rays from +x
# toward +z (a multiple of 8, so the square's corners fall on rays), how far out the edge is. Built like the floating
# island's (Backdrop.island_outline): a rounded square past the walls with headlands and bays, the rim broken in chunks
# (Backdrop._rim_chunk), some bitten in, a few standing out; shallower, so the moat stays a moat on every map size.
# Never nearer than RIM_MIN past the walls' outer faces, nor RIM_CORNER at the corners (the braziers stand there).
static func outline(half: float, seed: int, around: int, B) -> PackedFloat32Array:
	var big_n: FastNoiseLite = B._noise(seed + 23, 1.0, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var fine: FastNoiseLite = B._noise(seed + 24, 6.0, FastNoiseLite.TYPE_SIMPLEX, 2)
	var warp: FastNoiseLite = B._rim_warp(seed)
	var out := PackedFloat32Array()
	for i in around:
		var a := TAU * i / around
		var c := Vector2(cos(a), sin(a))
		var big := big_n.get_noise_2d(c.x * 1.3, c.y * 1.3) * 0.5 + 0.5
		var lobe := fine.get_noise_2d(c.x * 0.35, c.y * 0.35)
		var v: float = B._chunk_rand(seed, B._rim_chunk(half, a, warp), 1)
		var step := -1.4 if v < 0.3 else (1.0 if v > 0.82 else 0.0)
		var m := 2.1 + 2.6 * smoothstep(0.25, 0.85, big) + 0.7 * lobe + step
		var corner := 1.0 - smoothstep(0.04, 0.16, absf(absf(c.x) - absf(c.y)))
		out.append(B._rounded_square(c, half + 1.5, maxf(m, lerpf(RIM_MIN, RIM_CORNER, corner))))
	return out


# Its top from the floor's edge out to the rim: in the floor's own colour and ground texture, flat to just past the
# walls and scorched darker, then a band of rough basalt (uneven, lava glowing in its cracks: PLATFORM_CRACKS) out to the
# lip, each chunk of the rim's lip at its own height; on about one chunk in five (not a bitten one) the lip stops short
# and the rest is a slumped shelf lower down. Then a crumbling basalt cliff into the lava (rows pulled in and out by
# noise, spreading under the lava), lava glowing in its cracks low down. Looks only: the map's own floor and walls are
# unchanged, so nothing here is ever stood on.
static func _platform(n: Node3D, half: float, s: int, y0: float, sq: float, rim: PackedFloat32Array, ground: Color, B) -> void:
	var around := rim.size()
	var warp: FastNoiseLite = B._rim_warp(s)
	var bump: FastNoiseLite = B._noise(s + 21, 0.35, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var crag: FastNoiseLite = B._noise(s + 22, 0.25, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var strata: FastNoiseLite = B._noise(s + 25, 0.03, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var vein: FastNoiseLite = B._noise(s + 26, 0.5, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var wide: FastNoiseLite = B._noise(s + 27, 0.12, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var lump: FastNoiseLite = B._noise(s + 28, 0.9, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var tops := []    # per ring, per ray: [point, colour]
	var rocks := []   # per row, per ray
	for j in 4:
		tops.append([])
	var profile := [[0.15, -1.3], [-0.12, -1.9], [0.25, -2.6], [0.0, -3.2], [0.4, -3.8], [1.0, -4.5], [2.4, -6.5]]
	for j in profile.size() + 7:
		rocks.append([])
	for i in around:
		var a := TAU * i / around
		var d := Vector3(cos(a), 0, sin(a))
		var sqd := d / maxf(absf(d.x), absf(d.z))   # (out to the square of half-size 1 along this ray)
		var r: float = rim[i]
		var ch: int = B._rim_chunk(half, a, warp)
		var cw := 1.0 - smoothstep(0.05, 0.2, absf(absf(d.x) - absf(d.z)))   # (near a corner: level, for the brazier)
		var wall_r := (sqd * (half + 1.5)).length()
		var lip_y: float = y0 - 0.08 - 0.5 * B._chunk_rand(s, ch, 6) * (1.0 - cw)
		var w := 0.0
		var dp := 0.0
		if B._chunk_rand(s, ch, 2) < 0.22 and B._chunk_rand(s, ch, 1) >= 0.3 and cw < 0.01:
			w = minf(lerpf(0.8, 1.6, B._chunk_rand(s, ch, 3)), r - wall_r - 1.2)
			dp = lerpf(0.35, 0.9, B._chunk_rand(s, ch, 4))
			if w < 0.5:
				w = 0.0
		var te := r - w   # (where the lip is)
		var r1 := maxf(wall_r + 0.3, (sqd * sq).length() + 0.05)
		var rb := maxf(te - lerpf(1.2, 3.0, wide.get_noise_2d(d.x * 60.0, d.z * 60.0) * 0.5 + 0.5) - bump.get_noise_2d(d.x * 400.0, d.z * 400.0) * 0.45, r1 + 0.3)   # (where the basalt starts)
		var bmp := func(rr: float, k: float) -> float:
			var p := d * rr
			return (bump.get_noise_2d(p.x, p.z) * 0.3 - 0.05) * k * (1.0 - 0.8 * cw)
		tops[0].append([sqd * sq + Vector3(0, y0, 0), Color.WHITE])
		tops[1].append([d * r1 + Vector3(0, y0, 0), Color(0.95, 0.92, 0.9)])
		tops[2].append([d * lerpf(r1, rb, 0.55) + Vector3(0, y0, 0), Color(0.78, 0.7, 0.66)])
		tops[3].append([d * rb + Vector3(0, y0, 0), Color(0.5, 0.42, 0.39)])
		# the basalt band: up and down a little, down to the lip
		var rockc := Color(0.24, 0.19, 0.17).lerp(Color(0.32, 0.26, 0.23), bump.get_noise_2d(d.x * 90.0, d.z * 90.0) * 0.5 + 0.5)
		rocks[0].append([d * rb + Vector3(0, y0, 0), rockc])
		var lumps := func(rr: float) -> float:   # (knobbly: the basalt's own bumps, finer than the top's)
			var p := d * rr
			return lump.get_noise_2d(p.x, p.z) * 0.22 * (1.0 - 0.8 * cw)
		var rm1 := lerpf(rb, te - 0.3, 0.33)
		var rm2 := lerpf(rb, te - 0.3, 0.67)
		rocks[1].append([d * rm1 + Vector3(0, y0 + bmp.call(rm1, 0.7) + maxf(lumps.call(rm1), -0.05), 0), rockc])
		rocks[2].append([d * rm2 + Vector3(0, y0 + bmp.call(rm2, 1.0) + lumps.call(rm2), 0), rockc.lightened(0.04)])
		rocks[3].append([d * (te - 0.3) + Vector3(0, lerpf(y0, lip_y, 0.4) + bmp.call(te - 0.3, 0.6), 0), rockc.darkened(0.08)])
		var lipc := Color(0.28, 0.22, 0.19)
		rocks[4].append([d * te + Vector3(0, lip_y, 0), lipc])
		# a slumped shelf, or the cliff's crumbling top
		if w > 0.0:
			rocks[5].append([d * (te + 0.06) + Vector3(0, lip_y - dp + 0.05, 0), Color(0.25, 0.2, 0.18)])
			rocks[6].append([d * (r - 0.04) + Vector3(0, lip_y - dp - 0.06 + bmp.call(r, 0.6), 0), Color(0.27, 0.21, 0.19)])
		else:
			rocks[5].append([d * (r + 0.1) + Vector3(0, lip_y - 0.3, 0), lipc])
			rocks[6].append([d * (r + 0.02 + crag.get_noise_2d(d.x * 40.0, d.z * 40.0) * 0.15) + Vector3(0, lip_y - 0.75, 0), Color(0.22, 0.17, 0.15)])
		var last_y: float = (rocks[6][i][0] as Vector3).y
		for k in profile.size():
			var y := minf(float(profile[k][1]), last_y - 0.3)
			last_y = y
			var p := d * r + Vector3(0, y, 0)
			var o: float = profile[k][0] + crag.get_noise_3d(p.x, p.y * 1.6, p.z) * 0.6
			p = d * (r + o) + Vector3(0, y, 0)
			var band := 0.5 + 0.5 * sin(y * 2.3 + strata.get_noise_2d(p.x, p.z) * 4.0)
			var c := Color(0.12, 0.095, 0.09).lerp(Color(0.25, 0.2, 0.18), band * band)
			# lava in the cracks low down: a glow where a noise runs high, more of it near the lava
			var g := smoothstep(0.42, 0.62, vein.get_noise_3d(p.x, p.y * 0.6, p.z)) * smoothstep(-1.6, -3.0, y)
			if g > 0.0:
				c = c.lerp(Color(0.5, 0.12, 0.04), g)
				c.a = 1.0 - g * 0.85
			rocks[k + 7].append([p, c])
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rings(top, tops, true)
	var tm := StandardMaterial3D.new()
	tm.albedo_color = ground
	Surfaces.apply(tm, "ground")
	tm.uv1_world_triplanar = true   # (the same pattern as the floor it carries on from)
	tm.vertex_color_use_as_albedo = true
	tm.vertex_color_is_srgb = true
	var top_mi := MeshInstance3D.new()
	top_mi.name = "PlatformTop"
	top_mi.mesh = top.commit()
	top_mi.material_override = tm
	n.add_child(top_mi)
	var cliff := SurfaceTool.new()
	cliff.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rings(cliff, rocks, false)
	cliff.index()
	cliff.generate_normals()
	var cliff_mi := MeshInstance3D.new()
	cliff_mi.name = "PlatformCliff"
	cliff_mi.mesh = cliff.commit()
	cliff_mi.material_override = _rock_mat(false, null, 0.0, false, true)
	n.add_child(cliff_mi)


# Quads between rings of [point, colour] (rays from +x toward +z, the rings going outward or down: this winds them
# clockwise seen from above or outside, Godot's front faces). `up`: normals straight up (the top).
static func _rings(st: SurfaceTool, rows: Array, up: bool) -> void:
	for j in rows.size() - 1:
		var cnt: int = rows[j].size()
		for i in cnt:
			var i1 := (i + 1) % cnt
			var q := [rows[j][i], rows[j][i1], rows[j + 1][i1], rows[j + 1][i]]
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_color(q[k][1])
				if up:
					st.set_normal(Vector3.UP)
				st.add_vertex(q[k][0])


# A brazier on each corner of the platform, with its fire and, above Low, a light (the posts and chains that ran
# between them are gone: RL note, Dec 21).
static func _braziers(n: Node3D, half: float, y0: float, low: bool) -> void:
	var P := half + BRAZIERS_AT
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone := Color(0.17, 0.14, 0.13)
	var iron := Color(0.07, 0.06, 0.06)
	var corners := [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]
	for c in 4:
		var a: Vector2 = corners[c] * P
		_brazier(st, Vector3(a.x, y0, a.y), stone, iron)
	var mi := MeshInstance3D.new()
	mi.name = "Braziers"
	mi.mesh = st.commit()
	mi.material_override = _rock_mat(false, null, 0.0)
	n.add_child(mi)
	# the corner fires (FlameFX's hell palette, like every fire in the game) and, above Low, a light each
	var fire := FlameFX.begin()
	for c in 4:
		var at: Vector2 = corners[c] * P
		FlameFX.bed(fire, Vector3(at.x, y0 + 1.66, at.y), 0.36, 0.36, 0.95, 0.17 * c, {"n": 5, "embers": 0.5})
		if not low:
			var l := OmniLight3D.new()
			l.name = "BrazierLight%d" % c
			l.position = Vector3(at.x, y0 + 2.2, at.y)
			l.light_color = Color(1.0, 0.5, 0.2)
			l.light_energy = 1.3
			l.omni_range = 9.0
			l.light_specular = 0.0              # (no orb mirrored in glossy things: main.make_lamp)
			l.light_volumetric_fog_energy = 0.0
			l.shadow_enabled = false
			n.add_child(l)
	var fm: MeshInstance3D = FlameFX.commit(fire, "hell", "BrazierFires")
	if fm != null:
		n.add_child(fm)


# A corner brazier: a stepped plinth, an eight-sided column, an iron bowl full of glowing coals.
static func _brazier(st: SurfaceTool, at: Vector3, stone: Color, iron: Color) -> void:
	_box(st, at + Vector3(0, -0.06, 0), Vector3(0.5, 0.34, 0.5), stone)   # (its foot well down: the rim round it is uneven)
	_box(st, at + Vector3(0, 0.36, 0), Vector3(0.38, 0.08, 0.38), stone)
	_prism(st, at + Vector3(0, 0.44, 0), 0.24, 0.2, 0.86, 8, stone, PI / 8.0, false)
	_prism(st, at + Vector3(0, 1.3, 0), 0.24, 0.26, 0.1, 8, iron, PI / 8.0, false)
	# the bowl: a lathe of 10 sides, out from the column's top to a rolled rim, coals inside
	var prof := [[0.2, 1.4], [0.42, 1.52], [0.52, 1.68], [0.56, 1.74], [0.5, 1.74]]
	for j in prof.size() - 1:
		for i in 10:
			var a0 := TAU * i / 10.0
			var a1 := TAU * (i + 1) / 10.0
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var p00: Vector3 = at + d0 * float(prof[j][0]) + Vector3(0, prof[j][1], 0)
			var p01: Vector3 = at + d1 * float(prof[j][0]) + Vector3(0, prof[j][1], 0)
			var p10: Vector3 = at + d0 * float(prof[j + 1][0]) + Vector3(0, prof[j + 1][1], 0)
			var p11: Vector3 = at + d1 * float(prof[j + 1][0]) + Vector3(0, prof[j + 1][1], 0)
			var out := (d0 + d1).normalized() + Vector3(0, -0.5 if j < 3 else 1.0, 0)
			_fquad(st, p00, p01, p11, p10, out, iron)
	for i in 10:
		var a0 := TAU * i / 10.0
		var a1 := TAU * (i + 1) / 10.0
		_ftri(st, at + Vector3(0, 1.68, 0), at + Vector3(cos(a0) * 0.5, 1.66, sin(a0) * 0.5), at + Vector3(cos(a1) * 0.5, 1.66, sin(a1) * 0.5),
				Vector3.UP, _glow(Color(0.35, 0.08, 0.03), 0.9))


# ---------------------------------------------------------------- past the moat

# Broken banks of basalt from the moat out to `r1`: a steep shore out of the lava, rocky ground a few metres over it,
# lava channels winding through, breaking up into islands toward the lava sea. Horn-like spires here and there.
static func _banks(n: Node3D, rng: RandomNumberGenerator, s: int, r0: float, r1: float, low: bool, B, haze) -> void:
	var lava_y := -LAVA_DROP
	var rough: FastNoiseLite = B._noise(s + 31, 0.045, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 4)
	var chan: FastNoiseLite = B._noise(s + 32, 0.012, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var isl: FastNoiseLite = B._noise(s + 33, 0.02, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var shore: FastNoiseLite = B._noise(s + 34, 0.08, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var around := 140 if low else 220
	var radial := 18 if low else 30
	var inner := PackedFloat32Array()
	var dirs := []
	for j in around:
		var a := TAU * j / around
		var d := Vector2(cos(a), sin(a))
		dirs.append(d)
		inner.append(B._rounded_square(d, r0 - 8.0, 8.0))
	var height := func(x: float, z: float, t: float) -> float:
		# t: metres past the shore line
		var tt := t + shore.get_noise_2d(x, z) * 2.5
		var land := lava_y + 2.2 + rough.get_noise_2d(x, z) * 4.5 + absf(rough.get_noise_2d(x * 2.1, z * 2.1)) * 2.0
		var up := smoothstep(-1.0, 3.5, tt)   # (the shore: a steep bank out of the lava)
		var c := absf(chan.get_noise_2d(x, z))
		var river := smoothstep(0.1, 0.05, c) * smoothstep(4.0, 12.0, tt)   # (channels, not right at the shore)
		var out := smoothstep(r1 - 70.0, r1, Vector2(x, z).length())
		var gone := smoothstep(-0.25, 0.25, out * 1.3 - 0.35 - isl.get_noise_2d(x, z))   # (islands toward the sea)
		var h := lerpf(lava_y - 2.5, land, up)
		h = lerpf(h, lava_y - 2.0, river)
		return lerpf(h, lava_y - 3.0, gone)
	var pts := []
	for i in radial + 1:
		var k := float(i) / radial
		var row := []
		for j in around:
			var d: Vector2 = dirs[j]
			var ri: float = inner[j] - 3.0
			var r := ri + (r1 - ri) * pow(k, 1.6)
			var x := d.x * r
			var z := d.y * r
			var h: float = height.call(x, z, r - inner[j])
			row.append(Vector3(x, h, z))
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in radial:
		for j in around:
			var j1 := (j + 1) % around
			var q := [pts[i][j], pts[i + 1][j], pts[i + 1][j1], pts[i][j1]]
			for tri in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var a: Vector3 = tri[0]
				var b: Vector3 = tri[1]
				var c: Vector3 = tri[2]
				if a.y < lava_y - 0.6 and b.y < lava_y - 0.6 and c.y < lava_y - 0.6:
					continue   # (all under the lava: nobody sees it)
				var order := [a, b, c]
				if (b - a).cross(c - a).y > 0.0:
					order = [a, c, b]
				for p: Vector3 in order:
					var hgt := p.y - lava_y
					var col := Color(0.12, 0.095, 0.09).lerp(Color(0.22, 0.17, 0.15), clampf(hgt / 6.0, 0.0, 1.0))
					col = col.lerp(Color(0.3, 0.12, 0.07), (1.0 - smoothstep(0.0, 1.2, hgt)) * 0.6)
					st.set_color(col)
					st.add_vertex(p)
	# horns: curved spires of rock standing out of the banks, leaning and curling (6 sides, tapering to a point)
	var spires := 8 if low else 14
	for k in spires:
		var j := rng.randi_range(0, around - 1)
		var d: Vector2 = dirs[j]
		var r: float = inner[j] + rng.randf_range(10.0, 55.0)
		var base := Vector3(d.x * r, 0, d.y * r)
		base.y = height.call(base.x, base.z, r - inner[j])
		if base.y < lava_y + 0.5:
			continue
		var h := rng.randf_range(7.0, 18.0)
		var lean := Vector3(-d.x, 0, -d.y).rotated(Vector3.UP, rng.randf_range(-0.8, 0.8)) * h * rng.randf_range(0.25, 0.55)
		_horn(st, base - Vector3(0, 1.0, 0), h, rng.randf_range(1.2, 2.6), lean, low)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Banks"
	mi.mesh = st.commit()
	mi.material_override = _rock_mat(true, haze, 0.15)
	n.add_child(mi)


# A horn of rock: a 6-sided section swept up a bending path (its top curling over along `lean`), tapering to a point.
static func _horn(st: SurfaceTool, base: Vector3, h: float, r: float, lean: Vector3, low: bool) -> void:
	var segs := 4 if low else 6
	var sides := 5 if low else 6
	var rings := []
	for i in segs + 1:
		var t := float(i) / segs
		var c := base + Vector3(0, h * t, 0) + lean * t * t
		var rr := r * pow(1.0 - t, 0.9) * (1.0 if i < segs else 0.0)
		var ring := []
		for k in sides:
			var a := TAU * k / sides + t * 0.6
			ring.append(c + Vector3(cos(a) * rr, 0, sin(a) * rr))
		rings.append([c, ring])
	var col := Color(0.15, 0.115, 0.105)
	for i in segs:
		var c0: Vector3 = rings[i][0]
		for k in sides:
			var k1 := (k + 1) % sides
			var a: Vector3 = rings[i][1][k]
			var b: Vector3 = rings[i][1][k1]
			var c: Vector3 = rings[i + 1][1][k1]
			var d: Vector3 = rings[i + 1][1][k]
			var out := ((a + b) * 0.5 - c0).normalized()
			st.set_color(col)
			_tri(st, a, b, c, out)
			if i < segs - 1:
				st.set_color(col)
				_tri(st, a, c, d, out)


# The moat's bubbles: spots round the moat (kept off the cliff's foot, wherever the rim runs, and the bank), each its own
# clock and size.
static func _moat_bubbles(n: Node3D, rng: RandomNumberGenerator, half: float, edge: float, rim: PackedFloat32Array, low: bool, haze) -> void:
	if low:
		return
	var count := 60 if Graphics.quality >= 2 else 32
	var mesh := _dome_mesh()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	var per := edge * 8.0
	var put_in := MultiFill.of(mm)
	for i in count:
		# round the square's outline, evenly with a little jitter, out into the moat
		var t := (float(i) + rng.randf_range(0.0, 0.8)) / count * per
		var side := int(t / (edge * 2.0))
		var along := fmod(t, edge * 2.0) - edge
		var out := edge + rng.randf_range(3.2, MOAT - 3.5)
		var p := Vector2(along, -out)
		match side:
			1: p = Vector2(out, along)
			2: p = Vector2(-along, out)
			3: p = Vector2(-out, -along)
		var ri: float = rim[posmod(roundi(atan2(p.y, p.x) / TAU * rim.size()), rim.size())]
		if p.length() < ri + 3.0:   # (a headland of the rim reaches out here: further out, the same share of the way to the bank)
			p = p.normalized() * lerpf(ri + 3.0, edge + MOAT - 3.0, (out - edge - 3.2) / (MOAT - 6.7))
		put_in.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x, -LAVA_DROP, p.y)))
		put_in.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(5.0, 10.0), rng.randf_range(0.5, 1.0), rng.randf()))
	put_in.done()
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "LavaBubbles"
	mmi.multimesh = mm
	mmi.extra_cull_margin = 3.0   # (each bubble wanders up to 1.2 m from its spot and grows past the unit dome)
	var m := ShaderMaterial.new()
	m.shader = _shader("bubble", BUBBLE_SHADER)
	mmi.material_override = m
	n.add_child(mmi)
	haze.mats.append([m, 0.35])


static var _dome: ArrayMesh


# A unit dome: 10 round, from a little under its equator to the top. UV.y 0 at the foot, 1 at the top.
static func _dome_mesh() -> ArrayMesh:
	if _dome != null:
		return _dome
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 5
	var sides := 10
	var lat0 := -0.35
	var pt := func(i: int, k: int) -> Vector3:
		var la := lerpf(lat0, PI * 0.5, float(i) / rings)
		var a := TAU * k / sides
		return Vector3(cos(la) * cos(a), sin(la), cos(la) * sin(a))
	for i in rings:
		for k in sides:
			var q := [pt.call(i, k), pt.call(i, k + 1), pt.call(i + 1, k + 1), pt.call(i + 1, k)]
			var v := [float(i) / rings, float(i) / rings, float(i + 1) / rings, float(i + 1) / rings]
			var idx := [[0, 1, 2], [0, 2, 3]] if i < rings - 1 else [[0, 1, 2]]
			for tri: Array in idx:
				var a: Vector3 = q[tri[0]]
				var b: Vector3 = q[tri[1]]
				var c: Vector3 = q[tri[2]]
				var order: Array = tri
				if (b - a).cross(c - a).dot(a + b + c) > 0.0:
					order = [tri[0], tri[2], tri[1]]
				for e: int in order:
					var p: Vector3 = q[e]
					st.set_normal(p.normalized())
					st.set_uv(Vector2(0.0, v[e]))
					st.add_vertex(p)
	_dome = st.commit()
	return _dome


# A small volcano standing out of the lava sea (RL note, Dec 21: they were mesas, "smaller volcanos frustum shaped vs.
# cylindrical"): a broad foot, steep sides to a wide crater, a notch in the rim facing the middle with the lava pouring
# out of it and down the face into the sea (VOLCANO_LAVA's first stream), a few thinner ones elsewhere.
static func _small_volcano(st: SurfaceTool, smoke: Array, at: Vector3, rng: RandomNumberGenerator, s: int, low: bool, B) -> void:
	# (the four dice the mesa threw, in its order: everything thrown after them stays where it was)
	var r := rng.randf_range(16.0, 26.0)
	var h := rng.randf_range(24.0, 42.0)
	var notch := rng.randf_range(4.0, 7.0)
	rng.randf()
	var sides := 18 if low else 28
	var R := r * 1.75   # (the foot)
	var H := h * 0.85
	var face := atan2(-at.z, -at.x)   # (toward the platform)
	var rough: FastNoiseLite = B._noise(s + 41, 0.5, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	# [radius share, height share]: a frustum, a little concave, its top a wide crater
	var prof := [[1.1, -0.08], [1.0, 0.0], [0.84, 0.2], [0.69, 0.45], [0.56, 0.72], [0.48, 0.92], [0.45, 1.0], [0.37, 0.93], [0.24, 0.83]]
	var rim_r := R * 0.45
	var rings := []
	for j in prof.size():
		var ring := []
		for i in sides:
			var a := TAU * i / sides
			var nz := rough.get_noise_2d(float(i) * 1.9, float(j) * 2.1)
			var rr: float = R * float(prof[j][0]) * (1.0 + nz * (0.1 if j < 6 else 0.04))
			var y: float = H * float(prof[j][1]) + nz * H * 0.035 * (1.0 if j > 0 and j < 6 else 0.0)
			if j >= 6:   # (the notch the lava pours out of)
				var off := absf(angle_difference(a, 0.0)) * rim_r
				y -= H * 0.09 * (1.0 - smoothstep(notch * 0.3, notch * 0.9, off))
			ring.append(at + Vector3(cos(a + face) * rr, y, sin(a + face) * rr))
		rings.append(ring)
	_cone(st, at, rings, prof, false, at + Vector3(0, H * 0.8, 0))
	# a thin wisp of smoke (its own dice: the scenery's are all spoken for)
	var lr := RandomNumberGenerator.new()
	lr.seed = s * 7919 + 17
	var wind := Vector3(1.0, 0, 0.35).normalized()
	var puffs := 4 if low else 7
	for k in puffs:
		var t := float(k) / puffs
		var c := at + Vector3(0, H + 2.0 + t * 26.0, 0) + wind * t * t * 30.0
		B._heap(smoke, c, rim_r * (0.13 + t * 0.2), 3, 0.8, Color(0.26, 0.13, 0.09).lerp(Color(0.2, 0.17, 0.17), t), lr, 1.2)


# The rings of a volcano into `st` with what VOLCANO_LAVA needs (see there): rings of points going up the cone from its
# foot (ring index j, prof[j][1] its height share; the rim is ring 6, the crater below it), ray i at TAU * i / sides
# round from the side facing the middle. Rock darkening down the slope, the crater's inside glowing, its floor at `floor_c`.
static func _cone(st: SurfaceTool, at: Vector3, rings: Array, prof: Array, big: bool, floor_c: Vector3) -> void:
	var sides: int = rings[0].size()
	var plus := 2.0 if big else 0.0
	var vs := []
	for j in prof.size():
		vs.append((clampf(float(prof[j][1]), 0.0, 1.0) if j <= 6 else 1.0 + 0.1 * (j - 6)) + plus)
	var c2 := Vector2(at.x, at.z)
	for j in prof.size() - 1:
		var glow := 0.0 if j < 6 else (0.6 if j == 6 else 1.0)
		var col := Color(0.13, 0.1, 0.095).lerp(Color(0.2, 0.14, 0.12), float(j) / 6.0)
		if j >= 6:
			col = Color(0.4, 0.12, 0.05)
		col.a = 1.0 - glow
		for i in sides:
			var i1 := (i + 1) % sides
			var u0 := TAU * i / sides
			var u1 := TAU * (i + 1) / sides   # (past TAU on the seam: the lava's streams run on across it)
			var q := [[rings[j][i], Vector2(u0, vs[j])], [rings[j][i1], Vector2(u1, vs[j])],
					[rings[j + 1][i1], Vector2(u1, vs[j + 1])], [rings[j + 1][i], Vector2(u0, vs[j + 1])]]
			var out := ((q[0][0] as Vector3) + (q[1][0] as Vector3)) * 0.5 - at
			out.y = 0.0
			if j >= 6:
				out = -out + Vector3(0, 100.0, 0)   # (inside the crater: facing in and up)
			_uv_tri(st, q[0], q[1], q[2], out, col, c2)
			_uv_tri(st, q[0], q[2], q[3], out, col, c2)
	var last: Array = rings[prof.size() - 1]
	var fv := 1.5 + plus
	for i in sides:
		var i1 := (i + 1) % sides
		_uv_tri(st, [floor_c, Vector2(TAU * (i + 0.5) / sides, fv)], [last[i], Vector2(TAU * i / sides, fv)],
				[last[i1], Vector2(TAU * (i + 1) / sides, fv)], Vector3.UP, _glow(Color(0.6, 0.2, 0.06)), c2)


# A triangle of [point, UV] facing `out`, with UV2 (a volcano's centre).
static func _uv_tri(st: SurfaceTool, a: Array, b: Array, c: Array, out: Vector3, col: Color, uv2: Vector2) -> void:
	var order := [a, b, c]
	if ((b[0] as Vector3) - (a[0] as Vector3)).cross((c[0] as Vector3) - (a[0] as Vector3)).dot(out) > 0.0:
		order = [a, c, b]
	for e: Array in order:
		st.set_color(col)
		st.set_uv(e[1])
		st.set_uv2(uv2)
		st.add_vertex(e[0])


# A colour that glows (ROCK_SHADER: 1 - alpha is the glow).
static func _glow(c: Color, amount := 1.0) -> Color:
	return Color(c.r, c.g, c.b, 1.0 - amount)


static func _colored_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3, col: Color) -> void:
	st.set_color(col)
	_tri(st, a, b, c, out)


# A volcano: a noisy cone out of the lava sea with a crater whose inside glows, and a column of dark smoke leaning
# with the wind (billows, Backdrop's cloud shader in dark tints, the low ones lit red from below).
static func _volcano(st: SurfaceTool, smoke: Array, at: Vector3, rng: RandomNumberGenerator, s: int, low: bool, B) -> void:
	var sides := 22 if low else 36
	var R := rng.randf_range(85.0, 140.0)
	var H := rng.randf_range(80.0, 135.0)
	var cr := R * rng.randf_range(0.12, 0.17)
	var rough: FastNoiseLite = B._noise(s + 51, 0.5, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var face := atan2(-at.z, -at.x)   # (ray 0 toward the platform: VOLCANO_LAVA puts streams on that side)
	# profile: [radius share, height share]: a concave cone to the rim, down into the crater
	var prof := [[1.05, -0.03], [0.8, 0.08], [0.6, 0.22], [0.42, 0.45], [0.27, 0.72], [0.17, 0.92], [0.13, 1.0], [0.1, 0.93], [0.05, 0.86]]
	var rings := []
	for j in prof.size():
		var ring := []
		for i in sides:
			var a := TAU * i / sides
			var k: float = prof[j][0]
			var rr := R * k
			if j >= 6:
				rr = cr * (k / 0.13)
			var nz := rough.get_noise_2d(float(i) * 1.7, float(j) * 2.3)
			rr *= 1.0 + nz * (0.12 if j < 6 else 0.05)
			var y: float = H * float(prof[j][1]) + nz * H * 0.03 * (1.0 if j > 0 and j < 6 else 0.0)
			ring.append(at + Vector3(cos(a + face) * rr, y, sin(a + face) * rr))
		rings.append(ring)
	_cone(st, at, rings, prof, true, at + Vector3(0, H * 0.84, 0))
	# the smoke: billows rising out of the crater, growing and leaning off with the wind
	var wind := Vector3(1.0, 0, 0.35).normalized()
	var puffs := 10 if low else 18
	var top := at + Vector3(0, H, 0)
	for k in puffs:
		var t := float(k) / puffs
		var c := top + Vector3(0, 6.0 + t * 120.0, 0) + wind * t * t * 190.0 + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * (3.0 + t * 18.0)
		var sz := cr * (0.7 + t * 0.9) * rng.randf_range(0.85, 1.15)
		var tint := Color(0.3, 0.12, 0.08).lerp(Color(0.2, 0.17, 0.17), smoothstep(0.0, 0.35, t))
		B._heap(smoke, c, sz, 3, 0.8, tint, rng, 1.2)


# Jagged mountains round the horizon, 520 to 950 m out, black against the glow (hazed).
static func _far_ring(st: SurfaceTool, s: int, low: bool, B) -> void:
	var ridge: FastNoiseLite = B._noise(s + 61, 0.006, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var spikes: FastNoiseLite = B._noise(s + 62, 0.02, FastNoiseLite.TYPE_CELLULAR, 1)
	spikes.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	var r0 := 520.0
	var r1 := 950.0
	var base := -LAVA_DROP - 3.0
	var around := 130 if low else 220
	var radial := 7 if low else 11
	var height := func(x: float, z: float) -> float:
		var d := Vector2(x, z).length()
		var t := clampf((d - r0) / (r1 - r0), 0.0, 1.0)
		var pk := smoothstep(0.1, 0.9, ridge.get_noise_2d(x, z) * 0.5 + 0.5)
		var sp := 1.0 - clampf(spikes.get_noise_2d(x, z) * 1.6, 0.0, 1.0)
		return base + smoothstep(0.0, 0.7, t) * (20.0 + pk * 150.0 + sp * sp * 70.0)
	var pts := []
	for i in radial + 1:
		var t := float(i) / radial
		var r := lerpf(r0, r1, pow(t, 0.8))
		var row := []
		for j in around:
			var a := TAU * j / around
			row.append(Vector3(cos(a) * r, height.call(cos(a) * r, sin(a) * r), sin(a) * r))
		pts.append(row)
	for i in radial:
		for j in around:
			var j1 := (j + 1) % around
			var q := [pts[i][j], pts[i + 1][j], pts[i + 1][j1], pts[i][j1]]
			for tri in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var a: Vector3 = tri[0]
				var b: Vector3 = tri[1]
				var c: Vector3 = tri[2]
				var col := Color(0.1, 0.08, 0.08).lerp(Color(0.16, 0.12, 0.11), clampf((a.y - base) / 160.0, 0.0, 1.0))
				_colored_tri(st, a, b, c, Vector3.UP, col)
