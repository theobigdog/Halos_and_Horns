# Little pictures for the Wardrobe and the shrine (Ted, Dec 2: tabs for every slot "that, when selected would display all
# the options, with thumbnails so they have a preview of the preview", and saved looks shown as "a small, but still very
# identifiable, frozen image of the total outfit").
# Dec 9 (Ted's notes 1 and 4: "the Wardrobe is starting to take quite some time to load up all the thumbnails", and
# single-slot swaps should "just show the slot-item by itself"): a piece's card shows the piece alone, and a card that
# swaps the whole outfit shows that outfit whole. Neither depends on what you wear, so they are baked ahead of time
# (wardrobe_pieces.gd, tools/bake_wardrobe.ps1) and shipped in assets/wardrobe_thumbs/: they are there at once.
# What can't be baked (saved looks, what you have on, the owner-only set, a skin not baked yet) is drawn here, one at a
# time in the background, and kept in memory and on disk (user://outfit_thumbs/) under a name made from what drew it
# (each piece's baked hash), so an update only redraws looks whose pieces changed.
#   piece(team, slot, value)      -> one piece alone (crown, head, upper, lower)
#   texture(team, outfit, frame)  -> a whole outfit ("body"; "head": close on the head)
#   either returns a blank picture while one is being made; then `made` fires with its key (piece_key / key).
extends Node

signal made(key: String, tex: Texture2D)

const Characters = preload("res://scripts/characters.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")
# Pictures drawn here of pieces that aren't baked (the owner-only set, a skin not baked yet) are drawn again when this
# goes up. Baked pieces don't need it: their hashes name the pictures (wardrobe_pieces.gd).
const VERSION := 24
const SIZE := Vector2i(168, 210)
const SS := 2                     # drawn at twice the size and shrunk (thin horns and halo rims stay smooth)
const FILL := {"crown": 0.8, "head": 0.86, "upper": 0.78, "lower": 0.9, "all": 0.92}
# The camera: the body turned this much, looked at from the front this far up (a crown from above, to see its ring).
const YAW := {"crown": 0.45, "head": 0.4, "upper": 0.35, "lower": 0.35, "all": 0.35}
const LIFT := {"crown": 0.5, "head": 0.08, "upper": 0.1, "lower": 0.14, "all": 0.12}
const DIR := "user://outfit_thumbs"

var use_disk := true              # (false: never read or keep pictures in user://: the bake tool, timing)
var _view: SubViewport
var _cam: Camera3D
var _stage: Node3D
var _cache := {}        # key -> Texture2D
var _queue := []        # [key, team, outfit, show]
var _later := []        # the same, made when nothing else waits (saved looks, warmed up: `warm`)
var _busy := false
var _blank: ImageTexture
var _off := false       # (headless: no pictures to be had, but the baked ones)
static var _baked := {}   # baked id -> Texture2D, or null when there's none


func _ready() -> void:
	_off = DisplayServer.get_name() == "headless"
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0.06))
	_blank = ImageTexture.create_from_image(img)
	if _off:
		return
	if use_disk:
		DirAccess.make_dir_recursive_absolute(DIR)
	_view = SubViewport.new()
	_view.size = SIZE * SS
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
	var rim := DirectionalLight3D.new()   # (a cool edge from behind: dark horns and hair against a dark card)
	rim.rotation_degrees = Vector3(-20, 20, 0)
	rim.light_color = Color(0.75, 0.85, 1.0)
	rim.light_energy = 0.7
	rim.light_specular = 0.3
	_view.add_child(rim)
	_stage = Node3D.new()
	_view.add_child(_stage)
	_cam = Camera3D.new()
	_cam.fov = 26.0
	_cam.near = 0.02
	_view.add_child(_cam)


# A whole outfit's picture name: the outfit, and what drew it (each piece's baked hash; VERSION for one not baked).
static func key(team: String, outfit: Dictionary, frame: String) -> String:
	var keys := outfit.keys()
	keys.sort()
	var parts := PackedStringArray()
	for k in keys:
		if k != "trail":   # (a blessing isn't in the picture)
			parts.append("%s=%s" % [k, outfit[k]])
	var by := Pieces.drawn_by(team, outfit)
	return ("%s|%s|%s|%s|%d" % [team, ",".join(parts), frame, by, VERSION if by.contains("?") else 0]).md5_text()


# A piece's picture name (drawn here only when it isn't baked).
static func piece_key(team: String, slot: String, value) -> String:
	var id := Pieces.item_id(team, slot, value)
	var h := str(Pieces.manifest().get(id, "?"))
	return ("%s|%s|%s|%d" % [id, h, Pieces.STYLE, VERSION if h == "?" else 0]).md5_text()


# A picture shipped with the game (assets/wardrobe_thumbs/<id>.png), or null.
static func baked(id: String) -> Texture2D:
	if _baked.has(id):
		return _baked[id]
	var p := Pieces.path(id)
	var tex: Texture2D = null
	if ResourceLoader.exists(p):
		tex = load(p)
	elif FileAccess.file_exists(p):   # (just baked, not imported yet: a working copy)
		var img := Image.load_from_file(ProjectSettings.globalize_path(p))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	_baked[id] = tex
	return tex


# One piece alone: a halo or horns, a head, an upper or a lower body.
func piece(team: String, slot: String, value) -> Texture2D:
	if SaraSet.accepts(slot, value, team) and not SaraSet.owned():
		return _blank   # (one person's own set: never drawn or kept on disk on anyone else's machine)
	var b := baked(Pieces.item_id(team, slot, value))
	if b != null:
		return b
	return _wanted(piece_key(team, slot, value), team, Pieces.piece_outfit(team, slot, str(value)), slot)


func texture(team: String, outfit: Dictionary, frame := "body") -> Texture2D:
	if SaraSet.worn(outfit) and not SaraSet.owned():
		return _blank
	if frame == "body" and Pieces.is_set(team, outfit):
		var b := baked(Pieces.set_id(team, outfit))
		if b != null:
			return b
	return _wanted(key(team, outfit, frame), team, outfit, "all")


func _wanted(k: String, team: String, outfit: Dictionary, show: String, later := false) -> Texture2D:
	if _cache.has(k):
		return _cache[k]
	if _off:
		return _blank
	var p := "%s/%s.png" % [DIR, k]
	if use_disk and FileAccess.file_exists(p):
		var img := Image.load_from_file(ProjectSettings.globalize_path(p))
		if img != null and not img.is_empty():
			_cache[k] = ImageTexture.create_from_image(img)
			return _cache[k]
	if not _queue.any(func(q): return q[0] == k) and not (later and _later.any(func(q): return q[0] == k)):
		(_later if later else _queue).append([k, team, outfit.duplicate(), show])
	return _blank


# Make these outfits' pictures when nothing else is waiting (the saved looks, as the Wardrobe opens: they are ready by
# the time you get to them, and the shrine has them too). Not dropped with the open tab's queue.
func warm(team: String, outfit: Dictionary) -> void:
	if Pieces.is_set(team, outfit) and baked(Pieces.set_id(team, outfit)) != null:
		return   # (a matching set as it is: shipped)
	if not (SaraSet.worn(outfit) and not SaraSet.owned()):
		_wanted(key(team, outfit, "body"), team, outfit, "all", true)


# Forget what is still waiting (a tab was left before its pictures were made); `all`: the warmed-up looks too (the
# Wardrobe was closed: building a character mid-round would stutter the game).
func drop_queue(all := false) -> void:
	_queue.clear()
	if all:
		_later.clear()


func _process(_delta: float) -> void:
	if _busy or _off:
		return
	var q: Array = []
	if not _queue.is_empty():
		q = _queue.pop_front()
	elif not _later.is_empty():
		q = _later.pop_front()
		if _cache.has(q[0]):
			return
	else:
		return
	_busy = true
	_make(q[0], q[1], q[2], q[3])


func _make(k: String, team: String, outfit: Dictionary, show: String) -> void:
	var model := Pieces.build(team, outfit, show)
	var img: Image = await shoot(model, show)
	if img != null and not img.is_empty():
		if use_disk:
			img.save_png("%s/%s.png" % [DIR, k])
		var tex := ImageTexture.create_from_image(img)
		_cache[k] = tex
		made.emit(k, tex)
	_busy = false


# A picture of `model` (on the stage from now on: the last one is freed), framed on what it shows: it is drawn once
# from afar, then the camera moves so what was drawn fills the frame, twice (any size of thing: a halo, a dragon).
# show: "crown", "head", "upper", "lower" or "all" (its camera, YAW / LIFT / FILL). An upper body is framed on
# itself, its wings left out of the reckoning (they may run off the card: the clothes are what the card is about).
func shoot(model: Node3D, show: String) -> Image:
	for c in _stage.get_children():
		if c != model:
			c.free()
	if model.get_parent() == null:
		_stage.add_child(model)
	model.rotation.y = YAW.get(show, 0.35)
	var dir := Vector3(0, LIFT.get(show, 0.12), -1).normalized()
	var focus := Vector3(0, 1.45 if show in ["crown", "head"] else 1.0, 0)
	var dist := 8.0
	var vs := Vector2(_view.size)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await RenderingServer.frame_post_draw   # (the pose: the idle animation has run a frame)
	var wings: Node3D = model.find_child("WingMount", true, false) if show == "upper" else null
	var img: Image = null
	for pass_i in 3:
		if wings != null:
			wings.visible = pass_i == 2
		_cam.position = focus + dir * dist
		_cam.look_at(focus)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		img = _view.get_texture().get_image()
		var box := img.get_used_rect()
		if pass_i == 2 or box.size.x < 2 or box.size.y < 2:
			break
		var half_h := tan(deg_to_rad(_cam.fov) * 0.5) * dist
		var half_w := half_h * vs.x / vs.y
		var c := (Vector2(box.position) + Vector2(box.size) * 0.5) / vs * 2.0 - Vector2.ONE   # (-1..1, y down)
		var b := _cam.global_transform.basis
		focus += b.x * c.x * half_w - b.y * c.y * half_h
		dist = maxf(dist * maxf(box.size.x / vs.x, box.size.y / vs.y) / float(FILL.get(show, 0.9)), 0.15)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if img != null and not img.is_empty():
		img.convert(Image.FORMAT_RGBA8)
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	return img


# A swatch for a colour (skin, a blessing's or a flame's): a soft disc with a shine.
static var _swatches := {}


# `pad`: room round the disc (the Skin tab's big cards: 0.3), drawn finer.
# The No halo card (Dec 9): a faint gold ring seen from a little above, struck through.
static var _no_crown: Texture2D = null
static func no_crown() -> Texture2D:
	if _no_crown != null:
		return _no_crown
	var n := 160
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var gold := Color(0.85, 0.68, 0.3)
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) / n - Vector2(0.5, 0.5)
			var e := Vector2(p.x / 0.34, p.y / 0.12).length()   # the ring, an ellipse
			var ring := clampf(1.0 - absf(e - 1.0) * 9.0, 0.0, 1.0) * 0.45
			var d := absf(p.x + p.y) / sqrt(2.0)                  # the stroke, corner to corner
			var slash := clampf(1.0 - d * 40.0, 0.0, 1.0) * float(p.length() < 0.4) * 0.8
			var a := maxf(ring, slash)
			var col := gold if slash < ring else Color(0.75, 0.75, 0.78)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	_no_crown = ImageTexture.create_from_image(img)
	return _no_crown


static func swatch(c: Color, flame := false, pad := 0.0) -> Texture2D:
	var sk := "%s|%s|%s" % [c.to_html(false), flame, pad]
	if _swatches.has(sk):
		return _swatches[sk]
	var n := 96 if pad <= 0.0 else 160
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := (Vector2(x + 0.5, y + 0.5) / n - Vector2(0.5, 0.5)) * (1.0 + pad)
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
# `whole`: a picture of a whole outfit among pictures of single pieces (a FULL OUTFIT SWAP): a cyan edge.
static func dress_card(b: BaseButton, tint := Color(0, 0, 0, 0), whole := false) -> void:
	var tk := (tint.to_html() if tint.a > 0.0 else "") + ("|whole" if whole else "")
	if not _styles.has(tk):
		var group := {}
		for k: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var s := StyleBoxFlat.new()
			var on: bool = k.contains("pressed")
			if tint.a <= 0.0:
				s.bg_color = Color(0.2, 0.19, 0.16) if on else (Color(0.2, 0.2, 0.24) if k == "hover" else Color(0.16, 0.16, 0.19))
				s.border_color = Color(1.0, 0.8, 0.3) if on else Color(1, 1, 1, 0.08 if k == "normal" else 0.3)
			else:
				s.bg_color = tint.lightened(0.1 if k == "hover" else (0.06 if on else 0.0))
				s.border_color = Color(1.0, 0.8, 0.3) if on else Color(tint.lightened(0.4), 0.35 if k == "normal" else 0.7)
			s.set_border_width_all(3 if on else 1)
			if whole and not on:
				s.border_color = Color(0.3, 1.0, 1.0, 0.55 if k == "normal" else 0.9)
				s.set_border_width_all(2)
			s.set_corner_radius_all(6)
			group[k] = s
		_styles[tk] = group
	for k in _styles[tk]:
		b.add_theme_stylebox_override(k, _styles[tk][k])
