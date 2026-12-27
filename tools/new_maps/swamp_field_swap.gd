# Puts finished structures (scripts/swamp_field.gd) in the Lava Swamp in place of the plain blocks that lava_swamp_cover.gd stood there for
# them, and leaves every other piece as and where it is. Which group of blocks becomes what, and where: tools/swamp_field_places.json,
# written by tools/swamp_field_build.py (one piece for a group, or a list of them: a road's stretches). To be run again whenever more of them are finished, or after one was built anew.
#   godot --headless --path . -s res://tools/new_maps/swamp_field_swap.gd [-- --only=pylon_sw,road_e] [--map=res://maps/lava_swamp.json]
# Not used by the game.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PLACES := "res://tools/swamp_field_places.json"


func _initialize() -> void:
	var path := "res://maps/lava_swamp.json"
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
		elif a.begins_with("--map="):
			path = a.trim_prefix("--map=")
	var m := MapData.clean(JSON.parse_string(FileAccess.get_file_as_string(path)))
	var before: int = m["pieces"].size()
	var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
	for group: String in places:
		if not only.is_empty() and not group in only:
			continue
		var all: Array = places[group] if places[group] is Array else [places[group]]
		var pieces := all.map(func(to: Dictionary) -> Dictionary: return {"type": "building", "kind": to["kind"], "look": int(to["look"]), "pos": to["pos"], "rot": to["rot"]})
		var kinds := all.map(func(to: Dictionary) -> String: return to["kind"])
		var first := -1
		var gone := 0
		var kept := []
		for p: Dictionary in m["pieces"]:
			if p["type"] == "block" and p.get("group", "") == group:
				gone += 1
			elif not (p["type"] == "building" and all.any(func(to: Dictionary) -> bool: return p["kind"] == to["kind"] and (all.size() > 1 or MapData.vec(p["pos"]).distance_to(MapData.vec(to["pos"])) < 0.6))):      # (its last version)
				kept.append(p)
				continue
			if first < 0:
				first = kept.size()
		if first < 0:
			print("  ! %s: no blocks and no finished piece on the map" % group)
			continue
		for k in pieces.size():
			kept.insert(first + k, pieces[k])
		m["pieces"] = kept
		print("%s: %s at %s%s" % [group, ", ".join(kinds), pieces.map(func(p: Dictionary) -> Array: return p["pos"]), ", for %d blocks" % gone if gone > 0 else ", again"])
	var c := MapData.clean(m)
	if c["pieces"].size() != m["pieces"].size():
		push_error("%d pieces were thrown out: nothing written" % (m["pieces"].size() - c["pieces"].size()))
		quit(1)
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(MapData.to_text(c))
	f.close()
	print("%d pieces, %d before" % [c["pieces"].size(), before])
	quit()
