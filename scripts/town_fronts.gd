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
# (Sara, Dec 8: "boarded up doors as one of the door options". The old "Boarded door" was a ledged plank door: it's
# "Plank door" now, at the same number, so older maps keep theirs. "Boarded-up door" is the derelict one.)
const HOUSE_STYLES := ["Panelled door", "Half-glazed door", "Glass shop door", "Plank door", "Boarded-up door"]
const SHOP_STYLES := ["Glass shop door", "Half-glazed door", "Panelled door", "Plank door", "Boarded-up door"]
# How wide the doorways are cut, metres at the model's own size (Sara, Dec 8: "the front doors of each of the Town
# buildings remains a bit narrow"; the model's houses had 0.74 m doors, its shops 0.92 m).
const HOUSE_DOOR := 0.96
const SHOP_DOOR := 1.04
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
const READ_MAX := 200   # of what a map says a sign says, no more letters than this are looked at
const SIGN_FOR := {"A": "Halo Florist", "E": "Pitchfork Deli", "G": "Cloud Nine Books"}
# Lettering: [label, face colour, outline colour, bold, slant, narrower, capitals, gilded]
const LETTERS := [["Gold leaf", Color(0.86, 0.66, 0.26), Color(0.12, 0.07, 0.03), 0.0, 0.0, 1.0, false, true],
		["Bold white", Color(0.96, 0.95, 0.92), Color(0.08, 0.08, 0.09), 1.0, 0.0, 1.0, false, false],
		["Red italic", Color(0.74, 0.12, 0.09), Color(0.97, 0.92, 0.8), 0.5, 0.24, 1.0, false, false],
		["Tall black capitals", Color(0.06, 0.06, 0.07), Color(0.95, 0.9, 0.78), 0.4, 0.0, 0.74, true, false]]
# Where each shop's window lettering goes, mesh units: [centre x, centre y, z of the face it's on, width, capital
# height, arch, path]. The lettering runs along a line through the middle: the path when there is one (A's cream
# banner is a four-sided arch: the line is its middle, taken off the mesh), else a curve dropping arch * x^2 either
# side of the middle (G's gilt lettering arched across the top of the glass, as old shop windows had), else straight
# (E: one on each red band). Each letter is set upright on the line where its middle falls, so the line bends
# between letters and no letter is sheared (Ted, Dec 6: A's lettering "doesn't curve properly").
const SIGN_SPOTS := {"A": [[0.2, 0.4668, 0.5555, 0.36, 0.047, 0.0,
			[Vector2(-0.0051, 0.4331), Vector2(0.0843, 0.4857), Vector2(0.2, 0.5004), Vector2(0.3157, 0.4857), Vector2(0.4051, 0.4331)]]],
		"E": [[-0.6, 0.2965, 0.5425, 0.5, 0.042, 0.0], [0.655, 0.2965, 0.5425, 0.39, 0.042, 0.0]],
		"G": [[-0.53, 0.575, 0.5425, 0.38, 0.036, 0.9]]}
# The cards stuck inside the shop windows (Ted, Dec 6: E's blank white, blue and orange rectangles "if signs/sales,
# put writing on them"), drawn where the model's blank ones were (those are folded away: cut()), mesh units:
# [centre x, centre y, z, width, height, tilt (degrees), card colour, ink, lines ([text, share of the height, bold])].
const POSTERS := {
	"E": [[-0.794, 0.543, 0.5426, 0.1, 0.064, -2.0, Color(0.16, 0.38, 0.66), Color(0.97, 0.96, 0.92), [["FRESH SUBS", 0.3, 0.6], ["made to order", 0.15, 0.2]]],
		[-0.383, 0.541, 0.5426, 0.052, 0.05, 3.0, Color(0.97, 0.96, 0.92), Color(0.75, 0.1, 0.08), [["SALE", 0.36, 0.7], ["20% OFF", 0.17, 0.4]]],
		[-0.381, 0.472, 0.5426, 0.066, 0.044, -4.0, Color(0.9, 0.56, 0.18), Color(0.2, 0.08, 0.03), [["SOUP", 0.36, 0.6], ["of the day", 0.17, 0.2]]],
		[0.372, 0.3, 0.5426, 0.03, 0.044, 0.0, Color(0.97, 0.96, 0.92), Color(0.75, 0.1, 0.08), [["NEW", 0.22, 0.6], ["!", 0.3, 0.6]]],
		[0.428, 0.302, 0.5426, 0.058, 0.05, 2.0, Color(0.95, 0.95, 0.88), Color(0.16, 0.36, 0.12), [["PICKLES", 0.22, 0.5], ["2 for $1", 0.17, 0.3]]]],
	"G": [[-0.798, 0.532, 0.5426, 0.098, 0.074, 2.0, Color(0.96, 0.95, 0.9), Color(0.12, 0.2, 0.42), [["NEW", 0.26, 0.6], ["ARRIVALS", 0.2, 0.4]]],
		[-0.791, 0.378, 0.5426, 0.084, 0.184, 0.0, Color(0.2, 0.45, 0.72), Color(0.98, 0.97, 0.92), [["STORY", 0.09, 0.6], ["TIME", 0.09, 0.6], ["Saturdays", 0.05, 0.2], ["10 am", 0.06, 0.4]]],
		[-0.7, 0.3, 0.5432, 0.062, 0.068, -6.0, Color(0.97, 0.96, 0.9), Color(0.72, 0.1, 0.08), [["BOOK", 0.24, 0.6], ["SALE", 0.24, 0.6], ["half price", 0.13, 0.2]]]]}

# Set by Models.set_style before a map piece is built (and {} after): its "style", "hours", "sign", "letters",
# "broken", "lit", "pos". Setting it starts the count of copies again (a repeated row's buildings each get their own
# windows: town_windows.gd).
static var piece := {}:
	set(v):
		piece = v
		_copy = 0
static var _copy := 0

const TownWindows = preload("res://scripts/town_windows.gd")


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


# The two street names on a traffic light's crossed signs (Ted, Dec 6: "customizable text"). A map piece's
# "streets" holds them as "first|second"; either left out (or the key missing) keeps the old name.
const STREETS := ["Angel Avenue", "Devil Drive"]
const STREET_MAX := 20


static func street_names() -> Array:
	var out := STREETS.duplicate()
	var s := str(piece.get("streets", ""))
	if s == "":
		return out
	var parts := s.split("|")
	for k in mini(parts.size(), 2):
		var t := clean_street(parts[k])
		if t != "":
			out[k] = t
	return out


# The Label3D pixel size that keeps a street name on its 0.95 m plate (0.0031 for the old names; long ones shrink).
static func street_pixel_size(name: String, font_size := 40) -> float:
	var wide := ThemeDB.fallback_font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return minf(0.0031, 0.86 / maxf(wide, 1.0))


static func clean_street(s: String) -> String:
	var out := ""
	for ch in s.substr(0, READ_MAX):
		var c := ch.unicode_at(0)
		if c >= 32 and c != 127 and not ch in ["\\", "{", "}", "|"]:
			out += ch
	return out.strip_edges().substr(0, STREET_MAX)


# What a map's "streets" may hold (MapData.clean): two cleaned names joined by "|".
static func clean_streets(s: String) -> String:
	var parts := s.split("|")
	var a := clean_street(parts[0]) if parts.size() > 0 else ""
	var b := clean_street(parts[1]) if parts.size() > 1 else ""
	return "" if a == "" and b == "" else a + "|" + b


# What a map's "sign" may hold: printable characters, at most SIGN_MAX ("|" splits E's two windows).
static func clean_sign(s: String) -> String:
	var out := ""
	for ch in s.substr(0, READ_MAX):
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
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# (Ted, Dec 6: the concrete bars across the backs and the odd coloured patches on the backs and sides go)
	for t in back_junk(verts, index):
		index[t * 3 + 1] = index[t * 3]
		index[t * 3 + 2] = index[t * 3]
	arrays[Mesh.ARRAY_INDEX] = index
	var knobs := []
	load("res://scripts/door_handle.gd").cut(arrays, metres, knobs)
	if knobs.is_empty():
		return
	index = arrays[Mesh.ARRAY_INDEX]
	var doors := []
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
		var lo := Vector3(box.position.x + 0.0008, box.position.y + 0.0008, plane - 0.03)
		var hi := Vector3(box.end.x - 0.0008, box.end.y - 0.0008, plane + 0.035)
		# A face goes with the old door when its middle is in the door's box and it doesn't run up past the door's head
		# or forward out of the box: the casing's inner sides run up past the head, and the lintel's underside reaches
		# out over the step (Ted, Dec 6: folding those left the casing paper-thin with brick showing behind, and half
		# the lintel's underside gone, the reveal's orange showing through).
		for t in index.size() / 3:
			var a := verts[index[t * 3]]
			var b := verts[index[t * 3 + 1]]
			var c := verts[index[t * 3 + 2]]
			var mid := (a + b + c) / 3.0
			if not (mid.x > lo.x and mid.x < hi.x and mid.y > lo.y and mid.y < hi.y and mid.z > lo.z and mid.z < hi.z):
				continue
			if maxf(a.z, maxf(b.z, c.z)) > hi.z or maxf(a.y, maxf(b.y, c.y)) > box.end.y + 0.003:
				continue
			index[t * 3 + 1] = index[t * 3]
			index[t * 3 + 2] = index[t * 3]
		# How much of the door's width the casing covers on each side: the front faces standing out past the door's
		# plane across its edges. Handles and stiles keep clear of that (Ted, Dec 6: every handle but the boarded
		# door's sat behind the casing).
		# (Sara, Dec 8: the doors were "a bit narrow") the opening is cut wider: every point of the door's surround (its
		# casing, the reveals, the head over it and the step under it) moves out sideways, so the wall round it closes up
		# after it with no gap and nothing overlaps (the bricks are drawn from where a face is, so none stretch).
		var grow := widen_by(box.size.x, metres)
		if grow > 0.0:
			var cx := box.get_center().x
			var reach := box.size.x * 0.5 + 0.05   # (the surround stands 0.045 past the door; the next window 0.19)
			for i in verts.size():
				var p := verts[i]
				var dx := p.x - cx
				if absf(dx) < 0.001 or absf(dx) > reach or p.y < box.position.y - 0.04 or p.y > box.end.y + 0.045 \
						or p.z < plane - 0.1 or p.z > plane + 0.11:
					continue
				verts[i] = Vector3(p.x + signf(dx) * grow, p.y, p.z)
			arrays[Mesh.ARRAY_VERTEX] = verts
			box.position.x -= grow
			box.size.x += grow * 2.0
		var inset := Vector2.ZERO
		var proud := 0.0   # (how far the casing's face stands out in front of the door's)
		for t in index.size() / 3:
			var a := verts[index[t * 3]]
			var b := verts[index[t * 3 + 1]]
			var c := verts[index[t * 3 + 2]]
			if index[t * 3 + 1] == index[t * 3]:
				continue
			var n := (c - a).cross(b - a)
			if n.length() < 1e-9 or n.normalized().z < 0.95 or a.z < plane + 0.008 or a.z > plane + 0.06:
				continue
			var bb := AABB(a, Vector3.ZERO).expand(b).expand(c)
			if bb.end.y < box.position.y + box.size.y * 0.3 or bb.position.y > box.end.y - box.size.y * 0.3:
				continue
			if bb.position.x < box.position.x + 0.001 and bb.end.x > box.position.x and bb.end.x < box.get_center().x:
				inset.x = maxf(inset.x, bb.end.x - box.position.x)
				proud = maxf(proud, bb.end.z - plane)
			if bb.end.x > box.end.x - 0.001 and bb.position.x < box.end.x and bb.position.x > box.get_center().x:
				inset.y = maxf(inset.y, box.end.x - bb.position.x)
		box.position.z = plane
		box.size.z = 0.0
		var d := {"knob": knob, "door": box, "inset": inset, "proud": proud}
		found.append(d)
		doors.append(box)
	# Blank coloured cards stuck in the shop windows (E's and G's): folded away; dress() puts up real ones.
	var posters := []
	for t in window_cards(verts, index, doors):
		index[t * 3 + 1] = index[t * 3]
		index[t * 3 + 2] = index[t * 3]
		posters.append(t)
	if not found.is_empty():
		found[0]["posters"] = posters.size()
	arrays[Mesh.ARRAY_INDEX] = index
	# the windows, for broken glass and lit rooms (town_windows.gd)
	if not found.is_empty():
		found[0]["windows"] = TownWindows.find(arrays)


# How far to move each side of a doorway `width` (mesh units) out, to make it HOUSE_DOOR or SHOP_DOOR wide.
static func widen_by(width: float, metres: float) -> float:
	var now := width * metres
	var want := HOUSE_DOOR if now < 0.85 else SHOP_DOOR
	return maxf(0.0, (want - now) * 0.5 / maxf(metres, 0.001))


# Welded islands of a triangle list: root -> [triangle numbers].
static func _islands(verts: PackedVector3Array, index: PackedInt32Array) -> Dictionary:
	var parent := PackedInt32Array()
	parent.resize(verts.size())
	for i in verts.size():
		parent[i] = i
	var at := {}
	for i in verts.size():
		var k := verts[i].snapped(Vector3.ONE * 0.0001)
		if at.has(k):
			_join(parent, i, at[k])
		else:
			at[k] = i
	for t in index.size() / 3:
		if index[t * 3 + 1] == index[t * 3]:
			continue
		_join(parent, index[t * 3], index[t * 3 + 1])
		_join(parent, index[t * 3], index[t * 3 + 2])
	var out := {}
	for t in index.size() / 3:
		if index[t * 3 + 1] == index[t * 3] and index[t * 3 + 2] == index[t * 3]:
			continue
		var r := _root(parent, index[t * 3])
		if not out.has(r):
			out[r] = []
		out[r].append(t)
	return out


static func _root(p: PackedInt32Array, i: int) -> int:
	while p[i] != i:
		p[i] = p[p[i]]
		i = p[i]
	return i


static func _join(p: PackedInt32Array, a: int, b: int) -> void:
	var ra := _root(p, a)
	var rb := _root(p, b)
	if ra != rb:
		p[ra] = rb


static func _box_of(verts: PackedVector3Array, index: PackedInt32Array, tris: Array) -> AABB:
	var bb := AABB(verts[index[tris[0] * 3]], Vector3.ZERO)
	for t in tris:
		for j in 3:
			bb = bb.expand(verts[index[t * 3 + j]])
	return bb


# The triangles (mesh space, the gltf's own units) of the concrete bars run across a town building's back (a
# separate box 0.1 high, 0.05 deep, most of the width; the front's matching bands stay) and of the little flat
# patches, 2 triangles each, stuck 7 mm proud of the back and side walls.
static func back_junk(verts: PackedVector3Array, index: PackedInt32Array) -> Array:
	var out := []
	for tris: Array in _islands(verts, index).values():
		var bb := _box_of(verts, index, tris)
		var c := bb.get_center()
		var bar := tris.size() <= 24 and bb.size.y > 0.08 and bb.size.y < 0.12 and bb.size.z > 0.03 and bb.size.z < 0.07 \
				and bb.size.x > 0.5 and c.z < -0.3
		var dims := [bb.size.x, bb.size.y, bb.size.z]
		dims.sort()
		var patch: bool = tris.size() == 2 and dims[0] < 0.0005 and dims[2] < 0.1 and dims[1] > 0.02 and c.z < 0.3
		if bar or patch:
			out.append_array(tris)
	return out


# The blank cards in a shop window: 2-triangle islands facing the street, in front of the glass, no bigger than
# 20 cm (mesh units), not on a door.
static func window_cards(verts: PackedVector3Array, index: PackedInt32Array, doors: Array) -> Array:
	var out := []
	for tris: Array in _islands(verts, index).values():
		if tris.size() != 2:
			continue
		var t0: int = tris[0]
		var a := verts[index[t0 * 3]]
		var n := (verts[index[t0 * 3 + 2]] - a).cross(verts[index[t0 * 3 + 1]] - a)
		if n.length() < 1e-9 or n.normalized().z < 0.9:
			continue
		var bb := _box_of(verts, index, tris)
		if bb.size.z > 0.008 or bb.size.x > 0.2 or bb.size.y > 0.2 or bb.size.x < 0.02 or bb.position.z < 0.5 or bb.get_center().y > 0.7:
			continue
		var on_door := false
		for d: AABB in doors:
			on_door = on_door or (absf(bb.get_center().x - d.get_center().x) < d.size.x * 0.5 + 0.02 and bb.get_center().y < d.end.y)
		if not on_door:
			out.append_array(tris)
	return out


# A town building's collision faces (Models.faces: a triangle list in the model's holder space) without the back
# bars and patches, so nothing solid is left where nothing is drawn.
static func solid_faces(id: String, f: PackedVector3Array) -> PackedVector3Array:
	if not is_town(id) or load("res://scripts/refined_models.gd").has(id):
		return f   # (the hand-built ones, town_buildings.gd, have no junk to cut away)
	var e: Dictionary = load("res://scripts/models.gd").entry(id)
	var s := float(e.get("scale", 1.0))
	var o: Array = e.get("offset", [0.0, 0.0, 0.0])
	var off := Vector3(o[0], o[1], o[2])
	var mesh_space := PackedVector3Array()
	mesh_space.resize(f.size())
	var index := PackedInt32Array()
	index.resize(f.size())
	for i in f.size():
		mesh_space[i] = (f[i] - off) / s
		index[i] = i
	var drop := {}
	for t in back_junk(mesh_space, index):
		drop[t] = true
	if drop.is_empty():
		return f
	var out := PackedVector3Array()
	for t in f.size() / 3:
		if not drop.has(t):
			out.append(f[t * 3])
			out.append(f[t * 3 + 1])
			out.append(f[t * 3 + 2])
	return out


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
	var cover: Vector2 = found.get("inset", Vector2.ZERO) * per.x   # (how far the casing covers the leaf, metres)
	var proud := float(found.get("proud", 0.0)) * per.z   # (the casing's face, in front of the door's: boards are nailed to it)
	for part in _door(kind, w, h, PAINT.get(l, PAINT["F"]), hours if kind == "Glass shop door" else 0, maxf(cover.x, cover.y), proud):
		holder.add_child(part)
	# (Sara, Dec 8) some broken windows, lights on at night: the map piece's "broken" and "lit"
	var wn := TownWindows.dress(found.get("windows", []), per, piece, _copy)
	_copy += 1
	if wn != null:
		root.add_child(wn)
	# (the hand-built buildings, town_buildings.gd, bring their own card and lettering places: "poster_list", "signs")
	var cards: Array = found.get("poster_list", POSTERS.get(l, []))
	if int(found.get("posters", 0)) > 0 and not cards.is_empty():
		var pm := _posters(l, per, cards)
		if pm != null:
			root.add_child(pm)
	if is_shop(id):
		var text := clean_sign(str(piece.get("sign", SIGN_FOR.get(l, ""))))
		var style := clampi(int(piece.get("letters", 0)), 0, LETTERS.size() - 1)
		var spots: Array = found.get("signs", SIGN_SPOTS.get(l, []))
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
		"board":
			m.roughness = 0.92
		"hole":
			m.roughness = 1.0
			m.metallic_specular = 0.0
	_mats[kind] = m
	return m


# ---------------- the doors ----------------

static var _doors := {}


# A door `w` x `h` (metres), standing on y = 0, its face in z = 0 (the old door's face; the leaf goes 3 cm back
# into the wall and its mouldings 1.6 cm forward), hinged on -x, the handle on +x. One MeshInstance3D per surface.
static func _door(kind: String, w: float, h: float, paint: Color, hours: int, inset := 0.0, proud := 0.1) -> Array:
	var key := "%s|%.3f|%.3f|%s|%d|%.3f|%.3f" % [kind, w, h, paint.to_html(), hours, inset, proud]
	if not _doors.has(key):
		var KP = load("res://scripts/kitchen_parts.gd")
		var b := {}
		for k in ["paint", "brass", "iron", "glass", "card", "wood", "board", "hole"]:
			b[k] = KP.begin()
		match kind:
			"Panelled door":
				_panelled(b, w, h, paint, false, inset)
			"Half-glazed door":
				_panelled(b, w, h, paint, true, inset)
			"Glass shop door":
				_shop(b, w, h, paint, hours, inset)
			"Boarded-up door":
				_boarded_up(b, w, h, paint, inset, proud)
			_:
				_planks(b, w, h, paint, inset)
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
		mi.set_meta("no_grime", km[0] in ["glass", "brass", "card", "hole"])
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
# a letter plate in the lock rail and (six-panel) a ring knocker. `inset`: how much of each edge the casing hides
# (the stiles are that much wider, so what shows is a whole stile with the lever on it).
static func _panelled(b: Dictionary, w: float, h: float, paint: Color, glazed: bool, inset := 0.0) -> void:
	var st: SurfaceTool = b["paint"]
	var x0 := -w * 0.5
	var x1 := w * 0.5
	var lock_y0 := h * 0.45 + 0.085
	if glazed:   # (the leaf steps back behind the glass, or it would hide it)
		_box(st, x0, 0.0, x1, lock_y0, -0.03, 0.0, paint.darkened(0.08))
		_box(st, x0, lock_y0, x1, h, -0.03, -0.014, paint.darkened(0.08))
	else:
		_box(st, x0, 0.0, x1, h, -0.03, 0.0, paint.darkened(0.08))   # the leaf behind the panels
	var shows := clampf((w - inset * 2.0) * 0.16, 0.09, 0.14)   # (the stile as seen)
	var stile := shows + inset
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
	_lever(b["brass"], b["iron"], Vector3(x1 - inset - shows * 0.5, 1.02, 0.016))


# A glazed shop door: narrow stiles, deep bottom rail with a brass kick plate, a long pull bar, and the card.
static func _shop(b: Dictionary, w: float, h: float, paint: Color, hours: int, inset := 0.0) -> void:
	var st: SurfaceTool = b["paint"]
	var x0 := -w * 0.5
	var x1 := w * 0.5
	var stile := 0.085 + inset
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
	var px := x1 - inset - 0.0425
	for y in [0.82, 1.28]:
		KP.into(b["brass"], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(px, y, 0.014)), func(t: SurfaceTool):
			KP.lathe(t, [[0.0, 0.0, Color(0.8, 0.62, 0.3)], [0.016, 0.0], [0.016, 0.006], [0.009, 0.012], [0.009, 0.062], [0.0, 0.062]], Vector3.ZERO, 16))
	KP.tube(b["brass"], [Vector3(px, 0.72, 0.082), Vector3(px, 1.38, 0.082)], 0.0125, Color(0.8, 0.62, 0.3), 16)
	for y in [0.72, 1.38]:
		KP.blob(b["brass"], Vector3(px, y, 0.082), Vector3(0.0135, 0.0135, 0.0135), Color(0.8, 0.62, 0.3))
	# a lock with its escutcheon under the bar
	_escutcheon(b["brass"], b["iron"], Vector3(px, 0.6, 0.014))
	if hours > 0:
		_card(b, Vector3(-0.02, 1.47, -0.002), hours)   # (on the glass, so it shows)


# Ledged boards with black strap hinges, a ring pull and a thumb latch ("Plank door").
static func _planks(b: Dictionary, w: float, h: float, paint: Color, inset := 0.0) -> void:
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
	var rx := w * 0.5 - inset - 0.1
	KP.into(iron, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(rx, 1.0, 0.015)), func(t: SurfaceTool):
		KP.lathe(t, [[0.0, 0.0, black], [0.05, 0.0], [0.05, 0.004], [0.04, 0.008], [0.012, 0.012], [0.012, 0.03], [0.0, 0.034]], Vector3.ZERO, 20))
	var ring := []
	for p: Vector3 in KP.arc(Vector3(rx, 0.955, 0.05), Vector3.RIGHT, Vector3.UP, 0.055, 0.0, TAU, 20):
		ring.append(p)
	KP.tube(iron, ring, 0.008, black, 10)
	_box(iron, rx - 0.012, 1.13, rx + 0.012, 1.26, 0.015, 0.022, black)
	KP.blob(iron, Vector3(rx, 1.13, 0.03), Vector3(0.02, 0.012, 0.016), black)


# A derelict house's door (Sara, Dec 8: "boarded up doors... somewhat like the boarded up and broken doors on demon
# school"): the old door, its paint faded and peeling, a panel kicked in, behind rough grey planks nailed across the
# doorway at angles onto the casing (`proud`: how far the casing's face stands in front of the door's). One plank has
# snapped and hangs off its last nail; one has gone, its bent nails left sticking out; rust runs from a few nails.
static func _boarded_up(b: Dictionary, w: float, h: float, paint: Color, inset := 0.0, proud := 0.1) -> void:
	var KP = load("res://scripts/kitchen_parts.gd")
	var CP = load("res://scripts/classic_props.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = roundi(w * 1000.0) * 31 + paint.r8 * 7919 + paint.g8 * 104729 + paint.b8 * 15485863
	var x0 := -w * 0.5
	var x1 := w * 0.5
	# ---- the old door: four panels, the paint faded nearly to grey and flaking off the stiles
	var old := paint.lerp(Color(0.2, 0.19, 0.18), 0.45).darkened(0.1)
	var st: SurfaceTool = b["paint"]
	_box(st, x0, 0.0, x1, h, -0.03, 0.0, old.darkened(0.1))
	var stile := clampf((w - inset * 2.0) * 0.16, 0.09, 0.14) + inset
	var top := 0.12
	var bottom := 0.21
	var lock_y := h * 0.45
	var lock := 0.17
	var mun := 0.09
	for xs in [[x0, x0 + stile], [x1 - stile, x1]]:
		_box(st, xs[0], 0.0, xs[1], h, -0.001, 0.016, old)
	_box(st, x0 + stile, h - top, x1 - stile, h, -0.001, 0.016, old)
	_box(st, x0 + stile, 0.0, x1 - stile, bottom, -0.001, 0.016, old)
	_box(st, x0 + stile, lock_y - lock * 0.5, x1 - stile, lock_y + lock * 0.5, -0.001, 0.016, old)
	_box(st, -mun * 0.5, bottom, mun * 0.5, h - top, -0.001, 0.016, old)
	var ix0 := x0 + stile
	var ix1 := x1 - stile
	_field(st, ix0, bottom, -mun * 0.5, lock_y - lock * 0.5, old)
	_field(st, ix0, lock_y + lock * 0.5, -mun * 0.5, h - top, old)
	_field(st, mun * 0.5, lock_y + lock * 0.5, ix1, h - top, old)
	# the lower right panel kicked in: a ragged hole through it, split further along the grain (up and down), the raw
	# wood showing round its edge, the room dark behind
	var hx0 := mun * 0.5
	var hx1 := ix1
	var hy0 := bottom
	var hy1 := lock_y - lock * 0.5
	_field(st, hx0, hy0, hx1, hy1, old)
	var hc := Vector2((hx0 + hx1) * 0.5 + rng.randf_range(-0.02, 0.02), hy0 + (hy1 - hy0) * rng.randf_range(0.4, 0.55))
	var rx := (hx1 - hx0) * 0.5 - 0.03
	var ry := (hy1 - hy0) * 0.5 - 0.05
	var rim := PackedVector2Array()
	var n := 15
	for k in n:
		var ang := TAU * k / n + rng.randf_range(-0.12, 0.12)
		var reach := rng.randf_range(0.7, 1.0)
		if absf(sin(ang)) > 0.85 and rng.randf() < 0.6:
			reach = rng.randf_range(1.05, 1.25)   # (a split running on along the grain)
		rim.append(hc + Vector2(cos(ang) * rx * (0.45 if reach > 1.0 else reach), sin(ang) * ry * reach))
	var idx := Geometry2D.triangulate_polygon(rim)
	for q in range(0, idx.size(), 3):
		var p0 := rim[idx[q]]
		var p1 := rim[idx[q + 1]]
		var p2 := rim[idx[q + 2]]
		CP._tri(b["hole"], Vector3(p0.x, p0.y, 0.0098), Vector3(p1.x, p1.y, 0.0098), Vector3(p2.x, p2.y, 0.0098), Color(0.02, 0.018, 0.016), Vector3.BACK)
	var raw := Color(0.42, 0.3, 0.17)   # (the wood inside the paint, where it's broken)
	var wood: SurfaceTool = b["wood"]
	for k in rim.size():
		var a := rim[k]
		var c := rim[(k + 1) % rim.size()]
		var out := (a + c) * 0.5 - hc
		out = Vector2(out.x / maxf(rx, 0.01), out.y / maxf(ry, 0.01)).normalized() * rng.randf_range(0.006, 0.014)
		CP._tri(wood, Vector3(a.x, a.y, 0.0102), Vector3(c.x, c.y, 0.0102), Vector3(c.x + out.x, c.y + out.y, 0.0102), raw.darkened(rng.randf_range(0.0, 0.3)), Vector3.BACK)
		CP._tri(wood, Vector3(a.x, a.y, 0.0102), Vector3(c.x + out.x, c.y + out.y, 0.0102), Vector3(a.x + out.x, a.y + out.y, 0.0102), raw.darkened(rng.randf_range(0.0, 0.3)), Vector3.BACK)
	# a splinter of the panel still hanging into the hole, bent inwards
	var top_pt := rim[int(n * 0.25)]
	CP._tri(wood, Vector3(top_pt.x - 0.025, top_pt.y, 0.0104), Vector3(top_pt.x + 0.02, top_pt.y, 0.0104),
			Vector3(top_pt.x + 0.008, top_pt.y - ry * 0.6, 0.002), old.darkened(0.15), Vector3(0, -0.3, 1).normalized())
	# flaking paint: bare grey wood showing in patches on the stiles and rails
	var bare := Color(0.22, 0.2, 0.18)
	for k in 16:
		var on_stile := k < 10
		var px: float = (rng.randf_range(x0 + inset + 0.01, x0 + stile - 0.04) if k % 2 == 0 else rng.randf_range(x1 - stile + 0.01, x1 - inset - 0.04)) if on_stile \
				else rng.randf_range(ix0, ix1 - 0.06)
		var py: float = rng.randf_range(0.05, h - 0.1) if on_stile else ([0.05, h - top + 0.02, lock_y - lock * 0.4][k % 3] + rng.randf_range(0.0, 0.06))
		var pw := rng.randf_range(0.015, 0.045)
		var ph := rng.randf_range(0.02, 0.09)
		var poly := []
		for j in 6:
			var ang := TAU * j / 6.0 + rng.randf_range(-0.3, 0.3)
			poly.append(Vector3(px + pw * 0.5 + cos(ang) * pw * 0.5 * rng.randf_range(0.6, 1.0), py + ph * 0.5 + sin(ang) * ph * 0.5 * rng.randf_range(0.6, 1.0), 0.0166))
		for j in range(1, 5):
			CP._tri(st, poly[0], poly[j], poly[j + 1], bare.darkened(rng.randf_range(0.0, 0.12)), Vector3.BACK)
	# what's left of the handle: a dull knob and its rose
	var kx := x1 - inset - (stile - inset) * 0.5
	KP.into(b["iron"], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(kx, 0.98, 0.016)), func(t: SurfaceTool):
		KP.lathe(t, [[0.0, 0.0, Color(0.36, 0.3, 0.2)], [0.028, 0.0], [0.028, 0.006], [0.01, 0.012], [0.01, 0.03], [0.026, 0.042], [0.026, 0.06], [0.0, 0.064]], Vector3.ZERO, 18))
	_keyhole(b["iron"], Vector3(kx, 0.86, 0.016))
	# ---- the planks, nailed to the casing over the doorway
	var boards: SurfaceTool = b["board"]
	var iron: SurfaceTool = b["iron"]
	var z1 := proud + 0.001          # (on the casing)
	var z2 := proud + 0.025          # (over the first boards)
	var grey := Color(0.24, 0.225, 0.2)
	var rows := [0.3, 0.74, 1.18, 1.58, minf(1.96, h - 0.17)]
	var gone := 2                    # (this one's been pulled off: its bent nails are still there)
	for k in rows.size():
		var y: float = rows[k] + rng.randf_range(-0.04, 0.04)
		var tilt := rng.randf_range(0.05, 0.13) * (1.0 if k % 2 == 0 else -1.0)
		var ext := rng.randf_range(0.065, 0.1)
		var len := (w + ext * 2.0) / cos(tilt)
		var tall := rng.randf_range(0.13, 0.19)
		var cx := rng.randf_range(-0.02, 0.02)
		if k == gone:
			for dy in [-0.04, 0.04]:   # (its left end is the piece still hanging there: below)
				var nail := Vector3(cx + w * 0.5 + ext - 0.04, y + dy, z1)
				KP.tube(iron, [nail, nail + Vector3(0.008, -0.012, 0.03), nail + Vector3(0.02, -0.03, 0.036)], 0.0028, Color(0.22, 0.17, 0.13), 6)
			continue
		var col := grey * rng.randf_range(0.8, 1.06)
		col.a = 1.0
		if k == 3:
			col = Color(0.36, 0.27, 0.17)   # (a newer board, not yet gone grey)
		_board(boards, iron, Vector3(cx, y, z1), len, tall, tilt, col, rng, 0)
	# one long board corner to corner in front of the rest
	var d0 := Vector2(x0 - 0.07, 0.42)
	var d1 := Vector2(x1 + 0.07, minf(1.72, h - 0.35))
	var dc := (d0 + d1) * 0.5
	_board(boards, iron, Vector3(dc.x, dc.y, z2), (d1 - d0).length(), 0.17, (d1 - d0).angle(), grey * 0.86, rng, 0)
	# and one snapped across the middle, hanging off its last nail
	var pivot := Vector3(x0 - 0.03, rows[gone] + 0.02, z1)
	var droop := -0.42
	var piece_len := w * rng.randf_range(0.5, 0.62)
	var mid := pivot + Vector3(cos(droop), sin(droop), 0.0) * (piece_len * 0.5 - 0.045)
	_board(boards, iron, Vector3(mid.x, mid.y, z1), piece_len, 0.15, droop, grey * 0.94, rng, 1)


# A rough board on the doorway, its back in the plane at.z: `len` long, `tall` high, its middle at (at.x, at.y), turned
# `tilt` (radians) round the doorway's normal, two nails in each end (rust running from some). `snapped` 1: the right
# end is broken off jagged and the board hangs by one nail at the left.
static func _board(st: SurfaceTool, iron: SurfaceTool, at: Vector3, len: float, tall: float, tilt: float, col: Color, rng: RandomNumberGenerator, snapped := 0) -> void:
	var CP = load("res://scripts/classic_props.gd")
	var KP = load("res://scripts/kitchen_parts.gd")
	var thick := 0.022
	var hl := len * 0.5
	var ht := tall * 0.5
	# the outline, counter-clockwise seen from the street; the ends cut a little skew
	var poly := PackedVector2Array()
	var ls := rng.randf_range(-0.025, 0.025)
	var rs := rng.randf_range(-0.025, 0.025)
	poly.append(Vector2(-hl - ls, -ht))
	if snapped == 1:
		var n := rng.randi_range(5, 7)
		poly.append(Vector2(hl - 0.06, -ht))
		for k in range(1, n):
			var f := float(k) / n
			poly.append(Vector2(hl + rng.randf_range(-0.07, 0.05) * (1.0 if k % 2 == 0 else 0.4), -ht + tall * f))
		poly.append(Vector2(hl - 0.03, ht))
	else:
		poly.append(Vector2(hl + rs, -ht))
		poly.append(Vector2(hl - rs, ht))
	poly.append(Vector2(-hl + ls, ht))
	var xf := Transform3D(Basis(Vector3.BACK, tilt), Vector3(at.x, at.y, at.z))
	var idx := Geometry2D.triangulate_polygon(poly)
	for q in range(0, idx.size(), 3):
		var p := [poly[idx[q]], poly[idx[q + 1]], poly[idx[q + 2]]]
		CP._tri(st, xf * Vector3(p[0].x, p[0].y, thick), xf * Vector3(p[1].x, p[1].y, thick), xf * Vector3(p[2].x, p[2].y, thick), col, xf.basis * Vector3.BACK)
		CP._tri(st, xf * Vector3(p[0].x, p[0].y, 0.0), xf * Vector3(p[1].x, p[1].y, 0.0), xf * Vector3(p[2].x, p[2].y, 0.0), col.darkened(0.3), xf.basis * Vector3.FORWARD)
	for k in poly.size():
		var a := poly[k]
		var c := poly[(k + 1) % poly.size()]
		var e := c - a
		var out := Vector3(e.y, -e.x, 0.0).normalized()
		var shade := col.darkened(0.12 + (0.1 if out.y < -0.5 else 0.0))
		KP.grp(st)
		CP._quad(st, xf * Vector3(a.x, a.y, 0.0), xf * Vector3(c.x, c.y, 0.0), xf * Vector3(c.x, c.y, thick), xf * Vector3(a.x, a.y, thick), shade, xf.basis * out)
	KP.grp0(st)
	# the grain: a few darker streaks along it, and a split running in from one end
	for g in 2:   # (weathering: broad streaks a shade lighter and darker)
		var gy := rng.randf_range(-ht * 0.6, ht * 0.6)
		var gw := rng.randf_range(0.01, 0.025)
		_flat(st, xf, -hl + 0.02, gy - gw, hl - 0.03, gy + gw, thick + 0.0003, col.lightened(0.08) if g == 0 else col.darkened(0.1))
	for g in rng.randi_range(5, 8):
		var gy := rng.randf_range(-ht * 0.85, ht * 0.85)
		var g0 := rng.randf_range(-hl + 0.02, -hl * 0.2)
		var g1 := rng.randf_range(hl * 0.1, hl - 0.04)
		var gw := rng.randf_range(0.0012, 0.0035)
		_flat(st, xf, g0, gy - gw, g1, gy + gw, thick + 0.0006, col.darkened(rng.randf_range(0.25, 0.45)))
	# a knot, the grain swirling round it
	var kx := rng.randf_range(-hl * 0.6, hl * 0.6)
	var ky := rng.randf_range(-ht * 0.4, ht * 0.4)
	var kr := rng.randf_range(0.008, 0.016)
	var CPk = load("res://scripts/classic_props.gd")
	for j in 8:
		var a0 := TAU * j / 8.0
		var a1 := TAU * (j + 1) / 8.0
		CPk._tri(st, xf * Vector3(kx, ky, thick + 0.0009), xf * Vector3(kx + cos(a0) * kr * 1.6, ky + sin(a0) * kr, thick + 0.0009),
				xf * Vector3(kx + cos(a1) * kr * 1.6, ky + sin(a1) * kr, thick + 0.0009), col.darkened(0.5), xf.basis * Vector3.BACK)
	var sy := rng.randf_range(-ht * 0.4, ht * 0.4)
	_flat(st, xf, -hl + 0.01, sy - 0.0025, -hl + rng.randf_range(0.12, 0.25), sy + 0.0015, thick + 0.0007, Color(0.12, 0.11, 0.1))
	# the nails
	var ends := [-1.0] if snapped == 1 else [-1.0, 1.0]
	for sx: float in ends:
		var ys := [0.0] if snapped == 1 else [-ht * 0.45, ht * 0.45]
		for ny: float in ys:
			var nx := sx * (hl - 0.045)
			var head: Vector3 = xf * Vector3(nx, ny, thick + 0.002)
			KP.blob(iron, head, Vector3(0.0075, 0.0075, 0.003), Color(0.12, 0.11, 0.1))
			if rng.randf() < 0.45:
				var run := rng.randf_range(0.03, 0.07)
				var r0: Vector3 = xf * Vector3(nx, ny, thick + 0.0009)
				var r1 := r0 + Vector3(0, -minf(run, ht + ny - 0.01), 0)
				var s := Vector3(0.0035, 0, 0)
				CP._quad(st, r0 - s, r0 + s, r1 + s * 0.4, r1 - s * 0.4, Color(0.4, 0.2, 0.09), Vector3.BACK)


# A flat rectangle on a board's face (board space: x along, y across, z out), for grain and splits.
static func _flat(st: SurfaceTool, xf: Transform3D, x0: float, y0: float, x1: float, y1: float, z: float, col: Color) -> void:
	load("res://scripts/classic_props.gd")._quad(st, xf * Vector3(x0, y0, z), xf * Vector3(x1, y0, z), xf * Vector3(x1, y1, z), xf * Vector3(x0, y1, z), col, xf.basis * Vector3.BACK)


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
	# (the arc's first point is the last one above: twice over, the rod's rings there were turned two ways and
	# folded over each other, test_faces' "flipped" on every lever)
	for p: Vector3 in KP.arc(at + Vector3(-0.016, 0, 0.062), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.016, 0.0, PI * 0.5, 6).slice(1):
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


# The cards hanging inside a shop door's glass (Ted, Dec 6: "a nicer generic hours sign"), by HOURS number:
# [width, height, header, header colour, lines]. A line is [text, capital height, ink ("" = the card's), bold]
# or, for the hours table, ["row", left, right]; ["clock"] draws a little clock face.
const RED := Color(0.74, 0.11, 0.08)
const GREEN := Color(0.1, 0.27, 0.19)
const NAVY := Color(0.11, 0.17, 0.3)
const CARDS := {
	1: [0.27, 0.15, "", RED, [["OPEN", 0.064, "red", 0.7], ["please come in", 0.017, "", 0.2]]],
	2: [0.27, 0.15, "", RED, [["CLOSED", 0.05, "red", 0.7], ["please call again", 0.017, "", 0.2]]],
	3: [0.24, 0.27, "HOURS", GREEN, [["row", "Mon-Fri", "9-5"], ["row", "Sat", "9-5"], ["row", "Sun", "closed"], ["rule"], ["thank you!", 0.016, "", 0.2]]],
	4: [0.22, 0.24, "OPEN", NAVY, [["24", 0.072, "", 0.8], ["HOURS", 0.026, "", 0.5], ["7 days a week", 0.016, "", 0.2]]],
	5: [0.22, 0.25, "BACK IN", RED, [["clock"], ["5 MINUTES", 0.026, "", 0.5]]],
	6: [0.22, 0.22, "OPEN 7 DAYS", GREEN, [["every day", 0.02, "", 0.25], ["8am - 10pm", 0.03, "", 0.5], ["rule"], ["come on in", 0.016, "", 0.2]]],
	7: [0.24, 0.17, "SORRY", RED, [["we're closed", 0.03, "", 0.45], ["see you soon", 0.016, "", 0.2]]],
	8: [0.24, 0.17, "COME IN", GREEN, [["we're open!", 0.032, "", 0.5]]]}
const CREAM := Color(0.96, 0.94, 0.87)
const INK := Color(0.09, 0.09, 0.1)


# The card hanging inside the glass on a cord from a little sucker: a cream card with rounded corners and a
# printed border, a coloured header band where it has one, its lines under that.
static func _card(b: Dictionary, at: Vector3, hours: int) -> void:
	var KP = load("res://scripts/kitchen_parts.gd")
	var spec: Array = CARDS.get(hours, CARDS[1])
	var cw: float = spec[0]
	var ch: float = spec[1]
	var head: String = spec[2]
	var hc: Color = spec[3]
	var st: SurfaceTool = b["card"]
	var z := at.z
	_plate(st, at.x, at.y, cw, ch, 0.014, z, CREAM.darkened(0.08), true)          # (the card itself, both sides)
	_plate(st, at.x, at.y, cw - 0.012, ch - 0.012, 0.01, z + 0.0004, hc, false)      # printed border
	_plate(st, at.x, at.y, cw - 0.02, ch - 0.02, 0.007, z + 0.0008, CREAM, false)
	var top := at.y + ch * 0.5 - 0.01
	if head != "":
		var hh := 0.05
		_plate(st, at.x, top - hh * 0.5 - 0.004, cw - 0.034, hh, 0.005, z + 0.0012, hc, false)
		_text_flat(st, head, Vector3(at.x, top - hh * 0.5 - 0.004 - 0.011, z + 0.0016), 0.022, cw - 0.07, CREAM, 0.45)
		for sx in [-1.0, 1.0]:   # a little diamond either side
			var dx: float = at.x + sx * (cw * 0.5 - 0.03)
			var dy := top - hh * 0.5 - 0.004
			load("res://scripts/classic_props.gd")._tri(st, Vector3(dx - 0.006, dy, z + 0.0016), Vector3(dx, dy + 0.006, z + 0.0016), Vector3(dx + 0.006, dy, z + 0.0016), CREAM, Vector3.BACK)
			load("res://scripts/classic_props.gd")._tri(st, Vector3(dx - 0.006, dy, z + 0.0016), Vector3(dx + 0.006, dy, z + 0.0016), Vector3(dx, dy - 0.006, z + 0.0016), CREAM, Vector3.BACK)
		top -= hh + 0.012
	# the lines, spread evenly down what's left
	var lines: Array = spec[4]
	var tall := 0.0
	for ln: Array in lines:
		tall += _line_height(ln)
	var bottom := at.y - ch * 0.5 + 0.016
	var gap := maxf(0.0, (top - bottom - tall) / float(lines.size() + 1))
	var y := top - gap
	for ln: Array in lines:
		var lh := _line_height(ln)
		match str(ln[0]):
			"row":
				_text_flat(st, ln[1], Vector3(at.x - cw * 0.5 + 0.026, y - lh + 0.006, z + 0.0012), 0.017, cw * 0.42, INK, 0.3, -1)
				_text_flat(st, ln[2], Vector3(at.x + cw * 0.5 - 0.026, y - lh + 0.006, z + 0.0012), 0.017, cw * 0.36, INK, 0.3, 1)
				var x0: float = at.x - cw * 0.5 + 0.026 + float(glyphs(ln[1])[1]) * 0.017 + 0.007
				var x1: float = at.x + cw * 0.5 - 0.026 - float(glyphs(ln[2])[1]) * 0.017 - 0.007
				var dx := x0
				while dx <= x1:   # (dot leaders between)
					_box(st, dx - 0.0011, y - lh + 0.006, dx + 0.0011, y - lh + 0.0082, z + 0.0008, z + 0.0012, INK.lightened(0.3))
					dx += 0.007
			"rule":
				_box(st, at.x - cw * 0.3, y - lh * 0.5 - 0.0006, at.x + cw * 0.3, y - lh * 0.5 + 0.0006, z + 0.0008, z + 0.0012, hc)
			"clock":
				_clock(st, Vector3(at.x, y - lh * 0.5, z + 0.0008), lh * 0.42, hc)
			_:
				var ink: Color = hc if str(ln[2]) == "red" else INK
				if head == "" and str(ln[2]) != "red":
					ink = INK.lightened(0.15)
				_text_flat(st, ln[0], Vector3(at.x, y - lh + lh * 0.12, z + 0.0012), float(ln[1]), cw - 0.05, ink, float(ln[3]))
		y -= lh + gap
	# the cord up to the sucker
	var cord := Color(0.25, 0.22, 0.2)
	KP.tube(st, [at + Vector3(-0.06, ch * 0.5 - 0.004, -0.001), at + Vector3(0, ch * 0.5 + 0.09, -0.003)], 0.0015, cord, 5)
	KP.tube(st, [at + Vector3(0.06, ch * 0.5 - 0.004, -0.001), at + Vector3(0, ch * 0.5 + 0.09, -0.003)], 0.0015, cord, 5)
	KP.blob(st, at + Vector3(0, ch * 0.5 + 0.095, -0.004), Vector3(0.012, 0.012, 0.004), Color(0.8, 0.85, 0.9))
	for sx in [-0.06, 0.06]:   # (brass eyelets where the cord goes through)
		KP.blob(st, at + Vector3(sx, ch * 0.5 - 0.004, 0.0005), Vector3(0.004, 0.004, 0.0012), Color(0.75, 0.6, 0.3))


static func _line_height(ln: Array) -> float:
	match str(ln[0]):
		"row":
			return 0.03
		"rule":
			return 0.008
		"clock":
			return 0.085
	return float(ln[1]) * 1.25


# A rounded rectangle facing +z (and -z too when `both`), centred on cx, cy in the plane z.
static func _plate(st: SurfaceTool, cx: float, cy: float, w: float, h: float, r: float, z: float, col: Color, both: bool) -> void:
	var CP = load("res://scripts/classic_props.gd")
	var pts := []
	for k in 4:
		var c := Vector2(cx + (w * 0.5 - r) * (1.0 if k == 0 or k == 3 else -1.0), cy + (h * 0.5 - r) * (1.0 if k < 2 else -1.0))
		for j in 5:
			var a := PI * 0.5 * k + PI * 0.5 * j / 4.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
	var mid := Vector3(cx, cy, z)
	for i in pts.size():
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % pts.size()]
		CP._tri(st, mid, Vector3(p1.x, p1.y, z), Vector3(p0.x, p0.y, z), col, Vector3.BACK)
		if both:
			CP._tri(st, mid - Vector3(0, 0, 0.0015), Vector3(p0.x, p0.y, z - 0.0015), Vector3(p1.x, p1.y, z - 0.0015), col.darkened(0.1), Vector3.FORWARD)
	if both:
		# its edge, so the card is one closed sheet (Dec 15, test_faces: two faces 1.5 mm apart with an open rim; seen
		# through from behind). Its own smoothing group: the faces keep their flat shading.
		var KP = load("res://scripts/kitchen_parts.gd")
		KP.grp(st)
		for i in pts.size():
			var p0: Vector2 = pts[i]
			var p1: Vector2 = pts[(i + 1) % pts.size()]
			var e := (p1 - p0)
			if e.length() < 0.00001:
				continue
			var o := Vector2(e.y, -e.x)
			if o.dot((p0 + p1) * 0.5 - Vector2(cx, cy)) < 0.0:
				o = -o
			CP._quad(st, Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), Vector3(p1.x, p1.y, z - 0.0015), Vector3(p0.x, p0.y, z - 0.0015), col.darkened(0.05), Vector3(o.x, o.y, 0.0))
		KP.grp0(st)


# A little clock face: a ring, twelve ticks, hands at five past.
static func _clock(st: SurfaceTool, at: Vector3, r: float, col: Color) -> void:
	var CP = load("res://scripts/classic_props.gd")
	var ring := 24
	for i in ring:
		var a0 := TAU * i / ring
		var a1 := TAU * (i + 1) / ring
		var o0 := Vector3(cos(a0), sin(a0), 0)
		var o1 := Vector3(cos(a1), sin(a1), 0)
		var zz := Vector3(0, 0, 0.0004)
		CP._tri(st, at + o0 * r + zz, at + o1 * r + zz, at + o1 * r * 0.88 + zz, col, Vector3.BACK)
		CP._tri(st, at + o0 * r + zz, at + o1 * r * 0.88 + zz, at + o0 * r * 0.88 + zz, col, Vector3.BACK)
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-d.y, d.x, 0) * 0.0018
		var l0 := r * (0.68 if i % 3 == 0 else 0.74)
		_quad(st, at + d * l0 - s, at + d * r * 0.82 - s, at + d * r * 0.82 + s, at + d * l0 + s, INK, 0.0004)
	for hand in [[PI * 0.5 - TAU / 12.0, 0.8, 0.0022], [PI * 0.5 - TAU / 12.0 * 3.1, 0.52, 0.0032]]:   # (minute, hour)
		var d := Vector3(cos(hand[0]), sin(hand[0]), 0)
		var s := Vector3(-d.y, d.x, 0) * float(hand[2])
		_quad(st, at - d * r * 0.1 - s, at + d * r * float(hand[1]) - s * 0.3, at + d * r * float(hand[1]) + s * 0.3, at - d * r * 0.1 + s, INK, 0.0008)
	load("res://scripts/kitchen_parts.gd").blob(st, at + Vector3(0, 0, 0.001), Vector3(0.004, 0.004, 0.0008), col)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, dz: float) -> void:
	var CP = load("res://scripts/classic_props.gd")
	var z := Vector3(0, 0, dz)
	CP._tri(st, a + z, b + z, c + z, col, Vector3.BACK)
	CP._tri(st, a + z, c + z, d + z, col, Vector3.BACK)


# Lettering lying flat in the plane z = at.z: `h` the capital height, its baseline at at.y, squeezed to fit `fit`
# wide; centred on at.x (align 0), or starting (-1) or ending (1) there.
static func _text_flat(st: SurfaceTool, txt: String, at: Vector3, h: float, fit: float, col: Color, bold := 0.0, align := 0) -> void:
	var CP = load("res://scripts/classic_props.gd")
	var g := glyphs(txt)
	var tris: PackedVector2Array = g[0]
	var wide: float = g[1] * h
	var sx := minf(1.0, fit / maxf(wide, 0.001))
	var cx := at.x + float(align) * -wide * sx * 0.5
	var e := bold * 0.035 * h
	var shifts: Array = [Vector2.ZERO] if e < 0.0001 else [Vector2(e, e), Vector2(-e, e), Vector2(e, -e), Vector2(-e, -e)]
	for sh: Vector2 in shifts:
		for i in range(0, tris.size() - 2, 3):
			var p := []
			for j in 3:
				var q: Vector2 = tris[i + j] * h + sh
				p.append(Vector3(cx + q.x * sx, at.y + q.y, at.z))
			CP._tri(st, p[0], p[1], p[2], col, Vector3.BACK)


# ---------------- lettering ----------------

static var _glyph_cache := {}
static var _letters := {}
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


# A line of text from the game's font, letter by letter: [[triangles (capital height 1, baseline y = 0, x round
# the letter's own middle), where the letter's middle is (capital heights from the line's middle)]...], and the
# line's width in capital heights.
static func glyph_runs(txt: String) -> Array:
	glyphs("H")   # (sets _cap and _base)
	var key := "runs|" + txt
	if not _glyph_cache.has(key):
		var font := ThemeDB.fallback_font
		var whole := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
		var out := []
		var prev := 0.0
		for i in txt.length():
			var upto := font.get_string_size(txt.substr(0, i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
			var ch := txt.substr(i, 1)
			if ch.strip_edges() != "":
				if not _letters.has(ch):      # (each letter is cut into triangles once, whatever words it is in)
					_letters[ch] = _tm(ch)
				var raw: PackedVector2Array = _letters[ch]
				var tris := PackedVector2Array()
				for v in raw:
					tris.append(Vector2(v.x / _cap, (v.y - _base) / _cap))
				out.append([tris, ((prev + upto) * 0.5 - whole * 0.5) * 0.01 / _cap])
			prev = upto
		_glyph_cache[key] = [out, whole * 0.01 / _cap]
	return _glyph_cache[key]


# A polyline (metres) measured along: a point and a direction at s metres from its start (past the ends it goes on
# straight). The direction is the chord over `span` either side, so it turns smoothly round the path's corners.
static func _along(pts: Array, lens: Array, s: float) -> Vector2:
	var i := 0
	while i < pts.size() - 2 and s > lens[i + 1]:
		i += 1
	var a: Vector2 = pts[i]
	var b: Vector2 = pts[i + 1]
	var seg: float = lens[i + 1] - lens[i]
	return a + (b - a) * ((s - lens[i]) / maxf(seg, 0.0001))


# A shop window's lettering for one spot (SIGN_SPOTS), in metres round the spot's middle.
static func _lettering(text: String, style: int, spot: Array, per: Vector3) -> MeshInstance3D:
	var L: Array = LETTERS[style]
	if L[6]:
		text = text.to_upper()
	var key := "%s|%d|%s|%s" % [text, style, str(spot), str(per.snapped(Vector3.ONE * 0.001))]
	if not _signs.has(key):
		var CP = load("res://scripts/classic_props.gd")
		var KP = load("res://scripts/kitchen_parts.gd")
		var runs := glyph_runs(text)
		# the line, in metres round the spot's middle
		var pts := []
		if spot.size() > 6:
			for q: Vector2 in spot[6]:
				pts.append(Vector2((q.x - spot[0]) * per.x, (q.y - spot[1]) * per.y))
		elif absf(spot[5]) > 0.0001:
			for i in 17:
				var x: float = (float(i) / 16.0 - 0.5) * spot[3] * 1.4
				pts.append(Vector2(x * per.x, -spot[5] * x * x * per.y))
		else:
			pts = [Vector2(-spot[3] * 0.7 * per.x, 0.0), Vector2(spot[3] * 0.7 * per.x, 0.0)]
		var lens := [0.0]
		for i in range(1, pts.size()):
			lens.append(lens[i - 1] + (pts[i] - pts[i - 1]).length())
		var total: float = lens[lens.size() - 1]
		var room: float = total * 0.86 if spot.size() > 6 else spot[3] * per.x
		var narrow: float = L[5]
		var cap := minf(spot[4] * per.y, room / maxf(runs[1] * narrow, 0.001))   # (long lines come out smaller, never squeezed)
		var mid_s := total * 0.5
		var face: SurfaceTool = KP.begin()
		var edge: SurfaceTool = KP.begin()
		var bold: float = L[3] * 0.03 * cap
		var line := 0.07 * cap
		var layers := [[face, L[1], 0.0016, [Vector2.ZERO] if bold < 0.0001 else [Vector2(bold, bold), Vector2(-bold, bold), Vector2(bold, -bold), Vector2(-bold, -bold)]],
				[edge, L[2], 0.0008, [Vector2(line, line), Vector2(-line, line), Vector2(line, -line), Vector2(-line, -line)]]]
		for g: Array in runs[0]:
			var s: float = mid_s + float(g[1]) * cap * narrow
			var at := _along(pts, lens, s)
			var span := cap * 0.45
			var dir := (_along(pts, lens, s + span) - _along(pts, lens, s - span)).normalized()
			var up := Vector2(-dir.y, dir.x)
			var tris: PackedVector2Array = g[0]
			for lay in layers:
				for sh: Vector2 in lay[3]:
					for i in range(0, tris.size() - 2, 3):
						var p := []
						for j in 3:
							var q: Vector2 = tris[i + j]
							var x: float = (q.x + q.y * L[4]) * cap * narrow + sh.x
							var y: float = q.y * cap - cap * 0.5 + sh.y
							var w2 := at + dir * x + up * y
							p.append(Vector3(w2.x, w2.y, lay[2]))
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


static var _poster_meshes := {}


# A shop's window cards (POSTERS) as one mesh, in mesh units round the building's own origin.
static func _posters(l: String, per: Vector3, cards: Array = []) -> Node3D:
	if cards.is_empty():
		cards = POSTERS.get(l, [])
	var key := "%s|%s|%d" % [l, str(per.snapped(Vector3.ONE * 0.001)), hash(str(cards))]
	var holder := Node3D.new()
	holder.name = "Posters"
	holder.scale = Vector3(1.0 / per.x, 1.0 / per.y, 1.0 / per.z)
	if not _poster_meshes.has(key):
		var KP = load("res://scripts/kitchen_parts.gd")
		var CP = load("res://scripts/classic_props.gd")
		var st: SurfaceTool = KP.begin()
		for spec: Array in cards:
			var xf := Transform3D(Basis(Vector3.BACK, deg_to_rad(spec[5])), Vector3(spec[0] * per.x, spec[1] * per.y, spec[2] * per.z))
			KP.into(st, xf, func(t: SurfaceTool): _poster_card(t, spec, per))
		_poster_meshes[key] = CP._end(st, false)
	var mi := MeshInstance3D.new()
	mi.name = "Cards"
	mi.mesh = _poster_meshes[key]
	mi.material_override = _mat("card")
	mi.set_meta("no_grime", true)
	mi.set_meta("no_collide", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	return holder


# One window card, at the origin facing +z: a printed border and its lines stacked down it.
static func _poster_card(st: SurfaceTool, spec: Array, per: Vector3) -> void:
	var w: float = spec[3] * per.x
	var h: float = spec[4] * per.y
	var bg: Color = spec[6]
	var ink: Color = spec[7]
	var m := minf(w, h)
	_plate(st, 0.0, 0.0, w, h, m * 0.05, 0.0, bg, false)
	_plate(st, 0.0, 0.0, w - m * 0.09, h - m * 0.09, m * 0.04, 0.0004, ink, false)
	_plate(st, 0.0, 0.0, w - m * 0.13, h - m * 0.13, m * 0.03, 0.0008, bg, false)
	var lines: Array = spec[8]
	var sizes := []   # (a line too long for the card comes out smaller, never squeezed)
	var tall := 0.0
	for ln: Array in lines:
		var lh := minf(float(ln[1]) * h, w * 0.76 / maxf(float(glyphs(ln[0])[1]), 0.001))
		sizes.append(lh)
		tall += lh
	var gap := (h * 0.8 - tall) / float(lines.size() + 1)
	var y := h * 0.4 - gap
	for i in lines.size():
		var lh: float = sizes[i]
		_text_flat(st, lines[i][0], Vector3(0.0, y - lh, 0.0012), lh, w * 0.8, ink, float(lines[i][2]))
		y -= lh + gap
