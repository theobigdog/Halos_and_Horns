# STAND-IN (a copy of theo_demon.gd), to be replaced.
# The full-set aura of The Griefer (set_auras.gd). Looks only: no light, no sound, no gameplay. Built from his own look
# (scripts/tall/theo_demon*.gd: green satin and purple, a green rose, horns whose tips glow green, calm green lightning) and
# his own flame (effects.gd FLY_FIRE_SHADER, LOOK 13: a violet fire and a sour green one darting past each other):
#   0  that flame licking up round his feet (the usual fire's tongue, born one of the two colors, the other shooting up
#      through it);
#   1  rifts: straight-edged tears in the air round him that run open along their length, gape a little to show the
#      dark behind them rimmed in green light, hold, and seal again (they grow, they never flash);
#   2  petals of his green rose turning over slowly as they drift up round him, a few of them purple;
#   3  little motes of green light drifting up and fading.
# Calm on purpose: about as busy as the four built demon auras, no brighter.
# How an aura file works: see set_auras.gd's header and the shader's LOOK 100 branch (VERTEX / FRAGMENT pasted there).
extends RefCounted

const LABEL := "Rift walker"
const PARTS := [12, 8, 14, 12]   # (46: flames, rifts, blocks, motes; first guesses, by eye)

const HELPERS := """
// his flame's two fires: effects.gd grape_ramp and sour_ramp
vec3 td_grape(float k) {
	vec3 c = mix(vec3(0.018, 0.001, 0.05), vec3(0.085, 0.004, 0.24), smoothstep(0.0, 0.35, k));
	c = mix(c, vec3(0.34, 0.018, 0.95), smoothstep(0.35, 0.75, k));
	return mix(c, vec3(0.95, 0.16, 2.1), smoothstep(0.85, 1.25, k));
}
vec3 td_sour(float k) {
	vec3 c = mix(vec3(0.012, 0.09, 0.004), vec3(0.1, 0.55, 0.012), smoothstep(0.0, 0.3, k));
	c = mix(c, vec3(0.42, 1.45, 0.02), smoothstep(0.3, 0.65, k));
	return mix(c, vec3(1.25, 2.2, 0.16), smoothstep(0.85, 1.2, k));
}
// his glow (his horn tips' green) from its deep edge to a pale-hot core, linear HDR
vec3 td_glow(float k) {
	vec3 c = mix(vec3(0.004, 0.09, 0.01), vec3(0.06, 0.78, 0.09), smoothstep(0.0, 0.5, k));
	return mix(c, vec3(0.75, 1.9, 0.6), smoothstep(0.6, 1.0, k));
}
"""

const VERTEX := """
		if (part == 0) {
			// tongues of his flame licking up round his feet
			ground = 1.0;   // (out of / on the ground: none in the air)
			P = mix(1.4, 2.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s1 * 6.2832 + (rnd - 0.5) * 0.6;
			float r = 0.3 + 0.12 * hf(cy, s3 + 0.3);
			sz = 0.2 + 0.14 * hf(cy, s3 + 0.6);
			asp = vec2(0.6, 1.0);
			pc = vec3(cos(an) * r, sz * 0.46, sin(an) * r);
			fade = smoothstep(0.0, 0.3, age) * (1.0 - smoothstep(0.5, 1.0, age));
		} else if (part == 1) {
			// a rift in the air round him: it runs open, gapes, holds and seals (ex: how far open, 0..1)
			P = mix(5.0, 7.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s1 * 6.2832 + (rnd - 0.5) * 1.6;
			float r = 0.5 + 0.12 * hf(cy, s3 + 0.3);
			sz = 0.3 + 0.12 * hf(cy, s3 + 0.6);
			asp = vec2(0.5, 1.0);
			pc = vec3(cos(an) * r, 0.28 + 0.8 * hf(cy, s3 + 0.5), sin(an) * r);
			ex = smoothstep(0.04, 0.4, age) * (1.0 - smoothstep(0.68, 0.94, age));
			fade = smoothstep(0.0, 0.06, age) * (1.0 - smoothstep(0.94, 1.0, age));
		} else if (part == 2) {
			// a petal of his rose turning over as it drifts up round him
			P = mix(4.0, 5.5, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 1.5 + age * (0.5 + 0.3 * rnd);
			float r = 0.34 + 0.14 * hf(cy, s3 + 0.3) + 0.12 * age;
			pc = vec3(cos(an) * r, 0.08 + age * 1.0 + 0.1 * hf(cy, s3 + 0.5), sin(an) * r);
			// (it grows in and shrinks away rather than going see-through)
			sz = (0.05 + 0.025 * hf(cy, s3 + 0.7)) * (0.35 + 0.65 * smoothstep(0.0, 0.18, age)) * (1.0 - 0.7 * smoothstep(0.5, 1.0, age));
			ex = tm * (0.5 + 0.45 * rnd) + rnd * 30.0;   // its tumble (under a sixth of a turn a second)
			fade = smoothstep(0.0, 0.08, age) * (1.0 - smoothstep(0.88, 1.0, age));
		} else {
			// a little mote of green light drifting up and fading
			P = mix(3.0, 4.2, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0 + 0.3 * sin(age * 5.0 + rnd * 7.0);
			float r = 0.36 + 0.24 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.15 + age * 1.15 + 0.2 * hf(cy, s3 + 0.5), sin(an) * r);
			sz = 0.026 + 0.012 * hf(cy, s3 + 0.7);
			ex = (rnd - 0.5) * 0.8 + age * (rnd - 0.5);   // its slant
			fade = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.55, 1.0, age));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			vec2 f = tongue(p, rnd, tm * (1.1 + 0.5 * rnd), age, 0.0);
			a = smoothstep(0.0, 0.3, f.x);
			float yy = (p.y + 0.9) / 1.75;
			float at = age * 3.0 - 0.5 + (vnoise(vec3(p * 3.0 + rnd * 7.0, tm * 2.0)) - 0.5) * 0.7 - abs(p.x) * 0.5;
			float past = smoothstep(yy - 0.05, yy + 0.07, at);   // (how far the second color has shot up through the first)
			float sour = fract(rnd * 7.31) < 0.55 ? past : 1.0 - past;
			col = mix(td_grape(f.y), td_sour(f.y), sour);
			glow = mix(0.1, 0.2, sour) + 0.45 * smoothstep(0.5, 1.15, f.y);
		} else if (part == 1) {
			// a rift: a crack of straight segments (never a noise's level line), running open from its middle along its
			// length, then gaping into a lens of darkness rimmed with green light; a faint green haze round it
			float open = md.z;
			float yy = p.y / 0.9;
			float kk = (yy + 1.0) * 3.0;
			float ki = floor(kk);
			float cx = mix(hf(ki, rnd) - 0.5, hf(ki + 1.0, rnd) - 0.5, kk - ki) * 0.32;
			float len = max(smoothstep(0.0, 0.55, open), 0.001);
			float along = 1.0 - smoothstep(len - 0.12, len, abs(yy));
			float wy = pow(max(1.0 - abs(yy) / len, 0.0), 0.7);
			float w = (0.012 + 0.22 * smoothstep(0.3, 1.0, open)) * wy;
			float inside = w - abs(p.x - cx);
			float voidA = smoothstep(-0.008, 0.008, inside) * smoothstep(0.02, 0.05, w) * along;
			float rim = exp(-abs(inside) * 40.0) * along;
			float haze = exp(-max(-inside, 0.0) * 9.0) * 0.28 * along * open;
			float swirl = vnoise(vec3(p * 7.0 + rnd * 9.0, tm * 0.5));
			vec3 vcol = vec3(0.004, 0.003, 0.007) + vec3(0.022, 0.008, 0.04) * swirl;
			float lightA = clamp(rim * 0.95 + haze, 0.0, 1.0);
			vec3 lcol = td_glow(0.55 + 0.45 * rim);
			a = clamp(voidA + lightA, 0.0, 1.0);
			col = (vcol * voidA + lcol * lightA) / max(a, 1e-4);
			glow = clamp(lightA / max(a, 1e-4), 0.0, 1.0);
		} else if (part == 2) {
			// a petal: broad and rounded, a point where it was joined, cupped; it turns over as it goes (its width closing
			// and opening), lying at its own slant
			float an = rnd * 6.2832 + 0.35 * sin(md.z * 0.9);
			vec2 q = vec2(p.x * cos(an) - p.y * sin(an), p.x * sin(an) + p.y * cos(an)) / 0.8;
			float turn = cos(md.z);
			float wide = 0.24 + 0.76 * abs(turn);
			q.x = q.x / wide + 0.16 * (1.0 - q.y * q.y) * (1.0 - abs(turn));
			float half_w = 0.74 * pow(max(1.0 - q.y * q.y, 0.0), 0.5) * (0.62 + 0.38 * smoothstep(-1.0, 0.45, q.y));
			float d = abs(q.x) - half_w;
			a = 1.0 - smoothstep(-0.03, max(fwidth(d) * 1.5, 0.03), d);
			float cup = 0.5 + 0.5 * q.x / max(half_w, 0.05) * sign(turn);
			vec3 deep = rnd > 0.7 ? vec3(0.2, 0.06, 0.3) : vec3(0.12, 0.34, 0.09);
			vec3 pale = rnd > 0.7 ? vec3(0.62, 0.36, 0.78) : vec3(0.7, 0.94, 0.42);
			float vein = exp(-abs(q.x + 0.12 * sin(q.y * 5.0)) * 26.0) * 0.2;
			col = lin(mix(deep, pale, clamp(0.2 + 0.35 * cup + 0.4 * smoothstep(-0.8, 0.9, q.y) - vein, 0.0, 1.0))) * (turn < 0.0 ? 0.72 : 1.0);
			glow = 0.12;
		} else {
			// a mote of green light, slanted its own way, a soft glow round it
			vec2 q = vec2(p.x * cos(md.z) - p.y * sin(md.z), p.x * sin(md.z) + p.y * cos(md.z));
			float box = (abs(q.x) + abs(q.y)) * 0.8;
			float core = 1.0 - smoothstep(0.26, 0.34, box);
			a = core + exp(-r2 * 6.0) * 0.3;
			col = mix(td_glow(0.55), td_glow(0.85), core);
			glow = 0.9;
		}
"""
