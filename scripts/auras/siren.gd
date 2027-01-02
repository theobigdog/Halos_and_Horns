# The full-set aura of the Siren (set_auras.gd; Dec 31): "Encore", her song made visible. Looks only: no light, no sound, no
# gameplay. Echoes her flame (siren_song, rings of sound), her scales and her microphone:
#   - 0 bubbles rising round her, each carrying a little note (its film sea-blue and violet, the note gold or pale blue);
#   - 1 rings of sound going out over the ground from under her gown, as a loudspeaker shakes a pool: fine, wide, slow;
#   - 2 little bows of sound (three thin arcs, one inside another) going out from her to the sides at shoulder height;
#   - 3 the fine bubbles that follow the big ones;
#   - 4 a few specks of light off her sequins, drifting, with a slow twinkle.
#   - 5, 6 rings and bubbles with a shorter life, let go only on the run: her song hangs on behind her.
# Her face stays clear: nothing is born in front of it. Each has a life, so on the run it is left behind where it was born; softer
# then. (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd.)
extends RefCounted

const LABEL := "Encore"
const PARTS := [11, 4, 8, 12, 12, 6, 14]   # bubbles with notes, rings on the ground, bows of sound, fine bubbles, specks, then only in the
# wake: rings on the ground, bubbles with notes (67)

# A ring lies flat on the ground round her, but set_auras.gd draws such a patch pulled toward the camera, so that the ground
# never cuts it: its far side then ran over her gown (Ted, Jan 2: "the ripples that should be behind her are showing up on top
# of her outfit"). si_open asks what is really seen at the pixel: whatever stands up off the ring's ground hides it there.
const HELPERS := """
// 1 where the ring is seen, 0 where something stands in front of it. s: the spot seen there, cam: the eye, her: her feet (all in
// the world), y: the ring's ground. Close to her almost nothing may stick up; further out the ground itself may climb.
float si_open(vec3 s, vec3 cam, vec3 her, float y) {
	float up = s.y - y - 0.03 - 0.6 * max(distance(s.xz, her.xz) - 0.3, 0.0);
	return cam.y > y ? 1.0 - smoothstep(0.0, 0.03, up) : 1.0;
}
float si_seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a; vec2 ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
float si_head(vec2 p, vec2 at) {
	vec2 q = p - at;
	q = vec2(q.x * 0.92 + q.y * 0.39, -q.x * 0.39 + q.y * 0.92);
	return (length(q / vec2(0.3, 0.21)) - 1.0) * 0.21;
}
// how far outside a note (p -1..1): one with a flag, or two under a beam
float si_note(vec2 p, float two) {
	float d = si_head(p, vec2(-0.3, -0.55));
	d = min(d, si_seg(p, vec2(-0.04, -0.5), vec2(-0.04, 0.7)) - 0.055);
	if (two < 0.5) {
		d = min(d, si_seg(p, vec2(-0.04, 0.66), vec2(0.34, 0.28)) - 0.085 * (1.0 - smoothstep(0.0, 0.5, p.x)));
		return min(d, si_seg(p, vec2(0.32, 0.32), vec2(0.34, 0.02)) - 0.04);
	}
	d = min(d, si_head(p, vec2(0.34, -0.4)));
	d = min(d, si_seg(p, vec2(0.6, -0.35), vec2(0.6, 0.85)) - 0.055);
	return min(d, si_seg(p, vec2(-0.04, 0.64), vec2(0.6, 0.79)) - 0.11);
}
"""

const VERTEX := """
		float run = smoothstep(1.5, 5.0, cur_speed);
		if (part == 0) {
			// a bubble with a note in it, swaying up round her
			P = mix(6.5, 9.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s1 * 6.2832 * 3.0 + rnd * 1.6 + age * 0.7;
			float r = 0.5 + 0.2 * hf(cy, s3 + 0.3) + 0.08 * age;
			pc = vec3(cos(an) * r + 0.035 * sin(age * 8.0 + rnd * 7.0), 0.22 + 0.45 * hf(cy, s3 + 0.5) + age * 1.1, sin(an) * r + 0.035 * cos(age * 7.0 + rnd * 5.0));
			sz = (0.05 + 0.032 * hf(cy, s3 + 0.6)) * smoothstep(-0.25, 0.25, age);
			ex = 0.2 * sin(age * 9.0 + rnd * 6.0);
			fade = smoothstep(0.0, 0.14, age) * (1.0 - smoothstep(0.78, 1.0, age)) * mix(1.0, 0.7, run);
		} else if (part == 1) {
			// a ring going out over the ground
			ground = 1.0;
			P = 4.4; t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			pc = vec3(0.0, 0.012, 0.0);
			patch = 0.95;
			ex = (MODEL_MATRIX * vec4(pc, 1.0)).y + aura_was(age * P).y - hist[0].y;   // (how high its ground is, for si_open)
			sz = 1.0;
			fade = smoothstep(0.0, 0.18, age) * (1.0 - smoothstep(0.4, 1.0, age)) * mix(0.8, 0.45, run);
		} else if (part == 2) {
			// bows of sound leaving her to the left and the right
			P = mix(3.4, 4.6, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float sd = fract(s1 * 4.0) < 0.5 ? -1.0 : 1.0;
			float an = (hf(cy, s3 + 0.3) - 0.5) * 1.5;
			float r = 0.42 + 0.42 * age;
			pc = vec3(sd * cos(an) * r, 1.08 + 0.42 * hf(cy, s3 + 0.5) + 0.12 * age, sin(an) * r);
			sz = 0.085 + 0.1 * age;
			ex = sd;
			fade = smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(0.45, 1.0, age)) * mix(0.85, 0.5, run);
		} else if (part == 3) {
			// fine bubbles
			P = mix(4.0, 6.5, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.4;
			float r = 0.34 + 0.36 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r + 0.02 * sin(age * 11.0 + rnd * 7.0), 0.06 + age * 1.15, sin(an) * r + 0.02 * cos(age * 10.0 + rnd * 5.0));
			sz = 0.012 + 0.013 * hf(cy, s3 + 0.6);
			fade = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.75, 1.0, age)) * mix(1.0, 0.7, run);
		} else if (part == 5) {
			// a ring where she has just run, opening as it goes
			ground = 1.0;
			P = 2.0; t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			pc = vec3(0.0, 0.014, 0.0);
			patch = 0.62;
			ex = (MODEL_MATRIX * vec4(pc, 1.0)).y + aura_was(age * P).y - hist[0].y;
			sz = 1.0;
			fade = smoothstep(0.0, 0.14, age) * (1.0 - smoothstep(0.35, 1.0, age)) * 0.85 * smoothstep(1.5, 4.0, aura_speed(age * P));
		} else if (part == 6) {
			P = mix(1.8, 2.5, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = 6.2832 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * 0.36, 0.25 + 0.95 * hf(cy, s3 + 0.5) + 0.35 * age, sin(an) * 0.3);
			sz = (0.05 + 0.034 * hf(cy, s3 + 0.6)) * smoothstep(-0.25, 0.25, age);
			ex = 0.2 * sin(age * 5.0 + rnd * 6.0);
			fade = smoothstep(0.0, 0.14, age) * (1.0 - smoothstep(0.65, 1.0, age)) * smoothstep(1.5, 4.0, aura_speed(age * P));
		} else {
			// specks of light off the sequins
			P = mix(4.5, 6.5, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0 + age * 0.5;
			float r = 0.36 + 0.3 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.25 + 1.0 * hf(cy, s3 + 0.5) + 0.12 * sin(age * 3.0 + rnd * 6.0), sin(an) * r);
			sz = 0.02 + 0.018 * hf(cy, s3 + 0.6);
			ex = 0.5 + 0.5 * sin(tm * (1.6 + s2) + rnd * 30.0);
			fade = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.7, 1.0, age)) * (0.35 + 0.65 * ex) * mix(1.0, 0.7, run);
		}
"""

const FRAGMENT := """
		if (part == 0 || part == 6) {
			// a clear film, sea-blue to violet round its rim, a highlight up on its left; the note inside leans as it floats
			float d = sqrt(r2);
			float rim = smoothstep(0.55, 0.84, d) * (1.0 - smoothstep(0.86, 0.93, d));
			float an = atan(p.y, p.x);
			vec3 film = mix(lin(vec3(0.36, 0.86, 1.0)), lin(vec3(0.62, 0.44, 1.0)), 0.5 + 0.5 * sin(an * 2.0 + rnd * 9.0 + tm * 0.4));
			float cs = cos(md.z); float sn = sin(md.z);
			vec2 q = vec2(p.x * cs - p.y * sn, p.x * sn + p.y * cs) / 0.56 - vec2(0.06, -0.02);
			float nd = si_note(q, step(0.5, rnd));
			float fw = max(fwidth(nd), 0.02);
			float note = 1.0 - smoothstep(-fw, fw, nd);
			float shine = exp(-dot(p - vec2(-0.42, 0.5), p - vec2(-0.42, 0.5)) * 46.0);
			a = max(max(rim * 0.75, 0.13 * (1.0 - smoothstep(0.84, 0.92, d))), max(note * 0.96, shine * 0.9));
			vec3 ink = fract(rnd * 7.0) < 0.4 ? lin(vec3(1.0, 0.8, 0.36)) * 1.25 : lin(vec3(0.72, 0.96, 1.0)) * 1.2;
			col = mix(film, ink, note);
			col = mix(col, vec3(1.2), shine * (1.0 - note));
			glow = mix(0.45, 0.25, note);
		} else if (part == 1 || part == 5) {
			// two fine lines close together, the outer one trembling a little
			float d = sqrt(r2);
			float an = atan(p.y, p.x);
			float at = mix(0.44, 0.9, 1.0 - pow(1.0 - age, 1.4));
			float w = 0.0145 + 0.008 * age;
			float wob = 0.008 * sin(an * 14.0 + tm * 3.0) * (0.3 + age);
			float l1 = exp(-pow((d - at - wob) / w, 2.0));
			float l2 = exp(-pow((d - at + 0.055) / (w * 0.7), 2.0)) * 0.55;
			a = (l1 + l2 + 0.14 * exp(-pow((d - at) / 0.07, 2.0))) * 0.82;
			float dep = texture(depth_tex, SCREEN_UV).r;
			if (dep > 0.0) {   // (0: nothing but sky there)
				vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dep, 1.0);
				a *= si_open((INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz, INV_VIEW_MATRIX[3].xyz, MODEL_MATRIX[3].xyz, md.z);
			}
			col = mix(lin(vec3(0.08, 0.5, 1.0)), lin(vec3(0.5, 0.28, 1.0)), 0.5 + 0.5 * sin(an * 3.0 + rnd * 6.0)) * 1.3;
			glow = 0.4;
		} else if (part == 2) {
			// three arcs, one inside another, opening the way it goes
			vec2 q = vec2(p.x * sign(md.z), p.y) + vec2(0.85, 0.0);
			float d = length(q);
			float an = atan(q.y, q.x);
			float l = 0.0;
			for (int i = 0; i < 3; i++) {
				float rr = 0.7 + 0.42 * float(i);
				l += exp(-pow((d - rr) / 0.045, 2.0)) * (1.0 - 0.22 * float(i));
			}
			a = l * (1.0 - smoothstep(0.3, 0.55, abs(an))) * 0.8;
			col = mix(lin(vec3(0.45, 0.9, 1.0)), lin(vec3(0.5, 0.42, 1.0)), rnd) * 1.3;
			glow = 0.6;
		} else if (part == 3) {
			float d = sqrt(r2);
			a = smoothstep(0.45, 0.75, d) * (1.0 - smoothstep(0.8, 0.95, d)) * 0.7 + exp(-dot(p - vec2(-0.3, 0.35), p - vec2(-0.3, 0.35)) * 20.0) * 0.8;
			col = lin(vec3(0.66, 0.93, 1.0)) * 1.15;
			glow = 0.5;
		} else {
			// a four-pointed glint
			float s = exp(-abs(p.x) * 16.0 - abs(p.y) * 3.6) + exp(-abs(p.y) * 16.0 - abs(p.x) * 3.6);
			a = min(s * 0.8 + exp(-r2 * 30.0), 1.0);
			col = mix(lin(vec3(0.5, 0.85, 1.0)), lin(vec3(0.75, 0.6, 1.0)), rnd) * 1.5;
			glow = 0.8;
		}
"""
