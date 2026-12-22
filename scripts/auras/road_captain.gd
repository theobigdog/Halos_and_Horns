# The full-set aura of Heaven's Road Captain (set_auras.gd; Dec 22, one of the six new angels): "Open road". Looks only:
# no light, no sound, no gameplay. Built from his own look (road_captain.gd: worn denim and black leather, chrome, white
# to grey wings; his chrome rim of a halo; his blessing chrome_wheel):
#   - 0 pale road dust rolling low along the ground round his boots; standing it is thin and lazy, and what he kicks up
#     running is thicker and spreads wider behind him (warm sand, unlike the Frost Demon's blue mist);
#   - 1 thin glints of chrome: a long flat sliver, bright above and dark steel below as chrome reflects sky and road,
#     sliding a little as it fades in and out;
#   - 2 one or two loose white feathers, greying to their tips, rocking down to the ground.
# Sizes, counts and speeds are first guesses, by eye.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd. Every sprite
# here has a life or is shed, so as the body runs it is left behind along the path: set_auras.gd.)
# At a run the long slow lives alone would leave one sprite every few metres, so each part keeps some more for the wake
# (`wake` below: shorter lives, shown only if born on the run), and anything born on the run fades in sooner (about 0.3 s).
extends RefCounted

const LABEL := "Open road"
const PARTS := [32, 13, 4]   # dust 18 + 14 in the wake, chrome glints 7 + 6, feathers 2 + 2 (49)

const HELPERS := """
vec2 rc_rot(vec2 p, float a) { return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }
"""

const VERTEX := """
		bool wake = false;   // one of the wake's own (see the header)
		float u = s1;        // its phase among its own kind
		float born = 0.0;    // 1: born on the run
		float mv = 0.0;      // how far through its motion it is (a short-lived one goes less far, at the same pace)
		if (part == 0) {
			// a roll of dust, low along the ground, spreading and thinning
			ground = 1.0;   // (up off the ground: none in the air)
			wake = s1 >= 18.0 / 32.0; u = wake ? (s1 * 32.0 - 18.0) / 14.0 : s1 * 32.0 / 18.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(3.6, 5.2, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float run = smoothstep(1.5, 4.0, aura_speed(age * P));
			float an = u * 6.2832 * 3.0 + rnd * 2.0 + age * 0.5;
			float r = mix(0.3, 0.12, run) + (0.45 + 0.1 * run) * age;
			sz = mix(0.34, 0.32, run) + (0.32 + 0.3 * run) * age;
			asp = vec2(1.0, 0.62);
			pc = vec3(cos(an) * r, 0.05 + sz * 0.2 + 0.08 * run * age, sin(an) * r);
			ex = run;
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.3, 0.1, run), age) * (1.0 - smoothstep(0.4, 1.0, age)) * mix(0.8, 1.0, run);
		} else if (part == 1) {
			// a sliver of chrome light, sliding sideways a little
			wake = s1 >= 7.0 / 13.0; u = wake ? (s1 * 13.0 - 7.0) / 6.0 : s1 * 13.0 / 7.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(3.6, 5.0, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float an = s3 * 6.2832 + rnd * 3.0 + mv * 0.35;
			float r = 0.46 + 0.22 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.35 + 1.2 * hf(cy, s3 + 0.5) + 0.06 * age, sin(an) * r);
			sz = 0.2 + 0.08 * hf(cy, s3 + 0.7);
			asp = vec2(1.0, 0.5);
			ex = (hf(cy, s3 + 0.9) - 0.5) * 0.5;
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.4, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.55, 1.0, age));
		} else {
			// a loose feather, rocking down
			wake = s1 >= 2.0 / 4.0; u = wake ? (s1 * 4.0 - 2.0) / 2.0 : s1 * 4.0 / 2.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(8.0, 10.0, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float an = 6.2832 * (u + 0.5 * rnd);
			float rock = sin(age * P * 1.3 + rnd * 6.0);
			float r = 0.5 + 0.12 * hf(cy, s3 + 0.3) + 0.15 * mv;
			pc = vec3(cos(an) * r - sin(an) * rock * 0.14, mix(1.5 + 0.25 * hf(cy, s3 + 0.5), 0.05, smoothstep(0.0, 0.94, mv)) + abs(rock) * 0.035,
					sin(an) * r + cos(an) * rock * 0.14);
			sz = 0.2;
			ex = 1.1 * (rnd > 0.5 ? 1.0 : -1.0) + rock * 0.5;
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.1, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.88, 1.0, age));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// a billow of dust turning over slowly, lit from above
			vec2 q = rc_rot(p, (rnd - 0.5) * 2.0 * age);
			float b = vnoise(vec3(q * 1.9 + rnd * 20.0, tm * 0.25 + rnd * 3.0)) * 0.62 + vnoise(vec3(q * 4.3 + 7.0, tm * 0.35)) * 0.38;
			float e = length(p) * 1.3 + (b - 0.5) * 0.95;
			a = (1.0 - smoothstep(0.1, 0.98, e)) * 0.42;
			col = mix(lin(vec3(0.62, 0.53, 0.42)), lin(vec3(0.9, 0.83, 0.7)), clamp(b * 0.8 + p.y * 0.35 + 0.1, 0.0, 1.0)) * 0.52;   // (unshaded: kept dim for the night)
			glow = 0.08;
		} else if (part == 1) {
			// a thin lens: sky-white above its middle, dark steel below, a small bright heart
			vec2 q = rc_rot(vec2(p.x, p.y * 0.5), md.z);
			float w = 0.034 * max(1.0 - q.x * q.x / 0.64, 0.0);
			float px = max(fwidth(p.x), 1e-4);
			float d = abs(q.y) - w;
			float body = (1.0 - smoothstep(-px, px, d)) * smoothstep(0.0, 0.012, w);
			float heart = exp(-(q.x * q.x * 60.0 + q.y * q.y * 500.0)) + exp(-abs(q.x) * 60.0 - abs(q.y) * 9.0) * 0.8;   // (and a short upright ray)
			heart = min(heart, 1.0);
			float halo = exp(-(q.x * q.x * 7.0 + q.y * q.y * 260.0)) * 0.22;
			vec3 c = mix(lin(vec3(0.2, 0.23, 0.29)), lin(vec3(0.88, 0.93, 1.0)), smoothstep(-0.006, 0.006, q.y));
			a = max(max(body, heart * 0.9), halo);
			col = mix(lin(vec3(0.8, 0.87, 1.0)), c, body);
			col = mix(col, vec3(1.25), heart * 0.8);
			glow = mix(0.8, 0.15, body);
		} else {
			// a white feather, curved, downy at its root, grey toward its tip
			vec2 q = rc_rot(p, md.z);
			q.x += 0.16 * q.y * q.y - 0.05;
			float y = (q.y + 0.86) / 1.72;
			float w = 0.21 * pow(max(sin(3.14159 * clamp(y * 0.96 + 0.02, 0.0, 1.0)), 0.0), 0.6) * (q.x > 0.0 ? 0.7 : 1.0);
			float split = smoothstep(0.03, 0.0, abs(q.y - 0.2 - abs(q.x) * 0.9)) * step(0.05, q.x) * 0.9;   // (a nick in its edge)
			float vane = smoothstep(0.0, 0.04, w - abs(q.x)) * smoothstep(0.08, 0.16, y) * (1.0 - split);
			float quill = (1.0 - smoothstep(0.012, 0.03, abs(q.x))) * step(0.0, y) * step(y, 0.96);
			vec3 c = mix(lin(vec3(0.97, 0.97, 0.98)), lin(vec3(0.62, 0.65, 0.71)), smoothstep(0.5, 1.0, y));
			c *= 0.9 + 0.1 * sin((q.y - abs(q.x) * 1.5) * 34.0);
			c *= 0.82 + 0.18 * smoothstep(-0.02, 0.06, -q.x);
			a = max(vane, quill * 0.9);
			col = mix(c, lin(vec3(0.7, 0.68, 0.64)), quill * 0.7);
			glow = 0.04;
		}
		// (gone before it reaches the camera, sooner on the run: a thin bright thing sweeping past close by flickers)
		float run_by = smoothstep(2.0, 5.0, cur_speed);
		a *= part == 0 ? 1.0 : mix(1.0, 0.55, run_by);
		a *= smoothstep(mix(0.6, 1.4, run_by), mix(1.8, 3.6, run_by), -VERTEX.z);
"""
