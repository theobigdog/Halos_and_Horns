# The full-set aura of the Night-shift Guardian (set_auras.gd; Dec 22, one of the six new angels): "Five more minutes".
# Looks only: no light, no sound, no gameplay. Built from his own look (night_guardian.gd: striped pajamas, coffee, bed
# hair, half-shut eyes). Funny and gentle:
#   - 0 lazy curls of steam, two strands winding round each other: one in three off his coffee, the rest rising round him;
#   - 1 a string of little z's floating up from beside his head, small then bigger as in a comic (his right side: the
#     coffee is on his left), tilting as they go;
#   - 2 a few tiny sleepy stars, plump, eyes shut, nodding off as they drift round him.
# His cup's lid is at about (-0.2, 1.27, -0.28) here, his head's top at 1.84. Sizes, counts and speeds are first guesses.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd. Every sprite
# here has a life or is shed, so as the body runs it is left behind along the path: set_auras.gd.)
# At a run the long slow lives alone would leave one sprite every few metres, so each part keeps some more for the wake
# (`wake` below: shorter lives, shown only if born on the run), and anything born on the run fades in sooner (about 0.3 s).
extends RefCounted

const LABEL := "Five more minutes"
const PARTS := [18, 10, 9]   # steam curls 9 + 9 in the wake, z's 5 + 5, sleepy stars 5 + 4 (37)

const HELPERS := """
const vec3 NG_CUP = vec3(-0.2, 1.27, -0.28);   // his coffee's lid (rig metres, standing)
vec2 ng_rot(vec2 p, float a) { return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }
float ng_seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}
// a plump five-pointed star (circle to the tips r), as a distance
float ng_star(vec2 p, float r) {
	vec2 k1 = vec2(0.809017, -0.587785);
	vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = 0.55 * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}
"""

const VERTEX := """
		bool wake = false;   // one of the wake's own (see the header)
		float u = s1;        // its phase among its own kind
		float born = 0.0;    // 1: born on the run
		float mv = 0.0;      // how far through its motion it is (a short-lived one goes less far, at the same pace)
		if (part == 0) {
			// a curl of steam: off his coffee, or up round him
			wake = s1 >= 9.0 / 18.0; u = wake ? (s1 * 18.0 - 9.0) / 9.0 : s1 * 18.0 / 9.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(5.0, 7.0, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float k = floor(u * 9.0 + 0.001);
			float an = -0.5 + 4.14 * fract(s3 + rnd) + 0.3 * mv;   // (either side of him and behind: his front stays clear)
			float r = 0.44 + 0.2 * hf(cy, s3 + 0.3);
			vec3 round1 = vec3(cos(an) * r, 0.45 + 0.6 * hf(cy, s3 + 0.5), sin(an) * r);
			sz = 0.4 + 0.2 * age;
			asp = vec2(0.55, 1.0);
			if (mod(k, 3.0) < 0.5) {
				round1 = NG_CUP + vec3(-0.03, 0.12, 0.0);
				sz = 0.24 + 0.2 * age;
			}
			pc = round1 + vec3(0.05 * sin(age * 3.0 + rnd * 9.0), mv * 0.6, 0.0);
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.3, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.5, 1.0, age));
		} else if (part == 1) {
			// z, z, Z: one after another up the same lazy path from beside his head
			wake = s1 >= 5.0 / 10.0; u = wake ? (s1 * 10.0 - 5.0) / 5.0 : s1 * 10.0 / 5.0;
			P = wake ? mix(2.0, 2.8, s2) : 6.0; t = tm / P + floor(u * 5.0 + 0.001) / 5.0; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			pc = vec3(0.24 + 0.34 * mv + 0.06 * sin(age * 6.0 + rnd * 2.0), 1.7 + 0.72 * mv, -0.08 - 0.05 * rnd);
			sz = mix(0.075, 0.19, max(smoothstep(0.0, 0.85, age), born * 0.7));
			ex = 0.12 + 0.22 * sin(age * 5.0 + rnd * 3.0);
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.14, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.74, 1.0, age));
		} else {
			// a sleepy star, drifting round him, nodding
			wake = s1 >= 5.0 / 9.0; u = wake ? (s1 * 9.0 - 5.0) / 4.0 : s1 * 9.0 / 5.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(8.0, 10.5, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float an = u * 6.2832 + rnd * 1.2 + mv * 0.7;
			float r = 0.58 + 0.16 * hf(cy, s3 + 0.3);
			float nod = sin(tm * 1.1 + rnd * 20.0);
			pc = vec3(cos(an) * r, 0.55 + 0.95 * hf(cy, s3 + 0.5) + 0.025 * nod, sin(an) * r);
			sz = 0.13 + 0.03 * hf(cy, s3 + 0.7);
			ex = 0.22 * nod;
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.18, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.8, 1.0, age));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// two soft strands of steam winding round each other, wider and thinner as they go up
			vec2 q = vec2(p.x * 0.55, p.y);
			float u = clamp((q.y + 0.95) / 1.9, 0.0, 1.0);
			float ph = u * 6.0 - tm * 0.7 + rnd * 20.0;
			float am = 0.03 + 0.2 * u;
			float w = 0.03 + 0.085 * u;
			float d1 = (q.x - am * sin(ph) - 0.06 * u * sin(tm * 0.3 + rnd * 9.0)) / w;
			float d2 = (q.x + 0.7 * am * sin(ph * 0.8 + 1.7) - 0.06 * u * sin(tm * 0.3 + rnd * 9.0)) / w;
			float n = 0.7 + 0.5 * vnoise(vec3(q.x * 5.0, q.y * 3.0 - tm * 0.35, rnd * 9.0));
			a = min(exp(-d1 * d1) + exp(-d2 * d2) * 0.4, 1.0) * n * (1.0 - 0.6 * u) * smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.72, 1.0, u)) * 0.42;
			col = lin(vec3(0.93, 0.95, 1.0)) * 0.7;   // (unshaded: kept dim, or it glows white at night)
			glow = 0.15;
		} else if (part == 1) {
			// a Z: rounded strokes in his pajama blue, a white heart and a navy edge
			vec2 q = ng_rot(p, md.z);
			float d = min(min(ng_seg(q, vec2(-0.42, 0.46), vec2(0.42, 0.46)), ng_seg(q, vec2(0.42, 0.46), vec2(-0.42, -0.46))), ng_seg(q, vec2(-0.42, -0.46), vec2(0.42, -0.46)));
			float body = 1.0 - smoothstep(0.1, 0.15, d);
			float rim = 1.0 - smoothstep(0.2, 0.26, d);
			a = rim * 0.95;
			col = mix(lin(vec3(0.1, 0.2, 0.42)), mix(lin(vec3(0.4, 0.74, 0.97)), lin(vec3(0.96, 0.98, 1.0)), 1.0 - smoothstep(0.0, 0.1, d)), body);
			glow = 0.08;
		} else {
			// a plump little star fast asleep: two shut eyes, a small mouth, pink cheeks
			vec2 q = ng_rot(p, md.z);
			float d = ng_star(q, 0.62) - 0.13;
			float body = 1.0 - smoothstep(-0.02, 0.03, d);
			float rim = 1.0 - smoothstep(0.05, 0.1, d);
			float halo = exp(-max(d, 0.0) * 8.0) * 0.25;
			vec2 f = vec2(abs(q.x) - 0.19, q.y - 0.05);
			float eye = (1.0 - smoothstep(0.022, 0.05, abs(length(f) - 0.1))) * step(f.y, 0.0);
			float mouth = 1.0 - smoothstep(0.04, 0.07, length((q - vec2(0.0, -0.17)) * vec2(1.0, 0.8)));
			vec2 ck = vec2(abs(q.x) - 0.33, q.y + 0.1);
			vec3 c = mix(lin(vec3(1.0, 0.87, 0.5)), lin(vec3(1.0, 0.95, 0.74)), smoothstep(-0.4, 0.5, q.y));
			c = mix(c, lin(vec3(1.0, 0.62, 0.52)), exp(-dot(ck, ck) * 90.0) * 0.7);
			c = mix(c, lin(vec3(0.38, 0.22, 0.12)), max(eye, mouth) * 0.9);
			a = max(rim, halo);
			col = mix(lin(vec3(1.0, 0.85, 0.5)), mix(lin(vec3(0.72, 0.48, 0.14)), c, body), rim);
			glow = mix(0.9, 0.06, rim);
		}
		// (gone before it reaches the camera, sooner on the run: a thin bright thing sweeping past close by flickers)
		float run_by = smoothstep(2.0, 5.0, cur_speed);
		a *= smoothstep(mix(0.6, 1.4, run_by), mix(1.8, 3.6, run_by), -VERTEX.z);
"""
