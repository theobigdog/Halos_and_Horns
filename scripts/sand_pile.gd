# A pile of sand (Dec 11, a map builder's note: "Make a pile of sand structure please. It should be resizable.").
# A "building" kind (HollowBuildings.SANDPILES), placed, turned and resized ("size", a scale per axis) like the trees:
#   a heap of fine sand tipped off a truck, about 5 x 3.7 m and 0.95 m high at size 1: a soft ridge with a second,
#   lower crest, flanks near the angle of repose, a toe that flares out (one side slumped into a lobe with a rounded
#   snout), two scoops dug out of the flanks with their spoil heaped below, two trails of footprints, wind ripples on
#   the flatter parts, streaks where grains ran down, a damp darker band round the foot and glinting grains in sun.
# Looks ("look" 0..3, Creative's "Colors 1..4"): play sand (the sandbox's own colour, sandbox_props.gd SAND), pale
#   beach sand, red desert sand, grey builder's sand.
# It reads the same at any size: the shader measures grains, ripples, footprints and the damp band in METRES (the
#   pile's own scale taken from MODEL_MATRIX), so a big pile has more ripples, not bigger ones, and footprints stay
#   foot-sized. No instance uniforms, no particles; colours written as seen, turned linear once in the shader.
# Collision: one trimesh following the mound (a coarser copy of the same surface), so you walk up it; the flanks
#   are at most ~37 degrees at size 1 (the player's floor limit is 50).
extends RefCounted

const KINDS := {"sand_pile": "Sand pile (resizable)"}
const LOOKS := ["Play sand", "Beach sand", "Red desert sand", "Builder's sand"]
const COLOURS := [Vector3(0.88, 0.77, 0.55), Vector3(0.93, 0.88, 0.77), Vector3(0.83, 0.56, 0.36), Vector3(0.62, 0.6, 0.56)]

const A := 2.3          # half-length along x (before the footprint's wobble)
const B := 1.8          # half-width along z
const H := 0.95         # the summit's height
const NA := 72          # around
const NR := 26          # rings out from the summit
const LOBE_AT := -0.6   # the slumped side (angle from +x toward +z)
const SINK := 0.04      # the skirt tucks this far into the ground

# [x, z, radius, depth] scoops; the spoil goes RADIUS * 1.3 further out, downhill
const SCOOPS := [[-1.05, 0.7, 0.3, 0.13], [1.2, 0.52, 0.22, 0.08]]
# [x, z, sigma^2, height] lumps that make the heap irregular (fade to nothing at the toe)
const LUMPS := [[-0.8, 0.15, 0.4, 0.15], [0.55, -0.35, 0.18, 0.04], [-0.3, -0.6, 0.2, 0.035],
		[1.0, 0.1, 0.25, 0.04]]

static var _mats := {}
static var _mesh: ArrayMesh
static var _faces: PackedVector3Array


static func size(_kind := "sand_pile") -> Vector3:
	var bb := mesh().get_aabb()
	return Vector3(bb.size.x, H + 0.02, bb.size.z)


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, COLOURS.size() - 1)
	var root := Node3D.new()
	root.name = "SandPile"
	var mi := MeshInstance3D.new()
	mi.name = "Sand"
	mi.mesh = mesh()
	mi.material_override = material(look)
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces())
	cs.shape = sh
	body.add_child(cs)
	root.add_child(body)
	return root


# ---------------------------------------------------------------- the shape

static func _rf(th: float) -> float:   # the footprint's wobble, and the slumped lobe
	return 1.0 + 0.05 * sin(2.0 * th + 0.7) + 0.035 * sin(3.0 * th + 2.1) + 0.02 * sin(5.0 * th + 0.4) + 0.2 * _lobe(th)


static func _lobe(th: float) -> float:
	var d := wrapf(th - LOBE_AT, -PI, PI)
	return exp(-(d / 0.55) * (d / 0.55))


static func _prof(t: float) -> float:   # a cone with a rounded crest and a concave, flaring toe
	var r := 0.3
	var tr := (sqrt(t * t + r * r) - r) / (sqrt(1.0 + r * r) - r)
	return pow(maxf(1.0 - tr, 0.0), 1.15)   # (1.5 drew a long flat brim: a flying saucer)


# [point, dug] at angle th, t out from the summit (1 = the toe)
static func _at(th: float, t: float) -> Array:
	var rf := _rf(th)
	var x := A * cos(th) * rf * t
	var z := B * sin(th) * rf * t
	var y := H * _prof(minf(t, 1.0))
	var tt := minf(t, 1.0)
	y += H * 0.06 * _lobe(th) * exp(-pow((tt - 0.8) / 0.1, 2.0)) * (1.0 - pow(tt, 8.0))   # the slump's rounded snout
	var win := 1.0 - tt * tt
	for l: Array in LUMPS:
		var dx: float = x - l[0]
		var dz: float = z - l[1]
		y += float(l[3]) * H * exp(-(dx * dx + dz * dz) / float(l[2])) * win
	var dug := 0.0
	for s: Array in SCOOPS:
		var c := Vector2(s[0], s[1])
		var p := Vector2(x, z)
		var r: float = s[2]
		var f := clampf(1.0 - p.distance_to(c) / r, 0.0, 1.0)
		y -= float(s[3]) * f * f * (3.0 - 2.0 * f)
		dug = maxf(dug, smoothstep(1.35, 0.4, p.distance_to(c) / r))
		var spoil := c + c.normalized() * r * 1.3   # (thrown out downhill)
		y += float(s[3]) * 0.55 * exp(-p.distance_squared_to(spoil) / (r * r * 0.7)) * win
	if t > 1.0:
		y = -SINK * minf((t - 1.0) / 0.025, 1.0)
	return [Vector3(x, y, z), dug]


static func mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# the summit, then rings out to the toe (t = 1) and a skirt sunk into the ground (t = 1.025)
	var ts := []
	for j in range(1, NR + 1):
		var u := float(j) / NR
		ts.append(u * (0.85 + 0.15 * u))   # (rings a little closer near the toe, where it bends)
	ts[ts.size() - 1] = 1.0
	ts.append(1.025)
	var top: Array = _at(0.0, 0.0)
	st.set_color(Color(0, 0, 0, 1))
	st.set_uv(Vector2(0, 0))
	st.add_vertex(top[0])
	for t: float in ts:
		for i in NA:
			var th := TAU * i / NA
			var v: Array = _at(th, t)
			st.set_color(Color(v[1], 0, 0, 1))
			st.set_uv(Vector2(th, t))
			st.add_vertex(v[0])
	# (Godot's front is clockwise seen from the front: from above, th runs clockwise)
	for i in NA:
		st.add_index(0)
		st.add_index(1 + i)
		st.add_index(1 + (i + 1) % NA)
	for j in ts.size() - 1:
		for i in NA:
			var a := 1 + j * NA + i
			var b := 1 + j * NA + (i + 1) % NA
			var c := 1 + (j + 1) * NA + (i + 1) % NA
			var d := 1 + (j + 1) * NA + i
			st.add_index(a); st.add_index(d); st.add_index(c)
			st.add_index(a); st.add_index(c); st.add_index(b)
	st.generate_normals()
	_mesh = st.commit()
	_mesh.resource_name = "SandPile"
	return _mesh


# Collision: the same surface on a coarser grid (24 x 9), sunk 1 cm so feet don't hover over the facets' chords.
static func faces() -> PackedVector3Array:
	if not _faces.is_empty():
		return _faces
	var na := 24
	var tsc := [0.12, 0.25, 0.38, 0.5, 0.62, 0.73, 0.83, 0.92, 1.0]
	var rings := [[_at(0.0, 0.0)[0] - Vector3(0, 0.01, 0)]]
	for t: float in tsc:
		var ring := []
		for i in na:
			ring.append(_at(TAU * i / na, t)[0] - Vector3(0, 0.01, 0))
		rings.append(ring)
	var out := PackedVector3Array()
	for i in na:
		out.append_array([rings[0][0], rings[1][i], rings[1][(i + 1) % na]])
	for j in range(1, rings.size() - 1):
		for i in na:
			var a: Vector3 = rings[j][i]
			var b: Vector3 = rings[j][(i + 1) % na]
			var c: Vector3 = rings[j + 1][(i + 1) % na]
			var d: Vector3 = rings[j + 1][i]
			out.append_array([a, d, c, a, c, b])
	_faces = out
	return out


static func material(look: int) -> ShaderMaterial:
	if _mats.has(look):
		return _mats[look]
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("sand", COLOURS[look])   # (a Vector3: no colour conversion on the way in)
	m.set_shader_parameter("pile_h", H)
	m.set_shader_parameter("trail_a", Vector4(0.3, 1.72, -0.1, 0.3))
	m.set_shader_parameter("trail_b", Vector4(-0.3, -0.38, -1.1, -1.78))
	_mats[look] = m
	return m


const SHADER := """
shader_type spatial;
uniform vec3 sand = vec3(0.88, 0.77, 0.55);   // as seen (sRGB)
uniform float pile_h = 1.05;
uniform vec4 trail_a;   // a footprint trail: from (x, z) to (z, w), at size 1
uniform vec4 trail_b;
varying vec3 obj;
varying vec3 sc;        // the pile's scale on each axis: everything is measured in metres
varying float vdist;

const float STEP = 0.34;

void vertex() {
	obj = VERTEX;
	sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vdist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

float h3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}
void bump(float height, inout vec3 normal, vec3 vertex) {
	vec3 dpx = dFdx(vertex);
	vec3 dpy = dFdy(vertex);
	vec3 r1 = cross(dpy, normal);
	vec3 r2 = cross(normal, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	normal = normalize(abs(det) * normal - grad);
}

// One trail of footprints from a to b (metres): returns [height, inside]
vec2 trail(vec2 p, vec2 a, vec2 b, float seed, float depth) {
	vec2 d = b - a;
	float L = length(d);
	vec2 dir = d / max(L, 0.001);
	vec2 perp = vec2(-dir.y, dir.x);
	float k = clamp(floor(dot(p - a, dir) / STEP + 0.5), 0.0, floor(L / STEP));
	float side = mod(k, 2.0) * 2.0 - 1.0;
	vec2 c = a + dir * (k * STEP) + perp * side * 0.085;
	float ang = (h3(vec3(k, seed, 3.0)) - 0.5) * 0.4 + side * 0.08;
	vec2 fw = vec2(dir.x * cos(ang) - dir.y * sin(ang), dir.x * sin(ang) + dir.y * cos(ang));
	vec2 fr = vec2(-fw.y, fw.x);
	vec2 l = vec2(dot(p - c, fr) * side, dot(p - c, fw));
	float e1 = length(vec2((l.x - 0.01) / 0.05, (l.y - 0.05) / 0.075));
	float e2 = length(vec2((l.x + 0.004) / 0.04, (l.y + 0.085) / 0.05));
	float e = min(min(e1, e2), length(vec2(l.x / 0.036, (l.y + 0.02) / 0.07)));
	float fade = 0.6 + 0.4 * h3(vec3(k, seed, 9.0));
	// (loose sand: soft walls that slump in, a low crumbled rim; the toe pushed deeper going uphill)
	float push = 1.0 + 0.35 * smoothstep(-0.05, 0.08, l.y);
	float hgt = -depth * fade * push * (1.0 - smoothstep(0.35, 1.15, e)) + depth * 0.12 * fade * exp(-pow(abs((e - 1.3) / 0.3), 2.0));
	return vec2(hgt, (1.0 - smoothstep(0.5, 1.1, e)) * fade);
}

void fragment() {
	vec3 p = obj * sc;                                   // metres from the pile's middle
	float tall = pile_h * sc.y;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;   // (the pile only turns about y: wn.y is "how flat")
	float pix = length(fwidth(p));
	float near = 1.0 - smoothstep(0.012, 0.035, pix);

	// the sand: mottling, single grains, dark grains and bright quartz (as the sandbox's)
	float mott = n3(p * 7.0) * 0.6 + n3(p * 21.0) * 0.4;
	float g = h3(p * 300.0);
	vec3 col = sand * (0.9 + 0.16 * mott) * mix(1.0, 0.9 + 0.18 * g, near);
	col = mix(col, vec3(0.33, 0.28, 0.23), step(0.982, g) * 0.7 * near);
	col = mix(col, vec3(1.0, 0.97, 0.9), step(0.992, h3(p * 300.0 + 7.0)) * 0.5 * near);

	// streaks where grains ran down the flanks (straight down the slope: round the summit)
	float ang = atan(obj.z, obj.x);
	float rr = length(obj.xz);
	float streak = n3(vec3(cos(ang) * 26.0, sin(ang) * 26.0, rr * 1.5)) - 0.5;
	float steep = smoothstep(0.92, 0.7, wn.y);
	col *= 1.0 + streak * 0.09 * steep;
	// the crest dries paler in the sun
	col *= 1.0 + 0.06 * smoothstep(0.55, 0.95, p.y / max(tall, 0.01));

	// wind ripples on the flatter parts: crests ~9 cm apart, wandering, sharp on the lee side
	float wav = dot(p.xz, normalize(vec2(1.0, 0.35))) / 0.09 + (n3(p * 1.3) - 0.5) * 5.0 + (n3(p * 4.0) - 0.5) * 1.2;
	float rip = smoothstep(0.0, 0.85, fract(wav)) * (1.0 - smoothstep(0.85, 1.0, fract(wav)));
	float flat_ = smoothstep(0.86, 0.97, wn.y);
	float h = rip * 0.0035 * flat_ * near * (0.55 + 0.45 * n3(p * 0.8));

	// two trails of footprints, measured in metres from where they lie on the pile
	vec2 f1 = trail(p.xz, trail_a.xy * sc.xz, trail_a.zw * sc.xz, 1.0, 0.016);
	vec2 f2 = trail(p.xz, trail_b.xy * sc.xz, trail_b.zw * sc.xz, 2.0, 0.011);
	float inside = max(f1.y, f2.y);
	h = h * (1.0 - inside) + f1.x + f2.x;
	col *= 1.0 - 0.07 * inside;

	// damp sand: a band round the foot (wicked up from the ground) and the freshly dug scoops (COLOR.r)
	float band = min(0.16, 0.2 * tall);
	float edge = band * (0.8 + 0.4 * n3(p * vec3(1.6, 0.0, 1.6)));
	float damp = (1.0 - smoothstep(edge * 0.15, edge, p.y)) * 0.85;   // (feathered: a hard line read as a brim)
	damp = max(damp, COLOR.r * (0.35 + 0.2 * n3(p * 9.0)));
	col = mix(col, col * vec3(0.76, 0.74, 0.72), damp);

	// fine grain relief
	h += (n3(p * 120.0) * 0.0006 + mott * 0.0022 + g * 0.0002) * mix(0.3, 1.0, near);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.97, 0.72, damp);
	vec3 n = NORMAL;
	bump(h, n, VERTEX);
	NORMAL = n;
}

void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI;
	// glints: one grain in a few dozen is a little mirror turned its own way (fades out with distance)
	float fade = 1.0 - smoothstep(4.0, 14.0, vdist);
	if (fade > 0.0) {
		vec3 cell = floor(obj * sc * 230.0);
		if (h3(cell) > 0.965) {
			vec3 gn = normalize(NORMAL + (vec3(h3(cell + 11.0), h3(cell + 23.0), h3(cell + 37.0)) - 0.5) * 1.4);
			vec3 hv = normalize(LIGHT + VIEW);
			float glint = pow(max(dot(gn, hv), 0.0), 500.0) * 24.0 * nl;
			SPECULAR_LIGHT += glint * fade * ATTENUATION * LIGHT_COLOR / PI;
		}
	}
}
"""
