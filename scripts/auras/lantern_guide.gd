# The full-set aura of the Lantern Guide (set_auras.gd; Ted, Dec 16: every complete set gets one): "Lighting the way".
# The old wayfinder's own lights, from his lantern (lantern_guide_staff.gd: brass, #ffb54d glow, #fff2c2 flame) and his
# crown, the Wayfinder's wreath (gold thorns set with little lantern lights and firefly glows), and his golden eagle:
#   0 will-o'-wisps: warm lights slipping out of his lantern and drifting off ahead of him and round him, low, bobbing;
#   1 a path of light: little warm pools on the ground leading on ahead of him, left, right, left like footsteps, a slow
#     wave of light walking out along them (it fades while he runs: the aura leans back and would lift it off the ground);
#   2 golden-eagle feathers (lantern_guide_eagle.gd's browns and tawny gold, a pale band near the tip) see-sawing down
#     off his right shoulder and wings to the ground;
#   3 fireflies like the wreath's, wandering lazily round him, glowing up and down slowly;
#   4 moths of light fluttering round the lantern (as the blessing's).
# The lantern hangs at about (-0.39, 1.53, -0.15) here (his left side, in front: measured off LG_StaffMount /
# LanternLight standing). 44 sprites. Sizes, counts and speeds are first guesses, by eye. Looks only: no light, no sound,
# no gameplay.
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

const LABEL := "Lighting the way"
const PARTS := [8, 10, 7, 14, 5]

const HELPERS := """
const vec3 LG_LAMP = vec3(-0.39, 1.53, -0.15);   // his lantern (rig metres, standing)
"""

const VERTEX := """
		if (part == 0) {
			// a will-o'-wisp: out of the lantern, drifting off ahead of him or round him low, bobbing, and fading away
			P = mix(7.0, 9.5, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float dirn = hf(cy, s3 + 0.7) > 0.5 ? 1.0 : -1.0;
			float an = -1.5708 + (rnd - 0.5) * 3.4 + age * (0.7 + 0.5 * hf(cy, s3 + 0.2)) * dirn;
			float r = 0.55 + 0.3 * hf(cy, s3 + 0.4);
			vec3 orbit = vec3(cos(an) * r, 0.3 + 0.7 * hf(cy, s3 + 0.5) + 0.07 * sin(tm * 1.3 + rnd * 9.0), sin(an) * r);
			pc = mix(LG_LAMP, orbit, smoothstep(0.0, 0.42, age));
			sz = 0.17 + 0.06 * hf(cy, s3 + 0.9);
			fade = smoothstep(0.02, 0.16, age) * (1.0 - smoothstep(0.7, 1.0, age)) * (0.86 + 0.14 * sin(tm * 2.2 + s3 * 30.0));
		} else if (part == 1) {
			// a pool of warm light on the ground, one of a winding path of them leading on ahead of him, left and right
			trail = 0.0;    // (no life of its own: standing as built, moving shed along the path)
			ground = 1.0;   // (out of / on the ground: none in the air)
			float k = floor(s1 * 10.0 + 0.001);
			float d = (k + 0.5) / 10.0;
			float side = mod(k, 2.0) < 0.5 ? -1.0 : 1.0;
			float bend = sin(tm * 0.11 + 1.3) * 0.5;   // (the path winds slowly one way and the other, a minute round)
			pc = vec3(side * 0.1 + bend * d * d * 0.9, 0.035, -0.3 - d * 1.05);
			sz = 0.26 - 0.07 * d;
			asp = vec2(1.0, 0.32);
			float w = fract(tm / 4.5 - d * 0.9);       // a wave of light walking out along it every 4.5 s
			ex = smoothstep(0.0, 0.18, w) * (1.0 - smoothstep(0.18, 0.85, w));
			rnd = s2;
			vec3 upw = normalize(MODEL_MATRIX[1].xyz);
			fade = (0.25 + 0.75 * ex) * (1.0 - 0.5 * smoothstep(0.6, 1.0, d)) * (1.0 - smoothstep(0.004, 0.03, 1.0 - upw.y));
		} else if (part == 2) {
			// a golden-eagle feather shed off his right shoulder or his wings, see-sawing down to the ground
			P = mix(6.5, 9.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = -0.6 + 2.8 * rnd;                 // (round his right side and back: +x his right, +z behind)
			float r = 0.3 + 0.25 * hf(cy, s3 + 0.3) + 0.3 * age;
			float y0 = 1.45 + 0.4 * hf(cy, s3 + 0.5);
			float rock = sin(age * P * 1.5 + rnd * 6.0);
			float sw = rock * 0.12;
			vec3 out1 = vec3(cos(an), 0.0, sin(an));
			vec3 tan1 = vec3(-sin(an), 0.0, cos(an));
			pc = out1 * r + tan1 * sw + vec3(0.0, mix(y0, 0.03, smoothstep(0.0, 0.9, age)) + abs(rock) * 0.03, 0.0);
			sz = 0.11 + 0.025 * hf(cy, s3 + 0.8);
			ex = rnd * 6.2832 * 0.25 - 0.4 + rock * 0.55;   // its tilt, rocking as it falls
			fade = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.84, 1.0, age));
		} else if (part == 3) {
			// a firefly, as the wreath's, wandering lazily round him and glowing up and down slowly
			P = mix(5.0, 7.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0 + age * 0.8 * (rnd > 0.5 ? 1.0 : -1.0);
			float r = 0.45 + 0.4 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r + 0.08 * sin(tm * 0.9 + rnd * 11.0), 0.2 + 1.35 * hf(cy, s3 + 0.6) + 0.15 * sin(age * 4.0 + rnd * 5.0),
					sin(an) * r + 0.08 * cos(tm * 0.8 + rnd * 7.0));
			sz = 0.042;
			fade = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.75, 1.0, age)) * (0.7 + 0.3 * sin(tm * 1.9 + s3 * 40.0));
		} else {
			// a moth of light fluttering round his lantern
			trail = 0.0;    // (no life of its own: standing as built, moving shed along the path)
			float an = s1 * 6.2832 + tm * (0.7 + 0.3 * s2) * (s3 > 0.5 ? 1.0 : -1.0);
			float r = 0.14 + 0.05 * sin(tm * 0.6 + s2 * 9.0);
			pc = LG_LAMP + vec3(cos(an) * r - 0.04, 0.05 * sin(tm * 1.1 + s3 * 7.0) + 0.04 * sin(an * 2.0), sin(an) * r);
			sz = 0.06;
			ex = tm * 5.0 + s2 * 20.0;   // its wingbeat (0.8 a second)
			rnd = s3;
			fade = 1.0;
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// a wisp: a warm bead of lantern light in a soft haze
			float core = exp(-r2 * 38.0);
			a = exp(-r2 * 4.5) * 0.28 + exp(-r2 * 14.0) * 0.45 + core;
			col = mix(lin(vec3(1.0, 0.62, 0.22)) * 1.3, lin(vec3(1.0, 0.95, 0.8)) * 2.2, smoothstep(0.1, 0.9, core));
			glow = 0.95;
		} else if (part == 1) {
			// a pool of warm light, brighter and paler at its heart while the wave is on it
			float e = exp(-r2 * 3.2);
			a = e * (0.4 + 0.45 * exp(-r2 * 9.0));
			col = mix(lin(vec3(1.0, 0.58, 0.2)) * 1.1, lin(vec3(1.0, 0.86, 0.55)) * 1.8, md.z * exp(-r2 * 4.0));
			glow = 0.92;
		} else if (part == 2) {
			// a feather: a long vane each side of a pale quill, tawny gold at its root, dark brown at its tip with a pale band
			float ang = md.z;
			vec2 q = vec2(p.x * cos(ang) - p.y * sin(ang), p.x * sin(ang) + p.y * cos(ang));
			float y = (q.y + 0.85) / 1.7;
			float w = 0.24 * pow(max(sin(3.14159 * clamp(y, 0.0, 1.0)), 0.0), 0.55) * (q.x > 0.0 ? 0.72 : 1.0);
			w *= 1.0 - 0.3 * smoothstep(0.85, 1.0, y);
			float vane = smoothstep(0.0, 0.035, w - abs(q.x)) * step(0.04, y);
			float quill = (1.0 - smoothstep(0.018, 0.03, abs(q.x))) * step(-0.1, y) * step(y, 0.97);
			float barbs = 0.86 + 0.14 * sin((q.y - abs(q.x) * 1.6) * 38.0 + rnd * 9.0);
			vec3 c = mix(lin(vec3(0.81, 0.62, 0.31)), lin(vec3(0.61, 0.43, 0.22)), smoothstep(0.15, 0.55, y));
			c = mix(c, lin(vec3(0.25, 0.16, 0.09)), smoothstep(0.6, 0.85, y));
			c = mix(c, lin(vec3(0.79, 0.7, 0.57)), exp(-pow(abs((y - 0.66) * 14.0), 2.0)) * 0.7);
			c *= barbs * (0.85 + 0.25 * smoothstep(0.0, 0.25, -q.x / max(w, 0.01)));   // (the near half a little lit)
			a = max(vane, quill * 0.9);
			col = mix(c, lin(vec3(0.95, 0.88, 0.72)), quill * (1.0 - vane * 0.6));
			glow = 0.06;
		} else if (part == 3) {
			// a firefly: a tiny warm green-gold light
			a = exp(-r2 * 7.0) * 0.32 + exp(-r2 * 30.0);
			col = mix(lin(vec3(1.0, 0.9, 0.48)), lin(vec3(0.88, 1.0, 0.5)), rnd) * 1.7;
			glow = 0.95;
		} else {
			// a moth of light: two pairs of soft wings, opening and closing, round a bright little body
			float open = 0.78 + 0.22 * cos(md.z);
			vec2 q = vec2(abs(p.x) / open, p.y);
			float fw = exp(-(dot(q - vec2(0.42, 0.2), q - vec2(0.42, 0.2))) * 9.0);
			float hw = exp(-(dot(q - vec2(0.3, -0.3), q - vec2(0.3, -0.3))) * 14.0);
			float bd = exp(-(p.x * p.x * 60.0 + p.y * p.y * 9.0));
			a = (fw * 0.75 + hw * 0.55) * 0.8 + bd + exp(-r2 * 3.5) * 0.15;
			col = mix(lin(vec3(1.0, 0.8, 0.5)) * 1.3, lin(vec3(1.0, 0.96, 0.84)) * 2.0, bd / max(a, 0.01));
			glow = 0.95;
		}
"""
