# The structures made for the maps Cloud Nine and The Last Resort (Dec 23 2026), behind one door: hollow_buildings.gd, building_looks.gd
# and editor.gd ask here, and each kind's own file does the work.
extends RefCounted

const PARTS := [preload("res://scripts/glory_dome.gd"), preload("res://scripts/cascade.gd"), preload("res://scripts/marble_garden.gd"),
		preload("res://scripts/cumulus.gd"), preload("res://scripts/beach_pieces.gd"), preload("res://scripts/resort_hotel.gd"), preload("res://scripts/beach_bar.gd"), preload("res://scripts/beach_foam.gd"),
		preload("res://scripts/day_care_pieces.gd"),   # (Dec 25: the map Cherub Day Care)
		preload("res://scripts/everything_must_go_pieces.gd")]


static func _of(kind: String) -> GDScript:
	for p: GDScript in PARTS:
		if p.KINDS.has(kind):
			return p
	return null


static func has(kind: String) -> bool:
	return _of(kind) != null


static func size(kind: String) -> Vector3:
	return _of(kind).size(kind)


static func looks(kind: String) -> Array:
	return _of(kind).looks(kind)


static func cats(kind: String) -> Array:
	return _of(kind).cats(kind)


static func make(kind: String, look := 0) -> Node3D:
	return _of(kind).make(kind, clampi(look, 0, maxi(looks(kind).size() - 1, 0)))


static func materials() -> Array:
	var out := []
	for p: GDScript in PARTS:
		out.append_array(p.materials())
	return out
