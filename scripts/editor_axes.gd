# Creative's direction lines (Dec 24: "add the 3 directional coloring scheme that the center of the map uses"): from a
# piece's own point (the one its position numbers tell, and that it turns round) a short red line toward its +X, a green
# one toward its +Y and a blue one toward its +Z. They belong to the piece: turned with it. The middle of the map has the
# same three, drawn by the same code.
#
# Shown on every selected piece, and with the View menu's "Direction lines on every piece" (`everywhere`) on all of them.
# One MultiMesh for the lot, drawn over everything (no depth test) and at the same width on screen from any distance, with a
# dark edge so they read on snow as on soot. Their length follows the piece's box between LEAST and MOST (the map's middle
# has MOST); a selected piece's are never shorter than a share of the view.
# Made again only when `dirty` is set (editor._locks_changed: pieces made, any change, other builders' edits, undo) or the
# selection changes, at most every REBUILD_EVERY seconds; in between only what the mouse is dragging is followed. It hangs
# under Creative's root: hidden in test play, and never in a round.
extends MultiMeshInstance3D

const REBUILD_EVERY := 0.1
const SHARE := 0.55              # a line's length: this share of the longest side of its piece's box...
const LEAST := 0.3               # ...between these (meters; first guesses)
const MOST := 2.0

var ed                           # the editor (editor.gd)
var dirty := true
var everywhere := false
var rows := []                   # [piece (-1: the middle of the map), where, length, selected] per mark (headless keeps no MultiMesh data: tests read this)
var _chosen := []                # the places in `rows` of what is selected
var _wait := 0.0
var _sel_sig := 0

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

// VERTEX: the way of its line (its own +X, +Y or +Z). UV: how far along (0, 1), and which side (-1, 1). UV2.x: 1 the dark
// edge, 0 the line itself. INSTANCE_CUSTOM.x: 1 for the selected ones.
uniform float thick = 0.0036;       // a line's width, as a share of the picture's height (selected; first guesses)...
uniform float thick_rest = 0.0026;  // ...the others'
uniform float edge = 0.0011;        // the dark edge round it
uniform float min_share = 0.055;    // a selected piece's lines are never shorter than this share of their distance
varying float v_side;               // across the line, in pixels from its middle
varying float v_half;               // half its width in pixels

void vertex() {
	vec3 o = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 way = (MODELVIEW_MATRIX * vec4(VERTEX, 0.0)).xyz;
	float sel = INSTANCE_CUSTOM.x;
	float len = max(length(way), 0.0001);
	vec3 dir = way / len;
	len = max(len, length(o) * min_share * sel);
	float px = 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);   // (a pixel's size, one meter off)
	float rim = edge * UV2.x;
	vec3 at = o + dir * len * UV.x;
	float per = max(-at.z, 0.05) * px;                              // (a pixel's size here)
	at += dir * (UV.x * 2.0 - 1.0) * rim * VIEWPORT_SIZE.y * per;
	vec3 out_way = cross(dir, at);
	float ol = length(out_way);
	out_way = ol > 0.0001 ? out_way / ol : vec3(1.0, 0.0, 0.0);
	v_half = max((mix(thick_rest, thick, sel) * 0.5 + rim) * VIEWPORT_SIZE.y, 0.75);
	v_side = (v_half + 1.0) * UV.y;                                 // (a pixel more, to fade out in)
	VERTEX = at + out_way * v_side * per;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(v_half - abs(v_side) + 0.5, 0.0, 1.0) * mix(1.0, 0.6, UV2.x);
}
"""

static var _material: ShaderMaterial
static var _mesh: ArrayMesh


func _init() -> void:
	name = "DirectionLines"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))   # (a selected one's lines are drawn longer than they are)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _lines()
	multimesh = mm
	if _material == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		_material = ShaderMaterial.new()
		_material.shader = sh
		_material.render_priority = 9   # (under the box round a selection and its pull tabs)
	material_override = _material


# The three lines, 1 long: their dark edges first, so none lies over another line where the three meet.
static func _lines() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var colors: Dictionary = load("res://scripts/editor.gd").AXIS_COLORS
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for dark in [1.0, 0.0]:
		for a in [["x", Vector3.RIGHT], ["y", Vector3.UP], ["z", Vector3.BACK]]:
			for c in [Vector2(0, -1), Vector2(1, -1), Vector2(1, 1), Vector2(0, -1), Vector2(1, 1), Vector2(0, 1)]:
				st.set_color(Color(0.004, 0.004, 0.006) if dark > 0.5 else colors[a[0]])
				st.set_uv(c)
				st.set_uv2(Vector2(dark, 0.0))
				st.add_vertex(a[1])
	_mesh = st.commit()
	return _mesh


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
	elif ed.drag != "" or ed.outline.pulling:
		_follow()


# All of them again, from the pieces as they stand now.
func rebuild() -> void:
	dirty = false
	_wait = REBUILD_EVERY
	rows = [[-1, Transform3D.IDENTITY, MOST, false]]
	_chosen.clear()
	var count: int = mini(ed.map.get("pieces", []).size(), ed.nodes.size())
	var chosen := {}
	for i: int in [ed.selected] + ed.members:
		if i >= 0 and i < count and not chosen.has(i):
			chosen[i] = true
			_chosen.append(rows.size())
			rows.append(_row(i, true))
	if everywhere:
		for i in count:
			if not chosen.has(i):
				rows.append(_row(i, false))
	var data := PackedFloat32Array()
	data.resize(rows.size() * 16)
	var k := 0
	for r: Array in rows:
		var b: Basis = (r[1] as Transform3D).basis * float(r[2])
		var o: Vector3 = r[1].origin
		data[k] = b.x.x
		data[k + 1] = b.y.x
		data[k + 2] = b.z.x
		data[k + 3] = o.x
		data[k + 4] = b.x.y
		data[k + 5] = b.y.y
		data[k + 6] = b.z.y
		data[k + 7] = o.y
		data[k + 8] = b.x.z
		data[k + 9] = b.y.z
		data[k + 10] = b.z.z
		data[k + 11] = o.z
		data[k + 12] = 1.0 if r[3] else 0.0
		k += 16
	if multimesh.instance_count != rows.size():
		multimesh.instance_count = rows.size()
	multimesh.buffer = data


# What is selected is being dragged, turned or pulled: only its own lines move.
func _follow() -> void:
	for k: int in _chosen:
		if k >= rows.size() or int(rows[k][0]) >= ed.nodes.size():
			dirty = true
			return
		var r := _row(rows[k][0], true)
		if r != rows[k]:
			rows[k] = r
			multimesh.set_instance_transform(k, Transform3D((r[1] as Transform3D).basis * float(r[2]), r[1].origin))


func _row(i: int, sel: bool) -> Array:
	var n = ed.nodes[i]
	if not is_instance_valid(n):
		return [i, Transform3D.IDENTITY, 0.0, sel]   # (nothing there to mark)
	return [i, (n as Node3D).transform.orthonormalized(), length_for(ed._boxes.get(i, AABB(Vector3.ZERO, Vector3.ONE))), sel]


static func length_for(box: AABB) -> float:
	return clampf(box.get_longest_axis_size() * SHARE, LEAST, MOST)
