# One lesson of the Tutorials (Dec 23-28): its clip, playing live in a world of its own, its one or two sentences, and the keys
# to press. A voice may read the sentences: the one being read is lit, so the words on the page are the caption.
#   var card := TutorialCard.new("leap"); card.k = 1.4; card.looks = {"angel": outfit, "demon": outfit}; page.add_child(card)
# Then its parts are there, to be put wherever they belong (menu_info.gd): `clip` (CLIP times k big), `words` and `keys`. The
# last lesson of a team has no clip and no keys, only its one sentence. The card itself is nothing one sees: it keeps the time.
# Drawn only while it can be seen.
extends Node

const Clips = preload("res://scripts/tutorial_clips.gd")
const Keybinds = preload("res://scripts/keybinds.gd")
const TitleArt = preload("res://scripts/title_art.gd")
const Kit = preload("res://scripts/menu_kit.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Stage = preload("res://scripts/tutorial_stage.gd")
const Graphics = preload("res://scripts/graphics.gd")

const CLIP := Vector2(736, 414)          # 16:9
const VOICE_AFTER := 0.5                 # seconds into the clip before the voice starts
const HUSH_DB := -9.0                    # the clip's own sounds while the voice speaks

signal spoke                             # the voice started (the preview tool mixes it in itself)

var id := ""
var team := "angel"
var looks := {}                          # what the clip's players wear: {"angel": outfit, "demon": outfit}
var slot := 1                            # the key this skill is on (1 or 2; 0: it isn't one of the two picked)
var k := 1.0                             # how many of the screen's units to one of the clip's (say so before it is added)
var clip: Control                        # its parts (null: it has none)
var words: VBoxContainer
var keys: Control
var stage: Node3D                        # (null on the last lesson, as is the view)
var view: SubViewport
var voice_on := true
var voice: AudioStream                   # its recording (null: none yet)
var line_at: Array = []                  # when each sentence starts in it (seconds)
var _over: Overlay
var _words: Array = []                   # a Label a sentence
var _speaker: AudioStreamPlayer
var _level := 0.0                            # dB: how far the clip's own sounds are down now
var _caps := {}                          # the keys ("skill": its own, "run"...): each goes down when the clip's does
var _said := -1.0                        # seconds since the voice started, else -1
var _heard := false                      # read once: it doesn't start over with every loop
var _age := 0.0


func _init(skill := "leap") -> void:
	id = skill
	team = Clips.team(id)


func _color() -> Color:
	return Kit.GOLD if team == "angel" else Kit.HOT


func _ready() -> void:
	if voice == null:
		voice = Clips.voice(id)
		line_at = Clips.line_starts(id)
	Sfx.setup_bus()   # (the preview tools have no main.gd to do it)
	_speaker = AudioStreamPlayer.new()
	_speaker.bus = Sfx.VOICE_BUS
	add_child(_speaker)
	if Clips.is_rest(id):
		words = Kit.col(0)
		var w := Kit.carved(Clips.lines(id)[0], 84.0, _color())
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		w.add_theme_constant_override("outline_size", roundi(Kit.f(84.0) * 0.14))
		w.add_theme_color_override("font_outline_color", Color("1b1024"))
		words.add_child(w)
		_words.append(w)
		return
	clip = _make_clip()
	words = _make_lines()
	keys = _make_keys()


# What it says: a line or two for each sentence; on a first-round page each beside its icon.
func _make_lines() -> VBoxContainer:
	var icons := Clips.line_icons(id)
	var box := Kit.col(30.0 if icons.is_empty() else 20.0)
	var said := Clips.lines(id)
	for i in said.size():
		var w := Kit.label(said[i], 36.0 if icons.is_empty() else 33.0, Kit.CREAM, true)
		w.name = "Line%d" % i
		w.add_theme_constant_override("line_spacing", roundi(Kit.r(5.0 if icons.is_empty() else 2.0)))
		_words.append(w)
		if icons.is_empty():
			box.add_child(w)
			continue
		var row := Kit.row(18)
		var icon := Clips.icon(icons[i])
		icon.custom_minimum_size = Vector2(Kit.r(76), Kit.r(76))
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(Kit.fill(w))
		box.add_child(row)
	return box


# The keys, each with what it does, and under them when it works again or how long it lasts.
func _make_keys() -> Control:
	var box := Kit.col(14)
	var notes := Array(Clips.when(id).split("\n", false))
	if Clips.is_round(id):
		var line := HFlowContainer.new()
		line.add_theme_constant_override("h_separation", roundi(Kit.r(34)))
		line.add_theme_constant_override("v_separation", roundi(Kit.r(14)))
		for what in Clips.first_keys(id):
			line.add_child(_make_key(what[0], what[1]))
		box.add_child(line)
	elif Clips.is_skill(id):
		var how: String = ", " + Clips.CLIPS[id]["when"] if Clips.CLIPS[id].has("when") else ""
		if how != "":
			notes.pop_front()   # (it stands beside the key)
		if slot != 0:
			box.add_child(_make_key("skill", ["your first skill", "your second skill"][slot - 1] + how))
		else:                   # (not picked: it can go on either key)
			box.add_child(_make_key("skill", "as your first skill" + how))
			box.add_child(_make_key("other", "as your second" + how))
	if not notes.is_empty():
		var says := ". ".join(notes.map(func(n: String): return n.left(1).to_upper() + n.substr(1))) + "."
		var l := Kit.label(says, 26.0, Kit.DIM, true)
		l.name = "Notes"
		box.add_child(l)
	return box


func _make_key(key: String, does: String) -> Control:
	var row := Kit.row(12)
	var cap: PanelContainer = load("res://scripts/menu_frame.gd").key(key_text(key))
	cap.name = "Key_" + key
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cap)
	_caps[key] = {"box": cap.get_theme_stylebox("panel"), "word": cap.get_child(0), "mark": {}, "down": 0.0}
	var l := Kit.label(does, 28.0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	return row


func _exit_tree() -> void:
	Stage.set_volume(0.0)


# What a clip is drawn in (fx_warmup.gd draws both gardens ahead in one like it, a tiny one: these settings decide what the
# graphics card has to make ready).
static func clip_view(px: Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.own_world_3d = true
	v.size = px
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(Graphics.quality, 0, 2)]
	v.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	v.positional_shadow_atlas_size = 0
	return v


# The live clip, with the keys, the height mark and the rest drawn over it at the screen's own sharpness.
func _make_clip() -> Control:
	var frame := Control.new()
	frame.name = "Clip"
	frame.custom_minimum_size = CLIP * k
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (as many pixels as it covers, up to as many as a round has on such a screen)
	var px := clampf(k * get_viewport().get_screen_transform().get_scale().x, 0.8, ([720.0, 900.0, 1080.0][clampi(Graphics.quality, 0, 2)]) / CLIP.y)
	view = clip_view(Vector2i((CLIP * px).round()))
	view.audio_listener_enable_3d = true   # (the effects' own sounds, heard from the clip's camera)
	add_child(view)
	stage = Clips.stage(id)
	stage.team = team
	stage.looks = looks
	stage.pressed.connect(_on_pressed)
	view.add_child(stage)
	var pic := TextureRect.new()
	pic.texture = view.get_texture()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_child(pic)
	_over = Overlay.new()
	_over.card = self
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.size = CLIP            # (it draws in the clip's own units, whatever k is)
	_over.scale = Vector2.ONE * k
	frame.add_child(_over)
	return frame


# ---------------------------------------------------------------- what the page's buttons do

func set_voice(on: bool) -> void:
	voice_on = on
	_hush()


# The clip, and the voice, from the start.
func again() -> void:
	_hush()
	if stage != null and stage.ready_to_play:
		stage.restart()


# Still, and silent: something else covers it.
func stop() -> void:
	_speaker.stop()
	process_mode = Node.PROCESS_MODE_DISABLED


# Quiet, and ready to be read from the start again.
func _hush() -> void:
	_heard = false
	_said = -1.0
	_speaker.stop()


# What stands on a key of the clip's: "skill" is this lesson's own, "other" the other skill's; else an action's (keybinds.gd).
func key_text(key: String) -> String:
	if key == "skill" or key == "other":
		var mine := maxi(slot, 1)
		return Keybinds.key_name(["skill_1", "rmb"][mine - 1 if key == "skill" else 2 - mine])
	return Keybinds.key_name(key) if Keybinds.code_for(key) != "" else key


func _on_pressed(key: String, mark: Dictionary) -> void:
	if _caps.has(key):
		_caps[key]["mark"] = mark


func _process(delta: float) -> void:
	if stage != null and not stage.ready_to_play:
		return
	_age += delta
	if voice_on and voice != null and not _heard and (stage.t if stage != null else _age) >= VOICE_AFTER:
		_heard = true
		_said = 0.0
		_speaker.stream = voice
		_speaker.play()
		spoke.emit()
	if _said >= 0.0:
		_said += delta
		if _said > voice.get_length() + 0.3:
			_said = -1.0
	_level = move_toward(_level, HUSH_DB if _said >= 0.0 else 0.0, delta * 30.0)
	Stage.set_volume(_level)
	for i in _words.size():      # the sentence being read is lit; with no voice, all of them are
		var lit := 1.0
		if _said >= 0.0 and i < line_at.size():
			var from: float = line_at[i]
			var to: float = line_at[i + 1] if i + 1 < line_at.size() else INF
			lit = 1.0 if _said >= from and _said < to else 0.6
		_words[i].modulate.a = move_toward(_words[i].modulate.a, lit, delta * 4.0)
	for c in _caps.values():     # a key goes down, and gold, as the clip presses it
		var m: Dictionary = c["mark"]
		var is_down: bool = not m.is_empty() and m in stage.marks and m.get("down", true) and (m["held"] or stage.t < m["from"] + 0.3)
		var to := move_toward(c["down"], 1.0 if is_down else 0.0, delta * 12.0)
		if to != c["down"]:
			c["down"] = to
			(c["box"] as StyleBoxFlat).bg_color = Color(0.1, 0.07, 0.15, 0.9).lerp(Kit.GOLD, to)
			c["word"].add_theme_color_override("font_color", Kit.CREAM.lerp(Kit.BROWN, to))


# ---------------------------------------------------------------- drawn over the clip

# A key as it looks on the keyboard.
static func draw_key(on: CanvasItem, at: Vector2, text: String, h: float, down := 0.0, glow := Color.TRANSPARENT, sharp := 0.0) -> float:
	var f := TitleArt.ui_font()
	var px := maxi(1, int(h * 0.5))
	var w := maxf(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + h * 0.7, h)
	var side := StyleBoxFlat.new()
	side.set_corner_radius_all(int(h * 0.2))
	side.bg_color = Color(0.45, 0.42, 0.38)
	if glow.a > 0.0:
		side.shadow_color = glow
		side.shadow_size = int(h * 0.35)
	on.draw_style_box(side, Rect2(at, Vector2(w, h)))
	var top := StyleBoxFlat.new()
	top.set_corner_radius_all(int(h * 0.17))
	top.bg_color = Color(0.97, 0.95, 0.9).lerp(Color(1.0, 0.8, 0.32), down)
	var sink := h * 0.09 * down
	on.draw_style_box(top, Rect2(at + Vector2(h * 0.05, sink), Vector2(w - h * 0.1, h * 0.87)))
	var size := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	on.draw_string(f, at + Vector2((w - size.x) / 2.0, sink + h * 0.435 + px * 0.36), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0.14, 0.11, 0.1), 3, 0, 0, sharp)
	return w


# The stage's marks (tutorial_stage.gd), drawn over its picture.
class Overlay extends Control:
	const GOLD := Color(1.0, 0.83, 0.38)
	const RED := Color(1.0, 0.36, 0.28)
	const BARS := {"hatred": Color(1.0, 0.22, 0.13), "blessing": Color(1.0, 0.85, 0.35), "health": Color(0.4, 0.92, 0.4),
			"breath": Color(0.5, 0.85, 1.0)}
	var card: Node

	func _process(_delta: float) -> void:
		queue_redraw()

	# (letters are drawn as fine as the screen is, though `scale` makes this bigger)
	func _sharp() -> float:
		return get_viewport().get_oversampling() * scale.x if scale.x != 1.0 else 0.0

	# (stage metres -> this picture's own pixels)
	func _p(at: Vector3) -> Vector2:
		return card.stage.on_screen(at) * size / Vector2(card.view.size)

	# Where a mark sits: over its body's head (following it), or at its place.
	func spot(m: Dictionary, up := 0.0) -> Vector2:
		if m["who"] != null:
			return _p(m["who"].position + Vector3.UP * (card.stage.head_of(m["who"]) + up))
		return _p(m["at"] + Vector3.UP * up)

	func text_tag(at: Vector2, text: String, bg: Color, fg: Color, a := 1.0, px := 16) -> Rect2:
		var f := TitleArt.ui_font()
		var wide := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		var r := Rect2(at - Vector2(wide.x / 2.0 + 10.0, px + 12.0), Vector2(wide.x + 20.0, px + 12.0))
		r.position.x = clampf(r.position.x, 6.0, size.x - r.size.x - 6.0)
		r.position.y = maxf(r.position.y, 6.0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(bg, bg.a * a)
		sb.set_corner_radius_all(9)
		sb.border_color = Color(fg, 0.3 * a)   # (a dark red one is lost on Hell's hedge without it)
		sb.set_border_width_all(1)
		draw_style_box(sb, r)
		draw_string(f, r.position + Vector2(10.0, px + 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(fg, fg.a * a), 3, 0, 0, _sharp())
		return r

	func _draw() -> void:
		var stage: Node3D = card.stage
		if stage == null or not stage.ready_to_play:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.03, 0.05))   # (as dark as the loop's cut: it opens out of it)
			var turn := Time.get_ticks_msec() * 0.005
			draw_arc(size / 2.0, 17.0, turn, turn + TAU * 0.7, 32, Color(GOLD if card.team == "angel" else RED, 0.55), 4.0, true)
			return
		if stage.veil.a > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), stage.veil)
		var stacked := {}        # (a bar, a tag and a pop over the same head: one above the other)
		for kind in ["ring", "aim", "bar", "tag", "pop", "key"]:
			for m in stage.marks:
				if m["what"] != kind or stage.t < m["from"] or (m["who"] != null and not is_instance_valid(m["who"])):
					continue
				var age: float = stage.t - m["from"]
				var left: float = m["to"] - stage.t
				match kind:
					"ring":
						_ring(m, age, left)
					"aim":
						_aim(m, age, left)
					"bar":
						_bar(m, age, left)
						stacked[m["who"]] = float(stacked.get(m["who"], 0.0)) + 16.0
					"tag":
						_tag(m, age, left, stacked.get(m["who"], 0.0))
						if m["who"] != null:
							stacked[m["who"]] = float(stacked.get(m["who"], 0.0)) + 24.0   # (a pop starts above it)
					"pop":
						_pop(m, age, left, stacked.get(m["who"], 0.0))
					"key":
						_key(m, age, left)
		stage.draw_over(self)
		# how far along the clip is
		draw_rect(Rect2(0, size.y - 4, size.x, 4), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(0, size.y - 4, size.x * clampf(stage.t / stage.length, 0.0, 1.0), 4), Color(GOLD if card.team == "angel" else RED, 0.9))
		# a soft cut at the loop's end
		var dark := maxf(smoothstep(stage.length - 0.3, stage.length, stage.t), 1.0 - smoothstep(0.0, 0.25, stage.t))
		if dark > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.03, 0.05, dark))

	func _ring(m: Dictionary, age: float, left: float) -> void:
		var grow := 1.0 - pow(1.0 - clampf(age / 0.22, 0.0, 1.0), 3.0)
		var pts := PackedVector2Array()
		for i in 65:
			var ang := TAU * i / 64.0
			pts.append(_p(m["at"] + Vector3(cos(ang) * m["radius"] * grow, 0.03, sin(ang) * m["radius"] * grow)))
		var fade := smoothstep(0.0, 0.6, left)
		draw_polyline(pts, Color(0, 0, 0, 0.35 * fade), 6.0, true)
		draw_polyline(pts, Color(GOLD if card.team == "angel" else RED, fade), 3.5, true)

	func _aim(m: Dictionary, age: float, left: float) -> void:
		var at := spot(m, -0.6 if m["who"] != null else 0.0)
		var a := minf(smoothstep(0.0, 0.15, age), smoothstep(0.0, 0.2, left))
		for w in [[Color(0, 0, 0, 0.5 * a), 5.0], [Color(1, 1, 1, a), 2.5]]:
			draw_arc(at, 13.0, 0.0, TAU, 32, w[0], w[1], true)
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(at + d * 9.0, at + d * 18.0, w[0], w[1], true)

	func _bar(m: Dictionary, age: float, left: float) -> void:
		m["shown"] = lerpf(m["shown"], m["value"], 1.0 - exp(-14.0 * get_process_delta_time()))
		var a := minf(smoothstep(0.0, 0.2, age), smoothstep(0.0, 0.2, left))
		var r := Rect2(spot(m) - Vector2(38.0, 12.0), Vector2(76.0, 10.0))
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(5)
		sb.bg_color = Color(0.03, 0.02, 0.05, 0.78 * a)
		draw_style_box(sb, r)
		if m["shown"] > 0.01:
			sb.bg_color = Color(BARS[m["kind"]], a)
			sb.set_corner_radius_all(4)
			draw_style_box(sb, Rect2(r.position + Vector2(1.5, 1.5), Vector2((r.size.x - 3.0) * clampf(m["shown"], 0.0, 1.0), r.size.y - 3.0)))

	func _colors(style: String) -> Array:
		match style:
			"angel":
				return [Color(0.32, 0.22, 0.02, 0.85), Color(1.0, 0.92, 0.68)]
			"plain":
				return [Color(0.05, 0.04, 0.08, 0.8), Color(1, 1, 1)]
		return [Color(0.17, 0.015, 0.03, 0.9), Color(1, 0.84, 0.72)]   # (darker than the briar behind it)

	func _tag(m: Dictionary, age: float, left: float, up: float) -> void:
		var a := minf(smoothstep(0.05, 0.35, age), smoothstep(0.0, 0.25, left))
		var c := _colors(m["style"])
		var at := spot(m) - Vector2(0, 4.0 + up)
		text_tag(at, m["text"], c[0], c[1], a)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-6, -1), at + Vector2(6, -1), at + Vector2(0, 7)]), Color(c[0], c[0].a * a))

	func _pop(m: Dictionary, age: float, left: float, up: float) -> void:
		var f := TitleArt.ui_font()
		var px := int(30.0 * (1.0 + 0.5 * (1.0 - smoothstep(0.0, 0.16, age))))
		var a := smoothstep(0.0, 0.35, left)
		var wide := f.get_string_size(m["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var at := spot(m) - Vector2(wide / 2.0, 30.0 + up + 26.0 * smoothstep(0.0, 1.0, age))
		var c: Color = {"demon": Color(1.0, 0.42, 0.3), "angel": GOLD, "plain": Color.WHITE, "good": BARS["health"]}.get(m["style"], Color.WHITE)
		draw_string_outline(f, at, m["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, 9, Color(0.03, 0.02, 0.05, 0.85 * a), 3, 0, 0, _sharp())
		draw_string(f, at, m["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(c, a), 3, 0, 0, _sharp())

	# A key beside somebody's head. One that isn't "down" yet waits there.
	func _key(m: Dictionary, age: float, left: float) -> void:
		var h: float = 54.0 if m["key"] == "skill" else 40.0
		var down := 0.0
		if m.get("down", true):
			down = 1.0 if m["held"] else 1.0 - smoothstep(0.12, 0.3, age)
		var a := smoothstep(0.0, 0.15, left) * smoothstep(0.0, 0.08, age + 0.03)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var at := spot(m) + (Vector2(38.0, -h * 0.2) if m["who"] != null else Vector2(-h * 0.5, -h * 0.5))
		at = at.clamp(Vector2(8, 8), size - Vector2(h * 1.6, h + 12.0))
		card.draw_key(self, at, card.key_text(m["key"]), h, down, Color(GOLD, 0.65 * down * a), _sharp())
