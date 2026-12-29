# The full-set aura of the Prismatic Seraph (set_auras.gd; Ted, Dec 16: every complete set gets one). Looks only: no
# light, no sound, no gameplay. Built from her own look (prismatic_seraph.gd: pearlescent white plate with gold edges,
# a thin-film rainbow, diamond-cut gems whose fire flashes every colour; her crown three crossed rainbow orbits round a
# four-pointed star; her blessing prismatic, a tumbling crystal shedding rainbow sparkles and crystal chips). She shares
# the Prismatic pair's rainbow (`spectrum`) with her twin the Prismatic Fiend (set_auras.gd LOOK 3: saturated glints on
# three tilted rings at his middle, rainbow tongues of flame rising); hers is the heavenly side of it: pale, pearly,
# everything coming DOWN as light does, and the rainbows made by her crystals rather than burning:
#   - 0 (Ted, Dec 17: "Not loving the little prisms around her, it's just not obvious enough what they're supposed to
#     be. Could they be slightly more colored, and cast little rainbows on the ground as the sun hits them? Or the
#     halo/projectile - mini-versions of that?") both: the prisms are now her crown and blessing in miniature, a crystal
#     of white light (a four-pointed star) in three crossed rainbow orbits tumbling slowly round it, the colours
#     running round each ring, floating slowly round her at her hands and hips; and each casts a little rainbow on the
#     ground under it, a bow arching over the spot where its light falls, red outside to violet inside, that brightens
#     and dims over ~9 seconds as the sun catches it (with its crown's star). Crown k is instance 2k and its rainbow
#     2k + 1 (part 0 is the first part in the MultiMesh), so each rainbow knows where its crown is;
#   - 1 pearly stars falling softly round her like blessed snow: white with a pastel tint of the rainbow drifting through
#     them, eight thin rays (a slow, shallow twinkle under 0.6 Hz);
#   - 2 a halo of light on the ground round her feet (her crown's orbits, laid down): streaks gliding round one ring at
#     their own paces, pearl-white heads and pastel tails, the rainbow laid round the ring drifting slowly (50 s).
# As she runs the falling stars are left behind where they were born (set_auras.gd); the crowns, their rainbows and
# the halo are shed along her path (trail = 0; v0.15.1), the rainbows and the halo only where she stood on the
# ground. Standing, nothing changes. Sizes, counts and speeds are first guesses, by eye.
#
# How an aura file works. set_auras.gd builds one shader per aura from its SHADER, with this file's code pasted into
# its LOOK 100 branch (vertex and fragment) and HELPERS before vertex(). One MultiMesh of camera-facing quads per body;
# each quad's part is its place in PARTS (PARTS = how many sprites of each part; Low graphics keeps about 55%).
#   VERTEX: in scope c (INSTANCE_CUSTOM), part (int), s1 its phase 0..1 spread evenly through its part, s2 and s3 its
#     own random numbers, tm (TIME). Set: pc (its middle, rig metres: feet at 0, about 1.84 m tall, facing -z), sz (its
#     size in m), asp (width and height, times sz), age (0..1 through this life), rnd (a random number for this life),
#     ex (anything else, reaches the fragment as md.z), fade (how much shows, 0..1). P, t, cy are declared for the
#     usual life loop: P = seconds a life; t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3).
#   Left behind (Dec 17): a sprite with a life is drawn where the body was when it was born (set_auras.gd header).
#     VERTEX may set ago (seconds since born) or trail = 0.0 (no life of its own, an orbit: standing it stays round the
#     body as built, moving it is shed along the path in lives of `shed` s) or trail = -1.0 (placed by hand: nothing
#     moves it); ground = 1.0 (lies on or comes out of the ground: only where the body stood on the ground then);
#     patch = R (a patch of radius R lying flat on the ground at pc). aura_ground(ago) 1 on the ground then, 0 in the
#     air; aura_speed(ago) and cur_speed are how fast the body went then / goes now (m/s).
#   FRAGMENT: in scope p (-1..1 across the sprite, y up), age, rnd, md (md.z = ex), tm, r2 = dot(p, p). Set a (its
#     coverage), col (its colour, linear; hexes through lin()), glow (the share that adds light, 0..1). The shader
#     fades every sprite to nothing by the square's edge, into what it touches and past ~35 m, and never lets it
#     shrink under ~2 px.
#   Shared helpers: ih, hf(cy, s), h3(vec3), vnoise(vec3), lin(vec3), spectrum(t), prism_ramp, dragon_ramp,
#     magma_ramp, frost_ramp, cells(vec2), tongue(p, rnd, tt, age, fork). Name any function of your own with a
#     prefix of this aura's (no clashes). No sin hash for noise; no flashes (anything that brightens does it over a
#     good part of a second, under 1 Hz).
extends RefCounted

const LABEL := "Pearl crowns"
# little crowns and their rainbows (five of each, in pairs), falling pearl stars, the halo at her feet (48)
const PARTS := [10, 22, 16]

const HELPERS := """
// her rainbow, pale and pearly (linear): the pair's spectrum washed toward pearl white
vec3 ps_pastel(float t, float wash) {
	return lin(mix(spectrum(t), vec3(1.0, 0.98, 1.0), wash));
}
// one of a little crown's three orbits (her crown's: prismatic_seraph_head.gd, projectile.gd _make_prismatic): a
// ring of radius R tilted tau from flat and turned ph about the up axis, as seen face on (z toward you). For q in the
// sprite: x how far from the ring, y where along it (0..1), z how far toward you the nearest point is (-1..1)
vec3 ps_orbit(vec2 q, float R, float tau, float ph) {
	vec3 X = vec3(cos(ph), 0.0, -sin(ph));
	vec3 Y = vec3(cos(tau) * sin(ph), -sin(tau), cos(tau) * cos(ph));
	float best = 9.0;
	float bt = 0.0;
	float bz = 0.0;
	vec3 prev = X * R;
	for (int s = 1; s <= 20; s++) {
		float th = float(s) / 20.0 * 6.2832;
		vec3 cur = (X * cos(th) + Y * sin(th)) * R;
		vec2 ab = cur.xy - prev.xy;
		float h = clamp(dot(q - prev.xy, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
		float d = length(q - prev.xy - ab * h);
		if (d < best) {
			best = d;
			bt = (float(s) - 1.0 + h) / 20.0;
			bz = mix(prev.z, cur.z, h) / R;
		}
		prev = cur;
	}
	return vec3(best, bt, bz);
}
"""

const VERTEX := """
		if (part == 0) {
			// little crowns floating slowly round her at her hands and hips, bobbing, their orbits tumbling; and under
			// each a little rainbow standing on the ground. Instance 2k is crown k, 2k + 1 its rainbow; both work out
			// crown k's place from k alone (golden angle round her, so any count is evenly spread). Moving, they are shed.
			float k = floor(float(INSTANCE_ID) * 0.5);
			float an = k * 2.39996 + tm * 0.16;
			float r = 0.66 + 0.06 * sin(tm * 0.4 + k * 2.3);
			float y = 0.8 + 0.38 * hf(k, 0.29) + 0.06 * sin(tm * 0.6 + k * 1.7);
			trail = 0.0;
			rnd = hf(k, 0.61);
			age = 0.5 + 0.5 * sin(tm * 0.7 + k * 2.6);   // the sun catching it: its rainbow coming and going (9 s)
			if (float(INSTANCE_ID) - 2.0 * k < 0.5) {
				sz = 0.3;
				pc = vec3(cos(an) * r, y, sin(an) * r);
				ex = mod(tm * 0.5 + rnd * 6.2832, 6.2832);   // its orbits' turn (one turn in 12.6 s)
			} else {
				// (its foot on the ground under its crown, a little further out, as if the light came in from above)
				sz = 0.36;
				asp = vec2(1.0, 0.55);
				pc = vec3(cos(an) * (r + 0.06), sz * asp.y * 0.5 - 0.02, sin(an) * (r + 0.06));
				ex = -1.0;
				ground = 1.0;
			}
			fade = 1.0;
		} else if (part == 1) {
			// pearly stars falling softly round her, swaying
			P = mix(3.8, 5.2, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0 - age * 0.9;
			float r = 0.56 + 0.3 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r + sin(age * 5.0 + rnd * 9.0) * 0.05, 1.4 - age * 1.3 + 0.12 * hf(cy, s3 + 0.5), sin(an) * r);
			sz = 0.06 + 0.03 * hf(cy, s3 + 0.7);
			ex = fract(rnd + age * 0.5 + tm * 0.03);   // its tint, drifting through the rainbow as it falls
			fade = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.65, 1.0, age)) * (0.82 + 0.18 * sin(tm * 3.4 + rnd * 25.0));
		} else {
			// the halo on the ground round her feet: streaks of light gliding round one ring, each at its own pace, drawn
			// along the way the ring runs across the screen there
			float an = s1 * 6.2832 + tm * (0.22 + 0.16 * s2);
			float rr = 0.62;
			pc = vec3(cos(an) * rr, 0.07, sin(an) * rr);
			sz = 0.32;
			vec3 ps_tg = (MODELVIEW_MATRIX * vec4(-sin(an), 0.0, cos(an), 0.0)).xyz;
			vec3 ps_up = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
			vec2 ps_u = length(ps_up.xy) > 1e-4 ? normalize(ps_up.xy) : vec2(0.0, 1.0);
			vec2 ps_r = vec2(ps_u.y, -ps_u.x);
			ex = atan(dot(ps_tg.xy, ps_u), dot(ps_tg.xy, ps_r));   // which way the ring runs across its sprite
			// how long it looks: its own length, shorter where the ring runs away from you
			age = length(ps_tg.xy) / max(length(ps_tg), 1e-4) * (0.55 + 0.4 * s3);
			rnd = fract(an / 6.2832 + tm * 0.02);   // its hue: the rainbow laid round the ring, drifting (50 s)
			fade = 0.75;
			trail = 0.0;   // (round her feet standing, shed moving: its age above is its length, not a life)
			ground = 1.0;
		}
"""

const FRAGMENT := """
		if (part == 0 && md.z < -0.5) {
			// a little rainbow standing on the ground: a bow of saturated colour, red outside to violet inside, its feet
			// melting into the ground, clear in the middle; it brightens and dims as the sun catches its crown
			vec2 q = vec2(p.x, (p.y + 0.96) * 0.55);   // (as wide as tall: the sprite is about half as tall as wide)
			float b = (length(q) - 0.52) / 0.36;       // 0 its inside edge .. 1 its outside edge
			float band = smoothstep(0.0, 0.14, b) * (1.0 - smoothstep(0.86, 1.0, b));
			a = band * (0.24 + 0.4 * age) * smoothstep(-0.96, -0.72, p.y);
			col = lin(spectrum(clamp(1.0 - b, 0.0, 1.0))) * 1.7 + vec3(0.04);
			glow = 0.9;
		} else if (part == 0) {
			// a little crown: a crystal of white light, a four-pointed star, in three crossed rainbow orbits tumbling
			// slowly round it, the rainbow running round each ring; the back half of each ring dimmer, behind the star
			a = exp(-r2 * 44.0) + exp(-r2 * 14.0) * 0.12;
			a += (exp(-abs(p.x) * 20.0 - abs(p.y) * 3.4) + exp(-abs(p.y) * 20.0 - abs(p.x) * 3.4)) * 0.55;
			a = min(a, 1.0) * (0.85 + 0.15 * age);
			vec3 cc = vec3(1.25, 1.22, 1.3) * a;
			float ra = 0.0;
			for (int i = 0; i < 3; i++) {
				vec3 o = ps_orbit(p, 0.66, 1.15, md.z + float(i) * 2.0944);
				float front = smoothstep(-0.25, 0.25, o.z);
				float ri = (exp(-pow(abs(o.x / 0.055), 2.0)) * 0.95 + exp(-o.x * 13.0) * 0.12) * (0.45 + 0.55 * front);
				ri *= 1.0 - (1.0 - front) * smoothstep(0.12, 0.0, r2);
				cc += lin(spectrum(fract(o.y + float(i) * 0.33 + tm * 0.05))) * 1.9 * ri;
				ra += ri;
			}
			a = min(a + ra, 1.0);
			col = cc / max(a, 0.001);
			glow = 0.88;
		} else if (part == 1) {
			// a pearly star: a soft white heart, four long thin rays and four short ones, a pastel tint
			a = exp(-r2 * 28.0) + exp(-r2 * 7.0) * 0.25;
			a += (exp(-abs(p.x) * 22.0 - abs(p.y) * 2.6) + exp(-abs(p.y) * 22.0 - abs(p.x) * 2.6)) * 0.5;
			vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.7071;
			a += (exp(-abs(q.x) * 26.0 - abs(q.y) * 5.5) + exp(-abs(q.y) * 26.0 - abs(q.x) * 5.5)) * 0.35;
			a = min(a, 1.0);
			col = ps_pastel(md.z, 0.55) * 1.6 + vec3(0.3) * exp(-r2 * 30.0);
			glow = 0.85;
		} else {
			// a streak of the halo: a fine line along the ring in a soft glow, a pearl-white head going first and a
			// pastel tail fading behind it
			float ca = cos(md.z);
			float sa = sin(md.z);
			vec2 q = vec2(p.x * ca + p.y * sa, -p.x * sa + p.y * ca);
			float L = 0.9 * max(age, 0.06);
			float d = length(vec2(max(abs(q.x) - L, 0.0), q.y));
			float along = clamp((q.x + L) / (2.0 * L), 0.0, 1.0);   // 0 its tail .. 1 its head
			a = (exp(-d * d * 300.0) * 0.9 + exp(-d * 10.0) * 0.22) * (0.15 + 0.85 * along * along);
			a = min(a, 1.0);
			col = mix(ps_pastel(rnd, 0.5) * 1.5, vec3(1.9, 1.85, 1.95), smoothstep(0.75, 1.0, along) * 0.6);
			glow = 0.92;
		}
"""
