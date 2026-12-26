# STAND-IN, to be replaced.
extends RefCounted

const T = preload("res://scripts/tall/disco_angel_wings.gd")


static func wings() -> Node3D:
	return T.wings()


static func materials() -> Array:
	return []
