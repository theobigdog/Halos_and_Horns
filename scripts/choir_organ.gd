# The Great Organ of the opera house and the console it is played from. (Not built yet.)
extends RefCounted

const SIZE := Vector3(26.8, 10.35, 1.8)
const KEYS := Vector3(2.6, 1.9, 1.3)


static func owns(_b: String) -> bool:
	return false


static func material(_b: String) -> Material:
	return null


static func materials() -> Array:
	return []


static func dress(_mi: MeshInstance3D, _b: String) -> void:
	pass


static func organ(_k: Dictionary) -> void:
	pass


static func organ_solids() -> Array:
	return []


static func keys(_k: Dictionary) -> void:
	pass


static func keys_solids() -> Array:
	return []
