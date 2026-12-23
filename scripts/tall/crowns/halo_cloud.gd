# Silver-lining cloud: a ring of soft cumulus, puff upon puff, white on top and blue-lilac underneath, lying round a thin
# circle of gold light that lines every lower edge. It turns very slowly, its billows swell and settle, and a little rain
# falls from it: slim drops that are gone before they reach the face.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_cloud"
const CROWN_LABEL := "Silver-lining cloud"

const R := 0.158               # the ring's radius
const FLOOR := -0.0225          # where its underside goes flat
const LAMP := -0.0255          # how low the circle of light lies
const CLUMPS := 14
const DROPS := 32
const TILT := -0.2
const TURN := 0.05             # how fast the ring goes round (radians a second)

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("CloudHalo", hull, 0.112, TILT)
	var col := {"white": "#eeeef2", "blue": "#a4b1dd", "lilac": "#8b86c2", "gold": "#ffbe4a", "turn": TURN}
	C.put(h[1], "Cloud", _mesh("cloud"), C.mat("cloud", CLOUD, col, "diffuse_lambert_wrap, specular_disabled")).extra_cull_margin = 0.02
	C.put(h[1], "Wisps", _mesh("wisps"), C.mat("cloud_wisps", WISPS, col, "unshaded, cull_disabled, depth_draw_never, shadows_disabled")).extra_cull_margin = 0.06
	C.put(h[1], "Lamp", _mesh("lamp"), C.mat("cloud_lamp", LIGHT, {"gold": "#ffa92e", "core": "#ffe9b0"}, "unshaded, shadows_disabled"))
	# straight down in the world, though the halo leans
	var rain: MeshInstance3D = C.put(h[1], "Rain", _mesh("rain"), C.mat("cloud_rain", RAIN, {"pale": "#e4f4ff", "deep": "#6fa8e6",
			"down": Basis(Vector3.RIGHT, -TILT) * Vector3.DOWN, "turn": TURN}, "unshaded, depth_draw_never, shadows_disabled"))
	rain.extra_cull_margin = 0.1
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"cloud":
				_cloud(b)
			"wisps":
				_wisps(b)
			"lamp":
				C.torus(b, R, 0.0046, 56, 5, Color.WHITE, 0.0)
				var l: PackedVector3Array = b.v
				for i in l.size():
					l[i].y += LAMP
				b.v = l
			"rain":
				_rain(b)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# ---- the puffs ----

# Every puff as [middle, radius, which way it bulges, its clump]: fourteen clumps, no two alike, each a big puff with four smaller
# ones heaped on it and a few little ones on those; every third clump stands higher.
static func _puffs() -> Array:
	if _cache.has("puffs"):
		return _cache["puffs"]
	var out := []
	for i in CLUMPS:
		var ph := TAU * (i + 0.42 * (K.hash1(i * 3.3 + 0.2) - 0.5)) / CLUMPS
		var tall := 1.0 if i % 3 == 0 else 0.0
		var big := lerpf(0.0305, 0.035, K.hash1(i * 5.7 + 0.6)) + 0.005 * tall
		var mid := Vector2((K.hash1(i * 7.9 + 0.3) - 0.5) * 0.014, 0.001 + 0.004 * tall)
		out.append(_puff(ph, mid, big, Vector2(0, 1), 0.0, i))
		for k in 4:
			var s := i * 13.0 + k * 1.7
			# low outside, high outside, on top, inside: before it and behind it in turn
			var a: float = [-0.12, 0.85, 1.75, 2.95][k] + (K.hash1(s) - 0.5) * 0.5
			var along := (1.0 if (k + i) % 2 == 0 else -1.0) * lerpf(0.35, 0.95, K.hash1(s + 0.5))
			var r := big * lerpf(0.54, 0.74, K.hash1(s + 0.9)) * (1.12 if k == 2 and tall > 0.0 else 1.0)
			var far := big * lerpf(0.62, 0.84, K.hash1(s + 1.3)) * sqrt(1.0 - along * along * 0.5)
			var d := Vector2(cos(a), sin(a))
			var at := mid + d * far
			out.append(_puff(ph + along * big / R, at, r, d, along * 0.7, i))
			if K.hash1(s + 2.1) > 0.7:
				var a2 := a + (K.hash1(s + 2.7) - 0.5) * 1.6
				var d2 := Vector2(cos(a2), sin(a2))
				var al2 := along + (1.0 if K.hash1(s + 3.3) > 0.5 else -1.0) * 0.5
				out.append(_puff(ph + al2 * big / R, at + d2 * r * 0.66, r * lerpf(0.52, 0.66, K.hash1(s + 3.9)), d2, al2 * 0.8, i))
	_cache["puffs"] = out
	return out


static func _puff(ph: float, at: Vector2, r: float, d: Vector2, along: float, clump: int) -> Array:
	return [C.radial(ph) * (R + at.x) + Vector3(0, at.y, 0), r, (C.radial(ph) * d.x + Vector3(0, d.y, 0) + C.around(ph) * along).normalized(), clump]


# Flat underneath, as fair-weather clouds are: nothing hangs far below the circle of light.
static func _flat(p: Vector3) -> Vector3:
	if p.y < FLOOR:
		p.y = FLOOR - 0.007 * (1.0 - exp((p.y - FLOOR) / 0.007))
	return p


# The puffs: a plain soft body round the ring, and on it a dome for every puff (the side away from the ring: the rest is never
# seen). UV2: x how near a point is to the fold where its puff meets another (1 in it), y how big the puff is. Color: when it swells.
static func _cloud(b) -> void:
	var puffs := _puffs()
	C.torus(b, R, 0.026, 56, 8, Color(0.5, 0, 0), 1.0, 0.86)
	for i in b.v.size():
		b.v[i] = _flat(b.v[i])
		b.uv2[i] = Vector2(0.55, 0.0)
	for i in puffs.size():
		var c: Vector3 = puffs[i][0]
		var r: float = puffs[i][1]
		var d: Vector3 = puffs[i][2]
		var close := []
		for j in puffs.size():
			if j != i and c.distance_to(puffs[j][0]) < r + float(puffs[j][1]) + 0.004:
				close.append(j)
		var big := r > 0.03
		var lat := 6 if big else (5 if r > 0.0155 else 4)
		var lon := 12 if big else (9 if r > 0.0155 else 7)
		var u := d.cross(Vector3(0.36, 0.48, 0.8)).normalized()
		var w := d.cross(u)
		b.group()
		b.paint(Color(K.hash1(i * 2.9 + 0.3), 0, 0), 0.0)
		var mid := Vector3(c.x, maxf(c.y, FLOOR + 0.012), c.z)
		var base: int = b.v.size()
		for k in lat + 1:
			var th := (2.35 if big else 2.0) * k / lat
			for l in (1 if k == 0 else lon):
				var a := TAU * (l + 0.5 * (k % 2)) / lon
				var n := d * cos(th) + (u * cos(a) + w * sin(a)) * sin(th)
				# (never a plain ball)
				var lump := 1.0 + 0.16 * (K.noise2(n.x * 2.3 + i * 5.0 + 9.0, n.y * 2.3 + n.z * 1.9 + 9.0) - 0.5)
				var p := _flat(c + n * r * lump)
				var fold := 0.0
				for j: int in close:
					var rj: float = puffs[j][1]
					fold = maxf(fold, 1.0 + (rj - p.distance_to(puffs[j][0])) / (0.0035 + 0.12 * rj))
				b.add(p, Vector2.ZERO, Vector2(clampf(fold, 0.0, 1.3), r))
		for k in lat:
			for l in lon:
				# (the rows are turned half a step to each other)
				var o := k % 2
				var v0 := base if k == 0 else base + 1 + (k - 1) * lon + l
				var v1 := base if k == 0 else base + 1 + (k - 1) * lon + (l + 1) % lon
				var w0 := base + 1 + k * lon + l
				var w1 := base + 1 + k * lon + (l + 1) % lon
				var out: Vector3 = ((b.v[v0] as Vector3) + b.v[v1] + b.v[w0] + b.v[w1]) * 0.25 - mid
				if k == 0:
					b.tri(v0, w0, w1, out)
				elif o == 0:
					b.tri(v0, w0, v1, out)
					b.tri(v1, w0, w1, out)
				else:
					b.tri(v0, w0, w1, out)
					b.tri(v0, w1, v1, out)


# Soft edges: behind every puff a square of mist that faces the viewer, of which only the part past the puff's edge shows.
# UV2.x its size; its color: a number of its own, and how high on the cloud it stands.
static func _wisps(b) -> void:
	var i := 0
	for p: Array in _puffs():
		i += 1
		var at: Vector3 = p[0]
		at.y = maxf(at.y, -0.008)
		b.group()
		b.paint(Color(K.hash1(i * 3.9), clampf((at.y + 0.03) / 0.08, 0.0, 1.0), 0), 0.0)
		var v := []
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(b.add(at, q, Vector2(float(p[1]) * 1.42, 0)))
		b.idx.append_array([v[0], v[1], v[2], v[0], v[2], v[3]])


# The drops: long above, round below. Their color: when each one falls, how fast.
static func _rain(b) -> void:
	var down := Basis(Vector3.RIGHT, -TILT) * Vector3.DOWN
	for i in DROPS:
		var ph := TAU * (i + 0.8 * K.hash1(i * 2.3 + 0.7)) / DROPS
		var at := C.radial(ph) * (R + lerpf(-0.02, 0.03, K.hash1(i * 4.9 + 0.1))) + Vector3(0, -0.026, 0)
		var l := lerpf(0.009, 0.0145, K.hash1(i * 6.1 + 0.4))
		var r := l * 0.135
		var u := down.cross(Vector3.RIGHT).normalized()
		var w := down.cross(u)
		var rows := []
		for st: Array in [[0.0, 0.03], [0.72, 1.0], [1.0, 0.12]]:
			var row := []
			for k in 4:
				var a := TAU * k / 4.0
				row.append(at + down * l * float(st[0]) + (u * cos(a) + w * sin(a)) * r * float(st[1]))
			rows.append(row)
		b.group()
		b.paint(Color(fposmod(i * 0.618 + 0.3 * K.hash1(i * 7.7), 1.0), K.hash1(i * 8.9 + 0.5), 0), 0.0)
		b.grid(rows, func(p: Vector3) -> Vector3: return (p - at) - down * (p - at).dot(down), true)


# ---------------- shaders ----------------

# The circle of light under the cloud, as the puffs round it see it: how strongly it lights a point p.
const LAMP_LIT := """
float lamp(vec3 p) {
	float d = length(vec2(length(p.xz) - 0.158, p.y + 0.0255));      // (R, LAMP)
	return exp(-d / 0.017);
}
"""

const CLOUD := LAMP_LIT + """
uniform vec3 white; uniform vec3 blue; uniform vec3 lilac; uniform vec3 gold; uniform float turn;
varying mat3 to_view;
// puffs in small: scattered round bumps melting into each other. x 1 on a bump's top .. 0 in a fold, yzw which way it climbs
// (worked out here and not from the screen's pixels: that broke up into little squares)
vec4 bumps(vec3 p) {
	ivec3 i = ivec3(floor(p - 0.5));
	float d = 0.0001;
	vec3 g = vec3(0.0);
	for (int k = 0; k < 8; k++) {
		ivec3 c = i + ivec3(k & 1, (k >> 1) & 1, k >> 2);
		vec3 q = vec3(c) + 0.5 + (vec3(rnd(c), rnd(c + ivec3(37, 5, 71)), rnd(c + ivec3(3, 83, 19))) - 0.5) * 0.7 - p;
		float w = exp(-dot(q, q) * 9.0);
		d += w;
		g += q * w;
	}
	return vec4(clamp(1.0 + log(d) / 9.0, 0.0, 1.0), 2.0 * g / d);
}
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	// each puff swells and settles in its own slow time
	VERTEX += NORMAL * UV2.y * (0.045 * sin(TIME * 0.6 + vc.r * TAU) + 0.03 * sin(TIME * 0.37 + vc.r * 23.0));
	spin(VERTEX, NORMAL, TIME * turn);
	float s = sin(TIME * turn);
	float c = cos(TIME * turn);
	to_view = mat3(MODELVIEW_MATRIX) * mat3(vec3(c, 0.0, s), vec3(0.0, 1.0, 0.0), vec3(-s, 0.0, c));
}
void fragment() {
	vec3 p = rp + vec3(0.0, TIME * 0.0006, 0.0);
	p += (vec3(n3(p * 60.0), n3(p * 60.0 + 7.0), n3(p * 60.0 + 13.0)) - 0.5) * 0.004;
	float px = fwidth(rp.x) + fwidth(rp.y) + fwidth(rp.z);
	vec4 h1 = bumps(p * 68.0);
	vec4 h2 = bumps(p * 150.0 + 5.0);
	float b1 = smoothstep(0.5, 1.0, h1.x);
	float b2 = smoothstep(0.5, 1.0, h2.x);
	float calm = clamp(1.4 - px * 70.0, 0.0, 1.0);
	float calm2 = clamp(1.4 - px * 150.0, 0.0, 1.0);
	vec3 climb = to_view * (h1.yzw * 0.62 * calm + h2.yzw * 0.34 * calm2) / length(to_view[0]);
	NORMAL = normalize(NORMAL - climb + NORMAL * dot(climb, NORMAL));
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fold = smoothstep(0.1, 1.0, UV2.x) * 0.75 + (1.0 - b1) * 0.42 * calm + (1.0 - b2) * 0.14 * calm2;
	// white on top, blue where it turns down, lilac beneath and in the folds
	float up = nw.y * 0.72 + 0.28 * clamp(rp.y / 0.04, -1.0, 1.0);
	vec3 c = mix(blue, white, smoothstep(-0.42, 0.24, up - fold * 0.38));
	c = mix(c, lilac, 0.75 * smoothstep(-0.1, -0.8, up));
	c = mix(c, mix(blue, lilac, 0.5), 0.5 * smoothstep(0.35, 1.0, fold));
	// the light under it: on whatever is near, and along every edge that hangs down
	float near = lamp(rp);
	float edge = smoothstep(0.25, -0.45, nw.y) * pow(1.0 - face, 1.6) + 0.5 * smoothstep(0.0, -0.7, nw.y) * (1.0 - fold);
	float g = clamp(near * (0.5 + 0.7 * smoothstep(0.3, -0.6, nw.y)) + edge * (0.5 + 0.8 * near), 0.0, 1.0);
	g *= 0.93 + 0.07 * sin(TIME * 0.6);
	c = mix(c, gold, g * 0.85);
	ALBEDO = lin(c) * 0.85;
	EMISSION = lin(c) * 0.13 + lin(gold) * g * 0.42;
	// (how far the light wraps round it)
	ROUGHNESS = 0.8;
}
"""

const WISPS := LAMP_LIT + """
uniform vec3 white; uniform vec3 blue; uniform vec3 lilac; uniform vec3 gold; uniform float turn;
varying vec3 mid;
void vertex() {
	rp = CUSTOM0.xyz;
	vc = COLOR.rgb;
	vec3 n = vec3(0.0, 1.0, 0.0);
	spin(VERTEX, n, TIME * turn);
	mat3 inv = inverse(mat3(MODEL_MATRIX));
	vec3 right = normalize(inv * INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(inv * INV_VIEW_MATRIX[1].xyz);
	VERTEX += (right * (UV.x - 0.5) + up * (UV.y - 0.5)) * 2.0 * UV2.x;
	mid = rp + vec3(0.0, (UV.y - 0.5) * 2.0 * UV2.x, 0.0);
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float n = n3(vec3(q * 2.6, vc.r * 50.0 + TIME * 0.06)) * 0.65 + n3(vec3(q * 6.0, vc.r * 90.0 - TIME * 0.05)) * 0.35;
	float d = length(q) + (n - 0.5) * 0.55;
	float a = smoothstep(0.95, 0.5, d);
	float up = q.y * 0.6 + (vc.g - 0.45) * 1.4;
	vec3 c = mix(mix(lilac, blue, 0.5), white, smoothstep(-0.55, 0.35, up));
	float g = lamp(mid) * 0.9 + 0.35 * smoothstep(-0.1, -0.8, q.y) * smoothstep(0.7, 0.2, vc.g);
	c = mix(c, gold, clamp(g, 0.0, 0.85));
	ALBEDO = lin(c) * 0.86;
	// (never past the square's own edge)
	ALPHA = a * 0.5 * smoothstep(1.0, 0.85, length(q));
}
"""

const LIGHT := """
uniform vec3 gold; uniform vec3 core;
void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float s = 0.92 + 0.08 * sin(TIME * 0.6 + UV.x * TAU * 2.0);
	ALBEDO = lin(mix(gold, core, smoothstep(0.35, 0.95, face))) * 1.35 * s;
}
"""

const RAIN := """
uniform vec3 pale; uniform vec3 deep; uniform vec3 down; uniform float turn;
varying float gone;
void vertex() {
	rp = CUSTOM0.xyz;
	vc = COLOR.rgb;
	// it lets go, falls a hand's breadth and fades on the way
	float t = fract(TIME * mix(0.3, 0.42, vc.g) + vc.r);
	spin(VERTEX, NORMAL, TIME * turn);
	VERTEX += down * (t * 0.55 + t * t * 0.45) * 0.07;
	gone = smoothstep(0.0, 0.14, t) * smoothstep(1.0, 0.5, t);
}
void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	ALBEDO = lin(mix(deep, pale, smoothstep(0.35, 0.9, face)));
	ALPHA = gone * mix(0.95, 0.72, face);
}
"""
