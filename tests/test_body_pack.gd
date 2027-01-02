# The stock sets' pieces that come ready built with the game (piece_cache.gd SHIPPED, scripts/body_pack.gd):
#   - built here (tools/make_body_pack.gd) they must be up to date: a new or changed skin makes this fail until it is run
#     again. They aren't in git, so a checkout may have none: the release workflow builds them, and asks the finished game
#     the same question before it is attached to the release
#   - the export takes them along (and leaves tools/ and steam/ out), for Windows and Linux
#   - the owner-only set is among them, and still in nobody else's Wardrobe
#   godot --headless -s res://tests/test_body_pack.gd
extends SceneTree

const BodyPack = preload("res://scripts/body_pack.gd")
const PieceCache = preload("res://scripts/piece_cache.gd")
const Characters = preload("res://scripts/characters.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")

var failures := 0
var _looked := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# A piece whose nodes run a class made inside another script can only be kept when _scan finds that class from the
# piece's own skin. One builder makes many skins, so one that misses it goes unnoticed until it is built first.
func _inner_lost(keys: Array) -> Array:
	var lost := []
	for k: String in keys:
		var path := k.get_slice("|", 1)
		var ps: PackedScene = PieceCache._kept(k, k) if k.begins_with("piece|") else null
		if ps == null:
			continue
		var root := ps.instantiate()
		var wants := root.find_children("*", "", true, false).filter(func(n): return n.has_meta("pc_inner")).map(func(n): return n.get_meta("pc_inner"))
		root.free()
		if wants.is_empty():
			continue
		PieceCache._inner.clear()
		PieceCache._scan(load(path))
		for w in wants:
			_looked += 1
			if not PieceCache._inner.has(PieceCache._inner_script(w)):
				lost.append("%s %s of %s" % [path.get_file(), str(w[1][-1]), str(w[0]).get_file()])
	print("      %d nodes that run such a class" % _looked)
	return lost


func _run() -> void:
	var all := BodyPack.looks()
	check(all.size() > 60, "every stock set is covered (%d)" % all.size())
	check(BodyPack.unknown().is_empty(), "every stock set's sources have a hash%s" % ("" if BodyPack.unknown().is_empty() else ": " + ", ".join(BodyPack.unknown())))
	SaraSet.force_owned = false
	check(BodyPack.looks().filter(func(l): return SaraSet.worn(l[1])).map(func(l): return l[0]) == ["angel", "demon"], "the owner-only set is one of them, for both teams, also where it isn't the player's")
	var listed := []
	for team in ["angel", "demon"]:
		listed.append_array(Characters.matching_sets(team).filter(func(m): return SaraSet.worn(m[1])))
		for slot in ["crown", "head", "upper", "lower", "skin", "trail"]:
			listed.append_array(Characters.options(slot, team).filter(func(o): return SaraSet.accepts(slot, o[0], team)))
		if SaraSet.worn(Characters.own_outfit(SaraSet.tall_outfit(team), team)):
			listed.append(team + " can wear it")
	check(listed.is_empty(), "...and there it is in no list and can't be worn %s" % str(listed))
	SaraSet.force_owned = null
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	for p in ["preset.0", "preset.1"]:
		var takes := str(presets.get_value(p, "include_filter")).split(",")
		var leaves := str(presets.get_value(p, "exclude_filter"))
		check(Array(takes).any(func(x): return PieceCache.SHIPPED.trim_prefix("res://") + "*.hull" == x.strip_edges()) \
				and Array(takes).any(func(x): return ("x/" + PieceCache.SHIPPED_INDEX).match("x/" + x.strip_edges().get_file())), "%s takes the built pieces along" % presets.get_value(p, "name"))
		check("tools/*" in leaves and "steam/*" in leaves and "tests/*" in leaves, "%s leaves tools, steam and tests out" % presets.get_value(p, "name"))
	var flow := FileAccess.get_file_as_string("res://.github/workflows/release-builds.yml").replace("\r", "")   # (Windows checks it out with its own line ends)
	check(flow.contains("res://tools/make_body_pack.gd") and flow.contains("make_body_pack.gd -- --check\n") and flow.contains("--check-bodies"), "the release workflow builds them and asks the finished game")
	if not FileAccess.file_exists(PieceCache.SHIPPED + PieceCache.SHIPPED_INDEX):
		print("NOTE  no built pieces in this checkout (%s): nothing here can be stale" % PieceCache.SHIPPED)
	else:
		var f := FileAccess.open(PieceCache.SHIPPED + PieceCache.SHIPPED_INDEX, FileAccess.READ)
		var keys: Array = f.get_var().get("keys", [])
		var own := []
		for team in ["angel", "demon"]:
			var at: String = SaraSet.TALL_PATHS[team]
			for what in ["piece|%s|head|" % at, "piece|%s|upper|" % at, "piece|%s|lower|" % at, "node|wings|%s|" % at, "node|crown|%s|" % SaraSet.TALL_CROWN[team]]:
				if not keys.any(func(k): return str(k).begins_with(what)):
					own.append(what)
		check(own.is_empty(), "the owner-only set's pieces, crowns and wings are among the %d pieces %s" % [keys.size(), own])
		# (the basics are in no set, and a piece whose sources have no hash is built without a word: look for each by name)
		var basic: Array = Characters.BASIC_HEADS + BodyPack.SLOW_BASICS["woman"]
		for team in ["angel", "demon"]:
			basic.append_array([Characters.basics("upper", team)[0], Characters.basics("lower", team)[0]])
		var gone := basic.filter(func(n): return not keys.any(func(k): return str(k).begins_with("piece|%s|" % Characters.tall_script(n).resource_path)))
		check(gone.is_empty(), "the basic heads and the clothes they come with are among them%s" % ("" if gone.is_empty() else ": not " + ", ".join(gone)))
		var lost := _inner_lost(keys)
		check(lost.is_empty(), "a skin alone finds the scripts its pieces run, whatever was built before it%s" % ("" if lost.is_empty() else ": not " + ", ".join(lost)))
		var out := BodyPack.missing(all)
		check(out.is_empty(), "they are up to date%s" % ("" if out.is_empty() else ": %d missing: run tools/make_body_pack.gd (%s)" % [out.size(), ", ".join(out.slice(0, 4))]))
	preload("res://scripts/characters.gd").release()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(0 if failures == 0 else 1)
