# The Cursed Djinn's crown, "horns_torch" (djinn_demon.gd): two thick horns of thorny dark bone. They come out over his ears,
# swell, sweep round and up and lean in over his head, their points turned out again at the top; ringed all the way, each
# ring standing out of the one below, and a row of barbs under the outer bend. Every ten seconds or so a cold blue heat
# runs up between the rings of one horn and then the other (TIME). Model space, then the head bone's space.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/djinn_demon_look.gd")
const H = preload("res://scripts/tall/djinn_demon_head.gd")

# His left horn (x mirrored for the right)
const PATH := [Vector3(0.070, 2.158, 0.012), Vector3(0.140, 2.178, 0.004), Vector3(0.205, 2.222, -0.006), Vector3(0.228, 2.292, -0.008),
		Vector3(0.196, 2.360, 0.000), Vector3(0.148, 2.408, 0.012), Vector3(0.128, 2.458, 0.016), Vector3(0.146, 2.512, 0.006)]
const THICK := 0.062
const RINGS := 13
const SIDES := 12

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
	return K.material("djinn_demon_horns", "shader_type spatial;\nrender_mode diffuse_burley;\n" + G.GLSL + Q.MIRROR + SHADER)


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


static func _thick(t: float) -> float:
	return THICK * (0.80 + 0.28 * sin(PI * clampf(t / 0.55, 0.0, 1.0))) * (1.0 - 0.95 * pow(t, 2.1))


# COLOR.r its shade, g worn pale, b how deep between two rings, a the side; UV.y along it.
static func _horn(b, side: float) -> void:
	var fine := G.along(K.spline(PATH, 80), 260)
	fine = fine.map(func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z))
	var path := []
	var rad := []
	var look := []
	for i in RINGS:
		for q: Array in [[0.0, 0.84, 0.35, 1.0], [0.16, 1.04, 0.95, 0.2], [0.34, 1.10, 1.1, 0.0], [0.80, 0.98, 0.85, 0.1]]:
			var t := pow((i + float(q[0])) / RINGS, 0.93) * 0.97
			path.append(fine[int(t * 260.0)])
			rad.append(_thick(t) * float(q[1]))
			look.append([t, q[2], q[3]])
	path.append(fine[260])
	rad.append(0.0008)
	look.append([1.0, 1.1, 0.0])
	var fr: Array = K.frames(path, Vector3(0, 0, 1))
	var rings := []
	for i in path.size():
		var ring := []
		for j in SIDES:
			var a := TAU * j / SIDES
			# (each ring uneven, a keel along the outside)
			var r: float = float(rad[i]) * (1.0 + 0.10 * (K.noise2(cos(a) * 1.5 + i / 4 * 3.1, sin(a) * 1.5 + side * 4.0) - 0.5))
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * r)
		rings.append(ring)
	b.group()
	var base: int = b.v.size()
	b.tube(rings, false)
	for i in path.size():
		for j in SIDES:
			var t: float = look[i][0]
			b.col[base + i * SIDES + j] = Color(look[i][1], (0.15 + 0.75 * t) * float(look[i][1]), look[i][2], 0.5 + 0.5 * side)
			b.uv[base + i * SIDES + j] = Vector2(float(j) / SIDES, t)
	# the barbs, out of the underside of the bend
	for k in 6:
		var t := 0.10 + 0.075 * k
		var i := int(t * 260.0)
		var c: Vector3 = fine[i]
		var d := ((fine[i + 3] as Vector3) - (fine[i - 3] as Vector3)).normalized()
		var out := d.cross(Vector3(0, 0, 1)) * side
		out = (out - d * 0.35).normalized()
		var r := _thick(t)
		for z: float in ([0.35] if k % 2 == 0 else [-0.45]):
			var o := (out + Vector3(0, 0, z)).normalized()
			var s := o.cross(d).normalized()
			var u := o.cross(s)
			var l := 0.052 - 0.004 * absf(k - 2.0)
			var rr := []
			for q: Array in [[0.80, 0.0165], [1.05, 0.0130]]:
				var ring := []
				for j in 6:
					ring.append(c + o * r * float(q[0]) + (s * cos(TAU * j / 6.0) + u * sin(TAU * j / 6.0)) * float(q[1]))
				rr.append(ring)
			var tip := []
			for j in 6:
				tip.append(c + o * (r + l) + d * 0.012 + (s * cos(TAU * j / 6.0) + u * sin(TAU * j / 6.0)) * 0.0006)
			rr.append(tip)
			b.group()
			b.paint(Color(0.95, 0.55, 0.0, 0.5 + 0.5 * side), 0.0)
			var bb: int = b.v.size()
			b.tube(rr, false)
			for v in range(bb, b.v.size()):
				b.uv[v] = Vector2(0, t)


const SHADER := """
varying vec3 rp;
varying vec4 vc;
void vertex() { rp = CUSTOM0.xyz; vc = COLOR; }
void fragment() {
	float m = fbm(rp * 30.0);
	float gr = vn(vec3(UV.x * 60.0, UV.y * 34.0, 3.0));
	vec3 c = mix(vec3(0.060, 0.040, 0.055), vec3(0.245, 0.160, 0.165), clamp(0.05 + 0.6 * m + 0.35 * gr, 0.0, 1.0));
	c = mix(c, vec3(0.60, 0.40, 0.29), clamp(vc.g, 0.0, 1.0) * (0.30 + 0.45 * m));
	c *= mix(0.22, 1.0, clamp(vc.r, 0.0, 1.1));
	float h = 0.0011 * m + 0.0007 * gr;
	// the heat: up one horn, then the other
	float at = fract(TIME / 10.0 + 0.5 * step(0.5, vc.a)) * 3.2 - 0.3;
	float d = (UV.y - at) / 0.20;
	float heat = exp(-d * d) * smoothstep(0.35, 1.0, vc.b) * (0.7 + 0.5 * m);
	NORMAL = bump(normalize(NORMAL), VERTEX, h, 1.0 - 0.65 * smoothstep(0.0015, 0.006, length(fwidth(VERTEX))));
	float r_ = seen(mirror(INV_VIEW_MATRIX, normalize(VIEW), normalize(NORMAL)));
	vec3 lin = L(clamp(c, 0.0, 1.0));
	ALBEDO = mix(lin, L(clamp(c * (0.55 + 0.95 * r_), 0.0, 1.0)), 0.4);
	EMISSION = vec3(0.03, 0.34, 1.0) * heat * 1.5;
	AO = clamp(vc.r, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = 0.45;
	SPECULAR = 0.45;
	RIM = 0.25;
	RIM_TINT = 0.5;
}
"""
