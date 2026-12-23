# The full-set aura of the Moon Priestess (set_auras.gd; Dec 22, one of the six new angels): "Moonrise". Looks only: no
# light, no sound, no gameplay. Built from her own look (moon_priestess.gd: silver-grey, midnight navy, silver
# flower-stars; her moon-phase halo; her blessing moon_crescent). Quiet and slow: everything hangs rather than falls
# (the Prismatic Seraph's stars fall and are rainbow-tinted, the Storm Seraph's are clouds and lightning):
#   - 0 silver star motes hanging round her, drifting up very slowly, a slow shallow twinkle (under 0.4 Hz);
#   - 1 seven little moons going round her once a minute, each at its own phase, thin crescent through full to thin
#     crescent, the dark part a faint navy (no life of their own: shed along her path as she runs);
#   - 2 a faint pool of moonlight on the ground at her feet: five soft pools whose lives overlap so evenly that their sum
#     hardly changes; it lies on the real ground (read from the depth), never across her hem.
# Sizes, counts and speeds are first guesses, by eye.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd. Every sprite
# here has a life or is shed, so as the body runs it is left behind along the path: set_auras.gd.)
# At a run the long slow lives alone would leave one sprite every few metres, so each part keeps some more for the wake
# (`wake` below: shorter lives, shown only if born on the run), and anything born on the run fades in sooner (about 0.3 s).
extends RefCounted

const LABEL := "Moonrise"
const PARTS := [34, 7, 9]   # star motes 22 + 12 in the wake, moons, pools of moonlight 5 + 4 (50)

const HELPERS := """
varying vec4 mp_c;   // a ground mark: its middle in the world (xyz) and its radius
// where a mark at pc left `ago` seconds back lies in the world (k: the body's scale)
vec3 mp_place(vec3 pc, float ago, float k) {
	vec4 was = aura_was(ago);
	float cd = cos(was.w);
	float sd = sin(was.w);
	return was.xyz + k * vec3(pc.x * cd + pc.z * sd, pc.y, -pc.x * sd + pc.z * cd);
}
"""

const VERTEX := """
		bool wake = false;   // one of the wake's own (see the header)
		float u = s1;        // its phase among its own kind
		float born = 0.0;    // 1: born on the run
		float mv = 0.0;      // how far through its motion it is (a short-lived one goes less far, at the same pace)
		if (part == 0) {
			// a silver star mote, hanging, drifting up a little
			wake = s1 >= 22.0 / 34.0; u = wake ? (s1 * 34.0 - 22.0) / 12.0 : s1 * 34.0 / 22.0;
			P = wake ? mix(2.0, 2.8, s2) : mix(6.0, 9.0, s2); t = tm / P + u; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			float an = s3 * 6.2832 + rnd * 2.4 + mv * 0.35;
			float r = 0.42 + 0.45 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.2 + 1.5 * hf(cy, s3 + 0.5) + mv * 0.28, sin(an) * r);
			float big = hf(cy, s3 + 0.7);
			sz = 0.055 + 0.065 * big * big;
			fade = (wake ? born : 1.0) * smoothstep(0.0, mix(0.25, wake ? 0.13 : 0.05, born), age) * (1.0 - smoothstep(0.7, 1.0, age)) * (0.84 + 0.16 * sin(tm * 2.0 + rnd * 40.0));
		} else if (part == 1) {
			// the moons, going slowly round her, in the order of their phases
			trail = 0.0;    // (no life of its own: standing as built, moving shed along the path)
			float an = s1 * 6.2832 + tm * 0.105;
			float r = 0.66 + 0.06 * s2;
			pc = vec3(cos(an) * r, 1.02 + 0.2 * sin(an + 0.9) + 0.03 * sin(tm * 0.6 + s3 * 9.0), sin(an) * r);
			ex = 0.15 + 0.7 * floor(s1 * 7.0 + 0.001) / 6.0;   // its phase: 0 new, 0.5 full
			sz = 0.13 + 0.035 * abs(ex - 0.5) * 2.0;             // (the crescents a little bigger, as on her halo)
			rnd = s3;
			fade = 1.0;
		} else {
			// moonlight on the ground (even phases and a sin2 fade: with all five the sum never changes)
			ground = 1.0;
			wake = s1 >= 5.0 / 9.0; u = wake ? (s1 * 9.0 - 5.0) / 4.0 : s1 * 9.0 / 5.0;
			P = wake ? mix(2.0, 2.8, s2) : 7.0; t = tm / P + (wake ? u : floor(u * 5.0 + 0.001) / 5.0); cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			born = smoothstep(0.5, 2.0, aura_speed(age * P)); mv = wake ? age * 0.4 : age;
			pc = vec3((rnd - 0.5) * 0.12, 0.02, (hf(cy, s3 + 0.4) - 0.5) * 0.12);
			patch = 0.78;
			float k = length(MODEL_MATRIX[1].xyz);
			mp_c = vec4(mp_place(pc, age * P, k), patch * k);
			fade = sin(3.14159 * age) * sin(3.14159 * age);
			fade = mix(fade, smoothstep(0.0, wake ? 0.15 : 0.06, age) * (1.0 - smoothstep(0.3, 1.0, age)), born) * (wake ? born : 1.0);
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// a silver star: four long thin rays and four short ones round a soft heart
			vec2 d = vec2(p.x + p.y, p.x - p.y) * 0.7071;
			a = exp(-r2 * 34.0) + exp(-r2 * 7.0) * 0.2
					+ (exp(-abs(p.x) * 22.0 - abs(p.y) * 3.0) + exp(-abs(p.y) * 22.0 - abs(p.x) * 3.0)) * 0.7
					+ (exp(-abs(d.x) * 26.0 - abs(d.y) * 7.0) + exp(-abs(d.y) * 26.0 - abs(d.x) * 7.0)) * 0.35;
			a = min(a, 1.0);
			col = mix(lin(vec3(0.62, 0.7, 0.95)), lin(vec3(0.95, 0.97, 1.0)) * 1.35, exp(-r2 * 14.0));
			glow = 0.55;
		} else if (part == 1) {
			// a moon at its phase: the lit part bounded by half an ellipse, soft seas on it, the rest a faint navy
			float tl = (rnd - 0.5) * 0.3 - 0.3;
			vec2 q = vec2(p.x * cos(tl) - p.y * sin(tl), p.x * sin(tl) + p.y * cos(tl));
			float R = 0.62;
			float rr = length(q);
			float px = max(fwidth(p.y), 1e-4);
			float disc = 1.0 - smoothstep(R - px, R + px, rr);
			float ed = cos(md.z * 6.2832) * sqrt(max(R * R - q.y * q.y, 0.0));
			float lit = md.z < 0.5 ? smoothstep(-1.5 * px - 0.02, 1.5 * px + 0.02, q.x - ed) : smoothstep(-1.5 * px - 0.02, 1.5 * px + 0.02, -q.x - ed);
			float seas = smoothstep(0.5, 0.75, vnoise(vec3(q * 3.4 + 5.0, 2.0 + rnd * 9.0)));
			vec3 silver = mix(lin(vec3(0.94, 0.95, 1.0)), lin(vec3(0.72, 0.77, 0.9)), seas * 0.7);
			vec3 navy = lin(vec3(0.13, 0.18, 0.36));
			float halo = exp(-max(rr - R, 0.0) * 9.0) * 0.22 * (0.4 + 0.6 * (1.0 - abs(md.z - 0.5) * 2.0));
			float da = disc * mix(0.5, 1.0, lit);
			a = max(da, halo);
			col = mix(lin(vec3(0.7, 0.78, 1.0)), mix(navy, silver, lit), disc);
			glow = mix(0.9, 0.08 + 0.1 * lit, disc);
		} else {
			// (the real ground under this pixel, from the depth behind it: the light lies on the ground and round
			// anything standing in it, never across a hem or boots; e: from its middle, 1 at its edge)
			vec4 gs = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_tex, SCREEN_UV, 0.0).r, 1.0);
			vec3 gw = (INV_VIEW_MATRIX * vec4(gs.xyz / gs.w, 1.0)).xyz;
			vec2 e = (gw.xz - mp_c.xz) / max(mp_c.w, 0.01);
			float on = (1.0 - smoothstep(0.08, 0.16, gw.y - mp_c.y)) * smoothstep(-0.5, -0.3, gw.y - mp_c.y);
			vec3 gn = cross(dFdx(gw), dFdy(gw));   // (only on what lies flat: not up a hem)
			on *= smoothstep(0.55, 0.8, abs(gn.y) / max(length(gn), 1e-9));
			float d = length(e);
			float cloud = vnoise(vec3(gw.xz * 2.6, tm * 0.12));
			a = (1.0 - smoothstep(0.15, 0.86, d)) * on * (0.055 + 0.03 * cloud);
			col = lin(vec3(0.76, 0.84, 1.0)) * 1.1;
			glow = 0.7;
		}
		a *= smoothstep(0.6, 1.8, -VERTEX.z);   // (gone before it reaches the camera: one left behind on the run never fills the screen)
"""
