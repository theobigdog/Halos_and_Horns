# Frame cost on weaker PCs (Dec 9 night; Ted: "my siblings were freezing and crashing a lot... make sure everything
# is as efficient as possible"). The audit on Muffy's Town (Medium) found the sun's shadows drawing 1,492 things
# (2.7M triangles; off = -27% GPU), Low still casting everything to 70 m, 738 casters under 1 m, and the walk-in
# buildings' insides (40-71k triangles each) drawn from across the map. What this does about it:
#   - the sun's shadows reach SHADOW_DIST m (Low 38, Medium 55, High 70 as before);
#   - everything the map builds ("World" in main.gd) is tuned as it enters the tree (`_tune`): a thing under SMALL m
#     across fades out past SMALL_END m, and on Low casts no sun shadow; MultiMeshes of small pieces (leaf cards,
#     tufts, edging stones, pickets) cast none on Low;
#   - a walk-in building's inside is its own mesh ("<name>Inside", `split_inside`, called by HollowBuildings.make):
#     it fades out past INSIDE_END m and casts no sun shadow on Low. The shell (walls, floors, stairs: "Mesh") is
#     never split, so a window seen from far off still shows a room, only without its furniture;
#   - a render scale (FSR 1.0 upscaling) for Settings (`settings_row`), saved as [options] render_scale.
# Left alone: anything outside "World" (props, players, disguises: a real prop and a demon copying it must look
# the same at every distance), and map pieces with a script or in the "portal" / "map_effect" groups (the shrine,
# bouncy pads, portals, effects, lamps, trails: things you look for from afar), the backdrop, and Label3D signs.
# graphics.gd calls `apply(self, quality)` at the end of its own apply(); nothing else needs calling.
# Perf.enabled = false puts every number back as it was (for measuring).
extends Node

const SHADOW_DIST := [38.0, 55.0, 70.0]   # the sun's shadow reach by quality (first guesses; was 70 on all three)
const OLD_SHADOW_DIST := 70.0
const SMALL := 1.0           # m: longest side under this is a "small" thing
const SMALL_END := 40.0      # ...which fades out from here
const SMALL_PIECE := 1.5     # m: a MultiMesh whose one piece is under this is "small pieces" (leaves, tufts, stones)
const INSIDE_END := 60.0     # a walk-in building's inside fades out from here (measured to the inside's middle; lead: 60, not 40, so a disguise by the furniture doesn't stand alone at mid range; a first guess)
const FADE := 6.0            # over this many metres (dithered, so nothing pops)
const RENDER_SCALES := [1.0, 0.85, 0.75, 0.67, 0.5]
const RENDER_NAMES := ["100% (sharpest)", "85%", "75%", "67%", "50% (fastest)"]

# A walk-in kind's inside, building space: [x from, x to, z from, z to, wall top]: the inner faces of its outer
# walls plus 5 cm (each kind's W / 2 - T, D / 2 - T; the angel school's front wall is at FZ 3.5, its portico in
# front), up to its eaves. The ruin is open to the sky: not split. Checked on renders (Dec 9): only rooms seen through windows and doors change.
const INSIDE := {
	"cottage": [-3.3, 3.3, -2.8, 2.8, 3.1], "townhouse": [-3.8, 3.8, -3.3, 3.3, 6.7], "shop": [-4.8, 4.8, -3.8, 3.8, 4.3],
	"music": [-5.3, 5.3, -4.3, 4.3, 4.4], "bakery": [-6.3, 6.3, -5.8, 5.8, 4.2], "tavern": [-4.7, 4.7, -3.7, 3.7, 6.5], "classroom": [-5.8, 5.8, -4.8, 3.3, 7.2],
	"demon_school": [-5.8, 5.8, -4.8, 4.8, 7.0], "demon_store": [-5.3, 5.3, -4.3, 4.3, 4.6], "barn": [-5.3, 5.3, -4.8, 4.8, 5.0],
	"chapel": [-3.3, 3.3, -5.8, 5.8, 4.4], "den": [-3.8, 3.8, -4.8, 4.8, 3.8],
}

static var enabled := true
static var quality := 1
static var render_scale := 1.0
static var _cfg: ConfigFile
static var _pick: OptionButton
static var _node: Node
static var _split_cache := {}   # Mesh instance id -> [outside mesh, inside mesh] (the dressings are cached per look)

var _queue: Array = []
var _flush_queued := false


# graphics.gd: after every quality change (and once at start).
static func apply(g: Node, q: int) -> void:
	quality = q
	if g.sun:
		g.sun.directional_shadow_max_distance = SHADOW_DIST[q] if enabled else OLD_SHADOW_DIST
	if _cfg != null:
		render_scale = float(_cfg.get_value("options", "render_scale", render_scale))
		if _pick != null:
			_pick.select(maxi(RENDER_SCALES.find(_nearest_scale(render_scale)), 0))
	_set_scale(g.get_viewport())
	if _node == null or not is_instance_valid(_node):
		_node = load("res://scripts/perf.gd").new()
		_node.name = "Perf"
		g.add_child(_node)
	elif _node.is_inside_tree():
		_node.call("_retune")


static func _nearest_scale(s: float) -> float:
	var best: float = RENDER_SCALES[0]
	for r: float in RENDER_SCALES:
		if absf(r - s) < absf(best - s):
			best = r
	return best


static func _set_scale(vp: Viewport) -> void:
	if vp == null:
		return
	var s := _nearest_scale(render_scale) if enabled else 1.0
	vp.scaling_3d_scale = s
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if s >= 0.999 else Viewport.SCALING_3D_MODE_FSR
	vp.fsr_sharpness = 0.2


# main.gd's Settings grid: a "Render scale" row (one line there: `Perf.settings_row(grid, _settings)`). The value
# lives in main's own settings file ([options] render_scale), so it saves whenever main saves.
static func settings_row(grid: Control, cfg: ConfigFile) -> void:
	_cfg = cfg
	var lbl := Label.new()
	lbl.text = "Render scale"
	lbl.tooltip_text = "Draws the 3D world at a lower resolution and sharpens it back up (AMD FSR 1.0).\nLower is faster on a slow graphics card; menus and text stay sharp."
	grid.add_child(lbl)
	_pick = OptionButton.new()
	for n: String in RENDER_NAMES:
		_pick.add_item(n)
	_pick.tooltip_text = lbl.tooltip_text
	_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pick.select(maxi(RENDER_SCALES.find(_nearest_scale(render_scale)), 0))
	_pick.item_selected.connect(func(i: int) -> void:
		render_scale = RENDER_SCALES[i]
		if _cfg != null:
			_cfg.set_value("options", "render_scale", render_scale)
		_set_scale(grid.get_viewport()))
	grid.add_child(_pick)


func _ready() -> void:
	get_tree().node_added.connect(_on_added)
	_retune()


func _on_added(n: Node) -> void:
	if not enabled or not (n is GeometryInstance3D):
		return
	_queue.append(n)
	if not _flush_queued:
		_flush_queued = true
		_flush.call_deferred()


func _flush() -> void:
	_flush_queued = false
	var q := _queue
	_queue = []
	for n in q:
		if is_instance_valid(n) and (n as Node).is_inside_tree():
			_tune(n as GeometryInstance3D)


# Every quality change: shadows on Low differ, so go over what the map has built.
func _retune() -> void:
	var world := get_tree().root.get_node_or_null("Main/World")
	if world == null:
		return
	for gi in world.find_children("*", "GeometryInstance3D", true, false):
		_tune(gi as GeometryInstance3D)


# The map piece a node belongs to (a child of main's "World"), or null if it isn't the map's.
static func _piece_of(n: Node) -> Node:
	var p := n
	while p != null:
		var up := p.get_parent()
		if up == null:
			return null
		if up.name == "World" and up.get_parent() != null and up.get_parent().get_parent() == up.get_tree().root:
			return p
		p = up
	return null


static func _shadow(gi: GeometryInstance3D, cast: bool) -> void:
	# (the builder's own choice is kept in a meta the first time, so going back up from Low restores it)
	if not gi.has_meta("perf_cast"):
		gi.set_meta("perf_cast", gi.cast_shadow)
	var own: int = gi.get_meta("perf_cast")
	gi.cast_shadow = own if cast or own == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _fade(gi: GeometryInstance3D, end: float) -> void:
	gi.visibility_range_end = end
	gi.visibility_range_end_margin = FADE
	gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


static func _tune(gi: GeometryInstance3D) -> void:
	if not enabled or gi is Label3D:
		return
	var piece := _piece_of(gi)
	if piece == null or piece.name == "Backdrop" or piece.get_script() != null or piece.is_in_group("portal") or piece.is_in_group("map_effect"):
		return
	if gi.has_meta("inside"):
		_shadow(gi, quality > 0)   # (_fade was set by split_inside)
		return
	if gi is MultiMeshInstance3D:
		var mm := (gi as MultiMeshInstance3D).multimesh
		if mm != null and mm.mesh != null:
			var one := mm.mesh.get_aabb().size * gi.global_transform.basis.get_scale()
			if maxf(one.x, maxf(one.y, one.z)) < SMALL_PIECE:
				_shadow(gi, quality > 0)
		return
	var box: AABB = gi.global_transform * gi.get_aabb()
	if box.size == Vector3.ZERO or maxf(box.size.x, maxf(box.size.y, box.size.z)) >= SMALL:
		return
	if gi.visibility_range_end <= 0.0:
		_fade(gi, SMALL_END)
	_shadow(gi, quality > 0)


# HollowBuildings.make: split each dressing mesh (every MeshInstance3D child but the shell "Mesh") into what is
# outside (kept in the node, same name) and what is wholly inside the outer walls ("<name>Inside", meta "inside").
# Whole triangles only, by their corners, so nothing is cut; vertices are compacted per part. ~50 ms a dressing the
# first time a kind and look is built (cached with the dressing).
static func split_inside(root: Node3D, kind: String) -> void:
	if not enabled or not INSIDE.has(kind):
		return
	var box: Array = INSIDE[kind]
	for c in root.get_children():
		if not (c is MeshInstance3D) or c.name == "Mesh" or not ((c as MeshInstance3D).mesh is ArrayMesh):
			continue
		var mi := c as MeshInstance3D
		if mi.transform != Transform3D.IDENTITY:
			continue
		var key := mi.mesh.get_instance_id()
		if not _split_cache.has(key):
			_split_cache[key] = _split(mi.mesh as ArrayMesh, box)
		var parts: Array = _split_cache[key]
		if parts[1] == null:
			continue
		var inner := MeshInstance3D.new()
		inner.name = String(mi.name) + "Inside"
		inner.mesh = parts[1]
		inner.set_meta("inside", true)
		for m in mi.get_meta_list():
			inner.set_meta(m, mi.get_meta(m))
		inner.cast_shadow = mi.cast_shadow
		inner.material_override = mi.material_override
		_fade(inner, INSIDE_END)
		if Graphics.quality <= 0:
			_shadow(inner, false)
		if parts[0] != null:
			mi.mesh = parts[0]
		else:
			mi.visible = false   # (all of it inside: keep the node, its name may be looked for)
		root.add_child(inner)


const Graphics = preload("res://scripts/graphics.gd")


static func _split(mesh: ArrayMesh, box: Array) -> Array:
	var x0: float = box[0]
	var x1: float = box[1]
	var z0: float = box[2]
	var z1: float = box[3]
	var top: float = box[4]
	var outm := ArrayMesh.new()
	var inm := ArrayMesh.new()
	for s in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			_copy_surface(mesh, s, outm)
			continue
		var arr := mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null and (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0 \
				else PackedInt32Array(range(vs.size()))
		var inside := PackedByteArray()
		inside.resize(vs.size())
		for i in vs.size():
			var p := vs[i]
			inside[i] = 1 if p.x >= x0 and p.x <= x1 and p.z >= z0 and p.z <= z1 and p.y <= top and p.y >= -0.3 else 0
		var a := PackedInt32Array()
		var b := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			var i0 := idx[t]
			var i1 := idx[t + 1]
			var i2 := idx[t + 2]
			var into := b if inside[i0] & inside[i1] & inside[i2] else a
			into.append(i0)
			into.append(i1)
			into.append(i2)
		if b.is_empty():
			_copy_surface(mesh, s, outm)
			continue
		if a.is_empty():
			_copy_surface(mesh, s, inm)
			continue
		_add_part(mesh, s, arr, vs.size(), a, outm)
		_add_part(mesh, s, arr, vs.size(), b, inm)
	return [outm if outm.get_surface_count() > 0 else null, inm if inm.get_surface_count() > 0 else null]


static func _copy_surface(mesh: ArrayMesh, s: int, into: ArrayMesh) -> void:
	into.add_surface_from_arrays(mesh.surface_get_primitive_type(s), mesh.surface_get_arrays(s), [], {}, _flags(mesh, s))
	into.surface_set_material(into.get_surface_count() - 1, mesh.surface_get_material(s))
	into.surface_set_name(into.get_surface_count() - 1, mesh.surface_get_name(s))


static func _flags(mesh: ArrayMesh, s: int) -> int:
	# (keeps the custom channels' formats; drops the bits that say which arrays are there)
	return mesh.surface_get_format(s) & ~((1 << Mesh.ARRAY_MAX) - 1)


static func _add_part(mesh: ArrayMesh, s: int, arr: Array, nv: int, ids: PackedInt32Array, into: ArrayMesh) -> void:
	var remap := PackedInt32Array()
	remap.resize(nv)
	remap.fill(-1)
	var order := PackedInt32Array()
	for k in ids.size():
		var v := ids[k]
		if remap[v] < 0:
			remap[v] = order.size()
			order.append(v)
		ids[k] = remap[v]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for c in Mesh.ARRAY_MAX:
		if c != Mesh.ARRAY_INDEX and arr[c] != null:
			out[c] = _pick_from(arr[c], order, nv)
	out[Mesh.ARRAY_INDEX] = ids
	into.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, _flags(mesh, s))
	into.surface_set_material(into.get_surface_count() - 1, mesh.surface_get_material(s))
	into.surface_set_name(into.get_surface_count() - 1, mesh.surface_get_name(s))


static func _pick_from(src, order: PackedInt32Array, nv: int):
	var n := order.size()
	if src is PackedVector3Array or src is PackedVector2Array or src is PackedColorArray:
		var o = src.duplicate()
		o.resize(n)
		for k in n:
			o[k] = src[order[k]]
		return o
	# flat arrays (tangents, custom channels, bones, weights): so many values a vertex
	var per: int = src.size() / maxi(nv, 1)
	var o2 = src.duplicate()
	o2.resize(n * per)
	for k in n:
		var from := order[k] * per
		for j in per:
			o2[k * per + j] = src[from + j]
	return o2
