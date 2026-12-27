# Trunks, stumps, logs and dead wood for refined_trees.gd (Ted, Dec 6: the cut trees' "rings garbage, roots sad, flat
# texture; dead trees look geometric"; and one fallen log drew nothing at its cut ends). One shader for all of it, the
# kind of surface by the vertex colour's ALPHA:
#   1     living bark: a photographed furrowed bark (SDXL on the 4090, assets/textures/trees/), lichen and moss on it
#   0.5   dead wood: the bark mostly gone, silver-grey wood with long drying checks, a few patches of bark left
#   0     a sawn end: growth rings round an off-centre pith (wide and narrow years, dark late wood), heartwood and
#         sapwood, the bark's rim, radial checks, faint saw marks, greyed with age
# UV is in metres (round the trunk, along it); a cut end's UV is metres from its middle in its own plane, UV2 =
# (seed, 0 at the middle .. 1 at the rim).
#
#   trunk(st, pts, radii, col, seed, sides, flare)  a tapering tube along pts; flare > 0 swells the foot into
#                                                    buttresses (lobes) as a real trunk meets the ground
#   cap(st, centre, normal, rim_pts, col, seed)      a sawn end across a trunk's last ring
#   roots(st, at, r, seed, n)                        surface roots: arched, tapering, diving into the ground
extends RefCounted

const MossGL = preload("res://scripts/moss_glsl.gd")   # (Dec 14: fuzzy moss)
const BARK_TEX := "res://assets/textures/trees/bark.png"
const DEAD_TEX := "res://assets/textures/trees/deadwood.png"

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D bark_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dead_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float has_tex = 0.0;
// Condition (note #25, Dec 18; as refined_village_a.gd's): 0 as it is; -1 pristine (no lichen, moss, checks or
// weathering, a waxed finish); +1 decrepit (charred in patches, crazed, rot greying, soot, open checks)
uniform float cond = 0.0;
varying vec3 lp;
varying vec3 wn;
""" + MossGL.LIB + """
void vertex() {
	lp = VERTEX;
	wn = NORMAL;
}
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.5 + vn(p * 2.03 + 7.1) * 0.3 + vn(p * 4.1 + 3.3) * 0.2; }
// decay (cond > 0, refined_village_a.gd): char in patches, crazed into blocks
float char_of(vec2 qs) { return smoothstep(0.6, 0.7, vn(qs * 0.55 + 40.0) * 0.75 + vn(qs * 3.0 + 41.0) * 0.25); }
vec3 charred(vec2 qs, float fine) {
	vec2 g = qs * vec2(11.0, 7.0);
	vec2 f = fract(g + vec2(0.5 * floor(g.y), 0.0));
	float seam = 1.0 - smoothstep(0.0, 0.1, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	return vec3(0.06, 0.055, 0.05) * (0.7 + 0.6 * fine) * (1.0 - 0.6 * seam) + vec3(0.05, 0.05, 0.055) * (1.0 - seam) * h21(floor(g) + 2.0);
}
// the furrowed bark, as a height 0..1 (1 the ridges): the picture if there is one, else ridges and plates in maths
float bark_h(vec2 uv) {
	if (has_tex > 0.5) {
		return texture(bark_tex, vec2(uv.x / 0.55, uv.y / 0.9)).r;
	}
	float x = uv.x * 9.0 + (fbm(vec2(uv.x * 2.0, uv.y * 0.9)) - 0.5) * 3.0;
	float ridge = 1.0 - abs(fract(x) - 0.5) * 2.0;
	float plate = step(0.82, vn(vec2(floor(x), uv.y * 2.6)));
	return clamp(smoothstep(0.15, 0.85, ridge) * (1.0 - 0.6 * plate * step(0.4, fract(uv.y * 2.6))), 0.0, 1.0);
}
// the same blotches at a place in the tree itself (a limb carries on what the trunk it grows from has)
float blot(vec3 p) { return (fbm(p.xy + p.z * vec2(0.7, 0.2)) + fbm(p.zy + 5.3 - p.x * vec2(0.6, 0.1))) * 0.5; }
float dead_h(vec2 uv) {
	if (has_tex > 0.5) {
		return texture(dead_tex, vec2(uv.x / 0.5, uv.y / 1.2)).r;
	}
	float g = vn(vec2(uv.x * 60.0, uv.y * 3.0)) * 0.6 + vn(vec2(uv.x * 160.0, uv.y * 8.0)) * 0.4;
	return g;
}
void fragment() {
	vec3 tint = COLOR.rgb;
	float kind = COLOR.a;
	float px = max(fwidth(UV.x), fwidth(UV.y));
	vec3 col;
	float height = 0.0;
	float rough = 0.9;
	float cav = 0.0;                            // 1 down in a furrow or a check
	float pr = max(-cond, 0.0);                 // pristine (heaven)
	float dc = max(cond, 0.0);                  // decrepit (hell)
	float keep = 1.0 - step(cond, -0.01);       // 0 in heaven: no weather at all
	if (kind > 0.75) {
		float b = bark_h(UV);
		float deep = 1.0 - b;
		col = tint * (0.45 + 0.75 * b) * (0.9 + 0.2 * vn(UV * 3.0));
		col = mix(col, col * vec3(0.75, 0.72, 0.7), smoothstep(0.55, 0.9, deep));
		// lichen on the ridges, grey-green; moss low down and in the cracks on the shady side
		float lich = smoothstep(0.62, 0.78, fbm(UV * 4.0 + 11.0)) * smoothstep(0.35, 0.7, b) * keep;
		col = mix(col, vec3(0.56, 0.6, 0.5) * (0.85 + 0.3 * vn(UV * 40.0)), lich * 0.75);
		float moss = smoothstep(0.62, 0.8, fbm(UV * 2.5 + 3.0) + 0.25 * smoothstep(0.5, 0.0, lp.y)) * smoothstep(0.9, 0.05, lp.y) * keep;
		float mzh;   // (Dec 14: fuzzy, moss_glsl.gd)
		vec4 mzf = moss_fuzz(UV, moss, px, vec3(0.16, 0.22, 0.08), vec3(0.26, 0.33, 0.12), mzh);
		col = mix(col, mzf.rgb, mzf.a * (0.3 + 0.45 * deep));
		height = b * 0.018 + mzh * 0.6;
		cav = smoothstep(0.55, 1.0, deep) * 0.7;
	} else if (kind > 0.3) {
		float g = dead_h(UV);
		col = tint * (0.62 + 0.55 * g);
		// long checks down the grain
		float ck = smoothstep(0.035 + 0.03 * dc, 0.0, abs(vn(vec2(UV.x * 18.0, UV.y * 0.7)) - 0.5)) * step(0.45 - 0.25 * dc, vn(vec2(UV.x * 18.0 + 5.0, UV.y * 1.3))) * keep;
		col *= 1.0 - 0.6 * ck * (1.0 - smoothstep(0.004, 0.012, px));
		// what is left of the bark, in patches
		float bk = smoothstep(0.6, 0.66, fbm(UV * 1.6 + 2.0));
		if (UV2.y > 1.5) {   // (finish2_b16.gd's limbs: by the place, or every limb began with a dark ring)
			bk = smoothstep(0.575, 0.605, blot(lp * vec3(3.2, 1.5, 3.2) + 2.0) + (vn(UV * vec2(34.0, 9.0)) - 0.5) * 0.07);
		}
		bk *= 1.0 - step(cond, -0.01) * step(-0.8, cond);   // (the Clean look, -0.6: peeled clean)
		float b = bark_h(UV);
		col = mix(col, vec3(0.24, 0.19, 0.15) * (0.5 + 0.7 * b), bk);
		float lich = smoothstep(0.66, 0.8, UV2.y > 1.5 ? blot(lp * 7.0 + 17.0) + (vn(UV * 60.0) - 0.5) * 0.16 : fbm(UV * 5.0 + 17.0)) * keep;
		col = mix(col, vec3(0.62, 0.66, 0.52), lich * 0.6);
		height = g * 0.006 - ck * 0.006 + bk * b * 0.012;
		cav = ck;
		rough = mix(0.85, 0.5, pr);
	} else {
		// the cut end: UV metres from the middle; UV2.y 0 middle .. 1 rim
		float seed = UV2.x;
		float edge = UV2.y;
		vec2 pith = (vec2(h21(vec2(seed, 1.0)), h21(vec2(seed, 2.0))) - 0.5) * 0.07;
		vec2 d = UV - pith;
		float a = atan(d.y, d.x);
		float r = length(d) * (1.0 + 0.05 * (vn(vec2(a * 2.0, seed)) - 0.5)) ;
		// years of different widths: a ring index that runs at a varying pace
		float pace = 1.0 / mix(0.0035, 0.009, vn(vec2(r * 14.0, seed * 3.0)));
		float yr = r * pace + vn(vec2(r * 40.0, seed)) * 0.6;
		float ringf = fract(yr);
		float late = smoothstep(0.72, 0.95, ringf) * (1.0 - smoothstep(0.96, 1.0, ringf));
		late *= 1.0 - smoothstep(0.25, 0.6, px * pace);          // (rings closer than a pixel fade to their average)
		vec3 sap = tint * vec3(1.06, 1.0, 0.9);
		vec3 heart = tint * vec3(0.78, 0.62, 0.48);
		col = mix(heart, sap, smoothstep(0.55, 0.72, edge));
		col = mix(col, col * vec3(0.66, 0.55, 0.45), late * 0.75 + 0.12 * (1.0 - smoothstep(0.25, 0.6, px * pace)));
		// radial checks from the rim inward, and a few from the pith
		float ca = a * 3.0 / 6.2832 + 0.5;
		float cell = floor(ca * 4.0 + seed * 7.0);
		float aim = (h21(vec2(cell, seed)) - 0.5) * 0.6;
		float dang = abs(fract(ca * 4.0 + seed * 7.0) - 0.5 - aim * 0.3) / 4.0 * 6.2832 / 3.0 * length(d);
		float reach = mix(0.35, 0.95, h21(vec2(cell, seed + 4.0)));
		float chk = (1.0 - smoothstep(0.0006, 0.0025 + px * 0.5, dang)) * smoothstep(1.0 - reach, 1.0, edge) * step(0.35, h21(vec2(cell, seed + 9.0))) * keep;
		col *= 1.0 - 0.7 * chk;
		// saw marks: faint straight bands across
		col *= 0.95 + 0.05 * sin(dot(UV, vec2(0.8, 0.6)) * 900.0) * (1.0 - smoothstep(0.0005, 0.002, px));
		// greyed with weather, darker in the middle where rain sits
		float age = h21(vec2(seed, 7.0));
		col = mix(col, vec3(0.5, 0.48, 0.45) * (0.8 + 0.4 * vn(UV * 20.0)), (0.15 + 0.45 * age * smoothstep(0.2, 0.9, edge + 0.3 * vn(UV * 6.0))) * keep);
		// the cambium (a thin light line) and the bark round the rim
		float cam = smoothstep(0.885, 0.9, edge) * (1.0 - smoothstep(0.9, 0.915, edge));
		col = mix(col, tint * 1.15, cam * 0.6);
		float rim = smoothstep(0.905, 0.925, edge);
		col = mix(col, vec3(0.2, 0.15, 0.11) * (0.7 + 0.6 * vn(vec2(a * 30.0, edge * 40.0))), rim);
		height = -chk * 0.004 + late * 0.0006;
		rough = mix(0.8, 0.5, pr);
	}
	if (cond > 0.0) {
		// hell: rot greying the wood, char in patches crazed into blocks
		float lum = dot(col, vec3(0.33));
		col = mix(col, vec3(0.42, 0.4, 0.37) * (0.6 + 1.2 * lum), 0.35 * cond);
		col = mix(col, charred(UV * vec2(1.0, 0.6), vn(UV * 40.0)), char_of(UV * vec2(1.0, 0.5) + 7.0) * 0.85 * cond);
		height -= char_of(UV * vec2(1.0, 0.5) + 7.0) * 0.003 * cond;
	}
	float spec = mix(0.25, 0.45, pr);
	float metal = 0.0;
#ifdef LOOK
	lk_wear(lk_lp, lk_ln, lk_at, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, cav, px, col, height, rough, spec, metal);   // (moss, soot, ice, blood: look_layer.gd)
#endif
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	grad *= min(1.0, abs(det) * 0.6 / max(length(grad), 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.006, 0.03, px)));
}
"""

static var _mat: ShaderMaterial
static var first_ring := []   # (the first ring of the last trunk() made: for a cap at its start)


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		if ResourceLoader.exists(BARK_TEX) and ResourceLoader.exists(DEAD_TEX):
			_mat.set_shader_parameter("bark_tex", load(BARK_TEX))
			_mat.set_shader_parameter("dead_tex", load(DEAD_TEX))
			_mat.set_shader_parameter("has_tex", 1.0)
	return _mat


static func _hash(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


# A tapering tube along pts (radii per point), `sides` round, bark (alpha 1) or dead wood (alpha 0.5) by col.a.
# flare > 0: the first ~0.6 m swells into `lobes` buttresses. Returns the last ring's points (for a cap).
static func trunk(st: SurfaceTool, pts: Array, radii: Array, col: Color, seed: float, sides := 10, flare := 0.0, lobes := 5, wobble := 0.08, cut_n := Vector3.ZERO) -> Array:
	var n := pts.size()
	var side := Vector3.RIGHT
	var rings := []
	var frames := []
	var run := 0.0
	var runs := []
	for i in n:
		var t: Vector3
		if i == 0:
			t = ((pts[1] as Vector3) - pts[0]).normalized()
		elif i == n - 1:
			t = ((pts[i] as Vector3) - pts[i - 1]).normalized()
		else:
			t = ((pts[i + 1] as Vector3) - pts[i - 1]).normalized()
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
		var up := t.cross(side)
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		runs.append(run)
		frames.append([side, up, t])
		var ring := []
		var hgt: float = (pts[i] as Vector3).y - (pts[0] as Vector3).y
		var sw := flare * clampf(1.0 - hgt / 0.7, 0.0, 1.0)
		sw = sw * sw
		for j in sides + 1:
			var a := TAU * j / sides
			var lobe := pow(maxf(0.0, cos(a * lobes + seed * 3.0)), 3.0)
			var w := 1.0 + wobble * (_hash(seed + i * 1.3, j % sides) - 0.5) + sw * (0.35 + 1.4 * lobe)
			var r: float = float(radii[i]) * w
			ring.append([pts[i] + (side * cos(a) + up * sin(a)) * r, side * cos(a) + up * sin(a), a * float(radii[i])])
		rings.append(ring)
	if cut_n != Vector3.ZERO:
		# (a slanted saw cut: the last ring slides along the trunk onto the plane through its centre facing cut_n)
		var ax: Vector3 = frames[n - 1][2]
		for e: Array in rings[n - 1]:
			var p: Vector3 = e[0]
			e[0] = p + ax * ((pts[n - 1] as Vector3) - p).dot(cut_n) / ax.dot(cut_n)
	for i in n - 1:
		for j in sides:
			var q := [rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1]]
			var uv := [Vector2(TAU * j / sides * float(radii[0]), runs[i]), Vector2(TAU * j / sides * float(radii[0]), runs[i + 1]),
					Vector2(TAU * (j + 1) / sides * float(radii[0]), runs[i + 1]), Vector2(TAU * (j + 1) / sides * float(radii[0]), runs[i])]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(col)
				st.set_normal(q[k][1])
				st.set_uv(uv[k])
				st.set_uv2(Vector2(seed, 1.0))
				st.add_vertex(q[k][0])
	var last := []
	first_ring = []
	for j in sides:
		last.append(rings[n - 1][j][0])
		first_ring.append(rings[0][j][0])
	return last


# A sawn end over a ring of points round `centre`, facing `nrm`.
static func cap(st: SurfaceTool, centre: Vector3, nrm: Vector3, rim: Array, col: Color, seed: float) -> void:
	nrm = nrm.normalized()
	var u := (rim[0] as Vector3) - centre
	u = (u - nrm * u.dot(nrm)).normalized()
	var v := nrm.cross(u)
	var c := Color(col.r, col.g, col.b, 0.0)
	var m := rim.size()
	for j in m:
		var a: Vector3 = rim[j]
		var b: Vector3 = rim[(j + 1) % m]
		var tri := [[centre, 0.0], [a, 1.0], [b, 1.0]]
		if (a - centre).cross(b - centre).dot(nrm) > 0.0:
			tri = [[centre, 0.0], [b, 1.0], [a, 1.0]]
		for e: Array in tri:
			var p: Vector3 = e[0]
			st.set_color(c)
			st.set_normal(nrm)
			st.set_uv(Vector2((p - centre).dot(u), (p - centre).dot(v)))
			st.set_uv2(Vector2(seed, e[1]))
			st.add_vertex(p)


# Surface roots round a trunk foot of radius r at `at`: each leaves the trunk a little above the ground, arches out
# and down, and dives in, thinning to nothing.
static func roots(st: SurfaceTool, at: Vector3, r: float, seed: float, n := 6, col := Color(0.33, 0.25, 0.18, 1.0), reach := 2.6) -> void:
	for k in n:
		var a := TAU * (k + 0.35 * _hash(seed, k)) / n
		var d := Vector3(cos(a), 0, sin(a))
		var ln := r * reach * (0.7 + 0.6 * _hash(seed + 3.0, k))
		var thick := r * (0.42 + 0.2 * _hash(seed + 5.0, k))
		var bend := Vector3(-d.z, 0, d.x) * ln * 0.25 * (_hash(seed + 7.0, k) - 0.5)
		var pts := []
		var radii := []
		for s in 8:
			var f := s / 7.0
			# (out of the trunk's flank, a hump where it leaves the foot, then down into the ground)
			var y := r * 0.75 * pow(1.0 - f, 2.2) + thick * 0.55 * (1.0 - f) - thick * 0.35 * f
			pts.append(at + d * (r * 0.2 + ln * f) + bend * f * f + Vector3(0, y, 0))
			radii.append(thick * (1.0 - f * 0.8))
		trunk(st, pts, radii, col, seed + k * 1.7, 7, 0.0, 1, 0.12)
