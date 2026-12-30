# Settings & Controls in the menus' frame (Dec 28): the list of pages at the left, the page that is open at the right. What is on them
# is settings_pages.gd's; the frame is menu_frame.gd's. Opened by main.open_settings("sound") from the main menu, the lobby, a paused
# round and Creative, and Esc goes back to where it came from.
# main.gd has the settings: setting(id) gives one, set_setting(id, value) changes it at once. Keys go straight to keybinds.gd.
# A click makes the page anew (menus.redraw). A slider never does: it would lose the mouse that holds it.
extends RefCounted

const Kit = preload("res://scripts/menu_kit.gd")
const Pages = preload("res://scripts/settings_pages.gd")
const Keybinds = preload("res://scripts/keybinds.gd")
const SteamApi = preload("res://scripts/steam_api.gd")

const LIST := 420.0            # how wide the list of pages is
const KEY := 240.0
const BIG := 1.5               # with bigger writing than this, what stands side by side stands below each other

var m           # menu_frame.gd
var main
var page := "graphics"         # the one last looked at, till the game closes
var binding := ""              # the action waiting for its new key
var asking := {}               # a key that is in use already: {"action", "code", "had": [actions]}
var note := ""                 # what just happened to a key
var controls := {}             # what is on the page: setting id -> what sets it, action -> its key's button
var _nav := {}                 # page -> [its button, its "!"]
var _dragging := false         # a slider is held
var _stale := false            # ...and something else changed meanwhile
var _unsaved := false


func setup(frame) -> void:
	m = frame
	main = frame.main
	m.pages["settings"] = {"title": "Settings & Controls", "crumb": "Settings", "bg": [-14, 4, 1.7, 0.8, 0.8], "lit": "R", "make": _make, "out": func(_i): main.close_settings(),
			"esc": func(): return "Leave this key as it is" if binding != "" else "Back to building" if m.base == "settings" else "Back"}
	m.pages["building"] = {"title": "Creative", "crumb": "Creative"}   # (never up: in the way here, over the map editor)
	m.changed.connect(func():
		if not m.has_page("settings"):
			_never_mind()
			asking = {}
			note = "")


func _make(ui: Control, arg) -> void:
	if arg is String and Pages.PAGES.has(arg):   # (told which page to begin with; from here on it is the one that is picked)
		page = arg
		m.stack[-1][1] = null
		m._made = m.stack[-1].duplicate()
	if m.windows.is_empty():
		asking = {}
	controls.clear()
	_dragging = false
	_stale = false
	var ears := Ears.new()
	ears.of = self
	ui.add_child(ears)
	var rows := Kit.col(10)
	for r in Pages.rows(page):
		rows.add_child(_row(r))
	var foot := _foot()
	if foot != null:
		rows.add_child(foot)
	var s := _calm(Kit.scroll(rows, "settings_" + page, 14.0))
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE   # (nothing moves aside when the bar appears)
	var both := Kit.row(24)
	both.add_child(_list())
	both.add_child(Kit.fill(Kit.panel(s, "panel", Vector2(30, 8))))
	m.body(ui, both, 190.0, 76.0)
	m.live.append(func():
		if _unsaved and not _dragging:
			save())


# What gets the keys before the frame does. (A node of the page's own: gone when it is.)
class Ears extends Node:
	var of

	func _input(event: InputEvent) -> void:
		var view := get_viewport()   # (hearing it may be the end of this page, and of us)
		if of.m.visible and of.heard(event):
			view.set_input_as_handled()

	func _exit_tree() -> void:
		if not of.m.at("settings"):   # (else the page is only made again)
			of._never_mind()
		if of._unsaved and not of.main._closing and not of.main.is_queued_for_deletion():
			of.save()


# How wide a page's rows are, in the drawing's pixels.
func _room() -> float:
	return minf(m.wide() - 120.0, 2040.0) - LIST - 26.0 - 24.0 - 86.0 - 14.0


# ---------------------------------------------------------------- the list

func _list() -> Control:
	_nav.clear()
	var ids := Pages.ids()
	var high := maxf(50.0, Kit.TitleArt.ui_font().get_height(Kit.f(29)) / Kit.u + 9.0)
	var room: float = m.high() - 190.0 - 76.0 - 40.0
	var c := Kit.col(clampf((room - ids.size() * high) / (ids.size() - 1) - 0.5, 8.0, 22.5))
	for id in ids:
		var b := Kit.btn(Pages.PAGES[id]["name"], go.bind(id), "mix", id == page, Pages.PAGES[id]["says"])
		Kit.dress(b, "on" if id == page else "mix", 11.0, Vector2(20, 4), 29.0)
		b.name = "Nav_" + id
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(Kit.r(LIST), Kit.r(high))
		var mark := Kit.label("!", 30.0, Kit.HOT, false, true)   # (something there has no key)
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mark.offset_right = -Kit.r(20)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.visible = not _lost(id).is_empty()
		b.add_child(mark)
		_nav[id] = [b, mark]
		c.add_child(b)
	return _calm(Kit.scroll(c, "settings_list", 26.0))


# A page made again gives the focus back before anything on it has its place, and a scroll that follows it would jump then.
func _calm(s: ScrollContainer) -> ScrollContainer:
	s.follow_focus = false
	s.set_deferred("follow_focus", true)
	return s


func go(to: String) -> void:
	page = to
	_never_mind()
	asking = {}
	note = ""
	m.redraw()


# ---------------------------------------------------------------- one row

func _row(r: Dictionary) -> Control:
	if r.has("head"):
		return _heading(r["head"])
	if r.has("words"):
		return Kit.label(r["words"], 26.0, Kit.DIM, true)
	if r.has("list"):
		return _lists(r["list"])
	if r.has("sample"):
		return _sample(r["sample"])
	if r.has("help"):
		return _report() if r["help"] == "report" else _version() if r["help"] == "version" else Kit.setting(r["name"], r["says"], Kit.btn("Credits", m.go.bind("credits")))
	if r.has("key") or r.has("fixed"):
		return Kit.setting(r["name"], _says(r), _key(r))
	match r["kind"]:
		"choice":
			if r["of"].size() > 5:
				var line := Kit.setting(r["name"], _says(r), _steps(r))
				controls[r["set"]].size_flags_vertical = Control.SIZE_SHRINK_BEGIN
				return line
			return Kit.setting(r["name"], _says(r), _choice(r))
		"slider": return Kit.setting(r["name"], _says(r), _slider(r))
		"folder": return Kit.setting(r["name"], _says(r), _folder(r))
	var s := Kit.switch(main.setting(r["set"]), func(on): _pick(r["set"], on))
	s.name = "Set_" + r["set"]
	controls[r["set"]] = s
	return Kit.setting(r["name"], _says(r), s)


func _heading(words: String) -> Control:
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_top", roundi(Kit.r(14)))
	room.add_child(Kit.carved(words, 42.0, Kit.GOLD))
	return room


func _says(r: Dictionary) -> String:
	var out: Array = [r["says"]] if r["says"] != "" else []
	if r.get("kind", "") == "choice":
		for o in r["of"]:
			if o[2] != "" and Pages.same(o[1], main.setting(r["set"])):
				out.append(o[2])
		if r["set"] == "graphics" and main.setting("graphics_auto"):
			out.append("Picked by the game for your PC; until you choose one yourself it may still lower it.")
		if r["set"] == "graphics" and main.graphics_wait():
			out.append("Counts once this round is over: the game would stand still for some seconds now. Render scale counts at once.")
	if r.get("kind", "") == "folder" and main.setting(r["set"]) != "":
		var dir: String = main.setting(r["set"])
		out.append("Now: %s" % dir if DirAccess.dir_exists_absolute(dir) else "Not found: %s" % dir)
	if r.has("key") and Pages.shared(r["key"]):
		var others := Pages.other_names(r["key"], page, r["name"])
		out.append("(Same key for both teams.)" if others.is_empty() else "(Same key as \"%s\".)" % "\" and \"".join(others))
	return " ".join(out)


# A setting, changed by a click: it counts at once and is saved at once.
func _pick(id: String, value: Variant) -> void:
	main.set_setting(id, value)
	save()
	m.redraw()   # (a new text size has done that by itself already)


func save() -> void:
	_unsaved = false
	main._save_settings()


func _choice(r: Dictionary) -> Control:
	var id: String = r["set"]
	var now = main.setting(id)
	for o in r["of"]:
		if Pages.same(o[1], now):
			now = o[1]
	var c := Kit.choice(r["of"].map(func(o): return [o[1], o[0]]), now, func(v): _pick(id, v), _room() * 0.62)
	for i in c.get_child_count():
		c.get_child(i).name = "Set_%s_%d" % [id, i]
	controls[id] = c.get_children()
	return c


# Many of them: one by one, with - and +. (The text size: nothing in it grows with the writing, so the button stays under the pointer.)
func _steps(r: Dictionary) -> Control:
	var id: String = r["set"]
	var at := 0
	for i in r["of"].size():
		if absf(float(r["of"][i][1]) - float(main.setting(id))) < absf(float(r["of"][at][1]) - float(main.setting(id))):
			at = i
	var s := Kit.stepper(r["of"][at][0], func(d): _pick(id, r["of"][clampi(at + d, 0, r["of"].size() - 1)][1]))
	for n in ["Less", "More", "Value"]:
		var c: Control = s.get_node(n)
		c.custom_minimum_size = Vector2(Kit.r(60 if n != "Value" else 150), Kit.r(60))
		c.add_theme_font_size_override("font_size", maxi(roundi(Kit.r(34)), 8))
	s.get_node("Less").disabled = at == 0
	s.get_node("More").disabled = at == r["of"].size() - 1
	controls[id] = s
	return s


func _slider(r: Dictionary) -> Control:
	var id: String = r["set"]
	var line := Kit.row(20)
	var s := Slide.new()
	s.name = "Set_" + id
	s.min_value = r["from"]
	s.max_value = r["to"]
	s.step = r["step"]
	s.set_value_no_signal(float(main.setting(id)))
	s.custom_minimum_size = Vector2(Kit.r(minf(440.0, _room() * 0.36)), Kit.r(52))
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(s)
	var says := Kit.label(Pages.written(r, s.value), 30.0, Kit.CREAM, false, true)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for v in [r["from"], r["to"], s.value]:   # (as wide as the widest of them, or the slider would slip away from under the mouse)
		says.custom_minimum_size.x = maxf(says.custom_minimum_size.x, Kit.r(8) + says.get_theme_font("font").get_string_size(Pages.written(r, v), HORIZONTAL_ALIGNMENT_LEFT, -1, says.get_theme_font_size("font_size")).x)
	line.add_child(says)
	s.value_changed.connect(func(v: float):
		says.text = Pages.written(r, v)
		main.set_setting(id, v)
		_unsaved = true
		if id == "chat_size":
			_size_chat()
		if controls.has("reset"):
			controls["reset"].visible = not is_default(page))
	s.drag_started.connect(func(): _dragging = true)
	s.drag_ended.connect(func(_c):
		_dragging = false
		if id == "sound":
			main.try_sound()
		save()
		if _stale:
			refresh.call_deferred())
	controls[id] = s
	return line


# Gold as far as it is turned up, and a halo for a knob.
class Slide extends HSlider:
	func _init() -> void:
		scrollable = false   # (the wheel scrolls the page)
		for s in ["slider", "grabber_area", "grabber_area_highlight"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		var nothing := ImageTexture.create_from_image(Image.create_empty(maxi(roundi(Kit.r(44)), 4), maxi(roundi(Kit.r(44)), 4), false, Image.FORMAT_RGBA8))
		for s in ["grabber", "grabber_highlight", "grabber_disabled"]:
			add_theme_icon_override(s, nothing)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _draw() -> void:
		var knob := Kit.r(22)
		var at := Vector2(knob + (size.x - knob * 2.0) * ratio, size.y * 0.5)
		var thick := Kit.r(9)
		var bar := StyleBoxFlat.new()
		bar.bg_color = Color("3a2a38")
		bar.set_corner_radius_all(ceili(thick * 0.5))
		draw_style_box(bar, Rect2(0, at.y - thick * 0.5, size.x, thick))
		var on := bar.duplicate() as StyleBoxFlat
		on.bg_color = Kit.GOLD
		draw_style_box(on, Rect2(0, at.y - thick * 0.5, minf(thick, at.x), thick))
		var a := Rect2(thick * 0.5, at.y - thick * 0.5, maxf(at.x - thick * 0.5, 0.0), thick)
		draw_polygon([a.position, Vector2(a.end.x, a.position.y), a.end, Vector2(a.position.x, a.end.y)], [Kit.GOLD, Kit.EMBER, Kit.EMBER, Kit.GOLD])
		var lit := is_visible_in_tree() and (get_global_rect().has_point(get_global_mouse_position()) or has_focus(true))
		draw_circle(at, knob * 1.25, Color(Kit.GOLD, 0.3 if lit else 0.14), true, -1.0, true)
		draw_circle(at, knob, Kit.PALE if lit else Kit.GOLD, true, -1.0, true)
		draw_circle(at, knob * 0.6, Color("2a1420"), true, -1.0, true)


func _folder(r: Dictionary) -> Control:
	var line := Kit.row(18)
	var pick := Kit.btn("Choose a folder", main.choose_shared_maps)
	pick.name = "Set_" + r["set"]
	line.add_child(pick)
	var none := Kit.btn("No folder", func(): _pick(r["set"], ""))
	none.visible = main.setting(r["set"]) != ""
	line.add_child(none)
	controls[r["set"]] = [pick, none]
	return line


# The key itself; beside it, if it isn't the first one any more, the way back.
func _key(r: Dictionary) -> Control:
	if r.has("fixed"):
		var l := Kit.label(r["fixed"], 28.0, Kit.CREAM, false, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = Kit.r(KEY)
		return l
	var action: String = r["key"]
	var now := Keybinds.current(action)
	var first := Keybinds.code_for(action)
	var waits := action == binding
	var b := Kit.btn("Press a key..." if waits else "No key" if now == "" else Keybinds.text_for(now), bind_key.bind(action), "mix", waits)
	b.name = "Key_" + action
	b.custom_minimum_size = Vector2(Kit.r(KEY), Kit.r(53))
	if now == "" and not waits:
		for c in ["font_color", "font_hover_color", "font_focus_color"]:
			b.add_theme_color_override(c, Kit.HOT)
	controls[action] = b
	if now == first or waits:
		return b
	var line: BoxContainer = Kit.col(8) if Kit.text > BIG else Kit.row(18)
	var back := Kit.link("Back to %s" % Keybinds.text_for(first), _pressed_for.bind(action, first), 24.0)
	back.name = "Back_" + action
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	controls[action + "/back"] = back
	line.add_child(back)
	line.add_child(b)
	if Kit.text > BIG:
		line.move_child(back, 1)
		back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return line


# ---------------------------------------------------------------- the size of the writing, shown in the size it has

const CHAT_NAME := "Quillon"
const CHAT_LINE := "one more, then bed"

func _sample(which: String) -> Control:
	if which == "text":
		return _under(Kit.label("This is how big the writing gets.", 26.0, Kit.CREAM, true))
	var line := Kit.row(8)
	var who := Kit.label(CHAT_NAME, 26.0, Kit.GOLD, false, true)
	var what := Kit.label(CHAT_LINE, 26.0)
	what.clip_text = true
	what.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(who)
	line.add_child(Kit.fill(what))
	controls["chat_size/sample"] = [who, what]
	_size_chat()
	return _under(line)


func _under(c: Control) -> Control:   # (a sample belongs to the line above it)
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_bottom", roundi(Kit.r(18)))
	room.add_child(c)
	return room


# (as big as the chat in the game, which knows nothing of the menus' own sizes)
func _size_chat() -> void:
	for l: Label in controls.get("chat_size/sample", []):
		l.add_theme_font_size_override("font_size", int(main.setting("chat_size")))


# ---------------------------------------------------------------- keys to read

func _lists(lists: Array) -> Control:
	var all := Kit.col(6)
	for l in lists:
		all.add_child(_heading(l[0]))
		var g := Kit.grid(2 if Kit.text < 1.6 else 1, Vector2(30, 9))
		for e in l[1]:
			var one := Kit.row(12)
			one.size_flags_vertical = Control.SIZE_SHRINK_BEGIN   # (or a neighbor of two lines moves its words down, away from their key)
			var cap: Control = m.key(e[0])
			cap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			one.add_child(cap)
			one.add_child(Kit.fill(Kit.label(e[1], 26.0, Kit.CREAM, true)))
			g.add_child(Kit.fill(one))
		all.add_child(g)
	return all


# ---------------------------------------------------------------- help & version

func _report() -> Control:
	var r: Dictionary = Pages.rows("help")[0]
	return Kit.setting(r["name"], r["says"], Kit.btn("Make one", main.open_report, "go"))


# What there is to know about newer versions, truly: the updater asks once, at the start, and only in a finished game.
func version_says() -> String:
	var u = main.updater
	if SteamApi.is_build():
		return "Steam keeps the game up to date."
	if u == null or u.state == "idle":
		return "You have the newest one." if u != null and u.newest else "When there is a newer one, you'll see it here and in the main menu."
	if u.note != "":
		return u.note
	return {"available": "Version %s is ready." % u.latest if u.signed else "Version %s is out." % u.latest, "downloading": "The game starts again by itself when it is done.",
			"restarting": "One moment."}.get(u.state, "A newer version is ready.")


func _version() -> Control:
	var line := Kit.row(18)
	var get_it := Kit.btn("", func(): main.updater.install(), "go")
	get_it.name = "Update"
	line.add_child(get_it)
	if m.pages.has("news"):
		line.add_child(Kit.btn("What's new", m.go.bind("news")))
	var row := Kit.setting("Version %s" % main.game_version, version_says(), line)
	var says: Label = row.find_children("*", "Label", true, false)[1]
	controls["version"] = [get_it, says]
	m.live.append(func():   # (in place: a download tells how far it is a hundred times)
		var u = main.updater
		says.text = version_says()
		get_it.visible = u != null and u.state != "idle"
		if get_it.visible:
			get_it.text = u.button_text
			get_it.disabled = u.state in ["downloading", "restarting"])
	return row


# ---------------------------------------------------------------- the foot of a page

func _foot() -> Control:
	var keys := _page_keys(page)
	var line: BoxContainer = Kit.col(16) if Kit.text > BIG else Kit.row(24)
	if not keys.is_empty():
		var all := Kit.btn("Keys back to standard", _ask_keys)
		all.name = "ResetKeys"
		controls["reset_keys"] = all
		line.add_child(all)
	if not keys.is_empty() or not _page_settings(page).is_empty():
		var b := Kit.btn("This page back to standard", _ask_page)
		b.name = "ResetPage"
		b.visible = not is_default(page)   # (nothing to put back: no button)
		controls["reset"] = b
		line.add_child(b)
	if line.get_child_count() == 0:
		return null
	for b: Control in line.get_children():
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if not keys.is_empty():
		var lost := _lost(page)
		var l := Kit.label("To change a key, click it, then press the new one." if lost.is_empty() else "No key: %s. Click it to pick one." % ", ".join(lost.map(_name_here)),
				24.0, Kit.DIM if lost.is_empty() else Kit.HOT, true)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(Kit.fill(l))
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_top", roundi(Kit.r(16)))
	room.add_child(line)
	return room


func _name_here(action: String) -> String:
	for r in Pages.rows(page):
		if r.get("key", "") == action:
			return r["name"]
	return Keybinds.row(action)[1]


# Something was changed from outside (the folder picker, the game lowering the graphics).
func refresh() -> void:
	if not m.at("settings"):
		return
	if _dragging:
		_stale = true
	else:
		m.redraw()


# ---------------------------------------------------------------- keys pressed

# -> true: it was for this page, and nobody else gets it.
func heard(event: InputEvent) -> bool:
	if binding != "":
		if not (event is InputEventKey or event is InputEventMouseButton) or not event.pressed:
			return false
		if event is InputEventKey and event.echo:
			return true
		if event is InputEventKey and (event.physical_keycode == KEY_ESCAPE or event.keycode == KEY_ESCAPE):
			_never_mind()
			m.redraw()
			return true
		var code := Keybinds.code_of(event)
		if code != "":
			_pressed_for(binding, code)
		return true
	# up and down go through the pages, unless something on the page itself is picked
	if not event is InputEventKey or not event.pressed or event.ctrl_pressed or event.alt_pressed or event.meta_pressed or not m.windows.is_empty():
		return false
	var d: int = {KEY_UP: -1, KEY_DOWN: 1}.get(event.keycode if event.keycode != KEY_NONE else event.physical_keycode, 0)
	var has: Control = m.get_viewport().gui_get_focus_owner()
	if d == 0 or has != null and not str(has.name).begins_with("Nav_"):
		return false
	var ids := Pages.ids()
	go(ids[clampi(ids.find(page) + d, 0, ids.size() - 1)])
	_nav[page][0].grab_focus()
	return true


func bind_key(action: String) -> void:
	binding = action
	note = ""
	m.redraw()
	_asks = "Press the key or mouse button for \"%s\". Esc: leave it as it is." % _name_here(action)
	m.say(_asks, 3600.0)


# No key is waited for any more, whatever ended it, and nothing asks for one.
var _asks := ""

func _never_mind() -> void:
	if binding != "" and m.said == _asks:
		m.say("")
	binding = ""


func _pressed_for(action: String, code: String) -> void:
	binding = ""
	m.say("")
	var had := Keybinds.clashes(action, code)
	if had.is_empty():
		_give(action, code)
		_tell()
	else:
		asking = {"action": action, "code": code, "had": had}
		_question()
	m.redraw()


# "V is taken": what to do about it.
func _question() -> void:
	var names := " and ".join(asking["had"].map(func(o): return "\"%s\"" % Keybinds.row(o)[1]))
	var key := Keybinds.text_for(asking["code"])
	var words := "%s is the key for %s. Use it for \"%s\" instead?" % [key, names, _name_here(asking["action"])]
	var buttons := [["Leave it", answer.bind(""), "hv"], ["Take it", answer.bind("take"), "hl"]]
	if can_swap():
		words += "\nSwap: %s gets %s. Take it: %s has no key." % [names, Keybinds.key_name(asking["action"]), names]
		buttons.insert(1, ["Swap the two", answer.bind("swap"), "go"])
	else:
		words += "\n%s would have no key." % names
	m.ask("%s is taken" % key, words, buttons, "seam", answer.bind(""))


# "swap" (the other one gets this one's old key), "take" (the other one is left without), "" (leave everything as it was).
func answer(how: String) -> void:
	var a: Dictionary = asking
	asking = {}
	if how != "" and not a.is_empty():
		var old := Keybinds.current(a["action"])
		var told := []
		for o: String in a["had"]:
			Keybinds.bind(o, old if how == "swap" else "")
			told.append("%s: %s" % [Keybinds.row(o)[1], Keybinds.key_name(o) if how == "swap" else "no key"])
		_give(a["action"], a["code"])
		note += "     " + "     ".join(told)
		_tell()
	m.redraw()


func can_swap() -> bool:
	var old := Keybinds.current(asking["action"])
	return old != "" and asking["had"].all(func(o): return Keybinds.clashes(o, old).all(func(c): return c == asking["action"]))


func _give(action: String, code: String) -> void:
	Keybinds.bind(action, code)
	note = "%s: %s" % [Keybinds.row(action)[1], Keybinds.key_name(action)]
	main.keys_changed()


func _tell() -> void:
	m.say(note)


# ---------------------------------------------------------------- back to how it was

func _page_keys(of: String) -> Array:
	return Pages.rows(of).filter(func(r): return r.has("key")).map(func(r): return r["key"])


func _page_settings(of: String) -> Array:
	return Pages.rows(of).filter(func(r): return r.has("set") and r["kind"] != "folder").map(func(r): return r["set"])


func _lost(of: String) -> Array:
	return _page_keys(of).filter(func(a): return Keybinds.current(a) == "")


func is_default(of: String) -> bool:
	return _page_keys(of).all(func(a): return Keybinds.current(a) == Keybinds.code_for(a)) \
			and _page_settings(of).all(func(s): return Pages.same(main.setting(s), Pages.default_of(s)))


func _ask_page() -> void:
	m.ask("This page back to standard?", "Everything under \"%s\" goes back to how it was at first." % Pages.PAGES[page]["name"], [["Keep mine", Callable(), "hv"], ["Back to standard", reset_page, "hl"]])


func _ask_keys() -> void:
	if Keybinds.ACTIONS.all(func(a): return Keybinds.current(a[0]) == a[2]):
		m.say("All keys are standard already.")
		return
	m.ask("All keys back to standard?", "Every key you changed, for both teams, not only the ones on this page.", [["Keep mine", Callable(), "hv"], ["Back to standard", reset_keys, "hl"]])


# This page's settings and keys as they were at first. A key that something on another page has by now is taken back from it;
# that one then gets its own first key too if nobody else has it.
func reset_page() -> void:
	for s in _page_settings(page):
		main.set_setting(s, Pages.default_of(s))
	var mine := _page_keys(page)
	for a in mine:
		Keybinds.bind(a, Keybinds.code_for(a))
	var moved := []
	for a in mine:
		for o in Keybinds.clashes(a, Keybinds.code_for(a)):
			Keybinds.bind(o, "")
			moved.append(o)
	var told := []
	for o in moved:
		if Keybinds.clashes(o, Keybinds.code_for(o)).is_empty():
			Keybinds.bind(o, Keybinds.code_for(o))
		told.append("%s: %s" % [Keybinds.row(o)[1], Keybinds.key_name(o) if Keybinds.current(o) != "" else "no key"])
	save()
	note = "This page is back to standard." + ("     " + "     ".join(told) if not told.is_empty() else "")
	_tell()
	m.redraw()


func reset_keys() -> void:
	Keybinds.setup({})
	main.keys_changed()
	note = "All keys are standard again."
	_tell()
	m.redraw()
