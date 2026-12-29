# The school buses (Ted, Dec 7: "since we have angel and demon schools, we should have matching school buses";
# keep the plain one too). vehicles.gd `_bus_meshes(theme)` builds the body, the same outline for all three, in a
# theme's colours, then calls dress() here for the school-bus details all three share and each school's own:
#   ""       the plain yellow bus: black rub rails, a STOP arm, warning lamps, the emergency door
#   "angel"  Halo Heights Academy's: pearl white and gold, a painted sky with clouds round its skirt, gold rails and
#            lettering, a floating halo over the windscreen, feathered wings rising off the back of the roof, a
#            winged halo on the bonnet, gold hubcaps
#   "demon"  Pandemonium Prep's (its name in the school sign's blackletter, bus_lettering.gd): black cherry, hot-rod
#            flames along its sides and bonnet that glow and flicker, barred grimy windows, ridged worn horns, a
#            snarling mouth for a grille, a blower through the bonnet, a saw-toothed plough bolted to the bumper,
#            angry brows over red eyes for headlamps, flaming stacks behind, spikes along the roof, two pairs of bat
#            wings and a devil's tail, spiked hubs, "GO" on its stop arm and a barred, padlocked "NO EXIT"
# (Dec 10, Ted: the door is on -x and the stop arm on +x on all three; mirrors face back with real mirror glass;
# 3D wipers. The angel's halo and hood ornament hold the chapel's twinkling relic.)
# Everything added here is looks-only (the marks, matte, trim, ember, gilt and halo buckets): what you bump into
# is still the body and tyres.
extends RefCounted

const V = preload("res://scripts/vehicles.gd")
const BL = preload("res://scripts/bus_lettering.gd")   # (the demon school sign's blackletter, generated)
const DD = preload("res://scripts/demon_den.gd")
const CD = preload("res://scripts/chapel_dress.gd")
const HK = preload("res://scripts/house_kit.gd")

const GOLD := Color(0.93, 0.72, 0.3)
const PEARL := Color(0.96, 0.95, 0.92)
const SKY := Color(0.56, 0.76, 0.95)
const IRON := Color(0.2, 0.18, 0.17)
const BONE := Color(0.9, 0.85, 0.72)
const BLACK := Color(0.07, 0.065, 0.07)

const THEMES := {
	"": {"body": Color(0.93, 0.68, 0.16), "glass": Color(0.34, 0.46, 0.56), "rim": Color(0.12, 0.12, 0.13), "rim_b": "matte",
		"hub": Color(0.55, 0.56, 0.58), "head_b": "heads", "bumper": Color(0.3, 0.31, 0.33), "grille": Color(0.82, 0.83, 0.85),
		"rails": [[0.66, 0.71], [1.24, 1.3]], "rail": Color(0.12, 0.12, 0.13), "rail_b": "marks",
		"text": "SCHOOL BUS", "text_z": -0.45, "text_y": 0.94, "text_h": 0.24, "ink": Color(0.12, 0.12, 0.13), "ink_b": "marks",
		"inks": [Color(1.0, 0.8, 0.25)],
		"board": "SCHOOL", "board_bg": Color(0.12, 0.12, 0.13), "board_ink": Color(1.0, 0.8, 0.25), "board_b": "marks",
		"stop": "STOP", "rear": "EMERGENCY DOOR"},
	"angel": {"body": PEARL, "glass": Color(0.46, 0.62, 0.78), "rim": GOLD, "rim_b": "gilt", "hub": GOLD, "head_b": "heads",
		"bumper": Color(0.86, 0.84, 0.8), "grille": GOLD, "lip": Color(0.9, 0.88, 0.84),
		"rails": [[0.86, 0.9], [1.24, 1.28]], "rail": GOLD, "rail_b": "gilt",
		"text": "HALO HEIGHTS ACADEMY", "text_z": -0.45, "text_y": 1.065, "text_h": 0.2, "ink": GOLD, "ink_b": "gilt",
		"inks": [PEARL, Color(0.14, 0.24, 0.48)],
		"board": "HALO HEIGHTS", "board_bg": Color(0.14, 0.24, 0.48), "board_ink": Color(1.0, 0.88, 0.5), "board_b": "gilt",
		"stop": "STOP", "rear": "EMERGENCY DOOR"},
	"demon": {"body": Color(0.14, 0.045, 0.05), "glass": Color(0.24, 0.17, 0.12), "rim": IRON, "rim_b": "matte",
		"hub": Color(0.45, 0.1, 0.07), "head_b": "tails", "bumper": IRON, "grille": IRON, "lip": Color(0.09, 0.03, 0.035),
		"rails": [[1.3, 1.35]], "rail": IRON, "rail_b": "matte",
		"text": "Pandemonium Prep", "text_z": -0.35, "text_y": 0.98, "text_h": 0.4, "ink": Color(0.87, 0.67, 0.24), "ink_b": "gilt",
		"inks": [Color(1.0, 0.88, 0.5), Color(0.12, 0.12, 0.13)],
		"board": "DETENTION", "board_bg": BLACK, "board_ink": Color(1.0, 0.35, 0.08), "board_b": "ember",
		"stop": "GO", "rear": "NO EXIT"},
}


# ---------------------------------------------------------------- materials

# Glowing paint: the vertex colour (written as seen) is lit from inside, flickering like flame where `flick` is 1.
const EMBER_SHADER := """
shader_type spatial;
uniform float energy = 1.6;
uniform float flick = 1.0;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
}
void fragment() {
	vec3 c = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	float f = 0.9 + 0.06 * sin(TIME * 2.3 + lp.z * 3.1 + lp.y * 5.7) + 0.04 * sin(TIME * 1.4 - lp.z * 1.9 + lp.x * 2.3);
	f = mix(0.92 + 0.08 * sin(TIME * 1.7 + lp.x * 3.0 + lp.z * 2.0), f, flick);
	ALBEDO = c * 0.55;
	ROUGHNESS = 0.35;
	EMISSION = c * energy * f;
}
"""


static func _shader_mat(key: String, energy: float, flick: float) -> ShaderMaterial:
	if not V.RM._cache.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(EMBER_SHADER)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("energy", energy)
		m.set_shader_parameter("flick", flick)
		V.RM._cache[key] = m
	return V.RM._cache[key]


static func ember_mat() -> ShaderMaterial:
	return _shader_mat("sb_ember", 1.5, 1.0)


static func halo_mat() -> ShaderMaterial:
	return _shader_mat("sb_halo", 1.35, 0.0)


# The demon bus's exhaust flames ("flame" bucket): cones standing on the stacks' mouths, `base` the mouths' height and
# `len` a flame's, stretched, swayed and swept back by the shader from TIME (no particles); a vertex red of 1 marks
# the hot core. Added light, so no fog.
# Seizure safety (Ted, Dec 13: "flickers wildly when approaching it"): this is a small, very bright added-light source,
# and the bloom pass picks a source like that up or drops it as it moves under a pixel, so every change in it is
# magnified into a flash of glow round the stacks, worst from afar. It stays gentle: front faces only, at most ~1.3
# where both cones overlap (the glow threshold is 0.95), dimmer far off, and everything that moves under 1 Hz with
# small swings. Before: two-sided cones summing to ~5x and a length and brightness pulsing at ~5 Hz (strobe range).
const FLAME_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, fog_disabled, shadows_disabled;
uniform float base = 3.7;
uniform float len = 0.5;
varying float t;
varying float core;
void vertex() {
	t = clamp((VERTEX.y - base) / len, 0.0, 1.0);
	core = COLOR.r;
	float ph = sign(VERTEX.x) * 2.1;
	float tt = TIME * (1.0 + 0.15 * core);
	float lift = 0.93 + 0.05 * sin(tt * 2.6 + ph) + 0.025 * sin(tt * 4.1 + ph * 1.7);
	VERTEX.y = base + (VERTEX.y - base) * lift;
	VERTEX.x += t * t * 0.04 * sin(tt * 3.3 + ph + t * 3.0);
	VERTEX.z += t * t * (0.04 * cos(tt * 2.9 + ph * 1.3 + t * 2.5) - 0.12);
}
void fragment() {
	float edge = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	vec3 hot = mix(vec3(1.0, 0.92, 0.55), vec3(1.0, 0.45, 0.08), smoothstep(0.0, 0.45, t));
	hot = mix(hot, vec3(0.85, 0.12, 0.03), smoothstep(0.45, 1.0, t));
	hot = mix(hot, vec3(1.0, 0.97, 0.8), 0.6 * core);
	float a = pow(max(1.0 - t, 0.0), 1.3) * pow(edge, 0.8) * (0.95 + 0.05 * sin(TIME * 3.4 + t * 6.0));
	a *= 1.0 - 0.45 * smoothstep(12.0, 40.0, length(VERTEX));
	ALBEDO = pow(max(hot, vec3(0.0)), vec3(2.2)) * a * (0.5 + 0.25 * core);
}
"""


static func flame_mat() -> ShaderMaterial:
	return load("res://scripts/flame_fx.gd").material("hell")   # (the shared flame: Dec 14)


# ---------------------------------------------------------------- shapes

# A flat shape (pts in the plane o + u x + v y) given thickness t: both faces and its rim.
static func _plate(st: SurfaceTool, o: Vector3, u: Vector3, v: Vector3, pts: PackedVector2Array, t: float, col: Color, rim := Color(-1, 0, 0)) -> void:
	var idx := Geometry2D.triangulate_polygon(pts)
	if idx.is_empty():
		return
	var n := u.cross(v).normalized()
	var at := func(p: Vector2, side: float) -> Vector3: return o + u * p.x + v * p.y + n * side * t * 0.5
	for k in range(0, idx.size() - 2, 3):
		var a := pts[idx[k]]
		var b := pts[idx[k + 1]]
		var c := pts[idx[k + 2]]
		V._t(st, at.call(a, 1.0), at.call(b, 1.0), at.call(c, 1.0), n, n, n, col)
		V._t(st, at.call(a, -1.0), at.call(b, -1.0), at.call(c, -1.0), -n, -n, -n, col)
	var rc := col if rim.r < 0.0 else rim
	var m := pts.size()
	var area := 0.0
	for i in m:
		area += pts[i].cross(pts[(i + 1) % m])
	var sg := 1.0 if area > 0.0 else -1.0
	for i in m:
		var a := pts[i]
		var b := pts[(i + 1) % m]
		var d := (b - a).normalized()
		var e2 := Vector2(d.y, -d.x) * sg
		var e3 := (u * e2.x + v * e2.y).normalized()
		V._fq(st, at.call(a, 1.0), at.call(b, 1.0), at.call(b, -1.0), at.call(a, -1.0), e3, rc)


# A shape standing proud of a drawing frame (vehicles.gd's frames): its face `off + t` out, its rim down to `off`.
static func _relief(st: SurfaceTool, fr: Array, pts: PackedVector2Array, off: float, t: float, col: Color) -> void:
	var n: Vector3 = fr[3]
	var o: Vector3 = (fr[0] as Vector3) + n * (off + t * 0.5)
	var u: Vector3 = fr[1]
	var v: Vector3 = fr[2]
	_plate(st, o, u, v, pts, t, col)


# A feather (or a leaf): from p along d, l long and w across at its widest, a quill at the root and a round tip.
static func _leaf(p: Vector2, d: Vector2, l: float, w: float, n := 7) -> PackedVector2Array:
	var side := Vector2(-d.y, d.x)
	var out := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		var half := w * 0.5 * pow(sin(PI * lerpf(0.06, 1.0, t)), 0.6) * (1.0 - 0.2 * t)
		out.append(p + d * l * t + side * maxf(half, 0.004))
	for i in range(n - 1, 0, -1):
		var t := float(i) / n
		var half := w * 0.5 * pow(sin(PI * lerpf(0.06, 1.0, t)), 0.6) * (1.0 - 0.2 * t)
		out.append(p + d * l * t - side * maxf(half, 0.004))
	return out


static func _bez(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)


# A tapering, ribbed horn along pts (a list of points), radius r0 at the root down to a point.
static func _horn(st: SurfaceTool, pts: Array, r0: float, col: Color, ribs := true) -> void:
	var rads := []
	var n := pts.size()
	for i in n:
		var t := float(i) / (n - 1)
		var r := r0 * pow(1.0 - t, 0.85) + 0.003
		if ribs and i % 2 == 1 and t < 0.85:
			r *= 1.07
		rads.append(r)
	V._tb(st, pts, rads, col, 10)


# A cone from c pointing along d (a spike, a tooth, a fang).
static func _spike(st: SurfaceTool, c: Vector3, d: Vector3, r: float, l: float, col: Color, sides := 8) -> void:
	V._spin(st, c, d, [Vector2(r, 0.0), Vector2(r * 0.55, l * 0.55), Vector2(0.0, l)], sides, col, true)


# The demon school's name in its sign's own blackletter (bus_lettering.gd), `h` the line's height, centred on `at`.
static func _blackletter(st: SurfaceTool, fr: Array, at: Vector2, h: float, off: float, col: Color) -> void:
	var g: PackedVector2Array = BL.tris()
	var n: Vector3 = fr[3]
	for i in range(0, g.size() - 2, 3):
		V._t(st, V._at(fr, at + g[i] * h, off), V._at(fr, at + g[i + 1] * h, off), V._at(fr, at + g[i + 2] * h, off), n, n, n, col)


# A tube swept along pts, a radius per point, the colour of each quad from colf(ring, side), squashed across by
# `flat` (1 round), its ends closed where they are wider than a few millimetres.
static func _sweep(st: SurfaceTool, pts: Array, rads: Array, colf: Callable, sides := 10, flat := 1.0) -> void:
	var n := pts.size()
	var rings := []
	var nrm := []
	var side := Vector3.UP
	for i in n:
		var t: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.RIGHT)
		side = side.normalized()
		var up := t.cross(side)
		var r: float = rads[i]
		var ring := []
		var nr := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((pts[i] as Vector3) + side * cos(a) * r * flat + up * sin(a) * r)
			nr.append((side * cos(a) / flat + up * sin(a)).normalized())
		rings.append(ring)
		nrm.append(nr)
	for i in n - 1:
		for j in sides:
			var j1 := (j + 1) % sides
			V._q(st, rings[i][j], rings[i + 1][j], rings[i + 1][j1], rings[i][j1], nrm[i][j], nrm[i + 1][j], nrm[i + 1][j1], nrm[i][j1], colf.call(i, j))
	for e: int in [0, n - 1]:
		if float(rads[e]) < 0.004:
			continue
		var tn: Vector3 = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized() * -1.0 if e == 0 else ((pts[n - 1] as Vector3) - (pts[n - 2] as Vector3)).normalized()
		for j in range(1, sides - 1):
			V._t(st, rings[e][0], rings[e][j], rings[e][j + 1], tn, tn, tn, colf.call(mini(e, n - 2), 0))


# A fang (or a claw, a tusk): from `root` along `dir`, `l` long, its tip hooking toward `hook`, root radius r, a
# yellowed root shading to a pale tip.
static func _fang(st: SurfaceTool, root: Vector3, dir: Vector3, hook: Vector3, r: float, l: float, col: Color, sides := 8, rings := 6) -> void:
	var pts := []
	var rads := []
	for i in rings + 1:
		var t := float(i) / rings
		pts.append(root + dir.normalized() * l * t + hook * l * 0.25 * t * t)
		rads.append(r * pow(1.0 - t, 0.8) + 0.0015)
	_sweep(st, pts, rads, func(i: int, _j: int) -> Color: return col.darkened(0.22).lerp(col.lightened(0.12), float(i) / rings), sides)


# ---------------------------------------------------------------- wings on the roof

# Where a wing stands: rising off the roof near the back, leaning out a little, spreading backward.
# [root, u (backward along the wing), v (up, leaning out)].
static func _wing_frame(c: Dictionary, s: float, lean := 0.32, back := 1.75) -> Array:
	var o := Vector3(s * (float(c["up_hw"]) - 0.34), float(c["H"]) - 0.03, float(c["zr"]) + back)
	return [o, Vector3(0, 0, -1), Vector3(s * sin(lean), cos(lean), 0)]


# A feathered wing in the plane (o, u, v): x along u, y along v, `k` its scale. Its leading edge arches up from the
# root and back to the tip; flight feathers hang from it, coverts over their roots on both faces, a gold rim round
# every feather.
static func _feather_wing(b: Dictionary, o: Vector3, u: Vector3, v: Vector3, k: float, white: Color, cover: Color, count := 14, rows := 3, shafts := true) -> void:
	var n := u.cross(v).normalized()
	var p0 := Vector2(0.0, 0.1) * k
	var p1 := Vector2(-0.3, 1.05) * k
	var p2 := Vector2(1.3, 1.12) * k
	var step := 0.0042 * k * 14.0 / count
	# the bone along the leading edge
	var edge := []
	for i in 13:
		var q := _bez(p0, p1, p2, float(i) / 12.0)
		edge.append(o + u * q.x + v * q.y)
	V._tb(b["marks"], edge, 0.035 * k, white, 8)
	for row in rows:
		var lk: float = [1.0, 0.46, 0.22][row]
		var wk: float = [1.0, 1.1, 1.0][row]
		var base: Color = [white, cover, cover.lerp(GOLD, 0.35)][row]
		for i in count:
			var t := lerpf(0.06, 1.0, float(i) / (count - 1))
			if row == 2 and t > 0.8:
				continue
			var anchor := _bez(p0, p1, p2, t) - Vector2(0.0, 0.025 * k)
			var l := lerpf(0.42, 0.98, pow(t, 0.8)) * (1.0 - 0.3 * smoothstep(0.86, 1.0, t)) * k * lk
			var a := lerpf(-1.3, -0.1, pow(t, 0.9))
			if row == 0:
				a = maxf(a, asin(clampf((0.03 * k - anchor.y) / l, -1.0, 1.0)))   # (nothing below the roof)
			else:
				a = lerpf(a, -0.35, 0.3)
			var d := Vector2(cos(a), sin(a))
			var w := (0.15 + 0.09 * sqrt(l / k)) * k * wk
			var col := base.darkened(0.1 * (1.0 - t) + 0.04 * float(i % 2))
			var lay := (float(i) - count * 0.5) * step + float(row) * 0.016 * k
			for face: float in ([1.0] if row == 0 else [1.0, -1.0]):
				var oo := o + n * (lay * face)
				_plate(b["gilt"], oo, u, v, _leaf(anchor, d, l + 0.03 * k, w + 0.03 * k, 5), 0.0035 * k, GOLD)
				_plate(b["marks"], oo, u, v, _leaf(anchor, d, l, w, 5), 0.009 * k, col)
				if not shafts or row > 0:
					continue
				# the shaft
				var sh := PackedVector2Array([anchor + Vector2(-d.y, d.x) * 0.005 * k, anchor + d * l * 0.92 + Vector2(-d.y, d.x) * 0.002 * k,
						anchor + d * l * 0.92 - Vector2(-d.y, d.x) * 0.002 * k, anchor - Vector2(-d.y, d.x) * 0.005 * k])
				_plate(b["gilt"], oo, u, v, sh, 0.011 * k, GOLD.lightened(0.15))


# A bat's wing in the plane (o, u, v): an arm up to the wrist, four long fingers, the skin between them scalloped
# in toward the wrist, a claw at the wrist and on each finger's end.
static func _bat_wing(b: Dictionary, o: Vector3, u: Vector3, v: Vector3, k: float, skin: Color, bone: Color) -> void:
	var R := Vector2(0.0, 0.0)   # (the arm rises straight out of its shoulder on the roof: Dec 10, the wings floated)
	var W := Vector2(-0.18, 1.0) * k
	var tips := [Vector2(1.38, 1.28) * k, Vector2(1.48, 0.78) * k, Vector2(1.2, 0.36) * k, Vector2(0.7, 0.1) * k]
	var poly := PackedVector2Array([R, W])
	var corners := [tips[0], tips[1], tips[2], tips[3], R]
	for i in 4:
		var a: Vector2 = corners[i]
		var bb: Vector2 = corners[i + 1]
		poly.append(a)
		var mid := (a + bb) * 0.5
		var pull := mid.lerp(W, 0.2)
		for j in range(1, 6):
			poly.append(_bez(a, pull, bb, float(j) / 6.0))
	var P := func(q: Vector2) -> Vector3: return o + u * q.x + v * q.y
	_plate(b["marks"], o, u, v, poly, 0.008 * k, skin, skin.darkened(0.4))
	# veins: faint glowing lines from the wrist out between the fingers
	var n := u.cross(v).normalized()
	for i in 3:
		var tip: Vector2 = (tips[i] + tips[i + 1]) * 0.5
		var mid := W.lerp(tip, 0.55) + Vector2(0.04, -0.03) * k
		for face: float in [1.0, -1.0]:
			var oo := o + n * face * 0.0055 * k
			for seg in 2:
				var a2: Vector2 = W.lerp(mid, 0.15) if seg == 0 else mid
				var b2: Vector2 = mid if seg == 0 else W.lerp(tip, 0.9)
				var d := (b2 - a2).normalized()
				var sd := Vector2(-d.y, d.x) * 0.006 * k
				_plate(b["ember"], oo, u, v, PackedVector2Array([a2 + sd, b2 + sd * 0.5, b2 - sd * 0.5, a2 - sd]), 0.001, Color(0.85, 0.16, 0.06))
	# the bones
	V._tb(b["matte"], [P.call(R), P.call(R.lerp(W, 0.5) + Vector2(-0.05, 0) * k), P.call(W)], [0.05 * k, 0.04 * k, 0.045 * k], bone, 8)
	for t: Vector2 in tips:
		var mid := W.lerp(t, 0.5) + (t - W).orthogonal().normalized() * 0.04 * k
		V._tb(b["matte"], [P.call(W), P.call(mid), P.call(t)], [0.03 * k, 0.02 * k, 0.01 * k], bone, 6)
		_spike(b["marks"], P.call(t), (P.call(t) - P.call(mid)).normalized(), 0.014 * k, 0.08 * k, BONE, 6)
	# the wrist's claw, hooked forward
	_fang(b["matte"], P.call(W), (v * 0.6 - u * 0.8).normalized(), -v, 0.035 * k, 0.2 * k, BONE, 6, 4)
	# the shoulder: a knuckle of bone in an iron saddle bolted to the roof
	V._spin(b["matte"], o - Vector3(0, 0.04, 0), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.07, 0.01) * k, Vector2(0.075, 0.06) * k, Vector2(0.05, 0.1) * k, Vector2(0.0, 0.115) * k], 10, bone, true)
	V._sb(b["matte"], o + Vector3(0, 0.02, 0), Vector3(0.26, 0.07, 0.34) * k * 0.8, 0.02, IRON, Basis(), 1)   # (2 cm up: the small wing's was 2 mm over the roof)


# ---------------------------------------------------------------- the shared school-bus details

# The name's inks: the bus's own, then ("inks") those for the paints that one can't be read on (V.ink_on).
static func inks(theme: String) -> Array:
	return [THEMES[theme]["ink"]] + (THEMES[theme]["inks"] as Array)


static func dress(b: Dictionary, c: Dictionary, theme: String) -> void:
	var th: Dictionary = THEMES[theme]
	var low: Dictionary = c["low"]
	var up: Dictionary = c["up"]
	var zr: float = c["zr"]
	var zf: float = c["zf"]
	var uf: float = c["uf"]
	# the name's ink, and the rails' where they are the same color
	var ink := V.ink_on(V._paint(th["body"]), inks(theme))
	var ink_b: String = th["ink_b"] if V.RM.style <= 0 else "marks"   # (repainted, flat paint: gilt draws darker than its color)
	var rail: Color = ink if th["rail"] == th["ink"] else th["rail"]
	var rail_b: String = ink_b if th["rail"] == th["ink"] else th["rail_b"]
	for s: float in [-1.0, 1.0]:
		var lf := V._side(low, s)
		var fr := V._side(up, s)
		# rub rails (a highlight along each one's top), stopping at the door
		for r: Array in th["rails"]:
			var y0: float = r[0]
			var y1: float = r[1]
			var spans := [[zr - 1.0, zf + 1.0]] if s > 0.0 else [[zr - 1.0, uf - 1.6], [uf - 0.36, zf + 1.0]]   # (the door is on -x)
			for sp: Array in spans:
				V._clipped(b[rail_b], lf, low, [V._box2(sp[0], y0, sp[1], y1)], 0.0018, rail)
				V._clipped(b[rail_b], lf, low, [V._box2(sp[0], y1 - 0.012, sp[1], y1)], 0.0024, rail.lightened(0.35))
		# the window-sill rail along the upper body
		var sills := [[zr - 1.0, zf]] if s > 0.0 else [[zr - 1.0, uf - 1.6], [uf - 0.36, zf]]
		for sp: Array in sills:
			V._clipped(b[rail_b], fr, up, [V._box2(sp[0], 1.6, sp[1], 1.64)], 0.0018, rail)
		# the lettering
		var flip := s > 0.0
		var ink_at := Vector2(float(th["text_z"]) * (-1.0 if flip else 1.0), th["text_y"])
		if theme == "demon":   # (the school sign's gold blackletter, Ted Dec 10, glowing coals behind it)
			_blackletter(b["ember"], V._side(low, s, flip), ink_at + Vector2(0.022, -0.022), th["text_h"], 0.004, Color(0.95, 0.3, 0.06))
			_blackletter(b[ink_b], V._side(low, s, flip), ink_at, th["text_h"], 0.0058, ink)
		else:
			V._text(b[ink_b], V._side(low, s, flip), ink_at, th["text"], th["text_h"], 0.0026, ink)
	_stop_arm(b, c, th, theme)
	_warning_lamps(b, c, theme)
	# the destination board over the windscreen
	var ws: Array = c["ws"]
	V._poly(b["marks"], ws, V._rrect(Vector2(0, 1.12), Vector2(1.3, 0.17), 0.03), 0.0015, th["board_bg"])
	V._text(b[th["board_b"]], ws, Vector2(0, 1.12), th["board"], 0.095 if th["board"].length() > 8 else 0.1, 0.003, th["board_ink"])
	# the emergency door's sign over the rear window
	var rw: Array = [c["rw"][0], -(c["rw"][1] as Vector3), c["rw"][2], c["rw"][3]]   # (x turned round: read from behind)
	V._poly(b["marks"], rw, V._rrect(Vector2(0, 1.17), Vector2(1.1 if th["rear"].length() > 8 else 0.7, 0.12 if th["rear"].length() > 8 else 0.15), 0.02), 0.0015,
			th["board_bg"] if theme != "" else Color(0.12, 0.12, 0.13))
	V._text(b[th["board_b"]] if theme != "" else b["marks"], rw, Vector2(0, 1.17), th["rear"], 0.07 if th["rear"].length() > 8 else 0.1, 0.003,
			th["board_ink"] if theme != "" else Color(1.0, 0.8, 0.25))
	if theme == "angel":
		_angel(b, c)
	elif theme == "demon":
		_demon(b, c)


# The stop arm, folded flat against the side away from the door (+x since Dec 10), below the driver's window: an
# octagon on a hinge.
static func _stop_arm(b: Dictionary, c: Dictionary, th: Dictionary, theme: String) -> void:
	var lf := V._side(c["low"], 1.0)
	var at := Vector2(float(c["uf"]) - 0.62, 1.0)
	var oct := func(r: float) -> PackedVector2Array:
		var o := PackedVector2Array()
		for i in 8:
			o.append(at + Vector2.from_angle(TAU * (i + 0.5) / 8.0) * r)
		return o
	var face := Color(0.8, 0.1, 0.08) if theme != "demon" else BLACK
	var edge := Color.WHITE if theme == "" else (GOLD if theme == "angel" else Color(0.85, 0.12, 0.06))
	var edge_b := "marks" if theme == "" else ("gilt" if theme == "angel" else "ember")
	_relief(b[edge_b], lf, oct.call(0.21), 0.03, 0.012, edge)
	_relief(b["marks"], lf, oct.call(0.188), 0.034, 0.012, face)   # (its back inside the rim's: the two backs shared a plane)
	var words: Dictionary = {"": ["marks", Color.WHITE], "angel": ["marks", Color.WHITE], "demon": ["ember", Color(1.0, 0.4, 0.08)]}
	V._text(b[words[theme][0]], V._side(c["low"], 1.0, true), Vector2(-at.x, at.y), th["stop"], 0.082 if th["stop"].length() > 2 else 0.13, 0.0475, words[theme][1])
	# the hinge and its housing, toward the front
	var hinge := V._at(lf, at + Vector2(0.27, 0.0), 0.02)
	V._sb(b["matte"], hinge, Vector3(0.05, 0.3, 0.07), 0.015, Color(0.15, 0.15, 0.16), Basis(), 1)
	for dy: float in [-0.08, 0.08]:
		V._sb(b["matte"], V._at(lf, at + Vector2(0.21, dy), 0.034), Vector3(0.03, 0.04, 0.12), 0.008, Color(0.2, 0.2, 0.21), Basis(), 1)


# Two warning lamps either side of the destination board and two over the emergency door: red outside, amber in.
static func _warning_lamps(b: Dictionary, c: Dictionary, theme: String) -> void:
	for fr: Array in [c["ws"], c["rw"]]:
		var y := 1.12 if fr == c["ws"] else 1.17
		for s: float in [-1.0, 1.0]:
			for j in 2:
				var x := s * (0.8 + 0.2 * j) if fr == c["ws"] else s * (0.72 + 0.2 * j)
				var p := V._at(fr, Vector2(x, y), 0.0)
				var n: Vector3 = fr[3]
				var lens := Color(1.0, 0.55, 0.1) if j == 0 else Color(0.9, 0.1, 0.07)
				var ring := "gilt" if theme == "angel" else ("matte" if theme == "demon" else "trim")
				var ring_col := GOLD if theme == "angel" else (IRON if theme == "demon" else V.CHROME)
				V._spin(b[ring], p, n, [Vector2(0.085, -0.02), Vector2(0.085, 0.02), Vector2(0.07, 0.03)], 14, ring_col)
				V._spin(b["ember" if theme == "demon" else "marks"], p, n, [Vector2(0.07, 0.03), Vector2(0.05, 0.05), Vector2(0.0, 0.056)], 14,
						lens.lightened(0.1), true)


# ---------------------------------------------------------------- Halo Heights Academy

static func _angel(b: Dictionary, c: Dictionary) -> void:
	var low: Dictionary = c["low"]
	var zr: float = c["zr"]
	var zf: float = c["zf"]
	var H: float = c["H"]
	var uf: float = c["uf"]
	var rng := RandomNumberGenerator.new()
	# a painted sky round the skirt, clouds billowing up out of it
	for s: float in [-1.0, 1.0]:
		var lf := V._side(low, s)
		V._clipped(b["marks"], lf, low, [V._box2(zr - 1.0, 0.4, zf + 1.0, 0.8)], 0.001, SKY)   # (under the door window's gold rim, which is at 0.0012)
		V._clipped(b["marks"], lf, low, [V._box2(zr - 1.0, 0.4, zf + 1.0, 0.62)], 0.0014, SKY.darkened(0.08))
		rng.seed = 4410 + int(s)
		var z := zr - 0.2
		while z < zf + 0.2:
			var r := rng.randf_range(0.1, 0.19)
			var cy := rng.randf_range(0.7, 0.8)
			var shade: Array = V._ring(Vector2(z + 0.025, cy - 0.03), r, r * 0.8, 14)
			V._clipped(b["marks"], lf, low, [PackedVector2Array(shade)], 0.0016, Color(0.8, 0.86, 0.95))
			V._clipped(b["marks"], lf, low, [PackedVector2Array(V._ring(Vector2(z, cy), r, r * 0.8, 14))], 0.0019, Color(0.99, 0.99, 1.0))
			z += r * rng.randf_range(1.1, 1.5)
		# little gold stars in the sky
		for i in 14:
			var p := Vector2(rng.randf_range(zr + 0.2, zf - 0.2), rng.randf_range(0.45, 0.58))
			var star := PackedVector2Array()
			for j in 8:
				star.append(p + Vector2.from_angle(TAU * j / 8.0 + PI * 0.5) * (0.035 if j % 2 == 0 else 0.013))
			V._clipped(b["gilt"], lf, low, [star], 0.0021, GOLD.lightened(0.2))
	# the halo over the windscreen, floating
	var hc := Vector3(0, H + 0.48, uf - 1.05)
	var prof := []
	for i in 13:
		var a := TAU * i / 12.0
		prof.append(Vector2(0.66 + cos(a) * 0.06, sin(a) * 0.06))
	prof.reverse()
	V._spin(b["halo"], hc, Vector3(0, 1, 0.12).normalized(), prof, 48, Color(0.98, 0.64, 0.2), true)
	var kd := {}   # (the sparkly relics: the corner shop's / chapel's, drawn with the Den's kit, their own materials)
	_relic_head(kd, hc, 1.5, 24, true)
	# twinkling sparks round it
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var p := hc + Vector3(cos(a) * 0.66, 0.1 + 0.03 * sin(a * 3.0), sin(a) * 0.66)
		for ax: Vector3 in [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]:
			V._tb(b["halo"], [p - ax * 0.045, p + ax * 0.045], [0.004, 0.004], Color(1.0, 0.95, 0.7), 4, false)
	# wings rising off the back of the roof
	for s: float in [-1.0, 1.0]:
		var wf := _wing_frame(c, s, 0.62)
		_feather_wing(b, wf[0], wf[1] * 1.15, wf[2] * 0.82, 1.3, PEARL, Color(0.99, 0.95, 0.86))
	# the bonnet's mascot: a gold halo on a stem between two small wings
	var hbon: Array = c["hbon"]
	var foot := V._at(hbon, Vector2(0, 0.86), 0.0)
	V._spin(b["gilt"], foot, Vector3.UP, [Vector2(0.05, 0.0), Vector2(0.045, 0.03), Vector2(0.018, 0.05), Vector2(0.015, 0.13), Vector2(0.0, 0.14)], 12, GOLD, true)
	var ring := []
	for i in 11:
		var a := TAU * i / 10.0
		ring.append(Vector2(0.075 + cos(a) * 0.014, sin(a) * 0.014))
	ring.reverse()
	V._spin(b["gilt"], foot + Vector3(0, 0.23, 0), Vector3(0, 0, 1), ring, 24, GOLD.lightened(0.1), true)
	_relic_head(kd, foot + Vector3(0, 0.23, 0), 0.19, 12, false)
	b["relics"] = _relics(kd)
	for s: float in [-1.0, 1.0]:
		_feather_wing(b, foot + Vector3(s * 0.03, 0.1, 0), Vector3(s, 0.15, 0).normalized(), Vector3(0, 1, -0.25).normalized(), 0.17, GOLD.lightened(0.25), GOLD, 6, 2, false)


# The head of the chapel's relic (house_shop.gd `_relic`, without its foot), `s` times its size, facing +z at c: a
# halo round a sunburst of long and short rays, blue gems on the halo (`gems`) and the chapel's twinkling star.
static func _relic_head(kd: Dictionary, c: Vector3, s: float, seg: int, gems: bool) -> void:
	var g := DD._st(kd, "gilt")
	DD._ring(g, c, Vector3.RIGHT, Vector3.UP, 0.15 * s, 0.014 * s, GOLD, seg, 5)
	if gems:
		DD._ring(g, c, Vector3.RIGHT, Vector3.UP, 0.118 * s, 0.007 * s, GOLD.darkened(0.15), 20, 4)
	for j in seg:
		var a := TAU * j / seg
		var dir := Vector3(cos(a), sin(a), 0)
		var ln := (0.13 if j % 2 == 0 else 0.075) * s
		DD._point(g, c + dir * 0.16 * s, dir.cross(Vector3.BACK) * (0.017 if j % 2 == 0 else 0.012) * s, Vector3(0, 0, 0.007 * s), c + dir * (0.16 * s + ln), GOLD, 4, GOLD.lightened(0.2))
	if gems:
		for j in 4:
			var a := TAU * (j + 0.5) / 4.0
			DD._blob(DD._st(kd, "gloss"), c + Vector3(cos(a), sin(a), 0) * 0.15 * s, Vector3(0.016, 0.016, 0.02) * s, Color(0.15, 0.35, 0.95), {"lat": 3, "lon": 6})
	CD._starburst(DD._st(kd, "ch_star"), c, 0.1 * s, Color(1.0, 0.92, 0.7), Basis(Vector3.BACK, PI * 0.25), true)


static func _relics(kd: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var names: Array = kd.keys()
	names.sort()
	for m: String in names:
		var st: SurfaceTool = kd[m]
		st.index()
		st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, CD.material(m.substr(3), false) if m.begins_with("ch_") else HK.dmat(m))
	return mesh


# ---------------------------------------------------------------- Pandemonium Prep

# Hot-rod flames: tongues licking back from `front`, their tips at `tips` (z, y): an outer red, orange, then a
# yellow heart, each a little proud of the last.
static func _flames(st: SurfaceTool, fr: Array, clip: PackedVector2Array, root: Array, tips: Array, w: float, off: float) -> void:
	var shapes := []
	for i in tips.size():
		var t: Vector2 = tips[i]
		var r: Vector2 = root[i]
		var pts := PackedVector2Array()
		var n := 14
		for j in n + 1:
			var f := float(j) / n
			var c := r.lerp(t, f)
			var wv := sin(f * PI * 1.6 + i) * 0.07 * (1.0 - f)
			pts.append(c + Vector2(0, w * (1.0 - f) * (1.0 - f * 0.3) + wv))
		for j in range(n - 1, -1, -1):
			var f := float(j) / n
			var c := r.lerp(t, f)
			var wv := sin(f * PI * 1.6 + i) * 0.07 * (1.0 - f)
			pts.append(c - Vector2(0, w * 0.55 * (1.0 - f) * (1.0 - f * 0.3) - wv) + Vector2(0, -0.0))
		shapes.append(pts)
	var merged: Array = [shapes[0]]
	for i in range(1, shapes.size()):
		var next := []
		var cur: PackedVector2Array = shapes[i]
		for m: PackedVector2Array in merged:
			var u := Geometry2D.merge_polygons(m, cur)
			cur = u[0]
			for extra in range(1, u.size()):
				if not Geometry2D.is_polygon_clockwise(u[extra]):
					next.append(u[extra])
		next.append(cur)
		merged = next
	var layers := [[0.0, Color(0.86, 0.12, 0.05)], [-0.045, Color(1.0, 0.42, 0.06)], [-0.095, Color(1.0, 0.8, 0.28)]]
	for li in layers.size():
		var grow: float = layers[li][0]
		for m: PackedVector2Array in merged:
			var polys: Array = [m] if grow == 0.0 else Geometry2D.offset_polygon(m, grow)
			for pl: PackedVector2Array in polys:
				if Geometry2D.is_polygon_clockwise(pl) and grow != 0.0:
					continue
				for part in Geometry2D.intersect_polygons(pl, clip):
					V._poly(st, fr, part, off + 0.0004 * li, layers[li][1])


static func _demon(b: Dictionary, c: Dictionary) -> void:
	var low: Dictionary = c["low"]
	var up: Dictionary = c["up"]
	var zr: float = c["zr"]
	var zf: float = c["zf"]
	var uf: float = c["uf"]
	var H: float = c["H"]
	var hw: float = c["hw"]
	var up_hw: float = c["up_hw"]
	var sill: float = c["sill"]
	# flames along the front half of each side, licking back from the nose
	for s: float in [-1.0, 1.0]:
		var lf := V._side(low, s)
		var roots := []
		var tips := []
		var ys := [0.62, 0.8, 0.98, 1.16, 1.32, 0.7, 1.08]
		var reach := [0.7, 1.55, 0.35, 1.25, 0.95, 2.4, 2.2]
		for i in ys.size():
			roots.append(Vector2(zf + 0.3, float(ys[i]) - 0.02))
			tips.append(Vector2(float(reach[i]) - (0.0 if i < 5 else 0.6), float(ys[i]) + 0.12))
		_flames(b["ember"], lf, low["q"], roots, tips, 0.13, 0.0016)
	# and back over the bonnet from its nose
	var hbon: Array = c["hbon"]
	var hq := V._box2(-1.15, 0.06, 1.15, 1.15)
	var hroots := []
	var htips := []
	for i in 7:
		var x := -0.9 + 0.3 * i
		hroots.append(Vector2(x, 1.2))
		htips.append(Vector2(x + 0.08 * sin(i * 2.3), [0.42, 0.25, 0.5, 0.15, 0.48, 0.28, 0.4][i]))
	# (the bonnet's flames run along its y: drawn in a frame with x and y swapped so _flames' "back" is up the bonnet)
	var hf := [hbon[0], hbon[2], hbon[1], hbon[3]]
	var hroots2 := []
	var htips2 := []
	for i in 7:
		hroots2.append(Vector2(hroots[i].y, hroots[i].x))
		htips2.append(Vector2(htips[i].y, htips[i].x))
	_flames(b["ember"], hf, PackedVector2Array([Vector2(0.06, -1.15), Vector2(1.15, -1.15), Vector2(1.15, 1.15), Vector2(0.06, 1.15)]), hroots2, htips2, 0.1, 0.0032)
	# bars over every side window
	for wdw: Array in c["windows"]:
		var s: float = wdw[0]
		var fr := V._side(up, s)
		var z0: float = wdw[1]
		var z1: float = wdw[2]
		var nb := int(round((z1 - z0) / 0.17))
		for i in nb + 1:
			var z := lerpf(z0 + 0.06, z1 - 0.06, float(i) / nb)
			V._tb(b["matte"], [V._at(fr, Vector2(z, c["yb"] - 0.04), 0.03), V._at(fr, Vector2(z, c["yt"] + 0.04), 0.03)], 0.012, IRON, 4)
		for y: float in [float(c["yb"]) + 0.05, (float(c["yb"]) + float(c["yt"])) * 0.5, float(c["yt"]) - 0.05]:
			V._tb(b["matte"], [V._at(fr, Vector2(z0 + 0.02, y), 0.038), V._at(fr, Vector2(z1 - 0.02, y), 0.038)], 0.01, IRON, 4)
		for z: float in [z0 + 0.02, z1 - 0.02]:
			for y: float in [float(c["yb"]) - 0.04, float(c["yt"]) + 0.04]:
				V._bx(b["matte"], V._at(fr, Vector2(z, y), 0.018), Vector3(0.05, 0.05, 0.05), IRON.lightened(0.1))
	# horns at the roof's front corners: out, then up, the tips turning forward and in, a bull's. Matt, ridged and worn
	# (Ted, Dec 10: "too shiny and boring"): a growth ridge every third ring with a dark groove before it, streaks
	# down their length, chips, the tip worn to bare bone; an iron band where each comes out of the roof.
	for s: float in [-1.0, 1.0]:
		var pts := []
		var rads := []
		var p0 := Vector3(s * (up_hw - 0.32), H - 0.08, uf - 0.8)
		var p1 := Vector3(s * (up_hw + 0.25), H + 0.2, uf - 0.75)
		var p2 := Vector3(s * (up_hw + 0.35), H + 1.15, uf - 0.55)
		var p3 := Vector3(s * (up_hw - 0.05), H + 1.45, uf - 0.15)
		var n := 27
		for i in n:
			var t := float(i) / (n - 1)
			pts.append(p0.lerp(p1, t).lerp(p1.lerp(p2, t), t).lerp(p1.lerp(p2, t).lerp(p2.lerp(p3, t), t), t))
			var r := 0.21 * pow(1.0 - t, 0.85) + 0.004
			if i % 3 == 1 and t < 0.82:
				r *= 1.07
			rads.append(r)
		var horn_col := func(i: int, j: int) -> Color:
			var t := float(i) / (n - 1)
			var cc := Color(0.16, 0.07, 0.06).lerp(Color(0.3, 0.17, 0.11), smoothstep(0.15, 0.7, t)).lerp(BONE.darkened(0.08), smoothstep(0.74, 0.96, t))
			if i % 3 == 0 and t < 0.82:
				cc = cc.darkened(0.45)
			if (j * 7 + i / 6) % 5 == 0:
				cc = cc.darkened(0.18)
			if ((i * 73 + j * 151 + int(s) * 37) % 23) == 0:
				cc = cc.lightened(0.3)
			return cc
		_sweep(b["matte"], pts, rads, horn_col, 10)
		var t2: Vector3 = ((pts[5] as Vector3) - (pts[3] as Vector3)).normalized()
		var rr: float = rads[4]
		V._spin(b["matte"], pts[4], t2, [Vector2(rr + 0.004, -0.05), Vector2(rr + 0.022, -0.035), Vector2(rr + 0.022, 0.035), Vector2(rr + 0.004, 0.05)], 12, IRON.lightened(0.1))
	# spikes along the roof's edges
	for s: float in [-1.0, 1.0]:
		var z := zr + 0.5
		while z < uf - 1.6:
			_spike(b["matte"], Vector3(s * (up_hw - 0.12), H - 0.04, z), Vector3(s * 0.35, 1, 0).normalized(), 0.035, 0.17, IRON.lightened(0.15), 6)
			z += 0.62
	# angry brows over the eyes, red rings round them
	for s: float in [-1.0, 1.0]:
		V._sb(b["matte"], Vector3(s * 0.88, 1.1, zf + 0.02), Vector3(0.4, 0.07, 0.09), 0.02, IRON, Basis(Vector3(0, 0, 1), s * 0.38))
		V._spin(b["ember"], Vector3(s * 0.9, 0.9, zf - 0.012), Vector3(0, 0, 1), [Vector2(0.195, 0.0), Vector2(0.19, 0.012), Vector2(0.162, 0.02)], 20, Color(0.9, 0.15, 0.05))
	_maw(b, c)
	_blower(b, c)
	_plough(b, c)
	# stacks behind, standing on the rear bumper and clamped to the body (Ted, Dec 10: they weren't attached),
	# red hot at the mouth, flames licking out of them
	for s: float in [-1.0, 1.0]:
		var x := s * (hw - 0.16)
		var z := zr - 0.11
		var soot := Color(0.11, 0.1, 0.1)
		V._spin(b["matte"], Vector3(x, 0.52, z), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.085, 2.9), Vector2(0.1, 2.95), Vector2(0.1, 3.23)], 14, soot)
		var mouth := 0.52 + 3.23
		V._spin(b["ember"], Vector3(x, mouth, z), Vector3.UP, [Vector2(0.1, 0.0), Vector2(0.075, 0.005), Vector2(0.075, -0.12)], 14, Color(1.0, 0.4, 0.08))
		V._spin(b["matte"], Vector3(x, mouth, z), Vector3.UP, [Vector2(0.075, -0.12), Vector2(0.0, -0.13)], 14, Color(0.02, 0.02, 0.02))
		for y: float in [1.2, 2.2, 3.05]:
			V._sb(b["matte"], Vector3(x, y, (z + zr + 0.16) * 0.5), Vector3(0.07, 0.06, zr + 0.16 - z), 0.012, IRON, Basis(), 1)
			V._spin(b["matte"], Vector3(x, y, z), Vector3.UP, [Vector2(0.084, -0.04), Vector2(0.097, -0.03), Vector2(0.097, 0.03), Vector2(0.084, 0.04)], 14, IRON)
		V._sb(b["trim"], Vector3(x + s * 0.07, 2.35, z), Vector3(0.02, 0.55, 0.14), 0.008, Color(0.42, 0.4, 0.38))   # a heat shield, outboard
		var fc := Vector3(x, mouth - 0.05, z)
		# (the outer cone's foot stays 9 mm inside the stack's glowing lining: at 0.075 it lay on it and fought it)
		# (the shared flame, flame_fx.gd, Dec 14: two solid cones before)
		load("res://scripts/flame_fx.gd").add(b["flame"], fc - Vector3(0, 0.02, 0), 0.5, 0.055, {"seed": 0.3 + s * 0.2, "embers": 0.4})
	# spiked hubs: an iron collar over the hub, a fluted spike out of it, hooked claws round it (Ted, Dec 10: the
	# spikes floated off the hubcaps and looked weak)
	for s: float in [-1.0, 1.0]:
		for az: float in [c["ax_r"], c["ax_f"]]:
			var wc := Vector3(s * (hw - 0.03 - float(c["ww"]) * 0.5), c["wr"], az)
			var ax := Vector3(s, 0, 0)
			V._spin(b["matte"], wc, ax, [Vector2(0.0, 0.1), Vector2(0.13, 0.1), Vector2(0.13, 0.17), Vector2(0.1, 0.2), Vector2(0.0, 0.205)], 6, IRON)
			V._spin(b["matte"], wc, ax, [Vector2(0.0, 0.19), Vector2(0.075, 0.19), Vector2(0.075, 0.23), Vector2(0.058, 0.25), Vector2(0.045, 0.36), Vector2(0.0, 0.52)], 6,
					[IRON, IRON.lightened(0.15), IRON.lightened(0.1), IRON.lightened(0.25), IRON.lightened(0.45)])
			for k in 4:
				var a := TAU * k / 4.0 + 0.4
				var rad := Vector3(0, sin(a), cos(a))
				var tang := Vector3(0, cos(a), -sin(a)) * s
				_fang(b["matte"], wc + ax * 0.15 + rad * 0.1, (rad + ax * 0.45).normalized(), tang, 0.024, 0.17, IRON.lightened(0.3), 5, 4)
	# bat wings off the roof, two pairs, spread wide enough to fly the thing (Ted, Dec 10: "flimsy"), and a tail
	for s: float in [-1.0, 1.0]:
		var wf := _wing_frame(c, s, 0.95, 2.7)
		_bat_wing(b, wf[0], wf[1], wf[2], 1.9, Color(0.36, 0.06, 0.06), Color(0.16, 0.1, 0.09))
		wf = _wing_frame(c, s, 0.72, 0.95)
		_bat_wing(b, wf[0], wf[1], wf[2], 1.15, Color(0.32, 0.05, 0.05), Color(0.16, 0.1, 0.09))
	_tail(b, c)
	_no_exit(b, c)


# The mouth: the grille is its throat, glowing; a snarling gum above and below, long hooked fangs hanging from the
# top one and teeth and two tusks rising from the bottom one, all rooted in the gums (Ted, Dec 10: the old fangs were
# flattened cones, open at the top, flickering).
static func _maw(b: Dictionary, c: Dictionary) -> void:
	var zf: float = c["zf"]
	var gum := Color(0.3, 0.04, 0.05)
	V._fq(b["ember"], Vector3(-0.47, 0.78, zf + 0.012), Vector3(0.47, 0.78, zf + 0.012), Vector3(0.47, 1.02, zf + 0.012), Vector3(-0.47, 1.02, zf + 0.012), Vector3(0, 0, 1), Color(0.9, 0.18, 0.04))
	var top := func(u: float) -> Vector3: return Vector3(0.63 * u, 1.13 - 0.1 * u * u, zf + 0.07 - 0.05 * u * u)
	var bot := func(u: float) -> Vector3: return Vector3(0.58 * u, 0.71 + 0.07 * u * u, zf + 0.09 - 0.05 * u * u)
	for f: Callable in [top, bot]:
		var pts := []
		var rads := []
		for i in 13:
			var u := lerpf(-1.0, 1.0, float(i) / 12.0)
			pts.append(f.call(u))
			rads.append(0.065 * (1.0 - 0.35 * u * u))
		_sweep(b["marks"], pts, rads, func(_i: int, _j: int) -> Color: return gum, 8)
	for u: float in [-0.8, -0.52, -0.3, -0.1, 0.1, 0.3, 0.52, 0.8]:
		var big := absf(u) > 0.7
		var p: Vector3 = top.call(u)
		_fang(b["marks"], p, Vector3(-u * 0.12, -1, 0.2), Vector3(0, 0, -1), 0.05 if big else 0.032, 0.44 if big else (0.17 if absf(u) < 0.2 else 0.23), BONE, 7)
	for u: float in [-0.62, -0.38, -0.18, 0.0, 0.18, 0.38, 0.62]:
		var big := absf(u) > 0.5
		var p: Vector3 = bot.call(u)
		_fang(b["marks"], p, Vector3(u * 0.15, 1, 0.25), Vector3(0, 0, -1), 0.048 if big else 0.03, 0.32 if big else 0.15, BONE, 7)


# A blower sticking up through the bonnet like a hot rod's: a manifold sunk into the bonnet, the finned case, a
# scoop on top with a glowing mouth, a pulley and belt down the front.
static func _blower(b: Dictionary, c: Dictionary) -> void:
	var p := V._at(c["hbon"], Vector2(0, 0.55), 0.0)
	var case_col := Color(0.32, 0.3, 0.29)
	V._sb(b["matte"], Vector3(0, p.y + 0.0, p.z), Vector3(0.48, 0.22, 0.52), 0.03, IRON, Basis(), 1)
	V._sb(b["trim"], Vector3(0, p.y + 0.21, p.z), Vector3(0.36, 0.22, 0.46), 0.04, case_col, Basis(), 1)
	for k in 5:
		V._bx(b["trim"], Vector3(0, p.y + 0.21, p.z - 0.18 + 0.09 * k), Vector3(0.4, 0.18, 0.018), case_col.lightened(0.12))
	V._sb(b["trim"], Vector3(0, p.y + 0.36, p.z + 0.04), Vector3(0.3, 0.1, 0.3), 0.03, case_col.darkened(0.15), Basis(), 1)
	V._sb(b["matte"], Vector3(0, p.y + 0.46, p.z + 0.08), Vector3(0.26, 0.12, 0.24), 0.03, Color(0.14, 0.04, 0.04), Basis(), 1)
	V._fq(b["ember"], Vector3(-0.1, p.y + 0.42, p.z + 0.205), Vector3(0.1, p.y + 0.42, p.z + 0.205), Vector3(0.1, p.y + 0.5, p.z + 0.205), Vector3(-0.1, p.y + 0.5, p.z + 0.205), Vector3(0, 0, 1), Color(1.0, 0.35, 0.06))
	V._spin(b["trim"], Vector3(0, p.y + 0.21, p.z + 0.23), Vector3(0, 0, 1), [Vector2(0.0, 0.0), Vector2(0.08, 0.0), Vector2(0.08, 0.04), Vector2(0.0, 0.045)], 12, case_col.lightened(0.2))
	V._tb(b["matte"], [Vector3(-0.08, p.y + 0.21, p.z + 0.25), Vector3(-0.08, p.y - 0.06, p.z + 0.25)], 0.012, DARK_BELT, 4)
	V._tb(b["matte"], [Vector3(0.08, p.y + 0.21, p.z + 0.25), Vector3(0.08, p.y - 0.06, p.z + 0.25)], 0.012, DARK_BELT, 4)


const DARK_BELT := Color(0.05, 0.05, 0.05)


# The plough: an iron wedge sunk into the front bumper and braced back to it (Ted, Dec 10: it floated), saw teeth
# along its top edge, jagged ones along its foot, a ram's spike at its nose and a bone tusk curling out of each end.
static func _plough(b: Dictionary, c: Dictionary) -> void:
	var zf: float = c["zf"]
	var hw: float = c["hw"]
	var top := 0.52
	var tip := Vector3(0, 0.12, zf + 0.58)
	var tip_hi := Vector3(0, top - 0.1, zf + 0.58)
	for s: float in [-1.0, 1.0]:
		var back_hi := Vector3(s * (hw - 0.1), top, zf - 0.04)
		var back_lo := Vector3(s * (hw - 0.1), 0.14, zf - 0.04)
		var n := (back_hi - tip).cross(back_lo - tip).normalized() * s
		if n.z < 0.0:
			n = -n
		var th := n * -0.03
		V._fq(b["matte"], tip, back_lo, back_hi, tip_hi, n, IRON.darkened(0.2))
		V._fq(b["matte"], tip + th, back_lo + th, back_hi + th, tip_hi + th, -n, IRON.darkened(0.3))
		V._fq(b["matte"], tip_hi, back_hi, back_hi + th, tip_hi + th, Vector3.UP, IRON)
		V._fq(b["matte"], tip, back_lo, back_lo + th, tip + th, Vector3.DOWN, IRON)
		# slats
		for k in 3:
			var y := lerpf(0.2, top - 0.1, float(k) / 2.0)
			var f := (y - tip.y) / (tip_hi.y - tip.y)
			var a2 := tip.lerp(tip_hi, clampf(f, 0.0, 1.0))
			var b2 := back_lo.lerp(back_hi, (y - 0.14) / (top - 0.14))
			V._tb(b["matte"], [a2 + n * 0.02, b2 + n * 0.02], 0.022, IRON.lightened(0.12), 6)
		# saw teeth up along the top edge, leaning toward the nose; jagged ones down along the foot
		for e in 2:
			var e0: Vector3 = tip_hi if e == 0 else tip
			var e1: Vector3 = back_hi if e == 0 else back_lo
			var u := (e1 - e0).normalized()
			var v := n.cross(u).normalized()
			if (v.y < 0.0) == (e == 0):
				v = -v
			var L := e0.distance_to(e1)
			var count := 5 if e == 0 else 4
			for k in count:
				var x0 := L * (0.08 + 0.84 * float(k) / count)
				var w := L * 0.84 / count * 0.85
				var h := (0.17 if e == 0 else 0.09) * (1.0 if k % 2 == 0 else 0.75)
				_plate(b["matte"], e0 + th * 0.5, u, v, PackedVector2Array([Vector2(x0, -0.03), Vector2(x0 + w, -0.03), Vector2(x0 + w * 0.1, h)]), 0.022, IRON.lightened(0.22))
		# braces from the blade back into the bumper
		var bx := s * 0.55
		var fz := tip.z + (back_hi.z - tip.z) * (0.55 / (hw - 0.1))
		V._tb(b["matte"], [Vector3(bx, 0.36, fz - 0.03), Vector3(bx, 0.56, zf - 0.08)], 0.045, IRON.lightened(0.05), 6)
		V._sb(b["matte"], Vector3(bx, 0.36, fz - 0.03), Vector3(0.12, 0.12, 0.05), 0.01, IRON.lightened(0.1), Basis(), 1)
		# a bone tusk curling out of each end, forward and up
		_fang(b["marks"], Vector3(s * (hw - 0.12), 0.4, zf + 0.0), Vector3(s * 0.35, 0.15, 1), Vector3(0, 1, 0), 0.055, 0.5, BONE, 8, 7)
	_fang(b["matte"], tip + Vector3(0, 0.15, -0.02), Vector3(0, 0.05, 1), Vector3(0, 0.4, 0), 0.07, 0.3, IRON.lightened(0.3), 6, 5)


# A devil's tail out of the back of the roof: up behind the bus and over, curling forward, spines along its back and
# a spade at its end.
static func _tail(b: Dictionary, c: Dictionary) -> void:
	var H: float = c["H"]
	var zr: float = c["zr"]
	var p0 := Vector3(0, H - 0.06, zr + 0.65)
	var p1 := Vector3(0, H + 0.35, zr - 0.6)
	var p2 := Vector3(0, H + 1.55, zr - 0.95)
	var p3 := Vector3(0, H + 1.55, zr - 0.05)
	var pts := []
	var rads := []
	var n := 22
	for i in n:
		var t := float(i) / (n - 1)
		pts.append(p0.lerp(p1, t).lerp(p1.lerp(p2, t), t).lerp(p1.lerp(p2, t).lerp(p2.lerp(p3, t), t), t))
		rads.append(lerpf(0.14, 0.03, pow(t, 0.8)) * (1.05 if i % 2 == 1 else 1.0))
	var skin := Color(0.36, 0.06, 0.06)
	_sweep(b["marks"], pts, rads, func(i: int, j: int) -> Color: return skin.darkened(0.12 if (i + j) % 2 == 0 else 0.0), 8)
	# (its top 7 cm above the roof: at H it lay in the roof's own plane and the two flashed, Ted, Dec 14)
	V._sb(b["matte"], p0 + Vector3(0, 0.09, 0), Vector3(0.36, 0.08, 0.4), 0.02, IRON, Basis(), 1)
	for i in range(3, n - 3, 3):
		var tn := ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		var out := tn.cross(Vector3.RIGHT).normalized()
		if out.dot((pts[i] as Vector3) - (p1 + p2) * 0.5) < 0.0:
			out = -out
		_fang(b["marks"], pts[i], out, -tn, float(rads[i]) * 0.5, 0.12, BONE.darkened(0.1), 5, 3)
	var e := pts[n - 1] as Vector3
	var u := (e - (pts[n - 3] as Vector3)).normalized()
	var v := u.cross(Vector3.RIGHT).normalized()
	_plate(b["marks"], e - u * 0.04, u, v, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.17), Vector2(0.12, 0.11), Vector2(0.34, 0.0), Vector2(0.12, -0.11), Vector2(0.05, -0.17)]),
			0.035, skin.darkened(0.2), skin.darkened(0.45))


# NO EXIT means it: iron bars over the back window, its ends bolted into the body, and the door below boarded with
# two iron straps crossed and padlocked.
static func _no_exit(b: Dictionary, c: Dictionary) -> void:
	var rw: Array = c["rw"]
	for k in 9:
		var x := lerpf(-0.82, 0.82, float(k) / 8.0)
		V._tb(b["matte"], [V._at(rw, Vector2(x, 0.2), 0.04), V._at(rw, Vector2(x, 1.08), 0.04)], 0.016, IRON.lightened(0.1), 5)
	for y: float in [0.3, 0.98]:
		V._sb(b["matte"], V._at(rw, Vector2(0, y), 0.06), Vector3(1.96, 0.05, 0.025), 0.008, IRON, Basis(), 1)
		for x: float in [-0.95, 0.95]:
			V._bx(b["matte"], V._at(rw, Vector2(x, y), 0.06), Vector3(0.06, 0.06, 0.04), IRON.lightened(0.2))
	var back: Array = c["back"]
	var A := [Vector2(-0.72, 0.95), Vector2(0.72, 1.45)]
	var B := [Vector2(-0.72, 1.45), Vector2(0.72, 0.95)]
	for pr: Array in [A, B]:
		V._tb(b["matte"], [V._at(back, pr[0], 0.04), V._at(back, pr[1], 0.04)], 0.04, IRON.lightened(0.05), 4)
		for q: Vector2 in pr:
			V._bx(b["matte"], V._at(back, q, 0.075), Vector3(0.05, 0.05, 0.03), IRON.lightened(0.25))
	var lock := V._at(back, Vector2(0, 1.2), 0.11)
	V._sb(b["trim"], lock, Vector3(0.16, 0.17, 0.06), 0.02, Color(0.42, 0.36, 0.26), Basis(), 1)
	var arc := []
	for i in 9:
		var a := PI * float(i) / 8.0
		arc.append(lock + Vector3(cos(a) * 0.05, 0.08 + sin(a) * 0.07, 0))
	V._tb(b["trim"], arc, 0.012, Color(0.6, 0.6, 0.62), 6)
	V._spin(b["matte"], lock + Vector3(0, -0.03, -0.031), Vector3(0, 0, -1), [Vector2(0.018, 0.0), Vector2(0.0, 0.002)], 8, Color(0.03, 0.03, 0.03))
