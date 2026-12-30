# Demon tails (Sara, Dec 13: "All demons should have tails. Make them fit with the feel of the rest of the demon.").
# One builder for the demons that had none: each skin passes its own description (a TAIL dictionary, below) and gets
# its own tail from it: Krampus's shaggy brush, the Mummy's bandaged one, the Frost Demon's icy one, and so on. Every
# one hangs from the same four helper bones in a chain off the hips (Sway: last in Characters.HELPER_BONES), so it
# swishes as one supple whip, streams back and up as its demon runs and swings on as he stops; only one lower piece is
# worn at a time, so one chain serves them all. The tail rides the lower piece.
#
# A TAIL dictionary (model space at rest, tall_kit.gd: +Z the front, +X the left):
#   pts     the path's control points, from the tailbone out (a Catmull-Rom curve through them)
#   r       radius along it: [[t, r], ...] (t 0 root .. 1 tip; K.curve)
#   flat    the section's width / height (1 round; < 1 flattened side to side), or a table [[t, flat], ...] along it
#   sides, n   ring sides, samples along
#   col, col2, grad   colour at the root, toward the tip, and where the change runs ([from, to] along it)
#   under   the underside's colour (a belly stripe), or absent; top  the same along its top (moss, a crest)
#   part    how the shader draws the body (P_* below); glow  emission over the whole body (0..1, COLOR.a)
#   seg     [count, depth, glow, groove colour]: bulges in segments along it (vertebrae, plates, knuckles of root); the
#           grooves between them glow (and take that colour) if given
#   wrap    [turns, depth]: lapped bandage turns spiralling down it
#   spikes  [count, from, to, length, colour, part, glow]: cones along its top (ice, rock, armour)
#   locks   [count, from, to, length, colour, part]: shaggy locks all round it, lying back along it (fur)
#   fin     [from, to, height, colour, part, glow]: a membrane along its top
#   tip     [kind, size, colour, part, glow]: "spade" | "tuft" | "spike" | "flame" | "fluke" | "roots" | "end" (a loose
#           bandage end) | "" (none)
#   mat     a material of the skin's own (else the tail's own shader); split  where bones 2-4 take over
#   swish, stiff   the sway's size and quickness (1 = the default)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

# Part ids (CUSTOM0.w) the tail's own shader knows
const P_PLAIN := 0.0
const P_FUR := 1.0       # streaks along it, matte
const P_LINEN := 2.0     # lapped bands in a spiral, weave
const P_BONE := 3.0
const P_GLOSS := 4.0     # wet, glassy or lacquered
const P_METAL := 5.0
const P_ROUGH := 6.0     # stone, bark, crust
const P_FLAME := 7.0     # unlit-looking fire: its colour as glow, a soft core

static var _cache := {}


# The tail on the skeleton (have: the helper bones are there, from Sway.ensure_bones before the first K.put).
static func put(sk: Skeleton3D, node_name: String, spec: Dictionary, have: bool) -> MeshInstance3D:
	# (the colour in the key too: a skin may pass its own skin colour for the tail)
	var key := node_name + "|" + str(spec.get("col", ""))
	var mesh := mesh_of(key, spec)
	var mat: Material = spec["mat"] if spec.has("mat") else material(float(spec.get("glow_k", 1.6)), spec.get("seg", []))
	var mi := K.put(sk, node_name, Sway.remapped(mesh, sk, have), mat)
	if have and sk.get_node_or_null("DemonTailSway") == null:
		var s := Sway.new()
		s.name = "DemonTailSway"
		s.pivots = pivots(key, spec)
		s.swish = float(spec.get("swish", 1.0))
		s.stiff = float(spec.get("stiff", 1.0))
		sk.add_child(s)
	return mi


static func _path(key: String, spec: Dictionary) -> Array:
	if not _cache.has("path:" + key):
		# (evenly spaced along its length, at least 7 samples a segment so each groove lands on a ring)
		var n := int(spec.get("n", 44))
		var seg: Array = spec.get("seg", [])
		if not seg.is_empty():
			n = maxi(n, int(seg[0]) * 7)
		var dense := K.spline(spec["pts"], n * 6)
		var cum := [0.0]
		for i in range(1, dense.size()):
			cum.append(float(cum[i - 1]) + (dense[i] as Vector3).distance_to(dense[i - 1]))
		var acc: float = cum[-1]
		var path := []
		var along := []
		var k := 1
		for s in n + 1:
			var d := acc * s / n
			while k < dense.size() - 1 and float(cum[k]) < d:
				k += 1
			var f := clampf((d - float(cum[k - 1])) / maxf(float(cum[k]) - float(cum[k - 1]), 1e-9), 0.0, 1.0)
			path.append((dense[k - 1] as Vector3).lerp(dense[k], f))
			along.append(float(s) / n)
		_cache["path:" + key] = [path, along, acc]
	return _cache["path:" + key]


static func _split(spec: Dictionary) -> Array:
	return spec.get("split", [0.2, 0.43, 0.67])


# The helper bones' pivots: the path at its root and where each later bone takes over.
static func pivots(key: String, spec: Dictionary) -> Array:
	var pa := _path(key, spec)
	var out := [pa[0][0]]
	for s in _split(spec):
		out.append(_at(pa, float(s))[0])
	return out


# [point, frame [side, up, tangent]] at t along (arc length).
static func _at(pa: Array, t: float) -> Array:
	var path: Array = pa[0]
	var along: Array = pa[1]
	var i := 1
	while i < along.size() - 1 and float(along[i]) < t:
		i += 1
	var a: float = along[i - 1]
	var b: float = along[i]
	var f := clampf((t - a) / maxf(b - a, 1e-6), 0.0, 1.0)
	var p: Vector3 = (path[i - 1] as Vector3).lerp(path[i], f)
	var tg: Vector3 = ((path[i] as Vector3) - (path[i - 1] as Vector3)).normalized()
	var fr: Array = K.frames(path, Vector3.UP)
	var up: Vector3 = (fr[i - 1][1] as Vector3).lerp(fr[i][1], f)
	up = (up - tg * up.dot(tg)).normalized()
	return [p, [tg.cross(up).normalized(), up, tg]]


static func _col(v, def := Color.WHITE) -> Color:
	if v is Color:
		return v
	if v is String:
		return Color(v)
	return def


static func _radius(spec: Dictionary, t: float) -> float:
	return K.curve(spec.get("r", [[0.0, 0.03], [1.0, 0.008]]), t)


static func mesh_of(key: String, spec: Dictionary) -> ArrayMesh:
	if _cache.has("mesh:" + key):
		return _cache["mesh:" + key]
	var b := K.Bag.new()
	b.use(["hips"])
	var pa := _path(key, spec)
	var path: Array = pa[0]
	var along: Array = pa[1]
	var cnt := path.size()
	var fr: Array = K.frames(path, Vector3.UP)
	var sides := int(spec.get("sides", 10))
	var flat_v = spec.get("flat", 1.0)
	var flat := float(flat_v) if not flat_v is Array else 1.0
	var col := _col(spec.get("col"), Color("#5a2020"))
	var col2 := _col(spec.get("col2", spec.get("col")), col)
	var grad: Array = spec.get("grad", [0.5, 1.0])
	var has_top := spec.has("top")
	var top := _col(spec.get("top"), col)
	var has_under := spec.has("under")
	var under := _col(spec.get("under"), col)
	var part := float(spec.get("part", P_PLAIN))
	var glow := float(spec.get("glow", 0.0))
	var seg: Array = spec.get("seg", [])
	var wrap: Array = spec.get("wrap", [])
	# the body: rings round the path (j 0 on its underside, so the UV seam is out of sight)
	b.group()
	var rings := []
	var cols := []
	var u2 := []
	for i in cnt:
		var t: float = along[i]
		var r := _radius(spec, t)
		var sg := 0.0
		if not seg.is_empty():
			var ph := fposmod(t * float(seg[0]), 1.0)
			sg = 0.5 - 0.5 * cos(TAU * ph)           # 0 in a groove, 1 mid-segment
			r *= 1.0 - float(seg[1]) * pow(1.0 - sg, 2.0)
		var ring := []
		var rc := []
		if flat_v is Array:
			flat = K.curve(flat_v, t)
		for j in sides:
			var an := TAU * j / sides - PI * 0.5
			var rr := r
			if not wrap.is_empty():
				# each turn of bandage laps over the next one down: a sawtooth in the radius along a spiral
				var w := fposmod(t * float(wrap[0]) + float(j) / sides, 1.0)
				rr *= 1.0 + float(wrap[1]) * (w - 0.5)
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(an) * flat + (fr[i][1] as Vector3) * sin(an)) * rr)
			var c := col.lerp(col2, smoothstep(float(grad[0]), float(grad[1]), t))
			if has_under:
				c = c.lerp(under, smoothstep(-0.2, -0.75, sin(an)))
			if has_top:
				c = c.lerp(top, smoothstep(0.8, 0.97, sin(an)))
			var gl := glow
			c.a = gl
			rc.append(c)
		rings.append(ring)
		cols.append(rc)
		# (UV2.y -1 marks the body, whose grooves the shader draws)
		u2.append(Vector2(t, -1.0 if seg.size() > 3 else 0.0))
	var base := b.v.size()
	b.paint(Color.WHITE, part)
	b.tube(rings, false, u2)
	# (the ring colours: tube paints one colour, so set each vertex's after it)
	for i in cnt:
		for j in sides:
			b.col[base + i * sides + j] = cols[i][j]
	# the root's end, closed (it is tucked against the body)
	_cap(b, rings[0], path[0], -(fr[0][2] as Vector3), Vector2(0.0, 0.0), cols[0][0])
	var sp: Array = spec.get("spikes", [])
	if not sp.is_empty():
		for k in int(sp[0]):
			var t := lerpf(float(sp[1]), float(sp[2]), (k + 0.5) / float(sp[0]))
			var a := _at(pa, t)
			var r := _radius(spec, t)
			var up: Vector3 = a[1][1]
			var tg: Vector3 = a[1][2]
			var h := float(sp[3]) * (0.75 + 0.5 * sin(PI * (k + 0.5) / float(sp[0])))
			var dir := (up * 0.85 - tg * 0.5).normalized()
			_cone(b, (a[0] as Vector3) + up * r * 0.6, dir, h, r * 0.55, 6, _col(sp[4]), float(sp[5]), float(sp[6]) if sp.size() > 6 else 0.0, t)
	var lk: Array = spec.get("locks", [])
	if not lk.is_empty():
		# shaggy locks all round it, each lying back along the tail (golden-angle spread, so no rows show)
		for k in int(lk[0]):
			var t := lerpf(float(lk[1]), float(lk[2]), (k + 0.5) / float(lk[0]))
			var a := _at(pa, t)
			var r := _radius(spec, t)
			var an := float(k) * 2.39996
			var rad: Vector3 = (a[1][0] as Vector3) * cos(an) * flat + (a[1][1] as Vector3) * sin(an)
			var dir: Vector3 = ((a[1][2] as Vector3) * 0.85 + rad * 0.45).normalized()
			_cone(b, (a[0] as Vector3) + rad * r * 0.75, dir, float(lk[3]) * (0.8 + 0.4 * fposmod(an * 1.7, 1.0)), r * 0.42, 5,
					_col(lk[4]), float(lk[5]), 0.0, t)
	var fin: Array = spec.get("fin", [])
	if not fin.is_empty():
		_fin(b, pa, spec, fin)
	var tip: Array = spec.get("tip", [])
	if not tip.is_empty() and str(tip[0]) != "":
		_tip(b, pa, spec, tip)
	var m := _commit(b, spec)
	_cache["mesh:" + key] = m
	return m


static func _cap(b, ring: Array, c: Vector3, out: Vector3, uv2: Vector2, col: Color) -> void:
	b.paint(col, b.cur_part)
	var m: int = b.add(c, Vector2(0.5, 0.5), uv2)
	var s: int = b.v.size()
	for p in ring:
		b.add(p, Vector2.ZERO, uv2)
	for j in ring.size():
		b.tri(m, s + j, s + (j + 1) % ring.size(), out)


# A cone from a base point along dir (sides round it), its own smoothing group.
static func _cone(b, at: Vector3, dir: Vector3, h: float, r: float, n: int, col: Color, part: float, glow: float, t: float) -> void:
	b.group()
	var c := col
	c.a = glow
	b.paint(c, part)
	var s := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var u := dir.cross(s).normalized()
	var r0 := []
	var r1 := []
	for j in n:
		var an := TAU * j / n
		r0.append(at - dir * r * 0.5 + (s * cos(an) + u * sin(an)) * r)
		r1.append(at + dir * h + (s * cos(an) + u * sin(an)) * r * 0.04)
	b.tube([r0, r1], true, [Vector2(t, 0.0), Vector2(t, 0.0)])


# A membrane along the tail's top (two-sided: a thin lens).
static func _fin(b, pa: Array, spec: Dictionary, fin: Array) -> void:
	b.group()
	var c := _col(fin[3])
	c.a = float(fin[5]) if fin.size() > 5 else 0.0
	b.paint(c, float(fin[4]))
	var n := 16
	var rows := []
	var u2 := []
	for k in n + 1:
		var t := lerpf(float(fin[0]), float(fin[1]), float(k) / n)
		var a := _at(pa, t)
		var r := _radius(spec, t)
		var up: Vector3 = a[1][1]
		var sd: Vector3 = a[1][0]
		var h := float(fin[2]) * sin(PI * float(k) / n) * (1.0 + 0.25 * sin(float(k) * 2.1))
		var p0: Vector3 = (a[0] as Vector3) + up * r * 0.7
		var th := 0.0025
		rows.append([p0 + sd * th * 2.0, p0 + up * h + sd * th, p0 + up * h - sd * th, p0 - sd * th * 2.0])
		u2.append(Vector2(t, 0.0))
	b.tube(rows, true, u2)


static func _tip(b, pa: Array, spec: Dictionary, tip: Array) -> void:
	var kind := str(tip[0])
	var size := float(tip[1])
	var c := _col(tip[2])
	var part := float(tip[3])
	var glow := float(tip[4]) if tip.size() > 4 else 0.0
	var a := _at(pa, 1.0)
	var p: Vector3 = a[0]
	var sd: Vector3 = a[1][0]
	var up: Vector3 = a[1][1]
	var tg: Vector3 = a[1][2]
	var r := _radius(spec, 1.0)
	c.a = glow
	match kind:
		"spade":
			# a flat heart-shaped arrowhead: two rounded barbs, then straight to a point (Karen's)
			b.group()
			b.paint(c, part)
			var n := 16
			var rings := []
			var u2 := []
			for s in n + 1:
				var t := float(s) / n
				var w := 0.006 + 0.032 * sin(PI * clampf(t / 0.42, 0.0, 1.0) * 0.5) * (1.0 - smoothstep(0.3, 1.0, t))
				w = maxf(w * (1.0 - pow(smoothstep(0.55, 1.0, t), 0.8)), 0.0005)
				w += 0.008 * exp(-pow((t - 0.28) / 0.12, 2.0))
				var th := (0.0062 * (1.0 - 0.75 * t) + 0.0008) * size
				var ring := []
				for j in 10:
					var an := TAU * j / 10
					ring.append(p + tg * (-0.006 + 0.075 * size * t) + up * cos(an) * th + sd * sin(an) * w * size)
				rings.append(ring)
				u2.append(Vector2(1.0, 0.0))
			b.tube(rings, true, u2)
		"tuft", "flame":
			# locks fanned round the tip, each a curved cone swept back along the tail (a flame: fewer, wider, flatter)
			var cnt := 9 if kind == "tuft" else 5
			var rng := RandomNumberGenerator.new()
			rng.seed = 7151 + int(size * 1000.0)
			for k in cnt:
				b.group()
				b.paint(c, part)
				var an := TAU * k / cnt + rng.randf_range(-0.3, 0.3)
				var rad := sd * cos(an) + up * sin(an)
				var ln := size * rng.randf_range(0.75, 1.15) * (1.15 if k == 0 else 1.0)
				var root := p - tg * size * 0.35 + rad * r * 0.6
				var pts := []
				for s in 7:
					var t := float(s) / 6.0
					pts.append(root + tg * ln * t + rad * ln * (0.22 * sin(PI * t * 0.9)) + up * ln * 0.12 * t * t)
				var rings := []
				var u2 := []
				var lf: Array = K.frames(pts, rad)
				for s in pts.size():
					var t := float(s) / (pts.size() - 1)
					var w := (r * 1.3 + size * 0.05) * (1.0 - pow(t, 1.4)) + 0.0006
					var ring := []
					for j in 5:
						var aa := TAU * j / 5
						var fl := 0.45 if kind == "flame" else 1.0
						ring.append((pts[s] as Vector3) + ((lf[s][0] as Vector3) * cos(aa) + (lf[s][1] as Vector3) * sin(aa) * fl) * w)
					rings.append(ring)
					u2.append(Vector2(1.0, t))
				b.tube(rings, true, u2)
		"spike":
			_cone(b, p - tg * r * 0.3, tg, size, r * 1.25, 7, c, part, glow, 1.0)
		"fluke", "split":
			# a fish's tail fin: two lobes fanning up and down from the tip, thin (split: fanning out to the sides, flat)
			b.group()
			b.paint(c, part)
			if kind == "split":
				var sw := up
				up = sd
				sd = sw
			for lobe: float in [1.0, -1.0]:
				var rows := []
				var u2 := []
				for s in 9:
					var t := float(s) / 8.0
					var q := p + tg * size * (0.1 + 0.9 * t) * (0.65 + 0.35 * absf(sin(PI * t)))
					var spread := up * lobe * size * 0.8 * t * (1.0 - 0.35 * t * t)
					var th := 0.0022 if kind == "fluke" else size * 0.09 * (1.0 - 0.7 * t) + 0.002
					rows.append([q + sd * th, q + spread + sd * th * 0.5, q + spread - sd * th * 0.5, q - sd * th])
					u2.append(Vector2(1.0, t))
				b.tube(rows, true, u2)
		"roots":
			# the tail splits into rootlets, each curling its own way
			var rng := RandomNumberGenerator.new()
			rng.seed = 9031
			for k in 4:
				b.group()
				b.paint(c, part)
				var an := TAU * k / 4 + 0.4
				var rad := sd * cos(an) + up * sin(an)
				var pts := []
				var ln := size * rng.randf_range(0.7, 1.1)
				for s in 6:
					var t := float(s) / 5.0
					pts.append(p - tg * r + tg * ln * t + rad * ln * 0.35 * t + rad.cross(tg) * ln * 0.15 * t * t)
				var rings := []
				var u2 := []
				var lf: Array = K.frames(pts, rad)
				for s in pts.size():
					var t := float(s) / (pts.size() - 1)
					var w := r * 0.7 * (1.0 - 0.9 * t) + 0.0008
					var ring := []
					for j in 5:
						var aa := TAU * j / 5
						ring.append((pts[s] as Vector3) + ((lf[s][0] as Vector3) * cos(aa) + (lf[s][1] as Vector3) * sin(aa)) * w)
					rings.append(ring)
					u2.append(Vector2(1.0, t))
				b.tube(rings, true, u2)
		"end":
			# a loose end of bandage hanging off the tip: a flat strip, a little twisted, its end cut on the slant
			b.group()
			b.paint(c, part)
			var rows := []
			var u2 := []
			var n := 8
			for s in n + 1:
				var t := float(s) / n
				var q := p - tg * r * 0.5 + tg * size * 0.55 * t - up * size * 0.75 * t * t + sd * size * 0.1 * sin(PI * t)
				var tw := t * 0.9
				var wd := (sd * cos(tw) + tg * sin(tw) * 0.3).normalized() * r * 0.95 * (1.0 - 0.25 * t)
				var nn := up * 0.0018
				rows.append([q - wd + nn, q + wd + nn + (tg * size * 0.04 if s == n else Vector3.ZERO), q + wd - nn, q - wd - nn])
				u2.append(Vector2(1.0, t))
			b.tube(rows, true, u2)
		_:
			# a plain rounded end
			var ring := []
			for j in 8:
				var an := TAU * j / 8
				ring.append(p + (sd * cos(an) + up * sin(an)) * r)
			b.group()
			b.paint(c, part)
			_cap(b, ring, p + tg * r, tg, Vector2(1.0, 0.0), c)


# The Bag's commit, then each vertex's weights from how far along the tail it is (UV2.x).
static func _commit(b, spec: Dictionary) -> ArrayMesh:
	var mesh: ArrayMesh = b.commit()
	var arr := mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var u2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var sp := _split(spec)
	for i in u2.size():
		var t := u2[i].x
		var ks := []
		for s in sp:
			ks.append(smoothstep(float(s) - 0.07, float(s) + 0.07, t))
		var ws := [1.0 - ks[0], ks[0] - ks[1], ks[1] - ks[2], ks[2]]
		var k := 0
		for q in 4:
			bones[i * 4 + q] = 0
			weights[i * 4 + q] = 0.0
		for q in 4:
			if float(ws[q]) > 0.001:
				bones[i * 4 + k] = K.bone_index(Sway.BONES[q][2])
				weights[i * 4 + k] = ws[q]
				k += 1
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# The tail's own shader: colours from the vertex (as seen, made linear here), detail by part from the rest position
# (integer-hash value noise), a little glow from COLOR.a (steady: nothing pulses or flickers).
# seg [count, depth, glow, groove colour]: the grooves between the segments drawn as thin glowing seams (crisp at any
# distance, which vertex colours along the rings are not).
static func material(glow_k := 1.6, seg := []) -> ShaderMaterial:
	var params := {"glow_k": glow_k}
	if seg.size() > 3:
		var gc := _col(seg[3])
		params["seg_n"] = float(seg[0])
		params["seg_glow"] = float(seg[2])
		params["seg_col"] = Vector3(gc.r, gc.g, gc.b)   # (as seen: a Vector3 arrives as it is, made linear in the shader)
	return K.material("demon_tail", SHADER, params)


const SHADER := """
shader_type spatial;
render_mode cull_back;
uniform float glow_k = 1.6;
uniform float seg_n = 0.0;
uniform float seg_glow = 0.0;
uniform vec3 seg_col = vec3(1.0, 0.4, 0.1);
varying vec3 rp;
varying float part;

uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float h3(vec3 p) { return float(hu(uvec3(ivec3(floor(p)) + 32768))) / 4294967295.0; }
float vn(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
}

void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float n = vn(rp * 90.0) * 0.6 + vn(rp * 260.0) * 0.4;
	float r = 0.7;
	float met = 0.0;
	float spec = 0.4;
	float e = COLOR.a;
	int p = int(part + 0.5);
	if (p == 1) {
		// fur: streaks running along the tail, clumps
		float s = vn(vec3(UV.x * 34.0, UV2.x * 7.0 + UV2.y * 3.0, 0.5)) * 0.65 + vn(vec3(UV.x * 90.0, UV2.x * 18.0, 2.0)) * 0.35;
		c *= 0.62 + 0.6 * s;
		r = 0.92;
		spec = 0.2;
	} else if (p == 2) {
		// linen: each lapped band's lower edge in shadow, the weave, tea stains
		float bnd = fract(UV.x + UV2.x * 9.0);
		c *= mix(0.42, 1.0, smoothstep(0.0, 0.25, bnd)) * (0.9 + 0.14 * vn(vec3(UV.x * 140.0, UV2.x * 420.0, 1.0)));
		c *= 0.85 + 0.15 * vn(rp * 30.0);
		r = 0.95;
		spec = 0.15;
	} else if (p == 3) {
		c *= 0.82 + 0.26 * n;
		r = 0.55;
	} else if (p == 4) {
		c *= 0.9 + 0.2 * n;
		r = 0.14;
		spec = 0.75;
	} else if (p == 5) {
		c *= 0.8 + 0.3 * n;
		met = 0.65;
		r = 0.32 + 0.2 * n;
	} else if (p == 6) {
		c *= 0.62 + 0.55 * n;
		r = 0.95;
		spec = 0.25;
	} else if (p == 7) {
		// fire: brighter toward the middle of each tongue, no flicker
		e = max(e, 0.55 + 0.25 * n);
		r = 1.0;
		spec = 0.0;
	} else {
		c *= 0.88 + 0.24 * n;
	}
	SPECULAR = spec;
	if (seg_n > 0.0 && UV2.y < -0.5) {
		// a seam between two segments: a thin hot line, wavering a little round the tail (a crack, not a stripe)
		float ph = UV2.x * seg_n + 0.06 * sin(UV.x * 12.566);
		float d = abs(fract(ph + 0.5) - 0.5);
		float g = 1.0 - smoothstep(0.025, 0.075, d);
		vec3 sc = pow(seg_col, vec3(2.2));
		c = mix(c, sc, g);
		e = max(e, g * seg_glow);
		r = mix(r, 0.9, g);
		met = mix(met, 0.0, g);
	}
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = met;
	EMISSION = c * e * glow_k;
}
"""


# What swings: the tail, on four helper bones in a chain off the hips (each at rest exactly on the hips, so without
# Sway the tail just follows them). Every frame, after the animation and the crouch, Sway turns each about its pivot (the
# skin's own, kept in `pivots`): a lazy swish that runs down the tail (each bone a beat behind the one above), a damped
# spring pushed by its demon's motion (it trails as he sets off, streams back and up as he runs, swings on as he
# stops), lifted off the floor in a crouch, never in through the legs (its ranges).
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, yaw range, pitch range, stiffness, damping, swish
	#  amplitude (radians), phase lag]
	const BONES := [
		["dtail.0", "hips", "kneeIK.l", Vector2(-0.35, 0.35), Vector2(-0.15, 0.7), 34.0, 5.0, 0.1, 0.0],
		["dtail.1", "dtail.0", "kneeIK.r", Vector2(-0.5, 0.5), Vector2(-0.3, 0.55), 26.0, 3.8, 0.15, 1.1],
		["dtail.2", "dtail.1", "elbowIK.l", Vector2(-0.55, 0.55), Vector2(-0.35, 0.5), 20.0, 3.0, 0.2, 2.2],
		["dtail.3", "dtail.2", "elbowIK.r", Vector2(-0.6, 0.6), Vector2(-0.4, 0.5), 16.0, 2.6, 0.26, 3.3],
	]

	var pivots := []          # model space at rest, one a bone (the skin's: DemonTail.pivots)
	var swish := 1.0
	var stiff := 1.0
	var _b := []
	var _th := []
	var _om := []
	var _last := Vector3.ZERO
	var _vel := Vector3.ZERO
	var _acc := Vector3.ZERO
	var _t := 0.0
	var _ph := 0.0
	var _known := false
	var _ordered := false

	# Adds the helper bones (once; false if the skin was made already without them: the tail then follows the hips).
	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0][0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		if sk.find_bone("hips") < 0:
			return false
		for e in BONES:
			var i := sk.add_bone(e[0])
			sk.set_bone_parent(i, sk.find_bone(e[1]))
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	# A mesh with its stand-in bones swapped for the helper bones (or for the hips).
	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, have: bool) -> ArrayMesh:
		var key := "sway" if have else "plain"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for e in BONES:
			swap[K.bone_index(e[2])] = sk.find_bone(e[0]) if have else K.bone_index("hips")
		var arr := mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		for i in bones.size():
			if swap.has(bones[i]):
				bones[i] = swap[bones[i]]
		arr[Mesh.ARRAY_BONES] = bones
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mesh.set_meta(key, out)
		return out

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null or pivots.size() < BONES.size():
			return
		if not _ordered:
			# (after the crouch and anything else that bends him: the rig adds those after the body is built)
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			for i in BONES.size():
				var e: Array = BONES[i]
				var bi := sk.find_bone(e[0])
				var pi := sk.find_bone(e[1])
				if bi < 0 or pi < 0:
					return
				_b.append([bi, sk.get_bone_global_rest(pi).affine_inverse() * (pivots[i] as Vector3)])
				_th.append(Vector2.ZERO)
				_om.append(Vector2.ZERO)
			_ph = float(get_instance_id() % 1000) * 0.37
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var g := sk.global_transform
		var gb := g.basis.orthonormalized()
		var hips := sk.find_bone("hips")
		var hp := sk.get_bone_global_pose(hips)
		var turn := (hp.basis * sk.get_bone_global_rest(hips).basis.inverse()).orthonormalized()
		var at := g * hp.origin
		var vl := Vector3.ZERO
		var al := Vector3.ZERO
		if _known and dt > 0.0:
			var v := (at - _last) / dt
			var nv := _vel.lerp(v, 1.0 - exp(-dt * 6.0))
			_acc = _acc.lerp((nv - _vel) / dt, 1.0 - exp(-dt * 6.0))
			_vel = nv
			vl = turn.inverse() * (gb.inverse() * _vel)
			al = turn.inverse() * (gb.inverse() * _acc)
			if not vl.is_finite() or vl.length() > 40.0:
				vl = Vector3.ZERO
			if not al.is_finite() or al.length() > 80.0:
				al = Vector3.ZERO
		_last = at
		var speed := Vector2(vl.x, vl.z).length() / maxf(g.basis.get_scale().x, 0.01)
		var run := clampf(speed / 7.0, 0.0, 1.0)
		# (the hips' pitch: bent forward in a crouch the tail lifts so it stays off the floor)
		var bend := clampf(-(turn * Vector3.UP).z, -1.0, 1.0)
		for i in BONES.size():
			var e: Array = BONES[i]
			var bi: int = _b[i][0]
			var piv: Vector3 = _b[i][1]
			var sw := float(e[7]) * swish * (1.0 - 0.5 * run) * (sin(_t * 1.5 + _ph - float(e[8])) + 0.3 * sin(_t * 0.61 + _ph * 1.7 - float(e[8])))
			var lift := (0.45 if i == 0 else 0.18) * run + (0.5 if i == 0 else 0.0) * maxf(bend, 0.0)
			var push := Vector2(-al.x * 0.012, al.z * 0.01) * (1.0 + i * 0.4)
			var lo := Vector2((e[3] as Vector2).x, (e[4] as Vector2).x)
			var hi := Vector2((e[3] as Vector2).y, (e[4] as Vector2).y)
			var aim := (Vector2(sw, lift) + push).clamp(lo, hi)
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (float(e[5]) * stiff * (aim - th) - float(e[6]) * sqrt(stiff) * om) * dt
			th += om * dt
			th = th.clamp(lo, hi)
			_th[i] = th
			_om[i] = om
			var bs := Basis(Vector3.UP, th.x) * Basis(Vector3.RIGHT, th.y)
			sk.set_bone_pose_position(bi, piv - bs * piv)
			sk.set_bone_pose_rotation(bi, bs.get_rotation_quaternion())
		_known = true
