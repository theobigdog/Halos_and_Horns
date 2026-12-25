# The full-set aura of the Master Crafter (set_auras.gd; Dec 23): "Live circuit". Looks only: no light source, no sound, no gameplay.
# Built from his own look (scripts/tall/theo_angel*.gd: lines of red light on his coat, armor and wings that jog at 45 degrees and end
# in round studs, their light running outward; his Circuit halo's loose grains) and his blessing (circuit_block.gd):
#   - 0 small circuits lying on the ground round his feet: a six-sided stud, a few lines running out from it, each with its jog and
#     its stud. The light runs out along them over a second or so, rests, and goes out of them the same way;
#   - 1 lines in the air round him, drawn upward from their foot, jogging aside once and ending in a stud, that go dark from the foot
#     up again;
#   - 2 slow sparks: small cut grains of red light drifting up.
# Nothing blinks: every line fades in and out along its length over the best part of a second, and nothing else moves in it.
# Sizes, counts and speeds are first guesses, by eye.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd. Every sprite here has a
# life, so as the body runs it is left behind along the path: set_auras.gd.)
# At a run the long slow lives alone would leave one sprite every few metres, so each part keeps some more for the wake (`wake`
# below: shorter lives, shown only if born on the run), and anything born on the run comes up sooner.
extends RefCounted

const LABEL := "Live circuit"
const PARTS := [13, 19, 22]   # circuits 5 + 8 in the wake, lines 8 + 11, sparks 12 + 10 (54)

const HELPERS := """
// his red light (theo_angel_mat.gd redlight), linear: k 0 the glow round a line .. 1 the middle of it
vec3 mc_red(float k) {
	return mix(vec3(0.55, 0.006, 0.006), vec3(1.15, 0.03, 0.018), clamp(k, 0.0, 1.0));
}
// a piece of line from a to b: x how far p is from it, y how far along the piece (m, in sprite units)
vec2 mc_seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	float l = length(d);
	float k = clamp(dot(p - a, d) / (l * l), 0.0, 1.0);
	return vec2(length(p - a - d * k), k * l);
}
"""

const VERTEX := """
		bool wake = false;   // one of the wake's own (see the header)
		float u = s1;        // its phase among its own kind
		float born = 0.0;    // 1: born on the run
		if (part == 0) {
			// a circuit on the ground
			ground = 1.0;
			wake = s1 >= 5.0 / 13.0; u = wake ? (s1 * 13.0 - 5.0) / 8.0 : s1 * 13.0 / 5.0;
			P = wake ? mix(2.2, 2.8, s2) : mix(4.6, 6.0, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P));
			float an = u * 6.2832 + cy * 2.4 + (rnd - 0.5) * 0.7;
			float r = mix(0.4 + 0.28 * hf(cy, s3 + 0.3), 0.12 + 0.3 * hf(cy, s3 + 0.3), born);
			pc = vec3(cos(an) * r, 0.012, sin(an) * r);
			patch = 0.27 + 0.1 * hf(cy, s3 + 0.6);
			ex = mix(1.0, 3.4, born);          // (how much sooner it runs out)
			fade = (wake ? born : 1.0) * smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(0.9, 1.0, age));
		} else if (part == 1) {
			// a line climbing beside him
			wake = s1 >= 8.0 / 19.0; u = wake ? (s1 * 19.0 - 8.0) / 11.0 : s1 * 19.0 / 8.0;
			P = wake ? mix(2.0, 2.6, s2) : mix(3.6, 5.0, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P));
			float an = u * 6.2832 + cy * 2.4 + rnd * 0.9;
			float r = 0.5 + 0.16 * hf(cy, s3 + 0.3);
			sz = 0.4 + 0.24 * hf(cy, s3 + 0.6);
			asp = vec2(0.5, 1.0);
			pc = vec3(cos(an) * r, 0.1 + sz * 0.5 + 0.75 * hf(cy, s3 + 0.5), sin(an) * r);
			ex = mix(1.0, 3.2, born);
			fade = (wake ? born : 1.0) * smoothstep(0.0, 0.06, age) * (1.0 - smoothstep(0.92, 1.0, age));
		} else {
			// a slow spark
			wake = s1 >= 12.0 / 22.0; u = wake ? (s1 * 22.0 - 12.0) / 10.0 : s1 * 22.0 / 12.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(4.0, 5.6, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P));
			float mv = wake ? age * 0.45 : age;
			float an = s3 * 6.2832 + rnd * 2.0 + 0.35 * sin(age * 4.0 + rnd * 7.0);
			float r = 0.36 + 0.28 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.08 + mv * 0.95 + 0.75 * hf(cy, s3 + 0.5), sin(an) * r);
			sz = 0.028 + 0.016 * hf(cy, s3 + 0.7);
			ex = rnd * 6.2832 + mv * 1.6;      // its turn
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.2, 0.1, born), age) * (1.0 - smoothstep(0.55, 1.0, age));
		}
"""

const FRAGMENT := """
		float px = fwidth(p.x) + 1e-4;
		if (part == 0) {
			// the circuit: seven lines out from the middle stud, every one with its own jog, length and studs
			float r = sqrt(r2);
			float an = atan(p.y, p.x) + rnd * 6.2832;
			float sector = 6.2832 / 7.0;
			float base = floor(an / sector + 0.5);
			float d = 9.0;
			float st = 9.0;
			for (int k = -1; k <= 1; k++) {
				float id = mod(base + float(k) + 14.0, 7.0);
				float aa = an - (base + float(k)) * sector;
				vec2 q = r * vec2(cos(aa), sin(aa));
				q.y *= hf(id, rnd) > 0.5 ? 1.0 : -1.0;
				float jog = 0.3 + 0.18 * hf(id, rnd + 0.2);
				float up = 0.09 + 0.05 * hf(id, rnd + 0.4);
				float len = 0.6 + 0.26 * hf(id, rnd + 0.6);
				d = min(d, mc_seg(q, vec2(0.14, 0.0), vec2(jog, 0.0)).x);
				d = min(d, mc_seg(q, vec2(jog, 0.0), vec2(jog + up, up)).x);
				d = min(d, mc_seg(q, vec2(jog + up, up), vec2(len, up)).x);
				st = min(st, length(q - vec2(len, up)) - 0.045);
			}
			vec2 hq = abs(p);
			float hex = max(hq.x * 0.866 + hq.y * 0.5, hq.y) - 0.13;
			float w = max(0.014, px * 0.7);
			float line = 1.0 - smoothstep(w, w + max(px, 0.012), d);
			line = max(line, 1.0 - smoothstep(-0.5 * px, max(px, 0.012), st));
			line = max(line, (1.0 - smoothstep(0.0, max(px, 0.012), hex)) * smoothstep(-0.07, -0.05, hex));
			float near = min(d, max(st, 0.0));
			float halo = exp(-near * near * 260.0) * 0.3;
			float reach = smoothstep(0.0, 0.34, age * md.z) * 1.2;
			float gone = smoothstep(0.55, 0.98, age) * 1.3 - 0.3;
			float on = (1.0 - smoothstep(reach - 0.22, reach, r)) * smoothstep(gone, gone + 0.3, r);
			a = max(line * 0.92, halo) * on;
			col = mc_red(line * 0.75 + 0.1);
			glow = mix(0.6, 0.12, line * on);
		} else if (part == 1) {
			// the line: up, aside at 45 degrees, up again to its stud; one in two has a short branch
			vec2 q = vec2(p.x * 0.5 * (rnd > 0.5 ? 1.0 : -1.0), p.y);
			float lo = -0.3 + 0.35 * fract(rnd * 7.0);
			float side = 0.16 + 0.1 * fract(rnd * 13.0);
			vec2 a0 = vec2(-side * 0.5, -0.84);
			vec2 a1 = vec2(-side * 0.5, lo);
			vec2 a2 = vec2(side * 0.5, lo + side);
			vec2 a3 = vec2(side * 0.5, 0.74);
			vec2 g0 = mc_seg(q, a0, a1);
			vec2 g1 = mc_seg(q, a1, a2);
			vec2 g2 = mc_seg(q, a2, a3);
			float d = min(g0.x, min(g1.x, g2.x));
			float l1 = lo + 0.84;
			float l2 = l1 + side * 1.414;
			float l3 = l2 + 0.74 - lo - side;
			float s = (d == g0.x ? g0.y : (d == g1.x ? l1 + g1.y : l2 + g2.y)) / l3;
			float st = length(q - a3) - 0.034;
			vec2 b1 = a1 + vec2(-0.1, 0.1);
			if (fract(rnd * 3.0) > 0.5) {
				vec2 g3 = mc_seg(q, a1, b1);
				if (g3.x < d) {
					d = g3.x;
					s = (l1 + g3.y) / l3;
				}
				float s2b = length(q - b1) - 0.026;
				if (s2b < st) {
					st = s2b;
				}
			}
			float wpx = px * 0.5;
			float w = max(0.0085, wpx * 0.8);
			float line = 1.0 - smoothstep(w, w + max(wpx, 0.007), d);
			float stud = 1.0 - smoothstep(-0.5 * wpx, max(wpx, 0.007), st);
			float ss = min(d, max(st, 0.0)) == d ? s : clamp((q.y + 0.84) / 1.58, 0.0, 1.0);
			if (stud > line) {
				ss = clamp((q.y + 0.84) / 1.58, 0.0, 1.0);
			}
			float ink = max(line, stud);
			float near = min(d, max(st, 0.0));
			float halo = exp(-near * near * 900.0) * 0.28;
			float reach = smoothstep(0.0, 0.36, age * md.z) * 1.25;
			float gone = smoothstep(0.52, 0.98, age) * 1.35 - 0.35;
			float on = (1.0 - smoothstep(reach - 0.25, reach, ss)) * smoothstep(gone, gone + 0.35, ss);
			a = max(ink * 0.9, halo) * on;
			col = mc_red(ink * 0.8 + 0.1);
			glow = mix(0.6, 0.12, ink * on);
		} else {
			// a small cut grain, a soft light round it
			vec2 q = vec2(p.x * cos(md.z) - p.y * sin(md.z), p.x * sin(md.z) + p.y * cos(md.z));
			float core = 1.0 - smoothstep(0.24, 0.34, max(abs(q.x), abs(q.y)));
			a = core * 0.95 + exp(-r2 * 5.0) * 0.32;
			col = mix(mc_red(0.25), mc_red(1.0) + vec3(0.2, 0.12, 0.06), core);
			glow = mix(0.8, 0.3, core);
		}
		// (gone before it reaches the camera, sooner on the run: a thin bright thing sweeping past close by flickers)
		float run_by = smoothstep(2.0, 5.0, cur_speed);
		a *= mix(1.0, part == 1 ? 0.8 : 0.95, run_by);
		a *= smoothstep(mix(0.6, 1.4, run_by), mix(1.8, 3.6, run_by), -VERTEX.z);
"""
