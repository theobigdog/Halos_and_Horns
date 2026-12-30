# Finish, second round, batch 19 (Dec 24): the banks of the heavenly moat (bone_bridge.gd's lava_moat and lava_moat_corner, look 2) as
# cloud: soft billows heaped along the stream, leaning a little out over it, rolling down to the grass outside.
#   banks(corner, prof, half, sec) -> ArrayMesh     (what one bumps into stays bone_bridge.gd's own profile)
# Sections meet anywhere, straight to bend: on every end lies the same row of billows, halved by the cut (`SEAM`), and no other billow
# reaches it. So all ends have one outline, and the surface runs across level.
extends RefCounted

const FineShaders = preload("res://scripts/fine_shaders.gd")

# [metres along the bank's profile from its foot in the stream, radius, how far it swells out]
const SEAM := [[0.3, 0.31, 0.14], [0.78, 0.35, 0.15], [1.24, 0.42, 0.18], [1.7, 0.4, 0.25], [2.08, 0.19, 0.13]]
const ROWS := [[0.3, 0.32, 0.14], [0.76, 0.37, 0.15], [1.24, 0.43, 0.18], [1.7, 0.42, 0.25], [2.06, 0.27, 0.16]]   # the loose ones: a row's place, its billows' radius and swell

static var _cache := {}
static var _mat: ShaderMaterial

# Lit as the border's cloud bank is (world_border_heaven.gd), so the two belong together. COLOR.r: 0 deep in a fold between two billows,
# 1 on top of one; COLOR.g: metres above the ground. The small puffs on the billows sit at places in the world: one pattern along a whole moat.
const SHADER := """
shader_type spatial;
render_mode specular_disabled;
varying vec3 wp;
varying vec3 wn;
NOISE
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
// which way out of its own puff a spot lies (xyz), and how near it is to the next puff (w)
vec4 puffs(vec3 p) {
	vec3 i = floor(p - 0.5);
	vec3 off = vec3(0.0);
	float all = 0.0004;
	float most = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 c = i + vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 d = p - c - 0.27 - 0.46 * vec3(h3(c), h3(c.yzx + 19.0), h3(c.zxy + 47.0));
		float w = max(1.0 - dot(d, d) / 0.6, 0.0);
		w *= w;
		off += d * w;
		all += w;
		most = max(most, w);
	}
	return vec4(off / all / 0.55, 1.0 - most / all);
}
const mat3 TURN1 = mat3(vec3(0.7071, 0.4082, 0.5774), vec3(-0.7071, 0.4082, 0.5774), vec3(0.0, -0.8165, 0.5774));
const mat3 TURN2 = mat3(vec3(0.3511, -0.7071, 0.6139), vec3(0.7979, 0.5792, 0.1674), vec3(-0.4900, 0.4056, 0.7713));

void fragment() {
	vec3 n = normalize(wn);
	float px = length(fwidth(wp));
	float k1 = 1.0 - smoothstep(0.05, 0.16, px);
	float k2 = 1.0 - smoothstep(0.02, 0.06, px);
	vec3 at = wp + 0.05 * vec3(sin(wp.y * 6.0 + wp.z * 3.0), sin(wp.z * 5.0 + 2.0), sin(wp.x * 5.5 + wp.y * 3.0));
	vec4 p1 = puffs(TURN1 * at / 0.42);
	vec4 p2 = puffs(TURN2 * at / 0.14 + 9.3);
	vec3 swell = (transpose(TURN1) * p1.xyz) * 0.3 * k1 + (transpose(TURN2) * p2.xyz) * 0.07 * k2;
	n = normalize(n + swell - n * dot(swell, n));
	float fold = smoothstep(0.3, 0.75, p1.w) * 0.75 * k1 + smoothstep(0.3, 0.75, p2.w) * 0.25 * k2;
	float open = smoothstep(0.08, 0.9, COLOR.r) * (1.0 - 0.2 * fold);
	float broad = n3(wp * 0.7) * 0.6 + n3(wp * 1.9 + 5.0) * 0.4;
	float top = smoothstep(-0.7, 0.75, n.y);
	float rise = smoothstep(-0.1, 0.5, COLOR.g);
	float lit = smoothstep(0.05, 0.92, clamp(0.06 + 0.94 * top + 0.3 * (broad - 0.5), 0.0, 1.0) * mix(0.12, 1.0, open) * mix(0.55, 1.0, rise));
	vec3 shade = vec3(0.47, 0.56, 0.78);
	vec3 mid = vec3(0.76, 0.81, 0.93);
	vec3 sun = vec3(0.985, 0.97, 0.95);
	vec3 col = lit < 0.5 ? mix(shade, mid, lit * 2.0) : mix(mid, sun, lit * 2.0 - 1.0);
	vec3 lin = pow(max(col, vec3(0.0)), vec3(2.2));
	ALBEDO = lin * 0.62;
	BACKLIGHT = lin * 0.12;
	EMISSION = lin * (0.02 + 0.04 * lit * lit * smoothstep(0.15, 0.9, n.y));
	ROUGHNESS = 1.0;
	// (no hard rim: where it turns away from you it thins into the light behind it)
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 2.5);
	ALBEDO = mix(ALBEDO, vec3(0.6, 0.66, 0.78), rim * 0.4);
	EMISSION += vec3(0.62, 0.7, 0.82) * rim * 0.06;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.62) / 1.62, 0.0, 1.0);
	// (its own shadow only where it faces the sun: at a slant that came out as fine hatching, and the wrap has it dim there already)
	float shadow = LIGHT_IS_DIRECTIONAL ? mix(1.0, ATTENUATION, smoothstep(0.05, 0.4, ndl)) : ATTENUATION;
	vec3 warm = mix(vec3(0.84, 0.88, 1.0), vec3(1.0, 0.95, 0.86), wrap);
	DIFFUSE_LIGHT += LIGHT_COLOR * shadow * (0.14 + 0.86 * wrap * (0.45 + 0.55 * wrap)) * warm * 1.15 / PI;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float behind = clamp(dot(LIGHT, -VIEW) * 0.6 + 0.4, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * shadow * edge * behind * clamp(ndl + 0.6, 0.0, 1.0) * vec3(1.0, 0.87, 0.64) * 0.7 / PI;
}
"""


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER.replace("NOISE", FineShaders.NOISE))
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat


# (fx_warmup.gd)
static func materials() -> Array:
	return [material()]


static func _r(a: int, b: int, c: int) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453, 1.0)


static func banks(corner: bool, prof: Array, half: float, sec: float) -> ArrayMesh:
	if _cache.has(corner):
		return _cache[corner]
	# the profile, rounded, by metres along it: [across, height, way out (across, up)]
	var run := [0.0]
	for j in range(1, prof.size()):
		run.append(float(run[j - 1]) + (prof[j] as Vector2).distance_to(prof[j - 1]))
	var V: float = run[-1]
	var on := func(v: float) -> Vector2:
		var j := 1
		while j < prof.size() - 1 and v > float(run[j]):
			j += 1
		return (prof[j - 1] as Vector2).lerp(prof[j], clampf((v - float(run[j - 1])) / (float(run[j]) - float(run[j - 1])), 0.0, 1.0))
	var rounded := func(v: float) -> Vector2:
		var w := minf(0.16, minf(v, V - v))
		return ((on.call(v - w) as Vector2) + (on.call(v - w * 0.5) as Vector2) * 2.0 + (on.call(v) as Vector2) * 2.0 + (on.call(v + w * 0.5) as Vector2) * 2.0 + (on.call(v + w) as Vector2)) / 8.0
	const M := 30
	var line := []      # [across, height, out across, out up, how far it may swell here]
	for j in M + 1:
		var v := V * j / M
		var p: Vector2 = rounded.call(v)
		var d: Vector2 = (rounded.call(minf(v + 0.04, V)) as Vector2) - (rounded.call(maxf(v - 0.04, 0.0)) as Vector2)
		d = Vector2(-d.y, d.x).normalized()
		p.x -= 0.14 * smoothstep(V - 0.6, V, v)      # (the foot drawn in: the billows roll out over it, never past the bank's own)
		line.append([p.x, p.y, d.x, d.y, smoothstep(0.0, 0.14, v), smoothstep(0.0, 0.3, V - v)])
	var a_v := PackedVector3Array()
	var a_n := PackedVector3Array()
	var a_t := PackedFloat32Array()
	var a_c := PackedColorArray()
	var a_i := PackedInt32Array()
	var O := Vector3(-half, 0, -half)
	for bank: float in [1.0, -1.0]:
		var N := 72 if not corner else (92 if bank > 0.0 else 40)
		var base := func(t: float, x: float, y: float) -> Vector3:      # t 0..1 along, x across, y up
			if corner:
				var u := Vector3(cos(t * PI * 0.5), 0.0, sin(t * PI * 0.5))
				return O + u * (half + x * bank) + Vector3.UP * y
			return Vector3(-half + t * sec, y, x * bank)
		# the billows: [middle, radius, swell]
		var heap := []
		for e: float in [0.0, 1.0]:
			for s: Array in SEAM:
				var p: Vector2 = rounded.call(s[0])
				heap.append([base.call(e, p.x, p.y), s[1], s[2]])
		for i in ROWS.size():
			var p0: Vector2 = rounded.call(ROWS[i][0])
			var long := sec if not corner else PI * 0.5 * (half + p0.x * bank)
			var n := maxi(int(long / (float(ROWS[i][1]) * 1.42)), 1)
			for q in n:
				var id := q + (100 if corner else 0) + (50 if bank > 0.0 else 0)
				var t := (q + 0.5 + 0.55 * (_r(id, i, 1) - 0.5) + 0.25 * (i % 2)) / n
				var p: Vector2 = rounded.call(clampf(float(ROWS[i][0]) + 0.16 * (_r(id, i, 2) - 0.5), 0.1, V - 0.1))
				var c: Vector3 = base.call(t, p.x, p.y)
				# (it stays clear of both ends: the seam's own billows have those to themselves)
				var room := minf(c.x + half, half - c.x) if not corner else minf(c.x + half, c.z + half)
				var r := minf(float(ROWS[i][1]) * lerpf(0.8, 1.28, _r(id, i, 3)), room - 0.015)
				if r < 0.12:
					continue
				heap.append([c, r, float(ROWS[i][2]) * lerpf(0.75, 1.2, _r(id, i, 4)) * minf(r / float(ROWS[i][1]), 1.1)])
		var first := a_v.size()
		for i in N + 1:
			var t := float(i) / N
			for l: Array in line:
				var p: Vector3 = base.call(t, l[0], l[1])
				var best := 0.0
				var next := 0.0
				var crown := 0.0
				for h: Array in heap:
					var d2: float = p.distance_squared_to(h[0]) / (float(h[1]) * float(h[1]))
					if d2 < 1.0:
						var f := pow(1.0 - d2, 0.55)
						var b: float = f * float(h[2])
						if b > best:
							next = best
							best = b
							crown = f
						elif b > next:
							next = b
				# (where two meet, a rounded fold, not a crack)
				var soft := maxf(0.024 - (best - next), 0.0) / 0.024
				var swell: float = (best + soft * soft * 0.006 - 0.075) * float(l[4])
				var out: Vector3 = (base.call(t, float(l[0]) + float(l[2]), float(l[1]) + float(l[3])) as Vector3) - p
				# (at the foot they swell along the ground, not off it)
				p += Vector3(out.x, out.y * float(l[5]), out.z) * swell
				if l == line[-1]:
					p.y = -0.01
				if p.y > 0.65:      # (what one stands on is 0.64 high: nobody wades)
					p.y = 0.65 + (p.y - 0.65) * 0.45
				a_v.append(p)
				a_c.append(Color(crown * (1.0 - 0.35 * soft), p.y, 0.0))
		# normals across the net; at an end only those that lie in the cut, so the next section's agree
		for i in N + 1:
			for j in M + 1:
				var at := first + i * (M + 1) + j
				var up := a_v[first + i * (M + 1) + mini(j + 1, M)] - a_v[first + i * (M + 1) + maxi(j - 1, 0)]
				var go := a_v[first + mini(i + 1, N) * (M + 1) + j] - a_v[first + maxi(i - 1, 0) * (M + 1) + j]
				if i == 0 or i == N:
					go = (Vector3.RIGHT if not corner else (Vector3.BACK if i == 0 else Vector3.LEFT))
				if go.length_squared() < 1e-8:
					go = Vector3.BACK if not corner else (Vector3.BACK * cos(PI * 0.5 * i / N) + Vector3.LEFT * sin(PI * 0.5 * i / N))
				var n := go.cross(up).normalized() * (1.0 if bank > 0.0 else -1.0)
				if not corner:
					n = -n
				a_n.append(n)
				a_t.append_array([1.0, 0.0, 0.0, 1.0])
		for i in N:
			for j in M:
				var p := first + i * (M + 1) + j
				var quad := [p, p + 1, p + M + 2, p + M + 1]
				var flat := (a_v[quad[2]] - a_v[quad[0]]).cross(a_v[quad[3]] - a_v[quad[1]])
				if flat.dot(a_n[p] + a_n[p + M + 2]) > 0.0:      # (Godot's front is clockwise)
					quad.reverse()
				a_i.append_array([quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]])
		# the two cuts, closed
		for i: int in [0, N]:
			var way := (Vector3.LEFT if i == 0 else Vector3.RIGHT) if not corner else (Vector3.FORWARD if i == 0 else Vector3.LEFT)
			var f0 := a_v.size()
			a_v.append(base.call(float(i) / N, 2.2, 0.2))
			for j in M + 1:
				a_v.append(a_v[first + i * (M + 1) + j])
			for j in M + 2:
				a_n.append(way)
				a_t.append_array([0.0, 1.0, 0.0, 1.0])
				a_c.append(Color(0.5, a_v[f0 + j].y, 0.0))
			for j in M + 1:
				var tri := [f0, f0 + 1 + j, f0 + 1 + (j + 1) % (M + 1)]
				if (a_v[tri[1]] - a_v[tri[0]]).cross(a_v[tri[2]] - a_v[tri[0]]).dot(way) > 0.0:
					tri.reverse()
				a_i.append_array(tri)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = a_v
	arr[Mesh.ARRAY_NORMAL] = a_n
	arr[Mesh.ARRAY_TANGENT] = a_t
	arr[Mesh.ARRAY_COLOR] = a_c
	arr[Mesh.ARRAY_INDEX] = a_i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, material())
	m.surface_set_name(0, "cloud")
	_cache[corner] = m
	return m
