# Where everything in the demon school stands (Ted, Dec 6): shared by demon_school.gd (what you bump into) and
# the dressing (demon_school_room.gd inside, demon_school_out.gd outside), so the boxes and the drawn things agree.
# Building space: the street is +z, the ground floor's top is FLOOR, the upper floor's top F2.
extends RefCounted

const W := 12.0          # the classroom's footprint (Ted: "same footprint as the classroom")
const D := 10.0
const T := 0.25          # walls
const FLOOR := 0.15
const F2 := 3.6          # the upper floor's top...
const SLAB := 0.25       # ...and how thick it is (the ground floor's ceiling is at F2 - SLAB)
const H := 7.0           # the eaves (the walls' top)
const CEIL := 6.75       # the upstairs ceiling's underside
const PITCH := 0.8       # the hipped roof
const OH := 0.45         # its overhang
const RT := 0.22         # its thickness (measured straight up)
const HW := W * 0.5
const HD := D * 0.5
const IX := HW - T       # the walls' inside faces
const IZ := HD - T

# The stairs: along the left wall, climbing from the front toward the back. 18 risers of RISE; the 18th is the
# upper floor's edge at HOLE_Z0. The stairwell is open over them from HOLE_Z0 to HOLE_Z1 (x up to HOLE_X).
const SX0 := -IX
const SX1 := -4.3
const STEPS := 18
const RISE := (F2 - FLOOR) / 18.0
const RUN := 0.27
const Z0 := 3.55                         # the first riser
const HOLE_Z0 := Z0 - 17.0 * RUN          # -1.04: the top
const HOLE_Z1 := 3.2
const HOLE_X := -4.3
const RAIL_X := -4.36                     # the stair's handrail (on the steps' open ends)
const UP_RAIL_X := -4.25                  # the balustrade round the stairwell upstairs (on the floor's edge)
const BEAMS_Z := [-3.0, 0.3, 3.7]         # the ground floor's ceiling beams (the middle one stops at the stairwell)
const BEAM_Y := F2 - SLAB - 0.25          # their undersides

# Openings: [u (along the wall), width, bottom, top, kind]. kind: "door", "glass" (barred), "boards", "broken",
# "pried" (as broken, the boards that were over it torn off: Ted, Dec 9, note 19662: "open this window for
# ingress/egress"; the upstairs back window by the practice angel).
const LOW_TOP := 2.6
const DOOR_TOP := 2.4
const UP_B := F2 + 0.8
const UP_T := F2 + 2.65
const OPENINGS := {
	"front": [[3.4, 1.25, FLOOR, DOOR_TOP, "door"], [-3.4, 1.5, 0.8, LOW_TOP, "glass"], [-0.2, 1.5, 0.8, LOW_TOP, "glass"],
			[-3.4, 1.5, UP_B, UP_T, "boards"], [-0.2, 1.5, UP_B, UP_T, "glass"], [3.4, 1.3, UP_B, UP_T, "broken"]],
	"back": [[-4.9, 1.2, FLOOR, DOOR_TOP, "door"], [3.6, 1.5, 0.8, LOW_TOP, "glass"],
			[-2.6, 1.4, UP_B, UP_T, "glass"], [2.2, 1.4, UP_B, UP_T, "pried"]],
	"left": [[-3.0, 1.4, 0.8, LOW_TOP, "glass"], [-3.0, 1.4, UP_B, UP_T, "glass"], [1.4, 1.4, UP_B, UP_T, "boards"]],
	"right": [[-0.5, 1.3, 0.75, 2.65, "broken"], [2.8, 1.4, 0.8, LOW_TOP, "glass"], [-3.4, 1.4, 0.8, LOW_TOP, "glass"]],
}

# Ground floor: lessons as usual (with a twist). Desks face the back wall's blackboard.
const BOARD_DOWN := [-3.2, 1.2, 1.14, 2.24]          # x0, x1, y0, y1 on the back wall (over the wainscot)
const DESKS_DOWN := [Vector3(-2.4, FLOOR, -1.9), Vector3(0.6, FLOOR, -1.9), Vector3(3.6, FLOOR, -1.9),
		Vector3(-2.4, FLOOR, 0.6), Vector3(0.6, FLOOR, 0.6), Vector3(3.6, FLOOR, 0.6)]
const TEACHER_DOWN := Vector3(3.2, FLOOR, -3.5)      # (its long side along x, the teacher behind it at -z)
const SHELF_DOWN := [1.75, 3.85]                     # the bookcase under the right wall's front window (z)
const CAULDRON := Vector3(5.05, FLOOR, -4.1)        # (the back right corner, clear of the teacher)
const HOOKS_X := [0.95, 2.45]                        # the coat hooks inside the front wall

# Upstairs: Mischief 101. Desks face the right wall's blackboard.
const BOARD_UP := [-2.1, 2.1, F2 + 0.95, F2 + 2.05]  # z0, z1, y0, y1 on the right wall
const DESKS_UP := [Vector3(-1.6, F2, -2.8), Vector3(1.0, F2, -2.8), Vector3(-1.6, F2, 0.0), Vector3(1.0, F2, 0.0),
		Vector3(-1.6, F2, 2.8), Vector3(1.0, F2, 2.8)]
const TEACHER_UP := Vector3(3.7, F2, 0.0)            # (its long side along z, the teacher behind it at +x)
const DUMMY := Vector3(4.55, F2, -3.75)               # the practice angel
const RACK_X := [-1.1, 0.7]                          # the pitchfork rack on the back wall
const DETENTION := Vector3(5.2, F2, 4.2)             # the stool in the corner
const FLOATING := Vector3(2.55, F2 + 1.05, -1.6)     # a chair, possessed, mid-lesson

# Desk and chair sizes (imp-sized: a demon is 1.02 m tall)
const DESK_TOP := 0.68
const DESK_W := 1.3
const DESK_D := 0.56
const SEAT := 0.4
const CHAIR_BACK := 0.33   # how far behind the desk's middle a chair's seat middle is... plus DESK_D / 2


# A desk's frame: its middle on the floor, turned so the pupils sit toward local +z (yaw: 0 downstairs, the
# pupils looking at -z; upstairs they look at +x).
static func desk_xf(at: Vector3, upstairs: bool) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -PI * 0.5 if upstairs else 0.0), at)


# The two chairs behind a desk: their middles on the floor, in the desk's own frame.
const CHAIR_AT := [Vector3(-0.33, 0.0, 0.62), Vector3(0.33, 0.0, 0.62)]
