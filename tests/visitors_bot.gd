# One player of tests/test_visitors_net.sh: a whole copy of the game, driven through what its buttons do.
#   godot --headless -s res://tests/visitors_bot.gd -- --bot=<host|ava|ben|cid|dee> --name=... --host | --join=...
extends SceneTree

const NetGame = preload("res://scripts/net_game.gd")
const MapData = preload("res://scripts/map_data.gd")
const BLOCK := {"type": "block", "pos": [3, 1, 3], "size": [1, 1, 1]}
const LONGEST := 230.0

var main: Node
var bot := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot="):
			bot = a.trim_prefix("--bot=")
	main = load("res://main.tscn").instantiate()
	main.ready.connect(_own_files)   # (not sooner: its _ready names the files of a game without a window. The hello comes later)
	root.add_child(main)
	_play.call_deferred()


# Every copy on this computer would be the same player otherwise.
func _own_files() -> void:
	NetGame.Moderation.ID_PATH = "user://player_id_visit_%s.txt" % bot
	NetGame.Moderation.BANS_PATH = "user://bans_visit.cfg"
	if bot == "host":
		NetGame.Moderation.SafeFile.forget(NetGame.Moderation.BANS_PATH)   # (and its kept copy: a ban of the last run would count)


func say(text: String) -> void:
	print("[visit] " + text)


func pause(s: float) -> void:
	await create_timer(s).timeout


# Until it is so. (Too long: said, and the game ends, so the others don't wait for ever either.)
func until(what: String, is_so: Callable, most := 60.0) -> void:
	var end := Time.get_ticks_msec() + most * 1000.0
	while not is_so.call():
		if Time.get_ticks_msec() > end:
			say("waited in vain: " + what)
			quit(1)
			await pause(5.0)
		await process_frame


func _play() -> void:
	create_timer(LONGEST).timeout.connect(func():
		say("took too long")
		quit(1))
	await until("the game", func(): return main.booted)
	await call("_" + bot)
	say("done")
	await pause(1.0)
	quit()


# ---------------------------------------------------------------- what they do

func id_of(who: String) -> int:
	for id in main.net.peers:
		if main.net.peers[id]["name"] == who and not main.net.peers[id].has("kicked"):
			return id
	return 0


func building() -> bool:
	return main.building_online and main.editor != null and main.editor.online


func has_piece(id: String) -> bool:
	return main.editor.index_of(id) >= 0


func in_lobby() -> bool:
	return main.mode == "online" and not main.building_online and not main.scoreboard_rows.is_empty()


func put(id: String) -> void:
	var p := BLOCK.duplicate()
	p["id"] = id
	main.net.c_build_ops.rpc_id(1, JSON.stringify([{"o": "put", "id": id, "p": p}]))


# Put out: what the menu says.
func put_out() -> String:
	await until("being put out", func(): return main.mode == "menu", 90.0)
	return main.menu_status.text.replace("\n", " ")


func join_again() -> void:
	main._on_join_pressed()


func _host() -> void:
	var net = main.net
	var vote = net.kick_vote
	vote.away_after = INF
	vote.here_for = 1.0
	await until("four guests", func(): return net.peers.size() >= 5, 90.0)
	net.start_building()
	say("host reads: %s" % main.editor.status.text)
	await until("a visitor's edit", func(): return net.build_refused > 0)
	await pause(0.5)
	say("refused %d, on the map: %s" % [net.build_refused, has_piece("sneaky")])
	net.build_set_can(id_of("Ava"), true)
	await until("Ava's block", func(): return has_piece("ava1"))
	say("Ava built")
	await until("Ava gone", func(): return id_of("Ava") == 0)
	await until("Ava's second block", func(): return has_piece("ava2"))
	say("Ava came back and built; Ben may build: %s" % net.may_build(id_of("Ben")))
	net.build_set_save(id_of("Ava"), true)
	await until("Ava's third block", func(): return has_piece("ava3"))
	main.editor.open("res://tests/test_map.json")   # (a map without a file of its own: another one)
	await pause(1.5)
	say("another map; Ava may save it: %s" % net.may_save(id_of("Ava")))
	net.build_end()
	# --- kicks
	await pause(1.0)
	say(net.kick_clicked(id_of("Ben")))
	await until("Ben gone", func(): return id_of("Ben") == 0)
	await until("Ben back", func(): return id_of("Ben") != 0)
	say("Ben is back, the next kick is a ban: %s" % net.next_kick_bans(id_of("Ben")))
	await pause(1.0)
	net.kick_clicked(id_of("Ben"))
	say("banned: %d" % NetGame.Moderation.bans().size())
	# --- sitting still
	net.forced_roles = {"Abe": "angel", "Cid": "angel", "Ava": "demon", "Dee": "demon"}
	net.hide_time = 200.0
	await until("a round", func():
		if net.phase == "lobby" and Engine.get_process_frames() % 60 == 0:
			net.start_round(true)
		return net.phase == "hiding")
	await pause(2.0)
	net.idle_limit = 1.0
	await until("Cid put out", func(): return id_of("Cid") == 0)
	net.idle_limit = 0.0
	await until("Cid back", func(): return id_of("Cid") != 0)
	say("Cid is back, the next kick is a ban: %s" % net.next_kick_bans(id_of("Cid")))
	# --- the vote
	await pause(3.0)
	vote.away_after = 0.5
	await until("a vote", func(): return not vote._open.is_empty())
	await pause(1.5)
	vote.away_after = 3.0
	var hand := InputEventMouseMotion.new()
	hand.relative = Vector2(2, 0)
	root.push_input(hand)
	await until("the vote off", func(): return vote._open.is_empty(), 2.0)
	say("the host's hand: the vote is off, Cid here: %s" % (id_of("Cid") != 0))
	await until("Cid voted out", func(): return id_of("Cid") == 0)
	await until("Cid back", func(): return id_of("Cid") != 0)
	say("Cid is back; banned: %d, the next kick is a ban: %s" % [NetGame.Moderation.bans().size(), net.next_kick_bans(id_of("Cid"))])
	await pause(2.0)


func _ava() -> void:
	await until("Creative", building, 90.0)
	say("Ava reads: %s | can edit: %s" % [main.editor.status.text, main.editor.can_edit])
	main.editor.place("block", Vector3(5, 0, 5))   # (her own game says no)
	put("sneaky")                                  # (and the host's, whatever her game does)
	await until("being let", func(): return main.editor.can_edit)
	say("Ava reads: %s" % main.editor.status.text)
	put("ava1")
	await pause(1.5)
	main._show_menu("")
	await pause(2.0)
	join_again()
	await until("Creative again", building)
	say("Ava is back | can edit: %s" % main.editor.can_edit)
	var ed = main.editor
	var copy: String = MapData.user_path_for(ed.map["name"], false)
	DirAccess.remove_absolute(copy)
	say("Ava saves: %s, %s | %s" % [ed.save(), FileAccess.file_exists(copy), ed.status.text])
	put("ava2")
	await until("being let save", ed.may_keep)
	say("Ava reads: %s" % ed.status.text)
	say("Ava saves: %s, the same map: %s" % [ed.save(), MapData.load_file(copy).get("pieces", []).size() == ed.map["pieces"].size()])
	DirAccess.remove_absolute(copy)
	put("ava3")
	await until("another map", func(): return not has_piece("ava1"))
	await pause(0.5)
	say("Ava saves the next one: %s, %s" % [ed.save(), FileAccess.file_exists(copy)])
	await until("a round", main.in_online_round, 150.0)
	var vote = main.net.kick_vote
	await until("votes", func(): return vote.can, 120.0)
	vote.want("Abe")
	await until("the first vote", func(): return vote.shown.get("n", 0) == 1)
	await until("the second vote", func(): return vote.shown.get("n", 0) == 2)
	await pause(0.3)
	say("Ava sees: %s" % root.find_child("KickVoteBar", true, false)._line.text)
	vote.answer(true)
	await until("the end", func(): return main.mode == "menu", 90.0)


func _dee() -> void:
	await until("a round", main.in_online_round, 230.0)
	var vote = main.net.kick_vote
	for i in 2:
		await until("votes", func(): return vote.can and vote.shown.is_empty(), 120.0)
		await pause(1.0)
		vote.want("Cid")
		await until("a vote", func(): return not vote.shown.is_empty())
		await until("its end", func(): return vote.shown.is_empty())
	await until("the end", func(): return main.mode == "menu", 90.0)


func _ben() -> void:
	await until("Creative", building, 90.0)
	say("Ben | can edit: %s" % main.editor.can_edit)
	await until("the lobby", func(): return in_lobby() or main.mode == "menu", 90.0)   # (or already put out: the host is quick)
	say("Ben reads: %s" % await put_out())
	await pause(1.0)
	join_again()
	say("Ben reads: %s" % await put_out())
	await pause(30.0)
	join_again()
	await until("the lobby", in_lobby)
	say("Ben reads: %s" % await put_out())
	await pause(1.0)
	join_again()
	say("Ben reads: %s" % await put_out())


func _cid() -> void:
	await until("a round", main.in_online_round, 230.0)
	say("Cid reads: %s" % await put_out())
	join_again()
	await until("the round again", main.in_online_round)
	say("Cid is in again at once")
	await until("a vote", func(): return not main.net.kick_vote.shown.is_empty(), 90.0)
	await process_frame
	say("Cid sees: %s" % root.find_child("KickVoteBar", true, false)._line.text)
	say("Cid reads: %s" % await put_out())
	await pause(1.0)
	join_again()
	say("Cid reads: %s" % await put_out())
	await pause(31.0)
	join_again()
	await until("the round again", main.in_online_round)
	say("Cid is in again")
	await until("the end", func(): return main.mode == "menu", 60.0)
