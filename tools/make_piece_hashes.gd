# Writes scripts/piece_hashes.gd: for each tall skin's script (and those of the Horn Mill's horns, and "crowns", the halos and
# team horns characters.gd builds itself), a hash of its source and everything it loads. piece_cache.gd keeps built pieces of characters on disk under
# these: a released game has no .gd sources to hash, so it reads them from this table. Run it after changing any skin
# (tests/test_piece_cache.gd fails when it is stale; a stale table only means the old pieces are shown until it is):
#   <godot console exe> --headless -s res://tools/make_piece_hashes.gd             (writes it)
#   <godot console exe> --headless -s res://tools/make_piece_hashes.gd -- --check   (exit code 1 if it is stale)
extends SceneTree

const PieceCache = preload("res://scripts/piece_cache.gd")
const OUT := "res://scripts/piece_hashes.gd"


func _init() -> void:
	var made := hashes()
	if "--check" in OS.get_cmdline_user_args():
		var stale := stale_paths(made)
		print("[piece_hashes] %s" % ("up to date (%d)" % made.size() if stale.is_empty() else "STALE: " + ", ".join(stale)))
		quit(0 if stale.is_empty() else 1)
		return
	var lines := PackedStringArray([
		"# Made by tools/make_piece_hashes.gd (don't edit by hand: run it again). Each tall skin's script, the Horn Mill's horns' (and \"crowns\"):",
		"# a hash of its source and everything it loads, which piece_cache.gd keeps built pieces under.",
		"extends RefCounted",
		"",
		"const HASHES := {"])
	for k in made:
		lines.append("\t%s: %s," % [JSON.stringify(k), JSON.stringify(made[k])])
	lines.append("}")
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("[piece_hashes] wrote %d to %s" % [made.size(), OUT])
	quit()


static func hashes() -> Dictionary:
	var out := {}
	for p in PieceCache.every_path():
		out[p] = PieceCache.live_hash(p)
	return out


static func stale_paths(made: Dictionary) -> Array:
	var have: Dictionary = load(OUT).HASHES if ResourceLoader.exists(OUT) else {}
	var stale := []
	for k in made:
		if str(have.get(k, "")) != str(made[k]):
			stale.append(k)
	for k in have:
		if not made.has(k):
			stale.append(k)
	return stale
