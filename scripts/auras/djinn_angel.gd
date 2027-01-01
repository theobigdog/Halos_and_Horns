# The full-set aura of the Blessed Djinn (set_auras.gd; Dec 31): "Smokeless fire". Looks only: no light source, no sound, no gameplay.
# Built from his own look (scripts/tall/djinn_angel*.gd: a burning blade, a halo that is being welded):
#   - 0 a low ring of clean fire round his feet: broad sheets of licking flame, each running into the next, blue at the foot, gold,
#     almost white at the heart: no smoke. On the run the ring is left behind him as a burning track;
#   - 1 sparks off a welder's torch: they drop from about him, hit the ground, bounce twice, each time lower, and go out;
#   - 2 a soft warm light on the ground where the fire stands.
# Nothing blinks: every flame rises and sinks over a good part of a second, and the sparks only cool.
# Sizes, counts and speeds are first guesses, by eye.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd. Every sprite here has a
# life, so as the body runs it is left behind along the path: set_auras.gd. Each part keeps some more for the run, `wake` below.)
extends RefCounted

const LABEL := "Smokeless fire"
const PARTS := [42, 24, 6]   # the ring 22, 20 more in the wake, sparks 14 + 10, light on the ground (72)

const HELPERS := """
// his fire, linear: 0 the blue foot and edges, amber, pale gold, 1 near white
vec3 dja_fire(float k) {
	vec3 c = mix(vec3(0.95, 0.27, 0.04), vec3(1.5, 0.78, 0.2), smoothstep(0.05, 0.42, k));
	c = mix(c, vec3(1.9, 1.5, 0.85), smoothstep(0.4, 0.75, k));
	return mix(c, vec3(2.1, 2.0, 1.75), smoothstep(0.8, 1.1, k));
}
// a sheet of low fire: a soft bed of flame with five licks rising out of it, each to its own height and time, bent over at its point; lower
// toward its two ends, where the next sheet goes on. x how far inside (0 its edge), y how hot
vec2 dja_sheet(vec2 p, float rnd, float tt, float age) {
	float y = (p.y + 0.9) / 1.8;
	float n1 = vnoise(vec3(p.x * 2.2 + rnd * 17.0, y * 2.2 - tt * 1.7, rnd * 5.0)) - 0.5;
	float n2 = vnoise(vec3(p.x * 6.0 - rnd * 9.0, y * 4.6 - tt * 3.2, 7.0 + rnd)) - 0.5;
	float x = p.x + n1 * 0.55 * y + n2 * 0.16 * y;
	float ends = smoothstep(1.0, 0.55, abs(p.x));
	float bed = (0.27 + 0.2 * n1 - y) / 0.22;
	float v = bed;
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float q = vnoise(vec3(fi * 7.3 + rnd * 23.0, tt * 1.15, rnd * 11.0));
		float h = (0.26 + 0.74 * smoothstep(0.28, 0.76, q)) * (1.0 - 0.5 * abs(fi - 2.0) * 0.4);
		float cx = (fi - 2.0) * 0.33 + 0.12 * (fract(rnd * 13.0 + fi * 0.37) - 0.5);
		float k = clamp(y / h, 0.0, 1.0);
		float w = 0.23 * (1.0 - k) * (0.75 + 1.1 * k) + 0.002;
		float lick = min(1.0 - abs(x - cx - 0.1 * k * k * (rnd > 0.5 ? 1.0 : -1.0)) / w, (h - y) * 8.0);
		v = max(v, lick);
	}
	v = v * ends - (1.0 - ends) * 0.25 - max(n2, 0.0) * 0.5 * y;
	return vec2(v, clamp(v, 0.0, 1.0) * 0.62 + (1.0 - y) * 0.2 - age * 0.12);
}
"""

const VERTEX := """
		bool wake = false;   // one of the run's own (see the header)
		float u = s1;
		float born = 0.0;    // 1: born on the run
		if (part == 0) {
			ground = 1.0;
			wake = s1 >= 21.99 / 42.0; u = wake ? (s1 * 42.0 - 22.0) / 20.0 : s1 * 42.0 / 22.0;
			// (lives of one length, started one after another by the golden ratio: no two neighbors are low together, and the track has no holes)
			P = wake ? 1.3 : 2.1; t = tm / P + (wake ? u : u * 22.0 * 0.61803); cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P));
			// (standing: its own place in the ring, all of them evenly round him, so that there is never a gap where two are low)
			float an = u * 6.2832 + (wake ? cy * 2.4 : 0.0) + (rnd - 0.5) * 0.12;
			float r = mix(0.5 + 0.05 * (hf(cy, s3 + 0.3) - 0.5), 0.04 + 0.16 * hf(cy, s3 + 0.3), born);
			sz = (0.27 + 0.09 * hf(cy, s3 + 0.6)) * mix(1.0, 1.05, born);
			asp = vec2(mix(1.55, 2.1, born), 1.0);
			pc = vec3(cos(an) * r, sz * 0.43, sin(an) * r);
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.22, 0.14, born), age) * (1.0 - smoothstep(mix(0.8, 0.55, born), 1.0, age));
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
			vec2 f = dja_sheet(p, rnd, tm * (0.9 + 0.25 * rnd), age);
			a = smoothstep(0.0, 0.6, f.x) * 0.66;
			// (its foot is soft and a little bowed, so no sheet shows a straight edge on the ground)
			float low = p.y - 0.1 * (1.0 - p.x * p.x);
			float foot = smoothstep(-0.5, -0.9, low);
			a *= smoothstep(-0.98, -0.66, low);
			col = mix(dja_fire(f.y * 0.95 + 0.02), vec3(0.12, 0.3, 0.9), foot * 0.35);
			a *= 1.0 - 0.4 * foot;
			glow = max(0.45 + 0.35 * smoothstep(0.4, 1.0, f.y), foot * 0.9);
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
