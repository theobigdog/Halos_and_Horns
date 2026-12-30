# The Road Captain's tailpipes (Dec 30): two chrome pipes burnt by their own heat, clamped to a forged plate across his back
# beside the wings' hubs, cut slantwise and open to the front, with real little flames in them. They hang on the chest bone
# with his upper body (road_captain.gd add), so they come with his wings on whoever wears it. (Not under the "Wings" node:
# wing_motion.gd beats whatever is in there.)
#   - The pipes bend forward over his shoulders (BEND), between them and the wings: on a hard beat the arm bones swing up
#     close behind them (0.5 cm at the nearest, measured over every move).
#   - The flames are one mesh of small cards, turned to the camera and moved in an unshaded shader (no particles, no light);
#     each tongue fades in and out over half a second or more and there are always several out of step, so the whole never
#     pulses. Kept tiny in the mesh and grown in the shader. road_captain_flames.gd leans them back as he moves.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Mt = preload("res://scripts/tall/road_captain_metal.gd")
const Flames = preload("res://scripts/tall/road_captain_flames.gd")

# (model space at rest, his left one: where it comes out of the plate, and its mouth)
const FOOT := Vector3(0.120, 1.772, -0.186)
const MOUTH := Vector3(0.262, 2.050, -0.068)
const BEND := 0.027            # how far its middle comes forward of the straight line between them
const PIPE_R := 0.032
const TONGUES := 9

static var _cache := {}


static func hang(sk: Skeleton3D) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = "chest"
	att.name = "PipesMount"
	sk.add_child(att)
	var n := Node3D.new()
	n.name = "Pipes"
	n.transform = K.space("chest")
	att.add_child(n)
	var mi := MeshInstance3D.new()
	mi.name = "Steel"
	mi.mesh = _mesh()
	mi.material_override = K.material("road_captain_pipes", SHADER.replace("$METAL", Mt.GLSL), {"mouth": MOUTH, "foot": FOOT})
	n.add_child(mi)
	var f := Flames.new()
	f.name = "Flames"
	f.mesh = _flame_mesh()
	f.material_override = K.material("road_captain_flames", FLAME_SHADER, {"mouth": MOUTH, "along": (MOUTH - FOOT).normalized()})
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.custom_aabb = AABB(Vector3(-0.75, 1.6, -0.8), Vector3(1.5, 1.0, 1.3))
	n.add_child(f)


# How far forward of the straight line it runs there (t: 0 at its foot, 1 at its mouth).
static func bend(t: float) -> float:
	return BEND * smoothstep(0.02, 0.40, t) * (1.0 - smoothstep(0.42, 1.0, t))


# COLOR: r 0 the inside, g 0 dark steel (the plate, the hubs), b how deep in a corner (1 open).
static func _mesh() -> ArrayMesh:
	if _cache.has("steel"):
		return _cache["steel"]
	var b := K.Bag.new()
	b.use(["chest"])
	var back := Vector3(0, 0, -1)
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(FOOT.x * side, FOOT.y, FOOT.z)
		var mouth := Vector3(MOUTH.x * side, MOUTH.y, MOUTH.z)
		var n := (mouth - foot).normalized()
		var L := foot.distance_to(mouth)
		var r := PIPE_R
		b.paint(Color(1, 1, 1, 1), 0.0)
		var from: int = b.v.size()
		# (up the outside, over a rolled rim, down the inside)
		Mt.disc(b, foot, n, [[r, -0.01], [r, L * 0.10, 1], [r, L * 0.17], [r * 1.2, L * 0.19], [r * 1.2, L * 0.265], [r, L * 0.285], [r, L * 0.38, 1], [r, L * 0.47, 1], [r, L * 0.58, 1], [r, L * 0.70, 1], [r, L * 0.83, 1],
				[r * 1.02, L * 0.955], [r * 1.11, L * 0.982], [r, L], [r * 0.88, L * 0.99]], 14)
		b.paint(Color(0, 1, 1, 1), 0.0)
		Mt.disc(b, foot, n, [[r * 0.88, L * 0.99], [r * 0.82, L * 0.86], [0.0, L * 0.70]], 14)
		# (the end cut slantwise, open to the front: the glow inside shows)
		for i in range(from, b.v.size()):
			var p: Vector3 = b.v[i]
			var t := (p - foot).dot(n) / L
			var off := p - (foot + n * n.dot(p - foot))
			b.v[i] = p - n * (off.z * 0.8 + off.x * side * 0.3) * smoothstep(0.62, 0.97, t) + Vector3(0, 0, bend(t))
		b.paint(Color(1, 1, 1, 1), 0.0)
		var x := n.cross(Vector3.FORWARD).normalized()
		var y := n.cross(x)
		for k in 4:
			var a := TAU * (k + 0.5) / 4.0
			var d := x * cos(a) + y * sin(a)
			Mt.bolt(b, foot + n * L * 0.228 + d * r * 1.18 + Vector3(0, 0, bend(0.228)), d, 0.0052)
		# the hub the wing's arm turns in
		b.paint(Color(1, 0, 1, 1), 0.0)
		var hub := Vector3(0.118 * side, 1.752, -0.170)
		Mt.disc(b, hub, back, [[0.057, -0.012], [0.058, 0.014], [0.052, 0.020], [0.045, 0.020], [0.043, 0.030], [0.0, 0.031]], 16)
		for k in 6:
			var a := TAU * (k + 0.5) / 6.0
			Mt.bolt(b, hub + Vector3(cos(a), sin(a), 0) * 0.0505 + back * 0.020, back, 0.0050)
	# the plate: a forged shield with a raised rim, a brushed floor, and a turned cover with five bolts in its middle
	var rim := []
	for i in 28:
		var a := TAU * i / 28.0
		var c := cos(a)
		var s := sin(a)
		var x := signf(c) * pow(absf(c), 0.62)
		rim.append(Vector2(x * 0.158, signf(s) * pow(absf(s), 0.7) * (0.040 + 0.020 * (1.0 - absf(x)) + (0.014 * (1.0 - absf(x)) if s < 0.0 else 0.0))))
	var rows := [[1.0, 0.0, -0.128, 1.0], [1.0, 0.0, -0.172, 1.0], [1.0, 0.004, -0.178, 1.0], [1.0, 0.011, -0.178, 1.0], [1.0, 0.014, -0.172, 0.5]]
	var pts := []
	for e: Array in rows:
		var row := []
		for q: Vector2 in rim:
			var l := q.length()
			var p: Vector2 = q * (1.0 - float(e[1]) / maxf(l, 0.03))
			row.append(Vector3(p.x, 1.750 + p.y, e[2]))
		pts.append(row)
	for k in rows.size() - 1:
		b.group()
		var base: int = b.v.size()
		for h in 2:
			b.paint(Color(1, 0, rows[k + h][3], 1), 0.0)
			for p: Vector3 in pts[k + h]:
				b.add(p)
		for j in 28:
			var j2 := (j + 1) % 28
			var p: Vector3 = b.v[base + j]
			var o := Vector3(p.x * 0.3, p.y - 1.750, 0.0) if k == 0 else (Vector3(p.x * 0.3, p.y - 1.750, -0.06) if k == 1 else (back if k == 2 else Vector3(-p.x * 0.3, 1.750 - p.y, -0.03)))
			b.tri(base + j, base + j2, base + 28 + j2, o)
			b.tri(base + j, base + 28 + j2, base + 28 + j, o)
	b.group()
	b.paint(Color(1, 0, 0.9, 1), 0.0)
	var m0: int = b.add(Vector3(0, 1.750, -0.172))
	b.paint(Color(1, 0, 0.5, 1), 0.0)
	var b0: int = b.v.size()
	for p: Vector3 in pts[rows.size() - 1]:
		b.add(p)
	for i in 28:
		b.tri(m0, b0 + i, b0 + (i + 1) % 28, back)
	b.paint(Color(1, 0, 1, 1), 0.0)
	var mid := Vector3(0, 1.747, -0.171)
	Mt.disc(b, mid, back, [[0.042, 0.0], [0.042, 0.011], [0.037, 0.016], [0.024, 0.016], [0.022, 0.010], [0.013, 0.010], [0.012, 0.019], [0.0, 0.021]], 18)
	for k in 5:
		var a := TAU * k / 5.0 + PI * 0.5
		Mt.bolt(b, mid + Vector3(cos(a), sin(a), 0) * 0.0305 + back * 0.0155, back, 0.0042)
	_cache["steel"] = b.commit_rigid()
	return _cache["steel"]


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 mouth;
uniform vec3 foot;
varying vec3 rp;
varying vec4 vc;
$METAL
void vertex() { rp = CUSTOM0.xyz; vc = COLOR; }
void fragment() {
	vec3 n = munit(NORMAL, vec3(0.0, 0.0, 1.0));
	bool plate = vc.g < 0.5;
	float g = mn3(rp * 70.0);
	// the plate is brushed along its length: fine lines, no blotches; the pipes are polished, a little uneven
	float brush = mn3(vec3(rp.x * 22.0, rp.y * 620.0, rp.z * 620.0));
	brush = mix(brush, 0.5, smoothstep(0.0012, 0.0035, length(fwidth(rp))));
	n = plate ? munit(n + vec3(0.0, (brush - 0.5) * 0.16, 0.0), n) : munit(n + (vec3(g, mn3(rp * 50.0 + 5.0), mn3(rp * 40.0 + 9.0)) - 0.5) * 0.06, n);
	vec3 rr = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float s = seen(rr) * (0.88 + 0.16 * g) + 0.05;
	vec3 q = vec3(abs(rp.x), rp.yz);
	vec3 ax = normalize(mouth - foot);
	float t = dot(q - foot, ax) / length(mouth - foot) + (mn3(rp * 38.0) - 0.5) * 0.08 + (q.z - mix(foot.z, mouth.z, 0.9)) * 0.5;
	vec3 c = mix(vec3(0.08, 0.08, 0.09), vec3(0.96, 0.96, 0.95), clamp(s, 0.0, 1.0));
	vec3 em = vec3(0.0);
	if (plate) {
		s = mix(s, 0.42, 0.35) * (0.86 + 0.28 * brush);
		c = mix(vec3(0.055, 0.053, 0.054), vec3(0.66, 0.645, 0.63), clamp(s, 0.0, 1.0)) * mix(0.42, 1.0, vc.b);
		// a little brown in the corners, as on the wings
		float old = smoothstep(0.50, 0.85, mn3(rp * 26.0 + 2.0) * 0.6 + 0.55 * (1.0 - vc.b));
		c = mix(c, c * vec3(1.15, 0.78, 0.56), 0.75 * old);
	} else if (vc.r < 0.5) {
		// down inside: glowing, slowly breathing
		c = vec3(0.10, 0.05, 0.03);
		em = vec3(1.3, 0.30, 0.03) * (0.80 + 0.12 * sin(TIME * 1.3 + sign(rp.x)) + 0.25 * (g - 0.5));
	} else {
		// chrome burnt by the heat: straw, then purple, then blue, soot at the lip
		vec3 tint = mix(vec3(1.0), vec3(1.0, 0.80, 0.52), smoothstep(0.36, 0.55, t));
		tint = mix(tint, vec3(0.80, 0.50, 0.52), smoothstep(0.55, 0.70, t));
		tint = mix(tint, vec3(0.42, 0.50, 0.76), smoothstep(0.68, 0.80, t));
		tint = mix(tint, vec3(0.36, 0.29, 0.26), smoothstep(0.80, 0.93, t));
		c *= tint;
		em = vec3(0.9, 0.15, 0.012) * smoothstep(0.90, 1.06, t) * 0.30;
	}
	vec3 lin = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	ALBEDO = lin * 0.62;
	ROUGHNESS = 0.3;
	SPECULAR = 0.5;
	EMISSION = lin * 0.38 + em;
}
"""


# ---------------- the flames ----------------

# One small card a tongue (and one for the glow over each mouth, one for the fire down inside). VERTEX where it starts, UV
# its corner -1..1, UV2 its phase and its own number, COLOR: r another number, g what it is (0 tongue, 0.5 glow, 1 inside),
# b which pipe (0 his right, 1 his left).
static func _flame_mesh() -> ArrayMesh:
	if _cache.has("flames"):
		return _cache["flames"]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for side in 2:
		var at := Vector3(MOUTH.x * (1.0 if side == 1 else -1.0), MOUTH.y, MOUTH.z)
		for j in TONGUES + 2:
			var kind := 1.0 if j == 0 else (0.5 if j == 1 else 0.0)      # (the inside first, the tongues over it)
			var i := j - 2
			var base := v.size()
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				v.append(at + Vector3(q.x, q.y, 0.0) * 0.004)
				uv.append(q)
				uv2.append(Vector2((i + 0.2 + 0.6 * K.hash1(i * 3.1 + side * 7.7 + 0.4)) / TONGUES, K.hash1(i * 5.3 + side * 2.9 + 1.7)))
				col.append(Color(K.hash1(i * 9.7 + side * 4.1 + 2.3), kind, float(side), 1.0))
			idx.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var nrm := PackedVector3Array()
	nrm.resize(v.size())
	nrm.fill(Vector3.BACK)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache["flames"] = m
	return m


const FLAME_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 mouth;
uniform vec3 along;
uniform vec3 wind = vec3(0.0);   // where they are blown (road_captain_flames.gd), length 0..1
varying vec2 uvv;
varying vec4 md;                 // age, this life's number, kind, how much shows
varying float vsz;

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float hf(float cy, float s) { return float(ih(uint(int(cy) + 7919) ^ ih(uint(int(s * 65536.0)) + 2654435769u)) & 16777215u) / 16777215.0; }
float h3(vec3 p) { ivec3 c = ivec3(floor(p)); return float(ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 374761393u))) & 16777215u) / 16777215.0; }
float vnoise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
// fire by its heat: 0 a dull red .. 1 pale yellow
vec3 fire(float k) {
	vec3 c = mix(vec3(0.16, 0.012, 0.003), vec3(0.95, 0.10, 0.008), smoothstep(0.0, 0.35, k));
	c = mix(c, vec3(1.9, 0.52, 0.05), smoothstep(0.3, 0.68, k));
	return mix(c, vec3(2.3, 1.45, 0.50), smoothstep(0.7, 1.05, k));
}

void vertex() {
	float s1 = UV2.x; float s2 = UV2.y; float s3 = COLOR.r;
	float side = COLOR.b > 0.5 ? 1.0 : -1.0;
	vec3 m = vec3(mouth.x * side, mouth.yz);
	vec3 d = vec3(along.x * side, along.yz);
	vec3 pc; vec3 up = d;
	float sz; vec2 asp = vec2(1.0);
	float age = 0.0; float rnd = s3; float fade;
	float blow = length(wind);
	if (COLOR.g < 0.25) {
		// a small tongue leaving the pipe
		float P = mix(1.5, 2.1, s2);
		float t = TIME / P + s1; float cy = floor(t); age = fract(t); rnd = hf(cy, s3);
		vec3 across = normalize(cross(d, vec3(0.0, 0.0, 1.0)));
		float far = (0.028 + 0.15 * age) / 0.78;
		// (up the pipe's own way, then up; laid over by the wind the further it has come)
		up = normalize(d + vec3(0.0, 0.55 * age, 0.0) + wind * (0.35 + 1.5 * age));
		pc = m + d * 0.03 + up * (far - 0.03) + across * (rnd - 0.5) * 0.064 * (0.3 + age) + vec3(0.0, 0.0, 1.0) * (hf(cy, s3 + 0.4) - 0.5) * 0.038;
		sz = mix(0.147, 0.198, age) * mix(0.8, 1.15, hf(cy, s3 + 0.2)) * (1.0 - 0.12 * blow);
		asp = vec2(0.52 - 0.07 * blow, 1.0 + 0.12 * blow);
		fade = smoothstep(0.0, 0.36, age) * (1.0 - smoothstep(0.46, 1.0, age)) * 0.70;
	} else if (COLOR.g < 0.75) {
		// the glow over the mouth
		pc = m + d * 0.038 + wind * 0.03;
		sz = 0.32;
		fade = 0.26 + 0.03 * sin(TIME * 1.2 + s1 * 20.0 + side);
	} else {
		// the fire down inside
		pc = m - d * 0.012;
		sz = 0.062;
		fade = 0.85 + 0.06 * sin(TIME * 1.05 + side * 1.4);
	}
	vec3 vm = (MODELVIEW_MATRIX * vec4(pc, 1.0)).xyz;
	float s = sz * length(MODEL_MATRIX[1].xyz);
	float dist = max(-vm.z, 0.05);
	fade *= 1.0 - smoothstep(40.0, 60.0, dist);
	vec3 upv = (MODELVIEW_MATRIX * vec4(up, 0.0)).xyz;
	// (coming at the camera it is drawn shorter)
	float flat_on = clamp(length(upv.xy) / max(length(upv), 1e-5), 0.0, 1.0);
	asp.y = mix(min(asp.x, asp.y), asp.y, flat_on);
	vec2 u2 = length(upv.xy) > 1e-4 ? normalize(upv.xy) : vec2(0.0, 1.0);
	vec2 r2 = vec2(u2.y, -u2.x);
	uvv = UV;
	VERTEX = vm + vec3((r2 * UV.x * asp.x + u2 * UV.y * asp.y) * s * 0.5, 0.0);
	vsz = s * max(asp.x, asp.y);
	md = vec4(age, rnd, COLOR.g, fade);
}

void fragment() {
	vec2 p = uvv;
	float age = md.x; float rnd = md.y;
	float r2 = dot(p, p);
	float a; vec3 col;
	if (md.z < 0.25) {
		float y = (p.y + 0.92) / 1.84;
		float n1 = vnoise(vec3(p.x * 1.6 + rnd * 13.0, p.y * 1.4 - TIME * 1.7, rnd * 5.0));
		float n2 = vnoise(vec3(p.x * 3.6 - rnd * 7.0, p.y * 3.0 - TIME * 2.6, 2.0 + rnd * 3.0));
		float x = p.x * 1.4 + (n1 - 0.5) * 0.8 * y;
		float w = 0.8 * pow(max(sin(3.14159 * pow(clamp(y, 0.0, 1.0), 0.6)), 0.0), 0.8);
		float v = 1.0 - abs(x) / max(w, 0.02) - (n2 - 0.35) * 1.1 * y - age * 0.25;
		float h = v * 0.75 + (1.0 - y) * 0.42 - age * 0.45 + (n2 - 0.5) * 0.15;
		a = smoothstep(0.0, 0.42, v) * 0.9;
		col = fire(clamp(h * 0.85 + 0.12, 0.0, 0.92));
	} else if (md.z < 0.75) {
		a = exp(-r2 * 5.0) * 0.5;
		col = vec3(1.25, 0.36, 0.05);
	} else {
		a = 1.0 - smoothstep(0.25, 0.95, sqrt(r2));
		col = mix(vec3(1.5, 0.42, 0.04), vec3(2.0, 1.15, 0.34), exp(-r2 * 4.0));
	}
	a *= 1.0 - smoothstep(0.86, 1.0, max(abs(p.x), abs(p.y)));
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	a *= clamp((VERTEX.z - sv.z / sv.w) / max(0.3 * vsz, 0.01) + (md.z > 0.75 ? 0.8 : 0.0), 0.0, 1.0);
	a = clamp(a * md.w, 0.0, 1.0);
	if (a < 0.002) { discard; }
	ALBEDO = col;
	ALPHA = a;
}
"""
