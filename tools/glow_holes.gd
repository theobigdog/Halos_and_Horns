# The Wardrobe's own preview of any look, for glows that stand black where there is nothing behind them (Jan 1). Each look twice (the head close
# by, the whole body), as the preview lies on its panel, and a count: the pixels that what adds light makes solid without lighting them.
#   tools\render_hidden.ps1 -s res://tools/glow_holes.gd '--' '--who=angel|StormSeraph,demon|own,angel|own' [--all] [--out=name]
# own: the team's owner-only set; own_classic: its first one. --all: every look and every crown there is, and only those with black in them are drawn.
# Writes tools/previews/holes_<out>_<n>.png.
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const PANEL := Color(0.27, 0.09, 0.07)
const CELL := Vector2i(460, 520)
const ACROSS := 4


func _initialize() -> void:
	SaraSet.force_owned = true
	_go.call_deferred()


func _adding(model: Node) -> Array:
	var out := []
	for g: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		var mats := [g.material_override]
		if g is MeshInstance3D and g.mesh != null:
			for i in g.mesh.get_surface_count():
				mats.append(g.get_active_material(i))
		if g.visible and mats.any(func(m) -> bool: return m is ShaderMaterial and m.shader != null and "blend_add" in m.shader.code):
			out.append(g)
	return out


func _shot(pre: Control) -> Image:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var im: Image = pre._view.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	return im


func _go() -> void:
	var opt := {"who": "demon|own,angel|own,angel|own_classic,angel|StormSeraph,angel|VeiledWarden", "out": "looks"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var looks := []
	for w: String in (opt["who"] as String).split(",", false):
		var p := w.split("|")
		looks.append([p[0], p[1], p[2] if p.size() > 2 else ""])
	if opt.has("all"):
		looks.clear()
		for role: String in ["angel", "demon"]:
			looks += [[role, "own", ""], [role, "own_classic", ""]]
			for o: Array in Characters.options("head", role):
				if Characters.is_tall(o[0]):
					looks.append([role, o[0], ""])
			for o: Array in Characters.options("crown", role):
				looks.append([role, Characters.DEFAULT_TALL[role], o[0]])
	var pre = load("res://scripts/wardrobe.gd").Preview.new()
	pre.spares = false
	pre.size = CELL
	root.add_child(pre)
	pre._view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await process_frame
	pre._view.size = CELL
	var cells: Array[Image] = []
	var black := []
	for l: Array in looks:
		var o: Dictionary = SaraSet.tall_outfit(l[0]) if l[1] == "own" else SaraSet.outfit(l[0]) if l[1] == "own_classic" else {"head": l[1], "upper": l[1], "lower": l[1]}
		if not (l[1] as String).begins_with("own"):
			o["crown"] = l[2] if l[2] != "" else Characters.set_crown(l[1])
		pre.show_outfit(l[0], o)
		for i in 3000:
			await process_frame
			if is_instance_valid(pre.model) and str(pre.model.get("pending")) == "":
				break
		var worst := 0
		var two := []
		for v: Array in [[Vector3(0, 1.84, 0), 1.35, 0.5], [Vector3(0, 1.05, 0), 4.1, 0.0]]:
			pre._aim = v[0]
			pre._aim_on = v[0]
			pre._dist = v[1]
			pre._dist_on = v[1]
			pre._yaw = v[2]
			pre._yaw_on = v[2]
			pre._look_again = 0
			pre._show_view()
			for i in 20:
				await process_frame
			var adding := _adding(pre.model)
			paused = true
			var with: Image = await _shot(pre)
			for g: GeometryInstance3D in adding:
				g.visible = false
			var without: Image = await _shot(pre)
			for g: GeometryInstance3D in adding:
				g.visible = true
			paused = false
			var holes := 0
			for y in range(0, with.get_height(), 2):
				for x in range(0, with.get_width(), 2):
					var c := with.get_pixel(x, y)
					if c.a > 0.3 and without.get_pixel(x, y).a < 0.05 and maxf(c.r, maxf(c.g, c.b)) < c.a * 0.3:
						holes += 4
			worst = maxi(worst, holes)
			var on := Image.create(with.get_width(), with.get_height(), false, Image.FORMAT_RGBA8)
			on.fill(PANEL)
			on.blend_rect(with, Rect2i(Vector2i.ZERO, with.get_size()), Vector2i.ZERO)
			two.append(on)
		print("%s: %d pixels black" % [" ".join(l), worst])
		if worst > 40:
			black.append(" ".join(l))
		if worst > 40 or not opt.has("all"):
			cells.append_array(two)
	for n in ceili(cells.size() / float(ACROSS * 2)):
		var some := cells.slice(n * ACROSS * 2, (n + 1) * ACROSS * 2)
		var s: Vector2i = some[0].get_size()
		var sheet := Image.create(s.x * ACROSS, s.y * ceili(some.size() / float(ACROSS)), false, Image.FORMAT_RGBA8)
		for i in some.size():
			sheet.blit_rect(some[i], Rect2i(Vector2i.ZERO, s), Vector2i(i % ACROSS, i / ACROSS) * s)
		sheet.save_png("res://tools/previews/holes_%s_%d.png" % [opt["out"], n + 1])
	print("%d looks, black in %d: %s" % [looks.size(), black.size(), ", ".join(black)])
	OS.kill(OS.get_process_id())
