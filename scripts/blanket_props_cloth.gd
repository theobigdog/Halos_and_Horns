# A blanket on a map (blanket_props.gd builds it and calls this Cloth): made again when it gets another size, and it tells the grass where it lies.
# In a script of its own, so that a finished one (finished_pieces.gd) is put back without the building one and its patterns.
extends Node3D

const SIZE := Vector3(2.0, 0.04, 1.6)      # at size 1
const LEAST := 0.3         # its shortest side

@export var kind := ""
@export var look := 0
@export var lie := ""
@export var drape := ""
@export var made_at := Vector3.ONE
@export var picked := false            # Creative: its mouse feels it (Plants.pickable)


func _init() -> void:
	set_notify_local_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
		if kind != "" and not scale.is_equal_approx(made_at):
			load("res://scripts/blanket_props.gd").fit(self)
		if is_inside_tree():
			on_grass(self, true)
	elif what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_EXIT_TREE:
		on_grass(self, what == NOTIFICATION_ENTER_TREE)


# The grass under those that lie on it stays down (NatureLook.TUFT_SHADER): the first 24 of them, the same on every screen.
static var _spread := []        # the cloths now in a map
static var _telling := false


static func on_grass(c: Node3D, there: bool) -> void:
	_spread.erase(c)
	if there:
		_spread.append(c)
	if not _telling:
		_telling = true
		_tell.call_deferred()


static func _tell() -> void:
	_telling = false
	var at := PackedVector4Array()
	var way := PackedVector4Array()
	for c in _spread:
		if not is_instance_valid(c) or not c.is_inside_tree() or c.drape != "" or at.size() >= 24:
			continue
		var t: Transform3D = c.global_transform
		var x := Vector2(t.basis.x.x, t.basis.x.z).normalized()
		var h := cloth_size(t.basis.get_scale()) * 0.5
		at.append(Vector4(t.origin.x, t.origin.y, t.origin.z, 0.0))
		way.append(Vector4(x.x, x.y, h.x, h.y))
	var many := at.size()
	at.resize(24)
	way.resize(24)
	for m: ShaderMaterial in [load("res://scripts/ground_block.gd")._tufts_mat(), load("res://scripts/flora_meadow.gd")._tuft_mat()]:
		if many > 0:
			m.set_shader_parameter("cloth_at", at)
			m.set_shader_parameter("cloth_way", way)
		if many > 0 or m.get_shader_parameter("cloths") != null:
			m.set_shader_parameter("cloths", many)


static func cloth_size(s: Vector3) -> Vector2:
	return Vector2(maxf(SIZE.x * s.x, LEAST), maxf(SIZE.z * s.z, LEAST))
