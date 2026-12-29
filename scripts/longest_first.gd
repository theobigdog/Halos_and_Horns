# Under a map's loading screen: the few shaders with a very long text, asked for as soon as a piece with one is made, while the rest of the
# pieces are still on their way. One pipeline is made on one core, however many there are: asked for with everything else as the map stood
# there, the ground's (94,000 characters) was the last to be ready, and all the others waited 6 to 8 s for it (Dec 29).
# An unseen look-alike of the piece's part, with the same mesh and materials, in a little world of its own.
extends SubViewport

const FirstDraw = preload("res://scripts/first_draw.gd")
const LONG := 30000   # characters (a first guess): the ground, a flame or two
var asked := 0
var _pieces := {}
var _looks := {}
var _long := {}       # a shader's number -> is its text that long?


func _init() -> void:
	name = "LongestFirst"
	size = Vector2i(16, 16)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(Camera3D.new())


# `made`: number -> [the piece as the map has it, its node] (main._map_work)
func look(made: Dictionary) -> void:
	for n in made:
		if _pieces.has(n) or not is_instance_valid(made[n][1]):
			continue
		_pieces[n] = true
		for g: GeometryInstance3D in FirstDraw.parts(made[n][1]):
			if g is MeshInstance3D and g.mesh != null and _is_long(g) and not _looks.has(FirstDraw._look(g)):
				_looks[FirstDraw._look(g)] = true
				_ask(g)


func _is_long(g: MeshInstance3D) -> bool:
	for i in g.mesh.get_surface_count():
		var m := g.get_active_material(i) as ShaderMaterial
		if m == null or m.shader == null:
			continue
		var id := m.shader.get_instance_id()
		if not _long.has(id):
			_long[id] = m.shader.code.length() > LONG
		if _long[id]:
			return true
	return false


func _ask(g: MeshInstance3D) -> void:
	var alike := MeshInstance3D.new()
	alike.mesh = g.mesh
	alike.cast_shadow = g.cast_shadow
	alike.material_override = g.material_override
	for i in g.mesh.get_surface_count():
		alike.set_surface_override_material(i, g.get_surface_override_material(i))
	add_child(alike)
	RenderingServer.instance_set_visible(alike.get_instance(), false)
	asked += 1
	render_target_update_mode = SubViewport.UPDATE_ONCE   # (asked for as it is drawn round)
