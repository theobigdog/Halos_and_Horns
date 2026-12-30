# Blood rubies: a burst of red crystals from each side of the head. Long six-sided prisms with sharp, uneven points, big ones in the
# middle, small ones round the root and grown onto the big ones' sides, breaking out of a crust of black rock. Every face is flat.
# Dark wine at the roots, clear bright red at the tips; you look through each facet at the far ones, and at the cracks inside. A
# slow glint wanders through them.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_ruby"
const CROWN_LABEL := "Blood rubies"

const DIR := Vector3(0.6, 0.8, 0.03)
# the great crystals (his left): [which way, length, half-width]
const GREAT_L := [[Vector3(0.47, 0.88, 0.02), 0.285, 0.0265], [Vector3(0.72, 0.69, -0.08), 0.225, 0.0235], [Vector3(0.26, 0.95, -0.14), 0.218, 0.0205], [Vector3(0.6, 0.72, 0.32), 0.17, 0.021],
	[Vector3(0.3, 0.9, 0.3), 0.15, 0.0175], [Vector3(0.92, 0.42, 0.1), 0.15, 0.0185], [Vector3(0.55, 0.72, -0.42), 0.18, 0.02]]
const GREAT_R := [[Vector3(0.52, 0.85, -0.04), 0.27, 0.0255], [Vector3(0.3, 0.95, 0.04), 0.24, 0.0225], [Vector3(0.78, 0.62, 0.1), 0.206, 0.023], [Vector3(0.45, 0.8, 0.36), 0.172, 0.0205],
	[Vector3(0.93, 0.36, -0.12), 0.138, 0.018], [Vector3(0.68, 0.68, -0.36), 0.186, 0.02], [Vector3(0.28, 0.86, -0.36), 0.152, 0.019]]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := C.pair("RubyHorns", hull, DIR, 0.013, _burst, C.mat("ruby", SHADER, {"wine": "#3c0212", "red": "#c4051b", "clear": "#ff2a22", "pale": "#ffa08a", "rock": "#262126", "rock_edge": "#857a80"}))
	for horn: MeshInstance3D in n.get_children():
		C.put(horn, "Light", _light(1.0 if horn.name == "HornL" else -1.0), C.glow_mat("ruby_light", "#e8102a", "#ff5a4a", 0.25)).extra_cull_margin = 0.08
	return n


static func _light(side: float) -> ArrayMesh:
	var key := [side, "light"]
	if not _cache.has(key):
		var b = C.bag()
		for g: Array in (GREAT_L if side > 0.0 else GREAT_R):
			var d := (g[0] as Vector3).normalized()
			C.glow(b, Vector3(d.x * side, d.y, d.z) * float(g[1]) * 0.36, 0.058, K.hash1(float(g[1]) * 91.0), 0.34)
		_cache[key] = b.commit_rigid()
	return _cache[key]


static func _burst(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var id := 1 if side > 0.0 else 121
	var up := DIR.normalized()
	var u := up.cross(Vector3(0, 0, 1)).normalized()             # down the head's side
	var w := up.cross(u).normalized()
	for g: Array in (GREAT_L if side > 0.0 else GREAT_R):
		var d := (g[0] as Vector3).normalized()
		var from := (d - up * d.dot(up)) * 0.024 + up * 0.002
		_crystal(b, side, id, from, d, g[1], g[2])
		id += 1
		# smaller ones grown onto its sides, all but parallel to it
		for k in 3:
			var a := TAU * (K.hash1(id * 3.1) + k / 3.0)
			var s := (u * cos(a) + w * sin(a))
			s = (s - d * s.dot(d)).normalized()
			var l: float = float(g[1]) * lerpf(0.26, 0.5, K.hash1(id * 5.7))
			_crystal(b, side, id, from + d * float(g[1]) * lerpf(0.06, 0.26, K.hash1(id * 1.9)) + s * float(g[2]) * 0.66, (d + s * lerpf(0.06, 0.24, K.hash1(id * 2.3))).normalized(), l,
					float(g[2]) * lerpf(0.4, 0.6, K.hash1(id * 7.9)))
			id += 1
	# a ring of middling ones leaning out between them, and small ones all round the root
	for i in 9:
		var a := TAU * (i + 0.7 * K.hash1(i * 3.3 + side)) / 9.0
		var out := u * cos(a) + w * sin(a)
		# (those that lean in over the head stand steeper and shorter: the two bursts keep apart)
		var in_ := smoothstep(0.1, -0.7, out.x)
		_crystal(b, side, id, out * 0.02, (up * lerpf(0.6, 1.1, K.hash1(i * 5.9 + side)) + out * (1.0 - 0.55 * in_)).normalized(), lerpf(0.075, 0.118, K.hash1(i * 7.1 + side)) * (1.0 - 0.3 * in_), lerpf(0.0105, 0.0145, K.hash1(i * 2.1 + side)))
		id += 1
	for i in 12:
		var a := TAU * (i + 0.6 * K.hash1(i * 4.3 + side)) / 12.0
		var out := u * cos(a) + w * sin(a)
		_crystal(b, side, id, out * lerpf(0.026, 0.04, K.hash1(i * 1.7 + side)) - up * 0.004, (up * lerpf(0.3, 1.3, K.hash1(i * 9.7 + side)) + out).normalized(), lerpf(0.03, 0.054, K.hash1(i * 6.1 + side)),
				lerpf(0.0055, 0.0085, K.hash1(i * 8.9 + side)))
		id += 1
	_rock(b, side, up, u, w)
	_cache[side] = b.commit_rigid()
	return _cache[side]


# ---- one crystal ----

# A number 0..1 for crystal id and its face j, the same here and in the shader.
static func _own(id: int, j: int) -> float:
	return float((id * id * 7 + id * 31 + j * j * 17 + j * 53 + id * j * 13) % 61) / 60.0


# The planes that cut crystal id, in its own space (its half-width is 1, z runs along it from its root to `tall`): six long sides,
# each its own distance out and leaning in a little, and six that cut the point, some of them deep, so that no two points are alike.
# [plane's normal, its distance] each.
static func _planes(id: int, tall: float) -> Array:
	var out := []
	for j in 6:
		var a := TAU * j / 6.0
		out.append([Vector3(cos(a), sin(a), 0.045).normalized(), 0.74 + 0.3 * _own(id, j) + 0.014 * tall])
	var steep := 2.5 + 1.7 * _own(id, 20)
	for j in 6:
		var a := TAU * j / 6.0
		var n := Vector3(cos(a), sin(a), 1.0 / steep).normalized()
		out.append([n, n.z * tall + 0.34 * _own(id, j + 7) * Vector2(n.x, n.y).length()])
	return out


# Every face is what is left of its plane when all the others have cut it. UV and UV2.x: the place in the crystal's own space; UV2.y: how
# tall it is; the color: the way it points and (alpha) its id.
static func _crystal(b, side: float, id: int, from: Vector3, d: Vector3, l: float, r: float) -> void:
	from.x *= side
	d.x *= side
	# (the way it points as the color can hold it, so that the shader finds the very same axes)
	var code := Color(roundf((d.x * 0.5 + 0.5) * 255.0) / 255.0, roundf((d.y * 0.5 + 0.5) * 255.0) / 255.0, roundf((d.z * 0.5 + 0.5) * 255.0) / 255.0, id / 255.0)
	d = Vector3(code.r * 2.0 - 1.0, code.g * 2.0 - 1.0, code.b * 2.0 - 1.0).normalized()
	var u := d.cross(Vector3(0.31, 0.23, 0.92)).normalized()
	var w := d.cross(u)
	var tall := l / r
	var planes := _planes(id, tall)
	planes.append([Vector3(0, 0, -1), 0.0])
	for i in 12:
		var n: Vector3 = planes[i][0]
		var x := n.cross(Vector3(0.1, 0.2, 0.97)).normalized()
		var y := n.cross(x)
		var c := n * float(planes[i][1])
		var poly := [c + (x + y) * 60.0, c + (x - y) * 60.0, c - (x + y) * 60.0, c + (y - x) * 60.0]
		for k in planes.size():
			if k == i:
				continue
			var kn: Vector3 = planes[k][0]
			var kd: float = planes[k][1]
			var cut := []
			for q in poly.size():
				var p0: Vector3 = poly[q]
				var p1: Vector3 = poly[(q + 1) % poly.size()]
				var s0 := kd - kn.dot(p0)
				var s1 := kd - kn.dot(p1)
				if s0 >= 0.0:
					cut.append(p0)
				if (s0 >= 0.0) != (s1 >= 0.0):
					cut.append(p0.lerp(p1, s0 / (s0 - s1)))
			poly = cut
			if poly.is_empty():
				break
		if poly.size() < 3:
			continue
		b.group()
		b.paint(code, 0.0)
		var ids := []
		for p: Vector3 in poly:
			ids.append(b.add(from + (u * p.x + w * p.y + d * p.z) * r, Vector2(p.x, p.y), Vector2(p.z, tall)))
		var out := u * n.x + w * n.y + d * n.z
		for q in range(1, ids.size() - 1):
			if ((b.v[ids[q]] as Vector3) - b.v[ids[0]]).cross((b.v[ids[q + 1]] as Vector3) - b.v[ids[0]]).length_squared() > 1e-16:
				b.tri(ids[0], ids[q], ids[q + 1], out)


# ---- the rock they grow from ----

static func _rock(b, side: float, up: Vector3, u: Vector3, w: Vector3) -> void:
	var rows := []
	# (how far out and how high each row stands; the last goes well down into the head)
	var shape := [[0.0, 0.02], [0.4, 0.0185], [0.7, 0.0145], [0.95, 0.006], [1.02, -0.006], [0.96, -0.018], [0.86, -0.032]]
	for i in shape.size():
		var row := []
		for j in 14:
			var a := TAU * (j + 0.5 * (i % 2)) / 14.0
			var rag := 1.0 + 0.3 * (K.hash1(i * 3.1 + j * 7.7 + side) - 0.5) + 0.1 * sin(a * 3.0 + side * 2.0)
			var end := 0.0 if i == 0 else 1.0
			var p := (u * cos(a) + w * sin(a)) * 0.051 * float(shape[i][0]) * rag + up * (float(shape[i][1]) + 0.009 * end * (K.hash1(i * 5.3 + j * 2.9 + side) - 0.5))
			row.append(Vector3(p.x * side, p.y, p.z))
		rows.append(row)
	var mid := up * -0.012
	mid.x *= side
	b.paint(Color(0, 0, 0, 0), 1.0)
	for i in rows.size() - 1:
		for j in 14:
			var q := [rows[i][j], rows[i][(j + 1) % 14], rows[i + 1][(j + 1) % 14], rows[i + 1][j]]
			for t: Array in ([[0, 1, 2], [0, 2, 3]] if (i + j) % 2 == 0 else [[0, 1, 3], [1, 2, 3]]):
				var a: Vector3 = q[t[0]]
				var c: Vector3 = q[t[1]]
				var d: Vector3 = q[t[2]]
				if (c - a).cross(d - a).length_squared() < 1e-15:
					continue
				b.group()
				var h := float(i) / rows.size()
				b.tri(b.add(a, Vector2(1, 0), Vector2(h, 0)), b.add(c, Vector2(0, 1), Vector2(h, 0)), b.add(d, Vector2(0, 0), Vector2(h, 0)), (a + c + d) / 3.0 - mid)


const SHADER := """
const float HOUR = 6.2831853 / 3600.0;       // (the clock starts over every hour: every movement fits it a whole number of times)
uniform vec3 wine; uniform vec3 red; uniform vec3 clear; uniform vec3 pale; uniform vec3 rock; uniform vec3 rock_edge;
varying float id;
varying vec3 eye;
varying mat3 to_view;
const vec2 SIX[6] = {vec2(1.0, 0.0), vec2(0.5, 0.8660254), vec2(-0.5, 0.8660254), vec2(-1.0, 0.0), vec2(-0.5, -0.8660254), vec2(0.5, -0.8660254)};
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	id = COLOR.a * 255.0;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;
	to_view = mat3(MODELVIEW_MATRIX);
}
float own(int i, int j) { return float((i * i * 7 + i * 31 + j * j * 17 + j * 53 + i * j * 13) % 61) / 60.0; }
// the plane that cuts face j of crystal i (see _planes)
vec4 plane(int i, int j, float tall, float steep) {
	if (j < 6) { return vec4(normalize(vec3(SIX[j], 0.045)), 0.74 + 0.3 * own(i, j) + 0.014 * tall); }
	vec3 n = normalize(vec3(SIX[j - 6], 1.0 / steep));
	return vec4(n, n.z * tall + 0.34 * own(i, j + 1) * length(n.xy));
}
// the room as a crystal sees it: a broad window of light above, a bright strip to one side, darkness under
float room(vec3 d) {
	float a = smoothstep(0.1, 0.75, d.y) * 0.75;
	a += 0.65 * smoothstep(0.24, 0.05, abs(d.y - 0.12 - 0.3 * d.x));
	a += 0.35 * smoothstep(0.35, 0.9, -d.x * 0.7 + d.z * 0.5);
	return a + 0.1;
}
float lump(vec3 p) { return n3(p * 95.0) * 0.0032 + n3(p * 260.0) * 0.001; }
void fragment() {
	if (pt > 0.5) {
		// the crust: black rock in broken faces, edges rubbed pale, red light and red grit from the crystals
		float n = n3(rp * 95.0) * 0.6 + n3(rp * 260.0) * 0.4;
		float grit = n3(rp * 620.0);
		float e = min(min(UV.x, UV.y), 1.0 - UV.x - UV.y);
		vec3 c = rock * (0.6 + 0.9 * n);
		c = mix(c, rock_edge, 0.55 * smoothstep(0.06, 0.0, e) * smoothstep(0.35, 0.7, n));
		c *= 0.82 + 0.36 * grit;
		// thin veins of ruby in the cracks of the rock, brighter toward the crystals
		float near = clamp(1.5 - (fwidth(rp.x) + fwidth(rp.y) + fwidth(rp.z)) * 220.0, 0.0, 1.0);
		float v = abs(n3(rp * 70.0 + 4.0) + 0.35 * n3(rp * 190.0) - 0.68);
		float seed_ = smoothstep(0.045, 0.01, v) * smoothstep(0.4, 0.6, n3(rp * 48.0 + 9.0)) * near;
		c = mix(c, mix(wine, red, 0.55), seed_ * 0.9);
		// (its roughness worked out in the rock's own space: from the screen's pixels it broke into little squares)
		float st = 0.001;
		float h0 = lump(rp);
		vec3 climb = vec3(lump(rp + vec3(st, 0.0, 0.0)), lump(rp + vec3(0.0, st, 0.0)), lump(rp + vec3(0.0, 0.0, st))) - h0;
		climb = to_view * climb / (st * length(to_view[0])) * near;
		NORMAL = normalize(NORMAL - climb + NORMAL * dot(climb, NORMAL));
		ALBEDO = lin(c);
		EMISSION = lin(c) * 0.07 + lin(red) * (0.1 * smoothstep(0.45, 0.0, UV2.x) * (0.5 + n) + 0.22 * seed_);
		ROUGHNESS = mix(0.6, 0.25, seed_);
		SPECULAR = 0.45;
	} else {
		int me = int(id + 0.5);
		float tall = UV2.y;
		float steep = 2.5 + 1.7 * own(me, 20);
		vec3 q = vec3(UV, UV2.x);
		vec3 ax = normalize(vc * 2.0 - 1.0);
		vec3 u = normalize(cross(ax, vec3(0.31, 0.23, 0.92)));
		mat3 frame = mat3(u, cross(ax, u), ax);
		vec3 look = normalize(-eye) * frame;                       // (the other way round is its inverse)
		// which face this is, and how near the next one is
		int here = 0;
		float s1 = 9.0;
		float s2 = 9.0;
		vec3 next = vec3(0.0, 0.0, 1.0);
		vec3 n = vec3(1.0, 0.0, 0.0);
		for (int j = 0; j < 12; j++) {
			vec4 p = plane(me, j, tall, steep);
			float s = p.w - dot(p.xyz, q);
			if (s < s1) { s2 = s1; next = n; s1 = s; here = j; n = p.xyz; }
			else if (s < s2) { s2 = s; next = p.xyz; }
		}
		// into the stone: where that ray meets the far side, which face is there, and how near it comes to an edge
		vec3 in_ = refract(look, n, 1.0 / 1.5);
		vec3 at_ = q;
		float gone = 0.0;
		float inner = 0.0;
		float light = 0.0;
		float share = 1.0;
		int from_ = here;
		float px = fwidth(q.x) + fwidth(q.y) + fwidth(q.z);
		float calm = clamp(1.5 - px * 5.0, 0.0, 1.0);
		vec3 dir = in_;
		for (int hop = 0; hop < 2; hop++) {
			float t1 = 60.0;
			float t2 = 60.0;
			int hit = 0;
			vec3 hn = vec3(0.0, 0.0, 1.0);
			for (int j = 0; j < 12; j++) {
				if (j == from_) { continue; }
				vec4 p = plane(me, j, tall, steep);
				float go = dot(p.xyz, dir);
				if (go > 0.001) {
					float t = max(p.w - dot(p.xyz, at_), 0.0) / go;
					if (t < t1) { t2 = t1; t1 = t; hit = j; hn = p.xyz; }
					else if (t < t2) { t2 = t; }
				}
			}
			t1 = min(t1, 12.0);
			gone += t1;
			at_ += dir * t1;
			float edge = smoothstep(0.1, 0.0, t2 - t1);
			vec3 back = reflect(dir, hn);
			vec3 world = normalize((MODEL_MATRIX * vec4(frame * mix(dir, back, hop == 0 ? 0.6 : 0.3), 0.0)).xyz);
			light += share * (room(world) * (0.45 + 0.8 * own(me, hit + 30)) + 0.55 * edge * calm);
			share *= 0.55;
			dir = back;
			from_ = hit;
		}
		light = light / 1.55;
		// cracks: two or three sheets of broken glass right through it, seen where the first ray crosses them
		float split = 0.0;
		for (int k = 0; k < 3; k++) {
			float a = own(me, 40 + k) * TAU;
			vec3 cn = normalize(vec3(cos(a), sin(a), 0.55 + 1.1 * own(me, 43 + k)));
			float cd = cn.z * tall * (0.18 + 0.26 * float(k) + 0.16 * own(me, 46 + k));
			float t = (cd - dot(cn, q)) / dot(cn, in_);
			vec3 pc = q + in_ * t;
			// (still inside?)
			float room_ = 1.0;
			for (int j = 0; j < 6; j++) { vec4 p = plane(me, j, tall, steep); room_ = min(room_, p.w - dot(p.xyz, pc)); }
			float inside = step(0.0, t) * smoothstep(-0.02, 0.03, room_);
			// (each starts at one side of the crystal and stops along a broken line; fine rays run out through it)
			vec3 cx = normalize(cross(cn, vec3(-sin(a), cos(a), 0.3)));
			vec3 cy = cross(cn, cx);
			float b = own(me, 49 + k) * TAU;
			vec3 from = vec3(cos(b), sin(b), 0.0) * 0.95;
			from.z = (cd - dot(cn.xy, from.xy)) / cn.z;
			vec2 v = vec2(dot(pc - from, cx), dot(pc - from, cy));
			vec2 mid = vec2(dot(vec3(0.0, 0.0, cd / cn.z) - from, cx), dot(vec3(0.0, 0.0, cd / cn.z) - from, cy));
			mid = normalize(mid);
			float ang = atan(v.y * mid.x - v.x * mid.y, dot(v, mid));
			float w = ang * 2.6 + 20.0;
			ivec3 corner = ivec3(int(floor(w)), me, k);
			float far = mix(rnd(corner), rnd(corner + ivec3(1, 0, 0)), fract(w)) * 0.8 + 0.75 + 0.3 * own(me, 52 + k);
			float r = length(v);
			float sheet = smoothstep(far, far - 0.03, r);
			float lip = smoothstep(0.07, 0.0, abs(r - far + 0.02));
			float ray = n3(vec3(ang * 16.0, r * 1.5, float(me + k * 7)));
			vec3 throw_ = normalize((MODEL_MATRIX * vec4(frame * reflect(in_, cn), 0.0)).xyz);
			split += inside * (sheet * (0.06 + 0.5 * room(throw_) * (0.35 + 0.9 * ray * ray)) + lip * 0.4);
		}
		split *= calm;
		float cloud = n3(q * 1.7 + in_ * 0.8 + float(me) * 5.1);
		// how deep the red is: thick and dark at the root, thin and clear at the point
		float h = q.z / tall;
		float up = clamp(h * 1.15 - 0.05 + (cloud - 0.5) * 0.3, 0.0, 1.0);
		vec3 body = mix(wine, red, smoothstep(0.15, 0.6, up));
		body = mix(body, clear, smoothstep(0.66, 1.05, up));
		// (the whole burst is darkest at its heart, small ones and all)
		float heart = smoothstep(0.02, 0.13, length(rp));
		float lum = pow(max(light, 0.0), 1.35) * mix(0.9, 1.5, up);
		vec3 c = lin(body) * (0.14 + 1.3 * lum) * mix(0.22, 1.0, heart);
		c = mix(c, lin(mix(clear, pale, 0.25)), 0.55 * smoothstep(0.95, 1.7, lum) * up * heart);
		c *= exp(-0.12 * gone * (1.0 - up));
		c = mix(c, lin(mix(clear, pale, 0.4 * up)) * (0.35 + 0.75 * up), clamp(split, 0.0, 1.0) * mix(0.15, 0.6, up) * heart);
		// the faces' own shine, and their edges: a narrow bevel that finds the light
		float ew = px * 0.7;
		float bevel = smoothstep(0.075 + ew, 0.03, s2) * clamp(1.5 - px * 3.5, 0.0, 1.0);
		vec3 bent = to_view * (frame * normalize(n + next * 0.9 * bevel));
		vec3 nn = normalize(mix(NORMAL, bent, bevel * 0.8));
		// (growth lines across the long faces, faint)
		float line = here < 6 ? n3(vec3(q.z * 9.0, float(here) * 7.0, float(me))) : 0.5;
		nn = normalize(nn + to_view * (frame * vec3(0.0, 0.0, 1.0)) / length(to_view[0]) * (line - 0.5) * 0.09 * calm * (1.0 - bevel));
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, nn);
		float fres = 0.035 + 0.5 * pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 4.0);
		float shine = room(rr);
		vec3 over = lin(mix(clear, pale, 0.65)) * shine * fres * 1.1;
		over += lin(mix(clear, pale, 0.45)) * bevel * (0.05 + 0.5 * smoothstep(0.35, 1.0, shine)) * mix(0.3, 1.0, up) * mix(0.4, 1.0, heart);
		// the glint: a slow light going up and round through the burst, each crystal answering in its own time
		float wave_ = pow(0.5 + 0.5 * sin(TIME * 286.0 * HOUR - rp.y * 16.0 + rp.x * 9.0 + rp.z * 7.0), 6.0);
		float mine = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TIME * 201.0 * HOUR + own(me, 51) * TAU), 2.0);
		float glint = wave_ * mine;
		c += over;
		ALBEDO = min(c * 0.5, vec3(1.0));
		EMISSION = c * 0.36 + lin(clear) * glint * (0.12 + 0.75 * smoothstep(0.7, 1.4, light) + 0.5 * bevel) * mix(0.4, 1.0, up);
		// (a glossier face throws the whole sun back at once and goes white)
		ROUGHNESS = 0.38;
		SPECULAR = 0.16;
	}
}
"""
