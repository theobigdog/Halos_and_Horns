# Shader text for worn masonry, pasted into the stone, brick and concrete shaders (Ted, Dec 1, on the new walls: "I
# don't think any cracks would naturally have a smooth curved shape... Scrapes and gashes are good too"). Those first
# cracks were the level lines of a smooth noise, so they curled. These run in straight pieces with hard corners:
# the borders between scattered cells, most of them left out, their edges nibbled.
#
#   st_crack(p, scale, keep)  0..1: in a crack. p in metres, scale = cells per metre, keep = share of borders drawn
#   st_gash(p)                x 0..1: in a scrape, y: which side of it catches the light (for height)
extends RefCounted

const LIB := """
vec2 st_h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
float st_crack(vec2 p, float scale, float keep, float wid) {
	p *= scale;
	// (small sharp kinks: a saw-tooth, never a curve)
	p += 0.05 * (abs(fract(p.yx * 3.1 + 0.2) - 0.5) - 0.25) + 0.022 * (abs(fract(p.yx * 8.7) - 0.5) - 0.25);
	vec2 n = floor(p);
	vec2 f = fract(p);
	vec2 mr = vec2(0.0);
	vec2 mg = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + 0.12 + 0.76 * st_h2(n + g) - f;   // (kept off the cell's edges: nearer, and the 3 x 3 search misses borders and leaves specks)
			float d = dot(r, r);
			if (d < md) { md = d; mr = r; mg = g; }
		}
	}
	float best = 8.0;
	vec2 me = st_h2(n + mg + 7.7);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 r = g + 0.12 + 0.76 * st_h2(n + g) - f;
			vec2 dr = r - mr;
			if (dot(dr, dr) > 0.00001) {
				vec2 he = st_h2(n + g + 7.7);
				if (fract((me.x + he.x) * 3.7) < keep) {
					float d = dot(0.5 * (mr + r), normalize(dr));
					// (it thins out toward the ends of each piece)
					float along = abs(dot(0.5 * (mr + r), vec2(-dr.y, dr.x)) / length(dr));
					best = min(best, max(d, 0.0) + max(0.0, along - 0.55) * 0.12);
				}
			}
		}
	}
	float w = wid * scale;
	return 1.0 - smoothstep(w * 0.35, w, best);
}
vec2 st_gash(vec2 p) {
	vec2 n = floor(p / 0.55);
	vec2 h = st_h2(n + 3.3);
	vec2 k = st_h2(n + 91.7);
	if (h.x > 0.3) { return vec2(0.0); }
	vec2 c = (n + 0.3 + 0.4 * st_h2(n + 17.0)) * 0.55;
	float a = (k.x - 0.5) * 1.5 + (k.y > 0.5 ? 0.6 : -0.6);
	vec2 d = p - c;
	d = vec2(d.x * cos(a) + d.y * sin(a), -d.x * sin(a) + d.y * cos(a));
	float l = 0.05 + 0.09 * h.y;
	float row = floor(d.y / 0.022 + 0.5);
	if (abs(row) > 1.0) { return vec2(0.0); }
	float y = d.y - row * 0.022 + 0.004 * (fract(d.x * 23.0) - 0.5);
	float taper = 1.0 - smoothstep(0.35, 1.0, abs(d.x + row * 0.03) / (l * (1.0 - 0.3 * abs(row))));
	float w = 0.0065 * taper;
	return vec2((1.0 - smoothstep(w * 0.6, w + 0.0008, abs(y))) * step(0.02, taper), sign(y));
}
"""
