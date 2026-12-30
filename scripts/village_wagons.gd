# The wagons of a medieval street (village_street.gd lists them and puts them up).
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const MS = preload("res://scripts/medieval_shapes.gd")


const OWN := []   # (buckets with a material of this file's own)


# (null: fine_kit.gd's)
static func material(_bucket: String) -> Material:
	return null


static func draw(_id: String, k: Dictionary) -> void:
	MS._slab(k, Vector3(0, 0.5, 0), Vector3(1.6, 1.0, 3.0), MS.OAK)
