# Hills under a map (Ted, Dec 2: "What if I don't want to always have a flat playing field to start? ... some map
# 'templates' that have built-in ground texture, and elevation changes ... a few types of biomes ... gradual hills /
# lumps, or, if it's a mountainous background, we could have some steeper ones, but it needs to remain playable",
# and: "Heaven's Gate", "some kind of body of water - a beach, a lake, a big river").
#
# A map may carry "terrain": {"biome": name, "seed": int, "step": metres between heights, "n": heights per side,
# "h": the heights (base64 of 16-bit centimetres, row = z, column = x, centred on the map), "water": level or absent}.
# The heights are stored, not re-made from the seed, so a map looks the same on every computer and can be shaped
# by hand later. make() builds the ground: one mesh, painted by slope and height for its biome with the same
# surfaces as the ground blocks (grass, soil, gravel, sand, cinders, brimstone, lava), a HeightMapShape3D to walk
# on, and still water where there is a lake or river (wading depth: you walk through it).
extends RefCounted

const GroundBlock = preload("res://scripts/ground_block.gd")

const BIOMES := {
	"meadow": "Meadow: rolling green hills",
	"highlands": "Highlands: steep hills and crags",
	"snowfield": "Snowfield: drifts and rocky knolls",
	"dunes": "Desert dunes",
	"hell": "Hell wastes: ash, brimstone and lava pits",
	"heaven": "Heaven's Gate: cloud hills",
	"lake": "Lakeside: a lake with a sandy beach",
	"river": "River valley: a wide shallow river",
	"swamp": "Lava swamp: cracked crust and slow lava",
	"autumn": "Autumn meadow: dry grass and fallen leaves",
}
const _BIOME_ID := {"meadow": 0, "highlands": 1, "snowfield": 2, "dunes": 3, "hell": 4, "heaven": 5, "lake": 6, "river": 7, "swamp": 4, "autumn": 8}   # (the swamp has its own look (SWAMP_MAIN); blocks laid on it blend as on hell's ground)
const MAX_N := 161             # heights per side at most (a big map gets a coarser step)
const CLEAR := 5.0             # the middle stays gentle for this far (the starts and the shrine usually go there)
const WALL_BAND := 5.0         # ...and the ground comes back to level this far inside the walls


# ---- making a template ----

static func generate(biome: String, half: float, seed := 1) -> Dictionary:
	if not BIOMES.has(biome):
		biome = "meadow"
	var span := half * 2.0 + 6.0   # (a little past the walls, so nothing shows under them)
	var step := maxf(1.0, span / float(MAX_N - 1))
	var n := mini(MAX_N, ceili(span / step) + 1)
	var o := -(n - 1) * step * 0.5
	var fn := FastNoiseLite.new()
	fn.seed = seed
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.fractal_type = FastNoiseLite.FRACTAL_FBM
	fn.fractal_octaves = 4
	var amp := 2.0
	var slope := 0.45      # steepest rise per metre allowed (playable: about 24 degrees here, 37 in the highlands)
	var water := -999.0
	match biome:
		"meadow", "autumn":
			fn.frequency = 1.0 / 34.0
			amp = 3.4
		"highlands":
			fn.frequency = 1.0 / 30.0
			fn.fractal_type = FastNoiseLite.FRACTAL_RIDGED
			amp = 7.5
			slope = 0.75
		"snowfield":
			fn.frequency = 1.0 / 32.0
			amp = 3.6
			slope = 0.55
		"dunes":
			fn.frequency = 1.0 / 26.0
			amp = 2.8
			slope = 0.5
		"hell":
			fn.frequency = 1.0 / 24.0
			fn.fractal_type = FastNoiseLite.FRACTAL_RIDGED
			amp = 3.4
			slope = 0.6
		"heaven":
			fn.frequency = 1.0 / 30.0
			amp = 2.8
			slope = 0.5
		"lake":
			fn.frequency = 1.0 / 40.0
			amp = 1.8
			water = -0.35
		"river":
			fn.frequency = 1.0 / 40.0
			amp = 2.0
			water = -0.35
		"swamp":
			fn.frequency = 1.0 / 26.0
			amp = 2.4
			slope = 0.55
			water = LavaSwamp().LAVA_Y
	var warp := FastNoiseLite.new()
	warp.seed = seed + 101
	warp.frequency = 1.0 / 60.0
	var h := PackedFloat32Array()
	h.resize(n * n)
	var lake_at := Vector2(half * 0.45, -half * 0.35)
	var lake_r := minf(clampf(half * 0.38, 6.0, 40.0), lake_at.length() / 1.45)   # (never reaching the middle)
	for j in n:
		for i in n:
			var x := o + i * step
			var z := o + j * step
			var v := fn.get_noise_2d(x, z)   # (about -1..1)
			var y := 0.0
			match biome:
				"highlands", "hell":
					y = (v * 0.5 + 0.5) * amp - amp * 0.3   # (ridged: crests and crags)
				"dunes":
					# long ridges across the wind, bent by the noise
					var w := x * 0.8 + z * 0.35 + warp.get_noise_2d(x, z) * 14.0
					var crest := 1.0 - absf(fposmod(w / 11.0, 2.0) - 1.0)
					y = (pow(crest, 1.6) * 1.0 + v * 0.45) * amp
				"heaven":
					y = (absf(v) * 1.4 + v * 0.3) * amp   # (billows)
				"lake", "river":
					y = v * amp + amp * 0.3
				"swamp":
					y = maxf(v * amp, v * amp * 0.25) + 0.12   # (low hummocks; the lava lies in the channels dug below)
				_:
					y = v * amp
			# gentle in the middle, and level again by the walls
			var r := Vector2(x, z).length()
			var calm := smoothstep(CLEAR * 0.5, CLEAR * 1.6, r)
			var edge := minf(half - absf(x), half - absf(z))
			var walls := smoothstep(0.0, WALL_BAND, edge)
			y *= calm * walls
			# the water's bed is dug after the middle is levelled (a lake can come near the starts)
			var bed := 0.0
			if biome == "lake":
				bed = 1.0 - smoothstep(0.55, 1.3, Vector2(x, z).distance_to(lake_at) / lake_r + warp.get_noise_2d(x, z) * 0.35)
			elif biome == "river":
				var bend := sin(x / 17.0) * 6.0 + warp.get_noise_2d(x, 0.0) * 10.0
				bed = 1.0 - smoothstep(0.45, 1.6, absf(z - half * 0.3 - bend) / 5.0)
			elif biome == "swamp":
				bed = (1.0 - smoothstep(0.10, 0.34, absf(warp.get_noise_2d(x * 1.7 + 40.0, z * 1.7)))) * smoothstep(CLEAR, CLEAR + 4.0, r)
			if biome == "lake" or biome == "river":
				y = maxf(y, 0.08)   # (dry land stays above the beach: no sandy hollows far from the water)
			if bed > 0.0:
				y = lerpf(y, -1.15, bed * (smoothstep(1.5, 5.0, edge) if biome == "swamp" else smoothstep(0.0, 2.0, edge)))
			h[j * n + i] = y
	_relax(h, n, step, slope)
	var out := {"biome": biome, "seed": seed, "step": step, "n": n, "h": pack(h)}
	if water > -900.0:
		out["water"] = water
	return out


# No slope steeper than `slope` (rise per metre) anywhere: lower the high side and raise the low side, a few passes.
static func _relax(h: PackedFloat32Array, n: int, step: float, slope: float) -> void:
	var lim := slope * step
	for pass_i in 24:
		var moved := false
		for j in n:
			for i in n:
				var a := j * n + i
				for b in [a + 1 if i < n - 1 else -1, a + n if j < n - 1 else -1]:
					if b < 0:
						continue
					var d: float = h[b] - h[a]
					if absf(d) > lim:
						var fix := (absf(d) - lim) * 0.5 * signf(d)
						h[a] += fix
						h[b] -= fix
						moved = true
		if not moved:
			break


# _relax, starting from `rect` and spreading out only as far as it has to (returns the heights it went over).
static func _relax_near(h: PackedFloat32Array, n: int, step: float, slope: float, rect: Rect2i) -> Rect2i:
	var lim := slope * step
	var all := Rect2i(0, 0, n, n)
	var r := rect.grow(1).intersection(all)
	var seen := r
	for pass_i in 200:
		var moved := Rect2i()
		for j in range(r.position.y, r.end.y):
			for i in range(r.position.x, r.end.x):
				var a := j * n + i
				for side in 2:
					var b := (a + 1 if i < n - 1 else -1) if side == 0 else (a + n if j < n - 1 else -1)
					if b < 0:
						continue
					var d: float = h[b] - h[a]
					if absf(d) > lim:
						var fix := (absf(d) - lim) * 0.5 * signf(d)
						h[a] += fix
						h[b] -= fix
						var cell := Rect2i(i, j, 2 if side == 0 else 1, 2 if side == 1 else 1)
						moved = cell if not moved.has_area() else moved.merge(cell)
		if not moved.has_area():
			break
		r = moved.grow(1).intersection(all)
		seen = seen.merge(r)
	return seen


static func pack(h: PackedFloat32Array) -> String:
	var b := PackedByteArray()
	b.resize(h.size() * 2)
	for k in h.size():
		b.encode_s16(k * 2, clampi(roundi(h[k] * 100.0), -32000, 32000))
	return Marshalls.raw_to_base64(b)


static func unpack(t: Dictionary) -> PackedFloat32Array:
	var n := int(t.get("n", 0))
	var b := Marshalls.base64_to_raw(str(t.get("h", "")))
	var h := PackedFloat32Array()
	h.resize(n * n)
	if b.size() != n * n * 2:
		return h   # (damaged: flat)
	for k in n * n:
		h[k] = b.decode_s16(k * 2) / 100.0
	return h


# Is this map's terrain block sound? (MapData.clean keeps it only if so.)
static func valid(t) -> bool:
	if typeof(t) != TYPE_DICTIONARY or not BIOMES.has(t.get("biome")):
		return false
	var n = t.get("n")
	var step = t.get("step")
	if typeof(n) not in [TYPE_INT, TYPE_FLOAT] or typeof(step) not in [TYPE_INT, TYPE_FLOAT] or typeof(t.get("h")) != TYPE_STRING:
		return false
	if int(n) < 2 or int(n) > MAX_N or float(step) < 0.5 or float(step) > 4.0:
		return false
	return Marshalls.base64_to_raw(t["h"]).size() == int(n) * int(n) * 2


# ---- reading heights ----

# The ground's height at (x, z) on the map (between the stored heights: the same two triangles the mesh and the
# collision use, so things stand exactly on it).
# (`least`: as if no corner lay lower than that)
static func height_at(t: Dictionary, h: PackedFloat32Array, x: float, z: float, least := -INF) -> float:
	var n := int(t["n"])
	var step := float(t["step"])
	var o := -(n - 1) * step * 0.5
	var fx := clampf((x - o) / step, 0.0, n - 1.001)
	var fz := clampf((z - o) / step, 0.0, n - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var h00 := maxf(h[j * n + i], least)
	var h10 := maxf(h[j * n + i + 1], least)
	var h01 := maxf(h[(j + 1) * n + i], least)
	var h11 := maxf(h[(j + 1) * n + i + 1], least)
	# (split along the same diagonal as the mesh: 00 to 11)
	if u >= v:
		return h00 + (h10 - h00) * u + (h11 - h10) * v
	return h00 + (h11 - h01) * u + (h01 - h00) * v


# ---- the ground itself ----

static func make(t: Dictionary, snow := false, heights := PackedFloat32Array()) -> Node3D:
	var h := heights if heights.size() == int(t["n"]) * int(t["n"]) else unpack(t)
	return listen(bare(t, snow, h), t, h)


# The same with nobody told when it's the map's (kept on the disk so, finished_pieces.gd; `listen` after that).
static func bare(t: Dictionary, snow: bool, h: PackedFloat32Array) -> Node3D:
	var n := int(t["n"])
	var step := float(t["step"])
	var o := -(n - 1) * step * 0.5
	var root := Node3D.new()
	root.name = "Terrain"
	# (packed arrays and one cached index list, not a SurfaceTool: Ted, Dec 6, the sculpt tool was slow, and the
	# whole land used to be rebuilt vertex by vertex every redraw)
	var verts := PackedVector3Array()
	verts.resize(n * n)
	for j in n:
		for i in n:
			verts[j * n + i] = Vector3(o + i * step, h[j * n + i], o + j * step)
	var norms := PackedVector3Array()
	norms.resize(n * n)
	_normals(h, n, step, norms, Rect2i(0, 0, n, n))
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = _surface(ArrayMesh.new(), verts, norms, n)
	mi.material_override = material(str(t["biome"]), float(t.get("water", -999.0)), snow)
	root.add_child(mi)
	root.set_meta("verts", verts)
	root.set_meta("norms", norms)
	# to walk on: a height map (it wants one height per metre, so it's scaled up by the step)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	cs.name = "Land"
	var shape := HeightMapShape3D.new()
	shape.map_width = n
	shape.map_depth = n
	cs.shape = shape
	# (a height map's squares are split from corner 10 to 01, the drawn ones and height_at's from 00 to 11: a quarter turn makes them the
	# same. Up to Dec 23 they weren't, and what you stood on was up to 0.4 m off the land you saw on steep, uneven ground)
	cs.basis = Basis(Vector3(0, 0, -step), Vector3(0, step, 0), Vector3(step, 0, 0))
	body.add_child(cs)
	root.add_child(body)
	_collide(root, t, h)
	if t.has("water"):
		root.add_child(_water(float(t["water"]), (n - 1) * step) if t["biome"] != "swamp" else _lava(float(t["water"]), (n - 1) * step))
	return root


# It is the land the ground blocks blend into (ground_mix.gd), while it's the map's.
static func listen(root: Node3D, t: Dictionary, h: PackedFloat32Array) -> Node3D:
	if root.has_meta("no_holes") and not _holes.is_empty():   # (off the disk, and the map has holes)
		_collide(root, t, h)
	var biome_id: int = _BIOME_ID.get(str(t["biome"]), 0)
	var wat := float(t.get("water", -999.0))
	root.tree_entered.connect(func():
		_live = root
		_live_t = t
		_live_h = h
		RenderingServer.global_shader_parameter_set("land_biome", biome_id)
		RenderingServer.global_shader_parameter_set("land_water", wat))
	root.tree_exiting.connect(func():
		if _live == root:
			_live = null
			RenderingServer.global_shader_parameter_set("land_biome", -1))
	return root


static var _live: Node3D      # the land on the map now (null: none, a flat floor)
static var _live_t := {}
static var _live_h := PackedFloat32Array()


# The land's height on the map now (0 with none).
static func live_height(x: float, z: float) -> float:
	if not is_instance_valid(_live) or _live_h.is_empty():
		return 0.0
	return height_at(_live_t, _live_h, x, z)


static var _index_cache := {}


static func _surface(am: ArrayMesh, verts: PackedVector3Array, norms: PackedVector3Array, n: int) -> ArrayMesh:
	if not _index_cache.has(n):
		var idx := PackedInt32Array()
		idx.resize((n - 1) * (n - 1) * 6)
		var k := 0
		for j in n - 1:
			for i in n - 1:
				var a := j * n + i
				# (clockwise seen from above is Godot's front; the diagonal runs 00 to 11, as height_at assumes)
				idx[k] = a
				idx[k + 1] = a + 1
				idx[k + 2] = a + n + 1
				idx[k + 3] = a
				idx[k + 4] = a + n + 1
				idx[k + 5] = a + n
				k += 6
		_index_cache[n] = idx
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = _index_cache[n]
	am.clear_surfaces()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


# The smooth normals of the heights in `r` (grid squares: x = column, y = row).
static func _normals(h: PackedFloat32Array, n: int, step: float, norms: PackedVector3Array, r: Rect2i) -> void:
	for j in range(maxi(r.position.y, 0), mini(r.end.y, n)):
		for i in range(maxi(r.position.x, 0), mini(r.end.x, n)):
			var a := j * n + i
			var hl := h[a - 1] if i > 0 else h[a]
			var hr := h[a + 1] if i < n - 1 else h[a]
			var hb := h[a - n] if j > 0 else h[a]
			var hf := h[a + n] if j < n - 1 else h[a]
			norms[a] = Vector3((hl - hr) / (2.0 * step), 1.0, (hb - hf) / (2.0 * step)).normalized()


# While a brush is working (Creative): redraw only the part of the land it changed (`r`, in heights: x = column,
# y = row). The collision is left as it was until the stroke ends (Creative then makes the land again).
static func refresh(root: Node3D, t: Dictionary, h: PackedFloat32Array, r: Rect2i) -> void:
	if not is_instance_valid(root) or not root.has_meta("verts"):
		return
	var n := int(t["n"])
	var step := float(t["step"])
	var verts: PackedVector3Array = root.get_meta("verts")
	var norms: PackedVector3Array = root.get_meta("norms")
	var mi := root.get_node_or_null("Ground") as MeshInstance3D
	if mi == null or verts.size() != n * n or h.size() != n * n:
		return
	var rr := r.grow(1).intersection(Rect2i(0, 0, n, n))
	for j in range(rr.position.y, rr.end.y):
		for i in range(rr.position.x, rr.end.x):
			var a := j * n + i
			verts[a].y = h[a]
	_normals(h, n, step, norms, rr)
	_surface(mi.mesh as ArrayMesh, verts, norms, n)
	if root == _live:
		_live_h = h


# ---- holes cut in the land (an open grave: ground_mix.gd finds them; Ted, Dec 6: "raising the dirt level with
# the grass makes grass show high inside the grave hole") ----

const MAX_HOLES := 16
static var _holes := []      # {"c", "ax", "az", "hx", "hz", "bottom"}: the hole's middle, its own x and z, half sizes, floor


static var _dug := []        # the same and "top": rooms under the land (a catacomb), closed over but for the holes


# The map's holes now: the land isn't drawn inside them (over their floor), and you can walk down into them.
static func set_holes(list: Array, dug := []) -> void:
	if str(list) == str(_holes) and str(dug) == str(_dug):
		return
	_holes = list.slice(0, MAX_HOLES)
	_dug = dug
	for m in _mats.values():
		_hole_params(m)
	if is_instance_valid(_live):
		_collide(_live, _live_t, _live_h)


# In a room under the land, between its floor (or a little in it, as props lie) and its ceiling? Nobody else has any business down there: main.gd
# lost_at, net_game.gd _under_ground.
static func dug_at(p: Vector3) -> bool:
	for d: Dictionary in _dug:
		if p.y > float(d["bottom"]) - 0.1 and p.y < float(d["top"]):
			var at := _to_hole(Vector2(p.x, p.z), d)
			if absf(at.x) < float(d["hx"]) and absf(at.y) < float(d["hz"]):
				return true
	return false


static func _hole_params(m: ShaderMaterial) -> void:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	a.resize(MAX_HOLES)
	b.resize(MAX_HOLES)
	for k in _holes.size():
		var hd: Dictionary = _holes[k]
		var c: Vector2 = hd["c"]
		var ax: Vector2 = hd["ax"]
		var az: Vector2 = hd["az"]
		a[k] = Vector4(c.x, c.y, hd["hx"], hd["hz"])
		b[k] = Vector4(ax.x, ax.y, az.x, az.y)
	var lo := PackedFloat32Array()
	lo.resize(MAX_HOLES)
	for k in _holes.size():
		lo[k] = _holes[k]["bottom"]
	m.set_shader_parameter("hole_a", a)
	m.set_shader_parameter("hole_b", b)
	m.set_shader_parameter("hole_lo", lo)
	m.set_shader_parameter("holes", _holes.size())


# The land's collision: the height map, and round any hole the squares it touches as a mesh with the hole cut out
# of it (a height map can't have a hole: those squares are dropped out of the way under it instead).
# (`turned`: where a height goes in the shape, which lies a quarter turn round: see make)
static func _collide(root: Node3D, t: Dictionary, h: PackedFloat32Array) -> void:
	var body := root.get_node_or_null("Body")
	if body == null:
		return
	var cs := body.get_node_or_null("Land") as CollisionShape3D
	var old := body.get_node_or_null("HoleRim")
	if old:
		old.free()
	var n := int(t["n"])
	var step := float(t["step"])
	var o := -(n - 1) * step * 0.5
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	# (you walk on the lava, not in it: it can't be seen through, and a small disguised demon would vanish under it)
	var least := float(t["water"]) if t["biome"] == "swamp" and t.has("water") else -INF
	var turned := func(k: int) -> int: return (k % n) * n + n - 1 - k / n
	for j in n:
		for i in n:
			hs[i * n + n - 1 - j] = maxf(h[j * n + i], least) / step
	var faces := PackedVector3Array()
	if not _holes.is_empty():
		# the squares under a hole (and over a room) lose their corners; every square touching one of those is drawn as a mesh
		var low := {}
		for hd: Dictionary in _holes + _dug:
			var bb := _hole_box(hd)
			for j in range(maxi(0, floori((bb.position.y - o) / step)), mini(n - 1, ceili((bb.end.y - o) / step))):
				for i in range(maxi(0, floori((bb.position.x - o) / step)), mini(n - 1, ceili((bb.end.x - o) / step))):
					if _square_meets_hole(o + i * step, o + j * step, step, hd):
						for c in [j * n + i, j * n + i + 1, (j + 1) * n + i, (j + 1) * n + i + 1]:
							low[c] = minf(low.get(c, INF), float(hd["bottom"]) - 3.0)
		var squares := {}
		for c in low:
			var ci := int(c) % n
			var cj := int(c) / n
			for dj in [-1, 0]:
				for di in [-1, 0]:
					var si: int = ci + di
					var sj: int = cj + dj
					if si >= 0 and sj >= 0 and si < n - 1 and sj < n - 1:
						squares[sj * n + si] = true
		for sq in squares:
			var si := int(sq) % n
			var sj := int(sq) / n
			var a := sj * n + si
			var p00 := Vector3(o + si * step, h[a], o + sj * step)
			var p10 := Vector3(o + (si + 1) * step, h[a + 1], o + sj * step)
			var p11 := Vector3(o + (si + 1) * step, h[a + n + 1], o + (sj + 1) * step)
			var p01 := Vector3(o + si * step, h[a + n], o + (sj + 1) * step)
			for tri in [[p00, p10, p11], [p00, p11, p01]]:
				var pieces := [tri]
				for hd in _holes:
					if not _hole_box(hd).intersects(Rect2(p00.x, p00.z, step, step), true):
						continue
					var kept := []
					for pc in pieces:
						kept.append_array(_outside_hole(pc, hd))
					pieces = kept
				for pc in pieces:
					var poly: Array = pc
					for k in range(1, poly.size() - 1):
						faces.append(poly[0])
						faces.append(poly[k])
						faces.append(poly[k + 1])
		for c in low:
			hs[turned.call(int(c))] = float(low[c]) / step
	if cs:
		var shape := cs.shape as HeightMapShape3D
		shape.map_data = hs
	if not faces.is_empty():
		var rim := CollisionShape3D.new()
		rim.name = "HoleRim"
		var cps := ConcavePolygonShape3D.new()
		cps.backface_collision = true
		cps.set_faces(faces)
		rim.shape = cps
		body.add_child(rim)


static func _hole_box(hd: Dictionary) -> Rect2:
	var c: Vector2 = hd["c"]
	var ex := (hd["ax"] as Vector2).abs() * float(hd["hx"]) + (hd["az"] as Vector2).abs() * float(hd["hz"])
	return Rect2(c - ex, ex * 2.0)


static func _to_hole(p: Vector2, hd: Dictionary) -> Vector2:
	var d: Vector2 = p - hd["c"]
	return Vector2(d.dot(hd["ax"]), d.dot(hd["az"]))


static func _square_meets_hole(x0: float, z0: float, step: float, hd: Dictionary) -> bool:
	var sq := PackedVector2Array([Vector2(x0, z0), Vector2(x0 + step, z0), Vector2(x0 + step, z0 + step), Vector2(x0, z0 + step)])
	return not Geometry2D.intersect_polygons(sq, _hole_poly(hd, 0.0)).is_empty()


# The hole's outline (grown by `grow` metres), on the map.
static func _hole_poly(hd: Dictionary, grow: float) -> PackedVector2Array:
	var c: Vector2 = hd["c"]
	var ax: Vector2 = hd["ax"]
	var az: Vector2 = hd["az"]
	var hx := float(hd["hx"]) + grow
	var hz := float(hd["hz"]) + grow
	return PackedVector2Array([c - ax * hx - az * hz, c + ax * hx - az * hz, c + ax * hx + az * hz, c - ax * hx + az * hz])


# The parts of a flat land triangle (3D points) outside a hole: up to four convex pieces (left of it, right of it,
# and in front of and behind it between those), heights from the triangle's own plane.
static func _outside_hole(tri: Array, hd: Dictionary) -> Array:
	var c: Vector2 = hd["c"]
	var ax: Vector2 = hd["ax"]
	var az: Vector2 = hd["az"]
	var hx := float(hd["hx"])
	var hz := float(hd["hz"])
	const BIG := 10000.0
	var regions := [[-BIG, -hx, -BIG, BIG], [hx, BIG, -BIG, BIG], [-hx, hx, -BIG, -hz], [-hx, hx, hz, BIG]]
	var flat := PackedVector2Array()
	for p in tri:
		flat.append(Vector2((p as Vector3).x, (p as Vector3).z))
	var a: Vector3 = tri[0]
	var nrm: Vector3 = ((tri[1] as Vector3) - a).cross((tri[2] as Vector3) - a)
	if absf(nrm.y) < 0.000001:
		return [tri]
	var out := []
	for r in regions:
		var reg := PackedVector2Array()
		for q in [Vector2(r[0], r[2]), Vector2(r[1], r[2]), Vector2(r[1], r[3]), Vector2(r[0], r[3])]:
			reg.append(c + ax * q.x + az * q.y)
		for piece in Geometry2D.intersect_polygons(flat, reg):
			var poly: PackedVector2Array = piece
			if poly.size() < 3:
				continue
			var pts := []
			for v in poly:
				# (on the triangle's plane: nrm . (p - a) = 0)
				var y := a.y - (nrm.x * (v.x - a.x) + nrm.z * (v.y - a.z)) / nrm.y
				pts.append(Vector3(v.x, y, v.y))
			out.append(pts)
	return out


static var _mats := {}


static func material(biome: String, water: float, snow: bool) -> ShaderMaterial:
	var key := "%s|%.2f|%s|%d" % [biome, water, snow, GroundBlock._quality()]
	if not _mats.has(key):
		GroundBlock._globals()
		var m := ShaderMaterial.new()
		m.shader = _shader(GroundBlock._quality() == 0, biome == "swamp")
		m.set_shader_parameter("biome", _BIOME_ID.get(biome, 0))
		m.set_shader_parameter("water", water)
		m.set_shader_parameter("snowy", 1.0 if biome == "snowfield" else 0.0)
		_hole_params(m)
		_mats[key] = m
	return _mats[key]


static var _shaders := {}


# The ground blocks' own surfaces (everything above their vertex()), mixed by slope and height for each biome.
static func _shader(low: bool, swamp := false) -> Shader:
	var k := ("low" if low else "full") + ("_swamp" if swamp else "")
	if not _shaders.has(k):
		var src: String = GroundBlock.SHADER
		var helpers := src.substr(0, src.find("void vertex()"))
		helpers = helpers.replace("render_mode cull_back;", "render_mode cull_back;\nuniform int biome = 0;\nuniform float water = -999.0;\nuniform float snowy = 0.0;\nvarying float slope;" + GroundBlock.part(0) + ("\n#define LOW" if low else ""))   # (part 0: what can lie beside the land and blend into it)
		var code: String = helpers + _TERRAIN_MAIN
		if swamp:   # (Dec 22: the ground the lava swamp's scenery has, so the two run together)
			code = helpers + LavaSwamp().GROUND + _TERRAIN_MAIN.replace("land_top(biome, water, p, y, slope, c, h, em);", "sw_ground(p, y - water, slope, pxm, c, h, em);")
		_shaders[k] = load("res://scripts/shader_ahead.gd").of(code)
	return _shaders[k]


const _TERRAIN_MAIN := """
uniform vec4 hole_a[16];   // holes cut in the land (an open grave): middle x, z, half sizes along its own x and z
uniform vec4 hole_b[16];   // its own x and z directions on the map
uniform float hole_lo[16]; // its floor: the land over this is cut away
uniform int holes = 0;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = wp;
	op = VERTEX;
	on = NORMAL;
	bs = vec2(100.0);
	across = wp.x;
	dep = 0.0;
	slope = 1.0 - NORMAL.y;
}

void fragment() {
	for (int k = 0; k < holes; k++) {
		vec2 d = wp.xz - hole_a[k].xy;
		if (abs(dot(d, hole_b[k].xy)) < hole_a[k].z && abs(dot(d, hole_b[k].zw)) < hole_a[k].w && wp.y > hole_lo[k]) { discard; }
	}
	pxm = max(length(dFdx(wp.xz)), length(dFdy(wp.xz)));
	vec2 p = wp.xz;
	float y = wp.y;
	vec3 c; float h; vec3 em;
	land_top(biome, water, p, y, slope, c, h, em);
#ifndef LOW
	// where a ground block meets the land, the two blend (ground_mix.gd)
	int nk; float ng; float nw; vec3 nt;
	ground_neighbour(p, -1, 0.0, 0.0, nk, ng, nw, nt);
	if (nk >= 0) {
		vec3 nc; float nh;
		top_mat_k(nk, ng, p, wp.x, nc, nh);
		c = mix(c, nc * nt, nw);
		h = mix(h, nh, nw);
		em *= 1.0 - nw;
	}
#endif
	EMISSION = em;
	float s = slope + (n2(p * 0.7) - 0.5) * 0.06;
	// snow lies on the flatter ground (the map's weather, or a snowfield)
	float cover = max(snow_cover, snowy);
	float sn = smoothstep(0.35, 0.75, 1.0 - s + (n2(p * 2.5) - 0.5) * 0.35 - (1.0 - cover) * 0.4) * clamp(cover * 1.4, 0.0, 1.0);
	c = mix(c, vec3(0.85, 0.88, 0.95), sn);
	ALBEDO = c;
	ROUGHNESS = biome == 5 ? 0.8 : 0.95;
	SPECULAR = 0.3;
#ifndef LOW
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float dhx = dFdx(h);
	float dhy = dFdy(h);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - sn));
	AO = clamp(0.55 + h * 30.0, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.3;
#endif
}
"""


# The lava swamp's own (loaded only for a map that has one).
static func LavaSwamp() -> GDScript:
	return load("res://scripts/lava_swamp.gd")


# Slow lava over the low ground (it does no harm, like the moat's).
static func _lava(level: float, size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Lava"
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	mi.mesh = pm
	mi.position.y = level
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = LavaSwamp().lava_material()
	return mi


# Still water over the low ground: a sheet, a little see-through near the shore, with slow ripples.
static func _water(level: float, size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	pm.subdivide_width = 0
	pm.subdivide_depth = 0
	mi.mesh = pm
	mi.position.y = level
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(_WATER)
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.material_override = m
	return mi


const _WATER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_always;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 wp;
float h2(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = TIME * 0.25;
	vec2 p = wp.xz;
	float a = n2(p * 1.3 + vec2(t, t * 0.6)) + n2(p * 2.9 - vec2(t * 0.8, t));
	float b = n2(p * 1.3 + vec2(t, t * 0.6) + vec2(0.07, 0.0)) + n2(p * 2.9 - vec2(t * 0.8, t) + vec2(0.07, 0.0));
	float c = n2(p * 1.3 + vec2(t, t * 0.6) + vec2(0.0, 0.07)) + n2(p * 2.9 - vec2(t * 0.8, t) + vec2(0.0, 0.07));
	vec3 nw = normalize(vec3((a - b) * 0.6, 1.0, (a - c) * 0.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	// how deep the water is here, from the depth buffer: clear at the shore, deeper green-blue further out
	float zd = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 vpos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zd, 1.0);
	vpos.xyz /= vpos.w;
	float deep = clamp((VERTEX.z - vpos.z) * 0.9, 0.0, 1.0);
	ALBEDO = mix(vec3(0.16, 0.3, 0.3), vec3(0.03, 0.12, 0.16), deep);
	ALPHA = mix(0.35, 0.85, deep);
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
"""



# ---- shaping by hand (Ted, Dec 2: raise, lower, smooth and flatten brushes in Creative) ----

const LOWEST := -3.0
const HIGHEST := 15.0
const HAND_SLOPE := 1.0      # hand-shaped ground can be steeper than a template, but no steeper than you can walk up


# Level ground of this kind, to shape by hand (a flat map that gets sculpted becomes this).
static func flat(biome: String, half: float) -> Dictionary:
	var span := half * 2.0 + 6.0
	var step := maxf(1.0, span / float(MAX_N - 1))
	var n := mini(MAX_N, ceili(span / step) + 1)
	var h := PackedFloat32Array()
	h.resize(n * n)
	return {"biome": biome, "seed": 0, "step": step, "n": n, "h": pack(h), "shaped": true}


# The same ground laid over a map of another size (hand-shaped ground is kept, not made again: past the old
# edge it carries on level with it).
static func resample(t: Dictionary, half: float) -> Dictionary:
	var old_h := unpack(t)
	var span := half * 2.0 + 6.0
	var step := maxf(1.0, span / float(MAX_N - 1))
	var n := mini(MAX_N, ceili(span / step) + 1)
	var o := -(n - 1) * step * 0.5
	var h := PackedFloat32Array()
	h.resize(n * n)
	for j in n:
		for i in n:
			h[j * n + i] = height_at(t, old_h, o + i * step, o + j * step)
	var out := t.duplicate()
	out["step"] = step
	out["n"] = n
	out["h"] = pack(h)
	return out


# One dab of a brush at (x, z): `mode` raise, lower, smooth or flatten (to `level`), `r` metres across the middle
# of it, `amount` how much this dab does (raise/lower: metres at the middle). Returns whether anything changed.
static func brush(t: Dictionary, h: PackedFloat32Array, mode: String, x: float, z: float, r: float, amount: float, level := 0.0) -> bool:
	var n := int(t["n"])
	var step := float(t["step"])
	var o := -(n - 1) * step * 0.5
	var i0 := maxi(0, floori((x - r - o) / step))
	var i1 := mini(n - 1, ceili((x + r - o) / step))
	var j0 := maxi(0, floori((z - r - o) / step))
	var j1 := mini(n - 1, ceili((z + r - o) / step))
	if i0 > i1 or j0 > j1:
		return false
	last_rect = Rect2i(i0, j0, i1 - i0 + 1, j1 - j0 + 1)
	var before := h.duplicate() if mode == "smooth" else PackedFloat32Array()
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var d := Vector2(o + i * step - x, o + j * step - z).length() / r
			if d >= 1.0:
				continue
			var w := (1.0 - d * d) * (1.0 - d * d)   # (soft all the way to the brush's edge)
			var a := j * n + i
			var v := h[a]
			match mode:
				"raise":
					v += amount * w
				"lower":
					v -= amount * w
				"smooth":
					var sum := 0.0
					var cnt := 0.0
					for o2 in [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, 1], [-1, 1], [1, -1]]:
						var ii: int = i + int(o2[0])
						var jj: int = j + int(o2[1])
						if ii >= 0 and jj >= 0 and ii < n and jj < n:
							sum += before[jj * n + ii]
							cnt += 1.0
					v = lerpf(v, sum / cnt, clampf(amount * w, 0.0, 1.0))
				"flatten":
					v = lerpf(v, level, clampf(amount * w, 0.0, 1.0))
			h[a] = clampf(v, LOWEST, HIGHEST)
	return true


static var last_rect := Rect2i()   # the heights the last dab could change (x = column, y = row)


# A dab that works across the slope (Ted, Dec 6: "sculpting should work at an angle on hill faces"). The brush is a
# disc lying on the land (`nrm`, the land's normal measured across the brush: normal_at), so on a steep face it
# covers the face evenly instead of stretching down it; raise and lower push the ground out along `nrm` (the land
# is moved that way and sampled back onto the heights, so a bulge grows out of the face rather than a column
# straight up), and flatten levels to the tilted plane through `plane_at` with normal `plane_n`. Smooth is the
# same as brush(). `at` is the point on the land under the mouse.
static func brush_tilted(t: Dictionary, h: PackedFloat32Array, mode: String, at: Vector3, r: float, amount: float,
		nrm: Vector3, plane_at := Vector3.ZERO, plane_n := Vector3.UP) -> bool:
	if mode == "smooth":
		return brush(t, h, mode, at.x, at.z, r, amount)
	var n := int(t["n"])
	var step := float(t["step"])
	var o := -(n - 1) * step * 0.5
	var i0 := maxi(0, floori((at.x - r - o) / step))
	var i1 := mini(n - 1, ceili((at.x + r - o) / step))
	var j0 := maxi(0, floori((at.z - r - o) / step))
	var j1 := mini(n - 1, ceili((at.z + r - o) / step))
	if i0 > i1 or j0 > j1:
		return false
	last_rect = Rect2i(i0, j0, i1 - i0 + 1, j1 - j0 + 1)
	nrm = nrm.normalized()
	if nrm.y < 0.3:   # (never pushing more sideways than up: the heights can't hang over)
		var flat := Vector2(nrm.x, nrm.z).normalized() * 0.954
		nrm = Vector3(flat.x, 0.3, flat.y)
	plane_n = plane_n.normalized()
	if plane_n.y < 0.3:
		plane_n = Vector3.UP
	var before := h.duplicate()
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var a := j * n + i
			var x := o + i * step
			var z := o + j * step
			var q := Vector3(x - at.x, before[a] - at.y, z - at.z)
			var along := q.dot(nrm)
			if absf(along) > r:
				continue   # (the far side of a ridge: not under the brush)
			var d := (q - nrm * along).length() / r
			if d >= 1.0:
				continue
			var w := (1.0 - d * d) * (1.0 - d * d)
			var v := before[a]
			match mode:
				"raise", "lower":
					var s := amount * w * (1.0 if mode == "raise" else -1.0)
					v = height_at(t, before, x - s * nrm.x, z - s * nrm.z) + s * nrm.y
				"flatten":
					var level := plane_at.y - (plane_n.x * (x - plane_at.x) + plane_n.z * (z - plane_at.z)) / plane_n.y
					v = lerpf(v, level, clampf(amount * w, 0.0, 1.0))
			h[a] = clampf(v, LOWEST, HIGHEST)
	return true


# Which way the land faces round (x, z), measured across a brush of reach r (so the small bumps under it don't
# turn it).
static func normal_at(t: Dictionary, h: PackedFloat32Array, x: float, z: float, r: float) -> Vector3:
	var d := maxf(r * 0.6, float(t["step"]))
	var gx := (height_at(t, h, x + d, z) - height_at(t, h, x - d, z)) / (2.0 * d)
	var gz := (height_at(t, h, x, z + d) - height_at(t, h, x, z - d)) / (2.0 * d)
	return Vector3(-gx, 1.0, -gz).normalized()


static var settled_rect := Rect2i()   # what the last settle() changed (heights; empty: the whole land was checked)


# Done shaping: nothing steeper than you can walk up, and the heights saved. With `rect` (the heights the strokes
# changed), only round there: the rest was already settled, and checking the whole land each time was slow.
static func settle(t: Dictionary, h: PackedFloat32Array, rect := Rect2i()) -> Dictionary:
	if rect.has_area():
		settled_rect = _relax_near(h, int(t["n"]), float(t["step"]), HAND_SLOPE, rect)
	else:
		settled_rect = Rect2i()
		_relax(h, int(t["n"]), float(t["step"]), HAND_SLOPE)
	var out := t.duplicate()
	out["h"] = pack(h)
	out["shaped"] = true
	return out


# Where a ray first meets the ground (null: it doesn't, within `far` metres).
static func ray_hit(t: Dictionary, h: PackedFloat32Array, from: Vector3, dir: Vector3, far := 300.0):
	var step := float(t["step"]) * 0.5
	var prev := from
	var d := 0.0
	if from.y < height_at(t, h, from.x, from.z):
		return null   # (looking from under the ground)
	while d < far:
		d += step
		var p := from + dir * d
		if p.y <= height_at(t, h, p.x, p.z):
			var a := prev
			var b := p
			for k in 12:   # (narrow it down)
				var m := (a + b) * 0.5
				if m.y <= height_at(t, h, m.x, m.z):
					b = m
				else:
					a = m
			return b
		prev = p
	return null
