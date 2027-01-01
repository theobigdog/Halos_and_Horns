# The Cursed Djinn's wings (djinn_demon.gd): broad sheets of dark blue leather, bolted to struts he welded up himself out of
# iron bar. Each strut is a few straight lengths, a fat bead at every bend and the torch's colors round it; gusset plates
# at the elbow and the wrist, a hook of bar stock on top. The leather has been holed and mended again and again: patches
# of hide sewn on with cord, plates of iron riveted over the worst of it, a bound edge.
# Built where they hang from (his back), +x out: wing_motion.gd beats them by their joints and wing_fold.gd shuts them down
# his back as he stands. Surface 0 the leather with all its mends (painted, so they fold with it; UV: x along the struts,
# y panel + across; COLOR.r light, b meters in from the free edge), surface 1 the iron (djinn_demon_look.gd gear).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/djinn_demon_look.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")

const ROOT := Vector3(0.115, 1.70, -0.14)
const S := Vector3(0.0, 0.0, 0.0)
const E := Vector3(0.31, 0.17, -0.09)
const W := Vector3(0.42, 0.60, -0.12)
# Each strut's middle and tip, from the wrist (the leading one first)
const FINGERS := [
	[Vector3(0.53, -0.20, -0.08), Vector3(0.74, -0.92, 0.05)],
	[Vector3(0.355, -0.50, -0.13), Vector3(0.42, -1.24, 0.0)],
	[Vector3(0.13, -0.60, -0.12), Vector3(0.135, -1.24, -0.03)],
	[Vector3(-0.08, -0.58, -0.08), Vector3(-0.13, -1.06, -0.01)],
]
const FOLD := {"back": 0.105, "hand": Vector3(0.10, -0.975, -0.15), "reach": 0.84, "yaw": 0.30, "fan": 0.125, "layer": 0.017}
# Where the lengths of a strut meet (its share from the wrist)
const BENDS := [0.0, 0.34, 0.68, 1.0]
# The mends: [middle (from the root, x out), half size, turned (radians), 1 iron or 0 hide]
const PATCHES := [
	[Vector2(0.80, 0.33), Vector2(0.085, 0.060), 0.5, 1.0],
	[Vector2(0.93, -0.04), Vector2(0.060, 0.085), 0.12, 0.0],
	[Vector2(0.64, 0.10), Vector2(0.062, 0.078), -0.35, 0.0],
	[Vector2(0.73, -0.30), Vector2(0.062, 0.050), 0.22, 1.0],
	[Vector2(0.46, -0.18), Vector2(0.050, 0.088), 0.14, 1.0],
	[Vector2(0.45, 0.20), Vector2(0.042, 0.056), -0.2, 0.0],
	[Vector2(0.235, -0.10), Vector2(0.066, 0.050), 0.3, 0.0],
]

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


# [the leather, the iron]
static func materials() -> Array:
	var c := "const int N_P = %d;\nconst vec4 P_AT[%d] = { " % [PATCHES.size(), PATCHES.size()]
	var a := []
	var d := []
	for p: Array in PATCHES:
		a.append("vec4(%.4f, %.4f, %.4f, %.4f)" % [p[0].x, p[0].y, p[1].x, p[1].y])
		d.append("vec3(%.5f, %.5f, %.1f)" % [cos(p[2]), sin(p[2]), p[3]])
	c += ", ".join(a) + " };\nconst vec3 P_TURN[%d] = { " % PATCHES.size() + ", ".join(d) + " };\n"
	return [K.material("djinn_demon_wing_skin", "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + G.GLSL + Q.METAL + c + SKIN),
			Q.gear()]


# A strut's line: the straight lengths between its bends, 25 points.
static func _rib(pts: Array, bends: Array) -> Array:
	var at := func(t: float) -> Vector3:
		return (pts[0] as Vector3) * (1.0 - t) * (1.0 - t) + _knee(pts) * 2.0 * t * (1.0 - t) + (pts[2] as Vector3) * t * t
	var out := []
	for i in 25:
		var t := i / 24.0
		for k in bends.size() - 1:
			if t <= float(bends[k + 1]) + 1e-6:
				var f := (t - float(bends[k])) / (float(bends[k + 1]) - float(bends[k]))
				out.append((at.call(bends[k]) as Vector3).lerp(at.call(bends[k + 1]), f))
				break
	return out


# (the control point that takes the curve through the middle one)
static func _knee(pts: Array) -> Vector3:
	return (pts[1] as Vector3) * 2.0 - ((pts[0] as Vector3) + (pts[2] as Vector3)) * 0.5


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
		ribs.append(_rib([W, W + f[0], W + f[1]], BENDS))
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
	_bar(b, [Vector3(-0.05, -0.06, 0.07), S + Vector3(0.0, 0.0, 0.01), E], side, [0.040, 0.040, 0.034], [0.034, 0.032, 0.027])
	_bar(b, [E, W], side, [0.036, 0.029], [0.028, 0.024])
	var w0 := [0.030, 0.026, 0.023, 0.022]
	for f in 4:
		var p := []
		for t: float in BENDS:
			p.append(_on(ribs[f], t))
		var a: float = w0[f]
		_bar(b, p, side, [a, a * 0.84, a * 0.66, a * 0.42], [a * 0.74, a * 0.66, a * 0.54, a * 0.36])
		# bolted through the leather, big heads on both sides
		for k in range(1, 9 - (1 if f > 1 else 0)):
			var t := (k + 0.45) / 9.5
			var c := _on(ribs[f], t)
			var d := (_on(ribs[f], t + 0.02) - _on(ribs[f], t - 0.02)).normalized()
			var n := (Vector3(0, 0, 1) - d * d.z).normalized()
			for z: float in ([-1.0, 1.0] if k % 2 == 1 else [-1.0]):
				_bolt(b, c + n * z * a * 0.74 * lerpf(1.0, 0.5, t) * 0.5, n * z, lerpf(0.0078, 0.005, t), side)
	# gussets where the arm bends and the struts fan out, a fat bead round each joint
	_gusset(b, E, [(S - E).normalized(), (W - E).normalized()], 0.078, side)
	_gusset(b, W, [(E - W).normalized(), (_on(ribs[1], 0.3) - W).normalized(), (_on(ribs[0], 0.3) - W).normalized()], 0.098, side)
	_bolt(b, W + Vector3(0, 0, -0.021), Vector3(0, 0, -1), 0.0175, side)
	_bolt(b, W + Vector3(0, 0, 0.021), Vector3(0, 0, 1), 0.0175, side)
	# the hook on top: bar stock bent over and cut to a slant
	_bar(b, [W + Vector3(0.006, -0.015, 0.0), W + Vector3(0.004, 0.075, 0.012), W + Vector3(-0.045, 0.135, 0.030), W + Vector3(-0.125, 0.140, 0.050)], side, [0.034, 0.030, 0.023, 0.006], [0.028, 0.026, 0.021, 0.007])
	var final := ArrayMesh.new()
	for m: ArrayMesh in [s.commit_rigid(), b.commit_rigid()]:
		final.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0), [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	WingMotion.tag(final, WingMotion.membrane(S, E, W, FINGERS))
	_cache[key] = final
	return final


static func _bolt(b, p: Vector3, n: Vector3, r: float, side: float) -> void:
	Q.rivet(b, Vector3(p.x * side, p.y, p.z), Vector3(n.x * side, n.y, n.z), r, Q.STEEL, 6)


# A strut of flat bar, its edges chamfered: straight between its points, `wide` in the wing's plane, `deep` through it, a
# bead of weld round every bend.
static func _bar(b, pts: Array, side: float, wide: Array, deep: Array) -> void:
	var p := G.mir(pts, side)
	var n := p.size()
	# rings a little to each side of every bend, so the lengths stay straight and the iron colors up only near the weld
	var at := []
	for i in n - 1:
		var l: float = (p[i] as Vector3).distance_to(p[i + 1])
		for q: float in [0.0, minf(0.02 / l, 0.2), minf(0.065 / l, 0.35), 1.0 - minf(0.065 / l, 0.35), 1.0 - minf(0.02 / l, 0.2)]:
			at.append([i, q])
	at.append([n - 2, 1.0])
	var rings := []
	var heat := []
	for e: Array in at:
		var i: int = e[0]
		var q: float = e[1]
		var d: Vector3 = ((p[i + 1] as Vector3) - (p[i] as Vector3)).normalized()
		if q < 1e-4 and i > 0:
			d = (d + ((p[i] as Vector3) - (p[i - 1] as Vector3)).normalized()).normalized()
		var x := d.cross(Vector3(0, 0, 1)).normalized()
		var z := x.cross(d)
		var c := (p[i] as Vector3).lerp(p[i + 1], q)
		var w := lerpf(float(wide[i]), float(wide[i + 1]), q) * 0.5
		var t := lerpf(float(deep[i]), float(deep[i + 1]), q) * 0.5
		var ring := []
		for v: Vector2 in [Vector2(1, 0.55), Vector2(0.62, 1), Vector2(-0.62, 1), Vector2(-1, 0.55), Vector2(-1, -0.55), Vector2(-0.62, -1), Vector2(0.62, -1), Vector2(1, -0.55)]:
			ring.append(c + x * v.x * w + z * v.y * t)
		rings.append(ring)
		var l2: float = (p[i] as Vector3).distance_to(p[i + 1])
		var near := minf(q * l2 if i > 0 else 1.0, (1.0 - q) * l2 if i < n - 2 else 1.0)
		heat.append(clampf(1.0 - near / 0.085, 0.05, 1.0))
	# (each face its own flat, so the bar has edges)
	for j in 8:
		var rows := []
		var cols := []
		for i in rings.size():
			rows.append([rings[i][j], rings[i][(j + 1) % 8]])
			cols.append([Color(1, heat[i], 0), Color(1, heat[i], 0)])
		b.group()
		b.paint(Color(1, 0.2, 0), Q.IRON)
		var mid: Vector3 = ((rings[0][0] as Vector3) + (rings[0][4] as Vector3)) * 0.5
		var o: Vector3 = ((rings[0][j] as Vector3) + (rings[0][(j + 1) % 8] as Vector3)) * 0.5 - mid
		G.grid_c(b, rows, cols, func(_p: Vector3) -> Vector3: return o)
	b.group()
	b.paint(Color(0.8, 0.3, 0), Q.IRON)
	var last: Array = rings[-1]
	var tip := Vector3.ZERO
	for v: Vector3 in last:
		tip += v / 8.0
	var dd: Vector3 = ((p[-1] as Vector3) - (p[-2] as Vector3)).normalized()
	for j in 8:
		b.tri(b.add(last[j]), b.add(last[(j + 1) % 8]), b.add(tip + dd * 0.004), dd)
	for i in range(1, n - 1):
		var k: int = i * 5
		var ring: Array = rings[k]
		var c: Vector3 = p[i]
		var loop := []
		for j in 9:
			var f := float(j)
			var v := (ring[int(f) % 8] as Vector3).lerp(ring[(int(f) + 1) % 8], f - int(f))
			loop.append(c + (v - c) * 1.02)
		Q.weld(b, loop, 0.0058 if float(wide[i]) < 0.03 else 0.0074, false, 5)


# A plate over a joint on both faces: an arm of it along each bar that meets there, a bead down its edges.
static func _gusset(b, c: Vector3, arms: Array, r: float, side: float) -> void:
	var pts := []
	for i in arms.size():
		var d: Vector3 = arms[i]
		var x := d.cross(Vector3(0, 0, 1)).normalized()
		pts.append([atan2(d.y, d.x) - 0.2, c + d * r - x * -r * 0.2])
		pts.append([atan2(d.y, d.x) + 0.2, c + d * r + x * -r * 0.2])
	pts.sort_custom(func(a, e): return a[0] < e[0])
	var out := []
	for i in pts.size():
		var p: Vector3 = pts[i][1]
		var q: Vector3 = pts[(i + 1) % pts.size()][1]
		out.append(p)
		# (between two arms the edge curves in toward the joint)
		for k in [0.33, 0.67]:
			var m := p.lerp(q, k)
			if p.distance_to(q) > r * 0.6:
				m = m.lerp(c, 0.22)
			out.append(m)
	for z: float in [-1.0, 1.0]:
		var rows := [[], [], [], []]
		var cols := [[], [], [], []]
		for i in out.size() + 1:
			var p: Vector3 = out[i % out.size()]
			for k in 4:
				var q := c.lerp(p, [0.0, 0.9, 1.0, 1.0][k])
				q.z = c.z + (p.z - c.z) * 0.6 * [0.0, 0.9, 1.0, 1.0][k] + z * [0.0205, 0.0205, 0.0175, 0.011][k]
				rows[k].append(Vector3(q.x * side, q.y, q.z))
				cols[k].append(Color(1, [0.15, 0.7, 1.0, 1.0][k], 0))
		b.group()
		b.paint(Color(1, 0.4, 0), Q.IRON)
		G.grid_c(b, rows, cols, func(p: Vector3) -> Vector3: return Vector3((p.x - c.x * side) * 0.3, (p.y - c.y) * 0.3, z * 0.05))
		for i in arms.size():
			var p: Vector3 = c + (arms[i] as Vector3) * r * 0.72
			p.z = c.z + (p.z - c.z) * 0.6 + z * 0.0195
			_bolt(b, p, Vector3(0, 0, z), 0.0098, side)


# The leather between two struts: hung a little slack, its free edge cut in one sweep and bound.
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
		var end := lerpf(0.985, 1.0 if inner else 0.985, u) - (0.12 if not inner else 0.09) * arch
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
float line(float d, float w) { float f = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - f, w + f, abs(d)); }
void fragment() {
	float across = fract(UV.y);
	float by = min(across, 1.0 - across);
	float px = length(fwidth(VERTEX));
	float far = 1.0 - smoothstep(0.002, 0.006, px);
	vec2 at = vec2(abs(rp.x), rp.y);
	float m = fbm(rp * 9.0);
	float grain = vn(rp * 130.0) * 0.6 + vn(rp * 62.0 + 5.0) * 0.4;
	// the hide: blue black in its hollows, worn to a dusty blue on its ridges, creases fanning out from the wrist
	vec3 c = mix(vec3(0.045, 0.075, 0.175), vec3(0.135, 0.225, 0.47), clamp(0.05 + 0.75 * m + 0.25 * grain, 0.0, 1.0));
	float cr = vn(vec3(UV.y * 26.0, UV.x * 3.5, 2.0)) * 0.6 + vn(vec3(UV.y * 55.0 + UV.x * 4.0, UV.x * 7.0, 9.0)) * 0.4;
	float crease = smoothstep(0.62, 0.78, cr);
	c = mix(c, vec3(0.20, 0.31, 0.58), crease * 0.35);
	c *= 1.0 - 0.3 * smoothstep(0.36, 0.22, cr);
	c *= mix(0.42, 1.0, smoothstep(0.0, 0.12, by));
	float h = 0.0009 * grain + 0.002 * m + 0.0012 * crease;
	float rough = 0.5; float shine = 0.0; vec3 tint = vec3(0.65, 0.75, 1.0);
	// the nearest mend
	float best = 1.0; vec2 q = vec2(0.0); vec2 hs = vec2(1.0); float iron = 0.0; float seed = 0.0;
	for (int i = 0; i < N_P; i++) {
		vec2 d = at - P_AT[i].xy;
		d = vec2(d.x * P_TURN[i].x + d.y * P_TURN[i].y, -d.x * P_TURN[i].y + d.y * P_TURN[i].x);
		vec2 o = abs(d) - P_AT[i].zw;
		float e = max(max(o.x, o.y), (o.x + o.y) * 0.707 + 0.012);
		if (e < best) { best = e; q = d; hs = P_AT[i].zw; iron = P_TURN[i].z; seed = float(i); }
	}
	best += 0.004 * (vn(vec3(q * 60.0, seed)) - 0.5) * (1.0 - iron);
	float f = max(fwidth(best), 1e-5);
	float on = 1.0 - smoothstep(-f, f, best);
	// (round the edge: which side of the mend, and how far along it)
	vec2 rel = abs(q) / hs;
	float along = rel.x > rel.y ? q.y : q.x;
	c *= 1.0 - 0.55 * smoothstep(0.012, 0.0, best) * (1.0 - on);
	if (iron > 0.5) {
		float t = clamp(smoothstep(-0.045, -0.004, best) + 0.28 * (fbm(rp * 30.0) - 0.5), 0.0, 1.0);
		vec3 mc = temper(t) * (0.62 + 0.6 * m);
		mc = mix(mc, vec3(0.055, 0.05, 0.06), smoothstep(0.62, 0.8, vn(rp * 80.0)) * 0.6);
		// rivets all round, in from the edge
		vec2 n2 = floor(hs * 2.0 / 0.042);
		vec2 g1 = (q + hs) / (hs * 2.0) * n2;
		vec2 gi = clamp(floor(g1), vec2(0.0), n2 - 1.0);
		float rim = (gi.x < 0.5 || gi.y < 0.5 || gi.x > n2.x - 1.5 || gi.y > n2.y - 1.5) ? 1.0 : 0.0;
		float rd = length(q - ((gi + 0.5) / n2 * 2.0 - 1.0) * hs * 0.97);
		float riv = (1.0 - smoothstep(0.0068, 0.0078, rd)) * rim;
		mc *= 1.0 - 0.6 * smoothstep(0.0125, 0.007, rd) * rim * (1.0 - riv);
		mc = mix(mc, vec3(0.50, 0.52, 0.58) * (1.15 - 60.0 * rd), riv);
		// the bead round it
		float bead = smoothstep(0.0052, 0.0035, abs(best + 0.002));
		float k = mix(coins(along / 0.0085, 0.25), 0.6, 1.0 - far);
		mc = mix(mc, mix(vec3(0.14, 0.12, 0.15), vec3(0.50, 0.48, 0.54), k), bead);
		float on2 = max(on, bead);
		c = mix(c, mc, on2);
		h = mix(h, 0.0022 + 0.0035 * riv * (1.0 - rd / 0.0078) + 0.0025 * bead * k + 0.0008 * m, on2);
		rough = mix(rough, 0.42, on2);
		shine = on2 * 0.85;
	} else {
		float tone = fract(seed * 0.37 + 0.2);
		vec3 pc = mix(mix(vec3(0.085, 0.07, 0.095), vec3(0.11, 0.08, 0.23), tone), mix(vec3(0.27, 0.23, 0.27), vec3(0.29, 0.23, 0.50), tone), clamp(fbm(rp * 14.0 + seed * 3.0) * 0.8 + 0.3 * grain, 0.0, 1.0));
		pc = mix(pc, pc * 1.9, smoothstep(-0.006, 0.0, best) * 0.6);
		c = mix(c, pc, on);
		// cord over and over its edge, slanting
		float sl = along + best * 0.55;
		float sp = abs(fract(sl / 0.0175) - 0.5) * 0.0175;
		float st = (1.0 - smoothstep(0.0018, 0.0032, sp)) * (1.0 - smoothstep(0.0075, 0.0095, abs(best + 0.001)));
		st = mix(st, 0.4 * (1.0 - smoothstep(0.0075, 0.0095, abs(best + 0.001))), smoothstep(0.004, 0.009, px));
		c = mix(c, vec3(0.47, 0.52, 0.68), st * 0.85);
		h += on * 0.0018 + st * 0.0014;
		rough = mix(rough, 0.6, on);
	}
	// the free edge: folded over and sewn
	float hem = 1.0 - smoothstep(0.0165, 0.0195, vc.b);
	c = mix(c, vec3(0.055, 0.06, 0.105) * (0.8 + 0.7 * grain), hem * 0.85);
	c = mix(c, vec3(0.40, 0.46, 0.64), line(vc.b - 0.0125, 0.0013) * step(0.35, fract(across * 32.0)) * 0.7);
	h += 0.002 * hem;
	c *= mix(0.45, 1.0, vc.r);
	NORMAL = bump(normalize(NORMAL), VERTEX, h, 0.75 * mix(0.35, 1.0, far));
	vec3 nn = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float r_ = seen(mirror(INV_VIEW_MATRIX, v, nn));
	vec3 lin = L(clamp(c, 0.0, 1.0));
	lin = mix(lin, L(clamp(c * (0.35 + 1.15 * r_), 0.0, 1.0)) + L(tint) * pow(max(r_, 0.0), 3.0) * 0.14, shine);
	vec3 l1 = normalize((VIEW_MATRIX * vec4(0.35, 0.75, 0.55, 0.0)).xyz);
	lin += L(vec3(0.36, 0.46, 0.72)) * pow(max(abs(dot(nn, normalize(v + l1))), 0.0), 16.0) * 0.35 * (1.0 - shine);
	ALBEDO = lin;
	ROUGHNESS = rough;
	SPECULAR = 0.38;
	RIM = 0.14;
	RIM_TINT = 0.6;
	BACKLIGHT = L(vec3(0.16, 0.26, 0.55)) * 0.4 * (1.0 - on);
}
"""
