# The furniture of choir_pieces.gd: folding seats, the big curtain, painted scenery, side drapes, carpet, signs, the front doors. (Not built yet.)
extends RefCounted

const LOOKS := {}


static func has(kind: String) -> bool:
	return kind in ["choir_seats", "choir_curtain", "choir_scene", "choir_drape", "choir_runner", "choir_sign", "choir_doors"]


static func build(_k: Dictionary, _kind: String, _look: int, _d: Vector3) -> void:
	pass


static func solids(_kind: String, _look: int, _d: Vector3) -> Array:
	return []
