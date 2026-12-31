# scripts/building_owners.gd says which building script makes each kind (Dec 25: so the start needn't load all of them to ask). Every
# kind must come out just as when each script is asked in turn.
#   godot --headless -s res://tests/test_building_owners.gd
extends SceneTree

const HB = preload("res://scripts/hollow_buildings.gd")
const Tool = preload("res://tools/make_building_owners.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	var loaded := []
	for o: String in Tool.ORDER:
		if ResourceLoader.has_cached(_path(o)):
			loaded.append(o)
	check(loaded.size() <= 6, "reading hollow_buildings.gd alone loads hardly any of the building scripts (%s of %d)" % [loaded, Tool.ORDER.size()])
	# ...nor does reading a map (Dec 31: 98 scripts, 2.5 s of the first start with a new version, only to ask how many looks things have)
	var MapData: GDScript = load("res://scripts/map_data.gd")
	var pieces := 0
	for n in DirAccess.get_files_at("res://maps"):
		if n.ends_with(".json"):
			pieces += MapData.clean(JSON.parse_string(FileAccess.get_file_as_string("res://maps/" + n)))["pieces"].size()
	var more := []
	for o: String in Tool.ORDER + ["HouseShop", "MusicStore", "Bakery"]:
		if ResourceLoader.has_cached(_path(o)) and not o in loaded:
			more.append(o)
	check(pieces > 5000 and more.size() <= 2, "and the check of all the maps that come with the game (%d pieces) not many more (%s)" % [pieces, more])
	var off := []
	for kind: String in HB.KINDS:
		if HB.Owners.OF.get(kind, "?") != Tool.owner(HB, kind):
			off.append(kind)
	check(off.is_empty(), "every kind is with the script that makes it: else run tools/make_building_owners.gd (%s)" % [off.slice(0, 8)])
	var gone: Array = HB.Owners.OF.keys().filter(func(k): return not HB.KINDS.has(k))
	check(gone.is_empty(), "...and no kind is listed that there isn't (%s)" % [gone.slice(0, 8)])
	check(HB.MUSIC_PAINT == HB.MusicStore.PAINT and HB.MUSIC_PAINT_CLEAN == HB.MusicStore.PAINT_CLEAN, "the two paints named here are the music store's")
	var counts := []
	for kind: String in HB.KINDS:
		HB.use_owners = false
		var n := HB.count_looks(kind)
		HB.use_owners = true
		if n != HB.count_looks(kind) or n != HB.Owners.LOOKS.get(kind, -1):
			counts.append(kind)
	check(counts.is_empty() and HB.Owners.LOOKS.size() > 150, "every kind has as many looks as the table says: else run tools/make_building_owners.gd (%s)" % [counts.slice(0, 8)])
	var Models: GDScript = load("res://scripts/models.gd")
	var styles: Array = Models.ids().filter(func(id): return Models.count_styles(id) != Models.styles(id).size() or Models.styles(id).size() > 0 and not HB.Owners.STYLES.has(id))
	check(styles.is_empty() and HB.Owners.STYLES.size() > 40, "...and every model as many styles (%s)" % [styles.slice(0, 8)])
	var signs := ["", "Grace & Sons", "  two  spaces ", "a name that is far too long for any shop there is", "Mo{r}e|\\\\tea\n\t", "é à la carte ☕", " ".repeat(30) + "late"]
	check(HB.PIT_FIRES == HB.Firepit.FIRES and signs.all(func(s): return HB.clean_shop_sign(s) == HB.HouseShop.clean_sign(s)), "the fire pit's words and the shop's sign are read here as they are there")
	var sizes := []
	var stretch := []
	var looks := []
	for kind: String in HB.KINDS:
		HB.use_owners = true
		var a := [HB.size(kind), HB.scalable(kind)]
		var one := HB.make(kind, 1)
		HB.use_owners = false
		if a[0] != HB.size(kind):
			sizes.append(kind)
		if a[1] != HB.scalable(kind):
			stretch.append(kind)
		var two := HB.make(kind, 1)
		if _tree(one, true) != _tree(two, true):
			var three := HB.make(kind, 1)   # (some turn or swing by the clock: no two are ever alike)
			if _tree(three, true) == _tree(two, true) or _tree(one, false) != _tree(two, false):
				looks.append(kind)
			three.free()
		one.free()
		two.free()
	HB.use_owners = true
	check(sizes.is_empty(), "every kind is as big either way (%d kinds; %s)" % [HB.KINDS.size(), sizes])
	check(stretch.is_empty(), "...as resizable (%s)" % [stretch])
	check(looks.is_empty(), "...and made of the same parts (%s)" % [looks.slice(0, 12)])
	print("%d failures" % failures)
	quit(1 if failures > 0 else 0)


static func _path(o: String) -> String:
	return "res://scripts/%s.gd" % o.to_snake_case()


# What it is made of: every node's class, place and mesh size.
static func _tree(n: Node, places: bool) -> Array:
	var out := []
	for c: Node in [n] + n.find_children("*", "", true, false):
		var e := [c.get_class(), c.get_child_count()]
		if places and c is Node3D:
			e.append(c.transform)
		if c is MeshInstance3D and c.mesh != null:
			e.append_array([c.mesh.get_aabb(), c.mesh.get_surface_count()])
		out.append(e)
	return out
