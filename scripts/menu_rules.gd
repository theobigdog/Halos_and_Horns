# House Rules (Dec 28): everything a host sets for the rooms they open. First the eight that matter most; behind them, page by page, every
# rule of game_rules.gd under its own name, the skills and the power-ups that are on, the teams and the rounds; at the right the sets that
# were saved by name. For the host only: guests have "What's different here?" in the lobby.
# A new rule in GameRules.RULES shows up here by itself. Every standard and every limit is read from there and from HostSets.TIMES.
# The rows stay as they are while something changes: main.gd says so (told()), and each shows its own number again. What is held or
# clicked goes to host_sets.gd, which saves it and tells the room.
extends RefCounted

const Kit = preload("res://scripts/menu_kit.gd")
const Saved = preload("res://scripts/menu_shelf.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const HostSets = preload("res://scripts/host_sets.gd")
const Units = preload("res://scripts/rule_units.gd")
static var NetGame: GDScript:   # (no round needs it)
	get:
		if NetGame == null:
			NetGame = load("res://scripts/net_game.gd")
		return NetGame
const PowerUps = preload("res://scripts/powerups.gd")
const Skills = preload("res://scripts/skills.gd")
const SkillPictures = preload("res://scripts/skill_pictures.gd")

# The pages, as in the list at the left. Those of GameRules.TABS show their rules; "general" is the world's.
const PAGES := [["main", "The main ones"], ["room", "Teams & rounds"], ["general", "World"], ["angels", "Angels"], ["demons", "Demons"],
		["skills", "Angel skills"], ["dskills", "Demon skills"], ["powerups", "Power-ups"]]
const TEAMS := {"skills": "angel", "dskills": "demon"}
const ROOM := ["angel_share", "angels"]             # rules that stand under Teams & rounds
const STEPS := {"hide": 5.0, "hunt": 30.0, "idle": 60.0, "next": 5.0}     # s, one click (first guesses)
# The first page: [what, its name there, what it says]. ("next": the seconds till the next round, 0 while it doesn't start by itself.)
const MAIN := [["hunt", "Exorcising time", "How long the angels have."], ["hide", "Hiding time", "The head start the demons get."],
		["angel_share", "Angels at the start", ""], ["damage", "Angel damage", "How much every hit on a demon does."],
		["angel_speed", "Angel speed", "How fast angels move."], ["demon_speed", "Demon speed", "As themselves and as props."],
		["pu_rate", "Power-ups", "How often they turn up."]]
const ORANGE := Color("ffae5c")      # not as standard
const FIRST := 10                    # lines made with the page (more than fit on a screen), and in each frame after it
const A_FRAME := 3

var m                    # menu_frame.gd
var main
var saved: Saved
var page := "main"
var _usual := {}         # the standard house
var _rows: Array[Callable] = []   # what is on the page: each shows its own again, from the house it is given
var _later: Array[Callable] = []  # the lines that are still to be made (_go_on)...
var _into: VBoxContainer          # ...in here
var _scroll: ScrollContainer
var _shown := ""                  # the page that was made last
var _held: Tween         # a - or + that is held down
var _ran := false        # ...and has begun to count by itself


func setup(frame) -> void:
	m = frame
	main = frame.main
	saved = Saved.new(m, main.host_sets.rules, {"title": "Saved rules", "save": "Save these as...", "window": "Save These Rules", "first": "My rules"})
	m.pages["rules"] = {"title": "House Rules", "crumb": "Rules", "bg": [-16, 4, 2.0, 0.8, 0.8], "lit": "R", "make": _make}
	m.changed.connect(func():
		if not m.has_page("rules"):
			_left())
	m.tree_exiting.connect(_left)


# The next time from the start. (And nothing may hold on to this file when the game closes: the rows and Undo do.)
func _left() -> void:
	page = "main"
	_shown = ""
	_let_go()
	_rows.clear()
	_later.clear()
	saved.fresh()


# Another page of these.
func open(which: String) -> void:
	page = which
	m.redraw()


# main.gd: something in the house has changed. What is on the page says so, where it stands.
func told() -> void:
	var h: Dictionary = main.house_now()
	for r in _rows:
		r.call(h)


# ---------------------------------------------------------------- what there is to set

# Everything a page sets, by the names of host_sets.gd.
static func on_page(which: String) -> Array:
	match which:
		"main": return MAIN.map(func(r): return r[0]) + GameRules.SKILL_IDS
		"room": return ROOM + ["auto_next", "auto_secs", "idle"]
	var out: Array = GameRules.RULES.keys().filter(func(k): return GameRules.RULES[k][0] == which and not k in ROOM)
	return out + (Skills.for_team(TEAMS[which]) if TEAMS.has(which) else GameRules.POWERUP_KINDS if which == "powerups" else [])


func _value(what: String, h: Dictionary):
	return (h["auto_secs"] if h["auto_next"] else 0.0) if what == "next" else main.host_sets.value(what, h)


# What the number of a line is as one sees it, in real units (rule_units.gd), and back.
static func seen(what: String, v):
	return Units.real(what, v) if Units.has(what) else v


static func kept(what: String, v):
	return Units.kept(what, v) if Units.has(what) else v


# [least, most, one step, standard], as one sees them
func reach(what: String) -> Array:
	var usual = _value(what, _usual)
	if what == "next" or HostSets.TIMES.has(what):
		var t: Array = HostSets.TIMES["auto_secs" if what == "next" else what]
		return [t[1], t[2], STEPS[what], usual]
	if Units.has(what):
		return Units.reach(what)
	var r: Array = GameRules.RULES[what]
	return [0, GameRules.CHOICES[what].size() - 1, 1, usual] if GameRules.is_choice(what) else [r[3], r[4], r[5], usual]


# One step from here, along least, least + by, ... up to most. The standard is a stop too, wherever it lies.
static func step(v: float, dir: int, least: float, most: float, by: float, usual: float) -> float:
	var n := (v - least) / by
	var to := clampf(least + by * (floorf(n + 0.001) + 1.0 if dir > 0 else ceilf(n - 0.001) - 1.0), least, most)
	if (usual - v) * dir > 0.001 and (to - usual) * dir > 0.001:
		to = usual
	return snappedf(to, 0.01)


static func show(what: String, v) -> String:
	match what:
		"hide": return "None" if v == 0.0 else HostSets.clock(v)
		"hunt": return HostSets.clock(v)
		"idle": return "Off" if v == 0.0 else "%d min" % (int(v) / 60) if int(v) % 60 == 0 else HostSets.clock(v)
		"next": return "Off" if v == 0.0 else "%d s" % int(v)
		"angels": return "Off" if v == 0 else str(int(v))
	return HostSets._short(what, v)


# Under "Angels at the start": what that comes to (Ted, Jan 1 2027: "Player-Count Angels Demons: 2: 1 1 / 3: 1 2 / 4: 2 2").
static func split(house: Dictionary) -> String:
	var fixed := int(house["rules"]["angels"])
	if fixed > 0:
		return "Always %d now, whatever this says (Teams & rounds)." % fixed
	return "A share of the players. Angels v\u00a0demons: " + ", ".join(range(2, 7).map(func(n):
		var a: int = NetGame.angels_for(n, 0, house["rules"]["angel_share"])
		return "%d\u00a0v\u00a0%d" % [a, n - a])) + "."


func put(what: String, v, keep := true) -> void:
	saved.fresh()
	if what != "next":
		main.host_sets.change_all({what: v}, keep)
	else:
		main.host_sets.change_all({"auto_next": false} if v == 0.0 else {"auto_next": true, "auto_secs": v}, keep)


func _step(what: String, dir: int, keep := true) -> void:
	var r := reach(what)
	var v := float(_value(what, main.house_now()))
	if what == "next" and (v == 0.0 or dir < 0 and v <= r[0]):   # (below the shortest there is Off)
		put(what, r[0] if dir > 0 else 0.0, keep)
	else:
		put(what, kept(what, step(seen(what, v), dir, r[0], r[1], r[2], float(r[3]))), keep)


# The same number? (0.7 and fourteen steps of 0.05 are, though not to the last digit.)
static func same(a, b) -> bool:
	return a == b if a is bool else absf(float(a) - float(b)) < 0.001


# ---------------------------------------------------------------- the page

func _make(ui: Control, _arg) -> void:
	_usual = HostSets.standard()
	_rows.clear()
	_later.clear()
	_let_go()
	var more := 1.0 + maxf(Kit.text - 1.0, 0.0) * 0.35   # (bigger writing: the lists at the sides get a little more room)
	var all := Kit.row(24)
	var list := Kit.col(maxf(23.0 - 22.0 * (Kit.text - 1.0), 8.0))
	for p in PAGES:
		var count := Kit.label("", 26.0, ORANGE, false, true)
		var b := Saved.tab(p[1], open.bind(p[0]), p[0] == page, 29.0, count)
		b.name = "Page_" + p[0]
		list.add_child(b)
		var its := on_page(p[0])
		_rows.append(func(h):   # (how many of them aren't standard)
			var n := its.filter(func(w): return not same(_value(w, h), _value(w, _usual))).size()
			count.text = str(n) if n > 0 else "")
		if p[0] == "main":
			list.add_child(Kit.label("More", 26.0, Kit.DIM))
	var left := Kit.scroll(list, "pages", 26.0)
	left.custom_minimum_size.x = Kit.r(360.0 * more + 26.0)
	all.add_child(left)
	var rows := Kit.col(10)
	_fill(rows)
	# (a hundred lines in one go would be a jerk: what is on the screen first, the rest in the next frames. All of it where one is further down.)
	_into = rows
	_build(_later.size() if _shown == page and is_instance_valid(_scroll) and _scroll.scroll_vertical > 0 else FIRST)
	_shown = page
	_scroll = Kit.scroll(rows, "rules_" + page, 14.0)
	all.add_child(Kit.fill(Kit.panel(_scroll, "panel", Vector2(24, 8))))
	var side := Kit.col(14)
	side.custom_minimum_size.x = Kit.r(372.0 * more)
	saved.make(side)
	side.add_child(Kit.line())
	var says := Kit.label("", 24.0, Kit.DIM, true)
	says.name = "Changed"
	side.add_child(says)
	_rows.append(func(h):
		var n := HostSets.count(HostSets.changes(h))
		says.text = "Everything is standard." if n == 0 else "%d thing%s not standard." % [n, "" if n == 1 else "s"]
		saved.show())
	side.add_child(Saved.tab("This page to standard", page_to_standard))
	side.add_child(Saved.tab("All to standard", all_to_standard))
	all.add_child(Kit.panel(side, "panel", Vector2(24, 24)))
	Saved.place(m, ui, all, 190.0, 86.0)
	told()
	_go_on(rows)


func _build(many: int) -> void:
	var from := _rows.size()
	for i in mini(many, _later.size()):
		_later.pop_front().call()
	var h: Dictionary = main.house_now()
	for i in range(from, _rows.size()):
		_rows[i].call(h)


func _go_on(on: VBoxContainer) -> void:
	while not _later.is_empty():
		await m.get_tree().process_frame
		if not is_instance_valid(on) or _into != on:
			return
		_build(A_FRAME)


# All the lines there now.
func finish() -> void:
	_build(_later.size())


func page_to_standard() -> void:
	var was: Dictionary = main.house_now()
	var to := {}
	for what in on_page(page):
		var v = _value(what, _usual)
		if not same(_value(what, was), v):
			to[what] = v
	if to.is_empty():
		m.say("This page is standard already.")
		return
	main.host_sets.change_all(to)
	_can_go_back(was)
	m.say("This page is standard again.")


# As picking Standard: what was in use, saved or not, comes back with Undo.
func all_to_standard() -> void:
	if HostSets.changes(main.house_now()).is_empty():
		m.say("Everything is standard already.")
		return
	saved.choose(HostSets.STANDARD)
	m.say("Everything is standard again.")


func _can_go_back(was: Dictionary) -> void:
	saved.fresh(func():
		main.use_house(was)
		main._save_settings())
	saved.show()


func _fill(on: VBoxContainer) -> void:
	match page:
		"main":
			for r in MAIN:
				_number(on, r[0], r[1], r[2])
			var b := Kit.btn("", open.bind("skills"))
			b.name = "Set_skills"
			_rows.append(func(h):
				var n: int = GameRules.SKILL_IDS.size() - h["rules"]["skills_off"].size()
				b.text = ("All %d allowed" % n) if h["rules"]["skills_off"].is_empty() else "%d of %d allowed" % [n, GameRules.SKILL_IDS.size()]
				b.add_theme_color_override("font_color", Kit.CREAM if h["rules"]["skills_off"].is_empty() else ORANGE))
			_line(on, "Skills", "Which ones people may pick.", b)
		"room":
			for k in ROOM:
				_rule(on, k)
			_number(on, "next", "The next round starts by itself", "After this long, with %d players or more. Sooner once everybody is ready." % NetGame.NEXT_MIN_PLAYERS)
			_number(on, "idle", "Kick idle angels", "After this long without moving or looking around. Never demons.")
		_:
			if TEAMS.has(page):
				_skills(on, TEAMS[page])
			elif page == "powerups":
				_powerups(on)
			var last := ""
			for k in on_page(page):
				if GameRules.RULES.has(k):
					if GameRules.RULES[k][1] != last:
						last = GameRules.RULES[k][1]
						_later.append(_head.bind(on, last))
					_later.append(_rule.bind(on, k))


func _head(on: VBoxContainer, words: String) -> void:
	var line := Kit.row(18)
	line.add_child(Kit.carved(words, 40.0, Kit.HOT if page in ["demons", "dskills"] else Kit.GOLD))
	if on.get_child_count() > 0:
		var room := MarginContainer.new()
		room.add_theme_constant_override("margin_top", roundi(Kit.r(20)))
		room.add_child(line)
		on.add_child(room)
	else:
		on.add_child(line)
	for id in GameRules.SKILL_IDS:
		if Skills.label(id) == words:
			var off := Kit.label("switched off", 26.0, ORANGE)
			off.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(off)
			_rows.append(func(h): off.visible = not main.host_sets.value(id, h))


# ---------------------------------------------------------------- one line of it

# Its words, and at the right what sets it; with big writing under them, or there is no room for a word.
func _line(on: VBoxContainer, name: String, says: String, what: Control) -> void:
	if Kit.text <= 1.2:
		on.add_child(Kit.setting(name, says, what))
		return
	var all := Kit.setting(name, says, Control.new())
	what.size_flags_horizontal = Control.SIZE_SHRINK_END
	all.add_child(what)
	all.move_child(what, 1)
	on.add_child(all)


# A rule under its own name. ("3 m" and "0.4 s" stay in one piece at the end of a line.)
func _rule(on: VBoxContainer, k: String) -> void:
	if GameRules.is_check(k):
		_check(on, k)
	else:
		_number(on, k, GameRules.RULES[k][2], _number_space.sub(GameRules.RULES[k][8], "$1\u00a0$2", true))

static var _number_space := RegEx.create_from_string("(\\d) (m|s|m/s)\\b")


# - number +, and under a changed one what it is as standard. A click there puts it back.
func _number(on: VBoxContainer, what: String, name: String, says: String) -> void:
	var r := reach(what)
	var s := Kit.stepper("", func(dir): if not _ran: _step(what, dir))
	s.name = "Set_" + what
	var v: Label = s.get_node("Value")
	var standard = _value(what, _usual)
	var usual := _put_back(what, standard)
	var mid := Kit.col(0)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	s.remove_child(v)
	mid.add_child(v)
	mid.add_child(usual)
	s.add_child(mid)
	s.move_child(mid, 1)
	# (as high and as wide as it ever gets: nothing moves while one clicks)
	v.text = "0"
	var wide := maxf(Kit.r(176), usual.get_combined_minimum_size().x)
	for end in [r[0], r[1]]:
		if Units.has(what):
			wide = maxf(wide, v.get_theme_font("font").get_string_size(show(what, kept(what, end)), HORIZONTAL_ALIGNMENT_LEFT, -1, v.get_theme_font_size("font_size")).x + Kit.r(12))
	if GameRules.RULES.has(what) and GameRules.is_choice(what):
		for c in GameRules.CHOICES.values().reduce(func(all, some): return all + some, []):   # (all of them alike, so they stand in a line)
			wide = maxf(wide, v.get_theme_font("font").get_string_size(c[1], HORIZONTAL_ALIGNMENT_LEFT, -1, v.get_theme_font_size("font_size")).x + Kit.r(20))
	mid.custom_minimum_size.x = ceilf(wide)
	mid.ready.connect(func(): mid.custom_minimum_size.y = v.get_combined_minimum_size().y + usual.get_combined_minimum_size().y)   # (not known before)
	var least := 0.0 if what == "next" else float(r[0])
	var ends := {-1: s.get_node("Less"), 1: s.get_node("More")}
	for dir in ends:
		ends[dir].button_down.connect(_hold.bind(ends[dir], what, dir))
		ends[dir].button_up.connect(_let_go)
	var was := [null]
	_rows.append(func(h):
		var now = _value(what, h)
		if was[0] != null and same(now, was[0]):
			return
		was[0] = now
		v.text = show(what, now)
		v.add_theme_color_override("font_color", Kit.CREAM if same(now, standard) else ORANGE)
		usual.visible = not same(now, standard)
		ends[-1].disabled = seen(what, now) <= least + 0.001
		ends[1].disabled = seen(what, now) >= r[1] - 0.001)
	_line(on, name, says if what != "angel_share" else "-", s)
	if what == "angel_share":   # (its words go with it)
		var words: Label = on.get_child(-1).find_children("", "Label", true, false).filter(func(l): return l.text == "-")[0]
		_rows.append(func(h): words.text = split(h))


func _check(on: VBoxContainer, what: String) -> void:
	var r: Array = GameRules.RULES[what]
	var line := Kit.row(18)
	line.name = "Set_" + what
	var usual := _put_back(what, _value(what, _usual))
	usual.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(usual)
	var s := Kit.switch(_value(what, _usual), func(to): put(what, to))
	s.name = "Switch"
	line.add_child(s)
	_rows.append(func(h):
		var now: bool = _value(what, h)
		usual.visible = now != _value(what, _usual)
		if s.button_pressed != now:
			s.set_pressed_no_signal(now)
			s.queue_redraw())
	_line(on, r[2], r[8], line)


# "standard 40 s", small, to click.
func _put_back(what: String, usual) -> Button:
	var b := Button.new()
	b.name = "Usual"
	b.text = "standard " + show(what, usual).to_lower()
	b.tooltip_text = "Put it back"
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(put.bind(what, usual))
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(s, _none)
	b.add_theme_font_override("font", Kit.TitleArt.font(Kit.TitleArt.UI_FONT_LIGHT_PATH))
	b.add_theme_font_size_override("font_size", Kit.f(23.0))
	b.add_theme_color_override("font_color", Kit.DIM)
	for c in ["font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Kit.GOLD)
	return b

static var _none := StyleBoxEmpty.new()


# ---------- held down, it goes on by itself; it is written down when it is let go ----------

func _hold(b: Button, what: String, dir: int) -> void:
	_let_go()
	_held = b.create_tween()
	_held.tween_interval(0.45)
	_held.tween_callback(func():
		_ran = true
		_held = b.create_tween().set_loops()
		_held.tween_callback(func():
			if b.disabled:   # (the end)
				_let_go()
			else:
				_step(what, dir, false))
		_held.tween_interval(0.08))


func _let_go() -> void:
	if _held != null:
		_held.kill()
		_held = null
	if _ran:
		_ran = false
		main._save_settings()


# ---------- which ones there are at all ----------

func _skills(on: VBoxContainer, team: String) -> void:
	var g := Kit.grid(8 if Kit.text <= 1.2 else 4, Vector2(10, 14))
	var off := Kit.label("", 26.0, ORANGE, true)
	var ids: Array = Skills.for_team(team)
	for id in ids:
		var b := Kit.Btn.new()
		b.name = "Set_" + id
		b.small = true
		b.tooltip_text = Skills.label(id)
		b.custom_minimum_size = Vector2(Kit.r(76), Kit.r(76))
		for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			b.add_theme_stylebox_override(s, _none)
		var p := Kit.picture(SkillPictures.of(main, id, Kit.on_screen(76.0)), Vector2(76, 76))
		b.add_child(p)
		b.pressed.connect(func(): put(id, not main.host_sets.value(id)))
		_rows.append(func(h): p.modulate = Color.WHITE if main.host_sets.value(id, h) else Color(0.3, 0.28, 0.33))
		g.add_child(b)
	on.add_child(Kit.setting("Skills allowed", "Click a skill to switch it off for everybody.", Control.new()))
	on.add_child(g)
	on.add_child(off)
	_rows.append(func(h):
		var gone := ids.filter(func(id): return not main.host_sets.value(id, h))
		off.visible = not gone.is_empty()
		off.text = "Switched off: " + ", ".join(gone.map(Skills.label)))


func _powerups(on: VBoxContainer) -> void:
	on.add_child(Kit.setting("Which ones turn up", "Click one to leave it out.", Control.new()))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", roundi(Kit.r(16)))
	chips.add_theme_constant_override("v_separation", roundi(Kit.r(30)))
	for k in GameRules.POWERUP_KINDS:
		var b := Kit.btn(PowerUps.LABELS[k], func(): put(k, not main.host_sets.value(k)), "mix", false, "For the %s." % ("angels" if k in PowerUps.ANGEL_KINDS else "demons"))
		b.name = "Set_" + k
		_rows.append(func(h):
			var now: bool = main.host_sets.value(k, h)
			if now != b.chosen:
				Kit.dress(b, "on" if now else "mix", 11.0, Vector2(18, 9))
				b.choose(now))
		chips.add_child(b)
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_top", roundi(Kit.r(22)))
	room.add_theme_constant_override("margin_bottom", roundi(Kit.r(10)))
	room.add_child(chips)
	on.add_child(room)
