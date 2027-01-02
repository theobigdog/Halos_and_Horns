# The full-set aura of the Valkyrie (set_auras.gd; Dec 31): "Battle hymn". Looks only: no light, no sound, no gameplay. Built from
# her own look (valkyrie.gd: a staff of five lines with round notes cut round her silver, sewn round her skirt and bent into her
# halo; blue steel and gold fire):
#   - 0 long ribbons of music: five fine lines, gold at one end and ice blue at the other, waving as they drift up round her, the notes
#     of the tune running along them from end to end;
#   - 1 single notes that have come loose, round-headed, blue-white with a gold edge, climbing in a slow spiral;
#   - 2 a few small white feathers, tipped in blue, rocking down to the ground.
# The Harpist's ribbons are three strings standing upright; hers are whole staves and lie across.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd. Every sprite here has a
# life, so as the body runs it is left behind along the path: set_auras.gd.)
# At a run the long slow lives alone would leave one sprite every few metres, so each part keeps some more for the wake (`wake`
# below: shorter lives, shown only if born on the run), and anything born on the run fades in sooner (about 0.3 s).
# Sizes, counts and speeds are first guesses, by eye.
extends RefCounted

const LABEL := "Battle hymn"
const PARTS := [29, 24, 11]   # staves 7 + 22 in the wake, notes 10 + 14, feathers 6 + 5 (64)

const HELPERS := """
vec2 vk_rot(vec2 p, float a) { return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }
// how far p is from a note with its head at 0 (a space between two lines = 1): up 1 its stem up, -1 down; kind under 0.4 with a flag,
// over 0.8 a long open one
float vk_note(vec2 p, float up, float kind) {
	vec2 e = vk_rot(p, -0.35);
	float head = (length(e / vec2(0.8, 0.58)) - 1.0) * 0.58;
	if (kind > 0.8) { return abs(head + 0.13) - 0.13; }
	float sx = 0.68 * up;
	float stem = max(abs(p.x - sx) - 0.09, max(-p.y * up, p.y * up - 3.2));
	float d = min(head, stem);
	if (kind < 0.4) {
		float t = clamp((3.2 - p.y * up) / 1.9, 0.0, 1.0);
		d = min(d, max(abs(p.x - sx - 0.95 * sin(t * 2.3)) - 0.22 * (1.0 - t * 0.8), abs(p.y * up - 2.25) - 0.95));
	}
	return d;
}
"""

const VERTEX := """
		bool wake = false;   // one of the wake's own (see the header)
		float u = s1;        // its phase among its own kind
		float born = 0.0;    // 1: born on the run
		float mv = 0.0;      // how far through its motion it is (a short-lived one goes less far, at the same pace)
		if (part == 0) {
			// a stave, lying across, drifting up beside or behind her
			wake = s1 >= 7.0 / 29.0; u = wake ? floor(s1 * 29.0 - 7.0) / 22.0 : s1 * 29.0 / 7.0;
			P = wake ? 2.6 : mix(5.5, 7.2, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			// (round her sides and her back, never across her front)
			float an = mix(-0.75, 3.9, fract(u * 0.618 + 0.37 * cy + 0.2 * rnd)) + mv * 0.5;
			float r = 0.52 + 0.2 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.5 + 0.75 * hf(cy, s3 + 0.5) + mv * 0.75, sin(an) * r);
			sz = 0.54 + 0.12 * hf(cy, s3 + 0.7);
			if (wake) {
				// (one after another at an even pace, all on one slow wave, their ends lapping: one long ribbon of song behind her)
				float w = (cy - u) * 9.0;
				pc = vec3(0.1 * sin(w * 1.7), 1.08 + 0.13 * sin(w) + mv * 0.3, 0.1 * cos(w * 1.3));
				sz = 0.84;
			}
			asp = vec2(1.0, 0.5);
			ex = hf(cy, s3 + 0.9) * 0.5 + (wake ? 0.0 : 0.5);   // (under a half: of the wake)
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.26, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.6, 1.0, age));
		} else if (part == 1) {
			// a loose note, up round her in a slow spiral, swaying
			wake = s1 >= 10.0 / 24.0; u = wake ? (s1 * 24.0 - 10.0) / 14.0 : s1 * 24.0 / 10.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(4.8, 6.4, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float an = mix(-0.5, 3.64, fract(u * 0.618 + 0.29 * cy)) + mv * 0.9;
			float r = 0.48 + 0.24 * hf(cy, s3 + 0.3) + 0.05 * sin(age * 6.0 + rnd * 9.0);
			pc = vec3(cos(an) * r, 0.55 + 0.7 * hf(cy, s3 + 0.4) + mv * 0.95, sin(an) * r);
			sz = 0.125 + 0.04 * hf(cy, s3 + 0.7);
			ex = sin(age * 5.0 + rnd * 7.0) * 0.22;   // its sway (a tilt)
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.2, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.62, 1.0, age));
		} else {
			// a feather, rocking down
			wake = s1 >= 6.0 / 11.0; u = wake ? (s1 * 11.0 - 6.0) / 5.0 : s1 * 11.0 / 6.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(5.5, 7.5, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float an = u * 6.2832 + rnd * 1.6;
			float rock = sin(age * P * 1.5 + rnd * 6.0);
			float r = 0.5 + 0.22 * hf(cy, s3 + 0.3) + 0.1 * mv;
			pc = vec3(cos(an) * r - sin(an) * rock * 0.11, mix(1.5 + 0.4 * hf(cy, s3 + 0.5), 0.05, smoothstep(0.0, 0.94, mv)) + abs(rock) * 0.025,
					sin(an) * r + cos(an) * rock * 0.11);
			sz = 0.085 + 0.03 * hf(cy, s3 + 0.8);
			ex = 1.2 + rock * 0.75 + (rnd - 0.5) * 0.8;
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.14, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.86, 1.0, age));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// five lines waving together, drawn to a point at both ends; notes run along them
			vec2 q = vec2(p.x, p.y * 0.5);
			float px = max(fwidth(p.x), 1e-4);
			float ends = 1.0 - q.x * q.x / 0.85;
			float ph = q.x * 2.6 - tm * 0.6 + rnd * 20.0;
			float mid = (0.13 * sin(ph) + 0.04 * sin(q.x * 5.3 + tm * 0.4 + md.z * 9.0)) * (0.55 + 0.45 * ends) * (md.z < 0.5 ? 0.4 : 1.0);
			float sl = 0.3 * cos(ph);
			float sp = 0.046 * mix(0.25, 1.0, smoothstep(0.0, 0.6, ends));
			float y = (q.y - mid) / sqrt(1.0 + sl * sl);
			float v = y / sp;
			float d = abs(v - clamp(floor(v + 0.5), -2.0, 2.0)) * sp;
			float w = max(0.0052, px * 0.95);
			float l = exp(-d * d / (w * w)) * (0.0052 / w * 0.55 + 0.45) + exp(-max(abs(y) - 2.0 * sp, 0.0) * 40.0) * 0.07;
			// (the notes: one to a stretch, all going the same way at a walking pace)
			float cell = 0.27;
			float g = (q.x - tm * 0.07) / cell + rnd * 40.0;
			float id = floor(g);
			float r0 = hf(id, fract(md.z * 0.37 + 0.1));
			float on = floor(r0 * 6.99) * 0.5 - 1.5;
			float nd = vk_note(vec2((fract(g) - 0.5) * cell / sp, v - on), on < 0.2 ? 1.0 : -1.0, fract(r0 * 5.7)) * sp;
			float nt = (1.0 - smoothstep(-px * 0.5, px * 1.3 + 0.003, nd)) * step(0.18, fract(r0 * 9.1)) * smoothstep(0.1, 0.5, ends);
			vec3 c = mix(lin(vec3(1.0, 0.8, 0.36)), lin(vec3(0.5, 0.82, 1.0)), smoothstep(-0.7, 0.7, q.x + (rnd - 0.5) * 0.6));
			a = clamp(max(l * 0.85, nt), 0.0, 1.0) * smoothstep(0.0, 0.5, ends);
			col = mix(c * 0.9, lin(vec3(0.97, 0.98, 1.0)), nt * 0.55);
			glow = mix(0.3, 0.15, nt);
		} else if (part == 1) {
			float kind = rnd;
			vec2 q = vk_rot(p, md.z) * 3.6 + vec2(0.1, -1.35);
			float d = vk_note(q, 1.0, kind) / 3.6;
			float body = 1.0 - smoothstep(-0.015, 0.025, d);
			float rim = 1.0 - smoothstep(0.025, 0.085, d);
			float halo = exp(-max(d, 0.0) * 7.0) * 0.28;
			a = max(max(body, rim * 0.6), halo);
			col = mix(lin(vec3(0.98, 0.68, 0.22)) * 0.85, lin(vec3(0.82, 0.94, 1.0)) * 1.15, body);
			glow = mix(0.7, 0.25, max(body, rim * 0.8));
		} else {
			// a small feather: a pointed oval a little bent, white, its tip blue, a split or two in its edge
			vec2 q = vk_rot(p, md.z);
			q.x += 0.16 * q.y * q.y - 0.08;
			float w = 0.27 * sqrt(max(1.0 - q.y * q.y / 0.7, 0.0)) * (1.0 - 0.3 * q.y);
			float split = smoothstep(0.05, 0.0, abs(q.y + 0.1 - 0.5 * abs(q.x) - 0.2 * (rnd - 0.5))) * smoothstep(0.08, 0.2, abs(q.x));
			float d = w - abs(q.x) - split * 0.12;
			float shaft = (1.0 - smoothstep(0.012, 0.045, abs(q.x))) * step(-0.95, q.y) * step(q.y, 0.8);
			a = max(smoothstep(0.0, 0.06, d), shaft);
			col = mix(lin(vec3(0.95, 0.97, 1.0)), lin(vec3(0.3, 0.55, 0.95)), smoothstep(0.15, 0.75, q.y));
			col = mix(col, lin(vec3(0.72, 0.8, 0.92)), shaft * 0.7);
			a *= 0.92;
			glow = 0.06;
		}
		// (gone before it reaches the camera, sooner on the run: a thin bright thing sweeping past close by flickers)
		float run_by = smoothstep(2.0, 5.0, cur_speed);
		a *= part == 0 ? mix(1.0, 0.7, run_by) : mix(1.0, 0.8, run_by);   // (five lines side by side count five times)
		a *= smoothstep(mix(0.6, 1.4, run_by), mix(1.8, 3.6, run_by), -VERTEX.z);
"""
