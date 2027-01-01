# The lobby and the paused menu (Dec 28). The lobby: what you'd be as an angel at the left, as a demon at the right (a finished outfit and
# two skills each: dressing up is the Wardrobe's, in the main menu), and in the middle the room: its code, the map, who is here and
# ready, the chat, and the big button. Everything that changes while one looks changes in place (menus.live).
# menu_frame.gd says how a page is made; the Players page is players_panel.gd's.
extends RefCounted

const Kit = preload("res://scripts/menu_kit.gd")
const Skills = preload("res://scripts/skills.gd")
const SkillPictures = preload("res://scripts/skill_pictures.gd")
const Characters = preload("res://scripts/characters.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const LookBackups = preload("res://scripts/look_backups.gd")
const WardrobeTiers = preload("res://scripts/wardrobe_tiers.gd")
const Keybinds = preload("res://scripts/keybinds.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const MapName = preload("res://scripts/hud_map_name.gd")

const TICK := "\u2713"

var m           # menu_frame.gd
var main
var _figures := {}    # team -> Wardrobe.Preview, kept while the lobby is up (a page made again keeps its bodies)
var _log: RichTextLabel
var _logged := 0      # how many of main.lobby_log are in it


func setup(frame) -> void:
	m = frame
	main = frame.main
	m.pages["lobby"] = {"title": _room_name, "crumb": "Lobby", "bg": [0, 2, 1.15, 0.5, 0.95], "text": 1.25, "make": _lobby, "esc": func(): return "Never mind" if main.joining != "" else "Leave", "out": leave}
	m.pages["esc"] = {"title": "Halos & Horns", "sub": _esc_says, "crumb": "Menu", "make": _esc, "esc": "Return to the game", "out": func(_i): main.close_pause()}
	m.changed.connect(func():
		if m.base != "lobby":
			_drop_figures())
	main.password_wanted.connect(ask_password)
	main.house_changed.connect(func():   # (a skill may be off here now)
		if m.at("lobby"):
			m.redraw())


func _room_name() -> String:
	if main.joining != "":
		return "Knocking..."
	var host: String = main.my_lobby_name() if main.net != null and main.net.is_host else ""
	for row in main.scoreboard_rows:
		if row[6]:
			host = row[0]
	if host == "" and main.net != null and main.net.is_host:
		host = main.my_name
	return "The Lobby" if host == "" else "%s room" % (host + ("'" if host.ends_with("s") else "'s"))


# Out of the room: to the page `i` of the way here (-1: the one before the lobby).
func leave(i: int) -> void:
	var before: Array = m.stack.slice(0, m.floor_at)
	var to: Array = before.slice(0, i + 1) if i >= 0 else before
	var go := func(): main._show_menu("", to)
	if main.joining != "":
		go.call()
	elif main.net != null and main.net.is_host and main.lobby_names.size() < 2:
		m.ask("Close your room?", "Nobody else is in it yet.", [["Stay", Callable(), "hv"], ["Close it", go, "hl"]])
	elif main.net != null and main.net.is_host:
		m.ask("Close your room?", "You are the host, so the others go back to their menu too.", [["Stay", Callable(), "hv"], ["Close it", go, "hl"]])
	else:
		m.ask("Leave this room?", "You can come back with the same code." if main._room_code != "" else "You can come back the same way.", [["Stay", Callable(), "hv"], ["Leave", go, "hl"]])


# ---------------------------------------------------------------- the lobby

func _lobby(ui: Control, _arg) -> void:
	if main.joining != "":
		_joining(ui)
		return
	var hosting: bool = main.net != null and main.net.is_host
	var w := minf(m.wide() - 120.0, 2040.0)
	var x: float = (m.wide() - w) * 0.5
	var tall: float = m.high() - 186.0 - 84.0
	m.put(ui, _side("angel"), x, 186, 460, tall)
	m.put(ui, _side("demon"), x + w - 460.0, 186, 460, tall)
	var mid := Kit.col(16)
	m.put(ui, mid, x + 484.0, 186, w - 968.0, tall)
	mid.add_child(_first_line())
	var play = main.menu_pages["play"]
	var map: Button = play.map_button(main.open_maps, 44.0)
	map.custom_minimum_size.y = Kit.r(210.0 - 240.0 * clampf(Kit.text - 1.0, 0.0, 0.25))   # (larger text: the picture makes room)
	map.tooltip_text = "All the maps" if not hosting else "Pick another map"
	map.get_node("Words/Called").add_theme_font_override("font", Kit.TitleArt.logo_font())
	var facts := Kit.label("", 26.0)
	facts.name = "Facts"
	facts.clip_text = true
	facts.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var by := Kit.label("", 24.0)   # (who made the map, and who saved it: not for the game's own)
	by.name = "By"
	by.clip_text = true
	by.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	map.get_node("Words").add_child(by)
	map.get_node("Words").add_child(facts)
	var name_size := [Kit.f(44.0), Kit.f(36.0) if Kit.text > 1.15 else Kit.f(44.0)]   # (larger text: three lines have to stand on the smaller picture)
	m.live.append(func():
		var made := "" if main.map_pending() else MapName.credits(str(main.map_data.get("author", "")), str(main.map_data.get("saved_by", "")))
		if made != by.text or by.visible != (made != ""):
			by.text = made
			by.visible = made != ""
			map.get_node("Words/Called").add_theme_font_size_override("font_size", name_size[int(by.visible)])
		facts.text = _facts())
	mid.add_child(map)
	var line := Kit.row(12)
	var under := [["Next map", main.open_maps.bind("next")], ["Rotation", m.go.bind("maps", "rot")], ["House rules", m.go.bind("rules")]] if hosting else [["What's different here?", _different]]
	if main.can_build_on():
		under.push_front(["Back to building", main.back_to_building])
	var words := 0.0
	for b in under:
		var its := Kit.btn(b[0], b[1])
		words += its.get_theme_font("font").get_string_size(its.text, HORIZONTAL_ALIGNMENT_LEFT, -1, its.get_theme_font_size("font_size")).x
		line.add_child(Kit.fill(its))
	var room := Kit.r(w - 968.0 - 12.0 * (under.size() - 1) - 38.0 * under.size())
	if words > room:   # (big writing: all of them a little smaller)
		for its in line.get_children():
			its.add_theme_font_size_override("font_size", floori(its.get_theme_font_size("font_size") * room / words))
	mid.add_child(line)
	mid.add_child(Kit.tall(_people()))
	mid.add_child(_big_button())


# The room's code (or the addresses, for a room without one), the players, the settings.
func _first_line() -> Control:
	var line := Kit.row(12)
	var code := Kit.btn("", func():
		if main._room_code != "":
			DisplayServer.clipboard_set(main._room_code)
			m.say("Room code copied. Send it to a friend.")
		else:
			m.ask("How Friends Get In", ways_in(), [["Done"]]))
	code.name = "Code"
	code.add_theme_color_override("font_color", Kit.GOLD)
	line.add_child(code)
	var gap := Control.new()
	line.add_child(Kit.fill(gap))
	m.live.append(func():
		var hosting: bool = main.net != null and main.net.is_host
		var opening: bool = main._room_code == "" and hosting and main.net.room_on() != ""
		code.text = "%s   Copy" % main._room_code if main._room_code != "" else "Opening a room..." if opening else "How do friends get in?"
		code.disabled = opening
		code.visible = hosting or main._room_code != "")
	line.add_child(Kit.btn("Players", m.go.bind("players")))
	line.add_child(Kit.btn("Settings", main.open_settings))
	return line


# A room without a code: the ways in, as read out to a friend. (Creative's own menu shows them too: editor.gd)
func ways_in() -> String:
	var lines := ["Friends type your address under Join a Game, and port %d." % main._port()]
	if main._public_ip != "":
		lines.append("Over the internet: %s (the port has to be forwarded on your router)" % main._public_ip)
	var lan: Array = main._local_ips()
	if not lan.is_empty():
		lines.append("In the same house: %s" % ", ".join(lan))
	return "\n".join(lines)


func _facts() -> String:
	if main.net == null:
		return ""
	if not main.net.is_host:
		match main.host_phase:
			"building": return "The host is building a map. Joining in..."
			"wait": return "A round is going. You hid with the demons in it, so you play again from the next one."
			"lobby": pass
			_: return "A round is going. You join it as an angel in a moment..."
		if main._house_told.is_empty():
			return "The host picks the map and the rules"
	var h: Dictionary = main.house_here()
	return "Hide %s \u00b7 Exorcise %s \u00b7 %s" % [main.menu_pages["play"].clock(h["hide"]), main.menu_pages["play"].clock(h["hunt"]), GameRules.summary(h["rules"])]


func _different() -> void:
	m.window("What's Different Here", func(box: VBoxContainer):
		var words: PackedStringArray = main.house_words()
		var none := "Nothing: this room plays by the standard rules." if not main._house_told.is_empty() else "The host's game hasn't said yet."
		var list := Kit.col(10)
		for w in (words if not words.is_empty() else PackedStringArray([none])):
			var l := Kit.label(w, 28.0, Kit.CREAM, true)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			list.add_child(l)
		var s := Kit.scroll(list, "different", 0.0)
		s.custom_minimum_size.y = minf(Kit.f(28.0) * 1.6 * maxi(words.size(), 1) + Kit.r(20), Kit.r(560))
		box.add_child(s)
		box.add_child(m.answers([["Fine by me"]])), 1000.0)


# ---------- who is here, and what they say ----------

func _people() -> Control:
	var all := Kit.col(8)
	var g := Kit.grid(3, Vector2(14, 2))
	g.name = "People"
	all.add_child(g)
	var was := [""]
	m.live.append(func():
		var names: Array = main.lobby_names
		var ready: Array = main.next_round.ready_names if main.next_round.kind != 0 else []
		var mine: String = main.my_lobby_name()
		var host := ""
		for row in main.scoreboard_rows:
			if row[6]:
				host = row[0]
		if host == "" and main.net != null and main.net.is_host:
			host = mine
		var now := str([names, ready, mine, host])
		if now == was[0]:
			return
		was[0] = now
		for c in g.get_children():
			g.remove_child(c)
			c.queue_free()
		g.columns = 4 if names.size() > 9 else 3
		for n: String in names:
			g.add_child(_person(n, n in ready, n == mine, n == host)))
	var room := Control.new()
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	room.size_flags_stretch_ratio = 0.01
	all.add_child(room)
	var seam := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.gradient = Gradient.new()
	gt.gradient.offsets = PackedFloat32Array([0.0, 0.4, 0.6, 1.0])
	gt.gradient.colors = PackedColorArray([Color(Kit.GOLD, 0.0), Kit.GOLD, Kit.EMBER, Color(Kit.EMBER, 0.0)])
	seam.texture = gt
	seam.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	seam.custom_minimum_size.y = maxf(Kit.r(2), 1.0)
	all.add_child(seam)
	_log = RichTextLabel.new()
	_log.name = "Log"
	_log.scroll_following = true
	_log.selection_enabled = true
	_log.focus_mode = Control.FOCUS_NONE
	_log.add_theme_font_override("normal_font", Kit.TitleArt.font(Kit.TitleArt.UI_FONT_LIGHT_PATH))
	_log.add_theme_font_override("bold_font", Kit.TitleArt.font(Kit.TitleArt.UI_FONT_PATH))
	for k in ["normal_font_size", "bold_font_size"]:
		_log.add_theme_font_size_override(k, chat_letters())
	_log.add_theme_color_override("default_color", Kit.CREAM)
	_log.custom_minimum_size.y = chat_letters() * 1.5   # (it gets all there is left: this much with sixteen players and large text)
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(_log)
	_logged = 0
	m.live.append(_write_log)
	var say := Kit.field("", "Say something", func(t: String):
		t = t.strip_edges()
		var e: LineEdit = all.get_node("Chat")
		e.text = ""
		e.edit.call_deferred()
		if t != "" and main.net != null and not (t.begins_with("/") and main._chat_command(t)):
			main.net.send_chat(t, false), Callable(), 24.0)
	say.name = "Chat"
	say.max_length = 120
	all.add_child(say)
	return Kit.panel(all, "panel", Vector2(24, 14))


# (Settings: how big the chat's writing is. 22 is what it comes with.)
func chat_letters() -> int:
	return maxi(roundi(Kit.f(24.0) * main.chat_font_size / 22.0), 8)


func _person(n: String, ready: bool, mine: bool, host: bool) -> Control:
	var line := Kit.row(6)
	Kit.fill(line)
	line.tooltip_text = n
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	if ready:
		line.add_child(Kit.label(TICK, 24.0, Kit.MINT, false, true))
	var l := Kit.label(n, 24.0, Kit.GOLD if mine else Kit.CREAM, false, mine)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var natural := l.get_theme_font("font").get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x + 2.0
	line.add_child(l)
	if host:
		line.add_child(Kit.label("host", 24.0, Kit.DIM))
	# (as long as the name is, cut only where the column ends: a pixel before it, or the rounding widens the column again and again)
	line.resized.connect(func():
		var room := line.size.x
		for c: Control in line.get_children():
			if c != l:
				room -= c.get_combined_minimum_size().x + Kit.r(6)
		l.custom_minimum_size.x = clampf(natural, 0.0, maxf(floorf(room) - 1.0, 1.0)))
	return line


# The oldest lines went (main keeps the last 60): written anew.
func log_moved() -> void:
	_logged = 1000


func _write_log() -> void:
	if _log == null or not is_instance_valid(_log):
		return
	var all: Array = main.lobby_log
	if _logged > all.size():
		_logged = 0
		_log.clear()
	while _logged < all.size():
		var e: Dictionary = all[_logged]
		_logged += 1
		if _log.get_paragraph_count() > 1 or _log.get_total_character_count() > 0:
			_log.newline()
		if e["who"] != "":
			_log.push_bold()
			_log.push_color(Kit.GOLD)
			_log.add_text(e["who"] + " ")
			_log.pop()
			_log.pop()
		_log.push_color(e["color"])
		_log.add_text(e["text"])   # (never as BBCode: it is what somebody typed)
		_log.pop()


# ---------- the big button ----------
# The host's starts the round. For everybody else, and beside the host's once a round has been played, it says "I'm ready": the next
# round comes by itself when all are, or when the clock runs out (net_game.gd). Never pressed by Enter or Space.

func _big_button() -> Control:
	var hosting: bool = main.net != null and main.net.is_host
	var line := Kit.row(16)
	line.custom_minimum_size.y = Kit.r(114)
	var solo := Kit.row(10)
	if hosting:   # (alone in the room: which side?)
		for r in [["angel", "Angel", "hv"], ["demon", "Demon", "hl"]]:
			var b := Kit.btn(r[1], func():
				main.net.solo_role = r[0]
				m.redraw(), r[2], main.net.solo_role == r[0])
			b.name = "Alone_" + r[0]
			b.focus_mode = Control.FOCUS_NONE
			b.tooltip_text = "You are alone in the room: play as %s" % ("an angel" if r[0] == "angel" else "a demon")
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			solo.add_child(b)
		line.add_child(solo)
	var go := Kit.big("Start the round" if hosting else "I'm ready", " ", main.start_online_round if hosting else main.next_round.press, "go", 56.0, true)
	go.name = "Go"
	go.focus_mode = Control.FOCUS_NONE
	line.add_child(Kit.fill(go))
	var ready := Kit.btn("Ready", main.next_round.press, "mix")
	ready.name = "Ready"
	ready.focus_mode = Control.FOCUS_NONE
	ready.custom_minimum_size.x = Kit.r(150)
	ready.tooltip_text = "When everybody is ready the round starts right away."
	line.add_child(ready)
	var vote := Kit.btn("Vote for the\nnext map", func():
		if main.vote_screen != null:
			main.vote_screen.come_back(), "mix")
	vote.name = "Vote"
	vote.focus_mode = Control.FOCUS_NONE
	line.add_child(vote)
	var words: Label = go.get_meta("words")
	var says: Label = go.get_meta("says")
	var was_ready := [false]
	m.live.append(func():
		var nr = main.next_round
		var n: int = main.lobby_names.size()
		var counting: bool = nr.kind == nr.COUNTING
		var by_itself := "by itself in %s" % main.menu_pages["play"].clock(ceilf(nr.seconds_left())) if counting else ""
		var here: Array = main.lobby_names.filter(func(x): return x in nr.ready_names)
		var up: bool = nr.is_ready_now()
		if hosting:
			solo.visible = n < 2
			words.text = "Start the round" if main.waiting_for <= 0 else "Start anyway"
			says.text = "Waiting for %d player%s to load the map" % [main.waiting_for, "" if main.waiting_for == 1 else "s"] if main.waiting_for > 0 \
					else "Just you, for now" if n < 2 else "%d players%s" % [n, ". %d ready, or %s" % [here.size(), by_itself] if counting else ". Waiting for the map to load" if nr.kind == nr.HELD else ""]
			ready.visible = nr.kind != nr.OFF
			if was_ready[0] != up:
				was_ready[0] = up
				Kit.dress(ready, "on" if up else "mix", 11.0, Vector2(18, 9))
				ready.choose(up)
				ready.text = "Ready " + TICK if up else "Ready"
		else:
			ready.visible = false
			go.disabled = nr.kind == nr.OFF
			words.text = "Waiting for the host" if nr.kind == nr.OFF else "Here we go..." if up else "I'm ready"
			says.text = "The host starts the round" if nr.kind == nr.OFF else "Waiting for the map to load" + (" (%d player%s)" % [nr.waiting, "" if nr.waiting == 1 else "s"] if nr.waiting > 0 else "") if nr.kind == nr.HELD \
					else ("%d of %d ready. Click again: not yet" % [here.size(), n]) if up else "%d of %d ready. Or it starts %s" % [here.size(), n, by_itself]
		vote.visible = main.vote_screen != null and not main.vote_screen.over and main.vote_screen.aside)
	return line


# ---------------------------------------------------------------- one side: a figure, an outfit, two skills

func _side(team: String) -> Control:
	var hv := team == "angel"
	var all := Kit.col(12)
	all.name = "Side_" + team
	var says := Kit.title("If you're an angel" if hv else "If you're a demon", 40.0, "hv" if hv else "hl")
	says.z_index = 1   # (before the wings, when they stretch)
	all.add_child(says)
	var stand := Control.new()
	stand.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(stand)
	if main.shuffle_looks[team]:
		var q := Kit.title("?", 220.0, "hv" if hv else "hl")
		q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stand.add_child(q)
	elif not Kit.plain:
		_stand_in(stand, team)
	var wear := Kit.btn(_outfit_name(team), _pick_outfit.bind(team), "hv" if hv else "hl")
	wear.name = "Outfit_" + team
	wear.clip_text = true
	wear.tooltip_text = "Another outfit"
	all.add_child(wear)
	if main.shuffle_skills[team]:   # (one button as high as the two)
		var b := Kit.btn("Two new skills\neach round", _pick_skills.bind(team))
		b.name = "Skill_%s_random" % team
		b.custom_minimum_size.y = Kit.r(72 + 12 + 72)
		b.tooltip_text = "Pick your own again, or leave it to chance"
		all.add_child(b)
	for slot in (0 if main.shuffle_skills[team] else 2):
		var id: String = main.loadout[team][slot]
		var line := Kit.row(12)
		var b := Kit.btn(Skills.label(id) if id != "" else "Pick a skill", _pick_skills.bind(team))
		b.name = "Skill_%s_%d" % [team, slot]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.custom_minimum_size.y = Kit.r(72)
		if id != "":
			b.icon = SkillPictures.of(main, id, Kit.on_screen(56.0))
		Kit.fit(b, 460.0 - 48.0 - 12.0 - 54.0 - (56.0 + 14.0 if id != "" else 0.0) - 38.0)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", roundi(Kit.r(56)))
		b.add_theme_constant_override("h_separation", roundi(Kit.r(14)))
		if id != "" and not _on_here(id):
			b.add_theme_color_override("font_color", Color(Kit.CREAM, 0.45))
			b.tooltip_text = "Off in this room"
		line.add_child(Kit.fill(b))
		var ask := Kit.what(main.open_tutorial.bind(id if id != "" else Skills.for_team(team)[0]))
		ask.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(ask)
		all.add_child(line)
	return Kit.panel(all, "panel_hv" if hv else "panel_hl", Vector2(24, 20))


# (the host's rules may switch skills off)
func _on_here(id: String) -> bool:
	return main.skill_on(id)


# The character itself, turning when it is dragged. Kept from page to page: making a body takes a moment.
# Standing about it stretches its wings now and then, over the panel's edge: the widest whole sets' reach (tests/test_wardrobe_view.gd).
const WINGS := Vector2(1.45, 1.85)

func _stand_in(stand: Control, team: String) -> void:
	var f = _figures.get(team)
	if f == null or not is_instance_valid(f):
		f = load("res://scripts/wardrobe.gd").Preview.new()
		f.spares = false
		f.set_distance(3.45)
		_figures[team] = f
	f.lie_on(stand, WINGS)
	f.show_outfit(team, main.outfits[team], main.outfit_thumbs.texture(team, main.outfits[team]))


func _drop_figures() -> void:
	for t in _figures:
		if is_instance_valid(_figures[t]):
			_figures[t].queue_free()
	_figures.clear()


# ---------- which outfit ----------

# What there is to pick: [[name, outfit], ...]: the starter sets you have, then your saved looks, then every other whole set you have (as at
# the shrine). (A mix that is none of them: first.)
var _mixes := {}      # team -> the last one

func finished_outfits(team: String) -> Array:
	var out := []
	var more := []
	var starters: Array = Unlocks.owned_starters(team)
	for s in Characters.matching_sets(team):
		if Characters.body_piece(str(s[1]["head"])) in starters or str(s[1]["head"]) in starters:
			out.append([s[0], Unlocks.set_look(s[1], team, main.outfits[team])])
		elif Unlocks.look_owned(s[1], team):
			more.append([s[0], Unlocks.set_look(s[1], team, main.outfits[team])])
	for p in main.wardrobe_presets:
		if p.get("team") != team:
			continue
		var o: Dictionary = Unlocks.saved_look(p, team)
		var called := LookBackups.called(p)
		if called != "" or not (out + more).any(func(e): return e[1] == o):   # (a whole set saved without a name: it is there as the set)
			out.append([called, o])
	var known := func(o) -> bool: return out.any(func(e): return e[1] == o)
	out.append_array(more.filter(func(e): return not known.call(e[1])))   # (saved under a name of its own: once)
	# A mix of one's own that was never saved stays in the list while the game runs: with another outfit picked it would be gone.
	if not known.call(main.outfits[team]):
		_mixes[team] = main.outfits[team].duplicate()
	if _mixes.has(team) and not known.call(_mixes[team]):
		out.push_front(["Your own mix", _mixes[team].duplicate()])
	return out


func _outfit_name(team: String) -> String:
	if main.shuffle_looks[team]:
		return "A surprise each round"
	var all := finished_outfits(team)
	for e in all:
		if e[1] == main.outfits[team]:
			return e[0] if e[0] != "" else "A look of yours"
	return "Pick an outfit"


func _pick_outfit(team: String) -> void:
	var hv := team == "angel"
	m.window("Your Angel" if hv else "Your Demon", func(box: VBoxContainer):
		var all := finished_outfits(team)
		var g := Kit.grid(5, Vector2(24, 34))
		var middle := CenterContainer.new()
		middle.add_child(g)
		box.add_child(middle)
		for e in all:
			g.add_child(_outfit_card(team, e[0], e[1], not main.shuffle_looks[team] and e[1] == main.outfits[team]))
		if main.wearable_looks(team).size() > 1 or main.shuffle_looks[team]:
			g.add_child(_outfit_card(team, "A new one each round", null, main.shuffle_looks[team]))
		g.columns = clampi(g.get_child_count(), 1, 5)
		var foot := Kit.row(30)
		foot.name = "Foot"
		foot.add_child(Kit.fill(Kit.label("Your whole sets and your saved looks. You make those in the Wardrobe, in the main menu.", 24.0, Kit.DIM, true)))
		foot.add_child(Kit.btn("Done", m.shut))
		box.add_child(foot), 900.0, "hv" if hv else "hl", m.redraw)


func _outfit_card(team: String, called: String, o, on: bool) -> Button:
	var b := Kit.Btn.new()
	b.name = "Card"
	b.pressed.connect(func():
		_wear(team, o)
		m.again())
	Kit.dress(b, "on" if on else "panel_hv" if team == "angel" else "panel_hl", 14.0, Vector2.ZERO)
	b.custom_minimum_size = Vector2(Kit.r(260), Kit.r(360))
	if on:
		b.choose(true)
	var c := Kit.col(0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, roundi(Kit.r(12)))
	b.add_child(c)
	if o == null:
		var q := Kit.title("?", 160.0, "hv" if team == "angel" else "hl")
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		c.add_child(Kit.tall(q))
	else:
		var p := Kit.picture(null, Vector2(236, 270))
		Kit.tall(p)
		c.add_child(p)
		if not Kit.plain:
			p.texture = main.outfit_thumbs.texture(team, o)
			var k: String = main.outfit_thumbs.key(team, o, "body")
			var keep: WeakRef = weakref(p)
			main.outfit_thumbs.made.connect(func(which, t):
				if which == k and keep.get_ref() != null:
					keep.get_ref().texture = t)
	var l := WardrobeTiers.card_name(called, 236.0 * Kit.u + Kit.r(20), 25.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.max_lines_visible = 2
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.y = Kit.f(25.0) * 2.5
	b.custom_minimum_size.y = maxf(Kit.r(360), Kit.r(270 + 24) + l.custom_minimum_size.y)
	c.add_child(l)
	b.set_meta("words", l)
	return b


func _wear(team: String, o) -> void:
	main.shuffle_looks[team] = o == null
	if o != null:
		main.outfits[team] = o
	main._check_round_looks()
	main.set_outfits(main.outfits)
	main._save_settings()


# ---------- which skills ----------

func _pick_skills(team: String) -> void:
	var hv := team == "angel"
	m.window("Pick Two Skills", func(box: VBoxContainer):
		var chance := Kit.switch(main.shuffle_skills[team], func(on):
			main.set_random_skills(team, on)
			m.again())
		chance.name = "Random"
		box.add_child(Kit.setting("Two random skills every round", "Drawn anew for each round. You'll see which as it begins." if main.shuffle_skills[team] else "Leave it to chance, and get two new ones for each round.", chance))
		var g := Kit.grid(4, Vector2(20, 34))
		box.add_child(g)
		for id in Skills.for_team(team):
			g.add_child(_skill_card(team, id))
		var foot := Kit.row(30)
		foot.name = "Foot"
		foot.add_child(Kit.fill(Kit.label("Click a skill to pick your own again. The ? shows how it works." if main.shuffle_skills[team]
				else "The ? shows how it works, the × takes one off again. A third one takes the place of the first. Click one of yours to swap their keys.", 24.0, Kit.DIM, true)))
		foot.add_child(Kit.btn("Done", m.shut))
		box.add_child(foot), 1500.0, "hv" if hv else "hl", m.redraw)


func _skill_card(team: String, id: String) -> Control:
	var at: int = -1 if main.shuffle_skills[team] else main.loadout[team].find(id)
	var here := _on_here(id)
	var b := Kit.Btn.new()
	b.name = "Pick_" + id
	b.tooltip_text = Skills.SKILLS[id]["desc"]
	b.pressed.connect(func():
		pick_skill(team, id)
		m.again())
	Kit.dress(b, "on" if at >= 0 else "mix", 14.0, Vector2.ZERO)
	b.custom_minimum_size = Vector2(Kit.r(350), Kit.r(236))
	Kit.fill(b)
	b.disabled = not here
	if at >= 0:
		b.choose(true)
	var c := Kit.col(8)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(c)
	var p := Kit.picture(SkillPictures.of(main, id, Kit.on_screen(112.0)), Vector2(112, 112))
	p.modulate.a = 1.0 if here else 0.4
	c.add_child(p)
	var l := Kit.label(Skills.label(id), 28.0, Kit.CREAM, false, true)
	Kit.fit(l, 326.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(l)
	b.set_meta("words", l)
	if at >= 0 or not here:
		var k: Control = m.key(Keybinds.key_name("skill_1" if at == 0 else "rmb")) if here else Kit.label("Off in this room", 22.0, Kit.HOT)
		k.position = Vector2(Kit.r(14), Kit.r(14))
		b.add_child(k)
	var ask := Kit.what(main.open_tutorial.bind(id), "See how it works", 50.0)
	b.add_child(ask)
	ask.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ask.offset_left = -Kit.r(62)
	ask.offset_right = -Kit.r(12)
	ask.offset_top = Kit.r(12)
	ask.offset_bottom = Kit.r(62)
	if at >= 0:
		var off := Kit.what(func():
			drop_skill(team, id)
			m.again(), "Take it off: its key does nothing", 50.0)
		off.name = "Off_" + id
		off.text = "×"
		b.add_child(off)
		off.set_anchors_preset(Control.PRESET_TOP_RIGHT)   # (under the ?: the name fills the foot of the card in big writing)
		off.offset_left = -Kit.r(62)
		off.offset_right = -Kit.r(12)
		off.offset_top = Kit.r(68)
		off.offset_bottom = Kit.r(118)
	return b


# An empty place, as at the shrine.
func drop_skill(team: String, id: String) -> void:
	main.loadout[team] = Skills.clean_loadout(team, main.loadout[team].map(func(s): return "" if s == id else s))
	main._apply_loadout()


func pick_skill(team: String, id: String) -> void:
	var l: Array = main.loadout[team].duplicate()
	while l.size() < 2:
		l.append("")
	var chance: bool = main.shuffle_skills[team]
	if chance:   # (back to the two you had, this one among them)
		main.shuffle_skills[team] = false
		main._check_round_skills()
	if id in l:
		if not chance:
			l.reverse()
	elif "" in l:
		l[l.find("")] = id
	else:
		l = [l[1], id]
	main.loadout[team] = Skills.clean_loadout(team, l)
	main._apply_loadout()


# ---------------------------------------------------------------- on the way in

func _joining(ui: Control) -> void:
	var box := Kit.col(18)
	box.custom_minimum_size.x = Kit.r(780)
	var l := Kit.label("On the way to %s" % main.joining, 34.0, Kit.CREAM, true, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	var s := Kit.label("The host's game answers in a moment.", 26.0, Kit.DIM, true)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(s)
	for w: Label in [l, s]:
		w.custom_minimum_size.x = Kit.r(780)   # (how many lines it takes is known at once)
	var line := Kit.row(0)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(Kit.btn("Never mind", leave.bind(-1)))
	box.add_child(line)
	m.put(ui, Kit.panel(box, "panel", Vector2(60, 44)), m.wide() * 0.5 - 450.0, 370, 900, 100)   # (just where the password's window comes, or its edge looks out behind it)


# The room has a password. (What is typed goes to main.answer_password and is kept nowhere.)
func ask_password(wrong: bool) -> void:
	if m.base != "lobby":
		return
	m._shut_all()
	m.window("Not that one" if wrong else "Say the Word", func(box: VBoxContainer):
		var l := Kit.label("That wasn't the password. Try it again: capitals count." if wrong else "This room has a password. Whoever hosts it can tell you.", 28.0, Kit.CREAM, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
		var e := Kit.field("", "Password", Callable(), Callable(), 34.0)
		e.name = "Password"
		e.secret = true
		e.max_length = main.NetGame.WORD_LONG
		var send := func(_t = ""):
			if main.answer_password(e.text):
				m._drop_top()
		e.text_submitted.connect(send)
		box.add_child(e)
		var line := Kit.row(34)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(Kit.btn("Never mind", leave.bind(-1)))
		line.add_child(Kit.btn("Let me in", send, "go"))
		box.add_child(line)
		e.grab_focus.call_deferred(), 840.0, "seam", leave.bind(-1))


# ---------------------------------------------------------------- the paused menu
# Never a word about who is an angel or a demon: it may stand open on a screen somebody else sees.

func _testing() -> bool:
	return main.mode == "practice" and main.editor != null and main.editor.testing or main.mode == "online" and main.net != null and main.net.is_host and main.net.test_round


func _esc_says() -> String:
	return "Trying out your map" if _testing() else "Practice" if main.mode == "practice" else "The round goes on without you"


func _esc(ui: Control, _arg) -> void:
	var online: bool = main.mode == "online"
	var learn := ["Tutorials", "Every skill, one by one", main.open_tutorial]
	m.wings(ui, [["Players", "Mute, report" + (", kick" if main.net != null and main.net.is_host else ", vote out"), m.go.bind("players")], learn] if online else [learn, ["Map", "The three lands", main.open_maps]],
			[["Settings & Controls", "Picture, sound, text, keys", main.open_settings], ["Something wrong?", "Save a report", main.open_report]], 360.0)
	var c := Kit.col(36)
	var go := Kit.big("Return to Game", "", main.close_pause, "go", 70.0, true)
	Kit.fit(go.get_meta("words"), 508.0)
	go.custom_minimum_size = Vector2(Kit.r(560), Kit.r(170))
	c.add_child(go)
	var more := []
	if _testing():
		more.append(["Back to Creative", main.back_to_editor])
	if main.mode == "practice":
		more.append(["Play the other side", main.switch_side])
	if main._can_stop_round():
		more.append(["End the round, back to the lobby", _end_round])
	more.append(["Return to Main Menu", main._try_leave])
	for e in more:
		var b := Kit.big(e[0], "", e[1], "mix", 36.0, true)
		Kit.fit(b.get_meta("words"), 508.0)
		b.custom_minimum_size = Vector2(Kit.r(560), Kit.r(68))
		c.add_child(b)
	if online:
		var code := Kit.link("", func():
			DisplayServer.clipboard_set(main._room_code)
			m.say("Room code copied. Send it to a friend."))
		code.name = "Code"
		code.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(code)
		m.live.append(func():
			code.visible = main._room_code != ""
			code.text = "Room code  %s    Copy" % main._room_code)
	m.put(ui, c, m.wide() * 0.5 - 280.0, m.high() - 662.0 - (104.0 if more.size() > 2 else 0.0), 560, 560)
	m.live.append(func():
		if main._can_stop_round() != more.any(func(e): return e[0].begins_with("End the round")):
			m.redraw.call_deferred())


func _end_round() -> void:
	m.ask("End the round?", "For everybody: the room goes back to the lobby.", [["Keep playing", Callable(), "hv"], ["End it", main.stop_round, "hl"]])


func ask_leave() -> void:
	var host: bool = main.net != null and main.net.is_host
	m.ask("Close your room?" if host else "Leave this room?", "You are the host, so everybody goes back to their menu." if host else "You can come back with the same code.",
			[["Stay", Callable(), "hv"], ["Close it" if host else "Leave", main._show_menu.bind(""), "hl"]])
