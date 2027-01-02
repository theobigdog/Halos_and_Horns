# The stock sets' pieces that come ready built with the game (piece_cache.gd SHIPPED): which looks they cover, and whether
# any is missing. The owner-only set's come too (own_looks), and so do the horns on the Horn Mill (horn_mill_horns.gd). Used by tools/make_body_pack.gd (which builds
# them), tests/test_body_pack.gd, and the release workflow, which asks the finished game itself:
#   HalosAndHorns.x86_64 --headless -- --check-bodies      (prints "every stock set comes ready built", or what is missing)
extends RefCounted

const Characters = preload("res://scripts/characters.gd")
const PieceCache = preload("res://scripts/piece_cache.gd")
const MillHorns = preload("res://scripts/horn_mill_horns.gd")
const CHECK_DIR := "user://body_pack_check/"


# Every stock set, both teams, then the owner-only set and the basics: [team, outfit]. The same list on every PC.
static func looks() -> Array:
	Characters.check_tall()
	var out := []
	for team in ["angel", "demon"]:
		for m in Characters.matching_sets(team):
			var o: Dictionary = Characters.clean_outfit(m[1], team)
			if not Characters.is_tall(o["head"]):
				continue
			var at: String = Characters.tall_script(o["head"]).resource_path
			if PieceCache.source_hash(at) != "" and not PieceCache.is_own_set(at):
				out.append([team, o])
	return out + own_looks() + basic_looks()


# The owner-only set, both teams. No Wardrobe but its owner's lists it (sara_set.gd), but everybody in a round with them has to draw it, and
# stood before a stand-in for 7 to 18 s while it was built. Asked of the set itself: matching_sets has it on its owner's PC only.
static func own_looks() -> Array:
	var out := []
	for team in ["angel", "demon"]:
		if Characters.SaraSet.has_tall(team) and PieceCache.source_hash(Characters.SaraSet.TALL_PATHS[team]) != "":
			out.append([team, Characters.clean_outfit(Characters.SaraSet.tall_outfit(team), team)])
	return out


# The basics (Characters.BASICS and BASIC_HEADS belong to no set): every basic head in the clothes it comes with, and the
# clothes that take longest to cut (about 6 s) on the women's heads. Any other mix is built the first time somebody wears it.
const SLOW_BASICS := {"woman": ["JeansDemon", "ShortsDemon"]}


static func basic_looks() -> Array:
	var out := []
	for team in ["angel", "demon"]:
		var tops: Array = Characters.basics("upper", team)
		var bottoms: Array = Characters.basics("lower", team)
		if tops.is_empty() or bottoms.is_empty():
			continue
		for h in Characters.tall_names(team):
			if not h in Characters.BASIC_HEADS:
				continue
			var lowers := [bottoms[0]]
			for b in SLOW_BASICS.get(Characters.body_kind(h), []):
				if b in bottoms and not b in lowers:
					lowers.append(b)
			for low in lowers:
				var o: Dictionary = Characters.default_outfit(team)
				o.merge({"head": h, "upper": tops[0], "lower": low}, true)
				out.append([team, Characters.clean_outfit(o, team)])
	return out


# Sets looks() had to leave out because nothing says which sources they are made from (a hash table behind the skins); and the mill's
# horns, which would be made anew in every game then.
static func unknown() -> Array:
	var out := []
	for team in ["angel", "demon"]:
		for m in Characters.matching_sets(team):
			var head: String = Characters.clean_outfit(m[1], team)["head"]
			if Characters.is_tall(head):
				var at: String = Characters.tall_script(head).resource_path
				if PieceCache.source_hash(at) == "" and not PieceCache.is_own_set(at):
					out.append("%s %s (no hash for its sources)" % [team, head])
		if Characters.SaraSet.has_tall(team) and PieceCache.source_hash(Characters.SaraSet.TALL_PATHS[team]) == "":
			out.append("%s, the owner-only set (no hash for its sources)" % team)
	for kind: String in MillHorns.KINDS:
		if PieceCache.source_hash(MillHorns.source(kind)) == "":
			out.append("the Horn Mill's %s (no hash for its sources)" % kind)
	return out


# Every pair of horns on the Horn Mill, asked for as if for the first time.
static func mill_horns() -> void:
	MillHorns.forget()
	for kind: String in MillHorns.KINDS:
		MillHorns.parts(kind)


# The pieces a game with an empty folder would still have to build to show these looks and the mill's horns (it builds them, to find out).
static func missing(which: Array) -> Array:
	var was := PieceCache.dir
	PieceCache.dir = CHECK_DIR
	wipe(CHECK_DIR)
	PieceCache.forget()
	PieceCache.saved_keys.clear()
	var asked = PieceCache.asked
	PieceCache.asked = {}
	for l in which:
		var rig: Node3D = Characters.build_unready(l[0], l[1], 1.0)
		if rig != null:
			rig.free()
	mill_horns()
	var out := PieceCache.saved_keys.duplicate()
	for k in PieceCache._never:
		out.append("%s (%s)" % [k.left(120), PieceCache._never[k]])
	for k: String in PieceCache.asked:   # (a hull is made again without a word: look at the files themselves)
		if k.begins_with("hull|"):
			var f := FileAccess.open(PieceCache.SHIPPED + str(PieceCache.asked[k]), FileAccess.READ)
			if f == null or f.get_length() < 8 or not f.get_var() is PackedVector3Array:
				out.append(k)
	PieceCache.asked = asked
	wipe(CHECK_DIR)
	PieceCache.dir = was
	PieceCache.forget()
	return out


# Says whether every stock set comes ready built; returns the exit code.
static func check() -> int:
	var all := looks()
	var t := Time.get_ticks_msec()
	var out := unknown() + missing(all)
	if all.is_empty():
		out.append("no stock set found at all")
	for m in out.slice(0, 12):
		print("[bodies] not ready built: ", m)
	print("[bodies] %d sets, %d pieces ready built, %.0f s: %s" % [all.size(), PieceCache.from_shipped, (Time.get_ticks_msec() - t) / 1000.0,
			"every stock set comes ready built" if out.is_empty() else "STALE, %d missing (run tools/make_body_pack.gd)" % out.size()])
	return 0 if out.is_empty() else 1


static func wipe(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for d in DirAccess.get_directories_at(dir):
		wipe(dir.path_join(d))
		DirAccess.remove_absolute(dir.path_join(d))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
