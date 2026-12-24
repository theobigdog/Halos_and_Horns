# One skill of the Tutorial, finished (the sample, Dec 23; nothing opens it yet): the clip, playing live in a world of its
# own, then the skill's icon and name, one or two sentences, and the key to press. A voice may read the sentences: the
# one being read is lit, so the words on the card are the caption, and the button turns the voice off.
#   var card := TutorialCard.new("leap"); add_child(card)
# Drawn only while it can be seen: a hidden card's clip stands still and costs nothing.
extends PanelContainer

const Clips = preload("res://scripts/tutorial_clips.gd")
const Skills = preload("res://scripts/skills.gd")
const SkillPictures = preload("res://scripts/skill_pictures.gd")
const Keybinds = preload("res://scripts/keybinds.gd")
const TitleArt = preload("res://scripts/title_art.gd")
const Sfx = preload("res://scripts/sfx.gd")
const StompSounds = preload("res://scripts/stomp_sounds.gd")
const Graphics = preload("res://scripts/graphics.gd")

const CLIP := Vector2(736, 414)          # 16:9
const VOICE_AFTER := 0.5                 # seconds into the clip before the voice starts

signal sounded(what: String)             # a sound the clip made (the preview tool mixes them itself)

var id := ""
var team := "angel"
var stage: Node3D
var view: SubViewport
var voice_on := true
var voice: AudioStream                   # its recording (null: none yet)
var line_at: Array = []                  # when each sentence starts in it (seconds)
var _over: Overlay
var _words: Array = []                   # a Label a sentence
var _speaker: AudioStreamPlayer
var _noise: AudioStreamPlayer
var _voice_button: Button
var _said := -1.0                        # seconds since the voice started, else -1
var _heard := false                      # read once: it doesn't start over with every loop


func _init(skill := "leap") -> void:
	id = skill
	team = Skills.SKILLS[id]["team"]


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
	_noise = AudioStreamPlayer.new()
	_noise.bus = Sfx.BUS
	_noise.max_polyphony = 3
	add_child(_noise)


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
	add_child(view)
	stage = Clips.stage(id)
	stage.team = team
	stage.cue.connect(_on_cue)
	stage.looped.connect(_on_loop)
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
	icon.texture = SkillPictures.of(self, id)
	icon.custom_minimum_size = Vector2(62, 62)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var title := Label.new()
	title.text = Skills.label(id)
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
	var cap := KeyCap.new()
	cap.text = key_name()
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cap)
	var when := Label.new()
	when.text = "%s\nready again after %d s" % [Clips.CLIPS[id]["when"], roundi(Skills.cooldown(id))]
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
		stage.restart()
		_over.clear())
	row.add_child(again)
	_show_voice()
	return row


func _show_voice() -> void:
	_voice_button.text = "Voice: on" if voice_on else "Voice: off"


# The key this skill is on: the slot it sits in, else the first one's.
func key_name() -> String:
	return Keybinds.key_name("skill_1")


func jump_key() -> String:
	return Keybinds.key_name("jump")


func _on_cue(what: String, _at: float) -> void:
	if what.begins_with("sound:"):
		sounded.emit(what.trim_prefix("sound:"))
		_noise.stream = StompSounds.landing(0.35 if what == "sound:boom" else 0.0)
		_noise.volume_db = -4.0 if what == "sound:boom" else -14.0
		_noise.play()
	else:
		_over.show_cue(what)


func _on_loop() -> void:
	_over.clear()


func _process(delta: float) -> void:
	if not stage.ready_to_play:
		return
	if voice_on and voice != null and not _heard and stage.t >= VOICE_AFTER:
		_heard = true
		_said = 0.0
		_speaker.stream = voice
		_speaker.play()
		sounded.emit("voice")
	if _said >= 0.0:
		_said += delta
		if _said > voice.get_length() + 0.3:
			_said = -1.0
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

	func _ready() -> void:
		custom_minimum_size = Vector2(maxf(TitleArt.ui_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 35.0, 50.0), 50.0)

	func _draw() -> void:
		load("res://scripts/tutorial_card.gd").draw_key(self, Vector2.ZERO, text, 50.0)


class Overlay extends Control:
	const GOLD := Color(1.0, 0.83, 0.38)
	const RED := Color(1.0, 0.36, 0.28)
	var card: Control
	var _at := {}                # cue -> when it came (this node's own seconds)
	var _reach := 0.0
	var _dmg := ""
	var _ring_at := Vector3.ZERO
	var _t := 0.0
	var _press := ""             # the key shown by the angel's head: "jump" or "skill"

	func clear() -> void:
		_at.clear()
		_press = ""
		queue_redraw()

	func show_cue(what: String) -> void:
		if what.begins_with("boom:"):
			_reach = float(what.get_slice(":", 1))
			_ring_at = Vector3(card.stage.angel.position.x, 0.03, card.stage.angel.position.z)
			_at["boom"] = _t
		elif what.begins_with("hurt:"):
			_dmg = what.get_slice(":", 1)
			_at["hurt"] = _t
		else:
			_at[what] = _t
			if what.begins_with("press:"):
				_press = what.get_slice(":", 1)

	func _since(what: String) -> float:
		return _t - float(_at[what]) if _at.has(what) else INF

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	# (stage metres -> this picture's own pixels)
	func _p(at: Vector3) -> Vector2:
		return card.stage.on_screen(at) * size / Vector2(card.view.size)

	func _tag(at: Vector2, text: String, bg: Color, fg: Color, a: float, px := 17) -> void:
		var f := TitleArt.ui_font()
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		var r := Rect2(at - Vector2(w.x / 2.0 + 10.0, px + 12.0), Vector2(w.x + 20.0, px + 12.0))
		r.position.x = clampf(r.position.x, 6.0, size.x - r.size.x - 6.0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(bg, bg.a * a)
		sb.set_corner_radius_all(9)
		draw_style_box(sb, r)
		draw_string(f, r.position + Vector2(10.0, px + 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(fg, a))

	func _draw() -> void:
		var stage: Node3D = card.stage
		if stage == null or not stage.ready_to_play:
			return
		var f := TitleArt.ui_font()
		var head: Vector3 = stage.angel.position + Vector3.UP * 2.15
		# the height it takes
		var mark: float = Skills.stomp_min_drop()
		if _at.has("press:jump") and not _at.has("boom"):
			var c := GOLD if stage.peak >= mark else Color(1, 1, 1)
			var x: float = stage.angel.position.x
			var a := _p(Vector3(x - 1.15, mark, stage.angel.position.z))
			var b := _p(Vector3(x + 1.15, mark, stage.angel.position.z))
			draw_dashed_line(a + Vector2(0, 1), b + Vector2(0, 1), Color(0, 0, 0, 0.45), 4.0, 9.0)
			draw_dashed_line(a, b, Color(c, 0.95), 2.5, 9.0)
			_tag(a + Vector2(-26, 14), "%d m" % roundi(mark), Color(0.05, 0.04, 0.08, 0.7), c, 1.0, 15)
		# the reach on the ground
		var ring := _since("boom")
		if ring < 1.9:
			var grow := 1.0 - pow(1.0 - clampf(ring / 0.22, 0.0, 1.0), 3.0)
			var pts := PackedVector2Array()
			for i in 65:
				var ang := TAU * i / 64.0
				pts.append(_p(_ring_at + Vector3(cos(ang), 0.0, sin(ang)) * _reach * grow))
			var fade := 1.0 - smoothstep(1.2, 1.9, ring)
			draw_polyline(pts, Color(0, 0, 0, 0.35 * fade), 6.0, true)
			draw_polyline(pts, Color(GOLD, fade), 3.5, true)
		# which barrel is the demon (nobody sees this in a round), and what the stomp did to it
		if _at.has("hidden") and not _at.has("found"):
			var b = stage._barrel    # (no type: at a restart it can be gone already)
			if is_instance_valid(b):
				var over := _p(b.position + Vector3.UP * 1.25)
				if _at.has("hurt"):
					_tag(over + Vector2(0, -8), "-%s health, stunned" % _dmg, Color(0.55, 0.05, 0.03, 0.9), Color(1, 0.95, 0.85), 1.0, 18)
				else:
					var a := smoothstep(0.35, 0.7, _since("hidden"))
					_tag(over, "a demon", Color(0.4, 0.04, 0.04, 0.85), Color(1, 0.86, 0.75), a, 15)
					draw_colored_polygon(PackedVector2Array([over + Vector2(-6, -1), over + Vector2(6, -1), over + Vector2(0, 7)]), Color(0.4, 0.04, 0.04, 0.85 * a))
		if _since("low") < 1.25:
			var a := 1.0 - smoothstep(0.95, 1.25, _since("low"))
			_tag(_p(head) + Vector2(0, -6), "Too low: nothing happens", Color(0.05, 0.04, 0.08, 0.82), RED.lightened(0.35), a, 18)
		# the key being pressed, by the angel's head at that moment
		if _press != "":
			var since := _since("press:" + _press)
			var hold := 0.5 if _press == "jump" else 0.75
			if since < hold and _since("low") > since and not _at.has("boom"):
				var text: String = card.jump_key() if _press == "jump" else card.key_name()
				var h := 40.0 if _press == "jump" else 54.0
				var down := 1.0 - smoothstep(0.12, 0.3, since)
				var at := _p(head) + Vector2(38.0, -h * 0.2)
				card.draw_key(self, at, text, h, down, Color(GOLD, 0.65 * (1.0 - since / hold)))
		# "wait for it": the skill key, not pressed yet, near the top the second time
		if stage.t > stage.JUMP + 0.45 and stage.t < stage.PRESS and stage._up:
			card.draw_key(self, _p(head) + Vector2(38.0, -10.8), card.key_name(), 54.0, 0.0)
		# how far along the clip is
		draw_rect(Rect2(0, size.y - 4, size.x, 4), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(0, size.y - 4, size.x * clampf(stage.t / stage.length, 0.0, 1.0), 4), Color(GOLD if card.team == "angel" else RED, 0.9))
		# a soft cut at the loop's end
		var dark := maxf(smoothstep(stage.length - 0.3, stage.length, stage.t), 1.0 - smoothstep(0.0, 0.25, stage.t))
		if dark > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.03, 0.05, dark))
