# The power-ups' icons (scripts/powerup_pictures.gd) on a dark ground, at 128 and at 40 pixels, and the skills' at 40
# under them to compare:
#   powershell -File tools\render_hidden.ps1 -s res://tools/powerup_icons.gd '--' --out=C:/x/powerup_icons.png
extends SceneTree


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var Powers = load("res://scripts/powerup_pictures.gd")
	var Skills = load("res://scripts/skill_pictures.gd")
	var vp := SubViewport.new()
	vp.size = Vector2i(8 * 144 + 16, 16 + 144 + 56 + 2 * 56)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var ground := ColorRect.new()
	ground.color = Color(0.07, 0.07, 0.1)
	ground.size = vp.size
	vp.add_child(ground)
	var kinds: Array = Powers.KINDS
	for i in kinds.size():
		_show(vp, Powers.of(get_root(), kinds[i]), Vector2(16 + i * 144, 16), 128)
		_show(vp, Powers.of(get_root(), kinds[i]), Vector2(16 + i * 56, 160), 40)
	var ids: Array = Skills.ids()
	for i in ids.size():
		_show(vp, Skills.of(get_root(), ids[i]), Vector2(16 + i * 56, 216), 40)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out)
	print("saved ", out)
	OS.kill(OS.get_process_id())


func _show(on: Node, pic: Texture2D, at: Vector2, side: float) -> void:
	var r := TextureRect.new()
	r.texture = pic
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.position = at
	r.size = Vector2(side, side)
	on.add_child(r)
