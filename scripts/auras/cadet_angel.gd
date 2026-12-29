# The full-set aura of the Oddest Cadet, the angel (set_auras.gd; Dec 26): "Pure tone". Looks only: no light source, no
# sound, no gameplay. Built from his own look (cadet_look.gd: amber, cyan and pink lights, round clean waves; his halo is a
# wave going round, his blessing synth_wave):
#   - 0, 1, 2 rings of sound spreading over the ground from his boots, one every two seconds or so: each ring's line is
#     itself a wave going slowly round (cadet_look.gd's round one), amber, with a thin cyan echo a hand's breadth behind it.
#     They lie on the real ground (read from the depth), so they run round his boots and never over him; 3 are the ones he
#     leaves on the run;
#   - 4 bars of light, the notes of a tune on a piano roll: short, middling and long ones, one after another round him,
#     each at its own height step, drifting up;
#   - 5 a few plain round-headed notes among them.
# A bar or a note that would pass in front of him, as this camera sees him, is only faint: he stays clear to see.
# Nothing blinks: every one swells and fades over a good part of a second.
# Sizes, counts and speeds are first guesses, by eye.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd. Every sprite
# here has a life, so as the body runs it is left behind along the path: set_auras.gd.)
# At a run the long slow lives alone would leave one sprite every few metres, so each part keeps some more for the wake
# (`wake` below: shorter lives, shown only if born on the run), and anything born on the run fades in sooner (about 0.3 s).
extends RefCounted

const LABEL := "Pure tone"
# (the three standing rings are parts of one sprite each, so they stay evenly apart on Low graphics too)
const PARTS := [1, 1, 1, 5, 34, 10]   # rings 3 + 5 in the wake, bars 22 + 12, notes 6 + 4 (52)

const HELPERS := """
varying flat vec4 ca_c;   // a ring: its middle in the world (xyz) and the body's scale; a bar or note: half its length, its color
// where something at pc left `ago` seconds back lies in the world (k: the body's scale)
vec3 ca_place(vec3 pc, float ago, float k) {
	vec4 was = aura_was(ago);
	float cd = cos(was.w);
	float sd = sin(was.w);
	return was.xyz + k * vec3(pc.x * cd + pc.z * sd, pc.y, -pc.x * sd + pc.z * cd);
}
// 1 where something at w would pass between this camera and him (view: the view matrix)
float ca_over(vec3 w, mat4 view) {
	vec3 v = (view * vec4(w, 1.0)).xyz;
	// (against him at its own height: a camera looking down sees his feet further off than his middle)
	vec3 b = (view * vec4(hist[0].x, clamp(w.y, hist[0].y, hist[0].y + 2.0), hist[0].z, 1.0)).xyz;
	float x = v.x * b.z / min(v.z, -0.05) - b.x;
	return smoothstep(-0.15, 0.2, v.z - b.z) * (1.0 - smoothstep(0.24, 0.5, abs(x)));
}
// his lights: 0 amber, 1 cyan, 2 pink: cadet_look.gd's light, light2 and light3, a little deeper (the hearts of the bars
// are pale, and by day the pink went white)
vec3 ca_light(float i) {
	return lin(i < 0.5 ? vec3(1.0, 0.6, 0.13) : (i < 1.5 ? vec3(0.1, 0.77, 0.88) : vec3(1.0, 0.36, 0.58)));
}
// a ring's line, x of the way round (0..1): how far out it is there. A wave of n turns, amp m high, taller in three places
// and lying calm between them
float ca_line(float x, float r, float amp, float n, float ph) {
	return r + amp * (0.55 + 0.45 * sin(6.2831853 * (x * 3.0 - ph * 0.5))) * sin(6.2831853 * (x * n + ph));
}
// how far (m) the spot d m from the middle and x of the way round is from that line (up to about 0.14 m, for its glow)
float ca_ring(float d, float x, float r, float amp, float n, float ph) {
	float m = 6.2831853 * max(d, 0.05);   // (m, once round)
	float span = min(0.14 / m, 0.5 / n);
	float best = 9.0;
	vec2 p0 = vec2(-span * m, ca_line(x - span, r, amp, n, ph) - d);
	for (int i = 1; i <= 6; i++) {
		float dx = span * (float(i) / 3.0 - 1.0);
		vec2 p1 = vec2(dx * m, ca_line(x + dx, r, amp, n, ph) - d);
		vec2 v = p1 - p0;
		best = min(best, length(p0 + v * clamp(-dot(p0, v) / max(dot(v, v), 1e-9), 0.0, 1.0)));
		p0 = p1;
	}
	return best;
}
"""

const VERTEX := """
		bool wake = false;   // one of the wake's own (see the header)
		float u = s1;        // its phase among its own kind
		float born = 0.0;    // 1: born on the run
		float mv = 0.0;      // how far through its motion it is (a short-lived one goes less far, at the same pace)
		float sc = length(MODEL_MATRIX[1].xyz);
		if (part <= 3) {
			// a ring of sound, spreading over the ground from where he stood
			ground = 1.0;
			wake = part == 3;
			u = wake ? (floor(s1 * 5.0 + 0.001) + 0.3 * s2) / 5.0 : float(part) / 3.0;
			P = wake ? 2.2 : 5.7; t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, wake ? s3 : 0.31 + 0.2 * float(part));
			born = smoothstep(0.5, 2.0, aura_speed(age * P));
			float r = wake ? mix(0.24, 0.95, 1.0 - (1.0 - age) * (1.0 - age)) : mix(0.22, 1.22, 1.0 - pow(max(1.0 - age, 0.0), 1.3));
			pc = vec3(0.0, 0.02, 0.0);
			ca_c = vec4(ca_place(pc, age * P, sc), sc);
			// (wider than the ring, the more the nearer it is: its near side looks bigger than the ellipse this is drawn on)
			patch = (r + 0.15) * (1.12 + 1.8 * r * sc / max(length(INV_VIEW_MATRIX[3].xyz - ca_c.xyz), 0.5));
			ex = r;
			fade = (wake ? born * 0.85 : 1.0) * smoothstep(0.0, mix(0.2, wake ? 0.16 : 0.08, born), age) * (1.0 - smoothstep(0.45, 1.0, age));
			// (none from the moment of a take-off or a landing: placed a little over the ground, its near side was cut off)
			fade *= smoothstep(0.85, 1.0, aura_ground(age * P));
			patch *= step(0.004, fade);   // (one that doesn't show costs nothing: the wake's, standing still)
		} else {
			bool bar = part == 4;
			float n0 = bar ? 22.0 : 6.0;
			float n1 = bar ? 34.0 : 10.0;
			wake = s1 >= n0 / n1;
			u = wake ? (s1 * n1 - n0) / (n1 - n0) : s1 * n1 / n0;
			float k = floor(u * n0 + 0.001);   // which note of the tune
			P = wake ? mix(2.0, 2.8, s2) : (bar ? 6.0 : 7.0);
			t = tm / P + (wake ? u : (k + 0.35 * s2) / n0); cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			// (the tune: one after another twice round him, up and down eight steps; the second time round each is four
			// steps from the one it passed the first time, so no two lie on top of each other)
			float st = 4.0 + 3.8 * sin(mod(k, 11.0) * 2.0 + cy * 0.35) + (k < 11.0 ? 0.0 : 4.0);
			if (wake || !bar) { st = hf(cy, s3 + 0.4) * 8.0; }
			st = floor(mod(st, 8.0));
			float an = (wake ? rnd * 6.2832 : k / n0 * 12.5664 + 0.25 * s3) + mv * 0.45;
			float r = (bar ? 0.56 : 0.5) + 0.26 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.4 + st * 0.145 + mv * 0.55, sin(an) * r);
			float swell = smoothstep(0.0, mix(0.3, wake ? 0.14 : 0.06, born), age);
			fade = (wake ? born : 1.0) * swell * (1.0 - smoothstep(0.62, 1.0, age));
			fade *= 1.0 - 0.92 * ca_over(ca_place(pc, age * P, sc), VIEW_MATRIX);
			float hue = hf(cy, s3 + 0.6);
			hue = hue < 0.5 ? 0.0 : (hue < 0.78 ? 1.0 : 2.0);
			if (bar) {
				// (three note lengths; it is drawn out to its length as it swells)
				float ln = hf(cy, s3 + 0.8);
				ln = (ln < 0.4 ? 0.035 : (ln < 0.8 ? 0.075 : 0.125)) * mix(0.6, 1.0, swell);
				sz = 2.0 * (ln + 0.095);
				asp = vec2(1.0, 0.19 / sz);
				ca_c = vec4(ln, hue, sz * 0.5, 0.095);
			} else {
				sz = 0.17;
				ex = 0.16 * sin(age * 5.0 + rnd * 7.0);   // its sway
				ca_c = vec4(0.0, hue, 0.0, 0.0);
			}
		}
"""

const FRAGMENT := """
		float run_by = smoothstep(2.0, 5.0, cur_speed);
		if (part <= 3) {
			// (the real ground under this pixel, from the depth behind it: a ring lies on it and runs round whatever stands in
			// it. Where there is nothing at all behind, as in the Wardrobe's preview, the level he stands on)
			float raw = textureLod(depth_tex, SCREEN_UV, 0.0).r;
			vec4 gs = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
			vec3 gw = (INV_VIEW_MATRIX * vec4(gs.xyz / gs.w, 1.0)).xyz;
			vec3 gn = cross(dFdx(gw), dFdy(gw));
			vec3 look = normalize(gw - CAMERA_POSITION_WORLD);
			float on = smoothstep(0.55, 0.8, abs(gn.y) / max(length(gn), 1e-9));   // (only on what lies flat: not up his boots)
			if (raw <= 0.0) {
				float far = (ca_c.y - CAMERA_POSITION_WORLD.y) / (abs(look.y) > 1e-3 ? look.y : 1e-3);
				gw = CAMERA_POSITION_WORLD + look * max(far, 0.0);
				on = step(0.0, far) * step(far, 30.0);
			}
			vec2 e = (gw.xz - ca_c.xz) / ca_c.w;
			float d = length(e);
			float up = (gw.y - ca_c.y) / ca_c.w + 0.02;   // (over the ground he stands on)
			// (his boots' flat toes are not ground: nothing higher than a finger's breadth, unless it lies on one slope with where
			// he stands; past them a step up or down still is)
			float rise = clamp(-dot(gn.xz, e) / (abs(gn.y) > 1e-9 ? gn.y : 1e-9), -0.4, 0.4);
			float past = smoothstep(0.5, 0.9, d);
			float level = 1.0 - smoothstep(0.02 + 0.27 * past, 0.045 + 0.33 * past, up);
			float slope = 1.0 - smoothstep(0.004, 0.01 + 0.06 * past, abs(up - rise));
			on *= max(level, slope) * smoothstep(-0.5, -0.3, up);
			float dist = length(gw - CAMERA_POSITION_WORLD);
			float r = md.z;
			if (on > 0.0 && abs(d - r + 0.06) < 0.27) {   // (nothing of it further off: most of its square is empty)
				// a pixel's size on the ground here, across the ring's line
				float sl = max(abs(look.y), 0.05);
				float along = dot(e / max(d, 1e-3), look.xz / max(length(look.xz), 1e-3));
				float px = 1.4 * dist / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * sqrt(along * along / (sl * sl) + 1.0 - along * along) / ca_c.w;
				float x = atan(e.y, e.x) / 6.2831853;
				float amp = min((part == 3 ? 0.1 : 0.078) * r, 0.056);
				float n = part == 3 ? 11.0 : 15.0;
				float ph = tm * 0.22 + rnd * 5.0;
				float d0 = ca_ring(d, x, r, amp, n, ph);
				float d1 = ca_ring(d, x, r - 0.13 * smoothstep(0.25, 0.7, r), amp * 0.8, n, ph - 0.3);
				float w0 = max(0.0105, px);   // (never under a pixel or so: it dims instead)
				float w1 = max(0.006, px);
				float echo = smoothstep(0.35, 0.6, r);
				float l0 = (1.0 - smoothstep(w0 - px, w0 + px + 0.003, d0)) * 0.0105 / w0;
				float l1 = (1.0 - smoothstep(w1 - px, w1 + px + 0.003, d1)) * 0.006 / w1 * echo;
				float h0 = exp(-d0 * 22.0) * 0.34 * (1.0 - smoothstep(0.06, 0.15, d0));
				float h1 = exp(-d1 * 30.0) * 0.2 * (1.0 - smoothstep(0.05, 0.12, d1)) * echo;
				float am = max(l0, h0);
				float cn = max(l1 * 0.8, h1);
				a = am + cn * (1.0 - am);
				vec3 c0 = mix(ca_light(0.0) * 1.05, lin(vec3(1.0, 0.75, 0.33)) * 1.28, l0);
				vec3 c1 = mix(ca_light(1.0), lin(vec3(0.34, 0.88, 0.97)) * 1.08, l1);
				col = mix(c1, c0, am / max(a, 1e-4));
				glow = mix(0.45, 0.12, max(l0, l1));   // (the line covers more than it lights: on snow light alone is lost)
			}
			a *= on * 0.9;
			// (softer close by on the run: a bright line sweeping past under the camera flickers)
			a *= mix(1.0, 0.7, run_by) * smoothstep(mix(0.5, 1.6, run_by), mix(1.2, 4.2, run_by), dist);
		} else if (part == 4) {
			// a bar of light with round ends: a pale heart, its color toward the edge, a soft glow round it
			vec2 q = vec2(p.x * ca_c.z, p.y * ca_c.w);
			float dd = length(vec2(max(abs(q.x) - ca_c.x, 0.0), q.y)) - 0.0185;
			float px = max(fwidth(q.y), 1e-5);
			float body = 1.0 - smoothstep(-px, px, dd);
			float heart = 1.0 - smoothstep(-0.017, -0.002, dd);
			float halo = exp(-max(dd, 0.0) * 40.0) * 0.36 * (1.0 - smoothstep(0.03, 0.068, dd));   // (gone inside its square)
			vec3 c = ca_light(ca_c.y);
			col = mix(c * 1.1, mix(c, vec3(1.0, 0.97, 0.9), 0.5 * md.w) * 1.3, heart * (0.75 + 0.25 * smoothstep(-0.018, 0.018, q.y)));
			a = max(body * 0.94, halo);
			glow = mix(0.6, 0.12, body);
		} else {
			// a plain note: a round head, leaning, and its stem
			vec2 q = vec2(p.x * cos(md.z) - p.y * sin(md.z), p.x * sin(md.z) + p.y * cos(md.z));
			vec2 h = q - vec2(-0.12, -0.42);
			h = vec2(h.x * 0.92 + h.y * 0.39, h.y * 0.92 - h.x * 0.39);
			float dh = (length(h / vec2(0.27, 0.2)) - 1.0) * 0.2;
			vec2 s = q - vec2(0.125, clamp(q.y, -0.36, 0.52));
			float ds = length(s) - 0.035;
			float dd = min(dh, ds);
			float px = max(fwidth(p.y), 1e-5);
			float body = 1.0 - smoothstep(-px, px, dd);
			float heart = 1.0 - smoothstep(-0.16, -0.01, dd);
			float halo = exp(-max(dd, 0.0) * 8.0) * 0.32 * (1.0 - smoothstep(0.6, 0.95, length(p)));
			vec3 c = ca_light(ca_c.y);
			col = mix(c, mix(c, vec3(1.0, 0.97, 0.9), 0.55 * md.w) * 1.3, heart);
			a = max(body * 0.92, halo);
			glow = mix(0.6, 0.12, body);
		}
		if (part > 3) {
			// (gone before it reaches the camera, sooner on the run: a bright thing sweeping past close by flickers)
			a *= mix(1.0, 0.6, run_by) * smoothstep(mix(0.6, 1.4, run_by), mix(1.8, 3.8, run_by), -VERTEX.z);
		}
"""
