# Information (Dec 28): its four doors (and the way to the Credits, menu_credits.gd), the Tutorials and one lesson of them, the Lore, the News. menu_frame.gd says how a page is made.
#   main.open_tutorial()            all the lessons
#   main.open_tutorial("leap")      one of them, straight from a "?" beside a skill: in the menus, the lobby, or over a round at the shrine.
#                                   Esc goes back to where that "?" was, the window it stood in included
# A lesson's clip, words and voice: tutorial_card.gd. The book: lore_screen.gd. The news: news.gd.
extends RefCounted

const Kit = preload("res://scripts/menu_kit.gd")
const Skills = preload("res://scripts/skills.gd")
const Clips = preload("res://scripts/tutorial_clips.gd")
const SkillPictures = preload("res://scripts/skill_pictures.gd")
const PowerUpPictures = preload("res://scripts/powerup_pictures.gd")
const News = preload("res://scripts/news.gd")
const CARD := "res://scripts/tutorial_card.gd"     # (these two are loaded when they are first wanted: it would make every start longer)
const BOOK := "res://scripts/lore_screen.gd"
const LIGHT := 0.75               # how light the picture behind the lessons is, and over a round (a map by day is far brighter than the menu's)
const LIGHT_OVER := 0.42

var m           # menu_frame.gd
var main
var card: Node                    # the lesson that is open (tutorial_card.gd), else null
var book: Control                 # the Lore's, while it is open
var _under := []                  # the windows a lesson was opened from: Esc brings them back
var _list := {}                   # how far down the list of lessons was, and which one it was left by
var _line := -1                   # where the frame stands among the HUD's children while it was moved to the front


func setup(frame) -> void:
	m = frame
	main = frame.main
	var p: Dictionary = m.pages
	p["info"] = {"title": "Information", "bg": [-10, 3, 1.4, 0.5, 0.95], "lit": "LR", "make": _doors}
	p["tutorials"] = {"title": "Tutorials", "bg": [14, 4, 1.7, 0.8, LIGHT], "lit": "L", "make": _tutorials}
	p["lesson"] = {"title": func(): return "" if Clips.is_rest(_lesson_up()) else Clips.label(_lesson_up()), "crumb": func(): return Clips.label(_lesson_up()), "bg": [0, 3, 1.6, 0.8, LIGHT], "make": _lesson, "out": _leave_lesson}
	p["lore"] = {"title": "The Lore, So Far", "crumb": "Lore", "bg": [0, 3, 1.7, 1.0, 0.7], "make": _lore}
	p["news"] = {"title": "News", "bg": [-14, 4, 1.7, 0.8, 0.8], "lit": "R", "make": _news}
	# (what lies under a lesson opened over a round, at the shrine: no page of its own)
	p["over"] = {"title": "The shrine", "bg": [0, 0, 1.0, 0.8, 0.7], "make": func(_ui, _arg): m.close.call_deferred(), "out": func(_i): m.close()}
	m.changed.connect(_line_up)
	m.visibility_changed.connect(_line_up)


func _doors(ui: Control, _arg) -> void:
	var size := (minf(m.wide() - 160.0, 2040.0) - 150.0) / 4.0
	main.menu_pages["play"].doors(ui, [["hv", "choir", "Tutorials", "How to exorcise, how to hide, and every skill", main.open_tutorial],
			["&", "world", "Map", "The three lands and everything on them", main.open_maps],
			["&", "undercroft", "Lore", "A book by an angel and her inkwell", m.go.bind("lore")],
			["hl", "museum", "News", "What changed lately", m.go.bind("news")]], 300.0, size)
	var b := Kit.link("Credits: who made what, and with whose sounds", m.go.bind("credits"))
	m.put(ui, b, 0, m.high() - 158.0, 10, 50)
	b.reset_size()
	b.position.x = (Kit.r(m.wide()) - b.size.x) * 0.5


# Is one of these pages up? (No key pressed while one is reads something may reach the round behind it.)
func reading() -> bool:
	return m.base == "over" or m.base != "" and m.stack[-1][0] in ["tutorials", "lesson", "lore", "news"]


# Is something up that moves, a lesson or the book? (main.gd watching)
func moving() -> bool:
	return card != null or book != null


# The room something needs. (It has to be on the page for that: before, it doesn't know its own letters.)
static func _need(ui: Control, c: Control) -> Vector2:
	ui.add_child(c)
	var room := c.get_combined_minimum_size() / Kit.u
	ui.remove_child(c)
	return room


# ---------------------------------------------------------------- the Tutorials

func open_tutorial(start := "") -> void:
	var to := _lesson_of(start)
	_under = []
	if m.base == "":   # (a round is on, and one stands at the shrine: over it)
		if _line == -1:
			_to_front(true)
		m.open("over", [], [["lesson", to] if to != "" else ["tutorials", null]])
		return
	if to == "":
		_list = {}
		m.go("tutorials")
		return
	for w in m.windows:
		_under.append([w, m._keep(w["node"])])
	m.go("lesson", to)


# A skill's or a power-up's lesson ("": there is none). Cloud Stomp is Leap of Faith's.
static func _lesson_of(id: String) -> String:
	var at: String = Skills.SKILLS.get(id, {}).get("part_of", id)
	return at if Clips.has(at) else ""


# All of them, in the order one reads them: the angels', then the demons'.
static func lessons() -> Array:
	var out := []
	for team in ["angel", "demon"]:
		for g in Clips.groups(team):
			out.append_array(g[1])
	return out


func _tutorials(ui: Control, _arg) -> void:
	var all := Kit.col(20)
	var first := Kit.row(30)
	for t in [["round_angel", "hv", "You are an angel. Two minutes."], ["round_demon", "hl", "You are a demon. Two minutes."]]:
		var team := Clips.team(t[0])
		var b := Kit.big(Clips.label(t[0]), t[2], go_lesson.bind(t[0]), t[1], 54.0)
		b.name = "Lesson_" + t[0]
		b.custom_minimum_size.y = Kit.r(170)
		b.get_child(0).offset_left = Kit.r(200)
		b.add_child(_figure(team))
		first.add_child(Kit.fill(b))
	all.add_child(first)
	var wide: float = minf(m.wide() - 120.0, 2040.0) - 26.0
	for part in [["Angel skills", Kit.GOLD, Skills.for_team("angel")], ["Demon skills", Kit.HOT, Skills.for_team("demon")],
			["Power-ups", Kit.MINT, _power_ups("angel") + _power_ups("demon")]]:
		var head := Kit.carved(part[0], 46.0, part[1])
		var room := MarginContainer.new()
		room.add_theme_constant_override("margin_top", roundi(Kit.r(20)))
		room.add_child(head)
		all.add_child(room)
		var g := Kit.grid(4, Vector2(18, 28))
		var most := 0.0
		for id in part[2]:
			var b := _lesson_button(id)
			most = maxf(most, _need(ui, b).x)
			g.add_child(Kit.fill(b))
		g.columns = clampi(floori((wide + 18.0) / (most + 18.0)), 2, 4)   # (big letters: fewer beside each other)
		all.add_child(g)
	m.body(ui, Kit.scroll(all, "tutorials", 40.0), 200.0, 80.0)
	if not _list.is_empty():
		m._put_back(ui, _list)


static func _power_ups(team: String) -> Array:
	return Clips.of_team(team).filter(func(id): return not Clips.is_skill(id))


func _lesson_button(id: String) -> Button:
	# (a power-up is one side's, as a skill is: its button has that side's colors)
	var b := Kit.btn(Clips.label(id), go_lesson.bind(id), "mix" if Clips.is_skill(id) else "hv" if Clips.team(id) == "angel" else "hl")
	b.name = "Lesson_" + id
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = Kit.r(96)
	b.icon = SkillPictures.of(main, id, Kit.on_screen(70.0)) if Clips.is_skill(id) else PowerUpPictures.of(main, id)
	b.add_theme_constant_override("icon_max_width", roundi(Kit.r(70)))
	b.add_theme_constant_override("h_separation", roundi(Kit.r(18)))
	return b


# What the player wears on that side, beside its first lesson.
func _figure(team: String) -> Control:
	var p := Kit.picture(null, Vector2(170, 158))
	p.position = Vector2(Kit.r(18), Kit.r(6))
	if not Kit.plain and main.outfit_thumbs != null:
		p.texture = main.outfit_thumbs.texture(team, main.outfits[team])
		var k: String = main.outfit_thumbs.key(team, main.outfits[team], "body")
		var keep: WeakRef = weakref(p)
		main.outfit_thumbs.made.connect(func(which, t):
			if which == k and keep.get_ref() != null:
				keep.get_ref().texture = t)
	return p


# ---------------------------------------------------------------- one lesson

# From the list, or from the lesson before it (then in its place: Esc goes back past both).
func go_lesson(id: String) -> void:
	if m.at("lesson"):
		m.stack[-1] = ["lesson", id]
		m.redraw()
		return
	_under = []
	if m.at("tutorials"):
		_list = m._keep(m._page)
		_list["focus"] = "Lesson_" + id
	m.go("lesson", id)


func _lesson_up() -> String:
	for s in m.stack:
		if s[0] == "lesson":
			return s[1]
	return Clips.CLIPS.keys()[0]


# The arrow at the top, and Esc.
func _leave_lesson(_i: int) -> void:
	if m.base == "over":
		m.close()
		return
	var back := _under
	_under = []
	m.stack.pop_back()
	m.redraw()
	for w in back:
		m.window(w[0]["title"], w[0]["make"], w[0]["wide"], w[0]["look"], w[0]["esc"])
		m._put_back(m.windows[-1]["node"], w[1])


func _lesson(ui: Control, id: String) -> void:
	var w: float = minf(m.wide() - 120.0, 2040.0)
	var left: float = (m.wide() - w) * 0.5
	var high: float = m.high() - 210.0 - 78.0
	card = load(CARD).new(id)
	card.looks = main.outfits
	card.voice_on = main.tutorial_voice
	card.slot = Array(_picked(Clips.team(id))).find(id) + 1
	var pad := 22.0
	var foot := maxf(78.0, Kit.f(26.0) / Kit.u * 1.3 + 24.0)
	var seen: float = minf(w * (0.5 if Clips.is_round(id) else 0.585) - pad * 2.0,   # (a first round has more to say)
			 (high - foot - pad * 2.0 - 16.0) * 16.0 / 9.0)
	card.k = Kit.r(seen) / card.CLIP.x
	card.tree_exited.connect(_lesson_over.bind(card))
	ui.add_child(card)
	main.music.hushed = true          # (it steps back for the voice)
	if main.title_screen != null and main.mode == "menu":
		main.title_screen.hold(true)  # (it stands still behind the lesson: there is a scene to draw already)
	ui.add_child(Keys.new(self))
	var ways := []
	if can_try(id):
		ways.append(Kit.btn("Try it in practice", try_it.bind(id), "go"))
	var next := beside(id, 1)
	ways.append(Kit.btn("Next: " + Clips.label(next) if next != "" else "All the tutorials", go_lesson.bind(next) if next != "" else _to_the_list))
	if Clips.is_rest(id):
		var all := Kit.col(70)
		all.alignment = BoxContainer.ALIGNMENT_CENTER
		all.add_child(card.words)
		var under := Kit.row(20)
		under.alignment = BoxContainer.ALIGNMENT_CENTER
		for b in ways + [_voice_button()]:
			under.add_child(b)
		all.add_child(under)
		m.body(ui, Kit.scroll(Kit.tall(all), "lesson", 4.0), 210.0, 90.0, 1500.0)
		return
	# The clip, and under it what belongs to it.
	var scene := Kit.col(16)
	scene.add_child(card.clip)
	var line := Kit.row(16)
	line.custom_minimum_size.y = Kit.r(foot)
	var icon := Clips.icon(id if not Clips.is_round(id) else "team_" + Clips.team(id))
	var same := Control.new()
	for c in [icon, same]:   # (as wide on both sides: the buttons stand in the middle)
		c.custom_minimum_size = Vector2(Kit.r(76), Kit.r(76))
	for c in [icon, Kit.fill(Control.new()), _voice_button(), Kit.btn("Again", card.again, "mix", false, "From the start"), Kit.fill(Control.new()), same]:
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(c)
	scene.add_child(line)
	var tall := seen * 9.0 / 16.0 + 16.0 + foot + pad * 2.0
	var top := 210.0 + (high - tall) * 0.5
	m.put(ui, Kit.panel(scene, "panel_hv" if Clips.team(id) == "angel" else "panel_hl", Vector2(pad, pad)), left, top, seen + pad * 2.0, tall)
	# What it says, and the keys; the way on stays where it is from lesson to lesson.
	var says := Kit.col(34)
	says.alignment = BoxContainer.ALIGNMENT_CENTER
	says.add_child(card.words)
	says.add_child(card.keys)
	var x := left + seen + pad * 2.0 + 48.0
	var wide := left + w - x
	var need := 20.0
	for b in ways:
		b.custom_minimum_size.y = Kit.r(64)
		need += _need(ui, b).x
	var row: BoxContainer = Kit.row(20) if need < wide else Kit.col(18)   # (big letters: one above the other)
	for b in ways:
		row.add_child(b)
	var deep := _need(ui, row).y
	m.put(ui, Kit.scroll(Kit.tall(says), "lesson", 4.0), x, 210.0, wide, high - deep - 24.0)
	m.put(ui, row, x + 10.0, 210.0 + high - deep, wide - 10.0, deep)


# The two skills of a side, as picked so far (at the shrine: there).
func _picked(team: String) -> Array:
	if main.shrine_panel.visible and team == main.role:
		return main._shrine_pick
	if main.shuffle_skills.get(team, false) and main.state == main.State.LOBBY:   # (two random ones: a surprise till the round)
		return ["", ""]
	return main.skills_now().get(team, Skills.DEFAULTS[team])


func _voice_button() -> Button:
	var b := Kit.btn(_voice_says(), _switch_voice)
	b.name = "Voice"
	b.visible = card.voice != null
	return b


func _voice_says() -> String:
	return "Voice: on" if main.tutorial_voice else "Voice: off"


func _switch_voice() -> void:
	main.tutorial_voice = not main.tutorial_voice
	main._save_settings()
	card.set_voice(main.tutorial_voice)
	m._page.find_child("Voice", true, false).text = _voice_says()


func _lesson_over(which: Node) -> void:
	if card != which:
		return   # (the next one is up already)
	card = null
	if not is_instance_valid(main) or main.music == null:
		return
	main.music.hushed = false
	if main.title_screen != null:
		main.title_screen.hold(false)


# The one after it, or before it, in the order of the list ("": none).
static func beside(id: String, by: int) -> String:
	var all := lessons()
	var at := all.find(id) + by
	return all[at] if at >= 0 and at < all.size() else ""


func _to_the_list() -> void:
	if m.stack.size() > 1 and m.stack[-2][0] == "tutorials":
		m.back()
	else:
		m.stack[-1] = ["tutorials", null]
		m.redraw()


# The left and the right arrow key: the lesson before, and the next.
class Keys extends Node:
	var of

	func _init(pages) -> void:
		of = pages

	func _input(event: InputEvent) -> void:
		if not event is InputEventKey or not event.pressed or not event.keycode in [KEY_LEFT, KEY_RIGHT] or not of.m.visible or not of.m.windows.is_empty() or of.card == null:
			return
		get_viewport().set_input_as_handled()
		if event.echo:
			return   # (every lesson has a scene to build)
		var to: String = of.beside(of.card.id, 1 if event.keycode == KEY_RIGHT else -1)
		if to != "":
			of.go_lesson(to)


# Practice is a click away from the main menu only: a room, or a round, would be left for it. And a skill our own rules have off
# can't be tried.
func can_try(id: String) -> bool:
	return m.base == "main" and main.mode == "menu" and not Clips.is_rest(id) and (not Clips.is_skill(id) or main.skill_on(id))


func try_it(id: String) -> void:
	main.role = Clips.team(id)
	card.stop()
	main._when_map_ready(func():
		main.start_practice()
		main.lend_skill(id))


# Over a round the frame has to lie over the shrine's window too, which comes after it among the HUD's things.
func _to_front(on: bool) -> void:
	m._clear_view(true)
	for k in ["tutorials", "lesson"]:
		m.pages[k]["bg"][4] = LIGHT_OVER if on else LIGHT
	if on:
		_line = m.get_index()
		m.get_parent().move_child(m, -1)
	else:
		m.get_parent().move_child(m, _line)
		_line = -1
	m.sync()


# Afterwards it goes back to its place.
func _line_up() -> void:
	if _line != -1 and m.base != "over":
		(func():
			if _line != -1 and m.base != "over":
				_to_front(false)).call_deferred()


# ---------------------------------------------------------------- the Lore

func _lore(ui: Control, _arg) -> void:
	book = load(BOOK).new()
	book.tree_exited.connect(func(): book = null)
	var w: float = minf(m.wide() - 120.0, 2040.0)
	var left: float = (m.wide() - w) * 0.5
	var rows := Kit.col(20)
	var most := 0.0
	for i in book.pages():
		var b := Kit.btn(book.called(i), book.go.bind(i), "mix", i == book.at)
		b.name = "Chapter%d" % i
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE   # (the arrow keys turn the pages)
		most = maxf(most, _need(ui, b).x)
		rows.add_child(b)
	var list := minf(most + 32.0, w * 0.38)
	for b: Button in rows.get_children():
		b.clip_text = most + 32.0 > w * 0.38
	m.put(ui, Kit.scroll(rows, "chapters", 26.0), left - 10.0, 200, list, m.high() - 200.0 - 76.0)
	m.put(ui, book, left + list + 24.0, 198, w - list - 24.0, m.high() - 198.0 - 22.0)
	book.turned.connect(func(to: int):
		for i in rows.get_child_count():
			var b: Button = rows.get_child(i)
			if b.chosen != (i == to):
				b.choose(i == to)
				Kit.dress(b, "on" if i == to else "mix", 11.0, Vector2(18, 9)))


# ---------------------------------------------------------------- the News

func _news(ui: Control, _arg) -> void:
	var all := Kit.col(26)
	for of in News.RELEASES:
		var line := Kit.row(40)
		var pic := Kit.photo(null, 14.0)
		pic.custom_minimum_size = Vector2(Kit.r(570), Kit.r(321))
		pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		main.menu_pages["play"].show_picture(pic.get_node("Seen"), of["map"])
		line.add_child(pic)
		var words := Kit.col(12)
		var newest: bool = of == News.RELEASES[0]
		var when := Kit.label("%s \u00b7 %s" % [of["version"], of["date"]], 26.0, Kit.BROWN if newest else Kit.CREAM, false, true)
		var pill := PanelContainer.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Kit.GOLD if newest else Color(1, 1, 1, 0.13)
		s.set_corner_radius_all(roundi(Kit.r(26)))
		s.content_margin_left = Kit.r(16)
		s.content_margin_right = Kit.r(16)
		s.content_margin_top = Kit.r(3)
		s.content_margin_bottom = Kit.r(3)
		pill.add_theme_stylebox_override("panel", s)
		pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		pill.add_child(when)
		words.add_child(pill)
		var head := Kit.carved(of["title"], 54.0, Kit.HOT if of["look"] == "hl" else Kit.GOLD)
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(head)
		words.add_child(Kit.label(of["says"], 30.0, Kit.CREAM, true))
		if of["also"] != "":
			words.add_child(Kit.label(of["also"], 26.0, Kit.DIM, true))
		line.add_child(Kit.fill(words))
		all.add_child(Kit.panel(line, "panel", Vector2(26, 26)))
	m.body(ui, Kit.scroll(all, "news", 10.0), 200.0, 80.0)
