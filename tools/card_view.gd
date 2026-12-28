# Sheets of the cards whose pictures reach furthest over their frames, for every kind of card there is (card_frame.gd): the
# Wardrobe's tabs, the voucher's choices, the Inventory and the shrine's looks. Four rows each: as they were (the picture over
# the frame), as they are now, and both again for a card that is picked. It also counts, dot by dot, what of a picture lies on
# its frame in each state (hovered too): now that has to be 0.
#   tools\render_hidden.ps1 -s res://tools/card_view.gd '--' --out=C:/x/cards [--kinds=head,upper,voucher,shrine] [--each=3]
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const Progress = preload("res://scripts/progress.gd")
const CardFrame = preload("res://scripts/card_frame.gd")
const BIG := 2                   # times as big as on the screen

var _args := {}
var _vp: SubViewport             # where the cards are made
var _table: SubViewport          # where the chosen ones are laid out
var _row: HBoxContainer


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_vp = _view(Vector2i(1600, 1000))
	_table = _view(Vector2i(2700, 700))
	_row = HBoxContainer.new()
	_row.position = Vector2(20, 20)
	_row.scale = Vector2(BIG, BIG)
	_row.add_theme_constant_override("separation", 14)
	_table.add_child(_row)
	Progress.reset_memory()
	Unlocks.force_all = true
	var kinds := str(_args.get("kinds", "skin,head,upper,lower,crown,trail,sets,looks,voucher,owned,shrine")).split(",")
	for kind in kinds:
		if kind in ["voucher", "owned", "shrine"]:
			continue
		var from := []
		for team in ["angel", "demon"]:
			from.append_array(_worst(await _wardrobe(kind, team)))
		await _sheet(kind, from)
	if "voucher" in kinds or "owned" in kinds:
		for kind in ["voucher", "owned"]:
			if kind in kinds:
				var from := []
				for team in ["angel", "demon"]:
					from.append_array(_worst(await _items(kind, team)))
				await _sheet(kind, from)
	if "shrine" in kinds:
		var main = load("res://main.tscn").instantiate()
		_vp.add_child(main)
		for f in 30:
			await process_frame
		main.set_process(false)
		var from := []
		for team in ["angel", "demon"]:
			main.role = team
			main._fill_shrine_looks()
			main.shrine_panel.visible = true
			for f in 90:
				await process_frame
			from.append_array(_worst(main._shrine_look.get_children()))
			for c in from:   # (out of the way of the next team's, which frees what is there)
				if c.get_parent() == main._shrine_look:
					main._shrine_look.remove_child(c)
		await _sheet("shrine", from)
	OS.kill(OS.get_process_id())


func _view(size: Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.size = size
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(v)
	var bg := ColorRect.new()
	bg.color = Color(0.2, 0.25, 0.34)
	bg.size = size
	v.add_child(bg)
	return v


func _wardrobe(kind: String, team: String) -> Array:
	var w = load("res://scripts/wardrobe.gd").new()
	_vp.add_child(w)
	w.team = team
	var mine := []
	for m in Characters.matching_sets(team).slice(0, 12):
		mine.append({"name": m[0], "team": team, "outfit": m[1]})
	w.open({"angel": Characters.default_outfit("angel"), "demon": Characters.default_outfit("demon")}, mine)
	for t in w.TABS.size():
		if w.TABS[t][0] == kind:
			w._tabs.current_tab = t
	for f in 90:
		await process_frame
	if kind == "trail":
		await create_timer(3.0).timeout
	return w._grids[kind].get_children()


func _items(kind: String, team: String) -> Array:
	var p = load("res://scripts/voucher_panel.gd").new()
	_vp.add_child(p)
	var page = load("res://scripts/owned_page.gd").new(p.get_script(), Vector2(1200, 900))
	var g := GridContainer.new()
	g.columns = 7
	_vp.add_child(g)
	var live := 0
	for it in Unlocks.catalogue(team):
		live += int(it["kind"] == "trail")
		if it["kind"] in ["upper", "head", "body"] or it["kind"] == "trail" and live <= 4:
			g.add_child(p._choice_card(it) if kind == "voucher" else page._card(it, 1, 2))
	page.free()
	await create_timer(2.5).timeout
	return g.get_children()


func _pic_of(c: Control) -> TextureRect:
	var all := c.find_children("*", "TextureRect", true, false)
	return all[0] if not all.is_empty() else null


# The cards with most of their picture on their frame (4 px of it: a worn one's is that wide), the worst first.
func _worst(cards: Array) -> Array:
	var got := []
	for c in cards:
		if not c is Button or _pic_of(c) == null or _pic_of(c).texture == null:
			continue
		var pic := _pic_of(c)
		var img := pic.texture.get_image()
		if img == null:
			continue
		if img.is_compressed():
			img.decompress()
		var ts := Vector2(img.get_size())
		var k := minf(pic.size.x / ts.x, pic.size.y / ts.y)
		var from: Vector2 = pic.global_position - c.global_position + (pic.size - ts * k) * 0.5
		var n := 0
		for x in int(c.size.x):
			for y: int in (range(4) + range(int(c.size.y) - 4, int(c.size.y)) if x > 3 and x < int(c.size.x) - 4 else range(int(c.size.y))):
				var at := (Vector2(x + 0.5, y + 0.5) - from) / k
				if at.x >= 0 and at.y >= 0 and at.x < ts.x and at.y < ts.y and img.get_pixelv(Vector2i(at)).a > 0.1:
					n += 1
		got.append([n, c])
	got.sort_custom(func(a, b): return a[0] > b[0])
	print("  %d cards, %d with something on the frame" % [got.size(), got.filter(func(e): return e[0] > 0).size()])
	return got.slice(0, int(_args.get("each", "3"))).map(func(e): return e[1])


func _sheet(kind: String, cards: Array) -> void:
	for c in _row.get_children():
		c.free()
	for c: Button in cards:
		if c.get_parent():
			c.get_parent().remove_child(c)
		c.button_group = null
		c.toggle_mode = true
		c.disabled = false
		_row.add_child(c)
		for v in c.find_children("*", "SubViewport", true, false):   # (a live one holds still, to compare)
			await create_timer(0.5).timeout
			v.set_script(null)
			v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var rows := []
	var said := []
	for picked: bool in [false, true]:
		for c: Button in cards:
			c.set_pressed_no_signal(picked)
			c.queue_redraw()
		var now := await _shot()
		var bare := await _without(cards)
		var kept := cards.map(func(c): return _pic_of(c).material)
		if kind != "head":           # (those had it already)
			for c in cards:
				_pic_of(c).material = null
		var was := await _shot()
		for i in cards.size():
			_pic_of(cards[i]).material = kept[i]
		rows.append_array([was, now])
		said.append("%s: was %d, now %d" % ["picked" if picked else "as it is", _on_frame(cards, was, bare), _on_frame(cards, now, bare)])
	# hovered: the mouse really over it (the picture has to follow the frame that is drawn then)
	var n := 0
	for hold: bool in [false, true]:
		for c: Button in cards:
			c.set_pressed_no_signal(hold)
			var m := InputEventMouseMotion.new()
			m.position = c.get_global_transform_with_canvas() * (c.size * 0.5)
			m.global_position = m.position
			_table.push_input(m)
			var hov := await _shot()
			if not c.is_hovered():
				print("  NOT HOVERED: ", c.tooltip_text.get_slice("\n", 0))
			n += _on_frame([c], hov, await _without([c]))
	said.append("hovered: now %d" % n)
	print("%s  dots of a picture on its frame  %s" % [kind, ", ".join(said)])
	var high := int(cards[0].size.y * BIG) + 40
	var wide := int(cards.reduce(func(a, c): return maxf(a, c.position.x + c.size.x), 0.0) * BIG) + 40
	var out := Image.create(wide, high * rows.size(), false, Image.FORMAT_RGBA8)
	for i in rows.size():
		out.blit_rect(rows[i], Rect2i(0, 0, wide, high), Vector2i(0, high * i))
	print("  ", error_string(out.save_png("%s_%s.png" % [_args.get("out", "user://cards"), kind])))


func _shot() -> Image:
	for f in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var i := _table.get_texture().get_image()
	i.convert(Image.FORMAT_RGBA8)
	return i


func _without(cards: Array) -> Image:
	for c in cards:
		_pic_of(c).self_modulate.a = 0.0
	var i := await _shot()
	for c in cards:
		_pic_of(c).self_modulate.a = 1.0
	return i


# Dots on the frames of `cards` that are another color with the picture than without it.
func _on_frame(cards: Array, with: Image, bare: Image) -> int:
	var n := 0
	for c: Button in cards:
		var s := CardFrame.frame_of(c)
		var rim := float(s.border_width_top)
		var bend := maxf(s.corner_radius_top_left - rim, 0.0)
		var at := Vector2i((c.get_global_transform_with_canvas() * Vector2.ZERO).round())
		var size := Vector2i(c.size) * BIG
		for y in size.y:
			var edge := y < 8 * BIG or y >= size.y - 8 * BIG
			for x: int in (range(size.x) if edge else range(8 * BIG) + range(size.x - 8 * BIG, size.x)):
				var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / BIG
				var q := (p - c.size * 0.5).abs() - (c.size * 0.5 - Vector2(rim + bend, rim + bend))
				var d := q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - bend
				if d < 0.75:         # (inside it, or on the soft edge between the two)
					continue
				var a := with.get_pixel(at.x + x, at.y + y)
				var b := bare.get_pixel(at.x + x, at.y + y)
				if maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))) > 0.02:
					n += 1
	return n
