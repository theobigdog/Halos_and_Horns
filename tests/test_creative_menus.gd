# Ted's Running Edits List, note 27 (Dec 18/20): the Creative menu overhaul and the notes that came with it.
#   godot --headless -s res://tests/test_creative_menus.gd
# The palette A to Z with its variants folded into one row (and a search listing them one by one), the grouped
# Kind / effect pickers, the top bar's drawers, names over effects on or off, padlocks over what a lock stops,
# curbs' pull tabs, the flickering street light as an option with a speed, water's flow, and dropping props.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const MapFx = preload("res://scripts/map_fx.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const CreativeMenus = preload("res://scripts/creative_menus.gd")

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261220)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	await frames(5)
	# ---- the menus as data ----
	var names := ["Cabin log 10", "barrel", "Cabin log 2", "★ Anvil", "Crate"]
	names.sort_custom(CreativeMenus.before)
	check(names == ["★ Anvil", "barrel", "Cabin log 2", "Cabin log 10", "Crate"], "A to Z ignores case and the ★ mark and puts numbers in order %s" % [names])
	var rows: Array = CreativeMenus.rows([["Hellish Blacksmith", "building:hell_blacksmith"], ["Tavern", "model:medieval/building_tavern_blue"],
			["Blacksmith", "model:medieval/building_blacksmith_blue"], ["Heavenly Blacksmith", "building:holy_blacksmith"], ["Anvil", "prop:anvil"]])
	check(rows.map(func(r): return r["label"]) == ["Anvil", "Blacksmith", "Tavern"], "a category's rows are A to Z, the three blacksmiths one row %s" % [rows.map(func(r): return r["label"])])
	var smith: Dictionary = rows[1]
	check(smith.get("family", false) and smith["members"].map(func(m): return m[0]) == ["Blacksmith", "Heavenly Blacksmith", "Hellish Blacksmith"],
			"...whose fly-out lists plain, Heavenly, Hellish %s" % [smith.get("members", [])])
	var lone: Array = CreativeMenus.rows([["Heavenly Blacksmith", "building:holy_blacksmith"], ["Anvil", "prop:anvil"]])
	check(lone.all(func(r): return not r.get("family", false)), "...and a variant alone in a category is a plain row")
	var gnames := {}
	for k in GroundBlock.KINDS:
		if not k in GroundBlock.OLD_GRASS:   # (Dec 21: one Grass with a slider)
			gnames[k] = GroundBlock.KINDS[k]
	var gg: Array = CreativeMenus.picker_groups(CreativeMenus.GROUND_GROUPS, gnames)
	check(not gg.any(func(g): return g[0] == "More") and gg.reduce(func(a, g): return a + g[1].size(), 0) == GroundBlock.KINDS.size() - GroundBlock.OLD_GRASS.size(),
			"every ground block kind is in one group of the Kind list (none left under More)")
	var fnames := {}
	for k in MapFx.KINDS:
		fnames[k] = str(k)
	var fg: Array = CreativeMenus.picker_groups(CreativeMenus.EFFECT_GROUPS, fnames)
	check(not fg.any(func(g): return g[0] == "More"), "...and every effect kind in one group of the effect list %s" % [fg.filter(func(g): return g[0] == "More")])

	# ---- in the editor ----
	# (a map with a lit jack-o'-lantern on it registers "jack_o_lantern_grin#1": Creative listed it as a second
	# "Jack-o'-lantern (grin)" with no picture: Ted, Dec 21)
	var lit_jack: String = PropLib.with_state("jack_o_lantern_grin", 1)
	check(lit_jack.contains("#") and PropLib.TYPES.has(lit_jack), "a lit jack-o'-lantern on a map is a type of its own (%s)" % lit_jack)
	var old_jack: Dictionary = MapData.clean({"pieces": [{"type": "prop", "prop": "jack_o_lantern_scary#1", "pos": [1, 0, 1]}]})
	check(old_jack["pieces"].any(func(q): return q.get("prop", "") == "jack_o_lantern_scary"), "...and one placed from that extra row still loads, as the plain one")
	main.open_editor()
	await frames(5)
	var ed = main.editor
	check(ed != null, "Creative opens")
	if ed == null:
		quit(1)
		return
	# the palette
	var names_seen := {}
	var twice := []
	var bare := []
	var copies := []
	var tips := []
	for e in ed._palette_buttons:
		var pb: Button = e[0]
		var shown := pb.text.replace(ed._switch_mark(), "").strip_edges().to_lower()
		if names_seen.has(shown) and names_seen[shown] != e[4]:
			twice.append("%s (%s, %s)" % [shown, names_seen[shown], e[4]])
		names_seen[shown] = e[4]
		if pb.icon == null:
			bare.append(e[4])
		if "#" in e[4] or "@" in e[4]:
			copies.append(e[4])
		if pb.tooltip_text != "":
			tips.append(e[4])
	check(copies.is_empty(), "a map's lit or resized copies of a prop are not listed as props of their own %s" % [copies])
	check(twice.is_empty(), "no two different things in the palette read the same %s" % [twice])
	check(bare.is_empty(), "everything in the palette has its picture %s" % [bare])
	check(tips.is_empty() and not ed._palette_families.any(func(f): return f[0].tooltip_text != ""), "no pop-up name covers the palette's pictures %s" % [tips.slice(0, 5)])
	var star_row: Array = ed._palette_buttons.filter(func(e): return e[4] == "prop:jack_o_lantern_grin")
	star_row[0][0].mouse_entered.emit()
	check(ed._palette_hint.text.contains("E in a round") and ed._palette_hint.text.length() > 18, "what E does shows on the line under the list (%s)" % ed._palette_hint.text)
	star_row[0][0].mouse_exited.emit()
	check(ed._palette_hint.text == "", "...and goes again")
	var fam: Array = []
	for f in ed._palette_families:
		if "Blacksmith" in (f[0] as Button).text:
			fam = f
	check(not fam.is_empty() and fam[2].size() == 3 and (fam[0] as Button).visible, "the palette shows the blacksmiths as one row (%s)" % [fam[0].text if not fam.is_empty() else "none"])
	var smiths: Array = ed._palette_buttons.filter(func(e): return "blacksmith" in e[4])
	check(smiths.size() >= 3 and smiths.all(func(e): return e[5] != "variant" or not e[0].visible), "...its variants tucked away at rest")
	if not fam.is_empty():
		ed.open_flyout(fam[0], fam[2])
		var col: VBoxContainer = ed._flyout.get_child(0)
		check(ed._flyout.visible and col.get_child_count() == 3 and "Heavenly" in (col.get_child(1) as Button).text, "...and opens a fly-out with the three of them")
		check(col.get_children().all(func(c): return c.tooltip_text == ""), "...with no pop-up names over them")
		ed.close_flyout()
		check(not ed._flyout.visible, "...which shuts again")
	ed._filter_palette("blacksmith")
	var found: Array = ed._palette_buttons.filter(func(e): return e[0].visible).map(func(e): return e[4])
	check(found.has("building:holy_blacksmith") and found.has("building:hell_blacksmith") and found.has("model:medieval/building_blacksmith_blue")
			and not ed._palette_families.any(func(f): return f[0].visible), "a search lists every variant on its own %s" % [found])
	ed._filter_palette("")
	check(not fam.is_empty() and fam[0].visible and not ed._palette_buttons.any(func(e): return e[5] == "variant" and e[0].visible), "...and clearing it folds them back")
	check(not ed._palette_buttons.any(func(e): return e[4] == "model:city/streetlight_flicker"), "the flickering street light is no longer its own palette piece")
	var sect: Array = ed._palette_sections.filter(func(s): return s[2] == "Special structures")
	if not sect.is_empty():
		var labels: Array = (sect[0][1] as Control).get_children().filter(func(c): return c is Button and c.visible).map(func(c): return c.text.strip_edges())
		var sorted := labels.duplicate()
		sorted.sort_custom(CreativeMenus.before)
		check(labels == sorted, "Special structures are A to Z %s" % [labels])
	# (the first time, behind a loading screen, the panels are made a part a frame and the lists filled in after that)
	var once := []
	for way in ["at once", "slowly", "slowly, a list opened first"]:
		var e2 = load("res://scripts/editor.gd").new()
		e2.main = main
		main.add_child(e2)
		if way != "at once":
			e2.fill_at_once = false
			await e2.get_ready()
			var first: int = e2._palette_buttons.size()   # (the spawns and the like, above the lists)
			check(e2._unfilled.size() > 20 and first < 40, "made %s: the lists are still empty (%d to come)" % [way, e2._unfilled.size()])
			var signs: Array = e2._palette_sections.filter(func(s): return s[2] == "Signs")[0]
			if way.contains("opened"):
				signs[0].pressed.emit()
				check(signs[1].visible and signs[1].get_child_count() > 5 and e2._palette_buttons.slice(first).all(func(b): return b[2] == signs[1]),
						"...one that is opened is filled there and then, by itself (%d)" % signs[1].get_child_count())
				e2._filter_palette("blacksmith")
				check(not e2._palette_buttons.any(func(b): return b[0].visible and "blacksmith" in b[4]) and e2._filter_due, "...and a search waits till all are in")
			var goes := 0
			while not e2._unfilled.is_empty() and goes < 5000:
				e2._fill_palette(0.5)
				goes += 1
			check(goes > 5 and goes < 5000, "...they fill in a few at a time (%d goes)" % goes)
			if way.contains("opened"):
				check(e2._palette_buttons.any(func(b): return b[0].visible and "blacksmith" in b[4]), "...then the search is done")
				e2._filter_palette("")
				signs[0].pressed.emit()
		e2.enter(MapData.empty_map())
		await create_timer(1.5).timeout   # (counts and lists that are brought up to date now and then)
		var got := [_panel_lines(e2.ui), e2._palette_buttons.map(func(b): return [b[0].text, b[1], b[3], b[4], b[5]])]
		if once.is_empty():
			once = got
		else:
			var other := range(mini(got[0].size(), once[0].size())).filter(func(i): return got[0][i] != once[0][i]).map(func(i): return "%s / %s" % [got[0][i], once[0][i]])
			check(got[0].size() == once[0].size() and other.is_empty(), "Creative's panels made %s are the same (%d parts, %d) %s" % [way, got[0].size(), once[0].size(), other.slice(0, 6)])
			check(got[1] == once[1], "...and its lists, in the same order (%d)" % got[1].size())
		e2.free()
	ed.enter(MapData.empty_map())
	# the top bar's drawers
	ed.open_drawer("File")
	check(ed.drawer_open(), "the top bar's File drawer opens")
	ed._close_drawers()
	check(not ed.drawer_open(), "...and shuts")
	# names over effects: one switch for them all, on to start with
	check(ed._fx_names_check != null and ed.effect_names == bool(ed._pref("effect_names", true)), "names over effects start on unless switched off before (%s)" % ed.effect_names)
	var e1: int = ed.place("effect", Vector3(6, 1, 6))
	var e2: int = ed.place("effect", Vector3(9, 1, 6))
	ed.select(e1)
	ed.set_effect_names(false)
	var tag1: Label3D = ed.nodes[e1].find_child("Tag", true, false)
	var tag2: Label3D = ed.nodes[e2].find_child("Tag", true, false)
	check(tag1 != null and tag2 != null and not tag1.visible and not tag2.visible, "names over effects off: none shows, not even the selected one's")
	var star: Node3D = ed.nodes[e2].find_child("Marker", true, false)
	check(star != null and star.is_visible_in_tree(), "...only their star markers")
	await frames(2)
	ed.set_view(Vector3(9, 1.0, 12), 0.0, 0.0)
	await frames(2)
	var star_at: Vector2 = ed.camera.unproject_position(ed.nodes[e2].global_position)
	check(ed._piece_under(star_at) == e2, "...which still pick their effect (%d, wanted %d)" % [ed._piece_under(star_at), e2])
	ed.select(-1)
	ed._click(star_at)
	check(ed.selected == e2 and ed._press_piece == e2, "...by a click")
	var ray0: Array = ed._mouse_ray(star_at)
	var ray1: Array = ed._mouse_ray(star_at + Vector2(60, 0))
	ed.grab(ray0[0], ray0[1])
	ed.drag_update(ray1[0], ray1[1], star_at + Vector2(60, 0))
	ed._end_drag(true)
	check(ed.map["pieces"][e2]["pos"][0] > 9.2, "...and drag it (x 9 -> %.2f)" % ed.map["pieces"][e2]["pos"][0])
	ed.select(e1)
	# a volleyball net is no wall to a throw, but a click on its mesh is a click on it
	var net: int = ed.place("building:volley_net", Vector3(9, 0, -9))
	await frames(2)
	ed.set_view(Vector3(9.4, 1.9, -5), 0.0, 0.0)
	await frames(2)
	var mesh_at: Vector2 = ed.camera.unproject_position(Vector3(9.4, 1.93, -9))
	check(net >= 0 and ed._piece_under(mesh_at) == net, "a click on a volleyball net's mesh picks the net (%d, wanted %d)" % [ed._piece_under(mesh_at), net])
	ed.select(e1)

	ed.set_effect_names(true)
	tag1 = ed.nodes[e1].find_child("Tag", true, false)
	tag2 = ed.nodes[e2].find_child("Tag", true, false)
	check(tag1.visible and tag2.visible, "...on: every effect's shows")
	ed.set_effect_names(false)
	ed._fx_kind.pick("fireflies")
	check(ed.map["pieces"][e1]["kind"] == "fireflies" and ed._fx_kind.group_of("fireflies") == "Nature", "an effect's kind comes from the grouped list (%s)" % ed.map["pieces"][e1]["kind"])
	await _direction_lines(ed)
	# the ground block's Kind, in groups
	var gi: int = ed.place("ground", Vector3(-10, 0, -10))
	ed.select(gi)
	ed._kind_pick.pick("border_wall")
	check(int(ed.map["pieces"][gi].get("look", 0)) == GroundBlock.KINDS.keys().find("border_wall") and ed._kind_pick.group_of("border_wall") == "World borders",
			"a ground block's Kind comes from the grouped list (World borders > %s)" % GroundBlock.KINDS["border_wall"])
	# the rows of house and cottage backs: a tick for the rough neighborhood (Ted, Dec 21)
	check(not ed._rough_row.visible, "a stone wall has no \"Rough neighborhood\" tick")
	for k in GroundBlock.ROUGHS:
		ed._kind_pick.pick(k)
		check(ed._rough_row.visible and not ed._rough_check.button_pressed and ed._kind_pick.group_of(k) == "World borders", "%s has one, off" % GroundBlock.KINDS[k])
		ed._rough_check.button_pressed = true
		check(ed.map["pieces"][gi].get("rough") == true and ed.nodes[gi].find_children("*", "GeometryInstance3D", true, false).any(func(n: GeometryInstance3D) -> bool:
				return n.material_override is ShaderMaterial and "#define ROUGH" in (n.material_override as ShaderMaterial).shader.code), "...ticked, the row is run down")
		ed._rough_check.button_pressed = false
		check(not ed.map["pieces"][gi].has("rough"), "...and unticked, it is as it was")
	ed._kind_pick.pick("border_wall")
	# padlocks over what a lock stops
	ed.toggle_locked()
	check(ed._lock_covers.size() >= 2 and ed._lock_covers.all(func(c): return c.visible), "locked: a padlock box over the position / turn / size block and the move buttons (%d)" % ed._lock_covers.size())
	ed.toggle_locked()
	check(not ed._lock_covers.any(func(c): return c.visible), "...gone when unlocked")
	var Locks = load("res://scripts/editor_locks.gd")
	check(Locks.Cover.HAZE.a >= 0.15 and Locks.Cover.HAZE.a <= 0.35 and Locks.Cover.EDGE > 1 and Locks.Cover.EDGE < Locks.ROW_EDGE,
			"...a hazy yellow box, its edge thinner than the Locked button's own")
	await frames(2)
	check(ed._insp_title.global_position.x >= ed._right_panel.global_position.x + 8.0, "the right-hand menu keeps clear of its panel's left edge (%.0f px)" % (ed._insp_title.global_position.x - ed._right_panel.global_position.x))
	# curbs' pull tabs
	var ci: int = ed.place("building:curb", Vector3(20, 0, 0))
	ed.select(ci)
	var tabs: Array = ed._tabs()
	check(tabs.size() == 4 and tabs.filter(func(t): return t[0] == 4).size() == 2 and tabs.filter(func(t): return t[0] == 5).size() == 2, "a curb has green and blue pull tabs (%d)" % tabs.size())
	var box0: AABB = ed._local_box(ed.nodes[ci])
	var left0: float = ed.nodes[ci].position.x + box0.position.x
	var right0: float = ed.nodes[ci].position.x + box0.end.x
	ed.pull_tab(4, 1)
	ed.drag_update(Vector3(right0 + 2.0, 30, 0), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	var cp: Dictionary = ed.map["pieces"][ci]
	var box1: AABB = ed._local_box(ed.nodes[ci])
	var left1: float = ed.nodes[ci].position.x + box1.position.x
	var right1: float = ed.nodes[ci].position.x + box1.end.x
	check(MapData.vec(cp.get("size", [1, 1, 1])).x > 1.2 and absf(left1 - left0) < 0.05 and right1 > right0 + 1.0,
			"pulling its green tab stretches it that way, the other end staying put (%.2f..%.2f -> %.2f..%.2f)" % [left0, right0, left1, right1])
	# the street light: flickering is an option, with a speed
	var si: int = ed.place("model:city/streetlight", Vector3(0, 0, 20))
	ed.select(si)
	check(ed._rows["street_flicker"].visible, "a street light has a Flickering option")
	ed.set_street_flicker(true)
	check(ed.map["pieces"][si]["model"] == "city/streetlight_flicker", "...which makes it the flickering one")
	ed.set_value(si, "flicker", 4)
	check(int(MapData.clean({"pieces": [ed.map["pieces"][si]]})["pieces"][0].get("flicker", 0)) == 4, "...its speed is kept in the map")
	ed.set_street_flicker(false)
	check(ed.map["pieces"][si]["model"] == "city/streetlight", "...and unticking it makes it steady again")
	var old: Dictionary = MapData.clean({"pieces": [{"type": "model", "model": "city/streetlight_flicker", "pos": [1, 0, 1]}]})
	check(old["pieces"][0]["model"] == "city/streetlight_flicker" and not old["pieces"][0].has("flicker"), "an old map's flickering street light loads as the flickering option, at its old speed")
	# water's flow
	var wi: int = ed.place("water", Vector3(0, 0, -20))
	ed.select(wi)
	check(ed._rows.has("water_flow") and ed._rows["water_flow"].visible, "water has a Flow slider")
	ed.set_value(wi, "flow", 7)
	var wc: Dictionary = MapData.clean({"pieces": [ed.map["pieces"][wi], {"type": "water", "pos": [0, 0, 0], "flow": 99}, {"type": "water", "pos": [0, 0, 0]}]})
	check(int(wc["pieces"][0]["flow"]) == 7 and int(wc["pieces"][1]["flow"]) == 10 and not wc["pieces"][2].has("flow"), "...kept in the map, 10 at most, and still water stays as it was")
	# ...completely still, how deep it is, and whether one wades in it (Dec 24: water_deep.gd)
	ed._water_flow.value = -1
	check(int(ed.map["pieces"][wi].get("flow", 0)) == -1 and ed._water_flow_words.text.contains("Completely still"), "...its left end is completely still (%s)" % ed._water_flow_words.text)
	check(ed._rows["water_depth"].visible and ed._rows["water_wade"].visible and ed._water_depth.value == 0 and not ed._water_wade.button_pressed and not ed._water_bed.visible,
			"water has a Depth slider, at the thin sheet, and one walks on it")
	ed._water_depth.value = 24
	check(absf(float(ed.map["pieces"][wi].get("depth", 0.0)) - 1.2) < 0.001 and ed._water_depth.get_meta("said").text.contains("1.20 m") and ed._water_bed.visible,
			"...1.20 m deep (%s)" % ed._water_depth.get_meta("said").text)
	check(absf((ed._boxes[wi] as AABB).size.y - 1.2) < 0.02, "...its yellow box as high (%.2f m)" % (ed._boxes[wi] as AABB).size.y)
	ed._water_wade.button_pressed = true
	ed._water_bed.button_pressed = false
	check(ed.map["pieces"][wi].get("wade", false) == true and ed.map["pieces"][wi].get("bare", false) == true, "...waded in, on whatever lies under it")
	ed._water_bed.button_pressed = true
	check(not ed.map["pieces"][wi].has("bare"), "...or on a bed of its own")
	var wi2: int = ed.place("water", Vector3(8, 0, -20))
	ed.select(wi2)
	ed.members = [wi]
	ed.set_value(wi2, "depth", 0.5)
	check(absf(float(ed.map["pieces"][wi]["depth"]) - 0.5) < 0.001 and absf(float(ed.map["pieces"][wi2]["depth"]) - 0.5) < 0.001, "...set for every selected water at once")
	ed.members = []
	# (a click picks the water; what is placed goes through it, onto its bed)
	var wi3: int = ed.place("water", Vector3(-60, 0, 60))
	ed.set_value(wi3, "depth", 0.8)
	ed.set_value(wi3, "wade", true)
	await process_frame
	await physics_frame
	await physics_frame
	ed.camera.global_position = Vector3(-59.7, 12, 60)
	ed.camera.look_at(Vector3(-59.7, 0, 59.999))
	var mid: Vector2 = ed.camera.unproject_position(Vector3(-59.7, 0.3, 60))
	check(ed._piece_under(mid) == wi3 and absf(ed._place_point(mid).y - 0.03) < 0.02, "a click picks water one wades in, and a thing placed there lies on its bed (piece %d, %.2f m)" % [ed._piece_under(mid), ed._place_point(mid).y])
	ed._water_depth.value = 0
	ed.select(wi)
	ed._water_depth.value = 0
	ed._water_wade.button_pressed = false
	ed._water_flow.value = 0
	check(["flow", "depth", "wade", "bare"].all(func(k: String) -> bool: return not ed.map["pieces"][wi].has(k)), "...and all of it back: the old sheet, not a key more %s" % [ed.map["pieces"][wi].keys()])
	# one Grass with a slider from moss to wildflowers (Dec 21: grass_growth.gd); the two older kinds load as they were
	var GG = GroundBlock.GrassGrowth
	var gri: int = ed.place("ground:grass", Vector3(-60, 0, -60))
	ed.select(gri)
	# (Dec 22: the kempt lawn has a stop of its own among them, so the slider's places aren't the stored numbers any more)
	check(ed._rows["grass_grow"].visible and GG.at_stop(int(ed._grow_slider.value)) == GG.LAWN and ed._grow_slider.max_value == GG.STOPS.size() - 1,
			"grass has a Growth slider, at the lawn (%d of %d)" % [int(ed._grow_slider.value), GG.STOPS.size() - 1])
	check(GG.words(0).begins_with("Moss") and GG.words(GG.MOST).contains("wildflowers"), "...its ends say moss and wildflowers (%s / %s)" % [GG.words(0), GG.words(GG.MOST)])
	ed._grow_slider.value = 0
	check(int(ed.map["pieces"][gri].get("grow", -1)) == 0 and ed.nodes[gri].find_children("*", "MultiMeshInstance3D", true, false).is_empty(), "...moved to moss, the map keeps it and nothing stands on the block (no domes: Dec 22)")
	ed._grow_slider.value = GG.stop_of(GG.MOST)
	check(int(ed.map["pieces"][gri].get("grow", -1)) == GG.MOST, "...and to the top")
	ed.undo()
	check(not ed.map["pieces"][gri].has("grow") and GG.at_stop(int(ed._grow_slider.value)) == GG.LAWN, "...one Ctrl+Z takes the whole drag back, to the lawn")
	ed._grow_slider.value = 3
	ed._grow_slider.value = GG.stop_of(GG.LAWN)
	check(not ed.map["pieces"][gri].has("grow"), "...and back at the lawn the key is gone again (an old map's lawn)")
	# a kempt lawn, like a golf course (Dec 22): a stop on the slider, and its own entry in the palette
	ed._grow_slider.value = GG.stop_of(GG.KEMPT)
	check(int(ed.map["pieces"][gri].get("grow", -1)) == GG.KEMPT and ed.nodes[gri].find_children("*", "MultiMeshInstance3D", true, false).is_empty()
			and str(ed._grow_slider.get_meta("said").text).contains("Kempt lawn"), "a kempt lawn is a stop on the slider: nothing stands up out of it (%s)" % ed._grow_slider.get_meta("said").text)
	check(int(MapData.clean({"pieces": [ed.map["pieces"][gri]]})["pieces"][0].get("grow", -1)) == GG.KEMPT, "...kept in the map")
	check(range(GG.STOPS.size()).all(func(i: int) -> bool: return GG.stop_of(GG.at_stop(i)) == i) and GG.STOPS.filter(func(g: int) -> bool: return g != GG.KEMPT) == range(GG.MOST + 1),
			"...and every other place on it still stores the number it always did, in order")
	ed._grow_slider.value = GG.stop_of(GG.LAWN)
	var kempt: String = "ground:" + GG.PRESET
	for word in ["lawn", "golf"]:
		check(ed._palette_buttons.any(func(e): return e[4] == kempt and word in e[1]), "typing \"%s\" in the palette finds it" % word)
	var ki: int = ed.place(kempt, Vector3(-60, 0, -40))
	check(GroundBlock.kind_of(ed.map["pieces"][ki]) == "grass" and int(ed.map["pieces"][ki].get("grow", -1)) == GG.KEMPT and FileAccess.file_exists("res://assets/thumbs/ground_%s.png" % GG.PRESET),
			"...and placed from there it is the one grass, set to it, with a picture in the palette")
	# (Dec 21: resized with the mouse it never grows past what the map keeps, 200 m, even while pulled)
	ed.set_value(gri, "grow", GG.MOST)
	ed.begin("scale")
	var biggest := 0.0
	for mx in [3000.0, 30000.0, -170.0, 30000.0]:
		ed.drag_update(Vector3(0, 50, 30), Vector3(0, -1, -0.5).normalized(), Vector2(mx, 0))
		for a in 3:
			biggest = maxf(biggest, float(ed.map["pieces"][gri]["size"][a]))
	ed._end_drag(false)
	check(biggest <= 200.0 and is_equal_approx(float(ed.map["pieces"][gri]["size"][0]), 4.0), "...pulled bigger with the mouse it stops at 200 m (%.0f), and Esc puts it back" % biggest)
	ed.set_value(gri, "grow", GG.LAWN)
	for ok in GroundBlock.OLD_GRASS:
		var oi: int = ed.place("ground:" + ok, Vector3(-60, 0, -50))
		ed.select(oi)
		var want: int = GG.MESSY if ok == "grass_messy" else GG.MEADOW
		check(ed._rows["grass_grow"].visible and GG.at_stop(int(ed._grow_slider.value)) == want and ed._kind_pick.current == "grass" and ed._kind_pick.group_of(ok) == "",
				"an older %s shows as Grass, on the slider at %d, and isn't in the Kind list itself" % [ok, want])
		check(int(ed.map["pieces"][oi]["look"]) == GroundBlock.KINDS.keys().find(ok) and not ed.map["pieces"][oi].has("grow"), "...until the slider moves")
		ed._kind_pick.pick("grass")
		check(int(ed.map["pieces"][oi]["look"]) == GroundBlock.KINDS.keys().find(ok), "...picking Grass for it changes nothing")
		ed._grow_slider.value = GG.stop_of(want + 1)
		check(int(ed.map["pieces"][oi]["look"]) == 0 and int(ed.map["pieces"][oi]["grow"]) == want + 1, "...moved, it is the one grass at that place")
	# marble and granite tile floors, each with its stones (Dec 21)
	for tk in ["marble", "granite"]:
		var ti: int = ed.place("ground:" + tk, Vector3(-70, 0, -60))
		ed.select(ti)
		var stones: Array = GroundBlock.styles(tk)
		check(ed._style_row.visible and (ed._style_row.get_child(0) as Label).text == "Stone" and ed._style_pick.item_count == stones.size(), "a %s floor has a Stone list (%d)" % [tk, stones.size()])
		ed._style_pick.select(2)
		ed._style_pick.item_selected.emit(2)
		check(int(ed.map["pieces"][ti].get("style", 0)) == 2 and int(MapData.clean({"pieces": [ed.map["pieces"][ti]]})["pieces"][0].get("style", 0)) == 2, "...picking %s keeps it in the map" % stones[2])
		check(not ed._rows["grass_grow"].visible, "...and no grass slider")
	# a piece built the same whatever is picked has no row to pick it from; its neighbors in the lists keep theirs
	for row: Array in [["model:city/road_straight", "look", false], ["model:city/road_crossing_end", "look", false], ["model:city/road_crossing_plain", "look", false], ["model:city/road_crossing_plain_end", "look", false], ["model:city/bench", "look", true],
			["building:palm", "look", false], ["building:arborvitae", "look", false], ["building:oak", "look", true]]:
		var ri: int = ed.place(row[0], Vector3(-75, 0, -70))
		ed.select(ri)
		check(ed._rows[row[1]].visible == row[2], "%s has %s Appearance row" % [row[0], "an" if row[2] else "no"])
	# the crosswalk on plain asphalt lies beside the others in the lists (Dec 23)
	var street_rows: Array = ed._palette_buttons.filter(func(e): return "road" in e[4] and "crossing" in e[4]).map(func(e): return [e[2], e[0].text.strip_edges()])
	var plain_rows: Array = street_rows.filter(func(r): return "plain asphalt" in r[1].to_lower())
	check(plain_rows.size() > 0 and plain_rows.all(func(r): return street_rows.any(func(o): return o[0] == r[0] and "at the end" in o[1].to_lower() and not "plain" in o[1].to_lower())),
			"the crosswalk on plain asphalt is listed wherever the other crosswalks are (%d lists)" % plain_rows.size())
	check(plain_rows.size() % 2 == 0 and plain_rows.filter(func(r): return "at the end" in r[1].to_lower()).size() * 2 == plain_rows.size(), "...and so is the one with its stripes at the end")
	# ...each with its curbs to choose, off as it comes (Dec 24)
	for px: String in ["city/road_crossing_plain", "city/road_crossing_plain_end"]:
		var pxi: int = ed.place("model:" + px, Vector3(-75, 0, -110))
		ed.select(pxi)
		check(ed._style_row.visible and ed._style_pick.item_count == 2 and ed._style_pick.selected == 0 and ed._style_pick.get_item_text(1) == "Curbs on both sides", "%s lets you choose its curbs" % px)
		ed._style_pick.select(1)
		ed._style_pick.item_selected.emit(1)
		check(int(MapData.clean({"pieces": [ed.map["pieces"][pxi]]})["pieces"][0].get("style", 0)) == 1, "...and the map keeps them")
	# ...but a color puts the wear over a road too, so the row comes with the color and goes with it
	var rdi: int = ed.place("model:city/road_straight", Vector3(-75, 0, -90))
	ed.select(rdi)
	var bare_road: bool = not ed._rows["look"].visible
	ed.set_value(rdi, "color", "#4060a0", "road-color")
	check(bare_road and ed._rows["look"].visible and ed._look_pick.item_count == load("res://scripts/models.gd").LOOK_NAMES.size(), "a road given a color gets its Appearance row")
	ed._look_pick.item_selected.emit(3)
	check(int(ed.map["pieces"][rdi].get("look", 0)) == 3 and ed._look_pick.selected == 3, "...and an appearance picked there is kept")
	ed.undo()
	check(ed._rows["look"].visible, "...the appearance undone, the row stays")
	ed.undo()
	check(ed.selected == rdi and not ed.map["pieces"][rdi].has("color") and not ed._rows["look"].visible, "...the color undone, it goes again")
	for wreck: Array in [["city/car_wreck_burnt", false], ["city/car_wreck_old", true]]:
		var wri: int = ed.place("model:" + str(wreck[0]), Vector3(-75, 0, -80))
		ed.select(wri)
		check(ed._style_row.visible == wreck[1] and not ed._rows["color"].visible, "%s has %s paints, and no tint" % [wreck[0], "its" if wreck[1] else "no"])
	# the privacy fence: its style and its wood, ticked apart (Dec 22)
	var fi: int = ed.place("ground:edge_privacy", Vector3(-75, 0, -60))
	ed.select(fi)
	check(ed._style_row.visible and (ed._style_row.get_child(0) as Label).text == "Style" and ed._style_btn.visible and not ed._style_pick.visible and ed._style_btn.text == "Framed boards, cedar", "a privacy fence has a Style button (%s)" % ed._style_btn.text)
	ed._open_style_box()
	ed._style_ticked(0, 4)
	ed._style_ticked(1, 3)
	check(int(ed.map["pieces"][fi].get("style", 0)) == 23 and ed._style_btn.text == "Lattice top, white paint" and ed._style_checks.size() == 2, "...its chooser takes a style and a wood apart (%s)" % ed._style_btn.text)
	ed._style_box.visible = false
	# its gates have the same two rows, and the tent a color and a condition (Dec 23)
	for e: Array in [["yard/privacy_gate_push", 1, 2, "Dog-eared boards, dark stain", 7], ["medieval/tent", 5, 2, "Black and red, tattered", 17]]:
		var ti: int = ed.place("model:" + e[0], Vector3(-85, 0, -60))
		ed.select(ti)
		ed._open_style_box()
		ed._style_ticked(0, e[1])
		ed._style_ticked(1, e[2])
		check(int(ed.map["pieces"][ti].get("style", 0)) == e[4] and ed._style_btn.text == e[3] and ed._style_checks.size() == 2, "%s: two rows to choose from (%s)" % [e[0], ed._style_btn.text])
		ed._style_box.visible = false
	# the light-up dance floor: Speed, Stopped to fast, and a white light (Dec 21)
	var HBs = load("res://scripts/hollow_buildings.gd")
	var DF = HBs.DanceFloor
	var di: int = ed.place("building:dance_floor", Vector3(-80, 0, -60))
	ed.select(di)
	check(ed._rows["dance_tempo"].visible and int(ed._tempo_slider.value) == DF.TEMPO and DF.tempo_words(DF.TEMPO) == "Usual speed" and DF.tempo_words(0) == "Stopped",
			"a dance floor has a Speed slider at the usual speed, its left end Stopped")
	ed._tempo_slider.value = 0
	check(int(ed.map["pieces"][di].get("tempo", -1)) == 0 and ed.nodes[di].find_child("DanceFloor", true, false) != null, "...set to Stopped, the map keeps it")
	check(DF.LOOKS[DF.WHITE] == "White light" and HBs.look_names("dance_floor").has("White light"), "...and White light is one of its looks")
	ed.set_value(di, "look", DF.WHITE)
	var dc: Dictionary = MapData.clean({"pieces": [ed.map["pieces"][di], {"type": "building", "kind": "dance_floor", "pos": [0, 0, 0], "tempo": 99, "look": 9}]})
	check(int(dc["pieces"][0]["look"]) == DF.WHITE and int(dc["pieces"][0]["tempo"]) == 0 and int(dc["pieces"][1]["tempo"]) == DF.TEMPOS.size() - 1 and int(dc["pieces"][1]["look"]) == DF.LOOKS.size() - 1,
			"...kept in the map, held to the slider's ends")
	ed._tempo_slider.value = DF.TEMPO
	check(not ed.map["pieces"][di].has("tempo"), "...and back at the usual speed the key is gone")
	check(not ed._rows["bright"].visible, "...and a dance floor has no Brightness slider")
	# Brightness on everything that gives off light (Dec 21: light_dim.gd)
	var LD = load("res://scripts/light_dim.gd")
	var sli: int = ed.place("model:city/streetlight", Vector3(-90, 0, -60))
	ed.select(sli)
	var lamp_e := func(i: int) -> float:
		var ls: Array = ed.nodes[i].find_children("*", "Light3D", true, false)
		return -1.0 if ls.is_empty() else (ls[0] as Light3D).light_energy
	var lamp_base := func(i: int) -> float:
		for n in ed.nodes[i].find_children("*", "", true, false):
			if n.get_script() == load("res://scripts/lamp.gd"):
				return n.base
		return -1.0
	var usual_base: float = lamp_base.call(sli)
	check(ed._rows["bright"].visible and int(ed._bright_slider.value) == LD.USUAL and LD.words(LD.USUAL) == "As made" and LD.words(0) == "Off" and usual_base > 0.0,
			"a street light has a Brightness slider, as made in the middle, its left end Off")
	ed._bright_slider.value = 0
	check(int(ed.map["pieces"][sli].get("bright", -1)) == 0 and lamp_base.call(sli) == 0.0 and lamp_e.call(sli) <= 0.0, "...at Off the map keeps 0 and the lamp gives no light")
	ed._bright_slider.value = LD.STEPS
	check(int(ed.map["pieces"][sli].get("bright", -1)) == LD.STEPS and is_equal_approx(lamp_base.call(sli), usual_base * 2.0), "...at the right end twice as bright")
	ed._bright_slider.value = LD.USUAL
	check(not ed.map["pieces"][sli].has("bright") and is_equal_approx(lamp_base.call(sli), usual_base), "...and back in the middle the key is gone and it is as made")
	var hli: int = ed.place("building:hell_brazier", Vector3(-95, 0, -60))
	ed.select(hli)
	check(ed._rows["bright"].visible, "...a brazier, the hellish and heavenly lamps and the sconces have it too")
	var bench: int = ed.place("model:city/bench", Vector3(-99, 0, -60))
	ed.select(bench)
	check(not ed._rows["bright"].visible, "...not something unlit")
	var bc: Dictionary = MapData.clean({"pieces": [{"type": "model", "model": "city/streetlight", "pos": [0, 0, 0], "bright": 99},
			{"type": "model", "model": "halloween/post_lantern", "pos": [0, 0, 0], "bright": -3}, {"type": "building", "kind": "holy_sconce", "pos": [0, 0, 0], "bright": "x"},
			{"type": "building", "kind": "dance_floor", "pos": [0, 0, 0], "bright": 4}, {"type": "model", "model": "halloween/lantern_hanging", "pos": [0, 0, 0], "bright": 7}]})
	var bv: Array = bc["pieces"].slice(0, 5).map(func(q): return q.get("bright", "-"))
	check(bv == [LD.STEPS, 0, "-", "-", 7], "...the host holds it to 0..%d, drops it when broken or on something unlit %s" % [LD.STEPS, bv])
	# mid-air props and gravity
	ed._arm("prop:crate")
	ed.lift_placing(1)
	ed.lift_placing(1)
	check(is_equal_approx(ed.place_lift, 2.0 * ed.grid), "PageUp while placing lifts the piece off the ground (%.2f m)" % ed.place_lift)
	ed._arm("prop:barrel")
	check(ed.place_lift == 0.0, "...and a new piece starts on the ground again")
	ed.placing = ""
	var a: int = ed.place("prop:crate", Vector3(-20, 0, 20))
	var b: int = ed.place("prop:crate", Vector3(-20, 0, 20))
	ed.set_value(a, "pos", Vector3(-20, 4, 20))
	ed.set_value(b, "pos", Vector3(-20, 9, 20))
	ed.select(b)
	ed.members = [a]
	ed._sync_inspector()
	check(ed._rows["buttons2"].get_node("Drop").visible, "two props selected: the Drop (gravity) button shows")
	await frames(2)
	ed.settle_selected()
	var ya: float = ed.map["pieces"][a]["pos"][1]
	var yb: float = ed.map["pieces"][b]["pos"][1]
	var h: float = PropLib.height(PropLib.scaled("crate", 1.0, 0))
	check(ya < 0.3 and ya > -0.3, "Drop lets the lower crate fall to the ground (y %.2f)" % ya)
	check(absf(yb - ya - h) < 0.05, "...and the upper one lands on it (%.2f above, a crate is %.2f tall)" % [yb - ya, h])
	ed.undo()
	check(is_equal_approx(ed.map["pieces"][a]["pos"][1], 4.0) and is_equal_approx(ed.map["pieces"][b]["pos"][1], 9.0), "...and one Ctrl+Z hangs them both back up")
	ed.select(a)
	ed.members = []
	ed._sync_inspector()
	await frames(2)
	var hl: CheckBox = ed._prop_hp_lock
	# (across only: headless, the panel has no height)
	check(hl.text == "Health-Lock" and hl.is_visible_in_tree() and hl.get_global_rect().position.x >= ed._right_panel.get_global_rect().position.x
			and hl.get_global_rect().end.x <= ed._right_panel.get_global_rect().end.x,
			"a prop's health has its own Health-Lock, inside the right-hand menu (%s in %s)" % [hl.get_global_rect(), ed._right_panel.get_global_rect()])
	# a real stack: three layers of four crates set flush side by side, a barrel and a crate lying on its side on top,
	# all one group, built in the air against a wall
	var stack := []
	var wall: int = ed.place("block", Vector3(-20, 0, -20))
	ed.set_value(wall, "size", Vector3(6, 12, 1))
	ed.set_value(wall, "pos", Vector3(-20, 6, -20))
	var w: float = PropLib.dims("crate").x
	for layer in [2, 0, 1]:   # (not built in order)
		for k in 4:
			var ci2: int = ed.place("prop:crate", Vector3(-20, 0, -15))
			ed.set_value(ci2, "pos", Vector3(-20.0 + (k % 2) * w, 3.0 + layer * h, -19.5 + w * 0.5 + (k / 2) * w))
			stack.append([ci2, layer])
	var bar: int = ed.place("prop:barrel", Vector3(-20, 0, -15))
	ed.set_value(bar, "pos", Vector3(-20, 3.0 + 3 * h + 0.4, -19.5 + w * 0.5 + w))
	var side: int = ed.place("prop:crate", Vector3(-20, 0, -15))
	ed.set_value(side, "rot", Vector3(0, 0, 90))
	ed.set_value(side, "pos", Vector3(-20.0 + w * 1.5, 3.0 + 3 * h + 0.6 + w * 0.5, -19.5 + w * 0.5))
	ed.select(stack[0][0])
	for e in stack.slice(1) + [[bar, 3], [side, 3]]:
		ed.toggle_member(e[0])
	ed.group_selected()
	ed.select(-1)
	ed.select(stack[5][0])
	check(ed.members.size() == 13, "one click picks the whole group (%d)" % (ed.members.size() + 1))
	await frames(3)
	var flat: Array = stack.map(func(e): return [ed.map["pieces"][e[0]]["pos"][0], ed.map["pieces"][e[0]]["pos"][2]])
	ed.settle_selected()
	var off: Array = stack.filter(func(e): return absf(ed.map["pieces"][e[0]]["pos"][1] - e[1] * h) > 0.02)
	check(off.is_empty(), "Drop brings the whole group down together: three layers of four, each resting on the one below %s" % [stack.map(func(e): return "%d:%.3f" % [e[1], ed.map["pieces"][e[0]]["pos"][1]])])
	check(flat == stack.map(func(e): return [ed.map["pieces"][e[0]]["pos"][0], ed.map["pieces"][e[0]]["pos"][2]]), "...straight down, none sideways")
	check(absf(ed.map["pieces"][bar]["pos"][1] - 3 * h) < 0.02 and absf(ed.map["pieces"][side]["pos"][1] - 3 * h - w * 0.5) < 0.02,
			"...with the barrel and the crate on its side on top (%.3f, %.3f)" % [ed.map["pieces"][bar]["pos"][1] - 3 * h, ed.map["pieces"][side]["pos"][1] - 3 * h - w * 0.5])
	ed.undo()
	check(stack.all(func(e): return absf(ed.map["pieces"][e[0]]["pos"][1] - 3.0 - e[1] * h) < 0.002), "...one Ctrl+Z hangs the whole stack back up")
	ed.map["pieces"][stack[1][0]]["locked"] = true
	ed.select(stack[5][0])
	check(ed._settle_ids().size() == 13, "...a locked prop in the group stays out of it (%d)" % ed._settle_ids().size())
	# Fixed in place: Drop leaves it, and what's above settles on it
	var fx1: int = ed.place("prop:crate", Vector3(-26, 0, 0))
	var on1: int = ed.place("prop:crate", Vector3(-26, 0, 0))
	ed.set_value(fx1, "pos", Vector3(-26, 2, 0))
	ed.set_value(on1, "pos", Vector3(-26, 6, 0))
	ed.set_value(fx1, "fixed", true)
	ed.select(fx1)
	ed._sync_inspector()
	check(not ed._rows["buttons2"].get_node("Drop").visible, "no Drop button for a prop fixed in place")
	ed.members = [on1]
	await frames(3)
	ed.settle_selected()
	check(is_equal_approx(ed.map["pieces"][fx1]["pos"][1], 2.0) and absf(ed.map["pieces"][on1]["pos"][1] - 2.0 - h) < 0.02,
			"Drop leaves a fixed prop hanging and lands the other on it (%.2f, %.2f)" % [ed.map["pieces"][fx1]["pos"][1], ed.map["pieces"][on1]["pos"][1]])
	# hell brings its Hellscape, unless a backdrop was chosen
	ed.map["backdrop"] = "none"
	ed.set_terrain("hell")
	check(ed.map["backdrop"] == "hellscape", "picking the hell land picks the Hellscape backdrop (%s)" % ed.map["backdrop"])
	ed.set_terrain("")
	ed.map["backdrop"] = "city"
	ed.set_terrain("hell")
	check(ed.map["backdrop"] == "city", "...but never over a backdrop somebody chose (%s)" % ed.map["backdrop"])
	ed.set_terrain("")
	ed.map["backdrop"] = "none"
	ed.set_terrain("snowfield")
	ed.set_terrain("hell")
	check(ed.map["backdrop"] == "hellscape", "...while the last land's own mountains make way (%s)" % ed.map["backdrop"])
	si = ed.place("model:city/streetlight", Vector3(0, 0, 25))
	ed.select(si)
	check(not ed._rows["buttons2"].get_node("Drop").visible, "...no Drop button for a street light")

	# a map that's getting too big says so, and is still allowed (Ted, Dec 22)
	ed.set_setting("size", 50.0)
	check(ed._size_note.text == "100 m across" and MapData.too_big(50.0) == "", "100 m across is fine (%s)" % ed._size_note.text)
	ed.set_setting("size", 60.0)
	check(ed.map["size"] == 60.0 and "too big" in ed._size_note.text and ed.status.text == MapData.too_big(60.0) and "120 m" in ed.status.text,
			"120 m across warns but still works (%s / %s)" % [ed._size_note.text, ed.status.text])

	print("\n%s: %d failure(s)" % ["FAILED" if failures else "ALL PASS", failures])
	quit(1 if failures else 0)


# Red, green and blue on a piece: its own +X, +Y and +Z (Dec 24, editor_axes.gd).
func _direction_lines(ed) -> void:
	var ax = ed._axes
	ed.set_axes_everywhere(false)
	ed.select(-1)
	await _lines_done(ax)
	check(ax.rows.size() == 1 and ax.rows[0][0] == -1 and ax.rows[0][1] == Transform3D.IDENTITY and is_equal_approx(ax.rows[0][2], 2.0), "nothing selected: only the middle of the map has direction lines, 2 m long")
	var a: int = ed.place("prop:crate", Vector3(-20, 0, 5))
	var b: int = ed.place("model:medieval/building_tavern_blue", Vector3(-30, 0, 5))
	var c: int = ed.place("prop:bench", Vector3(-20, 0, 9))
	ed.set_value(a, "rot", Vector3(0, 90, 0))
	ed.select(a)
	ed.toggle_member(b)
	await _lines_done(ax)
	var on: Array = ax.rows.slice(1).map(func(r): return r[0])
	check(on == [a, b] and ax.rows[1][3], "...then one on each selected piece (%s)" % [on])
	var way: Basis = ax.rows[1][1].basis
	check(way.x.is_equal_approx(Vector3(0, 0, -1)) and way.y.is_equal_approx(Vector3.UP) and way.z.is_equal_approx(Vector3.RIGHT), "...turned with its piece (%s)" % [way])
	check(ax.rows[1][2] >= 0.3 and ax.rows[1][2] < 1.0 and is_equal_approx(ax.rows[2][2], 2.0), "...as long as suits it: %.2f m on a crate, %.2f m on a tavern" % [ax.rows[1][2], ax.rows[2][2]])
	# dragged by the mouse, they go along at once
	ed.select(a)
	await _lines_done(ax)
	ed.begin("move")
	ed.nodes[a].position = Vector3(-18, 1, 5)
	await process_frame
	await process_frame
	check((ax.rows[1][1] as Transform3D).origin.is_equal_approx(Vector3(-18, 1, 5)), "...and move with it while it is dragged")
	ed._end_drag(false)
	# the View menu's switch: every piece there is, kept up to date
	ed._axes_check.button_pressed = true
	check(ax.everywhere and ed._pref("axes_everywhere", false) == true, "the View menu's switch is remembered")
	check(await _lines_match(ed), "...and puts them on all %d pieces" % ed.map["pieces"].size())
	ed.set_value(c, "pos", Vector3(-24, 0, 9))
	check(await _lines_match(ed), "...they follow a move")
	ed.undo()
	check(await _lines_match(ed), "...and its undo")
	ed.select(b)
	ed.delete_selected()
	check(await _lines_match(ed), "...a piece deleted")
	ed.undo()
	check(await _lines_match(ed), "...and put back")
	ed.select(a)
	ed.duplicate_selected()
	ed._put_copy(Vector3(-26, 0, 20))
	check(await _lines_match(ed), "...a copy put down")
	var other: Dictionary = ed.piece(c).duplicate(true)
	other["id"] = "theirs1"
	other["pos"] = [-28.0, 0.0, 22.0]
	ed._synced = ed._shared_view(ed.map)
	ed.apply_remote([{"o": "put", "id": "theirs1", "p": other}])
	check(await _lines_match(ed), "...another builder's piece")
	other["rot"] = [0.0, 45.0, 0.0]
	ed.apply_remote([{"o": "put", "id": "theirs1", "p": other}])
	check(await _lines_match(ed), "...and them turning it")
	ed.apply_remote([{"o": "del", "id": "theirs1"}])
	check(await _lines_match(ed), "...and taking it away")
	ed.root.visible = false
	check(not ax.is_visible_in_tree() and main.world_root != null and main.world_root.find_child("DirectionLines", true, false) == null, "they hang under Creative: gone in a test play")
	ed.root.visible = true
	ed.set_axes_everywhere(false)
	ed.select(-1)
	await _lines_done(ax)
	check(ax.rows.size() == 1, "switched off, they are gone again")


func _lines_done(ax) -> void:
	for i in 40:
		await process_frame
		if not ax.dirty and i > 1:
			return


# A mark on every piece, just where and how its node stands?
func _lines_match(ed) -> bool:
	await _lines_done(ed._axes)
	var seen := {}
	for r: Array in ed._axes.rows.slice(1):
		var n: Node3D = ed.nodes[r[0]]
		if seen.has(r[0]) or not (r[1] as Transform3D).is_equal_approx(n.global_transform.orthonormalized()):
			return false
		seen[r[0]] = true
	return seen.size() == ed.map["pieces"].size() and seen.size() == ed.nodes.size()


# What is in the panels, part by part.
func _panel_lines(n: Node, out := []) -> Array:
	var line := n.get_class()
	if n is Control:
		line += " %s %s" % [n.visible, n.tooltip_text]
	if n is Button or n is Label:
		line += " " + n.text
	if n is Button and n.icon != null:
		line += " with a picture"
	if n is OptionButton:
		line += " %d" % n.item_count
	out.append(line)
	for c in n.get_children():
		_panel_lines(c, out)
	return out
