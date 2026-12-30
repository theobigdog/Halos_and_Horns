# The full-set aura of the Rainbow Keeper (set_auras.gd; Dec 17, Ted: "produce a fun aura effect for her ... swapping
# the Alchemist's bubbles (not the weird shapes in the background) over to this skin instead?"). Looks only: no light,
# no sound, no gameplay. Built from her own look (rainbow_keeper.gd: a bright candy rainbow on everything she wears, a
# rainbow with a cloud at each end stitched on her dress and sewn on her satchel; her rainbow, rainbow_keeper_head.gd
# RAINBOW_CODE: cherry red, tangerine, sunshine, grass, azure, violet; her blessing rainbow_bubble):
#   - 0 soap bubbles drifting up round her from her skirt and hands (the Alchemist's bubbles, moved here from
#     alchemist.gd): glassy, a thin film of her rainbow swirling slowly round each one's rim and across its face, a white
#     highlight, swelling a little as they thin away (no pop: a flash);
#   - 1 little rainbows popping up round her feet: each arches up out of a puff of cloud, drawn from one end over to the
#     other (about a second), stands a moment, and is taken in again from the end it started at into the far cloud;
#   - 2 a rainbow shimmer: a few tiny glints, each one of her six colours, drifting round her with a slow, shallow
#     twinkle (0.5 Hz).
# Her ribbon rainbow already streams out behind her when she runs (rainbow_trail.gd, dressed with her full set): this
# aura leaves it alone. Everything here is left behind where it was born when she runs (set_auras.gd).
# Sizes, counts and speeds are first guesses, by eye.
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
#     air; aura_speed(ago) and cur_speed are how fast the body went then / goes now (m/s); aura_went(ago) is which way
#     too, up and down as well, along the axes the body had then (-z the way it faced).
#   FRAGMENT: in scope p (-1..1 across the sprite, y up), age, rnd, md (md.z = ex), tm, r2 = dot(p, p). Set a (its
#     coverage), col (its colour, linear; hexes through lin()), glow (the share that adds light, 0..1). The shader
#     fades every sprite to nothing by the square's edge, into what it touches and past ~35 m, and never lets it
#     shrink under ~2 px.
#   Shared helpers: ih, hf(cy, s), h3(vec3), vnoise(vec3), lin(vec3), spectrum(t), prism_ramp, dragon_ramp,
#     magma_ramp, frost_ramp, cells(vec2), tongue(p, rnd, tt, age, fork). Name any function of your own with a
#     prefix of this aura's (no clashes). No sin hash for noise; no flashes (anything that brightens does it over a
#     good part of a second, under 1 Hz).
extends RefCounted

const LABEL := "Rainbow bubbles"
const PARTS := [20, 5, 12]   # bubbles, little rainbows, shimmer (37)

const HELPERS := """
// her rainbow, as seen (a copy of rainbow_keeper_head.gd RAINBOW_CODE's rainbow(): 0 cherry red .. 1 violet)
vec3 rk_rainbow(float t) {
	t = clamp(t, 0.0, 1.0) * 5.0;
	vec3 s0 = vec3(0.93, 0.11, 0.13);
	vec3 s1 = vec3(1.0, 0.54, 0.13);
	vec3 s2 = vec3(1.0, 0.83, 0.16);
	vec3 s3 = vec3(0.32, 0.8, 0.36);
	vec3 s4 = vec3(0.17, 0.6, 1.0);
	vec3 s5 = vec3(0.6, 0.34, 0.96);
	float f = smoothstep(0.0, 1.0, fract(t));
	if (t < 1.0) { return mix(s0, s1, f); }
	if (t < 2.0) { return mix(s1, s2, f); }
	if (t < 3.0) { return mix(s2, s3, f); }
	if (t < 4.0) { return mix(s3, s4, f); }
	if (t < 5.0) { return mix(s4, s5, f); }
	return s5;
}
// round her rainbow and back (red .. violet .. red), so a hue going round a bubble never jumps from violet to red
vec3 rk_loop(float h) {
	return rk_rainbow(abs(fract(h) * 2.0 - 1.0));
}
"""

const VERTEX := """
		if (part == 0) {
			// a soap bubble drifting up round her from her skirt and hands, wobbling, swelling a little as it thins away
			P = mix(3.6, 5.2, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0 + age * 0.7;
			float r = 0.32 + 0.32 * hf(cy, s3 + 0.3);
			float y0 = 0.3 + 0.6 * hf(cy, s3 + 0.4);
			pc = vec3(cos(an) * r + 0.05 * sin(age * 7.0 + rnd * 7.0), y0 + age * 1.25 * (0.8 + 0.4 * hf(cy, s3 + 0.5)),
					sin(an) * r + 0.05 * cos(age * 6.0 + rnd * 5.0));
			float big = hf(cy, s3 + 0.7);
			sz = (0.05 + 0.08 * big * big) * (1.0 + 0.22 * smoothstep(0.7, 1.0, age));
			ex = hf(cy, s3 + 0.9);   // where its film's rainbow starts
			fade = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.74, 1.0, age));
		} else if (part == 1) {
			// a little rainbow popping up out of the ground round her feet, standing on two puffs of cloud
			ground = 1.0;   // (out of / on the ground: none in the air)
			P = mix(3.4, 4.4, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s1 * 6.2832 + rnd * 1.1;
			float r = 0.62 + 0.22 * hf(cy, s3 + 0.3);
			sz = 0.3 + 0.1 * hf(cy, s3 + 0.6);
			asp = vec2(1.0, 0.6);
			pc = vec3(cos(an) * r, sz * 0.3 + 0.015, sin(an) * r);   // (its clouds just on the ground)
			fade = smoothstep(0.0, 0.04, age) * (1.0 - smoothstep(0.94, 1.0, age));
		} else {
			// a rainbow glint drifting round her, twinkling slowly
			P = mix(2.8, 4.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.5 + age * 0.9;
			float r = 0.4 + 0.35 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.3 + 1.3 * hf(cy, s3 + 0.5) + age * 0.3, sin(an) * r);
			sz = 0.045 + 0.02 * hf(cy, s3 + 0.7);
			ex = floor(hf(cy, s3 + 0.9) * 5.999) / 5.0;   // which of her six colours
			fade = smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(0.6, 1.0, age)) * (0.75 + 0.25 * sin(tm * 3.1 + rnd * 30.0));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// a soap bubble: a thin film of her rainbow swirling slowly round its rim and across its face, white highlights
			float rr = sqrt(r2);
			float body = 1.0 - smoothstep(0.72, 0.8, rr);
			float rim = exp(-pow(abs((rr - 0.72) * 10.0), 2.0));
			float an = atan(p.y, p.x) / 6.2832;
			vec3 rimc = lin(rk_loop(an + p.y * 0.2 + tm * 0.05 + md.z));
			float sw = vnoise(vec3(p * 2.2 + rnd * 13.0, tm * 0.3 + rnd * 4.0));
			vec3 film = lin(rk_loop(sw * 1.4 + md.z + 0.3 + tm * 0.04));
			vec2 hq = p - vec2(-0.28, 0.32);
			float hl = exp(-dot(hq, hq) * 38.0);
			vec2 hq2 = p - vec2(0.3, -0.36);
			float hl2 = exp(-dot(hq2, hq2) * 90.0) * 0.35;
			float ta = body * 0.14;
			float ra = rim * 0.8;
			a = ta + ra + hl * 0.85 + hl2;
			col = (film * ta + rimc * ra * 1.35 + vec3(1.6) * (hl * 0.85 + hl2)) / max(a, 0.001);
			glow = 0.6;
		} else if (part == 1) {
			// a little rainbow: six bands, cherry red outside to violet inside, arching out of one puff of cloud and over
			// into the other; drawn from its left end over (the first third of its life), taken in again from that end
			// (its last half), so it seems to hop across
			vec2 q = vec2(p.x, p.y * 0.6 + 0.6);   // (its arch's middle at the bottom of the sprite, in widths)
			float r = length(q);
			float u = 1.0 - atan(q.y, q.x) / 3.14159;   // 0 its left end .. 1 its right
			float grow = smoothstep(0.0, 0.34, age) * 1.12 - 0.04;
			float shrink = smoothstep(0.5, 0.92, age) * 1.12 - 0.04;
			float show = smoothstep(shrink - 0.04, shrink + 0.04, u) * (1.0 - smoothstep(grow - 0.04, grow + 0.04, u));
			float k = clamp((0.84 - r) / 0.34, 0.0, 0.999) * 6.0;
			float band = (floor(k) + smoothstep(0.82, 1.0, fract(k))) / 5.0;
			float inb = smoothstep(0.48, 0.52, r) * (1.0 - smoothstep(0.82, 0.86, r)) * step(0.0, q.y);
			float ba = inb * show * 0.82;
			// its clouds: the left one there from its first moment until the rainbow has left it, the right one from
			// when the rainbow reaches it to its end
			float cl = smoothstep(0.0, 0.06, grow) * (1.0 - smoothstep(0.0, 0.06, shrink));
			float cr = smoothstep(0.9, 0.98, grow) * (1.0 - smoothstep(0.92, 1.0, shrink));
			float pu = 0.0;
			for (int i = 0; i < 2; i++) {
				float sx = i == 0 ? -1.0 : 1.0;
				vec2 cq = vec2(q.x * sx - 0.67, q.y);
				float d = min(min(length(cq - vec2(-0.1, 0.09)) / 0.11, length(cq - vec2(0.1, 0.09)) / 0.11), length(cq - vec2(0.0, 0.17)) / 0.13);
				pu = max(pu, (1.0 - smoothstep(0.85, 1.05, d)) * (i == 0 ? cl : cr));
			}
			a = max(ba, pu * 0.9);
			vec3 cloud = mix(lin(vec3(0.78, 0.84, 0.95)), lin(vec3(1.0)), smoothstep(0.02, 0.2, q.y));
			col = mix(lin(rk_rainbow(band)) * 1.15, cloud, pu * 0.9 / max(a, 0.001));
			glow = mix(0.4, 0.1, pu * 0.9 / max(a, 0.001));
		} else {
			// a four-pointed glint in one of her colours, a white heart to it
			a = exp(-r2 * 9.0) * 0.3 + exp(-r2 * 40.0) + (exp(-abs(p.x) * 16.0 - abs(p.y) * 2.6) + exp(-abs(p.y) * 16.0 - abs(p.x) * 2.6)) * 0.6;
			col = mix(lin(rk_rainbow(md.z)) * 1.6, vec3(2.0), exp(-r2 * 30.0) * 0.8);
			glow = 0.85;
		}
"""
