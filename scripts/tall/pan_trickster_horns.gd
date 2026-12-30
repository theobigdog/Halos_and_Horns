# The Pan-Pipe Prankster's crown, "horns_pan" (pan_trickster.gd): a pair of curling ram's horns. Each grows from the
# top of his head among his curls, sweeps up, out and back, curls down behind and round under itself and comes
# round and up to its tip inside the turn, clear of his goat ears below; thick at the root, ridged all along (the
# growth rings standing proud), a keel along the outer curve; cream-tan horn with dark grooves, darker and worn at
# the root, the tips paler. Built on his own head (pan_trickster_head.gd: the roots sunk into his hair) and fitted to
# any other head the hull describes (scaled to its width, set on its top), as gloat_horns.gd's are. Model space, then
# the head bone's space (the crown rides a BoneAttachment3D).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const H = preload("res://scripts/tall/pan_trickster_head.gd")

# The coil (his left; x mirrored), from HEAD_C: round a centre above and behind his ear, in a plane along his head's
# side; from the root up over the top, back, down behind and forward under, curling up to the tip inside the turn.
const COIL_C := Vector2(0.1, -0.035)     # (y, z)
const COIL_R := 0.113
const PSI0 := 0.72                        # where it starts round the coil (radians from the front, toward the top)
const TAU_C := 6.45                       # how far round it goes
const TILT := 0.5
const R0 := 0.025
const R1 := 0.0025
const RINGS := 26.0

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "PanHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = horn_mesh()
	mi.material_override = K.material("pan_horns", SHADER)
	var own := H.hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := clampf(hs / hs0, 0.5, 2.5) if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


static func coil(t: float, side: float) -> Vector3:
	var psi := PSI0 + TAU_C * t
	var r := COIL_R * (1.0 - 0.56 * t)
	var x := 0.075 + 0.135 * smoothstep(0.0, 0.55, t) + 0.035 * t
	var dz := r * cos(psi)
	# (the coil's plane turned to face out and forward: its front swings in toward the temple, its back out)
	x -= dz * TILT * smoothstep(0.05, 0.35, t)
	return Vector3(x * side, COIL_C.x + r * sin(psi), COIL_C.y + dz)


# UV2.x along the horn (0 root .. 1 tip), UV.x round it.
static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var s0 := coil(0.0, side)
		var d := s0.normalized()
		var root: Vector3 = H.HEAD_C + d * (H.hair_r(d) - 0.022)
		var pts := [to_bone * root]
		for k in 17:
			pts.append(to_bone * (H.HEAD_C + coil(float(k) / 16.0, side)))
		var path := K.spline(pts, 56)
		var cnt := path.size()
		var fr: Array = K.frames(path, to_bone.basis * Vector3(side, 0, 0))
		var acc := [0.0]
		for i in range(1, cnt):
			acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
		var total: float = acc[cnt - 1]
		var rings := []
		var uv2s := []
		var sides := 12
		var inv := to_bone.affine_inverse()
		for i in cnt:
			var t := float(acc[i]) / total
			var p: Vector3 = path[i]
			# (the keel: on the outer side of the turn, away from the coil's centre; the inner face flatter)
			var pm: Vector3 = inv * p - H.HEAD_C
			var cen: Vector3 = to_bone * (H.HEAD_C + Vector3(pm.x, COIL_C.x, COIL_C.y))
			var outv := (p - cen).normalized()
			var ring := []
			var rg := 1.0 + 0.045 * pow(absf(sin(t * RINGS * PI)), 0.6) * (1.0 - 0.7 * t)
			var r := lerpf(R0, R1, pow(t, 1.1)) * rg * (1.0 - 0.35 * pow(smoothstep(0.85, 1.0, t), 2.0))
			for j in sides:
				var a := TAU * j / sides
				var dir := (fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)
				var o := dir.dot(outv)
				var rr := r * (1.0 + 0.18 * pow(maxf(o, 0.0), 4.0) - 0.14 * maxf(-o, 0.0))
				ring.append(p + dir * rr)
			rings.append(ring)
			uv2s.append(Vector2(t, 0.0))
		b.group()
		b.paint(Color(1, 1, 1, 1), 0.0)
		b.tube(rings, true, uv2s)
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec2 u2;
varying vec3 lp;
void vertex() {
	u2 = UV2;
	lp = VERTEX;
}
uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float hi(ivec3 c) { return float(hu(uvec3(c)) & 16777215u) / 16777215.0; }
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float t = u2.x;
	// cream-tan horn: dark in the grooves between the growth rings, the crests worn pale; darker toward the root
	float ring = 0.5 + 0.5 * cos(6.28318 * t * 26.0);
	float far_r = smoothstep(0.3, 1.0, fwidth(t * 26.0));
	float groove = mix(smoothstep(0.35, 0.0, ring), 0.25, far_r);
	float crest = mix(pow(ring, 5.0), 0.3, far_r);
	float g = n3(lp * 70.0);
	float fine = n3(vec3(t * 400.0, lp.y * 30.0, 1.0));
	fine = mix(fine, 0.5, smoothstep(0.3, 1.0, fwidth(t * 400.0)));
	vec3 c = mix(vec3(0.42, 0.33, 0.22), vec3(0.74, 0.64, 0.48), 0.55 + 0.3 * g);
	c = mix(c, vec3(0.86, 0.79, 0.64), crest * 0.3);
	c *= 1.0 - groove * 0.2;
	c *= 0.9 + 0.12 * fine;
	c = mix(c, c * vec3(0.62, 0.55, 0.48), smoothstep(0.2, 0.0, t));
	c = mix(c, vec3(0.88, 0.82, 0.68), smoothstep(0.82, 1.0, t) * 0.5);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.55, 0.35, crest);
	SPECULAR = 0.45;
}
"""
