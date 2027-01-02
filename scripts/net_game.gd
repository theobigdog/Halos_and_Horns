# Online play. One player hosts (runs the match AND plays); everyone else joins.
#
# The host is the referee and decides everything that matters:
#   - every hit and catch (joined players' throws are just visuals locally)
#   - movement sanity: too-fast moves and out-of-bounds positions get snapped back
#   - blessing stamina, taunt spam, round timers and team assignment
# Anti-cheat on information: each player only receives names for their OWN team.
# A disguised demon reaches an angel's computer as an anonymous entity id,
# a position and a prop type - nothing that says who it is.
extends Node

const GameRules = preload("res://scripts/game_rules.gd")
const RemotePlayer = preload("res://scripts/remote_player.gd")
const Unstick = preload("res://scripts/unstick.gd")
const Projectile = preload("res://scripts/projectile.gd")
const ThrowStart = preload("res://scripts/throw_start.gd")
const InSight = preload("res://scripts/in_sight.gd")
const Blessings = preload("res://scripts/blessings.gd")
const Taunts = preload("res://scripts/taunts.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Effects = preload("res://scripts/effects.gd")
const Skills = preload("res://scripts/skills.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const SkillFx = preload("res://scripts/skill_fx.gd")
const MapData = preload("res://scripts/map_data.gd")
const MapCost = preload("res://scripts/map_cost.gd")
const RoomPeer = preload("res://scripts/room_peer.gd")   # (what the next two have in common)
const RelayPeer = preload("res://scripts/relay_peer.gd")
const SteamPeer = preload("res://scripts/steam_peer.gd")
const Aura = preload("res://scripts/aura.gd")
const RP = preload("res://relay/relay_protocol.gd")
const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const DoorLeaf = preload("res://scripts/door_leaf.gd")
const SwingGate = preload("res://scripts/swing_gate.gd")
const PowerLinks = preload("res://scripts/power_links.gd")   # (powerables, Ted Dec 10)
const Ladders = preload("res://scripts/ladders.gd")
const Bouncy = preload("res://scripts/bouncy.gd")
const CloudStep = preload("res://scripts/cloud_step.gd")
const BonkBonus = preload("res://scripts/bonk_bonus.gd")
const PropRiding = preload("res://scripts/prop_riding.gd")   # (an angel on a prop's back)
const SlowGround = preload("res://scripts/slow_ground.gd")   # (lava and holy water: _through_it)
const DeepWater = preload("res://scripts/water_deep.gd")   # (water one wades in: _check_flight, Dec 24)
const Shoved = preload("res://scripts/shoved.gd")
const Bounce = preload("res://scripts/bounce.gd")   # (what a ball does: _hop_top)
const Rides = preload("res://scripts/rides.gd")   # (the carousel carries its riders: c_state allows for it, Dec 15)
const TeamLean = preload("res://scripts/team_lean.gd")   # (team ahead: the host works it out, Dec 13)
const SetBonuses = preload("res://scripts/set_bonuses.gd")   # (full-set team bonuses: the host works them out, Dec 17)
const Unlocks = preload("res://scripts/unlocks.gd")   # (unlocks, v0.13.0: the host counts XP)
const Progress = preload("res://scripts/progress.gd")   # (unlocks)
const VoucherPanel = preload("res://scripts/voucher_panel.gd")   # (unlocks)
const HostSets = preload("res://scripts/host_sets.gd")   # (what a host keeps for their rooms, and how it is told: Dec 28)
const Facts = preload("res://scripts/menu_facts.gd")
const Moderation = preload("res://scripts/moderation.gd")   # (bans, reports, how fast anyone may talk to us: Dec 25)

# Only the exact same build can join. The build number comes from the release tag
# (see game_build in main.gd), and is sent where older versions sent a protocol number,
# so they get a clear message too.
const DEFAULT_PORT := Facts.PORT
const MAX_PLAYERS := 16
const SEND_RATE := 30.0          # joined players report their position this many times a second
const RELAY_RATE := 20.0         # host sends everyone's positions this many times a second
const RUN_SLACK := 1.15          # the host lets everybody go so much faster than they run, for lag (a first guess)
const DEMON_HEALTH := 100
const END_SCREEN_TIME := 8.0
const THROW_COST := 10.0          # (must match player.gd; was 12 here after player.gd went to 10)
const THROW_STAMINA_MAX := 100.0
const THROW_REGEN := 18.0
const QUICK_COST := 1.0 / 3.0      # (player.gd: a throw with Quick Blessings)
const SCOREBOARD_RATE := 1.0     # roster (Tab) updates per second
const FLUNG_SPEED := 46.0         # m/s: out of a portal, as fast sideways as they fell into it
const DASH_WINDOW := 4.0          # s after a dash in which other things (going up, where a skill starts) allow for it
const HATRED_REGEN := 4.0         # must match player.gd (mirrored to catch fly hacks)
const HATRED_FLY_DRAIN := 22.0
const HATRED_MAX_MIRROR := 100.0
const SPRINT_MAX_MIRROR := 100.0  # running stamina while flying, mirrored (player.gd SPRINT_*; fly_sprint_ok)
const SPRINT_DRAIN := 22.0
const SPRINT_REGEN := 18.0
const FLOAT_LIMIT := 3.0          # seconds off the ground without flying before it's a cheat (longer where the rules make falls last: float_limit)

var main                         # the game scene (set by main.gd)
var is_host := false
var my_eid := 0
var hide_time := 30.0
var hunt_time := 180.0

# Host-side bookkeeping, one record per connected player (peer id -> Dictionary).
var peers := {}
var phase := "lobby"             # lobby, hiding, hunting, ended
var phase_time := 0.0
var round_seed := 0
var ride_zero := NAN             # everyone: when it began, by the host's clock (rides.gd: every belt and big wheel is at its start then)
var cheat_log: Array = []        # what the host blocked (also printed)
var forced_roles := {}           # testing only: player name -> "angel"/"demon"

# Everyone: other players in the current round (entity id -> RemotePlayer).
var remotes := {}

var _score_accum := 0.0
var _used_eids := {}


func now() -> float:
	return Time.get_ticks_msec() / 1000.0


# ---------------- connecting ----------------

var _room: RoomPeer              # host: the room, if it has one (relay or Steam)

# (Godot can pass packets on from one player to another by itself. Nobody here needs that: players only ever talk to the host.)
func _play_through(peer: MultiplayerPeer) -> void:
	var api := multiplayer as SceneMultiplayer
	if api != null:
		api.multiplayer_peer = null   # (it can only be told so while there is no line)
		api.server_relay = false
	multiplayer.multiplayer_peer = peer


func host(port: int, player_name: String) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		return err
	_play_through(peer)
	is_host = true
	_reads_for_itself()
	Rides.clock_starts(false)
	multiplayer.peer_connected.connect(_patient)
	multiplayer.peer_connected.connect(_at_the_gate)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	peers[1] = _new_record(_clean_name(player_name))
	peers[1]["outfits"] = _clean_outfits(main.worn_outfits())
	_broadcast_lobby()
	return OK


func join(address: String, port: int, player_name: String) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port)
	if err != OK:
		return err
	_play_through(peer)
	_my_place.game = "%s:%d" % [address.strip_edges().to_lower(), port]
	_client_signals(player_name, "Couldn't connect. Check the address, and that the host's port is open.")
	multiplayer.connected_to_server.connect(_patient.bind(1))
	return OK


# Hosting through the relay server: no port forwarding, friends join with a room
# code. main.online_room_code() gets the code once the relay has opened the room.
func host_relay(relay_host: String, relay_port: int, player_name: String) -> Error:
	var peer := RelayPeer.new()
	return _host_room(peer, peer.host(relay_host, relay_port, MAX_PLAYERS - 1), player_name,
			"Couldn't reach the relay server. Check your internet connection.", "Lost the connection to the relay server.")


# The same over Steam's relay (steam_peer.gd). `address`: by plain address instead, for tests on one PC.
func host_steam(address: String, player_name: String) -> Error:
	var peer := SteamPeer.new()
	var err: Error = peer.host_at(address, MAX_PLAYERS - 1) if address != "" else peer.host(str(main.game_build), MAX_PLAYERS - 1)
	return _host_room(peer, err, player_name, "Steam didn't open a room. Try again in a bit.", "Lost the connection to Steam.")


var cant := ""   # why hosting or joining never even started ("" = nothing to add)

func _host_room(peer: RoomPeer, err: Error, player_name: String, no_room: String, lost: String) -> Error:
	if err != OK:
		cant = peer.refusal
		return err
	_play_through(peer)
	_room = peer
	is_host = true
	_reads_for_itself()
	Rides.clock_starts(false)
	if peer is SteamPeer:
		peer.may_come = _may_come
	peer.stays = _line_ended
	peer.too_much.connect(_sent_too_much, CONNECT_DEFERRED)
	peer.room_opened.connect(func(code): main.online_room_code(code))
	multiplayer.peer_connected.connect(_at_the_gate)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connection_failed.connect(func(): main.online_disconnected(_relay_trouble(peer, no_room)))
	multiplayer.server_disconnected.connect(func(): main.online_disconnected(_relay_trouble(peer, lost)))
	peers[1] = _new_record(_clean_name(player_name))
	peers[1]["outfits"] = _clean_outfits(main.worn_outfits())
	_broadcast_lobby()
	return OK


func join_relay(relay_host: String, relay_port: int, code: String, player_name: String) -> Error:
	var peer := RelayPeer.new()
	return _join_room(peer, peer.join(relay_host, relay_port, code), code, player_name, "Couldn't reach the relay server. Check your internet connection.")


func join_steam(address: String, code: String, player_name: String) -> Error:
	var peer := SteamPeer.new()
	return _join_room(peer, peer.join_at(address) if address != "" else peer.join(code), code, player_name,
			"Couldn't get through to the host's game over Steam. Try again in a bit.")


func _join_room(peer: RoomPeer, err: Error, code: String, player_name: String, cant_connect: String) -> Error:
	if err != OK:
		cant = peer.refusal
		return err
	_play_through(peer)
	_my_place.game = code
	_client_signals(player_name, cant_connect)
	return OK


func _client_signals(player_name: String, cant_connect: String) -> void:
	Rides.clock_starts(true)   # (the host's from here on: _ask_time)
	multiplayer.connected_to_server.connect(func():
		if _account(1) != 0:   # (over Steam a place belongs to a code AND a host: nobody else is told the secret)
			_my_place.game += " " + Moderation.key("steam", str(_account(1)))
		c_hello.rpc_id(1, player_name, main.game_build, main.skills_now()["angel"], main.skills_now()["demon"], _with_places(main.worn_outfits())))
	multiplayer.connection_failed.connect(func(): main.online_disconnected(_relay_trouble(multiplayer.multiplayer_peer, cant_connect)))
	multiplayer.server_disconnected.connect(func(): main.online_disconnected(_relay_trouble(multiplayer.multiplayer_peer, "The host left the game.")))


# The relay's reason (or Steam's), when it gave one (wrong code, game full...).
static func _relay_trouble(peer, fallback: String) -> String:
	if peer is RoomPeer and peer.refusal != "":
		return peer.refusal
	if peer is RoomPeer and peer.ended != "":   # (what really ended it, not a guess: Dec 20)
		return peer.ended
	return fallback


# Playing without the relay (by address): each end waits this long for the other before calling the line dead. (ENet's
# own is 5-8 s, less than a big map takes to build the first time; the relay's line has its own way: relay_line.gd.)
const DIRECT_DROP_MS := 30000


func _patient(id: int) -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var p: ENetPacketPeer = enet.get_peer(id) if enet != null else null
	if p != null:
		p.set_timeout(32, DIRECT_DROP_MS, DIRECT_DROP_MS * 2)


# The game is closing (or this went without leave()): say goodbye, so the others are told we left and nobody waits for us.
func _exit_tree() -> void:
	if _reads:
		_reads = false
		_reading -= 1
		get_tree().multiplayer_poll = _reading <= 0
	if is_inside_tree() and get_tree().process_frame.is_connected(_read_guests):
		get_tree().process_frame.disconnect(_read_guests)
	var peer = multiplayer.multiplayer_peer if is_inside_tree() else null
	if peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_my_place.forget()
	if peer is RoomPeer and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		peer.close()


# What this game's room is on: "relay", "Steam", or "" (by address: no room, and no code).
func room_on() -> String:
	var peer = multiplayer.multiplayer_peer
	return peer.place() if peer is RoomPeer else ""


func leave() -> void:
	if multiplayer.multiplayer_peer:
		if multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_my_place.forget()   # (we're the one who goes: a line that was lost is no longer connected by now)
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	_room = null
	Rides.clock_starts(false)
	_my_place.let_go()
	_clear_remotes()


func _new_record(player_name: String) -> Dictionary:
	return {
		"name": player_name, "role": "", "eid": 0, "in_round": false,
		"pos": Vector3.ZERO, "valid_pos": Vector3.ZERO, "yaw": 0.0, "form": "",
		"last_time": now(), "last_correct": 0.0, "grace_until": 0.0, "moved_from": Vector3.ZERO, "moved_until": 0.0, "health": DEMON_HEALTH,
		"stamina": THROW_STAMINA_MAX, "stamina_time": now(), "last_taunt": 0.0,
		"throws": 0, "hits": 0, "redeemed": false,
		"loadout": Skills.DEFAULTS.duplicate(true), "skill_ready": {}, "melee_ready": 0.0,
		"hatred": 0.0, "air_time": 0.0, "dash_until": 0.0, "locked_until": 0.0, "hp": 1.0, "heard_at": now(), "came_at": now(),
	}


const NAME_RAW := 64   # characters of a name looked at (16 are kept): checking a huge one would hold the host up

func _clean_name(n: String) -> String:
	n = displayable_name(n.substr(0, NAME_RAW)).substr(0, 16).strip_edges()   # (the cut may leave a space at the end)
	if n == "":
		n = "Player"
	var taken := []
	for id in peers:
		taken.append(str(peers[id]["name"]).to_lower())   # (kicking and roles go by the name, whatever its capitals)
	var base := n
	var i := 2
	while n.to_lower() in taken:
		n = "%s%d" % [base, i]
		i += 1
	return n


# Names show plain keyboard characters and accented Latin letters only
# (no other alphabets or invisible characters).
static func displayable_name(n: String) -> String:
	var out := ""
	for ch in n:
		var c := ch.unicode_at(0)
		if (c >= 32 and c < 127) or (c >= 0xC0 and c <= 0x24F and c != 0xD7 and c != 0xF7) or (c >= 0x1E00 and c <= 0x1EFF):
			out += ch
	return out.strip_edges()


func _new_eid() -> int:
	# Random ids, so an id can't be matched to a player's join order.
	var e := randi_range(1000, 999999)
	while _used_eids.has(e):
		e = randi_range(1000, 999999)
	_used_eids[e] = true
	return e


# A body gets its number, and a clock of its own with it, both started at random (a player for a round, or a minion).
# (Dec 22: the time each position was true went on to the others by the sender's own clock, as it came. That says how long
# their game has been running, so somebody could be told by it round after round, whatever they were disguised as.)
func _new_body(rec: Dictionary) -> void:
	rec["eid"] = _new_eid()
	rec["at_base"] = randf_range(0.0, 100000.0)
	rec["at"] = -1.0
	rec.erase("at_first")
	rec.erase("at_gap")
	rec.erase("pose")


# `at`, by the sender's clock, on that body's own. -1 (it is timed as it arrives) for none, or one that can't be right:
# standing still, going back, or further ahead than the time that has really passed. One of those, passed on, left
# them standing where they were on everybody else's screen, for good.
const AHEAD := 3.0   # s: how much longer the first report may have been on the way than any after it

static func body_time(rec: Dictionary, at: float, t: float) -> float:
	if not is_finite(at) or at < 0.0:
		return -1.0
	if not rec.has("at_first"):
		if rec.has("at_gap"):
			rec["at_base"] = float(rec["at_gap"]) + t
			rec.erase("at_gap")
		rec["at_first"] = at
		rec["at_since"] = t
		rec["at_ran"] = 0.0
		return rec["at_base"]
	var ran: float = at - float(rec["at_first"])
	if ran <= float(rec["at_ran"]) or ran > t - float(rec["at_since"]) + AHEAD:
		return -1.0
	rec["at_ran"] = ran
	return float(rec["at_base"]) + ran


# The same body, but another game sends for it from here on (back after a crash: _come_back), with a clock that starts anywhere.
# The body's own goes on as if nothing had happened: the others take nothing older than what they have.
static func other_clock(rec: Dictionary) -> void:
	if rec.has("at_first"):
		rec["at_gap"] = float(rec["at_base"]) + float(rec["at_ran"]) - float(rec["last_time"])
		rec.erase("at_first")


# The same for the host's own body, or minion: now.
static func _own_time(rec: Dictionary) -> float:
	if not rec.has("at_first"):
		rec["at_first"] = tick_time()
	return float(rec["at_base"]) + tick_time() - float(rec["at_first"])


@rpc("any_peer", "call_remote", "reliable")
func c_hello(player_name: String, version: int, angel_skills: Array, demon_skills: Array, outfits := {}) -> void:
	if not is_host:
		return
	if _room != null:
		_room.done_reading()
	var id := multiplayer.get_remote_sender_id()
	if peers.has(id) or _at_door.has(id) or _told_to_go.has(id):
		return   # (already in: a second hello would hand them a fresh record, full health included. Or already out)
	_not_said.erase(id)
	if version != main.game_build:
		s_kicked.rpc_id(id, "Version mismatch: the host is running version %s. %s" % [main.game_version,
				"Let Steam update the game, at both ends." if room_on() == "Steam" else "Download that version to join."])
		get_tree().create_timer(0.5).timeout.connect(func():
			if multiplayer.multiplayer_peer:
				multiplayer.multiplayer_peer.disconnect_peer(id))
		return
	var keys := _keys_of(id, outfits)
	if Moderation.banned(keys) or keys.any(func(k): return _out_of_room.has(k)):
		print("[host] somebody who is banned tried to join as %s" % displayable_name(player_name.substr(0, NAME_RAW)).substr(0, 16))
		_put_out(id, "The host doesn't want you in this game.")
		return
	var wait := _still_out(keys)
	if wait > 0:
		_put_out(id, "You were kicked. You can come back in %d second%s." % [wait, "" if wait == 1 else "s"])
		return
	if locked and _places_of(outfits.get("back")).is_empty():   # (a crashed player still has their place)
		_put_out(id, THE_LOCK)
		return
	var hello := {"name": player_name, "outfits": outfits, "keys": keys, "loadout": {"angel": Skills.clean_loadout("angel", angel_skills),
			"demon": Skills.clean_loadout("demon", demon_skills)}}
	_at_door[id] = {"hello": hello, "back": outfits.get("back"), "since": now()}
	_answer_door(id)   # (at once, unless the place they ask for is somebody's we heard of a moment ago: _tick_door)


func _come_in(id: int, hello: Dictionary) -> void:
	peers[id] = _new_record(_clean_name(hello["name"]))
	_picks(peers[id], hello["loadout"])
	peers[id]["outfits"] = _clean_outfits(hello["outfits"])
	peers[id]["keys"] = hello["keys"]
	print("[host] %s joined" % peers[id]["name"])
	if _room != null:
		_room.limits.let_in(id)
	_give_place(id)
	_welcome(id)


func _welcome(id: int) -> void:
	if in_round_now() and not solo_round and _hid_this_round(id):
		peers[id]["waits"] = true
		print("[host] %s hid in this round, and comes in again with the next" % peers[id]["name"])
	send_map(id)
	_broadcast_lobby()
	s_room_rules.rpc_id(id, _house())
	vote.tell_open(id)
	kick_vote.tell(id)
	if (phase == "hiding" or phase == "hunting") and solo_round:
		_solo_joined(id)
	elif phase == "hiding" or phase == "hunting":
		# They come in once their map is there (c_map_ready). Till Dec 31 the round came right behind the map: their game made all of it at one go,
		# standing still for up to minutes, and some lost the connection over it.
		if peers[id].has("waits"):
			pass
		elif peers[id].get("loading", false):
			main.host_note("%s is still loading the map, and comes in as an angel when it's there." % peers[id]["name"])
		else:
			_add_late_joiner(id)
	elif phase == "building":
		build_can[id] = build_can.get(id, _may_at_first(id))
		_build_color(id)
		_send_build_start(id)
		if not build_can[id]:
			main.editor.visitors([peers[id]["name"]])


# ---------- a crashed player takes their own place back (Dec 22) ----------
# Somebody whose game crashed stood there silent for up to a minute, and came back as "Dan2", an angel. So the host gives
# each player a secret, to them alone (never printed, never told to anyone else), and their game keeps it on disk
# (comeback.gd). A game that comes in with it is them: the same name, team, health, disguise and so on, in the round that
# is still running. A name proves nothing, and a wrong secret is an ordinary join. Each one works once.
# Only a place with nobody in it can be had: its owner has been silent for QUIET_FOR s, or was dropped earlier this round.
# (How long a silent player is waited for hasn't changed: DIRECT_DROP_MS, relay_line.gd.)
# The others' games are told nothing of it: the body that stood there moves again, that's all.
# In a round it works BACKS times. After that they are somebody new, who comes in late.
const Comeback = preload("res://scripts/comeback.gd")
const QUIET_FOR := 4.0           # s of silence (each game says it's there once a second)
const BACKS := 2                 # (a first guess)
var _my_place := Comeback.new()  # our own, in somebody else's game
var _here_at := 0.0              # when to say that we're still here
var _gone := {}                  # host: secret -> the record of a player dropped this round
var _at_door := {}               # host: a new connection -> what it said, while we listen for the place's last owner


# What we wear, with the secrets of any of our games that crashed in this one. (With the outfits because every version of
# the game looks through those: one that knows nothing of places reads past it.)
func _with_places(worn: Dictionary) -> Dictionary:
	var secrets := _my_place.left_behind()
	var o := worn.duplicate()
	if _account(1) == 0:   # (over Steam the host knows them by their account)
		o["who"] = Moderation.my_install()   # (which copy of the game this is, for the host's ban list: moderation.gd)
	if not secrets.is_empty():
		o["back"] = secrets
	return o


@rpc("authority", "call_remote", "reliable")
func s_place(secret: String, used: String) -> void:
	_am_in = true
	_my_place.keep(secret, used)


# (Named to come last: these go by number, in the order of their names, and a game of another version still has to
# understand c_hello and s_kicked to be told so. For the same reason a comeback is part of c_hello.)
@rpc("any_peer", "call_remote", "unreliable")
func still_here() -> void:
	var id := _asks()
	if is_host and peers.has(id):
		peers[id]["heard_at"] = now()
		peers[id].erase("owed")   # (they were there for it)


func _say_here() -> void:
	if now() >= _here_at and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and not multiplayer.is_server():
		_here_at = now() + 1.0
		still_here.rpc_id(1)


func _give_place(id: int, used := "") -> void:
	peers[id]["secret"] = Crypto.new().generate_random_bytes(16).hex_encode()
	s_place.rpc_id(id, peers[id]["secret"], used)


func _owner_of(secret: String) -> int:
	for id in peers:
		if secret != "" and peers[id].get("secret", "") == secret:
			return id
	return 0


# Those of the secrets they came with that a place in this game has.
func _places_of(said) -> Array:
	if typeof(said) != TYPE_ARRAY:
		return []
	return said.slice(0, Comeback.MOST).filter(func(s): return typeof(s) == TYPE_STRING and (_gone.has(s) or _owner_of(s) != 0))


func _silent(id: int) -> bool:
	return id != 1 and (peers[id].has("away") or not _host_stalled() and now() - float(peers[id]["heard_at"]) > QUIET_FOR)


# Somebody in the round whose game says nothing any more (Dec 26: one hung in the air over Last Call for 43 s, there to be
# hit, till the relay gave up on him). After QUIET_FOR s they are set down on the ground under them; after LET_GO_AFTER s the
# round goes on without them. Their place is kept, as for a crash: whoever joins again in the same round is who they were.
const LET_GO_AFTER := 15.0       # s (a first guess: a game that builds something big can stand still for some seconds)
const LET_GO := "Your game stood still for a while, so the others went on without you. Join again: your place in the round is kept."


func _tick_silent() -> void:
	if not phase in ["hiding", "hunting"]:
		return
	for id in peers.keys():
		var rec: Dictionary = peers[id]
		if not rec["in_round"] or rec.get("loading", false) and not rec.has("away") or rec.has("let_go"):
			continue
		if not _silent(id) or now() - float(rec["last_time"]) < QUIET_FOR:
			rec.erase("set_down")
			continue
		if not rec.has("set_down"):
			rec["set_down"] = true
			_set_down(id, rec)
		if now() - float(rec["heard_at"]) > LET_GO_AFTER:
			rec["let_go"] = true
			print("[host] nothing from %s for %.0f s: the round goes on without them" % [rec["name"], now() - float(rec["heard_at"])])
			_put_out(id, LET_GO)
			_on_peer_disconnected(id)   # (at once: by address the line itself is only given up on after DIRECT_DROP_MS)
			return


# (as a prop would fall; one that hangs stays where it hangs)
func _set_down(id: int, rec: Dictionary) -> void:
	var form: String = rec.get("form", "")
	if form != "" and PropLib.is_fixed(form):
		return
	var ground: Vector3 = main.ground_below(rec["pos"], [remotes.get(rec["eid"])], CloudStep.feels(rec["role"]))
	if rec["pos"].y - ground.y < 0.3 or _side_held(rec):
		return
	rec["flying"] = false
	_place(rec, ground)
	if remotes.has(rec["eid"]):
		remotes[rec["eid"]].apply_state(ground, rec["yaw"], form, rec["role"])
	s_correct.rpc_id(id, ground)   # (their game hears of it should it wake up)


# Somebody who looks like a prop and stands half over an edge, their middle past it: is their side still on it? The prop itself would stay
# there then (knock.gd floor_here). (Their middle alone went down the step, into its side: Dec 26.)
func _side_held(rec: Dictionary) -> bool:
	var form: String = rec.get("form", "")
	var r = remotes.get(rec["eid"])
	if not is_instance_valid(r) or not PropLib.TYPES.has(form):
		return false
	var pose: Transform3D = rec.get("pose", Transform3D.IDENTITY)
	var mid := Vector3.UP * PropLib.height(form) * 0.5
	var k := Shoved.stand_in(r, form, rec["pos"], rec["yaw"], pose.basis, (pose * mid - mid).y)
	var held: bool = rec["pos"].y - k.floor_here() < 0.3
	k.prop.free()
	return held


# Somebody came in with a secret whose owner was heard of a moment ago: a crash we can't have noticed yet, or a second
# copy of the game with the first still in it. A few seconds tell.
func _tick_door() -> void:
	for id in _at_door.keys():
		_answer_door(id)


const THE_LOCK := "That room is locked: nobody new can join right now."
const NAME_WAIT := 2.0   # s (a first guess) at the door for Steam to say what somebody is called

func _answer_door(id: int) -> void:
	var d: Dictionary = _at_door[id]
	var wait := false
	var known := false
	for secret in _places_of(d["back"]):
		var owner := _owner_of(secret)
		if owner == 0 or _silent(owner):
			var rec: Dictionary = peers[owner] if owner != 0 else _gone[secret]
			if in_round_now() and rec["in_round"] and int(rec.get("backs", 0)) >= BACKS:
				known = true
				continue
			_at_door.erase(id)
			_come_back(id, secret, d["hello"])
			return
		wait = wait or float(peers[owner]["heard_at"]) <= float(d["since"]) + 1.0
	if wait:
		return
	if locked and not known:   # (what they showed isn't a place of theirs that stands empty: they are somebody new)
		_at_door.erase(id)
		_put_out(id, THE_LOCK)
		return
	if not known and not _knows_word(id, d):
		return
	if _account(id) != 0:   # over Steam everybody goes by their Steam name (Ted, Dec 28), and that is asked of Steam, not of their game
		d["hello"]["name"] = multiplayer.multiplayer_peer.name_of(id)
		if d["hello"]["name"] == "" and now() - float(d.get_or_add("name_since", now())) < NAME_WAIT:
			return   # (_tick_door asks again)
	_at_door.erase(id)
	_come_in(id, d["hello"])


# ---------- the room's password (Dec 28) ----------
# It never leaves anybody's PC. The host's game makes up a number for this one question; the other answers with a hash of the password,
# that number and its own place on the line (HMAC-SHA256), and the host works out the same. So what goes over the line is no use to
# anybody a second time. Neither the password nor an answer is ever printed.
# Asked last, after the version, bans and the lock. Whoever has a place of their own in this round (a crash) isn't asked: _answer_door.
# Wrong answers count for the line and for the person, so that joining again brings no fresh tries, and the room as a whole takes only
# so many a minute. (All numbers are first guesses.)
const WORD_WAIT := 90.0          # s to type it: they take up a place meanwhile
const WORD_TRIES := 3
const WORDS_OUT := 60.0          # s: then as many again
const WORDS_A_SECOND := 1.0 / 6.0   # answers looked at in the whole room...
const WORDS_AT_ONCE := 20.0
const WORD_LONG := 32
var _wrong_words := {}           # host: key -> [how many, when the last one was]
var _words_seen := {}            # host: the room's bucket (Moderation.allowed)
var _word_asked := PackedByteArray()   # guest: the number the host's game made up
var _am_in := false              # guest: the host has let us in


static func clean_word(word: String) -> String:
	return Moderation.clean_text(word, WORD_LONG).strip_edges()


static func word_proof(word: String, nonce: PackedByteArray, line: int) -> PackedByteArray:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, word.to_utf8_buffer(), nonce + str(line).to_ascii_buffer())


# Host: does whoever stands at the door know the password? Asks them, and looks at the answer once there is one. (Again and again: _tick_door)
func _knows_word(id: int, d: Dictionary) -> bool:
	var word := clean_word(main.room_password)
	if word == "" or d.has("word_ok"):
		return true
	var keys: Array = d["hello"]["keys"]
	var t := now()
	if not d.has("asked_at"):
		var wait := _words_wait(keys)
		if wait > 0:
			_wrong_too_often(id, wait)
		else:
			_ask_word(id, d, false)
	elif d.has("answer"):
		if not Moderation.allowed(_words_seen, "word", WORDS_A_SECOND, WORDS_AT_ONCE, t):
			return false   # (in a moment)
		var right := Crypto.new().constant_time_compare(word_proof(word, d["nonce"], id), d["answer"])
		d.erase("answer")
		if right:
			d["word_ok"] = true
			for k in keys:
				_wrong_words.erase(k)
			return true
		d["wrong"] = int(d.get("wrong", 0)) + 1
		for k in keys:
			var had: Array = _wrong_words.get(k, [0, t])
			_wrong_words[k] = [1 if t - float(had[1]) > WORDS_OUT else int(had[0]) + 1, t]
		print("[host] a wrong password")
		if d["wrong"] >= WORD_TRIES or _words_wait(keys) > 0:
			_wrong_too_often(id, ceili(WORDS_OUT))
		else:
			_ask_word(id, d, true)
	elif t - float(d["asked_at"]) > WORD_WAIT and not _host_stalled():
		_at_door.erase(id)
		print("[host] nobody typed the password in time")
		_put_out(id, "Nobody typed the password in time.")
	return false


func _ask_word(id: int, d: Dictionary, wrong: bool) -> void:
	d["nonce"] = Crypto.new().generate_random_bytes(32)
	d["asked_at"] = now()
	s_wants_word.rpc_id(id, d["nonce"], wrong)


func _wrong_too_often(id: int, wait: int) -> void:
	_at_door.erase(id)
	print("[host] the password was wrong too often: out for %d s" % wait)
	_put_out(id, "Wrong password. You can try again in %d second%s." % [wait, "" if wait == 1 else "s"])


# Seconds until they may try again (0: now).
func _words_wait(keys: Array) -> int:
	var most := 0.0
	for k in keys:
		var had: Array = _wrong_words.get(k, [0, 0.0])
		if int(had[0]) >= WORD_TRIES:
			most = maxf(most, float(had[1]) + WORDS_OUT - now())
	return ceili(most)


@rpc("authority", "call_remote", "reliable")
func s_wants_word(nonce, wrong) -> void:
	if is_host or _am_in or typeof(nonce) != TYPE_PACKED_BYTE_ARRAY or nonce.size() != 32 or typeof(wrong) != TYPE_BOOL:
		return
	_word_asked = nonce
	main.ask_password(wrong)


# Guest: what was typed. (Kept nowhere.) False: nobody asked, or there is nothing in it.
func say_word(word: String) -> bool:
	word = clean_word(word)
	if is_host or word == "" or _word_asked.is_empty():
		return false
	t_word.rpc_id(1, word_proof(word, _word_asked, multiplayer.get_unique_id()))
	_word_asked = PackedByteArray()   # (each question is answered once)
	return true


@rpc("any_peer", "call_remote", "reliable")
func t_word(proof) -> void:
	var id := _asks_few("word", 1.0, 6.0)
	if not is_host or not _at_door.has(id) or not _at_door[id].has("nonce") or _at_door[id].has("answer"):
		return
	_at_door[id]["answer"] = proof if typeof(proof) == TYPE_PACKED_BYTE_ARRAY and proof.size() == 32 else PackedByteArray()
	_answer_door(id)


func _come_back(id: int, secret: String, hello: Dictionary) -> void:
	var old := _owner_of(secret)
	var rec: Dictionary = peers[old] if old != 0 else _gone[secret]
	_gone.erase(secret)
	if old != 0:
		for d in [peers, minions, build_can, build_claims, build_cams, build_colors, _build_window]:
			_rekey(d, old, id)
		for other in peers.values():
			if other.get("last_hit_by", 0) == old:
				other["last_hit_by"] = id
		_solo_waiting.erase(old)
		main.online_same_player(old, id)
		_put_out(old, "You're back in this game in another window.")   # (should that one still be there after all)
	else:
		rec["name"] = _clean_name(rec["name"])   # (somebody else may have it by now)
		peers[id] = rec
	# (what belonged to the old connection, or to things their old game had in hand)
	for k in ["has_map", "loading", "loading_since", "prebuilt", "outfit_next", "outfit_time", "throw_log", "hist", "room", "pushed_until", "sent",
			"flung_until", "fs_at", "fuse_form", "rocket_form", "struggle_at", "trap_at", "set_down", "let_go", "away"] + OF_THE_MOMENT:
		rec.erase(k)
	rec["ready"] = false
	rec["heard_at"] = now()
	rec["keys"] = hello["keys"]
	print("[host] %s is back" % rec["name"])
	if _room != null:
		_room.limits.let_in(id)
	_give_place(id, secret)
	if rec.has("owed"):   # (the round ended while nobody was there to be told what it paid)
		s_award.rpc_id(id, rec["owed"])
		rec.erase("owed")
	if not rec["in_round"] or not phase in ["hiding", "hunting"]:
		rec["in_round"] = false
		_picks(rec, hello["loadout"])
		rec["outfits"] = _clean_outfits(hello["outfits"])
		_welcome(id)
		return
	if old == 0:
		rec["xp_from"] = float(rec.get("xp_from", now())) + now() - float(rec["gone_at"])   # (paid for the time they were here)
	rec["backs"] = int(rec.get("backs", 0)) + 1
	var was := _as_they_were(id)
	other_clock(rec)
	_place(rec, rec["pos"])
	_landed(rec)
	_send_round_start(id, was)
	_send_props(id)
	if old == 0:
		_ensure_host_remote(id)
		_send_rosters()
		_broadcast_lobby()
		_broadcast_count()
	else:
		s_lobby.rpc_id(id, peers.values().map(func(r): return r["name"]), phase)
		s_count.rpc_id(id, _demons_left())
	s_room_rules.rpc_id(id, _house())
	get_tree().create_timer(1.0).timeout.connect(_catch_up.bind(id))


# (the order stays as it was: lists sent to the others go by it, and one player moving to the end would show who it is)
static func _rekey(d: Dictionary, old: int, id: int) -> void:
	var was := d.duplicate()
	d.clear()
	for k in was:
		d[id if k == old else k] = was[k]


# What their own game needs to go on as they were (main.gd online_back), from what the host has kept count of.
func _as_they_were(id: int) -> Dictionary:
	var rec: Dictionary = peers[id]
	var t := now()
	var waits := {}
	for skill in rec["skill_ready"]:
		if rec["skill_ready"][skill] > t:
			waits[skill] = rec["skill_ready"][skill] - t
	var powers := {}
	for kind in ["fast_hatred", "quick_throw", "quick_skills", "sense"]:
		if rec.get(kind + "_until", 0.0) > t + 0.5:
			powers[kind] = rec[kind + "_until"] - t - 0.5   # (without the slack give_powerup adds)
	return {"form": rec["form"], "yaw": rec["yaw"], "pose": rec.get("pose", Transform3D.IDENTITY),
			"pressed": _anim_n(rec), "health": rec["hp"], "hatred": clampf(rec["hatred"], 0.0, HATRED_MAX_MIRROR), "waits": waits, "powers": powers,
			"stamina": clampf(throw_stamina(rec, t), 0.0, THROW_STAMINA_MAX), "sprint": clampf(rec["fly_sprint"], 0.0, SPRINT_MAX_MIRROR),
			"vanished": maxf(rec.get("vanish_until", 0.0) - t, 0.0), "locked": maxf(rec.get("locked_until", 0.0) - t, 0.0),
			"exhausted": maxf(rec.get("exhausted_until", 0.0) - t, 0.0), "loadout": rec.get("picks", rec["loadout"]), "outfits": rec["outfits"]}


# How somebody went: "kicked", "left" (they said goodbye) or "lost" (a crash, a cut line: from here the same thing, and so
# is a game ended in the Task Manager). The relay says. By address a goodbye gets here at once, and a silent line is given
# up on only after DIRECT_DROP_MS.
func _how_gone(rec: Dictionary, relay_says: String) -> String:
	if rec.has("kicked"):
		return "kicked"
	if rec.has("let_go"):
		return "lost"
	if multiplayer.multiplayer_peer is RoomPeer:
		return "left" if relay_says == "left" else "lost"
	return "left" if now() - float(rec["heard_at"]) < DIRECT_DROP_MS / 2000.0 else "lost"


var _told_to_go := {}   # host: connections that were told to go: what they say now is too late

func _put_out(id: int, why: String) -> void:
	_told_to_go[id] = true
	s_kicked.rpc_id(id, why)
	get_tree().create_timer(0.5).timeout.connect(func():
		if multiplayer.multiplayer_peer and id in multiplayer.get_peers():
			multiplayer.multiplayer_peer.disconnect_peer(id))


func _on_peer_disconnected(id: int) -> void:
	_at_door.erase(id)
	_not_said.erase(id)
	_sent.erase(id)
	_too_much.erase(id)
	if not peers.has(id):
		return
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		peers.erase(id)
		return   # (it's our own line that has ended: everyone goes at once, and there's nobody to tell)
	var rec: Dictionary = peers[id]
	peers.erase(id)
	vote.forget(id)
	build_claims.erase(id)
	build_cams.erase(id)
	build_can.erase(id)
	var how := ""
	if multiplayer.multiplayer_peer is RoomPeer:
		how = multiplayer.multiplayer_peer.left_how(id)
	print("[host] %s left%s" % [rec["name"], "" if how in ["", "left", "?"] else " (%s)" % how])
	if how.begins_with("connection lost"):
		push_warning("[net] a player's connection was lost (%s) in the %s phase" % [how, phase])   # (a warning: the log is written out at once)
	var pings := _pings_said(rec)
	if pings != "":
		print("[host] ping until then: " + pings)
	_solo_waiting.erase(id)
	var went := _how_gone(rec, how)
	if rec["in_round"] and rec["role"] == "demon" and in_round_now():
		for k in _keys_alone(rec):
			_hid[k] = true
	if rec["in_round"]:
		if went == "lost" and phase in ["hiding", "hunting"] and rec.has("secret"):
			rec["gone_at"] = now()
			_gone[rec["secret"]] = rec
		_minion_gone(id, true)   # (it used to wander on, ownerless, until its time ran out)
		_remove_remote(rec["eid"])
		for other in _client_ids():
			s_remove.rpc_id(other, rec["eid"])
		_broadcast_count()
		_refresh_set_bonuses()
		_check_round_over(went, rec["role"])
	_broadcast_lobby()


# ---------- a line that ends in the middle of a round ----------
# Host of a room: somebody's line has ended without a goodbye (a crash, a cable). They stay what a silent player is (_tick_silent): where
# they stood, there to be caught, till LET_GO_AFTER s have gone by since they were last heard. Back by then, they go on from there.
# (By address a line only ends after such a silence, or with a goodbye.)
func _line_ended(id: int) -> bool:
	if not peers.has(id) or not in_round_now():
		return false
	var rec: Dictionary = peers[id]
	if not rec["in_round"] or rec.has("kicked") or rec.has("let_go"):
		return false
	rec["away"] = true
	print("[host] %s's line has ended: their place stands for up to %.0f s" % [rec["name"], LET_GO_AFTER])
	return true


# Whoever hid with the demons in this round knows where they are. Gone, and in again as somebody new, they wait for the next one.
# (With their own place they are a demon again: _come_back. Somebody who was caught is an angel by the rules.)
var _hid := {}   # host: key -> true

func _hid_this_round(id: int) -> bool:
	if any_copy or test_round:   # (tests: all the players are one copy of the game)
		return false
	return _keys_alone(peers[id]).any(func(k: String) -> bool:
		return _hid.has(k) or peers.keys().any(func(o: int) -> bool:
			return o != id and peers[o]["in_round"] and peers[o]["role"] == "demon" and k in peers[o].get("keys", [])))


# (An address says nothing between two in one house.)
static func _keys_alone(rec: Dictionary) -> Array:
	return rec.get("keys", []).filter(func(k: String) -> bool: return not k.begins_with("ip:"))


# What a host's game says when it sends somebody away (# = a number). Anything else is the host's own words, and the menu says so.
const SENT_AWAY := [
	LET_GO,
	"Version mismatch: the host is running version #. Download that version to join.",
	"Version mismatch: the host is running version #. Let Steam update the game, at both ends.",
	"The host doesn't want you in this game.",
	THE_LOCK,
	"Wrong password. You can try again in # second.",
	"Wrong password. You can try again in # seconds.",
	"Nobody typed the password in time.",
	"You were kicked. You can come back in # second.",
	"You were kicked. You can come back in # seconds.",
	"You were kicked for being idle (no moving or looking around for a while).",
	"You're back in this game in another window.",
	"Too many messages.",
	"Your game took too long to join.",
	"The host kicked you. You can come back in # seconds.",
	"The host kicked you a second time, so you can't come back.",
	"The host banned you.",
	"The host's game kicked you: it had to refuse too much of what your game sent.",
	"The others voted you out. You can come back in # seconds.",
	"The others voted you out a second time, so you can't come back to this room.",
]

@rpc("authority", "call_remote", "reliable")
func s_kicked(message: String) -> void:
	if message == LET_GO:
		_my_place.let_go()   # (still ours: joining again gives it back)
	main.online_disconnected(why_sent_away(message))


static func why_sent_away(message: String) -> String:
	var text := Moderation.clean_text(message, 200)
	if text == "":
		return "The host removed you from the game."
	var bare := RegEx.create_from_string("(?<=version )dev|\\d{1,5}(\\.\\d{1,5}){0,3}").sub(text, "#", true)
	return text if bare in SENT_AWAY else "The host says: " + text


# ---------------- lobby ----------------

func _client_ids() -> Array:
	var ids := []
	for id in peers:
		if id != 1:
			ids.append(id)
	return ids


# ---------------- kicking ----------------

var idle_limit := 0.0   # seconds an ANGEL can go without moving or looking around before the host kicks them (0 = never)
# Demons are never kicked for sitting still (hiding is the whole point), but a demon
# that hasn't moved for so long (House rules: still_taunt) during the hunt taunts, whether it likes it or not,
# and again every time this long passes. Taunting by choice resets the clock.
const STILL_WARNING := 5.0     # (heads-up this long before)


func kick_by_name(player_name: String, reason: String) -> void:
	var id := _named(player_name)
	if id != 0:
		kick(id, reason)


func kick(id: int, reason: String, what := "was kicked") -> void:
	if not is_host or id == 1 or not peers.has(id) or peers[id].has("kicked"):
		return
	print("[host] kicked %s: %s" % [peers[id]["name"], reason])
	var news := "%s %s." % [peers[id]["name"], what]
	main.announce(news)
	for other in _client_ids():
		if other != id:
			s_announce.rpc_id(other, news)
	peers[id]["kicked"] = true
	peers[id].erase("secret")   # (their place isn't theirs to take back)
	_put_out(id, reason)
	(func() -> void:   # (gone at once for everybody else, however long their line takes to end)
		if peers.has(id) and peers[id].has("kicked"):
			_on_peer_disconnected(id)).call_deferred()


# ---------- kicked by a person (Dec 27) ----------
# The host's first kick of somebody in this room: out for KICK_OUT s (a slip, or friends teasing each other). The second: a ban, the
# same as the Ban button's. Only the host's own clicks count for that. Sitting still, a lost line and what the host's game throws out by
# itself have rules of their own, and so has a vote (kick_vote.gd).
const KICK_OUT := 30.0           # s (a first guess)
var _clicked := {}               # host: key -> the host has kicked them once
var _back_at := {}               # host: key -> when they may come in again


# What tells them from everybody else here. (An address says nothing between two in one house.)
func _own_keys(id: int) -> Array:
	return peers[id].get("keys", []).filter(func(k: String) -> bool:
		return not k.begins_with("ip:") or not _client_ids().any(func(o: int) -> bool: return o != id and k in peers[o].get("keys", [])))


func next_kick_bans(id: int) -> bool:
	return peers.has(id) and _own_keys(id).any(func(k): return _clicked.has(k))


# -> what to tell the host.
func kick_clicked(id: int) -> String:
	if not is_host or id == 1 or not peers.has(id) or peers[id].has("kicked"):
		return "They aren't here any more."
	var who: String = peers[id]["name"]
	var keys := _own_keys(id)
	if next_kick_bans(id):
		for k in keys:
			_clicked.erase(k)   # (let back in, they start over)
		return ban(id, "Kicked twice", "The host kicked you a second time, so you can't come back.")
	for k in keys:
		_clicked[k] = true
	_keep_out(keys)
	kick(id, "The host kicked you. You can come back in %d seconds." % KICK_OUT)
	return "%s is out for %d seconds. A second kick is a ban." % [who, KICK_OUT] if not keys.is_empty() \
			else "%s was kicked, but there was nothing to know them by, so they can come back at once. Lock the room." % who


func _keep_out(keys: Array) -> void:
	for k in keys:
		_back_at[k] = now() + KICK_OUT


# Seconds until they may come in again (0: now).
func _still_out(keys: Array) -> int:
	return ceili(keys.map(func(k): return float(_back_at.get(k, 0.0)) - now()).reduce(func(a, b): return maxf(a, b), 0.0))


# ---------- cheaters and jerks (Dec 25; the bans, reports and chat rules themselves: moderation.gd) ----------
# New messages here are named to sort after s_kicked, as still_here is: a game of another version must still understand that.
var locked := false              # host: nobody new comes in
var auto_kick := true            # host: throw out whoever is refused again and again
var guests_build := false        # host: may everybody who joins build, in Build together? (Else each needs a click: build_set_can.)
var _out_of_room := {}           # host: keys of those thrown out twice for cheating: not let back into this room
var _thrown_out := {}            # host: key -> how often they were thrown out for cheating in this room
var _not_said := {}              # host: connected, but hasn't said hello yet -> since when
const HELLO_WAIT := 45.0         # s: then they're only taking up a place

# Everything a player's game can ask of us comes by _asks(): who it is from, or NOBODY once they have sent far more than a game
# does (60 to 100 a second; a line that stood still for its longest hands over 30 s of it at once). Still at it: put out.
const NOBODY := -1
const ASKS_A_SECOND := 150.0
const ASKS_AT_ONCE := 4500.0
const ASKS_OVER := 3000          # refused in all: that is no hiccup
var _sent := {}                  # host: peer -> its buckets (Moderation.allowed)
var _too_much := {}              # host: peer -> how many were refused


func _asks() -> int:
	if _room != null:
		_room.done_reading()
	var id := multiplayer.get_remote_sender_id()
	if Moderation.allowed(_sent.get_or_add(id, {}), "all", ASKS_A_SECOND, ASKS_AT_ONCE, now()):
		return id
	_too_much[id] = int(_too_much.get(id, 0)) + 1
	if _too_much[id] == ASKS_OVER and is_host:
		if peers.has(id):
			_throw_out(id, "flooding the host with messages")
		else:
			_put_out(id, "Too many messages.")
	return NOBODY


# The room heard more from somebody than any game sends (room_limits.gd), and reads nothing more of theirs.
func _sent_too_much(id: int, what: String) -> void:
	if multiplayer.multiplayer_peer == null or not id in multiplayer.get_peers():
		return   # (gone meanwhile)
	if peers.has(id):
		_throw_out(id, "flooding the host with messages (%s)" % what)
	else:
		print("[host] somebody who hadn't joined yet was put out: %s" % what)
		_at_door.erase(id)
		_not_said.erase(id)
		_put_out(id, "Too many messages.")


# A dearer thing to look at (doors, switches, building): only so many of them a second.
func _asks_few(what: String, rate: float, most: float) -> int:
	var id := _asks()
	return id if id != NOBODY and Moderation.allowed(_sent[id], what, rate, most, now()) else NOBODY


func _at_the_gate(id: int) -> void:
	_not_said[id] = now()


func _tick_gate() -> void:
	for id in _not_said.keys():
		if now() - float(_not_said[id]) > HELLO_WAIT and not _host_stalled():
			_not_said.erase(id)
			print("[host] a connection that never said who it is was closed")
			_put_out(id, "Your game took too long to join.")


# The Steam account at the other end of a line (0: not over Steam). Never print it.
func _account(id: int) -> int:
	var peer = multiplayer.multiplayer_peer
	return peer.account_of(id) if peer is RoomPeer else 0


# Over Steam, before a line is even taken: may this account come in? 0: yes. -1: no. Else: in so many seconds.
func _may_come(account: int) -> int:
	var keys := [Moderation.key("steam", str(account))]
	return -1 if Moderation.banned(keys) or _out_of_room.has(keys[0]) else _still_out(keys)


func _keys_of(id: int, said: Dictionary) -> Array:
	if _account(id) != 0:
		return [Moderation.key("steam", str(_account(id)))]
	var keys := []
	if Moderation.good_install(said.get("who")):
		keys.append(Moderation.key("install", said["who"]))
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var line: ENetPacketPeer = enet.get_peer(id) if enet != null else null
	if line != null and Moderation.public_ip(line.get_remote_address()):
		keys.append(Moderation.key("ip", line.get_remote_address()))
	return keys


func set_locked(on: bool) -> void:
	locked = on
	print("[host] the room is %s" % ("locked" if on else "open"))


func _named(player_name: String) -> int:
	for id in peers:   # (exactly that one, if there is one)
		if id != 1 and not peers[id].has("kicked") and peers[id]["name"] == player_name:
			return id
	for id in peers:
		if id != 1 and not peers[id].has("kicked") and str(peers[id]["name"]).to_lower() == player_name.strip_edges().to_lower():
			return id
	return 0


# -> what to tell the host.
func ban_by_name(player_name: String, why := "") -> String:
	var id := _named(player_name) if is_host else 0
	return ban(id, why) if id != 0 else "Nobody called %s is here." % player_name


func ban(id: int, why := "", told := "The host banned you.") -> String:
	if not is_host or id == 1 or not peers.has(id) or peers[id].has("kicked"):
		return "They aren't here any more."
	var who: String = peers[id]["name"]
	var kept := Moderation.ban(who, peers[id].get("keys", []), Moderation.clean_text(why))
	kick(id, told)
	return "%s is banned from the games you host." % who if kept else "%s was kicked, but there was nothing to know them by, so they can come back. Lock the room." % who


func silence_by_name(player_name: String, on: bool) -> bool:
	var id := _named(player_name) if is_host else 0
	if id == 0:
		return false
	peers[id]["silenced"] = on
	print("[host] %s %s" % [peers[id]["name"], "is silenced" if on else "may chat again"])
	return true


func silenced_names() -> Array:
	return peers.values().filter(func(r): return r.get("silenced", false)).map(func(r): return r["name"])


# What the host refuses adds up: one a second at most, and one is forgotten every STRIKE_FADES s. A bad line is refused now and
# then; only somebody who keeps at it gets to STRIKES_OUT. (First guesses. It never bans: that is for a person to decide.)
const STRIKES_OUT := 20.0
const STRIKES_WARN := 10.0
const STRIKE_FADES := 6.0

func _strike(id: int) -> void:
	if id == 1 or not peers.has(id):
		return
	var rec: Dictionary = peers[id]
	var t := now()
	var since := t - float(rec.get("strike_at", -1000.0))
	if since < 1.0:
		return
	var had := maxf(float(rec.get("strikes", 0.0)) - since / STRIKE_FADES, 0.0)
	rec["strike_at"] = t
	rec["strikes"] = had + 1.0
	if rec["strikes"] >= STRIKES_WARN and not rec.get("strike_said", false):
		rec["strike_said"] = true
		main.host_note("%s may be cheating: the host keeps having to refuse their moves. (Esc, Players)" % rec["name"])
	if rec["strikes"] >= STRIKES_OUT and auto_kick:
		_throw_out(id, "cheating")


# Kicked by the host's game itself. The first time they can come back (it may have been their internet); the second they can't.
func _throw_out(id: int, what: String) -> void:
	if not peers.has(id) or peers[id].has("kicked"):
		return
	print("[host] threw out %s for %s" % [peers[id]["name"], what])
	Moderation.write_report(peers[id]["name"], "the host's game", "Thrown out for " + what, _facts(id))
	for k in peers[id].get("keys", []):
		_thrown_out[k] = int(_thrown_out.get(k, 0)) + 1
		if _thrown_out[k] >= 2:
			_out_of_room[k] = true
	kick(id, "The host's game kicked you: it had to refuse too much of what your game sent.")


# What the host has seen of somebody, for a report.
func _facts(id: int) -> Array:
	var rec: Dictionary = peers[id]
	var out := ["Room: %s, map: %s, version %s" % [room_on() if room_on() != "" else "direct", main.map_data.get("name", "?"), main.game_version],
			"Ping: %d ms" % ping_to(id), "This round: %d throws, %d hits" % [rec["throws"], rec["hits"]], "Known by: %s" % ", ".join(rec.get("keys", [])),
			"", "What the host refused of theirs:"]
	var refused: Array = rec.get("refused", [])
	out.append_array(refused.map(func(l): return "  " + l) if not refused.is_empty() else ["  nothing"])
	return out


# Somebody reports somebody: the reporter's game has written its own (main.report_player); the host's says what the host saw.
func send_report(about: String, why: String) -> void:
	if is_host:
		_take_report(1, about, why)
	elif multiplayer.multiplayer_peer:
		tell_report.rpc_id(1, about, why)


@rpc("any_peer", "call_remote", "reliable")
func tell_report(about: String, why: String) -> void:
	if is_host:
		_take_report(_asks_few("report", 0.05, 3.0), about, why)


func _take_report(by: int, about: String, why: String) -> void:
	if not peers.has(by):
		return
	why = Moderation.clean_text(why)
	for id in peers:
		if id != by and str(peers[id]["name"]) == about:
			Moderation.write_report(about, peers[by]["name"], why, _facts(id))
			if by != 1 and id != 1:
				main.host_note("%s reported %s%s" % [peers[by]["name"], about, ": " + why if why != "" else "."])
			return


func _mark_active(id: int) -> void:
	if peers.has(id):
		peers[id]["active_at"] = now()


func _check_idle() -> void:
	if idle_limit <= 0.0 or not (phase == "hiding" or phase == "hunting"):
		return
	var t := now()
	for id in _client_ids():
		var rec: Dictionary = peers[id]
		if rec["role"] == "demon" or rec.get("loading", false) or _silent(id):   # (still building the map, or crashed: they can't move)
			rec["active_at"] = t   # demons can sit still as long as they like (see below)
			continue
		if rec["in_round"] and t - rec.get("active_at", t) > idle_limit:
			rec["active_at"] = t
			kick(id, "You were kicked for being idle (no moving or looking around for a while).")


# Demons who haven't moved for a while taunt anyway.
func _check_still_demons() -> void:
	var t := now()
	for id in peers:
		var rec: Dictionary = peers[id]
		# (not in a test round from Creative: Ted, Dec 14, "When in test mode, please turn off the automated demon-taunting")
		# (nor while their game is still making the map: they can't move, and a shout every 30 s led the angels to them. Dec 26)
		if phase != "hunting" or test_round or not rec["in_round"] or rec["role"] != "demon" or _away_loading(rec):
			rec.erase("still_pos")
			continue
		var pos: Vector3 = rec["pos"]
		if rec.has("still_pos"):
			rec["still_pos"] = _ridden(rec, rec["still_pos"], rec.get("still_ride", -1.0), rec.get("ride_at", -1.0))   # (a belt moves them, they don't)
		rec["still_ride"] = rec.get("ride_at", -1.0)
		if not rec.has("still_pos") or pos.distance_to(rec["still_pos"]) > 0.5:
			rec["still_pos"] = pos
			rec["still_since"] = t
			rec["still_warned"] = false
			continue
		var since: float = maxf(rec["still_since"], rec["last_taunt"])
		var after := GameRules.f("still_taunt")
		if t - since >= after:
			force_taunt(id)
		elif t - since >= after - STILL_WARNING and not rec["still_warned"]:
			rec["still_warned"] = true
			if id == 1:
				main.still_warning(STILL_WARNING)
			else:
				s_still_warning.rpc_id(id, STILL_WARNING)


func force_taunt(id: int) -> void:
	var rec: Dictionary = peers[id]
	var taunt_name: String = Taunts.pick_random("angel" if rec.has("guise") else rec["role"], rec.get("forced_taunt", ""))
	rec["forced_taunt"] = taunt_name
	rec["last_taunt"] = now()
	rec["still_warned"] = false
	print("[host] %s sat still too long: forced taunt" % rec["name"])
	if id == 1:
		main.forced_taunt(taunt_name)
	else:
		s_forced_taunt.rpc_id(id, taunt_name)
		if remotes.has(rec["eid"]):
			remotes[rec["eid"]].play_taunt(taunt_name, true)
	for other in _client_ids():
		if other != id:
			s_taunt.rpc_id(other, rec["eid"] if id != 1 else my_eid, taunt_name, true)


@rpc("authority", "call_remote", "reliable")
func s_still_warning(seconds: float) -> void:
	main.still_warning(clampf(seconds, 0.0, 10.0))


@rpc("authority", "call_remote", "reliable")
func s_forced_taunt(taunt_name: String) -> void:
	if _valid_taunt("demon", taunt_name):
		print("[net] forced to taunt")
		main.forced_taunt(taunt_name)


func _broadcast_lobby() -> void:
	var names := []
	for id in peers:
		names.append(peers[id]["name"])
	main.online_lobby(names, phase)
	for id in _client_ids():
		s_lobby.rpc_id(id, names, "wait" if peers[id].has("waits") else phase)
	_send_scoreboards()
	_send_prebuild()


@rpc("authority", "call_remote", "reliable")
func s_lobby(names: Array, host_phase: String) -> void:
	main.online_lobby(names, host_phase)


# ---------------- rounds (host) ----------------

func can_start() -> bool:
	return is_host and phase == "lobby" and peers.size() >= 1   # (on your own too: Ted, Nov 26)


# A round used to start while a player's game was still building the map (a minute or more the first time on a slow PC):
# their body stood there as an easy catch, and in the Dec 19 playtest most drops came right then. Now it waits for them,
# LOADERS_WAIT at most; Start pressed again goes ahead without waiting. Whoever isn't done by then sits out till their map is there and
# comes in as an angel, as anybody does who joins in the middle (Dec 26: they stood there all the same, for up to 156 s: an easy
# catch, or the only angel). With only one player ready there is no round without them: it goes on waiting, and if the host
# won't, they are in it from the start.
const LOADERS_WAIT := 60.0
const LOADING_MOST := 240.0      # s (a first guess): longer than this nobody is taken for still loading (_away_loading)
var _start_by := 0.0             # a round is waiting for players still loading: it starts by then (0 = none waiting)


# (`within`: only those who began less than this long ago)
func _loaders(within := INF) -> int:
	var n := 0
	for id in _client_ids():
		if peers[id].get("loading", false) and now() - float(peers[id].get("loading_since", 0.0)) < within:
			n += 1
	return n


func _all_there() -> Array:
	return peers.keys().filter(func(id): return not peers[id].get("loading", false))


# In a round, and their game is still making its map: we haven't heard one step of theirs since it was sent.
func _away_loading(rec: Dictionary) -> bool:
	return rec.get("loading", false) and not rec.get("moving", false) and now() - float(rec.get("loading_since", 0.0)) < LOADING_MOST


# Who is in the round that starts now.
func _who_plays() -> Array:
	var here := _all_there()
	return here if here.size() >= 2 and not test_round else peers.keys()


func _hold_for_loaders(by_itself := false) -> bool:
	if _start_by > 0.0:
		_start_by = 0.0
		return false   # (pressed again, or it has waited long enough)
	for id in _client_ids():
		send_map(id)
	var n := _loaders(LOADERS_WAIT if by_itself and _all_there().size() >= 2 else INF)
	if n == 0:
		return false
	_start_by = now() + LOADERS_WAIT
	_start_itself = by_itself
	print("[host] waiting for %d player(s) still loading the map" % n)
	main.online_loaders(n)
	return true


func _tick_loaders() -> void:
	if _start_by <= 0.0:
		return
	if phase != "lobby" or (_start_itself and not _next_on()):   # (nobody pressed Start: too few left, or switched off)
		_start_by = 0.0
		return
	var n := _loaders()
	if n == 0 or now() >= _start_by and _all_there().size() >= 2:
		_start_by = maxf(_start_by, 0.001)
		start_round()
	else:
		main.online_loaders(n)


# A joined game has the map built and has drawn it.
@rpc("any_peer", "call_remote", "reliable")
func c_map_ready() -> void:
	var id := _asks()
	if is_host and peers.has(id) and peers[id].get("loading", false):
		peers[id]["loading"] = false
		print("[host] %s has the map (%.1f s)" % [peers[id]["name"], now() - float(peers[id].get("loading_since", now()))])
		if in_round_now() and not peers[id]["in_round"] and not solo_round and not peers[id].has("waits"):
			_add_late_joiner(id, peers[id].get("comes_as", "angel"))   # (the round didn't wait: start_round, _welcome)


# ---------- the next round by itself (Ted, Dec 21) ----------
# After a round, with NEXT_MIN_PLAYERS or more in the lobby, a countdown runs and the round starts on its own, or as soon
# as everybody has said they're ready. All of it is decided here, on the host; the others only say "ready" or "not
# ready" and show what they're told (s_next_round; next_round.gd). The host can switch it off or change the seconds
# (the lobby; saved in their settings) and can still press Start.
# Not in a fresh lobby, nor after a solo round, a test round or building together. Fewer than three: it stops, nobody is
# ready any more, and it begins again in full with the third. Somebody new, or another map: held while the map loads,
# then the whole time again (whoever was ready still is). Somebody leaving doesn't change the clock.
const NEXT_MIN_PLAYERS := 3
const NEXT_SECS_MIN := 10
const NEXT_SECS_MAX := 120
const NEXT_SECS := Facts.NEXT_SECS
enum { NEXT_OFF, NEXT_COUNTING, NEXT_HELD }   # (next_round.gd's kinds)
const READY_GAP := 0.2           # seconds between one player's ready / not ready clicks
var auto_next := true
var auto_secs := float(NEXT_SECS)
var _after_round := false        # a real round has ended since this lobby began
var _next_at := 0.0              # when the next round starts (0 = not counting)
var _next_said: Array = []       # what everyone was last told
var _start_itself := false       # the start being held for loaders was the countdown's, not the host's


func _next_on() -> bool:
	return auto_next and _after_round and phase == "lobby" and not test_round and peers.size() >= NEXT_MIN_PLAYERS


func _tick_next_round() -> void:
	var kind := NEXT_OFF
	vote.tick(_next_on())
	if _next_on():
		kind = NEXT_HELD if _start_by > 0.0 or main.map_pending() or _loaders(LOADERS_WAIT) > 0 or vote.holds() else NEXT_COUNTING
	elif phase == "lobby":
		_nobody_ready()
	if kind != NEXT_COUNTING:
		_next_at = 0.0
	else:
		if _next_at <= 0.0:
			_next_at = now() + vote.seconds(auto_secs)   # (a vote for the next map opens with it)
		var all_ready := peers.values().all(func(rec): return rec.get("ready", false))
		if vote.state == MapVote.OPEN:
			if all_ready or now() >= _next_at - MapVote.CLOSES:
				vote.close()
		elif all_ready or now() >= _next_at:
			print("[host] the next round starts by itself (%s)" % ("everyone is ready" if all_ready else "the time is up"))
			_next_at = 0.0
			main.start_online_round(true)
			return
	_say_next_round(kind)


# Told only when something about it changed (each game counts down by its own clock).
func _say_next_round(kind: int) -> void:
	if kind == NEXT_OFF and (_next_said.is_empty() or _next_said[0] == NEXT_OFF):
		return
	var names := []
	if kind != NEXT_OFF:
		for id in peers:
			if peers[id].get("ready", false):
				names.append(peers[id]["name"])
	var loading := _loaders() if kind == NEXT_HELD else 0
	var said := [kind, _next_at, names, loading, _client_ids()]
	if said == _next_said:
		return
	_next_said = said
	var left := maxf(_next_at - now(), 0.0) if kind == NEXT_COUNTING else 0.0
	main.online_next_round(kind, left, names, loading)
	for id in _client_ids():
		s_next_round.rpc_id(id, kind, left, names, loading)


@rpc("authority", "call_remote", "reliable")
func s_next_round(kind: int, seconds: float, names: Array, loading: int) -> void:
	main.online_next_round(kind, seconds, names, loading)


func set_next_round(on: bool, seconds: float) -> void:
	seconds = clampf(seconds, NEXT_SECS_MIN, NEXT_SECS_MAX)
	if seconds != auto_secs:
		_next_at = 0.0   # (counting already: again, from the new time)
	auto_next = on
	auto_secs = seconds


# ---------- the next map (Dec 25: map_vote.gd decides, vote_screen.gd shows it) ----------
const MapVote = preload("res://scripts/map_vote.gd")
var vote := MapVote.new()


func _init() -> void:
	vote.net = self
	kick_vote.net = self
	add_child(kick_vote)


# The host's setting (MapVote.PICK, VOTE, SURPRISE).
func set_next_map(how: int) -> void:
	if how != vote.how and vote.state != MapVote.NOT_YET:
		vote.picked_by_hand()
	vote.how = how


func send_vote(card: int) -> void:
	if is_host:
		vote.cast(1, card)
	elif multiplayer.multiplayer_peer:
		vote_cast.rpc_id(1, card)


@rpc("any_peer", "call_remote", "reliable")
func vote_cast(card) -> void:
	var id := _asks()
	if not is_host or not peers.has(id) or typeof(card) != TYPE_INT or not _next_on():
		return
	vote.click(id, card, now())


# (These three carry the cards and how many votes each has. Who voted for what is never sent to anybody.)
@rpc("authority", "call_remote", "reliable")
func s_vote_open(cards: Array, counts: Array) -> void:
	main.online_vote_open(cards, counts)


@rpc("authority", "call_remote", "reliable")
func s_vote_count(counts: Array) -> void:
	main.online_vote_count(counts)


@rpc("authority", "call_remote", "reliable")
func s_vote_done(card: int, end: int, counts: Array) -> void:
	main.online_vote_done(card, end, counts)


# ---------- a vote to kick somebody, while the host is away (Dec 27: kick_vote.gd decides, kick_vote_bar.gd shows it) ----------
# (Named to come last, as still_here.)
var kick_vote := preload("res://scripts/kick_vote.gd").new()


@rpc("any_peer", "call_remote", "reliable")
func vote_kick_ask(who) -> void:
	var id := _asks_few("kick vote", 1.0, 6.0)
	if is_host and peers.has(id) and typeof(who) == TYPE_STRING:
		vote_kick_told.rpc_id(id, kick_vote.ask(id, who))


@rpc("any_peer", "call_remote", "reliable")
func vote_kick_say(n, yes) -> void:
	var id := _asks_few("kick vote", 1.0, 6.0)
	if is_host and peers.has(id) and typeof(n) == TYPE_INT and typeof(yes) == TYPE_BOOL:
		kick_vote.cast(id, n, yes)


# (Names as the Players window has them, and numbers. Who asked for the vote and who said what goes to nobody.)
@rpc("authority", "call_remote", "reliable")
func vote_kick_show(can: bool, row: Array) -> void:
	kick_vote.told(can, row)


@rpc("authority", "call_remote", "reliable")
func vote_kick_told(text: String) -> void:
	main.host_note(text.substr(0, 200))
	main.players_panel.say(text.substr(0, 200))


func send_ready(on: bool) -> void:
	if is_host:
		_set_ready(1, on)
	elif multiplayer.multiplayer_peer:
		c_ready.rpc_id(1, on)


@rpc("any_peer", "call_remote", "reliable")
func c_ready(on) -> void:
	if is_host:
		_set_ready(_asks(), on)


func _set_ready(id: int, on) -> void:
	if typeof(on) != TYPE_BOOL or not peers.has(id) or not _next_on():
		return
	var rec: Dictionary = peers[id]
	if now() - float(rec.get("ready_at", -10.0)) < READY_GAP:
		return   # (no flooding: each change goes out to everybody)
	rec["ready_at"] = now()
	rec["ready"] = on


func _nobody_ready() -> void:
	for id in peers:
		peers[id]["ready"] = false


# How many start as angels: as many as the host says (Dec 28, game_rules.gd "angels"), or that share of the players, rounded down (Ted,
# Jan 1 2027: 2 players 1 and 1, 3: 1 and 2, 4: 2 and 2, 5: 2 and 3; it was about one for every three). At least one on each side.
# (Somebody on their own has picked a side: solo_role. A test round from Creative goes by the standard share.)
static func angels_for(players: int, wanted: int, share := 0.5) -> int:
	return clampi(wanted if wanted > 0 else floori(players * share + 0.001), 1, maxi(players - 1, 1))


func start_round(by_itself := false) -> void:
	if not can_start():
		return
	if not test_round and _hold_for_loaders(by_itself):
		return
	_after_round = false
	_nobody_ready()
	vote.reset()
	kick_vote.round_began = now()
	round_seed = main.take_seed()
	ride_zero = Rides.host_now()
	GameRules.current = main.active_rules()
	if main._check_round_skills():   # (our own random skills: one of them may have been switched off since)
		send_loadout(main.skills_now())
	_used_eids.clear()
	_gone.clear()
	_hid.clear()
	for id in peers:
		peers[id].erase("waits")
		peers[id].erase("comes_as")
		peers[id].erase("backs")
		if peers[id].has("picks"):
			_picks(peers[id], peers[id]["picks"])   # (the host may have switched skills off, or on again, since they came)
	minions.clear()
	_clear_remotes()
	var ids := _who_plays()
	ids.shuffle()
	var angel_count := angels_for(ids.size(), 0 if test_round else int(GameRules.current["angels"]), 0.5 if test_round else GameRules.f("angel_share"))
	solo_round = ids.size() < 2
	_solo_waiting.clear()
	for id in ids:
		_wear_next(id)   # (a look changed a moment ago: worn from the start)
	if solo_round:
		angel_count = 1 if solo_role == "angel" else 0   # on your own: the team you picked (Sara, Nov 25; Ted, Nov 26)
	for i in ids.size():
		var rec: Dictionary = peers[ids[i]]
		rec["role"] = "angel" if i < angel_count else "demon"
		if forced_roles.has(rec["name"]):
			rec["role"] = forced_roles[rec["name"]]
		_new_body(rec)
		rec["form"] = ""
		rec["aura_until"] = 0.0
		rec["health"] = DEMON_HEALTH
		rec["stamina"] = THROW_STAMINA_MAX
		rec["stamina_time"] = now()
		rec["in_round"] = true
		rec["redeemed"] = false
		_reset_round_mirrors(rec)
		rec["throws"] = 0
		rec["hits"] = 0
	var starts: Array = main.round_starts(ids.map(func(id: int) -> String: return peers[id]["role"]), round_seed)   # (one each)
	for i in ids.size():
		_place(peers[ids[i]], starts[i])
	phase = "hiding"
	phase_time = 3.0 if test_round else hide_time   # (a test round from Creative skips the wait)
	looks = _looks()   # (before the host's own copies of everyone are made: built once, in the right look)
	# (full-set team bonuses: from who wears what on which team; sent with the round start, and again whenever it changes)
	SetBonuses.set_active(_sets_worn())
	print("[host] set bonuses: %s" % (", ".join(SetBonuses.active) if not SetBonuses.active.is_empty() else "none"))
	for id in ids:
		_send_round_start(id)
	for id in ids:
		if id != 1:
			_ensure_host_remote(id)
	for id in _client_ids():
		if not id in ids:
			main.host_note("%s is still loading the map, and comes in as an angel when it's there." % peers[id]["name"])
			s_lobby.rpc_id(id, peers.values().map(func(r): return r["name"]), phase)   # ("a round is in progress, you'll join it in a moment")
	_broadcast_count()
	_send_looks()
	print("[host] round started: %d angel(s), %d demon(s)" % [angel_count, ids.size() - angel_count])
	_start_demons = ids.size() - angel_count
	TeamLean.begin(_start_demons, ids.size() - _start_demons, round_seed)   # (team ahead: who started where, the helps' order)
	_xp_begin(ids)   # (unlocks)


# The host moves a player (spawn, respawn). Updates already on their way from the
# old spot are expected for a moment, so they're quietly ignored, not flagged.
func _reset_round_mirrors(rec: Dictionary) -> void:
	rec["hp"] = 1.0
	rec["hatred"] = HATRED_MAX_MIRROR   # demons start each round with full Hatred
	rec["fly_sprint"] = SPRINT_MAX_MIRROR
	rec.erase("fs_at")
	for k in ["room", "rise", "pushed_until", "sent", "flung_until", "high_ok", "shrine_at", "late_swap"] + OF_THE_MOMENT:
		rec.erase(k)
	rec["flying"] = false   # (their game says nothing until it has started the round: no roar left over from the last one)
	rec["sneak"] = false
	_landed(rec)
	rec["skill_ready"] = {}
	rec["melee_ready"] = 0.0
	rec["active_at"] = now()
	rec["dash_until"] = 0.0
	rec["locked_until"] = 0.0
	for k in ["fast_hatred_until", "quick_throw_until", "quick_skills_until", "sense_until", "vanish_until", "exhausted_until", "scalded_until"]:
		rec[k] = 0.0
	if rec.has("guise"):
		rec.erase("guise")
		if remotes.has(rec["eid"]):
			remotes[rec["eid"]].set_guise({}, false, false)
	rec["sense_near"] = false
	rec["anim_n"] = 0


func _place(rec: Dictionary, pos: Vector3) -> void:
	# Updates sent from where they WERE can keep arriving for a while (laggy players),
	# so remember that spot and quietly ignore them.
	rec["moved_from"] = rec["pos"]
	rec["moved_until"] = now() + 3.0
	rec["moved_to"] = pos
	rec["came"] = false
	rec["arrived"] = false
	rec["wall_from"] = pos
	rec.erase("looked_at")
	rec["moved_wait"] = now() + (MOVED_WAIT if rec["pos"].distance_to(pos) > MOVED_FAR else 0.0)
	rec["pos"] = pos
	rec["valid_pos"] = pos
	rec["last_time"] = now()
	rec["grace_until"] = now() + 1.0
	_jump_from(rec, pos.y)
	rec.erase("hop")


# An update from before the host moved them (a catch, a teleport): it says they are still at the old place. They come in
# order, so once one has come from near the new place no older one can follow. (Dec 20: one that came a second late, from
# a busy PC, was believed when the old place wasn't far off; the next one, from where they really were, then looked like
# a leap, and an honest player was noted as moving too fast and put back where they had been caught.)
const MOVED_FAR := 4.0     # m: moves shorter than this (shoves) aren't waited for
const MOVED_WAIT := 10.0   # s at most

static func from_before_move(rec: Dictionary, pos: Vector3, t: float) -> bool:
	if t >= float(rec.get("moved_wait", 0.0)):
		return false
	if pos.distance_to(rec["moved_from"]) < pos.distance_to(rec["moved_to"]):
		return true
	rec["moved_wait"] = 0.0
	return false


# What one player is allowed to know about everyone else: entity id, role,
# and a name ONLY for fellow angels. Demons never see any names, not even
# each other's (a demon's game could otherwise give teammates away to a cheater).
func _roster_for(viewer_id: int) -> Array:
	var viewer_role: String = peers[viewer_id]["role"]
	var roster := []
	for id in peers:
		var rec: Dictionary = peers[id]
		if id == viewer_id or not rec["in_round"]:
			continue
		if viewer_role == "angel" and rec.has("guise"):
			roster.append([rec["eid"], rec["guise"]["as"] if rec["guise"]["seen"].get(viewer_id, false) else "", "angel"])   # (_who_sees)
			continue
		var shown_name: String = rec["name"] if rec["role"] == viewer_role and viewer_role == "angel" else ""
		roster.append([rec["eid"], shown_name, rec["role"]])
	# Minions are listed just like any demon (no name), so nothing gives them away.
	for owner in minions:
		if owner != viewer_id:
			roster.append([minions[owner]["eid"], "", "demon"])
	roster.sort()   # (by the bodies' numbers: _states_for)
	return roster


func _send_round_start(id: int, back := {}) -> void:   # (back: _as_they_were)
	var rec: Dictionary = peers[id]
	rec["bonk_wait"] = phase_time if phase == "hiding" else 0.0
	send_map(id)   # (the map goes first: same channel, so it always arrives before the round)
	if id != 1:
		s_rules.rpc_id(id, GameRules.current)   # (and the rules: the same channel, so before the round too)
		s_set_bonuses.rpc_id(id, SetBonuses.active)   # (and the round's set bonuses, by set id only: never who)
	if id == 1:
		my_eid = rec["eid"]
		main.online_round_start(round_seed, rec["role"], rec["pos"], phase, phase_time)
		_apply_roster(_roster_for(1))
	else:
		# (everyone's looks come with it: each body is built once, in the right look, from the start: Dec 9)
		s_round_start.rpc_id(id, round_seed, rec["role"], rec["pos"], phase, phase_time, rec["eid"], _roster_for(id), _looks(rec["role"]), back, ride_zero)
		# (which doors stand open: after a moment, once the joiner's map is built)
		get_tree().create_timer(1.0).timeout.connect(func():
			if peers.has(id):
				s_doors.rpc_id(id, DoorLeaf.open_list(get_tree()))
				swing_list.rpc_id(id, SwingGate.states(get_tree())))   # (after it: which way those that swing either way went)
		# (powerables: which links are switched, at the same moment: power_links.gd)
		get_tree().create_timer(1.0).timeout.connect(func():
			if peers.has(id):
				s_powers.rpc_id(id, PowerLinks.states()))


# ---------- doors (E): the host swings them, everyone sees the same ----------
func on_local_door(at: Vector3) -> void:
	if not main.in_online_round():
		return
	if is_host:
		_host_door(1, at)
	else:
		c_door.rpc_id(1, at)


@rpc("any_peer", "call_remote", "reliable")
func c_door(at: Vector3) -> void:
	if is_host:
		_host_door(_asks_few("door", 10.0, 40.0), at)


func _host_door(id: int, at: Vector3) -> void:
	if not peers.has(id) or not at.is_finite() or _waits(id):
		return
	var d = DoorLeaf.find(get_tree(), at)
	if d == null:
		return
	var rec: Dictionary = peers[id]
	if id != 1 and (not rec["in_round"] or (rec["pos"] as Vector3).distance_to(d.middle()) > DoorLeaf.REACH + DoorLeaf.HOST_SLACK + 1.2):
		return
	var t := now()
	if t - float(d.get_meta("net_at", -100.0)) < 0.35:
		return
	d.set_meta("net_at", t)
	if d.has_method("worked"):   # (a gate that swings either way: away from them; it tells everyone itself)
		d.worked(main.player.global_position if id == 1 else rec["pos"])
		return
	work_door(d)


# (an umbrella opens again by itself too: parasol_fold.gd)
func work_door(d: Node) -> void:
	d.toggle()
	for other in _client_ids():
		s_door.rpc_id(other, d.key(), d.open)


@rpc("authority", "call_remote", "reliable")
func s_door(at: Vector3, open: bool) -> void:
	var d = DoorLeaf.find(get_tree(), at)
	if d != null:
		d.set_open(open, false)


@rpc("authority", "call_remote", "reliable")
func s_doors(list: Array) -> void:
	DoorLeaf.apply_list(get_tree(), list)


# ---------- gates that swing away from whoever pushes them (Dec 23, swing_gate.gd): the host says which way ----------
# (Where the gate stands and which way it goes is all anyone is sent: never who or what pushed it. Their names sort after
# s_kicked, which an older game still has to understand.)
func on_local_swing(at: Vector3, by_decoy := false) -> void:   # (never the host's: swing_gate.gd leaned)
	if main.in_online_round() and not is_host:
		swing_ask.rpc_id(1, at, by_decoy)


@rpc("any_peer", "call_remote", "reliable")
func swing_ask(at: Vector3, by_decoy := false) -> void:
	var id := _asks_few("swing", 20.0, 80.0)
	if not is_host or not peers.has(id) or not peers[id]["in_round"] or not at.is_finite() or _waits(id):
		return
	var g = DoorLeaf.find(get_tree(), at)
	var who: Dictionary = minions.get(id, {}) if by_decoy else peers[id]
	if g != null and g.has_method("pushed_from") and not who.is_empty() and g.near(who["pos"]):
		g.pushed_from(who["pos"], id)


func say_swing(at: Vector3, way: int, only := 0, but := 0) -> void:
	for other in _client_ids():
		if other != but and only in [0, other]:
			swing_set.rpc_id(other, at, way)


@rpc("authority", "call_remote", "reliable")
func swing_set(at: Vector3, way: int) -> void:
	var g = DoorLeaf.find(get_tree(), at)
	if g != null and g.has_method("pushed_from"):
		g.go(way)


@rpc("authority", "call_remote", "reliable")
func swing_list(list: Array) -> void:
	SwingGate.put(get_tree(), list)


# ---------- powerables (X on a switch, touching a plate): the host says, everyone sees the same ----------
# (Ted, Dec 10; power_links.gd. A trigger is known by where it stands, as a door is. Nothing in s_power says who.)
func on_local_power(at: Vector3) -> void:
	if not main.in_online_round():
		return
	if is_host:
		_host_power(1, at)
	else:
		c_power.rpc_id(1, at)


@rpc("any_peer", "call_remote", "reliable")
func c_power(at: Vector3) -> void:
	if is_host:
		_host_power(_asks_few("power", 10.0, 40.0), at)


# The host: a prop was knocked onto a plate, or a decoy is on it (`own`: his own, which the others see late: _power_late. A guest's he sees late himself).
func prop_on_plate(plate: Node3D, own := false) -> void:
	if not is_host:
		return
	if own:
		_power_late(plate)
	else:
		_power_now(plate)


func _host_power(id: int, at: Vector3) -> void:
	if not peers.has(id) or not at.is_finite() or _waits(id):
		return
	var tr = PowerLinks.find(at)
	if tr == null:
		return
	var rec: Dictionary = peers[id]
	if id != 1 and (not rec["in_round"] or not PowerLinks.reach_ok(tr, rec["pos"])):
		return
	var t := now()
	if t - float(tr.get_meta("net_at", -100.0)) < PowerLinks.RATE * 0.8:
		return
	tr.set_meta("net_at", t)
	if tr.is_switch():
		_power_now(tr)
		return
	_power_late(tr)


# (a plate: everyone sees whoever stepped on it that much late, but a knocked prop on time. It must answer both as they
# are seen to touch it, or it would tell a disguise from a real one)
func _power_late(tr: Node3D) -> void:
	var this_round := round_seed
	get_tree().create_timer(SwingGate.SEEN_LATE).timeout.connect(func() -> void:
		if is_instance_valid(tr) and is_host and round_seed == this_round and main.in_online_round():
			_power_now(tr))


func _power_now(tr: Node3D) -> void:
	var moment := Rides.host_now()
	var n: int = PowerLinks.host_fire(tr, moment)
	for other in _client_ids():
		s_power.rpc_id(other, int(tr.link), n, tr.key(), moment)


@rpc("authority", "call_remote", "reliable")
func s_power(link: int, count: int, at: Vector3, moment := -1.0) -> void:
	PowerLinks.remote_set(link, count, at, moment)


@rpc("authority", "call_remote", "reliable")
func s_powers(list: Array) -> void:
	PowerLinks.apply_states(list)


# The round's full-set team bonuses (set_bonuses.gd): which sets are in play, nothing about who wears them.
@rpc("authority", "call_remote", "reliable")
func s_set_bonuses(list: Array) -> void:
	main.set_bonuses_changed(list)
	print("[net] set bonuses: %s" % (", ".join(SetBonuses.active) if not SetBonuses.active.is_empty() else "none"))


# The Stained-glass Saint's wearer only: rough places of invisible demons near us (no ids), a few times a second.
@rpc("authority", "call_remote", "unreliable")
func s_shimmer(points: PackedVector3Array) -> void:
	if main.player.role != "angel" or points.size() > SetBonuses.MAX_SHIMMER:
		return
	for pt in points:
		if not pt.is_finite():
			return
	SetBonuses.show_shimmer(main.fx_parent(), points)


# Host: the two set bonuses that act from where their wearer stands (the Saint's shimmer, the Lantern Guide's
# light that minions fade in). Every SAINT_SEND_EVERY seconds.
var _bonus_accum := 0.0
var _bonus_rng := RandomNumberGenerator.new()   # (its own: the global one shifts seeded test layouts)


func _set_bonus_tick(delta: float) -> void:
	_bonus_accum += delta
	if _bonus_accum < SetBonuses.SAINT_SEND_EVERY or SetBonuses.active.is_empty():
		return
	_bonus_accum = 0.0
	var people := []
	var hidden := []
	for id in peers:
		var rec: Dictionary = peers[id]
		if not rec["in_round"] or rec["role"] == "":
			continue
		people.append([id, rec["role"], rec.get("outfits", _clean_outfits({}))[rec["role"]], rec["pos"], true])
		if rec["role"] == "demon" and _is_vanished(id):
			hidden.append([rec["pos"], str(rec.get("form", "")) == ""])
	var plan := SetBonuses.shimmer_plan(people, hidden, _bonus_rng)
	for viewer in plan:
		if viewer == 1:
			SetBonuses.show_shimmer(main.fx_parent(), plan[viewer])
		elif peers.has(viewer):
			s_shimmer.rpc_id(viewer, plan[viewer])
	var spots := SetBonuses.lantern_spots(people)
	if not spots.is_empty():
		for owner in minions.keys():
			if SetBonuses.near_lantern(spots, minions[owner]["pos"]):
				_minion_gone(owner, true)


# The host's game rules (gravity, stamina, damage...): every game plays by them this round.
@rpc("authority", "call_remote", "reliable")
func s_rules(d: Dictionary) -> void:
	GameRules.current = GameRules.clean(d)
	print("[net] rules: " + GameRules.summary(GameRules.current))


# ---------- "What's different here?" (Dec 28) ----------
# What the room plays by, for whoever sits in its lobby: rules, times, skills that are off, how the next map is chosen. s_rules comes
# with a round and is what that round goes by; this is only to be read, and touches no rules at all (host_sets.gd cleans it and has the
# words for it). Said to everybody who joins, and to all of them once the host has changed something.
const HOUSE_EVERY := 0.5         # s between two looks at whether something is new (a first guess)
var _house_said := {}
var _house_at := 0.0


func _house() -> Dictionary:
	var d: Dictionary = HostSets.changes(main.house_now())
	d["next_map"] = vote.how
	return d


func _tick_house() -> void:
	if phase != "lobby" or now() < _house_at:
		return
	_house_at = now() + HOUSE_EVERY
	var d := _house()
	if d == _house_said:
		return
	_house_said = d
	for id in _client_ids():
		s_room_rules.rpc_id(id, d)


@rpc("authority", "call_remote", "reliable")
func s_room_rules(d) -> void:
	main.house_told(HostSets.told(d))


# ---------------- the map ----------------
# The host's map is sent to everyone as plain map data; each joiner checks and
# builds it (it can't contain anything but pieces). Sent when they join, when the
# host picks another map, and before every round, unless they already have it.

# The map's fingerprint and what is sent of it both read every piece (40 ms each on a big one), so each is worked out once
# for every change of the map. Its hash (under 1 ms) tells of any change, wherever it was made.
var _map_hash := 0
var _map_print := ""
var _map_packed := []

func map_print() -> String:
	var h: int = main.map_data.hash()
	if _map_print == "" or h != _map_hash:
		_map_hash = h
		_map_print = MapData.fingerprint(main.map_data)
		_map_packed = []
	return _map_print


func send_map(id: int) -> void:
	if id == 1 or not peers.has(id):
		return
	var print_now := map_print()
	if peers[id].get("has_map", "") == print_now:
		return
	peers[id]["has_map"] = print_now
	peers[id]["loading"] = true
	peers[id]["loading_since"] = now()
	peers[id].erase("moving")
	if _map_packed.is_empty():
		_map_packed = pack_map(MapData.to_text(main.map_data))
	s_map.rpc_id(id, _map_packed)


func send_map_to_all() -> void:
	for id in _client_ids():
		send_map(id)
	_broadcast_lobby()


@rpc("authority", "call_remote", "reliable")
func s_map(packed: Array) -> void:
	_map_came = Time.get_ticks_msec()   # (one that can't be read too: nobody waits for it any more, main._till_their_map)
	var text := unpack_map(packed)
	var m := _their_map(text)
	if m.is_empty():
		return
	if main.map_pending() or MapData.fingerprint(m) != map_print():   # (pending: only part built)
		main.take_map(m, text, _map_there)
	else:
		_map_there()


# The host's map, checked. {}: there is none to be had; one too heavy for this PC (map_cost.gd) sends us back to the menu.
func _their_map(text: String) -> Dictionary:
	var m := MapData.from_text(text)
	if m.is_empty():
		push_warning("The host's map couldn't be read.")
	elif MapCost.too_heavy(m):
		main.online_disconnected(MapCost.TOO_HEAVY)
		return {}
	return m


var _map_came := 0   # (msec) when the host's last map came

func _map_there() -> void:
	print("[net] map: %s (%.1f s)" % [main.map_data["name"], (Time.get_ticks_msec() - _map_came) / 1000.0])
	_say_map_ready()


# (after its first pictures: the graphics card compiles what the map needs then, which can stand the game still too)
func _say_map_ready() -> void:
	for i in 3:
		await get_tree().process_frame
	if is_inside_tree() and multiplayer.multiplayer_peer != null and not main.map_pending() \
			and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		c_map_ready.rpc_id(1)   # (pending: the host has sent another meanwhile, and that one is the one to be ready with)
		_ask_time_anew()


# A map's text squeezed for sending (Dec 9: a big map went as plain text, close to the relay's 256 KB a packet):
# [original size, zstd bytes]. Both ends are the same build. Nothing bigger than a map file may be is unpacked.
static func pack_map(text: String) -> Array:
	var raw := text.to_utf8_buffer()
	return [raw.size(), raw.compress(FileAccess.COMPRESSION_ZSTD)]


static func unpack_map(packed: Array) -> String:
	if packed.size() != 2 or typeof(packed[0]) != TYPE_INT or typeof(packed[1]) != TYPE_PACKED_BYTE_ARRAY:
		return ""
	var n: int = packed[0]
	if n <= 0 or n > MapData.MAX_BYTES:
		return ""
	var raw: PackedByteArray = (packed[1] as PackedByteArray).decompress(n, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != n or not is_text(raw):
		return ""
	return raw.get_string_from_utf8()


# Are these bytes text (UTF-8)? Asked before they are made into it: Godot writes a line in the log for every one that isn't.
# (Eight at a time while they are plain letters, as nearly all of a map is: 400 KB in some 10 ms.)
const HIGH_BITS := -0x7F7F7F7F7F7F7F80

static func is_text(raw: PackedByteArray) -> bool:
	if raw.has(0):
		return false
	var i := 0
	var n := raw.size()
	while i < n:
		if i + 8 <= n and raw.decode_s64(i) & HIGH_BITS == 0:
			i += 8
			continue
		var c := raw[i]
		if c < 0x80:
			i += 1
			continue
		var more := 1 if c >= 0xC2 and c < 0xE0 else 2 if c >= 0xE0 and c < 0xF0 else 3 if c >= 0xF0 and c < 0xF5 else 0
		if more == 0 or i + more >= n:
			return false
		var code := c & (0x3F >> more)
		for j in range(1, more + 1):
			if raw[i + j] & 0xC0 != 0x80:
				return false
			code = code << 6 | raw[i + j] & 0x3F
		if more == 2 and (code < 0x800 or code >= 0xD800 and code < 0xE000) or more == 3 and (code < 0x10000 or code > 0x10FFFF):
			return false
		i += more + 1
	return true


# ---- how everyone looks ----
# Each player's outfit for their current team, keyed by their (anonymous) entity id, and each minion
# dressed like its owner. Sent whenever who's who changes.

static func _clean_outfits(o) -> Dictionary:
	if typeof(o) != TYPE_DICTIONARY:
		o = {}
	return {"angel": Characters.clean_outfit(o.get("angel"), "angel"), "demon": Characters.clean_outfit(o.get("demon"), "demon")}


func send_outfits(o: Dictionary) -> void:
	if is_host:
		if peers.has(1):
			peers[1]["outfits"] = _clean_outfits(o)
			_send_looks()
			_send_prebuild()
	elif multiplayer.multiplayer_peer:
		c_outfits.rpc_id(1, o)


@rpc("any_peer", "call_remote", "reliable")
func c_outfits(o: Dictionary) -> void:
	if not is_host:
		return
	var id := _asks()
	if not peers.has(id):
		return
	# (no flooding: the newest goes out in a moment. Counted before it is looked at: checking one look takes the host a
	# good 10 ms, and thousands of them, from a hacked game, stopped the game for everybody.)
	var waiting: bool = peers[id].has("outfit_next")
	peers[id]["outfit_next"] = o
	if waiting:
		return
	if now() - peers[id].get("outfit_time", -10.0) < 0.5:
		get_tree().create_timer(0.5).timeout.connect(_take_outfits.bind(id))
	else:
		_take_outfits(id)


func _take_outfits(id: int) -> void:
	if not _wear_next(id):
		return
	peers[id]["outfit_time"] = now()
	_send_looks()
	_send_prebuild()


func _wear_next(id: int) -> bool:
	if not peers.has(id) or not peers[id].has("outfit_next"):
		return false
	peers[id]["outfits"] = _clean_outfits(peers[id]["outfit_next"])
	peers[id].erase("outfit_next")
	return true


# (`viewer`: the team of whoever it is for. "": as it is.)
func _looks(viewer := "") -> Dictionary:
	var out := {}
	for id in peers:
		var rec: Dictionary = peers[id]
		if rec["in_round"] and rec["role"] != "":
			out[rec["eid"]] = rec["guise"]["outfit"] if viewer == "angel" and rec.has("guise") else rec.get("outfits", _clean_outfits({}))[rec["role"]]
	for owner in minions:
		if peers.has(owner):
			out[minions[owner]["eid"]] = peers[owner].get("outfits", _clean_outfits({}))["demon"]
	out.sort()   # (by the bodies' numbers: _states_for)
	return out


# The full sets worn right now by everyone in the round, on the team they're on now (SetBonuses.compute's list).
func _sets_worn() -> Array:
	var worn := []
	for id in peers:
		var rec: Dictionary = peers[id]
		if rec["in_round"] and rec["role"] != "":
			worn.append([rec["role"], rec.get("outfits", _clean_outfits({}))[rec["role"]]])
	return SetBonuses.compute(worn)


# Someone changed outfit, changed sides, came or went: the bonuses follow what is worn now (Ted, Dec 20: "the effects
# should always stay current with who is wearing which outfit. Otherwise, people could stack buffs easily"). Only the
# list of sets goes out, as ever, never whose changed.
func _refresh_set_bonuses() -> void:
	if not is_host or not phase in ["hiding", "hunting"]:
		return
	var worn := _sets_worn()
	if worn == SetBonuses.active:
		return
	print("[host] set bonuses now: %s" % (", ".join(worn) if not worn.is_empty() else "none"))
	main.set_bonuses_changed(worn)
	for id in _client_ids():
		if peers[id]["in_round"]:
			s_set_bonuses.rpc_id(id, worn)


func _send_looks() -> void:
	_refresh_set_bonuses()
	var looks := _looks()
	_apply_looks(looks)
	var swapped := peers.values().any(func(rec: Dictionary) -> bool: return rec.has("guise"))
	for id in _client_ids():
		s_looks.rpc_id(id, _looks("angel") if swapped and peers[id]["role"] == "angel" and peers[id]["in_round"] else looks)


@rpc("authority", "call_remote", "reliable")
func s_looks(l: Dictionary) -> void:
	_apply_looks(l)
	print("[net] outfits for %d players" % l.size())


# Lobby: every look anyone here might wear (both teams'), with nothing to say whose, deduplicated and shuffled, so
# each game builds them in the background before the round (scripts/body_builder.gd; Dec 9: building them all at
# round start froze games for seconds and got players dropped). Sent only when the set changes.
var _prebuilt_sig := ""


func _send_prebuild() -> void:
	if not is_host or phase != "lobby":
		return
	var seen := {}
	var all := []
	for id in peers:
		var o: Dictionary = peers[id].get("outfits", _clean_outfits({}))
		for team in ["angel", "demon"]:
			var k: String = team + JSON.stringify(o[team], "", true)
			if not seen.has(k):
				seen[k] = true
				all.append([team, o[team]])
	var keys := seen.keys()
	keys.sort()
	var sig := str(hash("|".join(PackedStringArray(keys))))
	var rng := RandomNumberGenerator.new()   # (its own: the global one lays out seeded test maps)
	rng.randomize()
	for i in range(all.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = all[i]
		all[i] = all[j]
		all[j] = tmp
	if sig != _prebuilt_sig:
		_prebuilt_sig = sig
		_prebuild(all)
	for id in _client_ids():
		if peers[id].get("prebuilt", "") != sig:
			peers[id]["prebuilt"] = sig
			s_prebuild.rpc_id(id, all)


@rpc("authority", "call_remote", "reliable")
func s_prebuild(all: Array) -> void:
	_prebuild(all)


func _prebuild(all: Array) -> void:
	for e in all.slice(0, 2 * MAX_PLAYERS):
		if e is Array and e.size() == 2 and str(e[0]) in ["angel", "demon"] and e[1] is Dictionary:
			Bodies.prebuild(str(e[0]), e[1])


var looks := {}                  # entity id -> outfit


func _apply_looks(l: Dictionary) -> void:
	looks = l
	for eid in l:
		if remotes.has(int(eid)) and typeof(l[eid]) == TYPE_DICTIONARY:
			# (as sent: its body is made, and the outfit checked, for its own team when that is known. It was cleaned
			# here as an angel's while the team wasn't known yet, which turned a demon's look into the default)
			var r: RemotePlayer = remotes[int(eid)]
			r.set_outfit(l[eid])
			var team: String = r.team if r.team != "" else r.role
			if team in ["angel", "demon"]:
				Bodies.prebuild(team, l[eid])


func _send_rosters() -> void:
	_send_looks()
	_apply_roster(_roster_for(1))
	for id in _client_ids():
		if peers[id]["in_round"]:
			s_roster.rpc_id(id, _roster_for(id))


# Someone joined while the host plays alone: the round restarts with them in a few seconds, unless the
# host clicks to keep going (main.gd's pop-up).
func _solo_joined(id: int) -> void:
	_solo_waiting.append(id)
	var names := []
	for w in _solo_waiting:
		if peers.has(w):
			names.append(peers[w]["name"])
	main.solo_join_prompt(", ".join(names), SOLO_RESTART_IN)
	print("[host] %s joined a solo round" % peers[id]["name"])


# The pop-up ran out: start over with everyone.
func solo_restart() -> void:
	if not is_host or not solo_round or _solo_waiting.is_empty():
		return
	_solo_waiting.clear()
	var was_test := test_round
	_back_to_lobby()
	test_round = was_test
	start_round()


# The host kept their round: the newcomers join it, on the other team (so there's someone to play against).
func solo_keep() -> void:
	if not is_host or not solo_round:
		return
	solo_round = false
	var other := "demon" if peers[1]["role"] == "angel" else "angel"
	for w in _solo_waiting:
		if peers.has(w) and not peers[w]["in_round"]:
			if peers[w].get("loading", false):
				peers[w]["comes_as"] = other   # (once their map is there: c_map_ready)
			else:
				_add_late_joiner(w, other)
	_solo_waiting.clear()


# One of their team's starts, by chance, with no team-mate standing on it. (Dec 24: somebody who joined could be put on the
# very spot where an angel stood waiting. Each game then pushes its own body out of the other, both the same way, and the two
# slid to the edge of the map.) Team-mates only: where you land must not tell of a demon hiding there.
const START_ROOM := 1.2   # m between two middles

func _free_start(id: int) -> Vector3:
	var role: String = peers[id]["role"]
	var spots: Array = main.start_spots(role)
	var near := spots.slice(0, 8)   # (these first: nothing is scattered there)
	near.shuffle()
	var best: Vector3 = near[0]
	var most := -1.0
	for at: Vector3 in near + spots.slice(8):
		if most >= START_ROOM:
			break
		var room := START_ROOM
		for other in peers:
			if other != id and peers[other]["in_round"] and peers[other]["role"] == role:
				var there: Vector3 = peers[other]["pos"]
				room = minf(room, Vector2(at.x - there.x, at.z - there.z).length())
		if room > most:
			most = room
			best = at
	return best


func _add_late_joiner(id: int, role := "angel") -> void:
	var rec: Dictionary = peers[id]
	rec["role"] = role   # late joiners hunt (unless they're joining a solo demon's round)
	rec["redeemed"] = false
	_reset_round_mirrors(rec)
	_new_body(rec)
	rec["form"] = ""
	rec["in_round"] = true
	_xp_join(rec)   # (unlocks: a late joiner's XP counts from now)
	rec["stamina"] = THROW_STAMINA_MAX
	rec["stamina_time"] = now()
	_place(rec, _free_start(id))
	_send_round_start(id)
	_send_props(id)
	_ensure_host_remote(id)
	_send_rosters()
	_broadcast_count()
	get_tree().create_timer(1.0).timeout.connect(_catch_up.bind(id))


# What has become of the goods. First how each belt's and big wheel's time went, if somebody has pulled its lever: where the goods on it are
# hangs on that. (Dec 26: it came a second later with the other levers. Till then the real ones were somewhere else, and those that
# somebody hides as were where they belong.)
func _send_props(id: int) -> void:
	var belts := PowerLinks.states().filter(func(e: Array) -> bool: return not (e[3] as Array).is_empty())
	if not belts.is_empty():
		s_powers.rpc_id(id, belts)
	var props_now: Array = main.prop_state()
	s_prop_state.rpc_id(id, props_now[0], props_now[1])


# What somebody who came in mid-round can't have seen happen, after the same moment as the doors: their team's power-ups
# lying about, and how disguises were left (E: an oven that stands open).
func _catch_up(id: int) -> void:
	if not peers.has(id) or not peers[id]["in_round"] or not main.in_online_round():
		return
	_show_team_powerups(id)
	s_lean.rpc_id(id, TeamLean.lean, TeamLean.helped, TeamLean.helps)
	_tell_anims(id)


func _tell_anims(id: int) -> void:
	for other in peers:
		var rec: Dictionary = peers[other]
		if other != id and _anim_n(rec) > 0 and PropLib.PropAnims.has_state(rec["form"]) and not _is_vanished(other):
			s_prop_anim.rpc_id(id, rec["eid"], -_anim_n(rec))


@rpc("authority", "call_remote", "reliable")
func s_prop_state(gone: Array, moved: Array) -> void:
	main.apply_prop_state(gone, moved)
	print("[net] caught up on the props: %d gone, %d moved" % [gone.size(), moved.size()])


func _ensure_host_remote(id: int) -> void:
	var rec: Dictionary = peers[id]
	var r := _get_or_make_remote(rec["eid"])
	r.snap = true     # the host needs exact positions for hit checks
	r.net = self
	r.game = self
	r.set_name_for_teammate(rec["name"] if rec["role"] == peers[1]["role"] and rec["role"] == "angel" else "")
	r.apply_state(rec["pos"], rec["yaw"], rec["form"], rec["role"])


var _start_demons := 0


func _demons_left() -> int:
	var n := 0
	for id in peers:
		if peers[id]["in_round"] and peers[id]["role"] == "demon":
			n += 1
	return n


func _angels_left() -> int:
	var n := 0
	for id in peers:
		if peers[id]["in_round"] and peers[id]["role"] == "angel":
			n += 1
	return n


func _broadcast_count() -> void:
	var n := _demons_left()
	main.online_count(n)
	for id in _client_ids():
		s_count.rpc_id(id, n)


var _hunt_from := 0.0        # when the hunt began

func _set_phase(new_phase: String, seconds: float) -> void:
	var was := phase
	phase = new_phase
	phase_time = seconds
	if new_phase == "hunting":
		_hunt_from = now()
		for id in peers:
			peers[id]["may_bonk"] = was == "hiding" and peers[id]["role"] == "angel"
			if peers[id]["role"] == "angel":
				peers[id]["late_swap"] = now() + LATE_SWAP
	main.online_phase(new_phase, seconds)
	for id in _client_ids():
		if peers[id]["in_round"]:   # (whoever is still loading sits in the lobby: start_round. The word of a hunt let them walk about behind it)
			s_phase.rpc_id(id, new_phase, seconds)
	if new_phase == "hunting" and was == "hiding" and not test_round:
		_angels_fall()   # (after the word of it: till then an angel's screen is dark)


# The hunt begins: the angels come down from the sky (arrivals.gd), each onto the spot where the host had them wait.
const SKY_LATE := 10.0       # s: how late the first word from up there may be (a game that stood still just then goes on telling where it stood: first guess)
const SKY_ROOM := 3.0        # m to the side of that spot, by then
const FALL_WAIT := 1.2       # s that words from before it may still come in (their fall itself takes about as long: first guess)

func _angels_fall() -> void:
	for id in peers:
		var rec: Dictionary = peers[id]
		if not rec["in_round"] or rec["role"] != "angel" or _away_loading(rec):
			continue
		var feet: Vector3 = rec["pos"]
		var up: float = main.sky_over(main.player if id == 1 else remotes.get(rec["eid"]), feet)
		if up <= 0.0:
			continue
		teleport_player(id, feet + Vector3.UP * up)
		# (they come down right where they were: by then a word from there is no old one. _place would wait for one from up there)
		rec["moved_wait"] = now() + FALL_WAIT
		rec["moved_until"] = rec["moved_wait"]   # (both end together, as in _place: a word after that is judged from where they were put)
		rec["sky"] = [feet, feet.y + up, now() + SKY_LATE]


# Is this the first word from up there, from a game that heard late that it was sent up? Once, and only over the spot it was sent up from.
func _late_from_the_sky(rec: Dictionary, pos: Vector3, t: float) -> bool:
	if not rec.has("sky"):
		return false
	var feet: Vector3 = rec["sky"][0]
	if t > float(rec["sky"][2]):
		rec.erase("sky")
		return false
	if pos.y < feet.y + 1.0 or pos.y > float(rec["sky"][1]) + 0.5 or Vector2(pos.x - feet.x, pos.z - feet.z).length() > SKY_ROOM:
		return false
	if not _open_from(feet, pos):
		return false
	rec.erase("sky")
	if pos.y < rec["valid_pos"].y + 0.5:
		return false   # (in time: it comes down from where we put it)
	_jump_from(rec, pos.y)
	main.falls_in(remotes.get(rec["eid"]))
	rec["grace_until"] = maxf(rec["grace_until"], t + 1.0)
	return true


# Straight up from where they waited, then across: is that way open, for their feet and for their middle?
func _open_from(feet: Vector3, pos: Vector3) -> bool:
	for up: float in [0.1, 0.9]:
		var turn := Vector3(feet.x, pos.y + up, feet.z)
		if not _open_way(feet + Vector3.UP * up, turn) or not _open_way(turn, pos + Vector3.UP * up):
			return false
	return not _buried(pos + Vector3.UP * 0.9)


func _end_round(message: String) -> void:
	if phase == "ended" or phase == "lobby":
		return
	print("[host] round over: " + message)
	var stats := []
	for id in peers:
		if peers[id]["throws"] > 0:
			stats.append("%s %d throws/%d hits" % [peers[id]["name"], peers[id]["throws"], peers[id]["hits"]])
	print("[host] joined players' throws: " + ", ".join(stats))
	_log_pings()
	phase = "ended"
	phase_time = END_SCREEN_TIME
	for owner in minions.keys():   # the round's over: no minions wandering about
		_minion_gone(owner, true)
	var shown := message + ("\n" + _xp_note if _xp_note != "" else "")   # (unlocks: no XP this round, and why: Ted, Dec 14)
	main.online_round_end(shown)
	for id in _client_ids():
		s_round_end.rpc_id(id, shown)
	_xp_awards()   # (unlocks: each player's own award, after the round-end message)


# `went`: how somebody has just gone (_how_gone), if that is why we ask, and `side` theirs. The last demon lost to a crash
# or a cut line was nobody's catch, and the last angel lost that way was outlasted by nobody: no win for either side.
# Leaving on purpose still gives it to the others, or somebody about to lose could take it from them.
func _check_round_over(went := "", side := "") -> void:
	if phase != "hiding" and phase != "hunting":
		return
	if test_round:
		return   # a test from Creative never ends by itself (Ted, Dec 10): "Back to Creative" ends it
	if solo_round and peers.size() < 2:
		return   # alone: nothing to win, just play
	var out := "demon" if _demons_left() == 0 else ("angel" if _angels_left() == 0 else "")
	if out != "" and side == out and went in ["lost", "kicked"]:
		_nobody_won = true
		_end_round("The last %s %s. Nobody wins this one." % [out, "was kicked" if went == "kicked" else "lost their connection"])
	elif out == "demon" and side == out and went == "left":
		_end_round("The last demon left. Angels win!")
	elif out == "demon":
		_end_round("Every demon was exorcised! Angels win!")
	elif out == "angel":
		_end_round("All the angels left. Demons win!")


func _back_to_lobby() -> void:
	_log_pings()   # (a round the host stopped: nothing left to say after one that ended)
	print("[host] back to the lobby")
	phase = "lobby"
	_gone.clear()
	vote.reset()
	_after_round = not test_round and not solo_round
	for id in peers:
		peers[id]["in_round"] = false
		peers[id].erase("waits")
	minions.clear()
	_clear_remotes()
	_broadcast_lobby()
	for id in _client_ids():
		s_back_to_lobby.rpc_id(id)
	main.online_back_to_lobby()


func _process(delta: float) -> void:
	if multiplayer.multiplayer_peer == null:
		return
	if is_host:
		_host_tick(delta)
	else:
		_tick_quiet()
		_say_here()
		_ask_time(delta)


# ---------- the host's clock (Dec 25: rides.gd) ----------
# A joined game asks what it shows: a few times at once, then now and then. It says nothing with it, not even what its own clock shows:
# a number to know the answer by. The host answers as many as an honest game would send.
const TIME_QUICK := 5        # asks at first...
const TIME_GAP := 0.3        # ...this many s apart...
const TIME_EVERY := 10.0     # ...and then
var _time_in := 0.0
var _time_n := 0
var _time_quick := TIME_QUICK   # the number of the last one that goes out at once
var _time_asked := {}        # number -> our clock when it went out

func _ask_time(delta: float) -> void:
	_time_in -= delta
	if _time_in > 0.0 or not _on_line():
		return
	_time_n += 1
	_time_in = TIME_GAP if _time_n < _time_quick or Rides.clock_rough() else TIME_EVERY   # (some of them get lost)
	if _time_asked.size() > 20:
		_time_asked.clear()
	_time_asked[_time_n] = Rides.my_clock()
	time_ask.rpc_id(1, _time_n)


# The host's map is there (rides.gd clock_anew): a few times at once again. (The numbers go on: an old answer still on its way must not pass for a new one's.)
func _ask_time_anew() -> void:
	_time_asked.clear()
	_time_quick = _time_n + TIME_QUICK
	_time_in = 0.0
	Rides.clock_anew()


func _on_line() -> bool:
	return multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


@rpc("any_peer", "call_remote", "unreliable")
func time_ask(n: int) -> void:
	if not is_host:
		return
	var id := _asks_few("time", 5.0, 15.0)
	if id != NOBODY:
		time_told.rpc_id(id, n, Rides.host_now())


@rpc("authority", "call_remote", "unreliable")
func time_told(n: int, host_time: float) -> void:
	if _time_asked.has(n):
		var asked: float = _time_asked[n]
		_time_asked.erase(n)
		Rides.clock_measured(asked, host_time, Rides.my_clock())


# Nothing at all has come from the host for a while (their game or somebody's internet stands still): said on screen,
# so it doesn't look like our own game has broken. The line is kept until the relay's DROP_AFTER_MSEC (relay/relay_protocol.gd).
const QUIET_SAY_MS := 4000
var _quiet_said := 0

func _tick_quiet() -> void:
	var peer = multiplayer.multiplayer_peer
	if not peer is RoomPeer or peer.quiet_ms() < QUIET_SAY_MS or Time.get_ticks_msec() - _quiet_said < 1000:
		return
	_quiet_said = Time.get_ticks_msec()
	main.online_quiet(peer.quiet_ms() / 1000)


# Positions go out on the physics steps, every so many (Ted, Dec 17, the skipping fall): sent from _process they
# left whenever a picture happened to be drawn, so the gaps between them wobbled with the frame rate, and the host
# passing them on 20 times a second picked up one or two of a player's 30 at random.
func _physics_process(_delta: float) -> void:
	if multiplayer.multiplayer_peer == null:
		return
	var tick := Engine.get_physics_frames()
	if is_host:
		if tick % _ticks_for(RELAY_RATE) == 0:
			_relay_states()
	elif tick % _ticks_for(SEND_RATE) == 0:
		_send_state()


static func _ticks_for(rate: float) -> int:
	return maxi(1, roundi(Engine.physics_ticks_per_second / rate))


# The host's own game stood still (it built something big): everything the others did meanwhile arrives in one go, as if
# done in an instant. For that moment, and STALL_GRACE after, speed and stamina say nothing about them (Dec 20: honest
# players were snapped back; before, they had been dropped). Where the map ends still counts.
# The time it takes to read what the others sent is not part of that: it is theirs, and measured apart (_read_guests, Dec 28).
const STALL := 1.0
const STALL_GRACE := 2.0
var _ticked_at := -1.0
var _stall_until := 0.0
var _reads := false          # the host reads its guests' words by itself (else Godot does)
static var _reading := 0     # how many here do (one; in some tests a host and its guests are all in one game)
var _read_from := -1.0       # it is reading, since then
var _read_took := 0.0        # s of that since the last tick


# At the very point of each picture where Godot would do it (SceneTree.process: before process_frame).
func _reads_for_itself() -> void:
	if _reads or not get_tree().multiplayer_poll and _reading == 0:   # (a test that reads for everybody)
		return
	_reads = true
	_reading += 1
	get_tree().multiplayer_poll = false


func _enter_tree() -> void:
	get_tree().process_frame.connect(_read_guests)


func _read_guests() -> void:
	if _reading == 0 or not is_inside_tree() or multiplayer.multiplayer_peer == null:
		return
	if not _reads:
		if can_process():
			multiplayer.poll()   # (Godot does it for nobody now)
		return
	_read_from = now()
	multiplayer.poll()
	_read_took += now() - _read_from
	_read_from = -1.0


# How long our own game has been standing still by now (s), a picture's time as well.
func _stood_still() -> float:
	return maxf((now() if _read_from < 0.0 else _read_from) - _ticked_at - _read_took, 0.0) if _ticked_at >= 0.0 else 0.0


func _host_stalled() -> bool:
	return now() < _stall_until or _stood_still() > STALL


func _host_tick(delta: float) -> void:
	if _host_stalled() and now() >= _stall_until:
		if _next_at > 0.0 and _ticked_at >= 0.0:
			_next_at += now() - _ticked_at   # (the host's game stood still: nobody's Ready got through meanwhile)
		_stall_until = now() + STALL_GRACE
	_ticked_at = now()
	_read_took = 0.0
	_score_accum += delta
	if _score_accum >= SCOREBOARD_RATE:
		_score_accum = 0.0
		_note_pings()
		_send_scoreboards()
	if phase in ["hiding", "hunting", "ended"]:   # (not "lobby" or "building")
		var untimed := test_round and phase == "hunting"   # (a test hunt runs until Back to Creative: Ted, Dec 10)
		if not untimed:
			phase_time -= delta
		if phase_time <= 0.0 and not untimed:
			if phase == "hiding":
				_set_phase("hunting", -1.0 if test_round else hunt_time)   # (-1: untimed, no clock shown)
			elif phase == "hunting":
				var n := _demons_left()
				_end_round("Time's up! %d demon%s survived. Demons win!" % [n, "" if n == 1 else "s"])
			elif phase == "ended":
				_back_to_lobby()
				if test_round:   # a test round from Creative: back to building
					test_round = false
					start_building()
	if phase == "building":
		_build_tick(delta)
	_tick_dark()
	_tick_guises()
	_tick_silent()
	_tick_door()
	_tick_gate()
	_tick_loaders()
	_tick_next_round()
	_tick_house()
	kick_vote.tick()
	_check_idle()
	# Host's own player into the shared state.
	var me: Dictionary = peers[1]
	if me["in_round"]:
		me["pos"] = main.player.global_position
		me["ride_at"] = main.player.ride_at
		me["sneak"] = main.player.sneaking or main.player.hound_left > 0.0
		me["at"] = _own_time(me)
		me["valid_pos"] = me["pos"]
		me["yaw"] = main.player.shown_yaw()
		me["look"] = _clean_look(main.player.shown_look())
		me["on"] = PropRiding.clean(main.player.prop_ride.said())
		if me.get("form", "") != main.player.possessed_type:
			me["rocket_form"] = ""
			me["form_at"] = now()
		me["form"] = main.player.possessed_type
		me["pose"] = main.player.prop_pose()
		_record_history(1, me["pos"], me["yaw"])
	_check_still_demons()
	_check_trapped(delta)
	_check_sunk(delta)
	if minions.has(1) and is_instance_valid(main.player.minion):
		minions[1]["pos"] = main.player.minion.global_position
		_note_way(minions[1], minions[1]["pos"], main.player.minion.rotation.y)
		minions[1]["yaw"] = main.player.minion.rotation.y
		minions[1]["ride_at"] = main.player.minion.ride_at
		minions[1]["pose"] = main.player.minion.prop_pose()
		minions[1]["at"] = _own_time(minions[1])
	for owner in minions.keys():
		if now() > minions[owner]["until"]:
			_minion_gone(owner, true)
	_set_bonus_tick(delta)
	if TeamLean.host_tick(self, delta):   # (team ahead: one number and the helps' names, a few times a minute)
		for id in _client_ids():
			s_lean.rpc_id(id, TeamLean.lean, TeamLean.helped, TeamLean.helps)
	# (positions go out from _physics_process: _ticks_for)


func _relay_states() -> void:
	for viewer in _client_ids():
		if not peers[viewer]["in_round"]:
			continue
		s_states.rpc_id(viewer, _states_for(viewer))
	# The host's own screen.
	var me_angel: bool = peers[1]["role"] == "angel"
	for id in peers:
		var rec: Dictionary = peers[id]
		if id != 1 and rec["in_round"] and remotes.has(rec["eid"]):
			var as_angel: bool = me_angel and rec.has("guise") and _looks_angel(rec, now())   # (as in _states_for: nothing of a demon's on a borrowed skin)
			remotes[rec["eid"]].set_aura("" if as_angel else _shown_aura(id))
			remotes[rec["eid"]].set_flying(_is_flying(id) and not as_angel)
			remotes[rec["eid"]].set_crouch(_is_sneaking(id))
			remotes[rec["eid"]].set_pose(rec.get("pose", Transform3D.IDENTITY))
	for owner in minions:
		if owner != 1 and remotes.has(minions[owner]["eid"]):
			remotes[minions[owner]["eid"]].set_aura(_minion_aura(owner))


# Everybody's body as this viewer may see it, one row each. In the order of the bodies' numbers, which are random and new
# every round: they used to go out in the order people had joined, so the third row was the third to join, disguised or
# not, round after round (Dec 22). A minion's row is made just as a player's is (it had three things fewer in it).
# Whoever rides a belt or a cabin is put where it has taken them by this very moment, and the row says which moment that is, one more
# thing at its end: so everybody can draw them where they are among the goods by now, not where they were. The host's moment, the same
# for all of them, not the one they told us: how far off somebody's clock is would tell who it is, round after round.
func _states_for(viewer: int) -> Array:
	var states := []
	var moment := Rides.host_now()
	# (the angels' screens are dark while the demons hide, but their games used to be told where everybody went all the same:
	# a hacked one only had to look. Now they hear of the demons when the hunt begins. Dec 25)
	var blind: bool = _kept_dark(viewer)
	for id in peers:
		var rec: Dictionary = peers[id]
		if id == viewer or not rec["in_round"]:
			continue
		if _hidden_from(viewer, id, blind):
			continue   # invisible, or still hiding: angels get nothing about this demon
		# (standing straight, as nearly everything does: null, 48 bytes less; _clean_pose makes an upright pose of it)
		var pose: Transform3D = rec.get("pose", Transform3D.IDENTITY)
		if rec.has("guise") and peers[viewer]["role"] == "angel" and _looks_angel(rec, now()):   # (a borrowed skin: an angel's row)
			states.append(_ridden_row([rec["eid"], rec["pos"], rec["yaw"], "", "angel", "", false, _is_sneaking(id),
					_look_of(rec, blind), float(rec.get("at", -1.0))], rec, moment))
			continue
		states.append(_ridden_row([rec["eid"], rec["pos"], rec["yaw"], rec["form"], rec["role"], _shown_aura(id), _is_flying(id), _is_sneaking(id),
				_look_of(rec, blind) if rec["role"] == "angel" else null if pose == Transform3D.IDENTITY else pose, float(rec.get("at", -1.0))], rec, moment))
	for owner in minions:
		if owner != viewer and not blind:
			var m: Dictionary = minions[owner]
			var pose: Transform3D = m.get("pose", Transform3D.IDENTITY)
			states.append(_ridden_row([m["eid"], m["pos"], m["yaw"], m["form"], "demon", _minion_aura(owner), false, false,
					null if pose == Transform3D.IDENTITY else pose, float(m.get("at", -1.0))], m, moment))
	states.sort()
	return states


# Where an angel looks (head_look.gd), in the place where a prop says how it lies: an angel is never a prop.
# (Riding a prop: [that, its number, where on it]. Its own row says as much of it, and is there, or this isn't: prop_riding.gd.)
func _look_of(rec: Dictionary, blind := false) -> Variant:
	var look: Vector2 = rec.get("look", Vector2.ZERO)
	var on: Array = rec.get("on", [])
	if not on.is_empty() and not blind:
		return [look, on[0], on[1]]
	return null if look == Vector2.ZERO else look


static func _clean_look(v) -> Vector2:
	if not v is Vector2 or not (v as Vector2).is_finite():
		return Vector2.ZERO
	return Vector2(clampf(v.x, -PI / 2.0, PI / 2.0), clampf(v.y, -PI, PI)).snappedf(0.01)


func _hidden_from(viewer: int, id: int, blind: bool) -> bool:
	return peers[viewer]["role"] == "angel" and (_is_vanished(id) or (blind and peers[id]["role"] == "demon"))


# The row of whoever rides a belt or in a cabin says where that has them by now, and one thing more: the host's moment (a minion's as a player's).
func _ridden_row(row: Array, rec: Dictionary, moment: float) -> Array:
	var taken := _taken_on(rec, moment)
	if not taken.is_empty():
		row[1] = taken["to"]
		row[2] = wrapf(rec["yaw"] + taken["turn"], -PI, PI)
		row.append(moment)
	return row


# ---------------- a borrowed skin (Skin Swap, a demon's skill) ----------------
# "Change into the exact skin of a random Angel in the lobby. You can shoot blessings, but you can't do any damage" (Ted, Dec 31). To the angels' games it is
# an angel in every word we send: its row, its look, its name over its head, which way it looks. None of them is told otherwise, so what hits it is reported as
# what hits an angel is, and we, who know, see to it. The demons' games are told the truth: they see one of their own.
# rec["guise"]: {"as": the name over its head, "outfit": what that angel wears, "from": when it shows, "until": when it is over,
# "seen": {angel: is the name on their screen}, "clear": {angel: since when they have had it in view}, "look_at": when that is looked at next}
#
# An angel's name shows through walls to the other angels. This one doesn't (Ted, Jan 1: "Can we make it such that you just don't see the Skin Swapped
# demon's information through walls?"): an angel's game has the name only while that angel can see the body (in_sight.gd), else an empty one. We work that out
# for each of them; their games are never told why, and it comes in the same list of names as ever.
const GUISE_TELL := 0.3      # s: the word of how it looks goes out so much sooner than it is to be seen, so that it is there by then (first guess)
const GUISE_LATE := 0.6      # s: a throw may be here so much later
const GUISE_LOOKS := 0.1     # s from one look at who sees it to the next (first guess)
const GUISE_BACK := 0.2      # s in view before the name is back. It goes at the first look that finds a wall in between (first guess)

func guise_on(id: int) -> void:
	if not peers.has(id) or not peers[id]["in_round"] or peers[id]["role"] != "demon":
		return
	var rec: Dictionary = peers[id]
	var angels := peers.keys().filter(func(o: int) -> bool: return peers[o]["in_round"] and peers[o]["role"] == "angel")
	var t := now()
	var like := {"as": "", "outfit": _clean_outfits(rec.get("outfits", {}))["angel"]}   # (no angel in the round: our own angel)
	if not angels.is_empty():
		var who: Dictionary = peers[angels[_guise_rng.randi() % angels.size()]]
		like = {"as": who["name"], "outfit": who.get("outfits", _clean_outfits({}))["angel"]}
	like["from"] = t + GUISE_TELL
	like["until"] = t + Skills.guise_time()
	like["seen"] = {}
	like["clear"] = {}
	rec["guise"] = like
	_who_sees(id, rec, t)
	rec["stamina"] = THROW_STAMINA_MAX
	rec["stamina_time"] = t
	_tell_guise()
	if id == 1:
		main.player.put_on(like["outfit"], Skills.guise_time())
	else:
		t_guise.rpc_id(id, like["outfit"], Skills.guise_time())


var _guise_rng := RandomNumberGenerator.new()   # (its own: the global one lays out seeded maps)


func _looks_angel(rec: Dictionary, t: float) -> bool:
	return rec.has("guise") and rec["form"] == "" and rec["role"] == "demon" and t >= float(rec["guise"]["from"])


# May it throw (what hurts nobody)?
func _throws_as_angel(rec: Dictionary, t: float) -> bool:
	return rec["role"] == "demon" and (rec.has("guise") or t < float(rec.get("guise_over", -1.0)) + GUISE_LATE)


# The angels' games: names first (that says whose side it is on), then looks.
func _tell_guise() -> void:
	for id in _client_ids():
		if peers[id]["in_round"] and peers[id]["role"] == "angel":
			s_roster.rpc_id(id, _roster_for(id))
	_send_looks()


func _tick_guises() -> void:
	var t := now()
	for id in peers:
		var rec: Dictionary = peers[id]
		if not rec.has("guise"):
			continue
		if t > float(rec["guise"]["until"]) or rec["form"] != "" or rec["role"] != "demon" or not rec["in_round"] or not phase in ["hiding", "hunting"]:
			_guise_off(id)
			continue
		if t >= float(rec["guise"]["look_at"]):
			for viewer: int in _who_sees(id, rec, t):
				if viewer != 1:
					s_roster.rpc_id(viewer, _roster_for(viewer))
		if id != 1 and remotes.has(rec["eid"]) and _looks_angel(rec, t):
			remotes[rec["eid"]].set_guise(rec["guise"], peers[1]["role"] == "angel", rec["guise"]["seen"].get(1, false))


# Which angels see the body in the borrowed skin. Returns those for whom the name comes or goes.
func _who_sees(id: int, rec: Dictionary, t: float) -> Array:
	var guise: Dictionary = rec["guise"]
	guise["look_at"] = t + GUISE_LOOKS
	var seen: Dictionary = guise["seen"]
	var clear: Dictionary = guise["clear"]
	var changed := []
	for viewer: int in peers:
		if viewer == id or not peers[viewer]["in_round"] or peers[viewer]["role"] != "angel":
			seen.erase(viewer)
			clear.erase(viewer)
			continue
		var was: bool = seen.get(viewer, false)
		var sees: bool = not _hidden_from(viewer, id, _kept_dark(viewer)) and _has_in_view(viewer, id)
		if not sees:
			clear.erase(viewer)
		elif not clear.has(viewer):
			clear[viewer] = t if seen.has(viewer) else t - GUISE_BACK   # (the first look of all: at once)
		seen[viewer] = sees and (was or t - float(clear[viewer]) >= GUISE_BACK - 0.001)
		if seen[viewer] != was:
			changed.append(viewer)
	return changed


func _has_in_view(viewer: int, id: int) -> bool:
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var rec: Dictionary = peers[viewer]
	var from: Vector3 = main.player.camera.global_position
	if viewer != 1:
		from = InSight.view(space, rec["pos"], rec["yaw"], rec.get("look", Vector2.ZERO), _is_sneaking(viewer), rec.get("behind", false))
	return InSight.sees(space, from, peers[id]["pos"], _is_sneaking(id))


func _guise_off(id: int) -> void:
	var rec: Dictionary = peers[id]
	if not rec.has("guise"):
		return
	rec.erase("guise")
	rec["guise_over"] = now()
	if remotes.has(rec["eid"]):
		remotes[rec["eid"]].set_guise({}, false, false)
	_tell_guise()
	if id == 1:
		main.player.take_off_guise()
	else:
		t_guise.rpc_id(id, {}, 0.0)
	if rec["form"] == "" and rec["role"] == "demon" and rec["in_round"] and not _is_vanished(id):
		main.broadcast_fx("guise", [rec["pos"]], id)   # (everybody sees it go)


# (To whoever wears it, nobody else. Named to sort after s_kicked.)
@rpc("authority", "call_remote", "reliable")
func t_guise(outfit: Dictionary, seconds: float) -> void:
	if seconds > 0.0:
		main.player.put_on(Characters.clean_outfit(outfit, "angel"), seconds)
	else:
		main.player.take_off_guise()


# (they hear of them a moment before they can see: building a look, or an oven that swings open just then, would show who isn't
# a real one)
const DARK_ENDS := 2.0
var _dark_over := false

var all_seen := false            # testing only: angels are told where the demons are all along (the bots that watch disguises)

func _kept_dark(viewer: int) -> bool:
	return not all_seen and phase == "hiding" and not test_round and phase_time > DARK_ENDS and peers[viewer]["role"] == "angel"


func _tick_dark() -> void:
	if phase != "hiding" or phase_time > DARK_ENDS:
		_dark_over = false
	elif not _dark_over:
		_dark_over = true
		get_tree().create_timer(DARK_ENDS * 0.25).timeout.connect(func():
			for id in _client_ids():
				if peers[id]["in_round"] and peers[id]["role"] == "angel":
					_tell_anims(id))


# A disguise's roll / tip (player.prop_pose): a turn about its middle, and how far the look is raised for it, nothing else (it's
# just a look). A turn that is all zeros, or inside out, is no turn: it drew nothing at all on the others' screens (Dec 22).
# How far down it may be is for whoever draws it (remote_player.set_pose).
static func _clean_pose(v, form: String) -> Transform3D:
	if typeof(v) != TYPE_TRANSFORM3D or not PropLib.TYPES.has(form):
		return Transform3D.IDENTITY
	var t: Transform3D = v
	if not t.is_finite() or not t.basis.determinant() > 0.1:
		return Transform3D.IDENTITY
	var b := t.basis.orthonormalized()
	var mid := Vector3(0.0, PropLib.height(form) * 0.5, 0.0)
	var lift := clampf((b * mid + t.origin).y - mid.y, -2.0, 2.0)
	return Transform3D(b, mid - b * mid + Vector3.UP * lift)


func _is_sneaking(id: int) -> bool:
	if peers[id]["form"] != "":
		return false   # (a disguised demon: nothing extra goes out about it)
	return peers[id].get("sneak", false) if id != 1 else main.player.sneaking or main.player.hound_left > 0.0


# Flying makes a racket of wing beats that everyone nearby hears, even from a demon in disguise.
func _is_flying(id: int) -> bool:
	if id == 1:
		return main.player.flying and main.player.role == "demon"
	return peers[id].get("flying", false) and peers[id]["role"] == "demon"


# The power-up aura everyone may see on this player: only in their own body,
# never while disguised as a prop or invisible (that would give them away).
func _shown_aura(id: int) -> String:
	var rec: Dictionary = peers[id]
	if now() > rec.get("aura_until", 0.0) or rec["form"] != "" or _is_vanished(id):
		return ""
	return rec.get("aura", "")


# A minion that looks like its owner's body copies the owner's aura (or it'd be
# easy to tell which is the decoy).
func _minion_aura(owner: int) -> String:
	if not peers.has(owner) or minions[owner]["form"] != "" or now() > peers[owner].get("aura_until", 0.0):
		return ""
	return peers[owner].get("aura", "")


# ---------------- rounds (joined players) ----------------

@rpc("authority", "call_remote", "reliable")
func s_round_start(seed_value: int, role: String, pos: Vector3, host_phase: String,
		seconds: float, eid: int, roster: Array, round_looks = {}, back := {}, rides_from := NAN) -> void:
	_clear_remotes()
	my_eid = eid
	if typeof(round_looks) == TYPE_DICTIONARY:
		looks = round_looks   # (so each body is made in its own look from the start, not the last round's)
	ride_zero = rides_from
	main.online_round_start(seed_value, role, pos, host_phase, seconds)
	_apply_roster(roster)
	if not back.is_empty():   # (our own place again: before the next word of us goes out)
		main.online_back(back)
		_pressed = back["pressed"] > 0


@rpc("authority", "call_remote", "reliable")
func s_roster(roster: Array) -> void:
	_apply_roster(roster)


func _apply_roster(roster: Array) -> void:
	forget_names()
	for entry in roster:
		_removed.erase(entry[0])   # (back in the game)
		var r := _get_or_make_remote(entry[0])
		r.team = entry[2]
		r.set_name_for_teammate(entry[1])
		# (each look built in the background now, before the first word of where they are arrives)
		if looks.has(entry[0]) and typeof(looks[entry[0]]) == TYPE_DICTIONARY and str(entry[2]) in ["angel", "demon"]:
			Bodies.prebuild(str(entry[2]), looks[entry[0]])


@rpc("authority", "call_remote", "reliable")
func s_phase(new_phase: String, seconds: float) -> void:
	main.online_phase(new_phase, seconds)


@rpc("authority", "call_remote", "reliable")
func s_count(n: int) -> void:
	main.online_count(n)


# Team ahead (Dec 13): the host's lean and the helps for the team behind. Nothing about any one player.
@rpc("authority", "call_remote", "reliable")
func s_lean(v, team, ids) -> void:
	TeamLean.from_host(v, team, ids)


@rpc("authority", "call_remote", "reliable")
func s_round_end(message: String) -> void:
	main.online_round_end(message)


@rpc("authority", "call_remote", "reliable")
func s_back_to_lobby() -> void:
	_clear_remotes()
	main.online_back_to_lobby()


@rpc("authority", "call_remote", "unreliable_ordered")
func s_states(states: Array) -> void:
	for st in states:
		if st[0] == my_eid or _removed.has(st[0]):
			continue
		var r := _get_or_make_remote(st[0])
		r.apply_state(st[1], st[2], st[3], st[4], float(st[9]) if st.size() > 9 and (st[9] is float or st[9] is int) else -1.0,
				float(st[10]) if st.size() > 10 and st[10] is float and is_finite(st[10]) else -1.0)
		r.set_aura(st[5] if st.size() > 5 else "")
		r.set_flying(st.size() > 6 and st[6])
		r.set_crouch(st.size() > 7 and st[7])
		r.set_pose(_clean_pose(st[8], str(st[3])) if st.size() > 8 else Transform3D.IDENTITY)
		var says = st[8] if st.size() > 8 and st[4] == "angel" else null   # (_look_of)
		var on := PropRiding.clean((says as Array).slice(1)) if says is Array else []
		r.set_look(_clean_look(says[0] if says is Array and says.size() > 0 else says))
		r.rides(on)


# Bodies that are gone for this round. (Positions come by another way: one sent before somebody left can get here after
# the word that they have, and it made them a new body that stood there till the round's end.)
var _removed := {}

@rpc("authority", "call_remote", "reliable")
func s_remove(eid: int) -> void:
	_removed[eid] = true
	_remove_remote(eid)


# When a position was true, by this game's own clock: the physics step that put it there (positions only change in
# steps). Sent with each position so other screens can slide between them at the right speed (remote_player.gd).
static func tick_time() -> float:
	return float(Engine.get_physics_frames()) / float(Engine.physics_ticks_per_second)


func _send_state() -> void:
	if not main.in_online_round():
		return
	var p = main.player
	c_state.rpc_id(1, p.global_position, p.shown_yaw(), p.possessed_type, p.flying, p.sneaking or p.hound_left > 0.0, p.prop_pose(), tick_time(), p.ride_at, p.shown_look(), p.prop_ride.said(), not p.first_person[p.role])
	if is_instance_valid(p.minion):
		c_minion_state.rpc_id(1, p.minion.global_position, p.minion.rotation.y, tick_time(), p.minion.ride_at, p.minion.prop_pose())


# ---------------- movement checks (host) ----------------

# `form`: the prop they are, or say they are: a thin one gets closer to the wall than a body does.
func _in_bounds(pos: Vector3, form := "", more := 0.0) -> bool:
	var past := 0.4 + more
	if PropLib.TYPES.has(form):
		# (Dec 22: a candle against the wall stands 0.44 m past the map's line, and was thrown back 17 times in 7 s)
		var d := PropLib.dims(form)
		past = maxf(past, main.EDGE.FACE - minf(d.x, minf(d.y, d.z)) * 0.5 + 0.02)
	# (up to the map's own ceiling: it was a fixed 25 m, so on a map with a higher one the host kept snapping
	# joined players back down as soon as they flew or bounced past 25 m)
	return main.EDGE.within(pos.x, pos.z, -past) and pos.y > -3.0 and pos.y < maxf(float(main.CEILING), 24.0) + 1.0 and not main.on_hall_roof(pos)


# How far someone may have come since the host last heard from them: an allowance in metres that fills up as time passes, by
# as much as they could cover at full speed, and that every report uses up by what it moved. So reports the network held
# up and dropped off in a bunch add up right (Dec 22: one that came right behind another, with a few lost between them,
# was refused, and an honest player pulled back a metre), and however many come, they add up to no more than full speed
# (each one used to get 1.5 m on top: a flood of them came to 57 m/s).
const ROOM_FOR := 1.0      # s of full speed it holds for someone heard from all along: also the most one report may jump, but after a silence
const ROOM_SPARE := 1.5    # m on top of that
const QUIET := 3.0         # s of silence that still count in full, for the bunch of reports that ends it...
const BUNCH_FOR := 0.5     # ...which has this long to come in
const PUSH_MOST := 60.0    # m: the furthest a push by somebody else (_let_push) may send them

# What the checks below keep about somebody from one report to the next. (Gone when a round starts, and when somebody comes back.)
const OF_THE_MOMENT := ["guise_over", "hover_until", "hound_until", "told_at", "gap", "gap_until", "was_fast", "was_fast_until", "dash", "dash_from", "dash_seen", "dash_going", "dash_owed", "float_at", "flew", "flight_at",
		"raised", "raised_until", "gap_up", "rise_gap", "wall_from", "blind_at", "looked_at", "sunk", "under", "under_at", "maybe_landed", "hop", "aboard", "was_aboard", "carried", "carried_at", "on", "sky"]

# How fast somebody runs, as themselves or as that prop, by the rules and the help their team has. (Never less than by the standard rules.)
func run_speed(role: String, form: String) -> float:
	var angel := role == "angel"
	var walk: float = main.Player.ANGEL_SPEED if angel else PropLib.speed(form)
	return walk * maxf(1.0, GameRules.f("angel_speed" if angel else "demon_speed")) * TeamLean.allow(role, "speed") * main.Player.RUN_MULTIPLIER


# ...and how fast the host lets them go. Changing shape, for a moment as fast as the faster of the two.
const STILL_FAST := 1.0      # s

func _most_speed(rec: Dictionary, form: String, t: float) -> float:
	var fast := maxf(run_speed(rec["role"], form), run_speed(rec["role"], rec.get("form", "")))
	if t < float(rec.get("was_fast_until", 0.0)):
		fast = maxf(fast, rec["was_fast"])
	if t < float(rec.get("hound_until", 0.0)) and form == "" and rec["role"] == "demon":
		fast *= maxf(Skills.hound_speed(), 1.0)
	return fast * RUN_SLACK


# Lava slows angels and holy water demons (slow_ground.gd): through it nobody is let go faster than it lets them. Once they have been in it from one report
# to the next for MIRED_AFTER, that is; and not while something else is moving them.
const MIRED_AFTER := 0.5     # s (they are slowed from the first step: this is for the line)

func _through_it(rec: Dictionary, pos: Vector3, gap: float, t: float) -> float:
	var world := get_tree().root.world_3d if is_inside_tree() else null
	var share := SlowGround.takes(world.direct_space_state, rec["role"], pos) if world != null and gap <= WALL_GAP else 0.0
	if share <= 0.0:
		rec.erase("mired_at")
		return 1.0
	if not rec.has("mired_at"):
		rec["mired_at"] = t
	return 1.0 - share if t > float(rec["mired_at"]) + MIRED_AFTER else 1.0


# How long nothing had come from somebody before what they say now (s). What comes in a bunch at the end of a silence is still part
# of it: some of it may be missing.
func _silence(rec: Dictionary, t: float) -> float:
	var gap := clampf(t - float(rec.get("told_at", rec.get("last_time", t))), 0.0, QUIET)   # (nothing yet: since the host put them there)
	rec["told_at"] = t
	if gap > WALL_GAP:
		rec["gap"] = gap
		rec["gap_until"] = t + BUNCH_FOR
	elif t < float(rec.get("gap_until", 0.0)):
		return rec["gap"]
	return gap


# ---------- a dash (Dec 28) ----------
# It takes them so many metres, on top of what they run: the burst, then what is left of it, less and less (player.gd _dash_step,
# _update_dash_momentum). The host counts those out as the dash goes on, from when it heard of it. A new one starts it again: two of
# them don't add up to more than one and the end of another.
const DASH_PAST := 0.2       # m: a dash into the wall round the map: their middle is at its face for a moment
const DASH_SPARE := 1.5      # m
const DASH_HOLD := 0.4       # s of it that may come at once
const DASH_LEFT := 6.0       # m that may still be on their way from the dash before

func _dash_starts(rec: Dictionary, t: float) -> void:
	# (nothing from them lately: all of the last one may still be to come)
	var quiet: float = t - float(rec.get("told_at", rec.get("last_time", t)))
	var left := _dash_room(rec, t, quiet)
	rec["dash"] = left if quiet > WALL_GAP else minf(left, DASH_LEFT)
	rec["dash_at"] = t
	rec["dash_from"] = t
	rec["dash_seen"] = t
	rec["dash_going"] = main.player.tuning["dash_speed"] * main.player.tuning["dash_carry"] * Skills.dash_speed_mult()
	rec["dash_until"] = t + DASH_WINDOW
	# (straight up: the burst, and as far as the speed that is left takes them)
	var burst: float = main.player.tuning["dash_speed"] * main.player.tuning["dash_time"] * Skills.dash_speed_mult()
	var up: float = rec["dash_going"]
	var long: float = main.player.tuning["dash_time"] + up / _gravity()
	_throws_up(rec, rec["valid_pos"].y + burst + up * up / (2.0 * _gravity()) + RAISED_SPARE, long)
	rec["bounce_until"] = maxf(float(rec.get("bounce_until", 0.0)), t + long + 0.5)   # (that long in the air isn't floating)


# How far their dash may still take them just now (m).
func _dash_room(rec: Dictionary, t: float, gap: float) -> float:
	if not rec.has("dash_from"):
		return 0.0
	var since: float = t - rec["dash_seen"]
	if since > 0.0:
		var burst: float = main.player.tuning["dash_time"]
		var from: float = rec["dash_seen"] - rec["dash_from"]
		var went: float = maxf(minf(from + since, burst) - from, 0.0) * main.player.tuning["dash_speed"] * Skills.dash_speed_mult()
		var after := maxf(from + since - maxf(from, burst), 0.0)
		# (what is lost of it on the ground, they lose; not knowing where they were, in the air)
		var lost: float = main.player.tuning["dash_ground_drag" if gap <= WALL_GAP and _feet_down(rec) else "dash_air_drag"]
		var going: float = rec["dash_going"]
		var time := minf(after, going / lost)
		went += going * time - lost * time * time * 0.5
		rec["dash_going"] = going - lost * time
		rec["dash_seen"] = t
		room_left(rec, t, went / since, DASH_SPARE, "dash", DASH_HOLD)
	if rec["dash_going"] <= 0.01 and rec["dash"] <= DASH_SPARE:
		rec.erase("dash_from")
	return maxf(rec["dash"], 0.0)


# What the looks below feel besides the world: whoever is judged just now, an angel, is stopped and held up by cloud steps too. (Said first by whoever asks.)
var _feels := 0

func _as(rec: Dictionary) -> void:
	_feels = CloudStep.feels(str(rec.get("role", "")))


# Did they stand on something when we last heard?
const FEET := 0.15           # m
func _feet_down(rec: Dictionary) -> bool:
	_as(rec)
	return _has_ground_below(rec["valid_pos"], remotes.get(rec["eid"]), FEET)


# Too far or too high, but they have a dash ready: its word may have got lost on the way and is being sent again, while where it
# took them is here already. Then it starts now, and its word, when it comes, is that one's.
# (No faster than a dash goes, that is. Nobody is anywhere at once.)
const OWED_FOR := 3.0        # s it may take
const OWED_STEP := 0.3       # m

func _dash_unheard(rec: Dictionary, pos: Vector3, gap: float, t: float) -> bool:
	if pos.distance_to(rec["valid_pos"]) > main.player.tuning["dash_speed"] * Skills.dash_speed_mult() * maxf(gap, 1.0 / SEND_RATE) + OWED_STEP:
		return false
	return rec["role"] == "angel" and "dash" in rec["loadout"]["angel"] and phase == "hunting" and not rec.has("dash_owed") and t + READY_SLACK >= float(rec["skill_ready"].get("dash", 0.0))


# (`key`, `hold`: the same for something else that is counted so: "rise", how far up.)
static func room_left(rec: Dictionary, t: float, max_speed: float, spare := ROOM_SPARE, key := "room", hold := ROOM_FOR, held_most := INF) -> float:
	var most := max_speed * hold + spare
	var since := clampf(t - float(rec.get(key + "_at", rec.get("last_time", t))), 0.0, QUIET)   # (their first words: since the host put them there)
	if since > 0.2:
		rec[key + "_held"] = minf(max_speed * since, held_most)
		rec[key + "_held_until"] = t + BUNCH_FOR
	var held: float = rec[key + "_held"] if t < float(rec.get(key + "_held_until", 0.0)) else 0.0
	rec[key] = minf(float(rec.get(key, INF)) + max_speed * since, most + held)
	rec[key + "_at"] = t
	# (the one that ends a silence may have come as far as they run in all of it)
	return minf(rec[key], maxf(most, held)) if key == "room" else rec[key]


# ---------- up, and through walls (Dec 25) ----------
# The check above is for sideways only: a hacked game could be on any roof at once, or walk straight through a house.

# How fast somebody can go up: a jump (or a run up a slope), or whatever the map's bouncy pads give. In less than that much time
# they can only have come so far, whatever they say. No limit where something else may be lifting them.
const RISE_SPARE := 1.2      # m on top (a step up, a nudge)
const RISE_HOLD := 0.12      # s of it at once
const PAD_RISE := 32.0       # m/s: more than the strongest pad

func _rose_too_fast(rec: Dictionary, pos: Vector3, t: float, max_speed: float, cost: Dictionary) -> bool:
	var launch := highest_launch(rec)
	var fast := maxf(launch, max_speed) * 1.2
	if not (main.BOUNCIES.is_empty() and main.ONE_USE_BOUNCIES.is_empty() and main.SUPER_BOUNCIES.is_empty()):
		fast = maxf(fast, PAD_RISE)
	var vented := _vents_take(rec)
	if vented:
		fast = maxf(fast, PAD_RISE)
	var lifted := Rides.rise_speed(get_tree(), pos)   # (in a cabin of the big wheel, on top of a jump: just as much as it goes up)
	# (somebody not heard from for a while may be as high up as one jump takes them; as Fly does, for a demon who has it. Not
	# "that long at full speed": keeping quiet for three seconds would have bought 50 m)
	var quiet_most := INF if rec["role"] == "demon" and "fly" in rec["loadout"]["demon"] else fast * fast / (2.0 * _gravity()) if fast >= PAD_RISE \
			else launch * launch / (2.0 * _gravity()) + 1.5
	var room := room_left(rec, t, fast + lifted, RISE_SPARE, "rise", RISE_HOLD, quiet_most + lifted * QUIET)
	var up: float = pos.y - rec["valid_pos"].y
	if up <= 0.0:
		return false
	if up <= room:
		cost["rise"] = up
		return false
	var gap: float = rec["gap"] if t < float(rec.get("gap_until", 0.0)) else 0.0
	return not _carried(rec, pos, t) and pos.y > _pad_top(rec["valid_pos"], pos, max_speed * gap, gap, vented) and not _by_portal(rec, pos, max_speed, gap, t) \
			and not (gap > WALL_GAP and _climbed(rec, pos, float(rec.get("high_ok", INF)) + HAND_OVER) > -INF)


# ---------- how high (Dec 28) ----------
# From where they last stood on something ("high_ok", _jump_from) a jump takes them so high and no higher; and what the host knows of may throw
# them up further than that (_throws_up). Anything higher is refused, however slowly they got there.
const HAND_OVER := 0.6       # m over that: a step up, a nudge
const RAISED_SPARE := 2.5    # m: by then they may be higher up than when we last heard
const RAISED_LAG := 1.5      # s

func _jump_from(rec: Dictionary, y: float) -> void:
	var up := highest_launch(rec)
	rec["high_ok"] = y + up * up / (2.0 * _gravity()) + 0.5
	rec["gap_up"] = 0.0
	rec.erase("rise_gap")


# Something throws them up, as high as `y` at most, over `seconds`. (Standing on the ground until then doesn't end it.)
func _throws_up(rec: Dictionary, y: float, seconds: float) -> void:
	var t := now()
	if t < float(rec.get("raised_until", 0.0)):
		y = maxf(y, rec["raised"])
	rec["raised"] = y
	rec["raised_until"] = maxf(float(rec.get("raised_until", 0.0)), t + seconds + RAISED_LAG)


# (from something they stood on that we never heard of)
func _one_more(rec: Dictionary) -> float:
	var up := highest_launch(rec)
	return up * up / (2.0 * _gravity()) + 1.5


const LOST := 0.05           # s between two reports: at least one is missing (they may have been on the ground just then)

func _too_high(rec: Dictionary, pos: Vector3, max_speed: float, gap: float, t: float, cost: Dictionary) -> bool:
	var most: float = rec.get("high_ok", INF)
	if t < float(rec.get("raised_until", 0.0)):
		most = maxf(most, rec["raised"])
	most += HAND_OVER
	if rec["role"] == "angel":   # (hands over the edge of something, and up: player.gd _try_ledge_grab)
		most += Bodies.height_for("angel") + (main.Player.DASH_LEDGE_REACH if t < float(rec.get("dash_from", -100.0)) + main.Player.DASH_GRAB_TIME + RAISED_LAG else main.Player.LEDGE_REACH) - HAND_OVER
	# (whatever sent them up in a silence may take them on up for some time after it, long where the rules make gravity weak: it counts
	# till they come down)
	if gap > LOST:
		rec["rise_gap"] = gap
	elif pos.y < (rec["valid_pos"] as Vector3).y:
		rec.erase("rise_gap")
	if pos.y <= most or _host_stalled() or t < float(rec.get("flung_until", 0.0)):
		return false
	var top := _climbed(rec, pos, most) if gap > WALL_GAP else -INF
	if top > -INF:
		cost["climbed"] = top   # (as high as from there from now on: they may be in the air again, over the far side of it)
		return false
	var quiet := maxf(gap, float(rec.get("rise_gap", 0.0)))
	if quiet > LOST:
		# (they may have stood somewhere higher meanwhile: as much as one jump more, till we see them stand again)
		var more := minf(max_speed * quiet, _one_more(rec)) - float(rec.get("gap_up", 0.0))
		if rec["role"] == "demon" and "fly" in rec["loadout"]["demon"]:   # (or flown all that time, as long as their Hatred lasts)
			more += main.Player.FLY_MAX_RISE * GameRules.f("fly_rise") * minf(quiet, maxf(rec["hatred"], 0.0) / maxf(HATRED_FLY_DRAIN * GameRules.f("fly_drain"), 0.1))
		if pos.y <= most + more:
			cost["gap_up"] = most - pos.y   # (less than nothing: it is added)
			return false
	if pos.y <= _pad_top(rec["valid_pos"], pos, max_speed * quiet if quiet > WALL_GAP else 0.0, quiet, _vents_take(rec)):
		rec["bounce_until"] = t + 6.0
		_throws_up(rec, _pad_top(rec["valid_pos"], pos, max_speed * quiet, quiet, _vents_take(rec)), 2.0)
		return false
	return not _by_portal(rec, pos, max_speed, gap, t) and not _on_something(rec, pos, t)


# Somebody not heard from for a while: may they have walked up there? Along the straight way, or a little beside it, each bit of ground has to
# be in reach from the one before it (`most`: how high they may be at the start of it), and `pos` from the last.
# Gives how high a jump from the highest ground on that way takes them (as _jump_from has it), or -INF: they can't have.
const CLIMB_LOOK := 0.5      # m between two looks
const CLIMB_BESIDE := 1.5    # m
func _climbed(rec: Dictionary, pos: Vector3, most: float) -> float:
	var top := -INF
	var a: Vector3 = rec["valid_pos"]
	var jump := highest_launch(rec)
	jump = jump * jump / (2.0 * _gravity()) + 0.5
	var beside := Vector3(pos.z - a.z, 0.0, a.x - pos.x).normalized() * CLIMB_BESIDE
	var looks := mini(ceili(Vector2(pos.x - a.x, pos.z - a.z).length() / CLIMB_LOOK), 40)
	for i in looks:
		var at := a.lerp(pos, (i + 1.0) / looks)
		var here := most
		for off: Vector3 in [Vector3.ZERO, beside, -beside]:
			var hit: Dictionary = main._ray(Vector3(at.x, here, at.z) + off, Vector3(at.x, a.y - 3.0, at.z) + off, [remotes.get(rec["eid"])], 1 | _feels)
			if not hit.is_empty():
				top = maxf(top, (hit["position"] as Vector3).y + jump)
				most = maxf(most, top + HAND_OVER)
	return top if pos.y <= most else -INF


# As high as a bouncy pad takes whoever went from a to b (and up to `about` m aside; in `gap` s they may have come down on it from higher up).
# -INF: there is none by the way.
const PAD_FALL := 20.0       # m/s they may have been falling with already
func _pad_top(a: Vector3, b: Vector3, about := 0.0, gap := 0.0, vents := false) -> float:
	var down := 2.5 + about + ((PAD_FALL + _gravity() * gap) * gap if gap > WALL_GAP else 0.0)
	var top := -INF
	for l: Array in [[main.BOUNCIES, Bouncy.BOUNCE_VELOCITY], [main.ONE_USE_BOUNCIES, Bouncy.BOUNCE_VELOCITY], [main.SUPER_BOUNCIES, Bouncy.SUPER_BOUNCE_VELOCITY], [CloudStep.vents if vents else [], CloudStep.VENT]]:
		for p: Vector3 in l[0]:
			var near := Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0, p.z), Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z))
			if near.distance_to(Vector3(p.x, 0, p.z)) < 2.5 + about and minf(a.y, b.y) - p.y < down:
				top = maxf(top, p.y + float(l[1]) * float(l[1]) / (2.0 * _gravity()) + RAISED_SPARE)
	return top


# Do the map's ember vents throw them, as they were when we last heard? (cloud_step.gd: a demon in their own body, nobody else)
func _vents_take(rec: Dictionary) -> bool:
	return not CloudStep.vents.is_empty() and CloudStep.takes(rec["role"], str(rec.get("form", "")))


func _near_vent(rec: Dictionary, pos: Vector3) -> bool:
	return _vents_take(rec) and CloudStep.vents.any(func(v: Vector3) -> bool: return Vector2(pos.x - v.x, pos.z - v.z).length() < 2.5 and absf(pos.y - v.y) < 2.5)   # (as main.near_pad)


# Did a portal take them there? Then for a while they may be as high up, or as fast, as it throws them out.
func _by_portal(rec: Dictionary, pos: Vector3, max_speed: float, gap: float, t: float) -> bool:
	if not _through_portal(rec["valid_pos"], pos, max_speed, gap):
		return false
	rec["bounce_until"] = t + 4.0
	rec["flung_until"] = t + 4.0
	return true


# Do they stand on something at `pos`, water or a ladder or a ride too? Loose things lie a little differently on each screen: with one
# close by (or somebody else), whatever is under them in the next 2.5 m will do.
const NEAR := 0.6            # m under their feet that still counts as standing on it
const NEAR_LOOSE := 2.0      # m

func _stands(rec: Dictionary, pos: Vector3) -> bool:
	var body = remotes.get(rec["eid"])
	return DeepWater.depth_at(get_tree(), pos) > 0.0 or Ladders.near(get_tree(), pos) or Rides.deck_speed(get_tree(), pos) > 0.0 or _on_ride(pos) \
			or _has_ground_below(pos, body, NEAR) or _held_up(body, NEAR, pos)


func _on_something(rec: Dictionary, pos: Vector3, _t := 0.0) -> bool:
	if _stands(rec, pos):
		return true
	var body = remotes.get(rec["eid"])
	var loose := false
	for q in main.props:
		if is_instance_valid(q) and (q as Node3D).is_inside_tree():
			var off: Vector3 = pos - q.global_position
			var form := str(q.get_meta("prop_type", ""))
			if absf(off.x) < 6.0 and absf(off.z) < 6.0 and Vector2(off.x, off.z).length() < NEAR_LOOSE + PropLib.half_width(form) and off.y > -1.0 and off.y < PropLib.height(form) + 2.5:
				loose = true
				break
	if not loose:
		loose = remotes.values().any(func(r) -> bool: return is_instance_valid(r) and r != body and (r as Node3D).global_position.distance_to(pos) < NEAR_LOOSE + 1.0)
	return loose and (_has_ground_below(pos, body) or _held_up(body, 2.5, pos))


func _on_ride(pos: Vector3) -> bool:
	var t := Rides.host_now()
	return Rides.with_paths(get_tree()).any(func(r) -> bool: return r.part_at(pos, t) > -2)


# Something the host knows of may be moving them just now: a shove, a pull, a portal, a dash, a ride's figures, a ladder, water, a pad.
func _carried(rec: Dictionary, pos: Vector3, t: float) -> bool:
	return _host_stalled() or t < rec["grace_until"] or t < rec["moved_until"] or t < rec["dash_until"] or t < float(rec.get("bounce_until", 0.0)) \
			or t < float(rec.get("pushed_until", 0.0)) or t < float(rec.get("flung_until", 0.0)) or main.near_pad(rec["valid_pos"]) or _near_vent(rec, rec["valid_pos"]) \
			or Rides.deck_speed(get_tree(), pos) > 0.0 or Ladders.near(get_tree(), pos) or Ladders.near(get_tree(), rec["valid_pos"]) \
			or DeepWater.depth_at(get_tree(), pos) > 0.0 or DeepWater.depth_at(get_tree(), rec["valid_pos"]) > 0.0


# Did they go through something solid that never moves? The way their middle went is looked at, low, at half height and high,
# and all three have to be shut. (Not where it is a floor or a ceiling that shuts their middle's: nobody is half through one of those.)
# Doors, gates, loose props and people never count (each screen has those a moment apart). When
# reports went missing the way round a corner looks like one through it: then a way round is good too, as long as they had time for it.
# Up a step or off an edge, somebody goes up and then on, or on and then down: in between two reports the straight way cuts the
# corner off, and all of a small prop is lower than that (Dec 25: an apple was refused on the edge of a court and on the steps of a tub).
const WALL_GAP := 0.12       # s between two reports: more than this and some are missing
const WALL_BLIND := 0.6      # s: longer, and nobody can be sure which way they came...
const BLIND_FOR := 20.0      # ...so where the host can't tell, it lets them through once in so many s
const WALL_STEP := 0.02      # m: less than that is looked at together with what comes next
const CORNER := 0.25         # m: a small thing rounds a corner between two reports
const LOW_WALL := 0.3        # m: anybody just steps over this much, and a flat prop may lie a little in the ground at the end of a fall

# (`pose`: as they say they lie. A disguise on its side is as high as it lies, not as it stands: tipping.gd, Dec 25. `far`: how far they may
# have gone, all in all. Changing shape may put them a step aside, over something low: then what they were is looked at too, and round about.)
func _through_wall(rec: Dictionary, pos: Vector3, form: String, gap: float, t: float, pose := Transform3D.IDENTITY, far := 0.0) -> bool:
	var from: Vector3 = rec.get("wall_from", rec["valid_pos"])
	if from.distance_to(pos) < WALL_STEP:
		return false
	var was: String = rec.get("form", "")
	var heights := _heights_of(rec["role"], form, pose)
	if form != was:
		heights += _heights_of(rec["role"], was, rec.get("pose", Transform3D.IDENTITY))
	var mid: float = heights[0]
	var shut := _stone(from + Vector3.UP * mid, pos + Vector3.UP * mid)
	if shut.is_empty() and (not _buried(pos + Vector3.UP * mid) or _buried(from + Vector3.UP * mid)):
		return false
	if not shut.is_empty() and absf((shut["normal"] as Vector3).y) < 0.7:
		for h: float in heights.slice(1):
			if _open_way(from + Vector3.UP * h, pos + Vector3.UP * h):
				return false
	if _over_an_edge(rec, from, pos, mid, gap, t):
		return false
	if _carried_through(rec, pos, t) or Ladders.near(get_tree(), from) or Rides.deck_speed(get_tree(), pos) > 0.0 or _through_portal(from, pos, _most_speed(rec, form, t), gap):
		return false
	var reach := clampf(_most_speed(rec, form, t) * gap, main.Player.COPY_NUDGE + 0.2 if form != was else CORNER, 6.0) if gap > WALL_GAP or form != was else CORNER
	var side := Vector3(pos.z - from.z, 0.0, from.x - pos.x).normalized() * reach
	# (between two reports as they should come it is only a corner cut off: a few looks. This runs for everybody who leans on a wall)
	var close := gap <= WALL_GAP and form == was
	var asides := [side, -side] if close else [side * 0.35, side * -0.35, side * 0.7, side * -0.7, side, -side, Vector3.UP * minf(reach, 2.0)]
	var looked_at := []
	for h: float in heights:
		if looked_at.any(func(had: float) -> bool: return absf(had - h) < 0.1):
			continue
		looked_at.append(h)
		var a := from + Vector3.UP * h
		var b := pos + Vector3.UP * h
		for off: Vector3 in asides:
			if off == Vector3.ZERO or off.y > 0.0 and h > mid:   # (over it: their middle, not just their head)
				continue
			for along: float in ([0.5] if close else [0.5, 0.15, 0.85]):
				var by := a.lerp(b, along) + off
				if _open_way(a, by) and _open_way(by, b) and not _buried(by):
					return false
	if gap <= WALL_GAP:
		return true
	# (a proper look for a way costs a few ms: not over and over)
	var looked: Array = rec.get("looked_at", [-100.0, 0])
	if t - float(looked[0]) > 2.0:
		var up := highest_launch(rec)
		up = up * up / (2.0 * _gravity())
		var a := from + Vector3.UP * mid
		var b := pos + Vector3.UP * mid
		var low := LOW_WALL - mid if heights[2] <= LOW_WALL else 0.0
		looked = [t, _way_round(a, b, far, up, low)]
		var under := _down_between(a.y, b.y, highest_launch(rec), gap)
		if looked[1] != 1 and under > WAY_UP and _way_round(a, b, far, up, low, under) == 1:
			looked[1] = 1   # (only one that is really there: it never makes a clear no an unclear one)
		# (a little further, or over the top, by steps or things they may have climbed: that can't be told from here)
		if looked[1] < 0 and gap > WALL_BLIND and _way_round(a, b, far * FURTHER, up + minf(far * 0.5 * CLIMBS, 6.0), low) > 0:
			looked[1] = 0
		rec["looked_at"] = [t if looked[1] != 1 else t - 1.5, looked[1]]   # (found: that was quick)
	var way: int = looked[1] if t == looked[0] else mini(looked[1], 0)
	if way == 0 and gap > WALL_BLIND and t - float(rec.get("blind_at", -100.0)) > BLIND_FOR:
		rec["blind_at"] = t
		way = 1
	return way != 1


# The three heights at which the way somebody went is looked at, their middle first.
func _heights_of(role: String, form: String, pose: Transform3D) -> Array:
	var tall: float = PropLib.height(form) if form != "" else Bodies.height_for(role)
	if form != "" and pose.is_finite() and pose.basis.determinant() > 0.1:
		tall = minf(tall, PropLib.half_tall(form, PropLib.lying(pose.basis)) * 2.0)
	return [tall * 0.5, tall * 0.2, maxf(tall * 0.85, LOW_WALL)]


# How far under the lower of the two they may have been in between: as far as a fall from a and one jump up to b fit into that time. (Dec 30: jumping about in a
# hut as their line went, down, out by the door and up in the air again when it came back: the door was lower than anybody looked.)
func _down_between(a: float, b: float, launch: float, gap: float) -> float:
	var g := _gravity()
	var falls := g * float(main.player.tuning["fall_multiplier"])
	var under := WAY_UP
	for i in 60:
		var at := minf(a, b) - under - 0.5
		var left := launch * launch - 2.0 * g * (b - at)   # (of their jump, up at b)
		if left < 0.0 or sqrt(2.0 * (a - at) / falls) + (launch - sqrt(left)) / g > gap:
			break
		under += 0.5
	return under


# Is there a way from a to b through the open that is no longer than `far`? 1: yes, -1: none (every one ends sooner), 0: looked at so many
# that it can't tell. It goes from spot to spot, first where it gets nearer to b: in big steps, then in ones that find a door. Up over something
# as far as they jump (`up`), or as b is higher. (`low`: something flat may lie a little in the foot of what it leans on: looked at from so much higher too. `under`: and down, _down_between)
const WAY_LOOKS := [[1.5, 110], [0.6, 260]]   # [m between two spots, how many of them]
const WAY_UP := 1.0                             # m
const FURTHER := 1.1                            # (from spot to spot it is a zigzag)
const CLIMBS := 0.5                             # m up for each m they run, by steps (half of the way, that is: they come down again)

func _way_round(a: Vector3, b: Vector3, far: float, up: float, low := 0.0, under := WAY_UP) -> int:
	var all_seen := false
	for look: Array in WAY_LOOKS:
		var step: float = look[0]
		var left: int = look[1]
		var seen := {Vector3i.ZERO: 0.0}
		var next := [[a.distance_to(b), Vector3i.ZERO]]
		while not next.is_empty() and left > 0:
			left -= 1
			var at: Vector3i = next.pop_front()[1]
			var here := a + Vector3(at.x * step, at.y * WAY_UP, at.z * step)
			if seen[at] + Vector2(here.x - b.x, here.z - b.z).length() <= far and (_open_way(here, b) or low > 0.0 and _open_way(here + Vector3.UP * low, b + Vector3.UP * low)):
				return 1   # (straight there from here)
			for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 1), Vector3i(1, 0, -1), Vector3i(-1, 0, 1), Vector3i(-1, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
				var to := at + d
				if seen.has(to):
					continue
				var there := a + Vector3(to.x * step, to.y * WAY_UP, to.z * step)
				var gone: float = seen[at] + here.distance_to(there) * (0.0 if d.y != 0 else 1.0)
				var whole := gone + Vector2(there.x - b.x, there.z - b.z).length()
				if whole > far or there.y > maxf(a.y, b.y) + up or there.y < minf(a.y, b.y) - under or not _open_way(here, there):
					continue
				seen[to] = gone
				var e := [whole - gone * 0.5, to]
				next.insert(next.bsearch_custom(e, func(x: Array, y: Array) -> bool: return x[0] < y[0]), e)
		all_seen = next.is_empty()
	return -1 if all_seen else 0


# (Up only as far as a step and a jump go in that time. Down through the top of something low as well: a long flat prop that ends up a
# little in a lounger or a bench is pushed out below it by its own physics. Down there there is nothing to win, and no wall is passed.)
const SQUEEZED := 1.0        # m: no further than this above the ground
func _over_an_edge(rec: Dictionary, from: Vector3, pos: Vector3, mid: float, passed: float, t: float) -> bool:
	var up := pos.y - from.y
	var fast := PAD_RISE if t < float(rec.get("bounce_until", 0.0)) else highest_launch(rec)
	if absf(up) < 0.01 or up > main.player.STEP_HEIGHT + fast * maxf(passed, 1.0 / SEND_RATE):
		return false
	var a := from + Vector3.UP * mid
	var b := pos + Vector3.UP * mid
	var corner := Vector3(a.x, b.y, a.z) if up > 0.0 else Vector3(b.x, a.y, b.z)
	if _open_way(a, corner) and _open_way(corner, b):
		return true
	return up < 0.0 and _open_way(Vector3(a.x, b.y, a.z), b) \
			and not main._ray(pos + Vector3.UP * 0.05, Vector3(pos.x, from.y - SQUEEZED, pos.z), [remotes.get(rec["eid"])], 1 | _feels).is_empty()


# (the host's own shoves and pulls go by another way on their screen, sometimes a little through things. And whoever it has just put somewhere
# else may still say where they were, until the first word from the new place.)
func _carried_through(rec: Dictionary, pos: Vector3, t: float) -> bool:
	return _host_stalled() or t < float(rec.get("pushed_until", 0.0)) or t < float(rec.get("flung_until", 0.0)) \
			or t < rec["moved_until"] and not rec.get("came", true) and pos.distance_to(rec["moved_from"]) <= pos.distance_to(rec["moved_to"])


func _buried(at: Vector3) -> bool:
	return ThrowStart.buried(main.get_world_3d().direct_space_state, at, 1 | _feels)


func _open_way(from: Vector3, to: Vector3) -> bool:
	return _stone(from, to).is_empty()


# The first thing between the two that never moves ({}: nothing), as a ray finds it.
func _stone(from: Vector3, to: Vector3) -> Dictionary:
	var skip: Array[RID] = []
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for i in 8:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1 | _feels, skip))
		if hit.is_empty() or _never_moves(hit["collider"]):
			return hit
		skip.append(hit["rid"])
	return {}


# ---------- under the ground (Dec 28) ----------
# Nothing on any map is down there: their feet no lower than the land, or the bottom of a hole in it (a grave), or the bed of some water; or they
# are inside a room that was dug there (a catacomb: Terrain.dug_at).
# A little lower is a prop that lies in the ground somewhat; but not so that all of it is in there (_check_sunk).
const UNDER := 0.5           # m
const UNDER_FOR := 0.15      # s before anything is done about it
const SUNK := 0.05           # m: their middle that far under it...
const SUNK_LOOK := 0.5       # ...at every look, one in so many s...
const SUNK_LOOKS := 3        # ...so many times running, and they are put on top of it

func _under_ground(pos: Vector3) -> bool:
	var land: float = main.terrain_height(Vector2(pos.x, pos.z))
	return pos.y < land - UNDER and not main.Terrain.dug_at(pos) and pos.y < _floor_from(pos, land + 0.3, land) - UNDER and DeepWater.depth_at(get_tree(), pos) <= 0.0


# How high the ground is there: the first thing down from `top` that never moves (nothing: `else_at`).
func _floor_from(at: Vector3, top: float, else_at: float) -> float:
	var hit := _stone(Vector3(at.x, top, at.z), Vector3(at.x, top - 4.3, at.z))
	return hit["position"].y if not hit.is_empty() else else_at


# (the land, or a block of ground they are in)
func _in_the_ground(mid: Vector3) -> bool:
	var land: float = main.terrain_height(Vector2(mid.x, mid.z))
	if main.Terrain.dug_at(mid):
		return false
	if mid.y < land - SUNK:
		return mid.y < _floor_from(mid, land + 0.1, land) - SUNK and DeepWater.depth_at(get_tree(), mid) <= 0.0
	return mid.y < main.ground_height(Vector2(mid.x, mid.z)) - SUNK and _buried(mid)


# Up onto the ground where they are. Whoever falls through it time after time goes back to the start.
func _lift_out(id: int, at: Vector3) -> void:
	var rec: Dictionary = peers[id]
	_as(rec)
	var under: Array = rec.get("under", [0, 0.0])
	under = [int(under[0]) + 1 if now() - float(under[1]) < 20.0 else 1, now()]
	rec["under"] = under
	var land: float = main.terrain_height(Vector2(at.x, at.z))
	at.y = maxf(at.y, maxf(_floor_from(at, land + 0.3, land), main.ground_height(Vector2(at.x, at.z)) if _in_the_ground(at) else -INF) + 0.05)
	teleport_player(id, at if under[0] < 5 else main.rescue_spot(rec["role"]))


var _sunk_left := SUNK_LOOK

func _check_sunk(delta: float) -> void:
	_sunk_left -= delta
	if _sunk_left > 0.0 or not phase in ["hiding", "hunting"] or _host_stalled():
		return
	_sunk_left = SUNK_LOOK
	for id in _client_ids():
		var rec: Dictionary = peers[id]
		var body = remotes.get(rec["eid"])
		_as(rec)
		if not rec["in_round"] or _silent(id) or not is_instance_valid(body) or not is_instance_valid(body._shape) or not _in_the_ground(rec["pos"] + body._shape.global_position - body.global_position):
			rec.erase("sunk")
			continue
		rec["sunk"] = int(rec.get("sunk", 0)) + 1
		if rec["sunk"] >= SUNK_LOOKS:
			rec.erase("sunk")
			print("[host] %s was in the ground at %s: put on top of it" % [rec["name"], _short(rec["pos"])])
			_lift_out(id, rec["pos"])


static func _never_moves(c: Object) -> bool:
	return ThrowStart.never_moves(c)


# ---------- on a belt, or in a cabin of the big wheel (Dec 25) ----------
# Their own game takes them along (player.gd _ride_path) and says by which moment of the host's clock they stand where they say
# ("ride_at"; -1: they don't ride). The checks above allow for the ride's own speed and for no more: near one is no excuse.
const RIDE_BEHIND := 0.6     # s a report may be older than now, by the clock they go by...
const RIDE_AHEAD := 0.1      # ...and newer: theirs is only nearly ours
const RIDE_STOOD := 2.0      # s at most that our own game's standing still, just now, is added to the first: what they said meanwhile has waited

func _ride_moment(at, pos: Vector3) -> float:
	if typeof(at) != TYPE_FLOAT or not is_finite(at) or at < 0.0:
		return -1.0
	var t := Rides.host_now()
	var stood := minf(_stood_still(), RIDE_STOOD)
	at = clampf(at, t - RIDE_BEHIND - stood, t + RIDE_AHEAD)
	for r in Rides.with_paths(get_tree()):
		if r.part_at(pos, at) > -2:
			return at
	return -1.0


# What somebody bumps into things with, where they stand: Rides.brought's `shape` and `rel`.
static func _solid_of(rec: Dictionary) -> Array:
	var form: String = rec.get("form", "")
	return Rides.box_of(form, PropLib.lying((rec.get("pose", Transform3D.IDENTITY) as Transform3D).basis)) if form != "" \
			else Bodies.solid(rec["role"], rec.get("sneak", false))


# Where a ride they are on has taken what stood at `p` at the moment t0 by t1 (`p` itself, when they weren't riding at both).
func _ridden(rec: Dictionary, p: Vector3, t0: float, t1: float) -> Vector3:
	if t0 < 0.0 or t1 < 0.0 or t0 == t1:
		return p
	var solid := _solid_of(rec)
	return Rides.brought(get_tree(), Transform3D(Basis(Vector3.UP, rec["yaw"]), p), solid[0], solid[1], t0, t1).get("to", p)


# Host: who waits, as a prop, at a wall that `r` takes them to and they don't fit through: [[who, as what, for how long by the ride's
# time, how long our push will take to get to them and to be seen]]. (main._check_belts. What their own game says they do isn't asked.)
const HELD_TOLD := 1.0       # s from one push to the next look
const HELD_HEARD := 0.5      # s (a first guess)

func held_disguises(r: Node3D) -> Array:
	var out := []
	for who in _client_ids().map(func(id: int) -> Array: return [id, peers[id]]) + minions.keys().filter(func(id: int) -> bool: return id != 1).map(func(id: int) -> Array: return [id, minions[id]]):
		var id: int = who[0]
		var rec: Dictionary = who[1]
		var at: float = rec.get("ride_at", -1.0)
		var since: Dictionary = rec.get_or_add("held_from", {})   # ride -> when, by its own time (the wheel, asked next, knows nothing of who waits on the belt)
		if not rec.get("in_round", true) or rec.get("form", "") == "" or at < 0.0 or not r.on_its_floor(rec["pos"], at) or now() < float(rec.get("held_told", 0.0)):
			since.erase(r.get_instance_id())
			continue
		if not r.at_wall(_solid_of(rec), Transform3D(Basis(Vector3.UP, rec["yaw"]), rec["pos"])):
			since.erase(r.get_instance_id())
			continue
		var own: float = r.own(at)
		var from: float = since.get_or_add(r.get_instance_id(), own)
		if own > from and remotes.has(rec["eid"]):
			# (by now, not when we last heard of them: not heard of for longer than HELD_HEARD, they may be gone)
			out.append([remotes[rec["eid"]], rec["form"], r.own(minf(maxf(at, Rides.host_now()), at + HELD_HEARD)) - from, clampf(_answer_from(id) / 1000.0, 0.0, 0.4) + main.SEEN_LATE])
	return out


# Host: how long till a push of ours gets to whoever that is, and we have seen it (s). 0: it is a real prop. (Us, or our own decoy: it is there at once,
# but the others see us late. Dec 27: off a belt's rail we went 0.15 s after a real one would have.)
func push_takes(node: Node3D) -> float:
	if node.is_in_group("prop"):
		return 0.0
	if not node is RemotePlayer:
		return main.SEEN_LATE
	var owner := _minion_owner(node.eid)
	return clampf(ping_to(owner if owner != 0 else peer_of(node)) / 1000.0, 0.0, 0.4) + main.SEEN_LATE


# Host: where a ride has taken them by the moment `t`: Rides.brought's answer ({}: they don't ride).
func _taken_on(rec: Dictionary, t: float) -> Dictionary:
	var at: float = rec.get("ride_at", -1.0)
	if at < 0.0:
		return {}
	var asked := [t, at, rec["pos"], rec["yaw"]]
	if rec.get("taken_on", [[]])[0] != asked:   # (once for everybody we tell)
		var solid := _solid_of(rec)
		rec["taken_on"] = [asked, Rides.brought(get_tree(), Transform3D(Basis(Vector3.UP, rec["yaw"]), rec["pos"]), solid[0], solid[1], at, t)]
	return rec["taken_on"][1]


# In the wall a belt goes through, or in a hatch that is too small for them, or through it since we last heard? (The straight way may
# well be free there, low down.) Leaning over, a disguise lies some way in between: it is refused only where it wouldn't fit however it
# lay. And where they were stuck already (they changed shape there), any way out is good.
const HATCH_LOOK := 0.3      # m between two looks along the way: less than any wall and body together
const HATCH_SUNK := 0.1      # m somebody in their own body may be pressed into the belt there (first guess)
const HATCH_LEAN := 0.9      # m from where they last fitted: that near they are only pressed against its edge, or slide along it; the far side is over 1 m on (first guess)

func _too_big_there(rec: Dictionary, pos: Vector3, yaw: float, form: String, pose: Transform3D, passed: float, t: float) -> bool:
	if Rides.with_paths(get_tree()).is_empty() or _carried_through(rec, pos, t):
		return false
	if form != rec.get("form", ""):
		if rec["valid_pos"].distance_to(pos) <= main.Player.COPY_NUDGE:
			return false   # (they changed shape there, whatever it is they are in)
		form = rec.get("form", "")   # (they came as what they were)
	# (in their own body: where they could crouch through. A belt takes one who stands under a low edge too, on their own screen,
	# pressed some way into the belt: then its sill isn't in their way either)
	var low := Bodies.solid(rec["role"], true)
	var ways: Array = [low, [low[0], (low[1] as Transform3D).translated(Vector3.UP * HATCH_SUNK)]]
	if form != "":
		if not PropLib.TYPES.has(form):
			return false
		ways = []
		var first := PropLib.lying(pose.basis if pose.is_finite() and pose.basis.determinant() > 0.1 else Basis())
		for b: Basis in [first, Basis(), Basis(Vector3.RIGHT, PI * 0.5), Basis(Vector3.BACK, PI * 0.5)]:
			ways.append(Rides.box_of(form, b))
			ways.append(Rides.box_of(form, Basis(Vector3.UP, PI * 0.5) * b))
	var from: Vector3 = rec["valid_pos"]
	var looks := clampi(ceili(from.distance_to(pos) / HATCH_LOOK), 1, 20) if passed <= WALL_GAP else 1   # (when words are missing they may have come another way)
	for i in looks:
		if not _fits_there(ways, Transform3D(Basis(Vector3.UP, yaw), pos.lerp(from, float(i) / looks))):
			return _fits_there(ways, Transform3D(Basis(Vector3.UP, rec["yaw"]), from))
	return false


func _fits_there(ways: Array, at: Transform3D) -> bool:
	return ways.any(func(w: Array) -> bool: return Rides.could_be_here(get_tree(), w[0], at * (w[1] as Transform3D)))


# A disguise is a copy of something they stand by: a prop of that kind, near enough to have aimed at. (A demon that says it is
# a trowel where there is none, or while running across the map, isn't playing the game we made.) Loose props lie a little
# differently on each screen, and the furthest anyone can aim is player.POSSESS_REACH past the camera.
const COPY_REACH := 13.0
# (On their way: they say where they are now, and may have changed a second ago, on the run, with every word since lost. One who
# is told no here is a bare demon on every screen but their own, so it had better be true.)
var any_copy := false            # testing only: disguises out of nowhere (the test bots' force_possess)

func _could_copy(form: String, pos: Vector3, from: Vector3) -> bool:
	if any_copy or test_round:
		return true
	for q in main.props:
		if is_instance_valid(q) and str(q.get_meta("prop_type", "")) == form \
				and Geometry3D.get_closest_point_to_segment((q as Node3D).global_position, from, pos).distance_to((q as Node3D).global_position) <= COPY_REACH + PropLib.dims(form).length() * 0.5:
			return true
	return false


# Something other than their own legs is about to send them this far (a shove, a kick, a vacuum orb): on top of the above.
func _let_push(rec: Dictionary, metres: float, seconds: float) -> void:
	var left: float = rec["pushed"] if now() < float(rec.get("pushed_until", 0.0)) else 0.0
	rec["pushed"] = minf(left + metres, PUSH_MOST)
	rec["pushed_until"] = maxf(float(rec.get("pushed_until", 0.0)), now() + seconds)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func c_state(pos: Vector3, yaw: float, form: String, flying: bool, sneaking := false, pose := Transform3D.IDENTITY, at := -1.0, ride_at := -1.0, look := Vector2.ZERO, on = null, behind := false) -> void:
	if not is_host:
		return
	var id := _asks()
	if not peers.has(id) or not peers[id]["in_round"]:
		return
	var rec: Dictionary = peers[id]
	_as(rec)
	rec["look"] = _clean_look(look)
	rec["behind"] = behind   # (they see from behind themselves, in third person: _has_in_view)
	if not pos.is_finite() or not is_finite(yaw):
		return   # (junk numbers: nothing to check, nothing to pass on)
	var t := now()
	var told: float = rec.get("told_at", rec["last_time"])
	var gap := _silence(rec, t)
	if from_before_move(rec, pos, t):
		rec["told_at"] = told   # (nothing from the new place yet: the silence goes on)
		return
	if _waits(id) and pos.distance_to(rec["moved_to"]) > WAIT_ROOM:
		pos = rec["valid_pos"]
	# Only demons can be props, and only real ones. (First of all: everything below goes by it.)
	if form != "" and (rec["role"] != "demon" or not PropLib.TYPES.has(form)):
		form = ""
	if form != rec.get("form", "") and _changes_left(rec, t) < 1.0:
		form = rec.get("form", "")   # (too soon: they stay what they were, and are judged as that. The next report asks again)
		pose = rec.get("pose", Transform3D.IDENTITY)
	rec["sneak"] = sneaking
	# (a short way, just over a wall say: words from before may have come in since then. The first one from the new place is judged from there)
	if t < rec["moved_until"] and not rec.get("arrived", true) and pos.distance_to(rec["moved_to"]) < pos.distance_to(rec["moved_from"]):
		rec["arrived"] = true
		if pos.distance_to(rec["moved_to"]) < pos.distance_to(rec["valid_pos"]):   # (else they have long gone on from there)
			rec["valid_pos"] = rec["moved_to"]
			rec["wall_from"] = rec["moved_to"]
	_rides_one(rec, pos, PropRiding.clean(on), t)
	var passed := clampf(t - rec["last_time"], 0.0, 1.0)
	var cost := {}
	var problem := _whats_wrong(rec, pos, yaw, form, sneaking, pose, gap, t, cost)
	if (problem.begins_with("moving") or problem.begins_with("going up")) and _dash_unheard(rec, pos, gap, t):
		var were := {}
		for k in ["dash", "dash_at", "dash_from", "dash_seen", "dash_going", "dash_until"]:
			were[k] = rec.get(k)
		_dash_starts(rec, t)
		# (the burst is behind them, and what they glided on in the air since then)
		var glide := clampf(gap - float(main.player.tuning["dash_time"]), 0.0, rec["dash_going"] / float(main.player.tuning["dash_air_drag"]))
		glide = rec["dash_going"] * glide - float(main.player.tuning["dash_air_drag"]) * glide * glide * 0.5
		rec["dash"] = float(main.player.tuning["dash_speed"]) * float(main.player.tuning["dash_time"]) * Skills.dash_speed_mult() + maxf(DASH_LEFT, glide)
		cost.clear()
		problem = _whats_wrong(rec, pos, yaw, form, sneaking, pose, gap, t, cost)
		if problem == "":
			rec["dash_owed"] = t
			_starts_cooldown(rec, "dash", t)
		else:
			for k: String in were:
				if were[k] == null:
					rec.erase(k)
				else:
					rec[k] = were[k]
	if pos.distance_to(rec["moved_to"]) < pos.distance_to(rec["moved_from"]):
		rec["came"] = true   # (where the host last put them: _carried_through)
	var again := false
	if problem == "":
		rec.erase("under_at")
		if cost.has("climbed"):
			rec["high_ok"] = maxf(float(rec.get("high_ok", INF)), cost["climbed"])
			cost.erase("climbed")
		for k: String in cost:
			rec[k] = maxf(float(rec.get(k, 0.0)) - cost[k], 0.0)
		rec["high_ok"] = float(rec.get("high_ok", INF)) - float(cost.get("gap_up", 0.0))
	elif problem.begins_with("going through") or problem.begins_with("going into"):
		# (whoever their own game keeps pushing through the same spot, we keep putting back: that is one time, not twenty)
		again = rec["valid_pos"].distance_to(rec.get("wall_at", Vector3.INF)) < 0.5
		rec["wall_at"] = rec["valid_pos"]
	if problem != "":
		if t < rec["grace_until"]:
			if t < rec["moved_until"]:
				rec["told_at"] = told   # (no word yet that counts, since the host moved them)
			return   # just after the host moved them: stale updates are expected, not cheating
		if t < rec["moved_until"] and pos.distance_to(rec["moved_from"]) < 4.0:
			rec["told_at"] = told
			return   # a late update from before the host moved them
		if problem.begins_with("under") and t - float(rec.get_or_add("under_at", t)) < UNDER_FOR:
			return   # (their own game squeezed them into the floor, and has them out again at once)
		if problem.begins_with("going into") and Vector2(pos.x - rec["valid_pos"].x, pos.z - rec["valid_pos"].z).length() < HATCH_LEAN:
			return   # (a belt presses them against the edge of a hatch: for everybody else they stay where they still fitted)
		if t - rec["last_correct"] > 0.3:
			rec["last_correct"] = t
			if main.lost_at(rec["valid_pos"]):
				# (the last good spot is under the map itself: they fell through, and their own game put them back at
				# the start (main._rescue_lost_player). Sending them back down there would leave them stuck under it.)
				teleport_player(id, main.rescue_spot(rec["role"]))
				return
			if problem.begins_with("under"):
				_note_cheat(id, problem, false)   # (they may have found a hole in the map, and fall)
				_lift_out(id, rec["valid_pos"])
				return
			# (after a silence nobody can be sure which way they came, or how they got up there: they go back, and nothing is held against them)
			# (straight up is no strike either: with their head in a thin roof, their own game squeezes them out on top of it)
			var straight_up: bool = Vector2(pos.x - rec["valid_pos"].x, pos.z - rec["valid_pos"].z).length() < 0.05 and pos.y > rec["valid_pos"].y
			_note_cheat(id, problem, not again and not (gap > WALL_BLIND and problem.begins_with("going")) and not (straight_up and problem.begins_with("going through")) and not problem.begins_with("on the roof"))
			s_correct.rpc_id(id, rec["valid_pos"])
		return
	# Not one marked "can't be copied" in Creative (Sara, Dec 13)
	var asked := form
	if form != "" and form != rec.get("form", "") and not main.copy_allowed(form):
		if t - float(rec.get("copy_noted", -100.0)) > 5.0:
			rec["copy_noted"] = t
			_note_cheat(id, "changed into a prop that can't be copied")
		form = ""
	elif form != "" and form != rec.get("form", "") and not _could_copy(form, pos, rec["valid_pos"]):
		if t - float(rec.get("copy_noted", -100.0)) > 5.0:
			rec["copy_noted"] = t
			_note_cheat(id, "changed into a %s with none near" % form)
		form = ""
	if form != asked and form == rec.get("form", ""):
		rec["changes"] = [_changes_left(rec, t) - 1.0, t]   # (a no costs a look at every prop of the map as well)
	flying = flying and rec["role"] == "demon"
	if flying and not "fly" in rec["loadout"]["demon"]:
		_note_cheat(id, "flying without the Fly skill")
		_drop_to_ground(id, rec, pos)
		return
	rec["flying"] = flying   # everyone hears the wings (Ted, Nov 18: flying is a giveaway, on purpose)
	var ride_t := _ride_moment(ride_at, pos)
	if pos.distance_to(_ridden(rec, rec["pos"], rec.get("ride_at", -1.0), ride_t)) > 0.05 or absf(wrapf(yaw - rec["yaw"], -PI, PI)) > 0.02:
		_mark_active(id)   # (themselves, that is: a belt taking them along is no sign of life)
	rec["ride_at"] = ride_t
	rec["pos"] = pos
	if t < rec.get("leap_at", -100.0) + 6.0:
		rec["leap_peak"] = maxf(rec.get("leap_peak", pos.y), minf(pos.y, float(rec.get("high_ok", INF))))
	_record_history(id, pos, yaw)
	rec["valid_pos"] = pos
	if (rec.get("wall_from", Vector3.INF) as Vector3).distance_to(pos) >= WALL_STEP:
		rec["wall_from"] = pos
	rec["yaw"] = yaw
	if rec.has("shrine_at") and not main.near_shrine(pos, SHRINE_SLACK):
		rec.erase("shrine_at")   # (walked off: a swap starts over)
	if form != rec.get("form", ""):
		rec["rocket_form"] = ""   # (changed form: a rocket in the air is called off)
		rec["form_at"] = t
		rec["changes"] = [_changes_left(rec, t) - 1.0, t]
		rec["was_fast"] = run_speed(rec["role"], rec.get("form", ""))
		rec["was_fast_until"] = t + STILL_FAST
	rec["form"] = form
	rec["pose"] = _clean_pose(pose, form)
	rec["last_time"] = t
	rec["moving"] = true   # (their game is there: _away_loading)
	rec["at"] = body_time(rec, at, t)   # (only for how smoothly it's drawn: nothing is judged by it)
	if remotes.has(rec["eid"]):
		remotes[rec["eid"]].apply_state(pos, yaw, form, rec["role"], rec["at"], rec["ride_at"])
		remotes[rec["eid"]].set_pose(rec["pose"])
		remotes[rec["eid"]].set_look(rec["look"] if rec["role"] == "angel" or rec.has("guise") else Vector2.ZERO)
		remotes[rec["eid"]].rides(rec.get("on", []))
	_check_flight(id, rec, pos, flying, passed, t)


# The angels stand where they were put until the demons have hidden (player.gd `frozen`): what their games say of walking about or
# touching things meanwhile isn't taken. They may look around. (Their own clock may be a little ahead.)
const WAIT_ROOM := 1.5       # m
const WAIT_LAST := 0.5       # s

func _waits(id: int) -> bool:
	return phase == "hiding" and id != 1 and peers.has(id) and peers[id]["role"] == "angel" and phase_time > WAIT_LAST


# Do they ride a prop, as they say? (prop_riding.gd. Somebody's disguise or decoy, that is: one of theirs was just there, under them.)
func _rides_one(rec: Dictionary, pos: Vector3, on: Array, t: float) -> void:
	rec["was_aboard"] = rec.get("aboard", false)
	rec["aboard"] = false
	rec["on"] = []
	if on.is_empty() or rec["role"] != "angel":
		return
	var who := _peer_for_eid(on[0])
	var owner := _minion_owner(on[0]) if who == 0 else 0
	var under: Dictionary = peers[who] if who != 0 else minions.get(owner, {})
	if under.is_empty() or who != 0 and under["role"] != "demon" or who != 0 and _is_vanished(who):
		return
	rec["aboard"] = PropRiding.aboard(under.get("hist", []), str(under.get("form", "")), pos, t)
	if rec["aboard"]:
		rec["on"] = on
		# (what it carries them by: as far as it went since we last counted that, and no more than it did while they may be behind it)
		var trail: Array = under["hist"]
		var form := str(under["form"])
		var most := PropRiding.went(trail, form, t - PropRiding.TRAIL)
		rec["carried"] = minf(float(rec.get("carried", 0.0)) + PropRiding.went(trail, form, maxf(float(rec.get("carried_at", -INF)), t - PropRiding.TRAIL)), most)
		rec["carried_at"] = t


# What is wrong with somebody being where they say now ("": nothing). `gap`: how long nothing came before (_silence). `cost`: what it uses up
# of what they are allowed, for c_state to take off once it is all right.
func _whats_wrong(rec: Dictionary, pos: Vector3, yaw: float, form: String, sneaking: bool, pose: Transform3D, gap: float, t: float, cost: Dictionary) -> String:
	if not _in_bounds(pos, form, DASH_PAST if rec.has("dash_from") or rec["role"] == "angel" and gap > WALL_GAP else 0.0):
		return ("on the roof %s" if main.on_hall_roof(pos) else "out of bounds %s") % _short(pos)
	var from: Vector3 = rec["valid_pos"]
	var rides: bool = rec.get("aboard", false) and rec.get("was_aboard", false)   # (on the back of a prop that goes its own way: where that was they may be)
	if not rides and _late_from_the_sky(rec, pos, t):
		return ""
	var flat := Vector2(pos.x - from.x, pos.z - from.z).length()
	var max_speed := _most_speed(rec, form, t) * _through_it(rec, pos, gap, t)
	if t < float(rec.get("flung_until", 0.0)):
		max_speed = maxf(max_speed, FLUNG_SPEED)
	# (riding a carousel, a belt or the big wheel: it carries them on top of their own speed; rides.gd, Dec 15)
	max_speed += maxf(Rides.carry_speed(get_tree(), pos), Rides.carry_speed(get_tree(), from) if gap > WALL_GAP else 0.0)
	var room := room_left(rec, t, max_speed)
	var dash := _dash_room(rec, t, gap)
	var pushed: float = rec["pushed"] if t < float(rec.get("pushed_until", 0.0)) else 0.0
	var carried: float = rec["carried"] if rides else 0.0
	if flat > max_speed / SEND_RATE + ROOM_SPARE and main.portal_jump_ok(from, pos) or flat > max_speed * maxf(gap, 1.0 / SEND_RATE) + ROOM_SPARE and _through_portal(from, pos, max_speed, gap):
		rec["bounce_until"] = t + 4.0   # (through a portal: it may have dropped them out high up)
		rec["flung_until"] = t + 4.0
	elif flat <= room + dash + pushed + carried or _host_stalled():
		if carried > 0.0:
			cost["carried"] = minf(flat, carried)
			flat -= cost["carried"]
		# (the dash first: what isn't used of that is soon gone)
		if dash > 0.0:
			cost["dash"] = minf(flat, dash)
		cost["room"] = minf(maxf(flat - dash, 0.0), room)
		if pushed > 0.0:
			cost["pushed"] = clampf(flat - dash - room, 0.0, pushed)
	else:
		return "moving too fast (%.1f m in %.2f s, from %s to %s)" % [flat, maxf(gap, 1.0 / SEND_RATE), _short(from), _short(pos)]
	if rides:
		rec["rise_at"] = t   # (nothing is saved up meanwhile)
		if _under_ground(pos):
			return "under the ground %s" % _short(pos)
		if _through_wall(rec, pos, form, gap, t, pose, from.distance_to(pos)):
			return "going through a wall (from %s to %s)" % [_short(from), _short(pos)]
		return ""
	if _rose_too_fast(rec, pos, t, max_speed, cost):
		return "going up too fast (%.1f m, from %s)" % [pos.y - from.y, _short(from)]
	if _too_high(rec, pos, max_speed, gap, t, cost):
		return "going up higher than anything takes them (at %s, %.1f m at most)" % [_short(pos), rec["high_ok"]]
	if _under_ground(pos):
		return "under the ground %s" % _short(pos)
	if _through_wall(rec, pos, form, gap, t, pose, max_speed * gap + ROOM_SPARE + dash + pushed):
		return "going through a wall%s (from %s to %s)" % [" as a " + form if form != "" else "", _short(from), _short(pos)]
	if _too_big_there(rec, pos, yaw, form, pose, gap, t):
		return "going into a wall%s (from %s to %s)" % [" as a " + form if form != "" else "", _short(from), _short(pos)]
	return ""


# From a to b through a portal? With words missing they may have walked up to it, or on from it, meanwhile.
func _through_portal(a: Vector3, b: Vector3, fast: float, gap: float) -> bool:
	if main.portal_jump_ok(a, b):
		return true
	if gap <= WALL_GAP:
		return false
	for p: Dictionary in main.PORTALS:
		if int(p["to"]) >= 0:
			var q: Dictionary = main.PORTALS[int(p["to"])]
			if maxf(a.distance_to((p["xf"] as Transform3D).origin) - float(p["r"]), 0.0) + maxf(b.distance_to((q["xf"] as Transform3D).origin) - float(q["r"]), 0.0) <= fast * 1.5 * gap + 3.0:
				return true
	return false


# Changing shape builds a new look here and on every screen, so only so many: somebody turning the wheel through the props around
# them changes 2 or 3 times a second. (First guesses.)
const CHANGES_A_SECOND := 4.0
const CHANGES_AT_ONCE := 6.0

static func _changes_left(rec: Dictionary, t: float) -> float:
	var had: Array = rec.get("changes", [CHANGES_AT_ONCE, t])
	return minf(float(had[0]) + maxf(t - float(had[1]), 0.0) * CHANGES_A_SECOND, CHANGES_AT_ONCE)


# Shut inside something (Ted, Dec 17: a portal put him inside the closed blacksmith, "and I was just stuck there").
# Whatever put someone there (a portal before the fix, a shove, a bad spot on a map), nobody stays trapped: every
# STUCK_LOOK s the host looks at one player in the round (in turn) who has hardly moved for STUCK_STILL s, and if
# they are shut in (unstick.gd: boxed in by one structure, and their own shape can't walk out) twice running, moves
# them to the nearest open spot (or their side's start) and tells them why. The host goes by its own copy of the
# body (a disguise's real box), and sends nothing but the move to that player. Numbers are first guesses.
const STUCK_LOOK := 0.5
const STUCK_STILL := 3.0
const STUCK_STRUGGLE := 6.0   # s: someone in a nook was pushing to get out this lately (their game says so: c_struggle)
var _stuck_left := STUCK_LOOK
var _stuck_turn := 0


func _check_trapped(delta: float) -> void:
	_stuck_left -= delta
	if _stuck_left > 0.0 or not phase in ["hiding", "hunting"]:
		return
	_stuck_left = STUCK_LOOK
	var ids := peers.keys().filter(func(i): return peers[i]["in_round"])
	if ids.is_empty():
		return
	var t := now()
	_free_wedged(ids, t)
	_stuck_turn = (_stuck_turn + 1) % ids.size()
	var id: int = ids[_stuck_turn]
	var rec: Dictionary = peers[id]
	var pos: Vector3 = rec["pos"]
	if pos.distance_to(rec.get("trap_at", Vector3(INF, INF, INF))) > 1.0:
		rec["trap_at"] = pos
		rec["trap_since"] = t
		rec["trap_count"] = 0
		return
	if t - float(rec["trap_since"]) < STUCK_STILL or (id == 1 and main.player.linger_left > 0.0) or Ladders.near(get_tree(), pos):
		return   # (by a ladder: a loft or a cellar it leads to isn't a trap)
	var body := _stuck_body(id, rec)
	if body.is_empty():
		return
	var space: PhysicsDirectSpaceState3D = main.get_viewport().world_3d.direct_space_state
	var how := Unstick.how_trapped(space, body[0], body[1], pos, body[2], body[3])
	if rec.get("loading", false) or how == Unstick.FREE or (how == Unstick.NOOK and t - float(rec.get("struggle_at", -100.0)) > STUCK_STRUGGLE):
		rec["trap_count"] = 0
		rec["trap_since"] = t   # (looked: not again for STUCK_STILL s)
		return
	rec["trap_count"] = int(rec.get("trap_count", 0)) + 1
	if rec["trap_count"] < 2:
		return
	rec["trap_count"] = 0
	var to = Unstick.way_out(space, body[0], body[1], pos, body[3], main.EDGE)
	if to == null:
		to = main.rescue_spot(rec["role"])
	print("[host] %s was shut inside something at %s: moved out to %s (%s)" % [rec["name"], _short(pos), _short(to), "a closed room" if how == Unstick.ROOM else "wedged, and pushing"])
	rec["trap_at"] = to
	rec["trap_since"] = t
	teleport_player(id, to)
	if id == 1:
		main.unstuck_note()
	else:
		s_unstuck.rpc_id(id)


# The host's own copy of somebody's body, for unstick.gd: [shape, how it sits, height, itself (never in its own way)].
func _stuck_body(id: int, rec: Dictionary) -> Array:
	var r = main.player if id == 1 else remotes.get(rec["eid"])
	if not is_instance_valid(r):
		return []
	var body := Unstick.body_of(r.shape_node, r.global_position, r._form_height) if id == 1 else Unstick.body_of(r._shape, r.global_position, r._plate_h - 0.35)
	if not body.is_empty():
		body.append([r.get_rid()])
	return body


# Held fast between two solid things out in the open (unstick.gd `wedged`): nothing shuts them in, so the look above says
# they're free. Everybody is watched, not one in turn: who has said they are pushing all this while (c_struggle, about once
# a second; STRUGGLE_GAP allows for a pause or a lost word) and hasn't moved a hand's width. Their word only makes the host
# try the body itself, every way there is; if that can't move, it goes to the nearest spot it could have hopped to.
const STRUGGLE_GAP := 2.5


func _free_wedged(ids: Array, t: float) -> void:
	for id: int in ids:
		var rec: Dictionary = peers[id]
		var pos: Vector3 = rec["pos"]
		if pos.distance_to(rec.get("wedge_at", Vector3(INF, INF, INF))) > Unstick.WEDGE_STILL or t - float(rec.get("struggle_at", -100.0)) > STRUGGLE_GAP \
				or rec.get("loading", false) or (id == 1 and main.player.linger_left > 0.0) or Ladders.near(get_tree(), pos):
			rec["wedge_at"] = pos
			rec["wedge_since"] = t
			continue
		if t - float(rec["wedge_since"]) < Unstick.WEDGE_PUSH:
			continue
		rec["wedge_since"] = t   # (looked: not again for as long)
		var body := _stuck_body(id, rec)
		var world: World3D = main.get_viewport().world_3d
		if body.is_empty() or not Unstick.wedged(world, body[0], body[1], pos, body[3]):
			continue
		var to = Unstick.pull_free(world, body[0], body[1], pos, body[3], main.EDGE)
		if to == null:
			to = main.rescue_spot(rec["role"])
		print("[host] %s was wedged between things at %s, and pushing: moved out to %s" % [rec["name"], _short(pos), _short(to)])
		teleport_player(id, to)
		if id == 1:
			main.unstuck_note()
		else:
			s_unstuck.rpc_id(id)


# Our own keys are held and we're getting nowhere (player.pushing_now): said now and then while it lasts. It only
# makes the host look; the host decides.
func on_local_struggle() -> void:
	if is_host:
		if peers.has(1):
			peers[1]["struggle_at"] = now()
	elif main.in_online_round():
		c_struggle.rpc_id(1)


@rpc("any_peer", "call_remote", "unreliable")
func c_struggle() -> void:
	var id := _asks()
	if is_host and peers.has(id):
		peers[id]["struggle_at"] = now()


@rpc("authority", "call_remote", "reliable")
func s_unstuck() -> void:
	main.unstuck_note()


# Running and flying at once burns running stamina fast (rule fly_sprint, Dec 20), and the host keeps count of that too.
# It isn't told who is running, so it goes by how fast they fly: over each FS_WINDOW s flown from end to end, faster
# than FS_FAST x their flying speed counts as running. Anything else that carries people along (a dash, a bounce, a
# shove, a carousel, the host moving them) doesn't count, and there is FS_SLACK to spare for lag. False: that's
# more than anyone's stamina.
const FS_WINDOW := 1.0
const FS_FAST := 1.25   # (running is player.gd RUN_MULTIPLIER, 1.6)
const FS_SLACK := 80.0


func fly_sprint_ok(rec: Dictionary, pos: Vector3, flying: bool, t: float) -> bool:
	var walk := PropLib.speed(rec.get("form", "")) * GameRules.f("demon_speed") * TeamLean.allow_speed()
	var carried: bool = t < rec["grace_until"] or t < rec["moved_until"] or t < rec["dash_until"] or t < rec.get("bounce_until", 0.0) \
			or Rides.deck_speed(get_tree(), pos) > 0.0
	if not rec.has("fs_at"):
		rec["fs_at"] = t
		rec["fs_pos"] = pos
		rec["fs_walk"] = walk
		rec["fs_flown"] = flying and not carried
		return true
	rec["fs_flown"] = rec["fs_flown"] and flying and not carried
	rec["fs_walk"] = maxf(rec["fs_walk"], walk)
	var dt: float = t - rec["fs_at"]
	if dt < FS_WINDOW:
		return true
	var went: Vector3 = pos - rec["fs_pos"]
	var left: float = rec.get("fly_sprint", SPRINT_MAX_MIRROR)
	if rec["fs_flown"] and Vector2(went.x, went.z).length() / dt > float(rec["fs_walk"]) * FS_FAST:
		left -= SPRINT_DRAIN * GameRules.f("fly_sprint") * dt
	else:
		left = minf(left + SPRINT_REGEN * GameRules.f("demon_sprint") * TeamLean.allow("demon", "stamina") * dt, SPRINT_MAX_MIRROR)
	rec["fly_sprint"] = left
	rec.erase("fs_at")
	if left >= -FS_SLACK:
		return true
	rec["fly_sprint"] = 0.0
	return false


# Fly hacks. The host keeps its own copy of each demon's Hatred: flying longer
# than their Hatred allows gets them dropped to the ground. And anyone hanging in
# the air for a while without flying (or a dash / pull the host approved) too.
# `dt`: the time that really passed since their last report (at most a second), by the host's clock. (Dec 22: reports that
# came in bunches counted a thirtieth of a second each at least, more than had passed: an honest demon at the end of
# their Hatred was yanked out of the air. Never by the sender's own clock: one that stands still would fly for ever.)
func _check_flight(id: int, rec: Dictionary, pos: Vector3, flying: bool, dt: float, t: float) -> void:
	if flying and t > float(rec.get("mired_at", INF)) + MIRED_AFTER and SlowGround.chained(rec["role"], pos):
		flying = false   # (Righteous Chains: nobody flies off out of them)
	if rec["role"] == "demon":
		var regen := HATRED_REGEN * GameRules.f("hatred_regen") * (PowerUps.surge_mult() if now() < rec.get("fast_hatred_until", 0.0) else 1.0)
		regen *= TeamLean.allow("demon", "hatred")   # (team ahead: Simmering Hatred)
		# (it fills up while nothing comes from them as well, unless they fly)
		var filled := dt if flying or rec.get("flew", false) else maxf(dt, clampf(t - float(rec.get("flight_at", t)), 0.0, QUIET))
		rec["flew"] = flying
		rec["flight_at"] = t
		rec["hatred"] = clampf(rec["hatred"] + regen * filled - (HATRED_FLY_DRAIN * GameRules.f("fly_drain") * dt if flying else 0.0), -50.0, 100.0)
		if flying and rec["hatred"] < -15.0:
			rec["hatred"] = 0.0
			_note_cheat(id, "flying without enough Hatred")
			_drop_to_ground(id, rec, pos)
			return
		if not fly_sprint_ok(rec, pos, flying, t):
			_note_cheat(id, "running and flying without the stamina for it")
			_drop_to_ground(id, rec, pos)
			return
	if main.near_pad(pos) or _near_vent(rec, pos):
		rec["bounce_until"] = t + 6.0   # a bounce: up to ~5 s in the air is fine
		_throws_up(rec, _pad_top(pos, pos, 0.0, 0.0, _vents_take(rec)), 2.0)
	# (in water one wades in, holding Jump keeps them up: by the map's own water where the host has them, between its bed and
	# its surface. Nothing they say of it counts, and over the water they are in the air like anybody)
	# (_held_up every time, not only before an alarm: somebody who stood on the edge of something, their middle past it, and then
	# jumped, was still counted as in the air from before they landed there. Dec 25, Day Care)
	var held: bool = flying or _host_stalled() or t < float(rec.get("flung_until", 0.0)) or float(rec.get("ride_at", -1.0)) >= 0.0 or rec.get("aboard", false)
	var stands := not held and _stands(rec, pos)
	var hop := _hop_top(rec, pos, stands, t)
	if held or stands:
		_landed(rec)
		rec["maybe_landed"] = false
		_jump_from(rec, pos.y + DeepWater.depth_at(get_tree(), pos))   # (as high as a jump from here gets them: leap_drop. Out of water: as from its surface)
		rec["high_ok"] = maxf(rec["high_ok"], hop)
		return
	if t < float(rec.get("raised_until", 0.0)):
		rec["high_ok"] = maxf(rec["high_ok"], rec["raised"])   # (off the ground: thrown up by now)
	if t < rec["grace_until"] or t < rec.get("bounce_until", 0.0) or t < rec.get("hover_until", 0.0):
		_landed(rec)
		return
	rec["air_time"] = maxf(float(rec["air_time"]) + hung_for(rec, pos.y, dt), 0.0)
	# (words missing, and something close by below: they may have come down on it and be off again. Once, till we see them stand)
	if dt > LOST and not rec.get("maybe_landed", false) and rec["air_time"] > 1.0 and (_has_ground_below(pos, remotes.get(rec["eid"])) or _held_up(remotes.get(rec["eid"]), 2.5, pos)):
		rec["maybe_landed"] = true
		_landed(rec)
	if rec["air_time"] > float_limit(rec):
		_landed(rec)
		# (standing a little IN what is under them, a low step or a rug's block, the rays above start inside it and find nothing)
		if _on_something(rec, pos) or not main._ray(pos + Vector3.UP * 0.5, pos + Vector3.DOWN * 0.05, [remotes.get(rec["eid"])], 1 | _feels).is_empty():
			_jump_from(rec, pos.y)
			return
		var same: bool = pos.distance_to(rec.get("float_at", Vector3.INF)) < 0.5   # (whatever holds them up on their own screen: that is one time)
		rec["float_at"] = pos
		_note_cheat(id, "floating without flying (at %s, %.1f m up)" % [_short(pos), pos.y - main.ground_below(pos).y], not same)
		_drop_to_ground(id, rec, pos)


# A ball comes up again after a fall (Dec 29: bounce.gd), by its own share of how far it came down, and no higher: off a tall roof that is more than a jump.
# How high up may they be next, having come down here? (-INF: they aren't one, or didn't.) `rec["hop"]`: the highest they were since they last left the
# ground (only as far as they may have been: what is let pass over that isn't for the next bounce to grow from), the lowest they were since they came
# down, and since when that is (0: they aren't down).
const HOP_FOR := 1.0         # s after a touch that it still counts: by then the ball is off again, or rolls (first guess)
const HOP_SPARE := 0.3       # m: between two reports they may have been a little higher (first guess)

func _hop_top(rec: Dictionary, pos: Vector3, stands: bool, t: float) -> float:
	var hop: Dictionary = rec.get_or_add("hop", {"top": pos.y, "at": pos.y, "down": 0.0})
	if not stands:
		if hop["down"] > 0.0:
			hop["top"] = hop["at"]
			hop["down"] = 0.0
		var more: float = rec.get("gap_up", 0.0)   # (higher than we know of, after a silence: _too_high)
		hop["top"] = maxf(hop["top"], minf(pos.y, float(rec.get("high_ok", INF)) - 0.5 + HOP_SPARE + (more + HAND_OVER if more > 0.0 else 0.0)))
		return -INF
	if hop["down"] <= 0.0:
		hop["down"] = t
		hop["at"] = pos.y
	hop["at"] = minf(hop["at"], pos.y)
	var form: String = rec.get("form", "")
	if t - float(hop["down"]) > HOP_FOR or not Bounce.bounces(form):
		return -INF
	return float(hop["at"]) + Bounce.height(form, float(hop["top"]) + HOP_SPARE - float(hop["at"])) + 0.5


# On the ground, or on their way with an excuse: the time in the air starts from nothing.
static func _landed(rec: Dictionary) -> void:
	rec["air_time"] = 0.0
	for k in ["air_low", "air_fell", "air_stall"]:
		rec.erase(k)


# How much of the `dt` s since their last report, now at height `y`, was hanging in the air. Less for coming down: only what
# is lower than they have been since they took off, so bobbing up and down holds nobody up. And their own game may stand
# still for a moment while they are in mid-air: by the host's clock they hang there meanwhile. That much is let go in
# gaps between two reports, up to STALL_SPARE until they land. (All first guesses.)
const FALLING := 5.0       # m/s: coming down as fast as this isn't floating at all
const STALL_GAP := 0.25    # s between two reports that the network alone may make
const STALL_SPARE := 1.0   # s

static func hung_for(rec: Dictionary, y: float, dt: float) -> float:
	var let_go: float = rec.get("air_stall", 0.0)
	var stall := minf(maxf(dt - STALL_GAP, 0.0), STALL_SPARE - let_go)
	rec["air_stall"] = let_go + stall
	var low: float = rec.get("air_low", y)
	var fell := maxf(low - y, 0.0)
	if fell > 0.0:
		rec["air_fell"] = true
	rec["air_low"] = minf(low, y) if rec.get("air_fell", false) else y   # (still on their way up: from the top)
	return dt - stall - fell / FALLING


# Is their own shape held up by something within the next `down` m (2.5: what counts as ground at most)? Standing on a thin wall, or a
# wide prop on a roof's edge, all five rays above go past what they stand on. (A wall beside them, or a ceiling, holds nobody up.)
# `at`: where they stand (else: where the host shows them just now, which is a moment behind).
# (Dec 29: the engine first frees a body of whatever is in it, and looks below from there. Everybody else, and all that is loose, is on the
# host's screen where it was a moment ago, so somebody next to them may well be 10 cm in them there: on a thin wall or a rail that was a step
# off the edge, and they were said to float. Whoever is in them is left out then, and the very same thing asked again.)
static func _held_up(body, down := 2.5, at := Vector3.INF) -> bool:
	if not is_instance_valid(body) or not body.is_inside_tree():
		return false
	var q := PhysicsTestMotionParameters3D.new()
	q.from = Transform3D(body.global_basis, at if at.is_finite() else body.global_position)
	q.motion = Vector3.DOWN * down
	q.margin = 0.01
	q.recovery_as_collision = true
	q.max_collisions = 6
	if _comes_down_on(body, q):
		return true
	q.exclude_bodies = _loose_in(body, q.from)
	return not q.exclude_bodies.is_empty() and _comes_down_on(body, q)


static func _comes_down_on(body, q: PhysicsTestMotionParameters3D) -> bool:
	var hit := PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(body.get_rid(), q, hit):
		return false
	# (between a wall and something loose that is in them, the engine may free them by lifting them right on top of it: that one is beside them, not under them)
	var lifted := hit.get_travel().y > LIFTED
	for i in hit.get_collision_count():
		if hit.get_collision_normal(i).y > 0.3 and not (lifted and _is_loose(hit.get_collider(i))):
			return true
	return false


const LIFTED := 0.35         # m: what they do stand on is never this much higher on the host's screen (first guess)

static func _is_loose(o: Object) -> bool:
	return o is RemotePlayer or o is CharacterBody3D or o is Node and (o as Node).is_in_group("prop")


# The people and the loose things that are in `body`, were it at `at`.
static func _loose_in(body: PhysicsBody3D, at: Transform3D) -> Array[RID]:
	var out: Array[RID] = []
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = body.collision_mask
	q.exclude = [body.get_rid()]
	for owner_id in body.get_shape_owners():
		if body.is_shape_owner_disabled(owner_id):
			continue
		q.transform = at * body.shape_owner_get_transform(owner_id)
		for i in body.shape_owner_get_shape_count(owner_id):
			q.shape = body.shape_owner_get_shape(owner_id, i)
			for hit: Dictionary in body.get_world_3d().direct_space_state.intersect_shape(q, 16):
				if _is_loose(hit["collider"]):
					out.append(hit["rid"])
	return out


# What pulls everyone down (m/s2) as they rise, by the rules (`standard`: by the standard ones).
func _gravity(standard := false) -> float:
	return main.player.gravity * main.player.tuning["gravity_scale"] * (1.0 if standard else GameRules.f("gravity"))


# The fastest they can leave the ground (or let go of Fly) going up, m/s: player.gd.
func highest_launch(rec: Dictionary, standard := false) -> float:
	var angel: bool = rec["role"] == "angel"
	var skills: Array = rec["loadout"].get(rec["role"], [])
	var rule := 1.0 if standard else sqrt(GameRules.f("angel_jump" if angel else "demon_jump"))
	var up: float = main.player.tuning["jump_velocity"] * rule
	if angel and "leap" in skills:
		up = Skills.LEAPER_JUMP * rule * (1.0 if standard else sqrt(GameRules.f("leap_jump")))
	if angel and "hover" in skills:   # (may well get here before the word that they used it)
		up = maxf(up, Skills.hover_launch(_gravity(standard)))
	if not angel and "fly" in skills:
		up = maxf(up, main.player.FLY_MAX_RISE * (1.0 if standard else GameRules.f("fly_rise")))
	return up


# How long they may be off the ground without flying: FLOAT_LIMIT by the standard rules. Where the rules make jumps higher
# or gravity weaker, longer by as much as their highest jump takes longer, and a fall after it. (Dec 22: with gravity
# at x0.4 a Leap of Faith is 3.9 s of honest jumping, and counted as floating.)
const FALL_SPARE := 1.35   # s of FLOAT_LIMIT that are for a fall: what a standard Leap of Faith leaves of it

func float_limit(rec: Dictionary) -> float:
	var there_and_back := 1.0 + 1.0 / sqrt(float(main.player.tuning["fall_multiplier"]))
	var longer := (highest_launch(rec) / _gravity() - highest_launch(rec, true) / _gravity(true)) * there_and_back
	return FLOAT_LIMIT + maxf(longer, 0.0) + FALL_SPARE * maxf(1.0 / sqrt(GameRules.f("gravity")) - 1.0, 0.0)


# Ground anywhere under the player's footprint (not just the center, so standing
# on the very edge of a roof still counts), in the next `down` m.
func _has_ground_below(pos: Vector3, body, down := 2.5) -> bool:
	for offset in [Vector3.ZERO, Vector3(0.45, 0, 0), Vector3(-0.45, 0, 0), Vector3(0, 0, 0.45), Vector3(0, 0, -0.45)]:
		var from: Vector3 = pos + offset + Vector3.UP * 0.2
		if not main._ray(from, from + Vector3.DOWN * (down + 0.2), [body], 1 | _feels).is_empty():
			return true
	return false


func _drop_to_ground(id: int, rec: Dictionary, pos: Vector3) -> void:
	var ground: Vector3 = main.ground_below(pos + Vector3.DOWN * 0.5, [], CloudStep.feels(rec["role"]))
	_place(rec, ground + Vector3.UP * 0.1)
	s_correct.rpc_id(id, rec["pos"])


@rpc("authority", "call_remote", "reliable")
func s_correct(pos: Vector3) -> void:
	main.online_correct(pos)


func _short(v: Vector3) -> String:
	return "(%.1f, %.1f, %.1f)" % [v.x, v.y, v.z]


func _note_cheat(id: int, what: String, counts := true) -> void:
	var line := "%s: %s" % [peers[id]["name"], what]
	cheat_log.append(line)
	var refused: Array = peers[id].get_or_add("refused", [])
	refused.append("[%s] %s" % [Time.get_time_string_from_system(), what])
	if refused.size() > 100:
		refused.pop_front()
	if counts:
		_strike(id)
	if cheat_log.size() > 1000:
		cheat_log.pop_front()
	print("[host] blocked " + line)


# ---------------- throws, hits, catches ----------------

# Our own throw just left our hand.
func on_local_launched(origin: Vector3, velocity: Vector3, kind: String, gravity: float, seq: int) -> void:
	if not main.in_online_round():
		return
	if is_host:
		for id in _client_ids():
			s_projectile.rpc_id(id, origin, velocity, kind, gravity, my_eid)
	else:
		c_throw.rpc_id(1, origin, velocity, kind, gravity, seq)


@rpc("any_peer", "call_remote", "reliable")
func c_throw(origin: Vector3, velocity: Vector3, kind: String, gravity: float, seq: int) -> void:
	if not is_host:
		return
	var id := _asks()
	if not peers.has(id):
		return
	var rec: Dictionary = peers[id]
	var fake := _throws_as_angel(rec, now())   # (a demon in an angel's skin)
	if not rec["in_round"] or rec["role"] != "angel" and not fake or phase != "hunting":
		return
	if not origin.is_finite() or not velocity.is_finite() or not is_finite(gravity):
		return
	var drop := 4.0 * GameRules.f("throw_drop")
	if not Blessings.KINDS.has(kind) or velocity.length() > 85.0 * maxf(1.0, GameRules.f("throw_speed")) 			or gravity < minf(3.9, drop - 0.1) or gravity > maxf(16.1, drop + 0.1):
		return
	if not _origin_ok(rec, origin):
		_note_cheat(id, "throwing from somewhere they aren't", _not_told(rec, now()) < WALL_BLIND)
		return
	# (A throw starts at their hand. One that says it started past a wall starts at their head instead, and hits the wall. An
	# honest one can poke through a thin wall they hug, so it's nobody's cheat.)
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var height := ThrowStart.tall(remotes[rec["eid"]]) if remotes.has(rec["eid"]) else 1.6
	var head := ThrowStart.at(space, rec["pos"], height, 1.3)   # (under a low roof: under it)
	if not ThrowStart.open(space, head, origin):
		var by := [Vector3(origin.x, head.y, head.z), Vector3(head.x, head.y, origin.z)]   # (what we know of where they are is a moment old: round a corner is fine)
		if not by.any(func(c): return ThrowStart.open(space, head, c) and ThrowStart.open(space, c, origin)):
			origin = head
	# Mirror the blessing stamina so a hacked client can't throw endlessly.
	# (A little slack for network timing.)
	var t := now()
	if not throw_stamina_ok(rec, t) and not (_host_stalled() and t >= rec.get("exhausted_until", 0.0)):
		_note_cheat(id, "throwing while exhausted" if t < rec.get("exhausted_until", 0.0) else "throwing faster than stamina allows")
		return
	if not fake:
		rec["throws"] += 1
		# Remember the throw: it can hurt a demon once, either by the host's own copy
		# hitting, or by the thrower's claim that it hit on their screen (checked below).
		var throws: Dictionary = rec.get("throw_log", {})
		for old_seq in throws.keys():
			if t - throws[old_seq]["t"] > 4.0:
				throws.erase(old_seq)
		throws[seq] = {"origin": origin, "vel": velocity, "g": gravity, "t": t, "used": false}
		rec["throw_log"] = throws
	var p := Projectile.new()
	if fake:
		p.damage = 0
	p.color = Blessings.color(kind)
	p.kind = kind
	p.shooter = remotes.get(rec["eid"])
	p.gravity = gravity
	p.gate = func(): return _use_throw(id, seq)
	main.add_child(p)
	p.global_position = origin
	p.velocity = velocity
	if remotes.has(rec["eid"]):
		remotes[rec["eid"]].throws()
	for other in _client_ids():
		if other != id:
			s_projectile.rpc_id(other, origin, velocity, kind, gravity, rec["eid"])


# The host's copy of an angel's blessing stamina: may a throw go now? If so it's paid for. Refused outright while
# the Hatred Neutralizer has them exhausted (Dec 14). (Its own function so test_skills can check it offline.)
func throw_stamina_ok(rec: Dictionary, t: float) -> bool:
	if t < rec.get("exhausted_until", 0.0):
		return false
	throw_stamina(rec, t)
	var cost := THROW_COST * GameRules.f("throw_cost") * (QUICK_COST if t < rec.get("quick_throw_until", 0.0) else 1.0)
	if rec["stamina"] < -cost:
		return false
	rec["stamina"] -= cost
	return true


# What it has come to by now.
func throw_stamina(rec: Dictionary, t: float) -> float:
	var regen := THROW_REGEN * (6.0 if t < rec.get("quick_throw_until", 0.0) else 1.0) * GameRules.f("throw_regen")
	regen *= TeamLean.allow("angel", "blessing")   # (team ahead: Steady Grace)
	# (stamina_time can be ahead of now: exhaustion holds the stamina at 0 until it ends)
	# (Liquid Fire: the part of that time they were scalded counts for less)
	var dt := maxf(t - rec["stamina_time"], 0.0)
	var slow := clampf(rec.get("scalded_until", 0.0) - rec["stamina_time"], 0.0, dt)
	rec["stamina"] = minf(rec["stamina"] + regen * (dt - slow * (1.0 - Skills.scald_regen())), THROW_STAMINA_MAX)
	rec["stamina_time"] = maxf(t, rec["stamina_time"])
	return rec["stamina"]


# The Hatred Neutralizer's cost, in the host's mirror: no stamina and no throws until it wears off. The angel's own game
# started its exhaustion before the skill got here, so the host's ends a little early (NEUTRALIZE_HOST_SLACK).
func exhaust(rec: Dictionary, t: float) -> void:
	var e := Skills.exhaust_time()
	if e <= 0.0:
		return
	var until := t + maxf(e - Skills.NEUTRALIZE_HOST_SLACK, 0.0)
	rec["exhausted_until"] = maxf(rec.get("exhausted_until", 0.0), until)
	rec["stamina"] = 0.0
	rec["stamina_time"] = until


func _use_throw(id: int, seq: int) -> bool:
	if not peers.has(id):
		return false
	var entry = peers[id].get("throw_log", {}).get(seq)
	if entry == null or entry["used"]:
		return false
	entry["used"] = true
	return true


@rpc("authority", "call_remote", "reliable")
func s_projectile(origin: Vector3, velocity: Vector3, kind: String, gravity: float, by := 0) -> void:
	var p := Projectile.new()
	p.color = Blessings.color(kind)
	p.kind = kind
	p.visual_only = true
	p.gravity = gravity
	main.add_child(p)
	p.global_position = origin
	p.velocity = velocity
	if remotes.has(by):
		remotes[by].throws()


# ---- "My throw hit them on my screen" ----
# Everyone sees other players a moment in the past (network delay plus smoothing),
# so a throw that clearly hit on the thrower's screen can miss where the host has
# them now. The thrower says which throw hit whom and where; the host believes it
# only if all of this checks out:
#   - it's a real, recent throw of theirs that hasn't hurt anyone yet,
#   - the hit point lies on that throw's flight path, with no wall in between,
#   - the demon really was at that spot within the last moment.
func claim_hit(seq: int, eid: int, point: Vector3) -> void:
	c_hit_claim.rpc_id(1, seq, eid, point)


@rpc("any_peer", "call_remote", "reliable")
func c_hit_claim(seq: int, eid: int, point: Vector3) -> void:
	if not is_host or phase != "hunting":
		return
	var id := _asks()
	if not peers.has(id) or not point.is_finite():
		return
	var rec: Dictionary = peers[id]
	if _too_often(rec, "claims", CLAIMS_A_SECOND):
		return
	if rec["role"] != "angel":
		return
	var entry = rec.get("throw_log", {}).get(seq)
	var target := _peer_for_eid(eid)
	if target != 0 and peers[target]["role"] == "angel":
		return   # (one angel hit another, or so they say: as every game does, see projectile.gd. Nothing comes of it)
	var why := ""
	var t_fly := -1.0
	if entry == null:
		why = "no such throw"
	elif entry["used"]:
		why = "that throw already hit"
	elif _minion_owner(eid) != 0:
		# A minion: same path and wall checks, and it must have been near there.
		t_fly = _time_on_path(entry, point)
		var mpos: Vector3 = minions[_minion_owner(eid)]["pos"]
		if t_fly < 0.0 or not _path_clear(entry, t_fly, id, 0) or Vector2(point.x - mpos.x, point.z - mpos.z).length() > 3.0:
			why = "missed the minion"
		else:
			entry["used"] = true
			if minion_hit(_minion_owner(eid), null, Projectile.blessing_damage()):
				rec["hits"] += 1
				s_hit_confirm.rpc_id(id)
			return
	elif target == 0 or target == id or peers[target]["role"] != "demon":
		why = "not a demon"
	else:
		t_fly = _time_on_path(entry, point)
	if why != "":
		pass
	elif t_fly < 0.0:
		why = "not on that throw's path"
	elif not _path_clear(entry, t_fly, id, target):
		why = "through a wall"
	elif not _was_near(target, point, entry["t"] + t_fly):
		why = "the demon wasn't there"
	if why != "":
		print("[host] refused %s's hit claim: %s" % [rec["name"], why])
		return
	entry["used"] = true
	print("[host] %s's hit claim on %s accepted" % [rec["name"], peers[target]["name"]])
	if damage_player(target, Projectile.blessing_damage(), id):
		rec["hits"] += 1
		s_hit_confirm.rpc_id(id)


# Has this player sent more than `most` of something within a second? What is over is let go by and nothing more: a line
# that stood still hands over what it held all at once.
const CLAIMS_A_SECOND := 20

func _too_often(rec: Dictionary, what: String, most: int) -> bool:
	var t := now()
	var w: Array = rec.get(what, [t, 0])
	if t - float(w[0]) >= 1.0:
		w = [t, 0]
	w[1] += 1
	rec[what] = w
	return w[1] > most


# When the throw passes within 0.6 m of the point (seconds after the throw), or -1.
func _time_on_path(entry: Dictionary, point: Vector3) -> float:
	var g := Vector3(0, -entry["g"], 0)
	var best := INF
	var best_t := -1.0
	var tt := 0.0
	while tt <= Projectile.LIFETIME:
		var p: Vector3 = entry["origin"] + entry["vel"] * tt + 0.5 * g * tt * tt
		var d := p.distance_to(point)
		if d < best:
			best = d
			best_t = tt
		tt += 0.005
	return best_t if best <= 0.6 else -1.0


# No wall, building or plain prop between the throw and the hit (players don't count. Nor does an alarm cherub, Dec 26: it
# drifts, and gets knocked about, so on the thrower's screen it is never quite where it is on ours: honest hits past one were
# refused as "through a wall").
func _path_clear(entry: Dictionary, t_hit: float, thrower: int, target: int) -> bool:
	var g := Vector3(0, -entry["g"], 0)
	var skip := []
	for pid in peers:
		var node = main.player if pid == 1 else remotes.get(peers[pid]["eid"])
		if node is CollisionObject3D:
			skip.append(node)
	skip.append_array(main.cherubs.values())
	var steps := maxi(int(t_hit / 0.02), 1)
	var prev: Vector3 = entry["origin"]
	for i in range(1, steps + 1):
		var tt := t_hit * i / steps - 0.03 * float(i == steps)
		var p: Vector3 = entry["origin"] + entry["vel"] * tt + 0.5 * g * tt * tt
		var hit: Dictionary = main._ray(prev, p, skip)
		while not hit.is_empty() and DoorLeaf.just_shut(hit["collider"]):   # (it was still swinging where they threw)
			skip.append(hit["collider"])
			hit = main._ray(prev, p, skip)
		if not hit.is_empty():
			return false
		prev = p
	return true


# Was that demon's body at this point at about that time? Generous with time
# (lag + smoothing), strict with distance.
func _was_near(id: int, point: Vector3, when: float) -> bool:
	var form: String = peers[id]["form"]
	var reach := 1.0 if form == "" else 1.4
	for h in peers[id].get("hist", []):
		if h[0] < when - 1.0 or h[0] > when + 0.3:
			continue
		var pos: Vector3 = h[1]
		var flat := Vector2(point.x - pos.x, point.z - pos.z).length()
		if flat <= reach and point.y > pos.y - 0.4 and point.y < pos.y + 2.6:
			return true
	return false


# Host: remember where everyone was over the last couple of seconds.
func _record_history(id: int, pos: Vector3, yaw: float) -> void:
	_note_way(peers[id], pos, yaw)


func _note_way(rec: Dictionary, pos: Vector3, yaw := 0.0) -> void:   # (a decoy's too: prop_riding.gd)
	var t := now()
	var hist: Array = rec.get("hist", [])
	hist.append([t, pos, yaw])
	while not hist.is_empty() and t - hist[0][0] > 2.5:
		hist.pop_front()
	rec["hist"] = hist


func _peer_for_eid(eid: int) -> int:
	for id in peers:
		if peers[id]["eid"] == eid and peers[id]["in_round"]:
			return id
	return 0


# A host projectile hit a joined player (or a minion).
func on_remote_hit(remote, damage: int, by: Node = null) -> bool:
	var owner := _minion_owner(remote.eid)
	if owner != 0:
		return minion_hit(owner, by, damage)
	return damage_player(_peer_for_eid(remote.eid), damage, peer_of(by))


# ---------------- Minions ----------------
# The demon who made it runs it and sends us where it is; we show it to everyone
# else exactly like a player (random id, no name, role demon, in the roster).

var minions := {}   # owner's peer id -> {eid, pos, yaw, form, hp, until, last_time}


func _minion_owner(eid: int) -> int:
	for owner in minions:
		if minions[owner]["eid"] == eid:
			return owner
	return 0


# (`faces`: which way it does, flat; none: as we last heard its owner does.)
func minion_spawned(owner: int, point: Vector3, form_index: int, faces := Vector3.ZERO) -> void:
	if not peers.has(owner):
		return
	if minions.has(owner):
		_minion_gone(owner, true)
	var rec: Dictionary = peers[owner]
	if point.distance_to(rec["pos"]) > Skills.MINION_RANGE + 5.0 or not _in_bounds(point):
		if owner != 1:
			s_minion_gone.rpc_id(owner)   # too far away: no minion
		return
	# A copy of their own body, or (disguised) a kind of prop that's really on this map.
	var types: Array = PropLib.type_names()
	var form := ""
	if form_index >= 0 and form_index < types.size() and main.map_has_prop_type(types[form_index]):
		form = types[form_index]
	var yaw: float = rec["yaw"] if Vector2(faces.x, faces.z).length() < 0.01 else atan2(-faces.x, -faces.z)
	# Where its owner's game has found room for it, if there is, or as near there as we find some.
	var pos: Vector3 = main.player.minion.global_position if owner == 1 and is_instance_valid(main.player.minion) else point
	if owner != 1 and not main.minion_fits(point, form, yaw):
		pos = main.minion_spot(rec["pos"], point, types.find(form), yaw)
		if pos == Vector3.INF:
			s_minion_gone.rpc_id(owner)
			return
	var m := {"pos": pos, "yaw": yaw,
		"form": form, "role": "demon", "ride_at": -1.0, "hp": PropLib.max_hp(rec["form"]) * Skills.minion_health(), "until": now() + Skills.minion_lifetime(), "last_time": now(),
		"pushed": 0.0, "pushed_until": 0.0}
	_new_body(m)
	minions[owner] = m
	_send_looks()   # (the minion dresses like its owner)
	if owner != 1:
		var r := _get_or_make_remote(m["eid"])
		r.net = self
		r.game = self
		r.snap = true
		r.apply_state(m["pos"], m["yaw"], m["form"], "demon")
	_send_rosters()
	print("[host] %s sent out a minion" % rec["name"])


@rpc("any_peer", "call_remote", "unreliable_ordered")
func c_minion_state(pos: Vector3, yaw: float, at := -1.0, ride_at := -1.0, pose := Transform3D.IDENTITY) -> void:
	if not is_host:
		return
	var id := _asks()
	if not minions.has(id) or not pos.is_finite() or not is_finite(yaw):
		return
	var m: Dictionary = minions[id]
	var t := now()
	var flat := Vector2(pos.x - m["pos"].x, pos.z - m["pos"].z).length()
	# Same speed limit as the form it copies (it's not allowed to be a cheat-mobile), and what a belt or the wheel does there.
	var fast := maxf(1.0, GameRules.f("demon_speed")) * TeamLean.allow_speed()   # (as for whoever sent it out)
	var room := room_left(m, t, PropLib.speed(m["form"]) * fast * 1.6 + Rides.path_speed(get_tree(), pos), 1.0)
	var pushed: float = m.get("pushed", 0.0) if t < float(m.get("pushed_until", 0.0)) else 0.0
	if flat > room + pushed or not _in_bounds(pos, m["form"]):
		return
	m["room"] -= minf(flat, room)
	m["pushed"] = pushed - maxf(flat - room, 0.0)
	m["ride_at"] = _ride_moment(ride_at, pos)
	m["pose"] = _clean_pose(pose, m["form"])
	m["last_time"] = t
	m["pos"] = pos
	_note_way(m, pos, yaw)
	m["yaw"] = yaw
	m["at"] = body_time(m, at, t)
	if remotes.has(m["eid"]):
		remotes[m["eid"]].apply_state(pos, yaw, m["form"], "demon", m["at"], m["ride_at"])
		remotes[m["eid"]].set_pose(m["pose"])


# An angel hit a minion: same hit marker and sound as hitting a real demon, and
# it has the same health a real demon in that form would. Nobody is actually hurt.
func minion_hit(owner: int, _by: Node, damage: int) -> bool:
	if not minions.has(owner) or phase != "hunting":
		return false
	var m: Dictionary = minions[owner]
	m["hp"] -= roundi(damage * GameRules.f("damage"))
	grant_hatred(owner, Skills.NAUGHTY_MINION_HIT, "your minion fooled an angel")
	print("[host] a minion was hit")
	if m["hp"] <= 0:
		_minion_gone(owner, true)
	return true


func _minion_gone(owner: int, popped: bool) -> void:
	if not minions.has(owner):
		return
	var m: Dictionary = minions[owner]
	minions.erase(owner)
	if popped:
		main.broadcast_fx("minion_pop", [m["pos"]])
	_remove_remote(m["eid"])
	for id in _client_ids():
		s_remove.rpc_id(id, m["eid"])
	if owner == 1:
		if is_instance_valid(main.player.minion):
			main.player.minion.queue_free()
	elif peers.has(owner):
		s_minion_gone.rpc_id(owner)
	_send_rosters()
	print("[host] a minion popped")


@rpc("authority", "call_remote", "reliable")
func s_minion_gone() -> void:
	if is_instance_valid(main.player.minion):
		main.player.minion.queue_free()


# Which player a body belongs to (0 if none): our own player is the host (1).
func peer_of(node) -> int:
	if node == null or not is_instance_valid(node):
		return 0
	if node == main.player:
		return 1
	if node is RemotePlayer:
		return _peer_for_eid(node.eid)
	return 0


func on_remote_confirm(remote) -> void:
	var id := _peer_for_eid(remote.eid)
	if id != 0:
		peers[id]["hits"] += 1
		s_hit_confirm.rpc_id(id)


@rpc("authority", "call_remote", "reliable")
func s_hit_confirm() -> void:
	main.player.confirm_hit()


func damage_player(id: int, damage: int, by := 0) -> bool:
	if not is_host or not peers.has(id) or phase != "hunting":
		return false
	var rec: Dictionary = peers[id]
	if rec["role"] != "demon" or not rec["in_round"]:
		return false
	if by != 0:
		rec["last_hit_by"] = by
	main.powerups.angels_made_progress()
	# Health is kept as a fraction, so switching forms keeps your percentage:
	# the same hit hurts a stack of books (50 hp) more than a hay bale (150 hp).
	rec["hp"] -= float(damage) * GameRules.f("damage") / GameRules.f("demon_health") / PropLib.max_hp(rec["form"])
	var left := maxf(rec["hp"], 0.0)
	if id == 1:
		main.online_you_hit(left)
	else:
		s_you_hit.rpc_id(id, left)
	if rec["hp"] <= 0.0:
		_catch(id)
	return true


@rpc("authority", "call_remote", "reliable")
func s_you_hit(health_fraction: float) -> void:
	main.online_you_hit(clampf(health_fraction, 0.0, PowerUps.MAX_HEALTH))


# Mobification: a caught demon is redeemed and joins the angels.
func _catch(id: int, how := "") -> void:
	var rec: Dictionary = peers[id]
	var where: Vector3 = rec["pos"]
	main.powerups.demon_caught(where)   # every saved soul drops an angel power-up
	_minion_gone(id, true)   # a caught demon's minion goes with them
	_reset_round_mirrors(rec)
	rec["role"] = "angel"
	rec["redeemed"] = true
	rec["form"] = ""
	rec["health"] = DEMON_HEALTH
	rec["stamina"] = THROW_STAMINA_MAX
	rec["stamina_time"] = now()
	_place(rec, _free_start(id))
	var by: int = rec.get("last_hit_by", 0)
	_xp_caught(by, id)   # (unlocks)
	var by_name: String = peers[by]["name"] if peers.has(by) else ""
	rec["last_hit_by"] = 0
	print("[host] %s was caught" % rec["name"])
	# Names first: the redeemed player must lose their old teammates' names
	# before they're told they switched sides (and angels learn theirs).
	_send_rosters()
	if id == 1:
		main.online_you_were_caught(rec["pos"], by_name)
	else:
		s_you_were_caught.rpc_id(id, rec["pos"], by_name)
	_show_team_powerups(id)   # (their old team's power-ups vanish on their side)
	# Everyone hears about it: "Ava exorcised Ben!"
	var news := ("%s exorcised %s!" % [by_name, rec["name"]]) if by_name != "" else ("%s was exorcised!" % rec["name"])
	if how != "":
		news = how
	print("[host] " + news)
	main.announce(news)
	for other in _client_ids():
		s_announce.rpc_id(other, news)
	if remotes.has(rec["eid"]):
		remotes[rec["eid"]].show_again()   # (caught while invisible: the new angel isn't hidden any more)
		remotes[rec["eid"]].apply_state(rec["pos"], rec["yaw"], "", "angel")
	_broadcast_count()   # count first, so "N left" messages are up to date
	# Down to the last demon (and there were more to begin with): everyone hears who.
	if _demons_left() == 1 and _start_demons > 1:
		for pid in peers:
			if peers[pid]["in_round"] and peers[pid]["role"] == "demon":
				var last := "%s is the LAST demon standing!" % peers[pid]["name"]
				print("[host] " + last)
				main.announce(last)
				for other in _client_ids():
					s_announce.rpc_id(other, last)
	main.online_caught_fx(where)
	for other in _client_ids():
		s_caught_fx.rpc_id(other, where)
	_check_round_over()


@rpc("authority", "call_remote", "reliable")
func s_you_were_caught(pos: Vector3, by_name: String) -> void:
	main.online_you_were_caught(pos, by_name.substr(0, 16))


@rpc("authority", "call_remote", "reliable")
func s_announce(text: String) -> void:
	main.announce(Moderation.clean_text(text, 80))


@rpc("authority", "call_remote", "reliable")
func s_caught_fx(pos: Vector3) -> void:
	main.online_caught_fx(pos)


# ---------------- taunts ----------------

func on_local_taunt(taunt_name: String) -> void:
	if not main.in_online_round():
		return
	if is_host:
		peers[1]["last_taunt"] = now()
		_taunt_bonus(1)
		for id in _client_ids():
			s_taunt.rpc_id(id, my_eid, taunt_name)
	else:
		c_taunt.rpc_id(1, taunt_name)


# ---- Hatred for naughtiness ----

func grant_hatred(id: int, amount: float, reason: String) -> void:
	if not peers.has(id) or peers[id]["role"] != "demon" or not peers[id]["in_round"]:
		return
	peers[id]["hatred"] = minf(peers[id]["hatred"] + amount, HATRED_MAX_MIRROR)   # keep the mirror in step
	print("[host] %s +%d Hatred: %s" % [peers[id]["name"], int(amount), reason])
	if id == 1:
		main.player.add_hatred(amount, reason)
	else:
		s_hatred_bonus.rpc_id(id, amount, reason)


@rpc("authority", "call_remote", "reliable")
func s_hatred_bonus(amount: float, reason: String) -> void:
	main.player.add_hatred(clampf(amount, 0.0, 50.0), reason.substr(0, 60))


# Taunting with an angel close by is naughty (a little Hatred, at most every 6 s).
func _taunt_bonus(id: int) -> void:
	var rec: Dictionary = peers[id]
	if rec["role"] != "demon" or phase != "hunting" or now() - rec.get("taunt_bonus_at", -100.0) < 6.0:
		return
	for other in peers:
		if peers[other]["in_round"] and peers[other]["role"] == "angel" \
				and peers[other]["pos"].distance_to(rec["pos"]) <= Skills.NAUGHTY_TAUNT_RANGE:
			rec["taunt_bonus_at"] = now()
			grant_hatred(id, Skills.NAUGHTY_TAUNT, "taunting right under an angel's nose")
			return


# ---- Power-ups ----

func team_entries() -> Array:
	var out := []
	for id in peers:
		var rec: Dictionary = peers[id]
		if not rec["in_round"]:
			continue
		if id == 1:
			out.append([1, main.player, rec["role"]])
		elif remotes.has(rec["eid"]):
			out.append([id, remotes[rec["eid"]], rec["role"]])
	return out


func give_powerup(id: int, kind: String) -> void:
	if not peers.has(id):
		return
	var rec: Dictionary = peers[id]
	var until: float = now() + PowerUps.duration(kind) + 0.5   # (a little slack for the mirrors)
	match kind:
		"fast_hatred": rec["fast_hatred_until"] = until
		"quick_throw": rec["quick_throw_until"] = until
		"quick_skills":
			rec["quick_skills_until"] = until
			rec["skill_ready"].clear()   # every cooldown starts over at zero (Ted, Nov 18)
		"sense": rec["sense_until"] = until
	if Aura.KINDS.has(kind):
		rec["aura"] = kind
		rec["aura_until"] = until
	print("[host] %s picked up %s" % [rec["name"], kind])
	if id == 1:
		main.player.apply_powerup(kind)
	else:
		s_powerup.rpc_id(id, kind)


@rpc("authority", "call_remote", "reliable")
func s_powerup(kind: String) -> void:
	if PowerUps.LABELS.has(kind):
		main.player.apply_powerup(kind)


# ---- a good game of Whack-an-Imp (bonk_bonus.gd) ----
const BONKS_BY := 8.0        # s into the hunt the word of it may come (a slow line; its map may still have been loading)
const BONKS_MOST := 6.0      # a second: more than there are to hit

# Ours is over.
func bonked(bonks: int, wait: float) -> void:
	if is_host:
		_bonk_bonus(1, bonks, wait)
	else:
		t_bonks.rpc_id(1, bonks, wait)


@rpc("any_peer", "call_remote", "reliable")
func t_bonks(bonks, wait) -> void:
	var id := _asks_few("bonks", 0.2, 2.0)
	if is_host and peers.has(id) and typeof(bonks) == TYPE_INT and typeof(wait) == TYPE_FLOAT and is_finite(wait):
		_bonk_bonus(id, bonks, wait)


# Once a round, for an angel who waited for this hunt, as it begins.
# (`wait`: how long theirs was. Shorter than the host's for one whose map was still loading.)
func _bonk_bonus(id: int, bonks: int, wait: float) -> void:
	var rec: Dictionary = peers[id]
	if phase != "hunting" or test_round or not rec["in_round"] or rec["role"] != "angel" or not rec.get("may_bonk", false) or now() > _hunt_from + BONKS_BY:
		return
	rec["may_bonk"] = false
	wait = clampf(wait, 1.0, maxf(float(rec.get("bonk_wait", 0.0)), 1.0))
	if bonks > wait * BONKS_MOST:
		return
	var secs := BonkBonus.seconds()
	for kind: String in BonkBonus.earned(bonks, wait):
		if kind == "quick_throw":
			rec["quick_throw_until"] = maxf(float(rec.get("quick_throw_until", 0.0)), now() + secs + 0.5)
		if id == 1:
			main.player.apply_powerup(kind, secs)
		else:
			t_bonus.rpc_id(id, kind, secs)


@rpc("authority", "call_remote", "reliable")
func t_bonus(kind: String, secs: float) -> void:
	if PowerUps.LABELS.has(kind) and is_finite(secs):
		main.player.apply_powerup(kind, clampf(secs, 0.0, BonkBonus.LONGEST))


@rpc("any_peer", "call_remote", "reliable")
func c_bouncy_used(id: int) -> void:
	if not is_host:
		return
	var who := _asks()
	if not peers.has(who) or not main.bouncies.has(id) or not is_instance_valid(main.bouncies[id]):
		return
	# They must really be standing by it.
	if peers[who]["pos"].distance_to(main.bouncies[id].global_position) > 4.0:
		return
	main.bouncy_used(id, who)


# Unholy Mending: +50% of a demon's starting health, up to 150% (demons can be
# tougher than they started out).
func heal_player(id: int) -> void:
	if not peers.has(id) or peers[id]["role"] != "demon":
		return
	var hp: float = minf(peers[id]["hp"] + PowerUps.heal_amount(), PowerUps.MAX_HEALTH)
	peers[id]["hp"] = hp
	print("[host] %s healed up to %d%%" % [peers[id]["name"], int(round(hp * 100.0))])
	if id == 1:
		main.online_you_hit(hp)
		main.player.powerup_taken.emit("heal")
	else:
		s_you_hit.rpc_id(id, hp)
		s_healed.rpc_id(id)


@rpc("authority", "call_remote", "reliable")
func s_healed() -> void:
	main.player.powerup_taken.emit("heal")


# Holy Word struck this flier down: they drop, can't fly till they land, and are stunned a moment.
func strike_down(id: int, seconds: float) -> void:
	if id == 1:
		main.player.strike_down(seconds)
		return
	if not peers.has(id):
		return
	var rec: Dictionary = peers[id]
	rec["grace_until"] = now() + 2.0                    # (dropping fast is fine)
	rec["locked_until"] = maxf(rec["locked_until"], now() + seconds)
	s_struck.rpc_id(id, seconds)


# The Hatred Neutralizer washed over this demon: all its Hatred is gone (the host's mirror too), and it fills back up
# from nothing at whatever rate it would anyway (a Hatred Surge's, if it has one).
func wipe_hatred(id: int) -> void:
	if not peers.has(id):
		return
	var rec: Dictionary = peers[id]
	rec["hatred"] = 0.0   # (their game empties its own when this arrives: the mirror is never behind it)
	if id == 1:
		main.online_neutralized()
	else:
		s_neutralized.rpc_id(id)


@rpc("authority", "call_remote", "reliable")
func s_neutralized() -> void:
	print("[net] Hatred neutralized!")
	main.online_neutralized()


@rpc("authority", "call_remote", "reliable")
func s_struck(seconds: float) -> void:
	print("[net] struck down!")
	main.player.strike_down(seconds)
	main.online_struck()


func scare_player(id: int, from: Vector3, seconds: float) -> void:
	if id == 1:
		main.player.scare(from, seconds)
	elif peers.has(id):
		peers[id]["grace_until"] = now() + seconds + 0.5
		s_scared.rpc_id(id, from, seconds)


@rpc("authority", "call_remote", "reliable")
func s_scared(from: Vector3, seconds: float) -> void:
	print("[net] scared!")
	main.player.scare(from, seconds)


# An angel is standing in Liquid Fire (main._check_pools): their Blessing is gone and comes back slowly. The host's copy
# of it too, a little leniently: they hear of it a moment later than we do.
func scald_player(id: int, seconds: float) -> void:
	if id == 1:
		main.player.scald(seconds)
	elif peers.has(id):
		scald(peers[id], now(), seconds)
		s_scald.rpc_id(id, seconds)


func scald(rec: Dictionary, t: float, seconds: float) -> void:
	rec["stamina"] = minf(rec["stamina"], 0.0)
	rec["stamina_time"] = maxf(t, rec["stamina_time"])
	rec["scalded_until"] = maxf(rec.get("scalded_until", 0.0), t + maxf(seconds - Skills.SCALD_HOST_SLACK, 0.0))


@rpc("authority", "call_remote", "reliable")
func s_scald(seconds: float) -> void:
	if main.player.scalded <= 0.0:
		print("[net] scalded!")
	main.player.scald(clampf(seconds, 0.0, 10.0))


func blind_player(id: int, hold: float, fade: float) -> void:
	if id == 1:
		main.player.blind(hold, fade)
	elif peers.has(id):
		s_blind.rpc_id(id, hold, fade)


@rpc("authority", "call_remote", "reliable")
func s_blind(hold: float, fade: float) -> void:
	print("[net] blinded! (%.2f s, then %.2f s to come back)" % [hold, fade])
	main.player.blind(clampf(hold, 0.0, 5.0), clampf(fade, 0.0, 10.0))


func burn_player(id: int, seconds: float) -> void:
	if id == 1:
		main.player.burning = maxf(main.player.burning, seconds)
	elif peers.has(id):
		s_burn.rpc_id(id, seconds)


@rpc("authority", "call_remote", "reliable")
func s_burn(seconds: float) -> void:
	main.player.burning = maxf(main.player.burning, clampf(seconds, 0.0, Skills.burn_time_most()))


# Angels with Cherub Sense: is a demon (or minion) close? Only a yes/no is sent.
func check_sense() -> void:
	var demons := demon_nodes()
	for id in peers:
		var rec: Dictionary = peers[id]
		var sensing: bool = rec["in_round"] and rec["role"] == "angel" and now() < rec.get("sense_until", 0.0)
		var near := false
		if sensing:
			for d in demons:
				if d.global_position.distance_to(rec["pos"]) <= Skills.cherub_radius():
					near = true
					break
		if near != rec.get("sense_near", false):
			rec["sense_near"] = near
			if id == 1:
				main.player.sense_alarm = near
			else:
				s_sense.rpc_id(id, near)


@rpc("authority", "call_remote", "reliable")
func s_sense(near: bool) -> void:
	main.player.sense_alarm = near


# ---- Invisibility and Teleport ----

func set_vanished(id: int, seconds: float) -> void:
	if not peers.has(id):
		return
	var rec: Dictionary = peers[id]
	rec["vanish_until"] = now() + seconds
	# Angels stop getting this demon's position at all (no seeing through it with a
	# hacked game), and their copy of it disappears right away.
	for viewer in peers:
		if peers[viewer]["role"] != "angel":
			if viewer != 1 and viewer != id:
				s_vanish.rpc_id(viewer, rec["eid"], seconds, true)   # (their own side sees them still, but a door goes through them there too)
			continue
		if viewer == 1:
			if remotes.has(rec["eid"]):
				remotes[rec["eid"]].vanish(seconds)
		else:
			s_vanish.rpc_id(viewer, rec["eid"], seconds)
	print("[host] %s vanished" % rec["name"])


func _is_vanished(id: int) -> bool:
	return peers.has(id) and now() < peers[id].get("vanish_until", 0.0)


# Host: invisible just now? A knocked prop goes right through them then, on the host's screen too (look_alikes.gd), or where
# it stopped would tell the angels.
func is_unseen(node: Node) -> bool:
	return is_host and _is_vanished(peer_of(node))


@rpc("authority", "call_remote", "reliable")
func s_vanish(eid: int, seconds: float, to_angels := false) -> void:
	if remotes.has(eid):
		seconds = clampf(seconds, 0.0, PowerUps.vanish_time_most())
		if to_angels:
			remotes[eid].unseen_for = seconds
		else:
			remotes[eid].vanish(seconds)


func teleport_player(id: int, dest: Vector3) -> void:
	if not peers.has(id):
		return
	_place(peers[id], dest)
	if id == 1:
		main.player.teleport_to(dest)
	else:
		s_teleport.rpc_id(id, dest)


@rpc("authority", "call_remote", "reliable")
func s_teleport(dest: Vector3) -> void:
	main.player.teleport_to(dest)


func angel_nodes() -> Array:
	var out := []
	for id in peers:
		var rec: Dictionary = peers[id]
		if not rec["in_round"] or rec["role"] != "angel":
			continue
		if id == 1:
			out.append(main.player)
		elif remotes.has(rec["eid"]):
			out.append(remotes[rec["eid"]])
	return out


func _valid_taunt(role: String, taunt_name: String) -> bool:
	return Taunts.known(taunt_name) and taunt_name.begins_with(role + ":")


# ---------- animated props (E) ----------

var _pressed := false   # we've pressed E since we last changed shape

# We changed shape (player.form_changed). Somebody who takes the same kind of prop again looks no different in the
# updates, and the others went on seeing the old one, open or lit: 0 says it's as new.
func on_local_form() -> void:
	if _pressed:
		on_local_animate(0)


func on_local_animate(n: int) -> void:
	_pressed = n > 0
	if not main.in_online_round():
		return
	var as_what := str(main.player.possessed_type) if main.player.get("possessed_type") != null else ""
	if is_host:
		_host_animate(1, n, as_what)
	else:
		c_animate.rpc_id(1, n, as_what)


@rpc("any_peer", "call_remote", "reliable")
func c_animate(n: int, as_what := "") -> void:
	if is_host:
		_host_animate(_asks(), n, as_what)


# E on what stays as it was left (PropAnims.STATEFUL) may come as fast as the key goes, up to this many a second. What is
# over isn't lost: the last of them counts, a moment later (_owe_anim), so no screen is left showing it the other way round.
const FLIPS_A_SECOND := 25     # (first guess; their own game sends 20 at most)
const ANIM_OWED := 1.5         # s a press is kept for (first guess)
const FORM_SETTLE := 0.1       # s after a change of shape: till then the others may not have the new shape yet


# A press that can't be shown just yet: too many at once, or their new shape isn't here (it comes another way than the press).
func _owe_anim(id: int, n: int, as_what: String) -> void:
	var rec: Dictionary = peers[id]
	var owed: Array = rec.get("anim_owed", [])
	rec["anim_owed"] = [n, as_what, owed[2] if not owed.is_empty() and owed[0] == n else now() + ANIM_OWED]
	if owed.is_empty():
		get_tree().create_timer(FORM_SETTLE).timeout.connect(_pay_anim.bind(id))


func _pay_anim(id: int) -> void:
	if not peers.has(id) or peers[id].get("anim_owed", []).is_empty():
		return
	var rec: Dictionary = peers[id]
	var owed: Array = rec["anim_owed"]
	if now() < float(owed[2]):
		_host_animate(id, owed[0], owed[1])
		if not rec.get("anim_owed", []).is_empty():
			get_tree().create_timer(FORM_SETTLE).timeout.connect(_pay_anim.bind(id))
		return
	rec.erase("anim_owed")
	_put_back_anim(id)


# Refused for good: whoever pressed has it on their own screen already, so it goes back there to how everybody else sees it.
func _put_back_anim(id: int) -> void:
	var n := _anim_n(peers[id])
	if id == 1:
		_anim_put_back(n)
	else:
		s_prop_anim.rpc_id(id, peers[id]["eid"], -n)


func _anim_put_back(n: int) -> void:
	var p = main.player
	if p == null or p.get("possessed_type") == null or p.possessed_type == "" or p.visual_root.get_child_count() == 0:
		return
	p.anim_presses = n
	PropLib.PropAnims.put_back(p.visual_root.get_child(-1), p.possessed_type, n)


# A disguised demon pressed E: show it on every other screen (by entity id, like a taunt: nothing new for an
# angel's game to learn), and if it's an explosive, light the fuse.
# (`as_what`: the shape they pressed it as, "" if they didn't say)
func _host_animate(id: int, n: int, as_what := "") -> void:
	if not peers.has(id) or not peers[id]["in_round"]:
		return
	var rec: Dictionary = peers[id]
	var form: String = rec.get("form", "")
	if n == 0:   # (as new. Only after a press, so there are never more of these than of those)
		rec.erase("anim_owed")
		var was := _anim_n(rec)
		if rec.get("fuse_form", "") == "":
			rec["anim_n"] = 0
			if was > 0:
				rec["rocket_form"] = ""   # (called off, as by any other change of shape)
				_show_anim(id, 0)
		return
	if rec["role"] != "demon":
		return
	var t := now()
	if as_what != "" and PropLib.PropAnims.has_state(as_what) and (as_what != form or t - float(rec.get("form_at", -100.0)) < FORM_SETTLE):
		_owe_anim(id, n, as_what)
		return
	if form == "" or not PropLib.PropAnims.can_animate(form):
		return
	if PropLib.PropAnims.has_state(form):
		if _too_often(rec, "flips", FLIPS_A_SECOND):
			_owe_anim(id, n, form)
			return
	elif t - rec.get("anim_at", -100.0) < PropLib.PropAnims.COOLDOWN * 0.8 or rec.get("fuse_form", "") != "":
		return
	if rec.get("rocket_form", "") != "" and t < rec.get("rocket_until", 0.0):
		return   # (its rocket is already in the air)
	rec.erase("anim_owed")
	rec["anim_at"] = t
	n = clampi(n, 1, 100000)
	rec["anim_n"] = n
	rec["anim_form"] = form
	_show_anim(id, n)
	if PropLib.PropAnims.is_explosive(form):
		rec["fuse_form"] = form
		print("[host] %s lit a fuse" % rec["name"])
		get_tree().create_timer(PropLib.PropAnims.FUSE_TIME).timeout.connect(_kaboom.bind(id))
	elif PropLib.PropAnims.is_rocket(form):
		# A rocket: its demon's own game flies it; here we allow the climb and time the burst. Changing form at
		# any moment before then calls it off (c_state and the host's own update clear "rocket_form").
		rec["rocket_form"] = form
		rec["rocket_serial"] = int(rec.get("rocket_serial", 0)) + 1
		rec["rocket_until"] = t + PropLib.PropAnims.ROCKET_TIME
		rec["bounce_until"] = t + 8.0
		var up: float = PropLib.PropAnims.ROCKET_SPEED
		_throws_up(rec, rec["pos"].y + up * PropLib.PropAnims.ROCKET_BURN + up * up / (2.0 * _gravity()) + RAISED_SPARE, PropLib.PropAnims.ROCKET_TIME)
		print("[host] %s lit a rocket" % rec["name"])
		get_tree().create_timer(PropLib.PropAnims.ROCKET_TIME + 0.15).timeout.connect(_rocket_bang.bind(id, int(rec["rocket_serial"])))


func _show_anim(id: int, n: int) -> void:
	var rec: Dictionary = peers[id]
	if id != 1 and remotes.has(rec["eid"]):
		remotes[rec["eid"]].play_anim(n)
	for other in _client_ids():
		if other != id:
			s_prop_anim.rpc_id(other, rec["eid"] if id != 1 else my_eid, n)


# How many times this disguise has been pressed (0: as new).
func _anim_n(rec: Dictionary) -> int:
	return int(rec.get("anim_n", 0)) if rec["role"] == "demon" and rec["form"] != "" and rec["form"] == rec.get("anim_form", "") else 0


# The rocket's time is up. Still the same rocket it lifted off as, never anything else in between? Then it
# bursts with the demon in it (caught, with nobody to thank). Looks only: nobody is hurt or dazed up there.
func _rocket_bang(id: int, serial: int) -> void:
	if not peers.has(id):
		return
	var rec: Dictionary = peers[id]
	var form: String = rec.get("rocket_form", "")
	if int(rec.get("rocket_serial", 0)) != serial:
		return
	rec["rocket_form"] = ""
	if form == "" or not rec["in_round"] or rec["role"] != "demon" or rec.get("form", "") != form or not main.in_online_round():
		return
	print("[host] %s went up with a rocket" % rec["name"])
	main.broadcast_fx("firework", [rec["pos"], form])
	rec["last_hit_by"] = 0
	_catch(id, "%s went up with a bang!" % rec["name"])


@rpc("authority", "call_remote", "reliable")
func s_prop_anim(eid: int, n: int) -> void:   # (n: remote_player.gd play_anim)
	print("[net] a prop animated")
	if eid == my_eid:   # (our own press: refused)
		_anim_put_back(clampi(-n, 0, 100000))
	elif remotes.has(eid):
		remotes[eid].play_anim(clampi(n, -100000, 100000))


# The fuse burned down: the demon goes up with it (and is caught, with nobody to thank), and angels close by
# are dazed for a moment.
func _kaboom(id: int) -> void:
	if not peers.has(id):
		return
	var rec: Dictionary = peers[id]
	var form: String = rec.get("fuse_form", "")
	rec["fuse_form"] = ""
	if not rec["in_round"] or rec["role"] != "demon" or rec.get("form", "") != form or not main.in_online_round():
		return
	var pos: Vector3 = rec["pos"]
	print("[host] %s blew up" % rec["name"])
	main.spare(main.player if id == 1 else remotes.get(rec["eid"]))   # (they go up with it: it doesn't throw them)
	main.broadcast_fx("kaboom", [pos])
	for other in peers:
		var o: Dictionary = peers[other]
		if other != id and o["in_round"] and o["role"] == "angel" and o["pos"].distance_to(pos) <= PropLib.PropAnims.KABOOM_RADIUS * GameRules.f("blast"):
			daze_player(other, PropLib.PropAnims.KABOOM_DAZE)
	rec["last_hit_by"] = 0   # (nobody got them: they did it themselves)
	_catch(id, "%s blew up!" % rec["name"])


func daze_player(id: int, seconds: float) -> void:
	if id == 1:
		main.online_dazed(seconds)
	elif peers.has(id):
		peers[id]["grace_until"] = now() + seconds + 0.5
		s_dazed.rpc_id(id, seconds)


@rpc("authority", "call_remote", "reliable")
func s_dazed(seconds: float) -> void:
	main.online_dazed(clampf(seconds, 0.0, 3.0))


@rpc("any_peer", "call_remote", "reliable")
func c_taunt(taunt_name: String) -> void:
	if not is_host:
		return
	var id := _asks()
	if not peers.has(id) or not peers[id]["in_round"]:
		return
	var rec: Dictionary = peers[id]
	var t := now()
	_mark_active(id)
	if t - rec["last_taunt"] < 0.5 or not (_valid_taunt(rec["role"], taunt_name) or _throws_as_angel(rec, t) and _valid_taunt("angel", taunt_name)):
		return
	rec["last_taunt"] = t
	_taunt_bonus(id)
	if remotes.has(rec["eid"]):
		remotes[rec["eid"]].play_taunt(taunt_name)
	for other in _client_ids():
		if other != id:
			s_taunt.rpc_id(other, rec["eid"], taunt_name)


@rpc("authority", "call_remote", "reliable")
func s_taunt(eid: int, taunt_name: String, forced := false) -> void:
	if remotes.has(eid) and Taunts.known(taunt_name) and not main.muted.has(remotes[eid].player_name):   # (we only know our own team's names: so be it)
		remotes[eid].play_taunt(taunt_name, forced)


# ---------------- skills ----------------

func send_loadout(lo: Dictionary) -> void:
	if is_host:
		_picks(peers[1], {"angel": Skills.clean_loadout("angel", lo["angel"]), "demon": Skills.clean_loadout("demon", lo["demon"])})
	elif multiplayer.multiplayer_peer and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		c_loadout.rpc_id(1, lo["angel"], lo["demon"])


@rpc("any_peer", "call_remote", "reliable")
func c_loadout(angel: Array, demon: Array) -> void:
	if not is_host:
		return
	var id := _asks_few("loadout", 5.0, 20.0)
	# Between rounds only (swapping mid-round will need a swap spot on the map).
	if not peers.has(id):
		return
	if peers[id]["in_round"]:
		# (it was on its way as the round began: without a word their screen would show skills they don't have, Dec 29)
		var has: Dictionary = peers[id].get("picks", peers[id]["loadout"])
		s_skills.rpc_id(id, has["angel"], has["demon"])
		return
	_picks(peers[id], {"angel": Skills.clean_loadout("angel", angel), "demon": Skills.clean_loadout("demon", demon)})


# A guest: what we have this round, as the host has it (our own picks came too late for it).
@rpc("authority", "call_remote", "reliable")
func s_skills(angel: Array, demon: Array) -> void:
	main.skills_told({"angel": Skills.clean_loadout("angel", angel), "demon": Skills.clean_loadout("demon", demon)})


# What somebody picked ("picks"), and what of it they have here ("loadout"): not the skills the host has switched off (Dec 28,
# game_rules.gd "skills_off"). Both are kept: the skill may be on again next round, and what is off is only off in this room.
func _picks(rec: Dictionary, lo: Dictionary) -> void:
	rec["picks"] = lo
	var off: Dictionary = (GameRules.current if in_round_now() else main.active_rules()).get("skills_off", {})
	rec["loadout"] = {"angel": Skills.without(lo["angel"], off), "demon": Skills.without(lo["demon"], off)}


func _picks_one(rec: Dictionary, team: String, skills: Array) -> void:
	var lo: Dictionary = rec.get("picks", rec["loadout"]).duplicate()
	lo[team] = Skills.clean_loadout(team, skills)
	_picks(rec, lo)


# ---------------- the shrine (mid-round skill swaps) ----------------
const SHRINE_SLACK := 3.0   # m: what the host knows of where they are is a moment old
const LATE_SWAP := 2.0      # s after the hiding time that an angel's pick from before still counts: it may have been on its way

func shrine_open() -> void:
	if is_host:
		_shrine_open(1)
	else:
		c_shrine_open.rpc_id(1)


func shrine_swap(skills: Array) -> void:
	if is_host:
		_shrine_swap(1, skills)
	else:
		c_shrine_swap.rpc_id(1, skills)


@rpc("any_peer", "call_remote", "reliable")
func c_shrine_open() -> void:
	if is_host:
		_shrine_open(_asks())


@rpc("any_peer", "call_remote", "reliable")
func c_shrine_swap(skills: Array) -> void:
	if is_host:
		_shrine_swap(_asks(), skills)


func _shrine_open(id: int) -> void:
	if not peers.has(id) or not peers[id]["in_round"]:
		return
	var rec: Dictionary = peers[id]
	var pos: Vector3 = main.player.global_position if id == 1 else rec["pos"]
	# (what they were a moment ago may still be on its way: how near, a little loosely, and no longer a prop is asked at the swap)
	if not main.near_shrine(pos, SHRINE_SLACK) or now() - float(rec.get("shrine_at", -INF)) < 1.0:
		return
	rec["shrine_at"] = now()
	main.broadcast_fx("shrine", [])
	print("[host] %s is at the shrine" % rec["name"])


func _shrine_swap(id: int, skills: Array) -> void:
	if not peers.has(id) or not peers[id]["in_round"]:
		return
	var rec: Dictionary = peers[id]
	var pos: Vector3 = main.player.global_position if id == 1 else rec["pos"]
	# Angels waiting out the hiding period swap anywhere, straight away, and their skills are ready.
	if rec["role"] == "angel" and (phase == "hiding" or now() < float(rec.get("late_swap", 0.0))):
		if phase != "hiding":
			rec.erase("late_swap")   # (once)
		_picks_one(rec, "angel", skills)
		for skill in rec["loadout"]["angel"]:
			rec["skill_ready"].erase(skill)
		print("[host] %s picked skills while waiting: %s" % [rec["name"], "+".join(rec["loadout"]["angel"])])
		return
	# The full swap time has to have passed (a little slack for lag), standing at the shrine.
	if now() - float(rec.get("shrine_at", INF)) < 2.7 or not main.near_shrine(pos, SHRINE_SLACK) or (rec["form"] != "" and id != 1):
		if id != 1:
			_note_cheat(id, "swapping skills without the shrine", false)   # (a plain no: they may have been moved away just then)
		return
	rec.erase("shrine_at")
	_picks_one(rec, rec["role"], skills)
	rec["skill_ready"].clear()   # a swap refreshes every cooldown (Ted, Nov 20)
	print("[host] %s swapped skills at the shrine: %s" % [rec["name"], "+".join(rec["loadout"][rec["role"]])])


# ---------------- chat ----------------

func send_chat(text: String, team_only: bool) -> void:
	if is_host:
		_relay_chat(1, text, team_only)
	else:
		c_chat.rpc_id(1, text, team_only)


@rpc("any_peer", "call_remote", "reliable")
func c_chat(text: String, team_only: bool) -> void:
	if is_host:
		_relay_chat(_asks(), text, team_only)


const CHAT_A_SECOND := 0.5       # lines a second for as long as they like...
const CHAT_AT_ONCE := 6.0        # ...and so many in one go

func _relay_chat(id: int, text: String, team_only: bool) -> void:
	if not peers.has(id):
		return
	_mark_active(id)
	var rec: Dictionary = peers[id]
	var t := now()
	if t < rec.get("chat_ready", 0.0):
		return                         # spam limit
	rec["chat_ready"] = t + 0.6
	if id != 1 and not Moderation.allowed(_sent.get_or_add(id, {}), "chat", CHAT_A_SECOND, CHAT_AT_ONCE, t):
		return
	text = Moderation.clean_text(text)
	if text == "":
		return
	if rec.get("silenced", false):
		s_announce.rpc_id(id, "The host has silenced you: nobody sees your chat.")
		return
	var in_round: bool = phase == "hiding" or phase == "hunting"
	var sender_role: String = rec["role"] if in_round and rec["in_round"] else ""
	for to in peers:
		# (team chat: teammates in this round only. Roles linger between rounds, so someone waiting in the lobby
		# or just joined could otherwise read a team's chat.)
		if team_only and in_round and to != id and (peers[to]["role"] != rec["role"] or not peers[to]["in_round"] or not rec["in_round"]):
			continue
		if to == 1:
			main.show_chat(rec["name"], sender_role, text, team_only)
		else:
			s_chat.rpc_id(to, rec["name"], sender_role, text, team_only)


@rpc("authority", "call_remote", "reliable")
func s_chat(sender: String, sender_role: String, text: String, team_only: bool) -> void:
	main.show_chat(displayable_name(sender.substr(0, 16)), sender_role, Moderation.clean_text(text), team_only)


# Skills start at the player's camera, which can sit ~4 m behind them in third person.
# They, and throws, come another way than positions, which may be late, lost, or here before them: so near where they were a moment ago
# is good too, and so is as far as they may have run since they last said where they are. (Dec 25: on a busy PC an honest angel's throws
# were refused, and noted as cheating.)
func _origin_ok(rec: Dictionary, origin: Vector3) -> bool:
	var t := now()
	# Mid-dash a player covers a lot of ground between position updates.
	var fast := t < float(rec.get("dash_until", 0.0))
	var slack := 9.0 if fast else 5.0
	slack += (24.0 if fast else _most_speed(rec, rec.get("form", ""), t)) * _not_told(rec, t)
	if _host_stalled():
		slack += 10.0
	if origin.distance_to(rec["pos"] + Vector3.UP * 1.3) <= slack:
		return true
	return rec.get("hist", []).any(func(h: Array) -> bool: return t - h[0] < 2.5 and origin.distance_to(h[1] + Vector3.UP * 1.3) <= 5.0)


# For how long they haven't said where they are, past what is usual.
func _not_told(rec: Dictionary, t: float) -> float:
	return clampf(t - float(rec["last_time"]) - 0.1, 0.0, QUIET)


# Is this player allowed to use this skill right now? (Also starts its cooldown.)
func _skill_allowed(id: int, skill: String, origin: Vector3) -> bool:
	if not peers.has(id):
		return false
	var rec: Dictionary = peers[id]
	var t := now()
	if not rec["in_round"] or not Skills.SKILLS.has(skill):
		return false
	var picked: String = Skills.SKILLS[skill].get("part_of", skill)   # Cloud Stomp comes with Holy Leap
	if Skills.SKILLS[skill]["team"] != rec["role"] or not picked in rec["loadout"][rec["role"]] or not GameRules.skill_on(picked):
		return false
	if skill == "stomp":
		if t > rec.get("leap_at", -100.0) + 6.0:
			return false    # one stomp per leap, soon after it
		rec["leap_at"] = -100.0
	if rec["role"] == "angel" and phase != "hunting":
		return false
	if rec["role"] == "demon" and phase != "hiding" and phase != "hunting":
		return false
	if rec["role"] == "demon" and t < rec["locked_until"]:
		print("[host] refused %s's %s: skills locked (vacuumed or smitten)" % [rec["name"], skill])
		return false
	if skill == "dash" and t - float(rec.get("dash_owed", -100.0)) < OWED_FOR:
		return true   # (the word of the one we have seen already: _dash_unheard)
	if t + _early_ok(rec, t) < rec["skill_ready"].get(skill, 0.0):
		return false
	if skill != "dash" and not _origin_ok(rec, origin):   # (nothing goes by where a dash is said to start)
		_note_cheat(id, "using a skill from somewhere they aren't", _not_told(rec, t) < WALL_BLIND)
		return false
	var cost := Skills.hatred_cost(skill)
	if cost > 0.0 and id != 1:   # the host's own Hatred is counted on its own player
		if rec["hatred"] < cost - 10.0:   # the mirror lags a little behind the player's own count
			_note_cheat(id, "casting %s without enough Hatred" % skill)
			return false
		rec["hatred"] -= cost
	if skill == "leap":   # (pressed mid-air: the Cloud Stomp is on its way down; count the jump before it too)
		rec["leap_at"] = t
		var peak: float = origin.y
		for h in rec.get("hist", []):
			if t - h[0] < 2.5:
				peak = maxf(peak, h[1].y)
		rec["leap_peak"] = minf(peak, float(rec.get("high_ok", INF)))
	_starts_cooldown(rec, skill, t)
	if skill == "neutralize":
		exhaust(rec, t)   # (the Hatred Neutralizer's cost: no throws for a moment)
	if skill != "guise" and rec.has("guise"):
		_guise_off(id)   # (whoever does a demon's trick shows what they are)
	if skill == "hover":
		_hovers(rec, t)
	if skill == "hound":
		rec["hound_until"] = t + Skills.hound_time() + HOUND_LAG
	return true


const HOUND_LAG := 1.0       # s: they may have begun on all fours, or be seen to get up, so much later (first guess)

# Wing and a Prayer: so high up, from where the host has them, and that long in the air isn't floating. (Up there their own height counts as anybody's:
# no higher than that, and they come down at the end of it.)
const HOVER_LAG := 1.0       # s: they may have begun, or be seen to end, so much later (first guess)

func _hovers(rec: Dictionary, t: float) -> void:
	var up := Skills.hover_launch(_gravity())
	var long := up / _gravity() + Skills.hover_time()
	_throws_up(rec, rec["pos"].y + up * up / (2.0 * _gravity()) + RAISED_SPARE, long)
	rec["hover_until"] = t + long + HOVER_LAG


func eid_of(key: int) -> int:
	return my_eid if key in [0, 1] else int(peers[key]["eid"]) if peers.has(key) else 0


# A word may come sooner after the last one than it was said: that one was held up. So being early is fine, and it is taken off the next
# time: over a while nobody gets more of them than the cooldown gives. After a silence it may be as early as that was long.
const READY_SLACK := 0.5     # s

func _early_ok(rec: Dictionary, t: float) -> float:
	return READY_SLACK + _held_up_for(rec, t)


# How long ago something may have been said that comes in now (s).
func _held_up_for(rec: Dictionary, t: float) -> float:
	return float(rec["gap"]) if t < float(rec.get("gap_until", 0.0)) else _not_told(rec, t)


func _starts_cooldown(rec: Dictionary, skill: String, t: float) -> void:
	var cd := Skills.cooldown(skill, true) / (3.0 if t < rec.get("quick_skills_until", 0.0) else 1.0)   # (true: team ahead's Swift Skills, leniently)
	# (from when it may have been said, but never before the last one was over)
	rec["skill_ready"][skill] = maxf(t - _held_up_for(rec, t), float(rec["skill_ready"].get(skill, 0.0))) + cd


# Cloud Stomp from a joined player: how far they really came down (what the host saw, plus a little slack). No higher than
# a jump from where they last had ground under them could take them (high_ok): the height they say they're at isn't checked.
func leap_drop(id: int, landed: Vector3) -> float:
	if not peers.has(id):
		return 0.0
	return maxf(peers[id].get("leap_peak", landed.y) - landed.y + 1.0, 0.0)


func on_local_skill(skill: String, origin: Vector3, dir: Vector3, point: Vector3, index: int) -> void:
	if not main.in_online_round():
		return
	if is_host:
		peers[1]["pos"] = main.player.global_position
		if _skill_allowed(1, skill, origin):
			main.authority_skill(main.player, 1, skill, origin, dir.normalized(), point, index)
		else:
			print("[host] refused my own %s (phase %s)" % [skill, phase])
	else:
		c_skill.rpc_id(1, skill, origin, dir, point, index)


@rpc("any_peer", "call_remote", "reliable")
func c_skill(skill: String, origin: Vector3, dir: Vector3, point: Vector3, index: int) -> void:
	if not is_host:
		return
	var id := _asks()
	if not origin.is_finite() or not dir.is_finite() or not point.is_finite() or dir.length() < 0.001:
		return
	if not _skill_allowed(id, skill, origin):
		return
	var rec: Dictionary = peers[id]
	if not remotes.has(rec["eid"]):
		return
	main.authority_skill(remotes[rec["eid"]], id, skill, origin, dir.normalized(), point, index)


func on_local_melee(origin: Vector3, dir: Vector3, take := 0) -> void:
	if not main.in_online_round():
		return
	if is_host:
		if _melee_allowed(1, origin):
			main.authority_melee(main.player, 1, origin, dir.normalized(), take)
	else:
		c_melee.rpc_id(1, origin, dir, take)


const MELEE_EARLY := 0.15   # s: a swing may be here so much sooner than its turn (the one before it was held up on the way)


func _melee_allowed(id: int, origin: Vector3) -> bool:
	var rec: Dictionary = peers[id]
	var t := now()
	if not rec["in_round"] or rec["role"] != "angel" or phase != "hunting" or t + MELEE_EARLY < rec["melee_ready"]:
		return false
	if id != 1 and not _origin_ok(rec, origin):
		return false
	rec["melee_ready"] = maxf(t, rec["melee_ready"]) + Skills.MELEE_COOLDOWN   # (a swing let in early doesn't bring the one after it forward too)
	return true


# (`take`: which of the swings they heard, so that everybody hears the same one)
@rpc("any_peer", "call_remote", "reliable")
func c_melee(origin: Vector3, dir: Vector3, take := 0) -> void:
	if not is_host:
		return
	var id := _asks()
	if not origin.is_finite() or not dir.is_finite() or dir.length() < 0.001:
		return
	if not peers.has(id) or not _melee_allowed(id, origin):
		return
	var rec: Dictionary = peers[id]
	if remotes.has(rec["eid"]):
		main.authority_melee(remotes[rec["eid"]], id, origin, dir.normalized(), clampi(take, 0, SkillFx.SWINGS.size() - 1))


# An angel with Leap of Faith took off: heard by whoever is near, from where the host has them. (Named to sort after s_kicked.)
const LEAPS_APART := 0.3     # s

func on_local_leap() -> void:
	if not main.in_online_round():
		return
	if is_host:
		peers[1]["pos"] = main.player.global_position
		_leapt(1)
	else:
		took_off.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func took_off() -> void:
	if is_host:
		_leapt(_asks())


func _leapt(id: int) -> void:
	if not peers.has(id) or phase != "hunting":
		return
	var rec: Dictionary = peers[id]
	if not rec["in_round"] or rec["role"] != "angel" or not "leap" in rec["loadout"]["angel"] or not GameRules.skill_on("leap") or now() < rec.get("leap_heard", 0.0):
		return
	rec["leap_heard"] = now() + LEAPS_APART
	main.broadcast_near("leap", [rec["pos"] + Vector3.UP * 0.9], SkillFx.REACH["leap"], id)


func grant_dash(id: int) -> void:
	if not peers.has(id):
		return
	var rec: Dictionary = peers[id]
	if now() - float(rec.get("dash_owed", -100.0)) < OWED_FOR:
		rec.erase("dash_owed")   # (that one is under way: _dash_unheard)
		return
	rec.erase("dash_owed")
	_dash_starts(rec, now())


# Every demon in the round, as bodies the host can measure and hit.
func demon_nodes() -> Array:
	var out := []
	for id in peers:
		var rec: Dictionary = peers[id]
		if not rec["in_round"] or rec["role"] != "demon":
			continue
		if id == 1:
			out.append(main.player)
		elif remotes.has(rec["eid"]):
			out.append(remotes[rec["eid"]])
	# Minions count as demons for anything that looks for demons nearby.
	for owner in minions:
		if owner == 1 and is_instance_valid(main.player.minion):
			out.append(main.player.minion)
		elif remotes.has(minions[owner]["eid"]):
			out.append(remotes[minions[owner]["eid"]])
	return out


# Only the host keeps `phase`; everyone else goes by their own game's state (playtest, Nov 26: joined
# players' bumps were never sent, because `phase` on their computers stays "lobby" all round).
func in_round_now() -> bool:
	if is_host:
		return phase == "hiding" or phase == "hunting"
	return main.state == main.State.HIDING or main.state == main.State.HUNTING


# A player ran into a loose prop (prop >= 0) or a disguised demon (eid >= 0): the host checks they were
# really right next to it, then shoves it.
# `by_decoy`: it wasn't they but their minion, walking or going with a shove.
const OWN_DECOY := -2        # (as eid: the one they sent out themselves. Nobody is told that one's number)

func request_bump(prop: int, eid: int, push: Vector3, by_decoy := false) -> void:
	if is_host:
		_bump(1, prop, eid, push, by_decoy)
	else:
		c_bump.rpc_id(1, prop, eid, push, by_decoy)


# A player went through portal i on their own screen: the host checks they are by it (or by where it leads) and
# lets everyone else hear and see it. (Nothing here says who it was.)
func request_portal(i: int) -> void:
	if is_host:
		_portal(1, i)
	else:
		c_portal.rpc_id(1, i)


@rpc("any_peer", "call_remote", "unreliable")
func c_portal(i: int) -> void:
	if is_host:
		_portal(_asks(), i)


func _portal(id: int, i: int) -> void:
	if not peers.has(id) or not peers[id]["in_round"] or not in_round_now() or _waits(id) or i < 0 or i >= main.PORTALS.size() or int(main.PORTALS[i]["to"]) < 0:
		return
	var rec: Dictionary = peers[id]
	var t := now()
	if t < rec.get("portal_ready", 0.0):
		return   # (rate limit: three a second at most)
	rec["portal_ready"] = t + 0.3
	var pos: Vector3 = main.player.global_position if id == 1 else rec["pos"]
	var near := false
	for gate: Dictionary in [main.PORTALS[i], main.PORTALS[int(main.PORTALS[i]["to"])]]:
		if pos.distance_to((gate["xf"] as Transform3D).origin) < float(gate["r"]) + 8.0:
			near = true
	if not near:
		return
	main.broadcast_fx("portal", [i], id)


# (reliable: whoever steps over something low touches it once, and a shove that got lost on the way left it standing there. Dec 27)
@rpc("any_peer", "call_remote", "reliable")
func c_bump(prop: int, eid: int, push: Vector3, by_decoy := false) -> void:
	if is_host and push.is_finite():
		_bump(_asks(), prop, eid, push, by_decoy, true)


# (`told`: their own game says so. Else it is ours: we did it, or what is drawn here has run into it, ran_into)
func _bump(id: int, prop: int, eid: int, push: Vector3, by_decoy := false, told := false) -> void:
	if not peers.has(id) or not peers[id]["in_round"] or not in_round_now() or _waits(id):
		return
	var rec: Dictionary = peers[id]
	var pos: Vector3 = main.player.global_position if id == 1 else rec["pos"]
	var t := now()
	if by_decoy:
		if not minions.has(id):
			return
		pos = minions[id]["pos"]
	var key := "p%d" % prop if prop >= 0 else "e%d" % eid
	var ready: Dictionary = rec.get("bump_ready", {})
	if ready.size() > 64:   # (made-up numbers would fill the host's memory)
		for k in ready.keys():
			if t >= ready[k]:
				ready.erase(k)
		if ready.size() > 64:
			return
	if t < ready.get(key, 0.0):
		return   # (rate limit: one shove of the same thing every 0.3 s)
	ready[key] = t + 0.3
	rec["bump_ready"] = ready
	var thing: Node = null
	if prop >= 0 and prop < main.props.size() and is_instance_valid(main.props[prop]):
		thing = main.props[prop]
	elif eid >= 0 and remotes.has(eid):
		thing = remotes[eid]
	elif eid == my_eid:
		thing = main.player
	elif minions.has(1) and eid == minions[1]["eid"]:
		thing = main.player.minion   # (the host's own)
	elif eid == OWN_DECOY and minions.has(id):
		thing = main.player.minion if id == 1 else remotes.get(minions[id]["eid"])
	if not is_instance_valid(thing) or (thing as Node3D).global_position.distance_to(pos) > 3.5:
		return   # nowhere near it
	if id != 1:
		print("[bump] player %d shoved %s" % [id, key])
	var most: float = main.BUMP_MOST
	if by_decoy and t > float(minions[id].get("pushed_until", 0.0)):   # (it walks: no faster than what it looks like does)
		most = PropLib.speed(minions[id]["form"]) * GameRules.f("demon_speed") * TeamLean.allow("demon", "speed") * main.Player.BUMP_SHARE
	var giver: Dictionary = minions[id] if by_decoy else rec
	var body: Node = (main.player.minion if by_decoy else main.player) if id == 1 else remotes.get(giver["eid"])
	var ours := by_decoy and eid == int(rec["eid"]) or not by_decoy and eid == OWN_DECOY   # (they and their own decoy)
	if ours and giver.get("sent", {}).get("ours", false):   # (each off the other and on and on, as their game may say: that way they'd get no faster)
		giver.erase("sent")
	var passed := _passes_on(giver, push)
	if passed > most:
		most = passed
		push.y = 0.0
	# (whose shove it is counts: an angel's moves heavy things further, a joined one's as much as the host's own. Dec 22. And nobody shoves themselves)
	var waits: bool = told and touch_wait > 0.0 and not (body is RemotePlayer and body.set_off_for() < INF)
	if waits and not ours:
		_touched(id, key, thing, push, body, most)
		return
	_late = SwingGate.SEEN_LATE if id == 1 and is_instance_valid(body) and not body.goes_with_a_shove() or goes_late(giver_key(giver)) else 0.0
	_ours = ours
	_theirs = touch_wait if waits else 0.0
	main.bump(thing, push, body, most)
	_theirs = 0.0
	_ours = false
	_late = 0.0


# ---------- whoever runs into something is seen to touch it (Dec 28) ----------
#
# Everybody sees the others SwingGate.SEEN_LATE late, and a knocked prop at once. So on every screen but their own things set off from somebody who was
# still half a meter to 1.3 m away, as if by a magnet. Now a touch goes by the gates' rule: at once for whoever does it, that much later for all the
# others, and it makes no difference whether they ran into a real prop or into somebody who looks like one.
#   - A guest's: it is looked at as it comes, and then the host waits (_touched). They themselves get the words of it at once, as ever (only_to).
#   - The host's own: it goes here at once, and the words of it leave late (_late), as do those of all that comes of it till it lies still (_late_for).
#   - Between a guest and their own decoy: both are where that guest's game has them, so it goes there as soon as the host has looked at it, and is seen
#     that much later by all the others, the host too (_theirs). (It waited as well at first: meanwhile the decoy climbed onto its owner, who looked like
#     a pile of books, and off they went 5.5 m where real books go 3.4.)
# Not what is shoved and slides into something: everybody sees that one set off at once (shove_seen.gd), so what it hits goes at once as well.
var touch_wait := SwingGate.SEEN_LATE   # s (a test of what the host lets through sets it to 0: at once, for everybody)
var only_to := 0            # while the words of a touch go out to whoever did it and nobody else (main.gd: nothing happens here yet)
var _knows := 0             # who has had them already
var _late := 0.0            # s: the words of the shove being given leave that much later
var _theirs := 0.0          # s: ...and it is seen that much later here as well
var _late_for := {}         # what was sent off like that ("p<prop>", "e<body>") -> till when the words of it do (a prop's: at most, it ends as it lies still)
const LATE_FOR := 10.0      # s: longer than anything slides (knock.gd MAX_TIME), or a ball bounces


static func giver_key(rec: Dictionary) -> String:
	return "e%d" % int(rec.get("eid", -1))


func _key_of(thing: Node) -> String:
	return "p%d" % int(thing.get_meta("prop_index")) if thing.has_meta("prop_index") else "e%d" % int(my_eid if thing == main.player else thing.get("eid") if thing.get("eid") != null else -1)


func goes_late(key: String) -> bool:
	return now() < float(_late_for.get(key, 0.0))


# What `prop` slides into (knock.gd) is heard of as late as it is. (-1: over)
func late_like(prop: int) -> void:
	_late = SwingGate.SEEN_LATE if prop >= 0 and goes_late("p%d" % prop) else 0.0


# How much later do the words of a shove of that one leave? (Once one has, those after it must not overtake it.)
func _wait_for(key: String) -> float:
	if _late > 0.0:
		_late_for[key] = now() + LATE_FOR
	return SwingGate.SEEN_LATE if goes_late(key) else 0.0


func _touched(id: int, key: String, thing: Node, push: Vector3, body: Node, most: float) -> void:
	var rec: Dictionary = peers[id]
	var touching: Dictionary = rec.get_or_add("touching", {})
	touching[key] = int(touching.get(key, 0)) + 1
	only_to = id
	main.bump(thing, push, body, most)
	only_to = 0
	var this_round := round_seed
	get_tree().create_timer(touch_wait, true, true).timeout.connect(func() -> void:
		touching[key] = int(touching[key]) - 1
		if touching[key] <= 0:
			touching.erase(key)
		if not is_host or round_seed != this_round or not in_round_now() or not is_instance_valid(thing):
			return
		_knows = id
		main.bump(thing, push, body if is_instance_valid(body) else null, most)
		_knows = 0)


# One thing said to one of them, now or a little later.
func _say_fx(id: int, kind: String, args: Array, wait := 0.0) -> void:
	if wait <= 0.0:
		s_fx.rpc_id(id, kind, args)
		return
	var this_round := round_seed
	get_tree().create_timer(wait, true, true).timeout.connect(func() -> void:
		if round_seed == this_round and peers.has(id) and peers[id]["in_round"]:
			s_fx.rpc_id(id, kind, args))


# How fast may a shove still have somebody going who looks like a prop? What they slide into gets as hard a push from them as from that prop
# (Dec 26: 10 at most, where a real fridge gives 14, or 30 with the Custom rule for shoves up), and no harder than it could give, whatever
# their game says: the host knows how it sent them off, and a prop loses speed as it goes, and most of it to whatever it hits.
const SENT_SLACK := 1.0      # s till it is taken to slow down: it may be in the air, and it takes a while to get to them and back (first guess)
const HOPS_ON := 0.4         # share of that for a ball (first guess)
const SENT_AHEAD := 0.9      # (a cosine) no further than this off the way it was sent: any other way it has come off something first
const SENT_LATE := 0.6       # s: how long after a shove we may still hear of what they did before it (there and back over a slow line: first guess)
var _ours := false           # the shove being given is between somebody and their own decoy: both ends of it are their game's word

func _sent_off(rec: Dictionary, impulse: Vector3) -> void:
	var form: String = rec["form"]
	var dv := Vector2(impulse.x, impulse.z).limit_length(main.SHOVE_MOST) * GameRules.f("knock") / PropLib.shove_mass(form)
	if form == "" or dv.length() < 0.05:
		return
	var tops := maxf(_tops(form, dv.length()), _still_tops(rec))
	var until := now() + TOPPLES
	var going := _still_going(rec)
	if _ours:   # (it counts by itself, not on top of what they had: else the two could work each other up)
		if dv.length() > going:
			rec["sent"] = {"v": dv, "turned": false, "slows": now() + SENT_SLACK, "form": form, "ours": true, "tops": tops, "tops_till": until}
		return
	var turned: bool = going > 0.0 and rec["sent"]["turned"]
	var v := dv.normalized() * (going + dv.length()) if turned or going <= 0.0 else (rec["sent"]["v"] as Vector2).normalized() * going + dv
	var before: Dictionary = rec.get("sent", {})
	before.erase("before")
	rec["sent"] = {"v": v, "turned": turned, "slows": now() + SENT_SLACK, "form": form, "at": now(), "by": impulse, "before": before, "tops": tops, "tops_till": until}   # (turned: which way it goes by now is anybody's guess)


# What goes over as it is shoved gives what it falls against a shove as well, with its top (knock.gd _held_by, Jan 1 2027), and it slides into the next
# one all the same: each of the two counts by itself, once a shove. How fast does its top come against something at most, sent off at `speed`?
const TOPPLES := 2.0         # s: longer than any of them takes to go over, with the word of it on its way (first guess)

func _tops(form: String, speed: float) -> float:
	var d: Dictionary = PropLib.TYPES.get(form, {})
	if d.is_empty() or d.get("round", false):
		return 0.0
	var least := clampf(main.Knock.TIP_BASE * PropLib.half_width(form) * 2.0 / PropLib.height(form), 0.9, 6.0)
	return _falls_at(form, 2.0 + (speed - least) * 0.7) if speed >= minf(least, 0.9) else 0.0   # (knock.gd hit: 0.9 for one that stands on its end)


# (m/s along the floor, the most there is on the way down, if it turns so fast to begin with: the sums of knock.gd step)
func _falls_at(form: String, turns: float) -> float:
	var most := 0.0
	for i in 15:
		var over := i * 0.1
		most = maxf(most, sqrt(turns * turns + 18.0 * (cos(0.2) - cos(over + 0.2))) * cos(over))
	return most * PropLib.height(form) * 1.05


func _still_tops(rec: Dictionary) -> float:
	var s: Dictionary = rec.get("sent", {})
	return float(s.get("tops", 0.0)) if not s.is_empty() and s["form"] == rec["form"] and now() < float(s.get("tops_till", 0.0)) else 0.0


func _still_going(rec: Dictionary) -> float:
	var s: Dictionary = rec.get("sent", {})
	if s.is_empty() or s["form"] != rec["form"]:
		return 0.0
	var drag: float = main.Knock.LYING_FRICTION if PropLib.TYPES[s["form"]]["shape"] == "box" else main.Knock.ROLL_FRICTION
	if Bounce.bounces(s["form"]):
		drag *= HOPS_ON   # (it is in the air most of the time, and hardly slows there)
	return maxf((s["v"] as Vector2).length() - drag * maxf(now() - float(s["slows"]), 0.0), 0.0)


# The hardest push they can give what they say they have slid into, and what is left of their speed after that.
func _passes_on(rec: Dictionary, push: Vector3) -> float:
	var going := _still_going(rec)
	if going <= 0.0 and _still_tops(rec) <= 0.0:
		return 0.0
	var s: Dictionary = rec["sent"]
	# (shoved again just now: what they slid into before that reached them we may hear of only after it, and it took nothing from the new shove)
	if not s.get("before", {}).is_empty() and now() - float(s["at"]) < SENT_LATE:
		var then := {"form": rec["form"], "sent": s["before"]}
		if Vector2(push.x, push.z).length() <= _passes_on(then.duplicate(true), push) + 0.1:
			var most := _passes_on(then, push)
			rec["sent"] = then["sent"]
			_sent_off(rec, s["by"])
			rec["sent"]["at"] = s["at"]
			return most
	s.erase("before")
	var keeps: float = main.Knock.wall_bounce(s["form"])
	var aside: bool = not s["turned"] and Vector2(push.x, push.z).normalized().dot((s["v"] as Vector2).normalized()) < SENT_AHEAD
	if aside:
		going *= keeps
	# (did it slide into that, or fall against it? Whichever could just about give it)
	var hard := Vector2(push.x, push.z).length()
	var gives: float = PropLib.mass(s["form"]) * main.Knock.CHAIN_SHARE
	var top := _still_tops(rec)
	if top > 0.0 and hard <= top * gives + 0.05 and (aside or top < going or hard > going * gives + 0.05):
		s["tops"] = minf(_falls_at(s["form"], 0.5), top)   # (it has hardly any speed left after that, and falls on from there)
		return minf(top * gives, main.SHOVE_MOST)
	s["v"] = (s["v"] as Vector2).normalized() * going * keeps
	s["turned"] = true
	s["slows"] = maxf(float(s["slows"]), now())
	return minf(going * gives, main.SHOVE_MOST)


# The host: somebody who goes with a shove has run into `other`, as seen here (shove_seen.gd). That counts as if their game had said so this moment,
# with all that is asked of its word; when it does say so, it is this one again.
const SAID_AGAIN := 0.8      # s till then at most (there and back over a slow line: first guess)

func ran_into(who: Node3D, other: Node, push: Vector3) -> void:
	var by_decoy := _minion_owner(who.eid) != 0
	var id := _minion_owner(who.eid) if by_decoy else _peer_for_eid(who.eid)
	if id == 0 or not is_instance_valid(other):
		return
	var prop: int = other.get_meta("prop_index", -1)
	var eid := -1
	if prop < 0:
		eid = my_eid if other == main.player else int(minions[1]["eid"]) if minions.has(1) and other == main.player.minion else int(other.eid) if other is RemotePlayer else -1
		if eid == -1:
			return
		if not by_decoy and minions.has(id) and eid == int(minions[id]["eid"]):
			eid = OWN_DECOY
	var key := "p%d" % prop if prop >= 0 else "e%d" % eid
	var ready: Dictionary = peers[id].get("bump_ready", {})
	ready.erase(key)
	_bump(id, prop, eid, push, by_decoy)
	ready = peers[id].get("bump_ready", {})
	if ready.has(key):
		ready[key] = now() + SAID_AGAIN


# How far does what gets that kick go at most, if nothing stops it?
func _slides_on(form: String, kick: float) -> float:
	var far: float = kick * kick / (2.0 * main.Knock.ROLL_FRICTION)
	if PropLib.TYPES.get(form, {}).get("round", false) or main.Knock.Settle.rolls(form):   # (and down a slope, as fast as that gets it: Jan 1)
		far += maxf(main.Knock.ROLL_MOST - PropLib.speed(form), 0.0) * main.Knock.MAX_TIME
	return maxf(far, Bounce.farthest(form, kick, main.Knock.ROLL_FRICTION)[0]) if Bounce.bounces(form) else far


# Someone disguised as a prop got shoved: their own game moves them as that prop would go (player.shove).
func shove_node(node: Node3D, impulse: Vector3) -> void:
	var id := peer_of(node)
	if id == 0 or not peers.has(id):
		return
	var rec: Dictionary = peers[id]
	rec["grace_until"] = maxf(rec["grace_until"], now() + 1.3)
	rec["held_told"] = now() + HELD_TOLD
	_landed(rec)
	# (as far as it may slide or roll, if nothing stops it)
	var kick := Vector2(impulse.x, impulse.z).length() * GameRules.f("knock") / PropLib.shove_mass(rec["form"])
	_let_push(rec, _slides_on(rec["form"], kick), main.Knock.MAX_TIME)
	_sent_off(rec, impulse)
	# (a blast throws it up as well, and a ball pops up by itself: that long in the air isn't floating)
	var up := maxf(impulse.y, 0.0) * GameRules.f("knock") / PropLib.shove_mass(rec["form"])
	var pull: float = main.Knock.GRAVITY
	if Bounce.bounces(rec["form"]):
		up += Bounce.lift_most(rec["form"], kick)
		pull = Bounce.pull(rec["form"])
	rec["bounce_until"] = maxf(float(rec.get("bounce_until", 0.0)), now() + 2.0 * up / pull + 0.5)
	_throws_up(rec, rec["pos"].y + up * up / (2.0 * pull) + RAISED_SPARE, up / pull)
	if id == 1:
		main.online_shoved(impulse)
	else:
		s_shoved.rpc_id(id, impulse)


# Something loose was shoved, there and so hard (main.gd _tell_shove, the same words for a real prop and for somebody who looks like one).
# Whoever isn't told where somebody is (_states_for) doesn't hear of that one's shoves either.
func tell_shove(thing: Node, at: Vector3, push: Vector3) -> void:
	var whose := peer_of(thing)
	var is_minion: bool = whose == 0 and not thing.is_in_group("prop")
	var wait := maxf(_wait_for(_key_of(thing)), _theirs)
	for id in _client_ids():
		if id == _knows or only_to != 0 and id != only_to:
			continue
		if peers[id]["in_round"] and not (whose != 0 and _hidden_from(id, whose, _kept_dark(id)) or is_minion and _kept_dark(id)):
			_say_fx(id, "shoved", [at, push], wait)


# ...and on every screen: is it anybody we see? Whoever is nearest to there sets off at once, as a real prop does (shove_seen.gd), if no real one is
# nearer still.
func shoved_there(at: Vector3, push: Vector3) -> void:
	if _theirs > 0.0:
		var this_round := round_seed
		get_tree().create_timer(_theirs, true, true).timeout.connect(func() -> void:
			if round_seed == this_round:
				shoved_there(at, push))
		return
	var nearest: Node3D = null
	var least := INF
	for r in remotes.values():
		if is_instance_valid(r):
			r.shoved_there(at, push)
			var off: float = r.off_from(at)
			if off < least:
				least = off
				nearest = r
	if nearest != null and least < nearest.may_be_off() and not main.prop_within(at, least):
		nearest.sets_off(push)


# An instrument sounds there (main.gd _jingle: the same words, whoever it is). Is it somebody we see disguised as one? Then it is heard as they
# are seen to go (knock_heard.gd rings): at once where the shove sets them off here (shove_seen.gd), else the word of it is here long before that. false: nobody's, or a real one's. That sounds at once, as it goes.
func knocked_there(number: int, at: Vector3, take: int) -> bool:
	var them := remotes.values().filter(func(r) -> bool: return is_instance_valid(r) and r.lies_there(at) and main.Works.number(r.form) == number)
	if them.is_empty():
		return false
	var twins := []   # [a real one that lies there as well, where, whether it is going already]: it may be that one
	for p in main.props:
		if is_instance_valid(p) and p.is_in_group("prop") and p.global_position.distance_to(at) < 2.0 and main.Works.number(str(p.get_meta("prop_type", ""))) == number:
			twins.append([p, p.global_transform, p.has_node("Knock")])
	var ring := {"heard": false, "alone": them.size() == 1, "twins": twins,
			"sound": func() -> void: main.Works.jingle(main.fx_parent(), number, at, take)}
	for r in them:
		r.rings(ring)
	return true


# The same for somebody's minion: its owner's game has it. false: that is no minion of a joined player's.
func shove_minion(node: Node3D, impulse: Vector3) -> bool:
	var owner := _minion_owner(node.eid) if node is RemotePlayer else 0
	if owner == 0:
		return false
	var m: Dictionary = minions[owner]
	m["held_told"] = now() + HELD_TOLD
	var kick := Vector2(impulse.x, impulse.z).length() * GameRules.f("knock") / PropLib.shove_mass(m["form"])
	_let_push(m, _slides_on(m["form"], kick), main.Knock.MAX_TIME)
	_sent_off(m, impulse)
	s_minion_shoved.rpc_id(owner, impulse)
	return true


@rpc("authority", "call_remote", "reliable")
func s_minion_shoved(impulse: Vector3) -> void:
	if impulse.is_finite() and is_instance_valid(main.player.minion):
		main.player.minion.shove(impulse.limit_length(30.0))


@rpc("authority", "call_remote", "reliable")
func s_shoved(impulse: Vector3) -> void:
	if impulse.is_finite():
		main.online_shoved(impulse.limit_length(30.0))


# Pull a demon somewhere (vacuum, kick), drain Hatred, lock skills.
func affect_node(node: Node3D, target: Vector3, hatred_drain: float, lockout: float, label: String) -> void:
	var id := 1 if node == main.player else (_peer_for_eid(node.eid) if node is RemotePlayer else 0)
	if id == 0 or not peers.has(id):
		return
	var rec: Dictionary = peers[id]
	if rec["role"] != "demon" or not rec["in_round"]:
		return   # (the hit that came with it has just caught them: an angel now, at the angels' start)
	var t := now()
	rec["hatred"] = maxf(rec["hatred"] - hatred_drain, -50.0)
	rec["locked_until"] = maxf(rec["locked_until"], t + lockout)
	rec["grace_until"] = t + 1.3     # they're about to move fast: not cheating
	_let_push(rec, Vector2(target.x - rec["pos"].x, target.z - rec["pos"].z).length(), 1.3)
	_throws_up(rec, maxf(target.y, rec["pos"].y) + RAISED_SPARE, 1.3)
	_landed(rec)
	if id == 1:
		main.online_affected(target, hatred_drain, lockout, label)
	else:
		s_affected.rpc_id(id, target, hatred_drain, lockout, label)


@rpc("authority", "call_remote", "reliable")
func s_affected(target: Vector3, hatred_drain: float, lockout: float, label: String) -> void:
	main.online_affected(target, hatred_drain, lockout, label.substr(0, 20))


func send_fx(kind: String, args: Array, except_id: int) -> void:
	var wait := maxf(_late, _theirs) if kind == "jingle" else 0.0
	var key := "p%d" % int(args[0]) if kind in ["knock", "prop_rest"] else ""
	if key != "":
		wait = _wait_for(key)
		if kind == "prop_rest":
			_late_for[key] = minf(float(_late_for.get(key, 0.0)), now() + SwingGate.SEEN_LATE)   # (till that word is out)
	for id in _client_ids():
		if id == _knows and kind == "knock" or only_to != 0 and id != only_to:
			continue   # (they have had it already, _touched; or it is for one of them)
		if kind == "prop_rest" and peers[id].get("touching", {}).has(key):
			continue   # (on their screen it is on its way again already, by a touch that we have yet to act on: where it ends up then, they'll hear)
		if id != except_id and peers[id]["in_round"] and not kept_from(id, kind):
			_say_fx(id, kind, args, wait)


# Only to whoever is within `reach` m of args[0] (main.gd broadcast_near).
func send_fx_near(kind: String, args: Array, reach: float, except_id: int) -> void:
	for id in _client_ids():
		if id != except_id and peers[id]["in_round"] and not kept_from(id, kind) \
				and (peers[id]["pos"] as Vector3).distance_to(args[0]) <= reach:
			s_fx.rpc_id(id, kind, args)


func send_fx_to(id: int, kind: String, args: Array) -> void:
	if peers.has(id) and peers[id]["in_round"]:
		s_fx.rpc_id(id, kind, args)


# These say where a demon is, or was: not for an angel whose screen is still dark.
const OF_DEMONS := ["guise", "hound", "teleport", "teleport_out", "teleport_in", "sparkle", "minion_pop"]

func kept_from(id: int, kind: String) -> bool:
	return kind in OF_DEMONS and peers.has(id) and _kept_dark(id)


func send_fx_team(team: String, kind: String, args: Array) -> void:
	for id in _client_ids():
		if peers[id]["in_round"] and peers[id]["role"] == team:
			s_fx.rpc_id(id, kind, args)


# Someone just switched sides: show them their new team's power-ups.
func _show_team_powerups(id: int) -> void:
	var team: String = peers[id]["role"]
	for it in main.powerups.lying_around(team):
		if id == 1:
			main.fx("powerup", it)
		else:
			s_fx.rpc_id(id, "powerup", it)


@rpc("authority", "call_remote", "reliable")
func s_fx(kind: String, args: Array) -> void:
	main.fx(kind, args)


# ---------------- ping and the Tab roster ----------------

# Round-trip time in milliseconds, as measured by the network library (or by
# room_peer.gd, through the relay or Steam).
func ping_to(id: int) -> int:
	if multiplayer.multiplayer_peer is RoomPeer:
		return multiplayer.multiplayer_peer.ping_to(id)
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null:
		return -1
	var ep := enet.get_peer(id)
	if ep == null:
		return -1
	return int(ep.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))


# Everybody's ping goes in the host's log with each round (Dec 26: after a playtest with friends far away, nothing said what
# theirs had been). Looked at once every SCOREBOARD_RATE s while a round is on. Through the relay the highest can be a
# game that stood still for a moment, not the line; the average is the one to go by.
func _note_pings() -> void:
	if not phase in ["hiding", "hunting"]:
		return
	for id in _client_ids():
		var ms := ping_to(id)
		if ms < 0 or not peers[id]["in_round"]:
			continue
		var p: Array = peers[id].get_or_add("pings", [0, 0, ms, ms])   # how many, their sum, lowest, highest
		p[0] += 1
		p[1] += ms
		p[2] = mini(p[2], ms)
		p[3] = maxi(p[3], ms)


# "Ben 212 ms (180 to 340)", and starts afresh; "" if nothing was measured.
func _pings_said(rec: Dictionary) -> String:
	var p: Array = rec.get("pings", [])
	rec.erase("pings")
	return "" if p.is_empty() else "%s %d ms (%d to %d)" % [rec["name"], roundi(float(p[1]) / p[0]), p[2], p[3]]


func _log_pings() -> void:
	var said := _client_ids().map(func(id): return _pings_said(peers[id])).filter(func(t): return t != "")
	if not said.is_empty():
		print("[host] pings this round, average (lowest to highest): " + ", ".join(said))
		if _room != null:
			print("[host] most from any player so far: " + _room.limits.most_said())


# Our own ping to the host (the host itself has none).
func my_ping() -> int:
	return 0 if is_host else ping_to(1)


# A ping till their game itself has answered: with its slow pictures, which the ping shown leaves out (relay_line.gd).
func _answer_from(id: int) -> int:
	if multiplayer.multiplayer_peer is RoomPeer:
		return multiplayer.multiplayer_peer.answer_from(id)
	return ping_to(id)


# Roster rows: name, side, ping, skills, caught-this-round, is-you, is-host.
# Deliberately NO entity ids or positions: knowing who's a demon is fine,
# knowing which prop they are is not.
func _scoreboard_for(viewer: int) -> Array:
	var rows := []
	for id in peers:
		var rec: Dictionary = peers[id]
		rows.append([rec["name"], rec["role"] if rec["in_round"] else "",
				0 if id == 1 else ping_to(id),
				rec["loadout"][rec["role"]].map(func(k): return Skills.label(k)).filter(func(l): return l != "-") \
						if rec["in_round"] else [],
				rec["redeemed"],
				id == viewer, id == 1])
	return rows


func _send_scoreboards() -> void:
	main.online_scoreboard(_scoreboard_for(1))
	for id in _client_ids():
		s_scoreboard.rpc_id(id, _scoreboard_for(id))


@rpc("authority", "call_remote", "reliable")
func s_scoreboard(rows: Array) -> void:
	main.online_scoreboard(rows)


# ---------------- other players' bodies ----------------

# Wipe every name we know (switching sides: only the new roster may fill them in).
func forget_names() -> void:
	for eid in remotes:
		remotes[eid].set_name_for_teammate("")


func _get_or_make_remote(eid: int) -> RemotePlayer:
	if remotes.has(eid):
		return remotes[eid]
	var r := RemotePlayer.new()
	r.eid = eid
	r.game = self
	r.name = "Remote_%d" % eid
	if looks.has(eid):
		r.outfit = looks[eid]
	main.add_child(r)
	remotes[eid] = r
	return r


func _remove_remote(eid: int) -> void:
	if remotes.has(eid):
		remotes[eid].queue_free()
		remotes.erase(eid)


func _clear_remotes() -> void:
	for eid in remotes:
		remotes[eid].queue_free()
	remotes.clear()
	_removed.clear()


# ---------------- building together (Creative, online) ----------------
# The host opens a Creative Session with visitors and everyone goes into Creative on the same map.
# The host's editor holds the real map. Builders send small edits (editor.gd's _diff_ops); the
# host checks each one (a real piece, not someone else's selected piece, one shrine, not too many
# pieces, not too fast, and only from players allowed to build), applies it, and passes it on.
# Anything it refuses, it puts right on that builder's screen. Whoever joins can only look around until the host lets them build
# (a click beside their name), unless the host lets everybody (guests_build).

const BUILD_MAX_OPS := 400          # edits in one message
const BUILD_MSGS_PER_SEC := 30      # messages a second, at most, from one builder
const BUILD_CAM_RATE := 10.0        # where-everyone-is updates a second

var build_can := {}                 # host: peer -> allowed to build
var build_claims := {}              # host: peer -> the piece id they have selected
var build_cams := {}                # host: peer -> [position, Vector2(pitch, yaw)]
var build_colors := {}              # host: peer -> colour number
var _build_window := {}             # host: peer -> [window start, messages in it]
var _build_cam_accum := 0.0
var build_refused := 0              # host: edits refused (for tests)


# What the host clicked holds until the room closes, also for somebody who leaves and comes back. (Never by address: a house shares one.)
var _let_build := {}                # host: key -> what the host clicked for them

func may_build(id: int) -> bool:
	return id == 1 or build_can.get(id, false)


func _may_at_first(id: int) -> bool:
	if id == 1:
		return true
	for k in peers[id].get("keys", []):
		if _let_build.has(k):
			return _let_build[k]
	return guests_build


# Host: everybody may build, those here included (but nobody the host has made view-only). Off: whoever has been let keeps it.
func set_guests_build(on: bool) -> void:
	guests_build = on
	for id in _client_ids():
		if on and build_can.has(id) and not build_can[id] and _may_at_first(id):
			_build_let(id, true)


# Host: has somebody else that map open in Creative? Then it says so.
func build_locked(file: String) -> bool:
	var holder := MapData.lock_holder(file)
	if holder != "":
		main.alert("%s has that map open in Creative right now, so it's locked.\nAsk %s to open a Creative Session with visitors, and join it.\n(If %s has closed the game, a copy may still be running hidden on that PC: end Halos & Horns in Task Manager there.)" % [holder, holder, holder], 12.0)
	return holder != ""


# Host: everyone into Creative, on the lobby's map.
func start_building() -> void:
	if not is_host or phase != "lobby":
		return
	if build_locked(main.map_path):
		return
	phase = "building"
	_after_round = false
	vote.reset()
	build_claims.clear()
	build_cams.clear()
	for id in peers:
		if not build_can.has(id):
			build_can[id] = _may_at_first(id)
		_build_color(id)
	if not is_same(main.map_data, _built):   # (else it is the one built last, whatever file it is in)
		_map_opened(main.map_path)
	main.begin_building_host()
	for id in _client_ids():
		_send_build_start(id)
	var looking := _client_ids().filter(func(id): return not build_can[id]).map(func(id): return peers[id]["name"])
	if not looking.is_empty():
		main.editor.visitors(looking)
	_broadcast_lobby()
	print("[host] building together")


func _build_color(id: int) -> int:
	if not build_colors.has(id):
		build_colors[id] = build_colors.size()
	return build_colors[id]


func _send_build_start(id: int) -> void:
	peers[id].erase("has_map")   # (Creative shows them a bare copy of the ground: the round's map must go again after)
	s_build_start.rpc_id(id, pack_map(MapData.to_text(main.editor.map)), may_build(id))
	_say_copy(id)


@rpc("authority", "call_remote", "reliable")
func s_build_start(packed: Array, allowed: bool) -> void:
	var m := _their_map(unpack_map(packed))
	if m.is_empty():
		return
	main.online_build_start(m, allowed)


# Host: done building (or off to a test round). The map goes back to the lobby, ready to play (or save).
func build_end(for_a_test := false) -> void:
	if not is_host or phase != "building":
		return
	phase = "lobby"
	build_claims.clear()
	main.end_building_host(for_a_test)
	_built = main.map_data
	for id in _client_ids():
		send_map(id)
		s_build_end.rpc_id(id)
	_broadcast_lobby()
	print("[host] done building")


@rpc("authority", "call_remote", "reliable")
func s_build_end() -> void:
	main.online_build_end()


# Host: try the map out: back to the lobby and straight into a round.
func build_test_play() -> void:
	if not is_host or phase != "building":
		return
	build_end(true)
	test_round = true
	start_round()
	main._stand_in = 4   # (the host starts the test under where Creative's camera was: main._stand_under_view)


# Host: our own player stands here now (a test round started from Creative's camera).
func host_stand_at(pos: Vector3) -> void:
	if is_host and peers.has(1) and pos.is_finite():
		_place(peers[1], pos)


var test_round := false   # host: this round is a test from building together (short hiding; back to building after)
# Playing on your own (Ted, Nov 26): the host can start a round alone, on the team they pick. Someone joining
# mid-round restarts it with them, unless the host keeps their round going (then they join the other team).
var solo_role := "demon"
var solo_round := false
var _solo_waiting := []    # joined during a solo round, waiting on the host's choice
const SOLO_RESTART_IN := 6.0


# Host: stop a real round early (Esc, "End the round: back to the lobby"; Ted, Dec 3: stopping mid-round used
# to mean leaving, which took him "all the way out of the Lobby"). Everyone goes back to the room's lobby, as
# at the end of a round (the clients' s_back_to_lobby), and the room stays open.
func host_stop_round() -> void:
	if not is_host or test_round or not phase in ["hiding", "hunting", "ended"]:
		return
	for owner in minions.keys():
		_minion_gone(owner, true)
	_back_to_lobby()


# Host: stop the test round early (Esc, "Back to Creative") and everyone goes back to building.
func build_test_stop() -> void:
	if not is_host or not test_round:
		return
	if phase in ["hiding", "hunting", "ended"]:
		for owner in minions.keys():
			_minion_gone(owner, true)
		_back_to_lobby()
	test_round = false
	start_building()


# Ours: send our edits (the host applies its own directly).
func build_send_ops(ops: Array) -> void:
	if ops.is_empty():
		return
	if is_host:
		_build_broadcast(1, ops)
		return
	for text in ops_texts(ops):
		c_build_ops.rpc_id(1, text)


# Edits as the messages to send them in: no more than BUILD_MAX_OPS in one, nor than one packet holds (the relay carries
# 250 KB; whole pieces in the thousands, a town moved at once, came to more, and none of it arrived).
const BUILD_CUT_AT := 150000    # characters: a new message from here on
const BUILD_MAX_TEXT := 200000  # ...and the longest the host takes

static func ops_texts(ops: Array) -> PackedStringArray:
	var out := PackedStringArray()
	var part := PackedStringArray()
	var size := 0
	for op in ops:
		var s := JSON.stringify(op)
		if not part.is_empty() and (part.size() >= BUILD_MAX_OPS or size + s.length() > BUILD_CUT_AT):
			out.append("[" + ",".join(part) + "]")
			part.clear()
			size = 0
		part.append(s)
		size += s.length() + 1
	if not part.is_empty():
		out.append("[" + ",".join(part) + "]")
	return out


func _build_broadcast(author: int, ops: Array) -> void:
	for text in ops_texts(ops):
		for id in _client_ids():
			if id != author:
				s_build_ops.rpc_id(id, text)


@rpc("any_peer", "call_remote", "reliable")
func c_build_ops(text: String) -> void:
	if not is_host:
		return
	var id := _asks_few("build", 2.0 * BUILD_MSGS_PER_SEC, 6.0 * BUILD_MSGS_PER_SEC)   # (over that it isn't even read)
	if not peers.has(id) or phase != "building" or text.length() > BUILD_MAX_TEXT * 5:
		return   # (so much isn't even read)
	var t := now()
	var w: Array = _build_window.get(id, [t, 0])
	if t - w[0] > 1.0:
		w = [t, 0]
	w[1] += 1
	_build_window[id] = w
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_ARRAY:
		return
	if w[1] > BUILD_MSGS_PER_SEC or not may_build(id) or parsed.size() > BUILD_MAX_OPS or text.length() > BUILD_MAX_TEXT:
		_build_refuse(id, parsed, "too fast" if w[1] > BUILD_MSGS_PER_SEC else ("view-only" if not may_build(id) else "too many edits at once"))
		return
	var ok := []
	var refused := []
	_weight = -1.0
	# (each checked just before it is made, so the next check sees it; the map is redrawn once, after the last. One at a
	# time, a group deleted from a big map held the host up for seconds.)
	main.editor.apply_remote(parsed, func(op) -> Dictionary:
		var c := _build_check(id, op)
		(refused if c.is_empty() else ok).append(op if c.is_empty() else c)
		return c)
	if not ok.is_empty():
		_build_broadcast(id, ok)
	if not refused.is_empty():
		_build_refuse(id, refused, "")


# How heavy the map being built together is (map_cost.gd), while one message of edits is looked at. Only added up when an edit
# makes it heavier: moving things about costs nothing.
var _weight := -1.0   # (-1: not added up yet)


# Does this edit (a cleaned one) leave the map light enough for everybody? If so, it counts.
func _light_enough(op: Dictionary) -> bool:
	var map: Dictionary = main.editor.map
	var more := 0.0
	if op["o"] == "set":
		if op["k"] == "random_props":
			more = (float(op["v"]) - float(map.get("random_props", 0))) * MapCost.KINDS["prop"]
	else:
		var i: int = main.editor.index_of(op["id"])
		more = (MapCost.piece(op["p"]) if op["o"] == "put" else 0.0) - (MapCost.piece(map["pieces"][i]) if i >= 0 else 0.0)
	if more > 0.0:
		if _weight < 0.0:
			_weight = MapCost.of(map)
		if _weight + more > MapCost.MOST:
			return false
	if _weight >= 0.0:
		_weight += more
	return true


# Host: is this edit fine? Returns it, cleaned, or {} if not.
func _build_check(id: int, op) -> Dictionary:
	var fine := _build_fine(id, op)
	return fine if fine.is_empty() or _light_enough(fine) else {}


func _build_fine(id: int, op) -> Dictionary:
	if typeof(op) != TYPE_DICTIONARY:
		return {}
	var ed = main.editor
	match op.get("o"):
		"set":
			var v = MapData.clean_setting(op.get("k"), op.get("v"))
			if v == null:
				return {}
			return {"o": "set", "k": op["k"], "v": v}
		"put":
			var p := MapData.clean_piece(op.get("p"))
			var pid: String = p.get("id", "")
			if p.is_empty() or pid == "" or pid != str(op.get("id", "")) or _build_claimed_by_other(id, pid):
				return {}
			var i: int = ed.index_of(pid)
			if i < 0 and ed.map["pieces"].size() >= MapData.MAX_PIECES:
				return {}
			if MapData.GroundBlock.is_cloud(p) and MapData.clouds_in(ed.map["pieces"], pid) >= MapData.GroundBlock.CloudBank.MAX_PER_MAP:
				return {}   # (so many walk-through clouds a map)
			if p["type"] in ["shrine", "angel_spawn", "demon_spawn"]:
				for q in ed.map["pieces"]:
					if q["type"] == p["type"] and q.get("id", "") != pid:
						return {}   # one of each
			if i >= 0 and ed.map["pieces"][i]["type"] != p["type"] and ed.map["pieces"][i]["type"] in ["angel_spawn", "demon_spawn"]:
				return {}   # a start can't be turned into something else
			return {"o": "put", "id": pid, "p": p}
		"del":
			var pid := str(op.get("id", ""))
			var i: int = ed.index_of(pid)
			if i < 0:
				return {"o": "del", "id": pid}   # already gone: fine
			if _build_claimed_by_other(id, pid) or ed.map["pieces"][i]["type"] in ["angel_spawn", "demon_spawn"]:
				return {}
			return {"o": "del", "id": pid}
	return {}


func _build_claimed_by_other(id: int, pid: String) -> bool:
	for other in build_claims:
		if other != id and build_claims[other] == pid:
			return true
	return false


# Host: tell a builder how things really are, for the edits we didn't accept.
func _build_refuse(id: int, ops: Array, why: String) -> void:
	build_refused += ops.size()
	var ed = main.editor
	var fix := []
	var seen := {}
	for op in ops:
		if typeof(op) != TYPE_DICTIONARY:
			continue
		if op.get("o") == "set" and op.get("k") in MapData.SETTING_KEYS:
			fix.append({"o": "set", "k": op["k"], "v": ed.map.get(op["k"], [])})
			continue
		var pid := str(op.get("id", ""))
		if pid == "" or seen.has(pid):
			continue
		seen[pid] = true
		var i: int = ed.index_of(pid)
		fix.append({"o": "put", "id": pid, "p": ed.map["pieces"][i]} if i >= 0 else {"o": "del", "id": pid})
	for text in ops_texts(fix):
		s_build_ops.rpc_id(id, text)
	print("[host] refused %d of %s's edits%s" % [ops.size(), peers[id]["name"], (" (" + why + ")") if why != "" else ""])


@rpc("authority", "call_remote", "reliable")
func s_build_ops(text: String) -> void:
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_ARRAY or main.editor == null or main.editor.map.is_empty():
		return
	_weight = -1.0
	var over := [false]
	main.editor.apply_remote(parsed, func(said):
		var op := _edit_told(said)
		over[0] = over[0] or not op.is_empty() and not _light_enough(op)
		return null if over[0] or op.is_empty() else op)
	if over[0]:
		main.online_disconnected(MapCost.TOO_HEAVY)


# An edit the host tells us of, cleaned ({}: none).
func _edit_told(op) -> Dictionary:
	if typeof(op) != TYPE_DICTIONARY:
		return {}
	match op.get("o"):
		"set":
			var v = MapData.clean_setting(op.get("k"), op.get("v"))
			return {"o": "set", "k": op["k"], "v": v} if v != null else {}
		"put":
			var p := MapData.clean_piece(op.get("p"))
			return {"o": "put", "id": p["id"], "p": p} if p.get("id", "") != "" else {}
		"del":
			return {"o": "del", "id": str(op.get("id", ""))}
	return {}


# Host: opened another map or started a new one: everyone gets it.
func build_reset() -> void:
	if not is_host or phase != "building":
		return
	build_claims.clear()
	_map_opened(main.editor.path)
	var text := pack_map(MapData.to_text(main.editor.map))
	for id in _client_ids():
		s_build_map.rpc_id(id, text)
		_say_copy(id)


@rpc("authority", "call_remote", "reliable")
func s_build_map(packed: Array) -> void:
	var m := _their_map(unpack_map(packed))
	if not m.is_empty() and main.editor != null:
		main.editor.load_shared(m)


# Selecting a piece claims it. The host says no if someone else has it.
func build_claim(pid: String) -> void:
	if is_host:
		_take_claim(1, pid)
	else:
		c_build_claim.rpc_id(1, pid)


@rpc("any_peer", "call_remote", "reliable")
func c_build_claim(pid: String) -> void:
	if not is_host:
		return
	var id := _asks()
	if peers.has(id) and phase == "building" and pid.length() <= 24:
		_take_claim(id, pid)


func _take_claim(id: int, pid: String) -> void:
	if pid == "":
		build_claims.erase(id)
		return
	if _build_claimed_by_other(id, pid) or not may_build(id):
		build_claims.erase(id)
		if id == 1:
			main.editor.claim_denied(pid)
		else:
			s_build_denied.rpc_id(id, pid)
		return
	build_claims[id] = pid


@rpc("authority", "call_remote", "reliable")
func s_build_denied(pid: String) -> void:
	if main.editor != null:
		main.editor.claim_denied(pid)


# Host: let someone build, or make them view-only.
func build_set_can(id: int, allowed: bool) -> void:
	if not is_host or not peers.has(id) or id == 1:
		return
	for k: String in peers[id].get("keys", []):
		if not k.begins_with("ip:"):
			_let_build[k] = allowed
	_build_let(id, allowed)


func _build_let(id: int, allowed: bool) -> void:
	build_can[id] = allowed
	if not allowed:
		build_claims.erase(id)
	if phase == "building":
		s_build_can.rpc_id(id, allowed)
	print("[host] %s %s" % [peers[id]["name"], "can build" if allowed else "is view-only"])


@rpc("authority", "call_remote", "reliable")
func s_build_can(allowed: bool) -> void:
	if main.editor != null:
		main.editor.set_can_edit(allowed)


# ---- who may save a copy of the map that is built here (Ted, Dec 27: "per person, per map") ----
# Only whom the host has let, with a click beside their name: building it isn't enough, nor is guests_build. A yes is for the map that is open
# (it goes along when the host saves that one under another name) and holds till the room closes, known again as in _let_build.
var _let_save := {}      # host: key, or the peer itself -> {the map's number: true}
var _map_no := 0         # host: the number of the map that is open...
var _map_nos := {}       # ...and those of the files opened in this room
var _built = null        # host: the lobby's map, if it is the one built last


func may_save(id: int) -> bool:
	return id == 1 or peers.has(id) and _save_keys(id).any(func(k) -> bool: return _let_save.get(k, {}).has(_map_no))


func _save_keys(id: int) -> Array:
	return [id] + peers[id].get("keys", []).filter(func(k: String) -> bool: return not k.begins_with("ip:"))


# Host: let someone save a copy of this map, or take that back.
func build_set_save(id: int, allowed: bool) -> void:
	if not is_host or not peers.has(id) or id == 1:
		return
	for k in _save_keys(id):
		if allowed:
			_let_save.get_or_add(k, {})[_map_no] = true
		else:
			_let_save.get(k, {}).erase(_map_no)
	if phase == "building":
		_say_copy(id)
	print("[host] %s %s" % [peers[id]["name"], "can save a copy of this map" if allowed else "can't save a copy of this map"])


# Host: another map is open. One without a file is new each time.
func _map_opened(file: String) -> void:
	_map_no = _map_nos.get(file, 0)
	if _map_no == 0:
		_map_no = 1 + RandomNumberGenerator.new().randi()
		if file != "":
			_map_nos[file] = _map_no


# Host: the open map has been saved here. What its old file holds is another map from now on.
func build_saved(file: String) -> void:
	for f in _map_nos.keys():
		if _map_nos[f] == _map_no:
			_map_nos.erase(f)
	_map_nos[file] = _map_no


func _say_copy(id: int) -> void:
	your_copy.rpc_id(id, _map_no, may_save(id))


# (Named to come last, as still_here.)
@rpc("authority", "call_remote", "reliable")
func your_copy(no: int, allowed: bool) -> void:
	if main.editor != null:
		main.editor.host_lets_keep(no, allowed)


# Where we're looking from (so the others see our marker).
func build_send_cam(pos: Vector3, rot: Vector2) -> void:
	if is_host:
		build_cams[1] = [pos, rot]
	else:
		c_build_cam.rpc_id(1, pos, rot)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func c_build_cam(pos: Vector3, rot: Vector2) -> void:
	if not is_host:
		return
	var id := _asks()
	if not peers.has(id) or phase != "building" or not pos.is_finite() or not rot.is_finite():
		return
	build_cams[id] = [pos.clamp(Vector3.ONE * -1000.0, Vector3.ONE * 1000.0), rot]


func _build_tick(delta: float) -> void:
	_build_cam_accum += delta
	if _build_cam_accum < 1.0 / BUILD_CAM_RATE:
		return
	_build_cam_accum = 0.0
	if _room != null:
		for id in _client_ids().filter(may_build):
			_room.limits.may_build(id, Time.get_ticks_msec())   # (a big edit is a big message)
	var all := []
	for id in peers:
		var cam: Array = build_cams.get(id, [Vector3(0, 20, 30), Vector2.ZERO])
		all.append([id, peers[id]["name"], cam[0], cam[1], build_claims.get(id, ""), _build_color(id), may_build(id)])
	var others := func(viewer): return all.filter(func(e): return e[0] != viewer)
	if main.editor != null:
		main.editor.apply_builders(others.call(1))
	for id in _client_ids():
		s_builders.rpc_id(id, others.call(id))


@rpc("authority", "call_remote", "unreliable_ordered")
func s_builders(list: Array) -> void:
	if main.editor != null and main.editor.online:
		main.editor.apply_builders(list)


# ---------------- earned looks (unlocks, v0.13.0: progress.gd, unlocks.gd) ----------------
# The host counts every player's XP and, after the round, sends each player their own award only (s_award, to that
# player alone). It says nothing about anyone else: no names, no teams, no "who was a demon". Only online rounds with
# Progress.MIN_PLAYERS or more players count (no solo round, no test round from Creative; practice is never here).

var _xp_t0 := 0.0
var _xp_ok := false
var _nobody_won := false   # (_check_round_over: the last demon or angel was lost, not beaten)
var _xp_note := ""   # the round-end screen's "No XP this round..." line ("" when the round pays)


func _xp_begin(ids: Array) -> void:
	_nobody_won = false
	_xp_t0 = now()
	_xp_ok = Progress.round_counts(ids.size(), test_round, solo_round)
	_xp_note = "" if _xp_ok else Progress.no_xp_note(ids.size(), test_round, solo_round)
	for id in ids:
		_xp_join(peers[id])


func _xp_join(rec: Dictionary) -> void:
	rec["xp_from"] = now()
	rec["xp_catches"] = 0
	rec["xp_role"] = rec["role"]


func _xp_caught(by: int, id: int) -> void:
	if by != id and peers.has(by) and peers[by]["role"] == "angel":
		peers[by]["xp_catches"] = int(peers[by].get("xp_catches", 0)) + 1


func _xp_awards() -> void:
	if not _xp_ok:
		return
	_xp_ok = false
	var secs := now() - _xp_t0
	if secs <= 0.0:
		return
	var angels_won := _demons_left() == 0
	for id in peers:
		var rec: Dictionary = peers[id]
		if not rec["in_round"] or not rec.has("xp_from"):
			continue
		var demon_now: bool = rec["role"] == "demon"
		var won: bool = not _nobody_won and ((angels_won and not demon_now and not rec["redeemed"]) or (not angels_won and demon_now))
		var a := Progress.round_award((now() - float(rec["xp_from"])) / secs, secs, won, int(rec.get("xp_catches", 0)),
				str(rec.get("xp_role", rec["role"])), demon_now)
		if a.is_empty():
			continue
		if id == 1:
			_xp_take(a)
		else:
			s_award.rpc_id(id, a)
			if _silent(id):
				rec["owed"] = a   # (crashed: they get it when they're back, _come_back)


@rpc("authority", "call_remote", "reliable")
func s_award(a: Dictionary) -> void:
	_xp_take(a)


func _xp_take(a: Dictionary) -> void:
	var shown := Unlocks.take_award(a)
	if shown.is_empty():
		return
	print("[xp] +%d XP (%s)" % [int(shown["xp"]), ", ".join(shown["lines"].map(func(l): return "%s %d" % [l[0], l[1]]))])
	VoucherPanel.show_award(main, shown)
