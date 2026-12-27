# The pages that open over the realm map (realm_map.gd): the plain list, the Community Harbor, Surprise me, and which maps
# are in the pot for it and for the vote. Each is built anew when it opens, and when the window changes its size.
extends RefCounted

const Art = preload("res://scripts/realm_art.gd")
const Data = preload("res://scripts/realm_data.gd")
const MapVote = preload("res://scripts/map_vote.gd")
const VoteScreen = preload("res://scripts/vote_screen.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")

# Where the boats lie on the picture of the harbor (1280 x 870), the best places first.
const BERTHS := [Vector2(640, 650), Vector2(345, 672), Vector2(935, 672), Vector2(490, 790), Vector2(790, 790), Vector2(190, 790), Vector2(1090, 790),
		Vector2(130, 130), Vector2(1155, 130)]
const SEA := Vector2(1280, 870)
const SKIES := {"sunny_cloudy": "Sunny", "clear": "Clear", "cloudy": "Cloudy", "rain": "Rain", "snow": "Snow", "fog": "Fog"}

var map                          # realm_map.gd
var boat := ""                   # the boat one looks at
var _pic := 0                    # which of its two pictures, if it has any (RealmData.HARBOR_CARDS)
var _pic_of := ""
var dealt: Array = []            # Surprise me: the paths on the table
var chosen := -1
var _on: Array = []              # its cards (Art.Card)
var _says: Label
var _row: HBoxContainer
var _pier: Harbor
var _made := {}                  # what a background task has read of the boats: path -> [time, RealmData.read_head]
var _lock := Mutex.new()
var _asked := false
var _rng := RandomNumberGenerator.new()


func _init(on) -> void:
	map = on


func build(on: Control, which: String) -> void:
	_on = []
	_pier = null
	match which:
		"list": _list(on)
		"harbor": _harbor(on)
		"surprise": _deal(on)
		"pot": _pot(on)


func back() -> void:
	if map.over == "pot":
		dealt = []
		map.show_page("surprise")
	else:
		dealt = []
		map.show_page("")


# The pictures a page needs, and how wide.
func wants(fine: float) -> Dictionary:
	var out := {}
	var thumbs := func(land_too: bool, of: Array):
		for m in of:
			var c: Dictionary = map.card_of(m)
			if c["pic"] != "":
				out[c["pic"]] = 82.0 * fine
		if land_too:
			for f in Art.frames("wide", false):
				out[f] = 100.0 * fine
	match map.over:
		"list", "pot":
			thumbs.call(true, map.maps)
		"harbor":
			thumbs.call(false, map.boats)
			var id := Data.harbor_id(str(map.entry(boat).get("name", "")))
			if id != "":
				for n in [1, 2]:
					out["cards/%s_%d" % [id, n]] = _wide_picture() * fine
			out["harbor"] = 700.0 * fine
			out["frames/wide_harbor"] = 350.0 * fine
			out["frames/crest_harbor"] = 120.0 * fine
		"surprise":
			for p in dealt:
				var c: Dictionary = map.card_of(map.entry(p))
				if c["pic"] != "":
					out[c["pic"]] = 500.0 * fine
			for f in Art.frames("tall"):
				out[f] = 400.0 * fine
	return out


# ---------------------------------------------------------------- the frame of a page

# A dark panel in the middle, as high as what is in it (it scrolls if that is too much), with a heading and Back.
func _sheet(on: Control, wide: float, title: String, lead: String) -> VBoxContainer:
	var room: Vector2 = map._room()
	var low: bool = room.y <= map.LOW
	_veil(on, 0.55)
	var w := minf(wide, room.x - 44.0)
	var pane := Art.Pane.new()
	on.add_child(pane)
	var pad := 30.0 if w > 1000.0 else 22.0
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	pane.add_child(scroll)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size.x = w - pad * 2.0
	box.add_theme_constant_override("separation", 10 if low else 14)
	scroll.add_child(box)
	# (the heading stays where it is while the rest scrolls)
	var top := VBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.custom_minimum_size.x = w - pad * 2.0
	top.add_theme_constant_override("separation", 6 if low else 12)
	pane.add_child(top)
	top.add_child(Art.heading(title, 34 if low else 42))
	if lead != "":
		top.add_child(_text(lead, 15 if low else 18, Art.PALE))
	var shut := Art.button("Back to the map", back)
	shut.icon = Art.mark("back", 36)
	shut.add_theme_constant_override("icon_max_width", 18)
	pane.add_child(shut)
	var fit := func():
		if not is_instance_valid(pane):
			return
		top.position = Vector2(pad, pad)
		top.size = Vector2(w - pad * 2.0, 0)
		var under := pad + top.get_combined_minimum_size().y + (8.0 if low else 14.0)
		var most := room.y - 24.0 - 24.0
		var high := minf(box.get_combined_minimum_size().y, most - under - pad)
		scroll.position = Vector2(pad, under)
		scroll.size = Vector2(w - pad * 2.0 + 10.0, high)
		pane.size = Vector2(w, under + high + pad)
		pane.position = Vector2(roundf((room.x - w) * 0.5), roundf(maxf(24.0, (room.y - pane.size.y) * 0.42)))
		shut.size = shut.get_combined_minimum_size()
		shut.position = Vector2(w - shut.size.x - 18.0, 18.0)
	fit.call()
	for part in [box, top]:
		part.minimum_size_changed.connect(func(): fit.call_deferred())
	fit.call_deferred()
	return box


func _veil(on: Control, dark: float) -> void:
	var r := ColorRect.new()
	r.color = Color(0.05, 0.04, 0.086, dark)
	r.size = map._room()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(r)


func _text(words: String, px: int, color := Art.IVORY, bold := false) -> Label:
	var l := Art.label(words, px, color, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _column(on: Control, title: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 7)
	on.add_child(v)
	v.add_child(Art.heading(title, 25))
	return v


func _grid(on: Control, columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 16)
	on.add_child(g)
	return g


# What stands under a map's name in a list.
func _below(m: Dictionary) -> String:
	if m["built_in"]:
		var at: Dictionary = map._of[m["path"]]
		var words: Array = Data.CARDS.get(at.get("id", ""), [])
		return "" if words.is_empty() else "%s, %s" % [words[Data.TIME], str(words[Data.SKY]).to_lower()]
	var by := str(Data.head(m["path"]).get("by", "")) if Data.known(m["path"]) else ""
	return ("by " + by if by != "" else "yours") if not m.get("shared", false) else "by %s, shared folder" % by if by != "" else "shared folder"


# ---------------------------------------------------------------- the plain list

func _list(on: Control) -> void:
	_read_boats()
	var box := _sheet(on, 1320.0, "The plain list", "For people in a hurry. Same maps, less scenery.")
	var three := _grid(box, 3)
	for k in Art.LANDS:
		var v := _column(three, Art.NAMES[k])
		for m in map.maps_of(k):
			v.add_child(_row_of(m))
	var h := _column(box, "In the harbor")
	if map.boats.is_empty():
		h.add_child(_text("Nobody has tied up a boat yet. Maps you build in Creative show up here.", 15, Art.SOFT))
		return
	var boats := _grid(h, 3)
	boats.add_theme_constant_override("v_separation", 7)
	for m in map.boats:
		boats.add_child(_row_of(m))


func _row_of(m: Dictionary) -> Control:
	var r := Art.Row.make(map.shelf, map.card_of(m), _below(m), map.show_map.bind(m["path"]), -1, "here" if m["path"] == str(map.ask.get("here", "")) else "")
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r


# ---------------------------------------------------------------- the Community Harbor

# The picture with the boats. Those there is no berth for are in the list beside it all the same.
class Harbor extends Control:
	signal tapped(path: String)
	var shelf: Art.Shelf
	var boats: Array = []
	var first := 0               # (more boats than berths: which ones lie there now)
	var chosen := ""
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
		var px := maxi(12, roundi(27.0 * k))
		var t := Time.get_ticks_msec() / 1000.0
		for i in there.size():
			var p: Vector2 = BERTHS[i] * k
			var path: String = there[i]["path"]
			if path == chosen or path == hot:
				draw_set_transform(p + Vector2(0, 6) * k, 0.0, Vector2(1.0, 0.5))
				draw_circle(Vector2.ZERO, 92.0 * k, Color(1.0, 0.925, 0.706, 0.34 if path == chosen else 0.2), true, -1, true)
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


func _harbor(on: Control) -> void:
	_read_boats()
	var room: Vector2 = map._room()
	var boats: Array = map.boats
	var w := minf(1500.0, room.x - 44.0)
	var pad := 30.0 if w > 1000.0 else 22.0
	var none := boats.is_empty()
	var box := _sheet(on, w, "Community Harbor", "Every map that somebody made is a boat: yours, and the ones in your shared folder." if not none else "Every map that somebody makes is a boat.")
	if not none and map.entry(boat).is_empty():
		boat = str(map.ask.get("here", "")) if boats.any(func(m): return m["path"] == map.ask.get("here", "")) else boats[0]["path"]
	var two := HBoxContainer.new()
	two.mouse_filter = Control.MOUSE_FILTER_IGNORE
	two.add_theme_constant_override("separation", 26)
	box.add_child(two)
	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_theme_constant_override("separation", 12)
	two.add_child(left)
	var under := 340.0 if room.y <= map.LOW else 380.0   # (the heading, the button and the card of the chosen boat: all of it fits a low window)
	var wide := minf((w - pad * 2.0 - 26.0) * 0.56, (room.y - 48.0 - pad * 2.0 - under) * SEA.x / SEA.y)
	wide = maxf(wide, 380.0)
	_pier = Harbor.new()
	_pier.shelf = map.shelf
	_pier.boats = boats
	_pier.chosen = boat
	_pier.custom_minimum_size = Vector2(wide, roundf(wide * SEA.y / SEA.x))
	_pier.tapped.connect(_look_at)
	left.add_child(_pier)
	for i in boats.size():
		if boats[i]["path"] == boat:
			_pier.first = i / BERTHS.size() * BERTHS.size()
	if none:
		var words := _column(two, "No boats yet")
		words.add_child(_text("The water is calm, the jetties are free, and the lighthouse keeper is bored.", 17))
		words.add_child(_text("Build a map in Creative and it ties up here by itself. So does every map in your shared folder (Settings has the folder), once your friends put theirs in it.", 15, Art.SOFT))
		return
	if boats.size() > BERTHS.size():
		var more := Art.button("More boats", func():
			_pier.first = (_pier.first + BERTHS.size()) if _pier.first + BERTHS.size() < boats.size() else 0
			_look_at(boats[_pier.first]["path"]))
		more.size_flags_horizontal = Control.SIZE_SHRINK_END
		left.add_child(more)
	var its := Data.harbor_id(map.entry(boat)["name"])
	if its != "":
		box.add_child(_full_card(its, w - pad * 2.0))   # (it has more to say: right across, under the picture and the list)
	else:
		left.add_child(_boat_card(wide))
	var list := _column(two, map.many(boats.size(), "community map"))
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 7)
	scroll.add_child(rows)
	for m in boats:
		var r := Art.Row.make(map.shelf, map.card_of(m), _below(m), _look_at.bind(m["path"]), -1, "here" if m["path"] == str(map.ask.get("here", "")) else "")
		r.toggle_mode = true
		r.set_pressed_no_signal(m["path"] == boat)
		r.set_meta("path", m["path"])
		rows.add_child(r)


func _look_at(path: String) -> void:
	boat = path
	map.show_page("harbor")


func _boat_card(wide: float) -> Control:
	var m: Dictionary = map.entry(boat)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size.x = wide
	p.add_theme_stylebox_override("panel", Art.box(Color(0.129, 0.094, 0.122, 0.75), Art.THIN, 1.5, 14, Vector2(16, 12)))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 26)
	p.add_child(row)
	if wide >= 560.0:
		var hold := Control.new()
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hold.custom_minimum_size = Vector2(214, 130)
		var pic := Art.Framed.new()
		pic.shelf = map.shelf
		pic.land = "harbor"
		pic.crest = true
		pic.size = Vector2(190, 107)
		pic.position = Vector2(16, 18)
		hold.add_child(pic)
		row.add_child(hold)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 7)
	row.add_child(v)
	var h := Art.heading(m["name"], 27, Art.CARD_COLORS["harbor"])
	h.clip_text = true
	h.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(h)
	v.add_child(Art.label(_below(m), 14, Art.SOFT))
	var head: Dictionary = Data.head(boat) if Data.known(boat) else {}
	if not head.is_empty():
		v.add_child(map.facts([["Size", "%d m across" % roundi(head["half"] * 2.0)], ["Time of day", str(head["time"]).capitalize()],
				["Sky", SKIES.get(head["weather"], str(head["weather"]).capitalize())]], true, wide - 32.0))
	elif Data.known(boat):
		v.add_child(_text("This file can't be read.", 14, Art.SOFT))
	v.add_child(map._pick_row(boat))
	return p


# How wide the picture on such a card is.
func _wide_picture() -> float:
	var h: float = map._room().y
	return 190.0 if h <= map.LOW else 230.0 if h < 1000.0 else 300.0


# The card of a community map that has pictures and words of its own, as the game's maps have (RealmData.HARBOR_CARDS).
func _full_card(id: String, wide: float) -> Control:
	var m: Dictionary = map.entry(boat)
	var words: Array = Data.HARBOR_CARDS[id]
	var low: bool = map._room().y <= map.LOW
	if _pic_of != boat:
		_pic_of = boat
		_pic = 0
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size.x = wide
	p.add_theme_stylebox_override("panel", Art.box(Color(0.129, 0.094, 0.122, 0.75), Art.THIN, 1.5, 14, Vector2(16, 12)))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 26)
	p.add_child(row)
	var pic := Art.Framed.new()
	pic.shelf = map.shelf
	pic.land = "harbor"
	pic.crest = true
	var pw := _wide_picture()
	var k := pw / Art.WIDE.x
	pic.size = Vector2(pw, roundf(Art.WIDE.y * k))
	pic.position = Vector2(roundf(42.0 * k), roundf(47.0 * k))
	map.two_pictures(pic, id, words, _pic, func(n): _pic = n, 28.0 if low else 34.0)
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.custom_minimum_size = pic.position + pic.size + Vector2(roundf(22.0 * k), roundf(22.0 * k))
	hold.add_child(pic)
	row.add_child(hold)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6 if low else 10)
	row.add_child(v)
	var h := Art.heading(m["name"], 27 if low else 33, Art.CARD_COLORS["harbor"])
	h.clip_text = true
	h.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(h)
	var tags := HBoxContainer.new()
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags.add_theme_constant_override("separation", 12)
	tags.add_child(map._tag(words[Data.ERA], Art.ERAS[words[Data.ERA]]))
	var by := Art.label(_below(m), 14, Art.SOFT)
	by.clip_text = true
	by.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	by.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	by.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tags.add_child(by)
	v.add_child(tags)
	v.add_child(_text(words[Data.LINE], 15 if low else 17))
	var foot := HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_constant_override("separation", 14)
	v.add_child(foot)
	var head: Dictionary = Data.head(boat) if Data.known(boat) else {}
	if head.is_empty() and Data.known(boat):
		foot.add_child(_text("This file can't be read.", 14, Art.SOFT))
	else:
		# (how big it is now, if its file has been read: it may have grown since the card was made)
		var across: String = words[Data.SIZE] if head.is_empty() else "%d m across" % roundi(head["half"] * 2.0)
		var facts: Control = map.facts([["Size", across], ["Time of day", words[Data.TIME]], ["Sky", words[Data.SKY]]], true, wide)
		facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(facts)
	var go: Control = map._pick_row(boat)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(go)
	return p


# What the boats' files say of themselves is read once, on a background task (each is read whole).
func _read_boats() -> void:
	if _asked:
		return
	_asked = true
	for m in map.boats:
		if not Data.known(m["path"]):
			BgTasks.add(_read_boat.bind(m["path"], _made, _lock), "community map's card")


static func _read_boat(path: String, made: Dictionary, lock: Mutex) -> void:
	if BgTasks.stopping:
		return
	var at := FileAccess.get_modified_time(path)
	var what := Data.read_head(path)
	lock.lock()
	made[path] = [at, what]
	lock.unlock()


func tick() -> void:
	_lock.lock()
	var got := _made.duplicate()
	_made.clear()
	_lock.unlock()
	if got.is_empty():
		return
	for p in got:
		Data.keep(p, got[p][0], got[p][1])
	if map.over in ["harbor", "list", "pot"]:
		map._rebuild_page()


func stop() -> void:
	_lock.lock()
	_made.clear()
	_lock.unlock()


# ---------------------------------------------------------------- Surprise me

func the_pot() -> Array:
	return MapVote.pot(MapVote.clean_rotation(map.ask.get("pot", {})), map.maps).map(func(m): return m["path"])


func _deal(on: Control) -> void:
	_read_boats()
	var room: Vector2 = map._room()
	var low: bool = room.y <= map.LOW
	if dealt.is_empty():
		_rng.randomize()
		dealt = MapVote.deal(the_pot(), str(map.ask.get("here", "")), _rng)
		chosen = -1
		map._ask_pictures()
	_veil(on, 0.8)
	var y := 20.0 if low else maxf(30.0, room.y * 0.06)
	var title := Art.Words.make("Surprise me", 38 if low else 60)
	on.add_child(title)
	title.position = Vector2(roundf((room.x - title.size.x) * 0.5), y)
	y += title.size.y + 4.0
	var sub := Art.label("Three random maps, any land. You're the first one in, so you get to pick." + (" After this round, everybody votes." if map.ask.get("votes", false) else ""), 16 if low else 18)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.size = Vector2(room.x, 24)
	sub.position = Vector2(0, y)
	on.add_child(sub)
	y += 24.0 + (8.0 if low else 18.0)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 14)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(_middle(Art.label("You're the host, so you decide what's in the pot:" if map.ask.get("room", false) else "In the pot:", 15, Art.PALE)))
	bar.add_child(_middle(Art.label(map.many(the_pot().size()), 15, Color.WHITE, true)))
	if not MapVote.rotation_locked():
		bar.add_child(Art.button("Choose the maps", map.show_page.bind("pot"), false, 14))
	on.add_child(bar)
	bar.size = bar.get_combined_minimum_size()
	bar.position = Vector2(roundf((room.x - bar.size.x) * 0.5), y)
	y += bar.size.y
	var foot := 24.0 + 26.0 + 14.0 + 42.0 + (16.0 if low else 40.0)
	var k := minf(1.5, minf((room.y - y - foot) / (470.0 + 28.0 + 108.0), (room.x - 40.0) / (3.0 * 396.0)))
	for i in dealt.size():
		var c: Dictionary = map.card_of(map.entry(dealt[i]))
		var b := Art.Card.make(map.shelf, c["land"], c["name"], c["under"], c["pic"])
		b.pressed.connect(_take.bind(i))
		on.add_child(b)
		_on.append(b)
		if chosen < 0:
			b.flip(0.25 + 0.19 * i)
		else:
			b.turn = 0.0
	VoteScreen.lay(_on, room.x * 0.5, y + 108.0 * k, k)
	y += (108.0 + 470.0 + 28.0) * k + (4.0 if low else 16.0)
	_says = Art.label("", 19, Color("ffe6ae"), true)
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_says.size = Vector2(room.x, 26)
	_says.position = Vector2(0, y)
	on.add_child(_says)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 10)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.position.y = y + 26.0 + 12.0
	on.add_child(_row)
	_taken()


func _middle(l: Label) -> Label:
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _take(i: int) -> void:
	if chosen >= 0 or not _on[i].face_up():
		return
	chosen = i
	_taken()
	if map._by_name:
		_row.get_child(0).grab_focus()


func _taken() -> void:
	map._clear(_row)
	_says.text = "Pick a card" if chosen < 0 else "%s it is. Hide well." % map.entry(dealt[chosen])["name"]
	if chosen >= 0:
		for i in _on.size():
			_on[i].over("won" if i == chosen else "lost")
		var go := Art.button("Play this map", map.play.bind(dealt[chosen]), true, 16)
		go.name = "Play"
		_row.add_child(go)
		_row.add_child(Art.button("Show it on the map", func():
			var path: String = dealt[chosen]
			dealt = []
			map.show_map(path)))
	_row.add_child(Art.button("Deal again", func():
		dealt = []
		map.show_page("surprise")))
	_row.add_child(Art.button("Close", back))
	_row.size = _row.get_combined_minimum_size()
	_row.position.x = roundf((map._room().x - _row.size.x) * 0.5)


# ---------------------------------------------------------------- which maps are in the pot

func _pot(on: Control) -> void:
	_read_boats()
	var room: Vector2 = map._room()
	var box := _sheet(on, 1420.0, "Which maps are in?", "Your room, your list. Surprise me and the vote only deal what has a check mark.")
	var rows := {}               # path -> Art.Row
	var pot: Dictionary = MapVote.clean_rotation(map.ask.get("pot", {}))
	var in_it := {}
	for m in map.maps:
		in_it[m["path"]] = MapVote.in_pot(m, pot)
	var foot := HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_constant_override("separation", 10)
	var says := _text("", 17, Color("ffe6ae"), true)
	var ok := Art.button("Deal from this list", back, true, 16)
	var say := func():
		var n: int = in_it.values().count(true)
		says.text = "%s in the pot" % map.many(n) if n >= MapVote.FEWEST else "%d checked. Three is the minimum, or there's nothing to choose." % n
		ok.disabled = n < MapVote.FEWEST
		for p in rows:
			rows[p].check(in_it[p])
		if n >= MapVote.FEWEST:
			# (a map that isn't here right now, on a shared folder that is away, keeps its check mark)
			var gone: Array = pot["in"].filter(func(p): return not in_it.has(p))
			var usual := func(m): return MapVote.in_pot(m, {})   # (in unless it is taken out)
			var now := {"out": map.maps.filter(func(m): return usual.call(m) and not in_it[m["path"]]).map(func(m): return m["path"]),
					"in": map.maps.filter(func(m): return not usual.call(m) and in_it[m["path"]]).map(func(m): return m["path"]) + gone}
			if now != MapVote.clean_rotation(map.ask.get("pot", {})):
				map.ask["pot"] = now
				map.pot_changed.emit(now)
	var grid := _grid(box, 4 if room.x > 1240.0 else 2)
	for k in Art.LANDS + ["harbor"]:
		var v := _column(grid, Art.NAMES[k])
		for m in map.maps_of(k):
			var r := Art.Row.make(map.shelf, map.card_of(m), _below(m), func():
				in_it[m["path"]] = not in_it[m["path"]]
				say.call(), 0)
			r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rows[m["path"]] = r
			v.add_child(r)
		if k == "harbor":
			v.add_child(_text("Boats start without a check mark. The host lets them in." if not map.boats.is_empty() else "No boats yet.", 14, Art.SOFT))
	box.add_child(says)
	foot.add_child(ok)
	foot.add_child(Art.button("Check all", func():
		for p in in_it:
			in_it[p] = true
		say.call()))
	foot.add_child(Art.button("Only what's in the game", func():
		for m in map.maps:
			in_it[m["path"]] = MapVote.in_pot(m, {})
		say.call()))
	box.add_child(foot)
	say.call()
