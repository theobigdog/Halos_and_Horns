# The full-set aura of the Snow Angel (set_auras.gd; Dec 22, one of the six new angels): "First snow". Looks only: no
# light, no sound, no gameplay. Built from her own look (snow_angel.gd: a puffy white coat, a pale blue scarf, knitted
# mittens; her snowflake halo; her blessing snowball). Soft and white where the Frost Demon's is hard and electric blue
# (his: spiky flakes, ice crystals and mist; hers has none of the last two):
#   - 0 snow falling gently round her: mostly soft fluffy clumps, one in three a lacy six-armed flake;
#   - 1 a light frost on the ground at her feet: six-armed ferns of rime that form and melt away, a slow, shallow
#     shimmer over them. They lie on the real ground (read from the depth), never across her boots, and lose their
#     fine lines with distance rather than shimmering;
#   - 2 a few tiny glints of frost just over it, a slow twinkle (under 0.4 Hz).
# Sizes, counts and speeds are first guesses, by eye.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd. Every sprite
# here has a life or is shed, so as the body runs it is left behind along the path: set_auras.gd.)
# At a run the long slow lives alone would leave one sprite every few metres, so each part keeps some more for the wake
# (`wake` below: shorter lives, shown only if born on the run), and anything born on the run fades in sooner (about 0.3 s).
extends RefCounted

const LABEL := "First snow"
const PARTS := [36, 13, 7]   # snow 24 + 12 in the wake, frost on the ground 8 + 5, glints (56)

const HELPERS := """
varying vec4 sa_c;   // a ground mark: its middle in the world (xyz) and its radius
// where a mark at pc left `ago` seconds back lies in the world (k: the body's scale)
vec3 sa_place(vec3 pc, float ago, float k) {
	vec4 was = aura_was(ago);
	float cd = cos(was.w);
	float sd = sin(was.w);
	return was.xyz + k * vec3(pc.x * cd + pc.z * sd, pc.y, -pc.x * sd + pc.z * cd);
}
// a six-armed fern of frost, e from its middle (1 at its edge), turned by `turn`; w how wide its lines are
float sa_fern(vec2 e, float turn, float w) {
	float r = length(e);
	float an = mod(atan(e.y, e.x) + turn, 1.0472) - 0.5236;
	float u = r * cos(an);
	float v = r * abs(sin(an));
	float arm = 1.0 - smoothstep(w * 0.5, w * 1.6, v);
	float b = (u - v * 0.577) / 0.15;
	float barb = 1.0 - smoothstep(w * 0.5, w * 1.6, abs(fract(b) - 0.5) * 0.15 * 0.866);
	barb *= 1.0 - smoothstep(0.9, 1.05, v / max((0.86 - u) * 0.5, 0.02));
	return max(arm, barb * 0.8) * (1.0 - smoothstep(0.7, 0.86, r));
}
"""

const VERTEX := """
		bool wake = false;   // one of the wake's own (see the header)
		float u = s1;        // its phase among its own kind
		float born = 0.0;    // 1: born on the run
		float mv = 0.0;      // how far through its motion it is (a short-lived one goes less far, at the same pace)
		if (part == 0) {
			// snow falling round her, swaying a little
			wake = s1 >= 24.0 / 36.0; u = wake ? (s1 * 36.0 - 24.0) / 12.0 : s1 * 36.0 / 24.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(5.5, 8.0, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float an = s3 * 6.2832 + rnd * 2.0 + mv * 0.4;
			float r = 0.34 + 0.44 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r + sin(age * 6.0 + rnd * 9.0) * 0.06, mix(2.15, 0.05, wake ? 0.55 * hf(cy, s3 + 0.9) + mv : age), sin(an) * r + cos(age * 5.0 + rnd * 7.0) * 0.05);
			float lace = step(0.66, hf(cy, s3 + 0.8));
			sz = lace > 0.5 ? 0.085 + 0.03 * hf(cy, s3 + 0.6) : 0.045 + 0.035 * hf(cy, s3 + 0.6);
			ex = lace > 0.5 ? 1.0 + rnd * 6.0 + age * 1.5 : 0.0;   // (0: a clump; else a lacy flake, and its turn + 1)
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.14, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.86, 1.0, age));
		} else if (part == 1) {
			// a fern of frost on the ground, forming and melting
			ground = 1.0;
			wake = s1 >= 8.0 / 13.0; u = wake ? (s1 * 13.0 - 8.0) / 5.0 : s1 * 13.0 / 8.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(6.0, 8.0, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float an = floor(u * 8.0 + 0.001) * 2.3562 + rnd * 0.7;
			float r = 0.2 + 0.36 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.02, sin(an) * r);
			patch = 0.24 + 0.12 * hf(cy, s3 + 0.5);
			float sc = length(MODEL_MATRIX[1].xyz);
			sa_c = vec4(sa_place(pc, age * P, sc), patch * sc);
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.3, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.62, 1.0, age));
		} else {
			// a glint of frost, low over the ground
			ground = 1.0;
			P = mix(3.6, 5.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 4.0;
			float r = 0.25 + 0.45 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.05 + 0.2 * hf(cy, s3 + 0.5), sin(an) * r);
			sz = 0.075;
			fade = smoothstep(0.0, 0.4, age) * (1.0 - smoothstep(0.5, 1.0, age));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			if (md.z < 0.5) {
				// a fluffy clump, a cool shadow under it so it reads against a bright sky
				float n = vnoise(vec3(p * 3.0 + rnd * 20.0, rnd * 7.0));
				float e = length(p) + (n - 0.5) * 0.35;
				a = 1.0 - smoothstep(0.25, 0.88, e);
				col = mix(lin(vec3(0.66, 0.79, 0.95)), lin(vec3(0.98, 0.99, 1.0)), smoothstep(-0.45, 0.25, p.y - e * 0.3 + 0.15));
				glow = 0.12;
			} else {
				// a lacy flake: six feathered arms
				float w = max(0.035, fwidth(p.y) * 0.9);
				float f = sa_fern(p * 0.95, md.z - 1.0, w);
				a = max(f, exp(-r2 * 26.0) * 0.8);
				a = max(a, (1.0 - smoothstep(0.2, 0.8, sqrt(r2))) * 0.22);
				col = mix(lin(vec3(0.62, 0.8, 0.98)), lin(vec3(0.97, 0.99, 1.0)) * 1.05, f);
				glow = 0.25;
			}
		} else if (part == 1) {
			// (the real ground under this pixel, from the depth behind it: the light lies on the ground and round
			// anything standing in it, never across a hem or boots; e: from its middle, 1 at its edge)
			vec4 gs = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_tex, SCREEN_UV, 0.0).r, 1.0);
			vec3 gw = (INV_VIEW_MATRIX * vec4(gs.xyz / gs.w, 1.0)).xyz;
			vec2 e = (gw.xz - sa_c.xz) / max(sa_c.w, 0.01);
			float on = (1.0 - smoothstep(0.08, 0.16, gw.y - sa_c.y)) * smoothstep(-0.5, -0.3, gw.y - sa_c.y);
			vec3 gn = cross(dFdx(gw), dFdy(gw));   // (only on what lies flat: not up a hem)
			on *= smoothstep(0.55, 0.8, abs(gn.y) / max(length(gn), 1e-9));
			// (a pixel there, in its own widths: the fine lines go before they are too thin to draw)
			float px = 2.0 * max(-VERTEX.z, 0.05) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) / max(sa_c.w, 0.01);
			float fern = sa_fern(e, rnd * 6.2832, max(0.02, px * 1.2)) * (1.0 - smoothstep(0.02, 0.06, px));
			float haze = 1.0 - smoothstep(0.1, 0.86, length(e));
			float sh = vnoise(vec3(gw.xz * 5.0, tm * 0.3));
			a = (fern * 0.62 + haze * 0.2) * (0.78 + 0.3 * sh) * on;
			col = mix(lin(vec3(0.74, 0.87, 1.0)), lin(vec3(0.97, 0.99, 1.0)), fern) * 0.72;
			glow = 0.25;
		} else {
			// a tiny six-rayed glint
			a = exp(-r2 * 45.0) + exp(-r2 * 9.0) * 0.15;
			for (int i = 0; i < 3; i++) {
				vec2 d = vec2(cos(float(i) * 1.0472 + 0.5236), sin(float(i) * 1.0472 + 0.5236));
				a += exp(-abs(dot(p, vec2(-d.y, d.x))) * 24.0 - abs(dot(p, d)) * 3.6) * 0.5;
			}
			a = min(a, 1.0) * 0.8;
			col = mix(lin(vec3(0.6, 0.82, 1.0)), vec3(1.2), exp(-r2 * 20.0));
			glow = 0.6;
		}
		a *= smoothstep(0.6, 1.8, -VERTEX.z);   // (gone before it reaches the camera: one left behind on the run never fills the screen)
"""
