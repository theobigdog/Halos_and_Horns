# The warning about flashing light (Dec 30): its words, and how the loading screen shows them. The window at the first start is main.gd's
# (_warn_of_flashes). What it names has to be in the game: Blinding Powder (blind_powder.gd), explosions (demon_blast.gd), neon (neon_signs.gd).
# (Read by boot.gd before the loading screen is up: only what is quick to read may be preloaded here.)
extends Control

const TitleArt = preload("res://scripts/title_art.gd")

const HEAD := "Flashing Light"
const WHAT := "Explosions flash, Blinding Powder turns the whole screen white, and neon signs flicker."
const CARE := "If flashing light can make you ill, ask a doctor before you play, and stop at once if you feel unwell."

var _lines: Array[Label] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for words in [HEAD, WHAT, CARE]:
		var l := Label.new()
		l.text = words
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_override("font", TitleArt.logo_font() if words == HEAD else TitleArt.font(TitleArt.UI_FONT_PATH))
		l.add_theme_color_override("font_color", TitleArt.GOLD if words == HEAD else Color(1.0, 0.95, 0.87))
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.03, 0.85))
		add_child(l)
		_lines.append(l)
	resized.connect(_place)
	_place()


# Three lines over the bar, as wide as they need; smaller letters where the window is too narrow for them.
func _place() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	for i in 3:
		var l := _lines[i]
		var px := int(maxf(14.0, size.y * [0.04, 0.0235, 0.0235][i]))
		var wide := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		px = maxi(8, floori(px * minf(1.0, size.x * 0.94 / wide)))
		l.add_theme_font_size_override("font_size", px)
		l.add_theme_constant_override("outline_size", maxi(4, px / 3))
		l.position = Vector2(0.0, size.y * [0.785, 0.838, 0.872][i])
		l.size = Vector2(size.x, px * 1.3)
