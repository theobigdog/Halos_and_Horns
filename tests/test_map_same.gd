# A map comes out the same however it is built: at once on the main thread; its pieces made on a worker behind the
# loading screen (main._map_work, Dec 20); with what map_cache.gd keeps on disk being written; with it read back; with only
# half of it there; with it damaged; and with what copies of the game made of it (piece_copies.gd, Dec 25). Every node of the two worlds is compared in order: class, place, every
# mesh's vertices, every collision shape, every MultiMesh, the materials' shaders and values, and the numbers the game
# keeps about the map (keep-clear spots, props, shrine). Then a round's props laid out on it, each kind made ahead or not
# (props_ahead.gd, Dec 21). Then Creative's own copy of it: opened in one go; a little at a time, its pieces made on a worker
# (editor._open_slowly); with its files written and read; and from the files a round of the map left. Meshes are kept for the
# whole run once made, so each way is built in a game of its own (this script again, with --dump=).
#   godot --headless -s res://tests/test_map_same.gd                    (a map of its own, hills and all)
#   godot --headless -s res://tests/test_map_same.gd -- <map.json> ...  (these too)
#   godot --headless -s res://tests/test_map_same.gd -- --all           (every building kind and look, every model: tools/every_piece.gd)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const MapCache = preload("res://scripts/map_cache.gd")
const PropsAhead = preload("res://scripts/props_ahead.gd")
const PieceCopies = preload("res://scripts/piece_copies.gd")
const FK = preload("res://scripts/fine_kit.gd")
# The rebuilt sets (finish_*.gd): between them every substance those files have, for a mesh off the disk asks for its material
# by name when nothing has been built yet.
const FINISHED := ["dungeon/table_long", "dungeon/trunk_small_C", "dungeon/chest_gold", "dungeon/pillar_decorated", "dungeon/stairs_wood_decorated", "dungeon/wall_shelves",
	"dungeon/banner_shield_blue", "dungeon/banner_thin_red", "dungeon/sword_shield_gold", "medieval/flag_red",
	"restaurant/table_round_A_decorated", "restaurant/chair_A", "restaurant/kitchencounter_sink_backsplash", "restaurant/wall_window_open",
	"restaurant/pot_A", "restaurant/pan_B", "restaurant/oven", "restaurant/fridge_A", "restaurant/kitchentable_sink_large",
	"furniture/bed_double_A", "furniture/couch_pillows", "furniture/cabinet_medium_decorated", "furniture/pictureframe_large_A", "furniture/rug_oval_A",
	"medieval/hills_A_trees", "medieval/mountain_B_grass", "medieval/rock_single_C", "medieval/resource_stone", "medieval/building_bridge_A", "medieval/building_bridge_B",
	"medieval/trees_A_medium", "halloween/tree_pine_orange_medium", "city/trash_A", "city/streetlight"]
var DIR := "user://map_cache_test_%d/" % OS.get_process_id()

var main: Node
var failures := 0
var _hashes := {}   # resource -> its hash (they are shared by many nodes)


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# One of nearly everything that is made a different way: hills, rounded and hand-built models, walk-ins, colours, rows.
func _own_map() -> Dictionary:
	var m := MapData.empty_map("Same")
	m["terrain"] = main.Terrain.generate("meadow", float(m["size"]), 7)
	var at := 0
	var put := func(p: Dictionary) -> void:
		p["pos"] = [(at % 6) * 8.0 - 20.0, 0.0, (at / 6) * 8.0 - 20.0]
		p["rot"] = [0, at * 25, 0]
		at += 1
		m["pieces"].append(p)
	put.call({"type": "shrine"})
	for id in ["dungeon/barrel_large", "dungeon/rubble_half", "medieval/building_well_blue", "city/building_A_withoutBase", "city/car_taxi"]:
		put.call({"type": "model", "model": id, "size": [1, 1, 1], "look": 1})
	for id in FINISHED:
		put.call({"type": "model", "model": id, "size": [1, 1, 1]})
	put.call({"type": "model", "model": "furniture/rug_rectangle_A", "size": [1, 1, 1], "style": 3})
	put.call({"type": "model", "model": "furniture/rug_rectangle_stripes_B", "size": [1, 1, 1], "style": 5, "fringe": false})
	put.call({"type": "model", "model": "dungeon/wall", "size": [1, 1, 1], "repeat": 6})
	put.call({"type": "model", "model": "dungeon/wall", "size": [1.5, 1, 1], "color": "#4080c0"})
	for k in ["ruin", "cottage", "disco_ball", "oak", "bone_bridge", "hell_well", "fountain", "butcher_shop"]:
		put.call({"type": "building", "kind": k, "look": 1, "size": [1, 1, 1]})
	put.call({"type": "building", "kind": "ruin", "look": 2, "size": [1, 1, 1]})
	for e in [["hell_cottage", 0], ["hell_cottage", 1], ["holy_cottage", 1], ["demon_den", 0]]:   # (Dec 25: kept under another mesh's number, and with another script's materials)
		put.call({"type": "building", "kind": e[0], "look": e[1]})
	put.call({"type": "model", "model": "halloween/tree_dead_large_decorated", "size": [1, 1, 1]})
	for k in ["power_lever_wall_modern", "power_plate_modern", "power_lever_floor_medieval", "hook_coat"]:   # (finish_switches.gd, finish_hooks.gd)
		put.call({"type": "building", "kind": k, "look": 1})
	for e in [["mu_wall", 0, [4.6667, 1.7833, 1]], ["mu_opening", 6, [1.2, 1.5167, 1]], ["mu_case", 1, [1, 1, 1]], ["mu_sign", 5, [1, 1, 1]], ["mu_bell", 0, [1, 1, 1]],
			["mu_dino", 0, [1, 1, 1]], ["wd_ceiling", 3, [1.5, 1, 1]], ["wd_sign", 0, [1, 1, 1]]]:   # (Dec 26: made again at their size, panes, letters, a moving part)
		put.call({"type": "building", "kind": e[0], "look": e[1], "size": e[2]})
	for e in [["shop", 3], ["townhouse", 2], ["barn", 1], ["music", 1], ["pawn_shop", 1], ["computer_shop", 2], ["demon_store", 3], ["laundromat", 2], ["halo_cafe", 1],
			["lighthouse", 1], ["darkhouse", 2], ["cloister", 2], ["crooked_crypt", 0], ["cloud_villa", 1], ["pearly_gates", 1], ["hell_gate", 0], ["wayside_shrine", 2], ["waterfall", 2],
			["outhouse", 2], ["firepit_stone", 0], ["hoop_pole", 1], ["neon_sign", 3], ["neon_arch", 0], ["light_string", 1], ["beach_bar", 0], ["surf_rack", 0], ["beach_parasol", 1],
			["dc_wall", 7], ["dc_train", 1], ["yard_garage", 1], ["uc_vault", 1], ["uc_wine_rack", 1], ["winter_tree", 0], ["glory_rotunda", 0], ["cascade_stair", 0], ["garden_wall", 1],
			["cumulus_puff", 1], ["mourning_angel", 1], ["wet_street", 1]]:   # (Dec 26: what the other shipped maps are made of)
		put.call({"type": "building", "kind": e[0], "look": e[1]})
	for e in [["resort_pool", 0, [1.3, 1, 0.8]], ["volley_sand", 1, [1.2, 1, 1]], ["tennis_court", 2, [0.9, 1, 1]], ["badminton_net", 1, [1, 1, 1]], ["uc_vault", 0, [1.25, 1, 1.25]]]:   # (made again at their size)
		put.call({"type": "building", "kind": e[0], "look": e[1], "size": e[2]})
	for e in [["bone_skull", 1], ["basalt_ring", 0], ["basalt_ring", 1], ["basalt_road", 2], ["backbone_road_west", 0], ["backbone_road_west", 2], ["backbone_road_skull", 0], ["lava_tube_e", 0], ["picker_shack", 1]]:   # (Dec 27: sculpted meshes off the disk, swamp_pieces.gd and swamp_field.gd: two looks of one mesh)
		put.call({"type": "building", "kind": e[0], "look": e[1]})
	put.call({"type": "model", "model": "city/building_C_withoutBase", "size": [1, 1, 1], "sign": "Same Again", "letters": 2, "broken": true, "lit": true, "inside": 1})   # (words, glass and rooms of its own)
	put.call({"type": "building", "kind": "wd_opening", "look": 8, "size": [1.2, 1, 1]})   # (Dec 27: the walk-in's door, and a counter seen from both sides)
	put.call({"type": "building", "kind": "wd_opening", "look": 9, "size": [1, 1.81, 1]})
	put.call({"type": "model", "model": "restaurant/kitchencounter_straight_A", "size": [1, 1.35, 0.62], "color": "#6b3a30"})
	put.call({"type": "model", "model": "city/car_police", "size": [1, 1, 1], "plate": "KEPT 1"})
	put.call({"type": "bouncy_super"})
	for e in [["cloud_step", 0], ["cloud_step", 1], ["ember_vent", 0], ["sr_landing", 0], ["sr_landing", 1], ["sr_ramp", 0], ["sr_flight", 0], ["sr_flight", 2], ["sr_scaffold", 0], ["sr_sign", 1]]:   # (Jan 1: sky_pieces.gd)
		put.call({"type": "building", "kind": e[0], "look": e[1]})
	for k in load("res://scripts/lost_pieces.gd").KINDS:   # (the lost-property warehouse, lost_pieces.gd: made again at their size)
		put.call({"type": "building", "kind": k, "look": 0})
	for e in [["lf_barn", 1, [1, 1, 1]], ["lf_wall", 0, [1.9067, 0.925, 1]], ["lf_opening", 0, [1.2, 0.925, 1]], ["lf_hatch", 0, [0.8, 1, 1]], ["lf_vent", 0, [1, 0.925, 1]], ["lf_beltgate", 0, [1, 0.925, 1]],
			["lf_deck", 0, [6.1, 1, 0.8]], ["lf_rail", 0, [4.6667, 1, 1]], ["lf_rack", 1, [1, 1, 1]], ["lf_rack", 2, [1, 1, 1]], ["lf_rack", 3, [0.3323, 1, 1]], ["lf_post", 1, [1, 1, 1]], ["lf_umbrella", 3, [1, 1, 1]],
			["lf_sign", 4, [1, 1.53, 1]], ["power_button_bell", 0, [1, 1, 1]], ["power_button_bell", 2, [1, 1, 1]]]:
		put.call({"type": "building", "kind": e[0], "look": e[1], "size": e[2]})
	for k in load("res://scripts/lost_props.gd").SPECS:
		put.call({"type": "prop", "prop": k})
	put.call({"type": "ground", "kind": "grass", "size": [6, 0.3, 6]})
	# (edgings and borders curved, and cut for a mitre: run_bend.gd)
	for b in [["edge_stone", 0.14, 0.15], ["edge_fence", 0.3, 0.1], ["edge_quartz", 0.3, 0.22], ["edge_hedge", 0.38, 0.32], ["border_wall", 3.4, 0.7], ["hedge_tall_thorn", 2.6, 1.0]]:
		put.call({"type": "ground", "look": main.GroundBlock.KINDS.keys().find(b[0]), "size": [4, b[1], b[2]], "bend": 90})
		put.call({"type": "ground", "look": main.GroundBlock.KINDS.keys().find(b[0]), "size": [4, b[1], b[2]], "cut": [30, -45]})
	put.call({"type": "building", "kind": "waterfall", "look": 0})
	for k in ["foam_falls", "foam_suds", "cloud_white", "cloud_storm"]:   # (Dec 21: foam_bank.gd, cloud_bank.gd)
		put.call({"type": "ground", "look": main.GroundBlock.KINDS.keys().find(k), "size": [6, 0.5 if k.begins_with("foam") else 2.2, 2.5], "color": "#ffe0e0"})
	for k in main.GroundBlock.ROUGHS:   # (Dec 21: border_cottages.gd, border_rough.gd)
		for ro in [false, true]:
			put.call({"type": "ground", "look": main.GroundBlock.KINDS.keys().find(k), "size": [12, 7.5, 6], "rough": ro})
	for g in [0, 14, 20]:   # (Dec 21: grass on its slider, tile floors and their stones, the dance floor's speed and white light)
		put.call({"type": "ground", "look": 0, "size": [6, 0.3, 6], "grow": g})
	put.call({"type": "ground", "look": main.GroundBlock.KINDS.keys().find("grass_meadow"), "size": [6, 0.3, 6]})
	put.call({"type": "ground", "look": main.GroundBlock.KINDS.keys().find("marble"), "size": [6, 0.1, 6], "style": 5})
	put.call({"type": "ground", "look": main.GroundBlock.KINDS.keys().find("granite"), "size": [6, 0.1, 6], "style": 2, "color": "#e0e0ff"})
	# (Dec 22: a kempt lawn, bark chips, round corners and crops: ground_outline.gd, bed_border.gd)
	put.call({"type": "ground", "look": 0, "size": [6, 0.3, 6], "grow": 21, "round": 100})
	for e in [["bark_chips", {"round": 40}], ["parking", {"crop": [0, 1, 0, 0.5]}], ["flowerbed", {"round": 100}], ["landscaping", {"round": [100, 0, 50, 0], "crop": [0, 0, 1, 0]}],
			["hell_bed", {"round": 70}], ["dirt", {"round": 100, "edge": 0.8}], ["sand", {"round": 100, "smooth": 1.0, "cells": "1111/1011/1101/1111", "cell": 1.5}]]:
		put.call({"type": "ground", "look": main.GroundBlock.KINDS.keys().find(e[0]), "size": [6, 0.2, 6]}.merged(e[1]))
	put.call({"type": "water", "size": [6, 0.06, 4], "round": 100, "flow": 4})
	put.call({"type": "water", "size": [6, 0.06, 4], "flow": -1})   # (Dec 24: water_deep.gd)
	put.call({"type": "water", "size": [6, 0.06, 4], "flow": 6, "depth": 0.8, "wade": true})
	put.call({"type": "water", "size": [6, 0.06, 4], "round": 60, "depth": 2.0, "wade": true, "bare": true})
	put.call({"type": "ice", "size": [6, 0.06, 4], "round": [0, 100, 0, 100]})
	for e in [["conveyor_belt", 0, [1, 1, 1]], ["conveyor_belt", 2, [2, 1, 1.7]], ["conveyor_belt", 3, [1.4, 1.2, 1]], ["big_wheel", 1, [1, 1, 1]], ["big_wheel", 2, [0.4, 0.4, 0.4]], ["big_wheel", 0, [1.5, 1.5, 1.5]]]:
		put.call({"type": "building", "kind": e[0], "look": e[1], "size": e[2], "still": true})   # (made again at their size; standing still, or they turn by the clock)
	put.call({"type": "building", "kind": "conveyor_belt", "look": 1, "still": true, "color": "#336699"})
	for e in [["merry_go_round", 0, [1, 1, 1]], ["carousel", 0, [1, 1, 1]], ["carousel", 1, [1.2, 1, 0.9]]]:   # (round_deck.gd: what can be stood on is noted on its shapes)
		put.call({"type": "building", "kind": e[0], "look": e[1], "size": e[2], "still": true})
	put.call({"type": "building", "kind": "dance_floor", "look": 4, "tempo": 0})
	put.call({"type": "building", "kind": "dance_floor", "look": 1, "tempo": 9})
	# (Dec 21: lamps at their Brightness, light_dim.gd: copied materials and patched shaders, made on the worker too)
	put.call({"type": "model", "model": "city/streetlight", "bright": 0})
	put.call({"type": "model", "model": "halloween/post_lantern", "bright": 17})
	put.call({"type": "building", "kind": "hell_brazier", "bright": 4})
	put.call({"type": "building", "kind": "sconce_modern_shade", "bright": 20})
	# (Dec 26: the coffin whose skeleton gets up to dance, coffin_dance.gd; the toy railway's tracks, a snowball in its drift, a museum's skylights,
	# its spotlight rails and its dome; eyes on the side of a hedge; a round pond's ice)
	put.call({"type": "model", "model": "halloween/coffin_decorated", "size": [1, 1, 1]})
	for e in [["dc_track", 0], ["dc_track", 1], ["snowball", 0], ["snowball_big", 0], ["snowball_bare", 0], ["snowball_small", 0], ["snowman", 0], ["snowman_angel", 0], ["snowman_demon", 0], ["mu_ceiling", 1], ["mu_ceiling", 2], ["mu_dome", 0]]:
		put.call({"type": "building", "kind": e[0], "look": e[1]})
	for e in [["nr_tent", 0], ["nr_canvas", 0], ["nr_canvas", 15], ["nr_stall", 0], ["nr_stall", 6], ["nr_kiosk", 0], ["nr_striker", 0], ["nr_wagon", 0], ["nr_stage", 1], ["nr_gate", 0]]:
		put.call({"type": "building", "kind": e[0], "look": e[1]})   # (a fair's pieces, funfair_pieces.gd; a tent wall is made again at its length)
	put.call({"type": "building", "kind": "nr_canvas", "look": 5, "size": [1.7, 0.8, 1]})
	for k in load("res://scripts/office_pieces.gd").KINDS:   # (Take a Number's rooms, office_pieces.gd: made again at their size)
		put.call({"type": "building", "kind": k, "look": 0})
	for e in [["tn_wall", 1, [1.7, 1, 1]], ["tn_opening", 1, [1.4, 1, 1]], ["tn_floor", 1, [2.5, 1, 1.5]], ["tn_ceiling", 1, [2.5, 1, 1.5]], ["tn_duct", 2, [1, 1, 2]], ["tn_sign", 10, [1, 1, 1]]]:
		put.call({"type": "building", "kind": e[0], "look": e[1], "size": e[2]})
	for k in load("res://scripts/halo_works_pieces.gd").KINDS:   # (Halo Works' rooms, press and pots, halo_works_pieces.gd: made again at their size)
		put.call({"type": "building", "kind": k, "look": 0})
	for e in [["hw_wall", 3, [1.7, 1, 1]], ["hw_window", 1, [1.4, 1, 1]], ["hw_belt", 2, [1.2, 1, 1]], ["hw_arcade", 0, [1.5, 1, 1]], ["hw_ceiling", 1, [2.5, 1, 1.5]],
			["hw_catwalk", 0, [1.3, 1, 2]], ["hw_rail", 0, [1.6, 1, 1]], ["hw_sign", 5, [1, 1, 1]]]:
		put.call({"type": "building", "kind": e[0], "look": e[1], "size": e[2]})
	for k in load("res://scripts/choir_pieces.gd").KINDS:   # (Choir Practice's opera house, choir_pieces.gd: made again at their size)
		put.call({"type": "building", "kind": k, "look": 0})
	for e in [["choir_wall", 1, [1.55, 1.33, 1]], ["choir_opening", 2, [1.2, 1.07, 1]], ["choir_hatch", 5, [0.8, 1.8, 1]], ["choir_vent", 3, [1, 1.3, 1]], ["choir_ceiling", 1, [3, 1, 1.33]],
			["choir_seats", 0, [1.67, 1, 1]], ["choir_drape", 0, [1.2, 1, 1]], ["choir_runner", 0, [4.13, 1, 1.06]], ["choir_stair", 3, [1, 1, 1]], ["choir_loft", 1, [1, 1, 1]], ["choir_scene", 4, [1, 1, 1]]]:
		put.call({"type": "building", "kind": e[0], "look": e[1], "size": e[2]})
	put.call({"type": "effect", "kind": "demon_eyes", "flat": true})
	put.call({"type": "ice", "size": [6, 0.06, 4], "oval": true})
	for k in ["snowman", "snowman_angel", "snowman_demon"] + load("res://scripts/electronics_props.gd").SPECS.keys() + load("res://scripts/clock_props.gd").SPECS.keys() + load("res://scripts/office_props.gd").SPECS.keys() + load("res://scripts/halo_works_props.gd").SPECS.keys() + load("res://scripts/choir_props.gd").SPECS.keys() + load("res://scripts/toy_props.gd").SPECS.keys() + load("res://scripts/household_props.gd").SPECS.keys() + ["propane_tank"] + load("res://scripts/coffee_props_kit.gd").ids():
		put.call({"type": "prop", "prop": k})
	for k in main.PropLib.scatter_names():   # (every kind of prop a round may have)
		put.call({"type": "prop", "prop": k})
	return m


func _run() -> void:
	for i in 10:
		await process_frame
	var how := ""
	var into := ""
	var files := []
	var only := PackedStringArray()   # (`--only=creative once,copied,creative copied`: just those ways, for a look at many big maps. The test itself goes through all of them)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		elif a.begins_with("--dump="):
			how = a.get_slice("=", 1)
		elif a.begins_with("--dir="):
			DIR = a.trim_prefix("--dir=")
		elif a.begins_with("--into="):
			into = a.trim_prefix("--into=")
		else:
			files.append(a)
	if how != "":
		await _dump(how, into, files[0])
		quit()
		return
	_names()
	_planted()
	var own := ProjectSettings.globalize_path("user://same_test_map_%d.json" % OS.get_process_id())
	var f := FileAccess.open(own, FileAccess.WRITE)
	f.store_string(JSON.stringify(_own_map()))
	f.close()
	if "--own" in files:   # (with --only: the map of its own, too)
		files[files.find("--own")] = own
	if "--all" in files:
		files.erase("--all")
		files.append_array(load("res://tools/every_piece.gd").files(main, ProjectSettings.globalize_path("user://catalog_%d_" % OS.get_process_id())))
	for file in ([own] if only.is_empty() else []) + files:
		var got := {}
		var kept := false
		var lost := {}          # way -> did the engine say that it lost a mesh, in this way's game or in one whose files it read?
		var lost_kept := false  # ...in a game whose files are on disk now
		_empty(DIR)
		for w in ["once", "worker", "write", "read", "half", "damaged", "write", "creative once", "creative round", "creative worker", "creative write", "creative read", "copied", "creative copied"]:
			if not only.is_empty() and not w in only:
				continue
			if w in ["creative write", "damaged"]:   # (nothing on disk that is read)
				lost_kept = false
			if w == "creative write":
				_empty(DIR)
			if w == "copied":
				_empty(DIR)
				lost_kept = await _copies(file)
			if w == "half":
				var i := 0
				for n in DirAccess.get_files_at(DIR):
					i += 1
					if i % 2 == 0:
						DirAccess.remove_absolute(DIR.path_join(n))
			if w == "damaged":
				_damage(DIR)
			var to := ProjectSettings.globalize_path("user://same_test_%d_%s.txt" % [OS.get_process_id(), w])
			DirAccess.remove_absolute(to)
			var said := []
			OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tests/test_map_same.gd", "--",
					"--dump=" + w.replace(" ", "_"), "--into=" + to, "--dir=" + DIR, file], said, true)
			var text := "\n".join(PackedStringArray(said))
			if "SCRIPT ERROR" in text:
				print(text.substr(text.find("SCRIPT ERROR"), 1200))
			check(not "SCRIPT ERROR" in text, "%s: no script errors (%s)" % [str(file).get_file(), w])
			lost[w] = _says_lost(text)
			if not w in ["once", "worker", "creative once", "creative worker"]:   # (those leave the disk alone)
				lost_kept = lost_kept or lost[w]
				lost[w] = lost_kept
			var cache := str(said).get_slice("cache: ", 1).get_slice("written", 0)
			if w in ["write", "creative write"]:
				kept = not cache.contains(", 0 ")
			if w == "write" and file == own:
				check(kept, "%s: some of it kept on disk (%s)" % [str(file).get_file(), cache])
			elif w in ["read", "creative round", "creative read"] and kept:   # (a map of nothing slow has nothing to keep)
				check(not cache.begins_with("0 "), "%s: read back (%s)" % [str(file).get_file(), cache])
			elif w == "copied" and kept:
				check(not cache.begins_with("0 "), "%s: the copies' files are read (%s)" % [str(file).get_file(), cache])
			elif w == "creative copied":
				var whole := int(text.get_slice("whole: ", 1).get_slice("\n", 0))
				check(whole > 0, "%s: Creative takes what the copies made for a round (%d kinds)" % [str(file).get_file(), whole])
			elif w == "damaged":
				check(cache.begins_with("0 "), "%s: damaged files are not read (%s)" % [str(file).get_file(), cache])
			if w == "read" and file == own:
				check("unworn: []" in text, "%s: every substance of the rebuilt sets is on it (%s)" % [str(file).get_file(), text.get_slice("unworn: ", 1).get_slice("\n", 0)])
			got[w] = FileAccess.get_file_as_string(to).split("\n", false)
			DirAccess.remove_absolute(to)
		if only.is_empty():
			check(got["once"].size() > 20, "%s: built" % str(file).get_file())
		if file.get_file().begins_with("catalog_"):
			DirAccess.remove_absolute(file)
		for w in ["worker", "write", "read", "half", "damaged", "copied"].filter(func(x: String) -> bool: return got.has(x) and got.has("once")):
			_same(got["once"], got[w], "%s (%s)" % [str(file).get_file(), w], lost["once"], lost[w])
		if not got.has("creative once"):
			continue
		check(got["creative once"].size() > 20, "%s: opened in Creative" % str(file).get_file())
		for w in ["round", "worker", "write", "read", "copied"].filter(func(x: String) -> bool: return got.has("creative " + x)):
			_same(got["creative once"], got["creative " + w], "%s (Creative, %s)" % [str(file).get_file(), {"round": "from a round's files", "copied": "from a round's finished pieces"}.get(w, w)],
					lost["creative once"], lost["creative " + w])
	_empty(DIR)
	DirAccess.remove_absolute(own)
	DirAccess.remove_absolute(DIR)
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILURES", failures])
	quit(1 if failures else 0)


# Three copies of the game make what they can of this map, till they end by themselves. Gives back whether the engine lost a mesh in one.
func _copies(file: String) -> bool:
	PieceCopies.launch(3, {"maps": [file], "quality": load("res://scripts/graphics.gd").quality, "cache": DIR, "longest": 900}, ["--path", ProjectSettings.globalize_path("res://")])
	while PieceCopies.running() > 0:
		await create_timer(0.2).timeout
	var said := ""
	for n in DirAccess.get_files_at(PieceCopies._dir):
		if n.ends_with(".log"):
			said += FileAccess.get_file_as_string(PieceCopies._dir.path_join(n))
	PieceCopies.stop()
	return _says_lost(said)


# In a game of its own: the map built `how`, written down line by line.
func _dump(how: String, into: String, file: String) -> void:
	MapCache.enabled = how in ["write", "read", "half", "damaged", "creative_round", "creative_write", "creative_read", "copied", "creative_copied"]
	MapCache.dir = DIR
	load("res://scripts/finished_ahead.gd").use_pack("")   # (what a release has ready made may be here: this is about how pieces are made)
	Engine.time_scale = 0.0   # (nothing that turns gets further in one than in the other)
	load("res://scripts/rides.gd").preview_time = 20.0   # (nor what goes by the round's clock: Take a Number's boards say 7 or 6 by it)
	if how.begins_with("creative"):
		main.open_editor()
		if how == "creative_once":
			main.editor.open(file)
		else:
			await main.editor._open_slowly(file)
		for i in 2:   # (waters that touch become one: water_deep.gd join_up)
			await process_frame
		main.editor.process_mode = Node.PROCESS_MODE_DISABLED
	elif how == "once":
		main.load_map(MapData.load_file(file), file)
		main.world_root.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		main._settings.set_value("maps", "last", file)
		main._map_later = "waiting"
		main._map_work()
		main._map_hurry = true
		var t := Time.get_ticks_msec()
		while main.map_pending() and Time.get_ticks_msec() - t < 300000:
			await process_frame
			main.world_root.process_mode = Node.PROCESS_MODE_DISABLED
	if how in ["worker", "write", "read", "half", "damaged"]:
		for n: Node in PropsAhead.make(PropsAhead.left(main.PLACED_PROPS, true), 600000):   # (what the menus and the lobby do bit by bit)
			n.free()
	for i in 5:   # (the sky settles: the scenery takes its light from it)
		await process_frame
	for n in main.find_children("*", "", true, false).filter(func(x: Node) -> bool: return "_last" in x and "mats" in x and x.has_method("_process")):
		n._process(0.0)   # (how dark it is they tell their materials with the next picture, and nothing here moves any more: cloud_houses_night.gd)
	var f := FileAccess.open(into, FileAccess.WRITE)
	f.store_string("\n".join(_creative() if how.begins_with("creative") else _world()))
	f.close()
	print("cache: %d read, %d written" % [MapCache.hits, MapCache.misses])
	print("whole: %d" % main.Finished.there)
	var unworn := []
	for s in ["fine_kit", "finish_home", "finish_street", "finish_switches"]:
		var g: GDScript = load("res://scripts/%s.gd" % s)
		unworn.append_array(g.MODES.keys().filter(func(b): return not g._mats.has(b)))
	print("unworn: %s" % [unworn])


# Every "x_..." a script builds with is a substance fine_kit.gd knows ("x_label": tool_props.gd has it).
func _names() -> void:
	var known: Array = FK.MODES.keys() + ["x_glass", "x_brew", "x_label"]
	var re := RegEx.create_from_string("\"[@!]?(x_[a-z_]+)[:\"]")
	var strange := []
	for n in DirAccess.get_files_at("res://scripts"):
		var code := FileAccess.get_file_as_string("res://scripts/" + n) if n.ends_with(".gd") else ""
		if not ("fine_kit.gd" in code or "fine_ware.gd" in code or n == "fine_kit.gd"):
			continue
		for m in re.search_all(code):
			if not m.get_string(1) in known and not strange.has(m.get_string(1)):
				strange.append(m.get_string(1))
	check(strange.is_empty(), "every substance has its number in fine_kit.gd MODES (%s)" % [strange])


func _empty(d: String) -> void:
	if DirAccess.dir_exists_absolute(d):
		for n in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(n))


# Every kept file spoiled: cut short, one byte changed, or emptied.
func _damage(d: String) -> void:
	var i := 0
	for n in DirAccess.get_files_at(d):
		var b := FileAccess.get_file_as_bytes(d.path_join(n))
		if i % 3 == 0:
			b = b.slice(0, b.size() / 2)
		elif i % 3 == 1:
			b[b.size() / 2] ^= 255
		else:
			b = PackedByteArray()
		var f := FileAccess.open(d.path_join(n), FileAccess.WRITE)
		f.store_buffer(b)
		f.close()
		i += 1


# (Without a window the engine's list of MultiMeshes isn't made for two threads: when the worker makes one in the same instant as the
# game itself, its places are gone for good, one in some hundreds. Only here: a game with a window has another list, and the copies
# make everything on one thread. So such a part counts as the same if all the rest of it is, and more than a few are too many.)
# A plain mesh can be lost the same way (Dec 27): from then on it is empty, and a file it is kept in hands the empty one on. That is
# forgiven only where the engine said so ('Parameter "m" is null', in that game or in one whose files it read), where all the rest of
# the part is the same, and for two meshes at most. An empty mesh the engine said nothing about is a fault of ours.
func _same(a: Array, b: Array, what: String, lost_a: bool, lost_b: bool) -> void:
	var r := _compare(a, b, lost_a, lost_b)
	for i: int in r["bad"].slice(0, 5):
		print("      %d: %s\n      -> %s" % [i, a[i], b[i]])
	for i: int in r["gone"].values():
		print("      a mesh lost by the engine, %d: %s" % [i, (b[i] if GONE in a[i] else a[i]).left(300)])
	check(a.size() == b.size() and r["bad"].is_empty(), "%s: %d parts, the same as built at once (%d differ)" % [what, a.size(), r["bad"].size() + absi(a.size() - b.size())])
	check(r["places"] <= 6, "%s: hardly a MultiMesh lost to the windowless engine (%d)" % [what, r["places"]])
	check(r["gone"].size() <= 2, "%s: hardly a mesh lost to the windowless engine (%d)" % [what, r["gone"].size()])


const GONE := "mesh:GONE"

# {"bad": the lines that differ, "places": how many MultiMeshes were lost, "gone": each lost mesh -> the first line it is in}
func _compare(a: Array, b: Array, lost_a: bool, lost_b: bool) -> Dictionary:
	var out := {"bad": [], "places": 0, "gone": {}}
	var places := RegEx.create_from_string("places:\\w+")
	var drawn := RegEx.create_from_string("mesh\\{[^{}]*\\}(" + GONE + ")?")
	for i in mini(a.size(), b.size()):
		if a[i] == b[i]:
			continue
		if ("places:LOST" in a[i] or "places:LOST" in b[i]) and places.sub(a[i], "", true) == places.sub(b[i], "", true):
			out["places"] += 1
			continue
		var gone_a: bool = GONE in a[i]
		if gone_a != (GONE in b[i]) and (lost_a if gone_a else lost_b) and drawn.sub(a[i], "", true) == drawn.sub(b[i], "", true):
			var whole := "".join(drawn.search_all(b[i] if gone_a else a[i]).map(func(m: RegExMatch) -> String: return m.get_string()))
			if not out["gone"].has(whole):   # (many parts may draw one mesh)
				out["gone"][whole] = i
			continue
		out["bad"].append(i)
	return out


func _says_lost(text: String) -> bool:
	return RegEx.create_from_string("Parameter \"m\" is null\\.\\s+at: mesh_").search(text) != null


# Meshes taken from the engine on purpose: forgiven only where it said so, and only if nothing else about the part differs.
func _planted() -> void:
	var box := BoxMesh.new()
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box.get_mesh_arrays())
	for m: Mesh in [box, made]:
		var was := "at 1 mesh %s" % _res(m)
		RenderingServer.mesh_clear(m.get_rid())
		_hashes.erase(m)
		var now := "at 1 mesh %s" % _res(m)
		_hashes.erase(m)
		var said := _compare([was], [now], false, true)
		var unsaid := _compare([was], [now], true, false)
		var moved := _compare([was], [now.replace("at 1", "at 2")], false, true)
		check(said["bad"].is_empty() and said["gone"].size() == 1 and unsaid["bad"].size() == 1 and moved["bad"].size() == 1,
				"planted: an empty %s is forgiven where the engine said it lost one, and nowhere else" % m.get_class())


# The world as a list of lines, a node each.
func _world() -> Array:
	var out := []
	_node(main.world_root, "", out)
	out.append("structures %s" % hash(var_to_str(main.structures)))
	out.append("props %s" % hash(var_to_str(main.PLACED_PROPS)))
	out.append("shrine %s" % main.SHRINE_POS)
	var on_map: bool = main.map_data["pieces"].any(func(p: Dictionary) -> bool: return str(p.get("model", "")).ends_with("coffin_decorated"))
	if on_map:
		out.append(_sleeper())
	for r in get_nodes_in_group("rides"):
		if r.path != null and r.path.get_script() == load("res://scripts/round_deck.gd"):
			out.append("deck %s %d solids %s reach %s" % [r.get_meta("ride"), r.path._solids.size(), hash(var_to_str(r.path._solids)), r.path._reach])
	main._reset_round_props(4321)
	main.round_root.process_mode = Node.PROCESS_MODE_DISABLED
	out.append("round's props %d" % main.props.size())
	_node(main.round_root, "round", out)
	if not on_map:   # (Dec 27: some ways have made every kind of prop by now, his coffin too, and some haven't. So it is made here, last: the round's
		# props above are still those made ahead against those that weren't)
		for n: Node in PropsAhead.make(PropsAhead.left(main.PLACED_PROPS, true).filter(func(k: String) -> bool: return "coffin" in k), 600000):
			n.free()
		out.append(_sleeper())
	return out


# The coffin's skeleton bone by bone: without it he never dances.
func _sleeper() -> String:
	var made_by: GDScript = load("res://scripts/graveyard_props.gd")
	if made_by.sleeper.is_empty():   # (his coffin came off the disk whole: the dance makes his bones as it wakes him, coffin_dance.gd `wake`)
		var once := Node3D.new()
		made_by._coffin(once, load("res://scripts/coffin_dance.gd").ID)
		once.free()
	var sleeper: Dictionary = made_by.sleeper
	return "sleeper %s, %d bones" % [hash(var_to_str([sleeper.get("lies"), sleeper.get("parts")])), sleeper.get("parts", {}).size()]


# Creative's: the ground, each piece as it stands there and what is noted about it (its box, what it was made from).
func _creative() -> Array:
	var out := []
	var ed: Node = main.editor
	_node(main.world_root, "", out)
	out.append("%d pieces, %d nodes, %d boxes" % [ed.map["pieces"].size(), ed.nodes.size(), ed._boxes.size()])
	for i in ed.nodes.size():
		var n: Node3D = ed.nodes[i]
		if ed.map["pieces"][i]["type"] == "shrine":   # (its runes pulse by the clock)
			for m in n.find_children("*", "Node3D", true, false).filter(func(x): return "_rune_mats" in x).map(func(x): return x._rune_mats).reduce(func(a, b): return a + b, []):
				m.emission_energy_multiplier = 1.0
		var notes := []
		for m in n.get_meta_list():
			notes.append("%s=%s" % [m, var_to_str(n.get_meta(m)) if m != &"land" else hash(var_to_str(n.get_meta(m)))])
		notes.sort()
		var turns: bool = n.find_children("*", "", true, false).any(func(x): return x.has_method("_process"))
		out.append("piece %d child %d box %s %s" % [i, n.get_index(), ed._boxes.get(i) if not turns else ed._boxes.has(i), notes])
		_node(n, "piece", out)
	for p: Dictionary in ed.map["pieces"]:   # (one that came ready made with a part of it switched off isn't measured till somebody asks: editor.gd PLAIN_KEYS)
		if p["type"] == "building":
			ed.unit_size(p)
	var units := []
	for k: String in ed._unit_sizes:
		units.append("%s %s" % [k, ed._unit_sizes[k] if not k.get_slice("|", 0) in ["disco_ball", "disco_ball_stand", "darkhouse", "merry_go_round", "carousel"] else ""])   # (they turn by the clock)
	units.sort()
	out.append("unit sizes %s" % [units])
	out.append("camera %s selected %d dirty %s undo %d" % [ed.camera.transform, ed.selected, ed.dirty, ed._undo.size()])
	return out


# (`moving`: under something that animates itself by the clock: a swing, a mirror ball. Its parts' shapes and meshes still
# count, where they are at that moment doesn't.)
func _node(n: Node, path: String, out: Array, moving := false) -> void:
	moving = moving or n.has_method("_process") or n.has_method("_physics_process") or n.is_in_group("start_floater")
	var line := "%s/%s" % [path, n.get_class()]
	if n.get_script() != null:
		line += "(%s)" % str(n.get_script().resource_path).get_file()
	if not n.name.begins_with("@"):
		line += " '%s'" % n.name.rstrip("0123456789")
	line += " groups %s" % str(n.get_groups().filter(func(g): return not str(g).begins_with("_")))
	if n is Node3D and not moving:
		line += " %s %s" % [n.transform, n.visible]
	if n is CollisionObject3D:
		line += " layers %d %d" % [n.collision_layer, n.collision_mask]
	if n is CollisionShape3D:
		line += " shape %s %s" % [_res(n.shape), n.disabled]
		for m in n.get_meta_list():   # (what a border's solids are noted as: border_solids.gd, drape.gd)
			line += " %s=%s" % [m, hash(var_to_bytes(n.get_meta(m)))]
	if n is GeometryInstance3D and not moving:
		line += " over %s %s cast %d" % [_res(n.material_override), _res(n.material_overlay), n.cast_shadow]
	if n is MeshInstance3D:
		line += " mesh %s" % _res(n.mesh)
	if n is MultiMeshInstance3D:
		line += " multi %s" % _res(n.multimesh)
	if n is Light3D and not moving:
		line += " light %s %.4f" % [n.light_color, n.light_energy]
	if n is Label3D:
		line += " says '%s'" % n.text.c_escape()
	if n is AudioStreamPlayer3D:
		line += " on %s %.1f %.2f" % [n.bus, n.volume_db, n.pitch_scale]
	out.append(line)
	if path != "" and n.get_children().any(func(c): return c.has_method("_process") or c.has_method("_physics_process")):
		moving = true   # (moved by the one beside it: a swing's seat)
	for c in n.get_children():
		_node(c, path.right(60) + "/" + str(c.get_index()), out, moving)


# A surface's numbers whatever order its corners are listed in: SurfaceTool lists them by a hash that takes in the
# smoothing group, and those are counted on from piece to piece (kitchen_parts.gd `grp`), so the order hangs on what was
# made before. Where the corners are, their normals, colours and UVs don't.
func _arrays(arr: Array) -> String:
	var s := ""
	for i in arr.size():
		var a = arr[i]
		if a == null:
			continue
		if i == Mesh.ARRAY_INDEX:
			s += " i%d" % a.size()
			continue
		if i == Mesh.ARRAY_TEX_UV2:   # (kitchen_parts.gd carries that count of groups here while it builds; nothing draws with it)
			s += " uv2 %d" % a.size()
			continue
		if a is PackedVector3Array or a is PackedVector2Array or a is PackedColorArray:
			a.sort()
		elif a is PackedFloat32Array or a is PackedByteArray or a is PackedInt32Array:
			a.sort()   # (tangents, extra channels)
		s += " %d=%d" % [i, hash(var_to_bytes(a))]
	return s.strip_edges().replace(" ", ",")


func _res(r: Resource) -> String:
	if r == null:
		return "-"
	if _hashes.has(r):
		return _hashes[r]
	var s := r.get_class()
	if r is ArrayMesh:
		var bare: bool = r.get_surface_count() > 0
		for i in r.get_surface_count():
			var arr: Array = r.surface_get_arrays(i)
			bare = bare and _bare(arr)
			s += " mesh{%d:%s}:%s" % [r.surface_get_format(i), _arrays(arr), _res(r.surface_get_material(i))]
		for j in r.get_blend_shape_count():
			s += " %s %d" % [r.get_blend_shape_name(j), r.blend_shape_mode]
			for i in r.get_surface_count():
				var shapes: Array = r.surface_get_blend_shape_arrays(i)
				s += " mesh{%s}" % (_arrays(shapes[j]) if j < shapes.size() else "")
		var faces: PackedVector3Array = r.get_faces()
		faces.sort()
		s += " mesh{faces %d %s}%s box %s" % [faces.size(), hash(var_to_bytes(faces)), GONE if bare else "", r.custom_aabb]
	elif r is PrimitiveMesh:
		var arr: Array = r.get_mesh_arrays()
		s += " mesh{%s}%s %s" % [_arrays(arr), GONE if _bare(arr) else "", _res(r.material)]
	elif r is MultiMesh:
		var at: PackedFloat32Array = r.buffer
		s += " %d of %d places:%s %s box %s" % [r.visible_instance_count, r.instance_count, "LOST" if at.is_empty() and r.instance_count > 0 else str(hash(var_to_bytes(at))), _res(r.mesh), r.custom_aabb]
	elif r is ConcavePolygonShape3D:
		s += " %s" % hash(var_to_bytes(r.get_faces()))
	elif r is ConvexPolygonShape3D:
		s += " %s" % hash(var_to_bytes(r.points))
	elif r is Shape3D or r is BaseMaterial3D:
		for p in r.get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and not p["name"] in ["resource_path", "resource_name", "script"]:
				var v = r.get(p["name"])
				if v is Resource:
					s += " %s" % _picture(v)
				elif not v is Object:
					s += " %s" % str(v)
		s = "%s %d" % [r.get_class(), hash(s)]
	elif r is ShaderMaterial:
		var vals := ""
		if r.shader != null:
			for u in r.shader.get_shader_uniform_list():
				if u["name"] in ["focus", "reach"]:
					continue   # (the map edge glows where the player is)
				var v = r.get_shader_parameter(u["name"])
				vals += " %s=%s" % [u["name"], _picture(v) if v is Resource else str(v)]
			s += " %d %d" % [r.shader.code.hash(), hash(vals)]
		s += ">" + _res(r.next_pass)
	if not r is Material:
		for n in r.get_meta_list():   # (what a script has noted on it)
			s += " %s=%s" % [n, hash(var_to_str(r.get_meta(n)))]
	_hashes[r] = "<%s>" % s
	return _hashes[r]


# Has this surface no corners at all?
func _bare(arr: Array) -> bool:
	return arr.size() <= Mesh.ARRAY_VERTEX or arr[Mesh.ARRAY_VERTEX] == null or arr[Mesh.ARRAY_VERTEX].is_empty()


# A picture that has no file, by what is in it.
func _picture(v: Resource) -> String:
	if v.resource_path != "" or not v is ImageTexture:
		return v.resource_path if v.resource_path != "" else v.get_class()
	if not _hashes.has(v):
		var im: Image = v.get_image()
		_hashes[v] = "ImageTexture %dx%d %s" % [v.get_width(), v.get_height(), 0 if im == null else hash(im.get_data())]
	return _hashes[v]
