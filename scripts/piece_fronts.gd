# How a new piece is turned when a builder puts it down (Creative: editor.gd _new_piece). A thing with a front shows it to whoever places
# it, whichever way they look, at right angles to the map so that rows stay straight; one that hangs on a wall has its back to the wall
# it is put on. (To Dec 28 every new piece came as its model was made, facing south on the map: builders looking any other way saw the
# back of a television, of a sign, of a clock.) Shift + wheel turns it on from there. What isn't listed keeps coming as it was made: walls,
# floors, fences, plants, food, tools, tables.
# Maps are left alone: only a piece being placed is ever asked about here, and it is written down with its turn like any other.
# Every model with a front has it toward +z (looked at one by one, Dec 28: tests/test_place_front.gd holds the list to the palette).
extends RefCounted

# Palette kinds without "building:", "prop:" and "model:". A star at the end: whatever begins like that.
const FRONT := """
cottage townhouse shop music bakery classroom demon_school demon_store barn tavern computer_shop wayside_shrine pawn_shop forge laundromat crooked_crypt
pearly_gates lighthouse darkhouse halo_cafe butcher_shop gallows stocks pillory_cage outhouse outhouse_prop* cloud_cottage cloud_villa cloud_tower chapel den
holy_home_* hell_home_* holy_blacksmith hell_blacksmith holy_tavern hell_tavern holy_archery hell_archery holy_lumbermill hell_lumbermill holy_barracks hell_barracks
holy_castle hell_castle holy_church hell_church holy_market hell_market holy_windmill hell_windmill holy_watermill hell_watermill holy_cottage hell_cottage
holy_townhouse hell_townhouse holy_town_* hell_town_* hell_gate log_lodge beach_bar resort_hotel lifeguard_tower yard_garage picker_shack lf_barn nr_stall nr_kiosk
nr_striker village/sign_crossroads village/sign_notice village/sign_stake village/wagon_* nr_wagon nr_stage nr_gate wd_stage choir_stage choir_curtain choir_organ choir_keys choir_seats choir_scene
sign_* resort_sign sale_sign sale_banner neon_arch hoop_pole bone_skull dumpster_open mourning_angel uc_stair uc_hearth uc_wine_rack surf_rack dc_toy_chest dc_bookcase
garden_steps cascade_stair lf_stair wd_oven wd_range wd_rack umpire_chair mu_desk mu_shelf hw_press hw_mill tn_counter tn_ticket tn_cubicle
tn_desk tn_shelf tn_pigeon tn_snack tn_complaints lf_rack lf_counter snowman* tube_man
city/building_* city/car_* city/trafficlight_* city/dumpster city/bench dungeon/bed_* dungeon/keg* dungeon/stairs dungeon/stairs_narrow dungeon/stairs_walled dungeon/stairs_wide dungeon/stairs_wood* dungeon/chair dungeon/chest* dungeon/trunk_*
dungeon/shelves dungeon/bottle_A_labeled_* furniture/armchair* furniture/bed_* furniture/cabinet_* furniture/chair_A* furniture/chair_B* furniture/chair_C furniture/couch*
furniture/pictureframe_standing_* halloween/crypt halloween/plaque* halloween/bench halloween/grave_* halloween/gravemarker_* halloween/gravestone
halloween/shrine* halloween/skull* halloween/pumpkin_orange_jackolantern halloween/pumpkin_yellow_jackolantern
medieval/building_archeryrange_blue medieval/building_barracks_blue medieval/building_blacksmith_blue medieval/building_castle_blue medieval/building_church_blue
medieval/building_home_* medieval/building_lumbermill_blue medieval/building_market_blue medieval/building_mine_blue medieval/building_tavern_blue medieval/building_tower_*
medieval/building_watermill_blue medieval/building_windmill_blue medieval/tent medieval/target medieval/weaponrack
restaurant/kitchencounter_* restaurant/stove_* restaurant/oven restaurant/fridge_* restaurant/kitchentable_sink* restaurant/chair_A restaurant/chair_B restaurant/jar_*
restaurant/ketchup restaurant/mustard restaurant/menu
bench evil_pot_* jack_o_lantern_* rocking_chair weaponrack_armed beehive stand_mixer flour_sack cakie honey_pot server_rack pteranodon_* pokey_cactus sandbox_dump_truck
sandbox_excavator sandbox_sandcastle weapon_shield_heater band_bass band_guitar band_violin band_lute band_accordion band_organ band_xylophone band_bassdrum band_synth
band_harpsichord sarge_penguin printer_hp plush_raccoon tool_tongs_rack tool_box* med_dummy med_stall med_lectern med_cage med_casks med_workbench med_banner med_scarecrow
med_wheel med_throne fire_extinguisher bookshelf_* bookcase_* sport_ball_machine sport_court_bench beach_lounger lost_suitcase_* lost_backpack_* yard_birdhouse_*
yard_chair_* acre_cross acre_obelisk acre_tablet_* pool_deck_* pool_sling_* pool_lounger_* pool_lawn_* pool_ducky_* pool_float_* town_grill town_bin waiting_chair
office_chair water_cooler tv_flat_stand choir_music_stand choir_chair choir_harp choir_case elec_* clock_grandfather clock_mantel clock_castle clock_angel clock_coffin
halo_box halo_locker toy_chest_* house_closet house_fan house_sewing_machine laundry_washer laundry_dryer laundry_detergent laundry_powder laundry_change laundry_vending
laundry_sock_jar coffee_espresso coffee_grinder coffee_pastry_dome coffee_tip_jar coffee_menu_board coffee_syrups coffee_beans market_scale market_crate_* market_register
market_spices carnival_popcorn carnival_cotton_candy carnival_ducks carnival_ring_toss carnival_striker carnival_teddy carnival_goldfish carnival_tickets carnival_fortune
carnival_snow_cone camera_red camera_teal camera_black
"""
# ...and those that hang: put on a wall, their back lies on it.
const HANGS := """
holy_sconce hell_sconce sconce_* hook_wall hook_coat hook_pegs hook_nail hook_bracket hook_rail hoop_wall power_lever_wall_* power_button_modern power_button_medieval power_plate_wall_*
power_wheel_* neon_sign neon_blade neon_wall uc_niche mu_label mu_sign mu_bell mu_doors choir_sign choir_doors lf_doors hw_sign wd_sign lf_sign tn_board tn_exit tn_sign tn_speaker
dungeon/banner_* dungeon/shelf_* dungeon/sword_shield* dungeon/torch_mounted dungeon/keyring_hanging furniture/pictureframe_large_* furniture/pictureframe_medium
furniture/pictureframe_small_* furniture/shelf_* medieval/ladder_wall restaurant/extractorhood restaurant/kitchencabinet* restaurant/shelf_papertowel* restaurant/towelrail
village/sign_tavern village/sign_cobbler village/sign_baker village/sign_smith village/sign_locksmith village/sign_fishmonger
apron_* tv_flat_mounted clock_school_mounted clock_cuckoo_mounted clock_halo_mounted clock_horns_mounted painting window
"""

# ...and those whose origin is not at their foot but in their middle or at their top: placed by it, half of a sign was in the ground.
const MIDDLE := """
tn_sign disco_ball power_pull_* power_plate_ceiling_*
"""

static var _lists := {}


# The words of a list, whatever ends its lines: git writes this file with \r\n on Windows, and the last word of every
# line would carry the \r along.
static func words(list: String) -> PackedStringArray:
	return list.replace("\r", " ").replace("\n", " ").split(" ", false)


static func _in(list: String, kind: String) -> bool:
	if not _lists.has(list):
		var whole := {}
		var starts := PackedStringArray()
		for w: String in words(list):
			if w.ends_with("*"):
				starts.append(w.left(-1))
			else:
				whole[w] = true
		_lists[list] = [whole, starts]
	var name := kind.get_slice(":", 1) if ":" in kind else kind
	if (_lists[list][0] as Dictionary).has(name):
		return true
	for s: String in _lists[list][1]:
		if name.begins_with(s):
			return true
	return false


static func hangs(kind: String) -> bool:
	return _in(HANGS, kind)


static func from_middle(kind: String) -> bool:
	return _in(MIDDLE, kind)


static func has(kind: String) -> bool:
	return _in(FRONT, kind) or hangs(kind)


# Which way the front goes, in degrees round the up axis (0: +z). `eye`: the way the builder's camera is turned. `wall`: the way the wall
# under the mouse faces, or nothing.
static func turn(kind: String, eye: Basis, wall := Vector3.ZERO) -> float:
	if wall != Vector3.ZERO and hangs(kind):
		return snappedf(rad_to_deg(atan2(wall.x, wall.z)), 0.01)   # (as the wall runs, crooked ones too)
	var back := eye.z * Vector3(1, 0, 1)   # (from what is looked at to who looks)
	if back.length() < 0.05:               # (straight down: whoever looks stands at the foot of the picture)
		back = -eye.y * Vector3(1, 0, 1) * signf(eye.z.y)
	return wrapf(snappedf(rad_to_deg(atan2(back.x, back.z)), 90.0), -180.0, 180.0)


# Is that (a hit's normal) a wall? Then the way it faces, else nothing.
static func wall(normal: Vector3) -> Vector3:
	var flat := normal * Vector3(1, 0, 1)
	return flat.normalized() if absf(normal.y) < 0.35 and flat.length() > 0.5 else Vector3.ZERO


# How far behind its own middle a thing's back is (+z its front), by what one sees of it; less than nothing if it was made hanging out in
# front of where it is put. A hair more, so that nothing thin lies in the wall's own face.
static func depth_behind(node: Node3D) -> float:
	var far := INF
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.visible or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:   # (a glow, a pane)
			continue
		var xf := m.transform
		var up := m.get_parent()
		while up != null and up != node and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		far = minf(far, (xf * m.mesh.get_aabb()).position.z)
	return 0.002 - far if far < INF else 0.0
