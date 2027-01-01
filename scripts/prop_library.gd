# Every prop a demon can possess: how it looks and how it collides.
# Visuals are built with their bottom sitting at y = 0 (the floor).
# Placeholder shapes for now; real models can replace make_visual() later.
extends RefCounted

const Surfaces = preload("res://scripts/surfaces.gd")
const Models = preload("res://scripts/models.gd")

# shape: "box" uses size, "cylinder" uses radius + height (collision only)
# hp / speed: a demon disguised as this prop. Small = fragile but quick,
# big = tanky but slow. First guesses, to be tuned in playtests.
# mass: how hard it is to shove (knock.gd). round: it rolls instead of tipping.
# lying: already on its side, so it only slides.
# The original hand-built props. Random scatter and practice bots still use just these.
const ClassicLook = preload("res://scripts/classic_look.gd")
const ExtraProps = preload("res://scripts/extra_props.gd")
const Armoury = preload("res://scripts/armoury.gd")
const Band = preload("res://scripts/band.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const ClassicProps = preload("res://scripts/classic_props.gd")
const PenguinProp = preload("res://scripts/penguin_prop.gd")   # (Sarge the penguin: Dec 10)
const PrinterProp = preload("res://scripts/printer_prop.gd")   # ("HP" the printer: Dec 11)
const SundryProps = preload("res://scripts/sundry_props.gd")   # (Dec 13: the raccoon plushie, the pile of rubbish bags, the bakery aprons)
const ToolProps = preload("res://scripts/tool_props.gd")   # (Dec 20: tools, contemporary and medieval)
const MedievalProps = preload("res://scripts/medieval_props.gd")   # (Dec 21: cauldron, handcart, stall, lectern...)
const Outhouse = preload("res://scripts/outhouse.gd")   # (Dec 21: the outhouse a demon peeks out of)
const FireExtinguisher = preload("res://scripts/fire_extinguisher.gd")   # (Dec 16: foam on E)
const Bookshelves = preload("res://scripts/bookshelves.gd")   # (Dec 20: five styles, low and tall)
const SportsProps = preload("res://scripts/sports_props.gd")   # (Dec 21: basketball, beach ball, bicycle, tricycle)
const WinterProps = preload("res://scripts/winter_props.gd")   # (Dec 23: wrapped presents, a sled)
const BeachProps = preload("res://scripts/beach_props.gd")   # (Dec 23: lounger, surfboard, swim ring...)
const LostProps = preload("res://scripts/lost_props.gd")   # (Dec 26: umbrellas, suitcases, backpacks...)
const YardProps = preload("res://scripts/yard_props.gd")   # (Dec 22: birdhouses...)
const TropicalFruit = preload("res://scripts/tropical_fruit.gd")   # (Dec 23)
const AcreProps = preload("res://scripts/acre_props.gd")   # (Dec 23: the graveyard map's stones, leaves, lamp, basket)
const PoolProps = preload("res://scripts/pool_props.gd")   # (Dec 24: deck chairs, loungers, pool toys)
const TikiTorch = preload("res://scripts/tiki_torch.gd")   # (Dec 24)
const OfficeProps = preload("res://scripts/office_props.gd")   # (Dec 26: waiting room chair, office chair, box of files, water cooler, office plant)
const TownProps = preload("res://scripts/town_props.gd")   # (Dec 25: grill, park trash can, hanging beehive; the garbage can's look)
const FlatTV = preload("res://scripts/flat_tv.gd")   # (Dec 25)
const ChoirProps = preload("res://scripts/choir_props.gd")   # (Dec 26: the opera house: music stand, gilt chair, harp, instrument case, hat box)
const ChoirColors = preload("res://scripts/choir_colors.gd")   # (Dec 28: its chairs in any color)
const ElectronicsProps = preload("res://scripts/electronics_props.gd")   # (Dec 26: monitor, old TV, tower, computer, laptop, speaker, boombox, phone, console, arcade machine)
const LifeSize = preload("res://scripts/life_size.gd")   # (Dec 26)
const ClockProps = preload("res://scripts/clock_props.gd")   # (Dec 26)
const HaloWorksProps = preload("res://scripts/halo_works_props.gd")   # (Dec 26: a stack of halos, a box of them, a raw casting)
const ToyProps = preload("res://scripts/toy_props.gd")   # (Dec 27: the toy chest, the toy train)
const HouseholdProps = preload("res://scripts/household_props.gd")   # (Dec 27: the closet, folded clothes, brooms, a laundromat's things)
const PropaneProp = preload("res://scripts/propane_prop.gd")   # (Dec 27: the tank beside the grill)
const BoatProps = preload("res://scripts/boat_props.gd")   # (Dec 28)
const ShopKit = preload("res://scripts/coffee_props_kit.gd")   # (Dec 27: the coffee shop, the market, the carnival)
const FlowerColors = preload("res://scripts/flower_colors.gd")
const Paintings = preload("res://scripts/paintings.gd")   # (Dec 21, Ted 3: paintings to hang on walls)
const StayPut = preload("res://scripts/stay_put.gd")   # (Dec 25)

const CLASSIC := {
	"barrel": {"shape": "cylinder", "radius": 0.45, "height": 1.0, "label": "Barrel", "hp": 120, "speed": 5.0, "mass": 2.5},
	"crate": {"shape": "box", "size": Vector3(0.9, 0.9, 0.9), "label": "Crate", "hp": 110, "speed": 5.5, "mass": 2.0},
	"lamp": {"shape": "cylinder", "radius": 0.3, "height": 1.75, "label": "Lamp", "hp": 80, "speed": 5.5, "mass": 1.2},
	"pumpkin": {"shape": "cylinder", "radius": 0.4, "height": 0.66, "label": "Pumpkin", "hp": 70, "speed": 6.5, "mass": 1.0, "round": true},
	"pot": {"shape": "cylinder", "radius": 0.35, "height": 0.6, "label": "Pot", "hp": 60, "speed": 7.0, "mass": 0.9},
	"bench": {"shape": "box", "size": Vector3(1.6, 0.5, 0.5), "label": "Bench", "hp": 120, "speed": 5.0, "mass": 2.5},
	"books": {"shape": "box", "size": Vector3(0.44, 0.28, 0.3), "label": "Stack of books", "hp": 50, "speed": 7.5, "mass": 0.6},
	"hay": {"shape": "box", "size": Vector3(1.2, 0.8, 0.8), "label": "Hay bale", "hp": 150, "speed": 4.5, "mass": 3.0},
	"apple": {"shape": "box", "size": Vector3(0.26, 0.28, 0.26), "label": "Apple", "hp": 30, "speed": 8.0, "mass": 0.3, "round": true},
	"pickle": {"shape": "box", "size": Vector3(0.54, 0.42, 1.5), "label": "Big floppy pickle", "hp": 90, "speed": 5.5, "mass": 1.4, "lying": true},
}

const DEMON_FORM_HP := 100
const DEMON_FORM_SPEED := 6.5

# Every prop: the classic ones, then every model the catalog marks as a prop (scripts/models.gd).
static var TYPES := _build_types()


# A model prop's health, speed and weight come from its size, on the same curve as the classic props
# (a crate, about 0.7 m³, is 110 hp / 5.5 speed / 2.0 mass; an apple is fragile and quick). First guesses.
static func _build_types() -> Dictionary:
	var out := CLASSIC.duplicate(true)
	out.merge(ExtraProps.EvilFlora.TYPES.duplicate(true))   # (hell's plants)
	out.merge(ExtraProps.FloraGarden.TYPES.duplicate(true))   # (potted and cut flowers: Dec 6)
	out.merge(ExtraProps.TYPES.duplicate(true))   # (hand-built ones added later: not in the random scatter)
	out.merge(ExtraProps.BakeryProps.TYPES.duplicate(true))   # (the bakery's: Dec 3)
	out.merge(ExtraProps.KeepsakeProps.TYPES.duplicate(true))   # (the honey pot, the server rack, the pteranodons: Dec 3)
	out.merge(ExtraProps.PotionProps.types())   # (the Demon Store's jars, vials and tubes, their brew any colour: Dec 9)
	out.merge(ExtraProps.Disco.types())   # (the disco ball: Dec 10)
	out.merge(ExtraProps.SandboxProps.types())   # (sandbox toys: Dec 10)
	out.merge(Armoury.types().duplicate(true))    # (weapons, giant cutlery, firework rockets: Nov 29)
	out.merge(Band.types().duplicate(true))       # (musical instruments that play together: Nov 29)
	out.merge(PenguinProp.types())   # (Sarge the penguin: Dec 10)
	out.merge(PrinterProp.types())   # ("HP" the printer: Dec 11)
	out.merge(SundryProps.types())   # (Dec 13: sundry_props.gd)
	out.merge(ToolProps.types())   # (Dec 20: tool_props.gd)
	out.merge(MedievalProps.types())   # (Dec 21: medieval_props.gd)
	out.merge(Outhouse.types())
	out.merge(FireExtinguisher.types())   # (Dec 16: the fire extinguisher)
	out.merge(Bookshelves.types())   # (Dec 20)
	out.merge(SportsProps.types())   # (Dec 21: sports_props.gd)
	out.merge(WinterProps.types())   # (Dec 23: winter_props.gd)
	out.merge(BeachProps.types())   # (Dec 23: beach_props.gd)
	out.merge(LostProps.types())   # (Dec 26: lost_props.gd)
	out.merge(YardProps.types())   # (Dec 22: yard_props.gd)
	out.merge(TropicalFruit.types())   # (Dec 23: tropical_fruit.gd)
	out.merge(AcreProps.types())   # (Dec 23: acre_props.gd)
	out.merge(PoolProps.types())   # (Dec 24: pool_props.gd)
	out.merge(TikiTorch.types())   # (Dec 24)
	out.merge(TownProps.types())   # (Dec 25)
	out.merge(OfficeProps.types())   # (Dec 26)
	out.merge(FlatTV.types())   # (Dec 25: flat_tv.gd)
	out.merge(ChoirProps.types())   # (Dec 26: choir_props.gd)
	out.merge(ElectronicsProps.types())   # (Dec 26)
	out.merge(ClockProps.types())   # (Dec 26: clock_props.gd)
	out.merge(HaloWorksProps.types())   # (Dec 26: halo_works_props.gd)
	out.merge(ToyProps.types())   # (Dec 27: toy_props.gd)
	out.merge(HouseholdProps.types())   # (Dec 27: household_props.gd)
	out.merge(PropaneProp.types())   # (Dec 27: propane_prop.gd)
	out.merge(ShopKit.types())   # (Dec 27: coffee_props_kit.gd)
	out.merge(BoatProps.types())   # (Dec 28: boat_props.gd)
	out.merge(Paintings.types())   # (Dec 21: "painting"; its sizes, frames and pictures are of_piece's types)
	for id in Models.ids("prop") + SMALL.filter(func(t): return "/" in t):
		if RETIRED.has(id):
			continue   # (no longer a prop: an old map's piece of one loads as the model, a structure: MapData.clean)
		var s := Models.size(id)
		var d := {"shape": "box", "size": s, "label": Models.label(id), "model": id}
		d.merge(_by_size(s))
		if Models.entry(id).get("round", false):
			d["round"] = true
		if LABELS.has(id):
			d["label"] = LABELS[id]
		out[id] = d
	for t: String in GROWN:   # (props that were too small to find: the same prop, bigger: see MIN_SEEN)
		if not out.has(t):
			continue
		var g: float = GROWN[t]
		var d: Dictionary = out[t]
		if d.has("size"):
			d["size"] = d["size"] * g
		if d.has("radius"):
			d["radius"] = d["radius"] * g
			d["height"] = d["height"] * g
		var was := _by_size(dims_of(d) / g)
		var now := _by_size(dims_of(d))
		d["hp"] = int(d["hp"]) + now["hp"] - was["hp"]   # (by the same curve as everything else, from what it was)
		d["speed"] = snappedf(float(d["speed"]) + now["speed"] - was["speed"], 0.1)
		d["mass"] = snappedf(float(d.get("mass", 1.0)) + now["mass"] - was["mass"], 0.1)
		d["grown"] = g
		if GROWN_LABELS.has(t):
			d["label"] = GROWN_LABELS[t]
	for t: String in ChoirColors.PROPS:   # (Dec 28: they take a color, white too)
		out[t].merge({"tint": true, "white": true}, true)
	return out


# Health, speed and weight from its size (the model props' curve).
static func _by_size(s: Vector3) -> Dictionary:
	var k := pow(maxf(s.x * s.y * s.z, 0.001), 1.0 / 3.0)
	return {"hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)), "speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1),
			"mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}


static func dims_of(d: Dictionary) -> Vector3:
	if d["shape"] == "box":
		return d["size"]
	return Vector3(d["radius"] * 2.0, d["height"], d["radius"] * 2.0)


# ---- Props that read as several props, or are too small to find (Ted, Dec 6) ----
#
# RETIRED: no longer props. Each reads as several props pushed together (a bed with a table, a candle and a
# bottle; a box with a chest and coins on it; a counter with the cooking left on it): a demon running about as one
# would look bizarre, and a seeker could never tell it from the real group. The models stay in the catalog, so a
# map that placed one still loads it, as the model (a structure: MapData.clean turns a prop piece whose type isn't
# a prop any more into a "model" piece, as it did for the hydrant and the coin stacks). Their E actions go with
# them. The reason for each is beside it. (Kept: one thing holding its own contents, as a crate of carrots, a
# coffin with its skeleton, a weapon rack's weapons, a dish rack's plates, a pile or stack of one kind of thing.)
const RETIRED := {
	"dungeon/bed_decorated": "a bed with a bedside table, a candle, a bottle and a box",
	"dungeon/box_small_decorated": "a box with a chest and stacks of coins on and round it",
	"dungeon/barrel_large_decorated": "a barrel with candles and a bottle standing on it",
	"dungeon/barrel_small_stack": "three loose barrels",
	"dungeon/crates_stacked": "crates, a box and a bottle in a heap",
	"dungeon/table_medium_decorated_A": "a table laid with plates, a bottle and food",
	"dungeon/table_medium_tablecloth_decorated_B": "a table laid with plates, a bottle and food",
	"dungeon/table_small_decorated_A": "a table with a candle and a ring of keys on it",
	"dungeon/table_small_decorated_B": "a table with stacks of coins on it",
	"furniture/cabinet_medium_decorated": "a cabinet with a lamp, books and a potted cactus on it",
	"furniture/cabinet_small_decorated": "a cabinet with a lamp on it",
	"halloween/bench_decorated": "a bench with a lantern and a skull of candles on it",
	"halloween/bone_B": "two loose bones",
	"restaurant/kitchentable_A_large_decorated": "a counter with jars, a cutting board and vegetables on it",
	"restaurant/kitchentable_sink_large_decorated": "a sink counter with plates and bowls left in it",
	"restaurant/stove_multi_decorated": "a stove with a pot and a pan on it",
	"restaurant/table_round_A_decorated": "a table with burgers, plates and bottles on it",
	"restaurant/table_round_A_small_decorated": "a table with ketchup, mustard and a menu on it",
	"restaurant/food_ingredient_carrot_chopped": "a carrot and a piece cut off it, apart",
	"restaurant/food_ingredient_cheese_chopped": "a cheese and a wedge cut off it, apart",
	"restaurant/food_ingredient_lettuce_chopped": "a lettuce and leaves pulled off it, apart",
	"restaurant/food_ingredient_onion_chopped": "an onion and rings cut off it, apart",
	"restaurant/food_ingredient_potato_chopped": "a potato and a piece cut off it, apart",
}

# SMALL: about the size of the coin or the key (Ted, Dec 20: "all props dropped that are around the size of the single
# coin, or the single key. That's just too fucking small to hit reliably, so those can be structures, not props").
# Measured by tools/prop_targets.gd: what an angel has to hit, a prop's collision box seen from all round, averaged. The
# coin shows 0.079 m2; everything up to one and a half times that (0.118) went, and the key, which is long but thin as a
# finger; but not the hatchet and the tambourine (Ted, Dec 21: both stay props), nor the single book (Ted, Dec 21: "should be a Prop"). Nobody can be one: no random, starting, bot's or copied disguise. Creative lists them under Structures (the
# catalog's "kind" for the models, small_things.gd for the rest), and a map that placed one as a prop loads it as that,
# in its place and at its size (MapData.clean). They stay in TYPES ("small") for how they look and what a palm drops: its
# coconuts are still loose (guard_small: they can't be possessed or copied).
const SMALL := ["dungeon/coin", "dungeon/key", "dungeon/plate_small", "dungeon/candle_thin", "dungeon/candle_thin_lit", "halloween/candle_thin",
		"halloween/bone_A", "restaurant/food_ingredient_tomato_slice",
		"apple", "coconut", "sandbox_sifter", "sandbox_shovel"] + TropicalFruit.SMALL + SportsProps.SMALL


static func is_small(type_name: String) -> bool:
	return base_type(type_name) in SMALL


# HEAPED: a ball with a drift of snow pushed up round its foot (Dec 26: "they don't work as props": the drift rolls along with
# it, and is no more than a rim seen from below). Scenery now, just as SMALL is: a map that placed one loads it as a structure, where
# it lay. The balls without a drift are props still, and the snowmen, whose foot is bare now.
const HEAPED := ["snowball", "snowball_big"]


# No prop any more: nobody can be one, and Creative has it under Structures.
static func is_scenery(type_name: String) -> bool:
	return is_small(type_name) or base_type(type_name) in HEAPED


# On every machine when a round's props have been made (power_links.gd round_start).
static func guard_small(props: Array) -> void:
	for q in props:
		if is_instance_valid(q) and (is_scenery(str(q.get_meta("prop_type", ""))) or scale_of(str(q.get_meta("prop_type", ""))) < SCALE_MIN):   # (or a giant at life size)
			q.set_meta("no_possess", true)
			q.set_meta("no_copy", true)


# GROWN: the same prop, made bigger by this much (look, collision, health, speed and weight; a map's own scale for
# it multiplies this, and a map that placed one gets the bigger one). THE MINIMUM SIZE RULE, a first guess to try
# in play: seen from above plus seen from the side, from across a room, a prop shows at least MIN_SEEN square
# metres: what the classic apple shows. "From across a room" counts only 5 cm squares at least half covered, so
# thin rods and wire (a key's bow, a blade seen edge-on) count for little: they vanish at a distance. Anything at
# least MIN_LONG long is findable by its length alone (spears, bows, lances). tools/prop_sizes.gd measures every
# prop by this rule and lists any that fall short. The key and keyring are bigger than the rule asks: Ted found
# them far too small in play. Each is grown to just past the line (to 0.05).
const MIN_SEEN := 0.1
const MIN_LONG := 1.5
const GROWN := {
	"dungeon/key": 1.5, "dungeon/keyring": 1.25, "dungeon/coin": 1.25,
	"weapon_dagger": 2.0, "weapon_sword": 1.4, "weapon_scimitar": 1.2, "weapon_demon_blade": 1.15,
	"weapon_hatchet": 1.2, "weapon_longsword": 1.1, "weapon_mace": 1.05, "weapon_warhammer": 1.05,
	"cutlery_knife": 1.2, "cutlery_fork": 1.2, "cutlery_spatula": 1.1, "cutlery_spoon": 1.1,
	"band_trumpet": 1.35, "band_tambourine": 1.15, "rocket_small": 1.35,
	"coconut": 1.1, "halloween/candle_thin": 1.05,
}
const GROWN_LABELS := {"weapon_dagger": "Big dagger"}   # (90 cm of blade and hilt is no dagger: only old maps have it)


# What a prop placed at scale 1 grows by (1 for nearly all).
static func grown(type_name: String) -> float:
	return float(TYPES.get(base_type(type_name), {}).get("grown", 1.0))


# Props sized up or down in Creative (Sara, Nov 25: "only proportionally"): "<type>@<scale>" is the same prop
# scaled evenly, registered as its own type when a map uses it (on every screen, since everyone loads the map),
# so a demon disguised as it looks, collides and moves exactly like the real one. Heavier and tougher when bigger.
# (Ted, Dec 2: "Can we increase the range of the allowable manual size-adjustment?" It was 50-200 %: a choice to keep
# hit boxes sane, not triangles; a prop's look costs the same at any size. Now a quarter to four times.)
const SCALE_MIN := 0.25
const SCALE_MAX := 4.0
const HP_MIN := 10
const HP_MAX := 1000


# (Dec 26: a giant one goes down to what a real one measures, life_size.gd, in finer steps.)
static func snap_scale(k: float, type_name := "") -> float:
	k = clampf(k, scale_min(type_name), SCALE_MAX)
	return snappedf(k, 0.05) if k >= SCALE_MIN else roundf(k * 200.0) / 200.0


static func scale_min(type_name: String) -> float:
	return LifeSize.least_prop(base_type(type_name), SCALE_MIN)


# hp > 0: a health set by hand in Creative (Ted, Dec 2), kept whatever the size ("<type>@<scale>~<hp>").
static func scaled(type_name: String, k: float, hp := 0) -> String:
	k = snap_scale(k, type_name)
	var base := base_type(type_name)
	hp = clampi(hp, HP_MIN, HP_MAX) if hp > 0 else 0
	if (is_equal_approx(k, 1.0) and hp == 0) or not TYPES.has(base):
		return base
	var key := "%s@%s" % [base, str(k)] + ("~%d" % hp if hp > 0 else "")
	if not TYPES.has(key):
		var d: Dictionary = TYPES[base].duplicate(true)
		if d.has("size"):
			d["size"] = d["size"] * k
		if d.has("radius"):
			d["radius"] = d["radius"] * k
			d["height"] = d["height"] * k
		if base == HouseholdProps.STACK:
			d["size"] = HouseholdProps.stack_size(k)   # (folded clothes: sized up there are more of them, no larger. Dec 27)
		d["hp"] = hp if hp > 0 else int(clampf(d["hp"] * pow(k, 1.2), 20.0, 400.0 * maxf(k, 1.0)))
		d["speed"] = snappedf(clampf(d["speed"] - 1.5 * (k - 1.0), 3.5, 8.5), 0.1)
		d["mass"] = snappedf(clampf(d.get("mass", 1.0) * k * k * k, 0.2, 12.0), 0.1)
		d["base"] = base
		d["scale"] = k
		TYPES[key] = d
	return key


# A prop that can only be reached through the floor (Cakie, hidden under the bakery: player._aim_prop).
static func through_floor(type_name: String) -> bool:
	return (TYPES.get(base_type(type_name), {}) as Dictionary).get("through", false)


static func base_type(type_name: String) -> String:
	return type_name.get_slice("!", 0).get_slice("^", 0).get_slice("#", 0).get_slice("@", 0)


# The prop a placed piece is, before any scale, state, colour or fixing: a painting's size, frame and picture (its map keys
# "canvas", "frame", "picture": paintings.gd) make it a type of its own, "painting=c-f-p", registered here when the map
# loads on every screen (as with_color's are), so a demon who copies or possesses it is the same painting everywhere.
static func of_piece(p: Dictionary) -> String:
	var t := str(p.get("prop", ""))
	if t != Paintings.PROP:
		return t
	var key := Paintings.type_of(Paintings.choices(p))
	if not TYPES.has(key):
		var c := Paintings.parse(key)
		TYPES[key] = Paintings.entry(c[0], c[1])
	return key


# The kind of prop a placed piece is in a game, with all that was set on it in Creative.
static func placed(p: Dictionary) -> String:
	return with_fixed(with_color(with_state(scaled(of_piece(p), p.get("scale", 1.0), int(p.get("hp", 0))), int(p.get("state", 0))), str(p.get("color", ""))),
			bool(p.get("fixed", false)))


# A prop whose brew takes a placed piece's "color" (Creative's Colour row; Ted, Dec 9: the Demon Store's jars, vials
# and test tubes "with adjustable colors when placing them") is its own type too, "<type>^rrggbb" (after any
# @scale / #state, before a fixed "!"), registered when the map loads on every screen: a demon who possesses or copies
# it is the same colour everywhere, with nothing extra sent. White (or no colour) is the prop's own colours.
static func colourable(type_name: String) -> bool:
	return bool(TYPES.get(base_type(type_name), {}).get("tint", false))


static func with_color(type_name: String, color) -> String:
	var plain := type_name.get_slice("!", 0).get_slice("^", 0)
	if typeof(color) != TYPE_STRING or not Color.html_is_valid(str(color)) or not TYPES.has(plain) or not colourable(plain):
		return plain
	var hex := Color.html(str(color)).to_html(false).to_lower()
	if FlowerColors.is_prop(plain) and FlowerColors.look_of(base_type(plain), hex) == 0:   # (a flower: one of its own, Dec 27)
		return plain
	if hex == "ffffff" and not TYPES[plain].get("white", false):   # (a white wheelie bin is one)
		return plain
	var key := "%s^%s" % [plain, hex]
	if not TYPES.has(key):
		var d: Dictionary = TYPES[plain].duplicate(true)
		d["color"] = hex
		if not d.has("base"):
			d["base"] = plain
		TYPES[key] = d
	return key


# Its chosen colour ("" for its own), and what it shows when none is chosen (Creative's picker).
static func color_of(type_name: String) -> String:
	return str(TYPES.get(type_name, {}).get("color", ""))


static func own_color(type_name: String) -> Color:
	if base_type(type_name) == "wheelie_bin":
		return TownProps.own_color("wheelie_bin")
	if ChoirColors.PROPS.has(base_type(type_name)):
		return ChoirColors.own(base_type(type_name))
	return ExtraProps.PotionProps.own_color(base_type(type_name))


# A prop placed in Creative as "Fixed in place" (Ted, Nov 27): nothing shoves, knocks, blasts or sucks it
# anywhere. Its own type, "<type>!" (after any @scale / #state), registered when the map loads on every screen,
# so a demon who copies or possesses it can't be shoved either: bumping into it gives nothing away.
static func with_fixed(type_name: String, on: bool) -> String:
	var plain := type_name.get_slice("!", 0)
	if not on or not TYPES.has(plain):
		return plain
	var key := plain + "!"
	if not TYPES.has(key):
		var d: Dictionary = TYPES[plain].duplicate(true)
		d["fixed"] = true
		if not d.has("base"):
			d["base"] = plain
		TYPES[key] = d
	return key


static func is_fixed(type_name: String) -> bool:
	return bool(TYPES.get(type_name, {}).get("fixed", false))


# An animated prop placed in Creative lit, open, messy... ("state": PropAnims.set_state) is its own type too,
# "<type>#<n>", registered when the map loads (on every screen), so a demon who possesses or copies it starts
# out the same way, everywhere, with nothing extra sent.
static func with_state(type_name: String, n: int) -> String:
	var plain := type_name.get_slice("!", 0).get_slice("#", 0)
	if n <= 0 or not TYPES.has(plain) or not PropAnims.has_state(plain):
		return plain
	n = mini(n, PropAnims.state_count(plain) - 1)
	var key := "%s#%d" % [plain, n]
	if not TYPES.has(key):
		var d: Dictionary = TYPES[plain].duplicate(true)
		d["state"] = n
		if d.has("shut") and n % 2 == 1:
			d["size"] = d["shut"] * float(d.get("scale", 1.0))   # (a chair placed folded: yard_props.gd, Dec 22)
		if not d.has("base"):
			d["base"] = plain
		TYPES[key] = d
	return key


static func state_of(type_name: String) -> int:
	return int(TYPES.get(type_name, {}).get("state", 0))


static func scale_of(type_name: String) -> float:
	return float(TYPES.get(type_name, {}).get("scale", 1.0))


# The props scattered at random when a round starts (Ted, Dec 2: "choose from everything", not just the classics):
# every prop the palette offers, grouped by its palette tab, so a pick is a group first and then a prop in it (or
# the 105 kitchen things would be a third of every round). Sorted by name, and only the plain types (no scaled,
# fixed or lit copies a map registered), so every screen draws the same props from the same seed.
static var _scatter := []   # [[group, [type, ...]], ...]
static var classic_scatter := false   # tests only: just the classic props, the layout their checks were written round


static func scatter_groups() -> Array:
	if classic_scatter:
		return [["Classic", CLASSIC.keys().filter(func(t): return not t in SMALL)]]
	if _scatter.is_empty():
		var by := {}
		for t: String in TYPES.keys():
			if "@" in t or "!" in t or "#" in t or "^" in t or not in_palette(t) or TYPES[t].get("through", false) or TYPES[t].get("own_map", false):
				continue   # (Cakie is placed by hand, hidden: never scattered about; own_map: only where a map puts it, choir_props.gd)
			var c := category(t)
			if not by.has(c):
				by[c] = []
			by[c].append(t)
		var cats := by.keys()
		cats.sort()
		for c in cats:
			by[c].sort()
			_scatter.append([c, by[c]])
	return _scatter


static func scatter_pick(rng: RandomNumberGenerator) -> String:
	if classic_scatter:   # (one draw, as it always was: the tests' layout comes out the same)
		var c := CLASSIC.keys()
		var t: String = c[rng.randi() % c.size()]
		return "books" if t in SMALL else t   # (the apple: scenery now)
	var g: Array = scatter_groups()
	var group: Array = g[rng.randi() % g.size()][1]
	return group[rng.randi() % group.size()]


static func scatter_names() -> Array:
	var out := []
	for g in scatter_groups():
		out.append_array(g[1])
	return out


static func category(type_name: String) -> String:
	var d: Dictionary = TYPES.get(base_type(type_name), {})
	if d.has("cat"):
		return d["cat"]
	return Models.category(base_type(type_name)) if d.has("model") else "Classic"


# Ted (Nov 26): the lit and unlit torch are one prop now, which E lights and snuffs. The palette only offers the
# lit one ("Torch"); the unlit one stays a type so maps that used it still load (and it lights up too).
const LABELS := {"dungeon/torch_lit": "Torch"}
# The dagger (Dec 6): too small to find even at twice its size (a thin blade lying flat), and grown any further it
# is a sword, which the palette already has. Maps that placed one still load it (grown: GROWN).
const NOT_IN_PALETTE := ["dungeon/torch", "weapon_dagger"]


static func in_palette(type_name: String) -> bool:
	return not type_name in NOT_IN_PALETTE and not type_name in SMALL and not type_name in HEAPED


# Max health for a demon in this form ("" = demon form).
static func max_hp(type_name: String) -> int:
	return TYPES[type_name]["hp"] if TYPES.has(type_name) else DEMON_FORM_HP


static func speed(type_name: String) -> float:
	return TYPES[type_name]["speed"] if TYPES.has(type_name) else DEMON_FORM_SPEED


static func type_names() -> Array:
	return TYPES.keys().filter(func(t): return not "@" in t and not "!" in t and not "^" in t and not Paintings.MARK in t)


static func label(type_name: String) -> String:
	return TYPES[type_name]["label"]


static func height(type_name: String) -> float:
	var d: Dictionary = TYPES[type_name]
	if d["shape"] == "box":
		return d["size"].y
	return d["height"]


# How big it is across, up and deep (m).
static func dims(type_name: String) -> Vector3:
	var d: Dictionary = TYPES[type_name]
	if d["shape"] == "box":
		return d["size"]
	return Vector3(d["radius"] * 2.0, d["height"], d["radius"] * 2.0)


static func make_shape(type_name: String) -> Shape3D:
	var d: Dictionary = TYPES[type_name]
	if d["shape"] == "box":
		var box := BoxShape3D.new()
		box.size = d["size"]
		return box
	var cyl := CylinderShape3D.new()
	cyl.radius = d["radius"]
	cyl.height = d["height"]
	return cyl


# A plain coloured material, optionally dressed as a surface (wood, metal...: see surfaces.gd).
static func mat(color: Color, surface := "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	Surfaces.apply(m, surface)
	return m


static func mass(type_name: String) -> float:
	return TYPES[type_name].get("mass", 1.0) if TYPES.has(type_name) else 1.0


# How hard it is to shove. (Ted, Nov 28: "even the heaviest props, like stoves, sofas, etc should be a little
# more movable, especially by the angels".) Above a crate's weight only half of the extra counts: a stove
# (mass 4) shoves like 3. First guesses.
static func shove_mass(type_name: String) -> float:
	var m := mass(type_name)
	return m if m <= 2.0 else 2.0 + (m - 2.0) * 0.5


# ...and an angel's shove (running into it, a swing, a kick, a blessing) counts for more the heavier the
# thing is: nothing extra on an apple, up to 1.6 times on the heaviest.
static func angel_shove(type_name: String) -> float:
	return lerpf(1.0, 1.6, clampf((mass(type_name) - 1.5) / 2.5, 0.0, 1.0))


# Things made to hang on a wall or from a hook (a ring of keys on its nail, a hanging lantern, a wall torch):
# they stay where they were put until something knocks them, like a palm's coconuts.
static func hangs(type_name: String) -> bool:
	var id := str(TYPES.get(type_name, {}).get("model", type_name))
	return "hanging" in id or "mounted" in id or bool(TYPES.get(type_name, {}).get("hangs", false))   # (a painting: Dec 21)


# The nearest way a prop leaning like `b` can lie at rest. A ball rests any way up. A barrel (round, but not a
# ball) stands if it leans less than the angle at which it would topple, else lies on its side. A box rests
# on whichever face is nearest the ground. (player.settled: a disguise standing still; knock.gd: a real prop)
static func rest_basis(type_name: String, b: Basis) -> Basis:
	var h := height(type_name)
	var hw := half_width(type_name)
	var up := b.y.normalized()
	var from := up
	var to := Vector3.UP
	if TYPES.get(type_name, {}).get("round", false):
		if absf(h - hw * 2.0) < h * 0.25:
			return b
		if acos(clampf(absf(up.y), 0.0, 1.0)) < atan2(hw, h * 0.5):
			to = Vector3.UP if up.y >= 0.0 else Vector3.DOWN
		else:
			to = Vector3(up.x, 0.0, up.z).normalized()
	else:
		for ax: Vector3 in [b.x, b.y, b.z, -b.x, -b.y, -b.z]:
			if ax.normalized().y > from.y:
				from = ax.normalized()
	var axis := from.cross(to)
	if axis.length() < 0.0001:
		return b
	return (Basis(axis.normalized(), from.angle_to(to)) * b).orthonormalized()


# Is a prop turned like `b` lying the way it would rest (within a couple of degrees)?
static func at_rest(type_name: String, b: Basis) -> bool:
	if not TYPES.has(type_name):
		return true
	b = b.orthonormalized()
	var to := rest_basis(type_name, b)
	return b.y.angle_to(to.y) < 0.04 and b.x.angle_to(to.x) < 0.04


# How far a prop's origin (the middle of its bottom, as built) stands above its lowest point when turned
# like `b`: nothing when upright, half its width lying on its side.
static func origin_height(type_name: String, b: Basis) -> float:
	if not TYPES.has(type_name):
		return 0.0
	b = b.orthonormalized()
	var d: Dictionary = TYPES[type_name]
	var h := height(type_name)
	var reach := 0.0
	if d["shape"] == "box":
		var s: Vector3 = d["size"]
		reach = absf(b.x.y) * s.x * 0.5 + absf(b.y.y) * h * 0.5 + absf(b.z.y) * s.z * 0.5
	else:
		reach = absf(b.y.y) * h * 0.5 + float(d["radius"]) * sqrt(maxf(0.0, 1.0 - b.y.y * b.y.y))
	return maxf(0.0, reach - b.y.y * h * 0.5)


# Its front (Ted, Dec 20: "every prop needs to have a proper, or home-state, if you will, 3-D orientation"): the side it
# shows you while you hold Shift as it (player._face_home). Looked over one by one, all 361 of them (tools/prop_fronts.gd
# draws the sheet): a model's front is its +z, writing, faces, drawers, seats and all, but for FRONT_TURN. What looks the
# same all round has none, so it doesn't spin about for nothing. A new prop: face it along +z, or put it in here.
const FRONT_TURN := {   # degrees from +z
	"medieval/flag_blue": 90, "medieval/flag_green": 90, "medieval/flag_red": 90, "medieval/flag_yellow": 90,   # (the cloth flies along z)
	"pokey_cactus": 180,   # (AIMED: its back to you)
}
# What shoots straight out of its front (Dec 24): its shooting side points away from you, so it can be aimed. With Shift held
# it keeps facing where you look, whichever way you go, and a copy of one starts out facing that way (player.gd). One you take
# over stays as it stood, and no real one is turned: only you turn yours.
const AIMED := ["pokey_cactus"]
const ALL_ROUND := [
		"barrel", "lamp", "pumpkin", "pot", "apple", "pickle", "flower_pot_geraniums", "flower_vase_roses",
		"flower_bucket_tulips", "trash_can", "snowball", "snowball_bare", "snowball_small", "snowball_big", "coconut",
		"beehive", "beehive_hanging", "town_bin", "cake_layer", "cake_tiered", "cupcake_giant", "pie_cherry", "donut_tower", "bakery_macarons",
		"party_disco_ball", "sandbox_sifter", "sandbox_funnel", "weapon_shield_round", "band_snare", "band_tambourine",
		"city/trash_A", "city/trash_B", "dungeon/barrel_large", "dungeon/barrel_small", "dungeon/bottle_A_brown",
		"dungeon/bottle_A_green", "dungeon/bottle_B_brown", "dungeon/bottle_B_green", "dungeon/bottle_C_brown",
		"dungeon/bottle_C_green", "dungeon/candle", "dungeon/candle_lit", "dungeon/candle_thin",
		"dungeon/candle_thin_lit", "dungeon/coin", "dungeon/plate", "dungeon/plate_small", "dungeon/plate_stack",
		"dungeon/torch_lit", "furniture/cactus_small_B", "furniture/chair_stool", "furniture/chair_stool_wood",
		"furniture/lamp_standing", "furniture/lamp_table", "halloween/candle", "halloween/candle_thin",
		"halloween/pumpkin_orange", "halloween/pumpkin_orange_small", "halloween/pumpkin_yellow",
		"halloween/pumpkin_yellow_small", "medieval/projectile_catapult", "restaurant/bowl", "restaurant/bowl_dirty",
		"restaurant/bowl_small", "restaurant/chair_stool", "restaurant/food_burger", "restaurant/food_ingredient_bun",
		"restaurant/food_ingredient_bun_bottom", "restaurant/food_ingredient_bun_top",
		"restaurant/food_ingredient_burger_cooked", "restaurant/food_ingredient_burger_trash",
		"restaurant/food_ingredient_burger_uncooked", "restaurant/food_ingredient_carrot",
		"restaurant/food_ingredient_lettuce", "restaurant/food_ingredient_lettuce_slice",
		"restaurant/food_ingredient_onion", "restaurant/food_ingredient_potato",
		"restaurant/food_ingredient_potato_mashed", "restaurant/food_ingredient_tomato",
		"restaurant/food_ingredient_tomato_slice", "restaurant/food_ingredient_vegetableburger_cooked",
		"restaurant/food_ingredient_vegetableburger_uncooked", "restaurant/food_stew",
		"restaurant/food_vegetableburger", "restaurant/jar_A_large", "restaurant/jar_A_small",
		"restaurant/jar_B_large", "restaurant/jar_B_small", "restaurant/jar_C_large", "restaurant/jar_C_small",
		"restaurant/jar_D_large", "restaurant/jar_D_small", "restaurant/lid_A", "restaurant/lid_B",
		"restaurant/lid_large", "restaurant/plate", "restaurant/plate_dirty", "restaurant/plate_small",
		"restaurant/pot_A", "restaurant/pot_A_stew", "restaurant/pot_B", "restaurant/pot_B_stew",
		"restaurant/pot_large", "restaurant/table_round_A", "restaurant/table_round_A_small",
		"restaurant/table_round_B", "tool_nails",
		"med_apples", "med_candles", "med_churn",   # (Dec 21)
		"acre_leaf_heap", "acre_lamp",   # (Dec 23)
		"halo_stack", "halo_blank",   # (Dec 26)
		"choir_hat_box",   # (Dec 26)
]


# The yaw of its front from the model's +z, or null for something that looks the same from any side.
static func front(type_name: String):
	var id := base_type(type_name)
	if id in ALL_ROUND:
		return null
	return deg_to_rad(float(FRONT_TURN.get(id, 0)))


static func aimed(type_name: String) -> bool:
	return base_type(type_name) in AIMED


# Half its width across the narrow way (what it tips over on).
static func half_width(type_name: String) -> float:
	var d: Dictionary = TYPES[type_name]
	if d["shape"] == "box":
		return minf(d["size"].x, d["size"].z) / 2.0
	return d["radius"]


static var _corners := {}      # prop type -> the corners of the boxes round each of its look's meshes

# `v`: one of its looks, somewhere on the map; `built`: that look's own transform, before anything turned it. (The boxes
# round its meshes, not the meshes' points: those would have to be fetched back from the graphics card, a dropped frame
# the first time a disguise goes over that a real prop going over doesn't cost.)
static func corners(type_name: String, v: Node3D, built: Transform3D) -> PackedVector3Array:
	if _corners.has(type_name):
		return _corners[type_name]
	var pts := PackedVector3Array()
	var inv := built * v.global_transform.affine_inverse()   # (at the size it is, not the size it was modelled)
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null and mi.visible:
			var box := mi.get_aabb()
			for i in 8:
				pts.append(inv * mi.global_transform * box.get_endpoint(i))
	if pts.is_empty():
		var d := dims(type_name)
		for i in 8:
			pts.append(AABB(Vector3(-d.x * 0.5, 0.0, -d.z * 0.5), d).get_endpoint(i))
	_corners[type_name] = pts
	return pts


# How low and how high those points reach (x, y), turned and moved like `t`.
static func reaches(pts: PackedVector3Array, t: Transform3D) -> Vector2:
	var out := Vector2(INF, -INF)
	for q in t * pts:
		out.x = minf(out.x, q.y)
		out.y = maxf(out.y, q.y)
	return out


# Half its height when turned like `b`: how far the middle of its collision shape stands above its lowest point.
# (Dec 14: a disguise squeezing through a gap stands on edge, and its shape turns with it: player._fit_to_gaps,
# remote_player.set_pose.)
static func half_tall(type_name: String, b: Basis) -> float:
	if not TYPES.has(type_name):
		return 0.0
	b = b.orthonormalized()
	var d: Dictionary = TYPES[type_name]
	if d["shape"] == "box":
		var s: Vector3 = d["size"]
		return absf(b.x.y) * s.x * 0.5 + absf(b.y.y) * s.y * 0.5 + absf(b.z.y) * s.z * 0.5
	return absf(b.y.y) * float(d["height"]) * 0.5 + float(d["radius"]) * sqrt(maxf(0.0, 1.0 - b.y.y * b.y.y))


# The box of a disguise as it is drawn: [shape, where it is]. `at`: its foot and facing, `pose`: player.prop_pose. (A round one's
# look turns, its box doesn't: knock.gd.)
static func solid_shape(type_name: String, at: Transform3D, pose: Transform3D) -> Array:
	var mid := pose * Vector3(0.0, height(type_name) * 0.5, 0.0)
	var b := Basis() if TYPES[type_name].get("round", false) else pose.basis.orthonormalized()
	return [make_shape(type_name), Transform3D(at.basis.orthonormalized() * b, at * mid)]


# Are two boxes of these sizes, their middles at `a` and `b`, in each other, by more than `slack` m?
static func boxes_meet(size_a: Vector3, a: Transform3D, size_b: Vector3, b: Transform3D, slack: float) -> bool:
	var sides := [a.basis.x, a.basis.y, a.basis.z, b.basis.x, b.basis.y, b.basis.z]
	for i in 3:
		for j in range(3, 6):
			sides.append((sides[i] as Vector3).cross(sides[j]))
	for n: Vector3 in sides:
		if n.length() < 0.01:
			continue
		n = n.normalized()
		var reach := 0.0
		for i in 3:
			reach += (absf(n.dot(a.basis[i])) * size_a[i] + absf(n.dot(b.basis[i])) * size_b[i]) * 0.5
		if absf(n.dot(b.origin - a.origin)) >= reach - slack:
			return false
	return true


# The nearest way its box can lie flat on one face to a prop drawn turned like `b`: whichever of its own axes is
# most nearly upright made exactly upright (or downright), turned about the upright as `b` is. How a disguise's
# collision shape lies on other screens (remote_player.set_pose), so a shot at what you see hits what is there.
static func lying(b: Basis) -> Basis:
	b = b.orthonormalized()
	var up := 1
	for i: int in [0, 2]:
		if absf(b[i].y) > absf(b[up].y):
			up = i
	var tip := Basis()
	var unit: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var to := Vector3.UP if b[up].y > 0.0 else Vector3.DOWN
	if unit[up] != to:
		var axis := unit[up].cross(to)
		if axis.length() < 0.001:
			axis = Vector3.RIGHT   # (upside down)
		tip = Basis(axis.normalized(), unit[up].angle_to(to))
	# ...turned about the upright the way `b` is: line up one of its level axes
	var level := 0 if up != 0 else 2
	var want := Vector3(b[level].x, 0.0, b[level].z)
	var have: Vector3 = tip * unit[level]
	have.y = 0.0
	if want.length() < 0.001 or have.length() < 0.001:
		return tip
	return Basis(Vector3.UP, have.signed_angle_to(want, Vector3.UP)) * tip


static func _add_mesh(root: Node3D, mesh: Mesh, color: Color, pos: Vector3, surface := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color, surface)
	mi.position = pos
	root.add_child(mi)
	return mi


static func _cyl(top_r: float, bottom_r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bottom_r
	c.height = h
	c.radial_segments = 24
	c.rings = 1
	return c


# The pickle's shape: u runs 0..1 from end to end (along z), ang around it (0 = to the side, PI/2 = on top).
const PICKLE_LENGTH := 1.45
const PICKLE_RADIUS := 0.2


static func _pickle_center(u: float) -> Vector3:
	var v := u - 0.5
	# A banana curve to one side, and the ends droop a little (floppy).
	return Vector3(0.1 * (1.0 - 4.0 * v * v), PICKLE_RADIUS - 0.05 * 4.0 * v * v + 0.01, v * PICKLE_LENGTH)


static func _pickle_radius(u: float, ang: float) -> float:
	var r := PICKLE_RADIUS * pow(sin(PI * u), 0.42)   # rounded ends, not points
	r *= 1.0 + 0.05 * sin(u * 19.0) + 0.025 * sin(ang * 5.0 + u * 11.0)   # lumpy, like the real thing
	return r


static func _pickle_point(u: float, ang: float, out := 1.0) -> Vector3:
	return _pickle_center(u) + Vector3(cos(ang), sin(ang), 0.0) * _pickle_radius(u, ang) * out


static func _pickle_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 40
	var around := 28
	var dark := Color(0.17, 0.3, 0.07)
	var light := Color(0.36, 0.52, 0.14)
	var grid := []
	for i in rings + 1:
		var u := float(i) / rings
		var row := []
		for j in around + 1:
			var ang := TAU * j / around
			var stripe := pow(0.5 + 0.5 * cos(ang * 9.0), 3.0)            # faint dark stripes down its length
			var c := light.lerp(dark, 0.35 + 0.45 * stripe)
			c = c.lerp(Color(0.5, 0.52, 0.2), 0.35 * pow(absf(u - 0.5) * 2.0, 4.0))   # yellowish ends
			row.append([_pickle_point(u, ang), c])
		grid.append(row)
	for i in rings:
		for j in around:
			var q := [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_color(q[k][1])
				st.add_vertex(q[k][0])
	st.generate_normals()
	return st.commit()


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


# (Off the disk if it was made there before: finished_pieces.gd. A real prop and a disguise come from here alike.)
static func make_visual(type_name: String, later := false) -> Node3D:
	var kept: Node3D = load("res://scripts/finished_pieces.gd").look(type_name, later)
	if kept == null:
		return made_visual(type_name)
	PropAnims.back(kept, type_name)
	return kept


static func made_visual(type_name: String) -> Node3D:
	if type_name.ends_with("!"):
		return made_visual(type_name.left(-1))   # (fixed in place: looks the same)
	if "^" in type_name:
		var cv := made_visual(type_name.get_slice("^", 0))
		if base_type(type_name) == "wheelie_bin":   # (Dec 25)
			TownProps.tint(cv, Color("#" + type_name.get_slice("^", 1)))
		elif FlowerColors.is_prop(type_name):   # (Dec 27)
			FlowerColors.paint(cv, type_name, type_name.get_slice("^", 1))
		elif ChoirColors.PROPS.has(base_type(type_name)):   # (Dec 28)
			ChoirColors.paint(cv, base_type(type_name), 0, Color("#" + type_name.get_slice("^", 1)))
		else:
			ExtraProps.PotionProps.tint(cv, Color("#" + type_name.get_slice("^", 1)))   # (its brew in the chosen colour)
		return cv
	if "#" in type_name:
		var sv := made_visual(type_name.get_slice("#", 0))
		PropAnims.set_state(sv, type_name, state_of(type_name))
		return sv
	if "@" in type_name and base_type(type_name) == HouseholdProps.STACK:   # (Dec 27)
		return HouseholdProps.make(HouseholdProps.STACK, scale_of(type_name))
	if "@" in type_name:
		var v := made_visual(base_type(type_name))
		v.scale = Vector3.ONE * scale_of(type_name) * grown(type_name)
		return v
	var made := _make_plain(type_name)
	StayPut.on(made, type_name)   # (no pattern of it asks where it stands: Dec 25)
	if TYPES.get(type_name, {}).has("grown"):
		made.scale = Vector3.ONE * float(TYPES[type_name]["grown"])   # (too small to find at its own size: GROWN)
	return made


static func _make_plain(type_name: String) -> Node3D:
	if TYPES.get(type_name, {}).has("model"):
		var mv := Models.instance(TYPES[type_name]["model"])
		PropAnims.dress(mv, type_name)
		return mv
	if PenguinProp.has(type_name):
		var pv := PenguinProp.make(type_name)
		PropAnims.dress(pv, type_name)
		return pv
	if ToolProps.has(type_name):   # (Dec 20)
		var tv := ToolProps.make(type_name)
		PropAnims.dress(tv, type_name)
		return tv
	if Outhouse.is_prop(type_name):   # (Dec 21; every look: Dec 23)
		var ov := Outhouse.make_prop(Outhouse.look_of(type_name))
		PropAnims.dress(ov, type_name)
		return ov
	if MedievalProps.has(type_name):   # (Dec 21)
		var mdv := MedievalProps.make(type_name)
		PropAnims.dress(mdv, type_name)
		return mdv
	if SundryProps.has(type_name):   # (Dec 13: sundry_props.gd)
		var sv2 := SundryProps.make(type_name)
		PropAnims.dress(sv2, type_name)
		return sv2
	if FireExtinguisher.has(type_name):   # (Dec 16)
		var fv := FireExtinguisher.make(type_name)
		PropAnims.dress(fv, type_name)
		return fv
	if Paintings.has(type_name):   # (Dec 21)
		var pnv := Paintings.make(type_name)
		PropAnims.dress(pnv, type_name)
		return pnv
	if Bookshelves.has(type_name):   # (Dec 20)
		var bsv := Bookshelves.make(type_name)
		PropAnims.dress(bsv, type_name)
		return bsv
	if SportsProps.has(type_name):   # (Dec 21: sports_props.gd)
		var spv := SportsProps.make(type_name)
		PropAnims.dress(spv, type_name)
		return spv
	if WinterProps.has(type_name):   # (Dec 23: winter_props.gd)
		var wpv := WinterProps.make(type_name)
		PropAnims.dress(wpv, type_name)
		return wpv
	if AcreProps.has(type_name):   # (Dec 23: acre_props.gd)
		var acv := AcreProps.make(type_name)
		PropAnims.dress(acv, type_name)
		return acv
	if LostProps.has(type_name):   # (Dec 26: lost_props.gd)
		var lpv := LostProps.make(type_name)
		PropAnims.dress(lpv, type_name)
		return lpv
	if BeachProps.has(type_name):   # (Dec 23: beach_props.gd)
		var bpv := BeachProps.make(type_name)
		PropAnims.dress(bpv, type_name)
		return bpv
	if YardProps.has(type_name):   # (Dec 22: yard_props.gd)
		var ypv := YardProps.make(type_name)
		PropAnims.dress(ypv, type_name)
		return ypv
	if TropicalFruit.has(type_name):   # (Dec 23: tropical_fruit.gd)
		var tfv := TropicalFruit.make(type_name)
		PropAnims.dress(tfv, type_name)
		return tfv
	if PoolProps.has(type_name):   # (Dec 24: pool_props.gd)
		var plv := PoolProps.make(type_name)
		PropAnims.dress(plv, type_name)
		return plv
	if TikiTorch.has(type_name):   # (Dec 24)
		var ttv := TikiTorch.make(type_name)
		PropAnims.dress(ttv, type_name)
		return ttv
	if OfficeProps.has(type_name):   # (Dec 26: office_props.gd)
		var opv := OfficeProps.make(type_name)
		PropAnims.dress(opv, type_name)
		return opv
	if TownProps.has(type_name):   # (Dec 25: town_props.gd)
		var twv := TownProps.make(type_name)
		PropAnims.dress(twv, type_name)
		return twv
	if ChoirProps.has(type_name):   # (Dec 26: choir_props.gd)
		var chv := ChoirProps.make(type_name)
		PropAnims.dress(chv, type_name)
		return chv
	if FlatTV.has(type_name):   # (Dec 25)
		return FlatTV.make(type_name)
	if ElectronicsProps.has(type_name):   # (Dec 26: electronics_props.gd)
		return ElectronicsProps.make(type_name)
	if ClockProps.has(type_name):   # (Dec 26)
		return ClockProps.make(type_name)
	if HaloWorksProps.has(type_name):   # (Dec 26: halo_works_props.gd)
		var hwv := HaloWorksProps.make(type_name)
		PropAnims.dress(hwv, type_name)
		return hwv
	if ToyProps.has(type_name):   # (Dec 27)
		return ToyProps.make(type_name)
	if HouseholdProps.has(type_name):   # (Dec 27)
		return HouseholdProps.make(type_name)
	if PropaneProp.has(type_name):   # (Dec 27)
		return PropaneProp.make(type_name)
	if ShopKit.has(type_name):   # (Dec 27)
		return ShopKit.make(type_name)
	if BoatProps.has(type_name):   # (Dec 28)
		return BoatProps.make(type_name)
	if PrinterProp.has(type_name):   # ("HP" the printer: Dec 11)
		var hv := PrinterProp.make(type_name)
		PropAnims.dress(hv, type_name)
		return hv
	if Band.has(type_name):
		var bv := Band.make(type_name)
		PropAnims.dress(bv, type_name)
		return bv
	if Armoury.has(type_name):
		var av := Armoury.make(type_name)
		PropAnims.dress(av, type_name)
		return av
	if ExtraProps.has(type_name):
		var ev := ExtraProps.make(type_name)
		PropAnims.dress(ev, type_name)
		return ev
	var root := Node3D.new()
	if ClassicProps.make(type_name, root):   # (the classic props, made properly: classic_props.gd)
		PropAnims.dress(root, type_name)
		return root
	match type_name:
		"barrel":
			_add_mesh(root, _cyl(0.42, 0.42, 1.0), Color(0.55, 0.33, 0.15), Vector3(0, 0.5, 0), "wood")
			_add_mesh(root, _cyl(0.45, 0.45, 0.07), Color(0.25, 0.25, 0.28), Vector3(0, 0.22, 0), "metal")
			_add_mesh(root, _cyl(0.45, 0.45, 0.07), Color(0.25, 0.25, 0.28), Vector3(0, 0.78, 0), "metal")
		"crate":
			_add_mesh(root, _box(Vector3(0.9, 0.9, 0.9)), Color(0.78, 0.6, 0.35), Vector3(0, 0.45, 0), "wood")
			_add_mesh(root, _box(Vector3(0.94, 0.12, 0.94)), Color(0.5, 0.35, 0.18), Vector3(0, 0.45, 0), "wood")
		"lamp":
			_add_mesh(root, _cyl(0.25, 0.25, 0.08), Color(0.2, 0.2, 0.22), Vector3(0, 0.04, 0), "metal")
			_add_mesh(root, _cyl(0.05, 0.05, 1.45), Color(0.2, 0.2, 0.22), Vector3(0, 0.75, 0), "metal")
			var shade := _add_mesh(root, _cyl(0.15, 0.32, 0.35), Color(1.0, 0.9, 0.6), Vector3(0, 1.55, 0), "cloth")
			var glow: StandardMaterial3D = shade.material_override
			glow.emission_enabled = true
			glow.emission = Color(1.0, 0.85, 0.5)
			glow.emission_energy_multiplier = 0.6
		"pumpkin":
			ClassicLook.pumpkin(root)   # (Sara, Nov 25: "very basic"; classic_look.gd)
		"pot":
			_add_mesh(root, _cyl(0.35, 0.28, 0.6), Color(0.3, 0.3, 0.33), Vector3(0, 0.3, 0), "metal")
		"bench":
			_add_mesh(root, _box(Vector3(1.6, 0.1, 0.5)), Color(0.5, 0.32, 0.18), Vector3(0, 0.45, 0), "wood")
			_add_mesh(root, _box(Vector3(0.1, 0.4, 0.45)), Color(0.4, 0.25, 0.14), Vector3(-0.7, 0.2, 0), "wood")
			_add_mesh(root, _box(Vector3(0.1, 0.4, 0.45)), Color(0.4, 0.25, 0.14), Vector3(0.7, 0.2, 0), "wood")
		"books":
			_add_mesh(root, _box(Vector3(0.45, 0.12, 0.3)), Color(0.6, 0.15, 0.15), Vector3(0, 0.06, 0), "leather")
			_add_mesh(root, _box(Vector3(0.4, 0.11, 0.28)), Color(0.15, 0.3, 0.6), Vector3(0.02, 0.175, 0), "leather")
			_add_mesh(root, _box(Vector3(0.42, 0.1, 0.29)), Color(0.2, 0.5, 0.25), Vector3(-0.01, 0.28, 0), "leather")
		"hay":
			ClassicLook.hay(root)
		"apple":
			var a := SphereMesh.new()
			a.radial_segments = 24   # (Godot's default is 64 x 32: ~4000 triangles each; Nov 26 audit)
			a.rings = 12
			a.radius = 0.13
			a.height = 0.24
			_add_mesh(root, a, Color(0.8, 0.08, 0.1), Vector3(0, 0.12, 0), "glossy")
			_add_mesh(root, _cyl(0.008, 0.012, 0.06), Color(0.35, 0.22, 0.1), Vector3(0, 0.26, 0))
			var leaf := _add_mesh(root, _box(Vector3(0.07, 0.01, 0.035)), Color(0.25, 0.6, 0.2), Vector3(0.035, 0.265, 0))
			leaf.rotation.z = 0.4
		"pickle":
			# A big, floppy pickle lying on its side (Ted, Nov 18: the old one was three capsules and looked like
			# something else entirely): one smooth body with rounded ends, a gentle banana curve, slightly lumpy,
			# faint darker stripes down its length, and little warts all over.
			var body := _add_mesh(root, _pickle_mesh(), Color(1, 1, 1), Vector3.ZERO, "glossy")
			(body.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
			var rng := RandomNumberGenerator.new()
			rng.seed = 7   # the same warts on every screen
			for i in 22:
				var u := rng.randf_range(0.12, 0.88)
				var ang := rng.randf_range(-0.2, PI + 0.2)   # the top and sides (nobody sees its belly)
				var wart := SphereMesh.new()
				wart.radial_segments = 8   # (Godot's default is 64 x 32: ~4000 triangles each; Nov 26 audit)
				wart.rings = 4
				wart.radius = rng.randf_range(0.022, 0.038)
				wart.height = wart.radius * 1.6
				var at := _pickle_point(u, ang, 0.98)
				_add_mesh(root, wart, Color(0.26, 0.42, 0.1), at, "plant")
	PropAnims.dress(root, type_name)
	return root
