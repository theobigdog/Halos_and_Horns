# Shader text for fuzzy moss, pasted into every structure shader that grows moss (Ted, Dec 14: "the moss needs more
# fuzzy texture. That should include the mossy texture everywhere (all structures)"). Before this each shader mixed a
# flat green in where a smooth noise said so: a soft-edged stain. Now:
#   - the edge frays: the cover is pushed through a threshold by tuft and fibre noise, so it ends in tufts and loose
#     fibres (a slight fringe past the old line), not a smooth gradient;
#   - inside, soft clumps (~1-2 cm, warped noise), lit on top and a little darker between, fine strands
#     streaked through them and a few bright tips;
#   - a little height, so the bump catches the light: moss stands proud of the stone.
# Every fine part fades to its average before it is smaller than a couple of pixels (no sparkle or crawl in a low sun:
# refined_masonry.gd's rule), and far off it is the same soft cover as before.
#
#   vec4 moss_fuzz(vec2 q, float cover, float px, vec3 dark, vec3 light, out float mh)
#       q      where, in metres (any 2D projection the shader already uses)
#       cover  how much moss the shader wanted here, 0..1 (its own mask, BEFORE its strength)
#       px     metres per pixel at q (max(fwidth(q.x), fwidth(q.y)))
#       dark, light  the moss's two colours as the shader wrote them (as seen, not linear)
#     returns rgb = the moss colour there, a = how much of it covers (mix the shader's colour toward rgb by a * strength);
#     mh = its height in metres (add `mh * strength` to the shader's height, where it has one)
#   vec2 moss_q(vec3 p, vec3 n): a 2D place on things with no flat projection of their own (the axis its face looks along most)
# Names start mz_ so they never meet a shader's own.
extends RefCounted

const LIB := """
float mz_h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float mz_n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mz_h(i), mz_h(i + vec2(1.0, 0.0)), f.x), mix(mz_h(i + vec2(0.0, 1.0)), mz_h(i + vec2(1.0, 1.0)), f.x), f.y);
}
// where on a curved or many-sided thing: its position seen along whichever axis its face looks most (p, n: model space)
vec2 moss_q(vec3 p, vec3 n) {
	vec3 a = abs(n);
	return a.y > max(a.x, a.z) + 0.002 ? p.xz : (a.x > a.z + 0.002 ? p.zy : p.xy);
}
vec4 moss_fuzz(vec2 q, float cover, float px, vec3 dark, vec3 light, out float mh) {
	float kf = 1.0 - smoothstep(0.0008, 0.0025, px);   // strands (2-3 mm)
	float kt = 1.0 - smoothstep(0.0025, 0.008, px);    // clumps (~1-2 cm)
	float ke = 1.0 - smoothstep(0.008, 0.03, px);      // the frayed edge (4 cm lumps)
	// strands run every which way in little patches: stretched noise, turned by a slow noise; two crossing lots
	float a = mz_n(q * 9.0) * 6.2832;
	vec2 fq = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
	float fib = mz_n(vec2(fq.x * 520.0, fq.y * 90.0));
	float fib2 = mz_n(vec2(fq.y * 300.0 + 4.0, fq.x * 70.0));
	float strands = max(fib, fib2);
	// soft clumps (warped noise: no round cells, which read as bubble wrap on the first try)
	vec2 w = vec2(mz_n(q * 13.0 + 1.3), mz_n(q * 13.0 + 8.1)) - 0.5;
	vec2 qw = q + w * 0.05;
	float tuft = mz_n(qw * 55.0) * 0.65 + mz_n(qw * 130.0 + 3.0) * 0.35;
	float lump = mz_n(q * 22.0 + 5.0);
	// the edge: frayed by lumps, clumps and strands, so it ends in wisps, not a smooth gradient
	// (a soft ramp, and the big lumps only a little: thresholding hard made camouflage patches at a few metres)
	float ks = 1.0 - smoothstep(0.003, 0.006, px);     // specks (~1 cm)
	float spk = mz_n(qw * 90.0 + 11.0);
	float e = cover + ((lump - 0.5) * 0.2 * ke + (tuft - 0.5) * 0.3 * kt + (spk - 0.5) * 0.35 * ks + (strands - 0.55) * 0.45 * kf);
	float cov = mix(cover, smoothstep(0.3, 0.62, e), ke * 0.8);
	// colour: clumps lit on top and a little darker between, strands streaked through with the odd bright tip,
	// the fringe (newest growth) a little lighter
	float tv = mix(0.55, tuft, kt);
	vec3 col = mix(dark, light, clamp(0.15 + 0.7 * tv + 0.3 * (strands - 0.5) * kf, 0.0, 1.0));
	col *= mix(1.0, 0.82 + 0.3 * tv, kt);
	col = mix(col, light * vec3(1.12, 1.1, 0.8), smoothstep(0.75, 0.95, fib) * 0.35 * kf * tv);
	col = mix(col, light * 1.05, (1.0 - smoothstep(0.0, 0.5, cover)) * 0.3 * ke);
	mh = cov * (0.0015 + 0.003 * tv * kt + 0.0012 * strands * kf);
	return vec4(col, cov);
}
"""
