# The burning aeroplanes' flights in the demon school, and the chase: what demon_school_swarm.gd needs of demon_school_extras.gd, which draws
# them. In a script of its own, so that a finished school (finished_pieces.gd) is put back without that one being read.
extends RefCounted

# The aeroplanes' flights: [cx, cz, rx, rz, y0, hy, w, phase, wander, w2, s, rot, k]. theta = w t + phase; the
# loop is (rx cos theta, rz sin k theta) turned by rot round (cx, cz) (k 2: a figure of eight), plus a wander of
# radius `wander` on its own slower clock (w2 t + s), so no lap is quite the last; the height bobs round y0.
# Checked by tools/_ag_school_new_view.gd --check: clear of the walls, the lamps' chains and globes, the tie
# beams, the floating chair and the practice angel over an hour of flight.
const PATHS := [
	[0.3, 0.0, 4.25, 3.35, 5.47, 0.03, 0.46, 0.0, 0.45, 0.11, 0.0, 0.0, 1.0],
	[0.45, 0.05, 3.3, 2.55, 6.22, 0.03, -0.58, 2.1, 0.22, 0.13, 1.7, 0.08, 1.0],
	[0.55, 0.05, 2.7, 1.05, 5.72, 0.03, 0.42, 1.0, 0.15, 0.17, 3.1, 0.68, 2.0],
	[3.95, -2.35, 1.05, 1.5, 5.97, 0.03, -0.85, 0.7, 0.2, 0.19, 4.2, 0.0, 1.0],
	[-2.75, -2.75, 1.25, 1.05, 5.97, 0.03, 0.9, 3.3, 0.15, 0.23, 0.5, 0.0, 1.0],
	[-2.75, 2.65, 1.3, 1.0, 5.97, 0.03, -0.8, 5.0, 0.15, 0.21, 2.3, 0.0, 1.0],
]

# The chase. While an angel is upstairs (demon_school_swarm.gd watches this screen's own player), these are set on the aeroplanes' and smoke's
# shared materials; the shaders fly each aeroplane from its flight onto a ring over the angel's head (CHASE_IN seconds, one after another
# CHASE_STAGGER apart), round and round, and back the same way (CHASE_OUT) once chase_len is up. Looks only, and each screen its own. The shader
# checks the angel stands in its own school (a map with two of them).
const CHASE_IN := 3.0         # (first guesses, all three)
const CHASE_OUT := 4.0
const CHASE_STAGGER := 0.3

static var _mats := {}        # the surfaces of the "xs_*" buckets: demon_school_extras.gd's own `_mats`, the very same


# t: seconds into the chase (below -100: none), at: the angel's feet in the world, upto: when they go back.
static func set_chase(t: float, at: Vector3, upto: float) -> void:
	for key: String in _mats:
		if (key.begins_with("xs_planes_") or key.begins_with("xs_smoke_")) and key.ends_with("_0"):
			var sm: ShaderMaterial = _mats[key]
			sm.set_shader_parameter("chase_t", t)
			sm.set_shader_parameter("chase_at", at)
			sm.set_shader_parameter("chase_len", upto)


# How long after the chase starts every aeroplane is back on its own flight (sparks and smoke trail behind).
static func chase_done(upto: float) -> float:
	return upto + CHASE_OUT + CHASE_STAGGER * (PATHS.size() - 1) + 1.0
