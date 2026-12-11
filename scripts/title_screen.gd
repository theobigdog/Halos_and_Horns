# The title screen (Ted, Dec 10: the menu was "a basic transparent menu with the most recently reference map open in the
# background"; "if we're eventually going to be releasing this on Steam, we'll need better"). Behind the main menu while
# main.mode is "menu": a live 3D backdrop in its own world (title_stage.gd: chapel and Den at dusk, your own angel and
# demon, the pumpkin gag), the logo on the left, sparkles and embers, the menu panel moved to the right and themed
# (title_art.gd menu_theme). While it shows, the game's own 3D view is switched off (viewport disable_3d), so the map
# behind it costs nothing; anything else (practice, Creative, online) turns it off and the map comes back as before.
# Every menu button and the updater row are main.gd's own, unchanged; only their look and place changed.
extends CanvasLayer

const TitleArt = preload("res://scripts/title_art.gd")
const TitleStage = preload("res://scripts/title_stage.gd")
const Bodies = preload("res://scripts/bodies.gd")

var main: Node                  # main.gd
var stage: TitleStage
var _vp: SubViewport
var _root: Control
var _logo: TitleArt.Logo
var _shade: TextureRect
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
	_vp.add_child(stage)
	_refresh_bodies()   # (bodies build in the background meanwhile: body_builder.gd)
	await stage.build_set()


func _refresh_bodies() -> void:
	var o: Dictionary = main.outfits
	var key := var_to_str(o)
	if key == _looks or stage == null:
		return
	_looks = key
	stage.put_bodies(Bodies.make("angel", o.get("angel", {})), Bodies.make("demon", o.get("demon", {})))


func _wanted() -> bool:
	return stage != null and main != null and str(main.mode) == "menu"


func _set_on(on: bool) -> void:
	_on = on
	visible = on
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	stage.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	main.get_viewport().disable_3d = on
	if on:
		_refresh_bodies()
		_logo.reveal = 0.0
		if main.loading == null:   # (at startup the logo arrives as the loading screen fades: main._finish_loading)
			reveal()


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
	var right_edge := s.x * 0.97
	if panel.visible:
		panel.position.x = s.x - panel.size.x - margin
		right_edge = panel.position.x - s.x * 0.025
	if main.wardrobe != null and main.wardrobe.visible:
		_refresh_bodies.call_deferred()   # (cheap: only rebuilds when the looks changed)
	# the logo: top left, as big as the room beside the menu allows; it fades back when another panel is open
	var lw := clampf(right_edge - s.x * 0.03, 200.0, s.x * 0.62)
	_logo.position = Vector2(s.x * 0.03, s.y * 0.02)
	_logo.size = Vector2(lw, minf(s.y * 0.6, lw / TitleArt.WORDMARK_ASPECT))
	_logo.modulate.a = move_toward(_logo.modulate.a, 1.0 if panel.visible else 0.18, delta * 3.0)
	# a newer version waiting: its gold button breathes
	var ub: Control = main.update_button
	if ub != null and ub.visible:
		var k := 0.5 + 0.5 * sin(_t * 3.2)
		ub.modulate = Color(1.0 + 0.12 * k, 1.0 + 0.1 * k, 1.0 + 0.05 * k)
