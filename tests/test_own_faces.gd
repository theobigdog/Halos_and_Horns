# One piece of a map with two faces of its OWN in one plane that don't look the same: they fight over every pixel and flicker (Dec 26: the arches of
# the resort's hotel, where the frame and the wall's inner side shared the last 3 cm). test_map_faces.gd compares two different pieces; this
# is the same sum inside each piece of every map, each kind and look once.
#   godot --headless -s res://tests/test_own_faces.gd [-- --maps=last_resort --file=C:/some/map.json --all --spots=C:/some/spots.json]
# What counts was tried out on a graphics card (Dec 26: two squares a hair apart, 3 to 60 m off, square on to nearly edge on):
#   - 0.15 mm apart never fought anywhere, 0.1 mm only at 60 m, 0.05 mm from 25 m off, 0 mm at any distance. So OWN_NEAR.
#   - two see-through films (dirt on a wall) are drawn one over the other in a set order: they never fight.
#   - UV2.x is a running number that keeps smooth edges apart (kitchen_parts.gd), nothing a shader draws by: only the small numbers of a kit that
#     picks its stuff by it count (fewer than STUFFS), and only where the shader reads it.
# Each two triangles are measured where they lie over each other (slack), not by how far each one's plane is from the map's middle: that called
# boards 0.3 mm apart, and tilted ones 9 mm apart, one plane.
# Not a fault: the strip on the edge of the barn's hay door's frame, four meters up at the back, that view.gd --spots said jumps by 2.5 %. The eye
# it picks for that place hangs less than 7 mm off the wall and looks along it: a tenth of a millimeter moves the boards right in front of it by
# several dots. From 25 cm off, about as near as a player's camera gets, no edge moves (0.00 % with each piece in one plain color), only fine paint lines.
# To see for yourself: --spots=<file>, then tools/new_maps/view.gd --spots=<file> draws every place and measures it.
extends "res://tests/test_map_faces.gd"

const OWN_NEAR := 0.0001     # m
const STUFFS := 1000

# What is left, each looked at with tools/new_maps/view.gd --spots (Dec 27): [the piece, one look, the other, why] (* and ? as in a file's name)
const OWN := [
	["building neon_wall *", "Neon s0 ??? u?", "Neon s0 ??? u?", "the ends of its tubes: a few dots, in their own light"],
	["model medieval/building_home_B_*", "Stone s0 ???", "Stone s0 ???", "two stones of one gray, flush: only their grain changes places"],
	["building crooked_crypt *", "CryptStone s0 ???", "CryptStone s0 ???", "the rims of its slits, five meters up: a finger wide"],
	["building swamp_stump *", "Shape s0 ???", "Shape s0 ???", "roots through one another: still"],
	["building dc_wall *", "m_gloss *", "m_gloss *", "the top of the room's wall, over everybody's head: still"],
	["model city/car_pickup *", "Taillamps *", "@MeshInstance3D* #ff140d s0", "its tail lamps, lit: the glowing lens is the same one drawn 2 mm bigger (models.gd car_lights, `grow`), which this sum doesn't see"],
]

var _seen := {}      # meshes looked at already
var _reads := {}     # material -> [is it a film, does it draw by the corners' color, by UV2.x]


func _initialize() -> void:
	near = OWN_NEAR
	slack = 0.001    # (_bits rounds to half of that, in both: shingles of one color a third of a millimeter apart are one bit, measured by its first triangle)
	super()


func _known(_map: String) -> Array:
	return OWN.map(func(k: Array) -> Array: return ["%s (%s)" % [k[0], k[1]], "%s (%s)" % [k[0], k[2]], k[3]])


# Two pieces made for this check, each of two lumps (one color, all within half a millimeter, numbered past STUFFS as late in a run): what
# counts is how far apart the boards that lie over each other are, not the first ones of their lumps.
func _planted() -> void:
	check(_boards([-0.2, 0.15], [0.24, 0.2]) == 1, "planted: two boards 0.05 mm apart are found, their lumps' first ones 0.44 mm apart")
	check(_boards([0.0, -0.1], [0.03, 0.2]) == 0, "planted: two boards 0.3 mm apart are left alone, their lumps' first ones 0.03 mm apart")


# [the height in mm of a board off by itself, of one in the middle] for each of two colors: how many pairs are found?
func _boards(one: Array, other: Array) -> int:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var number := STUFFS * 5
	for lump: Array in [[one, Color(0.33, 0.33, 0.27), -1.0], [other, Color(0.33, 0.27, 0.27), 1.0]]:
		for i in 2:
			number += 1
			for c: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
				st.set_color(lump[1])
				st.set_uv2(Vector2(number, 0.0))
				st.add_vertex(Vector3((0.0 if i == 1 else float(lump[2])) + c.x * 0.1, c.y * 0.1, float(lump[0][i]) * 0.001))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	st.set_material(m)
	var world := Node3D.new()
	var piece := MeshInstance3D.new()
	piece.mesh = st.commit()
	piece.transform = Transform3D(Basis.from_euler(Vector3(0.6, 0.14, 0.0)), Vector3(8.6, 2.73, -20.6))   # (where the outhouse stands)
	world.add_child(piece)
	root.add_child(world)
	var n := pairs(world).size()
	world.free()
	return n


func _said() -> String:
	return "no piece has two faces of its own in one plane that differ and can be seen"


# Each mesh once, on whichever map it comes first.
func _wanted(piece: Node3D) -> bool:
	var fresh := false
	for g in [piece] + piece.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null
		if mesh != null and not _seen.has(mesh):
			_seen[mesh] = true
			fresh = true
	return fresh


func _apart(a: Array, b: Array) -> bool:
	return a[0] == b[0] and a[5] != b[5] and not (a[5].begins_with("film ") and b[5].begins_with("film "))


# The flat bits of a mesh, by plane and by how they look (their color, and which of the shader's stuffs they are).
func _bits(mesh: Mesh) -> Array:
	if _plates.has(mesh):
		return _plates[mesh]
	var out := []
	for s in mesh.get_surface_count():
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var mat := mesh.surface_get_material(s)
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix = arr[Mesh.ARRAY_INDEX]
		if ix == null or (ix as PackedInt32Array).is_empty():
			ix = PackedInt32Array(range(v.size()))
		var tint = arr[Mesh.ARRAY_COLOR]
		var stuff = arr[Mesh.ARRAY_TEX_UV2]
		var by := {}
		for t in range(0, ix.size() - 2, 3):
			var p := v[ix[t]]
			var q := v[ix[t + 1]]
			var r := v[ix[t + 2]]
			var n := (r - p).cross(q - p)
			var two := n.length()
			if two < 0.00004:
				continue
			n /= two
			var col := ""
			if tint != null and not (tint as PackedColorArray).is_empty():
				var c: Color = tint[ix[t]]
				col = " %x%x%x" % [roundi(c.r * 15.0), roundi(c.g * 15.0), roundi(c.b * 15.0)]
			var kind := ""
			if stuff != null and not (stuff as PackedVector2Array).is_empty() and absf(stuff[ix[t]].x) < STUFFS:
				kind = " u%d" % roundi(stuff[ix[t]].x)
			var key := [roundi(n.x * 200.0), roundi(n.y * 200.0), roundi(n.z * 200.0), roundi(n.dot(p) * 2000.0), col, kind]
			if not by.has(key):
				by[key] = [n, 0.0, PackedVector3Array()]
			by[key][1] += two * 0.5
			by[key][2].append_array([p, q, r])
		var two_sided: bool = mat is BaseMaterial3D and mat.cull_mode == BaseMaterial3D.CULL_DISABLED
		for key in by:
			if by[key][1] >= PLATE:
				out.append([by[key][0], 0.0, by[key][2], two_sided, s, mat, key[4], key[5]])
	_plates[mesh] = out
	return out


func _mat(g: GeometryInstance3D, bit: Array) -> String:
	var word := super(g, bit)
	if word == "-":
		return word
	var m: Material = g.material_override
	if m == null and g is MeshInstance3D:
		m = (g as MeshInstance3D).get_surface_override_material(bit[4])
	if m == null:
		m = bit[5]
	if not _reads.has(m):
		_reads[m] = _what(m)
	var r: Array = _reads[m]
	return ("film " if r[0] else "") + word + " s%d" % bit[4] + (bit[6] if r[1] else "") + (bit[7] if r[2] else "")


func _what(m: Material) -> Array:
	if m is BaseMaterial3D:
		return [m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and m.depth_draw_mode != BaseMaterial3D.DEPTH_DRAW_ALWAYS, m.vertex_color_use_as_albedo, false]
	if m is ShaderMaterial and m.shader != null:
		var code := ""
		for line: String in m.shader.code.replace("\r", "").split("\n"):
			code += line.get_slice("//", 0) + "\n"
		var film := RegEx.create_from_string("\\bALPHA\\s*[*+-]?=").search(code) != null
		for solid: String in ["depth_draw_always", "ALPHA_SCISSOR_THRESHOLD", "ALPHA_HASH_SCALE", "depth_prepass_alpha", "alpha_to_coverage"]:
			film = film and not code.contains(solid)
		return [film, code.contains("COLOR"), RegEx.create_from_string("\\bUV2\\b").search(code) != null]
	return [false, true, true]
