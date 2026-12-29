# The full-set aura of the Veiled Warden (set_auras.gd; Ted, Dec 16: every complete set gets one): "The vigil". Quiet
# and watchful, built from what he is: the orb in his cupped left hand (veiled_warden.gd ORB_SHADER, his blessing
# warden_orb: #3f86ff light, #d4e8ff at its hottest), his blue (#002055) and the eyes in the dark of his hood. He wears
# no halo (BARE_CROWN), so nothing of this sits over his head:
#   0 motes of light drawn in to his orb from all round his left side, spiralling as they come, each with a short tail
#     behind it, brightening as they near it and gone into it;
#   1 soft veils of dark light: tall gauzy curtains of his blue drifting slowly round him, faint light running down
#     their folds;
#   2 eyes in the dark: now and then a pair of calm narrow eyes in his blue opens slowly in the veils, keeps watch a
#     while and closes;
#   3 a warding ring: a faint circle of blue motes round his feet, turning slowly, a swell of light going round it;
#   4 a slow pulse: a ring of light spreading off the orb every three seconds and fading.
# Nothing veil-like stands in front of him: the veils and eyes fade where they would cover his body from the camera
# (vw_clear), so the outfit always shows. The orb is at about (-0.33, 1.12, -0.12) here (his left hand at his hip,
# standing; measured off the preview sheets). 46 sprites. Sizes, counts and speeds are first guesses, by eye. Looks
# only: no light, no sound, no gameplay.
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

const LABEL := "The vigil"
const PARTS := [20, 6, 4, 14, 2]

const HELPERS := """
const vec3 VW_ORB = vec3(-0.33, 1.12, -0.12);   // his orb (rig metres, standing)
// How much of a sprite at q (aura space) may show from this camera: less where it would stand in front of his body.
float vw_clear(vec3 q, mat4 mv) {
	vec3 v = (mv * vec4(q, 1.0)).xyz;
	vec3 b = (mv * vec4(0.0, clamp(q.y, 0.15, 1.75), 0.0, 1.0)).xyz;
	float front = smoothstep(0.0, 0.3, v.z - b.z);
	float over = 1.0 - smoothstep(0.35, 0.7, length(v.xy - b.xy));
	return 1.0 - front * over * 0.92;
}
"""

const VERTEX := """
		if (part == 0) {
			// a mote of light drawn in to his orb, spiralling as it comes, brightening, gone into it
			P = mix(3.2, 4.6, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float th = 1.5708 + hf(cy, s3 + 0.2) * 3.1416;           // (from his left side: away from his body)
			float el = (hf(cy, s3 + 0.4) - 0.45) * 1.5;
			vec3 dir = vec3(cos(el) * cos(th), sin(el), cos(el) * sin(th));
			float k = pow(max(1.0 - age, 0.0), 1.4);
			float sw = (1.0 - k) * 2.0 * (rnd > 0.5 ? 1.0 : -1.0);
			vec3 d2 = vec3(dir.x * cos(sw) - dir.z * sin(sw), dir.y, dir.x * sin(sw) + dir.z * cos(sw));
			pc = VW_ORB + d2 * (0.45 + 0.4 * hf(cy, s3 + 0.6)) * k;
			sz = 0.065 + 0.02 * hf(cy, s3 + 0.8);
			// (its heading across the sprite, for the tail: inward, turned along the spiral a little)
			vec3 hv = (MODELVIEW_MATRIX * vec4(-d2 + vec3(-d2.z, 0.0, d2.x) * 0.5 * sign(sw), 0.0)).xyz;
			vec3 upv0 = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
			vec2 uu = length(upv0.xy) > 1e-4 ? normalize(upv0.xy) : vec2(0.0, 1.0);
			ex = atan(dot(hv.xy, uu), dot(hv.xy, vec2(uu.y, -uu.x)));
			fade = smoothstep(0.0, 0.22, age) * (0.35 + 0.65 * age) * (1.0 - smoothstep(0.9, 1.0, age));
			trail = 0.0;   // (drawn in to his orb standing; moving, shed along his path like the rest)
		} else if (part == 1) {
			// a veil of dark light drifting slowly round him
			P = mix(8.0, 11.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0 + tm * 0.07;
			float r = 0.62 + 0.15 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.95 + 0.25 * hf(cy, s3 + 0.5) + 0.08 * age, sin(an) * r);
			sz = 0.85 + 0.2 * hf(cy, s3 + 0.7);
			asp = vec2(0.42, 1.0);
			fade = smoothstep(0.0, 0.3, age) * (1.0 - smoothstep(0.65, 1.0, age)) * vw_clear(pc, MODELVIEW_MATRIX);
		} else if (part == 2) {
			// a pair of calm eyes opening in the dark round his sides and back, keeping watch, closing
			P = mix(9.0, 13.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float sd = hf(cy, s3 + 0.2) > 0.5 ? 1.0 : -1.0;
			float an = 1.5708 + sd * (1.1 + 0.8 * hf(cy, s3 + 0.25));   // (at his sides, a little behind or before: +z is behind him)
			float r = 0.8 + 0.2 * hf(cy, s3 + 0.4);
			pc = vec3(cos(an) * r, 0.75 + 0.8 * hf(cy, s3 + 0.6), sin(an) * r);
			sz = 0.14;
			asp = vec2(1.0, 0.5);
			ex = smoothstep(0.1, 0.26, age) * (1.0 - smoothstep(0.55, 0.7, age));   // open (1.5 s), watching, shut
			fade = smoothstep(0.04, 0.18, age) * (1.0 - smoothstep(0.62, 0.76, age)) * vw_clear(pc, MODELVIEW_MATRIX);
		} else if (part == 3) {
			// a mote of the warding ring round his feet, turning slowly, a swell of light going round it
			trail = 0.0;    // (no life of its own: standing as built, moving shed along the path)
			ground = 1.0;   // (out of / on the ground: none in the air)
			float an = s1 * 6.2832 - tm * 0.18;
			float r = 0.58 + 0.03 * sin(tm * 0.5 + s1 * 18.0);
			pc = vec3(cos(an) * r, 0.06 + 0.04 * s2, sin(an) * r);
			sz = 0.055 + 0.02 * s3;
			rnd = s2;
			fade = 0.55 + 0.35 * sin(tm * 0.9 - s1 * 12.566);
		} else {
			// a ring of light spreading off the orb and fading
			P = 6.0; t = tm / P + s1; cy = floor(t); age = fract(t);
			pc = VW_ORB;
			sz = 0.08 + 0.4 * age;
			fade = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.35, 1.0, age)) * 0.8;
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// a bright bead with a short tail behind it
			vec2 dv = vec2(cos(md.z), sin(md.z));
			float al = dot(p, dv);
			float ac = dot(p, vec2(-dv.y, dv.x));
			float tail = exp(-ac * ac * 90.0) * exp(min(al, 0.0) * 1.6) * (1.0 - step(0.0, al)) * 0.6;
			float head = exp(-r2 * 30.0);
			a = head + tail + exp(-r2 * 6.0) * 0.18;
			col = mix(lin(vec3(0.25, 0.53, 1.0)) * 1.3, lin(vec3(0.83, 0.91, 1.0)) * 2.0, head / max(a, 0.001));
			glow = 0.95;
		} else if (part == 1) {
			// a veil: dark blue gauze hanging in soft folds, faint light running down them, its edges gone to nothing
			float n1 = vnoise(vec3(p.x * 1.2 + rnd * 9.0, p.y * 0.8 - tm * 0.12, rnd * 4.0 + tm * 0.05));
			float n2 = vnoise(vec3(p.x * 3.0 + rnd * 5.0, p.y * 1.6 + tm * 0.08, 3.0 + tm * 0.07));
			float xx = p.x + (n1 - 0.5) * 0.5 * (0.6 + 0.4 * p.y);
			float body = (1.0 - smoothstep(0.3, 0.85, abs(xx))) * smoothstep(-0.95, -0.25, p.y) * (1.0 - smoothstep(0.3, 0.95, p.y));
			float folds = pow(0.5 + 0.5 * sin(xx * 5.5 + n2 * 3.0 + rnd * 6.0), 4.0);
			float run = 0.6 + 0.4 * vnoise(vec3(xx * 4.0, p.y * 2.0 + tm * 0.35, rnd * 7.0));   // light running down
			float da = body * 0.3 * (0.75 + 0.25 * n2);
			float la = body * folds * run * 0.16;
			a = da + la;
			col = (lin(vec3(0.0, 0.07, 0.24)) * 0.7 * da + lin(vec3(0.25, 0.53, 1.0)) * la) / max(a, 0.001);
			glow = la / max(a, 0.001);
		} else if (part == 2) {
			// two narrow eyes in his blue, in a soft patch of dark
			float op = md.z;
			vec2 q = vec2(abs(p.x) - 0.42, p.y + (abs(p.x) - 0.42) * 0.25);
			float h = op * 0.5 * max(1.0 - pow(abs(q.x / 0.3), 2.0), 0.0);
			float eye = smoothstep(0.0, 0.1, h - abs(q.y));
			float halo = exp(-(q.x * q.x * 10.0 + q.y * q.y * 14.0)) * 0.35 * op;
			float ea = eye + halo;
			float sa = exp(-(p.x * p.x * 1.6 + p.y * p.y * 3.0)) * 0.3;
			a = ea + sa;
			col = (mix(lin(vec3(0.25, 0.53, 1.0)) * 1.5, lin(vec3(0.83, 0.91, 1.0)) * 2.2, eye * (1.0 - smoothstep(0.0, 0.15, abs(q.x)))) * ea
					+ lin(vec3(0.004, 0.008, 0.03)) * sa) / max(a, 0.001);
			glow = ea / max(a, 0.001);
		} else if (part == 3) {
			// a soft blue mote drawn out a little along the ring
			a = exp(-r2 * 8.0) * 0.35 + exp(-r2 * 35.0) + exp(-abs(p.y) * 14.0 - abs(p.x) * 1.8) * 0.3;
			col = mix(lin(vec3(0.25, 0.53, 1.0)) * 1.3, lin(vec3(0.72, 0.86, 1.0)) * 1.8, exp(-r2 * 30.0));
			glow = 0.95;
		} else {
			// a thin ring of blue light
			float rr = sqrt(r2);
			a = exp(-pow(abs((rr - 0.72) * 9.0), 2.0)) * 0.55;
			col = lin(vec3(0.25, 0.53, 1.0)) * 1.5;
			glow = 0.95;
		}
"""
