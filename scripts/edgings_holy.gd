# Heavenly and hellish edgings (Ted, Dec 16: "Can we add 'heavenly' and 'hellish' edging options? Like a line of
# fire, or brimstone or something, and then beautiful quartz or some shit for the angels?"). Two ground kinds
# (GroundBlock.HOLY_EDGINGS), edgings like the others (ground_block.gd's edgings): the longer of x and z is the run,
# the shorter how thick, y how tall; one box to bump into; everything placed from a seed of kind and size, so the
# same edging looks the same on every screen. A block's colour REPLACES the edging's own (white: as it comes).
#
#   edge_quartz    "Edging: heavenly quartz crystals" (2 x 0.3 x 0.22): a low kerb of white veined marble, a gilded
#       band round each block, and clusters of hexagonal quartz points growing out of its top (a tall one in the
#       middle, smaller ones leaning out round it), clear and rose by turns. Each point is faceted (six sides, a
#       six-faced termination whose faces alternate big and small, as real quartz's do) and drawn opaque in SHADER:
#       milky veils seen down INSIDE it (sampled along the view ray in the crystal's own space, so they shift as you
#       move), milky at the root and clear toward the tip, a soft glow in its core that breathes very slowly, and a
#       few glints deep inside that twinkle in turn (each well under 0.5 a second, fading out as they get smaller
#       than a pixel). A colour turns every crystal that colour (amethyst, citrine...).
#   edge_hellfire  "Edging: hellfire on brimstone" (2 x 0.2 x 0.3): a strip of cracked brimstone chunks nose to tail,
#       smaller ones filling the gaps and a few obsidian blades jutting up, with glowing cracks (hotter low down),
#       sulfur crusts round some of them and ash on top; low flames lick along it (FlameFX's own flame shader, the
#       "hell" palette: one shader-moved card pair per flame in a MultiMesh, taller in some stretches and lower in
#       others). A colour recolours the fire and the cracks' glow (blue, green hellfire); the rock stays. Looks only:
#       it burns nobody.
#
# Materials: one shader (SHADER) for both kinds' solid parts; a vertex colour's alpha says what a surface is
# ((mode + 0.5) / 8, read through a flat varying + 0.5: world_border.gd's rule). MultiMesh instance colours carry the
# colour and the mode (the meshes have none of their own, so the product is the instance's). Colours are as seen and
# turned to linear once in the shader. Glows are EMISSION and stay under ~0.8 linear. No particles, no lights, no
# instance uniforms; hashes are whole-number ones (never the sin hash). Opaque, so the map's fog falls on it as on
# anything solid; the flames are FlameFX's (fog_disabled, premultiplied, already warmed in fx_warmup.gd).
extends RefCounted

const FlameFX = preload("res://scripts/flame_fx.gd")

const KINDS := ["edge_quartz", "edge_hellfire"]

const MARBLE := 0
const GOLD := 1
const CLEAR := 2      # clear quartz: dark and glassy, milky only at the root
const ROSE := 3       # rose quartz: milky all through
const BRIM := 4       # a brimstone chunk (mesh space -1..1 across, -0.5..1 up)
const OBSID := 5      # an obsidian blade (UV.y 0 at its root)

const CLEAR_COL := Color(0.9, 0.94, 1.0)
const ROSE_COL := Color(0.97, 0.68, 0.76)
const FIRE_GLOW := Color(1.0, 0.36, 0.06)   # the cracks' glow (and the fire's body) as it comes

static var _mats := {}
static var _meshes := {}


static func m(c: Color, mode: int) -> Color:
	return Color(c.r, c.g, c.b, (float(mode) + 0.5) / 8.0)


static func material(glow := FIRE_GLOW) -> ShaderMaterial:
	var key := glow.to_html(false)
	if not _mats.has(key):
		if not _mats.has("shader"):
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
			_mats["shader"] = sh
		var mt := ShaderMaterial.new()
		mt.shader = _mats["shader"]
		mt.set_shader_parameter("glow_col", Vector3(glow.r, glow.g, glow.b))   # (as seen: the shader turns it linear)
		_mats[key] = mt
	return _mats[key]


# The parts of one piece, as world_border.gd's parts() gives them: [MultiMesh, material, shadow].
static func parts(kind: String, len: float, tall: float, thick: float, base: Color, own: bool, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	thick = minf(thick, 2.0)
	if kind == "edge_hellfire":
		return _hellfire(len, tall, thick, base, own, rng, q, turn, shadow)
	return _quartz(len, tall, thick, base, own, rng, q, turn, shadow)


static func _multi(mesh: Mesh, xf: Array, cols: Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i])
	return mm


static func _vary(c: Color, rng: RandomNumberGenerator, amount: float) -> Color:
	var v := rng.randf_range(1.0 - amount, 1.0 + amount)
	return Color(clampf(c.r * v, 0.0, 1.0), clampf(c.g * v, 0.0, 1.0), clampf(c.b * v * rng.randf_range(0.97, 1.03), 0.0, 1.0))


# A basis whose up is `dir`, turned `spin` about it, scaled (r, h, r) in its own axes.
static func _aim(dir: Vector3, spin: float, sc: Vector3) -> Basis:
	var d := dir.normalized()
	var rot := Basis(Quaternion(Vector3.UP, d)) if d.dot(Vector3.UP) < 0.9999 else Basis()
	return rot * Basis(Vector3.UP, spin) * Basis.from_scale(sc)


# ---- edge_quartz ----

static func _quartz(len: float, tall: float, thick: float, base: Color, own: bool, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var out := []
	var hb := clampf(tall * 0.22, 0.035, 0.09)    # the marble kerb's height
	var room := maxf(tall - hb, 0.04)             # what the crystals have above it
	var half_t := thick * 0.5
	# marble blocks, each its own length, a thin joint between, and a gilded band round each
	var kxf := []
	var kcols := []
	var gxf := []
	var gcols := []
	var x := -len / 2.0
	while x < len / 2.0 - 0.02:
		var l := rng.randf_range(0.38, 0.62)
		if len / 2.0 - (x + l) < 0.2:
			l = len / 2.0 - x
		var bl := maxf(l - 0.008, 0.02)
		kxf.append(Transform3D(turn * Basis.from_scale(Vector3(bl, hb, thick)), turn * Vector3(x + l / 2.0, 0.0, 0.0)))
		kcols.append(m(_vary(Color(0.97, 0.96, 0.93), rng, 0.025), MARBLE))
		# (the band stands 5 mm proud of the block's sides and stops 3 mm short of its ends: no face shares a plane)
		gxf.append(Transform3D(turn * Basis.from_scale(Vector3(maxf(bl - 0.006, 0.01), hb * 0.2, thick + 0.012)), turn * Vector3(x + l / 2.0, hb * 0.52, 0.0)))
		gcols.append(m(Color(1.0, 0.8, 0.4), GOLD))
		x += l
	var mat := material()
	out.append([_multi(_kerb(), kxf, kcols), mat, shadow])
	out.append([_multi(_band(), gxf, gcols), mat, shadow])
	# crystal clusters along the top
	var per := [[], [], []]   # per crystal shape: [xf, cols]
	for v in 3:
		per[v] = [[], []]
	var reach := maxf(minf(half_t - 0.01, 0.3), 0.02)   # how far across the top a crystal's root may stand
	var lo := q == 0
	x = -len / 2.0 + rng.randf_range(0.04, 0.1)
	var rose_next := rng.randf() < 0.5
	while x < len / 2.0 - 0.05:
		var cls := rng.randf()
		var big := cls < 0.42
		var small := cls > 0.8
		var hmax := room * (rng.randf_range(0.9, 1.0) if big else (rng.randf_range(0.42, 0.58) if small else rng.randf_range(0.66, 0.82)))
		var n := (rng.randi_range(5, 7) if big else (rng.randi_range(2, 3) if small else rng.randi_range(3, 5)))
		if lo:
			n = maxi(1, int(n / 2.0))
		var mode := ROSE if rose_next else CLEAR
		if rng.randf() < 0.7:
			rose_next = not rose_next   # (clear and rose by turns, now and then two alike)
		var tint := (ROSE_COL if mode == ROSE else CLEAR_COL) if own else base
		var cz := rng.randf_range(-1.0, 1.0) * reach * 0.4
		var width := hmax * rng.randf_range(0.75, 1.0)
		var cx := x + width * 0.5
		if cx > len / 2.0 - 0.03:
			break
		var golden := rng.randf() * TAU
		for i in n:
			var h := hmax * (1.0 if i == 0 else rng.randf_range(0.45, 0.85))
			var r := clampf(h * rng.randf_range(0.15, 0.21), 0.008, reach * 0.85)
			var a := golden + float(i) * 2.39996 + rng.randf_range(-0.3, 0.3)
			var tilt := rng.randf_range(0.0, 0.1) if i == 0 else rng.randf_range(0.22, 0.55)
			var off := 0.0 if i == 0 else r * rng.randf_range(0.6, 1.3)
			var bx := cx + cos(a) * off
			var bz := clampf(cz + sin(a) * off * 0.9, -reach, reach)
			# (lean out from the cluster's middle, mostly along the run: across it they'd hang past the kerb)
			var dir := Vector3(sin(tilt) * cos(a), cos(tilt), sin(tilt) * sin(a) * 0.5)
			var top := dir.normalized().y * h
			if top > room:
				h *= room / top
			var shape := rng.randi() % 3
			var b := _aim(dir, rng.randf() * TAU, Vector3(r, h, r * rng.randf_range(0.8, 1.0)))
			(per[shape][0] as Array).append(Transform3D(turn * b, turn * Vector3(bx, hb - 0.012, bz)))
			(per[shape][1] as Array).append(m(_vary(tint, rng, 0.06), mode))
		x += width * rng.randf_range(0.78, 1.0)
	for v in 3:
		if not (per[v][0] as Array).is_empty():
			out.append([_multi(_crystal(v), per[v][0], per[v][1]), mat, shadow])
	return out


# A marble kerb block: 1 x 1 x 1 standing on the origin, its top edges cut off (ground_block.gd's kerb shape).
static func _kerb() -> Mesh:
	return load("res://scripts/ground_block.gd")._kerb()


static func _band() -> Mesh:
	if not _meshes.has("band"):
		var bm := BoxMesh.new()
		_meshes["band"] = bm
	return _meshes["band"]


# A quartz point: six sides from a root ring (radius 1, y 0) to a shoulder ring, then six faces meeting in a point
# at y 1, set a little off the axis; the shoulder's corners alternate high and low, so the faces of the point
# alternate big and small. Flat faces (each quad one normal). UV.x = face / 12, UV.y = height. 22 triangles.
const _SHAPES := [[0.24, 0.9, Vector2(0.08, 0.0), 0.03], [0.36, 0.95, Vector2(-0.12, 0.1), 0.06], [0.3, 0.82, Vector2(0.0, 0.14), 0.08]]


static func _crystal(v: int) -> ArrayMesh:
	var key := "crystal%d" % v
	if _meshes.has(key):
		return _meshes[key]
	var sp: Array = _SHAPES[v]
	var tip: float = sp[0]
	var r1: float = sp[1]
	var apex2: Vector2 = sp[2]
	var alt: float = sp[3]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring0 := []
	var ring1 := []
	for i in 6:
		var a := TAU * float(i) / 6.0
		ring0.append(Vector3(cos(a), 0.0, sin(a)))
		var sy := 1.0 - tip + (alt if i % 2 == 0 else -alt)
		ring1.append(Vector3(cos(a) * r1, sy, sin(a) * r1))
	var apex := Vector3(apex2.x, 1.0, apex2.y)
	for i in 6:
		var j := (i + 1) % 6
		var a0: Vector3 = ring0[i]
		var b0: Vector3 = ring0[j]
		var a1: Vector3 = ring1[i]
		var b1: Vector3 = ring1[j]
		var mid := (a0 + b0) * 0.5
		var fn := ((b0 - a0).cross(a1 - a0) + (b1 - b0).cross(a1 - b0)).normalized()
		if fn.dot(Vector3(mid.x, 0.0, mid.z)) < 0.0:
			fn = -fn
		_tri(st, [a0, b0, b1], fn, float(i) / 12.0)
		_tri(st, [a0, b1, a1], fn, float(i) / 12.0)
		var tn := (b1 - a1).cross(apex - a1).normalized()
		if tn.dot((a1 + b1) * 0.5 - Vector3(apex.x, 0.6, apex.z)) < 0.0:
			tn = -tn
		_tri(st, [a1, b1, apex], tn, float(i + 6) / 12.0)
	for i in range(1, 5):   # the root's cap (buried, but a tipped crystal mustn't be hollow)
		_tri(st, [ring0[0], ring0[i], ring0[i + 1]], Vector3.DOWN, 0.0)
	_meshes[key] = st.commit()
	return _meshes[key]


# One triangle facing `n` (Godot: clockwise from the front), every corner with the face's normal; UV.y = height.
static func _tri(st: SurfaceTool, p: Array, n: Vector3, u: float) -> void:
	var a: Vector3 = p[0]
	var b: Vector3 = p[1]
	var c: Vector3 = p[2]
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	for v: Vector3 in [a, b, c]:
		st.set_normal(n)
		st.set_uv(Vector2(u, v.y))
		st.add_vertex(v)


# ---- edge_hellfire ----

static func _hellfire(len: float, tall: float, thick: float, base: Color, own: bool, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var out := []
	var glow := FIRE_GLOW if own else base
	var mat := material(glow)
	var lo := q == 0
	var half_t := thick * 0.5
	# brimstone chunks nose to tail, each its own length, width, height and lie
	var cxf := [[], []]
	var ccol := [[], []]
	var x := -len / 2.0
	var gaps := []   # where two chunks meet (flames and small chunks go there)
	while x < len / 2.0 - thick * 0.2:
		var l := maxf(minf(thick * rng.randf_range(0.65, 1.05), len / 2.0 - x), thick * 0.3)
		var w := thick * rng.randf_range(0.62, 0.9)
		var hh := tall * rng.randf_range(0.6, 1.0)
		var b := Basis(Vector3.UP, rng.randf_range(-0.4, 0.4) + (PI if rng.randf() < 0.5 else 0.0)) * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1))
		b = b * Basis.from_scale(Vector3(l * 0.5, hh, w * 0.5))
		var v := rng.randi() % 2
		cxf[v].append(Transform3D(turn * b, turn * Vector3(x + l / 2.0, hh * 0.04, rng.randf_range(-1.0, 1.0) * (thick - w) * 0.4)))
		ccol[v].append(m(_vary(Color(1, 1, 1), rng, 0.12), BRIM))
		x += l * 0.88
		gaps.append(x)
	# smaller chunks in front of and behind the joins
	if not lo:
		for g in gaps:
			if rng.randf() < 0.75 and absf(float(g)) < len / 2.0 - 0.05:
				var s := thick * rng.randf_range(0.22, 0.36)
				var side := -1.0 if rng.randf() < 0.5 else 1.0
				var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s, s * rng.randf_range(0.8, 1.3), s * rng.randf_range(0.7, 1.0)))
				var v := rng.randi() % 2
				cxf[v].append(Transform3D(turn * b, turn * Vector3(float(g) + rng.randf_range(-0.03, 0.03), 0.0, side * (half_t - s * 0.8))))
				ccol[v].append(m(_vary(Color(1, 1, 1), rng, 0.15), BRIM))
	for v in 2:
		if not (cxf[v] as Array).is_empty():
			out.append([_multi(_chunk(v), cxf[v], ccol[v]), mat, shadow])
	# obsidian blades jutting up between the chunks, one to three at a time
	var sxf := []
	var scol := []
	var sx := -len / 2.0 + rng.randf_range(0.2, 0.6)
	while sx < len / 2.0 - 0.1:
		var k := rng.randi_range(1, 3)
		for i in k:
			var hgt := tall * rng.randf_range(0.75, 1.35) * (1.0 if i == 0 else 0.7)
			var wid := hgt * rng.randf_range(0.2, 0.3)
			var dir := Vector3(rng.randf_range(-0.35, 0.35), 1.0, rng.randf_range(-0.25, 0.25))
			var b := _aim(dir, rng.randf() * TAU, Vector3(wid, hgt, wid * rng.randf_range(0.35, 0.55)))
			sxf.append(Transform3D(turn * b, turn * Vector3(sx + rng.randf_range(-0.05, 0.05), tall * 0.15, rng.randf_range(-0.4, 0.4) * half_t)))
			scol.append(m(Color(1, 1, 1), OBSID))
		sx += rng.randf_range(0.55, 1.1) * (1.6 if lo else 1.0)
	if not sxf.is_empty():
		out.append([_multi(_shard(), sxf, scol), mat, shadow])
	# the fire: low flames licking along the strip, taller in some stretches than others
	var fmat := FlameFX.material("hell") if own else FlameFX.material_rgb(base.lerp(Color(1, 1, 0.9), 0.72), base, base.darkened(0.55))
	var fh := clampf(tall * 2.0, 0.18, 0.65)   # the tallest tongue (first guess)
	var fxf := [[], [], [], []]
	var fcol := [[], [], [], []]
	var gap := fh * 0.13
	var nf := maxi(int(round(len / gap)), 2)
	var ph := rng.randf() * 10.0
	for i in nf:
		var t := (float(i) + 0.5) / float(nf)
		var fx := -len / 2.0 + len * t + rng.randf_range(-0.3, 0.3) * gap
		# (the stretches: a slow swell along the run, so the fire rises and falls along it rather than standing even)
		var swell := 0.5 + 0.5 * sin(fx * 2.3 + ph) * sin(fx * 0.9 + ph * 1.7)
		var hh := fh * lerpf(0.4, 1.0, swell) * rng.randf_range(0.7, 1.05)
		if lo and i % 2 == 1:
			continue
		var v := rng.randi() % 4
		# (every other one a low, wide tongue: together they burn as one line, not a row of candles)
		var low := i % 2 == 1
		var sc := Vector3(hh * 2.0, hh * 0.6, hh * 2.0) if low else Vector3(hh, hh, hh) * rng.randf_range(0.95, 1.2)
		fxf[v].append(Transform3D(turn * Basis.from_scale(sc), turn * Vector3(fx, tall * rng.randf_range(0.35, 0.6), rng.randf_range(-0.25, 0.25) * half_t)))
		fcol[v].append(Color(rng.randf_range(0.55, 1.0), 1.0, 1.0, 1.0))   # (red scales the flame's own seed: its clock)
	var reach := len / 2.0 + 1.0
	for v in 4:
		if (fxf[v] as Array).is_empty():
			continue
		var mm := _multi(_flame(v), fxf[v], fcol[v])
		mm.custom_aabb = AABB(Vector3(-reach, -0.2, -reach), Vector3(reach * 2.0, fh * 1.6 + tall + 0.4, reach * 2.0))   # (the cards turn to the camera)
		out.append([mm, fmat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF])
	return out


# A flame 1 tall at the origin (scaled per instance): FlameFX's two crossed cards, each variant its own clock; the
# second and fourth throw a few embers.
static func _flame(v: int) -> ArrayMesh:
	var key := "flame%d" % v
	if not _meshes.has(key):
		var st := FlameFX.begin()
		FlameFX.add(st, Vector3.ZERO, 1.0, 0.19, {"seed": 0.11 + 0.23 * v, "wild": 0.5 + 0.06 * v, "embers": 0.5 if v % 2 == 1 else 0.0, "cards": 2})
		_meshes[key] = st.commit()
	return _meshes[key]


# A brimstone chunk: a box cut once each way, its corners pulled in and every point nudged by a hash of where it
# is (so the faces that meet still meet), flat-faced. -1..1 across, -0.5..1 up (a flat foot a little under 0).
# 48 triangles.
static func _chunk(v: int) -> ArrayMesh:
	var key := "chunk%d" % v
	if _meshes.has(key):
		return _meshes[key]
	var bm := BoxMesh.new()
	bm.size = Vector3(2, 2, 2)
	bm.subdivide_width = 1
	bm.subdivide_height = 1
	bm.subdivide_depth = 1
	var arr := bm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		var p := verts[i]
		var k := Vector3i(roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0))
		var hs := absi(hash([k, v, 7]))
		var at := int(absf(p.x) > 0.99) + int(absf(p.y) > 0.99) + int(absf(p.z) > 0.99)
		p *= [1.0, 1.0, 0.86, 0.7][at]
		p += Vector3(float(hs % 1000) / 1000.0 - 0.5, float((hs / 1000) % 1000) / 1000.0 - 0.5, float((hs / 1000000) % 1000) / 1000.0 - 0.5) * 0.26
		p.y = maxf(p.y * 0.75 + 0.25, -0.45)
		verts[i] = p
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var tmp := ArrayMesh.new()
	tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(tmp, 0)
	st.deindex()
	st.generate_normals()   # flat facets
	_meshes[key] = st.commit()
	return _meshes[key]


# An obsidian blade: an uneven five-sided foot (radius 1) drawn up to a point at y 1 just off the axis; flat faces,
# UV.y = height. 8 triangles.
static func _shard() -> ArrayMesh:
	if _meshes.has("shard"):
		return _meshes["shard"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := []
	var rr := [1.0, 0.7, 0.95, 0.8, 0.6]
	for i in 5:
		var a := TAU * float(i) / 5.0 + 0.3
		foot.append(Vector3(cos(a) * rr[i], -0.1, sin(a) * rr[i]))
	var apex := Vector3(0.12, 1.0, 0.05)
	for i in 5:
		var a0: Vector3 = foot[i]
		var b0: Vector3 = foot[(i + 1) % 5]
		var fn := (b0 - a0).cross(apex - a0).normalized()
		if fn.dot((a0 + b0) * 0.5 - Vector3(0, 0.0, 0)) < 0.0:
			fn = -fn
		_tri(st, [a0, b0, apex], fn, float(i) / 5.0)
	for i in range(1, 4):
		_tri(st, [foot[0], foot[i], foot[i + 1]], Vector3.DOWN, 0.0)
	_meshes["shard"] = st.commit()
	return _meshes["shard"]


const SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 glow_col = vec3(1.0, 0.36, 0.06);   // as seen: the brimstone's cracks (a block's colour replaces it)
varying vec3 lp;            // the mesh's own space (a crystal's, a chunk's)
varying vec3 lcam;          // the camera in that space
varying vec3 wp;
varying vec3 wn;
varying flat float bmode;   // flat, and + 0.5 (world_border.gd: a smooth 6.9999 would truncate to the mode below)
varying flat float seed;
varying vec3 col;

vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
uint uh(uvec3 q) {
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return h ^ (h >> 13u);
}
uvec3 cellq(vec3 c) { return uvec3(ivec3(floor(c)) + ivec3(32768)); }
float h1(vec3 c) { return float(uh(cellq(c))) / 4294967295.0; }
vec3 h3v(vec3 c) {
	uvec3 q = cellq(c);
	return vec3(float(uh(q)), float(uh(q + uvec3(17u, 59u, 101u))), float(uh(q + uvec3(131u, 7u, 83u)))) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h1(i), h1(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h1(i + vec3(0.0, 1.0, 0.0)), h1(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(h1(i + vec3(0.0, 0.0, 1.0)), h1(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h1(i + vec3(0.0, 1.0, 1.0)), h1(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
float fbm3(vec3 p) {
	return (n3(p) * 0.5 + n3(p * 2.03 + vec3(5.2, 1.3, 7.7)) * 0.25 + n3(p * 4.1 + vec3(1.7, 9.2, 3.1)) * 0.125) / 0.875;
}
// x: distance to the nearest point, y: to the nearest cell wall (d2 - d1), z: the nearest cell's own value
vec3 vor(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 o = h3v(i + g) * 0.8 + 0.1;
				float d = length(g + o - f);
				if (d < d1) {
					d2 = d1;
					d1 = d;
					id = h1(i + g + vec3(3.0, 1.0, 7.0));
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
	}
	return vec3(d1, d2 - d1, id);
}

void vertex() {
	lp = VERTEX;
	lcam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	bmode = floor(COLOR.a * 8.0) + 0.5;
	seed = fract(float(INSTANCE_ID) * 0.61803 + 0.137);
	col = COLOR.rgb;
}

void fragment() {
	int md = int(bmode);
	vec3 alb = vec3(0.5);
	vec3 em = vec3(0.0);
	float rough = 0.7;
	float spec = 0.5;
	float metal = 0.0;
	if (md == 0) {
		// white marble: soft grey veins wandering through it, a faint warm cloud, satin polish (measured in the world,
		// so a run of blocks is one stone's pattern broken at the joints)
		vec3 p = wp * vec3(1.7, 2.6, 1.7);
		float cl = fbm3(p * 0.7);
		vec3 c = mix(lin(vec3(0.9, 0.89, 0.86)), lin(vec3(0.98, 0.97, 0.95)), cl);
		float v1 = fbm3(p + vec3(fbm3(p * 1.3) * 1.6));
		float vein = 1.0 - smoothstep(0.0, 0.03 + fwidth(v1) * 1.5, abs(v1 - 0.5));
		float v2 = fbm3(p * 2.7 + 11.0);
		float fine = 1.0 - smoothstep(0.0, 0.02 + fwidth(v2) * 1.5, abs(v2 - 0.52));
		c = mix(c, lin(vec3(0.6, 0.6, 0.64)), vein * 0.55);
		c = mix(c, lin(vec3(0.78, 0.74, 0.66)), fine * 0.35);
		alb = c * lin(col);
		rough = 0.26 + 0.1 * cl;
	} else if (md == 1) {
		// the gilded band (GOLD as the chapel has it: metallic 0.55, a touch of its own light, or it goes black under a
		// plain sky)
		float br = n3(wp * vec3(60.0, 4.0, 60.0));
		alb = lin(col) * (0.9 + 0.15 * br);
		metal = 0.55;
		rough = 0.24 + 0.08 * br;
		em = alb * 0.05;
	} else if (md == 2 || md == 3) {
		bool rose = md == 3;
		float h = clamp(UV.y, 0.0, 1.0);
		vec3 tint = lin(col);
		vec3 V = normalize(lp - lcam);          // into the crystal, in its own space
		float milky = rose ? 0.72 : 0.22;
		// veils seen down inside it: three layers along the view ray, milky at the root and clearing toward the tip
		float veil = 0.0;
		float core = 0.0;
		for (int k = 0; k < 3; k++) {
			float d = 0.12 + 0.24 * float(k);
			vec3 qp = lp + V * d;
			float n = n3(qp * vec3(2.6, 4.5, 2.6) + vec3(seed * 37.0, seed * 11.0, 0.0));
			veil += smoothstep(0.5, 0.8, n) * (1.0 - 0.25 * float(k));
			core += (1.0 - smoothstep(0.0, 0.75, length(qp.xz))) * (1.0 - 0.3 * float(k));
		}
		veil = veil / 2.5;
		core = clamp(core / 2.4, 0.0, 1.0);
		float rootmilk = pow(1.0 - h, 1.6);
		float cloud = clamp(veil * mix(0.5, 0.9, milky) * (0.35 + 0.65 * rootmilk) + milky * (0.3 + 0.5 * rootmilk), 0.0, 1.0);
		// clear: dark and glassy (it shows what the facets reflect), milk lightens it toward the tint
		vec3 body = tint * mix(0.1, 0.46, milky);
		alb = mix(body, tint * 0.92 + 0.06, cloud * 0.85);
		// each facet its own shade of the stone (a cut face catches the light its own way)
		alb *= 0.86 + 0.28 * h1(vec3(floor(UV.x * 12.0 + 0.5), seed * 61.0, 3.0));
		rough = mix(0.05, 0.16, cloud);
		spec = 0.62;
		// a soft glow in its core, stronger low down where the stone is milky; it breathes very slowly
		float breathe = 0.88 + 0.12 * n3(vec3(TIME * 0.25, seed * 19.0, 4.0));
		em = tint * (0.07 + 0.2 * core * (0.4 + 0.6 * cloud) + 0.05 * rootmilk) * breathe;
		// the rim catches the sky's light
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		em += mix(tint, vec3(1.0), 0.5) * fr * 0.12;
		// a faint rainbow play across the faces as you move (thin-film colours, steady: it moves only with the view)
		float hue = fract(dot(NORMAL, VIEW) * 1.7 + UV.x * 2.0 + seed);
		vec3 rb = clamp(abs(fract(hue + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
		em += lin(rb) * (0.025 + 0.08 * fr) * (1.0 - cloud * 0.6);
		// glints deep inside, each twinkling in its own slow time (none faster than ~1/3 a second), gone when it
		// would be smaller than a pixel (sub-pixel glints shimmer)
		vec3 gp = (lp + V * 0.3) * vec3(3.5, 6.0, 3.5) + vec3(seed * 53.0);
		vec3 gc = floor(gp);
		vec3 gf = fract(gp);
		float gh = h1(gc + vec3(2.0, 5.0, 9.0));
		if (gh > 0.55) {
			vec3 pt = h3v(gc) * 0.6 + 0.2;
			float dd = length(gf - pt);
			float px = length(fwidth(gp));
			float sz = 0.09;
			float shown = clamp(sz / max(px * 1.6, 1e-4), 0.0, 1.0);
			float tw = 0.5 + 0.5 * sin(TIME * (0.7 + 1.3 * gh) + gh * 40.0);
			tw = pow(tw, 6.0);
			float g = 1.0 - smoothstep(0.0, max(sz, px), dd);
			em += vec3(1.0, 0.97, 0.92) * g * tw * shown * shown * 0.8;
		}
	} else if (md == 4) {
		// brimstone: charred dark rock, sulfur crusts round some of its cracks and in patches, ash on what faces up, and
		// cracks glowing from inside (hotter low down, where the fire is)
		// (two or three cells across a chunk, a crack a few mm wide: thinner than a pixel far off, it dims rather than
		// widening, or the whole rock read as a giraffe's hide)
		vec3 cp = lp * vec3(0.95, 1.2, 0.95) + vec3(seed * 31.0, seed * 7.0, seed * 17.0);
		vec3 vr = vor(cp);
		float px = length(fwidth(cp));
		float cw = 0.035;
		float crack = (1.0 - smoothstep(0.0, max(cw, px), vr.y)) * clamp(cw / max(px, 1e-4), 0.0, 1.0);
		// only some walls split open, and they open and close along their length
		float live = step(0.45, vr.z) * smoothstep(0.35, 0.55, n3(cp * 2.3 + 4.0));
		float n = fbm3(lp * 2.2 + vec3(seed * 9.0));
		vec3 rock = mix(lin(vec3(0.08, 0.062, 0.055)), lin(vec3(0.19, 0.14, 0.11)), n);
		rock *= 0.8 + 0.35 * n3(lp * vec3(14.0, 18.0, 14.0) + seed * 5.0);
		// scorched dark round a live crack
		rock *= mix(0.45, 1.0, smoothstep(0.0, 0.16, vr.y) + (1.0 - live));
		float up = smoothstep(0.3, 0.9, wn.y);
		// sulfur: yellow crusts on what faces up, and round a few cold cracks (where the fumes came out)
		float sul = smoothstep(0.6, 0.74, fbm3(lp * 1.6 + vec3(11.0 + seed * 3.0))) * up;
		sul = max(sul, smoothstep(0.1, 0.0, vr.y) * (1.0 - live) * step(0.9, vr.z) * smoothstep(0.4, 0.7, n3(cp * 3.1 + 9.0)) * 0.7);
		vec3 sulc = mix(lin(vec3(0.62, 0.53, 0.18)), lin(vec3(0.88, 0.75, 0.2)), n) * (0.82 + 0.3 * n3(lp * 17.0));
		rock = mix(rock, sulc, sul * 0.8);
		rock = mix(rock, lin(vec3(0.3, 0.29, 0.28)), up * smoothstep(0.55, 0.75, fbm3(wp * 7.0)) * 0.5 * (1.0 - sul));
		alb = mix(rock, lin(vec3(0.05, 0.02, 0.012)), crack * live);
		rough = mix(0.9, 0.72, sul);
		float heat = clamp(0.45 + 0.55 * smoothstep(0.7, -0.3, lp.y), 0.0, 1.0);
		float breathe = 0.84 + 0.16 * n3(vec3(TIME * 0.32, seed * 13.0, 2.0));
		vec3 g = lin(glow_col);
		float hot = crack * live * heat;
		float mid = (1.0 - smoothstep(0.0, max(cw * 0.45, px), vr.y)) * clamp(cw * 0.45 / max(px, 1e-4), 0.0, 1.0);
		em = mix(g, mix(g, vec3(1.0, 0.82, 0.45), 0.55), mid * live) * hot * 0.78 * breathe;
		// a dull heat in the rock round a live crack
		em += g * 0.12 * (1.0 - smoothstep(0.0, 0.12, vr.y)) * live * heat * breathe;
		// the fire's light on the rock low down
		em += g * 0.05 * smoothstep(0.3, -0.5, lp.y) * breathe;
	} else {
		// obsidian: black glass, faint flow bands, the fire's glow caught low on it
		float band = n3(vec3(lp.x * 2.0, UV.y * 9.0, lp.z * 2.0) + seed * 7.0);
		alb = lin(vec3(0.045, 0.04, 0.05)) * (0.8 + 0.4 * band);
		rough = 0.07 + 0.08 * band;
		spec = 0.7;
		em = lin(glow_col) * 0.06 * (1.0 - smoothstep(0.0, 0.45, UV.y));
	}
	ALBEDO = alb;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = em;
}
"""
