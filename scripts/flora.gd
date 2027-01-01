# The gardener's kit: leaves, petals, stems and blossoms with real shapes (Ted, Dec 1: "clearly rectangles to something
# more smoothed out, with actual petals you can distinguish in the tulips"). A leaf or petal is a card, or a small
# curved sheet, whose outline, veins and shading the shader draws, so its edge is smooth at any size. The flowers here
# are classic_props' daisies and tulips, the fern, the flowering bush's blossom and the beds' plants
# (ground_block.gd). The hellish ones are evil_flora.gd's, made with the same kit.
#
# Bag collects geometry: each corner's UV.x is kind * 2 + (0..1 across), UV.y 0..1 from stalk to tip; UV2 is
# (how much it sways, how much it glows). Colours are as seen. Kinds are listed in SHADER.
extends RefCounted

const SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 fire = vec3(1.0, 0.22, 0.03);     // what burns in the hellish ones: the coal, and its heart (as seen)
uniform vec3 fire2 = vec3(1.0, 0.55, 0.1);
varying vec3 lp;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
// a pointed oval leaf in its own box: > 0 inside; y = how near a vein
vec2 oval(vec2 l, float saw) {
	float t = clamp(l.y, 0.0, 1.0);
	float w = 0.94 * sin(3.14159 * pow(t, 0.78)) * (1.0 - 0.12 * t);
	w *= 1.0 - saw * abs(fract(t * 9.0) - 0.5);
	float side = abs(fract(t * 6.5 - abs(l.x) * 1.0) - 0.5);
	float v = max(1.0 - smoothstep(0.015, 0.06, abs(l.x)), (1.0 - smoothstep(0.02, 0.1, side)) * 0.55);
	return vec2(w - abs(l.x), v);
}
#ifdef SUN_TURN
// Sunflowers (sun_material): each head turns on its neck to face the sun, tips up a little by day, droops at night.
// A head's corners carry its number in COLOR.a (0.1, 0.2...; 1 = not a head); necks[] are where they turn.
uniform vec3 to_sun = vec3(0.32, 0.77, 0.56);   // world: toward the sun (graphics.gd's sun, set_sun)
uniform float night = 0.0;                      // 0 by day, about 0.25 at dusk, 1 at night
uniform vec3 necks[4];
#endif
void vertex() {
	lp = VERTEX;
#ifdef SUN_TURN
	if (COLOR.a < 0.95) {
		int hi = clamp(int(round(COLOR.a * 10.0)) - 1, 0, 3);
		vec3 s = normalize(transpose(mat3(MODEL_MATRIX)) * to_sun);   // (the plant's own turn and size taken off)
		float yaw = atan(s.x, s.z);
		float el = asin(clamp(s.y, -1.0, 1.0));
		// a head only tips up so far (its stalk is behind it); by night it hangs its head
		float pitch = mix(clamp(el * 0.3, -0.05, 0.22), -0.85, clamp(night, 0.0, 1.0));
		float cp = cos(pitch);
		float sp = sin(pitch);
		float cy = cos(yaw);
		float sy = sin(yaw);
		mat3 r = mat3(vec3(cy, 0.0, -sy), vec3(0.0, 1.0, 0.0), vec3(sy, 0.0, cy)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cp, -sp), vec3(0.0, sp, cp));
		VERTEX = necks[hi] + r * (VERTEX - necks[hi]);
		NORMAL = r * NORMAL;
	}
#endif
	vec3 w = MODEL_MATRIX[3].xyz;
	float a = UV2.x;
	// (one swing for the whole plant, scaled by how far out each part is: what hangs off a cane moves with it)
	VERTEX += vec3(sin(TIME * 1.5 + w.x * 1.7 + VERTEX.x * 0.6), 0.0, cos(TIME * 1.25 + w.z * 1.9 + VERTEX.z * 0.6)) * 0.012 * a;
}
void fragment() {
	float kind = floor(UV.x * 0.5);
	vec2 l = vec2((UV.x - kind * 2.0) * 2.0 - 1.0, UV.y);
	vec3 col = COLOR.rgb;
	float glow = UV2.y;
	float inside = 1.0;
	float rough = 0.62;
	float spec = 0.25;
	float light = 0.5;      // how much light comes through it
	vec3 emit = vec3(0.0);
	float h = 0.0;
	if (kind < 0.5 || (kind > 8.5 && kind < 9.5)) {          // 0 leaf; 9 the same, green whatever the instance's colour
		if (kind > 8.5) { col = mix(vec3(0.16, 0.36, 0.1), vec3(0.36, 0.56, 0.18), l.y); }
		vec2 o = oval(l, 0.1);
		inside = o.x;
		col *= (0.78 + 0.3 * l.y) * (0.9 + 0.2 * vn(lp.xz * 70.0 + lp.y * 40.0));
		col = mix(col, col * 1.45 + 0.02, o.y * 0.45);
		h = -o.y * 0.0004;
	} else if (kind < 1.5) {                                   // 1 blade (grass, tulip leaf)
		float t = l.y;
		float w = min(1.0, t * 6.0 + 0.45) * pow(max(1.0 - t, 0.0), 0.62);
		inside = w - abs(l.x);
		float par = 0.5 + 0.5 * cos(l.x * 24.0);
		col *= (0.76 + 0.28 * t) * (0.93 + 0.09 * par);
		col = mix(col, col * 1.25, 1.0 - smoothstep(0.02, 0.1, abs(l.x)));
		h = par * 0.0005;
	} else if (kind < 2.5) {                                   // 2 petal, rounded, a little notched
		float t = l.y;
		float w = 0.34 + 0.66 * smoothstep(0.0, 0.62, t);
		w *= sqrt(max(1.0 - pow(max(t - 0.6, 0.0) / 0.4, 2.0), 0.0));
		inside = w - abs(l.x) - 0.05 * (1.0 - smoothstep(0.0, 0.2, abs(l.x))) * smoothstep(0.85, 1.0, t);
		float line = 0.5 + 0.5 * cos(l.x / max(w, 0.1) * 19.0);
		col *= (0.94 + 0.08 * line) * (0.8 + 0.22 * smoothstep(0.0, 0.5, t));
		h = line * 0.0005;
		light = 0.7;
	} else if (kind < 3.5) {                                   // 3 petal, pointed
		float t = l.y;
		float w = sin(3.14159 * pow(max(t * 0.97 + 0.03, 0.0), 0.82));
		inside = w - abs(l.x);
		float line = 0.5 + 0.5 * cos(l.x / max(w, 0.1) * 15.0);
		col *= (0.93 + 0.1 * line) * (0.82 + 0.22 * t);
		h = line * 0.0005;
		light = 0.7;
	} else if (kind < 4.5) {                                   // 4 a shoot: a twig, leaves either side, one at the tip
		float tv = l.y;
		float best = -1.0;
		vec2 hit = vec2(0.0);
		float no = 0.0;
		for (int k = 0; k < 9; k++) {
			float fk = float(k);
			float join = 0.05 + 0.09 * fk;
			float ang = (1.05 - 0.06 * fk) * (mod(fk, 2.0) < 0.5 ? -1.0 : 1.0);
			float len = 0.62 * (1.0 - 0.035 * fk);
			if (k == 8) { join = 0.72; ang = 0.0; len = 0.56; }
			vec2 d = vec2(sin(ang), cos(ang));
			vec2 rel = vec2(l.x, (tv - join) * 2.0);
			float al = dot(rel, d) / len;
			float ac = (rel.x * d.y - rel.y * d.x) / len;
			if (al > 0.0 && al < 1.0) {
				vec2 o = oval(vec2(ac / 0.29, al), 0.08);
				if (o.x > 0.0) { best = o.x; hit = vec2(al, o.y); no = fk; }
			}
		}
		float tw = 0.03 * (1.0 - tv) + 0.012 - abs(l.x);
		inside = max(best, tv < 0.8 ? tw : -1.0);
		if (best > 0.0) {
			col *= (0.74 + 0.3 * h21(vec2(no, floor(COLOR.r * 50.0)))) * (0.85 + 0.25 * hit.x);
			col = mix(col, col * 1.5 + 0.02, hit.y * 0.5);
			h = -hit.y * 0.0003;
		} else {
			col = vec3(0.3, 0.22, 0.14);
		}
	} else if (kind < 5.5) {                                   // 5 a fern's leaflet: toothed lobes down both sides
		float t = l.y;
		float lob = abs(fract(t * 7.0 + abs(l.x) * -0.9) - 0.5) * 2.0;
		float w = (0.95 - 0.75 * t) * (0.62 + 0.38 * lob) * smoothstep(-0.02, 0.06, t) * smoothstep(1.0, 0.9, t);
		inside = w - abs(l.x);
		col *= (0.78 + 0.3 * t) * (0.86 + 0.2 * lob);
		col = mix(col, col * 1.35, (1.0 - smoothstep(0.03, 0.12, abs(l.x))) * 0.6);
	} else if (kind < 6.5 || (kind > 7.5 && kind < 8.5)) {     // 6 plain: stems; 8 the same, always green
		if (kind > 7.5) { col = vec3(0.24, 0.42, 0.15); }
		col *= 0.86 + 0.22 * vn(vec2(l.x * 9.0, l.y * 3.0 + lp.y * 20.0));
		light = 0.1;
	} else if (kind < 7.5) {                                   // 7 a flower's eye: packed florets, gold whatever the colour
		vec2 q = l * 5.0 + lp.xz * 400.0;
		float g = h21(floor(q));
		col = mix(vec3(0.86, 0.5, 0.05), vec3(1.0, 0.83, 0.2), g) * (0.65 + 0.45 * smoothstep(0.1, 0.5, length(fract(q) - 0.5)));
		light = 0.1;
	} else if (kind < 10.5) {                                  // 10 a hell-leaf: torn, holed, black, its veins alight
		float t = l.y;
		vec2 o = oval(l, 0.5);
		float hole = vn(l * vec2(3.0, 5.0) + COLOR.r * 90.0);
		inside = min(o.x * 1.25 - 0.16 * vn(l * vec2(4.0, 8.0) + 3.0), 0.78 - hole);
		col *= (0.7 + 0.4 * vn(lp.xz * 60.0 + lp.y * 45.0)) * (0.85 + 0.2 * t);
		float edge = smoothstep(0.07, 0.0, inside);
		emit = fire * (o.y * 0.55 * smoothstep(1.0, 0.1, t) + edge * 0.35) * glow * (0.75 + 0.25 * sin(TIME * 1.9 + lp.x * 6.0 + lp.z * 5.0));
		rough = 0.5;
		light = 0.25;
	} else if (kind < 11.5) {                                  // 11 burnt bark: plates of char, live coal in the cracks
		vec2 q = vec2(UV.x - 22.0, UV.y);      // (round, metres along)
		float gr = vn(vec2(q.x * 26.0, q.y * 5.0)) * 0.6 + vn(vec2(q.x * 60.0, q.y * 13.0)) * 0.4;
		vec2 c = vec2(q.x * 16.0 + vn(q * vec2(9.0, 4.0)) * 1.1, q.y * 4.2 + vn(q * vec2(14.0, 6.0) + 7.0) * 0.9);
		vec2 ci = floor(c);
		vec2 cf = fract(c);
		float d1 = 8.0;
		float d2 = 8.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 g = vec2(float(x), float(y));
				vec2 cell = ci + g;
				cell.x = mod(cell.x, 16.0);
				vec2 r = g + vec2(h21(cell), h21(cell + 37.0)) - cf;
				float d = length(r);
				if (d < d1) { d2 = d1; d1 = d; } else { d2 = min(d2, d); }
			}
		}
		float crack = 1.0 - smoothstep(0.012, mix(0.035, 0.13, clamp(glow, 0.0, 1.0)), d2 - d1);   // (thinner where it glows less: the twigs)
		col *= (0.6 + 0.6 * gr) * (0.75 + 0.35 * (1.0 - d1));
		col = mix(col, vec3(0.42, 0.39, 0.37) * gr, smoothstep(0.62, 0.8, vn(q * vec2(7.0, 2.0) + 30.0)) * 0.45);   // ash
		float live = crack * smoothstep(0.5, 0.82, vn(vec2(q.x * 5.0, q.y * 0.9) + 4.0) * 0.8 + vn(q * vec2(17.0, 3.0) + 9.0) * 0.2 + glow * 0.16 - 0.08) * glow;
		float beat = 0.7 + 0.3 * sin(TIME * 1.4 + q.y * 3.0 + q.x * 9.0);
		col *= 1.0 - crack * 0.75;
		emit = mix(fire * vec3(0.85, 0.4, 0.4), fire2, smoothstep(0.5, 1.0, crack)) * live * 1.5 * beat;
		h = gr * 0.004 - crack * 0.012;
		rough = 0.9;
		light = 0.0;
	} else if (kind < 12.5) {                                  // 12 a burnt blade, its tip still glowing
		float t = l.y;
		float w = min(1.0, t * 6.0 + 0.4) * pow(max(1.0 - t, 0.0), 0.7);
		inside = w - abs(l.x);
		col *= 0.8 + 0.3 * t;
		emit = mix(fire * vec3(0.9, 0.4, 0.4), fire2, smoothstep(0.8, 1.0, t)) * smoothstep(0.6, 1.0, t) * glow * (0.65 + 0.35 * sin(TIME * 2.3 + lp.x * 23.0 + lp.z * 17.0));
		light = 0.1;
	} else if (kind < 13.5) {                                  // 13 flesh: wet, veined, blotched
		float v = 1.0 - smoothstep(0.0, 0.06, abs(vn(vec2(l.x * 2.6 + UV.y * 1.5, UV.y * 5.0)) - 0.5));
		col *= 0.75 + 0.4 * vn(lp.xz * 34.0 + lp.y * 27.0);
		col = mix(col, vec3(0.28, 0.02, 0.06), v * 0.55);
		h = v * 0.0012 + vn(lp.xy * 60.0 + lp.z * 50.0) * 0.0008;
		emit = col * glow * 0.6;
		rough = 0.22;
		spec = 0.6;
		light = 0.35;
	} else if (kind < 14.5) {                                  // 14 bone, thorn, tooth: ivory to a dark root
		col *= (0.82 + 0.25 * vn(lp.xz * 40.0 + lp.y * 70.0));
		col = mix(col * vec3(0.45, 0.33, 0.22), col, smoothstep(0.0, 0.5, UV.y));
		rough = 0.4;
		spec = 0.45;
		light = 0.1;
	} else if (kind < 15.5) {                                  // 15 alight
		col = mix(fire, fire2, clamp(col.g * 1.7, 0.0, 1.4)) * max(col.r, 0.25);   // (its own green says how hot)
		emit = col * glow * (0.8 + 0.2 * sin(TIME * 2.6 + lp.x * 5.0 + lp.y * 4.0));
		col *= 0.3;
		light = 0.0;
	} else if (kind < 16.5) {                                  // 16 an eye: UV round its pupil (0.5, 0.5 the middle)
		vec2 e = vec2(UV.x - 32.0, UV.y) - 0.5;
		float r = length(e) * 2.0;
		float a = atan(e.y, e.x);
		vec3 white = vec3(0.86, 0.8, 0.7) * (0.85 + 0.2 * vn(e * 20.0));
		float vein = 1.0 - smoothstep(0.0, 0.09, abs(vn(vec2(a * 3.0, r * 4.0 + COLOR.b * 9.0)) - 0.5));
		white = mix(white, vec3(0.7, 0.1, 0.08), vein * smoothstep(0.35, 0.95, r) * 0.85);
		float iris = 1.0 - smoothstep(0.4, 0.43, r);
		vec3 ic = col * (0.55 + 0.6 * vn(vec2(a * 7.0, r * 3.0))) * (0.6 + 0.8 * smoothstep(0.43, 0.15, r));
		float slit = 1.0 - smoothstep(0.0, 0.02, abs(e.x) - 0.06 * sqrt(max(1.0 - pow(abs(e.y / 0.17), 2.0), 0.0)));
		slit *= step(abs(e.y), 0.17);
		col = mix(white, ic, iris);
		col = mix(col, vec3(0.16, 0.02, 0.02), (1.0 - smoothstep(0.0, 0.035, abs(r - 0.42))) * 0.8);
		emit = ic * iris * glow * 0.7 * (1.0 - slit);
		col = mix(col, vec3(0.01), slit);
		rough = 0.08;
		spec = 0.8;
		light = 0.0;
	} else if (kind > 19.5) {                                  // 20 and up: flora_bones.gd, flora_garden.gd, flora_divine.gd
		if (kind < 20.5) {                                     // 20 old bone: UV.y = how clean (0 a joint's stained, pitted end)
			float clean = clamp(UV.y, 0.0, 1.0);
			float n1 = vn(lp.xy * 55.0 + lp.z * 31.0) * 0.6 + vn(lp.zy * 140.0 - lp.x * 70.0) * 0.4;
			col *= 0.86 + 0.2 * n1;
			float stain = (1.0 - smoothstep(0.05, 0.6, clean)) * (0.55 + 0.45 * vn(lp.xz * 30.0 + lp.y * 18.0));
			col = mix(col, col * vec3(0.62, 0.5, 0.36), stain * 0.85);
			col = mix(col, col * vec3(0.8, 0.78, 0.7), smoothstep(0.55, 0.8, vn(lp.yz * 22.0 + lp.x * 9.0)) * 0.35);   // grey weathering
			vec3 q = lp * 260.0;
			float pit = smoothstep(0.78, 0.9, vn(q.xy + q.z * 0.7)) * (1.0 - smoothstep(0.1, 0.55, clean));
			col *= 1.0 - pit * 0.55;
			h = n1 * 0.0005 - pit * 0.0008;
			rough = mix(0.72, 0.5, clean);
			spec = 0.32;
			light = 0.12;
		} else if (kind < 21.5) {                              // 21 gold leaf: a leaf beaten from gold, veins standing proud
			vec2 o = oval(l, 0.04);
			inside = o.x;
			col *= (0.8 + 0.3 * l.y) * (0.88 + 0.2 * vn(lp.xz * 90.0 + lp.y * 60.0));
			col = mix(col, col * 1.35 + vec3(0.06, 0.05, 0.0), o.y * 0.6);
			float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
			emit = col * (0.08 + 0.25 * fres) * (0.5 + glow);
			h = o.y * 0.0006;
			rough = 0.3;
			spec = 0.75;
			light = 0.25;
		} else if (kind < 22.5) {                              // 22 a petal that gives its own light (heaven's): soft at the rim
			float t = l.y;
			float w = 0.3 + 0.7 * smoothstep(0.0, 0.55, t);
			w *= sqrt(max(1.0 - pow(max(t - 0.55, 0.0) / 0.45, 2.0), 0.0));
			inside = w - abs(l.x);
			float line = 0.5 + 0.5 * cos(l.x / max(w, 0.1) * 21.0);
			col *= (0.92 + 0.08 * line) * (0.86 + 0.18 * t);
			float rim = smoothstep(0.12, 0.0, inside);
			emit = col * glow * (0.35 + 0.5 * rim + 0.25 * (1.0 - t)) * (0.85 + 0.15 * sin(TIME * 1.3 + lp.x * 8.0 + lp.z * 7.0));
			h = line * 0.0004;
			rough = 0.4;
			light = 0.9;
		} else if (kind < 23.5) {                              // 23 a feather: a quill, barbs either side, a soft ragged edge
			float t = l.y;
			float w = sin(3.14159 * pow(max(t * 0.95 + 0.05, 0.0), 0.7)) * (1.0 - 0.25 * t);
			float rag = 0.08 * smoothstep(0.55, 0.75, vn(vec2(t * 26.0, sign(l.x) * 3.0 + COLOR.r * 40.0)));
			inside = w - rag - abs(l.x);
			float barb = 0.5 + 0.5 * cos((t * 70.0 - abs(l.x) * 22.0) * 1.0);
			float quill = 1.0 - smoothstep(0.02, 0.05, abs(l.x));
			col *= (0.9 + 0.1 * barb) * (0.92 + 0.08 * t);
			col = mix(col, col * 0.85 + 0.12, quill);
			emit = col * glow * 0.25;
			h = barb * 0.0003 + quill * 0.0006;
			rough = 0.8;
			light = 0.7;
		} else if (kind < 24.5) {                              // 24 a spike of florets (lavender): whorls up a stalk
			float t = l.y;
			float whorl = fract(t * 9.0);
			float wi = floor(t * 9.0);
			float size = mix(0.25, 0.85, smoothstep(0.0, 0.35, t)) * (1.0 - 0.45 * smoothstep(0.7, 1.0, t));
			vec2 g = vec2(l.x * 4.0 + h21(vec2(wi, COLOR.r * 30.0)) * 2.0, whorl);
			float bud = length(vec2(fract(g.x) - 0.5, (g.y - 0.5) * 1.3));
			float ring = 1.0 - smoothstep(0.0, 0.15, abs(l.x) - size * (0.55 + 0.25 * sin(whorl * 3.14159)));
			inside = min(ring - 0.5, 0.42 - bud * (1.0 - 0.2 * h21(floor(g) + wi))) ;
			inside = max(inside, t < 0.08 ? 0.03 - abs(l.x) : -1.0);
			col *= 0.7 + 0.45 * (1.0 - bud) * (0.8 + 0.4 * h21(floor(g) + wi * 3.0));
			if (t < 0.08) { col = vec3(0.3, 0.42, 0.25); }
			light = 0.4;
		} else if (kind < 25.5) {                              // 25 a sunflower's disc: florets in a sunflower's own spiral
			vec2 e = vec2(UV.x - 50.0, UV.y) - 0.5;
			float r = length(e) * 2.0;
			float a = atan(e.y, e.x);
			// (two families of spirals crossing, 21 one way and 34 the other: each diamond between them is a floret)
			float lr = log(max(r, 0.02));
			float s1 = fract(a / 6.28318 * 21.0 + lr * 5.4);
			float s2 = fract(a / 6.28318 * 34.0 - lr * 5.4);
			float seed = smoothstep(0.15, 0.6, (1.0 - abs(s1 * 2.0 - 1.0)) * (1.0 - abs(s2 * 2.0 - 1.0)) * 2.2);
			seed *= smoothstep(0.03, 0.12, r);
			vec3 inner = mix(vec3(0.2, 0.12, 0.04), vec3(0.38, 0.24, 0.07), smoothstep(0.0, 0.5, r));
			vec3 ring_c = mix(inner, vec3(0.62, 0.42, 0.08), smoothstep(0.7, 0.95, r));
			col = ring_c * (0.55 + 0.6 * seed);
			h = seed * 0.0012;
			inside = 1.0 - r;
			rough = 0.85;
			light = 0.05;
		} else if (kind < 26.5) {                              // 26 cloud: a soft white puff that holds the light
			float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
			float n2 = vn(lp.xy * 18.0 + lp.z * 11.0) * 0.6 + vn(lp.zx * 45.0 + lp.y * 20.0) * 0.4;
			col *= 0.9 + 0.12 * n2;
			col = mix(col, vec3(1.0, 0.97, 0.9), fres * 0.6);
			emit = col * glow * (0.18 + 0.35 * fres);
			h = n2 * 0.003;
			rough = 0.95;
			spec = 0.05;
			light = 0.8;
		} else if (kind > 27.5) {                              // 28.. the pots, vases, trellis and soil (flora_garden.gd)
			float n2 = vn(lp.xy * 40.0 + lp.z * 23.0) * 0.6 + vn(lp.zy * 120.0 - lp.x * 50.0) * 0.4;
			if (kind < 28.5) {                                 // 28 glazed pottery: glossy, the glaze pooled darker low down
				col *= 0.92 + 0.1 * n2;
				col = mix(col, col * 0.7, smoothstep(0.35, 0.0, UV.y) * 0.5);
				rough = 0.12;
				spec = 0.6;
				light = 0.0;
			} else if (kind < 29.5) {                          // 29 galvanised steel: spangles, a dull shine
				vec2 g = lp.xz * 70.0 + vec2(lp.y * 55.0, -lp.y * 41.0);
				float sp = h21(floor(g + vn(g * 0.4) * 1.2));
				col *= 0.9 + 0.1 * sp + 0.06 * n2;
				rough = 0.5 + 0.03 * sp;   // (the shine varying cell by cell read as crumpled foil)
				spec = 0.7;
				light = 0.0;
			} else if (kind < 30.5) {                          // 30 terracotta: fired clay, rough, chalky bloom near the rim
				col *= 0.86 + 0.2 * n2;
				col = mix(col, vec3(0.86, 0.8, 0.72), smoothstep(0.55, 0.85, vn(lp.xz * 9.0 + lp.y * 30.0)) * smoothstep(0.6, 1.0, UV.y) * 0.4);
				h = n2 * 0.0008;
				rough = 0.95;
				spec = 0.15;
				light = 0.0;
			} else if (kind < 31.5) {                          // 31 painted timber: grain under the paint, the paint worn at the edges
				float grain = vn(vec2(UV.y * 3.0, (UV.x - 62.0) * 30.0)) * 0.5 + vn(vec2(UV.y * 9.0, (UV.x - 62.0) * 90.0)) * 0.5;
				col *= 0.9 + 0.12 * grain;
				col = mix(col, vec3(0.42, 0.32, 0.22) * (0.8 + 0.3 * grain), smoothstep(0.7, 0.85, vn(lp.xy * 14.0 + lp.z * 9.0)) * 0.6);
				h = grain * 0.0006;
				rough = 0.75;
				light = 0.0;
			} else if (kind < 32.5) {                          // 32 soil: crumbs and clods, damp and dark
				float c1 = vn(lp.xz * 60.0);
				float c2 = vn(lp.xz * 190.0 + 4.0);
				col *= 0.6 + 0.55 * c1 * c2 + 0.2 * c2;
				h = c1 * 0.002 + c2 * 0.001;
				rough = 0.98;
				spec = 0.05;
				light = 0.0;
			} else if (kind < 33.5) {                          // 33 heaven's gold: halos, stamens; lit from within, brightest edge-on
				float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.5);
				col *= 0.9 + 0.15 * n2;
				emit = col * glow * (0.55 + 0.6 * fres) * (0.85 + 0.15 * sin(TIME * 2.0 + lp.x * 9.0 + lp.y * 7.0));
				rough = 0.25;
				spec = 0.7;
				light = 0.0;
			} else if (kind < 34.5) {                          // 34 pale bark: smooth, silvery, faint rings across it
				float ring = vn(vec2(UV.y * 60.0, (UV.x - 68.0) * 3.0));
				col *= 0.86 + 0.18 * n2 - 0.1 * smoothstep(0.7, 0.9, ring);
				h = n2 * 0.0008;
				rough = 0.6;
				light = 0.05;
			} else {                                           // 35 a card of cloud: a billowing round puff, soft at its rim
				vec2 cq = vec2(l.x, l.y * 2.0 - 1.0);
				float cr = length(cq);
				float ca = atan(cq.y, cq.x);
				float billow = 0.16 * vn(vec2(ca * 3.8 + lp.x * 9.0, lp.y * 9.0 + lp.z * 6.0)) + 0.12 * vn(cq * 6.0 + lp.xz * 13.0);
				float rim = 0.78 - cr - billow;
				// soft rim: a fine stipple thinning out over the last stretch, so the puff fades instead of ending in a line
				float st = h21(floor(FRAGCOORD.xy));
				inside = rim - 0.38 * st * st;
				float n3 = vn(lp.xy * 14.0 + lp.z * 9.0) * 0.6 + vn(lp.zx * 33.0 + lp.y * 17.0) * 0.4;
				col *= 0.92 + 0.1 * n3;
				float cf = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
				col = mix(col, vec3(1.0, 0.97, 0.92), cf * 0.35);
				emit = col * vec3(1.0, 0.88, 0.76) * glow * (0.2 + 0.3 * smoothstep(0.0, 0.5, rim));
				rough = 0.97;
				spec = 0.04;
				light = 0.85;
			}
		} else {                                               // 27 sunflower / daisy-type ray petal: long, a crease down it
			float t = l.y;
			float w = sin(3.14159 * pow(max(t * 0.96 + 0.04, 0.0), 0.6)) * (1.0 - 0.2 * t);
			inside = w - abs(l.x) - 0.06 * smoothstep(0.88, 1.0, t) * (1.0 - smoothstep(0.0, 0.25, abs(l.x)));
			float crease = 1.0 - smoothstep(0.0, 0.12, abs(l.x));
			float line = 0.5 + 0.5 * cos(l.x / max(w, 0.1) * 17.0);
			col *= (0.9 + 0.1 * line) * (0.84 + 0.2 * t) * (1.0 - 0.12 * crease);
			h = line * 0.0005 - crease * 0.0008;
			light = 0.7;
		}
	} else if (kind > 18.5) {                                  // 19 a puffball's skin: matt and downy
		// (Ted, Dec 2: "a hair less shiny, and maybe add some light fur"). A short pale down: fine fibres in two
		// sizes, lighter where the surface turns away from you (fuzz catches the light edge-on, as velvet does),
		// a soft mottle under it, and no gloss at all.
		vec3 fp = lp * 1.0;
		float fib = vn(vec2(fp.x * 260.0 + fp.y * 90.0, fp.z * 260.0 - fp.y * 70.0)) * 0.55 + vn(vec2(fp.x * 610.0 - fp.z * 140.0, fp.y * 610.0 + fp.z * 210.0)) * 0.45;
		col *= 0.78 + 0.3 * vn(lp.xz * 30.0 + lp.y * 24.0);
		col *= 0.82 + 0.3 * fib;
		float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
		col = mix(col, col * 1.55 + vec3(0.05, 0.035, 0.05), edge * (0.45 + 0.3 * fib));
		h = fib * 0.0006;
		rough = 0.96;
		spec = 0.08;
		light = 0.3;
	} else if (kind > 17.5) {                                  // 18 a flame: a tongue of light
		float t = l.y;
		float w = sin(3.14159 * pow(max(t * 0.96 + 0.02, 0.0), 0.55)) * (1.0 - 0.35 * t) + 0.12 * sin(t * 9.0 - TIME * 6.0 + lp.x * 20.0) * t;
		inside = w - abs(l.x);
		emit = mix(fire, fire2, smoothstep(0.5, 0.0, t + abs(l.x) * 0.5)) * glow;
		col = vec3(0.0);
		light = 0.0;
	} else {                                                   // 17 fungus: a cap, spotted
		vec2 q = vec2(UV.x - 34.0, UV.y);
		vec2 g = vec2(q.x * 11.0, q.y * 4.5);
		vec2 gi = floor(g);
		gi.x = mod(gi.x, 11.0);
		float spot = 1.0 - smoothstep(0.16, 0.24, length(fract(g) - 0.5 - 0.22 * (vec2(h21(gi), h21(gi + 9.0)) - 0.5)) * (0.8 + 0.6 * h21(gi + 3.0)));
		spot *= step(0.62, h21(gi + 5.0));   // (Ted, Dec 2: fewer of them)
		col *= 0.75 + 0.35 * vn(lp.xz * 45.0);
		emit = vec3(1.0, 0.32, 0.06) * spot * glow * (0.7 + 0.3 * sin(TIME * 1.7 + gi.x * 2.0 + gi.y));
		col = mix(col, vec3(0.8, 0.42, 0.14), spot * 0.8);
		h = spot * 0.002;
		rough = 0.45;
		light = 0.15;
	}
	if (inside < 0.0) { discard; }
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(1.6));
	ROUGHNESS = rough;
	SPECULAR = spec;
	BACKLIGHT = ALBEDO * light;
	// (every pixel takes its slopes, the flat ones too: taken only where the height was not 0 they were rubbish along
	// the edge of every line, which broke up into dashes)
	{
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		// (nor steeper than a dent can be)
		float hold = min(1.0, abs(det) * 0.6 / max(length(dFdx(h) * r1 + dFdy(h) * r2), 1e-14));
		r1 *= hold;
		r2 *= hold;
		vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
		vec3 bent = abs(det) * NORMAL - grad;
		NORMAL = dot(bent, bent) > 0.0 ? normalize(bent) : NORMAL;
	}
}
"""

static var _mat: ShaderMaterial
static var _cache := {}


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat


# The sunflowers' material: the same shader with the heads turning to the sun (SUN_TURN). One material for every
# stand of them, fed the sun by set_sun() (graphics.gd, whenever the time of day changes: the day cycle runs off the
# computer's clock, so every screen turns them alike). `necks`: where each head turns (FloraGarden.sun_necks).
static var _sun_mat: ShaderMaterial
static var _to_sun := Vector3(0.32, 0.77, 0.56)
static var _night := 0.0


static func sun_material(necks: Array) -> ShaderMaterial:
	if _sun_mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER.replace("render_mode cull_disabled, diffuse_burley;", "render_mode cull_disabled, diffuse_burley;\n#define SUN_TURN"))
		_sun_mat = ShaderMaterial.new()
		_sun_mat.shader = sh
		var pv := PackedVector3Array()
		for i in 4:
			pv.append(necks[i] if i < necks.size() else Vector3.ZERO)
		_sun_mat.set_shader_parameter("necks", pv)
		_to_sun = load("res://scripts/graphics.gd").to_sun   # (as it is now: it tells of changes only)
		_night = load("res://scripts/lamp.gd").darkness
		_sun_mat.set_shader_parameter("to_sun", _to_sun)
		_sun_mat.set_shader_parameter("night", _night)
	return _sun_mat


# Where the sun is (a world direction TOWARD it: a DirectionalLight3D's +Z) and how dark it is (Lamp.darkness: 0 day, 1
# night). Cheap to call every frame: it only writes when something changed.
static func set_sun(to_sun: Vector3, night: float) -> void:
	to_sun = to_sun.normalized()
	if to_sun.is_equal_approx(_to_sun) and is_equal_approx(night, _night):
		return
	_to_sun = to_sun
	_night = night
	if _sun_mat != null:
		_sun_mat.set_shader_parameter("to_sun", _to_sun)
		_sun_mat.set_shader_parameter("night", _night)


class Bag:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var sway := 0.0     # what comes next sways this much at its tip (0 at its foot for cards and petals)
	var glow := 0.0
	var sway0 := 0.0    # added to every sway: a part hung off something that already sways
	var solid := 0.0    # evil_flora's trees: a trunk or limb at least this thick is also listed in `bones`
	var bones := []     # [from, to, radius]: what a tree is solid along (its collision capsules)

	func put(p: Vector3, nrm: Vector3, col: Color, u: Vector2, sw := 0.0) -> int:
		v.append(p)
		n.append(nrm)
		c.append(col)
		uv.append(u)
		uv2.append(Vector2(sway0 + sw, glow))
		return v.size() - 1

	# Wound so it faces the way its corners' normals do.
	func tri(a: int, b: int, d: int) -> void:
		if (v[b] - v[a]).cross(v[d] - v[a]).dot(n[a] + n[b] + n[d]) > 0.0:
			ix.append_array([a, d, b])
		else:
			ix.append_array([a, b, d])

	# A leaf or petal: a sheet `len` long and `wid` across, its stalk at `at`, running `along`, its face toward `out`.
	# curl: how far its tip bends over, away from `out` (radians); cup: how far its sides fold up toward `out`.
	func leaf(at: Vector3, along: Vector3, out: Vector3, len: float, wid: float, kind: int, col: Color, tip := Color(-1, 0, 0), segs := 1, curl := 0.0, cup := 0.0, cols := 1) -> void:
		if tip.r < 0.0:
			tip = col
		along = along.normalized()
		var side := along.cross(out).normalized()
		out = side.cross(along).normalized()
		var p := at
		var rows := []
		for i in segs + 1:
			var t := float(i) / segs
			var a := curl * t
			var dir := along * cos(a) - out * sin(a)
			var up := out * cos(a) + along * sin(a)
			if i > 0:
				var am := curl * (t - 0.5 / segs)
				p += (along * cos(am) - out * sin(am)) * len / segs
			var row := []
			for j in cols + 1:
				var s := float(j) / cols * 2.0 - 1.0
				var lift := up * cup * wid * 0.5 * s * s * sin(PI * minf(t * 0.8 + 0.2, 1.0))
				var nn := (up - side * s * cup * 1.2).normalized()
				row.append(put(p + side * s * wid * 0.5 + lift, nn, col.lerp(tip, t), Vector2(kind * 2.0 + float(j) / cols, t), sway * t))
			rows.append(row)
		for i in segs:
			for j in cols:
				tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1])
				tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j])

	# A round stem or root along a line of points. UV: round it 0..1, along it in metres (kinds 11, 14) or 0..1.
	func tube(pts: Array, radii: Array, col: Color, sides := 5, kind := 6, tip := Color(-1, 0, 0), metres := false, cap := true) -> void:
		if tip.r < 0.0:
			tip = col
		var m := pts.size()
		var side := Vector3.RIGHT
		var rows := []
		var gone := 0.0
		for i in m:
			var tg: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			side = side - tg * side.dot(tg)
			if side.length() < 0.05:
				side = tg.cross(Vector3.FORWARD if absf(tg.z) < 0.9 else Vector3.UP)
			side = side.normalized()
			var up := tg.cross(side)
			if i > 0:
				gone += (pts[i] as Vector3).distance_to(pts[i - 1])
			var row := []
			var t := float(i) / (m - 1)
			for j in sides + 1:
				var a := TAU * j / sides
				var d := side * cos(a) + up * sin(a)
				row.append(put((pts[i] as Vector3) + d * float(radii[i]), d, col.lerp(tip, t), Vector2(kind * 2.0 + float(j) / sides * 0.999, gone if metres else t), sway * t))
			rows.append(row)
		for i in m - 1:
			for j in sides:
				tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1])
				tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j])
		if cap and float(radii[m - 1]) > 0.004:
			var tg2: Vector3 = ((pts[m - 1] as Vector3) - (pts[m - 2] as Vector3)).normalized()
			var mid := put((pts[m - 1] as Vector3) + tg2 * float(radii[m - 1]) * 0.4, tg2, tip, Vector2(kind * 2.0 + 0.5, gone if metres else 1.0), sway)
			for j in sides:
				tri(rows[m - 1][j], rows[m - 1][j + 1], mid)

	# A ball or an egg (radii r), or part of one from pole to pole: from..to are 0 (bottom) to 1 (top).
	func ball(at: Vector3, r: Vector3, col: Color, sides := 10, rings := 6, kind := 6, tip := Color(-1, 0, 0), bas := Basis(), from := 0.0, to := 1.0, lump := 0.0) -> void:
		if tip.r < 0.0:
			tip = col
		var rows := []
		for i in rings + 1:
			var t := lerpf(from, to, float(i) / rings)
			var a := -PI * 0.5 + PI * t
			var row := []
			for j in sides + 1:
				var b := TAU * j / sides
				var d := Vector3(cos(a) * cos(b), sin(a), cos(a) * sin(b))
				var k := 1.0 + lump * sin(b * 3.0 + t * 5.0) * cos(a)
				row.append(put(at + bas * (d * r * k), (bas * (d / r)).normalized(), col.lerp(tip, float(i) / rings), Vector2(kind * 2.0 + float(j) / sides * 0.999, float(i) / rings), sway))
			rows.append(row)
		for i in rings:
			for j in sides:
				tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1])
				tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j])

	# Draw everything so far in toward the middle (a bush grown wider than its pot).
	func squeeze(k: float) -> void:
		for i in v.size():
			v[i] = Vector3(v[i].x * k, v[i].y, v[i].z * k)

	# A thorn, tooth or claw: round at the root, bending `bend` sideways to a point.
	func spike(at: Vector3, dir: Vector3, r: float, col: Color, bend := Vector3.ZERO, sides := 5, kind := 14, rows_n := 3) -> void:
		var pts := []
		var radii := []
		for i in rows_n + 1:
			var t := float(i) / rows_n
			pts.append(at + dir * t + bend * t * t)
			radii.append(maxf(r * pow(1.0 - t, 0.8), 0.0006))
		tube(pts, radii, col, sides, kind, Color(-1, 0, 0), false, false)

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = ix
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return out


static func cached(key: String, build: Callable) -> ArrayMesh:
	if not _cache.has(key):
		var b := Bag.new()
		build.call(b)
		_cache[key] = b.mesh()
	return _cache[key]


static func add(root: Node3D, key: String, build: Callable, name := "Plant") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = cached(key, build)
	mi.material_override = material()
	root.add_child(mi)
	return mi


# ---------------------------------------------------------------- blossoms

# A daisy's head: two rings of long petals, a domed gold eye, green sepals under it. `s` is its radius.
static func daisy(b: Bag, at: Vector3, face: Vector3, s: float, col: Color, n := 17, eye := 7) -> void:
	face = face.normalized()
	var u := face.cross(Vector3.FORWARD if absf(face.z) < 0.9 else Vector3.RIGHT).normalized()
	var w := face.cross(u)
	for ring in 2:
		for i in n:
			var a := TAU * (i + 0.5 * ring) / n + 0.13 * sin(i * 5.1 + ring)
			var d := u * cos(a) + w * sin(a)
			var droop := 0.12 + 0.25 * fposmod(i * 0.618 + ring * 0.3, 1.0)
			b.leaf(at + d * s * 0.14 - face * s * 0.05 * ring, (d + face * (0.28 - 0.2 * ring)).normalized(), face, s * (0.9 - 0.06 * ring) * (0.9 + 0.12 * fposmod(i * 0.37, 1.0)), s * 0.27, 2, col.darkened(0.1 + 0.05 * ring), col, 2, droop * 1.6)
	b.ball(at - face * s * 0.02, Vector3(s * 0.27, s * 0.2, s * 0.27), Color.WHITE, 9, 4, eye, Color(-1, 0, 0), Basis(u, face, u.cross(face)), 0.42, 1.0)
	b.ball(at - face * s * 0.04, Vector3(s * 0.2, s * 0.14, s * 0.2), Color(0.27, 0.43, 0.16), 7, 2, 6, Color(-1, 0, 0), Basis(u, face, u.cross(face)), 0.0, 0.5)


# A tulip: three petals inside three, each a deep cup with a pointed lip, streaked from the foot. `s` is its height.
static func tulip(b: Bag, at: Vector3, up: Vector3, s: float, col: Color, open := 0.3, plain := false) -> void:
	up = up.normalized()
	var u := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var w := up.cross(u)
	for ring in 2:
		for i in 3:
			var a := TAU * (i + 0.5 * ring) / 3.0
			var d := u * cos(a) + w * sin(a)
			var tone := col.darkened(0.12 * (1 - ring)).lightened(0.04 * i)
			# (out from the stalk, then straight up, then a lip that turns out: a sheet that curls INWARD first)
			tulip_petal(b, at, d, up, s * (1.0 - 0.06 * ring), tone, open * (0.75 + 0.45 * ring) + 0.04 * sin(i * 2.0 + ring), 0.9 + 0.1 * ring, 3 if plain else 5, 2 if plain else 4)
	for i in (0 if plain else 3):
		var a := TAU * i / 3.0 + 0.4
		b.tube([at + up * s * 0.1, at + up * s * 0.5 + (u * cos(a) + w * sin(a)) * s * 0.07], [s * 0.018, s * 0.026], Color(0.9, 0.78, 0.25), 4, 6, Color(0.25, 0.16, 0.08))


static func tulip_petal(b: Bag, at: Vector3, d: Vector3, up: Vector3, s: float, col: Color, open: float, broad: float, segs := 5, cols := 4) -> void:
	var side := d.cross(up).normalized()
	var rows := []
	for i in segs + 1:
		var t := float(i) / segs
		var out := s * (0.4 * sin(minf(t * 1.75, PI * 0.5)) + open * 0.42 * t * t + 0.05 * smoothstep(0.75, 1.0, t))
		var y := s * (1.05 * t - 0.03 * sin(t * PI))
		var width := s * 0.47 * broad
		var row := []
		for j in cols + 1:
			var x := float(j) / cols * 2.0 - 1.0
			var wrap := x * 0.98
			var pos := at + up * y + d * out * cos(wrap * 0.95) * (1.0 - 0.06 * absf(x)) + side * width * sin(wrap) * (0.35 + 0.65 * sin(PI * clampf(t * 0.75 + 0.12, 0.0, 1.0)))
			var nrm := (d * cos(wrap) + side * sin(wrap) - up * (0.5 * cos(t * PI) + 0.0)).normalized()
			var shade := col.darkened(0.3 * (1.0 - t) * (1.0 - t)).lerp(Color(0.95, 0.85, 0.4), 0.45 * maxf(0.0, 1.0 - t * 5.0))
			row.append(b.put(pos, nrm, shade.lightened(0.08 * absf(x)), Vector2(6.0 + float(j) / cols, lerpf(0.12, 1.0, t)), b.sway))
		rows.append(row)
	for i in segs:
		for j in cols:
			b.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1])
			b.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j])


# Five broad petals round a small eye (a bush's blossom, a pansy).
static func blossom(b: Bag, at: Vector3, face: Vector3, s: float, col: Color, throat: Color, n := 5) -> void:
	face = face.normalized()
	var u := face.cross(Vector3.FORWARD if absf(face.z) < 0.9 else Vector3.RIGHT).normalized()
	var w := face.cross(u)
	for i in n:
		var a := TAU * i / n
		var d := u * cos(a) + w * sin(a)
		b.leaf(at + d * s * 0.06 + face * 0.0015 * (i % 2), (d + face * 0.5).normalized(), face, s, s * 0.95, 2, throat, col, 2, 0.55, 0.12, 2)
	b.ball(at + face * s * 0.08, Vector3(s * 0.15, s * 0.1, s * 0.15), Color.WHITE, 6, 2, 7, Color(-1, 0, 0), Basis(u, face, u.cross(face)), 0.3, 1.0)


# ---------------------------------------------------------------- the props (classic_props.gd)

static func daisies(root: Node3D, look := 0) -> void:
	var pick: Array = load("res://scripts/flower_colors.gd").pick("flowers_daisies", look)
	add(root, "daisies" if pick.is_empty() else "daisies=%d" % look, func(b: Bag) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		var green := Color(0.2, 0.42, 0.13)
		for i in 34:      # a rosette of spoon-shaped leaves, the outer ones lying down
			var a := i * 2.4
			var d := Vector3(cos(a), 0, sin(a))
			var r := 0.005 + 0.07 * sqrt(i / 34.0)
			b.sway = 0.3
			b.leaf(d * r, (d * rng.randf_range(0.6, 1.2) + Vector3.UP * rng.randf_range(0.35, 1.1)).normalized(), Vector3.UP, rng.randf_range(0.12, 0.19), rng.randf_range(0.036, 0.05), 0, green.darkened(0.15 * rng.randf()), green.lightened(0.16), 3, rng.randf_range(0.5, 1.2), 0.25)
		for i in 17:
			var a := i * 2.4 + 0.5
			var r := 0.26 * sqrt((i + 0.4) / 17.0)
			var top := Vector3(cos(a) * r, 0.4 * rng.randf_range(0.6, 0.96) - 0.16 * r, sin(a) * r)
			var mid := Vector3(top.x * 0.4, top.y * 0.6, top.z * 0.4) + Vector3(rng.randf_range(-0.015, 0.015), 0, rng.randf_range(-0.015, 0.015))
			b.sway = 0.5
			b.tube([Vector3(cos(a), 0, sin(a)) * 0.03, mid, top], [0.0052, 0.004, 0.0034], green.darkened(0.05), 5, 6, green.lightened(0.1))
			b.sway = 0.5
			if i % 6 == 5:   # a bud
				b.ball(top, Vector3(0.014, 0.018, 0.014), green, 7, 4, 6, Color(0.95, 0.95, 0.88))
				continue
			daisy(b, top, Vector3(cos(a) * r * 1.6 + rng.randf_range(-0.25, 0.25), 1.0, sin(a) * r * 1.6 + rng.randf_range(-0.25, 0.25)), rng.randf_range(0.042, 0.054), Color(0.98, 0.97, 0.93) if pick.is_empty() else pick[0], 15))


static func tulips(root: Node3D, look := 0) -> void:
	var pick: Array = load("res://scripts/flower_colors.gd").pick("flowers_tulips", look)
	add(root, "tulips" if pick.is_empty() else "tulips=%d" % look, func(b: Bag) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 101
		var green := Color(0.23, 0.44, 0.24)
		for i in 15:      # broad leaves, folded down their middles, grey-green, some flopping over
			var a := i * 2.4
			var d := Vector3(cos(a), 0, sin(a))
			b.sway = 0.4
			b.leaf(d * (0.015 + 0.06 * fposmod(i * 0.37, 1.0)), (d * rng.randf_range(0.2, 0.5) + Vector3.UP).normalized(), (-d + Vector3.UP * 0.3).normalized(), rng.randf_range(0.24, 0.36), rng.randf_range(0.06, 0.085), 1, green.darkened(0.2), green.lightened(0.14), 5, -rng.randf_range(0.4, 1.3), 0.55, 2)
		var cols := [Color(0.82, 0.08, 0.1), Color(0.98, 0.72, 0.08), Color(0.9, 0.28, 0.46), Color(0.62, 0.16, 0.46), Color(0.98, 0.45, 0.14)]
		if not pick.is_empty():
			cols = pick
		for i in 11:
			var a := i * 2.4 + 0.9
			var r := 0.2 * sqrt((i + 0.3) / 11.0)
			var top := Vector3(cos(a) * r, rng.randf_range(0.3, 0.405), sin(a) * r)
			b.sway = 0.6
			b.tube([Vector3(cos(a), 0, sin(a)) * 0.03, Vector3(top.x * 0.6, top.y * 0.55, top.z * 0.6), top], [0.0085, 0.007, 0.0065], green.lightened(0.05), 6)
			tulip(b, top, Vector3(cos(a) * r * 0.9, 1.0, sin(a) * r * 0.9), rng.randf_range(0.078, 0.092), cols[i % cols.size()], rng.randf_range(0.0, 0.6)))


# A fern: arching fronds, each with a round stalk and toothed leaflets in pairs, and three young ones still rolled up.
static func fern(root: Node3D) -> void:
	add(root, "fern", func(b: Bag) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 404
		for f in 15:
			var a := TAU * f / 15.0 + rng.randf_range(-0.15, 0.15)
			var d := Vector3(cos(a), 0, sin(a))
			var side := d.cross(Vector3.UP)
			var inner := f % 3 == 0
			var len := rng.randf_range(0.26, 0.34) if inner else rng.randf_range(0.36, 0.43)
			var rise := rng.randf_range(0.44, 0.52) if inner else rng.randf_range(0.28, 0.4)
			var pts := []
			var radii := []
			for k in 11:
				var t := float(k) / 10.0
				pts.append(d * (0.015 + len * t) + Vector3.UP * (rise * sin(t * PI * 0.72) - 0.05 * t * t + 0.01) + side * 0.03 * sin(t * 3.0 + f))
				radii.append(lerpf(0.0055, 0.0012, t))
			var col := Color(0.16, 0.38, 0.1).lerp(Color(0.32, 0.56, 0.18), rng.randf())
			b.sway = 0.5
			b.tube(pts, radii, col.darkened(0.3), 4, 6, col)
			var n := 17
			for k in range(1, n):
				var t := float(k) / n
				var x := t * 10.0
				var p: Vector3 = (pts[int(x)] as Vector3).lerp(pts[mini(int(x) + 1, 10)], x - int(x))
				var dir: Vector3 = ((pts[mini(int(x) + 1, 10)] as Vector3) - (pts[int(x)] as Vector3)).normalized()
				var ll := 0.155 * pow(sin(PI * (0.1 + 0.88 * t)), 0.8) * (1.0 - t * 0.3)
				for s: float in [-1.0, 1.0]:
					var al := (side * s + dir * 0.55 - Vector3.UP * 0.12).normalized()
					b.leaf(p, al, (Vector3.UP + d * 0.3).normalized(), ll, ll * 0.34 + 0.012, 5, col.darkened(0.12), col.lightened(0.12), 1)
			b.leaf(pts[9], ((pts[10] as Vector3) - (pts[9] as Vector3)).normalized(), Vector3.UP, 0.07, 0.03, 5, col, col.lightened(0.2), 1)
		for f in 3:
			var a := f * 2.1 + 0.4
			var base := Vector3(cos(a), 0, sin(a)) * 0.03
			var line := [base, base + Vector3(0, 0.12, 0)]
			var rad := [0.0065, 0.006]
			var c := base + Vector3(cos(a) * 0.028, 0.2 + 0.05 * f, sin(a) * 0.028)
			for k in 14:
				var th := PI - k * 0.62
				var r := 0.034 * (1.0 - k / 15.0)
				line.append(c + Vector3(cos(a) * cos(th) * r, sin(th) * r, sin(a) * cos(th) * r))
				rad.append(lerpf(0.006, 0.0025, k / 13.0))
			b.sway = 0.2
			b.tube(line, rad, Color(0.34, 0.45, 0.16), 5, 6, Color(0.5, 0.62, 0.24)))


# ---------------------------------------------------------------- what grows in the beds (ground_block.gd): one mesh a
# species, drawn as MultiMeshes. The instance's colour is the petals' (their leaves and eyes keep their own).

const BED := ["pansy", "daisy", "tulip", "marigold", "bell", "rose"]   # (rose: Ted, Dec 10, T17)


static func bed_flower(kind: String) -> ArrayMesh:
	return cached("bed_" + kind, func(b: Bag) -> void:
		var h := 1.0      # (about a hand high: the instance scales it)
		b.sway = 1.0
		var lean := Vector3(0.12, 1.0, 0.05)
		var stem := func(top: float) -> void:
			b.tube([Vector3.ZERO, lean * top], [0.035, 0.026], Color.WHITE, 4, 8)
		match kind:
			"tulip":
				stem.call(0.8)
				for i in 3:
					var a := i * 2.1
					b.leaf(Vector3.ZERO, Vector3(cos(a) * 0.35, 1, sin(a) * 0.35), Vector3(-cos(a), 0.3, -sin(a)), 0.75, 0.24, 9, Color.WHITE, Color.WHITE, 2, -0.7)
				tulip(b, lean * 0.78, lean, 0.36, Color(0.95, 0.95, 0.95), 0.25, true)
			"daisy":
				stem.call(0.85)
				for i in 4:
					var a := i * 1.6
					b.leaf(Vector3(0, 0.02, 0), Vector3(cos(a), 0.8, sin(a)), Vector3.UP, 0.5, 0.2, 9, Color.WHITE, Color.WHITE, 1, 0.5)
				var at := lean * 0.86
				for i in 12:
					var a := TAU * i / 12.0
					b.leaf(at + Vector3(cos(a), 0, sin(a)) * 0.04, Vector3(cos(a) + 0.06, 0.22 - 0.25 * cos(a), sin(a)), Vector3(0.25, 1, 0.1), 0.24, 0.1, 2, Color(0.8, 0.8, 0.8), Color.WHITE, 1)
				b.ball(at + Vector3(0, 0.01, 0), Vector3(0.075, 0.06, 0.075), Color.WHITE, 6, 2, 7, Color(-1, 0, 0), Basis(), 0.45, 1.0)
			"marigold":
				stem.call(0.6)
				for i in 5:
					var a := i * 1.26
					b.leaf(lean * (0.1 + 0.09 * i), Vector3(cos(a), 0.5, sin(a)), Vector3.UP, 0.38, 0.17, 9, Color.WHITE, Color.WHITE, 1)
				for ring in 3:
					var n: int = [11, 8, 5][ring]
					for i in n:
						var a := TAU * (i + 0.5 * ring) / n
						var d := Vector3(cos(a), 0.35 + 0.7 * ring, sin(a)).normalized()
						b.leaf(lean * 0.6 + Vector3(0, 0.02 * ring, 0), d, Vector3.UP, 0.25 - 0.045 * ring, 0.15, 2, Color(0.7, 0.7, 0.7), Color(1, 1, 1), 1)
			"rose":   # a bush-rose stem for the beds: a cane, three leaves, a rose of overlapping cupped petals (light: beds hold hundreds)
				stem.call(1.0)
				for i in 3:
					var a := i * 2.3 + 0.4
					var q := lean * (0.3 + 0.2 * i)
					b.leaf(q, Vector3(cos(a), 0.5, sin(a)), Vector3.UP, 0.32 - 0.04 * i, 0.15, 9, Color.WHITE, Color.WHITE, 1, 0.3)
				var top := lean * 1.0
				var up := lean.normalized()
				var f1 := up.cross(Vector3.FORWARD).normalized()
				var f2 := up.cross(f1)
				var rings := [[3, 0.15, 0.2, 0.17], [5, 0.6, 0.27, 0.2], [5, 1.05, 0.3, 0.22]]
				for r in rings.size():
					var ring: Array = rings[r]
					for i in int(ring[0]):
						var a := TAU * (i + 0.37 * r) / float(ring[0]) + 0.3 * r
						var d := f1 * cos(a) + f2 * sin(a)
						var op: float = ring[1]
						var along := (up * cos(op) + d * sin(op)).normalized()
						var out := (-d * cos(op) + up * sin(op)).normalized()
						b.leaf(top + d * 0.012 * r - up * 0.02, along, out, ring[2], ring[3], 2, Color(0.72, 0.72, 0.72), Color(0.97, 0.97, 0.97), 2, -0.2 + 0.35 * r, 0.7 - 0.15 * r)
				for i in 4:   # sepals
					var a := TAU * i / 4.0 + 0.5
					b.leaf(top - up * 0.03, (f1 * cos(a) + f2 * sin(a) - up * 0.4).normalized(), up, 0.12, 0.04, 9, Color.WHITE, Color.WHITE, 1, 0.3)
			"bell":   # a spike of little bells
				b.tube([Vector3.ZERO, Vector3(0.04, 0.6, 0), Vector3(0.1, 1.15, 0.02)], [0.03, 0.022, 0.01], Color.WHITE, 4, 8)
				for i in 4:
					var a := i * 1.6
					b.leaf(Vector3.ZERO, Vector3(cos(a), 1.1, sin(a)), Vector3.UP, 0.55, 0.13, 9, Color.WHITE, Color.WHITE, 2, 0.8)
				for i in 10:
					var t := lerpf(0.38, 1.0, i / 9.0)
					var a := i * 2.4
					var p := Vector3(0.1 * t * t, 1.15 * t, 0.02 * t)
					var d := Vector3(cos(a), -0.1 + 0.5 * t, sin(a)).normalized()
					for k in 3:
						var up := d.cross(Vector3.UP).normalized().rotated(d, TAU * k / 3.0)
						b.leaf(p, (d + up * 0.3).normalized(), up, 0.19 * (1.15 - 0.6 * t), 0.14 * (1.15 - 0.6 * t), 2, Color(0.75, 0.75, 0.75), Color.WHITE, 1)
			_:   # pansy: a low cushion of leaves, broad faces
				for i in 6:
					var a := i * 1.05
					b.leaf(Vector3(0, 0.02, 0), Vector3(cos(a), 0.7, sin(a)), Vector3.UP, 0.5, 0.24, 9, Color.WHITE, Color.WHITE, 1, 0.5)
				for i in 2:
					var a := i * 2.6
					var top := Vector3(cos(a) * 0.17, 0.5 + 0.14 * i, sin(a) * 0.17)
					b.tube([Vector3.ZERO, top], [0.024, 0.02], Color.WHITE, 4, 8)
					var face := Vector3(cos(a) * 0.5, 0.8, sin(a) * 0.5 + 0.4).normalized()
					var fu := face.cross(Vector3.FORWARD).normalized()
					var fw := face.cross(fu)
					for k in 5:
						var pd := fu * cos(TAU * k / 5.0) + fw * sin(TAU * k / 5.0)
						b.leaf(top + face * 0.004 * (k % 2), (pd + face * 0.2).normalized(), face, 0.2, 0.2, 2, Color(0.32, 0.22, 0.4), Color(0.97, 0.97, 0.97), 1)
	)


# A little wild flower lying open (a lawn's): five petals and an eye.
static func wild_flower() -> ArrayMesh:
	return cached("wild", func(b: Bag) -> void:
		for i in 5:
			var a := TAU * i / 5.0
			b.leaf(Vector3.ZERO, Vector3(cos(a), 0.45, sin(a)), Vector3.UP, 1.0, 0.8, 2, Color(0.85, 0.85, 0.85), Color.WHITE, 1)
		b.ball(Vector3(0, 0.1, 0), Vector3(0.22, 0.16, 0.22), Color.WHITE, 5, 2, 7, Color(-1, 0, 0), Basis(), 0.4, 1.0))


# A clipped shrub about 1 in radius: a mass of shoots over a dark heart (two surfaces, the heart classic_props' own).
static func shrub() -> ArrayMesh:
	if not _cache.has("shrub"):
		var CP = load("res://scripts/classic_props.gd")
		var b := Bag.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 8
		b.sway = 1.0
		# (Dec 13, "make sure the leaves are attached... perform this same inspection and update on all greenery":
		# 120 big shoots stood out off the heart like a fringe. Now 300 small ones, each rooted just inside the heart
		# and lying close along it, out a little, and the heart's own drawn leaves are finer.)
		for i in 300:
			var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 1), rng.randf_range(-1, 1)).normalized()
			var tang := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized().rotated(dir, rng.randf() * TAU)
			var t := rng.randf_range(0.65, 1.1)
			b.leaf(dir * rng.randf_range(0.8, 0.9), (tang + dir * rng.randf_range(0.2, 0.5)).normalized(), dir, rng.randf_range(0.28, 0.42), 0.3, 4, Color(t, t, t), Color(t * 1.2, t * 1.25, t), 1)
		var m := b.mesh()
		m.surface_set_material(0, material())
		var heart: ArrayMesh = CP._clumps([[Vector3.ZERO, 0.92]], Color(0.55, 0.6, 0.5), 3, 12, 7)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, heart.surface_get_arrays(0))
		m.surface_set_material(1, CP.clump_mat(0.22, true))
		_cache["shrub"] = m
	return _cache["shrub"]


# The flowering bush's blossom, for a MultiMesh.
static func bush_blossom() -> ArrayMesh:
	return cached("bush_blossom", func(b: Bag) -> void:
		b.sway = 1.2
		blossom(b, Vector3.ZERO, Vector3.UP, 1.0, Color.WHITE, Color(0.85, 0.6, 0.7)))


# A bush's shoot (a card `len` long), for a MultiMesh.
static func shoot(len: float) -> ArrayMesh:
	return cached("shoot_%.2f" % len, func(b: Bag) -> void:
		b.sway = 1.6   # (Ted, Dec 2: greenery that moves in the wind, like the grass)
		b.leaf(Vector3.ZERO, Vector3.UP, Vector3.BACK, len, len, 4, Color(0.9, 0.9, 0.9), Color(1.15, 1.15, 1.05), 1))


# Flowers along a window box `len` long, standing on `at` (its middle).
static func window_box(root: Node3D, at: Vector3, len: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + seed
	var kinds := ["pansy", "marigold", "bell"]
	var cols: Array = [[Color(0.95, 0.35, 0.5), Color(0.96, 0.95, 1.0), Color(0.62, 0.4, 0.9)], [Color(1.0, 0.82, 0.25), Color(0.95, 0.3, 0.2), Color(0.96, 0.95, 1.0)],
			[Color(0.62, 0.4, 0.9), Color(1.0, 0.6, 0.3), Color(0.96, 0.5, 0.65)], [Color(0.9, 0.2, 0.25), Color(1.0, 0.9, 0.5), Color(0.5, 0.5, 0.95)]][seed % 4]
	for k in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = bed_flower(kinds[k])
		mm.instance_count = 9
		var to = load("res://scripts/multi_fill.gd").of(mm)
		for i in 9:
			var x := -len * 0.5 + len * (i * 3 + k + 0.5) / 27.0
			var s := rng.randf_range(0.17, 0.23) * (1.25 if k == 2 else 1.0)
			to.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), at + Vector3(x, 0, rng.randf_range(-0.06, 0.06))))
			to.set_instance_color(i, cols[k])
		to.done()
		var mi := MultiMeshInstance3D.new()
		mi.name = "WindowBox%d" % k
		mi.multimesh = mm
		mi.material_override = material()
		root.add_child(mi)
