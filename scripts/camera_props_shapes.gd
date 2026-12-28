# The instant camera's shapes (camera_props.gd): drawn with the pen of coffee_props_kit.gd, in meters, looking toward +z.
# Read when the first of them is built, not before. A design of our own: a box in hide and enamel with a dish for its flash.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const Coffee = preload("res://scripts/coffee_props_shapes.gd")

const BRIGHT := Color(0.88, 0.89, 0.91, 1.0)
const STEEL := Color(0.80, 0.81, 0.83, 0.35)
const BRASS := Color(0.88, 0.68, 0.30, 1.0)
const CREAM := Color(0.94, 0.90, 0.80, 1.0)
const DARK := Color(0.055, 0.055, 0.065, 0.35)
const LOOKS := {   # its shell, the lid and the lens's rim, the hide round it, its button
	"camera_red": [Color(0.70, 0.12, 0.10, 1.0), CREAM, Color(0.40, 0.23, 0.13), Color(0.93, 0.72, 0.20, 0.5)],
	"camera_teal": [Color(0.10, 0.44, 0.45, 1.0), CREAM, Color(0.62, 0.40, 0.22), Color(0.86, 0.26, 0.14, 0.5)],
	"camera_black": [Color(0.10, 0.10, 0.115, 1.0), Color(0.80, 0.62, 0.28, 1.0), Color(0.33, 0.07, 0.08), Color(0.82, 0.13, 0.11, 0.5)],
}

# (camera_props.gd's moves read these)
const PRINT := Vector2(0.206, 0.250)              # the print, white edge and all
const SLOT := Vector3(0, 0.060, 0.1415)           # the slot's mouth
const REST := Vector3(0, 0.060, 0.0145)           # the print's middle, still inside
const FLAT := 0.0035                              # ...and how high it is lying on the ground


static func build(id: String, p) -> void:
	var c: Array = LOOKS[id]
	_camera(p, c[0], c[1], c[2], c[3])


static func _camera(p, shell: Color, lid: Color, hide: Color, button: Color) -> void:
	var ahead := func(at: Vector3) -> Transform3D: return Coffee._lay(Vector3(0, 0, 1), at)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			p.lathe("x_ware_rubber", Vector3(x * 0.168, 0, z * 0.092), [[0.0, 0.0, DARK], [0.016, 0.0], [0.019, 0.003], [0.019, 0.016], [0.0, 0.016]], 12)
	# the shell: a foot with the slot in it, the box, the lid
	p.block("x_ware_enamel", Vector3(0, 0.062, 0.0), Vector3(0.440, 0.100, 0.270), 0.022, shell, 4)
	p.block("x_ware_enamel", Vector3(0, 0.205, -0.008), Vector3(0.424, 0.210, 0.236), 0.020, shell, 4)
	p.block("x_ware_enamel", Vector3(0, 0.325, -0.008), Vector3(0.434, 0.040, 0.246), 0.015, lid, 4)
	p.board("x_steel", Vector3(0, 0.1135, -0.006), Vector3(0.429, 0.0065, 0.243), BRIGHT, 0.002)
	p.board("x_steel", Vector3(0, 0.3035, -0.008), Vector3(0.430, 0.0060, 0.242), BRIGHT, 0.002)
	# hide on all four sides
	p.board("x_hide", Vector3(0, 0.2085, 0.110), Vector3(0.384, 0.158, 0.012), hide, 0.004)
	p.board("x_hide", Vector3(0, 0.2085, -0.126), Vector3(0.384, 0.158, 0.012), hide, 0.004)
	for x: float in [-1.0, 1.0]:
		p.board("x_hide", Vector3(x * 0.212, 0.2085, -0.008), Vector3(0.012, 0.158, 0.190), hide, 0.004)
	# the slot
	p.board("x_steel", Vector3(0, SLOT.y, 0.1355), Vector3(0.262, 0.036, 0.010), STEEL, 0.003)
	p.board("x_plastic", Vector3(0, SLOT.y, 0.1385), Vector3(0.232, 0.013, 0.006), Color(0.015, 0.015, 0.018, 0.1), 0.001)
	# the lens: a plate, a barrel, a ring to turn, the rim and the glass
	var at := Vector3(0.0, 0.2085, 0.116)
	p.lathe("x_steel", ahead.call(at), FK.curve([[0.088, 0.0, BRIGHT], [0.088, 0.007], [0.083, 0.011, null, false, true], [0.0, 0.011]], 2), 44)
	p.lathe("x_plastic", ahead.call(at), [[0.072, 0.010, DARK], [0.072, 0.052], [0.066, 0.056], [0.0, 0.056]], 40)
	p.lathe("x_ware_enamel", ahead.call(at), FK.curve([[0.063, 0.054, lid], [0.063, 0.076, null, true], [0.058, 0.082, null, true], [0.050, 0.078], [0.046, 0.066], [0.0, 0.066]], 3), 44)
	p.hoop("x_steel", ahead.call(at + Vector3(0, 0, 0.066)), 0.0445, 0.0022, BRASS, 40, 6)
	p.lathe("x_plastic", ahead.call(at), [[0.043, 0.0665, Color(0.02, 0.02, 0.03, 1.0)], [0.030, 0.0675], [0.0, 0.0675]], 32)
	p.lathe("x_glaze", ahead.call(at), FK.curve([[0.036, 0.0670, Color(0.09, 0.07, 0.20, 1.0)], [0.031, 0.0735], [0.018, 0.0785], [0.0, 0.0800]], 4), 32)
	p.on("Ring", ahead.call(at + Vector3(0, 0, 0.018)))
	p.lathe("x_steel", Vector3.ZERO, [[0.0725, 0.0, STEEL], [0.0785, 0.0], [0.0785, 0.022], [0.0725, 0.022]], 44)
	for i in 26:
		var a := TAU * i / 26
		p.board("x_steel", Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 0.0785, 0.011, sin(a) * 0.0785)), Vector3(0.006, 0.018, 0.0095), STEEL, 0.0015)
	p.on("")
	# the finder, before and behind, and the little eye that measures the light
	p.block("x_ware_enamel", Vector3(0.050, 0.365, -0.014), Vector3(0.150, 0.056, 0.196), 0.014, shell, 3)
	p.board("x_steel", Vector3(0.050, 0.368, 0.084), Vector3(0.104, 0.040, 0.008), BRIGHT, 0.002)
	p.board("x_glaze", Vector3(0.050, 0.368, 0.0865), Vector3(0.088, 0.026, 0.006), Color(0.10, 0.14, 0.20, 1.0), 0.002)
	p.block("x_ware_rubber", Vector3(0.050, 0.366, -0.117), Vector3(0.070, 0.040, 0.020), 0.007, DARK, 3)
	p.board("x_glaze", Vector3(0.050, 0.366, -0.1262), Vector3(0.044, 0.018, 0.004), Color(0.10, 0.14, 0.20, 1.0), 0.001)
	p.lathe("x_steel", ahead.call(Vector3(0.150, 0.256, 0.1155)), [[0.017, 0.0, BRIGHT], [0.017, 0.005], [0.013, 0.007], [0.012, 0.004], [0.0, 0.004]], 20)
	p.lathe("x_plastic", ahead.call(Vector3(0.150, 0.256, 0.1155)), [[0.0115, 0.004, Color(0.90, 0.92, 0.94, 1.0)], [0.007, 0.0085], [0.0, 0.0100]], 16)
	# the flash: a bright dish on a neck, a bulb in it
	var neck := Vector3(-0.128, 0.343, -0.030)
	p.lathe("x_steel", neck, FK.curve([[0.030, 0.0, BRIGHT], [0.030, 0.006, null, false, true], [0.015, 0.010], [0.015, 0.050]], 2), 20)
	var dish := neck + Vector3(0, 0.070, -0.010)
	p.lathe("x_ware_enamel", ahead.call(dish), FK.curve([[0.0, -0.020, shell], [0.018, -0.020], [0.028, -0.010], [0.044, 0.016], [0.057, 0.044], [0.0600, 0.052, null, false, true]], 3), 40)
	p.lathe("x_steel", ahead.call(dish), FK.curve([[0.0600, 0.052, BRIGHT], [0.0625, 0.055], [0.0600, 0.058], [0.0560, 0.054, null, true], [0.044, 0.028], [0.028, 0.006], [0.0, -0.002]], 3), 40)
	p.lathe("x_plastic", ahead.call(dish), FK.curve([[0.009, -0.002, Color(0.30, 0.30, 0.32, 0.5)], [0.009, 0.010, null, false, true], [0.015, 0.018, Color(0.97, 0.95, 0.88, 1.0)], [0.016, 0.030], [0.010, 0.040], [0.0, 0.043]], 3), 18)
	# on the lid: the button, and the wheel that counts the prints
	var by := Vector3(0.172, 0.344, 0.040)
	p.lathe("x_steel", by, FK.curve([[0.030, 0.0, BRIGHT], [0.030, 0.007], [0.026, 0.010, null, false, true], [0.0205, 0.010], [0.0205, 0.003]], 2), 28)
	p.lathe("x_steel", Vector3(0.172, 0.344, -0.070), FK.curve([[0.025, 0.0, STEEL], [0.025, 0.010], [0.022, 0.013, null, false, true], [0.0, 0.013]], 2), 24, Color.WHITE, func(v: float, a: float) -> float: return 1.0 + (0.035 * cos(a * 12.0) if v < 0.6 else 0.0))
	p.board("x_plastic", Vector3(0.172, 0.3575, -0.057), Vector3(0.0035, 0.0015, 0.012), Color(0.80, 0.14, 0.11, 0.3), 0.0004)
	p.on("Button", by + Vector3(0, 0.002, 0))
	p.lathe("x_plastic", Vector3.ZERO, FK.curve([[0.0195, 0.0, button], [0.0195, 0.015], [0.0165, 0.020], [0.0, 0.0215]], 3), 24)
	p.on("")
	# behind: the catch of its door and the red window
	p.lathe("x_steel", Coffee._lay(Vector3(0, 0, -1), Vector3(-0.115, 0.2085, -0.1315)), [[0.022, 0.0, BRIGHT], [0.022, 0.003], [0.017, 0.005], [0.016, 0.002], [0.0, 0.002]], 22)
	p.lathe("x_glaze", Coffee._lay(Vector3(0, 0, -1), Vector3(-0.115, 0.2085, -0.1315)), [[0.0155, 0.002, Color(0.42, 0.03, 0.03, 1.0)], [0.0, 0.0042]], 18)
	p.board("x_steel", Vector3(0.150, 0.2085, -0.1335), Vector3(0.022, 0.060, 0.005), STEEL, 0.0015)
	p.block("x_steel", Vector3(0.150, 0.2085, -0.1395), Vector3(0.014, 0.024, 0.010), 0.004, BRIGHT, 2)
	# the strap for a wrist, from a ring on its side
	p.lathe("x_steel", Coffee._lay(Vector3(1, 0, 0), Vector3(0.217, 0.272, -0.008)), [[0.011, 0.0, BRIGHT], [0.011, 0.004], [0.006, 0.006], [0.0, 0.006]], 14)
	p.hoop("x_steel", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.226, 0.263, -0.008)), 0.011, 0.0020, BRIGHT, 20, 6)
	var strap := [Vector3(0.227, 0.253, -0.008), Vector3(0.232, 0.225, 0.004), Vector3(0.236, 0.140, 0.030), Vector3(0.238, 0.060, 0.018), Vector3(0.239, 0.040, -0.008),
			Vector3(0.238, 0.060, -0.034), Vector3(0.236, 0.140, -0.046), Vector3(0.232, 0.225, -0.020), Vector3(0.227, 0.253, -0.008)]
	p.tube("x_leather", p.bend(strap, 4), 0.0055, hide.lerp(Color.BLACK, 0.25), 8, false)
	p.lathe("x_leather", Vector3(0.2305, 0.232, -0.008), [[0.0, 0.0, hide.lerp(Color.BLACK, 0.35)], [0.0105, 0.001], [0.0115, 0.008], [0.0105, 0.015], [0.0, 0.016]], 12)

	# what only E shows: the light, and the print (its picture on top, its back under it)
	p.on("Flash", dish + Vector3(0, 0, 0.040), true)
	p.puff("fx_flash", Vector3.ZERO, 0.62, 0.0, Color(1.0, 0.97, 0.90, 1.0))
	p.on("Print", REST, true)
	p.board("shop_paper", Vector3.ZERO, Vector3(PRINT.x, 0.0026, PRINT.y), Color(0.95, 0.94, 0.90, 1.0), 0.0004)
	var w := PRINT.x * 0.5 - 0.013
	var y := 0.0017
	p.draw("fx_photo", Transform3D(), func(st: SurfaceTool) -> void:
		FK.grp(st, 0.5)
		var c := []
		for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:   # (upright for whoever stands before the camera)
			c.append([Vector3((0.5 - e.x) * -2.0 * w, y, PRINT.y * 0.5 - 0.055 - e.y * 2.0 * w), Color.WHITE, e])
		FK.quad(st, c[0], c[1], c[2], c[3], Vector3.UP))
	p.on("")
