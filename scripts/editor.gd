# Creative mode: build your own maps.
#
# Fly around: hold the right mouse button to look, WASD to move, Space up, Ctrl (holding the right
# button) down, Shift to go faster, mouse wheel to zoom. Shift + wheel while moving sets how fast (kept per map).
# The box along the bottom lists only what the keys do right now (`shortcuts()`, Ted, Dec 10).
# Pick a piece on the left, then click in the world to put it there.
# Click a piece to select it, or press on it and drag to move it around (it slides
# over whatever's under the cursor: ground, roofs, other pieces). Or, once selected:
#   G move   R rotate   T resize (blocks, cylinders and structures)
#   Pull tabs (or V): a selected structure has glowing tabs at its ends; drag one and it repeats end
#   to end (walls, fences), posts and all. Floors have tabs on their sides too, to pull out a grid.
#   Ground blocks, sidewalks and edgings have a tab on every side: pull one and that side follows the
#   mouse. Pulling an end tab and swinging out sideways turns a corner (floors, walls and fences too):
#   the run carries on at a right angle as its own piece, so a path goes up, then across.
#     while doing it: X / Y / Z stick to one axis, L local or world axes,
#     hold Shift or Alt for no snapping, click or Enter to finish, Esc or right-click to undo it
#   Shift + mouse wheel: turn the piece you're about to place (or the selected one) around
#   Arrow keys nudge the selected piece one snap step (Alt: 1 cm), Page Up / Page Down raise and lower it
#   Ctrl+D duplicate (a see-through copy follows the mouse until you click it down, Esc drops it)
#   Ctrl+C copy, Ctrl+V paste: the same, but kept, so it can be pasted later, again and again, or in another map
#   Delete remove   F fly to it   Ctrl+Z / Ctrl+Y undo / redo   Ctrl+S save
# The panel on the right takes exact numbers. 0, 0, 0 is the middle of the map, on the ground.
#
# A map is plain data (see map_data.gd). The editor only ever changes that data
# and rebuilds what it shows from it, so what you save is exactly what you saw.
#
# Building together online: see "building together" below. Every change is turned
# into small edits and sent through the host, who checks them and passes them on.
extends Node

const MapData = preload("res://scripts/map_data.gd")
const MapCost = preload("res://scripts/map_cost.gd")
const MemoryMark = preload("res://scripts/memory_mark.gd")   # (Linux: what the game starts mustn't inherit its mark)
const MapCache = preload("res://scripts/map_cache.gd")
const Decor = preload("res://scripts/decor.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Terrain = preload("res://scripts/terrain.gd")
const Drape = preload("res://scripts/drape.gd")
const GroundMix = preload("res://scripts/ground_mix.gd")
const PaletteCats = preload("res://scripts/palette_cats.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const LightDim = preload("res://scripts/light_dim.gd")   # (a lamp's Brightness: Dec 21)
const PowerLinks = preload("res://scripts/power_links.gd")   # (powerables: Ctrl + L links triggers to what they switch)
const EditorLocks = preload("res://scripts/editor_locks.gd")   # (padlocks over locked pieces, the Locked row: Ted, Dec 15)
const EditorAxes = preload("res://scripts/editor_axes.gd")   # (red, green and blue: which way a piece's +X, +Y and +Z go)
const Backdrop = preload("res://scripts/backdrop.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const LifeSize = PropLib.LifeSize
const Bouncy = preload("res://scripts/bouncy.gd")
const Models = preload("res://scripts/models.gd")
const Shrine = preload("res://scripts/shrine.gd")
const Portal = preload("res://scripts/portal.gd")
const MapFx = preload("res://scripts/map_fx.gd")
const Characters = preload("res://scripts/characters.gd")
const HornCrowns = preload("res://scripts/horn_crowns.gd")
const Fronts = preload("res://scripts/piece_fronts.gd")

const PIECES := [
	["block", "Block"], ["cylinder", "Cylinder"],   # (old maps only: not in the palette since Ted's Nov 26 notes)
	["bouncy_once", "Bouncy (wooden, 1-use)"], ["bouncy", "Bouncy (metal, reusable)"],
	["bouncy_super", "Super Bouncy (magic, reusable)"],
	["light", "Light"], ["window", "Window picture (a room, or lit)"], ["sidewalk", "Sidewalk"], ["ice", "Ice (slippery)"], ["water", "Water (a still sheet)"], ["portal", "Portal (teleporter)"], ["effect", "Effect (sparkles, fireflies, fireworks...)"], ["shrine", "Shrine"], ["angel_spawn", "Angel start"], ["demon_spawn", "Demon start"],
]
const ROTATES := ["block", "cylinder", "prop", "model", "light", "ice", "water", "sidewalk", "window", "ground", "building", "portal", "effect"]       # the others always sit upright
const RESIZES := ["block", "cylinder", "model", "ice", "water", "sidewalk", "window", "ground"]       # (a model's "size" is how much it's scaled on each axis)
const ONLY_ONE := ["shrine", "angel_spawn", "demon_spawn"]
const SLABS := ["ground", "sidewalk"]       # sized in metres: their pull tabs stretch them (and turn corners)
const GRID_STEPS := [0.05, 0.1, 0.25, 0.5, 1.0, 2.0]
const NUDGE_KEYS := [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_PAGEUP, KEY_PAGEDOWN]
const WHEEL_TURN := 15.0       # Shift + wheel turns this many degrees a notch (Alt held: 1 degree)
const ANGLE_STEP := 15.0
const MAX_UNDO := 200
const FLY_SPEED := 12.0
const AXIS_COLORS := {"x": Color(0.9, 0.03, 0.03), "y": Color(0.02, 0.7, 0.06), "z": Color(0.06, 0.22, 1)}   # (a deep green: a pale one read as the yellow box)

var main
var map := {}                  # the map being built (MapData format)
var path := ""                 # where it was opened from / saved to
var dirty := false
var selected := -1
var _size_title: Label
# A structure's size in meters or in percent of its normal size (Sara, Dec 7: "Make road straight scaling work the
# same way as plain asphalt block (meters instead of percentage). Add a checkbox to toggle..."). Either way the map
# keeps the same "size" (a scale on each axis for models and walk-in kinds): this is only how the boxes show it.
var size_in_meters := true
var _size_meters: CheckBox
var _life_buttons := []        # "Life size": for the giant things only (life_size.gd)
var _size_shown := []           # what the three size boxes showed after the last sync (so an untouched axis keeps its exact value)
var _spin_sync := false         # (the inspector is filling the boxes: not an edit)
var _unit_sizes := {}           # walk-in kind|look -> its size in meters at scale 1 (seen when it was built)
var _look_label: Label
var _wear_row: HBoxContainer
var _wear_pick: OptionButton
var _palette_sections := []    # [header button, VBox of buttons] for each category
var _palette_groups := []      # [label, "Props" / "Structures"]
var _palette_scroll: ScrollContainer
var _palette_where: Button     # (RL 27 note 3: also the open list's header, kept at the top: click it to shut that list)
var _where_section := []      # ...the section it stands for
var _palette_families := []   # [family button, its section, members [[label, kind]...]] (RL 27: hover for the variants)
var _palette_hint: Label      # what E does with the prop under the mouse: a line of its own under the list
var _flyout: PanelContainer
var _flyout_from: Button
var _palette_buttons := []     # [button, lowercase search text, its section]
var placing := ""              # armed palette piece: "block", "prop:barrel", ...
var place_lift := 0.0          # PageUp / PageDown while placing: how far above what's under the mouse it goes (RL 27 note 4)
var drag := ""                 # "", "move", "rotate", "scale"
var axis := ""                 # "", "x", "y", "z"
var local_axes := false
var snapping := true
var grid := 0.5
var testing := false           # in a test round (the editor is asleep)

var root: Node3D               # what the pieces look like
var nodes := []                # piece index -> its node
var camera: Camera3D
var flying := false
var _yaw := 0.0
var _pitch := -0.6
var _undo := []
var _redo := []
var _change_tag := ""
var _change_time := 0.0
var _drag_before := ""         # the map as it was when a move/rotate/resize began
var _drag_piece := {}
# Grouping (Ted, Nov 25): the other pieces selected along with `selected` (Ctrl + click adds/removes; a
# piece with a "group" brings its whole group; Alt + click picks just the one). Moves, turns, deletes,
# copies and looks/colours apply to all of them.
var members: Array = []
var _group_label: Label
var _group_btn: Button
var _ungroup_btn: Button
var _member_start := {}       # index -> [position, basis] when a move/turn began
var _member_before := {}      # index -> piece copy (to undo a cancelled drag online)
const SHARE_KEYS := ["look", "wear", "rough", "color", "color2", "color3", "lights", "always", "flicker", "energy", "range", "spot", "angle", "fixed", "no_possess", "no_copy", "style", "fringe", "hours", "letters", "streets", "broken", "lit", "inside", "night_only", "still", "dry", "flow", "depth", "wade", "bare", "grow", "tempo", "bright", "fire", "canvas", "frame", "picture", "power_start", "tub_lights", "tub_color", "tub_jets", "no_bars", "no_sign", "lie", "stamp"]
var _size_reset: Button
var _prop_size: SpinBox
var _prop_hp: SpinBox
var _prop_hp_lock: CheckBox
var _prop_dims: Label
var _animate_button: Button
var _stop_button: Button
var _drag_mouse := Vector2.ZERO
var _drag_offset := Vector3.ZERO
var _drag_t0 := 0.0
var _surface := false          # moving by grabbing with the mouse: it follows whatever's under the cursor
var _grabbing := false         # ...and the button's still held (letting go drops it)
var _press_piece := -1         # the piece the left button went down on (dragging it grabs it)
var _press_at := Vector2.ZERO
var _confirm := ""             # a button waiting for a second click ("exit", "save")
var _lines: ImmediateMesh
var _boxes := {}               # piece index -> local AABB (for the selection outline)
var _undo_touched := []        # per undo step, online: the piece ids / "setting:key" we changed in it
var _redo_touched := []
var _undo_files := []          # per undo step: which of the maps opened here it is of (_file)
var _redo_files := []
var _file := 0                 # the open map's number: Open and New map each start another
var _files := {}               # the others, as they were left: number -> [path, _disk_sig, shared_save, _behind]
var _undoing := false
var _id_count := 0
var _id_prefix := ""
var _preview: Node3D           # the see-through copy of the armed piece, under the mouse
var _preview_kind := ""
var _ext_axis := 0             # pulling a tab: 0 = along the row, 1 = across (floors)
var _ext_side := 1
const EditorRun = preload("res://scripts/editor_run.gd")
const EditorOutline = preload("res://scripts/editor_outline.gd")
const DeepWater = preload("res://scripts/water_deep.gd")
var outline := EditorOutline.new()   # round corners, and a side cropped off (Dec 22)
var run := EditorRun.new()     # an edging or border being pulled round corners: straight, mitered, curved (Ted, Dec 21)
var _corner_row: HBoxContainer
var _radius_row: HBoxContainer
var _corner_btns := []
var _corner_radius: SpinBox
var _corner_syncing := false
var _corner_id := ""           # lining: the new run started at a corner while pulling a tab (its piece id)
var _bend_id := ""             # ...and, for a lava moat, the corner piece at the bend (its piece id)
const CORNER_ANGLE := 30.0     # swing the mouse further off the row than this (degrees) to turn a corner
var _tab_balls := []           # the pull tabs you see             # ...from the far end (1) or the near end (-1)
var place_yaw := 0.0           # degrees: how the next placed piece is turned (Shift + wheel)
var _plain_yaw := 0.0          # ...the turn the walls and floors were left at, while a thing with a front is being placed
var _armed := ""               # ...the kind picked last
var _wall := Vector3.ZERO      # placing what hangs on a wall (piece_fronts.gd): the way the wall under the mouse faces, if it is one
var _hang_back := {}           # ...its kind -> how far its back is behind its middle

# Building together online
const BUILDER_COLORS := [Color(0.3, 0.8, 1.0), Color(1.0, 0.45, 0.8), Color(0.5, 1.0, 0.4), Color(1.0, 0.6, 0.2),
		Color(0.75, 0.5, 1.0), Color(1.0, 1.0, 0.4), Color(0.3, 1.0, 0.85), Color(1.0, 0.35, 0.35)]
const CAM_RATE := 10.0         # times a second we tell the others where we're looking
var online := false
var hosting := false           # ...and this is the host's game
var can_edit := true           # false: the host made us view-only
var _synced := {}              # the shared map as we last knew it: {"pieces": {id: piece}, "settings": {...}}
var _my_claim := ""            # the piece we have selected (nobody else can touch it)
var claims := {}               # other builders: peer -> the piece id they have selected
var builders := {}             # other builders: peer -> {"name", "pos", "rot", "color", "can"}
var _ghosts := {}              # peer -> their floating marker
var _cam_accum := 0.0
var _builders_box: VBoxContainer
var _copy_line: Label      # a guest's: may they save a copy of the host's map?
var _builders_sig := ""
var _left_panel: Control
var _new_button: Button
var _test_button: Button
var test_role := "demon"          # Test play as a demon or an angel (Ted, Nov 26: it was always demon)
var _test_role_button: Button
var _extend_button: Button
var _paving_row: HBoxContainer
var _style_row: HBoxContainer     # a rug's pattern or a vehicle's paint (Models.styles)
var _style_pick: OptionButton
var _styles_for := ""
var _fringe_check: CheckBox
var _windows_row: HBoxContainer   # a town building's broken windows and lights at night (TownWindows)
var _inside_row: HBoxContainer    # what is seen through a town building's windows (TownWindows.INSIDES; Sara, Dec 13)
var _inside_pick: OptionButton
var _plate_row: HBoxContainer     # a vehicle's number plate words (Sara, Dec 13)
var _plate_edit: LineEdit
var _broken_check: CheckBox
var _lit_check: CheckBox
var _gloom_check: CheckBox   # the darkhouse's "Drinks daylight" (Ted, Dec 22): key "gloom"
var _tub_picks := {}           # a hot tub's lights, their color, its jets (Dec 25): key -> OptionButton
var _blanket_rows := preload("res://scripts/blanket_props_rows.gd").new()   # a blanket's Lies row (Dec 27)
var _sticker_rows := preload("res://scripts/sticker_props_rows.gd").new()   # a sticker's words, and how it goes flat onto things (Dec 27)
var _flower_row = preload("res://scripts/flower_colors.gd").Rows.new()   # a flower prop's color (Dec 27)
var _pool_checks := {}        # a resort pool's bars and sign (Dec 25): key -> CheckBox (on: the map has no such key)
var _fire_pick: OptionButton   # a fire pit burning, out, or lit from dusk to dawn (Dec 22): key "fire"
var _motion_row: HBoxContainer   # a ride's "Turning" / the fountain's "Flowing" (Ted, Dec 10): keys "still" / "dry"
var _motion_check: CheckBox
var _rough_row: HBoxContainer    # a border row's "Rough neighborhood" (Ted, Dec 21): key "rough"
var _rough_check: CheckBox
var _cshop_row: HBoxContainer   # the Corner Shop's name over its windows (Ted, Dec 6)
var _cshop_edit: LineEdit
var _streets_row: HBoxContainer   # a traffic light's two street names (Ted, Dec 6)
var _street_edits: Array = []
var _shop_row: VBoxContainer   # a town shop's door card, window sign and lettering (Models.TownFronts)
var _hours_pick: OptionButton
var _sign_edit: LineEdit
var _letters_pick: OptionButton
var _top_panel: Control
var _light_range: SpinBox
var _light_energy: SpinBox
var _light_spot: CheckBox
var _light_tilt: SpinBox
var _light_always: CheckBox
var _light_flicker: SpinBox
var _look_pick: OptionButton
var _car_lights: CheckBox
var _weather_pick: OptionButton
var _sky_pick: OptionButton
var _backdrop_pick: OptionButton
var _cycle_pick: OptionButton
var _light_angle: SpinBox
var _time_pick: OptionButton
var _right_panel: Control

# UI
var ui: CanvasLayer
var status: Label
var _status_time := 0.0
var _name_edit: LineEdit
var _author_edit: LineEdit
var _setting_spins := {}       # "size" / "ceiling" / "random_props" -> SpinBox
var _size_note: Label          # under Size: how far across the map is, amber once it's too big (MapData.too_big)
var _ground_pick: ColorPickerButton
var _wall_pick: ColorPickerButton
var _open_pick: MenuButton
var _exit_button: Button
var _portal_channel: SpinBox
var _portal_radius: SpinBox
var _portal_way: OptionButton
var _portal_note: Label
var _fx_kind                   # GroupedPick (RL 27)
var _fx_color1: ColorPickerButton   # (RL 27 note 9: an effect's three colours side by side)
var _kind_pick                 # GroupedPick: a ground block's Kind, in groups (RL 27)
var _fx_scale: SpinBox
var _fx_amount: SpinBox
var _fx_palette: OptionButton
var _fx_color2: ColorPickerButton
var _fx_color3: ColorPickerButton
var _fx_night: CheckBox        # (S7: an effect that can go off only after dark, MapFx.has_night_only)
var _fx_clear: Array = []      # the × beside each of an effect's three colours: [first, second, third]
var _last_effect := "sparkles"   # (the next effect placed starts as the kind last chosen)
var _save_button: Button
var _inspector: VBoxContainer
var _insp_title: Label
var _spins := {}               # "pos0".."size2" -> SpinBox
var _rows := {}                # "pos" / "rot" / "size" -> row container
var _color_pick: ColorPickerButton
var _color_label: Label        # (a building's says what it tints: HollowBuildings.color_label)
var _color_own: Button
var _state_button: Button
var _fixed_check: CheckBox
var _search_box: LineEdit
var _only_switchable := false
var _no_possess_check: CheckBox
var _no_copy_check: CheckBox
var _locked_check: CheckBox
var _lock_row: PanelContainer
var _lock_marks                # EditorLocks: a faint padlock over every locked piece / group
var _axes                      # EditorAxes: the direction lines
var _axes_check: CheckBox
var _street_flicker_row: HBoxContainer
var _street_flicker_check: CheckBox
var _street_flicker_speed: HSlider
var _street_flicker_words: Label
const STREET_LIGHTS := ["city/streetlight", "city/streetlight_flicker"]
var _water_flow: HSlider
var _water_flow_words: Label
var _water_depth: HSlider
var _water_wade: CheckBox
var _water_bed: CheckBox
var _grow_slider: HSlider    # grass: moss to wildflowers (key "grow")
var _tempo_slider: HSlider   # a light-up dance floor's Speed (key "tempo")
var _bright_slider: HSlider   # a lamp's Brightness (key "bright", light_dim.gd)
var _lock_covers := []         # EditorLocks.Cover: padlock boxes over the settings a lock stops (RL 27 note 8)
var _snap_check: CheckBox
var _local_check: CheckBox
# The overhaul (Ted, RL 27, Dec 18-20): one top line with drop-down drawers, palette families with a fly-out, grouped
# pickers on the right, padlocks over locked settings, effect names on or off (CreativeMenus, GroupedPick).
const CreativeMenus = preload("res://scripts/creative_menus.gd")
const GroupedPick = preload("res://scripts/grouped_pick.gd")
const KeptShaders = preload("res://scripts/kept_shaders.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
var _top_bar: HFlowContainer
var _drawers := []             # the drop-down drawers (PanelContainer), one per top-bar button
var _drawer_buttons := []      # ...and their buttons
var _land_button: Button
var effect_names := true       # names over every effect (off: only their little star markers; Ted, RL 27 note 2, Dec 20)
var _fx_names_check: CheckBox


# ---------------- entering and leaving ----------------

# base_sig / was_dirty: when coming back to the map from last time (main keeps it), what its file held then and
# whether it had unsaved changes. If someone saved the file since (Ted, Dec 4: taking turns on a shared map, "we
# weren't seeing each others' changes"), an unchanged map is opened fresh from the file; one with unsaved changes
# is kept, and saving it then makes a copy rather than wiping theirs.
func enter(start_map: Dictionary, start_path := "", base_sig := "", was_dirty := false) -> void:
	_off_this_map()
	testing = false
	map = MapData.clean(start_map)
	path = start_path if MapData.is_saveable(start_path) else ""
	shared_save = MapData.is_shared(path)
	var news := ""
	var now_sig := MapData.disk_sig(path)
	if base_sig != "" and now_sig != "" and now_sig != base_sig:
		var fresh := MapData.load_file(path)
		if was_dirty or fresh.is_empty():
			news = "Someone saved \"%s\" since you were last here%s. Your unsaved changes are still here: saving puts them in a copy, so nothing of theirs is lost." % [map["name"], _by(fresh)]
		else:
			map = fresh
			base_sig = now_sig
			news = "Opened the latest \"%s\"%s." % [map["name"], _by(fresh)]
	_hold(path)
	if base_sig != "" and now_sig != "":
		_disk_sig = base_sig
	else:
		_remember_disk()
	dirty = was_dirty
	_behind = path != "" and MapData.not_here_yet(path) != ""
	_undo.clear()
	_redo.clear()
	_undo_touched.clear()
	_redo_touched.clear()
	_undo_files.clear()
	_redo_files.clear()
	online = false
	hosting = false
	can_edit = true
	claims.clear()
	_my_claim = ""
	_id_prefix = "l%s-" % _rand_tag()
	if root == null:
		_build_scene()
		_build_ui()
	_awake(true)
	ui.visible = true
	camera.current = true
	_rebuild_ground()
	_rebuild_all()
	select(-1)
	_sync_settings()
	_frame_whole_map()
	_load_fly_speed()
	_online_ui()
	_refresh_open_list()
	_say("Pick a piece on the left, then click in the world to place it.", 6.0)
	if news != "":
		_say(news, 10.0)
	elif path != "" and MapData.not_here_yet(path) != "":
		_say(_not_here_note(path), 14.0)


# Opened from the menu for the first time (main.creative_pressed): the scene and the panels, a part a frame behind its loading screen.
# `enter` finds them there; else it makes them itself, in one go.
func get_ready() -> void:
	map = MapData.clean(MapData.empty_map())   # (the panels ask it: `enter` brings the real one)
	_walk_in_cats = _kept_cats()
	if _walk_in_cats.is_empty():
		_walk_in_cats = await main.OffMain.run(walk_in_cats, "Creative's lists")
		_keep_cats(_walk_in_cats)
	await main.OffMain.run(_read_for_panels, "Creative's panels")
	await _breath("scene")
	_build_scene()
	_awake(false)
	await _breath("top bar")
	await _build_ui(true)
	await _breath("empty map")


# The scripts the panels ask as they are made (names on fires, tubs, shop fronts, looks), if nobody has read them yet: here on a worker.
static func _read_for_panels() -> void:
	for part in ["Firepit", "HotTub", "BuildingLooks"]:
		HollowBuildings._part(part)
	Models.TownFronts.hours_names()
	load("res://scripts/refined_trees.gd")
	load("res://scripts/refined_city.gd")


# The loading screen moves; then comes `what` (HH_FRAME_LOG names it).
func _breath(what: String) -> void:
	main.FrameProbe.note("")
	await get_tree().process_frame
	main.FrameProbe.note("Creative: " + what)


# Going off to test the map: hide everything, keep the work.
func sleep() -> void:
	_end_drag(false)
	stop_animating()
	placing = ""
	_clear_preview()
	_set_flying(false)
	_clip.clear()
	if _speed_save_at > 0:
		_save_fly_speed()
	_awake(false)
	ui.visible = false


# Asleep, our copy of the map is out of the world altogether, not just out of sight: it stood there in every test play, on top
# of the real one, and what is only solid to be clicked on (walk-through plants, foam, water one wades in) was in the way (Dec 25).
func _awake(on: bool) -> void:
	root.visible = on
	root.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func wake() -> void:
	testing = false
	_awake(true)
	ui.visible = true
	camera.current = true
	_rebuild_ground()
	_say("Back in Creative.", 3.0)


func leave() -> void:
	let_go()
	sleep()
	testing = false
	online = false
	hosting = false
	can_edit = true
	claims.clear()
	builders.clear()
	for g in _ghosts.values():
		g.queue_free()
	_ghosts.clear()
	KeptShaders.of(nodes)   # (or freeing them stands still until the graphics card is ready for them all: kept_shaders.gd)
	for n in nodes:
		if is_instance_valid(n):
			n.free()
	nodes.clear()


func active() -> bool:
	return root != null and root.visible


# ---------------- the 3D side ----------------

func _build_scene() -> void:
	root = Node3D.new()
	root.name = "Creative"
	add_child(root)
	camera = Camera3D.new()
	camera.far = 4000.0   # (as far as the game's own camera: the hills stand up to 1,100 m out, and were cut off as you tilted)
	root.add_child(camera)
	var mi := MeshInstance3D.new()
	_lines = ImmediateMesh.new()
	mi.mesh = _lines
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = true
	m.render_priority = 10
	mi.material_override = m
	root.add_child(mi)
	_lock_marks = EditorLocks.new()
	_lock_marks.ed = self
	root.add_child(_lock_marks)
	_axes = EditorAxes.new()
	_axes.ed = self
	_axes.everywhere = bool(_pref("axes_everywhere", false))
	root.add_child(_axes)


# The ground and outer walls come from the game itself (same as in a real round). `slow`: behind a loading screen, the land and the
# scenery made on a worker while it moves (await it).
func _rebuild_ground(slow := false) -> void:
	var shell := map.duplicate(true)
	shell["pieces"] = []
	if slow:
		main._drop_map_later()
		await main.load_map(MapData.clean(shell), "", true)
		if not active():
			return   # (left for a game meanwhile: another map stands there)
	else:
		main.load_map(shell, "")
	main._roofs_asked += 1   # (being built: nothing is felt out)
	if main.EDGE.shaped():   # (the way to see where it runs from anywhere; a round only has the shimmer)
		main.world_root.add_child(main.MapBarrier.line(main.EDGE, main.terrain_height))


# `slow`: behind a loading screen, a few a frame (await it). `_ahead`: what a worker made for them already (open_shown).
const PUT_US := 12000   # (a first guess) a frame's worth
var _ahead := {}   # number of the piece (from 1) -> [the piece, its node (_made_node)]; main.warm_done frees what is left

func _rebuild_all(slow := false) -> void:
	main.OffMain.wait()   # (the title's set still being built on a worker shares the building scripts' caches, as in main.load_map)
	_locks_changed()
	members.clear()
	KeptShaders.of(nodes)
	for n in nodes:
		if is_instance_valid(n):
			n.free()
	nodes.clear()
	_boxes.clear()
	var ahead := _ahead
	_ahead = {}
	var since := Time.get_ticks_usec()
	for i in map["pieces"].size():
		var p: Dictionary = map["pieces"][i]
		var made: Node3D = null
		if ahead.has(i + 1) and ahead[i + 1][0] == p:
			made = ahead[i + 1][1]
			ahead.erase(i + 1)
		nodes.append(_put_node(made if made != null else made_kept(p, map["terrain"]), p, i))
		if slow and Time.get_ticks_usec() - since > PUT_US:
			await get_tree().process_frame
			if not active():
				return   # (left meanwhile: `enter` puts them all up again)
			since = Time.get_ticks_usec()


# After pieces were taken out or put back: each piece keeps the node that was made from just that piece, and only the rest
# are made. What it leaves is what _rebuild_all makes (tests/test_creative_saves.gd compares the two).
func _rebuild_changed() -> void:
	Models.festive = map["weather"] == "snow"   # (the ground, which sets it too, is made after this)
	_locks_changed()
	members.clear()
	var spare := {}   # what they were made from -> the nodes made from that
	for n in nodes:
		if not is_instance_valid(n):
			continue
		var made: String = n.get_meta("made", "")
		if made == "" or n.has_meta("rough") or n.has_meta("animated") or n.get_meta("land", map["terrain"]) != map["terrain"] or _other_lights(n):
			n.free()
			continue
		if not spare.has(made):
			spare[made] = []
		spare[made].append(n)
	var kept := []
	for p in map["pieces"]:
		var same: Array = spare.get(JSON.stringify(p), [])
		kept.append(null if same.is_empty() else same.pop_front())
	for left in spare.values():
		KeptShaders.of(left)
		for n in left:
			n.free()
	var boxes := _boxes.duplicate()
	nodes.clear()
	_boxes.clear()
	for i in kept.size():
		var n: Node3D = kept[i]
		if n == null:
			nodes.append(_make_node(map["pieces"][i], i))
			continue
		_boxes[i] = boxes[n.get_meta("piece_index")]
		n.set_meta("piece_index", i)
		if n.transform != n.get_meta("made_at"):   # (moved with the mouse or the arrow keys, and called off or undone)
			n.transform = n.get_meta("made_at")
		nodes.append(n)
	_wet_changed()   # (a lamp that is gone made no node)


# Trees and buildings get their Christmas lights, and the snow on their roofs, as they are made, on a snowy map
# (Models.festive); a tree line its snow on a snowed-in one. Was this one made in other weather?
func _other_lights(n: Node3D) -> bool:
	return n.get_meta("festive", Models.festive) != Models.festive or n.get_meta("snowed", map.has("snowed")) != map.has("snowed")


# The weather is another: the lights and the snow go up, or come down, on what is there already.
func _relight() -> void:
	for i in nodes.size():
		if is_instance_valid(nodes[i]) and _other_lights(nodes[i]):
			_refresh_piece(i)


func _refresh_piece(i: int) -> void:
	if i < 0 or i >= nodes.size():
		return
	if is_instance_valid(nodes[i]):
		nodes[i].free()
	nodes[i] = _make_node(map["pieces"][i], i)


func _make_node(p: Dictionary, i: int) -> Node3D:
	return _put_node(_made_node(p, map["terrain"] if _pull_land.is_empty() else _pull_land), p, i)


# What a worker may make ahead: the kinds it makes for a round too (main.gd MADE_AHEAD, props_ahead.gd).
func ahead_of(p: Dictionary) -> bool:
	return p["type"] == "prop" or p["type"] in main.MapPieces.MADE_AHEAD


# A piece of a whole map being put up: what its scripts make of it is kept on disk, as a round's is, and shared with it. (Dec 31: a building or a piece of ground that was made for a round is
# taken from there whole, finished_pieces.gd. Till then the first opening after each update made all of them anew: 20 s to a minute for a big map.)
const Finished = preload("res://scripts/finished_pieces.gd")
const PLAIN_KEYS := ["type", "kind", "look", "pos", "rot", "size", "color", "sign"]   # what a building of its kind may say without having less of it than another
const AS_IN_A_ROUND := ["building", "ground"]

# (the gloom of that tower is another here, and a palm still has its coconuts: in a round they are props)
func _its_own_way(p: Dictionary) -> bool:
	return p["type"] == "building" and (p["kind"] == "darkhouse" or HollowBuildings.is_of(p["kind"], "Trees") and HollowBuildings.Trees.Palms.PALMS.has(p["kind"]))


func made_kept(p: Dictionary, land: Dictionary) -> Node3D:
	if not ahead_of(p):
		return _made_node(p, land)
	if p["type"] == "prop":
		return MapCache.piece({"type": "prop", "kind": _prop_look(p)}, _made_node.bind(p, land))
	if p["type"] in AS_IN_A_ROUND and not _its_own_way(p):
		var whole: Node3D = Finished.copy(Finished.key(p, land), false, false)
		if whole != null:
			return _made_node(p, land, "", whole)
	return MapCache.piece(p, _made_node.bind(p, land, MapCache.key(p, land) if MapCache.enabled and p["type"] == "ground" else ""), land)


# How a placed prop looks here, as prop_library.gd names it. (An instrument that starts a round "playing" is silent while you build:
# Animate plays it.)
func _prop_look(p: Dictionary) -> String:
	var pt := PropLib.scaled(PropLib.of_piece(p), p.get("scale", 1.0), int(p.get("hp", 0)))
	return PropLib.with_color(PropLib.with_state(pt, 0 if PropLib.PropAnims.kind(pt) == "band" else int(p.get("state", 0))), str(p.get("color", "")))


# The piece itself, not in the scene yet: for the kinds in `ahead_of` a worker may do it (main.warm_map). `land`: the hills under it.
# `key`: a ground piece's bend over them is kept under it (drape.gd); one being edited is bent anew each time.
# `whole`: a round's own copy of the building or the ground piece, finished: only what Creative adds to it is left to do.
func _made_node(p: Dictionary, land: Dictionary, key := "", whole: Node3D = null) -> Node3D:
	var n := Node3D.new()
	var t: String = p["type"]
	match t:
		"block", "cylinder":
			var size := MapData.vec(p["size"])
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var mi := MeshInstance3D.new()
			if t == "cylinder":
				var shape := CylinderShape3D.new()
				shape.radius = size.x / 2.0
				shape.height = size.y
				cs.shape = shape
				var mesh := CylinderMesh.new()
				mesh.top_radius = size.x / 2.0
				mesh.bottom_radius = size.x / 2.0
				mesh.height = size.y
				mi.mesh = mesh
			else:
				var shape := BoxShape3D.new()
				shape.size = size
				cs.shape = shape
				var mesh := BoxMesh.new()
				mesh.size = size
				mi.mesh = mesh
			mi.material_override = PropLib.mat(Color(p["color"]))
			body.add_child(cs)
			body.add_child(mi)
			n.add_child(body)
		"prop":
			var body := StaticBody3D.new()
			var pt := PropLib.scaled(PropLib.of_piece(p), p.get("scale", 1.0), int(p.get("hp", 0)))
			body.add_child(PropLib.make_visual(_prop_look(p)))
			var cs := CollisionShape3D.new()
			cs.shape = PropLib.make_shape(pt)
			cs.position.y = PropLib.height(pt) / 2.0
			body.add_child(cs)
			n.add_child(body)
		"model":
			var msc := MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
			Models.set_style(p)
			var row := Models.make_row(p["model"], msc, int(p.get("repeat", 1)), int(p.get("repeat2", 1)), int(p.get("look", 0)), false, MapData.rot_rad(p).y)
			Models.set_style({})
			if p.has("color"):
				if Models.is_rug(p["model"]):
					Models.recolor(row, Color(p["color"]))
				else:
					Models.tint(row, Color(p["color"]), int(p.get("look", 0)))
			LightDim.apply_piece(row, p)   # (a lamp's Brightness: Dec 21)
			n.add_child(row)
			GroundMix.track(n, p)
			if p.get("lights", false):
				n.add_child(Models.car_lights(p["model"], msc))
		"ice":
			n.add_child(main.make_ice(p))
		"water":
			n.add_child(main.make_water(p))
		"ground" when whole != null:
			whole.transform = Transform3D.IDENTITY   # (it stands where `n` does)
			n.add_child(whole)
		"ground":
			var gbn := GroundBlock.from_piece(p, not land.is_empty())
			Drape.ground(gbn, Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"])), land, key)
			n.add_child(gbn)
		"building" when whole != null:
			var big := MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
			var fits: bool = "made_at" in whole   # (made anew by its script whenever it gets another size (fitted.gd), so it never stands here in any but its own)
			whole.transform = Transform3D(Basis.from_scale(big), Vector3.ZERO)
			HollowBuildings.Plants.pickable(whole)
			if (not fits or big == Vector3.ONE) and p.keys().all(func(k: String) -> bool: return k in PLAIN_KEYS or k in main.MapCache.UNSEEN):   # (with a sign or its flames switched off already it is smaller: `unit_size` makes one if it is asked)
				_note_unit_size(p, whole)
			n.add_child(whole)
			_more_sections(n, p, whole)
		"building":
			var hbn := HollowBuildings.make(p["kind"], int(p.get("look", 0)), p.get("sign"))   # (the shop's own name)
			HollowBuildings.Plants.pickable(hbn)   # (walk-through plants can still be clicked here)
			_note_unit_size(p, hbn)
			if p.has("size"):
				hbn.scale = MapData.vec(p["size"])   # (gates, trees and signs can be resized)
			if p.has("color") and p["kind"] in HollowBuildings.CURBS:
				Models.tint(hbn, Color(p["color"]), int(p.get("look", 0)))
			elif p.has("color") and p["kind"] in HollowBuildings.PLAYGROUND:
				HollowBuildings.Playground.paint(hbn, Color(p["color"]))
			elif p.has("color") and p["kind"] in HollowBuildings.RIDES:
				HollowBuildings.Rides.recolor(hbn, Color(p["color"]))
			elif p.has("color") and p["kind"] in ["disco_ball", "disco_ball_stand"]:
				HollowBuildings.Disco.recolor(hbn, Color(p["color"]))   # (the light's colour)
			elif p.has("color") and PropLib.ChoirColors.label(p["kind"], int(p.get("look", 0))) != "":   # (Dec 28; the signs: Dec 29)
				HollowBuildings.ChoirPieces.paint(hbn, p["kind"], int(p.get("look", 0)), Color(p["color"]))
			if p.get("still", false) == true and p["kind"] in HollowBuildings.RIDES:
				HollowBuildings.Rides.set_still(hbn, true)   # (the "Turning" box off)
			if p.get("dry", false) == true and p["kind"] in HollowBuildings.FOUNTAINS:
				HollowBuildings.Playground.set_flowing(hbn, false)   # (the "Flowing" box off)
			if p["kind"] == "darkhouse":
				HollowBuildings.Darkhouse.set_beam(hbn, p.get("beam", "dark"))   # (the "Flames" box: Dec 15)
				HollowBuildings.Darkhouse.set_gloom(hbn, p.get("gloom", false) == true, true)   # (its "Drinks daylight" box: Dec 22)
			if p["kind"] == "dance_floor":
				hbn.set_tempo(int(p.get("tempo", HollowBuildings.DanceFloor.TEMPO)))   # (its Speed slider: Dec 21)
			if p.has("fire"):
				HollowBuildings.Firepit.set_fire(hbn, p["fire"])   # (its Fire row: Dec 22)
			if HollowBuildings.is_of(p["kind"], "HotTub"):
				HollowBuildings.HotTub.set_up(hbn, p)   # (its three rows: Dec 25)
			if HollowBuildings.is_of(p["kind"], "Blankets"):
				HollowBuildings.Blankets.set_up(hbn, p)   # (its Lies row: Dec 27)
			if HollowBuildings.is_of(p["kind"], "Stickers"):
				HollowBuildings.Stickers.set_up(hbn, p)   # (its words and picture: Dec 27)
			if p["kind"] == "resort_pool":
				load("res://scripts/resort_hotel_pool.gd").set_up(hbn, p)   # (its two boxes: Dec 25)
			LightDim.apply_piece(hbn, p)   # (a lamp's Brightness: Dec 21)
			n.add_child(hbn)
			_more_sections(n, p, hbn)
		"sidewalk":
			n.add_child(GroundBlock.make("sidewalk", MapData.vec(p["size"])))
		"window":
			n.add_child(Decor.make_window(p))
			var wsz := MapData.vec(p["size"])
			_add_pick_box(n, Vector3(wsz.x, wsz.y, 0.1), -wsz.y / 2.0)
		"light":
			n.add_child(main.make_lamp(p, Vector3.ZERO))
			_add_pick_box(n, Vector3(0.5, 0.5, 0.5), -0.25)
		"effect":
			n.add_child(MapFx.make(p, true))
			_add_pick_box(n, Vector3(0.5, 0.5, 0.5), -0.25)
			var fx_tag := n.find_child("Tag", true, false) as Label3D
			if fx_tag != null:
				fx_tag.visible = effect_names   # (RL 27 note 2: names on or off)
		"portal":
			var pr := float(p.get("radius", 1.2))
			n.add_child(Portal.make(p))
			_add_pick_box(n, Vector3(pr * 2.0, pr * 2.0, 0.3), -pr)
		"bouncy", "bouncy_once", "bouncy_super":
			var b := Bouncy.new()
			b.one_use = t == "bouncy_once"
			b.super_bouncy = t == "bouncy_super"
			b.skin = int(p.get("look", 0))
			b.build()
			n.add_child(b)
		"shrine":
			var sh := Shrine.new()
			sh.build()
			n.add_child(sh)
			_add_pick_box(n, Vector3(3.2, 2.0, 3.2))
		"angel_spawn", "demon_spawn":
			_add_marker(n, t == "angel_spawn")
	if t == "building" and str(p["kind"]) in ["wet_street", "light_string", "leaf_fall", "dry_grass", "beach_foam"]:   # (nothing solid in them to click)
		_add_pick_box(n, HollowBuildings.size(p["kind"]) * (MapData.vec(p["size"]) if p.has("size") else Vector3.ONE))
	HollowBuildings.Plants.pickable(n)   # (bushes and water plants too: brush.gd leaves them no body to click)
	if t in ["building", "model"] and not _felt(n):
		_add_feel(n)
	return n


# Its size in meters at scale 1 (asked before it is resized).
func _note_unit_size(p: Dictionary, hbn: Node3D) -> void:
	var ukey := "%s|%d" % [p["kind"], int(p.get("look", 0))]
	if not _unit_sizes.has(ukey):
		_unit_sizes[ukey] = _box_in(hbn).size


# A lava moat pulled longer: sections end to end, as main.gd builds them (Dec 15).
func _more_sections(n: Node3D, p: Dictionary, first: Node3D) -> void:
	for k in range(1, int(p.get("repeat", 1)) if p["kind"] == "lava_moat" else 1):
		var more := HollowBuildings.make(p["kind"], int(p.get("look", 0)))
		more.scale = first.scale
		more.position = Vector3(HollowBuildings.BoneBridge.SEC * first.scale.x * k, 0, 0)
		n.add_child(more)


# Has it anything the mouse can feel? A poster, a museum label, a carpet and a table tennis net are nothing solid in a game, and once
# placed they could never be selected again (Sara, Dec 29).
func _felt(n: Node) -> bool:
	for c in n.get_children():
		if c is CollisionObject3D and not c is Area3D and (c as CollisionObject3D).collision_layer & 1 != 0 and c.get_children().any(func(s: Node) -> bool: return s is CollisionShape3D and s.shape != null):
			return true
		if _felt(c):
			return true
	return false


# ...so here they get a body round what one sees of them. "soft": what is placed, dragged or dropped goes on through it, as it would in a game.
func _add_feel(n: Node3D) -> void:
	var box := _box_in(n)
	if not box.has_volume() and box.size == Vector3.ZERO:
		return
	var mid := box.get_center()
	box.size = box.size.max(Vector3.ONE * 0.04)
	_add_pick_box(n, box.size, mid.y - box.size.y * 0.5)
	var body := n.get_child(-1) as StaticBody3D
	body.position = Vector3(mid.x, 0.0, mid.z)
	body.set_meta("soft", true)
	n.set_meta("feel", true)


# ...and into the scene, as piece number `i`.
func _put_node(n: Node3D, p: Dictionary, i: int) -> Node3D:
	var t: String = p["type"]
	n.set_meta("piece_index", i)
	root.add_child(n)
	if t in ["building", "model"]:
		_wet_changed()
	n.position = MapData.vec(p["pos"])
	if t in ROTATES:
		n.rotation = MapData.rot_rad(p)
	n.set_meta("made", JSON.stringify(p))   # (_rebuild_changed)
	n.set_meta("made_at", n.transform)
	if t == "ground":
		n.set_meta("land", map["terrain"])
		if GroundBlock.kind_of(p) == "border_trees":
			n.set_meta("snowed", map.has("snowed"))
			if map.has("snowed"):
				main.graphics.SnowedLook.cover(n)   # (white, as main.load_map makes it)
	if t in ["model", "building"]:
		n.set_meta("festive", Models.festive)
	_boxes[i] = _local_box(n)
	PowerLinks.show_start(n, p)
	if p.get("locked", false) == true:
		_locks_changed()
	return n


# Something to click on, for pieces that are mostly air.
# The Look list: a structure's wear (weathered, mossy...) or a window picture's room.
var _looks_for := ""


func _fill_looks(t: String) -> void:
	var kind := t if t in ["window", "bouncy", "bouncy_once", "bouncy_super", "ground", "building"] else "model"
	if kind == "building":
		kind = "building:" + str(piece(selected).get("kind", ""))   # (each kind's own names: HollowBuildings.look_names)
	if kind == "model" and load("res://scripts/refined_trees.gd").BUILDERS.has(str(piece(selected).get("model", ""))):
		kind = "model_tree"   # (cut and dead trees: tree looks, not wear)
	elif kind == "model" and load("res://scripts/refined_city.gd").PIECES.has(str(piece(selected).get("model", ""))) and not piece(selected).has("color"):
		kind = "model_road"   # (the street pieces wear only their own marks: no choice, until a color brings the wear with it: Models.tint)
	if kind == _looks_for:
		return
	_looks_for = kind
	_look_pick.clear()
	var names: Array = Models.LOOK_NAMES
	match kind:
		"window": names = Decor.WINDOW_LOOKS
		"bouncy": names = Bouncy.skin_names("metal")
		"bouncy_once": names = Bouncy.skin_names("wood")
		"bouncy_super": names = Bouncy.skin_names("super")
		"ground": names = GroundBlock.KINDS.values()
		"model_tree": names = load("res://scripts/refined_trees.gd").LOOK_NAMES
		"model_road": names = []
		_:
			if kind.begins_with("building:"):
				# (Ted, Dec 14: what each look IS, "Cream, green shutters", "Hellish: Soul Exchange"..., not "Colors 1..4";
				# the table is building_looks.gd, and a kind it doesn't know still says "Colors 1..4")
				names = HollowBuildings.look_names(kind.substr(9))
	for ln in names:
		_look_pick.add_item(ln)


# A wet street mirrors the lights placed round it (wet_street.gd): looked up again once a change is done.
var _wet_due := false

func _wet_changed() -> void:
	if not _wet_due and is_inside_tree() and get_tree().has_group("wet_street"):
		_wet_due = true
		_light_wet.call_deferred()


func _light_wet() -> void:
	_wet_due = false
	if is_instance_valid(root):
		HollowBuildings.WetStreet.light_up(root, map["pieces"], main.graphics.quality == 0)


func _add_pick_box(n: Node3D, size: Vector3, y_from := 0.0) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position.y = size.y / 2.0 + y_from
	body.add_child(cs)
	n.add_child(body)


# Where each team starts (Creative only): angels a golden circle under a soft beam of light with a
# halo floating in it, demons a scorched circle with a glowing red star and a pair of horns above.
func _add_marker(n: Node3D, angel: bool) -> void:
	var color := Color(1.0, 0.85, 0.35) if angel else Color(0.95, 0.18, 0.1)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = color
	glow.emission_enabled = true
	glow.emission = color
	glow.emission_energy_multiplier = 1.8
	# the circle on the ground
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.25
	dm.bottom_radius = 1.25
	dm.height = 0.03
	disc.mesh = dm
	# (Nov 26: a painted circle instead of a flat one: rays of light and a ring of runes for the angels,
	# scorched, cracked ground glowing like embers for the demons)
	var floor_m := ShaderMaterial.new()
	floor_m.shader = _marker_floor_shader()
	floor_m.set_shader_parameter("angel", angel)
	floor_m.set_shader_parameter("tint", color)
	disc.material_override = floor_m
	disc.position.y = 0.02
	n.add_child(disc)
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.rings = 32   # (Godot's default 64 x 32 is ~4000 triangles; Nov 26 audit)
	rm.ring_segments = 12
	rm.inner_radius = 1.18
	rm.outer_radius = 1.3
	ring.mesh = rm
	ring.material_override = glow
	ring.scale.y = 0.3
	ring.position.y = 0.04
	n.add_child(ring)
	# The parts that float above the circle (the halo and wings, the horns) bob gently up and down (Sara, Nov 28):
	# they hang on this, and _process moves everything in the group.
	var floaty := Node3D.new()
	floaty.add_to_group("start_floater")
	n.add_child(floaty)
	if angel:
		# a soft beam of light
		var beam := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.75
		bm.bottom_radius = 1.15
		bm.height = 4.5
		bm.cap_top = false
		bm.cap_bottom = false
		beam.mesh = bm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(1.0, 0.93, 0.7, 0.14)
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = bmat
		beam.position.y = 2.25
		n.add_child(beam)
		var halo := MeshInstance3D.new()
		var hm := TorusMesh.new()
		hm.rings = 32   # (Godot's default 64 x 32 is ~4000 triangles; Nov 26 audit)
		hm.ring_segments = 12
		hm.inner_radius = 0.32
		hm.outer_radius = 0.42
		halo.mesh = hm
		halo.material_override = glow
		halo.position.y = 2.0
		halo.rotation.x = 0.25
		floaty.add_child(halo)
		# real feathered wings either side of the halo (Ted, Nov 26: they were "single rectangles"), the same
		# wings the angels wear, folded up a little like they're about to take off
		for side in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			wing.mesh = Characters._angel_wing_mesh(side)
			wing.material_override = Characters._angel_mat("natural")
			wing.position = Vector3(0.32 * side, 1.95, 0)
			wing.scale = Vector3.ONE * 0.95
			wing.rotation = Vector3(0.0, -0.3 * side, 0.3 * side)
			floaty.add_child(wing)
	else:
		# a five-pointed star in the circle, drawn in glowing red lines
		var pts := []
		for k in 5:
			var a := TAU * k / 5.0 - PI / 2.0
			pts.append(Vector3(cos(a), 0.05, sin(a)) * 1.1)
		for k in 5:
			var p0: Vector3 = pts[k]
			var p1: Vector3 = pts[(k + 2) % 5]
			var line := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(p0.distance_to(p1), 0.02, 0.06)
			line.mesh = lm
			line.material_override = glow
			line.position = (p0 + p1) * 0.5
			line.rotation.y = -atan2(p1.z - p0.z, p1.x - p0.x)
			n.add_child(line)
		# a pair of the demons' own devil horns above (Ted, Nov 26: the old cones). No eyes under them any more
		# (Sara, Nov 28: "remove the eyeballs from the demon start position").
		var horns := HornCrowns.make("horns", 0.0)
		horns.position = Vector3(0, 1.85, 0)
		horns.scale = Vector3.ONE * 1.2
		floaty.add_child(horns)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 0.8
	light.omni_range = 3.5
	light.position.y = 1.0
	n.add_child(light)
	var tag := Label3D.new()
	tag.text = "ANGELS START HERE" if angel else "DEMONS START HERE"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 40
	tag.outline_size = 8
	tag.pixel_size = 0.01
	tag.modulate = color.lightened(0.3)
	tag.position.y = 2.9
	n.add_child(tag)
	_add_pick_box(n, Vector3(1.2, 2.0, 1.2))


static var _marker_shader: Shader


static func _marker_floor_shader() -> Shader:
	if _marker_shader == null:
		_marker_shader = Shader.new()
		_marker_shader.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded;
uniform bool angel = true;
uniform vec3 tint : source_color;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = lp.xz / 1.25;            // -1 .. 1 across the circle
	float r = length(p);
	float a = atan(p.y, p.x);
	if (r > 1.0) { discard; }
	vec3 col;
	float alpha;
	if (angel) {
		// soft light, slowly turning rays, and a ring of little rune marks
		float rays = 0.5 + 0.5 * sin(a * 12.0 + TIME * 0.4);
		float ring = smoothstep(0.03, 0.0, abs(r - 0.82));
		float runes = step(0.5, fract(a * 24.0 / 6.28318 + TIME * 0.05)) * smoothstep(0.05, 0.0, abs(r - 0.9)) * step(0.3, n2(vec2(floor(a * 24.0 / 6.28318 + TIME * 0.05), 3.0)) );
		col = mix(vec3(1.0, 0.97, 0.88), tint, 0.4 + 0.3 * rays) * (1.2 + ring * 1.5 + runes * 1.2);
		alpha = (0.18 + 0.18 * rays * (1.0 - r)) * (1.0 - smoothstep(0.85, 1.0, r)) + ring * 0.7 + runes * 0.6;
	} else {
		// scorched earth: dark char, cracks glowing hot and pulsing
		float n = n2(p * 6.0) * 0.6 + n2(p * 14.0) * 0.4;
		float crack = 1.0 - smoothstep(0.0, 0.05, abs(n2(p * 5.0 + 4.0) - 0.5));
		crack *= smoothstep(1.0, 0.3, r);
		float pulse = 0.75 + 0.25 * sin(TIME * 2.0 + n * 6.0);
		col = mix(vec3(0.05, 0.02, 0.015) * (0.6 + n), tint * 2.5 * pulse, crack);
		alpha = (0.85 - 0.35 * smoothstep(0.7, 1.0, r)) * (0.7 + 0.3 * n) + crack * 0.3;
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
"""
	return _marker_shader


# The piece's size in its own space, from what it looks like.
func _local_box(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var inv := n.global_transform.affine_inverse()
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if mi.mesh == null or not mi.visible:
			continue
		var b: AABB = (inv * mi.global_transform) * mi.get_aabb()
		if mi.has_meta("cloud"):   # (a cloud on a slope is drawn in a bigger box than it is)
			var cs: Vector3 = mi.get_meta("cloud")[1]
			b = (inv * mi.global_transform) * AABB(Vector3(-cs.x * 0.5, -mi.position.y, -cs.z * 0.5), cs)
		box = b if first else box.merge(b)
		first = false
	if first:
		box = AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	return box


# What `top` looks like, in its own space (meshes and MultiMeshes: a tree's leaves are those), before it is in the
# scene. Lights and labels don't count.
func _box_in(top: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for c in top.find_children("*", "", true, false):
		if not (c is MeshInstance3D or c is MultiMeshInstance3D) or not (c as Node3D).visible:
			continue
		var b: AABB = (c as VisualInstance3D).get_aabb()
		if b.size == Vector3.ZERO:
			continue
		var xf: Transform3D = (c as Node3D).transform
		var up := c.get_parent()
		while up != null and up != top:
			if up is Node3D:
				xf = (up as Node3D).transform * xf
			up = up.get_parent()
		b = xf * b
		box = b if first else box.merge(b)
		first = false
	return box if not first else AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)


# ---------------- changing the map (everything goes through these) ----------------

func piece(i: int) -> Dictionary:
	return map["pieces"][i]


# Remember how things were, for undo. Changes with the same tag close together
# (dragging a number, typing a name) count as one step.
func _begin_change(tag := "") -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if tag == "" or tag != _change_tag or now - _change_time > 1.0:
		_push_undo(JSON.stringify(map))
		_redo.clear()
		_redo_touched.clear()
		_redo_files.clear()
	_change_tag = tag
	_change_time = now
	dirty = true
	_confirm = ""
	_diary(tag)


# A line in the log for what was just done, so a crash in Creative leaves a trail to follow (Dec 21: one couldn't be
# traced). One a second at most, no map or player names; now and then how much memory is left.
# `always`: not held back by that second. A drag of the mouse says what it takes hold of, and what it lets go as BEFORE that
# is built (Dec 22: neither was noted, and a crash in one left the step before it as the last line).
var _diary_at := -10000       # msec
var _diary_mem_at := -1000000
var _diary_said := ""         # the last line, and the last memory left in MB (tests)
var _diary_free := 0


func _diary(tag := "", always := false) -> void:
	var ms := Time.get_ticks_msec()
	if not always and ms - _diary_at < 1000:
		return
	_diary_at = ms
	var what := placing
	if selected >= 0 and selected < map["pieces"].size() and (placing == "" or placing == COPY):
		var p := piece(selected)
		what = "%s %s" % [p["type"], p.get("model", p.get("prop", p.get("kind", GroundBlock.kind_of(p) if p["type"] == "ground" else "")))]
		if p.has("size"):
			what += ", size %.2v" % MapData.vec(p["size"])
		if always:
			what += ", at %.1v" % MapData.vec(p["pos"])
	_diary_said = "%s%s, %d pieces%s" % [(tag + ": ") if tag != "" else "", what if what != "" else "a change", map["pieces"].size(), (" + %d selected" % members.size()) if not members.is_empty() else ""]
	print("[creative] ", _diary_said)
	if ms - _diary_mem_at > 300000:
		_diary_mem_at = ms
		_diary_free = int(OS.get_memory_info().get("free", 0)) / 1048576   # ("available" counts the page file, and hardly moves)
		print("[creative] memory: graphics %d MB, free on the PC %d MB" % [int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576, _diary_free])


func _push_undo(text: String) -> void:
	_undo.append(text)
	_undo_touched.append({})
	_undo_files.append(_file)
	if _undo.size() > MAX_UNDO:
		_undo.pop_front()
		_undo_touched.pop_front()
		_undo_files.pop_front()


func _rand_tag() -> String:
	var chars := "abcdefghijkmnpqrstuvwxyz23456789"
	var t := ""
	for i in 4:
		t += chars[randi() % chars.length()]
	return t


func _new_id() -> String:
	_id_count += 1
	return "%s%d" % [_id_prefix, _id_count]


# A brand-new piece of this kind, standing at this spot (not added to the map).
func _new_piece(kind: String, at: Vector3) -> Dictionary:
	var p := {"type": kind, "pos": [at.x, at.y, at.z]}
	if kind.begins_with("prop:"):
		p = {"type": "prop", "prop": kind.substr(5), "pos": [at.x, at.y, at.z]}
	elif kind.begins_with("ground:"):
		p = {"type": "ground", "look": GroundBlock.KINDS.keys().find(kind.substr(7)), "size": [4.0, 0.3, 4.0], "pos": [at.x, at.y, at.z]}
		if GroundBlock.DEFAULT_SIZES.has(kind.substr(7)):   # (a lot: five stalls; spots: one; plain: a slab)
			var dsz: Vector3 = GroundBlock.DEFAULT_SIZES[kind.substr(7)]
			p["size"] = [dsz.x, dsz.y, dsz.z]
		if kind.substr(7) == GroundBlock.GrassGrowth.PRESET:
			p.merge({"look": 0, "grow": GroundBlock.GrassGrowth.KEMPT}, true)
	elif kind.begins_with("building:"):
		p = {"type": "building", "kind": kind.substr(9), "look": 3 if kind.substr(9) == "sign_speed" else 0, "pos": [at.x, at.y, at.z]}
	elif kind.begins_with("model:"):
		p = {"type": "model", "model": kind.substr(6), "pos": [at.x, at.y, at.z]}
	elif kind == "block":
		p["size"] = [4.0, 2.0, 4.0]
		p["pos"][1] = at.y + 1.0
		p["color"] = "#a09080"
	elif kind in ["ice", "water"]:
		p["size"] = [4.0, 0.06, 4.0]
		p["pos"][1] = at.y + 0.03
	elif kind == "portal":
		# (the first of a pair opens a new channel; the next one placed joins it, so two in a row are linked)
		var counts := {}
		for q in map["pieces"]:
			if q["type"] == "portal":
				counts[int(q.get("channel", 1))] = counts.get(int(q.get("channel", 1)), 0) + 1
		var ch := 1
		var lone := counts.keys().filter(func(c): return counts[c] == 1)
		if not lone.is_empty():
			ch = lone.max()
		else:
			while counts.has(ch):
				ch += 1
		p["channel"] = mini(ch, 50)
		p["radius"] = 1.2
		p["way"] = 0
		p["color"] = Portal.default_color(int(p["channel"]))
		p["pos"][1] = at.y + 1.3
	elif kind == "sidewalk":
		p["size"] = [2.0, 0.18, 6.0]
	elif kind == "window":
		p["size"] = [1.0, 1.4, 0.02]
		p["look"] = 0
		p["pos"][1] = at.y + 1.2
	elif kind == "effect":
		p["kind"] = _last_effect
		p["pos"][1] = at.y + 0.3
	elif kind == "light":
		p["pos"][1] = at.y + 0.4   # (right where you point: it was 2.5 m up, "way above the cursor")
		p["color"] = "#ffd9a0"
		p["range"] = 8.0
		p["energy"] = 1.5
	elif kind == "cylinder":
		p["size"] = [2.0, 3.0, 2.0]
		p["pos"][1] = at.y + 1.5
		p["color"] = "#8c8c99"
	var yaw := place_yaw
	if Fronts.has(kind):   # (its front to the builder, or its back to the wall)
		yaw = wrapf(yaw + Fronts.turn(kind, camera.global_basis, _wall), -180.0, 180.0)
	if p["type"] in ROTATES and yaw != 0.0:
		p["rot"] = [0.0, yaw, 0.0]
	if kind == _sticker_rows.KIND:
		p["rot"] = _sticker_rows.rot(place_yaw)
	return p


func place(kind: String, at: Vector3) -> int:
	if not _may_edit():
		return -1
	var p := _new_piece(kind, at)
	p["id"] = _new_id()
	if _is_painting(p):
		p.merge(_painting_last, true)   # (the next painting comes as the last one was chosen)
	if not _cloud_room([p]):
		return -1
	if kind in ONLY_ONE:
		for i in map["pieces"].size():
			if piece(i)["type"] == kind:
				if _claimed_by_other(piece_id(i)) != 0:
					_say("Someone else is working on that one right now.", 3.0)
					return -1
				_begin_change()
				piece(i)["pos"] = p["pos"]
				_refresh_piece(i)
				select(i)
				_say("A map has just one of those: moved it here.", 3.0)
				_after_change()
				return i
	if not _piece_room(1, [p]):
		return -1
	_begin_change()
	map["pieces"].append(_cleaned_piece(p))
	var i: int = map["pieces"].size() - 1
	nodes.append(_make_node(piece(i), i))
	select(i)
	_after_change()
	if _is_painting(piece(i)):
		_open_style_box.call_deferred()   # (Ted 3: choosing its size, frame and picture opens as it is placed)
	return i


var _painting_last := {}   # the size, frame and picture last chosen for a painting


# Is there room on the map for these pieces' walk-through clouds? Says so if not.
func _cloud_room(pieces: Array) -> bool:
	var more := MapData.clouds_in(pieces)
	if more == 0 or MapData.clouds_in(map["pieces"]) + more <= GroundBlock.CloudBank.MAX_PER_MAP:
		return true
	_say("A map can have %d walk-through clouds (they are hard work for a slow computer). Stretch one instead." % GroundBlock.CloudBank.MAX_PER_MAP, 5.0)
	return false


# Is there room for that many more pieces? A map is cut off at MapData.MAX_PIECES when it is saved or opened. Says so if not.
var _full := false   # (a pull ran out of room: said again when it is let go)


# (`what`: the pieces themselves)
func _piece_room(more: int, what := []) -> bool:
	if online and MapCost.too_heavy(map, what):   # (the others' games refuse one that is heavier)
		_full = true
		_say("This map is as heavy as it can be with others in it. Take something big out first: a floor of many tiles, a house, a wide piece of ground.", 5.0)
		return false
	if map["pieces"].size() + more <= MapData.MAX_PIECES:
		return true
	_full = true
	_say("A map can have %d pieces, and there is no room for %s. Take something out first." % [MapData.MAX_PIECES, "another" if more == 1 else "%d more" % more], 5.0)
	return false


# Run one piece through the same checks a loaded map gets.
func _cleaned_piece(p: Dictionary) -> Dictionary:
	var m := MapData.clean({"pieces": [p]})
	for q in m["pieces"]:
		if q["type"] == p["type"]:
			return q
	return m["pieces"][0]


# Creative's "Turning" / "Flowing" box (Ted, Dec 10): stored as the opposite, "still" / "dry": true, only when off.
func _set_moving(on: bool) -> void:
	if selected < 0:
		return
	if str(piece(selected).get("kind", "")) == "darkhouse":   # (the darkhouse's box is "Flames": key "beam", Dec 15)
		set_value(selected, "beam", "flame" if on else "dark")
		return
	var fk := str(piece(selected).get("kind", "")) in HollowBuildings.FOUNTAINS
	set_value(selected, "dry" if fk else "still", not on)


func set_value(i: int, key: String, value, tag := "") -> void:
	if i < 0 or i >= map["pieces"].size() or not _may_edit():
		return
	if key in LOCK_KEYS and (is_locked(i) or (i == selected and _locked_sel())):
		_sync_inspector()   # (the boxes go back to what it really is)
		return
	if key in ["round", "crop"] and piece(i).has("cells"):
		var less := _cleaned_piece(piece(i).merged({key: value}, true))
		var ls := MapData.vec(less["size"])
		var lc := float(less.get("cell", 1.0))
		if GroundBlock.Outline.bare(less, _grid_of(less, maxi(1, roundi(ls.x / lc)), maxi(1, roundi(ls.z / lc)))):
			_say("That would leave nothing of it: delete the block instead.", 3.0)
			_sync_inspector()
			return
	_begin_change(tag if tag != "" else "%d:%s" % [i, key])
	var p := piece(i)
	var foot := _stands_at(i) if key == "look" else INF
	if value is Vector3:
		p[key] = [snappedf(value.x, 0.001), snappedf(value.y, 0.001), snappedf(value.z, 0.001)]
	else:
		p[key] = value
	map["pieces"][i] = _cleaned_piece(p)
	if i == selected and outline.pulling:   # (the round corners' slider in hand: roughly until it is let go)
		_refresh_pulled(i)
	else:
		_refresh_piece(i)
	if foot < INF and _boxes.has(i):   # (another sign, higher or lower: it goes on standing)
		piece(i)["pos"][1] = snappedf(foot - (_boxes[i] as AABB).position.y, 0.001)
		_refresh_piece(i)
	if i == selected and key in SHARE_KEYS:
		# the same look / colour / light setting on every selected piece of the same kind
		for m in members:
			var q := piece(m)
			if q.is_empty() or q["type"] != p["type"]:
				continue
			q[key] = value
			map["pieces"][m] = _cleaned_piece(q)
			_refresh_piece(m)
	if i == selected:
		_sync_inspector()
	_after_change()


# The height of the floor a sign or a poster stands on by its lower edge, INF if it hangs or is anything else (its origin is its middle).
func _stands_at(i: int) -> float:
	var p := piece(i)
	if p.get("type") != "building" or not Fronts.from_middle(p["kind"]) or p.has("rot") and (p["rot"][0] != 0.0 or p["rot"][2] != 0.0) or is_locked(i) or not _boxes.has(i) or not is_instance_valid(nodes[i]):
		return INF
	var at := MapData.vec(p["pos"])
	var low := at.y + (_boxes[i] as AABB).position.y
	var from := (nodes[i] as Node3D).to_global(Vector3(0, 0, 0.05))   # (a hair in front, where a wall behind it isn't in the way)
	var q := PhysicsRayQueryParameters3D.create(from, Vector3(from.x, low - 0.02, from.z))
	q.exclude = _soft_bodies()
	var hit := root.get_world_3d().direct_space_state.intersect_ray(q)
	return low if not hit.is_empty() and absf((hit["position"] as Vector3).y - low) < 0.025 or hit.is_empty() and absf(low) < 0.025 else INF


# ---- Locked pieces (Sara, Dec 13: "after you place a structure it can be locked in place and not accidentally
# moved"). Piece key "locked" (MapData.clean keeps it, so building together shares it); only Creative reads it.

const LOCK_KEYS := ["pos", "rot", "size", "scale", "repeat", "repeat2", "crop"]


func is_locked(i: int) -> bool:
	return i >= 0 and i < map["pieces"].size() and piece(i).get("locked", false) == true


# The selection holds a locked piece: say so, and the caller leaves it be.
func _locked_sel(quiet := false) -> bool:
	if selected < 0:
		return false
	for i in [selected] + members:
		if is_locked(i):
			if not quiet:
				_say("Locked in place: press K (or untick Locked, top right) to move, turn, resize or delete it.", 3.0)
			return true
	return false


# Creative's Locked box: every selected piece locked or unlocked together.
func set_locked(on: bool) -> void:
	if selected < 0 or not _may_edit():
		return
	_begin_change()   # (each lock or unlock its own undo step: K twice in a second is two)
	for i in [selected] + members:
		var q := piece(i)
		if q.is_empty():
			continue
		if on:
			q["locked"] = true
		else:
			q.erase("locked")
		map["pieces"][i] = _cleaned_piece(q)
	_locks_changed()
	_sync_inspector()
	_after_change()


# K (Ted, Dec 15): lock the selection, or unlock it if any of it is locked.
func toggle_locked() -> void:
	if selected < 0 or not _may_edit():
		return
	var on := not _locked_sel(true)
	set_locked(on)
	var n := members.size() + 1
	var what := "the group" if piece(selected).has("group") and n > 1 else ("%d pieces" % n if n > 1 else piece_name(piece(selected)))
	_say(("Locked %s in place (K unlocks)." if on else "Unlocked %s: it can be moved again.") % what, 3.0)


# The lock marks (EditorLocks) and the direction lines (EditorAxes) are made again on their next turn.
func _locks_changed() -> void:
	if _lock_marks != null:
		_lock_marks.dirty = true
		_axes.dirty = true


# How many of the selected pieces are locked.
func _locked_count() -> int:
	var n := 0
	for i in [selected] + members:
		if is_locked(i):
			n += 1
	return n


# Move every other selected piece by `delta` (they keep their places relative to the main one).
func _shift_members(delta: Vector3) -> void:
	for m in members:
		var q := piece(m)
		if q.is_empty():
			continue
		var np := MapData.vec(q["pos"]) + delta
		q["pos"] = [snappedf(np.x, 0.001), snappedf(np.y, 0.001), snappedf(np.z, 0.001)]
		if m < nodes.size() and is_instance_valid(nodes[m]):
			nodes[m].position = np


func delete_selected() -> void:
	if selected < 0 or not _may_edit() or _locked_sel():
		return
	var t: String = piece(selected)["type"]
	if t in ["angel_spawn", "demon_spawn"] and members.is_empty():
		_say("Every map needs an angel start and a demon start: move it instead.", 4.0)
		return
	_begin_change()
	var gone: Array = [selected] + members
	gone = gone.filter(func(k): return not piece(k)["type"] in ["angel_spawn", "demon_spawn"])
	gone.sort()
	gone.reverse()
	for k in gone:
		map["pieces"].remove_at(k)
	_rebuild_changed()
	select(-1)
	_after_change()
	if gone.size() > 1:
		_say("Removed %d pieces." % gone.size(), 2.5)


func duplicate_selected() -> int:
	if selected < 0 or not _may_edit():
		return -1
	var p: Dictionary = piece(selected).duplicate(true)
	if p["type"] in ONLY_ONE:
		_say("A map has just one of those.", 3.0)
		return -1
	var twins := ([selected] + members).map(func(m: int) -> Dictionary: return piece(m))
	if not _cloud_room(twins) or not _piece_room(twins.size(), twins):
		return -1
	_begin_change()
	var others: Array = []
	var new_groups := {}
	for src in [selected] + members:
		var q: Dictionary = piece(src).duplicate(true)
		if q["type"] in ONLY_ONE:
			continue
		q["pos"] = [q["pos"][0] + grid * 2.0, q["pos"][1], q["pos"][2] + grid * 2.0]
		q["id"] = _new_id()
		q.erase("locked")   # (a copy starts unlocked)
		if q.has("group"):   # (a copied group is a new group of its own)
			if not new_groups.has(q["group"]):
				new_groups[q["group"]] = "g" + _rand_tag()
			q["group"] = new_groups[q["group"]]
		map["pieces"].append(q)
		var k: int = map["pieces"].size() - 1
		nodes.append(_make_node(piece(k), k))
		others.append(k)
	if others.is_empty():
		_say("A map has just one of those.", 3.0)
		return -1
	PowerLinks.after_copy(map, others)   # (a linked set copied whole gets a link of its own)
	var i: int = others.pop_front()
	select(i, true)
	members = others
	_sync_inspector()
	_after_change()
	return i


# Ctrl + G: the selected pieces become a group (clicking one selects them all). Ctrl + Shift + G undoes it.
func group_selected() -> void:
	if selected < 0 or members.is_empty() or not _may_edit():
		_say("Select two or more pieces first (Ctrl + click adds pieces).", 3.0)
		return
	_begin_change()
	_put_in_group([selected] + members, "g" + _rand_tag())
	_after_change()
	_sync_inspector()
	_say("Grouped %d pieces: clicking any of them selects them all. (Alt + click picks just one; Ctrl + Shift + G ungroups.)" % (members.size() + 1), 5.0)


func _put_in_group(which: Array, gid: String) -> void:
	for k in which:
		var q := piece(k)
		q["group"] = gid
		map["pieces"][k] = _cleaned_piece(q)


func ungroup_selected() -> void:
	if selected < 0 or not _may_edit():
		return
	_begin_change()
	var n := 0
	for k in [selected] + members:
		var q := piece(k)
		if q.has("group"):
			q.erase("group")
			map["pieces"][k] = _cleaned_piece(q)
			n += 1
	_after_change()
	_sync_inspector()
	_say("Ungrouped %d pieces (they stay selected for now)." % n if n > 0 else "Those aren't grouped.", 3.0)


# Ctrl + click: add a piece to the selection, or take it out.
func toggle_member(i: int) -> void:
	if i < 0:
		return
	if selected < 0:
		select(i)
		return
	if online and _claimed_by_other(piece_id(i)) != 0:
		_say("Someone else is working on that one.", 2.5)
		return
	var add := [i] + _group_mates(i)
	if i == selected or members.has(i):
		for k in add:
			members.erase(k)
		if i == selected:
			if members.is_empty():
				select(-1)
				return
			var nxt: int = members.pop_front()
			var rest := members.duplicate()
			select(nxt, true)
			members = rest
	else:
		for k in add:
			if k != selected and not members.has(k):
				members.append(k)
	_sync_inspector()
	_say("%d pieces selected. (Ctrl + G to group them for good.)" % (members.size() + 1), 3.0)


func _group_mates(i: int) -> Array:
	var out := []
	var g = piece(i).get("group")
	if g == null:
		return out
	for k in map["pieces"].size():
		if k != i and map["pieces"][k].get("group") == g and (not online or _claimed_by_other(piece_id(k)) == 0):
			out.append(k)
	return out


func undo() -> void:
	if not _may_edit():
		return
	if _undo.is_empty():
		_say("Nothing to undo.", 2.0)
		return
	_end_drag(true)
	if _undo.is_empty():
		return
	var touched: Dictionary = _undo_touched.pop_back()
	_redo.append(JSON.stringify(map))
	_redo_touched.append(touched)
	_redo_files.append(_file)
	var other := _back_to_file(_undo_files.pop_back())
	_restore(_undo.pop_back(), touched)
	_say("Undone." if not other else "Undone: back to \"%s\"." % map["name"], 1.5 if not other else 4.0)


func redo() -> void:
	if not _may_edit():
		return
	if _redo.is_empty():
		_say("Nothing to redo.", 2.0)
		return
	_end_drag(true)
	if _redo.is_empty():
		return
	var touched: Dictionary = _redo_touched.pop_back()
	_undo.append(JSON.stringify(map))
	_undo_touched.append(touched)
	_undo_files.append(_file)
	var other := _back_to_file(_redo_files.pop_back())
	_restore(_redo.pop_back(), touched)
	_say("Redone." if not other else "Redone: back to \"%s\"." % map["name"], 1.5 if not other else 4.0)


# Open and New map: the map before goes on having its file, for an undo that brings it back.
func _next_file() -> void:
	_files[_file] = [path, _disk_sig, shared_save, _behind]
	_file = _files.size()


# Undo and redo past an Open or a New map: the map coming back is saved in its own file again, not in the other one's.
func _back_to_file(which: int) -> bool:
	if which == _file:
		return false   # (saved since, under another name perhaps: that is still its file)
	_files[_file] = [path, _disk_sig, shared_save, _behind]
	_file = which
	var its: Array = _files[which]
	path = its[0]
	_disk_sig = its[1]
	shared_save = its[2]
	_behind = its[3]
	_hold(path)
	return true


# The settings the ground, the walls and what is past them are made from (_rebuild_ground).
const GROUND_KEYS := ["size", "outline", "ground_color", "wall_color", "terrain", "backdrop", "weather", "snowed", "mood", "time", "cycle"]


# Online, undo only puts back the things we changed in that step (touched), leaving everyone else's work alone.
func _restore(text: String, touched := {}) -> void:
	var was_ground := GROUND_KEYS.map(func(k: String): return map.get(k))
	if online:
		_restore_parts(MapData.clean(JSON.parse_string(text)), touched)
		return
	map = MapData.clean(JSON.parse_string(text))
	_change_tag = ""
	dirty = true
	var keep := selected if selected < map["pieces"].size() else -1
	_rebuild_changed()
	if GROUND_KEYS.map(func(k: String): return map.get(k)) != was_ground:
		_rebuild_ground()
	_sync_settings()
	select(keep)


func set_setting(key: String, value) -> void:
	if map.get(key) == value or not _may_edit():
		return
	_begin_change("setting:" + key)
	map[key] = value
	map = MapData.clean(map)
	if key == "sky":
		_sync_settings()
	if key == "size" and not map["terrain"].is_empty():
		# (template hills are made again to fit, from the same seed; hand-shaped land is kept and carried on past
		# its old edge. Whatever stands on it moves with it.)
		var tt: Dictionary = map["terrain"]
		_move_onto_terrain(Terrain.resample(tt, float(map["size"])) if tt.get("shaped", false) else Terrain.generate(str(tt["biome"]), float(map["size"]), int(tt.get("seed", 1))))
		_rebuild_all()
	if key in ["size", "outline", "ground_color", "wall_color", "time", "weather", "cycle", "backdrop"]:
		_rebuild_ground()
		_relight()
	_after_change()
	if key == "size":
		_sync_size_note()
		if MapData.too_big(float(map["size"])) != "":
			_say(MapData.too_big(float(map["size"])), 7.0)


# ---------------- selecting ----------------

func select(i: int, keep_members := false) -> void:
	if not keep_members:
		members.clear()
	if online and i >= 0 and i < map["pieces"].size():
		var who := _claimed_by_other(piece_id(i))
		if who != 0 or not can_edit:
			if who != 0:
				_say("%s is working on that one." % builders.get(who, {}).get("name", "Someone"), 3.0)
			i = -1
	selected = i if i >= 0 and i < map["pieces"].size() else -1
	if online:
		var want := piece_id(selected) if selected >= 0 else ""
		if want != _my_claim:
			_my_claim = want
			main.net.build_claim(want)
	if not keep_members and selected >= 0 and not Input.is_key_pressed(KEY_ALT):
		members = _group_mates(selected)
	_sync_inspector()


func _piece_under(screen_pos: Vector2) -> int:
	var hit := _ray_hit(screen_pos, true)
	if hit.is_empty():
		return -1
	var n = hit["collider"]
	while n != null and n != root:
		if n.has_meta("piece_index"):
			return n.get_meta("piece_index")
		n = n.get_parent()
	return -1


func _ray_hit(screen_pos: Vector2, pieces_only := false) -> Dictionary:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 500.0)
	q.collide_with_areas = false
	q.collision_mask = 1 | HollowBuildings.VolleyNet.Play.NET_LAYER
	var space := root.get_world_3d().direct_space_state
	var soft := {}
	for _i in 8:
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return soft
		q.exclude = q.exclude + [hit["rid"]]
		if _is_soft(hit["collider"]):
			# (what is placed goes through foam and clouds. And a click on something standing in one picks that, not the
			# cloud round it: as long as it stands up in it, for the floor under a cloud isn't what was meant)
			if pieces_only and soft.is_empty():
				soft = hit
			continue
		if pieces_only and not soft.is_empty():
			return hit if _is_piece(hit["collider"]) and _stands_in(hit["position"], soft["collider"]) else soft
		if not pieces_only or _is_piece(hit["collider"]):
			return hit
	return soft


# Foam and clouds: nothing is placed on them, and nothing dropped lands on them (GroundBlock.SOFT). Water one wades in too:
# it goes down onto the bed.
func _is_soft(n) -> bool:
	return n is Node and (n as Node).has_meta("soft")


func _stands_in(at: Vector3, body: Node3D) -> bool:
	if body.get_parent().has_method("under"):   # (water one wades in: water_deep.gd)
		var deep: float = body.get_parent().under(at)
		return deep > 0.0 and deep < body.get_parent().depth - 0.05
	var cs := body.get_child(0) as CollisionShape3D
	if not cs.shape is BoxShape3D:   # (a blanket hanging over something: Dec 27)
		return false
	var half: Vector3 = (cs.shape as BoxShape3D).size * 0.5
	var l := cs.to_local(at)
	return absf(l.x) < half.x and absf(l.z) < half.z and l.y < half.y and l.y > -half.y + 0.05


func _soft_bodies() -> Array:
	var out := []
	var soft := GroundBlock.SOFT.map(func(k: String) -> int: return GroundBlock.KINDS.keys().find(k))
	for i in mini(nodes.size(), map["pieces"].size()):   # (asked at every move of the mouse: only the foam and clouds are looked into)
		var p := piece(i)
		var n = nodes[i]
		if ((p["type"] == "ground" and int(p.get("look", 0)) in soft) or (p["type"] == "water" and p.get("wade", false) == true) or (p["type"] == "building" and p["kind"] in ["blanket", "sticker"]) or (is_instance_valid(n) and (n as Node).has_meta("feel"))) and is_instance_valid(n):
			for b in (n as Node).find_children("*", "StaticBody3D", true, false):
				if b.has_meta("soft") or b.has_meta("pick_only"):
					out.append((b as StaticBody3D).get_rid())
	return out


func _is_piece(n) -> bool:
	while n != null and n != root:
		if n is Node and n.has_meta("piece_index"):
			return true
		n = n.get_parent()
	return false


# Where a click lands: on top of whatever's under the mouse, or the ground plane.
func _place_point(screen_pos: Vector2) -> Vector3:
	_wall = Vector3.ZERO
	if placing == _sticker_rows.KIND:   # (flat on what one sees there: Dec 27)
		return _sticker_rows.spot(self, camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))
	var hit := _ray_hit(screen_pos)
	var p: Vector3
	if not hit.is_empty():
		p = hit["position"] - Vector3.UP * _from_top(placing.trim_prefix("prop:"), 1.0, hit["normal"])
	else:
		var from := camera.project_ray_origin(screen_pos)
		var dir := camera.project_ray_normal(screen_pos)
		var g = Plane(Vector3.UP, 0.0).intersects_ray(from, dir)
		p = g if g != null else from + dir * 10.0
	if _snap_on():
		p.x = snappedf(p.x, grid)
		p.z = snappedf(p.z, grid)
	if not hit.is_empty() and Fronts.hangs(placing):
		_wall = Fronts.wall(hit["normal"])
		if _wall != Vector3.ZERO:   # (its back on the wall, wherever the grid is)
			p += _wall * (_wall.dot(hit["position"] - p) + _back_of(placing))
	if Fronts.from_middle(placing):
		p.y = _clear_of(p, _span_of(placing), hit.get("normal", Vector3.UP), _wall)
	return p


# Where a thing whose origin isn't at its foot (a sign's is its middle, a disco ball's its top) goes, so that nothing of it is in what it is
# put on: standing on a floor, against the underside of a ceiling, and on a wall as pointed at, but no lower than the floor below it.
func _clear_of(p: Vector3, span: Vector2, normal: Vector3, wall: Vector3) -> float:
	if wall == Vector3.ZERO:
		return p.y - (span.y if normal.y < -0.3 else span.x)
	var from := p + wall * 0.05
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * minf(span.x, -0.01))
	q.exclude = _soft_bodies()
	var floor_hit := root.get_world_3d().direct_space_state.intersect_ray(q)
	return p.y if floor_hit.is_empty() else (floor_hit["position"] as Vector3).y - span.x


var _spans := {}   # kind -> x: how far its lowest point is above its origin (less than 0: below), y: its highest


func _span_of(kind: String) -> Vector2:
	if not _spans.has(kind):
		var n := _make_node(_new_piece(kind, Vector3.ZERO), -1)
		_boxes.erase(-1)
		var box := _box_in(n)
		_spans[kind] = Vector2(box.position.y, box.end.y)
		n.free()
	return _spans[kind]


# How far a thing that hangs on a wall has its back behind its middle (measured on one, once).
func _back_of(kind: String) -> float:
	if not _hang_back.has(kind):
		var n := _make_node(_new_piece(kind, Vector3.ZERO), -1)
		_boxes.erase(-1)
		_hang_back[kind] = Fronts.depth_behind(n)
		n.free()
	return _hang_back[kind]


# What hangs by its top (town_props.gd BY_ITS_TOP: the beehive on a stem) goes with it against the underside of a branch, a beam
# or a ceiling the mouse is on: how far below that point it is placed. 0 for everything else, and on top of things.
func _from_top(prop: String, size: float, normal: Vector3) -> float:
	if normal.y > -0.3 or not PropLib.base_type(prop) in PropLib.TownProps.BY_ITS_TOP:
		return 0.0
	return PropLib.height(PropLib.base_type(prop)) * size


# ---------------- move / rotate / resize ----------------

func begin(kind: String) -> void:
	if not _may_edit():
		return
	if kind == "extend" and drag == "":
		_ext_axis = 0
		_ext_side = 1
	_corner_id = ""
	_bend_id = ""
	var by_key := kind == "extend"
	if selected < 0:
		_say("Select a piece first (click it).", 2.0)
		return
	if _locked_sel():
		return
	var t: String = piece(selected)["type"]
	if kind == "rotate" and not t in ROTATES:
		_say("That always sits upright.", 2.0)
		return
	if kind == "extend" and t in SLABS:   # (V, or the Extend button: the far end of its longer side)
		kind = "stretch"
		var ssz := MapData.vec(piece(selected)["size"])
		_ext_axis = 2 if ssz.x >= ssz.z or EditorRun.RunBend.bends(piece(selected)) else 3
		_ext_side = 1
	if kind == "stretch" and not t in SLABS and not _is_curb(piece(selected)):
		return
	if kind == "extend" and t != "model" and not _is_moat(piece(selected)):
		_say("Only structures (walls, fences...), ground blocks and edgings can be extended. Blocks can just be resized (T).", 3.0)
		return
	if kind == "scale" and not _resizable(piece(selected)) and t != "prop":
		_say("That can't be resized.", 2.0)
		return
	_end_drag(true)
	drag = kind
	axis = ""
	_full = false
	_drag_before = JSON.stringify(map)
	_drag_piece = piece(selected).duplicate(true)
	_diary("%s begins" % kind, true)
	_member_start.clear()
	_member_before.clear()
	for m in ([] if kind == "stretch" else members):   # (a pull changes only the piece it has hold of, not its group)
		var q := piece(m)
		_member_start[m] = [MapData.vec(q["pos"]), Basis.from_euler(MapData.rot_rad(q))]
		_member_before[m] = q.duplicate(true)
	_drag_mouse = _mouse()
	_drag_offset = Vector3.ZERO
	if kind == "move":
		_start_move_ray()
	if kind == "extend":
		_say("Extending " + piece_name(_drag_piece) + ": move the mouse along it to add copies end to end.", 999.0)
		return
	if kind == "stretch":
		_say("Extending " + piece_name(_drag_piece) + ": move the mouse along it, or out to the side to turn a corner.", 999.0)
		if by_key:
			_run_begin()
		return
	_say({"move": "Moving", "rotate": "Rotating", "scale": "Resizing"}[kind] + " " + piece_name(_drag_piece) + ".", 999.0)


func set_axis(a: String) -> void:
	axis = "" if axis == a else a
	_surface = false   # an axis means exact: stop following surfaces
	if drag == "move":
		_start_move_ray()


func _axis_dir(a: String) -> Vector3:
	var v := {"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}[a] as Vector3
	if local_axes:
		v = Basis.from_euler(MapData.rot_rad(_drag_piece)) * v
	return v.normalized()


func _start_move_ray() -> void:
	# Restart from the original spot so changing axis mid-move doesn't jump.
	if selected < 0 or _drag_piece.is_empty():
		return
	piece(selected)["pos"] = _drag_piece["pos"].duplicate()
	var r := _mouse_ray(_mouse())
	var start := MapData.vec(_drag_piece["pos"])
	if axis == "":
		var hit = Plane(Vector3.UP, start.y).intersects_ray(r[0], r[1])
		_drag_offset = (start - hit) if hit != null else Vector3.ZERO
	else:
		_drag_t0 = _along_axis(start, _axis_dir(axis), r[0], r[1])


func _along_axis(start: Vector3, d: Vector3, ray_from: Vector3, ray_dir: Vector3) -> float:
	var pts := Geometry3D.get_closest_points_between_segments(start - d * 1000.0, start + d * 1000.0, ray_from, ray_from + ray_dir * 2000.0)
	return (pts[0] - start).dot(d)


func _mouse() -> Vector2:
	return get_viewport().get_mouse_position()


func _mouse_ray(screen_pos: Vector2) -> Array:
	return [camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos)]


# The mouse moved during a move/rotate/resize. Takes the mouse ray and screen
# position directly so tests can drive it too.
func drag_update(ray_from: Vector3, ray_dir: Vector3, mouse_pos: Vector2) -> void:
	if drag == "" or selected < 0:
		return
	var p := piece(selected)
	var snap := _snap_on()
	var start := MapData.vec(_drag_piece["pos"])
	match drag:
		"move":
			var pos := start
			if axis == "" and _surface and _sticker_rows.is_one(p):   # (along the surfaces, flat on each: Dec 27)
				_sticker_rows.slide(self, selected, ray_from, ray_dir)
				return
			if axis == "" and _surface:
				# Follow whatever's under the cursor (ground, roofs, other pieces), resting on top of it.
				var on := _surface_point(ray_from, ray_dir)
				pos = Vector3(on.x + _drag_offset.x, on.y + _rest_height(p), on.z + _drag_offset.z)
				if snap:
					pos.x = snappedf(pos.x, grid)
					pos.z = snappedf(pos.z, grid)
			elif axis == "":
				if absf(ray_dir.y) < 0.03:
					return   # looking level with the ground: the hit would be miles away
				var hit = Plane(Vector3.UP, start.y).intersects_ray(ray_from, ray_dir)
				if hit == null:
					return
				pos = hit + _drag_offset
				if snap:
					pos.x = snappedf(pos.x, grid)
					pos.z = snappedf(pos.z, grid)
			else:
				var d := _axis_dir(axis)
				if absf(d.dot(ray_dir)) > 0.985:
					return   # looking straight along the axis: no sensible answer
				var t := _along_axis(start, d, ray_from, ray_dir) - _drag_t0
				if snap:
					t = snappedf(t, _up_step(p) if axis == "y" else grid)
				pos = start + d * t
			# (Ted, Nov 20: pieces sometimes shot to y = -500. A ray almost parallel to the plane or axis
			# lands absurdly far away; never jump a piece that far in one mouse move.)
			if not pos.is_finite() or pos.distance_to(start) > 250.0 or absf(pos.y) > 300.0:
				return
			p["pos"] = [snappedf(pos.x, 0.001), snappedf(pos.y, 0.001), snappedf(pos.z, 0.001)]
			nodes[selected].position = pos
			for m in _member_start:   # the rest of the selection comes along
				var mp: Vector3 = _member_start[m][0] + (pos - start)
				piece(m)["pos"] = [snappedf(mp.x, 0.001), snappedf(mp.y, 0.001), snappedf(mp.z, 0.001)]
				if m < nodes.size() and is_instance_valid(nodes[m]):
					nodes[m].position = mp
			_bend_moving()
		"extend":
			# The pulled end follows the mouse across the ground: whole copies get added (or taken away),
			# never stretched. The other end stays put.
			var ax := _ext_steps(_drag_piece)[_ext_axis] as Vector3
			# (measured across the ground: a staircase's step also goes up)
			var flat := Vector3(ax.x, 0.0, ax.z)
			var w := maxf(flat.length(), 0.05)
			var dir := flat / w
			var key := "repeat" if _ext_axis == 0 else "repeat2"
			var n0 := int(_drag_piece.get(key, 1))
			if flat.length() < 0.2 and ax.y > 0.5:   # (a wall ladder steps straight up: drag in an upright plane)
				var cam_f := -get_viewport().get_camera_3d().global_transform.basis.z
				var vhit = Plane(Vector3(cam_f.x, 0.0, cam_f.z).normalized(), start).intersects_ray(ray_from, ray_dir)
				if vhit == null:
					return
				var vcount := 1
				var vfirst := start
				if _ext_side > 0:
					vcount = clampi(roundi((vhit.y - start.y) / ax.y + 0.5), 1, MapData.MAX_REPEAT)
				else:
					vcount = clampi(roundi((start.y + ax.y * n0 - vhit.y) / ax.y + 0.5), 1, MapData.MAX_REPEAT)
					vfirst = start - ax * (vcount - n0)
				var vwas := [p["pos"], p.get(key)]
				p["pos"] = [snappedf(vfirst.x, 0.001), snappedf(vfirst.y, 0.001), snappedf(vfirst.z, 0.001)]
				if vcount > 1:
					p[key] = vcount
				else:
					p.erase(key)
				if vwas != [p["pos"], p.get(key)]:
					_refresh_piece(selected)
				_say("Extending %s: %d high. Let go to finish, Esc to cancel." % [piece_name(p), vcount], 999.0)
				return
			if absf(ray_dir.y) < 0.03:
				return
			var hit = Plane(Vector3.UP, start.y + 0.01).intersects_ray(ray_from, ray_dir)
			if hit == null or (hit - start).length() > 250.0:
				return
			var count := 1
			var first := start
			var flat_start := Vector3(start.x, hit.y, start.z)
			if _ext_side > 0:
				var from_edge: float = (hit - (flat_start - dir * w * 0.5)).dot(dir)
				count = clampi(roundi(from_edge / w), 1, MapData.MAX_REPEAT)
			else:
				var far_edge := flat_start + dir * w * (n0 - 0.5)
				var back: float = (far_edge - hit).dot(dir)
				count = clampi(roundi(back / w), 1, MapData.MAX_REPEAT)
				first = start - ax * (count - n0)   # (the top end stays put; stairs come down to meet the ground)
			var other := int(_drag_piece.get("repeat2" if _ext_axis == 0 else "repeat", 1))
			count = mini(count, MapData.MAX_GRID / maxi(other, 1))
			var was := [p["pos"], p.get(key)]
			p["pos"] = [snappedf(first.x, 0.001), snappedf(first.y, 0.001), snappedf(first.z, 0.001)]
			if count > 1:
				p[key] = count
			else:
				p.erase(key)
			if was != [p["pos"], p.get(key)]:   # (made again only when a copy more or less is asked for)
				_refresh_piece(selected)
			var r1 := int(p.get("repeat", 1))
			var r2 := int(p.get("repeat2", 1))
			var turned := 0
			if _ext_axis == 0 and other <= 1 and (_is_moat(p) or (not Models.is_stairs(p["model"]) and not Models.is_ladder(p["model"]))):
				var row_end: Vector3 = flat_start + dir * w * (count - 0.5) if _ext_side > 0 else Vector3(first.x, hit.y, first.z) - dir * w * 0.5
				if _is_moat(p):
					turned = _moat_corner(row_end, dir * float(_ext_side), w, Vector3(hit.x, 0.0, hit.z) - Vector3(row_end.x, 0.0, row_end.z), start.y)
				else:
					# (a floor's corner: square to the row, starting beside its last tile; Ted, Nov 28)
					var ax2 := _ext_steps(_drag_piece)[1] as Vector3
					var across := Vector3(ax2.x, 0.0, ax2.z).length() if Models.is_flat(p["model"]) else 0.0
					turned = _line_corner(row_end, dir * float(_ext_side), w, Vector3(hit.x, 0.0, hit.z) - Vector3(row_end.x, 0.0, row_end.z), start.y, snap, across)
			if turned > 0:
				_say("Lining with %s: %d, then round the corner %d more. Let go to finish (then pull the new end's tab to turn again), Esc to cancel." % [piece_name(p), r1, turned], 999.0)
			else:
				_say(("Extending %s: %d in a row" % [piece_name(p), r1] if r2 <= 1 else "Extending %s: %d x %d" % [piece_name(p), r1, r2]) + ". Swing out to the side to turn a corner. Let go to finish, Esc to cancel.", 999.0)
		"stretch" when _is_curb(_drag_piece):
			_curb_stretch(ray_from, ray_dir, snap)
		"stretch" when run.on:   # (an edging or border by its end: editor_run.gd)
			if absf(ray_dir.y) < 0.03:
				return
			var on = Plane(Vector3.UP, start.y + float(_drag_piece["size"][1])).intersects_ray(ray_from, ray_dir)
			if on == null or (on - start).length() > 250.0:
				return
			run.aim(on, snap)
		"stretch":
			# A slab (ground block, sidewalk, edging) pulled by one side: that side follows the mouse and the
			# opposite one stays put. Pulled by an END (the tab at the end of a run, or any tab of a square
			# piece), swinging the mouse out sideways turns a corner: a new piece the same width starts at
			# that end and runs out to the mouse, so a path goes up and then across instead of becoming one
			# big rectangle (Ted, Nov 28). Swing back in and the corner goes again.
			var sz0 := MapData.vec(_drag_piece["size"])
			var sb := Basis.from_euler(MapData.rot_rad(_drag_piece))
			var ai := 0 if _ext_axis == 2 else 2      # which of the size's numbers is pulled: x or z
			var oi := 2 - ai
			var dir := (sb * (Vector3.RIGHT if ai == 0 else Vector3.BACK)) * float(_ext_side)
			var sdir := sb * (Vector3.BACK if ai == 0 else Vector3.RIGHT)
			if absf(ray_dir.y) < 0.03:
				return
			var hit = Plane(Vector3.UP, start.y + sz0.y).intersects_ray(ray_from, ray_dir)
			if hit == null or (hit - start).length() > 250.0:
				return
			var step := grid if snap else 0.01
			var width: float = sz0[oi]
			var fixed := start - dir * sz0[ai] * 0.5    # the middle of the side that stays put
			var rel: Vector3 = Vector3(hit.x, start.y, hit.z) - fixed
			var lat := rel.dot(sdir)
			var min_len := maxf(step, 0.3 if p["type"] == "sidewalk" else 0.1)
			var past := EditorOutline.beyond(_drag_piece, ai, _ext_side)   # (what a crop took off this side stays off it)
			min_len = maxf(min_len, EditorOutline.least(_drag_piece, ai))
			var length := clampf(snappedf(rel.dot(dir), step) + past, min_len, 200.0)
			var gcell := float(_drag_piece.get("cell", 1.0)) if _drag_piece.has("cells") else 0.0
			if gcell > 0.0:   # (a shaped ground block grows and shrinks by whole squares: Dec 2)
				length = clampf(roundf(length / gcell) * gcell, ceilf(min_len / gcell - 0.001) * gcell, 200.0)
			var soft_kind: String = GroundBlock.kind_of(_drag_piece)
			if soft_kind == GroundBlock.BOOKS:   # (a row of books: 5 cm a step, never shorter than it is deep, a few metres at most)
				length = clampf(snappedf(rel.dot(dir), minf(step, 0.05)), GroundBlock.BookRow.DEPTH.y + 0.01, GroundBlock.BookRow.MAX_RUN)
			if soft_kind in GroundBlock.SOFT:   # (foam and clouds only go so far)
				var want := sz0
				want[ai] = length
				length = GroundBlock.fit(soft_kind, want)[ai]
			var turn := _slab_end(_drag_piece, _ext_axis) and absf(lat) > width * 0.5 + maxf(0.6, step)
			if turn and _corner_id == "" and not _cloud_room([_drag_piece]):
				turn = false
			if turn:
				length = maxf(length, width)   # (the corner piece sits across this one's end)
			var mid := fixed + dir * length * 0.5
			var s := sz0
			s[ai] = length
			p["size"] = [snappedf(s.x, 0.001), snappedf(s.y, 0.001), snappedf(s.z, 0.001)]
			p["pos"] = [snappedf(mid.x, 0.001), snappedf(mid.y, 0.001), snappedf(mid.z, 0.001)]
			if gcell > 0.0:
				p["cells"] = _cells_resized(str(_drag_piece["cells"]), ai, _ext_side, roundi(length / gcell))
			_refresh_pulled(selected)
			if turn:
				var run := clampf(snappedf(absf(lat) - width * 0.5, step), min_len, 200.0)
				if soft_kind in GroundBlock.SOFT:   # (no longer than one may be, or it would come away from the corner)
					var most := sz0
					most[ai] = width
					most[oi] = run
					run = GroundBlock.fit(soft_kind, most)[oi]
				var q: Dictionary = _drag_piece.duplicate(true)
				q.erase("group")
				q.erase("cells")   # (the corner piece is a plain block)
				q.erase("cell")
				var qs := sz0
				qs[ai] = width
				qs[oi] = run
				var at := fixed + dir * (length - width * 0.5) + sdir * signf(lat) * (width * 0.5 + run * 0.5)
				q["size"] = [snappedf(qs.x, 0.001), snappedf(qs.y, 0.001), snappedf(qs.z, 0.001)]
				q["pos"] = [snappedf(at.x, 0.001), snappedf(at.y, 0.001), snappedf(at.z, 0.001)]
				_put_corner(q)
				_say("%s: %.1f m, then round the corner %.1f m more. Let go to finish (then pull the new end's tab to carry on), Esc to cancel." % [piece_name(p), length, run], 999.0)
			else:
				_clear_corner()
				_say("%s: %.1f m long%s. Let go to finish, Esc to cancel." % [piece_name(p), length - maxf(EditorOutline.least(_drag_piece, ai) - 0.1, 0.0), ". Swing out to the side to turn a corner" if _slab_end(_drag_piece, _ext_axis) else ""], 999.0)
		"rotate":
			var amount := (mouse_pos.x - _drag_mouse.x) * 0.5
			if snap:
				amount = snappedf(amount, ANGLE_STEP)
			var ax := "y" if axis == "" else axis
			var unit := {"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}[ax] as Vector3
			var b0 := Basis.from_euler(MapData.rot_rad(_drag_piece))
			var b := (b0 * Basis(unit, deg_to_rad(amount))) if local_axes else (Basis(unit, deg_to_rad(amount)) * b0)
			var e := b.get_euler()
			p["rot"] = [snappedf(rad_to_deg(e.x), 0.01), snappedf(rad_to_deg(e.y), 0.01), snappedf(rad_to_deg(e.z), 0.01)]
			nodes[selected].rotation = e
			var turn := b * b0.inverse()   # the rest of the selection swings round with it
			for m in _member_start:
				var mp: Vector3 = start + turn * (_member_start[m][0] - start)
				var me := (turn * (_member_start[m][1] as Basis)).get_euler()
				var mq := piece(m)
				mq["pos"] = [snappedf(mp.x, 0.001), snappedf(mp.y, 0.001), snappedf(mp.z, 0.001)]
				if mq["type"] in ROTATES:
					mq["rot"] = [snappedf(rad_to_deg(me.x), 0.01), snappedf(rad_to_deg(me.y), 0.01), snappedf(rad_to_deg(me.z), 0.01)]
				if m < nodes.size() and is_instance_valid(nodes[m]):
					nodes[m].position = mp
					if mq["type"] in ROTATES:
						nodes[m].rotation = me
		"scale":
			var factor := maxf(1.0 + (mouse_pos.x - _drag_mouse.x) * 0.006, 0.02)
			if p["type"] == "prop":   # (props grow evenly, 50% to 200%: Wife, Nov 26 "make all props resizable")
				var k := PropLib.snap_scale(float(_drag_piece.get("scale", 1.0)) * factor, str(p.get("prop", "")))
				if is_equal_approx(k, 1.0):
					p.erase("scale")
				else:
					p["scale"] = k
				_refresh_piece(selected)
				_say("Resizing %s: %d%%. Click to finish, Esc to cancel." % [piece_name(p), roundi(k * 100.0)], 999.0)
				_sync_inspector()
				return
			var is_model: bool = p["type"] == "model" or p["type"] == "building"   # (a scale, not metres)
			var s0 := MapData.vec(_drag_piece["size"]) if _drag_piece.has("size") else Vector3.ONE
			var s := s0
			var which := ["x", "y", "z"] if axis == "" else [axis]
			if p["type"] == "cylinder" and ("x" in which or "z" in which):
				which = which + ["x", "z"]   # it's round: width and depth go together
			var unit := unit_size(p) if is_model and size_in_meters else Vector3.ZERO
			for a in which:
				var v: float = s0[a] * factor
				if snap and unit[a] > 0.0:
					v = maxf(snappedf(v * unit[a], grid), grid) / unit[a]   # (in meters: to the grid, like a ground block)
				elif snap:
					v = maxf(snappedf(v, 0.05), 0.05) if is_model else maxf(snappedf(v, grid), grid)
				s[a] = clampf(v, _least(p), 10.0) if is_model else clampf(v, 0.05, 400.0)
			if p["type"] == "ground":   # (Dec 21: no bigger while pulled than the map keeps it, MapData.clean; it was built up to
				s = s.clamp(Vector3.ONE * 0.1, Vector3.ONE * 200.0)   # 400 m every mouse move, and snapped back on letting go)
			p["size"] = [s.x, s.y, s.z]
			_refresh_pulled(selected)
			# The rest of the selection grows and shrinks with it (Sara, Nov 28: "select multiple structure items
			# at once to move or resize all together"): each by the same amount on each axis, and each keeping
			# its place in the whole, measured out from the piece being resized.
			var ratio := Vector3(s.x / maxf(s0.x, 0.001), s.y / maxf(s0.y, 0.001), s.z / maxf(s0.z, 0.001))
			for m in _member_start:
				if not _member_before.has(m) or m >= map["pieces"].size():
					continue
				var before: Dictionary = _member_before[m]
				var mq := piece(m)
				var mp: Vector3 = start + (_member_start[m][0] - start) * ratio
				mq["pos"] = [snappedf(mp.x, 0.001), snappedf(mp.y, 0.001), snappedf(mp.z, 0.001)]
				if mq["type"] == "prop":
					var mk := PropLib.snap_scale(float(before.get("scale", 1.0)) * (ratio.x + ratio.y + ratio.z) / 3.0, str(mq.get("prop", "")))
					if is_equal_approx(mk, 1.0):
						mq.erase("scale")
					else:
						mq["scale"] = mk
				elif _resizable(mq):
					var m0 := MapData.vec(before["size"]) if before.has("size") else Vector3.ONE
					var scaled: bool = mq["type"] == "model" or mq["type"] == "building"
					var ms := m0 * ratio
					ms = ms.clamp(Vector3.ONE * (_least(mq) if scaled else 0.05), Vector3.ONE * (10.0 if scaled else 400.0))
					if mq["type"] == "ground":
						ms = ms.clamp(Vector3.ONE * 0.1, Vector3.ONE * 200.0)   # (as above)
					mq["size"] = [snappedf(ms.x, 0.001), snappedf(ms.y, 0.001), snappedf(ms.z, 0.001)]
				_refresh_pulled(m)
	_sync_inspector()


# Grab the selected piece with the mouse: it follows the surface under the cursor.
func grab(ray_from: Vector3, ray_dir: Vector3) -> void:
	begin("move")
	if drag != "move":
		return
	_surface = true
	_grabbing = true
	var start := MapData.vec(_drag_piece["pos"])
	var on := _surface_point(ray_from, ray_dir)
	_drag_offset = Vector3(start.x - on.x, 0.0, start.z - on.z)
	_say("Dragging " + piece_name(_drag_piece) + ".", 999.0)


# Where the cursor ray lands, ignoring the piece being moved (or the ground if it misses everything).
func _surface_point(ray_from: Vector3, ray_dir: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(ray_from, ray_from + ray_dir * 500.0)
	q.collision_mask = 1 | HollowBuildings.VolleyNet.Play.NET_LAYER
	var skip := _soft_bodies()
	if selected >= 0 and selected < nodes.size() and is_instance_valid(nodes[selected]):
		for c in nodes[selected].find_children("*", "CollisionObject3D", true, false):
			skip.append(c.get_rid())
	q.exclude = skip
	var hit := root.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var held := piece(selected) if selected >= 0 else {}
		return hit["position"] - Vector3.UP * _from_top(str(held.get("prop", "")), float(held.get("scale", 1.0)), hit["normal"])
	var g = Plane(Vector3.UP, 0.0).intersects_ray(ray_from, ray_dir)
	return g if g != null else ray_from + ray_dir * 10.0


# A snap step up or down (the Y handle, Page Up / Page Down): the grid, except cabin logs, whose courses climb
# log_cabin.gd's CROSS (0.15 m) at a corner and PITCH (0.30 m) along a wall.
func _up_step(p: Dictionary) -> float:
	if str(p.get("type", "")) == "building" and str(p.get("kind", "")) in HollowBuildings.LOGS:
		return HollowBuildings.LogCabin.CROSS
	return grid


# How high a piece's position sits above what it's standing on.
func _rest_height(p: Dictionary) -> float:
	if p["type"] in ["block", "cylinder"]:
		return float(p["size"][1]) / 2.0
	if p["type"] in ["angel_spawn", "demon_spawn"]:
		return 0.1
	if p["type"] in ["ice", "water"]:
		return 0.03
	if p["type"] == "portal":
		return float(p.get("radius", 1.2)) + 0.1
	if p["type"] == "effect":
		return 0.3
	if p["type"] == "window":
		return float(p["size"][1]) / 2.0
	if p["type"] == "building" and Fronts.from_middle(p["kind"]) and p == piece(selected) and _boxes.has(selected):
		return maxf(-(_boxes[selected] as AABB).position.y, 0.0)   # (a sign: from its middle down to its lower edge)
	return 0.0


func _end_drag(keep: bool) -> void:
	_surface = false
	_grabbing = false
	if drag == "":
		return
	var before := _drag_before
	_diary("%s %s" % [drag, "lets go" if keep else "called off"], true)
	drag = ""
	axis = ""
	var corner := _corner_id
	_corner_id = ""
	var bend := _bend_id
	_bend_id = ""
	var pulled: bool = run.on
	var more: Array = run.added().duplicate() if pulled else []   # (the pieces a run pulled round corners added)
	run.stop()
	if not more.is_empty():
		corner = more[-1]
	if keep:
		if not more.is_empty() and selected >= 0:
			# (all the pieces of one pull are a group: Ted, Dec 21; carrying on from one that has a group joins it)
			_put_in_group([selected] + more.map(_index_of_id).filter(func(k: int) -> bool: return k >= 0),
					str(piece(selected).get("group", "g" + _rand_tag())))
		var changed := before != JSON.stringify(map)
		if online:   # (others' edits change the map too: only our own piece counts)
			changed = (selected >= 0 and piece(selected) != _drag_piece) or corner != ""
		if changed:
			_push_undo(before)
			_redo.clear()
			_redo_touched.clear()
			_redo_files.clear()
			dirty = true
			_change_tag = ""
		var i := selected
		if i >= 0:
			map["pieces"][i] = _cleaned_piece(piece(i))
			_refresh_piece(i)
		for m in _member_start:
			if m < map["pieces"].size():
				map["pieces"][m] = _cleaned_piece(piece(m))
				_refresh_piece(m)
		_say("", 0.0)
		if _full:
			_piece_room(1)
		if corner != "":
			var ck: int = map["pieces"].find(piece_by_id(corner))
			if ck >= 0:
				select(ck)
				if not more.is_empty():
					members = _group_mates(ck)   # (Alt, held to pull freely, isn't Alt + click)
					if _locked_sel(true):
						members.clear()   # (locked pieces in the group: only the new end, so it can be pulled on)
	elif online:
		if selected >= 0 and not _drag_piece.is_empty():
			map["pieces"][selected] = _drag_piece.duplicate(true)
			_refresh_piece(selected)
		for m in _member_before:
			if m < map["pieces"].size():
				map["pieces"][m] = (_member_before[m] as Dictionary).duplicate(true)
				_refresh_piece(m)
		if corner != "":   # (the corner run we added goes again)
			var ck: int = map["pieces"].find(piece_by_id(corner))
			if ck >= 0:
				_drop_piece(ck)
		for id in more:
			run_drop(id)
		if bend != "":   # (and a moat's bend)
			var bk: int = _index_of_id(bend)
			if bk >= 0:
				_drop_piece(bk)
		_say("Canceled.", 1.5)
	else:
		var mates := members.duplicate()
		map = JSON.parse_string(before)
		map = MapData.clean(map)
		_rebuild_changed()
		if pulled:
			members = mates   # (its group is still selected with it)
		_say("Canceled.", 1.5)
	_finish_pulled()   # (a corner piece)
	_sync_inspector()
	_after_change()


# ---- an edging or border pulled round corners (editor_run.gd; Ted, Dec 21) ----

func _run_begin() -> void:
	if EditorRun.fits(_drag_piece) and _slab_end(_drag_piece, _ext_axis):
		run.ed = self
		run.begin(_drag_piece, _ext_axis, _ext_side)


# One piece of the run as it now stands: put it in the map, or change it only if it is different.
func run_put(q: Dictionary, first: bool) -> void:
	var k := selected if first else _index_of_id(str(q["id"]))
	var c := _cleaned_piece(q)
	if k < 0:
		if not _piece_room(1, [c]):
			return
		map["pieces"].append(c)
		nodes.append(_make_node(c, map["pieces"].size() - 1))
	elif piece(k) != c:
		map["pieces"][k] = c
		_refresh_piece(k)


func run_drop(id: String) -> void:
	var k := _index_of_id(id)
	if k >= 0:
		_drop_piece(k)


func run_say(text: String) -> void:
	_say(text, 999.0)


# Straight, mitered or curved corners: C, or the buttons in the panel; as it is being pulled, or before.
func set_corners(style: int) -> void:
	run.ed = self
	if not run.on and selected >= 0 and EditorRun.is_curb(piece(selected)):
		_curb_to_run()
	run.set_style(style)
	if not run.on and selected >= 0 and EditorRun.fits(piece(selected)):
		_say("Corners: %s. Pull an end tab (or V) to extend it." % EditorRun.NAMES[style], 4.0)
	_sync_corners()


func _sync_corners() -> void:
	if _corner_row == null:
		return
	var fits: bool = selected >= 0 and EditorRun.fits(piece(selected))
	_corner_row.visible = fits or (selected >= 0 and EditorRun.is_curb(piece(selected)))
	_radius_row.visible = fits and run.style == EditorRun.CURVE
	if not fits:
		for b: Button in _corner_btns:
			b.set_pressed_no_signal(false)
		return
	for i in 3:
		(_corner_btns[i] as Button).set_pressed_no_signal(run.style == i)
	_corner_syncing = true   # (raising the least it takes would otherwise set the radius to it)
	_corner_radius.min_value = snappedf(EditorRun.RunBend.least_radius(EditorRun._thick(piece(selected))) + 0.049, 0.05)
	_corner_radius.set_value_no_signal(run.radius_for(piece(selected)))
	_corner_syncing = false


# Straight curb pieces, about to have corners: the stretchable curb takes their place (curb_run.gd). One undo step.
func _curb_to_run() -> void:
	if not _may_edit() or _locked_sel():
		return
	_begin_change()
	for i in [selected] + members:
		if EditorRun.is_curb(piece(i)) and not is_locked(i):
			map["pieces"][i] = _cleaned_piece(EditorRun.from_curb(piece(i)))
			_refresh_piece(i)
	select(selected, true)
	_sync_inspector()
	_after_change()


func _build_corners(parent: Control) -> void:
	_corner_row = HBoxContainer.new()
	_corner_row.name = "Corners"
	_label(_corner_row, "Corners (C)")
	var one := ButtonGroup.new()
	for i in 3:
		var b := _small_button(_corner_row, EditorRun.NAMES[i], set_corners.bind(i))
		b.toggle_mode = true
		b.button_group = one
		b.tooltip_text = ["Extending round a corner lays the second piece square across the end of the first, as always",
				"Extending round a corner cuts both pieces to one clean seam, at any 15 degrees",
				"Extending bends the piece along an arc: set the radius, and pull it round"][i]
		_corner_btns.append(b)
	parent.add_child(_corner_row)
	_radius_row = HBoxContainer.new()
	_label(_radius_row, "Curve radius")
	_corner_radius = SpinBox.new()
	_corner_radius.name = "Radius"
	_corner_radius.suffix = "m"
	_corner_radius.step = 0.05
	_corner_radius.max_value = 100.0
	_corner_radius.value_changed.connect(func(v: float):
		if not _corner_syncing and selected >= 0 and EditorRun.fits(piece(selected)):
			run.ed = self
			run.set_radius(piece(selected), v))
	_radius_row.add_child(_corner_radius)
	parent.add_child(_radius_row)


# (Ted, Nov 29: "would it be possible to add a much more smooth placement if you're holding shift while moving
# the item": Shift does what Alt did, while something is being moved, turned or resized)
func _snap_on() -> bool:
	return snapping and not Input.is_physical_key_pressed(KEY_ALT) and not (drag != "" and Input.is_physical_key_pressed(KEY_SHIFT))


# ---------------- input ----------------

func _unhandled_input(event: InputEvent) -> void:
	if not active() or not ui.visible:
		return   # (Settings is open over us: its keys, Esc included, go to it)
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and drawer_open():
		_close_drawers()   # (a click anywhere off a top-bar drawer shuts it, and does nothing else)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed and drag != "":
				_end_drag(false)
			elif drag == "":
				_set_flying(mb.pressed)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and _sculpt_mode != "":
			get_viewport().gui_release_focus()
			_sculpt_begin(mb.position)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and _can_paint():
			get_viewport().gui_release_focus()
			_paint_begin(mb.position)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			get_viewport().gui_release_focus()
			_click(mb.position)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_press_piece = -1
			if _painting:
				_paint_end()
			if _sculpting:
				_sculpt_end()
			if _grabbing:
				_end_drag(true)   # let go: drop it there
			get_viewport().set_input_as_handled()
		elif mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT] and _mouse_over_ui():
			pass   # (Ted, Dec 2: scrolling a list past its end went on to zoom the view: the wheel over a panel is the panel's)
		elif mb.pressed and run.on and run.style == EditorRun.CURVE and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			run.wheel(1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1, mb.alt_pressed)   # (a curve's radius as it is pulled)
			_sync_corners()
			get_viewport().set_input_as_handled()
		elif mb.pressed and mb.shift_pressed and not mb.alt_pressed and not mb.ctrl_pressed and _moving() \
				and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			change_fly_speed(1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1)   # (while flying about: how fast)
			get_viewport().set_input_as_handled()
		elif mb.pressed and mb.ctrl_pressed and drag == "" and selected >= 0 and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			cycle_look(1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
			get_viewport().set_input_as_handled()
		elif mb.pressed and mb.alt_pressed and _sculpt_mode != "" and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_sculpt_size.value += 0.5 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -0.5
			get_viewport().set_input_as_handled()
		elif mb.pressed and mb.alt_pressed and _can_paint() and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_brush_slider.value += 1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1   # (the paint brush)
			get_viewport().set_input_as_handled()
		elif mb.pressed and mb.alt_pressed and not mb.shift_pressed and drag == "" and selected >= 0 and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			wheel_size(1.1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1)
			get_viewport().set_input_as_handled()
		elif mb.pressed and mb.shift_pressed and drag == "" and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var turn := (1.0 if mb.alt_pressed else WHEEL_TURN) * (1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0)
			wheel_turn(turn)
			get_viewport().set_input_as_handled()
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var step := 2.0
			camera.position += -camera.global_basis.z * (step if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -step)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if flying:
			var moved: Vector2 = main.Player.steered(mm.relative) if main != null else mm.relative
			_yaw -= moved.x * 0.004
			_pitch = clampf(_pitch - moved.y * 0.004, -1.55, 1.55)
			camera.rotation = Vector3(_pitch, _yaw, 0)
		elif _painting:
			_paint_at(mm.position)
		elif drag != "":
			var r := _mouse_ray(mm.position)
			drag_update(r[0], r[1], mm.position)
		elif _press_piece >= 0 and _press_piece == selected and mm.position.distance_to(_press_at) > 6.0 \
				and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			# Pressed on a piece and moved: pick it up.
			_press_piece = -1
			var r0 := _mouse_ray(_press_at)
			grab(r0[0], r0[1])
			var r := _mouse_ray(mm.position)
			drag_update(r[0], r[1], mm.position)
	elif event is InputEventKey and event.pressed and (not event.echo or event.keycode in NUDGE_KEYS):
		_key(event)   # (arrows keep nudging while held: Wife's notes, Nov 21)


func _key(ev: InputEventKey) -> void:
	var k := ev.physical_keycode
	if leave_asked():
		if k == KEY_ESCAPE:
			_leave_holder.visible = false   # (Esc again: keep building)
		get_viewport().set_input_as_handled()
		return
	if k == KEY_ESCAPE and drawer_open():
		_close_drawers()   # (a top-bar drawer shuts first)
		get_viewport().set_input_as_handled()
		return
	if k == KEY_ESCAPE and _style_box != null and _style_box.visible:
		_style_box.visible = false   # (the style chooser shuts first)
		get_viewport().set_input_as_handled()
		return
	var ctrl := ev.ctrl_pressed or ev.meta_pressed
	var handled := true
	if ctrl:
		match k:
			KEY_Z: (redo() if ev.shift_pressed else undo())
			KEY_Y: redo()
			KEY_D when not flying: copy_selected()   # (flying, Ctrl + D is down and to the right)
			KEY_C: clip_copy()   # (Ted, Dec 21: Ctrl+D duplicates, Ctrl+C and Ctrl+V to paste elsewhere)
			KEY_V when not ev.echo: clip_paste()
			KEY_G: (ungroup_selected() if ev.shift_pressed else group_selected())
			KEY_L: (PowerLinks.unlink_selected(self) if ev.shift_pressed else PowerLinks.link_selected(self))   # (powerables)
			KEY_S: save()
			_: handled = false
	elif run.on and k in [KEY_C, KEY_SPACE, KEY_BACKSPACE]:
		if ev.echo:
			pass
		elif k == KEY_C:
			set_corners((run.style + 1) % 3)
		elif k == KEY_BACKSPACE:
			run.drop_leg()
			_sync_inspector()
		else:
			run.keep_leg()
			_sync_inspector()
	elif drag != "":
		match k:
			KEY_X: set_axis("x")
			KEY_Y: set_axis("y")
			KEY_Z: set_axis("z")
			KEY_L: _toggle_local()
			KEY_ENTER, KEY_KP_ENTER: _end_drag(true)
			KEY_ESCAPE: _end_drag(false)
			_: handled = false
	elif flying:
		handled = false   # (WASD is read every frame)
	elif placing == COPY and k in NUDGE_KEYS + [KEY_ENTER, KEY_KP_ENTER]:
		if k == KEY_ENTER or k == KEY_KP_ENTER:
			_put_copy(_copy_target(), ev.shift_pressed)
		else:
			_clip_nudge += _nudge_dir(k) * (0.01 if ev.alt_pressed else grid)   # (the keyboard moves it on from the mouse)
	else:
		match k:
			KEY_G: begin("move")
			KEY_R: begin("rotate")
			KEY_T: begin("scale")
			KEY_V: begin("extend")
			KEY_C when selected >= 0 and (EditorRun.fits(piece(selected)) or EditorRun.is_curb(piece(selected))): set_corners((run.style + 1) % 3)
			KEY_L: _toggle_local()
			KEY_K: toggle_locked()   # (lock / unlock the selection: Ted, Dec 15)
			KEY_F: focus_selected()
			KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_PAGEUP, KEY_PAGEDOWN:
				if placing != "" and placing != COPY and k in [KEY_PAGEUP, KEY_PAGEDOWN]:
					lift_placing(1 if k == KEY_PAGEUP else -1, ev.alt_pressed)
				elif selected >= 0:
					if ev.shift_pressed and not ev.echo:
						slide_to_touch(k)
					else:
						nudge(k, ev.alt_pressed)
				else:
					handled = false
			KEY_DELETE, KEY_BACKSPACE: delete_selected()
			KEY_ESCAPE:
				if placing != "":
					placing = ""
					_clip.clear()
					_say("", 0.0)
				elif selected >= 0 or not members.is_empty():
					select(-1)    # (Ted, Nov 29: Esc lets go of what's selected first; a second Esc asks)
				else:
					ask_leave()   # (Ted, Nov 28: Esc asks whether to leave)
			_: handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _click(at: Vector2) -> void:
	if drag != "":
		_end_drag(true)
		return
	if placing == COPY:
		_put_copy(_copy_target(at), Input.is_physical_key_pressed(KEY_SHIFT))
		return
	if placing != "":
		var kind := placing
		place(kind, _place_point(at) + Vector3.UP * place_lift)
		if not Input.is_physical_key_pressed(KEY_SHIFT):
			placing = ""
			_say("Placed%s. (Hold Shift while clicking to place several.)" % ((" " + piece_name(piece(selected))) if selected >= 0 else ""), 3.0)
		return
	var tab := _tab_under(at)
	if not tab.is_empty():
		pull_tab(tab[0], tab[1])
		return
	# (Shift + click too: Sara, Nov 28, "in other programs this is usually accomplished by holding shift")
	if Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META) or Input.is_key_pressed(KEY_SHIFT):
		toggle_member(_piece_under(at))
		if not members.is_empty():
			_say("%d selected: they move, turn, resize, copy and delete together. Ctrl+G (or Group, on the right) makes them one piece for good." % (members.size() + 1), 6.0)
		return
	select(_piece_under(at))
	_press_piece = selected
	_press_at = at


# Lining (Ted, Nov 26: walls, fences and small rocks are used to line areas, so pulling a tab should be able to
# go round corners). While a row's end tab is pulled, swinging the mouse more than CORNER_ANGLE off the row
# turns a corner: the row stops at the corner and a new run of the same piece starts there, aimed at the
# mouse (15-degree steps; Alt for any angle), as long as the mouse is far. Swing back and the corner goes
# again. On letting go the new run is selected, so pulling its end tab turns the next corner. Returns how
# many are in the new run (0: no corner).
# `across`: for a floor, how wide its tiles are across the row (0: a wall or fence). A floor's corner is always
# square to the row, and its run starts beside the row's last tile, flush with the row's end.
func _line_corner(row_end: Vector3, out_dir: Vector3, w: float, off: Vector3, y: float, snap: bool, across := 0.0) -> int:
	var dist := off.length()
	var turn := dist > w * 0.8 and off.normalized().dot(out_dir) < cos(deg_to_rad(CORNER_ANGLE)) and off.normalized().dot(out_dir) > -0.5
	var side := off - out_dir * off.dot(out_dir)   # how far out to the side of the row the mouse is
	if across > 0.0:
		turn = side.length() > across * 0.5 + w * 0.5 and off.dot(out_dir) > -w
	if not turn:
		_clear_corner()
		return 0
	var src := _drag_piece
	var r: Array = src.get("rot", [0.0, 0.0, 0.0])
	var sc := MapData.vec(src["size"]) if src.has("size") else Vector3.ONE
	var ls := Basis.from_euler(Vector3(deg_to_rad(r[0]), 0.0, deg_to_rad(r[2]))) * Models.row_step(src["model"], sc)
	var aim := side if across > 0.0 else off
	var yaw := rad_to_deg(atan2(aim.x, aim.z) - atan2(ls.x, ls.z))
	if across > 0.0:
		yaw = snappedf(yaw, 90.0)
	elif snap:
		yaw = snappedf(yaw, 15.0)
	yaw = wrapf(yaw, -180.0, 180.0)
	var step := Basis(Vector3.UP, deg_to_rad(yaw)) * ls
	var d2 := Vector3(step.x, 0.0, step.z).normalized()
	var n2 := clampi(roundi(off.dot(d2) / w), 1, MapData.MAX_REPEAT)
	if across > 0.0:
		n2 = clampi(roundi((off.dot(d2) - across * 0.5) / w), 1, MapData.MAX_REPEAT)
	var q: Dictionary = src.duplicate(true)
	q.erase("repeat2")
	q.erase("group")
	if n2 > 1:
		q["repeat"] = n2
	else:
		q.erase("repeat")
	q["rot"] = [r[0], snappedf(yaw, 0.01), r[2]]
	var at := row_end + d2 * w * 0.5
	if across > 0.0:
		at = row_end - out_dir * across * 0.5 + d2 * (across * 0.5 + w * 0.5)
	q["pos"] = [snappedf(at.x, 0.001), snappedf(y, 0.001), snappedf(at.z, 0.001)]
	_put_corner(q)
	return n2


# A lava moat's corner (Dec 15). The row's end is at `row_end`, running out along `out_dir`; `off` is the mouse from
# there. Swung out past the bank (more than half the moat's width and 1.5 m) it turns: a lava_moat_corner, as wide as
# the moat, goes on the end (entered by its -x side for a turn one way, its -z side for the other: the corner piece
# only turns one way, so it is turned round to suit), and a new straight run (the same look and size) comes out of its
# other side toward the mouse, in whole sections. Both are put in the map now (`_bend_id`, `_corner_id`); swung back
# in line, both go again. Returns the new run's sections (0: no corner).
func _moat_corner(row_end: Vector3, out_dir: Vector3, w: float, off: Vector3, y: float) -> int:
	var src := _drag_piece
	var sc := MapData.vec(src["size"]) if src.has("size") else Vector3.ONE
	var width: float = HollowBuildings.BoneBridge.SEC * sc.z   # (toe to toe, and the corner's square)
	var fwd := off.dot(out_dir)
	var side := off - out_dir * fwd
	if side.length() < width * 0.5 + 1.5 or fwd < -w * 0.5:
		_clear_corner()
		return 0
	var tdir := side.normalized()
	var bx := out_dir if out_dir.cross(tdir).y > 0.0 else -tdir
	var r: Array = src.get("rot", [0.0, 0.0, 0.0])
	var centre := row_end + out_dir * width * 0.5
	var bend := {"type": "building", "kind": "lava_moat_corner", "look": int(src.get("look", 0)),
			"pos": [snappedf(centre.x, 0.001), snappedf(y, 0.001), snappedf(centre.z, 0.001)],
			"rot": [r[0], snappedf(rad_to_deg(atan2(-bx.z, bx.x)), 0.01), r[2]]}
	if not sc.is_equal_approx(Vector3.ONE):
		bend["size"] = [snappedf(sc.z, 0.001), snappedf(sc.y, 0.001), snappedf(sc.z, 0.001)]
	_put_bend(bend)
	var exit := centre + tdir * width * 0.5
	var n2 := clampi(roundi((row_end + off - exit).dot(tdir) / w), 1, MapData.MAX_REPEAT)
	var q: Dictionary = src.duplicate(true)
	q.erase("group")
	q.erase("repeat2")
	if n2 > 1:
		q["repeat"] = n2
	else:
		q.erase("repeat")
	q["rot"] = [r[0], snappedf(rad_to_deg(atan2(-tdir.z, tdir.x)), 0.01), r[2]]
	var at := exit + tdir * w * 0.5
	q["pos"] = [snappedf(at.x, 0.001), snappedf(y, 0.001), snappedf(at.z, 0.001)]
	_put_corner(q)
	return n2


# The corner piece itself (a moat's bend), while a tab is pulled: put it in the map or change it.
func _put_bend(q: Dictionary) -> void:
	var k := _index_of_id(_bend_id)
	if k < 0 and not _piece_room(1, [q]):
		return
	if _bend_id == "":
		_bend_id = _new_id()
	q["id"] = _bend_id
	var c := _cleaned_piece(q)
	if k < 0:
		map["pieces"].append(c)
		k = map["pieces"].size() - 1
		nodes.append(_make_node(piece(k), k))
	elif piece(k) != c:
		map["pieces"][k] = c
		_refresh_piece(k)


func _index_of_id(id: String) -> int:
	if id == "":
		return -1
	for i in map["pieces"].size():
		if str(piece(i).get("id", "")) == id:
			return i
	return -1


# The piece a corner started while a tab is being pulled (see _corner_id): put it in the map (or change it)...
func _put_corner(q: Dictionary) -> void:
	var k := _corner_index()
	if k < 0 and not _piece_room(1, [q]):
		return
	if _corner_id == "":
		_corner_id = _new_id()
	q["id"] = _corner_id
	var c := _cleaned_piece(q)
	if k < 0:
		map["pieces"].append(c)
		k = map["pieces"].size() - 1
		nodes.append(_make_node(piece(k), k))
	elif piece(k) != c:
		map["pieces"][k] = c
		_refresh_pulled(k)


# ...or take it out again (the mouse swung back in line).
func _clear_corner() -> void:
	var k := _corner_index()
	if k >= 0:
		_drop_piece(k)
	var kb := _index_of_id(_bend_id)   # (a moat's bend goes with its run)
	if kb >= 0:
		_drop_piece(kb)


func _corner_index() -> int:
	if _corner_id == "":
		return -1
	for i in map["pieces"].size():
		if str(piece(i).get("id", "")) == _corner_id:
			return i
	return -1


# Take one piece out of the map while something else stays selected (the corner run, swung back in).
func _drop_piece(k: int) -> void:
	var keep_id := str(piece(selected).get("id", "")) if selected >= 0 and selected < map["pieces"].size() else ""
	map["pieces"].remove_at(k)
	if k == nodes.size() - 1:   # (the usual case: it was the last one added)
		if is_instance_valid(nodes[k]):
			nodes[k].free()
		nodes.remove_at(k)
	else:
		_rebuild_changed()
	selected = map["pieces"].find(piece_by_id(keep_id)) if keep_id != "" else -1


func piece_by_id(id: String) -> Dictionary:
	for q in map["pieces"]:
		if str(q.get("id", "")) == id:
			return q
	return {}


# A selected structure's pull tabs: [axis, side, where] (axis 0 along the row, 1 across, floors only).
func _ext_steps(p: Dictionary) -> Array:
	var sc := MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
	var b := Basis.from_euler(MapData.rot_rad(p))
	if _is_moat(p):   # (a straight lava moat: one section along its own x; nothing across)
		return [b * Vector3(HollowBuildings.BoneBridge.SEC * sc.x, 0, 0), Vector3.ZERO]
	return [b * Models.row_step(p["model"], sc), b * Models.row_step2(p["model"], sc)]


# A straight lava moat (Ted, Dec 15: "Can the Lava moat (straight, resizable) be extendable also, like many other
# structures?"): pulled by an end tab (or V) it runs on in whole sections ("repeat", like a wall), and swung out to
# the side it turns a corner: a lava_moat_corner at the end and a new straight run out of it (`_moat_corner`).
func _is_moat(p: Dictionary) -> bool:
	return p.get("type", "") == "building" and p.get("kind", "") == "lava_moat"


func _tabs() -> Array:
	if selected < 0 or drag != "" or not can_edit:
		return []
	var p := piece(selected)
	if p["type"] in SLABS:
		return _slab_tabs(p)
	if _is_curb(p):
		return _curb_tabs(p)
	if _is_moat(p):
		var mstep: Vector3 = _ext_steps(p)[0]
		var mbase := MapData.vec(p["pos"]) + Vector3.UP * 1.0
		return [[0, 1, mbase + mstep * (int(p.get("repeat", 1)) - 0.5)], [0, -1, mbase - mstep * 0.5]]
	if p["type"] != "model":
		return []
	var steps := _ext_steps(p)
	var n1 := int(p.get("repeat", 1))
	var n2 := int(p.get("repeat2", 1))
	var base := MapData.vec(p["pos"])
	var sc := MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
	var lift := Vector3.UP * clampf(Models.size(p["model"]).y * sc.y * 0.5, 0.3, 1.5)
	var mid1: Vector3 = steps[0] * (n1 - 1) * 0.5
	var mid2: Vector3 = steps[1] * (n2 - 1) * 0.5
	var out := [
		[0, 1, base + steps[0] * (n1 - 0.5) + mid2 + lift],
		[0, -1, base - steps[0] * 0.5 + mid2 + lift],
	]
	if Models.is_flat(p["model"]):
		out.append([1, 1, base + steps[1] * (n2 - 0.5) + mid1 + lift])
		out.append([1, -1, base - steps[1] * 0.5 + mid1 + lift])
	return out


# A slab's tabs (ground blocks, sidewalks, edgings): one in the middle of each side, [axis, side, where] with
# axis 2 = its own x and 3 = its own z. None when it's tipped up on its side.
func _slab_tabs(p: Dictionary) -> Array:
	var sz := MapData.vec(p["size"])
	var xf := Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"]))
	if (xf.basis * Vector3.UP).y < 0.9:
		return []
	var lift := Vector3.UP * (sz.y + 0.2)
	if EditorRun.RunBend.bends(p):   # (a curve or a cut corner is pulled on from its ends)
		var ends := []
		for s: int in [1, -1]:
			var at: Vector2 = EditorRun.RunBend.end(p, s)[0]
			ends.append([2, s, xf * Vector3(at.x, 0, at.y) + lift])
		return ends
	var e := EditorOutline.edges(p)   # (what a crop left of it)
	var em := e.get_center()
	return [[2, 1, xf * Vector3(e.end.x, 0, em.y) + lift], [2, -1, xf * Vector3(e.position.x, 0, em.y) + lift],
			[3, 1, xf * Vector3(em.x, 0, e.end.y) + lift], [3, -1, xf * Vector3(em.x, 0, e.position.y) + lift]]


# ---- curbs' pull tabs (RL 27 note 5: "add green and blue adjustment spheres to all curb structures, so I can
# just grab and stretch a curb in one direction (without having to go in and manually change the x y z size settings)").
# A green ball at each end (its own x: longer, shorter) and a blue one on each side (its own z: wider, narrower); the
# opposite side stays put. Axis codes 4 (own x) and 5 (own z); the size is still its scale ("size"), 0.1 to 10.

func _is_curb(p: Dictionary) -> bool:
	return p.get("type", "") == "building" and str(p.get("kind", "")) in HollowBuildings.CURBS


func _curb_tabs(p: Dictionary) -> Array:
	var i := index_of(str(p.get("id", ""))) if p.has("id") else selected
	if i < 0:
		i = selected
	if i < 0 or i >= nodes.size() or not is_instance_valid(nodes[i]):
		return []
	var n: Node3D = nodes[i]
	if (n.global_transform.basis.orthonormalized() * Vector3.UP).y < 0.9:
		return []   # (tipped on its side: no tabs, as for slabs)
	var b := _local_box(n)
	var c := b.get_center()
	var y := b.end.y + 0.2
	var xf := n.global_transform
	return [[4, 1, xf * Vector3(b.end.x, y, c.z)], [4, -1, xf * Vector3(b.position.x, y, c.z)],
			[5, 1, xf * Vector3(c.x, y, b.end.z)], [5, -1, xf * Vector3(c.x, y, b.position.z)]]


func _curb_stretch(ray_from: Vector3, ray_dir: Vector3, snap: bool) -> void:
	var p := piece(selected)
	var ai := 0 if _ext_axis == 4 else 2
	var s0 := MapData.vec(_drag_piece["size"]) if _drag_piece.has("size") else Vector3.ONE
	var basis := Basis.from_euler(MapData.rot_rad(_drag_piece))
	var dir := basis * (Vector3.RIGHT if ai == 0 else Vector3.BACK)
	var pos0 := MapData.vec(_drag_piece["pos"])
	# its box at scale 1, in its own space (the node's box is the scaled one)
	var b := _local_box(nodes[selected]) if selected < nodes.size() and is_instance_valid(nodes[selected]) else AABB()
	var cur := MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
	var lo := b.position[ai] / maxf(cur[ai], 0.001)
	var hi := b.end[ai] / maxf(cur[ai], 0.001)
	var f := lo if _ext_side > 0 else hi        # the side that stays put
	var g := hi if _ext_side > 0 else lo        # the side being pulled
	if absf(g - f) < 0.01 or absf(ray_dir.y) < 0.03:
		return
	var top := pos0.y + b.end.y
	var hit = Plane(Vector3.UP, top).intersects_ray(ray_from, ray_dir)
	if hit == null or (hit - pos0).length() > 250.0:
		return
	var fixed := pos0 + dir * f * s0[ai]
	var unit := absf(g - f)
	var length := absf((hit as Vector3 - fixed).dot(dir))
	length = snappedf(length, grid if snap else 0.01)
	var k := clampf(length / unit, 0.1, 10.0)
	var s := s0
	s[ai] = k
	var np := pos0 + dir * f * (s0[ai] - k)
	p["size"] = [snappedf(s.x, 0.001), snappedf(s.y, 0.001), snappedf(s.z, 0.001)]
	p["pos"] = [snappedf(np.x, 0.001), snappedf(np.y, 0.001), snappedf(np.z, 0.001)]
	_refresh_piece(selected)
	_say("%s: %.2f m %s. Let go to finish, Esc to cancel." % [piece_name(p), unit * k, "long" if ai == 0 else "wide"], 999.0)


# Is this tab at an END of the slab (the end of a run, or any side of a square piece)? Ends can turn corners;
# the tabs on a run's long sides just make it wider.
func _slab_end(p: Dictionary, axis_index: int) -> bool:
	if EditorRun.RunBend.bends(p):
		return axis_index == 2
	if GroundBlock.Outline.on(p):   # (nothing square to put a corner piece against)
		return false
	var sz := MapData.vec(p["size"])
	return (sz.x >= sz.z * 0.95) if axis_index == 2 else (sz.z >= sz.x * 0.95)


# Which way a tab points, out from its piece.
func _tab_out(p: Dictionary, axis_index: int, side: int) -> Vector3:
	if axis_index == 2 and EditorRun.RunBend.bends(p):
		var turn: float = EditorRun.RunBend.end(p, side)[1]
		return Basis.from_euler(MapData.rot_rad(p)) * Vector3(cos(turn), 0, sin(turn))
	if axis_index >= 2:
		return Basis.from_euler(MapData.rot_rad(p)) * (Vector3.RIGHT if axis_index in [2, 4] else Vector3.BACK) * float(side)
	return (_ext_steps(p)[axis_index] as Vector3).normalized() * float(side)


func _tab_under(at: Vector2) -> Array:
	for t in _tabs():
		if camera.is_position_behind(t[2]):
			continue
		if camera.unproject_position(t[2]).distance_to(at) < 22.0:
			return [t[0], t[1]]
	return []


# Grab a pull tab: dragging the mouse adds whole copies at that end (or across, for floors).
func pull_tab(axis_index: int, side: int) -> void:
	var how := "stretch" if axis_index >= 2 else "extend"
	begin(how)
	if drag != how:
		return
	_ext_axis = axis_index
	_ext_side = side
	_grabbing = true   # (letting go of the mouse finishes it)
	_say("Extending " + piece_name(piece(selected)) + ": pull it out (or back in), or swing out to the side to turn a corner. Let go to finish, Esc to cancel.", 999.0)
	if how == "stretch":
		_run_begin()


# Stone floor tiles: the ones a paving block can stand in for.
func _is_stone_floor(id: String) -> bool:
	var name := id.get_slice("/", 1)
	return Models.is_flat(id) and ("floor_tile" in name or "floor_stone" in name or "cobble" in name)


# The ground block a floor model can become: paving for stone tiles, the matching natural kind for the dirt and
# path models (Ted, Dec 3: paint them like the other ground), "" for anything else.
func _ground_for(id: String) -> String:
	if _is_stone_floor(id):
		return "paving"
	return GroundBlock.FROM_MODEL.get(id, "")


# Swap the selected floor (a tile, a row or a whole grid of them) for one ground block covering the same
# ground, turned the same way, in the same colour: paving for stone tiles, earth or a path for the dirt and path
# models. Sara's town had 4,755 floor tiles under it: a third of the map's triangles, for a floor. `every`: all
# the floors on the map made of the same tile.
func to_paving(every: bool) -> void:
	if selected < 0 or not _may_edit() or _locked_sel():
		return
	var model := str(piece(selected).get("model", ""))
	if piece(selected)["type"] != "model" or _ground_for(model) == "":
		_say("Select a stone, dirt or path floor first.", 3.0)
		return
	var which := [selected]
	for m in members:
		if piece(m)["type"] == "model" and _ground_for(str(piece(m).get("model", ""))) != "":
			which.append(m)
	if every:
		for i in map["pieces"].size():
			if not i in which and piece(i)["type"] == "model" and str(piece(i).get("model", "")) == model and _claimed_by_other(piece_id(i)) == 0:
				which.append(i)
	_begin_change()
	var tiles := 0
	var kinds := {}
	for i in which:
		var q := piece(i)
		var gk := _ground_for(str(q["model"]))
		kinds[gk] = true
		var look: int = GroundBlock.KINDS.keys().find(gk)
		var sc := MapData.vec(q["size"]) if q.has("size") else Vector3.ONE
		var n1 := int(q.get("repeat", 1))
		var n2 := int(q.get("repeat2", 1))
		var s1 := Models.row_step(q["model"], sc)
		var s2 := Models.row_step2(q["model"], sc)
		var tall := maxf(Models.size(q["model"]).y * sc.y, 0.02)
		var mid := MapData.vec(q["pos"]) + Basis.from_euler(MapData.rot_rad(q)) * (s1 * (n1 - 1) * 0.5 + s2 * (n2 - 1) * 0.5)
		var g := {"type": "ground", "look": look, "pos": [snappedf(mid.x, 0.001), snappedf(mid.y, 0.001), snappedf(mid.z, 0.001)],
				"size": [snappedf(absf(s1.x) * n1 + absf(s2.x) * n2, 0.001), snappedf(tall, 0.001), snappedf(absf(s1.z) * n1 + absf(s2.z) * n2, 0.001)]}
		for key in ["id", "rot", "group", "color"]:
			if q.has(key):
				g[key] = q[key]
		if int(q.get("look", 0)) > 0:
			g["wear"] = int(q["look"])   # (the floor's Appearance carries over: a charred floor makes charred paving)
		map["pieces"][i] = _cleaned_piece(g)
		_refresh_piece(i)
		tiles += n1 * n2
	select(selected, true)
	_sync_inspector()
	_after_change()
	var what := "paving block" if kinds.keys() == ["paving"] else "ground block"
	_say("%d floor tile%s became %d %s%s. Paint or erase squares, or pick another kind or Appearance, in the panel (Ctrl+Z to undo)." % [tiles, "" if tiles == 1 else "s", which.size(), what, "" if which.size() == 1 else "s"], 6.0)


# "Trim to walls" (Ted, Dec 14: floors on his Battleground castle stuck out past its walls and the map's edge, "I
# don't really have a way to do it myself"). Each side of the selected floors (a tile, a row or grid of them, or an
# unpainted ground block) is cut back to just inside the outer face of the outermost wall standing on it, or running
# through it, within TRIM_REACH of that side; where there is none and the floor runs past the map's edge, to the
# edge. It only cuts, never grows. A row keeps its count and every tile shrinks evenly (no odd narrow tile at the end).
const TRIM_REACH := 3.0     # how far in from a floor's edge a wall still counts as that side's wall (first guess)
const TRIM_INSET := 0.015   # a cut floor stops this far inside the wall's face (two faces in one plane flicker)


func trim_to_walls() -> void:
	if selected < 0 or not _may_edit() or _locked_sel():
		return
	var which := [selected]
	for m in members:
		if not m in which:
			which.append(m)
	_begin_change()
	var cut := 0
	var half: float = map["size"]
	for i in which:
		var q := piece(i)
		if not ((q["type"] == "model" and Models.is_flat(str(q.get("model", "")))) or (q["type"] == "ground" and str(q.get("cells", "")) == "")):
			continue
		var box := _trim_box(q)
		if box.is_empty():
			continue
		var want := box.duplicate()
		for side in 4:   # -x, +x, -z, +z
			var ax := 0 if side < 2 else 2   # (box: x at 0/1, z at 2/3)
			var oa := 2 - ax                 # (a wall on that side runs along the other axis)
			var lo := side % 2 == 0
			var edge: float = box[ax] if lo else box[ax + 1]
			var line := INF if lo else -INF
			var covered := false
			for j in map["pieces"].size():
				var w := piece(j)
				if j == i or w["type"] != "model" or Models.is_flat(str(w.get("model", ""))):
					continue
				var wb := _trim_box(w)
				# (a wall: 1.5 m tall or more, long along that side, standing on the floor or reaching up to about its
				# top, alongside it for 0.5 m or more, and in that side's half of the floor: a railing or a partition
				# down the middle is never a side's wall)
				if wb.is_empty() or wb[oa + 1] - wb[oa] < 2.0 * (wb[ax + 1] - wb[ax]) or wb[4] - wb[5] < 1.5 \
						or wb[5] > box[4] + 0.3 or wb[4] < box[4] - 0.3 or minf(wb[oa + 1], box[oa + 1]) - maxf(wb[oa], box[oa]) < 0.5 \
						or ((wb[ax] + wb[ax + 1] < box[ax] + box[ax + 1]) != lo):
					continue
				var face: float = wb[ax] if lo else wb[ax + 1]
				var reach: float = face - edge if lo else edge - face
				if reach > 0.0 and reach <= TRIM_REACH:
					line = minf(line, face) if lo else maxf(line, face)
				elif reach <= 0.0 and edge >= wb[ax] and edge <= wb[ax + 1]:
					covered = true   # (the floor already ends inside this wall)
			if is_finite(line) and not covered:
				want[ax if lo else ax + 1] = line + (TRIM_INSET if lo else -TRIM_INSET)
			elif not covered and not is_finite(line) and (edge < -half if lo else edge > half):
				want[ax if lo else ax + 1] = -half if lo else half
		if want == box or want[1] - want[0] < 0.2 or want[3] - want[2] < 0.2:
			continue
		map["pieces"][i] = _cleaned_piece(_trimmed(q, want))
		_refresh_piece(i)
		cut += 1
	select(selected, true)
	_sync_inspector()
	_after_change()
	_say(("Trimmed %d floor%s back to the walls (Ctrl+Z to undo)." % [cut, "" if cut == 1 else "s"]) if cut > 0
			else "Nothing to trim: select floors that run past a wall or the map's edge (square turns, unpainted ground).", 4.0)


# Where a squarely turned piece lies: [x0, x1, z0, z1, top, bottom] (whole row or grid), or [] for any other turn.
func _trim_box(p: Dictionary) -> Array:
	var r := MapData.rot_rad(p)
	var quarter := fposmod(r.y, PI * 0.5)
	if absf(r.x) > 0.02 or absf(r.z) > 0.02 or (quarter > 0.02 and quarter < PI * 0.5 - 0.02):
		return []
	var ends := _trim_local(p)
	if ends.is_empty():
		return []
	var b := Basis.from_euler(r)
	var a: Vector3 = b * ends[0]
	var c: Vector3 = b * ends[1]
	var pos := MapData.vec(p["pos"])
	return [pos.x + minf(a.x, c.x), pos.x + maxf(a.x, c.x), pos.z + minf(a.z, c.z), pos.z + maxf(a.z, c.z), pos.y + ends[1].y, pos.y]


# A piece's own corners (lowest, highest) around its position, in its own turn.
func _trim_local(p: Dictionary) -> Array:
	if EditorRun.RunBend.bends(p):
		return []
	if p["type"] == "ground":
		var g := MapData.vec(p["size"])
		var ge := EditorOutline.edges(p)
		return [Vector3(ge.position.x, 0, ge.position.y), Vector3(ge.end.x, g.y, ge.end.y)]
	if p["type"] != "model":
		return []
	var sc := MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
	var s := Models.size(p["model"]) * sc
	var far := Models.row_step(p["model"], sc) * (int(p.get("repeat", 1)) - 1) + Models.row_step2(p["model"], sc) * (int(p.get("repeat2", 1)) - 1)
	return [Vector3(-s.x * 0.5, 0, -s.z * 0.5), Vector3(s.x * 0.5, s.y, s.z * 0.5) + far]


# The floor cut to the world box `want` (inside its own): same turn, count and height; tiles shrink evenly.
func _trimmed(p: Dictionary, want: Array) -> Dictionary:
	var q := p.duplicate(true)
	var b := Basis.from_euler(MapData.rot_rad(p))
	var pos := MapData.vec(p["pos"])
	var a: Vector3 = b.inverse() * (Vector3(want[0], 0, want[2]) - pos)
	var c: Vector3 = b.inverse() * (Vector3(want[1], 0, want[3]) - pos)
	var lo := Vector3(minf(a.x, c.x), 0, minf(a.z, c.z))
	var hi := Vector3(maxf(a.x, c.x), 0, maxf(a.z, c.z))
	if p["type"] == "ground" and GroundBlock.Outline.on(p):
		return EditorOutline.trimmed(q, lo, hi)
	if p["type"] == "ground":
		var g := MapData.vec(p["size"])
		var mid := pos + b * ((lo + hi) * 0.5)
		q["pos"] = [snappedf(mid.x, 0.001), pos.y, snappedf(mid.z, 0.001)]
		q["size"] = [snappedf(hi.x - lo.x, 0.001), g.y, snappedf(hi.z - lo.z, 0.001)]
		return q
	var sc := MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
	var base := Models.size(p["model"])
	var along_x: bool = Models.row_step(p["model"], sc).x != 0.0
	var nx := int(p.get("repeat", 1)) if along_x else int(p.get("repeat2", 1))
	var nz := int(p.get("repeat2", 1)) if along_x else int(p.get("repeat", 1))
	var tile := Vector3((hi.x - lo.x) / nx, 0, (hi.z - lo.z) / nz)
	var nsc := Vector3(MapData.r5(tile.x / base.x), sc.y, MapData.r5(tile.z / base.z))
	var first := pos + b * Vector3(lo.x + tile.x * 0.5, 0, lo.z + tile.z * 0.5)
	q["pos"] = [snappedf(first.x, 0.001), pos.y, snappedf(first.z, 0.001)]
	q["size"] = [nsc.x, nsc.y, nsc.z]
	var x_first: bool = Models.row_step(p["model"], nsc).x != 0.0   # (the repeat runs along the longer side)
	q["repeat"] = nx if x_first else nz
	q["repeat2"] = nz if x_first else nx
	return q


func _toggle_local() -> void:
	local_axes = not local_axes
	if _local_check:
		_local_check.set_pressed_no_signal(local_axes)
	if drag == "move":
		_start_move_ray()
	_say("Axes: " + ("the piece's own" if local_axes else "the map's"), 2.0)


func _set_flying(on: bool) -> void:
	flying = on
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func focus_selected() -> void:
	if selected < 0:
		return
	var target := MapData.vec(piece(selected)["pos"])
	var back := camera.global_basis.z
	camera.position = target + back * 10.0 + Vector3.UP * 2.0
	camera.look_at(target)
	_pitch = camera.rotation.x
	_yaw = camera.rotation.y


# Look from exactly here (main.gd: coming back from a test, the view stays where you were).
func set_view(pos: Vector3, pitch: float, yaw: float) -> void:
	_pitch = clampf(pitch, -1.55, 1.55)
	_yaw = yaw
	camera.global_position = pos
	camera.rotation = Vector3(_pitch, _yaw, 0)


func _frame_whole_map() -> void:
	var half: float = map["size"]
	camera.position = Vector3(0, half * 0.9 + 6.0, half + 10.0)
	camera.look_at(Vector3.ZERO)
	_pitch = camera.rotation.x
	_yaw = camera.rotation.y


# A town shop's extras (Ted, Dec 3): the card on the door, the words in the window and how they're lettered.
func _build_shop_row() -> void:
	var TF = Models.TownFronts
	_shop_row = VBoxContainer.new()
	var r1 := HBoxContainer.new()
	_label(r1, "Door card")
	_hours_pick = OptionButton.new()
	_hours_pick.focus_mode = Control.FOCUS_NONE
	_hours_pick.tooltip_text = "The card hanging in a glass shop door"
	for n in TF.hours_names():
		_hours_pick.add_item(n)
	_hours_pick.item_selected.connect(func(i): set_value(selected, "hours", i, "hours"))
	r1.add_child(_hours_pick)
	_shop_row.add_child(r1)
	var r2 := HBoxContainer.new()
	_label(r2, "Window")
	_sign_edit = LineEdit.new()
	_sign_edit.max_length = TF.SIGN_MAX
	_sign_edit.placeholder_text = "Shop name"
	_sign_edit.tooltip_text = "Up to %d letters. Two windows? Put | between their words." % TF.SIGN_MAX
	_sign_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sign_edit.text_submitted.connect(func(_t): _sign_done())
	_sign_edit.focus_exited.connect(_sign_done)
	r2.add_child(_sign_edit)
	_shop_row.add_child(r2)
	var r3 := HBoxContainer.new()
	_label(r3, "Lettering")
	_letters_pick = OptionButton.new()
	_letters_pick.focus_mode = Control.FOCUS_NONE
	for n in TF.letter_names():
		_letters_pick.add_item(n)
	_letters_pick.item_selected.connect(func(i): set_value(selected, "letters", i, "letters"))
	r3.add_child(_letters_pick)
	_shop_row.add_child(r3)
	_shop_row.visible = false
	_inspector.add_child(_shop_row)
	_streets_row = HBoxContainer.new()
	_label(_streets_row, "Streets")
	_street_edits = []
	for k in 2:
		var e := LineEdit.new()
		e.max_length = TF.STREET_MAX
		e.placeholder_text = TF.STREETS[k]
		e.tooltip_text = "The street name on this sign (up to %d letters; empty = %s)" % [TF.STREET_MAX, TF.STREETS[k]]
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		e.text_submitted.connect(func(_t): _streets_done())
		e.focus_exited.connect(_streets_done)
		_streets_row.add_child(e)
		_street_edits.append(e)
	_streets_row.visible = false
	_inspector.add_child(_streets_row)
	var HS = HollowBuildings.HouseShop
	_cshop_row = HBoxContainer.new()
	_label(_cshop_row, "Shop name")
	_cshop_edit = LineEdit.new()
	_cshop_edit.max_length = HS.SIGN_MAX
	_cshop_edit.placeholder_text = "(blank sign)"
	_cshop_edit.tooltip_text = "The name across the front (up to %d letters; empty = a blank sign)" % HS.SIGN_MAX
	_cshop_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cshop_edit.text_submitted.connect(func(_t): _cshop_done())
	_cshop_edit.focus_exited.connect(_cshop_done)
	_cshop_row.add_child(_cshop_edit)
	_cshop_row.visible = false
	_inspector.add_child(_cshop_row)


func _cshop_done() -> void:
	if selected < 0 or selected >= map["pieces"].size():
		return
	var p := piece(selected)
	if p.get("type") != "building" or p.get("kind") != "shop":
		return
	var HS = HollowBuildings.HouseShop
	var t: String = HS.clean_sign(_cshop_edit.text)
	if t != str(p.get("sign", HS.SIGN_DEFAULT)):
		set_value(selected, "sign", t, "sign")
	_cshop_edit.release_focus()


# A traffic light's street names, set on Enter or when a box loses focus (like a shop's window words).
func _plate_done() -> void:
	if selected < 0 or selected >= map["pieces"].size():
		return
	var p := piece(selected)
	if p.get("type") != "model":
		return
	var v: String = load("res://scripts/vehicles.gd").clean_plate(_plate_edit.text)
	if v != str(p.get("plate", "")):
		set_value(selected, "plate", v if v != "" else null, "plate")
	_plate_edit.release_focus()


func _streets_done() -> void:
	if selected < 0 or selected >= map["pieces"].size():
		return
	var p := piece(selected)
	if p.get("type") != "model":
		return
	var TF = Models.TownFronts
	var v: String = TF.clean_streets((_street_edits[0] as LineEdit).text + "|" + (_street_edits[1] as LineEdit).text)
	if v != str(p.get("streets", "")):
		if v == "":
			set_value(selected, "streets", null, "streets")
		else:
			set_value(selected, "streets", v, "streets")
	for e in _street_edits:
		(e as LineEdit).release_focus()


# The window words are set when Enter is pressed or the box loses focus (each change rebuilds the building).
func _sign_done() -> void:
	if selected < 0 or selected >= map["pieces"].size():
		return
	var p := piece(selected)
	if p.get("type") != "model":
		return
	var TF = Models.TownFronts
	var t: String = TF.clean_sign(_sign_edit.text)
	if t != str(p.get("sign", TF.default_sign(str(p.get("model", ""))))):
		set_value(selected, "sign", t, "sign")
	_sign_edit.release_focus()


func _typing() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit


func _process(delta: float) -> void:
	var bob := sin(Time.get_ticks_msec() / 1000.0 * 1.7) * 0.07
	for f in get_tree().get_nodes_in_group("start_floater"):
		(f as Node3D).position.y = bob
	_lock_beat(delta)
	if active() or testing:
		_autosave_tick(delta)
	if not active():
		return
	_sculpt_tick(delta)
	_status_time -= delta
	if _status_time <= 0.0 and status and drag == "" and status.text != "":
		_show_status("")
	# Flying about (Ted, Dec 10: E and Q no longer go up and down; Space and Ctrl do)
	if not _typing() and drag == "" and ui.visible:   # (not under Settings: W may be pressed there to be picked)
		var move := Vector3.ZERO
		if not Input.is_key_pressed(KEY_CTRL) or flying:
			if Input.is_physical_key_pressed(KEY_W): move.z -= 1
			if Input.is_physical_key_pressed(KEY_S): move.z += 1
			if Input.is_physical_key_pressed(KEY_A): move.x -= 1
			if Input.is_physical_key_pressed(KEY_D): move.x += 1
		var up := 0.0
		if flying or not Input.is_key_pressed(KEY_CTRL):
			if Input.is_physical_key_pressed(KEY_SPACE): up += 1
			if flying and Input.is_physical_key_pressed(KEY_CTRL): up -= 1
		if move != Vector3.ZERO or up != 0.0:
			var fast := 3.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0
			var b := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch)
			# (across at the speed Shift + wheel set; up and down as they always were)
			camera.position += (b * move.normalized() * fly_speed + Vector3.UP * up * FLY_SPEED) * fast * delta
	if _speed_save_at > 0 and Time.get_ticks_msec() >= _speed_save_at:
		_save_fly_speed()
	_update_keys_box()
	if _style_box.visible:
		_place_style_box()
	_update_preview()
	if not _unfilled.is_empty():
		_fill_palette(FILL_SOON_MS if _filter_due else FILL_MS)
	_update_palette_where()
	_tend_flyout()
	_tend_pickers()
	if drawer_open():
		_place_drawers()
	_count_time -= delta
	if _count_time <= 0.0:
		_count_time = 0.5
		_update_counts()
	if online:
		_online_tick(delta)
	# The side panels start below the top bar, however tall it's grown (big text wraps it)
	var below := _top_panel.size.y + 4.0
	if absf(_left_panel.offset_top - below) > 0.5:
		_left_panel.offset_top = below
		_right_panel.offset_top = below
	# ...and stop above the shortcut box, however many rows it has
	var above := -(_keys_box.size.y + 10.0)
	if absf(_left_panel.offset_bottom - above) > 0.5:
		_left_panel.offset_bottom = above
		_right_panel.offset_bottom = above
	_stop_button.visible = PropLib.PropAnims.BandPlayer.any_playing()
	_draw_lines()


func _draw_lines() -> void:
	_lines.clear_surfaces()
	_lines_open = false
	if selected >= 0 and selected < nodes.size() and is_instance_valid(nodes[selected]):
		var n: Node3D = nodes[selected]
		var box: AABB = _boxes.get(selected, AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)).grow(0.05)
		var x := n.global_transform
		var c := Color(1.0, 0.9, 0.2)
		for e in [[0, 1], [1, 3], [3, 2], [2, 0], [4, 5], [5, 7], [7, 6], [6, 4], [0, 4], [1, 5], [2, 6], [3, 7]]:
			_line(x * box.get_endpoint(e[0]), x * box.get_endpoint(e[1]), c)
		if drag != "" and axis != "":
			var d := _axis_dir(axis) if drag == "move" else (x.basis * ({"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}[axis] as Vector3)).normalized()
			_line(n.global_position - d * 60.0, n.global_position + d * 60.0, AXIS_COLORS[axis])
	# The rest of the selection, in a paler colour
	for m in members:
		if m >= nodes.size() or not is_instance_valid(nodes[m]):
			continue
		var mn: Node3D = nodes[m]
		var mb: AABB = _boxes.get(m, AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)).grow(0.05)
		var mx := mn.global_transform
		for e in [[0, 1], [1, 3], [3, 2], [2, 0], [4, 5], [5, 7], [7, 6], [6, 4], [0, 4], [1, 5], [2, 6], [3, 7]]:
			_line(mx * mb.get_endpoint(e[0]), mx * mb.get_endpoint(e[1]), Color(1.0, 0.75, 0.35))
	# Pull tabs on a selected structure: glowing balls (seen through walls) with an arrow pointing out
	var sel_p: Dictionary = piece(selected) if selected >= 0 else {}
	var tabs := _tabs()
	while _tab_balls.size() < tabs.size():
		var ball := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radial_segments = 32   # (Godot's default is 64 x 32: ~4000 triangles each; Nov 26 audit)
		sm.rings = 16
		sm.radius = 1.0
		sm.height = 2.0
		ball.mesh = sm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = true
		m.render_priority = 11
		ball.material_override = m
		root.add_child(ball)
		_tab_balls.append(ball)
	for k in _tab_balls.size():
		_tab_balls[k].visible = k < tabs.size()
	for k in tabs.size():
		var t: Array = tabs[k]
		var outward := _tab_out(sel_p, t[0], t[1])
		var c := Color(0.4, 1.0, 0.6) if t[0] == 0 or t[0] == 4 or (t[0] in [2, 3] and _slab_end(sel_p, t[0])) else Color(0.5, 0.8, 1.0)
		var rr := 0.14 * maxf(1.0, camera.global_position.distance_to(t[2]) / 8.0)
		_tab_balls[k].position = t[2]
		_tab_balls[k].scale = Vector3.ONE * rr
		(_tab_balls[k].material_override as StandardMaterial3D).albedo_color = c
		_line(t[2], t[2] + outward * rr * 3.0, c)
	# What the mouse is on in the list of what a trigger switches (power_links.gd)
	if pointed >= 0 and pointed < nodes.size() and is_instance_valid(nodes[pointed]):
		var pb: AABB = _boxes.get(pointed, AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)).grow(0.08)
		var px: Transform3D = nodes[pointed].global_transform
		for e in [[0, 1], [1, 3], [3, 2], [2, 0], [4, 5], [5, 7], [7, 6], [6, 4], [0, 4], [1, 5], [2, 6], [3, 7]]:
			_line(px * pb.get_endpoint(e[0]), px * pb.get_endpoint(e[1]), Color(0.3, 0.8, 1.0))
	# What the other builders have selected, in their colour
	for peer in claims:
		var j := index_of(claims[peer])
		if j < 0 or j >= nodes.size() or not is_instance_valid(nodes[j]):
			continue
		var on: Node3D = nodes[j]
		var ob: AABB = _boxes.get(j, AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)).grow(0.08)
		var ox := on.global_transform
		var oc: Color = builders.get(peer, {}).get("color", Color.WHITE)
		for e in [[0, 1], [1, 3], [3, 2], [2, 0], [4, 5], [5, 7], [7, 6], [6, 4], [0, 4], [1, 5], [2, 6], [3, 7]]:
			_line(ox * ob.get_endpoint(e[0]), ox * ob.get_endpoint(e[1]), oc)
	if _lines_open:
		_lines.surface_end()


var pointed := -1          # (power_links.gd: a piece the mouse is on in an inspector's list)
var _lines_open := false   # (an ImmediateMesh must not be ended with nothing in it)


func _line(a: Vector3, b: Vector3, c: Color) -> void:
	if not _lines_open:
		_lines_open = true
		_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	_lines.surface_set_color(c)
	_lines.surface_add_vertex(a)
	_lines.surface_set_color(c)
	_lines.surface_add_vertex(b)


# ---------------- saving, opening, testing ----------------

# Autosave (Ted, Nov 21): every 10 minutes Creative is open, if anything changed. A map that was saved
# before is saved in place; a new one, or one renamed since, is saved under its name (or "<name> (autosave)"
# if that name is taken by another map, so nothing gets overwritten). Online, only the host has the real map.
const AUTOSAVE_EVERY := 600.0
# Hosting Build together (Ted, Dec 16: a dropped relay lost his work): every 2 minutes, since a lost
# connection used to take every change since the last save with it.
const AUTOSAVE_HOSTING := 120.0
var _autosave_left := AUTOSAVE_EVERY


func _autosave_gap() -> float:
	return AUTOSAVE_HOSTING if online and hosting else AUTOSAVE_EVERY


func _autosave_tick(delta: float) -> void:
	_autosave_left = minf(_autosave_left - delta, _autosave_gap())
	if _autosave_left > 0.0:
		return
	_autosave_left = _autosave_gap()
	autosave()


func autosave() -> bool:
	if not dirty or (online and not hosting) or not may_keep():
		return false
	var was: String = map["name"]
	var target := path
	if target == "" or _renamed():
		target = _new_path()
	elif _changed_on_disk(target):
		target = _copy_path()   # (someone else saved the shared map meanwhile: don't wipe their work)
	var holder := MapData.lock_holder(target)
	if holder != "":
		target = _copy_path()   # (somebody else has that one open: it is theirs to save)
	if target != path and was != _copy_name:
		_rename(_copy_name)   # (its own name too: two maps called the same can't be told apart)
	_stamp()
	if not MapData.save_file(map, target):
		if map["name"] != was:
			_rename(was)
		_say("Autosave: " + _not_saved(target), 8.0)
		return false
	_saved_to(target)
	if holder != "":
		_say("%s has \"%s\" open too, so yours is autosaved as its own map: \"%s\"." % [holder, was, map["name"]], 10.0)
	else:
		_say("Autosaved \"%s\"." % target.get_file().get_basename(), 3.0)
	return true


# The game is closing (main.close_game): unsaved changes go in a map of their own, and the map's file stays as it was last
# saved. Nothing is asked, and only the file is written: in the player's own folder (a copy of a shared map is of no use to
# the others), where the Open list has it as "<name> (unsaved changes)".
func save_on_closing() -> void:
	if map.is_empty() or not dirty or (online and not hosting) or not may_keep():
		return
	if _same_as_file():
		dirty = false
		return
	var shared := shared_save
	shared_save = false
	var target := _new_path() if path == "" or _renamed() else _unsaved_path()
	shared_save = shared
	_stamp()
	var copy := map.duplicate()
	copy["name"] = MapData.clean_setting("name", _copy_name)
	if MapData.save_file(copy, target):
		dirty = false   # (an autosave while the game winds down has nothing left to write)
	print("[creative] closing with unsaved changes: ", "they couldn't be written" if dirty else "kept in a map of their own")


# Does its file hold this very map, apart from who saved it and when? (A change that was undone still counts as one.)
func _same_as_file() -> bool:
	var both := [MapData.load_file(path), MapData.from_text(MapData.to_text(map))]
	for m: Dictionary in both:
		if m.is_empty():
			return false
		m.erase("saved_by")
		m.erase("saved_at")
		MapData.ensure_ids(m)   # (building together gives ids to pieces that have none: enter_online)
	return both[0] == both[1]


# Does the map go by another name than the one in its file? Then it is another map from here on, and the file isn't its.
func _renamed() -> bool:
	return path != "" and MapData.user_path_for(map["name"], MapData.is_shared(path)) != path \
			and MapData.load_file(path).get("name", "") != map["name"]


# Where a map without a file of its own is saved by itself; `_copy_name` is what it is called there.
func _new_path() -> String:
	_copy_name = map["name"]
	var target := MapData.user_path_for(_copy_name, shared_save)
	var n := 1
	while FileAccess.file_exists(target):
		_copy_name = "%s (autosave%s)" % [str(map["name"]).substr(0, 25).strip_edges(), "" if n == 1 else " %d" % n]
		target = MapData.user_path_for(_copy_name, shared_save)
		n += 1
	return target


# Why nothing was written there, in words.
func _not_saved(target: String) -> String:
	var why := MapData.too_much(map)
	if why != "":
		return "This map is too big to save: it couldn't be opened again (%s). Take something out first." % why
	return "Couldn't save to " + ProjectSettings.globalize_path(target)


# Shared maps (Ted, Nov 25): "Shared" next to Save saves into the shared maps folder. Two people can have
# the same shared map open on their own PCs: if the file changed on disk since we opened (or last saved)
# it, someone else saved it, so ours goes in a copy instead of wiping their work.
var shared_save := false
var _shared_check: CheckBox
var _disk_sig := ""      # MapData.disk_sig of our file as we last opened or saved it (its bytes, not its time)


func _remember_disk() -> void:
	_disk_sig = MapData.disk_sig(path)


func _changed_on_disk(target: String) -> bool:
	if target == path and _behind:
		return true   # (opened knowing the last builder's newer save hadn't arrived: ours mustn't land on top of it)
	return target == path and _disk_sig != "" and FileAccess.file_exists(target) and MapData.disk_sig(target) != _disk_sig


var _behind := false     # this map's file is older than the last builder's save (MapData.not_here_yet)


# Every save says who made it and when (shown on opening it, in the lobby, and in handover notes).
func _stamp() -> void:
	map["saved_by"] = _my_name().substr(0, 16)
	map["saved_at"] = int(Time.get_unix_time_from_system())


func _by(m: Dictionary) -> String:
	var n := MapData.saved_note(m)
	return " (saved by %s)" % n if n != "" else ""


func _not_here_note(file_path: String) -> String:
	return "Heads up: %s left \"%s\" with a newer save than the one on this PC. The shared folder hasn't brought it here yet: close Creative and wait a minute (or check Google Drive is syncing), or keep going and your save becomes a copy." % [
		MapData.not_here_yet(file_path), map["name"]]


var _copy_name := ""     # the name the copy `_copy_path` last chose goes by


func _copy_path() -> String:
	var who := _my_name().substr(0, 16)
	# (a name keeps 40 letters: room for a number too, or the search below would never end)
	var base := "%s (%s's copy)" % [str(map["name"]).substr(0, mini(20, 26 - who.length())), who if who != "" else "my"]
	_copy_name = base
	var target := MapData.user_path_for(base, shared_save)
	var n := 2
	while FileAccess.file_exists(target):
		_copy_name = "%s %d" % [base, n]
		target = MapData.user_path_for(_copy_name, shared_save)
		n += 1
	return target


# Where the changes nobody saved are kept as the game closes, and what they are called there (`_copy_name`).
func _unsaved_path() -> String:
	var base := "%s (unsaved changes)" % str(map["name"]).get_slice(" (unsaved changes)", 0).substr(0, 18).strip_edges()   # (as above: room for a number)
	_copy_name = base
	var n := 2
	while FileAccess.file_exists(MapData.user_path_for(_copy_name)):
		_copy_name = "%s %d" % [base, n]
		n += 1
	return MapData.user_path_for(_copy_name)


func _my_name() -> String:
	return main.my_name.strip_edges() if main else ""


# A copy goes by its own name (Ted, Nov 29: "multiple copies of maps with the same name are being created").
func _rename(new_name: String) -> void:
	map["name"] = MapData.clean_setting("name", new_name)
	_sync_settings()


# ---- the lock on a shared map (MapData: one builder at a time) ----
var _held := ""          # the shared map file we hold the lock on
var _saved_here := false # ...and whether we saved it while holding it (letting go then leaves a handover note)
var _beat := 0.0
var _lock_warned := false


# Hold the lock on this map (and let go of the last one). Someone watching a Build together session holds none.
func _hold(file_path: String) -> void:
	if _held != "" and _held != file_path:
		MapData.release_lock(_held, _saved_here)
	if _held != file_path:
		_saved_here = false
	_held = ""
	if file_path == "" or not MapData.is_shared(file_path) or (online and not hosting):
		return
	if MapData.take_lock(file_path, _my_name()):
		_held = file_path
		_beat = MapData.LOCK_BEAT
		_lock_warned = false


func let_go() -> void:
	if _held != "":
		MapData.release_lock(_held, _saved_here)
	_held = ""
	_saved_here = false


func _lock_beat(delta: float) -> void:
	if _held == "":
		return
	_beat -= delta
	if _beat > 0.0:
		return
	_beat = MapData.LOCK_BEAT
	if not MapData.take_lock(_held, _my_name()) and not _lock_warned:
		# (both opened it before the folder had synced: whoever's lock got there holds it)
		_lock_warned = true
		_say("%s opened \"%s\" at the same moment as you and holds it now. If you save, yours goes in a copy: better to join them, in a Creative Session with visitors." % [MapData.lock_holder(_held), map["name"]], 12.0)


# "Sara has "Town" open..." (for a map somebody else holds), or "".
func locked_note(file_path: String) -> String:
	var who := MapData.lock_holder(file_path)
	if who == "" or file_path == _held:
		return ""
	return ("%s has that map open right now, so it's locked. Ask %s to open a Creative Session with visitors, and join it." % [who, who]
			+ " (If %s has closed the game, a copy may still be running hidden on that PC: end Halos & Horns in Task Manager there, and the map frees itself within 4 minutes.)" % who)


# The map is in this file now.
func _saved_to(target: String) -> void:
	path = target
	_behind = false
	_hold(path)
	_saved_here = true
	_remember_disk()
	dirty = false
	_refresh_open_list()
	if online and hosting and main.net != null:
		main.net.build_saved(path)


func save() -> bool:
	if not may_keep():
		_say(ONLY_HOST, 6.0)
		return false
	var target := MapData.user_path_for(map["name"], shared_save)
	if target != _held and locked_note(target) != "":
		_say(locked_note(target) + " (Or save yours under another name.)", 9.0)
		return false
	if _changed_on_disk(target):
		var copy := _copy_path()
		var was: String = map["name"]
		var theirs := MapData.load_file(target)
		_rename(_copy_name)
		_stamp()
		if not MapData.save_file(map, copy):
			_rename(was)
			_say(_not_saved(copy), 8.0)
			return false
		_saved_to(copy)
		_say("Someone else saved \"%s\"%s after you opened it, so yours is saved as its own map: \"%s\"" % [was, _by(theirs), map["name"]], 10.0)
		return true
	if target != path and FileAccess.file_exists(target) and _confirm != "save":
		_confirm = "save"
		_save_button.text = "Replace \"%s\"?" % map["name"]
		_say("There's already a map called \"%s\". Click Save again to replace it, or rename this one." % map["name"], 6.0)
		return false
	_confirm = ""
	_save_button.text = _save_label()
	_stamp()
	if not MapData.save_file(map, target):
		_say(_not_saved(target), 8.0)
		return false
	_saved_to(target)
	_say(("Saved to the shared folder: " if MapData.is_shared(target) else "Saved to ") + ProjectSettings.globalize_path(target), 5.0)
	return true


var _waited_for := ""


# Opened from the list: a big map's pieces are made on a worker, behind the loading screen, and then put in a few a frame. (Dec 25: the
# game stood still for up to half a minute, and the rounds after that for 6 s: a map's props and its ground were still made here.)
var _opening := false

func opening() -> bool:
	return _opening


func open_shown(file_path: String) -> void:
	if _opening:
		return
	if DisplayServer.get_name() == "headless" or online and not hosting or locked_note(file_path) != "":
		open(file_path)
		return
	await _open_slowly(file_path)


func _open_slowly(file_path: String) -> void:
	_opening = true
	process_mode = Node.PROCESS_MODE_DISABLED   # (nothing of Creative's makes pieces or takes a key meanwhile)
	Models.entry("")   # (its catalog, read here first: the worker reads it too)
	var got = await main.OffMain.run(MapData.load_file.bind(file_path), "map file", true)   # (a shared folder may have to fetch it)
	var m: Dictionary = got if got is Dictionary else {}
	if m.get("pieces", []).size() < SHOWN_FROM:
		process_mode = Node.PROCESS_MODE_INHERIT
		_opening = false
		if active() and not testing:
			open(file_path)
		return
	var made: Dictionary = await main.warm_map(m)
	if active() and not testing and not main._closing:
		_ahead = made
		if online:   # (the others' edits come in between two frames: in one go)
			open(file_path)
		elif _open_file(file_path):
			_frame_whole_map()   # (what is drawn first is what will be seen)
			await _rebuild_ground(true)
			if active():
				main._map_screen.step(0.93, "map")
				await _rebuild_all(true)
			if active():
				_opened()
	process_mode = Node.PROCESS_MODE_INHERIT
	_ahead = {}
	await main.warm_done(made)
	_opening = false

const SHOWN_FROM := 40   # (a first guess) a map of fewer pieces is there at once


func open(file_path: String) -> bool:
	if not _open_file(file_path):
		return false
	_rebuild_ground()
	_rebuild_all()
	_opened()
	return true


# The file is this map now; nothing of it stands yet.
func _open_file(file_path: String) -> bool:
	if online and not hosting:
		return false
	if locked_note(file_path) != "":
		_say(locked_note(file_path), 10.0)
		_refresh_open_list()
		return false
	# (the last builder's handover note is here but their save isn't: say so once; opening again opens what's here)
	if MapData.not_here_yet(file_path) != "" and _waited_for != file_path:
		_waited_for = file_path
		_say("%s left \"%s\" with a newer save than the one on this PC: the shared folder hasn't brought it here yet. Wait a minute and open it again (check Google Drive is syncing), or open it again now to work on the older one here (your save will then be a copy)." % [
				MapData.not_here_yet(file_path), MapData.load_file(file_path).get("name", "that map")], 14.0)
		_refresh_open_list()
		return false
	var behind := _waited_for == file_path and MapData.not_here_yet(file_path) != ""
	_waited_for = ""
	var m := MapData.load_file(file_path)
	if m.is_empty():
		_say("Couldn't open that map.", 4.0)
		return false
	if online and MapCost.too_heavy(m):
		_say(MapCost.TOO_HEAVY, 8.0)
		return false
	_end_drag(false)
	_begin_change()
	_next_file()
	map = m
	path = file_path if MapData.is_saveable(file_path) else ""
	shared_save = MapData.is_shared(path)
	_hold(path)
	_remember_disk()
	_behind = behind
	dirty = false
	_shared_reset()
	return true


func _opened() -> void:
	select(-1)
	_sync_settings()
	_frame_whole_map()
	_load_fly_speed()
	_say("Opened \"%s\"%s." % [map["name"], _by(map)] + ("" if path != "" else " (A built-in map: saving makes your own copy.)")
			+ ("" if MapData.too_big(float(map["size"])) == "" else "\n" + MapData.too_big(float(map["size"]))), 6.0)


func new_map() -> void:
	if online and not hosting:
		return
	_end_drag(false)
	_begin_change()
	_next_file()
	map = MapData.empty_map()
	map["author"] = main.my_name.strip_edges()
	map = MapData.clean(map)
	path = ""
	_behind = false
	_hold("")
	dirty = false
	_shared_reset()
	_rebuild_ground()
	_rebuild_all()
	select(-1)
	_sync_settings()
	_frame_whole_map()
	_load_fly_speed()


# A round's first frame needs pipelines that a map only just opened has standing in line behind hundreds of others: pressed right then, the
# game stood still for a minute on a PC new to the map (Dec 25). So it waits here till they are through, and Creative goes on meanwhile.
const READY_MS := 60000   # (a first guess) no longer than this
var _readying := false

func test_play() -> void:
	if _readying:
		return
	if DisplayServer.get_name() != "headless":
		_readying = true
		get_tree().create_timer(0.4).timeout.connect(func() -> void:
			if _readying:
				_say("Getting this map ready to play. It takes longest the first time.", READY_MS / 1000.0))
		await FirstDraw.settle(null, READY_MS)
		_readying = false
		if not active() or testing:
			return   # (left Creative meanwhile, or a round began)
		_say("", 0.0)
	if online:
		if hosting:
			main.net.solo_role = test_role   # (when you're the only one building)
			main.net.build_test_play()
		return
	sleep()
	testing = true
	main.role = test_role
	main.test_map_from_editor(map.duplicate(true))


# What a portal's panel says about where it leads (so nobody has to guess whether two are linked).
func portal_note(i: int) -> String:
	var gates := Portal.from_pieces(map["pieces"])
	var which := 0
	for k in i:
		if map["pieces"][k]["type"] == "portal":
			which += 1
	if which >= gates.size():
		return ""
	var gate: Dictionary = gates[which]
	var back := gates.filter(func(g): return int(g["to"]) == which).size()
	if int(gate["way"]) == 2:
		return "Exit only: nothing goes in here. %s" % ("%d portal(s) on channel %d lead to it." % [back, gate["channel"]] if back > 0 else "Nothing leads to it yet: put an entrance on channel %d." % gate["channel"])
	if int(gate["to"]) < 0:
		return "Leads nowhere yet: place another portal on channel %d (not an entrance-only one)." % gate["channel"]
	var at: Vector3 = (gates[int(gate["to"])]["xf"] as Transform3D).origin
	var two_way: bool = int(gates[int(gate["to"])]["to"]) == which
	return "Leads to the portal at %d, %d, %d%s. Turn it with R (X / Y / Z for one axis): upright, flat on the floor, or any angle." % [roundi(at.x), roundi(at.y), roundi(at.z),
			" and back again" if two_way else " (one way)"]


# "Leave Creative?" (Ted, Nov 28: "hitting escape opens a do you want to close window, and then you can leave
# or stop and save or whatever"). Esc with nothing to cancel opens it; Esc again, or Keep building, shuts it.
var _leave_holder: Control
var _leave_room: VBoxContainer
var _leave_text: Label
var _leave_buttons: VBoxContainer


func leave_asked() -> bool:
	return _leave_holder != null and _leave_holder.visible


func ask_leave() -> void:
	if _leave_holder == null:
		_leave_holder = ColorRect.new()
		(_leave_holder as ColorRect).color = Color(0, 0, 0, 0.45)
		_leave_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
		_leave_holder.mouse_filter = Control.MOUSE_FILTER_STOP   # (nothing behind it can be clicked)
		ui.add_child(_leave_holder)
		var centre := CenterContainer.new()
		centre.set_anchors_preset(Control.PRESET_FULL_RECT)
		_leave_holder.add_child(centre)
		var panel := PanelContainer.new()
		centre.add_child(panel)
		var under := panel.get_theme_stylebox("panel").duplicate()
		if under is StyleBoxFlat:
			under.bg_color = Color(0.22, 0.22, 0.22, 0.97)   # (in big writing it lies over the keys' list: a code has to be read off it)
			panel.add_theme_stylebox_override("panel", under)
		var pad := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			pad.add_theme_constant_override("margin_" + side, 18)
		panel.add_child(pad)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 10)
		pad.add_child(box)
		_leave_room = VBoxContainer.new()
		_leave_room.add_theme_constant_override("separation", 6)
		box.add_child(_leave_room)
		_leave_text = Label.new()
		_leave_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(_leave_text)
		_leave_buttons = VBoxContainer.new()
		_leave_buttons.add_theme_constant_override("separation", 6)
		box.add_child(_leave_buttons)
	for c in _leave_buttons.get_children() + _leave_room.get_children():
		c.free()
	var shut := func(): _leave_holder.visible = false
	_leave_room.visible = online
	if online:
		_say_the_room(shut)
	if online and hosting:
		_leave_text.text = "Finished building?\nEveryone goes back to the lobby, with this map ready to play."
		_small_button(_leave_buttons, "Done building", func():
			shut.call()
			main.net.build_end())
		_small_button(_leave_buttons, "Save, and keep building", func():
			shut.call()
			save())
	elif online:
		_leave_text.text = "Leave the game?\n(%s)" % _copy_note()
		if may_keep():
			_small_button(_leave_buttons, "Save a copy, then leave", func():
				shut.call()
				if save():
					main.leave_online_building())
		_small_button(_leave_buttons, "Leave", func():
			shut.call()
			main.leave_online_building())
	else:
		_leave_text.text = "Leave Creative?" + ("\nYou have unsaved changes." if dirty else "")
		_small_button(_leave_buttons, "Save and leave", func():
			shut.call()
			if save():
				main.leave_editor())
		_small_button(_leave_buttons, "Leave without saving" if dirty else "Leave", func():
			shut.call()
			main.leave_editor())
		_small_button(_leave_buttons, "Save, and keep building", func():
			shut.call()
			save())
	_small_button(_leave_buttons, "Keep building  (Esc)", shut)
	_leave_holder.visible = true


# With visitors: how they get in, as long as the room is open (its code, or the addresses of a room without one), and for the host who
# is here. The status line only shows the code while it is new.
func _say_the_room(shut: Callable) -> void:
	var code: String = main._room_code
	if code != "":
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation", 12)
		_leave_room.add_child(line)
		var l := Label.new()
		l.text = "Room code:  " + code
		l.add_theme_font_size_override("font_size", 24)
		l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.38))
		line.add_child(l)
		var copy := _small_button(line, "Copy", func(): pass)
		copy.pressed.connect(func():
			DisplayServer.clipboard_set(code)
			copy.text = "Copied")
	elif hosting:
		var l := Label.new()
		l.text = "Opening a room..." if main.net.room_on() != "" else main.menu_pages["lobby"].ways_in()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_leave_room.add_child(l)
	if hosting:
		var here: int = main.net.peers.values().filter(func(p): return not p.has("kicked")).size()
		_small_button(_leave_room, "Players  (%d)" % here, func():
			shut.call()
			main.open_players_from_editor())
	_leave_room.add_child(HSeparator.new())


# The room has its code now, or we know our address.
func room_told() -> void:
	if leave_asked():
		ask_leave()


func _copy_note() -> String:
	return "Save a copy first if you want one." if may_keep() else ONLY_HOST


func _try_exit() -> void:
	if online and hosting:
		main.net.build_end()   # everyone back to the lobby, with the map ready to play
		return
	if online and _confirm != "exit":
		_confirm = "exit"
		_exit_button.text = "Leave the game?"
		_say("This leaves the game. (%s) Click again to leave." % _copy_note(), 5.0)
		return
	if not online and dirty and _confirm != "exit":
		_confirm = "exit"
		_exit_button.text = "Leave without saving?"
		_say("You have unsaved changes. Click again to leave anyway.", 5.0)
		return
	_confirm = ""
	_exit_button.text = _exit_label()
	if online:
		main.leave_online_building()
		return
	main.leave_editor()


# ---------------- building together (online) ----------------
# The host's copy of the map is the real one. Every change made here is turned into small edits
# ("put this piece", "remove that one", "change this setting") by comparing the map with the last
# shared copy (_synced), and sent to the host, who checks them and passes them on to everyone else.
# Pieces have ids so edits can name them. A piece someone has selected is theirs until they let go.
# Undo only takes back your own changes.

func enter_online(start_map: Dictionary, start_path: String, is_host: bool, allowed: bool) -> void:
	# (back from a test round: what wasn't saved before it still isn't)
	var unsaved: bool = is_host and dirty and map.get("name") == start_map.get("name") and map.get("pieces") == start_map.get("pieces")
	enter(start_map, start_path, "", unsaved)
	online = true
	hosting = is_host
	_map_of = 0 if is_host else NOT_TOLD
	_id_prefix = "p%d%s-" % [multiplayer.get_unique_id() % 1000000000, _rand_tag()]
	MapData.ensure_ids(map, "m")
	_synced = _shared_view(map)
	set_can_edit(allowed)
	_online_ui()
	_say("Building together! Everyone's changes show up for everyone. Whoever selects a piece has it to themselves." if allowed else LOOKING, 8.0)


const LOOKING := "You're looking around. The host can let you build."


# ---- whose map this is ----
# In somebody else's Build together the map is theirs, and stays so after we have left. We keep a copy of it, or of a part of it, only if they
# have let us: us, and this very map (Ted, Dec 27: "The rights to build are not enough"). Whatever keeps a map asks may_keep(): saving, autosave,
# closing the game, a lost connection, Creative's memory of its last map, the menu behind it (main.gd), and Ctrl + C (_off_this_map).
const ONLY_HOST := "Only the host can let you save a copy of this map."
const HOST_LETS := "The host let you save a copy of this map."
const NOT_TOLD := -1
var _map_of := 0           # 0: ours. Else the host's, by its number in their room (NOT_TOLD: they are about to say)
var _host_lets := false

func may_keep() -> bool:
	return _map_of == 0 or _host_lets


# From the host, with each map and whenever they click.
func host_lets_keep(no: int, allowed: bool) -> void:
	if not online or hosting:
		return
	var news := _map_of == no and _host_lets != allowed
	_map_of = no
	_host_lets = allowed
	_confirm = ""
	_online_ui()
	if leave_asked():
		ask_leave()
	if news:
		_say(HOST_LETS if allowed else "The host took that back: you can't save a copy of this map any more.", 8.0)


# Another map comes now. What Ctrl + C kept of this one is ours to take along only if the map is.
func _off_this_map() -> void:
	if may_keep() and not _kept.is_empty() and _kept["of"] == _map_of:
		_kept["of"] = 0
	_map_of = 0
	_host_lets = false


# Host: these have just come in, and can only look around so far.
func visitors(names: Array) -> void:
	_say("%s can look around, and change nothing. To let them build, click \"View only\" by %s, under Builders." % [
			", ".join(names), "their name" if names.size() == 1 else "a name"], 15.0)


func _may_edit() -> bool:
	if online and not can_edit:
		_say(LOOKING, 3.0)
		return false
	return true


func piece_id(i: int) -> String:
	if i < 0 or i >= map["pieces"].size():
		return ""
	return map["pieces"][i].get("id", "")


func index_of(id: String) -> int:
	if id == "":
		return -1
	for i in map["pieces"].size():
		if map["pieces"][i].get("id", "") == id:
			return i
	return -1


# Who else has this piece selected (0: nobody).
func _claimed_by_other(id: String) -> int:
	if id == "":
		return 0
	for peer in claims:
		if claims[peer] == id:
			return peer
	return 0


func _shared_view(m: Dictionary) -> Dictionary:
	var ps := {}
	for p in m["pieces"]:
		ps[p.get("id", "")] = p.duplicate(true)
	var st := {}
	for k in MapData.SETTING_KEYS:
		st[k] = m.get(k, false if k == "snowed" else "" if k in ["sky", "mood"] else [])   # ([]: a square map has no outline)
	return {"pieces": ps, "settings": st}


# What's changed here since the last shared copy, as edits.
func _diff_ops() -> Array:
	var now := _shared_view(map)
	var ops := []
	for k in MapData.SETTING_KEYS:
		if now["settings"][k] != _synced["settings"].get(k):
			ops.append({"o": "set", "k": k, "v": now["settings"][k]})
	for id in now["pieces"]:
		if not _synced["pieces"].has(id) or _synced["pieces"][id] != now["pieces"][id]:
			ops.append({"o": "put", "id": id, "p": now["pieces"][id]})
	for id in _synced["pieces"]:
		if not now["pieces"].has(id):
			ops.append({"o": "del", "id": id})
	return ops


func _apply_synced(op: Dictionary) -> void:
	match op["o"]:
		"set": _synced["settings"][op["k"]] = op["v"]
		"put": _synced["pieces"][op["id"]] = op["p"].duplicate(true)
		"del": _synced["pieces"].erase(op["id"])


static func _op_key(op: Dictionary) -> String:
	return "setting:" + op["k"] if op["o"] == "set" else op["id"]


# Something changed here: send it.
func _after_change() -> void:
	_locks_changed()
	if not online or map.is_empty():
		return
	var ops := _diff_ops()
	if ops.is_empty():
		return
	for op in ops:
		_apply_synced(op)
	if not _undoing and not _undo_touched.is_empty():
		for op in ops:
			_undo_touched.back()[_op_key(op)] = true
	main.net.build_send_ops(ops)


# The host opened another map or started a new one: that's everyone's map now.
func _shared_reset() -> void:
	if not online:
		return
	MapData.ensure_ids(map, "m%s-" % _rand_tag())
	_synced = _shared_view(map)
	_undo.clear()
	_redo.clear()
	_undo_touched.clear()
	_redo_touched.clear()
	_undo_files.clear()
	_redo_files.clear()
	if hosting:
		main.net.build_reset()


# From the host: the whole map, replaced (the host opened or started one).
func load_shared(new_map: Dictionary) -> void:
	_end_drag(false)
	if placing == COPY:
		placing = ""
		_clip.clear()
		_clear_preview()
	_off_this_map()
	_map_of = NOT_TOLD
	path = ""   # (a copy we saved was of the one before)
	map = MapData.clean(new_map)
	MapData.ensure_ids(map, "m")
	_synced = _shared_view(map)
	_undo.clear()
	_redo.clear()
	_undo_touched.clear()
	_redo_touched.clear()
	_undo_files.clear()
	_redo_files.clear()
	_rebuild_ground()
	_rebuild_all()
	select(-1)
	_sync_settings()
	_load_fly_speed()
	_say("The host opened \"%s\"." % map["name"], 5.0)


# Edits from someone else (or the host putting ours right): apply them without touching our undo. `check` (the host's
# say on a guest's edits): each one as it will be made, or {} to leave it out; it sees the ones before it.
func apply_remote(ops: Array, check := Callable()) -> void:
	if map.is_empty():
		return
	_locks_changed()   # (someone else's lock or unlock shows here too)
	var sel_id := piece_id(selected)
	var mates := {}   # (the rest of the selection, and of what is being dragged, by their ids too)
	for m in members + _member_start.keys():
		mates[m] = piece_id(m)
	var were := members.duplicate()
	var rebuild := false
	var ground := false
	var settings := false
	for said in ops:
		var op = check.call(said) if check.is_valid() else said
		if typeof(op) != TYPE_DICTIONARY:
			continue
		var clean_op := {}
		match op.get("o"):
			"set":
				var v = MapData.clean_setting(op.get("k"), op.get("v"))
				if v == null:
					continue
				map[op["k"]] = v
				if op["k"] in ["outline", "sky", "mood"] and v.is_empty():
					map.erase(op["k"])   # (square; the usual sky, the game's own light)
				settings = true
				if op["k"] in ["size", "ground_color", "wall_color", "terrain", "outline", "backdrop", "weather", "snowed"]:
					ground = true
				clean_op = {"o": "set", "k": op["k"], "v": v}
			"put":
				var p := MapData.clean_piece(op.get("p"))
				if p.is_empty() or p.get("id", "") == "":
					continue
				var i := index_of(p["id"])
				if i >= 0:
					map["pieces"][i] = p
					if p["id"] == sel_id and drag != "":   # (by its id: one deleted before it moved them all up)
						_drag_piece = p.duplicate(true)
					if not rebuild:
						_refresh_piece(i)
				else:
					map["pieces"].append(p)
					if not rebuild:
						nodes.append(_make_node(p, map["pieces"].size() - 1))
				clean_op = {"o": "put", "id": p["id"], "p": p}
			"del":
				var id := str(op.get("id", ""))
				var i := index_of(id)
				if i >= 0:
					map["pieces"].remove_at(i)
					rebuild = true
				clean_op = {"o": "del", "id": id}
			_:
				continue
		_apply_synced(clean_op)
	if map["weather"] != "snow" or map.get("snowed") == false:
		map.erase("snowed")   # (as MapData.clean has it)
	for k in ["sky", "mood"]:
		if map.get(k) == "":
			map.erase(k)
	dirty = true
	if rebuild:
		_rebuild_changed()
		_follow_mates(were, mates)
	if ground:
		_rebuild_ground()
		_relight()
	if settings:
		_sync_settings()
	var si := index_of(sel_id)
	if si != selected:
		if si < 0:
			drag = ""
			_finish_pulled()   # (what was pulled along with it)
			_say("Someone removed the piece you had selected.", 3.0)
		select(si, si >= 0)
	elif selected >= 0:
		_sync_inspector()


# Pieces are gone from the map: the rest of the selection (`were`) and what is being dragged with the piece in hand are at
# other places in the list now. `mates`: their old places -> their ids.
func _follow_mates(were: Array, mates: Dictionary) -> void:
	for m in mates.keys():
		var now := index_of(mates[m])
		if now >= 0:
			mates[m] = now
		else:
			mates.erase(m)
	members = were.filter(func(m: int) -> bool: return mates.has(m)).map(func(m: int) -> int: return mates[m])
	var start := {}
	var before := {}
	for m in _member_start:
		if mates.has(m):
			start[mates[m]] = _member_start[m]
			before[mates[m]] = _member_before[m]
	_member_start = start
	_member_before = before


# Undo/redo online: put back just these pieces and settings, as they were in that snapshot.
func _restore_parts(old: Dictionary, touched: Dictionary) -> void:
	var sel_id := piece_id(selected)
	var olds := {}
	for p in old["pieces"]:
		olds[p.get("id", "")] = p
	var ground := false
	var skipped := 0
	for key in touched:
		if key.begins_with("setting:"):
			var k: String = key.substr(8)
			map[k] = old.get(k, "" if k in ["sky", "mood"] else [])
			if k in ["outline", "sky", "mood"] and map[k].is_empty():
				map.erase(k)   # (square; the usual sky; the game's own light)
			if k in ["size", "ground_color", "wall_color", "terrain", "outline", "backdrop", "weather"]:
				ground = true
			continue
		if _claimed_by_other(key) != 0:
			skipped += 1   # someone's working on it right now: leave it
			continue
		var i := index_of(key)
		if olds.has(key):
			if i >= 0:
				map["pieces"][i] = olds[key].duplicate(true)
			else:
				map["pieces"].append(olds[key].duplicate(true))
		elif i >= 0:
			map["pieces"].remove_at(i)
	map = MapData.clean(map)
	dirty = true
	_change_tag = ""
	_rebuild_changed()
	if ground:
		_rebuild_ground()
	_sync_settings()
	select(index_of(sel_id))
	if skipped > 0:
		_say("Someone else is working on part of that, so it stayed as it is.", 3.0)
	_undoing = true
	_after_change()
	_undoing = false


func set_can_edit(allowed: bool) -> void:
	var was := can_edit
	can_edit = allowed
	if not allowed:
		_end_drag(false)
		placing = ""
		_clear_preview()
		select(-1)
	_online_ui()
	if online and was != allowed:
		_say("The host let you build." if allowed else "The host made you view-only: you can look around, but not change anything.", 6.0)


# The host said no: someone else got that piece first.
func claim_denied(id: String) -> void:
	_my_claim = ""
	if piece_id(selected) == id:
		_end_drag(false)
		selected = -1
		_sync_inspector()
		_say("Someone else grabbed that one first.", 3.0)


# From the host, ten times a second: where everyone else is and what they have selected.
# Each entry: [peer, name, camera position, Vector2(pitch, yaw), selected piece id, colour number, can build]
func apply_builders(list: Array) -> void:
	var seen := {}
	claims.clear()
	for e in list:
		if typeof(e) != TYPE_ARRAY or e.size() < 7:
			continue
		var peer := int(e[0])
		seen[peer] = true
		var color: Color = BUILDER_COLORS[int(e[5]) % BUILDER_COLORS.size()]
		builders[peer] = {"name": str(e[1]), "pos": e[2], "rot": e[3], "color": color, "can": bool(e[6])}
		if str(e[4]) != "":
			claims[peer] = str(e[4])
		if not _ghosts.has(peer):
			_ghosts[peer] = _make_ghost(str(e[1]), color)
			_ghosts[peer].position = e[2]
	for peer in builders.keys():
		if not seen.has(peer):
			builders.erase(peer)
			if _ghosts.has(peer):
				_ghosts[peer].queue_free()
				_ghosts.erase(peer)
	if hosting:
		_refresh_builders_panel()


# Another builder, as everyone sees them: a glowing ball with a pointy nose (where they're looking) and their name.
func _make_ghost(who: String, color: Color) -> Node3D:
	var g := Node3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.8
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radial_segments = 20   # (Godot's default is 64 x 32: ~4000 triangles each; Nov 26 audit)
	sm.rings = 10
	sm.radius = 0.35
	sm.height = 0.7
	head.mesh = sm
	head.material_override = m
	g.add_child(head)
	var nose := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.18
	cm.height = 0.45
	nose.mesh = cm
	nose.material_override = m
	nose.rotation.x = -PI / 2
	nose.position.z = -0.45
	g.add_child(nose)
	var tag := Label3D.new()
	tag.text = who
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.font_size = 48
	tag.outline_size = 10
	tag.modulate = color
	tag.position.y = 0.75
	g.add_child(tag)
	root.add_child(g)
	return g


# Host: who can build (whoever the host lets, with a click here).
func _refresh_builders_panel() -> void:
	var sig := ""
	for peer in builders:
		sig += "%d:%s:%s:%s;" % [peer, builders[peer]["name"], builders[peer]["can"], main.net.may_save(peer)]
	if sig == _builders_sig:
		return
	_builders_sig = sig
	for c in _builders_box.get_children():
		c.queue_free()
	_label(_builders_box, "Builders")
	if builders.is_empty():
		_label(_builders_box, "  (nobody else here yet)")
	for peer in builders:
		# A big green / red switch per builder (Wife's notes, Nov 21: the little checkbox was easy to miss)
		var who: String = builders[peer]["name"]
		# (their name over the two switches: a long one has no room beside them)
		var name_lbl := _label(_builders_box, who)
		name_lbl.add_theme_color_override("font_color", builders[peer]["color"])
		var row := HBoxContainer.new()
		var pid: int = peer
		_switch(row, "✔ Can build", "✖ View only", builders[peer]["can"], func(on: bool): main.net.build_set_can(pid, on)).tooltip_text = \
				"May %s change this map? One click, till the room closes" % who
		_switch(row, "✔ Can save", "✖ Can't save", main.net.may_save(peer), func(on: bool): main.net.build_set_save(pid, on)).tooltip_text = \
				"May %s save a copy of this map, to keep? One click, for this map only, till the room closes" % who
		_builders_box.add_child(row)


# A big switch, green when it is on and red when it is off.
func _switch(row: Control, yes: String, no: String, now_on: bool, clicked: Callable) -> Button:
	var sw := Button.new()
	sw.toggle_mode = true
	sw.focus_mode = Control.FOCUS_NONE
	sw.custom_minimum_size = Vector2(120, 34)
	sw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var paint := func(on: bool) -> void:
		sw.text = yes if on else no
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0.15, 0.55, 0.25) if on else Color(0.6, 0.15, 0.15)
			if st.begins_with("hover"):
				box.bg_color = box.bg_color.lightened(0.15)
			box.set_corner_radius_all(6)
			box.set_border_width_all(2)
			box.border_color = Color(1, 1, 1, 0.6)
			sw.add_theme_stylebox_override(st, box)
	sw.button_pressed = now_on
	paint.call(now_on)
	sw.toggled.connect(func(on: bool):
		paint.call(on)
		clicked.call(on))
	row.add_child(sw)
	return sw


func _online_ui() -> void:
	if _new_button == null:
		return
	var full := not online or hosting
	_new_button.visible = full
	_open_pick.visible = full
	_test_button.visible = full
	_save_button.text = _save_label()
	_save_button.visible = may_keep()
	_shared_check.visible = may_keep()
	_copy_line.visible = online and not hosting
	_copy_line.text = HOST_LETS if may_keep() else ONLY_HOST
	_exit_button.text = _exit_label()
	_left_panel.visible = can_edit
	_builders_box.visible = online and hosting
	if not (online and hosting):
		_builders_sig = ""
		for c in _builders_box.get_children():
			c.queue_free()
	elif _builders_box.get_child_count() == 0:
		_builders_sig = "-"
		_refresh_builders_panel()


func _save_label() -> String:
	return "Save a copy" if online and not hosting else "Save"


func _exit_label() -> String:
	if online:
		return "Done building" if hosting else "Leave game"
	return "Exit"


func _online_tick(delta: float) -> void:
	_cam_accum += delta
	if _cam_accum >= 1.0 / CAM_RATE:
		_cam_accum = 0.0
		main.net.build_send_cam(camera.global_position, Vector2(_pitch, _yaw))
	for peer in _ghosts:
		var g: Node3D = _ghosts[peer]
		var info: Dictionary = builders.get(peer, {})
		if info.is_empty():
			continue
		g.position = g.position.lerp(info["pos"], minf(1.0, delta * 10.0))
		var r: Vector2 = info["rot"]
		g.rotation = Vector3(r.x, r.y, 0.0)


# ---------------- the placement preview ----------------
# With a piece picked on the left, a see-through copy follows the mouse to show where a click puts it.

# Shift + wheel: turn the piece about to be placed, or else the selected one, around the up axis
# (relative to the map, whatever way it already faces).
func wheel_turn(degrees: float) -> void:
	if placing != "":
		if placing == COPY:
			_clip_yaw = wrapf(_clip_yaw + degrees, -180.0, 180.0)
			_say("Turned the copy %d degrees" % roundi(_clip_yaw), 2.0)
			return
		place_yaw = wrapf(place_yaw + degrees, -180.0, 180.0)
		_say("Turned to %d degrees (Shift + wheel; hold Alt for fine)" % roundi(place_yaw), 2.0)
		return
	if selected < 0 or not piece(selected)["type"] in ROTATES or _locked_sel():
		return
	var b := Basis(Vector3.UP, deg_to_rad(degrees)) * Basis.from_euler(MapData.rot_rad(piece(selected)))
	var e := b.get_euler()
	set_value(selected, "rot", Vector3(rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z)), "wheel-turn")


# Ctrl + wheel: the selected structure's appearance (weathered, clean, mossy, charred...). (Sara, Dec 7: "rename it
# from 'Look' to 'Appearance'"; the map still calls it "look".) Paving, slabs and tarmac go through their own
# Appearance ("wear"); other ground blocks through their kind.
func cycle_look(dir: int) -> void:
	var t: String = piece(selected)["type"] if selected >= 0 else ""
	if not t in ["model", "window", "bouncy", "bouncy_once", "bouncy_super", "ground", "building"]:
		_say("Appearances are for structures, window pictures and bouncy pads.", 2.5)
		return
	if _wears(piece(selected)):
		var wear := posmod(int(piece(selected).get("wear", 0)) + dir, Models.LOOK_NAMES.size())
		set_value(selected, "wear", wear, "wear")
		_say("Appearance: %s  (Ctrl + wheel for the next)" % Models.LOOK_NAMES[wear], 2.5)
		return
	_fill_looks(t)
	if _look_pick.item_count == 0:   # (hooks, lights, plants: built the same whatever the look)
		_say("This one has no other appearances.", 2.5)
		return
	var look := posmod(int(piece(selected).get("look", 0)) + dir, _look_pick.item_count)
	if t == "ground":   # (past foam and clouds: they would cut a big block down to their own size, and a map holds few clouds)
		var kinds: Array = GroundBlock.KINDS.keys()
		while kinds[look] in GroundBlock.SOFT or kinds[look] == GroundBlock.BOOKS or kinds[look] in GroundBlock.OLD_GRASS:   # (nor into a row of books, nor the old grasses)
			look = posmod(look + dir, kinds.size())
		_pick_ground_kind(kinds[look])
	else:
		set_value(selected, "look", look, "look")
	_say("%s: %s  (Ctrl + wheel for the next)" % ["Kind" if t == "ground" else "Appearance", _look_pick.get_item_text(look)], 2.5)


# A ground block that takes an Appearance (paving, slabs, tarmac: GroundBlock.WEARS).
func _wears(p: Dictionary) -> bool:
	if p.get("type", "") != "ground":
		return false
	var gk: Array = GroundBlock.KINDS.keys()
	return GroundBlock.takes_wear(gk[clampi(int(p.get("look", 0)), 0, gk.size() - 1)])


# Alt + wheel: the selected piece bigger or smaller, keeping its proportions.
func wheel_size(factor: float) -> void:
	if selected < 0 or _locked_sel():
		return
	var p := piece(selected)
	match p["type"]:
		"model":
			var s := MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
			s = (s * factor).clamp(Vector3.ONE * 0.1, Vector3.ONE * 10.0)
			set_value(selected, "size", s, "wheel-size")
			_say("Size: " + size_words(piece(selected)), 1.5)
		"building":
			if HollowBuildings.scalable(str(p.get("kind", ""))):
				var bs := MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
				set_value(selected, "size", (bs * factor).clamp(Vector3.ONE * (_least(p) if LifeSize.of(p) > 0.0 else 0.25), Vector3.ONE * 4.0), "wheel-size")
				_say("Size: " + size_words(piece(selected)), 1.5)
		"block", "cylinder", "ice", "water", "sidewalk", "window", "ground":
			set_value(selected, "size", MapData.vec(p["size"]) * factor, "wheel-size")
		"portal":
			set_value(selected, "radius", clampf(snappedf(float(p.get("radius", 1.2)) * factor, 0.05), Portal.MIN_RADIUS, Portal.MAX_RADIUS), "wheel-size")
		"effect":
			set_value(selected, "scale", clampf(snappedf(float(p.get("scale", 1.0)) * factor, 0.05), MapFx.MIN_SIZE, MapFx.MAX_SIZE), "wheel-size")
		"prop":   # evenly only (Sara, Nov 25), and a demon disguised as it matches its size
			var was := float(p.get("scale", 1.0))
			var by := 0.1 if was > 0.35 or (was > 0.25 and factor > 1.0) else (0.05 if was > 0.25 else 0.02)   # (small steps for what is small)
			var k := PropLib.snap_scale(was + (by if factor > 1.0 else -by), str(p.get("prop", "")))
			set_value(selected, "scale", k, "wheel-size")
			_say("Prop size: %d%%" % roundi(k * 100.0), 1.5)


# Arrow keys: move the selected piece one snap step, along the map's axis nearest to where we're looking.
# Shift + arrow: slide the selected piece that way until it touches the next piece (never into it).
func slide_to_touch(key: Key) -> void:
	if _locked_sel():
		return
	var move := _nudge_dir(key)
	var box := _world_box(selected)
	if box.size == Vector3.ZERO:
		return
	var best := 50.0
	for i in map["pieces"].size():
		if i == selected or GroundBlock.kind_of(piece(i)) in GroundBlock.SOFT:   # (nothing rests against foam or a cloud)
			continue
		var other := _world_box(i)
		if other.size == Vector3.ZERO:
			continue
		# only things in the way: overlapping across the other two axes
		var hit := true
		for a in 3:
			if absf(move[a]) > 0.5:
				continue
			if box.position[a] >= other.end[a] - 0.001 or box.end[a] <= other.position[a] + 0.001:
				hit = false
		if not hit:
			continue
		for a in 3:
			if move[a] > 0.5 and other.position[a] >= box.end[a] - 0.001:
				best = minf(best, other.position[a] - box.end[a])
			elif move[a] < -0.5 and other.end[a] <= box.position[a] + 0.001:
				best = minf(best, box.position[a] - other.end[a])
	if best >= 50.0:
		_say("Nothing that way to slide up against.", 3.0)
		return
	if not _may_edit():
		return
	_begin_change("slide")   # (before the others move: undo puts them back too)
	_shift_members(move * best)
	set_value(selected, "pos", MapData.vec(piece(selected)["pos"]) + move * best, "slide")
	_say("Slid %.2f m, up against the next piece." % best, 3.0)


func _world_box(i: int) -> AABB:
	if i < 0 or i >= nodes.size() or not is_instance_valid(nodes[i]) or not _boxes.has(i):
		return AABB()
	return (nodes[i] as Node3D).global_transform * (_boxes[i] as AABB)


func _nudge_dir(key: Key) -> Vector3:
	var fwd := -camera.global_basis.z
	fwd.y = 0.0
	var ax := Vector3.FORWARD
	if fwd.length() > 0.01:
		ax = Vector3(signf(fwd.x), 0, 0) if absf(fwd.x) > absf(fwd.z) else Vector3(0, 0, signf(fwd.z))
	var right := ax.cross(Vector3.UP)
	return {KEY_UP: ax, KEY_DOWN: -ax, KEY_RIGHT: right, KEY_LEFT: -right,
			KEY_PAGEUP: Vector3.UP, KEY_PAGEDOWN: Vector3.DOWN}[key]


func nudge(key: Key, fine: bool) -> void:
	if _locked_sel():
		return
	var step := 0.01 if fine else (_up_step(piece(selected)) if key in [KEY_PAGEUP, KEY_PAGEDOWN] else grid)
	var fwd := -camera.global_basis.z
	fwd.y = 0.0
	var ax := Vector3.FORWARD
	if fwd.length() > 0.01:
		ax = Vector3(signf(fwd.x), 0, 0) if absf(fwd.x) > absf(fwd.z) else Vector3(0, 0, signf(fwd.z))
	var right := ax.cross(Vector3.UP)
	var move: Vector3 = {KEY_UP: ax, KEY_DOWN: -ax, KEY_RIGHT: right, KEY_LEFT: -right,
			KEY_PAGEUP: Vector3.UP, KEY_PAGEDOWN: Vector3.DOWN}[key]
	if not _may_edit():
		return
	_begin_change("nudge")   # (before the others move: undo puts them back too)
	_shift_members(move * step)
	set_value(selected, "pos", MapData.vec(piece(selected)["pos"]) + move * step, "nudge")


func _update_preview() -> void:
	if placing == "" or flying or drag != "" or not can_edit or _mouse_over_ui():
		_clear_preview()
		return
	if placing == COPY:
		if _clip.is_empty():
			placing = ""
			return
		if _preview_kind != COPY:
			_clear_preview()
			_preview = _make_copy_preview()
			_preview_kind = COPY
		_preview.position = _copy_target()
		_preview.rotation = Vector3(0.0, deg_to_rad(_clip_yaw), 0.0)
		return
	if _preview_kind != placing:
		_clear_preview()
		_preview = _make_node(_new_piece(placing, Vector3.ZERO), -1)
		_boxes.erase(-1)
		_ghostify(_preview)
		_preview_kind = placing
	_preview_to(_new_piece(placing, _place_point(_mouse()) + Vector3.UP * place_lift))


# The see-through piece shown while placing, moved to where it would go. A ground block is made again there
# (bent where it is now, not where it was made: Ted, Dec 4, it showed flat over the hills until placed).
func _preview_to(np: Dictionary) -> void:
	var moved := (_preview_bent_at - MapData.vec(np["pos"])).length() > 0.05
	if np.get("type") == "ground" and not map["terrain"].is_empty() and moved and Time.get_ticks_msec() >= _bend_next:
		_clear_preview()
		_preview = _make_node(np, -1)
		_boxes.erase(-1)
		_ghostify(_preview)
		_preview_kind = placing
		_preview_bent_at = MapData.vec(np["pos"])
		_bend_next = Time.get_ticks_msec() + BEND_EVERY_MS
	_preview.position = MapData.vec(np["pos"])
	_preview.rotation = MapData.rot_rad(np)


# A ground block bends over shaped land (drape.gd). Being moved, it's bent again where it is now as it goes
# (Ted, Dec 4: "it places as a flat piece, on top of all the curvature": it kept the shape of where it
# started until let go), at most every BEND_EVERY_MS, since a big painted block takes a moment to bend.
const BEND_EVERY_MS := 90
var _bend_next := 0
var _preview_bent_at := Vector3(INF, INF, INF)


func _bend_moving() -> void:
	if map["terrain"].is_empty() or Time.get_ticks_msec() < _bend_next:
		return
	var bent := false
	for i in [selected] + _member_start.keys():
		if i >= 0 and i < map["pieces"].size() and piece(i).get("type") == "ground":
			_refresh_pulled(i)
			bent = true
	if bent:
		_bend_next = Time.get_ticks_msec() + BEND_EVERY_MS


# A ground piece made again while the mouse has hold of it. Bending a big one over hills takes 1.4 s at 200 m, cutting out
# one with ragged or rounded edges 1 s at 100 m, and the game stood still for that at every move of the mouse (audit,
# Dec 22). So one that would take longer than PULL_MS is drawn roughly: its edges plain, bent over a coarser copy of the
# land. Letting go makes it properly (_end_drag): what the map gets is the same as ever.
const PULL_MS := 80.0          # the longest one move of the mouse may take, about (a first guess; 150 at 200 m)
const ROUGH_STEPS := [2.0, 3.0, 4.0]   # metres between the coarser land's heights (4 is the most terrain.gd takes)
var _pull_slow := 1.0          # how much longer than _pull_ms says it took of late (it was measured on a quick PC)
var _pull_land := {}           # the land to bend over instead of the map's, for the piece being made
var _rough_lands := {}         # step -> [the land it was made from, the coarser one]


# About how long a block takes to make, in ms: cutting its edges out, and bending it over land with heights every `step` m.
func _pull_ms(p: Dictionary, step: float) -> float:
	var size := MapData.vec(p["size"])
	var ragged := float(p.get("edge", 0.0)) > 0.0
	var ms := size.x * size.z * 0.11 if ragged or float(p.get("smooth", 0.0)) > 0.0 else 0.0
	if p.has("round") or p.has("crop"):   # (cut along its outline: Dec 22)
		ms = ms * 1.8 + 6.0
	if step > 0.0:
		ms += 0.6 * pow(size.x * size.z / (step * step), 0.7) * (3.5 if ragged else 1.0)
	return ms


func _refresh_pulled(i: int) -> void:
	if i < 0 or i >= nodes.size() or piece(i).get("type") != "ground":
		_refresh_piece(i)
		return
	var p := piece(i)
	var land: Dictionary = map["terrain"]
	var ms := _pull_ms(p, float(land.get("step", 0.0)))
	var rough := ms * _pull_slow > PULL_MS
	if rough:
		p = p.duplicate()
		p.erase("edge")
		p.erase("smooth")
		if not land.is_empty():
			var step := float(land["step"])
			for s: float in ROUGH_STEPS:
				if _pull_ms(p, step) * _pull_slow > PULL_MS and s > step:
					step = s
			ms = _pull_ms(p, step)
			if step > float(land["step"]):
				_pull_land = _rough_land(step)
	var t := Time.get_ticks_usec()
	if is_instance_valid(nodes[i]):
		nodes[i].free()
	nodes[i] = _make_node(p, i)
	if ms > 5.0:
		_pull_slow = lerpf(_pull_slow, clampf((Time.get_ticks_usec() - t) / 1000.0 / ms, 0.3, 4.0), 0.3)
	_pull_land = {}
	if rough:
		nodes[i].set_meta("rough", true)


# Whatever a pull left drawn roughly, made properly.
func _finish_pulled() -> void:
	for k in nodes.size():
		if is_instance_valid(nodes[k]) and nodes[k].has_meta("rough"):
			_refresh_piece(k)


# The map's land with its heights taken only every `step` metres.
func _rough_land(step: float) -> Dictionary:
	var land: Dictionary = map["terrain"]
	if _rough_lands.has(step) and _rough_lands[step][0] == land["h"]:
		return _rough_lands[step][1]
	var h := Drape.heights(land)
	var n := ceili((int(land["n"]) - 1) * float(land["step"]) / step) + 1
	var from := -(n - 1) * step * 0.5
	var few := PackedFloat32Array()
	for j in n:
		for k in n:
			few.append(Terrain.height_at(land, h, from + k * step, from + j * step))
	var out := land.duplicate()
	out["n"] = n
	out["step"] = step
	out["h"] = Terrain.pack(few)
	_rough_lands[step] = [land["h"], out]
	return out


func _ghostify(n: Node3D) -> void:
	n.remove_meta("piece_index")
	for c in n.find_children("*", "CollisionObject3D", true, false):
		var co: CollisionObject3D = c
		co.collision_layer = 0
		co.collision_mask = 0
		if co is Area3D:
			(co as Area3D).monitoring = false
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = c
		gi.transparency = 0.5
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _clear_preview() -> void:
	if is_instance_valid(_preview):
		_preview.free()
	_preview = null
	_preview_kind = ""
	_preview_bent_at = Vector3(INF, INF, INF)


# ---- colour pickers (Ted, Dec 2: "If I click and drag, from inside the 2d color selection box, to outside of the
# box accidentally, which is VERY easy to do as a human anyway, the selected color automatically changed to red.")
# Godot's picker lets the hue strip beside the box take over a drag that wanders onto it, and the colour jumps to
# whatever hue is under the pointer there. A drag that STARTED in the box stays the box's here: out past its edge
# the colour is the nearest point on that edge, in the hue the drag started with.
var _tamed := []   # {btn, box (the box Control while a drag that began in it lasts), h (that drag's hue), hue (last known), was (button down)}
var _count_time := 0.0
var _count_label: Label


func _tame_picker(btn: ColorPickerButton) -> void:
	_tamed.append({"btn": btn, "box": null, "h": 0.0, "hue": 0.0, "was": false})


func _tend_pickers() -> void:
	for t: Dictionary in _tamed:
		var btn = t["btn"]
		if not is_instance_valid(btn):
			continue
		var pop: PopupPanel = (btn as ColorPickerButton).get_popup()
		if pop == null or not pop.visible:
			t["box"] = null
			t["was"] = false
			continue
		var picker: ColorPicker = btn.get_picker()
		var down := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		var at := pop.get_mouse_position()
		if down and not t["was"]:   # a press: did it land in the box?
			t["box"] = _picker_box(pop, at)
			t["h"] = t["hue"]
		t["was"] = down
		var box: Control = t["box"]
		if box != null and is_instance_valid(box):
			var r := box.get_global_rect()
			if r.has_point(at):
				if picker.color.s > 0.02 and picker.color.v > 0.02:
					t["h"] = picker.color.h   # (inside, the box's own handling is right)
			else:   # (also on the frame it's let go: whatever the strip did with the release is undone too)
				var c := Color.from_hsv(t["h"], clampf((at.x - r.position.x) / maxf(r.size.x, 1.0), 0.0, 1.0), 1.0 - clampf((at.y - r.position.y) / maxf(r.size.y, 1.0), 0.0, 1.0))
				if not c.is_equal_approx(picker.color):
					picker.color = c
					btn.color = c
					btn.color_changed.emit(c)
		if not down:
			t["box"] = null
			if picker.color.s > 0.02 and picker.color.v > 0.02:
				t["hue"] = picker.color.h   # (grey and black have no hue: keep the last real one)


# The saturation/value box under a point of the picker's pop-up, or null: the control under it, if it's a big
# square one (the hue strip beside it is tall and thin; buttons and sliders are small).
func _picker_box(pop: Window, at: Vector2) -> Control:
	var c: Control = pop.gui_get_hovered_control()
	if c == null:
		return null
	var s := c.get_global_rect().size
	if s.x >= 80.0 and absf(s.x - s.y) <= s.x * 0.3 and c.get_global_rect().has_point(at):
		return c
	return null


# ---- how many pieces (Ted, Dec 2: "a running Structure and Prop count somewhere... where I can monitor more
# easily, but it's also out of the way": a quiet line at the top of the right-hand panel)
func _update_counts() -> void:
	if _count_label == null or map.is_empty():
		return
	var props := 0
	var others := 0
	for p: Dictionary in map.get("pieces", []):
		if p.get("type", "") == "prop":
			props += 1
		elif p.get("type", "") not in ["angel_spawn", "demon_spawn"]:
			others += 1
	var text := "%d structures · %d props" % [others, props]   # (short: the top bar is one line now)
	var extra := int(map.get("random_props", 0))
	if extra > 0:
		text += " (+%d random)" % extra
	if _count_label.text != text:
		_count_label.text = text


func _mouse_over_ui() -> bool:
	var vp := get_viewport()
	if vp.has_method("gui_get_hovered_control"):
		return vp.call("gui_get_hovered_control") != null
	return false


# ---------------- the panels ----------------

# `slow`: a part a frame (await it).
func _build_ui(slow := false) -> void:
	effect_names = bool(_pref("effect_names", true))
	ui = CanvasLayer.new()
	ui.layer = 5
	add_child(ui)

	# Top: ONE line (Ted, RL 27, Dec 18: "some of it could be 'sub-menued' to clean it up a bit to hopefully just one
	# line. Maybe appropriate outlining or highlighting for the most frequently used of the top-menu options"). What is
	# used all the time is on the line, Save and Test play outlined in gold; the map's own settings drop down from
	# File / Map / Sky / Land / View (`_drawer`; one open at a time, a click anywhere else or Esc shuts it).
	var top := PanelContainer.new()
	_top_panel = top
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	ui.add_child(top)
	var rows := VBoxContainer.new()
	top.add_child(rows)
	var bar := HFlowContainer.new()   # (still wraps onto a second line if the text is very big)
	bar.add_theme_constant_override("h_separation", 6)
	bar.add_theme_constant_override("v_separation", 4)
	rows.add_child(bar)
	_top_bar = bar
	# -- File: new, open, where it saves
	var file_box := _drawer(bar, "File", "New map, open a map, the maps folder")
	var file_row := _drawer_row(file_box, "")
	_new_button = _small_button(file_row, "New map", func():
		_close_drawers()
		new_map())
	_small_button(file_row, "Open maps folder", func(): MemoryMark.open(ProjectSettings.globalize_path(MapData.USER_DIR)))
	_open_pick = MenuButton.new()
	_open_pick.text = "Open a map..."
	_open_pick.flat = false
	_open_pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_open_pick.icon = ThemeDB.get_default_theme().get_icon("arrow", "OptionButton")
	_open_pick.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_open_pick.custom_minimum_size.x = 260
	_open_pick.focus_mode = Control.FOCUS_NONE
	_open_pick.get_popup().index_pressed.connect(func(i): _open_listed(_open_pick.get_popup(), i))
	_drawer_row(file_box, "Open:").add_child(_open_pick)
	_shared_check = CheckBox.new()
	_shared_check.text = "Save into the shared maps folder"
	_shared_check.focus_mode = Control.FOCUS_NONE
	_shared_check.tooltip_text = "Save into the shared maps folder (set it in Settings), so friends syncing that folder get it too"
	_shared_check.toggled.connect(func(on):
		shared_save = on and MapData.has_shared()
		if on and not MapData.has_shared():
			_shared_check.set_pressed_no_signal(false)
			_say("Pick a shared maps folder first: Settings > Shared maps folder.", 4.0))
	_drawer_row(file_box, "").add_child(_shared_check)
	# -- Map: its name, size and colours
	var map_box := _drawer(bar, "Map", "The map's name, who made it, its size, ceiling, random props and colours")
	_name_edit = LineEdit.new()
	_name_edit.custom_minimum_size.x = 220
	_name_edit.max_length = 40
	_name_edit.text_changed.connect(func(t): set_setting("name", t if t.strip_edges() != "" else "Untitled map"))
	_drawer_row(map_box, "Name:").add_child(_name_edit)
	_author_edit = LineEdit.new()
	_author_edit.custom_minimum_size.x = 220
	_author_edit.max_length = 40
	_author_edit.text_changed.connect(func(t): set_setting("author", t))
	_drawer_row(map_box, "By:").add_child(_author_edit)
	for s in [["size", "Size", 10, 200, 1], ["ceiling", "Ceiling", 6, 120, 1], ["random_props", "Random props", 0, 300, 1]]:
		var spin := SpinBox.new()
		spin.min_value = s[2]
		spin.max_value = s[3]
		spin.step = s[4]
		spin.tooltip_text = {"size": "Half the width of the play area, in meters (walls go around it)",
				"ceiling": "How high anyone can go", "random_props": "Props scattered at random each round, on top of the ones you place"}[s[0]]
		var key: String = s[0]
		spin.value_changed.connect(func(v): set_setting(key, int(v) if key == "random_props" else float(v)))
		_drawer_row(map_box, s[1] + ":").add_child(spin)
		_setting_spins[key] = spin
		if key == "size":   # (Ted, Dec 22: no gigantic maps)
			_size_note = _label(_drawer_row(map_box, " "), "")
	var crow0 := _drawer_row(map_box, "Ground:")
	_ground_pick = ColorPickerButton.new()
	_ground_pick.custom_minimum_size = Vector2(46, 28)
	_ground_pick.edit_alpha = false
	_ground_pick.color_changed.connect(func(c): set_setting("ground_color", "#" + c.to_html(false)))
	_tame_picker(_ground_pick)
	crow0.add_child(_ground_pick)
	_label(crow0, "  Walls:")
	_wall_pick = ColorPickerButton.new()
	_wall_pick.custom_minimum_size = Vector2(46, 28)
	_wall_pick.edit_alpha = false
	_wall_pick.color_changed.connect(func(c): set_setting("wall_color", "#" + c.to_html(false)))
	_tame_picker(_wall_pick)
	crow0.add_child(_wall_pick)
	if slow:
		await _breath("top bar, sky")
	# -- Sky: time, day cycle, weather, what's past the walls
	var sky_box := _drawer(bar, "Sky", "Time of day, day cycle, weather and the scenery past the walls")
	_time_pick = OptionButton.new()
	for tn in MapData.TIMES:
		_time_pick.add_item(tn.capitalize())
	_time_pick.item_selected.connect(func(i): set_setting("time", MapData.TIMES[i]))
	_time_pick.focus_mode = Control.FOCUS_NONE
	_drawer_row(sky_box, "Time:").add_child(_time_pick)
	_cycle_pick = OptionButton.new()
	for cm in MapData.CYCLES:
		_cycle_pick.add_item("Off" if cm == 0 else "%d min" % cm)
	_cycle_pick.item_selected.connect(func(i): set_setting("cycle", MapData.CYCLES[i]))
	_cycle_pick.focus_mode = Control.FOCUS_NONE
	_cycle_pick.tooltip_text = "Time passes: day, dusk, night, dawn and round again, starting from the Time above"
	_drawer_row(sky_box, "Day cycle:").add_child(_cycle_pick)
	_weather_pick = OptionButton.new()
	for wn in ["Sunny, clear", "Sunny, some clouds", "Cloudy", "Light fog", "Snow", "Rain"]:
		_weather_pick.add_item(wn)
	_weather_pick.item_selected.connect(func(i): set_setting("weather", MapData.WEATHERS[i]))
	_weather_pick.focus_mode = Control.FOCUS_NONE
	_drawer_row(sky_box, "Weather:").add_child(_weather_pick)
	_sky_pick = OptionButton.new()
	_sky_pick.add_item("The usual")
	for sn: String in MapData.SKIES:
		_sky_pick.add_item(main.graphics.BrightDays.NAMES[sn])
	_sky_pick.tooltip_text = "The day's colors: the usual lavender, or a deep blue sky with heaped clouds. Dusk and night stay as they are."
	_sky_pick.item_selected.connect(func(i): set_setting("sky", "" if i == 0 else MapData.SKIES[i - 1]))
	_sky_pick.focus_mode = Control.FOCUS_NONE
	_drawer_row(sky_box, "Sky:").add_child(_sky_pick)
	_backdrop_pick = OptionButton.new()
	for bn in Backdrop.NAMES:
		_backdrop_pick.add_item(bn)
	_backdrop_pick.tooltip_text = "What you see past the map's walls"
	_backdrop_pick.item_selected.connect(func(i): set_setting("backdrop", MapData.BACKDROPS[i]))
	_backdrop_pick.focus_mode = Control.FOCUS_NONE
	_drawer_row(sky_box, "Scenery:").add_child(_backdrop_pick)
	# -- Land: hills under the map (Ted, Dec 2) and shaping them by hand
	var land_box := _drawer(bar, "Land", "Hills under the map, and sculpting them by hand")
	_land_button = _drawer_buttons[_drawer_buttons.size() - 1]
	var lrow0 := _drawer_row(land_box, "Land:")
	_terrain_pick = OptionButton.new()
	_terrain_pick.add_item("Flat")
	for b in Terrain.BIOMES:
		_terrain_pick.add_item(Terrain.BIOMES[b])
	_terrain_pick.tooltip_text = "Hills under the map, painted for the kind of land you pick (grass and rock, snow, sand, hell's ash, cloud, a lake or a river). Flat takes them away. Anything already built moves up and down with the ground."
	_terrain_pick.item_selected.connect(func(i): set_terrain("" if i == 0 else str(Terrain.BIOMES.keys()[i - 1])))
	_terrain_pick.focus_mode = Control.FOCUS_NONE
	lrow0.add_child(_terrain_pick)
	_small_button(lrow0, "New hills", func(): set_terrain(str(map["terrain"].get("biome", "")), true)).tooltip_text = "The same kind of land, shaped differently"
	_sculpt_pick = OptionButton.new()
	for sm in ["Off", "Raise", "Lower", "Smooth", "Flatten"]:
		_sculpt_pick.add_item(sm)
	_sculpt_pick.tooltip_text = "Shape the land by hand: hold the left mouse button and move over the ground. Raise and Lower build it up or dig it out, Smooth rounds off bumps, Flatten levels it to the height where you started. (On flat ground the map becomes Meadow land to shape.)"
	_sculpt_pick.item_selected.connect(func(i): _set_sculpt(["", "raise", "lower", "smooth", "flatten"][i]))
	_sculpt_pick.focus_mode = Control.FOCUS_NONE
	_drawer_row(land_box, "Sculpt:").add_child(_sculpt_pick)
	var lrow2 := _drawer_row(land_box, "Brush (m):")
	_sculpt_size = SpinBox.new()
	_sculpt_size.min_value = 1.0
	_sculpt_size.max_value = 20.0
	_sculpt_size.step = 0.5
	_sculpt_size.value = 4.0
	_sculpt_size.tooltip_text = "How far the brush reaches from the middle (Alt + wheel changes it while sculpting)"
	lrow2.add_child(_sculpt_size)
	_label(lrow2, "  Strength:")
	_sculpt_strength = SpinBox.new()
	_sculpt_strength.min_value = 1
	_sculpt_strength.max_value = 10
	_sculpt_strength.step = 1
	_sculpt_strength.value = 5
	_sculpt_strength.tooltip_text = "How fast the brush raises, lowers, smooths or flattens (1 gentle, 10 strong)"
	lrow2.add_child(_sculpt_strength)
	_sculpt_tilt = CheckBox.new()
	_sculpt_tilt.text = "Tilt the brush with the slope"
	_sculpt_tilt.button_pressed = true
	_sculpt_tilt.focus_mode = Control.FOCUS_NONE
	_sculpt_tilt.tooltip_text = "The brush lies on the slope: on a hill face Raise and Lower push the ground out of or into the face, and Flatten makes a level ramp along the slope where you started. Off: straight up and down, and Flatten levels to the height where you started."
	_drawer_row(land_box, "").add_child(_sculpt_tilt)
	# -- View: what Creative shows (Ted, RL 27 note 2: the effects' names "were beautiful when you're looking for
	# them, but they're pretty distracting most of the time")
	var view_box := _drawer(bar, "View", "What Creative shows over the map")
	_fx_names_check = CheckBox.new()
	_fx_names_check.text = "Names over effects"
	_fx_names_check.tooltip_text = "Off: only the little pink stars mark where effects are. Click or drag a star to pick its effect"
	_fx_names_check.focus_mode = Control.FOCUS_NONE
	_fx_names_check.button_pressed = effect_names
	_fx_names_check.toggled.connect(func(on): set_effect_names(on))
	_drawer_row(view_box, "").add_child(_fx_names_check)
	_axes_check = CheckBox.new()
	_axes_check.text = "Direction lines on every piece"
	_axes_check.tooltip_text = "Red, green and blue: which way each piece's own +X, +Y and +Z go, as in the middle of the map. Off: only on what is selected"
	_axes_check.focus_mode = Control.FOCUS_NONE
	_axes_check.button_pressed = _axes.everywhere
	_axes_check.toggled.connect(func(on): set_axes_everywhere(on))
	_drawer_row(view_box, "").add_child(_axes_check)
	bar.add_child(VSeparator.new())
	if slow:
		await _breath("top bar, the rest")
	# -- the ones used all the time: outlined
	_save_button = _small_button(bar, "Save", func(): save())
	_save_button.tooltip_text = "Save the map (Ctrl + S)"
	_outline(_save_button)
	_test_button = _small_button(bar, "▶ Test play", test_play)
	_test_button.tooltip_text = "Play the map as it is now (Back to Creative brings you here)"
	_outline(_test_button)
	_test_role_button = _small_button(bar, "as: Demon", func():
		test_role = "angel" if test_role == "demon" else "demon"
		_test_role_button.text = "as: " + test_role.capitalize())
	_test_role_button.tooltip_text = "Which side you play when you test the map (click to switch)."
	bar.add_child(VSeparator.new())
	_small_button(bar, "Undo", undo).tooltip_text = "Ctrl + Z"
	_small_button(bar, "Redo", redo).tooltip_text = "Ctrl + Y"
	bar.add_child(VSeparator.new())
	_snap_check = CheckBox.new()
	_snap_check.text = "Snap"
	_snap_check.focus_mode = Control.FOCUS_NONE
	_snap_check.button_pressed = snapping
	_snap_check.tooltip_text = "Moves snap to the step on the right, turns to 15° (hold Shift or Alt to let go of it for a moment)"
	_snap_check.toggled.connect(func(on): snapping = on)
	bar.add_child(_snap_check)
	var grid_pick := OptionButton.new()
	for g in GRID_STEPS:
		grid_pick.add_item("%s m" % str(g))
	grid_pick.select(GRID_STEPS.find(grid))
	grid_pick.focus_mode = Control.FOCUS_NONE
	grid_pick.item_selected.connect(func(idx): grid = GRID_STEPS[idx])
	grid_pick.tooltip_text = "Snap step (rotation snaps to 15°)"
	bar.add_child(grid_pick)
	_local_check = CheckBox.new()
	_local_check.text = "Own axes"
	_local_check.focus_mode = Control.FOCUS_NONE
	_local_check.tooltip_text = "Move and turn along the piece's own axes instead of the world's"
	_local_check.toggled.connect(func(on):
		local_axes = on
		if drag == "move": _start_move_ray())
	bar.add_child(_local_check)
	bar.add_child(VSeparator.new())
	# (structures and props on the map, _update_counts: up here with the map's own things since Dec 10, so the
	# right panel is only ever about what's selected)
	_count_label = Label.new()
	_count_label.add_theme_color_override("font_color", Color(0.78, 0.8, 0.86))
	_count_label.tooltip_text = "Pieces on this map: structures (everything that isn't a prop or a start), placed props, and the random props each round adds"
	_count_label.mouse_filter = Control.MOUSE_FILTER_PASS
	bar.add_child(_count_label)
	_stop_button = _small_button(bar, "Stop the music", func(): stop_animating())
	_stop_button.visible = false
	_small_button(bar, "Settings", func():
		_close_drawers()
		main.open_settings_from_editor())
	_exit_button = _small_button(bar, "Exit", _try_exit)

	if slow:
		await _breath("palette")
	# Left: things to place
	var left := PanelContainer.new()
	_left_panel = left
	left.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left.offset_top = 80
	left.offset_bottom = -40
	left.custom_minimum_size.x = 250
	ui.add_child(left)
	var lcol := VBoxContainer.new()
	left.add_child(lcol)
	# Where you are in the list, always showing at the top (e.g. "Props > Furniture") however far down you scroll
	_palette_where = Button.new()
	_palette_where.flat = true
	_palette_where.focus_mode = Control.FOCUS_NONE
	_palette_where.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_palette_where.clip_text = true
	_palette_where.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	_palette_where.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.7))
	_palette_where.text = "Special structures"
	_palette_where.tooltip_text = "Where you are in the list. Click it to shut the list you're in (however far down you've scrolled)."
	_palette_where.pressed.connect(fold_current_section)
	lcol.add_child(_palette_where)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lcol.add_child(scroll)
	_palette_scroll = scroll
	_palette_hint = Label.new()   # (always there, so nothing jumps as it fills and empties)
	_palette_hint.name = "PaletteHint"
	_palette_hint.clip_text = true
	_palette_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_palette_hint.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	lcol.add_child(_palette_hint)
	var pal := VBoxContainer.new()
	pal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pal)
	var search := LineEdit.new()
	search.placeholder_text = "Search props & structures..."
	search.clear_button_enabled = true
	search.text_changed.connect(_filter_palette)
	lcol.add_child(search)   # (above the list, so it's there however far down you've scrolled: Wife, Nov 26)
	lcol.move_child(search, 1)
	_search_box = search
	# Only the props that do something with E (Ted's wife, Nov 27)
	var only := CheckBox.new()
	only.text = "Only %s switchable props (E)" % _switch_mark()
	only.tooltip_text = "Show only the props a demon can switch, light, open or set going with E (the ones marked %s in gold)" % _switch_mark()
	only.focus_mode = Control.FOCUS_NONE
	only.toggled.connect(func(on):
		_only_switchable = on
		_filter_palette(_search_box.text))
	lcol.add_child(only)
	lcol.move_child(only, 2)
	# (Ted, Nov 29: "a 'collapse all' button to the left panel")
	var fold := _small_button(lcol, "Collapse all", collapse_palette)
	fold.tooltip_text = "Shut every list below"
	lcol.move_child(fold, 3)
	var special := _palette_section(pal, "Special structures", true)
	var specials := []
	for p in PIECES:
		var kind: String = p[0]
		if kind in ["ice", "water", "sidewalk"]:
			continue   # (in Ground, with the floors and roads)
		if kind in ["block", "cylinder"]:
			continue   # (Ted, Nov 26: no use any more; old maps' ones still load and can be edited)
		specials.append(p)
	specials.sort_custom(func(a, b): return CreativeMenus.before(a[1], b[1]))   # (A to Z: RL 27)
	for p in specials:
		_palette_button(special, p[1], p[0])
	# Props (demons can be these), then structures (solid scenery), each in the categories from palette_cats.gd
	# (Ted's wife, Nov 27); something that fits several categories is listed in each.
	var built_in := []   # [label, kind, [categories]] of the structures that aren't KayKit models
	if _walk_in_cats.is_empty():
		_walk_in_cats = walk_in_cats()
	for bk in HollowBuildings.KINDS:
		built_in.append([HollowBuildings.KINDS[bk], "building:" + bk, _walk_in_cats[bk]])
	built_in.append(["Ice (slippery)", "ice", ["Ground"]])
	built_in.append(["Water (still to a river)", "water", ["Ground"]])
	built_in.append([GroundBlock.label(GroundBlock.GrassGrowth.PRESET), "ground:" + GroundBlock.GrassGrowth.PRESET, ["Ground", "Plants/landscaping"]])   # (grass, its slider at the kempt lawn: found by name)
	# (the old "Sidewalk" piece is the "Sidewalk" ground block now: Nov 28)
	for gk in GroundBlock.KINDS:
		if gk in GroundBlock.OLD_GRASS:   # (the one Grass has a slider now: Dec 21)
			continue
		var gcats := ["Ground"]
		if gk == "grave_mound":
			gcats = ["Ground", "Graveyard"]
		elif gk in GroundBlock.STREET_KINDS:
			gcats = ["Ground", "Street/Road"]
		elif gk in GroundBlock.BORDERS:   # (tall hedges and world-border pieces, Dec 14)
			gcats = GroundBlock.BORDER_CATS[gk]
		elif gk in GroundBlock.EDGINGS:
			gcats = GroundBlock.EDGE_CATS.get(gk, ["Ground", "Plants/landscaping", "Fences/pillars/walls"])   # (the quartz and hellfire ones also in the gardens: Dec 16)
		elif gk in GroundBlock.HELL:
			gcats = ["Ground", "Hell garden"]
		elif gk in GroundBlock.HEAVEN:
			gcats = ["Ground", "Heavenly garden"]
		elif gk in ["grass", "landscaping", "flowerbed", "bark_chips"]:
			gcats = ["Ground", "Plants/landscaping"]
		built_in.append([GroundBlock.label(gk), "ground:" + gk, gcats])
	built_in.append(["Light", "light", ["Lighting"]])
	# (Structures first: Ted, Dec 2)
	for group in [["Structures", Models.ids("structure"), "model:"], ["Props", PropLib.type_names().filter(func(t: String) -> bool: return PropLib.in_palette(t) and not "#" in t), "prop:"]]:   # ("x#1", a lit copy a map registered, is not another prop: Ted's two pairs of jack-o'-lanterns, Dec 21)
		var entries := []   # [label, kind, cats]
		for t in group[1]:
			if group[2] == "prop:":
				entries.append([PropLib.label(t), "prop:" + t, PaletteCats.cats(t)])
			elif PaletteCats.listed(t):   # (some kept only so old maps load: the odd-coloured pines)
				entries.append([Models.label(t), "model:" + t, PaletteCats.cats(t, Models.is_ground(t))])
		if group[2] == "model:":
			entries = built_in + entries
		var glabel := _label(pal, "  " + group[0] + " (%d)" % entries.size())
		glabel.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
		_palette_groups.append([glabel, group[0]])
		var by_cat := {}
		for e in entries:
			for cat in e[2]:
				if not by_cat.has(cat):
					by_cat[cat] = []
				by_cat[cat].append(e)
		for cat in PaletteCats.ORDER:
			if not by_cat.has(cat):
				continue
			_unfilled.append([_palette_section(pal, "%s (%d)" % [cat, by_cat[cat].size()], false), by_cat[cat], cat, null, 0])
	if fill_at_once:
		_fill_palette(INF)

	if slow:
		await _breath("piece panel")
	# Right: the selected piece
	var right := PanelContainer.new()
	_right_panel = right
	right.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	right.offset_top = 80
	right.offset_bottom = -40
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.custom_minimum_size.x = 250
	ui.add_child(right)
	_inspector = VBoxContainer.new()
	var rscroll := ScrollContainer.new()   # (scrolls when big text makes it too tall)
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(rscroll)
	# (room at the sides: the labels and the padlock boxes ran into the panel's edge and looked cut off: Ted, Dec 20)
	var rpad := MarginContainer.new()
	rpad.name = "RightPad"
	rpad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rpad.add_theme_constant_override("margin_left", 14)
	rpad.add_theme_constant_override("margin_right", 12)
	rpad.add_theme_constant_override("margin_top", 6)
	rpad.add_theme_constant_override("margin_bottom", 6)
	rscroll.add_child(rpad)
	var rcol := VBoxContainer.new()
	rcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rpad.add_child(rcol)
	rcol.add_child(_inspector)
	_builders_box = VBoxContainer.new()
	rcol.add_child(_builders_box)
	_copy_line = _label(rcol, "")
	_copy_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_copy_line.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	_copy_line.visible = false
	_insp_title = _label(_inspector, "")
	# Locked in place (the map builder, Dec 13: "after you place a structure it can be locked in place and not accidentally
	# moved"): a locked piece can't be dragged, turned, resized, extended or deleted until unlocked. Right under the
	# name, big, with a padlock for its tick, and K does it too (Ted, Dec 15: "The checkbox is small and hard to find").
	var lk: Array = EditorLocks.make_row(func(on): set_locked(on))
	_lock_row = lk[0]
	_locked_check = lk[1]
	_inspector.add_child(_lock_row)
	_rows["locked"] = _lock_row
	size_in_meters = bool(_pref("size_in_meters", true))
	var xyz := VBoxContainer.new()   # (position, rotation and size under ONE padlock box when locked: RL 27 note 8)
	for row in [["pos", "Position (m)", -500, 500], ["rot", "Rotation (°)", -360, 360], ["size", "Size (m)", 0.05, 400]]:
		var box := VBoxContainer.new()
		var head := HBoxContainer.new()
		box.add_child(head)
		var title_label := _label(head, row[1])
		if row[0] == "size":
			_size_title = title_label
			title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_size_meters = CheckBox.new()
			_size_meters.text = "In meters"
			_size_meters.focus_mode = Control.FOCUS_NONE
			_size_meters.tooltip_text = "Ticked: its size in meters, like a ground block. Unticked: in percent of its normal size. Both change the same size."
			_size_meters.button_pressed = size_in_meters
			_size_meters.toggled.connect(func(on): set_size_in_meters(on))
			head.add_child(_size_meters)
		var line := HBoxContainer.new()
		box.add_child(line)
		for a in 3:
			_label(line, ["X", "Y", "Z"][a])
			var spin := SpinBox.new()
			spin.min_value = row[2]
			spin.max_value = row[3]
			spin.step = 0.01
			spin.custom_minimum_size.x = 64
			spin.get_line_edit().add_theme_color_override("font_color", AXIS_COLORS[["x", "y", "z"][a]].lightened(0.3))
			var key: String = row[0]
			spin.value_changed.connect(func(_v): _on_spin(key))
			line.add_child(spin)
			_spins[key + str(a)] = spin
		xyz.add_child(box)
		_rows[row[0]] = box
		if row[0] == "size":
			_size_reset = _small_button(box, "Back to its original size", func(): reset_size())
			_life_buttons.append(_small_button(box, "Life size", func(): life_size()))
	_inspector.add_child(_lock_cover(xyz))
	# A prop's size (Ted, Dec 1: "I thought we set things up so that we would have an actual setting in the
	# right-menu... It's hard to return the prop to its original size without knowing what an original setting was")
	var ps_box := VBoxContainer.new()
	_label(ps_box, "Size (% of its original)")
	var ps_line := HBoxContainer.new()
	ps_box.add_child(_lock_cover(ps_line))
	_prop_size = SpinBox.new()
	_prop_size.min_value = PropLib.SCALE_MIN * 100.0
	_prop_size.max_value = PropLib.SCALE_MAX * 100.0
	_prop_size.step = 5
	_prop_size.suffix = "%"
	_prop_size.value_changed.connect(func(v): set_prop_size(v / 100.0))
	ps_line.add_child(_prop_size)
	_small_button(ps_line, "100%", func(): reset_size())
	_life_buttons.append(_small_button(ps_line, "Life size", func(): life_size()))
	for b: Button in _life_buttons:
		b.tooltip_text = "As big as a real one"
	_prop_dims = _label(ps_box, "")
	# Its health when a demon is in it (Ted, Dec 2): it follows the size unless you lock in your own.
	var hp_line := HBoxContainer.new()
	ps_box.add_child(hp_line)
	_label(hp_line, "Health when possessed")
	_prop_hp = SpinBox.new()
	_prop_hp.min_value = PropLib.HP_MIN
	_prop_hp.max_value = PropLib.HP_MAX
	_prop_hp.step = 5
	_prop_hp.tooltip_text = "How much a demon disguised as it can take. It follows the size until you change it here, then it stays."
	_prop_hp.value_changed.connect(func(v): set_prop_hp(int(v)))
	hp_line.add_child(_prop_hp)
	_prop_hp_lock = CheckBox.new()
	_prop_hp_lock.text = "Health-Lock"   # (Ted's name for it, Dec 20: just "Locked" read like Lock in place)
	_prop_hp_lock.tooltip_text = "On: this health stays whatever the size. Off: it follows the size."
	_prop_hp_lock.focus_mode = Control.FOCUS_NONE
	_prop_hp_lock.toggled.connect(func(on): set_prop_hp(int(_prop_hp.value) if on else 0))
	hp_line.add_child(_prop_hp_lock)
	_inspector.add_child(ps_box)
	_rows["prop_size"] = ps_box
	for sp in _spins.values() + [_prop_size, _prop_hp]:   # (Enter puts you back to building: the keys stop going into the box)
		var le: LineEdit = (sp as SpinBox).get_line_edit()
		le.text_submitted.connect(func(_t): le.release_focus.call_deferred())
	var crow := HBoxContainer.new()
	_color_label = _label(crow, "Color")
	_color_pick = ColorPickerButton.new()
	_color_pick.custom_minimum_size = Vector2(60, 28)
	_color_pick.edit_alpha = false
	_color_pick.color_changed.connect(func(c): set_value(selected, "color", "#" + c.to_html(false)))
	_tame_picker(_color_pick)
	crow.add_child(_color_pick)
	_color_own = _small_button(crow, "×", func(): set_value(selected, "color", null, "own-color"))   # (the opera house and its chairs: Dec 28)
	_color_own.tooltip_text = "Back to its own color"
	_inspector.add_child(crow)
	_rows["color"] = crow
	var lrow := HBoxContainer.new()
	_label(lrow, "Reach (m)")
	_light_range = SpinBox.new()
	_light_range.min_value = 1
	_light_range.max_value = 40
	_light_range.step = 0.5
	_light_range.value_changed.connect(func(v): set_value(selected, "range", v, "light-range"))
	lrow.add_child(_light_range)
	_label(lrow, "Brightness")
	_light_energy = SpinBox.new()
	_light_energy.min_value = 0.1
	_light_energy.max_value = 8
	_light_energy.step = 0.1
	_light_energy.value_changed.connect(func(v): set_value(selected, "energy", v, "light-energy"))
	lrow.add_child(_light_energy)
	_inspector.add_child(lrow)
	_rows["light"] = lrow
	# a portal: which channel it is on (portals on one channel are linked), which way it works, how big
	var gate_row := VBoxContainer.new()
	var gate_line := HBoxContainer.new()
	_label(gate_line, "Channel")
	_portal_channel = SpinBox.new()
	_portal_channel.min_value = 1
	_portal_channel.max_value = 50
	_portal_channel.value_changed.connect(func(v):
		var q := piece(selected)
		var old_default: bool = str(q.get("color", "")) == Portal.default_color(int(q.get("channel", 1)))
		set_value(selected, "channel", int(v), "portal-channel")
		if old_default:   # (still in its channel's own colour: it takes the new channel's)
			set_value(selected, "color", Portal.default_color(int(v)), "portal-channel")
		_sync_inspector())
	gate_line.add_child(_portal_channel)
	_label(gate_line, "Radius (m)")
	_portal_radius = SpinBox.new()
	_portal_radius.min_value = Portal.MIN_RADIUS
	_portal_radius.max_value = Portal.MAX_RADIUS
	_portal_radius.step = 0.05
	_portal_radius.value_changed.connect(func(v): set_value(selected, "radius", v, "portal-radius"))
	gate_line.add_child(_portal_radius)
	gate_row.add_child(gate_line)
	var gate_line2 := HBoxContainer.new()
	_label(gate_line2, "Works")
	_portal_way = OptionButton.new()
	_portal_way.focus_mode = Control.FOCUS_NONE
	for w in Portal.WAYS:
		_portal_way.add_item(w)
	_portal_way.item_selected.connect(func(k):
		set_value(selected, "way", k, "portal-way")
		_sync_inspector())
	gate_line2.add_child(_portal_way)
	gate_row.add_child(gate_line2)
	_portal_note = Label.new()
	_portal_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_portal_note.custom_minimum_size.x = 250
	_portal_note.add_theme_font_size_override("font_size", 12)
	gate_row.add_child(_portal_note)
	_inspector.add_child(gate_row)
	_rows["portal"] = gate_row
	# An effect: what it is, how big, how much of it (map_fx.gd). Its colour is the Colour row: white = its own.
	var fx_box := VBoxContainer.new()
	var fx_line := HBoxContainer.new()
	_label(fx_line, "Effect")
	# (in groups: magic, nature, fire and smoke, spooky, music, fireworks: RL 27)
	_fx_kind = GroupedPick.new()
	var fx_names := {}
	for fk: String in MapFx.names():
		fx_names[fk] = MapFx.label(fk)
	_fx_kind.set_groups(CreativeMenus.picker_groups(CreativeMenus.EFFECT_GROUPS, fx_names))
	_fx_kind.picked.connect(func(id: String):
		_last_effect = id
		set_value(selected, "kind", _last_effect, "effect-kind"))
	fx_line.add_child(_fx_kind)
	fx_box.add_child(fx_line)
	var fx_line2 := HBoxContainer.new()
	_label(fx_line2, "Size ×")
	_fx_scale = SpinBox.new()
	_fx_scale.min_value = MapFx.MIN_SIZE
	_fx_scale.max_value = MapFx.MAX_SIZE
	_fx_scale.step = 0.05
	_fx_scale.tooltip_text = "How much space it fills (Alt + mouse wheel too)"
	_fx_scale.value_changed.connect(func(v): set_value(selected, "scale", v, "effect-scale"))
	fx_line2.add_child(_fx_scale)
	_label(fx_line2, "Amount ×")
	_fx_amount = SpinBox.new()
	_fx_amount.min_value = MapFx.MIN_AMOUNT
	_fx_amount.max_value = MapFx.MAX_AMOUNT
	_fx_amount.step = 0.25
	_fx_amount.tooltip_text = "How many sparks, notes, puffs..."
	_fx_amount.value_changed.connect(func(v): set_value(selected, "amount", v, "effect-amount"))
	fx_line2.add_child(_fx_amount)
	fx_box.add_child(fx_line2)
	_fx_night = CheckBox.new()
	_fx_night.text = "Only at night"
	_fx_night.tooltip_text = "Off: non-stop. On: only after dark (the map's time of day or day cycle)"
	_fx_night.focus_mode = Control.FOCUS_NONE
	_fx_night.toggled.connect(func(on): set_value(selected, "night_only", on, "effect-night"))
	fx_box.add_child(_fx_night)
	# Up to three colours of your own: the Colour row is the first, these the second and third; or a ready-made set.
	# Its three colours side by side, each with its × (Ted, RL 27 note 9: "can we have the color choices lined up next
	# to each other? It's weird to have them split up the way they are"); the Colour row is hidden for effects.
	var fx_line3 := HBoxContainer.new()
	fx_line3.add_theme_constant_override("separation", 2)
	_label(fx_line3, "Colors ")
	_fx_color1 = ColorPickerButton.new()
	_fx_color2 = ColorPickerButton.new()
	_fx_color3 = ColorPickerButton.new()
	for pair: Array in [[_fx_color1, "color"], [_fx_color2, "color2"], [_fx_color3, "color3"]]:
		var cp: ColorPickerButton = pair[0]
		var ck: String = pair[1]
		cp.custom_minimum_size = Vector2(40, 26)
		cp.edit_alpha = false
		cp.tooltip_text = "%s color: any color, black and white too. × puts back the effect's own." % {"color": "1st", "color2": "2nd", "color3": "3rd"}[ck]
		cp.color_changed.connect(func(c): set_value(selected, ck, "#" + c.to_html(false)))
		_tame_picker(cp)
		fx_line3.add_child(cp)
		_fx_clear.append(_small_button(fx_line3, "×", func(): clear_effect_color(selected, ck)))
		if ck != "color3":
			fx_line3.add_child(VSeparator.new())
	for xb: Button in _fx_clear:
		xb.tooltip_text = "Back to the effect's own color"
	fx_box.add_child(fx_line3)
	var fx_line4 := HBoxContainer.new()
	_label(fx_line4, "Palette")
	_fx_palette = OptionButton.new()
	_fx_palette.focus_mode = Control.FOCUS_NONE
	_fx_palette.add_item("Choose...")
	for fx_pal: Array in MapFx.PALETTES:
		_fx_palette.add_item(str(fx_pal[0]))
	_fx_palette.item_selected.connect(func(k):
		if k > 0:
			set_effect_colors(selected, MapFx.PALETTES[k - 1][1])
		_fx_palette.select(0))
	fx_line4.add_child(_fx_palette)
	fx_box.add_child(fx_line4)
	var fx_note := Label.new()
	fx_note.text = "Looks only: nothing bumps into it. Its star and name show only here in Creative. Colors: white leaves it in its own. With two or three, a feather, leaf or flame uses them for its parts; sparks and notes share them out."
	fx_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fx_note.custom_minimum_size.x = 250
	fx_note.add_theme_font_size_override("font_size", 12)
	fx_box.add_child(fx_note)
	_inspector.add_child(fx_box)
	_rows["effect"] = fx_box
	var look_row := HBoxContainer.new()
	_look_label = _label(look_row, "Appearance")
	_look_pick = OptionButton.new()
	_fill_looks("model")
	_look_pick.focus_mode = Control.FOCUS_NONE
	_look_pick.tooltip_text = "Ctrl + mouse wheel cycles through them"
	_look_pick.item_selected.connect(func(i): set_value(selected, "look", i, "look"))
	look_row.add_child(_look_pick)
	# A ground block's Kind in groups (Ted, RL 27: "when I'm doing something like borders, edging or world borders, the
	# drop-down list shows like everything we have"): grass and dirt, paving, parking, edgings, tall hedges, borders...
	_kind_pick = _ground_kind_pick()
	look_row.add_child(_kind_pick)
	_car_lights = CheckBox.new()
	_car_lights.text = "Lights on"
	_car_lights.focus_mode = Control.FOCUS_NONE
	_car_lights.toggled.connect(func(on): set_value(selected, "lights", on))
	look_row.add_child(_car_lights)
	_inspector.add_child(look_row)
	# Style: a rug's preset patterns, a vehicle's preset paints (Sara, Nov 28)
	_style_row = HBoxContainer.new()
	_label(_style_row, "Style")
	_style_pick = OptionButton.new()
	_style_pick.focus_mode = Control.FOCUS_NONE
	_style_pick.tooltip_text = "A rug's pattern and colors, a vehicle's paint, or a lantern's frame and glass"
	_style_pick.item_selected.connect(func(i): set_value(selected, "style", i, "style"))
	_style_row.add_child(_style_pick)
	# (a style made of parts, like a lantern post's post, lantern and glass: a button that opens the chooser)
	_style_btn = Button.new()
	_style_btn.focus_mode = Control.FOCUS_NONE
	_style_btn.clip_text = true
	_style_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_style_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn.custom_minimum_size.x = 150
	_style_btn.pressed.connect(func(): _open_style_box())
	_style_btn.visible = false
	_style_row.add_child(_style_btn)
	_fringe_check = CheckBox.new()
	_fringe_check.text = "Fringe"
	_fringe_check.focus_mode = Control.FOCUS_NONE
	_fringe_check.toggled.connect(func(on): set_value(selected, "fringe", on))
	_style_row.add_child(_fringe_check)
	_inspector.add_child(_style_row)
	# A town building's windows (Sara, Dec 8): some broken, some lit at night
	_windows_row = HBoxContainer.new()
	_label(_windows_row, "Windows")
	_broken_check = CheckBox.new()
	_broken_check.text = "Some broken"
	_broken_check.focus_mode = Control.FOCUS_NONE
	_broken_check.tooltip_text = "A few of its windows smashed or cracked"
	_broken_check.toggled.connect(func(on): set_value(selected, "broken", on))
	_windows_row.add_child(_broken_check)
	_lit_check = CheckBox.new()
	_lit_check.text = "Lights at night"
	_lit_check.focus_mode = Control.FOCUS_NONE
	_lit_check.tooltip_text = "Some windows light up after dark, as if people are home"
	_lit_check.toggled.connect(func(on): set_value(selected, "lit", on))
	_windows_row.add_child(_lit_check)
	_windows_row.visible = false
	_inspector.add_child(_windows_row)
	# ...and what is seen through them (Sara, Dec 13: "a drop down of options for what you see in the windows")
	_inside_row = HBoxContainer.new()
	_label(_inside_row, "Inside")
	_inside_pick = OptionButton.new()
	_inside_pick.focus_mode = Control.FOCUS_NONE
	_inside_pick.tooltip_text = "What you see through its windows (the floors above a shop are homes)"
	for n in Models.TownFronts.TownWindows.INSIDES:
		_inside_pick.add_item(n)
	_inside_pick.item_selected.connect(func(i): set_value(selected, "inside", i, "inside"))
	_inside_row.add_child(_inside_pick)
	_inside_row.visible = false
	_inspector.add_child(_inside_row)
	# A vehicle's number plate (Sara, Dec 13: "change what the license plate says")
	_plate_row = HBoxContainer.new()
	_label(_plate_row, "Plate")
	_plate_edit = LineEdit.new()
	_plate_edit.max_length = 9
	_plate_edit.tooltip_text = "What its number plates say (up to 9 keyboard characters; empty = its own)"
	_plate_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plate_edit.text_submitted.connect(func(_t): _plate_done())
	_plate_edit.focus_exited.connect(_plate_done)
	_plate_row.add_child(_plate_edit)
	_plate_row.visible = false
	_inspector.add_child(_plate_row)
	# A ride turning or standing still, a fountain flowing or off (Ted, Dec 10): ticked = moving (the default)
	_motion_row = HBoxContainer.new()
	_label(_motion_row, "Moving")
	_motion_check = CheckBox.new()
	_motion_check.text = "Turning"
	_motion_check.focus_mode = Control.FOCUS_NONE
	_motion_check.toggled.connect(_set_moving)
	_motion_row.add_child(_motion_check)
	_gloom_check = CheckBox.new()
	_gloom_check.text = "Drinks daylight"
	_gloom_check.tooltip_text = "By day its beam is a turning shaft of night, wider and longer (42 m), with a touch of dusk round the tower"
	_gloom_check.focus_mode = Control.FOCUS_NONE
	_gloom_check.toggled.connect(func(on: bool): set_value(selected, "gloom", on))
	_motion_row.add_child(_gloom_check)
	_motion_row.visible = false
	_inspector.add_child(_motion_row)
	# A fire pit's fire (Dec 22)
	_rows["fire"] = HBoxContainer.new()
	_label(_rows["fire"], "Fire")
	_fire_pick = OptionButton.new()
	for fire_name: String in HollowBuildings.Firepit.FIRE_NAMES:
		_fire_pick.add_item(fire_name)
	_fire_pick.focus_mode = Control.FOCUS_NONE
	_fire_pick.tooltip_text = "Dusk to dawn: it lights itself when the map's street lamps do, and goes out when they do"
	_fire_pick.item_selected.connect(func(i): set_value(selected, "fire", HollowBuildings.Firepit.FIRES[i]))
	_rows["fire"].add_child(_fire_pick)
	_rows["fire"].visible = false
	_inspector.add_child(_rows["fire"])
	# A hot tub's lights, color and jets (Dec 25)
	var Tub := HollowBuildings.HotTub
	for tub: Array in [["tub_lights", "Lights", Tub.LIGHTS, Tub.LIGHT_NAMES, "Dusk to dawn: they come on when the map's street lamps do, and go out when they do"],
			["tub_color", "Light color", Tub.COLOR_KEYS, Tub.COLOR_NAMES, "The lights under the water: one color, or slowly through them all"],
			["tub_jets", "Jets", ["", "off"], ["On", "Off"], "How a round starts. In the game the button on its panel turns jets and lights off and on (X)"]]:
		_rows[tub[0]] = HBoxContainer.new()
		_label(_rows[tub[0]], tub[1])
		var tub_pick := OptionButton.new()
		for tub_name: String in tub[3]:
			tub_pick.add_item(tub_name)
		tub_pick.focus_mode = Control.FOCUS_NONE
		tub_pick.tooltip_text = tub[4]
		tub_pick.item_selected.connect(func(i): set_value(selected, tub[0], tub[2][i]))
		_rows[tub[0]].add_child(tub_pick)
		_rows[tub[0]].visible = false
		_inspector.add_child(_rows[tub[0]])
		_tub_picks[tub[0]] = [tub_pick, tub[2]]
	# A resort pool's bars and its sign (Dec 25)
	_rows["pool"] = HBoxContainer.new()
	_label(_rows["pool"], "With")
	for off: Array in [["no_bars", "Bars", "The two rails at its end, down to the floor in a deep pool. Without them you climb out anywhere: Jump"], ["no_sign", "Lifeguard sign", "The sign on the far rim"]]:
		var pool_check := CheckBox.new()
		pool_check.text = off[1]
		pool_check.tooltip_text = off[2]
		pool_check.focus_mode = Control.FOCUS_NONE
		pool_check.toggled.connect(func(on: bool): set_value(selected, off[0], not on))
		_rows["pool"].add_child(pool_check)
		_pool_checks[off[0]] = pool_check
	_rows["pool"].visible = false
	_inspector.add_child(_rows["pool"])
	# A row of house or cottage backs, normal or run down (Ted, Dec 21)
	_rough_row = HBoxContainer.new()
	_label(_rough_row, "Look")
	_rough_check = CheckBox.new()
	_rough_check.text = "Rough neighborhood"
	_rough_check.tooltip_text = "The same row, run down: holed roofs, boarded windows, peeling walls and a messy yard"
	_rough_check.focus_mode = Control.FOCUS_NONE
	_rough_check.toggled.connect(func(on: bool): set_value(selected, "rough", on))
	_rough_row.add_child(_rough_check)
	_rough_row.visible = false
	_inspector.add_child(_rough_row)
	# Paving's Appearance (Sara, Dec 7): its row "Kind" above picks the paving, this one how it has worn
	_wear_row = HBoxContainer.new()
	_label(_wear_row, "Appearance")
	_wear_pick = OptionButton.new()
	_wear_pick.focus_mode = Control.FOCUS_NONE
	_wear_pick.tooltip_text = "Ctrl + mouse wheel cycles through them"
	for wn in Models.LOOK_NAMES:
		_wear_pick.add_item(wn)
	_wear_pick.item_selected.connect(func(i): set_value(selected, "wear", i, "wear"))
	_wear_row.add_child(_wear_pick)
	_inspector.add_child(_wear_row)
	_rows["wear"] = _wear_row
	_build_shop_row()
	_rows["look"] = look_row
	_build_shape_row()
	outline.build(self, _inspector)
	_blanket_rows.build(self, _inspector)   # (Dec 27)
	_sticker_rows.build(self, _inspector)
	_flower_row.build(self, _inspector)
	var grow := HBoxContainer.new()
	_group_label = _label(grow, "")
	_group_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_group_btn = _small_button(grow, "Group", group_selected)
	_group_btn.tooltip_text = "Make the selected pieces a group: clicking any of them selects them all (Ctrl + G)"
	_ungroup_btn = _small_button(grow, "Ungroup", ungroup_selected)
	_ungroup_btn.tooltip_text = "Split the group up again (Ctrl + Shift + G)"
	_inspector.add_child(grow)
	_rows["group"] = grow
	var srow := HBoxContainer.new()
	_light_spot = CheckBox.new()
	_light_spot.text = "Spotlight"
	_light_spot.tooltip_text = "Shine one way, in a cone (turn it with R or Shift + wheel), instead of all around"
	_light_spot.focus_mode = Control.FOCUS_NONE
	_light_spot.toggled.connect(func(on):
		if selected < 0:
			return
		var p := piece(selected).duplicate(true)
		if on:
			p["spot"] = true
			p["angle"] = p.get("angle", 35.0)
			if not p.has("rot"):
				p["rot"] = [-90.0, 0.0, 0.0]   # pointing down to start with
		else:
			p.erase("spot")
		_begin_change()
		map["pieces"][selected] = _cleaned_piece(p)
		_refresh_piece(selected)
		_sync_inspector()
		_after_change())
	srow.add_child(_light_spot)
	_label(srow, "Cone (°)")
	_light_angle = SpinBox.new()
	_light_angle.min_value = 5
	_light_angle.max_value = 85
	_light_angle.step = 1
	_light_angle.tooltip_text = "How wide the beam is: small is a tight beam, big a wide one (makes it a spotlight)"
	_light_angle.value_changed.connect(func(v):
		if selected >= 0 and not piece(selected).get("spot", false):
			_light_spot.button_pressed = true   # (a cone only means something for a spotlight)
		set_value(selected, "angle", v, "light-angle"))
	srow.add_child(_light_angle)
	_label(srow, "Tilt (°)")
	_light_tilt = SpinBox.new()
	_light_tilt.min_value = -90
	_light_tilt.max_value = 90
	_light_tilt.step = 5
	_light_tilt.tooltip_text = "Aim a spotlight up or down: -90 straight down, 0 level, 90 straight up (R / Shift + wheel turns it round)"
	_light_tilt.value_changed.connect(func(v):
		if selected < 0:
			return
		var r: Array = piece(selected).get("rot", [0.0, 0.0, 0.0]).duplicate()
		r[0] = v
		set_value(selected, "rot", r, "light-tilt"))
	srow.add_child(_light_tilt)
	_inspector.add_child(srow)
	_rows["spot"] = srow
	var frow := HBoxContainer.new()
	_light_always = CheckBox.new()
	_light_always.text = "Always on"
	_light_always.tooltip_text = "Off: it has a daylight sensor (on at dusk, off at dawn). On: lit all the time"
	_light_always.focus_mode = Control.FOCUS_NONE
	_light_always.toggled.connect(func(on): set_value(selected, "always", on))
	frow.add_child(_light_always)
	_label(frow, "Flicker (per s)")
	_light_flicker = SpinBox.new()
	_light_flicker.min_value = 0
	_light_flicker.max_value = 20
	_light_flicker.step = 0.5
	_light_flicker.tooltip_text = "0: a steady light. Higher: flickers faster (a candle about 3, a dodgy bulb 8+)"
	_light_flicker.value_changed.connect(func(v): set_value(selected, "flicker", v, "light-flicker"))
	frow.add_child(_light_flicker)
	_inspector.add_child(frow)
	_rows["flicker"] = frow
	# A street light steady or flickering, and how fast (RL 27 note 7: "make street light (flickering) town just
	# an option for street light (town)... add a slider so I can control the rate at which it flickers"). Flickering is
	# still the old "city/streetlight_flicker" model, so old maps load as they were; its speed is the key "flicker".
	_street_flicker_row = HBoxContainer.new()
	_street_flicker_check = CheckBox.new()
	_street_flicker_check.text = "Flickering"
	_street_flicker_check.focus_mode = Control.FOCUS_NONE
	_street_flicker_check.tooltip_text = "A bad bulb: now and then it sags to a dull glow and swells back"
	_street_flicker_check.toggled.connect(func(on): set_street_flicker(on))
	_street_flicker_row.add_child(_street_flicker_check)
	_label(_street_flicker_row, " Speed")
	_street_flicker_speed = HSlider.new()
	_street_flicker_speed.min_value = 1
	_street_flicker_speed.max_value = Models.FLICKER_SPEEDS
	_street_flicker_speed.step = 1
	_street_flicker_speed.custom_minimum_size.x = 110
	_street_flicker_speed.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_street_flicker_speed.focus_mode = Control.FOCUS_NONE
	_street_flicker_speed.tooltip_text = "How often it flickers: 1 now and then, 10 as fast as it goes (never a strobe)"
	_street_flicker_speed.value_changed.connect(func(v):
		_street_flicker_words.text = " %d" % int(v)
		if not _spin_sync:
			set_value(selected, "flicker", int(v), "street-flicker-speed"))
	_street_flicker_row.add_child(_street_flicker_speed)
	_street_flicker_words = _label(_street_flicker_row, " 10")
	_inspector.add_child(_street_flicker_row)
	_rows["street_flicker"] = _street_flicker_row
	# Water's flow, still to a roaring river (RL 27 note 6); it runs along its own x (turn it with R)
	var flow_row := HBoxContainer.new()
	_label(flow_row, "Flow")
	_water_flow = HSlider.new()
	_water_flow.min_value = -1
	_water_flow.max_value = 10
	_water_flow.step = 1
	_water_flow.custom_minimum_size.x = 120
	_water_flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_water_flow.focus_mode = Control.FOCUS_NONE
	_water_flow.tooltip_text = "Left end: completely still, a mirror. One step up: the faintest ripples. Higher: it flows along its own x (turn it with R to aim the current), up to a roaring river"
	_water_flow.value_changed.connect(func(v):
		_water_flow_words.text = flow_words(int(v))
		if not _spin_sync:
			set_value(selected, "flow", int(v), "water-flow"))
	flow_row.add_child(_water_flow)
	_water_flow_words = _label(flow_row, "")
	_inspector.add_child(flow_row)
	_rows["water_flow"] = flow_row
	# ...how deep it is, and whether players wade in it or walk on it (Dec 24: water_deep.gd)
	_water_depth = _worded_slider("water_depth", "Depth", roundi(DeepWater.MOST / DEPTH_STEP), "depth", depth_words,
			"Left end: a thin sheet. Further right: deeper, up to 2.5 m. The water grows upward from where it stands, so put it on the floor of a pool and fill it up",
			func(v: int) -> float: return depth_of(v))
	var wade_row := HBoxContainer.new()
	_water_wade = CheckBox.new()
	_water_wade.text = "Players wade in it"
	_water_wade.focus_mode = Control.FOCUS_NONE
	_water_wade.tooltip_text = "Ticked: players sink to the bottom and wade, a little slower, with ripples round them. Over their heads they hold Jump to swim up, and jump out. Nobody drowns. Unticked: they walk on top of it"
	_water_wade.toggled.connect(func(on: bool) -> void: set_value(selected, "wade", on))
	wade_row.add_child(_water_wade)
	_water_bed = CheckBox.new()
	_water_bed.text = "Sandy bottom"
	_water_bed.focus_mode = Control.FOCUS_NONE
	_water_bed.tooltip_text = "Ticked: a bottom of sand and pebbles of its own. Unticked: you see (and stand on) whatever lies under the water, like a pool's tiles"
	_water_bed.toggled.connect(func(on: bool) -> void: set_value(selected, "bare", not on))
	wade_row.add_child(_water_bed)
	_inspector.add_child(wade_row)
	_rows["water_wade"] = wade_row
	# Grass, from moss to a field of wildflowers (Dec 21: grass_growth.gd), and how fast a light-up dance floor changes
	_grow_slider = _worded_slider("grass_grow", "Growth", GroundBlock.GrassGrowth.STOPS.size() - 1, "grow", GroundBlock.GrassGrowth.stop_words,
			"Left end: moss only, no blades of grass. Right end: tall grass full of wildflowers. In between: a kempt lawn (like a golf course), an ordinary lawn, then unkempt grass, then a meadow",
			GroundBlock.GrassGrowth.at_stop)
	_tempo_slider = _worded_slider("dance_tempo", "Speed", HollowBuildings.DanceFloor.TEMPOS.size() - 1, "tempo", HollowBuildings.DanceFloor.tempo_words,
			"Left end: stopped, the lights hold still. The mark in the middle is the usual speed. Everyone sees the same squares at the same moment")
	_tempo_slider.tick_count = 3   # (a mark at each end and at the usual speed)
	_tempo_slider.ticks_on_borders = true
	# Brightness of anything that gives off light (Dec 21: "a brightness slider for all post lanterns, street lights, etc."):
	# its light and its own glowing parts, off to twice as bright; the mark in the middle is as it was made
	_bright_slider = _worded_slider("bright", "Brightness", LightDim.STEPS, "bright", LightDim.words,
			"Left end: off, no light and its glass unlit. The mark in the middle is as it comes. Right end: twice as bright")
	_bright_slider.tick_count = 3
	_bright_slider.ticks_on_borders = true
	# (no "Prop" type dropdown any more: Sara, Dec 13 "Remove the prop drop down from the right creative menu")
	# How an animated prop starts the round (lit, open, messy...; Ted, Nov 26)
	var st_row := HBoxContainer.new()
	_label(st_row, "Starts")
	_state_button = _small_button(st_row, "", func():
		var q := piece(selected)
		var pt: String = q.get("prop", "")
		set_value(selected, "state", (int(q.get("state", 0)) + 1) % PropLib.PropAnims.state_count(pt)))
	_state_button.tooltip_text = "How it starts each round (demons can still change it with E)"
	_inspector.add_child(st_row)
	_rows["state"] = st_row
	# Try out what a prop does without a test round (Ted, Dec 1: "an 'animate' button... that will cause the
	# animation for that prop... For things like fireworks/tnt, they could go off and explode or whatever, and then
	# just reappear... if I could turn on multiple at a time, i could hear how they sound together")
	var an_row := VBoxContainer.new()
	var an_line := HBoxContainer.new()
	an_row.add_child(an_line)
	_animate_button = _small_button(an_line, "Animate", func(): animate_selected())
	_animate_button.tooltip_text = "What E does in a round, here and now (every selected prop that does something). Nothing on the map changes."
	_small_button(an_line, "Stop all", func(): stop_animating()).tooltip_text = "Every prop you have set going, back as it was"
	_inspector.add_child(an_row)
	_rows["animate"] = an_row
	# Fixed in place / can't be possessed (Ted, Nov 27)
	var fx_row := HBoxContainer.new()
	_fixed_check = CheckBox.new()
	_fixed_check.text = "Fixed in place"
	_fixed_check.tooltip_text = "For the round: this prop never moves. It hangs in the air if you put it there, and bumps, blasts, skills and other props can't shift it, so you can use it like a piece of a building. Only a demon possessing it can walk off with it (tick Can't be possessed to stop that). To stop yourself moving it while you build, use Lock in place (K)"
	_fixed_check.toggled.connect(func(on): set_value(selected, "fixed", on))
	fx_row.add_child(_fixed_check)
	_no_possess_check = CheckBox.new()
	_no_possess_check.text = "Can't be possessed"
	_no_possess_check.tooltip_text = "Demons can't possess this one, but they can still copy its look"
	_no_possess_check.toggled.connect(func(on): set_value(selected, "no_possess", on))
	fx_row.add_child(_no_possess_check)
	# (Sara, Dec 13: "a prop can't be transformable (like you did with "can't be possessed")")
	_no_copy_check = CheckBox.new()
	_no_copy_check.text = "Can't be copied"
	_no_copy_check.tooltip_text = "Demons can't change into this one (copy its look); possessing it still works unless that is ticked too"
	_no_copy_check.toggled.connect(func(on): set_value(selected, "no_copy", on))
	fx_row.add_child(_no_copy_check)
	_inspector.add_child(fx_row)
	_rows["prop_flags"] = fx_row
	# (the Locked row is at the top now, under the piece's name: Ted, Dec 15)
	# (what a lock stops, in one block under one padlock box: RL 27 note 8; Copy, which a lock doesn't stop, below it)
	var acts := VBoxContainer.new()
	var brow := HBoxContainer.new()
	_small_button(brow, "Move (G)", func(): begin("move"))
	_small_button(brow, "Turn (R)", func(): begin("rotate"))
	_small_button(brow, "Size (T)", func(): begin("scale"))
	_extend_button = _small_button(brow, "Extend (V)", func(): begin("extend"))
	# Repeated stone floor tiles -> one paving block the same size (Ted, Nov 28)
	_paving_row = HBoxContainer.new()
	acts.add_child(_paving_row)
	var pv1 := _small_button(_paving_row, "Turn into paving", func(): to_paving(false))
	pv1.name = "ToGround"
	pv1.tooltip_text = "Swap this floor (however many tiles) for one ground block covering the same ground: it never stretches, you can paint its shape, and it is far lighter to draw"
	var pv2 := _small_button(_paving_row, "...every floor like it", func(): to_paving(true))
	pv2.tooltip_text = "The same, for every floor on the map made of this tile"
	acts.add_child(brow)
	acts.move_child(brow, 0)
	_build_corners(acts)
	acts.move_child(_corner_row, 1)
	acts.move_child(_radius_row, 2)
	_rows["buttons"] = brow
	var brow2 := HBoxContainer.new()
	_small_button(brow2, "Delete", delete_selected)
	var tw := _small_button(brow2, "Trim to walls", trim_to_walls)   # (floors only: shown by _sync_inspector)
	tw.name = "TrimWalls"
	tw.tooltip_text = "Cut this floor back to the outside of the walls standing on it, or to the map's edge where there is no wall (Ted, Dec 14). Only cuts; tiles in a row shrink evenly. Ctrl+Z undoes it"
	var drop := _small_button(brow2, "Drop (gravity)", settle_selected)   # (props only: shown by _sync_inspector; RL 27 note 4)
	drop.name = "Drop"
	drop.tooltip_text = "Let the selected props fall straight down and settle on whatever is under them, the way they rest in a round. A prop stuck into something is lifted out onto it first. A blanket drapes itself over what is under it. Ctrl+Z undoes it"
	acts.add_child(brow2)
	_rows["buttons2"] = brow2
	var acts_box := _lock_cover(acts)
	_inspector.add_child(acts_box)
	_rows["acts"] = acts_box
	var brow3 := HFlowContainer.new()
	_small_button(brow3, "Duplicate (Ctrl-D)", func(): copy_selected()).tooltip_text = "A see-through copy follows the mouse: click where it goes (Esc: never mind)"
	_small_button(brow3, "Copy (Ctrl-C)", func(): clip_copy()).tooltip_text = "Keeps a copy to paste later with Ctrl-V, as often as you like, here or in another map"
	_small_button(brow3, "Paste (Ctrl-V)", func(): clip_paste()).tooltip_text = "What you copied with Ctrl-C follows the mouse: click where it goes (Esc: never mind)"
	_inspector.add_child(brow3)
	_rows["copy"] = brow3

	# (rows only a selected piece has: hidden with nothing selected, like the rest. Ted, Dec 10: with nothing
	# selected the panel still showed the last lantern's Style)
	for rk in ["style", "windows", "shop", "cshop", "streets", "paving", "inside", "plate"]:
		_rows[rk] = {"style": _style_row, "windows": _windows_row, "shop": _shop_row, "cshop": _cshop_row,
				"streets": _streets_row, "paving": _paving_row, "inside": _inside_row, "plate": _plate_row}[rk]
	_build_style_box()

	# Bottom: what's going on, and what the keys do right now
	_build_keys_box()
	_refresh_open_list()


# The palette's shut lists get their rows after Creative is up, a few a frame (Dec 25: some 1,900 buttons with a picture each were a
# second of standing still). One that is opened before its turn is filled there and then.
const FILL_MS := 4.0          # (a first guess) a frame's worth...
const FILL_SOON_MS := 50.0    # ...and with a search waiting for them
var _unfilled := []           # [the list's box, its entries, its category, its rows (null: not sorted yet), how many of them are in]
var _fill_order := []         # the boxes in the palette's own order, if one was filled before its turn
var _filter_due := false      # a search to be done once all are in
var fill_at_once := DisplayServer.get_name() == "headless"


func _fill_palette(ms: float, box: Control = null) -> void:
	var until := Time.get_ticks_usec() + ms * 1000.0
	while not _unfilled.is_empty():
		var u: Array = _unfilled[0]
		if box != null:
			var of_box := _unfilled.filter(func(x): return x[0] == box)
			if of_box.is_empty():
				return
			if of_box[0] != u and _fill_order.is_empty():
				_fill_order = _palette_sections.map(func(s): return s[1])
			u = of_box[0]
		# A to Z, and the variants of one thing under one row with a fly-out (Ted, RL 27: "hover over Blacksmith,
		# and then the 3 options would pop up, just to the right"); a search lists each variant itself
		if u[3] == null:
			u[3] = CreativeMenus.rows(u[1])
		while u[4] < u[3].size():
			if Time.get_ticks_usec() > until:
				return
			var row: Dictionary = u[3][u[4]]
			u[4] += 1
			if row.has("family"):
				_palette_family(u[0], row, u[2])
			else:
				_palette_button(u[0], row["label"], row["kind"], u[2])
		_unfilled.erase(u)
	if not _fill_order.is_empty():   # (a search shows a piece under the first of its lists: as if they had been filled in order)
		var by_box := {}
		for e in _palette_buttons:
			if not by_box.has(e[2]):
				by_box[e[2]] = []
			by_box[e[2]].append(e)
		_palette_buttons.clear()
		for b in _fill_order:
			_palette_buttons.append_array(by_box.get(b, []))
		_fill_order.clear()
	if _filter_due:
		_filter_palette(_search_box.text)


# Which lists of the palette each walk-in kind is in. Asks all the building scripts, which takes a second if nobody has read them yet, so
# what they said is kept on disk (as the kept pieces are: an update starts over).
var _walk_in_cats := {}
const CATS_FILE := "palette.json"

static func _kept_cats() -> Dictionary:
	if not MapCache.enabled:
		return {}
	var f := FileAccess.open(MapCache.dir + CATS_FILE, FileAccess.READ)
	var was = JSON.parse_string(f.get_as_text()) if f != null else null
	if not was is Dictionary or str(was.get("version")) != MapCache.version() or not was.get("cats") is Dictionary:
		return {}
	var cats: Dictionary = was["cats"]
	return cats if cats.size() == HollowBuildings.KINDS.size() and HollowBuildings.KINDS.keys().all(func(k): return cats.get(k) is Array) else {}


static func _keep_cats(cats: Dictionary) -> void:
	if not MapCache.enabled or not DirAccess.dir_exists_absolute(MapCache.dir) and DirAccess.make_dir_recursive_absolute(MapCache.dir) != OK:
		return
	var f := FileAccess.open(MapCache.dir + CATS_FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"version": MapCache.version(), "cats": cats}))


static func walk_in_cats() -> Dictionary:
	var out := {}
	for bk in HollowBuildings.KINDS:
		var bcats := ["Buildings"]   # (the bakery too: Ted, Dec 14, "Please move the Bakery to Buildings. It doesn't stand
		# out any longer": the Bakery section keeps its props, the building is listed with the other buildings)
		if bk in HollowBuildings.GATES:
			bcats = ["Fences/pillars/walls", "Graveyard"]
		elif bk in HollowBuildings.PLANTS:
			bcats = ["Hell garden", "Plants/landscaping"] if bk.begins_with("evil_") else (["Heavenly garden", "Plants/landscaping"] if bk.begins_with("divine_") else ["Plants/landscaping"])
		elif bk in HollowBuildings.SmallThings.KINDS:   # (where they were as props)
			bcats = PaletteCats.cats(bk)
		elif bk in HollowBuildings.TREES:
			bcats = ["Hell garden", "Plants/landscaping"] if bk.begins_with("evil_") else ["Plants/landscaping"]
		elif bk in HollowBuildings.SIGNS:
			bcats = ["Signs", "Street/Road"]
		elif bk == "dumpster_open" or bk in HollowBuildings.CURBS:
			bcats = ["Street/Road"]
		elif bk in HollowBuildings.HOOKS:
			bcats = ["Decorations", "Fences/pillars/walls"]
		elif bk in HollowBuildings.WATERFALLS:
			bcats = ["Plants/landscaping", "Ground"]
		elif bk == "fountain":
			bcats = ["Playground", "Decorations"]
		elif bk.begins_with("fountain_"):   # (the nine fountains: the holy ones in the heavenly garden, the evil in hell's)
			bcats = ["Playground", "Decorations"] + (["Heavenly garden"] if bk.ends_with("_holy") else (["Hell garden"] if bk.ends_with("_evil") else []))
		elif bk == "picnic_table":
			bcats = ["Playground", "Furniture"]
		elif bk in HollowBuildings.PLAYGROUND or bk in HollowBuildings.RIDES:
			bcats = ["Playground"]
		elif bk in HollowBuildings.PARTY:
			bcats = ["Party"]
		elif bk in HollowBuildings.LOGS:
			bcats = ["Buildings", "Playground"] if bk == "sandbox" else ["Buildings", "Fences/pillars/walls"]
		elif bk in HollowBuildings.SANDPILES:
			bcats = ["Playground", "Ground", "Plants/landscaping"]   # (Dec 11: sand_pile.gd)
		elif bk in HollowBuildings.HOLY_LIGHTS:
			bcats = ["Lighting", "Decorations"] if not bk.begins_with("lamp_post_") else ["Lighting", "Street/Road"]   # (Dec 13: holy_lights.gd; Dec 22: street_lamps.gd)
		elif bk in HollowBuildings.HolyHouses.KINDS:   # (Dec 17: heavenly / hellish houses, holy_houses.gd)
			bcats = HollowBuildings.HolyHouses.cats(bk)
		elif bk in HollowBuildings.CLOUD_HOUSES or bk in HollowBuildings.PearlyCheckpoint.KINDS:
			bcats = ["Buildings", "Heavenly garden"]
		elif bk in HollowBuildings.HellGate.KINDS:   # (Dec 20: beside the Pearly Gates in Buildings)
			bcats = ["Buildings", "Hell garden"]
		elif bk in HollowBuildings.WaysideShrine.KINDS:
			bcats = ["Buildings", "Heavenly garden", "Hell garden"]
		elif bk in HollowBuildings.GallowsStocks.KINDS:
			bcats = ["Buildings", "Graveyard", "Hell garden"]
		elif HollowBuildings.HotTub.has(bk):   # (Dec 25)
			bcats = ["Party", "Decorations", "Lighting"]
		elif HollowBuildings.Firepit.has(bk):   # (Dec 22)
			bcats = ["Lighting", "Decorations"]
		elif HollowBuildings.NetCourts.has(bk) or HollowBuildings.NetGear.has(bk):   # (Dec 25)
			bcats = ["Playground", "Furniture"] if bk == "pong_table" else ["Playground", "Street/Road"]
		elif HollowBuildings.VolleyNet.has(bk):   # (Dec 22)
			bcats = ["Playground", "Street/Road"]
		elif HollowBuildings.Hoops.has(bk):   # (Dec 21: basketball hoops)
			bcats = ["Playground", "Street/Road"]
		elif bk == "bone_bridge":
			bcats = ["Buildings", "Hell garden", "Heavenly garden"]
		elif bk == "lava_moat" or bk == "lava_moat_corner":
			bcats = ["Ground", "Hell garden", "Heavenly garden"]
		elif bk == "tree_of_life":
			bcats = ["Plants/landscaping", "Heavenly garden"]
		elif bk == "qliphoth":
			bcats = ["Plants/landscaping", "Hell garden"]
		elif bk == "darkhouse" or bk == "butcher_shop":   # (Dec 15; the butcher shop Dec 16)
			bcats = ["Buildings", "Hell garden"]
		elif bk == "lighthouse":
			bcats = ["Buildings", "Heavenly garden"]
		elif bk == "crooked_crypt":
			bcats = ["Buildings", "Graveyard", "Hell garden"]
		elif bk == "computer_shop" or bk == "pawn_shop" or bk == "laundromat" or bk == "cloister" or bk == "halo_cafe":
			bcats = ["Buildings"]
		elif HollowBuildings.SwampPieces.has(bk):   # (Dec 22: the lava swamp's stump, bones and burnt trees)
			bcats = ["Plants/landscaping", "Hell garden"] if bk.begins_with("swamp_tree") or bk.begins_with("basalt_") or bk.begins_with("lava_tube_") else ["Buildings", "Hell garden"]
		elif bk in HollowBuildings.PowerTriggers.KINDS:
			bcats = ["Powerables"]   # (Ted, Dec 10: levers, buttons, plates...: power_triggers.gd)
		elif bk in HollowBuildings.AshStone.KINDS:   # (Dec 22: the ash daylight pieces)
			bcats = HollowBuildings.AshStone.cats(bk)
		elif HollowBuildings.AcrePieces.has(bk):   # (Dec 23)
			bcats = HollowBuildings.AcrePieces.cats(bk)
		elif HollowBuildings.DayPieces.has(bk):   # (Dec 23)
			bcats = HollowBuildings.DayPieces.cats(bk)
		elif HollowBuildings.WinterPieces.has(bk):   # (Dec 23)
			bcats = HollowBuildings.WinterPieces.cats(bk)
		elif HollowBuildings.NeonSigns.has(bk):
			bcats = ["Signs", "Street/Road", "Lighting"]
		elif HollowBuildings.WetStreet.has(bk):
			bcats = ["Ground", "Street/Road"]
		elif HollowBuildings.UndercroftPieces.has(bk):   # (Dec 23)
			bcats = HollowBuildings.UndercroftPieces.cats(bk)
		elif HollowBuildings.WellDonePieces.has(bk):   # (Dec 25)
			bcats = HollowBuildings.WellDonePieces.cats(bk)
		elif HollowBuildings.MuseumPieces.has(bk):   # (Dec 25)
			bcats = HollowBuildings.MuseumPieces.cats(bk)
		elif HollowBuildings.FunfairPieces.has(bk):   # (Dec 26)
			bcats = HollowBuildings.FunfairPieces.cats(bk)
		elif HollowBuildings.OfficePieces.has(bk):   # (Dec 26)
			bcats = HollowBuildings.OfficePieces.cats(bk)
		elif HollowBuildings.HaloWorksPieces.has(bk):   # (Dec 26)
			bcats = HollowBuildings.HaloWorksPieces.cats(bk)
		elif HollowBuildings.ChoirPieces.has(bk):   # (Dec 26)
			bcats = HollowBuildings.ChoirPieces.cats(bk)
		elif HollowBuildings.LostPieces.has(bk):   # (Dec 26)
			bcats = HollowBuildings.LostPieces.cats(bk)
		elif HollowBuildings.SkyPieces.has(bk):   # (Jan 1)
			bcats = HollowBuildings.SkyPieces.cats(bk)
		elif HollowBuildings.Blankets.has(bk):   # (Dec 27)
			bcats = HollowBuildings.Blankets.cats(bk)
		elif HollowBuildings.Stickers.has(bk):   # (Dec 27)
			bcats = HollowBuildings.Stickers.cats(bk)
		out[bk] = bcats
	return out


# The palette's "you are here": the group and section of the topmost visible row.
func _update_palette_where() -> void:
	if _palette_scroll == null or not _palette_scroll.is_visible_in_tree():
		return
	var top := float(_palette_scroll.scroll_vertical) + 4.0
	var group := ""
	var section := ""
	var section_y := -1.0
	for g in _palette_groups:
		if g[0].visible and g[0].position.y <= top:
			group = g[1]
	for sec in _palette_sections:
		var hdr: Control = sec[0]
		if hdr.visible and hdr.position.y <= top and hdr.position.y > section_y:
			section_y = hdr.position.y
			section = sec[2]
	var group_y := -1.0
	for g in _palette_groups:
		if g[1] == group:
			group_y = g[0].position.y
	var text := section
	if group != "":
		text = group if section_y < group_y else "%s  >  %s" % [group, section]
	if text == "":
		text = "Special structures"
	# (RL 27 note 3: inside an open list this is its header too, arrow and all: click it to shut the list)
	_where_section = []
	if section_y >= group_y or group == "":
		for sec in _palette_sections:
			if sec[2] == section and (sec[0] as Control).position.y == section_y:
				_where_section = sec
	if not _where_section.is_empty() and (_where_section[0] as Control).position.y >= float(_palette_scroll.scroll_vertical) - 2.0:
		_where_section = []   # (its own header is still in sight: no second one up here)
	if not _where_section.is_empty() and (_where_section[1] as Control).visible:
		text = "▼ " + text
	if _palette_where.text != text:
		_palette_where.text = text


# Shut the list you're in (the header at the top of the palette) and scroll back to its header.
func fold_current_section() -> void:
	if _where_section.is_empty():
		return
	var hdr: Button = _where_section[0]
	var box: Control = _where_section[1]
	if not box.visible:
		return
	box.visible = false
	hdr.text = "▶ " + hdr.text.substr(2)
	close_flyout()
	_palette_scroll.scroll_vertical = int(hdr.position.y)
	(func(): _palette_scroll.scroll_vertical = int(hdr.position.y)).call_deferred()


# A foldable list in the palette: click its header to open or close it.
func _palette_section(pal: Control, title: String, open: bool) -> VBoxContainer:
	var header := Button.new()
	header.text = ("▼ " if open else "▶ ") + title
	header.alignment = HORIZONTAL_ALIGNMENT_LEFT
	header.flat = true
	header.focus_mode = Control.FOCUS_NONE
	pal.add_child(header)
	var box := VBoxContainer.new()
	box.visible = open
	pal.add_child(box)
	header.pressed.connect(func():
		_fill_palette(INF, box)
		box.visible = not box.visible
		header.text = ("▼ " if box.visible else "▶ ") + title)
	_palette_sections.append([header, box, title.get_slice(" (", 0)])
	return box


# Shut every list in the palette (the "Collapse all" button). A search or "Only switchable" still shows its finds.
func collapse_palette() -> void:
	if _search_box and _search_box.text != "":
		_search_box.text = ""
		_filter_palette("")
	for sec in _palette_sections:
		(sec[1] as Control).visible = false
		var header: Button = sec[0]
		if header.text.begins_with("▼ "):
			header.text = "▶ " + header.text.substr(2)
	if _only_switchable:
		_filter_palette("")


func _palette_button(sec: VBoxContainer, text: String, kind: String, cat := "", role := "") -> void:
	var b := _piece_button(sec, text, kind)
	if role == "variant":
		b.visible = false   # (shown only by a search; otherwise it's in its family's fly-out)
	var switchable := kind.begins_with("prop:") and not PropLib.PropAnims.entry(kind.substr(5)).is_empty()
	_palette_buttons.append([b, (text + " " + cat + " " + kind).to_lower(), sec, switchable, kind, role])


# A button that arms a piece to place: its little picture, and a star for a prop that does something with E.
func _piece_button(parent: Control, text: String, kind: String) -> Button:
	var b := _small_button(parent, " " + text, func(): _arm(kind))
	if kind.begins_with("building:") and HollowBuildings.SkyPieces.has(kind.substr(9)):
		b.tooltip_text = HollowBuildings.SkyPieces.help(kind.substr(9))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# A little picture of it (made ahead of time by tools/make_thumbs.gd)
	var thumb := "res://assets/thumbs/%s.png" % kind.replace(":", "_").replace("/", "__")
	if not kind.contains(":"):
		thumb = "res://assets/thumbs/piece_%s.png" % kind
	if ResourceLoader.exists(thumb):
		b.icon = load(thumb)
		b.add_theme_constant_override("icon_max_width", 48)
		b.custom_minimum_size.y = 52
	# (no tooltip: it only repeated the name, over the very pictures you were choosing from: Ted, Dec 21)
	var switchable := kind.begins_with("prop:") and not PropLib.PropAnims.entry(kind.substr(5)).is_empty()
	if switchable:
		# (Ted, Nov 29: "a * or something which indicates very clearly that it is an animatable prop")
		b.text = " %s %s" % [_switch_mark(), text]
		b.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.93, 0.62))
		# what E does, on the line at the foot of the palette while the mouse is on it
		b.set_meta("hint", "%s E in a round: %s" % [_switch_mark(), PropLib.PropAnims.verb(kind.substr(5))])
		b.mouse_entered.connect(func(): _palette_hint.text = b.get_meta("hint"))
		b.mouse_exited.connect(func():
			if _palette_hint.text == b.get_meta("hint"):
				_palette_hint.text = "")
	return b


# One row for the variants of one thing (plain, Heavenly, Hellish...): hover it (or click) and they open to its right.
func _palette_family(sec: VBoxContainer, row: Dictionary, cat: String) -> void:
	var members: Array = row["members"]
	var b := _piece_button(sec, str(row["label"]), str(members[0][1]))
	b.text = " %s   ▸ %d" % [row["label"], members.size()]
	for c in b.pressed.get_connections():
		b.pressed.disconnect(c["callable"])
	b.pressed.connect(func(): open_flyout(b, members))
	b.mouse_entered.connect(func(): open_flyout(b, members))
	_palette_families.append([b, sec, members])
	for m in members:   # (the variants themselves, hidden: a search shows them one by one)
		_palette_button(sec, str(m[0]), str(m[1]), cat, "variant")


# The fly-out beside a family row: a button for each variant.
var flyout_pinned := false     # (tools and tests: it stays open without a mouse over it)


func open_flyout(from: Button, members: Array) -> void:
	if _flyout == null:
		_flyout = PanelContainer.new()
		_flyout.name = "Flyout"
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.11, 0.12, 0.15, 0.97)
		sb.border_color = Color(1.0, 0.82, 0.38, 0.6)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(6)
		_flyout.add_theme_stylebox_override("panel", sb)
		_flyout.add_child(VBoxContainer.new())
		ui.add_child(_flyout)
	var col: VBoxContainer = _flyout.get_child(0)
	if _flyout_from != from or not _flyout.visible:
		for c in col.get_children():
			col.remove_child(c)
			c.queue_free()
		for m in members:
			var kind := str(m[1])
			var vb := _piece_button(col, str(m[0]), kind)
			vb.custom_minimum_size.x = 260
			vb.pressed.connect(func(): close_flyout())
	_flyout_from = from
	_flyout.visible = true
	ui.move_child(_flyout, -1)
	_flyout.reset_size()
	var r := from.get_global_rect()
	var vh := get_viewport().get_visible_rect().size.y
	_flyout.position = Vector2(r.end.x + 2.0, clampf(r.position.y, 4.0, maxf(4.0, vh - _flyout.get_combined_minimum_size().y - 4.0)))


func close_flyout() -> void:
	if _flyout != null:
		_flyout.visible = false
	_flyout_from = null


# (in _process) the fly-out shuts when the mouse is on neither it nor its row, or the row scrolled away
func _tend_flyout() -> void:
	if _flyout == null or not _flyout.visible:
		return
	if not is_instance_valid(_flyout_from) or not _flyout_from.is_visible_in_tree():
		close_flyout()
		return
	if DisplayServer.get_name() == "headless" or flyout_pinned:
		return   # (no mouse: tests open and shut it themselves)
	var m := get_viewport().get_mouse_position()
	var a := _flyout_from.get_global_rect().grow(2.0)
	var f := _flyout.get_global_rect().grow(6.0)
	var bridge := Rect2(Vector2(a.end.x - 4.0, minf(a.position.y, f.position.y)), Vector2(f.position.x - a.end.x + 8.0, maxf(a.end.y, f.end.y) - minf(a.position.y, f.position.y)))
	if not (a.has_point(m) or f.has_point(m) or bridge.has_point(m)):
		close_flyout()


# The mark on a prop that does something with E: a star where the font has one.
func _switch_mark() -> String:
	var f: Font = ThemeDB.fallback_font
	return "\u2605" if f != null and f.has_char(0x2605) else "*"


# One of an effect's colours back to its own.
func clear_effect_color(i: int, key: String) -> void:
	if i < 0 or i >= map["pieces"].size() or not _may_edit():
		return
	_begin_change("%d:fx-clear-%s" % [i, key])
	var targets := [i]
	if i == selected:
		targets.append_array(members)
	for m: int in targets:
		var q := piece(m)
		if q.is_empty() or q["type"] != "effect":
			continue
		q.erase(key)
		map["pieces"][m] = _cleaned_piece(q)
		_refresh_piece(m)
	if i == selected:
		_sync_inspector()
	_after_change()


# An effect's colours all at once (a ready-made palette, or back to its own): one step to undo.
func set_effect_colors(i: int, cols: Array) -> void:
	if i < 0 or i >= map["pieces"].size() or not _may_edit():
		return
	_begin_change("%d:fx-colours" % i)
	var targets := [i]
	if i == selected:
		targets.append_array(members)
	for m: int in targets:
		var q := piece(m)
		if q.is_empty() or q["type"] != "effect":
			continue
		for n in 3:
			var key: String = ["color", "color2", "color3"][n]
			if n < cols.size():
				q[key] = str(cols[n])
			else:
				q.erase(key)
		map["pieces"][m] = _cleaned_piece(q)
		_refresh_piece(m)
	if i == selected:
		_sync_inspector()
	_after_change()


# Typing in the search box shows only what matches (every word has to match), with their lists opened.
func _filter_palette(text: String) -> void:
	var words := text.to_lower().split(" ", false)
	var shown := {}
	var listed := {}   # (a search shows each piece once, even one filed under two headings: Ted, Dec 3)
	var filtering := not words.is_empty() or _only_switchable
	_filter_due = filtering and not _unfilled.is_empty()
	if _filter_due:
		return   # (in a moment: _fill_palette does it once they are all in)
	for fam in _palette_families:   # (a family row at rest; a search lists its variants one by one instead)
		(fam[0] as Button).visible = not filtering
	if filtering:
		close_flyout()
	for e in _palette_buttons:
		if not filtering:
			e[0].visible = e[5] != "variant"
			shown[e[2]] = true
			continue
		var ok := true
		for w in words:
			if not w in e[1]:
				ok = false
				break
		if _only_switchable and not e[3]:
			ok = false
		if ok and filtering:
			if listed.has(e[4]):
				ok = false
			listed[e[4]] = true
		e[0].visible = ok
		if ok:
			shown[e[2]] = true
	for sec in _palette_sections:
		if words.is_empty() and not _only_switchable:
			sec[0].visible = true
			continue
		sec[0].visible = shown.has(sec[1])
		sec[1].visible = shown.has(sec[1])


# A row with a slider that sets one of the selected piece's keys (0 to `most`) and says where it stands in words.
# (`value`: what a place on it is stored as, when that isn't its number.)
func _worded_slider(row: String, title: String, most: int, key: String, words: Callable, tip: String, value := Callable()) -> HSlider:
	var box := HBoxContainer.new()
	_label(box, title)
	var sl := HSlider.new()
	sl.min_value = 0
	sl.max_value = most
	sl.step = 1
	sl.custom_minimum_size.x = 120
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.focus_mode = Control.FOCUS_NONE
	sl.tooltip_text = tip
	box.add_child(sl)
	var said := _label(box, "")
	sl.set_meta("said", said)
	sl.set_meta("words", words)
	sl.value_changed.connect(func(v: float):
		said.text = " " + str(words.call(int(v)))
		if not _spin_sync:
			set_value(selected, key, value.call(int(v)) if value.is_valid() else int(v), row))
	_inspector.add_child(box)
	_rows[row] = box
	return sl


func _show_slider(sl: HSlider, v: int) -> void:
	_spin_sync = true
	sl.value = v
	_spin_sync = false
	(sl.get_meta("said") as Label).text = " " + str((sl.get_meta("words") as Callable).call(v))


# Water's depth: the slider's left end is the thin sheet it always was, then steps of DEPTH_STEP m from the least there is.
const DEPTH_STEP := 0.05


static func depth_of(v: int) -> float:
	return snappedf(maxf(v * DEPTH_STEP, DeepWater.LEAST), DEPTH_STEP) if v > 0 else 0.0


static func depth_words(v: int) -> String:
	return "%.2f m" % depth_of(v) if v > 0 else "Thin sheet"


# Water's flow in words (the slider's -1 to 10).
static func flow_words(f: int) -> String:
	if f < 0:
		return " Completely still"
	if f == 0:
		return " Barely stirs"
	return " " + ["Drifting", "Drifting", "Gentle", "Gentle", "Stream", "Stream", "River", "River", "Rapids", "Roaring"][clampi(f, 1, 10) - 1]


# Every selected street light flickering or steady (one undo step).
func set_street_flicker(on: bool) -> void:
	if selected < 0 or not _may_edit():
		return
	var want := "city/streetlight_flicker" if on else "city/streetlight"
	_begin_change("%d:street-flicker" % selected)
	for i in [selected] + members:
		var q := piece(i)
		if q.get("type", "") == "model" and str(q.get("model", "")) in STREET_LIGHTS and q["model"] != want:
			q["model"] = want
			map["pieces"][i] = _cleaned_piece(q)
			_refresh_piece(i)
	_sync_inspector()
	_after_change()


# `content` under a padlock box shown while the selection is locked (EditorLocks.wrap).
func _lock_cover(content: Control) -> Control:
	var w: Array = EditorLocks.wrap(content)
	_lock_covers.append(w[1])
	return w[0]


# ---- the right-hand pickers in groups (RL 27) ----

func _ground_kind_pick():
	var gp = GroupedPick.new()
	var names := {}
	for gk in GroundBlock.KINDS:
		if not gk in GroundBlock.OLD_GRASS:
			names[gk] = GroundBlock.KINDS[gk]
	gp.set_groups(CreativeMenus.picker_groups(CreativeMenus.GROUND_GROUPS, names))
	gp.tooltip_text = "Ctrl + mouse wheel cycles through them"
	gp.picked.connect(_pick_ground_kind)
	return gp


func _pick_ground_kind(id: String) -> void:
	if selected < 0:
		return
	var was: String = GroundBlock.kind_of(piece(selected))
	if id == "grass" and ([selected] + members).all(func(m: int) -> bool: return GroundBlock.kind_of(piece(m)) in GroundBlock.GRASSES):
		_sync_inspector()   # (grass already, however long it is: an older meadow isn't mown by picking what it is)
		return
	# (every ground block selected with it changes too: set_value)
	var fresh := ([selected] + members).filter(func(m: int) -> bool: return piece(m).get("type") == "ground" and not GroundBlock.is_cloud(piece(m)))
	if id in GroundBlock.CloudBank.KINDS and not _cloud_room(fresh.map(func(_m: int) -> Dictionary: return {"type": "ground", "look": GroundBlock.KINDS.keys().find(id)})):
		_sync_inspector()
		return
	# (a flat block turned into a cloud, or a cloud into foam: its own height, not the other's; each one selected by what it was)
	var other := func(a: String) -> bool:
		return (id in GroundBlock.SOFT) != (a in GroundBlock.SOFT) or (id in GroundBlock.CloudBank.KINDS) != (a in GroundBlock.CloudBank.KINDS) or (id == GroundBlock.BOOKS) != (a == GroundBlock.BOOKS)
	var tall: float = (GroundBlock.DEFAULT_SIZES.get(id, Vector3(4, 0.3, 4)) as Vector3).y
	var resize := members.filter(func(m: int) -> bool: return piece(m).get("type") == "ground" and other.call(GroundBlock.kind_of(piece(m))))
	set_value(selected, "look", GroundBlock.KINDS.keys().find(id), "look")
	for m: int in resize:
		var q := piece(m)
		if GroundBlock.kind_of(q) == id:
			q["size"][1] = tall
			map["pieces"][m] = _cleaned_piece(q)
			_refresh_piece(m)
	if other.call(was):
		var sz := MapData.vec(piece(selected)["size"])
		sz.y = tall
		set_value(selected, "size", sz, "look")


# Opens the selected piece's grouped Kind list (and one group's sub-list): the screenshot tool and tests.
func open_kind_menu(group := "") -> void:
	var gp = _kind_pick if _kind_pick.visible else _fx_kind
	if group == "":
		group = gp.group_of(gp.current)
	gp.open_group(group)


# ---- the top bar's drawers (RL 27) ----

# A top-bar button that drops a drawer down under it; returns the drawer's column to fill with `_drawer_row`.
func _drawer(bar: Control, title: String, tip: String) -> VBoxContainer:
	var b := Button.new()
	b.text = title + " ▾"
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	bar.add_child(b)
	var panel := PanelContainer.new()
	panel.name = "Drawer" + title
	panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.12, 0.15, 0.97)
	sb.border_color = Color(1.0, 0.82, 0.38, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	ui.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var i := _drawers.size()
	_drawers.append(panel)
	_drawer_buttons.append(b)
	b.toggled.connect(func(on): _show_drawer(i if on else -1))
	return col


func _drawer_row(col: VBoxContainer, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	if title != "":
		var l := _label(row, title)
		l.custom_minimum_size.x = 120
	col.add_child(row)
	return row


# Open drawer i (-1: none). One at a time.
func _show_drawer(i: int) -> void:
	for k in _drawers.size():
		var on := k == i
		(_drawers[k] as Control).visible = on
		(_drawer_buttons[k] as Button).set_pressed_no_signal(on)
	if i >= 0:
		ui.move_child(_drawers[i], -1)   # (over the side panels)
		_place_drawers()


func _close_drawers() -> void:
	_show_drawer(-1)


func drawer_open() -> bool:
	for d in _drawers:
		if (d as Control).visible:
			return true
	return false


# Open a drawer by its title (tests, the screenshot tool).
func open_drawer(title: String) -> void:
	for k in _drawers.size():
		if (_drawers[k] as Control).name == "Drawer" + title:
			_show_drawer(k)


func _place_drawers() -> void:
	for k in _drawers.size():
		var d: Control = _drawers[k]
		if d.visible:
			var b: Button = _drawer_buttons[k]
			var at := b.get_global_rect().position + Vector2(0, b.size.y + 4.0)
			var vw := get_viewport().get_visible_rect().size.x
			d.position = Vector2(clampf(at.x, 4.0, maxf(4.0, vw - d.size.x - 4.0)), at.y)


# The most used buttons outlined in gold (Ted: "appropriate outlining or highlighting for the most frequently used").
func _outline(b: Button) -> void:
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": Color(0.24, 0.2, 0.1), "hover": Color(0.34, 0.28, 0.13), "pressed": Color(0.42, 0.34, 0.14)}[st]
		sb.border_color = Color(1.0, 0.8, 0.3)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(5)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.75))


# Names over effects on or off, all of them at once (saved as an editor pref). Off, only the star markers show
# (MapFx's Marker; they pick and drag the same either way).
func set_effect_names(on: bool) -> void:
	effect_names = on
	_set_pref("effect_names", on)
	if _fx_names_check:
		_fx_names_check.set_pressed_no_signal(on)
	_sync_fx_tags()


# The direction lines on every piece, or only on what is selected (saved as an editor pref).
func set_axes_everywhere(on: bool) -> void:
	_axes.everywhere = on
	_axes.dirty = true
	_set_pref("axes_everywhere", on)
	if _axes_check:
		_axes_check.set_pressed_no_signal(on)


func _sync_fx_tags() -> void:
	for i in nodes.size():
		var n = nodes[i]
		if not is_instance_valid(n) or i >= map["pieces"].size() or map["pieces"][i].get("type", "") != "effect":
			continue
		var tag := (n as Node).find_child("Tag", true, false) as Label3D
		if tag != null:
			tag.visible = effect_names


func _label(parent: Control, text: String) -> Label:
	var l := Label.new()
	l.text = text
	parent.add_child(l)
	return l


func _small_button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE   # so keys go to the editor, not the button
	b.pressed.connect(action)
	parent.add_child(b)
	return b


# ---- Mid-air props and gravity (RL 27 note 4: "place a prop, even if it is mid-air. Then with that (or a group
# of) prop(s) selected, turn gravity/physics on, just to allow them to settle properly").
# PageUp / PageDown while placing lifts the see-through piece off what's under the mouse; "Drop (gravity)" lets the selected
# props fall, tip, lean and roll as they really would (prop_settle.gd, Dec 21: Ted's tools by the house "should tip over and
# rest against the building next to them"; one stuck into something comes out of it first), each by its true shape, lowest
# first. The others, and locked or fixed ones, stay put and are what they land on. One Ctrl+Z puts them all back.

const Settle = preload("res://scripts/prop_settle.gd")
const SETTLE_NOW_MS := 250.0   # (worked out at once up to this long; a bigger selection goes on over the next frames)
const SETTLE_FRAME_MS := 8.0
var _settling: RefCounted = null


func lift_placing(dir: int, fine := false) -> void:
	place_lift = maxf(0.0, place_lift + dir * (0.1 if fine else grid))
	_say("Placing %.2f m up  (PageUp / PageDown; Drop (gravity) lets it fall later)" % place_lift if place_lift > 0.0 else "Placing on what's under the mouse", 4.0)


# The selected props that may fall: the selection and its members, props only, none locked or fixed in place (those are
# what the others can settle onto).
func _settle_ids() -> Array:
	var ids := []
	for i in [selected] + members:
		if i >= 0 and i < map["pieces"].size() and not ids.has(i) and piece(i).get("type") == "prop" and not is_locked(i) and not piece(i).get("fixed", false) == true:
			ids.append(i)
	return ids


func _prop_body(i: int) -> StaticBody3D:
	if i >= nodes.size() or not is_instance_valid(nodes[i]):
		return null
	for c in nodes[i].get_children():
		if c is StaticBody3D:
			return c
	return null


func settle_selected() -> void:
	if not _may_edit():
		return
	var ids := _settle_ids()
	var cloths := _blanket_rows.chosen(self)   # (blankets drape themselves over what is under them: Dec 27)
	if ids.is_empty() and not cloths.is_empty():
		await _blanket_rows.drop(self, cloths)
		return
	if ids.is_empty():
		_say("Select one or more props to drop (locked ones and ones fixed in place stay put)", 3.0)
		return
	if _settling != null:
		_settling.stop = true
	var s: RefCounted = Settle.new(root.get_world_3d(), get_tree())
	s.ignore(_soft_bodies())   # (a prop falls through foam and clouds)
	s.edge = float(map["size"]) + 0.5   # (the inner faces of the map's walls, as a round builds them)
	s.outline = MapData.MapEdge.of(map)
	var was := {}
	for i in mini(nodes.size(), map["pieces"].size()):
		var p := piece(i)
		var b := _prop_body(i)
		if p.get("type") != "prop" or b == null or not PropLib.TYPES.has(PropLib.base_type(str(p.get("prop", "")))):
			continue
		was[i] = (nodes[i] as Node3D).global_transform
		s.add(i, PropLib.scaled(PropLib.of_piece(p), p.get("scale", 1.0), int(p.get("hp", 0))), was[i], b.get_rid(), i in ids)
	s.budget_ms = SETTLE_FRAME_MS
	s.first_ms = SETTLE_NOW_MS
	_settling = s
	await s.run(true)
	if _settling == s:
		_settling = null
	if s.stop:
		return
	var to := {}
	for i in s.moved:
		# (gone, or moved by someone while it was worked out: left as it is)
		if i < nodes.size() and is_instance_valid(nodes[i]) and (nodes[i] as Node3D).global_transform.is_equal_approx(was[i]) and piece(i).get("type") == "prop":
			to[i] = s.moved[i]
	if to.is_empty() and not cloths.is_empty():
		await _blanket_rows.drop(self, cloths)
		return
	if to.is_empty():
		_say("Already resting: nothing to drop", 3.0)
		return
	_begin_change("settle")
	for i in to:
		var n: Node3D = nodes[i]
		n.global_transform = to[i]["to"]
		var p := piece(i)
		var e := n.rotation
		p["pos"] = [snappedf(n.position.x, 0.001), snappedf(n.position.y, 0.001), snappedf(n.position.z, 0.001)]
		p["rot"] = [snappedf(rad_to_deg(e.x), 0.01), snappedf(rad_to_deg(e.y), 0.01), snappedf(rad_to_deg(e.z), 0.01)]
		map["pieces"][i] = _cleaned_piece(p)
		n.position = MapData.vec(p["pos"])   # (as the map has it, to the millimetre)
		n.rotation = MapData.rot_rad(p)
		n.set_meta("made", "")   # (it may still be falling: _rebuild_changed makes it again)
		if DisplayServer.get_name() != "headless":   # (seen falling and tipping, the way it went; tests: straight there)
			var keys: Array = to[i]["keys"]
			var end: Transform3D = n.global_transform
			var tw := n.create_tween()
			tw.tween_method(func(t: float): n.global_transform = Settle.pose_at(keys, t), 0.0, keys[-1][0], keys[-1][0])
			tw.tween_callback(func(): n.global_transform = end)
	_sync_inspector()
	_after_change()
	_say("Dropped %d prop%s (Ctrl+Z puts %s back)" % [to.size(), "" if to.size() == 1 else "s", "it" if to.size() == 1 else "them"], 3.0)


func _arm(kind: String) -> void:
	_end_drag(true)
	placing = kind
	if Fronts.has(kind):   # (it starts out facing the builder; the turn the walls were left at waits for the next wall)
		if not Fronts.has(_armed):
			_plain_yaw = place_yaw
		if kind != _armed:
			place_yaw = 0.0
	elif Fronts.has(_armed):
		place_yaw = _plain_yaw
	_armed = kind
	var label := kind
	for p in PIECES:
		if p[0] == kind:
			label = p[1]
	if kind.begins_with("prop:"):
		label = PropLib.label(kind.substr(5))
	if kind.begins_with("model:"):
		label = Models.label(kind.substr(6))
	if kind.begins_with("building:"):
		label = HollowBuildings.KINDS.get(kind.substr(9), label)
	if kind.begins_with("ground:"):
		label = GroundBlock.label(kind.substr(7))
	_clip.clear()
	place_lift = 0.0
	_say("Placing: %s  (PageUp / PageDown: place it higher, even in the air)" % label, 999.0)


func _refresh_open_list() -> void:
	if _open_pick == null:
		return
	var list := _open_pick.get_popup()
	list.clear(true)   # (the built-in ones' own list too)
	var built_in := PopupMenu.new()
	built_in.index_pressed.connect(func(i): _open_listed(built_in, i))
	for e in MapData.list_maps():
		var by: String = e.get("open_by", "")
		var on: PopupMenu = built_in if e["built_in"] else list
		on.add_item(e["name"] + (("  (locked: %s has it open)" % by if by != "" else "  (shared)") if e.get("shared", false) else ""))
		on.set_item_metadata(on.item_count - 1, e["path"])
	if list.item_count > 0:
		list.add_separator()
	list.add_submenu_node_item("Built-ins", built_in)


func _open_listed(list: PopupMenu, i: int) -> void:
	var p = list.get_item_metadata(i)
	if p is String and p != "":
		_close_drawers()
		open_shown.call_deferred(p)   # (the list is still busy with this click, and opening a map makes it anew)


# What "Open a map..." holds: [[words, path], ...], yours and the shared ones, or the ones behind "Built-ins".
func open_listed(built_in := false) -> Array:
	var list := _open_pick.get_popup()
	if built_in:
		list = list.get_item_submenu_node(list.item_count - 1)
	var out := []
	for i in list.item_count:
		if list.get_item_metadata(i) is String:
			out.append([list.get_item_text(i), list.get_item_metadata(i)])
	return out


func _sync_size_note() -> void:
	if _size_note == null:
		return
	var big := MapData.too_big(float(map["size"])) != ""
	_size_note.text = "%d m across%s" % [roundi(float(map["size"]) * 2.0), " - too big?" if big else ""]
	_size_note.modulate = Color(1.0, 0.72, 0.3) if big else Color(1, 1, 1, 0.7)


func _sync_settings() -> void:
	if _name_edit == null:
		return
	if _shared_check:
		_shared_check.set_pressed_no_signal(shared_save)
	if _name_edit.text != map["name"]:
		_name_edit.text = map["name"]
	if _author_edit.text != map["author"]:
		_author_edit.text = map["author"]
	for k in _setting_spins:
		_setting_spins[k].set_value_no_signal(map[k])
	_sync_size_note()
	_ground_pick.color = Color(map["ground_color"])
	_wall_pick.color = Color(map["wall_color"])
	if _terrain_pick:
		_terrain_pick.select(Terrain.BIOMES.keys().find(str(map["terrain"].get("biome", ""))) + 1)
	_time_pick.select(MapData.TIMES.find(map["time"]))
	_weather_pick.select(MapData.WEATHERS.find(map["weather"]))
	_sky_pick.select(MapData.SKIES.find(map.get("sky", "")) + 1)
	_backdrop_pick.select(MapData.BACKDROPS.find(map["backdrop"]))
	_cycle_pick.select(MapData.CYCLES.find(map["cycle"]))
	if not active():
		return   # (saved by itself under another name during Test play: the round keeps its own weather, and its rooms dry)
	main.graphics.mood = map.get("mood", "")
	main.graphics.set_time_of_day(map["time"])
	main.graphics.snowed = map.get("snowed", false)
	main.graphics.sky = map.get("sky", "")
	main.graphics.set_weather(map["weather"])
	main.graphics.set_roofs(null, 0.0)   # (being built: nothing is felt out yet)
	main.graphics.set_day_cycle(map["cycle"])


# What a piece is, in words (Ted, Nov 26: a placed Townhouse just said "building"): the inspector's title
# and the messages while moving, dragging or extending it all use this.
func piece_name(p: Dictionary) -> String:
	var t: String = p.get("type", "")
	match t:
		"prop":
			return PropLib.label(p["prop"])
		"model":
			return Models.label(p["model"])
		"building":
			return HollowBuildings.KINDS.get(p.get("kind", ""), "Walk-in building")
		"ground":
			var gk: Array = GroundBlock.KINDS.keys()
			return GroundBlock.label(gk[clampi(int(p.get("look", 0)), 0, gk.size() - 1)])
	if t == "effect":
		return "Effect: " + MapFx.label(str(p.get("kind", "sparkles")))
	var title := t
	for q in PIECES:
		if q[0] == t:
			title = q[1]
	if t in ["bouncy", "bouncy_once", "bouncy_super"]:
		var skins: Array = Bouncy.skin_names({"bouncy": "metal", "bouncy_once": "wood", "bouncy_super": "super"}[t])
		var look := int(p.get("look", 0))
		if look > 0 and look < skins.size():
			title += ": " + str(skins[look])
	return title


func _sync_inspector() -> void:
	if _inspector == null:
		return
	PowerLinks.editor_sync(self)   # (powerables: "Powered: link 3..." and the lines between linked pieces)
	_sync_fx_tags()
	var has := selected >= 0
	for k in _rows:
		_rows[k].visible = has
	if not has:
		_insp_title.text = "Nothing selected.\nClick a piece to select it."
		for c in _lock_covers:
			c.show_lock(false)
		_sync_style_box([])
		return
	var p := piece(selected)
	var t: String = p["type"]
	var grouped: bool = p.has("group")
	_rows["group"].visible = not members.is_empty() or grouped
	_group_label.text = ("%d selected%s" % [members.size() + 1, " (a group)" if grouped else ""]) if not members.is_empty() else "In a group"
	_group_btn.visible = not members.is_empty()
	_ungroup_btn.visible = grouped
	var title := piece_name(p)
	if t == "prop":
		title = "Prop: %s (%d%% size: Alt + mouse wheel)" % [title, roundi(float(p.get("scale", 1.0)) * 100.0)]
	if t == "model":
		title = "%s (%s)" % [title, Models.category(p["model"])]
	_insp_title.text = title
	var vals := {"pos": p["pos"], "rot": p.get("rot", [0, 0, 0]), "size": p.get("size", [1, 1, 1])}
	# a structure's scale shown in meters (or percent) on its own axes
	var scaled: bool = t in ["model", "building"]
	var unit := unit_size(p) if scaled and _resizable(p) else Vector3.ZERO
	var meters: bool = not scaled or (size_in_meters and unit != Vector3.ZERO)
	if scaled:
		var sv: Array = vals["size"]
		vals["size"] = [float(sv[0]) * unit.x, float(sv[1]) * unit.y, float(sv[2]) * unit.z] if meters \
				else [float(sv[0]) * 100.0, float(sv[1]) * 100.0, float(sv[2]) * 100.0]
	_spin_sync = true
	for a in 3:
		var ss: SpinBox = _spins["size" + str(a)]
		ss.step = 0.01 if meters else 0.1
		ss.min_value = (0.01 if scaled else 0.05) if meters else _least(p) * 100.0
		ss.max_value = (4000.0 if scaled else 400.0) if meters else 1000.0
		ss.suffix = "" if meters else "%"
	for k in vals:
		for a in 3:
			_spins[k + str(a)].set_value_no_signal(vals[k][a])
	_spin_sync = false
	_size_shown = [_spins["size0"].value, _spins["size1"].value, _spins["size2"].value]
	_size_meters.visible = scaled
	for b: Button in _life_buttons:
		b.visible = LifeSize.of(p) > 0.0
	_size_meters.set_pressed_no_signal(size_in_meters)
	_rows["rot"].visible = t in ROTATES
	_rows["size"].visible = _resizable(p)
	_extend_button.visible = t == "model" or t in SLABS or _is_moat(p)
	_sync_corners()
	_rows["buttons2"].get_node("TrimWalls").visible = t == "ground" or (t == "model" and Models.is_flat(str(p.get("model", ""))))
	_rows["buttons2"].get_node("Drop").visible = not _settle_ids().is_empty() or not _blanket_rows.chosen(self).is_empty()
	var into := _ground_for(str(p.get("model", ""))) if t == "model" else ""
	_paving_row.visible = into != ""
	if into != "":
		(_paving_row.get_node("ToGround") as Button).text = "Turn into paving" if into == "paving" else "Turn into paintable ground"
	_size_title.text = ("Size (m)" if meters else "Size (% of normal)") if scaled else "Size (m)"
	if scaled and int(p.get("repeat", 1)) * int(p.get("repeat2", 1)) > 1:
		_size_title.text = "Size of each (m)" if meters else "Size of each (% of normal)"
	# (a building kind's Color row says what it tints, and only kinds that take a colour have one: building_looks.gd)
	var color_words := HollowBuildings.color_label(str(p.get("kind", "")), int(p.get("look", 0))) if t == "building" else "Color"
	var colored := PropLib.base_type(str(p.get("prop", p.get("kind", "")))) if t != "model" else (str(p["model"]) if PropLib.ChoirColors.has_model(p["model"]) else "")
	var choir: String = PropLib.ChoirColors.label(colored, int(p.get("look", 0)))   # (Dec 28; the medieval signs: Dec 29)
	color_words = choir if choir != "" else color_words
	_color_own.visible = choir != ""
	_color_own.disabled = not p.has("color")
	_color_label.text = color_words
	_rows["color"].visible = t in ["block", "cylinder", "light", "model", "ground", "portal", "effect"] or (t == "building" and color_words != "") or (t == "prop" and PropLib.colourable(str(p.get("prop", ""))) and not PropLib.FlowerColors.is_prop(str(p["prop"])))
	var styles: Array = Models.styles(p["model"]) if t == "model" else GroundBlock.styles(GroundBlock.kind_of(p))   # (a tile floor's stone)
	var painting := _is_painting(p)
	if painting:
		styles = [""]   # (its size, frame and picture: the chooser, paintings.gd)
	_style_row.visible = not styles.is_empty()
	# (Ted, Dec 6: a vehicle's list is only paints, so it says Color)
	var sid := str(p.get("model", ""))
	(_style_row.get_child(0) as Label).text = "Curbs" if t == "model" and sid.begins_with("city/road_") else ("Color" if t == "model" and sid.begins_with("city/") and not Models.is_rug(sid) 			and not Models.TownFronts.is_town(sid) and not sid.contains("lantern") else ("Stone" if GroundBlock.TILES.has(GroundBlock.kind_of(p)) else "Style"))
	var style_parts := _piece_parts(p) if not styles.is_empty() else []
	if t == "ground" and GroundBlock.FlowerColors.has(GroundBlock.kind_of(p)):   # (a flowerbed: Dec 27)
		(_style_row.get_child(0) as Label).text = "Flowers"
	_style_pick.visible = style_parts.is_empty()
	_style_btn.visible = not style_parts.is_empty()
	if painting:
		(_style_row.get_child(0) as Label).text = "Painting"
		var pc: Array = PropLib.Paintings.choices(p)
		_style_btn.text = "%s, %s" % [str(PropLib.Paintings.PICTURES[pc[2]][1]), str(PropLib.Paintings.FRAMES[pc[1]]).to_lower()]
		_style_btn.tooltip_text = "%s\n%s frame, %s\nClick to choose its size, frame and picture" % [PropLib.Paintings.PICTURES[pc[2]][1], PropLib.Paintings.FRAMES[pc[1]], str(PropLib.Paintings.SIZES[pc[0]][0]).to_lower()]
	elif not style_parts.is_empty():
		var si := clampi(int(p.get("style", 0)), 0, styles.size() - 1)
		_style_btn.text = str(styles[si])
		_style_btn.tooltip_text = "%s\nClick to choose the %s" % [styles[si], _parts_words(style_parts)]
	elif not styles.is_empty():
		if _styles_for != str(styles):
			_styles_for = str(styles)
			_style_pick.clear()
			for sn in styles:
				_style_pick.add_item(sn)
		_style_pick.select(clampi(int(p.get("style", 0)), 0, styles.size() - 1))
	_sync_style_box(style_parts)
	_fringe_check.visible = false
	if not styles.is_empty() and t == "model":
		_fringe_check.visible = Models.is_rug(p["model"])
		_fringe_check.set_pressed_no_signal(p.get("fringe", true) != false)
		_rows["color"].visible = p.has("color") or Models.TownFronts.is_town(p["model"]) or sid.begins_with("city/road_")   # (styles do this job better for rugs and cars; an older map's tint can still be changed)
	elif t == "model" and Models.is_car(p["model"]):   # (the burnt wreck: it takes no paint)
		_rows["color"].visible = p.has("color")
	var shop: bool = t == "model" and Models.TownFronts.is_shop(p["model"])
	var town: bool = t == "model" and Models.TownFronts.is_town(str(p.get("model", "")))
	_windows_row.visible = town
	var bkind: String = str(p.get("kind", "")) if t == "building" else ""
	_rows["fire"].visible = HollowBuildings.Firepit.has(bkind)
	if _rows["fire"].visible:
		_fire_pick.select(maxi(HollowBuildings.Firepit.FIRES.find(str(p.get("fire", ""))), 0))
	_rows["pool"].visible = bkind == "resort_pool"
	for off: String in _pool_checks:
		_pool_checks[off].set_pressed_no_signal(p.get(off, false) != true)
	for tub_key: String in _tub_picks:
		_rows[tub_key].visible = HollowBuildings.HotTub.has(bkind)
		_tub_picks[tub_key][0].select(maxi((_tub_picks[tub_key][1] as Array).find(str(p.get(tub_key, ""))), 0))
	_motion_row.visible = bkind in HollowBuildings.FOUNTAINS or bkind in HollowBuildings.RIDES or bkind == "darkhouse"
	if _motion_row.visible:
		var fk := bkind in HollowBuildings.FOUNTAINS
		_motion_check.text = "Flowing" if fk else "Turning"
		_motion_check.tooltip_text = "Water running, splashing and sound; untick to turn the fountain off" if fk \
				else "The ride turns (the same on every screen); untick and it stands still"
		_motion_check.set_pressed_no_signal(p.get("dry" if fk else "still", false) != true)
		if bkind == "darkhouse":   # (Ted, Dec 15: its beam spits flames instead of darkness)
			_motion_check.text = "Flames"
			_motion_check.tooltip_text = "The beam spits flames instead of darkness (it blinds angels either way)"
			_motion_check.set_pressed_no_signal(p.get("beam", "dark") == "flame")
			_gloom_check.set_pressed_no_signal(p.get("gloom", false) == true)
		_gloom_check.visible = bkind == "darkhouse"
	if town:
		_broken_check.set_pressed_no_signal(p.get("broken", false) == true)
		_lit_check.set_pressed_no_signal(p.get("lit", false) == true)
		_inside_pick.select(clampi(int(p.get("inside", 0)), 0, _inside_pick.item_count - 1))
	_inside_row.visible = town
	var VH = load("res://scripts/vehicles.gd")
	var plated: bool = t == "model" and VH.has_plate(str(p.get("model", "")))
	_plate_row.visible = plated
	if plated and not _plate_edit.has_focus():
		_plate_edit.text = str(p.get("plate", ""))
		_plate_edit.placeholder_text = str(VH.PLATES.get(str(p["model"]), ""))
	_shop_row.visible = shop
	if shop:
		var TF = Models.TownFronts
		_hours_pick.select(clampi(int(p.get("hours", TF.default_hours(p["model"]))), 0, _hours_pick.item_count - 1))
		_letters_pick.select(clampi(int(p.get("letters", 0)), 0, _letters_pick.item_count - 1))
		if not _sign_edit.has_focus():
			_sign_edit.text = str(p.get("sign", TF.default_sign(p["model"])))
	var cshop: bool = t == "building" and str(p.get("kind", "")) == "shop"
	_cshop_row.visible = cshop
	if cshop and not _cshop_edit.has_focus():
		_cshop_edit.text = str(p.get("sign", HollowBuildings.HouseShop.SIGN_DEFAULT))
	var lights: bool = t == "model" and str(p.get("model", "")).begins_with("city/trafficlight")
	_streets_row.visible = lights
	if lights:
		var parts := str(p.get("streets", "")).split("|")
		for k in 2:
			if not (_street_edits[k] as LineEdit).has_focus():
				(_street_edits[k] as LineEdit).text = parts[k] if parts.size() > k else ""
	if t in ["ice", "water"]:
		_size_title.text = "Size (m; %s)" % ("ice is always thin" if t == "ice" else "Depth is below")
	_look_label.text = "Kind" if t == "ground" else "Appearance"
	_rows["wear"].visible = _wears(p)
	_rough_row.visible = GroundBlock.takes_rough(GroundBlock.kind_of(p))
	_rough_check.set_pressed_no_signal(p.get("rough", false) == true)
	if _wears(p):
		_wear_pick.select(clampi(int(p.get("wear", 0)), 0, _wear_pick.item_count - 1))
	_fill_looks(t)
	# (no Appearance row where the look changes nothing: plants, hooks, the holy and hellish lights)
	_rows["look"].visible = t in ["model", "window", "bouncy", "bouncy_once", "bouncy_super", "ground", "building"] and _look_pick.item_count > 0
	_look_pick.visible = t != "ground"
	_kind_pick.visible = t == "ground"
	if t in ["model", "window", "bouncy", "bouncy_once", "bouncy_super", "ground", "building"] and _look_pick.item_count > 0:
		_look_pick.select(clampi(int(p.get("look", 0)), 0, _look_pick.item_count - 1))
		_kind_pick.select_id("grass" if GroundBlock.grow_of(p) >= 0 else str(GroundBlock.KINDS.keys()[clampi(int(p.get("look", 0)), 0, GroundBlock.KINDS.size() - 1)]))
		_car_lights.visible = t == "model" and Models.is_car(p["model"])   # (windows and pads have no car lights)
		_car_lights.set_pressed_no_signal(p.get("lights", false))
	_sync_shape_row(p)
	outline.sync(p)
	_blanket_rows.sync(p)
	_sticker_rows.sync(p)
	_flower_row.sync(p)
	_rows["light"].visible = t == "light"
	_rows["effect"].visible = t == "effect"
	if t == "effect":
		_fx_kind.select_id(str(p.get("kind", "sparkles")))
		_fx_scale.set_value_no_signal(float(p.get("scale", 1.0)))
		_fx_amount.set_value_no_signal(float(p.get("amount", 1.0)))
		# (a colour not chosen shows the effect's own; its × is lit only when there is one to take away)
		var fx_k := str(p.get("kind", "sparkles"))
		_fx_color1.color = Color(str(p["color"])) if p.has("color") else MapFx.own_color(fx_k, 0)
		_fx_color2.color = Color(str(p["color2"])) if p.has("color2") else MapFx.own_color(fx_k, 1)
		_fx_color3.color = Color(str(p["color3"])) if p.has("color3") else MapFx.own_color(fx_k, 2)
		for n in 3:
			(_fx_clear[n] as Button).disabled = not p.has(["color", "color2", "color3"][n])
		_fx_night.visible = MapFx.has_night_only(fx_k)
		_fx_night.set_pressed_no_signal(MapFx.night_only(p))
	if t == "effect":
		_rows["color"].visible = false   # (its colours are the effect's own row of three)
	_rows["portal"].visible = t == "portal"
	if t == "portal":
		_portal_channel.set_value_no_signal(int(p.get("channel", 1)))
		_portal_radius.set_value_no_signal(float(p.get("radius", 1.2)))
		_portal_way.select(clampi(int(p.get("way", 0)), 0, 2))
		_portal_note.text = portal_note(selected)
	_rows["spot"].visible = t == "light"
	_rows["flicker"].visible = t == "light"
	_rows["water_flow"].visible = t == "water"
	if t == "water":
		_spin_sync = true
		_water_flow.value = int(p.get("flow", 0))
		_spin_sync = false
		_water_flow_words.text = flow_words(int(p.get("flow", 0)))
		_show_slider(_water_depth, roundi(float(p.get("depth", 0.0)) / DEPTH_STEP))
		_water_wade.set_pressed_no_signal(p.get("wade", false) == true)
		_water_bed.set_pressed_no_signal(p.get("bare", false) != true)
		_water_bed.visible = p.has("depth")
	_rows["water_depth"].visible = t == "water"
	_rows["water_wade"].visible = t == "water"
	var grow := GroundBlock.grow_of(p)   # (an older messy or meadow piece shows about where it stands, and changes only once this is moved)
	_rows["grass_grow"].visible = grow >= 0
	if grow >= 0:
		_show_slider(_grow_slider, GroundBlock.GrassGrowth.stop_of(grow))
	_rows["dance_tempo"].visible = t == "building" and str(p.get("kind", "")) == "dance_floor"
	if _rows["dance_tempo"].visible:
		_show_slider(_tempo_slider, int(p.get("tempo", HollowBuildings.DanceFloor.TEMPO)))
	_rows["bright"].visible = LightDim.takes(p)
	if _rows["bright"].visible:
		_show_slider(_bright_slider, LightDim.step_of(p))
	var street := t == "model" and str(p.get("model", "")) in STREET_LIGHTS
	_rows["street_flicker"].visible = street
	if street:
		var flick := str(p["model"]) == "city/streetlight_flicker"
		_street_flicker_check.set_pressed_no_signal(flick)
		_spin_sync = true
		_street_flicker_speed.value = float(p.get("flicker", Models.FLICKER_SPEEDS))
		_spin_sync = false
		_street_flicker_speed.editable = flick
		_street_flicker_speed.modulate.a = 1.0 if flick else 0.4
	if t == "light":
		_light_tilt.set_value_no_signal(float(p.get("rot", [0.0, 0.0, 0.0])[0]))
		_light_always.set_pressed_no_signal(p.get("always", false))
		_light_flicker.set_value_no_signal(float(p.get("flicker", 0.0)))
		_light_range.set_value_no_signal(p["range"])
		_light_energy.set_value_no_signal(p["energy"])
		_light_spot.set_pressed_no_signal(p.get("spot", false))
		_light_angle.set_value_no_signal(p.get("angle", 35.0))
	if t in ["block", "cylinder", "light"] or p.has("color"):
		_color_pick.color = Color(p["color"])
	elif t == "model" and Models.is_rug(p["model"]):
		_color_pick.color = Color(0.75, 0.7, 0.65)   # (a rug still in its own colours)
	elif t == "effect":
		_color_pick.color = MapFx.own_color(str(p.get("kind", "sparkles")), 0)
	elif t == "prop" and PropLib.colourable(str(p["prop"])):
		_color_pick.color = PropLib.own_color(p["prop"])
	elif choir != "":
		_color_pick.color = PropLib.ChoirColors.own(colored, int(p.get("look", 0)))
	elif t in ["model", "ground", "building"]:
		_color_pick.color = Color.WHITE   # (white: as it comes)
	_rows["prop_size"].visible = t == "prop"
	if t == "prop":
		var least: float = PropLib.scale_min(str(p.get("prop", "")))
		_prop_size.set_block_signals(true)   # (a new least would push the last prop's number up, and that would count as typed)
		_prop_size.step = 5.0 if least >= PropLib.SCALE_MIN else 0.25
		_prop_size.min_value = least * 100.0
		_prop_size.value = float(p.get("scale", 1.0)) * 100.0
		_prop_size.set_block_signals(false)
		var pt := PropLib.scaled(PropLib.of_piece(p), float(p.get("scale", 1.0)), int(p.get("hp", 0)))
		var pd := PropLib.dims(pt)
		_prop_dims.text = "%.2f × %.2f × %.2f m (wide, tall, deep)" % [pd.x, pd.y, pd.z]
		_prop_hp.set_value_no_signal(int(PropLib.TYPES.get(pt, {}).get("hp", 100)))
		_prop_hp_lock.set_pressed_no_signal(int(p.get("hp", 0)) > 0)
	_size_reset.visible = t in ["model", "building"]
	var acts := t == "prop" and PropLib.PropAnims.can_animate(str(p.get("prop", "")))
	for m in members:
		acts = acts or (piece(m).get("type", "") == "prop" and PropLib.PropAnims.can_animate(str(piece(m).get("prop", ""))))
	_rows["animate"].visible = acts
	_rows["state"].visible = t == "prop" and PropLib.PropAnims.has_state(p.get("prop", ""))
	_rows["prop_flags"].visible = t == "prop"
	if t == "prop":
		_fixed_check.set_pressed_no_signal(typeof(p.get("fixed")) == TYPE_BOOL and p["fixed"])
		_no_possess_check.set_pressed_no_signal(typeof(p.get("no_possess")) == TYPE_BOOL and p["no_possess"])
		_no_copy_check.set_pressed_no_signal(typeof(p.get("no_copy")) == TYPE_BOOL and p["no_copy"])
	EditorLocks.show_row(_lock_row, _locked_check, _locked_count(), members.size() + 1)
	var locked_now := _locked_sel(true)
	for c in _lock_covers:
		c.show_lock(locked_now)
	if _rows["state"].visible:
		_state_button.text = PropLib.PropAnims.state_name(p["prop"], int(p.get("state", 0))).capitalize() + " (click to change)"


# ---- trying things out: Animate, Stop, and sizes ----

# A prop's size as a number (it grows evenly, 1 = as it was made); every other selected prop gets the same.
func set_prop_size(k: float) -> void:
	if selected < 0 or piece(selected).get("type", "") != "prop" or _locked_sel():
		return
	for i in [selected] + members.duplicate():
		if piece(i).get("type", "") == "prop":
			set_value(i, "scale", PropLib.snap_scale(k, str(piece(i).get("prop", ""))), "prop-size")
	_sync_inspector()


# A health set by hand for the selected props (0: back to following the size).
func set_prop_hp(hp: int) -> void:
	if selected < 0 or piece(selected).get("type", "") != "prop":
		return
	for i in [selected] + members.duplicate():
		if piece(i).get("type", "") == "prop":
			if hp > 0:
				set_value(i, "hp", hp, "prop-hp")
			else:
				_begin_change("prop-hp")
				var q := piece(i)
				q.erase("hp")
				map["pieces"][i] = _cleaned_piece(q)
				_refresh_piece(i)
				_after_change()
	_sync_inspector()


# Back to the size it was made.
func reset_size() -> void:
	if selected < 0 or _locked_sel():
		return
	for i in [selected] + members.duplicate():
		match str(piece(i).get("type", "")):
			"prop": set_value(i, "scale", 1.0, "size-reset")
			"model", "building":
				if _resizable(piece(i)):
					set_value(i, "size", Vector3.ONE, "size-reset")
	_sync_inspector()
	_say("Back to its original size.", 2.0)


# The giant things at the size a real one has (life_size.gd).
func life_size() -> void:
	if selected < 0 or _locked_sel():
		return
	for i in [selected] + members.duplicate():
		var k := LifeSize.of(piece(i))
		if k > 0.0:
			set_value(i, "scale" if piece(i)["type"] == "prop" else "size", PropLib.snap_scale(k, piece(i)["prop"]) if piece(i)["type"] == "prop" else Vector3.ONE * k, "life-size")
	_sync_inspector()
	_say("As big as a real one.", 2.0)


# The smallest scale a structure may have.
func _least(p: Dictionary) -> float:
	return LifeSize.least_kind(str(p.get("kind", ""))) if p.get("type", "") == "building" else 0.1


func animate_selected() -> void:
	var did := false
	for i in [selected] + members.duplicate():
		did = animate(i) or did
	if not did:
		_say("That doesn't do anything: the props marked %s in the list do." % _switch_mark(), 2.5)


# What E does, on the placed prop `i` (only here: nothing is saved or sent). An explosive goes off and a rocket
# flies and bursts; each is back where it stood a moment later.
func animate(i: int) -> bool:
	var p := piece(i)
	if p.get("type", "") != "prop" or i >= nodes.size() or not is_instance_valid(nodes[i]):
		return false
	var pt := PropLib.scaled(PropLib.of_piece(p), float(p.get("scale", 1.0)))
	if not PropLib.PropAnims.can_animate(pt):
		return false
	var n: Node3D = nodes[i]
	if n.has_meta("going_off"):
		return true
	var vis: Node3D = (n.get_child(0) as Node).get_child(0)
	var start := 0 if PropLib.PropAnims.kind(pt) == "band" else int(p.get("state", 0))
	var times := int(n.get_meta("animated", start)) + 1
	n.set_meta("animated", times)
	PropLib.PropAnims.press(vis, pt, times)
	var boom := PropLib.PropAnims.is_explosive(pt)
	var fly := PropLib.PropAnims.is_rocket(pt)
	if not boom and not fly:
		return true
	n.set_meta("going_off", true)
	var t := n.create_tween()
	if boom:
		t.tween_interval(PropLib.PropAnims.FUSE_TIME)
	else:
		# (as a player flies it: thrust, then coasting up to a stop)
		var burn := PropLib.PropAnims.ROCKET_BURN
		var speed := PropLib.PropAnims.ROCKET_SPEED
		var whole := PropLib.PropAnims.ROCKET_TIME
		t.tween_method(func(s: float):
			var up := speed * minf(s, burn)
			if s > burn:
				up += speed * (s - burn) * (1.0 - 0.5 * (s - burn) / maxf(whole - burn, 0.01))
			vis.position.y = up, 0.0, whole, whole)
	t.tween_callback(func():
		var at: Vector3 = vis.global_position
		vis.visible = false
		if boom:
			main.kaboom_fx(at)
		else:
			main.firework_fx(at, pt))
	t.tween_interval(1.6)
	t.tween_callback(func():
		var k := nodes.find(n)
		if k >= 0:
			_refresh_piece.call_deferred(k))
	return true


# Everything set going, back as it was and silent.
func stop_animating() -> void:
	PropLib.PropAnims.BandPlayer.stop_all()
	for k in nodes.size():
		if is_instance_valid(nodes[k]) and (nodes[k] as Node).has_meta("animated"):
			_refresh_piece(k)


func _resizable(p: Dictionary) -> bool:
	if p.is_empty():
		return false
	return p["type"] in RESIZES or (p["type"] == "building" and HollowBuildings.scalable(str(p.get("kind", ""))))


func _on_spin(key: String) -> void:
	if selected < 0 or _spin_sync:
		return
	var v := Vector3(_spins[key + "0"].value, _spins[key + "1"].value, _spins[key + "2"].value)
	var p := piece(selected)
	if key == "size" and _size_shown.size() == 3 and p["type"] in ["model", "building"]:
		# A structure's size is a scale: the boxes show it in meters or percent. Only the axis that was changed is
		# worked back (the others keep their exact scale, not the rounded number in their box).
		var s0 := MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
		var unit := unit_size(p)
		var out := [s0.x, s0.y, s0.z]
		for a in 3:
			if absf(v[a] - float(_size_shown[a])) > 0.00001:
				var k: float = v[a] / unit[a] if size_in_meters and unit[a] > 0.0 else v[a] / 100.0
				out[a] = MapData.r5(clampf(k, _least(p), 10.0))   # (as the map keeps it: MapData._scale_arr)
		set_value(selected, "size", out)
		return
	set_value(selected, key, v)


# The structure's size in meters at scale 1, on its own axes (so turned pieces read true): a model's from the
# catalog, a walk-in kind's (gates, trees, signs, curbs, plants) as it was built. Zero where there is none.
func unit_size(p: Dictionary) -> Vector3:
	match str(p.get("type", "")):
		"model":
			return Models.size(str(p.get("model", "")))
		"building":
			var ukey := "%s|%d" % [p.get("kind", ""), int(p.get("look", 0))]
			if not _unit_sizes.has(ukey):
				var hb := HollowBuildings.make(p["kind"], int(p.get("look", 0)), p.get("sign"))
				_unit_sizes[ukey] = _box_in(hb).size
				hb.free()
			return _unit_sizes[ukey]
	return Vector3.ZERO


# Its size in words, in the inspector's units ("2.40 × 0.30 × 6.00 m" or "120 × 100 × 100%").
func size_words(p: Dictionary) -> String:
	var s := MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
	if not p.get("type", "") in ["model", "building"]:
		return "%.2f × %.2f × %.2f m" % [s.x, s.y, s.z]
	var unit := unit_size(p)
	if size_in_meters and unit != Vector3.ZERO:
		return "%.2f × %.2f × %.2f m" % [s.x * unit.x, s.y * unit.y, s.z * unit.z]
	return "%s × %s × %s%%" % [_pct(s.x), _pct(s.y), _pct(s.z)]


func _pct(k: float) -> String:
	return str(snappedf(k * 100.0, 0.1)).trim_suffix(".0")


# The inspector's size boxes in meters or percent (remembered: an editor preference).
func set_size_in_meters(on: bool) -> void:
	size_in_meters = on
	_set_pref("size_in_meters", on)
	if _size_meters != null:
		_size_meters.set_pressed_no_signal(on)
	_sync_inspector()


func _pref(key: String, default):
	if main != null and "_settings" in main and main._settings is ConfigFile:
		return (main._settings as ConfigFile).get_value("editor", key, default)
	return default


func _set_pref(key: String, value) -> void:
	if main != null and "_settings" in main and main._settings is ConfigFile:
		(main._settings as ConfigFile).set_value("editor", key, value)
		if main.get("_settings_loaded") == true:
			main.SafeFile.save_config(main._settings, main.SETTINGS_PATH)


# A message over the shortcut box ("" clears it); the keys themselves are always listed under it.
func _say(text: String, seconds: float) -> void:
	if status == null:
		return
	_show_status(text)
	_status_time = seconds


func _show_status(text: String) -> void:
	status.text = text
	status.visible = text != ""


# Every shortcut listed in the box right now, as one line (for anything that wants it as text).
func _help_text() -> String:
	return "   ".join(PackedStringArray(shortcuts().map(func(s): return "%s: %s" % [s[0], s[1]])))


# ---- the shortcut box (Ted, Dec 10: the directions were tiny and hard to read; "their own little shortcuts box
# that constantly updates depending on what's selected... it only ever shows what you can do, given what is
# currently selected", laid out neatly across his very wide monitor) ----
const KEYS_FONT := 19
const KEYS_GAP := 30.0        # the least room between two columns
const KEY_COLOR := Color(1.0, 0.82, 0.38)
const KEY_WHAT_COLOR := Color(0.95, 0.96, 0.98)
var _keys_box: PanelContainer
var _keys_grid: GridContainer
var _keys_sig := ""
var _place_rotates := {}      # palette kind -> whether it can be turned (Shift + wheel) as it's placed


# [key, what it does] for everything you can do at this moment, and nothing you can't.
func shortcuts() -> Array:
	var view := [["Hold right mouse", "adjust view"], ["Space", "up"], ["Ctrl", "down (holding right mouse)"],
			["Shift", "fast movement"]]
	var saving := [["Ctrl-S", "save a copy" if online and not hosting else "save"]] if may_keep() else []
	var file := [["Ctrl-Z", "undo"], ["Ctrl-Y", "redo"]] + saving
	if online and not can_edit:
		return view + saving
	if drag != "":
		var out := []
		if _grabbing:
			out = [["Let go", "drop it"]]
		if drag in ["move", "rotate", "scale"]:
			out += [["X / Y / Z", "one axis only"], ["L", "its own axes / the map's"]]
		if run.on:
			out += run.hints()
		out.append(["Shift or Alt", "no snapping"])
		if not _grabbing:
			out.append(["Click or Enter", "done"])
		out.append(["Esc or right-click", "cancel"])
		return out
	var sculpt := []
	if _sculpt_mode != "":
		sculpt = [["Hold left mouse", {"raise": "raise the land", "lower": "dig the land", "smooth": "smooth the land",
				"flatten": "flatten the land"}.get(_sculpt_mode, "shape the land")], ["Alt-wheel", "brush size"]]
	if placing == COPY:
		return view + [["Click or Enter", "put the copy down"], ["Shift-click", "put down another"],
				["Arrows", "nudge it (Alt: 1 cm)"], ["Page Up / Down", "raise / lower it"], ["Shift-wheel", "turn it"],
				["Esc", "cancel"]] + file
	if placing != "":
		if not _place_rotates.has(placing):
			_place_rotates[placing] = _new_piece(placing, Vector3.ZERO)["type"] in ROTATES
		var put := [["Click", "place it"], ["Shift-click", "place several"], ["Page Up / Down", "place it higher, even in the air (Alt: 10 cm)"]]
		if _place_rotates[placing]:
			put.append(["Shift-wheel", "turn it"])
		return view + put + [["Esc", "cancel"]] + file
	if selected < 0:
		# (Ted's own list for this, word for word but for Alt: Alt + click takes one piece of a group on its own)
		return view + sculpt + [["Ctrl-D", "duplicate"], ["Ctrl-C", "copy"], ["Ctrl-V", "paste"], ["Ctrl/Shift-click", "select multiple"], ["Ctrl-G", "group"],
				["Alt-click", "one piece of a group"]] + file
	var p := piece(selected)
	var t: String = p["type"]
	var out := view.duplicate()
	var locked := _locked_sel(true)   # (locked: nothing moves it, so the box says how to unlock it instead: Ted, Dec 15)
	if locked:
		out += sculpt + [["K", "unlock"]]
	elif sculpt.is_empty() and _can_paint():
		out += [["Drag on the ground", "paint squares" if _paint_mode == "paint" else "erase squares"], ["Alt-wheel", "brush size"], ["G", "move"]]
	elif sculpt.is_empty():
		out += [["Drag it", "move"], ["G", "move"]]
	else:
		out += sculpt + [["G", "move"]]
	if t in ROTATES and not locked:
		out.append(["R", "rotate"])
	if (_resizable(p) or t == "prop") and not locked:
		out.append(["T", "resize"])
	if (t == "model" or t in SLABS or _is_moat(p)) and not locked:
		out.append(["V or drag a tab", "extend"])
		if EditorRun.fits(p):
			out.append(["C", "corners: %s" % EditorRun.NAMES[run.style].to_lower()])
	elif EditorRun.is_curb(p) and not locked:
		out.append(["C", "give it corners: mitered or curved"])
	if t in ROTATES and not locked:
		out.append(["Shift-wheel", "turn"])
	if sculpt.is_empty() and not _can_paint() and not locked and (t in ["model", "block", "cylinder", "ice", "water", "sidewalk", "window", "ground", "portal", "effect", "prop"]
			or (t == "building" and HollowBuildings.scalable(str(p.get("kind", ""))))):
		out.append(["Alt-wheel", "size"])
	if _rows.has("look") and (_rows["look"].visible or _rows["wear"].visible):
		out.append(["Ctrl-wheel", "appearance"])
	if locked:
		out += [["F", "fly to it"], ["Ctrl-D", "duplicate"], ["Ctrl-C / V", "copy / paste"], ["Ctrl/Shift-click", "select multiple"]]
	else:
		out += [["Arrows", "nudge (Alt: 1 cm)"], ["Shift-arrow", "slide up to the next piece"], ["Page Up / Down", "raise / lower"],
				["F", "fly to it"], ["Ctrl-D", "duplicate"], ["Ctrl-C / V", "copy / paste"], ["Del", "remove"], ["K", "lock in place"], ["Ctrl/Shift-click", "select multiple"]]
	var grouped := false
	for k in [selected] + members:
		grouped = grouped or piece(k).has("group")
	if not members.is_empty():
		out.append(["Ctrl-G", "group"])
	if grouped:
		out += [["Ctrl-Shift-G", "ungroup"], ["Alt-click", "one piece of a group"]]
	out += PowerLinks.editor_keys(self)   # (powerables)
	return out + [["Esc", "deselect"]] + file


func _build_keys_box() -> void:
	_keys_box = PanelContainer.new()
	_keys_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_keys_box.offset_left = 8
	_keys_box.offset_right = -8
	_keys_box.offset_top = -6
	_keys_box.offset_bottom = -6
	_keys_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_keys_box.mouse_filter = Control.MOUSE_FILTER_IGNORE   # (clicks and the wheel go on through to the world)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.08, 0.9)
	sb.border_color = Color(1.0, 0.82, 0.38, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_keys_box.add_theme_stylebox_override("panel", sb)
	ui.add_child(_keys_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 6)
	_keys_box.add_child(col)
	status = Label.new()   # (what's going on: "Placed a barrel.", "Moving the wall"...)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", KEYS_FONT)
	status.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
	status.visible = false
	col.add_child(status)
	_keys_grid = GridContainer.new()
	_keys_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keys_grid.add_theme_constant_override("v_separation", 4)
	col.add_child(_keys_grid)


# Lays the shortcuts out in even columns across the box (as many as fit, the same number on every row), spread
# to its width, and only when they or the width change.
func _update_keys_box() -> void:
	if _keys_box == null or not ui.visible:
		return
	var items := shortcuts()
	var width := _keys_box.size.x - 32.0
	if width < 200.0:
		width = get_viewport().get_visible_rect().size.x - 48.0
	var sig := str(items) + str(roundi(width))
	if sig == _keys_sig:
		return
	_keys_sig = sig
	for c in _keys_grid.get_children():
		_keys_grid.remove_child(c)
		c.queue_free()
	var widths := []
	for it in items:
		var cell := HBoxContainer.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_theme_constant_override("separation", 7)
		var k := Label.new()
		k.text = str(it[0]) + ":"
		k.add_theme_font_size_override("font_size", KEYS_FONT)
		k.add_theme_color_override("font_color", KEY_COLOR)
		cell.add_child(k)
		var w := Label.new()
		w.text = str(it[1])
		w.add_theme_font_size_override("font_size", KEYS_FONT)
		w.add_theme_color_override("font_color", KEY_WHAT_COLOR)
		cell.add_child(w)
		_keys_grid.add_child(cell)
		widths.append(k.get_combined_minimum_size().x + 7.0 + w.get_combined_minimum_size().x)
	var n := items.size()
	var cols := maxi(n, 1)
	while cols > 1 and _cols_width(widths, cols) + KEYS_GAP * (cols - 1) > width:
		cols -= 1
	var even := ceili(n / float(ceili(n / float(cols))))   # (10 in two rows of 5, not 9 and 1)
	if _cols_width(widths, even) + KEYS_GAP * (even - 1) <= width:
		cols = even
	_keys_grid.columns = maxi(cols, 1)
	var gap := KEYS_GAP if cols < 2 else clampf((width - _cols_width(widths, cols)) / (cols - 1), KEYS_GAP, 110.0)
	_keys_grid.add_theme_constant_override("h_separation", int(gap))


func _cols_width(widths: Array, cols: int) -> float:
	var sum := 0.0
	for c in cols:
		var widest := 0.0
		for i in range(c, widths.size(), cols):
			widest = maxf(widest, widths[i])
		sum += widest
	return sum


# ---- flying speed (Ted, Dec 10: "shift + mousewheel... while you are already in motion" for a quicker or slower
# speed, beyond the old limits; kept when you stop and go again, and when you come back to the map). Up and down
# stay at FLY_SPEED. Kept per map name in the editor prefs. ----
const FLY_SPEED_MIN := 1.5
const FLY_SPEED_MAX := 60.0    # (x 3 with Shift: 180 m/s; the old speeds were 12 and 36)
const FLY_SPEED_STEP := 1.2    # per notch of the wheel
var fly_speed := FLY_SPEED
var _speed_save_at := 0        # (msec: save the speed then; 0 = nothing waiting)
var _speed_key := ""           # the map the speed belongs to


func _moving() -> bool:
	if _typing() or drag != "":
		return false
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE]:
		if Input.is_physical_key_pressed(k):
			return true
	return flying and Input.is_physical_key_pressed(KEY_CTRL)


func change_fly_speed(dir: int) -> void:
	fly_speed = clampf(fly_speed * (FLY_SPEED_STEP if dir > 0 else 1.0 / FLY_SPEED_STEP), FLY_SPEED_MIN, FLY_SPEED_MAX)
	_say("Flying speed: %s m/s (%s with Shift)" % [_speed_words(fly_speed), _speed_words(fly_speed * 3.0)], 2.0)
	_speed_save_at = Time.get_ticks_msec() + 800


func _speed_words(v: float) -> String:
	return str(snappedf(v, 0.1)) if v < 10.0 else str(roundi(v))


func _save_fly_speed() -> void:
	_speed_save_at = 0
	if _speed_key == "":
		return
	var speeds = _pref("fly_speeds", {})
	if not speeds is Dictionary:
		speeds = {}
	speeds[_speed_key] = snappedf(fly_speed, 0.01)
	_set_pref("fly_speeds", speeds)


func _load_fly_speed() -> void:
	if _speed_save_at > 0:
		_save_fly_speed()   # (the last map's, before we change maps)
	_speed_key = str(map.get("name", "")).strip_edges().to_lower()
	var speeds = _pref("fly_speeds", {})
	fly_speed = FLY_SPEED
	if speeds is Dictionary and speeds.has(_speed_key):
		fly_speed = clampf(float(speeds[_speed_key]), FLY_SPEED_MIN, FLY_SPEED_MAX)


# ---- Ctrl + D: a see-through copy of what's selected follows the mouse, like a piece from the palette, until
# it's clicked down (Ted, Dec 10: "a ghost copy of whatever you had selected, that you can then move around, with
# mouse or keyboard, to where you want it"). Arrows and Page Up / Down
# move it on from the mouse, Shift + wheel turns it, Shift + click puts down another, Esc lets it go. Nothing is
# added to the map (or sent to anyone building with you) until it's put down.
# Ctrl + C keeps the selection aside without picking anything up; Ctrl + V carries a copy of what was kept, any time
# later, as often as you like, in this map or the next one opened (Ted, Dec 21). ----
const COPY := "copy"           # `placing` while a copy is being carried
var _clip: Array = []          # copies of the pieces (no ids), as they were
var _clip_at := Vector3.ZERO   # where the main one stood
var _clip_lift := 0.0          # how high the main one's position sits over what it stands on
var _clip_nudge := Vector3.ZERO
var _clip_yaw := 0.0          # degrees the copy is turned round its main piece (Shift + wheel)


var _kept := {}               # what Ctrl + C kept: {"clip", "at", "lift", "name", "of" (whose map it is from: _map_of)}; {} = nothing yet


func copy_selected() -> void:
	if selected < 0:
		_say("Select something first (click it), then Ctrl-D to duplicate it.", 3.0)
		return
	if not _may_edit():
		return
	_end_drag(true)
	var got := _gather()
	if got.is_empty():
		_say("A map has just one of those.", 3.0)
		return
	_carry(got)
	_say(("Copied %s: click where it goes." % got["name"]) if _clip.size() == 1 \
			else "Copied %d pieces: click where they go." % _clip.size(), 4.0)


func clip_copy() -> void:
	if selected < 0:
		_say("Select something first (click it), then Ctrl-C to copy it and Ctrl-V to paste it.", 3.0)
		return
	_end_drag(true)
	var got := _gather()
	if got.is_empty():
		_say("A map has just one of those.", 3.0)
		return
	_kept = got
	_kept["of"] = _map_of
	_say("Copied %s. Ctrl-V pastes it, here%s." % [got["name"] if got["clip"].size() == 1 else "%d pieces" % got["clip"].size(), " or in another map" if may_keep() else ""], 4.0)


func clip_paste() -> void:
	if _kept.is_empty():
		_say("Nothing copied yet: select something and press Ctrl-C first.", 3.0)
		return
	if not _kept["of"] in [0, _map_of]:
		_say("What you copied belongs to a host's map, and stays there.", 5.0)
		return
	if not _may_edit():
		return
	_end_drag(true)
	_carry(_kept)
	_say("Pasting %s: click where it goes." % _kept["name"] if _clip.size() == 1 \
			else "Pasting %d pieces: click where they go." % _clip.size(), 4.0)


# The selected pieces as they are, without what belongs to this map or to a lock. {} if there is nothing to copy.
func _gather() -> Dictionary:
	var clip := []
	for k in [selected] + members:
		var q: Dictionary = piece(k).duplicate(true)
		if q["type"] in ONLY_ONE:
			continue
		q.erase("id")
		q.erase("locked")   # (a copy starts unlocked)
		clip.append(q)
	if clip.is_empty():
		return {}
	return {"clip": clip, "at": MapData.vec(piece(selected)["pos"]), "lift": _rest_height(piece(selected)), "name": piece_name(piece(selected))}


func _carry(got: Dictionary) -> void:
	_clip = got["clip"].duplicate(true)
	_clip_at = got["at"]
	_clip_lift = got["lift"]
	_clip_nudge = Vector3.ZERO
	_clip_yaw = 0.0
	_clear_preview()
	placing = COPY


# Where the copy's main piece would go for the mouse at `at` (and the keyboard's nudges).
func _copy_target(at = null) -> Vector3:
	var m: Vector2 = at if at is Vector2 else _mouse()
	return _place_point(m) + Vector3(0.0, _clip_lift, 0.0) + _clip_nudge


# The carried copy, put down with its main piece at `target` (turned by _clip_yaw round it). Keeps carrying it
# when `again` (Shift + click). Returns the new main piece's index.
func _put_copy(target: Vector3, again := false) -> int:
	if _clip.is_empty() or not _may_edit():
		placing = ""
		return -1
	if not _cloud_room(_clip) or not _piece_room(_clip.size(), _clip):
		return -1
	_begin_change()
	var turn := Basis(Vector3.UP, deg_to_rad(_clip_yaw))
	var new_groups := {}
	var added := []
	for q0: Dictionary in _clip:
		var q: Dictionary = q0.duplicate(true)
		var np: Vector3 = target + turn * (MapData.vec(q["pos"]) - _clip_at)
		q["pos"] = [snappedf(np.x, 0.001), snappedf(np.y, 0.001), snappedf(np.z, 0.001)]
		if _clip_yaw != 0.0 and q["type"] in ROTATES:
			var e := (turn * Basis.from_euler(MapData.rot_rad(q))).get_euler()
			q["rot"] = [snappedf(rad_to_deg(e.x), 0.01), snappedf(rad_to_deg(e.y), 0.01), snappedf(rad_to_deg(e.z), 0.01)]
		q["id"] = _new_id()
		if q.has("group"):   # (a copied group is a new group of its own)
			if not new_groups.has(q["group"]):
				new_groups[q["group"]] = "g" + _rand_tag()
			q["group"] = new_groups[q["group"]]
		map["pieces"].append(_cleaned_piece(q))
		var k: int = map["pieces"].size() - 1
		nodes.append(_make_node(piece(k), k))
		added.append(k)
	PowerLinks.after_copy(map, added)   # (a linked set copied whole gets a link of its own)
	var i: int = added.pop_front()
	select(i, true)
	members = added
	_sync_inspector()
	_after_change()
	if not again:
		placing = ""
		_clip.clear()
		_clear_preview()
	_say("Put the copy down.%s" % ("" if again else " (Shift + click puts down another.)"), 3.0)
	return i


# The see-through copy: one holder, each piece in it where it stands from the main one.
func _make_copy_preview() -> Node3D:
	var holder := Node3D.new()
	root.add_child(holder)
	for q: Dictionary in _clip:
		var n := _make_node(q, -1)
		_boxes.erase(-1)
		n.reparent(holder, false)
		n.position = MapData.vec(q["pos"]) - _clip_at
		_ghostify(n)
	return holder


# ---- choosing a style by its parts (Ted, Dec 10, the lantern posts: "a huge pain in the ass to select the one
# you want... open a window where you put a check-mark next to the option you want for each component"). A style
# made of parts is every combination in order (the last part changing fastest), so a style's number is the parts'
# choices read as a mixed-radix number: a post's is post * 16 + frame * 4 + colours (refined_graveyard.gd POSTS,
# lanterns.gd FRAMES / COLOURS). ----
var _style_btn: Button
var _style_box: PanelContainer
var _style_box_title: Label
var _style_cols: HBoxContainer
var _style_box_for := ""       # what the chooser's ticks were made for (the parts' names)
var _style_checks := []        # per part: its CheckBoxes


# [[part's name, [its options]], ...] for a model whose styles are made of parts, or [] (one plain list).
# `count`: how many styles the model has; the parts must make exactly that many, or it's a plain list after all.
func _style_parts(id: String, count: int) -> Array:
	if id == "medieval/tent" and count > 0:
		return load("res://scripts/finish_tent.gd").parts_of()   # (its colors and its condition: Dec 23)
	if id.begins_with("yard/") and count > 0:
		return load("res://scripts/privacy_gate.gd").parts_of()   # (the fence's styles and woods)
	if not id.begins_with("halloween/"):
		return []   # (only the lanterns and lantern posts so far)
	var L = load("res://scripts/lanterns.gd")
	var colours := []
	for c in L.COLOURS:
		var nm := str(c[0])
		colours.append(nm.substr(0, 1).to_upper() + nm.substr(1))   # ("Black, clear glass")
	var lantern := [["Lantern", L.FRAMES.duplicate()], ["Metal and glass", colours]]
	var parts := []
	if id.begins_with("halloween/post_lantern"):
		var posts := []
		for pk in load("res://scripts/refined_graveyard.gd").POSTS:
			posts.append(str(pk[0]))
		parts = [["Post", posts]] + lantern
	elif id in L.STYLED:
		parts = lantern
	var n := 1
	for part in parts:
		n *= (part[1] as Array).size()
	return parts if not parts.is_empty() and n == count else []


# The chooser's parts for any piece: a model's style made of parts, or a painting's size, frame and picture.
func _piece_parts(p: Dictionary) -> Array:
	if _is_painting(p):
		return PropLib.Paintings.parts()
	if GroundBlock.kind_of(p) == GroundBlock.PrivacyFence.KIND:   # (its style and its wood)
		return GroundBlock.PrivacyFence.parts_of()
	if p.get("type") != "model":
		return []
	return _style_parts(str(p.get("model", "")), Models.styles(str(p.get("model", ""))).size())


func _is_painting(p: Dictionary) -> bool:
	return p.get("type") == "prop" and str(p.get("prop", "")) == PropLib.Paintings.PROP


func _parts_words(parts: Array) -> String:
	var names := parts.map(func(part): return str(part[0]).to_lower())
	return ", ".join(PackedStringArray(names.slice(0, names.size() - 1))) + " and " + str(names[-1]) if names.size() > 1 else str(names[0])


# Each part's choice in a style number (and back).
func _style_choices(style: int, parts: Array) -> Array:
	var out := []
	for k in range(parts.size() - 1, -1, -1):
		var n: int = (parts[k][1] as Array).size()
		out.push_front(posmod(style, n))
		style /= n
	return out


func _style_number(choices: Array, parts: Array) -> int:
	var s := 0
	for k in parts.size():
		s = s * (parts[k][1] as Array).size() + int(choices[k])
	return s


func _build_style_box() -> void:
	_style_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.11, 0.97)
	sb.border_color = Color(1.0, 0.82, 0.38, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(14)
	_style_box.add_theme_stylebox_override("panel", sb)
	_style_box.visible = false
	ui.add_child(_style_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_style_box.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_style_box_title = Label.new()
	_style_box_title.add_theme_font_size_override("font_size", 18)
	_style_box_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_style_box_title)
	_small_button(head, "×", func(): _style_box.visible = false).tooltip_text = "Close (Esc)"
	_style_cols = HBoxContainer.new()
	_style_cols.add_theme_constant_override("separation", 28)
	col.add_child(_style_cols)
	var done := _small_button(col, "Done", func(): _style_box.visible = false)
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	done.custom_minimum_size.x = 90


func _open_style_box() -> void:
	if selected < 0:
		return
	var p := piece(selected)
	var parts := _piece_parts(p)
	if parts.is_empty():
		return
	_style_box.visible = true
	_sync_style_box(parts)
	_place_style_box()


# The chooser sits beside the right panel, level with the Style row (every frame while it's up: the panel
# changes width as the selection changes).
func _place_style_box() -> void:
	_style_box.reset_size()
	var sz := _style_box.get_combined_minimum_size()
	var screen := get_viewport().get_visible_rect().size
	var y := clampf(_style_row.global_position.y - 12.0, 70.0, maxf(70.0, screen.y - sz.y - _keys_box.size.y - 20.0))
	var at := Vector2(maxf(8.0, _right_panel.global_position.x - sz.x - 10.0), y)
	if _style_box.position.distance_to(at) > 0.5:
		_style_box.position = at


# Ticks the chooser to the selected piece's style (making its columns when the parts change); shuts it when the
# selected piece has no such style.
func _sync_style_box(parts: Array) -> void:
	if _style_box == null or not _style_box.visible:
		return
	if parts.is_empty() or selected < 0:
		_style_box.visible = false
		return
	var sig := str(parts)
	if sig != _style_box_for:
		_style_box_for = sig
		for c in _style_cols.get_children():
			_style_cols.remove_child(c)
			c.queue_free()
		_style_checks.clear()
		for k in parts.size():
			var pc := VBoxContainer.new()
			var h := Label.new()
			h.text = str(parts[k][0])
			h.add_theme_color_override("font_color", KEY_COLOR)
			h.add_theme_font_size_override("font_size", 17)
			pc.add_child(h)
			var checks := []
			if str(parts[k][0]) == "Picture" and selected >= 0 and _is_painting(piece(selected)):
				# (a painting's pictures: a grid of the pictures themselves, the name on hovering)
				var grid := GridContainer.new()
				grid.columns = 6
				grid.add_theme_constant_override("h_separation", 4)
				grid.add_theme_constant_override("v_separation", 4)
				pc.add_child(grid)
				for o in (parts[k][1] as Array).size():
					var tb := Button.new()
					tb.toggle_mode = true
					tb.focus_mode = Control.FOCUS_NONE
					tb.icon = PropLib.Paintings.picture_texture(o)
					tb.expand_icon = true
					tb.custom_minimum_size = Vector2(62, 62)
					tb.tooltip_text = str(parts[k][1][o])
					var on := StyleBoxFlat.new()
					on.bg_color = Color(1.0, 0.82, 0.38)
					on.set_content_margin_all(4)
					tb.add_theme_stylebox_override("pressed", on)
					tb.add_theme_stylebox_override("hover_pressed", on)
					var part_p := k
					var opt_p := o
					tb.toggled.connect(func(_on): _style_ticked(part_p, opt_p))
					grid.add_child(tb)
					checks.append(tb)
				_style_cols.add_child(pc)
				_style_checks.append(checks)
				continue
			for o in (parts[k][1] as Array).size():
				var cb := CheckBox.new()
				cb.text = str(parts[k][1][o])
				cb.focus_mode = Control.FOCUS_NONE
				cb.add_theme_color_override("font_color", Color(0.74, 0.75, 0.78))
				cb.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
				cb.add_theme_color_override("font_hover_pressed_color", Color(1, 1, 1))
				var part_i := k
				var opt_i := o
				cb.toggled.connect(func(_on): _style_ticked(part_i, opt_i))
				pc.add_child(cb)
				checks.append(cb)
			_style_cols.add_child(pc)
			_style_checks.append(checks)
	var p := piece(selected)
	_style_box_title.text = "%s: tick one of each" % piece_name(p)
	var choices: Array = PropLib.Paintings.choices(p) if _is_painting(p) else _style_choices(int(p.get("style", 0)), parts)
	for k in _style_checks.size():
		for o in (_style_checks[k] as Array).size():
			(_style_checks[k][o] as BaseButton).set_pressed_no_signal(o == int(choices[k]))


# A box ticked (or its tick clicked off: a part always has one): that part's option, the others as they are.
func _style_ticked(part_i: int, opt_i: int) -> void:
	if selected < 0:
		return
	var p := piece(selected)
	var parts := _piece_parts(p)
	if parts.is_empty() or part_i >= parts.size():
		return
	if _is_painting(p):   # (each part its own key: canvas, frame, picture)
		if int(PropLib.Paintings.choices(p)[part_i]) == opt_i:
			_sync_style_box(parts)
			return
		set_value(selected, PropLib.Paintings.KEYS[part_i], opt_i, "painting-%s" % PropLib.Paintings.KEYS[part_i])
		_painting_last[PropLib.Paintings.KEYS[part_i]] = opt_i
		return
	var choices := _style_choices(int(p.get("style", 0)), parts)
	choices[part_i] = opt_i
	var s := _style_number(choices, parts)
	if s == int(p.get("style", 0)):
		_sync_style_box(parts)   # (its own tick clicked: it stays ticked)
		return
	set_value(selected, "style", s, "style-part%d" % part_i)   # (one undo step per part; syncs the inspector and ticks)


# Toggle buttons whose "on" can't be missed (Ted, Dec 10: Paint / Erase squares, "we have a hard time telling which
# one is selected pretty much always"): bright gold with dark text and a white rim when on, dim grey when off.
func _mode_button_look(b: Button) -> void:
	var off := StyleBoxFlat.new()
	off.bg_color = Color(0.17, 0.18, 0.21)
	off.border_color = Color(0.36, 0.37, 0.42)
	off.set_border_width_all(1)
	off.set_corner_radius_all(5)
	off.content_margin_left = 10
	off.content_margin_right = 10
	off.content_margin_top = 4
	off.content_margin_bottom = 4
	var off_hover := off.duplicate() as StyleBoxFlat
	off_hover.bg_color = Color(0.25, 0.26, 0.3)
	var on := off.duplicate() as StyleBoxFlat
	on.bg_color = Color(1.0, 0.74, 0.2)
	on.border_color = Color(1, 1, 1)
	on.set_border_width_all(3)
	var on_hover := on.duplicate() as StyleBoxFlat
	on_hover.bg_color = Color(1.0, 0.8, 0.34)
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", off_hover)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on_hover)
	b.add_theme_color_override("font_color", Color(0.72, 0.73, 0.76))
	b.add_theme_color_override("font_hover_color", Color(0.9, 0.9, 0.92))
	b.add_theme_color_override("font_pressed_color", Color(0.1, 0.06, 0.0))
	b.add_theme_color_override("font_hover_pressed_color", Color(0.1, 0.06, 0.0))


# ---- a ground block's shape: paint squares on and off, and a ragged edge (Ted, Dec 2: "pull flooring into
# irregularly shaped pieces... like a grid pattern, with holes where other structures live", and a blend
# where two ground types meet instead of a straight line) ----

# (Ted, Dec 3: "Can the granularity of the paint/erase be increased? ... more or less a slider for level of
# granularity of the brush or eraser." Squares go down to a quarter metre now, a painted block can be made finer
# at any time (each square splits, nothing is lost), the brush is a slider, round or square, Alt + wheel sizes it,
# and a quick drag no longer skips squares.)
const CELL_SIZES := [0.25, 0.5, 1.0, 2.0]
const BRUSH_MAX := 16
var _paint_mode := ""      # "", "paint" or "erase"
var _paint_brush := 1
var _paint_round := true
var _paint_cell := 1.0
var _painting := false
var _paint_last := Vector2i(-99999, -99999)
var _shape_row: VBoxContainer
var _edge_spin: SpinBox
var _smooth_spin: SpinBox
var _paint_btn: Button
var _erase_btn: Button
var _cell_pick: OptionButton
var _brush_slider: HSlider
var _brush_label: Label
var _brush_shape: OptionButton
var _blend_sides := []   # [CheckBox, GroundBlock.SIDE_*] (Ted, Dec 13: edges blended or straight, side by side)


# The ticks read back into the piece's "straight" (a bit per side NOT ticked; 0, every side blending, is left out).
func _set_blend_sides() -> void:
	var mask := 0
	for e: Array in _blend_sides:
		if not (e[0] as CheckBox).button_pressed:
			mask |= int(e[1])
	set_value(selected, "straight", mask, "ground-straight")


func _is_shapable(p: Dictionary) -> bool:
	if str(p.get("type", "")) != "ground":
		return false
	var kind: String = GroundBlock.KINDS.keys()[clampi(int(p.get("look", 0)), 0, GroundBlock.KINDS.size() - 1)]
	return not kind in GroundBlock.EDGINGS and kind != "grave_mound"


func _can_paint() -> bool:
	return _paint_mode != "" and selected >= 0 and drag == "" and _is_shapable(piece(selected))


func _build_shape_row() -> void:
	_shape_row = VBoxContainer.new()
	var l1 := HBoxContainer.new()
	_label(l1, "Ragged edge (m)")
	_edge_spin = SpinBox.new()
	_edge_spin.min_value = 0.0
	_edge_spin.max_value = 3.0
	_edge_spin.step = 0.1
	_edge_spin.tooltip_text = "0: a clean, straight edge. More: the edge breaks up into ragged patches and crumbs this far in, and slopes down to whatever is under it. Lay it over another ground block to blend the two."
	_edge_spin.value_changed.connect(func(v): set_value(selected, "edge", v, "ground-edge"))
	l1.add_child(_edge_spin)
	_label(l1, "Smooth (m)")
	_smooth_spin = SpinBox.new()
	_smooth_spin.min_value = 0.0
	_smooth_spin.max_value = GroundBlock.MAX_SMOOTH
	_smooth_spin.step = 0.25
	_smooth_spin.tooltip_text = "0: the edge follows the squares. More: the squares' steps and corners (the block's own corners too) are rounded off into curves, about this many metres across. Anything painted thinner than that is smoothed away. Works with or without a ragged edge."
	_smooth_spin.value_changed.connect(func(v): set_value(selected, "smooth", v, "ground-smooth"))
	l1.add_child(_smooth_spin)
	_shape_row.add_child(l1)
	# (Ted, Dec 13: "we want one, or more, edges of the ground to be straight and one or more that we want to blend
	# into the adjacent ground texture": a tick per side, ticked = blends; GroundBlock.straight_of)
	var le := HBoxContainer.new()
	_label(le, "Blend edges")
	_blend_sides.clear()
	for sd in [["N", GroundBlock.SIDE_N, "its back (-z)"], ["E", GroundBlock.SIDE_E, "its right (+x)"], ["S", GroundBlock.SIDE_S, "its front (+z)"], ["W", GroundBlock.SIDE_W, "its left (-x)"]]:
		var cb := CheckBox.new()
		cb.text = sd[0]
		cb.button_pressed = true
		cb.focus_mode = Control.FOCUS_NONE
		cb.tooltip_text = "The block's %s side, %s (the sides turn with the block). Ticked: that edge blends into the ground next to it (and breaks up with a Ragged edge or Smooth). Unticked: a clean, straight edge there." % [sd[0], sd[2]]
		cb.toggled.connect(func(_on): _set_blend_sides())
		le.add_child(cb)
		_blend_sides.append([cb, sd[1]])
	_shape_row.add_child(le)
	var l2 := HBoxContainer.new()
	_paint_btn = _small_button(l2, "Paint squares", func(): _set_paint("" if _paint_mode == "paint" else "paint"))
	_paint_btn.toggle_mode = true
	_paint_btn.tooltip_text = "Drag across the ground to add squares to this block (past its edge too: it grows). Click again to stop."
	_erase_btn = _small_button(l2, "Erase squares", func(): _set_paint("" if _paint_mode == "erase" else "erase"))
	_erase_btn.toggle_mode = true
	_erase_btn.tooltip_text = "Drag across the block to cut squares out of it: holes for buildings, paths, ponds. Click again to stop."
	var fill := _small_button(l2, "Fill holes", func(): _fill_shape())
	fill.tooltip_text = "Back to a plain rectangle"
	for b in [_paint_btn, _erase_btn, fill]:
		_mode_button_look(b)   # (on: bright gold; off: dim grey. Fill holes lights only while pressed)
	_shape_row.add_child(l2)
	var l3 := HBoxContainer.new()
	_label(l3, "Squares")
	_cell_pick = OptionButton.new()
	_cell_pick.focus_mode = Control.FOCUS_NONE
	for c in CELL_SIZES:
		_cell_pick.add_item("%s m" % str(c))
	_cell_pick.select(CELL_SIZES.find(1.0))
	_cell_pick.tooltip_text = "How big a painted square is. Smaller squares make finer edges. A painted block can be made finer at any time (each square splits); to go coarser, Fill holes and start again."
	_cell_pick.item_selected.connect(_pick_cell)
	l3.add_child(_cell_pick)
	_brush_shape = OptionButton.new()
	_brush_shape.focus_mode = Control.FOCUS_NONE
	_brush_shape.add_item("Round brush")
	_brush_shape.add_item("Square brush")
	_brush_shape.tooltip_text = "Round: soft curves. Square: straight edges and corners."
	_brush_shape.item_selected.connect(func(i): _paint_round = i == 0)
	l3.add_child(_brush_shape)
	_shape_row.add_child(l3)
	var l4 := HBoxContainer.new()
	_label(l4, "Brush")
	_brush_slider = HSlider.new()
	_brush_slider.min_value = 1
	_brush_slider.max_value = BRUSH_MAX
	_brush_slider.step = 1
	_brush_slider.value = 1
	_brush_slider.custom_minimum_size = Vector2(150, 0)
	_brush_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_brush_slider.focus_mode = Control.FOCUS_NONE
	_brush_slider.tooltip_text = "How many squares across the brush is (Alt + wheel while painting)"
	_brush_slider.value_changed.connect(func(v):
		_paint_brush = int(v)
		_show_brush_size())
	l4.add_child(_brush_slider)
	_brush_label = Label.new()
	_brush_label.custom_minimum_size = Vector2(120, 0)
	l4.add_child(_brush_label)
	_shape_row.add_child(l4)
	_show_brush_size()
	_inspector.add_child(_shape_row)
	_rows["shape"] = _shape_row


func _sync_shape_row(p: Dictionary) -> void:
	var ok := _is_shapable(p)
	_shape_row.visible = ok
	if not ok:
		if _paint_mode != "":
			_set_paint("")
		return
	_edge_spin.set_value_no_signal(float(p.get("edge", 0.0)))
	_smooth_spin.set_value_no_signal(float(p.get("smooth", 0.0)))
	var straight := GroundBlock.straight_of(p)
	for e: Array in _blend_sides:
		(e[0] as CheckBox).set_pressed_no_signal(straight & int(e[1]) == 0)
	if p.has("cells"):
		_paint_cell = float(p.get("cell", 1.0))
		_cell_pick.select(CELL_SIZES.find(_paint_cell) if CELL_SIZES.has(_paint_cell) else CELL_SIZES.find(1.0))
	_show_brush_size()


# "Brush: 3 squares (0.75 m)"
func _show_brush_size() -> void:
	if _brush_label:
		_brush_label.text = "%d square%s (%s m)" % [_paint_brush, "" if _paint_brush == 1 else "s", str(snappedf(_paint_brush * _paint_cell, 0.01))]


# A square size picked. On a block that's already painted, a finer size splits every square (2 or 4 or 8 to a
# side), so nothing painted is lost; a coarser one would have to throw detail away, so it says so instead.
func _pick_cell(i: int) -> void:
	var want: float = CELL_SIZES[i]
	if selected < 0 or not piece(selected).has("cells"):
		_paint_cell = want
		_show_brush_size()
		return
	var p := piece(selected)
	var cell := float(p.get("cell", 1.0))
	if is_equal_approx(want, cell):
		return
	var k := roundi(cell / want)
	if want > cell or not is_equal_approx(k * want, cell):
		_cell_pick.select(CELL_SIZES.find(cell) if CELL_SIZES.has(cell) else CELL_SIZES.find(1.0))
		_say("A painted block can only be made finer (bigger squares would lose your edges). Fill holes to start again.", 4.0)
		return
	var size := MapData.vec(p["size"])
	var nx := maxi(1, roundi(size.x / cell))
	var nz := maxi(1, roundi(size.z / cell))
	if nx * k > 400 or nz * k > 400:
		_cell_pick.select(CELL_SIZES.find(cell) if CELL_SIZES.has(cell) else CELL_SIZES.find(1.0))
		_say("This block is too big for squares that small (400 to a side at most).", 4.0)
		return
	var grid := _grid_of(p, nx, nz)
	var fine := []
	for z in nz * k:
		var row := PackedByteArray()
		row.resize(nx * k)
		var src: PackedByteArray = grid[z / k]
		for x in nx * k:
			row[x] = src[x / k]
		fine.append(row)
	_begin_change()
	_set_grid(p, fine, want, size.y)
	_paint_cell = want
	_show_brush_size()
	_sync_inspector()
	_after_change()


func _set_paint(mode: String) -> void:
	_paint_mode = mode
	_paint_btn.set_pressed_no_signal(mode == "paint")
	_erase_btn.set_pressed_no_signal(mode == "erase")
	if mode == "paint":
		_say("Painting squares: drag across the ground to add them (past the block's edge it grows). Click Paint squares again to stop.", 6.0)
	elif mode == "erase":
		_say("Erasing squares: drag across the block to cut holes. Click Erase squares again to stop.", 6.0)


func _fill_shape() -> void:
	if selected < 0 or not piece(selected).has("cells"):
		return
	_begin_change()
	var p := piece(selected)
	p.erase("cells")
	p.erase("cell")
	map["pieces"][selected] = _cleaned_piece(p)
	_refresh_piece(selected)
	_sync_inspector()
	_after_change()


# A block's squares as rows (z) of 1 (ground) and 0, nx by nz.
func _grid_of(p: Dictionary, nx: int, nz: int) -> Array:
	var rows := str(p.get("cells", "")).split("/")
	var grid := []
	for z in nz:
		var row := PackedByteArray()
		row.resize(nx)
		for x in nx:
			row[x] = 1 if GroundBlock.cell_filled(rows, x, z) else 0
		grid.append(row)
	return grid


func _grid_str(grid: Array) -> String:
	var rows := PackedStringArray()
	for r in grid:
		var row: PackedByteArray = r
		var s := ""
		for v in row:
			s += "1" if v else "0"
		rows.append(s)
	return "/".join(rows)


func _paint_begin(at: Vector2) -> void:
	if not _may_edit():
		return
	_diary("painting begins", true)
	_begin_change("paint-%d" % Time.get_ticks_msec())
	_painting = true
	_paint_last = Vector2i(-99999, -99999)
	_paint_at(at)


func _paint_at(at: Vector2) -> void:
	if selected < 0 or not _is_shapable(piece(selected)):
		_painting = false
		return
	var p := piece(selected)
	var size := MapData.vec(p["size"])
	var xf := Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"]))
	var r := _mouse_ray(at)
	var hit = Plane(xf.basis.y.normalized(), xf * Vector3(0, size.y, 0)).intersects_ray(r[0], r[1])
	if hit == null or (hit - r[0]).length() > 300.0:
		return
	var loc: Vector3 = xf.affine_inverse() * (hit as Vector3)
	var cell := float(p.get("cell", _paint_cell)) if p.has("cells") else _paint_cell
	var nx := maxi(1, roundi(size.x / cell))
	var nz := maxi(1, roundi(size.z / cell))
	var cx := floori((loc.x + nx * cell * 0.5) / cell)
	var cz := floori((loc.z + nz * cell * 0.5) / cell)
	if Vector2i(cx, cz) == _paint_last:
		return
	# every square the brush's middle passed over since last time (a quick drag used to skip some)
	var pts: Array[Vector2i] = [Vector2i(cx, cz)]
	if _paint_last.x > -99990:
		var dd := Vector2i(cx, cz) - _paint_last
		var steps := mini(maxi(absi(dd.x), absi(dd.y)), 800)
		for t in range(1, steps):
			pts.append(Vector2i(roundi(lerpf(_paint_last.x, cx, float(t) / steps)), roundi(lerpf(_paint_last.y, cz, float(t) / steps))))
	_paint_last = Vector2i(cx, cz)
	var grid := _grid_of(p, nx, nz)
	var lo := (_paint_brush - 1) / 2
	var hi := _paint_brush / 2
	var x0 := cx - lo
	var x1 := cx + hi
	var z0 := cz - lo
	var z1 := cz + hi
	for q in pts:
		x0 = mini(x0, q.x - lo)
		x1 = maxi(x1, q.x + hi)
		z0 = mini(z0, q.y - lo)
		z1 = maxi(z1, q.y + hi)
	# the brush's own shape: squares whose middles are inside its circle (round), or all of them (square)
	var tip: Array[Vector2i] = []
	var rr := _paint_brush * 0.5
	var mid := (hi - lo) * 0.5   # (an even brush's middle is between squares)
	for dz in range(-lo, hi + 1):
		for dx in range(-lo, hi + 1):
			if not _paint_round or _paint_brush <= 2 or Vector2(dx - mid, dz - mid).length() <= rr + 0.05:
				tip.append(Vector2i(dx, dz))
	if _paint_mode == "erase":
		x0 = maxi(x0, 0)
		z0 = maxi(z0, 0)
		x1 = mini(x1, nx - 1)
		z1 = mini(z1, nz - 1)
		if x0 > x1 or z0 > z1:
			return
		var under := PackedByteArray()   # (the squares the brush went over)
		under.resize(nx * nz)
		for q in pts:
			for o in tip:
				var x := q.x + o.x
				var z := q.y + o.y
				if x >= 0 and x < nx and z >= 0 and z < nz:
					under[z * nx + x] = 1
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				if under[z * nx + x]:
					grid[z][x] = 0
		if GroundBlock.Outline.bare(p, grid):
			_say("That's the last of it: delete the block instead.", 3.0)
			return
	else:
		var own: bool = GroundBlock.Outline.on(p)   # (round corners or a crop go by the block's size: it doesn't grow under the brush)
		if own and (x0 < 0 or z0 < 0 or x1 >= nx or z1 >= nz):
			_say("A piece with round corners or a crop doesn't grow past its edge: pull its tabs, or set those to 0 first.", 4.0)
			x0 = maxi(x0, 0)
			z0 = maxi(z0, 0)
			x1 = mini(x1, nx - 1)
			z1 = mini(z1, nz - 1)
		var gx0 := mini(0, x0)
		var gz0 := mini(0, z0)
		var gx1 := maxi(nx - 1, x1)
		var gz1 := maxi(nz - 1, z1)
		var nnx := gx1 - gx0 + 1
		var nnz := gz1 - gz0 + 1
		if nnx > 400 or nnz > 400 or nnx * cell > 200.0 or nnz * cell > 200.0:
			_say("That's as big as a ground block gets: start another one.", 3.0)
			return
		if nnx != nx or nnz != nz:
			# grow: the new squares start bare, the old ones stay where they are on the map
			var ng := []
			for z in nnz:
				var row := PackedByteArray()
				row.resize(nnx)
				ng.append(row)
			for z in nz:
				for x in nx:
					ng[z - gz0][x - gx0] = grid[z][x]
			grid = ng
			var centre := Vector3((gx0 + gx1 + 1) * 0.5 * cell - nx * cell * 0.5, 0.0, (gz0 + gz1 + 1) * 0.5 * cell - nz * cell * 0.5)
			var np := xf * centre
			p["pos"] = [snappedf(np.x, 0.001), snappedf(np.y, 0.001), snappedf(np.z, 0.001)]
			for i in pts.size():
				pts[i] -= Vector2i(gx0, gz0)
			_paint_last -= Vector2i(gx0, gz0)   # (the squares moved in the grid, not on the map)
			nx = nnx
			nz = nnz
		for q in pts:
			for o in tip:
				if own and (q.y + o.y < 0 or q.y + o.y >= nz or q.x + o.x < 0 or q.x + o.x >= nx):
					continue
				grid[q.y + o.y][q.x + o.x] = 1
	_set_grid(p, grid, cell, size.y)


func _set_grid(p: Dictionary, grid: Array, cell: float, thick: float) -> void:
	var nz := grid.size()
	var nx: int = (grid[0] as PackedByteArray).size()
	p["cells"] = _grid_str(grid)
	p["cell"] = cell
	p["size"] = [snappedf(nx * cell, 0.001), thick, snappedf(nz * cell, 0.001)]
	map["pieces"][selected] = _cleaned_piece(p)
	_refresh_piece(selected)


# Let go: trim bare rows and columns off the outside, so the block is no bigger than its ground.
func _paint_end() -> void:
	_painting = false
	_diary("painting lets go", true)
	if selected < 0 or not piece(selected).has("cells") or GroundBlock.Outline.on(piece(selected)):
		_sync_inspector()
		_after_change()
		return
	var p := piece(selected)
	var size := MapData.vec(p["size"])
	var cell := float(p.get("cell", 1.0))
	var nx := maxi(1, roundi(size.x / cell))
	var nz := maxi(1, roundi(size.z / cell))
	var grid := _grid_of(p, nx, nz)
	var bx0 := nx
	var bz0 := nz
	var bx1 := -1
	var bz1 := -1
	for z in nz:
		for x in nx:
			if grid[z][x]:
				bx0 = mini(bx0, x)
				bx1 = maxi(bx1, x)
				bz0 = mini(bz0, z)
				bz1 = maxi(bz1, z)
	if bx1 >= 0 and (bx0 > 0 or bz0 > 0 or bx1 < nx - 1 or bz1 < nz - 1):
		var ng := []
		for z in range(bz0, bz1 + 1):
			ng.append((grid[z] as PackedByteArray).slice(bx0, bx1 + 1))
		var xf := Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"]))
		var mid := Vector3((bx0 + bx1 + 1) * 0.5 * cell - nx * cell * 0.5, 0.0, (bz0 + bz1 + 1) * 0.5 * cell - nz * cell * 0.5)
		var np := xf * mid
		p["pos"] = [snappedf(np.x, 0.001), snappedf(np.y, 0.001), snappedf(np.z, 0.001)]
		_set_grid(p, ng, cell, size.y)
	_sync_inspector()
	_after_change()


# A shaped block stretched by one side: its squares stay where they are on the map (`ai` 0 = x, 2 = z;
# `side` which end moved; `n` how many squares long it is now). New ground comes in filled.
func _cells_resized(cells: String, ai: int, side: int, n: int) -> String:
	var rows := Array(cells.split("/"))
	var count: int = (rows[0] as String).length() if ai == 0 else rows.size()
	var n_old := count
	if _drag_piece.has("size") and _drag_piece.has("cell"):
		n_old = roundi(float(_drag_piece["size"][ai]) / float(_drag_piece["cell"]))
	var delta := n - n_old
	if ai == 0:
		for k in rows.size():
			var row: String = rows[k]
			if side > 0:
				row = row.substr(0, n) if row.length() > n else row
			elif delta > 0:
				row = "1".repeat(delta) + row
			else:
				row = row.substr(mini(-delta, row.length()))
			rows[k] = row if row != "" else "1"
	else:
		var w: int = (rows[0] as String).length()
		if side > 0:
			rows = rows.slice(0, mini(n, rows.size()))
		elif delta > 0:
			for k in delta:
				rows.push_front("1".repeat(w))
		else:
			rows = rows.slice(mini(-delta, rows.size() - 1))
	return "/".join(PackedStringArray(rows))



# ---- hills under the map (Ted, Dec 2: map templates with built-in ground and elevation) ----

var _terrain_pick: OptionButton
# Scenery and weather that suit each kind of land (set when that land is first picked; change them after if you like).
const _TERRAIN_SCENERY := {"meadow": ["hills", ""], "highlands": ["mountains", ""], "snowfield": ["mountains", "snow"],
		"dunes": ["none", "clear"], "hell": ["hellscape", "fog"], "heaven": ["island", "sunny_cloudy"], "lake": ["hills", ""], "river": ["hills", ""], "swamp": ["lava_swamp", "clear"], "autumn": ["hills", ""]}


func set_terrain(biome: String, reroll := false) -> void:
	if not _may_edit():
		return
	var had: String = str(map["terrain"].get("biome", ""))
	if (biome == had and not reroll) or (biome == "" and had == ""):
		return
	_begin_change()
	var t := {} if biome == "" else Terrain.generate(biome, float(map["size"]), randi_range(1, 999999))
	_move_onto_terrain(t)
	if biome != "" and biome != had:
		var sc: Array = _TERRAIN_SCENERY.get(biome, ["", ""])
		# (hell's Hellscape never replaces a backdrop somebody chose: Ted, Dec 20. One the last land brought isn't chosen.)
		var brought: String = _TERRAIN_SCENERY.get(had, ["none", ""])[0]
		if sc[0] != "" and (biome != "hell" or map["backdrop"] in ["none", brought]):
			map["backdrop"] = sc[0]
		if sc[1] != "":
			map["weather"] = sc[1]
	map = MapData.clean(map)
	_rebuild_ground()
	_rebuild_all()
	select(-1)
	_sync_settings()
	_after_change()
	_say(("Land: " + Terrain.BIOMES[biome] + ". New hills shapes it again; Flat takes it away (Ctrl+Z undoes it).") if biome != "" else "Flat ground again.", 5.0)


# The map gets new ground `t` ({} = flat): every piece goes up or down by however much the ground under it moved.
func _move_onto_terrain(t: Dictionary) -> void:
	var old: Dictionary = map["terrain"]
	var old_h := Terrain.unpack(old) if not old.is_empty() else PackedFloat32Array()
	var new_h := Terrain.unpack(t) if not t.is_empty() else PackedFloat32Array()
	for p in map["pieces"]:
		var pos: Array = p["pos"]
		var was := Terrain.height_at(old, old_h, pos[0], pos[2]) if not old.is_empty() else 0.0
		var now := Terrain.height_at(t, new_h, pos[0], pos[2]) if not t.is_empty() else 0.0
		p["pos"] = [pos[0], snappedf(float(pos[1]) + now - was, 0.001), pos[2]]
	map["terrain"] = t



# ---- shaping the land by hand (Ted, Dec 2: brushes to raise, lower and smooth the hills) ----

var _sculpt_pick: OptionButton
var _sculpt_size: SpinBox
var _sculpt_strength: SpinBox
var _sculpt_tilt: CheckBox
var _sculpt_mode := ""
var _sculpting := false
var _sculpt_h := PackedFloat32Array()
var _sculpt_level := 0.0
var _sculpt_nrm := Vector3.UP          # which way the brush faces (Tilt: the land's way, steadied)
var _sculpt_plane_at := Vector3.ZERO   # Flatten levels to the plane through where the stroke started...
var _sculpt_plane_n := Vector3.UP      # ...lying as the land did there (Tilt), or level
var _sculpt_last = null                # the last dab (a quick drag dabs all the way along from it)
var _sculpt_dirty := Rect2i()          # heights changed since the land was last redrawn
var _sculpt_all := Rect2i()            # ...and in the whole stroke
var _ring: MeshInstance3D


func _set_sculpt(mode: String) -> void:
	_sculpt_mode = mode
	if _sculpt_pick:
		_sculpt_pick.select(["", "raise", "lower", "smooth", "flatten"].find(mode))
	if _land_button:   # (the top bar says so while a brush is on: the Land drawer that has it is shut)
		_land_button.text = "Land ▾" if mode == "" else "Land ▾  Sculpting: %s" % mode.capitalize()
		if mode == "":
			_land_button.remove_theme_color_override("font_color")
		else:
			_land_button.add_theme_color_override("font_color", Color(0.55, 1.0, 0.6))
	if mode != "":
		_close_drawers()   # (the next click is on the land)
		if _paint_mode != "":
			_set_paint("")
		_end_drag(false)
		_say("Sculpting: hold the left mouse button over the ground (Alt + wheel: brush size). Sculpt: Off to go back to building.", 6.0)
	elif is_instance_valid(_ring):
		_ring.visible = false


# Where the mouse points on the land (null: at the sky, or there's no land).
func _sculpt_point(at: Vector2):
	if map["terrain"].is_empty():
		var g = Plane(Vector3.UP, 0.0).intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
		return g
	var h: PackedFloat32Array = _sculpt_h if _sculpting else main._terrain_h
	if h.is_empty():
		return null
	return Terrain.ray_hit(map["terrain"], h, camera.project_ray_origin(at), camera.project_ray_normal(at))


func _sculpt_tilted() -> bool:
	return _sculpt_tilt == null or _sculpt_tilt.button_pressed


func _sculpt_begin(at: Vector2) -> void:
	if not _may_edit():
		return
	var hit = _sculpt_point(at)
	if hit == null:
		return
	_diary("shaping the land begins (%s)" % _sculpt_mode, true)
	_begin_change("sculpt-%d" % Time.get_ticks_msec())
	if map["terrain"].is_empty():
		map["terrain"] = Terrain.flat("meadow", float(map["size"]))   # (flat ground becomes land to shape)
		map = MapData.clean(map)
		_rebuild_ground()
		_sync_settings()
	_sculpt_h = Terrain.unpack(map["terrain"])
	var p: Vector3 = hit
	_sculpt_level = p.y
	_sculpt_nrm = Terrain.normal_at(map["terrain"], _sculpt_h, p.x, p.z, _sculpt_size.value) if _sculpt_tilted() else Vector3.UP
	_sculpt_plane_at = p
	_sculpt_plane_n = _sculpt_nrm
	_sculpt_last = null
	_sculpt_dirty = Rect2i()
	_sculpt_all = Rect2i()
	_sculpting = true


# Every frame while the button is held (Ted, Dec 6: it "reacts very slowly and is hard to control"): dabs all the
# way along the mouse's path, and only the part of the land they changed is redrawn, every frame (it used to make
# the whole land, collision and all, every 0.08 s). The collision follows when the stroke ends.
func _sculpt_tick(delta: float) -> void:
	if _sculpt_mode == "":
		return
	var at := get_viewport().get_mouse_position()
	var hit = null if _mouse_over_ui() else _sculpt_point(at)
	_show_ring(hit)
	if not _sculpting or hit == null:
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_sculpt_end()
		return
	var p: Vector3 = hit
	var r: float = _sculpt_size.value
	var strength: float = (_sculpt_strength.value if _sculpt_strength else 5.0) / 5.0
	delta = minf(delta, 1.0 / 30.0)   # (a slow frame doesn't make one big jump)
	var amount := (1.6 if _sculpt_mode in ["raise", "lower"] else 6.0) * delta * strength
	var from: Vector3 = p if _sculpt_last == null else _sculpt_last
	var steps := clampi(ceili(Vector2(p.x - from.x, p.z - from.z).length() / (r * 0.25)), 1, 24)
	for k in steps:
		var dab := from.lerp(p, float(k + 1) / float(steps))
		dab.y = Terrain.height_at(map["terrain"], _sculpt_h, dab.x, dab.z)
		_sculpt_dab(dab, r, amount / float(steps))
	_sculpt_last = p
	if _sculpt_dirty.has_area():
		Terrain.refresh(main.world_root.get_node_or_null("Terrain"), map["terrain"], _sculpt_h, _sculpt_dirty)
		_sculpt_dirty = Rect2i()


func _sculpt_dab(at: Vector3, r: float, amount: float) -> void:
	var t: Dictionary = map["terrain"]
	var changed := false
	if _sculpt_tilted() and _sculpt_mode != "smooth":
		# (steadied: the bump it raises shouldn't swing the brush round)
		_sculpt_nrm = _sculpt_nrm.slerp(Terrain.normal_at(t, _sculpt_h, at.x, at.z, r), 0.2).normalized()
		changed = Terrain.brush_tilted(t, _sculpt_h, _sculpt_mode, at, r, amount, _sculpt_nrm, _sculpt_plane_at, _sculpt_plane_n)
	else:
		changed = Terrain.brush(t, _sculpt_h, _sculpt_mode, at.x, at.z, r, amount, _sculpt_level)
	if changed:
		var lr := Terrain.last_rect
		_sculpt_dirty = lr if not _sculpt_dirty.has_area() else _sculpt_dirty.merge(lr)
		_sculpt_all = lr if not _sculpt_all.has_area() else _sculpt_all.merge(lr)


# Let go: the shape is kept (nothing steeper than you can walk up), and what stands on it moves with it. Only the
# pieces it moved, and the ground blocks lying where it reached, are made again (not every piece on the map).
func _sculpt_end() -> void:
	if not _sculpting:
		return
	_sculpting = false
	_sculpt_last = null
	_diary("shaping the land lets go", true)
	var settled := Terrain.settle(map["terrain"], _sculpt_h, _sculpt_all)
	var reach := Terrain.settled_rect
	var ys := []
	for p in map["pieces"]:
		ys.append(float(p["pos"][1]))
	_move_onto_terrain(settled)
	map = MapData.clean(map)
	main.refresh_terrain(map["terrain"])
	var count: int = map["pieces"].size()
	if count != ys.size() or nodes.size() != count or not reach.has_area():
		_rebuild_all()
	else:
		var tt: Dictionary = map["terrain"]
		var step := float(tt["step"])
		var o := -(int(tt["n"]) - 1) * step * 0.5
		var area := Rect2(o + (reach.position.x - 1) * step, o + (reach.position.y - 1) * step, (reach.size.x + 2) * step, (reach.size.y + 2) * step)
		for i in count:
			var p: Dictionary = map["pieces"][i]
			var moved := float(p["pos"][1]) != float(ys[i])
			var bent := false
			if p["type"] == "ground":
				var sz := MapData.vec(p["size"]) if p.has("size") else Vector3(4, 0.3, 4)
				var rad := Vector2(sz.x, sz.z).length() * 0.5
				bent = area.intersects(Rect2(float(p["pos"][0]) - rad, float(p["pos"][2]) - rad, rad * 2.0, rad * 2.0))
			if moved or bent:
				_refresh_piece(i)
	select(-1)
	_after_change()


# A ring on the ground the size of the brush, following the land (with Tilt, a disc lying on the slope: narrower
# down a steep face, as the brush works there).
func _show_ring(hit) -> void:
	if hit == null or _sculpt_mode == "":
		if is_instance_valid(_ring):
			_ring.visible = false
		return
	if not is_instance_valid(_ring):
		_ring = MeshInstance3D.new()
		_ring.mesh = ImmediateMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = true
		m.albedo_color = Color(1.0, 0.85, 0.3)
		_ring.material_override = m
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)
	_ring.visible = true
	var im: ImmediateMesh = _ring.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var c: Vector3 = hit
	var r: float = _sculpt_size.value
	var h: PackedFloat32Array = _sculpt_h if _sculpting else main._terrain_h
	var land: bool = not map["terrain"].is_empty() and not h.is_empty()
	var nrm := Vector3.UP
	if land and _sculpt_tilted() and _sculpt_mode != "smooth":
		nrm = _sculpt_nrm if _sculpting else Terrain.normal_at(map["terrain"], h, c.x, c.z, r)
	var t1 := Vector3.FORWARD.cross(nrm).normalized() if absf(nrm.z) < 0.99 else Vector3.RIGHT
	var t2 := nrm.cross(t1).normalized()
	for k in 49:
		var a := TAU * k / 48.0
		var w := c + (t1 * cos(a) + t2 * sin(a)) * r
		var y := Terrain.height_at(map["terrain"], h, w.x, w.z) if land else 0.0
		im.surface_add_vertex(Vector3(w.x, y + 0.06, w.z))
	im.surface_end()
