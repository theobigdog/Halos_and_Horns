# The full-set aura of the Oddest Cadet, the demon (set_auras.gd; Dec 26): "In the red". Looks only: no light source, no
# sound, no gameplay. The angel's aura (cadet_angel.gd, "Pure tone") overdriven, in his own flame's colors ("Overdrive":
# magenta at the root, orange at the edge, its tops clipped flat):
#   - 0, 1, 2 rings of sound spreading over the ground from his boots, their line a clipped square wave: flat tops, round
#     corners, every tooth as wide as the next, magenta inside and orange along the tops. They lie on the real ground (read
#     from the depth), so they run round his boots and never over him; 3 are the ones he leaves on the run;
#     NO LOOSE PIECE EVER HAS A TOOTH ON IT: a lone hook or bolt reads as a letter or a sign. The teeth sink to a plain
#     circle first, and only then does it break, into long smooth arcs; and a ring on broken ground (an edge, stairs, a
#     wall) is a plain circle from the start, fading by whole stretches where the ground ends;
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
	return smoothstep(-0.15, 0.2, v.z - b.z) * (1.0 - smoothstep(0.42, 0.64, abs(x)));
}
// his flame's colors: 0 dark plum, 0.35 magenta, 0.75 orange, 1 pale hot orange (linear)
vec3 co_ramp(float k) {
	vec3 c = mix(vec3(0.09, 0.004, 0.07), vec3(1.0, 0.03, 0.31), smoothstep(0.0, 0.35, k));
	c = mix(c, vec3(1.1, 0.075, 0.03), smoothstep(0.35, 0.56, k));   // (by way of red: straight across is salmon)
	c = mix(c, vec3(1.15, 0.23, 0.012), smoothstep(0.52, 0.75, k));
	return mix(c, vec3(1.45, 0.66, 0.2), smoothstep(0.78, 1.0, k));
}
// how high tooth i of a ring's n stands: every other one is below the line; the signal is louder in three places round
// the ring (even all round, it was a cogwheel)
float co_tooth(float i, float n, float rn) {
	float k = mod(i, n);
	float loud = smoothstep(-0.9, 0.7, sin(6.2831853 * 3.0 * k / n + rn * 6.0));
	return (mod(k, 2.0) < 0.5 ? 1.0 : -1.0) * mix(0.36, 1.0, loud);
}
// how far p is from half a step (the upper half: up from the middle at x 0, round the corner, along the top at h)
float co_half(vec2 p, float h, float rr, float far) {
	vec2 q = p - vec2(rr, h - rr);
	float d = length(vec2(p.x, p.y - clamp(p.y, 0.0, h - rr)));
	d = min(d, length(vec2(max(rr - p.x, 0.0) + max(p.x - far, 0.0), p.y - h)));
	return q.x < 0.0 && q.y > 0.0 ? min(d, abs(length(q) - rr)) : d;
}
// how far p (m from the wall between two teeth, and out from the ring's middle line) is from the step there, from height a
// before it to b after it: straight in or out, its corners round; cell: a tooth's width
float co_step(vec2 p, float a, float b, float cell) {
	p.y = (p.y - 0.5 * (a + b)) * (b > a ? 1.0 : -1.0);
	float h = 0.5 * abs(b - a);
	float rr = min(0.18 * cell, h);
	return min(co_half(p, h, rr, 0.5 * cell), co_half(-p, h, rr, 0.5 * cell));
}
// what is seen at uv (0..1 across the screen), in the world
vec3 co_seen(vec2 uv, mat4 to_world) {
	vec4 g = to_world * vec4(uv * 2.0 - 1.0, textureLod(depth_tex, uv, 0.0).r, 1.0);
	return g.xyz / g.w;
}
// 1 where the ground a ring lies on goes on at w, 0 where it ends, steps up or down or has something solid on it, as far as
// this camera can see. k: the body's scale, px: a pixel (of the screen)
float co_lies(vec3 w, float k, mat4 to_clip, mat4 to_world, vec2 px, float tol) {
	vec4 q = to_clip * vec4(w, 1.0);
	vec2 uv = q.xy / max(q.w, 0.01) * 0.5 + 0.5;
	if (q.w < 0.05 || min(uv.x, uv.y) < 0.01 || max(uv.x, uv.y) > 0.99) {
		return 1.0;
	}
	float raw = textureLod(depth_tex, uv, 0.0).r;
	if (raw <= 0.0) {
		return 1.0;
	}
	vec4 at = to_world * vec4(uv * 2.0 - 1.0, raw, 1.0);
	vec3 g = at.xyz / at.w;
	float up = (g.y - w.y) / k;
	tol = 0.025 + tol * q.w;
	if (abs(up) < tol) {
		return 1.0;
	}
	if (up > 0.0) {
		// (something in front, or on it: he himself never counts, nor what is seen high up)
		float off = length(g.xz - hist[0].xz) / k;
		if (up > 0.7 || off < 0.38 || (off < 0.8 && up > 0.35)) {
			return 1.0;
		}
	}
	// a face or a top, flat for some pixels round? (grass and the like, swaying, would make it flicker)
	vec3 g1 = co_seen(uv + px * vec2(3.0, 0.0), to_world) - g;
	vec3 g2 = co_seen(uv + px * vec2(0.0, 3.0), to_world) - g;
	vec3 g3 = co_seen(uv - px * vec2(3.0, 3.0), to_world) - g;
	vec3 n = normalize(cross(g1, g2) + vec3(0.0, 1e-12, 0.0));
	if (up > 0.0 && abs(dot(n, g3)) > 0.15 * length(g3)) {
		return 1.0;
	}
	return smoothstep(0.5, 0.75, abs(n.y)) * (1.0 - smoothstep(0.1, 0.16, abs(up)));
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
			fade *= 1.0 - 0.96 * co_over(co_place(pc, age * P, sc), VIEW_MATRIX);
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
			fade *= 1.0 - 0.96 * co_over(co_place(pc, age * P, sc), VIEW_MATRIX);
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
			fade *= 1.0 - 0.96 * co_over(co_place(pc, age * P, sc), VIEW_MATRIX);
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
			// he stands; past them a little up or down still is)
			float rise = clamp(-dot(gn.xz, e) / (abs(gn.y) > 1e-9 ? gn.y : 1e-9), -0.4, 0.4);
			float past = smoothstep(0.5, 0.9, d);
			float level = (1.0 - smoothstep(0.02 + 0.08 * past, 0.045 + 0.115 * past, up)) * smoothstep(-0.16, -0.1, up);
			float slope = 1.0 - smoothstep(0.004, 0.01 + 0.06 * past, abs(up - rise));
			vec2 grad = clamp(-gn.xz / (abs(gn.y) > 1e-9 ? gn.y : 1e-9), vec2(-1.0), vec2(1.0)) * slope;
			mat4 to_clip = PROJECTION_MATRIX * VIEW_MATRIX;
			mat4 to_world = INV_VIEW_MATRIX * INV_PROJECTION_MATRIX;
			vec2 pix = 1.0 / VIEWPORT_SIZE;
			float tol = 3.0 * pix.y / abs(PROJECTION_MATRIX[1][1]);
			if (on > 0.0 && slope > level && d < 0.55) {
				// (a slope has to go on past his boots, or it is only a slanting bit of one)
				vec2 f = e / d * 0.64;
				slope *= co_lies(co_c.xyz + co_c.w * vec3(f.x, dot(grad, f) - 0.02, f.y), co_c.w, to_clip, to_world, pix, tol);
			}
			on *= max(level, slope);
			float dist = length(gw - CAMERA_POSITION_WORLD);
			float r = md.z;
			// (softer close by on the run, the whole ring at once: a bright line sweeping past under the camera flickers)
			float soft = smoothstep(mix(0.4, 1.6, run_by), mix(1.0, 4.2, run_by), length(co_c.xyz - CAMERA_POSITION_WORLD));
			if (on > 0.0 && abs(d - r) < min(0.12 * r, 0.075) * (1.0 - smoothstep(0.36, 0.54, age)) + 0.12) {   // (nothing of it further off: most of its square is empty)
				// a pixel's size on the ground here, across the ring's line
				float sl = max(abs(look.y), 0.05);
				float along = dot(e / d, look.xz / max(length(look.xz), 1e-3));
				float px = 1.4 * dist / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * sqrt(along * along / (sl * sl) + 1.0 - along * along) / co_c.w;
				// how much of the ring for a radian or so either way lies on the ground (the nearer the more it counts): looked up
				// in seven places, and where two differ the edge between them is looked for
				float lies = 0.0;
				float v0 = 1.0;
				float o0 = -1.0;
				for (int j = 0; j <= 6; j++) {
					float o1 = float(j) / 3.0 - 1.0;
					vec2 f = vec2(cos(o1 * 0.95), sin(o1 * 0.95));
					f = vec2(e.x * f.x - e.y * f.y, e.x * f.y + e.y * f.x) / d * r;
					float v1 = co_lies(co_c.xyz + co_c.w * vec3(f.x, dot(grad, f) - 0.02, f.y), co_c.w, to_clip, to_world, pix, tol);
					if (j > 0) {
						float lo = o0;
						float hi = o1;
						if (abs(v1 - v0) > 0.05) {
							for (int b = 0; b < 4; b++) {
								float m = 0.5 * (lo + hi);
								f = vec2(cos(m * 0.95), sin(m * 0.95));
								f = vec2(e.x * f.x - e.y * f.y, e.x * f.y + e.y * f.x) / d * r;
								float vm = co_lies(co_c.xyz + co_c.w * vec3(f.x, dot(grad, f) - 0.02, f.y), co_c.w, to_clip, to_world, pix, tol);
								if (abs(vm - v0) < abs(vm - v1)) { lo = m; } else { hi = m; }
							}
						}
						float at = 0.5 * (lo + hi);
						float c0 = 0.5 * (o0 + sin(3.14159 * o0) / 3.14159);
						float ca = 0.5 * (at + sin(3.14159 * at) / 3.14159);
						float c1 = 0.5 * (o1 + sin(3.14159 * o1) / 3.14159);
						lies += (ca - c0) * v0 + (c1 - ca) * v1;
					}
					v0 = v1;
					o0 = o1;
				}
				// the square wave: flat teeth in and out, straight walls, round corners. They are all sunk before the ring
				// breaks (age) and before it dims under the camera (soft), and where the ground isn't whole all round, by
				// twelve places that stay where they are, it never has any
				float teeth = (1.0 - smoothstep(0.36, 0.54, age)) * smoothstep(0.5, 0.95, soft);
				if (teeth > 0.0) {
					float gone = 0.0;
					for (int j = 0; j < 12; j++) {
						float o = float(j) * 2.39996;
						vec2 f = vec2(cos(o), sin(o)) * mix(0.42, 0.98, sqrt((float(j) + 0.5) / 12.0));
						gone += 1.0 - co_lies(co_c.xyz + co_c.w * vec3(f.x, dot(grad, f) - 0.02, f.y), co_c.w, to_clip, to_world, pix, tol);
					}
					teeth *= 1.0 - smoothstep(0.4, 1.4, gone);
				}
				float amp = min(0.12 * r, 0.075) * teeth;
				float n = part == 3 ? 24.0 : 36.0;
				float x = atan(e.y, e.x) / 6.2831853 * n + tm * 0.35 + rnd * 40.0;
				float i = floor(x);
				float cell = 6.2831853 * d / n;
				float y = d - r;
				float h0 = amp * co_tooth(i, n, rnd);
				float dd = min(co_step(vec2((x - i) * cell, y), amp * co_tooth(i - 1.0, n, rnd), h0, cell),
						co_step(vec2((x - i - 1.0) * cell, y), h0, amp * co_tooth(i + 1.0, n, rnd), cell));
				// then it breaks into long arcs: gaps open at five places round it, each in its own time, their ends soft
				float at = mod(x, n) / n * 5.0;
				float near = abs(fract(at + 0.5) - 0.5);   // (how far from the nearest of them: 0.5 halfway to the next)
				float gap = 0.42 * smoothstep(0.0, 0.36, age - 0.57 - 0.07 * hf(mod(floor(at + 0.5), 5.0), rnd + 0.37));
				float open = smoothstep(0.0, 0.1, gap);   // (it dims open: cut open it was a dark slit through the glow)
				float arc = mix(1.0, smoothstep(0.5 * gap - 0.04, 0.5 * gap + 0.13, near), open) * smoothstep(0.62, 0.98, lies);
				float w0 = max(0.0125, px);   // (never under a pixel or so: it dims instead)
				float line = (1.0 - smoothstep(w0 - px, w0 + px + 0.002, dd)) * 0.0125 / w0;
				float halo = exp(-dd * 24.0) * 0.38 * (1.0 - smoothstep(0.04, 0.12, dd));
				float k = clamp(y / max(amp, 0.03) * 0.5 + mix(0.68, 0.5, teeth), 0.0, 1.0);
				a = max(line, halo) * arc * on * 0.92;
				col = co_ramp(mix(0.3, 0.78, k) + 0.1 * line);
				glow = mix(0.45, 0.12, line * arc);   // (the line covers more than it lights: on snow light alone is lost)
			}
			a *= mix(1.0, 0.7, run_by) * soft;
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
