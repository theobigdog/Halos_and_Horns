# The rooms of museum_pieces.gd (read its header): walls, doorways, hatches, vents, ceilings, the dome, columns.
# STAND-IN: plain boxes at the true sizes, so the map can be laid out. The interface below stays; the drawing is replaced.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")

const ROOMS := ["Great hall: cream, blue and gold", "Paintings: green damask", "Modern art: white", "Arms: stone and oak", "Lost worlds: painted rock", "Everyday life and shop: striped paper", "Storeroom: limewashed brick"]
const CEILINGS := ["Great hall: plaster coffers", "Skylight panels", "Dark, with spotlights on rails"]
const COLUMNS := ["Under a balcony (4 m)", "Tall (8 m)"]
const HT := 0.075                       # half a wall facing's thickness
const DOOR_H := 2.5                     # how high a doorway is, if its wall lets it
const ARCH_H := 3.4                     # ...and one as wide as a hall
const DOOR_SIDE := 0.6                  # the wall left each side of it
const HATCH := Vector2(1.1, 1.3)        # both teams: an angel is 0.70 m wide, 1.05 crouched
const VENT := Vector2(0.55, 0.85)       # demons only: 0.46 m wide, 0.70 crouched
const DOME := Vector3(24.0, 5.2, 24.0)  # the dome with the square ceiling round it: its underside at 0
const DOME_R := 8.0                     # its round opening
const TINT := [Color(0.86, 0.8, 0.68), Color(0.12, 0.26, 0.2), Color(0.92, 0.92, 0.9), Color(0.5, 0.47, 0.43), Color(0.1, 0.24, 0.27), Color(0.72, 0.5, 0.36), Color(0.72, 0.66, 0.57)]


static func owns(b: String) -> bool:
	return b.begins_with("mr_")


static func material(_b: String) -> Material:
	return null


static func materials() -> Array:
	return []


static func dress(_mi: MeshInstance3D, _b: String) -> void:
	pass


# The hole in a wall w x h: what = "wall" (none), "opening", "hatch", "vent". x from its left edge, y from the floor.
static func hole(w: float, h: float, what: String) -> Rect2:
	match what:
		"hatch": return Rect2(-HATCH.x * 0.5, 0.0, HATCH.x, HATCH.y)
		"vent": return Rect2(-VENT.x * 0.5, 0.0, VENT.x, VENT.y)
		"opening":
			var o := maxf(w - DOOR_SIDE * 2.0, 1.2)
			return Rect2(-o * 0.5, 0.0, o, minf(clampf(o * 0.7, DOOR_H, ARCH_H), h - 0.3))
	return Rect2()


static func wall(k: Dictionary, w: float, h: float, room: int, what: String) -> void:
	var o := hole(w, h, what)
	for r: Rect2 in _less(Rect2(-w * 0.5, 0.0, w, h), o):
		_box(k, Vector3(r.get_center().x, r.get_center().y, 0.0), Vector3(r.size.x, r.size.y, HT * 2.0), TINT[room])


static func wall_solids(w: float, h: float, _room: int, what: String) -> Array:
	var out := []
	for r: Rect2 in _less(Rect2(-w * 0.5, 0.0, w, h), hole(w, h, what)):
		out.append(_solid(r.position.x, r.end.x, r.position.y, r.end.y, -HT, HT))
	return out


# How far a ceiling's slab lies over its underside (its beams hang down to y 0).
static func ceiling_up(look: int) -> float:
	return [0.3, 0.12, 0.25][look]


# Where its lamps hang, from its middle; LAMP_DROP: how far under its underside.
const LAMP_DROP := [0.0, 0.0, 0.25]

static func ceiling_lamps(w: float, d: float, _look: int) -> Array:
	var out := []
	var nx := maxi(roundi(w / 6.0), 1)
	var nz := maxi(roundi(d / 6.0), 1)
	for i in nx:
		for j in nz:
			out.append(Vector2(-w * 0.5 + w * (i + 0.5) / nx, -d * 0.5 + d * (j + 0.5) / nz))
	return out


static func ceiling(k: Dictionary, w: float, d: float, look: int) -> void:
	_box(k, Vector3(0, ceiling_up(look) + 0.1, 0), Vector3(w, 0.2, d), [Color(0.8, 0.76, 0.68), Color(0.85, 0.88, 0.92), Color(0.1, 0.1, 0.12)][look])


static func ceiling_solids(w: float, d: float, look: int) -> Array:
	return [_solid(-w * 0.5, w * 0.5, ceiling_up(look), ceiling_up(look) + 0.2, -d * 0.5, d * 0.5)]


static func dome(k: Dictionary) -> void:
	for s: Array in dome_solids():
		if s[0] is BoxShape3D:
			_box(k, s[1], s[0].size, Color(0.8, 0.76, 0.68) if s[1].y < 1.0 else Color(0.35, 0.5, 0.75))


static func dome_solids() -> Array:
	var h := DOME.x * 0.5
	var r := DOME_R
	return [_solid(-h, h, 0.3, 0.5, -h, -r), _solid(-h, h, 0.3, 0.5, r, h), _solid(-h, -r, 0.3, 0.5, -r, r), _solid(r, h, 0.3, 0.5, -r, r),
			_solid(-r - 0.2, r + 0.2, 0.5, 4.8, -r - 0.2, -r), _solid(-r - 0.2, r + 0.2, 0.5, 4.8, r, r + 0.2),
			_solid(-r - 0.2, -r, 0.5, 4.8, -r, r), _solid(r, r + 0.2, 0.5, 4.8, -r, r), _solid(-r, r, 4.6, 4.8, -r, r)]


static func column_height(look: int) -> float:
	return [4.0, 8.0][look]


static func column(k: Dictionary, look: int) -> void:
	_box(k, Vector3(0, column_height(look) * 0.5, 0), Vector3(0.5, column_height(look), 0.5), Color(0.1, 0.2, 0.45))


static func column_solids(look: int) -> Array:
	return [_solid(-0.25, 0.25, 0.0, column_height(look), -0.25, 0.25)]


# ----------------------------------------------------------------

static func _box(k: Dictionary, c: Vector3, s: Vector3, col: Color) -> void:
	F.board(FK.s(k, "x_room"), c, s, Color(col.r, col.g, col.b, 0.88), 0, 0.004, 0.0)


static func _solid(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(x1 - x0, y1 - y0, z1 - z0)
	return [b, Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5, false]


# The rectangle r less `hole`: up to four rectangles.
static func _less(r: Rect2, cut: Rect2) -> Array:
	var h := r.intersection(cut) if cut.size != Vector2.ZERO else Rect2()
	if h.size.x <= 0.0001 or h.size.y <= 0.0001:
		return [r]
	var out := []
	if h.position.x - r.position.x > 0.0005:
		out.append(Rect2(r.position.x, r.position.y, h.position.x - r.position.x, r.size.y))
	if r.end.x - h.end.x > 0.0005:
		out.append(Rect2(h.end.x, r.position.y, r.end.x - h.end.x, r.size.y))
	if h.position.y - r.position.y > 0.0005:
		out.append(Rect2(h.position.x, r.position.y, h.size.x, h.position.y - r.position.y))
	if r.end.y - h.end.y > 0.0005:
		out.append(Rect2(h.position.x, h.end.y, h.size.x, r.end.y - h.end.y))
	return out
