# Round floors and steps to stand on. Never the engine's own cylinder for those: a wide flat foot (a bench, a deck chair, a couch) sinks in
# at its rim, down through the ground even (Dec 30). Columns, and anything else nothing stands on, can stay cylinders.
extends RefCounted


# A round floor, solid by the very flats it is drawn with (`segs`, from angle 0): a square in the middle and small wedges round it, few
# corners each, so it is quick to stand on. With a `hole` it is a step: only the ring from there out. `wedges`: a multiple of 8 (the
# square's corners lie between two) that `segs` is a multiple of. Returns [[shape, where], ...].
static func solids(r: float, y0: float, y1: float, segs: int, hole := 0.0, wedges := 24) -> Array:
	var out := []
	var half := r * sqrt(0.5)
	var per := segs / wedges
	for w in wedges:
		var ends := PackedVector2Array()
		for i in per + 1:
			var way := Vector2.from_angle(TAU * (w * per + i) / segs)
			ends.append(way * r)
			var inner := hole if hole > 0.0 else half / maxf(absf(way.x), absf(way.y))
			if i % per == 0 and inner < r - 0.001:   # (the square's own corners lie on the rim)
				ends.append(way * inner)
		var pts := PackedVector3Array()
		for y: float in [y0, y1]:
			for q in ends:
				pts.append(Vector3(q.y, y, q.x))
		var wedge := ConvexPolygonShape3D.new()
		wedge.points = pts
		out.append([wedge, Transform3D()])
	if hole == 0.0:
		var middle := BoxShape3D.new()
		middle.size = Vector3(half * 2.0, y1 - y0, half * 2.0)
		out.append([middle, Transform3D(Basis(), Vector3(0, (y0 + y1) * 0.5, 0))])
	return out
