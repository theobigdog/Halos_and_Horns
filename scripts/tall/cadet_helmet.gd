# STAND-IN, to be replaced.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const L = preload("res://scripts/tall/cadet_look.gd")

const C := Vector3(0, 2.13, 0.01)
const R := 0.17


static func add(sk: Skeleton3D, variant: String) -> void:
	var s := SphereMesh.new()
	s.radius = R
	s.height = R * 2.0
	K.hang(sk, "head", "Cadet_Helmet", s, materials(variant)[0]).get_child(0).transform = K.space("head") * Transform3D(Basis(), C)


static func materials(variant: String) -> Array:
	var m := StandardMaterial3D.new()
	m.albedo_color = L.hex(variant, "glass")
	return [m]


static func hull() -> PackedVector3Array:
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for i in 9:
		for j in 16:
			var e := PI * i / 8.0
			var a := TAU * j / 16.0
			out.append(to_bone * (C + Vector3(sin(e) * cos(a), cos(e), sin(e) * sin(a)) * R))
	return out
