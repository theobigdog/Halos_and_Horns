# STAND-IN, to be replaced.
extends RefCounted

const T = preload("res://scripts/tall/theo_demon_horns.gd")


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return T.crown(hull_pts)


static func materials() -> Array:
	return []
