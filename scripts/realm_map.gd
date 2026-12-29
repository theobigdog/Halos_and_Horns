# The painted map (Dec 25; in the menus' frame since Dec 28): three lands on one painting, the Community Harbor, and between heaven and
# hell the Truce Hall with Box 27 in it. A click on a land flies there; there the names of its maps lie on the places they stand for. What is written around it, the maps' pictures and cards, and
# the way through are realm_pages.gd's, which keeps one of these on its page:
#   var s := RealmMap.make(maps, the path of the map in use)       maps: as MapData.list_maps gives them
#   s.chosen(what)                 a land, "harbor", "hall" or a map's path was clicked, or its name got Enter
#   s.go("demon", names, dark)     to a land, "harbor", or ("") all three; names: they lie on it and can be clicked; dark: 0 to 1
#   s.show_place(path)             a map's place, lit until something else is clicked
# Places, outlines and names: assets/realms/realms.json (RealmData.doc). Unfinished places lie under fog and have no names.
# How it is all drawn: realm_art.gd. Only one land's pictures are there at a time, read in the background; all of them go with it.
extends Control

const Kit = preload("res://scripts/menu_kit.gd")
const Art = preload("res://scripts/realm_art.gd")
const Data = preload("res://scripts/realm_data.gd")
const Box27 = preload("res://scripts/box27_screen.gd")
const Progress = preload("res://scripts/progress.gd")

signal chosen(what: String)

const DRAWING := Rect2(0, 0, 1600, 900)        # what every place in realms.json is measured on
const PARTS := {"_far": Rect2(-1000, -450, 3600, 1800), "": DRAWING, "_t": Rect2(0, -369, 1600, 571.4), "_b": Rect2(0, 697.6, 1600, 571.4),
		"_l": Rect2(-733.3, 0, 935.7, 900), "_r": Rect2(1397.6, 0, 935.7, 900)}
const FLY := 1.15                              # seconds from the full map to a land, or back
const FOG := 0.72                              # how thick the fog looks on the full map (1 once one is there)
const BERTHS := [Vector2(852, 624), Vector2(640, 612), Vector2(1092, 600)]   # up to three boats lie before the harbor
const SAILS := [Color("fff7e6"), Color("f3c08a"), Color("f08d7a"), Color("bfe3ff"), Color("ffe27a"), Color("c8f0b8"), Color("e3c8ff")]

var maps: Array = []               # MapData.list_maps: {"path", "name", "built_in", ...}
var boats: Array = []              # the ones of them that lie in the harbor
var here := ""                     # the path of the map in use
var land := ""                     # "": the full map
var lit := ""                      # the map whose place is shown
var names := true                  # the names lie on it, and it can be clicked
var dark := 0.0                    # how dark it goes, behind the pictures of a land's maps
var by_key := false                # the last thing touched was a key: names get the focus as they come up
var shelf := Art.Shelf.new()

var _view := Vector3(1, 0, 0)      # scale, x, y
var _goal := Vector3(1, 0, 0)
var _hot := ""                     # what the mouse is over: a land, "harbor", "hall", a map's path
var _mix := {"angel": 0.0, "amp": 0.0, "demon": 0.0, "harbor": 0.0}    # how much of a land's own pictures one sees
var _fog := {"angel": FOG, "amp": FOG, "demon": FOG}
var _harbor_there := 1.0           # (and the hall)
var _since := 0.0                  # since the last time it set off
var _risen := 0.0                  # the pictures come up when they are there
var _set_off := false              # it has been anywhere yet
var _flying: Tween
var _tris := {}
var _dashes := {}
var _doc := {}
var _of := {}                      # path -> RealmData.place

var _stage: Control
var _cam: Node2D
var _world: Node2D
var _pics := {}
var _fogs := {}
var _harbor: Node2D
var _boats: Node2D
var _hall: Node2D
var _ink: Node2D
var _sea: TextureRect
var _motes: Art.Motes
var _shade: Control
var _dark: ColorRect
var _plates: Control


static func make(all: Array, room_is_on := "") -> Control:
	var s := new()
	s._doc = Data.doc()
	s.maps = all
	s.here = room_is_on
	for m in all:
		s._of[m["path"]] = Data.place(m["path"]) if m["built_in"] else {}
		if s._of[m["path"]].is_empty():
			s.boats.append(m)
	return s


func _ready() -> void:
	name = "RealmMap"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	resized.connect(_fit)
	_fit()


# ---------------------------------------------------------------- what it is made of

# A part of the drawing itself. (Not a Control: Godot leaves those out when the box they stand in is off the screen, and
# these draw far outside of theirs.)
func _part(on: Node, draw := Callable()) -> Node2D:
	var c := Node2D.new()
	if draw.is_valid():
		c.draw.connect(draw.bind(c))
	on.add_child(c)
	return c


func _node(on: Node, draw := Callable()) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if draw.is_valid():
		c.draw.connect(draw.bind(c))
	on.add_child(c)
	return c


func _build() -> void:
	_stage = _node(self)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.clip_contents = true
	_stage.gui_input.connect(_on_stage)
	_stage.mouse_exited.connect(func(): _point(""))
	_cam = _part(_stage)
	_cam.modulate.a = 0.0
	_world = _part(_cam, func(c): _draw_parts(c, "world"))
	for k in Art.LANDS:
		var at: Array = _doc["lands"][k]["place"]
		var g := _part(_cam)
		g.position = Vector2(at[1], at[2])
		g.scale = Vector2(at[0], at[0])
		_pics[k] = _part(g, func(c): _draw_parts(c, k))
		_pics[k].modulate.a = 0.0
		_fogs[k] = _part(g, func(c):
			for f in ["_fog_open", "_fog_idea"]:
				if shelf.of(k + f) != null:
					c.draw_texture_rect(shelf.of(k + f), DRAWING, false))
	_harbor = _island("harbor", "harbor_island")
	_hall = _island("hall", "hall")
	var light := Art.Light.new()
	light.position = Vector2(_doc["harbor"]["lamp"][0], _doc["harbor"]["lamp"][1])
	_harbor.add_child(light)
	_boats = _part(_harbor, func(c):
		for i in mini(boats.size(), BERTHS.size()):
			var t := _now() + i * 1.3
			Art.boat(c, BERTHS[i] + Vector2(0, sin(t * 1.4) * 4.0), 2.9, SAILS[i], sin(t * 1.4 + 0.6) * 0.09))
	_ink = _part(_cam, _draw_ink)
	_sea = TextureRect.new()
	_sea.name = "Sea"
	_sea.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sea.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sea.modulate.a = 0.0
	_sea.visible = false
	add_child(_sea)
	_motes = Art.Motes.new()
	add_child(_motes)
	_shade = _node(self, _draw_shade)
	_dark = ColorRect.new()
	_dark.color = Color(0.055, 0.035, 0.09, 0.0)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	for c: Control in [_sea, _motes, _shade, _dark]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_plates = _node(self)


# What lies between the lands: its own small drawing, on the full map only.
func _island(k: String, picture: String) -> Node2D:
	var its: Dictionary = _doc[k]
	var g := _part(_cam, func(c):
		var r: Array = its["crop"]
		if shelf.of(picture) != null:
			c.draw_texture_rect(shelf.of(picture), Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), false))
	g.position = Vector2(its["place"][1], its["place"][2])
	g.scale = Vector2(its["place"][0], its["place"][0])
	return g


# How far the player is with Box 27: the step it was left at, and whether it ever got its stamp.
static func how_far() -> String:
	var step := int(Box27.load_place().get("step", 0))
	if step > 0 and step < 6:
		return "half done"
	return "stamped" if Progress.data()["choices"].has("box27") else "half done" if step > 0 else "unopened"


func entry(path: String) -> Dictionary:
	for m in maps:
		if m["path"] == path:
			return m
	return {}


# The maps of a land, or of the harbor.
func maps_of(k: String) -> Array:
	return boats if k == "harbor" else maps.filter(func(m): return _of[m["path"]].get("land", "") == k)


# The land a map lies in, or "harbor".
func land_of(path: String) -> String:
	return _of.get(path, {}).get("land", "harbor")


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# ---------------------------------------------------------------- getting about

# (Where it is already: only what lies on it changes. The very first time it doesn't fly.)
func go(to: String, with_names := true, how_dark := 0.0) -> void:
	names = with_names
	dark = how_dark
	_point("")
	if to == land and _set_off:
		if not flying():
			_put_plates()
		_ink.queue_redraw()
		_ask_pictures()
		return
	land = to
	lit = ""
	_since = 0.0
	_motes.scatter(land if land != "harbor" else "amp")
	_ask_pictures()
	_move(not _set_off)
	_set_off = true
	_shade.queue_redraw()


func show_place(path: String) -> void:
	if path == lit:
		return
	lit = path
	_ink.queue_redraw()
	if not flying():
		_put_plates()


# ---------------------------------------------------------------- pictures

func _land_pictures(k: String) -> Array:
	return ["harbor"] if k == "harbor" else PARTS.keys().map(func(p): return k + p)


# The screen's own pixels for one of ours.
func _fine() -> float:
	return get_viewport().get_final_transform().x.x


# Everything this moment needs, and nothing else.
func _ask_pictures() -> void:
	if not is_inside_tree():
		return
	var want := {}
	var px := _frame("").x * DRAWING.size.x * _fine()
	for p in PARTS:
		want["world" + p] = px * PARTS[p].size.x / DRAWING.size.x * (0.5 if p == "_far" else 1.0)
	want["harbor_island"] = px * 0.4 * 0.588
	want["hall"] = px * (_doc["hall"]["crop"][2] - _doc["hall"]["crop"][0]) * _doc["hall"]["place"][0] / DRAWING.size.x
	if land == "harbor" or land == "" and _hot == "harbor" or _mix["harbor"] > 0.0:
		want["harbor"] = size.x * _fine()
	for k in Art.LANDS:
		var own: float = px * _doc["lands"][k]["place"][0]
		want[k + "_fog_open"] = own
		want[k + "_fog_idea"] = own
		if k == land or land == "" and k == _hot or _mix[k] > 0.0:
			var big: float = _frame(k).x * DRAWING.size.x * _fine() * _doc["lands"][k]["place"][0]
			for p in PARTS:
				want[k + p] = big * PARTS[p].size.x / DRAWING.size.x * (0.5 if p == "_far" else 1.0)
	shelf.let_go(shelf.names().filter(func(n): return not want.has(n)))
	for n in want:
		shelf.want([n], int(want[n]))


func _draw_parts(on: CanvasItem, k: String) -> void:
	for p in PARTS:
		var t := shelf.of(k + p)
		if t != null:
			on.draw_texture_rect(t, PARTS[p], false)


func _process(delta: float) -> void:
	_since += delta
	if shelf.tick():
		for c: CanvasItem in [_world, _harbor, _hall] + _pics.values() + _fogs.values():
			c.queue_redraw()
		_sea.texture = shelf.of("harbor")
	if _risen < 1.0 and shelf.has_all(_land_pictures("world")):
		_risen = minf(_risen + delta / 0.35, 1.0)
		_cam.modulate.a = _risen
	_dark.color.a = move_toward(_dark.color.a, dark, delta / 0.6)
	var busy := false
	for k in _mix:
		var to := 1.0 if k == land else 0.0
		if to == 1.0 and _mix[k] < 1.0 and _since > 0.38 and shelf.has_all(_land_pictures(k)):
			_mix[k] = minf(_mix[k] + delta / 0.6, 1.0)
		elif to == 0.0 and _mix[k] > 0.0 and _since > 0.1:
			_mix[k] = maxf(_mix[k] - delta / 0.55, 0.0)
			if _mix[k] == 0.0:
				_ask_pictures()   # (its pictures may go)
		var its: CanvasItem = _pics[k] if k != "harbor" else _sea
		its.modulate.a = smoothstep(0.0, 1.0, _mix[k])
		its.visible = _mix[k] > 0.0
		busy = busy or _mix[k] > 0.0 and _mix[k] < 1.0
	for k in _fog:
		_fog[k] = move_toward(_fog[k], 1.0 if k == land else FOG if land == "" else 0.0, delta / 0.6)
		_fogs[k].modulate.a = _fog[k]
		_fogs[k].visible = _fog[k] > 0.0
	_world.visible = not _mix.values().has(1.0)
	_harbor_there = move_toward(_harbor_there, 1.0 if land in ["", "harbor"] else 0.0, delta / 0.4)
	for c: Node2D in [_harbor, _hall]:
		c.modulate.a = _harbor_there
		c.visible = _harbor_there > 0.0 and _mix["harbor"] < 1.0
	if _harbor.visible:
		_boats.queue_redraw()
	if busy:
		_ink.queue_redraw()


# ---------------------------------------------------------------- the view

# Where the drawing lies so that a land (or all three) fits between the page's title and its foot.
func _frame(k: String) -> Vector3:
	var w := size.x
	var h := size.y
	var side := Kit.r(24.0)
	var t := Kit.r(120.0 if k == "" else 226.0)
	var b := Kit.r(72.0 if k == "" else 84.0)
	var box := Rect2(6, 60, 1584, 852)
	if k != "":
		var q: Array = _doc["lands"][k]["box"] if k != "harbor" else _doc["harbor"]["crop"]
		var p: Array = _doc["lands"][k]["place"] if k != "harbor" else _doc["harbor"]["place"]
		box = Rect2(q[0] * p[0] + p[1], q[1] * p[0] + p[2], (q[2] - q[0]) * p[0], (q[3] - q[1]) * p[0])
	var room := Vector2(maxf(w - side * 2.0, 120.0), maxf(h - t - b, 120.0))
	var s := minf(room.x / box.size.x, room.y / box.size.y)
	if k == "":
		s = maxf(s, minf(w / DRAWING.size.x, h / DRAWING.size.y) * 0.86)
	var at := Vector2(side + room.x * 0.5, t + room.y * 0.5) - box.get_center() * s
	if k == "":
		if w / s <= DRAWING.size.x:
			at.x = clampf(at.x, w - DRAWING.size.x * s, 0.0)
		if h / s <= DRAWING.size.y:
			at.y = clampf(at.y, h - DRAWING.size.y * s, 0.0)
	return Vector3(s, at.x, at.y)


func _move(at_once := false) -> void:
	_goal = _frame(land)
	if _flying != null:
		_flying.kill()
	_clear(_plates)
	if at_once:
		_look(_goal)
		_put_plates()
		return
	var from := _view
	_flying = create_tween()
	_flying.tween_method(func(t: float): _look(from.lerp(_goal, _glide(t))), 0.0, 1.0, FLY)
	_flying.tween_callback(_put_plates)


func flying() -> bool:
	return _flying != null and _flying.is_running()


# Slow off, fast across, and a long soft landing: the curve through (.62, .02) and (.18, 1).
static func _glide(t: float) -> float:
	var a := 0.0
	var b := 1.0
	for i in 18:
		var u := (a + b) * 0.5
		if 3.0 * (1.0 - u) * (1.0 - u) * u * 0.62 + 3.0 * (1.0 - u) * u * u * 0.18 + u * u * u < t:
			a = u
		else:
			b = u
	return 3.0 * (1.0 - a) * (1.0 - a) * a * 0.02 + 3.0 * (1.0 - a) * a * a + a * a * a


func _look(v: Vector3) -> void:
	_view = v
	_cam.position = Vector2(v.y, v.z)
	_cam.scale = Vector2(v.x, v.x)
	_ink.queue_redraw()


# What realms.json says of a land, "harbor" or "hall".
func _its(k: String) -> Dictionary:
	return _doc["lands"][k] if k in Art.LANDS else _doc[k]


# A point of a land's drawing (or of the full map's) on the screen, and back.
func _on_screen(k: String, x: float, y: float) -> Vector2:
	var p := Vector2(x, y)
	if k != "":
		var at: Array = _its(k)["place"]
		p = p * at[0] + Vector2(at[1], at[2])
	return p * _view.x + Vector2(_view.y, _view.z)


func _in_drawing(k: String, on_screen: Vector2) -> Vector2:
	var at: Array = _its(k)["place"]
	return ((on_screen - Vector2(_view.y, _view.z)) / _view.x - Vector2(at[1], at[2])) / at[0]


# ---------------------------------------------------------------- the mouse on the map

static func inside(p: Vector2, outlines: Array) -> bool:
	var n := 0
	for o in outlines:
		if Geometry2D.is_point_in_polygon(p, o):
			n += 1
	return n % 2 == 1


# What lies there: a land, "harbor" or "hall" on the full map, a map's path in a land, or "".
func at_point(p: Vector2) -> String:
	if land == "":
		for k in ["hall", "harbor"] + Art.LANDS:
			if inside(_in_drawing(k, p), _its(k)["outline"]):
				return k
		return ""
	if land == "harbor":
		return ""
	var q := _in_drawing(land, p)
	for m in maps_of(land):
		if Geometry2D.is_point_in_polygon(q, _of[m["path"]]["shape"]):
			return m["path"]
	return ""


func _on_stage(event: InputEvent) -> void:
	if not names or flying():
		return
	if event is InputEventMouseMotion:
		_point(at_point(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		show_place("")
		var what := at_point(event.position)
		if what != "":
			chosen.emit(what)


func _point(what: String) -> void:
	if what == _hot:
		return
	_hot = what
	# (a moment later: a new shape makes Godot send a mouse move of its own, and a click that just got here would be lost in it)
	_stage.set_deferred("mouse_default_cursor_shape", Control.CURSOR_POINTING_HAND if what != "" else Control.CURSOR_ARROW)
	for p in _plates.get_children():
		p.light(p.what == what)
	_ink.queue_redraw()
	if land == "" and what != "":
		_ask_pictures()   # (one is about to fly there)


# ---------------------------------------------------------------- outlines

# The surface between outlines (an island in a hole is surface again), as triangles.
func _surface(key: String, outlines: Array) -> Array:
	if not _tris.has(key):
		var pts := PackedVector2Array()
		for o: PackedVector2Array in outlines:
			for i in o.size():
				var a := o[i]
				var b := o[(i + 1) % o.size()]
				var many := maxi(1, ceili(a.distance_to(b) / 14.0)) if key != "" else 1
				for j in many:
					pts.append(a.lerp(b, float(j) / many))
		var all := Geometry2D.triangulate_delaunay(pts)
		var keep := PackedInt32Array()
		for i in range(0, all.size(), 3):
			if inside((pts[all[i]] + pts[all[i + 1]] + pts[all[i + 2]]) / 3.0, outlines):
				keep.append_array([all[i], all[i + 1], all[i + 2]])
		_tris[key] = [pts, keep]
	return _tris[key]


func _fill(on: CanvasItem, key: String, outlines: Array, color: Color) -> void:
	var s := _surface(key, outlines)
	if s[1].size() >= 3:
		var colors := PackedColorArray()
		colors.resize(s[0].size())
		colors.fill(color)
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), s[1], s[0], colors)


func _round(on: CanvasItem, o: PackedVector2Array, color: Color, width: float) -> void:
	var pts := o.duplicate()
	pts.append(o[0])
	pts.append(o[1])
	on.draw_polyline(pts, color, width, true)


# An outline as dashes, all of them one piece of surface: [points, triangles, how solid each point is] (soft at the edges).
func _dashed(path: String) -> Array:
	if not _dashes.has(path):
		var o: PackedVector2Array = _of[path]["shape"]
		var pts := PackedVector2Array()
		var ids := PackedInt32Array()
		var solid := PackedFloat32Array()
		var left := 5.0
		var on := true
		for i in o.size():
			var a := o[i]
			var b := o[(i + 1) % o.size()]
			var long := a.distance_to(b)
			var side := (b - a).normalized().orthogonal()
			var done := 0.0
			while long - done > 0.01:
				var step := minf(left, long - done)
				if on:
					var n := pts.size()
					for at: Vector2 in [a.lerp(b, done / long), a.lerp(b, (done + step) / long)]:
						for e in [[-1.5, 0.0], [-0.6, 1.0], [0.6, 1.0], [1.5, 0.0]]:
							pts.append(at + side * e[0])
							solid.append(e[1])
					for q in 3:
						ids.append_array([n + q, n + q + 1, n + q + 4, n + q + 1, n + q + 5, n + q + 4])
				done += step
				left -= step
				if left <= 0.01:
					on = not on
					left = 5.0 if on else 6.0
		_dashes[path] = [pts, ids, solid]
	return _dashes[path]


func _place_of(k: String) -> Transform2D:
	var at: Array = _its(k)["place"]
	return Transform2D(0.0, Vector2(at[0], at[0]), 0.0, Vector2(at[1], at[2]))


func _draw_ink(on: CanvasItem) -> void:
	if land == "":
		if not (_hot in Art.LANDS or _hot in ["harbor", "hall"]):
			return
		on.draw_set_transform_matrix(_place_of(_hot))
		_fill(on, _hot, _its(_hot)["outline"], Color8(255, 240, 205, 33))
		for o in _its(_hot)["outline"]:
			_round(on, o, Color8(255, 232, 176, 242), {"harbor": 9.5, "hall": 11.0}.get(_hot, 7.0))
		return
	var a: float = smoothstep(0.0, 1.0, _mix[land])
	if a <= 0.0 or land == "harbor" or not names:
		return
	on.draw_set_transform_matrix(_place_of(land))
	if lit != "" and _of.get(lit, {}).get("land", "") == land:
		var wide := PackedVector2Array([Vector2(-1200, -700), Vector2(2800, -700), Vector2(2800, 1600), Vector2(-1200, 1600)])
		_fill(on, "dim " + lit, [wide, _of[lit]["shape"]], Color(0.04, 0.024, 0.047, 0.44 * a))
	for m in maps_of(land):
		var path: String = m["path"]
		if path == lit or path == _hot:
			continue
		var d := _dashed(path)
		var colors := PackedColorArray()
		for solid in d[2]:
			colors.append(Color(1.0, 0.98, 0.92, 0.85 * a * solid))
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), d[1], d[0], colors)
	if _hot != "" and _hot != lit and _of.has(_hot):
		_fill(on, _hot, [_of[_hot]["shape"]], Color(1.0, 0.957, 0.83, 0.2 * a))
		_round(on, _of[_hot]["shape"], Color(Color("ffe6a8"), a), 3.0)
	if lit != "" and _of.get(lit, {}).get("land", "") == land:
		_fill(on, lit, [_of[lit]["shape"]], Color(1.0, 0.957, 0.83, 0.05 * a))
		_round(on, _of[lit]["shape"], Color(Color("ffd98a"), a), 3.4)


# Darker at the edges, so the words there can be read.
func _draw_shade(on: Control) -> void:
	var s := size
	var clear := Color(0.04, 0.024, 0.05, 0.0)
	var top := Kit.r(250.0)
	var foot := Kit.r(150.0)
	for e in [[Rect2(0, 0, s.x, top), 0.62, 0.0], [Rect2(0, s.y - foot, s.x, foot), 0.0, 0.5 if land == "" else 0.6]]:
		var r: Rect2 = e[0]
		on.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
				PackedColorArray([Color(clear, e[1]), Color(clear, e[1]), Color(clear, e[2]), Color(clear, e[2])]))
	# the corners: a ring of strips from clear to dark
	var mid := s * 0.5
	var pts := PackedVector2Array()
	var colors := PackedColorArray()
	var ids := PackedInt32Array()
	const ROUND := 48
	for i in ROUND + 1:
		var d := Vector2.from_angle(TAU * i / ROUND)
		for q in [[0.62, 0.0], [1.0, 0.36], [1.6, 0.42]]:
			pts.append(mid + d * s * 0.5 * q[0] * Vector2(1.16, 1.16))
			colors.append(Color(clear, q[1]))
		if i > 0:
			var n := i * 3
			for j in 2:
				ids.append_array([n - 3 + j, n + j, n - 2 + j, n + j, n + 1 + j, n - 2 + j])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), ids, pts, colors)


# ---------------------------------------------------------------- names on the map

# How big the letters of a map's name on the land are, and of what stands under a land's. (They grow with the text size, but six of them
# have to lie side by side.)
static func letters(most := 32.0) -> int:
	return mini(Kit.f(25.0), roundi(Kit.r(most)))


# A name on the map: a map's, on its dark pill, or a land's in big letters with how many maps it has.
class Plate extends Button:
	var what := ""
	var _move: Tween

	static func small(m: Dictionary, sign: String, shown: bool, px: int) -> Plate:
		var b := Plate.new()
		b.what = m["path"]
		b.text = m["name"]
		b.icon = Art.mark(sign, roundi(px * 2.4))
		Art.dress(b, false, px, Vector2(px * 0.55, px * 0.32), roundi(px * 1.1))
		b.add_theme_constant_override("icon_max_width", roundi(px * 1.35))
		b.add_theme_constant_override("h_separation", roundi(px * 0.45))
		for s in ["normal", "hover", "pressed"]:
			var box: StyleBoxFlat = b.get_theme_stylebox(s).duplicate()
			box.content_margin_right = px * 0.85
			if s == "normal":
				box.bg_color = Color(0.063, 0.039, 0.063, 0.8) if not shown else Color8(107, 33, 18)
				box.border_color = Art.THIN if not shown else Color("ffd98a")
			b.add_theme_stylebox_override(s, box)
		return b

	static func big(k: String, words: String, px: int, below: String, small_px: int) -> Plate:
		var b := Plate.new()
		b.what = k
		b.flat = true
		for s in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		b.add_theme_stylebox_override("focus", Art.focus(14))
		var w := Art.Words.make(words, px, k)
		var n := Art.pill(below, small_px)
		b.add_child(w)
		b.add_child(n)
		var ns := n.get_combined_minimum_size()
		var wide := maxf(w.size.x, ns.x)
		w.position = Vector2(roundf((wide - w.size.x) * 0.5), 0)
		n.size = ns
		n.position = Vector2(roundf((wide - ns.x) * 0.5), w.size.y - 2.0)
		b.custom_minimum_size = Vector2(wide, w.size.y - 2.0 + ns.y)
		b.set_meta("words", n)
		return b

	func light(on: bool) -> void:
		if _move != null:
			_move.kill()
		_move = create_tween().set_parallel()
		_move.tween_property(self, "scale", Vector2(1.06, 1.06) if on else Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE)
		_move.tween_property(self, "modulate", Color(1.12, 1.12, 1.12) if on else Color.WHITE, 0.16)
		z_index = 1 if on else 0


func _clear(c: Node) -> void:
	for n in c.get_children():
		c.remove_child(n)
		n.queue_free()


func _add_plate(p: Plate, at: Vector2, side: String) -> void:
	_plates.add_child(p)
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.pressed.connect(func(): chosen.emit(p.what))
	p.mouse_entered.connect(_point.bind(p.what))
	p.mouse_exited.connect(_point.bind(""))
	p.focus_entered.connect(func():
		if by_key:
			_point(p.what))
	p.size = p.get_combined_minimum_size()
	p.pivot_offset = p.size * 0.5
	var half := p.size * 0.5 + Vector2(6, 4)
	match side:
		"u": at.y += half.y
		"a": at.y -= half.y
		"l": at.x -= half.x
		"r": at.x += half.x
		"top": at.y += p.size.y * 0.5
	p.position = _inside(p, (at - p.size * 0.5).round())


# Where a name may lie: on the screen, below the page's title and above its foot.
func _inside(p: Control, at: Vector2) -> Vector2:
	var most := size - p.size - Vector2(6, Kit.r(64.0 if land == "" else 100.0))
	return Vector2(clampf(at.x, 6.0, maxf(most.x, 6.0)), clampf(at.y, minf(Kit.r(196.0), most.y), maxf(most.y, 0.0)))


# Names that lie over each other move apart, up and down (big writing on a small land).
func _apart() -> void:
	var all := _plates.get_children()
	for again in 40:
		var still := true
		for i in all.size():
			for j in range(i + 1, all.size()):
				var a := Rect2(all[i].position, all[i].size).grow(2.0)
				var both := a.intersection(Rect2(all[j].position, all[j].size).grow(2.0))
				if both.size.x <= 0.0 or both.size.y <= 0.0:
					continue
				still = false
				var up := 1.0 if all[i].position.y + all[i].size.y * 0.5 <= all[j].position.y + all[j].size.y * 0.5 else -1.0
				var by := both.size.y * 0.5 + 1.0
				all[i].position = _inside(all[i], all[i].position - Vector2(0, up * by))
				all[j].position = _inside(all[j], all[j].position + Vector2(0, up * by))
		if still:
			return


static func many(n: int, word := "map") -> String:
	return "%d %s%s" % [n, word, "" if n == 1 else "s"]


func _put_plates() -> void:
	_clear(_plates)
	if not names:
		return
	var px := letters()
	if land == "":
		var big := roundi(Kit.r(70.0))
		for k in Art.LANDS:
			var tag: Array = _doc["lands"][k]["tag"]
			_add_plate(Plate.big(k, Art.NAMES[k].replace(" ", "\n") if k == "amp" else Art.NAMES[k], big, many(maps_of(k).size()), px), _on_screen("", tag[0], tag[1]), "top")
		var at: Array = _doc["hall"]["tag"]
		_add_plate(Plate.big("hall", "Truce Hall", roundi(Kit.r(50.0)), "Box 27, " + how_far(), px), _on_screen("", at[0], at[1]), "top")
		at = _doc["harbor"]["tag"]
		_add_plate(Plate.big("harbor", "Community\nHarbor", roundi(Kit.r(50.0)), many(boats.size(), "community map") if not boats.is_empty() else "No boats yet", px), _on_screen("", at[0], at[1]), "top")
	elif land != "harbor":
		for m in maps_of(land):
			var l: Array = _of[m["path"]]["label"]
			_add_plate(Plate.small(m, "here" if m["path"] == here else "check", m["path"] == lit, px), _on_screen(land, l[0], l[1]), l[2])
	_apart()
	for p in _plates.get_children():
		p.light(p.what == _hot)
	if by_key and _plates.get_child_count() > 0:
		_plates.get_child(0).grab_focus()


func _fit() -> void:
	_motes.scatter(land if land != "harbor" else "amp")
	_shade.queue_redraw()
	if _set_off:
		_ask_pictures()
		_move(true)
