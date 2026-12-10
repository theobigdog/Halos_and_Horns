# Known see-through spots left ON PURPOSE (tests/test_faces.gd reads this): each is
# [kind, what, where (building space), within m, why it is left]. They print as "known" and don't fail the test;
# anything NOT on this list fails it. When you fix one, take its line out (run test_faces with --all: a line that
# matches nothing is reported). Never add a line to silence a new finding without looking at it: render it first
# (tests/test_faces.gd's header says how) and write down why it stays.
# Rebuilt Dec 9 after the second sweep: every other spot on every walk-in building was fixed.
extends RefCounted

const LIST := [
	# The bakery's dormer: the test's camera stands inside the dormer's hollow, behind its glass and dark backing
	# (looks only, no collision, and the test's flood of reachable air goes by collision). Nobody can stand there;
	# renders from the street, high front, side and roof show no back faces (_ag_sweep_dormer_final.png).
	["bakery", "hole", Vector3(-3.80, 4.72, 5.91), 0.06, "false positive: seen only from inside the dormer's closed hollow (no collision there)"],
	# The caged skeleton's jaw (den_skull.gd variant 1): a 3 cm strip wound against its neighbours, only from the
	# cage's side at arm's length; the loft and quad winding fixes didn't reach it.
	["den", "flipped", Vector3(-0.08, 2.79, 0.56), 0.06, "den_skull.gd: 3 cm strip of the caged skeleton's jaw wound the wrong way, cause not found"],
]
