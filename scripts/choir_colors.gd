# The colors one can give the parts of the opera house (choir_pieces.gd) and the chairs that stand in it: a piece's "color", any at all
# (Creative's Color row). One color for a piece: whatever is peacock green on it, cloth or paint, and where nothing is, what it is mostly
# painted or papered with. Ivory, gilt, wood, stone, brass and iron stay what they are, and so does whatever tells a hatch or a vent from the
# wall round it. So a whole room can be given one color at once.
#
# Every surface here has its color in its mesh, so another color is another mesh and nothing else: the same shapes, shaders and materials,
# and two pieces of one color share both. A piece without a color is not touched at all.
#   a "building" piece   HollowBuildings.ChoirPieces.paint(node, color): main.gd and editor.gd
#   a prop               its kind "<type>^rrggbb" (prop_library.gd with_color): whoever copies it is the same color everywhere
extends RefCounted

const PEACOCK := Color(0.035, 0.31, 0.375)
const DEEP := Color(0.03, 0.19, 0.24)
const IVORY := Color(0.9, 0.85, 0.74)
const GRAY := Color(0.68, 0.655, 0.58)
const SAGE := Color(0.46, 0.56, 0.48)
const CLOTH := Color(0.03, 0.30, 0.33)
const CASING := Color(0.09, 0.245, 0.255)
const ORGAN := Color(0.045, 0.36, 0.39)

# Kind (or "kind#look", which goes first) -> [what the Color row is called, its own color, {bucket: [which colors there change]}]. Whatever is
# a shade of one of those comes out as the same shade of the new color, next to its own. (No list: the whole bucket.)
const WALLS := {
	0: ["Velvet color", PEACOCK, {"ch_train": [PEACOCK], "mr_lustro": [DEEP]}],
	1: ["Wall color", Color(0.075, 0.295, 0.36), {"mr_lustro": [Color(0.075, 0.295, 0.36), Color(0.14, 0.34, 0.40), DEEP], "mr_plaster": [DEEP]}],
	2: ["Wall color", GRAY, {"ch_brick": [GRAY, Color(0.07, 0.2, 0.225)], "mr_plaster": [GRAY], "mr_paint": [CASING]}],
	3: ["Felt color", Color(0.7, 0.55, 0.34), {"ch_quilt": [Color(0.7, 0.55, 0.34)]}],
	4: ["Velvet color", PEACOCK, {"ch_train": [PEACOCK]}],
	5: ["Wallpaper color", Color(0.20, 0.47, 0.46), {"ch_stripe": [Color(0.20, 0.47, 0.46)]}],
	6: ["Wall color", Color(0.72, 0.66, 0.57), {"w_brick": [Color(0.72, 0.66, 0.57)], "mr_plaster": [Color(0.66, 0.61, 0.53)]}],
	7: ["Paint color", SAGE, {"ch_boards": [SAGE], "mr_paint": [Color(0.52, 0.61, 0.54)], "mr_plaster": [SAGE]}],
	8: ["Velvet color", PEACOCK, {"ch_train": [PEACOCK]}],
	9: ["Wall color", Color(0.075, 0.295, 0.36), {"mr_lustro": [Color(0.075, 0.295, 0.36), Color(0.14, 0.34, 0.40)], "mr_plaster": [DEEP]}],
	10: ["Wall color", GRAY, {"ch_brick": [GRAY], "mr_plaster": [GRAY], "mr_paint": [CASING]}],
}
const WALLED := ["choir_wall", "choir_opening", "choir_hatch", "choir_vent"]
const PIECES := {
	"choir_opening#0": ["Panel color", PEACOCK, {"mr_lustro": [DEEP]}],   # (no velvet beside a doorway or a vent)
	"choir_vent#0": ["Panel color", PEACOCK, {"mr_lustro": [DEEP]}],
	"choir_opening#8": [],
	"choir_vent#8": [],
	"choir_ceiling": ["Ceiling color", Color(0.89, 0.85, 0.76), {"mr_plaster": [IVORY]}],
	"choir_dome": ["Velvet color", PEACOCK, {"ch_train": [PEACOCK]}],   # (its four ovals; the painted sky stays)
	"choir_column": ["Column color", Color(0.89, 0.84, 0.74), {"mr_pillar": [IVORY, DEEP]}],
	"choir_balcony": ["Velvet color", PEACOCK, {"w_velvet": [PEACOCK], "ch_plume": [PEACOCK], "ch_carpet": [Color(0.03, 0.24, 0.26)]}],
	"choir_stair#0": ["Carpet and panels", PEACOCK, {"w_velvet": [PEACOCK], "mr_lustro": [DEEP]}],
	"choir_stair#1": ["Carpet and panels", PEACOCK, {"w_velvet": [PEACOCK], "mr_lustro": [DEEP]}],
	"choir_stair#3": ["Paint color", Color(0.93, 0.90, 0.83), {"mr_paint": [Color(0.93, 0.90, 0.83)]}],
	"choir_stair#4": ["Felt color", PEACOCK, {"ch_quilt": [PEACOCK]}],
	"choir_stage": ["Podium color", CLOTH, {"ch_plume": [CLOTH], "ch_quilt": [CLOTH], "ch_carpet": [CLOTH], "mr_lustro": [CLOTH]}],
	"choir_pit": ["Velvet color", CLOTH, {"w_velvet": [CLOTH], "ch_plume": [CLOTH]}],
	"choir_seats": ["Seat color", CLOTH, {"ch_plume": [CLOTH], "ch_quilt": [CLOTH]}],
	"choir_curtain": ["Curtain color", CLOTH, {"w_velvet": [CLOTH], "ch_plume": [CLOTH], "mr_paint": [CLOTH]}],
	"choir_drape": ["Drape color", Color(0.028, 0.15, 0.135), {"w_velvet": [Color(0.028, 0.15, 0.135)]}],
	"choir_runner": ["Carpet color", CLOTH, {"ch_carpet": [CLOTH]}],
	"choir_doors": ["Door color", Color(0.035, 0.235, 0.26), {"mr_paint": [Color(0.035, 0.235, 0.26), Color(0.06, 0.32, 0.35)]}],
	"choir_organ": ["Panel color", ORGAN, {"co_lustro": [ORGAN, Color(0.03, 0.22, 0.25)], "co_paint": [ORGAN], "co_night": [Color(0.03, 0.25, 0.29), Color(0.07, 0.28, 0.32)], "w_velvet": [ORGAN]}],
	"choir_keys": ["Cushion and panels", ORGAN, {"w_velvet": [ORGAN], "co_lustro": [ORGAN, Color(0.03, 0.22, 0.25)]}],
}
# The chairs that are props.
const PROPS := {
	"choir_chair": ["Cushion color", Color(0.03, 0.275, 0.3), {"w_velvet": [Color(0.03, 0.275, 0.3)]}],
	"rocking_chair": ["Cushion color", Color(0.64, 0.17, 0.14), {"h_cloth": []}],
	"med_throne": ["Leather color", Color(0.50, 0.08, 0.07), {"x_leather": []}],
	"furniture/chair_stool": ["Cushion color", Color(0.37, 0.61, 0.80), {"h_cloth": []}],
}
const NEAR := 0.07        # how far a color may be from one in the lists, its lightest part put at 1, to count as a shade of it
const KEPT := 400         # meshes kept ready

static var _made := {}    # [the plain mesh, its row's name, color] -> [that mesh, the colored one]
static var _order := []
static var _guard := Mutex.new()   # (main.gd makes pieces on a worker too)


static func _row(kind: String, look := 0) -> Array:
	var one := "%s#%d" % [kind, look]
	if PIECES.has(one):
		return PIECES[one]
	return WALLS.get(look, []) if kind in WALLED else PIECES.get(kind, PROPS.get(kind, []))


# What the Color row is called ("": it has none).
static func label(kind: String, look := 0) -> String:
	var r := _row(kind, look)
	return "" if r.is_empty() else r[0]


# What it is without one (Creative's picker starts there).
static func own(kind: String, look := 0) -> Color:
	var r := _row(kind, look)
	return Color.WHITE if r.is_empty() else r[1]


# "#rrggbb" of whatever a map says, "" if that is no color.
static func clean(c) -> String:
	return "#" + Color.html(c).to_html(false) if typeof(c) == TYPE_STRING and Color.html_is_valid(c) else ""


static func paint(root: Node3D, kind: String, look: int, color: Color) -> void:
	var r := _row(kind, look)
	if r.is_empty():
		return
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for b: String in r[2]:   # (choir_pieces.gd names a part after its bucket, the props' scripts "m_<bucket>")
			if mi.name == b.to_pascal_case() or String(mi.name).ends_with(b):
				mi.mesh = _mesh(mi.mesh, "%s %d %s" % [kind, look, b], r[2][b], r[1], color)


static func _mesh(from: ArrayMesh, what: String, which: Array, own_color: Color, color: Color) -> ArrayMesh:
	var key := [from, what, color.to_html(false)]
	_guard.lock()
	var had: Array = _made.get(key, [])
	_guard.unlock()
	if not had.is_empty():
		return had[1]
	var out := ArrayMesh.new()
	for s in from.get_surface_count():
		var arr := from.surface_get_arrays(s)
		if arr[Mesh.ARRAY_COLOR] != null:
			arr[Mesh.ARRAY_COLOR] = _shades(arr[Mesh.ARRAY_COLOR], which, own_color, color)
		out.add_surface_from_arrays(from.surface_get_primitive_type(s), arr, [], {}, from.surface_get_format(s) & ~((1 << Mesh.ARRAY_MAX) - 1))
		out.surface_set_material(s, from.surface_get_material(s))
	_guard.lock()
	if _made.has(key):   # (the other thread was quicker)
		out = _made[key][1]
	else:
		_made[key] = [from, out]
		_order.append(key)
		if _order.size() > KEPT:
			_made.erase(_order.pop_front())
	_guard.unlock()
	return out


static func _shades(cols: PackedColorArray, which: Array, own_color: Color, color: Color) -> PackedColorArray:
	var top := _top(own_color)
	var was := {}   # (a mesh has a handful of colors, each thousands of times)
	for i in cols.size():
		var c := cols[i]
		if not was.has(c):
			var t := _top(c)
			was[c] = c if not which.is_empty() else _new(color, t / top, c.a)
			for w: Color in which:
				var wt := _top(w)
				if t > wt * 0.2 and t < wt * 1.4 and maxf(absf(c.r / t - w.r / wt), maxf(absf(c.g / t - w.g / wt), absf(c.b / t - w.b / wt))) < NEAR:
					was[c] = _new(color, t / top, c.a)
					break
		cols[i] = was[c]
	return cols


static func _new(color: Color, k: float, a: float) -> Color:
	return Color(minf(color.r * k, 1.0), minf(color.g * k, 1.0), minf(color.b * k, 1.0), a)


static func _top(c: Color) -> float:
	return maxf(maxf(c.r, c.g), maxf(c.b, 0.001))
