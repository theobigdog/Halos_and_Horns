# The ways the fliers go in the angel school, upstairs: angel_school_extras.gd draws them, angel_school_fliers.gd flies them in a game. In a script
# of their own, so that a finished school (finished_pieces.gd) is put back without the drawing one being read.
extends RefCounted

# Their flights, upstairs: [cx, cz, rx, rz, y0, hy, w, phase, wander, w2, s, rot, k, type]. theta = w t + phase; the
# loop is (rx cos theta, rz sin k theta) turned by rot round (cx, cz) (k 2: a figure of eight), a wander of radius
# `wander` on its own slower clock (w2 t + s), the height bobbing round y0. type 0 a winged cloud, 1 a cherub.
# Checked by tools/_ag_as_new_view.gd --check over an hour: clear of the walls, the halo lamps and their stars,
# the clock, the harp, players' heads, and each other.
const PATHS := [
	[1.6, -0.75, 3.2, 3.05, 6.0, 0.03, 0.2, 0.0, 0.15, 0.07, 0.0, 0.0, 1.0, 0.0],
	[1.6, -0.75, 3.2, 3.05, 5.76, 0.02, 0.2, 3.1416, 0.15, 0.08, 2.4, 0.0, 1.0, 1.0],
	[1.55, -0.85, 2.1, 1.1, 5.74, 0.025, -0.24, 2.0, 0.1, 0.09, 1.3, 0.15, 2.0, 0.0],
	[1.55, -0.85, 2.1, 1.1, 5.76, 0.02, -0.24, 3.5708, 0.1, 0.11, 3.7, 0.15, 2.0, 1.0],
]
# (two pairs: a cloud and a cherub half a lap apart round the room, high and low; a cloud and a cherub on the figure
# of eight in the middle a quarter turn apart, so they never meet at its crossing)


# Where a flier is at time t (the shader's path(), for the checks in the scratch tool).
static func path_at(i: int, t: float) -> Vector3:
	var a: Array = PATHS[i]
	var th: float = a[6] * t + a[7]
	var th2: float = a[9] * t + a[10]
	var l := Vector2(a[2] * cos(th), a[3] * sin(a[12] * th))
	var q := l.rotated(a[11])
	q += a[8] * Vector2(cos(th2), sin(th2 * 1.31 + 0.7))
	var y: float = a[4] + a[5] * sin(2.0 * th + a[10]) + 0.03 * sin(t * 1.7 + i * 2.3)
	return Vector3(a[0] + q.x, y, a[1] + q.y)
