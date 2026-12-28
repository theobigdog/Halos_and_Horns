# The game's side of Steam: finding the plugin (GodotSteam), starting it, and setting its lines up. Nothing here runs until
# somebody plays over Steam, and without the plugin or without Steam running the game is the same as ever: start() says no,
# and `trouble` says why.
#
# The plugin and Valve's own library aren't in this repository. They're looked for in a folder "steam" beside the game's
# .exe (steam.gdextension and the library files it names); HH_STEAM_PLUGIN names that file somewhere else, for tests.
extends RefCounted

const APP_ID := 480   # Valve's app for trying things out ("Spacewar"), till this game has a number of its own

# Valve's names for the settings, from steamnetworkingtypes.h.
const SEND_BUFFER := 9
const SEND_RATE_MIN := 10
const SEND_RATE_MAX := 11
const TIMEOUT_INITIAL := 24
const TIMEOUT_CONNECTED := 25
const RECEIVE_BUFFER := 47
const RECEIVE_MESSAGES := 48
const DIRECT_ROUTES := 104

const SETTINGS := {
	DIRECT_ROUTES: 0,             # everything through Steam's relay: players never see each other's address
	# Bytes a second to each player. Steam doesn't feel for what a line can take: it sends at this rate. (Its own 256 KB/s
	# made a big map take a second. A first guess: more would flood a slow upload.)
	SEND_RATE_MIN: 1024 * 1024,
	SEND_RATE_MAX: 1024 * 1024,
	SEND_BUFFER: 4 * 1024 * 1024,      # (Steam's own half a MB is two big maps)
	# What waits for a game that stands still. (Steam's own 1000 messages are half a minute of one player's positions.)
	RECEIVE_BUFFER: 8 * 1024 * 1024,
	RECEIVE_MESSAGES: 20000,
	TIMEOUT_INITIAL: 40000,       # ms: the host may be standing still over a big map when somebody knocks
	TIMEOUT_CONNECTED: 25000,     # ms: about as patient as the relay (relay_protocol.gd DROP_AFTER_MSEC)
}

static var steam: Object = null
static var trouble := ""


# Is this the game as Steam hands it out? (The "Steam" presets in export_presets.cfg say so, never whether Steam happens to
# be running.) Then rooms are on Steam and nowhere else, nobody plays by address, and updates are Steam's (updater.gd).
static func is_build() -> bool:
	return _build


static var _build := OS.has_feature("steam")   # (only ever set by tests: from source there is no such feature)


# Is there nothing on the command line but what goes with playing over Steam? Any other option means a test or a tool, and
# main.gd then builds a map in one go, stays out of full screen and offers no Tutorial (main._played_by_hand). It has to be asked:
# --steam used to count as one, and the first game over Steam stood still for 12.6 s on a big map (Dec 26).
# Steam itself starts the game with "+connect_lobby <number>" for an invite somebody accepted.
static func only_steam(args: PackedStringArray) -> bool:
	var i := 0
	while i < args.size():
		if args[i] == "+connect_lobby":
			i += 2
		elif args[i] == "--steam" or args[i].begins_with("--steam="):
			i += 1
		else:
			return false
	return true


static func start() -> bool:
	if steam != null:
		return true
	_find_plugin()
	if not Engine.has_singleton("Steam"):
		trouble = "This copy of the game came without its Steam files."
		return false
	var s := Engine.get_singleton("Steam")
	var r: Dictionary = s.steamInitEx(APP_ID, false)
	match int(r.get("status", -1)):
		0:
			pass
		2:
			trouble = "Steam isn't running. Start it, sign in, and try again."
			return false
		3:
			trouble = "Steam is out of date. Let it update itself, and try again."
			return false
		_:
			trouble = "Steam didn't let the game in. Is it running, and are you signed in? (%s)" % str(r.get("verbal", "no reason given"))
			return false
	for what: int in SETTINGS:
		if not s.setGlobalConfigValueInt32(what, SETTINGS[what]):
			push_warning("[steam] couldn't set %d to %d" % [what, SETTINGS[what]])
			if what == DIRECT_ROUTES:   # (never go on with players' addresses showing)
				s.steamShutdown()
				trouble = "Steam couldn't be set up safely."
				return false
	s.initRelayNetworkAccess()   # (it takes a few seconds to find the nearest relay: the sooner the better)
	s.initAuthentication()
	steam = s
	trouble = ""
	return true


# What Steam calls us ("": it isn't running).
static func my_name() -> String:
	return str(steam.getPersonaName()) if steam != null else ""


# Never inside one of Steam's own signals: that crashes.
static func stop() -> void:
	if steam != null:
		steam.steamShutdown()
		steam = null


static func _find_plugin() -> void:
	if Engine.has_singleton("Steam"):
		return
	var at := OS.get_environment("HH_STEAM_PLUGIN") if OS.is_debug_build() else ""
	if at == "":
		at = OS.get_executable_path().get_base_dir().path_join("steam/steam.gdextension")
	if FileAccess.file_exists(at):
		var how := GDExtensionManager.load_extension(at)
		if how != GDExtensionManager.LOAD_STATUS_OK:
			push_warning("[steam] the plugin at %s didn't load (%d)" % [at, how])
