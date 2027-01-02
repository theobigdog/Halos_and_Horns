# Characters (Ted, Nov 20: goodbye vertical Tylenol). Built from the KayKit Adventurers and Skeletons
# packs (CC0, Kay Lousberg), which share one skeleton, so parts mix freely: any head on any upper body
# on any legs. An outfit picks each slot:
#   crown  - a halo (angels) or horns (demons), made here
#   head   - a character's head (with its hat or helmet, or "bare")
#   upper  - body and arms (with its cape or cloak, or without)
#   lower  - legs
#   skin   - skin colour (the skin-coloured parts of the texture are recoloured)
#   trail  - the colour of your blessings (angels) or flying flames (demons)
# Angels also get feathered wings and demons bat wings, so the teams always read at a glance.
extends RefCounted

static var DemonWings: GDScript:
	get:
		if DemonWings == null:
			DemonWings = load("res://scripts/demon_wings.gd")
		return DemonWings
const WingMotion = preload("res://scripts/wing_motion.gd")
static var HornCrowns: GDScript:
	get:
		if HornCrowns == null:
			HornCrowns = load("res://scripts/horn_crowns.gd")
		return HornCrowns
const Graphics = preload("res://scripts/graphics.gd")
# One person's own set (scripts/sara/): listed in the Wardrobe only on its owner's machine, accepted from anyone.
const SaraSet = preload("res://scripts/sara/sara_set.gd")
static var SaraBody: GDScript:   # (no round needs it)
	get:
		if SaraBody == null:
			SaraBody = load("res://scripts/sara/sara_body.gd")
		return SaraBody
const TallRig = preload("res://scripts/tall_rig.gd")
const PieceCache = preload("res://scripts/piece_cache.gd")
# The tall, hand-built characters (Ted, Dec 6: angel/demon pairs, scripts/tall/): name -> its script. Each has NAME,
# LABEL, ROLE, CROWN (its own crown, which the rest of its team may wear too, or "") and static add(sk, slot, role,
# skin_hex), hull(), crown(hull), wings(skin). Their pieces mix (Ted, Dec 7: picking an upper body put on a whole other
# character, "I want to be able to customize"): any head, upper and lower made on the same figure (TALL_FIGURE) share
# one body. Pieces of different figures can't, so the head says which body you have (`body_kind`, `with_body`).
# (in Wardrobe order: the rebuilt originals in their team's order, then the new pairs)
const TALL := {
	"TallKnight": "res://scripts/tall/knight.gd",
	"TallKnightBare": "res://scripts/tall/knight_bare.gd",
	"TallKnightAmari": "res://scripts/tall/knight_amari.gd",
	"TallBarbarian": "res://scripts/tall/tall_barbarian.gd",
	"TallBarbarianBare": "res://scripts/tall/tall_barbarian_bare.gd",
	"TallBarbarianRowan": "res://scripts/tall/barbarian_rowan.gd",
	"TallMage": "res://scripts/tall/tall_mage.gd",
	"TallMageBare": "res://scripts/tall/tall_mage_bare.gd",
	"TallMageLiora": "res://scripts/tall/tall_mage_liora.gd",
	"TallRogue": "res://scripts/tall/tall_rogue.gd",
	"TallRogueHooded": "res://scripts/tall/tall_rogue_hooded.gd",
	"TallSkeletonWarrior": "res://scripts/tall/tall_skeleton_warrior.gd",
	"TallSkeletonWarriorBare": "res://scripts/tall/tall_skeleton_warrior_bare.gd",
	"TallSkeletonMage": "res://scripts/tall/tall_skeleton_mage.gd",
	"TallSkeletonMageBare": "res://scripts/tall/tall_skeleton_mage_bare.gd",
	"TallSkeletonRogue": "res://scripts/tall/tall_skeleton_rogue.gd",
	"TallSkeletonRogueBare": "res://scripts/tall/tall_skeleton_rogue_bare.gd",
	"TallSkeletonMinion": "res://scripts/tall/tall_skeleton_minion.gd",
	"Treetopper": "res://scripts/tall/treetopper.gd",
	"TreetopperDerpy": "res://scripts/tall/treetopper_derpy.gd",
	"Krampus": "res://scripts/tall/krampus.gd",
	"Lightkeeper": "res://scripts/tall/lightkeeper.gd",
	"LightkeeperSolenne": "res://scripts/tall/lightkeeper_solenne.gd",
	"DeepLure": "res://scripts/tall/deeplure.gd",
	"DeepLureVesper": "res://scripts/tall/deeplure_vesper.gd",
	"StormSeraph": "res://scripts/tall/storm_seraph.gd",
	"MagmaGolem": "res://scripts/tall/magma_golem.gd",
	"GlassSaint": "res://scripts/tall/glass_saint.gd",
	"Gargoyle": "res://scripts/tall/gargoyle.gd",
	"GuardianPaladin": "res://scripts/tall/guardian_paladin.gd", "FallenPaladin": "res://scripts/tall/fallen_paladin.gd",
	"ImpBandleader": "res://scripts/tall/imp_bandleader.gd",
	"HellReceptionist": "res://scripts/tall/hell_receptionist.gd",
	"PearlyBouncer": "res://scripts/tall/pearly_bouncer.gd",
	"ChoirCherub": "res://scripts/tall/choir_cherub.gd",
	"InfernalDragon": "res://scripts/tall/infernal_dragon.gd",
	"RisingPhoenix": "res://scripts/tall/rising_phoenix.gd",
	"Hellhound": "res://scripts/tall/hellhound.gd",
	"PegasusKnight": "res://scripts/tall/pegasus_knight.gd",
	"SeasonSpring": "res://scripts/tall/season_spring.gd", "SeasonSummer": "res://scripts/tall/season_summer.gd",
	"SeasonAutumn": "res://scripts/tall/season_autumn.gd", "SeasonWinter": "res://scripts/tall/season_winter.gd",
	"ElementalFire": "res://scripts/tall/elemental_fire.gd", "ElementalWater": "res://scripts/tall/elemental_water.gd",
	"ElementalEarth": "res://scripts/tall/elemental_earth.gd", "ElementalAir": "res://scripts/tall/elemental_air.gd",
	"PrismaticSeraph": "res://scripts/tall/prismatic_seraph.gd", "PrismaticFiend": "res://scripts/tall/prismatic_fiend.gd",
	# Dec 9 (Ted: "I do want 3 more demons to at least balance"): three demons with bodies of their own
	"ZombieDemon": "res://scripts/tall/zombie_demon.gd", "MummyDemon": "res://scripts/tall/mummy_demon.gd",
	"FrostDemon": "res://scripts/tall/frost_demon.gd", "VenomDemon": "res://scripts/tall/venom_demon.gd",
	"LanternGhost": "res://scripts/tall/lantern_ghost.gd", "BogBrute": "res://scripts/tall/bog_brute.gd",
	# Dec 9, later (Ted's picks from the concept sheets: S25, L24, A49, A60, D4): four angels and a demon, 26 v 26
	"SunPriestess": "res://scripts/tall/sun_priestess.gd", "LanternGuide": "res://scripts/tall/lantern_guide.gd",
	"Alchemist": "res://scripts/tall/alchemist.gd", "VeiledWarden": "res://scripts/tall/veiled_warden.gd",
	"PlagueDoctor": "res://scripts/tall/plague_doctor.gd",
	# Dec 10 (Ted: "A squirrel angel and a matching skunk demon"): a body of its own
	"SquirrelAngel": "res://scripts/tall/squirrel_angel.gd",
	"SkunkDemon": "res://scripts/tall/skunk_demon.gd",
	"DoomHerald": "res://scripts/tall/doom_herald.gd",   # (Dec 13: two tester pairs, nods only)
	"PanTrickster": "res://scripts/tall/pan_trickster.gd",
	"RainbowKeeper": "res://scripts/tall/rainbow_keeper.gd",
	# Dec 22 (Ted's six picks: "we should probably add some more angel skins ... something with a harp"): the shared figures
	"Harpist": "res://scripts/tall/harpist.gd",
	"MoonPriestess": "res://scripts/tall/moon_priestess.gd",
	"NightGuardian": "res://scripts/tall/night_guardian.gd",
	"RoadCaptain": "res://scripts/tall/road_captain.gd",
	"DiscoAngel": "res://scripts/tall/disco_angel.gd",
	"SnowAngel": "res://scripts/tall/snow_angel.gd",
	# Dec 26: a synth space cadet for each team (cadet_look.gd): the clean signal and the same patch overdriven
	"CadetAngel": "res://scripts/tall/cadet_angel.gd", "CadetDemon": "res://scripts/tall/cadet_demon.gd",
	# Dec 31: two pairs on the shared figures, a welder djinn for each team and two singers
	"DjinnAngel": "res://scripts/tall/djinn_angel.gd", "DjinnDemon": "res://scripts/tall/djinn_demon.gd",
	"Valkyrie": "res://scripts/tall/valkyrie.gd", "Siren": "res://scripts/tall/siren.gd",
	"FerretWitch": "res://scripts/tall/ferret_witch.gd",
	# Dec 10 (Ted: "...maybe some Trickster demon to match?" the animal keeper): a fox trickster, a body of its own
	"FoxfireSwindler": "res://scripts/tall/vixen.gd",
	# Dec 10 (Ted: "An animal-keeper/lover Angel named 'Friskers'"; then "Friskers aka Sarge is female"): the women's figure, a kitten, a bunny and a bluebird
	"Friskers": "res://scripts/tall/friskers.gd",
	# Dec 11 (Ted: "1 more" skin set: Boop, a messenger angel in his wedding best): the men's figure
	"Boop": "res://scripts/tall/boop.gd",
	# Dec 11 (Ted: "Jess is definitely the demon ... maybe even shoot it out her nose"): the women's figure, fire from her nostrils
	"Jess": "res://scripts/tall/jess.gd",
	# Dec 13: a sysadmin angel and a gamer imp on the men's figure
	"SysopSeraph": "res://scripts/tall/sysop_seraph.gd", "GloatImp": "res://scripts/tall/gloat_imp.gd",
	"SugarwingSeraph": "res://scripts/tall/sugarwing_seraph.gd", "BrimstoneSaucier": "res://scripts/tall/brimstone_saucier.gd", "TheoAngel": "res://scripts/tall/theo_angel.gd", "TheoDemon": "res://scripts/tall/theo_demon.gd",   # (Dec 13: the chef pair, a bakery owner's tribute)
	# Dec 22 (Ted: "some solid color demon options for people who want to camouflage"): seven surfaces, men and women, all from
	# one builder (camo_body.gd)
	"CamoStoneMan": "res://scripts/tall/camo/stone_man.gd", "CamoStoneWoman": "res://scripts/tall/camo/stone_woman.gd",
	"CamoWoodMan": "res://scripts/tall/camo/wood_man.gd", "CamoWoodWoman": "res://scripts/tall/camo/wood_woman.gd",
	"CamoMossMan": "res://scripts/tall/camo/moss_man.gd", "CamoMossWoman": "res://scripts/tall/camo/moss_woman.gd",
	"CamoBrickMan": "res://scripts/tall/camo/brick_man.gd", "CamoBrickWoman": "res://scripts/tall/camo/brick_woman.gd",
	"CamoSootMan": "res://scripts/tall/camo/soot_man.gd", "CamoSootWoman": "res://scripts/tall/camo/soot_woman.gd",
	"CamoSandMan": "res://scripts/tall/camo/sand_man.gd", "CamoSandWoman": "res://scripts/tall/camo/sand_woman.gd",
	"CamoPlasterMan": "res://scripts/tall/camo/plaster_man.gd", "CamoPlasterWoman": "res://scripts/tall/camo/plaster_woman.gd",
	# the starter sets (Dec 8): four per team on a unisex body of each team's own, every piece swaps with every other
	"AngelNovice": "res://scripts/tall/starter/angel_novice.gd", "AngelSentinel": "res://scripts/tall/starter/angel_sentinel.gd",
	"AngelPilgrim": "res://scripts/tall/starter/angel_pilgrim.gd", "AngelHerald": "res://scripts/tall/starter/angel_herald.gd",
	"DemonScamp": "res://scripts/tall/starter/demon_scamp.gd", "DemonBrawler": "res://scripts/tall/starter/demon_brawler.gd",
	"DemonDerpy": "res://scripts/tall/starter/demon_derpy.gd",
	"DemonCultist": "res://scripts/tall/starter/demon_cultist.gd", "DemonTrickster": "res://scripts/tall/starter/demon_trickster.gd",
	# the Sara set's tall bodies (listed, like the rest of that set, only in its owner's game: SaraSet)
	"SaraAngel": "res://scripts/sara/tall/sara_angel_tall.gd",
	"SaraDemon": "res://scripts/sara/tall/sara_demon_tall.gd",
	"BasicManAngel": "res://scripts/tall/basics/man_angel_1.gd",
	"BasicWomanAngel": "res://scripts/tall/basics/woman_angel_1.gd",
	"BasicGlowAngel": "res://scripts/tall/basics/glow_angel.gd",
	"BasicManDemon": "res://scripts/tall/basics/man_demon_1.gd",
	"BasicWomanDemon": "res://scripts/tall/basics/woman_demon_1.gd",
	"BasicEmberDemon": "res://scripts/tall/basics/ember_demon.gd",
	"TeeAngel": "res://scripts/tall/basics/tee_angel.gd",
	"HoodieAngel": "res://scripts/tall/basics/hoodie_angel.gd",
	"JeansAngel": "res://scripts/tall/basics/jeans_angel.gd",
	"ShortsAngel": "res://scripts/tall/basics/shorts_angel.gd",
	"TeeDemon": "res://scripts/tall/basics/tee_demon.gd",
	"HoodieDemon": "res://scripts/tall/basics/hoodie_demon.gd",
	"JeansDemon": "res://scripts/tall/basics/jeans_demon.gd",
	"ShortsDemon": "res://scripts/tall/basics/shorts_demon.gd",
	"BasicElderAngel": "res://scripts/tall/basics/man_angel_2.gd",
	"BasicBuzzAngel": "res://scripts/tall/basics/man_angel_3.gd",
	"BasicPonyAngel": "res://scripts/tall/basics/woman_angel_2.gd",
	"BasicCurlsAngel": "res://scripts/tall/basics/woman_angel_3.gd",
	"BasicDustAngel": "res://scripts/tall/basics/dust_angel.gd",
	"BasicBruiserDemon": "res://scripts/tall/basics/man_demon_2.gd",
	"BasicLocsDemon": "res://scripts/tall/basics/man_demon_3.gd",
	"BasicWildDemon": "res://scripts/tall/basics/woman_demon_2.gd",
	"BasicPonyDemon": "res://scripts/tall/basics/woman_demon_3.gd",
	"BasicBurnDemon": "res://scripts/tall/basics/burn_demon.gd",
	"HenleyAngel": "res://scripts/tall/basics/henley_angel.gd",
	"SweaterAngel": "res://scripts/tall/basics/sweater_angel.gd",
	"ShirtAngel": "res://scripts/tall/basics/shirt_angel.gd",
	"TankDemon": "res://scripts/tall/basics/tank_demon.gd",
	"FlannelDemon": "res://scripts/tall/basics/flannel_demon.gd",
	"ZipDemon": "res://scripts/tall/basics/zip_demon.gd",
	"JoggersAngel": "res://scripts/tall/basics/joggers_angel.gd",
	"PleatsAngel": "res://scripts/tall/basics/pleats_angel.gd",
	"CargoDemon": "res://scripts/tall/basics/cargo_demon.gd",
	"LeggingsDemon": "res://scripts/tall/basics/leggings_demon.gd",
}
# The figure each tall character is built on (tall_figure_m.gd, tall_figure.gd, tall_skeleton.gd): its pieces fit any
# other piece of the same figure. One not listed has a body of its own (Krampus, MagmaGolem, Gargoyle, InfernalDragon,
# Hellhound, BogBrute): its pieces only fit each other. (Dec 17, Ted: "Yes please test them": the demons built on the men's
# figure and reshaped by their own bulk() were tried on the plain men's body, head on body and body under head, neck and
# waist; the twelve that sit cleanly are "man" now. The Bog Brute's head is built hunched forward, so the plain body's
# neck shows behind it: he stays whole. Unlocks.MOVED_TO_FIGURE keeps their old "body" unlocks.)
const TALL_FIGURE := {
	"TallKnight": "man", "TallKnightBare": "man", "TallKnightAmari": "man", "TallBarbarian": "man", "TallBarbarianBare": "man", "TallBarbarianRowan": "man",
	"TallMage": "woman", "TallMageBare": "woman", "TallMageLiora": "woman", "TallRogue": "woman", "TallRogueHooded": "woman",
	"Treetopper": "woman", "TreetopperDerpy": "woman", "Lightkeeper": "woman", "LightkeeperSolenne": "woman", "DeepLure": "woman", "DeepLureVesper": "woman", "StormSeraph": "woman", "GlassSaint": "woman", "GuardianPaladin": "man", "FallenPaladin": "man", "HellReceptionist": "woman", "PearlyBouncer": "man", "ChoirCherub": "woman", "RisingPhoenix": "woman", "PegasusKnight": "woman", "SeasonSpring": "woman", "SeasonSummer": "man", "SeasonAutumn": "woman", "SeasonWinter": "man", "SquirrelAngel": "man", "PrismaticSeraph": "woman", "SunPriestess": "woman", "LanternGuide": "man", "Alchemist": "man", "Boop": "man", "SysopSeraph": "man", "GloatImp": "man", "SugarwingSeraph": "woman", "BrimstoneSaucier": "man", "TheoAngel": "man", "TheoDemon": "man", "VeiledWarden": "man", "PlagueDoctor": "man", "Friskers": "woman", "Jess": "woman", "SkunkDemon": "woman", "DoomHerald": "man", "PanTrickster": "man", "RainbowKeeper": "woman", "FerretWitch": "woman", "SaraAngel": "woman", "SaraDemon": "woman",
	"ZombieDemon": "man", "MummyDemon": "man", "FrostDemon": "man", "VenomDemon": "man", "FoxfireSwindler": "man",
	"PrismaticFiend": "man", "LanternGhost": "man", "ImpBandleader": "man", "ElementalFire": "man", "ElementalWater": "man",
	"ElementalEarth": "man", "ElementalAir": "man",
	"Harpist": "woman", "MoonPriestess": "woman", "NightGuardian": "man", "RoadCaptain": "man", "DiscoAngel": "man", "SnowAngel": "woman",
	"CadetAngel": "man", "CadetDemon": "man",
	"DjinnAngel": "man", "DjinnDemon": "man", "Valkyrie": "woman", "Siren": "woman",
	"CamoStoneMan": "man", "CamoStoneWoman": "woman", "CamoWoodMan": "man", "CamoWoodWoman": "woman",
	"CamoMossMan": "man", "CamoMossWoman": "woman", "CamoBrickMan": "man", "CamoBrickWoman": "woman",
	"CamoSootMan": "man", "CamoSootWoman": "woman", "CamoSandMan": "man", "CamoSandWoman": "woman",
	"CamoPlasterMan": "man", "CamoPlasterWoman": "woman",
	"TallSkeletonWarrior": "skeleton", "TallSkeletonWarriorBare": "skeleton", "TallSkeletonMage": "skeleton",
	"TallSkeletonMageBare": "skeleton", "TallSkeletonRogue": "skeleton", "TallSkeletonRogueBare": "skeleton",
	"TallSkeletonMinion": "skeleton",
	"AngelNovice": "angel_starter", "AngelSentinel": "angel_starter", "AngelPilgrim": "angel_starter", "AngelHerald": "angel_starter",
	"DemonScamp": "demon_starter", "DemonBrawler": "demon_starter", "DemonCultist": "demon_starter", "DemonTrickster": "demon_starter",
	"DemonDerpy": "demon_starter",
	"BasicManAngel": "man", "BasicWomanAngel": "woman", "BasicGlowAngel": "man", "BasicManDemon": "man", "BasicWomanDemon": "woman", "BasicEmberDemon": "man",
	"BasicElderAngel": "man", "BasicBuzzAngel": "man", "BasicPonyAngel": "woman", "BasicCurlsAngel": "woman", "BasicDustAngel": "woman", "BasicBruiserDemon": "man", "BasicLocsDemon": "man", "BasicWildDemon": "woman", "BasicPonyDemon": "woman", "BasicBurnDemon": "woman",
	"TeeAngel": "any", "HoodieAngel": "any", "JeansAngel": "any", "ShortsAngel": "any", "TeeDemon": "any", "HoodieDemon": "any", "JeansDemon": "any", "ShortsDemon": "any",
	"HenleyAngel": "any", "SweaterAngel": "any", "ShirtAngel": "any", "TankDemon": "any", "FlannelDemon": "any", "ZipDemon": "any", "JoggersAngel": "any", "PleatsAngel": "any", "CargoDemon": "any", "LeggingsDemon": "any",
}
# Basics (Ted, Dec 22: "where we're lacking is ease of mixing outfit pieces"): tops and bottoms that belong to no set and
# go with EVERY body of CUT_BODIES. One script each (scripts/tall/basics/), which cuts itself for the body it is put on:
# the skeleton's meta "hh_body" says which (worn_body). Their TALL_FIGURE is ANY_BODY. [id, slot], in Wardrobe order;
# a team's first top and bottom are what a basic head from another body comes with. Never a matching set, never an aura.
const ANY_BODY := "any"
const CUT_BODIES := ["man", "woman", "angel_starter", "demon_starter"]
# The starter sets go with a man's and a woman's pieces too (Ted, Dec 31): a body of their own among themselves, moved onto the other
# one's with anything of his or hers on (tall/starter/refit.gd; worn_body says which).
const STARTER_BODIES := ["angel_starter", "demon_starter"]
const BASICS := {"angel": [["TeeAngel", "upper"], ["HoodieAngel", "upper"], ["HenleyAngel", "upper"], ["SweaterAngel", "upper"], ["ShirtAngel", "upper"], ["JeansAngel", "lower"], ["ShortsAngel", "lower"], ["JoggersAngel", "lower"], ["PleatsAngel", "lower"]], "demon": [["TeeDemon", "upper"], ["HoodieDemon", "upper"], ["TankDemon", "upper"], ["FlannelDemon", "upper"], ["ZipDemon", "upper"], ["JeansDemon", "lower"], ["ShortsDemon", "lower"], ["CargoDemon", "lower"], ["LeggingsDemon", "lower"]]}
const BASIC_HEADS := ["BasicManAngel", "BasicWomanAngel", "BasicGlowAngel", "BasicManDemon", "BasicWomanDemon", "BasicEmberDemon", "BasicElderAngel", "BasicBuzzAngel", "BasicPonyAngel", "BasicCurlsAngel", "BasicDustAngel", "BasicBruiserDemon", "BasicLocsDemon", "BasicWildDemon", "BasicPonyDemon", "BasicBurnDemon"]   # the ordinary heads that go with them (LISTED_HEADS lists them; on a man's or woman's body)
const BODY_LABELS := {"any": "any body but a creature's own", "classic": "the classic body", "man": "the tall men's body", "woman": "the tall women's body",
		"skeleton": "the tall skeletons' body", "angel_starter": "the angels' starter body", "demon_starter": "the demons' starter body"}
# A character's other head (bare-headed, hooded): the same upper and lower as the first, so those tabs list the first
# only (and when the head is the variant, its own upper and lower are drawn: the Hooded Rogue's scarf lies round a hood).
const TALL_VARIANT := {"TallKnightBare": "TallKnight", "TallBarbarianBare": "TallBarbarian", "TallMageBare": "TallMage",
	"TallKnightAmari": "TallKnight", "TallMageLiora": "TallMage", "TallBarbarianRowan": "TallBarbarian",
	"DeepLureVesper": "DeepLure", "LightkeeperSolenne": "Lightkeeper", "TreetopperDerpy": "Treetopper",
	"TallRogueHooded": "TallRogue", "TallSkeletonWarriorBare": "TallSkeletonWarrior",
	"TallSkeletonMageBare": "TallSkeletonMage", "TallSkeletonRogueBare": "TallSkeletonRogue"}
# What the Wardrobe lists (Ted, Dec 8: "Can we remove all the unnecessary skins, from all slots and both teams... keep
# Amari and ditch the Knights, keep Rowan, ditch the Barbarians", and his list of keepers). The rest stay in TALL, so
# they still build (a kept variant wears its first's pieces, and old outfits still draw on older games), but nothing
# unlisted can be picked: clean_outfit turns it into the team's default.
# Heads in Wardrobe order: [id, label] (his keepers first, then a generic head or two: "keep a generic head or two
# from each team").
const LISTED_HEADS := {
	"angel": [["TallKnightAmari", "Amari"], ["TallBarbarianRowan", "Rowan"], ["TallMageLiora", "Liora"],
		["TallMage", "Mage"], ["TallRogueHooded", "Rogue"], ["Treetopper", "Tree-topper"], ["TreetopperDerpy", "Cattywampus"],
		["Lightkeeper", "Lighthouse Keeper"], ["LightkeeperSolenne", "Solenne"], ["StormSeraph", "Storm Seraph"],
		["GlassSaint", "Stained-glass Saint"], ["GuardianPaladin", "Guardian Paladin"], ["PearlyBouncer", "Pearly-gates Bouncer"],
		["ChoirCherub", "Choir Cherub"], ["RisingPhoenix", ""], ["PegasusKnight", ""],
		["SeasonSpring", ""], ["SeasonSummer", ""], ["SeasonAutumn", ""], ["SeasonWinter", ""], ["PrismaticSeraph", ""],
		["SunPriestess", ""], ["LanternGuide", ""], ["Alchemist", ""], ["VeiledWarden", ""], ["SquirrelAngel", ""], ["Friskers", ""], ["Boop", ""], ["SysopSeraph", ""], ["SugarwingSeraph", ""], ["DoomHerald", ""], ["RainbowKeeper", ""], ["TheoAngel", ""],
		["Harpist", ""], ["MoonPriestess", ""], ["NightGuardian", ""], ["RoadCaptain", ""], ["DiscoAngel", ""], ["SnowAngel", ""], ["CadetAngel", ""], ["DjinnAngel", ""], ["Valkyrie", ""],
		["AngelNovice", ""], ["AngelSentinel", ""], ["AngelPilgrim", ""], ["AngelHerald", ""],
		["TallKnightBare", "Blonde"], ["TallMageBare", "Bookworm"],
			["BasicManAngel", ""], ["BasicWomanAngel", ""], ["BasicGlowAngel", ""], ["BasicElderAngel", ""], ["BasicBuzzAngel", ""], ["BasicPonyAngel", ""], ["BasicCurlsAngel", ""], ["BasicDustAngel", ""]],
	"demon": [["Krampus", "Krampus"], ["DeepLure", "Deep Lure"], ["DeepLureVesper", "Vesper"], ["MagmaGolem", "Magma Golem"],
		["Gargoyle", "Cathedral Gargoyle"], ["FallenPaladin", "Fallen Paladin"], ["ImpBandleader", "Imp Bandleader"],
		["TallSkeletonMinion", "Skeleton Minion"], ["HellReceptionist", "Karen"], ["InfernalDragon", ""], ["Hellhound", ""],
		["ElementalFire", ""], ["ElementalWater", ""], ["ElementalEarth", ""], ["ElementalAir", ""], ["PrismaticFiend", ""],
		["ZombieDemon", ""], ["MummyDemon", ""], ["FrostDemon", ""], ["VenomDemon", "Poison Arrow Demon"], ["LanternGhost", ""], ["BogBrute", ""], ["PlagueDoctor", ""], ["FoxfireSwindler", ""], ["SkunkDemon", ""], ["Jess", ""], ["GloatImp", ""], ["BrimstoneSaucier", ""], ["PanTrickster", ""], ["FerretWitch", ""], ["TheoDemon", ""], ["CadetDemon", ""], ["DjinnDemon", ""], ["Siren", ""],
		["CamoStoneMan", ""], ["CamoStoneWoman", ""], ["CamoWoodMan", ""], ["CamoWoodWoman", ""], ["CamoMossMan", ""],
		["CamoMossWoman", ""], ["CamoBrickMan", ""], ["CamoBrickWoman", ""], ["CamoSootMan", ""], ["CamoSootWoman", ""],
		["CamoSandMan", ""], ["CamoSandWoman", ""], ["CamoPlasterMan", ""], ["CamoPlasterWoman", ""],
		["DemonScamp", ""], ["DemonBrawler", ""], ["DemonCultist", ""], ["DemonTrickster", ""], ["DemonDerpy", ""],
		["TallSkeletonRogueBare", "Swashbuckler's Skull"], ["TallSkeletonWarriorBare", "Mended Skull"],
			["BasicManDemon", ""], ["BasicWomanDemon", ""], ["BasicEmberDemon", ""], ["BasicBruiserDemon", ""], ["BasicLocsDemon", ""], ["BasicWildDemon", ""], ["BasicPonyDemon", ""], ["BasicBurnDemon", ""]],
}
# (a label "": its script's LABEL. The Dec 8 pairs still being built are listed whole as soon as their scripts exist;
# each is listed on the team its script's ROLE says, whichever list it sits in here.)
# The upper and lower pieces listed, each with the head whose whole outfit it is ([piece, head]): listed under that
# head's name (Amari wears the Knight's, Rowan the Barbarian's, Liora the Mage's, Solenne the Lighthouse Keeper's,
# Vesper the Deep Lure's), and that head comes with it when it is picked for another body. One a piece each: these
# are the matching sets too.
const LISTED_BODIES := {
	"angel": [["TallKnight", "TallKnightAmari"], ["TallBarbarian", "TallBarbarianRowan"], ["TallMage", "TallMageLiora"],
		["TallRogue", "TallRogueHooded"], ["Treetopper", "Treetopper"], ["Lightkeeper", "LightkeeperSolenne"],
		["StormSeraph", "StormSeraph"], ["GlassSaint", "GlassSaint"], ["GuardianPaladin", "GuardianPaladin"],
		["PearlyBouncer", "PearlyBouncer"], ["ChoirCherub", "ChoirCherub"], ["RisingPhoenix", "RisingPhoenix"],
		["PegasusKnight", "PegasusKnight"], ["SeasonSpring", "SeasonSpring"], ["SeasonSummer", "SeasonSummer"],
		["SeasonAutumn", "SeasonAutumn"], ["SeasonWinter", "SeasonWinter"], ["PrismaticSeraph", "PrismaticSeraph"],
		["SunPriestess", "SunPriestess"], ["LanternGuide", "LanternGuide"], ["Alchemist", "Alchemist"], ["VeiledWarden", "VeiledWarden"],
		["SquirrelAngel", "SquirrelAngel"], ["Friskers", "Friskers"], ["Boop", "Boop"], ["SysopSeraph", "SysopSeraph"], ["SugarwingSeraph", "SugarwingSeraph"], ["DoomHerald", "DoomHerald"], ["RainbowKeeper", "RainbowKeeper"], ["TheoAngel", "TheoAngel"],
		["Harpist", "Harpist"], ["MoonPriestess", "MoonPriestess"], ["NightGuardian", "NightGuardian"], ["RoadCaptain", "RoadCaptain"], ["DiscoAngel", "DiscoAngel"], ["SnowAngel", "SnowAngel"], ["CadetAngel", "CadetAngel"], ["DjinnAngel", "DjinnAngel"], ["Valkyrie", "Valkyrie"],
		["AngelNovice", "AngelNovice"], ["AngelSentinel", "AngelSentinel"], ["AngelPilgrim", "AngelPilgrim"], ["AngelHerald", "AngelHerald"]],
	"demon": [["Krampus", "Krampus"], ["DeepLure", "DeepLureVesper"], ["MagmaGolem", "MagmaGolem"], ["Gargoyle", "Gargoyle"],
		["FallenPaladin", "FallenPaladin"], ["ImpBandleader", "ImpBandleader"], ["TallSkeletonMinion", "TallSkeletonMinion"],
		["HellReceptionist", "HellReceptionist"], ["InfernalDragon", "InfernalDragon"], ["Hellhound", "Hellhound"],
		["ElementalFire", "ElementalFire"], ["ElementalWater", "ElementalWater"], ["ElementalEarth", "ElementalEarth"],
		["ElementalAir", "ElementalAir"], ["PrismaticFiend", "PrismaticFiend"],
		["ZombieDemon", "ZombieDemon"], ["MummyDemon", "MummyDemon"], ["FrostDemon", "FrostDemon"],
		["VenomDemon", "VenomDemon"], ["LanternGhost", "LanternGhost"], ["BogBrute", "BogBrute"],
		["PlagueDoctor", "PlagueDoctor"], ["FoxfireSwindler", "FoxfireSwindler"], ["SkunkDemon", "SkunkDemon"], ["Jess", "Jess"], ["GloatImp", "GloatImp"], ["BrimstoneSaucier", "BrimstoneSaucier"], ["PanTrickster", "PanTrickster"], ["FerretWitch", "FerretWitch"], ["TheoDemon", "TheoDemon"], ["CadetDemon", "CadetDemon"], ["DjinnDemon", "DjinnDemon"], ["Siren", "Siren"],
		["CamoStoneMan", "CamoStoneMan"], ["CamoStoneWoman", "CamoStoneWoman"], ["CamoWoodMan", "CamoWoodMan"], ["CamoWoodWoman", "CamoWoodWoman"],
		["CamoMossMan", "CamoMossMan"], ["CamoMossWoman", "CamoMossWoman"], ["CamoBrickMan", "CamoBrickMan"], ["CamoBrickWoman", "CamoBrickWoman"],
		["CamoSootMan", "CamoSootMan"], ["CamoSootWoman", "CamoSootWoman"], ["CamoSandMan", "CamoSandMan"], ["CamoSandWoman", "CamoSandWoman"],
		["CamoPlasterMan", "CamoPlasterMan"], ["CamoPlasterWoman", "CamoPlasterWoman"],
		["DemonScamp", "DemonScamp"], ["DemonBrawler", "DemonBrawler"], ["DemonCultist", "DemonCultist"], ["DemonTrickster", "DemonTrickster"],
		["DemonDerpy", "DemonDerpy"]],
}
# The helper bones a swaying piece hangs from ([script, its class]), added to every tall skeleton in this order before
# anything is put on it: a piece's mesh is remapped to its bones' indices once and kept, so they must be the same in
# every body, whoever's pieces it wears. (A new character that adds bones of its own goes on the end of this list.)
const HELPER_BONES := [["res://scripts/tall/knight.gd", "Sway"], ["res://scripts/tall/tall_barbarian.gd", "FurSway"],
	["res://scripts/tall/krampus.gd", "CoatPanels"], ["res://scripts/tall/tall_rogue.gd", "Sway"],
	["res://scripts/tall/tall_skeleton_mage.gd", "RobePanels"], ["res://scripts/tall/tall_skeleton_rogue.gd", "Sway"],
	["res://scripts/tall/hell_receptionist.gd", "Sway"], ["res://scripts/tall/pegasus_knight_head.gd", "ManeSway"],
	["res://scripts/tall/infernal_dragon.gd", "Sway"], ["res://scripts/tall/hellhound.gd", "Sway"],
	["res://scripts/tall/elemental_air.gd", "Sway"], ["res://scripts/tall/prismatic_fiend.gd", "Sway"],
	["res://scripts/tall/mummy_demon.gd", "Sway"], ["res://scripts/tall/venom_demon.gd", "Sway"],
	["res://scripts/tall/squirrel_angel.gd", "Sway"], ["res://scripts/tall/vixen.gd", "Sway"],
	["res://scripts/tall/skunk_demon.gd", "Sway"], ["res://scripts/tall/jess.gd", "Sway"], ["res://scripts/tall/demon_tail.gd", "Sway"]]
const BODY_SLOTS := ["head", "upper", "lower"]
const DIR := "res://assets/kaykit_characters/"
const SOURCES := {
	"Knight": "adventurers/Knight", "Barbarian": "adventurers/Barbarian", "Mage": "adventurers/Mage",
	"Rogue": "adventurers/Rogue", "Rogue_Hooded": "adventurers/Rogue_Hooded",
	"Skeleton_Warrior": "skeletons/Skeleton_Warrior", "Skeleton_Mage": "skeletons/Skeleton_Mage",
	"Skeleton_Rogue": "skeletons/Skeleton_Rogue", "Skeleton_Minion": "skeletons/Skeleton_Minion",
}
# (the KayKit originals were in the Wardrobe as "(classic)" from Dec 6, when they were rebuilt on the tall body, which
# took their plain names. Ted, Dec 7: "get rid of all the old, short-squat models", so the Wardrobe no longer lists
# them (LIST_CLASSICS) and an outfit wearing them comes back as the team's default. Only the owner-only set keeps its
# classic version, hers to pick. The KayKit parts stay in the game: that set and the tools still build on them.)
const NICE := {"Knight": "Knight (classic)", "Barbarian": "Barbarian (classic)", "Mage": "Mage (classic)",
	"Rogue": "Rogue (classic)", "Rogue_Hooded": "Hooded Rogue (classic)", "Skeleton_Warrior": "Skeleton Warrior (classic)",
	"Skeleton_Mage": "Skeleton Mage (classic)", "Skeleton_Rogue": "Skeleton Rogue (classic)",
	"Skeleton_Minion": "Skeleton Minion (classic)"}
# The team's default outfit: one of Ted's keepers, whole, its own crown too (Dec 8; the KayKit one if that script isn't
# there). Anything saved or received that wears an unlisted piece comes back as this.
const DEFAULT_TALL := {"angel": "TallKnightAmari", "demon": "Krampus"}
const LIST_CLASSICS := false
const MODEL_HEIGHT := 2.35         # the KayKit characters' height, head included (their units)
# The tall bodies are drawn this much bigger than the 1.7 m everyone is built to (Ted, Dec 6 night: "the models are
# slightly too small now, angel and demon - they just look small moving through all the structures... a tad"). A
# true-proportioned 1.7 m figure reads smaller next to doors and walls than a chibi of the same height. Looks only:
# the body you bump into (Bodies.make_shape) is unchanged, so every door, window and crawl-space fits as before.
const TALL_SIZE := 1.08

const CROWNS := {
	"angel": [["halo", "Golden"], ["halo_double", "Double"], ["halo_star", "Starry"], ["halo_thorn", "Thorny"],
			["none", "No Halo"]],
	"demon": [["horns", "Devil"], ["horns_ram", "Ram"], ["horns_goat", "Goat"], ["horns_nubs", "Little Nubs"],
			["horns_twist", "Corkscrew"], ["horns_four", "Four Horns"], ["horns_title", "Title"],
			["horns_lava_ram", "Lava Ram"]],
}
# Each team has its own wardrobe (Ted, Nov 20): angels dress from the adventurers, demons from the
# skeletons, with matching themes across the two (Knight / Skeleton Warrior, Mage / Skeleton Mage,
# Rogue / Skeleton Rogue, Barbarian / Skeleton Minion). Skin colours are split the same way.
const TEAM_CHARS := {
	"angel": ["Knight", "Barbarian", "Mage", "Rogue", "Rogue_Hooded"],
	"demon": ["Skeleton_Warrior", "Skeleton_Mage", "Skeleton_Rogue", "Skeleton_Minion"],
}
# [id, label, skin colour, hair colour]. Hair (Ted, Nov 26: it took the skin colour, so you couldn't see it):
# "" keeps the character's own painted hair; the others get a colour that stands out against that skin.
const SKINS := [
	["natural", "As Drawn", "", ""], ["pale", "Fair", "#f2dcc8", ""], ["tan", "Tan", "#c98e62", ""],
	["brown", "Brown", "#8a5a3c", "#2b1a10"], ["dark", "Dark", "#5a3a28", "#141010"],
	["ghost", "Ghostly White", "#e9eef7", "#8fa2c4"], ["gold", "Golden", "#e6b84a", "#6b3410"],
	["hellred", "Hell Red", "#b8281e", ""], ["ash", "Ash Gray", "#6c6a70", ""], ["zombie", "Goblin", "#7fa35a", ""],
	["ocean", "Ocean Blue", "#4a7fc2", "#eef5ff"], ["violet", "Violet", "#8a55c0", ""], ["coal", "Charred", "#2a2426", ""],
	["sulfur", "Sulfur", "#c9b33a", ""], ["blood", "Blood", "#6e0f12", ""], ["rose", "Rose", "#e7a5a0", ""],
	# Dec 9 (Ted: "Way too many similar skin-colors for angels. Let's include skin tones, but not so many. It would be fun
	# to have a few more color options"): two more tones taken from Rowan and Amari, three more fun colours
	["peach", "Peach", "#e8bf9f", ""], ["bronze", "Bronze", "#a37c63", ""], ["sky", "Sky Blue", "#9cc6ef", ""],
	["lavender", "Lavender", "#b49ae0", ""], ["seafoam", "Seafoam", "#86cfb4", ""],
	# Dec 11 (Ted): Jess's first skin, kept for demons as what a demon calls human flesh (for one passing as an angel),
	# and a lighter purple for the demons, magenta
	["meatsuit", "Meatsuit", "#e7a796", ""], ["magenta", "Magenta", "#d24fb4", ""],
	# Dec 15 (Ted: a "cycling rainbow" skin, "the same color and shifts all at once ... one fading into the next", on any
	# skin; a demon skin "that glows"): skins that move, built in SkinCycle.KEY and set moving by SkinCycle.dress
	["rainbow", "Rainbow", "#faf7fb", ""], ["ember", "Ember Glow", "#faf7fb", ""],   # (#faf7fb: SkinCycle.KEY)
]
# The KayKit textures are a palette of 8 x 4 swatches; on the adventurers' heads the hair is swatch (1, 0).
const SWATCHES := Vector2(8, 4)
const HAIR_SWATCH := Vector2(1, 0)
const TEAM_SKINS := {
	"angel": ["natural", "pale", "peach", "tan", "bronze", "brown", "dark", "ghost", "gold", "rose", "ocean", "sky", "lavender", "seafoam",
			"rainbow"],
	# (Dec 15, Ted's note 5: fewer reds, the angels' Fair -> Dark flesh tones, Ghostly white, one that glows; the outfit
	# colours left after SKIN_TWINS are all CIEDE2000 >= SkinCycle.CARD_GAP apart from every card, tests/test_wardrobe.gd)
	"demon": ["natural", "pale", "peach", "tan", "bronze", "brown", "dark", "meatsuit", "ghost", "hellred", "blood", "ember",
			"ash", "coal", "zombie", "violet", "magenta", "sulfur", "rainbow"],
}
const TRAILS := {
	# angels: which blessing they throw (blessings.gd: same damage, different look)
	"angel": [["holy_light", "Holy Light", "#ffe566"], ["blessed_water", "Blessed Water", "#73bfff"], ["halo_ring", "Ring Toss", "#ffcc33"],
		["feather", "Feather", "#f2f2ff"], ["choir", "Choir Note", "#d9a6ff"], ["stained_glass", "Stained-glass", "#f27399"],
		["storm_bolt", "Storm Charge", "#8cccff"], ["holy_fire", "Phoenix Fire", "#ffb840"],
		["prismatic", "Prismatic Light", "#ff9be6"],
		["unicorn_horn", "Maiden's Horn", "#f7d6f0"], ["lantern", "Guiding Light", "#ffcf7a"], ["warden_orb", "Holy Ward", "#3f86ff"],
		["potion", "Alchemist's Potion", "#a86bff"], ["acorn", "Squirrel's Next Meal", "#ff8a1f"], ["herald_dagger", "Herald's Banishment", "#8c7dff"],
		["rainbow_bubble", "Dancing Rainbows", "#7af0c8"], ["rolling_pin", "Sugarwing's Staff", "#d9a066"],
		["harp_note", "Harpist's Strings", "#ffd76a"], ["moon_crescent", "Crescent Moon", "#b9c8ff"], ["coffee_cup", "Coffee Cup", "#e0453a"], ["chrome_wheel", "Road Rage", "#c4ccd6"], ["mirror_ball", "Disco Destroyer", "#ff7ae0"], ["snowball", "Snowball", "#a9e2ff"],
		["circuit_block", "Circuit Splash", "#ff3324"],
		["synth_wave", "Oddy's Orb", "#ffae42"],
		["arc_spark", "Arc Spark", "#ffd9a0"], ["singing_bolt", "Singing Bolt", "#9fd4ff"]],
	"demon": [["fire", "Hellfire", "#ff6a1a"], ["blue", "Blue", "#4aa8ff"], ["green", "Green", "#5aff5a"], ["purple", "Purple", "#c060ff"],
		["crimson", "Crimson", "#e8203a"], ["gold", "Gold", "#ffc21a"], ["white_hot", "White-hot", "#fff3dc"], ["pink", "Pink", "#ff4fb8"],
		["smoke", "Black Smoke", "#3a3038"],
		["magma", "Magma", "#ff8c1a"], ["abyss_glow", "Abyssal Glow", "#2fe0d8"], ["prismatic_flame", "Prismatic Fire", "#d050ff"],
		# (Dec 11, Ted: more flames, with effects, shared by type rather than one per outfit; Effects.FLAME_LOOKS)
		["coin_toss", "Coin Toss", "#f2c230"], ["bubble_spray", "Bubbles & Spray", "#5ab8ff"], ["swamp_gas", "Swamp Gas", "#7fb03a"],
		["frostfire", "Frostfire", "#bfeaff"], ["venom_flame", "Venom", "#a8e01c"], ["ghostfire", "Ghostfire", "#a8ffe8"],
		["chroma_cycle", "Chroma Cycle", "#ff60c0"], ["aurora_flame", "Aurora", "#40f0a0"],
		# (Dec 16, Ted: the Infernal Dragon "will need to have a Flame color/effect added", so his full set has an aura)
		["dragonfire", "Dragonfire", "#d23a1e"],
		# (Dec 25, Ted: The Griefer's own flame, purple and green. Its name is written here and nowhere else.)
		["griefer_flame", "Sour Grapes", "#8a3df0"],
		# (Dec 26: the Oddest Cadet's, magenta to orange, its tongues clipped flat like an overdriven wave)
		["overdrive_flame", "Overdrive", "#ff3d9a"],
		# (Dec 31: the Cursed Djinn's and the Siren's)
		["curse_smoke", "Cursed Smoke", "#4a5cff"], ["siren_song", "Siren Song", "#3fb4ff"]],
}

static var _sources := {}          # name -> an instance of that character, kept to copy parts from
static var _skin_ref := {}         # texture path -> its skin colour
static var _skin_cell := {}        # texture path -> the palette swatch the skin is painted in


static func default_outfit(role: String) -> Dictionary:
	var d := classic_outfit(role)
	var t: String = DEFAULT_TALL[role]
	if is_tall(t):
		for s in ["head", "upper", "lower"]:
			d[s] = t
		if str(tall_info(t)[2]) != "":
			d["crown"] = tall_info(t)[2]
	return d


# The old KayKit default (what a body falls back to when a KayKit piece is picked next to a tall body).
static func classic_outfit(role: String) -> Dictionary:
	if role == "angel":
		return {"crown": "halo", "head": "Knight", "upper": "Knight", "lower": "Knight", "skin": "natural", "trail": "holy_light"}
	# (bone-white skull by default: Ted, Nov 21, couldn't see a head when it was red on red)
	return {"crown": "horns", "head": "Skeleton_Warrior", "upper": "Skeleton_Warrior", "lower": "Skeleton_Warrior", "skin": "natural", "trail": "fire"}


# Outfits whose matching set wears no crown at all (Ted, Dec 9: the Veiled Warden "with just the hood (no halo). I
# suppose some folks could want to play sans halo so the option of no halo might be good anyway": "none" in CROWNS).
const BARE_CROWN := ["VeiledWarden"]
# Outfits whose matching set wears another character's crown (Ted, Dec 11: the Angler's lure "I don't think anything
# uses it by default, but Vesper should use it").
const SET_CROWNS := {"DeepLureVesper": "anglers_lure", "TreetopperDerpy": "tree_star",
	"LightkeeperSolenne": "lighthouse_halo",   # (Ted, Dec 17: Solenne wears the Lighthouse Keeper's halo)
	"CamoStoneMan": "horns_camo", "CamoStoneWoman": "horns_camo", "CamoWoodMan": "horns_camo", "CamoWoodWoman": "horns_camo",
	"CamoMossMan": "horns_camo", "CamoMossWoman": "horns_camo", "CamoBrickMan": "horns_camo", "CamoBrickWoman": "horns_camo",
	"CamoSootMan": "horns_camo", "CamoSootWoman": "horns_camo", "CamoSandMan": "horns_camo", "CamoSandWoman": "horns_camo",
	"CamoPlasterMan": "horns_camo", "CamoPlasterWoman": "horns_camo"}
# Crowns drawn by the head they sit on when it is one of their own set's (SET_CROWNS): the camouflage demons share one
# crown, made of whatever that demon is made of. On any other head they are their owner's.
const HEAD_CROWNS := ["horns_camo"]


# An outfit about to be built: a crown its head draws itself (HEAD_CROWNS) named "<crown>:<head>", for _crown_owner. Only
# for building; never saved, sent or listed.
static func head_crown(o: Dictionary) -> Dictionary:
	var head := str(o["head"]).get_slice(":", 0)
	if not str(o["crown"]) in HEAD_CROWNS or not is_tall(head) or set_crown(head) != str(o["crown"]):
		return o
	var out := o.duplicate()
	out["crown"] = "%s:%s" % [o["crown"], head]
	return out


# Outfits whose matching set wears a skin of its own ("<head>": skin id). (Dec 15 the Rainbow Keeper's set wore "rainbow";
# Dec 16, Ted: "move this awesome transitioning color to the general colors for now, and maybe apply it to a specific
# angel in the future": she wears her own even tan now, and the rainbow stays a card for everyone.)
const SET_SKINS := {}


# The crown a character's matching set wears: its own, "none" for the bare ones, else "" (keep the team's).
static func set_crown(t: String) -> String:
	if t in BARE_CROWN:
		return "none"
	if SET_CROWNS.has(t):
		return SET_CROWNS[t]
	return str(tall_info(t)[2]) if is_tall(t) else ""


# Matching sets: every listed outfit, whole (the heads listed on their own, like the Angel-Mage's, have none).
static func matching_sets(role: String) -> Array:
	var out := []
	var d := classic_outfit(role)
	# (the tall characters first: they are the team's own now, the classics after them)
	for t in listed_pieces(role).map(func(e): return e[2]):
		var o := d.duplicate()
		o["head"] = t
		o["upper"] = t
		o["lower"] = t
		if set_crown(t) != "":
			o["crown"] = set_crown(t)
		if own_trail(t, role) != "":
			o["trail"] = own_trail(t, role)
		if SET_SKINS.has(t):
			o["skin"] = SET_SKINS[t]
		out.append([head_label(t, role), o])
	for c in (TEAM_CHARS[role] if LIST_CLASSICS else []):
		if c == "Rogue_Hooded":
			continue
		var o := d.duplicate()
		o["head"] = c
		o["upper"] = c
		o["lower"] = c
		out.append([NICE[c], o])
	if role == "angel" and LIST_CLASSICS:
		var hooded := d.duplicate()
		hooded["head"] = "Rogue_Hooded"
		hooded["upper"] = "Rogue"
		hooded["lower"] = "Rogue"
		out.append([NICE["Rogue_Hooded"], hooded])
	return out + SaraSet.matching_sets(role)


# ---------------- the tall characters ----------------

# (a tall body whose script isn't there yet counts as nothing: one still being built never breaks a build)
static func is_tall(c: String) -> bool:
	var n := c.get_slice(":", 0)
	if not TALL.has(n):
		return false
	if not _checked:
		check_tall()
	return _sound.get(n, false)


static var _sound := {}   # tall name -> its script is there and is a character
static var _infos := {}   # tall name -> [ROLE, LABEL, CROWN, CROWN_LABEL, natural skin] (tall_info)
static var _checked := false
const INDEX_PATH := "res://scripts/tall_index.gd"


# Which tall characters are there, and what the Wardrobe needs to know of each, all at once (on the main thread, before
# anything is built in the background: after this the tables are only read). From scripts/tall_index.gd
# (tools/make_tall_index.gd) without loading the 69 scripts (Dec 9: that was 3.5 s of every start-up); one missing from
# it is loaded to check it, as before (one that doesn't load, half-written by an agent, counts as nothing).
static func check_tall() -> void:
	if _checked:
		return
	var index: Dictionary = load(INDEX_PATH).INDEX if ResourceLoader.exists(INDEX_PATH) else {}
	var sound := {}
	var infos := {}
	for n in TALL:
		if not ResourceLoader.exists(TALL[n]):
			sound[n] = false
		elif index.has(n):
			sound[n] = true
			infos[n] = index[n]
		else:
			var s = load(TALL[n])
			sound[n] = s is GDScript and (s as GDScript).get_script_constant_map().has("ROLE")
			if sound[n]:
				var cm: Dictionary = (s as GDScript).get_script_constant_map()
				infos[n] = [str(cm["ROLE"]), str(cm.get("LABEL", n)), str(cm.get("CROWN", "")), str(cm.get("CROWN_LABEL", "")),
						_natural_skin(s)]
	_sound = sound
	_infos = infos
	_checked = true


# [ROLE, LABEL, CROWN, CROWN_LABEL, natural skin colour or ""] of a tall character that is there.
static func tall_info(c: String) -> Array:
	if not _checked:
		check_tall()
	return _infos.get(c.get_slice(":", 0), ["", c, "", "", ""])


static func tall_script(c: String):
	return load(TALL[c.get_slice(":", 0)])


# Every tall body of a team that is there, listed or not.
static func _tall_all(role: String) -> Array:
	return TALL.keys().filter(func(t): return is_tall(t) and tall_info(t)[0] == role)


# The heads the Wardrobe lists (LISTED_HEADS, those that are there; the Sara set's are SaraSet's to list).
static func tall_names(role: String) -> Array:
	return _listed(LISTED_HEADS, role).map(func(e): return e[0])


# A table's entries (LISTED_HEADS, LISTED_BODIES) whose scripts are there and are this team's (its own list first);
# `n` how many of an entry's first columns name a script.
static func _listed(table: Dictionary, role: String, n := 1) -> Array:
	var other := "demon" if role == "angel" else "angel"
	var out := []
	for e in table[role] + table[other]:
		var ok := true
		for i in n:
			ok = ok and is_tall(str(e[i])) and tall_info(str(e[i]))[0] == role
		if ok:
			out.append(e)
	return out


# A listed head's name in the Wardrobe (its script's LABEL if it isn't listed, or listed without one).
static func head_label(t: String, role: String) -> String:
	for e in LISTED_HEADS[role] + LISTED_HEADS["demon" if role == "angel" else "angel"]:
		if e[0] == t and e[1] != "":
			return e[1]
	return str(tall_info(t)[1]) if is_tall(t) else t


# The upper and lower pieces the Wardrobe lists: [piece, label, the head whose outfit it is].
static func listed_pieces(role: String) -> Array:
	return _listed(LISTED_BODIES, role, 2).map(func(e): return [e[0], head_label(e[1], role), e[1]])


# An upper or lower value as it may be worn: itself if listed (a piece, or a listed head standing for its first's piece,
# as the matching sets wear them), the listed piece it is drawn from (a dropped variant's), or "" if none is listed.
static func _listed_piece(v: String, role: String) -> String:
	if is_basic(v):
		return v if tall_info(v)[0] == role else ""
	var pieces: Array = listed_pieces(role).map(func(e): return e[0])
	if v in pieces or (v in tall_names(role) and body_piece(v) in pieces):
		return v
	return body_piece(v) if body_piece(v) in pieces else ""


# The head a listed upper or lower piece comes with when it is picked for another body (the piece itself if it isn't
# listed: the Sara set's, its own).
static func _owner_head(piece: String, role: String) -> String:
	for e in listed_pieces(role):
		if e[0] == body_piece(piece):
			return e[2]
	return piece


# Crowns no skin wears any more, kept in the Wardrobe: [id, label, script with crown(hull)] (Dec 13: DJ Sqrltail_ took
# the equalizer halo; his acorn halo stays for everyone).
const MORE_CROWNS := {
	"angel": [
		["acorn_halo", "Acorn Circlet", "res://scripts/tall/squirrel_angel_acorn.gd"],
		["halo_doughnut", "Frosted Donut", "res://scripts/tall/crowns/halo_doughnut.gd"],
		["halo_koi", "Koi Pond", "res://scripts/tall/crowns/halo_koi.gd"],
		["halo_honeycomb", "Honeycomb", "res://scripts/tall/crowns/halo_honeycomb.gd"],
		["halo_fern", "Ferns and Fireflies", "res://scripts/tall/crowns/halo_fern.gd"],
		["halo_peacock", "Peacock", "res://scripts/tall/crowns/halo_peacock.gd"],
		["halo_armillary", "Armillary Sphere", "res://scripts/tall/crowns/halo_armillary.gd"],
		["halo_chandelier", "Chandelier", "res://scripts/tall/crowns/halo_chandelier.gd"],
		["halo_keys", "Keyring of Heaven", "res://scripts/tall/crowns/halo_keys.gd"],
		["halo_aurora", "Northern Lights", "res://scripts/tall/crowns/halo_aurora.gd"],
		["halo_eyes", "Wheel of Eyes", "res://scripts/tall/crowns/halo_eyes.gd"],
		["halo_feather", "Feather Ring", "res://scripts/tall/crowns/halo_feather.gd"],
		["halo_lotus", "Lotus", "res://scripts/tall/crowns/halo_lotus.gd"],
		["halo_clockwork", "Clockwork", "res://scripts/tall/crowns/halo_clockwork.gd"],
		["halo_kintsugi", "Mended Porcelain", "res://scripts/tall/crowns/halo_kintsugi.gd"],
		["halo_geode", "Geode", "res://scripts/tall/crowns/halo_geode.gd"],
		["halo_butterfly", "Butterflies", "res://scripts/tall/crowns/halo_butterfly.gd"],
		["halo_cloud", "Silver-lining Cloud", "res://scripts/tall/crowns/halo_cloud.gd"],
		["halo_icon", "Gold Icon Disc", "res://scripts/tall/crowns/halo_icon.gd"],
		["halo_starmap", "Constellation", "res://scripts/tall/crowns/halo_starmap.gd"],
		["halo_comet", "Comet", "res://scripts/tall/crowns/halo_comet.gd"],
		["halo_neon", "Neon Sign", "res://scripts/tall/crowns/halo_neon.gd"],
		["halo_shattered", "Shattered", "res://scripts/tall/crowns/halo_shattered.gd"],
		["halo_cranes", "Paper Cranes", "res://scripts/tall/crowns/halo_cranes.gd"],
		["halo_scroll", "Scroll", "res://scripts/tall/crowns/halo_scroll.gd"],
		["halo_seashell", "Seashells and Pearls", "res://scripts/tall/crowns/halo_seashell.gd"],
		["halo_filigree", "Sapphire Filigree", "res://scripts/tall/crowns/halo_filigree.gd"],
		["halo_jade", "Carved Jade", "res://scripts/tall/crowns/halo_jade.gd"],
		["halo_clover", "Lucky Clover", "res://scripts/tall/crowns/halo_clover.gd"],
	],
	"demon": [
		["horns_kudu", "Gilded Kudu", "res://scripts/tall/crowns/horns_kudu.gd"],
		["horns_hands", "Bone Hands", "res://scripts/tall/crowns/horns_hands.gd"],
		["horns_crow", "Dead Tree and Crow", "res://scripts/tall/crowns/horns_crow.gd"],
		["horns_candle", "Black Candles", "res://scripts/tall/crowns/horns_candle.gd"],
		["horns_spire", "Dark Spires", "res://scripts/tall/crowns/horns_spire.gd"],
		["horns_scorpion", "Scorpion Tails", "res://scripts/tall/crowns/horns_scorpion.gd"],
		["horns_serpent", "Twin Serpents", "res://scripts/tall/crowns/horns_serpent.gd"],
		["horns_croissant", "Croissants", "res://scripts/tall/crowns/horns_croissant.gd"],
		["horns_beetle", "Stag Beetle", "res://scripts/tall/crowns/horns_beetle.gd"],
		["horns_rhino", "Rhino", "res://scripts/tall/crowns/horns_rhino.gd"],
		["horns_longhorn", "Longhorns", "res://scripts/tall/crowns/horns_longhorn.gd"],
		["horns_ibex", "Great Ibex", "res://scripts/tall/crowns/horns_ibex.gd"],
		["horns_snapped", "Snapped and Capped", "res://scripts/tall/crowns/horns_snapped.gd"],
		["horns_chili", "Chili Peppers", "res://scripts/tall/crowns/horns_chili.gd"],
		["horns_blade", "Hot Blades", "res://scripts/tall/crowns/horns_blade.gd"],
		["horns_chained", "Chained", "res://scripts/tall/crowns/horns_chained.gd"],
		["horns_smokestack", "Smokestacks", "res://scripts/tall/crowns/horns_smokestack.gd"],
		["horns_moose", "Burnt Moose", "res://scripts/tall/crowns/horns_moose.gd"],
		["horns_ruby", "Blood Rubies", "res://scripts/tall/crowns/horns_ruby.gd"],
		["horns_briar", "Black Rose Briar", "res://scripts/tall/crowns/horns_briar.gd"],
		["horns_tentacle", "Tentacles", "res://scripts/tall/crowns/horns_tentacle.gd"],
		["horns_spine", "Backbone", "res://scripts/tall/crowns/horns_spine.gd"],
		["horns_batwing", "Bat Wings", "res://scripts/tall/crowns/horns_batwing.gd"],
		["horns_king", "King's Crown", "res://scripts/tall/crowns/horns_king.gd"],
	],
}


# The crowns the tall characters bring: [id, label, script] (`every`: the Sara set's too, for building).
static func tall_crowns(role: String, every := false) -> Array:
	var out := []
	for t in _crown_owners(role, every):
		out.append([tall_info(t)[2], tall_info(t)[3], tall_script(t)])
	for e in MORE_CROWNS.get(role, []):
		out.append([e[0], e[1], load(e[2])])
	return out


# The tall characters that bring a crown, in tall_crowns' order (nothing loaded: the Wardrobe's list is made from these).
static func _crown_owners(role: String, every := false) -> Array:
	return (_tall_all(role) if every else tall_names(role)).filter(func(t): return str(tall_info(t)[2]) != "")


# Which body a piece is made for: "classic" (every KayKit piece fits every other), a tall figure (TALL_FIGURE), or a
# tall character's own name (a body of its own).
static func body_kind(piece: String) -> String:
	var n := piece.get_slice(":", 0)
	if not is_tall(n):
		return "classic"
	return TALL_FIGURE.get(n, n)


# A basic top or bottom (BASICS: no set of its own, cut for whatever body it is put on)?
static func is_basic(piece: String) -> bool:
	return TALL_FIGURE.get(piece.get_slice(":", 0), "") == ANY_BODY


# The basics of a team that are there, for a slot ("upper" / "lower").
static func basics(slot: String, role: String) -> Array:
	return BASICS[role].filter(func(e): return e[1] == slot and is_tall(e[0])).map(func(e): return e[0])


# The bodies a piece made for `kind` can be on, its own first: a basic top or bottom on any it is cut for, a starter's piece on its own,
# a man's and a woman's, a skull on the bones' own and a man's (v0.15, Dec 17: the owner-only set's note, Ted's yes; one way
# across: a man's head on the bones' body took the bones' colour and looked wrong).
static func bodies_for(kind: String, head := false) -> Array:
	if kind == ANY_BODY:
		return CUT_BODIES
	if kind in STARTER_BODIES:
		return [kind, "man", "woman"]
	if kind == "skeleton" and head:
		return ["skeleton", "man"]
	return [kind]


# The one body all of an outfit's pieces can be on (its head's own, if they can), or "".
static func body_of(o: Dictionary) -> String:
	var upper := bodies_for(body_kind(str(o.get("upper", ""))))
	var lower := bodies_for(body_kind(str(o.get("lower", ""))))
	for b in bodies_for(body_kind(str(o["head"])), true):
		if b in upper and b in lower:
			return b
	return ""


# Do an upper or lower made for `piece_kind` and pieces made for `kind` go together?
static func piece_fits(piece_kind: String, kind: String) -> bool:
	return bodies_for(piece_kind).any(func(b): return b in bodies_for(kind))


# The body an outfit is really on.
static func worn_body(o: Dictionary) -> String:
	var b := body_of(o)
	if b != "":
		return b
	var kind := body_kind(str(o["head"]))   # (pieces that don't go together, on their way to one body: _fit_body)
	return "man" if kind == "skeleton" and ["upper", "lower"].any(func(s): return body_kind(str(o.get(s, ""))) in ["man", ANY_BODY]) else kind


# May a head made for body `head_kind` sit on pieces made for `kind`?
static func head_fits(head_kind: String, kind: String) -> bool:
	return bodies_for(head_kind, true).any(func(b): return b in bodies_for(kind))


static func body_label(kind: String) -> String:
	if BODY_LABELS.has(kind):
		return BODY_LABELS[kind]
	return "%s's own body" % (head_label(kind, tall_info(kind)[0]) if is_tall(kind) else kind)


# An upper or lower piece as the Wardrobe lists it (a character's bare or hooded variant wears the same ones).
static func body_piece(piece: String) -> String:
	return TALL_VARIANT.get(piece, piece)


# An outfit after one slot is set to `value`. A piece for the body you have changes only that piece (Ted, Dec 7);
# one for another body is a full outfit swap (Ted, Dec 8: the Wardrobe marks it so): a head brings that body's own
# upper and lower, an upper or lower piece the head of the outfit it is listed under and that outfit's other piece.
static func with_body(outfit: Dictionary, slot: String, value: String, role: String) -> Dictionary:
	var o := outfit.duplicate()
	o[slot] = value
	if not slot in BODY_SLOTS:
		return _lock_trail(o, role)
	var was := _whole_of(outfit)
	o = _fit_body(o, slot, role)
	var now := _whole_of(o)
	if now != "" and now != was and own_trail(now, role) != "":
		o["trail"] = own_trail(now, role)   # (Ted, Dec 9: putting on the Prismatic Seraph brings her blessing)
	# (Ted, Dec 11: in Jess's set, a click on Karen's head changed the skin too. "natural" is the head's own colour and
	# the Skin tab lights that head's card, so it reads as the colour you chose: a new head keeps it, as that card.
	# Only a matching set or the shrine's looks put "natural" back on, by design.)
	if str(o.get("skin", "")) == "natural" and body_piece(str(o["head"])) != body_piece(str(outfit.get("head", ""))):
		var keep := natural_card(str(outfit.get("head", "")), role)
		if keep != "":
			o["skin"] = keep
	return _lock_trail(o, role)


# The Skin card "natural" lights while `head` is worn (its own colour's card, the plain card it folds into, or the
# listed outfit card of that colour); "" for a head with no colour of its own (skulls, stone).
static func natural_card(head: String, role: String) -> String:
	var hex := natural_skin_of(head).to_lower()
	if hex == "":
		return ""
	var c := skin_card(OWN_SKIN + head)
	if options("skin", role).any(func(s): return s[0] == c):
		return c
	for s in outfit_skins(role):
		if s[2] == hex:
			return s[0]
	return ""


# Blessings an outfit is never without (Ted, Dec 11: the Veiled Warden always throws his orb). While his head or robes
# are worn the Blessing is his (the Wardrobe locks its card); any other angel may still pick it.
const LOCKED_TRAILS := {"VeiledWarden": "warden_orb"}


static func locked_trail(o: Dictionary, role: String) -> String:
	for s in ["head", "upper"]:
		var t: String = LOCKED_TRAILS.get(body_piece(str(o.get(s, ""))), "")
		if t != "" and TRAILS.get(role, []).any(func(e): return e[0] == t):
			return t
	return ""


static func _lock_trail(o: Dictionary, role: String) -> Dictionary:
	var t := locked_trail(o, role)
	if t != "":
		o["trail"] = t
	return o


# The blessings and flames made for one outfit (Ted, Dec 9: "When I select, for example, the prismatic angel, it should
# automatically change to the prismatic blessing"). Its matching set and any change that leaves you wearing that whole
# outfit (head, upper and lower its own) put it on; a single piece doesn't. Anything can still be picked after.
const OWN_TRAILS := {"GlassSaint": "stained_glass", "StormSeraph": "storm_bolt", "RisingPhoenix": "holy_fire",
	"PegasusKnight": "unicorn_horn", "LanternGuide": "lantern", "VeiledWarden": "warden_orb", "Alchemist": "potion", "SquirrelAngel": "acorn",
	"DoomHerald": "herald_dagger", "RainbowKeeper": "rainbow_bubble", "SugarwingSeraph": "rolling_pin",
	"Harpist": "harp_note", "MoonPriestess": "moon_crescent", "NightGuardian": "coffee_cup", "RoadCaptain": "chrome_wheel", "DiscoAngel": "mirror_ball", "SnowAngel": "snowball",
	"TheoAngel": "circuit_block", "CadetAngel": "synth_wave", "DjinnAngel": "arc_spark", "Valkyrie": "singing_bolt",
	"PrismaticSeraph": "prismatic", "MagmaGolem": "magma", "DeepLure": "abyss_glow", "PrismaticFiend": "prismatic_flame",
	"FoxfireSwindler": "coin_toss", "ElementalWater": "bubble_spray", "BogBrute": "swamp_gas", "SkunkDemon": "swamp_gas",
	"FrostDemon": "frostfire", "VenomDemon": "venom_flame", "LanternGhost": "ghostfire", "TheoDemon": "griefer_flame", "CadetDemon": "overdrive_flame", "DjinnDemon": "curse_smoke", "Siren": "siren_song",
	"InfernalDragon": "dragonfire"}
# What was a character's own before they got a new one: it still completes their set, so nobody who has the whole set loses
# its aura and team bonus to an update, and the set wears it while its owner hasn't got the new one (Dec 25: The Griefer
# burned with the Green flame until he got his own).
const OLD_TRAILS := {"TheoDemon": "green"}


# The blessing or flame of `head`'s own outfit ("" when it has none, or that one isn't in this game yet).
static func own_trail(head: String, role: String) -> String:
	var h := body_piece(head)
	if h == SaraSet.NAME or h == str(SaraSet.TALL_BODY.get(role, "")):
		return str(SaraSet.TRAILS.get(role, ""))   # (the owner-only set's is in no list; only its owner's game ever asks)
	var t: String = OWN_TRAILS.get(h, "")
	return t if t != "" and TRAILS.get(role, []).any(func(e): return e[0] == t) else ""


# The character whose whole outfit this is (head, upper and lower all its own), or "".
static func _whole_of(o: Dictionary) -> String:
	var h := body_piece(str(o.get("head", "")))
	return h if h != "" and body_piece(str(o.get("upper", ""))) == h and body_piece(str(o.get("lower", ""))) == h else ""


# The body slots made to fit the one in `by`: each that is for another body becomes the matching piece of that one's
# body (a tall character's own, or the first listed piece for that body when its own isn't listed: the generic skulls
# wear the Minion's; on the classic body that character where it has the slot, else the team's default).
static func _fit_body(o: Dictionary, by: String, role: String) -> Dictionary:
	var v := str(o[by])
	var kind := body_kind(v)
	var d := classic_outfit(role)
	var c := v.get_slice(":", 0)
	if kind != "classic" and body_of(o) != "":
		return o   # (one body holds all of it)
	if kind == ANY_BODY:   # (a basic: it takes the body of the head worn; no head it can go under: a basic head's)
		if not head_fits(body_kind(str(o["head"])), kind):
			o["head"] = _basic_head(role)
		kind = worn_body(o)
	elif kind == "skeleton" and by == "head":
		kind = worn_body(o)
	if kind != "classic" and by != "head" and not head_fits(body_kind(str(o["head"])), kind):
		var h := _owner_head(c, role)
		o["head"] = h
		if body_piece(h) == body_piece(c):
			o[by] = h   # (the listed outfit's own name in every slot: it stays its matching set)
		c = h
	for s in BODY_SLOTS:
		if s == by or (s == "head" and head_fits(body_kind(str(o[s])), kind)) \
				or (s != "head" and piece_fits(body_kind(str(o[s])), kind)):
			continue
		if kind != "classic":
			o[s] = c if s == "head" or (_piece_ok(s, c, role) and piece_fits(body_kind(c), kind) and not is_basic(c)) else _first_piece(s, kind, role, c)
		else:
			o[s] = c if options(s, role).any(func(opt): return opt[0] == c) else d[s]
	if kind != "classic" and body_of(o) == "":   # (a starter's piece goes with a man's and with a woman's, but those two not with each other)
		for s in BODY_SLOTS:
			if s != by:
				o[s] = c if s == "head" or _piece_ok(s, c, role) else _first_piece(s, body_kind(str(o[by])), role, c)
	return o


# The head a basic top or bottom comes with over a creature's own body (Krampus...): the team's first basic head.
static func _basic_head(role: String) -> String:
	for t in tall_names(role):
		if t in BASIC_HEADS:
			return t
	return DEFAULT_TALL["angel"] if role == "angel" else "DeepLureVesper"


# May this upper or lower value be worn (listed, or the Sara set's, which anyone may wear)?
static func _piece_ok(slot: String, v: String, role: String) -> bool:
	return _listed_piece(v, role) != "" or SaraSet.accepts(slot, v, role)


# The first listed piece for a body (`fallback` if none is).
static func _first_piece(slot: String, kind: String, role: String, fallback: String) -> String:
	if (is_basic(fallback) or fallback in BASIC_HEADS or body_kind(fallback) == "skeleton") and kind in CUT_BODIES and not basics(slot, role).is_empty():
		return basics(slot, role)[0]   # (a basic head or piece, or a skull over a basic, brings basics, not half of someone's armour)
	for e in listed_pieces(role):
		if body_kind(e[0]) == kind:
			return e[0]
	return fallback


# Every choice for a slot: [id, label].
static func options(slot: String, role: String) -> Array:
	match slot:
		"crown":
			return CROWNS[role] + _crown_owners(role).map(func(t): return [tall_info(t)[2], tall_info(t)[3]]) \
					+ MORE_CROWNS.get(role, []).map(func(e): return [e[0], e[1]]) + SaraSet.options(slot, role)
		"skin":   # ("natural" first: the head's own colour; the Wardrobe shows it as that head's card)
			return TEAM_SKINS[role].map(func(id): return [id, SKINS.filter(func(s): return s[0] == id)[0][1]]) \
					+ outfit_skins(role).map(func(s): return [s[0], s[1]]) + SaraSet.options(slot, role)
		"trail":
			return TRAILS[role].map(func(s): return [s[0], s[1]]) + SaraSet.options(slot, role)
	var out := []
	if slot == "head":
		for t in tall_names(role):
			out.append([t, head_label(t, role)])
	else:
		for e in listed_pieces(role):
			out.append([e[0], e[1]])
		for b in basics(slot, role):
			out.append([b, str(tall_info(b)[1])])
	for c in (TEAM_CHARS[role] if LIST_CLASSICS else []):
		if slot != "head" and c == "Rogue_Hooded":
			continue
		out.append([c, NICE[c]])
		if slot == "head" and not _hat(c).is_empty():
			out.append([c + ":bare", NICE[c].replace(")", ", no hat)")])
		if slot == "upper" and not _cape(c).is_empty():
			out.append([c + ":bare", NICE[c].replace(")", ", no cape)")])
	return out + SaraSet.options(slot, role)


# The skin colours of the listed outfits that have one of their own (Ted, Dec 8: the Skin tab should show "not just the
# colors we already had... but also the colors specific to each outfit, listed by outfit name"): [id, label, hex], one
# per distinct colour, in Wardrobe order. The id is "own:" + the head it is drawn from; any player may wear it, on any body.
const OWN_SKIN := "own:"
# Outfit colours left off the Skin tab because another card is the same colour to the eye (Ted, Dec 8: "Hide those 8",
# after a CIEDE2000 check found them under about 2.5 from the card named here). A saved or sent one becomes that card.
const SKIN_TWINS := {
	"own:TallMage": "pale", "own:Lightkeeper": "pale", "own:PegasusKnight": "pale", "own:ChoirCherub": "pale",
	"own:RisingPhoenix": "pale", "own:TallMageLiora": "peach", "own:TallKnightBare": "peach", "own:TallRogueHooded": "peach",
	# Dec 9 (Ted: "Way too many similar skin-colors for angels"): every angel outfit's own tone goes to the nearest of the
	# six plain tones (CIEDE2000 under 6.5 each), so the angels' Skin tab is six tones and seven fun colours
	"own:TallKnightAmari": "bronze", "own:TallBarbarianRowan": "peach", "own:Treetopper": "pale", "own:TreetopperDerpy": "pale",
	"own:LightkeeperSolenne": "pale", "own:StormSeraph": "pale", "own:GlassSaint": "pale", "own:PearlyBouncer": "bronze",
	"own:SeasonSpring": "pale", "own:SeasonSummer": "peach", "own:SeasonAutumn": "pale", "own:SeasonWinter": "pale",
	"own:PrismaticSeraph": "pale", "own:AngelNovice": "pale", "own:AngelSentinel": "tan", "own:AngelPilgrim": "bronze",
	"own:AngelHerald": "brown", "own:TallMageBare": "pale",
	"own:SunPriestess": "pale", "own:LanternGuide": "peach", "own:Alchemist": "peach",
	"own:SquirrelAngel": "tan",
	"own:Friskers": "peach",
	"own:DoomHerald": "peach", "own:RainbowKeeper": "tan",   # (Dec 16: her even tan #d9a47c, between Peach and Tan)
	"own:Boop": "peach",
	"own:SysopSeraph": "peach",
	"own:SugarwingSeraph": "peach", "own:TheoAngel": "peach",
	"own:Harpist": "pale", "own:MoonPriestess": "pale", "own:NightGuardian": "peach", "own:RoadCaptain": "peach", "own:DiscoAngel": "bronze", "own:SnowAngel": "pale",
	"own:DjinnAngel": "bronze", "own:Valkyrie": "pale", "own:DjinnDemon": "own:FrostDemon", "own:Siren": "ghost",   # (Dec 31)
	"own:CadetAngel": "peach", "own:CadetDemon": "hellred",   # (Dec 26: gloved and helmeted, no skin of theirs shows)
	# Dec 15 (Ted: "too many red-skin options for the demons ... trim those down to just a few that actually look
	# different", and drop a dark one or two that are hard to tell apart): each to the nearest kept card by CIEDE2000
	"own:ImpBandleader": "hellred", "own:InfernalDragon": "hellred", "own:FoxfireSwindler": "hellred",
	"own:GloatImp": "hellred", "own:BrimstoneSaucier": "peach", "own:PanTrickster": "hellred", "own:TheoDemon": "own:BasicEmberDemon",
	"own:DemonScamp": "hellred", "own:DemonBrawler": "hellred", "own:DemonDerpy": "blood",
	"own:SkunkDemon": "coal", "own:FerretWitch": "dark", "own:Hellhound": "dark", "own:PrismaticFiend": "own:ElementalAir",
	"own:DeepLureVesper": "brown", "own:Jess": "peach",
	# Dec 22: the camouflage demons' surfaces (colours to wear head to toe, not skins): each to its nearest card
	"own:CamoStoneMan": "own:PlagueDoctor", "own:CamoStoneWoman": "own:PlagueDoctor", "own:CamoWoodMan": "brown", "own:CamoWoodWoman": "brown",
	"own:CamoMossMan": "own:ZombieDemon", "own:CamoMossWoman": "own:ZombieDemon", "own:CamoBrickMan": "hellred", "own:CamoBrickWoman": "hellred",
	"own:CamoSootMan": "coal", "own:CamoSootWoman": "coal", "own:CamoSandMan": "sulfur", "own:CamoSandWoman": "sulfur",
	"own:CamoPlasterMan": "pale", "own:CamoPlasterWoman": "pale",
	# Dec 22: the basics' heads: every angel's to a plain tone, the demons' to the nearest card. Four demon heads bring a
	# colour no card has: the pink one, the smoky one, the sea-green one and the lilac one
	"own:BasicManAngel": "peach", "own:BasicWomanAngel": "peach", "own:BasicGlowAngel": "tan", "own:BasicElderAngel": "pale", "own:BasicBuzzAngel": "pale",
	"own:BasicPonyAngel": "pale", "own:BasicCurlsAngel": "bronze", "own:BasicDustAngel": "peach",
	"own:BasicManDemon": "hellred", "own:BasicBruiserDemon": "hellred", "own:BasicLocsDemon": "blood", "own:BasicBurnDemon": "own:PlagueDoctor",
}


# The card that stands for a skin id (itself unless it is one of the hidden twins).
static func skin_card(skin: String) -> String:
	return SKIN_TWINS.get(skin, skin)


# What such a color is called where the name of the head it is drawn from is no name for one (the Skin tab, vouchers, the Inventory, Steam's
# item list: tools/make_steam_itemdefs.gd). Only the name: the id is still the head's, and the head keeps its own.
const SKIN_NAMES := {
	"own:BasicWomanDemon": "Rosewood", "own:DeepLure": "Deep Ocean", "own:HellReceptionist": "Karen's Complexion",
	"own:ElementalAir": "Storm Cloud", "own:ZombieDemon": "Rotten", "own:FrostDemon": "Frosty", "own:VenomDemon": "Toxic",
	"own:LanternGhost": "Lantern Luster", "own:PlagueDoctor": "Plague", "own:DemonCultist": "Dark Amethyst",
	"own:DemonTrickster": "Scarlet", "own:BasicEmberDemon": "Smolder", "own:BasicWildDemon": "Aqua", "own:BasicPonyDemon": "Lilac",
}


static func outfit_skins(role: String) -> Array:
	var out := []
	var seen := {}
	for t in tall_names(role):
		var hex := natural_skin_of(t).to_lower()
		if hex == "" or seen.has(hex) or SKIN_TWINS.has(OWN_SKIN + t):
			continue
		seen[hex] = true
		out.append([OWN_SKIN + t, SKIN_NAMES.get(OWN_SKIN + t, head_label(t, role)), hex])
	return out


# A head's own skin colour as seen ("" for one with none: skulls, helms, stone).
static func natural_skin_of(head: String) -> String:
	return str(tall_info(head)[4]) if is_tall(head) else ""


# A skin slot's colour as seen: a plain one's (SKINS), an outfit's own ("own:<head>"), a hex as it is (_set_skin), "" for
# "natural" and anything else (the head's own then; the Sara set's is its own pieces' business, and _set_skin's).
static func skin_hex_of(skin: String) -> String:
	if skin.begins_with("#"):
		return skin
	for k in SKINS:
		if k[0] == skin:
			return k[2]
	if skin.begins_with(OWN_SKIN):
		return natural_skin_of(skin.trim_prefix(OWN_SKIN))
	return ""


# The owner-only set's skin on any other head: handed on as its hex, so the whole body (a skeleton's wings too) is that colour. By its
# id nothing below knew it, and the body came out in the head's own colour instead of the one on the card (until Dec 28).
static func _set_skin(outfit: Dictionary, role: String) -> Dictionary:
	if outfit["skin"] != SaraSet.SKIN or SaraSet.accepts("head", outfit["head"], role):
		return outfit
	var c := Color(SaraSet.skin_hex(role))
	if outfit["head"] in load("res://scripts/wardrobe_pieces.gd").SKIN_LIGHT:
		c = c.srgb_to_linear()   # (these show a hex as it is, the others deeper: this skin has one card, so every body is as deep as that)
	var out := outfit.duplicate()
	out["skin"] = "#" + c.to_html(false)
	return out


# Any outfit read from a file or another player is checked against these.
static func clean_outfit(o, role: String) -> Dictionary:
	var d := default_outfit(role)
	if typeof(o) != TYPE_DICTIONARY:
		return d
	var out := {}
	for slot in d:
		var v = o.get(slot)
		if slot == "skin" and typeof(v) == TYPE_STRING:
			v = skin_card(v)   # (a hidden twin colour: the card that looks the same)
		var ok := false
		if typeof(v) == TYPE_STRING:   # (anything else from a file or another player: the default)
			if slot in ["upper", "lower"] and _listed_piece(v, role) != "":
				v = _listed_piece(v, role)   # (a listed head standing for its piece, as matching sets wear it; a dropped variant's: its first's)
				ok = true
			else:
				for opt in options(slot, role):
					if opt[0] == v:
						ok = true
			ok = ok or SaraSet.accepts(slot, v, role)   # (from anyone: only the Wardrobe's lists are its owner's)
		out[slot] = v if ok else d[slot]
	# the pieces share one body: the head says which (pieces for another body, from a file or another player, become
	# that head's own). Older outfits (a tall body whole, or classic pieces) come through as they were.
	return _lock_trail(_fit_body(out, "head", role), role)   # (a saved Warden with another blessing: his orb)


# What this machine's own player may wear (its settings, its saved looks): clean_outfit, but the Sara set only on its
# owner's machine (anyone else's settings, or the old owner's after a hand-over, go back to the team's default there).
static func own_outfit(o, role: String) -> Dictionary:
	var out := clean_outfit(o, role)
	if not SaraSet.owned():
		var d := default_outfit(role)
		for slot in out:
			if SaraSet.accepts(slot, out[slot], role):
				out[slot] = d[slot]
		out = _lock_trail(_fit_body(out, "head", role), role)   # (a default piece next to pieces of another body)
	return load("res://scripts/unlocks.gd").owned_outfit(out, role)   # (unlocks, v0.13.0: what you don't own falls back to what you do)


static func trail_color(role: String, outfit: Dictionary) -> Color:
	var own := SaraSet.trail_hex(str(outfit.get("trail", "")))
	if own != "":
		return Color(own)
	for t in TRAILS[role]:
		if t[0] == outfit.get("trail", ""):
			return Color(t[2])
	return Color(TRAILS[role][0][2])


# ---------------- building one ----------------

# Free the characters kept to copy parts from. Called when the game closes: left until the engine's own
# shutdown, they're freed after the renderer is gone, which crashed the Linux build on exit (v0.6.8).
static func release() -> void:
	load("res://scripts/body_builder.gd").stop()   # (its worker first: it may be building from these)
	for n in _sources.values():
		if is_instance_valid(n):
			n.free()
	_sources.clear()
	if is_instance_valid(_base):
		_base.free()
	_base = null
	if ResourceLoader.has_cached("res://scripts/sara/sara_body.gd"):   # (nothing may begin to be read on the way out)
		SaraBody.release()


static func _source(c: String) -> Node:
	if not SOURCES.has(c):
		return null   # (Sara's pieces aren't a KayKit character: SaraBody builds them)
	if not _sources.has(c):
		var scene := load(DIR + SOURCES[c] + ".glb") as PackedScene
		_sources[c] = scene.instantiate() if scene else null
	return _sources[c]


static func _skeleton_of(n: Node) -> Skeleton3D:
	var found := n.find_children("*", "Skeleton3D", true, false)
	return found[0] if not found.is_empty() else null


static func _parts(c: String, suffixes: Array) -> Array:
	var src := _source(c)
	var sk := _skeleton_of(src) if src else null
	if sk == null:
		return []
	var out := []
	for ch in sk.get_children():
		if ch is MeshInstance3D:
			for s in suffixes:
				if ch.name.ends_with(s):
					out.append(ch)
	return out


static func _attached(c: String, bone: String) -> Array:
	var src := _source(c)
	var sk := _skeleton_of(src) if src else null
	if sk == null:
		return []
	var out := []
	for ch in sk.get_children():
		if ch is BoneAttachment3D and ch.bone_name == bone:
			for m in ch.get_children():
				if m is MeshInstance3D:
					out.append(m)
	return out


static func _hat(c: String) -> Array:
	return _attached(c, "head") + _parts(c, ["_Helmet", "_Hat"])


static func _cape(c: String) -> Array:
	return _attached(c, "chest") + _parts(c, ["_Cloak"])


# A character for this role and outfit, standing with its feet at y = 0, facing -Z, the right height
# for the role (Bodies scales demons down). The root has character_rig.gd, which plays its animations.
# (In a game, bodies are built in the background instead: scripts/body_builder.gd, through Bodies.make.)
static func build(role: String, outfit: Dictionary, height: float) -> Node3D:
	var rig := build_unready(role, outfit, height)
	finish(rig)
	return rig


# Held while anything is built: the pieces' scripts share static caches (meshes, materials, the figure being built), so
# one body at a time, whichever thread builds it (BodyBuilder's worker, or anything building on the main thread).
static var build_lock := Mutex.new()


# The body, its rig not set up yet (safe away from the main thread, as long as it isn't in the tree): finish() it on the
# main thread before it goes in.
static func build_unready(role: String, outfit: Dictionary, height: float) -> Node3D:
	build_lock.lock()
	var rig := _build(role, outfit, height)
	build_lock.unlock()
	return rig


# Sets up a body's rig (its animations, crouch, wings' motion): on the main thread (the animation libraries it adds to
# are shared with every body already in the game). The first body on each animation library adds the sneak and the
# dash punch to that library, which a body being built in the background may be taking up at that moment: that one
# waits for the builder (wait false: false if the builder is busy, to be tried again).
static var _primed := {}   # animation library id -> a body on it has been set up


static func finish(rig: Node3D, wait := true) -> bool:
	if rig == null or not rig.has_meta("setup"):
		return true
	var a: Array = rig.get_meta("setup")
	var lib := _library_of(rig)
	var first := first_on_library(rig)
	if first:
		if wait:
			build_lock.lock()
		elif not build_lock.try_lock():
			return false
	rig.remove_meta("setup")
	rig.setup(a[0], a[1], a[2])
	if first:
		_primed[lib.get_instance_id()] = true
		build_lock.unlock()
	return true


# What the first set-up on a body's animation library adds to that library (the sneak, the dash punch, the gaits
# looping), done ahead from a body not set up yet: BodyBuilder does it as soon as a body on a new library is built, so
# no body waits for the builder's lock later. Main thread; false (nothing done) if the builder is busy.
static func prime(rig: Node3D) -> bool:
	var lib := _library_of(rig)
	if lib == null or _primed.has(lib.get_instance_id()):
		return true
	if not build_lock.try_lock():
		return false
	var ap := (rig.get_meta("setup") as Array)[0] as AnimationPlayer
	load("res://scripts/sneak_gait.gd").add(ap, bool(rig.get("tall")))
	load("res://scripts/dash_punch.gd").add(ap)
	for n in load("res://scripts/character_rig.gd").LOOPING:
		if ap.has_animation(n) and ap.get_animation(n).loop_mode != Animation.LOOP_LINEAR:
			ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_primed[lib.get_instance_id()] = true
	build_lock.unlock()
	return true


# Would setting this body up be the first on its animation library (and so need the builder's lock)?
static func first_on_library(rig: Node3D) -> bool:
	var lib := _library_of(rig)
	return lib != null and not _primed.has(lib.get_instance_id())


static func _library_of(rig: Node3D) -> AnimationLibrary:
	if rig == null or not rig.has_meta("setup"):
		return null
	var ap := (rig.get_meta("setup") as Array)[0] as AnimationPlayer
	return ap.get_animation_library("") if ap != null and ap.has_animation_library("") else null


# The Knight stripped down to his skeleton and animations, copied for every body (Dec 9: instancing the .glb and
# throwing its meshes away was ~30 ms of every return to a body).
static var _base: Node3D


static func _new_base() -> Node3D:
	if _base == null:
		_base = (load(DIR + SOURCES["Knight"] + ".glb") as PackedScene).instantiate() as Node3D
		for ch in _skeleton_of(_base).get_children():
			ch.free()
	return _base.duplicate(Node.DUPLICATE_SIGNALS | Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as Node3D


static func _build(role: String, outfit: Dictionary, height: float) -> Node3D:
	outfit = clean_outfit(outfit, role)
	var rig: Node3D = load("res://scripts/character_rig.gd").new()
	var base := _new_base()
	var sk := _skeleton_of(base)
	base.scale = Vector3.ONE * (height / MODEL_HEIGHT)
	base.rotation.y = PI   # (KayKit characters face +Z; ours face -Z)
	rig.add_child(base)
	if is_tall(outfit["head"]):
		var sc: Script = load("res://scripts/skin_cycle.gd")   # (moving skins, Dec 15: a STILL head in its own colour, the rest set moving)
		# (Dec 16: a full set's aura, set_auras.gd, and the Infernal Dragon's fire breath, dragon_breath.gd: from the
		# outfit alone, nothing sent)
		var bare := _build_tall(rig, base, sk, role, head_crown(sc.fit(_set_skin(outfit, role))))
		if bare == null:
			return null   # (stopped part way: yield_build)
		var built: Node3D = load("res://scripts/set_auras.gd").dress(sc.dress(bare, str(outfit["skin"])), outfit, role)
		return load("res://scripts/dragon_breath.gd").dress(built, outfit, role)
	var head: String = outfit["head"]
	var upper: String = outfit["upper"]
	var lower: String = outfit["lower"]
	var head_c := head.get_slice(":", 0)
	var upper_c := upper.get_slice(":", 0)
	var skin_col := skin_hex_of(str(outfit["skin"]))
	var hair_col := ""
	for s in SKINS:
		if s[0] == outfit["skin"]:
			hair_col = s[3]
	if outfit["skin"] == SaraSet.SKIN:
		skin_col = SaraSet.skin_hex(role)
	var pieces := []
	# (the Skeleton Mage's skull is its own "_Skull" mesh: without it a bare Mage head was floating eyes and a jaw)
	pieces += _parts(head_c, ["_Head", "_Head_Hooded", "_Skull", "_Eyes", "_Jaw"])
	pieces += _parts(upper_c, ["_Body", "_ArmLeft", "_ArmRight"])
	pieces += _parts(outfit["lower"], ["_LegLeft", "_LegRight"])
	if not upper.ends_with(":bare"):
		pieces += _parts(upper_c, ["_Cloak"])
	for p in pieces:
		var mi: MeshInstance3D = p.duplicate()
		sk.add_child(mi)
		mi.skeleton = NodePath("..")
		_recolor(mi, skin_col, role, p.name.ends_with("_Eyes"), hair_col if p.name.contains("_Head") else "", p.name.contains("_Head") or p.name.contains("_Skull"))
	# Sara's own pieces (scripts/sara/sara_body.gd): her skin is her own unless the outfit picks another
	var her_skin := skin_col if skin_col != "" else SaraSet.skin_hex(role)
	for slot_c in [["head", head_c], ["upper", upper_c], ["lower", lower]]:
		if slot_c[1] == SaraSet.NAME:
			SaraBody.add(sk, slot_c[0], role, her_skin)
	# Hats and capes hang off bones
	var hung := []
	if not head.ends_with(":bare"):
		for m in _hat(head_c):
			hung.append(["head", m])
	if not upper.ends_with(":bare"):
		for m in _attached(upper_c, "chest"):
			hung.append(["chest", m])
	for h in hung:
		var att := BoneAttachment3D.new()
		att.bone_name = h[0]
		sk.add_child(att)
		var mi: MeshInstance3D = h[1].duplicate()
		att.add_child(mi)
		_recolor(mi, "", role, false)
	# Each character's extra details (scripts/skin_details/<name>.gd), per piece worn
	_add_details(sk, head_c, "head", role, head.ends_with(":bare"))
	_add_details(sk, upper_c, "upper", role, upper.ends_with(":bare"))
	_add_details(sk, lower, "lower", role, false)
	# The team's marks: halo or horns, and wings
	var head_att := BoneAttachment3D.new()
	head_att.bone_name = "head"
	sk.add_child(head_att)
	var hatted := head_c.begins_with("Skeleton") and not head.ends_with(":bare") and not _hat(head_c).is_empty()
	var hull := head_hull(head_c, hatted)
	head_att.add_child(tilt_crown(_crown_for(outfit["crown"], role, hatted, hull), tall_script(head_c) if TALL.has(head_c) else null))
	var wings: Node3D = null
	if upper_c == SaraSet.NAME:
		wings = SaraSet.call_piece(role, "wings", [outfit["skin"]])   # (hers come with her upper body)
	if wings == null:
		wings = _wings(role, outfit["skin"])
		if role == "angel":
			WingMotion.glow_guard(wings, base)   # (no light or glint may flash the bloom off a beating wing: Ted, Dec 13)
	_mount_wings(sk, base, wings)
	rig.setup(base.find_children("*", "AnimationPlayer", true, false)[0], wings, role)
	return rig


# On the chest bone, so the wings go wherever the body does: bending over in a crouch, leaning while running (Ted,
# Nov 27: they floated in place while the demon crouched). They're built in model space (the back is -Z), so the
# holder undoes the chest's rest pose.
static func _mount_wings(sk: Skeleton3D, base: Node3D, wings: Node3D) -> void:
	var chest := sk.find_bone("chest")
	if chest < 0:
		base.add_child(wings)
		return
	var att := BoneAttachment3D.new()
	att.name = "WingMount"
	att.bone_name = "chest"
	sk.add_child(att)
	var holder := Node3D.new()
	holder.transform = (_to_root(sk, base) * sk.get_bone_global_rest(chest)).affine_inverse()
	att.add_child(holder)
	holder.add_child(wings)


# A head may wear whatever is on it crooked (Dec 17: the Cattywampus Tree-topper's, treetopper_derpy.gd crown_tilt, in
# head-bone space): the crown, halo or horns put on that head turned by it. A crown that stands behind the head (meta
# "behind": the icon disc) stands crown_behind() meters further back on a head with something its hull leaves out there.
static func tilt_crown(n: Node3D, head_script) -> Node3D:
	if head_script != null and n.has_meta("behind") and head_script.has_method("crown_behind"):
		n.position.z -= head_script.crown_behind()
	if head_script != null and head_script.has_method("crown_tilt"):
		n.transform = head_script.crown_tilt() * n.transform
	return n


# What a crown is fitted to: the head's hull. One that lies on the head all round (LIES_ON_HEAD in its script: a leather
# band, a pad of hide) gets the head's worn_hull() where it has one: its hull leaves out hair or shell that would cover it.
static func crown_hull(kind: String, role: String, head_script: Script) -> PackedVector3Array:
	if head_script.has_method("worn_hull"):
		var own = _crown_owner(kind, role)
		if own != null and (own as Script).get_script_constant_map().has("LIES_ON_HEAD"):
			return PieceCache.hull(head_script, "worn_hull")
	return PieceCache.hull(head_script)


# Any crown on any head (Ted, Dec 6: Sara's classic halo on a tall body, and the tall characters' crowns on KayKit
# heads, fell through to _crown's horns): her classic set's from her team piece, a tall character's from its script
# (fitted to the hull it's given), the rest from _crown.
static func _crown_for(kind: String, role: String, hatted: bool, hull: PackedVector3Array) -> Node3D:
	if kind == SaraSet.CROWN:
		var c = SaraSet.call_piece(role, "crown", [hull])   # (sara_angel.gd / sara_demon.gd; the team's first until it's there)
		return c if c != null else _crown(classic_outfit(role)["crown"], role, hatted, hull)
	var own = _crown_owner(kind, role)
	if own != null:
		return own.crown(hull)
	return _crown(kind, role, hatted, hull)


# The sources a crown is drawn from, for PieceCache ("" = don't keep it: the owner-only set's).
static func _crown_source(kind: String, role: String) -> String:
	if kind == SaraSet.CROWN:
		return ""
	# The crowns that belong to no skin are built in every run, never kept (measured Dec 30 in a hidden window, on the builder's thread at
	# 60 pictures a second): one adds 0.13 s to the first body that wears it and next to nothing after (four pairs of horns, bent to the
	# head they are on: 0.05 to 0.2 s a head). Kept, it is one file for every head it is worn on: 0.39 s the first time, then 0.08 s a run.
	# A row in piece_hashes.gd alone must not change that.
	if MORE_CROWNS.get(role, []).any(func(e): return e[0] == kind):
		return ""
	var own = _crown_owner(kind, role)
	if own != null:
		return PieceCache.source_hash((own as Script).resource_path)
	return PieceCache.crown_hash()


# The skin script a crown comes from (its inner classes are found there when the crown is kept), or null.
static func _crown_script(kind: String, role: String) -> Script:
	return _crown_owner(kind, role)


# The script that draws this crown (a tall character's, or one of MORE_CROWNS), or null: found from the tall index and
# only that one script loaded (RL #7, Dec 16: going through tall_crowns() loaded every skin with a crown, ~65 scripts and
# about 6 s of compiling, for the first body of every run).
static func _crown_owner(kind: String, role: String):
	if kind == "":
		return null
	if ":" in kind:   # ("horns_camo:CamoMossMan", from head_crown)
		return tall_script(kind.get_slice(":", 1))
	for t in _crown_owners(role, true):
		if str(tall_info(t)[2]) == kind:
			return tall_script(t)
	for e in MORE_CROWNS.get(role, []):
		if e[0] == kind:
			return load(e[2])
	return null


# A tall character (scripts/tall/): the KayKit skeleton made tall (TallRig), each slot's piece from its own character
# (clean_outfit has made them fit one figure), the head's crown, the upper body's wings, the legs' crouch.
# (`yield_build`: set by body_builder.gd only while it builds a look nobody is waiting for. Asked before each piece:
# true = stop here, there is something better to do. The pieces already built are kept on disk, so nothing is wasted.)
static var yield_build := Callable()


static func _build_tall(rig: Node3D, base: Node3D, sk: Skeleton3D, role: String, outfit: Dictionary) -> Node3D:
	TallRig.apply(base, TallRig.WOMAN_IN if worn_body(outfit) == "woman" else 0.0)
	base.scale *= TALL_SIZE
	_helper_bones(sk)
	sk.set_meta("hh_body", worn_body(outfit))   # (what a basic piece cuts itself for)
	var head: String = outfit["head"]
	var ps := {}
	for slot in BODY_SLOTS:
		ps[slot] = tall_script(head if slot == "head" else _piece_on(str(outfit[slot]), head))
	var s = ps["head"]
	var skin_col := skin_hex_of(str(outfit["skin"]))
	# (pieces of different characters in their own skin tones would part at the neck and wrists: the head's for all)
	var natural := skin_col if skin_col != "" else _natural_skin(s)
	for slot in BODY_SLOTS:
		if yield_build.is_valid() and yield_build.call():
			rig.free()
			return null
		PieceCache.add(ps[slot], sk, slot, role, skin_col if ps[slot] == s else natural)
	_move_legs(sk, role, str(outfit["upper"]), str(outfit["lower"]), skin_col if ps["lower"] == s else natural)
	_ensure_sway(sk, [ps["upper"], ps["lower"]])
	if worn_body(outfit) in ["man", "woman"] and body_kind(str(outfit["upper"])) in STARTER_BODIES:
		load(PieceCache.REFIT).finish(sk, ps["upper"], ps["lower"])
	# (a basic piece settles over what it is worn with, once all of it is on: here, on the worker, not as it is shown)
	for n in sk.get_children():
		if n.has_method("fit_now"):
			n.fit_now(sk)
	var head_att := BoneAttachment3D.new()
	head_att.bone_name = "head"
	sk.add_child(head_att)
	var crown: String = outfit["crown"]
	var hull := crown_hull(crown, role, s)
	head_att.add_child(tilt_crown(PieceCache.node("crown|%s|%s|%s" % [crown, role, (str(hull.size()) + str(hull)).md5_text()],
			_crown_source(crown, role), func(): return _crown_for(crown, role, false, hull), _crown_script(crown, role)), s))
	# (the skin as an id, or an outfit's own colour as its hex: the skeletons' bone wings take either)
	# (crowns, wings and every piece above are kept on disk once built: piece_cache.gd)
	var up: Script = ps["upper"]
	var wing_skin = skin_col if str(outfit["skin"]).begins_with(OWN_SKIN) else outfit["skin"]
	var wings: Node3D = PieceCache.node("wings|%s|%s" % [up.resource_path, wing_skin], PieceCache.source_hash(up.resource_path),
			func(): return up.wings(wing_skin), up)
	if role == "angel" and not up.resource_path.contains("/sara/"):
		WingMotion.glow_guard(wings, base)   # (no light or glint may flash the bloom off a beating wing: Ted, Dec 13)
	_mount_wings(sk, base, wings)
	rig.tall = true
	rig.tall_body = ps["lower"]   # (its crouch: the legs and what hangs over them)
	rig.setup(base.find_children("*", "AnimationPlayer", true, false)[0], wings, role)
	return rig


# The character an upper or lower piece is drawn from under this head: the head's own variant when it is that
# character's (the Hooded Rogue's scarf is wound for the hood), else the piece's first.
static func _piece_on(piece: String, head: String) -> String:
	return head if body_piece(piece) == body_piece(head) else body_piece(piece)


# Characters whose upper body's mesh carries their legs too (the leggings and trousers are the figure's own leg tubes,
# built with the torso): [that mesh, the legs' part id]. Under another character's upper the legs come with the lower
# (taken from that mesh); over another's lower they are left out of it (so no legs inside other legs).
const LEGS_IN_UPPER := {"TallRogue": ["Rogue_Body", 3.0], "TallBarbarian": ["TB_Body", 8.0]}
static var _split := {}   # "mesh id:part:keep" -> the mesh with only (or without) that part


static func _move_legs(sk: Skeleton3D, role: String, upper: String, lower: String, lower_skin: String) -> void:
	var u := body_piece(upper)
	var l := body_piece(lower)
	if u == l:
		return
	if LEGS_IN_UPPER.has(u):
		var mi := sk.get_node_or_null(str(LEGS_IN_UPPER[u][0])) as MeshInstance3D
		if mi != null and mi.mesh != null:
			mi.mesh = _part_mesh(mi.mesh, LEGS_IN_UPPER[u][1], false)
	if LEGS_IN_UPPER.has(l):
		# (its upper put on and taken off again, all but the legs out of its body: they keep its own material and skin)
		var before := sk.get_children()
		PieceCache.add(tall_script(l), sk, "upper", role, lower_skin)
		for n in sk.get_children():
			if n in before:
				continue
			var legs: Mesh = null
			if n is MeshInstance3D and n.name == str(LEGS_IN_UPPER[l][0]) and n.mesh != null:
				legs = _part_mesh(n.mesh, LEGS_IN_UPPER[l][1], true)
			if legs != null:
				n.mesh = legs
				n.name = l + "_LegsFromUpper"
			else:
				sk.remove_child(n)
				n.free()


# A mesh with only (keep) or without the triangles of one part (CUSTOM0.w, tall_kit.gd's part id); null if none are left.
static func _part_mesh(mesh: Mesh, part: float, keep: bool) -> Mesh:
	var key := "%d:%s:%s" % [mesh.get_instance_id(), part, keep]
	if _split.has(key):
		return _split[key]
	var arr := mesh.surface_get_arrays(0)
	var c0 = arr[Mesh.ARRAY_CUSTOM0]
	if not c0 is PackedFloat32Array or (c0 as PackedFloat32Array).is_empty():
		return mesh
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		for i in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			idx.append(i)
	var out_idx := PackedInt32Array()
	for t in idx.size() / 3:
		var is_part := absf(c0[idx[t * 3] * 4 + 3] - part) < 0.1
		if is_part == keep:
			out_idx.append(idx[t * 3])
			out_idx.append(idx[t * 3 + 1])
			out_idx.append(idx[t * 3 + 2])
	if out_idx.is_empty():
		_split[key] = null
		return null
	if out_idx.size() == idx.size():
		_split[key] = mesh
		return mesh
	arr[Mesh.ARRAY_INDEX] = out_idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_split[key] = out
	return out


# Every helper bone (HELPER_BONES' ensure_bones, in order) on a tall skeleton. Taken from the generated tall index when it
# lists them for a skeleton like this one, so none of the 19 scripts is loaded for it (RL #7, Dec 16: loading them was
# about 1.5 s of the first body of every run); otherwise (an index from before, or another skeleton) from the scripts.
static func _helper_bones(sk: Skeleton3D) -> void:
	var t = _helper_table()
	if t != null and not sk.has_meta("tall_skin") and bone_sig(sk) == t[0]:
		for e in t[1]:
			if sk.find_bone(e[0]) >= 0:
				continue
			var j := sk.add_bone(e[0])
			sk.set_bone_parent(j, sk.find_bone(e[1]))
			sk.set_bone_rest(j, e[2])
			sk.reset_bone_pose(j)
		return
	helper_bones_from_scripts(sk)


static var _helpers = false   # false = not looked yet; null = the index has none; else [HELPER_BASE, HELPER_LIST]


static func _helper_table():
	if typeof(_helpers) == TYPE_BOOL:
		_helpers = null
		if ResourceLoader.exists(INDEX_PATH):
			var cm: Dictionary = (load(INDEX_PATH) as GDScript).get_script_constant_map()
			if cm.has("HELPER_BASE") and cm.has("HELPER_LIST"):
				_helpers = [cm["HELPER_BASE"], cm["HELPER_LIST"]]
	return _helpers


# A skeleton's bones by name, in order (md5): what the index's helper list was made on.
static func bone_sig(sk: Skeleton3D) -> String:
	var names := PackedStringArray()
	for i in sk.get_bone_count():
		names.append(sk.get_bone_name(i))
	return ",".join(names).md5_text()


static func helper_bones_from_scripts(sk: Skeleton3D) -> void:
	for e in HELPER_BONES:
		if ResourceLoader.exists(e[0]):
			var c = load(e[0]).get(e[1])
			if c != null:
				c.ensure_bones(sk)


# A piece's swaying parts are moved by a modifier its character adds with one slot (the Rogue's with her head): one
# worn under another character's head still gets it.
static func _ensure_sway(sk: Skeleton3D, scripts: Array) -> void:
	for s in scripts:
		var c = s.get("Sway")
		if c == null and TALL_VARIANT.has(str(s.get("NAME"))):
			c = tall_script(TALL_VARIANT[s.NAME]).get("Sway")
		if not c is Script:
			continue
		if sk.get_children().any(func(n): return n.get_script() == c):
			continue
		var m = c.new()
		if not m is SkeletonModifier3D:
			if m is Node:
				m.free()
			continue
		m.name = str(s.NAME) + "Sway"
		sk.add_child(m)


# The skin colour a tall character is drawn in when no skin is picked (its PALETTE's, else the first of the tall
# scripts it is made from that has one: its head's, its first's), "" if none (skeletons).
static func _natural_skin(s) -> String:
	var seen := [s]
	var i := 0
	while i < seen.size() and i < 12:
		var cm: Dictionary = (seen[i] as Script).get_script_constant_map()
		var pal = cm.get("PALETTE")
		if pal is Dictionary and pal.has("skin"):
			return str(pal["skin"])
		for k in cm:
			var v = cm[k]
			if v is GDScript and not v in seen and (v as GDScript).resource_path.contains("/tall/"):
				seen.append(v)
		i += 1
	return ""


# Extra details for one piece of one character, from scripts/skin_details/<name>.gd (if it exists):
# static funcs head(), upper() and lower(), each given the skeleton, a BoneAttachment3D already on the
# matching bone (head / chest / hips), the team, and whether the hat or cape was left off ("bare").
const SLOT_BONES := {"head": "head", "upper": "chest", "lower": "hips"}


static func _add_details(sk: Skeleton3D, c: String, slot: String, role: String, bare: bool) -> void:
	var script = null
	if c == SaraSet.NAME:
		script = SaraSet.piece(role)   # (her team's extras: sara_angel.gd / sara_demon.gd)
	else:
		var path := "res://scripts/skin_details/%s.gd" % c.to_lower()
		if not ResourceLoader.exists(path):
			return
		script = load(path)
	if script == null or not script.has_method(slot):
		return
	var att := BoneAttachment3D.new()
	att.name = "Details_" + slot
	att.bone_name = SLOT_BONES[slot]
	sk.add_child(att)
	script.call(slot, sk, att, role, bare)


# Every body part's surface (Ted, Nov 26: "the quality and resolution of the horns greatly exceeds the other
# details of the demon skins... bring the rest of the skins (both demon and angel) up to speed without
# sacrificing too much in the way of performance"). The KayKit parts are painted from a palette of flat
# swatches; one shader adds the fine detail each kind of surface has, worked out from the swatch's colour:
# steel gets a brushed sheen and scratches, gold trim shines, cloth a fine weave, leather a grain, skin a
# soft sheen, hair strands, and bone pores and hairline cracks. No extra triangles: just shading, with
# relief from screen-space bump, and it fades out with distance so nothing shimmers.
# The detail follows each part's REST pose (CUSTOM0, added by _with_rest), so it doesn't swim as limbs move.
# It also does the skin (and hair) recolouring: only the skin's own swatch, keeping each texel's shade.
static func _recolor(mi: MeshInstance3D, skin_hex: String, role: String, eyes: bool, hair_hex := "", head := false) -> void:
	if mi.mesh == null:
		return
	# (Ted, Dec 2: the skeletons' eyes, runes and emblems were "orange rectangles... supposed to be something with more
	# definition". They are surfaces of their own with a flat glowing material. Every glowing patch is now an island
	# with its middle known, so the shader draws a hot core, a darker rim, an eye's iris and slit pupil: _with_rest
	# marks them, _glow_mat draws them.)
	var src: StandardMaterial3D = null
	var glows := []
	for s in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
		if m != null and m.albedo_texture != null and src == null:
			src = m
		glows.append(eyes or (m != null and m.albedo_texture == null and m.emission_enabled))
	if src == null and not glows.has(true):
		return
	mi.mesh = _with_rest(mi.mesh, src.albedo_texture if src != null else null, eyes)
	if glows.has(true):
		mi.material_override = null
		for s in mi.mesh.get_surface_count():
			if glows[s]:
				var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
				var own := Color(1.0, 0.5, 0.12) if m == null else m.albedo_color * m.emission
				if own.v > 0.9 and own.s < 0.6:
					own = Color(1.0, 0.5, 0.12)   # (a near-white glow: the skeletons' fire is orange)
				mi.set_surface_override_material(s, _glow_mat(role, eyes, own))
		if src == null:
			return
	var tex := src.albedo_texture
	var bony := tex.resource_path.contains("skeleton")
	var hairy := head and not bony
	var key := "%s|%s|%s|%s|%s|%s|%s" % [tex.resource_path, skin_hex, hair_hex, hairy, eyes, role, head]
	if _surface_mats.has(key):
		mi.material_override = _surface_mats[key]
		return
	var sm := ShaderMaterial.new()
	sm.shader = _skin_shader()
	sm.set_shader_parameter("tex", tex)
	var ref := skin_ref(tex)
	sm.set_shader_parameter("ref_v", ref.v)
	sm.set_shader_parameter("bony", bony)
	# Only the skin's own swatches (Nov 26: matching by hue also caught the hair, boots and leather straps). Ted,
	# Dec 2: the Mage's hands were "hashed" and the Skeleton Mage's skull looked "like the wool of the hat": both are
	# painted in a second skin cell, which the shader took for cloth. Every cell painted the skin's colour counts now.
	sm.set_shader_parameter("skin_cell", _skin_cell.get(tex.resource_path, Vector2(0, 0)))
	sm.set_shader_parameter("skin_mask", _skin_mask(tex, ref, bony))
	sm.set_shader_parameter("on_head", head)
	if skin_hex != "":
		var c := Color(skin_hex)
		sm.set_shader_parameter("recolor_skin", true)
		sm.set_shader_parameter("skin_new", Vector3(c.r, c.g, c.b))
	if hairy:
		sm.set_shader_parameter("hair_cell", HAIR_SWATCH)
		if hair_hex != "":
			var hc := Color(hair_hex)
			sm.set_shader_parameter("recolor_hair", true)
			sm.set_shader_parameter("hair_v", maxf(_swatch_colour(tex, HAIR_SWATCH).v, 0.05))
			sm.set_shader_parameter("hair_new", Vector3(hc.r, hc.g, hc.b))
	_surface_mats[key] = sm
	if glows.has(true):
		for s in mi.mesh.get_surface_count():
			if not glows[s]:
				mi.set_surface_override_material(s, sm)
	else:
		mi.material_override = sm


static func _glow_mat(role: String, eye: bool, own: Color) -> ShaderMaterial:
	var key := "glow|%s|%s|%s" % [role, eye, own.to_html(false)]
	if not _surface_mats.has(key):
		var sm := ShaderMaterial.new()
		sm.shader = _skin_shader()
		sm.set_shader_parameter("glow_only", true)
		sm.set_shader_parameter("demon", role == "demon")
		sm.set_shader_parameter("eye_col", (Color(1.0, 0.3, 0.06) if role == "demon" else Color(0.55, 0.82, 1.0)) if eye else own)
		_surface_mats[key] = sm
	return _surface_mats[key]


# Which of a texture's 8 x 4 palette cells are painted the skin's (or bone's) colour: a bit each.
static var _masks := {}


static func _skin_mask(tex: Texture2D, ref: Color, bony: bool) -> int:
	var k := "%s|%s" % [tex.resource_path, ref.to_html(false)]
	if _masks.has(k):
		return _masks[k]
	var mask := 0
	var img := tex.get_image()
	if img != null:
		if img.is_compressed():
			img.decompress()
		for y in 4:
			for x in 8:
				var c := _swatch_colour(tex, Vector2(x, y))
				var d := Vector3(c.r - ref.r, c.g - ref.g, c.b - ref.b).length()
				if d < (0.16 if bony else 0.075) and Vector2(x, y) != HAIR_SWATCH:
					mask |= 1 << (y * 8 + x)
	_masks[k] = mask
	return mask


static var _shader: Shader
static var _surface_mats := {}
static var _rest_meshes := {}


# A copy of a part's mesh with each vertex's own (rest pose) position in CUSTOM0, for the detail to follow, and in
# CUSTOM1 where it is in a glowing patch (an eye, a rune, an emblem: the texture's bright orange, or the whole of an
# "_Eyes" mesh): its offset from that patch's middle, divided by the patch's size, and w = 1 (2 for an eye).
static func _with_rest(mesh: Mesh, tex: Texture2D = null, all_glow := false) -> Mesh:
	if mesh == null or not (mesh is ArrayMesh):
		return mesh
	var id := "%d|%s" % [mesh.get_instance_id(), all_glow]
	if _rest_meshes.has(id):
		return _rest_meshes[id]
	var img: Image = null
	if tex != null:
		img = tex.get_image()
		if img != null and img.is_compressed():
			img.decompress()
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var custom := PackedFloat32Array()
		custom.resize(verts.size() * 4)
		for i in verts.size():
			custom[i * 4] = verts[i].x
			custom[i * 4 + 1] = verts[i].y
			custom[i * 4 + 2] = verts[i].z
		arrays[Mesh.ARRAY_CUSTOM0] = custom
		var sm := mesh.surface_get_material(s) as StandardMaterial3D
		var glow_surface := all_glow or (sm != null and sm.albedo_texture == null and sm.emission_enabled)
		arrays[Mesh.ARRAY_CUSTOM1] = _glow_marks(arrays, img if not glow_surface else null, glow_surface, all_glow)
		var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		var bones = arrays[Mesh.ARRAY_BONES]
		if bones != null and verts.size() > 0 and (bones as PackedInt32Array).size() == verts.size() * 8:
			flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		out.surface_set_material(s, mesh.surface_get_material(s))
	_rest_meshes[id] = out
	return out


static func _glow_marks(arrays: Array, img: Image, all_glow: bool, eye := false) -> PackedFloat32Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs = arrays[Mesh.ARRAY_TEX_UV]
	var idx = arrays[Mesh.ARRAY_INDEX]
	var out := PackedFloat32Array()
	out.resize(verts.size() * 4)
	var n: int = (idx.size() if idx != null else verts.size()) / 3
	var hot := []   # the triangles in a glowing patch
	for t in n:
		var abc := [idx[t * 3] if idx != null else t * 3, idx[t * 3 + 1] if idx != null else t * 3 + 1, idx[t * 3 + 2] if idx != null else t * 3 + 2]
		var glow := all_glow
		if not glow and img != null and uvs != null:
			var uv: Vector2 = (uvs[abc[0]] + uvs[abc[1]] + uvs[abc[2]]) / 3.0
			var c := img.get_pixelv(Vector2i(clampi(int(fposmod(uv.x, 1.0) * img.get_width()), 0, img.get_width() - 1), clampi(int(fposmod(uv.y, 1.0) * img.get_height()), 0, img.get_height() - 1)))
			glow = c.h > 0.02 and c.h < 0.12 and c.s > 0.6 and c.v > 0.85
		if glow:
			hot.append(abc)
	if hot.is_empty():
		return out
	# patches: triangles that share a corner (by place: the parts are split at their seams)
	var key := func(v: Vector3) -> Vector3i: return Vector3i(roundi(v.x * 2000.0), roundi(v.y * 2000.0), roundi(v.z * 2000.0))
	var parent := range(hot.size())
	var find := func(a: int, f: Callable) -> int:
		while parent[a] != a:
			parent[a] = parent[parent[a]]
			a = parent[a]
		return a
	var seen := {}
	for t in hot.size():
		for v: int in hot[t]:
			var k: Vector3i = key.call(verts[v])
			if seen.has(k):
				var a: int = find.call(t, find)
				var b: int = find.call(seen[k], find)
				parent[a] = b
			else:
				seen[k] = t
	var groups := {}
	for t in hot.size():
		var r: int = find.call(t, find)
		if not groups.has(r):
			groups[r] = []
		groups[r].append(t)
	for r in groups:
		var ids := {}
		for t: int in groups[r]:
			for v: int in hot[t]:
				ids[v] = true
		var mid := Vector3.ZERO
		for v: int in ids:
			mid += verts[v] / ids.size()
		var size := 0.0001
		for v: int in ids:
			size = maxf(size, verts[v].distance_to(mid))
		for v: int in ids:
			var o := (verts[v] - mid) / size
			out[v * 4] = o.x
			out[v * 4 + 1] = o.y
			out[v * 4 + 2] = o.z
			out[v * 4 + 3] = 2.0 if eye else 1.0
	return out


static func _skin_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
uniform sampler2D tex : filter_nearest;   // (raw sRGB: compared as the artist painted it)
uniform bool recolor_skin = false;
uniform float ref_v = 1.0;
uniform vec3 skin_new;
uniform vec2 skin_cell = vec2(-9.0);
uniform int skin_mask = 0;
uniform bool on_head = false;    // a head's own mesh: on a skull, painted marks are paint, not cloth
uniform bool bony = false;                // a skeleton: its "skin" swatch is bone
uniform vec2 hair_cell = vec2(-9.0);
uniform bool recolor_hair = false;
uniform float hair_v = 1.0;
uniform vec3 hair_new;
uniform bool glow_only = false;   // a glowing surface: an eye, a rune, an emblem (_glow_mat)
uniform bool demon = true;
uniform vec3 eye_col : source_color = vec3(1.0, 0.3, 0.06);
varying vec3 rp;
varying vec4 gl;
void vertex() { rp = CUSTOM0.xyz; gl = CUSTOM1; }
vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(0.04045, c));
}
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	vec3 c = glow_only ? eye_col : texture(tex, UV).rgb;
	vec3 h = rgb2hsv(c);
	// which palette swatch this texel is in
	vec2 cell = floor(fract(UV) * vec2(8.0, 4.0));
	bool is_skin = distance(cell, skin_cell) < 0.5 || ((skin_mask >> int(cell.y * 8.0 + cell.x)) & 1) == 1;
	bool is_hair = distance(cell, hair_cell) < 0.5;
	if (is_skin && recolor_skin) {
		c = skin_new * clamp(h.z / max(ref_v, 0.01), 0.0, 1.3);
	} else if (is_hair && recolor_hair) {
		c = hair_new * clamp(h.z / hair_v, 0.35, 1.4);
	}
	// detail fades out where it would be smaller than a pixel or so
	float near = 1.0 - smoothstep(0.004, 0.02, length(fwidth(rp)));
	float n1 = n3(rp * 22.0);
	float n2 = n3(rp * 95.0);
	vec3 col = c;
	float height = 0.0;
	float rough = 0.78;
	float metal = 0.0;
	float spec = 0.45;
	float rim = 0.0;
	if (is_skin && bony) {
		// bone: smooth and softly shaded (Ted, Dec 2: no wool), a gentle mottle, darker in the hollows, the odd
		// fine hairline crack
		float m1 = n3(rp * 4.0);
		float crack = 1.0 - smoothstep(0.0, 0.02, abs(n3(rp * vec3(9.0, 14.0, 9.0)) - 0.5));
		crack *= smoothstep(0.6, 0.72, n3(rp * 3.0 + 7.0));
		col *= (0.93 + 0.1 * m1) * (1.0 - crack * 0.25 * near);
		col = mix(col, col * vec3(0.92, 0.86, 0.78), smoothstep(0.55, 0.8, n3(rp * 2.2 + 3.0)) * 0.5);
		height = (m1 * 0.002 - crack * 0.004) * near;
		rough = 0.5;
		spec = 0.5;
		rim = 0.12;
	} else if (bony && on_head && h.y > 0.3) {
		// paint on a skull: smooth, worn thin at the high points
		col *= 0.94 + 0.08 * n3(rp * 6.0);
		col = mix(col, vec3(0.86, 0.8, 0.7), smoothstep(0.62, 0.8, n3(rp * 9.0 + 4.0)) * 0.35);
		rough = 0.55;
		spec = 0.45;
	} else if (is_skin) {
		col *= 0.96 + 0.06 * n1;
		height = n2 * 0.0012 * near;
		rough = 0.55;
		spec = 0.4;
		rim = 0.25;
	} else if (is_hair) {
		float strand = 0.5 + 0.5 * sin(rp.x * 320.0 + rp.z * 90.0 + n3(rp * vec3(10.0, 40.0, 10.0)) * 3.0);
		col *= mix(1.0, 0.92 + 0.12 * strand, near) * (0.95 + 0.08 * n1);
		height = strand * 0.0012 * near;
		rough = 0.5;
		spec = 0.55;
	} else if (h.y < 0.2 && h.z > 0.28 && h.z < 0.9) {
		// steel: brushed, with the odd scratch catching the light
		float brushed = n3(rp * vec3(160.0, 6.0, 160.0));
		float scratch = smoothstep(0.93, 1.0, n3(rp * vec3(70.0, 7.0, 70.0) + n1 * 2.0));
		col *= 1.05 + (0.12 * brushed + scratch * 0.3) * near;
		metal = 0.3;
		rough = 0.3 + 0.14 * n1;
		spec = 0.7;
		height = (brushed * 0.0012 - scratch * 0.002) * near;
	} else if (h.x > 0.08 && h.x < 0.17 && h.y > 0.45 && h.z > 0.6) {
		// gold trim
		col *= 0.95 + 0.08 * n2;
		metal = 0.8;
		rough = 0.26 + 0.1 * n1;
		spec = 0.8;
	} else if (h.x < 0.11 && h.y > 0.25 && h.z < 0.72 && h.z > 0.16) {
		// leather: a pebbly grain, worn lighter in places
		float g = n3(rp * 180.0);
		col *= (0.92 + 0.14 * n1) * (1.0 - 0.12 * g * near);
		height = g * 0.0025 * near;
		rough = 0.62;
		spec = 0.35;
	} else if (h.z > 0.12) {
		// cloth: a fine weave
		float wx = sin((rp.x + rp.z) * 230.0);
		float wy = sin(rp.y * 230.0);
		float weave = 0.5 + 0.25 * (wx + wy) * sign(wx * wy);
		col *= 1.0 + (weave - 0.5) * 0.16 * near;
		col *= 0.95 + 0.08 * n1;
		height = weave * 0.0012 * near;
		rough = 0.92;
		spec = 0.25;
		rim = 0.18;
	}
	if (is_skin && !on_head && abs(rp.x) > 0.8) {
		// fingers (Ted, Dec 2: "at least being able to tell there are fingers"): three grooves along the hand's
		// end and a knuckle crease across it, only where the surface runs along them
		float hx = abs(rp.x);
		float along = smoothstep(0.84, 0.88, hx);
		float gz = abs(fract(rp.z / 0.042 + 0.5) - 0.5) * 0.042;
		float lane = step(abs(rp.z), 0.075);
		float side = smoothstep(0.25, 0.6, fwidth(rp.z) / max(length(fwidth(rp)), 1e-6));
		float groove = (1.0 - smoothstep(0.002, 0.006, gz)) * along * lane * side;
		float knuckle = (1.0 - smoothstep(0.0, 0.008, abs(hx - 0.86))) * (1.0 - side * 0.5);
		col *= 1.0 - 0.32 * groove - 0.15 * knuckle;
		height -= groove * 0.004 + knuckle * 0.002;
	}
	vec3 emit = vec3(0.0);
	if (glow_only || gl.w > 0.5) {
		// a glowing patch: hot in the middle, darker and redder to its rim, the fire moving in it; an eye has an iris
		// round the hot core and (a demon's) a slit pupil
		float g = clamp(length(gl.xyz), 0.0, 1.0);
		float fl = n3(rp * 45.0 + vec3(0.0, -TIME * 1.3, TIME * 0.4)) * 0.6 + n3(rp * 110.0 + vec3(TIME * 0.8)) * 0.4;
		bool eye = gl.w > 1.5;
		vec3 mid = glow_only ? eye_col : clamp(c * vec3(1.05, 0.95, 0.9), 0.0, 1.0);
		vec3 hot = mix(mid, vec3(1.0, 0.95, 0.75), 0.75);
		vec3 deep = mid * vec3(0.55, 0.2, 0.15) + (demon ? vec3(0.0) : mid * 0.2);
		float k = smoothstep(1.0, 0.2, g + (fl - 0.5) * 0.35);
		vec3 e = mix(deep, mid, k);
		e = mix(e, hot, smoothstep(0.42, 0.05, g + (fl - 0.5) * 0.15));
		if (eye) {
			float ring = smoothstep(0.62, 0.7, g) * (1.0 - smoothstep(0.84, 0.95, g));
			e *= 1.0 - 0.45 * ring;
			float streak = 0.75 + 0.25 * sin(atan(gl.y, gl.x) * 14.0 + fl * 3.0);
			e *= mix(1.0, streak, smoothstep(0.25, 0.6, g));
			if (demon) {
				float slit = 1.0 - smoothstep(0.07, 0.13, abs(gl.x) / max(0.15, 1.0 - gl.y * gl.y));
				e = mix(e, vec3(0.03, 0.0, 0.0), slit * step(abs(gl.y), 0.75));
			}
		}
		float rim_d = smoothstep(0.82, 1.0, g);
		e *= 1.0 - 0.6 * rim_d;
		col = e * 0.35;
		emit = to_linear(e) * (eye ? 3.2 : 2.4) * (0.9 + 0.1 * sin(TIME * 3.0 + rp.x * 40.0));
		rough = 0.35;
		spec = 0.6;
		metal = 0.0;
		height = 0.0;
	}
	ALBEDO = to_linear(col);
	EMISSION = emit;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	RIM = rim;
	RIM_TINT = 0.5;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
"""
	return _shader


# The skin colour in a character texture: the commonest colour on that character's head.
static func skin_ref(tex: Texture2D) -> Color:
	var key := tex.resource_path
	if _skin_ref.has(key):
		return _skin_ref[key]
	var img := tex.get_image()
	if img != null and img.is_compressed():
		img.decompress()
	var counts := {}
	var best := Color(0.9, 0.75, 0.62)
	if img != null:
		# the head of whichever character uses this texture
		for c in SOURCES:
			for p in _parts(c, ["_Head", "_Skull"]):
				var m := (p as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
				if m == null or m.albedo_texture == null or m.albedo_texture.resource_path != key:
					continue
				var uvs: PackedVector2Array = (p as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
				for uv in uvs:
					var px := Vector2i(clampi(int(fposmod(uv.x, 1.0) * img.get_width()), 0, img.get_width() - 1),
							clampi(int(fposmod(uv.y, 1.0) * img.get_height()), 0, img.get_height() - 1))
					var col := img.get_pixelv(px)
					var k := col.to_html(false)
					counts[k] = counts.get(k, 0) + 1
		# the commonest colour that looks like skin (or bone, for the skeletons), not hair or a hood
		var bony := key.contains("skeleton")
		var target := Color(0.88, 0.86, 0.78) if bony else Color(0.95, 0.74, 0.6)
		var top := 0
		for k in counts:
			var c := Color(k)
			var close := Vector3(c.r - target.r, c.g - target.g, c.b - target.b).length() < 0.28
			if close and counts[k] > top:
				top = counts[k]
				best = c
		_skin_cell[key] = Vector2(0, 0)
		for c in SOURCES:
			for p in _parts(c, ["_Head", "_Skull"]):
				var m := (p as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
				if m == null or m.albedo_texture == null or m.albedo_texture.resource_path != key:
					continue
				for uv in (p as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
					var f := Vector2(fposmod(uv.x, 1.0), fposmod(uv.y, 1.0))
					var px := Vector2i(clampi(int(f.x * img.get_width()), 0, img.get_width() - 1),
							clampi(int(f.y * img.get_height()), 0, img.get_height() - 1))
					if img.get_pixelv(px).is_equal_approx(best):
						_skin_cell[key] = (f * SWATCHES).floor()
	_skin_ref[key] = best
	return best


# The colour in the middle of one palette swatch.
static func _swatch_colour(tex: Texture2D, cell: Vector2) -> Color:
	var img := tex.get_image()
	if img == null:
		return Color(0.5, 0.4, 0.3)
	if img.is_compressed():
		img.decompress()
	var px := ((cell + Vector2(0.4, 0.45)) / SWATCHES * Vector2(img.get_width(), img.get_height())).floor()
	return img.get_pixelv(Vector2i(px))


# ---------------- halos, horns and wings ----------------

static func _glow(c: Color, e := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


static func _plain(c: Color, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


# The points of a head (and its hat, if worn) in the head bone's space, so horns can grow out of its
# surface (Ted, Nov 26: they floated above the skulls, which top out at 0.92, not the 1.15 they assumed).
static var _hulls := {}


static func head_hull(c: String, hat: bool) -> PackedVector3Array:
	if c == SaraSet.NAME:
		return SaraBody.hull()
	var key := "%s_%s" % [c, hat]
	if _hulls.has(key):
		return _hulls[key]
	var out := PackedVector3Array()
	var src := _source(c)
	var sk := _skeleton_of(src) if src else null
	if sk != null and sk.find_bone("head") >= 0:
		var to_bone := sk.get_bone_global_rest(sk.find_bone("head")).affine_inverse()
		for p in _parts(c, ["_Head", "_Head_Hooded", "_Skull"]):
			var mi := p as MeshInstance3D
			for v in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				out.append(to_bone * (mi.transform * v))
		if hat and not out.is_empty():
			# Only the part of a hat that hugs the head (a helmet's dome, a hood): a brim or a helmet's own
			# spikes reach far out, and horns rooted there stood well away from the head (Ted, Nov 26).
			var box := AABB(out[0], Vector3.ZERO)
			for v in out:
				box = box.expand(v)
			var centre := box.get_center()
			# (Ted, Nov 27, a screenshot: on the Skeleton Warrior's helmet the horns stood on top of the helmet's own
			# horn stubs, way above it. Only what's within a little more than the skull's own reach counts: the dome
			# of a helmet or a hood, not the spikes, stubs or brims sticking out of it.)
			var skull_r := 0.0
			for v in out:
				skull_r = maxf(skull_r, v.distance_to(centre))
			var reach := skull_r * 1.2
			for m in _hat(c):
				var mi := m as MeshInstance3D
				for v in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					var p: Vector3 = mi.transform * v
					if p.distance_to(centre) < reach:
						out.append(p)
	_hulls[key] = out
	return out


# (in the head bone's space, KayKit units: the top of the head is about 1.1 up from the bone)
static func _crown(kind: String, role: String, has_hat: bool, hull := PackedVector3Array()) -> Node3D:
	var n := Node3D.new()
	if kind == "none":   # (No halo: nothing over the head)
		n.name = "NoCrown"
		return n
	var top := 1.25 if has_hat else 1.15
	var halo_k := 1.0
	var horn_k := 1.0
	if not hull.is_empty():
		# a head that isn't KayKit's (the tall characters' small heads): its own top, and a halo sized to it
		var hi := -INF
		var wide := 0.0
		for p in hull:
			hi = maxf(hi, p.y)
			wide = maxf(wide, absf(p.x))
		if hi < 0.8:
			top = hi
			halo_k = wide / 0.55
			horn_k = wide / 0.45   # (the horns a touch chunkier than the halo's ratio: it reads cuter)
	match kind:
		"halo", "halo_double", "halo_star", "halo_thorn":
			# (Ted, Dec 2: "refine all the halos... more a glowing golden, rather than pale yellow")
			var mi := MeshInstance3D.new()
			mi.name = "Halo"
			mi.mesh = _halo_mesh(kind)
			mi.material_override = _halo_mat()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position.y = top + 0.25 * halo_k
			mi.scale = Vector3.ONE * halo_k
			n.add_child(mi)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.78, 0.38)
			l.light_energy = 0.35
			l.omni_range = 1.4
			l.light_specular = 0.0
			l.position.y = top + 0.2 * halo_k
			n.add_child(l)
		_:
			# swept, twisted, ridged horns like the shrine's, each kind its own shape and colouring (horn_crowns.gd),
			# their roots sunk into the skull (or helmet). HornCrowns draws at KayKit-head size; on a tall character's
			# small head they're made for the head grown to KayKit size and the whole crown scaled back down (Dec 7: at
			# full size a root was as thick as a skeleton's whole skull and sat on it like a turban).
			if horn_k == 1.0:
				n.add_child(HornCrowns.make(kind, top, hull))
			else:
				var hs := PackedVector3Array()
				for p in hull:
					hs.append(p / horn_k)
				var outer := Node3D.new()
				outer.scale = Vector3.ONE * horn_k
				outer.add_child(HornCrowns.make(kind, top / horn_k, hs))
				n.add_child(outer)
	return n


# A halo: a ring of gold, rounded and banded, glowing warm from within, a glint running round it. Its kinds: one ring;
# two, one above the other; a ring with eight star points; a braided ring of thorns. One mesh each (cached).
const HALO_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying float far;
// (Ted, Dec 2: the halo "flickering" on the other player's screen. A few metres off, the ring was thinner than a
// pixel and so bright that the bloom blinked on and off as it slipped between pixels. So it never draws thinner
// than about two pixels wide, and far off its shine and glint calm down.)
void vertex() {
	lp = VERTEX;
	float sc = max(length(MODEL_MATRIX[0].xyz), 1e-4);
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float px = 2.0 * d / (PROJECTION_MATRIX[1][1] * max(VIEWPORT_SIZE.y, 1.0));   // one pixel, in metres, out there
	VERTEX += NORMAL * max(0.0, px * 1.1 - 0.018 * sc) / sc;
	far = smoothstep(0.006, 0.02, px);
}
void fragment() {
	float a = atan(lp.z, lp.x);
	vec3 gold = mix(vec3(0.72, 0.4, 0.06), vec3(1.0, 0.74, 0.26), COLOR.r);
	// a polished face: the room's light, faked from the reflected view
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	vec3 col = gold * (0.55 + 0.6 * sky);
	float band = COLOR.g;                                     // the raised bands on its rim
	col *= 0.85 + 0.3 * band;
	float glint = pow(max(0.0, sin(a * 1.0 - TIME * 1.6)), 6.0) * (1.0 - far);   // (a soft sheen running round: sharp glints bloomed into white blobs)
	// Twinkles (Ted, Dec 6: "Halos look more flickery than twinkley"): the shine came from a mirror-smooth face,
	// which sparkles and blinks as the halo turns and bobs. The face is satin now, and five little stars sit round
	// the ring instead, each swelling and fading slowly on its own beat, never two at once at full.
	float tw = 0.0;
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float at = fi * 1.2566 + 0.4 * sin(fi * 2.3);
		float da = abs(mod(a - at + 3.14159, 6.28318) - 3.14159);
		float beat = 0.5 + 0.5 * sin(TIME * (0.9 + 0.23 * fi) + fi * 2.1);
		tw += (smoothstep(0.24, 0.0, da) + 1.5 * smoothstep(0.07, 0.0, da)) * pow(beat, 6.0);   // a soft swell with a bright point
	}
	tw *= 1.0 - 0.7 * far;
	ALBEDO = col * 0.7;
	METALLIC = 0.45 * (1.0 - 0.6 * far);
	ROUGHNESS = mix(0.42, 0.65, far);
	SPECULAR = 0.4 * (1.0 - 0.6 * far);
	EMISSION = pow(max(gold, vec3(0.0)), vec3(1.6)) * 0.85 + vec3(1.0, 0.8, 0.45) * glint * 0.18 + vec3(1.0, 0.93, 0.7) * tw * 0.9;
}
"""
static var _halos := {}


static func _halo_mat() -> ShaderMaterial:
	if not _halos.has("mat"):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(HALO_SHADER)
		var m := ShaderMaterial.new()
		m.shader = sh
		_halos["mat"] = m
	return _halos["mat"]


static func _halo_mesh(kind: String) -> ArrayMesh:
	if _halos.has(kind):
		return _halos[kind]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(r: float, y: float, thick: float, tall: float, segs: int, sides: int, bands: int, wob: Callable) -> void:
		# a rounded band: its cross-section an oval, a raised rib every so often round it
		var rows := []
		for i in segs + 1:
			var a := TAU * i / segs
			var dir := Vector3(cos(a), 0, sin(a))
			var off: Vector3 = wob.call(a)
			var rib := pow(absf(cos(a * bands * 0.5)), 24.0) if bands > 0 else 0.0
			var row := []
			for j in sides + 1:
				var b := TAU * j / sides
				var k := 1.0 + 0.25 * rib
				var p := dir * (r + cos(b) * thick * k) + Vector3(0, y + sin(b) * tall * k, 0) + off
				var nrm := (dir * cos(b) / thick + Vector3.UP * sin(b) / tall).normalized()
				row.append([p, nrm, Color(0.5 + 0.5 * sin(b), rib, 0.0)])
			rows.append(row)
		for i in segs:
			for j in sides:
				for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
					var v: Array = rows[q[0]][q[1]]
					st.set_normal(v[1])
					st.set_color(v[2])
					st.add_vertex(v[0])
	var flat := func(_a: float) -> Vector3: return Vector3.ZERO
	match kind:
		"halo_double":
			ring.call(0.4, 0.0, 0.03, 0.022, 48, 8, 16, flat)
			ring.call(0.3, 0.12, 0.024, 0.018, 40, 8, 12, flat)
		"halo_thorn":   # two gold strands braided round each other, gold thorns off them
			for s in 2:
				ring.call(0.39, 0.0, 0.016, 0.016, 96, 6, 0, func(a: float) -> Vector3:
					var t := a * 9.0 + PI * s
					return Vector3(cos(a), 0, sin(a)) * cos(t) * 0.022 + Vector3(0, sin(t) * 0.022, 0))
			for k in 18:
				var a := TAU * k / 18.0 + 0.1
				var at := Vector3(cos(a), 0, sin(a)) * 0.39
				var out: Vector3 = (Vector3(cos(a), 0, sin(a)) * [0.6, -0.3, 0.2][k % 3] + Vector3.UP * [0.4, 0.7, -0.9][k % 3] + Vector3(-sin(a), 0, cos(a)) * 0.5).normalized()
				_cone(st, at, out, 0.012, 0.07)
		_:
			ring.call(0.4, 0.0, 0.034, 0.024, 56, 8, 16 if kind == "halo" else 8, flat)
	if kind == "halo_star":   # eight star points standing out of the ring, the four great ones longer
		for k in 8:
			var a := TAU * k / 8.0
			var d := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-sin(a), 0, cos(a))
			var len: float = 0.15 if k % 2 == 0 else 0.09
			var base := d * 0.42
			var tip := d * (0.42 + len)
			for e: Array in [[side, Vector3.UP], [Vector3.UP, -side], [-side, Vector3.DOWN], [Vector3.DOWN, side]]:
				var p0: Vector3 = base + (e[0] as Vector3) * (0.035 if (e[0] as Vector3).y == 0.0 else 0.018)
				var p1: Vector3 = base + (e[1] as Vector3) * (0.035 if (e[1] as Vector3).y == 0.0 else 0.018)
				var nrm := (p1 - p0).cross(tip - p0).normalized()
				if nrm.dot((p0 + p1 + tip) / 3.0 - base) < 0.0:
					nrm = -nrm
				for v: Vector3 in ([p0, tip, p1] if (p1 - p0).cross(tip - p0).dot(nrm) < 0.0 else [p0, p1, tip]):
					st.set_normal(nrm)
					st.set_color(Color(1.0, 0.6, 0.0))
					st.add_vertex(v)
	_halos[kind] = st.commit()
	return _halos[kind]


static func _cone(st: SurfaceTool, at: Vector3, dir: Vector3, r: float, len: float) -> void:
	var x := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := dir.cross(x)
	for i in 6:
		var a0 := TAU * i / 6.0
		var a1 := TAU * (i + 1) / 6.0
		var p0 := at + (x * cos(a0) + y * sin(a0)) * r
		var p1 := at + (x * cos(a1) + y * sin(a1)) * r
		var tip := at + dir * len
		var nrm := ((p0 + p1) * 0.5 - at).normalized()
		for v: Vector3 in [p0, tip, p1] if (tip - p0).cross(p1 - p0).dot(nrm) > 0.0 else [p0, p1, tip]:
			st.set_normal(nrm)
			st.set_color(Color(0.8, 0.3, 0.0))
			st.add_vertex(v)


static func _align_y(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, y, x.cross(y))


# Wings on the back (model space, KayKit units; +Z is the character's front, so the back is -Z).
# Each wing lies flat in its own XY plane, reaching out along +X (right wing) or -X (left), and
# character_rig.gd swings them about Y to fold and spread. (Ted, Nov 21: angel wings were "a bunch of
# rectangles" and demon wings "triangular flags": now real feathers, and scaly dragon wings.)
static var _wing_mats := {}


static func _wings(role: String, skin := "natural") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(0.14 * side, 1.12, -0.36)
		n.add_child(wing)
		if role == "angel":
			_angel_wing(wing, side, skin)
		else:
			_demon_wing(wing, side)
	return n


# Angel wings (Ted, Nov 26: "the feathers are few, and they only kinda look like feathers. They should be
# thicker, more clearly feathers, maybe even multicolored depending on the angel skin"). Five layers, like a
# real wing seen from behind: long primaries fanning from the wrist, secondaries along the arm, and three
# rows of coverts (greater, lesser, and little marginal ones along the leading edge) overlapping their
# bases. Every feather of a wing is one mesh (one draw call per wing), and the feather shader draws the
# quill, the barbs, the odd split in the vane and a downy base. Each skin has its own feather colours.
# Per vertex COLOR: r = which layer (0 coverts .. 1 primaries), g = a per-feather random number.
const WING_COLOURS := {
	# skin: [main, tip, quill]
	"natural": ["#fffdf6", "#ecc66e", "#c9a45a"], "pale": ["#fffdf8", "#e6d3a8", "#c8b48c"],
	"tan": ["#fbf6ee", "#b98c5e", "#9a7550"], "brown": ["#f6efe2", "#7c5a3a", "#6a4c30"],
	"dark": ["#f4f5f8", "#4c5670", "#3c4458"], "rose": ["#fff4f5", "#e488a0", "#c76c84"],
	"ghost": ["#f0f4ff", "#93aee0", "#7f97c4"], "gold": ["#fff3cf", "#d8941a", "#b07418"],
	"ocean": ["#f3f8ff", "#3b7bd0", "#2c5ea4"],
}

const FEATHER_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 main_col : source_color;
uniform vec3 tip_col : source_color;
uniform vec3 quill_col : source_color;
varying vec3 vc;
void vertex() { vc = COLOR.rgb; }
void fragment() {
	float x = UV.x;            // -1 .. 1 across the feather
	float y = UV.y;            // 0 at the root .. 1 at the tip
	float ax = abs(x);
	float tier = vc.r;
	float seed = vc.g;
	// a few splits in the vane, where the barbs have come apart
	float gy = fract(y * 5.0 + seed * 7.3 + step(0.0, x) * 0.41);
	if (ax > 0.5 && gy < 0.05 * (ax - 0.5) * 2.0 && y > 0.25) {
		discard;
	}
	// barbs: fine lines slanting out from the quill toward the tip, curving as they go; they melt into a soft sheen
	// with distance instead of turning into stripes (Ted, Dec 2: more detail on the feathers)
	float bp = y * 26.0 - pow(ax, 0.8) * 3.2 + seed * 3.0;
	float barb = fract(bp);
	float fw = fwidth(bp);
	float b = mix(smoothstep(0.0, 0.45, barb) * smoothstep(1.0, 0.7, barb), 0.55, smoothstep(0.25, 0.7, fw));
	float tipw = smoothstep(0.3, 1.0, y) * mix(0.25, 1.0, tier);
	vec3 col = mix(main_col, tip_col, tipw);
	col *= 0.93 + 0.12 * seed;                                     // no two feathers quite one shade
	col = mix(col, col * vec3(0.9, 0.88, 0.85), smoothstep(0.75, 1.0, ax) * 0.7);   // a soft outline round each
	// the flight feathers get faint bars across them
	col *= 1.0 - tier * 0.07 * smoothstep(0.3, 0.7, sin(y * 22.0 + seed * 6.0));
	col *= 0.9 + 0.1 * b;
	col *= mix(1.0, 0.86, smoothstep(0.55, 1.0, ax));   // the edges a touch darker, so feathers separate
	// the quill: a line down the middle, thinning toward the tip
	float q = 1.0 - smoothstep(0.035, 0.075, ax / max(1.0 - 0.75 * y, 0.05));
	col = mix(col, quill_col, q * 0.85);
	// downy, fluffy base
	col = mix(col, main_col, smoothstep(0.14, 0.0, y) * 0.6);
	col *= 1.0 - 0.18 * smoothstep(0.35, 0.0, y) * (1.0 - tier * 0.5);   // shaded where the next row overlaps it
	ALBEDO = col;
	ROUGHNESS = 0.78;
	SPECULAR = 0.3;
	RIM = 0.45;
	RIM_TINT = 0.4;
	BACKLIGHT = col * 0.3;
	EMISSION = main_col * 0.06;   // a faint holy glow
	// a little relief for the barbs and the quill
	float height = b * 0.0012 + q * 0.002;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	// (a wing turned edge-on as it beats: det goes to nothing and the bent normal could point anywhere, or be zero)
	vec3 bent = abs(det) * NORMAL - grad;
	NORMAL = dot(bent, bent) > 1e-24 && abs(det) > 1e-12 ? normalize(bent) : NORMAL;
}
"""


static func _angel_mat(skin: String) -> ShaderMaterial:
	var key := "angel_" + skin
	if not _wing_mats.has(key):
		var cols: Array = WING_COLOURS.get(skin, WING_COLOURS["natural"])
		if not _wing_mats.has("feather_shader"):
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(FEATHER_SHADER)
			_wing_mats["feather_shader"] = sh
		var m := ShaderMaterial.new()
		m.shader = _wing_mats["feather_shader"]
		m.set_shader_parameter("main_col", Color(cols[0]))
		m.set_shader_parameter("tip_col", Color(cols[1]))
		m.set_shader_parameter("quill_col", Color(cols[2]))
		_wing_mats[key] = m
	return _wing_mats[key]


# One feather's triangles, in its own space: the vane reaching up +Y (0..1), -1..1 across (x), cupped and
# with a raised quill, a narrow root and a rounded tip. [position, uv] per vertex, three per triangle.
static func _feather_tris(rows: int) -> Array:
	var cols := [-1.0, -0.5, 0.0, 0.5, 1.0]
	var grid := []
	for i in rows + 1:
		var t := 1.0 - pow(1.0 - float(i) / rows, 1.3)   # (rows closer together at the tip, to round it)
		var w := 0.5 * (0.4 + 0.6 * smoothstep(0.0, 0.22, t)) * sqrt(maxf(0.0, 1.0 - pow((t - 0.5) / 0.5, 6.0) * (1.0 if t > 0.5 else 0.0)))
		var row := []
		for x: float in cols:
			var z := -0.09 * w * x * x + 0.025 * (1.0 - absf(x)) * (1.0 - t)   # cupped, the quill standing proud
			row.append([Vector3(x * w, t, z), Vector2(x, t)])
		grid.append(row)
	var out := []
	for i in rows:
		for j in cols.size() - 1:
			var a: Array = grid[i][j]
			var b: Array = grid[i][j + 1]
			var c: Array = grid[i + 1][j + 1]
			var d: Array = grid[i + 1][j]
			out.append_array([a, b, c, a, c, d])
	return out


# The whole wing as one mesh (cached: every angel shares it). Right wing reaches +X; the left is mirrored.
static func _angel_wing_mesh(side: float) -> ArrayMesh:
	var key := "angel_mesh_%d_%d" % [int(side), Graphics.quality]
	if _wing_mats.has(key):
		return _wing_mats[key]
	var tris := _feather_tris([6, 8, 10][Graphics.quality])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shoulder := Vector3.ZERO
	var elbow := Vector3(0.42, 0.3, 0)
	var wrist := Vector3(0.95, 0.38, 0)
	var feathers := []   # [at, angle, length, width, depth, layer]
	# Primaries: from the wrist, fanning from out-and-up to straight down, the outer ones longest
	for i in 10:
		var k := float(i) / 9.0
		feathers.append([wrist.lerp(elbow, k * 0.45) + Vector3(0, -0.02 * k, 0), lerpf(-1.25, -2.65, k),
				lerpf(0.86, 0.66, absf(k - 0.25) * 1.3), 0.25, -0.004 * i, 1.0])
	# Secondaries: along the arm, hanging down and a little out
	for i in 11:
		var k := float(i) / 10.0
		feathers.append([elbow.lerp(shoulder, k * 0.9), lerpf(-2.7, -3.02, k), lerpf(0.66, 0.46, k), 0.25,
				-0.045 - 0.003 * i, 0.7])
	# Coverts, overlapping the bases so no gaps show: greater, lesser, then little marginals on the edge
	for row in 3:
		var n: int = [12, 12, 9][row]
		for i in n:
			var k := float(i) / (n - 1)
			var along := shoulder.lerp(wrist, k * [1.0, 0.95, 0.9][row])
			var lift: float = [-0.02, 0.07, 0.13][row]
			feathers.append([along + Vector3(0, lift, 0), lerpf(-2.7, -2.15, k), [0.36, 0.24, 0.14][row] * lerpf(1.0, 0.85, k),
					[0.21, 0.19, 0.16][row], -0.07 - 0.012 * row - 0.002 * i, [0.35, 0.15, 0.0][row]])
	var idx := 0
	for f in feathers:
		var basis := Basis(Vector3.BACK, f[1] * side).scaled(Vector3(f[3], f[2], f[3]))
		var at: Vector3 = f[0]
		var origin := Vector3(at.x * side, at.y, at.z + f[4])
		var seed := fposmod(sin(idx * 12.9898) * 43758.5453, 1.0)
		idx += 1
		for v in tris:
			var p: Vector3 = basis * (v[0] as Vector3)
			st.set_color(Color(f[5], seed, 0.0))
			st.set_uv(v[1])
			st.add_vertex(origin + p)
	st.generate_normals()
	var mesh := st.commit()
	# its joints, so it folds and beats (wing_motion.gd): the primaries fan from the wrist, so the hand is short
	WingMotion.tag(mesh, WingMotion.feathered(shoulder, elbow, wrist, wrist + Vector3(0.22, -0.04, 0.0)))
	_wing_mats[key] = mesh
	return mesh


static func _angel_wing(wing: Node3D, side: float, skin: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Feathers"
	mi.mesh = _angel_wing_mesh(side)
	mi.material_override = _angel_mat(skin)
	wing.add_child(mi)


# The transform from `n`'s space to `root`'s (n a descendant of root).
static func _to_root(n: Node, root: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at := n
	while at != null and at != root:
		if at is Node3D:
			xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


# A demon wing: a bat / dragon wing grown from the back (demon_wings.gd; Ted, Nov 27: the old one was
# "kite material and bike-spokes").
static func _demon_wing(wing: Node3D, side: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Wing"
	mi.mesh = DemonWings.mesh(side)
	var mats: Array = DemonWings.materials()
	mi.set_surface_override_material(0, mats[0])
	mi.set_surface_override_material(1, mats[1])
	wing.add_child(mi)
