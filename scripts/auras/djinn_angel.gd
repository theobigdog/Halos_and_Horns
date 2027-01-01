# The full-set aura of the Blessed Djinn (set_auras.gd; Dec 31): "Smokeless fire". Looks only: no light source, no sound, no gameplay.
# Built from his own look (scripts/tall/djinn_angel*.gd: a burning blade, a halo that is being welded):
#   - 0 pale tongues of clean fire out of the ground round his feet, blue at the foot, gold, almost white at the heart: no smoke;
#   - 1 sparks off a welder's torch: they drop from about him, hit the ground, bounce twice, each time lower, and go out;
#   - 2 a soft warm light on the ground where the fire stands.
# Nothing blinks: every flame rises and sinks over a good part of a second, and the sparks only cool.
# Sizes, counts and speeds are first guesses, by eye.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd. Every sprite here has a
# life, so as the body runs it is left behind along the path: set_auras.gd. Each part keeps some more for the run, `wake` below.)
extends RefCounted

const LABEL := "Smokeless fire"
const PARTS := [19, 24, 6]   # flames 10 + 9 in the wake, sparks 14 + 10, light on the ground (49)

const HELPERS := """
// his fire, linear: 0 the blue foot and edges, amber, pale gold, 1 near white
vec3 dja_fire(float k) {
	vec3 c = mix(vec3(0.95, 0.27, 0.04), vec3(1.5, 0.78, 0.2), smoothstep(0.05, 0.42, k));
	c = mix(c, vec3(1.9, 1.5, 0.85), smoothstep(0.4, 0.75, k));
	return mix(c, vec3(2.1, 2.0, 1.75), smoothstep(0.8, 1.1, k));
}
// a tongue of fire broad at its foot, a lower lick beside it: x how far inside (0 its edge), y how hot
vec2 dja_tongue(vec2 p, float rnd, float tt, float age) {
	float y = (p.y + 0.9) / 1.8;
	float n1 = vnoise(vec3(p.x * 1.3 + rnd * 13.0, p.y * 1.5 - tt * 2.2, rnd * 5.0));
	float n2 = vnoise(vec3(p.x * 4.2 - rnd * 7.0, p.y * 3.2 - tt * 4.0, 2.0 + rnd * 3.0));
	float side = rnd > 0.5 ? 1.0 : -1.0;
	float x = p.x + (n1 - 0.5) * 1.15 * y - side * 0.1;
	float top = 1.0 - 0.28 * age;
	float w = 0.5 * pow(max(1.0 - y / top, 0.0), 0.8) + 0.001;
	float v = min(1.0 - abs(x) / w, (top - y) * 7.0);       // (nothing past its point: a line there would trace its sway)
	float w2 = 0.3 * pow(max(1.0 - y / (top * 0.56), 0.0), 0.7) + 0.001;
	float v2 = min(1.0 - abs(x + side * (0.34 + 0.25 * y)) / w2, (top * 0.56 - y) * 7.0);
	v = max(v, v2) - (n2 - 0.3) * 0.9 * smoothstep(0.0, 0.5, y);
	v *= smoothstep(-0.02, 0.1, y);
	return vec2(v, clamp(v, 0.0, 1.0) * 0.8 + (1.0 - y) * 0.3 - age * 0.3);
}
"""

const VERTEX := """
		bool wake = false;   // one of the run's own (see the header)
		float u = s1;
		float born = 0.0;    // 1: born on the run
		if (part == 0) {
			ground = 1.0;
			wake = s1 >= 10.0 / 19.0; u = wake ? (s1 * 19.0 - 10.0) / 9.0 : s1 * 19.0 / 10.0;
			P = wake ? mix(0.9, 1.3, s2) : mix(1.5, 2.3, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P));
			float an = u * 6.2832 + cy * 2.4 + (rnd - 0.5) * 0.6;
			float r = mix(0.5 + 0.17 * hf(cy, s3 + 0.3), 0.1 + 0.22 * hf(cy, s3 + 0.3), born);
			sz = (0.27 + 0.24 * hf(cy, s3 + 0.6)) * mix(1.0, 0.8, born);
			asp = vec2(0.72, 1.0);
			pc = vec3(cos(an) * r, sz * 0.4, sin(an) * r);
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.3, 0.16, born), age) * (1.0 - smoothstep(0.5, 1.0, age));
		} else if (part == 1) {
			wake = s1 >= 14.0 / 24.0; u = wake ? (s1 * 24.0 - 14.0) / 10.0 : s1 * 24.0 / 14.0;
			P = mix(1.9, 2.7, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P));
			float an = u * 6.2832 + cy * 2.4 + rnd * 1.5;
			float h0 = 0.75 + 0.75 * hf(cy, s3 + 0.3);
			// a fall, then two hops, each from the speed it has left (gravity eased: small bright things falling at full speed are only streaks)
			float g = 5.2;
			float s = age * P;
			float t1 = sqrt(2.0 * h0 / g);
			float v1 = g * t1 * 0.5;
			float t2 = 2.0 * v1 / g;
			float v2 = v1 * 0.5;
			float t3 = 2.0 * v2 / g;
			float y; float vy;
			if (s < t1) { y = h0 - 0.5 * g * s * s; vy = -g * s; }
			else if (s < t1 + t2) { float q = s - t1; y = v1 * q - 0.5 * g * q * q; vy = v1 - g * q; }
			else if (s < t1 + t2 + t3) { float q = s - t1 - t2; y = v2 * q - 0.5 * g * q * q; vy = v2 - g * q; }
			else { y = 0.0; vy = 0.0; }
			float out_r = 0.34 + 0.16 * hf(cy, s3 + 0.5) + min(s, t1 + t2 + t3) * (0.1 + 0.12 * rnd);
			pc = vec3(cos(an) * out_r, 0.018 + y, sin(an) * out_r);
			sz = 0.03 + 0.014 * hf(cy, s3 + 0.7);
			ex = clamp(abs(vy) / 3.5, 0.0, 1.0);
			asp = vec2(1.0, 1.0 + 0.9 * ex);
			fade = (wake ? born : 1.0) * smoothstep(0.0, 0.07, age) * (1.0 - smoothstep(0.72, 1.0, age));
		} else {
			ground = 1.0;
			P = mix(3.0, 4.2, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s1 * 6.2832 + cy * 2.4;
			float r = 0.3 + 0.2 * rnd;
			pc = vec3(cos(an) * r, 0.012, sin(an) * r);
			patch = 0.26 + 0.1 * hf(cy, s3 + 0.6);
			fade = smoothstep(0.0, 0.3, age) * (1.0 - smoothstep(0.55, 1.0, age));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			vec2 f = dja_tongue(p, rnd, tm * (0.9 + 0.3 * rnd), age);
			a = smoothstep(0.0, 0.4, f.x) * 0.8;
			float foot = smoothstep(-0.35, -0.9, p.y);
			col = mix(dja_fire(f.y * 0.95 + 0.1), vec3(0.1, 0.3, 1.1), foot * 0.7);
			a *= 1.0 - 0.6 * foot;
			glow = 0.45 + 0.4 * smoothstep(0.4, 1.0, f.y);
		} else if (part == 1) {
			vec2 q = vec2(p.x, p.y * (1.0 + 0.1 * md.z));
			float d = dot(q * vec2(1.0 + 0.8 * md.z, 1.0), q * vec2(1.0 + 0.8 * md.z, 1.0));
			a = exp(-d * 30.0) + exp(-d * 6.0) * 0.34;
			col = dja_fire(1.15 - age * 1.0);
			glow = 0.75;
		} else {
			float n = vnoise(vec3(p * 2.6, rnd * 9.0 + tm * 0.35));
			a = exp(-r2 * 3.6) * (0.07 + 0.08 * n);
			col = dja_fire(0.34 + 0.2 * n);
			glow = 0.7;
		}
		// (gone before it reaches the camera, sooner on the run: a thin bright thing sweeping past close by flickers)
		float run_by = smoothstep(2.0, 5.0, cur_speed);
		a *= smoothstep(mix(0.6, 1.4, run_by), mix(1.8, 3.6, run_by), -VERTEX.z);
"""
