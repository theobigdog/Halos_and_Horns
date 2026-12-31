# Animated props (Ted's prop list, Nov 26: "about 35% of props animatable"; his spreadsheet says which and
# what they do). A demon disguised as one presses E (the "animate" key) to make it do its thing: light or
# snuff a candle, take a bite, pop a cork, open a chest a crack, spill the coins...
#
# How it works: PropLib.make_visual() calls dress() on every prop it builds, real ones and disguises alike,
# so a lit candle looks the same either way. press() plays the n-th press on a visual (the demon's own, and
# on every other screen the host's "prop_anim" message). Toggles go by whether n is odd or even, so a missed
# message can't leave screens disagreeing for long. It's all visuals: nothing here changes a prop's shape,
# and it never runs on a real prop, only on a disguise (or a practice bot).
#
# The KayKit models are mostly one solid mesh, but their loose bits (coins, plates, corks, pillows, carrots,
# candle wicks) are separate "islands" of triangles. islands() finds them once per model (cached), and
# prop_animator.gd lifts the ones it needs out into their own MeshInstances to move them.
extends RefCounted

const Models = preload("res://scripts/models.gd")
const PlainFirst = preload("res://scripts/plain_first.gd")
# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var Animator: GDScript:
	get:
		if Animator == null:
			Animator = load("res://scripts/prop_animator.gd")
		return Animator
const Armoury = preload("res://scripts/armoury.gd")
const Band = preload("res://scripts/band.gd")
const BandMusic = preload("res://scripts/band_music.gd")
const BandPlayer = preload("res://scripts/band_player.gd")
const Bookshelves = preload("res://scripts/bookshelves.gd")
const ToolProps = preload("res://scripts/tool_props.gd")
const MedievalProps = preload("res://scripts/medieval_props.gd")
const Outhouse = preload("res://scripts/outhouse.gd")
const SportsProps = preload("res://scripts/sports_props.gd")   # (Dec 21)
const SandboxProps = preload("res://scripts/sandbox_props.gd")   # (Dec 22)
const YardProps = preload("res://scripts/yard_props.gd")   # (Dec 22)
const LostProps = preload("res://scripts/lost_props.gd")   # (Dec 28: its umbrellas)
const TropicalFruit = preload("res://scripts/tropical_fruit.gd")   # (Dec 23)
const TownProps = preload("res://scripts/town_props.gd")   # (Dec 25)
const OfficeProps = preload("res://scripts/office_props.gd")   # (Dec 26)
const Sandcastle = preload("res://scripts/sandcastle.gd")   # (Dec 25)
const FlatTV = preload("res://scripts/flat_tv.gd")   # (Dec 25)
const ElectronicsProps = preload("res://scripts/electronics_props.gd")   # (Dec 26)
const ClockProps = preload("res://scripts/clock_props.gd")   # (Dec 26)
const ToyProps = preload("res://scripts/toy_props.gd")   # (Dec 27)
const HouseholdProps = preload("res://scripts/household_props.gd")   # (Dec 27)
const PropaneProp = preload("res://scripts/propane_prop.gd")   # (Dec 27)
const ShopKit = preload("res://scripts/coffee_props_kit.gd")   # (Dec 27)
const PoolProps = preload("res://scripts/pool_props.gd")   # (Dec 24)
const CoffinDance = preload("res://scripts/coffin_dance.gd")   # (Dec 26)

# kind -> what the hint says ("E: <verb>")
const VERBS := {
	"light": "light it / put it out", "lamp": "switch it on / off", "lid": "peek out", "fridge": "open the door",
	"oven": "open / shut the door", "bite": "take a bite", "hop": "rattle the dishes", "spill": "spill the coins",
	"disarray": "mess it up", "dirty": "dirty / clean the dishes", "blood": "bloody it", "squirt": "squirt",
	"scribble": "scribble on it", "unroll": "unroll it", "burners": "light the burners", "drain": "pour some out",
	"cork": "pop the cork", "bed": "unmake / make the bed", "sofabed": "pull out the bed", "recline": "put your feet up",
	"picture": "change the picture", "ooze": "ooze", "rock": "rock", "fuse": "LIGHT THE FUSE (you'll blow up!)",
	"jack": "light / snuff the candle", "swarm": "stir up the bees",
	"rocket": "LIFT OFF (change back before it bursts, or go up with it!)",
	"band": "play / stop (everyone will hear you!)", "arrows": "have it shot at",
	"mixer": "switch it on / off", "grate": "grate some cheese", "frost": "frost them! (it hits YOUR screen)",
	"royal": "the Queen's lap of honour", "storm": "PACKET STORM", "roar": "roar", "poke": "poke!", "slide": "slide the loaf out",
	"roll": "roll out the dough", "gnash": "snap its jaws", "rainbow": "run the brews through a rainbow", "eyes": "wake the eyes",
	"squeak": "flap and squeak",   # (Sarge the penguin: Dec 10)
	"print": "print a page",   # ("HP" the printer: Dec 11)
	"disco": "set it spinning / stop it", "carol": "sing a carol", "pelt": "throw snowballs",   # (Dec 13)
	"foam": "spray foam",   # (Dec 16: the fire extinguisher)
	# (Dec 20: the bookshelves and bookcases, bookshelves.gd: angels', demons', plain, contemporary, medieval)
	"flutter": "let a book stretch its wings", "chomp": "let a book bite", "secret": "pull the secret book",
	"topple": "knock the books over", "rattle": "rattle a chained book",
}

# The explosives (Ted, Nov 26: "they result in the possessed demon exploding and dying as well... it could even
# stun the angels for a second or two"). First guesses.
const FUSE_TIME := 1.5       # s from pressing E to the bang
const KABOOM_RADIUS := 6.0   # m: angels this close are dazed
const KABOOM_DAZE := 1.5     # s they can't move or throw
const COOLDOWN := 0.5        # s between presses (the host allows a little less): the tricks, which take a moment to play
# What stays as it was left (a light, a lid, a mess: STATEFUL) goes over as fast as the key does (Dec 25: hammering E should
# make a light flicker): half a second between presses swallowed most of them.
const FLIP_COOLDOWN := 0.05  # s: quicker than any finger (first guess)

# Firework rockets (Ted, Nov 29: "when triggered, the firework rocket immediately begins to shoot vertically
# into the air, peaks, and then explodes. If the demon is smart, and transforms back into demon form, after
# the rocket lifts off, but before it explodes, then the explosion does NOT occur, and the demon is fine.
# Otherwise, they die"). First guesses: about 17 m up.
const ROCKET_SPEED := 12.0   # m/s straight up while it burns
const ROCKET_BURN := 1.1     # s of burn
const ROCKET_TIME := 1.8     # s from lift-off to the burst (about its peak)

static var TABLE := _build()


static func _build() -> Dictionary:
	var t := {}
	# Lights. "on": lit to begin with (otherwise: lit if the model has a flame of its own).
	# "at": where a flame goes when the model has no wick to put it on.
	t["lamp"] = {"kind": "lamp", "classic": true, "on": true}
	for id in ["furniture/lamp_standing", "furniture/lamp_table"]:
		t[id] = {"kind": "lamp", "on": false}
	for id in ["halloween/candle", "halloween/candle_melted", "halloween/candle_thin", "halloween/candle_triple",
			"dungeon/candle", "dungeon/candle_lit", "dungeon/candle_melted", "dungeon/candle_thin",
			"dungeon/candle_thin_lit", "dungeon/candle_triple", "dungeon/table_small_decorated_A", "dungeon/torch_lit"]:
		t[id] = {"kind": "light"}
	t["dungeon/torch"] = {"kind": "light", "at": [Vector3(0.0, 0.7, 0.0)], "flame": 2.6}
	t["halloween/skull_candle"] = {"kind": "light", "on": true}
	for id in ["halloween/pumpkin_orange_jackolantern", "halloween/pumpkin_yellow_jackolantern"]:   # (hand-built Dec 9 night: a candle inside)
		t[id] = {"kind": "light", "on": true}
	t["halloween/shrine_candles"] = {"kind": "light", "on": true}
	for id in ["halloween/lantern_standing", "halloween/lantern_standing_victorian", "halloween/lantern_standing_gothic",
			"halloween/lantern_standing_carriage"]:
		t[id] = {"kind": "light", "on": true, "at": [Vector3(0.0, 0.3, 0.0)], "flame": 1.4}   # (flames of their own: lanterns.gd)
	t["acre_lamp"] = {"kind": "light", "on": true, "at": [Vector3(0.0, 0.92, 0.0)], "flame": 1.4}   # (Dec 23: a flame and a globe of its own, acre_props.gd)
	t["tiki_torch"] = {"kind": "light"}   # (Dec 24: its flame and where that goes are its own, tiki_torch.gd)
	t["halloween/bench_decorated"] = {"kind": "light", "on": false, "at": [Vector3(-0.44, 0.62, 0.0)], "flame": 1.4}
	# Chests and trunks: the lid lifts a crack and drops shut.
	for id in ["dungeon/chest", "dungeon/chest_gold"]:
		t[id] = {"kind": "lid", "node": "chest_lid"}
	for size in ["large", "medium", "small"]:
		for v in ["A", "B", "C"]:
			t["dungeon/trunk_%s_%s" % [size, v]] = {"kind": "lid", "seam": 0.56}
	for id in ["restaurant/fridge_A", "restaurant/fridge_A_decorated", "restaurant/fridge_B"]:
		t[id] = {"kind": "fridge"}
	t["restaurant/oven"] = {"kind": "oven"}
	# Food. "food": which islands can be bitten (colourful ones, unless "dull"), "min_y" above the table/plate,
	# "max_h" skips tall things (bottles), "r": bite size.
	t["restaurant/food_dinner"] = {"kind": "bite", "r": 0.12}
	t["restaurant/food_ingredient_ham_cooked"] = {"kind": "bite", "r": 0.16}
	t["restaurant/food_ingredient_ham_trash"] = {"kind": "bite", "r": 0.16, "dull": true, "gag": true}
	t["restaurant/table_round_A_decorated"] = {"kind": "bite", "r": 0.13, "min_y": 0.765, "max_h": 0.35}   # (above the table top: 0.75)
	t["dungeon/plate_food_A"] = {"kind": "bite", "r": 0.13}
	t["restaurant/dishrack_plates"] = {"kind": "hop", "pick": [Color("d3dadd")]}
	t["dungeon/plate_stack"] = {"kind": "hop", "stack": true}   # (nested plates: prop_animator._hop fans the top four up together)
	t["dungeon/table_small_decorated_B"] = {"kind": "spill", "min_y": 0.74}
	t["restaurant/kitchentable_A_large_decorated"] = {"kind": "disarray", "min_y": 0.74}
	t["restaurant/kitchentable_sink_large_decorated"] = {"kind": "dirty", "min_y": 0.48}
	t["restaurant/knife"] = {"kind": "blood"}
	t["restaurant/ketchup"] = {"kind": "squirt", "color": Color(0.75, 0.05, 0.03)}
	t["restaurant/mustard"] = {"kind": "squirt", "color": Color(0.95, 0.72, 0.08)}
	t["restaurant/menu"] = {"kind": "scribble"}
	t["restaurant/papertowel"] = {"kind": "unroll"}
	for id in ["restaurant/stove_multi", "restaurant/stove_multi_decorated", "restaurant/stove_single"]:
		t[id] = {"kind": "burners"}
	t["dungeon/keg"] = {"kind": "drain"}
	for b in ["A_brown", "A_green", "A_labeled_brown", "A_labeled_green", "B_brown", "B_green", "C_brown", "C_green"]:
		t["dungeon/bottle_" + b] = {"kind": "cork"}
	for id in ["furniture/bed_double_B", "furniture/bed_single_B"]:
		t[id] = {"kind": "bed", "pillow": Color("dee4e6"), "blanket": Color("5f9bcd"), "rumpled": "res://scripts/finish_home.gd"}
	for id in ["dungeon/bed_decorated", "dungeon/bed_frame"]:
		t[id] = {"kind": "bed", "pillow": Color("d6c7b8"), "blanket": Color("8d837c"), "rumpled": "res://scripts/refined_dungeon.gd"}
	t["furniture/couch_pillows"] = {"kind": "sofabed"}
	t["furniture/armchair_pillows"] = {"kind": "recline"}
	for id in ["furniture/pictureframe_standing_A", "furniture/pictureframe_standing_B"]:
		t[id] = {"kind": "picture"}
	# (the pickle has no E action: it just leaves its slime trail when it moves, slime_trail.gd; Ted, Nov 27)
	# New props (extra_props.gd)
	t["rocking_chair"] = {"kind": "rock"}
	t["beehive"] = {"kind": "swarm"}   # (Ted's wife, Nov 27)
	for id in ["tnt_crate", "dynamite_bundle", "powder_keg"]:
		t[id] = {"kind": "fuse"}
	for id in ["jack_o_lantern_grin", "jack_o_lantern_scary", "jack_o_lantern_goofy"]:
		t[id] = {"kind": "jack", "on": true}
	t["medieval/target"] = {"kind": "arrows"}   # (Ted, Dec 1)
	t["bakery_baguette"] = {"kind": "slide"}   # (Dec 6: bakery_props.gd)
	t["bakery_rolling_pin"] = {"kind": "roll"}   # (Ted, Dec 7)
	t["stand_mixer"] = {"kind": "mixer"}   # (the bakery, Dec 3: bakery_props.gd)
	t["cheese_grater"] = {"kind": "grate"}
	t["cakie"] = {"kind": "frost"}
	t["honey_pot"] = {"kind": "royal"}   # (keepsake_props.gd, Dec 3)
	t["server_rack"] = {"kind": "storm"}
	t["pteranodon_jessique"] = {"kind": "roar", "fierce": true}
	t["pteranodon_father_sky"] = {"kind": "roar", "fierce": false}
	t["pokey_cactus"] = {"kind": "poke"}
	t["evil_pot_gnasher"] = {"kind": "gnash"}   # (Sara, Dec 8: evil_flora.gd builds it in moving parts)
	t["potion_test_tubes"] = {"kind": "rainbow"}   # (Ted, Dec 9: potion_props.gd)
	t["potion_eye_jar"] = {"kind": "eyes"}
	t["sarge_penguin"] = {"kind": "squeak"}   # (Ted, Dec 10: penguin_prop.gd builds him in moving parts)
	t["printer_hp"] = {"kind": "print"}   # (Ted, Dec 11: printer_prop.gd, a page slides out of the tray)
	t["party_disco_ball"] = {"kind": "disco"}   # (Sara, Dec 13: "sparkle and reflect light and maybe spin")
	t["snowman_angel"] = {"kind": "carol"}   # (Sara, Dec 13: notes over its head, a choir song)
	t["snowman_demon"] = {"kind": "pelt"}    # (and the demon throws snowballs)
	t["fire_extinguisher"] = {"kind": "foam"}   # (Dec 16, Ted's wife: foam out of the nozzle; fire_extinguisher.gd, foam_spray.gd)
	for id: String in Bookshelves.TYPES:   # (Dec 20: each style its own trick)
		t[id] = {"kind": Bookshelves.KINDS[Bookshelves.style(id)]}
	for id: String in ToolProps.SPECS:   # (Dec 20: the tools)
		if ToolProps.act(id) != "":
			t[id] = {"kind": ToolProps.act(id)}
	for id: String in MedievalProps.SPECS:   # (Dec 21)
		t[id] = {"kind": MedievalProps.act(id), "on": true}   # ("on": the candle stand is lit to begin with)
	for p: Array in Outhouse.PROPS:
		t[p[0]] = {"kind": "o_peek"}   # (Dec 21: the door opens, a demon peeks out, the door slams)
	for id: String in SportsProps.SPECS:   # (Dec 21: the basketball bounces, the bikes ring and honk)
		if SportsProps.act(id) != "":
			t[id] = {"kind": SportsProps.act(id)}
	for id: String in SandboxProps.ACTS:   # (Dec 22: the toy digger digs, the toy dump truck tips)
		t[id] = {"kind": SandboxProps.act(id)}
	for id: String in YardProps.SPECS:   # (Dec 22: the birdhouse's bird...)
		t[id] = {"kind": YardProps.act(id)}
	for id: String in TropicalFruit.SPECS:   # (Dec 23: the pineapple hulas...)
		if TropicalFruit.act(id) != "":
			t[id] = {"kind": TropicalFruit.act(id)}
	t[Sandcastle.ID] = {"kind": "c_crumble"}   # (Dec 25)
	for id: String in ElectronicsProps.SPECS:   # (Dec 26)
		t[id] = {"kind": ElectronicsProps.act(id)}
	for id: String in FlatTV.SPECS:   # (Dec 25)
		t[id] = {"kind": "v_tv"}
	for id: String in ClockProps.SPECS:   # (Dec 26: they strike)
		t[id] = {"kind": ClockProps.act(id)}
	for id: String in LostProps.SPECS:   # (Dec 28: an umbrella opens and shuts)
		if LostProps.act(id) != "":
			t[id] = {"kind": LostProps.act(id)}
	for id: String in ToyProps.SPECS:   # (Dec 27: the lid opens, the train rolls)
		t[id] = {"kind": ToyProps.act(id)}
	for id: String in HouseholdProps.SPECS:   # (Dec 27: the closet gasps, the washer turns...)
		t[id] = {"kind": HouseholdProps.act(id)}
	for id: String in PropaneProp.SPECS:   # (Dec 27: the propane tank hisses and hops)
		t[id] = {"kind": PropaneProp.act(id)}
	for id: String in ShopKit.ids():   # (Dec 27: the coffee shop, the market, the carnival: each has a move of its own)
		t[id] = {"kind": ShopKit.act(id)}
	for id: String in TownProps.SPECS:   # (Dec 25: the grill lights, the garbage can dents...)
		t[id] = {"kind": TownProps.act(id)}
	for id: String in OfficeProps.SPECS:   # (Dec 26: the office chair spins...)
		t[id] = {"kind": OfficeProps.act(id)}
	for id: String in PoolProps.SPECS:   # (Dec 24: the ducky squeaks...)
		t[id] = {"kind": PoolProps.act(id)}
	t[CoffinDance.ID] = {"kind": CoffinDance.KIND}   # (Dec 26)
	for id: String in Armoury.ROCKETS:
		t[id] = {"kind": "rocket"}
	for id: String in Band.players():   # (the instruments: each plays its own part of the band's song, band_music.gd)
		t[id] = {"kind": "band"}
	return t


static func entry(type_name: String) -> Dictionary:
	return TABLE.get(type_name.get_slice("!", 0).get_slice("^", 0).get_slice("#", 0).get_slice("@", 0), {})


static func kind(type_name: String) -> String:
	return entry(type_name).get("kind", "")


static func can_animate(type_name: String) -> bool:
	return kind(type_name) != ""


# Kinds that stay the way they were left (a lit candle, an open oven, a messy table): a prop placed on a map
# can start the round in either state (Ted, Nov 26), set in Creative. Everything starts "off".
const STATEFUL := ["light", "lamp", "jack", "oven", "spill", "disarray", "dirty", "blood", "bed", "sofabed",
		"recline", "picture", "swarm", "band", "mixer", "disco", "y_shade", "y_fold",
		"b_grill", "b_dent",   # (Dec 25: town_props.gd)
		"p_fold", "p_lounge",   # (Dec 24: pool_props.gd)
		"c_crumble", "v_tv",   # (Dec 25: sandcastle.gd, flat_tv.gd)
		"e_monitor", "e_crt", "e_tower", "e_computer", "e_laptop", "e_console", "e_arcade",   # (Dec 26: electronics_props.gd)
		"n_lid",   # (Dec 27: toy_props.gd)
		"h_closet", "h_fan", "l_washer", "l_dryer", "l_fold",   # (Dec 27: household_props.gd)
		"coffee_menu_board", "coffee_latte",   # (Dec 27: coffee_props_kit.gd)
		LostProps.BROLLY]   # (Dec 28: lost_props.gd)
const PICTURES := 4   # (the pictures "picture" goes through, after the one it came with)


static func has_state(type_name: String) -> bool:
	return kind(type_name) in STATEFUL


static func cooldown(type_name: String) -> float:
	return FLIP_COOLDOWN if has_state(type_name) else COOLDOWN


# How many states it has: 2 for on/off, more for the picture and the TV (its program and on/off in one).
static func state_count(type_name: String) -> int:
	if kind(type_name) == "v_tv":
		return FlatTV.state_count()
	return PICTURES + 1 if kind(type_name) == "picture" else (2 if has_state(type_name) else 1)


# What a placed prop's state is called in Creative.
static func state_name(type_name: String, n: int) -> String:
	match kind(type_name):
		"light", "lamp", "jack": return "lit" if n % 2 == 1 else "out"
		"oven", "sofabed": return "open" if n % 2 == 1 else "shut"
		"recline": return "reclined" if n % 2 == 1 else "upright"
		"bed": return "unmade" if n % 2 == 1 else "made"
		"swarm": return "swarming" if n % 2 == 1 else "quiet"
		"band": return "playing" if n % 2 == 1 else "silent"
		"mixer": return "running" if n % 2 == 1 else "off"
		"disco": return "spinning" if n % 2 == 1 else "still"
		"spill": return "spilled" if n % 2 == 1 else "stacked"
		"disarray": return "messy" if n % 2 == 1 else "tidy"
		"dirty": return "dirty" if n % 2 == 1 else "clean"
		"blood": return "bloody" if n % 2 == 1 else "clean"
		"y_shade", "y_fold": return YardProps.TOGGLES[kind(type_name)][n % 2]   # (Dec 22)
		"b_grill", "b_dent": return TownProps.TOGGLES[kind(type_name)][n % 2]   # (Dec 25)
		"c_crumble": return Sandcastle.TOGGLES["c_crumble"][n % 2]   # (Dec 25)
		"v_tv": return FlatTV.state_name(n)   # (Dec 25)
		"e_monitor", "e_crt", "e_tower", "e_computer", "e_laptop", "e_console", "e_arcade": return ElectronicsProps.TOGGLES[kind(type_name)][n % 2]   # (Dec 26)
		"n_lid": return ToyProps.TOGGLES[kind(type_name)][n % 2]   # (Dec 27)
		LostProps.BROLLY: return LostProps.TOGGLES[LostProps.BROLLY][n % 2]   # (Dec 28)
		"h_closet", "h_fan", "l_washer", "l_dryer", "l_fold": return HouseholdProps.state_name(kind(type_name), n)   # (Dec 27)
		"coffee_menu_board", "coffee_latte": return ShopKit.toggles(kind(type_name))[n % 2]   # (Dec 27)
		"p_fold", "p_lounge": return PoolProps.TOGGLES[kind(type_name)][n % 2]   # (Dec 24)
		"picture": return "its own picture" if n == 0 else "picture %d" % ((n - 1) % PICTURES + 1)
	return ""


# Put a prop straight into its n-th state (quietly: no sounds as a round starts).
static func set_state(visual: Node3D, type_name: String, n: int) -> void:
	if n <= 0 or not has_state(type_name) or not is_instance_valid(visual):
		return
	PlainFirst.again(visual, 1000)
	var a := _animator(visual, type_name)
	a.quiet = true
	a.press(n)
	a.arrive()
	a.quiet = false


# Back to how it stands after n presses, 0 too, without a sound: a press the host refused (net_game.gd). On or off only.
static func put_back(visual: Node3D, type_name: String, n: int) -> void:
	if state_count(type_name) != 2 or not is_instance_valid(visual):
		return
	PlainFirst.again(visual, 1000)
	var a := _animator(visual, type_name)
	a.quiet = true
	a.press(maxi(n, 0))
	a.arrive()
	a.quiet = false


static func is_explosive(type_name: String) -> bool:
	return kind(type_name) == "fuse"


static func is_rocket(type_name: String) -> bool:
	return kind(type_name) == "rocket"


static func verb(type_name: String) -> String:
	if Sandcastle.VERBS.has(kind(type_name)):   # (Dec 25)
		return Sandcastle.VERBS[kind(type_name)]
	if CoffinDance.VERBS.has(kind(type_name)):   # (Dec 26)
		return CoffinDance.VERBS[kind(type_name)]
	if ElectronicsProps.VERBS.has(kind(type_name)):   # (Dec 26)
		return ElectronicsProps.VERBS[kind(type_name)]
	if ClockProps.VERBS.has(kind(type_name)):   # (Dec 26)
		return ClockProps.VERBS[kind(type_name)]
	if LostProps.VERBS.has(kind(type_name)):   # (Dec 28)
		return LostProps.VERBS[kind(type_name)]
	if ToyProps.VERBS.has(kind(type_name)):   # (Dec 27)
		return ToyProps.VERBS[kind(type_name)]
	if HouseholdProps.VERBS.has(kind(type_name)):   # (Dec 27)
		return HouseholdProps.VERBS[kind(type_name)]
	if PropaneProp.VERBS.has(kind(type_name)):   # (Dec 27)
		return PropaneProp.VERBS[kind(type_name)]
	if ShopKit.has(kind(type_name)):   # (Dec 27)
		return ShopKit.verb(kind(type_name))
	if FlatTV.VERBS.has(kind(type_name)):   # (Dec 25)
		return FlatTV.VERBS[kind(type_name)]
	if TownProps.VERBS.has(kind(type_name)):   # (Dec 25)
		return TownProps.VERBS[kind(type_name)]
	if OfficeProps.VERBS.has(kind(type_name)):   # (Dec 26)
		return OfficeProps.VERBS[kind(type_name)]
	if PoolProps.VERBS.has(kind(type_name)):   # (Dec 24)
		return PoolProps.VERBS[kind(type_name)]
	return VERBS.get(kind(type_name), ToolProps.VERBS.get(kind(type_name), MedievalProps.VERBS.get(kind(type_name), Outhouse.VERBS.get(kind(type_name), SportsProps.VERBS.get(kind(type_name), SandboxProps.VERBS.get(kind(type_name), YardProps.VERBS.get(kind(type_name), TropicalFruit.VERBS.get(kind(type_name), ""))))))))


# Called on every prop visual as it's built: things that look different from the start (a lit candle gets
# its flame, a jack-o'-lantern glows) are set up here, so real props and disguises match.
static func dress(visual: Node3D, type_name: String) -> void:
	var e := entry(type_name)
	if e.is_empty():
		return
	if e["kind"] in ["light", "lamp", "jack", "frost"]:   # (Cakie's candles flicker from the start)
		_animator(visual, type_name)
	elif e["kind"] == "band":
		BandMusic.want(Band.instrument(type_name))   # (its music is loaded in the background, ready for when it plays)


# One put back off the disk as it stood after `dress` (finished_pieces.gd): what isn't on the prop itself.
static func back(_visual: Node3D, type_name: String) -> void:
	if kind(type_name) == "band":
		BandMusic.want(Band.instrument(type_name))


# The n-th press of E on this visual (n = 1, 2, 3...).
static func press(visual: Node3D, type_name: String, n: int) -> void:
	if not is_instance_valid(visual) or not can_animate(type_name):
		return
	PlainFirst.again(visual)
	_animator(visual, type_name).press(n)


static func _animator(visual: Node3D, type_name: String) -> Node3D:
	var a := visual.get_node_or_null("PropAnim")
	if a == null:
		a = Animator.new()
		a.name = "PropAnim"
		if "#" in type_name:
			a.placed = int(type_name.get_slice("#", 1).get_slice("!", 0).get_slice("^", 0).get_slice("@", 0))   # (how the map put it there: the TV's program, Dec 25)
		a.setup(type_name.get_slice("!", 0).get_slice("^", 0).get_slice("#", 0).get_slice("@", 0), entry(type_name), visual)
		visual.add_child(a)
	return a


# ---------- islands: each model's loose pieces ----------

# [{mi: path from the holder, s: surface, tris: PackedInt32Array (triangle numbers), box: AABB (holder space),
#   col: Color (texture colour under it), top: Vector3 (its highest point)}], cached per model.
static var _islands := {}


static func islands(id: String, holder: Node3D) -> Array:
	# (kept per mesh, not just per model: the rounded-out meshes of Medium / High graphics and the plain ones of Low
	# number their triangles differently, and the setting can change while the game runs)
	var parts := []
	var key := id
	for c in holder.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if not mi.mesh is ArrayMesh or mi.get_parent().get_script() == Animator:
			continue
		parts.append(mi)
		key += ":%d" % mi.mesh.get_instance_id()
	if _islands.has(key):
		return _islands[key]
	var out := []
	for mi: MeshInstance3D in parts:
		var xf := Models._to_holder(mi, holder)
		var mesh: ArrayMesh = mi.mesh
		for si in mesh.get_surface_count():
			out.append_array(_surface_islands(mesh, si, xf, holder.get_path_to(mi)))
	_islands[key] = out
	return out


static func _surface_islands(mesh: ArrayMesh, si: int, xf: Transform3D, path: NodePath) -> Array:
	var mat := mesh.surface_get_material(si) as StandardMaterial3D
	var img: Image = Models._image_of(mat.albedo_texture) if mat != null and mat.albedo_texture != null else null
	var arr := mesh.surface_get_arrays(si)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs = arr[Mesh.ARRAY_TEX_UV]
	# (models built in code have no texture: their colours are painted on the corners)
	var vcols = arr[Mesh.ARRAY_COLOR] if img == null else null
	var idx = arr[Mesh.ARRAY_INDEX]
	var n: int = idx.size() if idx != null else verts.size()
	var vi := func(k: int) -> int: return idx[k] if idx != null else k
	# weld vertices by position, then join each triangle's corners (union-find)
	var key_of := {}
	var weld := PackedInt32Array()
	weld.resize(verts.size())
	for i in verts.size():
		var k := Vector3i((verts[i] * 2000.0).round())
		if not key_of.has(k):
			key_of[k] = key_of.size()
		weld[i] = key_of[k]
	var parent := PackedInt32Array()
	parent.resize(key_of.size())
	for i in parent.size():
		parent[i] = i
	for t in n / 3:
		var a := _root(parent, weld[vi.call(t * 3)])
		for j in [1, 2]:
			var b := _root(parent, weld[vi.call(t * 3 + j)])
			if a != b:
				parent[b] = a
	var by_root := {}
	for t in n / 3:
		var r := _root(parent, weld[vi.call(t * 3)])
		if not by_root.has(r):
			by_root[r] = {"mi": path, "s": si, "tris": PackedInt32Array(), "box": AABB(xf * verts[vi.call(t * 3)], Vector3.ZERO),
					"csum": Color(0, 0, 0, 0), "top": xf * verts[vi.call(t * 3)]}
		var d: Dictionary = by_root[r]
		d["tris"].append(t)
		for j in 3:
			var p: Vector3 = xf * verts[vi.call(t * 3 + j)]
			d["box"] = (d["box"] as AABB).expand(p)
			if p.y > d["top"].y:
				d["top"] = p
		if img != null and uvs != null:
			var uv: Vector2 = (uvs[vi.call(t * 3)] + uvs[vi.call(t * 3 + 1)] + uvs[vi.call(t * 3 + 2)]) / 3.0
			d["csum"] += _texel(img, uv)
		elif vcols != null and vcols.size() == verts.size():
			var vc: Color = (vcols[vi.call(t * 3)] + vcols[vi.call(t * 3 + 1)] + vcols[vi.call(t * 3 + 2)]) / 3.0
			d["csum"] += Color(vc.r, vc.g, vc.b, 1.0)
	var out := []
	for d in by_root.values():
		d["col"] = (d["csum"] / float(d["tris"].size())) if d["csum"].a > 0.0 else Color(0.5, 0.5, 0.5)
		d.erase("csum")
		out.append(d)
	return out


static func _root(parent: PackedInt32Array, x: int) -> int:
	while parent[x] != x:
		parent[x] = parent[parent[x]]
		x = parent[x]
	return x


static func _texel(img: Image, uv: Vector2) -> Color:
	return img.get_pixelv(Vector2i(clampi(int(fposmod(uv.x, 1.0) * img.get_width()), 0, img.get_width() - 1),
			clampi(int(fposmod(uv.y, 1.0) * img.get_height()), 0, img.get_height() - 1)))


# Per-triangle detail for one island (centre and colour in holder space), for finer cuts (a cork, a blade).
static func triangles(holder: Node3D, isl: Dictionary) -> Array:
	var mi: MeshInstance3D = holder.get_node(isl["mi"])
	var xf := Models._to_holder(mi, holder)
	var mesh: ArrayMesh = mi.mesh
	var mat := mesh.surface_get_material(isl["s"]) as StandardMaterial3D
	var img: Image = Models._image_of(mat.albedo_texture) if mat != null and mat.albedo_texture != null else null
	var arr := mesh.surface_get_arrays(isl["s"])
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs = arr[Mesh.ARRAY_TEX_UV]
	var idx = arr[Mesh.ARRAY_INDEX]
	var out := []
	for t in isl["tris"]:
		var k := [idx[t * 3] if idx != null else t * 3, idx[t * 3 + 1] if idx != null else t * 3 + 1, idx[t * 3 + 2] if idx != null else t * 3 + 2]
		var c: Vector3 = xf * ((verts[k[0]] + verts[k[1]] + verts[k[2]]) / 3.0)
		var col := Color(0.5, 0.5, 0.5)
		if img != null and uvs != null:
			col = _texel(img, (uvs[k[0]] + uvs[k[1]] + uvs[k[2]]) / 3.0)
		elif img == null and arr[Mesh.ARRAY_COLOR] != null and arr[Mesh.ARRAY_COLOR].size() == verts.size():
			var pc: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			col = (pc[k[0]] + pc[k[1]] + pc[k[2]]) / 3.0
			col.a = 1.0
		out.append({"t": t, "c": c, "col": col, "v": [xf * verts[k[0]], xf * verts[k[1]], xf * verts[k[2]]]})
	return out


# A copy of a surface keeping only (or dropping) the given triangles. Cached by key.
static var _meshes := {}


# mats: the material each surface really draws with (its MeshInstance's override, baked in, since surfaces
# that end up empty are dropped and the numbering shifts).
static func sub_mesh(src: ArrayMesh, keep: Dictionary, mats: Array, key: String) -> ArrayMesh:
	key += "#%d" % src.get_instance_id()   # (cut from this very mesh: see islands())
	for m in mats:
		key += ":%d" % (m.get_instance_id() if m != null else 0)
	if _meshes.has(key):
		return _meshes[key]
	# keep: surface -> PackedInt32Array of triangle numbers to keep (surfaces not listed are dropped)
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		if not keep.has(si) or (keep[si] as PackedInt32Array).is_empty():
			continue
		var arr := src.surface_get_arrays(si)
		var idx = arr[Mesh.ARRAY_INDEX]
		var ni := PackedInt32Array()
		for t in keep[si]:
			for j in 3:
				ni.append(idx[t * 3 + j] if idx != null else t * 3 + j)
		arr[Mesh.ARRAY_INDEX] = ni
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(out.get_surface_count() - 1, mats[si])
	_meshes[key] = out
	return out


static func colour_near(a: Color, b: Color, tol := 0.07) -> bool:
	return absf(a.r - b.r) < tol and absf(a.g - b.g) < tol and absf(a.b - b.b) < tol
