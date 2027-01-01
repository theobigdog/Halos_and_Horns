# The full-set aura of the Cursed Djinn (set_auras.gd): "Powder storm". Looks only: no light, no sound, no gameplay. The
# glittering powder of his bandolier, got loose:
#   - 0 puffs of it, let go low beside him, turning round him in a slow rising spiral, opening and thinning away: cyan,
#     violet, now and then rose (the colors of his vials);
#   - 1 the glitter itself, fine grains riding the same spiral, each catching the light as it turns;
#   - 2 indigo smoke lying on the ground round his boots.
#   - 3, 4 puffs and grains with a shorter life, let go only on the run: a cloud of powder that hangs behind him.
# Every sprite has a life and is left behind where it was born when he runs. Gentle: everything fades in over a third of a
# second or more, the grains twinkle under 1 Hz and never all the way out; softer on the run, gone close to the camera.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd.)
extends RefCounted

const LABEL := "Powder storm"
const PARTS := [13, 34, 8, 13, 20]   # puffs, grains, smoke on the ground, then only in the wake: puffs, grains (88)

const HELPERS := """
// the powder's colors, linear: 0 cyan, 1 violet, 2 rose
vec3 dj_powder(float k) {
	return k < 0.45 ? vec3(0.05, 0.42, 1.0) : (k < 0.85 ? vec3(0.34, 0.09, 1.0) : vec3(0.95, 0.12, 0.42));
}
// where the spiral is at `age`, for powder let go at angle `an`, `r0` out and `y0` up
vec3 dj_swirl(float an, float r0, float y0, float rise, float age) {
	float a = an + 2.5 * (1.0 - (1.0 - age) * (1.0 - age));
	float r = r0 + 0.20 * age;
	return vec3(cos(a) * r, y0 + rise * age * (0.55 + 0.45 * age), sin(a) * r * 0.92);
}
"""

const VERTEX := """
		if (part == 0) {
			P = mix(5.2, 6.8, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float run = smoothstep(1.5, 4.0, aura_speed(age * P));
			float an = s1 * 12.5664 + hf(cy, s3 + 0.2) * 1.6;
			pc = dj_swirl(an, 0.40 + 0.10 * hf(cy, s3 + 0.5), 0.28 + 0.55 * hf(cy, s3 + 0.4), 0.85, age);
			sz = mix(0.13, 0.19, rnd) + 0.26 * age;
			ex = hf(cy, s3 + 0.7);
			fade = smoothstep(0.0, mix(0.22, 0.08, run), age) * (1.0 - smoothstep(0.38, 1.0, age)) * mix(1.0, 0.6, run);
		} else if (part == 1) {
			P = mix(4.4, 6.2, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float run = smoothstep(1.5, 4.0, aura_speed(age * P));
			float an = s1 * 18.8496 + hf(cy, s3 + 0.2) * 1.8;
			pc = dj_swirl(an, 0.36 + 0.24 * hf(cy, s3 + 0.5), 0.2 + 0.75 * hf(cy, s3 + 0.4), 1.0, age);
			pc += 0.035 * vec3(sin(age * 9.0 + rnd * 6.0), sin(age * 7.0 + rnd * 11.0), cos(age * 8.0 + rnd * 8.0));
			sz = mix(0.014, 0.030, rnd * rnd);
			ex = hf(cy, s3 + 0.7);
			float wink = 0.55 + 0.45 * sin(tm * mix(2.6, 4.6, s2) + rnd * 40.0);
			fade = smoothstep(0.0, mix(0.16, 0.06, run), age) * (1.0 - smoothstep(0.55, 1.0, age)) * wink * mix(1.0, 0.7, run);
		} else if (part == 3) {
			P = mix(1.7, 2.3, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float born = smoothstep(1.5, 4.0, aura_speed(age * P));
			float an = 6.2832 * hf(cy, s3 + 0.2);
			pc = vec3(cos(an) * 0.24, 0.2 + 0.75 * hf(cy, s3 + 0.4) + 0.22 * age, sin(an) * 0.2);
			sz = mix(0.24, 0.34, rnd) + 0.34 * age;
			ex = hf(cy, s3 + 0.7);
			fade = smoothstep(0.0, 0.16, age) * (1.0 - smoothstep(0.35, 1.0, age)) * born;
		} else if (part == 4) {
			P = mix(1.5, 2.2, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float born = smoothstep(1.5, 4.0, aura_speed(age * P));
			float an = 6.2832 * hf(cy, s3 + 0.2);
			pc = vec3(cos(an) * 0.34, 0.15 + 1.0 * hf(cy, s3 + 0.4) + 0.15 * age - 0.3 * age * age, sin(an) * 0.3);
			pc += 0.05 * vec3(sin(age * 6.0 + rnd * 6.0), 0.0, cos(age * 5.0 + rnd * 8.0));
			sz = mix(0.022, 0.042, rnd * rnd);
			ex = hf(cy, s3 + 0.7);
			fade = smoothstep(0.0, 0.14, age) * (1.0 - smoothstep(0.55, 1.0, age)) * (0.6 + 0.4 * sin(tm * mix(2.6, 4.6, s2) + rnd * 40.0)) * born;
		} else {
			ground = 1.0;
			P = mix(5.5, 7.5, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float run = smoothstep(1.5, 4.0, aura_speed(age * P));
			float an = s1 * 6.2832 + rnd * 1.2 + age * 0.5;
			float r = 0.30 + 0.26 * age;
			sz = 0.34 + 0.24 * age;
			asp = vec2(1.0, 0.62);
			pc = vec3(cos(an) * r, 0.05 + sz * 0.2 + 0.05 * age, sin(an) * r * 0.85);
			fade = smoothstep(0.0, 0.28, age) * (1.0 - smoothstep(0.4, 1.0, age)) * mix(1.0, 0.6, run);
		}
"""

const FRAGMENT := """
		if (part == 1 || part == 4) {
			// a grain: a bright speck in a small soft glow
			a = exp(-r2 * 4.5) * 0.45 + exp(-r2 * 26.0);
			col = mix(dj_powder(md.z) * 1.3, vec3(1.25, 1.45, 1.7), exp(-r2 * 20.0) * 0.8);
			glow = 0.9;
		} else {
			// powder or smoke turning over slowly on itself
			float turn = (rnd - 0.5) * 2.0 + tm * (part != 2 ? 0.10 : 0.04) * (rnd > 0.5 ? 1.0 : -1.0);
			vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
			float b = vnoise(vec3(q * 1.8 + rnd * 20.0, tm * 0.16 + rnd * 3.0)) * 0.6 + vnoise(vec3(q * 4.3 + 7.0 + rnd * 11.0, tm * 0.22)) * 0.4;
			float e = length(p) * 1.12 + (b - 0.5) * 1.3;
			a = 1.0 - smoothstep(0.0, 0.95, e);
			if (part != 2) {
				// glitter all through it, thickest where the powder is
				float g = vnoise(vec3(q * 15.0 + rnd * 9.0, tm * 0.5));
				float sp = smoothstep(0.80, 0.95, g) * a;
				col = dj_powder(md.z) * mix(0.35, 0.95, b) + vec3(0.9, 1.1, 1.4) * sp;
				a = a * (part == 3 ? 0.6 : 0.34) + sp * 0.3;
				glow = part == 3 ? 0.35 : 0.55;   // (the wake is a cloud first: it has to show by day)
			} else {
				col = mix(vec3(0.012, 0.010, 0.045), vec3(0.060, 0.045, 0.190), clamp(b + p.y * 0.25, 0.0, 1.0));
				a *= 0.42;
				glow = 0.0;
			}
		}
		float run_by = smoothstep(2.0, 5.0, cur_speed);
		a *= smoothstep(mix(0.6, 1.4, run_by), mix(1.8, 3.6, run_by), -VERTEX.z);
"""
