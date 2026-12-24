# One card of the Tutorial (Dec 23-24): the clip, playing live in a world of its own, then the icon and name, one or two
# sentences, and the key to press. A voice may read the sentences: the one being read is lit, so the words on the card are
# the caption, and the button turns the voice off.
#   var card := TutorialCard.new("leap"); card.looks = {"angel": outfit, "demon": outfit}; add_child(card)
# Drawn only while it can be seen.
extends PanelContainer

const Clips = preload("res://scripts/tutorial_clips.gd")
const Skills = preload("res://scripts/skills.gd")
const SkillPictures = preload("res://scripts/skill_pictures.gd")
const Keybinds = preload("res://scripts/keybinds.gd")
const TitleArt = preload("res://scripts/title_art.gd")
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
var slot := 1                            # the key this skill is on (1 or 2)
var stage: Node3D
var view: SubViewport
var voice_on := true
var voice: AudioStream                   # its recording (null: none yet)
var line_at: Array = []                  # when each sentence starts in it (seconds)
var _over: Overlay
var _words: Array = []                   # a Label a sentence
var _speaker: AudioStreamPlayer
var _cap: KeyCap                         # the card's own key: it goes down when the clip's does
var _voice_button: Button
var _said := -1.0                        # seconds since the voice started, else -1
var _heard := false                      # read once: it doesn't start over with every loop


func _init(skill := "leap") -> void:
	id = skill
	team = Clips.team(id)


func _color() -> Color:
	return Color(1.0, 0.82, 0.4) if team == "angel" else Color(1.0, 0.36, 0.14)


func _ready() -> void:
	theme = TitleArt.menu_theme()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.075, 0.13, 0.98) if team == "angel" else Color(0.1, 0.045, 0.05, 0.98)
	sb.border_color = Color(_color(), 0.6)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(16)
	add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	box.add_child(_make_clip())
	box.add_child(_make_heading())
	for l in Clips.lines(id):
		var w := Label.new()
		w.text = l
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w.custom_minimum_size.x = CLIP.x
		w.add_theme_font_size_override("font_size", 22)
		w.add_theme_constant_override("line_spacing", 3)
		box.add_child(w)
		_words.append(w)
	box.add_child(HSeparator.new())
	box.add_child(_make_foot())
	_speaker = AudioStreamPlayer.new()
	_speaker.bus = Sfx.BUS
	add_child(_speaker)


func _exit_tree() -> void:
	var idx := AudioServer.get_bus_index(Stage.BUS)
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, 0.0)


# The live clip, with the keys, the height mark and the rest drawn over it at the screen's own sharpness.
func _make_clip() -> Control:
	var frame := Control.new()
	frame.custom_minimum_size = CLIP
	frame.clip_contents = true
	view = SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(CLIP * maxf(get_viewport().get_screen_transform().get_scale().x, 1.0))
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(Graphics.quality, 0, 2)]
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	view.positional_shadow_atlas_size = 0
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
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_child(pic)
	_over = Overlay.new()
	_over.card = self
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_child(_over)
	return frame


func _make_heading() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var icon := TextureRect.new()
	icon.texture = Clips.picture(self, id)
	icon.custom_minimum_size = Vector2(62, 62)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var title := Label.new()
	title.text = Clips.label(id)
	title.add_theme_font_override("font", TitleArt.logo_font())
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", _color())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	return row


# The key, when it works, and the two buttons.
func _make_foot() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	if Clips.is_skill(id):
		_cap = KeyCap.new()
		_cap.text = key_text("skill")
		_cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(_cap)
	var when := Label.new()
	when.text = Clips.when(id)
	when.add_theme_font_size_override("font_size", 17)
	when.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	when.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(when)
	_voice_button = Button.new()
	_voice_button.custom_minimum_size = Vector2(124, 44)
	_voice_button.pressed.connect(func():
		voice_on = not voice_on
		_heard = false
		_said = -1.0
		_speaker.stop()
		_show_voice())
	row.add_child(_voice_button)
	var again := Button.new()
	again.text = "Again"
	again.custom_minimum_size = Vector2(90, 44)
	again.pressed.connect(func():
		_heard = false
		_said = -1.0
		_speaker.stop()
		stage.restart())
	row.add_child(again)
	_show_voice()
	return row


func _show_voice() -> void:
	_voice_button.text = "Voice: on" if voice_on else "Voice: off"


# What stands on a key of the clip's: "skill" is this card's own, "other" the other skill's; else an action's (keybinds.gd).
func key_text(key: String) -> String:
	if key == "skill" or key == "other":
		return Keybinds.key_name(["skill_1", "rmb"][slot - 1 if key == "skill" else 2 - slot])
	return Keybinds.key_name(key) if Keybinds.code_for(key) != "" else key


func _on_pressed(key: String, mark: Dictionary) -> void:
	if key == "skill" and _cap != null:
		_cap.mark = mark


func _process(delta: float) -> void:
	if not stage.ready_to_play:
		return
	if voice_on and voice != null and not _heard and stage.t >= VOICE_AFTER:
		_heard = true
		_said = 0.0
		_speaker.stream = voice
		_speaker.play()
		spoke.emit()
	if _said >= 0.0:
		_said += delta
		if _said > voice.get_length() + 0.3:
			_said = -1.0
	var bus := AudioServer.get_bus_index(Stage.BUS)
	if bus != -1:
		AudioServer.set_bus_volume_db(bus, move_toward(AudioServer.get_bus_volume_db(bus), HUSH_DB if _said >= 0.0 else 0.0, delta * 30.0))
	for i in _words.size():      # the sentence being read is lit; with no voice, all of them are
		var lit := 1.0
		if _said >= 0.0 and i < line_at.size():
			var from: float = line_at[i]
			var to: float = line_at[i + 1] if i + 1 < line_at.size() else INF
			lit = 1.0 if _said >= from and _said < to else 0.5
		_words[i].modulate.a = move_toward(_words[i].modulate.a, lit, delta * 4.0)


# ---------------------------------------------------------------- drawn over the clip

# A key as it looks on the keyboard.
static func draw_key(on: CanvasItem, at: Vector2, text: String, h: float, down := 0.0, glow := Color.TRANSPARENT) -> float:
	var f := TitleArt.ui_font()
	var px := int(h * 0.5)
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
	on.draw_string(f, at + Vector2((w - size.x) / 2.0, sink + h * 0.435 + px * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0.14, 0.11, 0.1))
	return w


class KeyCap extends Control:
	var text := "Q"
	var mark := {}               # the clip's press it goes down with
	var _down := 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(maxf(TitleArt.ui_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 35.0, 50.0), 50.0)

	func _process(delta: float) -> void:
		var stage: Node3D = find_parent_stage()
		var is_down: bool = not mark.is_empty() and mark in stage.marks and mark.get("down", true) and (mark["held"] or stage.t < mark["from"] + 0.3)
		var was := _down
		_down = move_toward(_down, 1.0 if is_down else 0.0, delta * 12.0)
		if _down != was:
			queue_redraw()

	func find_parent_stage() -> Node3D:
		var n := get_parent()
		while n != null and not "stage" in n:
			n = n.get_parent()
		return n.stage

	func _draw() -> void:
		load("res://scripts/tutorial_card.gd").draw_key(self, Vector2.ZERO, text, 50.0, _down)


# The stage's marks (tutorial_stage.gd), drawn over its picture.
class Overlay extends Control:
	const GOLD := Color(1.0, 0.83, 0.38)
	const RED := Color(1.0, 0.36, 0.28)
	const BARS := {"hatred": Color(1.0, 0.22, 0.13), "blessing": Color(1.0, 0.85, 0.35), "health": Color(0.4, 0.92, 0.4),
			"breath": Color(0.5, 0.85, 1.0)}
	var card: Control

	func _process(_delta: float) -> void:
		queue_redraw()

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
		draw_style_box(sb, r)
		draw_string(f, r.position + Vector2(10.0, px + 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(fg, fg.a * a))
		return r

	func _draw() -> void:
		var stage: Node3D = card.stage
		if stage == null or not stage.ready_to_play:
			return
		if stage.veil.a > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), stage.veil)
		var stacked := {}        # (a bar and a tag over the same head: the tag above the bar)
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
		return [Color(0.4, 0.04, 0.04, 0.85), Color(1, 0.86, 0.75)]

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
		draw_string_outline(f, at, m["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, 9, Color(0.03, 0.02, 0.05, 0.85 * a))
		draw_string(f, at, m["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(c, a))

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
		card.draw_key(self, at, card.key_text(m["key"]), h, down, Color(GOLD, 0.65 * down * a))
