# STAND-IN, to be replaced.
extends RefCounted

const T = preload("res://scripts/tall/disco_angel_halo.gd")


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return T.crown(hull_pts)


static func materials() -> Array:
	return []
