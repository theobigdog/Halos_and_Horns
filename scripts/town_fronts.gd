# The town buildings' front doors and shop signs (Ted, Dec 3: "the doors are the last remnants of poor resolution...
# a few different doors/styles would be cool"; the handles "looked kinda flimsy... exterior doors to nice buildings";
# the shops' blank signs: "the ones on the doors [could be] hours of operation... for the windows, text boxes that
# are justified to match curvature/lines of the signs").
#
# Every KayKit town building (A-H) has one front door facing +z. cut() finds it in the mesh (its knob first, then
# the faces in the knob's plane round it), folds the old door's faces away and records the opening. dress() puts a
# hand-built door in the opening as a child of the building's mesh, in the style the map piece asks for ("style",
# Creative's Style row), and for the three shops (A, E, G) the card hanging inside the door ("hours") and lettering
# on the shop window ("sign", "letters"). Nothing here collides (collision is the building's own, from the gltf).
#
# Built in metres, at true size even when the building is stretched (`per`: metres per mesh unit along each axis).
extends RefCounted

const SHOPS := ["A", "E", "G"]
const HOUSE_STYLES := ["Panelled door", "Half-glazed door", "Glass shop door", "Boarded door"]
const SHOP_STYLES := ["Glass shop door", "Half-glazed door", "Panelled door", "Boarded door"]
# Each building's own door paint (shops: the frame), so the row of them isn't all one orange.
const PAINT := {"A": Color(0.55, 0.24, 0.12), "B": Color(0.42, 0.09, 0.1), "C": Color(0.11, 0.27, 0.18),
		"D": Color(0.1, 0.17, 0.3), "E": Color(0.3, 0.33, 0.36), "F": Color(0.72, 0.33, 0.16),
		"G": Color(0.86, 0.84, 0.79), "H": Color(0.07, 0.07, 0.08)}
# The card hanging inside a shop door: label, then its lines ("|" between), then whether it's printed red.
const HOURS := [["No card", "", false], ["OPEN", "OPEN", true], ["CLOSED", "CLOSED", true],
		["Open 9 - 5, Mon - Sat", "Open 9 - 5|Mon - Sat", false], ["Open 24 hours", "Open|24 hours", false],
		["Back in 5 minutes", "Back in|5 minutes", false], ["Open 7 days, 8am - 10pm", "Open 7 days|8am - 10pm", false],
		["Sorry, we're closed", "Sorry,|we're closed", true], ["Come in, we're open!", "Come in,|we're open!", false]]
const HOURS_FOR := {"A": 3, "E": 1, "G": 5}
const SIGN_MAX := 18
const SIGN_FOR := {"A": "Halo Florist", "E": "Pitchfork Deli", "G": "Cloud Nine Books"}
# Lettering: [label, face colour, outline colour, bold, slant, narrower, capitals, gilded]
const LETTERS := [["Gold leaf", Color(0.86, 0.66, 0.26), Color(0.12, 0.07, 0.03), 0.0, 0.0, 1.0, false, true],
		["Bold white", Color(0.96, 0.95, 0.92), Color(0.08, 0.08, 0.09), 1.0, 0.0, 1.0, false, false],
		["Red italic", Color(0.74, 0.12, 0.09), Color(0.97, 0.92, 0.8), 0.5, 0.24, 1.0, false, false],
		["Tall black capitals", Color(0.06, 0.06, 0.07), Color(0.95, 0.9, 0.78), 0.4, 0.0, 0.74, true, false]]
# Where each shop's window lettering goes, mesh units: [centre x, centre y, z of the face it's on, width, height,
# arch]. The arch bends the line: y drops by arch * x^2 either side of the middle (A's cream banner is bowed like
# that; G's is gilt lettering arched across the top of the glass, as old shop windows had). E: one on each red band.
const SIGN_SPOTS := {"A": [[0.2, 0.468, 0.5555, 0.36, 0.05, 0.8]],
		"E": [[-0.6, 0.2965, 0.5425, 0.5, 0.042, 0.0], [0.655, 0.2965, 0.5425, 0.39, 0.042, 0.0]],
		"G": [[-0.53, 0.575, 0.5425, 0.38, 0.036, 0.9]]}

# Set by Models.set_style before a map piece is built (and {} after): its "style", "hours", "sign", "letters".
static var piece := {}


static func letter(id: String) -> String:
	if not id.begins_with("city/building_"):
		return ""
	return id.trim_prefix("city/building_").substr(0, 1)


static func is_town(id: String) -> bool:
	return letter(id) != "" and id.ends_with("_withoutBase")


static func is_shop(id: String) -> bool:
	return is_town(id) and letter(id) in SHOPS


static func styles(id: String) -> Array:
	if not is_town(id):
		return []
	return SHOP_STYLES if is_shop(id) else HOUSE_STYLES


static func default_hours(id: String) -> int:
	return HOURS_FOR.get(letter(id), 0)


static func default_sign(id: String) -> String:
	return SIGN_FOR.get(letter(id), "")


static func hours_names() -> Array:
	return HOURS.map(func(h): return h[0])


static func letter_names() -> Array:
	return LETTERS.map(func(l): return l[0])


# What a map's "sign" may hold: printable characters, at most SIGN_MAX ("|" splits E's two windows).
static func clean_sign(s: String) -> String:
	var out := ""
	for ch in s:
		var c := ch.unicode_at(0)
		if c >= 32 and c != 127 and not ch in ["\\", "{", "}"]:
			out += ch
	return out.strip_edges().substr(0, SIGN_MAX)


# ---------------- finding the old door ----------------

# The old door: the knob (a small rounded lump, 24+ triangles, 5-20 cm, about as deep as wide; door_handle.gd's
# test), then every face in the door's opening, from the door's face to 3.5 cm (mesh units) in front of it, inside
# the box of the front-facing faces in the knob's plane round it. Those are folded away. `found` gets, for each
# door, {"knob": AABB, "door": AABB} in mesh space. `metres`: per mesh unit at the model's own size.
static func cut(arrays: Array, metres: float, found: Array) -> void:
	var knobs := []
	load("res://scripts/door_handle.gd").cut(arrays, metres, knobs)
	if knobs.is_empty():
		return
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for knob: AABB in knobs:
		var plane := knob.position.z
		var kx := knob.get_center().x
		var box := AABB()
		var got := false
		for t in index.size() / 3:
			var a := verts[index[t * 3]]
			var b := verts[index[t * 3 + 1]]
			var c := verts[index[t * 3 + 2]]
			var n := (c - a).cross(b - a)   # (Godot's front faces wind clockwise)
			if n.length() < 1e-9 or n.normalized().z < 0.95:
				continue
			var mid := (a + b + c) / 3.0
			if absf(mid.z - plane) > 0.004 or absf(mid.x - kx) > 0.16 or mid.y > 0.75 or mid.y < 0.05:
				continue
			var bb := AABB(a, Vector3.ZERO).expand(b).expand(c)
			box = bb if not got else box.merge(bb)
			got = true
		if not got:
			continue
		var lo := Vector3(box.position.x + 0.0008, box.position.y + 0.0008, plane - 0.002)
		var hi := Vector3(box.end.x - 0.0008, box.end.y - 0.0008, plane + 0.035)
		for t in index.size() / 3:
			var mid := (verts[index[t * 3]] + verts[index[t * 3 + 1]] + verts[index[t * 3 + 2]]) / 3.0
			if mid.x > lo.x and mid.x < hi.x and mid.y > lo.y and mid.y < hi.y and mid.z > lo.z and mid.z < hi.z:
				index[t * 3 + 1] = index[t * 3]
				index[t * 3 + 2] = index[t * 3]
		box.position.z = plane
		box.size.z = 0.0
		found.append({"knob": knob, "door": box})
	arrays[Mesh.ARRAY_INDEX] = index


# ---------------- dressing ----------------

# The new door (and a shop's card and lettering) for one door found by cut(), as one node to hang on the
# building's mesh. `id` the model, `per` metres per mesh unit along each axis as the piece stands.
static func dress(id: String, found: Dictionary, per: Vector3) -> Node3D:
	var l := letter(id)
	var root := Node3D.new()
	root.name = "Fronts"
	root.set_meta("extra", true)   # (Models.tint leaves it alone: a building's colour is for its walls)
	root.set_meta("no_collide", true)
	var door: AABB = found["door"]
	var w := door.size.x * per.x
	var h := door.size.y * per.y
	var names := styles(id)
	var si := clampi(int(piece.get("style", 0)), 0, names.size() - 1)
	var kind: String = names[si]
	var hours := clampi(int(piece.get("hours", HOURS_FOR.get(l, 0))), 0, HOURS.size() - 1) if is_shop(id) else 0
	var dn := MeshInstance3D.new()
	dn.name = "Door"
	var holder := Node3D.new()
	holder.position = Vector3(door.get_center().x, door.position.y, door.position.z)
	holder.scale = Vector3(1.0 / per.x, 1.0 / per.y, 1.0 / per.z)
	root.add_child(holder)
	for part in _door(kind, w, h, PAINT.get(l, PAINT["F"]), hours if kind == "Glass shop door" else 0):
		holder.add_child(part)
	if is_shop(id):
		var text := clean_sign(str(piece.get("sign", SIGN_FOR.get(l, ""))))
		var style := clampi(int(piece.get("letters", 0)), 0, LETTERS.size() - 1)
		var spots: Array = SIGN_SPOTS.get(l, [])
		var halves := text.split("|")
		for i in spots.size():
			var t: String = halves[mini(i, halves.size() - 1)].strip_edges() if halves.size() > 1 else text.replace("|", " ")
			if t == "":
				continue
			var s: Array = spots[i]
			var lm := _lettering(t, style, s, per)
			if lm != null:
				lm.name = "Lettering%d" % i
				lm.position = Vector3(s[0], s[1], s[2])
				lm.scale = Vector3(1.0 / per.x, 1.0 / per.y, 1.0 / per.z)
				root.add_child(lm)
	return root


# ---------------- materials ----------------

static var _mats := {}


static func _mat(kind: String) -> Material:
	if _mats.has(kind):
		return _mats[kind]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	match kind:
		"paint":
			m.roughness = 0.4
			m.metallic_specular = 0.6
		"wood":
			m.roughness = 0.62
		"brass":
			m.metallic = 0.85
			m.roughness = 0.26
		"iron":
			m.metallic = 0.55
			m.roughness = 0.58
		"glass":
			m.roughness = 0.16
			m.metallic_specular = 0.75
		"card":
			m.roughness = 0.85
		"gilt":
			m.metallic = 0.9
			m.roughness = 0.24
		"letters":
			m.roughness = 0.5
	_mats[kind] = m
	return m


# ---------------- the doors ----------------

static var _doors := {}


# A door `w` x `h` (metres), standing on y = 0, its face in z = 0 (the old door's face; the leaf goes 3 cm back
# into the wall and its mouldings 1.6 cm forward), hinged on -x, the handle on +x. One MeshInstance3D per surface.
static func _door(kind: String, w: float, h: float, paint: Color, hours: int) -> Array:
	var key := "%s|%.3f|%.3f|%s|%d" % [kind, w, h, paint.to_html(), hours]
	if not _doors.has(key):
		var KP = load("res://scripts/kitchen_parts.gd")
		var b := {}
		for k in ["paint", "brass", "iron", "glass", "card", "wood"]:
			b[k] = KP.begin()
		match kind:
			"Panelled door":
				_panelled(b, w, h, paint, false)
			"Half-glazed door":
				_panelled(b, w, h, paint, true)
			"Glass shop door":
				_shop(b, w, h, paint, hours)
			_:
				_boarded(b, w, h, paint)
		var CP = load("res://scripts/classic_props.gd")
		var meshes := []
		for k in b:
			var st: SurfaceTool = b[k]
			var m: ArrayMesh = CP._end(st, true)
			if m.get_surface_count() > 0:
				meshes.append([k, m])
		_doors[key] = meshes
	var out := []
	for km in _doors[key]:
		var mi := MeshInstance3D.new()
		mi.name = "Door_" + km[0]
		mi.mesh = km[1]
		mi.material_override = _mat(km[0])
		mi.set_meta("no_collide", true)
		mi.set_meta("no_grime", km[0] in ["glass", "brass", "card"])
		out.append(mi)
	return out


static func _box(st: SurfaceTool, x0: float, y0: float, x1: float, y1: float, z0: float, z1: float, col: Color) -> void:
	load("res://scripts/kitchen_parts.gd").hbox(st, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), col)


const GLASS := Color(0.07, 0.085, 0.095)


# A pane of glass x0..x1, y0..y1 between z0 and z1, with two pale diagonal glints on its face (as the shop windows have).
static func _pane(st: SurfaceTool, x0: float, y0: float, x1: float, y1: float, z0: float, z1: float) -> void:
	_box(st, x0, y0, x1, y1, z0, z1, GLASS)
	var CP = load("res://scripts/classic_props.gd")
	var w := x1 - x0
	var slope := 0.8   # (a glint runs up to the right: x - y * slope is constant along it)
	for band in [[0.18, 0.09, 0.07], [0.42, 0.035, 0.045]]:   # [where across, width, strength]
		var c0: float = x0 + w * band[0] - y0 * slope
		var c1: float = c0 + w * band[1] * 2.0
		var poly := [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]
		poly = _clip(poly, c0, slope, true)
		poly = _clip(poly, c1, slope, false)
		if poly.size() < 3:
			continue
		var col := GLASS.lerp(Color(0.75, 0.8, 0.85), band[2])
		for i in range(1, poly.size() - 1):
			CP._tri(st, Vector3(poly[0].x, poly[0].y, z1 + 0.001), Vector3(poly[i].x, poly[i].y, z1 + 0.001),
					Vector3(poly[i + 1].x, poly[i + 1].y, z1 + 0.001), col, Vector3.BACK)


# The part of a convex polygon on one side of the line x - y * slope = c (keep_above: x - y * slope >= c).
static func _clip(poly: Array, c: float, slope: float, keep_above: bool) -> Array:
	var out := []
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var da := (a.x - a.y * slope - c) * (1.0 if keep_above else -1.0)
		var db := (b.x - b.y * slope - c) * (1.0 if keep_above else -1.0)
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


# A raised and fielded panel in the opening x0..x1, y0..y1 (the leaf's face at z = 0): a bevel rising from the
# opening's edge to a flat field 9 mm proud.
static func _field(st: SurfaceTool, x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
	var CP = load("res://scripts/classic_props.gd")
	var bev := minf(0.035, minf(x1 - x0, y1 - y0) * 0.3)
	var o := [Vector3(x0, y0, 0.001), Vector3(x1, y0, 0.001), Vector3(x1, y1, 0.001), Vector3(x0, y1, 0.001)]
	var i := [Vector3(x0 + bev, y0 + bev, 0.009), Vector3(x1 - bev, y0 + bev, 0.009), Vector3(x1 - bev, y1 - bev, 0.009), Vector3(x0 + bev, y1 - bev, 0.009)]
	var KP = load("res://scripts/kitchen_parts.gd")
	for k in 4:
		var j := (k + 1) % 4
		var out: Vector3 = ((i[k] + i[j]) * 0.5 - (o[k] + o[j]) * 0.5).cross(o[j] - o[k]).normalized()
		if out.z < 0.0:
			out = -out
		KP.grp(st)
		var shade := col.darkened(0.06 if k == 0 else (0.0 if k == 2 else 0.03))
		CP._tri(st, o[k], o[j], i[j], shade, out)
		CP._tri(st, o[k], i[j], i[k], shade, out)
	KP.grp(st)
	CP._tri(st, i[0], i[1], i[2], col, Vector3.BACK)
	CP._tri(st, i[0], i[2], i[3], col, Vector3.BACK)
	KP.grp0(st)


# Six-panel (or half-glazed: four lights over two panels), heavy brass furniture: a lever on a long backplate,
# a letter plate in the lock rail and (six-panel) a ring knocker.
static func _panelled(b: Dictionary, w: float, h: float, paint: Color, glazed: bool) -> void:
	var st: SurfaceTool = b["paint"]
	var x0 := -w * 0.5
	var x1 := w * 0.5
	var lock_y0 := h * 0.45 + 0.085
	if glazed:   # (the leaf steps back behind the glass, or it would hide it)
		_box(st, x0, 0.0, x1, lock_y0, -0.03, 0.0, paint.darkened(0.08))
		_box(st, x0, lock_y0, x1, h, -0.03, -0.014, paint.darkened(0.08))
	else:
		_box(st, x0, 0.0, x1, h, -0.03, 0.0, paint.darkened(0.08))   # the leaf behind the panels
	var stile := clampf(w * 0.16, 0.09, 0.14)
	var top := 0.12
	var bottom := 0.21
	var lock_y := h * 0.45
	var lock := 0.17
	var mun := stile * 0.75
	for xs in [[x0, x0 + stile], [x1 - stile, x1]]:
		_box(st, xs[0], 0.0, xs[1], h, -0.001, 0.016, paint)
	_box(st, x0 + stile, h - top, x1 - stile, h, -0.001, 0.016, paint)
	_box(st, x0 + stile, 0.0, x1 - stile, bottom, -0.001, 0.016, paint)
	_box(st, x0 + stile, lock_y - lock * 0.5, x1 - stile, lock_y + lock * 0.5, -0.001, 0.016, paint)
	var ix0 := x0 + stile
	var ix1 := x1 - stile
	var mx0 := -mun * 0.5
	var mx1 := mun * 0.5
	# below the lock rail: two tall panels either side of a muntin
	_box(st, mx0, bottom, mx1, lock_y - lock * 0.5, -0.001, 0.016, paint)
	_field(st, ix0, bottom, mx0, lock_y - lock * 0.5, paint)
	_field(st, mx1, bottom, ix1, lock_y - lock * 0.5, paint)
	var up0 := lock_y + lock * 0.5
	var up1 := h - top
	if glazed:
		# four lights: putty-coloured glazing bars, the glass a little back
		var gl: SurfaceTool = b["glass"]
		_pane(gl, ix0, up0, ix1, up1, -0.012, -0.004)
		var bar := 0.028
		_box(st, -bar * 0.5, up0, bar * 0.5, up1, -0.006, 0.012, paint)
		_box(st, ix0, (up0 + up1) * 0.5 - bar * 0.5, ix1, (up0 + up1) * 0.5 + bar * 0.5, -0.006, 0.012, paint)
		# a bead round the glass
		for e in [[ix0, up0, ix1, up0 + 0.012], [ix0, up1 - 0.012, ix1, up1], [ix0, up0, ix0 + 0.012, up1], [ix1 - 0.012, up0, ix1, up1]]:
			_box(st, e[0], e[1], e[2], e[3], -0.006, 0.006, paint.lightened(0.04))
	else:
		# a short frieze panel pair and the two upper panels
		var fr := up1 - (up1 - up0) * 0.3
		_box(st, ix0, fr - 0.05, ix1, fr + 0.05, -0.001, 0.016, paint)
		_box(st, mx0, up0, mx1, up1, -0.001, 0.016, paint)
		_field(st, ix0, up0, mx0, fr - 0.05, paint)
		_field(st, mx1, up0, ix1, fr - 0.05, paint)
		_field(st, ix0, fr + 0.05, mx0, up1, paint)
		_field(st, mx1, fr + 0.05, ix1, up1, paint)
		_knocker(b["brass"], Vector3(0.0, fr, 0.016))
	_letter_plate(b["brass"], b["iron"], Vector3(0.0, lock_y, 0.016))
	_lever(b["brass"], b["iron"], Vector3(x1 - stile * 0.5, 1.02, 0.016))


# A glazed shop door: narrow stiles, deep bottom rail with a brass kick plate, a long pull bar, and the card.
static func _shop(b: Dictionary, w: float, h: float, paint: Color, hours: int) -> void:
	var st: SurfaceTool = b["paint"]
	var x0 := -w * 0.5
	var x1 := w * 0.5
	var stile := 0.085
	var top := 0.1
	var bottom := 0.26
	_box(st, x0, 0.0, x0 + stile, h, -0.02, 0.014, paint)
	_box(st, x1 - stile, 0.0, x1, h, -0.02, 0.014, paint)
	_box(st, x0 + stile, h - top, x1 - stile, h, -0.02, 0.014, paint)
	_box(st, x0 + stile, 0.0, x1 - stile, bottom, -0.02, 0.014, paint)
	for e in [[x0 + stile, bottom, x0 + stile + 0.014, h - top], [x1 - stile - 0.014, bottom, x1 - stile, h - top],
			[x0 + stile, h - top - 0.014, x1 - stile, h - top], [x0 + stile, bottom, x1 - stile, bottom + 0.014]]:
		_box(st, e[0], e[1], e[2], e[3], -0.01, 0.007, paint.lightened(0.05))   # glazing bead
	_pane(b["glass"], x0 + stile, bottom, x1 - stile, h - top, -0.012, -0.006)
	var KP = load("res://scripts/kitchen_parts.gd")
	# the kick plate across the bottom rail, its screws
	KP.sb(b["brass"], Vector3(0.0, 0.11, 0.0165), Vector3(w - 0.03, 0.18, 0.005), 0.002, Color(0.78, 0.6, 0.3))
	for sx in [-1.0, 1.0]:
		for sy in [0.035, 0.185]:
			KP.blob(b["iron"], Vector3(sx * (w * 0.5 - 0.04), sy, 0.0195), Vector3(0.005, 0.005, 0.002), Color(0.35, 0.28, 0.16))
	# the pull bar: 2.5 cm brass on two stand-offs, down the handle side
	var px := x1 - stile * 0.5
	for y in [0.82, 1.28]:
		KP.into(b["brass"], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(px, y, 0.014)), func(t: SurfaceTool):
			KP.lathe(t, [[0.0, 0.0, Color(0.8, 0.62, 0.3)], [0.016, 0.0], [0.016, 0.006], [0.009, 0.012], [0.009, 0.062], [0.0, 0.062]], Vector3.ZERO, 16))
	KP.tube(b["brass"], [Vector3(px, 0.72, 0.082), Vector3(px, 1.38, 0.082)], 0.0125, Color(0.8, 0.62, 0.3), 16)
	for y in [0.72, 1.38]:
		KP.blob(b["brass"], Vector3(px, y, 0.082), Vector3(0.0135, 0.0135, 0.0135), Color(0.8, 0.62, 0.3))
	# a lock with its escutcheon under the bar
	_escutcheon(b["brass"], b["iron"], Vector3(px, 0.6, 0.014))
	if hours > 0:
		_card(b, Vector3(-0.02, 1.47, -0.002), HOURS[hours][1], HOURS[hours][2])   # (on the glass, so it shows)


# Ledged boards with black strap hinges, a ring pull and a thumb latch.
static func _boarded(b: Dictionary, w: float, h: float, paint: Color) -> void:
	var KP = load("res://scripts/kitchen_parts.gd")
	var st: SurfaceTool = b["wood"]
	var n := maxi(5, int(round(w / 0.13)))
	var bw := w / n
	_box(st, -w * 0.5, 0.0, w * 0.5, h, -0.03, -0.004, paint.darkened(0.35))   # (seen down the V-joints)
	for i in n:
		var cx := -w * 0.5 + bw * (i + 0.5)
		var shade := paint.darkened(0.04 * float((i * 7) % 3)).lightened(0.03 * float((i * 5) % 2))
		KP.sb(st, Vector3(cx, h * 0.5, 0.004), Vector3(bw - 0.005, h, 0.022), 0.004, shade)
	var iron: SurfaceTool = b["iron"]
	var black := Color(0.06, 0.06, 0.06)
	for y in [h * 0.18, h * 0.8]:
		var len := w * 0.78
		_box(iron, -w * 0.5, y - 0.022, -w * 0.5 + len, y + 0.022, 0.014, 0.02, black)
		# its end splays into a spade
		var CP = load("res://scripts/classic_props.gd")
		var ex := -w * 0.5 + len
		CP._tri(iron, Vector3(ex, y - 0.045, 0.02), Vector3(ex + 0.07, y, 0.02), Vector3(ex, y + 0.045, 0.02), black, Vector3.BACK)
		CP._tri(iron, Vector3(ex, y - 0.045, 0.014), Vector3(ex, y - 0.045, 0.02), Vector3(ex + 0.07, y, 0.02), black, Vector3(0.5, -0.8, 0).normalized())
		CP._tri(iron, Vector3(ex, y + 0.045, 0.014), Vector3(ex + 0.07, y, 0.02), Vector3(ex, y + 0.045, 0.02), black, Vector3(0.5, 0.8, 0).normalized())
		for k in 5:
			KP.blob(iron, Vector3(-w * 0.5 + 0.05 + k * len / 5.0, y, 0.021), Vector3(0.008, 0.008, 0.004), Color(0.1, 0.1, 0.1))
		# the knuckle at the hinge edge
		KP.tube(iron, [Vector3(-w * 0.5 + 0.005, y - 0.05, 0.022), Vector3(-w * 0.5 + 0.005, y + 0.05, 0.022)], 0.012, black, 10)
	# the ring pull on a round plate, and the thumb latch over it
	var rx := w * 0.5 - 0.11
	KP.into(iron, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(rx, 1.0, 0.015)), func(t: SurfaceTool):
		KP.lathe(t, [[0.0, 0.0, black], [0.05, 0.0], [0.05, 0.004], [0.04, 0.008], [0.012, 0.012], [0.012, 0.03], [0.0, 0.034]], Vector3.ZERO, 20))
	var ring := []
	for p: Vector3 in KP.arc(Vector3(rx, 0.955, 0.05), Vector3.RIGHT, Vector3.UP, 0.055, 0.0, TAU, 20):
		ring.append(p)
	KP.tube(iron, ring, 0.008, black, 10)
	_box(iron, rx - 0.012, 1.13, rx + 0.012, 1.26, 0.015, 0.022, black)
	KP.blob(iron, Vector3(rx, 1.13, 0.03), Vector3(0.02, 0.012, 0.016), black)


# The heavy lever set: a 28 cm backplate with chamfered edges, a rose, a 2 cm lever 15 cm long ending in a turned
# grip, and the keyhole under it. `at` is the lever's pivot on the door's face.
static func _lever(brass: SurfaceTool, dark: SurfaceTool, at: Vector3) -> void:
	var KP = load("res://scripts/kitchen_parts.gd")
	var col := Color(0.82, 0.63, 0.3)
	KP.sb(brass, at + Vector3(0, -0.07, 0.004), Vector3(0.066, 0.29, 0.009), 0.007, col)
	KP.sb(brass, at + Vector3(0, -0.07, 0.009), Vector3(0.05, 0.27, 0.004), 0.004, col.lightened(0.05))
	var out := Basis(Vector3.RIGHT, PI * 0.5)
	KP.into(brass, Transform3D(out, at + Vector3(0, 0, 0.011)), func(t: SurfaceTool):
		KP.lathe(t, [[0.0, 0.0, col], [0.03, 0.0], [0.03, 0.005], [0.024, 0.012], [0.013, 0.016], [0.012, 0.05], [0.0, 0.05]], Vector3.ZERO, 24))
	var pts := [at + Vector3(0, 0, 0.05), at + Vector3(0, 0, 0.062)]
	for p: Vector3 in KP.arc(at + Vector3(-0.016, 0, 0.062), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.016, 0.0, PI * 0.5, 6):
		pts.append(p)
	pts.append_array([at + Vector3(-0.07, -0.002, 0.078), at + Vector3(-0.13, -0.006, 0.077)])
	KP.tube(brass, pts, 0.0105, col, 14)
	KP.blob(brass, at + Vector3(-0.142, -0.008, 0.077), Vector3(0.016, 0.014, 0.014), col)
	_keyhole(dark, at + Vector3(0, -0.17, 0.014))


static func _keyhole(st: SurfaceTool, at: Vector3) -> void:
	var KP = load("res://scripts/kitchen_parts.gd")
	var d := Color(0.05, 0.04, 0.03)
	KP.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), func(t: SurfaceTool):
		KP.lathe(t, [[0.0, 0.0, d], [0.0075, 0.0], [0.0075, 0.0006], [0.0, 0.0006]], Vector3.ZERO, 16))
	KP.hbox(st, at + Vector3(0, -0.012, 0.0003), Vector3(0.006, 0.02, 0.0006), d)


static func _escutcheon(brass: SurfaceTool, dark: SurfaceTool, at: Vector3) -> void:
	var KP = load("res://scripts/kitchen_parts.gd")
	KP.sb(brass, at + Vector3(0, 0, 0.003), Vector3(0.05, 0.1, 0.006), 0.006, Color(0.8, 0.62, 0.3))
	_keyhole(dark, at + Vector3(0, 0.008, 0.0062))


# A brass letter plate: a plate with a hinged flap and a "LETTERS" slot shadow under it.
static func _letter_plate(brass: SurfaceTool, dark: SurfaceTool, at: Vector3) -> void:
	var KP = load("res://scripts/kitchen_parts.gd")
	var col := Color(0.8, 0.61, 0.29)
	KP.sb(brass, at + Vector3(0, 0, 0.004), Vector3(0.3, 0.09, 0.008), 0.006, col)
	KP.sb(dark, at + Vector3(0, -0.004, 0.0085), Vector3(0.24, 0.042, 0.002), 0.002, Color(0.05, 0.04, 0.03))
	KP.sb(brass, at + Vector3(0, -0.002, 0.012), Vector3(0.25, 0.05, 0.005), 0.004, col.lightened(0.06))
	KP.tube(brass, [at + Vector3(-0.12, 0.024, 0.014), at + Vector3(0.12, 0.024, 0.014)], 0.005, col, 10)


# A ring knocker: a boss, a heavy ring hanging from it, a strike stud below.
static func _knocker(brass: SurfaceTool, at: Vector3) -> void:
	var KP = load("res://scripts/kitchen_parts.gd")
	var col := Color(0.82, 0.63, 0.3)
	KP.into(brass, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), func(t: SurfaceTool):
		KP.lathe(t, [[0.0, 0.0, col], [0.032, 0.0], [0.032, 0.006], [0.02, 0.014], [0.012, 0.026], [0.0, 0.03]], Vector3.ZERO, 20))
	var ring := []
	for p: Vector3 in KP.arc(at + Vector3(0, -0.07, 0.03), Vector3.RIGHT, Vector3(0, 1, -0.12).normalized(), 0.07, 0.0, TAU, 24):
		ring.append(p)
	KP.tube(brass, ring, 0.011, col, 12)
	KP.blob(brass, at + Vector3(0, -0.16, 0.012), Vector3(0.018, 0.018, 0.014), col)


# The card hanging inside the glass on a cord from a little sucker: white, its lines printed dark (or red).
static func _card(b: Dictionary, at: Vector3, text: String, red: bool) -> void:
	var KP = load("res://scripts/kitchen_parts.gd")
	var CP = load("res://scripts/classic_props.gd")
	var cw := 0.27
	var ch := 0.17
	var st: SurfaceTool = b["card"]
	_box(st, at.x - cw * 0.5, at.y - ch * 0.5, at.x + cw * 0.5, at.y + ch * 0.5, at.z - 0.002, at.z, Color(0.95, 0.94, 0.9))
	_box(st, at.x - cw * 0.5 + 0.008, at.y - ch * 0.5 + 0.008, at.x + cw * 0.5 - 0.008, at.y + ch * 0.5 - 0.008, at.z, at.z + 0.0004,
			Color(0.78, 0.14, 0.1) if red else Color(0.2, 0.32, 0.5))
	_box(st, at.x - cw * 0.5 + 0.012, at.y - ch * 0.5 + 0.012, at.x + cw * 0.5 - 0.012, at.y + ch * 0.5 - 0.012, at.z + 0.0004, at.z + 0.0008, Color(0.97, 0.96, 0.92))
	# the cord up to the sucker
	var cord := Color(0.25, 0.22, 0.2)
	KP.tube(st, [at + Vector3(-0.06, ch * 0.5, -0.001), at + Vector3(0, ch * 0.5 + 0.09, -0.003)], 0.0015, cord, 5)
	KP.tube(st, [at + Vector3(0.06, ch * 0.5, -0.001), at + Vector3(0, ch * 0.5 + 0.09, -0.003)], 0.0015, cord, 5)
	KP.blob(st, at + Vector3(0, ch * 0.5 + 0.095, -0.004), Vector3(0.012, 0.012, 0.004), Color(0.8, 0.85, 0.9))
	var lines := text.split("|")
	var ink := Color(0.72, 0.1, 0.08) if red else Color(0.1, 0.1, 0.12)
	var big := lines.size() == 1
	for i in lines.size():
		var lh := 0.065 if big else 0.034
		var y := at.y + (0.0 if big else (0.026 - i * 0.056)) - lh * 0.5
		_text_flat(st, lines[i], Vector3(at.x, y, at.z + 0.001), lh, cw - 0.05, ink, 0.6 if big else 0.25)


# Lettering lying flat in the plane z = at.z: `h` the capital height, centred on at.x, its baseline at at.y,
# squeezed to fit `fit` wide.
static func _text_flat(st: SurfaceTool, txt: String, at: Vector3, h: float, fit: float, col: Color, bold := 0.0) -> void:
	var CP = load("res://scripts/classic_props.gd")
	var g := glyphs(txt)
	var tris: PackedVector2Array = g[0]
	var wide: float = g[1] * h
	var sx := minf(1.0, fit / maxf(wide, 0.001))
	var e := bold * 0.035 * h
	var shifts: Array = [Vector2.ZERO] if e < 0.0001 else [Vector2(e, e), Vector2(-e, e), Vector2(e, -e), Vector2(-e, -e)]
	for sh: Vector2 in shifts:
		for i in range(0, tris.size() - 2, 3):
			var p := []
			for j in 3:
				var q: Vector2 = tris[i + j] * h + sh
				p.append(Vector3(at.x + q.x * sx, at.y + q.y, at.z))
			CP._tri(st, p[0], p[1], p[2], col, Vector3.BACK)


# ---------------- lettering ----------------

static var _glyph_cache := {}
static var _cap := -1.0
static var _base := 0.0


# A line of text from the game's own font as flat triangles: [triangles (capital height 1, baseline y = 0,
# centred on x = 0), width in capital heights].
static func glyphs(txt: String) -> Array:
	if _cap < 0.0:
		var hm := _tm("H")
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for v in hm:
			lo = lo.min(v)
			hi = hi.max(v)
		_cap = maxf(hi.y - lo.y, 0.0001)
		_base = lo.y
	if not _glyph_cache.has(txt):
		var raw := _tm(txt)
		var lo := INF
		var hi := -INF
		for v in raw:
			lo = minf(lo, v.x)
			hi = maxf(hi, v.x)
		var out := PackedVector2Array()
		for v in raw:
			out.append(Vector2((v.x - (lo + hi) * 0.5) / _cap, (v.y - _base) / _cap))
		_glyph_cache[txt] = [out, (hi - lo) / _cap if hi > lo else 0.0]
	return _glyph_cache[txt]


static func _tm(txt: String) -> PackedVector2Array:
	var tm := TextMesh.new()
	tm.text = txt
	tm.depth = 0.0
	tm.font_size = 64
	tm.curve_step = 4.0
	tm.font = ThemeDB.fallback_font
	var flat := PackedVector2Array()
	var arr := tm.get_mesh_arrays()
	if arr.size() <= Mesh.ARRAY_INDEX or arr[Mesh.ARRAY_VERTEX] == null:
		return flat
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var order := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		order = arr[Mesh.ARRAY_INDEX]
	if order.is_empty():
		for i in v.size():
			order.append(i)
	for i in order:
		flat.append(Vector2(v[i].x, v[i].y))
	return flat


static var _signs := {}


# A shop window's lettering for one spot ([cx, cy, z, w, h, arch] in mesh units), in metres round the spot's
# middle, following the arch: each letter turned to the curve so the line reads as bent, not sheared.
static func _lettering(text: String, style: int, spot: Array, per: Vector3) -> MeshInstance3D:
	var L: Array = LETTERS[style]
	if L[6]:
		text = text.to_upper()
	var key := "%s|%d|%s|%s" % [text, style, str(spot), str(per.snapped(Vector3.ONE * 0.001))]
	if not _signs.has(key):
		var CP = load("res://scripts/classic_props.gd")
		var KP = load("res://scripts/kitchen_parts.gd")
		var g := glyphs(text)
		var tris: PackedVector2Array = g[0]
		var wm: float = spot[3] * per.x
		var hm: float = spot[4] * per.y
		var narrow: float = L[5]
		var cap := minf(hm, wm / maxf(g[1] * narrow, 0.001))   # (long lines come out smaller, never squeezed)
		var k: float = spot[5] * per.y / (per.x * per.x)   # the arch in metres
		var face: SurfaceTool = KP.begin()
		var edge: SurfaceTool = KP.begin()
		var bold: float = L[3] * 0.03 * cap
		var line := 0.07 * cap
		var layers := [[face, L[1], 0.0016, [Vector2.ZERO] if bold < 0.0001 else [Vector2(bold, bold), Vector2(-bold, bold), Vector2(bold, -bold), Vector2(-bold, -bold)]],
				[edge, L[2], 0.0008, [Vector2(line, line), Vector2(-line, line), Vector2(line, -line), Vector2(-line, -line)]]]
		for lay in layers:
			for sh: Vector2 in lay[3]:
				for i in range(0, tris.size() - 2, 3):
					var p := []
					for j in 3:
						var q: Vector2 = tris[i + j]
						var x: float = (q.x + q.y * L[4]) * cap * narrow + sh.x
						var y: float = q.y * cap - cap * 0.5 + sh.y
						var th := atan(-2.0 * k * x)
						p.append(Vector3(x - y * sin(th), -k * x * x + y * cos(th), lay[2]))
					CP._tri(lay[0], p[0], p[1], p[2], lay[1], Vector3.BACK)
		var am := ArrayMesh.new()
		for pair in [[edge, "letters"], [face, "gilt" if L[7] else "letters"]]:
			var m: ArrayMesh = CP._end(pair[0], false)
			if m.get_surface_count() > 0:
				am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0))
				am.surface_set_material(am.get_surface_count() - 1, _mat(pair[1]))
		_signs[key] = am
	var mi := MeshInstance3D.new()
	mi.name = "Lettering"
	mi.set_meta("no_grime", true)
	mi.mesh = _signs[key]
	mi.set_meta("no_collide", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
