# Little pictures of outfits (Ted, Dec 2: tabs for every slot "that, when selected would display all the options, with
# thumbnails so they have a preview of the preview", and saved looks shown as "a small, but still very identifiable,
# frozen image of the total outfit"). One small stage drawn off screen; pictures are made one at a time in the
# background as they are asked for, kept in memory and on disk (user://outfit_thumbs/), so the next time they are
# there at once. Bump VERSION when the characters change how they look.
#   texture(team, outfit, frame) -> the picture, or a blank one while it is made (then `made` fires with its key)
#   frame: "head" (close on the head: halos, horns, heads, skins), "body" (the whole character)
extends Node

signal made(key: String, tex: Texture2D)

const Characters = preload("res://scripts/characters.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const VERSION := 20
const SIZE := Vector2i(168, 210)
const DIR := "user://outfit_thumbs"

var _view: SubViewport
var _cam: Camera3D
var _stage: Node3D
var _cache := {}        # key -> Texture2D
var _queue := []        # [key, team, outfit, frame]
var _busy := false
var _blank: ImageTexture
var _off := false       # (headless: no pictures to be had)


func _ready() -> void:
	_off = DisplayServer.get_name() == "headless"
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0.06))
	_blank = ImageTexture.create_from_image(img)
	if _off:
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	_view = SubViewport.new()
	_view.size = SIZE
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.85
	_view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -150, 0)
	_view.add_child(sun)
	_stage = Node3D.new()
	_view.add_child(_stage)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_view.add_child(_cam)


static func key(team: String, outfit: Dictionary, frame: String) -> String:
	var keys := outfit.keys()
	keys.sort()
	var parts := PackedStringArray()
	for k in keys:
		parts.append("%s=%s" % [k, outfit[k]])
	return ("%s|%s|%s|%d" % [team, ",".join(parts), frame, VERSION]).md5_text()


func texture(team: String, outfit: Dictionary, frame := "body") -> Texture2D:
	if SaraSet.worn(outfit) and not SaraSet.owned():
		return _blank   # (one person's own set: never drawn or kept on disk on anyone else's machine)
	var k := key(team, outfit, frame)
	if _cache.has(k):
		return _cache[k]
	if _off:
		return _blank
	var path := "%s/%s.png" % [DIR, k]
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			_cache[k] = ImageTexture.create_from_image(img)
			return _cache[k]
	if not _queue.any(func(q): return q[0] == k):
		_queue.append([k, team, outfit.duplicate(), frame])
	return _blank


# Forget what is still waiting (a tab was left before its pictures were made).
func drop_queue() -> void:
	_queue.clear()


func _process(_delta: float) -> void:
	if _busy or _queue.is_empty() or _off:
		return
	_busy = true
	var q: Array = _queue.pop_front()
	_make(q[0], q[1], q[2], q[3])


func _make(k: String, team: String, outfit: Dictionary, frame: String) -> void:
	for c in _stage.get_children():
		c.free()
	var model: Node3D = Characters.build(team, outfit, 1.7)
	_stage.add_child(model)
	model.rotation.y = 0.35
	var focus := Vector3(0, 1.55, 0) if frame == "head" else Vector3(0, 1.02, 0)
	var dist := 2.75 if frame == "head" else 4.3
	_cam.position = focus + Vector3(0.0, 0.12, -1.0).normalized() * dist
	_cam.look_at(focus)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 3:
		await get_tree().process_frame
	var img := _view.get_texture().get_image()
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if img != null and not img.is_empty():
		img.save_png("%s/%s.png" % [DIR, k])
		var tex := ImageTexture.create_from_image(img)
		_cache[k] = tex
		made.emit(k, tex)
	_busy = false


# A swatch for a colour (skin, a blessing's or a flame's): a soft disc with a shine.
static var _swatches := {}


static func swatch(c: Color, flame := false) -> Texture2D:
	var sk := "%s|%s" % [c.to_html(false), flame]
	if _swatches.has(sk):
		return _swatches[sk]
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) / n - Vector2(0.5, 0.5)
			var r := p.length() * 2.0
			var a := clampf((1.0 - r) * 18.0, 0.0, 1.0)
			var col := c
			if flame:   # a flame: a teardrop, white-hot at its root
				var q := Vector2(p.x * 2.0, p.y * 2.0 + 0.15)
				var w := 0.55 * sqrt(maxf(0.0, (q.y + 0.85) / 1.6)) * (1.0 - smoothstep(0.35, 0.75, q.y))
				a = clampf((w - absf(q.x)) * 30.0, 0.0, 1.0) * float(q.y > -0.85 and q.y < 0.75)
				col = c.lerp(Color(1, 0.95, 0.8), clampf((q.y + 0.2) * 1.4 * (1.0 - absf(q.x) * 2.5), 0.0, 0.8))
			else:
				var shine := clampf(1.0 - (p - Vector2(-0.14, -0.14)).length() * 4.0, 0.0, 1.0)
				col = c.darkened(0.25 * r).lerp(Color.WHITE, shine * 0.35)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	_swatches[sk] = ImageTexture.create_from_image(img)
	return _swatches[sk]


# A card's frame: gold round the one you're wearing (Ted: "identifiable").
static var _styles := {}


# `tint`: the card's background (the Wardrobe's colour for the body a piece is for, Ted, Dec 8); none: the plain card.
static func dress_card(b: BaseButton, tint := Color(0, 0, 0, 0)) -> void:
	var tk := tint.to_html() if tint.a > 0.0 else ""
	if not _styles.has(tk):
		var group := {}
		for k: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var s := StyleBoxFlat.new()
			var on: bool = k.contains("pressed")
			if tk == "":
				s.bg_color = Color(0.2, 0.19, 0.16) if on else (Color(0.2, 0.2, 0.24) if k == "hover" else Color(0.16, 0.16, 0.19))
				s.border_color = Color(1.0, 0.8, 0.3) if on else Color(1, 1, 1, 0.08 if k == "normal" else 0.3)
			else:
				s.bg_color = tint.lightened(0.1 if k == "hover" else (0.06 if on else 0.0))
				s.border_color = Color(1.0, 0.8, 0.3) if on else Color(tint.lightened(0.4), 0.35 if k == "normal" else 0.7)
			s.set_border_width_all(3 if on else 1)
			s.set_corner_radius_all(6)
			group[k] = s
		_styles[tk] = group
	for k in _styles[tk]:
		b.add_theme_stylebox_override(k, _styles[tk][k])
