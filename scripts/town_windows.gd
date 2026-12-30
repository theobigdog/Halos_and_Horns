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

# What is seen through the windows (Sara, Dec 13: "There should be a drop down of options for what you see in the
# windows (bookstore, coffee shop, house, hardware store, deli, supermarket, restaurant, etc)"). Piece key "inside"
# (its place here; 0 = the glass shader's own plain rooms, as before). The upper floors of a shop are homes, an
# office's are offices. Drawn by INSIDE_SHADER on one quad per pane, a room seen in depth with its furniture as
# flat layers standing at their own depths in it: no geometry inside the building. New choices go at the END.
const INSIDES := ["Plain rooms (as before)", "House", "Bookstore", "Coffee shop", "Hardware store", "Deli", "Supermarket",
		"Restaurant", "Florist", "Clothes shop", "Office", "Empty (to let)"]

static var _atlas_img: Image
static var _meshes := {}
static var _lit_mat: ShaderMaterial
static var _inside_mat: ShaderMaterial
static var _night := 0.0
static var _night_no := 0      # which night it is (which windows are lit tonight): night_number()
static var _round_seed := 0    # the round's seed (main.gd), for maps whose time of day stands still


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


# Which windows are broken and which can light up: [{window number: variant}, {window number: [lamp, fabric,
# style, switch-on, tonight's id]}]. Shop windows are never broken (their lettering and cards hang in front of the
# glass). Every whole window can light up; WHICH ones do is decided night by night in the shader from the window's
# id and the night's number (Sara, Dec 13: "some of the windows in a building are on at random, but not all of them
# every night"), so the same windows on every screen, and they only change while it is day.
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
		for i in windows.size():
			rng.randf()   # (was the window's one fixed on/off: kept so the lamps and curtains stay as they were)
			var lamp: Color = TV if rng.randf() < 0.08 else LAMPS[rng.randi_range(0, LAMPS.size() - 1)]
			var spec := [lamp, rng.randi_range(0, 5), rng.randi_range(0, 4), rng.randf_range(0.42, 0.85), 0]
			if float(windows[i][2]) - float(windows[i][0]) > 0.3 and int(spec[2]) == 4:
				spec[2] = 2   # (nobody standing in a shop window: they'd be giants)
			spec[4] = ((seed * 31 + i * 7919) & 0xffff) % 997 + 1   # (which nights it's on: LIT_SHADER `tonight`)
			if out_b.has(i):
				continue
			out_l[i] = spec
	return [out_b, out_l]


# ---------------- dressing ----------------

# The broken glass, the lit rooms and the chosen inside for one building, as one node to hang on its mesh (or null:
# nothing asked for).
static func dress(windows: Array, per: Vector3, piece: Dictionary, copy: int) -> Node3D:
	var broken: bool = piece.get("broken", false) == true
	var lit: bool = piece.get("lit", false) == true
	var inside := clampi(int(piece.get("inside", 0)), 0, INSIDES.size() - 1)
	if windows.is_empty() or not (broken or lit or inside > 0):
		return null
	var seed := seed_of(piece, copy)
	# (keyed by the windows themselves, not just how many: two buildings with as many windows got each other's glass)
	var key := "%d|%s|%d|%s|%s|%d" % [hash(str(windows)), str(per.snapped(Vector3.ONE * 0.001)), seed, broken, lit, inside]
	if not _meshes.has(key):
		var which := pick(windows, seed, broken, lit or inside > 0)
		if inside > 0:   # (the chosen inside draws its own lit rooms)
			_meshes[key] = [_broken_mesh(windows, which[0], per, seed), _inside_mesh(windows, which[0], which[1], per, inside, lit)]
		else:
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
		mi.name = "Inside" if inside > 0 else "Lit"
		mi.mesh = meshes[1]
		mi.material_override = inside_material() if inside > 0 else lit_material()
		mi.set_meta("no_grime", true)
		mi.set_meta("no_collide", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return root


# graphics.gd: how dark it is (0 day, about 0.25 at dusk, 1 night). Lit windows come on between 0.42 and 0.85.
# Which ones are on goes by night_number(), taken afresh only while it is light (no window switches after dark).
static func set_night(n: float) -> void:
	_night = n
	if n < 0.3 or _night_no == 0:
		_night_no = night_number()
	for m in [_lit_mat, _inside_mat]:
		if m != null:
			(m as ShaderMaterial).set_shader_parameter("night", n)
			(m as ShaderMaterial).set_shader_parameter("night_no", float(_night_no))


# main.gd at every round's start (the same seed on every screen): on a map whose time stands still, each round is a
# new night, with other windows lit.
static func set_round(seed: int) -> void:
	_round_seed = seed
	var was := _night_no
	_night_no = night_number()
	if _night_no != was:
		set_night(_night)


# Which night it is, the same on every screen: on a day/night cycle the cycle's count (graphics.gd's own clock: it
# turns over in the middle of the day), otherwise the round. Never 0.
static func night_number() -> int:
	var n := _round_seed
	var tree := Engine.get_main_loop() as SceneTree
	var g = tree.current_scene.get("graphics") if tree != null and tree.current_scene != null else null
	if g != null and is_instance_valid(g) and float(g.get("day_cycle")) > 0.0:
		var start := float(["day", "dusk", "night", "dawn"].find(str(g.get("time_of_day")))) / 4.0
		n = int(floor(maxf(start, 0.0) + Time.get_unix_time_from_system() / (float(g.get("day_cycle")) * 60.0)))
	return (absi(n) % 999983) + 1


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
// switch-on point (the fraction of UV2.x), and only on the nights it is on: its id (UV2.x's whole part) and the
// night's number (night_no, which only changes by day) decide, about 45 in 100 nights. Till then its triangles
// collapse to a point and nothing is drawn.
uniform float night = 0.0;
uniform float night_no = 1.0;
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
	uint id = uint(UV2.x);
	float tonight = float(ih(id * 2654435761u ^ uint(night_no) * 40503u ^ 0x68e31dau) & 0xffffu) / 65535.0;
	if (fract(UV2.x) > night || tonight > 0.45) {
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
	EMISSION = pow(max(c, vec3(0.0)), vec3(2.2)) * 1.5;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
"""


static func lit_material() -> ShaderMaterial:
	if _lit_mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(LIT_SHADER)
		_lit_mat = ShaderMaterial.new()
		_lit_mat.shader = sh
		_lit_mat.set_shader_parameter("night", _night)
		_lit_mat.set_shader_parameter("night_no", float(maxi(_night_no, 1)))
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
				st.set_uv2(Vector2(float(spec[4]) + float(spec[3]), uv2y))   # (tonight's id + switch-on)
				st.add_vertex(v)
	return st.commit()


# ---- the chosen insides (INSIDES)

# One quad over each pane of every whole window (a knocked-out pane keeps its dark hole), just in front of the glass,
# and over the window's extra glass (w[6]: a shop's transom lights, which are the same room seen higher up; RL Dec 16:
# without them the glass's own old room showed at the top of every shop window).
# UV: where in the whole window (the transoms above 1); UV2: the window's size in metres; COLOR: its lamp (as seen)
# and a random 0..1 (alpha); CUSTOM0: the inside, the switch-on darkness (9: never lit), tonight's id, 1 upstairs;
# CUSTOM1: this pane's own corners in metres from the window's (x0, y0, x1, y1: the film of dirt follows its frame).
# `lights`: "lit".
static func _inside_mesh(windows: Array, broken: Dictionary, which: Dictionary, per: Vector3, inside: int, lights: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_normal(Vector3.BACK)
	var any := false
	for i in windows.size():
		if broken.has(i) and int(broken[i]) != 2:
			continue   # (a pane knocked out: the hole shows the dark room behind)
		var w: Array = windows[i]
		var spec: Array = which.get(i, [LAMPS[0], 0, 0, 0.6, i + 1])
		var lamp: Color = spec[0] if inside != 10 else Color(0.92, 0.96, 1.0)   # (an office: cool tubes)
		var wx0 := float(w[0]) * per.x
		var wy0 := float(w[1]) * per.y
		var ww := maxf(float(w[2]) * per.x - wx0, 0.01)
		var wh := maxf(float(w[3]) * per.y - wy0, 0.01)
		var r := float((int(spec[4]) * 7349 + i * 131) % 1000) / 1000.0
		var info := Color(float(inside), float(spec[3]) if lights else 9.0, float(spec[4]), 1.0 if wy0 > 2.6 else 0.0)
		var glass: Array = (w[5] as Array) + ((w[6] as Array) if w.size() > 6 else [])
		for pr: Array in glass:
			var x0 := float(pr[0]) * per.x
			var y0 := float(pr[1]) * per.y
			var x1 := float(pr[2]) * per.x
			var y1 := float(pr[3]) * per.y
			var z := float(pr[4]) * per.z + 0.0018
			var pts := [Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z)]
			var own := Color(x0 - wx0, y0 - wy0, x1 - wx0, y1 - wy0)
			for k in [0, 2, 1, 0, 3, 2]:   # (clockwise seen from the street)
				var v: Vector3 = pts[k]
				st.set_color(Color(lamp.r, lamp.g, lamp.b, r))
				st.set_uv(Vector2((v.x - wx0) / ww, (v.y - wy0) / wh))
				st.set_uv2(Vector2(ww, wh))
				st.set_custom(0, info)
				st.set_custom(1, own)
				st.add_vertex(v)
				any = true
	return st.commit() if any else null


static func inside_material() -> ShaderMaterial:
	if _inside_mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(INSIDE_SHADER)
		_inside_mat = ShaderMaterial.new()
		_inside_mat.shader = sh
		_inside_mat.set_shader_parameter("night", _night)
		_inside_mat.set_shader_parameter("night_no", float(maxi(_night_no, 1)))
	return _inside_mat


const INSIDE_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_back, shadows_disabled;

// A shop or room seen through a town building's window (town_windows.gd INSIDES): the room is a box found along the
// line of sight (back wall, side walls, floor, ceiling), its furniture flat cut-outs standing at their own depths in
// it, drawn far to near. Glass-like on top (the same gloss as the building's own glass). Lit from inside at night
// on the nights this window is on (night_no, as LIT_SHADER), switching on only at dusk; shops are lit a little by
// day. Every pattern fades to its average where a pixel covers more than its detail (no shimmer at a distance).
// Colours written as seen, made linear once at the end.
uniform float night = 0.0;
uniform float night_no = 1.0;

varying vec3 cam;
varying vec3 lp;
varying flat vec4 inf; // CUSTOM0: inside, switch-on (9 never), tonight's id, upstairs (flat: a smooth 6.9999995 is id 6 at scattered pixels)
varying vec4 pane;     // CUSTOM1: this pane's corners in metres from the window's
varying float lit_now;

uint ih(uint x) {
	x ^= x >> 16u;
	x *= 0x7feb352du;
	x ^= x >> 15u;
	x *= 0x846ca68bu;
	x ^= x >> 16u;
	return x;
}
float hu(uint x) { return float(ih(x) & 0xffffu) / 65535.0; }
float hc(float a, float b, uint s) { return hu(uint(int(floor(a))) * 73856093u ^ uint(int(floor(b))) * 19349663u ^ s); }

float cov(float sd, float px) { return clamp(0.5 - sd / max(px, 1e-5), 0.0, 1.0); }
float sdbox(vec2 q, vec2 c, vec2 h) { vec2 e = abs(q - c) - h; return length(max(e, 0.0)) + min(max(e.x, e.y), 0.0); }
float sdcirc(vec2 q, vec2 c, float r) { return length(q - c) - r; }
float sdseg(vec2 q, vec2 a, vec2 b) { vec2 pa = q - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
// 1 where a pattern `f` metres fine still reads, easing to 0 (its average) as pixels grow past it
float fine(float f, float px) { return 1.0 - smoothstep(f * 0.35, f * 0.9, px); }
// thin lines every `stp` (boards, tiles, grout), w wide; their average where too fine to see
float lines(float x, float stp, float w, float px) {
	float d = abs(fract(x / stp + 0.5) - 0.5) * stp;
	return mix(w / stp, cov(d - w * 0.5, px), fine(stp, px));
}

const vec3 BOOKS[6] = vec3[6](vec3(0.55, 0.12, 0.1), vec3(0.14, 0.3, 0.2), vec3(0.14, 0.2, 0.42), vec3(0.5, 0.36, 0.2), vec3(0.85, 0.8, 0.66), vec3(0.3, 0.12, 0.3));
const vec3 GOODS[6] = vec3[6](vec3(0.9, 0.2, 0.15), vec3(0.95, 0.75, 0.15), vec3(0.2, 0.45, 0.85), vec3(0.25, 0.65, 0.3), vec3(0.95, 0.95, 0.9), vec3(0.95, 0.5, 0.15));
const vec3 FLOWERS[6] = vec3[6](vec3(0.92, 0.2, 0.3), vec3(0.98, 0.85, 0.2), vec3(0.95, 0.55, 0.7), vec3(0.6, 0.3, 0.75), vec3(0.98, 0.97, 0.92), vec3(0.95, 0.45, 0.15));
const vec3 CLOTH[6] = vec3[6](vec3(0.15, 0.2, 0.35), vec3(0.75, 0.2, 0.2), vec3(0.9, 0.88, 0.82), vec3(0.3, 0.45, 0.3), vec3(0.85, 0.65, 0.4), vec3(0.2, 0.2, 0.22));

// Shelving along a wall: q = (along, up) in metres. Rows `row` apart from y0 to y1, a board at each row's foot,
// items in cells `cw` wide. kind 0 books, 1 groceries, 2 paint tins, 4 folded clothes. a = covered.
vec4 shelves(vec2 q, float y0, float y1, float row, float cw, int kind, vec3 wood, uint s, float px) {
	if (q.y < y0 - 0.03 || q.y > y1) return vec4(0.0);
	float ry = (q.y - y0) / row;
	float iy = floor(ry);
	float ly = fract(ry) * row;          // height above this row's board
	float board = cov(ly - 0.025, px);
	float cx = q.x / cw;
	float hx = hc(cx, iy, s);
	float hy = hc(cx + 17.0, iy, s ^ 0x51u);
	float hz = hc(cx + 31.0, iy, s ^ 0x99u);
	float fx = (fract(cx) - 0.5) * cw;
	vec3 ic = kind == 0 ? BOOKS[int(hx * 5.99)] : (kind == 4 ? CLOTH[int(hx * 5.99)] : GOODS[int(hx * 5.99)]);
	float wdt = kind == 0 ? 0.42 + 0.06 * hy : (kind == 2 ? 0.36 : 0.44);
	float hgt = row * (kind == 0 ? 0.62 + 0.28 * hy : (kind == 1 ? 0.5 + 0.35 * hy : (kind == 2 ? 0.55 : 0.3 + 0.3 * hy)));
	float gap = step(kind == 2 || kind == 4 ? 0.75 : 0.9, hz);   // (now and then a space)
	float item = cov(sdbox(vec2(fx, ly), vec2(0.0, 0.025 + hgt * 0.5), vec2(wdt * cw, hgt * 0.5)), px) * (1.0 - gap);
	vec3 shade = ic;
	if (kind == 0) shade = mix(ic, min(ic * 1.5 + 0.1, vec3(1.0)), cov(abs(ly - 0.025 - hgt * 0.8) - 0.008, px) * fine(0.02, px));   // a title band
	if (kind == 1) shade = mix(ic, vec3(0.97), cov(abs(ly - 0.025 - hgt * 0.45) - hgt * 0.12, px) * fine(0.03, px));                  // a label
	if (kind == 2) shade = mix(vec3(0.62, 0.63, 0.66), ic, step(abs(ly - 0.025 - hgt * 0.5), hgt * 0.32));                              // tin and label
	if (kind == 4) shade = ic * (0.85 + 0.15 * step(0.5, fract((ly - 0.025) / 0.05)) * fine(0.05, px));                                // folds
	vec3 back = wood * 0.55;
	vec3 avg = kind == 0 ? vec3(0.4, 0.26, 0.2) : vec3(0.65, 0.5, 0.4);
	vec3 c = mix(mix(back, avg, 0.6), mix(back, shade, item), fine(cw, px));
	c = mix(c, wood, board);
	return vec4(c, 1.0);
}

// The room's own surfaces. which: 0 back wall, 1 side wall, 2 floor, 3 ceiling; q: (along, up) on a wall, (across, in)
// on the floor or ceiling; h: the room's height.
vec3 room(int th, int which, vec2 q, float h, float r, uint s, float px) {
	vec3 wall = mix(vec3(0.84, 0.79, 0.68), mix(vec3(0.66, 0.74, 0.68), vec3(0.8, 0.67, 0.62), step(0.5, r)), step(0.33, r));
	float boards = lines(q.x, 0.14, 0.006, px);
	if (which == 2) {
		vec3 c = vec3(0.45, 0.32, 0.2) * (1.0 - 0.35 * boards);
		if (th == 4) c = vec3(0.6, 0.6, 0.58);
		if (th == 5) { float ch = mod(floor(q.x / 0.3) + floor(q.y / 0.3), 2.0); c = mix(mix(vec3(0.92, 0.91, 0.88), vec3(0.12), ch), vec3(0.52), 1.0 - fine(0.3, px)); }
		if (th == 6) c = vec3(0.86, 0.86, 0.84) * (1.0 - 0.25 * max(lines(q.x, 0.5, 0.008, px), lines(q.y, 0.5, 0.008, px)));
		if (th == 3) c = vec3(0.28, 0.18, 0.12) * (1.0 - 0.3 * boards);
		if (th == 7) {   // honey parquet, short boards laid in staggered rows
			float row = floor(q.y / 0.1);
			float sx = q.x + mod(row, 2.0) * 0.21;
			float tone = mix(0.92, 0.8 + 0.3 * hc(sx / 0.42, row, s ^ 0x77u), fine(0.1, px));
			c = vec3(0.64, 0.43, 0.24) * tone * (1.0 - 0.35 * max(lines(q.y, 0.1, 0.005, px), lines(sx, 0.42, 0.005, px)));
		}
		if (th == 8) c = vec3(0.62, 0.36, 0.26) * (1.0 - 0.3 * max(lines(q.x, 0.3, 0.01, px), lines(q.y, 0.3, 0.01, px)));
		if (th == 9) c = vec3(0.74, 0.62, 0.48) * (1.0 - 0.25 * boards);
		if (th == 10) c = vec3(0.36, 0.4, 0.46);
		if (th == 11) c = vec3(0.55, 0.45, 0.34) * (1.0 - 0.35 * boards);
		if (th == 1 && abs(q.x) < 1.1 && q.y > 1.0 && q.y < 3.0) c = mix(c, mix(vec3(0.55, 0.2, 0.18), vec3(0.25, 0.32, 0.5), step(0.5, r)), 0.85);   // a rug
		return c;
	}
	if (which == 3) {
		vec3 c = vec3(0.9, 0.88, 0.84);
		if (th == 3) c = vec3(0.44, 0.4, 0.37) * (1.0 - 0.3 * lines(q.y, 0.45, 0.06, px));   // warm charcoal, its joists showing (the transoms look up at it)
		if (th == 7) c = mix(vec3(0.92, 0.86, 0.72), vec3(0.3, 0.18, 0.1), cov(abs(fract(q.y / 1.1) - 0.5) * 1.1 - 0.08, px));   // dark beams
		if (th == 4 || th == 6 || th == 10) {
			float tube = cov(abs(fract(q.y / 1.6) - 0.5) * 1.6 - 0.07, px) * cov(abs(q.x) - 0.9, px);
			c = mix(c, vec3(1.0), tube);
			if (th == 10) c *= 1.0 - 0.2 * max(lines(q.x, 0.6, 0.01, px), lines(q.y, 0.6, 0.01, px));
		}
		return c;
	}
	// walls
	float y = q.y;
	vec3 c = wall;
	if (th == 1) c = wall * (1.0 - 0.06 * step(0.5, fract(q.x / 0.12)) * fine(0.12, px));                                    // striped paper
	if (th == 2) { vec4 bk = shelves(q, 0.08, h - 0.15, 0.34, 0.034, 0, vec3(0.34, 0.21, 0.12), s, px); return mix(vec3(0.27, 0.17, 0.1), bk.rgb, bk.a); }                       // books to the ceiling
	if (th == 3) {
		c = y < 1.0 ? vec3(0.42, 0.28, 0.18) * (1.0 - 0.3 * lines(q.x, 0.12, 0.006, px)) : mix(vec3(0.86, 0.8, 0.68), vec3(0.36, 0.56, 0.56), step(0.5, r));
		if (which == 0) {   // the chalk menu
			vec2 mq = q - vec2(0.0, 1.95);
			float board = cov(sdbox(mq, vec2(0.0), vec2(1.0, 0.42)), px);
			float chalk = cov(abs(fract(mq.y / 0.09) - 0.5) * 0.09 - 0.008, px) * step(abs(mq.x), 0.85) * step(abs(mq.y), 0.34) * step(0.3, hc(mq.x / 0.25, mq.y / 0.09, s));
			c = mix(c, mix(vec3(0.12, 0.14, 0.13), vec3(0.85, 0.85, 0.8), chalk * fine(0.09, px) * 0.8), board);
		}
	}
	if (th == 4) {
		c = vec3(0.72, 0.6, 0.42) * (1.0 - 0.45 * cov(length(fract(q / 0.05) - 0.5) * 0.05 - 0.006, px) * fine(0.05, px));   // pegboard
		float tool = cov(sdbox(vec2(mod(q.x, 0.35) - 0.175, mod(y, 0.4) - 0.2), vec2(0.0), vec2(0.015, 0.12)), px) * step(0.4, hc(q.x / 0.35, y / 0.4, s)) * step(y, 2.3) * step(0.5, y);
		c = mix(c, vec3(0.22, 0.24, 0.27), tool);
		if (which == 1 || abs(q.x) > 1.6) { vec4 sh = shelves(q, 0.1, 2.2, 0.42, 0.2, 2, vec3(0.55, 0.55, 0.58), s, px); c = mix(c, sh.rgb, sh.a); }
		c = mix(c, vec3(0.95, 0.5, 0.12), step(2.45, y) * step(y, 2.75));                                                     // the orange band
	}
	if (th == 5) {
		c = vec3(0.93, 0.93, 0.89) * (1.0 - 0.18 * max(lines(q.x, 0.15, 0.005, px), lines(y, 0.075, 0.005, px)));         // white tiles
		if (which == 0) c = mix(c, vec3(0.15, 0.13, 0.12), cov(sdbox(q, vec2(0.0, 2.35), vec2(1.3, 0.25)), px));          // the menu board
	}
	if (th == 6) {
		c = vec3(0.94, 0.94, 0.92);
		vec4 sh = shelves(q, 0.12, 1.95, 0.4, 0.15, 1, vec3(0.75, 0.76, 0.78), s, px);
		c = mix(c, sh.rgb, sh.a);
		if (which == 0) c = mix(c, vec3(0.2, 0.55, 0.3), step(2.1, y) * step(y, 2.45));
	}
	if (th == 7) {
		// a bistro (RL, Dec 16: the old dark red room didn't read as anything): warm plaster over panelled wainscot,
		// an open kitchen pass in the back wall with the chef at work under heat lamps, a knife-and-fork sign over it,
		// wine racks either side; mirrors and sconces down the side walls
		vec3 wood = vec3(0.36, 0.2, 0.11);
		vec3 plaster = mix(vec3(0.94, 0.85, 0.66), vec3(0.9, 0.76, 0.58), step(0.5, r));
		float inset = cov(sdbox(vec2((fract(q.x / 0.6) - 0.5) * 0.6, y), vec2(0.0, 0.55), vec2(0.22, 0.33)), px) * fine(0.6, px);
		c = y < 1.05 ? wood * (1.0 - 0.22 * inset) : plaster;
		c = mix(c, wood * 1.5, cov(abs(y - 1.05) - 0.025, px));                                                             // the dado rail
		c = mix(c, wood, cov(h - 0.14 - y, px));                                                          // cornice
		if (which == 0) {
			float ax = abs(q.x);
			// wine racks: a lattice of bottle ends, foil caps catching the light
			if (ax > 1.6 && ax < 2.75 && y > 0.12 && y < 2.3) {
				vec2 cell = vec2(q.x / 0.12, (y - 0.12) / 0.12);
				vec2 f = (fract(cell) - 0.5) * 0.12;
				float hb = hc(cell.x, cell.y, s ^ 0x31u);
				float bottle = cov(length(f) - 0.04, px) * step(0.12, hb);
				float cap = cov(length(f) - 0.016, px) * step(0.12, hb);
				vec3 glass = hb < 0.6 ? vec3(0.1, 0.26, 0.13) : vec3(0.3, 0.06, 0.08);
				vec3 rack = mix(wood * 0.55, mix(glass, mix(vec3(0.85, 0.7, 0.3), vec3(0.75, 0.12, 0.1), step(0.55, hb)), cap), bottle);
				c = mix(mix(wood * 0.5, vec3(0.22, 0.12, 0.1), 0.3), rack, fine(0.12, px));
			}
			// the kitchen pass
			float hole = cov(sdbox(q, vec2(0.0, 1.65), vec2(1.25, 0.55)), px);
			if (hole > 0.0) {
				vec3 k = vec3(0.78, 0.8, 0.8) * (1.0 - 0.18 * max(lines(q.x, 0.15, 0.006, px), lines(y, 0.15, 0.006, px))) * 0.8;   // tiles
				k = mix(k, vec3(0.62, 0.64, 0.66), cov(y - 1.5, px) * cov(1.38 - y, px));                                     // the range's top
				k = mix(k, vec3(0.3, 0.31, 0.33), cov(sdbox(q, vec2(0.0, 2.14), vec2(1.25, 0.06)), px));                       // the hood
				// the chef: white jacket, a tall toque
				float cx = (r - 0.5) * 1.4;
				float coat = cov(sdbox(q, vec2(cx, 1.42), vec2(0.17, 0.3)) - 0.04, px);
				float head = cov(sdcirc(q, vec2(cx, 1.86), 0.095), px);
				float toque = max(cov(sdbox(q, vec2(cx, 2.0), vec2(0.085, 0.07)), px), cov(sdcirc(q * vec2(1.0, 1.3), vec2(cx, 2.09 * 1.3), 0.12), px));
				float arm = cov(sdseg(q, vec2(cx + 0.17, 1.6), vec2(cx + 0.36, 1.26)) - 0.05, px);
				float buttons = cov(length(vec2(abs(q.x - cx) - 0.06, fract((y - 1.2) / 0.1) * 0.1 - 0.05)) - 0.012, px) * step(1.2, y) * step(y, 1.62) * fine(0.1, px);
				k = mix(k, vec3(0.95, 0.95, 0.93), max(coat, arm));
				k = mix(k, vec3(0.55, 0.55, 0.56), buttons * coat);
				k = mix(k, vec3(0.86, 0.64, 0.5), head);
				k = mix(k, vec3(0.98), toque);
				// the pass shelf and the plates waiting on it
				float shelf = cov(sdbox(q, vec2(0.0, 1.14), vec2(1.3, 0.035)), px);
				float pxs = (fract(q.x / 0.45) - 0.5) * 0.45;
				float ps = step(0.3, hc(q.x / 0.45, 7.0, s)) * step(abs(q.x), 1.15);
				float plate = cov(sdbox(vec2(pxs, y), vec2(0.0, 1.186), vec2(0.12, 0.011)) - 0.004, px) * ps;
				float food = cov(sdcirc(vec2(pxs, y - 1.19) * vec2(1.0, 1.6), vec2(0.0), 0.07), px) * step(1.19, y) * ps;
				vec3 fc = mix(vec3(0.95, 0.75, 0.32), vec3(0.5, 0.27, 0.15), step(0.6, hc(q.x / 0.45, 8.0, s)));
				k = mix(k, vec3(0.75, 0.77, 0.8), shelf);
				k = mix(k, vec3(0.97), plate);
				k = mix(k, fc, food);
				// heat lamps over the pass
				for (int i = -1; i <= 1; i++) {
					vec2 lq = q - vec2(float(i) * 0.8, 2.06);
					k = mix(k, vec3(0.15), cov(abs(lq.x) - 0.006, px) * step(0.0, lq.y) * step(lq.y, 0.1));
					k = mix(k, vec3(1.0, 0.62, 0.28), cov(sdcirc(lq * vec2(1.0, 1.8), vec2(0.0), 0.08), px));
				}
				c = mix(c, k, hole);
			}
			c = mix(c, wood * 1.3, cov(abs(sdbox(q, vec2(0.0, 1.65), vec2(1.25, 0.55))) - 0.035, px));                  // its frame
			// the sign over it: a plate between a fork and a knife, gilt on green
			vec2 e = q - vec2(0.0, min(2.62, h - 0.42));
			float board = cov(sdcirc(e * vec2(0.7, 1.0), vec2(0.0), 0.24), px);
			float rim = cov(abs(sdcirc(e * vec2(0.7, 1.0), vec2(0.0), 0.215)) - 0.008, px);
			float dish = cov(abs(sdcirc(e, vec2(0.0), 0.12)) - 0.012, px) + cov(abs(sdcirc(e, vec2(0.0), 0.075)) - 0.006, px);
			float fork = max(cov(sdbox(e, vec2(-0.21, -0.04), vec2(0.009, 0.1)), px),
					cov(sdbox(vec2((fract((e.x + 0.21) / 0.022 + 0.5) - 0.5) * 0.022, e.y), vec2(0.0, 0.08), vec2(0.004, 0.04)), px) * step(abs(e.x + 0.21), 0.033));
			float knife = max(cov(sdbox(e, vec2(0.21, -0.05), vec2(0.009, 0.09)), px), cov(sdbox(e, vec2(0.214, 0.07), vec2(0.016, 0.07)) - 0.006, px));
			c = mix(c, vec3(0.12, 0.3, 0.2), board);
			c = mix(c, vec3(0.92, 0.76, 0.36), clamp(rim + dish + fork + knife, 0.0, 1.0) * board);
		} else {
			// mirrors in gilt frames down the side walls, a sconce between each
			vec2 m = vec2(mod(q.x, 2.4) - 1.2, y - 1.75);
			float frame = cov(sdbox(m, vec2(0.0), vec2(0.55, 0.5)), px);
			float glass = cov(sdbox(m, vec2(0.0), vec2(0.49, 0.44)), px);
			vec3 seen = mix(plaster * 0.85, vec3(0.98, 0.9, 0.7), 0.35 + 0.25 * cov(abs(m.x + m.y * 0.6 - 0.1) - 0.04, px));
			c = mix(c, vec3(0.82, 0.64, 0.3), frame);
			c = mix(c, seen, glass);
			vec2 sc = vec2(mod(q.x + 1.2, 2.4) - 1.2, y - 1.85);
			c = mix(c, vec3(0.72, 0.55, 0.28), cov(sdbox(sc, vec2(0.0, -0.1), vec2(0.012, 0.08)), px));
			c = mix(c, vec3(1.0, 0.86, 0.56), cov(sdcirc(sc * vec2(1.0, 0.75), vec2(0.0), 0.06), px));
		}
	}
	if (th == 8) {
		c = vec3(0.9, 0.92, 0.86);
		if (y > 0.3 && y < 1.6) {   // tiers of zinc buckets, each full of one kind of flower
			float ry = (y - 0.3) / 0.65;
			float ly = fract(ry) * 0.65;
			float cell = floor(q.x / 0.3);
			vec3 fc = FLOWERS[int(hc(cell, floor(ry), s) * 5.99)];
			float lx = (fract(q.x / 0.3) - 0.5) * 0.3;
			float bucket = cov(sdbox(vec2(lx, ly), vec2(0.0, 0.14), vec2(0.1, 0.12)), px);
			float bloom = cov(sdcirc(vec2(lx, ly) * vec2(0.8, 1.3), vec2(0.0, 0.37), 0.11), px);
			c = mix(c, vec3(0.5, 0.36, 0.24), cov(ly - 0.02, px));
			c = mix(c, mix(vec3(0.6, 0.62, 0.66), fc * (0.8 + 0.2 * hc(q.x / 0.03, y / 0.03, s) * fine(0.03, px)), bloom), max(bucket, bloom));
		}
	}
	if (th == 9) {
		c = vec3(0.95, 0.93, 0.9);
		if (which == 0) { vec4 sh = shelves(q, 0.1, 2.0, 0.38, 0.36, 4, vec3(0.85, 0.82, 0.78), s, px); c = mix(c, sh.rgb, sh.a); }
	}
	if (th == 10) {
		c = vec3(0.82, 0.84, 0.86);
		if (which == 0) {
			c = mix(c, vec3(0.97), cov(sdbox(q, vec2(-0.4, 1.5), vec2(0.8, 0.45)), px));                                    // whiteboard
			c = mix(c, vec3(0.5, 0.52, 0.56) * (1.0 - 0.4 * lines(y, 0.33, 0.01, px)), cov(sdbox(q, vec2(1.6, 0.66), vec2(0.25, 0.66)), px));   // filing cabinet
		}
	}
	if (th == 11) c = vec3(0.8, 0.77, 0.72) * (0.9 + 0.1 * hc(q.x / 0.7, y / 0.5, s));                                       // bare plaster, patched
	if (th == 1 && which == 0) {
		vec2 b = q - vec2((r - 0.5) * 1.2, 1.55);
		float frame = cov(sdbox(b, vec2(0.0), vec2(0.34, 0.26)), px);
		c = mix(c, mix(vec3(0.3, 0.2, 0.12), mix(vec3(0.4, 0.55, 0.62), vec3(0.45, 0.5, 0.3), smoothstep(-0.05, 0.05, b.y)), cov(sdbox(b, vec2(0.0), vec2(0.29, 0.21)), px)), frame);
	}
	return c;
}

// A restaurant table at cx, laid for two (q as layer()): a red-checked cloth, plates of food, a bottle of wine and two
// glasses, a bentwood chair at each end, a green enamel lamp hanging over it.
vec4 table7(vec2 q, float cx, float h, uint s, float px, inout float glow) {
	float x = q.x - cx;
	float y = q.y;
	float ax = abs(x);
	vec3 wood = vec3(0.24, 0.13, 0.07);
	float chair = max(max(cov(sdbox(vec2(ax, y), vec2(0.62, 0.46), vec2(0.17, 0.025)), px), cov(sdbox(vec2(ax, y), vec2(0.5, 0.23), vec2(0.015, 0.23)), px)),
			max(cov(sdbox(vec2(ax, y), vec2(0.77, 0.47), vec2(0.016, 0.47)), px), cov(abs(sdcirc(vec2(ax, y), vec2(0.72, 0.9), 0.06)) - 0.013, px)));
	vec4 o = vec4(wood, chair);
	float foot = max(cov(sdbox(vec2(x, y), vec2(0.0, 0.22), vec2(0.03, 0.22)), px), cov(sdbox(vec2(x, y), vec2(0.0, 0.02), vec2(0.22, 0.02)), px));
	o = mix(o, vec4(vec3(0.12), 1.0), foot);
	float cloth = cov(sdbox(vec2(x, y), vec2(0.0, 0.6), vec2(0.5 + (0.78 - y) * 0.08, 0.18)) - 0.01, px);
	float chk = mod(floor(x / 0.07) + floor((y - 0.78) / 0.07), 2.0);
	vec3 cc = mix(vec3(0.87, 0.53, 0.48), mix(vec3(0.97, 0.95, 0.9), vec3(0.78, 0.12, 0.1), chk), fine(0.07, px));
	cc *= 0.9 + 0.1 * mix(0.5, sin(x * 40.0) * 0.5 + 0.5, fine(0.15, px)) * step(y, 0.74);   // the drape's folds
	o = mix(o, vec4(cc, 1.0), cloth);
	for (int i = -1; i <= 1; i += 2) {
		float side = float(i);
		float plate = cov(sdbox(vec2(x - side * 0.28, y), vec2(0.0, 0.79), vec2(0.13, 0.011)) - 0.004, px);
		float food = cov(sdcirc(vec2(x - side * 0.28, y - 0.795) * vec2(1.0, 1.7), vec2(0.0), 0.075), px) * step(0.795, y);
		float hf = hc(cx * 3.0 + side, 2.0, s);
		vec3 fc = hf < 0.4 ? vec3(0.96, 0.78, 0.34) : (hf < 0.7 ? vec3(0.5, 0.26, 0.14) : vec3(0.35, 0.62, 0.24));
		float garnish = cov(sdcirc(vec2(x - side * 0.28 - 0.02, y - 0.84), vec2(0.0), 0.022), px) * food;
		o = mix(o, vec4(vec3(0.97), 1.0), plate);
		o = mix(o, vec4(fc, 1.0), food);
		o = mix(o, vec4(hf < 0.4 ? vec3(0.8, 0.15, 0.1) : vec3(0.3, 0.6, 0.2), 1.0), garnish);
		// a glass of red
		vec2 gq = vec2(x - side * 0.11, y);
		float bowl = cov(sdcirc(gq * vec2(1.0, 0.8), vec2(0.0, 0.93 * 0.8), 0.042), px);
		float wine = bowl * cov(0.925 - y, px);
		float stem = max(cov(sdbox(gq, vec2(0.0, 0.84), vec2(0.004, 0.06)), px), cov(sdbox(gq, vec2(0.0, 0.782), vec2(0.03, 0.004)), px));
		o = mix(o, vec4(vec3(0.85, 0.88, 0.9), 1.0), max(stem, bowl) * 0.55);
		o = mix(o, vec4(vec3(0.5, 0.05, 0.1), 1.0), wine);
	}
	// the bottle
	float bottle = max(cov(sdbox(vec2(x, y), vec2(0.0, 0.9), vec2(0.04, 0.11)) - 0.012, px), cov(sdbox(vec2(x, y), vec2(0.0, 1.07), vec2(0.014, 0.07)), px));
	float label = cov(sdbox(vec2(x, y), vec2(0.0, 0.89), vec2(0.045, 0.035)), px) * bottle;
	o = mix(o, vec4(vec3(0.08, 0.24, 0.12), 1.0), bottle);
	o = mix(o, vec4(vec3(0.94, 0.9, 0.78), 1.0), label);
	o = mix(o, vec4(vec3(0.4, 0.6, 0.45), 1.0), cov(abs(x + 0.02) - 0.005, px) * bottle * (1.0 - label) * step(y, 1.0));
	// the lamp over it
	float cord = cov(abs(x) - 0.006, px) * step(2.02, y) * step(y, h);
	float shade = cov(sdcirc(vec2(x, y - 1.9) * vec2(1.0, 1.7), vec2(0.0), 0.2), px) * step(1.9, y);
	float bulb = cov(sdcirc(vec2(x, y - 1.89) * vec2(1.0, 2.2), vec2(0.0), 0.11), px) * step(y, 1.9);
	o = mix(o, vec4(vec3(0.15), 1.0), cord);
	o = mix(o, vec4(vec3(0.13, 0.38, 0.24), 1.0), shade);
	o = mix(o, vec4(vec3(1.0, 0.9, 0.62), 1.0), bulb);
	glow = max(glow, bulb);
	return o;
}

// The furniture: layer k (0 far, 1 nearer) of inside th, at q = (across from the window's middle, up from the floor).
vec4 layer(int th, int k, vec2 q, float h, float r, uint s, float px, out float glow) {
	glow = 0.0;
	float x = q.x;
	float y = q.y;
	vec4 o = vec4(0.0);
	if (th == 1) {
		if (k == 0) {   // a sofa against the back, a standing lamp beside it
			float sx = (r - 0.5) * 0.8;
			vec3 fab = mix(vec3(0.3, 0.38, 0.5), vec3(0.55, 0.3, 0.22), step(0.5, hc(r * 7.0, 1.0, s)));
			float body = cov(sdbox(q, vec2(sx, 0.42), vec2(0.95, 0.2)) - 0.04, px);
			float back = cov(sdbox(q, vec2(sx, 0.7), vec2(0.88, 0.18)) - 0.05, px);
			float arms = cov(sdbox(vec2(abs(x - sx), y), vec2(0.93, 0.5), vec2(0.09, 0.16)) - 0.04, px);
			o = vec4(fab * (0.85 + 0.15 * step(y, 0.5)), max(body, max(back, arms)));
			o.rgb = mix(o.rgb, fab * 0.7, arms);
			float pole = cov(abs(x - sx - 1.3) - 0.015, px) * step(y, 1.4);
			float shade = cov(sdbox(q, vec2(sx + 1.3, 1.45), vec2(0.18 - (y - 1.45) * 0.3, 0.13)), px);
			o = mix(o, vec4(vec3(0.2), 1.0), pole);
			o = mix(o, vec4(vec3(0.95, 0.88, 0.7), 1.0), shade);
			glow = shade;
		}
		if (k == 1) {   // a low table
			float tx = (0.5 - r) * 0.6;
			o = vec4(vec3(0.34, 0.22, 0.14), max(cov(sdbox(q, vec2(tx, 0.4), vec2(0.45, 0.025)), px), cov(sdbox(vec2(abs(x - tx), y), vec2(0.38, 0.2), vec2(0.025, 0.2)), px)));
		}
	} else if (th == 2) {
		if (k == 1) {   // a table of books
			float top = cov(sdbox(q, vec2(0.0, 0.76), vec2(0.8, 0.03)), px);
			float legs = cov(sdbox(vec2(abs(x), y), vec2(0.72, 0.37), vec2(0.03, 0.37)), px);
			float hs = hc(x / 0.32 + 4.0, 0.0, s);
			float stacks = cov(sdbox(vec2(mod(x + 0.8, 0.32) - 0.16, y), vec2(0.0, 0.79 + 0.05 * (1.0 + hs)), vec2(0.11, 0.05 * (1.0 + hs))), px) * step(abs(x), 0.76);
			vec3 bc = BOOKS[int(hc(x / 0.32 + 4.0, 1.0, s) * 5.99)] * (0.85 + 0.15 * step(0.5, fract(y / 0.03)) * fine(0.03, px));
			o = vec4(vec3(0.38, 0.24, 0.14), max(top, legs));
			o = mix(o, vec4(bc, 1.0), stacks);
		}
	} else if (th == 3) {
		if (k == 0) {   // the counter, the espresso machine, a cake under a dome
			float counter = cov(sdbox(q, vec2(0.0, 0.52), vec2(1.6, 0.52)), px);
			vec3 cc = vec3(0.4, 0.26, 0.16) * (1.0 - 0.25 * lines(x, 0.1, 0.006, px));
			cc = mix(cc, vec3(0.62, 0.5, 0.38), cov(abs(y - 1.03) - 0.025, px));
			float mach = cov(sdbox(q, vec2(-0.6, 1.26), vec2(0.36, 0.22)) - 0.03, px);
			vec3 mc = mix(vec3(0.75, 0.76, 0.78), vec3(0.15), cov(abs(y - 1.12) - 0.03, px));
			float dome = cov(sdcirc((q - vec2(0.7, 1.06)) * vec2(1.0, 1.3), vec2(0.0), 0.16), px) * step(1.06, y);
			o = vec4(cc, counter);
			o = mix(o, vec4(mc, 1.0), mach);
			o = mix(o, vec4(vec3(0.85, 0.9, 0.95) * 0.9, 1.0), dome * 0.6);
		}
		if (k == 1) {   // pendant lamps
			for (int i = -1; i <= 1; i++) {
				float lx = float(i) * 1.3;
				float cord = cov(abs(x - lx) - 0.006, px) * step(2.05, y);
				float shade = cov(sdbox(q, vec2(lx, 1.98), vec2(0.06 + (2.05 - y) * 0.8, 0.07)), px) * step(1.91, y);
				o = mix(o, vec4(vec3(0.12), 1.0), cord);
				o = mix(o, vec4(vec3(0.9, 0.55, 0.2), 1.0), shade);
				glow = max(glow, cov(sdcirc(q, vec2(lx, 1.9), 0.05), px));
			}
			o = mix(o, vec4(vec3(1.0, 0.9, 0.7), 1.0), glow);
		}
		if (k == 2) {   // a small table and two chairs
			float cx = (r - 0.5) * 1.2;
			float ax = abs(x - cx);
			float top = cov(sdbox(q, vec2(cx, 0.74), vec2(0.32, 0.025)), px);
			float stem = max(cov(sdbox(q, vec2(cx, 0.37), vec2(0.03, 0.37)), px), cov(sdbox(q, vec2(cx, 0.02), vec2(0.2, 0.02)), px));
			float chair = max(cov(sdbox(vec2(ax, y), vec2(0.5, 0.46), vec2(0.17, 0.025)), px), max(cov(sdbox(vec2(ax, y), vec2(0.64, 0.68), vec2(0.025, 0.24)), px),
					cov(sdbox(vec2(ax, y), vec2(0.38, 0.23), vec2(0.02, 0.23)), px)));
			o = vec4(vec3(0.2, 0.16, 0.13), max(top, max(stem, chair)));
		}
	} else if (th == 4) {
		if (k == 0) {   // a gondola of boxes
			vec4 g = shelves(q, 0.1, 1.6, 0.4, 0.22, 1, vec3(0.3, 0.3, 0.32), s ^ 0x3u, px);
			g.rgb = mix(g.rgb, g.rgb * vec3(1.0, 0.8, 0.55), 0.35);
			g.a *= cov(abs(x) - 1.2, px);
			o = g;
		}
		if (k == 1) {   // a barrel of long-handled tools
			float bx = 1.0 - r * 2.0;
			float bin = cov(sdbox(q, vec2(bx, 0.35), vec2(0.25, 0.35)), px);
			float handles = 0.0;
			for (int i = 0; i < 5; i++) {
				float hx = bx - 0.18 + float(i) * 0.09;
				handles = max(handles, cov(abs(x - hx - (y - 0.7) * 0.06 * float(i - 2)) - 0.012, px) * step(y, 1.35 + 0.08 * float(i % 3)));
			}
			o = vec4(vec3(0.3, 0.3, 0.33), bin);
			o = mix(o, vec4(vec3(0.6, 0.45, 0.28), 1.0), handles * (1.0 - bin));
		}
	} else if (th == 5) {
		if (k == 0) {   // salamis and hams on a rail
			float rail = cov(abs(y - (h - 0.25)) - 0.012, px);
			float cell = floor(x / 0.18);
			float hx = hc(cell, 3.0, s);
			float len = 0.25 + 0.3 * hx;
			float lx = (fract(x / 0.18) - 0.5) * 0.18;
			float hang = cov(sdbox(vec2(lx, y), vec2(0.0, h - 0.3 - len * 0.5), vec2(0.035 + 0.02 * step(0.7, hx), len * 0.5)) - 0.02, px) * step(abs(x), 1.6);
			o = vec4(vec3(0.4), rail * step(abs(x), 1.7));
			o = mix(o, vec4(mix(vec3(0.45, 0.16, 0.12), vec3(0.62, 0.38, 0.24), step(0.7, hx)), 1.0), hang);
		}
		if (k == 1) {   // the glass counter, meats and cheeses on its trays
			float base = cov(sdbox(q, vec2(0.0, 0.38), vec2(1.7, 0.38)), px);
			float glass = cov(sdbox(q, vec2(0.0, 0.98), vec2(1.7, 0.22)), px);
			float cell = floor(x / 0.3);
			float hx = hc(cell, 5.0, s);
			float food = cov(sdbox(vec2((fract(x / 0.3) - 0.5) * 0.3, y), vec2(0.0, 0.84), vec2(0.12, 0.05 + 0.03 * hx)) - 0.02, px) * step(abs(x), 1.6);
			vec3 fc = mix(mix(vec3(0.85, 0.45, 0.45), vec3(0.95, 0.82, 0.4), step(0.4, hx)), vec3(0.55, 0.32, 0.2), step(0.75, hx));
			o = vec4(vec3(0.7, 0.71, 0.73) * (1.0 - 0.2 * lines(x, 0.5, 0.01, px)), base);
			o = mix(o, vec4(mix(vec3(0.75, 0.82, 0.85), fc, food), 0.35 + 0.65 * food), glass * (1.0 - base));
			o = mix(o, vec4(vec3(0.85), 1.0), cov(abs(y - 1.21) - 0.012, px) * step(abs(x), 1.7));
		}
	} else if (th == 6) {
		if (k == 0) {   // an aisle's end, with its offer sign
			vec4 g = shelves(q, 0.12, 1.7, 0.4, 0.15, 1, vec3(0.75, 0.76, 0.78), s ^ 0x9u, px);
			g.a *= cov(abs(x) - 0.6, px);
			o = mix(g, vec4(vec3(0.85, 0.2, 0.15), 1.0), cov(sdbox(q, vec2(0.0, 1.85), vec2(0.6, 0.12)), px));
		}
		if (k == 1) {   // the checkout
			float desk = cov(sdbox(q, vec2(-0.3, 0.45), vec2(0.9, 0.45)), px);
			float belt = cov(sdbox(q, vec2(-0.3, 0.92), vec2(0.9, 0.025)), px);
			float till = max(cov(sdbox(q, vec2(0.45, 1.12), vec2(0.16, 0.2)), px), cov(sdbox(q, vec2(0.45, 1.36), vec2(0.13, 0.06)), px));
			o = vec4(vec3(0.62, 0.64, 0.66), desk);
			o = mix(o, vec4(vec3(0.1), 1.0), belt);
			o = mix(o, vec4(vec3(0.25, 0.26, 0.3), 1.0), till);
		}
	} else if (th == 7) {
		if (k == 0) {   // a table further in, and the waiter bringing a dish under a silver cloche
			float wx = (r - 0.5) * 1.2 - 0.9;
			o = table7(q, wx + 1.9, h, s, px, glow);
			float wy = y;
			float ax = abs(x - wx);
			float legs = cov(sdbox(vec2(ax, wy), vec2(0.075, 0.45), vec2(0.055, 0.45)), px);
			float apron = cov(sdbox(vec2(x - wx, wy), vec2(0.0, 0.66), vec2(0.17 + (0.95 - wy) * 0.06, 0.3)), px);
			float vest = cov(sdbox(vec2(x - wx, wy), vec2(0.0, 1.2), vec2(0.17, 0.26)) - 0.03, px);
			float shirt = cov(sdbox(vec2(x - wx, wy), vec2(0.0, 1.36), vec2(0.045 - (1.46 - wy) * 0.15, 0.1)), px) * step(1.25, wy);
			float tie = cov(sdbox(vec2(ax, wy - 1.44), vec2(0.03, 0.0), vec2(0.028, 0.016)), px);
			float head = cov(sdcirc(vec2(x - wx, wy), vec2(0.0, 1.6), 0.1), px);
			float hair = head * cov(1.63 - wy + 0.04 * (x - wx), px);
			float arm = cov(sdseg(vec2(x, wy), vec2(wx + 0.16, 1.4), vec2(wx + 0.3, 1.72)) - 0.045, px);
			float arm2 = cov(sdseg(vec2(x, wy), vec2(wx - 0.16, 1.4), vec2(wx - 0.22, 1.0)) - 0.04, px);
			float towel = cov(sdbox(vec2(x - wx + 0.22, wy), vec2(0.0, 0.92), vec2(0.04, 0.1)), px);
			float tray = cov(sdbox(vec2(x - wx - 0.32, wy), vec2(0.0, 1.76), vec2(0.22, 0.012)), px);
			float cloche = cov(sdcirc(vec2(x - wx - 0.32, wy - 1.772) * vec2(1.0, 1.25), vec2(0.0), 0.14), px) * step(1.772, wy);
			float knob = cov(sdcirc(vec2(x - wx - 0.32, wy), vec2(0.0, 1.9), 0.018), px);
			float shine = cov(sdcirc(vec2(x - wx - 0.37, wy - 1.83) * vec2(1.0, 0.6), vec2(0.0), 0.03), px) * cloche;
			vec4 w = vec4(vec3(0.1), legs);
			w = mix(w, vec4(vec3(0.95, 0.95, 0.93), 1.0), max(apron, arm));
			w = mix(w, vec4(vec3(0.95, 0.95, 0.93), 1.0), arm2);
			w = mix(w, vec4(vec3(0.12, 0.12, 0.14), 1.0), vest * (1.0 - apron));
			w = mix(w, vec4(vec3(0.97), 1.0), shirt);
			w = mix(w, vec4(vec3(0.08), 1.0), tie);
			w = mix(w, vec4(vec3(0.84, 0.62, 0.48), 1.0), head);
			w = mix(w, vec4(vec3(0.18, 0.12, 0.08), 1.0), hair);
			w = mix(w, vec4(vec3(0.97), 1.0), towel);
			w = mix(w, vec4(vec3(0.72, 0.74, 0.77), 1.0), max(tray, max(cloche, knob)));
			w = mix(w, vec4(vec3(1.0), 1.0), shine);
			o = mix(o, vec4(w.rgb, 1.0), w.a);
		}
		if (k == 1) {   // two tables near the window, laid and lit
			float cx = (0.5 - r) * 0.6;
			o = table7(q, cx, h, s, px, glow);
			vec4 o2 = table7(q, cx + (x > cx ? 2.1 : -2.1), h, s, px, glow);
			o = mix(o2, o, o.a);
		}
	} else if (th == 8) {
		if (k == 0) {   // a big potted plant
			float bx = (r - 0.5) * 1.6;
			float pot = cov(sdbox(q, vec2(bx, 0.25), vec2(0.22 - y * 0.08, 0.25)), px);
			float leaves = cov(sdcirc((q - vec2(bx, 1.0)) * vec2(1.0, 0.8), vec2(0.0), 0.45 + 0.06 * sin(atan(y - 1.0, x - bx) * 9.0)), px);
			o = vec4(vec3(0.2, 0.45, 0.2) * (0.8 + 0.2 * hc(x / 0.05, y / 0.05, s) * fine(0.05, px)), leaves);
			o = mix(o, vec4(vec3(0.62, 0.34, 0.22), 1.0), pot);
		}
		if (k == 1) {   // buckets of flowers on the floor
			float cell = floor(x / 0.36);
			float hx = hc(cell, 8.0, s);
			float lx = (fract(x / 0.36) - 0.5) * 0.36;
			float inside = step(abs(x), 1.8);
			float bucket = cov(sdbox(vec2(lx, y), vec2(0.0, 0.2), vec2(0.13 + y * 0.05, 0.2)), px) * inside;
			float stems = cov(abs(lx + (y - 0.4) * 0.15 * (hx - 0.5)) - 0.04, px) * step(0.35, y) * step(y, 0.7 + 0.3 * hx) * inside;
			float bloom = cov(sdcirc(vec2(lx, y - (0.75 + 0.3 * hx)) * vec2(0.8, 1.2), vec2(0.0), 0.12), px) * inside;
			vec3 fc = FLOWERS[int(hx * 5.99)] * (0.8 + 0.2 * hc(x / 0.03, y / 0.03, s) * fine(0.03, px));
			o = vec4(vec3(0.6, 0.62, 0.64), bucket);
			o = mix(o, vec4(vec3(0.2, 0.42, 0.18), 1.0), stems * (1.0 - bucket));
			o = mix(o, vec4(fc, 1.0), bloom * (1.0 - bucket));
		}
	} else if (th == 9) {
		if (k == 0) {   // a rail of clothes
			float rail = cov(abs(y - 1.55) - 0.012, px) * step(abs(x), 1.5);
			float cell = floor(x / 0.07);
			float hx = hc(cell, 9.0, s);
			float len = 0.55 + 0.45 * hc(cell, 10.0, s);
			float lx = (fract(x / 0.07) - 0.5) * 0.07;
			float garment = cov(sdbox(vec2(lx, y), vec2(0.0, 1.5 - len * 0.5), vec2(0.03, len * 0.5)), px) * step(abs(x), 1.45);
			float legs = cov(abs(abs(x) - 1.5) - 0.015, px) * step(y, 1.56);
			o = vec4(vec3(0.75), max(rail, legs));
			o = mix(o, vec4(mix(vec3(0.5, 0.45, 0.45), CLOTH[int(hx * 5.99)], fine(0.07, px)), 1.0), garment);
		}
		if (k == 1) {   // a mannequin in a dress
			float mx = (r - 0.5) * 1.4;
			float head = cov(sdcirc(q, vec2(mx, 1.62), 0.1), px);
			float neck = cov(sdbox(q, vec2(mx, 1.48), vec2(0.03, 0.06)), px);
			float torso = cov(sdbox(q, vec2(mx, 1.22), vec2(0.17 - (y - 1.22) * 0.05, 0.22)) - 0.03, px);
			float skirt = cov(sdbox(q, vec2(mx, 0.78), vec2(0.14 + (0.98 - y) * 0.25, 0.22)), px);
			float stand = max(cov(sdbox(q, vec2(mx, 0.3), vec2(0.015, 0.3)), px), cov(sdbox(q, vec2(mx, 0.02), vec2(0.18, 0.02)), px));
			o = vec4(vec3(0.3), stand);
			o = mix(o, vec4(vec3(0.92, 0.9, 0.86), 1.0), max(head, neck));
			o = mix(o, vec4(CLOTH[int(r * 5.99)], 1.0), max(torso, skirt));
		}
	} else if (th == 10) {
		if (k < 2) {   // a desk, a screen, a chair
			float cx = k == 0 ? (r - 0.5) * 0.8 - 0.6 : (0.5 - r) * 1.0 + 0.5;
			float desk = max(cov(sdbox(q, vec2(cx, 0.73), vec2(0.7, 0.025)), px), cov(sdbox(vec2(abs(x - cx), y), vec2(0.64, 0.36), vec2(0.025, 0.36)), px));
			float screen = cov(sdbox(q, vec2(cx - 0.15, 1.0), vec2(0.24, 0.15)) - 0.01, px);
			float inner = cov(sdbox(q, vec2(cx - 0.15, 1.0), vec2(0.21, 0.12)), px);
			float stand = cov(sdbox(q, vec2(cx - 0.15, 0.8), vec2(0.02, 0.06)), px);
			float chair = max(cov(sdbox(q, vec2(cx + 0.35, 0.88), vec2(0.2, 0.26)) - 0.04, px), cov(sdbox(q, vec2(cx + 0.35, 0.3), vec2(0.02, 0.2)), px)) * float(k);
			o = vec4(vec3(0.62, 0.6, 0.56), desk);
			o = mix(o, vec4(vec3(0.12), 1.0), chair);
			o = mix(o, vec4(vec3(0.12), 1.0), max(screen, stand));
			o = mix(o, vec4(vec3(0.35, 0.55, 0.85), 1.0), inner);
			glow = inner * 0.6;
		}
	} else if (th == 11) {
		if (k == 0) {   // a stepladder and paint tins
			float lx = (r - 0.5) * 1.2;
			float rails = cov(abs(abs(x - lx) - 0.25 + y * 0.1) - 0.025, px) * step(y, 1.6);
			float rungs = cov(abs(fract(y / 0.3 + 0.5) - 0.5) * 0.3 - 0.015, px) * step(abs(x - lx), 0.25 - y * 0.1) * step(y, 1.55) * step(0.15, y);
			float tins = cov(sdbox(vec2(mod(x - lx + 1.2, 0.26) - 0.13, y), vec2(0.0, 0.11), vec2(0.09, 0.11)), px) * step(abs(x - lx + 0.8), 0.32);
			o = vec4(vec3(0.7, 0.62, 0.45), max(rails, rungs));
			o = mix(o, vec4(vec3(0.6, 0.62, 0.66), 1.0), tins);
		}
	}
	return o;
}

void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * sc;
	cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz * sc;
	inf = CUSTOM0;
	pane = CUSTOM1;
	uint id = uint(CUSTOM0.z);
	float tonight = float(ih(id * 2654435761u ^ uint(night_no) * 40503u ^ 0x68e31dau) & 0xffffu) / 65535.0;
	lit_now = (CUSTOM0.y < 1.0 && tonight < 0.45 && night > CUSTOM0.y) ? 1.0 : 0.0;
}

void fragment() {
	vec2 size = UV2;
	vec2 p = UV * size;
	int th = int(inf.x + 0.5);
	bool up = inf.w > 0.5;
	if (up && th != 10 && th != 11) th = 1;          // (above a shop: homes)
	bool shop = th != 1;
	float r = COLOR.a;
	uint s = uint(inf.z) * 2246822519u + 7u;
	vec3 v = normalize(lp - cam);
	vec3 d = vec3(v.x, v.y, max(-v.z, 0.03));        // into the room is +z here
	float dist = max(length(lp - cam), 0.5);
	float px0 = max(fwidth(p.x), fwidth(p.y));
	// the room: wider than the window, its floor below the window's foot, its ceiling over its head
	float fy = shop ? -0.62 : -0.92;
	float cy = size.y + (shop ? 1.1 : 0.55);
	float D = shop ? 6.0 : 4.0;
	float xl = shop ? -2.4 : -1.3;
	float xr = size.x - xl;
	float tx = d.x > 0.0 ? (xr - p.x) / d.x : (xl - p.x) / min(d.x, -1e-4);
	float ty = d.y > 0.0 ? (cy - p.y) / d.y : (fy - p.y) / min(d.y, -1e-4);
	float tz = D / d.z;
	float tw = min(tx, min(ty, tz));
	vec3 hit = vec3(p + d.xy * tw, d.z * tw);
	float h = cy - fy;
	float pxw = px0 * (dist + tw) / dist;
	int which = tw == tz ? 0 : (tw == tx ? 1 : (d.y > 0.0 ? 3 : 2));
	float mid = size.x * 0.5;
	vec2 q = vec2(hit.x - mid, hit.z);
	if (which == 0) q = vec2(hit.x - mid, hit.y - fy);
	if (which == 1) q = vec2(hit.z + (d.x > 0.0 ? 7.0 : 0.0), hit.y - fy);
	vec3 c = room(th, which, q, h, r, s, pxw);
	c *= mix(1.0, 0.55, clamp(hit.z / D, 0.0, 1.0)) * (0.8 + 0.2 * clamp((hit.y - fy) / h, 0.0, 1.0));
	float glow = 0.0;
	// the furniture, far to near (the nearest is what hangs just inside the glass)
	float zs[3] = float[3](D - 1.3, D * 0.4, 0.06);
	if (th == 1) { zs[0] = D - 0.55; zs[1] = 1.5; }
	if (th == 3) { zs[0] = D - 1.6; zs[1] = 2.2; zs[2] = 1.1; }
	if (th == 7) { zs[0] = D - 1.4; zs[1] = 1.6; }
	if (th == 10) { zs[0] = D - 1.5; zs[1] = 1.5; }
	for (int k = 0; k < 3; k++) {
		float t = zs[k] / d.z;
		if (t >= tw) {
			continue;
		}
		vec2 hp = p + d.xy * t;
		vec2 lq = vec2(hp.x - mid, hp.y - fy);
		float pxk = px0 * (dist + t) / dist;
		float g = 0.0;
		vec4 o = vec4(0.0);
		if (k == 2 && th == 1) {
			// curtains, a blind or nets, just inside the glass (measured on the window itself)
			vec3 cloth = mix(vec3(0.62, 0.18, 0.14), mix(vec3(0.2, 0.36, 0.28), vec3(0.86, 0.8, 0.66), step(0.6, r)), step(0.3, r));
			float folds = 0.82 + 0.18 * mix(0.5, sin(hp.x * 60.0) * 0.5 + 0.5, fine(0.1, pxk));
			float cover = 0.0;
			if (r < 0.5) {
				float e = 0.14 + 0.06 * r + (1.0 - smoothstep(0.0, size.y * 0.5, hp.y)) * 0.06;
				cover = max(cov(hp.x - e, pxk), cov(size.x - e - hp.x, pxk));
			} else if (r < 0.75) {
				cover = cov(size.y * (0.6 + 0.3 * r) - hp.y, pxk);
				cloth = mix(cloth, vec3(0.92, 0.88, 0.78), 0.6);
				folds = 1.0;
			} else {
				cover = cov(hp.y - size.y * 0.5, pxk) * 0.75;
				cloth = vec3(0.92, 0.92, 0.88);
				folds = 0.85 + 0.15 * mix(0.5, sin(hp.x * 150.0) * 0.5 + 0.5, fine(0.04, pxk));
			}
			o = vec4(cloth * folds, cover);
		} else if (k == 2 && th == 10) {
			// venetian blinds, part down
			float bottom = size.y * (0.35 + 0.4 * r);
			float slat = mix(0.8, cov(abs(fract(hp.y / 0.05) - 0.5) * 0.05 - 0.018, pxk), fine(0.05, pxk));
			o = vec4(vec3(0.88, 0.88, 0.86) * (0.8 + 0.2 * slat), cov(bottom - hp.y, pxk) * (0.6 + 0.4 * slat));
		} else if (k == 2 && th == 11) {
			// a "to let" board stuck inside the glass (now and then)
			vec2 bq = hp - vec2(size.x * 0.5, size.y * 0.45);
			float board = cov(sdbox(bq, vec2(0.0), vec2(min(0.3, size.x * 0.4), 0.2)), pxk) * step(0.45, r);
			float inner = cov(sdbox(bq, vec2(0.0), vec2(min(0.26, size.x * 0.36), 0.16)), pxk);
			float words = max(cov(abs(bq.y - 0.04) - 0.025, pxk) * step(abs(bq.x), 0.2) * mix(0.8, step(0.5, fract(bq.x / 0.06)), fine(0.06, pxk)),
					cov(abs(bq.y + 0.06) - 0.018, pxk) * step(abs(bq.x), 0.15));
			o = vec4(mix(vec3(0.8, 0.12, 0.1), mix(vec3(0.97), vec3(0.8, 0.12, 0.1), words), inner), board);
		} else if (k < 2 || th == 3) {
			o = layer(th, k, lq, h, r, s, pxk, g);
		}
		float sh = mix(1.0, 0.55, clamp(zs[k] / D, 0.0, 1.0));
		c = mix(c, o.rgb * sh, o.a);
		glow = mix(glow, g, o.a);
	}
	// lit from inside: the lamp's colour over the room, the lamps themselves brighter
	vec3 lamp = COLOR.rgb;
	float on = lit_now;
	vec3 e = c * lamp * (0.75 + 0.45 * glow) * on;
	if (shop) {
		e += c * 0.08 * (1.0 - on) * (1.0 - smoothstep(0.3, 0.6, night));   // (a shop's lights by day, off after dark)
	}
	vec2 eg = max(min(p - pane.xy, pane.zw - p), vec2(0.0));
	float grime = 1.0 - smoothstep(0.0, 0.08, min(eg.x, eg.y));
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * 0.55 * (1.0 - 0.7 * on) + vec3(0.01, 0.01, 0.008) * grime;
	EMISSION = pow(max(e, vec3(0.0)), vec3(2.2)) * 1.2;
	ROUGHNESS = 0.06 + grime * 0.25;
	SPECULAR = 0.55;
	METALLIC = 0.0;
}
"""
