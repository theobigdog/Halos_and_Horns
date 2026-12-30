# The full-set aura of the Water Elemental (set_auras.gd; Ted, Dec 16: every complete set gets one): "Riptide", living
# water round it, echoing its flame (bubble_spray: effects.gd FLY_FIRE_SHADER LOOK 5, its water_ramp from deep blue
# through azure to white foam, its wobbling bubbles and falling spray drops):
#   0 spray: drops flung off its hands and shoulders, arcing out and falling, drawn out as they fall;
#   1 bubbles wobbling up round it (thin bright skins, a highlight up one side, as its flame's);
#   2 a puddle at its feet, rings rippling out across it (each ring lies flat on the ground: drawn as the ellipse a
#     circle on the ground makes from where the camera is, and pulled toward the camera so the ground never cuts it);
#   3 two tiny golden fish (its chest fish's colours) swimming round it, each in a blob of water;
#   4 a whirl of water: streaks of it wrapping round its shins, foam at their heads.
# Its face and outfit stay clear (nothing over the chest or head). Sizes and counts are first guesses, by eye.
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

const LABEL := "Riptide"
# spray, bubbles, puddle ripples, fish, whirl
const PARTS := [16, 12, 4, 2, 14]

const HELPERS := """
// its flame's ramp (effects.gd water_ramp): heat -> deep blue, azure, pale aqua, white foam
vec3 ew_water(float k) {
	vec3 c = mix(vec3(0.01, 0.06, 0.25), vec3(0.06, 0.38, 0.95), smoothstep(0.0, 0.35, k));
	c = mix(c, vec3(0.45, 1.05, 1.6), smoothstep(0.35, 0.7, k));
	return mix(c, vec3(1.9, 2.15, 2.3), smoothstep(0.75, 1.1, k));
}
// the camera's place in the aura's own space
vec3 ew_cam(mat4 mv) {
	return (inverse(mv) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}
// which way something moving along `dir` (aura space) goes on screen: x its angle, y how much of it isn't foreshortened
vec2 ew_screen_dir(mat4 mv, vec3 dir) {
	vec3 v = (mv * vec4(dir, 0.0)).xyz;
	vec3 up = (mv * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec2 u2 = length(up.xy) > 1e-4 ? normalize(up.xy) : vec2(0.0, 1.0);
	vec2 q = vec2(dot(v.xy, vec2(u2.y, -u2.x)), dot(v.xy, u2));   // (in the quad's own axes)
	return vec2(atan(q.y, q.x), length(q) / max(length(v), 1e-4));
}
"""

const VERTEX := """
		if (part == 0) {
			// a drop of spray flung off a hand or a shoulder, arcing out and falling
			P = mix(1.5, 2.1, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float side = hf(cy, s3 + 0.1) < 0.5 ? -1.0 : 1.0;
			vec3 o = hf(cy, s3 + 0.2) < 0.65 ? vec3(side * 0.4, 0.8, -0.02) : vec3(side * 0.3, 1.38, 0.04);
			float an = (side > 0.0 ? 0.0 : 3.14159) + (hf(cy, s3 + 0.4) - 0.5) * 1.8;
			float vh = 0.45 + 0.5 * hf(cy, s3 + 0.5);
			float vu = 0.9 + 1.0 * hf(cy, s3 + 0.6);
			float tt = age * P * 0.8;   // (seconds since it was flung)
			pc = o + vec3(cos(an) * vh * tt, vu * tt - 4.9 * tt * tt, sin(an) * vh * tt);
			float vy = vu - 9.8 * tt;
			sz = 0.026 + 0.014 * hf(cy, s3 + 0.8);
			asp = vec2(1.0, 1.0 + min(abs(vy) * 0.25, 0.8));   // (drawn out along its flight)
			ex = vy;
			fade = smoothstep(0.0, 0.08, age) * (1.0 - smoothstep(0.0, 0.06, 0.05 - pc.y)) * (1.0 - smoothstep(0.85, 1.0, age));
			pc.y = max(pc.y, 0.03);
		} else if (part == 1) {
			// a bubble wobbling up round it, growing a little
			P = mix(3.4, 5.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0 + age * 0.7;
			float r = 0.38 + 0.3 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r + sin(age * 9.0 + rnd * 7.0) * 0.03, 0.05 + age * 1.3, sin(an) * r + cos(age * 8.0 + rnd * 5.0) * 0.03);
			sz = (0.03 + 0.03 * hf(cy, s3 + 0.6)) * (0.8 + 0.4 * age);
			fade = smoothstep(0.0, 0.1, age) * (1.0 - smoothstep(0.82, 1.0, age));
		} else if (part == 2) {
			// the puddle at its feet (the first of these) and rings rippling out across it, flat on the ground: drawn as
			// the ellipse a circle on the ground makes from where the camera is, pulled toward the camera along the ray
			// (the same place on screen) so the ground never cuts it
			P = 3.0; t = tm / P + s1 * 1.333; cy = floor(t); age = fract(t);
			float pud = s1 < 0.25 ? 1.0 : 0.0;
			float R = pud > 0.5 ? 0.62 : mix(0.14, 0.78, sqrt(age));
			pc = vec3(0.0, 0.015, 0.0);
			patch = R;
			ground = 1.0;
			ex = R;
			rnd = pud;
			fade = pud > 0.5 ? 1.0 : smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.4, 1.0, age));
			trail = 0.0;   // (standing, the puddle is at its feet; moving, puddles and rings are shed along its path)
		} else if (part == 3) {
			// a tiny golden fish swimming round it in a blob of water, bobbing
			trail = 0.0;    // (no life of its own: standing as built, moving shed along the path)
			float dir = s1 < 0.5 ? 1.0 : -1.0;
			float an = s1 * 6.2832 + tm * 0.55 * dir;
			pc = vec3(cos(an) * 0.6, 0.62 + 0.38 * s1 + 0.06 * sin(tm * 1.3 + s1 * 9.0), sin(an) * 0.6);
			vec2 sd = ew_screen_dir(MODELVIEW_MATRIX, vec3(-sin(an), 0.06 * cos(tm * 1.3 + s1 * 9.0), cos(an)) * dir);
			sz = 0.17;
			ex = sd.x;
			rnd = sd.y;
			fade = 1.0;
		} else {
			// a streak of water whirling round its shins
			P = mix(2.2, 3.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 3.0 + tm * 1.5;
			float ti = 0.12 * sin(an * 1.0 + s2 * 6.0);
			float r = 0.4 + 0.06 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.16 + 0.32 * hf(cy, s3 + 0.5) + ti, sin(an) * r);
			vec2 sd = ew_screen_dir(MODELVIEW_MATRIX, vec3(-sin(an), 0.12 * cos(an), cos(an)));
			sz = 0.24 + 0.08 * hf(cy, s3 + 0.7);
			ex = sd.x;
			rnd = sd.y + floor(hf(cy, s3 + 0.9) * 8.0);   // (its foreshortening; its own number in the whole part)
			fade = smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(0.55, 1.0, age));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// a drop: drawn out behind the way it goes, a bright glint in it
			float up = md.z > 0.0 ? -1.0 : 1.0;   // (the tail: below while it rises, above while it falls)
			float r3 = p.x * p.x + p.y * p.y * (p.y * up > 0.0 ? 0.3 : 1.0);
			a = exp(-r3 * 8.0) * 0.4 + exp(-r3 * 30.0);
			float hl = exp(-dot(p - vec2(-0.2, -0.2 * up), p - vec2(-0.2, -0.2 * up)) * 60.0);
			col = mix(ew_water(0.4 + 0.2 * exp(-r3 * 30.0)), ew_water(0.9), hl);
			glow = 0.35 + 0.35 * hl;
		} else if (part == 1) {
			// a bubble (its flame's): a thin bright skin, all but clear inside, a highlight up one side, wobbling
			float wb = sin(tm * 5.5 + rnd * 30.0) * 0.06;
			vec2 q = vec2(p.x * (1.0 + wb), p.y * (1.0 - wb));
			float r = length(q);
			float rim = exp(-pow(abs((r - 0.62) * 10.0), 2.0));
			float hl = exp(-dot(q - vec2(-0.24, 0.26), q - vec2(-0.24, 0.26)) * 45.0);
			a = rim * 0.75 + (1.0 - smoothstep(0.58, 0.62, r)) * 0.12 + hl * 0.9;
			col = ew_water(0.45 + rim * 0.3 + hl * 0.6);
			glow = 0.45 + 0.45 * smoothstep(0.4, 1.0, 0.45 + rim * 0.3 + hl * 0.6);
		} else if (part == 2) {
			// the puddle (the first of these) and the rings rippling out across it: a wet sheen, thin bright rings with a
			// darker trough inside each; where its legs stand in front of the far half, that half is left out
			float R = md.z;
			float e = length(p);
			float legs = 0.24 / (R * 1.1);
			float hide = smoothstep(-0.2, 0.05, p.y) * (1.0 - smoothstep(legs * 0.75, legs * 1.25, abs(p.x)));
			if (rnd > 0.5) {
				float n = vnoise(vec3(p * vec2(2.5, 1.2) + 3.0, tm * 0.2));
				float sheen = exp(-pow(abs((p.x * 0.7 - p.y * 0.4 + 0.25) * 3.0), 2.0)) * 0.6;   // (a sky glint across it)
				a = (1.0 - smoothstep(0.62 + 0.2 * n, 0.9, e)) * (0.22 + 0.12 * sheen);
				col = mix(ew_water(0.12), ew_water(0.55), sheen * 0.6 + n * 0.15);
				glow = 0.15 + 0.2 * sheen;
			} else {
				float ring = exp(-pow(abs((e - 0.9) * 18.0), 2.0));
				float trough = exp(-pow(abs((e - 0.8) * 18.0), 2.0));
				a = ring * 0.42 + trough * 0.18;
				col = mix(ew_water(0.15), ew_water(0.62), ring / max(ring + trough, 1e-3));
				glow = 0.3 * ring / max(ring + trough, 1e-3);
			}
			a *= 1.0 - hide;
		} else if (part == 3) {
			// a golden fish, turned the way it swims (foreshortened when it swims toward you or away), its tail
			// flicking, in a clear blob of water with a bright skin
			float ang = md.z;
			vec2 q = vec2(p.x * cos(ang) + p.y * sin(ang), -p.x * sin(ang) + p.y * cos(ang));
			if (cos(ang) < 0.0) {
				q.y = -q.y;   // (never upside down)
			}
			q.x /= max(rnd, 0.35);
			q *= 1.2;
			float wig = sin(tm * 6.0 + ang) * 0.22;
			vec2 bq = q - vec2(0.15, 0.0);
			float body = 1.0 - smoothstep(0.85, 1.0, length(bq / vec2(0.48, 0.24)));
			vec2 tq = q - vec2(-0.32, 0.0);
			tq.y -= wig * (-tq.x);
			float tail = step(tq.x, 0.0) * step(-0.36, tq.x) * (1.0 - smoothstep(-0.02, 0.02, abs(tq.y) - (-tq.x) * 0.75));
			float fin = (1.0 - smoothstep(0.9, 1.0, length((q - vec2(0.12, 0.26)) / vec2(0.16, 0.1)))) * step(0.2, q.y);
			float eye = 1.0 - smoothstep(0.035, 0.05, length(q - vec2(0.44, 0.05)));
			float fish = clamp(body + tail * 0.9 + fin * 0.8, 0.0, 1.0);
			vec3 fc = mix(lin(vec3(1.0, 0.58, 0.13)), lin(vec3(1.0, 0.85, 0.54)), smoothstep(-0.1, 0.2, bq.y) * body);
			fc = mix(fc, lin(vec3(0.02, 0.06, 0.08)), eye);
			float r = length(p);
			float rim = exp(-pow(abs((r - 0.86) * 12.0), 2.0));
			float hl = exp(-dot(p - vec2(-0.36, 0.42), p - vec2(-0.36, 0.42)) * 40.0);
			float blob = (1.0 - smoothstep(0.84, 0.9, r)) * 0.1;
			a = max(fish, rim * 0.5 + blob + hl * 0.8);
			col = mix(ew_water(0.5 + rim * 0.3 + hl * 0.5), fc, fish);
			glow = mix(0.5, 0.2, fish);
		} else {
			// a streak of water along the way it whirls: a soft clear stream, a curl of foam at its head, thinning to
			// spray at its tail
			float ang = md.z;
			float fs = max(fract(rnd), 0.3);
			float own = floor(rnd);
			vec2 q = vec2(p.x * cos(ang) + p.y * sin(ang), -p.x * sin(ang) + p.y * cos(ang));
			q.x /= fs;
			float x = clamp((q.x + 0.9) / 1.75, 0.0, 1.0);   // 0 its tail .. 1 its head
			float n = vnoise(vec3(q.x * 4.0 - tm * 5.0, q.y * 8.0, own * 3.0 + age * 4.0));
			float w = 0.035 + 0.09 * smoothstep(0.0, 0.8, x);
			float yq = q.y + (n - 0.5) * 0.06 + 0.12 * (x - 0.6) * (x - 0.6);   // (bowed a little, as its path is)
			float body = exp(-yq * yq / (w * w)) * smoothstep(0.0, 0.4, x) * (1.0 - smoothstep(0.9, 1.0, x));
			float foam = exp(-dot(vec2(x - 0.85, yq * 4.0), vec2(x - 0.85, yq * 4.0)) * 60.0) * (0.6 + 0.4 * n);
			a = body * (0.28 + 0.3 * n) + foam * 0.55;
			col = mix(ew_water(0.32 + 0.25 * n), ew_water(0.72), clamp(foam * 1.5, 0.0, 1.0));
			glow = 0.35 + 0.25 * clamp(foam * 1.5, 0.0, 1.0);
		}
"""
