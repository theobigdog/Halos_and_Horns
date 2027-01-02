# Ted, Nov 26 playtest: the game froze for up to a second the first time someone stomped, flung Hellfire or
# threw a Vacuum Orb (as a guest, and the orb for the host too). The first use of each effect made its sounds
# right then (synthesized in code: the orb's four take about half a second together, Hellfire's about 0.2 s)
# and compiled its shaders on the spot. Now:
#   sounds():          makes all those sounds in the background while the game starts up
#   shaders(camera):   draws every effect shader once, tiny, just in front of the camera for a few frames
#                      when a player's camera appears, so the graphics card has them all ready
extends RefCounted

const Effects = preload("res://scripts/effects.gd")
const Fire = preload("res://scripts/fire.gd")
const Vortex = preload("res://scripts/vortex.gd")
const Projectile = preload("res://scripts/projectile.gd")
const FireSounds = preload("res://scripts/fire_sounds.gd")
const StompSounds = preload("res://scripts/stomp_sounds.gd")
const BlessingSounds = preload("res://scripts/blessing_sounds.gd")
const Blessings = preload("res://scripts/blessings.gd")
const OffMain = preload("res://scripts/off_main.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
const Sfx = preload("res://scripts/sfx.gd")

const VORTEX_SHADERS := ["core", "debris", "ground", "halo", "shell", "streak"]

static var _sounds_started := false
static var _kept := {}


# The smite's deep church bell. (Made at the first smite, it stopped everybody's game for a fifth of a second: Dec 22.)
static func smite_bell() -> AudioStreamWAV:
	if not _kept.has("smite"):
		_kept["smite"] = _make_smite_bell()
	return _kept["smite"]


static func _make_smite_bell() -> AudioStreamWAV:
	return Sfx.tone([[131.0, 1.0], [262.0, 0.7], [330.0, 0.35], [392.0, 0.45], [523.0, 0.3], [698.0, 0.15]],
			2.6, 0.5, 0.004, 4.0, 0.25, 0.985)


static func sounds() -> void:
	if _sounds_started:
		return
	_sounds_started = true
	var kinds: Array = Blessings.names() + ["book", "vacuum"]
	if not "sara_pixie" in kinds:
		kinds.append("sara_pixie")   # (Pixie Dust: a blessing not in the everyday list)
	preload("res://scripts/bg_tasks.gd").add(func():
		for f in Sfx.FILES:   # (these keep themselves, and may be read from any thread)
			Sfx.file(f)
		# (only the pure _make functions run here; the caches are filled back on the main thread)
		var made := []
		made.append([FireSounds._cache, "whoosh", FireSounds._make_whoosh()])
		made.append([StompSounds._cache, 0, StompSounds._make(0.0, 0)])
		for k in kinds:
			made.append([BlessingSounds._cache, "impact_" + k, BlessingSounds._make_impact(k)])
			made.append([BlessingSounds._cache, "throw_" + k, BlessingSounds._make_throw(k)])
		made.append([_kept, "smite", _make_smite_bell()])
		_store.call_deferred(made))


static func _store(made: Array) -> void:
	for m in made:
		var cache: Dictionary = m[0]
		if not cache.has(m[1]):
			cache[m[1]] = m[2]


# What a round draws whatever map it is on: skills, blessings, blasts.
static func _round_materials() -> Array:
	var mats := []
	for key in Effects.SHADERS:
		mats.append(Effects._mat(key))
	mats.append(Fire._shader("core", Fire.CORE_SHADER))
	mats.append(Fire._shader("dome", Fire.DOME_SHADER))
	mats.append(Fire._shader("body", Fire.BODY_SHADER))
	mats.append(Fire._shader("ember", Fire.EMBER_SHADER))
	mats.append(Fire._shader("tongue", Fire.TONGUE_SHADER))
	for name in VORTEX_SHADERS:
		if not Vortex._shaders.has(name):
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(Vortex._code(name))
			Vortex._shaders[name] = sh
		var m := ShaderMaterial.new()
		m.shader = Vortex._shaders[name]
		mats.append(m)
	var sprite := ShaderMaterial.new()
	sprite.shader = Projectile._shader("sprite", Projectile.SPRITE_SHADER)
	mats.append(sprite)
	var ribbon := ShaderMaterial.new()
	ribbon.shader = Projectile._shader("ribbon", Projectile.RIBBON_SHADER)
	mats.append(ribbon)
	# (a rocket prop bursting is the first firework some rounds ever draw: map_fx.gd, both of its blends)
	var map_fx = load("res://scripts/map_fx.gd")
	mats.append(map_fx.material("fireworks"))
	mats.append(map_fx.material("smoke"))
	return mats


# Everything. (What stands on a map is drawn with the map, behind its own loading screen: main._draw_ahead. Those here are for what
# comes later: a guest's map, a piece picked in Creative, a thing switched on with E.)
static func _materials() -> Array:
	var mats := _round_materials()
	# (eyes in the hell garden's bushes and hedges, little wings and halos in heaven's: peepers.gd)
	mats.append(load("res://scripts/peepers.gd").material())
	mats.append_array(load("res://scripts/look_layer.gd").materials())   # (what the Mossy, Charred, Icy and Bloodstained looks lay on a piece: Dec 24)
	# (the Plague Doctor's censer smoke: drawn by every copy of that skin from the first frame it moves)
	mats.append(load("res://scripts/tall/plague_doctor_censer.gd").smoke_material())
	# (Jess's fire, snorted out of her nose every few seconds: jess_head.gd)
	mats.append(load("res://scripts/tall/jess_head.gd").fire_material())
	# (three crowns' own effects: the dragon horns' smoke rings, the magma horns' drops, the mirror ball halo's spots: Dec 28)
	mats.append_array([load("res://scripts/tall/infernal_dragon_head.gd").smoke_material(), load("res://scripts/tall/magma_golem_head.gd").drop_material(),
			load("res://scripts/tall/disco_angel_halo.gd").spot_material()])
	mats.append_array(load("res://scripts/tall/theo_demon.gd").materials())   # (The Griefer's coat, face, horns, cat and wings)
	for set_file in ["cadet_angel", "cadet_demon"]:   # (The Oddest Cadets: suit, helmet and its visor, crown, wings: Dec 26)
		mats.append_array(load("res://scripts/tall/%s.gd" % set_file).materials())
	# (town buildings' window insides: one shader for every room kind, Dec 13)
	mats.append(load("res://scripts/town_windows.gd").inside_material())
	mats.append_array(load("res://scripts/rooftop_units.gd").materials())   # (the town roofs' air conditioners: Dec 21)
	mats.append(load("res://scripts/privacy_fence.gd").material("0|ffffff|0,0,0|1"))   # (the privacy fence's wood, one shader for all five: Dec 22)
	mats.append_array(load("res://scripts/village_street.gd").materials())   # (the medieval signs and wagons: Dec 29)
	mats.append(load("res://scripts/finish_tent.gd").material(0))   # (the tent's cloth, cord, wood and gilt: one shader, Dec 23)
	mats.append_array([load("res://scripts/privacy_gate.gd").material(0), load("res://scripts/privacy_gate.gd").iron_material()])   # (the privacy fence's gates)
	# (the Demon School's flying aeroplanes, their smoke, the chalk outline and the burning runes)
	var school_extras = load("res://scripts/demon_school_extras.gd")
	for n in ["xs_planes", "xs_smoke", "xs_chalk", "xs_plaster", "xs_tongue", "xs_rune"]:
		mats.append(school_extras.material(n, false, true))
	var angel_extras = load("res://scripts/angel_school_extras.gd")   # (the angel school's fliers and holy book)
	for n in ["ax_fly", "ax_cloud", "ax_book"]:
		mats.append(angel_extras.material(n, false, true))
	var classroom = load("res://scripts/classroom.gd")   # (the angel school's page edges, pot soil, crepe borders, ring-toss board)
	for n in ["pages", "soil", "border", "toss", "tex_spines", "tex_papers"]:   # (Dec 14: the books' titles, the pupils' and teacher's sheets)
		mats.append(classroom.material(n, false))
	mats.append_array(load("res://scripts/angel_school_fliers.gd").materials())   # (Dec 14: the fliers' arrows, bolts and sparkles)
	var store = load("res://scripts/music_store.gd")   # (the music store's DJ booth and its orange neon)
	for n in ["dj_vinyl", "dj_strobe", "dj_led", "dj_screen", "dj_slip", "neon_orange"]:
		mats.append(store._mat(n))
	# (the Demon Store's potions: glass, brew, label and eye shaders, first seen when a jar comes into view)
	var potions = load("res://scripts/potion_props.gd")
	for id in ["potion_eye_jar", "potion_test_tubes"]:
		var n: Node3D = potions.make(id)
		_potion_mats(n, mats)
		n.free()
	var brew = load("res://scripts/demon_store_brew.gd")   # (the Demon Store's stirred cauldron, its bubbles and their rings)
	for n in brew.BUCKETS:
		mats.append(brew.material(n))
	# (Dec 23: what is on show in the shops and the market's bins: pastries, produce, trinkets, the clear glass over them)
	mats.append_array(load("res://scripts/display_goods.gd").materials())
	mats.append(load("res://scripts/display_produce.gd").material())
	mats.append(load("res://scripts/display_curios.gd").material())
	for n in ["mx_halo", "mx_tag", "mx_ink"]:   # (Dec 14: haloes and horns for sale behind both corner-store counters)
		mats.append(load("res://scripts/merch_display.gd").material(n))
	# (Dec 10 night: the demon bus's exhaust flames, the Tavern tap's beer and puddle)
	mats.append(load("res://scripts/school_buses.gd").flame_mat())
	mats.append(load("res://scripts/refined_village_a.gd")._mat("beer"))
	# (the jack-o'-lanterns lit with E: their glowing flesh, wax and flame, Dec 9 night: graveyard_small.gd)
	var gy_small = load("res://scripts/graveyard_small.gd")
	for b in ["flesh_lit", "wax_lit", "flame"]:
		mats.append(gy_small.material(b))
	# (Dec 10: the mirror balls' tiles, the dance floor's panels, the cabin logs' wood and the sandbox's sand)
	mats.append(load("res://scripts/disco.gd").mirror_material(Color.WHITE, true))
	mats.append(load("res://scripts/disco.gd").mirror_material(Color.WHITE, false))
	mats.append(load("res://scripts/dance_floor.gd").material(0))
	mats.append(load("res://scripts/log_cabin.gd").material(0))
	mats.append(load("res://scripts/sandbox_props.gd").material("sand"))
	mats.append(load("res://scripts/refined_village_a.gd")._mat("coal"))   # (the smithy's coal bed: Dec 13)
	mats.append(load("res://scripts/house_townhouse.gd")._fire_mat())   # (the townhouse fires: Dec 13)
	mats.append_array(load("res://scripts/volley_net.gd").materials())   # (volleyball nets and their courts: Dec 22)
	mats.append_array(load("res://scripts/net_courts.gd").materials())   # (tennis, badminton, pickleball, table tennis: Dec 25)
	mats.append_array(load("res://scripts/hot_tub.gd").materials())   # (the hot tub: Dec 25)
	mats.append_array(load("res://scripts/mover_geo.gd").materials())   # (the conveyor belt and the big wheel, each look: Dec 25)
	mats.append_array(load("res://scripts/conveyor_model.gd").materials())   # (the belt's plates and works)
	mats.append_array(load("res://scripts/ale_tankard.gd").materials())   # (the tankard: its pewter, the foam, the foam that runs over: Dec 28)
	mats.append_array(load("res://scripts/sandcastle.gd").materials())   # (a sandcastle giving way: Dec 25)
	mats.append_array(load("res://scripts/flat_tv.gd").materials())   # (the TV's shows: Dec 25)
	mats.append_array(load("res://scripts/electronics_look.gd").materials())   # (the electronics' cases, lights, glass and screens: Dec 26)
	mats.append_array(load("res://scripts/clock_props.gd").materials())   # (the clocks' dials: Dec 26)
	mats.append_array(load("res://scripts/toy_props.gd").materials())   # (the toy chest and train: Dec 27)
	mats.append_array(load("res://scripts/household_props_look.gd").materials())   # (cloth, wood, suds: Dec 27)
	mats.append_array(load("res://scripts/propane_prop.gd").materials())   # (the propane tank: Dec 27)
	mats.append_array(load("res://scripts/coffee_props_kit.gd").materials())   # (the shop props' steam, beans, foam and printed sheet: Dec 27)
	mats.append_array(load("res://scripts/pickle_prop.gd").materials())   # (the pickle's skin: Dec 27)
	mats.append_array(load("res://scripts/rope_coil.gd").materials())   # (the coil of laid rope: Dec 27)
	mats.append_array(load("res://scripts/blanket_props.gd").materials())   # (the blankets' patterns: Dec 27)
	mats.append_array(load("res://scripts/sticker_props.gd").materials())   # (the stickers: Dec 27)
	mats.append_array(load("res://scripts/finish2_b9.gd").materials())   # (upper walls, ceilings, hanging lamps: Dec 24)
	mats.append(load("res://scripts/finish2_b12.gd").thatch())   # (the straw roofs: Dec 24)
	mats.append(load("res://scripts/finish2_b12.gd").dump_material())   # (the open dumpster: Dec 24)
	mats.append_array(load("res://scripts/finish2_b12s.gd").materials())   # (the backs of the shops: Dec 24)
	mats.append_array(load("res://scripts/haven_scenery.gd").materials())   # (the Heavenly countryside scenery: Dec 26)
	mats.append_array(load("res://scripts/firepit.gd").materials())   # (the backyard fire pits: Dec 22)
	mats.append_array(load("res://scripts/holy_lights.gd").materials())   # (heavenly and hellish lights: Dec 13)
	mats.append_array(load("res://scripts/wayside_shrine.gd").materials())   # (the wayside shrine, Dec 13)
	mats.append_array(load("res://scripts/cloud_houses.gd").materials())   # (the cloud houses, Dec 13)
	mats.append(load("res://scripts/cobweb.gd").material())   # (cobwebs on the Hellish buildings, Dec 20)
	for n in ["clay", "soil", "zinc"]:   # (flower pots and their soil, Dec 20)
		mats.append(load("res://scripts/potting.gd").material(n))
	mats.append_array(load("res://scripts/brimstone_forge.gd").materials())   # (the brimstone forge, Dec 13)
	mats.append_array(load("res://scripts/pearly_checkpoint.gd").materials())   # (the Pearly Gates checkpoint, Dec 13)
	mats.append_array(load("res://scripts/hell_gate.gd").materials())   # (the Gate to Hell, Dec 20)
	mats.append_array(load("res://scripts/bookshelves.gd").materials())   # (Dec 20)
	mats.append_array(load("res://scripts/paintings.gd").materials())   # (a painting's canvas: Dec 21)
	mats.append_array(load("res://scripts/butcher_shop.gd").materials())   # (its display glass: Dec 23)
	mats.append_array(load("res://scripts/fine_kit.gd").materials())   # (food, bottles, tableware close up: Dec 20)
	mats.append(load("res://scripts/fine_kit.gd").material("x_cloth"))   # (cloth, straw, rope, clay: medieval_props.gd, Dec 21: the same shader)
	mats.append(load("res://scripts/finish_banners.gd").rim("blue"))   # (the line round a flag you're about to become: Dec 26)
	mats.append(load("res://scripts/tool_props.gd").material("x_label"))   # (the tools' print: Dec 20)
	mats.append(load("res://scripts/extra_props.gd")._keg_mark()[1])   # (the powder keg's three brushed X's, Dec 21)
	mats.append(load("res://scripts/tall/eq_halo.gd").material())   # (DJ Sqrltail_'s equalizer halo, Dec 13)
	mats.append_array(load("res://scripts/crooked_crypt.gd").materials())   # (the crooked crypt, Dec 13)
	for n in ["lawn", "soil", "leaf", "snow"]:   # (the monastery cloister, Dec 13)
		mats.append(load("res://scripts/cloister.gd").material(n))
	for n in ["lm_suds", "lm_glow", "lm_decal", "lm_brick", "lm_brick_clean"]:   # (the laundromat, Dec 13; far brick Dec 14)
		mats.append(load("res://scripts/laundromat.gd").material(n))
	mats.append_array(load("res://scripts/lighthouse.gd").materials())   # (the lighthouse, Dec 13)
	mats.append_array(load("res://scripts/darkhouse.gd").materials())   # (the darkhouse and its beams, Dec 15)
	for n in ["hc_steam", "hc_glow", "hc_cloud"]:   # (the halo café, Dec 13)
		mats.append(load("res://scripts/halo_cafe.gd").material(n))
	mats.append(load("res://scripts/finish2_b10.gd").material("b10_cloud"))   # (soft clouds indoors, Dec 23)
	mats.append_array(load("res://scripts/gallows_stocks.gd").materials())   # (gallows, stocks, gibbet cage, Dec 13)
	mats.append_array(load("res://scripts/bone_bridge.gd").materials())   # (the bone bridge and lava moat, Dec 13)
	mats.append_array(load("res://scripts/swamp_pieces.gd").materials())   # (the lava swamp's bone and burnt bark, Dec 22)
	mats.append_array(load("res://scripts/tree_of_life.gd").materials())   # (the Tree of Life and the Qliphoth, Dec 13)
	mats.append_array(load("res://scripts/ash_stone.gd").materials())   # (the ash daylight pieces, Dec 22)
	for n in ["finish2_b19", "finish2_b19_built", "finish2_b19_weather", "finish2_b19_cloud"]:   # (Dec 24: bare trees; the gallows' woods, the glass customs hall; snow, ivy, moss; cloud banks)
		mats.append_array(load("res://scripts/%s.gd" % n).materials())
	for n in ["winter_pieces", "neon_signs", "wet_street", "snow_caps", "snowed_look", "log_lodge", "day_pieces", "beach_props", "lost_props"]:   # (Dec 23)
		mats.append_array(load("res://scripts/%s.gd" % n).materials())
	mats.append_array(load("res://scripts/undercroft_pieces.gd").materials())   # (the dungeon map's stone, bottles, hearth, Dec 23)
	mats.append_array(load("res://scripts/well_done_pieces.gd").materials())   # (the restaurant map's brick, copper, frost, glowing brick, velvet, Dec 25)
	mats.append_array(load("res://scripts/museum_pieces.gd").materials())   # (the museum map's walls, dome glass, bones, panes, Dec 25)
	mats.append_array(load("res://scripts/funfair_pieces.gd").materials())   # (the funfair map's canvas and painted boards, Dec 26)
	mats.append_array(load("res://scripts/office_pieces.gd").materials())   # (the waiting rooms' walls, floors, ceilings, panes, Dec 26)
	mats.append_array(load("res://scripts/halo_works_pieces.gd").materials())   # (the factory map's tile, panes, grating, molten gold, Dec 26)
	mats.append_array(load("res://scripts/choir_shaders.gd").materials())   # (the opera house map's velvet, felt, paper, painted sky, Dec 26)
	mats.append_array(load("res://scripts/choir_organ_shaders.gd").materials())   # (its Great Organ's pipes, gilt and wood, Dec 27)
	mats.append_array(load("res://scripts/choir_props.gd").materials())   # (its sheet music, stickers and striped box, Dec 26)
	mats.append_array(load("res://scripts/lost_pieces.gd").materials())   # (the lost-property map's boards, concrete, noon in a pane, socks, Dec 26)
	mats.append_array(load("res://scripts/sky_pieces.gd").materials())   # (cloud steps, ember vents, Jan 1)
	mats.append_array(load("res://scripts/acre_pieces.gd").materials())   # (the graveyard map's lamp glass and falling leaves, Dec 23)
	for n in ["pw_neon", "pw_haze", "pw_soot"]:   # (the pawn shop, Dec 13)
		mats.append(load("res://scripts/pawn_shop.gd").material(n))
	var cshop: GDScript = load("res://scripts/computer_shop.gd")   # (the computer shop's screens, LEDs and firewall: Dec 13)
	for n in ["cs_screen", "cs_led", "cs_flame", "cs_solar"]:   # (cs_solar: the roof's panels, Dec 14)
		mats.append(cshop.material(n))
	var disco: GDScript = load("res://scripts/disco.gd")   # (the mirror ball's E action: Dec 13)
	mats.append(disco.spin_material())
	var stars: MultiMeshInstance3D = disco.sparkle_stars(0.3)
	mats.append(stars.material_override)
	stars.free()
	mats.append_array(load("res://scripts/tall/theo_angel_mat.gd").materials())   # (the Master Crafter's cloth, metal, wings, cat, and the current in his halo, Dec 23, 28)
	return mats


static func _potion_mats(n: Node, mats: Array) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.material_override != null and not mats.has(mi.material_override):
			mats.append(mi.material_override)
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i)
				if m != null and not mats.has(m):
					mats.append(m)
	for c in n.get_children():
		_potion_mats(c, mats)


# The scripts whose materials are drawn below (each load() in _materials and _draw_all): compiled on a loader thread
# first, so the menus don't stop while ~45 building and effect scripts compile. One left out of this list still works,
# it just compiles on the main thread when its turn comes.
const WARM_SCRIPTS := [
	"res://scripts/ash_stone.gd",
	"res://scripts/angel_school_extras.gd",
	"res://scripts/angel_school_fliers.gd",
	"res://scripts/big_wheel_model.gd",
	"res://scripts/bone_bridge.gd",
	"res://scripts/bookshelves.gd",
	"res://scripts/brimstone_forge.gd",
	"res://scripts/classroom.gd",
	"res://scripts/cloister.gd",
	"res://scripts/cloud_houses.gd",
	"res://scripts/computer_shop.gd",
	"res://scripts/conveyor_model.gd",
	"res://scripts/crooked_crypt.gd",
	"res://scripts/dance_floor.gd",
	"res://scripts/darkhouse.gd",
	"res://scripts/darkhouse_gloom.gd",
	"res://scripts/demon_school_extras.gd",
	"res://scripts/demon_store_brew.gd",
	"res://scripts/disco.gd",
	"res://scripts/flame_fx.gd",
	"res://scripts/finish2_b19.gd",
	"res://scripts/finish2_b9.gd",
	"res://scripts/finish2_b19_built.gd",
	"res://scripts/finish2_b19_weather.gd",
	"res://scripts/finish2_b19_cloud.gd",
	"res://scripts/gallows_stocks.gd",
	"res://scripts/outhouse.gd",
	"res://scripts/graveyard_small.gd",
	"res://scripts/halo_cafe.gd",
	"res://scripts/hell_gate.gd",
	"res://scripts/holy_lights.gd",
	"res://scripts/house_townhouse.gd",
	"res://scripts/laundromat.gd",
	"res://scripts/lighthouse.gd",
	"res://scripts/log_cabin.gd",
	"res://scripts/map_fx.gd",
	"res://scripts/merch_display.gd",
	"res://scripts/music_store.gd",
	"res://scripts/neutralize_fx.gd",
	"res://scripts/pawn_shop.gd",
	"res://scripts/peepers.gd",
	"res://scripts/pearly_checkpoint.gd",
	"res://scripts/potion_props.gd",
	"res://scripts/refined_village_a.gd",
	"res://scripts/sandbox_props.gd",
	"res://scripts/school_buses.gd",
	"res://scripts/swamp_pieces.gd",
	"res://scripts/tall/eq_halo.gd",
	"res://scripts/tall/jess_head.gd",
	"res://scripts/tall/plague_doctor_censer.gd",
	"res://scripts/town_windows.gd",
	"res://scripts/transform_fx.gd",
	"res://scripts/tree_of_life.gd",
	"res://scripts/wayside_shrine.gd",
	"res://scripts/snow_caps.gd",
	"res://scripts/snowed_look.gd",
	"res://scripts/wet_street.gd",
	"res://scripts/winter_pieces.gd",
	"res://scripts/log_lodge.gd",
	"res://scripts/day_pieces.gd",
	"res://scripts/glory_dome.gd",
	"res://scripts/cascade.gd",
	"res://scripts/water_deep.gd",
	"res://scripts/marble_garden.gd",
	"res://scripts/cumulus.gd",
	"res://scripts/beach_pieces.gd",
	"res://scripts/beach_foam.gd",
	"res://scripts/resort_hotel.gd",
	"res://scripts/beach_bar.gd",
	"res://scripts/beach_props.gd",
	"res://scripts/lost_props.gd",
	"res://scripts/everything_must_go_pieces.gd",
	"res://scripts/neon_signs.gd",
	"res://scripts/undercroft_pieces.gd",
	"res://scripts/acre_heights.gd",
	"res://scripts/realm_pages.gd",
	"res://scripts/vote_screen.gd",
	"res://scripts/well_done_pieces.gd",
	"res://scripts/museum_pieces.gd",
	"res://scripts/funfair_pieces.gd",
	"res://scripts/office_pieces.gd",
	"res://scripts/halo_works_pieces.gd",
	"res://scripts/choir_pieces.gd",
	"res://scripts/choir_props.gd",
	"res://scripts/lost_pieces.gd",
	"res://scripts/acre_pieces.gd",
	"res://scripts/sky_pieces.gd",
	"res://scripts/stair_pieces.gd",
	"res://scripts/dragon_breath.gd",
	"res://scripts/foam_spray.gd",
	"res://scripts/set_auras.gd",
	"res://scripts/tall/drip_fx.gd",
	"res://scripts/tall/frost_trail.gd",
	"res://scripts/tall/rainbow_trail.gd",
	"res://scripts/tutorial_card.gd",   # (the Tutorials: the first lesson opened compiled all of this, half a second)
	"res://scripts/tutorial_cherub.gd",
	"res://scripts/tutorial_dash.gd",
	"res://scripts/tutorial_fast_hatred.gd",
	"res://scripts/tutorial_fear.gd",
	"res://scripts/tutorial_fire.gd",
	"res://scripts/tutorial_fire_burst.gd",
	"res://scripts/tutorial_fly.gd",
	"res://scripts/tutorial_guise.gd",
	"res://scripts/tutorial_heal.gd",
	"res://scripts/tutorial_kick.gd",
	"res://scripts/tutorial_leap.gd",
	"res://scripts/tutorial_minion.gd",
	"res://scripts/tutorial_neutralize.gd",
	"res://scripts/tutorial_pour.gd",
	"res://scripts/tutorial_powder.gd",
	"res://scripts/tutorial_quick_run.gd",
	"res://scripts/tutorial_quick_skills.gd",
	"res://scripts/tutorial_quick_throw.gd",
	"res://scripts/tutorial_round_angel.gd",
	"res://scripts/tutorial_round_demon.gd",
	"res://scripts/tutorial_scripture.gd",
	"res://scripts/tutorial_sense.gd",
	"res://scripts/tutorial_teleport.gd",
	"res://scripts/tutorial_vacuum.gd",
	"res://scripts/tutorial_vanish.gd",
	"res://scripts/tutorial_word.gd",
]
static var _shaders_started := false
static var loading := false   # (its scripts loading on other threads: main.close_game waits for them)
static var busy := true            # not everything a round needs has been drawn once (a first start's loading screen waits for that, a while)
const QUIET_MS := 2500             # (first guesses) nobody has touched anything for this long before one of the round's is drawn...
const LONG_QUIET_MS := 10000       # ...and for this long before one of the rest
const REST_MS := 60                # between two of them, and four times as long as the last one took: the menu comes first
static var _view: SubViewport
static var _cam: Camera3D
static var _main: Node


# Every effect shader drawn once, unseen, so the graphics card has them all ready before a round needs one, in a 16 px view of its own.
# (Dec 17, RL "it took even longer to load the game": this ran in the middle of the loading screen. Then it ran in the menus as soon as
# the game was up, all of it at once: 250 shaders' pipelines on every core, and the title stood still or crawled for the
# first minute, and Practice pressed meanwhile waited 30 s for it. Dec 25, Ted: "so slow that you have to sit and wait".)
# Now one at a time, each only when the one before it is through and the menu is quiet; what a round needs first, then the rest. A round
# begun before that makes what is missing as it comes: a few hundredths of a second with last run's pipelines on disk.
static func shaders(camera: Camera3D) -> void:
	if camera == null or DisplayServer.get_name() == "headless" or _shaders_started:
		return
	_shaders_started = true
	var tree := camera.get_tree()
	var main = tree.get_first_node_in_group("main_game")
	_main = main
	if main != null and not bool(main.get("booted")):
		await main.boot_done
	while main != null and not _with_the_map() and (_not_now() or not FirstDraw.under_screen and (main.map_pending() or main._map_screen != null or main.title_screen != null and not main.title_screen.built() and not main.title_screen.paused())):
		await tree.process_frame   # (the title's set and the map first: one lot of new pipelines at a time)
	_view = SubViewport.new()
	_view.name = "FxFirstDraw"
	_view.size = Vector2i(16, 16)
	_view.own_world_3d = true
	load("res://scripts/graphics.gd").as_the_game(_view)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED if _with_the_map() else SubViewport.UPDATE_ALWAYS
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.shadow_enabled = true
	_view.add_child(sun)
	_cam = Camera3D.new()
	_view.add_child(_cam)
	_cam.current = true
	tree.root.add_child(_view)
	var t := Time.get_ticks_msec()
	await _draw_round()
	busy = false
	print("[fx] what every round draws has been drawn once, out of sight (over %d ms)" % (Time.get_ticks_msec() - t))
	for path in WARM_SCRIPTS:
		await _turn(LONG_QUIET_MS)
		loading = true   # (one at a time: all of them at once took every core)
		ResourceLoader.load_threaded_request(path)
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(path)   # (hands it over: load() finds it in the cache from now on)
		loading = false
	await _tutorial(tree)
	await _realm_map(tree)
	t = Time.get_ticks_msec()
	await _draw_rest()
	print("[fx] every effect drawn once, out of sight (over %d ms, in quiet moments of the menus)" % (Time.get_ticks_msec() - t))
	await tree.process_frame
	_view.queue_free()


# A map is going into the world behind the loading screen, or hasn't been drawn once yet. Nothing is drawn here meanwhile: a picture of any
# view, however small, first asks for the pipelines of everything new in every world, and the one effect in it then waited behind the
# whole map's: 16 to 22 s in one frame, the loading screen with it (Last Call on a new PC, Dec 29).
static func _held() -> bool:
	return is_instance_valid(_main) and _main.map_going_in() or _not_now()


# ...or it is still coming, look by look, while somebody plays (plain_first.gd). An effect he sees meanwhile is met there. Then nothing new is even made here: the engine would ask at once.
static func _not_now() -> bool:
	return is_instance_valid(_main) and (_main.PlainFirst.begun or _main.PlainFirst.busy)


# ...on a PC that has none of the effects either, in a round: what a round draws is put into the view all the same, and plain_first.gd asks for it in its turn, between the map's own looks. In
# the menu it was too late: a demon's fire can come at any moment, and wasn't to be seen for the first two seconds.
static func _with_the_map() -> bool:
	return busy and FirstDraw.bare and is_instance_valid(_main) and _main.PlainFirst.busy and not _main.PlainFirst.begun and _main.state != _main.State.LOBBY


# Somebody plays: what was begun in the menu stops where it is and goes on there. (A lot that was on its way went on being shown, thing by thing, and the next one was made: with the graphics just
# set to High a round's first second stood still for 1.2 s. Dec 31)
static func _in_round() -> bool:
	return is_instance_valid(_main) and _main.state != _main.State.LOBBY and not FirstDraw.under_screen


# Waits till nobody minds (not at all behind a loading screen, nor with a map's own).
static func _turn(quiet: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var bb: GDScript = load("res://scripts/body_builder.gd")
	while BgTasks.stopping or not _with_the_map() and (_held() or not FirstDraw.under_screen and (not bb.predraw_ok or Time.get_ticks_msec() - int(bb.last_input_ms) < quiet or bb.busy() > 0)):
		await tree.process_frame


# One thing: in the view but not shown while its pipelines are made, then drawn, then gone. (Dec 30: on a graphics card that has to make everything some of them
# at once. Behind a loading screen each on its own stood in line behind the map's; in the menu it was one a second for minutes, the processor idle.)
const LOT := 12
const LOT_IN_MENU := 32
static var _lot: Array[Node3D] = []
static var at_it := false          # a lot is being drawn just now
static func _one(n: Node3D, quiet: int) -> void:
	# (into the scene before any waiting: the game can close meanwhile, and a node left over then crashes it: main._free_unplaced)
	if n.get_parent() == null:
		_cam.add_child(n)
		n.position = Vector3(0, 0, -0.3)
	FirstDraw.hide(n)
	_lot.append(n)
	if _with_the_map():
		await (Engine.get_main_loop() as SceneTree).process_frame   # (one a frame)
		return
	if FirstDraw.bare:
		FirstDraw.watch()
	if _lot.size() >= (LOT if FirstDraw.under_screen else LOT_IN_MENU) or not FirstDraw.bare:
		await _draw_lot(quiet)
	while not _with_the_map() and (_not_now() or _in_round()):   # (once a round is on these come with its map after all, and `_not_now` stays true till they are through)
		await (Engine.get_main_loop() as SceneTree).process_frame


static func _draw_lot(quiet: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	while _with_the_map():
		if not _lot.any(func(n): return is_instance_valid(n) and _main.PlainFirst.is_plain(n)):   # (all of it is there)
			for n in _lot:
				if is_instance_valid(n):
					n.queue_free()
			_lot.clear()
			return
		await tree.process_frame
	await _turn(quiet)
	at_it = true
	var t := Time.get_ticks_msec()
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 2:
		await tree.process_frame   # (asked for as it is first drawn round)
	if FirstDraw.watching():
		await FirstDraw.settle(null)
	else:
		var id := BgTasks.add(func(): pass, "pipelines caught up")
		while not WorkerThreadPool.is_task_completed(id):
			await tree.process_frame
	var parts: Array = []
	for n in _lot:
		if is_instance_valid(n):
			parts.append_array(FirstDraw.parts(n))
	var as_set := FirstDraw._set_up(null)
	var drawn := FirstDraw.numbers_of(parts)
	for g in parts:
		if _held() or _in_round():
			_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
			if not _with_the_map():
				await _turn(quiet)
			_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if _with_the_map():   # (a round has begun: all of these were asked for, and need not be shown)
			break
		if is_instance_valid(g):   # (a short effect may be over by now: the error ended all of this for good, and nothing after it was drawn ahead. Dec 31)
			FirstDraw._show(g)
		if not FirstDraw.under_screen:
			await tree.process_frame
	for i in 0 if _with_the_map() else 2:
		await tree.process_frame
	if not _with_the_map() and FirstDraw._set_up(null) == as_set:   # (this PC has them now. Till Dec 31 nobody said so, and every round's start was taken for one on a new PC)
		for its: int in drawn:
			FirstDraw._note(its)
	for n in _lot:
		if is_instance_valid(n):
			n.queue_free()
	_lot.clear()
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	at_it = false
	if not FirstDraw.under_screen and not FirstDraw.bare:
		await tree.create_timer(maxi(REST_MS, 4 * (Time.get_ticks_msec() - t)) / 1000.0).timeout


static func _dot(m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _quad()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0   # (some move their vertices in the shader: keep them drawn anyway)
	return mi


static func _quad() -> QuadMesh:
	if not _kept.has("quad"):
		_kept["quad"] = QuadMesh.new()
		_kept["quad"].size = Vector2.ONE * 0.002
	return _kept["quad"]


# What any round may draw.
static func _draw_round() -> void:
	# (the materials on a worker, and the textures made in code too: small, but no reason to make them mid-fight)
	var mats: Array = await OffMain.run(func():
		Fire._scorch_textures()
		Effects._scorch_tex()
		return _round_materials(), "effects")
	for m in mats:
		await _one(_dot(m), QUIET_MS)
	# The shared flame (flame_fx.gd, Dec 14: every prop's and building's fire): its own vertex layout (UV2, COLOR),
	# so drawn on a real flame mesh, once per palette, not on the quad.
	var flame_fx: GDScript = load("res://scripts/flame_fx.gd")
	for m in flame_fx.materials():
		var fl: MeshInstance3D = flame_fx.flame_node(0.002, 0.0005, 0.1, "fire")
		fl.material_override = m
		await _one(fl, QUIET_MS)
	# One of every thing that gets thrown, really built and held still, tiny, in front of the camera. (Ted,
	# Nov 28: the first Vacuum Orb of a game still froze it. The orb's own shader, the Blessed Water's and the
	# plain glowing materials were never in the list above: only the sprite and the ribbon were.) And the
	# vortex's shaders again on a MultiMesh, the way its streaks and debris draw them.
	var shots: Array = Blessings.names() + ["book", "vacuum"]
	if not "sara_pixie" in shots:
		shots.append("sara_pixie")   # (Pixie Dust: a blessing not in the everyday list)
	for k in shots:
		await _turn(QUIET_MS)
		# (they hang their trails and motes on whatever they are a child of: a tiny holder of their own, so
		# nothing of them is left on the camera afterwards)
		var held := Node3D.new()
		_cam.add_child(held)
		held.position = Vector3(0, 0, -0.3)
		held.scale = Vector3.ONE * 0.004
		var shot := Projectile.new()
		shot.kind = k
		shot.book = k == "book"
		shot.color = Blessings.color(k) if k in Blessings.names() else (Color("#c9a3ff") if k == "sara_pixie" else Color(0.65, 0.35, 1.0))
		shot.visual_only = true
		held.add_child(shot)
		shot.set_physics_process(false)   # (it never flies, hits anything or makes a sound)
		for l in shot.find_children("*", "Light3D", true, false):
			l.free()   # (no flash of light on whatever is in front of us)
		await _one(held, QUIET_MS)
	for name in ["streak", "debris"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _quad()
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		mm.set_instance_custom_data(0, Color(0.5, 0.5, 0.5, 0.5))
		var vm := ShaderMaterial.new()
		vm.shader = Vortex._shaders[name]
		await _one(_many(mm, vm), QUIET_MS)
	# (a flying demon's fire and every flame kind with a look of its own (Effects.FLAME_LOOKS: the hearts, magma, the
	# deep's glow): drawn on a MultiMesh with colours and custom data in a game, so warm them that way too; the plain
	# quad above draws them once already, being in Effects.SHADERS. Ages of 1 and no jet power: compiled and drawn,
	# but nothing shows.)
	for key in ["fly_fire"] + Effects.FLAME_LOOKS.values():
		var fire := MultiMesh.new()
		fire.transform_format = MultiMesh.TRANSFORM_3D
		fire.use_colors = true
		fire.use_custom_data = true
		fire.mesh = _quad()
		fire.instance_count = 3
		for i in 3:
			fire.set_instance_transform(i, Transform3D.IDENTITY.scaled(Vector3.ONE * 0.01))
			fire.set_instance_color(i, Color(1.0, 0.45, 0.1))
			fire.set_instance_custom_data(i, Color(1.0 if i < 2 else 0.0, 0.5, 0.0, [0.0, 0.5, 1.0][i]))
		await _one(_many(fire, Effects._mat(key)), QUIET_MS)
	# (Dec 13: the demon's transformation poof; Dec 14: the Hatred Neutralizer's pulse and quench; Dec 16: the fire extinguisher's foam;
	# Dec 18: the demons' two newer skills; Dec 24: the power-ups on the field; all on their MultiMeshes as in a game)
	for path in ["res://scripts/fire.gd", "res://scripts/transform_fx.gd", "res://scripts/neutralize_fx.gd", "res://scripts/foam_spray.gd", "res://scripts/liquid_fire.gd",
			"res://scripts/blind_powder.gd", "res://scripts/righteous_chains.gd", "res://scripts/powerup_looks.gd", "res://scripts/arrivals.gd"]:
		await _turn(QUIET_MS)
		var w: Node3D = await OffMain.run(func(): return load(path).warm_node(), "effect")
		await _one(w, QUIET_MS)
	await _one(_dot(load("res://scripts/main.gd").glass_material()), QUIET_MS)   # (a broken window's hole: main.gd)
	if not _lot.is_empty():
		await _draw_lot(QUIET_MS)


static func _many(mm: MultiMesh, m: Material) -> MultiMeshInstance3D:
	var out := MultiMeshInstance3D.new()
	out.multimesh = mm
	out.material_override = m
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.extra_cull_margin = 4.0
	return out


# The rest: what some maps, props and skins draw.
static func _draw_rest() -> void:
	var all: Array = await OffMain.run(_materials, "effects")
	for m in all.slice(_round_materials().size()):
		await _one(_dot(m), LONG_QUIET_MS)
	# (Dec 10: the Frost Demon's trail and the Water Elemental's drips, on MultiMeshes as in a game; Dec 14: the Rainbow Keeper's rainbow
	# trail; full-set auras; the Infernal Dragon's breath)
	for path in ["res://scripts/tall/frost_trail.gd", "res://scripts/tall/drip_fx.gd", "res://scripts/tall/rainbow_trail.gd",
			"res://scripts/set_auras.gd", "res://scripts/dragon_breath.gd"]:
		await _turn(LONG_QUIET_MS)
		var w: Node3D = await OffMain.run(func(): return load(path).warm_node(), "effect")   # (the auras' takes 0.8 s)
		await _one(w, LONG_QUIET_MS)
	if not _lot.is_empty():
		await _draw_lot(LONG_QUIET_MS)


# The realm map's lettering and its lighthouse (realm_art.gd), drawn once the same way. Its pictures stay on the disk.
static func _realm_map(tree: SceneTree) -> void:
	await _turn(LONG_QUIET_MS)
	var view := SubViewport.new()
	view.name = "RealmMapFirstDraw"
	view.size = Vector2i(64, 64)
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(load("res://scripts/realm_art.gd").warm_node())
	var card := ColorRect.new()   # (what keeps a card's picture off its frame: the shrine opens in the middle of a round)
	card.size = Vector2(8, 8)
	card.material = ShaderMaterial.new()
	card.material.shader = load("res://scripts/card_frame.gd").shader()
	view.add_child(card)
	view.add_child(load("res://scripts/box27_light.gd").warm_node())   # (the daylight on the desk of Box 27)
	tree.root.add_child(view)
	for i in 4:
		await tree.process_frame
	view.queue_free()


# The Tutorial's two gardens and their sky, drawn once in a tiny view like its cards', each in a quiet moment of the
# menus: at the first opening they stopped the game twice for 1.6 s (measured cold on Ted's PC, Dec 24).
static func _tutorial(tree: SceneTree) -> void:
	var bb: GDScript = load("res://scripts/body_builder.gd")
	for team in ["angel", "demon"]:
		while not bb.predraw_ok or Time.get_ticks_msec() - int(bb.last_input_ms) < int(bb.quiet_ms):
			await tree.process_frame
		var t := Time.get_ticks_msec()
		var stage: Node3D = load("res://scripts/tutorial_stage.gd").new()
		if stage._drawn.has(team):   # (somebody opened it already)
			stage.free()
			continue
		stage.team = team
		var view: SubViewport = load("res://scripts/tutorial_card.gd").clip_view(Vector2i(32, 18))
		view.name = "TutorialFirstDraw"
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.add_child(stage)
		tree.root.add_child(view)
		while not stage.ready_to_play:
			await tree.process_frame
		for i in 4:
			await tree.process_frame
		view.queue_free()
		print("[fx] the Tutorial's %s garden drawn once, out of sight (%d ms)" % [team, Time.get_ticks_msec() - t])
