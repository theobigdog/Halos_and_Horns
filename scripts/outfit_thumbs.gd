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
#   piece(team, slot, value)      -> one piece alone (crown, head, upper, lower), or a skin color ("skin", "skinlight": a head in it)
#   texture(team, outfit, frame)  -> a whole outfit ("body"; "head": close on the head)
#   either returns a blank picture while one is being made; then `made` fires with its key (piece_key / key).
extends Node

signal made(key: String, tex: Texture2D)

const Characters = preload("res://scripts/characters.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")
const Builder = preload("res://scripts/body_builder.gd")
const SkinCard = preload("res://scripts/skin_card.gd")
# Pictures drawn here of pieces that aren't baked (the owner-only set, a skin not baked yet) are drawn again when this
# goes up. Baked pieces don't need it: their hashes name the pictures (wardrobe_pieces.gd).
const VERSION := 27   # (27, Dec 30: the owner-only set redone; 26, Dec 20: demons' wings open; 25, Dec 15 night: the owner-only set's heads were redone; its pictures on that machine were still the old faces)
const SIZE := Vector2i(168, 210)
const SS := 2                     # drawn at twice the size and shrunk (thin horns and halo rims stay smooth)
const FILL := {"crown": 0.8, "head": 0.86, "upper": 0.78, "lower": 0.9, "all": 0.92}
# The camera: the body turned this much, looked at from the front this far up (a crown from above, to see its ring).
const YAW := {"crown": 0.45, "head": 0.4, "upper": 0.35, "lower": 0.35, "all": 0.35}
const LIFT := {"crown": 0.5, "head": 0.08, "upper": 0.1, "lower": 0.14, "all": 0.12}
const DIR := "user://outfit_thumbs"
# Head cards (Ted, Dec 10: "WAY too much neck showing"; Dec 11: "crazy-long necks", "the Warden is zoomed out more
# than the others", "More weirdly-shaped head-shots"): every head is framed on ITSELF from the chin up, never on the
# whole piece (a long neck, hair down the back, a capelet). The chin is found on the head's own mesh (`chin_point`: the
# lowest point the head bone alone carries along the front of the face: a chin, a jaw, a beard's tip, a helmet's edge),
# carried by the head bone's pose (Dec 16, Ted: "bizarre neck shapes": only the face's front within CHIN_FACE_DEPTH of
# its foremost point and on the front silhouette counts, for every head alike; and whatever the neck bones carry is
# dropped from NECK_SLIVER under where the neck starts, so a beard or a beak may hang below with no neck beside it:
# `_drop_neck`); CHIN gives a head's chin height by hand (the rig's model space) where that misreads.
# The card is cut a sliver under it (CHIN_SLIVER), and every head is drawn at one scale (HEAD_VIEW: the card's height
# in metres), so faces match from card to card; only a head that wouldn't fit (tall horns, a hat, big ears) is drawn
# smaller, down to HEAD_VIEW_MAX. Any change here: bump wardrobe_pieces.gd HEAD_STYLE.
const CHIN := {}
const CHIN_DEFAULT := 1.96        # (no mesh to read: the men's chin)
const CHIN_SLIVER := 0.035        # (model units of neck left under the chin)
const CHIN_MID := 0.035           # (how far either side of the middle the chin is looked for, model units)
const CHIN_FACE_DEPTH := 0.055    # (how far behind the face's foremost point the chin may be, model units: a throat is
                                  # 0.07 or more, a men's chin ~0.035, a woman's ~0.03)
const CHIN_FACE_TOP := 2.075      # (the face's foremost point is looked for under this: about the nose)
const CHIN_SKIN := 0.012          # (and nothing shown stands further than this in front of it...)
const CHIN_BAND := 0.005          # (...within this much of its height, model units)
const CHIN_NECK_W := 0.5          # (a point the head bone carries less than this of rides the neck)
const NECK_SLIVER := 0.018        # (how much neck is left under where it starts, before it is dropped: about what the cut
                                  # leaves under a plain chin, so a plain head ends at the same line either way)
const HEAD_VIEW := 0.36           # (metres the card's height spans at a head's own scale)
const HEAD_VIEW_MAX := 0.5
const HEAD_FILL := Vector2(0.9, 0.86)  # (the share of the card's width / height a head may take)
const HEAD_SOLID := 0.12          # (solid_box)
# Heads held at the common scale whatever is round them (Deep Lure: her fan of lure-lit strands would shrink her face).
const HEAD_VIEW_OF := {"DeepLure": HEAD_VIEW}
# A head is centred on all that shows of it, hair and ears too, unless that pushes the face aside (Dec 24: Deep Lure's hair
# fans out behind her, and her face sat at the card's edge; Ted: the frame may cut off some of it): with the skull
# further than SKULL_OFF from the card's middle toward the side the face looks to (a share of the card's width; hers was
# 0.22, no other's is past 0.13) the card is centred on the skull instead, at the common scale, and what doesn't fit runs
# off its sides. (A skull far to the other side is right: a dragon's snout or a bog brute's jaw in front of it is face.)
# SKULL is its middle (the rig's model space), SKULL_AT where the other heads have it (their median).
const SKULL := Vector3(0.0, 2.1, 0.014)
const SKULL_OFF := 0.15
const SKULL_AT := 0.025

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
	Builder.FirstDraw.rests(_view)
	add_child(_view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.85
	preload("res://scripts/graphics.gd").close_holes(env.environment)   # (a Radeon left holes in what stands here)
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


# One piece alone: a halo or horns, a head, an upper or a lower body; or a skin color (one that moves: all its heads side by
# side, for SkinCard).
func piece(team: String, slot: String, value) -> Texture2D:
	if SaraSet.accepts(slot, value, team) and not SaraSet.owned():
		return _blank   # (one person's own set: never drawn or kept on disk on anyone else's machine)
	var b := baked(Pieces.item_id(team, slot, value))
	if b != null:
		return b
	return _wanted(piece_key(team, slot, value), team, Pieces.piece_outfit(team, slot, str(value)), "head" if slot.begins_with("skin") else slot)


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
	if _busy or _off or _view.disable_3d:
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


# Is a picture being made, or next to be made, built right here on the main thread (a piece alone: wardrobe_pieces.gd)?
# The background builder must not build at the same time (wardrobe.gd pauses it). A whole outfit (saved looks) is
# built by the background builder itself (Dec 10: built here, each one froze the game for a second or more, mid-round
# too, every time a release changed a piece's picture).
func wants_main() -> bool:
	if _busy:
		return _busy_main
	var q: Array = _queue if not _queue.is_empty() else _later
	return not q.is_empty() and (q[0][3] != "all" or Builder.sync)


var _busy_main := false


# Whoever shows these pictures calls this every frame. A piece's picture (through wardrobe_pieces.gd: only the owner-only set's, or one not baked yet) is
# built right here on the main thread, with the same skin scripts the background builder (scripts/body_builder.gd)
# uses, whose caches aren't safe to share at once: while one waits, the builder starts nothing new, and it is only
# drawn once the builder is between bodies. A saved look's picture is built by the builder itself (Dec 10).
# In the game this goes on with the Wardrobe shut too (menu_wardrobe.gd Rest): the lobby and the shrine have such pictures as well.
static func pace(of) -> void:
	if of == null or not is_instance_valid(of) or DisplayServer.get_name() == "headless":
		return
	var main_build: bool = of.wants_main()
	Builder.set_paused(main_build)
	of.set_process(not main_build or Builder.idle())


func _make(k: String, team: String, outfit: Dictionary, show: String) -> void:
	var model: Node3D
	_busy_main = show != "all" or Builder.sync
	if _busy_main:
		model = Pieces.build(team, outfit, show)
	else:
		model = Builder.body(team, outfit, 1.7, Callable(), false, false)
		_stage.add_child(model)
		model.visible = false
		if str(model.get("pending")) != "":
			await model.body_ready
		if not is_instance_valid(model):
			_busy = false
			return
		model.visible = true
	var img: Image = await shoot_card(model, show, outfit)
	if img != null and not img.is_empty():
		if use_disk:
			img.save_png("%s/%s.png" % [DIR, k])
		var tex := ImageTexture.create_from_image(img)
		_cache[k] = tex
		made.emit(k, tex)
	_busy = false


# How far up the camera of a picture is: LIFT, unless the crown names its own ("card_lift" on the node its script
# makes: the snowflake leans back by just the angle crowns are looked down at, and its card was a thin white line).
static func card_lift(model: Node3D, show: String) -> float:
	if show == "crown":
		for n: Node in model.find_children("*", "Node3D", true, false):
			if n.has_meta("card_lift"):
				return float(n.get_meta("card_lift"))
	return LIFT.get(show, 0.12)


# A piece that acts out a little play names the moment its picture shows ("card_time", in seconds, on the node its script makes): its
# shaders' clock is stopped there, on this picture's own copies, or a card would catch a chandelier half blown out.
static var _clock := RegEx.create_from_string("\\bTIME\\b")


static func hold_still(model: Node3D) -> void:
	for n: Node in model.find_children("*", "Node3D", true, false):
		if not n.has_meta("card_time"):
			continue
		for mi: Node in [n] + n.find_children("*", "MeshInstance3D", true, false):
			var m := (mi as MeshInstance3D).material_override as ShaderMaterial if mi is MeshInstance3D else null
			if m != null and m.shader != null:
				var sh := Shader.new()
				sh.code = _clock.sub(m.shader.code, "%.4f" % float(n.get_meta("card_time")), true)
				var held := ShaderMaterial.new()      # (never duplicate(): it loses the colors, skin_cycle.gd `_copy`)
				held.shader = sh
				held.render_priority = m.render_priority
				for u: Dictionary in m.shader.get_shader_uniform_list():
					var v = m.get_shader_parameter(u["name"])
					if v != null:
						held.set_shader_parameter(u["name"], v)
				mi.material_override = held


# A card's picture of a model wearing `outfit`.
func shoot_card(model: Node3D, show: String, outfit: Dictionary) -> Image:
	var head := str(outfit.get("head", ""))
	if not outfit.has("card") or not model.has_node("SkinCycle"):
		return await shoot(model, show, head)
	# (a skin whose color moves: the head as it is at COLUMNS x ROWS moments of its round, all in one pose, side by side)
	await shoot(model, show, head)
	var was := model.process_mode
	model.process_mode = Node.PROCESS_MODE_DISABLED
	var all := Image.create(SIZE.x * SkinCard.COLUMNS, SIZE.y * SkinCard.ROWS, false, Image.FORMAT_RGBA8)
	for n in SkinCard.COLUMNS * SkinCard.ROWS:
		SkinCard.hold(model, float(n) / (SkinCard.COLUMNS * SkinCard.ROWS))
		var one: Image = await shoot(model, show, head)
		if one == null or one.is_empty():
			return null
		@warning_ignore("integer_division")
		all.blit_rect(one, Rect2i(Vector2i.ZERO, SIZE), Vector2i(n % SkinCard.COLUMNS, n / SkinCard.COLUMNS) * SIZE)
	model.process_mode = was
	return all


# A picture of `model` (on the stage from now on: the last one is freed), framed on what it shows: it is drawn once
# from afar, then the camera moves so what was drawn fills the frame, twice (any size of thing: a halo, a dragon).
# show: "crown", "head", "upper", "lower" or "all" (its camera, YAW / LIFT / FILL). An upper body is framed on
# itself, its wings left out of the reckoning (they may run off the card: the clothes are what the card is about).
# `head`: the head's id, for a head picture (framed from its chin up at one scale: CHIN, HEAD_VIEW).
func shoot(model: Node3D, show: String, head := "") -> Image:
	for c in _stage.get_children():
		if c != model:
			c.free()
	if model.get_parent() == null:
		_stage.add_child(model)
	hold_still(model)
	model.set("wings_open", true)   # (Ted, Dec 20: a demon's wings are out and open in every picture; in the game they shut)
	model.rotation.y = YAW.get(show, 0.35)
	var dir := Vector3(0, card_lift(model, show), -1).normalized()
	var focus := Vector3(0, 1.45 if show in ["crown", "head"] else 1.0, 0)
	var dist := 8.0
	var vs := Vector2(_view.size)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await _drawn(1)   # (the pose: the idle animation has run a frame)
	var wings: Node3D = model.find_child("WingMount", true, false) if show == "upper" else null
	# (what drifts about a head, sparks or gold dust, is in its picture but doesn't count for its size: motes.gd)
	var motes: Node3D = model.find_child("MotesMount", true, false) if show == "head" else null
	var chin = chin_point(model, head) if show == "head" else null   # (the cut under the chin, world space)
	var neck_at = last_neck_point if chin != null else null   # (where the neck starts showing under the jaw)
	var was_mode := model.process_mode
	if chin != null:
		model.process_mode = Node.PROCESS_MODE_DISABLED   # (one pose for the picture and its neck mask: _drop_neck)
	var img: Image = null
	var cut_row := -1
	var again := false      # (it came out wrong and is being framed once more)
	var pass_i := 0
	while true:
		if wings != null:
			wings.visible = pass_i == 2
		if motes != null:
			motes.visible = pass_i == 2
		_cam.position = focus + dir * dist
		_cam.look_at(focus)
		await _drawn(2)
		img = _view.get_texture().get_image()
		if neck_at != null:   # (before framing: a head is framed on what is left of it)
			img.convert(Image.FORMAT_RGBA8)
			await _drop_neck(model, img, roundi(_cam.unproject_position(neck_at).y), pass_i == 2)
		var box := img.get_used_rect()
		cut_row = -1
		if chin != null:
			cut_row = roundi(_cam.unproject_position(chin).y)
			if cut_row > box.position.y + 4 and cut_row < box.end.y:   # (else nothing to cut: framed whole)
				box = solid_box(img.get_region(Rect2i(0, 0, int(vs.x), cut_row)))
			else:
				cut_row = -1
		if box.size.x < 2 or box.size.y < 2:
			break
		if pass_i == 2:
			if show == "crown" and not again and _cut_off(box):
				# (Dec 24: Foxfire's horns were cut off on the left. The camera is moved as if what it frames stood as far
				# off as `focus`, which starts at the head: a crown stands above that, so nearer. It hardly matters for one of
				# the usual size, but horns 9 cm tall are looked at from 30 cm: most of them were off the picture in the second
				# look, and the third was framed on the rest. So a crown that comes out cut is framed again from its own middle.)
				focus = _middle(model)
				dist = 2.0
				pass_i = 0
			elif cut_row >= 0 and not again and _cam.unproject_position(_skull(model)).x / vs.x - 0.5 > SKULL_OFF:
				focus = _skull(model)
				dist = float(HEAD_VIEW_OF.get(head, HEAD_VIEW)) * 0.5 / tan(deg_to_rad(_cam.fov) * 0.5)
				pass_i = 1
			else:
				break
			again = true
			continue
		pass_i += 1
		var half_h := tan(deg_to_rad(_cam.fov) * 0.5) * dist
		var half_w := half_h * vs.x / vs.y
		var b := _cam.global_transform.basis
		if show == "head" and again:
			# (centred on its skull: across on that, up and down on what is above the cut; the scale stays)
			var at := Vector2(_cam.unproject_position(_skull(model)).x / vs.x - SKULL_AT, (box.position.y + box.end.y) * 0.5 / vs.y) * 2.0 - Vector2.ONE
			focus += b.x * at.x * half_w - b.y * at.y * half_h
			continue
		if cut_row >= 0:
			# a head: the card spans HEAD_VIEW metres (more only if what is above the chin wouldn't fit), the cut on
			# its bottom edge, the head's middle across
			var per_px := 2.0 * half_h / vs.y
			var need := maxf((cut_row - box.position.y) * per_px / HEAD_FILL.y, box.size.x * per_px / HEAD_FILL.x * vs.y / vs.x)
			var view_h := clampf(need, HEAD_VIEW, HEAD_VIEW_OF.get(head, HEAD_VIEW_MAX))
			var cx := (box.position.x + box.size.x * 0.5) / vs.x * 2.0 - 1.0
			var cut_x := _cam.unproject_position(chin).x / vs.x * 2.0 - 1.0
			dist = view_h * 0.5 / tan(deg_to_rad(_cam.fov) * 0.5)
			focus = chin + b.x * (cx - cut_x) * half_w + b.y * view_h * 0.5
			continue
		var c := (Vector2(box.position) + Vector2(box.size) * 0.5) / vs * 2.0 - Vector2.ONE   # (-1..1, y down)
		focus += b.x * c.x * half_w - b.y * c.y * half_h
		dist = maxf(dist * maxf(box.size.x / vs.x, box.size.y / vs.y) / float(FILL.get(show, 0.9)), 0.15)
		if show == "crown" and pass_i == 2:
			model.process_mode = Node.PROCESS_MODE_DISABLED   # (drawn as it was measured: a hitch here moved it off the card)
	if cut_row >= 0 and cut_row < img.get_height():
		# (nothing under the cut: a neck, a beard's or hair's length, a collar end at the card's edge)
		img.convert(Image.FORMAT_RGBA8)
		img.fill_rect(Rect2i(0, cut_row, img.get_width(), img.get_height() - cut_row), Color(0, 0, 0, 0))
	model.process_mode = was_mode
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if img != null and not img.is_empty():
		img.convert(Image.FORMAT_RGBA8)
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	return img


# So many pictures later. (While somebody waits behind a loading screen nothing is drawn here, plain_first.gd `rests`: so many after that, or an empty one would be kept.)
func _drawn(pictures: int) -> void:
	var left := pictures
	while left > 0:
		await RenderingServer.frame_post_draw
		left = pictures if _view.disable_3d else left - 1


# Does what was drawn run into the picture's edge?
func _cut_off(box: Rect2i) -> bool:
	return box.position.x <= 0 or box.position.y <= 0 or box.end.x >= _view.size.x or box.end.y >= _view.size.y


# The middle of what `model` shows (world space).
static func _middle(model: Node3D) -> Vector3:
	var all := AABB()
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree() and mi.mesh != null:
			var b := mi.global_transform * mi.get_aabb()
			all = b if all.size == Vector3.ZERO else all.merge(b)
	return all.get_center()


# The skull's middle (world space), moved with the head bone's pose.
static func _skull(model: Node3D) -> Vector3:
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var hb := sk.find_bone("head")
	return sk.global_transform * (sk.get_bone_global_pose(hb) * (sk.get_bone_global_rest(hb).affine_inverse() * SKULL))


# The neck under a head picture's jaw (Ted 4, Dec 16: a beard or a beak hangs below the jaw, and the cut under it left
# the neck showing beside it): the model is drawn once more with every mesh in a flat mask, white where the head bone
# carries a point (>= half) and black where the neck or chest does, and from `from_row` down whatever the neck carries
# is made see-through in `img` (a beard, a beak, a jaw, hair that rides the head stay). Same camera, same frozen pose.
# With `stump` what the head has inside its neck goes too (Dec 24: the skull's underside, let down into the neck, was left
# hanging as a strip of skin under the gap): NECK_IN is the neck's radius with a hair over (tall_figure.gd NECK, 1.05 as
# deep as wide). Only in the last look: the framing before it stays what it was.
const NECK_IN := 0.067
const NECK_MASK_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform int head_bind = -1;
uniform bool all_head = false;
uniform mat4 to_rest = mat4(1.0);   // (world to the rig's rest pose, by the head bone)
uniform float stump_y = -100.0;     // (the head's own skin inside the neck, below this, counts as neck)
uniform float neck_r = 0.0;
varying float w;
varying vec3 at;
void vertex() {
	at = (to_rest * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w = all_head ? 1.0 : 0.0;
	if (!all_head && head_bind >= 0) {
		for (int i = 0; i < 4; i++) {
			if (int(BONE_INDICES[i]) == head_bind) { w += BONE_WEIGHTS[i]; }
		}
	}
}
void fragment() {
	bool inside = at.y < stump_y && length(vec2(at.x, at.z / 1.05)) < neck_r;
	ALBEDO = vec3(inside ? 0.0 : step(0.5, w));
}
"""
static var _mask_shader: Shader = null
static var debug_mask := ""   # (tools: save the last neck mask here)


func _drop_neck(model: Node3D, img: Image, from_row: int, stump := false) -> void:
	if from_row >= img.get_height():
		return
	from_row = maxi(from_row, 0)
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	var sk: Skeleton3D = found[0]
	var hb := sk.find_bone("head")
	if _mask_shader == null:
		_mask_shader = load("res://scripts/shader_ahead.gd").of(NECK_MASK_SHADER)
	var undo := []   # [node, material_override, material_overlay, visible]
	for g: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		undo.append([g, g.material_override, g.material_overlay, g.visible])
		if not g is MeshInstance3D:
			g.visible = false   # (no mask: never dropped)
			continue
		var mi := g as MeshInstance3D
		var m := ShaderMaterial.new()
		m.shader = _mask_shader
		var on_head := false
		var p := mi.get_parent()
		while p != null and p != sk:
			if p is BoneAttachment3D:
				on_head = (p as BoneAttachment3D).bone_name == "head"
				break
			p = p.get_parent()
		var bind := -1
		if not on_head and mi.skin != null:
			for i in mi.skin.get_bind_count():
				var b := mi.skin.get_bind_bone(i)
				if b < 0:
					b = sk.find_bone(mi.skin.get_bind_name(i))
				if b == hb:
					bind = i
					break
		elif not on_head:
			bind = hb   # (no skin of its own: Godot binds the skeleton's bones in order)
		m.set_shader_parameter("head_bind", bind)
		m.set_shader_parameter("all_head", on_head)
		if stump and hb >= 0:
			m.set_shader_parameter("to_rest", sk.get_bone_global_rest(hb) * (sk.global_transform * sk.get_bone_global_pose(hb)).affine_inverse())
			m.set_shader_parameter("stump_y", last_neck - NECK_SLIVER)
			m.set_shader_parameter("neck_r", NECK_IN)
		mi.material_override = m
		mi.material_overlay = null
	await _drawn(2)
	var mask := _view.get_texture().get_image()
	for u in undo:
		u[0].material_override = u[1]
		u[0].material_overlay = u[2]
		u[0].visible = u[3]
	mask.convert(Image.FORMAT_RGBA8)
	if debug_mask != "":
		mask.save_png(debug_mask)
		print("MASK row %d of %d" % [from_row, img.get_height()])
	var w := img.get_width()
	var h := img.get_height()
	# how much of each pixel is neck in front (coverage minus head: the clear colour is black and see-through), taken
	# a pixel wider all round so no rim of neck is left at its edges
	var used := img.get_used_rect()
	var x0 := maxi(used.position.x - 1, 0)
	var x1 := mini(used.end.x + 1, w)
	var neck := PackedFloat32Array()
	neck.resize(w * h)
	for y in range(maxi(from_row - 1, 0), mini(used.end.y + 1, h)):
		for x in range(x0, x1):
			var c := mask.get_pixel(x, y)
			neck[y * w + x] = clampf(c.a - c.r, 0.0, 1.0)
	for y in range(from_row, mini(used.end.y, h)):
		for x in range(used.position.x, used.end.x):
			var e := 0.0
			for dy in range(-1, 2):
				var yy := clampi(y + dy, 0, h - 1)
				for dx in range(-1, 2):
					e = maxf(e, neck[yy * w + clampi(x + dx, 0, w - 1)])
			if e > 0.25:
				var c := img.get_pixel(x, y)
				c.a *= 1.0 - smoothstep(0.25, 0.6, e)
				img.set_pixel(x, y, c)


# What a head picture frames on, above the cut: its used rect, across only as wide as the columns that are solid for
# HEAD_SOLID of its height (stray locks and strands may run off the card's sides; a head, ears, horns may not).
static func solid_box(img: Image) -> Rect2i:
	var box := img.get_used_rect()
	if box.size.y < 4:
		return box
	var need := box.size.y * HEAD_SOLID
	var l := box.end.x
	var r := box.position.x - 1
	for x in range(box.position.x, box.end.x):
		var n := 0
		for y in range(box.position.y, box.end.y, 2):
			if img.get_pixel(x, y).a > 0.5:
				n += 2
		if n >= need:
			l = mini(l, x)
			r = x
	if r < l:
		return box
	return Rect2i(l, box.position.y, r - l + 1, box.size.y)


# Where a head picture is cut (world space): CHIN_SLIVER under the head's chin, moved with the head bone's pose; null
# for a body without a "head" bone (a classic). Ted 4, Dec 16: the men's necks (and some women's) are skinned to the
# head bone far down, and hidden rows folded inside the neck stood in for the chin: the card ran down the neck.
# The chin, the same rule for every head: of every shown vertex the head bone alone carries (>= 90%, or anything hung on
# a head BoneAttachment3D), within CHIN_MID of the face's middle and in front of the head bone, within CHIN_FACE_DEPTH
# of the face's foremost point under the nose (a throat is further back) and on the front silhouette (nothing shown
# stands more than CHIN_SKIN in front of it at its height: hidden rows folded inside a neck), the lowest (rest pose,
# the rig's model space: +y up, +z the face's front). A beard's tip, a helmet's or hood's rim, a snout's jaw count as
# the chin. A mesh named *Neck* is never a chin. Also measured: where the neck starts (`last_neck_point`: the highest
# point in that strip the head bone carries less than CHIN_NECK_W of), for `_drop_neck`.
static var last_chin := NAN   # (the chin height found, model space: for tools)
static var last_neck := NAN   # (the neck's top found, model space: for tools)
static var last_neck_point = null   # (the same, world space, or null: shoot() masks the neck from there down)
static func chin_point(model: Node3D, head: String):
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return null
	var sk: Skeleton3D = found[0]
	var hb := sk.find_bone("head")
	if hb < 0:
		return null
	var rest := sk.get_bone_global_rest(hb)
	var pose := sk.get_bone_global_pose(hb)
	var to_sk := sk.global_transform.affine_inverse()
	var front := rest.origin.z + 0.03
	var pts := PackedVector3Array()    # (the candidates)
	var wall := {}   # (everything shown in the strip, by height: CHIN_BAND row -> its foremost z)
	var necks := PackedVector3Array()   # (what rides the neck and chest, not the head: a neck, a collar)
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var neck := mi.name.contains("Neck")   # (the women's heads draw their neck as its own mesh, partly on the head bone)
		var on_head := false   # (hung on the head bone: all of it rides the head)
		var p := mi.get_parent()
		while p != null and p != sk:
			if p is BoneAttachment3D:
				on_head = (p as BoneAttachment3D).bone_name == "head"
				break
			p = p.get_parent()
		var xf := to_sk * mi.global_transform
		if on_head:
			xf = rest * pose.affine_inverse() * xf
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones = arr[Mesh.ARRAY_BONES]
			var wts = arr[Mesh.ARRAY_WEIGHTS]
			var skinned: bool = not on_head and bones != null and wts != null and (bones as PackedInt32Array).size() > 0
			var per := (bones as PackedInt32Array).size() / maxi(1, v.size()) if skinned else 0
			var head_ids := {}   # (skin bind index -> is it the head bone)
			for k in v.size():
				var q := xf * v[k]
				if absf(q.x) >= CHIN_MID or q.z <= front:
					continue
				var row := floori(q.y / CHIN_BAND)
				wall[row] = maxf(wall.get(row, -INF), q.z)
				if not on_head and not skinned:
					continue
				var w := 1.0
				if skinned:
					w = 0.0
					for m in per:
						var bi: int = bones[k * per + m]
						if not head_ids.has(bi):
							var b := bi
							if mi.skin != null and bi < mi.skin.get_bind_count():
								b = mi.skin.get_bind_bone(bi)
								if b < 0:
									b = sk.find_bone(mi.skin.get_bind_name(bi))
							head_ids[bi] = b == hb
						if head_ids[bi]:
							w += wts[k * per + m]
				if w < CHIN_NECK_W:
					necks.append(q)
				if w >= 0.9 and not neck:
					pts.append(q)
	# the face's front: its foremost point under the nose (a hat's brim, a horn, a lure over the eyes are not the face)
	var tip := -INF
	for q in pts:
		if q.y < CHIN_FACE_TOP:
			tip = maxf(tip, q.z)
	var low := INF
	var low_z := front
	for q in pts:
		if q.y >= low or q.z < tip - CHIN_FACE_DEPTH:
			continue
		var row := floori(q.y / CHIN_BAND)
		if maxf(wall.get(row - 1, -INF), maxf(wall.get(row, -INF), wall.get(row + 1, -INF))) <= q.z + CHIN_SKIN:
			low = q.y
			low_z = q.z
	# the neck's top: the highest point of it on the front silhouette (where it meets the jaw)
	var neck_top := -INF
	var neck_z := front
	for q in necks:
		if q.y > neck_top:
			neck_top = q.y
			neck_z = q.z
	last_neck = neck_top
	last_neck_point = null if neck_top == -INF else sk.global_transform * (pose * (rest.affine_inverse() * Vector3(0.0, neck_top - NECK_SLIVER, neck_z)))
	if head != "" and CHIN.has(head):
		low = CHIN[head]
	elif low == INF:
		low = CHIN_DEFAULT
	last_chin = low
	return sk.global_transform * (pose * (rest.affine_inverse() * Vector3(0.0, low - CHIN_SLIVER, low_z)))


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


# A blessing's or a flame's color as a small flame, white-hot at its root (for the tools: the cards show the real thing).
static var _swatches := {}


static func swatch(c: Color) -> Texture2D:
	var sk := c.to_html(false)
	if _swatches.has(sk):
		return _swatches[sk]
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var q := (Vector2(x + 0.5, y + 0.5) / n - Vector2(0.5, 0.5)) * 2.0 + Vector2(0, 0.15)
			var w := 0.55 * sqrt(maxf(0.0, (q.y + 0.85) / 1.6)) * (1.0 - smoothstep(0.35, 0.75, q.y))
			var a := clampf((w - absf(q.x)) * 30.0, 0.0, 1.0) * float(q.y > -0.85 and q.y < 0.75)
			var col := c.lerp(Color(1, 0.95, 0.8), clampf((q.y + 0.2) * 1.4 * (1.0 - absf(q.x) * 2.5), 0.0, 0.8))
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
