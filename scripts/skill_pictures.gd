# Every skill's icon as a small texture, for buttons and lists (the lobby's skill pickers, the shrine): all drawn once into
# one picture by hud_skill_icon.gd, and never again. Ted, Dec 20: "The icons for the skills could also be applied to the
# Lobby screens where you choose your skills. Same with the Shrine."
#   SkillPictures.of(some_node_in_the_game, "dash")   -> Texture2D
extends RefCounted

const SkillIcon = preload("res://scripts/hud_skill_icon.gd")
const CELL := 64             # (shown at 32 to 36: still sharp with the interface scaled up)
const COLUMNS := 6

static var _sheets := {}     # how big a cell is -> [the view it is drawn in, {id: its AtlasTexture}]


static func ids() -> Array:
	return SkillIcon.ANGELS + SkillIcon.DEMONS


# `px`: how many pixels of the screen it will fill, for one that is shown bigger (the menus): sharp at just that size.
static func of(home: Node, id: String, px := CELL) -> Texture2D:
	if not _sheets.has(px) or not is_instance_valid(_sheets[px][0]):
		_sheets[px] = _draw_all(home, px)
	return _sheets[px][1].get(id)


static func _draw_all(home: Node, cell: int) -> Array:
	var cut := {}
	var view := SubViewport.new()
	view.name = "SkillPictures"
	view.transparent_bg = true
	view.disable_3d = true
	view.gui_disable_input = true
	view.size = Vector2i(COLUMNS * cell, ceili(float(ids().size()) / COLUMNS) * cell)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	home.add_child(view)
	var n := 0
	for id in ids():
		var ic: SkillIcon = SkillIcon.new()
		view.add_child(ic)
		var at := Vector2(n % COLUMNS, n / COLUMNS) * cell
		ic.position = at + Vector2.ONE
		ic.size = Vector2(cell - 2, cell - 2)
		ic.set_skill(id)
		var t := AtlasTexture.new()
		t.atlas = view.get_texture()
		t.region = Rect2(at, Vector2(cell, cell))
		cut[id] = t
		n += 1
	return [view, cut]
