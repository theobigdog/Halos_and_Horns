# The full-set aura of the Bog Brute (set_auras.gd; Ted, Dec 16: every complete set gets one; "remember to factor
# flame into the demon's auras"). Looks only: no light, no sound, no gameplay. Built from his own look
# (scripts/tall/bog_brute*.gd: a round, wet, glossy hulk of swamp mud and moss, green-glowing gas vents, a frog on his
# right shoulder, lily-pad wings) and his own flame, Swamp Gas (effects.gd FLY_FIRE_SHADER LOOK 6: murky clouds rolling
# over themselves with a sickly glow deep in them, `swamp_ramp`):
#   0  swamp gas welling up out of the ground round his feet, rolling and swelling (LOOK 6's cloud and ramp);
#   1  bubbles of marsh gas swelling up out of the mud at his feet, an oily green sheen on them, lifting off and giving;
#   2  fireflies wandering lazily round him, their yellow-green lights swelling and dimming slowly;
#   3  muck dripping off his big paws, falling and spreading into a little splat;
#   4  a few midges dancing over his right shoulder (his frog's supper).
# Kept apart from the Earth Elemental (stag-skull wood and granite: dust, stone): nothing here is dry; it is all wet,
# glossy and alive.
# How an aura file works: see set_auras.gd's header and the shader's LOOK 100 branch (VERTEX / FRAGMENT pasted there).
extends RefCounted

const LABEL := "Marsh glow"
const PARTS := [11, 10, 10, 8, 6]   # (45: gas, bubbles, fireflies, drips, midges; first guesses, by eye; thinned Dec 17)

const HELPERS := """
// the Swamp Gas flame's colours (effects.gd swamp_ramp): murk .. moss .. sickly glow
vec3 bb_swamp_ramp(float k) {
	vec3 c = mix(vec3(0.03, 0.05, 0.015), vec3(0.12, 0.3, 0.04), smoothstep(0.0, 0.4, k));
	c = mix(c, vec3(0.45, 1.0, 0.1), smoothstep(0.4, 0.75, k));
	return mix(c, vec3(1.3, 1.9, 0.45), smoothstep(0.8, 1.15, k));
}
vec2 bb_rot(vec2 q, float an) { return vec2(q.x * cos(an) - q.y * sin(an), q.x * sin(an) + q.y * cos(an)); }
"""

const VERTEX := """
		if (part == 0) {
			// swamp gas welling up out of the ground round his feet, rolling over itself and swelling as it rises
			P = mix(3.6, 5.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s1 * 6.2832 + (rnd - 0.5) * 1.2 + age * 0.4;
			float r = 0.3 + 0.18 * hf(cy, s3 + 0.3) + 0.15 * age;
			pc = vec3(cos(an) * r, 0.1 + age * 0.55, sin(an) * r);
			sz = 0.26 + 0.28 * age;
			asp = vec2(1.0, 0.8);
			fade = smoothstep(0.0, 0.3, age) * (1.0 - smoothstep(0.45, 1.0, age)) * 0.8;
		} else if (part == 1) {
			// a bubble of marsh gas swelling up out of the mud at his feet, then lifting off a little and giving
			ground = 1.0;   // (out of / on the ground: none in the air)
			P = mix(2.2, 3.4, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0;
			float r = 0.26 + 0.3 * hf(cy, s3 + 0.3);
			sz = (0.045 + 0.04 * hf(cy, s3 + 0.6)) * (0.35 + 0.65 * smoothstep(0.0, 0.45, age));
			float lift = smoothstep(0.45, 1.0, age) * (0.12 + 0.3 * hf(cy, s3 + 0.5));
			pc = vec3(cos(an) * r, sz * 0.45 + lift, sin(an) * r);
			ex = age;
			fade = smoothstep(0.0, 0.15, age);
		} else if (part == 2) {
			// fireflies wandering lazily round him, knee to chest high, their lights swelling and dimming (0.25-0.4 Hz)
			P = mix(6.0, 9.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float dir = hf(cy, s3 + 0.2) < 0.5 ? -1.0 : 1.0;
			float an = s3 * 6.2832 + rnd * 2.0 + dir * age * (0.9 + 0.6 * rnd) + 0.25 * sin(age * 6.0 + rnd * 9.0);
			float r = 0.55 + 0.25 * hf(cy, s3 + 0.3) + 0.06 * sin(age * 5.0 + rnd * 4.0);
			float y = 0.3 + 0.9 * hf(cy, s3 + 0.5) + 0.15 * sin(age * 4.0 + rnd * 7.0);
			pc = vec3(cos(an) * r, min(y, 1.3), sin(an) * r);
			sz = 0.055 + 0.015 * hf(cy, s3 + 0.7);
			float bl = 0.5 + 0.5 * sin(tm * (1.6 + 0.8 * s2) + s1 * 40.0);
			fade = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.75, 1.0, age)) * (0.4 + 0.6 * bl);
		} else if (part == 3) {
			// a bead of muck swelling on a fingertip of one of his paws, then dropping and spreading into a splat
			ground = 1.0;   // (out of / on the ground: none in the air)
			P = mix(2.4, 3.4, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float side = s3 < 0.5 ? -1.0 : 1.0;
			vec3 at = vec3(side * (0.3 + 0.07 * (rnd - 0.5)), 0.68 + 0.05 * hf(cy, s3 + 0.4), -0.12 + 0.1 * (hf(cy, s3 + 0.7) - 0.5));
			float tf = max(age - 0.4, 0.0) * P;
			float tg = sqrt((at.y - 0.015) / 3.2);
			float y = max(at.y - 3.2 * tf * tf, 0.015);
			float landed = tf - tg;
			pc = vec3(at.x, y, at.z);
			sz = 0.06 * (0.55 + 0.45 * smoothstep(0.0, 0.4, age));
			if (landed > 0.0) {
				asp = vec2(1.0 + 1.2 * smoothstep(0.0, 0.12, landed), 0.35);   // a little splat, spreading
				fade = 1.0 - smoothstep(0.1, 0.6, landed);
			} else {
				asp = vec2(1.0, 1.0 + min(4.0 * tf, 1.2));   // drawn out as it falls
				fade = smoothstep(0.0, 0.2, age);
			}
		} else {
			// midges dancing in a little cloud over his right shoulder (his frog's supper)
			trail = 0.0;    // (no life of its own: standing as built, moving shed along the path)
			vec3 at = vec3(0.46, 1.75, 0.0);
			pc = at + vec3(sin(tm * (2.1 + s2) + s1 * 20.0) * 0.07 + sin(tm * 3.7 * (0.8 + s3) + s2 * 9.0) * 0.03,
					sin(tm * (1.7 + s3) + s2 * 17.0) * 0.05 + sin(tm * 4.3 + s1 * 31.0) * 0.015,
					cos(tm * (2.4 + s1) + s3 * 13.0) * 0.07);
			sz = 0.024;
			rnd = s2;
			fade = 1.0;
		}
"""

const FRAGMENT := """
		if (part == 0) {
			// a cloud of swamp gas rolling over itself, a sickly glow deep in it (FLY_FIRE_SHADER LOOK 6's puff)
			float tt = tm * (1.1 + 0.6 * rnd);
			vec2 q = bb_rot(p, rnd * 6.2832 + tt * 0.35 * (rnd - 0.5));
			float b1 = vnoise(vec3(q * 1.8 + rnd * 20.0, tt * 0.45 + rnd * 3.0)) * 0.62 + vnoise(vec3(q * 4.0 + 7.0, tt * 0.7 + rnd * 5.0)) * 0.38;
			float e = length(p) * 1.4 + (b1 - 0.5) * 0.9;
			a = (1.0 - smoothstep(0.2, 0.95, e)) * 0.8;
			float h = (0.78 - age * 0.7) * (1.0 - smoothstep(0.0, 0.95, e)) + (b1 - 0.5) * 0.2 + 0.08;
			col = bb_swamp_ramp(h);
			glow = 0.15 + 0.6 * smoothstep(0.45, 1.0, h);
		} else if (part == 1) {
			// a bubble: a thin oily skin, murky green inside, a sheen sliding round it, a bright highlight; it wobbles, and at
			// the end its skin thins and gives (it fades as it stretches: no flash)
			float pop = smoothstep(0.84, 1.0, md.z);
			float wb = sin(tm * 5.0 + rnd * 30.0) * 0.05;
			vec2 q = vec2(p.x * (1.0 + wb), p.y * (1.0 - wb));
			float rr = length(q) / (0.62 + 0.18 * pop);
			float rim = exp(-pow(abs((rr - 1.0) * 7.0), 2.0));
			float hl = exp(-dot(q - vec2(-0.22, 0.25), q - vec2(-0.22, 0.25)) * 45.0);
			float fill = (1.0 - smoothstep(0.9, 1.0, rr)) * 0.3;
			float sheen = 0.5 + 0.5 * sin(atan(q.y, q.x) * 2.0 + tm * 0.8 + rnd * 9.0);
			a = (rim * 0.85 + fill + hl * 0.9) * (1.0 - pop);
			col = mix(lin(vec3(0.16, 0.2, 0.08)), mix(bb_swamp_ramp(0.62), lin(vec3(0.66, 0.52, 0.2)), sheen * 0.45), rim) + vec3(1.0, 1.1, 0.8) * hl;
			glow = 0.2 + 0.35 * rim * sheen + 0.4 * hl;
		} else if (part == 2) {
			// a firefly: a hot yellow-green point in a soft halo
			float hot = exp(-r2 * 40.0);
			a = exp(-r2 * 6.0) * 0.38 + hot;
			col = mix(lin(vec3(0.61, 0.75, 0.22)) * 1.3, lin(vec3(0.92, 1.0, 0.55)) * 2.4, hot);
			glow = 0.92;
		} else if (part == 3) {
			// a drop of wet muck: glossy dark brown, a pale highlight up one side
			float r3 = p.x * p.x + p.y * p.y * (p.y > 0.0 ? 0.35 : 1.0);
			float rr = sqrt(r3);
			a = 1.0 - smoothstep(0.5, 0.62, rr);
			float hl = exp(-dot(p - vec2(-0.2, 0.18), p - vec2(-0.2, 0.18)) * 30.0);
			col = mix(lin(vec3(0.32, 0.25, 0.16)), lin(vec3(0.5, 0.4, 0.27)), (1.0 - smoothstep(0.0, 0.6, rr)) * 0.5) + vec3(0.6, 0.55, 0.45) * hl * 0.7;
			glow = 0.05 + 0.3 * hl;
		} else {
			// a midge: a dark speck with a faint blur of wings
			float wing = exp(-pow(abs(p.y - 0.15) * 4.0, 2.0) - abs(p.x) * 2.5) * 0.25;
			a = exp(-r2 * 10.0) * 0.95 + wing;
			col = mix(lin(vec3(0.08, 0.07, 0.05)), lin(vec3(0.5, 0.5, 0.45)), wing / max(a, 0.01));
			glow = 0.0;
		}
"""
