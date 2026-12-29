# What the Hellish Well holds (Ted, Dec 18: "a hellish well probably doesn't have water coming from it"; the bones were
# "a cool idea, but poorly carried out"): slow lava under a cooling crust, and the dead that went in.
#   own_lava  the shaft's surface, the bucket's. Plates of crust with ropy folds,
#             the cracks between them glowing; hot rings where a bone or the shaft wall meets it (SEGS: keep them with
#             bones()). Vertex colour r = how hot (1 the well, less for what has spilled and is cooling). UV + UV2.x = a
#             bubble's offset from its middle, UV2.y = 1 + its phase (0: no bubble): it swells, bursts and starts again.
#   own_bone  flora_bones.gd's real bones: clean above, scorched brown, then char with embers in it down to the lava.
# All in well.gd's raw space (its F). Colours as seen, turned to linear once at the end.
extends RefCounted

const FB = preload("res://scripts/flora_bones.gd")
const Flora = preload("res://scripts/flora.gd")
const FIT := Vector3(1.000256, 1.006294, 0.974048)
const LY := 0.86          # the lava's level (raw; well.gd's TAR_Y)

const NOISE := """
shader_type spatial;
varying vec3 vp;
varying vec3 on;
varying float bub;
float hh(ivec3 p) {
	uint n = uint(p.x) * 73856093u ^ uint(p.y) * 19349663u ^ uint(p.z) * 83492791u;
	n = (n ^ (n >> 13u)) * 1274126177u;
	n ^= n >> 16u;
	return float(n & 0xffffu) / 65535.0;
}
float vn(vec3 x) {
	vec3 f = floor(x);
	ivec3 i = ivec3(f);
	vec3 u = x - f;
	u = u * u * (3.0 - 2.0 * u);
	return mix(mix(mix(hh(i), hh(i + ivec3(1, 0, 0)), u.x), mix(hh(i + ivec3(0, 1, 0)), hh(i + ivec3(1, 1, 0)), u.x), u.y),
		mix(mix(hh(i + ivec3(0, 0, 1)), hh(i + ivec3(1, 0, 1)), u.x), mix(hh(i + ivec3(0, 1, 1)), hh(i + ivec3(1, 1, 1)), u.x), u.y), u.z);
}
vec3 bump(vec3 n, vec3 v, float h) {
	vec3 dx = dFdx(v);
	vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * n - g * smoothstep(10.0, 3.0, -v.z) + n * 1e-9);
}
"""

const LAVA := NOISE + """
// where the bones go in: from xz to xz, and how thick
const vec4 SEGS[6] = vec4[6](vec4(0.04, 0.1, 0.04, 0.12), vec4(-0.5, -0.45, -0.1, -0.45), vec4(-0.5, -0.2, -0.1, -0.2),
	vec4(0.41, 0.24, 0.44, 0.25), vec4(-0.46, 0.215, -0.5, 0.23), vec4(0.05, -0.62, 0.3, -0.53));
const float THICK[6] = float[6](0.12, 0.012, 0.012, 0.025, 0.03, 0.015);

void vertex() {
	bub = step(0.5, UV2.y);
	if (UV2.y > 0.5) {
		float t = fract(TIME / 8.0 + UV2.y);
		float s = smoothstep(0.0, 0.8, t) * (1.0 - smoothstep(0.94, 0.97, t));
		VERTEX -= vec3(UV.x, UV2.x, UV.y) * (1.0 - s);
	}
	vp = VERTEX;
	on = NORMAL;
}
// plates: x the distance to the nearest crack, y the plate's own number
vec2 plates(vec2 p) {
	ivec2 c = ivec2(floor(p));
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			ivec3 q = ivec3(c + ivec2(i, j), 3);
			vec2 o = vec2(float(i), float(j)) + 0.15 + 0.7 * vec2(hh(q), hh(q + ivec3(0, 0, 9))) - f;
			float d = length(o);
			if (d < a) {
				b = a;
				a = d;
				id = hh(q + ivec3(0, 0, 21));
			} else if (d < b) {
				b = d;
			}
		}
	}
	return vec2(b - a, id);
}
void fragment() {
	float r = length(vp.xz);
	float well = step(r, 0.83) * step(0.5, vp.y) * step(vp.y, 0.93 + bub);
	float flatish = step(0.5, on.y);
	vec2 p;
	float size = 6.5;
	if (well > 0.5 || flatish > 0.5) {
		p = vp.xz;
		if (well > 0.5) {
			float an = TIME * 0.012;
			p = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * p;
		} else {
			size = 11.0;
		}
	} else {
		p = vec2(atan(vp.z, vp.x) * 1.2, vp.y * 0.6 + TIME * 0.006);
		size = 15.0;
	}
	float t = TIME * 0.06;
	p += 0.1 * (vec2(vn(vec3(p * 7.0, t)), vn(vec3(p * 7.0 + 31.0, t))) - 0.5);
	p += 0.022 * (vec2(vn(vec3(p * 34.0, 1.0)), vn(vec3(p * 34.0 + 17.0, 1.0))) - 0.5);
	vec2 a = plates(p * size);
	vec2 b = plates(p * size * 2.9 + 5.0);
	float n = smoothstep(0.22, 0.78, vn(vec3(p * 4.6, t * 1.5)));   // (where it is open, where it has skinned over)
	float n2 = vn(vec3(p * 60.0, 2.0));
	float n3 = vn(vec3(p * 170.0, 5.0));
	float hot = smoothstep(mix(0.05, 0.5, n * n), 0.0, a.x) * mix(0.28, 1.0, n);
	hot = max(hot, smoothstep(0.1, 0.0, b.x) * smoothstep(0.5, 0.95, n) * 0.6);
	float near = 0.0;
	if (well > 0.5) {
		for (int i = 0; i < 6; i++) {
			vec2 s = SEGS[i].zw - SEGS[i].xy;
			float k = clamp(dot(vp.xz - SEGS[i].xy, s) / max(dot(s, s), 1e-5), 0.0, 1.0);
			near = max(near, smoothstep(0.06, 0.0, length(vp.xz - SEGS[i].xy - s * k) - THICK[i] + (n2 - 0.5) * 0.03));
		}
		near = max(near, step(vp.y, 0.872) * smoothstep(0.05, 0.005, 0.79 - r + (n2 - 0.5) * 0.03) * 0.8);
	}
	hot = max(hot, near * 0.85);
	hot = mix(hot, 0.35 + 0.65 * smoothstep(0.35, 0.65, vn(vp * 40.0)), bub);
	float temp = hot * COLOR.r * (0.85 + 0.15 * sin(TIME * 0.7 + n * 9.0 + a.y * 6.0));
	vec3 g = mix(vec3(0.3, 0.008, 0.0), vec3(1.0, 0.16, 0.008), smoothstep(0.08, 0.5, temp));
	g = mix(g, vec3(1.0, 0.55, 0.12), smoothstep(0.55, 1.0, temp));
	// the crust: ropy folds running round each plate
	float rope = sin(a.x * 34.0 + n2 * 3.5 + a.y * 20.0);
	vec3 c = mix(vec3(0.15, 0.12, 0.105), vec3(0.24, 0.19, 0.165), a.y) * (0.65 + 0.6 * n3) * (0.85 + 0.15 * rope);
	c = mix(c, vec3(0.3, 0.07, 0.03), smoothstep(0.0, 0.3, temp) * 0.8);
	float h = smoothstep(0.0, 0.35, a.x) * 0.012 + rope * 0.0012 + n3 * 0.0025 + n2 * 0.003;
	NORMAL = bump(NORMAL, VERTEX, h);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	EMISSION = g * smoothstep(0.02, 0.3, temp) * (0.35 + 1.5 * temp);
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
}
"""

const BONE := NOISE + """
void vertex() {
	vp = VERTEX;
}
void fragment() {
	float k = vp.y - 0.8654;
	float inw = step(length(vp.xz), 0.97) * step(-0.25, k);
	float n = vn(vp * 34.0) * 0.6 + vn(vp * 85.0) * 0.4;
	float n3 = vn(vp * 300.0);
	vec3 c = COLOR.rgb * (0.62 + 0.5 * n) * (0.88 + 0.2 * n3);
	float brown = inw * smoothstep(0.3, 0.1, k + (n - 0.5) * 0.14);
	c = mix(c, vec3(0.34, 0.19, 0.09) * (0.7 + 0.5 * n3), brown * 0.6);
	float ch = inw * smoothstep(0.075, 0.025, k + (n - 0.5) * 0.07);
	c = mix(c, vec3(0.1, 0.08, 0.075) * (0.6 + 0.8 * n3), ch * 0.95);
	float lip = inw * smoothstep(0.045, 0.0, k + (n - 0.5) * 0.04);
	float crack = smoothstep(0.035, 0.0, abs(vn(vp * 48.0 + 9.0) - 0.5)) * ch * smoothstep(0.11, 0.02, k);
	EMISSION = vec3(1.0, 0.2, 0.015) * (lip * 1.1 + crack * 0.8) * (0.85 + 0.15 * sin(TIME * 0.9 + n * 8.0));
	NORMAL = bump(NORMAL, VERTEX, n * 0.0035 + n3 * 0.0012 - crack * 0.002);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
}
"""

static var _mats := {}


static func material(bucket: String) -> Material:
	if not _mats.has(bucket):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(LAVA if bucket == "own_lava" else BONE)
		var m := ShaderMaterial.new()
		m.shader = sh
		_mats[bucket] = m
	return _mats[bucket]


# The lava's light on the shaft, the bones, the boards and up under the roof.
static func light(root: Node3D) -> void:
	var l := OmniLight3D.new()
	l.name = "LavaGlow"
	l.position = Vector3(0.1, LY + 0.17, -0.1)   # (under the coping's top: it lights the shaft, not the rim)
	l.light_color = Color(1.0, 0.36, 0.1)
	l.light_energy = 0.9
	l.omni_range = 2.6
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.shadow_enabled = false
	root.add_child(l)


# Bubbles swelling through the crust, clear of the bones: [x, z, radius, phase].
static func bubbles(k, st: SurfaceTool) -> void:
	k.grp(st)
	for e: Array in [[-0.22, 0.4, 0.075, 0.0], [0.45, -0.03, 0.06, 0.37], [0.12, -0.2, 0.05, 0.62], [-0.6, -0.02, 0.05, 0.18], [0.3, 0.46, 0.05, 0.8], [0.4, -0.35, 0.065, 0.5]]:
		var c := Vector3(e[0], LY - 0.004, e[1])
		var r: float = e[2]
		var pt := func(i: int, j: int) -> Vector3:
			var a := PI * 0.5 * i / 4.0
			var b := TAU * j / 12.0
			return Vector3(cos(a) * cos(b) * r, sin(a) * r * 0.75, cos(a) * sin(b) * r)
		for i in 4:
			for j in 12:
				var q := [pt.call(i, j), pt.call(i, j + 1), pt.call(i + 1, j + 1), pt.call(i + 1, j)]
				for f: Array in ([[0, 1, 2], [0, 2, 3]] if i < 3 else [[0, 1, 2]]):
					var A: Vector3 = q[f[0]]
					var B: Vector3 = q[f[1]]
					var C: Vector3 = q[f[2]]
					if (B - A).cross(C - A).dot(A + B + C) > 0.0:
						var s := B
						B = C
						C = s
					for p: Vector3 in [A, B, C]:
						st.set_color(Color.WHITE)
						st.set_uv(Vector2(p.x, p.z))
						st.set_uv2(Vector2(p.y, 1.0 + float(e[3])))
						st.add_vertex((c + p) * FIT)
	st.set_uv2(Vector2.ZERO)   # (what the Kit adds after this never sets it)


# ---------------------------------------------------------------- the bones

# Pour a bag of bones into the Kit's bucket, its creases kept (corners share a smoothing group by their normal).
static func _pour(k, b: Flora.Bag) -> void:
	_close(b)
	var st: SurfaceTool = k.st("own_bone")
	for i in b.ix:
		var n := b.n[i]
		st.set_smooth_group(hash(Vector3i((n * 50.0).round())) & 0x3fffffff)
		st.set_color(b.c[i])
		st.add_vertex(b.v[i] * FIT)
	k.grp(st)


# Cap every small open loop in the bag (flora_bones' shafts end open, meant to hide in their knobs; a femur's knee
# and a grass bone's end showed their insides between the knobs): a flat fan from the loop's middle, wound to match.
# (Dec 20)
static func _close(b: Flora.Bag) -> void:
	var wid := {}      # position key -> weld id
	var wpos := []
	var wv := PackedInt32Array()   # bag vertex -> weld id
	for i in b.v.size():
		var key := Vector3i((b.v[i] * 100000.0).round())
		if not wid.has(key):
			wid[key] = wpos.size()
			wpos.append(b.v[i])
		wv.append(wid[key])
	var edges := {}    # Vector2i(a, b) of weld ids, as wound
	var col := {}      # weld id -> a colour there
	for t in range(0, b.ix.size(), 3):
		for q in 3:
			var a: int = wv[b.ix[t + q]]
			var c: int = wv[b.ix[t + (q + 1) % 3]]
			edges[Vector2i(a, c)] = true
			col[a] = b.c[b.ix[t + q]]
	var nxt := {}      # an open edge a -> c (the cap runs c -> a)
	var bad := {}
	for e: Vector2i in edges:
		if edges.has(Vector2i(e.y, e.x)):
			continue
		if nxt.has(e.x):
			bad[e.x] = true
		nxt[e.x] = e.y
	var done := {}
	for s: int in nxt:
		if done.has(s):
			continue
		var loop := []
		var cur := s
		var ok := true
		while true:
			if done.has(cur) or bad.has(cur) or not nxt.has(cur) or loop.size() > 16:
				ok = false
				break
			done[cur] = true
			loop.append(cur)
			cur = nxt[cur]
			if cur == s:
				break
		if not ok or loop.size() < 3:
			continue
		var mid := Vector3.ZERO
		for w: int in loop:
			mid += wpos[w]
		mid /= loop.size()
		var nrm := Vector3.ZERO
		var big := 0.0
		for i in loop.size():
			var p0: Vector3 = wpos[loop[i]]
			var p1: Vector3 = wpos[loop[(i + 1) % loop.size()]]
			nrm += (p0 - mid).cross(p1 - mid)   # (cap triangle p1, p0, mid faces this way, as Bag.tri winds)
			big = maxf(big, p0.distance_to(mid))
		if big > 0.08 or nrm.length() < 1e-9:
			continue
		nrm = nrm.normalized()
		var cc: Color = col[loop[0]]
		var m := b.put(mid, nrm, cc, Vector2.ZERO)
		var ids := []
		for w: int in loop:
			ids.append(b.put(wpos[w], nrm, cc, Vector2.ZERO))
		for i in loop.size():
			b.ix.append_array([ids[(i + 1) % loop.size()], ids[i], m])


# x along d, y as near up as it goes.
static func _along(d: Vector3, roll := 0.0) -> Basis:
	var x := d.normalized()
	var z := x.cross(Vector3.UP).normalized()
	return Basis(x, z.cross(x), z) * Basis(Vector3.RIGHT, roll)


static func bones(k, col: Color) -> void:
	var b := Flora.Bag.new()
	# the skull, tipped back, sunk past its ears: it looks at whoever leans over
	FB.skull(b, Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, -0.55), Vector3(0.04, LY + 0.115, 0.08)), 1.9)
	# a ribcage on its back, the ribs closing over nothing
	for i in 6:
		var x := -0.5 + i * 0.08
		var R: float = [0.125, 0.145, 0.15, 0.148, 0.135, 0.11][i]
		for sg: float in [-1.0, 1.0]:
			var pts := []
			var rz := []
			var ry := []
			var cl := []
			var end := 1.25 if not (i == 3 and sg > 0.0) else 0.15   # (one snapped)
			for j in 9:
				var t := j / 8.0
				var a := lerpf(-1.1, end, t)
				pts.append(Vector3(x + 0.035 * sin(t * PI), LY + 0.065 + R * sin(a), -0.325 + sg * R * cos(a)))
				rz.append(0.0095 - 0.002 * t)
				ry.append(0.0058)
				cl.append(0.6)
			FB.shaft(b, pts, rz, ry, cl, col.darkened(0.05 * (i % 3)), 6, 2, Vector3.RIGHT)
	# a thigh bone stuck in it, its knuckles on the rim
	var p0 := Vector3(0.28, 0.78, 0.2)
	var p1 := Vector3(0.82, 1.125, 0.34)
	FB.femur(b, Transform3D(_along(p1 - p0, 0.5), (p0 + p1) * 0.5), p0.distance_to(p1) / 0.45, col, 10)
	# an arm bone afloat
	FB.humerus(b, Transform3D(Basis(Vector3.UP, 0.34), Vector3(0.18, LY + 0.004, -0.58)), 1.1, col.darkened(0.05), 8)
	# one that nearly got out: the forearm, the hand over the rim
	var d := Vector3(cos(2.7), 0, sin(2.7))
	var s := Vector3(-d.z, 0, d.x)
	var up := Vector3.UP
	var w := d * 0.71 + up * 1.103
	var e := d * 0.4 + up * 0.7
	FB.tibia(b, Transform3D(_along(w - e, 0.3), (w + e) * 0.5), w.distance_to(e) / 0.4, col, 9)
	for q: Array in [[-0.018, 0.012], [0.006, 0.02], [0.026, 0.01]]:
		FB.knob(b, w + s * float(q[0]) + d * float(q[1]) + up * 0.004, Vector3(0.015, 0.012, 0.015), col.darkened(0.08), 0.2, Basis(), 7, 5, 0.2, float(q[0]) * 50.0)
	for f in 4:
		var o: float = [-0.05, -0.017, 0.017, 0.048][f]
		var ln: float = [0.88, 1.0, 1.05, 0.95][f]
		var P := func(out: float, y: float, sp: float) -> Vector3: return d * (0.735 + out * ln) + up * y + s * o * sp
		var j0: Vector3 = P.call(0.0, 1.108, 0.6)
		var j1: Vector3 = P.call(0.085, 1.128, 1.1)
		var j2: Vector3 = P.call(0.15, 1.126, 1.35)
		var j3: Vector3 = P.call(0.195, 1.098, 1.5)
		var j4: Vector3 = P.call(0.212, 1.066, 1.55)
		FB.phalanx(b, j0, j1, 0.0072, col, 7)
		FB.phalanx(b, j1, j2, 0.0068, col.lightened(0.03), 7)
		FB.phalanx(b, j2, j3, 0.0062, col, 7)
		FB.phalanx(b, j3, j4, 0.0056, col.darkened(0.08), 7, true)
	var t0 := w + s * 0.03
	var t1 := d * 0.765 + s * 0.075 + up * 1.105
	var t2 := d * 0.81 + s * 0.1 + up * 1.095
	FB.phalanx(b, t0, t1, 0.0078, col, 7)
	FB.phalanx(b, t1, t2, 0.007, col, 7)
	FB.phalanx(b, t2, t2 + d * 0.03 + s * 0.008 - up * 0.03, 0.006, col.darkened(0.08), 7, true)
	_pour(k, b)


# A few bones lying in the grass at c.
static func grass_bones(k, c: Vector3, col: Color) -> void:
	var b := Flora.Bag.new()
	for e: Array in [[0.5, Vector3(0, 0, 0)], [-0.6, Vector3(0.03, 0.03, 0.05)], [1.7, Vector3(-0.1, 0.0, 0.12)]]:
		var from := b.v.size()
		var xf := Transform3D(Basis(Vector3.UP, e[0]), Vector3.ZERO)
		if float(e[0]) == 0.5:
			FB.femur(b, xf, 0.8, col.darkened(0.06), 7)
		elif float(e[0]) < 0.0:
			FB.tibia(b, xf, 0.8, col.darkened(0.06), 7)
		else:
			FB.humerus(b, xf, 0.8, col.darkened(0.06), 7)
		FB.rest(b, from)
		FB.place(b, from, Transform3D(Basis(), c + (e[1] as Vector3)))
	_pour(k, b)
