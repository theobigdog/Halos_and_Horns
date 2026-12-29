# Maps (Dec 28). "rot": the maps in the host's rotation, what the vote and the surprise are dealt from (map_vote.gd), land by land, with the
# rotations saved by name and how the next map is chosen. "next": the one to play now, or a surprise. The maps are the game's own and,
# in the harbor, everybody's from the player's maps folder and the shared one.
extends RefCounted

const Kit = preload("res://scripts/menu_kit.gd")
const Saved = preload("res://scripts/menu_shelf.gd")
const MapData = preload("res://scripts/map_data.gd")
const MapVote = preload("res://scripts/map_vote.gd")
const MemoryMark = preload("res://scripts/memory_mark.gd")   # (Linux: what the game starts mustn't inherit its mark)
const RealmData = preload("res://scripts/realm_data.gd")

const LANDS := [["angel", "Holy Horizon"], ["amp", "Human Heartland"], ["demon", "Heinous Hellscape"], ["harbor", "Community Harbor"]]
const HOW := [[MapVote.VOTE, "Everybody votes"], [MapVote.PICK, "I pick it"], [MapVote.SURPRISE, "A surprise"]]
const GRAY := """shader_type canvas_item;
void fragment() {
	COLOR.rgb = mix(vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), COLOR.rgb, 0.15) * 0.42;
}"""

var m                    # menu_frame.gd
var main
var saved: Saved
var land := ""           # the one that is shown ("": not chosen yet)
var all: Array = []      # MapData.list_maps, read when one comes here
var _rows: Array[Callable] = []   # what shows the rotation: each looks again
var _chance := RandomNumberGenerator.new()
static var _gray: ShaderMaterial


func setup(frame) -> void:
	m = frame
	main = frame.main
	saved = Saved.new(m, main.host_sets.maps, {"title": "Saved rotations", "save": "Save this one as...", "window": "Save This Rotation", "first": "My maps"})
	m.pages["maps"] = {"title": func(): return "Maps in Your Rotation" if _how() == "rot" else "Pick the Next Map" if m.base == "lobby" else "Pick a Map",
			"crumb": func(): return "Next map" if _how() == "next" and m.base == "lobby" else "Maps", "bg": [0, 0, 1.5, 0.8, 0.8], "lit": "LR", "make": _make}
	m.changed.connect(func():
		if not m.has_page("maps"):   # (left)
			land = ""
			all = []
			_rows.clear()
			saved.fresh())
	main.get_window().focus_entered.connect(func():   # (back from the folder: there may be more now)
		if m.at("maps") and _how() == "rot":
			all = []
			m.redraw())


func _how() -> String:
	return "next" if str(m.stack[-1][1]) == "next" else "rot"


static func land_of(e: Dictionary) -> String:
	return RealmData.card(e["path"], e["name"])["land"]


func of_land(which: String) -> Array:
	return all.filter(func(e): return land_of(e) == which)


func _rotation() -> Dictionary:
	return MapVote.clean_rotation(main._settings.get_value("maps", "rotation", {}))


func _make(ui: Control, _arg) -> void:
	var next := _how() == "next"
	if all.is_empty():
		all = MapData.list_maps()
	if land == "":
		land = "angel"
		for e in all:
			if next and e["path"] == main._shown_map():
				land = land_of(e)
	_rows.clear()
	var more := 1.0 + maxf(Kit.text - 1.0, 0.0) * 0.35
	var nav := 420.0 * more + 26.0
	var side := 480.0 * more if not next else 0.0
	var row := Kit.row(24)
	row.add_child(_lands(next, nav))
	var room := minf(m.wide() - 120.0, 2040.0) - nav - 24.0 - (side + 24.0 if side > 0.0 else 0.0)
	row.add_child(Kit.fill(_cards(next, room)))
	if not next:
		row.add_child(_side(side))
	Saved.place(m, ui, row, 190.0, 82.0)
	_look()


func _look() -> void:
	for r in _rows:
		r.call()


# ---------------------------------------------------------------- the lands, at the left

func _lands(next: bool, wide: float) -> Control:
	var list := Kit.col(25)
	for l in LANDS:
		var count := Kit.label("", 27.0, Kit.DIM, false, true)
		var b := Saved.tab(l[1], _go_to.bind(l[0]), l[0] == land, 29.0 if Kit.text <= 1.2 else 26.0, count if not next else null)
		b.name = "Land_" + l[0]
		list.add_child(b)
		if not next:
			_rows.append(func():
				var here := of_land(l[0])
				count.text = "%d/%d" % [here.filter(MapVote.in_pot.bind(_rotation())).size(), here.size()])
	if next:
		list.add_child(Saved.tab("Surprise me", surprise, false, 29.0))
	else:
		var b := Saved.tab("Add a map file", _folder, false, 29.0)
		b.tooltip_text = "Opens your maps folder: anything built in Creative can go in."
		list.add_child(b)
		var says := Kit.label("", 25.0, Kit.CREAM, true)
		says.name = "Many"
		list.add_child(says)
		_rows.append(func():
			var n: int = all.filter(MapVote.in_pot.bind(_rotation())).size()
			says.text = "%d maps are in." % n if n >= MapVote.FEWEST else "Only %d of them left. Until there are %d again, all official maps are in." % [n, MapVote.FEWEST])
		if Kit.text > 1.2:
			_no_vote(list)
	var s := Kit.scroll(list, "lands", 26.0)
	s.custom_minimum_size.x = Kit.r(wide)
	return s


func _go_to(which: String) -> void:
	land = which
	m.redraw()


func _folder() -> void:
	DirAccess.make_dir_recursive_absolute(MapData.USER_DIR)
	MemoryMark.open(ProjectSettings.globalize_path(MapData.USER_DIR))
	m.say("Your maps folder is open. What you put in turns up in the harbor.")


# ---------------------------------------------------------------- its maps

func _cards(next: bool, room: float) -> Control:
	var here := of_land(land)
	if here.is_empty():
		var none := Kit.label("No community maps yet. Build one in Creative, or put somebody's map file in your maps folder.", 28.0, Kit.CREAM, true)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return Kit.scroll(Kit.panel(none, "panel", Vector2(40, 40)), "none", 28.0)
	var columns := 3 if room / Kit.text > 700.0 else 2
	var cell := (room - 26.0 - 16.0 - 22.0 * (columns - 1)) / columns
	var g := Kit.grid(columns, Vector2(22, 36))
	for e in here:
		g.add_child(_card(e, next, cell))
	return Kit.scroll(g, "maps_" + land, 34.0)


func _card(e: Dictionary, next: bool, wide: float) -> Button:
	var b := Kit.Btn.new()
	b.name = "Map_" + str(e["path"]).get_file().get_basename().validate_node_name()
	b.tooltip_text = e["name"]
	b.custom_minimum_size = Vector2(Kit.r(wide), Kit.r(wide / 1.72))
	var pic := Kit.photo(null, 12.0)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, maxi(roundi(Kit.r(3)), 1))
	b.add_child(pic)
	var seen: TextureRect = pic.get_node("Seen")
	var show = main.menu_pages["play"]
	show.show_picture(seen, e["path"], e["name"])
	if seen.has_meta("wants") and seen.get_meta("wants") == "":
		show.show_picture(seen, "harbor")   # (a community map has no picture of its own)
	var words := Kit.label(e["name"], 26.0, Kit.CREAM, true, true)
	words.name = "Called"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	words.max_lines_visible = 2
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var dark := StyleBoxTexture.new()
	dark.texture = _shade()
	dark.content_margin_left = Kit.r(10)
	dark.content_margin_right = Kit.r(10)
	dark.content_margin_top = Kit.r(30)
	dark.content_margin_bottom = Kit.r(8)
	words.add_theme_stylebox_override("normal", dark)
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pic.add_child(words)
	b.set_meta("words", words)
	var was := [null]
	var look := func():
		var on: bool = e["path"] == main._shown_map() if next else MapVote.in_pot(e, _rotation())
		if on == was[0]:
			return
		was[0] = on
		Kit.dress(b, "on" if on else "mix", 14.0, Vector2.ZERO)
		b.choose(on)
		seen.material = _grayed() if not on and not next else null
		words.add_theme_color_override("font_color", Kit.CREAM if on or next else Kit.DIM)
	_rows.append(look)
	b.pressed.connect(func():
		if next:
			play(e["path"])
		else:
			flip(e))
	return b


static func _grayed() -> ShaderMaterial:
	if _gray == null and not Kit.plain:
		_gray = ShaderMaterial.new()
		_gray.shader = Shader.new()
		_gray.shader.code = GRAY
	return _gray


# (dark at the foot of a picture, so its name can be read)
static var _dark: GradientTexture2D

static func _shade() -> GradientTexture2D:
	if _dark == null:
		_dark = GradientTexture2D.new()
		_dark.gradient = Gradient.new()
		_dark.gradient.set_color(0, Color(0.04, 0.024, 0.06, 0.0))
		_dark.gradient.set_color(1, Color(0.04, 0.024, 0.06, 0.94))
		_dark.fill_from = Vector2(0, 0)
		_dark.fill_to = Vector2(0, 1)
	return _dark


# In, or out of it.
func flip(e: Dictionary) -> void:
	if not main.host_sets.put_map(e, not MapVote.in_pot(e, _rotation()), all):
		m.say("%s maps have to stay in, or there is nothing to choose from." % ["No", "One", "Two", "Three", "Four"][MapVote.FEWEST])
		return
	saved.fresh()
	_look()


# This one next. (main.gd: a room's host has it built for everybody, in the menu it is made ready behind it.)
func play(path: String) -> void:
	if path != main._shown_map():
		main.pick_map(path)
	m.back()


func surprise() -> void:
	var of: Array = main.maps_in_the_pot().filter(func(p): return p != main._shown_map())
	if of.is_empty():
		return
	_chance.randomize()
	var path: String = of[_chance.randi() % of.size()]
	play(path)
	m.say("A surprise: %s." % main.map_name(path))


# ---------------------------------------------------------------- saved ones, and how the next one is chosen

func _side(wide: float) -> Control:
	var box := Kit.col(14)
	box.custom_minimum_size.x = Kit.r(wide - 52.0)
	saved.make(box)
	_rows.append(saved.show)
	box.add_child(Kit.line())
	box.add_child(Kit.carved("The next map", 40.0, Kit.HOT))
	var ways := Kit.col(maxf(24.0 - 20.0 * (Kit.text - 1.0), 14.0))
	for h in HOW:
		var b := Saved.tab(h[1], _choose_how.bind(h[0]), main.next_map_how == h[0])
		b.name = "How_%d" % h[0]
		ways.add_child(b)
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_top", roundi(Kit.r(16)))
	room.add_child(ways)
	box.add_child(room)
	if Kit.text <= 1.2:
		_no_vote(box)
	return Kit.panel(box, "panel", Vector2(26, 24))


# (with big writing there is only room for it at the left, which scrolls)
func _no_vote(on: VBoxContainer) -> void:
	if main.next_map_how == MapVote.VOTE and not main.auto_next:
		var l := Kit.label("There is a vote only while the next round starts by itself, and your house rules have that off.", 24.0, Color("ffae5c"), true)
		l.name = "NoVote"
		on.add_child(l)


func _choose_how(how: int) -> void:
	main.next_map_how = how
	main.host_settings_changed()
	m.redraw()
