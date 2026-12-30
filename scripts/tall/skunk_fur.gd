# The Skunk Diva's fur (Dec 17 rebuild, to the owner's picture): one look for every furry part of her, so the head, the
# body, the legs, the tail and the hair locks all match. Black fur with a cool blue-grey sheen, and soft cream fur where
# a part asks for it (her muzzle, chest, belly, inner thighs, the tail's stripes).
#
# Two ways to use it:
#   - SF.material(): a ready ShaderMaterial for plain fur meshes (the body, legs, head shell). The fur lies DOWN her
#     body and out along her arms (body_flow in the shader).
#   - SF.FUR_GLSL: the helper functions, pasted into another shader (the head's, the tail's) that has its own flow or
#     other parts. It defines `skunk_fur(p, n, flow, cream, fluff, out h, out rough)` -> colour as seen (not linear),
#     plus the lattice noise n3(), g1(), aa3() and bump().
# Vertex data the material reads (a K.Bag mesh): CUSTOM0.xyz the rest position (Bag.commit writes it), CUSTOM1.xyz the
# rest normal (with_rest_normals adds it: VERTEX and NORMAL are already skinned in a shader), COLOR.r how cream (0
# black .. 1 cream), COLOR.g how fluffy (0 sleek, short .. 1 long, shaggy).
# Colours are written as seen and turned linear once at the end. Integer-hash noise (never the sin hash).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const BLACK := "#423f4b"
const BLACK_DARK := "#17161c"
const BLACK_TIP := "#8e93a9"
const SHEEN := "#8f9bc0"
const CREAM := "#eee4cf"
const CREAM_DARK := "#bfae90"
const CREAM_TIP := "#fffaf0"


# The fur material for plain fur meshes (cached).
static func material() -> ShaderMaterial:
	return K.material("skunk_fur", "shader_type spatial;\nrender_mode diffuse_burley;\n" + UNIFORMS + FUR_GLSL + BODY_SHADER,
			params())


# The colour uniforms every shader using FUR_GLSL needs (paste UNIFORMS in, give it these).
static func params() -> Dictionary:
	return {"fur_col": Color(BLACK), "fur_dark_col": Color(BLACK_DARK), "fur_tip_col": Color(BLACK_TIP),
		"sheen_col": Color(SHEEN), "cream_col": Color(CREAM), "cream_dark_col": Color(CREAM_DARK),
		"cream_tip_col": Color(CREAM_TIP)}


# The mesh with its rest normals in CUSTOM1 (for the fur's lie, which must not swim as she moves).
static func with_rest_normals(m: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var c1 := PackedFloat32Array()
		c1.resize(nrm.size() * 4)
		for i in nrm.size():
			c1[i * 4] = nrm[i].x
			c1[i * 4 + 1] = nrm[i].y
			c1[i * 4 + 2] = nrm[i].z
			c1[i * 4 + 3] = 1.0
		arr[Mesh.ARRAY_CUSTOM1] = c1
		var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


const UNIFORMS := """
uniform vec3 fur_col; uniform vec3 fur_dark_col; uniform vec3 fur_tip_col; uniform vec3 sheen_col;
uniform vec3 cream_col; uniform vec3 cream_dark_col; uniform vec3 cream_tip_col;
"""

const FUR_GLSL := """
// ---- integer-hash lattice noise
uint sk_ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float sk_h3(vec3 p) {
	ivec3 c = ivec3(floor(p));
	uint h = sk_ih(uint(c.x) ^ sk_ih(uint(c.y) ^ sk_ih(uint(c.z) + 2654435769u)));
	return float(h & 16777215u) / 16777215.0;
}
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(sk_h3(i), sk_h3(i + vec3(1, 0, 0)), f.x), mix(sk_h3(i + vec3(0, 1, 0)), sk_h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(sk_h3(i + vec3(0, 0, 1)), sk_h3(i + vec3(1, 0, 1)), f.x), mix(sk_h3(i + vec3(0, 1, 1)), sk_h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// fades detail finer than a pixel to its average (no shimmer)
float aa3(float v, vec3 q) { vec3 w = fwidth(q); return mix(v, 0.5, smoothstep(0.35, 1.0, max(w.x, max(w.y, w.z)))); }
float g1(float x, float s) { return exp(-(x / s) * (x / s)); }
// a screen-space bump from a height
vec3 bump(vec3 N, vec3 V, float h) {
	vec3 dpx = dFdx(V);
	vec3 dpy = dFdy(V);
	vec3 r1 = cross(dpy, N);
	vec3 r2 = cross(N, dpx);
	float det = dot(dpx, r1);
	vec3 gv = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * N - gv);
}

// Fur at rest position p (model units), rest normal n, lying along `flow`; cream 0 black .. 1 cream; fluff 0 sleek ..
// 1 shaggy. Returns its colour as seen; h its height (for bump), rough its roughness.
vec3 skunk_fur(vec3 p, vec3 n, vec3 flow, float cream, float fluff, out float h, out float rough) {
	vec3 f = flow - n * dot(flow, n);
	if (dot(f, f) < 1e-5) { f = cross(n, vec3(0.0, 0.0, 1.0)); }
	f = normalize(f);
	float along = dot(p, f);
	// (the depth into her (along the rest normal) is squeezed out of the noise too: on a curved front, the chest, the
	// noise's 3D grid crossing the surface drew wavy contour bands like wood grain)
	float deep = dot(p, n) * 0.88;
	p -= n * deep;
	// (Dec 17 retune: the old clumps were short, round and high-contrast and read as scales on the belly. Now: fine
	// strands drawn long along the lie, in two sizes, over soft long clumps that only gently shade them; the clumps grow
	// and gain contrast where the fur is fluffy. No banding along the lie.)
	float s1 = mix(48.0, 26.0, fluff);                 // clumps across the lie
	float s2 = mix(330.0, 210.0, fluff);               // strands across the lie
	vec3 q1 = p * s1 + f * along * (s1 * mix(0.2, 0.14, fluff) - s1);
	vec3 q2 = p * s2 + f * along * (s2 * 0.06 - s2);
	vec3 q3 = p * (s2 * 1.9) + f * along * (s2 * 1.9 * 0.05 - s2 * 1.9);
	float clump = aa3(n3(q1 + vec3(1.3, 0.0, 0.0)), q1 * 1.6);
	float strand = aa3(n3(q2 + vec3(4.1, 7.0, 0.0)), q2 * 1.4);
	float fine = aa3(n3(q3 + vec3(2.7, 5.0, 9.0)), q3 * 1.4);
	float s = strand * 0.6 + fine * 0.4;
	float k = mix(0.4, 0.6, fluff);                    // how much the clumps show
	float hgt = mix(s, clump, k);
	h = (s * 0.7 + clump * 0.3 * fluff) * mix(0.0006, 0.0024, fluff);
	// (round 6, Ted: "the entire body should have the same texture as her white belly, which actually looks like fur".
	// The black is now drawn the way the cream is, from the same strands: a floor and lighter streaks, the strands'
	// tips catching the light; before, its strands ran between two near-blacks and the fur barely showed)
	// (dark fur needs more contrast than cream for its strands to show as much: a lower floor, brighter tips; the
	// black is the picture's deep charcoal (round 7: lifted so its streaks read as the belly's do), its strand tips a
	// cool grey)
	vec3 bk = mix(fur_dark_col, fur_col, 0.35 + 0.65 * smoothstep(0.12, 0.62, hgt));
	bk = mix(bk, fur_tip_col, smoothstep(0.58, 0.95, s) * 0.6);
	vec3 cr = mix(cream_dark_col, cream_col, 0.45 + 0.55 * smoothstep(0.12, 0.62, hgt));
	cr = mix(cr, cream_tip_col, smoothstep(0.58, 0.95, s) * 0.45);
	// a furry, broken edge between black and cream (strands of each reaching into the other)
	float e = cream + (n3(p * vec3(120.0) + f * along * -100.0) - 0.5) * 0.75 * cream * (1.0 - cream) * 4.0;
	e += (s - 0.5) * 0.5 * cream * (1.0 - cream) * 4.0;
	float c = smoothstep(0.35, 0.65, e);
	rough = mix(mix(0.7, 0.78, fluff), 0.84, c);
	return mix(bk, cr, c);
}
"""

const BODY_SHADER := """
varying vec3 rp;
varying vec3 rn;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	rn = CUSTOM1.xyz;
	vcol = COLOR;
}

// Which way her fur lies at rest: down her trunk and legs, out along her arms.
vec3 body_flow(vec3 p) {
	vec3 f = vec3(0.0, -1.0, 0.0);
	float ax = abs(p.x);
	if (p.y > 1.45 && ax > 0.2) {
		f = mix(f, vec3(sign(p.x), -0.25, 0.0), smoothstep(0.2, 0.3, ax));
	}
	return normalize(f);
}

void fragment() {
	vec3 n = normalize(rn);
	float h;
	float r;
	vec3 c = skunk_fur(rp, n, body_flow(rp), vcol.r, vcol.g, h, r);
	NORMAL = bump(NORMAL, VERTEX, h);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = r;
	SPECULAR = 0.26;
	// a cool sheen at the grazing edges (glossy black fur: soft, not a latex shine), caught by the strands, so the
	// fur still shows where the sheen is strongest (round 6: an even sheen made her arms and sides look like latex)
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float st = clamp(h / mix(0.0006, 0.0024, vcol.g), 0.0, 1.0);
	ALBEDO += pow(sheen_col, vec3(2.2)) * fres * 0.16 * (1.0 - vcol.r) * mix(0.15, 1.6, st * st);
}
"""
