# The demon cadet's wings (cadet_demon.gd), put together from audio gear: the arm and the four fingers are telescopic chrome
# aerials (tubes that step thinner at every collar, a little ball on each tip), jointed with graphite pods; where a demon's
# claw would be, a big amplifier knob on the back of the wrist and a small speaker on its front. The skin is plum speaker
# cloth, stretched like an umbrella's with a scalloped, frayed edge, one mended tear by his side, and down each panel between
# two fingers a glowing wire laid as a wave clipped flat, traveling slowly outward.
# (No mark here may look like a letter or a sign: the wave is a low, even, flat-topped one that never turns back, every period
# the same, and the mended tear one soft curve under a close row of equal stitches. Keep both that way.)
# Built where they hang from (his back), +x out: wing_motion.gd beats them by their joints and wing_fold.gd shuts them down
# his back as he stands. Surface 0 the cloth (UV: x along the fingers, y panel + across; UV2: the panel laid flat, in model
# units, x from its middle line, y out from the wrist; COLOR.r light, g how far from the free edge, b how wide it is there),
# surface 1 the hardware (CUSTOM0.w
# its part, the numbers of cadet_demon_horns.gd and then: 8 speaker cone, 9 the knob's face, 10 rubber bellows).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const L = preload("res://scripts/tall/cadet_look.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const CR = preload("res://scripts/tall/cadet_demon_horns.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")

const ROOT := Vector3(0.135, 1.71, -0.145)
const S := Vector3(0.0, 0.0, 0.0)
const E := Vector3(0.25, 0.24, -0.1)
const W := Vector3(0.42, 0.68, -0.12)
# Each finger's middle and tip, from the wrist (the leading one first): a fan, each bowed a little by the cloth's pull
const FINGERS := [
	[Vector3(0.442, -0.43, -0.07), Vector3(0.84, -0.9, 0.05)],
	[Vector3(0.322, -0.614, -0.08), Vector3(0.6, -1.25, 0.02)],
	[Vector3(0.148, -0.698, -0.075), Vector3(0.26, -1.4, 0.02)],
	[Vector3(-0.045, -0.585, -0.06), Vector3(-0.06, -1.17, 0.0)],
]
# Shut: clear of the module on his back, the aerials slid in a little, the cloth puffed out between them (a pleat below 0) as
# on a rolled umbrella, so its light shows from behind
const FOLD := {"back": 0.1, "hand": Vector3(0.03, -0.985, -0.13), "reach": 0.86, "yaw": 0.24, "fan": 0.074, "pleat": -0.034}
# A finger's sections: where each ends, how thick it is
const STEPS := [[0.25, 0.0235], [0.46, 0.0195], [0.66, 0.0156], [0.84, 0.0118], [1.0, 0.0082]]
const CLOTH := 0.905            # how far out along a finger the cloth is made fast
const SCALLOP := 0.15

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
		mi.name = "Cadet_Wing"
		mi.mesh = _mesh(side)
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


# [the cloth, the hardware]
static func materials() -> Array:
	return [K.material("cadet_demon_wing_cloth", "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + L.UNIFORMS + C.LIB + CLOTH_CODE, L.params("demon")),
			K.material("cadet_demon_wing_gear", "shader_type spatial;\nrender_mode diffuse_burley;\n" + L.UNIFORMS + C.LIB + C.VARY + GEAR_CODE,
					L.params("demon").merged({"wrist_at": Vector2(W.x, W.y), "elbow_at": Vector2(E.x, E.y)}))]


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
	for i in FINGERS.size():
		_aerial(b, ribs[i], side, 1.0 if i != 3 else 0.92, i == 2 and side > 0.0 or i == 1 and side < 0.0)
	_arm(b, side)
	_joints(b, side)
	var final := ArrayMesh.new()
	for m: ArrayMesh in [s.commit_rigid(), b.commit_rigid()]:
		final.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0), [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	WingMotion.tag(final, WingMotion.membrane(S, E, W, FINGERS))
	_cache[key] = final
	return final


# ---------------- the cloth ----------------

# The cloth between two ribs, hollowed a little by the wind, its free edge drawn up in one clean arch.
static func _panel(s, A: Array, B: Array, id: float, side: float) -> void:
	var nt := 14
	var ns := 12
	var inner := id > 2.5
	var long := ((A[-1] as Vector3).distance_to(A[0]) + (B[-1] as Vector3).distance_to(B[0])) * 0.5 if not inner else (A[-1] as Vector3).distance_to(A[0])
	# the panel's own middle line: the wave runs square along it
	var da := Vector2((A[-1] as Vector3).x - (A[0] as Vector3).x, (A[-1] as Vector3).y - (A[0] as Vector3).y).normalized()
	var db := Vector2((B[-1] as Vector3).x - (B[0] as Vector3).x, (B[-1] as Vector3).y - (B[0] as Vector3).y).normalized()
	var axis := (da + db).normalized() if not inner else Vector2(0, -1)
	var over := Vector2(axis.y, -axis.x)
	var rows := []
	var uvs := []
	var uv2s := []
	var cols := []
	for i in nt + 1:
		rows.append([])
		uvs.append([])
		uv2s.append([])
		cols.append([])
	for j in ns + 1:
		# (closer together near the ribs, where the arch turns quickest)
		var u := float(j) / ns
		u = lerpf(u, 0.5 - 0.5 * cos(PI * u), 0.45)
		var arch := pow(sin(PI * u), 0.8) if j > 0 and j < ns else 0.0
		var end := lerpf(CLOTH, 1.0 if inner else CLOTH, u) - (SCALLOP if not inner else 0.1) * arch
		for i in nt + 1:
			var t := end * pow(float(i) / nt, 0.95)
			var pa: Vector3 = DemonWings._at(A, t)
			var pb: Vector3 = DemonWings._at(B, t)
			var p := pa.lerp(pb, u)
			p.z -= (0.045 if not inner else 0.03) * arch * smoothstep(0.0, 0.4, t)
			rows[i].append(Vector3(p.x * side, p.y, p.z))
			uvs[i].append(Vector2(t, id + u * 0.999))
			var o := Vector2(p.x - W.x, p.y - W.y)
			var out := o.dot(axis)
			# (halfway between the two fingers all the way out, bowed as they are: neither may cover half of a wave)
			var mid := (_beside(A, axis, over, out) + _beside(B, axis, over, out)) * 0.5 if not inner else 0.0
			uv2s[i].append(Vector2(o.dot(over) - mid, out))
			cols[i].append(Color(1.0 - 0.5 * exp(-t * 9.0), clampf((end - t) * long / 0.25, 0.0, 1.0), clampf(pa.distance_to(pb) / 0.6, 0.0, 1.0), 1))
	s.group()
	G.grid_c(s, rows, cols, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), false, uvs, uv2s)


# How far to the side of a panel's axis a finger lies, `out` along that axis from the wrist.
static func _beside(rib: Array, axis: Vector2, over: Vector2, out: float) -> float:
	var last := Vector2.ZERO
	for p: Vector3 in rib:
		var o := Vector2(p.x - W.x, p.y - W.y)
		var at := Vector2(o.dot(over), o.dot(axis))
		if at.y >= out:
			return lerpf(last.x, at.x, clampf((out - last.y) / maxf(at.y - last.y, 0.0001), 0.0, 1.0))
		last = at
	return last.x


# ---------------- the hardware ----------------

# A rod along a rib: strips of [part, [[along 0..1, radius]..]] end to end, a hard edge between two.
static func _rod(b, path: Array, side: float, sides: int, strips: Array, bend := Callable()) -> void:
	var up := Vector3(0, 0, 1)
	var fr: Array = K.frames(path, up)
	var long := (path[0] as Vector3).distance_to(path[-1])
	for s: Array in strips:
		b.group()
		b.paint(Color.WHITE, s[0])
		var prof: Array = s[1]
		var base: int = b.v.size()
		for i in prof.size():
			var t: float = prof[i][0]
			var f := clampf(t, 0.0, 1.0) * (path.size() - 1)
			var k := mini(int(f), path.size() - 2)
			var c := (path[k] as Vector3).lerp(path[k + 1], f - k)
			if t > 1.0:
				c += (fr[-1][2] as Vector3) * (t - 1.0) * long
			if bend.is_valid():
				c += bend.call(t)
			var sd := (fr[k][0] as Vector3).lerp(fr[k + 1][0], f - k).normalized()
			var u := (fr[k][1] as Vector3).lerp(fr[k + 1][1], f - k).normalized()
			for j in sides + 1:
				var a := TAU * (j % sides) / sides
				var p := c + (sd * cos(a) + u * sin(a)) * float(prof[i][1])
				b.add(Vector3(p.x * side, p.y, p.z), Vector2(float(j) / sides, float(i) / (prof.size() - 1)), Vector2(t, t * long))
		for i in prof.size() - 1:
			var dt := (float(prof[i + 1][0]) - float(prof[i][0])) * long
			var dr := float(prof[i + 1][1]) - float(prof[i][1])
			for j in sides:
				var p := base + i * (sides + 1) + j
				# (outside is to the right of the way the strip runs, whichever wing it is)
				var f := clampf(float(prof[i][0]), 0.0, 1.0) * (path.size() - 1)
				var k := mini(int(f), path.size() - 2)
				var a := TAU * (j + 0.5) / sides
				var rad := (fr[k][0] as Vector3) * cos(a) + (fr[k][1] as Vector3) * sin(a)
				var o := rad * dt - (fr[k][2] as Vector3) * dr
				o.x *= side
				b.tri(p, p + 1, p + sides + 2, o)
				b.tri(p, p + sides + 2, p + sides + 1, o)


# A telescopic finger: tube, collar, thinner tube, collar .. and a ball on its tip. (kinked: its last section got bent once.)
static func _aerial(b, rib: Array, side: float, fat: float, kinked: bool) -> void:
	var long := (rib[0] as Vector3).distance_to(rib[-1])
	var strips := []
	var t0 := 0.0
	for i in STEPS.size():
		var t1: float = STEPS[i][0]
		var r: float = float(STEPS[i][1]) * fat
		var last := i == STEPS.size() - 1
		var w := 0.011 / long
		# the tube (a row in the middle, so it bows with the cloth)
		var row := [[t0, r]]
		var n := 2 if i < 3 else 1
		for k in range(1, n):
			row.append([lerpf(t0, t1 - w, k / float(n)), r])
		row.append([t1 - (w if not last else 0.0), r])
		strips.append([3.0, row])
		if not last:
			var r1: float = float(STEPS[i + 1][1]) * fat
			strips.append([3.0, [[t1 - w, r], [t1 - w * 0.9, r * 1.24], [t1 + w * 0.7, r * 1.24], [t1 + w * 1.2, r * 1.02], [t1 + w * 1.2, r1]]])
			t0 = t1 + w * 1.2
	var k := 1.0 / long
	var rb := 0.0185
	strips.append([3.0, [[1.0, 0.0085 * fat], [1.0 + 0.003 * k, 0.0125], [1.0 + 0.012 * k, rb], [1.0 + 0.024 * k, rb * 0.93], [1.0 + 0.034 * k, 0.0105], [1.0 + 0.039 * k, 0.0008]]])
	var side_way: Vector3 = ((rib[-1] as Vector3) - (rib[0] as Vector3)).cross(Vector3(0, 0, 1)).normalized()
	var bend := func(t: float) -> Vector3: return side_way * maxf(t - 0.925, 0.0) * long * 0.62 + Vector3(0, 0, maxf(t - 0.925, 0.0) * long * 0.3)
	_rod(b, rib, side, 10, strips, bend if kinked else Callable())


# The arm: a rubber bellows out of his back, two stepped tubes to the elbow, two more to the wrist, a lead along each.
static func _arm(b, side: float) -> void:
	var up := K.spline([Vector3(-0.012, -0.03, 0.07), Vector3(0.0, -0.002, 0.012), E * 0.5 + Vector3(0.008, 0.012, 0.0), E], 30)
	# (the rubber covers all of the arm that bends as the wing shuts: the shoulder to 0.4 of the way to the elbow)
	var rub := []
	for i in 19:
		rub.append([lerpf(0.0, 0.63, i / 18.0), (0.041 if i % 2 == 1 else 0.032) * lerpf(0.86, 1.0, i / 18.0)])
	_rod(b, up, side, 10, [
		[10.0, rub],
		[3.0, [[0.63, 0.03], [0.633, 0.0425], [0.665, 0.0425], [0.672, 0.0335]]],
		[3.0, [[0.672, 0.0335], [0.75, 0.0335], [0.82, 0.0335]]],
		[3.0, [[0.82, 0.0335], [0.824, 0.0395], [0.85, 0.0395], [0.855, 0.034], [0.855, 0.0285]]],
		[3.0, [[0.855, 0.0285], [0.97, 0.0285]]]])
	var fore := K.spline([E, E.lerp(W, 0.5) + Vector3(0.012, 0.0, -0.012), W], 16)
	_rod(b, fore, side, 10, [
		[3.0, [[0.06, 0.0315], [0.24, 0.0315], [0.42, 0.0315]]],
		[3.0, [[0.42, 0.0315], [0.424, 0.0385], [0.456, 0.0385], [0.463, 0.0325], [0.463, 0.0262]]],
		[3.0, [[0.463, 0.0262], [0.7, 0.0262], [0.95, 0.0262]]]])
	# the leads: one along the back of the upper arm, one slack on the outer side of the other bone
	for q: Array in [[E * 0.5 + Vector3(0.0, 0.0, -0.03), E * 0.74 + Vector3(0.012, -0.012, -0.05), E + Vector3(0.012, -0.012, -0.03)],
			[E + Vector3(-0.004, 0.016, -0.016), E.lerp(W, 0.45) + Vector3(-0.058, 0.0, -0.03), W + Vector3(-0.022, -0.045, -0.02)]]:
		var path := K.spline(G.mir(q, side), 12)
		b.group()
		b.paint(Color.WHITE, 5.0)
		b.round_tube(path, Vector3(0, 0, 1), 6, func(_t: float) -> float: return 0.0092, true)


# The pods on the joints: the socket on his back, the elbow, and the wrist's knob (behind) and speaker (in front).
static func _joints(b, side: float) -> void:
	var m := func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)
	CR._turned(b, m.call(S + Vector3(0.004, 0.0, 0.016)), m.call(Vector3(0.3, 0.1, -1.0)), 14, 0.0, [
		[6.0, [[-0.03, 0.036], [0.004, 0.039], [0.011, 0.037]]],
		[3.0, [[0.0105, 0.038], [0.0135, 0.0392], [0.0185, 0.0375], [0.021, 0.033], [0.018, 0.026]]]])
	# the elbow
	for z: float in [1.0, -1.0]:
		CR._turned(b, m.call(E), Vector3(0, 0, z), 14, 0.0, [
			[6.0, [[0.0, 0.0465], [0.02, 0.0455], [0.025, 0.0425]]],
			[3.0, [[0.0245, 0.0428], [0.0275, 0.0415], [0.031, 0.0345], [0.031, 0.031]]],
			[9.0, [[0.031, 0.031], [0.0325, 0.015], [0.0328, 0.0006]]]])
	# the wrist: its body, the knob behind
	CR._turned(b, m.call(W), Vector3(0, 0, -1), 24, 0.0, [
		[6.0, [[-0.012, 0.067], [0.0, 0.0695], [0.016, 0.0695], [0.02, 0.067]]],
		[3.0, [[0.0198, 0.065], [0.0225, 0.0735], [0.027, 0.0735], [0.031, 0.069], [0.033, 0.05]]],
		[4.0, [[0.031, 0.0615], [0.036, 0.0615], [0.071, 0.0565], [0.0778, 0.0515]], 0.07],
		[3.0, [[0.0772, 0.0495], [0.0795, 0.0475], [0.0805, 0.043]]],
		[9.0, [[0.0805, 0.043], [0.0785, 0.021], [0.078, 0.0008]]]], 0.075)
	# ...and the speaker in front
	CR._turned(b, m.call(W), Vector3(0, 0, 1), 20, 0.0, [
		[6.0, [[0.012, 0.067], [0.03, 0.064]]],
		[3.0, [[0.0295, 0.0665], [0.0325, 0.0685], [0.0385, 0.066], [0.0405, 0.06], [0.038, 0.055]]],
		[7.0, [[0.0382, 0.0552], [0.0392, 0.052], [0.0378, 0.0485]]],
		[8.0, [[0.038, 0.049], [0.027, 0.034], [0.021, 0.021]]],
		[4.0, [[0.02, 0.0215], [0.0285, 0.0175], [0.0335, 0.0095], [0.035, 0.0006]]]])


const CLOTH_CODE := """
varying vec3 rp;
varying vec4 vc;
varying flat float pid;
void vertex() { rp = CUSTOM0.xyz; vc = COLOR; pid = floor(UV.y + 0.0005); }
// how far p is from a wave clipped flat (above it more than 0, below it less), a true function of x that never turns back: long tops and bottoms (0.41 of a period
// each), short leaning steps between them (two thirds as long at the full height), the corners rounded
float clipped(vec2 p, float per, float amp, float ph) {
	float x = abs(fract(p.x / per - ph) - 0.5) * per - 0.25 * per;   // one step and half of the flats beside it; the rest mirrors
	vec2 st = normalize(vec2(0.09 * per, 2.0 * amp));
	float side = p.y * st.x - x * st.y;                              // to the step's own line, above it above 0
	float r = min(0.4 * amp, 0.008);
	float a = p.y - amp;
	float f = min(max(a, side), -r) + length(max(vec2(a, side) + r, 0.0));
	float b = p.y + amp;
	return max(min(f, b), r) - length(max(r - vec2(f, b), 0.0));
}
void fragment() {
	float across = clamp((UV.y - pid) / 0.999, 0.0, 1.0);
	float s = UV2.y;                                      // model units: out from the wrist
	float w = vc.b * 0.6;
	vec2 q = UV2;                                         // ...and across from the panel's middle line
	float edge = vc.g * 0.25;                             // to the free edge
	float rib = min(across, 1.0 - across) * w;            // to the nearer finger
	float right = step(0.0, rp.x);
	vec3 rx = vec3(abs(rp.x), rp.yz);
	float cloud = n3(rx * 7.0) * 0.6 + n3(rx * 19.0) * 0.4;
	// the weave: over and under, a little hole at every crossing
	vec2 g = q / 0.0125;
	float fine = clamp(1.5 - length(fwidth(g)) * 1.5, 0.0, 1.0);
	vec2 f = fract(g) - 0.5;
	float over = mod(floor(g.x) + floor(g.y), 2.0);
	float th = over < 0.5 ? (1.0 - 3.4 * f.x * f.x) * (1.0 - 1.2 * f.y * f.y) : (1.0 - 3.4 * f.y * f.y) * (1.0 - 1.2 * f.x * f.x);
	float hole = smoothstep(0.3, 0.44, min(abs(f.x), abs(f.y)));
	vec3 warp = mix(panel_col * 1.1, panel_hi_col, 0.34 + 0.3 * cloud);
	vec3 c = warp * mix(0.86, 0.45 + 0.75 * th - 0.4 * hole, fine);
	// the pull of the cloth toward each finger: soft folds fanning out from the wrist
	float fold = n3(vec3(across * 9.0 + pid * 11.0, s * 0.8, 3.0)) - 0.5;
	c *= 1.0 + 0.32 * fold;
	// the pocket each finger lies in: a sewn line beside it, the cloth over the tube a little lighter and rubbed
	float in_pocket = smoothstep(0.036, 0.032, rib) * smoothstep(0.16, 0.3, s) * step(pid, 2.5);
	float sew = smoothstep(0.0032, 0.0016, abs(rib - 0.039)) * smoothstep(0.16, 0.3, s);
	float dash = smoothstep(0.18, 0.26, abs(fract(s / 0.03) - 0.5));
	c = mix(c, c * 1.28 + 0.02, in_pocket * 0.7);
	c = mix(c, mix(c, metal_col, 0.55), sew * dash * fine);
	c *= mix(1.0, 0.62, smoothstep(0.03, 0.0, rib) * (1.0 - in_pocket));
	float hgt = th * 0.0011 * fine + 0.0025 * smoothstep(0.044, 0.03, rib) + 0.004 * fold;

	// ---- mended: on the panel by his side one tear, a single soft curve, drawn shut by a close row of equal stitches
	float ang = right > 0.5 ? 0.3 : 0.2;
	vec2 pc = q - (right > 0.5 ? vec2(0.158, 0.715) : vec2(0.15, 0.7));
	pc = vec2(pc.x * cos(ang) + pc.y * sin(ang), pc.y * cos(ang) - pc.x * sin(ang));     // y along the tear
	float half_ = right > 0.5 ? 0.088 : 0.077;
	float k = pc.y / half_;
	float bow = pc.x - 0.014 * (1.0 - k * k);                                       // across, from its curve
	float on3 = step(2.5, pid);
	float open_ = 0.0066 * sqrt(max(1.0 - k * k, 0.0));
	float sa = max(fwidth(bow), 0.0008);
	float tear = smoothstep(sa, -sa, abs(bow) - open_) * on3 * step(abs(k), 1.0);
	float pucker = exp(-abs(bow) / 0.011) * smoothstep(1.12, 0.9, abs(k)) * on3;
	float cell = pc.y / 0.011;
	float row = (fract(cell) - 0.5) * 0.011;                                        // from the middle of the nearest stitch
	float in_row = step(abs((floor(cell) + 0.5) * 0.011), half_ - 0.003) * on3;
	float sd = length(vec2(max(abs(bow) - 0.0125, 0.0), row));
	float r0 = 0.0026;
	float ca = max(fwidth(pc.y) + fwidth(pc.x), 1e-5);
	float sfine = clamp(1.5 - ca / 0.0045, 0.0, 1.0);
	// (far off the row runs together into one quiet band)
	float cable = mix(smoothstep(0.0165, 0.0125, abs(bow)) * 0.42, smoothstep(r0 + 0.5 * ca, r0 - 0.5 * ca, sd), sfine) * in_row;
	float rnd_ = sqrt(max(1.0 - sd * sd / (r0 * r0), 0.0));
	c *= 1.0 - 0.35 * pucker;
	c = mix(c, c * 1.7 + 0.04, smoothstep(0.0045, 0.0015, abs(abs(bow) - open_ - 0.002)) * smoothstep(1.02, 0.9, abs(k)) * on3 * sfine);
	c = mix(c, rubber_col * 0.35, tear);
	hgt -= 0.002 * pucker;

	// ---- the wave: a glowing wire along each panel between two fingers
	// (a flat line at the wrist, where the panel is narrow, that grows into its even waves on the way out)
	float amp = 0.0262 * smoothstep(0.2, 0.48, s) + 0.0004;
	// (and it dims away well before the edge, so no half period stands there cut off)
	float ph = TIME * 0.25 + pid * 0.37;
	float sg = clipped(vec2(s, q.x), 0.205, amp, ph);
	float d = abs(sg);
	vec2 gr = vec2(clipped(vec2(s + 0.002, q.x), 0.205, amp, ph), clipped(vec2(s, q.x + 0.002), 0.205, amp, ph)) - sg;
	// (its width as the cloth lies now, open or gathered: the distance measured on the drawn surface)
	vec3 nn = normalize(NORMAL);
	vec3 r1 = cross(dFdy(VERTEX), nn);
	vec3 r2 = cross(nn, dFdx(VERTEX));
	float det = dot(dFdx(VERTEX), r1);
	float stretch = clamp(length(gr.x * (dFdx(s) * r1 + dFdy(s) * r2) + gr.y * (dFdx(q.x) * r1 + dFdy(q.x) * r2)) / 0.002 / max(abs(det), 1e-9) * length(MODEL_MATRIX[0].xyz), 1.0, 4.0);
	float aa = max(fwidth(sg), 1e-5);
	float hw = 0.0088 * stretch;
	float lw = max(hw, 0.7 * aa);
	float on = smoothstep(0.16, 0.24, s) * smoothstep(0.025, 0.15, edge) * step(pid, 2.5);
	float line = (1.0 - smoothstep(lw - 0.7 * aa, lw + 0.7 * aa, d)) * on * min(1.0, 0.35 + 0.65 * hw / lw);
	// (far off, where the wire is thinner than a pixel, it gives way to an even glow over the lane it runs in)
	float far = smoothstep(0.022, 0.055, aa / stretch);
	line *= 1.0 - 0.55 * far;
	float lane = smoothstep(amp + 0.035, amp - 0.01, abs(q.x)) * on * far;
	float halo = exp(-max(d - hw, 0.0) / (0.017 * stretch)) * on;
	vec3 hot = mix(light_col, light2_col, smoothstep(0.3, 1.15, s));
	float mid = 1.0 - smoothstep(0.0, 0.75 * lw, d);
	vec3 wire = mix(hot, vec3(1.0, 0.93, 0.88), 0.42 * mid);

	// ---- the free edge: threads of uneven length, the cross threads gone from the last of them
	float n = floor(g.x);
	float len = rnd(ivec3(int(n), int(pid) + 7, int(right)));
	float nick = 0.012 * n3(vec3(q.x * 30.0, pid * 3.0, right * 5.0));
	float fray = mix(0.012, 0.004 + 0.028 * len, fine) + nick;
	bool gone = edge < fray && s > 0.3;
	bool gap = fine > 0.45 && edge < fray + 0.014 && abs(f.x) > 0.3 && s > 0.3;
	if (gone || gap) { discard; }
	c = mix(c, c * 1.5 + 0.03, smoothstep(0.05, 0.01, edge) * 0.55);
	c *= vc.r;
	c = mix(c, hot * 0.55, halo * 0.35);
	c = mix(c, hot, line * 0.8);
	c = mix(c, mix(panel_hi_col, light3_col, 0.3) * mix(0.8, 0.55 + 0.5 * rnd_, sfine), cable);
	hgt = mix(hgt, 0.002 + 0.002 * rnd_, cable * sfine);
	hgt += 0.006 * line * mid * clamp(1.4 - aa * 160.0, 0.0, 1.0);
	NORMAL = relief(VERTEX, nn, hgt * length(MODEL_MATRIX[0].xyz));
	ALBEDO = lin(clamp(c, 0.0, 1.0));
	ROUGHNESS = mix(0.86, 0.45, max(cable, line));
	SPECULAR = mix(0.2, 0.45, cable);
	RIM = 0.12 * (1.0 - cable);
	RIM_TINT = 0.6;
	BACKLIGHT = lin(mix(panel_hi_col, light_col, 0.25)) * 0.42 * (1.0 - tear) * (1.0 - cable) * (1.0 - in_pocket * 0.5);
	EMISSION = lin(wire) * line * 1.2 + lin(hot) * (halo * halo * 0.2 + lane * 0.24);
}
"""

const GEAR_CODE := """
uniform vec2 wrist_at;
uniform vec2 elbow_at;

void vertex() { rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb; }
void fragment() {
	float px = length(fwidth(rp));
	float calm = clamp(1.5 - px * 130.0, 0.0, 1.0);           // 1 up close .. 0 where a tube is a few pixels thick
	float wear = n3(rp * 42.0) * 0.6 + n3(rp * 140.0) * 0.4;
	float kn = UV.x * 28.0;
	float kfine = clamp(1.6 - fwidth(kn) * 2.0, 0.0, 1.0);
	float ridge = 0.5 + 0.5 * cos(kn * 6.2831853);
	vec2 bq = vec2(UV.x * 6.0 + UV2.x * 34.0, UV.x * 6.0 - UV2.x * 34.0);
	float bfine = clamp(1.6 - length(fwidth(bq)) * 1.6, 0.0, 1.0);
	vec2 bf = fract(bq) - 0.5;
	float th = 1.0 - 3.6 * (mod(floor(bq.x) + floor(bq.y), 2.0) < 0.5 ? bf.x * bf.x : bf.y * bf.y);
	float hgt = 0.0;
	if (pt > 4.5 && pt < 5.5) { hgt = th * 0.0006 * bfine; }
	else if (pt > 5.5 && pt < 6.5) { hgt = ridge * 0.0005 * kfine; }
		else if (pt > 7.5 && pt < 8.5) { hgt = 0.0006 * sin(UV.y * 40.0) * calm; }
	NORMAL = relief(VERTEX, normalize(NORMAL), hgt);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	vec3 c = rubber_col;
	vec3 e = vec3(0.0);
	float rough = 0.55;
	float metalness = 0.0;
	if (pt < 3.5) {
		// chrome, a little smoked: fine scratches along it, grime where a tube slides into the next
		vec3 full = metal(metal_dark_col * 0.7, metal_col * 1.06, vec3(0.93, 0.9, 0.98), rr);
		c = mix(metal_col * (0.72 + 0.3 * smoothstep(-0.6, 0.8, rr.y)), full, 0.35 + 0.65 * calm);
		float scr = n3(vec3(UV.x * 44.0, UV2.y * 9.0, 2.0)) * 0.6 + n3(vec3(UV.x * 95.0, UV2.y * 21.0, 5.0)) * 0.4;
		c *= mix(1.0, 0.84 + 0.3 * scr, calm);
		// (what a polished tube mirrors from the side: a bright band and a dark one, sliding round it as you pass)
		float az = 5.0 * (rr.x * 0.62 + rr.z * 0.78);
		c = mix(c, vec3(0.95, 0.92, 1.0), 0.42 * smoothstep(0.35, 0.95, sin(az + 0.8)) * (0.4 + 0.6 * calm));
		c = mix(c, metal_dark_col * 0.75, 0.45 * smoothstep(0.3, 0.95, sin(az + 3.4)) * calm);
		c = mix(c, metal_dark_col * 0.8, 0.5 * calm * (smoothstep(0.1, 0.0, UV.y) + smoothstep(0.93, 1.0, UV.y)) * smoothstep(0.25, 0.6, wear));
		e = lin(c) * 0.06;
		rough = 0.3 + 0.12 * smoothstep(0.6, 0.35, scr) + 0.2 * (1.0 - calm);
		metalness = 0.3 * calm;
	} else if (pt < 4.5) {
		c = rubber_col * 1.35;
		c = mix(c, panel_hi_col, 0.5 * smoothstep(0.0, 0.8, rr.y));
		c = mix(c, metal_col * 0.7, 0.4 * smoothstep(0.66, 0.8, wear) * calm);
		rough = 0.48;
	} else if (pt < 5.5) {
		// a lead: braided rubber with a little light running along it
		c = light_col * mix(0.62, 0.4 + 0.42 * th, bfine);
		c = mix(c, vec3(1.0, 0.85, 0.94), 0.3 * bfine * smoothstep(0.75, 0.95, th) * step(3.5, mod(floor(bq.x), 4.0) + 0.6));
		float run = fract(UV2.x - TIME * 0.2);
		float lit = smoothstep(0.0, 0.35, run) * (1.0 - smoothstep(0.35, 0.8, run));
		e = lin(light_col) * (0.05 + 0.3 * lit);
	} else if (pt < 6.5) {
		c = panel_hi_col * mix(0.72, 0.55 + 0.35 * ridge, kfine);
		c = mix(c, metal_col, 0.35 * smoothstep(0.62, 0.8, wear) * calm + 0.15 * smoothstep(0.2, 0.8, rr.y));
		rough = 0.45;
	} else if (pt < 7.5) {
		c = light_col * 0.5;
		e = lin(mix(light_col, vec3(1.0, 0.9, 0.9), 0.2)) * (0.75 + 0.3 * sin(TIME * 1.49924));
	} else if (pt < 8.5) {
		// the cone: black paper in shallow rings, lit by the ring round it
		c = rubber_col * (0.7 + 0.25 * sin(UV.y * 40.0) * calm);
		e = lin(light_col) * 0.16 * smoothstep(0.6, 0.0, UV.y);
		rough = 0.8;
	} else if (pt < 9.5) {
		// a knob's face: brushed in rings, one lit mark from its middle to its edge
		bool wrist = distance(abs(rp.x), wrist_at.x) + distance(rp.y, wrist_at.y) < 0.12;
		vec2 p = wrist ? (vec2(abs(rp.x), rp.y) - wrist_at) / 0.043 : (vec2(abs(rp.x), rp.y) - elbow_at) / 0.031;
		float turned = n3(vec3(length(p) * 60.0, 1.0, 2.0));
		c = metal(metal_dark_col * 0.8, metal_col, vec3(0.95, 0.92, 1.0), rr) * mix(0.9, 0.8 + 0.25 * turned, calm);
		vec2 m = vec2(p.x * 0.5 + p.y * 0.866, p.y * 0.5 - p.x * 0.866);
		float w = max(fwidth(m.y), 0.001);
		float mark = smoothstep(0.12 + w, 0.12 - w, abs(m.y)) * smoothstep(0.1, 0.16, m.x) * smoothstep(0.96, 0.9, m.x);
		c = mix(c, light2_col * 0.6, mark);
		e = lin(light2_col) * mark * 1.15;
		rough = 0.36;
		metalness = 0.25 * (1.0 - mark);
	} else {
		c = rubber_col * (0.95 + 0.4 * smoothstep(0.0, 0.7, rr.y));
		c = mix(c, c * 1.4 + 0.03, 0.4 * smoothstep(0.6, 0.78, wear) * calm);
		rough = 0.62;
	}
	ALBEDO = lin(clamp(c, 0.0, 1.0));
	EMISSION = e;
	ROUGHNESS = rough;
	METALLIC = metalness;
	SPECULAR = 0.5;
}
"""
