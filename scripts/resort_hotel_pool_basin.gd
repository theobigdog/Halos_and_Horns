# The resort's pool on a map (resort_hotel_pool.gd builds it and calls this Basin): made again when it gets another size. In a script of its own,
# so that a finished one (finished_pieces.gd) is put back without the building one.
extends Node3D

@export var look := 0
@export var made_at := Vector3.ONE
@export var bars := true
@export var board := true


func _init() -> void:
	set_notify_local_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and get_child_count() > 0 and not scale.is_equal_approx(made_at):
		load("res://scripts/resort_hotel_pool.gd").fit(self)


# The outline of deep water (what water_deep.gd asks of one).
class Plan:
	var poly := PackedVector2Array()
	var rounded := true

	func out(x: float, z: float) -> float:
		return -1.0 if Geometry2D.is_point_in_polygon(Vector2(x, z), poly) else 1.0
