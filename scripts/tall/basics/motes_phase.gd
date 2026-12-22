# Sets one body's little particles (motes.gd) going at their own moment. The piece cache keeps ONE scene per head and
# every player with that head loads it, so their particles all moved exactly in step. When it enters the tree each copy
# takes its own material with its own `phase` (seconds added to the shader's TIME), once. A plain count, not a random
# number: nothing else's luck is touched, and it needn't match between screens.
extends MultiMeshInstance3D

static var _count := 0


func _ready() -> void:
	var m := material_override as ShaderMaterial
	if m == null:
		return
	_count += 1
	m = m.duplicate() as ShaderMaterial
	m.set_shader_parameter("phase", fposmod(_count * 37.73, 211.0))
	material_override = m
