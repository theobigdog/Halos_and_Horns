# "Save a report" in the menus' frame (report.gd puts it together): at the left what it is, a line for what went wrong and Save, at the
# right the whole text, to read before anything is saved. Save writes it as one file and shows that file in its folder. It sends
# nothing, and says so. Opened by main.open_report() from Settings > Help & version, a paused round, and the main menu's line after a
# game that ended by itself.
# What is on the page when Save is pressed is what is in the file, letter for letter.
extends RefCounted

const Kit = preload("res://scripts/menu_kit.gd")
const TitleArt = preload("res://scripts/title_art.gd")

const LEFT := 560.0

var m           # menu_frame.gd
var main
var report: Object               # report.gd: make(), said(typed), save(text), show_file(path)
var typed: LineEdit
var paper: TextEdit
var save_button: Button
var saved := ""                  # where the file is, once there is one
var _words := ""                 # what was typed
var _told: Label
var _bad := false                # it couldn't be written
var _text := ""                  # the report ("": still being put together)
var _line := -1                  # the line in it for what was typed
var _up := false
var _turn := 0


func setup(frame) -> void:
	m = frame
	main = frame.main
	m.pages["report"] = {"title": "Save a Report", "crumb": "Report", "bg": [-14, 4, 1.9, 0.8, 0.75], "lit": "R", "make": _make}
	m.changed.connect(func(): _up = m.has_page("report"))


func _begin() -> void:
	_up = true
	report = main.report
	saved = ""
	_words = ""
	_bad = false
	_text = ""
	_line = -1
	paper = null
	_turn += 1
	report.tell(_arrived.bind(_turn))


func _arrived(text: String, turn: int) -> void:
	if turn != _turn:   # (closed, and opened again meanwhile)
		return
	_text = text
	_line = Array(text.split("\n")).find(report.NOTHING_SAID)
	if m.at("report"):
		_write()


func _make(ui: Control, _arg) -> void:   # (again whenever the window's or the writing's size changes)
	var at := 0.0
	if not _up:
		_begin()
	elif paper != null and is_instance_valid(paper):
		at = paper.get_meta("down", paper.scroll_vertical)
	var both := Kit.row(28)
	var left := Kit.col(20)
	left.custom_minimum_size.x = Kit.r(LEFT)
	var says := Kit.col(20)
	says.add_child(Kit.label("Did the game crash, freeze or lag? This puts what helps to find out why into one file.", 28.0, Kit.CREAM, true))
	says.add_child(Kit.label("Nothing is sent. Give this file to whoever runs the game.", 28.0, Kit.GOLD, true, true))
	says.add_child(Kit.label("On the right is all that will be in it: this PC, your settings, how fast the game ran, and its logs. Names, room codes and addresses are taken out: you are Player 1.",
			24.0, Kit.DIM, true))
	var top := Kit.scroll(says, "report_says", 4.0)
	top.get_child(0).add_theme_constant_override("margin_left", 0)   # (in line with what is below it)
	left.add_child(Kit.tall(top))
	left.add_child(Kit.label("What went wrong? (if you like)", 26.0, Kit.CREAM, true, true))
	typed = Kit.field(_words, "e.g. it froze when I fell", func(_t): save(), func(t):
		_words = t
		_write_typed(), 26.0)
	typed.name = "WhatWentWrong"
	typed.max_length = 200
	left.add_child(typed)
	save_button = Kit.big("Save the file", "", save, "go", 44.0, true)
	save_button.name = "Save"
	save_button.custom_minimum_size.y = Kit.r(84)
	left.add_child(save_button)
	_told = Kit.label("", 24.0, Kit.CREAM, true)
	left.add_child(_told)
	both.add_child(left)
	paper = TextEdit.new()
	paper.editable = false
	paper.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	paper.context_menu_enabled = false
	paper.add_theme_font_override("font", TitleArt.font(TitleArt.UI_FONT_LIGHT_PATH))
	paper.add_theme_font_size_override("font_size", Kit.f(23))
	for what in ["font_color", "font_readonly_color"]:
		paper.add_theme_color_override(what, Color(0.93, 0.89, 0.82))
	for what in ["normal", "read_only", "focus"]:
		paper.add_theme_stylebox_override(what, StyleBoxEmpty.new())
	both.add_child(Kit.fill(Kit.panel(paper, "panel", Vector2(28, 22))))
	# (held by a frame of a set size: writing that wraps asks for far too much height till it has its width, and what grew so stays so)
	var held := Control.new()
	held.mouse_filter = Control.MOUSE_FILTER_IGNORE
	held.add_child(both)
	both.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.body(ui, held, 200.0, 84.0)
	_write()
	if at > 0.0:
		_back_down(paper, at)


# As far down as one was. (There is nothing to scroll till it has its size, and that comes in steps.)
func _back_down(p: TextEdit, at: float) -> void:
	p.set_meta("down", at)
	var go := func():
		if is_instance_valid(p) and p.has_meta("down"):
			p.scroll_vertical = at
	p.resized.connect(go, CONNECT_DEFERRED)
	await main.get_tree().process_frame
	go.call()
	if is_instance_valid(p):
		p.remove_meta("down")


# Everything there is to say just now goes in its place.
func _write() -> void:
	if paper == null or not is_instance_valid(paper):
		return
	paper.text = _text if _text != "" else "One moment: reading the logs..."
	if _text != "":
		_write_typed(false)
	_tell()


func _write_typed(new := true) -> void:
	if _text == "" or _line < 0:
		return
	if paper.get_line(_line) != report.said(_words):
		paper.set_line(_line, report.said(_words))
	if new and saved != "":   # (more to say after all: another file)
		saved = ""
		_tell()


func save() -> void:
	if _text == "":
		return
	if saved == "":
		saved = report.save(paper.text)
		_bad = saved == ""
		_tell()
	if saved != "":
		report.show_file(saved)


func _tell() -> void:
	save_button.disabled = _text == ""
	(save_button.get_meta("words") as Label).text = "Show the file" if saved != "" else "Save the file"
	_told.add_theme_color_override("font_color", Kit.HOT if _bad else Kit.CREAM)
	_told.text = "The file couldn't be written, not on the desktop and not in your documents either." if _bad else "" if saved == "" \
			else "Saved in the folder \"%s\":\n%s\nNothing was sent." % [saved.get_base_dir().get_file(), saved.get_file()]
	_told.visible = _told.text != ""
