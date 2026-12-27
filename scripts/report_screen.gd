# The window of "Save a report" (report.gd): the whole text to read before anything is saved, one line for what went wrong,
# and Save, which writes it as one file and shows that file in its folder. It sends nothing, and says so.
#   ReportScreen.show_on(hud_layer, main, main.report)      # .closed when it has gone
# What is in the window when Save is pressed is what is in the file, letter for letter.
# In the same frame as Settings, and laid out as that is: for a screen DESIGN big, drawn as large as fits.
extends "res://scripts/settings_screen.gd"

const LEFT := NAV                # what it is, the line to type, the button
const PAPER := PAGE              # the text

var report: Object               # report.gd: make(), said(typed), save(text), show_file(path)
var typed: LineEdit
var paper: TextEdit
var save_button: Button
var saved := ""                  # where the file is, once there is one
var _told: Label
var _text := ""                  # the report ("": still being put together)
var _line := -1                  # the line in it for what was typed


static func show_on(on: Node, with: Object, from: Object) -> Control:
	var s := new()
	s.game = with
	s.report = from
	on.add_child(s)
	s._fetch()
	return s


func _fetch() -> void:
	await get_tree().process_frame   # (the window first: the text takes a moment)
	await get_tree().process_frame
	var text: String = await report.make()
	if not is_inside_tree():
		return
	_text = text
	_line = Array(text.split("\n")).find(report.NOTHING_SAID)
	_write()


func _build() -> void:   # (again whenever the window's size changes: what was typed stays)
	var had := typed.text if typed != null else ""
	var at := paper.scroll_vertical if paper != null else 0.0
	if _all != null:
		_all.queue_free()
		_all.visible = false
	_all = Control.new()
	_all.set_anchors_preset(Control.PRESET_FULL_RECT)
	_all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_all.theme = TitleArt.menu_theme()
	add_child(_all)
	_make_frame("Save a report")
	_glow.modulate = Color(COLORS[""]["on"].lightened(0.15), 0.5)
	var x := LEFT.position.x + 4.0
	var wide := LEFT.size.x - 8.0
	var y := LEFT.position.y + 60.0
	for part in [["Did the game crash, freeze or lag? This puts what helps to find out why into one file.", 16, TitleArt.IVORY, 86.0],
			["Nothing is sent. Give this file to whoever runs the game.", 18, GOLD, 72.0],
			["On the right is all that will be in it: this PC, your settings, how fast the game ran, and its logs. Names, room codes and addresses are taken out: you are Player 1.", 14, SOFT, 116.0]]:
		_put_lines(_word(part[0], part[1], part[2]), Rect2(x, y, wide, part[3]))
		y += part[3] + 8.0
	_put(_all, _word("What went wrong? (if you like)", 14, SOFT), Rect2(x, y, wide, 22))
	typed = LineEdit.new()
	typed.placeholder_text = "e.g. it froze when I fell"
	typed.max_length = 200
	typed.text = had
	typed.add_theme_font_size_override("font_size", _letters(16))
	typed.text_changed.connect(func(_t): _write_typed())
	typed.text_submitted.connect(func(_t): save())
	_put(_all, typed, Rect2(x, y + 24.0, wide, 42))
	y += 82.0
	save_button = _button("", 19, save, _box(Color(0.42, 0.17, 0.07), GOLD, 2.0), _box(Color(0.58, 0.25, 0.09), Color(1.0, 0.92, 0.62), 2.0), Color(1.0, 0.94, 0.78))
	_put(_all, save_button, Rect2(x, y, wide, 50))
	_told = _word("", 14, TitleArt.IVORY)
	_put_lines(_told, Rect2(x, y + 60.0, wide, LEFT.end.y - 58.0 - y - 60.0))
	_put(_all, _plain("Close", 18, close, GOLD), Rect2(LEFT.position.x, LEFT.end.y - 46.0, LEFT.size.x, 46))
	paper = TextEdit.new()
	paper.editable = false
	paper.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	paper.context_menu_enabled = false
	paper.add_theme_font_override("font", TitleArt.font(TitleArt.UI_FONT_LIGHT_PATH))
	paper.add_theme_font_size_override("font_size", _letters(14))
	for what in ["font_color", "font_readonly_color"]:
		paper.add_theme_color_override(what, Color(0.93, 0.89, 0.82))
	var sheet := _box(Color(0.025, 0.018, 0.03, 0.94), Color(1.0, 0.8, 0.45, 0.28), 1.0, 10.0)
	sheet.set_content_margin_all(12.0 * k)
	for what in ["normal", "read_only", "focus"]:
		paper.add_theme_stylebox_override(what, sheet)
	_put(_all, paper, PAPER)
	_write()
	if saved != "":
		_tell_saved()
	paper.scroll_vertical = at


# A label of several lines. How high it must be hangs on how wide it is: it gets its place first, its words after.
func _put_lines(l: Label, where: Rect2) -> void:
	var words := l.text
	l.text = ""
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_put(_all, l, where)
	l.text = words


func _show_page() -> void:   # (Settings' own: there are no pages here)
	pass


# Everything there is to say just now goes in its place.
func _write() -> void:
	if paper == null:
		return
	save_button.disabled = _text == ""
	save_button.text = "Show the file" if saved != "" else "Save the file"
	paper.text = _text if _text != "" else "One moment: reading the logs..."
	if _text != "":
		_write_typed(false)


func _write_typed(new := true) -> void:
	if _text == "" or _line < 0:
		return
	if paper.get_line(_line) != report.said(typed.text):
		paper.set_line(_line, report.said(typed.text))
	if new and saved != "":   # (more to say after all: another file)
		saved = ""
		_told.text = ""
		save_button.text = "Save the file"


func save() -> void:
	if _text == "":
		return
	if saved != "":
		report.show_file(saved)
		return
	saved = report.save(paper.text)
	if saved == "":
		_told.text = "The file couldn't be written, not on the desktop and not in your documents either."
		_told.add_theme_color_override("font_color", WARN)
		return
	_tell_saved()
	report.show_file(saved)


func _tell_saved() -> void:
	_told.add_theme_color_override("font_color", TitleArt.IVORY)
	_told.text = "Saved in the folder \"%s\":\n%s\nNothing was sent." % [saved.get_base_dir().get_file(), saved.get_file()]
	save_button.text = "Show the file"


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if not event.echo:
			close()
