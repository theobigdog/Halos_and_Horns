# Packs what tools/make_lost_floor.py drew into assets/lost_found/floor_marks.res (two channels, with its smaller copies).
#   godot --headless --path . -s res://tools/bake_lost_floor.gd -- --raw=<file>
extends SceneTree


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--raw="):
			var im := Image.create_from_data(2048, 1755, false, Image.FORMAT_RG8, FileAccess.get_file_as_bytes(a.trim_prefix("--raw=")))
			im.generate_mipmaps()
			var err := ResourceSaver.save(ImageTexture.create_from_image(im), "res://assets/lost_found/floor_marks.res", ResourceSaver.FLAG_COMPRESS)
			print("floor marks saved: ", error_string(err))
	quit()
