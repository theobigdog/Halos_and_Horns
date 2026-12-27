# STAND-IN for the catwalk of the map Halo Works (halo_works_pieces.gd).
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const DECK := Vector3(3.0, 0.3, 2.2)
const DECKS := ["Rail on both sides", "Rail in front", "No rail"]
const STAIR := Vector3(7.2, 5.05, 1.2)
const STAIRS := ["Up to the right", "Up to the left"]


static func owns(b: String) -> bool:
	return b.begins_with("hk_")


static func material(b: String) -> Material:
	return FK.material(b)


static func materials() -> Array:
	return []


static func dress(_mi: MeshInstance3D, _b: String) -> void:
	pass


static func deck(k: Dictionary, w: float, d: float, _look: int) -> void:
	F.board(FK.s(k, "x_lacquer"), Vector3(0, 0.15, 0), Vector3(w, 0.3, d), Color(0.4, 0.5, 0.6))


static func deck_solids(w: float, d: float, _look: int) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(w, 0.3, d)
	return [[b, Vector3(0, 0.15, 0)]]


static func stair(k: Dictionary, _look: int) -> void:
	F.board(FK.s(k, "x_lacquer"), STAIR * 0.5 * Vector3(0, 1, 0), STAIR, Color(0.4, 0.5, 0.6))


static func stair_solids(_look: int) -> Array:
	var b := BoxShape3D.new()
	b.size = STAIR
	return [[b, STAIR * 0.5 * Vector3(0, 1, 0)]]
