# Is a skin color's card the color a body in it has? Every color of both teams, three pictures each: its card; that
# head on a body in the Wardrobe's preview, close; and somebody else in that color there. It prints how far apart the
# first two are (CIEDE2000 between the middle colors of the two faces, once the preview's dimmer light on a face is made up
# for, by one and the same amount for every color). Each team comes
# twice: as most heads show a color, and as the lighter ones do (wardrobe_pieces.gd SKIN_LIGHT; there the second picture is
# one of those).
#   tools\render_hidden.ps1 -s res://tools/skin_colors_view.gd '--' --out=C:/x/skins [--look=demon_light] [--only=gold,ember]
# The ones that move are taken at the same moment of their round, a third of the way.
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")
const OutfitThumbs = preload("res://scripts/outfit_thumbs.gd")
const SkinCycle = preload("res://scripts/skin_cycle.gd")
const SkinCard = preload("res://scripts/skin_card.gd")
const Wardrobe = preload("res://scripts/wardrobe.gd")
const LOOKS := {"angel": ["angel", "skin", "BasicBuzzAngel", "TallMageLiora"], "angel_light": ["angel", "skinlight", "SysopSeraph", "SysopSeraph"],
		"demon": ["demon", "skin", "BasicPonyDemon", "Jess"], "demon_light": ["demon", "skinlight", "BasicBruiserDemon", "TheoDemon"]}
const BARE := {"angel": ["TeeAngel", "ShortsAngel"], "demon": ["TankDemon", "ShortsDemon"]}
const CELL := Vector2i(168, 210)
const PER := 5
const FACE := {"card": Rect2(0.42, 0.42, 0.4, 0.34), "near": Rect2(0.42, 0.52, 0.16, 0.16)}   # (where the face is, of the picture)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Characters.SaraSet.force_owned = false
	var thumbs = OutfitThumbs.new()
	thumbs.use_disk = false
	get_root().add_child(thumbs)
	var pre = Wardrobe.Preview.new()
	pre.size = CELL * 2
	get_root().add_child(pre)
	await process_frame
	for look: String in LOOKS:
		if args.get("look", look) != look:
			continue
		var team: String = LOOKS[look][0]
		var slot: String = LOOKS[look][1]
		var ids: Array = Characters.options("skin", team).map(func(o): return str(o[0])).filter(func(i): return i != "natural")
		if args.has("only"):
			ids = ids.filter(func(i): return i in str(args["only"]).split(","))
		var sheet := Image.create((CELL.x * 3 + 10) * PER, (CELL.y + 8) * ceili(float(ids.size()) / PER), false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.16, 0.16, 0.19))
		var said := []
		for n in ids.size():
			var id: String = ids[n]
			var at := Vector2i((n % PER) * (CELL.x * 3 + 10), n / PER * (CELL.y + 8))
			var pics := [await _card(thumbs, team, slot, id)]
			var o: Dictionary = Pieces.swap_outfit(team, "head", LOOKS[look][2])
			o["skin"] = id
			o["upper"] = BARE[team][0]
			o["lower"] = BARE[team][1]
			pre.reset_view()
			pre.show_outfit(team, o)
			pre._aim = Vector3(0, 1.66, 0)   # (close on the head, from the front: where the preview's sun is)
			pre._dist = 0.7
			pre._changed()
			await _settle(pre, id)
			pics.append(pre._view.get_texture().get_image())
			o = Pieces.swap_outfit(team, "head", LOOKS[look][3])
			o["skin"] = id
			pre.reset_view()
			pre.show_outfit(team, o)
			pre._aim = Vector3(0, 1.4, 0)
			pre._dist = 1.8
			pre._changed()
			await _settle(pre, id)
			pics.append(pre._view.get_texture().get_image())
			var a := _middle(pics[0], FACE["card"])
			var b := _middle(pics[1], FACE["near"])
			said.append([0.0, id, a.srgb_to_linear(), b.srgb_to_linear()])
			for k in 3:
				var img: Image = pics[k]
				img.convert(Image.FORMAT_RGBA8)
				img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
				sheet.blend_rect(img, Rect2i(Vector2i.ZERO, CELL), at + Vector2i(k * CELL.x, 0))
		var light: float = said.reduce(func(t, e): return t + e[2].r + e[2].g + e[2].b, 0.0) / said.reduce(func(t, e): return t + e[3].r + e[3].g + e[3].b, 0.0)
		for e in said:
			var lit := Color(e[3].r * light, e[3].g * light, e[3].b * light).linear_to_srgb().clamp()
			e[0] = snappedf(SkinCycle.delta_e(e[2].linear_to_srgb(), lit), 0.1)
			print("%s %s: card %s, body %s (in the same light %s), apart %.1f" % [look, e[1], e[2].linear_to_srgb().to_html(false), e[3].linear_to_srgb().to_html(false), lit.to_html(false), e[0]])
		said.sort_custom(func(x, y): return x[0] < y[0])
		print("%s: %d colors, the middle one %.1f apart, the furthest %s" % [look, ids.size(), said[said.size() / 2][0], said.slice(-3).map(func(e): return [e[1], e[0]])])
		sheet.save_png("%s_%s.png" % [args.get("out", "user://skins"), look])
	OS.kill(OS.get_process_id())


func _card(thumbs, team: String, slot: String, id: String) -> Image:
	var tex: Texture2D = thumbs.piece(team, slot, id)
	while tex.get_width() < 16:   # (not baked: drawn now)
		await process_frame
		tex = thumbs.piece(team, slot, id)
	if not SkinCycle.is_cycle(id):
		return tex.get_image()
	var live = SkinCard.new(id, tex)
	live.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(live)
	live.set_process(false)
	live._mat.set_shader_parameter("at", 1.0 / 3.0)
	live._mat.set_shader_parameter("mark", SkinCard.mark(id, 1.0 / 3.0))
	for i in 3:
		await RenderingServer.frame_post_draw
	var img: Image = live.get_texture().get_image()
	live.queue_free()
	return img


func _settle(pre, id: String) -> void:
	for i in 40:
		await process_frame
	if SkinCycle.is_cycle(id) and is_instance_valid(pre.model) and pre.model.has_node("SkinCycle"):
		pre.model.get_node("SkinCycle").set_process(false)
		SkinCard.hold(pre.model, 1.0 / 3.0)
	for i in 3:
		await RenderingServer.frame_post_draw


# The middle color of that part of a picture: half of its dots are darker, half lighter, in each of red, green and blue.
func _middle(img: Image, part: Rect2) -> Color:
	var by := [[], [], []]
	var from := Vector2i(part.position * Vector2(img.get_size()))
	var to := Vector2i(part.end * Vector2(img.get_size()))
	for y in range(from.y, to.y):
		for x in range(from.x, to.x):
			var c := img.get_pixel(x, y)
			if c.a > 0.95:
				by[0].append(c.r)
				by[1].append(c.g)
				by[2].append(c.b)
	if by[0].is_empty():
		return Color.BLACK
	for b in by:
		b.sort()
	var m: int = by[0].size() / 2
	return Color(by[0][m], by[1][m], by[2][m])
