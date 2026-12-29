# The full-set aura of the Lantern Ghost (set_auras.gd; Ted, Dec 16: every complete set gets one; "remember to factor
# flame into the demon's auras"). Looks only: no light, no sound, no gameplay. Built from its own look
# (scripts/tall/lantern_ghost*.gd: see-through cold cyan-white ghost flesh fading into mist from the knees down, slate-teal
# rag cloth with glowing frayed edges, broken shackles and chains, an iron lantern at its left hip) and its own flame,
# Ghostfire (effects.gd FLY_FIRE_SHADER LOOK 9: tall thin wisps swaying, see-through, `ghost_ramp`):
#   0  wisps of ghostfire curling up round where its legs thin away into mist (LOOK 9's wisp and ramp); Ted, Dec 17:
#      "The ghost fire circle could use a little bump in density": 26 of them now (were 20);
#   1  cold lights drifting out of the lantern at its left hip, wandering slowly round it and up, fading;
#   2  little ghost lanterns floating round it (Ted, Dec 17: "I don't like the floating things - can they be little
#      lanterns instead": they replace the torn rag scraps and the broken chain links): small old iron lanterns, a ring
#      handle, a peaked cap, four panes in an iron frame glowing ghostly green-white round a little flame inside,
#      swaying and bobbing slowly as they drift round it, glowing into being and fading away.
# Kept apart from the Air Elemental (dark violet smoke) and the Storm Seraph (storm cloud, lightning): no smoke, no
# bolts, nothing violet; everything here is cold cyan-white, green-white and iron.
# How an aura file works: see set_auras.gd's header and the shader's LOOK 100 branch (VERTEX / FRAGMENT pasted there).
extends RefCounted

const LABEL := "Lantern-lit wisps"
const PARTS := [26, 12, 8]   # (46: wisps, lantern lights, ghost lanterns; first guesses, by eye)

const HELPERS := """
// the Ghostfire's colours (effects.gd ghost_ramp): deep teal .. cyan .. white
vec3 lg_ghost_ramp(float k) {
	vec3 c = mix(vec3(0.02, 0.07, 0.1), vec3(0.08, 0.5, 0.5), smoothstep(0.0, 0.4, k));
	c = mix(c, vec3(0.3, 1.3, 1.05), smoothstep(0.4, 0.8, k));
	return mix(c, vec3(1.5, 2.3, 2.0), smoothstep(0.9, 1.25, k));
}
vec2 lg_rot(vec2 q, float an) { return vec2(q.x * cos(an) - q.y * sin(an), q.x * sin(an) + q.y * cos(an)); }
// a wisp of ghostfire (FLY_FIRE_SHADER LOOK 9): drawn tall and thin, swaying slowly, cooling to nothing. x its value, y heat
vec2 lg_wisp(vec2 p, float rnd, float tt, float age) {
	float n1 = vnoise(vec3(p.x * 1.6 + rnd * 13.0, p.y * 1.4 - tt * 3.2, rnd * 5.0));
	float n2 = vnoise(vec3(p.x * 3.6 - rnd * 7.0, p.y * 3.0 - tt * 5.4, 2.0 + rnd * 3.0));
	float y2 = (p.y + 0.95) / 1.9;
	float sw = sin(tt * 2.2 + y2 * 4.0 + rnd * 9.0) * 0.35 * y2;
	float w9 = 0.5 * pow(max(sin(3.14159 * pow(clamp(y2, 0.0, 1.0), 0.5)), 0.0), 1.2) * (1.0 - 0.3 * age);
	float v = 1.0 - abs(p.x * 1.4 + sw + (n1 - 0.5) * 0.5 * y2) / max(w9, 0.02) - (n2 - 0.4) * 0.8 * y2 - age * 0.35;
	return vec2(v, v * 0.6 + (1.0 - y2) * 0.3 + 0.15 - age * 0.45);
}
// a rounded box's distance (centre c, half size hw)
float lg_box(vec2 q, vec2 c, vec2 hw) {
	vec2 d = abs(q - c) - hw;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}
"""

const VERTEX := """
		if (part == 0) {
			// wisps of ghostfire curling up round where its legs thin away into mist
			P = mix(2.4, 3.4, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s1 * 6.2832 + (rnd - 0.5) * 1.2 + age * 0.6;
			float r = 0.22 + 0.16 * hf(cy, s3 + 0.3) + 0.1 * age;
			sz = 0.32 + 0.16 * hf(cy, s3 + 0.6);
			asp = vec2(0.55, 1.0);
			pc = vec3(cos(an) * r, 0.02 + sz * 0.42 + age * 0.4, sin(an) * r);
			fade = smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(0.5, 1.0, age));
		} else if (part == 1) {
			// cold lights drifting out of the lantern at its left hip (-x), wandering round it and up, fading
			P = mix(5.5, 7.5, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float dir = hf(cy, s3 + 0.2) < 0.5 ? -1.0 : 1.0;
			float an = 3.1416 + dir * age * (1.0 + 1.4 * rnd) + 0.2 * sin(age * 6.0 + rnd * 9.0);
			float r = 0.27 + 0.28 * smoothstep(0.0, 0.45, age) + 0.05 * sin(age * 9.0 + rnd * 6.0);
			float y = 0.86 + age * (0.3 + 0.25 * hf(cy, s3 + 0.5)) + 0.05 * sin(age * 7.0 + rnd * 11.0);
			pc = vec3(cos(an) * r, y, sin(an) * r);
			sz = 0.055 + 0.025 * hf(cy, s3 + 0.7);
			fade = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.55, 1.0, age));
		} else {
			// a little ghost lantern floating round it, hip to shoulder high and clear of the front of its face,
			// drifting slowly round (either way), bobbing and swaying; it glows into being and fades away (a long
			// life: running, it's left behind to fade like the rest)
			P = mix(5.4, 6.3, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float dir = hf(cy, s3 + 0.2) < 0.5 ? -1.0 : 1.0;
			float an = -0.75 + 4.6 * fract(s1 + 0.17 * rnd) + dir * age * (0.35 + 0.25 * hf(cy, s3 + 0.25));
			float r = 0.5 + 0.14 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r, 0.72 + 0.6 * hf(cy, s3 + 0.5) + 0.12 * age + 0.035 * sin(tm * 1.3 + rnd * 20.0), sin(an) * r);
			sz = 0.21 + 0.04 * hf(cy, s3 + 0.7);
			asp = vec2(0.72, 1.0);
			ex = 0.12 * sin(tm * 1.1 + rnd * 30.0);   // its swing (about its ring, under 0.2 Hz)
			fade = smoothstep(0.0, 0.22, age) * (1.0 - smoothstep(0.7, 1.0, age));
		}
"""

const FRAGMENT := """
		if (part == 0) {
			vec2 f = lg_wisp(p, rnd, tm * (1.1 + 0.6 * rnd), age);
			a = smoothstep(0.0, 0.5, f.x) * 0.8;
			col = lg_ghost_ramp(f.y * 0.9 + 0.05);
			glow = 0.5 + 0.4 * smoothstep(0.3, 1.0, f.y);
		} else if (part == 1) {
			// a lantern's cold light: a white heart in a cyan glow, breathing slowly (0.27 Hz, shallow)
			float pl = 0.82 + 0.18 * sin(tm * 1.7 + rnd * 40.0);
			float hot = exp(-r2 * 24.0);
			a = (exp(-r2 * 4.0) * 0.45 + hot) * pl;
			col = mix(lin(vec3(0.31, 0.85, 0.96)) * 1.3, vec3(1.6, 2.0, 2.0), hot);
			glow = 0.72 + 0.2 * hot;
		} else {
			// a little old iron lantern (q: its own metres-ish, x across, y up; swinging about its ring): a ring handle on
			// a knob, a peaked cap, a glass body in an iron frame with a cross of bars making four panes, a base plate.
			// The panes glow ghostly green-white round a little flame inside, brightest by it and sooty in their
			// corners; the frame's inner edges catch that light; a soft green-white glow spills round it. Edges
			// anti-aliased to a pixel (fwidth), so it stays crisp near and doesn't crawl far off.
			vec2 q = lg_rot(vec2(p.x * 0.72, p.y) - vec2(0.0, 0.88), md.z) + vec2(0.0, 0.88);
			float aa = max(fwidth(q.y), 0.004);
			float ax = abs(q.x);
			float frame = lg_box(q, vec2(0.0, -0.08), vec2(0.27, 0.4)) - 0.02;      // the body's outline
			float glass = lg_box(q, vec2(0.0, -0.08), vec2(0.2, 0.33)) - 0.015;     // the glass inside its frame
			float bars = min(ax - 0.022, abs(q.y + 0.08) - 0.02);                    // the cross of bars
			float pane = max(glass, -bars);                                           // (< 0: on a pane)
			float yc = clamp((q.y - 0.32) / 0.22, 0.0, 1.0);
			float cap = max((ax - mix(0.34, 0.08, yc)) / 1.5, max(0.32 - q.y, q.y - 0.54));
			float knob = length(q - vec2(0.0, 0.59)) - 0.065;
			float ring = abs(length(q - vec2(0.0, 0.74)) - 0.11) - 0.026;
			float base = lg_box(q, vec2(0.0, -0.53), vec2(0.33, 0.055)) - 0.015;
			float foot = lg_box(q, vec2(0.0, -0.61), vec2(0.18, 0.03));
			float iron = min(min(min(frame, cap), min(knob, ring)), min(base, foot));
			float solid = 1.0 - smoothstep(-aa, aa, iron);
			float onpane = 1.0 - smoothstep(-aa, aa, pane);
			// the flame inside: a small teardrop flickering slowly (its height breathing, under 1 Hz)
			float fh = 0.13 + 0.025 * sin(tm * 2.3 + rnd * 17.0);
			vec2 fq = vec2(q.x * (1.0 + 0.6 * max(q.y + 0.2, 0.0) / fh), q.y + 0.2);
			float flame = exp(-(fq.x * fq.x * 70.0 + pow(abs(max(fq.y, -fq.y * 2.2) / fh), 2.0) * 1.2));
			float lightin = exp(-dot(q - vec2(0.0, -0.18), q - vec2(0.0, -0.18)) * 6.0);
			float soot = smoothstep(-0.12, 0.0, glass) * 0.5;                        // (darker into each pane's corners)
			vec3 paneCol = mix(lin(vec3(0.33, 0.72, 0.55)) * 0.9, lin(vec3(0.72, 1.0, 0.86)) * 1.5, lightin) * (1.0 - soot);
			paneCol = mix(paneCol, vec3(1.7, 2.3, 1.9), flame);
			// the iron: dark, a little lighter on its upper faces, its edges by the glass lit green
			float lit = clamp(0.35 + 0.6 * (q.y + 0.6) / 1.4 - 0.3 * q.x, 0.0, 1.0);
			vec3 ironCol = mix(lin(vec3(0.07, 0.085, 0.09)), lin(vec3(0.24, 0.27, 0.27)), lit * lit);
			float spill = exp(-max(glass, 0.0) * 30.0) * step(-0.01, glass);
			ironCol += lin(vec3(0.55, 1.0, 0.8)) * spill * 0.35;
			float halo = exp(-max(frame, 0.0) * 9.0) * 0.3 * (1.0 - solid);
			vec3 body = mix(ironCol, paneCol, onpane);
			a = solid + halo * (1.0 - solid);
			col = mix(lin(vec3(0.55, 1.0, 0.78)) * 1.2, body, solid / max(a, 0.001));
			glow = mix(1.0, 0.8 * onpane + 0.25 * spill * (1.0 - onpane), solid / max(a, 0.001));
		}
"""
