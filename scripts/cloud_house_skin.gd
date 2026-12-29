# What the three cloud houses (cloud_houses.gd) wear: walls as sheets fine enough to know where dirt gathers, hewn
# timbers with their pegs, molded window rings, feathered wings. All of it goes into playground.gd's Kit (k.st(bucket), k.tri, k.lathe),
# is drawn by the houses' own shader (finish2_b12.gd CLOUD_HOUSE_SHADER) and board_grain.gd, and only drawn: what one bumps into stays where it was.
extends RefCounted

# ---------------------------------------------------------------- the clouds' fringe

# Vapor round a cloud's outline: squares turned to the eye (tools/cloud_foot_bake.gd `_fluff` lays them), each a ragged soft puff cut out of cumulus.gd's
# billow picture, lit as its clouds are. It fades where it runs into something solid and right in front of the eye. No setting changes it.
const FLUFF := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, ambient_light_disabled, skip_vertex_transform;
global uniform vec3 cloud_sky;
uniform sampler3D puffs : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 in_sun;
uniform vec3 in_open;
uniform vec3 in_fold;
varying flat float own;
varying flat float half_size;
varying flat vec3 skin;
varying flat float shade;        // how much of the sun gets to it: little under an overhang, as on the skin it sits on
varying vec3 mid;

void vertex() {
	float big = length(MODEL_MATRIX[0].xyz);
	own = UV2.y;
	half_size = UV2.x;
	skin = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	shade = mix(0.10, 1.0, smoothstep(-0.50, 0.30, normalize(NORMAL).y)) * mix(0.35, 1.0, smoothstep(0.25, 0.70, COLOR.r));
	// (it breathes: a hand's breadth in a quarter of a minute, 240 times in the hour after which TIME starts again)
	float s = UV2.x * big * (1.0 + 0.05 * sin(TIME * 6.2831853 * 240.0 / 3600.0 + own * 40.0));
	mid = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = mid + vec3((UV * 2.0 - 1.0) * s, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 k = UV * 2.0 - 1.0;
	float r = length(k);
	vec3 p = vec3(k.x, -k.y, 0.0) * half_size + own * vec3(7.3, 3.1, 5.7);
	float hour = TIME / 3600.0;
	float a = texture(puffs, p / 0.9 - hour * vec3(4.0, 9.0, 12.0)).a;
	float b = texture(puffs, p.zxy / 0.37 + 0.3 - hour * vec3(20.0, 8.0, 14.0)).a;
	float c = texture(puffs, p.yzx / 0.13 + 0.6 - hour * vec3(12.0, 30.0, 24.0)).a;
	float body = 1.0 - r + (a - 0.5) * 0.55 + (b - 0.5) * 0.5 + (c - 0.5) * 0.22;
	float thick = smoothstep(0.12, 0.72, body) * (1.0 - smoothstep(0.78, 1.0, r));
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float room = VERTEX.z - behind.z / behind.w;
	ALPHA = thick * 0.82 * clamp(room / (0.45 * half_size), 0.0, 1.0) * smoothstep(0.5, 1.5, -VERTEX.z);
	// (round, with the skin's lean)
	vec3 n = normalize(vec3(k.x, -k.y, 0.55) * 0.75 + skin * 0.8 + vec3(0.0, 0.0, (b - 0.5) * 0.5));
	NORMAL = n;
	vec3 up = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float open = clamp(COLOR.r * 0.8 + 0.25 * body, 0.0, 1.0) * mix(0.72, 1.0, shade);
	float sky = min(dot(cloud_sky, vec3(0.3, 0.5, 0.2)), 0.40) / 0.32;
	EMISSION = mix(in_fold, in_open, smoothstep(0.15, 0.85, open)) * sky * (0.62 + 0.38 * (0.5 + 0.5 * up.y)) * (0.55 + 0.45 * open);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
}

void light() {
	vec3 sun = mix(LIGHT_COLOR, vec3(dot(LIGHT_COLOR, vec3(0.3333))), 0.2) / PI;
	const vec3 WRAP = vec3(0.45, 0.38, 0.32);
	vec3 w = clamp((vec3(dot(NORMAL, LIGHT)) + WRAP) / (1.0 + WRAP), 0.0, 1.0);
	DIFFUSE_LIGHT += sun * in_sun * w * shade * (LIGHT_IS_DIRECTIONAL ? mix(0.3, 1.0, ATTENUATION) : ATTENUATION) * 0.95;
}
"""

static var _fluff_shader: Shader


# light: as cumulus.gd COLORS. Whoever asks keeps it (cloud_houses.gd `_mats`).
static func fluff(light: Dictionary) -> ShaderMaterial:
	if _fluff_shader == null:
		_fluff_shader = load("res://scripts/shader_ahead.gd").of(FLUFF)
	load("res://scripts/cloud_bank.gd").globals()
	var m := ShaderMaterial.new()
	m.shader = _fluff_shader
	m.set_shader_parameter("puffs", load("res://scripts/cumulus.gd").billows())
	for n: String in ["sun", "open", "fold"]:
		m.set_shader_parameter("in_" + n, light[n])
	return m


# ---------------------------------------------------------------- walls

# A sheet of nu x nv cells: at.call(i, j) its corners, out.call(p) the way it looks, tells.call(p, i, j) -> [Vector2 UV, Vector2 UV2] what each
# corner knows (finish2_b12.gd CLOUD_MODES says what a wall reads).
static func sheet(k, bucket: String, nu: int, nv: int, at: Callable, out: Callable, col: Color, tells: Callable) -> void:
	var st: SurfaceTool = k.st(bucket)
	k.grp(st)
	var pts := []
	var knows := []
	for j in nv + 1:
		for i in nu + 1:
			var p: Vector3 = at.call(i, j)
			pts.append(p)
			knows.append(tells.call(p, i, j))
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			var b := a + 1
			var c := b + nu + 1
			var d := a + nu + 1
			var o: Vector3 = out.call(((pts[a] as Vector3) + (pts[c] as Vector3)) * 0.5)
			var way: bool = ((pts[b] as Vector3) - (pts[a] as Vector3)).cross((pts[c] as Vector3) - (pts[a] as Vector3)).dot(o) > 0.0
			# (the cut goes the other way in every other cell: no slant to a stain)
			var tris := [[a, b, c], [a, c, d]] if (i + j) % 2 == 0 else [[a, b, d], [b, c, d]]
			for t: Array in tris:
				for v: int in ([t[0], t[2], t[1]] if way else t):
					st.set_color(col)
					st.set_uv(knows[v][0])
					st.set_uv2(knows[v][1])
					st.add_vertex(pts[v])


# From a to b in steps of about `step`, a line at each of `lines` too (and half way between two of them), and closer together by `foot`.
static func marks(a: float, b: float, step: float, lines := [], foot := false) -> Array:
	var stops := [a]
	var cuts := lines.filter(func(x: float) -> bool: return x > a + 0.05 and x < b - 0.05)
	cuts.sort()
	for x: float in cuts + [b]:
		var from: float = stops[stops.size() - 1]
		var n := maxi(2, int(round((x - from) / step / 2.0)) * 2) if not lines.is_empty() else maxi(1, int(round((x - from) / step)))
		for i in range(1, n + 1):
			stops.append(lerpf(from, x, float(i) / n))
	if foot:
		for y: float in [0.24, 0.1]:
			if stops.size() > 1 and float(stops[1]) - a > y + 0.05:
				stops.insert(1, a + y)
	return stops


# How much dirt has gathered at u along a wall and y up it: along its foot, under its sills (wins: [u, y, r]), up under what overhangs it, in its corners.
static func dirt(u: float, y: float, u0: float, u1: float, y0: float, y1: float, wins: Array, sill: float, foot := 1.0) -> float:
	var d := foot * 0.95 * exp(-(y - y0) / 0.26)
	d += 0.34 * exp(-(y1 - y) / 0.16)
	d += 0.16 * (exp(-(u - u0) / 0.12) + exp(-(u1 - u) / 0.12))
	for w: Array in wins:
		var r: float = float(w[2]) + sill
		var du := absf(u - float(w[0])) / r
		if du > 1.25:
			continue
		var low := float(w[1]) - r * sqrt(maxf(1.0 - minf(du, 1.0) * minf(du, 1.0), 0.0))
		if y < low + 0.05:
			d += 0.72 * (1.0 - smoothstep(0.45, 1.25, du)) * exp(-maxf(low - y, 0.0) / 0.55)
	return clampf(d, 0.0, 1.0)


# One face of a house's wall: o its middle at y = 0, wb x along it, z out of it; u0..u1, y0..y1; wins as in dirt(). cuts_u, cuts_y: joints
# (metres; empty: none).
static func face(k, bucket: String, o: Vector3, wb: Basis, u0: float, u1: float, y0: float, y1: float, wins: Array, col: Color, step: float, sill := 0.08, cuts_u := [], cuts_y := [], foot := 1.0) -> void:
	var us := marks(u0, u1, step, cuts_u)
	var ys := marks(y0, y1, step, cuts_y, foot > 0.3 and cuts_y.is_empty())
	var near := func(x: float, cuts: Array) -> float:
		var d := 9.0
		for c: float in cuts:
			d = minf(d, absf(x - c))
		return d
	sheet(k, bucket, us.size() - 1, ys.size() - 1,
			func(i: int, j: int) -> Vector3: return o + wb.x * float(us[i]) + Vector3.UP * float(ys[j]),
			func(_p: Vector3) -> Vector3: return wb.z, col,
			func(_p: Vector3, i: int, j: int) -> Array:
				var u: float = us[i]
				var y: float = ys[j]
				return [Vector2(dirt(u, y, u0, u1, y0, y1, wins, sill, foot), 0.0), Vector2(near.call(u, cuts_u), near.call(y, cuts_y))])


# The eased arris between two faces that meet in a corner: p the corner at y = 0, a and b the two walls' ways out, c how wide it is cut off.
static func arris(k, bucket: String, p: Vector3, a: Vector3, b: Vector3, c: float, y0: float, y1: float, col: Color, foot := 1.0) -> void:
	var ys := marks(y0, y1, 0.4, [], foot > 0.3)
	sheet(k, bucket, 1, ys.size() - 1,
			func(i: int, j: int) -> Vector3: return p - (a if i == 0 else b) * c + Vector3.UP * float(ys[j]),
			func(_p: Vector3) -> Vector3: return a + b, col,
			func(_p: Vector3, _i: int, j: int) -> Array:
				return [Vector2(clampf(foot * 0.95 * exp(-(float(ys[j]) - y0) / 0.26) + 0.12, 0.0, 1.0), 0.0), Vector2(9.0, 9.0)])


# A round wall, its radius at height y rad.call(y); wins [degrees round from +z, y, r].
static func drum(k, bucket: String, rad: Callable, n: int, y0: float, y1: float, wins: Array, col: Color, step: float, bands := [], foot := 1.0) -> void:
	var ys := marks(y0, y1, step, [], foot > 0.3)
	sheet(k, bucket, n, ys.size() - 1,
			func(i: int, j: int) -> Vector3:
				var a := TAU * (i % n) / n
				var r: float = rad.call(float(ys[j]))
				return Vector3(cos(a) * r, float(ys[j]), sin(a) * r),
			func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), col,
			func(p: Vector3, i: int, j: int) -> Array:
				var y: float = ys[j]
				var r := Vector2(p.x, p.z).length()
				var d := dirt(0.0, y, -9.0, 9.0, y0, y1, [], 0.0, foot)
				for b: float in bands:   # (a course that stands out: a shadow of soot under it)
					if y < b:
						d += 0.4 * exp(-(b - y) / 0.2)
				for w: Array in wins:
					var off := wrapf(atan2(p.x, p.z) - deg_to_rad(float(w[0])), -PI, PI) * r
					d += dirt(off, y, -9.0, 9.0, -9.0, 99.0, [[0.0, w[1], w[2]]], 0.1, 0.0)
				return [Vector2(clampf(d, 0.0, 1.0), 0.0), Vector2(9.0, 9.0)])


# ---------------------------------------------------------------- wood

# A hewn timber: full size s, its middle at c, its arrises eased by b. Its grain runs along its longest side, and every corner knows its place in it
# (board_grain.gd CUSTOM1; UV, UV2.x half its size), so its face, its side and its sawn end are one piece of wood. hide: faces nobody sees
# are left out: 1 +x, 2 -x, 4 +y, 8 -y, 16 +z, 32 -z (its own directions).
static func plank(k, c: Vector3, s: Vector3, col: Color, bas := Basis(), hide := 0, b := 0.011) -> void:
	var st := timber_st(k)
	st.set_smooth_group(-1)
	var h := s * 0.5
	b = minf(b, minf(h.x, minf(h.y, h.z)) * 0.6)
	# which of its ways runs along, across, through
	var al := 0 if s.x >= s.y and s.x >= s.z else (1 if s.y >= s.z else 2)
	var th := (al + 1) % 3
	var ac := (al + 2) % 3
	if s[ac] < s[th]:
		var t := ac
		ac = th
		th = t
	st.set_uv(Vector2(h[ac], h[th]))
	st.set_uv2(Vector2(h[al], 0.0))
	var q := c * 7.13   # (its own number, from where it is: the same on every computer)
	var own := 1.0 + fposmod(roundf(q.x * 100.0) * 0.137 + roundf(q.y * 100.0) * 0.291 + roundf(q.z * 100.0) * 0.419 + s.length() * 3.0, 0.98)
	var seen := func(n: int, sg: float) -> bool: return (hide >> (n * 2 + (0 if sg > 0.0 else 1))) & 1 == 0
	var reach := func(n: int, sg: float) -> float: return sg * (h[n] - (b if seen.call(n, sg) else 0.0))
	var put := func(ps: Array, out: Vector3, a: float) -> void:
		st.set_color(Color(col, a))
		for t: Array in ([[0, 1, 2], [0, 2, 3]] if ps.size() == 4 else [[0, 1, 2]]):
			var turned: bool = ((ps[t[1]] as Vector3) - ps[t[0]]).cross((ps[t[2]] as Vector3) - ps[t[0]]).dot(out) > 0.0
			for j: int in ([t[0], t[2], t[1]] if turned else t):
				var p: Vector3 = ps[j]
				st.set_custom(1, Color(p[ac], p[al], p[th], own))
				st.add_vertex(c + bas * p)
	for n in 3:
		var i := (n + 1) % 3
		var j := (n + 2) % 3
		for sg: float in [-1.0, 1.0]:
			if not seen.call(n, sg):
				continue
			var ps := []
			for e: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var p := Vector3.ZERO
				p[n] = sg * h[n]
				p[i] = reach.call(i, e[0])
				p[j] = reach.call(j, e[1])
				ps.append(p)
			var out := Vector3.ZERO
			out[n] = sg
			put.call(ps, out, 1.0)
	for m in 3:   # (the eased arrises that run along axis m)
		var i := (m + 1) % 3
		var j := (m + 2) % 3
		for si: float in [-1.0, 1.0]:
			for sj: float in [-1.0, 1.0]:
				if not (seen.call(i, si) and seen.call(j, sj)):
					continue
				var ps := []
				for e: Array in [[0.0, b, -1.0], [0.0, b, 1.0], [b, 0.0, 1.0], [b, 0.0, -1.0]]:
					var p := Vector3.ZERO
					p[i] = si * (h[i] - e[0])
					p[j] = sj * (h[j] - e[1])
					p[m] = reach.call(m, e[2])
					ps.append(p)
				var out := Vector3.ZERO
				out[i] = si
				out[j] = sj
				put.call(ps, out, 0.35)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				if seen.call(0, sx) and seen.call(1, sy) and seen.call(2, sz):
					var ps := []
					for n in 3:
						var p := h - Vector3.ONE * b
						p[n] = h[n]
						ps.append(p * Vector3(sx, sy, sz))
					put.call(ps, Vector3(sx, sy, sz), 0.35)


# A wooden peg's head, 6-sided, at c on a timber's face, standing out along `out`.
static func peg(k, c: Vector3, out: Vector3, col: Color, r := 0.015, up := 0.009) -> void:
	var st := timber_st(k)
	st.set_smooth_group(-1)
	var side := out.cross(Vector3.UP).normalized()
	var top := side.cross(out)
	var turn := fposmod((c.x * 3.1 + c.y * 5.7 + c.z * 4.3) * 9.0, 1.0)
	st.set_color(Color(col.lightened(0.12), 1.0))
	st.set_uv(Vector2(r, r))
	st.set_uv2(Vector2(0.1, 0.0))
	var put := func(a: float, h: float) -> void:
		st.set_custom(1, Color(cos(a) * r, 0.1 - up + h, sin(a) * r, 1.0 + turn * 0.98))
		st.add_vertex(c + (side * cos(a) + top * sin(a)) * r + out * h)
	for i in 6:
		var a := TAU * (i + turn) / 6.0
		var b := TAU * (i + 1 + turn) / 6.0
		if i > 0 and i < 5:
			var a0 := TAU * turn / 6.0
			for e: float in [a0, a, b]:
				put.call(e, up)
		for e: Array in [[a, -0.004], [b, -0.004], [b, up], [a, -0.004], [b, up], [a, up]]:
			put.call(e[0], e[1])


static func timber_st(k) -> SurfaceTool:
	if not k.sts.has("b_timber"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
		k.sts["b_timber"] = st
	return k.sts["b_timber"]


# ---------------------------------------------------------------- gilding

# A window's ring, molded: a flat against the wall, a step, a round roll, in to the glass. (What the wall would hide is not there.)
static func ring(k, c: Vector3, out: Vector3, r: float, metal: Color, n := 36) -> void:
	var side := Vector3.UP.cross(out).normalized()
	k.lathe(k.st("gilt"), [[r + 0.085, -0.004, metal], [r + 0.082, 0.027, null, true], [r + 0.057, 0.034, null, true], [r + 0.047, 0.071], [r + 0.012, 0.076], [r - 0.028, 0.014]],
			n, c, Callable(), Basis(side, out, side.cross(out)))


# A little golden wing at root, spreading toward `out` (level), standing up in the plane of out and up, as big as cloud_houses.gd `_wing`: a
# shoulder, seven long feathers fanned from nearly upright to level, five short ones laid over their roots. Every feather is a thin leaf with a quill down it.
static func wing(k, root: Vector3, out: Vector3, sc: float, col: Color) -> void:
	var o := Vector3(out.x, 0.0, out.z).normalized()
	var up := Vector3.UP
	var side := o.cross(up).normalized()
	var st: SurfaceTool = k.st("gilt")
	# (the arm: from the root out and up, thickest at the shoulder)
	k.tube(st, [root - o * 0.04 * sc - up * 0.05 * sc, root + o * 0.01 * sc + up * 0.05 * sc, root + o * 0.09 * sc + up * 0.11 * sc], 0.042 * sc, col, 8)
	k.blob(st, root + o * 0.04 * sc + up * 0.07 * sc, Vector3(0.085, 0.075, 0.05) * sc, col, 5, 10)
	for f: Array in [[7, 84.0, 4.0, [0.33, 0.42, 0.49, 0.51, 0.48, 0.42, 0.33], 0.062, 0.011, 0.0], [5, 78.0, 12.0, [0.2, 0.25, 0.27, 0.25, 0.2], 0.066, 0.03, 0.08]]:
		var n: int = f[0]
		for i in n:
			var ang := deg_to_rad(lerpf(f[1], f[2], float(i) / (n - 1)))
			var ln: float = float(f[3][i]) * sc
			var dir := (o * cos(ang) + up * sin(ang)).normalized()
			var thin := side.rotated(dir, deg_to_rad(4.0 * i - 2.0 * (n - 1)))
			var wide := thin.cross(dir).normalized()
			_feather(k, st, root + dir * 0.035 * sc + up * 0.05 * sc, dir, wide, thin, ln, float(f[4]) * sc, float(f[5]) * sc, col.darkened(float(f[6])))


static func _feather(k, st: SurfaceTool, p: Vector3, dir: Vector3, wide: Vector3, thin: Vector3, ln: float, w: float, th: float, col: Color) -> void:
	var rows := [[0.0, 0.4, 0.7], [0.38, 0.92, 1.0], [0.74, 1.0, 0.8], [0.92, 0.66, 0.45], [1.0, 0.0, 0.0]]   # [how far along, how wide, how thick]
	var edge := col.darkened(0.24)
	var at := func(r: Array, s: float, t: float) -> Vector3:
		var x: float = r[0]
		return p + dir * ln * x + wide * (s * w * 0.5 * float(r[1]) + x * x * ln * 0.13) + thin * t * th * float(r[2])
	for sg: float in [-1.0, 1.0]:       # (its two faces)
		for s: float in [-1.0, 1.0]:    # (either side of the quill)
			k.grp(st)
			for i in rows.size() - 1:
				var a: Array = rows[i]
				var b: Array = rows[i + 1]
				var q := [[at.call(a, 0.0, sg), col], [at.call(a, s, 0.0), edge], [at.call(b, s, 0.0), edge], [at.call(b, 0.0, sg), col]]
				for t: Array in ([[0, 1, 2]] if i == rows.size() - 2 else [[0, 1, 2], [0, 2, 3]]):
					var turned: bool = ((q[t[1]][0] as Vector3) - q[t[0]][0]).cross((q[t[2]][0] as Vector3) - q[t[0]][0]).dot(thin * sg + wide * s * 0.3) > 0.0
					for j: int in ([t[0], t[2], t[1]] if turned else t):
						st.set_color(q[j][1])
						st.set_uv(Vector2.ZERO)
						st.add_vertex(q[j][0])
