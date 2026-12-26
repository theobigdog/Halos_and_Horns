# STAND-IN (a copy of disco_angel.gd), to be replaced.
# The full-set aura of the Disco Angel (set_auras.gd; Dec 22, one of the six new angels): "Slow dance". Looks only: no
# light source, no sound, no gameplay. Built from his own look (disco_angel.gd: white, gold sequins; his mirror-ball
# halo; his blessing mirror_ball):
#   - 0 soft pastel dots of light drifting slowly over the ground round him, three rings of them all going the same way at
#     the same pace, as a mirror ball turning above him would throw them. They lie on the real ground (read from the
#     depth), so they run round his boots and never over him;
#   - 1 a few gold sequins turning over slowly as they float down.
# FLASHING IS A SAFETY MATTER HERE ABOVE ALL: the dots never blink or change colour. Each keeps one colour and one
# brightness, swells in and out over 6-8 seconds, has a soft edge and moves about 0.2 m/s at most, so any one spot of the
# ground takes the better part of a second to brighten and as long to dim. Don't speed it up or put it on a beat.
# Sizes, counts and speeds are first guesses, by eye.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd. Every sprite
# here has a life or is shed, so as the body runs it is left behind along the path: set_auras.gd.)
# At a run the long slow lives alone would leave one sprite every few metres, so each part keeps some more for the wake
# (`wake` below: shorter lives, shown only if born on the run), and anything born on the run fades in sooner (about 0.3 s).
extends RefCounted

const LABEL := "Slow dance"
const PARTS := [44, 14]   # dots of light 30 + 14 in the wake, sequins 8 + 6 (58)

const HELPERS := """
varying vec4 da_c;   // a ground mark: its middle in the world (xyz) and its radius
// where a mark at pc left `ago` seconds back lies in the world (k: the body's scale)
vec3 da_place(vec3 pc, float ago, float k) {
	vec4 was = aura_was(ago);
	float cd = cos(was.w);
	float sd = sin(was.w);
	return was.xyz + k * vec3(pc.x * cd + pc.z * sd, pc.y, -pc.x * sd + pc.z * cd);
}
vec3 da_pastel(float i) {
	int k = int(clamp(i, 0.0, 0.999) * 5.0);
	return lin(k == 0 ? vec3(1.0, 0.6, 0.82) : (k == 1 ? vec3(0.76, 0.66, 1.0) : (k == 2 ? vec3(0.55, 0.84, 1.0) : (k == 3 ? vec3(0.6, 0.98, 0.78) : vec3(1.0, 0.82, 0.55)))));
}
"""

const VERTEX := """
		bool wake = false;   // one of the wake's own (see the header)
		float u = s1;        // its phase among its own kind
		float born = 0.0;    // 1: born on the run
		float mv = 0.0;      // how far through its motion it is (a short-lived one goes less far, at the same pace)
		if (part == 0) {
			// a dot of light on the ground: its place in one of three rings, all turning together
			ground = 1.0;
			wake = s1 >= 30.0 / 44.0; u = wake ? (s1 * 44.0 - 30.0) / 14.0 : s1 * 44.0 / 30.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(6.0, 8.0, s2); t = tm / P + (wake ? u : fract(s2 * 7.0 + s3 * 3.0)); cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float k = floor(u * 30.0 + 0.001);
			float ring = mod(k, 3.0);
			float an = (floor(k / 3.0) + ring / 3.0) * 0.62832 + (rnd - 0.5) * 0.2 + tm * 0.19;
			float r = 0.44 + 0.32 * ring + 0.05 * (hf(cy, s3 + 0.3) - 0.5);
			pc = vec3(cos(an) * r, 0.02, sin(an) * r);
			patch = 0.085 + 0.022 * ring;
			float sc = length(MODEL_MATRIX[1].xyz);
			da_c = vec4(da_place(pc, age * P, sc), patch * sc);
			ex = hf(cy, s3 + 0.6);   // its colour
			fade = sin(3.14159 * age) * sin(3.14159 * age);
			fade = mix(fade, smoothstep(0.0, wake ? 0.15 : 0.06, age) * (1.0 - smoothstep(0.35, 1.0, age)), born) * (wake ? born : 1.0);
		} else {
			// a gold sequin, floating down, turning over once in about eight seconds
			wake = s1 >= 8.0 / 14.0; u = wake ? (s1 * 14.0 - 8.0) / 6.0 : s1 * 14.0 / 8.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(5.0, 7.0, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float an = u * 6.2832 + rnd * 1.5 + mv * 0.6;
			float r = 0.46 + 0.24 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, mix(1.6 - 0.5 * hf(cy, s3 + 0.5), 0.12, mv), sin(an) * r);
			sz = 0.07 + 0.02 * hf(cy, s3 + 0.7);
			ex = age * P * 0.8 + rnd * 6.0;
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.16, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.8, 1.0, age));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// (the real ground under this pixel, from the depth behind it: the light lies on the ground and round
			// anything standing in it, never across a hem or boots; e: from its middle, 1 at its edge)
			vec4 gs = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_tex, SCREEN_UV, 0.0).r, 1.0);
			vec3 gw = (INV_VIEW_MATRIX * vec4(gs.xyz / gs.w, 1.0)).xyz;
			vec2 e = (gw.xz - da_c.xz) / max(da_c.w, 0.01);
			float on = (1.0 - smoothstep(0.08, 0.16, gw.y - da_c.y)) * smoothstep(-0.5, -0.3, gw.y - da_c.y);
			vec3 gn = cross(dFdx(gw), dFdy(gw));   // (only on what lies flat: not up a hem)
			on *= smoothstep(0.55, 0.8, abs(gn.y) / max(length(gn), 1e-9));
			float d = length(e);
			a = (1.0 - smoothstep(0.35, 0.88, d)) * on * 0.62;
			col = da_pastel(md.z) * 0.95;
			glow = 0.55;
		} else {
			// a sequin: a little gold disc with a hole near its top, seen more and less edge-on; its gold hardly changes
			float turn = 0.5 + 0.5 * cos(md.z);                 // (one slow swing, never edge-on)
			float wid = mix(0.4, 0.8, turn);
			vec2 q = vec2(p.x * cos(0.5 * rnd) - p.y * sin(0.5 * rnd), p.x * sin(0.5 * rnd) + p.y * cos(0.5 * rnd));
			vec2 u = vec2(q.x / wid, q.y / 0.8);
			float rr = length(u);
			float px = max(fwidth(p.y), 1e-4) * 1.6;
			a = (1.0 - smoothstep(0.95 - px, 0.95 + px, rr)) * smoothstep(0.1, 0.1 + px, length(u - vec2(0.0, 0.62)));
			vec3 c = mix(lin(vec3(0.72, 0.47, 0.1)), lin(vec3(1.0, 0.82, 0.36)), smoothstep(-0.7, 0.7, u.y - 0.4 * u.x));
			c = mix(c, lin(vec3(1.0, 0.94, 0.7)), exp(-dot(u - vec2(-0.25, 0.2), u - vec2(-0.25, 0.2)) * 7.0) * 0.6);
			c = mix(c, lin(vec3(0.5, 0.3, 0.06)), smoothstep(0.76, 0.9, rr) * 0.7);
			col = c;
			glow = 0.05;
		}
		a *= smoothstep(0.6, 1.8, -VERTEX.z);   // (gone before it reaches the camera: one left behind on the run never fills the screen)
"""
