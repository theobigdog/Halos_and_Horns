# Bat wings: a small wing standing up on each side of the head: a forearm out of a ruff of dark fur, a hooked thumb at the
# wrist, four long black fingers with knuckles spread from there, and thin red skin stretched between them down to the arm,
# veined, lit through by the light, scalloped along its edge and torn in a few old places. The fingers close and open a little.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_batwing"
const CROWN_LABEL := "Bat Wings"

# the wing is drawn flat (x outward, y up), then turned back by SWEEP and leaned back a little
const SWEEP := 0.5
const LEAN := 0.09
const WRIST := Vector2(0.006, 0.112)
const ELBOW := Vector2(-0.01, 0.05)
const FOOT := Vector2(0.004, -0.006)       # where the skin comes down to at the head
# the fingers' tips, how much each is bowed, and how thick it is at the wrist
const FINGERS := [[Vector2(0.034, 0.292), 0.013, 0.0098], [Vector2(0.133, 0.25), 0.017, 0.0072], [Vector2(0.189, 0.163), 0.018, 0.0068], [Vector2(0.171, 0.06), 0.017, 0.0064]]
const DIP := [0.2, 0.2, 0.2, 0.3]          # how deep each stretch of skin is scooped out between its fingers' tips
const JOINTS := [0.36, 0.7]
# the parts, as the shader knows them
const SKIN := 0.0
const BONE := 1.0
const CLAW := 2.0
const FUR := 3.0

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var w := _place(WRIST)
	var n: Node3D = C.pair("BatwingHorns", hull, Vector3(0.52, 0.85, 0.02), 0.016, _wing,
			C.mat("batwing", SHADER, {"wrist": w, "axis": (_place(WRIST + Vector2(1, 0)) - w).cross(_place(WRIST + Vector2(0, 1)) - w).normalized(),
			"skin_": "#870e16", "deep": "#36070f", "thin": "#e8421f", "vein": "#33040b", "black_": "#1d181b", "worn": "#64514f", "horn": "#bba688", "fur": "#1d1113", "fur2": "#5e322e"},
			"diffuse_burley, cull_disabled, alpha_to_coverage"))
	for mi: MeshInstance3D in n.get_children():
		mi.extra_cull_margin = 0.05
	return n


# A point of the flat drawing in the horn's own space (his left side), `z` in front of the wing's plane.
static func _place(p: Vector2, z := 0.0) -> Vector3:
	return Vector3(p.x * cos(SWEEP) + z * sin(SWEEP), p.y, -p.x * sin(SWEEP) + z * cos(SWEEP) - p.y * LEAN)


# A place along a finger (f 0..3) or along the arm (4), from the wrist (0) to its end (1).
static func _ray(f: int, u: float) -> Vector2:
	if f > 3:
		var e := WRIST.lerp(FOOT, u)
		return e + Vector2(-0.014, 0) * sin(PI * u)
	var tip: Vector2 = FINGERS[f][0]
	var d := tip - WRIST
	return WRIST + d * u + d.orthogonal().normalized() * -float(FINGERS[f][1]) * (sin(PI * pow(u, 0.85)))


# The skin between finger k and the next: v across, u out from the wrist.
static func _skin(k: int, v: float, u: float) -> Vector3:
	var e := u * (1.0 - float(DIP[k]) * pow(sin(PI * v), 0.8))
	var p := _ray(k, e).lerp(_ray(k + 1, e), v)
	# hollow between the fingers, with a long fold or two running out from the wrist
	var z := -0.02 * sin(PI * v) * sin(PI * minf(e * 0.62 + 0.05, 1.0)) + 0.0022 * sin(v * TAU * 2.0 + k) * e * sin(PI * v)
	return _place(p, z)


static func _wing(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var m := func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)
	var id := 0.0 if side > 0.0 else 1.0
	# the skin
	for k in 4:
		var rows := []
		var uvs := []
		var uv2s := []
		for i in 10:
			var u := lerpf(0.03, 1.0, pow(i / 9.0, 0.85))
			var row := []
			var uvr := []
			var uv2r := []
			for j in 13:
				var v := j / 12.0
				row.append(m.call(_skin(k, v, u)))
				uvr.append(Vector2(v, u))
				uv2r.append(Vector2(k + v, u))
			rows.append(row)
			uvs.append(uvr)
			uv2s.append(uv2r)
		b.group()
		b.paint(Color(id, k / 4.0, 0), SKIN)
		C.cloth(b, rows, uvs, uv2s)
	# the fingers: knuckles at two joints, a small claw at the end of each
	for f in 4:
		var pts := []
		for i in 17:
			var u := i / 16.0 * 1.0
			pts.append(m.call(_place(_ray(f, u), 0.001)))
		var far: Vector2 = _ray(f, 1.0) + (_ray(f, 1.0) - _ray(f, 0.95)).normalized() * 0.012
		pts.append(m.call(_place(far, -0.002)))
		var r0: float = FINGERS[f][2]
		_bone(b, pts, 8 if f == 0 else 7, func(t: float) -> float:
			var r := r0 * lerpf(1.0, 0.3, pow(t, 0.75))
			for q: float in JOINTS:
				r *= 1.0 + 0.55 * exp(-pow((t - q * 0.955) / 0.03, 2.0))
			return r * (1.0 - 0.9 * smoothstep(0.93, 1.0, t)), BONE, Color(id, 0.2 * f, 0), float(f))
	# the arm: thick at the head, thinnest below the wrist, a knob of small bones there
	var arm := []
	for q: Array in [[Vector2(0.012, -0.036), 0.0], [Vector2(0.002, -0.012), 0.001], [Vector2(-0.007, 0.02), 0.003], [ELBOW, 0.004], [Vector2(-0.0065, 0.085), 0.003], [WRIST, 0.001], [WRIST + Vector2(0.0025, 0.012), 0.0]]:
		arm.append(m.call(_place(q[0], q[1])))
	_bone(b, K.spline(arm, 18), 10, func(t: float) -> float:
		return K.curve([[0.0, 0.021], [0.2, 0.0185], [0.38, 0.0142], [0.6, 0.0118], [0.76, 0.0104], [0.86, 0.0124], [0.93, 0.0142], [0.98, 0.0112], [1.0, 0.005]], t), BONE, Color(id, 0.9, 0), 4.0)
	# the thumb: one bone, a knuckle, then a long hooked claw
	var th := []
	for q: Array in [[Vector2(0.002, 0.002), 0.004], [Vector2(-0.009, 0.017), 0.013], [Vector2(-0.017, 0.027), 0.021]]:
		th.append(m.call(_place(WRIST + (q[0] as Vector2), q[1])))
	_bone(b, K.spline(th, 7), 8, func(t: float) -> float: return 0.0072 - 0.0022 * t + 0.0026 * exp(-pow((t - 0.95) / 0.12, 2.0)), BONE, Color(id, 0.5, 0), 5.0)
	th = []
	for q: Array in [[Vector2(-0.015, 0.0245), 0.0195], [Vector2(-0.0235, 0.033), 0.0275], [Vector2(-0.034, 0.0305), 0.034], [Vector2(-0.0415, 0.0195), 0.037], [Vector2(-0.0435, 0.006), 0.036]]:
		th.append(m.call(_place(WRIST + (q[0] as Vector2), q[1])))
	_bone(b, K.spline(th, 11), 7, func(t: float) -> float: return 0.0062 * pow(1.0 - t, 0.8) + 0.0003, CLAW, Color(id, 0.5, 0), 5.0)
	# the ruff of fur at its foot: three rings of locks growing out of the arm and falling over each other down onto the head
	for i in 50:
		var ring := 0 if i < 19 else (1 if i < 36 else 2)
		var a: float = TAU * ((i - [0, 19, 36][ring]) + 0.45 * ring + 0.4 * K.hash1(i * 2.3)) / [19.0, 17.0, 14.0][ring]
		var h := K.hash1(i * 4.7 + 0.5)
		var d := Vector3(cos(a), 0, sin(a))
		var y0: float = [0.009, 0.02, 0.0315][ring] + 0.006 * (h - 0.5)
		var r0: float = [0.0185, 0.0165, 0.0145][ring]
		var mid := Vector3(lerpf(0.001, -0.0075, clampf(y0 / 0.03, 0.0, 1.0)), 0, 0)
		var r1: float = [0.0395, 0.034, 0.0285][ring] + 0.007 * (K.hash1(i * 1.9) - 0.5)
		var tip := mid + d * r1 + Vector3(-d.z, 0, d.x) * 0.012 * (K.hash1(i * 8.1) - 0.5)
		tip.y = maxf(_dome(tip.x, tip.z) + [0.0005, 0.0045, 0.0085][ring], y0 - 0.036)
		var top := mid + d * (r0 - 0.003) + Vector3(0, y0, 0)
		var lock := K.spline([top, mid + d * (r0 + 0.0055) + Vector3(0, y0 - 0.0005, 0), (mid + d * lerpf(r0, r1, 0.72)) + Vector3(0, lerpf(y0, tip.y, 0.5) + 0.002, 0), tip], 4)
		var rings := []
		var u2 := []
		for q in 5:
			var w0: float = [0.006, 0.0088, 0.0078, 0.0047, 0.0002][q]
			var al: Vector3 = ((lock[mini(q + 1, 4)] as Vector3) - lock[maxi(q - 1, 0)]).normalized()
			var ac := Vector3(-d.z, 0, d.x)
			var up := al.cross(ac)
			var row := []
			for g in 4:
				var w := TAU * g / 4.0
				row.append(m.call((lock[q] as Vector3) + (ac * cos(w) + up * 0.42 * sin(w)) * w0))
			rings.append(row)
			u2.append(Vector2(4.0, q / 4.0))
		b.group()
		b.paint(Color(id, h, 0), FUR)
		b.tube(rings, false, u2, true)
	_cache[side] = b.commit_rigid()
	return _cache[side]


# How high the usual head stands at x, z from the root (a horn's own measures).
static func _dome(x: float, z: float) -> float:
	return -7.0 * (pow(x + 0.048, 2.0) - 0.0023) - 4.5 * (pow(z + 0.03, 2.0) - 0.0009) + 0.016


# A bone along a path; UV2: which finger it goes with (4 the arm, 5 the thumb), how far along.
static func _bone(b, path: Array, sides: int, r: Callable, part: float, col: Color, fan: float) -> void:
	var fr: Array = K.frames(path, Vector3(0, 0, 1))
	var rings := []
	var u2 := []
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * float(r.call(t)))
		rings.append(ring)
		u2.append(Vector2(fan, t))
	b.group()
	b.paint(col, part)
	b.tube(rings, true, u2, true)


const SHADER := """
uniform vec3 wrist; uniform vec3 axis;
uniform vec3 skin_; uniform vec3 deep; uniform vec3 thin; uniform vec3 vein; uniform vec3 black_; uniform vec3 worn; uniform vec3 horn; uniform vec3 fur; uniform vec3 fur2;
// old tears: the stretch of skin, where across it, how deep in from the edge, how wide; and holes: where across, how far out, how big
const vec4 TEARS[4] = {vec4(0.0, 0.6, 0.13, 0.045), vec4(1.0, 0.34, 0.26, 0.05), vec4(2.0, 0.64, 0.17, 0.045), vec4(3.0, 0.4, 0.24, 0.04)};
const vec4 HOLES[2] = {vec4(1.0, 0.68, 0.74, 0.03), vec4(3.0, 0.6, 0.72, 0.026)};
vec3 turned(vec3 v, vec3 k, float a) { return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a)); }
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	float sd = vc.r < 0.5 ? 1.0 : -1.0;
	vec3 p = vec3(rp.x * sd, rp.yz);
	vec3 n = vec3(NORMAL.x * sd, NORMAL.yz);
	float f = UV2.x;
	float t = TIME + vc.r * 1.3;
	// (the speeds go round a whole number of times in the hour after which TIME starts over, so nothing jumps then)
	// the fingers swing about the wrist toward the first one and back, the last one farthest
	float s = 0.65 * sin(t * 0.549779) + 0.3 * sin(t * 0.310669 + 1.0);
	float a = s * (f < 3.0 ? 0.03 + 0.072 * f : (f < 4.5 ? 0.246 * (1.0 - smoothstep(3.0, 4.0, f)) : -0.12));
	p = wrist + turned(p - wrist, axis, a);
	n = turned(n, axis, a);
	// the skin gives a little in the air
	if (pt < 0.5) { p += axis * 0.0024 * sin(PI * UV.x) * UV.y * sin(t * 1.699951 - UV.y * 4.0 + f * 1.3); }
	// and the whole wing turns slowly back and forth above the fur
	float h = 0.1 * sin(t * 0.429351 + 0.6) * smoothstep(0.012, 0.1, p.y);
	p = turned(p, vec3(0.0, 1.0, 0.0), h);
	n = turned(n, vec3(0.0, 1.0, 0.0), h);
	VERTEX = vec3(p.x * sd, p.yz);
	NORMAL = vec3(n.x * sd, n.yz);
}
// the normal, turned by a height whose slopes along UV.x and UV.y are g (relief() goes by screen pixels and breaks into specks)
vec3 carve(vec3 p, vec3 n, vec2 uv, vec2 g) {
	vec3 px = dFdx(p);
	vec3 py = dFdy(p);
	vec3 a = cross(py, n);
	vec3 b = cross(n, px);
	float det = dot(px, a);
	return normalize(n - (a * dot(dFdx(uv), g) + b * dot(dFdy(uv), g)) * sign(det) / (abs(det) + 1e-12));
}
// the veins at a place on the skin: big ones leaving the fingers slantwise and thinning toward the middle, a net of fine ones
// between; px: how much of the skin a pixel covers there
float veins(vec2 w, float id, float px) {
	float m = min(w.x, 1.0 - w.x);
	float warp = n3(vec3(w * vec2(5.0, 6.0), id * 3.0)) - 0.5;
	float q = w.y * 5.5 - 1.7 * m + warp * 0.7 + (w.x < 0.5 ? 0.0 : 0.43) + id * 0.3;
	float d = 0.5 - abs(fract(q) - 0.5);
	float wide = mix(0.075, 0.018, smoothstep(0.0, 0.42, m));
	float big = smoothstep(wide + px * 8.0, wide * 0.3, d) * smoothstep(0.5, 0.36, m) * (0.075 / (0.075 + px * 3.0));
	float fork = abs(n3(vec3(w.x * 9.0 + warp * 2.0, w.y * 8.0 + 3.0 * m, id + 0.5)) - 0.5);
	float net = abs(n3(vec3(w.x * 24.0, w.y * 26.0 + warp * 3.0, id + 4.5)) - 0.5);
	return clamp(big + 0.6 * smoothstep(0.03 + px * 7.0, 0.0, fork) + 0.28 * smoothstep(0.05 + px * 18.0, 0.0, net) * clamp(1.6 - px * 90.0, 0.0, 1.0), 0.0, 1.0);
}
// noise on a tilted grid, so its squares never line up with the skin
float nz(vec3 p) { return n3(mat3(vec3(0.36, 0.48, -0.8), vec3(-0.8, 0.6, 0.0), vec3(0.48, 0.64, 0.6)) * p); }
float rough(vec2 w, float id, float px) {
	float m = sin(PI * w.x);
	return 0.55 * veins(w, id, px) + 0.6 * n3(vec3(w.x * 5.0, w.y * 27.0 + 6.0 * m, id)) * (1.0 - 0.6 * m) + 0.12 * nz(vec3(w * 30.0, id + 7.0));
}
float hide(vec2 w, float id) { vec3 q = vec3(cos(w.x * TAU), sin(w.x * TAU), w.y * 14.0 + id * 9.0); return nz(q * vec3(2.4, 2.4, 1.1)) * 0.65 + nz(q * vec3(5.5, 5.5, 2.6)) * 0.35; }
void fragment() {
	vec3 c;
	float glow = 0.05;
	ALPHA = 1.0;
	SPECULAR = 0.45;
	vec3 smooth_ = NORMAL;
	if (pt < 0.5) {
		float v = UV.x;
		float u = UV.y;
		float k = floor(vc.g * 4.0 + 0.5);
		float id = k + vc.r * 7.0;
		float px = max(fwidth(u), fwidth(v)) + 0.0001;
		float rag = n3(vec3(v * 46.0, u * 9.0, id)) - 0.5;
		// how far a point is inside the skin's edge: the edge, a little ragged, the tears and the holes
		float edge = 0.99 - 0.012 * n3(vec3(v * 15.0, id, 2.0)) - u;
		for (int i = 0; i < 4; i++) {
			vec4 q = TEARS[i];
			if (abs(q.x - k) < 0.5) {
				float at = q.y + (vc.r > 0.5 ? 0.11 : 0.0) - 0.055;
				float in_ = clamp((u - (1.0 - q.z)) / q.z, 0.0, 1.0);
				edge = min(edge, max(abs(v - at - 0.04 * (1.0 - in_) + 0.022 * rag) - q.w * pow(in_, 0.8), (1.0 - q.z) - u + 0.01));
			}
		}
		for (int i = 0; i < 2; i++) {
			vec4 q = HOLES[i];
			if (abs(q.x - k) < 0.5) {
				vec2 d = (vec2(v, u) - q.yz - vec2(vc.r * 0.2 - 0.1, 0.0)) * vec2(1.0, 0.62 + 0.3 * vc.r);
				edge = min(edge, length(d) - q.w * (1.0 + 0.5 * rag));
			}
		}
		ALPHA = clamp(edge / px + 0.5, 0.0, 1.0);

		float mid = sin(PI * v);                               // 0 at the fingers .. 1 between them
		float cloud = n3(rp * 42.0) * 0.6 + n3(rp * 110.0) * 0.4;
		float near = clamp(1.7 - px * 60.0, 0.0, 1.0);
		float ve = veins(UV, id, px);
		// thick and dark along the bones and near the wrist, thin and bright between
		float thick = clamp(0.95 - 0.85 * pow(max(mid, 0.0), 0.55) + 0.5 * smoothstep(0.35, 0.05, u) + 0.35 * (cloud - 0.5), 0.0, 1.0);
		c = mix(skin_, deep, thick * 0.85);
		c = mix(c, thin, 0.5 * (1.0 - thick) * smoothstep(0.2, 0.8, u) * (0.55 + 0.7 * cloud));
		vec3 lit_ = mix(mix(skin_, thin, 0.55), deep, thick);
		c = mix(c, vein, ve * 0.72);
		float hem = smoothstep(0.03 + px, 0.012, edge);
		c = mix(c, deep * 0.8, hem * 0.75);
		// wrinkles across, drawn tight toward the fingers
		float e = max(0.004, px * 1.2);
		float h0 = rough(UV, id, px);
		vec2 g = vec2(rough(UV + vec2(e, 0.0), id, px), rough(UV + vec2(0.0, e), id, px)) - h0;
		NORMAL = carve(VERTEX, NORMAL, UV, g / e * 0.0009 * near);
		c *= 0.84 + 0.26 * mix(0.5, h0, near);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, normalize(mix(smooth_, NORMAL, 0.35)));
		c += vec3(0.1, 0.035, 0.03) * smoothstep(0.3, 0.95, rr.y);
		float through = (1.0 - 0.75 * ve) * (1.0 - 0.6 * hem) * (1.0 - thick);
		BACKLIGHT = lin(lit_) * through;
		EMISSION = lin(lit_) * (0.05 + 0.2 * through);
		ROUGHNESS = 0.62;
		SPECULAR = 0.25;
		glow = 0.0;
	} else if (pt < 1.5) {
		// black skin tight over bone: fine lengthwise grain, creases at the knuckles, gray where it is rubbed
		float t = UV2.y;
		float id = UV2.x * 5.0 + vc.r;
		float g = hide(vec2(UV.x, t), id);
		float j = 0.0;
		float bend = 0.0;
		if (UV2.x < 3.5) {
			float dj = min(abs(t - 0.344), abs(t - 0.669));
			j = smoothstep(0.045, 0.0, dj);
			bend = smoothstep(0.03, 0.012, dj) * smoothstep(0.6, 0.1, abs(sin(dj * 190.0 + 0.3)));
		} else if (UV2.x < 4.5) {
			j = smoothstep(0.1, 0.0, abs(t - 0.92));
			bend = smoothstep(0.55, 0.95, sin(t * 62.0 + 5.0 * n3(vec3(UV.x * 5.0, t * 9.0, 2.0)))) * smoothstep(0.75, 0.3, t);
		} else {
			j = smoothstep(0.35, 0.0, abs(t - 0.95));
		}
		float near = clamp(1.7 - fwidth(UV.x) * 14.0, 0.0, 1.0);
		c = mix(black_, worn, clamp(0.12 + 0.55 * j + 0.5 * (g - 0.5), 0.0, 1.0));
		c *= 1.0 - 0.42 * bend * near;
		vec2 sl = vec2(hide(vec2(UV.x + 0.012, t), id), hide(vec2(UV.x, t + 0.005), id)) - g;
		NORMAL = carve(VERTEX, NORMAL, vec2(UV.x, t), sl / vec2(0.012, 0.005) * 0.00045 * near);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, normalize(mix(smooth_, NORMAL, 0.4)));
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		c += vec3(0.19, 0.18, 0.22) * smoothstep(0.3, 0.95, rr.y) + vec3(0.1, 0.05, 0.07) * f;
		ROUGHNESS = 0.36;
	} else if (pt < 2.5) {
		// the claw: black at its root, clear gray-brown horn at the point
		float t = UV2.y;
		float g = n3(vec3(UV.x * 12.0, t * 5.0, 3.0));
		c = mix(black_ * 1.3, horn, smoothstep(0.12, 0.75, t + 0.2 * (g - 0.5)));
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c += vec3(0.3, 0.29, 0.3) * smoothstep(0.5, 0.95, rr.y);
		ROUGHNESS = 0.24;
	} else {
		float t = UV2.y;
		float hair = 0.5 + 0.5 * sin(UV.x * TAU * 7.0 + 3.0 * n3(vec3(UV.x * 4.0, t * 2.0, vc.g * 60.0)) + vc.g * 20.0);
		float near = clamp(1.7 - fwidth(UV.x) * 9.0, 0.0, 1.0);
		hair = mix(0.5, hair, near);
		c = mix(fur, fur2, smoothstep(0.1, 1.0, t) * (0.45 + 0.55 * hair));
		c *= (0.42 + 0.58 * smoothstep(0.0, 0.5, t)) * (0.74 + 0.4 * hair);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c += vec3(0.1, 0.06, 0.05) * smoothstep(0.2, 0.9, rr.y) * hair;
		ROUGHNESS = 0.7;
		SPECULAR = 0.25;
	}
	ALPHA_SCISSOR_THRESHOLD = 0.02;
	ALPHA_ANTIALIASING_EDGE = 0.5;
	ALPHA_TEXTURE_COORDINATE = UV * 0.001;
	ALBEDO = lin(c);
	if (pt > 0.5) { EMISSION = lin(c) * glow; }
}
"""
