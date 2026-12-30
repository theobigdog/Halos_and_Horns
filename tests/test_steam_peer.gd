# Online play over Steam (scripts/steam_peer.gd, steam_api.gd).
#   godot --headless -s res://tests/test_steam_peer.gd             about a minute
#   ... -- --only=lobby     only the part without Steam     --only=lines   Steam's own lines     --only=still   the standstills
#
# Two halves. The lobby rules run against a stand-in (fake_steam.gd), so they need neither the plugin nor Steam. The lines
# themselves are Steam's own, by plain address on this PC (Steam won't connect an account to itself): that half needs Steam
# running and HH_STEAM_PLUGIN=<.../steam.gdextension>, and is skipped without. Steam's relay itself is in neither: that
# takes two PCs with two accounts.
extends SceneTree

const NetGame = preload("res://scripts/net_game.gd")
const SteamPeer = preload("res://scripts/steam_peer.gd")
const SteamApi = preload("res://scripts/steam_api.gd")
const RP = preload("res://relay/relay_protocol.gd")
const FakeSteam = preload("res://tests/fake_steam.gd")
const Moderation = preload("res://scripts/moderation.gd")

const STILL_MS := 12500
const DROP_MS := 5000   # (Steam's patience in the second half: shorter than the standstills, so Steam itself must be keeping the line)

var failures := 0
var opts := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		opts[kv[0]] = kv[1] if kv.size() > 1 else "true"
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _until(peers: Array, cond: Callable, ms := 4000) -> bool:
	var end := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < end:
		for p in peers:
			p.poll()
		if cond.call():
			return true
		await process_frame
	return false


func _wait(peers: Array, ms: int) -> void:
	await _until(peers, func(): return false, ms)


func _say(p: SteamPeer, to: int, text: String, mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE) -> void:
	p.set_target_peer(to)
	p.transfer_mode = mode
	p.put_packet(text.to_utf8_buffer())


func _hear(p: SteamPeer) -> Array:
	var out := []
	while p.get_available_packet_count() > 0:
		out.append(p.get_packet().get_string_from_utf8())
	return out


func _in(p: SteamPeer) -> bool:
	return p.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _out(p: SteamPeer) -> bool:
	return p.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED


func _run() -> void:
	if opts.has("role"):
		await _child(opts["role"], opts["at"])
		quit()
		return
	if OS.get_environment("HH_BY_HAND") != "":   # (a copy _command_lines started, with the command line it is asked about)
		print("BY HAND %s %s" % [load("res://scripts/main.gd")._played_by_hand(), OS.get_cmdline_user_args()])
		quit()
		return
	if opts.get("only", "lobby") == "lobby":
		await _command_lines()
		await _no_steam()
		await _lobbies()
		await _the_code()
		await _one_seat()
		await _lost_lobby()
		await _accounts()
	if opts.get("only", "lines") in ["lines", "still"]:
		if SteamApi.start():
			if not opts.has("only") or opts.only == "lines":
				await _lines()
			if not opts.has("only") or opts.only == "still":
				await _standstills()
			SteamApi.stop()
		else:
			print("SKIPPED  the lines over Steam itself: %s" % SteamApi.trouble)
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)


# ---------- what starts it ----------

# Playing over Steam is playing, not a test: the map in slices, the Tutorial offered, full screen (main._map_can_wait).
func _command_lines() -> void:
	for l: String in ["", "--steam", "--steam=127.0.0.1:27916", "+connect_lobby 109775240000000001", "--steam +connect_lobby 109775240000000001",
			"+connect_lobby 109775240000000001 --steam"]:
		check(SteamApi.only_steam(l.split(" ", false)), "somebody playing: \"%s\"" % l)
	for l: String in ["--host-steam", "--steam --autobot", "--steam --name=Bo", "--steam --practice", "--join=KX4PZ --steam", "--steams", "+connect_lobby 1 --host",
			"--host", "--host-relay --relay=127.0.0.1", "--check-bodies", "109775240000000001"]:
		check(not SteamApi.only_steam(l.split(" ", false)), "a test or a tool: \"%s\"" % l)
	# ...and main.gd really asks, about the command line the game was really started with (Steam puts its own words wherever it likes).
	OS.set_environment("HH_BY_HAND", "1")
	var lobby := ["+connect_lobby", "109775240000000001"]
	var jobs := []
	for want: Array in [[true, lobby + ["--", "--steam"] + lobby], [false, ["--", "--steam", "--name=Bo"]]]:
		var out := []
		var args: Array = ["--headless", "--quit-after", "600", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tests/test_steam_peer.gd"] + want[1]
		var t := Thread.new()
		t.start(func(): OS.execute(OS.get_executable_path(), args, out, true))
		jobs.append([t, want, out])
	for j: Array in jobs:
		while j[0].is_alive():
			await process_frame
		j[0].wait_to_finish()
		check(("BY HAND %s" % j[1][0]) in str(j[2]), "a game started with \"%s\" %s" % [" ".join(j[1][1]), "is somebody playing" if j[1][0] else "is a test"])
	OS.unset_environment("HH_BY_HAND")


# ---------- without Steam ----------

class NoSteam extends Object:
	var says := 2
	func steamInitEx(_app: int, _own: bool) -> Dictionary:
		return {"status": says, "verbal": "no"}


func _no_steam() -> void:
	var plugin := OS.get_environment("HH_STEAM_PLUGIN")
	OS.unset_environment("HH_STEAM_PLUGIN")
	var p := SteamPeer.new()
	check(p.host("1", 4) != OK and "without its Steam files" in p.refusal and _out(p), "no plugin: hosting says so (\"%s\")" % p.refusal)
	p = SteamPeer.new()
	check(p.join("KX4PZ") != OK and p.refusal != "" and _out(p), "...and so does joining")
	p.poll()
	p.close()
	check(p.get_unique_id() == 0 and p.quiet_ms() == 0, "...and the peer that never started can be polled and closed")
	var off := NoSteam.new()
	Engine.register_singleton("Steam", off)
	p = SteamPeer.new()
	check(p.host("1", 4) != OK and p.refusal.begins_with("Steam isn't running"), "Steam not running: \"%s\"" % p.refusal)
	off.says = 1
	p = SteamPeer.new()
	check(p.join("KX4PZ") != OK and "signed in" in p.refusal, "Steam won't have us: \"%s\"" % p.refusal)
	Engine.unregister_singleton("Steam")
	off.free()
	if plugin != "":
		OS.set_environment("HH_STEAM_PLUGIN", plugin)


# ---------- the lobby rules, with a stand-in ----------

func _player(world: FakeSteam.World, account: int) -> SteamPeer:
	var p := SteamPeer.new()
	p.steam = FakeSteam.new(world, account)
	p.look_for_ms = 1500
	p.knock_ms = 700
	p.answer_ms = 700
	return p


func _lobbies() -> void:
	var w := FakeSteam.World.new()
	w.found_after_ms = 1200
	w.members_late_ms = 300
	var host := _player(w, 1001)
	var codes := []
	host.room_opened.connect(func(c): codes.append(c))
	host.host("build-7", 2)
	await _until([host], func(): return host.room_code != "")
	var code := host.room_code
	check(_in(host) and codes == [code] and RP.normalize_code(code) == code, "the host's room opens with a code like the relay's (%s)" % code)
	var lobby: Dictionary = w.lobbies.values()[0]
	check(lobby.data == {"game": "halos-and-horns", "build": "build-7", "letters": code.left(2)}, "the lobby says the game, the build and two letters of the code, and nothing else (%s)" % str(lobby.data))
	check(lobby.type == 3 and lobby.limit > 3, "...isn't offered in friends' lists, and has seats to spare, or Steam wouldn't find a full game")
	# (somebody else's lobbies on the same test app)
	var other := FakeSteam.new(w, 9)
	for data: Dictionary in [{"game": "another-game", "letters": code.left(2)}, {"game": "halos-and-horns", "letters": "??"}]:
		other.createLobby(2, 8)
		w.lobbies.values()[-1].data = data
		w.lobbies.values()[-1].from = 0

	var ava := _player(w, 1002)
	ava.steam.ready_at = Time.get_ticks_msec() + 2500   # (Steam has only just started: connecting now would fail)
	ava.join(code)
	ava._on_found([w.lobbies.keys()[-1]])   # (a late answer to some earlier search: the other one's lobby)
	await _until([host, ava], func(): return _in(ava) and host._clients.size() == 1, 6000)
	check(_in(ava) and host._clients.keys() == [ava.get_unique_id()], "a friend joins with the code, and both ends agree on their number")
	var search: Dictionary = ava.steam.asked[0]
	check(ava.steam.asked.size() >= 2 and search == {"game": ["halos-and-horns", 0], "letters": [code.left(2), 0], "(distance)": 3}, "...by searching the whole world for our game and those letters, again until it was there (%d searches), whatever the build" % ava.steam.asked.size())
	check(lobby.members.keys() == [1001], "...and once she's in she is out of the lobby again, where the others would see her account (%s)" % str(lobby.members.keys()))
	_say(ava, 1, "hi")
	await _wait([host, ava], 100)
	check(_hear(host) == ["hi"], "...and they can talk")

	var lost := _player(w, 1003)
	lost.join("QQQQQ")
	await _until([host, lost], func(): return _out(lost))
	check(lost.refusal.begins_with("No game with that room code"), "a wrong code: \"%s\"" % lost.refusal)

	var stranger := _player(w, 1004)   # (a made-up client that skips the lobby)
	stranger._begin(false)
	stranger._entered = true
	stranger._conn = stranger.steam.connectP2P(1001, 0, {})
	await _until([host, stranger], func(): return _out(stranger))
	check(host._clients.size() == 1 and "couldn't find you" in stranger.refusal, "somebody who isn't in the lobby isn't let in (\"%s\")" % stranger.refusal)

	var ben := _player(w, 1005)
	ben.join(code)
	await _until([host, ava, ben], func(): return _in(ben))
	var cal := _player(w, 1006)
	cal.join(code)
	await _until([host, ava, ben, cal], func(): return _out(cal))
	check(_in(ben) and host._clients.size() == 2 and cal.refusal == "That game is full.", "a full game: \"%s\"" % cal.refusal)
	check(not lobby.members.has(1006), "...and they're out of its lobby again")

	var mine := _player(w, 1001)
	mine.join(code)
	await _until([host, mine], func(): return _out(mine))
	check("your own Steam account" in mine.refusal, "your own game: \"%s\"" % mine.refusal)
	if not lobby.members.has(1001):   # (the stand-in keeps one place an account)
		lobby.members = {1001: 0}

	# Steam's queue is full for a moment: nothing that must arrive is lost or out of order.
	host.steam.full_queue = 5
	for i in 8:
		_say(host, ava.get_unique_id(), "m%d" % i)
	await _wait([host, ava, ben], 200)
	var got := _hear(ava)
	check(got == ["m0", "m1", "m2", "m3", "m4", "m5", "m6", "m7"], "no room in Steam's queue for a moment: all of it arrives, in order (%s)" % str(got))
	# One position overtakes another on the way.
	for i in 3:
		_say(host, ava.get_unique_id(), "p%d" % i, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED)
	var box: Array = w.lines[ava._conn].box
	box.push_front(box.pop_back())
	await _wait([ava], 100)
	got = _hear(ava)
	check(got == ["p2"], "a position that was overtaken on the way is dropped (%s)" % str(got))

	# A kick is a kick: a game that takes no notice of BYE loses its line all the same. What was said just before is read first.
	var line: int = host._lines[ben.get_unique_id()]
	_say(host, ben.get_unique_id(), "because")
	host.disconnect_peer(ben.get_unique_id())
	check(not w.lines.has(line), "a kick closes the line for good")
	ben.poll()
	check(_hear(ben) == ["because"], "...the reason said just before it still gets there")
	await _until([ben], func(): return _out(ben))
	check(ben.refusal == "The host removed you from the game.", "...and they're told: \"%s\"" % ben.refusal)

	# The host's game hangs: given up on in the end. (Its line stays up: that's Steam's own doing.)
	ava.give_up_ms = 1500
	await _until([ava], func(): return _out(ava))
	check(ava.ended.begins_with("The host's connection was lost") or ava.ended.begins_with("The connection was lost"), "a host that has hung: \"%s\"" % ava.ended)
	check(NetGame._relay_trouble(ava, "?") == ava.ended, "...which is what the menu says")
	host.close()
	check(not w.lobbies.values().any(func(l): return l.members.has(1001) or l.members.has(1002)), "everybody has left the lobby")
	check(w.doors.is_empty(), "...and the host's door is shut")

	var quiet := _player(w, 1007)
	quiet.steam.silent = true
	quiet.host("1", 2)
	await _until([quiet], func(): return _out(quiet))
	check(quiet.refusal.begins_with("Steam isn't answering"), "Steam says nothing, hosting: \"%s\"" % quiet.refusal)
	quiet = _player(w, 1008)
	quiet.steam.silent = true
	quiet.join("KX4PZ")
	await _until([quiet], func(): return _out(quiet))
	check(quiet.refusal.begins_with("Steam isn't answering"), "...and joining")
	var dropped := _player(w, 1010)
	dropped.host("1", 2)
	await _until([dropped], func(): return _in(dropped))
	dropped = null   # (never closed)
	check(not w.lobbies.values().any(func(l): return l.members.has(1010)), "a host that's thrown away leaves no lobby open behind it")
	_forget(w)
	check(SteamPeer._no_ids("lost 76000000000000000 at 27016") == "lost # at 27016", "nobody's Steam id goes in the log")


func _forget(w: FakeSteam.World) -> void:
	for a: FakeSteam in w.accounts.values():   # (they hold each other)
		a._news.clear()
	w.accounts.clear()
	w.lines.clear()


# A host with its room open.
func _room(w: FakeSteam.World, account: int, seats := 4) -> SteamPeer:
	var p := _player(w, account)
	p.host("build-7", seats)
	await _until([p], func(): return p.room_code != "")
	return p


# Another code with the same first letters.
func _nearly(code: String, i := 0) -> String:
	var rest := RP.CODE_CHARS[i] + RP.CODE_CHARS[0] + RP.CODE_CHARS[1]
	return code.left(2) + rest if code.right(3) != rest else code.left(2) + RP.CODE_CHARS[i] + RP.CODE_CHARS[1] + RP.CODE_CHARS[0]


# ---------- the code is only ever said to the host ----------

func _the_code() -> void:
	var w := FakeSteam.World.new()
	var host := await _room(w, 2001)
	var second := await _room(w, 2002)
	second.room_code = _nearly(host.room_code, 3)   # (two rooms whose codes begin alike)
	w.lobbies[second._lobby].data.letters = host.room_code.left(2)
	var ava := _player(w, 2003)
	var ben := _player(w, 2004)
	ava.join(host.room_code)
	ben.join(second.room_code)
	await _until([host, second, ava, ben], func(): return _in(ava) and _in(ben), 6000)
	check(_in(ava) and _in(ben) and host._clients.keys() == [ava.get_unique_id()] and second._clients.keys() == [ben.get_unique_id()], "two rooms whose codes begin alike: each code gets into its own")
	check(ava.account_of(1) == 2001 and ben.account_of(1) == 2002 and host.account_of(ava.get_unique_id()) == 2003, "...and each end knows the other's account")
	check(host.account_of(0) == 0 and host.account_of(12345) == 0 and ava.account_of(77) == 0, "...and nobody's for a number it doesn't know")

	# Nothing in the lobby is enough to get in: whoever joins with what it says is asked for the rest.
	var data: String = str(w.lobbies[host._lobby].data)
	check(not host.room_code in data and not second.room_code in str(w.lobbies[second._lobby].data), "the lobby doesn't say the code")
	var mute := _player(w, 2005)   # (in the lobby, with a line, and says nothing)
	mute._begin(false)
	mute.steam.joinLobby(host._lobby)
	mute._lobby = host._lobby
	mute._entered = true
	mute._conn = mute.steam.connectP2P(2001, 0, {})
	mute._called_at = Time.get_ticks_msec()
	mute._lines[1] = mute._conn   # (so that it doesn't say the code when the line is up)
	mute._heard_at = Time.get_ticks_msec()
	var before := host._clients.size()
	await _until([host, mute], func(): return host._ids.values().has(0), 1000)
	check(host._ids.values().has(0) and host._clients.size() == before, "a line that is up isn't a player yet")
	await _until([host, mute], func(): return not host._ids.values().has(0), 2000)
	check(not host._ids.values().has(0) and host._clients.size() == before, "...and one that never says the code is closed")

	# Guessing.
	var bad := []
	for i in 7:
		var eve := _player(w, 2006)
		eve.join(_nearly(host.room_code, 5 + i))
		await _until([host, second, eve], func(): return _out(eve), 4000)
		bad.append(eve.refusal)
	check(bad.slice(0, 5).all(func(b): return b.begins_with("No game with that room code")), "a wrong code with the right first letters: \"%s\"" % bad[0])
	check(bad[5].begins_with("Too many wrong room codes") and bad[6] == bad[5], "...and after %d of them the host stops listening: \"%s\"" % [SteamPeer.TRIES, bad[5]])
	var taken: int = w.taken.filter(func(t): return t == [2001, 2006]).size()
	check(taken == 5, "...without even taking the line (%d taken)" % taken)
	var eve := _player(w, 2006)
	eve.join(host.room_code)
	await _until([host, second, eve], func(): return _out(eve) or _in(eve), 4000)
	check(_out(eve), "...not even for the right one")
	host._tries[2006] = [0.0, Time.get_ticks_msec() - int(SteamPeer.TRY_BACK_S * 1000) - 50]
	eve = _player(w, 2006)
	eve.join(host.room_code)
	await _until([host, second, eve], func(): return _out(eve) or _in(eve), 4000)
	check(_in(eve), "...till a while has gone by (%d s)" % SteamPeer.TRY_BACK_S)

	# A room whose game stands still doesn't hold up whoever wants into another.
	w.deaf[2002] = true
	var fay := _player(w, 2007)
	fay.next_room_ms = 400
	fay._asked[second._lobby] = 0
	fay._rooms.append(second._lobby)   # (it is asked first)
	fay.join(host.room_code)
	await _until([host, fay], func(): return _in(fay), 6000)
	check(_in(fay) and host._clients.has(fay.get_unique_id()), "a room that doesn't answer is passed over for the next with those letters")
	host.close()
	second.close()
	_forget(w)


# ---------- one seat for each account ----------

func _one_seat() -> void:
	var w := FakeSteam.World.new()
	var host := await _room(w, 3001, 2)
	var first := _player(w, 3002)
	first.join(host.room_code)
	await _until([host, first], func(): return _in(first))
	var old_id := first.get_unique_id()
	var gone := []
	host.peer_disconnected.connect(func(id): gone.append(id))
	var steam: FakeSteam = first.steam   # (the game was started again: the same Steam account)
	var again := SteamPeer.new()
	again.steam = steam
	again.look_for_ms = 1500
	again.join(host.room_code)
	await _until([host, first, again], func(): return _in(again) and _out(first), 5000)
	check(_in(again) and host._clients.keys() == [again.get_unique_id()] and gone == [old_id], "the same account joins again: it has one seat, the new one (%d in)" % host._clients.size())
	check("joined this game again" in first.ended, "...and the older game is told why it ended: \"%s\"" % first.ended)
	host.close()
	_forget(w)


# ---------- the room outlives its lobby ----------

func _lost_lobby() -> void:
	var w := FakeSteam.World.new()
	var host := _player(w, 4001)
	host.room_look_ms = 100
	var codes := []
	host.room_opened.connect(func(c): codes.append(c))
	host.host("build-7", 4)
	await _until([host], func(): return host.room_code != "")
	var ava := _player(w, 4002)
	ava.join(host.room_code)
	await _until([host, ava], func(): return _in(ava))
	var old := host._lobby
	host.steam.drops_out()
	await _until([host, ava], func(): return host._lobby not in [0, old], 3000)
	check(host._lobby not in [0, old] and w.lobbies.get(host._lobby, {"data": {}}).data.get("letters", "") == host.room_code.left(2), "the lobby is lost: the host opens another for the same code")
	check(codes == [host.room_code] and _in(ava) and _in(host), "...the room isn't announced twice, and nobody in the game notices")
	var ben := _player(w, 4003)
	ben.join(host.room_code)
	await _until([host, ava, ben], func(): return _in(ben))
	check(_in(ben) and host._clients.size() == 2, "...and somebody with the code still finds it")
	var now: int = host._lobby
	await _wait([host, ava, ben], 600)
	check(host._lobby == now and w.lobbies.size() == 1, "...one that is fine is left alone (%d open)" % w.lobbies.size())
	host.steam.silent = true   # (and while Steam says nothing it asks again, now and then)
	host.steam.drops_out()
	await _wait([host, ava, ben], 1500)
	check(_in(host) and _in(ava) and _in(ben), "Steam gone altogether: the game goes on")
	host.steam.silent = false
	await _until([host, ava, ben], func(): return w.lobbies.size() == 1, 3000)
	check(w.lobbies.size() == 1, "...and the room can be found again once Steam is back")
	host.close()
	_forget(w)


# ---------- bans, kicks and places go by the account ----------

# As much of the game as net_game.gd needs to host and join.
class Game extends Node:
	var game_build := "build-7"
	var game_version := "0"
	var loadout := {"angel": {}, "demon": {}}
	func skills_now() -> Dictionary: return loadout
	var ended := ""
	func worn_outfits() -> Dictionary:
		return {}
	func online_room_code(_code: String) -> void:
		pass
	func online_lobby(_names: Array, _phase: String) -> void:
		pass
	func online_disconnected(why: String) -> void:
		ended = why
	func online_scoreboard(_rows: Array) -> void:
		pass


# (nothing is really sent: only whose line it is matters)
class Wire extends MultiplayerAPIExtension:
	var line: MultiplayerPeer
	func _get_multiplayer_peer() -> MultiplayerPeer:
		return line
	func _set_multiplayer_peer(p: MultiplayerPeer) -> void:
		line = p
	func _rpc(_peer: int, _object: Object, _method: StringName, _args: Array) -> Error:
		return OK


func _net(api: MultiplayerAPI) -> Node:
	var net := NetGame.new()
	net.main = Game.new()
	net.add_child(net.main)
	root.add_child(net)
	net.set_process(false)
	net.set_physics_process(false)
	set_multiplayer(api, net.get_path())
	return net


func _accounts() -> void:
	Moderation.BANS_PATH = "user://bans_steam_test.cfg"
	Moderation.SafeFile.forget(Moderation.BANS_PATH)
	Moderation._bans_from = ""
	var w := FakeSteam.World.new()
	var host := await _room(w, 5001)
	var net := _net(Wire.new())
	net.multiplayer.multiplayer_peer = host
	host.may_come = net._may_come
	var src := FileAccess.get_file_as_string("res://scripts/net_game.gd")
	check("peer.may_come = _may_come" in src.split("func _host_room(")[1].split("\nfunc ")[0], "a host over Steam asks net_game.gd who may come in")
	var banned_key := Moderation.key("steam", "5002")
	Moderation.ban("Somebody", [banned_key], "a test")
	net._back_at[Moderation.key("steam", "5003")] = net.now() + 25.0
	net._out_of_room[Moderation.key("steam", "5004")] = true
	var said := {}
	for account in [5002, 5003, 5004]:
		var p := _player(w, account)
		p.join(host.room_code)
		await _until([host, p], func(): return _out(p) or _in(p), 4000)
		said[account] = p.refusal
	check(said[5002] == "The host doesn't want you in this game." and said[5004] == said[5002], "a banned account, and one that was put out of this room for good: \"%s\"" % said[5002])
	check(said[5003].begins_with("You were kicked. You can come back in 2"), "...one that was kicked a moment ago: \"%s\"" % said[5003])
	check(w.taken.is_empty(), "...and the host never takes their lines (%s)" % str(w.taken))

	var ava := _player(w, 5005)
	var guest := _net(SceneMultiplayer.new())
	ava.join(host.room_code)
	guest._join_room(ava, OK, host.room_code, "Ava", "no")
	await _until([host, ava], func(): return _in(ava) and " " in guest._my_place.game, 4000)
	var id := ava.get_unique_id()
	w.names[5005] = "Ava of Steam"
	w.names_late_ms = 300
	check(host.name_of(id) == "", "Steam is asked what they are called: nothing yet")
	await _wait([host, ava], 400)
	check(host.name_of(id) == "Ava of Steam", "...and then what it calls them (\"%s\")" % host.name_of(id))
	w.names.clear()
	check(host.name_of(id) == "" and host.name_of(12345) == "", "...and \"\" for somebody it doesn't know, or nobody")
	check(net._keys_of(id, {"who": "%032x" % 7}) == [Moderation.key("steam", "5005")], "over Steam a player's key is their account, whatever their game says it is")
	check(not guest._with_places({}).has("who"), "...so their game doesn't say")
	check(guest._my_place.game == host.room_code + " " + Moderation.key("steam", "5001"), "...and a place kept for a crash belongs to the code and the host's account")
	net._back_at.clear()
	net._out_of_room.clear()
	Moderation.unban(0)
	check(net._may_come(5002) == 0 and net._may_come(5003) == 0, "...once that's over they may come in")
	# (without Steam nothing has changed)
	net.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	guest.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	check(net._keys_of(5, {"who": "%032x" % 7}).has(Moderation.key("install", "%032x" % 7)) and guest._with_places({}).has("who"), "without Steam it is still the copy of the game")
	ava.close()
	host.close()
	net.queue_free()
	guest.queue_free()
	for i in 3:
		await process_frame
	Moderation.SafeFile.forget(Moderation.BANS_PATH)
	_forget(w)


# ---------- the lines themselves, by address ----------

# An address nobody is using.
func _free() -> String:
	var probe := PacketPeerUDP.new()
	probe.bind(0, "127.0.0.1")
	var port := probe.get_local_port()
	probe.close()
	return "127.0.0.1:%d" % port


func _guest(at: String) -> SteamPeer:
	var p := SteamPeer.new()
	p.join_at(at)
	return p


func _lines() -> void:
	var host := SteamPeer.new()
	var at := _free()
	host.host_at(at, 3)
	await _until([host], func(): return host.room_code != "")
	check(_in(host), "a host by plain address")
	var ava := _guest(at)
	check(await _until([host, ava], func(): return _in(ava) and host._clients.size() == 1, 10000) and host._clients.has(ava.get_unique_id()), "a player joins it")
	if not _in(ava):
		return
	var id := ava.get_unique_id()
	host.limits.let_in(id)   # (as net_game.gd does once she has said hello: room_limits.gd)
	host.limits.may_build(id, Time.get_ticks_msec())

	# Every kind of message, both ways.
	var kinds := {"must arrive": MultiplayerPeer.TRANSFER_MODE_RELIABLE, "newest only": MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED, "any order": MultiplayerPeer.TRANSFER_MODE_UNRELIABLE}
	for kind: String in kinds:
		for way: Array in [[ava, host, 1, id], [host, ava, id, 1]]:
			var want := []
			for i in 200:
				want.append("%s %d" % [kind, i])
				_say(way[0], way[2], want[-1], kinds[kind])
			var got := []
			var modes := {}
			var froms := {}
			await _until([host, ava], func():
				while way[1].get_available_packet_count() > 0:
					modes[way[1].get_packet_mode()] = true
					froms[way[1].get_packet_peer()] = true
					got.append(way[1].get_packet().get_string_from_utf8())
				return got.size() >= 200, 2000)
			var whole := got == want if kind != "any order" else got.size() > 190
			check(whole and modes.keys() == [kinds[kind]] and froms.keys() == [way[3]], "200 of \"%s\" to the %s: %d came, as sent" % [kind, "host" if way[1] == host else "player", got.size()])

	# 250 KB, and then more at once than Steam's queue holds.
	var big := PackedByteArray()
	big.resize(250 * 1024)
	for i in big.size():
		big[i] = (i * 7 + i / 251) & 0xff
	for way: Array in [[ava, host, 1], [host, ava, id]]:
		var t := Time.get_ticks_msec()
		way[0].set_target_peer(way[2])
		way[0].transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
		way[0].put_packet(big)
		await _until([host, ava], func(): return way[1].get_available_packet_count() > 0)
		check(way[1].get_available_packet_count() == 1 and way[1].get_packet() == big, "250 KB to the %s, unchanged (%d ms)" % ["host" if way[1] == host else "player", Time.get_ticks_msec() - t])
	host.set_target_peer(id)
	for i in 24:
		big[0] = i
		host.put_packet(big)
	var queued := not host._later.is_empty()
	var order := []
	await _until([host, ava], func():
		while ava.get_available_packet_count() > 0:
			order.append(ava.get_packet()[0])
		return order.size() >= 24, 15000)
	check(queued and order == range(24), "6 MB at once, more than the queue holds: all of it, in order (%d)" % order.size())
	await _wait([host, ava], 1200)
	check(host.ping_to(id) in range(0, 200) and ava.ping_to(1) in range(0, 200), "both know the ping (%d and %d ms)" % [host.ping_to(id), ava.ping_to(1)])

	# To everybody, and to everybody but one.
	var ben := _guest(at)
	await _until([host, ava, ben], func(): return _in(ben) and host._clients.size() == 2)
	_say(host, 0, "all")
	_say(host, -id, "not Ava")
	await _wait([host, ava, ben], 300)
	check(_hear(ava) == ["all"] and _hear(ben) == ["all", "not Ava"], "to everybody, and to everybody but one")

	# A full room (three can join).
	var cal := _guest(at)
	await _until([host, ava, ben, cal], func(): return _in(cal))
	var dee := _guest(at)
	await _until([host, ava, ben, cal, dee], func(): return _out(dee))
	check(_in(cal) and dee.refusal == "That game is full.", "one too many: \"%s\"" % dee.refusal)

	# A kick, and leaving on purpose.
	var bid := ben.get_unique_id()
	_say(host, bid, "because")
	host.disconnect_peer(bid)
	await _until([host, ben], func(): return ben.get_available_packet_count() > 0)
	check(_hear(ben) == ["because"], "a kick: the reason sent just before it is read first")
	await _until([host, ava, cal, ben], func(): return _out(ben))
	check(ben.refusal == "The host removed you from the game." and host.left_how(bid) == "removed" and host._clients.size() == 2, "...and then they're out (\"%s\")" % ben.refusal)
	var cid := cal.get_unique_id()
	var t0 := Time.get_ticks_msec()
	cal.close()
	var took := Time.get_ticks_msec() - t0
	await _until([host, ava], func(): return not host._clients.has(cid))
	check(host.left_how(cid) == "left" and took < SteamPeer.LAST_WORDS_MS, "a player who leaves is logged as leaving (%s; saying so took %d ms)" % [host.left_how(cid), took])
	host.close()
	await _until([ava], func(): return _out(ava))
	check(ava.ended == "The host left the game.", "the host leaves: \"%s\"" % ava.ended)


# Games of their own (this same script, --role=...), so that one end can stand still while the other doesn't.
func _standstills() -> void:
	SteamApi.steam.setGlobalConfigValueInt32(SteamApi.TIMEOUT_CONNECTED, DROP_MS)
	var host := SteamPeer.new()
	var at := _free()
	host.host_at(at, 4)
	await _until([host], func(): return host.room_code != "")
	var pids := []
	var who := {}   # role -> player id
	for role in ["still", "talker", "vanish"]:
		pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
				"--log-file", ProjectSettings.globalize_path("user://steam_%s.log" % role), "-s", "res://tests/test_steam_peer.gd", "--", "--role=" + role, "--at=" + at]))
	var said := {}   # role -> what it said
	var listen := func():
		while host.get_available_packet_count() > 0:
			var from := host.get_packet_peer()
			var words := host.get_packet().get_string_from_utf8()
			if words.begins_with("I am "):
				who[words.trim_prefix("I am ")] = from
			for r in who:
				if who[r] == from:
					said.get_or_add(r, []).append(words)
	await _until([host], func():
		listen.call()
		return who.size() == 3, 30000)
	check(who.size() == 3, "three games of their own have joined (%s)" % str(who.keys()))
	if who.size() < 3:
		for pid in pids:
			OS.kill(pid)
		return

	# One stands still, one is gone without a word (a crash).
	_say(host, who["still"], "stand still")
	_say(host, who["vanish"], "vanish")
	var t := Time.get_ticks_msec()
	var gone_after := [-1]
	var n := [0]
	await _until([host], func():
		listen.call()
		if n[0] < 100:
			n[0] += 1
			_say(host, who["still"], "word %d" % n[0])
		if gone_after[0] < 0 and not host._clients.has(who["vanish"]):
			gone_after[0] = Time.get_ticks_msec() - t
		return said["still"].size() > 1, STILL_MS + 8000)
	check(host._clients.has(who["still"]) and Time.get_ticks_msec() - t >= STILL_MS, "a player whose game stood still for %.1f s is still in (Steam gives up after %.0f)" % [STILL_MS / 1000.0, DROP_MS / 1000.0])
	check(said["still"].slice(1) == ["back, heard 100 in order: true"], "...and has everything said meanwhile (%s)" % str(said["still"].slice(1)))
	check(gone_after[0] > 0 and host.left_how(who["vanish"]).begins_with("connection lost"), "one who vanishes is logged as lost, after %.1f s (%s)" % [gone_after[0] / 1000.0, host.left_how(who["vanish"])])

	# The host stands still.
	_say(host, who["talker"], "count")
	await _wait([host], 300)
	OS.delay_msec(STILL_MS)
	await _until([host], func():
		listen.call()
		return said["talker"].size() > 1 and str(said["talker"][-1]).begins_with("done"), 10000)
	var counted: Array = said["talker"].slice(1)
	check(host._clients.has(who["talker"]) and host._clients.has(who["still"]), "the host stood still for %.1f s: both are still in" % (STILL_MS / 1000.0))
	var want := []
	for i in 100:
		want.append("%d" % i)
	check(counted.slice(0, 100) == want, "...and it has everything said meanwhile, in order (%d)" % (counted.size() - 1))
	check(not counted.is_empty() and int(str(counted[-1]).trim_prefix("done ")) > 9000, "...and the player's game could see that nothing came (%s ms)" % str(counted[-1]).trim_prefix("done "))
	host.close()
	await _until([], func(): return not pids.any(func(pid): return OS.is_process_running(pid)), 8000)
	check(not pids.any(func(pid): return OS.is_process_running(pid)), "the host leaves, and the other games end by themselves")
	for pid in pids:
		if OS.is_process_running(pid):
			OS.kill(pid)


func _child(role: String, at: String) -> void:
	if not SteamApi.start():
		return
	SteamApi.steam.setGlobalConfigValueInt32(SteamApi.TIMEOUT_CONNECTED, DROP_MS)
	var p := _guest(at)
	await _until([p], func(): return _in(p), 15000)
	_say(p, 1, "I am " + role)
	var heard := []
	var quietest := [0]
	var count := [-1]
	await _until([p], func():
		quietest[0] = maxi(quietest[0], p.quiet_ms())
		for words: String in _hear(p):
			match words:
				"stand still":
					OS.delay_msec(STILL_MS)
				"vanish":
					OS.kill(OS.get_process_id())
				"count":
					count[0] = 0
				_:
					heard.append(words)
					if heard.size() == 100:
						var want := []
						for i in 100:
							want.append("word %d" % (i + 1))
						_say(p, 1, "back, heard 100 in order: %s" % (heard == want))
		if count[0] >= 0 and count[0] < 100:
			_say(p, 1, "%d" % count[0])
			count[0] += 1
		elif count[0] == 100 and quietest[0] > 9000 and p.quiet_ms() < 1000:
			count[0] = 101
			_say(p, 1, "done %d" % quietest[0])
		return _out(p), 55000)
	p.close()
	SteamApi.stop()
