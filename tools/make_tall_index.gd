# Writes scripts/tall_index.gd: what the Wardrobe and every outfit check need to know about each tall character
# (Characters.TALL) without loading its script (Dec 9: start-up loaded all 69 of them to read ROLE, 3.5 s).
# Run it after adding a tall character or changing one's NAME, LABEL, ROLE, CROWN, CROWN_LABEL or PALETTE skin:
#   <godot console exe> --headless -s res://tools/make_tall_index.gd          (writes it)
#   <godot console exe> --headless -s res://tools/make_tall_index.gd -- --check   (exit code 1 if it is stale)
# A character missing from the index still works (its script is loaded to check it, as before), just not as quickly.
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const OUT := "res://scripts/tall_index.gd"
const OWN_SET := "res://scripts/sara/"


func _init() -> void:
	var made := index()
	if "--check" in OS.get_cmdline_user_args():
		var have: Dictionary = load(OUT).INDEX if ResourceLoader.exists(OUT) else {}
		var stale := []
		for k in made:
			if not have.has(k) or str(have[k]) != str(made[k]):
				stale.append(k)
		for k in have:
			if not made.has(k):
				stale.append(k)
		print("[tall_index] %s" % ("up to date (%d)" % made.size() if stale.is_empty() else "STALE: " + ", ".join(stale)))
		quit(0 if stale.is_empty() else 1)
		return
	var lines := PackedStringArray([
		"# Made by tools/make_tall_index.gd (don't edit by hand: run it again). Each tall character (Characters.TALL) that",
		"# loads and is a character: [ROLE, LABEL, CROWN, CROWN_LABEL, its natural skin colour or \"\"].",
		"extends RefCounted",
		"",
		"const INDEX := {"])
	var keys := made.keys()
	for k in keys:
		var e: Array = made[k]
		lines.append("\t%s: [%s, %s, %s, %s, %s]," % [JSON.stringify(k), JSON.stringify(e[0]), JSON.stringify(e[1]),
				JSON.stringify(e[2]), JSON.stringify(e[3]), JSON.stringify(e[4])])
	lines.append("}")
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("[tall_index] wrote %d characters to %s" % [made.size(), OUT])
	quit()


static func index() -> Dictionary:
	var out := {}
	for k in Characters.TALL:
		var p: String = Characters.TALL[k]
		if not ResourceLoader.exists(p) or p.begins_with(OWN_SET):   # (the owner-only set stays out of it: loaded as before)
			continue
		var s = load(p)
		if not (s is GDScript and (s as GDScript).get_script_constant_map().has("ROLE")):
			continue
		var cm: Dictionary = (s as GDScript).get_script_constant_map()
		out[k] = [str(cm["ROLE"]), str(cm.get("LABEL", k)), str(cm.get("CROWN", "")), str(cm.get("CROWN_LABEL", "")),
				Characters._natural_skin(s)]
	return out
