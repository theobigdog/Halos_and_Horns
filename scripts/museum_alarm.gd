# The museum's alarm bell, on a wall (museum_pieces.gd "mu_bell"): a steel gong over an iron back plate, the red box with the works
# under it, and a hammer that beats the gong's rim. What rings it is museum_alarm_works.gd.
# Origin: the bottom middle, front +z, its back at -SIZE.z / 2.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const Works = preload("res://scripts/museum_alarm_works.gd")

const SIZE := Vector3(0.26, 0.4, 0.16)
const GONG := Vector3(0.0, 0.27, 0.012)     # its middle, at the rim's height
const GONG_R := 0.112
const HINGE := Vector3(-0.07, 0.128, 0.03)  # the hammer's arm turns here
const HEAD := Vector3(0.012, 0.144, 0.026)  # its head, at rest a hair under the rim
const STEEL := Color(0.8, 0.79, 0.76, 0.6)
const RED := Color(0.62, 0.07, 0.06, 1.0)


# The still parts.
static func build(k: Dictionary) -> void:
	var back := -SIZE.z * 0.5
	var iron := FK.s(k, "x_iron")
	var dark := Color(0.2, 0.2, 0.21, 0.7)
	F.board(iron, Vector3(0, 0.2, back + 0.008), Vector3(0.15, 0.38, 0.016), dark, 1, 0.004, 0.0)
	for y: float in [0.03, 0.372]:
		F.screw(FK.s(k, "x_steel"), Vector3(-0.056 if y < 0.1 else 0.0, y, back + 0.016), Vector3.BACK, 0.008, STEEL, 0.5)
	# the gong's stem, the gong, and its nut
	FK.sweep(iron, [Vector3(GONG.x, GONG.y, back + 0.012), Vector3(GONG.x, GONG.y, GONG.z + 0.05)], [0.014, 0.012], dark, 12, 0.2)
	var turned := Transform3D(F._aim(Vector3.BACK), GONG)
	FK.into(FK.s(k, "x_steel"), turned, func(t: SurfaceTool) -> void:
		var R := GONG_R
		var skin := FK.curve([[R, 0.0, STEEL], [R * 0.995, 0.008], [R * 0.93, 0.026], [R * 0.74, 0.045], [R * 0.42, 0.057], [0.0, 0.061]], 4)
		FK.turn(t, skin, 48, 0.3)
		var inner := FK.curve([[0.0, 0.057, STEEL], [R * 0.4, 0.053], [R * 0.71, 0.041], [R * 0.9, 0.022], [R * 0.965, 0.0]], 4)
		FK.turn(t, inner, 48, 0.4)
		FK.turn(t, [[R * 0.965, 0.0, STEEL], [R, 0.0]], 48, 0.5))
	FK.into(FK.s(k, "x_steel"), Transform3D(F._aim(Vector3.BACK), GONG + Vector3(0, 0, 0.0605)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.013, 0.0, STEEL], [0.013, 0.007], [0.01, 0.0095, null, true], [0.0, 0.0105]], 6, 0.7))
	# the works in their box
	var red := FK.s(k, "x_enamel")
	F.board(red, Vector3(0, 0.062, -0.006), Vector3(0.21, 0.116, 0.106), RED, 0, 0.009, 0.0)
	F.board(red, Vector3(0, 0.062, 0.051), Vector3(0.17, 0.082, 0.012), RED * Color(0.86, 0.86, 0.86, 1), 0, 0.004, 0.0)
	for sg: float in [-1.0, 1.0]:
		F.screw(FK.s(k, "x_steel"), Vector3(sg * 0.072, 0.062, 0.057), Vector3.BACK, 0.006, STEEL, 0.9 * sg)
	F.board(iron, Vector3(HINGE.x, 0.126, HINGE.z - 0.018), Vector3(0.022, 0.026, 0.02), dark, 1, 0.003, 0.0)   # (the arm's bracket)


# The hammer, about its hinge.
static func hammer_parts(k: Dictionary) -> void:
	var st := FK.s(k, "x_steel")
	var to := HEAD - HINGE
	FK.sweep(st, [Vector3(-0.012, 0, 0), to * 0.5 + Vector3(0, -0.003, 0), to], [0.0035, 0.003, 0.003], STEEL, 8, 0.1)
	FK.into(st, Transform3D(Basis(), to), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.0125, 0.0125, 0.0125), STEEL, 10, 16, 0.6))


static func solids() -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(0.23, 0.38, SIZE.z)
	return [[b, Vector3(0, 0.2, 0)]]
