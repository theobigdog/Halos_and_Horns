# STAND-IN, to be replaced.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const L = preload("res://scripts/tall/cadet_look.gd")

static var _cache := {}


static func add_upper(sk: Skeleton3D, variant: String) -> void:
	K.put(sk, "Cadet_Suit", _mesh(true), _mat(variant))


static func add_lower(sk: Skeleton3D, variant: String) -> void:
	K.put(sk, "Cadet_Legs", _mesh(false), _mat(variant))


static func materials(variant: String) -> Array:
	return [_mat(variant)]


static func _mat(variant: String) -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = L.hex(variant, "suit")
	return m


static func _mesh(up: bool) -> ArrayMesh:
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color.WHITE, 0.0)
	if up:
		M.torso(b, 48, 1.0)
	for s: float in [-1.0, 1.0]:
		b.group()
		if up:
			M.arm(b, s)
			M.hand(b, s)
		else:
			M.leg(b, s)
			M.foot(b, s)
	return b.commit()
