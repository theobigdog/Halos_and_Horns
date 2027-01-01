# The title screen (Ted, Dec 10: the menu was "a basic transparent menu with the most recently reference map open in the
# background"; "if we're eventually going to be releasing this on Steam, we'll need better"). Behind the main menu while
# main.mode is "menu": a live 3D backdrop in its own world (title_stage.gd: chapel and Den at dusk, your own angel and
# demon, the pumpkin gag), the logo over the path (_place_logo), sparkles and embers. The menu over it is menu_frame.gd's. While it
# shows, the game's own 3D view is switched off (viewport disable_3d), so the map behind it costs nothing; anything else (practice,
# Creative, online) turns it off and the map comes back as before.
extends CanvasLayer

const GroundMix = preload("res://scripts/ground_mix.gd")
const TitleArt = preload("res://scripts/title_art.gd")
static var TitleStage: GDScript:
	get:
		if TitleStage == null:
			TitleStage = load("res://scripts/title_stage.gd")
		return TitleStage
const FirstDraw = preload("res://scripts/first_draw.gd")
static var PlainFirst: GDScript:
	get:
		if PlainFirst == null:
			PlainFirst = load("res://scripts/plain_first.gd")
		return PlainFirst
const Graphics = preload("res://scripts/graphics.gd")
const LoadingScreen = preload("res://scripts/loading_screen.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Kits = preload("res://scripts/prop_kits.gd")

var main: Node                  # main.gd
var stage: Node3D
var _vp: SubViewport
var _root: Control
var _logo: TitleArt.Logo
var _still: TextureRect          # the splash picture, over the 3D set until that can be drawn without stopping the game
var _on := false
var _looks := ""                # the outfits the stage's bodies wear (rebuilt when the Wardrobe changes them)
var _t := 0.0


func _ready() -> void:
	layer = -1   # (under the HUD layer, where the menu panels live)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(box)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	box.add_child(_vp)
	_still = TextureRect.new()
	_still.texture = load("res://assets/splash/splash_bg.png")   # (what the loading screen ends in)
	_still.set_anchors_preset(Control.PRESET_FULL_RECT)
	_still.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_still.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # (as the loading screen draws it)
	_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_still)
	# the edges darken a touch (what lies under a menu's writing is menu_back.gdshader's)
	var vig := TextureRect.new()
	var vg := Gradient.new()
	vg.set_color(0, Color(0, 0, 0, 0))
	vg.set_color(1, Color(0, 0, 0, 0.45))
	vg.set_offset(0, 0.55)
	var vt := GradientTexture2D.new()
	vt.gradient = vg
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.5)
	vt.fill_to = Vector2(1.05, 1.05)
	vig.texture = vt
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(vig)
	var motes := TitleArt.Motes.new()
	motes.density = 0.7
	motes.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(motes)
	_logo = TitleArt.Logo.new()
	_logo.longest_step = LoadingScreen.LONGEST_STEP   # (in step with the loading screen's: take_over)
	_root.add_child(_logo)
	visible = false


# Built once the menu is up (main._behind_menu): the set, and the bodies in the player's own looks.
func build_stage() -> void:
	if stage != null:
		return
	stage = TitleStage.new()
	stage.process_mode = Node.PROCESS_MODE_INHERIT if _on else Node.PROCESS_MODE_DISABLED
	stage.covered = _held
	stage.waits = paused
	GroundMix.title_view = _vp   # (its ground is not the map's)
	Graphics.as_the_game(_vp)   # (the engine makes ready for one kind only)
	_vp.add_child(stage)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS   # (drawing before anything is in it: first_draw.gd)
	_refresh_bodies()   # (bodies build in the background meanwhile: body_builder.gd)
	await stage.build_set()
	var chase: Node = load("res://scripts/title_chase.gd").new(main)   # (Dec 11: the angel chases the demon now and then)
	stage.add_child(chase)
	FirstDraw.hide(chase)
	await FirstDraw.reveal([stage], _vp, 0, true)   # (its splash picture is up meanwhile)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _on and not _held else SubViewport.UPDATE_DISABLED
	for rig in stage.find_children("*", "Node3D", true, false):   # (bodies still being made: each its own first draw)
		if rig.has_signal("body_ready") and str(rig.get("pending")) != "":
			rig.body_ready.connect(_body_came.bind(rig), CONNECT_ONE_SHOT)
	_built = true
	_open = true
	if not _on:   # (nobody has seen the picture: the loading screen is still up)
		_still.visible = false
		return
	var tw := create_tween()
	tw.tween_property(_still, "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_still.hide)


# Is the 3D set ready to be drawn?
func built() -> bool:
	return _built


# The set is not on its way just now: something covers the menu, or a round is on. It goes on when the menu is back, over the
# splash picture. (Dec 25: Practice pressed early waited for the chapel and the Den, which nobody was going to see.)
func paused() -> bool:
	return not _built and (_held or main != null and (str(main.mode) != "menu" or main._map_first))


# How far it is, 0..1 (the last of it is the set's first draw).
func progress() -> float:
	return 1.0 if _built else float(stage.parts_in) / (TitleStage.PARTS + 1) if stage != null else 0.0


# The menu waits no longer for the set: it comes up over the splash picture.
func open() -> void:
	_open = true


func _refresh_bodies() -> void:
	var o: Dictionary = main.outfits
	var key := var_to_str(o)
	if key == _looks or stage == null:
		return
	_looks = key
	stage.put_bodies(Bodies.make("angel", o.get("angel", {})), Bodies.make("demon", o.get("demon", {})))


# (Dec 18: nothing is drawn until the whole set stands. Drawn part by part, each part's new shaders were compiled one lot
# after another with the game stopped; added undrawn, the graphics driver works on all of them at once. Dec 20: and then
# shown a few at a time, first_draw.gd: all at once, the first start after an update stood still for ~10 s.)
var _built := false
var _open := false   # may be shown: the set stands, or main.gd has waited long enough
var _held := false   # a loading screen covers it (main._when_map_ready): the 3D isn't drawn meanwhile


func _wanted() -> bool:
	return _open and main != null and str(main.mode) == "menu"


# Is the title screen up (and the main view's 3D off under it)?
func showing() -> bool:
	return _on


func _set_on(on: bool) -> void:
	_on = on
	visible = on
	GroundMix.show_title(on)
	var models: GDScript = load("res://scripts/models.gd")
	models.title_up = on
	models.set_snow(main.graphics.snow_cover)
	if _built:   # (till then first_draw.gd decides when the set is drawn)
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on and not _held else SubViewport.UPDATE_DISABLED
	if stage != null:
		stage.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	main.get_viewport().disable_3d = on or Kits.there("plain_first") and PlainFirst.begun   # (begun: somebody waits for a map, and nothing is drawn)
	if on:
		_refresh_bodies()
		_logo.reveal = 0.0
		if main.loading == null:   # (at startup the logo arrives as the loading screen fades: main._finish_loading)
			reveal()


# Where the logo goes: in the middle at the top, over the path between the chapel and the Den, on the very spot where the boot splash and
# the loading screen have it (Dec 28: the menu stands along the foot; before, it was at the right, and the logo had to make way for it).
func _place_logo(s: Vector2) -> void:
	var at := TitleArt.splash_logo(TitleArt.splash_rect(s))
	_logo.position = at.position
	_logo.size = at.size


# A body has taken its stand-in's place: hidden till its pipelines are there (new ones, together, stopped a frame for 9 s).
func _body_came(rig: Node3D) -> void:
	if FirstDraw.drawn(rig, _vp):
		return
	FirstDraw.hide(rig)
	await FirstDraw.reveal([rig], _vp, 0, true)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _on and not _held else SubViewport.UPDATE_DISABLED


# Covered by a loading screen (Dec 20): drawing the set nobody sees only took time from the map being built.
func hold(on: bool) -> void:
	_held = on
	if stage != null:
		stage.covered = on
	if _on and _built:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_ALWAYS


# The loading screen fades: its logo is this one already, in the same place and at the same moment of its shine, so nothing jumps.
func take_over(from: LoadingScreen) -> void:
	_logo._t = from._logo._t
	_logo.reveal = 1.0
	_logo.modulate.a = 1.0
	_place_logo(_root.size)


# The logo's entrance: letters rise into place, the halo drops on, the horns grow.
func reveal() -> void:
	_logo.reveal = 0.0
	create_tween().tween_property(_logo, "reveal", 1.0, 1.6).set_delay(0.3)


func _process(delta: float) -> void:
	if _wanted() != _on:
		_set_on(not _on)
	if not _on:
		return
	_t += delta
	var s := _root.size
	if main.menus.at("wardrobe"):
		_refresh_bodies.call_deferred()   # (cheap: only rebuilds when the looks changed)
	_place_logo(s)
	_logo.modulate.a = move_toward(_logo.modulate.a, 1.0 if main.menus.at("main") and main.menus.visible else 0.0, delta * 5.0)
