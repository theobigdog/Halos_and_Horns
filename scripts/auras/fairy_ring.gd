# A full-set aura (set_auras.gd): "Fairy ring". Looks only: no light, no sound, no gameplay. A ring of dust tilted
# across her like a hoop, dipping and rising as it goes round (three heads chase each other along it, each shaking dust
# off that hangs a moment, so the ring is nearly closed), with her skirt's petals and little green hearts riding on it.
#   - 0 dust, pinches of six grains in her outfit's colors;
#   - 1 petals (lilac, violet, rose: the skirt's three layers) tumbling along the ring and falling off it;
#   - 2 little green hearts, glossy, the same green as the one on her bodice;
#   - 3 the ring's soft haze.
# Running or in the air, the ring opens into three strands plaited behind her along the way she went, petals and hearts
# falling out of them (the `wake` sprites, short-lived, shown only if born moving, keep it thick at her speed). The
# strands go round that way whichever it is (aura_went): behind her on the run, round and under her on the way up, over
# her coming down. Nothing in it belongs on the ground, so nothing needs to know where the ground was.
# Sizes, counts and speeds are first guesses, by eye.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd.)
extends RefCounted

const LABEL := "Fairy ring"
const PARTS := [38, 12, 8, 20]   # dust 22 + 16 in the wake, petals 8 + 4, hearts 5 + 3, haze 12 + 8 (78)

const HELPERS := """
const vec3 FR_COL[6] = vec3[6](vec3(0.75, 0.61, 0.95), vec3(0.57, 0.45, 0.87), vec3(0.95, 0.6, 0.78), vec3(0.99, 0.93, 0.98),
		vec3(0.98, 0.82, 0.42), vec3(0.6, 0.85, 0.42));
vec3 fr_col(float r) { return lin(FR_COL[int(min(r, 0.999) * 6.0)]); }
// where head `which` (0, 1, 2) of the ring was at time tb
vec3 fr_head(float tb, float which) {
	float an = tb * 1.75 + which * 2.0944;
	float r = 0.66 + 0.04 * sin(tb * 0.7);
	float lean = 0.34 + 0.08 * sin(tb * 0.31);       // (the hoop's tilt, its high side going slowly round her)
	return vec3(cos(an) * r, 0.92 + lean * sin(an - tb * 0.28) + 0.05 * sin(an * 3.0), sin(an) * r);
}
// the same head on the move: the three plaited round the way she went (`went`, m/s along her own axes) and behind her
vec3 fr_plait(float tb, float which, vec3 went) {
	float an = tb * 7.5 + which * 2.0944;
	vec3 dir = went / max(length(went), 1e-3);
	vec2 level = dir.xz + vec2(0.0, -0.05);
	level /= max(length(level), 1e-3);                                       // (straight up or down: as she faces)
	vec3 side = vec3(-level.y, 0.0, level.x);
	vec3 over = vec3(-level.x * dir.y, length(dir.xz), -level.y * dir.y);     // (across both: up, on the run)
	return vec3(0.0, 0.95, 0.0) + side * cos(an) * 0.46 + over * (sin(an * 2.0) * 0.2 + sin(an) * 0.24) - dir * 0.32;
}
vec2 fr_rot(vec2 p, float a) { return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }
// a plump heart: 0 at its middle, 1 on its edge
float fr_heart(vec2 q) { return length(vec2(q.x * 1.12, (q.y + 0.1) * 1.18 - 0.62 * sqrt(abs(q.x) + 0.015) + 0.08)) / 0.72; }
"""

const VERTEX := """
		float own = part == 0 ? 0.58 : (part == 3 ? 0.6 : 0.65);   // (the share that shows standing; the rest are the wake's)
		bool wake = s1 >= own;
		float u0 = wake ? (s1 - own) / (1.0 - own) : s1 / own;
		float which = min(floor(u0 * 3.0), 2.0);
		float u1 = fract(u0 * 3.0);
		P = wake ? (part == 1 || part == 2 ? 1.7 : 1.3) : (part == 1 ? 3.4 : (part == 2 ? 3.8 : 1.9));
		t = tm / P + u1 + which * 0.063; cy = floor(t);      // (the three in turn: all at once, each new pinch was a blink) age = fract(t); rnd = hf(cy, s3);
		vec3 at = fr_head(tm - age * P, which);
		vec3 went = aura_went(age * P);
		float ran = smoothstep(1.0, 4.0, length(went));
		at = mix(at, fr_plait(tm - age * P, which, went), ran);
		// (it drifts along with her for a moment before it hangs still: longer in her own view)
		at += went * 0.2 * (1.0 - exp(-age * P / 0.2)) / length(MODEL_MATRIX[1].xyz);
		float up1 = (wake ? ran : 1.0);
		vec3 sc = vec3(hf(cy, s3 + 0.2), hf(cy, s3 + 0.4), hf(cy, s3 + 0.6)) - 0.5;
		if (part == 0) {
			pc = at + sc * (0.07 + 0.2 * age + 0.1 * ran) - vec3(0.0, 0.16 * age * age, 0.0);
			sz = 0.2 + 0.08 * hf(cy, s3 + 0.8) + 0.16 * ran;
			ex = tm + rnd * 40.0;
			fade = up1 * smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.5, 1.0, age));
		} else if (part == 1) {
			// (it rides on along the ring a while, slower and slower, then falls)
			float al = 1.1 * (1.0 - exp(-age * 2.4)) * (1.0 - ran);
			at = vec3(at.x * cos(al) - at.z * sin(al), at.y, at.x * sin(al) + at.z * cos(al));
			pc = at + sc * 0.16 - vec3(0.0, 0.75 * age * age, 0.0);
			sz = 0.1 + 0.035 * hf(cy, s3 + 0.8);
			ex = rnd * 6.2832 + age * P * (rnd > 0.5 ? 1.5 : -1.5);
			sz *= mix(1.1, 1.65, ran);     // (hers to see from her own camera: at 1.25 they were specks)
			fade = up1 * smoothstep(0.0, 0.1, age) * (1.0 - smoothstep(0.7, 1.0, age));
		} else if (part == 2) {
			float al = 0.9 * age * (1.0 - ran);
			at = vec3(at.x * cos(al) - at.z * sin(al), at.y, at.x * sin(al) + at.z * cos(al));
			pc = at + sc * 0.12 + vec3(0.0, 0.18 * age, 0.0);
			sz = (0.1 + 0.03 * hf(cy, s3 + 0.8)) * (0.7 + 0.3 * smoothstep(0.0, 0.2, age));
			ex = 0.25 * sin(age * P * 2.0 + rnd * 9.0);
			sz *= mix(1.1, 1.75, ran);
			fade = up1 * smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.65, 1.0, age));
		} else {
			pc = at - vec3(0.0, 0.08 * age * age, 0.0);
			sz = 0.34 + 0.16 * age + 0.3 * ran;
			fade = up1 * mix(1.0, 0.75, ran) * smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.35, 0.95, age));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			float px1 = max(fwidth(p.x), 1e-4);
			for (int i = 0; i < 6; i++) {
				float fi = float(i);
				vec2 g0 = vec2(hf(fi, rnd * 0.99 + 0.003), hf(fi + 20.0, rnd * 0.97 + 0.005)) * 1.3 - 0.65;
				float s0 = mix(0.085, 0.15, hf(fi + 40.0, rnd * 0.95 + 0.007));
				float sg = max(s0, px1 * 1.1);
				vec2 q = p - g0;
				float k = exp(-dot(q, q) / (sg * sg)) * (s0 * s0) / (sg * sg);
				float br = 0.65 + 0.35 * sin(md.z * 1.9 + fi * 2.1);
				a += k * br;
				col += mix(fr_col(hf(fi + 60.0, rnd * 0.93 + 0.011)), vec3(1.0), 0.5 * exp(-dot(q, q) / (sg * sg) * 3.0)) * 1.5 * k * br;
			}
			col /= max(a, 1e-3);
			a = min(a * 1.15, 1.0);
			glow = 0.36;
		} else if (part == 1) {
			// a petal: round at the tip with a little notch, narrow at the foot, a paler edge, turning over as it goes
			vec2 q = fr_rot(p, md.z);
			q.x /= 0.45 + 0.55 * abs(cos(md.z * 0.8 + rnd * 5.0));
			float y = clamp((q.y + 0.8) / 1.6, 0.0, 1.0);
			float wd = 0.56 * pow(max(sin(3.14159 * pow(y, 0.72)), 0.0), 0.7) + 0.01;
			float notch = 0.12 * exp(-q.x * q.x * 60.0);
			float e = min((wd - abs(q.x)) * 1.2, (0.8 - notch - q.y));
			a = smoothstep(0.0, 0.07, e) * step(-0.8, q.y);
			vec3 c0 = rnd < 0.34 ? vec3(0.57, 0.45, 0.87) : (rnd < 0.67 ? vec3(0.77, 0.63, 0.96) : vec3(0.95, 0.6, 0.76));
			col = lin(mix(c0, vec3(1.0, 0.94, 0.99), 0.45 * smoothstep(0.25, 0.95, y) + 0.25 * (1.0 - smoothstep(0.0, 0.12, e)))) * (0.8 + 0.3 * y);
			glow = 0.12;
		} else if (part == 2) {
			// a green heart: glossy, a gold rim of light, a soft glow round it
			vec2 q = fr_rot(p, md.z);
			float h = fr_heart(q);
			float body = 1.0 - smoothstep(0.92, 1.0, h);
			vec3 c = mix(lin(vec3(0.42, 0.86, 0.5)), lin(vec3(0.12, 0.52, 0.27)), smoothstep(0.1, 1.0, h));
			c += vec3(0.75, 0.85, 0.6) * exp(-dot(q - vec2(-0.24, 0.22), q - vec2(-0.24, 0.22)) * 40.0);
			c = mix(c, lin(vec3(0.98, 0.84, 0.45)) * 1.2, smoothstep(0.8, 0.9, h) * body);
			a = max(body, exp(-r2 * 4.0) * 0.18);
			col = mix(lin(vec3(0.5, 0.95, 0.55)), c, body);
			glow = mix(0.8, 0.1, body);
		} else {
			a = exp(-r2 * 5.0) * 0.085;
			col = mix(lin(vec3(0.98, 0.62, 0.84)), lin(vec3(0.62, 0.45, 0.98)), smoothstep(0.0, 0.8, age)) * 1.1;
			glow = 0.45;
		}
		// (gone before it reaches the camera, sooner on the run: a thin bright thing sweeping past close by flickers)
		float run_by = smoothstep(2.0, 5.0, cur_speed);
		a *= smoothstep(mix(0.6, 1.2, run_by), mix(1.8, 3.1, run_by), -VERTEX.z);
"""
