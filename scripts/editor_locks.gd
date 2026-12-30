# Creative's lock marks (Ted, Dec 15: "For any piece, or group that is locked, can we add a very transparent 'lock'
# symbol hovering in the middle of the structure/prop/group's box? The checkbox is small and hard to find... I have a
# feeling that locking is going to be VERY frequent in maps so it would be nice to have the checkbox stand out a little
# more too").
#
# One MultiMesh of camera-facing quads with a padlock drawn in its shader (maths, no texture): a mark at the middle of
# each SELECTED locked piece's box (Ted, Dec 15, after seeing them: "I only want them to show up when you have the item
# selected"), and ONE mark for a selected group whose pieces are all locked, at the middle of the group's box (a group
# only partly locked shows its selected locked pieces one by one). Nothing selected, no marks. Drawn over everything (no
# depth test: a mark sits inside its own wall, and would only fight it), faint, fainter far off. Its size follows the
# box, kept between a readable size and a share of the view on screen.
# Rebuilt only after `dirty` is set (editor.gd: pieces made, any change, remote edits, undo) or the selection changes,
# and at most every REBUILD_EVERY seconds: never per frame. It lives under Creative's root, so it is hidden in test play
# and never exists in a round. The marks read only the piece key "locked" (building together already shares it).
# The inspector's Locked row (`make_row`, `show_row`) and its padlock pictures (`icon`) are here too.
extends MultiMeshInstance3D

const REBUILD_EVERY := 0.12
const SIZE_SHARE := 0.22         # a mark's half-size: this share of its box's middle measurement...
const SIZE_MIN := 0.16           # ...between these (metres; first guesses)
const SIZE_MAX := 0.8
const ROW_EDGE := 4              # the Locked row's border while locked (the covers' is thinner: Cover.EDGE)

var ed                           # the editor (editor.gd)
var dirty := true
var marks := []                  # [middle, half size, emphasised] per mark (headless keeps no MultiMesh data: tests read this)
var _wait := 0.0
var _sel_sig := 0

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

// INSTANCE_CUSTOM: the mark's middle (xyz, world) and half-size in metres (w; negative = part of the selection).
uniform float alpha_near = 0.24;   // how solid a mark is close by (blended in linear light: reads stronger than it sounds)...
uniform float alpha_far = 0.10;    // ...and far off
uniform float fade_from = 25.0;
uniform float fade_to = 120.0;
uniform float min_share = 0.024;   // never smaller on screen than this share of its distance (stays readable far off)
uniform float max_share = 0.12;    // never bigger than this (a big building's mark doesn't fill the view close up)
varying float v_a;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	vec3 vc = (VIEW_MATRIX * vec4(c.xyz, 1.0)).xyz;
	float d = length(vc);
	float s = clamp(abs(c.w), d * min_share, max(d * max_share, d * min_share));
	VERTEX = vc + vec3(VERTEX.xy * s, 0.0);
	v_a = mix(alpha_near, alpha_far, smoothstep(fade_from, fade_to, d)) * (c.w < 0.0 ? 1.7 : 1.0);
	v_a *= smoothstep(1.5, 6.0, d);   // (right up against it, it fades away rather than fill the view)
}

float rbox(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0) * 1.08;
	// body, shackle (closed), keyhole: the same shapes as `_shape` below
	float body = rbox(p - vec2(0.0, -0.30), vec2(0.64, 0.50), 0.16);
	vec2 q = p - vec2(0.0, 0.26);
	float arc = q.y > 0.0 ? abs(length(q) - 0.40) - 0.12 : 9.0;
	float legs = min(seg(p, vec2(-0.40, 0.26), vec2(-0.40, 0.10)), seg(p, vec2(0.40, 0.26), vec2(0.40, 0.10))) - 0.12;
	float shackle = min(arc, legs);
	float hole = min(length(p - vec2(0.0, -0.20)) - 0.12, rbox(p - vec2(0.0, -0.42), vec2(0.05, 0.18), 0.02));
	float shape = min(body, shackle);
	float aa = max(fwidth(shape), 1e-4);
	float cov_out = clamp(0.5 - (shape - 0.09) / aa, 0.0, 1.0);
	float cov = clamp(0.5 - shape / aa, 0.0, 1.0);
	float cov_body = clamp(0.5 - body / aa, 0.0, 1.0);
	vec3 dark = vec3(0.06, 0.045, 0.02);
	vec3 gold = mix(vec3(0.95, 0.70, 0.22), vec3(1.0, 0.88, 0.45), smoothstep(-0.8, 0.2, p.y));
	vec3 steel = vec3(0.90, 0.91, 0.95);
	vec3 col = mix(steel, gold, cov_body);
	col = mix(col, dark, clamp(0.5 - (abs(body) - 0.035) / aa, 0.0, 1.0) * clamp(0.5 - shackle / aa, 0.0, 1.0) * 0.8);
	col = mix(col, dark, clamp(0.5 - hole / aa, 0.0, 1.0) * cov_body);
	col = mix(dark, col, cov);
	float a = mix(cov_out * 0.7, 1.0, cov);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ALPHA = a * v_a;
}
"""

static var _material: ShaderMaterial
static var _icons := {}


func _init() -> void:
	name = "LockMarks"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))   # (the shader places the quads itself)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	mm.mesh = quad
	multimesh = mm
	if _material == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		_material = ShaderMaterial.new()
		_material.shader = sh
		_material.render_priority = 9   # (under the selection lines and pull tabs)
	material_override = _material


func _process(delta: float) -> void:
	if ed == null or not is_visible_in_tree():
		return
	_wait -= delta
	var sig: int = hash([ed.selected, ed.members])
	if sig != _sel_sig:
		_sel_sig = sig
		dirty = true
	if dirty and _wait <= 0.0:
		rebuild()


# Every mark again, from the map as it is now.
func rebuild() -> void:
	dirty = false
	_wait = REBUILD_EVERY
	marks.clear()
	var pieces: Array = ed.map.get("pieces", [])
	var chosen := {}
	if ed.selected >= 0:
		chosen[ed.selected] = true
	for m in ed.members:
		chosen[m] = true
	# groups: locked only when every piece in them is
	var groups := {}   # group id -> [all locked, AABB, any box yet, emphasised]
	for i in pieces.size():
		var g = pieces[i].get("group")
		if g == null:
			continue
		var e: Array = groups.get(g, [true, AABB(), false, false])
		if pieces[i].get("locked", false) != true:
			e[0] = false
		groups[g] = e
	for i in pieces.size():
		var p: Dictionary = pieces[i]
		if p.get("locked", false) != true:
			continue
		var box := _box(i)
		if box.size == Vector3.ZERO and box.position == Vector3.ZERO:
			continue   # (no node yet)
		var g = p.get("group")
		if g != null and groups[g][0]:
			var e: Array = groups[g]
			e[1] = box if not e[2] else (e[1] as AABB).merge(box)
			e[2] = true
			e[3] = e[3] or chosen.has(i)
			continue
		if chosen.has(i):
			_add(box, true)
	for g in groups:
		var e: Array = groups[g]
		if e[0] and e[2] and e[3]:
			_add(e[1], true)
	var mm := multimesh
	mm.instance_count = 0
	mm.instance_count = marks.size()
	for k in marks.size():
		var mk: Array = marks[k]
		var at: Vector3 = mk[0]
		mm.set_instance_transform(k, Transform3D(Basis(), at))
		mm.set_instance_custom_data(k, Color(at.x, at.y, at.z, -mk[1] if mk[2] else mk[1]))


func _box(i: int) -> AABB:
	if i >= ed.nodes.size() or not is_instance_valid(ed.nodes[i]):
		return AABB()
	var b: AABB = ed._world_box(i)
	if b.size == Vector3.ZERO:
		var at: Vector3 = (ed.nodes[i] as Node3D).global_position
		return AABB(at - Vector3(0.25, 0.0, 0.25), Vector3(0.5, 0.5, 0.5))
	return b


func _add(box: AABB, emphasised: bool) -> void:
	var s := [box.size.x, box.size.y, box.size.z]
	s.sort()
	marks.append([box.get_center(), clampf(float(s[1]) * SIZE_SHARE, SIZE_MIN, SIZE_MAX), emphasised])


# ---- the inspector's Locked row ----

# [the row (a PanelContainer), its CheckBox]. The box's own tick is a padlock, shut or open.
static func make_row(toggle: Callable) -> Array:
	var panel := PanelContainer.new()
	panel.name = "LockRow"
	var cb := CheckBox.new()
	cb.name = "Locked"
	cb.text = "Lock in place  (K)"
	cb.focus_mode = Control.FOCUS_NONE
	cb.tooltip_text = "For building: a locked piece can't be moved, turned, resized or deleted by accident until you unlock it (K, or click here). A faint padlock floats over it in Creative. It changes nothing in a round: a locked prop still falls and gets knocked about. To keep a prop where it is during a round, tick Fixed in place."
	cb.add_theme_font_size_override("font_size", 19)
	for st in ["checked", "checked_disabled"]:
		cb.add_theme_icon_override(st, icon(30, true))
	for st in ["unchecked", "unchecked_disabled"]:
		cb.add_theme_icon_override(st, icon(30, false))
	cb.add_theme_constant_override("h_separation", 8)
	cb.toggled.connect(toggle)
	panel.add_child(cb)
	show_row(panel, cb, 0, 1)
	return [panel, cb]


# The row as the selection is: `n` of `total` selected pieces locked.
static func show_row(panel: PanelContainer, cb: CheckBox, n: int, total: int) -> void:
	cb.set_pressed_no_signal(n > 0)
	if n == 0:
		cb.text = "Lock in place  (K)"
	elif n < total:
		cb.text = "Locked: %d of %d  (K)" % [n, total]
	else:
		cb.text = "Locked in place  (K)"
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	sb.expand_margin_left = Cover.SIDE
	sb.expand_margin_right = Cover.SIDE
	if n > 0:
		sb.bg_color = Color(0.32, 0.22, 0.04, 0.9)
		sb.border_color = Color(1.0, 0.8, 0.3)
		sb.set_border_width_all(ROW_EDGE)
		for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			cb.add_theme_color_override(fc, Color(1.0, 0.9, 0.55))
	else:
		sb.bg_color = Color(0.12, 0.12, 0.15, 0.75)
		sb.border_color = Color(0.62, 0.62, 0.68, 0.6)
		sb.set_border_width_all(1)
		for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			cb.remove_theme_color_override(fc)
	panel.add_theme_stylebox_override("panel", sb)


# A padlock picture `px` square: shut and gold, or open and pale.
static func icon(px: int, shut: bool) -> ImageTexture:
	var key := "%d:%s" % [px, shut]
	if _icons.has(key):
		return _icons[key]
	var img := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	var aa := 2.0 * 1.08 / px
	for y in px:
		for x in px:
			var p := Vector2((x + 0.5) / px - 0.5, -((y + 0.5) / px - 0.5)) * 2.0 * 1.08
			img.set_pixel(x, y, _shape(p, not shut, aa))
	var tex := ImageTexture.create_from_image(img)
	_icons[key] = tex
	return tex


static func _rbox(p: Vector2, b: Vector2, r: float) -> float:
	var q := p.abs() - b + Vector2(r, r)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r


static func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var pa := p - a
	var ba := b - a
	return (pa - ba * clampf(pa.dot(ba) / ba.dot(ba), 0.0, 1.0)).length()


# The padlock's colour at `p` (-1..1, y up): the shader's shapes, open = the shackle lifted out of the body on one side.
static func _shape(p: Vector2, open: bool, aa: float) -> Color:
	var sy := 0.40 if open else 0.26
	var body := _rbox(p - Vector2(0.0, -0.30), Vector2(0.64, 0.50), 0.16)
	var q := p - Vector2(0.0, sy)
	var arc := absf(q.length() - 0.40) - 0.12 if q.y > 0.0 else 9.0
	var legs := minf(_seg(p, Vector2(-0.40, sy), Vector2(-0.40, 0.10)), _seg(p, Vector2(0.40, sy), Vector2(0.40, 0.42 if open else 0.10))) - 0.12
	var shackle := minf(arc, legs)
	var hole := minf((p - Vector2(0.0, -0.20)).length() - 0.12, _rbox(p - Vector2(0.0, -0.42), Vector2(0.05, 0.18), 0.02))
	var shape := minf(body, shackle)
	var cov := func(d: float) -> float: return clampf(0.5 - d / aa, 0.0, 1.0)
	var dark := Color(0.06, 0.045, 0.02)
	var top := smoothstep(-0.8, 0.2, p.y)
	var fill := Color(0.95, 0.70, 0.22).lerp(Color(1.0, 0.88, 0.45), top) if not open else Color(0.62, 0.64, 0.7).lerp(Color(0.86, 0.87, 0.92), top)
	var steel := Color(0.9, 0.91, 0.95)
	var cb: float = cov.call(body)
	var col := steel.lerp(fill, cb)
	col = col.lerp(dark, cov.call(absf(body) - 0.035) * cov.call(shackle) * 0.8)
	col = col.lerp(dark, cov.call(hole) * cb)
	var c: float = cov.call(shape)
	col = dark.lerp(col, c)
	col.a = lerpf(cov.call(shape - 0.09) * 0.85, 1.0, c)
	return col


# ---- padlocks over the settings a lock blocks (Ted, RL 27 note 8, Dec 19-20: "can you add the same padlock overlay
# over every setting that you cannot adjust while the lock is also selected. It would need to be faint enough so you
# could still see through it... For things that have an x, y, z, a rectangular box with the padlock overlay in the very
# center of the box... try to minimize how many of the images there are"). `wrap(content)` puts a see-through box
# over `content` (one over all three x/y/z rows, one over the buttons a lock stops, one over a prop's size), shown by
# `show(on)`; it takes the clicks while shown, so nothing under it changes by accident.

class Cover extends Control:
	const HAZE := Color(1.0, 0.8, 0.3, 0.2)
	const EDGE := 2          # (the Locked row's own edge is ROW_EDGE)
	const SIDE := 6.0        # (drawn this much past its rows each side, into the panel's margin; the Locked row too)
	var on := false

	func _init() -> void:
		name = "LockCover"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		tooltip_text = "Locked in place: untick \"Locked in place (K)\" at the top (or press K) to change these"
		visible = false

	func show_lock(v: bool) -> void:
		on = v
		visible = v
		mouse_filter = Control.MOUSE_FILTER_STOP if v else Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow_individual(SIDE, 1.0, SIDE, 1.0)   # (its edge clear of the labels)
		var sb := StyleBoxFlat.new()
		# (a hazy fill in the lock's own yellow, "so we can easily see what all is highlighted", and an edge thicker
		# than it was but well under the Locked row's own: Ted, Dec 20)
		sb.bg_color = HAZE
		sb.border_color = Color(1.0, 0.8, 0.3, 0.8)
		sb.set_border_width_all(EDGE)
		sb.set_corner_radius_all(5)
		draw_style_box(sb, r)
		var px := clampf(minf(r.size.y * 0.55, r.size.x * 0.3), 18.0, 44.0)
		var tex: Texture2D = EditorLocksIcons.get_icon(roundi(px))
		draw_texture_rect(tex, Rect2(r.get_center() - Vector2(px, px) * 0.5, Vector2(px, px)), false, Color(1, 1, 1, 0.5))


# (Cover can't reach the outer script's statics by name before it has loaded: this hands it the icon)
class EditorLocksIcons:
	static func get_icon(px: int) -> Texture2D:
		return load("res://scripts/editor_locks.gd").icon(px, true)


# `content` with a Cover over it (a PanelContainer stacks its children in the same rectangle). Returns [wrapper, cover].
static func wrap(content: Control) -> Array:
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	holder.add_child(content)
	var cover := Cover.new()
	holder.add_child(cover)
	return [holder, cover]
