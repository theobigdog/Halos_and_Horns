# The photographs of the eight people in Box 27 (assets/box27/p_*.webp): their whole outfits as on a Wardrobe card, 4.5 times as big.
#   powershell -File tools\render_hidden.ps1 --resolution 640x480 -s res://tools/box27_people.gd '--' --out=C:/x/      (default: assets/box27/) --only=karen,imp
extends SceneTree

const Pieces = preload("res://scripts/wardrobe_pieces.gd")
const SIZE := Vector2i(756, 945)
const FINER := 2
const WHO := {"bouncer": ["angel", "PearlyBouncer"], "guardian": ["angel", "NightGuardian"], "keeper": ["angel", "Lightkeeper"], "sugar": ["angel", "SugarwingSeraph"],
		"karen": ["demon", "HellReceptionist"], "saucier": ["demon", "BrimstoneSaucier"], "imp": ["demon", "ImpBandleader"], "witch": ["demon", "FerretWitch"]}


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "res://assets/box27/"
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	var thumbs = load("res://scripts/outfit_thumbs.gd").new()
	thumbs.use_disk = false
	root.add_child(thumbs)
	await process_frame
	thumbs._view.size = SIZE * FINER
	for who in WHO:
		if not only.is_empty() and not who in only:
			continue
		var role: String = WHO[who][0]
		var outfit: Dictionary = Pieces.set_outfit(role, {"head": WHO[who][1]})
		await thumbs.shoot(Pieces.build(role, outfit, "all"), "all", WHO[who][1])       # (sets up the camera)
		thumbs._view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img: Image = thumbs._view.get_texture().get_image()
		thumbs._view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		img.convert(Image.FORMAT_RGBA8)
		# (a half-covered dot comes out as its color over black: shrunk like that, and only then divided by how much is covered)
		for i in roundi(log(FINER) / log(2)):
			img.shrink_x2()
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a > 0.0 and c.a < 1.0:
					img.set_pixel(x, y, Color(minf(c.r / c.a, 1.0), minf(c.g / c.a, 1.0), minf(c.b / c.a, 1.0), c.a))
		img.save_webp(out + "p_%s.webp" % who, true, 0.88)
		print("%s %s %d KB" % [who, img.get_size(), FileAccess.get_file_as_bytes(out + "p_%s.webp" % who).size() / 1024])
	OS.kill(OS.get_process_id())
