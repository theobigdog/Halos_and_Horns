# The map pages (menu_realm.gd has the list of them): the three lands on the painting (realm_map.gd), one land with its maps as big
# pictures or as names on their places, the Community Harbor, a map's card and the Truce Hall's, Surprise me, and picking a map from a list.
# Pictures are read in the background (realm_art.gd Shelf) and hung up when they are there; so is what the community maps' files say.
# All of it is let go when one leaves these pages.
extends RefCounted

const Kit = preload("res://scripts/menu_kit.gd")
const Art = preload("res://scripts/realm_art.gd")
const Data = preload("res://scripts/realm_data.gd")
const RealmMap = preload("res://scripts/realm_map.gd")
const MapData = preload("res://scripts/map_data.gd")
const MapVote = preload("res://scripts/map_vote.gd")
const VoteScreen = preload("res://scripts/vote_screen.gd")
const MapName = preload("res://scripts/hud_map_name.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")

const OURS := ["realm", "land", "surprise", "next"]
const LOOKS := {"angel": "hv", "amp": "mint", "demon": "hl", "harbor": "mint"}
const SHAPE := 1.72                  # a map's picture: so much wider than high
const ALL := ["angel", "amp", "demon", "harbor"]
const SKIES := {"sunny_cloudy": "Sunny", "clear": "Clear", "cloudy": "Cloudy", "rain": "Rain", "snow": "Snow", "fog": "Fog"}
# Where the boats lie on the picture of the harbor (1280 x 870), the best places first.
const BERTHS := [Vector2(640, 650), Vector2(345, 672), Vector2(935, 672), Vector2(490, 790), Vector2(790, 790), Vector2(190, 790), Vector2(1090, 790),
		Vector2(130, 130), Vector2(1155, 130)]
const SEA := Vector2(1280, 870)

var m                                # menu_frame.gd
var main
var maps: Array = []                 # MapData.list_maps, read when one comes here
var boats: Array = []                # the community maps among them
var here := ""                       # the path of the map in use
var pictures := true                 # a land's maps as pictures (false: as names on the land)
var stage                            # realm_map.gd, while a page with the painting is up
var shelf := Art.Shelf.new()         # the maps' pictures
var by_key := false                  # the last thing touched was a key: the first button of a page gets the focus
var pier: Harbor
var cards: Array = []                # Surprise me: Art.Card
var first := 0                       # (more boats than berths: which one lies at the first)
var _rng := RandomNumberGenerator.new()
var _pic := 0                        # which of a map's two pictures its card shows
var _hung := []                      # [picture frame, which picture], waiting for it
var _told: Array[Callable] = []      # to be called when a community map's file has been read
var _heads := {}                     # what a background task has read of those: path -> [time, RealmData.read_head]
var _asked := {}
var _lock := Mutex.new()
var _held := false


# On each of these pages: every frame, the keys, the mouse's back button; and it tells when one has left.
class Watch extends Node:
	var its

	func _process(_delta: float) -> void:
		its.tick()

	func _input(event: InputEvent) -> void:
		if event is InputEventKey or event is InputEventJoypadButton:
			its.touched(true)
		elif event is InputEventMouseButton:
			its.touched(false)
			if event.pressed and event.button_index == MOUSE_BUTTON_XBUTTON1 and its.m.visible:
				get_viewport().set_input_as_handled()
				its.m.back()

	func _exit_tree() -> void:
		its.gone.call_deferred()


func _init(frame) -> void:
	m = frame
	main = frame.main


# ---------------------------------------------------------------- coming and going

func _begin(ui: Control, painting := false) -> void:
	_told.clear()
	cards = []
	pier = null
	if maps.is_empty():
		maps = MapData.list_maps()
		boats = maps.filter(func(e): return not e["built_in"] or Data.place(e["path"]).is_empty())
	here = main._shown_map()
	if here == "":   # (a guest has only the name of the host's map)
		for e in maps:
			if e["built_in"] and e["name"] == str(main.map_data.get("name", "")):
				here = e["path"]
	for e in boats:
		if not _asked.has(e["path"]) and not Data.known(e["path"]):
			_asked[e["path"]] = true
			BgTasks.add(_read_boat.bind(e["path"], _heads, _lock), "community map's card")
	if painting:
		if stage == null or not is_instance_valid(stage):
			stage = RealmMap.make(maps, here)
			stage.chosen.connect(_chosen)
		elif stage.get_parent() != null:
			stage.get_parent().remove_child(stage)
		stage.here = here
		stage.by_key = by_key
		ui.add_child(stage)
	else:
		stage = null   # (it goes with the page it was on)
	_hold(painting)
	var w := Watch.new()
	w.its = self
	ui.add_child(w)


# The title's scene isn't drawn while nobody sees it.
func _hold(on: bool) -> void:
	if on != _held and main.title_screen != null:
		_held = on
		main.title_screen.hold(on)


func touched(key: bool) -> void:
	by_key = key
	if stage != null and is_instance_valid(stage):
		stage.by_key = key


# A page of ours is no longer there: was it the last one?
func gone() -> void:
	if not is_instance_valid(m) or m.base != "" and m.stack[-1][0] in OURS:
		return
	stage = null
	maps = []
	boats = []
	cards = []
	pier = null
	_hung.clear()
	_told.clear()
	_asked.clear()
	_lock.lock()
	_heads.clear()
	_lock.unlock()
	shelf.let_go(shelf.names())
	_hold(false)


func tick() -> void:
	if shelf.tick():
		_hung = _hung.filter(func(h): return is_instance_valid(h[0]))
		for h in _hung:
			h[0].texture = shelf.of(h[1])
		for c in cards:
			c.queue_redraw()
	_lock.lock()
	var got := _heads.duplicate()
	_heads.clear()
	_lock.unlock()
	if got.is_empty():
		return
	for p in got:
		Data.keep(p, got[p][0], got[p][1])
	for t in _told:
		t.call()
	if not m.windows.is_empty() and got.has(m.windows[-1].get("path", "")):
		m.again()


# A picture into its frame, now or when it has been read. `wide`: in the drawing's pixels.
func _hang(on: Panel, pic: String, wide: float) -> void:
	shelf.want([pic], Kit.on_screen(wide))
	var seen: TextureRect = on.get_node("Seen")
	seen.texture = shelf.of(pic)
	_hung.append([seen, pic])


# What the community maps' files say of themselves is read once, on a background task (each is read whole).
static func _read_boat(path: String, made: Dictionary, lock: Mutex) -> void:
	if BgTasks.stopping:
		return
	var at := FileAccess.get_modified_time(path)
	var what := Data.read_head(path)
	lock.lock()
	made[path] = [at, what]
	lock.unlock()


func entry(path: String) -> Dictionary:
	for e in maps:
		if e["path"] == path:
			return e
	return {}


func maps_of(k: String) -> Array:
	return boats if k == "harbor" else maps.filter(func(e): return e["built_in"] and Data.place(e["path"]).get("land", "") == k)


func land_of(path: String) -> String:
	return Data.place(path).get("land", "harbor")


func picture_of(e: Dictionary) -> String:
	return Data.card(e["path"] if e["built_in"] else "", e["name"])["pic"]


# Whose a community map is.
func by(e: Dictionary) -> String:
	if e["built_in"]:
		return ""
	var head: Dictionary = Data.head(e["path"]) if Data.known(e["path"]) else {}
	var out: String = MapName.credits(str(head.get("by", "")), str(head.get("saved_by", "")))
	if str(head.get("by", "")) == "" and not e.get("shared", false):
		out = "yours"
	if e.get("shared", false):
		out += ", shared folder" if out != "" else "shared folder"
	return out + (", open: %s" % e["open_by"] if str(e.get("open_by", "")) != "" else "")


# ---------------------------------------------------------------- what one may do here, and where it ends

# The host in the lobby, and anybody in the main menu. (Guests look; so does who paused a round.)
func can_pick() -> bool:
	return m.base == "main" or m.base == "lobby" and main.net != null and main.net.is_host


# The page "next" we came through, if any.
func _asking() -> Variant:
	for i in range(m.stack.size() - 1, m.floor_at, -1):
		if not m.stack[i][0] in OURS:
			return null
		if m.stack[i][0] == "next":
			return m.stack[i][1]
	return null


func _go_words() -> String:
	return "Play this one next" if m.base == "lobby" else "Take this one" if _asking() != null else "Practice there"


# This map, then: for the room, for the page that asked, or to practice on.
func choose(path: String) -> void:
	if not can_pick():
		return
	var asked: Variant = _asking()
	var e := entry(path)
	if asked == null and m.base == "main":
		m.go("practice")   # (which asks for the side)
		main.pick_map(path)
		m.refresh()
		return
	m._shut_all()
	var i: int = m.stack.size() - 1
	while i > m.floor_at and m.stack[i][0] in OURS:
		i -= 1
	if asked != null and asked["then"].is_valid():
		asked["then"].call(e)
	else:
		main.pick_map(path)
	m.jump(i)


func ask(for_what: String, then := Callable(), on := "") -> void:
	var k: String = "harbor" if for_what == "mine" else land_of(on if on != "" else main._shown_map())
	if for_what == "official" and k == "harbor":
		k = "angel"
	m.go("next", {"for": for_what, "then": then, "on": on, "land": k})


func says(page: String) -> String:
	match page:
		"surprise":
			return "Three random maps, any land. You get to pick." + (" After this round, everybody votes." if m.base == "lobby" and main.net != null and main.net.vote.how == MapVote.VOTE else "")
		"harbor":
			return "Every map that somebody makes is a boat: yours, and the ones in your shared folder."
	return Art.LINES[page]


# ---------------------------------------------------------------- the three lands

func realm(ui: Control) -> void:
	_begin(ui, true)
	stage.go("")
	if can_pick():
		var b := Kit.btn("Surprise me", m.go.bind("surprise", {}), "go")
		var w := maxf(b.get_combined_minimum_size().x / Kit.u, 190.0)
		m.put(ui, b, minf(m.wide() * 0.5 + 626.0, m.wide() - w - 100.0), m.high() - 206.0, w, 60)
	elif m.base == "lobby":
		var l := Kit.label("The host picks the map.\nYou can look around, though.", 26.0, Kit.CREAM)
		l.name = "Look"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var p := Kit.panel(l, "dark", Vector2(22, 14))
		m.put(ui, p, 0, 0, 10, 10)
		p.reset_size()
		p.position = Vector2(Kit.r(m.wide() - 100.0) - p.size.x, Kit.r(m.high() - 126.0) - p.size.y)


# A land, the harbor, the Truce Hall or a map's place was clicked on the painting.
func _chosen(what: String) -> void:
	if what in ALL:
		m.go("land", what)
	elif what == "hall":
		hall()
	else:
		card(what)


# ---------------------------------------------------------------- one land

func one_land(ui: Control, k: String) -> void:
	_begin(ui, true)
	var none := k == "harbor" and boats.is_empty()
	stage.go(k, not pictures, 0.62 if pictures or none else 0.8 if k == "harbor" else 0.0)   # (the boats lie on a picture of their own)
	if none:
		_no_boats(ui)
		return
	if pictures:
		var most: float = (m.high() - 214.0 - 80.0 - 34.0 - 14.0 - 40.0) * 0.5 * SHAPE   # (two rows of them, all to be seen)
		var w: float = minf((minf(m.wide() - 120.0, 2040.0) - 30.0 - 60.0) / 3.0, most)
		var g := Kit.grid(3, Vector2(30, 40))
		for e in maps_of(k):
			g.add_child(_photo(e, w, card.bind(e["path"]), false, 30.0))
		g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_come_up(m.body(ui, Kit.scroll(g, "land_" + k), 214.0, 80.0, w * 3.0 + 60.0 + 30.0))
	elif k == "harbor":
		_pier(ui)
	var foot := []
	if pier != null and boats.size() > BERTHS.size():
		foot.append(Kit.link("More boats", func():
			first = first + BERTHS.size() if first + BERTHS.size() < boats.size() else 0
			pier.first = first))
	foot.append(Kit.link("See the pictures" if not pictures else "See them in the harbor" if k == "harbor" else "See them on the land", func():
		pictures = not pictures
		m.redraw()))
	_at_the_foot(ui, foot)
	_first_one(ui)


# In the bottom right corner, side by side. (The bottom middle is the lobby's: when the next round begins.)
func _at_the_foot(ui: Control, of: Array) -> void:
	var line := Kit.row(16)
	for b in of:
		line.add_child(b)
	m.put(ui, line, 0, m.high() - 74.0, 10, 50)
	line.reset_size()
	line.position.x = Kit.r(m.wide() - m._edge()) - line.size.x


# The pictures appear while one is still flying there.
func _come_up(c: Control) -> void:
	if Kit.plain or not stage.flying():
		return
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, "modulate:a", 1.0, 0.4).set_delay(0.45)


# With the keys one is on the first map at once.
func _first_one(ui: Control) -> void:
	if not by_key:
		return
	for b in ui.find_children("Map_*", "BaseButton", true, false):
		_give_keys.call_deferred(weakref(b))
		return


# (a moment later: by then another page may be up)
func _give_keys(to: WeakRef) -> void:
	var b: Control = to.get_ref()
	if b != null and b.is_inside_tree():
		b.grab_focus()


# A map as a big picture with its name on it. `on`: the chosen one.
func _photo(e: Dictionary, wide: float, act: Callable, on := false, letters := 26.0) -> Control:
	var b := Kit.Btn.new()
	b.name = "Map_%s" % str(e["path"]).get_file().get_basename().validate_node_name()
	b.small = true
	b.set_meta("path", e["path"])
	b.custom_minimum_size = Vector2(Kit.r(wide), Kit.r(wide / SHAPE))
	b.pressed.connect(act)
	var look := "on" if on else "panel"
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, Kit.box(look, 16.0, Vector2.ZERO, 1.35 if s.begins_with("hover") else 1.0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var hole := _framed(picture_of(e), wide)
	hole.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, maxi(roundi(Kit.r(3)), 1))
	b.add_child(hole)
	var words := Kit.col(0)
	words.alignment = BoxContainer.ALIGNMENT_END
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, roundi(Kit.r(12)))
	b.add_child(words)
	var called := Kit.label(e["name"], letters, Kit.CREAM, false, true)
	words.add_child(called)
	b.set_meta("words", called)
	if not e["built_in"]:
		var whose := Kit.label(by(e), 22.0, Kit.DIM)
		words.add_child(whose)
		_told.append(func(): whose.text = by(e))
	for l: Label in words.get_children():
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var says: String = _words_of(e).get("line", "")
	b.tooltip_text = e["name"] if says == "" else "%s\n%s" % [e["name"], says]
	if e["path"] == here and not on:
		_put_here(b)
	if on:
		b.choose(true)
	return b


# A picture with round corners and a dark foot for the writing; a paper boat on the sea if the map has none.
func _framed(pic: String, wide: float) -> Panel:
	var hole := Kit.photo(null, 14.0)
	if pic != "":
		_hang(hole, pic, wide)
	elif not Kit.plain:
		var sea := Control.new()
		sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sea.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sea.draw.connect(func(): Art.no_picture(sea, Rect2(Vector2.ZERO, sea.size), false))
		hole.add_child(sea)
	var dark := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0.04, 0.024, 0.06, 0.0))
	g.gradient.set_color(1, Color(0.04, 0.024, 0.06, 0.94))
	g.fill_from = Vector2(0, 0.62)
	g.fill_to = Vector2(0, 1)
	dark.texture = g
	dark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hole.add_child(dark)
	return hole


func _put_here(on: Control) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box("dark", 10.0, Vector2(12, 5)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(Kit.label("You're here now", 22.0, Kit.GOLD, false, true))
	on.add_child(p)
	p.position = Vector2(Kit.r(14), Kit.r(14))
	p.reset_size()


# ---------------------------------------------------------------- the harbor

func _no_boats(ui: Control) -> void:
	var box := Kit.col(20)
	box.add_child(Kit.title("No Boats Yet", 50.0, "mint"))
	for words in ["The water is calm, the jetties are free, and the lighthouse keeper is bored.",
			"Build a map in Creative and it ties up here by itself. So does every map in your shared folder (Settings has the folder), once your friends put theirs in it."]:
		var l := Kit.label(words, 28.0, Kit.CREAM, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = Kit.r(880)
		box.add_child(l)
	m.put(ui, Kit.panel(box, "panel", Vector2(60, 44)), m.wide() * 0.5 - 500.0, 330, 1000, 100)


# The picture with the boats, each with its map's name.
class Harbor extends Control:
	signal tapped(path: String)
	var shelf: Art.Shelf
	var boats: Array = []
	var first := 0
	var hot := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_exited.connect(func():
			hot = ""
			queue_redraw())

	func here() -> Array:
		return boats.slice(first, first + BERTHS.size())

	func at(p: Vector2) -> String:
		var k := size.x / SEA.x
		var there := here()
		for i in there.size():
			if Rect2(BERTHS[i] * k + Vector2(-82, -78) * k, Vector2(164, 150) * k).has_point(p):
				return there[i]["path"]
		return ""

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			hot = at(event.position)
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hot != "" else Control.CURSOR_ARROW
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and at(event.position) != "":
			tapped.emit(at(event.position))

	func _process(_delta: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var k := size.x / SEA.x
		if shelf.of("harbor") != null:
			draw_texture_rect(shelf.of("harbor"), r, false)
		else:
			draw_rect(r, Color("0f3a63"))
		var there := here()
		var font := Art.TitleArt.ui_font()
		var px := maxi(12, roundi(30.0 * k))
		var t := Time.get_ticks_msec() / 1000.0
		for i in there.size():
			var p: Vector2 = BERTHS[i] * k
			var path: String = there[i]["path"]
			if path == hot:
				draw_set_transform(p + Vector2(0, 6) * k, 0.0, Vector2(1.0, 0.5))
				draw_circle(Vector2.ZERO, 92.0 * k, Color(1.0, 0.925, 0.706, 0.34), true, -1, true)
				draw_set_transform(Vector2.ZERO)
			Art.boat(self, p + Vector2(0, sin(t * 1.4 + i * 1.3) * 3.0 * k), 4.4 * k, map_sail(first + i), sin(t * 1.4 + i * 1.3 + 0.6) * 0.09)
			var called: String = there[i]["name"]
			var most := 285.0 * k
			while called.length() > 4 and font.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > most:
				called = called.trim_suffix("...").left(-1).strip_edges() + "..." if called.ends_with("...") else called.left(-2) + "..."
			var w := font.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var from := Vector2(clampf(p.x - w * 0.5, 6.0, size.x - w - 6.0), p.y + 30.0 * k + px)
			draw_string_outline(font, from, called, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(4, roundi(px * 0.36)), Color("0b2f52"))
			draw_string(font, from, called, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)
		draw_rect(r, Color(1.0, 0.8, 0.451, 0.45), false, 2.0)

	static func map_sail(i: int) -> Color:
		return [Color("fff7e6"), Color("f3c08a"), Color("f08d7a"), Color("bfe3ff"), Color("ffe27a"), Color("c8f0b8"), Color("e3c8ff")][i % 7]


func _pier(ui: Control) -> void:
	if first >= boats.size():
		first = 0
	pier = Harbor.new()
	pier.shelf = stage.shelf   # (the same picture as behind it)
	pier.boats = boats
	pier.first = first
	pier.tapped.connect(card)
	var high: float = m.high() - 240.0 - 90.0
	var wide: float = minf(high * SEA.x / SEA.y, m.wide() - 120.0)
	m.put(ui, pier, (m.wide() - wide) * 0.5, 240, wide, wide * SEA.y / SEA.x)


# ---------------------------------------------------------------- a map's card

# {"line", "facts", "where", "captions", "id"} of a map, as far as they are known.
func _words_of(e: Dictionary) -> Dictionary:
	var id: String = Data.place(e["path"]).get("id", "") if e["built_in"] else ""
	var its: Array = Data.CARDS.get(id, [])
	if its.is_empty():
		id = Data.harbor_id(e["name"])
		its = Data.HARBOR_CARDS.get(id, [])
	var out := {"id": id, "line": "", "where": "", "facts": [], "captions": []}
	if not its.is_empty():
		out["line"] = its[Data.LINE]
		out["facts"] = [its[Data.SIZE], its[Data.TIME], its[Data.SKY], Art.ERAS[its[Data.ERA]]]
		out["captions"] = [its[Data.CAPTION], its[Data.CAPTION + 1]]
		if e["built_in"]:
			out["where"] = its[Data.SPOT]
	if not e["built_in"] and Data.known(e["path"]):
		var head: Dictionary = Data.head(e["path"])
		if head.is_empty():
			out["facts"] = ["This file can't be read."]
		else:   # (how big it is now: it may have grown since the card was made)
			var across := "%d m across" % roundi(head["half"] * 2.0)
			if its.is_empty():
				out["facts"] = [across, str(head["time"]).capitalize(), SKIES.get(head["weather"], str(head["weather"]).capitalize())]
			else:
				out["facts"][0] = across
	return out


func card(path: String) -> void:
	if entry(path).is_empty():
		return
	_pic = 0
	m.window("", _card.bind(path), 1610.0)
	m.windows[-1]["id"] = "map"
	m.windows[-1]["path"] = path


func _card(box: Control, path: String) -> void:
	var e := entry(path)
	if e.is_empty():
		return
	var k := land_of(path) if e["built_in"] else "harbor"
	var known := _words_of(e)
	var line := Kit.row(40)
	box.add_child(line)
	line.add_child(_two_pictures(e, known))
	var c := Kit.col(16)
	Kit.fill(c)
	c.custom_minimum_size.x = Kit.r(700)
	line.add_child(c)
	var called := Kit.title(e["name"], 60.0, LOOKS[k])
	called.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var long := called.get_theme_font("font").get_string_size(e["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, called.get_theme_font_size("font_size")).x
	if long > Kit.r(680.0):   # (a long name in smaller letters, before it is cut)
		called.add_theme_font_size_override("font_size", maxi(roundi(called.get_theme_font_size("font_size") * Kit.r(680.0) / long), roundi(Kit.r(36.0))))
	called.clip_text = true
	called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	called.tooltip_text = e["name"]
	c.add_child(called)
	if not e["built_in"]:
		c.add_child(Kit.label(by(e), 26.0, Kit.DIM, true))
	if known["line"] != "":
		c.add_child(Kit.label(known["line"], 29.0, Kit.CREAM, true))
	if not known["facts"].is_empty():
		c.add_child(Kit.label(" \u00b7 ".join(PackedStringArray(known["facts"])), 26.0, Kit.DIM, true))
	if known["where"] != "":
		c.add_child(Kit.label("Where: %s." % known["where"], 26.0, Kit.DIM, true))
	var gap := Control.new()
	gap.custom_minimum_size.y = Kit.r(8)
	c.add_child(Kit.tall(gap))
	var go: Button = null
	if can_pick():
		go = Kit.btn(_go_words(), choose.bind(path), "go")
		go.name = "Go"
		c.add_child(go)
	elif m.base == "lobby":
		var l := Kit.label("The host picks the map.", 26.0, Kit.GOLD)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)
	var is_home := path == str(main._settings.get_value("maps", "home", ""))
	var home := Kit.btn("This is your home map" if is_home else "Make it my home map", func():
		main._make_home(path)
		m.again(), "mix", false, "The game opens the last map you picked. If that one is ever gone, it opens your home map.")
	home.disabled = is_home
	c.add_child(home)
	c.add_child(Kit.btn("Close", m.shut))
	for b in c.get_children():
		if b is Button:
			b.custom_minimum_size.y = Kit.r(62)
	if by_key:
		_give_keys.call_deferred(weakref(go if go != null else home))


# The picture on a card, with an arrow at each side to the map's other one.
func _two_pictures(e: Dictionary, known: Dictionary) -> Control:
	var first_one := picture_of(e)
	var hole := _framed(first_one, 800.0)
	hole.name = "Picture"
	hole.custom_minimum_size = Vector2(Kit.r(800), Kit.r(520))
	hole.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if e["path"] == here:
		_put_here(hole)
	if first_one == "":
		return hole
	shelf.want(["cards/%s_1" % known["id"], "cards/%s_2" % known["id"]], Kit.on_screen(800.0))
	var says := Kit.label("", 24.0, Kit.CREAM)
	says.name = "Caption"
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hole.add_child(says)
	says.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	says.offset_top = -Kit.r(58)
	says.offset_bottom = -Kit.r(12)
	says.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var seen: TextureRect = hole.get_node("Seen")
	var show := func():
		var pic := "cards/%s_%d" % [known["id"], _pic + 1]
		_hung = _hung.filter(func(h): return is_instance_valid(h[0]) and h[0] != seen)
		_hung.append([seen, pic])
		seen.texture = shelf.of(pic)
		says.text = known["captions"][_pic]
	show.call()
	for side in ["prev", "next"]:
		var b := Kit.what(func():
			_pic = 1 - _pic
			show.call(), "The other picture", 58.0)
		b.name = "Turn_" + side
		b.text = ""
		b.icon = Art.mark(side, 64)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hole.add_child(b)
		b.position = Vector2(Kit.r(14.0 if side == "prev" else 800.0 - 14.0 - 58.0), Kit.r((520.0 - 58.0) * 0.5))
		b.size = Vector2(Kit.r(58), Kit.r(58))
	return hole


# ---------------------------------------------------------------- the Truce Hall, and Box 27 in it

# Its card, as a map has one. The box opens from the main menu only (menu_box27.gd): in a lobby and in a paused round the card says so.
func hall() -> void:
	m.window("", _hall, 1610.0)
	m.windows[-1]["id"] = "hall"


func _hall(box: Control) -> void:
	var line := Kit.row(40)
	box.add_child(line)
	var hole := _framed("cards/truce_hall_1", 800.0)
	hole.name = "Picture"
	hole.custom_minimum_size = Vector2(Kit.r(800), Kit.r(520))
	hole.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(hole)
	var c := Kit.col(16)
	Kit.fill(c)
	c.custom_minimum_size.x = Kit.r(700)
	line.add_child(c)
	var called := Kit.title("Box 27", 60.0)
	called.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.add_child(called)
	c.add_child(Kit.label("Lost Property Office. One bell, missing. Eight guests, one evening, and nobody saw a thing. You are the new clerk.", 29.0, Kit.CREAM, true))
	c.add_child(Kit.label("A small mystery to work out on paper, for one, or two at one screen. 20 to 30 minutes, and it keeps your place.", 26.0, Kit.DIM, true))
	c.add_child(Kit.label("Where: The Truce Hall, halfway between heaven and hell.", 26.0, Kit.DIM, true))
	var gap := Control.new()
	gap.custom_minimum_size.y = Kit.r(8)
	c.add_child(Kit.tall(gap))
	if main.menu_pages["box27"].may():
		var go := Kit.btn("Carry on" if int(RealmMap.Box27.load_place().get("step", 0)) > 0 else "Open Box 27", main.open_box27, "go")
		go.name = "Go"
		c.add_child(go)
		if by_key:
			_give_keys.call_deferred(weakref(go))
	else:
		var l := Kit.label("Come by from the main menu some time. The box will keep.", 26.0, Kit.GOLD, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)
	c.add_child(Kit.btn("Close", m.shut))
	for b in c.get_children():
		if b is Button:
			b.custom_minimum_size.y = Kit.r(62)


# ---------------------------------------------------------------- a map to pick

func next(ui: Control, arg: Dictionary) -> void:
	_begin(ui)
	var to: String = arg["for"]
	var on: String = arg["on"] if to in ["official", "mine"] else here
	var lands: Array = {"mine": [], "official": Art.LANDS}.get(to, ALL)
	var line := Kit.row(34)
	var room: float = minf(m.wide() - 120.0, 2040.0) - 26.0
	if not lands.is_empty():
		room -= 420.0 + 34.0
		var nav := Kit.col(25)
		nav.custom_minimum_size.x = Kit.r(420)
		var top := Control.new()
		top.custom_minimum_size.y = Kit.r(1)
		nav.add_child(top)
		for k in lands:
			nav.add_child(_place(Art.NAMES[k], func():
				arg["land"] = k
				m.redraw(), arg["land"] == k))
		if to in ["room", "begin"]:
			nav.add_child(_place("Surprise me", m.go.bind("surprise", {}), false))
		line.add_child(nav)
	var of: Array = maps_of(arg["land"])
	if of.is_empty():
		var l := Kit.label("No boats yet. Build a map in Creative and it ties up here by itself. So does every map in your shared folder (Settings has the folder).", 28.0, Kit.CREAM, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var p := Kit.panel(l, "panel", Vector2(60, 44))
		p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(Kit.fill(p))
	else:
		var g := Kit.grid(3, Vector2(22, 36))
		var w := (room - 44.0) / 3.0 if not lands.is_empty() else minf((room - 44.0) / 3.0, 560.0)
		for e in of:
			g.add_child(_photo(e, w, choose.bind(e["path"]), e["path"] == on))
		if lands.is_empty():
			g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		line.add_child(Kit.fill(Kit.scroll(g, "next_" + arg["land"])))
	m.body(ui, line, 190.0, 80.0)
	_first_one(ui)


func _place(words: String, act: Callable, on: bool) -> Button:
	var b := Kit.btn(words, act, "mix", on)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", mini(Kit.f(28.0), roundi(Kit.r(37.0))))
	b.custom_minimum_size.y = Kit.r(57)
	return b


# ---------------------------------------------------------------- Surprise me

func the_pot() -> Array:
	return MapVote.pot(MapVote.clean_rotation(main._settings.get_value("maps", "rotation", {})), maps).map(func(e): return e["path"])


# `arg` keeps what was dealt, when, from which maps, and which card was taken: the page may be made again.
func surprise(ui: Control, arg: Dictionary) -> void:
	var painted: bool = stage != null and is_instance_valid(stage) and stage.get_parent() != null
	_begin(ui, painted)
	if painted:
		stage.go(stage.land, false, 0.8)
	var pot := the_pot()
	if not arg.has("dealt") or arg["taken"] < 0 and arg["pot"] != pot:
		_rng.randomize()
		arg.merge({"dealt": MapVote.deal(pot, here, _rng), "taken": -1, "pot": pot, "at": Time.get_ticks_msec()}, true)
	var y := 240.0
	if can_pick():
		var many := "Out of %s." % RealmMap.many(pot.size())
		var from: Control = Kit.label(many, 24.0, Kit.DIM) if MapVote.rotation_locked() else Kit.link(many + " Choose the maps", m.go.bind("maps", "rot"), 24.0)
		from.name = "Pot"
		m.put(ui, from, 0, y, 10, 46)
		from.reset_size()
		from.position.x = (Kit.r(m.wide()) - from.size.x) * 0.5
		y += from.size.y / Kit.u + 12.0
	var foot := 34.0 + 20.0 + 62.0 + 84.0
	var k: float = minf((m.high() - y - foot) / (470.0 + 108.0 + 64.0), (m.wide() - 80.0) / (3.0 * 396.0))
	shelf.want(Art.frames("tall"), Kit.on_screen(400.0 * k))
	for i in arg["dealt"].size():
		var e := entry(arg["dealt"][i])
		var c: Dictionary = Data.card(e["path"] if e["built_in"] else "", e["name"], str(Data.head(e["path"]).get("by", "")) if not e["built_in"] and Data.known(e["path"]) else "")
		if c["pic"] != "":
			shelf.want([c["pic"]], Kit.on_screen(500.0 * k))
		var b := Art.Card.make(shelf, c["land"], c["name"], c["under"], c["pic"])
		b.name = "Dealt%d" % i
		b.tooltip_text = c["name"]
		b.pressed.connect(func():
			if arg["taken"] < 0 and cards[i].face_up():
				arg["taken"] = i
				_taken(ui, arg))
		ui.add_child(b)
		cards.append(b)
		if Time.get_ticks_msec() - int(arg["at"]) < 1500:
			b.flip(0.25 + 0.19 * i)
		else:
			b.turn = 0.0
	VoteScreen.lay(cards, Kit.r(m.wide() * 0.5), Kit.r(y + 108.0 * k), Kit.r(k))
	var says := Kit.label("", 30.0, Kit.GOLD, false, true)
	says.name = "Says"
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.put(ui, says, 0, m.high() - foot, m.wide(), 40)
	var line := Kit.row(18)
	line.name = "Then"
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	m.put(ui, line, 0, m.high() - 84.0 - 62.0, m.wide(), 62)
	_taken(ui, arg)


func _taken(ui: Control, arg: Dictionary) -> void:
	var line: Control = ui.get_node("Then")
	for b in line.get_children():
		line.remove_child(b)
		b.queue_free()
	var i: int = arg["taken"]
	ui.get_node("Says").text = "Pick a card" if i < 0 else "%s it is. Hide well." % entry(arg["dealt"][i])["name"]
	if i >= 0:
		var path: String = arg["dealt"][i]
		for n in cards.size():
			cards[n].over("won" if n == i else "lost")
		if can_pick():
			line.add_child(Kit.btn(_go_words(), choose.bind(path), "go"))
		line.add_child(Kit.btn("Show it on the map", _show_on_map.bind(path)))
	line.add_child(Kit.btn("Deal again", func():
		arg.clear()
		m.redraw()))
	if i >= 0 and by_key:
		line.get_child(0).grab_focus()


# Its land with its place lit; the harbor with its boat.
func _show_on_map(path: String) -> void:
	pictures = false
	m.stack.pop_back()   # (from there back to where Surprise me was opened)
	if land_of(path) == "harbor":
		first = maxi(boats.map(func(e): return e["path"]).find(path), 0) / BERTHS.size() * BERTHS.size()
	m.go("land", land_of(path))
	stage.show_place(path)
