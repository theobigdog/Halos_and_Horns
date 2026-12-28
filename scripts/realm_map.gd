# The realm map (Dec 25): where one picks a map. Three lands on one painting: a click on one flies there, a click on a
# map opens its card; the Community Harbor has everybody's own maps. From the main menu and the lobby (main.open_maps).
#   var s := RealmMap.open(hud_layer, {"can_pick": the host or the main menu, "room": in a lobby, "here": the map in use (its
#           path), "here_name": its name (a guest has no path), "home": the home map, "pot": the host's list (map_vote.gd pot),
#           "votes": everybody votes after a round, "box": Box 27 may be opened (the main menu)})
#   s.closed    s.picked(path)    s.home_picked(path)    s.pot_changed(pot)    s.box_opened      it is gone by itself
# Escape, Back and the mouse's back button go one step back, and from the full map out. Tab, the arrow keys and Enter do all of it.
# Places, outlines and names: assets/realms/realms.json (RealmData.doc). Unfinished places lie under fog and have no names.
# Between heaven and hell stands the Truce Hall, and in it Box 27 (box27_screen.gd): it has a card too, on the full map.
# The list, the harbor, Surprise me: realm_pages.gd. How it is all drawn: realm_art.gd. Nothing of this is loaded before it is
# opened for the first time, only one land's pictures are there at a time, and all of them go when it closes.
extends Control

const Art = preload("res://scripts/realm_art.gd")
const Data = preload("res://scripts/realm_data.gd")
const Pages = preload("res://scripts/realm_pages.gd")
const MapData = preload("res://scripts/map_data.gd")
const MapVote = preload("res://scripts/map_vote.gd")
const Box27 = preload("res://scripts/box27_screen.gd")
const Progress = preload("res://scripts/progress.gd")

signal closed
signal picked(path: String)
signal home_picked(path: String)
signal pot_changed(pot: Dictionary)
signal box_opened

const LEAST := Vector2(980, 620)               # laid out for at least this much room; a smaller screen gets it all smaller
const DRAWING := Rect2(0, 0, 1600, 900)        # what every place in realms.json is measured on
const PARTS := {"_far": Rect2(-1000, -450, 3600, 1800), "": DRAWING, "_t": Rect2(0, -369, 1600, 571.4), "_b": Rect2(0, 697.6, 1600, 571.4),
		"_l": Rect2(-733.3, 0, 935.7, 900), "_r": Rect2(1397.6, 0, 935.7, 900)}
const LOW := 800.0                             # a window this low gets everything a size smaller
const FLY := 1.15                              # seconds from the full map to a land, or back
const FOG := 0.72                              # how thick the fog looks on the full map (1 once one is there)
const BERTHS := [Vector2(852, 624), Vector2(640, 612), Vector2(1092, 600)]   # up to three boats lie before the harbor
const HALL_PICTURE := "cards/truce_hall_1"
const SAILS := [Color("fff7e6"), Color("f3c08a"), Color("f08d7a"), Color("bfe3ff"), Color("ffe27a"), Color("c8f0b8"), Color("e3c8ff")]

var ask := {}
var maps: Array = []               # MapData.list_maps: {"path", "name", "built_in", ...}
var boats: Array = []              # the ones of them that lie in the harbor
var land := ""                     # "": the full map
var sel := ""                      # the map whose card is open
var hall := false                  # ...or, on the full map, the Truce Hall's
var over := ""                     # "", "list", "harbor", "surprise", "pot": a page over the map
var shelf := Art.Shelf.new()
var pages: Pages

var _k := 1.0
var _view := Vector3(1, 0, 0)      # scale, x, y
var _goal := Vector3(1, 0, 0)
var _hot := ""                     # what the mouse is over: a land, "harbor", "hall", a map's path
var _mix := {"angel": 0.0, "amp": 0.0, "demon": 0.0}    # how much of a land's own pictures one sees
var _fog := {"angel": FOG, "amp": FOG, "demon": FOG}
var _harbor_there := 1.0           # (and the hall)
var _since := 0.0                  # since the last time it set off
var _lit := 0.0                    # the pictures come up when they are there
var _flying: Tween
var _tris := {}
var _dashes := {}
var _pic := 0                      # which of the map's two pictures
var _doc := {}
var _of := {}                      # path -> RealmData.place
var _by_name := false              # the last thing touched was a key

var _all: Control
var _stage: Control
var _cam: Node2D
var _world: Node2D
var _pics := {}
var _fogs := {}
var _harbor: Node2D
var _boats: Node2D
var _hall: Node2D
var _ink: Node2D
var _motes: Art.Motes
var _shade: Control
var _plates: Control
var _logo: TextureRect
var _title: Art.Words
var _line: Label
var _back: Button
var _bar: HBoxContainer
var _surprise: Button
var _card: Control
var _over: Control


static func open(on: Node, opts: Dictionary) -> Control:
	var s := new()
	s.ask = opts
	on.add_child(s)
	return s


func _ready() -> void:
	name = "RealmMap"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_viewport().gui_release_focus()   # (Enter must not press the menu's button underneath)
	_doc = Data.doc()
	maps = ask["maps"] if ask.has("maps") else MapData.list_maps()   # (given ones: tests, tools)
	for m in maps:
		_of[m["path"]] = Data.place(m["path"]) if m["built_in"] else {}
		if _of[m["path"]].is_empty():
			boats.append(m)
		if str(ask.get("here", "")) == "" and m["built_in"] and m["name"] == str(ask.get("here_name", "")):
			ask["here"] = m["path"]
	pages = Pages.new(self)
	_build()
	resized.connect(_fit)
	_fit()


func close() -> void:
	closed.emit()
	queue_free()


func _exit_tree() -> void:
	pages.stop()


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
	_all = _node(self)
	_stage = _node(_all)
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
	_motes = Art.Motes.new()
	_all.add_child(_motes)
	_shade = _node(_all, _draw_shade)
	_plates = _node(_all)
	_logo = TextureRect.new()
	_logo.texture = load(Art.TitleArt.WORDMARK_PATH)
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_all.add_child(_logo)
	_title = Art.Words.make("Pick a land", 54)
	_all.add_child(_title)
	_line = Art.pill("", 15)
	_all.add_child(_line)
	_back = Art.button("", back)
	_back.icon = Art.mark("back", 36)
	_back.add_theme_constant_override("icon_max_width", 18)
	_all.add_child(_back)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 8)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_all.add_child(_bar)
	_bar.add_child(Art.button("Community maps", show_page.bind("harbor")))
	_bar.add_child(Art.button("List", show_page.bind("list")))
	_surprise = Art.button("Surprise me", show_page.bind("surprise"), true)
	_surprise.visible = can_pick()
	_bar.add_child(_surprise)
	add_child(Art.Keeper.make(func(): return _over if _over != null else _all))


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


func can_pick() -> bool:
	return bool(ask.get("can_pick", false))


func entry(path: String) -> Dictionary:
	for m in maps:
		if m["path"] == path:
			return m
	return {}


# The maps of a land, or of the harbor.
func maps_of(k: String) -> Array:
	return boats if k == "harbor" else maps.filter(func(m): return _of[m["path"]].get("land", "") == k)


func card_of(m: Dictionary) -> Dictionary:
	return Data.card(m["path"] if m["built_in"] else "", m["name"], "" if m["built_in"] else str(Data.head(m["path"]).get("by", "")) if Data.known(m["path"]) else "")


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# ---------------------------------------------------------------- getting about

# To a land, or ("") back to the full map; and there to a map.
func go(to: String, path := "") -> void:
	_point("")
	var from := land
	land = to
	sel = ""
	hall = false
	_since = 0.0
	_drop_card()
	_motes.scatter(land)
	if path != "":
		pick(path, false)
	_words()
	_ask_pictures()
	_move(from == to and path == "")


func pick(path: String, fly := true) -> void:
	var was := sel
	sel = path
	if path == was:
		return
	_pic = 0
	_drop_card()
	_make_card()
	if fly:
		_words()
		_ask_pictures()
		if was == "":
			_move()
		else:
			_put_plates()
	_ink.queue_redraw()


func unpick() -> void:
	if hall:
		hall = false
		_drop_card()
		_ask_pictures()
		_put_plates()
		if _by_name:   # (the keys go back to where they came from)
			for p in _plates.get_children():
				if p.what == "hall":
					p.grab_focus()
		_ink.queue_redraw()
	if sel == "":
		return
	sel = ""
	_drop_card()
	_words()
	_ask_pictures()
	_move()


# One step back: the page over the map, the open card, the land, and out.
func back() -> void:
	if over != "":
		pages.back()
	elif sel != "" or hall:
		unpick()
	elif land != "":
		go("")
	else:
		close()


func show_page(which: String) -> void:
	over = which
	_point("")
	_rebuild_page()


# From a page to where a map lies: its land with its card open, or the harbor.
func show_map(path: String) -> void:
	var at: Dictionary = _of.get(path, {})
	if at.is_empty():
		pages.boat = path
		show_page("harbor")
		return
	show_page("")
	go(at["land"], path)


func play(path: String) -> void:
	if not can_pick():
		return
	close()
	picked.emit(path)


func open_box() -> void:
	if not can_open_box():
		return
	close()
	box_opened.emit()


func make_home(path: String) -> void:
	ask["home"] = path
	home_picked.emit(path)
	if _card != null:
		_drop_card()
		_make_card()


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		_by_name = true
	elif event is InputEventMouseButton:
		_by_name = false
	var out: bool = event.is_action_pressed("ui_cancel") or event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_XBUTTON1
	if out and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		back()


# ---------------------------------------------------------------- pictures

func _land_pictures(k: String) -> Array:
	return PARTS.keys().map(func(p): return k + p)


# The screen's own pixels for one of ours.
func _fine() -> float:
	return _k * get_viewport().get_final_transform().x.x


# Everything this moment needs, and nothing else.
func _ask_pictures() -> void:
	var want := {}
	var px := _frame("").x * DRAWING.size.x * _fine()
	for p in PARTS:
		want["world" + p] = px * PARTS[p].size.x / DRAWING.size.x * (0.5 if p == "_far" else 1.0)
	want["harbor_island"] = px * 0.4 * 0.588
	want["hall"] = px * (_doc["hall"]["crop"][2] - _doc["hall"]["crop"][0]) * _doc["hall"]["place"][0] / DRAWING.size.x
	if hall:
		want[HALL_PICTURE] = 178.0 * _fine()
	for k in Art.LANDS:
		var own: float = px * _doc["lands"][k]["place"][0]
		want[k + "_fog_open"] = own
		want[k + "_fog_idea"] = own
		if k == land or land == "" and k == _hot or _mix[k] > 0.0 or _fogs[k].get_meta("going", false):
			var big: float = _frame(k).x * DRAWING.size.x * _fine() * _doc["lands"][k]["place"][0]
			for p in PARTS:
				want[k + p] = big * PARTS[p].size.x / DRAWING.size.x * (0.5 if p == "_far" else 1.0)
	if sel != "":
		var at: String = _of[sel]["id"]
		want["cards/%s_1" % at] = 336.0 * _fine()
		want["cards/%s_2" % at] = 336.0 * _fine()
		want["frames/wide_" + _of[sel]["land"]] = 390.0 * _fine()
		want["frames/crest_" + _of[sel]["land"]] = 170.0 * _fine()
	if over != "":
		want.merge(pages.wants(_fine()))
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
		for page in [_card, _over]:
			if page != null:
				_redraw(page)
	if _lit < 1.0 and shelf.has_all(_land_pictures("world")):
		_lit = minf(_lit + delta / 0.35, 1.0)
		_cam.modulate.a = _lit
	var busy := false
	for k in Art.LANDS:
		var to := 1.0 if k == land else 0.0
		if to == 1.0 and _since > 0.38 and shelf.has_all(_land_pictures(k)):
			_mix[k] = minf(_mix[k] + delta / 0.6, 1.0)
		elif to == 0.0 and _mix[k] > 0.0 and _since > 0.1:
			_mix[k] = maxf(_mix[k] - delta / 0.55, 0.0)
			if _mix[k] == 0.0:
				_ask_pictures()   # (its pictures may go)
		_pics[k].modulate.a = smoothstep(0.0, 1.0, _mix[k])
		_pics[k].visible = _mix[k] > 0.0
		_fog[k] = move_toward(_fog[k], 1.0 if k == land else FOG if land == "" else 0.0, delta / 0.6)
		_fogs[k].modulate.a = _fog[k]
		_fogs[k].visible = _fog[k] > 0.0
		busy = busy or _mix[k] > 0.0 and _mix[k] < 1.0
	_world.visible = not _mix.values().has(1.0)
	_harbor_there = move_toward(_harbor_there, 1.0 if land == "" else 0.0, delta / 0.4)
	for c: Node2D in [_harbor, _hall]:
		c.modulate.a = _harbor_there
		c.visible = _harbor_there > 0.0
	if _harbor.visible:
		_boats.queue_redraw()
	if busy:
		_ink.queue_redraw()
	pages.tick()


func _redraw(c: Node) -> void:
	if c is CanvasItem:
		c.queue_redraw()
	for n in c.get_children():
		_redraw(n)


# ---------------------------------------------------------------- the view

func _room() -> Vector2:
	return size / _k


func _card_wide() -> float:
	var w := _room().x
	return 404.0 if w > 1240.0 else 356.0 if w > 1020.0 else 324.0


# Where the drawing lies so that a land (or all three) fits between the title and the buttons, beside an open card.
func _frame(k: String) -> Vector3:
	var w := _room().x
	var h := _room().y
	var l := 20.0
	var r := 20.0
	var t := 86.0
	var b := 78.0
	var box := Rect2(6, 60, 1584, 852)
	if k != "":
		var q: Array = _doc["lands"][k]["box"]
		var p: Array = _doc["lands"][k]["place"]
		box = Rect2(q[0] * p[0] + p[1], q[1] * p[0] + p[2], (q[2] - q[0]) * p[0], (q[3] - q[1]) * p[0])
		if sel != "":
			r += _card_wide() + 14.0
	else:
		t += 34.0
		b -= 6.0
	var room := Vector2(maxf(w - l - r, 120.0), maxf(h - t - b, 120.0))
	var s := minf(room.x / box.size.x, room.y / box.size.y)
	if k == "":
		s = maxf(s, minf(w / DRAWING.size.x, h / DRAWING.size.y) * 0.86)
	var at := Vector2(l + room.x * 0.5, t + room.y * 0.5) - box.get_center() * s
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
	var q := _in_drawing(land, p)
	for m in maps_of(land):
		if Geometry2D.is_point_in_polygon(q, _of[m["path"]]["shape"]):
			return m["path"]
	return ""


func _on_stage(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not flying():
		_point(at_point(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not flying():
		var what := at_point(event.position)
		if what == "":
			unpick()
		else:
			open_place(what)


func open_place(what: String) -> void:
	if what == "harbor":
		show_page("harbor")
	elif what == "hall":
		open_hall()
	elif what in Art.LANDS:
		go(what)
	else:
		pick(what)


func _point(what: String) -> void:
	if what == _hot:
		return
	_hot = what
	_stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if what != "" else Control.CURSOR_ARROW
	for p in _plates.get_children():
		p.light(p.what == what)
	_ink.queue_redraw()
	if land == "" and what in Art.LANDS:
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
		for k in Art.LANDS + ["harbor", "hall"]:
			if k != _hot and not (k == "hall" and hall):
				continue
			on.draw_set_transform_matrix(_place_of(k))
			_fill(on, k, _its(k)["outline"], Color8(255, 240, 205, 33))
			for o in _its(k)["outline"]:
				_round(on, o, Color8(255, 232, 176, 242), {"harbor": 9.5, "hall": 11.0}.get(k, 7.0))
		return
	var a: float = smoothstep(0.0, 1.0, _mix[land])
	if a <= 0.0:
		return
	on.draw_set_transform_matrix(_place_of(land))
	if sel != "":
		var wide := PackedVector2Array([Vector2(-1200, -700), Vector2(2800, -700), Vector2(2800, 1600), Vector2(-1200, 1600)])
		_fill(on, "dim " + sel, [wide, _of[sel]["shape"]], Color(0.04, 0.024, 0.047, 0.44 * a))
	for m in maps_of(land):
		var path: String = m["path"]
		if path == sel or path == _hot:
			continue
		var d := _dashed(path)
		var colors := PackedColorArray()
		for solid in d[2]:
			colors.append(Color(1.0, 0.98, 0.92, 0.85 * a * solid))
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), d[1], d[0], colors)
	if _hot != "" and _hot != sel and _of.has(_hot):
		_fill(on, _hot, [_of[_hot]["shape"]], Color(1.0, 0.957, 0.83, 0.2 * a))
		_round(on, _of[_hot]["shape"], Color(Color("ffe6a8"), a), 3.0)
	if sel != "":
		_fill(on, sel, [_of[sel]["shape"]], Color(1.0, 0.957, 0.83, 0.05 * a))
		_round(on, _of[sel]["shape"], Color(Color("ffd98a"), a), 3.4)


# Darker at the edges, so the words there can be read.
func _draw_shade(on: Control) -> void:
	var s := _room()
	var clear := Color(0.04, 0.024, 0.05, 0.0)
	for e in [[Rect2(0, 0, s.x, 130), 0.62, 0.0], [Rect2(0, s.y - 110, s.x, 110), 0.0, 0.34 if land == "" else 0.6]]:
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

# A name on the map: a map's, on its dark pill, or a land's in big letters with how many maps it has.
class Plate extends Button:
	var what := ""
	var _move: Tween

	static func small(m: Dictionary, sign: String, chosen: bool) -> Plate:
		var b := Plate.new()
		b.what = m["path"]
		b.text = m["name"]
		b.icon = Art.mark(sign, 42)
		Art.dress(b, false, 15, Vector2(8, 5), 17)
		b.add_theme_constant_override("icon_max_width", 21)
		b.add_theme_constant_override("h_separation", 7)
		for s in ["normal", "hover", "pressed"]:
			var box: StyleBoxFlat = b.get_theme_stylebox(s).duplicate()
			box.content_margin_right = 13
			if s == "normal":
				box.bg_color = Color(0.063, 0.039, 0.063, 0.8) if not chosen else Color8(107, 33, 18)
				box.border_color = Art.THIN if not chosen else Color("ffd98a")
			b.add_theme_stylebox_override(s, box)
		return b

	static func big(k: String, words: String, px: int, below: String) -> Plate:
		var b := Plate.new()
		b.what = k
		b.flat = true
		for s in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		b.add_theme_stylebox_override("focus", Art.focus(14))
		var w := Art.Words.make(words, px, k)
		var n := Art.pill(below, 14)
		b.add_child(w)
		b.add_child(n)
		var ns := n.get_combined_minimum_size()
		var wide := maxf(w.size.x, ns.x)
		w.position = Vector2(roundf((wide - w.size.x) * 0.5), 0)
		n.size = ns
		n.position = Vector2(roundf((wide - ns.x) * 0.5), w.size.y - 2.0)
		b.custom_minimum_size = Vector2(wide, w.size.y - 2.0 + ns.y)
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
	p.pressed.connect(open_place.bind(p.what))
	p.mouse_entered.connect(_point.bind(p.what))
	p.mouse_exited.connect(_point.bind(""))
	p.focus_entered.connect(func():
		if _by_name:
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
	var w := _room().x - (_card_wide() + 30.0 if sel != "" else 0.0)
	at.x = clampf(at.x, half.x, w - half.x)
	p.position = (at - p.size * 0.5).round()


func many(n: int, word := "map") -> String:
	return "%d %s%s" % [n, word, "" if n == 1 else "s"]


func _put_plates() -> void:
	_clear(_plates)
	if land == "":
		var w := _room().x
		var h := _room().y
		var px := roundi(clampf(minf(w * 0.039, h * 0.066), 30.0, 84.0))
		for k in Art.LANDS:
			var tag: Array = _doc["lands"][k]["tag"]
			_add_plate(Plate.big(k, Art.NAMES[k].replace(" ", "\n") if k == "amp" else Art.NAMES[k], px, many(maps_of(k).size())), _on_screen("", tag[0], tag[1]), "top")
		var small := roundi(clampf(minf(w * 0.027, h * 0.046), 22.0, 58.0))
		var at: Array = _doc["hall"]["tag"]
		_add_plate(Plate.big("hall", "Truce Hall", small, "Box 27, " + how_far()), _on_screen("", at[0], at[1]), "top")
		at = _doc["harbor"]["tag"]
		_add_plate(Plate.big("harbor", "Community\nHarbor", small,
				many(boats.size(), "community map") if not boats.is_empty() else "No boats yet"), _on_screen("", at[0], at[1]), "top")
		var last: Control = _plates.get_child(-1)
		if Rect2(_back.position, _back.size).grow(6).intersects(Rect2(last.position, last.size)):
			last.position.y = _back.position.y - 8.0 - last.size.y   # (a low window)
		if hall:   # (no name shows from under its card)
			for p: Control in _plates.get_children():
				p.visible = not Rect2(_card.position, _card.size).grow(4).intersects(Rect2(p.position, p.size))
	else:
		for m in maps_of(land):
			var l: Array = _of[m["path"]]["label"]
			_add_plate(Plate.small(m, "here" if m["path"] == str(ask.get("here", "")) else "check", m["path"] == sel), _on_screen(land, l[0], l[1]), l[2])
	for p in _plates.get_children():
		p.light(p.what == _hot)
	if _by_name and over == "":
		if _card != null:
			var play: Control = _card.find_child("Play", true, false)
			if play != null and not play.disabled:
				play.grab_focus()
			elif hall:
				_card.find_child("Shut", true, false).grab_focus()
		elif _plates.get_child_count() > 0:
			_plates.get_child(0).grab_focus()


func _words() -> void:
	var w := _room().x
	if land == "":
		_title.put("Pick a land", roundi(clampf(w * 0.033, 28.0, 54.0)))
		_line.text = "Or sail to the harbor for community maps." if can_pick() else "The host picks the map. You can look around, though."
		_title.position = Vector2(roundf((w - _title.size.x) * 0.5), 68.0 if _room().y <= LOW else 72.0)
	else:
		_title.put(Art.NAMES[land], roundi(clampf(w * 0.029, 28.0, 54.0)), land)
		_line.text = Art.LINES[land]
		_title.position = Vector2(20, _logo.position.y + _logo.size.y + 6.0)
	_line.visible = sel == ""
	_line.size = _line.get_combined_minimum_size()
	_line.position = Vector2(roundf((w - _line.size.x) * 0.5) if land == "" else 26.0, _title.position.y + _title.size.y + 2.0)
	_back.text = "All three lands" if land != "" else "Back to the lobby" if ask.get("room", false) else "Back to the menu"
	_back.size = _back.get_combined_minimum_size()
	_shade.queue_redraw()


# ---------------------------------------------------------------- a map's card

func _drop_card() -> void:
	if _card != null:
		_card.queue_free()
		_card.get_parent().remove_child(_card)
		_card = null


func _make_card() -> void:
	var m := entry(sel)
	var at: Dictionary = _of[sel]
	var words: Array = Data.CARDS.get(at["id"], [])
	var wide := _card_wide()
	var low := _room().y <= LOW
	var slim := wide < 400.0
	const EDGE := 20.0
	var pane := Art.Pane.new()
	_card = pane
	_all.add_child(pane)
	_all.move_child(pane, _plates.get_index() + 1)
	var pic := Art.Framed.new()
	pic.shelf = shelf
	pic.land = at["land"]
	pic.crest = true
	var pw := wide - 68.0
	if low:
		pw = minf(pw, 260.0 if _room().y > 720.0 else 222.0)
	pic.size = Vector2(pw, roundf(pw * Art.WIDE.y / Art.WIDE.x))
	pic.position = Vector2(roundf((wide - pw) * 0.5), 38.0)
	pane.add_child(pic)
	two_pictures(pic, at["id"], words, _pic, func(n): _pic = n)
	_add_shut(pane, wide)
	# the words, which scroll if there is no room for all of them
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 6 if low else 8)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.custom_minimum_size.x = wide - EDGE * 2.0
	var tags := HFlowContainer.new()
	tags.add_theme_constant_override("h_separation", 8)
	tags.add_theme_constant_override("v_separation", 6)
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if sel == str(ask.get("here", "")):
		tags.add_child(_tag("here", "You're here now"))
	if not words.is_empty():
		tags.add_child(_tag(words[Data.ERA], Art.ERAS[words[Data.ERA]]))
	text.add_child(tags)
	text.add_child(Art.heading(m["name"], 27 if slim or low else 33, Art.CARD_COLORS[at["land"]]))
	if not words.is_empty():
		for l in [[Art.NAMES[at["land"]] + ": " + words[Data.SPOT], 14, Art.SOFT], [words[Data.LINE], 15 if low else 17, Art.IVORY]]:
			var t := Art.label(l[0], l[1], l[2])
			t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t.custom_minimum_size.x = wide - EDGE * 2.0
			text.add_child(t)
		text.add_child(facts([["Size", words[Data.SIZE]], ["Time of day", words[Data.TIME]], ["Sky", words[Data.SKY]]], low, wide - EDGE * 2.0))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.add_child(text)
	pane.add_child(scroll)
	var row := _pick_row(sel)
	pane.add_child(row)
	var top := pic.position.y + pic.size.y + 24.0 * pw / Art.WIDE.x + 12.0
	var foot := row.get_combined_minimum_size().y + 14.0 + 18.0
	var most := _room().y - 98.0 - 84.0 - top - foot
	var high := minf(text.get_combined_minimum_size().y, most)
	scroll.position = Vector2(EDGE, top)
	scroll.size = Vector2(wide - EDGE * 2.0 + 8.0, high)
	row.position = Vector2(EDGE, top + high + 14.0)
	row.size = Vector2(wide - EDGE * 2.0, 0)
	pane.size = Vector2(wide, top + high + foot)
	pane.position = Vector2(_room().x - 22.0 - wide, 98.0)
	# (the words' own height is only known for sure once they are laid out)
	var fit := func():
		if is_instance_valid(pane) and pane == _card:
			var tall := minf(ceilf(text.get_combined_minimum_size().y), most)
			scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if tall >= most else ScrollContainer.SCROLL_MODE_SHOW_NEVER
			scroll.size.y = tall
			row.position.y = top + tall + 14.0
			pane.size.y = top + tall + foot
	text.minimum_size_changed.connect(func(): fit.call_deferred())
	fit.call_deferred()
	_come_up(pane)


func _add_shut(pane: Control, wide: float) -> void:
	var shut := Art.button("", unpick)
	Art.dress(shut, false, 15, Vector2(6, 6), 17)
	shut.name = "Shut"
	shut.icon = Art.mark("close", 40)
	shut.expand_icon = true
	shut.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shut.tooltip_text = "Close"
	shut.size = Vector2(34, 34)
	shut.position = Vector2(wide - 34.0 - 8.0, 8.0)
	pane.add_child(shut)


func _come_up(pane: Control) -> void:
	pane.modulate.a = 0.0
	pane.create_tween().tween_property(pane, "modulate:a", 1.0, 0.25)


# Puts a map's two pictures into a frame (which has its size), with the arrows to the other one. `turned` is told which is shown.
func two_pictures(pic: Art.Framed, id: String, words: Array, first: int, turned: Callable, px := 34.0) -> void:
	var now := [first]
	var show := func():
		pic.pic = "cards/%s_%d" % [id, now[0] + 1]
		pic.caption = words[Data.CAPTION + now[0]] if words.size() > Data.CAPTION + now[0] else ""
		pic.queue_redraw()
	show.call()
	for side in [["prev", 8.0], ["next", pic.size.x - 8.0 - px]]:
		var b := Art.button("", func():
			now[0] = 1 - now[0]
			turned.call(now[0])
			show.call())
		Art.dress(b, false, 15, Vector2(6, 6), roundi(px * 0.5))
		b.icon = Art.mark(side[0], 44)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = "The other picture"
		b.size = Vector2(px, px)
		b.position = Vector2(side[1], roundf((pic.size.y - px) * 0.5))
		pic.add_child(b)


func _tag(sign: String, words: String) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Art.box(Color(0.129, 0.094, 0.122, 0.9), Art.THIN, 1, 15, Vector2(8, 4)))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	p.add_child(row)
	var i := TextureRect.new()
	i.texture = Art.mark(sign, 38)
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.custom_minimum_size = Vector2(19, 19)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(i)
	row.add_child(Art.label(words, 14, Art.IVORY, true))
	return p


# Little boxes with a word and what it is, two in a row (a third has a row to itself); in a low window all three in one.
# wide: the room there is. If each can have its words on one line, it does.
func facts(list: Array, low := false, wide := 0.0) -> Control:
	var pad := 9.0 if low else 11.0
	var light: Font = Art.TitleArt.font(Art.TitleArt.UI_FONT_LIGHT_PATH)
	var bold: Font = Art.TitleArt.ui_font()
	var long := func(words: String, font: Font, px: int) -> float: return ceilf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + pad * 2.0 + 1.0
	var needs := list.map(func(f): return maxf(long.call(f[0], light, 13), long.call(f[1], bold, 14)))
	var least := list.map(func(f): return Array(f[1].split(" ")).reduce(func(most, w): return maxf(most, long.call(w, bold, 14)), long.call(f[0], light, 13)))   # (no word is broken in two)
	var snug: bool = low and needs.reduce(func(a, b): return a + b, 7.0 * (list.size() - 1)) <= wide
	var g := VBoxContainer.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_theme_constant_override("separation", 7)
	var row: HBoxContainer = null
	for f in list:
		if row == null or row.get_child_count() == (3 if low else 2):
			row = HBoxContainer.new()
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_theme_constant_override("separation", 7)
			g.add_child(row)
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", Art.box(Color(1.0, 0.886, 0.667, 0.08), Color(0, 0, 0, 0), 0, 9, Vector2(pad, 5 if low else 7)))
		if low:
			p.custom_minimum_size.x = (needs if snug else least)[list.find(f)]
			p.size_flags_stretch_ratio = 1.0 if snug else needs[list.find(f)]
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(Art.label(f[0], 13, Art.SOFT))
		var what := Art.label(f[1].replace(", ", ",\n"), 14 if low else 15, Art.IVORY, true)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(what)
		p.add_child(v)
		row.add_child(p)
	return g


# "Play this map" and "Make home", or why not.
func _pick_row(path: String) -> Control:
	if not can_pick():
		var l := Art.label("The host picks the map.", 15, Art.SOFT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return l
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	var go_there := Art.button("Play this map", play.bind(path), true, 16)
	go_there.name = "Play"
	go_there.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go_there.tooltip_text = "Everybody in the room goes there." if ask.get("room", false) else "Starts Practice there."
	row.add_child(go_there)
	var home := Art.button("Make home", make_home.bind(path))
	home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home.tooltip_text = "The game opens the last map you picked. If that one is ever gone, it opens your home map."
	if path == str(ask.get("home", "")):
		home.text = "Your home map"
		home.disabled = true
	row.add_child(home)
	return row


# ---------------------------------------------------------------- the Truce Hall, and Box 27 in it

func can_open_box() -> bool:
	return bool(ask.get("box", false))


# How far the player is with it: the step it was left at, and whether it ever got its stamp.
func how_far() -> String:
	var step := int(Box27.load_place().get("step", 0))
	if step > 0 and step < 6:
		return "half done"
	return "stamped" if Progress.data()["choices"].has("box27") else "half done" if step > 0 else "unopened"


func open_hall() -> void:
	if hall:
		return
	hall = true
	_make_hall_card()
	_ask_pictures()
	_put_plates()
	_ink.queue_redraw()


# Lower than a map's card and wider than high: the hall itself stays in sight. In a narrow window it has no picture.
func _make_hall_card() -> void:
	const EDGE := 20.0
	var low := _room().y <= LOW
	var wide := 560.0 if _room().x > 1240.0 and not low else 500.0 if _room().x > 1160.0 else 404.0
	var pane := Art.Pane.new()
	_card = pane
	_all.add_child(pane)
	_all.move_child(pane, _plates.get_index() + 1)
	var pic := Vector2.ZERO
	if wide > 404.0:
		pic = Vector2(178, 134) if wide > 500.0 else Vector2(154, 116)
		var p := _node(pane, _draw_hall)
		p.size = pic
		p.position = Vector2(wide - EDGE - pic.x, 50.0)
	_add_shut(pane, wide)
	var y := 15.0
	for l in [["", 27 if low else 33, Art.CREAM, 5.0], ["Lost Property Office. One bell, missing. Eight guests, one evening, and nobody saw a thing. You are the new clerk.", 15 if low else 16, Art.IVORY, 8.0],
			["A small mystery to work out on paper. For one, or two at one screen.", 14, Art.SOFT, 0.0]]:
		var t := Art.label(l[0], l[1], l[2]) if l[0] != "" else Art.heading("Box 27", l[1])
		y += _put_text(pane, t, Vector2(EDGE, y), wide - EDGE * 2.0 - (pic.x + 18.0 if pic.x > 0.0 else 34.0 if l[0] == "" else 0.0)) + l[3]
	y = maxf(y, 50.0 + pic.y) + 18.0
	var go_there := Art.button("Carry on" if int(Box27.load_place().get("step", 0)) > 0 else "Open Box 27", open_box, true, 16)
	go_there.name = "Play"
	go_there.disabled = not can_open_box()
	pane.add_child(go_there)
	go_there.position = Vector2(EDGE, y)
	go_there.size = go_there.get_combined_minimum_size()
	var note := Art.label("20 to 30 minutes. It keeps your place." if can_open_box() else "Come by from the main menu some time. The box will keep.", 14, Art.SOFT)
	var x := EDGE + go_there.size.x + 14.0
	var high := _put_text(pane, note, Vector2(x, y), wide - EDGE - x)
	note.position.y += roundf((go_there.size.y - high) * 0.5)
	pane.size = Vector2(wide, y + go_there.size.y + 18.0)
	pane.position = Vector2(_room().x - 22.0 - wide, _bar.position.y - 12.0 - pane.size.y)
	_come_up(pane)


# Words as wide as this; says how high they get.
func _put_text(on: Control, l: Label, at: Vector2, wide: float) -> float:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	on.add_child(l)
	l.position = at
	l.size = Vector2(wide, 0)
	l.size.y = l.get_minimum_size().y
	return l.size.y


func _draw_hall(on: Control) -> void:
	var r := Rect2(Vector2.ZERO, on.size)
	if shelf.of(HALL_PICTURE) != null:
		Art.fill_round(on, shelf.of(HALL_PICTURE), r, 8.0)
	else:
		on.draw_style_box(Art.box(Color("241a20"), Art.THIN, 0, 8), r)
	var rim := Art.box(Color(0, 0, 0, 0), Color(Art.LINE, 0.6), 2, 9)
	rim.draw_center = false
	on.draw_style_box(rim, r.grow(1.0))


# ---------------------------------------------------------------- the pages over it (realm_pages.gd)

func _rebuild_page() -> void:
	if _over != null:
		_all.remove_child(_over)
		_over.queue_free()
		_over = null
	if over != "":
		_over = _node(_all)
		_over.mouse_filter = Control.MOUSE_FILTER_STOP
		_over.size = _room()
		pages.build(_over, over)
	for c in [_plates, _title, _line, _bar, _logo, _back]:
		c.visible = over == "" and (c != _line or sel == "")
	if _card != null:
		_card.visible = over == ""
	_ask_pictures()


func _fit() -> void:
	_k = minf(1.0, minf(size.x / LEAST.x, size.y / LEAST.y))
	_all.scale = Vector2(_k, _k)
	var room := _room()
	for c in [_all, _stage, _motes, _shade]:
		c.size = room
	_motes.scatter(land)
	var tall := 104.0 if room.x > 1240.0 and room.y > LOW else 72.0
	_logo.position = Vector2(18, 10)
	_logo.size = Vector2(roundf(tall * Art.TitleArt.WORDMARK_ASPECT), tall)
	_words()
	_bar.size = _bar.get_combined_minimum_size()
	_bar.position = room - _bar.size - Vector2(22, 16)
	_back.position = Vector2(22, room.y - _back.size.y - 16.0)
	if _card != null:
		_drop_card()
		if hall:
			_make_hall_card()
		else:
			_make_card()
	_move(true)
	_rebuild_page()
