# The skeletons' glowing bits, drawn alike (Ted, Dec 2: "orange rectangles... supposed to be something with more
# definition"): white-hot in the middle, the colour round it, dark red at the rim, fire moving in it and a few
# flecks of crust. Most of these bits are boxes from -0.5 to 0.5 (the rune strokes, sigils, cracks): the rim is
# measured in the box's own space; anything round gets its rim from how far it turns away from you.
#   vec3 ember(vec3 ec, vec3 ep, vec3 nrm, vec3 view)  -> the glow (EMISSION); ALBEDO = a share of it
extends RefCounted

const GLSL := """
float em_h(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float em_n(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(em_h(i), em_h(i + vec3(1, 0, 0)), f.x), mix(em_h(i + vec3(0, 1, 0)), em_h(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(em_h(i + vec3(0, 0, 1)), em_h(i + vec3(1, 0, 1)), f.x), mix(em_h(i + vec3(0, 1, 1)), em_h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 ember(vec3 ec, vec3 ep, vec3 nrm, vec3 view) {
	float boxd = clamp((0.5 - max(abs(ep.x), abs(ep.y))) * 3.5, 0.0, 1.0);
	float fres = clamp(dot(nrm, view), 0.0, 1.0);
	float k = boxd * (0.3 + 0.7 * fres);
	float fl = em_n(ep * 9.0 + vec3(0.0, -TIME * 1.4, TIME * 0.5)) * 0.65 + em_n(ep * 23.0 + vec3(TIME * 0.9)) * 0.35;
	vec3 hot = mix(ec, vec3(1.0, 0.93, 0.7), 0.7);
	vec3 e = mix(ec * vec3(0.5, 0.18, 0.12), ec, smoothstep(0.05, 0.55, k + (fl - 0.5) * 0.3));
	e = mix(e, hot, smoothstep(0.6, 0.98, k + (fl - 0.5) * 0.35));
	float crust = smoothstep(0.7, 0.8, em_n(ep * 31.0 + 4.0)) * (1.0 - smoothstep(0.7, 0.95, k));
	return e * (1.0 - 0.75 * crust) * (0.82 + 0.18 * sin(TIME * 2.4 + ep.x * 3.0 + ep.y * 2.0));
}
"""
