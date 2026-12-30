# The pair of horns on the little smoke cloud that bobs up out of the demon's transformation poof (transform_fx.gd).
# Ted, Dec 16: "the horns that it briefly shows are the old, ugly orange, boring style. Can we make those look nicer
# please?" They were two flat red shapes drawn on the cloud's sprite. Now they are real horns, built like the
# Wardrobe's (horn_crowns.gd): swept tubes with growth rings, a twisting keel and a lit shader with its own bump.
# This pair is its own design (glossy obsidian-black, ember veins), the SAME for every demon: it never reads the
# player's outfit or crown, so an angel watching learns nothing about who changed shape (CLAUDE.md, the host is the
# referee). Only the poof's own height and width (the form's size, as before) go in.
#
# One cached mesh per graphics quality (about 400-1,300 triangles for the pair), one small material per poof
# (age, h, w), no particles, no instance uniforms. The shader does all the moving, on the poof's clock:
#   - it rides exactly where the cloud is (transform_fx.gd kind 5: same start, rise, squash-and-pop and push
#     toward the camera), turned to face the camera about the upright so both horns always show;
#   - it is born hot (crimson ember veins with a brighter thread, cooling over ~0.4 s: one slow fade, never a flash) and
#     settles to dark glossy horn;
#   - it burns away with the cloud (a dissolve from the tips, an ember edge along the front).
# Everything stays under the glow threshold (0.95), as the rest of the poof does.
extends RefCounted

static var _shader: Shader
static var _meshes := {}

const SHADER := """
shader_type spatial;
render_mode skip_vertex_transform, cull_back;

uniform float age = 0.0;
uniform float h = 1.1;
uniform float w = 1.0;

varying vec3 lp;
varying float vlt;
varying float vfade;

float eout(float x) { x = clamp(x, 0.0, 1.0); return 1.0 - (1.0 - x) * (1.0 - x) * (1.0 - x); }
float pop(float x) { x = clamp(x, 0.0, 1.0) - 1.0; return 1.0 + 2.9 * x * x * x + 1.9 * x * x; }
uint ih(uint x) {
	x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u;
	return x;
}
float h3(ivec3 p) {
	return float(ih(uint(p.x) * 1597u ^ ih(uint(p.y) * 3571u ^ ih(uint(p.z) * 2909u + 11u))) & 65535u) / 65535.0;
}
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + ivec3(1, 0, 0)), f.x), mix(h3(i + ivec3(0, 1, 0)), h3(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + ivec3(0, 0, 1)), h3(i + ivec3(1, 0, 1)), f.x), mix(h3(i + ivec3(0, 1, 1)), h3(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lp = VERTEX;
	// the cloud's own timing and place (transform_fx.gd, kind 5)
	float hs = sqrt(h / 1.1);
	float lt = clamp((age - 0.16) / 0.84, 0.0, 1.0);
	float e = eout(lt);
	vec3 c = vec3(0.0, h * 0.88 + 0.16 * hs + 0.45 * e * hs, 0.0);
	float size = w * hs * 0.85 * pop(lt * 2.6);
	vec3 mv = (MODELVIEW_MATRIX * vec4(c, 1.0)).xyz;
	// turned to face the camera about the world's upright (seen from any side, both horns show)
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 fw = -mv - up * dot(-mv, up);
	fw = length(fw) > 0.0001 ? normalize(fw) : vec3(0.0, 0.0, 1.0);
	vec3 rt = cross(up, fw);
	mv.z += 0.3 * w;   // (in front of the body, with the cloud)
	VERTEX = mv + (rt * VERTEX.x + up * VERTEX.y + fw * VERTEX.z) * 0.5 * size;
	NORMAL = normalize(rt * NORMAL.x + up * NORMAL.y + fw * NORMAL.z);
	vlt = lt;
	vfade = 1.0 - smoothstep(0.5, 0.97, lt);
	if (lt <= 0.0 || vfade <= 0.001) {
		VERTEX = vec3(0.0, 0.0, 1000.0);   // not yet / gone: behind the camera, nothing to draw
	}
}

void fragment() {
	float u = UV.y;
	// burning away: from the tips down and in patches, an ember line along the front
	float n = n3(lp * 9.0) * 0.6 + n3(lp * 26.0) * 0.4;
	float front = vfade * 1.25 - 0.1 + 0.35 * (1.0 - u) * (1.0 - vfade);
	if (n > front) {
		discard;
	}
	float burn = (1.0 - smoothstep(0.0, 0.07, front - n)) * step(vfade, 0.999);
	float heat = 1.0 - smoothstep(0.0, 0.42, vlt);   // born hot, cooling (one slow fade)

	float rings = 8.0;
	float ring = 0.5 + 0.5 * cos(6.28318 * u * rings);
	float ridge = pow(ring, 6.0) * (1.0 - smoothstep(0.78, 0.95, u));
	float groove = smoothstep(0.3, 0.0, ring) * (1.0 - smoothstep(0.8, 0.95, u));
	float g = n3(lp * 40.0);
	float g2 = n3(lp * 70.0);
	float fine = 0.5 + 0.5 * sin(u * 150.0 + g * 5.0);
	// ember veins running up with the twist, wavering, thinning out toward the tip
	float sv = fract(UV.x * 3.0 - u * 1.4 + 0.05 * sin(u * 37.0 + g * 6.0));
	float vein = 1.0 - smoothstep(0.0, 0.028 + 0.022 * (1.0 - u), abs(sv - 0.5));
	float core = 1.0 - smoothstep(0.0, 0.012, abs(sv - 0.5));   // (the hottest thread down a vein's middle)
	vein *= 1.0 - smoothstep(0.55, 0.92, u);
	float crack = 1.0 - smoothstep(0.0, 0.06, abs(n3(lp * vec3(18.0, 50.0, 18.0) + vec3(0.0, u * 7.0, 0.0)) - 0.5));
	crack *= smoothstep(0.5, 0.65, n3(lp * 11.0 + 3.0)) * (1.0 - smoothstep(0.6, 0.9, u));

	// colours as seen, made linear at the end: plum-black horn, smoky crests, a deep oxblood tip
	vec3 base = mix(vec3(0.07, 0.045, 0.06), vec3(0.13, 0.08, 0.10), g);
	vec3 col = mix(base, vec3(0.32, 0.22, 0.25), ridge * 0.55);
	col *= (1.0 - groove * 0.45) * (0.88 + 0.12 * fine) * (0.8 + 0.2 * g2);
	col = mix(col, vec3(0.20, 0.035, 0.03), smoothstep(0.6, 1.0, u) * 0.8);
	col = mix(col, vec3(0.16, 0.03, 0.02), max(vein, crack) * 0.85);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.32, 0.16, ridge) + 0.2 * groove;
	SPECULAR = 0.6;
	CLEARCOAT = 0.7;
	CLEARCOAT_ROUGHNESS = 0.12;

	// light of its own: the veins smoulder (hot at first, a low ember after), the root glows from the cloud's embers
	// below while hot (a brighter thread down each vein at first), and the burning edge glows as it goes
	vec3 ember = pow(vec3(0.95, 0.16, 0.04), vec3(2.2));   // deep crimson ember, not orange
	vec3 hot = pow(vec3(1.0, 0.42, 0.12), vec3(2.2));
	float veins = max(vein, crack * 0.7) * (0.25 + 0.6 * heat);
	float root = (1.0 - smoothstep(0.0, 0.22, u)) * (0.04 + 0.16 * heat);
	vec3 emit = ember * veins * 0.9 + hot * core * heat * 0.5 * (1.0 - smoothstep(0.5, 0.9, u)) + ember * root * 0.6;
	emit += mix(ember, hot, 0.4) * burn * 0.85;
	EMISSION = emit;

	// bump: growth rings, grooves, veins and cracks given relief, worked out on screen from the height (as horn_crowns)
	// (no fine noise in the relief: at game distance it glittered)
	float height = fine * 0.0008 - groove * 0.005 - max(vein, crack) * 0.003;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
"""


static func shader() -> Shader:
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
	return _shader


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader()
	return m


# The horns as a node for a poof: `mat` is its own material (transform_fx.gd sets age, h, w on it).
static func make(mat: ShaderMaterial, quality := 1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "PoofHorns"
	mi.mesh = mesh(quality)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ---- the shape ----
# Built in the cloud sprite's units (transform_fx.gd: q, -1..1 across the cloud's square; the shader scales by half
# the cloud's size), x to the right, y up, z toward the camera. The cloud's puff is a disc of radius ~0.56 round
# (0, -0.22): each root sits inside it, behind its plane, so the horn comes out of the smoke.

# right-hand horn's centre line: out from the cloud's shoulder, sweeping out and up, the tip hooking in and a little
# forward (a classic devil horn, in proportion to the cloud)
static func _path(u: float) -> Vector3:
	var t := clampf((u - 0.55) / 0.45, 0.0, 1.0)
	return Vector3(0.19 + 0.26 * sin(u * PI * 0.8) - 0.15 * t * t,
			0.0 + 0.9 * u - 0.06 * u * u * u,
			-0.17 + 0.05 * u + 0.12 * t * t)


static func _radius(u: float) -> float:
	return 0.125 * pow(1.0 - u, 0.85) + 0.005


static func mesh(quality := 1) -> ArrayMesh:
	var q := clampi(quality, 0, 2)
	if _meshes.has(q):
		return _meshes[q]
	var segs: int = [12, 18, 24][q]
	var sides: int = [8, 10, 12][q]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:
		_horn(st, segs, sides, side)
	st.generate_normals()
	var m := st.commit()
	_meshes[q] = m
	return m


# One horn into `st` (side -1 is the left one, mirrored): rings of `sides` round the centre line, a keel twisting
# 0.6 of a turn, growth ridges, a point at the tip, the root closed (it is inside the smoke, but cheap to be sure).
static func _horn(st: SurfaceTool, segs: int, sides: int, side: float) -> void:
	var pts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tan0 := (_path(0.01) - _path(0.0)).normalized()
	var nrm := (Vector3.BACK - tan0 * Vector3.BACK.dot(tan0)).normalized()
	var last_c := Vector3.ZERO
	var last_t := Vector3.UP
	for i in segs + 1:
		var u := float(i) / segs
		var c := _path(u)
		var tg := (_path(minf(u + 0.01, 1.0)) - _path(maxf(u - 0.01, 0.0))).normalized()
		nrm = (nrm - tg * nrm.dot(tg)).normalized()
		var bin := tg.cross(nrm)
		var rad := _radius(u)
		var ridge := 1.0 + 0.09 * pow(0.5 + 0.5 * cos(TAU * u * 8.0), 6.0) * (1.0 - smoothstep(0.78, 0.95, u))
		var tw := u * TAU * 0.6
		last_c = c
		last_t = tg
		for j in sides + 1:
			var ph := TAU * j / sides
			var shape := 1.0 - 0.1 * cos(2.0 * (ph - tw)) + 0.16 * pow(maxf(cos(ph - tw), 0.0), 6.0)
			shape *= 1.0 + 0.03 * sin(ph * 3.0 + u * 21.0)
			pts.append(c + (nrm * cos(ph) + bin * sin(ph)) * rad * ridge * shape)
			uvs.append(Vector2(float(j) / sides, u))
	var ring := sides + 1
	var tri := func(a: int, b: int, c: int) -> void:
		var ids := [a, b, c] if side > 0.0 else [a, c, b]
		for k in ids:
			var p: Vector3 = pts[k]
			st.set_uv(uvs[k])
			st.add_vertex(Vector3(p.x * side, p.y, p.z))
	for i in segs:
		for j in sides:
			var a := i * ring + j
			tri.call(a, a + ring, a + 1)
			tri.call(a + 1, a + ring, a + ring + 1)
	# the point
	pts.append(last_c + last_t * 0.025)
	uvs.append(Vector2(0.5, 1.0))
	var tip := pts.size() - 1
	for j in sides:
		tri.call(segs * ring + j, tip, segs * ring + j + 1)
	# the root
	pts.append(_path(0.0) - tan0 * 0.02)
	uvs.append(Vector2(0.5, 0.0))
	var root := pts.size() - 1
	for j in sides:
		tri.call(j, j + 1, root)
