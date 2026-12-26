# The full-set aura of the Oddest Cadet, the demon (set_auras.gd; Dec 26): "In the red". Looks only: no light source, no
# sound, no gameplay. The angel's aura (cadet_angel.gd, "Pure tone") overdriven, in his own flame's colors ("Overdrive":
# magenta at the root, orange at the edge, its tops clipped flat):
#   - 0, 1, 2 rings of sound spreading over the ground from his boots, their line a clipped square wave, no two teeth quite
#     the same height, magenta inside and orange along the tops; as one fades it breaks into arcs. They lie on the real
#     ground (read from the depth), so they run round his boots and never over him; 3 are the ones he leaves on the run;
#   - 4 columns of little blocks round his legs, a level meter's: each rises a step or two, hangs and drops back;
#   - 5 loose blocks that jump up his back and sides, hang there and drop a step before they go;
#   - 6 a few small square sparks off the ground.
# A block that would pass in front of him, as this camera sees him, is only faint: he stays clear to see.
# Nothing blinks: a level is never quicker than about a third of a second from one block to the next.
# Sizes, counts and speeds are first guesses, by eye.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd. Every sprite
# here has a life, so as the body runs it is left behind along the path: set_auras.gd.)
# At a run the long slow lives alone would leave one sprite every few metres, so each part keeps some more for the wake
# (`wake` below: shorter lives, shown only if born on the run), and anything born on the run fades in sooner (about 0.3 s).
extends RefCounted

const LABEL := "In the red"
# (the three standing rings are parts of one sprite each, so they stay apart on Low graphics too)
const PARTS := [1, 1, 1, 5, 18, 18, 13]   # rings 3 + 5 in the wake, columns 12 + 6, blocks 12 + 6, sparks 8 + 5 (57)

const HELPERS := """
varying flat vec4 co_c;   // a ring: its middle in the world (xyz) and the body's scale; a column: its level; a loose block: its tail
// where something at pc left `ago` seconds back lies in the world (k: the body's scale)
vec3 co_place(vec3 pc, float ago, float k) {
	vec4 was = aura_was(ago);
	float cd = cos(was.w);
	float sd = sin(was.w);
	return was.xyz + k * vec3(pc.x * cd + pc.z * sd, pc.y, -pc.x * sd + pc.z * cd);
}
// 1 where something at w would pass between this camera and him (view: the view matrix)
float co_over(vec3 w, mat4 view) {
	vec3 v = (view * vec4(w, 1.0)).xyz;
	// (against him at its own height: a camera looking down sees his feet further off than his middle)
	vec3 b = (view * vec4(hist[0].x, clamp(w.y, hist[0].y, hist[0].y + 2.0), hist[0].z, 1.0)).xyz;
	float x = v.x * b.z / min(v.z, -0.05) - b.x;
	return smoothstep(-0.15, 0.2, v.z - b.z) * (1.0 - smoothstep(0.32, 0.56, abs(x)));
}
// his flame's colors: 0 dark plum, 0.35 magenta, 0.75 orange, 1 pale hot orange (linear)
vec3 co_ramp(float k) {
	vec3 c = mix(vec3(0.09, 0.004, 0.07), vec3(1.0, 0.03, 0.31), smoothstep(0.0, 0.35, k));
	c = mix(c, vec3(1.1, 0.075, 0.03), smoothstep(0.35, 0.56, k));   // (by way of red: straight across is salmon)
	c = mix(c, vec3(1.15, 0.23, 0.012), smoothstep(0.52, 0.75, k));
	return mix(c, vec3(1.45, 0.66, 0.2), smoothstep(0.78, 1.0, k));
}
// how high tooth i of a ring's n stands: every other one is below the line, no two quite the same; the signal is loud in
// three places round the ring and nearly flat between them (even all round, it was a cogwheel)
float co_tooth(float i, float n, float rn) {
	float k = mod(i, n);
	float loud = smoothstep(-0.75, 0.6, sin(6.2831853 * 3.0 * k / n + rn * 6.0));
	return (mod(k, 2.0) < 0.5 ? 1.0 : -1.0) * (0.55 + 0.45 * hf(k, rn)) * mix(0.12, 1.0, loud);
}
// where tooth i begins (they are of uneven width)
float co_wall(float i, float n, float rn) {
	return i + 0.6 * (hf(mod(i, n), rn + 0.21) - 0.5);
}
// the level of a column, tt beats on: it goes over to a new one in each beat, and hangs there a moment
float co_level(float tt, float s) {
	float i = floor(tt);
	float l0 = 1.0 + floor(hf(i, s) * 4.0);
	float l1 = 1.0 + floor(hf(i + 1.0, s) * 4.0);
	return mix(l0, l1, smoothstep(0.0, 0.85, tt - i));
}
"""

const VERTEX := """
		bool wake = false;   // one of the wake's own (see the header)
		float u = s1;        // its phase among its own kind
		float born = 0.0;    // 1: born on the run
		float sc = length(MODEL_MATRIX[1].xyz);
		if (part <= 3) {
			// a ring of sound, spreading over the ground from where he stood, a little unevenly
			ground = 1.0;
			wake = part == 3;
			u = wake ? (floor(s1 * 5.0 + 0.001) + 0.5 * s2) / 5.0 : (part == 0 ? 0.0 : (part == 1 ? 0.29 : 0.69));
			P = wake ? 2.0 : 4.5; t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, wake ? s3 : 0.31 + 0.2 * float(part));
			born = smoothstep(0.5, 2.0, aura_speed(age * P));
			float g = age + 0.018 * sin(age * 21.0 + rnd * 6.0);
			float r = wake ? mix(0.24, 0.95, 1.0 - (1.0 - g) * (1.0 - g)) : mix(0.22, 1.2, g);
			pc = vec3(0.0, 0.02, 0.0);
			co_c = vec4(co_place(pc, age * P, sc), sc);
			// (wider than the ring, the more the nearer it is: its near side looks bigger than the ellipse this is drawn on)
			patch = (r + 0.17) * (1.12 + 1.8 * r * sc / max(length(INV_VIEW_MATRIX[3].xyz - co_c.xyz), 0.5));
			ex = r;
			fade = (wake ? born * 0.85 : 1.0) * smoothstep(0.0, mix(0.18, wake ? 0.16 : 0.08, born), age) * (1.0 - smoothstep(0.62, 1.0, age));
			// (none from the moment of a take-off or a landing: placed a little over the ground, its near side was cut off)
			fade *= smoothstep(0.85, 1.0, aura_ground(age * P));
			patch *= step(0.004, fade);   // (one that doesn't show costs nothing: the wake's, standing still)
		} else if (part == 4) {
			// a column of blocks standing on the ground round his legs
			ground = 1.0;
			wake = s1 >= 12.0 / 18.0; u = wake ? (s1 * 18.0 - 12.0) / 6.0 : s1 * 18.0 / 12.0;
			P = wake ? mix(2.0, 2.6, s2) : mix(5.0, 6.4, s2); t = tm / P + (wake ? u : s3 * 7.0); cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P));
			float an = (floor(u * 12.0 + 0.001) + 0.5 + 0.5 * (rnd - 0.5)) / 12.0 * 6.2832;
			float r = 0.46 + 0.16 * hf(cy, s3 + 0.3);
			sz = 0.46;
			asp = vec2(0.3, 1.0);
			pc = vec3(cos(an) * r, 0.225, sin(an) * r);
			float tt = tm / 1.4 + s2 * 9.0;
			float grow = smoothstep(0.0, mix(0.24, 0.35, born), age) * (1.0 - smoothstep(0.65, 1.0, age));
			co_c = vec4(co_level(tt, s3) * grow, 0.0, 0.0, 0.0);
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.12, 0.16, born), age) * (1.0 - smoothstep(0.85, 1.0, age));
			fade *= 1.0 - 0.92 * co_over(co_place(pc, age * P, sc), VIEW_MATRIX);
		} else if (part == 5) {
			// a loose block: up it goes in its lane, hangs, and drops a step
			wake = s1 >= 12.0 / 18.0; u = wake ? (s1 * 18.0 - 12.0) / 6.0 : s1 * 18.0 / 12.0;
			P = wake ? mix(2.0, 2.6, s2) : mix(3.6, 4.6, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P));
			// (in eight lanes, four a side from behind him (+z) round to his shoulders, the ones nearest his back the highest;
			// left on the run they lie either side of his path)
			float lane = floor(rnd * 7.999);
			float side = lane < 4.0 ? -1.0 : 1.0;
			lane = mod(lane, 4.0);
			float an = 1.5708 + side * (0.62 + 0.46 * lane);
			float r = 0.56 + 0.05 * lane;
			float top = 0.62 + 0.11 * floor(hf(cy, s3 + 0.5) * (11.0 - 1.6 * lane));
			float up = smoothstep(0.0, 0.42, age);
			up = 1.0 - (1.0 - up) * (1.0 - up);
			pc = vec3(cos(an) * r, mix(top - 0.5, top, up) - 0.11 * smoothstep(0.6, 0.72, age), sin(an) * r);
			sz = 0.3;
			asp = vec2(0.66, 1.0);
			ex = clamp((pc.y - 0.2) / 1.5, 0.0, 1.0);   // (its color: magenta low, orange high)
			co_c = vec4(1.0 - smoothstep(0.3, 0.62, age), 0.0, 0.0, 0.0);   // (how much of the two below it is still there)
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.2, wake ? 0.15 : 0.09, born), age) * (1.0 - smoothstep(0.76, 1.0, age));
			fade *= 1.0 - 0.92 * co_over(co_place(pc, age * P, sc), VIEW_MATRIX);
		} else {
			// a small square spark, off the ground and over
			ground = 1.0;
			wake = s1 >= 8.0 / 13.0; u = wake ? (s1 * 13.0 - 8.0) / 5.0 : s1 * 13.0 / 8.0;
			P = wake ? mix(1.8, 2.4, s2) : mix(2.0, 2.8, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P));
			float an = s3 * 6.2832 + rnd * 3.0;
			float r = 0.36 + 0.2 * hf(cy, s3 + 0.3) + 0.3 * age;
			pc = vec3(cos(an) * r, 0.05 + (0.35 + 0.5 * hf(cy, s3 + 0.5)) * 4.0 * age * (1.15 - age), sin(an) * r);
			sz = 0.05 + 0.02 * hf(cy, s3 + 0.7);
			ex = (rnd - 0.5) * 0.7;   // its slant
			fade = (wake ? born : 1.0) * smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.55, 1.0, age));
			fade *= 1.0 - 0.92 * co_over(co_place(pc, age * P, sc), VIEW_MATRIX);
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
				float far = (co_c.y - CAMERA_POSITION_WORLD.y) / (abs(look.y) > 1e-3 ? look.y : 1e-3);
				gw = CAMERA_POSITION_WORLD + look * max(far, 0.0);
				on = step(0.0, far) * step(far, 30.0);
			}
			vec2 e = (gw.xz - co_c.xz) / co_c.w;
			float d = max(length(e), 1e-3);
			float up = (gw.y - co_c.y) / co_c.w + 0.02;   // (over the ground he stands on)
			// (his boots' flat toes are not ground: nothing higher than a finger's breadth, unless it lies on one slope with where
			// he stands; past them a step up or down still is)
			float rise = clamp(-dot(gn.xz, e) / (abs(gn.y) > 1e-9 ? gn.y : 1e-9), -0.4, 0.4);
			float past = smoothstep(0.5, 0.9, d);
			float level = 1.0 - smoothstep(0.02 + 0.27 * past, 0.045 + 0.33 * past, up);
			float slope = 1.0 - smoothstep(0.004, 0.01 + 0.06 * past, abs(up - rise));
			on *= max(level, slope) * smoothstep(-0.5, -0.3, up);
			float dist = length(gw - CAMERA_POSITION_WORLD);
			float r = md.z;
			if (on > 0.0 && abs(d - r) < 0.23) {   // (nothing of it further off: most of its square is empty)
				// a pixel's size on the ground here, across the ring's line
				float sl = max(abs(look.y), 0.05);
				float along = dot(e / d, look.xz / max(length(look.xz), 1e-3));
				float px = 1.4 * dist / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * sqrt(along * along / (sl * sl) + 1.0 - along * along) / co_c.w;
				// the square wave: flat teeth in and out, joined by straight walls
				float amp = min(0.12 * r, 0.075);
				float n = part == 3 ? 24.0 : 36.0;
				float x = atan(e.y, e.x) / 6.2831853 * n + tm * 0.35 + rnd * 40.0;
				float i = floor(x);
				i += x < co_wall(i, n, rnd) ? -1.0 : (x >= co_wall(i + 1.0, n, rnd) ? 1.0 : 0.0);
				float fl = x - co_wall(i, n, rnd);
				float fr = co_wall(i + 1.0, n, rnd) - x;
				float cell = 6.2831853 * d / n;
				float y = d - r;
				float h0 = amp * co_tooth(i, n, rnd);
				float hl = amp * co_tooth(i - 1.0, n, rnd);
				float hr = amp * co_tooth(i + 1.0, n, rnd);
				float dl = length(vec2(fl * cell, y - clamp(y, min(h0, hl), max(h0, hl))));
				float dr = length(vec2(fr * cell, y - clamp(y, min(h0, hr), max(h0, hr))));
				float dd = min(abs(y - h0), min(dl, dr));
				// it breaks into arcs as it goes: gaps open at six places round it, each in its own time
				float at = mod(x, n) / 6.0;
				float near = abs(fract(at + 0.5) - 0.5);   // (how far from the nearest of them: 0.5 halfway to the next)
				float gap = smoothstep(0.3, 1.0, age + 0.25 * (hf(mod(floor(at + 0.5), n / 6.0), rnd + 0.37) - 0.5));
				float open = smoothstep(0.0, 0.35, gap);   // (it dims open: cut open it was a dark slit through the glow)
				float arc = mix(1.0, smoothstep(0.5 * gap - 0.01, 0.5 * gap + 0.05, near), open);
				float arc_h = mix(1.0, smoothstep(0.5 * gap - 0.1, 0.5 * gap + 0.13, near), open);
				float w0 = max(0.0125, px);   // (never under a pixel or so: it dims instead)
				float line = (1.0 - smoothstep(w0 - px, w0 + px + 0.002, dd)) * 0.0125 / w0;
				float halo = exp(-dd * 24.0) * 0.38 * (1.0 - smoothstep(0.05, 0.15, dd));
				float k = clamp(y / max(amp, 0.01) * 0.5 + 0.5, 0.0, 1.0);
				a = max(line * arc, halo * arc_h) * on * 0.92;
				col = co_ramp(mix(0.3, 0.78, k) + 0.1 * line);
				glow = mix(0.45, 0.12, line * arc);   // (the line covers more than it lights: on snow light alone is lost)
			}
			// (softer close by on the run: a bright line sweeping past under the camera flickers)
			a *= mix(1.0, 0.7, run_by) * smoothstep(mix(0.5, 1.6, run_by), mix(1.2, 4.2, run_by), dist);
		} else if (part == 4) {
			// the column: five blocks high at most, magenta at the foot to orange at the top
			float row = (p.y * 0.5 + 0.5 - 0.09) * 5.6;
			float j = floor(row);
			float py = max(fwidth(row), 1e-4);
			float px = max(fwidth(p.x), 1e-4);
			float fy = row - j;
			float inrow = smoothstep(0.1 - py, 0.1 + py, fy) * (1.0 - smoothstep(0.9 - py, 0.9 + py, fy)) * step(0.0, j) * step(j, 4.0);
			float block = inrow * (1.0 - smoothstep(0.62 - px, 0.62 + px, abs(p.x)));
			float lit = smoothstep(-0.2, 1.1, co_c.x - j);
			float edge = min(min(fy - 0.1, 0.9 - fy) * 1.2, (0.62 - abs(p.x)) * 0.8);
			col = co_ramp(0.3 + 0.13 * j) * (0.64 + 0.42 * smoothstep(0.0, 0.2, edge));
			float halo = exp(-max(abs(p.x) - 0.62, 0.0) * 9.0) * 0.12 * smoothstep(-0.2, 1.2, co_c.x - row + 0.5) * smoothstep(-0.4, 0.3, row);
			a = max(block * lit * 0.88, halo);
			glow = mix(0.7, 0.1, block * lit);
		} else if (part == 5) {
			// a loose block, hard-edged, its foot darker, and two more below it that die away while it hangs
			vec2 q = vec2(p.x * 0.099, p.y * 0.15 - 0.075);   // (m from the block's middle)
			float j = clamp(floor(-q.y / 0.058 + 0.5), 0.0, 2.0);
			vec2 b = abs(vec2(q.x, q.y + 0.058 * j)) - vec2(0.045, 0.021);
			float dd = max(b.x, b.y);
			float px = max(fwidth(q.x), 1e-5);
			float on = j < 0.5 ? 1.0 : co_c.x * (j < 1.5 ? 0.5 : 0.22);
			float body = (1.0 - smoothstep(-px, px, dd)) * on;
			float out_by = length(max(abs(q) - vec2(0.045, 0.021), vec2(0.0)));
			float halo = exp(-out_by * 60.0) * 0.3 * (1.0 - smoothstep(0.02, 0.05, out_by));
			col = co_ramp(0.34 + 0.42 * md.z - 0.05 * j) * mix(0.68, 1.08, smoothstep(-0.002, -0.009, dd) * smoothstep(-0.018, 0.018, q.y + 0.058 * j));
			a = max(body * 0.9, halo);
			glow = mix(0.6, 0.1, body);
		} else {
			// a small square spark
			vec2 q = vec2(p.x * cos(md.z) - p.y * sin(md.z), p.x * sin(md.z) + p.y * cos(md.z));
			float dd = max(abs(q.x), abs(q.y)) - 0.32;
			float px = max(fwidth(p.x), 1e-4);
			float body = 1.0 - smoothstep(-px, px, dd);
			a = max(body * 0.95, exp(-max(dd, 0.0) * 6.0) * 0.28 * (1.0 - smoothstep(0.55, 0.95, length(p))));
			col = co_ramp(0.85 - 0.5 * age) * 1.05;
			glow = mix(0.85, 0.5, body);
		}
		if (part > 3) {
			// (gone before it reaches the camera, sooner on the run: a bright thing sweeping past close by flickers)
			a *= mix(1.0, 0.6, run_by) * smoothstep(mix(0.6, 1.4, run_by), mix(1.8, 3.8, run_by), -VERTEX.z);
		}
"""
