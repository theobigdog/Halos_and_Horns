# The display things of museum_pieces.gd: pedestals, glass cases, the queue rope, the ticket desk, labels, signs, the shop's shelf.
# STAND-IN: boxes at the true sizes. The interface (LOOKS, DESK, the size tables, owns, material, materials, dress, build, solids) stays.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")

const LOOKS := {
	"mu_pedestal": ["White block", "White block, low and wide", "Oak, paneled", "Marble column", "Round stage, low", "Long plinth", "Black block, tall", "Gilded stand"],
	"mu_case": ["Upright case", "Table case", "Wide wall case"],
	"queue_rope": ["Brass, crimson velvet", "Black iron, striped", "Steel, blue"],
	"mu_label": ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P"],
	"mu_sign": ["Do not touch", "Closing time", "Staff only", "Gift shop", "Arms & armor", "Paintings", "Modern art", "Lost worlds", "Everyday life", "Tickets", "Way out"],
	"mu_shelf": ["White and brass", "Oak"],
}
# width, height, depth of each look (a prop stands on the top: flat, level, clear to 5 cm from its edge)
const PEDESTALS := [Vector3(0.6, 1.0, 0.6), Vector3(1.3, 0.4, 1.3), Vector3(0.7, 0.9, 0.7), Vector3(0.6, 1.1, 0.6), Vector3(1.8, 0.3, 1.8), Vector3(2.4, 0.45, 0.8), Vector3(0.6, 1.3, 0.6), Vector3(0.7, 0.8, 0.7)]
const ROUND := [3, 4]                    # (these are round)
const CASES := [Vector3(1.2, 2.2, 1.2), Vector3(1.8, 1.45, 0.9), Vector3(3.0, 2.2, 1.0)]
const CASE_FLOOR := [0.5, 0.8, 0.45]     # how high a case's floor is
const GLASS := 0.03                      # a pane's thickness (what is solid of it)
const DESK := Vector3(4.2, 1.1, 1.5)
const ROPE_BAY := 2.0                    # a post about every so far
const ROPE_AT := Vector2(0.62, 0.9)      # what is solid of a rope: from here to here (a demon goes under it)


static func owns(b: String) -> bool:
	return b.begins_with("mt_")


static func material(_b: String) -> Material:
	return null


static func materials() -> Array:
	return []


static func dress(_mi: MeshInstance3D, _b: String) -> void:
	pass


static func shelf_tops(h: float) -> Array:   # the heights of a shelf's boards, bottom first
	var n := maxi(roundi((h - 0.15) / 0.55), 1)
	var out := []
	for i in n:
		out.append(0.15 + (h - 0.3) * i / n)
	return out


static func build(k: Dictionary, kind: String, look: int, d: Vector3) -> void:
	for s: Array in solids(kind, look, d):
		if s[0] is BoxShape3D:
			var c := Color(0.7, 0.85, 0.95, 0.88) if s[2] else Color(0.8, 0.76, 0.7, 0.88)
			F.board(FK.s(k, "x_room"), s[1], s[0].size, c, 0, 0.003, 0.0)
	if kind in ["mu_label", "mu_sign"]:
		F.board(FK.s(k, "x_room"), Vector3(0, d.y * 0.5, d.z * 0.5), d, Color(0.9, 0.88, 0.8, 0.88), 0, 0.003, 0.0)


static func solids(kind: String, look: int, d: Vector3) -> Array:
	var out := []
	match kind:
		"mu_pedestal":
			var p: Vector3 = PEDESTALS[look]
			out.append(_box(-p.x * 0.5, p.x * 0.5, 0.0, p.y, -p.z * 0.5, p.z * 0.5))
		"mu_case":
			var c: Vector3 = CASES[look]
			var y: float = CASE_FLOOR[look]
			var hx := c.x * 0.5
			var hz := c.z * 0.5
			out.append(_box(-hx, hx, 0.0, y, -hz, hz))
			out.append(_box(-hx, hx, c.y - 0.06, c.y, -hz, hz))
			out.append(_box(-hx, hx, y, c.y - 0.06, hz - GLASS, hz, true))
			for sg: float in [-1.0, 1.0]:
				out.append(_box(minf(sg * hx, sg * (hx - GLASS)), maxf(sg * hx, sg * (hx - GLASS)), y, c.y - 0.06, -hz, hz - GLASS, true))
		"queue_rope":
			var n := maxi(roundi((d.x - 0.36) / ROPE_BAY), 1)
			for i in n + 1:
				var x := lerpf(-d.x * 0.5 + 0.18, d.x * 0.5 - 0.18, float(i) / n)
				out.append(_box(x - 0.035, x + 0.035, 0.0, 1.0, -0.035, 0.035))
				if i < n:
					var x1 := lerpf(-d.x * 0.5 + 0.18, d.x * 0.5 - 0.18, float(i + 1) / n)
					out.append(_box(x + 0.035, x1 - 0.035, ROPE_AT.x, ROPE_AT.y, -0.025, 0.025))
		"mu_desk":
			out.append(_box(-DESK.x * 0.5, DESK.x * 0.5, 0.0, DESK.y, DESK.z * 0.5 - 0.7, DESK.z * 0.5))
		"mu_sign":
			out.append(_box(-d.x * 0.5, d.x * 0.5, 0.0, d.y, 0.0, d.z))
		"mu_shelf":
			for y: float in shelf_tops(d.y):
				out.append(_box(-d.x * 0.5, d.x * 0.5, y - 0.04, y, -d.z * 0.5, d.z * 0.5))
			for sg: float in [-1.0, 1.0]:
				out.append(_box(sg * d.x * 0.5 - (0.04 if sg > 0.0 else 0.0), sg * d.x * 0.5 + (0.0 if sg > 0.0 else 0.04), 0.0, d.y, -d.z * 0.5, d.z * 0.5))
	return out


static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, glass := false) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(x1 - x0, y1 - y0, z1 - z0)
	return [b, Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5, glass]
