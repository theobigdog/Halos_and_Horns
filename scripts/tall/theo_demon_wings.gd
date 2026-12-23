# The Griefer's wings (theo_demon.gd): tall and bony, the wrist high above his shoulder with a great hooked claw on it,
# long knuckled fingers curving out and down to his knees, a thin dusky skin between them, veined, holed and torn to rags
# along its free edge, a few shreds hanging from it.
# Built where they hang from (his back), +x out: wing_motion.gd beats them by their joints and wing_fold.gd shuts them
# down his back as he stands. Surface 0 the skin (UV: x along the fingers, y panel + across; COLOR.r light, b how near the
# torn edge, 1 far), surface 1 the bones, claws and shreds (UV2.x along; COLOR.g a knuckle, b a claw, a 0 a shred).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")

const ROOT := Vector3(0.115, 1.71, -0.14)      # (on the coat's back: the shoulder's flesh runs on into it)
const S := Vector3(0.0, 0.0, 0.0)
const E := Vector3(0.29, 0.235, -0.09)
const W := Vector3(0.345, 0.655, -0.12)
# Each finger's middle and tip, from the wrist (the leading one first)
const FINGERS := [
	[Vector3(0.54, -0.6, -0.09), Vector3(0.29, -1.52, 0.1)],
	[Vector3(0.34, -0.7, -0.15), Vector3(0.23, -1.26, -0.02)],
	[Vector3(0.155, -0.74, -0.13), Vector3(0.1, -1.08, -0.05)],
	[Vector3(-0.005, -0.7, -0.08), Vector3(-0.045, -0.98, -0.02)],
]
# Shut: clear of the long coat behind him, the fingers drawn up a little
const FOLD := {"back": 0.105, "hand": Vector3(0.015, -0.985, -0.15), "reach": 0.8, "yaw": 0.26, "fan": 0.058}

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
	return [K.material("theo_demon_wing_skin", "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + G.GLSL + SKIN),
			K.material("theo_demon_wing_bone", "shader_type spatial;\nrender_mode diffuse_burley;\n" + G.GLSL + BONE)]


static func _mesh(side: float) -> ArrayMesh:
	var key := "wing%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var ribs := []
	for f in FINGERS:
		ribs.append(DemonWings._curve([W, W + f[0], W + f[1]], 24))
	ribs.append(DemonWings._curve([W, E, S], 24))
	var s := K.Bag.new()
	s.use(["chest"])
	s.paint(Color.WHITE, 0.0)
	for i in ribs.size() - 1:
		_panel(s, ribs[i], ribs[i + 1], float(i), side)
	var b := K.Bag.new()
	b.use(["chest"])
	b.paint(Color.WHITE, 1.0)
	_bone(b, [Vector3(-0.045, -0.05, 0.085), Vector3(-0.006, -0.006, 0.028), E * 0.5 + Vector3(0.012, 0.02, 0.0), E], side, 13, 8, 0.037, 0.029, [0.97], 0.0, true)
	_bone(b, [E, E.lerp(W, 0.5) + Vector3(0.012, 0.0, -0.015), W], side, 11, 8, 0.031, 0.024, [0.03, 0.97])
	_bone(b, _pts(ribs[0]), side, 24, 7, 0.0245, 0.011, [0.02, 0.36, 0.68], 0.13)
	_bone(b, _pts(ribs[1]), side, 20, 6, 0.019, 0.0085, [0.38, 0.72], 0.11)
	_bone(b, _pts(ribs[2]), side, 18, 6, 0.0165, 0.0075, [0.42, 0.75], 0.11)
	_bone(b, _pts(ribs[3]), side, 16, 6, 0.015, 0.007, [0.48, 0.78], 0.13)
	# the great hooked claw on the wrist, a small one on the elbow
	_bone(b, [W + Vector3(0.006, -0.02, 0.0), W + Vector3(0.0, 0.05, 0.012), W + Vector3(-0.055, 0.092, 0.034), W + Vector3(-0.15, 0.078, 0.062)], side, 14, 8, 0.027, 0.016, [0.05], 0.85)
	_bone(b, [E + Vector3(-0.004, 0.0, 0.0), E + Vector3(-0.052, 0.042, 0.012), E + Vector3(-0.1, 0.034, 0.034)], side, 8, 6, 0.019, 0.012, [], 0.9)
	# shreds hanging from the torn edge
	var k := 0
	for q: Array in [[0, 0.84, 0.12], [0, 0.7, 0.16], [0, 0.56, 0.08], [1, 0.88, 0.14], [1, 0.74, 0.17], [2, 0.92, 0.15], [2, 0.8, 0.09], [3, 0.88, 0.13]]:
		var p := DemonWings._at(ribs[q[0]], q[1])
		var l: float = q[2]
		var w := 0.035 * (K.hash1(k * 3.1 + 1.0) - 0.5)
		k += 1
		b.group()
		b.paint(Color(0.8, 0, 0, 0), 1.0)
		var path := G.mir(K.spline([p, p + Vector3(w, -l * 0.35, 0.012), p + Vector3(-w * 0.6, -l * 0.7, 0.004), p + Vector3(w * 1.4, -l, 0.012)], 6), side)
		b.round_tube(path, Vector3(0, 0, 1), 4, func(t: float) -> float: return 0.0052 * (1.0 - 0.85 * t), false)
	var final := ArrayMesh.new()
	for m: ArrayMesh in [s.commit_rigid(), b.commit_rigid()]:
		final.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0), [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	WingMotion.tag(final, WingMotion.membrane(S, E, W, FINGERS))
	_cache[key] = final
	return final


static func _pts(rib: Array) -> Array:
	var out := []
	for i in range(0, rib.size(), 2):
		out.append(rib[i])
	if (rib.size() - 1) % 2 != 0:
		out.append(rib[-1])
	return out


# A bone: knuckled at `joints`, uneven, ending in a claw over its last `claw`.
static func _bone(b, pts: Array, side: float, n: int, sides: int, r0: float, r1: float, joints: Array, claw := 0.0, rooted := false) -> void:
	var path := K.spline(G.mir(pts, side), n)
	b.group()
	b.paint(Color.WHITE, 1.0)
	var base: int = b.v.size()
	var kn := func(t: float, w: float) -> float:
		var j := 0.0
		for q: float in joints:
			j = maxf(j, G.g(t - q, w))
		return j
	b.sweep(path, Vector3(0, 0, 1), sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / n
		var a := TAU * j / sides
		var r := lerpf(r0, r1, pow(t, 0.8)) * (1.0 + 0.55 * float(kn.call(t, 0.028)) * (1.0 + 0.25 * cos(a * 2.0 + 1.0)))
		r *= 1.0 + 0.07 * sin(a * 3.0 + t * 9.0) + 0.09 * (K.noise2(t * 22.0, a) - 0.5)
		if rooted:
			r *= 1.0 + 0.12 * smoothstep(0.4, 0.15, t) - 0.45 * smoothstep(0.16, 0.04, t)
		if claw > 0.0:
			r *= sqrt(clampf((1.0 - t) / claw, 0.0, 1.0)) * 0.96 + 0.04
		return Vector2(cos(a), sin(a)) * r)
	for i in n + 1:
		var t := float(i) / n
		var q: float = kn.call(t, 0.045)
		var c := smoothstep(1.0 - claw, 1.0 - claw * 0.6, t) if claw > 0.0 else 0.0
		for j in sides:
			var li := (0.75 + 0.25 * q) * (smoothstep(0.12, 0.4, t) * 0.65 + 0.35 if rooted else 1.0)
			b.col[base + i * sides + j] = Color(li, q, c, 1.0)
			b.uv2[base + i * sides + j] = Vector2(t, 0.0)


# The skin between two bones, sagging back, its free edge torn.
static func _panel(s, A: Array, B: Array, id: float, side: float) -> void:
	var nt := 13
	var ns := 11
	var inner := id > 2.5
	var sag := 0.05 if not inner else 0.03
	var rows := []
	var uvs := []
	var cols := []
	for i in nt + 1:
		rows.append([])
		uvs.append([])
		cols.append([])
	for j in ns + 1:
		var u := float(j) / ns
		var arch := pow(sin(PI * u), 0.75) if u > 0.0 and u < 1.0 else 0.0
		var end := lerpf(0.94, 1.0 if inner else 0.94, u) - (0.18 if not inner else 0.12) * arch \
				- 0.17 * (1.0 - G.torn(u * 4.6 + id * 3.7, id * 5.0 + 1.0)) * smoothstep(0.0, 0.1, minf(u, 1.0 - u))
		for i in nt + 1:
			var t := end * pow(float(i) / nt, 0.92)
			var p := DemonWings._at(A, t).lerp(DemonWings._at(B, t), u)
			p.z -= sag * arch * smoothstep(0.0, 0.35, t)
			p.z += 0.006 * sin(u * 19.0 + t * 5.0 + id * 3.0) * smoothstep(0.05, 0.4, t) * arch
			rows[i].append(Vector3(p.x * side, p.y, p.z))
			uvs[i].append(Vector2(t, id + u * 0.999))
			cols[i].append(Color(0.72 + 0.28 * sin(u * 19.0 + t * 5.0 + id * 3.0), 0, clampf((end - t) / 0.35, 0.0, 1.0), 1))
	s.group()
	G.grid_c(s, rows, cols, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), false, uvs)


const SKIN := """
varying vec3 rp;
varying vec4 vc;
void vertex() { rp = CUSTOM0.xyz; vc = COLOR; }
void fragment() {
	float across = fract(UV.y);
	float id = floor(UV.y);
	float n = fbm(rp * vec3(7.0, 5.0, 7.0));
	vec3 c = mix(vec3(0.13, 0.09, 0.115), vec3(0.4, 0.315, 0.345), 0.08 + 0.9 * n);
	c = mix(c, vec3(0.53, 0.4, 0.41), smoothstep(0.5, 0.8, fbm(rp * 11.0 + 5.0)) * 0.45);
	// veins: a crooked net drawn out along the fingers
	vec2 q = vec2(across * 2.6 + 0.9 * vn(rp * 9.0), UV.x * 5.5 + 0.6 * vn(rp * 8.0 + 3.0));
	float vein = 1.0 - smoothstep(0.015, 0.11, cracks(q, int(id) * 3 + 2).x);
	float v2 = (1.0 - smoothstep(0.02, 0.16, cracks(q * 2.6, int(id) * 3 + 40).x)) * 0.35 * (1.0 - smoothstep(0.4, 1.2, length(fwidth(q)) * 2.6));
	c = mix(c, vec3(0.19, 0.075, 0.12), max(vein * 0.65, v2 * 0.4));
	// darker beside the bones, thin and pale toward the torn edge
	float by = min(across, 1.0 - across);
	c *= mix(0.5, 1.0, smoothstep(0.0, 0.16, by));
	c = mix(c, vec3(0.66, 0.47, 0.44), smoothstep(0.2, 0.0, vc.b) * 0.45);
	c *= mix(0.45, 1.0, vc.r);
	// holes and a frayed edge
	float w = vn(rp * vec3(13.0, 8.0, 13.0) + vec3(2.0, 7.0, 1.0)) + 0.16 * (vn(rp * 60.0) - 0.5);
	float th = mix(0.95, 0.76, smoothstep(0.3, 0.75, UV.x));
	if (w > th && by > 0.07 && vc.b > 0.2) { discard; }
	if (vc.b < 0.1 && vn(vec3(rp.x * 90.0, rp.y * 26.0, rp.z * 60.0)) > 0.36 + vc.b * 6.5) { discard; }
	c = mix(c, vec3(0.7, 0.5, 0.45), smoothstep(th - 0.055, th, w) * 0.6 * step(0.07, by) * step(0.2, vc.b));
	NORMAL = bump(normalize(NORMAL), VERTEX, 0.005 * n + 0.0014 * max(vein, v2), 0.5);
	ALBEDO = L(c);
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	RIM = 0.12;
	RIM_TINT = 0.7;
	BACKLIGHT = L(vec3(0.38, 0.28, 0.29)) * 0.35;
}
"""

const BONE := """
varying vec3 rp;
varying vec4 vc;
void vertex() { rp = CUSTOM0.xyz; vc = COLOR; }
void fragment() {
	// old dark bone, streaked along its length, paler at the knuckles and down each claw
	float n = fbm(rp * 26.0);
	float st = vn(vec3(UV.x * 26.0, UV.y * 9.0, 3.0));
	vec3 c = mix(vec3(0.135, 0.105, 0.115), vec3(0.4, 0.325, 0.33), 0.1 + 0.4 * n + 0.35 * st);
	c = mix(c, c * 1.45 + 0.02, vc.g * 0.6);
	c = mix(c, mix(vec3(0.6, 0.5, 0.46), vec3(0.24, 0.17, 0.17), smoothstep(0.5, 1.0, vc.b)), smoothstep(0.0, 0.4, vc.b) * 0.75);
	if (vc.a < 0.5) { c = mix(vec3(0.2, 0.11, 0.13), vec3(0.45, 0.31, 0.32), n); }
	c *= vc.r;
	NORMAL = bump(normalize(NORMAL), VERTEX, (0.0016 * n + 0.0008 * st) * step(0.5, vc.a), 0.7);
	ALBEDO = L(c);
	ROUGHNESS = mix(0.55, 0.36, vc.b);
	SPECULAR = 0.4;
	RIM = 0.2;
	RIM_TINT = 0.6;
}
"""
