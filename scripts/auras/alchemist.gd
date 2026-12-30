# The full-set aura of the Alchemist (set_auras.gd; Ted, Dec 16: every complete set gets one): "Transmutation".
# Built from his crown (potion_halo: a ring of bubbling, steaming bottles), his bandolier of little corked vials, his
# blessing (projectile.gd's potion: his six potion colours, alchemist.gd POTION) and his gold (#d4a83c on Ted's navy
# #002766):
#   0 (Dec 17, Ted: "The bubbles aren't quite right and I want the Rainbow Keeper to have them ... Instead, can he
#     occasionally have occasional little vials that drop and leave little colored splats?") now and then a little
#     corked vial of one of his six potions slips from his bandolier at hip height, tumbles to the ground and breaks:
#     a small splat of its potion spreads where it fell (lying flat: drawn squashed as the ground is seen), a few
#     drops round it and glints of broken glass, glowing softly, and fades over a few seconds (about three vials in
#     five seconds). The vial shows at his hip a moment, then falls where he was when it slipped and splats there, so if
#     he runs on both are left behind; none slips while he is in the air (v0.15.1). (His
#     bubbles went to the Rainbow Keeper's aura, rainbow_keeper.gd.)
#   1 coloured vapour curling up off him like the steam off his bottles, each puff slowly turning from one potion's
#     colour into the next as it rises (the transmutation);
#   2 a ring of gold alchemical glyphs (fire, water, air, earth, sun/gold, moon/silver, salt: the old elemental signs)
#     standing round his feet, turning slowly, each fading out and back in as another sign now and then (Ted kept
#     these: "not the weird shapes in the background");
#   3 gold sparks: little four-pointed glints spiralling up off the glyph ring and fading.
# 32 sprites (was 48). Sizes, counts and speeds are first guesses, by eye. Looks only: no light, no sound, no gameplay.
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

const LABEL := "Transmutation"
const PARTS := [4, 8, 8, 12]   # vials and their splats, vapour, glyphs, sparks (32)

const HELPERS := """
// his six potions, as seen (alchemist.gd POTION, projectile.gd POTIONS)
const vec3 AL_POTION[6] = vec3[6](vec3(0.22, 1.0, 0.45), vec3(1.0, 0.3, 0.82), vec3(1.0, 0.55, 0.16), vec3(0.2, 0.86, 1.0),
		vec3(0.66, 0.42, 1.0), vec3(1.0, 0.88, 0.25));
vec3 al_potion(float i) { return lin(AL_POTION[int(mod(floor(i + 0.5), 6.0))]); }
float al_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a; vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}
// the outline of a triangle, point up (up = 1) or down (-1)
float al_tri(vec2 p, float up) {
	vec2 a = vec2(0.0, 0.62 * up); vec2 b = vec2(-0.58, -0.38 * up); vec2 c = vec2(0.58, -0.38 * up);
	return min(min(al_seg(p, a, b), al_seg(p, b, c)), al_seg(p, c, a));
}
// how far from the ink of glyph g: 0 fire, 1 water, 2 air, 3 earth, 4 sun (gold), 5 moon (silver), 6 salt
float al_glyph(vec2 p, int g) {
	float rr = length(p);
	if (g == 0) { return al_tri(p, 1.0); }
	if (g == 1) { return al_tri(p, -1.0); }
	if (g == 2) { return min(al_tri(p, 1.0), al_seg(p, vec2(-0.5, -0.02), vec2(0.5, -0.02))); }
	if (g == 3) { return min(al_tri(p, -1.0), al_seg(p, vec2(-0.5, 0.02), vec2(0.5, 0.02))); }
	if (g == 4) { return min(abs(rr - 0.55), max(rr - 0.09, 0.0)); }
	if (g == 5) { return abs(max(rr - 0.58, -(length(p - vec2(0.26, 0.1)) - 0.5))); }
	return min(abs(rr - 0.55), al_seg(p, vec2(-0.55, 0.0), vec2(0.55, 0.0)));
}
"""

const VERTEX := """
		if (part == 0) {
			// a little vial of one of his potions slipping from his bandolier at hip height, tumbling to the ground and
			// breaking into a splat that spreads, glows softly and fades. Once it slips it falls, and splats, where he was
			// then (ago: seconds since it slipped), so it is left behind if he runs on; only off a body on the ground.
			ground = 1.0;   // (out of / on the ground: none in the air)
			P = mix(5.4, 7.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float side = hf(cy, s3 + 0.1) < 0.5 ? -1.0 : 1.0;
			vec3 at = vec3(side * (0.24 + 0.1 * hf(cy, s3 + 0.2)), 0.84 + 0.18 * hf(cy, s3 + 0.3), -0.1 - 0.06 * hf(cy, s3 + 0.4));
			float pot = floor(hf(cy, s3 + 0.9) * 5.999);   // which of his potions
			float tt = age * P;
			float tf = max(tt - 0.3, 0.0);             // (it shows at his hip a moment, then slips)
			float tg = sqrt((at.y - 0.04) / 4.9);      // how long it falls
			float landed = tf - tg;
			vec3 drift = vec3(side * 0.3, 0.0, -0.12);    // (out from him as it goes, so it lands clear of his boots)
			if (landed < 0.0) {
				pc = at + drift * tf - vec3(0.0, 4.9 * tf * tf, 0.0);
				sz = 0.14;
				float spin = (rnd < 0.5 ? -1.0 : 1.0) * (0.9 + 0.4 * hf(cy, s3 + 0.5));   // (turns a second, tumbling)
				ex = pot + 0.05 + 0.9 * fract(rnd + tf * spin);   // its potion; its turn
				fade = smoothstep(0.0, 0.3, tt);
				ago = tf;
			} else {
				// (lying flat on the ground: squashed as the ground is seen from the camera, as glass_saint.gd's pools)
				vec3 g0 = at + drift * tg;
				g0.y = 0.0;
				vec3 al_vv = normalize((MODELVIEW_MATRIX * vec4(g0, 1.0)).xyz);
				vec3 al_vu = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
				float el = clamp(abs(dot(al_vv, al_vu)), 0.2, 1.0);
				sz = 0.3 + 0.12 * hf(cy, s3 + 0.6);
				asp = vec2(1.0, el);
				pc = g0 + vec3(0.0, sz * el * 0.5 + 0.02, 0.0);
				age = clamp(landed / 2.5, 0.0, 1.0);   // (the splat's own clock for the fragment: 1 at 2.5 s down)
				ex = 10.0 + pot + 0.05 + 0.9 * smoothstep(0.0, 0.18, landed);   // a splat; its potion; how far it has spread
				fade = 1.0 - smoothstep(1.4, P - 1.0 - tg, landed);
				ago = tf;
			}
		} else if (part == 1) {
			// a puff of coloured vapour curling up off him, turning from one potion's colour to the next as it rises
			P = mix(4.0, 5.6, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s1 * 6.2832 + rnd * 1.5 + age * 0.5;
			float r = 0.38 + 0.15 * hf(cy, s3 + 0.3) + 0.12 * age;
			pc = vec3(cos(an) * r, 0.2 + 0.35 * hf(cy, s3 + 0.5) + age * 0.8, sin(an) * r);
			sz = 0.14 + 0.2 * age;
			ex = floor(hf(cy, s3 + 0.9) * 5.999) + 0.02 + age * 0.96;   // its potion, and how far it has turned
			fade = smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(0.55, 1.0, age));
		} else if (part == 2) {
			// a gold glyph in the ring round his feet, the ring turning slowly; now and then it fades into another sign
			ground = 1.0;   // (out of / on the ground: none in the air)
			P = mix(5.0, 7.5, s2); t = tm / P + s3; cy = floor(t); age = fract(t);
			rnd = s2;
			float an = s1 * 6.2832 + tm * 0.25;
			pc = vec3(cos(an) * 0.62, 0.15 + 0.025 * sin(tm * 0.7 + s1 * 12.0), sin(an) * 0.62);
			sz = 0.11;
			ex = floor(hf(cy, s3 + 0.4) * 6.999);   // which sign
			fade = smoothstep(0.0, 0.14, age) * (1.0 - smoothstep(0.86, 1.0, age)) * 0.95;
		} else {
			// a spark of gold spiralling up off the glyph ring and fading
			P = mix(3.0, 4.4, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0 + tm * 0.25 + age * 1.6;
			float r = 0.62 - 0.3 * age;
			pc = vec3(cos(an) * r, 0.16 + age * 1.3 * (0.8 + 0.3 * hf(cy, s3 + 0.5)), sin(an) * r);
			sz = 0.045 + 0.02 * hf(cy, s3 + 0.7);
			fade = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.55, 1.0, age)) * (0.8 + 0.2 * sin(tm * 3.0 + s2 * 40.0));
		}
"""

const FRAGMENT := """
		if (part == 0 && md.z < 9.5) {
			// a little corked vial, tumbling: a rounded glass body full of its glowing potion, a slim neck, a cork, a
			// glint down the glass
			float an = (fract(md.z) - 0.05) / 0.9 * 6.2832;
			vec2 q = vec2(p.x * cos(an) + p.y * sin(an), -p.x * sin(an) + p.y * cos(an)) * 1.15;
			float db = al_seg(q, vec2(0.0, -0.4), vec2(0.0, 0.06)) - 0.25;
			float dn = al_seg(q, vec2(0.0, 0.06), vec2(0.0, 0.4)) - 0.1;
			float dg = min(db, dn);
			vec2 cq = abs(q - vec2(0.0, 0.52)) - vec2(0.08, 0.08);
			float dc = length(max(cq, 0.0)) + min(max(cq.x, cq.y), 0.0) - 0.035;
			float glass = 1.0 - smoothstep(-0.02, 0.02, dg);
			float liq = 1.0 - smoothstep(-0.075, -0.045, db);
			float rim = exp(-pow(abs(dg / 0.035), 2.0));
			float cork = 1.0 - smoothstep(-0.02, 0.02, dc);
			float hl = exp(-pow(abs((q.x + 0.12) / 0.04), 2.0)) * (1.0 - smoothstep(0.1, 0.22, abs(q.y + 0.14))) * glass;
			vec3 pcol = al_potion(floor(md.z));
			a = max(max(glass * 0.25, liq * 0.95), max(rim * 0.7, cork));
			col = lin(vec3(0.75, 0.86, 0.95)) * 0.9;
			col = mix(col, pcol * 1.35, liq);
			col = mix(col, lin(vec3(0.58, 0.39, 0.22)), cork);
			col += vec3(1.4) * hl * 0.8;
			glow = 0.6 * liq * (1.0 - cork);
		} else if (part == 0) {
			// its splat on the ground: a pool of its potion with a wobbly edge, a few drops flung round it and glints of
			// broken glass that fade first; brighter and wetter in the middle, glowing softly, the glow cooling with time
			float spread = (fract(md.z) - 0.05) / 0.9;
			float sp = max(spread, 0.05);
			float n = vnoise(vec3(p * 3.2 + rnd * 17.0, rnd * 5.0));
			float b = length(p) + (n - 0.5) * 0.24 * sp;
			float pool = 1.0 - smoothstep(0.5 * sp - 0.03, 0.5 * sp + 0.03, b);
			float drops = 0.0;
			for (int i = 0; i < 5; i++) {
				float fi = float(i);
				float da = rnd * 6.2832 + fi * 1.26 + fract(rnd * (13.0 + fi * 7.0)) * 0.6;
				float dr = (0.62 + 0.24 * fract(rnd * (31.0 + fi * 5.0))) * sp;
				float ds = (0.045 + 0.05 * fract(rnd * (7.0 + fi * 3.0))) * sp;
				drops = max(drops, 1.0 - smoothstep(ds - 0.02, ds + 0.02, length(p - dr * vec2(cos(da), sin(da)))));
			}
			float glint = 0.0;
			for (int i = 0; i < 3; i++) {
				float fi = float(i);
				float ga = rnd * 4.0 + fi * 2.09;
				vec2 gq = p - (0.18 + 0.22 * fract(rnd * (19.0 + fi * 11.0))) * sp * vec2(cos(ga), sin(ga));
				glint += exp(-dot(gq, gq) * 700.0);
			}
			glint *= 1.0 - smoothstep(0.08, 0.4, age);
			float wet = 1.0 - smoothstep(0.0, 0.5 * sp, b);
			vec3 pcol = al_potion(floor(md.z - 10.0));
			float pa = max(pool, drops) * 0.85;
			a = min(pa + glint * 0.8, 1.0);
			col = (pcol * mix(0.7, 1.35, wet) * pa + vec3(1.8) * glint * 0.8) / max(a, 0.001);
			glow = mix(0.55, 0.3, age);
		} else if (part == 1) {
			// a soft coloured billow
			float b = vnoise(vec3(p * 1.7 + rnd * 20.0, tm * 0.4 + rnd * 3.0)) * 0.65 + vnoise(vec3(p * 3.6 + 5.0, tm * 0.55)) * 0.35;
			float e = length(p) * 1.35 + (b - 0.5) * 0.8;
			a = (1.0 - smoothstep(0.2, 0.95, e)) * 0.3;
			float i0 = floor(md.z);
			col = mix(al_potion(i0), al_potion(i0 + 1.0), smoothstep(0.15, 0.85, fract(md.z))) * (0.5 + 0.3 * b);
			glow = 0.4;
		} else if (part == 2) {
			// a glyph drawn in gold light, a soft glow round its lines
			float d = al_glyph(p * 1.12, int(md.z + 0.5));
			float ink = 1.0 - smoothstep(0.05, 0.1, d);
			a = ink + exp(-d * 9.0) * 0.28;
			col = mix(lin(vec3(1.0, 0.66, 0.2)) * 1.1, lin(vec3(1.0, 0.84, 0.42)) * 1.45, ink);
			glow = 0.9;
		} else {
			// a four-pointed glint of gold
			a = exp(-r2 * 9.0) * 0.3 + exp(-r2 * 40.0) + (exp(-abs(p.x) * 16.0 - abs(p.y) * 2.6) + exp(-abs(p.y) * 16.0 - abs(p.x) * 2.6)) * 0.6;
			col = mix(lin(vec3(1.0, 0.76, 0.3)) * 1.4, lin(vec3(1.0, 0.95, 0.75)) * 2.2, exp(-r2 * 30.0));
			glow = 0.9;
		}
"""
