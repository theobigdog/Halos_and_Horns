# The coil of rope (medieval_props.gd "med_rope"), wound anew on Dec 27 from a picture: a neat drum of laid three-strand hemp, six turns
# high, every turn stepping up onto the next at one place, and its end coming out of the middle, over the rim and curling off along the
# floor. The top turn and the loose end have their three strands in the mesh; the wall's and the inside's are the shader's, the same
# strands at the same pitch. Two parts: "r_laid" lies still, "r_laid:End" is what E flicks, hinged on the rim (medieval_props.gd m_uncoil).
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FS = preload("res://scripts/fine_shaders.gd")

const R := 0.0195          # half as thick as the rope is
const STEP := 0.0385       # from one turn up to the next
const TURNS := 6
const OUT := 0.374         # the outer turns' middle, from the drum's
const LAY := 0.128         # how far one strand goes to get once round
const FINE := 11.0         # corners along it, to a strand's once round
const HEMP := Color(0.640, 0.545, 0.428)
const RIM := 1.28          # where round the drum the end goes over (0 along x, a quarter turn to the front)

static var _mat: ShaderMaterial


static func materials() -> Array:
	return [material()]


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/shader_ahead.gd").of(LAID.replace("NOISE", FS.NOISE).replace("LAY", "%.4f" % LAY))
	return _mat


static func build(k: Dictionary) -> void:
	var st := FK.s(k, "r_laid")
	_wall(st, OUT, 1.0, 56, 4)
	_wall(st, OUT - STEP * 2.0, -1.0, 36, 4)
	var top := R + STEP * (TURNS - 1)
	_ring(st, OUT, top, 0.0)
	_flat(st, OUT - STEP, top - 0.0035, 46, true, 0.3)
	_flat(st, OUT - STEP * 2.0, top - 0.001, 40, true, 0.7)
	for i in 3:
		_flat(st, OUT - STEP * i, R, 24, false, 0.2 * i)
	# the end: up the inside, over the rim...
	var over := top + R * 1.72
	var inside := []
	for e: Array in [[4.05, 0.296, R + STEP * 2.0], [3.7, 0.284, 0.107], [3.25, 0.262, 0.142], [2.75, 0.260, 0.186], [2.25, 0.264, 0.216], [1.85, 0.285, over - 0.004], [1.55, 0.325, over + 0.003], [RIM, OUT, over]]:
		inside.append(Vector3(cos(e[0]) * e[1], e[2], sin(e[0]) * e[1]))
	var out := [Vector3(cos(RIM) * OUT, over, sin(RIM) * OUT)]
	for p: Vector3 in [Vector3(0.166, 0.186, 0.418), Vector3(0.215, 0.092, 0.462), Vector3(0.268, 0.0265, 0.505), Vector3(0.335, R, 0.566), Vector3(0.412, R, 0.5955), Vector3(0.478, R, 0.566), Vector3(0.514, R, 0.492), Vector3(0.505, R, 0.424), Vector3(0.463, R, 0.387)]:
		out.append(p)
	# one line, cut at the rim: its strands run on through the cut
	var line := _even(inside + out.slice(1), LAY / FINE)
	var hinge: Vector3 = out[0]
	var cut := 0
	for i in line.size():
		if (line[i] as Vector3).distance_to(hinge) < (line[cut] as Vector3).distance_to(hinge):
			cut = i
	k["@End"] = line[cut]
	var far := _frames(line)
	_strands(st, line, far, 0, cut + 1, Vector3.ZERO, 0.0)
	var en := FK.s(k, "r_laid:End")
	_strands(en, line, far, cut - 1, line.size() - 1, line[cut], 0.0)
	_whipped(en, line, far, line[cut])


# ---------------------------------------------------------------- the drum

# Which way the rope steps up onto the next turn: all of it at one place, over a hand's width.
static func _up(a: float) -> float:
	return smoothstep(4.3, 4.75, a)


# A wall of turns, seen from outside (way 1) or from the hollow (-1): a scalloped sheet for each, from crease to crease.
static func _wall(st: SurfaceTool, r: float, way: float, n: int, m: int) -> void:
	var most := R + STEP * (TURNS - 1) + 0.002
	for turn in range(-1, TURNS):         # (the one below the floor's: the lowest steps up out of it)
		FK.sheet(st, n, m, func(i: int, j: int) -> Array:
			var a := TAU * i / n
			var b := (float(j) / m - 0.5) * 3.0       # round the rope's own outer side, a little past where it meets the next turn
			var loose := 0.0016 * sin(a * 3.0 + turn * 2.4 + way) + 0.0013 * sin(a * 7.0 + turn * 4.1)
			var up := _up(a)
			var fat := lerpf(1.0, 0.68 if way > 0.0 else 0.93, smoothstep(TURNS - 1.4, TURNS - 1.05, turn + up))      # (inside the top turn, which has its own mesh)
			var deep := lerpf(fat, 1.0, smoothstep(0.8, 1.45, -b))      # (its foot still reaches the turn under it: the top turn's strands leave gaps there)
			var y := R + STEP * (turn + up) + sin(b) * R * 1.03 * deep
			var rr := r + loose * fat + way * cos(b) * R * fat
			if y < 0.0012 or y > most:      # (under the floor, or up inside the top turn: drawn together to a line there)
				y = clampf(y, 0.0012, most)
				rr = r
			var tint := HEMP.darkened(0.07 * _h(turn * 3.0 + way))
			return [Vector3(cos(a) * rr, y, sin(a) * rr), Color(tint.r, tint.g, tint.b, 1.0 - smoothstep(0.55, 1.2, absf(b)) * 0.75),
					Vector2(0.25 - way * 0.25 + b * way / TAU, (a + TAU * turn) * r)], way < 0.0, 0.0)


# The upper (or under) half of a turn lying flat.
static func _flat(st: SurfaceTool, r: float, y: float, n: int, up: bool, seed: float) -> void:
	var m := 6 if up else 2
	var s := 1.0 if up else -1.0
	var lays := roundi(TAU * r / LAY * 3.0) / 3.0
	FK.sheet(st, n, m, func(i: int, j: int) -> Array:
		var a := TAU * i / n
		var b := (float(j) / m - 0.5) * (3.3 if up else 2.7)
		var rr := r + 0.0013 * sin(a * 4.0 + seed * 20.0) + sin(b) * R * 1.05
		var yy := y + s * cos(b) * R + 0.0012 * sin(a * 3.0 + seed * 9.0) * (1.0 if up else 0.0)
		var tint := HEMP.darkened(0.06 * seed)
		return [Vector3(cos(a) * rr, maxf(yy, 0.0), sin(a) * rr), Color(tint.r, tint.g, tint.b, 1.0 - smoothstep(0.6, 1.3, absf(b)) * 0.72), Vector2(0.25 * s - b * s / TAU, lays * LAY * i / n + seed * 0.31)], up, 0.0)


# A whole turn with its strands in the mesh, closed on itself.
static func _ring(st: SurfaceTool, r: float, y: float, phase: float) -> void:
	var lays := roundi(TAU * r / LAY * 3.0) / 3.0      # (so a strand meets a strand where it closes)
	var n := roundi(lays * FINE)
	FK.sheet(st, n, 9, func(i: int, j: int) -> Array:
		var a := TAU * (i % n) / n
		var turn := lays * i / n
		var c := _bead(j, turn + phase)
		var rr := r + 0.0011 * sin(a * 3.0) + c.x
		return [Vector3(cos(a) * rr, y + c.y + 0.0010 * sin(a * 5.0 + 1.0), sin(a) * rr), _shade(j, HEMP), Vector2(turn - float(j) / 9.0, lays * LAY * i / n)], true, 1.0)


# ---------------------------------------------------------------- the loose end

# Corner j of 9 round a rope of three strands, `turn` times round: three to a strand, the first in the groove.
static func _bead(j: int, turn: float) -> Vector2:      # (counted backward: so sheet() cuts each patch along the strand, not across it)
	var a := TAU * (turn - float(j % 9) / 9.0)
	return Vector2(cos(a), sin(a)) * R * [0.80, 0.99, 0.99][j % 3]


static func _shade(j: int, col: Color) -> Color:
	var c := col if j % 3 != 0 else col.darkened(0.08)
	return Color(c.r, c.g, c.b, 1.0)


# The same line with its points `step` apart, bent smoothly.
static func _even(pts: Array, step: float) -> Array:
	var fine := []
	for i in pts.size() - 1:
		for j in 12:
			fine.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], j / 12.0))
	fine.append(pts[-1])
	var out := [fine[0]]
	var gone := 0.0
	for i in range(1, fine.size()):
		var a: Vector3 = fine[i - 1]
		var b: Vector3 = fine[i]
		var d := a.distance_to(b)
		while gone + d >= step:
			a = a.lerp(b, (step - gone) / d)
			d = a.distance_to(b)
			gone = 0.0
			out.append(a)
		gone += d
	return out


# [[along, side, up], ...] at each point, turning no more than the line does.
static func _frames(line: Array) -> Array:
	var out := []
	var sd := Vector3.UP
	for i in line.size():
		var t: Vector3 = ((line[mini(i + 1, line.size() - 1)] as Vector3) - line[maxi(i - 1, 0)]).normalized()
		sd = sd - t * sd.dot(t)
		if sd.length() < 0.05:
			sd = t.cross(Vector3.RIGHT)
		sd = sd.normalized()
		out.append([t, sd, t.cross(sd)])
	return out


static func _strands(st: SurfaceTool, line: Array, far: Array, from: int, to: int, o: Vector3, seed: float) -> void:
	var one := LAY / FINE
	FK.sheet(st, to - from, 9, func(i: int, j: int) -> Array:
		var g := from + i
		var c := _bead(j, g * one / LAY)
		var f: Array = far[g]
		return [(line[g] as Vector3) - o + (f[1] as Vector3) * c.x + (f[2] as Vector3) * c.y, _shade(j, HEMP), Vector2(g * one / LAY - float(j) / 9.0, g * one)], true, 1.0)
	for e: int in [from, to]:      # (its cut face: three strands' ends, darker in the middle)
		FK.grp(st, 1.0)
		var f: Array = far[e]
		var out: Vector3 = f[0] * (-1.0 if e == from else 1.0)
		var mid := [(line[e] as Vector3) - o + out * R * 0.12, Color(HEMP.r, HEMP.g, HEMP.b, 0.45), Vector2(0.0, e * one)]
		for j in 9:
			var row := []
			for jj: int in [j, j + 1]:
				var c := _bead(jj, e * one / LAY)
				row.append([(line[e] as Vector3) - o + (f[1] as Vector3) * c.x + (f[2] as Vector3) * c.y, _shade(jj, HEMP), Vector2(-float(jj) / 9.0, e * one)])
			FK.tri(st, mid, row[0], row[1], out)


# Bound with twine a little before its end, so it can't come undone, and the last of its strands worked loose.
static func _whipped(st: SurfaceTool, line: Array, far: Array, o: Vector3) -> void:
	var twine := Color(0.42, 0.29, 0.17)
	var last := line.size() - 1
	var at := last - 4
	var f: Array = far[at]
	var rows := 10
	FK.sheet(st, rows, 12, func(i: int, j: int) -> Array:   # (five turns of it, side by side)
		var a := TAU * (j % 12) / 12.0
		var x := (float(i) / rows - 0.5) * 0.026
		var r := R * (1.0 if i == 0 or i == rows else (1.13 if i % 2 == 1 else 1.05))
		return [(line[at] as Vector3) - o + (f[0] as Vector3) * x + ((f[1] as Vector3) * cos(a) + (f[2] as Vector3) * sin(a)) * r,
				Color(twine.r, twine.g, twine.b, 1.0 if i % 2 == 1 else 0.5), Vector2(x * 6.0, a * R)], false, 1.0)
	var t: Vector3 = far[last][0]
	for s in 12:     # (yarns' ends standing out of the cut)
		var a := TAU * s / 12.0 + 0.5 * _h(s)
		var side: Vector3 = (far[last][1] as Vector3) * cos(a) + (far[last][2] as Vector3) * sin(a)
		var p: Vector3 = (line[last] as Vector3) - o + side * R * (0.35 + 0.42 * _h(s + 3.0)) - t * 0.003
		var tip := p + t * (0.007 + 0.008 * _h(s + 7.0)) + side * 0.004 * _h(s + 1.0)
		tip.y = maxf(tip.y, 0.003 - o.y)
		FK.sweep(st, [p, tip], [0.0036, 0.0021], Color(HEMP.r * 1.06, HEMP.g * 1.06, HEMP.b * 1.06, 0.8), 4, 2.0)


static func _h(x: float) -> float:
	return fposmod(sin(x * 12.9898 + 4.1) * 43758.5453, 1.0)


# ---------------------------------------------------------------- its strands

# UV: x how many times round the rope, y meters along it. COLOR's alpha: how open to the light (low in the creases between turns).
# UV2.y 1: the strands are in the mesh already; 2: a single yarn's end.
const LAID := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
vec3 ink(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 tip(vec3 nn, vec3 p, vec2 q, vec2 g) {
	vec3 px = dFdx(p); vec3 py = dFdy(p);
	vec2 qx = dFdx(q); vec2 qy = dFdy(q);
	float d = qx.x * qy.y - qx.y * qy.x;
	if (abs(d) < 1e-16) { return nn; }
	vec3 t = (px * qy.y - py * qx.y) / d;
	vec3 b = (py * qx.x - px * qy.x) / d;
	vec3 r1 = cross(b, nn); vec3 r2 = cross(nn, t);
	float k = dot(t, r1);
	if (abs(k) < 1e-12) { return nn; }
	vec3 lean = (g.x * r1 + g.y * r2) / k;
	float l = length(lean);
	return l < 1e4 ? normalize(nn - lean * min(1.0, 1.4 / max(l, 1e-6))) : nn;
}
void fragment() {
	float w = max(length(dFdx(lp)), length(dFdy(lp)));
	float made = step(0.5, UV2.y);
	float yarnend = step(1.5, UV2.y);
	float open_ = COLOR.a;
	// which strand, and how far across it (0 to 1)
	float s = UV.x * 3.0 - UV.y * 3.0 / LAY;
	float t = fract(s);
	float x = (t * 2.0 - 1.0) * (1.0 - yarnend);
	float id = mod(floor(s), 3.0);
	float far = 1.0 - seen(3.0 / LAY, w * 0.6);              // (too far off to tell strands: their middle tone)
	float groove = pow(abs(x), 4.0);
	float high = 1.0 - pow(abs(x), 2.4);
	// its yarns, seven to a strand, laid the other way: they run nearly straight along the rope
	float y = t * 6.5 + UV.y * 16.5 / LAY + id * 0.37 + 0.35 * n3(vec3(UV.y * 40.0, id, 2.0));
	float yn = seen(6.5 * 3.0 / 0.1225, w) * (1.0 - yarnend);
	float yarn = abs(fract(y) - 0.5) * 2.0;
	float each = h3(vec3(floor(y), id, floor(s)));
	// fibers: fine hair along the yarns
	float hair = n3(vec3(y * 7.0, UV.y * 190.0, id * 3.0));
	float hn = seen(700.0, w) * (1.0 - yarnend);
	float dirt = fb(lp * 9.0 + 4.0);

	vec3 col = ink(COLOR.rgb);
	col *= 0.90 + 0.22 * (each - 0.5) * yn + 0.24 * dirt;
	col *= mix(1.0, 0.72 + 0.50 * hair, hn);
	col = mix(col, ink(vec3(0.80, 0.70, 0.54)), high * high * 0.22 * (1.0 - far) + 0.09 * far);      // (rubbed pale where it sticks out)
	col *= mix(1.0, 0.68, smoothstep(0.45, 1.0, yarn) * yn * 0.55);
	float dark = mix(1.0 - groove * 0.80, 0.80, far);
	col *= dark;
	col *= mix(0.22, 1.0, open_);
	col = mix(col, col * vec3(0.90, 0.80, 0.70), 1.0 - open_);

	// the strands' roundness, where the mesh hasn't got it, and the yarns' on top
	float slope = -2.4 * pow(abs(x), 1.4) * sign(x) * 0.0044 * (1.0 - made) * (1.0 - far);          // (per half strand across)
	float ys = (fract(y) < 0.5 ? 1.0 : -1.0) * 0.00042 * yn * (1.0 - groove);
	vec2 q = vec2(UV.x * 0.1225, UV.y);
	vec2 gs = vec2(6.0 / 0.1225, -6.0 / LAY);        // how x (across a strand) runs over q
	vec2 gy = vec2(19.5 / 0.1225, (-19.5 + 16.5) / LAY);
	NORMAL = tip(normalize(NORMAL), VERTEX, q, slope * gs + ys * gy);
	ALBEDO = col;
	ROUGHNESS = 0.93;
	SPECULAR = 0.12;
	AO = mix(0.35, 1.0, open_) * (1.0 - groove * 0.4);
}
"""
