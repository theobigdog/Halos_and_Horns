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
const Builder = preload("res://scripts/body_builder.gd")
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
# Heads whose picture is trimmed to the head and a sliver of neck (Ted, Dec 10: "The Wardrobe's Head previews, for both
# teams, for the very basic models, has WAY too much neck showing"): the starter heads and the other plain heads on a
# long bare neck. (Hair, a beard or a collar below the chin keeps a picture whole anyway: neck_cut.)
const TRIM_NECK := ["AngelNovice", "AngelSentinel", "AngelHerald", "TallKnightBare", "TallKnightAmari",
	"TallBarbarianRowan", "PearlyBouncer", "SeasonSummer", "SeasonWinter", "Alchemist",
	"DemonScamp", "DemonBrawler", "DemonTrickster", "ElementalFire", "FallenPaladin", "PrismaticFiend"]
const TRIM_FILL := 0.8            # (a trimmed head's share of the card: a little room round it)
const TRIM_SLIVER := 0.09         # (the neck left under the chin, of the head's height)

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
	var img: Image = await shoot(model, show, show == "head" and str(outfit.get("head", "")) in TRIM_NECK)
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
# `trim`: a head picture cut under the chin (TRIM_NECK).
func shoot(model: Node3D, show: String, trim := false) -> Image:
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
	if trim and show == "head" and img != null and not img.is_empty():
		# (Ted, Dec 10: "WAY too much neck showing" on the plain heads: a bare neck below the chin is framed out, a
		# sliver left; hair, a beard, a hood or a collar below the chin keeps the whole picture)
		var cut := neck_cut(img)
		if cut.size.y > 1:
			# (cut out of the picture drawn, at twice the card's size: the frame round the head, its foot on the cut,
			# the room left going above)
			var fh := maxf(float(cut.size.y), cut.size.x * vs.y / vs.x) / TRIM_FILL
			var fw := fh * vs.x / vs.y
			var frame := Rect2i(roundi(cut.position.x + cut.size.x * 0.5 - fw * 0.5), roundi(cut.end.y - fh), roundi(fw), roundi(fh))
			var out := Image.create(frame.size.x, frame.size.y, false, img.get_format())
			var src := frame.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			out.blit_rect(img, src, src.position - frame.position)
			img = out
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if img != null and not img.is_empty():
		img.convert(Image.FORMAT_RGBA8)
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	return img


# A head picture's frame without its bare neck (Ted, Dec 10): the head from its top to just under the chin, or an
# empty Rect2i when there is no long bare neck to trim. Read off the picture's silhouette, row by row: a neck is a long
# narrow run reaching the bottom; the chin is where the outline widens above it. Long hair, a beard, a hood or a cloak
# below the chin are as wide as the head, so those pictures stay whole.
static func neck_cut(img: Image) -> Rect2i:
	var box := img.get_used_rect()
	if box.size.y < 16:
		return Rect2i()
	var lo := PackedInt32Array()   # each row's leftmost and rightmost solid pixel
	var hi := PackedInt32Array()
	var widest := 0
	for y in range(box.position.y, box.end.y):
		var l := -1
		var r := -1
		for x in range(box.position.x, box.end.x):
			if img.get_pixel(x, y).a > 0.5:
				if l < 0:
					l = x
				r = x
		lo.append(l)
		hi.append(r)
		widest = maxi(widest, r - l + 1 if l >= 0 else 0)
	var n := lo.size()
	var width := func(i: int) -> int: return hi[i] - lo[i] + 1 if lo[i] >= 0 else 0
	# the narrowest row in the bottom half (not its last rows: a neck's rounded foot): the neck, if narrow enough
	var at := -1
	var w_min := widest
	for i in range(n / 2, n * 9 / 10):
		var wi: int = width.call(i)
		if wi > 0 and wi < w_min:
			w_min = wi
			at = i
	if at < 0 or w_min > widest * 0.6 or w_min < widest * 0.3:   # (narrower than a neck: a braid, a tail)
		return Rect2i()
	# below it only the neck and its foot: nothing as wide as the head (no hair, beard, hood or cloak)
	for i in range(at, n):
		if width.call(i) > widest * 0.75:
			return Rect2i()
	# the chin: going up from the neck's narrowest, the first row where the face's side of the outline leaves the
	# neck's (the face's side: the edge that moves most between the neck and the head's widest row, near its top)
	var top_row := 0
	for i in n / 4:
		if width.call(i) > width.call(top_row):
			top_row = i
	var side := lo if absi(lo[at] - lo[top_row]) >= absi(hi[at] - hi[top_row]) else hi
	var tol := maxi(2, int(widest * 0.02))
	var chin := at
	while chin > 0 and lo[chin - 1] >= 0 and absi(side[chin - 1] - side[at]) <= tol:
		chin -= 1
	chin -= 1
	if chin < 0 or float(n - chin) < n * 0.14:
		return Rect2i()   # (hardly any neck showing)
	var keep := mini(n, chin + 1 + int(chin * TRIM_SLIVER))   # (a sliver of neck under the chin)
	var l2 := box.end.x
	var r2 := box.position.x
	for i in keep:
		if lo[i] >= 0:
			l2 = mini(l2, lo[i])
			r2 = maxi(r2, hi[i])
	return Rect2i(l2, box.position.y, r2 - l2 + 1, keep)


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
