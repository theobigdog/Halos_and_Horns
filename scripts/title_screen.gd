# The title screen (Ted, Dec 10: the menu was "a basic transparent menu with the most recently reference map open in the
# background"; "if we're eventually going to be releasing this on Steam, we'll need better"). Behind the main menu while
# main.mode is "menu": a live 3D backdrop in its own world (title_stage.gd: chapel and Den at dusk, your own angel and
# demon, the pumpkin gag), the logo just right of your angel (_place_logo), sparkles and embers, the menu panel moved to the right and themed
# (title_art.gd menu_theme). While it shows, the game's own 3D view is switched off (viewport disable_3d), so the map
# behind it costs nothing; anything else (practice, Creative, online) turns it off and the map comes back as before.
# Every menu button and the updater row are main.gd's own, unchanged; only their look and place changed.
extends CanvasLayer

const GroundMix = preload("res://scripts/ground_mix.gd")
const TitleArt = preload("res://scripts/title_art.gd")
const TitleStage = preload("res://scripts/title_stage.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const Bodies = preload("res://scripts/bodies.gd")

var main: Node                  # main.gd
var stage: TitleStage
var _vp: SubViewport
var _root: Control
var _logo: TitleArt.Logo
var _shade: TextureRect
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
	_still.texture = load("res://assets/splash/splash_bg.png")
	_still.set_anchors_preset(Control.PRESET_FULL_RECT)
	_still.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_still.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # (as the loading screen draws it)
	_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_still)
	# the right side darkens behind the menu, the edges a touch everywhere
	_shade = TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.02, 0.0, 0.03, 0.6))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.45, 0)
	gt.fill_to = Vector2(1, 0)
	_shade.texture = gt
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shade)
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
	_logo.align = 0.5
	_root.add_child(_logo)
	visible = false


# Built during startup (main's "title" step): the set, and the bodies in the player's own looks.
func build_stage() -> void:
	if stage != null:
		return
	stage = TitleStage.new()
	stage.waits = paused
	GroundMix.title_view = _vp   # (its ground is not the map's)
	_vp.add_child(stage)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS   # (drawing before anything is in it: first_draw.gd)
	_refresh_bodies()   # (bodies build in the background meanwhile: body_builder.gd)
	await stage.build_set()
	var chase: Node = load("res://scripts/title_chase.gd").new(main)   # (Dec 11: the angel chases the demon now and then)
	stage.add_child(chase)
	FirstDraw.hide(chase)
	_known = FirstDraw.known("title")
	await FirstDraw.reveal([stage], _vp, _known, 0, true)   # (its splash picture is up meanwhile)
	if is_inside_tree():
		FirstDraw.now_known("title")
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
	return not _built and (_held or main != null and str(main.mode) != "menu")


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
	stage.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	main.get_viewport().disable_3d = on
	if on:
		_refresh_bodies()
		_logo.reveal = 0.0
		if main.loading == null:   # (at startup the logo arrives as the loading screen fades: main._finish_loading)
			reveal()


# Where the logo goes (Ted, Dec 16: on his ultra-wide screen "HORNS" sat over the angel's head and wings: "can we move it
# a little to the right so we can see the chosen angel a little better?"). It used to be centred in all the room left of
# the menu, and that room's middle is about where the angel stands at every shape of screen. Now its left edge starts
# just past the angel and it grows to the right, as big as the room before the menu allows (at most
# MAX_LOGO_H of the height: it was 0.6, and on wide screens that reached down over where the chase's demon hovers).
# The 3D view keeps its height (Camera3D keep_aspect), so everything in the set sits at the screen's middle plus some
# share of its HEIGHT: ANGEL_CLEAR is that share for the angel's far wing tip (title_stage.gd ANGEL_SPOT, measured on
# renders with big wings, the Rainbow Keeper's, at the camera drift's rightmost; the art's own transparent margin adds a
# little more). Wide screens: the logo stands over the path between the chapel and the Den, at the same place in the
# set whatever the width. 16:9 and 16:10: it shrinks a little to fit before the menu. Only on squarer screens than that
# (MIN_LOGO_H) does it slide back left over the angel's wing rather than get any smaller.
const ANGEL_CLEAR := 0.27     # x share of the screen height, left of the middle
const MAX_LOGO_H := 0.56      # shares of the screen height
const MIN_LOGO_H := 0.46
const LOGO_TOP := 0.015


func _place_logo(s: Vector2, right_edge: float) -> void:
	var left := s.x * 0.5 - ANGEL_CLEAR * s.y
	var h := minf(s.y * MAX_LOGO_H, (right_edge - left) / TitleArt.WORDMARK_ASPECT)
	if h < s.y * MIN_LOGO_H:
		h = minf(s.y * MIN_LOGO_H, (right_edge - s.x * 0.03) / TitleArt.WORDMARK_ASPECT)
		left = right_edge - h * TitleArt.WORDMARK_ASPECT
	_logo.position = Vector2(left, s.y * LOGO_TOP)
	_logo.size = Vector2(h * TitleArt.WORDMARK_ASPECT, h)


# A body has taken its stand-in's place: hidden till its pipelines are there (new ones, together, stopped a frame for 9 s).
var _known := false   # (this PC has shown the whole set before)

func _body_came(rig: Node3D) -> void:
	if _known:
		return
	FirstDraw.hide(rig)
	await FirstDraw.reveal([rig], _vp, false, 0, true)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _on and not _held else SubViewport.UPDATE_DISABLED


# Covered by a loading screen (Dec 20): drawing the set nobody sees only took time from the map being built.
func hold(on: bool) -> void:
	_held = on
	if _on and _built:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_ALWAYS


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
	var panel: Control = main.menu_panel
	var margin := maxf(24.0, s.x * 0.04)
	var panel_x := s.x - panel.size.x - margin
	if panel.visible:
		panel.position.x = panel_x
	if main.wardrobe != null and main.wardrobe.visible:
		_refresh_bodies.call_deferred()   # (cheap: only rebuilds when the looks changed)
	_place_logo(s, panel_x - s.x * 0.025)
	_logo.modulate.a = move_toward(_logo.modulate.a, 1.0 if panel.visible else 0.18, delta * 3.0)
	# a newer version waiting: its gold button breathes
	var ub: Control = main.update_button
	if ub != null and ub.visible:
		var k := 0.5 + 0.5 * sin(_t * 3.2)
		ub.modulate = Color(1.0 + 0.12 * k, 1.0 + 0.1 * k, 1.0 + 0.05 * k)
