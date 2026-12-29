# The right side of House Rules and of the map rotation (Dec 28): the saved ones by name, which one is in use, and whether what is in use
# has been saved: Save, Save as, Rename, Delete, Undo. What they hold: the two shelves of host_sets.gd.
extends RefCounted

const Kit = preload("res://scripts/menu_kit.gd")
const HostSets = preload("res://scripts/host_sets.gd")

var m                    # menu_frame.gd
var of                   # the shelf
var says := {}           # "title", "save" (its button), "window" (its window's title), "first" (a name to start with)
var _shown := ""         # the one that was chosen when the list was made last
var _undo := Callable()  # what takes the last click back, until something else is changed
var _sign: Label
var _save: Button
var _back: Button


func _init(frame, shelf, words: Dictionary) -> void:
	m = frame
	of = shelf
	says = words


# A button of a list: its words at the left, horns when it is the one. `count`: a label at its right end.
static func tab(words: String, act: Callable, on := false, size := 26.0, count: Label = null) -> Button:
	var b: Button = Kit.btn(words, act, "mix", on)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", Kit.f(size))
	if count != null:
		count.name = "Count"
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		count.offset_right = -Kit.r(18)
		b.add_child(count)
	return b


# The columns of such a page in their place. (Writing that wraps wants to be very high until it knows its width: the page would stay so.)
static func place(frame, ui: Control, row: Control, top: float, bottom: float) -> void:
	frame.body(ui, row, top, bottom)
	var room := Vector2(row.size.x, Kit.r(frame.high() - top - bottom))
	row.minimum_size_changed.connect(func(): row.size = room)
	row.size = room


func make(box: VBoxContainer) -> void:
	box.add_child(Kit.carved(says["title"], 40.0, Kit.GOLD))
	var list := Kit.col(20)
	var its: Button
	for n: String in of.names():
		var b := tab(n, pick.bind(n), n == of.chosen)
		b.name = "Saved_" + n.validate_node_name()
		b.clip_text = true   # (a name may be longer than its place)
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.tooltip_text = n
		list.add_child(b)
		if n == of.chosen:
			its = b
	var s := Kit.scroll(list, "saved", 20.0)
	s.custom_minimum_size.y = Kit.r(118)
	var another: bool = _shown != of.chosen   # (then the list goes to it, wherever it was)
	_shown = of.chosen
	s.get_v_scroll_bar().changed.connect(func():
		if another or s.scroll_vertical == 0:
			s.ensure_control_visible.call_deferred(its), CONNECT_ONE_SHOT)
	box.add_child(Kit.tall(s))
	var mine: bool = of.chosen != of.standard
	var line := Kit.row(12)
	_sign = Kit.label("", 26.0, Kit.DIM, true, true)
	_sign.name = "Saved"
	_sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(Kit.fill(_sign))
	_back = Kit.btn("Undo", take_back)
	line.add_child(_back)
	line.custom_minimum_size.y = _back.get_combined_minimum_size().y   # (the same with Undo and without)
	box.add_child(line)
	line = Kit.row(12)
	_save = Kit.btn("Save", save, "hv")
	_save.visible = mine
	line.add_child(_save)
	line.add_child(Kit.btn("Save as..." if mine else says["save"], save_as, "hv"))
	box.add_child(line)
	if mine:
		line = Kit.row(12)
		line.add_child(Kit.btn("Rename", rename))
		line.add_child(Kit.btn("Delete", delete, "hl"))
		box.add_child(line)
	show()


# What is in use may be another now.
func show() -> void:
	if not is_instance_valid(_sign):
		return
	var open: bool = of.unsaved()
	_sign.text = "Changed, not saved" if open else "Nothing changed" if of.chosen == of.standard else "All saved"
	_sign.add_theme_color_override("font_color", Kit.HOT if open else Kit.DIM)
	_save.disabled = not open
	_back.visible = _undo.is_valid()


# Something else was changed since: only what comes next can be taken back (`how`), or nothing.
func fresh(how := Callable()) -> void:
	_undo = how


func take_back() -> void:
	if _undo.is_valid():
		_undo.call()
		_undo = Callable()
		m.say("Everything is as it was.")
		m.redraw()


func _done(words := "") -> void:
	_undo = of.undo
	if words != "":
		m.say(words)
	m.redraw()


# ---------------------------------------------------------------- the buttons

func pick(n: String) -> void:
	if not of.unsaved():
		if n != of.chosen:
			choose(n)
		return
	m.ask("Not Saved Yet", "What you changed isn't saved. \"%s\" takes its place." % n if n != of.chosen else "Back to \"%s\" as it was saved?" % n,
			[["Go back"], ["Save it first", save.bind(choose.bind(n))], ["Throw it away", choose.bind(n), "hl"]] if n != of.chosen else [["Go back"], ["Throw the changes away", choose.bind(n), "hl"]])


func choose(n: String) -> void:
	if of.choose(n):
		_done()


# Under the name it has. (Standard always stays as it is: then it needs one.)
func save(then := Callable()) -> void:
	if of.chosen == of.standard:
		save_as(then)
		return
	_saved(of.save(of.chosen), then)


func save_as(then := Callable()) -> void:
	var first: String = says["first"]
	var n := 2
	while of.has(first):
		first = "%s %d" % [says["first"], n]
		n += 1
	_name(says["window"], first, "Save", func(called: String):
		var there: bool = of.has(called) and called.strip_edges().to_lower() != of.standard.to_lower()
		if there:
			m.ask("Write Over It?", "There is a \"%s\" already." % called.strip_edges(), [["Go back"], ["Write over it", _name_ok.bind(func(): return of.save(called), then), "hl"]])
		else:
			_name_ok(func(): return of.save(called), then))


func rename() -> void:
	_name("Rename It", of.chosen, "Rename", func(called: String): _name_ok(func(): return of.rename(of.chosen, called), Callable(), "It is called \"%s\" now."))


func delete() -> void:
	var n: String = of.chosen
	m.ask("Delete It?", "\"%s\" goes, and you are back to \"%s\"." % [n, of.standard], [["Keep it"], ["Delete", func():
		if of.delete(n):
			_done("\"%s\" is gone." % n), "hl"]])


func _saved(no: String, then: Callable, told := "Saved as \"%s\".") -> void:
	if no != "":
		m.say(no)
		return
	_done(told % of.chosen)
	if then.is_valid():
		then.call()


# A window that asks for a name. `act` gets it.
func _name(title: String, first: String, ok: String, act: Callable) -> void:
	var typed := [first]
	m.window(title, func(box: VBoxContainer):
		var f := Kit.field(typed[0], "A name", func(_t): act.call(typed[0]), func(t): typed[0] = t, 34.0)
		f.name = "SavedName"
		f.max_length = HostSets.LONG
		box.add_child(f)
		var line := Kit.row(34)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		for b in [["Go back", m.shut, "mix"], [ok, func(): act.call(typed[0]), "go"]]:
			var x := Kit.btn(b[0], b[1], b[2])
			x.custom_minimum_size = Vector2(Kit.r(200), Kit.r(62))
			line.add_child(x)
		box.add_child(line)
		f.ready.connect(func():
			f.grab_focus()
			f.select_all()))


# The name does (then its window goes), or the player is told why not.
func _name_ok(act: Callable, then: Callable, told := "Saved as \"%s\".") -> void:
	var no: String = act.call()
	if no == "":
		m.shut()
	_saved(no, then, told)
