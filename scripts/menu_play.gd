# The main menu and the way into a game (Dec 28): Play, Join, Create and its three doors, Quit; and for now Information, your name plate's
# page and the rules, in plain form. menu_frame.gd says how a page is made.
extends RefCounted

const Kit = preload("res://scripts/menu_kit.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const NetGame = preload("res://scripts/net_game.gd")
const MapData = preload("res://scripts/map_data.gd")
const MapVote = preload("res://scripts/map_vote.gd")
const SteamApi = preload("res://scripts/steam_api.gd")
const VoucherPanel = preload("res://scripts/voucher_panel.gd")

var m           # menu_frame.gd
var main


func setup(frame) -> void:
	m = frame
	main = frame.main
	var p: Dictionary = m.pages
	p["main"] = {"crumb": "Main menu", "bg": [0, 0, 1.0], "shade": "main", "bare": true, "make": _main, "out": func(_i): m.go("quit")}
	p["play"] = {"title": "Play a Game", "crumb": "Play", "bg": [0, 1.5, 1.04], "shade": "doors", "make": _play}
	p["join"] = {"title": "Join a Game", "crumb": "Join", "bg": [8, 2, 1.3, 0.4, 0.95], "lit": "L", "make": _join}
	p["create"] = {"title": "Create a Game", "crumb": "Create", "bg": [-8, 2, 1.3, 0.4, 0.95], "make": _create}
	p["custom"] = {"title": "Your Custom Server", "crumb": "Custom server", "bg": [-16, 4, 1.8, 0.6, 0.9], "lit": "R", "make": _custom}
	p["practice"] = {"title": "Practice Alone", "crumb": "Practice", "bg": [0, 1.5, 1.04], "shade": "doors", "make": _practice}
	p["creative"] = {"title": "Your Creative Session", "crumb": "Creative session", "bg": [16, 4, 1.8, 0.6, 0.9], "lit": "L", "make": _creative}
	p["quit"] = {"title": "Leaving Already?", "crumb": "Quit", "bg": [0, 1.5, 1.04], "shade": "doors", "make": _quit}
	p["info"] = {"title": "Information", "crumb": "Information", "bg": [-10, 3, 1.4, 0.5, 0.95], "lit": "LR", "make": _info}
	p["me"] = {"title": "Quests & Rewards", "crumb": "Quests & rewards", "bg": [0, 3, 1.5, 0.8, 0.8], "lit": "LR", "make": _me}
	p["rules"] = {"title": "House Rules", "crumb": "Rules", "bg": [-16, 4, 2.0, 0.8, 0.8], "lit": "R", "make": _rules}
	p["maps"] = {"title": "Maps", "open": func(_how): main.open_maps()}   # ("rot": what is in the rotation, "next": the one to play)


# ---------------------------------------------------------------- the main menu

func _main(ui: Control, _arg) -> void:
	var version := Kit.link("", _version)
	version.name = "Version"
	m.put(ui, version, m._edge(), 26, 10, 64)
	var gold := [false]
	m.live.append(func():
		var news: bool = main.updater != null and main.updater.state != "idle"   # (a newer version is out: gold)
		var words: String = "Version " + main.game_version if not news else "Update ready" if main.updater.state == "available" else main.updater.button_text
		if words != version.text or news != gold[0]:
			gold[0] = news
			version.text = words
			Kit.dress(version, "go" if news else "dark", 12.0, Vector2(18, 12))
			version.reset_size())
	if main.report_offered:
		# The last game ended by itself: one quiet line, never a pop-up. Gone once it was clicked, or something was played.
		m.put(ui, Kit.link("The game closed unexpectedly last time. Save a report?", func():
			main.report_offered = false
			main.open_report(), 24.0), m._edge(), 104, 10, 46)
	m.wings(ui, [["Wardrobe", "Dress your angel and your demon", main._open_wardrobe], ["Inventory", "Everything you own, and how many", _inventory]],
			[["Information", "Tutorials, map, lore", m.go.bind("info")], ["Settings & Controls", "Picture, sound, text, keys", main.open_settings]], 90.0)
	var play := Kit.big("Play a Game", "", m.go.bind("play"), "go", 86.0, true)
	play.set_meta("lit", "LR")
	m.put(ui, play, 0, m.high() - 343.0, 520, 170)
	play.position.x = (Kit.r(m.wide()) - play.size.x) * 0.5
	for l in [["New here? Learn it in two minutes", main.open_tutorial, 158.0], ["Quit", m.go.bind("quit"), 91.0]]:
		var b := Kit.link(l[0], l[1])
		m.put(ui, b, 0, m.high() - l[2], 10, 50)
		b.reset_size()
		b.position.x = (Kit.r(m.wide()) - b.size.x) * 0.5


func _version() -> void:
	m.window("Version " + main.game_version, func(box: VBoxContainer):
		var u = main.updater
		var l := Kit.label("You have the newest version." if u.state == "idle" else u.note if u.note != "" else "A newer version is ready.", 28.0, Kit.CREAM, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
		var line := Kit.row(34)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		if u.state != "idle":
			var b := Kit.btn(u.button_text, u.install, "go")
			b.disabled = u.state in ["downloading", "restarting"]
			line.add_child(b)
		line.add_child(Kit.btn("Later" if u.state in ["available", "failed"] else "Done", m.shut))
		box.add_child(line))
	m.windows[-1]["id"] = "version"


# updater.gd has news.
func update_told() -> void:
	m.refresh()
	if not m.windows.is_empty() and m.windows[-1].get("id") == "version":
		m.again()


func _inventory() -> void:
	VoucherPanel.open_panel(m._page, Callable(), "owned")


# ---------------------------------------------------------------- play, join, create

func _play(ui: Control, _arg) -> void:
	m.halves(ui, ["Join a Game", "Walk into somebody's room", m.go.bind("join")], ["Create a Game", "Your room, your rules", m.go.bind("create")])


func _join(ui: Control, _arg) -> void:
	var codes_only: bool = SteamApi.is_build()
	var box := Kit.col(24)
	var says := Kit.label("Got a room code?", 34.0, Kit.CREAM, false, true)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(says)
	var typed := Kit.field(main.join_address, "KX4PZ", func(_t): main._on_join_pressed(), func(t): main.join_address = t, 60.0)
	typed.name = "Code"
	typed.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(typed)
	var port := Kit.setting("Port", "Only for an address. The host sees it in the lobby.", Kit.field(str(main.join_port), str(NetGame.DEFAULT_PORT), func(_t): main._on_join_pressed(), func(t): main.join_port = t))
	port.find_children("*", "LineEdit", true, false)[0].name = "Port"
	port.find_children("*", "LineEdit", true, false)[0].custom_minimum_size.x = Kit.r(200)
	box.add_child(port)
	var hint := Kit.label("Five letters and numbers. Whoever hosts has them at the top of the lobby, and can copy them for you."
			+ ("" if codes_only else "\nAn address works too, for a room without a code."), 26.0, Kit.DIM, true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.custom_minimum_size.x = Kit.r(870)   # (how many lines it takes is known at once)
	box.add_child(hint)
	var p := Kit.panel(box, "panel", Vector2(60, 44))
	m.put(ui, p, m.wide() * 0.5 - 500.0, 280, 1000, 100)
	var go := Kit.big("Join", "", main._on_join_pressed, "go", 64.0, true)
	m.put(ui, go, m.wide() * 0.5 - 230.0, 0, 460, 130)
	var under := func(): go.position.y = p.position.y + p.size.y + Kit.r(52)
	p.resized.connect(under)
	under.call()
	# (words that wrap ask for a tall box before they know how wide they are; it stays that tall by itself)
	p.minimum_size_changed.connect(func(): p.size = Vector2(Kit.r(1000), 0.0))
	m.live.append(func():
		port.visible = not codes_only and main.join_address.strip_edges() != "" and main.RelayProtocol.normalize_code(main.join_address.strip_edges()) == "")
	typed.grab_focus.call_deferred()
	typed.select_all.call_deferred()


func _create(ui: Control, _arg) -> void:
	doors(ui, [["hv", "battleground", "Creative Session", "Build a map, alone or together", m.go.bind("creative")],
			["&", "playground", "Practice Alone", "Nobody else, just you and a map", m.go.bind("practice")],
			["hl", "no_refunds", "Custom Server", "Your maps, your rules, your guests", m.go.bind("custom")]], 290.0)


# [kind, the map whose picture it shows, name, says, what it does]
func doors(ui: Control, of: Array, top: float, size := 560.0) -> void:
	var gap := 50.0
	var x: float = (m.wide() - of.size() * size - (of.size() - 1) * gap) * 0.5
	for d in of:
		var b := Kit.door(d[0], null, d[2], d[3], d[4], size)
		m.put(ui, b, x, top, size, size * 0.8 + 110.0)
		show_picture(b.get_meta("seen") if b.has_meta("seen") else null, d[1])
		x += size + gap


# A map's picture (its id in realm_data.gd, or its file), or another of assets/realms, onto `on` once it is read.
static var _seen := {}

static func show_picture(on: TextureRect, which: String, name := "") -> void:
	if on == null or Kit.plain:
		return
	var pic := which
	if which.contains("/") or which == "":
		pic = str(load("res://scripts/realm_data.gd").card(which, name)["pic"])
	elif which != "world":
		pic = "cards/%s_1" % which
	on.set_meta("wants", pic)
	if pic == "":
		on.texture = null
	elif _seen.has(pic):
		on.texture = _seen[pic]
	else:
		var keep: WeakRef = weakref(on)
		preload("res://scripts/bg_tasks.gd").add(func():
			var made := {}
			load("res://scripts/realm_art.gd").Shelf._read(pic, 640, made, Mutex.new())
			(func():
				if made[pic][0] != null:
					made[pic][0].generate_mipmaps()
					_seen[pic] = ImageTexture.create_from_image(made[pic][0])
					var there = keep.get_ref()
					if there != null and there.get_meta("wants") == pic:
						there.texture = _seen[pic]).call_deferred(), "menu picture")


# ---------------------------------------------------------------- a room of one's own

func _custom(ui: Control, _arg) -> void:
	var rows := Kit.col(10)
	_password(rows)
	rows.add_child(Kit.setting("Maps", "First up: %s. %s" % [main.chosen_map_name(), NEXT_SAYS[main.next_map_how]], Kit.btn("Choose the maps", m.go.bind("maps", "rot"))))
	rows.add_child(Kit.setting("House rules", rules_in_short(), Kit.btn("Change the rules", m.go.bind("rules"))))
	var p := Kit.panel(rows, "panel", Vector2(40, 22))
	var all := Kit.col(46)
	all.add_child(p)
	var line := Kit.row(40)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var by := Kit.btn("Connection", _connection)
	by.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	by.custom_minimum_size.x = Kit.r(200)
	by.visible = not SteamApi.is_build()   # (over Steam nobody sees anybody's address: there is only the one way)
	line.add_child(by)
	var go := Kit.big("Open the gates", "", open_the_gates, "go", 64.0, true)
	go.custom_minimum_size = Vector2(Kit.r(600), Kit.r(130))
	line.add_child(go)
	var same := Control.new()
	same.custom_minimum_size.x = Kit.r(200)
	same.visible = by.visible
	line.add_child(same)
	all.add_child(line)
	m.body(ui, Kit.scroll(all, "custom", 10.0))


const NEXT_SAYS := ["Then you pick the next one.", "Then everybody votes.", "Then a surprise each time."]   # (as MapVote.PICK, VOTE, SURPRISE)


static func clock(secs: float) -> String:
	return "%d:%02d" % [int(secs) / 60, int(secs) % 60]


# Password on or off, and what it is: main.room_password, which is saved ("": there is none). The same one for every room we open.
var _locked := false     # switched on, and maybe nothing typed yet
var _last_word := ""     # what it was before it was switched off (not kept anywhere)

func _password(rows: Control) -> void:
	var on: bool = _locked or has_password()
	rows.add_child(Kit.setting("Password", "Whoever comes in has to know it." if on else "Off: whoever has the room code walks right in.", Kit.switch(on, func(to):
		_locked = to
		if not to:
			_last_word = main.room_password
		main.room_password = _last_word if to else ""
		main._save_settings()
		m.redraw())))
	if not on:
		return
	var word := Kit.field(main.room_password, "Type a password", Callable(), func(t):
		_locked = true
		main.room_password = t
		main._save_settings())
	word.name = "Password"
	word.max_length = NetGame.WORD_LONG
	word.custom_minimum_size.x = Kit.r(520)
	rows.add_child(Kit.setting("The password", "Tell it to the others yourself. Capitals count.", word))


func has_password() -> bool:
	return NetGame.clean_word(main.room_password) != ""


# Switched on with nothing in it: better said now than an open room nobody meant to open.
func _word_missing() -> bool:
	if not _locked or has_password():
		return false
	m.say("Type a password first, or switch it off.")
	var word: LineEdit = m.find_child("Password", true, false)
	if word != null:
		word.grab_focus()
	return true


func rules_in_short() -> String:
	var now: String = GameRules.summary(main.active_rules())
	return "Hide %s, hunt %s. %s" % [clock(main.hide_secs), clock(main.hunt_secs), now]


func open_the_gates() -> void:
	if _word_missing():
		return
	if main.host_direct and not SteamApi.is_build():
		main._when_map_ready(main._on_host_pressed)
	else:
		main._when_map_ready(main._on_host_relay_pressed)


func _connection() -> void:
	m.window("Connection", func(box: VBoxContainer):
		box.add_child(Kit.setting("Through the relay", "Works everywhere, nothing to set up. The room gets a code." if not main.host_direct
				else "Off: friends join with your address. Same house, or a port forwarded on your router.", Kit.switch(not main.host_direct, func(on):
			main.host_direct = not on
			main._save_settings()
			m.again())))
		if main.host_direct:
			var port := Kit.field(str(main.join_port), str(NetGame.DEFAULT_PORT), Callable(), func(t): main.join_port = t)
			port.name = "Port"
			port.custom_minimum_size.x = Kit.r(200)
			box.add_child(Kit.setting("Port", "", port))
		box.add_child(m.answers([["Done"]])), 1000.0)


# ---------------------------------------------------------------- practice

func _practice(ui: Control, _arg) -> void:
	m.halves(ui, ["As an Angel", "Hunt %s pretend demons" % ["no", "one", "two", "three", "four"][main.BOT_COUNT], practice.bind("angel")], ["As a Demon", "A sandbox: be anything", practice.bind("demon")])
	var b := map_button(m.go.bind("maps", "next"))
	m.put(ui, b, m.wide() * 0.5 - 210.0, m.high() - 90.0 - 62.0 - 236.0, 420, 236)
	var l := Kit.link("Click the map for another one", m.go.bind("maps", "next"))
	m.put(ui, l, 0, m.high() - 136.0, 10, 46)
	l.reset_size()
	l.position.x = (Kit.r(m.wide()) - l.size.x) * 0.5


func practice(as_: String) -> void:
	main.role = as_
	main._when_map_ready(main.start_practice)


# The map one is on, or about to be: its picture and name.
func map_button(act: Callable, letters := 32.0) -> Button:
	var b := Kit.Btn.new()
	b.name = "Map"
	b.pressed.connect(act)
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(s, Kit.box("panel", 18.0, Vector2.ZERO, 1.3 if s == "hover" else 1.0))
	var pic := Kit.photo(null, 16.0)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, maxi(roundi(Kit.r(3)), 1))
	b.add_child(pic)
	var dark := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0.04, 0.024, 0.06, 0.0))
	g.gradient.set_color(1, Color(0.04, 0.024, 0.06, 0.94))
	g.fill_from = Vector2(0, 0.35)
	g.fill_to = Vector2(0, 1)
	dark.texture = g
	dark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.add_child(dark)
	var words := Kit.col(0)
	words.name = "Words"
	words.alignment = BoxContainer.ALIGNMENT_END
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, roundi(Kit.r(16)))
	b.add_child(words)
	var called := Kit.label("", letters, Kit.CREAM, false, true)
	called.name = "Called"
	called.clip_text = true
	called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(called)
	b.set_meta("words", called)
	var was := [""]
	m.live.append(func():
		var n: String = main.chosen_map_name()
		if n != was[0]:
			was[0] = n
			called.text = n
			show_picture(pic.get_node("Seen"), main._shown_map(), n))
	return b


# ---------------------------------------------------------------- creative

var _build := ""          # "on" (carry on), "new", "mine", "official"
var _build_from := {}     # the map to start from ("mine", "official"): an entry of MapData.list_maps
var visitors := false

func _creative(ui: Control, _arg) -> void:
	var going: Dictionary = main._editor_map
	if _build == "" or _build == "on" and going.is_empty():
		_build = "on" if not going.is_empty() else "new"
	var of := [["new", "A new map"], ["mine", "One of mine"], ["official", "Start from an official map"]]
	if not going.is_empty():
		of.push_front(["on", "Carry on"])
	var rows := Kit.col(10)
	rows.add_child(Kit.setting("What to build", {"on": "\"%s\", as you left it." % going.get("name", ""), "new": "An empty one.", "mine": "A map you made, or one in your shared folder.",
			"official": "Saving makes a copy of your own."}[_build], Kit.choice(of, _build, func(v):
		_build = v
		_build_from = {}
		m.redraw())))
	if _build in ["mine", "official"]:
		rows.add_child(Kit.setting("Which one", "", Kit.btn(_build_from.get("name", "Pick a map"), _pick_build)))
	rows.add_child(Kit.setting("Visitors", "On: a room opens, and friends come in with its code." if visitors else "Off: you build alone.", Kit.switch(visitors, func(on):
		visitors = on
		m.redraw())))
	if visitors:
		rows.add_child(Kit.setting("Visitors may build", "Everybody who comes in can place and move things." if main.guests_build else "Off: they look around until you let them build, one by one.", Kit.switch(main.guests_build, func(on):
			main.guests_build = on
			main._save_settings()
			m.redraw())))
		_password(rows)
	var all := Kit.col(50)
	all.add_child(Kit.panel(rows, "panel", Vector2(40, 22)))
	var line := Kit.row(0)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var go := Kit.big("Start building", "", start_building, "go", 64.0, true)
	go.custom_minimum_size = Vector2(Kit.r(600), Kit.r(130))
	line.add_child(go)
	all.add_child(line)
	m.body(ui, Kit.scroll(all, "creative", 10.0))


func _pick_build() -> void:
	var of: Array = MapData.list_maps().filter(func(e): return e["built_in"] == (_build == "official"))
	if of.is_empty():
		m.ask("Nothing Yet", "You haven't made a map so far. Start with a new one.", [["All right"]])
		return
	m.window("Which One?", func(box: VBoxContainer):
		var g := Kit.grid(3, Vector2(18, 24))
		for e in of:
			var b := Kit.btn(e["name"] + ("  (open: %s)" % e["open_by"] if str(e.get("open_by", "")) != "" else ""), func():
				_build_from = e
				m.shut()
				m.redraw(), "mix", _build_from.get("path") == e["path"])
			b.clip_text = true
			b.custom_minimum_size.x = Kit.r(400)
			g.add_child(b)
		box.add_child(g), 1300.0)


func start_building() -> void:
	if visitors and _word_missing():
		return
	if _build in ["mine", "official"] and _build_from.is_empty():
		_pick_build()
		return
	var left: Dictionary = main._editor_map
	if _build != "on" and left.get("_dirty", false):
		m.ask("Something isn't saved", "\"%s\" still has changes that aren't saved. Starting on another map throws them away." % left.get("name", "?"),
				[["Go back"], ["Throw them away", _really_build, "hl"]])
		return
	_really_build()


func _really_build() -> void:
	main.build_a_map("" if _build == "on" else "new" if _build == "new" else str(_build_from["path"]), visitors)
	_build = ""


# ---------------------------------------------------------------- the rest

func _quit(ui: Control, _arg) -> void:
	m.halves(ui, ["Stay", "One more round", m.back], ["Quit", "The demons will wait", main.close_game])


func _info(ui: Control, _arg) -> void:
	doors(ui, [["hv", "choir", "Tutorials", "Every skill, a few seconds each", main.open_tutorial],
			["&", "world", "Map", "The three lands and everything on them", main.open_maps],
			["hl", "undercroft", "Lore", "A book by an angel and her inkwell", main.open_lore]], 290.0)


# (for now: today's list of quests, and the name one goes by)
func _me(ui: Control, _arg) -> void:
	var quests: Control = load("res://scripts/quest_panel.gd").new()
	if m.base == "main":
		quests.more.append(Kit.line())
		var name_ := Kit.field(main.my_name, "Your name", Callable(), func(t):
			main.my_name = t
			main._save_settings())
		name_.name = "MyName"
		name_.editable = not main.name_is_steams
		name_.max_length = 24
		quests.more.append(Kit.label("Your name", 28.0, Kit.CREAM, false, true))
		quests.more.append(name_)
		quests.more.append(Kit.label("It comes from Steam." if main.name_is_steams else "What the others see.", 24.0, Kit.DIM))
	var panel := load("res://scripts/voucher_panel.gd")
	quests.more.append(Kit.btn("Redeem a code", func(): panel.open_panel(quests, Callable(), "code")))
	quests.more.append(Kit.btn("Your inventory", func(): panel.open_panel(quests, Callable(), "owned"), "mix", false, panel.OWNED_TIP))
	m.body(ui, quests, 200.0, 80.0, 1800.0)


# (for now: what the lobby had; every other rule is in today's editor)
func _rules(ui: Control, _arg) -> void:
	var rows := Kit.col(10)
	var times := func(of: Array, none: String) -> Array: return of.map(func(s): return [s, none if s == 0.0 else clock(s)])
	rows.add_child(Kit.setting("Hiding time", "How long the demons have before the angels come.", Kit.choice(times.call(main.HIDE_CHOICES, "None"), main.hide_secs, func(v): _rule("hide_secs", v))))
	rows.add_child(Kit.setting("Hunting time", "", Kit.choice(times.call(main.HUNT_CHOICES, "None"), main.hunt_secs, func(v): _rule("hunt_secs", v))))
	rows.add_child(Kit.setting("Kick idle angels", "Angels who don't move or look around for this long. Never demons.", Kit.choice(times.call(main.IDLE_CHOICES, "Off"), main.idle_secs, func(v): _rule("idle_secs", v))))
	rows.add_child(Kit.setting("The next round starts by itself", "With %d players or more, or as soon as everybody is ready." % NetGame.NEXT_MIN_PLAYERS, Kit.switch(main.auto_next, func(on): _rule("auto_next", on))))
	if main.auto_next:
		rows.add_child(Kit.setting("...after", "", Kit.stepper("%d s" % main.auto_secs, func(d): _rule("auto_secs", clampi(main.auto_secs + d * 5, NetGame.NEXT_SECS_MIN, NetGame.NEXT_SECS_MAX)), main.auto_secs != NetGame.NEXT_SECS)))
	rows.add_child(Kit.setting("The next map", "What everybody plays after a round. A vote needs %d players and the countdown above." % NetGame.NEXT_MIN_PLAYERS,
			Kit.choice([[MapVote.PICK, "I pick"], [MapVote.VOTE, "Everybody votes"], [MapVote.SURPRISE, "A surprise"]], main.next_map_how, func(v): _rule("next_map_how", v))))
	rows.add_child(Kit.setting("All the other rules", GameRules.summary(main.active_rules()), Kit.choice([[false, "Standard"], [true, "My own"]], main.rules_use_custom, func(v): _rule("rules_use_custom", v))))
	rows.add_child(Kit.setting("My own rules", "Gravity, weather, every skill's numbers, which power-ups turn up.", Kit.btn("Edit them", main._open_rules)))
	m.body(ui, Kit.scroll(Kit.panel(rows, "panel", Vector2(40, 22)), "rules", 10.0))


func _rule(what: String, v) -> void:
	var time: String = {"hide_secs": "hide", "hunt_secs": "hunt", "idle_secs": "idle", "auto_next": "auto_next", "auto_secs": "auto_secs"}.get(what, "")
	if time != "":
		main.host_sets.change(time, v)
		return
	main.set(what, v)
	main.host_settings_changed()
	m.redraw()
