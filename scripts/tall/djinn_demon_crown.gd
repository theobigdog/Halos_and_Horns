# The Cursed Djinn's crown, "horns_torch" (djinn_demon.gd): a pair of thick iron horns, welded up out of four lengths of
# heavy bar, swinging out over the ears and up, and cut off short with a torch. The cut faces still glow: white hot at the
# heart, orange round it, black scale at the rim, scored across by the torch. Each joint has a fat bead of weld round it and
# the colors the heat left in the iron on both sides; the foot of each is a collar plate riveted to his skull.
# The iron is not done cooling: every ten seconds or so a fresh heat runs up one horn and then the other, the cut flares and
# dies back to a dull red (HEAT_GLSL, from TIME). Model space, then the head bone's space.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/djinn_demon_look.gd")
const H = preload("res://scripts/tall/djinn_demon_head.gd")

# His left horn (x mirrored for the right)
const PATH := [Vector3(0.070, 2.196, 0.030), Vector3(0.118, 2.226, 0.022), Vector3(0.184, 2.246, 0.020), Vector3(0.244, 2.288, 0.040),
		Vector3(0.272, 2.356, 0.080), Vector3(0.262, 2.424, 0.122)]
const THICK := [[0.0, 0.055], [0.2, 0.0515], [0.45, 0.045], [0.7, 0.0375], [1.0, 0.0295]]
const JOINTS := [0.36, 0.68]      # where the lengths are welded together
const CUT := Vector3(-0.22, 0.50, 0.84)     # the way the cut faces

# what the shader paints (CUSTOM0.w)
const IRON := 0.0      # UV2.x along; COLOR.r the side, g how near a weld
const BEAD := 1.0
const FACE := 2.0      # UV -1..1
const STEEL := 3.0

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "TorchHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = horn_mesh()
	mi.material_override = material()
	n.set_meta("card_time", 2.6)
	var own := _box(H.hull())
	var his := _box(hull)
	var k := clampf(float(his[1]) / float(own[1]), 0.5, 2.5) if float(own[1]) > 0.0 and float(his[1]) > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, float(his[0]) - float(own[0]) * k, 0) if not hull.is_empty() else Vector3.ZERO
	n.add_child(mi)
	return n


# [its top, its half width up where the horns stand]
static func _box(hull: PackedVector3Array) -> Array:
	var top := -INF
	var w := 0.0
	for p in hull:
		top = maxf(top, p.y)
	for p in hull:
		if p.y > top - 0.12:
			w = maxf(w, absf(p.x))
	return [top, w]


static func material() -> ShaderMaterial:
	return K.material("djinn_demon_horns", "shader_type spatial;\nrender_mode diffuse_burley;\n" + G.GLSL + Q.METAL + HEAT_GLSL + SHADER)


static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	for side: float in [-1.0, 1.0]:
		_horn(b, side)
	var to_bone := K.space("head")
	for i in b.v.size():
		b.v[i] = to_bone * b.v[i]
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


static func _horn(b, side: float) -> void:
	var fine := G.along(K.spline(G.mir(PATH, side), 120), 120)
	var at := func(t: float) -> Vector3:
		var f := clampf(t, 0.0, 1.0) * 120.0
		var k := mini(int(f), 119)
		return (fine[k] as Vector3).lerp(fine[k + 1], f - k)
	# where the rings go: closer by the joints, where each length is a little dented and ground back to the weld
	var ts := []
	var t := 0.0
	while t < 1.0:
		ts.append(t)
		var near := 1.0
		for q: float in JOINTS:
			near = minf(near, absf(t - q))
		t += lerpf(0.016, 0.06, smoothstep(0.02, 0.1, near))
	ts.append(1.0)
	var path := ts.map(func(q): return at.call(q))
	var fr: Array = K.frames(path, Vector3(0, 0, 1))
	var sides := 16
	var cut := Vector3(CUT.x * side, CUT.y, CUT.z).normalized()
	var tip: Vector3 = at.call(1.0)
	var rings := []
	var uv2s := []
	var cols := []
	for i in ts.size():
		var q: float = ts[i]
		var seg := 0
		var near := 1.0
		for j in JOINTS.size():
			if q > JOINTS[j]:
				seg = j + 1
			near = minf(near, absf(q - JOINTS[j]))
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			# forged bar: eight flats, hammered, each length turned a little from the last
			var a2 := a + 0.3 * seg
			var flat := 1.0 / maxf(cos(fposmod(a2, PI / 4.0) - PI / 8.0), 0.9) * 0.955
			var r := K.curve(THICK, q) * flat * (1.0 - 0.10 * exp(-pow(near / 0.016, 2.0))) * (1.0 + 0.022 * (seg % 2))
			r *= 1.0 + 0.07 * (K.noise2(a * 1.9 + side * 3.0, q * 17.0) - 0.5)
			var p: Vector3 = (path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * r
			# (the end: sheared along the cut)
			var over := (p - tip).dot(cut)
			if over > 0.0 or i == ts.size() - 1:
				p -= (fr[i][2] as Vector3) * over / maxf((fr[i][2] as Vector3).dot(cut), 0.4)
			ring.append(p)
			cols.append(Color(0.5 + 0.5 * side, clampf(1.0 - near / 0.13, 0.0, 1.0), 0, 1))
		rings.append(ring)
		uv2s.append(Vector2(q, 0.0))
	b.group()
	b.paint(Color.WHITE, IRON)
	var base: int = b.v.size()
	b.tube(rings, false, uv2s, true)
	for i in b.v.size() - base:
		b.col[base + i] = cols[i] if i < cols.size() else cols[(i - cols.size()) * sides]
	# the cut: a lip of slag round it, the face a little hollow
	var last: Array = rings[-1]
	var c := Vector3.ZERO
	for p: Vector3 in last:
		c += p / sides
	var lip := []
	for j in sides + 1:
		var a := TAU * (j % sides) / sides
		lip.append((last[j % sides] as Vector3) * 1.0 + cut * 0.0015 + ((last[j % sides] as Vector3) - c) * (-0.05 + 0.04 * K.noise2(a * 3.0, side + 4.0)))
	b.group()
	b.paint(Color(0.5 + 0.5 * side, 0, 0.0), FACE)
	var lb: int = b.v.size()
	G.cord(b, lip, func(tt: float) -> float: return 0.0038 * (1.0 + 0.5 * K.noise2(tt * 17.0, side * 2.0)), 6, false)
	for i in range(lb, b.v.size()):
		b.uv[i] = Vector2(1.15, 0.0)
	b.group()
	var x := cut.cross(Vector3(0, 0, 1)).normalized()
	var y := x.cross(cut)
	var rows := []
	var uvs := []
	for i in 5:
		var k := i / 4.0
		var row := []
		var u := []
		for j in sides + 1:
			var p := c.lerp(last[j % sides], k)
			var v := ((last[j % sides] as Vector3) - c).normalized() * k
			row.append(p - cut * 0.0035 * (1.0 - k * k) + cut * 0.0012 * sin(k * 9.0))
			u.append(Vector2(v.dot(x), v.dot(y)))
		rows.append(row)
		uvs.append(u)
	b.grid(rows, func(_p: Vector3) -> Vector3: return cut, false, uvs)
	# the welds round the joints
	for w in JOINTS.size():
		var q: float = JOINTS[w]
		var p0: Vector3 = at.call(q)
		var d := ((at.call(q + 0.01) as Vector3) - (at.call(q - 0.01) as Vector3)).normalized()
		_ringweld(b, p0, d, K.curve(THICK, q) * 0.965, 0.0074, side, 20 - 2 * w, w)
	# the collar: a round plate bedded on his skull, a bead between it and the horn, rivets round it
	var n := ((at.call(0.06) as Vector3) - (at.call(0.0) as Vector3)).normalized()
	n = (n + Vector3(0.0, 0.35, 0.0)).normalized()
	var foot: Vector3 = at.call(0.0) + n * 0.021
	b.paint(Color(0.5 + 0.5 * side, 0.45, 0), IRON)
	var prof := []
	for e: Array in [[-0.03, 0.066], [-0.004, 0.0655], [0.0015, 0.062], [0.005, 0.055], [0.007, 0.046]]:
		prof.append(e)
	var cb: int = b.v.size()
	G.lathe(b, foot, n, prof, 22, false)
	for i in range(cb, b.v.size()):
		b.uv2[i] = Vector2(0.0, 0.0)
	_ringweld(b, foot + n * 0.0085, n, 0.0485, 0.0085, side, 18, 5)
	var s := n.cross(Vector3(0.1, 0.2, 0.95)).normalized()
	var u2 := s.cross(n)
	for k in 7:
		var a := TAU * (k + 0.35) / 7.0
		var o := s * cos(a) + u2 * sin(a)
		b.paint(Color(0.5 + 0.5 * side, 0, 0), STEEL)
		G.lathe(b, foot + o * 0.0592 + n * 0.0015, (n + o * 0.45).normalized(), [[-0.002, 0.0066], [0.0022, 0.0062], [0.0044, 0.004], [0.0052, 0.0004]], 7, false)


static func _ringweld(b, c: Vector3, d: Vector3, R: float, r: float, side: float, n: int, k: int) -> void:
	var s := d.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var u := s.cross(d)
	var rows := []
	var uvs := []
	var uv2s := []
	for i in n + 1:
		var a := TAU * (i % n) / n
		var o := s * cos(a) + u * sin(a)
		var wob := d * 0.0032 * sin(a * 3.0 + k * 2.0 + side)
		var rr := r * (0.9 + 0.3 * K.noise2(a * 2.2, k * 3.0 + side))
		var row := []
		var uu := []
		var u2 := []
		for j in 7:
			var e := TAU * j / 6.0
			row.append(c + wob + o * (R + cos(e) * rr * 0.9) + d * sin(e) * rr * 1.15)
			uu.append(Vector2(j / 6.0 + 0.25, 0))
			u2.append(Vector2(float(i) / n * roundf(TAU * R / (r * 1.1)), 0))
		rows.append(row)
		uvs.append(uu)
		uv2s.append(u2)
	b.group()
	b.paint(Color(0.5 + 0.5 * side, 1, 0), BEAD)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var q := p - c
		q -= d * q.dot(d)
		return p - (c + q.normalized() * R), false, uvs, uv2s)


const HEAT_GLSL := """
// how hot the cut is: a low breath, and on each horn in turn a flare that comes up fast and dies back slowly
float heat(float left, float time) {
	float t = mod(time - 5.2 * left, 10.4);
	float flare = smoothstep(0.0, 1.3, t) * (1.0 - smoothstep(1.6, 6.5, t));
	return 0.62 + 0.05 * sin(time * 0.9 + left * 2.0) + 0.38 * flare;
}
// the heat on its way up the horn just before the flare: where it is now (0 foot .. 1 cut), and how strong
vec2 rising(float left, float time) {
	float t = mod(time - 5.2 * left, 10.4);
	float u = (t - 7.6) / 2.8;
	return vec2(u * 1.15 - 0.05, smoothstep(0.0, 0.15, u));
}
vec3 glowing(float k) {
	vec3 c = mix(vec3(0.10, 0.02, 0.03), vec3(0.62, 0.07, 0.03), smoothstep(0.0, 0.3, k));
	c = mix(c, vec3(1.0, 0.40, 0.05), smoothstep(0.28, 0.6, k));
	c = mix(c, vec3(1.0, 0.78, 0.30), smoothstep(0.6, 0.85, k));
	return mix(c, vec3(1.0, 0.96, 0.80), smoothstep(0.85, 1.05, k));
}
"""

const SHADER := """
varying vec3 lp;
varying float part;
varying vec4 vc;
void vertex() { lp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR; }
void fragment() {
	vec3 c; float h = 0.0; float shine = 0.9; vec3 tint = vec3(0.7, 0.8, 1.0); float rough = 0.42;
	vec3 emit = vec3(0.0);
	float left = step(0.5, vc.r);
	float hot = heat(left, TIME);
	vec2 up = rising(left, TIME);
	float px = length(fwidth(VERTEX));
	float m = fbm(lp * 32.0);
	float along = UV2.x;
	if (part < 0.5) {
		float pit = smoothstep(0.35, 0.85, fbm(lp * 52.0 + 8.0));
		// the colors a torch leaves, either side of every weld and down from the cut
		float end = smoothstep(0.80, 0.985, along);
		float t = clamp(max(vc.g * 0.95, end * 1.0) + 0.22 * (m - 0.5), 0.0, 1.0);
		c = temper(t) * (0.66 + 0.5 * m);
		c = mix(c, vec3(0.07, 0.065, 0.08), pit * 0.6);
		c = mix(c, vec3(0.06, 0.05, 0.055), smoothstep(0.955, 0.985, along) * 0.8);
		h = 0.0007 * m;
		shine = 0.85 * (1.0 - 0.3 * pit);
		tint = mix(tint, c * 2.0, 0.6);
		// red heat still in the last of it
		float red = smoothstep(0.90, 1.0, along) * hot;
		emit = L(glowing(red * 0.62)) * red * 0.8;
		float wave = exp(-pow(abs(along - up.x) / 0.13, 2.0)) * up.y;
		emit += L(glowing(0.22 + 0.16 * wave)) * wave * (0.2 + 0.6 * m) * 0.35;
	} else if (part < 1.5) {
		float k = mix(coins(UV2.x, UV.x), 0.6, smoothstep(0.35, 1.2, fwidth(UV2.x)));
		c = mix(vec3(0.11, 0.09, 0.11), vec3(0.50, 0.49, 0.54), k);
		c = mix(c, vec3(0.42, 0.30, 0.52), 0.4 * vn(lp * 50.0));
		h = 0.0026 * k;
		shine = 0.9 * k;
		tint = vec3(0.95, 0.93, 1.0);
		rough = 0.36;
	} else if (part < 2.5) {
		// the cut: hottest at the heart, the torch's scores across it, scale cracking over the rim as it cools
		float r = length(UV);
		float score = 0.5 + 0.5 * sin((UV.y + 0.16 * UV.x * UV.x + 0.06 * vn(lp * 90.0)) * 34.0);
		score = mix(score, 0.5, smoothstep(0.3, 1.0, fwidth(UV.y) * 6.0));
		float k = hot * (1.12 - 0.50 * r * r) + 0.13 * (score - 0.5) + 0.20 * (vn(lp * 75.0 + vec3(0.0, TIME * 0.25, 0.0)) - 0.5);
		float scale = smoothstep(0.50, 0.74, vn(lp * 64.0 + 3.0) + 0.55 * smoothstep(0.55, 1.1, r) - 0.25 * hot);
		k *= 1.0 - 0.72 * scale;
		if (r > 1.1) { k = hot * 0.48 * vn(lp * 60.0) ; }
		c = glowing(k) * 0.6;
		c = mix(c, vec3(0.06, 0.05, 0.055), scale * 0.8);
		emit = L(glowing(k)) * (0.55 + 1.15 * k);
		h = 0.0012 * score + 0.0015 * scale;
		shine = 0.0; rough = 0.7;
	} else {
		c = vec3(0.50, 0.52, 0.57) * (0.7 + 0.35 * m);
		tint = vec3(0.92, 0.96, 1.0); rough = 0.3;
	}
	NORMAL = bump(normalize(NORMAL), VERTEX, h, 1.0 - 0.65 * smoothstep(0.0015, 0.006, px));
	vec3 nn = normalize(NORMAL);
	float r_ = seen(mirror(INV_VIEW_MATRIX, normalize(VIEW), nn));
	vec3 lin = L(clamp(c, 0.0, 1.0));
	lin = mix(lin, L(clamp(c * (0.35 + 1.15 * r_), 0.0, 1.0)) + L(tint) * pow(max(r_, 0.0), 3.0) * 0.16, shine);
	ALBEDO = lin;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	RIM = 0.15;
	RIM_TINT = 0.5;
	EMISSION = emit;
}
"""
