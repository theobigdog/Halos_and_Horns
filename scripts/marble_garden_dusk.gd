# Tells the shared gold how dark it is, as cloud_houses_night.gd does; there may be a hundred of these pieces on a map (marble_garden.gd hangs one
# on each and calls it Dusk), so only one of them listens, and hands over to another when it goes.
# It tells whatever of the cloud houses' materials is there just then, and again when one more comes along: a finished map (finished_pieces.gd)
# brings only those it needs, and the houses' script is not read for the rest.
extends "res://scripts/cloud_houses_night.gd"

const More = preload("res://scripts/finish2_b12_mats.gd")

static var _on_duty: Node
static var _many := -1     # how many materials there were when it told them last


func _enter_tree() -> void:
	add_to_group("marble_garden_dusk")
	var free := not is_instance_valid(_on_duty) or not _on_duty.is_inside_tree()
	if free:
		_on_duty = self
	set_process(free)


func _ready() -> void:   # (the engine turns _process on just before this)
	set_process(_on_duty == self)


func _exit_tree() -> void:
	if _on_duty != self:
		return
	_on_duty = null
	for n: Node in get_tree().get_nodes_in_group("marble_garden_dusk"):
		if n != self and not n.is_queued_for_deletion():
			_on_duty = n
			n.set_process(true)
			return


func _process(_delta: float) -> void:
	var n: float = Lamp.darkness
	var many := _mats.size() + More._mats.size()
	if n == _last and many == _many:
		return
	_last = n
	_many = many
	for b: String in NIGHT:
		for of: Dictionary in [_mats, More._mats]:
			if of.has(b):
				(of[b] as ShaderMaterial).set_shader_parameter("night", n)
