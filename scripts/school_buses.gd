# The school buses (Ted, Dec 7: "since we have angel and demon schools, we should have matching school buses";
# keep the plain one too). vehicles.gd `_bus_meshes(theme)` builds the body, the same outline for all three, in a
# theme's colours, then calls dress() here for the school-bus details all three share and each school's own:
#   ""       the plain yellow bus: black rub rails, a STOP arm, warning lamps, the emergency door
#   "angel"  Halo Heights Academy's: pearl white and gold, a painted sky with clouds round its skirt, gold rails and
#            lettering, a floating halo over the windscreen, feathered wings rising off the back of the roof, a
#            winged halo on the bonnet, gold hubcaps
#   "demon"  the demon school's ("Brimstone Prep", the school itself has no sign yet): black cherry, hot-rod flames
#            along its sides and bonnet that glow and flicker, barred grimy windows, horns, a fanged grille, a
#            spiked plough, angry brows over red eyes for headlamps, smoking stacks behind, spikes along the roof,
#            bat wings rising off the back of the roof, "GO" on its stop arm and "NO EXIT" on the back door
# Everything added here is looks-only (the marks, matte, trim, ember, gilt and halo buckets): what you bump into
# is still the body and tyres.
extends RefCounted

const V = preload("res://scripts/vehicles.gd")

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
		"board": "SCHOOL", "board_bg": Color(0.12, 0.12, 0.13), "board_ink": Color(1.0, 0.8, 0.25), "board_b": "marks",
		"stop": "STOP", "rear": "EMERGENCY DOOR"},
	"angel": {"body": PEARL, "glass": Color(0.46, 0.62, 0.78), "rim": GOLD, "rim_b": "gilt", "hub": GOLD, "head_b": "heads",
		"bumper": Color(0.86, 0.84, 0.8), "grille": GOLD, "lip": Color(0.9, 0.88, 0.84),
		"rails": [[0.86, 0.9], [1.24, 1.28]], "rail": GOLD, "rail_b": "gilt",
		"text": "HALO HEIGHTS ACADEMY", "text_z": -0.45, "text_y": 1.065, "text_h": 0.2, "ink": GOLD, "ink_b": "gilt",
		"board": "HALO HEIGHTS", "board_bg": Color(0.14, 0.24, 0.48), "board_ink": Color(1.0, 0.88, 0.5), "board_b": "gilt",
		"stop": "STOP", "rear": "EMERGENCY DOOR"},
	"demon": {"body": Color(0.14, 0.045, 0.05), "glass": Color(0.24, 0.17, 0.12), "rim": IRON, "rim_b": "matte",
		"hub": Color(0.45, 0.1, 0.07), "head_b": "tails", "bumper": IRON, "grille": IRON, "lip": Color(0.09, 0.03, 0.035),
		"rails": [[1.3, 1.35]], "rail": IRON, "rail_b": "matte",
		"text": "BRIMSTONE PREP", "text_z": -0.75, "text_y": 0.98, "text_h": 0.22, "ink": BONE, "ink_b": "marks",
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
	float f = 0.78 + 0.22 * sin(TIME * 7.3 + lp.z * 3.1 + lp.y * 5.7) * sin(TIME * 3.1 - lp.z * 1.9 + lp.x * 2.3);
	f = mix(0.92 + 0.08 * sin(TIME * 1.7 + lp.x * 3.0 + lp.z * 2.0), f, flick);
	ALBEDO = c * 0.55;
	ROUGHNESS = 0.35;
	EMISSION = c * energy * f;
}
"""


static func _shader_mat(key: String, energy: float, flick: float) -> ShaderMaterial:
	if not V.RM._cache.has(key):
		var sh := Shader.new()
		sh.code = EMBER_SHADER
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


# ---------------------------------------------------------------- wings on the roof

# Where a wing stands: rising off the roof near the back, leaning out a little, spreading backward.
# [root, u (backward along the wing), v (up, leaning out)].
static func _wing_frame(c: Dictionary, s: float, lean := 0.32) -> Array:
	var o := Vector3(s * (float(c["up_hw"]) - 0.34), float(c["H"]) - 0.03, float(c["zr"]) + 1.75)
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
	var R := Vector2(0.0, 0.08) * k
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
	_spike(b["marks"], P.call(W), (v * 0.6 - u * 0.8).normalized(), 0.035 * k, 0.2 * k, BONE, 8)


# ---------------------------------------------------------------- the shared school-bus details

static func dress(b: Dictionary, c: Dictionary, theme: String) -> void:
	var th: Dictionary = THEMES[theme]
	var low: Dictionary = c["low"]
	var up: Dictionary = c["up"]
	var zr: float = c["zr"]
	var zf: float = c["zf"]
	var uf: float = c["uf"]
	for s: float in [-1.0, 1.0]:
		var lf := V._side(low, s)
		var fr := V._side(up, s)
		# rub rails (a highlight along each one's top), stopping at the door
		for r: Array in th["rails"]:
			var y0: float = r[0]
			var y1: float = r[1]
			var spans := [[zr - 1.0, zf + 1.0]] if s < 0.0 else [[zr - 1.0, uf - 1.6], [uf - 0.36, zf + 1.0]]
			for sp: Array in spans:
				V._clipped(b[th["rail_b"]], lf, low, [V._box2(sp[0], y0, sp[1], y1)], 0.0018, th["rail"])
				V._clipped(b[th["rail_b"]], lf, low, [V._box2(sp[0], y1 - 0.012, sp[1], y1)], 0.0024, (th["rail"] as Color).lightened(0.35))
		# the window-sill rail along the upper body
		var sills := [[zr - 1.0, zf]] if s < 0.0 else [[zr - 1.0, uf - 1.6], [uf - 0.36, zf]]
		for sp: Array in sills:
			V._clipped(b[th["rail_b"]], fr, up, [V._box2(sp[0], 1.6, sp[1], 1.64)], 0.0018, th["rail"])
		# the lettering
		var flip := s > 0.0
		var ink_at := Vector2(float(th["text_z"]) * (-1.0 if flip else 1.0), th["text_y"])
		if theme == "demon":   # (glowing coals behind bone letters)
			V._text(b["ember"], V._side(low, s, flip), ink_at + Vector2(0.018, -0.018), th["text"], th["text_h"], 0.0018, Color(0.95, 0.3, 0.06))
		V._text(b[th["ink_b"]], V._side(low, s, flip), ink_at, th["text"], th["text_h"], 0.0026, th["ink"])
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


# The stop arm, folded flat against the side away from the door, below the driver's window: an octagon on a hinge.
static func _stop_arm(b: Dictionary, c: Dictionary, th: Dictionary, theme: String) -> void:
	var lf := V._side(c["low"], -1.0)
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
	_relief(b["marks"], lf, oct.call(0.188), 0.03, 0.016, face)
	var words: Dictionary = {"": ["marks", Color.WHITE], "angel": ["marks", Color.WHITE], "demon": ["ember", Color(1.0, 0.4, 0.08)]}
	V._text(b[words[theme][0]], lf, at, th["stop"], 0.082 if th["stop"].length() > 2 else 0.13, 0.0475, words[theme][1])
	# the hinge and its housing, toward the front
	var hinge := V._at(lf, at + Vector2(0.27, 0.0), 0.02)
	V._sb(b["matte"], hinge, Vector3(0.05, 0.3, 0.07), 0.015, Color(0.15, 0.15, 0.16))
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
		V._clipped(b["marks"], lf, low, [V._box2(zr - 1.0, 0.4, zf + 1.0, 0.8)], 0.0012, SKY)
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
	for s: float in [-1.0, 1.0]:
		_feather_wing(b, foot + Vector3(s * 0.03, 0.1, 0), Vector3(s, 0.15, 0).normalized(), Vector3(0, 1, -0.25).normalized(), 0.17, GOLD.lightened(0.25), GOLD, 6, 2, false)


# ---------------------------------------------------------------- Brimstone Prep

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
			V._tb(b["matte"], [V._at(fr, Vector2(z, c["yb"] - 0.04), 0.03), V._at(fr, Vector2(z, c["yt"] + 0.04), 0.03)], 0.012, IRON, 6)
		for y: float in [float(c["yb"]) + 0.05, (float(c["yb"]) + float(c["yt"])) * 0.5, float(c["yt"]) - 0.05]:
			V._tb(b["matte"], [V._at(fr, Vector2(z0 + 0.02, y), 0.038), V._at(fr, Vector2(z1 - 0.02, y), 0.038)], 0.01, IRON, 6)
		for z: float in [z0 + 0.02, z1 - 0.02]:
			for y: float in [float(c["yb"]) - 0.04, float(c["yt"]) + 0.04]:
				V._sb(b["matte"], V._at(fr, Vector2(z, y), 0.018), Vector3(0.05, 0.05, 0.05), 0.01, IRON.lightened(0.1), Basis(), 1)
	# horns at the roof's front corners: out, then up, the tips turning forward and in, a bull's
	for s: float in [-1.0, 1.0]:
		var pts := []
		var p0 := Vector3(s * (up_hw - 0.32), H - 0.08, uf - 0.8)
		var p1 := Vector3(s * (up_hw + 0.25), H + 0.2, uf - 0.75)
		var p2 := Vector3(s * (up_hw + 0.35), H + 1.15, uf - 0.55)
		var p3 := Vector3(s * (up_hw - 0.05), H + 1.45, uf - 0.15)
		for i in 17:
			var t := float(i) / 16.0
			var q := p0.lerp(p1, t).lerp(p1.lerp(p2, t), t).lerp(p1.lerp(p2, t).lerp(p2.lerp(p3, t), t), t)
			pts.append(q)
		_horn(b["marks"], pts, 0.2, Color(0.17, 0.05, 0.05))
		var tip := pts.slice(11)
		var r11 := 0.2 * pow(1.0 - 11.0 / 16.0, 0.85) + 0.003
		var rads := []
		for i in tip.size():
			rads.append(lerpf(r11 * 1.04, 0.004, float(i) / (tip.size() - 1)))
		V._tb(b["marks"], tip, rads, BONE.darkened(0.12), 10)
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
	# fangs hanging from the grille, small teeth between
	for i in 7:
		var x := -0.42 + 0.14 * i
		var big := i == 0 or i == 6
		_spike(b["marks"], Vector3(x, 1.04, zf + 0.04), Vector3(0, -1, 0.08).normalized(), 0.04 if big else 0.024, 0.2 if big else 0.08, BONE, 8)
	# the plough: an iron wedge under the front bumper, slats across it, spikes along its top
	var tip := Vector3(0, 0.14, zf + 0.62)
	var top := 0.5
	for s: float in [-1.0, 1.0]:
		var back_hi := Vector3(s * (hw - 0.08), top, zf + 0.13)
		var back_lo := Vector3(s * (hw - 0.08), 0.12, zf + 0.13)
		var tip_hi := tip + Vector3(0, top - 0.14 - 0.12, 0)
		var n := (back_hi - tip).cross(back_lo - tip).normalized() * s
		if n.z < 0.0:
			n = -n
		V._fq(b["matte"], tip, back_lo, back_hi, tip_hi, n, IRON.darkened(0.2))
		V._fq(b["matte"], tip_hi, back_hi, back_hi + Vector3(0, 0.0, -0.06), tip_hi + Vector3(0, 0, -0.06), Vector3.UP, IRON)
		# slats
		for k in 4:
			var y := lerpf(0.16, top - 0.04, float(k) / 3.0)
			var a2 := tip.lerp(tip_hi, (y - tip.y) / (tip_hi.y - tip.y))
			var b2 := back_lo.lerp(back_hi, (y - 0.12) / (top - 0.12))
			V._tb(b["matte"], [a2 + n * 0.02, b2 + n * 0.02], 0.022, IRON.lightened(0.12), 6)
		# rivets down the slats' ends and spikes along the top
		for k in 3:
			var at := tip_hi.lerp(back_hi, 0.22 + 0.3 * k)
			_spike(b["matte"], at, Vector3(s * 0.25, 0.45, 1).normalized(), 0.035, 0.18, IRON.lightened(0.28), 6)
	_spike(b["matte"], tip + Vector3(0, 0.1, 0), Vector3(0, 0.05, 1).normalized(), 0.06, 0.22, IRON.lightened(0.28), 8)
	# stacks behind, red hot at the mouth, sooty
	for s: float in [-1.0, 1.0]:
		var x := s * (hw - 0.13)
		var z := zr - 0.13
		V._spin(b["matte"], Vector3(x, 1.5, z), Vector3.UP, [Vector2(0.085, 0.0), Vector2(0.085, 1.9), Vector2(0.1, 1.95), Vector2(0.1, 2.25)], 14, Color(0.11, 0.1, 0.1))
		V._spin(b["ember"], Vector3(x, 1.5 + 2.25, z), Vector3.UP, [Vector2(0.1, 0.0), Vector2(0.075, 0.005), Vector2(0.075, -0.12)], 14, Color(1.0, 0.4, 0.08))
		V._spin(b["matte"], Vector3(x, 1.5 + 2.25, z), Vector3.UP, [Vector2(0.075, -0.12), Vector2(0.0, -0.13)], 14, Color(0.02, 0.02, 0.02))
		for y: float in [1.75, 2.7]:
			V._sb(b["matte"], Vector3(x, y, z + 0.08), Vector3(0.08, 0.05, 0.12), 0.012, IRON)
		# a heat shield of slotted plate
		V._sb(b["trim"], Vector3(x, 2.35, z - 0.07), Vector3(0.14, 0.55, 0.02), 0.008, Color(0.42, 0.4, 0.38))
	# spiked hubs
	for s: float in [-1.0, 1.0]:
		for az: float in [c["ax_r"], c["ax_f"]]:
			var hub := Vector3(s * (hw - 0.03 + 0.04), c["wr"], az)
			_spike(b["matte"], hub, Vector3(s, 0, 0), 0.045, 0.16, IRON.lightened(0.3), 8)
	# bat wings rising off the back of the roof
	for s: float in [-1.0, 1.0]:
		var wf := _wing_frame(c, s)
		_bat_wing(b, wf[0], wf[1], wf[2], 1.25, Color(0.36, 0.06, 0.06), Color(0.16, 0.1, 0.09))
