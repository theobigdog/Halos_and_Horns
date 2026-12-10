# The town buildings' windows (Sara, Dec 8: "an option to have some broken windows in the buildings" and "random
# lights go on in buildings at night, to look like people are home").
#
# The windows are part of the KayKit mesh: find() picks out their glass while TownFronts.cut() has the mesh (faces
# looking out to the street, painted from the town texture's glass corner or the blue-grey upper-sash swatch, and
# not plain wall), and groups the faces of one window (its two sashes). dress() then, for a map piece with
# "broken": true, knocks out or cracks a few of them, and with "lit": true puts a lit room behind some (a warm
# glow, curtains, a blind, now and then someone standing there). Which ones is picked by a RandomNumberGenerator
# seeded from where the piece stands, so every player sees the same windows.
#
# The lit rooms are one shared shader material. They only show at night: set_night() (graphics.gd, with the
# rest of the time of day) moves its "night" value, and a window whose switch-on darkness (UV2.x) is above it
# collapses to nothing in the vertex shader, so by day they cost next to nothing. Each window has its own
# switch-on point, so on a day/night cycle the lights come on one by one as it gets dark.
# Built in metres, at true size even when the building is stretched (`per`: metres per mesh unit along each axis).
# Nothing here collides.
extends RefCounted

const ATLAS := "res://assets/kaykit/city/citybits_texture.png"
const GLASS_RECT := Vector4(0.0, 0.75, 0.25, 1.0)   # (structure_look.gd's glass corner of the town texture)

# What a lit room's light can be (as seen): mostly warm lamps, now and then a cold television glow.
const LAMPS := [Color(1.0, 0.7, 0.36), Color(1.0, 0.6, 0.28), Color(1.0, 0.8, 0.52), Color(0.98, 0.66, 0.4)]
const TV := Color(0.62, 0.76, 1.0)

static var _atlas_img: Image
static var _meshes := {}
static var _lit_mat: ShaderMaterial
static var _night := 0.0


# ---------------- finding the windows ----------------

# The windows in a town building's mesh (mesh space, the gltf's own units), as
# [x0, y0, x1, y1, z (the outer glass), [[x0, y0, x1, y1, z] per pane of glass]], sorted bottom to top, left to
# right. Faces already folded away (the old door's glass, the window cards) don't count.
static func find(arrays: Array) -> Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uvs = arrays[Mesh.ARRAY_TEX_UV]
	if uvs == null or index.is_empty():
		return []
	var mark = arrays[Mesh.ARRAY_CUSTOM0] if arrays.size() > Mesh.ARRAY_CUSTOM0 else null
	var img := _atlas()
	var rects := []
	var bars := []   # (front faces that could be a window's meeting rail: long and low)
	for t in index.size() / 3:
		var ia := index[t * 3]
		var ib := index[t * 3 + 1]
		var ic := index[t * 3 + 2]
		if ib == ia and ic == ia:
			continue
		var a := verts[ia]
		var b := verts[ib]
		var c := verts[ic]
		var n := (c - a).cross(b - a)   # (Godot's front faces wind clockwise)
		if n.length() < 1e-9 or n.normalized().z < 0.95:
			continue
		if mark is PackedByteArray and (mark as PackedByteArray).size() > ia * 4 + 1 and (mark as PackedByteArray)[ia * 4 + 1] == 255:
			continue   # (a plain wall: Models._marked_mesh worked that out)
		var uv: Vector2 = (uvs[ia] + uvs[ib] + uvs[ic]) / 3.0
		var glass := uv.x >= GLASS_RECT.x and uv.x <= GLASS_RECT.z and uv.y >= GLASS_RECT.y and uv.y <= GLASS_RECT.w
		if not glass and img != null:
			var col := img.get_pixel(clampi(int(fposmod(uv.x, 1.0) * img.get_width()), 0, img.get_width() - 1),
					clampi(int(fposmod(uv.y, 1.0) * img.get_height()), 0, img.get_height() - 1))
			glass = col.b > col.r * 1.25 and col.b > col.g * 1.1 and col.b > 0.3
		if not glass:
			var lo := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)))
			var hi := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)))
			if hi.y - lo.y < 0.04 and hi.x - lo.x > 0.05:
				bars.append([lo.x, lo.y, hi.x, hi.y, (a.z + b.z + c.z) / 3.0])
			continue
		rects.append([minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)), maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)), (a.z + b.z + c.z) / 3.0])
	# the faces of one pane: the same plane, touching
	var panes := _merge(rects, 0.0015, 0.002, 0.002)
	# (not slivers, nor the awnings' blue stripes, which are painted from the same swatch)
	panes = panes.filter(func(r): return r[2] - r[0] > 0.02 and r[3] - r[1] > 0.08 and r[2] - r[0] < 0.7 and r[3] - r[1] < 0.5)
	# the panes of one window: near each other, a little way apart in depth (the two sashes)
	var groups := []
	for r: Array in panes:
		groups.append([r[0], r[1], r[2], r[3], r[4], [r]])
	var merged := true
	while merged:
		merged = false
		for i in groups.size():
			for j in range(groups.size() - 1, i, -1):
				var ga: Array = groups[i]
				var gb: Array = groups[j]
				if absf(float(ga[4]) - float(gb[4])) > 0.035:
					continue
				var gx := maxf(float(ga[0]) - float(gb[2]), float(gb[0]) - float(ga[2]))
				var gy := maxf(float(ga[1]) - float(gb[3]), float(gb[1]) - float(ga[3]))
				if gx > 0.036 or gy > 0.056:
					continue
				ga[0] = minf(ga[0], gb[0])
				ga[1] = minf(ga[1], gb[1])
				ga[2] = maxf(ga[2], gb[2])
				ga[3] = maxf(ga[3], gb[3])
				ga[4] = maxf(ga[4], gb[4])
				(ga[5] as Array).append_array(gb[5])
				groups.remove_at(j)
				merged = true
	# A sash window's glass runs on behind its meeting rail: split it there into the lower and upper panes.
	bars = _merge(bars, 0.0015, 0.002, 0.002)
	for g: Array in groups:
		var ps: Array = g[5]
		if ps.size() != 1:
			continue
		var r: Array = ps[0]
		for bar: Array in bars:
			var bz := float(bar[4]) - float(r[4])
			var by := (float(bar[1]) + float(bar[3])) * 0.5
			var h := float(r[3]) - float(r[1])
			if bz > 0.0005 and bz < 0.04 and float(bar[0]) <= float(r[0]) + 0.02 and float(bar[2]) >= float(r[2]) - 0.02 					and by > float(r[1]) + h * 0.2 and by < float(r[3]) - h * 0.2:
				g[5] = [[r[0], r[1], r[2], bar[1], r[4]], [r[0], bar[3], r[2], r[3], r[4]]]
				break
	groups.sort_custom(func(p, q): return p[1] < q[1] - 0.01 or (absf(p[1] - q[1]) <= 0.01 and p[0] < q[0]))
	for g: Array in groups:
		(g[5] as Array).sort_custom(func(p, q): return p[1] < q[1] - 0.005 or (absf(p[1] - q[1]) <= 0.005 and p[0] < q[0]))
	return groups


# Rectangles [x0, y0, x1, y1, z] in one plane (within dz) whose edges touch (within gx, gy), joined.
static func _merge(rects: Array, dz: float, gx: float, gy: float) -> Array:
	var out := []
	for r: Array in rects:
		out.append(r.duplicate())
	var merged := true
	while merged:
		merged = false
		for i in out.size():
			for j in range(out.size() - 1, i, -1):
				var a: Array = out[i]
				var b: Array = out[j]
				if absf(float(a[4]) - float(b[4])) > dz:
					continue
				if maxf(float(a[0]) - float(b[2]), float(b[0]) - float(a[2])) > gx or maxf(float(a[1]) - float(b[3]), float(b[1]) - float(a[3])) > gy:
					continue
				a[0] = minf(a[0], b[0])
				a[1] = minf(a[1], b[1])
				a[2] = maxf(a[2], b[2])
				a[3] = maxf(a[3], b[3])
				a[4] = maxf(a[4], b[4])
				out.remove_at(j)
				merged = true
	return out


static func _atlas() -> Image:
	if _atlas_img == null and ResourceLoader.exists(ATLAS):
		var tex: Texture2D = load(ATLAS)
		var im := tex.get_image() if tex != null else null
		if im != null:
			im = im.duplicate()
			if im.is_compressed():
				im.decompress()
		_atlas_img = im
	return _atlas_img


# ---------------- which ones ----------------

# A whole number from where the piece stands (and which copy of a repeated row it is): the same on every screen.
static func seed_of(piece: Dictionary, copy: int) -> int:
	var p = piece.get("pos", [0.0, 0.0, 0.0])
	var ix := 0
	var iy := 0
	var iz := 0
	if p is Array and (p as Array).size() >= 3:
		ix = roundi(float(p[0]) * 10.0)
		iy = roundi(float(p[1]) * 10.0)
		iz = roundi(float(p[2]) * 10.0)
	var h := (ix * 73856093) ^ (iy * 19349663) ^ (iz * 83492791) ^ ((copy + 1) * 2654435761)
	return h & 0x7fffffff


static func _shuffled(n: int, rng: RandomNumberGenerator) -> Array:
	var order := range(n)
	for i in range(n - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	return order


# Which windows are broken and which are lit: [{window number: variant}, {window number: [lamp, fabric, style,
# switch-on]}]. Shop windows are never broken (their lettering and cards hang in front of the glass).
static func pick(windows: Array, seed: int, broken: bool, lit: bool) -> Array:
	var out_b := {}
	var out_l := {}
	if broken:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed ^ 0x5bd1e995
		var small := []
		for i in _shuffled(windows.size(), rng):
			var w: Array = windows[i]
			if float(w[2]) - float(w[0]) < 0.3:
				small.append(i)
		var k := mini(small.size(), clampi(roundi(small.size() * 0.2), 1, 3) + rng.randi_range(0, 1))
		for j in k:
			out_b[small[j]] = rng.randi_range(0, 3)
	if lit:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed ^ 0x27d4eb2f
		var any := -1
		for i in windows.size():
			var on := rng.randf() < 0.45
			var lamp: Color = TV if rng.randf() < 0.08 else LAMPS[rng.randi_range(0, LAMPS.size() - 1)]
			var spec := [lamp, rng.randi_range(0, 5), rng.randi_range(0, 4), rng.randf_range(0.42, 0.85)]
			if float(windows[i][2]) - float(windows[i][0]) > 0.3 and int(spec[2]) == 4:
				spec[2] = 2   # (nobody standing in a shop window: they'd be giants)
			if out_b.has(i):
				continue
			if any < 0:
				any = i
			if on:
				out_l[i] = spec
		if out_l.is_empty() and any >= 0:
			out_l[any] = [LAMPS[0], 0, 0, 0.5]
	return [out_b, out_l]


# ---------------- dressing ----------------

# The broken glass and the lit rooms for one building, as one node to hang on its mesh (or null: nothing asked for).
static func dress(windows: Array, per: Vector3, piece: Dictionary, copy: int) -> Node3D:
	var broken: bool = piece.get("broken", false) == true
	var lit: bool = piece.get("lit", false) == true
	if windows.is_empty() or not (broken or lit):
		return null
	var seed := seed_of(piece, copy)
	# (keyed by the windows themselves, not just how many: two buildings with as many windows got each other's glass)
	var key := "%d|%s|%d|%s|%s" % [hash(str(windows)), str(per.snapped(Vector3.ONE * 0.001)), seed, broken, lit]
	if not _meshes.has(key):
		var which := pick(windows, seed, broken, lit)
		_meshes[key] = [_broken_mesh(windows, which[0], per, seed), _lit_mesh(windows, which[1], per)]
	var root := Node3D.new()
	root.name = "Windows"
	root.scale = Vector3(1.0 / per.x, 1.0 / per.y, 1.0 / per.z)
	var meshes: Array = _meshes[key]
	if meshes[0] != null:
		var mi := MeshInstance3D.new()
		mi.name = "Broken"
		mi.mesh = meshes[0]
		mi.set_meta("no_grime", true)
		mi.set_meta("no_collide", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	if meshes[1] != null:
		set_night(load("res://scripts/lamp.gd").darkness)   # (in step with the lamps, even before graphics.gd says)
		var mi := MeshInstance3D.new()
		mi.name = "Lit"
		mi.mesh = meshes[1]
		mi.material_override = lit_material()
		mi.set_meta("no_grime", true)
		mi.set_meta("no_collide", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return root


# graphics.gd: how dark it is (0 day, about 0.25 at dusk, 1 night). Lit windows come on between 0.42 and 0.85.
static func set_night(n: float) -> void:
	_night = n
	if _lit_mat != null:
		_lit_mat.set_shader_parameter("night", n)


# ---- the broken glass

static var _hole_mat: StandardMaterial3D
static var _glass_mat: StandardMaterial3D


static func _mats() -> void:
	if _hole_mat == null:
		_hole_mat = StandardMaterial3D.new()
		_hole_mat.vertex_color_use_as_albedo = true
		_hole_mat.roughness = 1.0
		_hole_mat.metallic_specular = 0.0
		_glass_mat = StandardMaterial3D.new()
		_glass_mat.vertex_color_use_as_albedo = true
		_glass_mat.roughness = 0.18
		_glass_mat.metallic_specular = 0.8


const DARK := Color(0.028, 0.03, 0.036)        # (the room behind a pane that's gone)
const EDGE := Color(0.62, 0.7, 0.74)           # (the broken edge of the glass, catching the light)
const CRACK := Color(0.78, 0.84, 0.88)


# variant 0: the lower pane knocked out, 1: the upper, 2: a pane starred where something hit it, 3: both out.
static func _broken_mesh(windows: Array, which: Dictionary, per: Vector3, seed: int) -> ArrayMesh:
	if which.is_empty():
		return null
	_mats()
	var hole := SurfaceTool.new()
	hole.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed ^ 0x1b873593
	var keys := which.keys()
	keys.sort()
	for i: int in keys:
		var w: Array = windows[i]
		var panes: Array = w[5]
		var lo: Array = panes[0]
		var hi: Array = panes[panes.size() - 1]
		var v: int = which[i]
		var todo := []
		match v:
			0: todo = [[lo, "out"]]
			1: todo = [[hi, "out"]]
			2: todo = [[panes[rng.randi_range(0, panes.size() - 1)], "star"]]
			_:
				for p in panes:
					todo.append([p, "out"])
				if panes.size() == 1:
					todo = [[lo, "out"]]
		if panes.size() > 1 and v != 3 and rng.randf() < 0.5:
			# and a crack across the other pane
			var other: Array = hi if todo[0][0] == lo else lo
			todo.append([other, "crack"])
		for job: Array in todo:
			var r: Array = job[0]
			var x0 := float(r[0]) * per.x
			var y0 := float(r[1]) * per.y
			var x1 := float(r[2]) * per.x
			var y1 := float(r[3]) * per.y
			var z := float(r[4]) * per.z + 0.003
			match str(job[1]):
				"out":
					_knocked_out(hole, glass, x0, y0, x1, y1, z, rng)
				"star":
					_starred(hole, glass, x0, y0, x1, y1, z, rng, true)
				"crack":
					_starred(hole, glass, x0, y0, x1, y1, z, rng, false)
	var am := ArrayMesh.new()
	for pair in [[hole, _hole_mat], [glass, _glass_mat]]:
		var st: SurfaceTool = pair[0]
		st.generate_normals()
		var arr := st.commit_to_arrays()
		if (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() > 0:
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			am.surface_set_material(am.get_surface_count() - 1, pair[1])
	return am if am.get_surface_count() > 0 else null


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	load("res://scripts/classic_props.gd")._tri(st, a, b, c, col, Vector3.BACK)


# A thin strip from a to b (in the plane z), `wide` across.
static func _line(st: SurfaceTool, a: Vector2, b: Vector2, wide: float, z: float, col: Color) -> void:
	var d := (b - a)
	if d.length() < 0.0005:
		return
	var s := Vector2(-d.y, d.x).normalized() * wide * 0.5
	_tri(st, Vector3(a.x - s.x, a.y - s.y, z), Vector3(b.x - s.x, b.y - s.y, z), Vector3(b.x + s.x, b.y + s.y, z), col)
	_tri(st, Vector3(a.x - s.x, a.y - s.y, z), Vector3(b.x + s.x, b.y + s.y, z), Vector3(a.x + s.x, a.y + s.y, z), col)


# A pane gone but for the jagged teeth round its frame: deepest hanging from the top, the foot nearly clear.
static func _knocked_out(hole: SurfaceTool, glass: SurfaceTool, x0: float, y0: float, x1: float, y1: float, z: float, rng: RandomNumberGenerator) -> void:
	var w := x1 - x0
	var h := y1 - y0
	var lim := minf(w, h) * 0.38
	var corners := [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]
	var deep := [minf(0.05, lim), minf(0.07, lim), minf(0.13, lim), minf(0.07, lim)]   # bottom, right, top, left
	var poly := PackedVector2Array()
	for e in 4:
		var a: Vector2 = corners[e]
		var b: Vector2 = corners[(e + 1) % 4]
		var along := b - a
		var inward := Vector2(-along.y, along.x).normalized()   # (counter-clockwise round: the left is inside)
		var len := along.length()
		poly.append(a + (inward + (b - a).normalized()) * 0.004)
		var t := rng.randf_range(0.03, 0.08)
		while t < len - 0.05:
			var tooth := float(deep[e]) * pow(rng.randf(), 1.5)
			poly.append(a + along / len * t + inward * maxf(tooth, 0.006))
			var back := t + rng.randf_range(0.012, 0.03)
			if back < len - 0.04:
				poly.append(a + along / len * back + inward * rng.randf_range(0.004, 0.012))
			t = back + rng.randf_range(0.02, 0.07)
	var idx := Geometry2D.triangulate_polygon(poly)
	if idx.is_empty():
		poly = PackedVector2Array([Vector2(x0 + 0.01, y0 + 0.01), Vector2(x1 - 0.01, y0 + 0.01), Vector2(x1 - 0.01, y1 - 0.01), Vector2(x0 + 0.01, y1 - 0.01)])
		idx = Geometry2D.triangulate_polygon(poly)
	for q in range(0, idx.size(), 3):
		var cols := []
		for k in 3:
			var p := poly[idx[q + k]]
			cols.append(DARK)
		var p0 := poly[idx[q]]
		var p1 := poly[idx[q + 1]]
		var p2 := poly[idx[q + 2]]
		_tri(hole, Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), Vector3(p2.x, p2.y, z), cols[0])
	# the broken edge, a bright hairline round the hole
	for k in poly.size():
		_line(glass, poly[k], poly[(k + 1) % poly.size()], 0.0022, z + 0.0006, EDGE)
	# a long shard still hanging from the top, cracked away from the rest
	var sx := rng.randf_range(x0 + w * 0.3, x1 - w * 0.3)
	var top := y1 - 0.004
	var tip := Vector2(sx + rng.randf_range(-0.04, 0.04), top - minf(h * 0.45, rng.randf_range(0.14, 0.3)))
	var a0 := Vector2(sx - rng.randf_range(0.03, 0.06), top)
	var a1 := Vector2(sx + rng.randf_range(0.03, 0.06), top)
	_tri(glass, Vector3(a0.x, a0.y, z + 0.0004), Vector3(a1.x, a1.y, z + 0.0004), Vector3(tip.x, tip.y, z + 0.0004), Color(0.07, 0.085, 0.095))
	_line(glass, a0, tip, 0.002, z + 0.0008, EDGE)
	_line(glass, a1, tip, 0.002, z + 0.0008, EDGE)


# A pane starred where a stone hit it (`hit`: with a hole punched through the middle), or just cracked across.
static func _starred(hole: SurfaceTool, glass: SurfaceTool, x0: float, y0: float, x1: float, y1: float, z: float, rng: RandomNumberGenerator, hit: bool) -> void:
	var w := x1 - x0
	var h := y1 - y0
	var c := Vector2(rng.randf_range(x0 + w * 0.3, x1 - w * 0.3), rng.randf_range(y0 + h * 0.3, y1 - h * 0.3))
	if not hit:
		c = Vector2(x0 if rng.randf() < 0.5 else x1, rng.randf_range(y0 + h * 0.2, y1 - h * 0.2))   # (a crack in from the frame)
	var rays := rng.randi_range(8, 12) if hit else rng.randi_range(2, 3)
	var r0 := rng.randf_range(0.025, 0.045) if hit else 0.0
	if hit:
		var ring := PackedVector2Array()
		var n := rng.randi_range(9, 13)
		for k in n:
			var a := TAU * k / n + rng.randf_range(-0.15, 0.15)
			ring.append(c + Vector2(cos(a), sin(a)) * r0 * rng.randf_range(0.55, 1.15))
		var idx := Geometry2D.triangulate_polygon(ring)
		for q in range(0, idx.size(), 3):
			var p0 := ring[idx[q]]
			var p1 := ring[idx[q + 1]]
			var p2 := ring[idx[q + 2]]
			_tri(hole, Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), Vector3(p2.x, p2.y, z), DARK)
		for k in ring.size():
			_line(glass, ring[k], ring[(k + 1) % ring.size()], 0.002, z + 0.0006, EDGE)
	var box := Rect2(x0 + 0.004, y0 + 0.004, w - 0.008, h - 0.008)
	var ends := []   # where each ray is at the web's rings
	for k in rays:
		var a := TAU * k / rays + rng.randf_range(-0.25, 0.25)
		if not hit:
			a = (0.0 if c.x == x0 else PI) + rng.randf_range(-0.9, 0.9)
		var p := c + Vector2(cos(a), sin(a)) * r0
		var pts := [p]
		var at := []
		var dist := r0
		while box.has_point(p) and pts.size() < 40:
			a += rng.randf_range(-0.22, 0.22)
			var step := rng.randf_range(0.03, 0.07)
			p += Vector2(cos(a), sin(a)) * step
			dist += step
			pts.append(Vector2(clampf(p.x, box.position.x, box.end.x), clampf(p.y, box.position.y, box.end.y)))
			at.append(pts[pts.size() - 1])
			if not hit and dist > maxf(w, h) * rng.randf_range(0.4, 0.8):
				break
		for j in pts.size() - 1:
			_line(glass, pts[j], pts[j + 1], 0.0016, z + 0.0004, CRACK)
		ends.append(at)
	if hit:
		# the web: short cracks joining neighbouring rays, once or twice round
		for ringn in [1, 3]:
			for k in ends.size():
				var ea: Array = ends[k]
				var eb: Array = ends[(k + 1) % ends.size()]
				if ea.size() > ringn and eb.size() > ringn and rng.randf() < 0.75:
					_line(glass, ea[ringn], eb[ringn], 0.0013, z + 0.0004, CRACK.darkened(0.1))


# ---- the lit rooms

const LIT_SHADER := """
shader_type spatial;
render_mode cull_back, shadows_disabled;

// How dark it is (0 day .. 1 night: TownWindows.set_night). A window comes on once it's darker than its own
// switch-on point (UV2.x); till then its triangles collapse to a point and nothing is drawn.
uniform float night = 0.0;
// UV: where in the whole window (0..1, y up). UV2.y: the room's look (whole part) and the window's height over its
// width / 10 (the rest). COLOR: the lamp's colour as seen, alpha the curtain fabric / 8.

uint ih(uint x) {
	x ^= x >> 16u;
	x *= 0x7feb352du;
	x ^= x >> 15u;
	x *= 0x846ca68bu;
	x ^= x >> 16u;
	return x;
}

void vertex() {
	if (UV2.x > night) {
		VERTEX = vec3(0.0);
	}
}

// A curtain hanging down the side x = 0 of the window, gathered by a tie-back at `tie` (0..1 up): its edge.
float drape_edge(float y, float top, float tie, float foot) {
	return y > tie ? mix(top, top * 0.45, 1.0 - smoothstep(tie, 1.0, y)) : mix(foot, top * 0.45, smoothstep(0.0, tie, y));
}

void fragment() {
	vec2 p = UV;
	int look = int(floor(UV2.y));
	float aspect = fract(UV2.y) * 10.0;    // (height over width)
	vec3 lamp = COLOR.rgb;
	int fab = int(COLOR.a * 8.0 + 0.5);
	vec3 cloth = vec3(0.62, 0.16, 0.12);
	if (fab == 1) cloth = vec3(0.2, 0.42, 0.22);
	if (fab == 2) cloth = vec3(0.2, 0.28, 0.58);
	if (fab == 3) cloth = vec3(0.92, 0.84, 0.66);
	if (fab == 4) cloth = vec3(0.82, 0.6, 0.2);
	if (fab == 5) cloth = vec3(0.48, 0.22, 0.42);

	// the room: its far wall lit from a lamp high in the middle, the corners dimmer, darker furniture low down
	vec2 q = (p - vec2(0.5, 0.82)) * vec2(1.0, aspect);
	float fall = 1.0 - 0.6 * smoothstep(0.0, 1.1, length(q) / max(aspect, 0.8));
	vec3 c = lamp * fall;
	float sofa = (1.0 - smoothstep(0.17, 0.19, p.y)) * smoothstep(0.08, 0.1, p.x) * (1.0 - smoothstep(0.9, 0.92, p.x));
	float room = step(1.2, aspect);       // (a shop's wide window: no sofa or picture, they'd be giant)
	c *= 1.0 - sofa * 0.55 * room;
	// a picture frame on the far wall, offset to one side
	vec2 f = (p - vec2(look == 1 ? 0.62 : 0.4, 0.52)) * vec2(1.0, aspect);
	float pic = step(abs(f.x), 0.12) * step(abs(f.y), 0.09) * room;
	float inner = step(abs(f.x), 0.1) * step(abs(f.y), 0.07);
	c = mix(c, mix(lamp * 0.35, lamp * mix(cloth.gbr, vec3(0.55), 0.45) * 0.75, inner), pic);   // (a dark frame, the picture in it)

	// what hangs in the window
	float cover = 0.0;
	vec3 cur = lamp * cloth * 0.75;
	float folds = 0.78 + 0.22 * sin(p.x * 70.0 + sin(p.y * 6.0));
	if (look == 0 || look == 4) {          // a pair of curtains, tied back
		float e = drape_edge(p.y, look == 4 ? 0.18 : 0.26, 0.42, 0.22);
		cover = max(1.0 - smoothstep(e - 0.012, e + 0.012, p.x), 1.0 - smoothstep(e - 0.012, e + 0.012, 1.0 - p.x));
	} else if (look == 1) {                // one curtain, pulled across to the left
		float e = drape_edge(p.y, 0.42, 0.45, 0.34);
		cover = 1.0 - smoothstep(e - 0.012, e + 0.012, p.x);
	} else if (look == 2) {                // a roller blind, half down, with its pull ring
		float b = 0.58;
		cover = step(b, p.y);
		cur = lamp * mix(cloth, vec3(0.95, 0.9, 0.78), 0.6) * 0.62;
		folds = 1.0 - 0.25 * step(p.y, b + 0.025);
		vec2 r = (p - vec2(0.5, b - 0.05)) * vec2(1.0, aspect);
		float ring = step(abs(length(r) - 0.025), 0.006) + step(abs(p.x - 0.5), 0.004) * step(b - 0.03, p.y) * step(p.y, b);
		c = mix(c, lamp * 0.15, clamp(ring, 0.0, 1.0));
	} else {                               // a net curtain over the lower half
		float top = 0.46 + 0.015 * sin(p.x * 48.0);
		cover = (1.0 - step(top, p.y)) * 0.6;
		cur = lamp * 0.95;
		folds = 0.85 + 0.15 * sin(p.x * 120.0);
	}
	if (look == 4) {                       // someone home, standing back in the room
		vec2 s = (p - vec2(0.6, 0.0)) * vec2(1.0, aspect);
		float hy = 0.62 * aspect;
		float head = step(length((s - vec2(0.0, hy)) * vec2(1.0, 0.85)), 0.08);
		float neck = step(abs(s.x), 0.035) * step(s.y, hy - 0.04);
		vec2 b = vec2(abs(s.x), s.y) - vec2(0.1, hy - 0.2);   // (shoulders: a box with its top corners rounded)
		float body = step(length(max(b, 0.0)), 0.07) * step(s.y, hy - 0.13 + 0.0001 + 0.07);
		c = mix(c, lamp * 0.1, max(head, max(neck, body)) * (1.0 - cover));
	}
	c = mix(c, cur * folds, cover);
	ALBEDO = vec3(0.015);
	EMISSION = pow(c, vec3(2.2)) * 1.5;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
"""


static func lit_material() -> ShaderMaterial:
	if _lit_mat == null:
		var sh := Shader.new()
		sh.code = LIT_SHADER
		_lit_mat = ShaderMaterial.new()
		_lit_mat.shader = sh
		_lit_mat.set_shader_parameter("night", _night)
	return _lit_mat


# One quad over each pane of glass of each lit window, just in front of it (the bars between the panes stay as
# they are). UV is where in the whole window, so the curtains run on across both sashes.
static func _lit_mesh(windows: Array, which: Dictionary, per: Vector3) -> ArrayMesh:
	if which.is_empty():
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	var keys := which.keys()
	keys.sort()
	for i: int in keys:
		var w: Array = windows[i]
		var spec: Array = which[i]
		var lamp: Color = spec[0]
		var wx0 := float(w[0]) * per.x
		var wy0 := float(w[1]) * per.y
		var ww := maxf(float(w[2]) * per.x - wx0, 0.01)
		var wh := maxf(float(w[3]) * per.y - wy0, 0.01)
		var look := int(spec[2])
		var col := Color(lamp.r, lamp.g, lamp.b, float(spec[1]) / 8.0)
		var uv2y := float(look) + clampf(wh / ww / 10.0, 0.0, 0.99)
		for r: Array in w[5]:
			var x0 := float(r[0]) * per.x
			var y0 := float(r[1]) * per.y
			var x1 := float(r[2]) * per.x
			var y1 := float(r[3]) * per.y
			var z := float(r[4]) * per.z + 0.0018
			var pts := [Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z)]
			for k in [0, 2, 1, 0, 3, 2]:   # (clockwise seen from the street)
				var v: Vector3 = pts[k]
				st.set_color(col)
				st.set_uv(Vector2((v.x - wx0) / ww, (v.y - wy0) / wh))
				st.set_uv2(Vector2(float(spec[3]), uv2y))
				st.add_vertex(v)
	return st.commit()
