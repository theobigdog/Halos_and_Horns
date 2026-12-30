# The full-set aura of Heaven's Road Captain (set_auras.gd; Dec 22, made anew Dec 30 with his chain-hung wings): "Hot
# exhaust". Looks only: no light, no sound, no gameplay. The little flames themselves are a part of his wings (they burn at
# the tailpipes whoever wears them: road_captain_pipes.gd); this is what comes off them:
#   - 0 sparks thrown up out of both tailpipes, arcing over and coming down round his boots, where they lie as embers,
#     glow a moment and die;
#   - 1 a little thin smoke going up from the pipes, and 2 some more of it low along the ground among the embers;
#   - 3 a few sparks off the hot chain of his halo, and 4 embers coming loose from the rusty feather tips.
# Where the pipes, the halo and the wing tips are now comes from set_auras.gd (FOLLOW: they move with his chest, his head
# and every beat of his wings); a spark leaves from there and is soon on the way it would have gone from a standing body,
# so nothing already in the air is dragged about. Every sprite has a life, so on the run they are left behind along his
# path; what is thrown off him keeps some of his speed for a moment (rc_carry), so they stream back from him instead of
# hanging where he was, and they show sooner. Off the ground no ember lies anywhere: a spark thrown in the air is out before it is down.
# Gentle: each fades in over a third of a second or more and there are always many out of step; softer on the run.
# (How an aura file works, what its code can use and the rules it keeps: the header of rainbow_keeper.gd.)
extends RefCounted

const LABEL := "Hot exhaust"
const PARTS := [46, 6, 5, 7, 8]   # sparks, smoke, smoke on the ground, sparks off the halo, embers off the feathers (72)

const Pipes = preload("res://scripts/tall/road_captain_pipes.gd")
const Halo = preload("res://scripts/tall/road_captain_halo.gd")
# What the sprites come from, for `rc_from` below (set_auras.gd's _follow).
const FOLLOW := [
	["Pipes", ".", Vector3(-Pipes.MOUTH.x, Pipes.MOUTH.y, Pipes.MOUTH.z), Vector3(0.204, 1.565, 0.053), 0.0],
	["Pipes", ".", Pipes.MOUTH, Vector3(-0.204, 1.565, 0.053), 0.0],
	["ChromeHalo", "Ring", Vector3.ZERO, Vector3(0, 1.81, 0), 0.0],
	["ChromeHalo", "Ring", Vector3(Halo.R, 0, 0), Vector3(-0.117, 1.81, 0), 0.0],
	["Wings", "L/Arm/Forearm/Hand", Vector3(-0.78, -1.1, -0.2), Vector3(0.95, 1.0, 0.8), 0.8],
	["Wings", "L/Arm", Vector3(-0.345, -0.54, -0.01), Vector3(0.36, 1.0, 0.35), 0.8],
	["Wings", "R/Arm/Forearm/Hand", Vector3(0.78, -1.1, -0.2), Vector3(-0.95, 1.0, 0.8), 0.8],
	["Wings", "R/Arm", Vector3(0.345, -0.54, -0.01), Vector3(-0.36, 1.0, 0.35), 0.8],
]
const FOLLOW_AS := "rc_from"

const HELPERS := """
uniform vec3 rc_from[8];     // now: the right and the left pipe's mouth, the halo's middle and a place on it, then each wing's farthest feather tips and its nearest
varying flat vec3 rc_way;    // a spark's own way across its sprite (x right, y up), z how thin it is for its length
const vec3 RC_MOUTH = vec3(0.204, 1.565, 0.053);   // the right one's on a standing body
// fire by its heat: 0 a dull red .. 1 pale yellow
vec3 rc_fire(float k) {
	vec3 c = mix(vec3(0.16, 0.012, 0.003), vec3(0.95, 0.10, 0.008), smoothstep(0.0, 0.35, k));
	c = mix(c, vec3(1.9, 0.52, 0.05), smoothstep(0.3, 0.68, k));
	return mix(c, vec3(2.3, 1.45, 0.50), smoothstep(0.7, 1.05, k));
}
// what it keeps of the speed he had when it left him, `sec` later (rig meters)
vec3 rc_carry(float sec, float hold) {
	float s0 = max(sec - 0.06, 0.0);
	vec3 v = (aura_was(s0).xyz - aura_was(sec + 0.06).xyz) / (sec + 0.06 - s0);
	float w = aura_was(sec).w;
	return vec3(v.x * cos(w) - v.z * sin(w), v.y, v.x * sin(w) + v.z * cos(w)) * hold * (1.0 - exp(-sec / hold));
}
// a spark's way (rig space) as its sprite sees it. x, y as rc_way; z how much of its length shows (1 across the view)
vec3 rc_across(vec3 v, float turn, mat4 mv) {
	float cd = cos(turn); float sd = sin(turn);
	v = vec3(v.x * cd + v.z * sd, v.y, -v.x * sd + v.z * cd);
	vec3 u = (mv * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec2 u2 = length(u.xy) > 1e-4 ? normalize(u.xy) : vec2(0.0, 1.0);
	vec3 w = (mv * vec4(v, 0.0)).xyz;
	vec2 d = vec2(dot(w.xy, vec2(u2.y, -u2.x)), dot(w.xy, u2));
	float l = length(d);
	return vec3(l > 1e-5 ? d / l : vec2(0.0, 1.0), clamp(l / max(length(w), 1e-5), 0.0, 1.0));
}
"""

const VERTEX := """
		float heat = 0.0;
		vec3 way = vec3(0.0, 1.0, 0.0);
		float wide = 0.0;    // a spark: how wide it is (m), and how long for that
		float lng = 1.0;
		rc_way = vec3(0.0, 1.0, 1.0);
		if (part == 0) {
			// a spark: thrown up and out, over, down; then an ember where it fell
			int pipe = int(floor(s1 * 46.0)) & 1;
			float sd = pipe == 0 ? 1.0 : -1.0;
			vec3 m = vec3(RC_MOUTH.x * sd, RC_MOUTH.yz);
			const float G = 3.6;
			float vy = mix(0.75, 1.75, s2);
			float fly = (vy + sqrt(vy * vy + 2.0 * G * (m.y - 0.02))) / G;
			P = fly + mix(1.5, 2.4, s3);
			t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float sec = age * P;
			float run = smoothstep(1.5, 4.0, aura_speed(sec));
			float gr = aura_ground(sec);
			float an = (hf(cy, s3 + 0.3) - 0.5) * 3.5;
			float r = 0.34 + 0.42 * hf(cy, s3 + 0.6);
			vec2 land = vec2(m.x * 0.7 + sd * cos(an) * r, 0.04 + sin(an) * r * 1.05);
			float f = min(sec, fly);
			vec2 vh = (land - m.xz) / fly;
			// (thrown quickly, slowed by the air: it covers its way early and comes down steeper)
			float q = f / fly;
			float go = q * (1.45 - 0.45 * q);
			way = vec3(vh.x * (1.45 - 0.9 * q), vy - G * f, vh.y * (1.45 - 0.9 * q));
			pc = vec3(mix(m.x, land.x, go), max(m.y + vy * f - 0.5 * G * f * f, 0.016), mix(m.z, land.y, go));
			pc += (rc_from[pipe] - m) * (1.0 - smoothstep(0.0, 0.5, sec));
			vec3 keep = rc_carry(sec, 0.5);
			pc += vec3(keep.x, 0.0, keep.z);
			way += vec3(keep.x, 0.0, keep.z) * (exp(-sec / 0.5) / max(0.5 * (1.0 - exp(-sec / 0.5)), 0.01)) * 0.5;
			float lie = smoothstep(fly - 0.04, fly + 0.14, sec);
			lng = mix(1.4 + 1.25 * length(way), 0.75, lie);
			wide = mix(0.011, 0.019, hf(cy, s3 + 0.8)) * mix(1.0, 2.5, lie);
			way = mix(normalize(way), vec3(0.0, 1.0, 0.0), lie) + vec3(0.0, 1e-4, 0.0);
			heat = mix(0.90 - 0.34 * q, 0.62 * (1.0 - smoothstep(fly, P, sec)) + 0.06, lie);
			fade = smoothstep(0.02, mix(0.5, 0.26, run), sec) * (1.0 - smoothstep(fly + 0.45, P, sec)) * mix(1.0, 0.75, run);
			fade *= mix(1.0 - smoothstep(fly * 0.5, fly * 0.92, sec), 1.0, gr);
		} else if (part == 1) {
			// thin smoke going up from the pipes
			int pipe = int(floor(s1 * 6.0)) & 1;
			float sd = pipe == 0 ? 1.0 : -1.0;
			P = mix(4.2, 5.4, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float run = smoothstep(1.5, 4.0, aura_speed(age * P));
			pc = vec3(RC_MOUTH.x * sd, RC_MOUTH.yz) + (rc_from[pipe] - vec3(RC_MOUTH.x * sd, RC_MOUTH.yz)) * (1.0 - smoothstep(0.0, 0.25, age));
			pc += vec3(sd * (0.06 + 0.05 * age + 0.10 * age * age), 0.13 + 0.68 * age, -0.03) + vec3(0.04 * sin(age * 4.0 + rnd * 6.0), 0.0, 0.02);
			pc += rc_carry(age * P, 0.35);
			sz = 0.16 + 0.32 * age;
			fade = smoothstep(0.0, mix(0.25, 0.08, run), age) * (1.0 - smoothstep(0.35, 1.0, age)) * mix(1.0, 0.7, run);
		} else if (part == 2) {
			// and a little of it along the ground, where the embers die
			ground = 1.0;
			P = mix(4.6, 6.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s1 * 6.2832 + rnd * 1.4;
			float r = 0.40 + 0.22 * age;
			sz = 0.30 + 0.26 * age;
			asp = vec2(1.0, 0.7);
			pc = vec3(cos(an) * r, 0.06 + sz * 0.22 + 0.10 * age, sin(an) * r * 0.8);
			fade = smoothstep(0.0, 0.3, age) * (1.0 - smoothstep(0.4, 1.0, age)) * 0.8;
		} else if (part == 3) {
			// a spark or two off the hot chain
			P = mix(1.7, 2.6, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float run = smoothstep(1.5, 4.0, aura_speed(age * P));
			float an = 6.2832 * hf(cy, s3 + 0.3);
			vec3 o = vec3(cos(an), 0.0, sin(an));
			float vy = mix(0.10, 0.34, hf(cy, s3 + 0.5));
			way = o * 0.10 + vec3(0.0, vy - 0.30 * age, 0.0);
			pc = rc_carry(age * P, 0.4) + rc_from[2] + o * (distance(rc_from[3], rc_from[2]) + 0.02 + 0.16 * age) + vec3(0.0, (vy * age - 0.15 * age * age) * P * 0.55, 0.0);
			wide = mix(0.009, 0.014, rnd);
			lng = 2.1;
			heat = 0.86 - 0.4 * age;
			fade = smoothstep(0.0, mix(0.32, 0.14, run), age) * (1.0 - smoothstep(0.5, 1.0, age)) * mix(1.0, 0.75, run);
		} else {
			// embers coming loose from the rusty feather tips
			int wing = int(floor(s1 * 8.0)) & 1;
			P = mix(3.0, 4.2, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float run = smoothstep(1.5, 4.0, aura_speed(age * P));
			pc = mix(rc_from[4 + wing * 2], rc_from[5 + wing * 2], hf(cy, s3 + 0.3));
			pc += vec3(0.05 * sin(age * 6.0 + rnd * 9.0), 0.2 * (hf(cy, s3 + 0.5) - 0.3) - 0.75 * age, 0.1 * (hf(cy, s3 + 0.7) - 0.5));
			pc += rc_carry(age * P, 0.4);
			wide = mix(0.010, 0.017, rnd);
			lng = 1.35;
			heat = 0.85 - 0.5 * age;
			fade = smoothstep(0.0, mix(0.22, 0.09, run), age) * (1.0 - smoothstep(0.5, 1.0, age)) * 0.9 * mix(1.0, 0.75, run);
			fade *= smoothstep(0.02, 0.3, pc.y);
		}
		if (wide > 0.0) {
			// a sprite as long as the spark, which lies in it along its own way; never thinner than ~2 px: it dims instead
			float ago0 = age * P;
			vec3 ac = rc_across(way, aura_was(ago0).w - hist[0].w, MODELVIEW_MATRIX);
			lng = mix(min(1.0, lng), lng, ac.z);
			sz = wide * max(lng, 1.0);
			float thin = lng >= 1.0 ? 1.0 / lng : lng;
			vec3 at = (MODELVIEW_MATRIX * vec4(pc, 1.0)).xyz + (VIEW_MATRIX * vec4(aura_was(ago0).xyz - hist[0].xyz, 0.0)).xyz;
			float ppx = 2.0 * max(-at.z, 0.05) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
			float inpx = max(sz * length(MODEL_MATRIX[1].xyz) / ppx, 2.0);
			float th2 = clamp(max(thin, 2.2 / inpx), 0.0, 1.0);
			fade *= thin / th2;
			// (z below 0: it lies across its way, an ember flattened on the ground)
			rc_way = vec3(ac.xy, lng >= 1.0 ? th2 : -th2);
		}
		ex = heat;
"""

const FRAGMENT := """
		if (part == 1 || part == 2) {
			// smoke turning over slowly; from the pipe it starts a dull red
			float b = vnoise(vec3(p * 1.7 + rnd * 20.0, tm * 0.22 + rnd * 3.0)) * 0.6 + vnoise(vec3(p * 3.9 + 7.0 + rnd * 11.0, tm * 0.3)) * 0.4;
			float e = length(p) * 1.15 + (b - 0.5) * 1.15;
			a = (1.0 - smoothstep(0.05, 0.95, e)) * (part == 1 ? 0.40 : 0.26);
			col = mix(vec3(0.030, 0.030, 0.033), vec3(0.115, 0.110, 0.112), clamp(b * 0.9 + p.y * 0.2, 0.0, 1.0));
			if (part == 1) { col += vec3(0.16, 0.050, 0.010) * (1.0 - smoothstep(0.0, 0.26, age)); }
			glow = 0.0;
		} else {
			// a spark, a bright thread in a soft glow, lying along its way
			vec2 q = vec2(dot(p, vec2(rc_way.y, -rc_way.x)), dot(p, rc_way.xy));
			q = rc_way.z < 0.0 ? vec2(q.x, q.y / -rc_way.z) : vec2(q.x / rc_way.z, q.y);
			a = exp(-dot(q, q) * 5.0) * 0.32 + exp(-(q.x * q.x * 26.0 + q.y * q.y * 7.0));
			col = rc_fire(md.z);
			glow = 0.92;
		}
		// (gone before it reaches the camera, sooner on the run: a bright thing sweeping past close by flickers)
		float run_by = smoothstep(2.0, 5.0, cur_speed);
		a *= smoothstep(mix(0.6, 1.4, run_by), mix(1.8, 3.6, run_by), -VERTEX.z);
"""
