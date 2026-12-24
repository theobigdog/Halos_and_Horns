# Known see-through spots left ON PURPOSE (tests/test_faces.gd reads this): each is
# [kind, what, where (building space), within m, why it is left]. They print as "known" and don't fail the test;
# anything NOT on this list fails it. When you fix one, take its line out (run test_faces with --all: a line that
# matches nothing is reported). Never add a line to silence a new finding without looking at it: render it first
# (tests/test_faces.gd's header says how) and write down why it stays.
# Rebuilt Dec 9 after the second sweep: every other spot on every walk-in building was fixed.
extends RefCounted

const LIST := [
	# The caged skeleton's jaw (den_skull.gd variant 1): a 3 cm strip wound against its neighbours, only from the
	# cage's side at arm's length; the loft and quad winding fixes didn't reach it.
	["den", "flipped", Vector3(-0.08, 2.79, 0.56), 0.06, "den_skull.gd: 3 cm strip of the caged skeleton's jaw wound the wrong way, cause not found"],
	# Dec 20, the 36 Heavenly / Hellish buildings: these are the test's own 20 cm air grid leaking a camera INTO a
	# sealed space (a grid cell straddling a wall counts as open air). Each was rendered from the camera the test used
	# (--shots): the camera sits inside the wall, dormer or nave, so it sees the backs of that room's own faces. From
	# outside, every one of them is closed and looks right. No game camera can stand there.
	["holy_home_b", "hole", Vector3(-0.25, 6.01, 1.45), 0.1, "test camera inside the sealed dormer (20 cm grid leak), sees the back of its own glass and plaster"],
	["hell_church", "hole", Vector3(2.49, 1.42, 0.42), 0.1, "test camera inside the sealed nave behind the smashed stained glass (20 cm grid leak)"],
	["hell_church", "hole", Vector3(-2.79, 0.94, 1.40), 0.1, "test camera inside the sealed nave behind the smashed stained glass (20 cm grid leak)"],
	["hell_church", "hole", Vector3(2.81, 0.94, -0.57), 0.1, "test camera inside the sealed nave behind the smashed stained glass (20 cm grid leak)"],
	# Dec 23, when the check learned to see small triangles: the camera is under the roof, 25 cm behind a gable, in a space
	# closed all round (traced every way from it: rafters, floor, both gables). From outside both gables are whole.
	["hell_lumbermill", "hole", Vector3(-2.60, 8.50, -1.77), 0.1, "test camera in the sealed roof space (20 cm grid leak), sees the back of the gable's plaster"],
	["hell_lumbermill", "hole", Vector3(0.22, 8.44, -1.77), 0.1, "test camera in the sealed roof space (20 cm grid leak), sees the back of the other gable's plaster"],
	# Dec 24: the test camera is 7 cm inside the cornice under the eaves (x 5.94 to 6.15, y 6.86 to 7.26). Its top lies in the roof slab and
	# is left out (finish2_b9.gd unbury), so the check takes the inside of it for open air. From outside it is whole.
	["classroom", "hole", Vector3(6.01, 6.82, 3.17), 0.1, "test camera inside the closed cornice under the eaves, sees the back of its underside"],
	["classroom", "hole", Vector3(-6.01, 6.82, 3.17), 0.1, "test camera inside the closed cornice under the eaves, sees the back of its underside"],
]
