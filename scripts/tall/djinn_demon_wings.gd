# The Cursed Djinn's wings (djinn_demon.gd): torn bright blue skin between bones like thorn branches: gnarled, knotted, a hook
# on top of each, thorns all along the leading edge, two skulls at the wrist. The skin glows a little, brightest along its veins.
# Built where they hang from (his broad back), +x out: wing_motion.gd beats them by their joints and wing_fold.gd shuts them down
# his back as he stands. Surface 0 the skin (UV: x along the fingers, y panel + across; COLOR.r light, b meters in from the free
# edge), surface 1 the bones and skulls (djinn_demon_look.gd gear).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/djinn_demon_look.gd")
const SH = preload("res://scripts/tall/djinn_demon_shape.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")

const ROOT := Vector3(0.140, 1.67, -0.225)
const S := Vector3(0.0, 0.0, 0.0)
const E := Vector3(0.33, 0.20, -0.09)
const W := Vector3(0.45, 0.66, -0.12)
# Each finger's middle and tip, from the wrist (the leading one first)
const FINGERS := [
	[Vector3(0.58, -0.16, -0.08), Vector3(0.84, -0.94, 0.05)],
	[Vector3(0.40, -0.50, -0.13), Vector3(0.50, -1.30, 0.0)],
	[Vector3(0.15, -0.62, -0.12), Vector3(0.155, -1.30, -0.03)],
	[Vector3(-0.08, -0.60, -0.08), Vector3(-0.13, -1.12, -0.01)],
]
const FOLD := {"back": 0.115, "hand": Vector3(0.14, -1.02, -0.17), "reach": 0.84, "yaw": 0.30, "fan": 0.125, "layer": 0.020}

static var _cache := {}


static func wings() -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	n.set_meta("fold", FOLD)
	var mats := materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(ROOT.x * side, ROOT.y, ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = _mesh(side)
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
		wing.set_meta("close_fingers", true)
	return n


# [the skin, the bones]
static func materials() -> Array:
	return [K.material("djinn_demon_wing_skin", "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + G.GLSL + SKIN), Q.gear()]


# A finger's line: a smooth curve through its middle, 25 points.
static func _rib(pts: Array) -> Array:
	var k := (pts[1] as Vector3) * 2.0 - ((pts[0] as Vector3) + (pts[2] as Vector3)) * 0.5
	var out := []
	for i in 25:
		var t := i / 24.0
		out.append((pts[0] as Vector3) * (1.0 - t) * (1.0 - t) + k * 2.0 * t * (1.0 - t) + (pts[2] as Vector3) * t * t)
	return out


static func _on(rib: Array, t: float) -> Vector3:
	var f := clampf(t, 0.0, 1.0) * (rib.size() - 1)
	var k := mini(int(f), rib.size() - 2)
	return (rib[k] as Vector3).lerp(rib[k + 1], f - k)


static func _mesh(side: float) -> ArrayMesh:
	var key := "wing%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var ribs := []
	for f in FINGERS:
		ribs.append(_rib([W, W + f[0], W + f[1]]))
	var arm := []
	for i in 25:
		arm.append(W.lerp(E, i / 12.0) if i <= 12 else E.lerp(S, (i - 12) / 12.0))
	ribs.append(arm)
	var s := K.Bag.new()
	s.use(["chest"])
	s.paint(Color.WHITE, 0.0)
	for i in ribs.size() - 1:
		_panel(s, ribs[i], ribs[i + 1], float(i), side)
	var b := K.Bag.new()
	b.use(["chest"])
	_bone(b, [Vector3(-0.05, -0.05, 0.08), S, S.lerp(E, 0.35) + Vector3(0, -0.012, 0), S.lerp(E, 0.7) + Vector3(0, 0.010, 0), E], side, 0.040, 0.034, 1.0)
	_bone(b, [E, E.lerp(W, 0.3) + Vector3(0.012, 0, 0), E.lerp(W, 0.65) + Vector3(-0.008, 0, 0), W], side, 0.036, 0.032, 2.0)
	var w0 := [0.030, 0.023, 0.021, 0.020]
	for f in 4:
		var p := []
		for i in 9:
			p.append(_on(ribs[f], i / 8.0))
		_bone(b, p, side, w0[f], 0.005, 3.0 + f)
	# the hook on top
	_bone(b, [W + Vector3(0.0, -0.02, 0.0), W + Vector3(0.012, 0.085, 0.012), W + Vector3(-0.045, 0.160, 0.030), W + Vector3(-0.125, 0.150, 0.048), W + Vector3(-0.150, 0.095, 0.056)], side, 0.034, 0.003, 8.0)
	# thorns: along the arm, the leading finger, round the wrist, a few down the others
	var k := 0
	for q: Array in [[E, W, 6, 0.036, 0.075], [S, E, 5, 0.040, 0.060]]:
		for i in int(q[2]):
			var t := (i + 0.5) / float(q[2])
			var c := (q[0] as Vector3).lerp(q[1], t)
			var d := ((q[1] as Vector3) - (q[0] as Vector3)).normalized()
			_thorn(b, c, (d.cross(Vector3(0, 0, -1)) * (-1.0 if i % 3 == 2 else 1.0) + Vector3(0, 0, [0.5, -0.6, 0.1][i % 3]) + d * 0.3), float(q[3]) * 0.8, q[4], side)
	for i in 10:
		var t := 0.05 + 0.088 * i
		var d := (_on(ribs[0], t + 0.02) - _on(ribs[0], t - 0.02)).normalized()
		_thorn(b, _on(ribs[0], t), d.cross(Vector3(0, 0, 1)) * -1.0 + Vector3(0, 0, [0.35, -0.4][i % 2]) + d * 0.35, 0.026 * (1.0 - 0.7 * t), 0.085 * (1.0 - 0.45 * t), side)
	for f in range(1, 4):
		for i in 4:
			var t := 0.14 + 0.19 * i
			var d := (_on(ribs[f], t + 0.02) - _on(ribs[f], t - 0.02)).normalized()
			_thorn(b, _on(ribs[f], t), Vector3(0, 0, 1 if i % 2 == 0 else -1) + d * 0.5, 0.018 * (1.0 - 0.6 * t), 0.046, side)
	for i in 5:
		var a := 0.3 + 0.62 * i
		_thorn(b, W, Vector3(cos(a), sin(a), 0.35 * (-1.0 if i % 2 == 0 else 1.0)), 0.028, 0.080, side)
	# the skulls, over the front of the wrist
	for q: Array in [[Vector3(0.005, -0.030, 0.062), 0.140, 0.10], [Vector3(-0.098, -0.085, 0.052), 0.108, -0.14]]:
		var c: Vector3 = W + q[0]
		SH.skull(b, Vector3(c.x * side, c.y, c.z), Vector3(0.10 * side, -0.05, 1), Vector3.UP.rotated(Vector3(0, 0, 1), float(q[2]) * side), q[1], fposmod(float(q[1]) * 41.0 + side * 0.2, 1.0), {"chest": 1.0}, 0, true)
	var final := ArrayMesh.new()
	for m: ArrayMesh in [s.commit_rigid(), b.commit_rigid()]:
		final.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0), [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	WingMotion.tag(final, WingMotion.membrane(S, E, W, FINGERS))
	_cache[key] = final
	return final


# A gnarled bone through its points: knots along it, seven sides, none quite even.
static func _bone(b, pts: Array, side: float, r0: float, r1: float, seed: float) -> void:
	var n := (pts.size() - 1) * 3
	var path := K.spline(G.mir(pts, side), n)
	b.group()
	b.paint(Color(0.9, 0.3, 0), Q.THORN)
	var base: int = b.v.size()
	var knots := []
	for i in n + 1:
		knots.append(0.86 + 0.34 * pow(absf(sin(i * 1.2 + seed * 2.0)), 3.0))
	b.sweep(path, Vector3(0, 0, 1), 6, func(i: int, j: int) -> Vector2:
		var t := float(i) / n
		var a := TAU * j / 6.0
		var r := lerpf(r0, r1, t) * float(knots[i]) * (0.84 + 0.36 * K.noise2(cos(a) * 1.6 + i * 0.93, sin(a) * 1.6 + seed * 5.0))
		return Vector2(cos(a), sin(a)) * r)
	for i in range(base, b.v.size()):
		var k: float = knots[mini((i - base) / 6, n)]
		b.col[i] = Color(lerpf(0.62, 1.1, (k - 0.86) / 0.34), lerpf(0.05, 0.8, (k - 0.86) / 0.34), 0)


static func _thorn(b, p: Vector3, n: Vector3, r: float, l: float, side: float) -> void:
	p.x *= side
	n.x *= side
	n = n.normalized()
	SH.spike(b, p + n * r * 0.5, n, l, r * 0.62 + 0.003, Q.THORN, Vector3.ZERO, 4)
	for i in range(b.v.size() - 16, b.v.size()):
		b.col[i].g = 0.8 * smoothstep(0.6, 1.1, b.col[i].r)


static func _panel(s, A: Array, B: Array, id: float, side: float) -> void:
	var nt := 10
	var ns := 9
	var inner := id > 2.5
	var rows := []
	var uvs := []
	var cols := []
	for i in nt + 1:
		rows.append([])
		uvs.append([])
		cols.append([])
	for j in ns + 1:
		var u := float(j) / ns
		var arch := pow(maxf(sin(PI * u), 0.0), 0.8)
		var end := lerpf(0.985, 1.0 if inner else 0.985, u) - (0.10 if not inner else 0.08) * arch
		var l := (_on(A, 1.0).distance_to(A[0]) + _on(B, 1.0).distance_to(B[0])) * 0.5
		for i in nt + 1:
			var t := end * pow(float(i) / nt, 0.94)
			var p := _on(A, t).lerp(_on(B, t), u)
			p.z -= (0.045 if not inner else 0.028) * arch * smoothstep(0.0, 0.35, t)
			var rip := sin(u * 12.0 + t * 7.0 + id * 2.3)
			p.z += 0.006 * rip * smoothstep(0.05, 0.4, t) * arch
			rows[i].append(Vector3(p.x * side, p.y, p.z))
			uvs[i].append(Vector2(t, id + u * 0.999))
			cols[i].append(Color(0.80 + 0.20 * rip * arch, 0, clampf((end - t) * l, 0.0, 1.0), 1))
	s.group()
	G.grid_c(s, rows, cols, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), false, uvs)


const SKIN := """
varying vec3 rp;
varying vec4 vc;
void vertex() { rp = CUSTOM0.xyz; vc = COLOR; }
void fragment() {
	float across = fract(UV.y);
	float pan = floor(UV.y);
	float by = min(across, 1.0 - across);
	float px = length(fwidth(VERTEX));
	// torn: long rags along the free edge, slits running up from it, a few holes
	float q = UV.y * 9.0 + 0.7 * vn(vec3(UV.y * 12.0, UV.x * 4.0, 2.0));
	float tri = abs(fract(q) * 2.0 - 1.0);
	float nn = hr(ivec3(int(floor(q)), 5, 2));
	float tear = (0.03 + 0.15 * nn) * tri * smoothstep(0.0, 0.10, by) + 0.022 * abs(fract(UV.y * 41.0 + vn(rp * 30.0) * 2.0) * 2.0 - 1.0) + 0.02 * vn(rp * 45.0);
	float left = vc.b - tear;
	float hole = vn(vec3(UV.y * 7.0 + 3.0, UV.x * 6.5, 7.0)) + 0.22 * (vn(rp * 55.0) - 0.5);
	left = min(left, (0.83 - hole) * 0.30 + 0.06 * (1.0 - smoothstep(0.35, 0.55, UV.x)) + 0.05 * (1.0 - smoothstep(0.03, 0.12, by)));
	if (left < 0.0) { discard; }
	float m = fbm(rp * 9.0);
	float fib = vn(vec3(UV.y * 90.0 + 3.0 * m, UV.x * 7.0, 2.0)) * 0.6 + vn(vec3(UV.y * 210.0, UV.x * 16.0, 9.0)) * 0.4;
	vec2 ve = cracks(vec2(UV.y * 5.0 + 0.5 * m, UV.x * 4.5 + 0.4 * m), 11);
	float vein = smoothstep(0.075, 0.01, ve.x);
	float edge = smoothstep(0.050, 0.0, left);
	vec3 c = mix(vec3(0.015, 0.10, 0.44), vec3(0.06, 0.48, 0.98), clamp(0.05 + 0.75 * m + 0.45 * (fib - 0.3), 0.0, 1.0));
	c = mix(c, vec3(0.24, 0.80, 1.0), clamp(vein * 0.55 + edge * 0.55, 0.0, 1.0));
	c *= mix(0.40, 1.0, smoothstep(0.0, 0.11, by)) * mix(0.55, 1.0, vc.r);
	float h = 0.0014 * fib + 0.0022 * m + 0.0014 * vein;
	NORMAL = bump(normalize(NORMAL), VERTEX, h, 0.8 * (1.0 - 0.65 * smoothstep(0.002, 0.006, px)));
	ALBEDO = L(clamp(c, 0.0, 1.0));
	EMISSION = L(clamp(c, 0.0, 1.0)) * (0.16 + 0.34 * vein + 0.30 * edge);
	ROUGHNESS = 0.55;
	SPECULAR = 0.32;
	RIM = 0.15;
	RIM_TINT = 0.6;
	BACKLIGHT = L(vec3(0.10, 0.50, 0.95)) * 0.5;
}
"""
