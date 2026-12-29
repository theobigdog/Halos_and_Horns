# The map's name, and who made it, small in the upper left corner while you play (Dec 26: "I want folks to know the
# names of these things"). Under "Disguised as..." while that is there, and never as far as the clock: a longer name ends
# in "...". The maker is the player name saved in the map (Creative's "author", as on the map's vote card); the game's own
# maps have none. Everybody on the map reads the same, so it says nothing about anybody.
extends VBoxContainer

const OURS := "Halos & Horns"      # the "author" of the maps that come with the game
const TOP := 14.0
const UNDER := 46.0                # the top while there is a line above it
const LEFT := 16.0
const GAP := 24.0                  # px kept free before the clock
const WIDEST := 420.0

var _name := _line(17, 0.85)
var _by := _line(14, 0.7)


func _init() -> void:
	position = Vector2(LEFT, TOP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", -4)
	visible = false
	add_child(_name)
	add_child(_by)


static func _line(size: int, alpha: float) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.modulate.a = alpha
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# Who made it, as the map's file says ("" for the game's own maps, and for one that doesn't say).
static func maker(map: Dictionary) -> String:
	var by := str(map.get("author", "")).strip_edges()
	return "" if by == OURS else by


# ..."by Ada", and who saved it last if that was somebody else: "by Ada, saved by Bram". "" for the game's own.
static func credits(author: String, saved_by: String) -> String:
	var by := author.strip_edges()
	var last := saved_by.strip_edges()
	if by == OURS:
		return ""
	return ", ".join(PackedStringArray((["by " + by] if by != "" else []) + (["saved by " + last] if not last in ["", by] else [])))


func show_map(map: Dictionary) -> void:
	var by := maker(map)
	_name.text = str(map.get("name", ""))
	_by.text = "by " + by
	_by.visible = by != ""


# `line_above`: "Disguised as..." is there. `clock`: where the line in the middle of the top begins.
func place(line_above: bool, clock: float) -> void:
	var at := Vector2(LEFT, UNDER if line_above else TOP)
	if position != at:
		position = at
	var wide := clampf(clock - GAP - LEFT, 80.0, WIDEST)
	if size.x != wide:
		size.x = wide
