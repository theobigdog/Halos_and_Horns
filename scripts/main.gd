# Halos & Horns: menu, the test map, the HUD, practice mode, and the screens
# around online play (online rules themselves live in net_game.gd).
#   Practice: single player. Angel side hunts 3 test demons; demon side is a sandbox.
#   Online: one player hosts, friends join with a room code (through the relay
#   server) or by address. Mobification rules.
extends Node3D

const PropLib = preload("res://scripts/prop_library.gd")
const Player = preload("res://scripts/player.gd")
const Unstick = preload("res://scripts/unstick.gd")
const ThrowStart = preload("res://scripts/throw_start.gd")   # (where what is thrown starts: never past a wall)
const TeleportSpot = preload("res://scripts/teleport_spot.gd")   # (where a Teleport lands: with room for the body they have)
const BotDemon = preload("res://scripts/bot_demon.gd")
const Sfx = preload("res://scripts/sfx.gd")
const FlySound = preload("res://scripts/fly_sound.gd")
const Blessings = preload("res://scripts/blessings.gd")
static var Taunts: GDScript:
	get:
		if Taunts == null:
			Taunts = load("res://scripts/taunts.gd")
		return Taunts
const Moderation = preload("res://scripts/moderation.gd")
const Progress = preload("res://scripts/progress.gd")
const Facts = preload("res://scripts/menu_facts.gd")   # (what the menu wants of scripts that are read behind it)
static var NetGame: GDScript:   # (no round needs it)
	get:
		if NetGame == null:
			NetGame = load("res://scripts/net_game.gd")
		return NetGame
const EffectIcons = preload("res://scripts/effect_icons.gd")
const HudRelics = preload("res://scripts/hud_relics.gd")   # (the gauges and skill icons on the play screen)
const SkillIcon = preload("res://scripts/hud_skill_icon.gd")
const SkillPictures = preload("res://scripts/skill_pictures.gd")
static var SkillFx: GDScript:   # (what everyone sees and hears of a skill: the Tutorial's too)
	get:
		if SkillFx == null:
			SkillFx = load("res://scripts/skill_fx.gd")
		return SkillFx
static var Arrivals: GDScript:   # (out of the sky, out of the ground: Dec 31)
	get:
		if Arrivals == null:
			Arrivals = load("res://scripts/arrivals.gd")
		return Arrivals
const HeatHaze = preload("res://scripts/heat_haze.gd")
const Aura = preload("res://scripts/aura.gd")
const RelayProtocol = preload("res://relay/relay_protocol.gd")
# Drew's relay server. (relay_protocol.gd names it saucer.drewburr.com, after his
# game; it's the same server, and Drew asked games to use this name.)
const RELAY_HOST := "relay.drewburr.com"
const Effects = preload("res://scripts/effects.gd")
const Switches = preload("res://scripts/switches.gd")
const ByTheClock = preload("res://scripts/by_the_clock.gd")
const Skills = preload("res://scripts/skills.gd")
static var Cherub: GDScript:
	get:
		if Cherub == null:
			Cherub = load("res://scripts/cherub.gd")
		return Cherub
static var Fire: GDScript:
	get:
		if Fire == null:
			Fire = load("res://scripts/fire.gd")
		return Fire
static var Minion: GDScript:
	get:
		if Minion == null:
			Minion = load("res://scripts/minion.gd")
		return Minion
const PowerUps = preload("res://scripts/powerups.gd")
const WaterSheet = preload("res://scripts/water_sheet.gd")
const SetBonuses = preload("res://scripts/set_bonuses.gd")   # (full-set team bonuses: Dec 17)
const Keybinds = preload("res://scripts/keybinds.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
static var PropAnimSounds: GDScript:
	get:
		if PropAnimSounds == null:
			PropAnimSounds = load("res://scripts/prop_anim_sounds.gd")
		return PropAnimSounds
const CloudStep = preload("res://scripts/cloud_step.gd")
static var Bouncy: GDScript:
	get:
		if Bouncy == null:
			Bouncy = load("res://scripts/bouncy.gd")
		return Bouncy
const Models = preload("res://scripts/models.gd")
static var Shrine: GDScript:
	get:
		if Shrine == null:
			Shrine = load("res://scripts/shrine.gd")
		return Shrine
const MapData = preload("res://scripts/map_data.gd")
const MapCost = preload("res://scripts/map_cost.gd")
var _editor_gd: GDScript = null   # (editor.gd: one of the biggest scripts, read when Creative is opened, or behind the menu)
static var SenseCherub: GDScript:
	get:
		if SenseCherub == null:
			SenseCherub = load("res://scripts/sense_cherub.gd")
		return SenseCherub
const Bodies = preload("res://scripts/bodies.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
const CacheGuard = preload("res://scripts/cache_guard.gd")
const OffMain = preload("res://scripts/off_main.gd")
const KeptShaders = preload("res://scripts/kept_shaders.gd")
const MapCache = preload("res://scripts/map_cache.gd")
const Finished = preload("res://scripts/finished_pieces.gd")
static var MapPieces: GDScript:
	get:
		if MapPieces == null:
			MapPieces = load("res://scripts/map_pieces.gd")
		return MapPieces
const PropsAhead = preload("res://scripts/props_ahead.gd")
const ShaderAhead = preload("res://scripts/shader_ahead.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const LooksAhead = preload("res://scripts/looks_ahead.gd")
const SafeFile = preload("res://scripts/safe_file.gd")
const ClosingLog = preload("res://scripts/closing_log.gd")
const Graphics = preload("res://scripts/graphics.gd")
const Lamp = preload("res://scripts/lamp.gd")
static var Portal: GDScript:
	get:
		if Portal == null:
			Portal = load("res://scripts/portal.gd")
		return Portal
static var MapFx: GDScript:
	get:
		if MapFx == null:
			MapFx = load("res://scripts/map_fx.gd")
		return MapFx
static var PowerLinks: GDScript:   # (powerables, Ted Dec 10)
	get:
		if PowerLinks == null:
			PowerLinks = load("res://scripts/power_links.gd")
		return PowerLinks
static var Rides: GDScript:
	get:
		if Rides == null:
			Rides = load("res://scripts/rides.gd")
		return Rides
const Decor = preload("res://scripts/decor.gd")
static var GroundBlock: GDScript:
	get:
		if GroundBlock == null:
			GroundBlock = load("res://scripts/ground_block.gd")
		return GroundBlock
static var Terrain: GDScript:
	get:
		if Terrain == null:
			Terrain = load("res://scripts/terrain.gd")
		return Terrain
static var Drape: GDScript:
	get:
		if Drape == null:
			Drape = load("res://scripts/drape.gd")
		return Drape
static var BonkBonus: GDScript:   # (a good game of Whack-an-Imp)
	get:
		if BonkBonus == null:
			BonkBonus = load("res://scripts/bonk_bonus.gd")
		return BonkBonus
const HoundForm = preload("res://scripts/hound_form.gd")
static var SlowGround: GDScript:   # (lava and holy water)
	get:
		if SlowGround == null:
			SlowGround = load("res://scripts/slow_ground.gd")
		return SlowGround
const GroundMix = preload("res://scripts/ground_mix.gd")
const Kits = preload("res://scripts/prop_kits.gd")   # (and every script that is read behind the menu)
static var HollowBuildings: GDScript:
	get:
		if HollowBuildings == null:
			HollowBuildings = load("res://scripts/hollow_buildings.gd")
		return HollowBuildings
static var LightDim: GDScript:   # (a lamp's Brightness: Dec 21)
	get:
		if LightDim == null:
			LightDim = load("res://scripts/light_dim.gd")
		return LightDim
static var Backdrop: GDScript:
	get:
		if Backdrop == null:
			Backdrop = load("res://scripts/backdrop.gd")
		return Backdrop
const MapBarrier = preload("res://scripts/map_barrier.gd")   # (the map's edge, seen only up close: Dec 14)
const SnowTracks = preload("res://scripts/snow_tracks.gd")
const RoofMap = preload("res://scripts/roof_map.gd")
const SlimeTrail = preload("res://scripts/slime_trail.gd")
const FrostingSplat = preload("res://scripts/frosting_splat.gd")
const Music = preload("res://scripts/music.gd")
static var Knock: GDScript:
	get:
		if Knock == null:
			Knock = load("res://scripts/knock.gd")
		return Knock
static var StartSpots: GDScript:
	get:
		if StartSpots == null:
			StartSpots = load("res://scripts/start_spots.gd")
		return StartSpots
static var Settle: GDScript:   # (where props come to rest: Dec 21)
	get:
		if Settle == null:
			Settle = load("res://scripts/prop_settle.gd")
		return Settle
const HeldUp = preload("res://scripts/held_up.gd")
static var HoopCheer: GDScript:   # (a basket)
	get:
		if HoopCheer == null:
			HoopCheer = load("res://scripts/hoop_cheer.gd")
		return HoopCheer
static var Works: GDScript:   # (what a knocked instrument says)
	get:
		if Works == null:
			Works = load("res://scripts/choir_works.gd")
		return Works
# The current map's layout (filled in by load_map from the map file).
var map_data := {}
var map_path := ""
var world_root: Node3D           # everything the map file built (rebuilt when the map changes)
var _barrier: Node3D             # the map edge's shimmer (map_barrier.gd), inside world_root
var editor                       # Creative mode (made the first time it's opened)
var _editor_map := {}            # the last map built in Creative (reopened next time)
var building_online := false     # in Creative with everyone (net_game.gd's "building together")
var SHRINE_POS := Vector3(0, -1000, 0)   # the map's one shrine (far away if it has none)
var BOUNCIES := []               # permanent bouncy spots
var ONE_USE_BOUNCIES := []       # one-use bouncy spots (they come back each round)
var ONE_USE_LOOKS := []          # ...and their colours
var SUPER_BOUNCIES := []         # super-bouncy spots
var PORTALS := []                # the map's portals, linked up (portal.gd from_pieces)
var PLACED_PROPS := []           # [type, position, rotation] of props placed by hand
const MapDeal = preload("res://scripts/map_deal.gd")
var _laid_out := []              # ...as this round has them: some maps deal theirs anew each time (map_deal.gd)
static var Vortex: GDScript:
	get:
		if Vortex == null:
			Vortex = load("res://scripts/vortex.gd")
		return Vortex
static var Projectile: GDScript:
	get:
		if Projectile == null:
			Projectile = load("res://scripts/projectile.gd")
		return Projectile
static var BlessingSounds: GDScript:
	get:
		if BlessingSounds == null:
			BlessingSounds = load("res://scripts/blessing_sounds.gd")
		return BlessingSounds
const Updater = preload("res://scripts/updater.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const TeamLean = preload("res://scripts/team_lean.gd")   # (team ahead: Dec 13)
const LookBackups = preload("res://scripts/look_backups.gd")   # (saved looks kept safe: Dec 14)
const Inventory = preload("res://scripts/owned_page.gd")

const HIDE_TIME := 3.0     # s, only when testing a map from Creative (Nov 21: no waiting around). Practice has none (Dec 25); online: the lobby's
const HUNT_TIME := 180.0
const BOT_COUNT := 3
var PROP_COUNT := 45            # random props each round (from the map)
var MAP_HALF := 28.0
var EDGE: RefCounted = MapData.MapEdge.new()   # where the play area ends, square or not: ask this, not MAP_HALF (map_edge.gd)
var ANGEL_SPAWN := Vector3(0, 0.1, -24)
var DEMON_SPAWN := Vector3(0, 0.1, 0)
# The player's saved choices. Automated runs (the test suites and the bots all run headless, and no player
# does) keep theirs in a file of their own, started fresh each run: they used to save over the player's own
# name, room code, skills and outfits every time the tests ran on this PC.
static var SETTINGS_PATH := "user://settings.cfg"

enum State { LOBBY, HIDING, HUNTING, ENDED }

var mode := "menu"           # menu, practice, online
var state: State = State.LOBBY
var time_left := 0.0
var role := "angel"          # practice starts on the side that has a full round to play
var bots_left := 0           # demons left (test demons in practice, players online)
var my_health := 1.0         # online demons: fraction of health left (same fraction in every form)
var loadout := Skills.DEFAULTS.duplicate(true)   # your chosen skills (saved)
var props: Array = []        # this round's map props, by index (same on every computer)
var cherubs := {}           # cherub id -> Cherub node (visuals, everyone)
var _auth_cherubs := {}     # cherub id -> {pos, until, alarmed} (decider only)
var _cherub_counter := 0
var fires := {}              # fire id -> Fire node (everyone; angels check if they're standing in one)
var _fire_counter := 0
var powerups                 # power-up drops and pickups (powerups.gd)
var bouncies := {}            # one-use bouncy id -> node (this round)
var _pours := {}             # decider: who is pouring Liquid Fire: key -> {node, until, last, n}
var _puddles := {}           # decider: id -> {pos, r, until}
var _powders := {}           # decider: id -> {pos, r, from, until, got: angels it has gone off on}
var _pool_count := 0
var _pool_tick := 0.0
var _auth_fires := {}        # decider: fire id -> {owner, pos, lit_at, until} (who earns Hatred from it)
var _naughty_tick := 0.0
var _cherub_check := 0.0
var _possessions := {}       # who possesses which prop: user key -> prop index (decider only)
var relics: HudRelics           # health, sprint, Hatred / Blessing, the skills and their keys
var _hud_keys := ["", "", ""]   # the binds of skill 1, skill 2 and melee, looked up twice a second
var _cd_whole := {}             # skill id -> how long its running cooldown was when it began
var disguise_label: Label      # top left: the prop a demon looks like
var map_name_label             # ...and under it the map and who made it (hud_map_name.gd)
var bonus_label: Label
var powerup_label: Label
var effect_icons                 # the top-right row of effect icons (effect_icons.gd)
var my_aura: Node3D              # our own power-up aura, as others see it (aura.gd)
var _in_chains := false   # Righteous Chains have hold of us
var _sense_bubble: MeshInstance3D
var _sense_cherub: Node3D          # Cherub Sense: the little cherub dangling above our head
var _sense_sound_time := 0.0
var _bonus_time := 0.0
var shrine: Node3D
var shrine_panel: PanelContainer
var _shrine_buttons := []       # the two OptionButtons for the current side
var _shrine_pick := ["", ""]
var _shrine_elapsed := 0.0      # seconds since this swap started
var _shrine_done := false       # picked and confirmed; waiting out the rest of the 3 s
var _shrine_waiting := false    # opened as an angel waiting for the hunt (anywhere, at once)
var _shrine_status: Label
var _shrine_look: GridContainer  # your saved wardrobe looks, as pictures, put on with the swap (Ted, Nov 26; Dec 2)
var _shrine_look_pick = null     # the one picked (an outfit), or null: keep what you're wearing
var _shrine_cards := {}          # picture key -> its TextureRect, while the picture is being made
var _shrine_row: HBoxContainer
var _shrine_preview              # the big picture of you (Wardrobe.Preview): what you wear, or the look you've picked
var outfit_thumbs                # pictures of outfits for the wardrobe and the shrine (outfit_thumbs.gd)
var _was_at_shrine := false   # just walked up to the shrine: show how to use it
var chat_box: VBoxContainer     # recent chat lines, bottom left
var chat_edit: LineEdit
var chat_team_only := false
# Text size for everything (menus, HUD, Creative): the whole 2D layer is scaled. Settings, or Ctrl + / Ctrl - anywhere.
const UI_SCALES := [0.8, 0.9, 1.0, 1.15, 1.3, 1.5, 1.75, 2.0, 2.5]
var ui_scale := 1.0
var _scroll_panels := []         # [ScrollContainer, its contents]: panels that scroll when too tall for the screen
var chat_font_size := 22         # Settings: how big chat text is (each player picks their own; was 17)
var fps_label: Label            # (Settings: "Show FPS", off by default; Ted, Nov 26)
var _fps_tick := 0.0
var lobby_log: Array = []        # the lobby's own: [{who, text, color}], the last 60 lines (menu_lobby.gd shows them)
var _chat_lines := []           # [Label, seconds left on screen]
var white_rect: ColorRect        # Blinding Powder: the white, and the world coming back
var heat_rect: ColorRect         # Hellfire screen distortion
var hold_bar: ColorRect          # "returning to demon form" progress, under the crosshair
var hold_fill: ColorRect
var player: Player
var net: Node = null
# The version is the GitHub release tag, stamped into the build by release-builds.yml.
# Run from source, or built by hand, it's "dev".
var game_version: String = ProjectSettings.get_setting("application/config/version", "dev")
var game_build := 0          # the same version as one number (0.4.1 -> 401); only equal builds can play together
var updater: Updater          # checks GitHub for a newer version (see updater.gd)
var autobot: Node = null
var round_root: Node3D
var rng := RandomNumberGenerator.new()
var structures: Array = []   # each: [Vector2 center, float keep-clear radius]; a court [center, 0.0, half its size, its turn undone]
var used_spots: Array = []
var lobby_names: Array = []
var scoreboard_rows: Array = []   # Tab roster, from the host

var status_label: Label
var hint_label: Label
var controls_label: Label
var center_label: Label
var blind_rect: ColorRect
# Angels' hiding-phase wait (Ted, Nov 25: "something fun or silly to do", and the mouse was stuck captured
# behind the black screen): Whack-an-Imp on top of the blindfold, with the mouse free.
static var WaitingGame: GDScript:
	get:
		if WaitingGame == null:
			WaitingGame = load("res://scripts/waiting_game.gd")
		return WaitingGame
const NextRound = preload("res://scripts/next_round.gd")   # (between rounds: the countdown, who is ready, Ready)
var waiting_game: Control
var _blind_was := false
var hurt_rect: ColorRect
var crosshair: Label
var _toast_time := 0.0
var _hitmarker_time := 0.0
var _hurt_time := 0.0
var _sounds := {}             # name -> AudioStreamPlayer
var _fly_sound: FlySound
var taunt_label: Label
var hud_layer: CanvasLayer
var _taunt_label_time := 0.0

# ---- the menus (Dec 28): the main menu, the lobby, Esc and every page behind them. menu_frame.gd holds them, main keeps what they set ----
var menus                          # menu_frame.gd
var menu_pages := {}               # the files with the pages, by the names in setup() below: "play" (menu_play.gd), "lobby", "info", "rules", "wardrobe" ...
var players_panel                  # menu_pages["players"]: mute, report, and for the host kick, ban and lock
var my_name := ""                  # what the others see (saved, but for one that is Steam's)
var name_is_steams := false
var join_address := ""             # a room code, or an address (saved)
var join_port := str(Facts.PORT)   # ...and its port, or the one we host on (saved)
var joining := ""                  # on the way into a room: which ("" once the host has answered)
var host_phase := "lobby"          # what the host's game is at, as the lobby was told
var waiting_for := 0               # host: the round was started, but so many games are still building the map
# A host's own settings (saved under [host]).
var hide_secs: float = HostSets.TIMES["hide"][0]
var hunt_secs: float = HostSets.TIMES["hunt"][0]
var idle_secs: float = HostSets.TIMES["idle"][0]   # angels who haven't moved or looked around for this long are kicked (0: never; demons never are)
var auto_next := true              # the next round starts by itself...
var auto_secs := float(Facts.NEXT_SECS)   # ...after so many seconds
var next_map_how: int = MapVote.VOTE     # MapVote.PICK, VOTE or SURPRISE
var guests_build := false          # Creative with visitors: may they?
var host_direct := false           # friends join by our address, not with a room code
var _public_ip := ""
var _room_code := ""          # the relay room code (the host's, or the one we joined with)
var room_label: Label          # ...and small, under the ping, while you play (Ted, Dec 21)
var _relay_override := ""     # --relay=HOST[:PORT]
const SteamApi = preload("res://scripts/steam_api.gd")
var _steam_way := "on" if SteamApi.is_build() else ""   # rooms are on Steam ("on": Steam's own build, or --steam), or by a plain address (a test on one PC)
var _settings := ConfigFile.new()
var ping_label: Label
var scoreboard_panel: PanelContainer
var _scoreboard_auras: VBoxContainer   # under the roster: the set bonuses in play this round
var _scoreboard_columns := {}     # "angel"/"demon" -> GridContainer
var _scoreboard_titles := {}
var _scoreboard_footer: Label
var _ping_timer := 0.0
var graphics: Graphics          # sky, lighting and the graphics quality setting
var music: Music               # the soundtrack (music.gd)
const SettingsPages = preload("res://scripts/settings_pages.gd")
var _music_volume := SettingsPages.MUSIC
var _sound_volume := SettingsPages.SOUND
# Game rules (game_rules.gd): Standard, or the player's own Custom set (saved). The host's count online.
var rules_custom := GameRules.standard()
var rules_use_custom := false
var _solo_popup: Control          # host alone: someone joined mid-round
var _solo_label: Label
var _solo_until := 0.0


func _ready() -> void:
	add_to_group("main_game")   # (projectiles report demon hits here)
	held_up.main = self
	add_child(held_up)
	add_child(mouse_hold)
	get_tree().set_auto_accept_quit(false)   # (the window's X goes through close_game)
	if ClosingLog.on():
		get_tree().create_timer(ClosingLog.WAITING_AT).timeout.connect(ClosingLog.last_time)   # (did an earlier game get stuck as it closed?)
	if DisplayServer.get_name() == "headless":
		SETTINGS_PATH = "user://settings_headless.cfg"
		Moderation.BANS_PATH = "user://bans_headless.cfg"
		Moderation.ID_PATH = "user://player_id_headless.txt"
		Moderation.REPORTS_DIR = "user://reports_headless"
		SafeFile.forget(SETTINGS_PATH)
	elif ("-s" in OS.get_cmdline_args() or "--script" in OS.get_cmdline_args()) and not OS.has_feature("template"):
		# A windowed tool run that loads the game (the render tools): it reads a copy of your settings and saves only to
		# that copy (Dec 14). It used to save into the real file: a hidden 64 px render window could make perf.gd step
		# the graphics down, and quitting wrote whatever the tool had changed, saved looks included.
		SETTINGS_PATH = "user://settings_tool.cfg"
		SafeFile.forget(SETTINGS_PATH)
		var yours := ConfigFile.new()
		if SafeFile.load_config(yours, "user://settings.cfg"):
			SafeFile.save_config(yours, SETTINGS_PATH)
	if DisplayServer.get_name() != "headless":
		# (The loading screen gets frames between the steps below; nothing of the game runs until they're all done.
		# boot.gd put it up and hands it over; a tool that loads main.tscn itself gets one here.
		# Headless (the tests) never awaits: _boot_step returns at once and all of this runs in one go.)
		if loading == null:
			loading = LoadingScreen.new()
			add_child(loading)
		_loading_up(true)
		for f in [set_process, set_physics_process, set_process_input, set_process_unhandled_input]:
			f.call(false)
		_boot_ms = Time.get_ticks_msec()
		# (Dec 17, RL "even longer to load": the map behind the loading screen was drawn for its frames, and that
		# first draw built ~300 graphics pipelines for a view nobody sees: half a second with the pipeline cache,
		# ~15 s without it. The 3D view stays off until the title screen or a lobby takes over, below.)
		get_viewport().disable_3d = true
	await _boot_step(0.5, 0.52, "start")
	Kits.read_on()   # (half of the scripts: they no longer hold up the menu, and what follows here wants none of them, so they may begin: a round is there 0.25 s sooner if somebody presses at once)
	if DisplayServer.get_name() == "headless":
		Kits.read_a_rounds()   # (from source only)
	_build_fps_label()
	var numbers := Updater.version_numbers(game_version)
	while numbers.size() < 3:   # "dev" has no numbers and "0.4" has two: the rest count as 0
		numbers.append(0)
	game_build = numbers[0] * 10000 + numbers[1] * 100 + numbers[2]
	print("[game] version %s on %s" % [game_version, OS.get_name()])   # (whose log is this? report.gd)
	rng.randomize()
	_setup_input()
	graphics = Graphics.new()
	add_child(graphics)
	music = Music.new()
	add_child(music)
	await _boot_step(0.52, 0.55, "map")
	_first_map(_map_can_wait())
	await _boot_step(0.55, 0.6, "player")
	_build_hud()
	_build_sounds()
	player = Player.new()
	player.role = role
	add_child(player)
	player.held = _map_can_wait()   # (no ground yet: load_map lets go)
	player.threw.connect(func(kind): _play("throw_" + kind))
	player.form_changed.connect(func(): _play("possess"))
	player.form_changed.connect(_animate_hint)
	player.form_changed.connect(func():
		if mode == "online" and net:
			net.on_local_form())
	player.animate_pressed.connect(_on_animate)
	player.door_pressed.connect(func(at: Vector3): if net: net.on_local_door(at))
	player.hit_confirmed.connect(_on_hit_confirmed)
	player.taunted.connect(_on_taunted)
	player.bounced.connect(func(): _play("bounce"))
	player.scared.connect(func(): _toast("FEAR! You run for your life!", Skills.fear_time()))
	player.powerup_taken.connect(func(kind):
		_play("powerup")
		if kind == "vanish":
			_play("vanish_on")   # (it and the next in our own ears alone: nobody else may learn of it)
		_toast(PowerUps.LABELS.get(kind, kind) + "!", 1.5))
	player.vanish_over.connect(func():
		if role == "demon" and (state == State.HIDING or state == State.HUNTING):
			_play("vanish_off"))
	player.hatred_bonus.connect(func(amount, reason):
		bonus_label.text = "+%d Hatred: %s" % [int(round(amount)), reason]
		_bonus_time = 2.5)
	player.launched.connect(_on_player_launched)
	player.bumped.connect(_on_player_bumped)
	player.no_room.connect(func(): _toast("No room to change here!", 1.5))
	player.no_landing.connect(func(): _toast("No room for you there!", 1.5))
	player.guised.connect(func(on: bool): _toast("You look like an angel. Nobody gets hurt by what you throw." if on else "You look like yourself again!", 2.5 if on else 1.5))
	player.no_minion_room.connect(func(): _toast("No room for your Minion there!", 1.5))
	player.cant_possess.connect(func(): _toast("That one can't be possessed. You can still copy it!", 2.0))
	player.cant_copy.connect(func(): _toast("That one can't be copied.", 2.0))
	player.hit_taken.connect(_on_player_hit_taken)
	player.skill_used.connect(_on_player_skill)
	player.pick_minion_form = random_map_prop_type
	player.teleport_dest = teleport_dest
	player.minion_spot = minion_spot
	powerups = PowerUps.new()
	powerups.main = self
	add_child(powerups)
	player.melee_used.connect(_on_player_melee)
	player.leapt.connect(_on_player_leapt)
	player.released_possessed.connect(_on_player_released)
	await _boot_step(0.6, 0.63, "menus")
	_build_chat()
	next_round = NextRound.new()
	next_round.main = self
	menus = MenuFrame.new()
	menus.setup(self, PAGES)
	players_panel = menu_pages["players"]
	_build_wardrobe()
	_build_shrine_panel()
	get_viewport().size_changed.connect(_fit_panels)
	hud_layer.add_child(next_round)
	var vote_bar := preload("res://scripts/kick_vote_bar.gd").new()
	vote_bar.main = self
	hud_layer.add_child(vote_bar)
	await _boot_step(0.63, 0.7, "settings")
	_load_settings()
	Models.grime_material()
	GroundMix.globals()
	graphics.CloudBank.globals()
	ShaderAhead.globals()   # (all the game-wide values shaders look at are there)
	if DisplayServer.get_name() != "headless":
		_use_steam_name()
	report = Report.new()
	report.main = self
	add_child(report)
	var watch := Standstill.new()
	watch.main = self
	watch.name = "Standstill"
	add_child(watch)
	if _map_can_wait():
		_map_later = "waiting"   # (made behind the menu, on a worker: _map_work, below)
		MapCache.read_ahead()
		_map_may_in = loading == null
		_map_first = loading != null
	else:
		_open_remembered_map()
	_show_menu("")
	if loading != null:
		await _boot_step(0.7, 0.97, "title")
		title_screen = TitleScreen.new()
		title_screen.main = self
		add_child(title_screen)
		title_screen.open()
		await _boot_step(0.97, 1.0, "settle")
	_handle_command_line()
	updater = Updater.new()
	add_child(updater)
	updater.changed.connect(menu_pages["play"].update_told)
	updater.check(game_version)
	if loading != null:
		for f in [set_process, set_physics_process, set_process_input, set_process_unhandled_input]:
			f.call(true)
		get_viewport().disable_3d = title_screen != null and title_screen.showing()   # (the command line may have gone on)
		_finish_loading()
	booted = true
	ShaderAhead.go(false)
	boot_done.emit()
	_behind_menu()


# What no menu needs, but the title's set, the map or a round: begun once the menu is there. Up to Dec 31 it was made before that, and the scripts that go with it were read for it:
# two seconds of every start. Each waits for its own script (prop_kits.gd reads them, in this order) instead of having the menu stand still for it.
func _behind_menu() -> void:
	if _map_later == "waiting":
		_map_work()
	if DisplayServer.get_name() == "headless":
		_round_hud()
		_shrine_picture()
		return
	while Kits.coming("title_stage"):
		await get_tree().process_frame
	if _closing:   # (closed in its first second: nothing new to wait for)
		return
	if title_screen != null:
		title_screen.build_stage()
	while Kits.reading():
		await get_tree().process_frame
	if _closing:
		return
	_round_hud()
	FxWarmup.shaders(player.camera)
	Taunts.warm_up()   # (synthesized in the background, so the first taunt doesn't stall the game)
	PropAnimSounds.warm_up()
	FxWarmup.sounds()   # (stomp, Hellfire and Vacuum Orb sounds: Ted, Nov 26, near 1 s freezes)
	while Kits.coming("wardrobe"):
		await get_tree().process_frame
	if not _closing:
		_shrine_picture()


# ---- the opening (Dec 10): loading_screen.gd while the game starts, then title_screen.gd behind the main menu ----
const LoadingScreen = preload("res://scripts/loading_screen.gd")
const FrameProbe = preload("res://scripts/frame_probe.gd")
const Standstill = preload("res://scripts/standstill.gd")
static var PlainFirst: GDScript:
	get:
		if PlainFirst == null:
			PlainFirst = load("res://scripts/plain_first.gd")
		return PlainFirst
const TitleScreen = preload("res://scripts/title_screen.gd")
const TitleArt = preload("res://scripts/title_art.gd")
# What the menu is made of, read along with this script, on the loader's thread. By load() in _ready they took 0.43 s of the main thread: once this script is read, the
# engine has let go of everything the 14 preload themselves, and goes through each of those again for every one of them (389,000 words; Dec 31).
const MenuFrame = preload("res://scripts/menu_frame.gd")
const PAGES := {"play": preload("res://scripts/menu_play.gd"), "lobby": preload("res://scripts/menu_lobby.gd"), "players": preload("res://scripts/players_panel.gd"),
		"rules": preload("res://scripts/menu_rules.gd"), "maps": preload("res://scripts/menu_maps.gd"), "realm": preload("res://scripts/menu_realm.gd"), "wardrobe": preload("res://scripts/menu_wardrobe.gd"),
		"info": preload("res://scripts/menu_info.gd"), "credits": preload("res://scripts/menu_credits.gd"), "settings": preload("res://scripts/menu_settings.gd"), "report": preload("res://scripts/menu_report.gd"), "box27": preload("res://scripts/menu_box27.gd")}
const Report = preload("res://scripts/report.gd")
const CharacterRig = preload("res://scripts/character_rig.gd")   # (body_builder.gd loads it for the player's own body)
signal boot_done                    # _ready has finished (a windowed _ready waits between its steps)
var booted := false
var loading: CanvasLayer = null      # the loading screen, while it's up (never headless)
var title_screen: CanvasLayer = null # the title screen's backdrop and logo (never headless)
var _boot_ms := 0
# The loading screen does not wait for the title's 3D set (Dec 25: it did, for up to 6 s of every start): the menu comes up over
# the splash picture, which is that same set, and the set fades in when it's ready (title_screen.gd).


# A loading screen is up (or gone). The main thread has little else to do, so it answers the worker for most of a frame
# (off_main.gd; not while the game starts: then the menu is what somebody waits for). And physics stands still: it shares its sums out over the engine's thread pool and waited there behind
# the pipelines being made, up to 6.5 s in one frame (Dec 20). Nobody is playing.
var _still := false
var _still_in := ""             # (the mode it began in)

func _loading_up(on: bool) -> void:
	_still = on
	_still_in = mode
	OffMain.serve_ms = 14.0 if on and booted else 3.0
	FirstDraw.hurry = on
	_rest_physics()


# (Also in the menu, on a graphics card that has to make everything first: as long as that goes on. A picture asks for a whole lot at once, and the very next thing the engine does is a step of
# the physics. To rest only once something was on its way was a step too late: 1 to 2 s each time, Dec 31.)
var _resting := false
func _rest_physics() -> void:
	var rest := _still or mode == "menu" and state == State.LOBBY and not watching() and (FirstDraw.on_the_way() > 0 or FirstDraw.paced and FirstDraw.watching())
	if rest != _resting:
		_resting = rest
		PhysicsServer3D.set_active(not rest)


# One startup step done: the loading screen gets a frame (two were a quarter of a second in all, on a screen with 60 pictures a second). Headless: nothing, no wait.
func _boot_step(done: float, until: float, what: String) -> void:
	FrameProbe.note("")
	if loading == null:
		FrameProbe.note("boot " + what)
		return
	print("boot: %s at %d ms%s" % [what, Time.get_ticks_msec() - _boot_ms, " (the engine started %d ms before)" % _boot_ms if what == "start" else ""])
	loading.step(done, what, until)
	await get_tree().process_frame
	FrameProbe.note("boot " + what)


# The game is ready: the loading screen fades into the title screen (or into whatever the command line started). The
# sounds made in the background (taunts, effects) carry on behind the menu (Dec 18: this used to wait up to 8 s for them).
func _finish_loading() -> void:
	print("boot: ready at %d ms" % (Time.get_ticks_msec() - _boot_ms))
	var screen := loading
	if loading != null:
		loading.note_took()
		loading.finish()
		loading = null
		_loading_up(false)
		if title_screen != null and title_screen.visible:
			title_screen.take_over(screen)
	# (before the waits below: behind them a new player got the warning about flashing light 13 to 15 s after the menu, or was in a game by then. Nobody can press
	# anything before it now, and its first picture is drawn while the loading screen still covers it)
	if _map_can_wait():   # (somebody playing: no tool, no test, nothing asked for on the command line)
		_first_words()
		if not report.crashed.is_empty():
			offer_report()
	var token := _map_token
	# (one lot of new shaders at a time: only a start without last run's waits for the title's set. Else the worker takes the map and
	# the set turn about, and once somebody waits for the map it has the worker to itself: title_screen.paused)
	while FirstDraw.bare and not _map_hurry and title_screen != null and not title_screen.built():
		await get_tree().process_frame
	while is_instance_valid(screen) and not _map_hurry:   # (the fade first)
		await get_tree().process_frame
	_map_may_in = true


# ---- the map you last played, built behind the menu (Ted, Dec 18: "The loading screen still just takes too long")
# 16-20 s of every start went on building the map picked last, which the title screen then covers: it has a set of its
# own, and a guest plays the host's map anyway. Now the game starts on the small built-in map; once the menu is up,
# and only while nobody touches the mouse or keys, _map_work has a worker make the pieces (that is where the time
# goes; map_cache.gd keeps the slow parts on disk), then puts them into the map a few a frame.
# Leaving Creative does the same. Practice or Host pressed before it's done: _when_map_ready puts the loading screen up for what is left.
# The making is on a worker, one piece of work at a time (off_main.gd), putting them in on the main thread.
# Runs with command line options, the render tools and headless runs build it at once, as before.
signal _map_tick                # _process lets _map_work go on for another slice
const MAP_QUIET_MS := 1200      # no input for this long before a slice (a big building can take a second)
const MAP_HURRY_US := 25000    # a slice under the loading screen (Dec 20: was 40 ms, the screen at ~20 fps at best)
var _map_later := ""            # not "" while the remembered map isn't (all) there
var _map_token := 0             # counts up when another map is loaded: the work under way stops
var _roofs_asked := 0           # counts up when the roofs must be felt out again: a search under way stops
var _map_hurry := false         # somebody is waiting for it
var _map_go := false            # its worker may make another piece (_tick_map_later, every frame)
var _map_light := false         # only the worker is at it, on a PC that has drawn the game before: it goes on while the mouse moves, as the title's set does
var _map_done := 0.0            # how far it is, 0..1
var _first_visit := false       # the graphics card has to make a good part of it first: this PC never drew it, and it wasn't made ready in the menu either
const FIRST_VISIT := 20         # ...so many of its shaders are new here (a first guess: some two seconds' work)
var _map_first := false        # (at a start) its pieces are nearly all on the disk, a moment's work: the title's set and the effects take their turn at the worker after them
var _map_may_in := true         # it may go into the world (at a start: once the menu is up)
var _map_slice := 0             # when this frame's slice started (usec)
var _map_rest := 0              # no slice before this (usec)


func _map_can_wait() -> bool:
	return DisplayServer.get_name() != "headless" and _played_by_hand()


# Somebody is playing, rather than a test or a tool running. (Playing over Steam, or by a Steam invite, is playing.)
static func _played_by_hand() -> bool:
	return SteamApi.only_steam(OS.get_cmdline_user_args()) and SETTINGS_PATH != "user://settings_tool.cfg"


func map_pending() -> bool:
	return _map_later != ""


# The menu, with something still on its way that somebody may want any moment, or with somebody at it.
const LATER_MS := 5000          # (a first guess) looks are only built for later after this long without input
func _busy_menu() -> bool:
	return mode == "menu" and _map_can_wait() and (map_pending() or title_screen != null and not title_screen.built() or not Kits.there("fx_warmup") or FxWarmup.busy
			or Time.get_ticks_msec() - Bodies.BodyBuilder.last_input_ms < LATER_MS)


func _tick_map_later() -> void:
	# (the worker reads it: set once a frame, not cleared and set again)
	_map_go = _map_later != "" and not _closing and (_map_hurry or not _map_may_in or (mode == "menu" and not menus.at("wardrobe")
			and not watching() and not menus.has_page("settings") and (_map_light or Time.get_ticks_msec() - Bodies.BodyBuilder.last_input_ms >= MAP_QUIET_MS)))
	if not _map_go:
		return
	if not _map_hurry and Time.get_ticks_usec() < _map_rest:   # (behind the menu only: under the loading screen a rest
		return                                                  # only stood the build still, Dec 20)
	_map_slice = Time.get_ticks_usec()
	FrameProbe.note("map slice")
	_map_tick.emit()
	FrameProbe.note("")
	var took := Time.get_ticks_usec() - _map_slice
	if took > 50000:
		_map_rest = Time.get_ticks_usec() + maxi(took, 300000)   # (a big building: the title moves again for a while)


func _map_slice_over() -> bool:
	if _map_later == "":
		return false   # (Creative's ground, editor._rebuild_ground: only the menu's map is let go on by _tick_map_later)
	return Time.get_ticks_usec() - _map_slice > (MAP_HURRY_US if _map_hurry else 6000)


func _drop_map_later() -> void:
	MapCache.PieceCopies.stop(booted)   # (they are at the map that was remembered)
	_map_first = false
	if _map_later == "":
		return
	_map_later = ""
	ShaderAhead.go(false)
	get_tree().create_timer(30.0).timeout.connect(func():   # (another map is coming, or Creative, which mostly opens this very one: they may want some of them)
		ShaderAhead.drop()
		if _map_later == "":
			MapCache.drop())
	_map_token += 1
	_map_tick.emit()   # (the work under way sees the new number and ends)


# `want`: this map (change_map) instead of the remembered one.
func _map_work(want := "") -> void:
	var token := _map_token
	var given: Dictionary = _host_map if want == HOST_MAP else {}
	if _map_later != FROM_HOST:   # (a round may begin before that one is all there: _host_map_now has to know)
		_map_later = "on its way"
	_map_done = 0.0
	_map_light = false
	FirstDraw.begin()
	var times := [Time.get_ticks_msec()]
	# The file first, on a background task: a shared map is on Google Drive, which may have to fetch it.
	var paths := [want] if want != "" else [str(_settings.get_value("maps", "last", "")), str(_settings.get_value("maps", "home", ""))]
	var texts := []
	var reading := BgTasks.add(func():
		for p in paths:
			texts.append(MapData.read_text(p)), "remembered map")
	while not WorkerThreadPool.is_task_completed(reading):
		await _map_tick
		if token != _map_token:
			return
	Models.entry("")   # (its catalog, read here first: the worker reads it too)
	var stay := want != "" and map_path != ""   # (one that won't open: the lobby stays on the map it has, which its guests have too)
	var here := map_path
	var read: Array = await OffMain.run(func() -> Array:
		var got := []
		for i in paths.size():
			var m: Dictionary = given if not given.is_empty() else MapData.from_text(texts[i])
			if got.is_empty() and not m.is_empty():
				got = [m, paths[i]]
		if got.is_empty():   # (none, or it is gone)
			got = [{}, ""] if stay else [MapData.load_file(MapData.BUILT_IN[0]), MapData.BUILT_IN[0]]
		got.append(1.0)
		if not got[0].is_empty() and got[1] != here:
			got[2] = Finished.expect(got[0], MapPieces.MADE_AHEAD)   # (what is on the disk of it is read, and its meshes and materials made, on threads of their own)
		return got, "remembered map", true)
	_map_first = _map_first and read[2] > 0.9 and not FirstDraw.bare   # (then the map waits for the title's set: _finish_loading)
	if token != _map_token:
		return
	var m: Dictionary = read[0]
	var path: String = read[1]
	if m.is_empty() or path == map_path:   # (already here)
		_map_later = ""
		_map_first = false
		MapCache.drop()
		ShaderAhead.note()
		_read_editor()
		return
	times.append(Time.get_ticks_msec())
	MapCache.PieceCopies.look(path, Finished.missing)   # (a map with pieces nobody has made here: copies of the game make a share, piece_copies.gd)
	_first_visit = false
	var made := {}
	_made_lots.append(made)
	# The land, the scenery and the pieces are made on a worker (Dec 20: here, one could hold the game still for 5 s, the loading screen with it).
	_map_light = not FirstDraw.bare or LooksAhead.is_ready(path)
	var far = await OffMain.run(_round_about.bind(m, true), "land and scenery", true)
	if far is Array:
		for i in 2:
			made[-i] = [null, far[i]]
	times.append(Time.get_ticks_msec())
	var n := 0
	while n < m["pieces"].size() and token == _map_token:
		if not _map_go:
			await _map_tick   # (the menu is quiet, or somebody waits for the map)
		if token == _map_token:
			var got = await OffMain.run(_warm_pieces.bind(m["pieces"], m.get("terrain", {}), m["weather"] == "snow", n, token, made), "map pieces", true)
			n = got if got is int else m["pieces"].size()   # (a script error there: the build below makes the rest)
			_map_done = 0.85 * n / m["pieces"].size()
	times.append(Time.get_ticks_msec())
	while token == _map_token and not _map_may_in:   # (the menu first)
		await get_tree().process_frame
	if token != _map_token:
		_free_made(made)
		return
	_map_light = false
	times.append(Time.get_ticks_msec())
	await _read_next("map")   # (from here on it is the main thread's work)
	if token != _map_token:
		_free_made(made)
		return
	_premade = made
	_map_in = token
	await load_map(m, path if given.is_empty() else "", true)   # (a guest has no file of it to play on or to build on)
	_free_made(made)   # (none left, unless the build was dropped)
	if token != _map_token:
		return
	times.append(Time.get_ticks_msec())
	# The round's props, each kind once (props_ahead.gd): the map's own, those the next round will scatter (its seed is
	# picked here instead of as it starts), and any other the scatter may ever bring if nobody is waiting.
	_map_light = not FirstDraw.bare or LooksAhead.is_ready(path)
	_next_seed = 0
	var sure := _next_props()   # (a guest's seed comes from the host: the map's own only)
	for scatter in [false, true]:
		var kinds := PropsAhead.left(sure, scatter)
		Finished.expect_looks(kinds)
		while not kinds.is_empty() and not (scatter and _map_hurry):
			if not _map_go:
				await _map_tick
			if token == _map_token:
				var looks = await OffMain.run(PropsAhead.make.bind(kinds, 600 if _map_hurry else 200, true), "round's props", true)
				_ahead.append_array(looks if looks is Array else [])
			if token != _map_token:
				_free_ahead()
				return
		if not scatter:
			_map_first = false
			times.append(Time.get_ticks_msec())
	while not ShaderAhead.dressed() and not PlainFirst.begun:   # (the last of its shaders)
		await get_tree().process_frame
		if token != _map_token:
			_free_ahead()
			return
	times.append(Time.get_ticks_msec())
	# Drawn once with the map as well (_draw_ahead): those this PC has never drawn. With the others that would take a second behind the
	# screen to save 0.07 s in the round.
	if _map_screen == null:
		_free_ahead()
	var looked_at := {}
	for i in range(_ahead.size() - 1, -1, -1):
		if FirstDraw.drawn(_ahead[i], null, looked_at):
			_ahead[i].free()
			_ahead.remove_at(i)
	_map_later = ""
	Finished.settle(given.is_empty())
	if given.is_empty():
		MapCache.note()
		ShaderAhead.note()
	else:   # (the next start makes this PC's own map: what that one took stays noted)
		MapCache.drop()
		ShaderAhead.drop()
	_show_map_names()
	print("boot: map \"%s\" ready behind the menu: its file %d ms, scenery %d, pieces %d, (the menu %d), into the world %d, props %d, the rest %d; %d kinds off the disk, %d kept there" % ([map_data["name"]]
			+ range(1, times.size()).map(func(i): return times[i] - times[i - 1]) + [Finished.there, Finished.written]))
	_read_editor()
	_read_movers(sure)


# What somebody pressed takes this script, and it isn't read yet: it comes next (prop_kits.gd), and the game goes on drawing till it is there.
func _read_next(name: String) -> void:
	Kits.soon(name)
	while Kits.coming(name):
		await get_tree().process_frame


# What moves this map's props: an E in a round asks for it. After what moves props at all: the engine reads one script at a time, and a round waits for those (_when_map_ready).
# In the menu and in Creative after all the others too: whoever presses Host or Creative waits for theirs (Creative came half a second later, pressed 5 s after the menu: Jan 1).
func _read_movers(placed: Array) -> void:
	while Kits.reading() or Kits.rest or Kits.at_it() and mode in ["menu", "editor"]:
		await get_tree().process_frame
	if not _closing:
		PropsAhead.read_movers(placed)


# How a map's pieces, hills and scenery are made: map_pieces.gd (the copies of the game read that one, and nothing of this).
static func _round_about(m: Dictionary, later := false) -> Array:
	return MapPieces.round_about(m, later)


static func _bare_hills(m: Dictionary, h: PackedFloat32Array) -> Node3D:
	return MapPieces.bare_hills(m, h)


static func _piece_node(p: Dictionary, terrain: Dictionary, later := false) -> Node3D:
	return MapPieces.node(p, terrain, later)


static func _make_piece(p: Dictionary, terrain: Dictionary) -> Node3D:
	return MapPieces.make(p, terrain)


# Creative's script, ready for when it's opened: read once nobody waits for anything (it takes half a second).
func _read_editor() -> void:
	if _map_hurry:
		await get_tree().create_timer(5.0).timeout
	if Kits.table("order") != null:   # (a finished game: one script at a time, and nobody who wants another meanwhile waits for more than that one)
		if mode == "menu" and not _closing and _map_screen == null:
			Kits.read_on(true)
		return
	if _editor_gd == null and mode == "menu" and not _closing and _map_screen == null:
		_editor_gd = await OffMain.run(func(): return load("res://scripts/editor.gd"), "Creative's script")
	# (then the building scripts nobody has asked for yet, one at a time on a worker: a map opened there may want any of them)
	for part: String in HollowBuildings.PARTS:
		if mode != "menu" or _closing or _map_screen != null:
			return
		await OffMain.run(func(): return HollowBuildings._part(part), "building scripts")
	# (and what draws some of the props: they come with the props of the round, but in Creative any prop may be put down next)
	for part: String in PROP_PARTS:
		if mode != "menu" or _closing or _map_screen != null:
			return
		_prop_parts.append(await OffMain.run(func(): return load("res://scripts/%s.gd" % part), "prop scripts"))


# The scripts that props' own scripts read when first asked for (acre_props.gd and so on), not before the menu.
const PROP_PARTS := [
	"prop_animator", "acre_shapes", "winter_shapes", "beach_props_shapes", "tropical_shapes", "fine_ware", "bakery_goods", "finish_street", "finish2_b17", "finish2_b18",
	"holy_lights", "fountains", "playground", "demon_den", "den_skull", "finish_kitchen_fittings", "medieval_shapes", "tool_shapes", "finish_switches", "pool_chairs",
	"pool_toys", "refined_city", "coffee_props_shapes", "coffee_props_shaders", "market_props_shapes", "carnival_props_shapes", "camera_props_shapes",
	"cutout_props_shapes", "cutout_props_shaders", "cutout_outlines",
	"beach_pieces_big",
]
var _prop_parts := []   # (held, so they stay)


var _ahead := []   # looks of the round's props, made by _map_work, waiting to be drawn once (_draw_ahead)

func _free_ahead() -> void:
	for n in _ahead:
		if is_instance_valid(n):
			n.free()
	_ahead.clear()


# The map drawn once behind the loading screen, a little at a time (first_draw.gd), in a small view from above: the round's
# first frame would otherwise wait for every pipeline it needs, just as the loading screen goes.
func _draw_ahead() -> void:
	if DisplayServer.get_name() == "headless" or world_root == null:
		return
	var view := SubViewport.new()
	view.name = "MapFirstDraw"
	view.size = Vector2i(256, 144)   # (at 16 px, glow and ambient shade had levels of no size: an engine error a frame)
	view.msaa_3d = get_viewport().msaa_3d
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = MAP_HALF * 2.4
	cam.far = 400.0
	cam.position = Vector3(0, 60, 0)
	cam.rotation.x = -PI / 2
	view.add_child(cam)
	# (everything in the game's own world: the map, and the player, the weather and the rest that hang on this node)
	var looks := Node3D.new()
	looks.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(looks)
	for i in _ahead.size():
		_ahead[i].position = Vector3(i % 16 * 2.0 - 15.0, 20.0, i / 16 * 2.0 - 15.0)
		looks.add_child(_ahead[i])
	_ahead.clear()   # (the host may send a guest another map while this one is drawn: its looks are not these)
	var all := get_children().filter(func(c): return c != title_screen and c != _map_screen)
	for c in all:
		FirstDraw.hide(c)
	add_child(view)   # (the game's own world: it has none of its own)
	cam.current = true
	await FirstDraw.reveal(all, view)
	_map_drawn = is_instance_valid(view) and is_inside_tree()
	view.queue_free()
	looks.queue_free()   # (and the looks in it)


var _map_drawn := false   # first_draw.gd knows by now that this PC has drawn what is on this map


# The small built-in map as the game starts. If the one to play on is made behind the menu anyway (`bare`), nothing of it is made: the title's set covers
# the world, nobody moves in it (player.held), and whoever wants to play waits. What is asked about a map till then stands here in a few words (its file
# takes the scripts of everything that can be on a map, to be read and checked: 0.3 s of every start). tests/test_map_later.gd compares.
# It has no path, so _map_work makes this same map in full when that is the one to play on.
const NO_MAP_YET := {"format": 1, "name": "Playground", "author": "Halos & Horns", "saved_by": "", "saved_at": 0, "size": 28.0, "ceiling": 24.0,
		"ground_color": "#598c4c", "wall_color": "#807a85", "random_props": 45, "time": "day", "weather": "sunny_cloudy", "backdrop": "none", "cycle": 0,
		"pieces": [{"type": "angel_spawn", "pos": [0.0, 0.1, -24.0]}, {"type": "demon_spawn", "pos": [0.0, 0.1, 0.0]}], "terrain": {}}

func _first_map(bare: bool) -> void:
	if not bare:
		load_map(MapData.load_file(MapData.BUILT_IN[0]), MapData.BUILT_IN[0])
		return
	map_data = NO_MAP_YET.duplicate(true)   # (MAP_HALF and the rest begin with its values)
	map_path = ""
	_map_sig = ""
	if world_root != null:   # (the tests, later on)
		world_root.free()
	world_root = Node3D.new()
	world_root.name = "World"
	add_child(world_root)
	graphics.set_time_of_day(map_data["time"])
	graphics.set_weather(map_data["weather"])


# Practice and Host go through here: at once when the map is there, else behind the loading screen.
var _map_screen: CanvasLayer = null
var _map_in := -1               # the _map_token of the map that went into the world last, till _draw_ahead is through with it

# (fx_warmup.gd draws none of the effects meanwhile)
func map_going_in() -> bool:
	return _map_screen != null and _map_in == _map_token


const EFFECTS_WAIT_MS := 8000   # (a first guess) the loading screen waits no longer than this for the effects

# (`needs`: the one script it waits for, rather than all that a round needs: Host, whose first round is further off)
func _when_map_ready(go: Callable, needs := "") -> void:
	if _map_screen != null:
		return   # (pressed twice)
	var was := mode   # (the menu, or the lobby: change_map)
	Kits.soon(needs)
	var missing := func() -> bool: return Kits.coming(needs) if needs != "" else Kits.reading()
	var map_there := _map_later == ""
	if not map_there or missing.call():
		_map_screen = LoadingScreen.new()
		add_child(_map_screen)
		_map_hurry = true
		_loading_up(true)
		ShaderAhead.go(true)
		FirstDraw.under_screen = FirstDraw.bare and not PlainFirst.may(self)   # (else they come off the disk as they are needed, and here they would only take turns with the map)
		if title_screen != null:
			title_screen.hold(true)
		# (what every round draws as well, if this PC has never drawn it. Else it comes off the disk as it is needed)
		var effects_till := Time.get_ticks_msec() + EFFECTS_WAIT_MS
		var saved := false
		while _map_later != "" and mode == was:
			# (a graphics card that has to make everything first: that takes most of the time, and how far it is can be told)
			_first_visit = _first_visit or FirstDraw.new_texts >= FIRST_VISIT
			if _first_visit or FirstDraw.bare:
				PlainFirst.begin(self)   # (what this PC never drew comes while one plays: nobody waits for the graphics card)
				_first_visit = _first_visit and not PlainFirst.begun
			var far := _map_done * (0.2 + 0.75 * FirstDraw.progress(ShaderAhead.waiting())) if _first_visit else _map_done
			if _first_visit and not saved and _map_done > 0.9 and ShaderAhead.waiting() == 0 and FirstDraw.on_the_way() < 12:
				saved = true
				CacheGuard.save_soon()   # (the last ones are on their way)
			_map_screen.step(far, "first" if _first_visit else "map", maxf(far, 0.05) if _first_visit else 0.2)   # (the title's set may still be on its way: the bar creeps meanwhile)
			await get_tree().process_frame
		var plain: bool = PlainFirst.begun and mode == was and await PlainFirst.cover(self)
		if mode == was and state == State.LOBBY and not plain and not map_there:   # (a guest's round may have begun: _host_map_now)
			await _draw_ahead()
		_map_in = -1
		while state == State.LOBBY and Kits.there("fx_warmup") and FxWarmup.busy and FirstDraw.bare and not plain and Time.get_ticks_msec() < effects_till and mode == was:
			_map_screen.step(_map_done, "first", 0.2)   # (the effects had to wait for the map)
			await get_tree().process_frame
		while missing.call() and mode == was:   # (pressed the moment the menu was up: in the round all of this would be read as it is first wanted, with the game standing still)
			_map_screen.step(1.0, "map")
			await get_tree().process_frame
		_round_hud()
		_free_ahead()
		_map_hurry = false
		_loading_up(false)
		FirstDraw.under_screen = false
		if title_screen != null:
			title_screen.hold(false)
		PlainFirst.go_on(self)
		_map_screen.finish()
		_map_screen = null
		if mode != was:
			return   # (joined a game meanwhile, or left the lobby)
	MapCache.PieceCopies.stop()   # (the round has the processors to itself)
	Kits.rest = true   # (a lobby or a round opens in one picture)
	go.call()
	Kits.rest = false


# ---------- input ----------

func _setup_input() -> void:
	Keybinds.setup({})   # defaults now; saved choices are applied when settings load


func _unhandled_input(event: InputEvent) -> void:
	if menus != null and menu_pages["info"].reading():
		return   # (their own keys are taken before this; R or G must not reach the round behind them)
	if menus.base != "" and menus.stack.size() > menus.floor_at + 1:
		return   # (the same on every page further in than Esc's own)
	if mode == "editor":
		return   # Creative handles its own keys
	if mode == "menu":
		return
	if chat_edit.visible:
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			_close_chat()
			get_viewport().set_input_as_handled()
		return
	if mode == "online" and not _any_panel_open() and (event.is_action_pressed("chat_all") or event.is_action_pressed("chat_team")):
		_open_chat(event.is_action_pressed("chat_team"))
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("shrine") and not _any_panel_open():
		_try_open_shrine()
		return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE and shrine_panel.visible:
		_close_shrine()
		return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		if not _any_panel_open():
			menus.open("esc")
			get_viewport().set_input_as_handled()
	elif mode == "practice":
		if event.is_action_pressed("restart"):
			start_round()
		elif event.is_action_pressed("switch_role"):
			role = "demon" if role == "angel" else "angel"
			start_round()
		elif event.is_action_pressed("skip_hiding") and state == State.HIDING:
			time_left = 0.0


# The mouse is free whenever a menu or panel is open; otherwise it steers.
func _any_panel_open() -> bool:
	return menus.base != "" \
			or (_solo_popup != null and _solo_popup.visible) \
			or shrine_panel.visible or chat_edit.visible


# Testing a map from Creative, on your own or as the host of a build-together test round: the angel's wait is only the
# 3 s of the test, so the little game (waiting_game.gd) stays off (Ted, Dec 17: "skip the little game altogether").
func _in_test_round() -> bool:
	return (editor != null and editor.testing) or (mode == "online" and net != null and net.is_host and net.test_round)


func _tick_waiting_game() -> void:
	if waiting_game == null:
		if state == State.LOBBY:
			return
		_round_hud()
	var on: bool = blind_rect.visible and state == State.HIDING and not _in_test_round()   # (no Whack-an-Imp in a Creative test: Ted, Dec 17)
	if on != _blind_was:
		_blind_was = on
		if on:
			waiting_game.start(time_left)
		else:
			var old_best: int = waiting_game.best
			waiting_game.stop()
			if waiting_game.best > old_best:
				_save_settings()   # (a new Whack-an-Imp best, kept between games)
			# how it went, against the record (Ted, Nov 26)
			var got: int = waiting_game.score
			_bonks_done(got, waiting_game.wait)
			if got > 0:
				if got > old_best and old_best > 0:
					_toast("Whack-an-Imp: %d bonks. NEW RECORD! (beat %d)" % [got, old_best], 4.0)
				elif old_best > 0:
					_toast("Whack-an-Imp: %d bonks (your record: %d)" % [got, old_best], 4.0)
				else:
					_toast("Whack-an-Imp: %d bonks. That's your record to beat!" % got, 4.0)
		_refresh_mouse()
	elif on:
		waiting_game.set_seconds_left(time_left)


# A good game is worth something (bonk_bonus.gd).
func _bonks_done(bonks: int, wait: float) -> void:
	if state != State.HUNTING or player.role != "angel" or BonkBonus.earned(bonks, wait).is_empty():
		return
	if mode == "online":
		net.bonked(bonks, wait)
		return
	for kind: String in BonkBonus.earned(bonks, wait):
		player.apply_powerup(kind, BonkBonus.seconds())


var mouse_hold := preload("res://scripts/mouse_hold.gd").new()   # (lets go of it while another window is in front)

func _refresh_mouse() -> void:
	menus.sync()
	if mode == "editor":
		player.input_enabled = false
		if DisplayServer.get_name() != "headless":
			mouse_hold.want(Input.MOUSE_MODE_VISIBLE)
		return
	var ui_open := _any_panel_open()
	player.input_enabled = not ui_open
	if _blind_was:
		ui_open = true   # (Whack-an-Imp: the mouse is free while we wait to hunt)
	if DisplayServer.get_name() != "headless":
		mouse_hold.want(Input.MOUSE_MODE_VISIBLE if ui_open else Input.MOUSE_MODE_CAPTURED)


# ---------- the Tutorials (Ted, Dec 23) ----------
# Every skill and power-up in a short live scene, with a narrator. Pages of the menus now, as are the Lore and the News
# (menu_info.gd). Opened from the main menu, from the "?" beside a skill (lobby, shrine), from Esc in a round, and offered once,
# at the very first start. They touch nothing of the round; when it needs you (it begins, the shrine closes) they go by themselves.
var tutorial_voice := true            # the narrator speaks (saved)
var _offer_due := false               # the question at the very first start is not answered yet (saved)


# `start`: the skill or power-up to open at ("": the list of them all).
func open_tutorial(start := "") -> void:
	menu_pages["info"].open_tutorial(start)
	_refresh_mouse()


# Is a lesson, the Lore book, Box 27 or the realm map open? What is made ahead in the menus waits for them: they move, and it would stop them.
func watching() -> bool:
	return menu_pages.has("info") and menu_pages["info"].moving() or menu_pages.has("box27") and menu_pages["box27"].box != null or _over_the_lands()


# ---------- the realm map, and which map comes next (Dec 25) ----------
# Every map as a place on the pictures of three lands: pages of the menus (menu_realm.gd). A map picked in the main menu is the one
# for the next game, one in the lobby is the host's; the others may only look. After a round everybody may vote (map_vote.gd on the
# host, vote_screen.gd shows it).
const MapVote = preload("res://scripts/map_vote.gd")
var vote_screen: Control = null

# `how`: "next" to pick one, "" to look around (or to pick, from a page that is about a game to come).
func open_maps(how := "") -> void:
	if _map_screen == null:
		menu_pages["realm"].open(how)


# One of those pages is up that fly over the painting: nothing is built behind it, or it would stutter.
func _over_the_lands() -> bool:
	return menus != null and menus.visible and (menus.at("realm") or menus.at("land") or menus.at("surprise"))


# Box 27, the little detective game in the Truce Hall on that map: a page of the menus too, from the main menu only (menu_box27.gd).
func open_box27() -> void:
	menu_pages["box27"].open()


func pick_map(path: String) -> void:
	if mode == "menu":
		_remember_map(path)
		_settings.set_value("maps", "last_name", map_name(path))
		_map_behind_menu(path)
	elif mode == "online" and net != null and net.is_host and state == State.LOBBY and not building_online:
		_remember_map(path)
		net.vote.picked_by_hand()
		change_map(path)


# The menu goes on; whoever needs the map later waits for what is left of it (_when_map_ready).
func _map_behind_menu(path: String) -> void:
	if path == map_path and not map_pending():
		return
	if _map_can_wait() or _in_slices:
		_drop_map_later()
		_map_later = "waiting"
		_map_work(path)
	else:
		var m := MapData.load_file(path)
		if not m.is_empty():
			load_map(m, path)


# What the vote or the surprise came to.
func play_next_map(path: String, surprise := false) -> void:
	if surprise:
		notice("Surprise! Next up: %s" % map_name(path), 4.0)
	if path != map_path:
		change_map(path)


# Another map, built behind the loading screen a slice at a time: the line to the others stays alive (all at once, a big
# one held the host's game still for seconds). `then`: once it is there.
var _in_slices := OS.has_environment("HH_IN_SLICES")   # (a test asks for them)

func change_map(path: String, then := Callable()) -> void:
	if mode == "online" and path != map_path and not path in MapData.BUILT_IN and MapCost.too_heavy(MapData.load_file(path)):
		notice(MapCost.TOO_HEAVY, 6.0)   # (the guests' games would refuse it: the one we are on stays)
		if then.is_valid():
			then.call()
		return
	var there := func():
		if map_path != path:
			notice("That map wouldn't open: \"%s\"" % path.get_file(), 4.0)
			return
		if mode == "online" and net != null and net.is_host:
			net.send_map_to_all()
		_show_map_names()
		if then.is_valid():
			then.call()
	if path != map_path or map_pending():
		if _map_can_wait() or _in_slices:
			_drop_map_later()
			_map_later = "waiting"
			_map_work(path)
		else:   # (tests and tools, as at the start)
			var m := MapData.load_file(path)
			if not m.is_empty():
				load_map(m, path)
	_when_map_ready(there)


# Hosting begins on the map behind the menu, unless that is too heavy for the others' games (map_cost.gd).
func _no_heavy_map() -> void:
	while map_pending() and mode == "online":
		await get_tree().process_frame
	if mode == "online" and net != null and net.is_host and state == State.LOBBY and not building_online and MapCost.too_heavy(map_data):
		notice(MapCost.TOO_HEAVY, 6.0)
		change_map(MapData.BUILT_IN[0])


# A guest gets the host's map (net_game.s_map): made the same way, behind the loading screen. The copies (piece_copies.gd) read it from
# a file of its own. `then`: once it is all there, unless another has come or we have left meanwhile.
const HOST_MAP := "user://host_map.json"
const FROM_HOST := "the host's"   # (what _map_later says of it)
var _host_map := {}

func take_map(m: Dictionary, text: String, then: Callable) -> void:
	if not (_map_can_wait() or _in_slices):
		load_map(m)
		then.call()
		return
	_drop_map_later()
	_map_later = FROM_HOST
	_host_map = m
	await get_tree().process_frame   # (a round under way comes right behind it: _host_map_now)
	if _map_later == FROM_HOST and is_same(_host_map, m):
		if mode == "online":
			var f := FileAccess.open(HOST_MAP, FileAccess.WRITE)
			if f != null:
				f.store_string(text)
				f.close()
			_map_work(HOST_MAP)
		else:
			load_map(m)   # (still in Creative: Build together has ended)
	while is_same(_host_map, m) and mode == "online" and (_map_later != "" or _map_screen != null):
		if _map_screen == null:
			await _when_map_ready(func(): pass)
		else:   # (the screen of the one before it, which waits for this one too)
			await get_tree().process_frame
	if is_same(_host_map, m) and then.is_valid():
		then.call()


# Joined, and nothing is drawn (plain_first.gd `joining`): till the host's map is on its way, which has a loading screen of its own. It may be the very one we have, or joining comes to nothing
# (a code typed wrong, a map that can't be read): then at once, whatever our own map is at. In a first minute that waits for the menu's set, and the set for being drawn.
func _till_their_map() -> void:
	if mode == "online" and net != null and not net.is_host and (_map_later == FROM_HOST or net._map_came == 0):
		return
	PlainFirst.go_on(self)
	if mode == "online":
		PlainFirst.at_once(self)


# Word of a round for a guest whose map isn't all there: the rest at once, before it. The host's next words meet a whole world.
func _host_map_now() -> void:
	if _map_later == FROM_HOST:
		load_map(_host_map)
		PlainFirst.at_once(self)


func _make_home(path: String) -> void:
	_settings.set_value("maps", "home", path)
	SafeFile.save_config(_settings, SETTINGS_PATH)
	menus.say("%s is your home map now." % map_name(path))


func map_name(path: String) -> String:
	var called := MapData._name_in(path)
	return called if called != "" else "?"


# The map in use, or the one still on its way behind the menu.
func _shown_map() -> String:
	return map_path if not map_pending() else str(_settings.get_value("maps", "last", ""))


func maps_in_the_pot() -> Array:
	return MapVote.pot(MapVote.clean_rotation(_settings.get_value("maps", "rotation", {})), MapData.list_maps()).map(func(e): return e["path"])


# Its name. (In the menu it may still be on its way: the name is kept, so no file is read for it while the game starts.)
func chosen_map_name() -> String:
	return str(map_data.get("name", "?")) if not map_pending() else str(_settings.get_value("maps", "last_name", "..."))


func _show_map_names() -> void:
	if not map_pending():
		var called := str(map_data.get("name", "?"))
		if _settings_loaded and map_path != "" and str(_settings.get_value("maps", "last", "")) == map_path:   # (a host's has none)
			_settings.set_value("maps", "last_name", called)
	menus.refresh()


# The menus changed one of the host's settings: told to the room we host, and saved.
func host_settings_changed() -> void:
	_tell_room()
	if _settings_loaded:
		_save_settings()


func _tell_room() -> void:
	if net != null and net.is_host:
		net.set_next_round(auto_next, auto_secs)
		net.set_next_map(next_map_how)
		net.idle_limit = idle_secs


# The vote, as the host tells it (net_game.gd s_vote_open, s_vote_count, s_vote_done; the host's own the same way).
func online_vote_open(cards: Array, counts: Array) -> void:
	if vote_screen != null:
		vote_screen.close()
	vote_screen = load("res://scripts/vote_screen.gd").open(self, hud_layer, cards, counts)


func online_vote_count(counts: Array) -> void:
	if vote_screen != null:
		vote_screen.told(counts)


func online_vote_done(card: int, end: int, counts: Array) -> void:
	if vote_screen != null:
		vote_screen.done(card, end, counts)


func close_tutorial() -> void:
	if menus.base == "over":   # (a lesson over a round, at the shrine)
		menus.close()


# What the main menu says by itself as it comes up, one window at a time: the warning about flashing light, and once that has been read the rest.
func _first_words() -> void:
	_warn_of_flashes()
	_offer_tutorial()
	_tell_of_kept_save()


const FlashWarning = preload("res://scripts/flash_warning.gd")
const SoftFlashes = preload("res://scripts/soft_flashes.gd")
var _warned := false   # the warning about flashing light has been read (saved)

# Once, at the first start; whoever has played before it was there (Dec 30) sees it once as well.
func _warn_of_flashes() -> void:
	if _warned or mode != "menu" or not menus.windows.is_empty():
		return
	menus.window(FlashWarning.HEAD, _flash_window, 900.0, "seam", _flashes_read)


func _flash_window(box: VBoxContainer) -> void:
	for words in [FlashWarning.WHAT, FlashWarning.CARE]:
		var l: Label = menus.Kit.label(words, 28.0, menus.Kit.CREAM, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	box.add_child(menus.Kit.setting("Softer flashes", "Explosions and neon stay calm, and Blinding Powder turns the screen a soft gray instead of white. You can change it in the settings too.",
			menus.Kit.switch(setting("soft_flashes"), func(on: bool): set_setting("soft_flashes", on))))
	box.add_child(menus.answers([["Got it", _flashes_read, "go"]]))


func _flashes_read() -> void:
	_warned = true
	_save_settings()
	_first_words()


func _offer_tutorial() -> void:
	if not _offer_due or mode != "menu" or not menus.windows.is_empty():
		return
	menus.ask("Welcome to Halos & Horns", "Demons hide by becoming things. Angels find them. Do you want to see how it works? The Tutorial takes two minutes, and it stays in the menu.",
			[["Show me", _answer_offer.bind(true), "go"], ["Later", _answer_offer.bind(false)]], "seam", _answer_offer.bind(false))


# What they had earned couldn't be opened (progress.gd): said once, at the start it happens.
func _tell_of_kept_save() -> void:
	if not Progress.trouble or mode != "menu" or not menus.windows.is_empty():
		return
	Progress.trouble = false
	menus.ask("Your Progress Won't Open", "The game can't read what you had earned, so you start fresh. Nothing is thrown away: the old save is kept beside the new one. If you were given a code, it works again.",
			[["All right"]])


func _answer_offer(yes: bool) -> void:
	_offer_due = false
	_save_settings()
	if yes:
		open_tutorial()


# ---------- the shrine (swap skills mid-round) ----------
# Stand at the shrine and press G. Picking takes as long as you like, but the
# whole swap takes at least 3 seconds from pressing G: pick fast and you wait out
# the rest, take longer and it applies as soon as you confirm. You can't move
# while you're at it, demons have to leave their prop first, and the shrine
# flares up so everyone knows someone is there.

func _build_shrine_panel() -> void:
	var parts := _panel(420)
	shrine_panel = parts[0]
	var box: VBoxContainer = parts[1]
	var title := Label.new()
	title.text = "Shrine: swap your skills and look"
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	var row := HBoxContainer.new()
	box.add_child(row)
	for slot in 2:
		var ob := OptionButton.new()
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ob.item_selected.connect(func(i): _on_shrine_pick(slot, ob.get_item_metadata(i)))
		_skill_icons_on(ob)
		row.add_child(ob)
		_ask_button(row, ob)
		_shrine_buttons.append(ob)
	# the look: the big picture of you as the Wardrobe has it (Sara, Dec 7: "the same larger image... that shows what
	# you are currently wearing or will be when you select an option"), beside the looks to pick from
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 12)
	box.add_child(lrow)
	_shrine_row = lrow   # (the picture goes first in it: _shrine_picture)
	var lcol := VBoxContainer.new()
	lcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lrow.add_child(lcol)
	var lt := Label.new()
	lt.text = "Look: pick one of your saved looks (or a matching set), or keep what you're wearing"
	lt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lt.custom_minimum_size.x = 500
	lcol.add_child(lt)
	var lscroll := ScrollContainer.new()
	lscroll.custom_minimum_size = Vector2(0, 250)
	lscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lcol.add_child(lscroll)
	load("res://scripts/menu_kit.gd").show_bar(lscroll)
	lscroll.name = "ShrineLooks"
	_shrine_look = GridContainer.new()
	outfit_thumbs.made.connect(func(k: String, tex: Texture2D):
		var tr = _shrine_cards.get(k)
		if tr != null and is_instance_valid(tr):
			tr.texture = tex)
	_shrine_look.columns = 5
	_shrine_look.add_theme_constant_override("h_separation", 6)
	_shrine_look.add_theme_constant_override("v_separation", 6)
	lscroll.add_child(_shrine_look)
	_shrine_status = Label.new()
	box.add_child(_shrine_status)
	_button(box, "Done", _confirm_shrine)
	_button(box, "Cancel (Esc)", _close_shrine)
	shrine_panel.visible = false


# The shrine's looks (Ted, Dec 2: pick "any of the presets, by thumbnail, as both teams individually"): what you wear
# now, then your saved looks for the team you're on, then the matching sets.
func _fill_shrine_looks() -> void:
	var vs := get_viewport().get_visible_rect().size   # (as big as the screen leaves room for)
	var ph := clampf(vs.y * 0.5, 300.0, 520.0)
	_shrine_preview.custom_minimum_size = Vector2(roundf(ph * 0.68), ph)
	for c in _shrine_look.get_children():
		c.free()
	_shrine_look_pick = null
	_shrine_cards.clear()
	var worn := worn_outfits()
	var group := ButtonGroup.new()
	var entries := [[null, worn[role], "Keep this"]]
	var unl = load("res://scripts/unlocks.gd")
	for p in wardrobe_presets:
		if p.get("team") == role:
			entries.append([unl.saved_look(p, role), null, LookBackups.called(p)])   # (saved looks are stored as saved: Dec 14)
	for m in Characters.matching_sets(role):
		var dressed: Dictionary = unl.set_look(m[1], role, worn[role])   # (as the Wardrobe's Sets tab: Dec 26)
		if unl.look_owned(dressed, role):   # (unlocks, v0.13.0: the shrine only offers looks you own)
			entries.append([dressed, null, m[0]])
	for e in entries:
		var shown: Dictionary = e[0] if e[0] != null else e[1]
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = e[0] == null
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(96, 128)
		outfit_thumbs.dress_card(b)
		b.tooltip_text = e[2]
		var tr := TextureRect.new()
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.texture = outfit_thumbs.texture(role, shown, "body")
		b.add_child(tr)
		CardFrame.behind(b, tr)
		var k: String = outfit_thumbs.key(role, shown, "body")
		_shrine_cards[k] = tr
		var pick = e[0]
		b.pressed.connect(func():
			_shrine_look_pick = pick
			_shrine_preview.show_outfit(role, shown))   # (what you'll wear: the look, or what you have on)
		_shrine_look.add_child(b)
	_shrine_preview.show_outfit(role, worn[role])


func near_shrine(pos: Vector3, slack := 0.0) -> bool:
	return Vector2(pos.x - SHRINE_POS.x, pos.z - SHRINE_POS.z).length() <= Shrine.RADIUS + slack and absf(pos.y - SHRINE_POS.y) < 2.0 + slack


# Angels waiting out the hiding period can swap skills anywhere, instantly, with no cooldowns (Ted, Nov 18).
func waiting_angel() -> bool:
	return state == State.HIDING and role == "angel"


func _try_open_shrine() -> void:
	if not (state == State.HIDING or state == State.HUNTING) or (player.frozen and not waiting_angel()):
		return
	if not near_shrine(player.global_position) and not waiting_angel():
		_toast("The shrine is the only place to swap skills.", 1.5)
		return
	if player.possessed_type != "":
		_toast("Leave your prop first (hold left click).", 1.5)
		return
	_shrine_picture()
	_shrine_pick = player.loadout[role].duplicate()
	var keys: Array = [Keybinds.key_name("skill_1"), Keybinds.key_name("rmb")]
	for slot in 2:
		var ob: OptionButton = _shrine_buttons[slot]
		ob.clear()
		ob.add_item("%s: none" % keys[slot])
		ob.set_item_metadata(0, "")
		for id in Skills.for_team(role).filter(skill_on):
			ob.add_icon_item(SkillPictures.of(self, id), "%s: %s" % [keys[slot], Skills.label(id)])
			ob.set_item_metadata(ob.item_count - 1, id)
			ob.set_item_tooltip(ob.item_count - 1, Skills.SKILLS[id]["desc"])
			if id == _shrine_pick[slot]:
				ob.select(ob.item_count - 1)
	_fill_shrine_looks()
	_shrine_elapsed = 0.0
	_shrine_done = false
	_shrine_waiting = waiting_angel()
	shrine_panel.visible = true
	player.velocity = Vector3.ZERO
	_refresh_mouse()
	if waiting_angel():
		_shrine_elapsed = Shrine.SWAP_TIME   # no waiting at the shrine: you're waiting anyway
	elif mode == "practice":
		if shrine:
			shrine.flare()
	elif net:
		net.shrine_open()


func _on_shrine_pick(slot: int, id: String) -> void:
	if id != "" and id in _shrine_pick:
		_shrine_pick[_shrine_pick.find(id)] = ""
	_shrine_pick[slot] = id
	for s2 in 2:   # keep both buttons showing the real picks
		var ob: OptionButton = _shrine_buttons[s2]
		for i in ob.item_count:
			if ob.get_item_metadata(i) == _shrine_pick[s2]:
				ob.select(i)


func _confirm_shrine() -> void:
	_shrine_done = true


func _close_shrine() -> void:
	close_tutorial()   # (opened from it: it is time to play again)
	_shrine_done = false
	shrine_panel.visible = false
	_shrine_preview.clear()   # (no character standing about unseen)
	_refresh_mouse()


func _update_shrine(delta: float) -> void:
	if not shrine_panel.visible:
		return
	_shrine_elapsed += delta
	var waiting := waiting_angel()
	if _shrine_waiting and state == State.HUNTING:
		# (the hunt starts over an angel still picking: what is picked so far is theirs; the host takes it a moment late)
		for s in 2:   # (caught halfway through changing two skills round: the empty place keeps one they had)
			if _shrine_pick[s] == "":
				for id in player.loadout[role]:
					if id != "" and not id in _shrine_pick:
						_shrine_pick[s] = id
						break
		if not _shrine_look_pick is Dictionary and Skills.clean_loadout(role, _shrine_pick) == player.loadout[role]:
			_close_shrine()
			return
		_shrine_done = true
	elif not (state == State.HIDING or state == State.HUNTING) or (player.frozen and not waiting) or player.possessed_type != "":
		_close_shrine()
		return
	elif not waiting and not near_shrine(player.global_position, 0.5):
		_close_shrine()
		_toast("You're no longer at the shrine.", 1.5)
		return
	var left: float = Shrine.SWAP_TIME - _shrine_elapsed
	if _shrine_done and left <= 0.0:
		var two := Skills.with_own(skills_now()[role], Skills.clean_loadout(role, _shrine_pick), GameRules.current.get("skills_off", {}))
		if _round_skills.has(role):
			_round_skills[role] = two   # (random ones: for the rest of this round; the two you'd have without chance stay as they were)
		else:
			loadout[role] = two
		_skills_here()
		player.skill_cd.clear()   # a swap refreshes every cooldown, new skills and old (Ted, Nov 20)
		_save_settings()
		if net:
			net.shrine_swap(two)
		var look = _shrine_look_pick
		var new_look := look is Dictionary
		if new_look:
			var o := outfits.duplicate(true)
			o[role] = look
			_round_looks.erase(role)   # (picked by hand: worn for the rest of this round, whatever chance had picked)
			set_outfits(o)   # (and tells everyone, like the wardrobe does)
			_save_settings()
		_close_shrine()
		_toast("Skills and look swapped!" if new_look else "Skills swapped!", 1.2)
		return
	if _shrine_done:
		_shrine_status.text = "Swapping... %.1f s" % left
	elif left > 0.0:
		_shrine_status.text = "Pick your skills (the swap takes %.1f s more)" % left
	else:
		_shrine_status.text = "Pick your skills, then Done"


# ---------- chat ----------
# Enter: everyone. Backspace: your team only. Enter sends, Esc cancels.

func _build_chat() -> void:
	chat_box = VBoxContainer.new()
	chat_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chat_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	chat_box.position += Vector2(16, -190)
	chat_box.custom_minimum_size.x = 520
	chat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(chat_box)
	chat_edit = LineEdit.new()
	chat_edit.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chat_edit.grow_vertical = Control.GROW_DIRECTION_BEGIN
	chat_edit.position += Vector2(16, -150)
	chat_edit.custom_minimum_size.x = 520
	chat_edit.max_length = 120
	chat_edit.visible = false
	chat_edit.text_submitted.connect(_send_chat)
	hud_layer.add_child(chat_edit)
	_place_hud_lines()   # (the gauges were laid out before there was any chat to move)


# Settings: chat text size. Changes the lines already showing too.
func _set_chat_size(size: int) -> void:
	chat_font_size = size
	for n in chat_box.get_children():
		(n as Label).add_theme_font_size_override("font_size", size)
	chat_edit.add_theme_font_size_override("font_size", size)
	if menus.at("lobby"):
		menus.redraw()


func _open_chat(team_only: bool) -> void:
	chat_team_only = team_only
	chat_edit.placeholder_text = ("Team chat (%ss only)" % role) if team_only else "Chat to everyone"
	chat_edit.text = ""
	chat_edit.visible = true
	_refresh_mouse()
	chat_edit.call_deferred("grab_focus")
	for entry in _chat_lines:
		entry[1] = maxf(entry[1], 8.0)   # show recent lines while typing


func _close_chat() -> void:
	chat_edit.release_focus()
	chat_edit.visible = false
	_refresh_mouse()


func _send_chat(text: String) -> void:
	text = text.strip_edges()
	_close_chat()
	if text == "":
		return
	if text.begins_with("/") and net and _chat_command(text):
		return
	if net:
		net.send_chat(text, chat_team_only)


# Typed in the chat. Everybody: /mute, /unmute, /report Name why. The host: /kick, /ban, /unban, /silence, /unsilence, /lock,
# /unlock. (Names can have spaces, so for the two that take a reason the longest name that fits is the one meant.)
func _chat_command(text: String) -> bool:
	var word := text.get_slice(" ", 0).to_lower()
	var rest := text.substr(word.length()).strip_edges()
	var who := ""
	for row in scoreboard_rows:
		var n: String = row[0]
		if (rest.to_lower() == n.to_lower() or rest.to_lower().begins_with(n.to_lower() + " ")) and n.length() > who.length():
			who = n
	var why := rest.substr(who.length()).strip_edges() if who != "" else ""
	var said := ""
	match word:
		"/mute", "/unmute":
			if who != "":
				set_muted(who, word == "/mute")
				said = "%s is %s." % [who, "muted for you" if word == "/mute" else "no longer muted"]
		"/report":
			if who != "":
				said = report_player(who, why)
		"/kick", "/ban", "/unban", "/silence", "/unsilence", "/lock", "/unlock":
			if not net.is_host:
				said = "Only the host can do that."
			elif word == "/lock" or word == "/unlock":
				net.set_locked(word == "/lock")
				said = "The room is locked: nobody new can join." if net.locked else "The room is open again."
			elif word == "/unban":
				said = "%s may come back." % rest if Moderation.unban_name(rest) else "Nobody called %s is banned." % rest
			elif word == "/ban":
				said = net.ban_by_name(who if who != "" else rest, why)
			elif who != "" and word == "/kick":
				said = net.kick_clicked(net._named(who))
			elif who != "":
				net.silence_by_name(who, word == "/silence")
				said = "%s %s." % [who, "is silenced" if word == "/silence" else "may chat again"]
		_:
			return false
	host_note(said if said != "" else "Nobody called \"%s\" is here." % rest)
	return true


# A line only we see, in the chat.
func host_note(text: String) -> void:
	print("[note] " + text)
	_chat_line(text, Color(0.75, 0.9, 1.0))
	_lobby_line("", text, Color(0.75, 0.9, 1.0))


var muted := {}   # names whose chat and taunts we don't want, till the game is closed

func set_muted(who: String, on: bool) -> void:
	if on:
		muted[who] = true
	else:
		muted.erase(who)


# -> what to tell whoever reported.
func report_player(who: String, why: String) -> String:
	if net == null:
		return ""
	why = Moderation.clean_text(why)
	if net.is_host:
		net.send_report(who, why)
		return "Saved a report about %s in the game's reports folder." % who
	var path := Moderation.write_report(who, my_name, why, ["Room: %s, map: %s, version %s" % [_room_code if _room_code != "" else "direct", map_data.get("name", "?"), game_version]])
	net.send_report(who, why)
	return "Told the host about %s%s" % [who, ", and saved a report in the game's reports folder." if path != "" else "."]


# Big news for everyone (who redeemed whom): shown in gold in the chat area.
func announce(text: String) -> void:
	var lbl := _make_label(chat_font_size + 2)
	lbl.text = "*** %s ***" % text
	lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	chat_box.add_child(lbl)
	print("[news] " + text)
	_chat_lines.append([lbl, 8.0])
	while _chat_lines.size() > 8:
		_chat_lines[0][0].queue_free()
		_chat_lines.pop_front()


# Called by the network for every chat line we're allowed to see.
func show_chat(sender: String, sender_role: String, text: String, team_only: bool) -> void:
	var line := "%s %s: %s" % ["(Team Only)" if team_only else "(All)", sender, text]
	Moderation.heard(line)   # (kept for a report, muted or not)
	if muted.has(sender):
		return
	var color := Color(1, 1, 1)
	if sender_role == "angel":
		color = Color(1.0, 0.92, 0.6)
	elif sender_role == "demon":
		color = Color(1.0, 0.55, 0.5)
	print("[chat] " + line)
	_chat_line(line, color)
	_lobby_line(sender + (" (team)" if team_only else ""), text, Color(1.0, 0.969, 0.93))   # (there without a side's color)


func _chat_line(text: String, color: Color) -> void:
	var lbl := _make_label(chat_font_size)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size.x = 520
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	chat_box.add_child(lbl)
	_chat_lines.append([lbl, 12.0])
	while _chat_lines.size() > 8:
		_chat_lines[0][0].queue_free()
		_chat_lines.pop_front()


# The same for the lobby, which keeps more of them.
func _lobby_line(who: String, text: String, color: Color) -> void:
	lobby_log.append({"who": who, "text": text, "color": color})
	if lobby_log.size() > 60:
		lobby_log = lobby_log.slice(-60)
		menu_pages["lobby"].log_moved()
	menus.refresh()


func _update_chat(delta: float) -> void:
	chat_box.visible = menus.base != "lobby"   # (the lobby shows its own)
	for entry in _chat_lines:
		if not chat_edit.visible:
			entry[1] -= delta
		entry[0].modulate.a = clampf(entry[1], 0.0, 1.0)


# ---------- world ----------

func _add_block(center: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, keep_clear := true, cylinder := false, surface := "stone") -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape_node := CollisionShape3D.new()
	var mi := MeshInstance3D.new()
	if cylinder:
		# size.x = width, size.y = height (the z size is ignored: it's round)
		var cs := CylinderShape3D.new()
		cs.radius = size.x / 2.0
		cs.height = size.y
		shape_node.shape = cs
		var cm := CylinderMesh.new()
		cm.top_radius = size.x / 2.0
		cm.bottom_radius = size.x / 2.0
		cm.height = size.y
		mi.mesh = cm
	else:
		var box := BoxShape3D.new()
		box.size = size
		shape_node.shape = box
		var mesh := BoxMesh.new()
		mesh.size = size
		mi.mesh = mesh
	body.add_child(shape_node)
	mi.material_override = PropLib.mat(color, surface)
	body.add_child(mi)
	body.position = center
	body.rotation = rot
	world_root.add_child(body)
	if keep_clear:
		structures.append([Vector2(center.x, center.z), maxf(size.x, size.z) / 2.0 + 1.0])
	return body


# (Ted, Dec 2: "remember the last map you selected as a host, and just open that by default"): the last one picked in
# the lobby, or the home map, or the first built-in one, whichever loads. Only for playing on: Creative still takes
# a shared map's lock when you open it there, so nobody's building is disturbed.
func _remembered_map() -> String:
	for p in [_settings.get_value("maps", "last", ""), _settings.get_value("maps", "home", "")]:
		if str(p) != "" and not MapData.load_file(str(p)).is_empty():
			return str(p)
	return MapData.BUILT_IN[0]


func _open_remembered_map() -> void:
	var p := _remembered_map()
	if p != map_path:
		load_map(MapData.load_file(p), p)


func _remember_map(path: String) -> void:
	if _settings_loaded and path != "":
		_settings.set_value("maps", "last", path)
		SafeFile.save_config(_settings, SETTINGS_PATH)


var _map_sig := ""    # what the lobby map's file held when it was loaded (MapData.disk_sig)


# The lobby's map as its file is NOW (Ted, Dec 4: taking turns on a shared map, the lobby kept playing and
# building the version it had loaded earlier, so nobody saw the other's changes). Before a round or Build
# together, and as the lobby shows: if the file changed since it was loaded, load it again (and send it out).
func _fresh_map() -> void:
	if _map_sig == "" or map_path == "" or mode == "editor" or map_pending():
		return
	var sig := MapData.disk_sig(map_path)
	if sig == "" or sig == _map_sig:
		return
	var m := MapData.load_file(map_path)
	if m.is_empty() or mode == "online" and MapCost.too_heavy(m):
		return
	load_map(m, map_path)
	notice("Loaded the latest \"%s\"%s" % [map_data["name"], (" (saved by %s)" % MapData.saved_note(map_data)) if MapData.saved_note(map_data) != "" else ""], 4.0)
	if mode == "online" and net and net.is_host:
		net.send_map_to_all()


# Use a map: remember its layout and build it.
# (sliced: only _map_work, above. Any other call builds it all before it returns, and ends the work going on there.)
func load_map(map: Dictionary, path := "", sliced := false) -> void:
	if not sliced:
		_drop_map_later()
	FrameProbe.note("load: the worker's last" if sliced else "")
	OffMain.wait()   # (the title set still being built on a worker at start-up shares the building scripts' caches)
	var token := _map_token
	if sliced:
		FrameProbe.note("load: what is where")
	if player != null:
		player.held = true   # (the old world goes first, and the new one comes a piece at a time: nobody falls meanwhile)
	map_data = map if sliced else MapData.clean(map)   # (_map_work's is clean already: MapData.from_text)
	map_path = path
	_map_drawn = false
	_map_sig = MapData.disk_sig(path) if path != "" and not path in MapData.BUILT_IN else ""
	MAP_HALF = map_data["size"]
	EDGE = MapData.MapEdge.of(map_data)
	CEILING = map_data["ceiling"]
	PROP_COUNT = map_data["random_props"]
	SHRINE_POS = Vector3(0, -1000, 0)
	BOUNCIES = []
	ONE_USE_BOUNCIES = []
	ONE_USE_LOOKS = []
	SUPER_BOUNCIES = []
	PLACED_PROPS = []
	_laid_out = []
	HOOK_SPOTS = []
	CloudStep.vents = []
	var steps: Array = map_data["pieces"].filter(func(p: Dictionary) -> bool: return p["type"] == "building" and p["kind"] == "cloud_step")
	for p in map_data["pieces"]:
		var pos := MapData.vec(p["pos"])
		match p["type"]:
			"angel_spawn": ANGEL_SPAWN = pos
			"demon_spawn": DEMON_SPAWN = pos
			"shrine": SHRINE_POS = pos
			"bouncy": BOUNCIES.append(pos)
			"bouncy_once":
				ONE_USE_BOUNCIES.append(pos)
				ONE_USE_LOOKS.append(int(p.get("look", 0)))
			"bouncy_super": SUPER_BOUNCIES.append(pos)
			"prop": PLACED_PROPS.append([PropLib.with_fixed(PropLib.placed(p), p.get("fixed", false) and not CloudStep.bears(steps, pos)), pos, MapData.rot_rad(p), bool(p.get("no_possess", false)), false, bool(p.get("no_copy", false))]
					+ ([[int(p["deal"]), float(p.get("stray", 0.0))]] if p.has("deal") and PowerLinks.link_of(p) <= 0 else []))   # (map_deal.gd)
			"building":
				if p["kind"] == "ember_vent":
					CloudStep.vents.append(pos)
				# (Sara, Nov 28: a palm's coconuts "can fall off the tree when impacted". They are real loose props
				# hung under its crown: the same on every screen, since they come from the map like any placed prop)
				if p["kind"] in HollowBuildings.HOOKS:
					# (hooks.gd: a placed prop with one of these points at its top hangs there until it is knocked)
					var hook_xf := Transform3D(Basis.from_euler(MapData.rot_rad(p)) * Basis.from_scale(MapData.vec(p["size"]) if p.has("size") else Vector3.ONE), pos)
					for spot: Vector3 in Finished.hooks_of(p["kind"]):
						HOOK_SPOTS.append(hook_xf * spot)
				var nuts := Finished.nuts_of(p["kind"])
				if not nuts.is_empty():
					var palm_b := Basis.from_euler(MapData.rot_rad(p)) * Basis.from_scale(MapData.vec(p["size"]) if p.has("size") else Vector3.ONE)
					for nut: Vector3 in nuts:
						PLACED_PROPS.append(["fruit_coconut_green", pos + palm_b * nut - Vector3(0, PropLib.height("fruit_coconut_green") * 0.5, 0), Vector3.ZERO, false, true])
				if p["kind"] == "bakery":
					# (Ted, Dec 3: a Cakie lives under every bakery's floor, below the map. A demon can only
					# copy it, by looking down through the floor (player._aim_prop); fixed, never possessed, never settled)
					var bak := Basis.from_euler(MapData.rot_rad(p))
					PLACED_PROPS.append([PropLib.with_fixed("cakie", true), pos + bak * Finished.cakie_of("bakery"), MapData.rot_rad(p), true, true])
	PORTALS = Portal.from_pieces(map_data["pieces"])
	_portal_block = -1
	Models.festive = map_data["weather"] == "snow"   # (before building: trees and buildings get lights)
	await _build_map(sliced)
	if token != _map_token:
		return   # (another map was loaded meanwhile)
	_map_built_at = Engine.get_physics_frames()
	if sliced:
		FrameProbe.note("load: sky and weather")
	_onto_new_map()
	PowerLinks.built(self)   # (powerables: power_links.gd wires the map's triggers to what they switch)
	graphics.mood = map_data.get("mood", "")
	graphics.set_time_of_day(map_data["time"])
	graphics.snowed = map_data.get("snowed", false)
	graphics.sky = map_data.get("sky", "")
	graphics.set_weather(map_data["weather"])
	if graphics.snowed:
		graphics.SnowedLook.cover(world_root)
	HollowBuildings.WetStreet.light_up(world_root, map_data["pieces"], graphics.quality == 0)
	_feel_roofs()
	graphics.set_day_cycle(map_data["cycle"])
	graphics.set_scenery_rainbow(map_data["backdrop"] == "rainbow")
	graphics.set_scenery_hell(map_data["backdrop"] in ["hellscape", "lava_swamp"], graphics.SWAMP_LOOK if map_data["backdrop"] == "lava_swamp" else graphics.HELL_LOOK)
	graphics.set_scenery_ash(map_data["backdrop"] == "ash_day")
	if booted and not sliced and state == State.LOBBY and mode in ["menu", "online"] and _map_can_wait():
		_props_now()


# The world under us is another one now. Behind the menu and in the lobby we go to our side's start on it: where we stood (where the last
# round left us, mostly) may be past its edge or under its hills, and we fell for as long as the lobby was open, in full view (Dec 26).
# A round, a test round and Creative put us where they want us themselves.
func _onto_new_map() -> void:
	if player == null:
		return
	player.held = Kits.reading()   # (its first step asks for some of what a round needs: one that is only just being read would have the game stand still)
	if state != State.LOBBY or not mode in ["menu", "online"]:
		return
	player.velocity = Vector3.ZERO
	player.global_position = rescue_spot(player.role)
	player.rotation.y = PI if player.role == "angel" else 0.0


# A map built in one go (a guest who gets the host's, a host who picks another): the next round's props as well, while
# this game stands still anyway. A guest's round starts the moment the map is there, and stood still again for them.
# Only so long: on a slow PC the lobby makes the rest a kind at a time (PropsAhead.tick), or the round does, as before.
# (Behind the menu a worker makes them: _map_work.)
const PROPS_NOW_MS := 4000

func _props_now() -> void:
	if net != null and net.is_host and net.peers.size() > 1:
		return   # (the guests are still to be sent it: the lobby makes them while they build)
	var kinds := PropsAhead.left(_next_props(), false)
	var until := Time.get_ticks_msec() + PROPS_NOW_MS
	while not kinds.is_empty() and Time.get_ticks_msec() < until:
		for n: Node in PropsAhead.make(kinds, 1):
			n.free()
		keep_net_alive()


# Rain and snow stay out of the buildings (roof_map.gd): felt out again for the map and the weather there is now.
func _feel_roofs() -> void:
	_roofs_asked += 1
	var asked := _roofs_asked
	graphics.set_roofs(null, 0.0)
	if graphics.WEATHER[graphics.weather]["fall"] != "":
		RoofMap.feel(self, MAP_HALF, CEILING - 0.05, func(): return asked == _roofs_asked)


# Rain leaves about ten puddles about the place (Wife's notes, Nov 21), in the same spots on every screen
# (from the map's name), not on top of anything placed on the map. Rings ripple on them.
const PUDDLE_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 p = UV - 0.5;
	float ang = atan(p.y, p.x);
	float edge = 0.42 + 0.05 * sin(ang * 3.0 + 1.3) + 0.03 * sin(ang * 7.0);
	float inside = 1.0 - smoothstep(edge - 0.06, edge, length(p));
	// raindrop rings
	float ring = 0.0;
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		float t = fract(TIME * 0.7 + h(vec2(fi, 3.0)));
		vec2 c = vec2(h(vec2(fi, floor(TIME * 0.7 + h(vec2(fi, 3.0))))), h(vec2(fi + 9.0, floor(TIME * 0.7 + h(vec2(fi, 3.0)))))) * 0.5 - 0.25;
		float d = length(p - c);
		ring += smoothstep(0.012, 0.0, abs(d - t * 0.2)) * (1.0 - t);
	}
	ALBEDO = vec3(0.07, 0.08, 0.1) + ring * 0.15;
	ROUGHNESS = 0.03;
	SPECULAR = 1.0;
	METALLIC = 0.1;
	ALPHA = inside * 0.85;
}
"""


func _add_puddles(half: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(map_data.get("name", "")) + "puddles")
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = PUDDLE_SHADER
	mat.shader = sh
	var placed := 0
	for attempt in 80:
		if placed >= 10:
			break
		var at := Vector3(rng.randf_range(-half * 0.85, half * 0.85), 0.0, rng.randf_range(-half * 0.85, half * 0.85))
		var r := rng.randf_range(0.8, 1.8)
		var clear: bool = not EDGE.shaped() or EDGE.within(at.x, at.z, r)
		for p in map_data["pieces"]:
			var pp := MapData.vec(p["pos"])
			var reach := 2.0
			if p.has("size"):
				var sz := MapData.vec(p["size"])
				reach = maxf(sz.x, sz.z) * (Models.size(p["model"]).length() * 0.5 if p["type"] == "model" else 0.6)
			if Vector2(pp.x - at.x, pp.z - at.z).length() < reach + r:
				clear = false
				break
		if not clear:
			continue
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(r * 2.0, r * 2.0 * rng.randf_range(0.6, 1.0))
		mi.mesh = pm
		mi.material_override = mat
		mi.position = at + Vector3(0, 0.012, 0)
		mi.rotation.y = rng.randf_range(0.0, TAU)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(mi)
		placed += 1


# The piece nodes a sliced build's worker made ahead, by their place in the map's list. Any that isn't there (or isn't
# that piece's) is made on the spot: the map comes out the same either way.
var _premade := {}   # number of the piece (from 1) -> [the piece, its node]


func _premade_node(number: int, p: Dictionary) -> Node3D:
	var e = _premade.get(number)
	if e != null and e[1] != null and e[0] == p:
		_premade.erase(number)
		return e[1]
	return _piece_node(p, map_data.get("terrain", {}))


var _made_lots := []   # each _map_work's `made`: empty once its pieces are on the map (or dropped)


# The game is closing: what was made ahead and never got into the scene belongs to nobody, and is freed here.
# Why it matters (Dec 23: eight crashes in three days as the game closed, all but two of them right after an update, which
# closes it in its first minute, while the map is being made behind the menu): a node left over keeps its instance in the
# RenderingServer. The engine then frees the meshes first and the instances after, and each instance signs itself off
# from the mesh it used, which is gone: the same memory freed twice (c0000374). Only the released engine: a debug build
# signs them off itself and only warns, so no test ever crashed. tests/test_quit.gd counts the nodes left over instead.
func _free_unplaced() -> void:
	OffMain.let_go()
	LooksAhead.let_go()
	if Kits.there("plain_first"):   # (nothing may begin to be read on the way out)
		PlainFirst.let_go()
	ShaderAhead.drop()
	for made in _made_lots:
		_free_made(made)
	for n in _ahead:
		if is_instance_valid(n) and n.get_parent() == null:   # (_draw_ahead's are in the scene: they go with it)
			n.free()
	_ahead.clear()


static func _free_made(made: Dictionary) -> void:
	for e in made.values():
		if is_instance_valid(e[1]):
			e[1].free()
	made.clear()


# On a worker (_map_work): makes the piece nodes from number `from` on, for a moment, into `made`.
# Stops early when the map is dropped or (behind the menu) somebody is using it. Gives back how far it got.
func _warm_pieces(pieces: Array, terrain: Dictionary, festive: bool, from: int, token: int, made: Dictionary) -> int:
	var was := Models.festive
	Models.festive = festive
	var i := from
	var until := Time.get_ticks_msec() + (5000 if _map_first else (600 if _map_hurry else 200))   # (between two lots the worker stands idle for a frame)
	while i < pieces.size() and token == _map_token and _map_go and not BgTasks.stopping and Time.get_ticks_msec() < until:
		var at := MapCache.PieceCopies.next(pieces, i, terrain)   # (one that a copy of the game is at just now comes last)
		var p: Dictionary = pieces[at]
		i += 1
		if p["type"] in MapPieces.MADE_AHEAD:
			made[at + 1] = [p, _piece_node(p, terrain, true)]
			FirstDraw.turns(made[at + 1][1])
	Models.festive = was
	return i


# Creative opens a map (editor.open_shown): its own copies of the pieces, the same way, behind a loading screen of its own, till warm_done.
func warm_map(m: Dictionary) -> Dictionary:
	var made := {}
	_made_lots.append(made)
	_map_screen = LoadingScreen.new()
	add_child(_map_screen)
	set_process_unhandled_input(false)
	OffMain.serve_ms = 14.0
	Models.entry("")
	for p in m["pieces"]:
		if p["type"] == "prop":
			editor._prop_look(p)   # (a prop of its own size or color is put in prop_library.gd's table: not while a worker reads it)
	await OffMain.run(Finished.look_forward.bind(m, editor.AS_IN_A_ROUND), "Creative's map", true)
	var n := 0
	while n < m["pieces"].size() and not _closing and editor.active():
		_map_screen.step(0.9 * n / m["pieces"].size(), "map", 0.2)
		var got = await OffMain.run(_warm_lot.bind(m["pieces"], m.get("terrain", {}), m["weather"] == "snow", n, made), "Creative's map", true)
		n = got if got is int else m["pieces"].size()
	return made


func warm_done(made: Dictionary) -> void:
	_free_made(made)
	if not map_pending():
		Finished.settle(false)   # (what was read for it is let go)
	OffMain.serve_ms = 3.0
	set_process_unhandled_input(true)
	for i in 2:
		await get_tree().process_frame
	if _map_screen != null:
		_map_screen.finish()
		_map_screen = null


func _warm_lot(pieces: Array, terrain: Dictionary, festive: bool, from: int, made: Dictionary) -> int:
	var was := Models.festive
	Models.festive = festive
	var i := from
	var until := Time.get_ticks_msec() + 600
	while i < pieces.size() and not BgTasks.stopping and Time.get_ticks_msec() < until:
		var p: Dictionary = pieces[i]
		i += 1
		if editor.ahead_of(p):
			made[i] = [p, editor.made_kept(p, terrain)]
	Models.festive = was
	return i


# Ted's #28 (Dec 12): building a big map the first time (nothing cached yet) can take longer than the connection
# waits; a frozen game sent nothing and was dropped back to the menu. Called from long loops: at most every 100 ms
# it services the connection without acting on anything (the relay holds what came in; ENet only queues packets).
var _net_kept_ms := 0

func keep_net_alive() -> void:
	var now := Time.get_ticks_msec()
	if now - _net_kept_ms < 100:
		return
	_net_kept_ms = now
	var mp := multiplayer.multiplayer_peer
	if mp == null or mp is OfflineMultiplayerPeer:
		return
	if mp.has_method("keep_alive"):
		mp.keep_alive()
	elif mp is ENetMultiplayerPeer and mp.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		mp.poll()


func _build_map(sliced := false) -> void:
	var token := _map_token
	var built := 0
	FrameProbe.note("old world" if sliced else "")
	if world_root:
		KeptShaders.of([world_root])   # (or this waits for what the graphics card is still getting ready: kept_shaders.gd)
		world_root.free()
	if sliced:
		FrameProbe.note("land")
	world_root = Node3D.new()
	world_root.name = "World"
	add_child(world_root)
	structures.clear()
	_glass.clear()
	_glass_broken.clear()
	_portals_built = 0
	shrine = null
	var half: float = MAP_HALF
	# Ground and boundary walls
	var ground: Color = MapPieces.ground_color(map_data)
	var about: Array = [_premade[0][1], _premade[-1][1]] if sliced and _premade.has(-1) else _round_about(map_data)   # (its hills, its scenery)
	_premade.erase(0)
	_premade.erase(-1)
	_terrain_h = PackedFloat32Array()
	if about[0] != null:
		# hills (Ted, Dec 2: map templates): the terrain is the floor; a flat block well under it stops a fall
		world_root.add_child(about[0])
		_terrain_h = Terrain.unpack(map_data["terrain"])
		_add_block(Vector3(0, -3.5, 0), Vector3(half * 2 + 2, 1, half * 2 + 2), ground, Vector3.ZERO, false, false, "ground")
	else:
		var floor_block := _add_block(Vector3(0, -0.5, 0), Vector3(half * 2 + 2, 1, half * 2 + 2), ground, Vector3.ZERO, false, false, "ground")
		if EDGE.shaped() and Backdrop.takes_edge(map_data["backdrop"], 0.0):   # (the scenery draws it, cut to the map's shape)
			for m in floor_block.get_children():
				if m is MeshInstance3D:
					m.free()
	if map_data["weather"] == "rain" and _terrain_h.is_empty():
		_add_puddles(half)
	if map_data["weather"] == "snow" and _terrain_h.is_empty():   # (footprints are drawn on a flat floor)
		var tracks := SnowTracks.new()   # footprints and melted patches in the snow
		world_root.add_child(tracks)
		tracks.setup(half, map_data.get("snowed", false))
	world_root.add_child(SlimeTrail.new())   # (pickles leave a fading slime trail)
	var cheese := SlimeTrail.new()   # (and the cheese grater a trail of shreds, Dec 3)
	cheese.shape_type = "cheese_grater"
	cheese.shader_code = SlimeTrail.CHEESE_SHADER
	cheese.fade_time = 4.0
	world_root.add_child(cheese)
	var wall_color := Color(map_data["wall_color"])
	var span := half * 2 + 2
	# On a map with land the walls reach down past the lowest ground and stand 4 m over the highest along them
	# (Ted, Dec 3: sculpted land dug below the wall's foot at y 0, and he walked under it and off the world).
	var w_lo := 0.0 if _terrain_h.is_empty() else -4.0   # (the land never goes below -3: Terrain clamps it)
	var top := CEILING + 6.0   # (where the invisible walls end, as before)
	if EDGE.shaped():
		_add_shaped_walls(w_lo - 1.0, top)
	for side in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:   # (a shaped map has these too, further out: nothing leaves the square)
		var w_hi := 4.0
		if not _terrain_h.is_empty():
			for k in range(-int(half) - 2, int(half) + 3):
				for d in [half - 1.0, half, half + 1.0, half + 2.0]:
					var at: Vector2 = side * d + Vector2(absf(side.y), absf(side.x)) * k
					w_hi = maxf(w_hi, terrain_height(at) + 4.0)
		var c: Vector2 = side * (half + 1)
		var long := Vector3(span, 0, 1) if side.x == 0 else Vector3(1, 0, span)
		var wall := _add_block(Vector3(c.x, (w_lo + w_hi) * 0.5, c.y), long + Vector3(0, w_hi - w_lo, 0), wall_color, Vector3.ZERO, false)
		wall.name = "MapWall"
		for m in wall.get_children():   # (Ted, Dec 14: no wall to see, only its collision: map_barrier.gd draws the edge)
			if m is MeshInstance3D:
				m.free()
		# Invisible walls above the low ones, so flying demons (and dashing angels) can't leave the map.
		var wall_h := maxf(top - w_hi, 1.0)
		_add_invisible(Vector3(c.x, w_hi + wall_h * 0.5, c.y), long + Vector3(0, wall_h, 0))
	_add_invisible(Vector3(0, CEILING + 0.5, 0), Vector3(span, 1, span))   # and a ceiling
	# What you see instead: a see-through shimmer on the walls' inside faces, only near you (Ted, Dec 14)
	_barrier = MapBarrier.make(half, w_lo, top, wall_color, EDGE)
	world_root.add_child(_barrier)
	if map_data["backdrop"] == "none":   # (no wall to hide where the floor stops: the ground goes on, looks only)
		var past := PropLib.mat(ground, "ground")
		past.uv1_world_triplanar = true   # (the floor is centred on the origin, so its pattern carries on unbroken)
		world_root.add_child(MapBarrier.ground_past(half, past))
	# Scenery past the walls (hills, the sea, mountains, a city)
	world_root.add_child(about[1])
	# The map's own pieces
	var permanent_bouncies := 0
	for p in map_data["pieces"]:
		keep_net_alive()
		if sliced:
			built += 1
			_map_done = 0.85 + 0.15 * built / map_data["pieces"].size()
			if _map_slice_over():
				await _map_tick
				if token != _map_token:
					return
		if sliced:
			FrameProbe.note("build " + str(p.get("kind", p.get("model", p["type"]))))
		PowerLinks.mark(world_root, p)   # (powerables: the nodes added from here to the next piece are this piece's)
		var pos := MapData.vec(p["pos"])
		match p["type"]:
			"block", "cylinder":
				_add_block(pos, MapData.vec(p["size"]), Color(p["color"]), MapData.rot_rad(p), true, p["type"] == "cylinder")
			"shrine":
				# The shrine: the only place to swap skills mid-round
				shrine = _premade_node(built, p) if sliced else _piece_node(p, {})
				world_root.add_child(shrine)
				structures.append([Vector2(pos.x, pos.z), 3.0])
			"bouncy", "bouncy_super":
				var b: Node3D = _premade_node(built, p) if sliced else _piece_node(p, {})
				b.bouncy_id = 1000 + permanent_bouncies
				permanent_bouncies += 1
				world_root.add_child(b)
				structures.append([Vector2(pos.x, pos.z), 1.6])
			"bouncy_once", "prop":
				structures.append([Vector2(pos.x, pos.z), 1.6])   # (made fresh each round)
			"ground":
				var gb: Node3D = _premade_node(built, p) if sliced else _piece_node(p, map_data.get("terrain", {}))
				world_root.add_child(gb)
				SlowGround.mark(gb, GroundBlock.kind_of(p))
				structures.append_array(GroundBlock.border_keep_clear(p))   # (no random props in a tall hedge or wall: Dec 14)
			"building":
				var hb: Node3D = _premade_node(built, p) if sliced else _piece_node(p, {})
				var bscale: Vector3 = MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
				world_root.add_child(hb)
				SlowGround.mark(hb, p["kind"])
				var hs: Vector3 = HollowBuildings.size(p["kind"]) * bscale
				if HollowBuildings.court_floor(p["kind"]) > 0.0:
					# (a court, corners and all: a circle left them out, and what the scatter put there stood sunk in the floor
					# a demon stands on top of. Its own shape, not a wider circle: a small map has no room to give away)
					structures.append([Vector2(pos.x, pos.z), 0.0, Vector2(hs.x, hs.z) * 0.5, Basis.from_euler(MapData.rot_rad(p)).inverse()])
				else:
					structures.append([Vector2(pos.x, pos.z), maxf(hs.x, hs.z) * 0.5])
				# (Ted, Dec 15: a straight lava moat pulled longer: whole sections end to end along its own x, as a wall's
				# copies are. Its banks meet the next section's exactly; maps without "repeat" are built as before)
				if p["kind"] == "lava_moat":
					for k in range(1, int(p.get("repeat", 1))):
						var more: Node3D = HollowBuildings.make(p["kind"], int(p.get("look", 0)))
						more.position = pos + Basis.from_euler(MapData.rot_rad(p)) * Vector3(HollowBuildings.BoneBridge.SEC * bscale.x * k, 0, 0)
						more.rotation = MapData.rot_rad(p)
						more.scale = bscale
						world_root.add_child(more)
						SlowGround.mark(more, p["kind"])
						structures.append([Vector2(more.position.x, more.position.z), maxf(hs.x, hs.z) * 0.5])
			"sidewalk":
				var walk: Node3D = GroundBlock.make("sidewalk", MapData.vec(p["size"]))
				walk.position = pos
				walk.rotation = MapData.rot_rad(p)
				world_root.add_child(walk)
			"window":
				var pane := Decor.make_window(p)
				pane.position = pos
				pane.rotation = MapData.rot_rad(p)
				world_root.add_child(pane)
			"ice":
				var ice := make_ice(p)
				ice.position = pos
				ice.rotation = MapData.rot_rad(p)
				world_root.add_child(ice)
			"water":
				var wet := make_water(p)
				wet.position = pos
				wet.rotation = MapData.rot_rad(p)
				world_root.add_child(wet)
			"portal":
				# (one that leads nowhere is greyed out and barely stirs)
				var which := _portals_built
				_portals_built += 1
				var gate: Node3D = Portal.make(p, which < PORTALS.size() and int(PORTALS[which]["to"]) < 0 and int(PORTALS[which]["way"]) != 2)
				gate.add_to_group("portal")
				gate.position = pos
				gate.rotation = MapData.rot_rad(p)
				world_root.add_child(gate)
			"effect":
				var spark: Node3D = MapFx.make(p)   # (its marker only shows in Creative)
				spark.add_to_group("map_effect")
				spark.position = pos
				spark.rotation = MapData.rot_rad(p)
				world_root.add_child(spark)
			"light":
				var lamp := make_lamp(p, pos, false)   # (the bulb only shows in Creative)
				lamp.rotation = MapData.rot_rad(p)
				world_root.add_child(lamp)
			"model":
				# A structure from the model catalog: solid in its real shape (doorways, stairs, arches)
				var sc: Vector3 = MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
				var body: Node3D = _premade_node(built, p) if sliced else _piece_node(p, {})
				world_root.add_child(body)
				GroundMix.track(body, p)   # (a grave's hole cuts the land)
				# (Town buildings' windows are NOT registered for breaking any more: Sara, Dec 13, "In game play the
				# windows of the non-enterable buildings were able to be broken by players. This should not be
				# possible." hit_glass / blast_glass still break anything put in `_glass`; nothing else ever was.
				# A building's "broken" key (Creative's Windows row) still draws broken windows as scenery.)
				var sz := Models.size(p["model"]) * sc
				var rb := Basis.from_euler(MapData.rot_rad(p))
				# (only for a row of them: how a flight of stairs climbs is read off the whole staircase, which had to be made for it once more. Dec 31: up to a second)
				var step := rb * Models.row_step(p["model"], sc) if int(p.get("repeat", 1)) > 1 else Vector3.ZERO
				var step2 := rb * Models.row_step2(p["model"], sc) if int(p.get("repeat2", 1)) > 1 else Vector3.ZERO
				for k2 in int(p.get("repeat2", 1)):
					for k in int(p.get("repeat", 1)):
						var at := pos + step * k + step2 * k2
						structures.append([Vector2(at.x, at.z), maxf(sz.x, sz.z) / 2.0 + 1.0])


const CHERUB_PAD_SIDEWAYS := 3.0  # m/s a cherub at least drifts off a bouncy pad (first guess)
const DASH_TRAIL := 8.8          # length of the sparkle trail others see behind a dash
const WORLD_LAYER := 1         # everything real you can see and hit
const BOUNDS_LAYER := 2        # invisible map walls and ceiling
var CEILING := 24.0


# A sheet of ice: glassy pale blue, solid to stand on, and in the "ice" group, which makes it
# slippery (player.gd).
static func make_ice(p: Dictionary) -> StaticBody3D:
	var sz := MapData.vec(p.get("size", [4, 0.06, 4]))
	var body := StaticBody3D.new()
	body.add_to_group("ice")
	var mi := MeshInstance3D.new()
	if p.get("oval", false) and not p.has("round"):   # (a pond's: no corners to hide under its banks)
		var rim := PackedVector2Array()
		for i in 48:
			rim.append(Vector2(cos(TAU * i / 48.0) * sz.x, sin(TAU * i / 48.0) * sz.z) * 0.5)
		for cs in GroundBlock.Outline.shapes([rim], -sz.y * 0.5, sz.y * 0.5):   # (in slices: a crate fell into one 48-cornered sheet, Dec 26)
			body.add_child(cs)
		var disc := CylinderMesh.new()
		disc.top_radius = 0.5
		disc.bottom_radius = 0.5
		disc.height = sz.y
		disc.radial_segments = 48
		disc.rings = 1
		mi.mesh = disc
		mi.scale = Vector3(sz.x, 1.0, sz.z)
	else:
		WaterSheet.lay(body, mi, sz, GroundBlock.Outline.plan_of(p, sz) if p.has("round") else null)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.78, 0.9, 1.0, 0.72)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.3
	m.roughness = 0.04
	m.clearcoat_enabled = true
	m.rim_enabled = true
	m.rim = 0.4
	mi.material_override = m
	body.add_child(mi)
	return body


# Water: a sheet of the ice's shape, but rippling and not slippery (water_sheet.gd), or deep, waded in or completely still (water_deep.gd).
static func make_water(p: Dictionary) -> StaticBody3D:
	var sz := MapData.vec(p.get("size", [4, 0.06, 4]))
	return WaterSheet.from_piece(p, GroundBlock.Outline.plan_of(p, sz) if p.has("round") else null)


# A placed light: the light itself (no shadows: lots of them stay cheap), plus, in Creative only, a
# little glowing bulb to grab it by (and a cone showing which way a spotlight points).
# (In a round, the lamp follows the daylight unless it's "always" on, and may flicker. In Creative,
# show_bulb, it's always on so you can see what you're doing, but it shows its flicker.)
static func make_lamp(p: Dictionary, pos: Vector3, show_bulb := true) -> Node3D:
	var n := Lamp.new()
	n.position = pos
	var c := Color(p.get("color", "#ffd9a0"))
	var light: Light3D
	if p.get("spot", false):
		var sl := SpotLight3D.new()
		sl.light_energy = float(p.get("energy", 1.5)) * 2.0
		sl.spot_range = float(p.get("range", 8.0))
		sl.spot_angle = float(p.get("angle", 35.0))
		light = sl
	else:
		var l := OmniLight3D.new()
		l.light_energy = float(p.get("energy", 1.5))
		l.omni_range = float(p.get("range", 8.0))
		light = l
	light.light_color = c
	# (Ted, Nov 29: a placed light "still looks like orbs", from inside a building and from outside. Two things
	# drew the lamp itself where there is no lamp: its mirror image, a bright dot in a soft halo, on every
	# smooth surface near it (glass, window pictures, polished floors), and on High graphics a ball of lit
	# haze round it, which showed through walls because these lights cast no shadows. A placed light now only
	# lights what it falls on. A spotlight keeps a faint beam in the haze.)
	light.light_specular = 0.0
	light.light_volumetric_fog_energy = 0.2 if p.get("spot", false) else 0.0
	n.setup(light, not show_bulb and not p.get("always", false), float(p.get("flicker", 0.0)))
	if not show_bulb:
		return n
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radial_segments = 12   # (Godot's default is 64 x 32: ~4000 triangles each; Nov 26 audit)
	sm.rings = 6
	sm.radius = 0.12
	sm.height = 0.24
	bulb.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 2.5
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb.material_override = m
	n.add_child(bulb)
	if p.get("spot", false):
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.18
		cm.height = 0.4
		cone.mesh = cm
		cone.material_override = m
		cone.rotation.x = PI / 2   # pointing the way the light shines (-Z)
		cone.position.z = -0.25
		n.add_child(cone)
	return n


# Standing on (or right by) a bouncy pad? The host uses it to excuse the long airtime of a bounce.
func near_pad(pos: Vector3) -> bool:
	for list in [BOUNCIES, ONE_USE_BOUNCIES, SUPER_BOUNCIES]:
		for b in list:
			if Vector2(pos.x - b.x, pos.z - b.z).length() < 2.5 and absf(pos.y - b.y) < 2.5:
				return true
	return false


# The wall of a map that isn't square (map_edge.gd): as the square one's, a low part everything runs into and, over it, one
# that only stops bodies.
func _add_shaped_walls(lo: float, top: float) -> void:
	var mid := 4.0
	if not _terrain_h.is_empty():
		for q: Vector2 in EDGE.pts:
			for d in [-1.0, 0.0, 1.0, 2.0]:
				mid = maxf(mid, terrain_height(q + q.normalized() * d) + 4.0)
	for wall: StaticBody3D in EDGE.walls(lo, mid):
		wall.name = "MapWall"
		world_root.add_child(wall)
	for wall: StaticBody3D in EDGE.walls(mid, maxf(top, mid + 1.0)):
		wall.collision_layer = BOUNDS_LAYER
		wall.collision_mask = 0
		world_root.add_child(wall)


func _add_invisible(center: Vector3, size: Vector3) -> void:
	_add_invisible_to(world_root, center, size)


func _add_invisible_to(parent: Node, center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape_node := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape_node.shape = box
	body.add_child(shape_node)
	body.position = center
	# Its own layer: it stops bodies (players, cherubs) but aim rays and
	# throws go right through.
	body.collision_layer = BOUNDS_LAYER
	body.collision_mask = 0
	parent.add_child(body)


# A free spot for a random prop `reach` metres from its middle to its farthest corner. (Ted, Dec 2: the scatter
# draws from every prop now, beds and lances too, so the gaps grow with the prop: a classic one, under 0.85 m,
# keeps the old 1.8 m between props and the old clearances round the shrine, pads and spawns.)
func _random_spot(reach := 0.75) -> Vector3:
	var extra := maxf(0.0, reach - 0.85)
	for _attempt in 60:
		var edge := MAP_HALF - 1.5 - extra
		var p := Vector2(rng.randf_range(-edge, edge), rng.randf_range(-edge, edge))
		var ok: bool = (not EDGE.shaped() or EDGE.within(p.x, p.y, 1.5 + extra)) and p.distance_to(Vector2(ANGEL_SPAWN.x, ANGEL_SPAWN.z)) > 5.0 + extra 				and p.distance_to(Vector2(DEMON_SPAWN.x, DEMON_SPAWN.z)) > 3.0 + extra
		if not ok:
			continue
		for st in structures:
			if (_by_court(st, p, 0.85 + extra) if st.size() > 2 else p.distance_to(st[0]) < st[1] + extra):
				ok = false
				break
		if not ok:
			continue
		for u in used_spots:
			if p.distance_to(u[0]) < maxf(1.8, reach + u[1]):
				ok = false
				break
		if ok:
			var top := ground_height(p)
			var y := stand_height(p, top)
			if (y > top + 0.03 or _in_deep_water(p)) and _attempt < 45:
				continue   # (dry land first; with no luck by then, on the lava's crust: it's walked on. Or on a pool's bed)
			used_spots.append([p, reach])
			return Vector3(p.x, y, p.y)
	if PROP_COUNT == 0:   # (so it's one of Practice's demons)
		var by := _spot_by_a_prop(reach)
		if by != Vector3.INF:
			return by
	return Vector3(0.0, stand_height(Vector2.ZERO), 0.0)   # (no room left: the map's middle, on whatever floor is there)


# Beside one of the map's own props, on the same floor, clear of everything: where a practice demon hides on a map with floor laid wall to wall
# (Dec 23, The Undercroft: a floor tile counts as something in the way above, and all three stood in the very middle of the map, in the floor).
# INF: nowhere. Nobody else's screen has to come to the same answer: online there are no such demons.
func _spot_by_a_prop(reach: float) -> Vector3:
	var laid: Array = _laid_out if _laid_out.size() == PLACED_PROPS.size() else PLACED_PROPS
	var beside := laid.filter(func(e: Array) -> bool: return e[1].y < 0.6 + terrain_height(Vector2(e[1].x, e[1].z)))
	if beside.is_empty() or not is_inside_tree():
		return Vector3.INF
	var space := world_root.get_world_3d().direct_space_state
	var solid := CylinderShape3D.new()
	solid.radius = reach
	solid.height = 0.9
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = solid
	ask.collision_mask = WORLD_LAYER
	for _attempt in 80:
		var e: Array = beside[rng.randi_range(0, beside.size() - 1)]
		var p: Vector3 = e[1] + Vector3.RIGHT.rotated(Vector3.UP, rng.randf_range(0, TAU)) * (reach + _reach(e[0]) + 0.15)
		var at := Vector2(p.x, p.z)
		if not EDGE.within(p.x, p.z, reach + 0.5) or at.distance_to(Vector2(ANGEL_SPAWN.x, ANGEL_SPAWN.z)) < 5.0 + reach or at.distance_to(Vector2(DEMON_SPAWN.x, DEMON_SPAWN.z)) < 3.0 + reach \
				or used_spots.any(func(u: Array) -> bool: return at.distance_to(u[0]) < reach + u[1]) \
				or laid.any(func(o: Array) -> bool: return absf(o[1].y - p.y) < 2.0 and at.distance_to(Vector2(o[1].x, o[1].z)) < reach + _reach(o[0])):
			continue
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.8, p + Vector3.DOWN * 0.5, WORLD_LAYER))
		if floor_hit.is_empty() or floor_hit["normal"].y < 0.95:
			continue
		p.y = floor_hit["position"].y
		ask.transform.origin = p + Vector3.UP * 0.56   # (a hand's breadth over the floor: a dirt floor isn't quite flat)
		if space.intersect_shape(ask, 1).is_empty():
			used_spots.append([at, reach])
			return p
	return Vector3.INF


# Is a spot on a court, or nearer than `room` to it? (`court`: its entry in `structures`)
static func _by_court(court: Array, p: Vector2, room: float) -> bool:
	var off: Vector2 = p - court[0]
	var q: Vector3 = (court[3] as Basis) * Vector3(off.x, 0.0, off.y)
	return absf(q.x) < court[2].x + room and absf(q.z) < court[2].y + room


# How far a prop reaches from its middle (half its footprint's diagonal; an umbrella's cloth is wider than its solid: "spread").
static func _reach(type_name: String) -> float:
	var d := PropLib.dims(type_name)
	return maxf(Vector2(d.x, d.z).length() * 0.5, float(PropLib.TYPES[type_name].get("spread", 0.0)))


# How high the floor is here: on top of any ground block, sidewalk or volleyball court placed on the map (Wife's notes, Nov 26:
# random props were buried in the gravel). Worked out from the map itself, so every screen agrees.
var _terrain_h := PackedFloat32Array()


# Creative's brushes: show the ground as it's being shaped (heights not saved yet). `t` {} = flat.
func refresh_terrain(t: Dictionary, heights := PackedFloat32Array()) -> void:
	map_data["terrain"] = t
	var old := world_root.get_node_or_null("Terrain") if world_root else null
	if old:
		old.free()
	if t.is_empty():
		_terrain_h = PackedFloat32Array()
		return
	_terrain_h = heights if not heights.is_empty() else Terrain.unpack(t)
	world_root.add_child(Terrain.make(t, map_data["weather"] == "snow", _terrain_h))


# The bare ground's height here: 0 on a flat map, the hills on a map with terrain.
func terrain_height(at: Vector2) -> float:
	if _terrain_h.is_empty():
		return 0.0
	return Terrain.height_at(map_data["terrain"], _terrain_h, at.x, at.y)


# The map's ground blocks, sidewalks and volleyball courts with a flat top, [[piece, size, where, its inverse], ...]: looked through once
# for each map (load_map brings a new list of pieces).
var _flats := []
var _flats_of := []
var _deeps := []           # ...and its water one wades in, deeper than this: [size, its inverse]
const KNEE_DEEP := 0.5     # m (a first guess): the scatter looks for a drier spot first


func _flat_tops() -> Array:
	if not is_same(_flats_of, map_data["pieces"]):
		_flats_of = map_data["pieces"]
		_flats = []
		_deeps = []
		for p in _flats_of:
			if p["type"] == "building" and HollowBuildings.court_floor(p["kind"]) > 0.0:   # (a sports court's floor)
				var court := Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"]))
				_flats.append([p, Vector3.ZERO, court, court.affine_inverse()])
				continue
			if p["type"] == "water" and (p.has("depth") or p.get("wade", false) == true):   # (deep water: its bed, or its top where one walks on it)
				var wet := Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"]))
				if p.get("wade", false) != true:
					_flats.append([p, Vector3(float(p["size"][0]), float(p["depth"]) - 0.03, float(p["size"][2])), wet, wet.affine_inverse()])
				else:
					if float(p.get("depth", 0.0)) > KNEE_DEEP:
						_deeps.append([MapData.vec(p["size"]), wet.affine_inverse()])
					if p.has("depth") and p.get("bare", false) != true:
						_flats.append([p, Vector3(float(p["size"][0]), 0.0, float(p["size"][2])), wet, wet.affine_inverse()])
				continue
			if not p["type"] in ["ground", "sidewalk"]:
				continue
			var xf := Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"]))
			if (xf.basis * Vector3.UP).y < 0.9:
				continue   # (tipped over on its side: no flat top to stand on)
			_flats.append([p, MapData.vec(p["size"]) if p.has("size") else Vector3(2.0, 0.18, 6.0), xf, xf.affine_inverse()])
	return _flats


func _in_deep_water(at: Vector2) -> bool:
	_flat_tops()
	for d: Array in _deeps:
		var on: Vector3 = d[1] * Vector3(at.x, 0.0, at.y)
		if absf(on.x) < d[0].x * 0.5 + 0.5 and absf(on.z) < d[0].z * 0.5 + 0.5:
			return true
	return false


func ground_height(at: Vector2) -> float:
	var top := terrain_height(at)
	for f in _flat_tops():
		var p: Dictionary = f[0]
		if p["type"] == "building":   # (a volleyball court's floor)
			var on: Vector3 = f[3] * Vector3(at.x, 0.0, at.y)
			if HollowBuildings.on_court(p["kind"], Vector2(on.x, on.z), MapData.vec(p["size"]) if p.has("size") else Vector3.ONE):
				top = maxf(top, (f[2] * Vector3(on.x, HollowBuildings.court_floor(p["kind"]), on.z)).y)
			continue
		var sz: Vector3 = f[1]
		var xf: Transform3D = f[2]
		var local: Vector3 = f[3] * Vector3(at.x, 0.0, at.y)
		var margin := maxf(0.3, float(p.get("edge", 0.0)) + float(p.get("smooth", 0.0)) * 0.5)   # (a ragged edge slopes away: Dec 2; smoothing rounds corners)
		if GroundBlock.RunBend.bends(p):
			if not GroundBlock.RunBend.covers(p, Vector2(local.x, local.z), margin):
				continue
		elif absf(local.x) > sz.x * 0.5 - margin or absf(local.z) > sz.z * 0.5 - margin:
			continue
		elif GroundBlock.Outline.on(p) and not GroundBlock.Outline.covers(p, sz, Vector2(local.x, local.z), margin):   # (round corners, a side cropped)
			continue
		if p.has("cells"):   # (a hole cut in the block: nothing to stand on there)
			var cell := float(p.get("cell", 1.0))
			if not GroundBlock.cell_filled(str(p["cells"]).split("/"), floori((local.x + sz.x * 0.5) / cell), floori((local.z + sz.z * 0.5) / cell)):
				continue
		var top_pt := xf * Vector3(local.x, sz.y, local.z)
		if p["type"] == "ground" and not _terrain_h.is_empty():   # (a ground block bends with the land: drape.gd)
			top_pt.y += terrain_height(at) - terrain_height(Vector2(xf.origin.x, xf.origin.z))
		top = maxf(top, top_pt.y)
	return top


# ...and where somebody stands there. Swamp land's lava is walked on, so wherever the land lies lower it is the floor (every
# corner of the land's grid raised to it, as in Terrain._collide). Dec 22: half the random props on swamp land lay in the
# lava, some out of sight, and a demon copying one stood on top.
# (`top`: the ground's height there, if it is known)
func stand_height(at: Vector2, top := -INF) -> float:
	if top == -INF:
		top = ground_height(at)
	if not _terrain_h.is_empty() and map_data["terrain"]["biome"] == "swamp":
		top = maxf(top, Terrain.height_at(map_data["terrain"], _terrain_h, at.x, at.y, float(map_data["terrain"].get("water", -INF))))
	return top


func _spawn_prop(type_name: String, pos: Vector3, rot = null) -> void:
	var body := StaticBody3D.new()
	body.add_to_group("prop")
	body.set_meta("prop_type", type_name)
	body.add_child(PropLib.make_visual(type_name))
	var shape_node := CollisionShape3D.new()
	shape_node.shape = PropLib.make_shape(type_name)
	shape_node.position.y = PropLib.height(type_name) / 2.0
	body.add_child(shape_node)
	body.position = pos
	if rot == null:
		body.rotation.y = rng.randf_range(0, TAU)
	else:
		body.rotation = rot
	body.set_meta("prop_index", props.size())
	props.append(body)
	round_root.add_child(body)


# Fresh props for a round. The same seed gives the same layout on every computer,
# which is how everyone in an online match sees an identical map.
# The hunt's music: one of these each round, from the round's seed (so everyone online hears the same).
const ROUND_THEMES := ["hunt", "shuffle", "tango", "bones"]
const Characters = preload("res://scripts/characters.gd")
# What we look like (the wardrobe): an outfit for each team, saved in settings.
var outfits := {"angel": Characters.default_outfit("angel"), "demon": Characters.default_outfit("demon")}


static var Wardrobe: GDScript:   # (no round needs it)
	get:
		if Wardrobe == null:
			Wardrobe = load("res://scripts/wardrobe.gd")
		return Wardrobe
const CardFrame = preload("res://scripts/card_frame.gd")
var wardrobe_presets := []       # saved outfits: [{"name", "team", "outfit", "v"}] (LookBackups.clean, Unlocks.saved_look)


func _build_wardrobe() -> void:
	if outfit_thumbs == null:
		outfit_thumbs = load("res://scripts/outfit_thumbs.gd").new()
		add_child(outfit_thumbs)
	hud_layer.add_child(menu_pages["wardrobe"].ready_up(outfit_thumbs))


# The Wardrobe's page came up (menu_wardrobe.gd)...
func _wardrobe_opened() -> void:
	OffMain.wait()   # (a map piece being made: the crowns are made with some of the same scripts)
	_outfits_at_open = worn_outfits().duplicate(true)


# ...and was left, whichever way: back, or a lobby or a round that came up over it.
func _wardrobe_shut() -> void:
	_check_round_looks()
	if worn_outfits() != _outfits_at_open:
		set_outfits(outfits)   # (your body in its new look, and everyone told, once: not on every click)
	_outfits_at_open = {}
	_save_settings()


# ---------- a random saved look each round (Ted, Dec 21) ----------
# "...take all of your saved looks and randomly choose one for each round, rather than having to select one each round."
# A switch for each team, in the Wardrobe under "More...". The pick goes on over `outfits` (what you chose, which stays
# as it is, in settings too) and out through the same messages, always in the lobby before the round (or as we join),
# so everybody's game can build it ahead (net_game s_prebuild) and nothing about a disguise is said mid-round.
var shuffle_looks := {"angel": false, "demon": false}   # saved
var _round_looks := {}           # team -> the outfit picked for this round
var _looks_worn := true          # a round has been played in them: time for new ones
var _look_rng: RandomNumberGenerator   # (its own: the global one lays out seeded maps)
var _last_look := {}             # team -> the last one picked: not twice running
var _next_looks := {}            # practice: the next round's, picked and built during this one


# What you're wearing this round: your chosen outfits, or the saved looks chance picked.
func worn_outfits() -> Dictionary:
	if _round_looks.is_empty():
		return outfits
	var w := outfits.duplicate()
	for team in _round_looks:
		w[team] = _round_looks[team]
	return w


# A team's saved looks you can wear exactly as saved (none with a piece you don't own), each once.
func wearable_looks(team: String) -> Array:
	var out := []
	for p in wardrobe_presets:
		if p.get("team") != team:
			continue
		if Characters.own_outfit(p.get("outfit"), team) != Characters.clean_outfit(p.get("outfit"), team):
			continue
		var o: Dictionary = load("res://scripts/unlocks.gd").saved_look(p, team)
		if not o in out:
			out.append(o)
	return out


func _pick_look(team: String):
	if not shuffle_looks[team]:
		return null
	var all := wearable_looks(team)
	if all.size() > 1:
		all.erase(_last_look.get(team))
	if all.is_empty():
		return null
	if _look_rng == null:
		_look_rng = RandomNumberGenerator.new()
		_look_rng.randomize()
	_last_look[team] = all[_look_rng.randi_range(0, all.size() - 1)]
	return _last_look[team]


# New ones for the round to come (once a round: only if the last were worn). Says whether anything changed.
func _pick_round_looks() -> bool:
	if not _looks_worn:
		return false
	_looks_worn = false
	var before := worn_outfits()
	_round_looks = {}
	for team in shuffle_looks:
		var o = _next_looks[team] if _next_looks.has(team) else _pick_look(team)
		if o != null:
			_round_looks[team] = o
	_next_looks.clear()
	player.outfits = worn_outfits()
	return player.outfits != before


# The Wardrobe closed: switched on or off, looks saved or deleted. A round under way keeps the look it has.
func _check_round_looks() -> void:
	_next_looks.clear()
	for team in shuffle_looks:
		if not shuffle_looks[team]:
			_round_looks.erase(team)
		elif state == State.LOBBY and mode == "online" and not _round_looks.get(team) in wearable_looks(team):
			_round_looks.erase(team)
			var o = _pick_look(team)
			if o != null:
				_round_looks[team] = o


# ---------- two random skills each round (Ted, Dec 29) ----------
# "Please add the option for randomly chosen Skills each round." A switch for each side, in the lobby's "Pick Two Skills". As with the looks above, our own
# game draws them in the lobby before the round (or as we join), of what is on in the room, and tells the host like any other pick: who has which
# skill stays the host's word. `loadout` is what you picked yourself, and stays as it is, in settings too.
var shuffle_skills := {"angel": false, "demon": false}   # saved
var _round_skills := {}          # team -> the two drawn for this round (or taken instead of them at the shrine)
var _last_skills := {}           # team -> the last two drawn: not the same pair twice running
var _skills_played := true       # a round has been played with them: time for new ones
var _skills_late := false        # the host has older picks of ours than we do (skills_told): said again back in the lobby


# What we play with, for both sides: our own picks, or the two drawn.
func skills_now() -> Dictionary:
	var l := loadout.duplicate(true)
	for team in _round_skills:
		l[team] = _round_skills[team].duplicate()
	return l


# (a guest who hasn't been told the room's rules yet goes by the standard ones, not by their own)
func _draw_two(team: String) -> Array:
	if _look_rng == null:
		_look_rng = RandomNumberGenerator.new()
		_look_rng.randomize()
	var unknown: bool = net != null and not net.is_host and _house_told.is_empty() and state == State.LOBBY
	_last_skills[team] = Skills.draw(Skills.for_team(team).filter(func(id): return unknown or skill_on(id)), _last_skills.get(team, []), _look_rng)
	return _last_skills[team].duplicate()


# New ones for the round to come (once a round: only if the last were played with). Says whether anything changed.
func _draw_round_skills() -> bool:
	if not _skills_played:
		return false
	_skills_played = false
	var before := skills_now()
	_round_skills = {}
	for team in shuffle_skills:
		if shuffle_skills[team]:
			_round_skills[team] = _draw_two(team)
	return skills_now() != before


# In the lobby: switched on or off, or the room's rules have changed and one of the two is off here now. A round under way keeps what it has.
func _check_round_skills() -> bool:
	if state != State.LOBBY:
		return false
	var before := skills_now()
	for team in shuffle_skills:
		if not shuffle_skills[team]:
			_round_skills.erase(team)
		elif net != null:
			var two: Array = _round_skills.get(team, [])
			var can := Skills.for_team(team).filter(skill_on)
			if two.filter(func(id): return id in can).size() < mini(2, can.size()) or two.any(func(id): return id != "" and not id in can):
				_round_skills[team] = _draw_two(team)
	return skills_now() != before


func set_random_skills(team: String, on: bool) -> void:
	shuffle_skills[team] = on
	_check_round_skills()
	_apply_loadout()


# net_game.gd: a pick of ours reached the host when the round had begun. For this one we have what the host says.
func skills_told(told: Dictionary) -> void:
	_skills_late = true
	_skills_here(told)


# What chance has dealt us, for the note as a round begins ("" with our own two).
func _drawn_words() -> String:
	if not _round_skills.has(role):
		return ""
	var two: Array = player.loadout[role]
	var keys := [Keybinds.key_name("skill_1"), Keybinds.key_name("rmb")]
	var says := range(2).filter(func(i): return two[i] != "").map(func(i): return "%s (%s)" % [Skills.label(two[i]), keys[i]])
	return "" if says.is_empty() else "\nYour skills this round: " + " and ".join(PackedStringArray(says))


# Practice: the next round's looks, built in the background during this one.
func _ready_next_looks() -> void:
	for team in shuffle_looks:
		var o = _pick_look(team)
		if o != null:
			_next_looks[team] = o
			if team == role:
				Bodies.prebuild(team, o)


var _outfits_at_open := {}     # what you wore when the Wardrobe opened
var _look_ticket := 0          # the newest look waiting for its body (_apply_own_look)


# What you wear. `now` false (the Wardrobe, click by click): only remembered; your body changes and everyone hears of it
# when the Wardrobe closes (Dec 9: every click rebuilt it here and on every other screen).
func set_outfits(o: Dictionary, now := true) -> void:
	outfits = {"angel": Characters.own_outfit(o.get("angel"), "angel"), "demon": Characters.own_outfit(o.get("demon"), "demon")}
	var worn := worn_outfits()   # (a saved look picked for this round goes on over it)
	player.outfits = worn
	if not now:
		return
	for team in ["angel", "demon"]:
		Bodies.prebuild(team, worn[team])   # (built in the background, ready for the next round: body_builder.gd)
	# (hidden in a round is only first person, or a view of a blast: the body is still ours, and V or the round's end shows
	# it. Angels start in first person, so a look put on at the shrine never came: Ted, Dec 22. Hidden outside a round is
	# the menu or Creative: the next round dresses us)
	if player.possessed_type == "" and (player.visual_root.visible or state != State.LOBBY):
		_apply_own_look()
	if net:
		net.send_outfits(worn)
	elif mode == "practice" and state != State.LOBBY:
		set_bonuses_changed(SetBonuses.compute([[role, worn[role]]]))   # (practice: only our own outfit wears a set)


# The full sets in play changed (or a round begins): the numbers, the line on screen and the list under the roster.
func set_bonuses_changed(list) -> void:
	if state in [State.HIDING, State.HUNTING] and SetBonuses.clean(list) == SetBonuses.active:
		return   # (nothing new: the line on screen isn't shown again)
	SetBonuses.set_active(list)
	if scoreboard_panel.visible:
		_fill_aura_list()


# Your body in its new look once it's built (scripts/body_builder.gd): the one you have stays on till then.
func _apply_own_look(tries := 0) -> void:
	if tries == 0:
		_look_ticket += 1
	# (asked for each time: a build the shrine's picture was waiting for is dropped as the shrine closes, and the look came
	# 15 s late. Nothing happens while it is ready or on its way)
	Bodies.prebuild(player.role, player.outfits[player.role])
	var ticket := _look_ticket
	if Bodies.is_ready(player.role, player.outfits[player.role]) or tries >= 150:   # (15 s at most: then it shows its stand-in)
		player.wear_look()
		return
	get_tree().create_timer(0.1, true).timeout.connect(func():
		if ticket == _look_ticket:
			_apply_own_look(tries + 1))
var round_theme := "hunt"


var _next_seed := 0   # the next round's, already picked (_map_work, _next_props); 0: not
var _ahead_of := []   # what a round with it lays out, worked out for...
var _ahead_for := []  # ...[PLACED_PROPS, the seed]


# The seed the round starting now gets: the one its props were made ahead for, if there is one.
func take_seed() -> int:
	var s := _next_seed if _next_seed != 0 else randi()
	_next_seed = 0
	return s


# What the next round lays out, [[kind, ...], ...], for PropsAhead.tick. Its seed is picked here, unless it will come from
# the host. The same list until the map or the seed changes.
func _next_props() -> Array:
	if net != null and not net.is_host:
		return PLACED_PROPS
	if _next_seed == 0:
		_next_seed = randi()
	if _ahead_for.is_empty() or not is_same(_ahead_for[0], PLACED_PROPS) or _ahead_for[1] != _next_seed:
		_ahead_for = [PLACED_PROPS, _next_seed]
		_ahead_of = PLACED_PROPS + _scattered(_next_seed)
	return _ahead_of


# The kinds of props (and bots) a round with this seed scatters and where, [[kind, spot], ...]: the same draws as
# _reset_round_props and start_round, nothing made. To have them made ahead, and to start nobody inside one (round_starts).
func _scattered(seed_value: int) -> Array:
	var was := [rng.seed, rng.state, used_spots]
	rng.seed = seed_value
	used_spots = []
	var out := []
	for i in PROP_COUNT + BOT_COUNT:
		var t := PropLib.scatter_pick(rng)
		var at := _random_spot(_reach(t))
		rng.randf_range(0, TAU)
		out.append([t, Vector2(at.x, at.z)])
	rng.seed = was[0]
	rng.state = was[1]
	used_spots = was[2]
	return out


func _reset_round_props(seed_value: int) -> void:
	FrameProbe.note("waiting for what was being made ahead")   # (both named in the log if the game stood still for them: standstill.gd)
	OffMain.wait()   # (props being made ahead for a map just left)
	FrameProbe.note("the round's props")
	round_theme = ROUND_THEMES[absi(seed_value) % ROUND_THEMES.size()]
	Models.TownFronts.TownWindows.set_round(seed_value)   # (each round a new night: other town windows lit)
	if round_root:
		round_root.free()
	round_root = Node3D.new()
	add_child(round_root)
	_stop_settling()
	_glass_broken.clear()   # (every window is whole again)
	used_spots.clear()
	props.clear()
	cherubs.clear()
	powerups.reset()
	_auth_cherubs.clear()
	_auth_fires.clear()
	_clear_pools()
	fires.clear()
	_pushed_off.clear()
	_jingled.clear()
	_jingles = 0
	_hatches.clear()
	_on_rail.clear()
	_possessions.clear()
	rng.seed = seed_value
	bouncies.clear()
	for i in ONE_USE_BOUNCIES.size():
		var b: Node3D = Bouncy.new()
		b.bouncy_id = i
		b.one_use = true
		b.on_used = _on_bouncy_used
		round_root.add_child(b)
		b.position = ONE_USE_BOUNCIES[i]
		b.skin = ONE_USE_LOOKS[i] if i < ONE_USE_LOOKS.size() else 0
		bouncies[i] = b
	# Props placed by hand on the map, then the random ones.
	_laid_out = MapDeal.of(PLACED_PROPS, seed_value)
	for pp in _laid_out:
		_spawn_prop(pp[0], pp[1], pp[2])
		if pp.size() > 3 and pp[3]:
			props[props.size() - 1].set_meta("no_possess", true)   # (Creative: copy it, but can't possess it)
		if pp.size() > 5 and pp[5]:
			props[props.size() - 1].set_meta("no_copy", true)   # (Creative: nobody can change into it; copy_allowed)
	for i in PROP_COUNT:
		var t := PropLib.scatter_pick(rng)
		_spawn_prop(t, _random_spot(_reach(t)))
	# Anything placed in the air, hanging off an edge or leaning falls the way it really would (three looks:
	# what was resting on something that fell comes down after it).
	for wait: float in [0.25, 2.0, 5.0]:
		var settle := Timer.new()
		settle.one_shot = true
		settle.wait_time = wait
		settle.autostart = true
		settle.timeout.connect(func(): _settle_props())
		round_root.add_child(settle)
	FrameProbe.note("after the round's props")
	# (every belt and big wheel is at its start when the round begins, on all screens alike: by the host's clock, net_game.gd s_round_start)
	Rides.round_begins(get_tree(), net.ride_zero if mode == "online" and net != null else Rides.host_now())
	HoopCheer.watch(self)
	PowerLinks.round_start(self)   # (powerables: every link starts off; linked props can't be possessed)


# Where a team starts: a spot of their own for each (start_spots.gd), found once for a map, a start and a body size.
var _starts := {}            # role -> [what they were found for, the spots]
var _map_built_at := 0       # (physics step the map was finished in: its walls can be felt from the next but one)

func start_spots(for_role: String) -> Array[Vector3]:
	var of := [_map_built_at, ANGEL_SPAWN if for_role == "angel" else DEMON_SPAWN, Bodies.scale_for(for_role)]
	if _starts.has(for_role) and _starts[for_role][0] == of:
		return _starts[for_role][1]
	var t := Time.get_ticks_usec()
	var spots: Array[Vector3] = StartSpots.find(self, for_role)
	if Engine.get_physics_frames() >= _map_built_at + 2:
		_starts[for_role] = [of, spots]
		print("[starts] %s: %d spots (%.1f ms)" % [for_role, spots.size(), (Time.get_ticks_usec() - t) / 1000.0])
	return spots


func spawn_point(for_role: String, index: int) -> Vector3:
	var spots := start_spots(for_role)
	return spots[index % spots.size()]


# A start for each of these ("angel" / "demon"), no two the same, clear of what a round with this seed scatters about.
func round_starts(roles: Array, seed_value: int) -> Array[Vector3]:
	return StartSpots.deal(self, roles, _scattered(seed_value).slice(0, PROP_COUNT).map(func(e: Array) -> Array: return [e[1], _reach(e[0])]))


func _spawn_bot(type_name: String, pos: Vector3) -> void:
	var bot := BotDemon.new()
	bot.quiet = _test_play()   # (testing a map from Creative: no taunting bots; Ted, Dec 14)
	bot.setup(type_name)
	bot.position = pos
	bot.rotation.y = rng.randf_range(0, TAU)
	bot.caught.connect(_on_bot_caught)
	round_root.add_child(bot)


# ---------- menus ----------

func _panel(min_width: float) -> Array:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.set_meta("over_menus", true)
	hud_layer.add_child(panel)
	# It scrolls if it's taller than the screen (big text sizes).
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	scroll.add_child(margin)
	_scroll_panels.append([scroll, margin])
	margin.minimum_size_changed.connect(_fit_panels.call_deferred)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = min_width
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	return [panel, box]


# Size each panel to its contents, but no taller than the screen (then it scrolls).
func _fit_panels() -> void:
	var room := get_viewport().get_visible_rect().size.y - 24.0
	for e in _scroll_panels:
		var need: Vector2 = e[1].get_combined_minimum_size()
		var bar := 14.0 if need.y > room else 0.0
		e[0].custom_minimum_size = Vector2(need.x + bar, minf(need.y, room))
		var panel: Control = e[0].get_parent()
		panel.reset_size()
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)


func set_ui_scale(v: float, announce := false) -> void:
	ui_scale = clampf(v, UI_SCALES[0], UI_SCALES[-1])
	get_window().content_scale_factor = ui_scale
	_fit_panels.call_deferred()
	menus.measure()
	if announce:
		notice("Text size %d%%   (Ctrl + / Ctrl - to change)" % roundi(ui_scale * 100.0), 3.0)


func _step_ui_scale(dir: int) -> void:
	var i := 0
	for k in UI_SCALES.size():
		if absf(UI_SCALES[k] - ui_scale) < absf(UI_SCALES[i] - ui_scale):
			i = k
	set_ui_scale(UI_SCALES[clampi(i + dir, 0, UI_SCALES.size() - 1)], true)
	_save_settings()


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 40
	b.pressed.connect(action)
	parent.add_child(b)
	return b


# ---------- the paused menu (its page: menu_lobby.gd) ----------

func close_pause() -> void:
	menus.close()


# Practice, or testing a map: try it from either side (Ted, Nov 26).
func switch_side() -> void:
	menus.close()
	role = "demon" if role == "angel" else "angel"
	if editor != null:
		editor.test_role = role
	start_round()
	_refresh_mouse()


# (Ted, Dec 3: stopping a real round mid-way meant leaving the room; the host can end it for everyone and keep the room.)
func _can_stop_round() -> bool:
	return mode == "online" and net != null and net.is_host and not net.test_round \
			and state in [State.HIDING, State.HUNTING, State.ENDED]


func stop_round() -> void:
	if not _can_stop_round():
		return
	menus.close()
	net.host_stop_round()
	_refresh_mouse()


func _try_leave() -> void:
	if mode == "practice" and editor != null and editor.testing and editor.dirty:
		back_to_editor()   # (Test play with changes that aren't saved: asked about them as when leaving Creative itself)
		editor.ask_leave()
	elif mode == "online":
		menu_pages["lobby"].ask_leave()   # (asked first: one click on the wrong button, and you'd left the whole game)
	else:
		_show_menu("")


# ---------- Settings & Controls (menu_settings.gd; what is on its pages: settings_pages.gd) ----------
# A page of the menus: a step further than where it was opened (the main menu, the lobby, a paused round), and back to that. Over
# Creative it is a base of its own. What was saved counts from the start (_load_settings).


# `page`: where to open it ("": where it was last).
func open_settings(page := "") -> void:
	if menus.has_page("settings"):
		return
	if menus.base == "" and mode == "editor":
		menus.open("settings", [["building", null]])
	else:
		_menu_for("settings")
	if page != "":
		menu_pages["settings"].go(page)


# A page that is a step further in from anywhere, also when one is playing.
func _menu_for(id: String) -> void:
	if menus.base == "":
		menus.open("esc")
	menus.go(id)


func close_settings() -> void:
	if not menus.has_page("settings"):
		return
	if menus.base == "settings":
		_off_the_editor()
	else:
		_before_page("settings")
	_save_settings()
	_refresh_mouse()


# A page that lay over Creative goes.
func _off_the_editor() -> void:
	menus.close()
	if mode == "editor" and editor != null and editor.active():
		editor.ui.visible = true
		hud_layer.visible = false


# Back to the page before that one, whatever lies over it.
func _before_page(id: String) -> void:
	while not menus.windows.is_empty():
		menus.shut()
	for i in menus.stack.size():
		if menus.stack[i][0] == id:
			menus.jump(i - 1)
			return


# One of them was changed by something else than a click on its page.
func settings_told() -> void:
	menu_pages["settings"].refresh()


# ---------- Save a report (report.gd puts it together, menu_report.gd shows it) ----------
# From Settings, a paused round, and the main menu's line after a game that ended by itself, and back to that.
var report: Node               # report.gd, from the start: it keeps the frame rate of the last minutes


func open_report() -> void:
	if report != null and not menus.has_page("report"):
		_menu_for("report")


# The last game ended by itself: one quiet line in the main menu, never a pop-up. Gone once it is clicked, or once something is played.
var report_offered := false

func offer_report() -> void:
	report_offered = true
	menus.redraw()


func close_report() -> void:
	if menus.has_page("report"):
		_before_page("report")


# One of the settings on its pages.
func setting(id: String) -> Variant:
	match id:
		"graphics": return Graphics.preset_index() if _graphics_later < 0 else _graphics_later
		"graphics_auto": return load("res://scripts/perf.gd").by_itself()
		"render_scale": return load("res://scripts/perf.gd").render_scale
		"fullscreen": return fullscreen
		"show_fps": return fps_label.visible
		"soft_flashes": return SoftFlashes.on
		"music": return _music_volume
		"sound": return _sound_volume
		"tutorial_voice": return tutorial_voice
		"ui_scale": return ui_scale
		"chat_size": return chat_font_size
		"mouse_speed": return Player.mouse_speed
		"invert_look": return Player.invert_look
		"shared_maps": return MapData.shared_dir
	push_error("no such setting: %s" % id)
	return null


# ...changed: it counts at once, and is saved when the screen closes.
func set_setting(id: String, value: Variant) -> void:
	match id:
		"graphics": _pick_graphics(int(value))
		"render_scale": load("res://scripts/perf.gd").set_render_scale(value, get_viewport())
		"fullscreen": _set_fullscreen(value)
		"show_fps": fps_label.visible = value
		"soft_flashes": SoftFlashes.put(value)
		"music", "sound":
			if id == "music":
				_music_volume = value
			else:
				_sound_volume = value
			_apply_volumes()
		"tutorial_voice": tutorial_voice = value
		"ui_scale": set_ui_scale(value)
		"chat_size": _set_chat_size(int(value))
		"mouse_speed": Player.mouse_speed = clampf(value, 0.1, 3.0)
		"invert_look": Player.invert_look = value
		"shared_maps":
			_set_shared_dir(value)
			_save_settings()
		_: push_error("no such setting: %s" % id)


# With another Graphics setting Godot drops every finished shader (the sun's shadow filter changes) and the game stands still, 12 to
# 18 s for High on a good PC (Dec 28), everybody's round with it when it is the host's. So one picked in a round with others counts once that is over
# (as the game's own steps down do: perf.gd). It is saved at once.
var _graphics_later := -1        # (-1: none waits)

func graphics_wait() -> bool:
	return _graphics_later >= 0 and _in_online_round()


func _pick_graphics(i: int) -> void:
	if i != Graphics.preset_index() and (_in_online_round() or not FirstDraw.halt()):   # (or till the driver is through with what it is at: a second or two)
		_graphics_later = i
		load("res://scripts/perf.gd").preset_applied(i, true)
	else:
		_set_graphics(i)


func _set_graphics(i: int) -> void:
	_graphics_later = -1
	FirstDraw.halted = false
	if i == Graphics.preset_index():
		load("res://scripts/perf.gd").preset_applied(i, true)
	else:
		Standstill.did("graphics set to %s" % Graphics.PRESET_NAMES[clampi(i, 0, Graphics.PRESET_NAMES.size() - 1)])
		graphics.apply_preset(i, true)
		PlainFirst.other_settings(self)


func _in_online_round() -> bool:
	return mode == "online" and state in [State.HIDING, State.HUNTING]


func _tick_graphics() -> void:
	if _graphics_later >= 0 and not _in_online_round() and FirstDraw.halt():
		_set_graphics(_graphics_later)   # (asked a second time in the same frame, the driver is looked at anew: that was 8 s without a click counting on that page. Dec 31)
		settings_told()


func keys_changed() -> void:
	_save_settings()


func room_code() -> String:
	return _room_code if net != null else ""


func try_sound() -> void:
	_play("powerup")   # (how loud is that?)


# Without a frame, over the whole monitor. Only the real game, by hand, ever does it: not a test, a bot or a tool.
var fullscreen := false
var _window_was := Window.MODE_WINDOWED   # (a window that filled the screen does so again afterwards)


func _set_fullscreen(on: bool) -> void:
	fullscreen = on
	if not _map_can_wait():
		return
	var w := get_window()
	if on != (w.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]):
		if on:
			_window_was = w.mode
		w.mode = Window.MODE_FULLSCREEN if on else _window_was


func _set_shared_dir(dir: String) -> void:
	MapData.shared_dir = dir.strip_edges()


func choose_shared_maps() -> void:
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	fd.title = "Pick the shared maps folder (one your cloud drive syncs)"
	fd.use_native_dialog = true
	if MapData.shared_dir != "":
		fd.current_dir = MapData.shared_dir
	fd.dir_selected.connect(func(d):
		set_setting("shared_maps", d)
		settings_told()
		fd.queue_free())
	fd.canceled.connect(fd.queue_free)
	add_child(fd)
	fd.popup_centered_ratio(0.6)


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventJoypadButton:
		Bodies.BodyBuilder.last_input_ms = Time.get_ticks_msec()   # (first draws of looks wait for a quiet moment)
	# Ctrl + / Ctrl - / Ctrl 0: text size, anywhere (menus, rounds, Creative)
	if event is InputEventKey and event.pressed and not event.echo and (event.ctrl_pressed or event.meta_pressed):
		var k: Key = event.physical_keycode
		if k in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
			_step_ui_scale(1)
			get_viewport().set_input_as_handled()
			return
		if k in [KEY_MINUS, KEY_KP_SUBTRACT]:
			_step_ui_scale(-1)
			get_viewport().set_input_as_handled()
			return
		if k in [KEY_0, KEY_KP_0]:
			set_ui_scale(1.0, true)
			_save_settings()
			get_viewport().set_input_as_handled()
			return


# Host: Start round, pressed or (net_game._tick_next_round) come to by itself.
func start_online_round(by_itself := false) -> void:
	if net == null:
		return
	_fresh_map()
	if not _times_given:
		net.hide_time = hide_secs
		net.hunt_time = hunt_secs
	net.start_round(by_itself)


# ---------------- the next round by itself (Ted, Dec 21; net_game.gd decides, next_round.gd shows it) ----------------
var next_round                   # the countdown and the Ready button
var _times_given := false        # tests: --hide= / --hunt= given


func online_next_round(kind: int, seconds: float, names: Array, loading: int) -> void:
	next_round.told(kind, seconds, names, loading)
	menus.refresh()


# The name the lobby knows us by (the host may have changed the one we typed).
func my_lobby_name() -> String:
	if net != null and net.is_host and net.peers.has(1):
		return net.peers[1]["name"]
	for row in scoreboard_rows:
		if row[5]:
			return row[0]
	return ""


# ---------------- playing alone online ----------------
# Host, alone in a round, and someone joined: the round restarts with them when the countdown runs out,
# unless the host keeps it going (Ted, Nov 26).
func solo_join_prompt(who: String, seconds: float) -> void:
	if _solo_popup == null:
		var parts := _panel(380)
		_solo_popup = parts[0]
		var box: VBoxContainer = parts[1]
		_solo_label = Label.new()
		_solo_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_solo_label.custom_minimum_size.x = 360
		box.add_child(_solo_label)
		_button(box, "Keep my round going (they join it)", func():
			_solo_popup.visible = false
			if net:
				net.solo_keep()
			_refresh_mouse())
		_button(box, "Restart now", func():
			_solo_popup.visible = false
			if net:
				net.solo_restart()
			_refresh_mouse())
	_solo_until = _now() + seconds
	_solo_popup.set_meta("who", who)
	_solo_popup.visible = true
	_solo_tick()
	_refresh_mouse()


func _solo_tick() -> void:
	if _solo_popup == null or not _solo_popup.visible:
		return
	var left := _solo_until - _now()
	if left <= 0.0 or net == null or not net.solo_round:
		_solo_popup.visible = false
		_refresh_mouse()
		if net and net.solo_round:
			net.solo_restart()
		return
	_solo_label.text = "%s joined! Restarting the round with them in %d..." % [_solo_popup.get_meta("who"), ceili(left)]
	get_tree().create_timer(0.25).timeout.connect(_solo_tick)


# ---------------- what a host sets for the room (Dec 28): begin ----------------
# The menus' side of host_sets.gd (rules and rotations saved by name) and of net_game.gd (the password, "What's different here?").
const HostSets = preload("res://scripts/host_sets.gd")
signal password_wanted(wrong: bool)   # a guest: the room has a password. Answer: answer_password. (wrong: what was typed last was)
signal house_changed                  # a guest: the host has said what the room plays by (house_here), or changed something
var host_sets := HostSets.new(self)
var room_password := ""               # host: who comes in has to know it ("": nobody has to). Never print it (net_game.gd _knows_word)
var _house_told := {}                 # guest: what the host said
var _skills_held := false             # the skills in play aren't the picked ones: some are off here


# net_game.gd: the host asks for the password.
func ask_password(wrong: bool) -> void:
	password_wanted.emit(wrong)


# False: nothing was typed, or nobody asked.
func answer_password(word: String) -> bool:
	return net != null and net.say_word(word)


# net_game.gd: what the room plays by. Only to be read: the rules of a round come with the round.
func house_told(d: Dictionary) -> void:
	_house_told = d
	if _check_round_skills():
		_apply_loadout()
	house_changed.emit()


# Our own, for the rooms we open: {"rules", "hide", "hunt", "idle", "auto_next", "auto_secs"} (host_sets.gd), and how it is put to use.
func house_now() -> Dictionary:
	var h := {"rules": active_rules()}
	h.merge(_house_times())
	return h


func use_house(h: Dictionary) -> void:
	rules_use_custom = not GameRules.is_standard(h["rules"])
	if rules_use_custom:
		rules_custom = GameRules.clean(h["rules"])
	_use_house_times(h)


# The room we are in, whoever is its host. house_words: what isn't standard there, line by line.
func house_here() -> Dictionary:
	return _house_told if net != null and not net.is_host and not _house_told.is_empty() else house_now()


func house_words() -> PackedStringArray:
	return HostSets.in_words(house_here())


# May this skill be used here? (In a round: in that one.)
func skill_on(id: String) -> bool:
	var playing := state != State.LOBBY and mode in ["online", "practice"]
	return GameRules.skill_on(id, GameRules.current if playing else house_here()["rules"])


# Our picks, without those that are off in this round. (`loadout` stays as it was picked, and is what gets saved.)
func _skills_here(mine := skills_now()) -> void:
	var off: Dictionary = GameRules.current.get("skills_off", {})
	player.loadout = {"angel": Skills.without(mine["angel"], off), "demon": Skills.without(mine["demon"], off)}
	_skills_held = not off.is_empty() or mine != loadout


# "Try it in practice" under a skill's lesson (menu_info.gd): one we haven't picked, in this round only. Nothing of it is saved, and the
# next round starts with our own two.
func lend_skill(id: String) -> void:
	if role != Skills.SKILLS.get(id, {}).get("team", "") or id in player.loadout[role]:
		return
	player.loadout[role] = [id, player.loadout[role][0]]
	_skills_held = true
	_toast("%s: %s, for this round" % [Keybinds.key_name("skill_1"), Skills.label(id)], 4.0)


func _skills_for_round() -> void:
	if _skills_held or not _round_skills.is_empty() or not GameRules.current.get("skills_off", {}).is_empty():
		_skills_here()


func _new_room() -> void:   # (_make_net)
	_house_told = {}
	net.idle_limit = _house_times()["idle"]


# The times, where the menus keep them. (These two are all that knows of them.)
func _house_times() -> Dictionary:
	return {"hide": hide_secs, "hunt": hunt_secs, "idle": idle_secs, "auto_next": auto_next, "auto_secs": auto_secs}


func _use_house_times(h: Dictionary) -> void:
	hide_secs = h["hide"]
	hunt_secs = h["hunt"]
	idle_secs = h["idle"]
	auto_next = h["auto_next"]
	auto_secs = h["auto_secs"]
	_tell_room()
	if menus.at("rules"):
		menu_pages["rules"].told()   # (in place: a hundred rows aren't made anew for one number)
	else:
		menus.redraw()
# ---------------- what a host sets for the room: end ----------------


# ---------------- game rules ----------------

func active_rules() -> Dictionary:
	return GameRules.clean(rules_custom) if rules_use_custom else GameRules.standard()


# A skill picker with the skills' icons, on the button and down its list.
const PICKER_ICON := 34

func _skill_icons_on(ob: OptionButton) -> void:
	ob.add_theme_constant_override("icon_max_width", PICKER_ICON)
	ob.get_popup().add_theme_constant_override("icon_max_width", PICKER_ICON)


# The "?" beside a skill picker of the shrine: the Tutorial, at the skill picked there.
func _ask_button(row: Control, ob: OptionButton) -> void:
	var b := Button.new()
	b.text = "?"
	b.custom_minimum_size = Vector2(30, 0)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "See this skill in action"
	b.pressed.connect(func():
		var id := str(ob.get_selected_metadata()) if ob.selected >= 0 else ""
		open_tutorial(id if id != "" else Skills.for_team(role)[0]))
	row.add_child(b)


func _apply_loadout() -> void:
	player.loadout = skills_now()
	if _settings_loaded:
		_save_settings()
	if net:
		net.send_loadout(skills_now())


func _load_settings() -> void:
	_settings_loaded = false   # (nothing saves until it's all read back in, or half-loaded settings would overwrite the file)
	SafeFile.load_config(_settings, SETTINGS_PATH)
	my_name = str(_settings.get_value("player", "name", ""))
	join_address = str(_settings.get_value("net", "address", ""))
	join_port = str(_settings.get_value("net", "port", Facts.PORT))
	for team in ["angel", "demon"]:
		loadout[team] = Skills.clean_loadout(team, _settings.get_value("skills", team, Skills.DEFAULTS[team]))
	# Picks saved before Fly became a skill (v0.3.1) wouldn't include it: reset once.
	if _settings.get_value("skills", "version", 1) < 2:
		loadout["demon"] = Skills.DEFAULTS["demon"].duplicate()
	var by_chance = _settings.get_value("skills", "shuffle", {})
	for team in shuffle_skills:
		shuffle_skills[team] = by_chance is Dictionary and by_chance.get(team) == true
	_apply_loadout()
	tutorial_voice = bool(_settings.get_value("tutorial", "voice", true))
	_warned = bool(_settings.get_value("tutorial", "warned", false))
	SoftFlashes.put(bool(_settings.get_value("options", "soft_flashes", false)))
	_offer_due = bool(_settings.get_value("tutorial", "offer", not _settings.has_section("player")))   # (nothing saved yet: a first start)
	var saved_keys := {}
	if _settings.has_section("keys"):
		for action in _settings.get_section_keys("keys"):
			saved_keys[action] = str(_settings.get_value("keys", action))
	Keybinds.setup(saved_keys)
	if _settings.has_section_key("keys", "taunt_signature"):
		_settings.erase_section_key("keys", "taunt_signature")   # (the second taunt key, gone since Dec 25: keybinds.gd setup)
	_music_volume = clampf(float(_settings.get_value("options", "music", SettingsPages.MUSIC)), 0.0, 1.0)
	_sound_volume = clampf(float(_settings.get_value("options", "sound", SettingsPages.SOUND)), 0.0, 1.0)
	_apply_volumes()
	Player.mouse_speed = clampf(float(_settings.get_value("options", "mouse_speed", 1.0)), 0.1, 3.0)
	Player.invert_look = bool(_settings.get_value("options", "invert_look", false))
	_set_fullscreen(bool(_settings.get_value("options", "fullscreen", false)))
	load("res://scripts/perf.gd").use(_settings)
	var q := Graphics.first_preset(_settings)   # (the saved one; on a first launch, picked for this PC: perf.gd)
	graphics.apply_preset(q)
	host_sets.load_from(_settings)
	set_ui_scale(float(_settings.get_value("options", "ui_scale", 1.0)))
	_set_shared_dir(str(_settings.get_value("options", "shared_maps", "")))
	# Saved looks are kept exactly as saved (Ted, Dec 14, lost his: v0.13.0 swapped every look's unowned pieces for the
	# starter set right here and the next save wrote that over them). Pieces are swapped only where a look is shown or
	# worn (own_outfit there), and today's backup is made before anything else touches them (look_backups.gd).
	wardrobe_presets = LookBackups.clean(_settings.get_value("wardrobe", "presets", [])).slice(0, LookBackups.MAX_LOOKS)
	LookBackups.keep(wardrobe_presets)
	Inventory.keep = clampi(int(_settings.get_value("inventory", "keep", 1)), 1, Inventory.KEEP_MOST)
	Inventory.save_keep = _save_settings
	var sh = _settings.get_value("wardrobe", "shuffle", {})
	for team in shuffle_looks:
		shuffle_looks[team] = sh is Dictionary and sh.get(team) == true
	_load_host_settings()
	# New players are dealt two random starter sets a team (Ted, Dec 17), no choice to make. Before the look is read: what you
	# don't own falls back to your starter set, and with none dealt yet that was Novice and Scamp for everyone (Dec 26).
	var unl = load("res://scripts/unlocks.gd")
	if unl.needs_starters():
		unl.deal_starters()
	set_outfits(_settings.get_value("wardrobe", "outfits", {}) if typeof(_settings.get_value("wardrobe", "outfits", {})) == TYPE_DICTIONARY else {})
	_settings_loaded = true
	_show_map_names.call_deferred()
	_warm_looks.call_deferred()
	fps_label.visible = bool(_settings.get_value("options", "show_fps", false))
	_set_chat_size(clampi(int(_settings.get_value("options", "chat_size", 22)), 12, 40))


var _settings_loaded := false


# What a host sets besides the rules, times and password (host_sets.gd), read back. (An older version may have saved none of it, or a
# value of another kind: then what it comes with.)
func _load_host_settings() -> void:
	next_map_how = clampi(int(HostSets.number(_settings.get_value("host", "next_map", MapVote.VOTE), MapVote.VOTE)), 0, MapVote.SURPRISE)
	guests_build = HostSets.yes(_settings.get_value("host", "guests_build", false), false)
	host_direct = HostSets.yes(_settings.get_value("host", "direct", false), false)


func _save_host_settings() -> void:
	for v in [["next_map", next_map_how], ["guests_build", guests_build], ["direct", host_direct]]:
		_settings.set_value("host", v[0], v[1])


# Every look the Wardrobe is likely to show, its pieces kept on disk in the background (Ted, Dec 10: the Wardrobe "still
# takes way too long... I want nearly instantaneous outfit changes"; piece_cache.gd): yours, your saved looks, every
# stock set, and yours in every skin. Only built the first time (and after an update changed a skin).
func _warm_looks() -> void:
	# (Dec 25: all of it in one go was 0.3 s of every start. It waits for the menu, then asks for a few looks a frame)
	while loading != null:
		await get_tree().process_frame
	var list := []
	for team in ["angel", "demon"]:
		list.append([team, outfits[team]])
	for p in wardrobe_presets:
		list.append([p["team"], load("res://scripts/unlocks.gd").saved_look(p, p["team"])])   # (stored as saved: worn as owned)
	# (Dec 25: the stock sets come ready built with the game now. Each was still drawn once behind the menu, half a minute and more of
	# stops on every start, and their pipelines filled the graphics card's cache until it had to be emptied: every start cold again.)
	if Characters.PieceCache._index().is_empty():
		for team in ["angel", "demon"]:
			for m in Characters.matching_sets(team):
				list.append([team, m[1]])
	for team in ["angel", "demon"]:
		for s in Characters.options("skin", team):
			var o: Dictionary = outfits[team].duplicate()
			o["skin"] = s[0]
			list.append([team, o])
	for i in range(0, list.size(), 4):
		Bodies.warm(list.slice(i, i + 4))
		if DisplayServer.get_name() != "headless":
			await get_tree().process_frame


# Whatever closes the game (Quit, the window's X, the updater restarting it), what you chose is kept.
func _exit_tree() -> void:
	if editor != null:
		editor.let_go()   # (Quit, or the updater restarting: no close request, but the map's lock goes too)
	if _settings_loaded:
		_save_settings()
	Progress.same_copy()   # (its kept copy, if the last save was a moment ago)
	ClosingLog.step("saved; waiting for the background tasks (%d still at it)" % BgTasks.pending())
	# Every background task is waited for here, while GDScript still exists: one left to the engine's own shutdown
	# crashed every Quit (scripts/bg_tasks.gd says why). Before release(): a task may still be using a source body.
	preload("res://scripts/bg_tasks.gd").finish_all()
	_free_unplaced()   # (after them: a task may have been making one)
	ClosingLog.step("waiting for the body builder (at work: %s)" % Bodies.BodyBuilder.working())
	Characters.release()
	ClosingLog.step("our own waits are over: the last nodes leave")


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE:
		CacheGuard.on_start()   # (the pipeline cache's size cap; old cache files)
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		close_game()


# Closing the game: Quit, the window's X, the updater restarting it. What you chose is kept, and the body builder and
# the background tasks are wound down BEFORE the game quits, while frames still run (Dec 17, RL: the update screen's
# "Restarting..." froze and only Task Manager closed it). A body part way built on the builder's thread loads models
# and asks the RenderingServer things that only the main loop answers; quit() used to wait for it with the main loop
# already gone, and neither side ever moved. The window goes down at once (a body being built can take seconds to finish);
# anything still at it after 30 s: the game ends itself (settings saved).
var _closing := false


func _effects_loading() -> bool:
	return Kits.there("fx_warmup") and FxWarmup.loading


func close_game() -> void:
	if _closing:
		ClosingLog.step("asked twice: quitting at once")
		ClosingLog.leaving(get_tree())
		get_tree().quit()   # (asked twice: go now)
		return
	_closing = true
	if report != null:
		report.closing()
	ClosingLog.step("asked to close (%s): frames go on till the body builder (at work: %s) and %d background tasks are done" % [mode,
			Bodies.BodyBuilder.working(), BgTasks.pending()])
	if editor != null:
		if editor.active() or _in_test_round():
			editor.save_on_closing()   # (what isn't saved goes in a copy, never over the map's own file)
		editor.let_go()   # (the lock on a shared map we had open in Creative)
	if _settings_loaded:
		_save_settings()
	MapCache.PieceCopies.stop()
	BgTasks.stopping = true
	Bodies.BodyBuilder.wind_down()
	var saving := CacheGuard.closing()   # (a pipeline cache save under way at quit: a hang)
	if Bodies.BodyBuilder.working() or BgTasks.pending() > 0 or _effects_loading() or saving > 0:
		AudioServer.set_bus_mute(0, true)
		get_window().mode = Window.MODE_MINIMIZED   # (the main window can't be hidden)
	var t := Time.get_ticks_msec()
	var ours := t   # (when any of our own work was still going on last)
	while true:
		if Bodies.BodyBuilder.working() or BgTasks.pending() > (1 if CacheGuard.waits() else 0) or _effects_loading() or Time.get_ticks_msec() - t < saving:
			ours = Time.get_ticks_msec()
		elif CacheGuard.drained():
			break
		if Time.get_ticks_msec() - t > 30000:
			push_warning("closing: still busy after 30 s (body builder %s, %d background tasks): ending the game" % [Bodies.BodyBuilder.working(), BgTasks.pending()])
			ClosingLog.step("still busy after 30 s: ending the game (that is not a hang)")
			OS.kill(OS.get_process_id())
			return
		if Time.get_ticks_msec() - ours > 6000:
			# (after a first visit there can be minutes of them. What a picture waits for was saved as the map came: save_soon)
			ClosingLog.step(ClosingLog.DRIVER)
			OS.kill(OS.get_process_id())
			return
		await get_tree().process_frame
	ClosingLog.step("quitting: one last picture")
	ClosingLog.leaving(get_tree())
	get_tree().quit()


# Over Steam everybody goes by their Steam name (Ted, Dec 28; the host's game asks Steam for it: net_game.gd _answer_door). The box shows
# ours, and the name typed in it for games without Steam stays in the settings.
func _use_steam_name() -> void:
	if _steam_way != "on" or not SteamApi.start() or SteamApi.my_name() == "":
		return
	my_name = SteamApi.my_name()
	name_is_steams = true


func _save_settings() -> void:
	if not name_is_steams:
		_settings.set_value("player", "name", my_name)
	_settings.set_value("net", "address", join_address)
	_settings.set_value("net", "port", _port())
	_settings.set_value("skills", "angel", loadout["angel"])
	_settings.set_value("skills", "demon", loadout["demon"])
	_settings.set_value("skills", "version", 2)
	_settings.set_value("skills", "shuffle", shuffle_skills)
	_settings.set_value("tutorial", "voice", tutorial_voice)
	_settings.set_value("tutorial", "offer", _offer_due)
	_settings.set_value("tutorial", "warned", _warned)
	_settings.set_value("options", "soft_flashes", SoftFlashes.on)
	for a in Keybinds.ACTIONS:
		_settings.set_value("keys", a[0], Keybinds.current(a[0]))
	_settings.set_value("options", "music", _music_volume)
	_settings.set_value("options", "sound", _sound_volume)
	_settings.set_value("options", "graphics", maxi(int(setting("graphics")) - 1, 0))
	host_sets.save_to(_settings)
	_settings.set_value("options", "chat_size", chat_font_size)
	_settings.set_value("options", "show_fps", fps_label.visible)
	_settings.set_value("options", "mouse_speed", Player.mouse_speed)
	_settings.set_value("options", "invert_look", Player.invert_look)
	_settings.set_value("options", "fullscreen", fullscreen)
	_settings.set_value("options", "ui_scale", ui_scale)
	_settings.set_value("options", "shared_maps", MapData.shared_dir)
	if waiting_game != null:
		_settings.set_value("options", "imp_best", waiting_game.best)
	_save_host_settings()
	_settings.set_value("wardrobe", "shuffle", shuffle_looks)
	_settings.set_value("wardrobe", "outfits", outfits)
	_settings.set_value("wardrobe", "presets", wardrobe_presets)
	_settings.set_value("inventory", "keep", Inventory.keep)
	SafeFile.save_config(_settings, SETTINGS_PATH)
	LookBackups.keep(wardrobe_presets)   # (a look saved today goes into today's backup too; a delete never shrinks it)


# `way`: the pages to stand at, [["main", null], ["play", null], ...]. Left out: the main menu, or from a lobby where one came in.
func _show_menu(message: String, way: Array = []) -> void:
	if way.is_empty() and menus.base == "lobby":
		way = menus.stack.slice(0, menus.floor_at)
	joining = ""
	waiting_for = 0
	if Kits.there("plain_first"):
		PlainFirst.rest()
	if booted and mode != "editor" and state != State.LOBBY and not _map_drawn and DisplayServer.get_name() != "headless" and not PlainFirst.busy:
		_map_drawn = true
		FirstDraw.now_drawn(get_children().filter(func(c): return c != title_screen))   # (just played on)
	var a_guest: bool = net != null and not net.is_host
	if net:
		net.leave()
		net.name = "NetOld"
		net.queue_free()
		net = null
	_host_map = {}
	var was_building: bool = editor != null and (editor.active() or editor.testing)
	if editor != null and editor.testing:
		_keep_editor_map()   # (left from Test play: an autosave may have been made in it)
	building_online = false
	_round_looks.clear()   # (a random saved look belongs to the round; the menu shows what you chose)
	_looks_worn = true
	player.outfits = outfits
	if not _round_skills.is_empty():   # (the skills drawn as well)
		_round_skills.clear()
		player.loadout = loadout.duplicate(true)
	_skills_played = true
	_skills_late = false
	next_round.told(0, 0.0, [], 0)
	if editor:
		editor.leave()
	if was_building:
		hud_layer.visible = true
		player.camera.current = true
	# (a host's map was there to play or build on with them: our own last one stands behind the menu again, all of it or half made.
	# To keep one there is "Save a copy", in Build together. With no file and nothing on its way, it is the host's)
	if was_building or _map_later == FROM_HOST or a_guest and map_path == "" and _map_later == "":
		if _map_can_wait() or _in_slices:
			_drop_map_later()
			_map_later = "waiting"
			_map_work()
		else:
			_open_remembered_map()
	mode = "menu"
	state = State.LOBBY
	player.net_mode = ""
	player.frozen = true
	player.set_role("demon")
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(0, ground_height(Vector2(0, 22)) + 0.1, 22)   # a nice view of the map behind the menu
	player.rotation.y = 0.0
	player.visual_root.visible = false             # don't stand in front of the menu
	if round_root:
		round_root.free()
		round_root = null
	if Kits.there("rides"):   # (not read: nothing rides anywhere)
		Rides.round_begins(get_tree())
	close_tutorial()
	blind_rect.visible = false
	center_label.text = ""
	_show_map_names()
	_to_build = false
	menus.open("main", [], way.slice(1))
	var words := _first_words if booted and _map_can_wait() else Callable()   # (whatever is still to be said, to somebody who got into a game without it. At the start: _finish_loading)
	if message != "":
		menus.ask("Back in the Menu", message, [["All right", words]], "seam", words)
	elif words.is_valid():
		words.call()
	menus.said = message
	_refresh_mouse()


# Where one is in the main menu, for a way in that fails at once: back to the page it was tried from.
func _page_now() -> Array:
	return menus.stack.duplicate(true) if menus.base == "main" else []


func _hide_menus() -> void:
	close_tutorial()
	report_offered = false
	menus.close()
	_refresh_mouse()


func _port() -> int:
	return int(join_port) if join_port.strip_edges().is_valid_int() else Facts.PORT


func _make_net() -> void:
	net = NetGame.new()
	net.name = "Net"     # must be the same path on every computer
	net.main = self
	net.set_next_round(auto_next, auto_secs)
	net.set_next_map(next_map_how)
	net.auto_kick = bool(_settings.get_value("host", "auto_kick", true))
	net.guests_build = guests_build
	_new_room()
	add_child(net)
	if _pick_round_looks():   # (before the first word goes out: it carries what we wear)
		for team in _round_looks:
			Bodies.prebuild(team, _round_looks[team])
	_draw_round_skills()


func _on_host_pressed() -> void:
	if SteamApi.is_build():
		return
	_save_settings()
	_make_net()
	_room_code = ""   # (no room without the relay: the last one's code stayed)
	var err: Error = net.host(_port(), my_name)
	if err != OK:
		_show_menu("Couldn't host on port %d (error %d). Is another copy already hosting?" % [_port(), err], _page_now())
		return
	mode = "online"
	player.net_mode = "server"
	net.send_loadout(skills_now())
	_hide_menus()
	_fetch_public_ip()
	online_lobby(lobby_names, "lobby")
	_no_heavy_map()


# Hosting through the relay server (or Steam): friends join with a room code, no port forwarding.
func _on_host_relay_pressed() -> void:
	_use_steam_name()   # (Steam may have been started since)
	_save_settings()
	_make_net()
	_room_code = ""
	var r := _relay_address()
	var err: Error = net.host_steam(_steam_way.trim_prefix("on"), my_name) if _steam_way != "" else net.host_relay(r[0], r[1], my_name)
	if err != OK:
		_show_menu(net.cant if net.cant != "" else "Couldn't reach the relay server (error %d)." % err, _page_now())
		return
	mode = "online"
	player.net_mode = "server"
	net.send_loadout(skills_now())
	_hide_menus()
	online_lobby(lobby_names, "lobby")
	_no_heavy_map()


# The relay server's address: the public one, or --relay=HOST[:PORT] (say, one
# running on this PC for testing).
func _relay_address() -> Array:
	if _relay_override == "":
		return [RELAY_HOST, RelayProtocol.PORT]
	var parts := _relay_override.rsplit(":", true, 1)
	if parts.size() == 2 and parts[1].is_valid_int():
		return [parts[0], int(parts[1])]
	return [_relay_override, RelayProtocol.PORT]


func online_room_code(code: String) -> void:
	_room_code = code
	print("[room] code %s" % code)
	DisplayServer.clipboard_set(code)
	menus.refresh()
	if menus.base != "":
		menus.say("Your room is open. Its code is %s: copied, so you can paste it to your friends." % code, 8.0)
	elif building_online and editor != null:
		editor._say("Your room is open. Its code is %s (copied): friends type it under Join a Game, and build with you. Esc shows it again." % code, 20.0)
		editor.room_told()


var _joining_soon := false

func _on_join_pressed() -> void:
	var address := join_address.strip_edges()
	if address == "":
		menus.say("Type the room code first." if SteamApi.is_build() else "Type the room code (or the host's address) first.")
		return
	# Five letters/numbers is a room code; anything else is an address (Steam's own build takes codes only).
	var code := RelayProtocol.normalize_code(address)
	if code == "" and SteamApi.is_build():
		menus.say("That isn't a room code. It's five letters and numbers, like KX4PZ.")
		return
	if Kits.coming("net_game"):
		if _joining_soon:
			return   # (pressed twice)
		_joining_soon = true
		await _read_next("net_game")
		_joining_soon = false
		if mode != "menu" or _closing or _map_screen != null:
			return
	_use_steam_name()
	_save_settings()
	_make_net()
	_room_code = code
	var err: Error
	if code != "":
		var r := _relay_address()
		err = net.join_steam(_steam_way.trim_prefix("on"), code, my_name) if _steam_way != "" else net.join_relay(r[0], r[1], code, my_name)
	else:
		err = net.join(address, _port(), my_name)
	if err != OK:
		_show_menu(net.cant if net.cant != "" else "Couldn't start connecting (error %d)." % err, _page_now())
		return
	mode = "online"
	player.net_mode = "client"
	player.on_claim = func(seq, eid, point): if net: net.claim_hit(seq, eid, point)
	_hide_menus()
	PlainFirst.joining(self)
	joining = "room %s" % code if code != "" else address
	menus.open("lobby", _way_in())


# The pages before the lobby: where Leave goes back to, and what stands at the top left.
var _to_build := false    # (the room was opened for Creative with visitors: as long as it is open)

func _way_in() -> Array:
	var way := [["main", null], ["play", null]]
	return way + ([["create", null], ["creative" if _to_build else "custom", null]] if net != null and net.is_host else [["join", null]])


# The host's internet address, to share with friends (asks a free lookup service).
func _fetch_public_ip() -> void:
	var req := HTTPRequest.new()
	req.timeout = 10.0
	req.body_size_limit = 64
	add_child(req)
	req.request_completed.connect(func(result, code, _headers, body):
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			_public_ip = _an_address(body)
			menus.refresh()
			if building_online and editor != null:
				editor.room_told()
		req.queue_free())
	req.request("https://api.ipify.org")


# What the lookup service answered, if that is an address and nothing else.
static func _an_address(answer: PackedByteArray) -> String:
	var said := answer.get_string_from_ascii().strip_edges() if answer.size() <= 64 else ""
	return said if said.is_valid_ip_address() else ""


# Real network addresses only, labeled with the adapter name ("Ethernet", "Wi-Fi").
# Virtual adapters from VirtualBox, VMware, Hyper-V, WSL and so on are left out:
# friends can't reach those, and they're confusing.
func _local_ips() -> Array:
	var ips := []
	var virtual_words := ["virtualbox", "vmware", "vethernet", "hyper-v", "wsl", "loopback",
			"bluetooth", "docker", "tap", "tun", "zerotier", "tailscale"]
	for iface in IP.get_local_interfaces():
		var label: String = str(iface.get("friendly", iface.get("name", "")))
		var lower := label.to_lower()
		var skip := false
		for w in virtual_words:
			if w in lower:
				skip = true
		for ip in iface.get("addresses", []):
			if skip or ip.count(".") != 3 or ip.begins_with("127.") or ip.begins_with("169.254.") \
					or ip.begins_with("192.168.56."):   # VirtualBox's usual fake network
				continue
			ips.append("%s (%s)" % [ip, label] if label != "" else ip)
	return ips


# ---------- practice rounds ----------

# ---------- Creative mode ----------

func _enter_editor_mode() -> void:
	_hide_menus()
	if round_root:
		round_root.free()
		round_root = null
	Rides.round_begins(get_tree())   # (no round in Creative: a belt starts when it is put down)
	mode = "editor"
	state = State.LOBBY
	player.frozen = true
	player.visual_root.visible = false
	hud_layer.visible = false
	if editor == null:
		editor = load("res://scripts/editor.gd").new()
		editor.main = self
		add_child(editor)
	menu_pages["play"].building_began()


# ---- Creative <-> Test play: the view stays where it was (Ted, Nov 29: "I would like my POV to remain
# exactly where it was when I toggled, so I don't have to fly all over the place and try to find where I was") ----
# Into a test: you start standing on whatever is under Creative's camera, looking the way it looked. Back to
# building: Creative's camera is where your eyes were. (Online, only the host starts a test from the camera's
# spot: the host's game decides where everyone stands, and friends start at the usual places. Everyone's
# camera comes back to where they were.)
const VIEW_KEPT_FOR := 6000          # ms: a view older than this belongs to some other visit
var _editor_view := {}               # Creative's camera when we last left it: pos, pitch, yaw, ms
var _round_view := {}                # our eyes in the round, kept up to date: pos, pitch, yaw, ms
var _stand_in := 0                   # frames until we are stood under Creative's camera (0: not waiting)


func _keep_editor_view() -> void:
	if editor != null and editor.camera != null and editor.camera.is_inside_tree():
		_editor_view = {"pos": editor.camera.global_position, "pitch": editor._pitch, "yaw": editor._yaw, "ms": Time.get_ticks_msec()}


func _fresh(view: Dictionary) -> bool:
	return not view.is_empty() and Time.get_ticks_msec() - int(view["ms"]) < VIEW_KEPT_FOR


# Back in Creative: look from where our eyes just were.
func _restore_build_view() -> void:
	if _fresh(_round_view):
		editor.set_view(_round_view["pos"], _round_view["pitch"], _round_view["yaw"])
	_round_view = {}
	_editor_view = {}


func _tick_views() -> void:
	if (mode == "practice" or mode == "online") and state != State.LOBBY and player.camera.current and is_instance_valid(round_root):
		var r: Vector3 = player.camera.global_rotation
		_round_view = {"pos": player.camera.global_position, "pitch": r.x, "yaw": r.y, "ms": Time.get_ticks_msec()}
	if _stand_in > 0:
		_stand_in -= 1
		if _stand_in == 0:
			_stand_under_view()


# The test round is built: stand on whatever is under where Creative's camera was, facing its way.
func _stand_under_view() -> void:
	if not _fresh(_editor_view) or not is_instance_valid(round_root) or (mode == "online" and (net == null or not net.is_host or not net.test_round)):
		return
	var from: Vector3 = _editor_view["pos"]
	var inside: Vector2 = EDGE.pull_in(Vector2(from.x, from.z), 1.0)
	from.x = inside.x
	from.z = inside.y
	from.y = clampf(from.y, 0.5, CEILING - 0.5)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 600.0, WORLD_LAYER | CloudStep.feels(player.role))
	query.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var spot: Vector3 = hit["position"] + Vector3.UP * 0.05
	if mode == "online":
		net.host_stand_at(spot)
	player.velocity = Vector3.ZERO
	player.global_position = spot
	player.rotation.y = _editor_view["yaw"]
	player.pivot.rotation.y = 0.0
	player.pivot.rotation.x = clampf(_editor_view["pitch"], player.LOOK_DOWN, player.LOOK_UP)
	_editor_view = {}


# The menu's button. The first time, Creative's script is still to be read and its panels made: behind a loading screen.
func creative_pressed() -> void:
	if _map_screen != null:
		return   # (pressed twice)
	if editor != null or not _map_can_wait():
		open_editor()
		return
	_map_screen = LoadingScreen.new()
	add_child(_map_screen)
	_drop_map_later()   # (Creative has a map of its own: the worker is wanted here)
	_loading_up(true)
	title_screen.hold(true)
	_map_screen.step(0.5, "menus", 0.9)
	await _read_next("editor")
	if _editor_gd == null:
		_editor_gd = await OffMain.run(func(): return load("res://scripts/editor.gd"), "Creative's script")
	await get_tree().process_frame
	Kits.rest = true   # (its list of all there is to put down is one picture: 1 s, or 0.65 with nobody reading scripts beside it)
	FrameProbe.note("Creative: itself")
	var made: Node = _editor_gd.new()
	made.main = self
	add_child(made)
	await made.get_ready()
	Kits.rest = false
	_loading_up(false)
	title_screen.hold(false)
	if mode == "menu" and editor == null and not _closing:
		editor = made
		open_editor()
		FrameProbe.note("")
		for i in 3:
			await get_tree().process_frame   # (its first look, before anybody sees it)
	elif editor != made:
		made.queue_free()   # (joined a game meanwhile)
	_map_screen.finish()
	_map_screen = null


# From the menu's Creative page. `from`: a map's file, "new", or "" (the last one built, as it was left). With visitors a room opens
# as for a game, and everybody who comes in builds along, or looks on.
func build_a_map(from: String, visitors: bool) -> void:
	if not visitors:
		if from != "":
			_editor_map = {}
		await creative_pressed()
		if mode == "editor" and from != "" and from != "new":
			editor.open_shown(from)
		return
	var open_it := func():
		_to_build = true
		if host_direct:
			_on_host_pressed()
		else:
			_on_host_relay_pressed()
		if mode == "online" and net != null and net.is_host:
			net.start_building()
	if from == "new":
		_when_map_ready(func():
			var m := MapData.empty_map()
			m["author"] = my_name.strip_edges()
			load_map(m)
			open_it.call())
	elif from != "":
		_remember_map(from)
		change_map(from, open_it)
	else:
		_on_last_built(open_it)


# The map that was built last, as it was left and with its file, becomes the one we are on. Then `go`, which may start building on it.
func _on_last_built(go: Callable) -> void:
	var m := _editor_map.duplicate(true)
	var file: String = m.get("_path", "")
	var unsaved: bool = m.get("_dirty", false)
	var other := false
	if m.get("_base", "") != "" and MapData.disk_sig(file) != m["_base"]:   # (somebody has saved it since)
		var newer := {} if unsaved else MapData.load_file(file)
		if newer.is_empty():
			file = ""   # (ours is a map of its own now)
			unsaved = true
		else:
			m = newer
			other = true
	elif unsaved and MapData.lock_holder(file) != "":
		file = ""
	_when_map_ready(func():
		if other or net == null or not is_same(map_data, net._built) or map_path != file:
			load_map(m, file)
		go.call()
		if building_online and unsaved:
			editor.dirty = true)


# The lobby's button in a room that was opened for building: everybody in it goes back into Creative, on the map that was built there.
func can_build_on() -> bool:
	return _to_build and net != null and net.is_host


func back_to_building() -> void:
	if not can_build_on() or net.phase != "lobby":
		return
	if net._built == null:   # (it never began: somebody had the map open)
		net.start_building()
	elif _editor_map.get("_dirty", false) or not net.build_locked(_editor_map.get("_path", "")):
		_on_last_built(net.start_building)


func open_editor() -> void:
	_enter_editor_mode()
	var start: Dictionary = _editor_map if not _editor_map.is_empty() else MapData.empty_map()
	if _editor_map.is_empty():
		start["author"] = my_name.strip_edges()
	var from: String = _editor_map.get("_path", "")
	var base: String = _editor_map.get("_base", "")
	var was_dirty: bool = _editor_map.get("_dirty", false)
	var holder := MapData.lock_holder(from)
	if holder != "":
		from = ""
		base = ""
		if not was_dirty:
			start = MapData.empty_map()
			start["author"] = my_name.strip_edges()
	editor.enter(start, from, base, was_dirty)
	if holder != "" and was_dirty:
		editor._say("%s has that map open right now. What you hadn't saved is still here, as a map of its own." % holder, 12.0)
	elif holder != "":
		editor._say("%s has that map open right now, so it's locked: this is a new, empty one. Ask %s to open a Creative Session with visitors, and join it." % [holder, holder], 12.0)
	_refresh_mouse()


# Creative: play a practice round on the map being built.
func test_map_from_editor(map: Dictionary) -> void:
	_keep_editor_map()
	_keep_editor_view()
	hud_layer.visible = true
	player.camera.current = true
	player.visual_root.visible = true
	load_map(map, "")
	start_practice()
	_stand_in = 3
	_refresh_mouse()   # (the editor left the mouse free and the player's input off: you couldn't move until Esc, Resume)
	_toast("Testing your map. Esc, then \"Back to Creative\" to keep building.", 5.0)


func back_to_editor() -> void:
	player.end_linger(false)   # (still watching a blast: its end would show the body again, in the map being built)
	# (Ted, Dec 1: "When an instrument is playing in test mode and it goes back to creative, the instrument stays
	# playing and there's no way to turn it off": whatever we were disguised as was only hidden, still playing)
	PropAnims.BandPlayer.stop_all()
	if mode != "online" and player.possessed_type != "":
		player.possessed_type = ""
		player.fuse_lit = false
		player._apply_form()
	menus.close()
	if mode == "online":
		if net != null:
			net.build_test_stop()   # everyone back to building together
		_refresh_mouse()
		return
	if round_root:
		round_root.free()
		round_root = null
	blind_rect.visible = false
	center_label.text = ""
	mode = "editor"
	state = State.LOBBY
	player.frozen = true
	player.visual_root.visible = false
	hud_layer.visible = false
	editor.wake()
	Rides.round_begins(get_tree())
	_restore_build_view()
	_refresh_mouse()


# Building together online (net_game.gd): the host starts it from the lobby, on the lobby's map.
func begin_building_host() -> void:
	_enter_editor_mode()
	building_online = true
	editor.enter_online(map_data, map_path, true, true)
	_restore_build_view()
	_refresh_mouse()


func online_build_start(m: Dictionary, allowed: bool) -> void:
	_drop_map_later()   # (the host's map may still be on its way: Creative has one of its own, made with the same scripts)
	_host_map = {}
	OffMain.wait()
	_enter_editor_mode()
	building_online = true
	editor.enter_online(m, "", false, allowed)
	_restore_build_view()
	_refresh_mouse()


# Host: done building, or off to a test round. The map becomes the lobby's map, ready to play. What isn't saved yet is saved
# first, while its lock is still ours: into its own file, or into a copy if somebody else has that one open or has saved it since.
# Saved or not, it is what "Back to building" and "Carry on" open next.
func end_building_host(for_a_test := false) -> void:
	var called: String = editor.map["name"]
	if editor.dirty:
		if not editor.autosave():
			alert(editor.status.text + "\nWhat you built isn't saved yet. " + ("You go back to building after this test." if for_a_test else "Click \"Back to building\" to carry on with it."), 12.0)
		elif editor.map["name"] != called:
			alert("What you built is saved as a map of its own: \"%s\"\n(\"%s\" is as it was.)" % [editor.map["name"], called], 12.0)
	var m: Dictionary = editor.map.duplicate(true)
	var p: String = editor.path if editor.path != "" else map_path
	_keep_editor_map()
	_back_from_building()
	load_map(m, p)
	online_lobby(lobby_names, "lobby")


func online_build_end() -> void:
	_back_from_building()
	online_lobby(lobby_names, "lobby")


func _back_from_building() -> void:
	_keep_editor_view()
	close_report()
	close_settings()
	close_players()
	editor.leave()
	building_online = false
	mode = "online"
	state = State.LOBBY
	hud_layer.visible = true
	player.camera.current = true
	player.frozen = true


# A joined builder leaving: that's leaving the game.
func leave_online_building() -> void:
	_show_menu("")


# Creative's Settings button: music, sound effects, graphics, keys, without leaving.
func open_settings_from_editor() -> void:
	editor.ui.visible = false
	hud_layer.visible = true   # (the settings screen lives there)
	open_settings()


# The host's Players button in Creative: who is here, without ending the building for it.
func open_players_from_editor() -> void:
	editor.ui.visible = false
	hud_layer.visible = true
	menus.open("players", [["building", null]])


func close_players() -> void:
	if menus.base == "players":
		_off_the_editor()
		_refresh_mouse()


func leave_editor() -> void:
	_keep_editor_map()
	_show_menu("")


# Creative's map as it is now, for the next time it opens.
func _keep_editor_map() -> void:
	if not editor.may_keep():
		return
	_editor_map = editor.map.duplicate(true)
	_editor_map["_path"] = editor.path
	_editor_map["_base"] = editor._disk_sig   # (what its file held: coming back, a newer save is opened instead)
	_editor_map["_dirty"] = editor.dirty


func start_practice() -> void:
	_fresh_map()
	_hide_menus()
	GameRules.current = active_rules()
	_skills_for_round()
	mode = "practice"
	player.net_mode = ""
	start_round()


# The rules can force the weather, time of day or day/night cycle for every map (Custom rules, General tab).
# Only the sky, light and falling weather change: the map's ground (snow cover, puddles) stays as built.
func _apply_round_environment() -> void:
	if map_data.is_empty():
		return
	var w := GameRules.weather_for(str(map_data["weather"]))
	var t := GameRules.time_for(str(map_data["time"]))
	var c := GameRules.cycle_for(int(map_data["cycle"]))
	if w != graphics.weather:
		graphics.set_weather(w)
		_feel_roofs()   # (rain the rules asked for stays out of the buildings too)
	if t != graphics.time_of_day:
		graphics.set_time_of_day(t)
	if float(c) != graphics.day_cycle:
		graphics.set_day_cycle(c)


func start_round() -> void:
	if shrine_panel.visible:
		_close_shrine()   # (what is picked in it was for the round, and the side, before)
	_reset_round_props(take_seed())
	_looks_worn = true
	_pick_round_looks()
	_skills_played = true
	if _draw_round_skills():
		_skills_here()
	SetBonuses.set_active(SetBonuses.compute([[role, player.outfits[role]]]))   # (practice: only our own outfit wears a set)
	_apply_round_environment()
	Sfx.heal_bus(true)
	bots_left = 0
	if role == "angel":
		for i in BOT_COUNT:
			var t := PropLib.scatter_pick(rng)   # (bots hide as anything the scatter has)
			_spawn_bot(t, _random_spot(_reach(t)))
			bots_left += 1

	player.set_role(role)
	player.velocity = Vector3.ZERO
	player.global_position = ANGEL_SPAWN if role == "angel" else DEMON_SPAWN
	player.rotation.y = PI if role == "angel" else 0.0   # angel faces into the map
	player.frozen = role == "angel"
	state = State.HIDING
	time_left = HIDE_TIME
	blind_rect.visible = role == "angel"
	if is_instance_valid(_eyes):
		_eyes.free()
	_ready_next_looks()
	if not _test_play():
		# (Dec 25: no 30 s of waiting. Practice's demons are hidden as the round is made, and nobody hunts a demon: the hunt is on)
		_start_hunting()
		_open_eyes()
		if role == "angel" and _drawn_words() != "":
			_toast(_drawn_words().strip_edges(), 5.0)
	elif role == "angel":
		_toast("The demons are hiding...\n(%s to skip the wait while testing)" % Keybinds.key_name("skip_hiding") + _drawn_words(), HIDE_TIME)
	if role == "demon" and not _test_play():
		_climb_soon()
	if role == "demon":
		_toast("Demon sandbox: practice possessing props.\nTry Host / Join for a real exorcism." + _drawn_words(), 5.0)


# A demon's round begins: up out of the ground (arrivals.gd). Once we stand on it.
func _climb_soon() -> void:
	await get_tree().physics_frame
	if role == "demon" and is_instance_valid(player) and player.possessed_type == "":
		Arrivals.climb(player._rig, fx_parent(), player.global_position)


# The only keys still written on the play screen (Ted, Dec 21: "The hints in the lower-left can all go... The only thing
# I'd leave, verbally, is the Enter / Backspace (or whatever their binds are) chat instructions, and those only during
# between-round play"): once a round is over, till the lobby (which has its own chat box). All the keys: Settings.
func chat_hint() -> String:
	var bits := []
	for c in [["chat_all", "chat to everyone"], ["chat_team", "chat to your team"]]:
		if Keybinds.current(c[0]) != "":
			bits.append("%s: %s" % [Keybinds.key_name(c[0]), c[1]])
	return "     ".join(bits)


func _update_chat_hint() -> void:
	var on := mode == "online" and state == State.ENDED and not _any_panel_open()
	if on != controls_label.visible:
		controls_label.visible = on
		if on:
			controls_label.text = chat_hint()


# As the hunt begins an angel falls from the sky onto where they stood (arrivals.gd): how far up from there, or 0. Told to everybody.
func sky_over(who: Node3D, feet: Vector3) -> float:
	if Arrivals.off or _test_play():
		return 0.0
	var up: float = Arrivals.height_over(feet, CEILING, _ray.bind(WORLD_LAYER | CloudStep.LAYER), [who] + props + demon_targets() + angel_nodes())
	if up > 0.0:
		broadcast_fx("descend", [feet, up, Arrivals.fall_time(up, player.gravity * player.tuning["gravity_scale"] * player.tuning["fall_multiplier"] * GameRules.f("gravity"))])
		falls_in(who)
	return up


# A Cloud Stomp out of that fall hits like one from an ordinary leap: nobody climbed up there. (Who: until when, ms.)
const FALLS_IN := 5.0       # s from when they are sent up till it can't count any more: the fall, and what the host remembers of it (first guess)
var _falls_in := {}

func falls_in(who: Node3D) -> void:
	if is_instance_valid(who):
		_falls_in[who.get_instance_id()] = Time.get_ticks_msec() + int(FALLS_IN * 1000.0)


func _drop_of(user: Node3D, drop: float) -> float:
	return minf(drop, Skills.STOMP_BASE_HEIGHT) if Time.get_ticks_msec() < int(_falls_in.get(user.get_instance_id(), 0)) else drop


func _start_hunting() -> void:
	state = State.HUNTING
	time_left = -1.0 if _test_play() else HUNT_TIME   # (-1: untimed, no clock: a Creative test runs till you go back)
	player.frozen = false
	blind_rect.visible = false
	if role == "angel":
		var up := sky_over(player, player.global_position)
		if up > 0.0:
			player.teleport_to(player.global_position + Vector3.UP * up)
	if role == "angel":
		_toast("Find the %d demons hiding as props!" % bots_left, 3.0)
	else:
		_toast("The exorcism begins!", 2.0)


# Practice begins out of the dark: a prop placed in the air is on its way down by then (_reset_round_props has
# the first look at them 0.25 s in; it was the hiding time that used to cover that).
const EYES_SHUT := 0.45      # s (first guesses)
const EYES_OPEN := 0.35
var _eyes: ColorRect

func _open_eyes() -> void:
	_eyes = blind_rect.duplicate()
	_eyes.visible = true
	blind_rect.add_sibling(_eyes)
	var t := _eyes.create_tween()
	t.tween_interval(EYES_SHUT)
	t.tween_property(_eyes, "color:a", 0.0, EYES_OPEN)
	t.tween_callback(_eyes.queue_free)


# Testing a map from Creative on your own (Ted, Dec 10: "completely untimed... toggle whenever you want"): nothing
# ends it, no clock; Back to Creative (or its key) is the only way out. Online test rounds: net.test_round.
func _test_play() -> bool:
	return mode == "practice" and editor != null and editor.testing


func _end_round(message: String) -> void:
	if _test_play():
		_toast(message + "\n(Testing: play on. Back to Creative when you're done.)", 4.0)
		return
	if is_instance_valid(player.minion):
		player.minion.pop()   # (as online: net_game.gd _end_round)
	state = State.ENDED
	PlainFirst.rest()
	_hush_cherubs()
	_round_sting(message)
	_toast(message + "\n%s to play again   %s to switch sides" % [Keybinds.key_name("restart"), Keybinds.key_name("switch_role")], 9999.0)


func _on_bot_caught(bot) -> void:
	_play("caught")
	if is_instance_valid(bot):
		spare(bot)
		demon_explosion(bot.global_position)
		powerups.demon_caught(bot.global_position)
	bots_left -= 1
	if bots_left <= 0 and state == State.HUNTING:
		_end_round("Every demon was exorcised! Angels win!")
	else:
		_toast("Demon exorcised! %d left" % bots_left, 2.0)


# The FPS counter (Settings: Show FPS): on top of everything, menus included, so it also shows what the
# menus and Creative cost. Triangles and draw calls are what the graphics card was asked to draw.
func _build_fps_label() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	fps_label = Label.new()
	fps_label.position = Vector2(8, 4)
	fps_label.add_theme_font_size_override("font_size", 15)
	fps_label.add_theme_color_override("font_color", Color(0.75, 1.0, 0.75))
	fps_label.add_theme_color_override("font_outline_color", Color.BLACK)
	fps_label.add_theme_constant_override("outline_size", 4)
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.visible = false
	layer.add_child(fps_label)


func _update_fps(delta: float) -> void:
	if not fps_label.visible:
		return
	_fps_tick -= delta
	if _fps_tick > 0.0:
		return
	_fps_tick = 0.5
	var tris := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	fps_label.text = "%d FPS   %dk triangles   %d draw calls" % [int(Engine.get_frames_per_second()), tris / 1000, draws]


var _sound_check := 2.0


# Host / practice: an angel mid-dash who runs into a demon punches it (Ted, Nov 28: "maybe you go with your
# fist out, and do some damage to the demon if you manage to hit them with the dash"). Decided from where the
# host sees the dasher go, for DASH_HIT_TIME after the dash starts; one punch a dash.
var _dash_watch := []   # [[the angel, until when], ...]


func _tick_dashes() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for k in range(_dash_watch.size() - 1, -1, -1):
		var user = _dash_watch[k][0]
		if not is_instance_valid(user) or t > float(_dash_watch[k][1]) or state == State.ENDED or state == State.LOBBY or not is_authority():
			_dash_watch.remove_at(k)
			continue
		var chest: Vector3 = user.global_position + Vector3.UP * 0.9
		for d in demon_targets():
			if d == user or not is_instance_valid(d) or not d.has_method("take_hit"):
				continue
			var mid: Vector3 = d.global_position + Vector3.UP * 0.5
			if chest.distance_to(mid) > Skills.dash_hit_reach() or not _by_hand(user, d):
				continue
			if d.take_hit(Skills.dash_damage(), user):   # (its own Custom rule since Dec 13; was melee's)
				if user.has_method("confirm_hit"):
					user.confirm_hit()
				demon_hit_fx(mid)
				var away := Vector3(mid.x - chest.x, 0.0, mid.z - chest.z)
				away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
				_affect_demon(d, _comes_down(d.global_position + away * Skills.dash_push() + Vector3.UP * 1.5, [d.global_position], d), 0.0, 0.0, "PUNCHED!")
				print("[decider] flying dash punched a demon")
			_dash_watch.remove_at(k)
			break


# ---- Portals (portal.gd) ----
# Our own player goes through on this machine (like all its movement); the host is asked to tell everyone, and
# knows the portals itself, so the jump passes its speed check (portal_jump_ok).
var _portals_built := 0     # (while a map is being built: which of PORTALS the next "portal" piece is)
var _portal_block := -1     # the portal we last came out of: it won't take us until we have stepped clear of it
var _portal_ready := 0.0


# Darkhouse beams (darkhouse.gd, Ted, Dec 15): OUR OWN angel caught in one is blinded for a moment, on this screen
# only (dark_blind.gd). Nothing is sent; demons never are.
func _tick_darkhouses() -> void:
	if role == "angel" and state == State.HUNTING and is_instance_valid(player) and player.linger_left <= 0.0 \
			and get_tree().get_first_node_in_group("darkhouse_beam") != null:   # (asked first: without a darkhouse on the map its script is not read yet, and reading it stood the hunt still for 0.4 s)
		HollowBuildings.Darkhouse.tick_blind(self, player)


func _tick_portals() -> void:
	if PORTALS.is_empty() or not is_instance_valid(player) or (state != State.HIDING and state != State.HUNTING) or player.frozen:
		return
	var feet := player.global_position
	var h: float = player._form_height
	var t := Time.get_ticks_msec() / 1000.0
	var wide: float = Portal.wider(player.shape_node.shape)   # (a fat prop can't get its middle as near a wall as a person can)
	if _portal_block >= 0 and (_portal_block >= PORTALS.size() or Portal.clear_of(PORTALS[_portal_block], feet, h, wide)):
		_portal_block = -1
	if t < _portal_ready:
		return
	for i in PORTALS.size():
		var gate: Dictionary = PORTALS[i]
		if int(gate["to"]) < 0 or i == _portal_block:
			continue
		var side: int = Portal.side_in(gate, feet, h, wide)
		if side == 0:
			continue
		var to := int(gate["to"])
		var out: Dictionary = Portal.through(gate, PORTALS[to], side, h, player.velocity, -player.global_transform.basis.z, wide)
		# (room for us at the other side, our own shape and all: Portal.clear_exit)
		var yaw: float = atan2(-(out["facing"] as Vector3).x, -(out["facing"] as Vector3).z) if out["facing"] != Vector3.ZERO else player.rotation.y
		var sn: CollisionShape3D = player.shape_node
		var rel := Transform3D(Basis(Vector3.UP, yaw - player.rotation.y) * sn.global_basis, Basis(Vector3.UP, yaw - player.rotation.y) * (sn.global_position - player.global_position))
		var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
		var spot = Portal.clear_exit(space, PORTALS[to], side, out["feet"], sn.shape, rel, h, [player.get_rid()])
		if spot == null:
			# (its front is walled off: out of its back, if that's open)
			var back: Dictionary = Portal.through(gate, PORTALS[to], -side, h, player.velocity, -player.global_transform.basis.z, wide)
			spot = Portal.clear_exit(space, PORTALS[to], -side, back["feet"], sn.shape, rel, h, [player.get_rid()])
			if spot != null:
				out = back
		if spot == null:
			_portal_ready = t + 1.5
			_toast("Something's blocking the other side of that portal.", 2.0)
			return
		out["feet"] = spot
		player.clear_dash()
		player.global_position = out["feet"]
		player.velocity = out["velocity"]
		# (what speed it had comes out with it, sliding off as a dash's does)
		player._momentum = Vector2((out["velocity"] as Vector3).x, (out["velocity"] as Vector3).z)
		player._momentum_ref = player._momentum.length()
		if out["facing"] != Vector3.ZERO:
			player.rotation.y = atan2(-(out["facing"] as Vector3).x, -(out["facing"] as Vector3).z)
		_portal_block = to
		_portal_ready = t + Portal.COOLDOWN
		if mode == "online" and net and not net.is_host:
			fx("portal", [i])            # (at once here; the host tells the others)
			net.request_portal(i)
		elif mode == "online" and net:
			net.request_portal(i)
		else:
			fx("portal", [i])
		return


# Practice rounds: the host's check for anyone shut inside something (net_game._check_trapped), for us.
var _trap_still := Vector3(INF, INF, INF)
var _trap_since := 0.0
var _trap_left := 0.5
var _trap_count := 0
var _wedge_at := Vector3(INF, INF, INF)
var _wedge_for := 0.0          # s of pushing without moving from there
var _struggle_left := 0.0      # till our game may tell the host again that we're pushing and getting nowhere


func _tick_trapped(delta: float) -> void:
	_struggle_left -= delta
	if net != null and _struggle_left <= 0.0 and player.pushing_now():
		_struggle_left = 1.0
		net.on_local_struggle()
	_trap_left -= delta
	if mode != "practice" or _trap_left > 0.0 or not (state in [State.HIDING, State.HUNTING]) or not is_instance_valid(player) \
			or not player.is_inside_tree() or player.linger_left > 0.0:
		return
	_trap_left = 0.5
	var t := Time.get_ticks_msec() / 1000.0
	var pos := player.global_position
	if _tick_wedged(pos):
		return
	if pos.distance_to(_trap_still) > 1.0:
		_trap_still = pos
		_trap_since = t
		_trap_count = 0
		return
	if t - _trap_since < 3.0 or player.is_climbing() or Player._ladders().near(get_tree(), pos):
		return
	var body := Unstick.body_of(player.shape_node, pos, player._form_height)
	if body.is_empty():
		return
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var how := Unstick.how_trapped(space, body[0], body[1], pos, body[2], [player.get_rid()])
	if how == Unstick.FREE or (how == Unstick.NOOK and not player.trying_to_get_out()):
		_trap_count = 0
		_trap_since = t
		return
	_trap_count += 1
	if _trap_count < 2:
		return
	_trap_count = 0
	var to = Unstick.way_out(space, body[0], body[1], pos, [player.get_rid()], EDGE)
	if to == null:
		to = rescue_spot(player.role)
	print("[unstick] shut inside something at (%.1f, %.1f, %.1f): moved out" % [pos.x, pos.y, pos.z])
	player.teleport_to(to)
	_trap_still = to
	_trap_since = t
	unstuck_note()


# ...and for held fast between two things (net_game._free_wedged). True: it moved us.
func _tick_wedged(pos: Vector3) -> bool:
	if pos.distance_to(_wedge_at) > Unstick.WEDGE_STILL or not player.trying_to_get_out():
		_wedge_at = pos
		_wedge_for = 0.0
		return false
	_wedge_for += 0.5 if player.pushing_now() else 0.0
	if _wedge_for < Unstick.WEDGE_PUSH or player.is_climbing() or Player._ladders().near(get_tree(), pos):
		return false
	_wedge_for = 0.0
	var body := Unstick.body_of(player.shape_node, pos, player._form_height)
	var world := player.get_world_3d()
	if body.is_empty() or not Unstick.wedged(world, body[0], body[1], pos, [player.get_rid()]):
		return false
	var to = Unstick.pull_free(world, body[0], body[1], pos, [player.get_rid()], EDGE)
	if to == null:
		to = rescue_spot(player.role)
	print("[unstick] wedged at (%.2f, %.2f, %.2f): moved out to (%.1f, %.1f, %.1f)" % [pos.x, pos.y, pos.z, to.x, to.y, to.z])
	player.teleport_to(to)
	unstuck_note()
	return true


func unstuck_note() -> void:
	_toast("You were stuck inside something: moved you out.", 2.5)


# Host: a player's jump from a to b is one a portal would make.
func portal_jump_ok(a: Vector3, b: Vector3) -> bool:
	return not PORTALS.is_empty() and Portal.jump_ok(PORTALS, a, b)


func _portal_fx(i: int) -> void:
	if i < 0 or i >= PORTALS.size() or int(PORTALS[i]["to"]) < 0:
		return
	for gate: Dictionary in [PORTALS[i], PORTALS[int(PORTALS[i]["to"])]]:
		var at: Vector3 = (gate["xf"] as Transform3D).origin
		var c := Color(str(gate["color"]))
		_play_at(Portal.sound(), at, 1.0, 2.0)
		Effects.puff(_fx_parent(), at, Color(c.r, c.g, c.b, 0.7), float(gate["r"]) * 1.4)


# Out of the map after all (through a gap nobody foresaw, under or past a wall): back to your side's start
# instead of falling forever (Ted, Dec 3: he walked under a wall where the land was dug low and fell off the
# world). While a round is on and in the lobby between two; the menu and Creative park the player wherever they like.
var rescue_off := false   # (the test bot playing a cheater: the host's own check is what's tested)


# Lost: 2.5 m past a wall, or more than 2 m under the map's ground (the flat floor at 0, or the land). Nothing on any
# map is down there to stand on but the slab that catches falls under the land (Dec 15, the floating island: nobody
# may be left standing under the map, out of sight). The host uses it too (net_game.c_state).
func lost_at(p: Vector3) -> bool:
	return not EDGE.within(p.x, p.z, -2.5) or p.y < terrain_height(Vector2(p.x, p.z)) - 2.0


func rescue_spot(for_role: String) -> Vector3:
	var to := spawn_point(for_role, 0)
	to.y = maxf(to.y, ground_height(Vector2(to.x, to.z)) + 0.1)
	return to


func _rescue_lost_player() -> void:
	var lobby := state == State.LOBBY and mode == "online"
	if rescue_off or not (state in [State.HIDING, State.HUNTING] or lobby) or player == null or player.linger_left > 0.0 or player.held:
		return
	var p := player.global_position
	if not lost_at(p) and p.y > -6.0:
		return
	var to := rescue_spot(player.role)
	player.teleport_to(to)
	if not lobby:
		_toast("You fell out of the map! Back to the start.", 2.0)
	print("[bounds] put back at the start from (%.1f, %.1f, %.1f)" % [p.x, p.y, p.z])


# The map edge shows round one point only (map_barrier.gd): Creative's camera while building, else your own body.
# Never anyone else's position, so nothing on this screen depends on where other players (disguised demons) are.
func _tick_barrier() -> void:
	if _barrier == null or not is_instance_valid(_barrier) or MapBarrier.hold:
		return
	var at = null
	var reach := MapBarrier.REACH
	if editor != null and editor.active() and not editor.testing:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			at = cam.global_position
			reach = MapBarrier.REACH_BUILD
	elif player != null and player.is_inside_tree():
		at = player.global_position + Vector3(0, 0.9, 0)
	MapBarrier.set_focus(_barrier, at, reach)


func _process(delta: float) -> void:
	_update_fps(delta)
	if player != null and player.held and not map_pending() and not Kits.reading():
		player.held = false   # (all is read now. Or a map was dropped half made, and the one wanted instead was there already)
	_tick_map_later()
	Kits.busy = mode != "menu" or _map_screen != null
	_tick_graphics()
	SoftFlashes.tick()
	if _still and (mode != _still_in or state != State.LOBBY):
		_loading_up(false)   # (joined a game from behind the loading screen, or a guest's round has begun: physics at once)
	else:
		_rest_physics()
	CacheGuard.tick()
	var plain: bool = Kits.there("plain_first")   # (one of the first that is read behind the menu: nobody stands still for it only to ask)
	if plain:
		PlainFirst.round_on(self, state in [State.HIDING, State.HUNTING])
		if PlainFirst.begun and _map_screen == null:
			_till_their_map()
		plain = PlainFirst.busy
	# (looks never drawn on this PC get their first draw, unseen, only while nobody is playing: body_builder.gd)
	# (nor in an online lobby, Dec 21: each may hold a frame for a second or more, and a host's players hang on its frames)
	Bodies.BodyBuilder.predraw_ok = mode == "menu" and state == State.LOBBY and _map_screen == null and not plain and not watching() and not (editor != null and (editor.active() or editor.testing))
	# (and nothing at all is built for later before the menu has been left alone for a while, with all that is wanted sooner done)
	Bodies.BodyBuilder.set_round(_map_screen != null or mode in ["practice", "online"] and state != State.LOBBY or _busy_menu())
	if state == State.LOBBY and _map_screen == null and not watching() and not map_pending() and mode in ["menu", "online"] and _map_can_wait():
		PropsAhead.tick(_next_props())
	# (and the graphics card gets ready for maps nobody has opened here: also while somebody looks round in the menus, it leaves them enough threads)
	FirstDraw.spare = FirstDraw.SPARE + MapCache.PieceCopies.at_work()
	LooksAhead.tick(booted and state == State.LOBBY and _map_screen == null and not plain and not watching() and not map_pending() and mode in ["menu", "online"] and _map_can_wait()
			and (title_screen == null or title_screen.built()))
	MapCache.PieceCopies.tick(booted and state == State.LOBBY and _map_screen == null and not watching() and not map_pending() and mode in ["menu", "online"] and _map_can_wait()
			and not _busy_menu())   # (his other maps, made quietly)
	_tick_views()
	if _blind_after_linger and player.linger_left <= 0.0:
		_blind_after_linger = false
		blind_rect.visible = role == "angel" and state == State.HIDING and player.frozen
	_tick_portals()
	_tick_trapped(delta)
	_tick_darkhouses()
	if not _dash_watch.is_empty():
		_tick_dashes()
	_sound_check -= delta
	if _sound_check <= 0.0:
		_sound_check = 2.0
		if Sfx.heal_bus():
			print("[sound] the effects bus went bad: made fresh")
	_tick_waiting_game()
	_rescue_lost_player()
	_tick_barrier()
	if mode == "practice" and state != State.ENDED and not (state == State.HUNTING and time_left < 0.0):   # (-1: untimed)
		time_left -= delta
		if time_left <= 0.0:
			if state == State.HIDING:
				_start_hunting()
			else:
				_end_round("Time's up! The demons win." if role == "angel" else "Time's up! You survived!")
	elif mode == "online":
		if time_left >= 0.0:   # (-1: an untimed test hunt from Creative, no clock)
			time_left = maxf(time_left - delta, 0.0)   # the host decides when phases change
	if is_authority():
		_check_cherubs(delta)
		_check_naughty(delta)
		_check_pools(delta)
		_check_belts(delta)
		if state == State.HUNTING:
			powerups.decider_tick(delta)
			_check_sense(delta)
	_check_burning()
	_update_music()
	_update_shrine(delta)
	_update_chat(delta)
	_update_hud(delta)
	TeamLean.main_tick(self, delta)   # (team ahead: practice works it out; the sky and a HUD line follow it)
	SetBonuses.main_tick(self, delta)   # (full-set team bonuses: the round's list as it starts, the Saint's shimmer)
	_update_room_label()


# ---------- online (called by net_game.gd) ----------

func in_online_round() -> bool:
	return mode == "online" and (state == State.HIDING or state == State.HUNTING)


func _phase_to_state(phase: String) -> State:
	match phase:
		"hiding":
			return State.HIDING
		"hunting":
			return State.HUNTING
		"ended":
			return State.ENDED
	return State.LOBBY


func online_lobby(names: Array, phase: String) -> void:
	lobby_names = names
	host_phase = phase
	if state != State.LOBBY or building_online:
		menus.refresh()
		return   # mid-round (or building): the list updates, the lobby stays away
	if net != null and net.is_host:
		_fresh_map()
	waiting_for = 0
	var was_joining := joining != ""
	joining = ""
	if menus.base != "lobby":
		menus.open("lobby", _way_in(), _still_at())
	elif was_joining:
		menus.redraw()   # (we're in)
	_show_map_names()
	_refresh_mouse()


# The round is over while one is at the settings, or writing a report: those stay, a step further than the lobby now.
func _still_at() -> Array:
	for i in menus.stack.size():
		if menus.base == "esc" and menus.stack[i][0] in ["settings", "report"]:
			return menus.stack.slice(i)
	return []


func online_scoreboard(rows: Array) -> void:
	scoreboard_rows = rows
	menus.refresh()
	if scoreboard_panel.visible:
		_fill_scoreboard()


func online_round_start(seed_value: int, new_role: String, pos: Vector3, phase: String, seconds: float) -> void:
	_host_map_now()
	if shrine_panel.visible:
		_close_shrine()
	_reset_round_props(seed_value)
	_skills_for_round()
	_apply_round_environment()
	Sfx.heal_bus(true)
	role = new_role
	my_health = 1.0
	player.set_role(new_role)
	player.velocity = Vector3.ZERO
	player.global_position = pos
	player.rotation.y = PI if new_role == "angel" else 0.0
	state = _phase_to_state(phase)
	time_left = seconds
	player.frozen = new_role == "angel" and state == State.HIDING
	blind_rect.visible = player.frozen
	_looks_worn = true   # (the next random saved look is picked back in the lobby)
	_skills_played = true   # (...and the next two random skills)
	close_tutorial()   # (read in the lobby as the round began)
	joining = ""
	waiting_for = 0
	menus.close()
	_refresh_mouse()
	if new_role == "demon" and state == State.HIDING:
		_climb_soon()
	if new_role == "angel":
		_toast("You're an ANGEL.\nThe demons are hiding...\n(%s: change your skills while you wait)" % Keybinds.key_name("shrine") + _drawn_words() if state == State.HIDING else "You're an ANGEL. Find the demons!" + _drawn_words(), 6.0 if _round_skills.has(role) else 4.0)
	else:
		_toast("You're a DEMON! Hide!\nClick a prop to become a copy of it." + _drawn_words(), 6.0 if _round_skills.has(role) else 4.0)


# Our own place again, in a round that never stopped (net_game.gd: our game had crashed, or the line was cut): as the host
# knew us. Comes right after online_round_start.
func online_back(b: Dictionary) -> void:
	for team in ["angel", "demon"]:
		var had := Skills.clean_loadout(team, b["loadout"][team])
		if shuffle_skills[team]:   # (random ones aren't our own picks)
			_round_skills[team] = had
		else:
			loadout[team] = had
	_skills_here()
	_round_looks = b["outfits"].duplicate(true)   # (what the others see us in)
	player.outfits = worn_outfits()
	my_health = clampf(b["health"], 0.0, PowerUps.MAX_HEALTH)
	player.rotation.y = b["yaw"]
	var form: String = b["form"]
	if role == "demon" and PropLib.TYPES.has(form):
		_set_prop_taken(b["index"])
		player.become_possessed(form, player.global_position, b["yaw"], b["index"])
		player.hanging = player.hanging and b["index"] >= 0
		player.lie_as(b["pose"], b["pressed"])
	else:
		player._apply_form()
	player.hatred = b["hatred"]
	player.skill_cd = b["waits"].duplicate()
	player.skill_lock = b["locked"]
	player.exhausted = b["exhausted"]
	player.throw_stamina = b["stamina"]
	player.sprint_stamina = b["sprint"]
	player.powerups = b["powers"].duplicate()
	player.vanish_time = b["vanished"]
	if role == "demon":
		_toast("You're back, just as you were.\nYou're a DEMON. Stay hidden!", 4.0)
	else:
		_toast("You're back, just as you were.\nYou're an ANGEL. %s" % ("The demons are hiding..." if state == State.HIDING else "Find the demons!"), 4.0)


# Host: a player came back on another connection. What is kept here by their network id is still theirs.
func online_same_player(old: int, id: int) -> void:
	for d in [_possessions, _pours]:
		if d.has(old):
			d[id] = d[old]
			d.erase(old)
	for f in _auth_fires.values():
		if f["owner"] == old:
			f["owner"] = id


func possessed_index_of(user_key: int) -> int:
	return _possessions.get(user_key, -1)


func online_phase(phase: String, seconds: float) -> void:
	_host_map_now()
	state = _phase_to_state(phase)
	time_left = seconds
	if state == State.HUNTING:
		if player.linger_left > 0.0:
			player.linger_go = true   # (still watching a blast: off you go when the camera comes back)
		else:
			player.frozen = false
		_blind_after_linger = false
		blind_rect.visible = false
		_toast("The exorcism begins!" if role == "demon" else "Go find them!", 2.5)


# Host: Start was pressed, but some games are still building the map (net_game._hold_for_loaders).
func online_loaders(n: int) -> void:
	waiting_for = n
	menus.refresh()


# Joined: nothing has come from the host for a while.
func online_quiet(seconds: int) -> void:
	notice("Nothing from the host for %d seconds. Hanging on..." % seconds, 1.5)


func online_count(n: int) -> void:
	bots_left = n


func online_you_hit(health_fraction: float) -> void:
	if health_fraction < my_health - 0.001:   # (Unholy Mending also lands here: no "ouch" for a heal)
		# Hit! Make it impossible to miss (Ted, Nov 20): a big red flash, a jolt, and a yelp.
		_hurt_time = 0.45
		_play("hurt")
		_sounds["distress"].play()
		player.shake(0.45)
	my_health = health_fraction


# Holy Word knocked us out of the sky.
func online_struck() -> void:
	_hurt_time = 0.25
	if state != State.ENDED:
		_toast("STRUCK DOWN!", 1.2)


# Somebody ran into us as a prop (or hit us): we go as that prop would, no fuss (player.shove).
func online_shoved(impulse: Vector3) -> void:
	player.shove(impulse)


# The angels yanked us (vacuum orb, kick).
func online_affected(target: Vector3, hatred_drain: float, lockout: float, label: String) -> void:
	if label == Vortex.CAUGHT:
		player.drag_in(Skills.VACUUM_PULSE)
	else:
		player.shoved(target - player.global_position)   # (a disguise may go over: Ted, Nov 27)
		player.pull_to(target, 1.0)
	player.hatred = maxf(player.hatred - hatred_drain, 0.0)
	player.skill_lock = maxf(player.skill_lock, lockout)
	_hurt_time = 0.2
	if state != State.ENDED:
		_toast(label, 1.2)


func online_you_were_caught(pos: Vector3, by_name := "") -> void:
	var view: Transform3D = player.pivot.global_transform   # (where you were looking from when it happened)
	if shrine_panel.visible:
		_close_shrine()   # (a demon's skills in it)
	role = "angel"
	player.set_role("angel")
	powerups.forget_other_team("angel")
	player.velocity = Vector3.ZERO
	player.global_position = pos
	player.rotation.y = PI
	player.frozen = false
	var who := ("%s got you!\n" % by_name) if by_name != "" else ""
	if state == State.HIDING:
		# (Ted, Nov 28: "if a demon uses an explosive and dies during the hiding phase, they become an angel
		# that is immediately allowed to hunt. That needs to be stopped for sure!" They wait it out like every
		# other angel: held still and blindfolded until the hunt starts. The host refuses their throws and
		# skills until then anyway.)
		player.frozen = true
		if _linger_at_blast(view):   # (watch your own blast first; the blindfold comes when the camera lets go)
			player.linger_go = false
			_blind_after_linger = true
		else:
			blind_rect.visible = true
		_toast("%sYou're an angel now.\nThe demons are still hiding: wait for the exorcism to begin." % who, 4.0)
		return
	# (Ted, Nov 28: the camera stays where you were caught for a few seconds, so you can see what happened)
	if state == State.HUNTING and not _linger_at_blast(view):
		player.linger(view)
	_toast("%sYou were caught and EXORCISED!\nNow you're an angel. Cast out your old friends!\n(Space: go on)" % who, 4.0)


func online_caught_fx(pos: Vector3) -> void:
	_play("caught")
	# (Ted, Nov 29: "there is a brief black thing where the explosion occurs". That was the dark fireball every
	# caught demon goes up in, in the middle of the firework. A rocket's burst is its own send-off.)
	if not _blast_just(pos, true):
		demon_explosion(pos)
	if role == "angel" and bots_left > 0:
		_toast("A demon was exorcised! %d left" % bots_left, 2.0)


func online_round_end(message: String) -> void:
	_host_map_now()
	state = State.ENDED
	PlainFirst.rest()
	if player.linger_left > 0.0:
		player.linger_go = false   # (the last demon, blown up: the round is over, but the look at it isn't cut short)
	else:
		player.end_linger(false)
	_hush_cherubs()
	_round_sting(message)
	player.frozen = true
	if is_instance_valid(player.minion):
		player.minion.queue_free()
	_toast(message + "\nBack to the lobby in a few seconds...", 9999.0)


func online_back_to_lobby() -> void:
	state = State.LOBBY
	center_label.text = ""
	blind_rect.visible = false
	# (the round's cherubs and fires went with it: the host used to keep checking the freed cherubs, an error
	# four times a second until their time ran out)
	_auth_cherubs.clear()
	_auth_fires.clear()
	_clear_pools()
	cherubs.clear()
	fires.clear()
	if round_root:
		round_root.free()
		round_root = null
	Rides.round_begins(get_tree())
	player.end_linger(false)
	player.frozen = true
	online_lobby(lobby_names, "lobby")
	if _pick_round_looks():
		set_outfits(outfits)   # (the coming round's random saved looks: out now, so every game can build them before it starts)
	if _draw_round_skills() or _skills_late:   # (...and its random skills)
		_skills_late = false
		_skills_here()
		net.send_loadout(skills_now())


func online_correct(pos: Vector3) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.clear_dash()


func online_disconnected(message: String) -> void:
	push_warning("[net] connection ended: %s (mode %s, building %s)" % [message, mode, building_online])   # (a warning: the log is written out at once)
	_show_menu(message + _rescue_building())


# Ted, Dec 16: the relay dropped while he was building and the unsaved work went with it (going back to the
# menu freed Creative's map). Building together when the connection ends: the map is kept in memory, so
# opening Creative carries on with it, unsaved changes and all (the host's Save still goes to the real file),
# and a copy goes in the local maps folder, "<name> (rescued HH.MM)", never over anyone's map. A joiner's copy
# is the host's map as last seen: worth keeping when it was the host that dropped, if the host had let them save one.
func _rescue_building() -> String:
	if editor == null or not building_online or editor.map.is_empty():
		return ""
	if not (editor.active() or editor.testing):
		return ""
	if not editor.may_keep():
		return "\nThe map stays with the host."
	var hosting: bool = editor.hosting
	_editor_map = editor.map.duplicate(true)
	_editor_map["_path"] = editor.path if hosting else ""
	_editor_map["_base"] = editor._disk_sig if hosting else ""
	_editor_map["_dirty"] = editor.dirty if hosting else true
	if hosting and not editor.dirty:
		return "\nNothing was lost: the map was saved."
	var copy: Dictionary = editor.map.duplicate(true)
	var hm := Time.get_time_string_from_system().substr(0, 5).replace(":", ".")
	copy["name"] = "%s (rescued %s)" % [str(copy.get("name", "Map")), hm]
	var target := MapData.user_path_for(copy["name"], false)
	if not MapData.save_file(copy, target):
		push_warning("[net] couldn't write the rescued map to " + target)
		return "\nYour map is kept: open Creative to carry on building it."
	push_warning("[net] rescued the map to " + target)
	return "\nYour map is kept: open Creative to carry on building it. A copy was saved as \"%s\"." % copy["name"]


func _on_player_launched(origin: Vector3, velocity: Vector3, kind: String, gravity: float, seq: int) -> void:
	if net:
		net.on_local_launched(origin, velocity, kind, gravity, seq)


func _on_player_hit_taken(damage: int, by: Node) -> void:
	if net and net.is_host:
		net.damage_player(1, damage, net.peer_of(by))


# ---------- skills: deciding what happens ----------
# In practice the game itself decides what a skill does; online, the host does
# (net_game.gd checks every request first). The same code runs either way, and
# broadcast_fx() shows the results on every screen.

func is_authority() -> bool:
	return mode == "practice" or (net != null and net.is_host)


# ---------- animated props (E; prop_anims.gd) ----------

func _animate_hint() -> void:
	if role == "demon" and PropAnims.can_animate(player.possessed_type):
		_toast("%s: %s" % [Keybinds.key_name("animate"), PropAnims.verb(player.possessed_type)], 2.0)


# We pressed E (our own visual already did its thing): online the host passes it on (and lights fuses);
# in practice an explosive goes off here.
func _on_animate(n: int) -> void:
	if PropAnims.kind(player.possessed_type) == "frost" and DisplayServer.get_name() != "headless":
		add_child(FrostingSplat.new())   # (Cakie frosts your own screen, nobody else's)
	if mode == "online":
		if net:
			net.on_local_animate(n)
	elif PropAnims.is_explosive(player.possessed_type) and (state == State.HIDING or state == State.HUNTING):
		get_tree().create_timer(PropAnims.FUSE_TIME).timeout.connect(_practice_kaboom.bind(player.rocket_serial))
	elif PropAnims.is_rocket(player.possessed_type) and (state == State.HIDING or state == State.HUNTING):
		get_tree().create_timer(PropAnims.ROCKET_TIME).timeout.connect(_practice_rocket.bind(player.possessed_type, player.rocket_serial))


# The rocket's time is up: if we are still it (same form, never changed since lift-off), we go up with it.
func _practice_rocket(type_name: String, serial: int) -> void:
	if mode != "practice" or player.possessed_type != type_name or player.rocket_serial != serial or not (state == State.HIDING or state == State.HUNTING):
		return
	var view: Transform3D = player.pivot.global_transform
	firework_fx(player.global_position, type_name)
	player.unpossess()
	_linger_at_blast(view)
	_end_round("BANG! You went up with your rocket.")


# Blown up (Ted, Nov 29: "when you die as a firework (or other explosive), I would like the perspective to
# remain where the player died for a second or two... I want to see what they look like when they explode!").
# Every blast notes where and when it went off and how far back it is best seen from; whoever dies right there
# right then keeps their camera at the spot, pulled back, free to look round. Space goes on.
const BLAST_VIEW_KABOOM := [2.5, 7.0]     # seconds, metres back (first guesses)
const BLAST_VIEW_ROCKET := [3.2, 13.0]    # (a grand finale: longer; a bigger burst: further back)
var _blast_seen := {}
var _blind_after_linger := false


func _note_blast(pos: Vector3, seconds: float, back: float, rocket := false) -> void:
	_blast_seen = {"ms": Time.get_ticks_msec(), "pos": pos, "seconds": seconds, "back": back, "rocket": rocket}


# Did a blast (`rocket`: a firework's burst) go off right here a moment ago?
func _blast_just(pos: Vector3, rocket := false) -> bool:
	return not _blast_seen.is_empty() and Time.get_ticks_msec() - int(_blast_seen["ms"]) <= 700 \
			and (_blast_seen["pos"] as Vector3).distance_to(pos) <= 8.0 and (_blast_seen["rocket"] or not rocket)


# Did a blast just go off where we were? Then the camera stays there to watch it. `view`: the camera pivot's
# place and aim from before we were moved.
func _linger_at_blast(view: Transform3D) -> bool:
	if not _blast_just(view.origin):
		return false
	player.linger(view, _blast_seen["seconds"], _blast_seen["back"])
	if mode == "practice":
		player.visual_root.visible = false   # (in practice you stay a demon: no body dropping out of the burst)
	return true


# A rocket prop burst (looks and sound only): its own pattern and colours (armoury.gd), bigger for a scaled-up
# rocket, and a grand finale breaks more than once.
func firework_fx(pos: Vector3, type_name: String) -> void:
	var spec: Dictionary = PropLib.Armoury.ROCKETS.get(type_name.get_slice("!", 0).get_slice("#", 0).get_slice("@", 0), {})
	if spec.is_empty() or not pos.is_finite():
		return
	var big := float(spec.get("big", 1.0)) * (PropLib.scale_of(type_name) if "@" in type_name else 1.0)
	var seed_v := fposmod(pos.x * 3.1 + pos.z * 1.7 + pos.y, 97.0)
	var breaks := int(spec.get("breaks", 1))
	_note_blast(pos, BLAST_VIEW_ROCKET[0] + 0.45 * (breaks - 1), clampf(BLAST_VIEW_ROCKET[1] * big * (1.3 if breaks > 1 else 1.0), 8.0, 26.0), true)
	for b in int(spec.get("breaks", 1)):
		var at := pos + Vector3(0.0, 1.0, 0.0) + (Vector3(sin(b * 2.1) * 3.5, b * 1.6, cos(b * 2.1) * 3.5) * big if b > 0 else Vector3.ZERO)
		var cols: Array = spec.get("colors", [])
		if b > 0:   # (each later break leads with the next colour)
			cols = cols.slice(b % cols.size()) + cols.slice(0, b % cols.size())
		if b == 0:
			_firework_break(at, int(spec["pattern"]), cols, big, seed_v)
		else:
			get_tree().create_timer(0.45 * b).timeout.connect(_firework_break.bind(at, int(spec["pattern"]) if b == 1 else 0, cols, big * 0.8, seed_v + b))


func _firework_break(at: Vector3, pattern: int, cols: Array, big: float, seed_v: float) -> void:
	var parent := _fx_parent()
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	MapFx.burst(parent, at, pattern, cols, big, seed_v)
	var flash := OmniLight3D.new()
	flash.light_color = Color(str(cols[0])) if not cols.is_empty() else Color.WHITE
	flash.light_energy = 0.0 if SoftFlashes.on else 5.0
	flash.omni_range = 26.0 * big
	parent.add_child(flash)
	flash.global_position = at
	var t := flash.create_tween()
	if SoftFlashes.on:
		t.tween_property(flash, "light_energy", SoftFlashes.light(5.0), 0.35)
	t.tween_property(flash, "light_energy", 0.0, 0.9)
	t.tween_callback(flash.queue_free)
	_play_at(PropAnimSounds.get_sound("kaboom"), at, 1.5, 6.0)      # a sharper, higher bang than the powder keg's
	_play_at(PropAnimSounds.get_sound("fuse"), at, 1.3, 2.0)        # and the sparks fizzing as they fall


# (`serial`: goes up by one with every new form, so an old fuse, from before a restart, sets nothing off)
func _practice_kaboom(serial: int) -> void:
	if mode != "practice" or not player.fuse_lit or player.rocket_serial != serial or not (state == State.HIDING or state == State.HUNTING):
		return
	var pos := player.global_position
	var view: Transform3D = player.pivot.global_transform
	spare(player)
	kaboom_fx(pos)
	demon_explosion(pos)
	player.fuse_lit = false
	player.unpossess()
	_linger_at_blast(view)
	_end_round("KABOOM! You blew yourself up.")


# An explosive prop went off (with the demon inside): a fireball, a big bang, smoke, props flung about.
func kaboom_fx(pos: Vector3) -> void:
	_note_blast(pos, BLAST_VIEW_KABOOM[0], BLAST_VIEW_KABOOM[1])
	var b := DemonBlast.new()
	_fx_parent().add_child(b)
	b.global_position = pos + Vector3.UP * 0.4
	Effects.puff(_fx_parent(), pos + Vector3.UP * 0.6, Color(1.0, 0.55, 0.1, 0.9), 3.2)
	Effects.smoke(_fx_parent(), pos + Vector3.UP * 0.8, Color(0.12, 0.1, 0.09), 3.0)
	_play_at(PropAnimSounds.get_sound("kaboom"), pos, 1.0, 4.0)
	_shake_near(pos, 0.9, 22.0)
	if round_root:
		_blast_props(pos, PropAnims.KABOOM_RADIUS * GameRules.f("blast") + 2.0, BLAST_SHOVE * 1.6)
		blast_glass(pos + Vector3.UP, PropAnims.KABOOM_RADIUS * GameRules.f("blast") + 2.0)   # (and the windows round it)


func online_dazed(seconds: float) -> void:
	player.daze(seconds)
	_toast("DAZED!", 1.2)


# The two skills that are heard as they start (skill_fx.gd), from the middle of whoever used them.
const SKILL_SOUNDS := {"dash": "dash", "kick": "boot"}


func _heard_at(user: Node3D) -> Vector3:
	return user.global_position + Vector3.UP * 0.9


func _on_player_skill(id: String, origin: Vector3, dir: Vector3, point: Vector3, index: int) -> void:
	if id == "minion":
		_spawn_my_minion(point, index)
	if mode == "practice":
		authority_skill(player, 0, id, origin, dir, point, index)
	elif net:
		if id == "vacuum" and not net.is_host:
			_spawn_orb(origin, dir, true)   # our own copy, just to see; the host's is real
		if id == "scripture" and not net.is_host:
			_spawn_scripture(origin, dir, true)
		if (id == "dash" or id == "kick") and not net.is_host and in_online_round():
			SkillFx.show(self, SKILL_SOUNDS[id], [_heard_at(player)])   # (our own at once; the host tells the others)
		net.on_local_skill(id, origin, dir, point, index)


# A random kind of prop that's standing somewhere on the map right now.
func random_map_prop_type() -> String:
	var kinds := []
	for prop in props:
		if is_instance_valid(prop) and prop.visible and prop.has_meta("prop_type") and not prop.get_meta("prop_type") in kinds:
			kinds.append(prop.get_meta("prop_type"))
	return kinds.pick_random() if not kinds.is_empty() else "crate"


func map_has_prop_type(type_name: String) -> bool:
	for prop in props:
		if is_instance_valid(prop) and prop.has_meta("prop_type") and prop.get_meta("prop_type") == type_name:
			return true
	return false


func _minion_form(index: int) -> String:
	var types: Array = PropLib.type_names()
	return types[index] if index >= 0 and index < types.size() else ""


# Where a Minion that looks like prop `form_index` (-1: like its owner), turned by `yaw`, stands when it is sent to `point`: on what is under
# there, or as near beside that as it has room, on this side of any wall (teleport_spot.gd). INF: nowhere near. Before Dec 30 only the floor under
# the point was looked for, 0.3 m short of what was aimed at, so whatever is wider stood partly in the wall; the engine frees a body the shortest
# way, and for something wide and low that is straight down, under the floor.
# `told`: its owner's game has looked already, and `point` is what it found.
func minion_spot(from: Vector3, point: Vector3, form_index: int, yaw: float, told := false) -> Vector3:
	var space := get_world_3d().direct_space_state
	var body := _minion_body(_minion_form(form_index), yaw)
	if told:
		var there = TeleportSpot.rests_at(space, body, point, [])
		if there != null:
			there = _off_the_floor(space, body, there)
			return point if there.distance_to(point) < 0.01 else there
	var top := ThrowStart.under_roof(space, point, point + Vector3.UP * 1.5) + Vector3.UP * 0.5
	var under = TeleportSpot.floor_under(space, top, TeleportSpot.DOWN, [])
	var spot: Vector3 = under if under != null else Vector3(point.x, 0.0, point.z)
	var far := maxf(Skills.MINION_RANGE + 1.0, Vector2(spot.x - from.x, spot.z - from.z).length())
	var to = TeleportSpot.find(space, body, spot, top.y, [], EDGE, from, far)
	return _off_the_floor(space, body, to) if to != null else Vector3.INF


# On the floor there and not a little in it, or the engine may well free it downward. (Its look for the floor goes up to 10 cm through it under a
# capsule, at about 1 spot in 10: player.gd out_of_floor, a ray doesn't. And a few cm into a mesh, whatever the shape.)
func _off_the_floor(space: PhysicsDirectSpaceState3D, body: Array, feet: Vector3) -> Vector3:
	var up := minf((body[1] as Transform3D).origin.y, 0.15)
	var f = TeleportSpot.floor_under(space, feet + Vector3.UP * up, up + 0.01, [])   # (what found `feet` stops a hair short of the floor)
	if f != null:
		feet = f
	for lift: float in [0.0, 0.005, 0.015, 0.03]:
		if TeleportSpot.clear_at(space, body, feet + Vector3.UP * lift, []):
			return feet + Vector3.UP * lift
	return feet + Vector3.UP * TeleportSpot.LIFT


# Host: has it room there, as its owner's game says?
func minion_fits(at: Vector3, form: String, yaw: float) -> bool:
	return TeleportSpot.holds(get_world_3d().direct_space_state, _minion_body(form, yaw), at, [])


func _minion_body(form: String, yaw: float) -> Array:
	return TeleportSpot.disguise(form, yaw, Basis()) if form != "" else Bodies.solid("demon")


# Our own decoy: we run it (we steer it); the host shows it to everyone else.
func _spawn_my_minion(at: Vector3, form_index: int) -> void:
	if is_instance_valid(player.minion):
		player.minion.queue_free()
		player.minion.collision_layer = 0   # (it is gone at the end of this frame: not in the new one's way)
	var m: CharacterBody3D = Minion.new()
	m.form = _minion_form(form_index)
	m.outfit = player.outfits["demon"]
	m.fall_gravity = player.gravity * player.tuning["gravity_scale"] * GameRules.f("gravity")
	m.jump_velocity = player.tuning["jump_velocity"] * sqrt(GameRules.f("demon_jump"))   # (as its owner jumps: player.gd)
	var stands := minion_spot(player.global_position, at, form_index, player.shown_yaw(), true)   # (`at` is what it found for us: player.gd use_skill)
	round_root.add_child(m)
	m.global_position = stands if stands != Vector3.INF else ground_below(ThrowStart.under_roof(get_world_3d().direct_space_state, at, at + Vector3.UP * 1.5))
	m.rotation.y = player.shown_yaw()
	player.minion = m
	m.bumped.connect(_on_minion_bumped)
	if mode == "practice":
		# Practice: hits come straight here; it has the health of the form it copies.
		var hp := [PropLib.max_hp(m.form) * Skills.minion_health()]
		m.on_hit = func(_by, damage):
			hp[0] -= damage
			award_hatred(0, Skills.NAUGHTY_MINION_HIT, "your minion fooled an angel")
			if hp[0] <= 0 and is_instance_valid(m):
				m.pop()
			return true
		m.on_pop = func(at): fx("minion_pop", [at])
	elif net and net.is_host:
		m.on_hit = func(by, damage): return net.minion_hit(1, by, damage)


func _on_player_melee(origin: Vector3, dir: Vector3) -> void:
	var take := _next_swing()
	SkillFx.show(self, "swing", [_heard_at(player), take])   # (our own at once; the others hear it from the host)
	if mode == "practice":
		authority_melee(player, 0, origin, dir, take)
	elif net:
		net.on_local_melee(origin, dir, take)


# Which of the six swings this one sounds like (SkillFx.SWINGS): never the last one again.
var _swing_dice := RandomNumberGenerator.new()   # (not the shared random numbers: they place the props)
var _last_swing := -1

func _next_swing() -> int:
	if _last_swing < 0:
		_swing_dice.randomize()
		_last_swing = _swing_dice.randi() % SkillFx.SWINGS.size()
	else:
		_last_swing = (_last_swing + 1 + _swing_dice.randi() % (SkillFx.SWINGS.size() - 1)) % SkillFx.SWINGS.size()
	return _last_swing


func _on_player_leapt() -> void:
	SkillFx.leap_of(self, player)
	if mode == "online" and net:
		net.on_local_leap()


func _on_player_released() -> void:
	if mode == "practice":
		authority_release(0, player.global_position, player.shown_yaw())
	elif net:
		net.on_local_release()


# (`mask`: a cloud step as well, for an angel: cloud_step.gd feels)
func _ray(from: Vector3, to: Vector3, exclude: Array, mask := WORLD_LAYER) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, mask)
	var rids := []
	for n in exclude:
		if is_instance_valid(n) and n is CollisionObject3D:
			rids.append(n.get_rid())
	q.exclude = rids
	return get_world_3d().direct_space_state.intersect_ray(q)


func ground_below(point: Vector3, exclude: Array = [], also := 0) -> Vector3:
	var hit := _ray(point + Vector3.UP * 0.5, point + Vector3.DOWN * 40.0, exclude, WORLD_LAYER | also)
	return hit["position"] if not hit.is_empty() else Vector3(point.x, 0.0, point.z)


# Every demon the decider can affect: practice test demons, or (host) players.
func demon_targets() -> Array:
	if mode == "practice":
		var out := []
		if round_root:
			for c in round_root.get_children():
				if c is BotDemon:
					out.append(c)
		return out
	return net.demon_nodes() if net else []


# Where a Teleport from `from` to `point` lands, INF if it can't go there. The demon's own game asks before it pays, the
# host before it moves anybody. Aimed at the wall or past it: the nearest spot inside; above the map's ceiling: under it.
# (Both used to be refused after the Hatred was gone: 1 use in 4, audit, Dec 22.)
# There the nearest spot with room for `who` (us, or the host's stand-in for another player) as they are just now: teleport_spot.gd.
# `told`: their own game has looked already, and `point` is what it found.
func teleport_dest(from: Vector3, point: Vector3, who: Node3D = null, told := false) -> Vector3:
	var reach := Skills.teleport_range() + 3.0
	if Vector2(point.x - from.x, point.z - from.z).length() > reach:
		return Vector3.INF
	var at: Vector2 = EDGE.pull_in(Vector2(point.x, point.z), 1.0)
	if at.distance_to(Vector2(from.x, from.z)) > reach:
		return Vector3.INF
	if who == null:
		who = player
	var space := get_world_3d().direct_space_state
	var body: Array = who.lands_as()
	var skip: Array = [who.get_rid()]
	if told and at.distance_to(Vector2(point.x, point.z)) < 0.01 and point.y <= CEILING and TeleportSpot.holds(space, body, point, skip):
		return point
	# (Too far: the point is set high up, so you land on top of whatever is there.)
	var under: Array = TeleportSpot.floor_at(space, Vector3(at.x, point.y if point.y <= CEILING else CEILING - 1.0, at.y), from, skip)
	var spot: Vector3 = under[0] if under[0] != null else Vector3(at.x, 0.0, at.y)
	var far := maxf(Skills.teleport_range() + 1.0, at.distance_to(Vector2(from.x, from.z)))
	var to = TeleportSpot.find(space, body, spot, under[1], skip, EDGE, from, far)
	return to if to != null else Vector3.INF


# `user` is whoever used the skill (our player, or another player's stand-in on the
# host); `user_key` is 0 in practice, otherwise their network id (1 = host).
func authority_skill(user: Node3D, user_key: int, id: String, origin: Vector3, dir: Vector3,
		point: Vector3, index: int) -> void:
	match id:
		"minion":
			if net and net.is_host:
				net.minion_spawned(user_key, point, index, dir)
		"teleport":
			var from: Vector3 = user.global_position
			var dest := teleport_dest(from, point, user, true)
			if dest == Vector3.INF:
				return
			broadcast_fx("teleport", [from, dest])
			broadcast_near("teleport_out", [from + Vector3.UP * 0.9], SkillFx.REACH["teleport_out"], user_key)
			broadcast_near("teleport_in", [dest + Vector3.UP * 0.9], SkillFx.REACH["teleport_in"], user_key)
			# (whoever goes hears both where they come out: the first end is too far behind them by then)
			for end: String in ["teleport_out", "teleport_in"]:
				fx_for(user_key, end, [dest + Vector3.UP * 0.9])
			if mode == "practice":
				player.teleport_to(dest)
			elif net:
				net.teleport_player(user_key, dest)
			print("[decider] teleport")
		"cherub":
			# Thrown from the angel's hands; where it ends up is up to physics.
			_cherub_counter += 1
			var flat := Vector3(dir.x, 0.0, dir.z).normalized()
			var pos := ThrowStart.of(user, 1.1 * _duck(user), flat * 1.2, 0.35, 1.05)   # clear of the thrower (and room for the whole cherub)
			var vel: Vector3 = dir * Skills.CHERUB_THROW_SPEED + Vector3.UP * Skills.CHERUB_THROW_UP
			_auth_cherubs[_cherub_counter] = {"pos": pos, "until": Time.get_ticks_msec() / 1000.0 + Skills.cherub_lifetime(),
					"alarmed": false, "rested": false}
			broadcast_fx("cherub", [_cherub_counter, pos, vel])
			print("[decider] cherub dropped")
		"fire":
			# Flung from the demon's hands; it lights wherever it comes down.
			_fire_counter += 1
			var flat := Vector3(dir.x, 0.0, dir.z).normalized()
			var from := ThrowStart.of(user, 1.3 * _duck(user), flat * 0.6)
			var vel: Vector3 = dir * Skills.FIRE_THROW_SPEED + Vector3.UP * Skills.FIRE_THROW_UP
			var flight := _fly_until_hit(from, vel, Skills.FIRE_GRAVITY, [user])
			# (looked for from 0.5 m over a spot a little way back, but never from above a roof it has flown in under)
			var last: Vector3 = (vel + Vector3.DOWN * Skills.FIRE_GRAVITY * float(flight[1])).normalized()
			var back: Vector3 = flight[0] - vel.normalized() * minf(0.3, from.distance_to(flight[0]))
			var spot := ground_below(ThrowStart.under_roof(get_world_3d().direct_space_state, flight[0] - last * 0.05, back + Vector3.UP * 0.5))
			var fr := Skills.FIRE_RADIUS * GameRules.f("fire_radius")
			var fl := Skills.fire_lifetime()
			broadcast_fx("fire", [_fire_counter, from, vel, spot, flight[1], fr, fl])
			_auth_fires[_fire_counter] = {"owner": user_key, "pos": spot, "lit_at": _now() + flight[1],
				"until": _now() + flight[1] + fl, "r": fr}
			print("[decider] hellfire lit")
			if GameRules.splashes() > 0:
				var during := _round_id()
				get_tree().create_timer(flight[1]).timeout.connect(func():
					if during == _round_id():
						_fire_splash(user_key, spot))
		"pour":
			# (the first puddle now, the rest as they move: _check_pools)
			_pours[user_key] = {"node": user, "until": _now() + Skills.pour_time(), "last": Vector3.INF, "n": 0}
			_pour_tick(user_key)
			print("[decider] liquid fire pouring")
		"powder":
			_pool_count += 1
			var at := _floor_under(user)
			at = ThrowStart.reach(get_world_3d().direct_space_state, at + Vector3.UP * 0.05, at + Vector3.UP * Skills.POWDER_HEIGHT)
			if at.y < user.global_position.y - 1.0:
				at.y = user.global_position.y + 0.3   # (left in mid-air, it hangs there)
			_powders[_pool_count] = {"pos": at, "r": Skills.powder_radius(), "from": _now() + Skills.POWDER_ARM,
					"until": _now() + Skills.powder_lifetime(), "got": {}}
			broadcast_fx("powder", [at, Skills.powder_radius(), Skills.powder_lifetime()])
			print("[decider] blinding powder left")
		"fear":
			# Every angel close by who can see the demon panics.
			var from: Vector3 = user.global_position
			broadcast_fx("fear", [from])
			var n := 0
			for e in team_entries():
				if e[2] != "angel" or e[1] == user:
					continue
				var a: Node3D = e[1]
				if a.global_position.distance_to(from) > Skills.fear_radius() or not _can_see(user, a):
					continue
				n += 1
				if a == player:
					player.scare(from, Skills.fear_time())
				elif net:
					net.scare_player(e[0], from, Skills.fear_time())
			print("[decider] fear: %d angel(s) scattered" % n)
		"word":
			# Holy Word: a shout down the crosshair. Fliers it catches high enough up are struck out of the sky.
			var aim := dir.normalized()
			var reach := Skills.word_range()
			var q := PhysicsRayQueryParameters3D.create(origin, origin + aim * reach)
			q.collision_mask = WORLD_LAYER
			if user is CollisionObject3D:
				q.exclude = [user.get_rid()]
			var n := 0
			for e in team_entries():
				if e[2] != "demon":
					continue
				var d: Node3D = e[1]
				if d == user:
					continue
				var mid: Vector3 = d.global_position + Vector3.UP * 0.6
				var along := (mid - origin).dot(aim)
				if along < 0.0 or along > reach or (origin + aim * along).distance_to(mid) > Skills.WORD_WIDTH:
					continue
				if not _can_see(user, d):
					continue
				var high: float = d.global_position.y - ground_below(d.global_position, [d]).y
				if not _is_flying(e[0], d) or high < Skills.WORD_MIN_HEIGHT:
					continue
				n += 1
				if d == player:
					player.strike_down(Skills.word_stun())
					online_struck()
				elif net:
					net.strike_down(e[0], Skills.word_stun())
				broadcast_fx("struck", [d.global_position])
			if n > 0 and user.has_method("confirm_hit"):
				user.confirm_hit()
			broadcast_fx("word", [origin, aim * reach])
			print("[decider] holy word struck down %d flier(s)" % n)
		"guise":
			if net and net.is_host and in_online_round():
				net.guise_on(1 if user == player else user_key)
			elif user == player:
				player.put_on(worn_outfits()["angel"], Skills.guise_time())   # (practice has no angels to borrow from: our own)
			print("[decider] skin swap")
		"hound":
			# (their own game has them run; everybody sees it, and hears it start)
			broadcast_fx("hound", [_floor_under(user), net.eid_of(user_key) if net else 0, Skills.hound_time()])
			print("[decider] hound out of hell")
		"chains":
			# Righteous Chains: they come up where the crosshair points, or as far that way as they reach, on whatever ground is there.
			var aim := dir.normalized()
			var eye := _honest_eye(user, origin)
			var hit := _ray(eye, eye + aim * Skills.chains_reach(), [user])
			var air: Vector3 = hit["position"] - aim * minf(0.4, eye.distance_to(hit["position"]) * 0.5) if not hit.is_empty() else eye + aim * Skills.chains_reach()
			var at := ground_below(ThrowStart.under_roof(get_world_3d().direct_space_state, air, air + Vector3.UP * 0.5))
			broadcast_fx("chains", [at, Skills.chains_radius(), Skills.chains_time()])
			if user != player and user.has_method("throws"):
				user.throws()
			print("[decider] righteous chains")
		"hover":
			# (their own game takes them up; the others are told, to see and hear them flap)
			if net:
				var up := Skills.hover_launch(net._gravity())
				broadcast_fx("hover", [net.eid_of(user_key), up / net._gravity() + Skills.hover_time()], user_key)
			print("[decider] wing and a prayer")
		"neutralize":
			_neutralize(user, origin, dir)
		"scripture":
			var said := origin
			origin = _honest_eye(user, origin)
			var book := _spawn_scripture(origin, dir, false, _book_key(said))
			book.shooter = user
			book.on_impact = func(at: Vector3): _smite(user, at)
			book.homing = func(at: Vector3, vel: Vector3): return _book_target(user, at, vel)
			var key := _book_key(said)   # (what their own copy goes by)
			book.on_steer = func(p: Vector3, v: Vector3): broadcast_fx("book_steer", [key, p, v])
			broadcast_fx("scripture", [origin, dir] if origin == said else [origin, dir, key], user_key)
		"kick":
			broadcast_fx("boot", [_heard_at(user)], user_key)   # (before anything is decided: a miss sounds the same)
			var c = _close_demon(user, dir, Skills.kick_range())
			if c == null:
				_boot_prop(user, dir, Skills.kick_range(), PROP_KICK)   # nothing to kick but the furniture
				return
			var hit_at: Vector3 = c.global_position   # (a last hit moves them to the angels' start at once)
			_jingle_of(c)   # (as _boot_prop's does)
			var away := Vector3(dir.x, 0.0, dir.z).normalized()
			var far := Skills.KICK_PUSH * GameRules.f("kick_push")
			var wall := _kicked_into(c, away, far)
			if c.take_hit(Skills.kick_damage(not wall.is_empty()), user):
				user.confirm_hit()
				if not wall.is_empty():
					far = wall[1]
				var land := _comes_down(c.global_position + away * far + Vector3.UP * 1.5, [c.global_position], c)
				_affect_demon(c, land, 0.0, 0.0, "KICKED!" if wall.is_empty() else "SLAMMED!")
				broadcast_fx("kick", [hit_at + Vector3.UP * 0.6])
				if not wall.is_empty():   # (when they get there)
					var during := _round_id()
					get_tree().create_timer(far / Player.PULL_SPEED).timeout.connect(func():
						if during == _round_id():
							broadcast_fx("slam", [wall[0]]))
				print("[decider] holy kick sent a demon flying")
		"stomp":
			# Hurts every demon around where it landed: most in the middle, more from higher up.
			var drop := clampf(point.y - origin.y, 0.0, 40.0)
			if net and net.is_host and user_key > 1:
				drop = minf(drop, net.leap_drop(user_key, origin))   # no more than the host saw them climb
			drop = _drop_of(user, drop)
			var hurt := 0
			for d in demon_targets():
				var off: Vector3 = d.global_position - origin
				var dmg := Skills.stomp_damage(Vector2(off.x, off.z).length(), drop)
				if dmg > 0 and absf(off.y) < 3.0 and d.has_method("take_hit") and d.take_hit(dmg, user):
					hurt += 1
					# ...and the shockwave shoves them outward.
					var out := Vector3(off.x, 0.0, off.z)
					out = out.normalized() if out.length() > 0.1 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
					_affect_demon(d, _comes_down(d.global_position + out * Skills.stomp_push() + Vector3.UP * 1.5, [d.global_position], d), 0.0, Skills.stomp_stun(), "STUNNED!")
			if hurt > 0 and user.has_method("confirm_hit"):
				user.confirm_hit()
			broadcast_fx("stomp", [origin, drop])
			print("[decider] cloud stomp hit %d demon(s) (from %.1f m up)" % [hurt, drop])
		"vacuum":
			origin = _honest_eye(user, origin)
			var orb := _spawn_orb(origin, dir, false)   # (it bounces off bouncy pads: see _spawn_orb)
			orb.shooter = user
			orb.on_impact = _vacuum_at
			broadcast_fx("orb", [origin, dir], user_key)
		"dash":
			# The dash itself happens on the dasher's own screen; everyone gets the trail.
			var start := user.global_position + Vector3.UP * 0.5
			broadcast_fx("sparkle", [start, start + dir.normalized() * DASH_TRAIL])
			broadcast_fx("dash", [_heard_at(user)], user_key)
			_dash_watch.append([user, Time.get_ticks_msec() / 1000.0 + Skills.DASH_HIT_TIME])   # (a demon in the way gets punched)
			if user.get("eid") != null:
				broadcast_fx("act", [int(user.eid)])   # (everyone else sees the fist go out)
			if net and user_key > 1:
				net.grant_dash(user_key)   # they may move fast for a moment
			print("[decider] flying dash")
		"possess":
			_authority_possess(user, user_key, index)


# Holy Kick: does something that stands fast stop them on their way (Ted: "if the demon gets kicked into a solid structure")? [where they meet it,
# how far they get]; empty: no. Walls, fences, trees, anything of the map; never a loose prop or somebody else, or what stopped them
# would tell of who hides there. A slope isn't a wall.
func _kicked_into(who: Node3D, away: Vector3, far: float) -> Array:
	var mid: Vector3 = who.global_position + Vector3.UP * clampf(_fx_height(who) * 0.5, 0.3, 0.9)
	var girth := _half_wide(who)
	var hit := _ray(mid, mid + away * (far + girth), [who] + props + demon_targets() + angel_nodes())
	if hit.is_empty() or absf(hit["normal"].y) > 0.6 or (hit["collider"] as Node).is_in_group("prop"):
		return []
	return [hit["position"], maxf(mid.distance_to(hit["position"]) - girth, 0.0)]


# Half as wide as they stand, in their own body or as what they look like.
func _half_wide(who: Node3D) -> float:
	for k in ["possessed_type", "form", "prop_type"]:
		var form = who.get(k)
		if form is String and PropLib.TYPES.has(form):
			return PropLib.half_width(form)
	return Bodies.BODY_RADIUS * Bodies.scale_for("demon")


# Ducked, the hand is as much lower as the head (throw_start.gd).
func _duck(user: Node3D) -> float:
	return ThrowStart.CROUCHED if ThrowStart.ducked(user) else 1.0


# The floor somebody stands on, or has under them. (Not the top of the shelf a small disguise is under.)
func _floor_under(user: Node3D) -> Vector3:
	return ground_below(ThrowStart.of(user, 0.7) - Vector3.UP * 0.5, [user])


# The orb and the book leave from the camera, up to 4 m behind the thrower, and the thrower's game says where that is. If no way
# there is open from the thrower's own eyes, it leaves from those instead (the crosshair's line goes through them as well).
func _honest_eye(user: Node3D, origin: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var eye := ThrowStart.of(user, ThrowStart.tall(user) * 0.9)
	var over := ThrowStart.of(user, maxf(origin.y - user.global_position.y, 0.1))   # (as far up as the camera is)
	for from: Vector3 in [eye, over, ThrowStart.of(user, ThrowStart.tall(user) + 0.45)]:   # (player.CAMERA_ABOVE_HEAD)
		if ThrowStart.open(space, from, origin):
			return origin
	return eye


# Can a hand, foot or fist get from us to this thing beside us? Not through a wall. (Any of three heights will do, so that what lies
# on a shelf or behind a low ledge can be had as before. Practice's demons get shoved into walls: those can be hit in there.)
func _by_hand(user: Node3D, thing: Node3D) -> bool:
	var space := get_world_3d().direct_space_state
	var to := thing.global_position
	var h := ThrowStart.tall(thing) if not thing.has_meta("prop_type") else PropLib.height(str(thing.get_meta("prop_type")))
	if ThrowStart.buried(space, to + Vector3.UP * h * 0.5):
		return true
	for up: float in [0.9, 1.5, 0.3]:
		var from := ThrowStart.of(user, up)
		if ThrowStart.open(space, from, to + Vector3.UP * h * 0.5) or ThrowStart.open(space, from, to + Vector3.UP * (h + 0.1)):
			return true
	return false


# `take`: which of the swings it sounds like. It is sent out before anything is decided: silence, or another sound, would tell an angel
# what a prop is.
func authority_melee(user: Node3D, user_key: int, origin: Vector3, dir: Vector3, take := 0) -> void:
	broadcast_near("swing", [_heard_at(user), take], SkillFx.swing_of(take)[1], user_key)
	var d = _close_demon(user, dir, Skills.MELEE_RANGE)
	if d and d.take_hit(Skills.melee_damage(), user):
		user.confirm_hit()
		# (a swing shoves a disguised demon as far as it would the prop: lighter things go further; Ted, Nov 27)
		bump(d, (Vector3(dir.x, 0.0, dir.z).normalized() + Vector3.UP * 0.3) * PROP_SWAT, user)   # (as _boot_prop does a prop)
		print("[decider] melee hit a demon")
	elif d == null:
		_boot_prop(user, dir, Skills.MELEE_RANGE, PROP_SWAT)


# Up-close attacks (melee, kick) don't need pixel-perfect aim: the nearest demon
# within reach, roughly in front of you (within 45 degrees) and not behind a wall.
func _close_demon(user: Node3D, dir: Vector3, reach: float):
	var flat_dir := Vector2(dir.x, dir.z).normalized()
	var me := ThrowStart.of(user, 0.9)
	var best = null
	var best_d := INF
	for d in demon_targets():
		if d == user or not d.has_method("take_hit"):
			continue
		var off: Vector3 = d.global_position + Vector3.UP * 0.5 - me
		var flat := Vector2(off.x, off.z)
		var dist := flat.length()
		if dist > reach + 0.6 or absf(off.y) > 2.0 or dist >= best_d:
			continue
		if dist > 0.5 and rad_to_deg(absf(flat_dir.angle_to(flat))) > 45.0:
			continue
		var wall := _ray(me, d.global_position + Vector3.UP * 0.5, [user, d])
		if not wall.is_empty():
			continue
		best = d
		best_d = dist
	return best


# Follow a thrown thing's arc until it hits something: [where, after how many seconds].
func _fly_until_hit(from: Vector3, vel: Vector3, g: float, skip: Array) -> Array:
	var t := 0.0
	var prev := from
	while t < 4.0:
		t += 0.02
		var p := from + vel * t + Vector3.DOWN * 0.5 * g * t * t
		var hit := _ray(prev, p, skip)
		if not hit.is_empty():
			return [hit["position"], t]
		prev = p
	return [prev, t]


# Is this demon flying right now (as far as the host / practice game knows)?
func _is_flying(key: int, node: Node) -> bool:
	if node == player:
		return player.flying
	if net and net.peers.has(key):
		return net.peers[key].get("flying", false)
	return false


static var LiquidFire: GDScript:
	get:
		if LiquidFire == null:
			LiquidFire = load("res://scripts/liquid_fire.gd")
		return LiquidFire
static var BlindPowder: GDScript:
	get:
		if BlindPowder == null:
			BlindPowder = load("res://scripts/blind_powder.gd")
		return BlindPowder
static var NeutralizeFx: GDScript:
	get:
		if NeutralizeFx == null:
			NeutralizeFx = load("res://scripts/neutralize_fx.gd")
		return NeutralizeFx


# Host / practice: the Hatred Neutralizer (Dec 14). A short pulse down the crosshair from the angel's head: every demon
# it washes over (and not behind a wall) loses all its Hatred. A minion it washes over looks and sounds exactly the same
# (the "neutralized" fx, the angel's hit tick), so it can't be used to tell decoys from demons; and it tells the angel
# nothing a blessing hit wouldn't. (The angel's own exhaustion is on their own game and in the host's stamina mirror.)
func _neutralize(user: Node3D, origin: Vector3, dir: Vector3) -> void:
	var aim := dir.normalized()
	var caught := []
	var n := 0
	for e in team_entries():
		if e[2] != "demon" or e[1] == user:
			continue
		var d: Node3D = e[1]
		if not Skills.in_neutralize_beam(origin, aim, d.global_position + Vector3.UP * 0.6) or not _can_see(user, d):
			continue
		caught.append(d)
		n += 1
		if d == player:
			online_neutralized()
		elif net:
			net.wipe_hatred(e[0])
		broadcast_fx("neutralized", [d.global_position, _fx_height(d), NeutralizeFx.front_delay((d.global_position - origin).dot(aim), Skills.neutralize_range())])
	for d in demon_targets():   # (minions and practice bots: the same show, nothing to wipe)
		if d in caught or d == user or not is_instance_valid(d):
			continue
		if not Skills.in_neutralize_beam(origin, aim, d.global_position + Vector3.UP * 0.6) or not _can_see(user, d):
			continue
		n += 1
		broadcast_fx("neutralized", [d.global_position, _fx_height(d), NeutralizeFx.front_delay((d.global_position - origin).dot(aim), Skills.neutralize_range())])
	if n > 0 and user.has_method("confirm_hit"):
		user.confirm_hit()
	broadcast_fx("neutralize", [origin, aim * Skills.neutralize_range()])
	print("[decider] hatred neutralizer washed over %d demon(s)" % n)


# How tall something is, for an effect wrapped round it (a disguise: its prop's height).
# (only what everyone can already see: a body, or the prop it looks like)
func _fx_height(d: Node3D) -> float:
	var form = null
	for k in ["possessed_type", "form", "prop_type"]:
		if d.get(k) != null:
			form = d.get(k)
			break
	if form is String and form != "" and PropLib.TYPES.has(form):
		return clampf(PropLib.height(form), 0.3, 2.5)
	return Bodies.height_for("demon")


# The Hatred Neutralizer caught us: every drop of Hatred gone. It refills from nothing at whatever rate it would anyway.
func online_neutralized() -> void:
	player.hatred = 0.0
	player.flying = false
	_hurt_time = 0.2
	if state != State.ENDED:
		_toast("HATRED NEUTRALIZED!", 1.4)


# Host / practice: the Holy Scripture landed. Every demon close by is hurt (most in the middle), shoved
# outward, and can't use skills for a moment; everyone sees the pillar of light and hears the bell.
func _smite(user: Node3D, at: Vector3) -> void:
	if not is_inside_tree() or state != State.HUNTING:
		return
	var hurt := 0
	for d in demon_targets():
		if not is_instance_valid(d):
			continue
		var off: Vector3 = d.global_position - at
		var dist := Vector2(off.x, off.z).length()
		if dist > Skills.smite_radius() or absf(off.y) > 3.0:
			continue
		var dmg := roundi(lerpf(Skills.SMITE_DAMAGE, Skills.SMITE_MIN_DAMAGE, dist / Skills.smite_radius()) * GameRules.f("smite_damage"))
		if d.has_method("take_hit") and d.take_hit(dmg, user):
			hurt += 1
			var out := Vector3(off.x, 0.0, off.z)
			out = out.normalized() if out.length() > 0.1 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
			_affect_demon(d, _comes_down(d.global_position + out * Skills.SMITE_PUSH + Vector3.UP * 1.5, [d.global_position], d), 0.0,
				Skills.smite_lockout(), "SMITTEN!")
	if hurt > 0 and is_instance_valid(user) and user.has_method("confirm_hit"):
		user.confirm_hit()
	broadcast_fx("smite", [at])
	print("[decider] holy scripture smote %d demon(s)" % hurt)


# Host / practice: what a heat-seeking book flies at: the nearest demon or Minion ahead of it.
func _book_target(user: Node3D, at: Vector3, vel: Vector3):
	if state != State.HUNTING:
		return null
	var best = null
	var best_d := Skills.SEEK_RANGE
	for d in demon_targets():
		if not is_instance_valid(d) or d == user:
			continue
		var mid: Vector3 = d.global_position + Vector3.UP * 0.5
		var dist := at.distance_to(mid)
		if dist < best_d and vel.angle_to(mid - at) < Skills.SEEK_CONE:
			best_d = dist
			best = mid
	return best


# Every copy of a book (the thrower's, the host's, everyone else's) is known by where it was thrown from.
var _books := {}


func _book_key(origin: Vector3) -> String:
	return str(origin.snapped(Vector3.ONE * 0.01))


func _spawn_scripture(origin: Vector3, dir: Vector3, visual_only: bool, key := "") -> Node3D:
	var book: Node3D = Projectile.new()
	book.kind = "book"
	book.book = true
	book.damage = roundi(Skills.SCRIPTURE_DAMAGE * GameRules.f("scripture_damage"))
	book.gravity = Skills.SCRIPTURE_GRAVITY
	book.visual_only = visual_only
	_fx_parent().add_child(book)
	book.global_position = ThrowStart.reach(get_world_3d().direct_space_state, origin, origin + dir * 0.6)
	book.velocity = dir * Skills.SCRIPTURE_SPEED + Vector3.UP * 3.0
	for k in _books.keys():
		if not is_instance_valid(_books[k]):
			_books.erase(k)
	_books[key if key != "" else _book_key(origin)] = book
	SkillFx.show(self, "book", [book.global_position])   # (heard as it leaves the hand: every copy of it once, on its own screen)
	return book


func _spawn_orb(origin: Vector3, dir: Vector3, visual_only: bool) -> Node3D:
	var orb: Node3D = Projectile.new()
	orb.kind = "vacuum"
	orb.color = Color(0.65, 0.35, 1.0)
	orb.size = 0.22
	orb.gravity = 9.0
	orb.damage = 0
	orb.bounces_on_pads = true
	orb.visual_only = visual_only
	_fx_parent().add_child(orb)
	orb.global_position = ThrowStart.reach(get_world_3d().direct_space_state, origin, origin + dir * 0.6)
	orb.velocity = dir * 22.0 + Vector3.UP * 2.0
	return orb


# The vortex evaporates any Minion in reach, whatever it looks like (Ted, Nov 18).
func _vacuum_minions(center: Vector3, reach := -1.0) -> void:
	if reach < 0.0:
		reach = Skills.vacuum_radius()
	if mode == "practice":
		if is_instance_valid(player.minion) and player.minion.global_position.distance_to(center) <= reach:
			player.minion.pop()
		return
	if net and net.is_host:
		for owner in net.minions.keys():
			if (net.minions[owner]["pos"] as Vector3).distance_to(center) <= reach:
				net._minion_gone(owner, true)


# Which round this is (0: none), for what goes off a while after it is thrown: not into the next round.
func _round_id() -> int:
	return round_root.get_instance_id() if is_instance_valid(round_root) else 0


# Host / practice: a Hellfire hit the ground and splashes: smaller blobs of fire hop out of the first pool
# and light their own pools nearby (Ted, Nov 18). How many is a setting.
func _fire_splash(owner: int, spot: Vector3) -> void:
	if not is_inside_tree() or state == State.ENDED:
		return
	var n := GameRules.splashes()
	var turn := randf() * TAU
	for i in n:
		var a := turn + TAU * i / n + randf_range(-0.3, 0.3)
		var reach := randf_range(Skills.FIRE_SPLASH_MIN, Skills.FIRE_SPLASH_MAX) * GameRules.f("blast")
		var to := ground_below(spot + Vector3(cos(a), 0.0, sin(a)) * reach + Vector3.UP * 3.0)
		var from := spot + Vector3.UP * 0.4
		if not _can_hop(from, to):   # (it was looked for from 3 m up: past a wall, or on top of the stair the fire is under. Dec 25)
			var near := ThrowStart.reach(get_world_3d().direct_space_state, from, from + Vector3(cos(a), 0.0, sin(a)) * reach, Skills.FIRE_SPLASH_OFF_WALL)
			to = ground_below(near + Vector3.DOWN * 0.5)
		if absf(to.y - spot.y) > 3.0:
			continue   # over a ledge or up a wall: skip that one
		var hop := Skills.FIRE_SPLASH_HOP
		var vel := (to - from) / hop + Vector3.UP * 0.5 * Skills.FIRE_GRAVITY * hop
		_fire_counter += 1
		var fr := Skills.FIRE_RADIUS * GameRules.f("fire_radius") * GameRules.f("splash_size")
		var fl := Skills.fire_lifetime() * GameRules.f("splash_time")
		broadcast_fx("fire", [_fire_counter, from, vel, to, hop, fr, fl])
		_auth_fires[_fire_counter] = {"owner": owner, "pos": to, "lit_at": _now() + hop,
			"until": _now() + hop + fl, "r": fr}


# Can a blob of fire get from here to there: up, across and down again, no higher than it flies or than where it lands?
func _can_hop(from: Vector3, to: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var top := maxf(from.y + 0.7, to.y + 0.3)
	var over := Vector3(from.x, top, from.z)
	var there := Vector3(to.x, top, to.z)
	return ThrowStart.open(space, from, over) and ThrowStart.open(space, over, there) and ThrowStart.open(space, there, to + Vector3.UP * 0.05)


var _vortex_count := 0      # ids, so "vortex_caught" fx find the right vortex
var _vortices := {}         # vortex id -> the Vortex on this screen


func _vacuum_at(center: Vector3) -> void:
	_vortex_count += 1
	var caught := _vacuum_pulse(center, {}, 0, _vortex_count, false)
	broadcast_fx("vortex", [center, caught, _vortex_count])
	print("[decider] vacuum orb %s" % ("CAUGHT a demon" if caught else "found nothing"))


# Host / practice: every VACUUM_PULSE seconds until it dies, the vortex has hold of every demon in its (shrinking) reach
# and drags them to its middle, the nearer the harder: running gets you out near the rim only (Vortex.drag_at). Far stronger than the props'
# pull, whatever the demon looks like. (A player's own game does the dragging, evenly, as long as they hear that they are caught: player.gd
# _drag, Dec 28; a practice demon is set down there.) 'seen' keeps track of who it already caught (they get the smaller drain).
# When "is a demon caught right now" changes, everyone hears about it (just that, never who).
func _vacuum_pulse(center: Vector3, seen: Dictionary, n: int, id: int, was: bool) -> bool:
	if not is_inside_tree() or state == State.ENDED:
		return false
	var t := n * Skills.VACUUM_PULSE
	var reach: float = Vortex.radius_at(t)
	var caught := false
	var i := 0
	for d in demon_targets():
		if d.global_position.distance_to(center) <= reach:
			caught = true
			var a := float(n * 3 + i) * 2.4   # (a little scatter so they don't stack exactly; no shared random)
			var flat_to: Vector3 = center + Vortex.dragged(d.global_position - center, t, Skills.VACUUM_PULSE) + Vector3(cos(a), 0.0, sin(a)) * 0.3
			# (pulled across the ground and set down on whatever's there: never into a wall or block the
			# orb happened to hit)
			var to := _comes_down(Vector3(flat_to.x, maxf(d.global_position.y, center.y) + 2.0, flat_to.z), [d.global_position, center], d)
			var first := not seen.has(d)
			seen[d] = true
			_affect_demon(d, to, (Skills.VACUUM_HATRED_DRAIN if first else Skills.VACUUM_PULSE_DRAIN) * GameRules.f("vacuum_drain"),
				Skills.vacuum_time() - t + Skills.vacuum_lockout(), Vortex.CAUGHT)
		i += 1
	_vacuum_minions(center, reach)
	if n > 0 and caught != was:
		broadcast_fx("vortex_caught", [id, caught])
	if (n + 1) * Skills.VACUUM_PULSE < Skills.vacuum_time() - 0.05:
		var during := _round_id()
		get_tree().create_timer(Skills.VACUUM_PULSE).timeout.connect(func():
			if during == _round_id():
				_vacuum_pulse(center, seen, n + 1, id, caught))
	return caught


# Every screen: the vortex itself, and the props it drags in.
func _vortex_fx(args: Array) -> void:
	var center: Vector3 = args[0]
	var v: Node3D = Vortex.new()
	v.caught = bool(args[1])
	v.ground_y = ground_below(center + Vector3.UP * 0.6).y
	_fx_parent().add_child(v)
	v.global_position = center
	for k in _vortices.keys():
		if not is_instance_valid(_vortices[k]):
			_vortices.erase(k)
	if args.size() > 2:
		_vortices[int(args[2])] = v
	_pull_props(center, v)


# Yank a demon somewhere, drain Hatred, lock their skills.
# Nothing solid (walls, blocks) between two people's heads?
func _can_see(a: Node3D, b: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(ThrowStart.of(a, 1.2), ThrowStart.of(b, 1.2))   # (under a low roof: from under it)
	q.collision_mask = WORLD_LAYER
	var skip := []
	for n in [a, b]:
		if n is CollisionObject3D:
			skip.append(n.get_rid())
	for _i in 6:
		q.exclude = skip
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return true
		var c = hit["collider"]
		if c is Node and world_root and world_root.is_ancestor_of(c):
			return false   # part of the map (a wall, a block): blocked
		skip.append(hit["rid"])   # props and people don't block the shriek
	return true


# Where a demon comes down who is sent to below `over`: on the ground or on a structure, not on props. Never up on what is over their heads, or over
# whatever sends them (`under`): an orb that went off high up on a shelf set them on the deck above, and held them against the underside of it. (Dec 28)
func _comes_down(over: Vector3, under: Array, who: Node3D) -> Vector3:
	var skip: Array = [who] + props + demon_targets()
	for from: Vector3 in under:
		if over.y > from.y + 0.1:
			var roof := _ray(from + Vector3.UP * 0.1, Vector3(from.x, over.y, from.z), skip)
			if not roof.is_empty():
				over.y = minf(over.y, roof["position"].y - 0.02)
	return ground_below(over + Vector3.DOWN * 0.5, skip)


func _affect_demon(node: Node3D, target: Vector3, hatred_drain: float, lockout: float, label: String) -> void:
	spare(node)   # (on their way there: the blast of what hit them doesn't send them off as well)
	if node is BotDemon:
		_set_bot_down(node, target)
	elif net:
		net.affect_node(node, target, hatred_drain, lockout, label)


# A practice bot sent somewhere: set down on the ground there (never slid into a block), and always inside the map's wall.
# (Dec 22: a kick sent it out through the wall, where nobody could find it any more. Online the wall itself stops a demon.)
func _set_bot_down(bot: Node3D, target: Vector3) -> void:
	var k := bot.get_node_or_null("Knock")
	if k:
		k.free()   # (sliding from a shove: that's over)
	var t: String = bot.prop_type
	# it lies the way it lay (knocked over before), or would have come to rest
	bot.global_transform.basis = PropLib.rest_basis(t, bot.global_transform.basis.orthonormalized())
	var b := bot.global_transform.basis
	var half := PropLib.dims(t) * 0.5
	var mid := Vector2(b.y.x, b.y.z) * half.y   # (its middle isn't over its foot when it lies on its side)
	var at := Vector2(target.x, target.z) + mid
	var reach := 0.0   # (how far it sticks out from its middle, square on to the wall or along it)
	var out: Vector2 = EDGE.inward(at.x, at.y)
	for n: Vector3 in [Vector3(out.x, 0.0, out.y), Vector3(-out.y, 0.0, out.x)]:
		reach = maxf(reach, absf(b.x.dot(n)) * half.x + absf(b.y.dot(n)) * half.y + absf(b.z.dot(n)) * half.z)
	var keep: float = reach - EDGE.FACE + 0.05   # (its side a few cm off the wall's face at the nearest)
	if not EDGE.within(at.x, at.y, keep):
		at = EDGE.pull_in(at, keep)
		target = ground_below(Vector3(at.x, target.y + 1.0, at.y), [bot] + props + demon_targets())
	var lift := PropLib.origin_height(t, b)
	bot.set_meta("ground_offset", lift)
	var tw := bot.create_tween()
	tw.tween_property(bot, "global_position", Vector3(at.x - mid.x, target.y + lift, at.y - mid.y), 0.3)


# Could they have it in their sights from where they are? From their own eyes, or from anywhere their camera may be, behind them and
# around, in the open; from a step or two aside as well (they may be a moment further on). Any part of it will do.
const SEEN_FROM := 1.5       # m aside

func _could_aim_at(user: Node3D, prop: Node3D) -> bool:
	var space := get_world_3d().direct_space_state
	var form := str(prop.get_meta("prop_type", ""))
	var size := PropLib.dims(form) * 0.45
	var tall := PropLib.height(form)
	var parts := [Vector3(0, tall * 0.5, 0), Vector3(0, tall * 0.95, 0)]
	for sx: float in [-size.x, size.x]:
		for sz: float in [-size.z, size.z]:
			parts.append(Vector3(sx, tall * 0.85, sz))
			parts.append(Vector3(sx, tall * 0.2, sz))
	parts = parts.map(func(p: Vector3) -> Vector3: return prop.global_transform * p)
	var head := ThrowStart.of(user, ThrowStart.tall(user) * 0.9)
	var over := ThrowStart.of(user, ThrowStart.tall(user) + Player.CAMERA_ABOVE_HEAD)
	var spots := [head, over]
	for i in 8:
		var way := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0)
		spots.append(ThrowStart.reach(space, head, head + way * SEEN_FROM))
		for up: float in [0.0, 0.6, 1.2]:
			spots.append(ThrowStart.reach(space, over, over + way.rotated(way.cross(Vector3.UP).normalized(), up) * Player.THIRD_PERSON_DISTANCE))
	return spots.any(func(from: Vector3) -> bool: return parts.any(func(to: Vector3) -> bool: return ThrowStart.open(space, from, to)))


func _authority_possess(user: Node3D, user_key: int, index: int) -> void:
	if index < 0 or index >= props.size():
		return
	var prop = props[index]
	if not is_instance_valid(prop) or not prop.is_in_group("prop"):
		return   # already possessed by someone, or dissolving
	if prop.get_meta("no_possess", false) or PropLib.through_floor(str(prop.get_meta("prop_type", ""))):
		return   # placed as "can't be possessed", or under the floor (copying its look is fine)
	if user.global_position.distance_to(prop.global_position) > 12.0:
		return
	if user_key > 1 and not _could_aim_at(user, prop):
		print("[decider] no way from there to see a %s: not possessed" % str(prop.get_meta("prop_type", "")))
		return
	var from: Vector3 = user.global_position
	authority_release(user_key, from, user.rotation.y)
	_possessions[user_key] = index
	held_up.taken(prop, user)   # (what stands on it stands on them now)
	broadcast_fx("prop_taken", [index])
	# (whatever leant on it may have nothing to lean on now)
	var was_at: Vector3 = prop.global_position
	get_tree().create_timer(0.3).timeout.connect(func(): _settle_props(was_at))
	broadcast_fx("sparkle", [from, prop.global_position])
	var type_name: String = prop.get_meta("prop_type")
	if user_key <= 1:
		player.become_possessed(type_name, prop.global_position, prop.rotation.y, index)
	else:
		net.tell_possessed(user_key, type_name, prop.global_position, prop.rotation.y, index)
	print("[decider] a demon possessed a %s" % type_name)


# Host: a demon still in the very spot of the Fixed in place prop they took over may hang there (player.gd `hanging`).
func hangs_at(user_key: int, pos: Vector3) -> bool:
	var i: int = _possessions.get(user_key, -1)
	return i >= 0 and i < props.size() and is_instance_valid(props[i]) and PropLib.is_fixed(str(props[i].get_meta("prop_type", ""))) \
			and props[i].global_position.distance_to(pos) < 0.1


# Host / practice: may a demon (user_key) take this form? Not a type that only "can't be copied" props on the map
# have (Sara, Dec 13), unless it is the prop they possess (possessing it is still allowed). A type with no prop of
# its own on the map is left alone (as before).
func copy_allowed(type_name: String, user_key: int) -> bool:
	if type_name == "":
		return true
	if _possessions.has(user_key):
		var pi: int = _possessions[user_key]
		if pi >= 0 and pi < props.size() and is_instance_valid(props[pi]) and str(props[pi].get_meta("prop_type", "")) == type_name:
			return true
	var blocked := false
	for q in props:
		if not is_instance_valid(q) or str(q.get_meta("prop_type", "")) != type_name:
			continue
		if not q.get_meta("no_copy", false):
			return true
		blocked = true
	return not blocked


# Someone left a possessed prop (or was caught in it): the original stays where
# they left it and slowly dissolves.
func authority_release(user_key: int, pos: Vector3, yaw: float) -> void:
	if not _possessions.has(user_key):
		return
	var index: int = _possessions[user_key]
	_possessions.erase(user_key)
	broadcast_fx("prop_shell", [index, pos, yaw])


# Decider only: a blessing hit a cherub. Send it skidding the way the shot was going.
func kick_cherub(cid: int, shot_velocity: Vector3) -> void:
	if not _auth_cherubs.has(cid) or not cherubs.has(cid) or not is_instance_valid(cherubs[cid]):
		return
	var flat := Vector3(shot_velocity.x, 0, shot_velocity.z)
	if flat.length() < 0.1:
		return
	var vel := flat.normalized() * Skills.CHERUB_KICK_SPEED + Vector3.UP * Skills.CHERUB_KICK_UP
	var pos: Vector3 = cherubs[cid].global_position + Vector3.UP * 0.05
	_auth_cherubs[cid]["rested"] = false
	broadcast_fx("cherub_kick", [cid, pos, vel])
	print("[decider] cherub kicked")


# A cherub landed on a bouncy pad: it flies up and off, away from the pad's middle.
func bounce_cherub(cid: int, pad_position: Vector3, up_speed: float) -> void:
	if not _auth_cherubs.has(cid) or not cherubs.has(cid) or not is_instance_valid(cherubs[cid]):
		return
	var c: Node3D = cherubs[cid]
	var flat := Vector3(c.velocity.x, 0, c.velocity.z)
	if flat.length() < CHERUB_PAD_SIDEWAYS:
		var away := Vector3(c.global_position.x - pad_position.x, 0, c.global_position.z - pad_position.z)
		if away.length() < 0.05:
			away = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		flat = away.normalized() * CHERUB_PAD_SIDEWAYS
	var pos: Vector3 = c.global_position + Vector3.UP * 0.05
	_auth_cherubs[cid]["rested"] = false
	broadcast_fx("cherub_kick", [cid, pos, flat + Vector3.UP * up_speed])
	print("[decider] cherub bounced off a bouncy")


# What the top-right icons show: every effect on us right now -> seconds left.
func _my_effects() -> Dictionary:
	var out := {}
	for k in player.powerups:
		if k != "vanish" and k != "heal":
			out[k] = player.powerups[k]
	out["vanish"] = player.vanish_time
	out["burning"] = player.burning
	out["feared"] = player.feared
	out["skill_lock"] = player.skill_lock
	out["scalded"] = player.scalded
	out["blinded"] = player.blinded
	out["exhausted"] = player.exhausted   # (the Hatred Neutralizer's cost)
	return out


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# ---- Hatred for naughtiness ----
# Demons earn a little Hatred for being naughty: angels roasting in their fire,
# their minion fooling an angel, taunting right under an angel's nose.
# The decider (host / practice game) hands it out.
# ---- One-use bouncies ----

# Our own player used one up: the decider tells everyone it's gone.
func _on_bouncy_used(id: int) -> void:
	if is_authority():
		bouncy_used(id, -1)
	elif net:
		net.c_bouncy_used.rpc_id(1, id)


# Decider: a one-use bouncy was used (by this player, or the decider's own).
func bouncy_used(id: int, _by_key: int) -> void:
	if not bouncies.has(id) or not is_instance_valid(bouncies[id]):
		return
	broadcast_fx("bouncy_gone", [id])


# ---- Power-ups (the drops are in powerups.gd) ----

# Everyone the decider can see: [key, body, team]. (Practice: you, and the test demons.)
func team_entries() -> Array:
	if mode == "practice":
		var out := [[0, player, role]]
		var i := 1
		for b in get_tree().get_nodes_in_group("demon"):
			out.append([-i, b, "demon"])
			i += 1
		return out
	return net.team_entries() if net else []


# Decider: someone picked up a power-up.
func give_powerup(user_key: int, kind: String, where: Vector3) -> void:
	if user_key < 0:
		return   # a practice test demon walked over it
	if kind == "fire_burst":
		for e in team_entries():
			if e[0] == user_key:
				spare(e[1])   # (it throws everything round them, not them)
		broadcast_fx("fire_burst", [where])
		var burned := 0
		for e in team_entries():
			if e[2] == "angel" and e[1].global_position.distance_to(where) <= PowerUps.burst_radius():
				burned += 1
				if mode == "practice":
					e[1].burning = maxf(e[1].burning, Skills.fire_linger() * 2.0)
				elif net:
					net.burn_player(e[0], Skills.fire_linger() * 2.0)
		if burned > 0:
			award_hatred(user_key, Skills.NAUGHTY_FIRE_PER_SEC * burned, "your fire burst caught an angel")
		return
	if kind == "heal":
		if mode == "online" and net:
			net.heal_player(user_key)
		return
	if kind == "vanish" and net and net.is_host:
		net.set_vanished(user_key, PowerUps.vanish_time())   # the angels stop hearing about them
	if mode == "practice":
		player.apply_powerup(kind)
	elif net:
		net.give_powerup(user_key, kind)
		if kind == "sense" and net.peers.has(user_key):
			# Everyone sees the little cherub flapping about over their head (Ted, Nov 18: "it's funny!").
			var who: int = net.my_eid if user_key == 1 else net.peers[user_key]["eid"]
			broadcast_fx("sense_cherub", [who, PowerUps.duration("sense")])


# Cherub Sense: a red bubble pulses around you and the horn blares while a demon is close.
func _update_sense_bubble(delta: float) -> void:
	if _sense_bubble == null:
		_sense_bubble = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radial_segments = 32   # (Godot's default is 64 x 32: ~4000 triangles each; Nov 26 audit)
		sm.rings = 16
		sm.radius = 1.0
		sm.height = 2.0
		_sense_bubble.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(1.0, 0.15, 0.1, 0.12)
		_sense_bubble.material_override = mat
		player.add_child(_sense_bubble)
	var held: bool = not SlowGround.fields.is_empty() and mode in ["practice", "online"] and SlowGround.chained(player.role, player.global_position)
	if held and not _in_chains and state != State.ENDED:
		_toast("CHAINED!", 1.2)
	_in_chains = held
	# The cherub over our head, for as long as the power-up lasts.
	var sensing: bool = mode in ["practice", "online"] and player.role == "angel" and player.powerup_left("sense") > 0.0
	if sensing and not is_instance_valid(_sense_cherub):
		_sense_cherub = SenseCherub.new()
		player.add_child(_sense_cherub)
		# (a touch in front, so looking up shows it even in first person)
		_sense_cherub.position = Vector3(0, Bodies.height_for("angel") + SenseCherub.ABOVE_HEAD, -0.25)
	elif not sensing and is_instance_valid(_sense_cherub):
		_sense_cherub.queue_free()
		_sense_cherub = null
	if is_instance_valid(_sense_cherub):
		_sense_cherub.alarmed = player.sense_alarm
	_sense_bubble.visible = player.sense_alarm
	if player.sense_alarm:
		var tt := Time.get_ticks_msec() / 1000.0
		_sense_bubble.scale = Vector3.ONE * Skills.cherub_radius() * (0.6 + 0.4 * absf(sin(tt * 3.0)))
		_sense_bubble.position.y = 0.9
		_sense_sound_time -= delta
		if _sense_sound_time <= 0.0:
			_sense_sound_time = 0.8
			_play("sense")


# Cherub Sense: an angel with it acts like a walking alarm cherub.
var _sense_tick := 0.0


func _check_sense(delta: float) -> void:
	_sense_tick -= delta
	if _sense_tick > 0.0:
		return
	_sense_tick = 0.25
	if mode == "practice":
		if role == "angel" and player.powerup_left("sense") > 0.0:
			var near := false
			for d in demon_targets():
				if d.global_position.distance_to(player.global_position) <= Skills.cherub_radius():
					near = true
			player.sense_alarm = near
	elif net:
		net.check_sense()


func award_hatred(user_key: int, amount: float, reason: String) -> void:
	if mode == "practice" and user_key == 0:
		player.add_hatred(amount, reason)
	elif net and net.is_host:
		net.grant_hatred(user_key, amount, reason)


func angel_nodes() -> Array:
	if mode == "practice":
		return [player] if role == "angel" else []
	return net.angel_nodes() if net else []


func _check_naughty(delta: float) -> void:
	_naughty_tick -= delta
	if _naughty_tick > 0.0 or state != State.HUNTING:
		return
	_naughty_tick = 0.5
	var t := _now()
	for id in _auth_fires.keys():
		var f: Dictionary = _auth_fires[id]
		if t > f["until"]:
			_auth_fires.erase(id)
			continue
		if t < f["lit_at"]:
			continue
		for a in angel_nodes():
			var off: Vector3 = a.global_position - f["pos"]
			if Vector2(off.x, off.z).length() <= f.get("r", Skills.FIRE_RADIUS) and off.y > -0.5 and off.y < 1.5 and _fire_there(id, a.global_position):
				award_hatred(f["owner"], Skills.fire_hatred() * 0.5, "an angel is roasting in your fire")


# ---- Liquid Fire and Blinding Powder (Ted, Dec 17; built Dec 18) ----
# The host / practice game lays the puddles and decides who is in one or walked into a cloud. Nothing sent out says whose
# they are: only where.

func _clear_pools() -> void:
	_pours.clear()
	_puddles.clear()
	_powders.clear()


# One puddle under a pouring demon, if they have gone far enough since the last.
func _pour_tick(key: int) -> void:
	var p: Dictionary = _pours[key]
	var at: Vector3 = p["node"].global_position
	if (p["last"] as Vector3).is_finite() and at.distance_to(p["last"]) < Skills.POUR_STEP:
		return
	var spot := _floor_under(p["node"])
	if at.y - spot.y > Skills.POUR_MAX_DROP:
		return
	var r := Skills.pour_radius() * (Skills.POUR_FIRST if p["n"] == 0 else 1.0)
	_pool_count += 1
	_puddles[_pool_count] = {"pos": spot, "r": r, "until": _now() + Skills.pour_lifetime()}
	broadcast_fx("puddle", [spot, r, Skills.pour_lifetime(), p["n"]])
	p["last"] = at
	p["n"] += 1


func _check_pools(delta: float) -> void:
	if _pours.is_empty() and _puddles.is_empty() and _powders.is_empty():
		return
	var t := _now()
	if not _pours.is_empty():
		var demons := {}
		for e in team_entries():
			if e[2] == "demon":
				demons[e[0]] = true
		for key in _pours.keys():
			# (caught, or gone: no more comes out)
			if t > _pours[key]["until"] or not is_instance_valid(_pours[key]["node"]) or not demons.has(key):
				_pours.erase(key)
			else:
				_pour_tick(key)
	_pool_tick -= delta
	if _pool_tick > 0.0:
		return
	_pool_tick = 0.1
	for d: Dictionary in [_puddles, _powders]:
		for id in d.keys():
			if t > d[id]["until"]:
				d.erase(id)
	if state != State.HUNTING:
		return   # (angels are safe until the hunt starts)
	for e in team_entries():
		if e[2] != "angel" or not is_instance_valid(e[1]):
			continue
		var feet: Vector3 = e[1].global_position
		for id in _puddles:
			if _in_puddle(feet, _puddles[id]):
				if mode == "practice":
					player.scald(Skills.scald_time())
				elif net:
					net.scald_player(e[0], Skills.scald_time())
				break
		for id in _powders:
			var c: Dictionary = _powders[id]
			if t < c["from"] or c["got"].has(e[0]):
				continue
			var chest := feet + Vector3.UP * clampf(c["pos"].y - feet.y, 0.2, 1.5)
			if chest.distance_to(c["pos"]) > c["r"]:
				continue
			c["got"][e[0]] = true
			broadcast_fx("powder_flash", [chest])
			if mode == "practice":
				player.blind(Skills.blind_hold(), Skills.blind_fade())
			elif net:
				net.blind_player(e[0], Skills.blind_hold(), Skills.blind_fade())
			print("[decider] blinding powder went off (%.2f s, then %.2f s to come back)" % [Skills.blind_hold(), Skills.blind_fade()])


func _in_puddle(feet: Vector3, p: Dictionary) -> bool:
	var off: Vector3 = feet - p["pos"]
	return Vector2(off.x, off.z).length() <= p["r"] and off.y > -0.5 and off.y < Skills.POUR_REACH_UP and LiquidFire.burns(self, p["pos"], p["r"], feet)


# Is a Hellfire to be seen there, and not only near enough: not behind a wall, nor on the floor above (fire_lay.gd).
func _fire_there(id: int, feet: Vector3) -> bool:
	var f = fires.get(id)
	return not is_instance_valid(f) or f.burns(feet)


# Decider: is this spot inside a burning Hellfire pool?
func _in_lit_fire(pos: Vector3, t: float) -> bool:
	for id in _auth_fires:
		var f: Dictionary = _auth_fires[id]
		if t < f["lit_at"] or t > f["until"]:
			continue
		var off: Vector3 = pos - f["pos"]
		if Vector2(off.x, off.z).length() <= f.get("r", Skills.FIRE_RADIUS) and off.y > -0.5 and off.y < 1.5 and _fire_there(id, pos):
			return true
	return false


# Our own angel standing in demon fire? (Slowed, blessings burn away.)
func _check_burning() -> void:
	if role != "angel" or state != State.HUNTING:
		return   # angels are safe from fire until the hunt starts
	var me := player.global_position
	for id in fires.keys():
		var f = fires[id]
		if not is_instance_valid(f):
			fires.erase(id)
			continue
		var off: Vector3 = me - f.global_position
		if f.is_lit() and Vector2(off.x, off.z).length() <= f.radius and off.y > -0.5 and off.y < 1.5 and f.burns(me):
			player.burning = maxf(player.burning, Skills.fire_linger())


# The round is over: every cherub stops its alarm on this screen at once (the host's "cherub_alarm" may arrive
# after the round-end message, or not at all once the round's things are cleared).
func _hush_cherubs() -> void:
	for cid in cherubs:
		if is_instance_valid(cherubs[cid]):
			cherubs[cid].alarmed = false
			cherubs[cid].creep = Vector3.ZERO
	for cid in _auth_cherubs:
		_auth_cherubs[cid]["alarmed"] = false


func _check_cherubs(delta: float) -> void:
	_cherub_check -= delta
	if _cherub_check > 0.0 or _auth_cherubs.is_empty():
		return
	_cherub_check = 0.25
	var now := Time.get_ticks_msec() / 1000.0
	# Only live demons during the hunt count. Once the last one is caught the round is over, so every cherub
	# goes quiet straight away (Ted, Nov 27: one kept screaming after the last demon was caught).
	var targets := []
	if state == State.HUNTING:
		for d in demon_targets():
			if is_instance_valid(d) and d.is_inside_tree() and not d.is_queued_for_deletion():
				targets.append(d)
	for cid in _auth_cherubs.keys():
		var c: Dictionary = _auth_cherubs[cid]
		if now > c["until"]:
			_auth_cherubs.erase(cid)
			continue
		var node = cherubs.get(cid)
		if node != null and is_instance_valid(node):
			c["pos"] = node.global_position   # it may have been knocked somewhere
		# Hellfire burns a cherub up if it stays in it (playtest, Nov 26: demons' answer to a cherub).
		if _in_lit_fire(c["pos"], now):
			c["burn"] = c.get("burn", 0.0) + 0.25
			if c["burn"] >= Skills.CHERUB_BURN_TIME:
				_auth_cherubs.erase(cid)
				broadcast_fx("cherub_burn", [cid])
				continue
		else:
			c["burn"] = 0.0
			# Once it comes to rest, tell everyone where it ended up (tiny drift fix).
			if node != null and is_instance_valid(node) and node.is_on_floor() and node.velocity.length() < 0.2 and not c.get("rested", true):
				c["rested"] = true
				broadcast_fx("cherub_kick", [cid, node.global_position, Vector3.ZERO])
		var near := false
		var closest := Vector3.ZERO      # from the cherub to the nearest demon it can sense
		var closest_dist := INF
		for d in targets:
			var dist: float = d.global_position.distance_to(c["pos"])
			if dist <= Skills.cherub_radius():
				near = true
				if dist < closest_dist:
					closest_dist = dist
					closest = d.global_position - c["pos"]
		if near != c["alarmed"]:
			c["alarmed"] = near
			broadcast_fx("cherub_alarm", [cid, near])
			if near:
				print("[decider] cherub alarm: demon nearby")
		# An alarmed cherub creeps toward that demon. Only tell everyone when its
		# heading really changes, not four times a second.
		var creep := Vector3.ZERO
		closest.y = 0.0
		if near and closest.length() > Skills.CHERUB_CREEP_STOP:
			creep = closest.normalized() * Skills.CHERUB_CREEP_SPEED
		var old: Vector3 = c.get("creep", Vector3.ZERO)
		if creep.is_zero_approx() != old.is_zero_approx() or (not creep.is_zero_approx() and creep.angle_to(old) > 0.2):
			c["creep"] = creep
			if creep.is_zero_approx():
				c["rested"] = false      # when it has stopped, tell everyone exactly where
			broadcast_fx("cherub_creep", [cid, creep])


# ---------- effects everyone sees ----------

# Show an effect here and on everyone else's screen. `except_key` is the player
# who caused it: they already drew their own orb, so they don't get a copy.
func broadcast_fx(kind: String, args: Array, except_key := -1) -> void:
	# Orbs and books: the decider's own real projectile is already flying here.
	var real_one_here := kind == "orb" or kind == "scripture"
	if not real_one_here and (net == null or net.only_to == 0) and not _dark_here(kind):
		fx(kind, args)
	if net and net.is_host:
		net.send_fx(kind, args, except_key)


# The same for a sound that dies out `reach` m from args[0]: only whoever is near enough to hear it is sent it. `except_key`: whoever did it
# hears it in their own way (0 or 1: us, here).
func broadcast_near(kind: String, args: Array, reach: float, except_key := -1) -> void:
	if not except_key in [0, 1] and not _dark_here(kind):
		fx(kind, args)
	if net and net.is_host:
		net.send_fx_near(kind, args, reach, except_key)


# For one of us alone.
func fx_for(key: int, kind: String, args: Array) -> void:
	if key in [0, 1]:
		fx(kind, args)
	elif net and net.is_host:
		net.send_fx_to(key, kind, args)


# Host: our own screen is as dark as a guest's while the demons hide (net_game.gd kept_from).
func _dark_here(kind: String) -> bool:
	return net != null and net.is_host and net.kept_from(1, kind)


func _fx_parent() -> Node:
	return round_root if round_root else self


func fx_parent() -> Node:
	return _fx_parent()


# An effect only one team may see (their power-ups).
func team_fx(team: String, kind: String, args: Array) -> void:
	if role == team:
		fx(kind, args)
	if net and net.is_host:
		net.send_fx_team(team, kind, args)


func puff_at(pos: Vector3, color: Color, size: float) -> void:
	Effects.puff(_fx_parent(), pos, color, size)


# (what a skill or a power-up shows and sounds like is skill_fx.gd's: the Tutorial shows the very same)
func fx(kind: String, args: Array) -> void:
	if kind in SkillFx.KINDS:
		SkillFx.show(self, kind, args)
		return
	match kind:
		"kaboom":
			kaboom_fx(args[0])
		"firework":
			if args.size() >= 2 and args[0] is Vector3 and args[1] is String:
				firework_fx(args[0], args[1])
		"guise":   # (a borrowed skin comes off: Skin Swap)
			if args[0] is Vector3:
				Effects.transform_poof(_fx_parent(), args[0], Bodies.height_for("demon"))
		"hound":   # (a demon goes down on all fours: hound_form.gd. Our own: player.gd)
			if args[0] is Vector3:
				Effects.transform_poof(_fx_parent(), args[0], Bodies.height_for("demon"))
				HoundForm.growl(_fx_parent(), args[0])
			if net and net.remotes.has(int(args[1])) and net.remotes[int(args[1])].role == "demon":
				net.remotes[int(args[1])].hounds(float(args[2]))
		"hover":   # (an angel flaps for dear life: hover_flap.gd. Our own we know of: player.gd)
			if net and net.remotes.has(int(args[0])) and net.remotes[int(args[0])].role == "angel":
				net.remotes[int(args[0])].hovers(float(args[1]))
		"bouncy_gone":
			if bouncies.has(args[0]) and is_instance_valid(bouncies[args[0]]):
				Effects.puff(_fx_parent(), bouncies[args[0]].global_position + Vector3.UP * 0.4, Color(1.0, 0.85, 0.4, 0.8), 1.0)
				bouncies[args[0]].use_up()
			bouncies.erase(args[0])
		"powerup":
			powerups.show_item(args[0], args[1], args[2], args[3] if args.size() > 3 else args[2],
					float(args[4]) if args.size() > 4 else PowerUps.LIFETIME)
		"powerup_gone":
			powerups.hide_item(args[0], args[1])
		"cherub":
			var c: CharacterBody3D = Cherub.new()
			c.cherub_id = args[0]
			_fx_parent().add_child(c)
			c.launch(args[1], args[2] if args.size() > 2 else Vector3.ZERO)
			# (thrown right at a wall it starts inside its thrower, who mustn't push it on through)
			for a in ([player] if player.role == "angel" else []) + (net.remotes.values() if net else []):
				if is_instance_valid(a) and a.role == "angel" and Vector2(a.global_position.x - args[1].x, a.global_position.z - args[1].z).length() < 0.65:
					c.add_collision_exception_with(a)
			cherubs[args[0]] = c
			if mode != "online" or (net and net.is_host):
				c.on_kick = kick_cherub
				c.on_bounce = bounce_cherub
		"cherub_kick":
			if cherubs.has(args[0]) and is_instance_valid(cherubs[args[0]]):
				cherubs[args[0]].launch(args[1], args[2])
		"cherub_creep":
			if cherubs.has(args[0]) and is_instance_valid(cherubs[args[0]]):
				cherubs[args[0]].creep = args[1]
		"cherub_alarm":
			if cherubs.has(args[0]) and is_instance_valid(cherubs[args[0]]):
				cherubs[args[0]].alarmed = args[1]
		"cherub_burn":
			if cherubs.has(args[0]) and is_instance_valid(cherubs[args[0]]):
				var where: Vector3 = cherubs[args[0]].global_position
				Effects.puff(_fx_parent(), where + Vector3.UP * 0.4, Color(0.25, 0.22, 0.2, 0.85), 1.4)
				Effects.puff(_fx_parent(), where + Vector3.UP * 0.6, Color(1.0, 0.5, 0.1, 0.8), 0.9)
				cherubs[args[0]].queue_free()
			cherubs.erase(args[0])
		"shrine":
			if shrine:
				shrine.flare()
		"orb":
			_spawn_orb(args[0], args[1], true)
		"scripture":
			_spawn_scripture(args[0], args[1], true, str(args[2]) if args.size() > 2 else "")
		"fire":
			var f: Node3D = Fire.new()
			f.from = args[1]
			f.vel = args[2]
			f.to = args[3]
			f.flight_time = args[4]
			if args.size() >= 7:
				f.radius = clampf(float(args[5]), 0.2, 8.0)
				f.life_time = clampf(float(args[6]), 0.5, 30.0)
			f.add_to_group("hellfire")   # (snow_tracks.gd: it melts the snow)
			_fx_parent().add_child(f)
			fires[args[0]] = f
		"knock":
			_knock_here(int(args[0]), args[1])
		"hoop":
			var cheer := _fx_parent().get_node_or_null("HoopCheer")
			if cheer != null and args.size() >= 2 and args[0] is Vector3 and args[1] is int:
				cheer.told(args[0], args[1])
		"jingle":
			if net == null or not net.knocked_there(int(args[0]), args[1], int(args[2])):   # (somebody disguised: heard as they are seen to go)
				Works.jingle(_fx_parent(), int(args[0]), args[1], int(args[2]))
		"shoved":
			if net and args.size() >= 2 and args[0] is Vector3 and args[1] is Vector3:
				net.shoved_there(args[0], args[1])
		"portal":
			_portal_fx(int(args[0]))
		"prop_rest":
			_prop_rest_here(int(args[0]), args[1], float(args[2]), float(args[3]) if args.size() > 3 else -1.0)
		"prop_fall":
			_prop_fall_here(int(args[0]), args[1], float(args[2]))
		"sense_cherub":
			# An angel picked up Cherub Sense: hang a cherub over their head.
			if net and net.remotes.has(args[0]):
				var r: Node3D = net.remotes[args[0]]
				var old := r.get_node_or_null("SenseCherub")
				if old:
					old.free()
				var c: Node3D = SenseCherub.new()
				c.name = "SenseCherub"
				c.life = clampf(float(args[1]), 0.0, 30.0)
				r.add_child(c)
				c.position.y = Bodies.height_for("angel") + SenseCherub.ABOVE_HEAD
				print("[fx] a cherub over an angel's head")
		"book_steer":
			# The host's book turned toward a demon: our copy follows the same curve.
			var b = _books.get(str(args[0]))
			if b != null and is_instance_valid(b) and b.visual_only:
				b.global_position = args[1]
				b.velocity = args[2]
		"vortex":
			_vortex_fx(args)
		"glass":
			_glass_fx(args[0])
		"act":
			# another player's dash: their body throws the punch on our screen too
			var actor = net.remotes.get(int(args[0])) if net else null
			if actor != null and is_instance_valid(actor) and actor.get("_visual") != null and is_instance_valid(actor._visual) \
					and actor._visual.has_method("play_first"):
				actor._visual.play_first(player.DASH_ANIMS, 0.6)
		"vortex_caught":
			var vc = _vortices.get(int(args[0]))
			if vc != null and is_instance_valid(vc):
				vc.set_caught(bool(args[1]))
		"sparkle":
			Effects.sparkle_trail(_fx_parent(), args[0], args[1])
		"prop_taken":
			_set_prop_taken(args[0])
		"prop_shell":
			_make_shell(args[0], args[1], args[2])


# What SkillFx tells us of: a stomp that came down from too low, for whoever did it...
func _too_low(where: Vector3) -> void:
	if role == "angel" and is_instance_valid(player) and player.global_position.distance_to(where) < 1.5 and state != State.ENDED:
		_toast("Too low to stomp: come down %d m or more." % roundi(Skills.stomp_min_drop()), 1.5)


# ...and the Fear skill's shriek, for whoever is near enough.
func _shriek(where: Vector3) -> void:
	if player.global_position.distance_to(where) < 35.0:
		_play("fear")


# Host: how the props differ from the fresh layout right now (taken by demons, or
# moved by vacuums), so someone joining mid-round sees the same thing as everyone. (One that was knocked about and rides a belt now:
# where it is at this moment, and which moment that is.)
func prop_state() -> Array:
	var gone := []
	var moved := []
	var now: float = Rides.host_now()
	for i in props.size():
		var prop = props[i]
		var on: Array = Rides.rides_now(get_tree(), prop, now) if is_instance_valid(prop) and prop.has_meta("rides_from") else []
		if not is_instance_valid(prop) or not prop.is_in_group("prop"):
			gone.append(i)
		elif not on.is_empty():
			moved.append([i, on[0].origin, on[0].basis, prop.get_meta("ground_offset", 0.0), now])
		elif prop.has_meta("moved_basis"):
			moved.append([i, prop.get_meta("moved_to"), prop.get_meta("moved_basis"), prop.get_meta("ground_offset", 0.0)])
		elif prop.has_meta("moved_to"):
			moved.append([i, prop.get_meta("moved_to")])
	if moved.any(func(m: Array) -> bool: return m.size() > 4):   # (what rides on other goods after those)
		moved.sort_custom(func(a: Array, b: Array) -> bool:
			var by: int = Rides.how_high(get_tree(), props[a[0]]) - Rides.how_high(get_tree(), props[b[0]])
			return by < 0 or by == 0 and a[0] < b[0])
	return [gone, moved]


func apply_prop_state(gone: Array, moved: Array) -> void:
	for i in gone:
		_set_prop_taken(int(i))
	for m in moved:
		var i := int(m[0])
		if i >= 0 and i < props.size() and is_instance_valid(props[i]):
			if m.size() >= 4:
				_prop_rest_here(i, Transform3D(m[2], m[1]), float(m[3]), float(m[4]) if m.size() > 4 else -1.0)
			else:
				props[i].global_position = m[1]


func _set_prop_taken(index: int) -> void:
	if index < 0 or index >= props.size() or not is_instance_valid(props[index]):
		return
	var prop: Node3D = props[index]
	_stop_knock(prop)
	prop.visible = false
	prop.remove_from_group("prop")
	for c in prop.get_children():
		if c is CollisionShape3D:
			c.disabled = true


# The abandoned original: back where the demon left it, solid (shots just hit it,
# no damage), can't be transformed into or possessed again, fading away.
func _make_shell(index: int, pos: Vector3, yaw: float) -> void:
	if index < 0 or index >= props.size() or not is_instance_valid(props[index]):
		return
	var prop: Node3D = props[index]
	_stop_knock(prop)
	if _blast_just(pos):
		return   # (it blew up, or burst: nothing of it is left behind to fade away in the middle of that)
	Rides.let_go(get_tree(), prop)
	prop.global_position = pos
	prop.rotation = Vector3(0.0, yaw, 0.0)   # back upright, even if it had been knocked over
	Rides.came_to_rest(get_tree(), prop, prop.global_transform, Rides.host_now())   # (left on a belt it fades away on it)
	prop.visible = true
	for c in prop.get_children():
		if c is CollisionShape3D:
			c.disabled = false
	# Whoever just left it is standing inside it: let them walk straight out
	# instead of being stuck until it fades. (Everyone else still bumps into it.)
	if player and prop is PhysicsBody3D and player.global_position.distance_to(pos) < 3.0:
		player.let_past(prop)
	Effects.dissolve(prop, 6.0)


# ---------- too big for a hatch (Dec 25: rides.gd) ----------
# What a belt takes to a wall it doesn't fit through waits there, and those behind it don't. So it is shoved off sideways: a real prop and a
# demon who looks like one by the same push. Word of a demon takes a moment to come and the push a moment to get there, so real ones
# aren't pushed the very moment either: each time after a wait of its own, and what the way there and back takes comes off a demon's,
# with what the others see them late by. All first guesses.
const PUSH_OFF := 4.0          # m/s at least, whatever it weighs (from the far side of the belt more: as far as it has to slide)
const PUSH_OFF_AFTER := 0.45   # s it waits at least (with less, a lone demon 200 ms away left visibly later than a real one)...
const PUSH_OFF_SPREAD := 0.35  # ...and up to this much more
const SEEN_LATE := 0.15        # s: a player's own moves are drawn so late on the others' screens (remote_player.gd INTERP_DELAY, and the relay)
# Something lies there already (Dec 26: the second crate shoved off at a hatch ended up inside the first, or on top of it): which way does it go
# instead? [how far from straight off, back the way the belt comes (radians; PI: to the other side), how much harder], the first that ends
# in a free spot.
const PUSH_WAYS := [[0.0, 1.0], [0.7, 1.4], [0.45, 1.4], [0.6, 1.8], [0.85, 1.8], [0.3, 1.8], [1.2, 1.5], [1.1, 2.0], [0.6, 2.3], [PI, 1.0], [PI - 0.6, 1.2]]
const PUSH_WORKED := 1.0       # s off every belt: then it got there, and what is in its way the next time is another matter
var _belts_in := 0.0
const PUSH_NEXT := 1.2         # s after one the next near it is, at least (and up to PUSH_OFF_SPREAD more): by then that one lies where it lies
const PUSH_NEAR := 3.0         # m: one hatch
var _pushed_off := {}          # who -> [how often this round, how often running, for how long off every belt by now (s), ways looked at for the next, when it was seen to go, where, is there room that way, since when its turn is due]

# One of them, on its way out, was pushed into what just came up beside it, and both came to rest with their middles over the rail (Dec 26). That
# doesn't carry them and they aren't past it either: there they stayed for good, in front of the hatch and in each other. So whatever
# lies there is pushed on like those at the wall, once it has lain still for as long as they wait: only where things are pushed off, so
# one the map has standing on a rail anywhere else stays there. What a demon looks like and what it is are the same to this, too.
const ON_RAIL_STILL := 0.02    # m
const HATCH_APART := 1.0       # m
var _hatches := []             # where things have been pushed off this round: [[ride, where], ...]
var _on_rail := {}             # who lies on a rail there -> [where its middle is, since when by the ride's own time]


func _check_belts(delta: float) -> void:
	_belts_in -= delta
	if _belts_in > 0.0 or state not in [State.HIDING, State.HUNTING]:
		return
	_belts_in = 0.05
	var belts: Array = Rides.with_paths(get_tree())
	for id: int in _pushed_off:
		var p: Array = _pushed_off[id]
		if int(p[1]) == 0:
			continue
		var who := instance_from_id(id) as Node3D
		var on: bool = who != null and _on_rail.has(id) or who != null and belts.any(func(r) -> bool: return r.part_at(who.global_position, Rides.host_now()) > -2)
		p[2] = 0.0 if on else p[2] + 0.05
		if p[2] > PUSH_WORKED:
			p[1] = 0
	var waiting := []
	for r in belts:
		for p: Node in r.left_in_the_air():
			_fall_off(p)
		for h: Array in r.held_props():
			if h[0].is_in_group("prop") or h[0] is BotDemon:   # (not what is left of one that somebody was)
				waiting.append([r, h[0], Rides.type_of(h[0]), h[1], 0.0])
		for h: Array in _held_disguises(r):
			waiting.append([r] + h)
	var t: float = Rides.host_now()
	waiting.append_array(_lying_on_rails(t))
	var next := _whose_turn(waiting, t)
	if not next.is_empty():
		_push_off(next, t)


# What it stood on is gone: from where it is it falls as anything does that is shoved off something (knock.gd), and rides on where it lands.
func _fall_off(prop: Node) -> void:
	if prop.is_in_group("prop"):
		knock_prop(int(prop.get_meta("prop_index", -1)), Vector3.ZERO)
	elif prop is BotDemon:
		_shove_disguise(prop, Vector3.ZERO)


# Who waits there as a prop: [[who, as what, for how long by the ride's time, how much sooner a push has to leave to be seen in time]].
# (On that very ride, not only over it. Dec 27: a merry-go-round right under a hatch was asked how far it is to the edge of its belt, and whoever waited
# up there was never shoved off.)
func _held_disguises(r: Node3D) -> Array:
	var out: Array = net.held_disguises(r) if mode == "online" and net != null else []
	var late := SEEN_LATE if mode == "online" else 0.0
	if player.possessed_type != "" and player.ride_held > 0.0 and player._shove == null and r.on_its_floor(player.global_position, player.path_t):
		out.append([player, player.possessed_type, player.ride_held, late])
	if is_instance_valid(player.minion) and is_authority() and player.minion.form != "" and player.minion.ride_held > 0.0 and r.on_its_floor(player.minion.global_position, player.minion.path_t):
		out.append([player.minion, player.minion.form, player.minion.ride_held, late])
	return out


# Who lies on a rail near a hatch, as `waiting` has them, and how far out.
func _lying_on_rails(t: float) -> Array:
	var out := []
	var lie := {}
	var all := []
	if not _hatches.is_empty():
		all = props.filter(func(p) -> bool: return is_instance_valid(p) and p.is_in_group("prop"))
		all.append_array(demon_targets())
		if mode != "online":
			all.append(player)
			if is_instance_valid(player.minion):
				all.append(player.minion)
	for h: Array in _hatches:
		var r = h[0]
		if not is_instance_valid(r):
			continue
		var spot: Vector3 = h[1]
		for who: Node3D in all:
			var id := who.get_instance_id()
			if who.global_position.distance_squared_to(spot) > PUSH_NEAR * PUSH_NEAR or lie.has(id):
				continue
			var solid := _solid_of(who)
			if solid.is_empty() or PropLib.is_fixed(solid[2]):
				continue
			var mid: Vector3 = solid[1].origin
			if not r.on_its_rail(mid, mid.y - PropLib.half_tall(solid[2], solid[1].basis)):
				continue
			var own: float = r.own(t)
			var was: Array = _on_rail.get(id, [])
			lie[id] = was if not was.is_empty() and mid.distance_to(was[0]) <= ON_RAIL_STILL else [mid, own]
			if own > lie[id][1]:
				out.append([r, who, solid[2], own - lie[id][1], net.push_takes(who) if mode == "online" and net != null else 0.0, absf(Rides.ConveyorBelt.EDGE - r.to_edge(mid))])
	_on_rail = lie
	return out


# Whose turn is it to be looked at, of all who wait: [[ride, then as _held_disguises has them], ...]? One each time, however many there are
# (Dec 26: each of them had its own try in the same picture, and with two dozen waiting that took up to 69 ms). At each hatch it is whoever
# has been there longest, and between the hatches whoever has been waiting longest for a look. Real or not makes no difference, but that
# a demon's push leaves as much sooner as it takes to be seen. [] when it is nobody's.
func _whose_turn(waiting: Array, t: float) -> Array:
	var all := waiting.filter(func(w: Array) -> bool: return not PropLib.is_fixed(w[2]))
	var out := func(w: Array) -> float: return w[5] if w.size() > 5 else 0.0   # (on the rail: in the way of the others, and the one furthest out of all of them)
	all.sort_custom(func(a: Array, b: Array) -> bool:
		var by: float = out.call(a) - out.call(b)
		return by > 0.0 or by == 0.0 and (a[3] > b[3] or a[3] == b[3] and _spread(a[1]) < _spread(b[1])))
	var went := _pushed_off.values().filter(func(p: Array) -> bool: return absf(t - p[4]) < PUSH_NEXT + PUSH_OFF_SPREAD)
	var first := []
	var turn := []
	for w: Array in all:
		var at: Vector3 = w[1].global_position
		var p := _pushes_of(w[1])
		var after := PUSH_NEXT + _spread(w[1]) - float(w[4])
		var behind := first.any(func(f: Vector3) -> bool: return f.distance_to(at) < PUSH_NEAR)
		if not behind:
			first.append(at)
		if behind or went.any(func(o: Array) -> bool: return t - o[4] < after and at.distance_to(o[5]) < PUSH_NEAR):
			p[3] = 0   # (by its turn other things may lie there)
			p[6] = false
			p[7] = INF
		elif p[6] and not _its_time(w, t):
			p[7] = INF
		else:
			p[7] = minf(p[7], t)
			if turn.is_empty() or p[7] < _pushes_of(turn[1])[7]:
				turn = w
	if not turn.is_empty():
		_pushes_of(turn[1])[7] = t
	return turn


func _pushes_of(who: Node3D) -> Array:
	return _pushed_off.get_or_add(who.get_instance_id(), [0, 0, 0.0, 0, -INF, Vector3.ZERO, false, INF])


# (of its own, another each time)
func _spread(who: Node3D) -> float:
	return PUSH_OFF_SPREAD * fposmod(sin(who.get_instance_id() % 1009 * 12.9898 + int(_pushes_of(who)[0]) * 78.233) * 43758.5453, 1.0)


# Will it have waited long enough, by the ride's time, when a push that leaves now is seen?
func _its_time(w: Array, t: float) -> bool:
	return w[3] + w[0].own(t + w[4]) - w[0].own(t) >= PUSH_OFF_AFTER + _spread(w[1])


func _has_pushed(w: Array, t: float) -> void:
	var p := _pushes_of(w[1])
	var at: Vector3 = w[1].global_position
	if not _hatches.any(func(h: Array) -> bool: return is_same(h[0], w[0]) and at.distance_to(h[1]) < HATCH_APART):
		_hatches.append([w[0], at])
	_pushed_off[w[1].get_instance_id()] = [int(p[0]) + 1, int(p[1]) + 1, 0.0, 0, t + w[4], w[1].global_position, false, INF]


func _push_off(w: Array, t: float) -> void:
	var r: Node3D = w[0]
	var who: Node3D = w[1]
	var type_name: String = w[2]
	var p := _pushes_of(who)
	# (outward from the belt; it didn't get off that way three times running: something is in the way there)
	var inward := int(p[1]) % 4 == 3
	var way_off: Array = PUSH_WAYS[int(p[3]) % PUSH_WAYS.size()]
	var speed: float = maxf(PUSH_OFF, sqrt(2.0 * Knock.FRICTION * maxf(r.to_edge(who.global_position, inward != (way_off[0] > PI * 0.5)) + 0.1, 0.0) + 1.0))
	# (where will it lie? One way is looked at each time it is its turn: to work it out takes some ms. No room anywhere: straight off)
	var beside := _lying_about(r, who)
	var way: Vector3 = r.outward(who.global_position).rotated(Vector3.UP, way_off[0] if inward else -way_off[0])
	var push: Vector3 = (way * (-speed if inward else speed) * way_off[1] * PropLib.shove_mass(type_name) / GameRules.f("knock")).limit_length(30.0)   # (knock_prop's and s_shoved's own limit: the same for both)
	# (nothing lies there: no need to look, but at one that would fall along the belt instead of off it, and ride on)
	var stands: Transform3D = _solid_of(who)[1]
	if int(p[3]) < PUSH_WAYS.size() and (not beside.is_empty() or Knock.goes_aside(type_name, stands.basis, push.normalized())) \
			and not _room_there(r, type_name, beside, Knock.tried(round_root, who, type_name, stands, push)):
		p[3] += 1
		return
	p[6] = true
	if not _its_time(w, t):
		return
	_has_pushed(w, t)
	if who.is_in_group("prop"):
		knock_prop(int(who.get_meta("prop_index", -1)), push)
		return
	_shove_disguise(who, push)


# What is near it and not on the belt, [what _solid_of says of it, ...]: somebody who looks like a thing is in the way as a real one is.
# (Nor on its rail, in front of the hatch: that has to go as well.)
func _lying_about(r: Node3D, who: Node3D) -> Array:
	var out := []
	var at := who.global_position
	var others := props.filter(func(p) -> bool: return is_instance_valid(p) and p.global_position.distance_squared_to(at) < 64.0 and p.is_in_group("prop"))
	others.append_array(demon_targets())
	if mode != "online":
		others.append(player)
		if is_instance_valid(player.minion):
			others.append(player.minion)
	for o: Node3D in others:
		if o != who and o.global_position.distance_squared_to(at) < 64.0 and r.part_at(o.global_position, Rides.host_now()) < -1 and not _on_rail.has(o.get_instance_id()):
			var solid := _solid_of(o)
			if not solid.is_empty():
				out.append(solid)
	return out


# Does it end on the ground, off the belt, and in none of `others`? (`ends`: knock.gd tried)
func _room_there(r: Node3D, type_name: String, others: Array, ends: Array) -> bool:
	var at: Transform3D = ends[0]
	var out: Vector3 = at.basis.inverse() * r.outward(at.origin)
	var half := (out.abs() * PropLib.dims(type_name)).dot(Vector3.ONE) * 0.5 - 0.04   # (how far it sticks out toward the belt)
	if not ends[1] is Node or ends[1].is_in_group("prop") or ends[2] or minf(r.to_edge(at.origin), r.to_edge(at.origin, true)) > -half:
		return false
	return others.all(func(o: Array) -> bool: return not PropLib.boxes_meet(PropLib.dims(type_name), at, PropLib.dims(o[2]), o[1], 0.04))


# What somebody or something looks like, as a thing: [its shape, its middle and how it is turned, what it is]; [] in their own body.
func _solid_of(who: Node3D) -> Array:
	var t: Variant = who.get("form") if who.get("form") != null else who.get("possessed_type")
	if t == null:
		t = Rides.type_of(who)
	if not PropLib.TYPES.has(t):
		return []
	return (who.solid_shape() if who.has_method("solid_shape") else PropLib.solid_shape(t, who.global_transform, Transform3D.IDENTITY)) + [t]


# The vortex drags nearby props toward its middle (vortex.gd moves them every frame). Every computer runs the
# same math on the same starting positions, so every screen ends up identical.
func _pull_props(center: Vector3, v: Node3D) -> void:
	var near := []
	for prop in props:
		if not is_instance_valid(prop) or not prop.is_in_group("prop"):
			continue
		if not Vortex.in_reach(prop.global_position - center) or PropLib.is_fixed(prop.get_meta("prop_type", "")):
			continue
		var knock: Node = prop.get_node_or_null("Knock")
		if knock and knock.is_physics_processing():
			continue   # mid-slide: knock.gd has it
		near.append(prop)
		prop.set_meta("moved_to", Vortex.final_position(center, prop.global_position))   # (for anyone joining later)
	# (the lowest first, as it lets go of them in that order: on a belt what stands on another then finds that riding. Dec 26: listed before
	# it, it hung in the air there. An orb leaves all of them as high as they were)
	var low := func(p: Node3D) -> float: return p.global_position.y - PropLib.origin_height(str(p.get_meta("prop_type", "")), p.global_basis)
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return low.call(a) < low.call(b))
	v.pull(near)
	v.dropped = _vortex_dropped


# ...and it has let go of one. On a belt it goes on by that, on every screen from the host's place and moment. Pulled off a belt it hangs as
# high beside it as it stood, where a demon is set down on the ground: so there it falls, wherever the host has it (Dec 26; on a map with no
# belt and no wheel nothing falls, as ever).
var _let_go_at := []           # where it has let go of things in this very step

func _vortex_dropped(prop: Node3D) -> void:
	var t: float = Rides.host_now()
	var rides: bool = Rides.came_to_rest(get_tree(), prop, prop.global_transform, t)
	if not rides and Rides.with_paths(get_tree()).is_empty():
		return
	var offset := PropLib.origin_height(str(prop.get_meta("prop_type", "")), prop.global_basis)
	if rides or is_authority():
		prop.set_meta("ground_offset", offset)
	if not is_authority():
		return
	if not rides:
		prop.set_meta("moved_to", prop.global_position)
		prop.set_meta("moved_basis", prop.global_basis)
		if _let_go_at.is_empty():
			_settle_let_go.call_deferred()
		_let_go_at.append(prop.global_position)
	prop_rested(int(prop.get_meta("prop_index")), prop.global_transform, offset, t if rides else -1.0)


# (one look does for all that lie near each other: _settle_props takes in 3 m)
func _settle_let_go() -> void:
	var looked := []
	for p: Vector3 in _let_go_at:
		if looked.all(func(q: Vector3) -> bool: return p.distance_to(q) > 2.5):
			looked.append(p)
			_settle_props(p)
	_let_go_at.clear()


# ---------- loose props: shoving them about (see knock.gd) ----------

const PROP_SWAT := 3.0          # a melee swing that hits furniture instead of a demon (first guess)
const PROP_KICK := 7.0          # Holy Kick with no demon in reach (first guess)
const BLESSING_SHOVE := 0.05    # share of a blessing's speed that shoves a prop (first guess)
const STOMP_PUSH := 2.0         # m a Cloud Stomp shoves the demons it hurts (first guess)
const STOMP_STUN := 1.0         # s the demons it hurts can't use skills ("STUNNED!", Sara, Nov 25; first guess)
static var StompSounds: GDScript:
	get:
		if StompSounds == null:
			StompSounds = load("res://scripts/stomp_sounds.gd")
		return StompSounds
static var FxWarmup: GDScript:
	get:
		if FxWarmup == null:
			FxWarmup = load("res://scripts/fx_warmup.gd")
		return FxWarmup


const BUMP_MOST := 10.0         # as hard as anybody shoves what they run into...
const SHOVE_MOST := 30.0        # ...and as hard as anything is ever shoved: a blast, or a prop that slides into it


# We ran into a loose prop or a disguised demon. Practice: shove it now. Online: ask the host.
func _on_player_bumped(thing: Node, push: Vector3) -> void:
	if mode == "practice":
		bump(thing, push, player, SHOVE_MOST if player.goes_with_a_shove() else BUMP_MOST)
	elif net and net.in_round_now():
		if thing.is_in_group("prop") and thing.has_meta("prop_index"):
			net.request_bump(int(thing.get_meta("prop_index")), -1, push)
		elif thing.get("eid") != null:
			net.request_bump(-1, int(thing.eid), push)
		elif thing == player.minion:
			net.request_bump(-1, net.OWN_DECOY, push)


# Our decoy walks into something, as we would; or it goes with a shove and slides into it: on that push goes, as from the real prop it looks
# like (knock.gd _shove_other).
func _on_minion_bumped(thing: Node, push: Vector3) -> void:
	if is_authority():
		bump(thing, push, player.minion, SHOVE_MOST if player.minion.goes_with_a_shove() else BUMP_MOST)
	elif net and net.in_round_now():
		if thing.is_in_group("prop") and thing.has_meta("prop_index"):
			net.request_bump(int(thing.get_meta("prop_index")), -1, push, true)
		elif thing.get("eid") != null:
			net.request_bump(-1, int(thing.eid), push, true)
		elif thing == player:
			net.request_bump(-1, net.my_eid, push, true)


# Host / practice: someone ran into something. A prop slides, goes over or rolls off (knock.gd), and a demon disguised as
# that kind of prop goes by the very same code, so the two can't be told apart (Dec 22: it used to be sent to a spot worked
# out here, and hopped on top of itself, or stood still).
# `most`: a prop that slides into another gives it more than anybody who runs into it (Dec 26: somebody disguised as a fridge gave 10 where the
# real one gave 14, and a crate went 1.8 m from him and 2.2 from it).
func bump(thing: Node, push: Vector3, by: Node, most := BUMP_MOST) -> void:
	if not is_authority() or not is_instance_valid(thing):
		return
	push = push.limit_length(most)
	var by_angel: bool = by != null and str(by.get("role")) == "angel"   # (an angel moves heavy things more easily)
	if thing.is_in_group("prop") and thing.has_meta("prop_index"):
		knock_prop(int(thing.get_meta("prop_index")), push * (PropLib.angel_shove(str(thing.get_meta("prop_type", ""))) if by_angel else 1.0))
		return
	var form := _loose_form(thing)
	if form == "" or thing == by:
		return
	_shove_disguise(thing, push * (PropLib.angel_shove(form) if by_angel else 1.0))


# What loose prop somebody looks like, "" if they don't (a demon disguised as a fixed-in-place prop doesn't budge either).
func _loose_form(thing: Node) -> String:
	var form := ""
	for field in ["form", "prop_type", "possessed_type"]:   # (someone else, a practice bot, or us)
		if thing.get(field) != null:
			form = str(thing.get(field))
			break
	return "" if form in ["", "<null>"] or not PropLib.TYPES.has(form) or PropLib.is_fixed(form) else form


# Host / practice: off goes somebody disguised as a loose prop, by the prop's own code.
func _shove_disguise(thing: Node, push: Vector3) -> void:
	_tell_shove(thing, push.limit_length(SHOVE_MOST))
	if push != Vector3.ZERO:
		_jingle_of(thing)
	_send_off(thing, push)


func _send_off(thing: Node, push: Vector3) -> void:
	push = push.limit_length(SHOVE_MOST)   # (as knock_prop)
	var on_it: Array = Rides.standing_on(get_tree(), thing) if push != Vector3.ZERO else []
	if net != null and net.only_to != 0:
		pass   # (so far it is only told: net_game.gd _touched)
	elif thing is BotDemon:
		thing.lie_still()
		Knock.on(self, thing, -1, true).hit(push)
	elif is_instance_of(thing, Minion):
		thing.shove(push)   # (our own decoy)
	elif net:
		if not net.shove_minion(thing, push):   # (somebody else's: their game has it)
			net.shove_node(thing, push)
	elif thing == player:
		player.shove(push)   # (practice: only the tests shove us)
	for o: Node in on_it:
		_fall_off(o)


# Host / practice (Ted, Nov 29: "if someone designs a map, and they place a prop in mid-air, unless they check
# the Fixed in place box, as soon as the map loads, that shit should fall down/over/roll-away or whatever"):
# every prop the map placed is looked over as the round starts, by prop_settle.gd (Dec 21: as Creative's Drop does, but
# leaving alone what stands as it was built, or is sunk a few cm into what it stands on). One that hangs, leans on
# nothing, overhangs an edge or is well stuck into something falls, tips, slides out and leans the way it really would;
# the host works out the whole fall and sends it ("prop_fall"), and every screen plays it (knock.gd follow).
# Not touched: fixed props, things made to hang (PropLib.hangs), a palm's coconuts, what hangs on a hook, and the random
# scatter (all of which are still there to land on, and so is whoever is disguised as a prop: held_up.gd). `near`: only props
# within 3 m of there (something they may have been standing on has just gone). `these`: only these, scattered ones too.
# Creative's K ("Lock in place") only guards against moving a piece by accident while building: a locked prop falls like
# any other (Ted, Dec 20: "physics applies to it as soon as the round starts. This is perfect"). "Fixed in place" is
# what keeps one where it is, whatever happens to it.
const SETTLE_GAP := 0.06
const SETTLE_FRAME_MS := 4.0   # (worked out a little each frame: a map with a hundred loose props doesn't stall)
const SETTLE_FIRST_MS := 40.0  # (but a whole map's look starts with a longer go, so a stack hung in the air comes down at once)
var HOOK_SPOTS: Array = []     # where the map's hooks hold things (world space; filled as the map loads)
var settle_share := 1.0        # (the tests: this much of that time, as on a PC busy with something else)
var _settling: RefCounted = null
var _settle_next := []         # (asked for again while one was at work: [near, these])
var held_up := HeldUp.new()    # what lies on a prop, or on somebody who looks like one, when that goes


# (Dec 25: a new round's props are none of the last one's business. On a busy PC the last round's look was still at work as
# the next began, a restart in Practice say: it goes by number, so it moved the new round's props, and as it only knew the
# old bodies it took a new barrel's own body for a thing the barrel was stuck in, and slid two of Snowed In's 0.8 m)
func _stop_settling() -> void:
	if _settling != null:
		_settling.stop = true
	_settling = null
	_settle_next.clear()


# Does a prop stay where it is, whatever goes from under it? (Fixed, made to hang, a palm's coconut, or on a hook)
func stays_up(index: int) -> bool:
	var prop: Node3D = props[index]
	var type_name: String = prop.get_meta("prop_type", "")
	return index < PLACED_PROPS.size() and PLACED_PROPS[index].size() > 4 and PLACED_PROPS[index][4] or PropLib.is_fixed(type_name) or PropLib.hangs(type_name) \
			or not HOOK_SPOTS.is_empty() and not prop.has_node("Knock") \
			and HollowBuildings.Hooks.holds(HOOK_SPOTS, prop.global_transform, PropLib.half_width(type_name), PropLib.height(type_name))   # (until something knocks it down)


func _settle_props(near := Vector3.INF, these := []) -> void:
	if not is_authority() or state not in [State.HIDING, State.HUNTING]:
		return
	if _settling != null:
		for n: Array in _settle_next:
			if not these.is_empty() and not n[1].is_empty():
				n[1].append_array(these)   # (all of these in one go)
				return
		if not [near, these] in _settle_next:
			_settle_next.append([near, these.duplicate()])
		return
	var s: RefCounted = Settle.new(round_root.get_world_3d(), get_tree())
	s.edge = MAP_HALF + 0.5   # (the inner faces of the map's walls: _build_map)
	s.outline = EDGE
	var was := {}
	var where := these.filter(func(i): return i < props.size() and is_instance_valid(props[i])).map(func(i): return props[i].global_position)
	for i in props.size():
		var prop = props[i]
		if not is_instance_valid(prop) or not prop.is_inside_tree() or not prop.is_in_group("prop"):
			continue
		var type_name: String = prop.get_meta("prop_type", "")
		if not PropLib.TYPES.has(type_name):
			continue
		var k: Node = prop.get_node_or_null("Knock")
		var busy: bool = k != null and k.is_physics_processing()
		var xf: Transform3D = prop.global_transform
		if busy and k.has_method("heading") and k.heading() != null:
			xf = k.heading()   # (on its way somewhere already: there)
		var may: bool = (i < PLACED_PROPS.size() or i in these) and not busy \
				and (i in these or these.is_empty() and (near == Vector3.INF or prop.global_position.distance_to(near) <= 3.0)) and not stays_up(i)
		if may and Rides.how_high(get_tree(), prop) > 0:
			may = false   # (it goes with the goods it stands on)
		if busy and k.heading() == null:
			s.ignore([prop.get_rid()])   # (sliding about: nothing to land on, nor to move. Nor is a disguise that does)
			continue
		if not may and not these.is_empty() and not where.any(func(w: Vector3) -> bool: return absf(w.x - xf.origin.x) < 8.0 and absf(w.z - xf.origin.z) < 8.0):
			continue   # (nowhere near: its box in the world will do)
		s.add(i, type_name, xf, prop.get_rid(), may)
		if may:
			was[i] = xf
	if was.is_empty():
		return
	for e: Array in held_up.standing():   # (whoever is disguised as a prop holds things up as that prop does)
		s.add(e[0], e[1], e[2], RID(), false)
	s.budget_ms = SETTLE_FRAME_MS * settle_share
	if near == Vector3.INF and these.is_empty():
		s.first_ms = SETTLE_FIRST_MS * settle_share
	var sent := was.duplicate()   # (where each was last sent to: a prop that falls on again is told again, from there)
	s.on_moved = func(i, m: Dictionary) -> void:
		if not is_authority() or state not in [State.HIDING, State.HUNTING]:
			return
		var prop = props[i] if i < props.size() else null
		if not is_instance_valid(prop) or not prop.is_in_group("prop"):
			return
		var k: Node = prop.get_node_or_null("Knock")
		var now: Transform3D = prop.global_transform
		if k != null and k.is_physics_processing():
			if not k.has_method("heading") or k.heading() == null:
				return   # (knocked about meanwhile)
			now = k.heading()
		var last: Transform3D = sent[i]
		if now.origin.distance_to(last.origin) > 0.01 or now.basis.get_rotation_quaternion().angle_to(last.basis.get_rotation_quaternion()) > 0.03:
			return   # (taken, knocked or moved while it was worked out)
		broadcast_fx("prop_fall", [i, Settle.pack(Settle.fewer(m["keys"], 16)), m["offset"]])
		sent[i] = m["to"]
	_settling = s
	await s.run(false)
	if _settling != s:
		return   # (stopped: another round has begun)
	_settling = null
	if not _settle_next.is_empty():
		var again: Array = _settle_next.pop_front()
		_settle_props(again[0], again[1])


# How would the real prop fall from where somebody disguised as one lies? As prop_settle.gd tells it: {"to", "offset", "keys"}; {}: it stays
# (or they can't be seen). What they lay on has stopped half way out from under them (player.gd _lie_over, in their own game; held_up.gd).
# (`going`: what is on the move out from under them. Nothing falls against that: held_up.gd standing. `lay`: how they lay as it began,
# their middle: knock_heard.gd)
func fall_of(who: PhysicsBody3D, going := [], lay: Variant = null) -> Dictionary:
	var me: Array = HeldUp.LookAlikes.of(who)
	if lay != null and not me.is_empty():
		me = [me[0], me[1], lay, me[3]]
	if me.is_empty() or round_root == null or not who.has_meta("leans") and held_up._under(who, me[1], me[2]) != HeldUp.NOTHING:
		return {}
	var s: RefCounted = Settle.new(round_root.get_world_3d(), get_tree())
	s.edge = MAP_HALF + 0.5
	s.outline = EDGE
	for prop in props:
		if not is_instance_valid(prop) or not prop.is_inside_tree() or not prop.is_in_group("prop") or not PropLib.TYPES.has(prop.get_meta("prop_type", "")) \
				or absf(prop.global_position.x - who.global_position.x) > 8.0 or absf(prop.global_position.z - who.global_position.z) > 8.0:
			continue
		var k: Node = prop.get_node_or_null("Knock")
		var busy: bool = k != null and k.is_physics_processing()
		if busy and k.heading() == null:
			s.ignore([prop.get_rid()])
		else:
			s.add(prop.get_instance_id(), prop.get_meta("prop_type"), k.heading() if busy else prop.global_transform, prop.get_rid(), false)
	for e: Array in HeldUp.LookAlikes.all(get_tree()):
		if is_instance_valid(e[0]) and e[0] != who and not e[0] in going and not held_up._moving(e[0].get_instance_id()):
			s.add("who %d" % e[0].get_instance_id(), e[1], HeldUp.LookAlikes.stands(e), RID(), false)
	s.add("me", me[1], HeldUp.LookAlikes.stands(me), who.get_rid(), true)
	s.budget_ms = SETTLE_FRAME_MS * settle_share
	await s.run(false)
	return s.moved.get("me", {})


# Every screen: a prop falls the way the host worked out (prop_settle.gd), and lies there.
func _prop_fall_here(index: int, path: PackedFloat32Array, offset: float) -> void:
	if index < 0 or index >= props.size() or not is_instance_valid(props[index]) or not props[index].is_in_group("prop"):
		return
	var keys: Array = Settle.unpack(path)
	if keys.size() < 2 or keys.size() > 64 or not is_finite(offset):
		return
	Knock.on(self, props[index], index).follow(keys, clampf(offset, 0.0, 10.0))


# Host / practice: shove a prop, and tell everyone.
func knock_prop(index: int, impulse: Vector3) -> void:
	if not is_authority() or index < 0 or index >= props.size():
		return
	if is_instance_valid(props[index]) and PropLib.is_fixed(str(props[index].get_meta("prop_type", ""))):
		return   # (Fixed in place: as good as a piece of the building, so nobody is even told)
	impulse = impulse.limit_length(SHOVE_MOST)
	var on_it: Array = Rides.standing_on(get_tree(), props[index]) if impulse != Vector3.ZERO and is_instance_valid(props[index]) else []
	if is_instance_valid(props[index]) and props[index].is_in_group("prop"):
		_tell_shove(props[index], impulse)
	if impulse != Vector3.ZERO:
		_jingle_of(props[index])
	broadcast_fx("knock", [index, impulse])
	for p: Node in on_it:
		_fall_off(p)


# Host: something loose gets a shove, a real prop or somebody who looks like one. Everybody is told where it is and how hard it was, in the
# very same words for both, and never what or who it is. Whoever sees somebody disguised right there can tell by it how they come down, so
# that they are heard to land as a real one is (knock_heard.gd). (A blast is worked out by every screen itself: _blast_props.)
func _tell_shove(thing: Node3D, push: Vector3) -> void:
	if net == null or not net.is_host:
		return
	var solid := _solid_of(thing)
	if not solid.is_empty():
		var at: Vector3 = solid[1].origin
		if net.only_to == 0:
			net.shoved_there(at, push)
		net.tell_shove(thing, at, push)


# Is the middle of any loose prop no further from there than that?
func prop_within(at: Vector3, far: float) -> bool:
	for p in props:
		if is_instance_valid(p) and p.is_in_group("prop") and p.global_position.distance_squared_to(at) < 25.0:
			var solid := _solid_of(p)
			if not solid.is_empty() and (solid[1].origin as Vector3).distance_to(at) <= far:
				return true
	return false


# The sound of a knocked instrument (Dec 26: a fiddle squeaks, a tuba honks). THE HOST MAKES IT, never knock.gd: a real one is knocked by every
# screen for itself, somebody disguised as one in their own game alone, and a sound made there would tell the two apart. So whatever is
# knocked comes here: a real one, a practice bot, a player, a minion, whoever or whatever knocked it. All that counts is what anybody can
# see: which instrument it looks like and where its middle is, to half a meter. One "jingle" goes to everybody, the same words for all of
# them, and says nothing of whom. Each screen plays it as it sees that one go: a real one at once, somebody disguised as well where the shove sets them off
# at once (shove_seen.gd), else a moment later, as they are drawn (net_game.gd knocked_there; Dec 27: it was heard before they went). The rules, the same for all: a thing sounds once in JINGLE_EVERY; one fixed in place, one that only falls
# as what it lay on has gone (a shove of nothing), and an invisible demon don't; nor does anything while the demons hide, as the angels who
# wait in the dark would hear where they are.
const JINGLE_EVERY := 0.3    # s
const JINGLE_GRID := 0.5     # m
const JINGLES := 4           # a blast makes this many sound, the nearest ones
var _jingled := {}           # which one it was (instance id) -> the physics step it last sounded in
var _jingles := 0            # how many went out this round: their takes go round by it


func _jingle_of(who) -> void:
	if net != null and net.only_to != 0:
		return   # (it sounds as it goes on everybody's screen, once)
	var it := _instrument(who)
	if not it.is_empty():
		_jingle(it[0], it[1], it[2])


# The loose instrument anybody sees there: [its number (choir_works.gd SAYS), its place, which one it is]; []: none.
func _instrument(who) -> Array:
	if not is_instance_valid(who) or not who.is_inside_tree() or who.has_meta("prop_index") and not who.is_in_group("prop"):
		return []   # (gone, or an empty shell that fades)
	var looks := _solid_of(who)
	if looks.is_empty() or PropLib.is_fixed(looks[2]) or HeldUp.DoorLeaf.unseen(who):
		return []
	var n: int = Works.number(looks[2])
	return [n, (looks[1] as Transform3D).origin.snapped(Vector3.ONE * JINGLE_GRID), who.get_instance_id()] if n >= 0 else []


func _jingle(number: int, place: Vector3, which: int) -> void:
	var step := Engine.get_physics_frames()
	if not is_authority() or state == State.HIDING and not _in_test_round() \
			or _jingled.has(which) and step - int(_jingled[which]) < JINGLE_EVERY * Engine.physics_ticks_per_second:
		return
	_jingled[which] = step
	broadcast_fx("jingle", [number, place, _jingles % Works.TAKES])
	_jingles += 1


# A blast: the nearest few of all the instruments it reaches, real or not, by how far off they are and nothing else. (Whoever set it off or was
# hurt by it as well, though they don't fly: _blast_disguises.)
func _jingle_blast(center: Vector3, radius: float, strength: float) -> void:
	var near := []
	for who in props + _disguised():
		if is_instance_valid(who) and _blast_push(who.global_position - center, radius, strength) != Vector3.ZERO:
			var it := _instrument(who)
			if not it.is_empty():
				near.append([center.distance_squared_to(it[1])] + it)
	near.sort()   # (as far off as each other: by which instrument, then by where)
	for it: Array in near.slice(0, JINGLES):
		_jingle(it[1], it[2], it[3])


func _knock_here(index: int, impulse: Vector3) -> void:
	if index < 0 or index >= props.size() or not is_instance_valid(props[index]) or not props[index].is_in_group("prop"):
		return
	Knock.on(self, props[index], index).hit(impulse)


# Host: a knocked prop came to rest; make sure everyone has it in exactly the same spot. (`at`: when, by Rides.host_now(), if it rides: on
# a belt it is somewhere else already as they hear of it.)
func prop_rested(index: int, xf: Transform3D, offset: float, at := -1.0) -> void:
	if net and net.is_host:
		net.send_fx("prop_rest", [index, xf, offset, at], -1)


func _prop_rest_here(index: int, xf: Transform3D, offset: float, at := -1.0) -> void:
	if index < 0 or index >= props.size() or not is_instance_valid(props[index]):
		return
	var prop: StaticBody3D = props[index]
	var k := prop.get_node_or_null("Knock")
	if k and k.is_physics_processing():
		k.set_physics_process(false)
		k.queue_free()
	prop.set_meta("ground_offset", offset)
	if at >= 0.0 and Rides.came_to_rest(get_tree(), prop, xf, at, true):
		return
	prop.set_meta("moved_to", xf.origin)
	prop.set_meta("moved_basis", xf.basis)
	if at < 0.0:   # (whatever this screen made of it: the host says that it doesn't ride)
		prop.remove_meta("rides_from")
	if at >= 0.0 or prop.global_transform.origin.distance_to(xf.origin) < 0.01:   # (it may ride in the next step: no gliding there)
		prop.global_transform = xf
		return
	var tw := prop.create_tween()
	tw.tween_property(prop, "global_transform", xf, 0.25)


func _stop_knock(prop: Node) -> void:
	var k := prop.get_node_or_null("Knock")
	if k:
		k.free()
	var visual := prop.get_child(0) as Node3D
	if visual:
		visual.transform = visual.get_meta("built", visual.transform)   # (a rolled apple straightens up, at the size it is)
	prop.remove_meta("moved_basis")
	prop.remove_meta("ground_offset")
	prop.remove_meta("leans")


# Host / practice: a blessing hit a loose prop.
func _on_blessing_hit_prop(prop: Node, velocity: Vector3, _point: Vector3) -> void:
	knock_prop(int(prop.get_meta("prop_index", -1)), (velocity * BLESSING_SHOVE + Vector3.UP * 0.6) * PropLib.angel_shove(str(prop.get_meta("prop_type", ""))))


# ---- Breakable windows (Ted, Nov 28: "make at least some of the windows of the buildings breakable, in some
# fashion"). The town buildings' window panes are already marked in their meshes (Models._mark_windows, for the
# grime shader). A blessing, a thrown book or orb, a swing or a kick that lands on a pane, or an explosion
# near one, breaks it: a jagged dark hole over the pane, a crash, and a few shards dropping. The host (or
# practice) decides and tells everyone WHERE (not which pane by number: Low graphics keeps the unrounded
# meshes, so two screens may not number them alike); each screen breaks its own nearest pane. Looks only: the
# buildings are still solid. Broken panes last the round.
var _glass := []          # [[body, panes or null], ...]: the town buildings on this map (panes found when first needed)
var _glass_broken := {}   # "building:pane" -> true, this round
const GLASS_SHADER := """
shader_type spatial;
render_mode cull_disabled;
varying float seed;
float gh(float x) { return fract(sin(x * 91.7 + seed * 37.3) * 43758.5453); }
void vertex() {
	seed = fract(sin(dot(MODEL_MATRIX[3].xyz, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	float r = max(abs(p.x), abs(p.y));
	// the hole: a ragged star, its points reaching for the frame
	float n = 9.0 + floor(seed * 5.0);
	float k = a * n;
	float i = floor(k);
	float f = fract(k);
	float edge = mix(0.45 + 0.5 * gh(i), 0.45 + 0.5 * gh(mod(i + 1.0, n)), f);
	edge = max(edge - 0.22 * (0.5 - abs(f - 0.5)), 0.3);
	float hole = step(r, edge);
	// cracks running on from the points to the frame
	float crack = (1.0 - hole) * step(abs(f - 0.5), 0.5) * step(min(f, 1.0 - f) * r, 0.012);
	vec3 col = mix(vec3(0.82, 0.9, 0.95), vec3(0.035, 0.04, 0.055) * (0.6 + 0.8 * r), hole);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.2, 0.95, hole);
	ALPHA = max(hole, crack);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
"""
static var _glass_mat: ShaderMaterial


static func glass_material() -> ShaderMaterial:
	if _glass_mat == null:
		var sh := Shader.new()
		sh.code = GLASS_SHADER
		_glass_mat = ShaderMaterial.new()
		_glass_mat.shader = sh
	return _glass_mat


# The panes of a town building standing in the world: [[centre, normal, across, half width, half height], ...].
# Found in its own mesh: faces that look outward, sit a little way back inside the building's solid core (a
# window is set into the wall) and are painted from the glass corner of the town's texture (the same corner
# structure_look.gd draws as reflecting glass). The glass of one window (both sashes) is joined into one pane.
# (Models._mark_windows was meant to mark these, but it reads the triangles' facing backwards and only ever
# marked a few side strips: not used here.)
static var _atlas_images := {}


static func window_panes(body: Node3D) -> Array:
	# (the hand-built town buildings, Dec 9 night: their meshes say where each window's glass is, town_buildings.gd)
	var made := []
	var world := body.global_transform if body.is_inside_tree() else body.transform
	for c in body.find_children("*", "MeshInstance3D", true, false):
		if not c.has_meta("town"):
			continue
		var xf := Transform3D.IDENTITY
		var at: Node = c
		while at != null and at != body:
			if at is Node3D:
				xf = (at as Node3D).transform * xf
			at = at.get_parent()
		var g: Transform3D = world * xf
		for w: Array in (c.get_meta("town") as Dictionary).get("windows", []):
			var mid := Vector3((float(w[0]) + float(w[2])) * 0.5, (float(w[1]) + float(w[3])) * 0.5, float(w[4]))
			var n: Vector3 = (g.basis * Vector3.BACK).normalized()
			made.append([g * mid, n, n.cross(Vector3.UP).normalized(), (float(w[2]) - float(w[0])) * 0.5 * g.basis.x.length(),
					(float(w[3]) - float(w[1])) * 0.5 * g.basis.y.length()])
	if not made.is_empty():
		return made
	var boxes := []   # the solid core, in the body's own space
	for c in body.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
			var size: Vector3 = ((c as CollisionShape3D).shape as BoxShape3D).size
			boxes.append(AABB((c as CollisionShape3D).position - size * 0.5, size))
	var inv := body.global_transform.affine_inverse()
	var glass: Vector4 = load("res://scripts/structure_look.gd")._glass["citybits_texture"]   # (x0, y0, x1, y1 in the texture)
	var rects := []   # [normal (own space), plane, lo: Vector2(across, y), hi]
	for c in body.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if not mi.mesh is ArrayMesh:
			continue
		var xf := inv * mi.global_transform
		for si in mi.mesh.get_surface_count():
			var mat = mi.mesh.surface_get_material(si)
			var tex: Texture2D = (mat as BaseMaterial3D).albedo_texture if mat is BaseMaterial3D else null
			if tex != null and not _atlas_images.has(tex):
				var img := tex.get_image()
				if img != null and img.is_compressed():
					img.decompress()
				_atlas_images[tex] = img
			var atlas: Image = _atlas_images.get(tex) if tex != null else null
			var arrays := mi.mesh.surface_get_arrays(si)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uvs = arrays[Mesh.ARRAY_TEX_UV]
			var idx = arrays[Mesh.ARRAY_INDEX]
			if uvs == null:
				continue
			var count: int = (idx.size() if idx != null else verts.size()) / 3
			for t in count:
				var ia: int = idx[t * 3] if idx != null else t * 3
				var ib: int = idx[t * 3 + 1] if idx != null else t * 3 + 1
				var ic: int = idx[t * 3 + 2] if idx != null else t * 3 + 2
				var pa := xf * verts[ia]
				var pb := xf * verts[ib]
				var pc := xf * verts[ic]
				var n := -(pb - pa).cross(pc - pa)   # (Godot's front is clockwise: the right-handed cross points in)
				if n.length() < 0.000001:
					continue
				n = n.normalized()
				var ax := 0 if absf(n.x) > absf(n.z) else 2
				if absf(n[ax]) < 0.95:
					continue
				var mid := (pa + pb + pc) / 3.0
				var depth := -1.0
				for box: AABB in boxes:
					if box.grow(0.001).has_point(mid):
						depth = absf((box.end[ax] if n[ax] > 0.0 else box.position[ax]) - mid[ax])
				if depth < 0.03 or depth > 0.7:
					continue
				var uv: Vector2 = (uvs[ia] + uvs[ib] + uvs[ic]) / 3.0
				var is_glass := uv.x >= glass.x and uv.x <= glass.z and uv.y >= glass.y and uv.y <= glass.w
				if not is_glass and atlas != null:
					# (the upper sashes are a blue-grey swatch of their own, outside that corner)
					var col := atlas.get_pixel(clampi(int(fposmod(uv.x, 1.0) * atlas.get_width()), 0, atlas.get_width() - 1),
							clampi(int(fposmod(uv.y, 1.0) * atlas.get_height()), 0, atlas.get_height() - 1))
					is_glass = col.b > col.r * 1.25 and col.b > col.g * 1.1 and col.b > 0.3
				if not is_glass:
					continue
				var face := Vector3.ZERO
				face[ax] = signf(n[ax])
				var side := 2 if ax == 0 else 0
				var lo := Vector2(minf(minf(pa[side], pb[side]), pc[side]), minf(minf(pa.y, pb.y), pc.y))
				var hi := Vector2(maxf(maxf(pa[side], pb[side]), pc[side]), maxf(maxf(pa.y, pb.y), pc.y))
				rects.append([face, mid[ax], lo, hi, side])
	# join what belongs to one window: the same wall, the same depth, touching or nearly
	var merged := true
	while merged:
		merged = false
		for i in rects.size():
			for j in range(rects.size() - 1, i, -1):
				var ra: Array = rects[i]
				var rb: Array = rects[j]
				if (ra[0] as Vector3) != (rb[0] as Vector3) or absf(float(ra[1]) - float(rb[1])) > 0.14:
					continue   # (a window's two sashes sit one behind the other)
				var gap_x := maxf(maxf((ra[2] as Vector2).x - (rb[3] as Vector2).x, (rb[2] as Vector2).x - (ra[3] as Vector2).x), 0.0)
				var gap_y := maxf(maxf((ra[2] as Vector2).y - (rb[3] as Vector2).y, (rb[2] as Vector2).y - (ra[3] as Vector2).y), 0.0)
				if gap_x > 0.16 or gap_y > 0.25:
					continue
				ra[2] = Vector2(minf((ra[2] as Vector2).x, (rb[2] as Vector2).x), minf((ra[2] as Vector2).y, (rb[2] as Vector2).y))
				ra[3] = Vector2(maxf((ra[3] as Vector2).x, (rb[3] as Vector2).x), maxf((ra[3] as Vector2).y, (rb[3] as Vector2).y))
				var out_way: float = (ra[0] as Vector3)[0 if ra[4] == 2 else 2]
				ra[1] = maxf(float(ra[1]) * out_way, float(rb[1]) * out_way) * out_way   # (the outer of the two planes)
				rects.remove_at(j)
				merged = true
	var panes := []
	var out := body.global_transform
	var grown := out.basis.get_scale()
	for r in rects:
		var half: Vector2 = ((r[3] as Vector2) - (r[2] as Vector2)) * 0.5
		var side: int = r[4]
		half = Vector2(half.x * grown[side], half.y * grown.y)
		if half.x < 0.12 or half.y < 0.12 or half.x > 3.0 or half.y > 3.0:
			continue   # (a sliver, or something that isn't a pane)
		var c := Vector3.ZERO
		c[side] = ((r[2] as Vector2).x + (r[3] as Vector2).x) * 0.5
		c.y = ((r[2] as Vector2).y + (r[3] as Vector2).y) * 0.5
		c[0 if side == 2 else 2] = float(r[1])
		var n: Vector3 = (out.basis * (r[0] as Vector3)).normalized()
		panes.append([out * c, n, n.cross(Vector3.UP).normalized(), half.x, half.y])
	return panes


func _panes_of(b: int) -> Array:
	if _glass[b][1] == null:
		_glass[b][1] = window_panes(_glass[b][0]) if is_instance_valid(_glass[b][0]) else []
	return _glass[b][1]


# Which pane is at `where` (within `reach` of its glass)? [building, pane] or [].
func _pane_at(where: Vector3, reach: float) -> Array:
	var best := []
	var best_d := INF
	for b in _glass.size():
		var body: Node3D = _glass[b][0]
		if not is_instance_valid(body) or body.global_position.distance_to(where) > 40.0:
			continue
		var panes := _panes_of(b)
		for k in panes.size():
			var pane: Array = panes[k]
			var off: Vector3 = where - (pane[0] as Vector3)
			var d := Vector3(maxf(absf(off.dot(pane[2])) - float(pane[3]), 0.0), maxf(absf(off.y) - float(pane[4]), 0.0), absf(off.dot(pane[1])) * 0.5).length()
			if d < reach and d < best_d:
				best_d = d
				best = [b, k]
	return best


# Host / practice: something landed at `where`. If a pane is there, it breaks, on every screen.
func hit_glass(where: Vector3, reach := 0.3) -> bool:
	if not is_authority():
		return false
	var found := _pane_at(where, reach)
	if found.is_empty() or _glass_broken.has("%d:%d" % found):
		return false
	broadcast_fx("glass", [(_panes_of(found[0])[found[1]] as Array)[0]])
	return true


# Host / practice: an explosion at `center` takes out every pane within `radius`.
func blast_glass(center: Vector3, radius: float) -> void:
	if not is_authority():
		return
	for b in _glass.size():
		if not is_instance_valid(_glass[b][0]) or (_glass[b][0] as Node3D).global_position.distance_to(center) > radius + 30.0:
			continue
		var panes := _panes_of(b)
		for k in panes.size():
			if ((panes[k] as Array)[0] as Vector3).distance_to(center) < radius and not _glass_broken.has("%d:%d" % [b, k]):
				broadcast_fx("glass", [(panes[k] as Array)[0]])


func _on_world_hit(collider: Node, where: Vector3) -> void:
	if not _glass.is_empty() and world_root and world_root.is_ancestor_of(collider):
		hit_glass(where)


# Every screen: the pane nearest `where` breaks.
func _glass_fx(where: Vector3) -> void:
	var found := _pane_at(where, 0.6)
	if found.is_empty() or _glass_broken.has("%d:%d" % found) or round_root == null:
		return
	_glass_broken["%d:%d" % found] = true
	var pane: Array = _panes_of(found[0])[found[1]]
	var n: Vector3 = pane[1]
	var hole := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(float(pane[3]), float(pane[4])) * 2.0
	hole.mesh = qm
	hole.material_override = glass_material()
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	round_root.add_child(hole)
	hole.global_transform = Transform3D(Basis(Vector3.UP.cross(n).normalized(), Vector3.UP, n), (pane[0] as Vector3) + n * 0.015)
	_play_at(Sfx.file("window_breaks"), pane[0], 1.0, 8.0)
	# a few shards dropping out of the frame (moved by hand: no particles on seeded maps)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(((pane[0] as Vector3) * 10.0).round()))
	for k in 7:
		var shard := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(rng.randf_range(0.06, 0.16), rng.randf_range(0.08, 0.22), 0.006)
		shard.mesh = pm
		shard.material_override = _shard_mat()
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		round_root.add_child(shard)
		var from: Vector3 = (pane[0] as Vector3) + (pane[2] as Vector3) * rng.randf_range(-1.0, 1.0) * float(pane[3]) * 0.7 \
				+ Vector3.UP * rng.randf_range(-0.6, 0.6) * float(pane[4]) + n * 0.05
		shard.global_position = from
		shard.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		var floor_y := ground_below(from + n * 0.5).y
		var to := Vector3(from.x, floor_y + 0.01, from.z) + n * rng.randf_range(0.3, 1.1) + (pane[2] as Vector3) * rng.randf_range(-0.3, 0.3)
		var fall := sqrt(2.0 * maxf(from.y - floor_y, 0.1) / 16.0)
		var tw := shard.create_tween().set_parallel(true)
		tw.tween_property(shard, "global_position:x", to.x, fall)
		tw.tween_property(shard, "global_position:z", to.z, fall)
		tw.tween_property(shard, "global_position:y", to.y, fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(shard, "rotation", shard.rotation + Vector3(rng.randf_range(-6, 6), rng.randf_range(-6, 6), 0), fall)
		tw.chain().tween_property(shard, "rotation:x", PI * 0.5, 0.01)   # (lying flat where it landed)


static var _shard_material: StandardMaterial3D


static func _shard_mat() -> StandardMaterial3D:
	if _shard_material == null:
		_shard_material = StandardMaterial3D.new()
		_shard_material.albedo_color = Color(0.75, 0.88, 0.95, 0.55)
		_shard_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shard_material.roughness = 0.08
		_shard_material.metallic_specular = 0.9
		_shard_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _shard_material


# Host / practice: a melee swing or a kick with no demon in reach boots the nearest
# prop in front instead.
func _boot_prop(user: Node3D, dir: Vector3, reach: float, strength: float) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	var me := user.global_position
	var best := -1
	var best_d := INF
	for i in props.size():
		var prop = props[i]
		if not is_instance_valid(prop) or not prop.is_in_group("prop"):
			continue
		var off: Vector3 = prop.global_position - me
		var d := Vector2(off.x, off.z).length()
		if d > reach + 0.6 or d >= best_d or absf(off.y) > 2.0:
			continue
		# (the angle is signed: without absf, anything off to one side counted, all the way round behind you)
		if d > 0.4 and rad_to_deg(absf(Vector2(flat.x, flat.z).angle_to(Vector2(off.x, off.z)))) > 50.0:
			continue
		if not _by_hand(user, prop):
			continue
		best = i
		best_d = d
	if best >= 0:
		var by_angel: bool = str(user.get("role")) == "angel"
		knock_prop(best, (flat * strength + Vector3.UP * strength * 0.3) * (PropLib.angel_shove(str(props[best].get_meta("prop_type", ""))) if by_angel else 1.0))
	elif not _glass.is_empty():
		# nothing to boot: a window within reach in front of us gets it instead
		var chest := ThrowStart.of(user, 1.1)
		var q := PhysicsRayQueryParameters3D.create(chest, chest + dir.normalized() * (reach + 0.8))
		q.collision_mask = WORLD_LAYER
		if user is CollisionObject3D:
			q.exclude = [(user as CollisionObject3D).get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			hit_glass(hit["position"], 0.45)


# Everyone runs this from the same blast, so every screen shoves the same props
# the same way (like the vortex). Nearer = harder. The host (or practice) sends off whoever hides as one.
func _blast_props(center: Vector3, radius: float, strength: float) -> void:
	if is_authority():
		_jingle_blast(center, radius, strength)
	for i in props.size():
		var prop = props[i]
		if not is_instance_valid(prop) or not prop.is_in_group("prop"):
			continue
		var push := _blast_push(prop.global_position - center, radius, strength)
		if push != Vector3.ZERO:
			Knock.on(self, prop, i).hit(push)
	if net:
		for r: Node in net.remotes.values():
			if is_instance_valid(r):
				r.blown(func(at: Vector3) -> Vector3: return _blast_push(at - center, radius, strength))
	if is_authority():
		_blast_disguises(center, radius, strength)


# What a blast does to a prop standing `off` from it: nothing out of its reach.
static func _blast_push(off: Vector3, radius: float, strength: float) -> Vector3:
	var flat := Vector3(off.x, 0.0, off.z)
	var d := flat.length()
	if d > radius or absf(off.y) > 3.0:
		return Vector3.ZERO
	var dir := flat / d if d > 0.05 else Vector3.RIGHT
	var power := strength * (1.0 - d / radius * 0.7)
	return dir * power + Vector3.UP * power * 0.4


# Host / practice: a blast sends a disguised demon off as it does the real prop (Dec 22: the real ones flew, and the one
# thing left standing was the demon). Not whoever set it off, nor anybody the same blow has just hurt and thrown (spare).
func _blast_disguises(center: Vector3, radius: float, strength: float) -> void:
	for d in _disguised():
		if not is_instance_valid(d) or int(d.get_meta("spared", -1)) == Engine.get_physics_frames() or _loose_form(d) == "":
			continue
		var push := _blast_push(d.global_position - center, radius, strength)
		if push != Vector3.ZERO:
			_send_off(d, push)


func _disguised() -> Array:
	var them := demon_targets()
	if mode == "practice" and role == "demon":
		them.append(player)
		if is_instance_valid(player.minion):
			them.append(player.minion)
	return them


# Leave them out of the blasts of this very moment.
func spare(who: Node) -> void:
	if is_instance_valid(who):
		who.set_meta("spared", Engine.get_physics_frames())


# A one-off sound from a spot in the world (heard louder up close), no shared random numbers.
func _play_at(stream: AudioStream, where: Vector3, pitch: float, db := 0.0) -> void:
	var asp := AudioStreamPlayer3D.new()
	Sfx.put(asp, stream)
	asp.pitch_scale = pitch
	asp.volume_db = db
	asp.unit_size = 14.0
	asp.max_distance = 140.0
	_fx_parent().add_child(asp)
	asp.global_position = where
	asp.finished.connect(asp.queue_free)
	asp.play()


func _shake_near(where: Vector3, amount: float, reach: float) -> void:
	var d := player.global_position.distance_to(where)
	if d < reach and mode != "menu":
		player.shake(amount * (1.0 - d / reach))


# ---------- music ----------

# Which song fits right now: the waltz in menus and lobbies, tiptoeing while the
# demons hide, the chase during the hunt.
func _update_music() -> void:
	var song := "lobby"
	if editor != null and editor.active():
		song = "lobby"
	elif mode != "menu":
		match state:
			State.HIDING: song = "hiding"
			State.HUNTING: song = round_theme
			State.ENDED: song = ""
	music.play(song)


func _round_sting(message: String) -> void:
	if message.contains("Nobody wins"):
		return
	var angels_won := message.contains("Angels win")
	music.sting("win" if angels_won == (role == "angel") else "lose")


# The sliders run on a squared curve (Ted, Nov 20: the lowest setting was still too loud): the bottom
# of the slider gets properly quiet, the middle sounds about as before.
func _apply_volumes() -> void:
	Music.set_volume(_music_volume * _music_volume)
	Sfx.set_volume(_sound_volume * _sound_volume)


# ---------- command line (automated testing) ----------
# The released game takes none of these but --check-bodies, --check-shaders and a bare --steam (switches.gd). Steam's own build needs no --steam.
# e.g.  godot -- --host --name=Ted --autostart=3 --hide=5
#       godot -- --join=127.0.0.1 --name=Bot --autobot
#       godot -- --host-relay --relay=127.0.0.1 ...   then   --join=KX4PZ --relay=127.0.0.1
# --host hosts directly and --host-relay through the relay server. --join takes an
# address or a room code. --relay=HOST[:PORT] picks another relay server.
# --steam: rooms (hosted and joined, the menu's buttons too) are on Steam, not the relay. --host-steam hosts one at once:
#       godot -- --host-steam ...   then, on a PC with another Steam account,   --join=KX4PZ --steam
# --steam=127.0.0.1:27916 (both ends): the same by a plain address, without the lobby: two games on one PC.

func _handle_command_line() -> void:
	if Switches.released():
		ByTheClock.start(get_tree())
	var args := Switches.read(OS.get_cmdline_user_args())
	if args.is_empty():
		return
	if args.has("check-bodies"):   # the release workflow: do the stock sets come ready built?
		load("res://scripts/body_pack.gd").check()
		close_game()
		return
	if args.has("check-shaders"):   # ...and do the shaders come ready made?
		load("res://scripts/shader_pack.gd").check(self)
		return
	if args.has("name"):
		my_name = args["name"]
	if args.has("port"):
		join_port = args["port"]
	if args.has("relay"):
		_relay_override = args["relay"]
	if args.has("steam") or args.has("host-steam"):
		_steam_way = "on" if args.get("steam", "true") == "true" else args["steam"]
		_use_steam_name()
	if args.has("autobot"):
		autobot = load("res://scripts/autobot.gd").new()   # (not in the released game: export_presets.cfg leaves it out)
		autobot.main = self
		autobot.options = args
		add_child(autobot)
	if args.has("autobot") and not args.has("wear-set"):
		# (bots started together share one settings file: one could load the set another had just been told to wear)
		for r in ["angel", "demon"]:
			outfits[r] = Characters.default_outfit(r)
	if args.has("wear-set"):   # tests: wear a character's whole matching set on its team (e.g. --wear-set=InfernalDragon)
		for r in ["angel", "demon"]:
			for e in Characters.matching_sets(r):
				if Characters.body_piece(str(e[1]["head"])) == args["wear-set"]:
					outfits[r] = (e[1] as Dictionary).duplicate()
	if args.has("sure-drops"):   # tests: every redeemed demon drops an angel power-up
		powerups.catch_drop = 1.0
	if args.has("buildbot"):   # tests/test_building.sh
		var bb: Node = load("res://tests/build_bot.gd").new()
		bb.set("main", self)
		bb.set("role", args["buildbot"])
		add_child(bb)
	if args.has("practice"):
		start_practice()
	elif args.has("host") or args.has("host-relay") or args.has("host-steam"):
		if args.has("host-relay") or args.has("host-steam"):
			_on_host_relay_pressed()
		else:
			_on_host_pressed()
		_times_given = args.has("hide") or args.has("hunt")
		if net and args.has("next-round"):   # tests: seconds till the next round starts by itself, 0 = never
			net.set_next_round(float(args["next-round"]) > 0.0, float(args["next-round"]))
			net.set_next_map(int(args.get("next-map", "0")))   # (0: the host picks, 1: a vote, 2: a surprise)
		if net and args.has("hide"):
			net.hide_time = float(args["hide"])
		if net and args.has("hunt"):
			net.hunt_time = float(args["hunt"])
		if net and args.has("any-copy"):   # tests: bots that turn into props that aren't there
			net.any_copy = true
		if net and args.has("all-seen"):   # tests: an angel who watches disguises while the demons hide
			net.all_seen = true
		if net and args.has("idle"):
			net.idle_limit = float(args["idle"])
		if args.has("map"):   # e.g. --map=res://tests/test_map.json
			var m := MapData.load_file(args["map"])
			if not m.is_empty():
				load_map(m, args["map"])
		if net and args.has("roles"):   # e.g. --roles=Abe:demon,Ava:angel
			for pair in args["roles"].split(","):
				var kv: PackedStringArray = pair.split(":")
				net.forced_roles[kv[0]] = kv[1]
	elif args.has("join"):
		join_address = args["join"]
		_on_join_pressed()


# ---------- HUD ----------

func _make_label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _update_room_label() -> void:
	# (small, while you play: Ted, Dec 21, "in the upper-right (or somewhere subtle)". The lobby and Esc have it to copy.)
	var small := mode == "online" and state != State.LOBBY and _room_code != "" and net != null
	if small != room_label.visible:
		room_label.visible = small
		room_label.text = "Room %s" % _room_code
		effect_icons.offset_top += 22.0 if small else -22.0
		effect_icons.offset_bottom += 22.0 if small else -22.0


# What a round has over its picture and no menu needs: made behind the menu, or as somebody gets into a round sooner than that.
func _round_hud() -> void:
	if waiting_game != null:
		return
	white_rect.material = BlindPowder.white_material()
	waiting_game = WaitingGame.new()
	waiting_game.visible = false
	waiting_game.best = int(_settings.get_value("options", "imp_best", 0))
	hud_layer.add_child(waiting_game)
	hud_layer.move_child(waiting_game, blind_rect.get_index() + 1)


# (the big picture of you at the shrine: the wardrobe's own, which no round waits for)
func _shrine_picture() -> void:
	if _shrine_preview != null:
		return
	_shrine_preview = Wardrobe.Preview.new()
	_shrine_preview.custom_minimum_size = Vector2(270, 400)
	_shrine_preview.set_distance(3.5)   # (closer than the Wardrobe's: it's a smaller picture)
	_shrine_row.add_child(_shrine_preview)
	_shrine_row.move_child(_shrine_preview, 0)


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud_layer = hud
	add_child(hud)

	# Burning in Hellfire: the whole view wobbles and swims with heat (HUD stays readable).
	heat_rect = ColorRect.new()
	heat_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	heat_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heat_rect.material = HeatHaze.material()
	heat_rect.visible = false
	hud.add_child(heat_rect)

	white_rect = ColorRect.new()
	white_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	white_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	white_rect.visible = false
	hud.add_child(white_rect)

	blind_rect = ColorRect.new()
	blind_rect.color = Color(0.06, 0.03, 0.1)
	blind_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	blind_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(blind_rect)

	hurt_rect = ColorRect.new()
	hurt_rect.color = Color(0.9, 0.05, 0.05, 0.0)
	hurt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	hurt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hurt_rect)

	status_label = _make_label(30)
	status_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	status_label.position.y = 12
	hud.add_child(status_label)

	center_label = _make_label(36)
	center_label.set_anchors_preset(Control.PRESET_CENTER)
	center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	center_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	center_label.position.y -= 120
	hud.add_child(center_label)

	crosshair = _make_label(28)
	crosshair.text = "+"
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crosshair.grow_horizontal = Control.GROW_DIRECTION_BOTH
	crosshair.grow_vertical = Control.GROW_DIRECTION_BOTH
	hud.add_child(crosshair)

	hint_label = _make_label(24)
	hint_label.set_anchors_preset(Control.PRESET_CENTER)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint_label.position.y += 40
	hud.add_child(hint_label)

	disguise_label = _make_label(22)
	disguise_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	disguise_label.position = Vector2(16, 14)
	disguise_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
	hud.add_child(disguise_label)
	map_name_label = load("res://scripts/hud_map_name.gd").new()   # (Dec 26: the map and its maker, small, under it)
	hud.add_child(map_name_label)

	controls_label = _make_label(18)
	controls_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	controls_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	controls_label.position += Vector2(16, -16)
	controls_label.visible = false
	hud.add_child(controls_label)

	# The gauges and the skill icons (hud_relics.gd); the lines written near them keep clear of them at any size.
	relics = HudRelics.new()
	relics.visible = false
	relics.laid_out.connect(_place_hud_lines)
	hud.add_child(relics)

	# Hold-to-return progress bar, just under the crosshair
	hold_bar = ColorRect.new()
	hold_bar.color = Color(0, 0, 0, 0.5)
	hold_bar.size = Vector2(80, 6)
	hold_bar.set_anchors_preset(Control.PRESET_CENTER)
	hold_bar.position += Vector2(-40, 24)
	hold_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold_bar.visible = false
	hud.add_child(hold_bar)
	hold_fill = ColorRect.new()
	hold_fill.color = Color(0.9, 0.2, 0.15)
	hold_fill.size = Vector2(0, 6)
	hold_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold_bar.add_child(hold_fill)

	# Ping, top right
	ping_label = _make_label(20)
	ping_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ping_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ping_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ping_label.position += Vector2(-16, 14)
	hud.add_child(ping_label)
	# The room code, small, just under it: friends ask for it mid-round.
	room_label = _make_label(15)
	room_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	room_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	room_label.position += Vector2(-16, 42)
	room_label.modulate.a = 0.75
	room_label.visible = false
	hud.add_child(room_label)
	# Everything you're under right now (Hellfire, Fear, power-ups...), just below the ping (and the room code).
	effect_icons = EffectIcons.new()
	effect_icons.position += Vector2(-16, 46)
	hud.add_child(effect_icons)

	_build_scoreboard(hud)

	# Active power-ups, with seconds left
	powerup_label = _make_label(18)
	powerup_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	powerup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	powerup_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	powerup_label.position.y -= 215
	powerup_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	hud.add_child(powerup_label)
	# "+4 Hatred: taunting right under an angel's nose"
	bonus_label = _make_label(18)
	bonus_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bonus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bonus_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bonus_label.position.y -= 185
	bonus_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	hud.add_child(bonus_label)
	taunt_label = _make_label(22)
	taunt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	taunt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	taunt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	taunt_label.position.y -= 150
	hud.add_child(taunt_label)


# What is written near the gauges sits above them: taunts and "+4 Hatred" over the sprint, and chat (with the box you type
# in, and between rounds the line that says how) over the heart in the lower left.
func _place_hud_lines() -> void:
	if taunt_label == null:
		return
	var u := relics.unit()
	for l in [[taunt_label, 112.0 * u + 38.0], [bonus_label, 112.0 * u + 72.0], [powerup_label, 112.0 * u + 104.0],
			[controls_label, 252.0 * u + 8.0], [chat_edit, 252.0 * u + 4.0], [chat_box, 252.0 * u + 46.0]]:
		if l[0] != null:
			l[0].offset_top += -l[1] - l[0].offset_bottom
			l[0].offset_bottom = -l[1]


# Hold Tab: both teams, ping and chosen skills.
func _build_scoreboard(hud: CanvasLayer) -> void:
	scoreboard_panel = PanelContainer.new()
	scoreboard_panel.set_anchors_preset(Control.PRESET_CENTER)
	scoreboard_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	scoreboard_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	scoreboard_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scoreboard_panel.visible = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.07, 0.05, 0.11, 0.9)   # dark enough to read over any scene
	bg.set_corner_radius_all(10)
	scoreboard_panel.add_theme_stylebox_override("panel", bg)
	hud.add_child(scoreboard_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	scoreboard_panel.add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	margin.add_child(outer)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 48)
	outer.add_child(cols)
	_scoreboard_footer = Label.new()
	_scoreboard_footer.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
	outer.add_child(_scoreboard_footer)
	for team in ["demon", "angel"]:   # demons on the left, angels on the right
		var box := VBoxContainer.new()
		box.custom_minimum_size.x = 380
		cols.add_child(box)
		var title := Label.new()
		title.add_theme_font_size_override("font_size", 26)
		title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5) if team == "angel" else Color(1.0, 0.45, 0.4))
		box.add_child(title)
		_scoreboard_titles[team] = title
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 24)
		box.add_child(grid)
		_scoreboard_columns[team] = grid
	_scoreboard_auras = VBoxContainer.new()
	outer.add_child(_scoreboard_auras)


func _fill_scoreboard() -> void:
	var rows := scoreboard_rows
	if mode == "practice":
		rows = [[my_name if my_name != "" else "You", role, 0, [], false, true, false]]
	for team in ["angel", "demon"]:
		var grid: GridContainer = _scoreboard_columns[team]
		for c in grid.get_children():
			c.queue_free()
		var count := 0
		for header in ["Name", "Ping", "Skills"]:
			var h := Label.new()
			h.text = header
			h.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
			grid.add_child(h)
		for row in rows:
			if row[1] != team:
				continue
			count += 1
			var n := Label.new()
			n.text = row[0] + ("  (you)" if row[5] else "") + ("  (host)" if row[6] else "") \
					+ ("  exorcised" if row[4] else "")
			if row[5]:
				n.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7))
			grid.add_child(n)
			var p := Label.new()
			p.text = "-" if row[6] or mode == "practice" else ("%d ms" % row[2] if row[2] >= 0 else "?")
			p.add_theme_color_override("font_color", _ping_color(row[2]))
			grid.add_child(p)
			var sk := Label.new()
			sk.text = ", ".join(row[3]) if not row[3].is_empty() else "none yet"
			grid.add_child(sk)
		_scoreboard_titles[team].text = ("ANGELS" if team == "angel" else "DEMONS") + " (%d)" % count
	var waiting := 0
	for row in rows:
		if row[1] == "":
			waiting += 1
	_scoreboard_footer.text = "%d waiting in the lobby for the next round" % waiting if waiting > 0 else ""
	_scoreboard_footer.visible = waiting > 0
	_fill_aura_list()


# Under the roster: what the full sets in play give each team this round (Ted, Dec 18). Set names only: the host's list
# never says who wears one.
func _fill_aura_list() -> void:
	for c in _scoreboard_auras.get_children():
		c.queue_free()
	var in_round := state == State.HIDING or state == State.HUNTING or state == State.ENDED
	_scoreboard_auras.visible = in_round and SetBonuses.enabled()
	if not _scoreboard_auras.visible:
		return
	_scoreboard_auras.add_child(HSeparator.new())
	var title := Label.new()
	title.text = "AURA EFFECTS RIGHT NOW"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.85, 0.8, 1.0))
	_scoreboard_auras.add_child(title)
	var rows := SetBonuses.rows()
	for team in ["demon", "angel"]:
		for r in rows:
			if r[0] != team:
				continue
			var l := Label.new()
			l.text = "%s:  %s" % [r[1], r[2]]
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5) if team == "angel" else Color(1.0, 0.55, 0.5))
			_scoreboard_auras.add_child(l)
	if rows.is_empty():
		var none := Label.new()
		none.text = "None: nobody is wearing a full set that gives one."
		none.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
		_scoreboard_auras.add_child(none)


# One skill as hud_relics.gd shows it: [id, state, two numbers for the state, its key, is it a skill you hold].
func _slot_values(id: String, key: String) -> Array:
	if id == "":
		return ["", SkillIcon.READY, 0.0, 0.0, key, false]
	var held: bool = Skills.SKILLS[id].get("hold", false)
	var cd: float = player.skill_cd.get(id, 0.0)
	if cd <= 0.0:
		_cd_whole.erase(id)
	else:
		_cd_whole[id] = maxf(_cd_whole.get(id, 0.0), cd)
	if role == "demon" and player.skill_lock > 0.0:
		return [id, SkillIcon.LOCKED, player.skill_lock, 0.0, key, held]
	if player.stunned > 0.0:
		return [id, SkillIcon.OFF, 0.0, 0.0, key, held]
	if cd > 0.0:
		return [id, SkillIcon.COOLING, cd, _cd_whole[id], key, held]
	if role == "demon":
		if held and player.flying:
			return [id, SkillIcon.ON, 0.0, 0.0, key, held]
		var cost := Skills.hatred_cost(id)
		if player.hatred < (0.5 if held else cost):   # (flying takes any Hatred at all: player.gd)
			return [id, SkillIcon.POOR, player.hatred, cost, key, held]
	return [id, SkillIcon.READY, 0.0, 0.0, key, held]


# What the gauges show: our own numbers, and nobody else's.
func _hud_values() -> Dictionary:
	var angel := role == "angel"
	var lo: Array = player.loadout[role]
	var slots := [_slot_values(lo[0], _hud_keys[0]), _slot_values(lo[1], _hud_keys[1])]
	var v := {"team": role, "health": -1.0, "hp": "", "sprint": player.sprint_stamina / player.SPRINT_MAX,
			"tired": player._sprint_exhausted, "low": false, "slots": slots, "costs": []}
	if angel:
		v["power"] = player.throw_stamina / player.THROW_STAMINA_MAX
		v["low"] = player.throw_stamina < player.throw_cost() or player.exhausted > 0.0
		slots.append(["melee", SkillIcon.OFF if player.stunned > 0.0 else (SkillIcon.COOLING if player.melee_cd > 0.0 else SkillIcon.READY),
				player.melee_cd, Skills.MELEE_COOLDOWN, _hud_keys[2], false])
	else:
		v["power"] = player.hatred / player.HATRED_MAX
		v["costs"] = [Skills.hatred_cost(lo[0]) / player.HATRED_MAX, Skills.hatred_cost(lo[1]) / player.HATRED_MAX]
		if mode == "online":
			# (the heart is how much is left; the number is real hit points for the form we're in: a hay bale has more to
			# lose than a stack of books)
			var max_hp := PropLib.max_hp(player.possessed_type)
			v["health"] = my_health
			v["hp"] = "%d / %d" % [int(ceil(my_health * max_hp)), max_hp]
	return v


func _ping_color(ms: int) -> Color:
	if ms < 0:
		return Color(0.8, 0.8, 0.8)
	if ms < 90:
		return Color(0.55, 1.0, 0.55)
	if ms < 170:
		return Color(1.0, 0.9, 0.4)
	return Color(1.0, 0.5, 0.4)


# In a test at full speed (--headless --fixed-fps) only: waits for the mix that is under way, if there is one (Dec 27). For every sound in
# the world that is playing, Godot makes a new note of how loud it is where at each round of the mixer, and throws the old one away two
# pictures later, whether or not the thread that mixes the sounds is done with it. At full speed two pictures can be over in less than a
# thousandth of a second, and on a busy PC that thread is held up for longer: now and then a run crashed inside Godot, with nothing
# printed. So once a picture we wait. Full speed is known by ten steps exactly as long as each other that were over in less than half the
# time they say: a real clock never does that (alike alone is not enough, a very slow game has such steps too), and there nothing is done.
# (Not in sfx.gd: that one feeds the crowns' piece hash, tools/make_piece_hashes.gd.)
var _full_speed := false
var _step_was := 0.0
var _steps_alike := 0
var _alike_since := 0


func _let_mix_end() -> void:
	if _full_speed:
		AudioServer.lock()
		AudioServer.unlock()
		return
	var step := get_process_delta_time()
	if step != _step_was:
		_step_was = step
		_steps_alike = 0
		_alike_since = Time.get_ticks_usec()
		return
	_steps_alike += 1
	if _steps_alike == 10:
		_full_speed = Time.get_ticks_usec() - _alike_since < step * 10.0 * 1000000.0 * 0.5
		_steps_alike = 0
		_alike_since = Time.get_ticks_usec()


func _build_sounds() -> void:
	Sfx.setup_bus()
	_apply_volumes()   # (a first start's, until the settings are read a moment later: no channel is ever left at full)
	if DisplayServer.get_name() == "headless":
		get_tree().process_frame.connect(_let_mix_end)
	var names := Sfx.GAME.duplicate()
	for kind in Blessings.names():
		names.append("throw_" + kind)   # (FxWarmup.sounds makes these in the background; they were made twice. _play fetches them)
	for sound_name: String in names:
		var asp := AudioStreamPlayer.new()
		asp.max_polyphony = 4   # overlapping plays layer instead of cutting off
		Sfx.put(asp, null)
		if sound_name.begins_with("throw_"):
			asp.volume_db = -4.0   # throws happen constantly: keep them in the background
		add_child(asp)
		_sounds[sound_name] = asp
	# Flying (Dec 13, fly_sound.gd): a take-off burst on every press however short, and a roaring loop that fades in
	# under it and out after. Polled every physics tick, so even a one-tick flight is heard.
	_fly_sound = FlySound.new()
	_fly_sound.setup(false)
	_fly_sound.source = func() -> bool: return is_instance_valid(player) and player.flying and mode != "menu"
	add_child(_fly_sound)
	# (synthesized on a worker: 0.3 s the loading screen stood still for, Dec 20. The start does not wait for them, Dec 26)
	var streams: Dictionary = await OffMain.run(_sound_streams, "game sounds")
	Sfx.game_sounds.merge(streams)   # (the Tutorial's clips play the same ones)
	for sound_name: String in Sfx.GAME:
		if _sounds[sound_name].stream == null:   # (_play may have been first)
			Sfx.put(_sounds[sound_name], Sfx.game(sound_name))


# The game's own sounds (a worker builds them: _build_sounds).
static func _sound_streams() -> Dictionary:
	var out := {}
	for sound_name in Sfx.GAME:
		out[sound_name] = Sfx.make(sound_name)
	return out


func _play(sound_name: String) -> void:
	var asp: AudioStreamPlayer = _sounds[sound_name]
	if asp.stream == null:   # (not needed before)
		Sfx.put(asp, BlessingSounds.throw(sound_name.trim_prefix("throw_")) if sound_name.begins_with("throw_") else Sfx.game(sound_name))
	# A little random pitch each time so repeated sounds don't feel robotic.
	asp.pitch_scale = randf_range(0.94, 1.06)
	asp.play()


# A redeemed demon goes off like a bomb (demon_blast.gd): fire, a shockwave, flying chunks, a boom, the
# camera shaking if you're close, and loose props blown away. Every screen runs the same thing.
const DemonBlast = preload("res://scripts/demon_blast.gd")
const BLAST_RADIUS := 4.5        # props within this get blown back (first guess)
const BLAST_SHOVE := 7.0


# A blessing hit a demon: a small burst of fire and sparks there, on every screen.
# A blessing (or book) hit a disguised demon: it's shoved like the prop it looks like would be (Ted, Nov 27:
# "props and demons-as-props can be knocked over by... projectiles").
func shove_hit(thing: Node, shot_velocity: Vector3) -> void:
	if is_authority() and thing is BotDemon:
		_jingle_of(thing)
	if is_authority() and is_instance_valid(thing) and not thing is BotDemon:   # (players; practice bots stay put)
		var flat := Vector3(shot_velocity.x, 0.0, shot_velocity.z)
		bump(thing, flat.normalized() * minf(flat.length() * 0.02, 1.6), null)   # (a blessing is light: a nudge)


func demon_hit_fx(pos: Vector3) -> void:
	if is_authority():
		broadcast_fx("hit_blast", [pos])


func demon_explosion(pos: Vector3) -> void:
	var b := DemonBlast.new()
	add_child(b)
	b.global_position = pos
	var asp: AudioStreamPlayer = _sounds["boom"]
	asp.play()   # (no random pitch: _play's would use the shared random numbers)
	var d := player.global_position.distance_to(pos)
	if d < 16.0:
		player.shake(lerpf(0.6, 0.1, d / 16.0))
	if round_root:
		_blast_props(pos, BLAST_RADIUS, BLAST_SHOVE)


# Our throw hit a demon: ding, and flash a red X on the crosshair.
func _on_hit_confirmed() -> void:
	_play("hit")
	_hitmarker_time = 0.3
	if mode == "practice":
		powerups.angels_made_progress()


func _on_taunted(taunt_name: String) -> void:
	taunt_label.text = "\"%s\"" % Taunts.label(taunt_name)
	_taunt_label_time = 1.5
	if net:
		net.on_local_taunt(taunt_name)


# Demons who sit still too long during the hunt taunt anyway (the host decides when).
# (Dec 13: no words, just a big 5, 4, 3, 2, 1 on this demon's screen, then the taunt: still_countdown.gd)
var _still_count: Label


func still_warning(seconds: float) -> void:
	if _still_count == null:
		_still_count = load("res://scripts/still_countdown.gd").new()
		center_label.get_parent().add_child(_still_count)
	_still_count.start(seconds, player)


func forced_taunt(taunt_name: String) -> void:
	player.forced_taunt(taunt_name)
	if _still_count != null:
		_still_count.stop()


# A short message that has nothing to do with the round (the connection, the size of the writing): to be seen over any page, and in Creative.
# What tells of the round itself is _toast's: it stays out of sight under the paused menu, as it may say which side one is on.
func notice(text: String, seconds: float) -> void:
	if menus.base != "":
		menus.say(text, seconds)
	elif mode == "editor" and editor != null:
		editor._say(text, seconds)
	else:
		_toast(text, seconds)


func _toast(text: String, seconds: float) -> void:
	if menus.base in ["main", "lobby"]:
		menus.say(text, seconds)   # (they lie over it)
		return
	center_label.text = text
	_toast_time = seconds


# A warning that must be read even over the menus and the lobby (Ted, Dec 6: the "someone has the map open" note
# was hidden behind the menu window): red, on its own layer above everything, near the top of the screen.
var _alert_panel: PanelContainer
var _alert_label: Label
var _alert_until := 0


func alert(text: String, seconds: float) -> void:
	if _alert_panel == null:
		var layer := CanvasLayer.new()
		layer.layer = 120
		add_child(layer)
		_alert_panel = PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.12, 0.02, 0.02, 0.92)
		sb.border_color = Color(0.95, 0.25, 0.2)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(16)
		_alert_panel.add_theme_stylebox_override("panel", sb)
		_alert_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_alert_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_alert_panel.position.y = 70
		_alert_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_alert_panel)
		_alert_label = Label.new()
		_alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_alert_label.add_theme_font_size_override("font_size", 26)
		_alert_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))
		_alert_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_alert_label.add_theme_constant_override("outline_size", 6)
		_alert_panel.add_child(_alert_label)
	_alert_label.text = text
	_alert_panel.reset_size()
	_alert_panel.visible = true
	var stamp := Time.get_ticks_msec()
	_alert_until = stamp
	get_tree().create_timer(seconds).timeout.connect(func():
		if _alert_until == stamp and _alert_panel != null:
			_alert_panel.visible = false)


var _hud_hit_mark := true   # (the crosshair's look last set: true so the first frame sets the plain "+")


func _update_hud(delta: float) -> void:
	# Standing at the shrine: say how to use it.
	var at_shrine := (state == State.HIDING or state == State.HUNTING) and near_shrine(player.global_position) \
			and not player.frozen
	if at_shrine and not _was_at_shrine and not shrine_panel.visible:
		_toast("Press %s to swap your skills" % Keybinds.key_name("shrine") + (" (leave your prop first)" if player.possessed_type != "" else ""), 2.5)
	_was_at_shrine = at_shrine
	var want_board: bool = mode != "menu" and Input.is_action_pressed("scoreboard") \
			and menus.base == ""
	if want_board and not scoreboard_panel.visible:
		_fill_scoreboard()
	scoreboard_panel.visible = want_board
	center_label.modulate.a = 0.0 if want_board else 1.0   # don't overlap the roster
	_ping_timer -= delta
	if _ping_timer <= 0.0:
		_ping_timer = 0.5
		_hud_keys = [Keybinds.current("skill_1"), Keybinds.current("rmb"), Keybinds.current("melee")]
		map_name_label.show_map(map_data)
		if mode == "online" and net:
			if net.is_host:
				ping_label.text = "You're hosting"
				ping_label.remove_theme_color_override("font_color")
			else:
				var ms: int = net.my_ping()
				ping_label.text = "Ping: %s" % ("%d ms" % ms if ms >= 0 else "...")
				ping_label.add_theme_color_override("font_color", _ping_color(ms))
		else:
			ping_label.text = ""
	_toast_time -= delta
	if _toast_time <= 0.0:
		center_label.text = ""
	var in_game := mode != "menu" and state != State.LOBBY
	# (blindfolded, Whack-an-Imp fills the screen and has a clock of its own: the gauges would sit on its cloud holes)
	var on_screen: bool = in_game and not (waiting_game != null and waiting_game.visible)
	status_label.visible = on_screen
	crosshair.visible = in_game and not (is_instance_valid(player) and player.aim_forfeit())   # (an angel looking back with Alt: Dec 7)
	_update_chat_hint()
	var t := maxi(int(ceil(time_left)), 0)
	var clock := "%d:%02d" % [t / 60, t % 60]
	var phase := "Hiding" if state == State.HIDING else ("Exorcising" if state == State.HUNTING else "Round over")
	if time_left < 0.0 and state == State.HUNTING:
		phase = "Testing"   # (an untimed test from Creative: no clock)
	var text := phase + ("  " + clock if state != State.ENDED and time_left >= 0.0 else "")
	if role == "angel":
		text += "      Demons left: %d" % bots_left
	if status_label.text != text:
		status_label.text = text

	_hurt_time -= delta
	hurt_rect.color.a = clampf(_hurt_time, 0.0, 0.25) * (0.6 if SoftFlashes.on else 1.4)
	heat_rect.visible = player.burning > 0.0
	white_rect.visible = player.blinded > 0.0 and role == "angel" and state == State.HUNTING
	if white_rect.visible:
		BlindPowder.veil(white_rect, Skills.blind_look(player.blinded, player.blind_fade))
	if heat_rect.visible:
		(heat_rect.material as ShaderMaterial).set_shader_parameter("strength", clampf(player.burning / Skills.fire_linger(), 0.25, 1.0))
	if player.burning > 0.0:   # standing in demon fire: orange glow at the edges of sight
		hurt_rect.color = Color(1.0, 0.45, 0.05, maxf(hurt_rect.color.a, 0.18 + SoftFlashes.beat(sin(Time.get_ticks_msec() * 0.02) * 0.05)))
	else:
		hurt_rect.color = Color(0.9, 0.05, 0.05, hurt_rect.color.a)
	hurt_rect.visible = hurt_rect.color.a > 0.0   # (a see-through one is still blended over the whole screen)

	_hitmarker_time -= delta
	# (Dec 9 night, frame cost: theme overrides only when the mark changes; re-adding them every frame made the
	# label recompute its theme and size each frame)
	var hit_mark := _hitmarker_time > 0.0
	if hit_mark != _hud_hit_mark:
		_hud_hit_mark = hit_mark
		if hit_mark:
			crosshair.text = "X"
			crosshair.add_theme_color_override("font_color", Color(1.0, 0.2, 0.15))
			crosshair.add_theme_font_size_override("font_size", 40)
		else:
			crosshair.text = "+"
			crosshair.remove_theme_color_override("font_color")
			crosshair.add_theme_font_size_override("font_size", 28)

	_taunt_label_time -= delta
	if _taunt_label_time <= 0.0:
		taunt_label.text = ""
	_bonus_time -= delta
	bonus_label.modulate.a = clampf(_bonus_time, 0.0, 1.0)
	# Power-ups we have going, and Cherub Sense's alarm around us.
	effect_icons.visible = in_game
	effect_icons.show_effects(_my_effects())
	# Our own aura, the same as everyone else sees on us (not in first person: it'd
	# be in our face; and never while disguised or invisible, like for everyone).
	if my_aura == null:
		my_aura = Aura.new()
		player.add_child(my_aura)
	var show_aura: bool = in_game and not player.first_person[player.role] and player.possessed_type == "" and player.vanish_time <= 0.0
	my_aura.set_kind(Aura.shown_kind(player.powerups) if show_aura else "")
	powerup_label.text = ""   # (power-ups show as icons in the top-right now)
	_update_sense_bubble(delta)
	if relics.visible != on_screen:
		relics.visible = on_screen
	if on_screen:
		relics.show_values(_hud_values(), delta)

	hold_bar.visible = player.hold_fraction > 0.0
	hold_fill.size.x = 80.0 * player.hold_fraction
	if player.hold_fraction > 0.0:
		hint_label.text = ""
	elif role == "demon" and player.look_target_type != "" and in_game:
		# (clicking makes you a copy; only the Possess skill takes over the real thing: Wife's notes, Nov 21)
		var what := PropLib.label(player.look_target_type)
		var line := "Click: become a copy of the %s" % what
		if player.loadout["demon"].has("possess"):
			var slot: int = player.loadout["demon"].find("possess")
			line += "\n%s: possess it" % Keybinds.key_name("skill_1" if slot == 0 else "rmb")
		hint_label.text = line   # (set once: set twice a frame, the label was laid out again every frame)
	elif player.door_hint != "" and in_game:
		hint_label.text = "%s: %s" % [Keybinds.key_name("animate"), player.door_hint]
	elif in_game and PowerLinks.hint != "":
		hint_label.text = PowerLinks.hint   # (powerables: "X: throw the lever")
	else:
		hint_label.text = ""
	# What you look like right now, top left
	disguise_label.text = "Disguised as: %s" % PropLib.label(player.possessed_type) 			if role == "demon" and in_game and player.possessed_type != "" else ""
	map_name_label.visible = on_screen
	map_name_label.place(disguise_label.text != "", status_label.position.x)
