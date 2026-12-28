# Wood whose grain follows each board, for the hand-built props (Dec 24). Their "wood" was surfaces.gd's baked grain laid on
# from three sides, and that always runs up y: right for a post, but across every rail, slat and board that lies down (stripes
# round a weapon rack's rails, smears down a crate's slats).
#
# Two halves, always used together:
#   lay(mesh)       finds the separate boards in a finished mesh (whatever hangs together by its corners), which way each one runs
#                   and which way it lies, and gives every corner its place in its OWN board (CUSTOM1: metres across, along, through
#                   it; 1 + the board's own number, so no two are alike).
#   material(rough) draws the wood from that place, solid: year rings round a heart beside the board, so they come out as long
#                   arches on its face, lines on its edge and rings on its sawn end, all of one piece. Vertex colour is its
#                   tone; its alpha 1 a face, 0 an edge rubbed pale (only the pieces that say so).
# (CUSTOM1, not CUSTOM0: the dirt and looks laid over everything, models.gd and structure_look.gd, read window and brick marks there.)
# A mesh that was never laid is drawn with its grain up y, as before. Real prop and disguise share both. Nothing is random.
extends RefCounted

const FS = preload("res://scripts/fine_shaders.gd")

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform float rough_base = 0.8;
uniform float old = 0.0;  // 1: a house's timbers, hewn, dried out and weathered (UV, UV2.x: half the board, across, through, along). 0: a prop's wood
varying vec3 g;           // x across the board, y along it, z through it (metres)
varying flat float bd;    // which board (flat: the dice below must not see it rounded differently from pixel to pixel)
NOISE
void vertex() {
	bool laid = CUSTOM1.w > 0.5;
	g = laid ? CUSTOM1.xyz : VERTEX;
	bd = laid ? (CUSTOM1.w - 1.0) * 57.0 : 3.7;
}
// how much of a pattern of frequency f (per metre) can be seen when a pixel is w metres
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
void fragment() {
	vec3 gx = dFdx(g);
	vec3 gy = dFdy(g);
	vec3 fn = cross(gx, gy);                                   // the way this face looks, in the board's own terms
	float endg = smoothstep(0.75, 0.92, abs(fn.y) / (length(fn) + 1e-12));
	vec2 fw = abs(gx.xz) + abs(gy.xz);
	float wc = max(fw.x, fw.y) + 1e-6;                         // a pixel's width across the grain
	// the heart of the trunk runs beside the board, not quite along it: the rings come up through its face in arches
	float off = (h3(vec3(bd, 1.0, 1.0)) - 0.5) * 0.2;
	float deep = 0.016 + 0.05 * h3(vec3(bd, 5.0, 2.0)) + 0.08 * (n3(vec3(g.y * 1.6, bd, 3.0)) - 0.35) * (1.0 - endg);
	vec2 q = vec2(g.x - off + 0.014 * (n3(vec3(g.y * 3.1, g.x * 13.0, bd + g.z * 5.0)) - 0.5), g.z + deep);
	// here and there a branch grew out of it: a knot, the grain running round it
	float cell = floor(g.y / 0.62 + h3(vec3(bd, 6.0, 1.0)));
	vec2 kn = vec2((h3(vec3(cell, bd, 9.0)) - 0.5) * 0.07, (cell + 0.25 + 0.5 * h3(vec3(cell, bd, 4.0)) - h3(vec3(bd, 6.0, 1.0))) * 0.62);
	float kd = length((g.xy - kn) * vec2(1.0, 0.62));
	float knot = step(0.72, h3(vec3(cell, bd, 6.0))) * (1.0 - endg) * step(0.045, abs(off) + deep);
	float rr = length(q) + knot * 0.03 * exp(-kd * 40.0);
	float years = rr * 112.0 + bd;
	years += 1.7 * n3(vec3(years * 0.4, bd, 4.0));             // (fat years and lean ones)
	float yw = fwidth(rr) * 130.0;
	float yr = fract(years);
	float late = smoothstep(0.1, 0.8, yr) * (1.0 - smoothstep(0.86, 1.0, yr));
	late = mix(0.42, late, 1.0 - smoothstep(0.3, 0.95, yw));   // (years closer than a pixel melt into their own shade)
	float fib = mix(0.5, n3(vec3(g.x * 420.0, g.y * 7.0, g.z * 420.0 + bd)), seen(420.0, wc));
	float str = n3(vec3(g.x * 95.0, g.y * 2.6, g.z * 95.0 + bd));
	float por = smoothstep(0.66, 0.8, n3(vec3(g.x * 700.0, g.y * 26.0, g.z * 700.0 + bd))) * seen(700.0, wc) * (0.35 + 0.65 * late) * (1.0 - endg);
	float big = n3(vec3(g.x * 6.0, g.y * 2.1, g.z * 6.0 + bd * 1.3));
	float tone = h3(vec3(bd, 11.0, 5.0)) - 0.5;
	vec3 col = COLOR.rgb;
	col *= 0.95 + 0.14 * (big - 0.5) + 0.1 * tone + 0.11 * (fib - 0.5) + 0.12 * (str - 0.5);
	col = mix(col, col * vec3(0.7, 0.58, 0.47), 0.1 + 0.34 * late);
	col *= 1.0 - 0.28 * por;
	col = mix(col, col * vec3(0.46, 0.34, 0.27), knot * smoothstep(0.02, 0.007, kd + 0.004 * fib));
	col = mix(col, col * vec3(0.72, 0.65, 0.58), endg * 0.85);
	float e = 1.0 - COLOR.a;
	float nz = n3(g * vec3(60.0, 23.0, 60.0) + bd) * 0.6 + n3(g * 130.0 + bd) * 0.4;
	float rub = smoothstep(0.55, 1.0, e * 0.95 + (nz - 0.5) * 0.7) * step(0.02, e);
	col = mix(col, min(COLOR.rgb * vec3(1.2, 1.22, 1.22) + 0.045, vec3(1.0)) * (0.88 + 0.2 * fib), rub * 0.6);
	float hewn = 0.0;
	float split = 0.0;
	if (old > 0.0) {
		vec3 in3 = vec3(UV.x, UV2.x, UV.y) - abs(g);
		float edge = max(min(in3.x, in3.y), min(max(in3.x, in3.y), in3.z));       // (the middle one of the three: how far to the nearest arris)
		float a = mix(g.x, g.z, step(abs(fn.z), abs(fn.x)));                       // across this face, whichever it is
		float side = step(abs(fn.z), abs(fn.x)) * 31.0;
		// streaks that carry across a street, and the gray that weather leaves
		float st1 = n3(vec3(a * 19.0, g.y * 0.8, bd + side));
		float st2 = n3(vec3(a * 48.0, g.y * 1.7, bd + side + 9.0));
		col *= mix(0.8 + 0.27 * st1 + 0.16 * (st2 - 0.5), 1.0, endg);
		float gray = smoothstep(0.35, 0.8, n3(vec3(a * 9.0, g.y * 1.1, bd + 5.0))) * 0.42;
		col = mix(col, vec3(dot(col, vec3(0.35, 0.5, 0.15))) * vec3(1.06, 1.02, 0.96), gray);
		// drying checks: lens-shaped splits running with the grain, in lanes 4.5 cm apart
		float ln = a / 0.045 + bd * 3.0 + side;
		float lane = floor(ln);
		float cut = g.y / 0.7 + h3(vec3(lane, bd, 8.0));
		float has = h3(vec3(lane, floor(cut), bd + 2.0));
		float t = (fract(cut) - 0.5) / (0.16 + 0.3 * h3(vec3(lane, floor(cut), bd + 4.0)));
		float lx = (fract(ln) - 0.5) * 0.045 + (n3(vec3(g.y * 7.0, lane, bd)) - 0.5) * 0.013;
		float w = 0.0021 * max(1.0 - t * t, 0.0) * step(0.52, has);
		split = (1.0 - smoothstep(w, w + max(wc, 0.0007), abs(lx))) * min(1.0, w * 2.5 / wc) * step(0.0001, w);
		// and from the heart out across a sawn end
		float turn = atan(q.y, q.x) * 1.432 + n3(vec3(length(q) * 60.0, bd, 1.0)) * 0.5;
		float ray = abs(fract(turn) - 0.5) * length(q) * 0.7;
		float open = 0.0016 * step(0.45, h3(vec3(floor(turn), bd, 3.0)));
		split = mix(split, (1.0 - smoothstep(open, open + max(wc, 0.0006), ray)) * step(0.0001, open), endg);
		col *= 1.15 - 0.82 * split;   // (the streaks and the gray take that much: it stays the color it was given)
		// ends drink water: darker toward them; arrises worn round and pale
		col *= 1.0 - 0.2 * smoothstep(0.16, 0.0, in3.y) * (1.0 - endg);
		float worn = smoothstep(0.02, 0.0, edge + (nz - 0.42) * 0.03);
		col = mix(col, min(COLOR.rgb * vec3(1.26, 1.24, 1.2) + 0.03, vec3(1.0)) * (0.86 + 0.24 * fib), worn * 0.6);
		// the adze's shallow scallops along it
		hewn = (n3(vec3(a * 8.0, g.y * 6.5 + a * 3.0, bd + side)) * 0.0034 + n3(vec3(a * 21.0, g.y * 2.0, bd + side)) * 0.0011) * (1.0 - smoothstep(0.02, 0.06, wc));
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = clamp(rough_base + 0.08 * (big - 0.5) + 0.1 * por - 0.06 * late + 0.06 * rub, 0.05, 1.0);
	SPECULAR = 0.35;
	float hh = (late * 0.00016 - por * 0.00022 + str * 0.00022) * seen(190.0, wc) + fib * 0.00006 + hewn - 0.0016 * split * seen(190.0, wc);
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 slope = sign(det) * (dFdx(hh) * r1 + dFdy(hh) * r2);
	slope *= min(1.0, abs(det) * 0.6 / max(length(slope), 1e-14));   // (never steeper than a dent can be: no black dots)
	NORMAL = normalize(abs(det) * NORMAL - slope + NORMAL * 1e-14);
}
"""

static var _shader: Shader
static var _mats := {}


static func material(rough := 0.8) -> ShaderMaterial:
	if not _mats.has(rough):
		_mats[rough] = _new(rough)
	return _mats[rough]


static func _new(rough: float) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(SHADER.replace("NOISE", FS.NOISE))
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("rough_base", rough)
	m.set_meta("vc", true)   # (a burning one keeps its color: effects.gd _dissolve_mat)
	return m


# The same wood as a house's old timbers (`old` in the shader): for boards that say how big they are (cloud_house_skin.gd plank()). Whoever asks keeps it.
static func timbers(rough := 0.84) -> ShaderMaterial:
	var m := _new(rough)
	m.set_shader_parameter("old", 1.0)
	return m


# The same mesh, every corner told its place in its own board. (Its first surface is the wood: one bucket, one mesh.)
static func lay(mesh: ArrayMesh) -> ArrayMesh:
	if mesh == null or mesh.get_surface_count() == 0:
		return mesh
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		idx = arr[Mesh.ARRAY_INDEX]
	var nv := v.size()
	if idx.is_empty():
		idx.resize(nv)
		for i in nv:
			idx[i] = i
	# corners in one place are one corner; triangles that share one are one board
	var at := {}
	var of := PackedInt32Array()
	of.resize(nv)
	var up := PackedInt32Array()
	for i in nv:
		var key := Vector3i((v[i] * 4000.0 + Vector3.ONE * 0.137).round())   # (a quarter millimetre; the odd bit keeps round numbers off the fence)
		var j: int = at.get(key, -1)
		if j < 0:
			j = up.size()
			at[key] = j
			up.append(j)
		of[i] = j
	for t in range(0, idx.size(), 3):
		var a := _root(up, of[idx[t]])
		for j: int in [1, 2]:
			var b := _root(up, of[idx[t + j]])
			if b != a:
				up[b] = a
	# each board's middle, and how its surface is spread round it
	var sums := {}
	for t in range(0, idx.size(), 3):
		var p0 := v[idx[t]]
		var p1 := v[idx[t + 1]]
		var p2 := v[idx[t + 2]]
		var w := (p1 - p0).cross(p2 - p0).length()
		var r := _root(up, of[idx[t]])
		if not sums.has(r):
			sums[r] = [0.0, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		var s: Array = sums[r]
		var c := (p0 + p1 + p2) / 3.0
		s[0] += w
		s[1] += c * w
		for m: Vector3 in [(p0 + p1) * 0.5, (p1 + p2) * 0.5, (p2 + p0) * 0.5]:   # (exact for what is square to second order)
			s[2] += Vector3(m.x * m.x, m.y * m.y, m.z * m.z) * w / 3.0
			s[3] += Vector3(m.x * m.y, m.y * m.z, m.z * m.x) * w / 3.0
	var frames := {}
	for r: int in sums:
		var s: Array = sums[r]
		var w := maxf(s[0], 1e-12)
		var c: Vector3 = s[1] / w
		var d: Vector3 = (s[2] as Vector3) / w - c * c
		var o: Vector3 = (s[3] as Vector3) / w - Vector3(c.x * c.y, c.y * c.z, c.z * c.x)
		var q := c * 7.13   # (its own number, from where it is: the same on every computer)
		frames[r] = [_axes(d, o), c, 1.0 + fposmod(roundf(q.x * 100.0) * 0.137 + roundf(q.y * 100.0) * 0.291 + roundf(q.z * 100.0) * 0.419 + d.length() * 3.0, 0.98)]
	var custom := PackedFloat32Array()
	custom.resize(nv * 4)
	for i in nv:
		var f: Array = frames.get(_root(up, of[i]), [Basis(), Vector3.ZERO, 1.0])
		var p := (v[i] - (f[1] as Vector3)) * (f[0] as Basis)
		custom[i * 4] = p.x
		custom[i * 4 + 1] = p.y
		custom[i * 4 + 2] = p.z
		custom[i * 4 + 3] = f[2]
	arr[Mesh.ARRAY_CUSTOM1] = custom
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	return out


# A sawn board, full size s, its middle at c, its edges eased by b and (alpha 0) rubbed pale there. Faces nobody sees can be left
# out: hide = 1 +x, 2 -x, 4 +y, 8 -y, 16 +z, 32 -z (in the board's own directions); beside one the edge stays square. rub: a border that
# wide on every face lets the wear creep in from the edges (0: none). Each face lies in one plane, for CP._end(st, false).
static func board(st: SurfaceTool, c: Vector3, s: Vector3, b: float, col: Color, bas := Basis(), hide := 0, rub := 0.0) -> void:
	var h := s * 0.5
	b = minf(b, minf(h.x, minf(h.y, h.z)) * 0.8)
	var seen := func(n: int, sg: float) -> bool: return (hide >> (n * 2 + (0 if sg > 0.0 else 1))) & 1 == 0
	# how far a face or an edge reaches along axis n toward sg
	var reach := func(n: int, sg: float) -> float: return sg * (h[n] - (b if seen.call(n, sg) else 0.0))
	var put := func(q: Array, out: Vector3) -> void:   # [[place, alpha], ...]
		for t: Array in ([[0, 1, 2], [0, 2, 3]] if q.size() == 4 else [[0, 1, 2]]):
			var p0: Vector3 = q[t[0]][0]
			var turned := ((q[t[1]][0] as Vector3) - p0).cross((q[t[2]][0] as Vector3) - p0).dot(out) > 0.0
			for j: int in ([t[0], t[2], t[1]] if turned else t):
				st.set_color(Color(col.r, col.g, col.b, q[j][1]))
				st.add_vertex(c + bas * (q[j][0] as Vector3))
	for n in 3:
		var i := (n + 1) % 3
		var j := (n + 2) % 3
		for sg: float in [-1.0, 1.0]:
			if not seen.call(n, sg):
				continue
			var out := Vector3.ZERO
			out[n] = sg
			var x0: float = reach.call(i, -1.0)
			var x1: float = reach.call(i, 1.0)
			var y0: float = reach.call(j, -1.0)
			var y1: float = reach.call(j, 1.0)
			var at := func(x: float, y: float, a: float) -> Array:
				var p := Vector3.ZERO
				p[n] = sg * h[n]
				p[i] = x
				p[j] = y
				return [p, a]
			var rx := minf(rub, (x1 - x0) * 0.3)
			var ry := minf(rub, (y1 - y0) * 0.3)
			if rub <= 0.0:
				put.call([at.call(x0, y0, 1.0), at.call(x1, y0, 1.0), at.call(x1, y1, 1.0), at.call(x0, y1, 1.0)], out)
				continue
			var o := [at.call(x0, y0, 0.15), at.call(x1, y0, 0.15), at.call(x1, y1, 0.15), at.call(x0, y1, 0.15)]
			var m := [at.call(x0 + rx, y0 + ry, 1.0), at.call(x1 - rx, y0 + ry, 1.0), at.call(x1 - rx, y1 - ry, 1.0), at.call(x0 + rx, y1 - ry, 1.0)]
			put.call(m, out)
			for e in 4:
				put.call([o[e], o[(e + 1) % 4], m[(e + 1) % 4], m[e]], out)
	for m in 3:   # (the eased edges that run along axis m)
		var i := (m + 1) % 3
		var j := (m + 2) % 3
		for si: float in [-1.0, 1.0]:
			for sj: float in [-1.0, 1.0]:
				if not (seen.call(i, si) and seen.call(j, sj)):
					continue
				var q := []
				for e: Array in [[0.0, b, -1.0], [0.0, b, 1.0], [b, 0.0, 1.0], [b, 0.0, -1.0]]:
					var p := Vector3.ZERO
					p[i] = si * (h[i] - e[0])
					p[j] = sj * (h[j] - e[1])
					p[m] = reach.call(m, e[2])
					q.append([p, 0.0])
				var out := Vector3.ZERO
				out[i] = si
				out[j] = sj
				put.call(q, out)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				if seen.call(0, sx) and seen.call(1, sy) and seen.call(2, sz):
					var q := []
					for n in 3:
						var p := h - Vector3.ONE * b
						p[n] = h[n]
						q.append([p * Vector3(sx, sy, sz), 0.0])
					put.call(q, Vector3(sx, sy, sz))


# Boards side by side along x, filling w x d, t thick: kitchen_parts.gd's boards(), the same places and tones, with worn edges.
static func boards(st: SurfaceTool, c: Vector3, w: float, t: float, d: float, n: int, col: Color, bas := Basis(), seed := 0, hide := 0, b := 0.004, rub := 0.012) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + seed
	var bw := w / n
	for i in n:
		var shade := col.darkened(rng.randf_range(0.0, 0.12)).lightened(rng.randf_range(0.0, 0.05))
		board(st, c + bas * Vector3(-w * 0.5 + bw * (i + 0.5), 0.0, 0.0), Vector3(bw - 0.012, t, d), b, shade, bas, hide, rub)


static func _root(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		i = up[i]
	return i


# x across a board, y along it, z through it, from the spread of its surface (squares d, products o: xy, yz, zx).
static func _axes(d: Vector3, o: Vector3) -> Basis:
	var a := [[d.x, o.x, o.z], [o.x, d.y, o.y], [o.z, o.y, d.z]]
	var e := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for sweep in 12:   # (Jacobi: turn away the products, two axes at a time)
		var big := 0.0
		for pq: Array in [[0, 1], [1, 2], [0, 2]]:
			var p: int = pq[0]
			var q: int = pq[1]
			var x: float = a[p][q]
			big = maxf(big, absf(x))
			if absf(x) < 1e-12:
				continue
			var th: float = (a[q][q] - a[p][p]) / (2.0 * x)
			var t := (1.0 if th >= 0.0 else -1.0) / (absf(th) + sqrt(th * th + 1.0))
			var c := 1.0 / sqrt(t * t + 1.0)
			var s := t * c
			for i in 3:
				var ip: float = a[i][p]
				var iq: float = a[i][q]
				a[i][p] = c * ip - s * iq
				a[i][q] = s * ip + c * iq
			for i in 3:
				var pi_: float = a[p][i]
				var qi: float = a[q][i]
				a[p][i] = c * pi_ - s * qi
				a[q][i] = s * pi_ + c * qi
			var ep: Vector3 = e[p]
			var eq: Vector3 = e[q]
			e[p] = ep * c - eq * s
			e[q] = ep * s + eq * c
		if big < 1e-11:
			break
	var order := [0, 1, 2]
	order.sort_custom(func(i: int, j: int) -> bool: return a[i][i] > a[j][j])
	var l0 := sqrt(maxf(a[order[0]][order[0]], 0.0))
	var l1 := sqrt(maxf(a[order[1]][order[1]], 0.0))
	var l2 := sqrt(maxf(a[order[2]][order[2]], 0.0))
	var along: Vector3 = e[order[0]]
	var thin: Vector3 = e[order[2]]
	if l0 < l2 * 1.12:       # (a lump, as long as it is wide: up it, as before)
		return Basis()
	if l0 < l1 * 1.12:       # (square or round: along whichever of the piece's own ways lies flattest in it)
		var pick := Vector3.UP
		for w: Vector3 in [Vector3.BACK, Vector3.RIGHT]:
			if absf(thin.dot(w)) < absf(thin.dot(pick)) - 0.001:
				pick = w
		along = (pick - thin * thin.dot(pick)).normalized()
	elif l1 < l2 * 1.12:     # (a bar as thick as it is wide: which side is its face doesn't matter, but it must not be chance)
		var ref := Vector3.BACK if absf(along.z) < 0.9 else Vector3.UP
		thin = (ref - along * along.dot(ref)).normalized()
	for i in 3:              # (the same way round on every computer: whichever way it leans, count from the low side)
		if absf(along[i]) > 0.3:
			along *= signf(along[i])
			break
	for i in 3:
		if absf(thin[i]) > 0.3:
			thin *= signf(thin[i])
			break
	return Basis(along.cross(thin).normalized(), along, thin)
