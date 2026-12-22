# The full-set aura of the Harpist (set_auras.gd; Dec 22, one of the six new angels): "Golden refrain". Looks only: no
# light, no sound, no gameplay. Built from her own look (harpist.gd: ivory, teal, gold; her harp; the laurel band in her
# hair and her laurel halo; her blessing harp_note):
#   - 0 soft golden notes drifting up from her harp and round her, slim quavers with a long curled flag, or a pair
#     joined by a beam (the DJ's are fat, orange and black-edged and bob to a beat either side of his head: hers are
#     pale, thin and glowing, and float all the way up round her in a slow spiral);
#   - 1 ribbons of three fine strings (gold, ivory, teal, as her harp's), let go from the harp and waving slowly as they
#     rise and thin away. The strings are never drawn under a pixel or so wide (they fade instead of shimmering);
#   - 2 a few small laurel leaves rocking down to the ground.
# Her harp is at about (-0.35, 1.2, -0.3) here (her left side, in front). Sizes, counts and speeds are first guesses.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd. Every sprite
# here has a life or is shed, so as the body runs it is left behind along the path: set_auras.gd.)
# At a run the long slow lives alone would leave one sprite every few metres, so each part keeps some more for the wake
# (`wake` below: shorter lives, shown only if born on the run), and anything born on the run fades in sooner (about 0.3 s).
extends RefCounted

const LABEL := "Golden refrain"
const PARTS := [18, 12, 11]   # notes 9 + 9 in the wake, string ribbons 6 + 6, laurel leaves 6 + 5 (41)

const HELPERS := """
const vec3 HA_HARP = vec3(-0.35, 1.2, -0.3);   // her harp (rig metres, standing)
vec2 ha_rot(vec2 p, float a) { return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }
float ha_seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}
float ha_head(vec2 p, vec2 c) {
	vec2 q = ha_rot(p - c, -0.45);
	return (length(q / vec2(0.21, 0.145)) - 1.0) * 0.145;
}
// how far p is from a note: a slim quaver with a long curled flag, or two joined by a slanting beam
float ha_note(vec2 p, float kind) {
	if (kind < 0.62) {
		float d = min(ha_head(p, vec2(-0.16, -0.55)), ha_seg(p, vec2(0.02, -0.5), vec2(0.02, 0.66)) - 0.026);
		vec2 a0 = vec2(0.02, 0.66);
		for (int i = 1; i <= 5; i++) {
			float u = float(i) / 5.0;
			vec2 a1 = vec2(0.02 + 0.36 * sin(u * 2.5), 0.66 - 0.8 * u);
			d = min(d, ha_seg(p, a0, a1) - 0.05 * (1.0 - 0.75 * u));
			a0 = a1;
		}
		return d;
	}
	float d = min(ha_head(p, vec2(-0.44, -0.55)), ha_head(p, vec2(0.32, -0.42)));
	d = min(d, min(ha_seg(p, vec2(-0.26, -0.5), vec2(-0.26, 0.48)), ha_seg(p, vec2(0.5, -0.37), vec2(0.5, 0.62))) - 0.026);
	return min(d, ha_seg(p, vec2(-0.26, 0.46), vec2(0.5, 0.6)) - 0.055);
}
"""

const VERTEX := """
		bool wake = false;   // one of the wake's own (see the header)
		float u = s1;        // its phase among its own kind
		float born = 0.0;    // 1: born on the run
		float mv = 0.0;      // how far through its motion it is (a short-lived one goes less far, at the same pace)
		if (part == 0) {
			// a note, off the harp and up round her in a slow spiral, swaying
			wake = s1 >= 9.0 / 18.0; u = wake ? (s1 * 18.0 - 9.0) / 9.0 : s1 * 18.0 / 9.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(5.0, 6.6, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			// (off the harp, round her left side and behind her; one in three up her right side: never across her face)
			bool right = hf(cy, s3 + 0.5) < 0.33;
			float an = right ? 5.7 + 0.5 * hf(cy, s3 + 0.2) + mv * 1.2 : 3.5 + 0.7 * hf(cy, s3 + 0.2) - mv * 2.3;
			float r = 0.5 + 0.2 * hf(cy, s3 + 0.3) + 0.06 * sin(age * 6.0 + rnd * 9.0);
			vec3 ring = vec3(cos(an) * r, 0.75 + 0.35 * hf(cy, s3 + 0.4), sin(an) * r);
			pc = mix(HA_HARP, ring, right ? 1.0 : max(smoothstep(0.0, 0.35, age), born)) + vec3(0.0, mv * 1.05, 0.0);
			sz = 0.12 + 0.045 * hf(cy, s3 + 0.7);
			ex = sin(age * 5.0 + rnd * 7.0) * 0.25;   // its sway (a tilt)
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.2, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.62, 1.0, age));
		} else if (part == 1) {
			// a ribbon of three strings, drifting up and waving
			wake = s1 >= 6.0 / 12.0; u = wake ? (s1 * 12.0 - 6.0) / 6.0 : s1 * 12.0 / 6.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(5.5, 7.5, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float an = (rnd < 0.6 ? mix(2.2, 3.7, rnd / 0.6) : mix(5.7, 7.2, (rnd - 0.6) / 0.4)) + mv * 0.4;   // (either side of her)
			float r = 0.5 + 0.18 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.7 + 0.35 * hf(cy, s3 + 0.5) + mv * 0.8, sin(an) * r);
			sz = 0.72 + 0.2 * hf(cy, s3 + 0.7);
			asp = vec2(0.5, 1.0);
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.28, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.58, 1.0, age));
		} else {
			// a laurel leaf, rocking down to the ground
			wake = s1 >= 6.0 / 11.0; u = wake ? (s1 * 11.0 - 6.0) / 5.0 : s1 * 11.0 / 6.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(5.5, 7.5, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float an = u * 6.2832 + rnd * 1.6;
			float rock = sin(age * P * 1.6 + rnd * 6.0);
			float r = 0.42 + 0.2 * hf(cy, s3 + 0.3) + 0.12 * mv;
			pc = vec3(cos(an) * r - sin(an) * rock * 0.09, mix(1.35 + 0.4 * hf(cy, s3 + 0.5), 0.04, smoothstep(0.0, 0.94, mv)) + abs(rock) * 0.02,
					sin(an) * r + cos(an) * rock * 0.09);
			sz = 0.085 + 0.025 * hf(cy, s3 + 0.8);
			ex = rnd * 6.2832 + rock * 0.6;
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.14, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.86, 1.0, age));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// a slim note of pale gold light, a soft amber edge so it reads on a bright day
			float d = ha_note(ha_rot(p, md.z), rnd);
			float body = 1.0 - smoothstep(-0.015, 0.025, d);
			float rim = 1.0 - smoothstep(0.03, 0.1, d);
			float halo = exp(-max(d, 0.0) * 6.5) * 0.3;
			a = max(max(body, rim * 0.6), halo);
			col = mix(lin(vec3(0.95, 0.66, 0.2)) * 0.8, lin(vec3(1.0, 0.9, 0.58)) * 1.25, body);
			glow = mix(0.75, 0.3, max(body, rim * 0.8));
		} else if (part == 1) {
			// three fine strings waving together, drawn to a point at each end
			vec2 q = vec2(p.x * 0.5, p.y);
			float px = max(fwidth(p.y), 1e-4);
			float ends = 1.0 - q.y * q.y / 0.81;
			float ph = q.y * 2.3 - tm * 0.55 + rnd * 20.0;
			float mid = 0.13 * sin(ph) + 0.05 * sin(q.y * 4.1 + tm * 0.37 + rnd * 9.0);
			float sl = 0.3 * cos(ph) + 0.2 * cos(q.y * 4.1 + tm * 0.37 + rnd * 9.0);
			float w = max(0.009, px * 1.1);
			vec3 sum = vec3(0.0);
			for (int i = 0; i < 3; i++) {
				float off = (float(i) - 1.0) * 0.062 * max(ends, 0.0) * (0.75 + 0.25 * sin(q.y * 1.7 + rnd * 5.0));
				float d = abs(q.x - mid - off) / sqrt(1.0 + sl * sl);
				float l = exp(-d * d / (w * w)) * (0.009 / w * 0.5 + 0.5) + exp(-d * 34.0) * 0.12;
				vec3 c = i == 0 ? lin(vec3(1.0, 0.8, 0.34)) : (i == 1 ? lin(vec3(1.0, 0.96, 0.84)) : lin(vec3(0.3, 0.82, 0.8)));
				sum += c * l;
				a += l;
			}
			col = sum / max(a, 0.001) * 0.85;
			a = min(a, 1.0) * smoothstep(0.0, 0.5, ends) * 0.9;
			glow = 0.25;
		} else {
			// a laurel leaf: a pointed oval, olive green with a gold edge and a gold rib
			vec2 q = ha_rot(p, md.z);
			float w = 0.3 * (1.0 - q.y * q.y / 0.72) * (1.0 - 0.18 * q.y);
			float d = w - abs(q.x);
			a = smoothstep(0.0, 0.05, d) * step(abs(q.y), 0.86);
			float rib = 1.0 - smoothstep(0.015, 0.05, abs(q.x));
			vec3 leaf = mix(lin(vec3(0.33, 0.47, 0.2)), lin(vec3(0.52, 0.64, 0.3)), step(0.0, q.x) * 0.6 + 0.2 * q.y);
			col = mix(leaf, lin(vec3(0.93, 0.74, 0.32)), max(rib, 1.0 - smoothstep(0.03, 0.1, d)) * 0.85);
			glow = 0.05;
		}
		// (gone before it reaches the camera, sooner on the run: a thin bright thing sweeping past close by flickers)
		float run_by = smoothstep(2.0, 5.0, cur_speed);
		a *= part == 1 ? mix(1.0, 0.45, run_by) : mix(1.0, 0.8, run_by);   // (three strings side by side count three times)
		a *= smoothstep(mix(0.6, 1.4, run_by), mix(1.8, 3.6, run_by), -VERTEX.z);
"""
