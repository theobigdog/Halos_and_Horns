# One player of tests/test_password_net.sh: a whole copy of the game, driven through the menus' own buttons and keys.
#   godot --headless -s res://tests/word_bot.gd -- --bot=<host|ava|ben|cid> --name=... --port=... [--relay=...] [--room=<address or code>]
extends SceneTree

const NetGame = preload("res://scripts/net_game.gd")
const WORD := "Sesame Bagel 7"      # (test_password_net.sh looks for it in every log: it must be in none)
const WRONG := "sesame bagel 7"     # (capitals count)
const LONGEST := 200.0

var main: Node
var m: Control
var bot := ""
var room := ""
var relay := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot="):
			bot = a.trim_prefix("--bot=")
		elif a.begins_with("--room="):
			room = a.trim_prefix("--room=")
		elif a.begins_with("--relay="):
			relay = true
	main = load("res://main.tscn").instantiate()
	main.ready.connect(_own_files)   # (as in visitors_bot.gd: every copy on this computer would be the same player otherwise)
	root.add_child(main)
	_play.call_deferred()


func _own_files() -> void:
	NetGame.Moderation.ID_PATH = "user://player_id_word_%s.txt" % bot
	NetGame.Moderation.BANS_PATH = "user://bans_word.cfg"


func say(text: String) -> void:
	print("[word] " + text)


func pause(s: float) -> void:
	await create_timer(s).timeout


func until(what: String, is_so: Callable, most := 60.0) -> void:
	var end := Time.get_ticks_msec() + most * 1000.0
	while not is_so.call():
		if Time.get_ticks_msec() > end:
			say("waited in vain: %s (menu %s, %s, \"%s\")" % [what, m.base, m.stack.map(func(s): return s[0]), m.words().replace("\n", " / ").left(300)])
			quit(1)
			await pause(5.0)
		await process_frame


func click(called: String) -> void:
	await until("a button \"%s\"" % called, func(): return m.button(called) != null and not m.button(called).disabled)
	m.press(called)
	await pause(0.2)


# As the player presses it: through the whole game.
func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
	Input.flush_buffered_events()
	await pause(0.2)


func field(called: String) -> LineEdit:
	return m.find_child(called, true, false) as LineEdit


func type(called: String, words: String) -> void:
	await until("a line for the " + called, func(): return field(called) != null)
	field(called).text = words
	field(called).text_changed.emit(words)


func _play() -> void:
	create_timer(LONGEST).timeout.connect(func():
		say("took too long")
		quit(1))
	m = main.menus
	while not main.booted:
		await process_frame
	main._offer_due = false
	m._shut_all()
	await pause(1.0)
	await call("_" + bot)
	say("done")
	await pause(1.0)
	quit()


# ---------------------------------------------------------------- the host: Play, Create, Custom Server, a password, the gates

func _host() -> void:
	for who in ["ava", "ben", "cid", "ava_twice", "cid_twice", "ava_gone", "cid_gone"]:   # (left by a run that was stopped)
		if FileAccess.file_exists(_seen(who)):
			DirAccess.remove_absolute(_seen(who))
	await click("Play a Game")
	await click("Create a Game")
	await click("Custom Server")
	if not relay:
		await click("Connection")
		var by: BaseButton = m.windows[-1]["node"].find_children("*", "BaseButton", true, false)[0]
		by.button_pressed = not by.button_pressed
		await click("Done")
	if field("Password") == null:
		var row: Node = m.find_children("*", "Label", true, false).filter(func(l): return l.text == "Password")[0]
		while row.find_children("*", "BaseButton", true, false).is_empty():
			row = row.get_parent()
		var on: BaseButton = row.find_children("*", "BaseButton", true, false)[0]
		on.button_pressed = true
	await type("Password", WORD)
	await click("Open the gates")
	await until("the lobby", func(): return m.at("lobby") and main.mode == "online" and (not relay or main._room_code != ""), 45.0)
	print("[word] open, by address: %s" % [not relay])
	var net = main.net
	await until("Ava and Cid", func(): return id_of("Ava") != 0 and id_of("Cid") != 0, 120.0)
	for who in ["ava", "cid", "ben"]:
		await until("%s to have seen what there is" % who, func(): return FileAccess.file_exists(_seen(who)), 120.0)
		DirAccess.remove_absolute(_seen(who))
	say("in the room: %s, at the door: %d" % [names(net), net._at_door.size()])
	await click("Start the round")
	await until("a round", main.in_online_round)
	await until("both gone", func(): return net.peers.size() == 1, 60.0)
	say("they left again")


# (the four share a user folder: that is how the host hears that Ava and Cid stand in the lobby, and that Ben has read what he had to)
func _seen(who: String) -> String:
	return "user://word_%s_has_seen.txt" % who


func _i_have_seen(again := "") -> void:
	FileAccess.open(_seen(bot + again), FileAccess.WRITE).store_string("yes")


func id_of(who: String) -> int:
	for id in main.net.peers:
		if main.net.peers[id]["name"] == who:
			return id
	return 0


func names(net) -> String:
	var all: Array = net.peers.values().map(func(r): return r["name"])
	all.sort()
	return ", ".join(all)


# ---------------------------------------------------------------- the guests: Play, Join, the room, the password

func knock() -> void:
	await click("Play a Game")
	await click("Join a Game")
	await type("Code", room)
	await click("Join")


func asked() -> bool:
	return not m.windows.is_empty() and m.windows[-1]["title"] in ["Say the Word", "Not that one"] and field("Password") != null


# Types it, and sends it with Enter or the button.
func answer(word: String, enter: bool) -> void:
	await type("Password", word)
	if enter:
		field("Password").text_submitted.emit(word)
	else:
		m.press("Let me in")
	await pause(0.2)


func in_lobby() -> bool:
	return m.at("lobby") and m.windows.is_empty() and main.joining == "" and main.lobby_names.size() > 1


# The way back: where one stands, and what it says there.
func put_out() -> String:
	await until("being put out", func(): return main.mode == "menu" and main.net == null, 30.0)
	await pause(0.3)
	var text := "%s | at the join page: %s" % [m.words().get_slice("\n", 1), m.at("join")]
	m._shut_all()
	return text


# In the lobby, then a round, its paused menu there and back, and out by "Return to Main Menu": Ava first. If she was the only angel or the
# only demon that is the end of the round, and Cid may be in the lobby again: then he leaves from there.
func _to_the_end() -> void:
	await until("the lobby", in_lobby)
	say("reads: %s | sees %s" % [m._title.text, ", ".join(main.lobby_names)])
	_i_have_seen()
	await until("a round", main.in_online_round, 150.0)
	await until("no menu over it", func(): return m.base == "", 10.0)
	await pause(2.0)
	await key(KEY_ESCAPE)
	say("Esc in the round: %s" % m.at("esc"))
	await click("Return to Game")
	say("back in the game: %s" % [m.base == "" and main.in_online_round()])
	_i_have_seen("_twice")
	var other := "cid" if bot == "ava" else "ava"
	await until("%s to have been in the paused menu too" % other, func(): return FileAccess.file_exists(_seen(other + "_twice")))
	if bot == "ava":
		await key(KEY_ESCAPE)
		await click("Return to Main Menu")
		await click("Leave")
	else:
		await until("Ava to go", func(): return FileAccess.file_exists(_seen("ava_gone")))
		await pause(4.0)   # (the round is over by now, if it was)
		for i in 5:
			if m.at("main"):
				break
			await key(KEY_ESCAPE)
			for called in ["Return to Main Menu", "Leave"]:
				if m.button(called) != null:
					m.press(called)
					await pause(0.5)
	await until("the main menu", func(): return m.at("main") and main.net == null, 10.0)
	say("left: at the main menu, no window: %s" % m.windows.is_empty())
	_i_have_seen("_gone")


func _ava() -> void:
	await knock()
	await until("being asked", asked)
	say("asked: %s" % m.windows[-1]["title"])
	await answer(WORD, true)
	await _to_the_end()


func _ben() -> void:
	await knock()
	for i in 3:
		await until("being asked", asked)
		say("asked, time %d: %s" % [i + 1, m.windows[-1]["title"]])
		await answer(WRONG, i % 2 == 0)
		await until("an answer", func(): return main.mode == "menu" or asked(), 20.0)
	say("reads: %s" % await put_out())
	await click("Join")
	say("at once again, reads: %s" % await put_out())
	_i_have_seen()


func _cid() -> void:
	await knock()
	await until("being asked", asked)
	await key(KEY_ESCAPE)
	await pause(0.5)
	say("Esc: no line: %s, no window: %s, at the join page: %s, the room still typed in: %s" % [main.net == null and main.mode == "menu", m.windows.is_empty(), m.at("join"), field("Code") != null and field("Code").text == room])
	await pause(1.0)
	await click("Join")
	await until("being asked again", asked)
	await answer(WRONG, false)
	await until("being asked once more", func(): return asked() and m.windows[-1]["title"] == "Not that one")
	await answer(WORD, true)
	await _to_the_end()
