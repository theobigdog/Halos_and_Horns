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
	var off := []
	for kind: String in HB.KINDS:
		if HB.Owners.OF.get(kind, "?") != Tool.owner(HB, kind):
			off.append(kind)
	check(off.is_empty(), "every kind is with the script that makes it: else run tools/make_building_owners.gd (%s)" % [off.slice(0, 8)])
	var gone: Array = HB.Owners.OF.keys().filter(func(k): return not HB.KINDS.has(k))
	check(gone.is_empty(), "...and no kind is listed that there isn't (%s)" % [gone.slice(0, 8)])
	check(HB.MUSIC_PAINT == HB.MusicStore.PAINT and HB.MUSIC_PAINT_CLEAN == HB.MusicStore.PAINT_CLEAN, "the two paints named here are the music store's")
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
