# STAND-IN for the rooms of the map Halo Works (halo_works_pieces.gd).
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const ROOMS := ["Press hall", "Foundry", "Workshop: glazed tile", "Stores", "Packing", "Lockers", "Rejects"]
const CEILINGS := ["Steel trusses", "Boards on joists"]


static func owns(b: String) -> bool:
	return b.begins_with("hr_")


static func material(b: String) -> Material:
	return FK.material(b)


static func materials() -> Array:
	return []


static func dress(_mi: MeshInstance3D, _b: String) -> void:
	pass


static func wall(k: Dictionary, w: float, h: float, _room: int, _what: String) -> void:
	F.board(FK.s(k, "x_lacquer"), Vector3(0, h * 0.5, 0), Vector3(w, h, 0.15), Color(0.9, 0.86, 0.76))


static func wall_solids(w: float, h: float, _room: int, _what: String) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(w, h, 0.15)
	return [[b, Vector3(0, h * 0.5, 0)]]


static func ceiling(k: Dictionary, w: float, d: float, _look: int) -> void:
	F.board(FK.s(k, "x_lacquer"), Vector3(0, 0.1, 0), Vector3(w, 0.2, d), Color(0.6, 0.6, 0.6))


static func ceiling_solids(w: float, d: float, _look: int) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(w, 0.2, d)
	return [[b, Vector3(0, 0.1, 0)]]
