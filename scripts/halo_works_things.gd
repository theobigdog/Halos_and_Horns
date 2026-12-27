# The smaller machines of the map Halo Works (halo_works_pieces.gd): the foundry pot, the polishing bench, the overhead rail that carries
# finished halos through the hall, the signs.
# STAND-IN: boxes at the true sizes. The interface stays; the drawing is replaced.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")

const POT := Vector3(2.8, 3.0, 2.0)        # a pot of molten gold slung in its frame
const WHEEL := Vector3(2.0, 1.45, 0.9)     # a bench with two buffing wheels
const RAIL := Vector3(6.0, 1.3, 0.9)       # any length (x): track on top, halos hanging from it; origin the bottom middle
const LOOKS := {
	"hw_pot": ["Full, glowing", "Cooling, a crust on it", "Empty and cold"],
	"hw_wheel": ["Two wheels", "Two wheels, at rest"],
	"hw_rail": ["Halos on their way"],
	"hw_sign": ["Halo Works", "Days without a fall: 0", "Foundry", "Polishing", "Quality control", "Packing & shipping", "Rejects", "Stores", "Lockers", "Hands clear", "Belt rules", "Way out"],
}
# width, height and depth of each sign, its foot at y 0 and its back at z 0
const SIGNS := [Vector3(6.0, 1.5, 0.14), Vector3(2.4, 1.3, 0.08), Vector3(2.4, 0.5, 0.06), Vector3(2.4, 0.5, 0.06), Vector3(2.4, 0.5, 0.06), Vector3(2.8, 0.5, 0.06),
	Vector3(2.4, 0.5, 0.06), Vector3(2.4, 0.5, 0.06), Vector3(2.4, 0.5, 0.06), Vector3(1.2, 0.9, 0.04), Vector3(1.0, 1.3, 0.04), Vector3(1.6, 0.42, 0.05)]


static func owns(b: String) -> bool:
	return b.begins_with("ht_")


static func material(b: String) -> Material:
	return FK.material(b)


static func materials() -> Array:
	return []


static func dress(_mi: MeshInstance3D, _b: String) -> void:
	pass


static func build(k: Dictionary, kind: String, look: int, d: Vector3) -> void:
	for s: Array in solids(kind, look, d):
		F.board(FK.s(k, "x_lacquer"), s[1], (s[0] as BoxShape3D).size, Color(0.8, 0.62, 0.3, 1.0), 0, 0.01, 0.0)


# [[shape, where, is it glass], ...]
static func solids(kind: String, look: int, d: Vector3) -> Array:
	var b := BoxShape3D.new()
	if kind == "hw_sign":
		b.size = SIGNS[look]
		return [[b, Vector3(0, b.size.y * 0.5, b.size.z * 0.5)]]
	b.size = d
	return [[b, Vector3(0, d.y * 0.5, 0)]]
