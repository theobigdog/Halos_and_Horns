# The realm map's card pictures (assets/realms/cards/), from the pictures tools/realm_cards.sh took of every map:
#   godot --headless -s res://tools/realm_cards.gd            all that lie in tools/previews/ (card_<id>_1.png, card_<id>_2.png)
#   ... -- --only=battleground                                 just that one
# Each becomes a 1344 x 756 webp. The .import file beside it keeps Godot from making a texture of it: the game reads the
# picture itself, on a background task, and only while the page is open (realm_art.gd, Shelf).
extends SceneTree

const Data = preload("res://scripts/realm_data.gd")
const SIZE := Vector2i(1344, 756)
const QUALITY := 0.81
const TO := "res://assets/realms/cards/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(TO)
	var sum := 0
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	for id: String in Data.CARDS.keys() + Data.HARBOR_CARDS.keys():
		if only != "" and id != only:
			continue
		for n in [1, 2]:
			var from := "res://tools/previews/card_%s_%d.png" % [id, n]
			if not FileAccess.file_exists(from):
				print("no new picture %d of %s" % [n, id])
				continue
			var im := Image.load_from_file(ProjectSettings.globalize_path(from))
			im.convert(Image.FORMAT_RGB8)
			im.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
			var to := "%s%s_%d.webp" % [TO, id, n]
			im.save_webp(to, true, QUALITY)
			var f := FileAccess.open(to + ".import", FileAccess.WRITE)
			f.store_string("[remap]\n\nimporter=\"keep\"\n")
			f.close()
			var size := FileAccess.get_file_as_bytes(to).size()
			sum += size
			print("%s  %d KB" % [to, size / 1024])
	print("%.1f MB in all" % (sum / 1048576.0))
	quit()
