# The full-set aura of the Poison Arrow Demon (set_auras.gd; Ted, Dec 16: every complete set gets one): "Toxic seep",
# echoing his flame (venom_flame: effects.gd FLY_FIRE_SHADER LOOK 8, its venom_ramp from a violet-black fringe through
# toxic green and acid yellow to a pale hot heart, its dark blisters, its glowing drips). Kept apart from the Infernal
# Dragon's (crimson tongues and scales): no fire tongues here at all, only poison.
#   0 venom drips: beads swelling at his fingertips and on his belt's vials, then dropping to the ground;
#   1 toxic bubbles welling up out of a seep round his feet, thick and green with dark blisters bubbling in them,
#     rising a little, swelling, and popping softly (the skin thins into a widening ring that fades: no flash);
#   2 a sickly green mist rolling low round his feet and shins, violet in its shadows;
#   3 now and then a little skull of green vapour (the poison sign, his goofy-spooky side) rising off the mist at his
#     side or back, wavering and dissolving;
#   4 glowing venom specks drifting up round him, twinkling slowly (his flame's embers).
# His face and outfit stay clear. Sizes and counts are first guesses, by eye. Looks only: no light, no sound, no gameplay.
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

const LABEL := "Toxic seep"
# drips, bubbles, mist, skulls, specks
const PARTS := [12, 12, 9, 3, 9]   # (Dec 17, Ted: "a bit densely produced": thinned)

const HELPERS := """
// his flame's ramp (effects.gd venom_ramp): heat -> violet-black, toxic green, acid yellow-green, a pale hot heart
vec3 vd_venom(float k) {
	vec3 c = mix(vec3(0.1, 0.01, 0.14), vec3(0.08, 0.45, 0.04), smoothstep(0.05, 0.35, k));
	c = mix(c, vec3(0.45, 1.5, 0.05), smoothstep(0.35, 0.65, k));
	c = mix(c, vec3(1.7, 1.9, 0.12), smoothstep(0.65, 0.9, k));
	return mix(c, vec3(2.4, 2.5, 1.2), smoothstep(0.95, 1.2, k));
}
// a skull (p about -1..1, y up): > 0 inside its bone, the eyes and nose cut out
float vd_skull(vec2 p) {
	float head = 1.0 - length((p - vec2(0.0, 0.18)) / vec2(0.62, 0.58));
	float jaw = 1.0 - max(abs(p.x) / 0.38, abs(p.y + 0.38) / 0.24);
	float v = max(head, jaw * 0.6);
	vec2 e = vec2(abs(p.x) - 0.24, p.y - 0.08);
	float eye = 1.0 - length(e / vec2(0.17, 0.15));
	float nose = 1.0 - max(abs(p.x) / 0.07 + (p.y + 0.12) / 0.12, -(p.y + 0.12) / 0.06);
	float teeth = (1.0 - smoothstep(0.0, 0.03, abs(p.y + 0.36))) * step(abs(p.x), 0.3) * (0.5 + 0.5 * step(0.5, fract(p.x * 6.0 + 0.5)));
	return min(min(v, -eye * 0.8), -nose * 0.8) - teeth * 0.4;
}
"""

const VERTEX := """
		if (part == 0) {
			// a bead of venom swelling at a fingertip or on a vial at his belt, then dropping, drawn out as it falls
			P = mix(2.2, 3.2, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float side = hf(cy, s3 + 0.1) < 0.5 ? -1.0 : 1.0;
			float src = hf(cy, s3 + 0.2);
			vec3 o = src < 0.6 ? vec3(side * (0.36 + 0.05 * hf(cy, s3 + 0.3)), 0.74, -0.03 + 0.06 * hf(cy, s3 + 0.4))
					: vec3(side * (0.14 + 0.06 * hf(cy, s3 + 0.3)), 0.86, -0.13);
			float tf = max(age - 0.4, 0.0) * P;   // (seconds since it let go)
			pc = o + vec3(0.0, -4.9 * tf * tf, 0.0);
			sz = 0.05 * (0.5 + 0.5 * smoothstep(0.0, 0.4, age));
			asp = vec2(1.0, 1.0 + min(9.8 * tf * 0.35, 1.3));
			ex = tf;
			fade = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.0, 0.05, 0.04 - pc.y));
			pc.y = max(pc.y, 0.04);
		} else if (part == 1) {
			// a toxic bubble welling up out of the seep round his feet, rising a little, swelling, popping
			ground = 1.0;   // (out of / on the ground: none in the air)
			P = mix(2.4, 3.8, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 3.0;
			float r = 0.2 + 0.38 * hf(cy, s3 + 0.3);
			float hi = hf(cy, s3 + 0.5);
			float rise = 0.08 + 0.45 * hi * hi;
			pc = vec3(cos(an) * r + sin(age * 6.0 + rnd * 9.0) * 0.02, 0.03 + rise * smoothstep(0.0, 0.85, age), sin(an) * r);
			sz = (0.045 + 0.045 * hf(cy, s3 + 0.7)) * (0.55 + 0.45 * smoothstep(0.0, 0.8, age)) * (1.0 + 0.35 * smoothstep(0.84, 1.0, age));
			ex = smoothstep(0.84, 1.0, age);   // its pop
			fade = smoothstep(0.0, 0.12, age);
		} else if (part == 2) {
			// a roll of sickly mist low round his feet, drifting out and thinning
			P = mix(4.5, 6.5, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s1 * 6.2832 + rnd + age * 0.5;
			float r = 0.22 + 0.34 * age;
			pc = vec3(cos(an) * r, 0.12 + 0.1 * rnd + age * 0.1, sin(an) * r);
			sz = 0.32 + 0.26 * age;
			asp = vec2(1.15, 0.7);
			fade = smoothstep(0.0, 0.3, age) * (1.0 - smoothstep(0.5, 1.0, age));
		} else if (part == 3) {
			// now and then a little vapour skull rising off the mist at his side or back, wavering, dissolving
			P = mix(7.0, 9.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = 3.14159 * (0.15 + 0.7 * hf(cy, s3 + 0.2)) * (hf(cy, s3 + 0.4) < 0.5 ? 1.0 : -1.0) + 1.5708;   // (never in front of him)
			float live = step(hf(cy, s3 + 0.6), 0.7);   // (some lives it doesn't come at all)
			float r = 0.55 + 0.1 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r + sin(age * 5.0 + rnd * 9.0) * 0.04, 0.3 + age * 1.0, sin(an) * r);
			sz = 0.13 + 0.03 * rnd;
			asp = vec2(1.0, 1.3);
			fade = smoothstep(0.05, 0.3, age) * (1.0 - smoothstep(0.55, 0.95, age)) * live * 0.85;
		} else {
			// a speck of glowing venom drifting up round him, wandering, twinkling slowly
			P = mix(3.0, 4.6, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0 + age * 0.8;
			float r = 0.36 + 0.3 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r + sin(age * 5.0 + rnd * 9.0) * 0.05, 0.08 + age * 1.15 + 0.2 * hf(cy, s3 + 0.6), sin(an) * r);
			sz = 0.026 + 0.014 * hf(cy, s3 + 0.8);
			fade = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.6, 1.0, age)) * (0.75 + 0.25 * sin(tm * (2.0 + 2.5 * s2) + s3 * 40.0));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// a drop of venom: a glowing bead, drawn out above while it falls, a hot glint in it
			float r3 = p.x * p.x + p.y * p.y * (p.y > 0.0 ? (md.z > 0.0 ? 0.3 : 0.85) : 1.0);
			a = exp(-r3 * 7.0) * 0.4 + exp(-r3 * 28.0);
			col = vd_venom(0.72 + 0.35 * exp(-r3 * 28.0));
			glow = 0.6;
		} else if (part == 1) {
			// a toxic bubble: thick and green, dark blisters drifting in it, a glossy rim and a highlight; popping,
			// its skin thins into a ring that widens and fades
			float pop = md.z;
			float wb = sin(tm * 4.0 + rnd * 30.0) * 0.05;
			vec2 q = vec2(p.x * (1.0 + wb), p.y * (1.0 - wb));
			float r = length(q);
			float R = 0.7 + 0.2 * pop;
			float inside = 1.0 - smoothstep(R - 0.05, R, r);
			float blis = smoothstep(0.55, 0.72, vnoise(vec3(q * 3.2 + rnd * 7.0, tm * 0.6 + rnd * 3.0)));
			float rim = exp(-pow(abs((r - R + 0.04) * 12.0), 2.0));
			float hl = exp(-dot(q - vec2(-0.25, 0.3), q - vec2(-0.25, 0.3)) * 50.0);
			float h = 0.48 + 0.18 * (1.0 - r) - blis * 0.3 + rim * 0.15;
			a = (inside * (0.75 - 0.6 * pop) + rim * 0.3 * (1.0 + pop) + hl * 0.7 * (1.0 - pop)) * (1.0 - pop * pop);
			col = mix(vd_venom(h), lin(vec3(0.95, 1.0, 0.7)) * 1.2, hl * (1.0 - pop));
			glow = 0.3 + 0.35 * smoothstep(0.45, 0.8, h) + 0.2 * hl;
		} else if (part == 2) {
			// mist: a soft rolling billow, acid green where it's thick, violet in its shadows
			float b = vnoise(vec3(p * 1.7 + rnd * 20.0, tm * 0.35 + rnd * 3.0)) * 0.62 + vnoise(vec3(p * 4.0 + 7.0, tm * 0.5 + rnd * 5.0)) * 0.38;
			float e = length(p) * 1.35 + (b - 0.5) * 0.85;
			float th = 1.0 - smoothstep(0.0, 0.9, e);
			a = (1.0 - smoothstep(0.2, 0.95, e)) * 0.34;
			col = mix(lin(vec3(0.24, 0.16, 0.32)) * 0.7, vd_venom(0.46) * 0.75, clamp(th * 1.3 + (b - 0.5), 0.0, 1.0));
			glow = 0.2 + 0.25 * th;
		} else if (part == 3) {
			// a skull of green vapour: soft wavering edges, its eyes and nose dark hollows, a wisp trailing under it
			vec2 q = p + vec2(sin(p.y * 4.0 + tm * 1.6 + rnd * 9.0) * 0.06, 0.12);
			float n = vnoise(vec3(q * 3.0 + rnd * 9.0, tm * 0.7));
			float v = vd_skull(q * 1.15) + (n - 0.5) * 0.22;
			float sk = smoothstep(0.0, 0.18, v);
			float wy = clamp((-0.55 - p.y) / 0.4, 0.0, 1.0);
			float wisp = exp(-abs(p.x - sin(p.y * 6.0 + tm * 1.4) * 0.08) * 12.0) * wy * (1.0 - wy) * 2.0 * (0.6 + 0.4 * n);
			a = clamp(sk * 0.68 + wisp * 0.3, 0.0, 1.0);
			col = vd_venom(0.36 + 0.14 * sk + 0.08 * n);
			glow = 0.3;
		} else {
			// a speck of venom: a soft glow round a hot point
			a = exp(-r2 * 6.0) * 0.45 + exp(-r2 * 28.0);
			col = vd_venom(0.8 + 0.3 * exp(-r2 * 28.0));
			glow = 0.85;
		}
"""
