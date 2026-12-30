# The colors one can give the parts of the opera house (choir_pieces.gd) and the chairs that stand in it: a piece's "color", any at all
# (Creative's Color row). One color for a piece: whatever is peacock green on it, cloth or paint, and where nothing is, what it is mostly
# painted or papered with. Ivory, gilt, wood, stone, brass and iron stay what they are, and so does whatever tells a hatch or a vent from the
# wall round it. So a whole room can be given one color at once.
# The bare stools and benches too, and the signs: painted wood keeps its grain, its dirt and its worn edges. On a sign the board or the paper
# changes, and lettering that could no longer be read on it gets darker or paler until it can; frames, screws and chains stay.
#
# Every surface here has its color in its mesh, so another color is another mesh and nothing else: the same shapes, shaders and materials,
# and two pieces of one color share both. A piece without a color is not touched at all.
#   a "building" piece   HollowBuildings.ChoirPieces.paint(node, kind, look, color): main.gd and editor.gd (whatever has a label() here)
#   a prop               its kind "<type>^rrggbb" (prop_library.gd with_color): whoever copies it is the same color everywhere
#   a model              the medieval street's signs and its coach only (has_model): Models.tint hands their meshes over; color_row in village_signs.gd
#                        and village_coach.gd says what changes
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
# a shade of one of those comes out as the same shade of the new color, next to its own. (No list: the whole bucket. Bucket "": every mesh.)
# (A number for a list: whatever has that alpha. A color: the whole bucket, each as far from the new color as it was from that one.)
# A sign has more: {bucket: [its lettering's colors there]} (alpha under 1: only with that alpha; no list: all of it), and how near a shade must be.
const WALLS := {
	0: ["Velvet color", PEACOCK, {"ch_train": [PEACOCK], "mr_lustro": [DEEP]}],
	1: ["Wall color", Color(0.075, 0.295, 0.36), {"mr_lustro": [Color(0.075, 0.295, 0.36), Color(0.14, 0.34, 0.40), DEEP], "mr_plaster": [DEEP]}],
	2: ["Wall color", GRAY, {"ch_brick": [GRAY, Color(0.07, 0.2, 0.225)], "mr_plaster": [GRAY], "mr_paint": [CASING]}],
	3: ["Felt color", Color(0.7, 0.55, 0.34), {"ch_quilt": [Color(0.7, 0.55, 0.34)]}],
	4: ["Velvet color", PEACOCK, {"ch_train": [PEACOCK]}],
	5: ["Wallpaper color", Color(0.20, 0.47, 0.46), {"ch_stripe": [Color(0.20, 0.47, 0.46)]}],
	6: ["Wall color", Color(0.72, 0.66, 0.57), {"w_brick": [Color(0.72, 0.66, 0.57)], "mr_plaster": [Color(0.66, 0.61, 0.53)]}],
	7: ["Paint color", SAGE, {"ch_boards": [SAGE], "mr_paint": [Color(0.52, 0.61, 0.54)], "mr_plaster": [SAGE]}],
	8: ["Velvet color", PEACOCK, {"ch_train": [PEACOCK], "mr_lustro": [DEEP]}],   # (green only where it stands high, or wide)
	9: ["Wall color", Color(0.075, 0.295, 0.36), {"mr_lustro": [Color(0.075, 0.295, 0.36), Color(0.14, 0.34, 0.40), DEEP], "mr_plaster": [DEEP]}],
	10: ["Wall color", GRAY, {"ch_brick": [GRAY], "mr_plaster": [GRAY], "mr_paint": [CASING]}],
}
const WALLED := ["choir_wall", "choir_opening", "choir_hatch", "choir_vent"]
const PIECES := {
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
	"choir_curtain": ["Curtain color", CLOTH, {"w_velvet": [CLOTH, Color(0.055, 0.467, 0.49)], "ch_plume": [CLOTH], "mr_paint": [CLOTH]}],
	"choir_drape": ["Drape color", Color(0.028, 0.15, 0.135), {"w_velvet": [Color(0.028, 0.15, 0.135)]}],
	"choir_runner": ["Carpet color", CLOTH, {"ch_carpet": [CLOTH]}],
	"choir_doors": ["Door color", Color(0.035, 0.235, 0.26), {"mr_paint": [Color(0.035, 0.235, 0.26), Color(0.06, 0.32, 0.35)]}],
	"choir_organ": ["Panel color", ORGAN, {"co_lustro": [ORGAN, Color(0.03, 0.22, 0.25)], "co_paint": [ORGAN], "co_night": [Color(0.03, 0.25, 0.29), Color(0.07, 0.28, 0.32)], "w_velvet": [ORGAN]}],
	"choir_keys": ["Cushion and panels", ORGAN, {"w_velvet": [ORGAN], "co_lustro": [ORGAN, Color(0.03, 0.22, 0.25)]}],
	"ceiling_enamel": ["Shade color", Color(0.035, 0.335, 0.35), {"enamel": [Color(0.035, 0.335, 0.35)]}],   # (ceiling_lamps.gd: its white inside and dark rim stay)
}
const COACH := "village/wagon_coach"
# The signs. (The lawn signs', the lost property's and the museum's labels are in _sign.)
const GILT := Color(0.93, 0.70, 0.32, 0.15)         # museum_room.gd's; in a sign's gilt only the letters, stars and wings have this alpha
const PALE_GILT := Color(0.9454, 0.766, 0.4696, 0.15)   # (lightened by 0.22: on walnut)
const PAPER := Color(0.93, 0.88, 0.76)
const INKS := [Color(0.055, 0.115, 0.12), Color(0.03, 0.27, 0.29), Color(0.42, 0.25, 0.09)]
const PANEL := ["Enamel color", Color(0.03, 0.30, 0.33), {"x_enamel": []}, {"mr_gilt": [GILT]}]
const BOARD := ["Board color", Color(0.18, 0.0972, 0.0612), {"mr_wood": [Color(0.18, 0.0972, 0.0612)]}, {"mr_gilt": [PALE_GILT, GILT]}]
const BILL := ["Paper color", PAPER, {"mr_plaster": [PAPER]}, {"mr_plaster": INKS}]
const MU_BLUE := Color(0.07, 0.135, 0.30)
const MU_CREAM := Color(0.92, 0.87, 0.75)
const MU_RED := Color(0.50, 0.055, 0.075)
const MU_WING := ["Board color", MU_BLUE, {"mt_paint": [MU_BLUE]}, {"mt_brass": []}]
const MU_PLAIN := ["Board color", MU_CREAM, {"mt_paint": [MU_CREAM]}, {"mt_paint": [MU_BLUE, MU_RED]}]
const HW_NIGHT := Color(0.13, 0.215, 0.32)
const HW_CREAM := Color(0.93, 0.88, 0.77)
const HW_INK := Color(0.12, 0.19, 0.28)
const HW_ROOM := ["Enamel color", HW_NIGHT, {"x_enamel": [HW_NIGHT]}, {"x_lacquer": [HW_CREAM, Color(0.97, 0.84, 0.53)]}]
const TN_PAPER := Color(0.92, 0.90, 0.83)
const TN_DARK := ["Board color", Color(0.24, 0.23, 0.22), {"": [Color(0.24, 0.23, 0.22)]}, {"": [TN_PAPER]}, 0.03]
const TN_RUST := ["Board color", Color(0.66, 0.24, 0.10), {"": [Color(0.66, 0.24, 0.10)]}, {"": [TN_PAPER]}, 0.03]
const SIGNS := {
	"choir_sign": [PANEL, BILL, BILL, BILL, PANEL, PANEL, PANEL, PANEL, PANEL, PANEL, PANEL, BOARD, BOARD, BOARD, BOARD, BOARD, PANEL, BOARD, BILL],
	"mu_sign": [["Board color", MU_BLUE, {"mt_paint": [MU_BLUE]}, {"mt_paint": [MU_CREAM, Color(0.72, 0.10, 0.07)]}], MU_PLAIN, MU_PLAIN,
			["Board color", MU_RED, {"mt_paint": [MU_RED]}, {"mt_paint": [MU_CREAM], "mt_brass": []}], MU_WING, MU_WING, MU_WING, MU_WING, MU_WING, MU_PLAIN, MU_PLAIN],
	"hw_sign": [["Enamel color", HW_NIGHT, {"x_enamel": [HW_NIGHT]}, {"x_gilt": [Color(0.93, 0.70, 0.32, 0.12)], "x_lacquer": [Color(0.97, 0.84, 0.53)]}], HW_ROOM, HW_ROOM, HW_ROOM, HW_ROOM, HW_ROOM,
			["Enamel color", HW_CREAM, {"x_enamel": [HW_CREAM]}, {"x_lacquer": [HW_INK, Color(0.50, 0.30, 0.07)]}], HW_ROOM, HW_ROOM,
			["Enamel color", Color(0.72, 0.18, 0.12), {"x_enamel": [Color(0.72, 0.18, 0.12)]}, {"x_lacquer": [HW_CREAM]}],   # (the bar across its head)
			["Enamel color", HW_NIGHT, {"x_enamel": [HW_NIGHT]}, {"x_lacquer": [HW_CREAM]}], ["Enamel color", HW_CREAM, {"x_enamel": [HW_CREAM]}, {"x_lacquer": [HW_INK]}]],
	"wd_sign": [[], ["Slate color", Color(0.13, 0.14, 0.145), {"w_slate": []}, {"x_lacquer": []}], ["Enamel color", Color(0.10, 0.24, 0.43), {"x_enamel": [Color(0.10, 0.24, 0.43)]}, {"x_enamel": [Color(0.92, 0.94, 0.95)], "x_lacquer": []}],
			["Enamel color", Color(0.43, 0.07, 0.06), {"x_enamel": [Color(0.43, 0.07, 0.06)]}, {"x_enamel": [Color(0.96, 0.90, 0.76)], "x_lacquer": []}]],   # (the neon one: none)
	"tn_sign": [["Poster color", Color(0.23, 0.42, 0.46), {"": [Color(0.23, 0.42, 0.46)]}, {"": [TN_PAPER, Color(0.98, 0.78, 0.30)]}, 0.03], [], TN_DARK, TN_DARK,
			["Paper color", TN_PAPER, {"": [TN_PAPER]}, {"": [Color(0.13, 0.14, 0.17), Color(0.75, 0.20, 0.10)]}, 0.03], TN_RUST, TN_DARK, TN_DARK, TN_DARK, TN_DARK, TN_RUST],   # (pictures and mottos: none)
}
# The chairs, stools and benches that are props.
const PROPS := {
	"choir_chair": ["Cushion color", Color(0.03, 0.275, 0.3), {"w_velvet": [Color(0.03, 0.275, 0.3)]}],
	"rocking_chair": ["Cushion color", Color(0.64, 0.17, 0.14), {"h_cloth": []}],
	"med_throne": ["Leather color", Color(0.50, 0.08, 0.07), {"x_leather": []}],
	"furniture/chair_stool": ["Cushion color", Color(0.37, 0.61, 0.80), {"h_cloth": []}],
	"dungeon/stool": ["Wood color", Color(0.553, 0.392, 0.255), {"x_oak": []}],
	"bench": ["Wood color", Color(0.549, 0.337, 0.188), {"": [Color(0.549, 0.337, 0.188)]}],
	"halloween/bench": ["Wood color", Color(0.498, 0.40, 0.31), {"wood": []}],
	"furniture/chair_stool_wood": ["Wood color", Color(0.627, 0.408, 0.243), {"h_wood": []}],
	"restaurant/chair_stool": ["Seat color", Color(0.929, 0.439, 0.118), {"x_vinyl": [Color(0.929, 0.439, 0.118)]}],
	"city/bench": ["Wood color", Color(0.557, 0.369, 0.20), {"": [Color(0.557, 0.369, 0.20)]}],
	"sport_court_bench": ["Wood color", Color(0.722, 0.533, 0.333), {"x_stave": []}],
}
const NEAR := 0.07        # how far a color may be from one in the lists, its lightest part put at 1, to count as a shade of it
const KEPT := 400         # meshes kept ready
const READ := 4.0         # lettering stays as it is with this much contrast to the new color round it (1 none, 21 black on white), or as much as it had
const CLEAR := 7.0        # lettering that has to change gets this much, or the most there is (at 4 it looks washed out in the sun)

static var _made := {}    # [the plain mesh, its row's name, color] -> [that mesh, the colored one]
static var _order := []
static var _guard := Mutex.new()   # (main.gd makes pieces on a worker too)


static func has_model(id: String) -> bool:
	return id.begins_with("village/sign_") or id == COACH


static func _row(kind: String, look := 0) -> Array:
	var one := "%s#%d" % [kind, look]
	if PIECES.has(one):
		return PIECES[one]
	if kind in WALLED:
		return WALLS.get(look, [])
	if has_model(kind):
		return load("res://scripts/village_coach.gd").color_row() if kind == COACH else load("res://scripts/village_signs.gd").color_row(kind)
	return _sign(kind, look) if kind in ["choir_sign", "mu_sign", "hw_sign", "wd_sign", "tn_sign", "sale_sign", "lf_sign", "mu_label"] else PIECES.get(kind, PROPS.get(kind, []))


static func _sign(kind: String, look: int) -> Array:
	match kind:
		"sale_sign":   # [name, lines, board, ink, second ink, arrow]
			var all: Array = load("res://scripts/everything_must_go_pieces.gd").SIGNS
			var t: Array = all[clampi(look, 0, all.size() - 1)]
			return ["Board color", t[2], {"": [t[2]]}, {"": [t[3], t[4]]}, 0.03]
		"lf_sign":
			var all: Array = load("res://scripts/lost_racks.gd").PAINTS
			return ["Paint color", all[clampi(look, 0, all.size() - 1)], {"lf_lacquer": []}, {"lf_lacquer_small": []}]
		"mu_label":
			var card := Color(0.94, 0.9025, 0.8125) if look % 3 == 0 else Color(0.94, 0.935, 0.915)
			return ["Card color", card, {"mt_ink": [card]}, {"mt_ink": [Color(0.20, 0.20, 0.24), Color(0.07, 0.095, 0.19), MU_RED, Color(0.16, 0.22, 0.37)]}, 0.03]
	var looks: Array = SIGNS[kind]
	return looks[look] if look >= 0 and look < looks.size() else []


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
	paint_parts(root.find_children("*", "MeshInstance3D", true, false), kind, look, color)


static func paint_parts(parts: Array, kind: String, look: int, color: Color) -> void:
	var r := _row(kind, look)
	if r.is_empty():
		return
	var inks: Dictionary = r[3] if r.size() > 3 else {}
	var buckets: Array = r[2].keys()
	buckets.append_array(inks.keys().filter(func(b: String) -> bool: return not r[2].has(b)))
	for mi: MeshInstance3D in parts:
		for b: String in buckets:   # (choir_pieces.gd names a part after its bucket, the props' scripts "m_<bucket>")
			if mi.mesh is ArrayMesh and (mi.name == b.to_pascal_case() or String(mi.name).ends_with(b)):
				mi.mesh = _mesh(mi.mesh, "%s %d %s" % [kind, look, b], r, b, color)
				break


static func _mesh(from: ArrayMesh, what: String, row: Array, bucket: String, color: Color) -> ArrayMesh:
	var key := [from, what, color.to_html(false)]
	_guard.lock()
	var had: Array = _made.get(key, [])
	_guard.unlock()
	if not had.is_empty():
		return had[1]
	var out := ArrayMesh.new()
	var changed := false
	for s in from.get_surface_count():
		var arr := from.surface_get_arrays(s)
		if arr[Mesh.ARRAY_COLOR] != null:
			var was: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			arr[Mesh.ARRAY_COLOR] = _shades(was.duplicate(), row, bucket, color)
			changed = changed or arr[Mesh.ARRAY_COLOR] != was
		out.add_surface_from_arrays(from.surface_get_primitive_type(s), arr, [], {}, from.surface_get_format(s) & ~((1 << Mesh.ARRAY_MAX) - 1))
		out.surface_set_material(s, from.surface_get_material(s))
	out.shadow_mesh = from.shadow_mesh
	if not changed:   # (a part with none of it: the iron under a bench)
		out = from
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


static func _shades(cols: PackedColorArray, row: Array, bucket: String, color: Color) -> PackedColorArray:
	var which = row[2].get(bucket)
	var inks = row[3].get(bucket) if row.size() > 3 else null
	var near: float = row[4] if row.size() > 4 else NEAR
	var top := _top(row[1])
	var was := {}   # (a mesh has a handful of colors, each thousands of times)
	for i in cols.size():
		var c := cols[i]
		if not was.has(c):
			var t := _top(c)
			was[c] = c
			if inks != null and (inks.is_empty() or inks.any(func(k: Color) -> bool: return _is(c, k))):
				was[c] = readable(c, row[1], color)
			elif which is float:
				if absf(c.a - which) < 0.006:
					was[c] = _new(color, t / top, c.a)
			elif which is Color:
				was[c] = Color(minf(color.r * c.r / which.r, 1.0), minf(color.g * c.g / which.g, 1.0), minf(color.b * c.b / which.b, 1.0), c.a)
			elif which != null and which.is_empty():
				was[c] = _new(color, t / top, c.a)
			elif which != null:
				for w: Color in which:
					if near < NEAR:   # (a mesh keeps 8 bits of each)
						w = Color8(roundi(w.r * 255.0), roundi(w.g * 255.0), roundi(w.b * 255.0))
					var wt := _top(w)
					if t > wt * 0.2 and t < wt * 1.4 and maxf(absf(c.r / t - w.r / wt), maxf(absf(c.g / t - w.g / wt), absf(c.b / t - w.b / wt))) < near:
						was[c] = _new(color, t / top, c.a)
						break
		cols[i] = was[c]
	return cols


static func _is(c: Color, k: Color) -> bool:
	return absf(c.r - k.r) < 0.006 and absf(c.g - k.g) < 0.006 and absf(c.b - k.b) < 0.006 and (k.a >= 1.0 or absf(c.a - k.a) < 0.02)


# Lettering of color `c`, made for a board of color `own`, on one of color `to`: itself if it can be read there, else that much darker or paler.
static func readable(c: Color, own_color: Color, to: Color) -> Color:
	var need := minf(READ, contrast(c, own_color))
	if contrast(c, to) >= need - 0.01:
		return c
	var ends := [Color(0, 0, 0, c.a), Color(1, 1, 1, c.a)]
	if c.get_luminance() > to.get_luminance():
		ends.reverse()   # (paler if it was the paler one, as long as that is enough)
	var end: Color = ends[0] if contrast(ends[0], to) >= READ else ends[1]
	for i in range(1, 20):
		var got := c.lerp(end, i / 20.0)
		if contrast(got, to) >= CLEAR:
			return got
	return end


static func contrast(a: Color, b: Color) -> float:
	var x := _light(a)
	var y := _light(b)
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)


static func _light(c: Color) -> float:
	var l := c.srgb_to_linear()
	return l.r * 0.2126 + l.g * 0.7152 + l.b * 0.0722


static func _new(color: Color, k: float, a: float) -> Color:
	return Color(minf(color.r * k, 1.0), minf(color.g * k, 1.0), minf(color.b * k, 1.0), a)


static func _top(c: Color) -> float:
	return maxf(maxf(c.r, c.g), maxf(c.b, 0.001))
