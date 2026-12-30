# The full-set aura of the Deep Lure (Vesper) (set_auras.gd; Ted, Dec 16: every complete set gets one): "Abyssal
# glow", the deep sea round her, echoing her flame (abyss_glow: effects.gd FLY_FIRE_SHADER LOOK 2, its abyss_ramp of
# navy, teal and cyan with violet fringes, its glowing bells and wandering motes of light):
#   0 motes of bioluminescent light wandering slowly round her, each pulsing softly in its own time (0.2-0.5 Hz);
#   1 little jellyfish (her bell skirt's pearl-violet, a cyan rim) rising round her, pumping their bells, tentacles
#     trailing;
#   2 two anglerfish lure-lights (her crown's bulb) bobbing slowly round her at hand height, each on a fine stalk;
#   3 slow bubbles wobbling up;
#   4 marine snow: pale flecks sinking slowly through her light;
#   5 a deep indigo murk pooling round her feet.
# Nothing above her shoulders in front: her face and outfit stay clear. Sizes and counts are first guesses, by eye.
# Looks only: no light, no sound, no gameplay.
#
# How an aura file works. set_auras.gd builds one shader per aura from its SHADER, with this file's code pasted into
# its LOOK 100 branch (vertex and fragment) and HELPERS before vertex(). One MultiMesh of camera-facing quads per body;
# each quad's part is its place in PARTS (PARTS = how many sprites of each part; Low graphics keeps about 55%).
#   VERTEX: in scope c (INSTANCE_CUSTOM), part (int), s1 its phase 0..1 spread evenly through its part, s2 and s3 its
#     own random numbers, tm (TIME). Set: pc (its middle, rig metres: feet at 0, about 1.84 m tall, facing -z), sz (its
#     size in m), asp (width and height, times sz), age (0..1 through this life), rnd (a random number for this life),
#     ex (anything else, reaches the fragment as md.z), fade (how much shows, 0..1). P, t, cy are declared for the
#     usual life loop: P = seconds a life; t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3).
#   Left behind (Dec 17): a sprite with a life is drawn where the body was when it was born (set_auras.gd header).
#     VERTEX may set ago (seconds since born) or trail = 0.0 (no life of its own, an orbit: standing it stays round the
#     body as built, moving it is shed along the path in lives of `shed` s) or trail = -1.0 (placed by hand: nothing
#     moves it); ground = 1.0 (lies on or comes out of the ground: only where the body stood on the ground then);
#     patch = R (a patch of radius R lying flat on the ground at pc). aura_ground(ago) 1 on the ground then, 0 in the
#     air; aura_speed(ago) and cur_speed are how fast the body went then / goes now (m/s).
#   FRAGMENT: in scope p (-1..1 across the sprite, y up), age, rnd, md (md.z = ex), tm, r2 = dot(p, p). Set a (its
#     coverage), col (its colour, linear; hexes through lin()), glow (the share that adds light, 0..1). The shader
#     fades every sprite to nothing by the square's edge, into what it touches and past ~35 m, and never lets it
#     shrink under ~2 px.
#   Shared helpers: ih, hf(cy, s), h3(vec3), vnoise(vec3), lin(vec3), spectrum(t), prism_ramp, dragon_ramp,
#     magma_ramp, frost_ramp, cells(vec2), tongue(p, rnd, tt, age, fork). Name any function of your own with a
#     prefix of this aura's (no clashes). No sin hash for noise; no flashes (anything that brightens does it over a
#     good part of a second, under 1 Hz).
extends RefCounted

const LABEL := "Abyssal glow"
# motes, jellyfish, lure-lights, bubbles, marine snow, murk
const PARTS := [15, 6, 2, 9, 9, 5]   # (Dec 17, Ted: "a bit densely produced": thinned)

const HELPERS := """
// her flame's ramp (effects.gd abyss_ramp): heat -> navy, teal, cyan, a pale cyan heart; violet at the fringes
vec3 dl_abyss(float k) {
	vec3 c = mix(vec3(0.03, 0.05, 0.28), vec3(0.01, 0.36, 0.48), smoothstep(0.0, 0.35, k));
	c = mix(c, vec3(0.04, 1.0, 1.05), smoothstep(0.35, 0.72, k));
	c = mix(c, vec3(0.7, 2.1, 2.1), smoothstep(0.8, 1.15, k));
	return c + vec3(0.2, 0.06, 0.45) * (1.0 - smoothstep(0.0, 0.4, k));
}
"""

const VERTEX := """
		if (part == 0) {
			// motes of light wandering round her, slowly drifting up, pulsing softly each in its own time
			P = mix(5.0, 8.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0 + age * (0.5 + 0.4 * s2) * (s2 > 0.5 ? 1.0 : -1.0);
			float r = 0.42 + 0.3 * hf(cy, s3 + 0.3);
			float y0 = 0.1 + 0.9 * pow(max(hf(cy, s3 + 0.5), 0.0), 1.3);
			pc = vec3(cos(an) * r + sin(age * 4.0 + rnd * 9.0) * 0.05, y0 + age * 0.3 + sin(age * 3.0 + rnd * 7.0) * 0.05,
					sin(an) * r + cos(age * 3.4 + rnd * 5.0) * 0.05);
			sz = 0.035 + 0.025 * hf(cy, s3 + 0.7);
			ex = 0.5 + 0.5 * sin(tm * (1.3 + 1.6 * s2) + s3 * 40.0);   // its pulse (0.2-0.5 Hz)
			fade = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.7, 1.0, age)) * (0.6 + 0.4 * ex);
		} else if (part == 1) {
			// a little jellyfish rising round her, its bell pumping (a slow beat: each squeeze lifts it a little)
			P = mix(9.0, 12.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float beat = fract(tm * (0.45 + 0.15 * s2) + rnd);
			float sq = smoothstep(0.0, 0.18, beat) * (1.0 - smoothstep(0.18, 0.85, beat));
			float an = s3 * 6.2832 + rnd * 2.5 + age * 0.8;
			float r = 0.52 + 0.14 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.18 + age * 1.0 + 0.025 * (beat - sq), sin(an) * r);
			sz = 0.17 + 0.05 * hf(cy, s3 + 0.6);
			asp = vec2(0.8, 1.3);
			ex = sq;
			fade = smoothstep(0.0, 0.18, age) * (1.0 - smoothstep(0.7, 1.0, age));
		} else if (part == 2) {
			// a lure-light: her crown's glowing bulb on a fine stalk, going slowly round her at hand height, bobbing
			trail = 0.0;    // (no life of its own: standing as built, moving shed along the path)
			float an = s1 * 6.2832 + tm * 0.2;
			pc = vec3(cos(an) * 0.64, 0.92 + 0.06 * sin(tm * 1.1 + s1 * 9.0), sin(an) * 0.64);
			sz = 0.2;
			asp = vec2(0.7, 1.3);
			rnd = s1 < 0.5 ? 1.0 : -1.0;   // (which way its stalk bends)
			ex = 0.5 + 0.5 * sin(tm * 1.5 + s1 * 20.0);   // its glow breathing (0.24 Hz)
			fade = 1.0;
		} else if (part == 3) {
			// a bubble wobbling slowly up, growing a little as it goes
			P = mix(5.0, 7.5, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0;
			float r = 0.36 + 0.32 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r + sin(age * 9.0 + rnd * 7.0) * 0.025, 0.05 + age * 1.25, sin(an) * r + cos(age * 8.0 + rnd * 5.0) * 0.025);
			sz = (0.022 + 0.022 * hf(cy, s3 + 0.6)) * (0.8 + 0.4 * age);
			fade = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.8, 1.0, age));
		} else if (part == 4) {
			// marine snow: a pale fleck sinking slowly, drifting
			P = mix(7.0, 10.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0 + age * 0.4;
			float r = 0.35 + 0.45 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r + sin(age * 5.0 + rnd * 9.0) * 0.05, 1.35 - age * 1.3, sin(an) * r);
			sz = 0.016 + 0.01 * hf(cy, s3 + 0.6);
			fade = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.8, 1.0, age)) * 0.8;
		} else {
			// the deep's murk pooling round her feet, spreading and thinning
			P = mix(5.0, 7.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s1 * 6.2832 + rnd;
			float r = 0.2 + 0.32 * age;
			pc = vec3(cos(an) * r, 0.08 + 0.04 * rnd, sin(an) * r);
			sz = 0.34 + 0.24 * age;
			asp = vec2(1.0, 0.55);
			fade = smoothstep(0.0, 0.3, age) * (1.0 - smoothstep(0.55, 1.0, age));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// a mote: a soft glow, a bright point; one in four a violet one, as her flame's fringes
			a = exp(-r2 * 5.0) * 0.5 + exp(-r2 * 26.0);
			col = dl_abyss(0.8 + 0.3 * md.z + exp(-r2 * 26.0) * 0.2);
			if (rnd < 0.25) {
				col = mix(col, lin(vec3(0.62, 0.5, 1.0)) * 1.6, 0.6);
			}
			glow = 0.85;
		} else if (part == 1) {
			// a jellyfish: a see-through pearl-violet bell (md.z its squeeze), canals glowing down it, a bright cyan
			// rim, four fine tentacles trailing and swaying under it
			float sq = md.z;
			float bw = 0.62 * (1.0 - 0.2 * sq);
			float bh = 0.42 * (1.0 + 0.16 * sq);
			vec2 q = (p - vec2(0.0, 0.3)) / vec2(bw, bh);
			float e = length(q);
			float under = q.y + 0.25 - 0.2 * q.x * q.x;   // (its underside: a shallow arch)
			float bell = (1.0 - smoothstep(0.86, 1.0, e)) * smoothstep(0.0, 0.12, under);
			float rim = exp(-pow(abs((e - 0.9) * 8.0), 2.0)) * smoothstep(-0.05, 0.1, under) + exp(-pow(abs(under * 9.0), 2.0)) * (1.0 - smoothstep(0.8, 1.0, e)) * 0.7;
			float canal = pow(abs(cos(atan(q.x, q.y + 0.9) * 5.0)), 10.0) * bell * (1.0 - smoothstep(0.3, 0.95, e)) * 0.6;
			float tent = 0.0;
			float yy = 0.1 - p.y;   // (0 at the bell's lip, growing downward)
			if (yy > 0.0) {
				for (int i = 0; i < 4; i++) {
					float x0 = (float(i) - 1.5) * 0.17 * (1.0 - 0.25 * sq);
					float wx = x0 + sin(yy * 4.5 - tm * 1.8 + float(i) * 1.7 + rnd * 9.0) * 0.08 * yy;
					tent += exp(-abs(p.x - wx) * 38.0) * (1.0 - smoothstep(0.3, 1.0, yy));
				}
			}
			a = min(bell * 0.4 + rim * 0.7 + canal + tent * 0.55, 1.0);
			col = mix(lin(vec3(0.5, 0.38, 0.85)), dl_abyss(0.85 + 0.1 * sq), clamp(rim + canal + tent * 0.6, 0.0, 1.0));
			glow = 0.45 + 0.4 * clamp(rim + canal, 0.0, 1.0);
		} else if (part == 2) {
			// the lure: a bright bulb low in the sprite, a soft halo round it, its stalk bending up out of the top
			// (b in the sprite's own proportions, so the bulb is round: a drop, a little pointed at its top)
			vec2 b = vec2(p.x * 0.54, p.y + 0.45);
			float lb = length(b - vec2(0.0, 0.03 * smoothstep(0.0, 0.12, b.y)));
			float bulb = (1.0 - smoothstep(0.1, 0.135, lb + max(b.y, 0.0) * 0.35)) * 0.9 + exp(-dot(b, b) * 400.0) * 0.5;
			float halo = exp(-dot(b, b) * 22.0) * (0.22 + 0.12 * md.z);
			float fy = clamp((p.y + 0.32) / 1.3, 0.0, 1.0);
			float fx = rnd * 0.3 * fy * fy;
			float stalk = exp(-abs(p.x - fx) * 30.0) * smoothstep(-0.38, -0.3, p.y) * (1.0 - smoothstep(0.3, 0.95, fy)) * 0.65;
			a = min(bulb + halo + stalk, 1.0);
			vec3 cb = mix(lin(vec3(0.91, 1.0, 1.0)), dl_abyss(0.8), 0.5 * smoothstep(0.05, 0.13, lb)) * (0.8 + 0.2 * md.z);
			vec3 ch = dl_abyss(0.62);
			vec3 cs = dl_abyss(0.4);
			col = (cb * bulb + ch * halo + cs * stalk) / max(bulb + halo + stalk, 1e-4);
			glow = (bulb * 0.85 + halo * 0.9 + stalk * 0.45) / max(bulb + halo + stalk, 1e-4);
		} else if (part == 3) {
			// a bubble: a thin bright skin, all but clear inside, a highlight up one side, wobbling
			float wb = sin(tm * 5.0 + rnd * 30.0) * 0.06;
			vec2 q = vec2(p.x * (1.0 + wb), p.y * (1.0 - wb));
			float r = length(q);
			float rim = exp(-pow(abs((r - 0.62) * 10.0), 2.0));
			float hl = exp(-dot(q - vec2(-0.24, 0.26), q - vec2(-0.24, 0.26)) * 45.0);
			a = rim * 0.7 + (1.0 - smoothstep(0.58, 0.62, r)) * 0.1 + hl * 0.9;
			col = mix(dl_abyss(0.62 + rim * 0.2), lin(vec3(0.85, 1.0, 1.0)) * 1.3, hl);
			glow = 0.5 + 0.3 * hl;
		} else if (part == 4) {
			// a fleck of marine snow, caught in her light
			a = exp(-r2 * 9.0) * 0.5 + exp(-r2 * 36.0) * 0.6;
			col = mix(lin(vec3(0.78, 0.86, 0.9)), lin(vec3(0.6, 0.95, 1.0)), rnd) * 0.8;
			glow = 0.45;
		} else {
			// murk: a soft billow of deep indigo, a faint teal light deep in it
			float b = vnoise(vec3(p * 1.6 + rnd * 20.0, tm * 0.3 + rnd * 3.0)) * 0.65 + vnoise(vec3(p * 3.6 + 7.0, tm * 0.45)) * 0.35;
			float e = length(p) * 1.35 + (b - 0.5) * 0.8;
			a = (1.0 - smoothstep(0.2, 0.95, e)) * 0.4;
			col = mix(lin(vec3(0.1, 0.12, 0.32)), lin(vec3(0.18, 0.14, 0.45)), b) + dl_abyss(0.5) * 0.25 * (1.0 - smoothstep(0.0, 0.6, e));
			glow = 0.2;
		}
"""
