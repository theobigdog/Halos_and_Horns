# Where ground pieces meet (Ted, Dec 6: "Meeting ground pieces should blend into each other a bit (brimstone into
# ash, each into the grass Land; gravel, dirt likewise) instead of a hard line").
#
# A map of every ground block seen from above, kept as a global shader texture (`ground_mix`, one texel every
# 25 cm): per texel the block's kind (+1; 0 = the bare land or floor), how far its top stands over the land, its
# colour (a place in the palette along the last row) and whether it blends (1) or keeps a hard line (0). The ground block shader
# and the land's shader (terrain.gd) look across a border through a wandering offset; where it lands on another
# soft surface at about the same height they show that surface there instead, so the two interlock in irregular
# patches and fade into each other over most of a metre (ground_block.gd `ground_neighbour`).
#
# Soft (they blend): grass, dirt, gravel, sand, bark chips, cinders and ash, lava cracks, brimstone, the earth floors and red
# earth. Hard (a clean line, and nothing blends across them): the street and paving kinds, sidewalks, edgings, beds
# with a border (landscaping, flowerbed, hell bed), stepping stones and the grave mound; a piece with "blend": false.
#
# Ground blocks put themselves on it (GroundBlock.make / make_shaped call watch(); Drape.ground notes how high the
# land is under them). Model pieces are put on it with track(node, piece): flat floor models count as hard ground,
# and an open grave ("Floor dirt grave") cuts the land away inside its hole (Terrain.set_holes: drawn and walked).
# The map is redrawn once, the frame after any of them comes or goes.
#
# The title screen's set has ground of its own and stays loaded, unseen, all session. It has a map of its own here (title_view,
# show_title): on the one map its lawn and cinders were painted over the land of whatever was being played (Lava Swamp, Dec 23).
extends RefCounted

static var Terrain: GDScript:
	get:
		if Terrain == null:
			Terrain = load("res://scripts/terrain.gd")
		return Terrain
static var Outline: GDScript:
	get:
		if Outline == null:
			Outline = load("res://scripts/ground_outline.gd")
		return Outline

const TEXEL := 0.25
const MAX_TEX := 1024
# the _KIND_ID numbers that blend (keep in step with mix_soft() in GroundBlock.SHADER)
const SOFT := [0, 1, 2, 5, 18, 19, 20, 22, 23, 24, 25, 27, 32]
# Models with a hole dug in them: [half width (x), half length (z), the hole's floor (y)], at scale 1
# (refined_graveyard.gd `_dirt`: a 3 m slab 1.15 m deep, the grave 1.1 x 2.1 m and 1 m deep).
const HOLES := {"halloween/floor_dirt_grave": [0.55, 1.05, 0.15]}
# A building with rooms under the land (Jan 1 2027: acre_heights.gd's catacomb) says so itself, by watch():
#   "holes": [[middle x, middle z, half width, half length, floor], ...]   where the land is open over it
#   "dug":   [[x from, x to, z from, z to, floor, ceiling], ...]           where one may be under the land (Terrain.dug_at), and the land's shape keeps out

static var _nodes := {}      # instance id -> Node3D on the map
static var title_view: Viewport   # (title_screen.gd: whatever stands in this view is the title set's)
static var _title_nodes := {}
static var _title_due := false    # the title set's map has to be drawn
static var _title_up := false     # the title screen shows, so the shaders get its map
static var _title := [null, Vector4(0, 0, 1, 0)]   # [its map, its ground_mix_rect]
static var _queued := false
static var _tex: ImageTexture
static var _ready := false
static var image: Image                  # (the map as last drawn)
static var rect := Vector4(0, 0, 1, 0)   # (ground_mix_rect as last set: the map's corner, metres per texel, on)
static var _lo := Vector2.ZERO   # (the bounds of everything on it, while it's redrawn)
static var _hi := Vector2.ZERO


# The shader globals (once). Called before any ground or land shader is made.
static func globals() -> void:
	if _ready:
		return
	_ready = true
	# (global_shader_parameter_get_list() is editor-only: outside the editor it logs an error and returns nothing.
	# No project setting declares these four, and `_ready` keeps this to once a run, so they are always new here.)
	var have: Array[StringName] = []
	var img := Image.create(1, 2, false, Image.FORMAT_RGBAH)
	_tex = ImageTexture.create_from_image(img)
	if not have.has(&"ground_mix"):
		RenderingServer.global_shader_parameter_add("ground_mix", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, _tex)
	if not have.has(&"ground_mix_rect"):
		RenderingServer.global_shader_parameter_add("ground_mix_rect", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0, 0, 1, 0))
	if not have.has(&"land_biome"):
		RenderingServer.global_shader_parameter_add("land_biome", RenderingServer.GLOBAL_VAR_TYPE_INT, -1)
	if not have.has(&"land_water"):
		RenderingServer.global_shader_parameter_add("land_water", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, -999.0)


# A ground block's node: on the map while it's in the tree. `info`: kind, size, color, cells, cell, blend.
static func watch(node: Node3D, info: Dictionary) -> void:
	node.set_meta("gmix", info)
	if node.has_meta("gmix_on"):
		return
	node.set_meta("gmix_on", true)
	node.tree_entered.connect(func(): _enter(node))
	node.tree_exiting.connect(func(): _leave(node))


# A map piece that isn't a ground block (main._build_map and Creative's _make_node, for "model" pieces): an open
# grave cuts the land, a flat floor model is hard ground. Anything else is ignored.
static func track(node: Node3D, p: Dictionary) -> void:
	if str(p.get("type", "")) != "model":
		return
	var id := str(p.get("model", ""))
	var sc: Vector3 = Vector3.ONE
	if p.has("size"):
		var a: Array = p["size"]
		sc = Vector3(float(a[0]), float(a[1]), float(a[2]))
	if HOLES.has(id):
		watch(node, {"hole": HOLES[id], "scale": sc, "foot": Vector2(3.0, 3.0), "top": 1.15})
	elif id.begins_with("halloween/floor_dirt") or id.begins_with("dungeon/floor") or id.begins_with("halloween/path"):
		var sz: Vector3 = load("res://scripts/models.gd").size(id) * sc
		if sz.y <= 0.6 and int(p.get("repeat", 1)) <= 1 and int(p.get("repeat2", 1)) <= 1:
			watch(node, {"floor": Vector2(sz.x, sz.z), "top": sz.y})


static func _enter(node: Node3D) -> void:
	if is_instance_valid(title_view) and node.get_viewport() == title_view:
		_title_nodes[node.get_instance_id()] = node
		_title_due = true
		_start()
		return
	_nodes[node.get_instance_id()] = node
	_queue()


static func _leave(node: Node3D) -> void:
	if _title_nodes.erase(node.get_instance_id()):
		_title_due = true
		_start()
		return
	_nodes.erase(node.get_instance_id())
	_queue()


# The title screen comes up or goes (title_screen.gd): the shaders get its set's map, or the game's.
static func show_title(on: bool) -> void:
	if on == _title_up:
		return
	_title_up = on
	globals()
	_show()


static func _show() -> void:
	RenderingServer.global_shader_parameter_set("ground_mix", _title[0] if _title_up and _title[0] != null else _tex)
	RenderingServer.global_shader_parameter_set("ground_mix_rect", _title[1] if _title_up else rect)


# Redrawn the frame after a piece comes or goes, and while one is being moved (Creative's drag: so the old place
# doesn't keep a ghost of it painted on the land): a cheap look at where they all are, every frame, while there are any.
static func _queue() -> void:
	_queued = true
	_start()


static func _start() -> void:
	if _ticking:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_ticking = true
	tree.process_frame.connect(_tick_call())


static var _ticking := false
static var _tick_fn := Callable()
static var _where := 0.0
static var _look_at := 0       # when to look at where they all are again (msec), outside Creative


static func _tick_call() -> Callable:
	if not _tick_fn.is_valid():
		_tick_fn = func(): _tick()
	return _tick_fn


static func _tick() -> void:
	if _title_due:
		_title_due = false
		_draw(_title_nodes, true)
	# (a piece is only dragged in Creative: anywhere else four looks a second are plenty)
	var now := Time.get_ticks_msec()
	if not _queued and now < _look_at and not _building():
		return
	_look_at = now + 250
	var sig := 0.0
	var k := 1.0
	for id in _nodes.keys():
		var node: Node3D = _nodes[id]
		if not is_instance_valid(node) or not node.is_inside_tree():
			_nodes.erase(id)
			_queued = true
			continue
		var xf := node.global_transform
		sig += (xf.origin.x * 1.31 + xf.origin.y * 7.17 + xf.origin.z * 3.73 + xf.basis.x.x * 11.3 + xf.basis.x.z * 13.9) * k
		k += 0.618
	if sig != _where:
		_where = sig
		_queued = true
	if _queued:
		_rebuild()
	if _nodes.is_empty():
		var tree := Engine.get_main_loop() as SceneTree
		if tree and tree.process_frame.is_connected(_tick_call()):
			tree.process_frame.disconnect(_tick_call())
		_ticking = false


static func _building() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var main = tree.get_first_node_in_group("main_game") if tree != null else null
	return main != null and main.editor != null and main.editor.active()


# Redraw the map now (normally it's done the frame after a change).
static func rebuild_now() -> void:
	_rebuild()


static func _rebuild() -> void:
	_queued = false
	_draw(_nodes, false)


static func _draw(nodes: Dictionary, title: bool) -> void:
	globals()
	var blocks := []    # [offset, kind + 1, tint, soft, Transform3D, local rects]
	var holes := []
	var dug := []
	_lo = Vector2(INF, INF)
	_hi = Vector2(-INF, -INF)
	for id in nodes.keys():
		var node: Node3D = nodes[id]
		if not is_instance_valid(node) or not node.is_inside_tree():
			nodes.erase(id)
			continue
		var info: Dictionary = node.get_meta("gmix", {})
		var xf := node.global_transform
		if (xf.basis.y.normalized()).y < 0.9:
			continue   # (tipped on its side: no top)
		if info.has("dug"):
			for e: Array in info["holes"]:
				holes.append(_hole_at(xf, e[0], e[1], e[2], e[3], e[4]))
			for e: Array in info["dug"]:
				var room := _hole_at(xf, (e[0] + e[1]) * 0.5, (e[2] + e[3]) * 0.5, (e[1] - e[0]) * 0.5, (e[3] - e[2]) * 0.5, e[4])
				room["top"] = xf.origin.y + float(e[5]) * xf.basis.y.length()
				dug.append(room)
			continue
		if info.has("hole"):
			var hd: Array = info["hole"]
			var sc: Vector3 = info["scale"]
			holes.append(_hole_at(xf, 0.0, 0.0, float(hd[0]) * sc.x, float(hd[1]) * sc.z, 0.0))
			holes[-1]["bottom"] = xf.origin.y + float(hd[2]) * sc.y
			var foot: Vector2 = info["foot"]
			_add(blocks, xf, _land_under(xf.origin), [Rect2(-foot.x * sc.x * 0.5, -foot.y * sc.z * 0.5, foot.x * sc.x, foot.y * sc.z)],
					float(info["top"]) * sc.y, 255, Color.WHITE, false)
			continue
		if info.has("floor"):
			var f: Vector2 = info["floor"]
			_add(blocks, xf, _land_under(xf.origin), [Rect2(-f.x * 0.5, -f.y * 0.5, f.x, f.y)], float(info["top"]), 255, Color.WHITE, false)
			continue
		var kind := str(info.get("kind", "grass"))
		var kid: int = load("res://scripts/ground_block.gd")._KIND_ID.get(kind, -1)
		if kid < 0:
			continue
		var size: Vector3 = info["size"]
		var base: float = node.get_meta("drape_base", 0.0)
		var soft: bool = kid in SOFT and bool(info.get("blend", true))
		var parts := _rects(size, str(info.get("cells", "")), float(info.get("cell", 1.0)))
		if info.has("plan"):   # (round corners, a side cropped: ground_outline.gd)
			parts = Outline.over(parts, info["plan"])
		_add(blocks, xf, base, parts, size.y, kid + 1 + float(info.get("grow", 0.0)) * 0.4,   # (moss to meadow: a fraction either way, the shader's mix_grow)
				info.get("color", Color.WHITE), soft, node, int(info.get("straight", 0)), info["plan"].rect if info.has("plan") else Rect2(-size.x * 0.5, -size.z * 0.5, size.x, size.z))
	if not title:
		Terrain.set_holes(holes, dug)
	if blocks.is_empty():
		if title:
			_title[1] = Vector4(0, 0, 1, 0)
		else:
			rect = Vector4(0, 0, 1, 0)
		if title == _title_up:
			_show()
		return
	var lo := _lo - Vector2(2, 2)
	var hi := _hi + Vector2(2, 2)
	var ts := maxf(TEXEL, maxf(hi.x - lo.x, hi.y - lo.y) / float(MAX_TEX))
	var w := clampi(ceili((hi.x - lo.x) / ts), 1, MAX_TEX)
	var hgt := clampi(ceili((hi.y - lo.y) / ts), 1, MAX_TEX)
	w = maxi(w, 8)
	# (half floats: every number in it is small. The last row is the colours' palette, B is a place in it.)
	var img := Image.create(w, hgt + 1, false, Image.FORMAT_RGBAH)
	var palette := [Color.WHITE]
	blocks.sort_custom(func(a, b): return a[0] < b[0])   # (the higher top wins where two overlap)
	for b in blocks:
		var off: float = b[0]
		var tint: Color = b[2]
		var pi := palette.find(tint)
		if pi < 0 and palette.size() < mini(w, 255):
			palette.append(tint)
			pi = palette.size() - 1
		var col := Color(float(b[1]), off, float(maxi(pi, 0)), 1.0 if b[3] else 0.0)
		var bxf: Transform3D = b[4]
		var flat := absf(bxf.basis.x.normalized().y) < 0.02 and absf(bxf.basis.z.normalized().y) < 0.02
		var square := flat and (absf(bxf.basis.x.normalized().x) > 0.999 or absf(bxf.basis.x.normalized().z) > 0.999)
		for r in b[5]:
			if r is Rect2:
				_paint(img, r, bxf, col, square, lo, ts, w, hgt)
			else:
				_paint_poly(img, r, bxf, col, lo, ts, w, hgt)
		# its sides kept straight (Ted, Dec 13; GroundBlock.straight_of): a band along each painted as hard ground, so
		# neither this block nor its neighbour looks across that side (the look-across reaches 0.9 m at most)
		var straight: int = b[7]
		if b[3] and straight != 0:
			var hard := Color(col.r, col.g, col.b, 0.0)
			for band in _bands(b[8], straight):
				for r in b[5]:
					if not r is Rect2:
						_paint_poly(img, Outline.clip_rect(r, band), bxf, hard, lo, ts, w, hgt)
						continue
					var cut := (r as Rect2).intersection(band)
					if cut.has_area():
						_paint(img, cut, bxf, hard, square, lo, ts, w, hgt)
	for k in palette.size():
		var lc: Color = (palette[k] as Color).srgb_to_linear()
		img.set_pixel(k, hgt, Color(lc.r, lc.g, lc.b, 1.0))
	var on := Vector4(lo.x, lo.y, ts, 1.0)
	if title:
		_title = [ImageTexture.create_from_image(img), on]
	else:
		image = img
		rect = on
		if _tex.get_width() == w and _tex.get_height() == hgt + 1 and _tex.get_format() == Image.FORMAT_RGBAH:
			_tex.update(img)
		else:
			_tex.set_image(img)
	if title == _title_up:
		_show()
	_joins(blocks, img, lo, ts, w, hgt)


# A hole as Terrain keeps them: its middle, its own two directions, half sizes, its floor.
static func _hole_at(xf: Transform3D, x: float, z: float, hx: float, hz: float, low: float) -> Dictionary:
	var at := xf * Vector3(x, 0, z)
	var bx := xf.basis.x.normalized()
	var bz := xf.basis.z.normalized()
	return {"c": Vector2(at.x, at.z), "ax": Vector2(bx.x, bx.z).normalized(), "az": Vector2(bz.x, bz.z).normalized(),
			"hx": hx * xf.basis.x.length(), "hz": hz * xf.basis.z.length(), "bottom": xf.origin.y + low * xf.basis.y.length()}


# One rectangle of a block (its own x/z) painted onto the map in `col`.
static func _paint(img: Image, rect: Rect2, bxf: Transform3D, col: Color, square: bool, lo: Vector2, ts: float, w: int, hgt: int) -> void:
	var cs := [bxf * Vector3(rect.position.x, 0, rect.position.y), bxf * Vector3(rect.end.x, 0, rect.position.y),
			bxf * Vector3(rect.end.x, 0, rect.end.y), bxf * Vector3(rect.position.x, 0, rect.end.y)]
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for c in cs:
		mn = mn.min(Vector2(c.x, c.z))
		mx = mx.max(Vector2(c.x, c.z))
	var i0 := clampi(roundi((mn.x - lo.x) / ts), 0, w)
	var i1 := clampi(roundi((mx.x - lo.x) / ts), 0, w)
	var j0 := clampi(roundi((mn.y - lo.y) / ts), 0, hgt)
	var j1 := clampi(roundi((mx.y - lo.y) / ts), 0, hgt)
	if i1 <= i0 or j1 <= j0:
		return
	if square:
		img.fill_rect(Rect2i(i0, j0, i1 - i0, j1 - j0), col)
		return
	# (turned at an angle: texel by texel)
	var inv := bxf.affine_inverse()
	for j in range(j0, j1):
		for i in range(i0, i1):
			var lp := inv * Vector3(lo.x + (i + 0.5) * ts, bxf.origin.y, lo.y + (j + 0.5) * ts)
			if rect.has_point(Vector2(lp.x, lp.z)):
				img.set_pixel(i, j, col)


# A convex outline of a block's (its own x/z) painted onto the map, a row of texels at a time.
static func _paint_poly(img: Image, poly: PackedVector2Array, bxf: Transform3D, col: Color, lo: Vector2, ts: float, w: int, hgt: int) -> void:
	if poly.size() < 3:
		return
	var pts := PackedVector2Array()
	var z0 := INF
	var z1 := -INF
	for v in poly:
		var c := bxf * Vector3(v.x, 0, v.y)
		pts.append((Vector2(c.x, c.z) - lo) / ts)
		z0 = minf(z0, pts[-1].y)
		z1 = maxf(z1, pts[-1].y)
	for j in range(clampi(ceili(z0 - 0.5), 0, hgt), clampi(ceili(z1 - 0.5), 0, hgt)):
		var y := j + 0.5
		var x0 := INF
		var x1 := -INF
		for k in pts.size():
			var a := pts[k]
			var b := pts[(k + 1) % pts.size()]
			if (a.y <= y) != (b.y <= y):
				var x := a.x + (b.x - a.x) * (y - a.y) / (b.y - a.y)
				x0 = minf(x0, x)
				x1 = maxf(x1, x)
		if x1 <= x0:
			continue
		var i0 := clampi(ceili(x0 - 0.5), 0, w)
		var i1 := clampi(ceili(x1 - 0.5), 0, w)
		if i1 > i0:
			img.fill_rect(Rect2i(i0, j, i1 - i0, 1), col)


const BAND := 1.1   # (how far in from a straight side nothing blends: past the 0.9 m the look-across reaches)


# The bands along a block's straight sides, in its own x/z (each at most half the block across when the side
# opposite still blends, so a narrow block keeps some blend there). `r`: the block, or what a crop left of it.
static func _bands(r: Rect2, straight: int) -> Array:
	var out := []
	var bx_w := minf(BAND, r.size.x if straight & 2 != 0 else r.size.x * 0.5)   # (W band: the whole width if E is straight too)
	var bx_e := minf(BAND, r.size.x if straight & 8 != 0 else r.size.x * 0.5)
	var bz_n := minf(BAND, r.size.y if straight & 4 != 0 else r.size.y * 0.5)
	var bz_s := minf(BAND, r.size.y if straight & 1 != 0 else r.size.y * 0.5)
	if straight & 1 != 0:   # N (-z)
		out.append(Rect2(r.position.x, r.position.y, r.size.x, bz_n))
	if straight & 2 != 0:   # E (+x)
		out.append(Rect2(r.end.x - bx_e, r.position.y, bx_e, r.size.y))
	if straight & 4 != 0:   # S (+z)
		out.append(Rect2(r.position.x, r.end.y - bz_s, r.size.x, bz_s))
	if straight & 8 != 0:   # W (-x)
		out.append(Rect2(r.position.x, r.position.y, bx_w, r.size.y))
	return out


# Which sides of each plain block butt against other ground whose top is at least as high (give or take 3 cm):
# those are squared off (GroundBlock.square_sides), so no groove runs down the join. Read off the map just drawn,
# a little past each side, every 40 cm or so along it; most of the side has to be met.
static func _joins(blocks: Array, img: Image, lo: Vector2, ts: float, w: int, hgt: int) -> void:
	var gb: GDScript = load("res://scripts/ground_block.gd")
	for b in blocks:
		var node: Node3D = b[6]
		if node == null or not node.has_meta("box"):
			continue
		var off: float = b[0]
		var xf: Transform3D = b[4]
		var sz: Vector3 = (node.get_meta("box") as Array)[0]
		var mask := 0
		for s in 4:
			var out := Vector3(1, 0, 0) if s == 0 else Vector3(-1, 0, 0) if s == 1 else Vector3(0, 0, 1) if s == 2 else Vector3(0, 0, -1)
			var along := Vector3(0, 0, 1) if s < 2 else Vector3(1, 0, 0)
			var half := sz.z * 0.5 if s < 2 else sz.x * 0.5
			var from := 0.0
			if node.has_meta("box_sides"):   # (round corners, a crop: only the straight part of a side that is left)
				var run: Array = node.get_meta("box_sides")[s]
				if run.is_empty():
					continue
				from = (run[0] + run[1]) * 0.5
				half = (run[1] - run[0]) * 0.5
			var edge := out * (sz.x * 0.5 if s < 2 else sz.z * 0.5)
			var wout := (xf.basis * out).normalized() * ts * 0.6
			var n := maxi(3, ceili(half * 2.0 / 0.4))
			var met := 0
			for k in n:
				var lp := edge + along * (from - half + (k + 0.5) * half * 2.0 / n)
				var wp := xf * lp + wout
				var i := floori((wp.x - lo.x) / ts)
				var j := floori((wp.z - lo.y) / ts)
				if i < 0 or j < 0 or i >= w or j >= hgt:
					continue
				var m := img.get_pixel(i, j)
				if m.r > 0.5 and m.g >= off - 0.03:
					met += 1
			if met >= ceili(n * 0.85):
				mask |= 1 << s
		gb.square_sides(node, mask)


# One piece's ground: [its top over the land, kind + 1 (255: a model), colour, soft, where, rectangles]; the map's
# bounds grow to take it in.
static func _add(blocks: Array, xf: Transform3D, base: float, rects: Array, top: float, code: float, color: Color, soft: bool, node: Node3D = null,
		straight := 0, whole := Rect2()) -> void:
	blocks.append([xf.origin.y + top - base, code, color, soft, xf, rects, node, straight, whole])
	for r in rects:
		var rect: Rect2 = r if r is Rect2 else Outline.bounds(r)
		for c in [Vector3(rect.position.x, 0, rect.position.y), Vector3(rect.end.x, 0, rect.end.y),
				Vector3(rect.end.x, 0, rect.position.y), Vector3(rect.position.x, 0, rect.end.y)]:
			var wc: Vector3 = xf * c
			_lo = _lo.min(Vector2(wc.x, wc.z))
			_hi = _hi.max(Vector2(wc.x, wc.z))


# How high the land is under a model piece (they aren't bent onto it: they stand at their "pos").
static func _land_under(at: Vector3) -> float:
	return Terrain.live_height(at.x, at.z)


# A block's ground as rectangles in its own x/z (the painted squares, row by row; past the grid's end is ground).
static func _rects(size: Vector3, cells: String, cell: float) -> Array:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	if cells == "":
		return [Rect2(-hx, -hz, size.x, size.z)]
	var rows := cells.split("/")
	var nx := maxi(1, ceili(size.x / cell - 0.001))
	var nz := maxi(1, ceili(size.z / cell - 0.001))
	var out := []
	for cz in nz:
		var cx := 0
		while cx < nx:
			if not _filled(rows, cx, cz):
				cx += 1
				continue
			var c0 := cx
			while cx < nx and _filled(rows, cx, cz):
				cx += 1
			var x0 := -hx + c0 * cell
			var x1 := minf(-hx + cx * cell, hx)
			var z0 := -hz + cz * cell
			var z1 := minf(-hz + (cz + 1) * cell, hz)
			out.append(Rect2(x0, z0, x1 - x0, z1 - z0))
	return out


static func _filled(rows: PackedStringArray, cx: int, cz: int) -> bool:
	if cz < 0 or cz >= rows.size() or cx < 0 or cx >= rows[cz].length():
		return true
	return rows[cz][cx] != "0"
