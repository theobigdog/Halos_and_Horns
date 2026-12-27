# The stage of choir_pieces.gd: the stage floor over its trap room, the orchestra pit's walls and rail, the fly bridge. (Not built yet.)
extends RefCounted

const STAGE := Vector3(22.0, 3.4, 12.0)
const PIT := Vector3(18.0, 2.45, 5.0)
const BRIDGE := Vector3(22.0, 1.3, 1.5)
const LOOKS := {}


static func has(kind: String) -> bool:
	return kind in ["choir_stage", "choir_pit", "choir_bridge"]


static func build(_k: Dictionary, _kind: String, _look: int, _d: Vector3) -> void:
	pass


static func solids(_kind: String, _look: int, _d: Vector3) -> Array:
	return []
