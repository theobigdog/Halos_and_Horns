# Which map comes next (Dec 25: map_vote.gd, vote_screen.gd): what is in the pot, the three cards, one vote a player that
# can be changed, only counts for everybody and never who voted for what, a tie, nobody voting, latecomers and leavers, the
# host picking by hand after all, a surprise instead. The host is the real game; the guests are the real net_game.gd over
# ENet on this computer, each under a stand-in for main.gd.
#   godot --headless -s res://tests/test_map_vote.gd [-- --port=7863]
# tests/test_map_vote_net.sh plays it with whole copies of the game.
extends SceneTree

const NetGame = preload("res://scripts/net_game.gd")
const MapVote = preload("res://scripts/map_vote.gd")
const MapData = preload("res://scripts/map_data.gd")
const VoteScreen = preload("res://scripts/vote_screen.gd")

class Guest extends Node3D:
	enum State { LOBBY, HIDING, HUNTING, ENDED }
	var state := State.LOBBY
	var game_build := 0
	var game_version := "dev"
	var loadout := {"angel": ["dash", "cherub"], "demon": ["possess", "fly"]}
	func skills_now() -> Dictionary: return loadout
	var map_data := {}
	var outfits := {"angel": {}, "demon": {}}
	var net
	var votes := []           # everything we were told about a vote
	var rounds := 0
	func worn_outfits() -> Dictionary: return outfits
	func in_online_round() -> bool: return false
	func map_pending() -> bool: return false
	func take_map(m, _text, then) -> void:
		map_data = m
		then.call()
	func online_next_round(_k, _s, _n, _l) -> void: pass
	func online_vote_open(cards, counts) -> void: votes.append(["open", cards, counts])
	func online_vote_count(counts) -> void: votes.append(["count", counts])
	func online_vote_done(card, end, counts) -> void: votes.append(["done", card, end, counts])
	func online_round_start(_s, _r, _p, _ph, _t) -> void: rounds += 1
	func online_lobby(_n, _p) -> void: pass
	func online_scoreboard(_r) -> void: pass
	func online_phase(_p, _s) -> void: pass
	func online_count(_n) -> void: pass
	func online_round_end(_m) -> void: pass
	func online_back_to_lobby() -> void: pass
	func online_disconnected(_m) -> void: pass
	func house_told(_d) -> void: pass
	func ask_password(_wrong) -> void: pass
	func set_bonuses_changed(_l) -> void: pass
	func announce(_t) -> void: pass
	func fx(_k, _a) -> void: pass
	func apply_prop_state(_a, _b) -> void: pass
	func last(what: String) -> Array:
		for i in range(votes.size() - 1, -1, -1):
			if votes[i][0] == what:
				return votes[i]
		return []

const IN := ["res://maps/playground.json", "res://maps/ash_island.json", "res://maps/snowed_in.json", "res://maps/cloud_nine.json"]
var failures := 0
var port := 7863
var main
var net
var guests := []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = int(a.trim_prefix("--port="))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func wait_for(so: Callable, seconds := 15.0) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not so.call():
		if Time.get_ticks_msec() > until:
			return false
		await process_frame
	return true


func pause(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame


func join(who: String) -> Guest:
	var top := Node.new()
	top.name = "G%d_%d" % [guests.size(), Time.get_ticks_msec()]
	root.add_child(top)
	set_multiplayer(SceneMultiplayer.new(), top.get_path())
	var g := Guest.new()
	g.name = main.name
	g.game_build = main.game_build
	g.visible = false
	top.add_child(g)
	g.net = NetGame.new()
	g.net.name = "Net"
	g.net.main = g
	g.add_child(g.net)
	g.net.set_physics_process(false)
	guests.append(g)
	var had: int = net.peers.size()
	g.net.join("127.0.0.1", port, who)
	await wait_for(func(): return net.peers.size() == had + 1 and net._loaders() == 0)
	return g


func leave(g: Guest) -> void:
	var had: int = net.peers.size()
	g.net.leave()
	guests.erase(g)
	await wait_for(func(): return net.peers.size() == had - 1)
	g.get_parent().queue_free()


# A round played and over: everybody is back in the lobby.
func a_round() -> void:
	for g in guests:
		g.votes.clear()
	net.start_round()
	await wait_for(func(): return net.phase == "hiding")
	await pause(0.1)
	net.host_stop_round()
	await wait_for(func(): return net.phase == "lobby")


func all_told(what: String, is_so: Callable) -> bool:
	return await wait_for(func(): return guests.all(func(g): return not g.last(what).is_empty() and is_so.call(g.last(what))), 6.0)


func _run() -> void:
	while not main.booted:
		await process_frame
	_rules()
	_drawing()
	main.join_port = str(port)
	main.my_name = "Abe"
	main._settings.set_value("maps", "rotation", {"out": MapData.BUILT_IN.filter(func(p): return not p in IN), "in": [IN[0]]})
	main.next_map_how = MapVote.VOTE
	main._on_host_pressed()
	net = main.net
	net.hide_time = 600.0
	main._times_given = true
	await _vote()
	await _comings_and_goings()
	await _none_lost()
	await _draws()
	await _called_off()
	await _surprise()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	for g in guests:
		g.net.leave()
	quit(1 if failures > 0 else 0)


# ---------------------------------------------------------------- the rules by themselves

func _rules() -> void:
	var all := []
	for i in 6:
		all.append({"path": "in%d" % i, "name": "In %d" % i, "built_in": true})
	for i in 3:
		all.append({"path": "boat%d" % i, "name": "Boat %d" % i, "built_in": false})
	var paths := func(r): return MapVote.pot(MapVote.clean_rotation(r), all).map(func(m): return m["path"])
	check(paths.call({}) == ["in0", "in1", "in2", "in3", "in4", "in5"], "nothing chosen yet: all the game's own maps are in the pot, no community map")
	check(paths.call({"out": ["in0", "in1", "in2"], "in": ["boat1"]}) == ["in3", "in4", "in5", "boat1"], "the host takes three out and lets a boat in")
	check(paths.call({"out": ["in0", "in1", "in2", "in3"], "in": []}).size() == 6, "fewer than three left: all the game's own again")
	check(paths.call("nonsense").size() == 6 and paths.call({"out": 5, "in": [7, "boat0"]}).size() == 7, "a broken list in the settings is no harm")
	# (Dec 26: "Playground needs to be taken out of rotation")
	var real := MapData.list_maps().filter(func(m): return m["built_in"])
	var dealt := func(r): return MapVote.pot(MapVote.clean_rotation(r), real).map(func(m): return m["path"])
	check(real.size() == MapData.BUILT_IN.size() and dealt.call({}).size() == real.size() - 1 and not IN[0] in dealt.call({}), "the Playground is not in the pot, every other map of the game is (%d)" % dealt.call({}).size())
	check(not IN[0] in dealt.call({"out": MapData.BUILT_IN.slice(2)}) and dealt.call({"out": MapData.BUILT_IN.slice(2)}).size() == real.size() - 1, "...nor when fewer than three are left")
	check(IN[0] in dealt.call({"in": [IN[0]]}), "...unless the host puts a check mark on it")
	check(real.any(func(m): return m["path"] == IN[0]), "...and it is still on the list to pick by hand")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var six: Array = paths.call({})
	var ok := true
	var seen := {}
	for i in 400:
		var d := MapVote.deal(six, "in2", rng)
		ok = ok and d.size() == 3 and d[0] != d[1] and d[1] != d[2] and d[0] != d[2] and not "in2" in d
		for p in d:
			seen[p] = seen.get(p, 0) + 1
	check(ok and seen.size() == 5 and seen.values().min() > 180, "400 deals: three different maps, never the one just played, each about as often (%s)" % [seen.values()])
	check(MapVote.deal(["a", "b", "c"], "b", rng).size() == 3, "only three in the pot: the one just played is dealt too")

	var v := MapVote.new()
	v.chance.seed = 3
	v.open(["a", "b", "c"])
	check(v.counts() == [0, 0, 0] and v.cast(5, 1) and v.counts() == [0, 1, 0], "a vote counts")
	check(not v.cast(5, 1) and v.cast(5, 2) and v.counts() == [0, 0, 1], "the same card again is nothing new, another card moves the vote")
	check(not v.cast(6, 3) and not v.cast(6, -1) and v.counts() == [0, 0, 1], "there is no fourth card")
	v.cast(6, 0)
	v.cast(7, 0)
	check(v.result() == [0, MapVote.WON], "most votes win")
	v.forget(7)
	check(v.counts() == [1, 0, 1], "a player who leaves takes their vote along")
	var won := {}
	for i in 300:
		var r := v.result()
		won[r[0]] = won.get(r[0], 0) + 1
		ok = ok and r[1] == MapVote.TIE
	check(ok and won.keys().size() == 2 and not won.has(1) and won.values().min() > 110, "a tie: chance picks between the tied ones only, fairly (%s)" % won)
	v.open(["a", "b", "c"])
	won.clear()
	for i in 300:
		var r := v.result()
		won[r[0]] = won.get(r[0], 0) + 1
		ok = ok and r[1] == MapVote.NOBODY
	check(ok and won.size() == 3 and won.values().min() > 70, "nobody voted: chance picks from all three (%s)" % won)

	check(MapVote.read_cards([["res://maps/last_call.json", "Last Call", ""], ["", "Barrel Boulevard", "Pip"]]).map(func(c): return c["land"]) == ["amp", "harbor"], "a guest reads the cards it is sent")
	check(MapVote.read_cards([["C:/secret/x.json", "X", ""]])[0]["path"] == "", "...and a path that is no map of the game is not used")
	# two community maps have a card of the game's own, by their name (Dec 26): a guest is sent no more than that, and has the pictures
	var boats := MapVote.read_cards([["", "Battleground", "Pip"], ["", "Muffy's Holy Haven", "Juno"], ["", "Barrel Boulevard", "Pip"]])
	check(boats.map(func(c): return c["pic"]) == ["cards/battleground_1", "cards/holy_haven_1", ""], "a guest sees the pictures of the two community maps that have some")
	check(boats.all(func(c): return c["land"] == "harbor" and c["path"] == "") and boats.map(func(c): return c["under"]) == ["Community Harbor, by Pip", "Community Harbor, by Juno", "Community Harbor, by Pip"], "...in the harbor's frame, with who made them, as every community map")
	check(MapVote.read_cards([5]).is_empty() and MapVote.read_cards([["a", 3, ""]]).is_empty() and MapVote.read_cards([["", "x".repeat(500), ""]])[0]["name"].length() <= 40, "...and nonsense is refused, long names cut")
	check(MapVote.read_counts([1, 2, 3], 3) == [1, 2, 3] and MapVote.read_counts([1, 2], 3).is_empty() and MapVote.read_counts([1, "2", 3], 3).is_empty() and MapVote.read_counts([1, -2, 3], 3).is_empty(), "the same for the counts")


# The lights that run over the tied cards always stop on the winner, in time.
func _drawing() -> void:
	var ok := true
	for tied in [[0, 1], [0, 2], [1, 2], [0, 1, 2]]:
		for winner in tied:
			var steps := VoteScreen.draw_steps(tied, winner)
			var sum := 0.0
			for s in steps:
				sum += s[1]
				ok = ok and s[0] in tied
			ok = ok and steps[-1][0] == winner and absf(sum - MapVote.DRAW) < 0.001 and steps[-1][1] > steps[0][1] * 2.0
	check(ok, "the draw runs over the tied cards only, slows down, stops on the winner after %.1f s" % MapVote.DRAW)


# ---------------------------------------------------------------- with three players

func _vote() -> void:
	var ben: Guest = await join("Ben")
	var cal: Guest = await join("Cal")
	await pause(0.3)
	check(net.vote.state == MapVote.NOT_YET and ben.votes.is_empty() and main.vote_screen == null, "a fresh lobby: no vote")
	await a_round()
	check(await all_told("open", func(_m): return true), "a round over: everybody is sent the three cards")
	var cards: Array = ben.last("open")[1]
	var paths: Array = cards.map(func(c): return c[0])
	check(cards == cal.last("open")[1] and paths.size() == 3 and paths.all(func(p): return p in IN) and not main.map_path in paths, "...the same three, from the host's pot, not the map just played")
	var left: float = main.next_round.seconds_left()
	check(left > 28.0 and left <= 30.0, "the vote runs inside the countdown (%.1f s)" % left)
	await pause(0.1)
	var s: Control = main.vote_screen
	check(s != null and s.visible and s._on.size() == 3 and not main.next_round.visible, "the host sees the cards, and not the countdown's panel as well")

	await wait_for(func(): return s._on.all(func(c): return c.face_up()))
	s.pick(0)
	ben.net.send_vote(1)
	cal.net.send_vote(1)
	check(await all_told("count", func(m): return m[1] == [1, 2, 0]), "three votes: everybody is told how many each card has")
	check(s._on[1].count == 2 and s._on[0].mine, "...the host's screen shows them too, and which one was its own")
	await pause(0.3)
	cal.net.send_vote(2)
	check(await all_told("count", func(m): return m[1] == [1, 1, 1]), "one changes their mind")
	var words := str(ben.votes) + str(cal.votes)
	check(not ("Abe" in words or "Ben" in words or "Cal" in words) and ben.votes.filter(func(m): return m[0] == "count").all(func(m): return m.size() == 2), "nobody is ever told who voted for what")

	# what a changed copy of the game might send
	for junk in ["1", 3, -1, 1.0, [1], null, true, 1 << 40]:
		await pause(0.22)
		ben.net.vote_cast.rpc_id(1, junk)
	await pause(0.4)
	check(net.vote.counts() == [1, 1, 1], "junk votes are ignored")
	var told: int = cal.votes.size()
	for i in 60:
		ben.net.vote_cast.rpc_id(1, i % 3)
	await pause(0.5)
	var sum: int = net.vote.counts().reduce(func(a, b): return a + b, 0)
	check(sum == 3 and cal.votes.size() - told <= 3, "sixty clicks at once: still one vote, %d message(s) go out" % (cal.votes.size() - told))

	# voting closes with ten seconds left; the most votes win
	await pause(0.3)
	ben.net.send_vote(1)
	await pause(0.3)
	cal.net.send_vote(1)
	await wait_for(func(): return net.vote.counts() == [1, 2, 0])
	net._next_at = net.now() + MapVote.CLOSES + 0.4
	check(await all_told("done", func(m): return m[1] == 1 and m[2] == MapVote.WON and m[3] == [1, 2, 0]), "ten seconds left: voting closes, card two has won")
	ben.net.send_vote(0)
	await pause(0.3)
	check(ben.last("count").is_empty() or ben.votes[-1][0] == "done", "a vote after that comes to nothing")
	check(main.next_round.kind == main.next_round.HELD, "the countdown waits while the map comes")
	check(await wait_for(func(): return main.map_path == paths[1]), "the winning map is loaded")
	var called: String = cards[1][1]
	check(await wait_for(func(): return ben.map_data.get("name", "") == called and cal.map_data.get("name", "") == called), "...and everybody gets it")
	await wait_for(func(): return main.next_round.kind == main.next_round.COUNTING)
	left = main.next_round.seconds_left()
	check(left > 8.0 and left < MapVote.CLOSES + 0.01, "then the last ten seconds run (%.1f)" % left)   # (a hair over 10 is rounding)
	check(net.vote.state == MapVote.DONE and main.map_name(main.map_path) == called, "one vote, not a second one")
	check(await wait_for(func(): return main.vote_screen == null, 6.0), "the cards are gone by themselves")
	check(main._settings.get_value("maps", "last", "") != paths[1] or main._settings.get_value("maps", "home", "") == "", "a voted map is not the one the host's game starts with next time")
	for g in guests:
		g.net.send_ready(true)
	main.next_round.press()
	check(await wait_for(func(): return net.phase == "hiding"), "everybody ready: the round starts there")


# ---------------------------------------------------------------- late, early, gone

func _comings_and_goings() -> void:
	var cal: Guest = guests[1]
	await a_round()
	await all_told("open", func(_m): return true)
	guests[0].net.send_vote(2)
	cal.net.send_vote(2)
	await wait_for(func(): return net.vote.counts() == [0, 0, 2])
	var dee: Guest = await join("Dee")
	check(await wait_for(func(): return not dee.last("open").is_empty()), "somebody new in the middle of it gets the cards")
	check(dee.last("open")[1] == cal.last("open")[1] and dee.last("open")[2] == [0, 0, 2], "...with the votes so far")
	dee.net.send_vote(0)
	check(await wait_for(func(): return net.vote.counts() == [1, 0, 2]), "...and a vote of their own")
	await leave(dee)
	check(await wait_for(func(): return net.vote.counts() == [0, 0, 2]), "they leave, and their vote with them")
	check(await all_told("count", func(m): return m[1] == [0, 0, 2]), "...which everybody sees")

	# put aside, and back
	var s: Control = main.vote_screen
	check(s.visible and main.menus.z_index == s.BELOW, "nothing of the lobby shows through the cards")
	s.put_aside()
	await pause(0.1)
	main.menus.refresh()
	var after_all: BaseButton = main.menus.button("Vote for the\nnext map")
	check(main.menus.z_index == 0, "put aside: the lobby stands as it always does")
	check(not s.visible and main.menus.at("lobby") and main.menus.shows("lobby") and after_all != null and after_all.is_visible_in_tree(), "put aside: the lobby is back, with a button to vote after all")
	after_all.pressed.emit()
	await pause(0.1)
	check(s.visible, "...which brings the cards back")
	main.menus.go("wardrobe")
	await pause(0.1)
	check(not s.visible, "the cards never lie over the Wardrobe")
	main.menus.back()

	# below three players there is no countdown, and no vote
	await leave(cal)
	check(await wait_for(func(): return net.vote.state == MapVote.NOT_YET and main.vote_screen == null, 4.0), "down to two players: called off")
	check(guests[0].last("done")[1] == MapVote.CALLED_OFF, "...and the others know")
	cal = await join("Cal")
	check(await wait_for(func(): return net.vote.state == MapVote.OPEN and net.vote.counts() == [0, 0, 0]), "three again: a new vote from the start")

	# everybody ready: no waiting for the clock
	guests[0].net.send_vote(0)
	await wait_for(func(): return net.vote.counts() == [1, 0, 0])
	for g in guests:
		g.net.send_ready(true)
	main.next_round.press()
	check(await wait_for(func(): return net.vote.state != MapVote.OPEN, 3.0), "everybody ready: voting closes at once")
	check(net.vote.chosen == net.vote.cards[0], "...with the votes there are")
	await wait_for(func(): return main.map_path == net.vote.cards[0])


# ---------------------------------------------------------------- no vote gets lost

# As test_map_vote_net.sh plays it: a bot on the host votes as the cards come, one guest votes, one changes their mind, and
# a latecomer votes too.
func _none_lost() -> void:
	await wait_for(func(): return main.vote_screen == null)
	await a_round()
	await all_told("open", func(_m): return true)
	var s: Control = main.vote_screen
	s.pick(2)
	check(s.mine == -1 and net.vote.counts() == [0, 0, 0], "a card that is still face down can't be voted for, and the screen doesn't say so either")
	var bot = load("res://scripts/autobot.gd").new()
	bot.main = main
	bot.options = {"vote": "0"}
	guests[0].net.send_vote(1)
	var till := Time.get_ticks_msec() + 3000
	while net.vote.counts() != [1, 1, 0] and Time.get_ticks_msec() < till:
		bot._voting()
		await process_frame
	check(net.vote.counts() == [1, 1, 0] and s.mine == 0, "a bot that votes as the cards come is counted (%s)" % [net.vote.counts()])
	bot.free()
	guests[1].net.send_vote(2)
	guests[1].net.send_vote(1)   # (a slow line hands both over at once, however far apart the clicks were)
	check(await wait_for(func(): return net.vote.counts() == [1, 2, 0], 2.0), "two clicks that arrive together: the last one counts (%s)" % [net.vote.counts()])
	var dee: Guest = await join("Dee")
	check(net.vote.state == MapVote.OPEN and net.vote.counts() == [1, 2, 0], "somebody joins and loads the map: every vote is still there")
	dee.net.send_vote(1)
	dee.net.send_ready(true)
	check(await wait_for(func(): return net.vote.counts() == [1, 3, 0], 2.0), "...and theirs is added, ready or not")
	guests[1].net.send_vote(0)
	guests[1].net.send_vote(1)
	net._next_at = net.now() + MapVote.CLOSES
	check(await all_told("done", func(m): return m[1] == 1 and m[2] == MapVote.WON and m[3] == [1, 3, 0]), "all four are in the result (%s)" % [guests[0].last("done")])
	var won: String = net.vote.chosen
	await wait_for(func(): return main.map_path == won)
	await leave(dee)


# ---------------------------------------------------------------- a tie, and nobody

func _draws() -> void:
	await wait_for(func(): return main.vote_screen == null)
	await a_round()
	await all_told("open", func(_m): return true)
	guests[0].net.send_vote(0)
	guests[1].net.send_vote(2)
	await wait_for(func(): return net.vote.counts() == [1, 0, 1])
	net._next_at = net.now() + MapVote.CLOSES
	check(await all_told("done", func(m): return m[1] in [0, 2] and m[2] == MapVote.TIE), "a tie: chance picks one of the two")
	var card: int = guests[0].last("done")[1]
	check(guests[1].last("done")[1] == card and net.vote.chosen == net.vote.cards[card], "...the same one for everybody, before the cards start to flash")
	await pause(MapVote.DRAW + 0.4)
	check(main.vote_screen != null and main.vote_screen._on[card].end == "won" and "wins the draw" in main.vote_screen._says.text, "the draw ends on it (\"%s\")" % (main.vote_screen._says.text if main.vote_screen != null else ""))
	check(await wait_for(func(): return main.map_path == net.vote.cards[card]), "and that is where it goes")

	await wait_for(func(): return main.vote_screen == null)
	await a_round()
	await all_told("open", func(_m): return true)
	net._next_at = net.now() + MapVote.CLOSES
	check(await all_told("done", func(m): return m[2] == MapVote.NOBODY and m[3] == [0, 0, 0]), "nobody voted: chance picks")
	check(await wait_for(func(): return main.map_path == net.vote.chosen), "...and that map is loaded")


# ---------------------------------------------------------------- the host has other ideas

func _called_off() -> void:
	await wait_for(func(): return main.vote_screen == null)
	await a_round()
	await all_told("open", func(_m): return true)
	guests[0].net.send_vote(0)
	await wait_for(func(): return net.vote.counts() == [1, 0, 0])
	var other: String = IN.filter(func(p): return not p in net.vote.cards)[0]
	main.pick_map(other)
	check(await wait_for(func(): return main.map_path == other), "the host picks a map by hand after all")
	check(await all_told("done", func(m): return m[1] == MapVote.CALLED_OFF) and net.vote.state == MapVote.DONE, "...so the vote is called off")
	check(main._settings.get_value("maps", "last", "") == other, "...and that one is remembered")
	await wait_for(func(): return main.next_round.kind == main.next_round.COUNTING)
	await pause(0.5)
	check(net.vote.state == MapVote.DONE and main.map_path == other, "...for this round")

	await a_round()
	await all_told("open", func(_m): return true)
	main.next_map_how = MapVote.PICK
	main.host_settings_changed()
	check(await all_told("done", func(m): return m[1] == MapVote.CALLED_OFF), "switched to \"I pick\" in the middle of it: called off")
	await a_round()
	await wait_for(func(): return main.next_round.kind == main.next_round.COUNTING)
	await pause(0.4)
	check(guests.all(func(g): return g.votes.is_empty()) and main.map_path == other, "\"I pick\": no vote, the map stays")

	# with the countdown off there is nothing to vote in
	main.next_map_how = MapVote.VOTE
	main.host_settings_changed()
	net.set_next_round(false, 30.0)
	await a_round()
	await pause(0.4)
	check(net.vote.state == MapVote.NOT_YET and guests.all(func(g): return g.votes.is_empty()), "no countdown, no vote")
	net.set_next_round(true, 10.0)
	await wait_for(func(): return net.vote.state == MapVote.OPEN)
	check(net._next_at - net.now() > MapVote.CLOSES + MapVote.LEAST - 1.0, "a very short countdown is made long enough to vote")

	# a map that is somebody's own: the others learn its name, not where it lies
	var mine := MapData.user_path_for("Vote Boat", false)
	var m := MapData.empty_map("Vote Boat")
	m["author"] = "Pip"
	MapData.save_file(m, mine)
	main._settings.set_value("maps", "rotation", {"out": MapData.BUILT_IN.filter(func(p): return not p in [IN[0], IN[2]]), "in": [mine, IN[0]]})
	main.change_map(IN[1])
	await a_round()
	await all_told("open", func(_m): return true)
	var cards: Array = guests[0].last("open")[1]
	check(cards.any(func(c): return c == ["", "Vote Boat", "Pip"]) and not "user://" in str(cards) and not ".json" in str(cards.filter(func(c): return c[1] == "Vote Boat")), "a community map in the pot: its name and maker are sent, never its place on the host's PC")
	DirAccess.remove_absolute(mine)


func _surprise() -> void:
	main.next_map_how = MapVote.SURPRISE
	main.host_settings_changed()
	main._settings.set_value("maps", "rotation", {"out": MapData.BUILT_IN.filter(func(p): return not p in IN), "in": [IN[0]]})
	var was: String = main.map_path
	await a_round()
	check(await wait_for(func(): return main.map_path != was) and main.map_path in IN, "\"A surprise\": another map from the pot is there after the round")
	check(guests.all(func(g): return g.last("open").is_empty()) and main.vote_screen == null, "...without a vote")
	check(await wait_for(func(): return guests.all(func(g): return g.map_data.get("name", "") == main.map_data["name"])), "...and everybody gets it")
	was = main.map_path
	await wait_for(func(): return main.next_round.kind == main.next_round.COUNTING)
	await pause(0.4)
	check(main.map_path == was, "...once a round")
