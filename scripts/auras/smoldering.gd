# A full-set aura (set_auras.gd): "Smoldering". Looks only: no light, no sound, no gameplay. Slow smoke curling low
# round her boots and embers winding up out of it, in her outfit's colors (plum satin, violet, the hearts' pink, rose
# gold):
#   - 0 smoke: plum and violet curls hugging the ground round her legs, winding slowly. The standing ones lie on the
#     ground (`ground`: none in the air); the wake's come off her boots on the run and in the air, and spread out over
#     the ground where she comes down;
#   - 1 embers: rose-gold and pink points winding up out of it, cooling as they go;
#   - 2 sparks: a few leave her heels standing, a trail of them on the run or in the air; each cools into a small heart
#     that swells a little, floats up round her and fades.
# Everything born moving is left behind along the way she went (aura_went: up and down too, so it streams under her as
# she climbs), after drifting along with her for a moment, so it stays in her own view a little longer.
# By day the smoke covers more than it glows and each heart has a dark plum edge: pale pink light vanished on grass.
# Sizes, counts and speeds are first guesses, by eye.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd.)
extends RefCounted

const LABEL := "Smoldering"
const PARTS := [28, 14, 32]   # smoke 16 + 12 in the wake, embers, sparks 9 + 23 in the wake (74)

const HELPERS := """
vec2 sm_rot(vec2 p, float a) { return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }
// a plump heart: 0 at its middle, 1 on its edge
float sm_heart(vec2 q) { return length(vec2(q.x * 1.12, (q.y + 0.1) * 1.18 - 0.62 * sqrt(abs(q.x) + 0.015) + 0.08)) / 0.72; }
// a place round her (`mid` its middle) moved behind her, whichever way she went; k how much
vec3 sm_behind(vec3 at, vec3 mid, vec3 dir, float k) {
	float along = dot(at - mid, dir);
	return at - dir * (along + 0.1 + 0.5 * abs(along)) * k;
}
// how far it drifts on the way she went before it hangs still (m, her own size)
vec3 sm_drift(vec3 went, float s, float size) { return went * 0.26 * (1.0 - exp(-s / 0.26)) / size; }
"""

const VERTEX := """
		float big = length(MODEL_MATRIX[1].xyz);
		if (part == 0) {
			bool wake = s1 >= 16.0 / 28.0;
			float u = wake ? (s1 * 28.0 - 16.0) / 12.0 : s1 * 28.0 / 16.0;
			P = wake ? 1.3 : mix(3.0, 4.2, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float s = age * P;
			vec3 went = aura_went(s);
			float ran = smoothstep(1.0, 4.0, length(went));
			vec3 dir = went / max(length(went), 1e-3);
			float on = aura_ground(s);
			float land = on * (1.0 - aura_ground(s + 0.3));      // (she has just come down: it spreads out over the ground)
			float an = u * 6.2832 * 3.0 + rnd * 1.4 + age * 1.9;
			float r = 0.3 + 0.2 * hf(cy, s3 + 0.3) + 0.12 * age;
			float out1 = 1.0 - exp(-age * 5.0);
			if (!wake) {
				ground = 1.0;
				pc = vec3(cos(an) * r, 0.1 + 0.14 * hf(cy, s3 + 0.5) + 0.42 * age * age, sin(an) * r);
				pc = sm_behind(pc, vec3(0.0, 0.12, 0.0), vec3(dir.x, 0.0, dir.z), ran) + sm_drift(vec3(went.x, 0.0, went.z), s, big);
				sz = 0.46 + 0.32 * age + 0.4 * ran;
				fade = smoothstep(0.0, mix(0.2, 0.08, ran), age) * (1.0 - smoothstep(mix(0.5, 0.25, ran), 1.0, age));
			} else {
				// (on the ground low and wide; in the air a thinner thread of it off her boots, gone sooner)
				float jit = hf(cy, s3 + 0.5);
				float r1 = mix(0.08 + 0.3 * hf(cy, s3 + 0.7), r, on);    // (loosely: in a row they were beads on a string)
				pc = vec3(cos(an) * r1, mix(0.42 * jit - 0.06, 0.1 + 0.14 * jit + 0.35 * age * age, on), sin(an) * r1);
				pc = mix(sm_behind(pc, vec3(0.0, 0.12, 0.0), mix(dir, vec3(dir.x, 0.0, dir.z), on), ran),
						vec3(cos(an) * (0.25 + 0.75 * out1), 0.12 + 0.12 * age, sin(an) * (0.25 + 0.75 * out1)), land);
				pc += sm_drift(vec3(went.x, went.y * (1.0 - on), went.z), s, big);
				sz = mix((0.36 + 0.7 * age) * (0.6 + 0.8 * hf(cy, s3 + 0.9)), 0.78 + 0.5 * age, on);
				fade = max(ran, land) * smoothstep(0.0, 0.16, age) * (1.0 - smoothstep(0.35, mix(0.8, 1.0, on), age));
			}
			ex = rnd > 0.5 ? 1.0 : 0.0;
		} else if (part == 1) {
			// an ember winding up out of the smoke, cooling
			P = mix(2.8, 3.8, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float s = age * P;
			vec3 went = aura_went(s);
			float ran = smoothstep(1.0, 4.0, length(went));
			float an = s3 * 6.2832 + rnd * 4.0 + age * 2.6 * (1.0 - ran);
			float r = 0.3 + 0.24 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r + 0.05 * sin(age * 6.0 + rnd * 9.0), 0.06 + 1.0 * age * (0.6 + 0.6 * hf(cy, s3 + 0.6)), sin(an) * r + 0.05 * cos(age * 5.0 + rnd * 7.0));
			pc = sm_behind(pc, vec3(0.0, 0.3, 0.0), went / max(length(went), 1e-3), ran) + sm_drift(went, s, big);
			sz = 0.075 + 0.03 * hf(cy, s3 + 0.8);
			fade = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.55, 1.0, age));
		} else {
			// a spark off her heels that cools into a heart
			bool wake = s1 >= 9.0 / 32.0;     // (the rest show only if born on the run or in the air)
			float u = wake ? (s1 * 32.0 - 9.0) / 23.0 : s1 * 32.0 / 9.0;
			P = wake ? mix(1.3, 1.9, s2) : mix(3.4, 4.4, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float s = age * P;
			vec3 went = aura_went(s);
			float ran = smoothstep(1.0, 3.0, length(went));
			float an = (wake ? 6.2832 * hf(cy, s3 + 0.1) : u * 6.2832 * 4.0 + rnd) + age * 2.4 * (1.0 - ran);
			float r = mix(0.42, 0.2, ran) + 0.14 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r + 0.06 * sin(age * 5.0 + rnd * 9.0), 0.12 + 0.35 * hf(cy, s3 + 0.5) + 0.75 * age * (1.0 - 0.4 * ran), sin(an) * r);
			pc = sm_behind(pc, vec3(0.0, 0.3, 0.0), went / max(length(went), 1e-3), ran) + sm_drift(went, s, big);
			ex = smoothstep(0.07, 0.2, age);    // 0 a spark, 1 a heart
			sz = mix(0.1, 0.19 + 0.07 * hf(cy, s3 + 0.8) + 0.03 * ran, ex) * (1.0 + 0.25 * age);
			fade = (wake ? ran : 1.0) * smoothstep(0.0, 0.08, age) * (1.0 - smoothstep(0.62, 1.0, age));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// a curl: soft smoke wound round its own middle
			float an = atan(p.y, p.x);
			float r1 = sqrt(r2);
			float n = vnoise(vec3(p * 2.1 + rnd * 11.0, tm * 0.22 + rnd * 5.0));
			float curl = 0.5 + 0.5 * sin(an + r1 * 6.5 - tm * 0.5 + rnd * 12.0 + (n - 0.5) * 3.0);
			a = exp(-r2 * 3.4) * (0.35 + 0.65 * curl) * (0.6 + 0.75 * n);
			vec3 c0 = mix(lin(vec3(0.4, 0.1, 0.37)), lin(vec3(0.42, 0.2, 0.68)), md.z);
			col = mix(c0 * 0.62, lin(vec3(0.95, 0.4, 0.62)) * 0.7, curl * (1.0 - age) * 0.36);   // (its underside lit pink by the embers)
			glow = 0.12;
		} else if (part == 1) {
			// an ember: rose gold, then pink, then a dull plum, in a smudge of dark plum (so it shows on a pale ground too)
			float core = exp(-r2 * 26.0);
			a = exp(-r2 * 5.0) * 0.42 + core;
			vec3 hot = mix(lin(vec3(1.0, 0.8, 0.66)) * 2.0, lin(vec3(1.0, 0.3, 0.52)) * 1.7, smoothstep(0.1, 0.5, age));
			hot = mix(hot, lin(vec3(0.62, 0.2, 0.52)), smoothstep(0.55, 1.0, age));
			float in1 = smoothstep(0.05, 0.5, core);
			col = mix(lin(vec3(0.62, 0.12, 0.42)), hot, in1);
			glow = mix(0.3, 0.8, in1);
		} else {
			float sp = exp(-r2 * 7.0) * 0.4 + exp(-r2 * 30.0);
			vec2 q = sm_rot(p, 0.3 * sin(rnd * 20.0 + age * 5.0));
			float h = sm_heart(q);
			float body = 1.0 - smoothstep(0.86, 1.0, h);
			float halo = exp(-max(h - 1.0, 0.0) * 5.0) * 0.3 * exp(-r2 * 1.5);
			vec3 c = mix(lin(vec3(1.0, 0.36, 0.58)), lin(vec3(0.8, 0.14, 0.5)), smoothstep(0.2, 0.8, h));
			c = mix(c, lin(vec3(0.72, 0.42, 0.96)), smoothstep(0.55, 1.0, age) * 0.6);
			c = mix(c, lin(vec3(0.36, 0.05, 0.27)), smoothstep(0.7, 0.88, h) * 0.85);      // (a dark plum edge)
			c += vec3(0.42, 0.3, 0.32) * exp(-dot(q - vec2(-0.24, 0.22), q - vec2(-0.24, 0.22)) * 36.0) * (1.0 - age);
			a = mix(sp, max(body * 0.95, halo), md.z);
			col = mix(lin(vec3(1.0, 0.66, 0.56)) * 1.8, mix(lin(vec3(1.0, 0.35, 0.62)) * 1.2, c * 1.15, body), md.z);
			glow = mix(0.9, mix(0.7, 0.18, body), md.z);
		}
		// (gone before it reaches the camera, a little sooner on the run: a bright thing sweeping past close by flickers)
		float run_by = smoothstep(2.0, 5.0, cur_speed);
		a *= smoothstep(mix(0.6, 1.0, run_by), mix(1.8, 2.8, run_by), -VERTEX.z);
"""
