# Heavenly / Hellish Lumber mill (base medieval/building_lumbermill_blue: refined_village_b.gd `_lumbermill_body`: a
# tall framed mill tower on a stone plinth (x -2.5..0.3, z -3.15..-0.45), a closed ground storey with the door at the
# front left, an open drying loft, a gallery round the top room, a slate roof with its ridge along x; a lean-to off the
# +x side over the saw bench (a big circular blade in the y-z plane at (1.55, 1.5, -0.45)), a jib crane over the yard
# holding a log in its dogs, log stacks and single logs about the yard).
# Third pass (note #25, Dec 18), rebuilt from an empty file. One mill, two trades:
#   heaven: the cedar mill. It saws cedar of Lebanon for the house of God: every log is cedar (red bark; rose-red
#     heartwood with a cream ring of sapwood on every sawn end), a young cedar of Lebanon grows in a stone tub by the
#     door. A mill somebody keeps: blue shutters folded back at every window, window boxes of white lilies and roses
#     hung on the gallery rail all round, a white rose climbing the front post of the lean-to, a brass lantern by the
#     door, a swept step with a mat and the broom leaning by it, the rosy shavings swept into a basket by the saw. A
#     painted sign (a gilt cedar on blue) hangs from a brass bracket. Doves on the ridge and on the crane; restrained
#     gilt: small turned finials on the ridge ends and a dove weathervane.
#   hell: the bone mill. Demons saw bones here now: the crane lifts a giant's femur in its dogs, another lies on the
#     saw's carriage half-way into the blade, bone dust heaped under the bench, great ribs leant against the lean-to to
#     season. The mill itself is a burnt-out wreck: soot plumes over the top room's windows, two windows boarded with
#     nailed planks, shutters hanging off one hinge, a window box hanging by one hook with dead stalks, a burnt hole in
#     the roof and slipped slates, slates and rubble at the foot, dead brambles, cobwebs in the loft and the doorway,
#     the door chained and padlocked, a sickly lantern askew, the sign (a bone and a saw) hanging by one chain, ravens
#     on the ridge and the crane; every log charred black, cracked and grey with ash at its sawn ends; a skull left on
#     the chopping block beside the axe.
# Everything is placed in the builder's own (raw) coordinates and mapped onto the fitted model by F() (_fit only lifts
# it 8.2 mm). Ornaments stand 5 mm or more off the faces they sit on; boards that cross lie in their own layers.
#
# The second half of this file is THE MILLS' KIT (windmill.gd and watermill.gd use it too): shared parts that take
# points in the building's final (fitted) space: the materials of the own_* buckets, leaves, lilies and roses, climbing
# and dead canes, birds, lanterns, shutters, boarded windows, planters, cobwebs, soot plumes, bones, rubble, slates,
# chains, rags.
extends RefCounted

const BK = preload("res://scripts/holy_houses/bird_kit.gd")
const LK = preload("res://scripts/holy_houses/lantern_kit.gd")
const CW = preload("res://scripts/cobweb.gd")
const HH = preload("res://scripts/holy_houses.gd")
const CC = preload("res://scripts/crooked_crypt.gd")

const GOLD := Color(0.96, 0.8, 0.42)

# the builder's numbers (raw space)
const X0 := -2.5
const X1 := 0.3
const Z0 := -3.15
const Z1 := -0.45
const YP := 1.0              # the plinth's top
const YG := 6.0              # the gallery's floor
const YR := 9.5              # the ridge
const ZR := -1.8
const GX0 := -2.95           # the gallery's edge
const GX1 := 0.75
const GZ0 := -3.51
const GZ1 := -0.05
const SAW := Vector3(1.55, 1.5, -0.45)
const BX := 1.55             # the saw bench's middle (x)
# the walls' openings: [origin, along, width, sill y, head y] (from _framed: windows 0.6 / 0.55 wide)
const WIN := {
	"g_back": [Vector3(-1.1, 1.0, -3.15), Vector3.LEFT, 1.4],
	"g_right": [Vector3(0.3, 1.0, -0.45), Vector3.FORWARD, 1.35],
	"g_left": [Vector3(-2.5, 1.0, -1.8), Vector3.BACK, 1.35],
	"t_front": [Vector3(-2.5, 6.0, -0.45), Vector3.RIGHT, 1.4],
	"t_back": [Vector3(0.3, 6.0, -3.15), Vector3.LEFT, 1.4],
	"t_right": [Vector3(0.3, 6.0, -1.8), Vector3.FORWARD, 1.35],
	"t_left": [Vector3(-2.5, 6.0, -3.15), Vector3.BACK, 1.35],
}
# the yard's logs, measured on the built model (sawn ends probed): z-stack [x, y, front end z, back end z];
# x-stack [z, y, -x end, +x end]; singles [a, b, r]
const ZSTACK := [[-3.02, 0.198, 0.015, -2.395], [-3.42, 0.198, 0.115, -2.345], [-3.82, 0.198, 0.365, -2.19],
	[-3.22, 0.544, 0.245, -2.32], [-3.62, 0.544, 0.345, -2.22], [-3.42, 0.89, 0.215, -2.235]]
const ZSTACK_R := 0.19
const XSTACK := [[0.81, 0.165, -3.28, -2.25], [1.15, 0.165, -3.355, -2.26], [1.49, 0.165, -3.415, -2.375],
	[0.98, 0.46, -3.23, -2.175], [1.32, 0.46, -3.355, -2.32]]
const XSTACK_R := 0.165
const LOGS := [[Vector3(0.5, 0.19, 1.32), Vector3(2.7, 0.2, 1.38), 0.19], [Vector3(2.9, 0.17, 0.9), Vector3(3.9, 0.17, 1.6), 0.17]]
const CARRIAGE_LOG := [Vector3(1.55, 1.36, -2.8), Vector3(1.55, 1.36, -1.6), 0.26]
const CRANE_LOG := [Vector3(-1.85, 8.2, 3.05), Vector3(0.05, 8.23, 3.05), 0.26]


static func F(p: Vector3) -> Vector3:
	return p + Vector3(0, 0.0082, 0.00017)


static func material(bucket: String) -> Material:
	return mat(bucket)


static func build(k, hv: bool, look: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4425 + (0 if hv else 60) + look * 9
	var C := pal(hv, look)
	if hv:
		_heaven(k, C, rng)
	else:
		_hell(k, C, rng)


# The base, changed (cached copies): heaven's logs are cedar (red-brown bark); hell's are charred, and the log on the
# saw's carriage and the one in the crane's dogs are taken away (bones lie there instead).
static var _adj := {}
static func adjust(root: Node3D, hv: bool, look: int) -> void:
	for mi in root.find_children("m_timber", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if not (m.mesh is ArrayMesh):
			continue
		var key := "%d:%s:%d" % [m.mesh.get_instance_id(), hv, look]
		if not _adj.has(key):
			var bark := Color(0.47, 0.3, 0.23) if look == 0 else Color(0.54, 0.36, 0.27)
			if not hv:
				bark = Color(0.1, 0.085, 0.08)
			_adj[key] = recut(m.mesh, func(p: Vector3) -> bool: return not hv and (_in_log(p, CARRIAGE_LOG) or _in_log(p, CRANE_LOG)), func(p: Vector3, c: Color) -> Color: return Color(bark.r * (0.75 + c.get_luminance() * 0.8), bark.g * (0.75 + c.get_luminance() * 0.8), bark.b * (0.75 + c.get_luminance() * 0.8), c.a))
		m.mesh = _adj[key]


static func _in_log(p: Vector3, l: Array) -> bool:
	var a: Vector3 = l[0]
	var b: Vector3 = l[1]
	var ab := b - a
	var t := (p - a).dot(ab) / ab.length_squared()
	if t < -0.12 or t > 1.12:
		return false
	return (a + ab * clampf(t, 0.0, 1.0)).distance_to(p) < float(l[2]) + 0.05


# ================================================================ heaven: the cedar mill

static func _heaven(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	# the ground storey's windows: shutters folded back, painted
	for key: String in ["g_back", "g_right", "g_left", "t_front"]:
		var o := _win(key)
		for side: float in [-1.0, 1.0]:
			shutter(k, _shutter_T(o, side), 0.24, o["head"] - o["sill"], C, true)
	# window boxes of lilies and roses hung on the gallery's rail, all four sides
	for e: Array in [[Vector3(-2.3, 0, GZ1), Vector3.RIGHT, 0.95], [Vector3(GX1, 0, -1.8), Vector3.FORWARD, 1.1],
			[Vector3(-1.1, 0, GZ0), Vector3.LEFT, 1.2], [Vector3(GX0, 0, -1.8), Vector3.BACK, 1.1]]:
		var u: Vector3 = e[1]
		var out := u.cross(Vector3.UP)
		var T := Transform3D(Basis(u, Vector3.UP, out), F((e[0] as Vector3) + Vector3.UP * 6.62 + out * 0.02))
		planter(k, T, e[2], C, true, rng)
		rail_hooks(k, T, e[2], 0.33, -0.125, C["metal"], k.st("gilt"))
	# the door: a brass lantern on the post beside it, a mat on the swept step, the broom by the jamb
	lantern(k, Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), F(Vector3(-1.1, 2.95, Z1 + 0.02))), true, C)
	k.cbox(k.st("paint"), F(Vector3(-1.8, YP + 0.012, Z1 + 0.11)), Vector3(0.7, 0.016, 0.18), 0.005, Color(0.62, 0.48, 0.3))
	k.cbox(k.st("paint"), F(Vector3(-1.8, YP + 0.021, Z1 + 0.11)), Vector3(0.6, 0.004, 0.13), 0.0015, Color(0.5, 0.36, 0.22))
	broom(k, F(Vector3(-2.4, YP, Z1 + 0.15)), F(Vector3(-2.36, YP + 1.3, Z1 + 0.05)), C)
	# the sign: a gilt cedar on blue, hanging from a brass bracket off the front corner post
	_sign(k, C, true, rng)
	# a white rose climbing the lean-to's front post; lily beds along the plinth's foot
	var pz := -0.33 - 0.12
	var path := []
	for i in 14:
		var t := float(i) / 13.0
		var a := t * TAU * 1.4 + 0.6
		var rr := lerpf(0.21, 0.118, smoothstep(0.0, 0.1, t))
		path.append(F(Vector3(3.82 + cos(a) * rr, 0.02 + t * 3.15, pz + sin(a) * rr)))
	cane(k, path, rng, Vector3.BACK, true, C, 0.6)
	for e: Array in [[Vector3(-0.68, 0, 0.0), Vector3(0.3, 0, 0.06), Vector3.BACK, 3], [Vector3(-1.2, 0, Z0 - 0.33), Vector3(0.5, 0, 0.06), Vector3.FORWARD, 4]]:
		lily_bed(k, F(e[0]), e[1], e[2], e[3], C, rng)
	# the young cedar of Lebanon in its tub
	_cedar_tub(k, F(Vector3(-0.45, 0, 0.75)), C, rng)
	# cedar ends on every sawn log; the rosy shavings swept into a basket by the bench
	_log_ends(k, C, rng, true)
	_shavings_basket(k, F(Vector3(2.45, 0, 0.62)), C, rng)
	# the roof: small turned gilt finials on the ridge ends, a gilt dove on the weathervane, doves on the ridge
	for x: float in [-2.69, 0.49]:
		var b := F(Vector3(x, YR + 0.088, ZR))
		k.lathe(k.st("gilt"), [[0.0, 0.0, GOLD], [0.045, 0.0], [0.06, 0.04, null, true], [0.035, 0.11], [0.03, 0.2], [0.055, 0.26, null, true], [0.0, 0.33]], 16, b)
	_weathervane(k, C)
	bird(k, F(Vector3(-1.75, YR + 0.096, ZR)), Vector3(0.7, 0, 0.7), 1.25, false, C)
	bird(k, F(Vector3(-0.35, YR + 0.096, ZR)), Vector3(-0.6, 0, 0.8), 1.2, false, C)
	bird(k, F(Vector3(-0.9, 9.862, 2.05)), Vector3(0.2, 0, 1.0), 1.2, false, C)


# A window's opening (from _framed): centre on the wall line, along, out, opening width, sill and head heights.
static func _win(key: String) -> Dictionary:
	var e: Array = WIN[key]
	var o: Vector3 = e[0]
	var u: Vector3 = e[1]
	var w: float = e[2]
	var out := u.cross(Vector3.UP).normalized()
	var ww := minf(0.7, w - 0.8)
	var y1 := (2.5 if o.y < 2.0 else 2.27) - 0.15
	return {"c": o + u * w * 0.5, "u": u, "out": out, "ww": ww, "sill": o.y + 0.95, "head": o.y + minf(0.95 + 1.0, y1 - 0.35)}


# A shutter's frame for a window: hinged on the outer edge of its jamb post on `side`, folded back over the panel.
static func _shutter_T(o: Dictionary, side: float, ang := 0.0) -> Transform3D:
	var u: Vector3 = o["u"]
	var hinge: Vector3 = o["c"] + u * side * (o["ww"] * 0.5 + 0.13) + o["out"] * 0.03 + Vector3.UP * (o["sill"] - (o["c"] as Vector3).y)
	return Transform3D(Basis(u * side, Vector3.UP, o["out"]), F(hinge)) * Transform3D(Basis(Vector3.BACK, ang), Vector3.ZERO)


# The sign hanging off the front left corner post: a scrolled bracket out along +z at 3.25, the board under it (in the
# y-z plane, read from the street's side). Heaven: a gilt cedar of three tiers on sky blue, a gilt frame. Hell: a
# charred board hanging by one chain, a bone and a saw daubed on it.
static func _sign(k, C: Dictionary, hv: bool, rng: RandomNumberGenerator) -> void:
	var ms: SurfaceTool = k.st("gilt") if hv else k.st("iron")
	var mc: Color = C["metal"]
	var x := X0 + 0.075
	var y := 3.3

	var z0 := Z1 + 0.025
	# the wall plate and the bar with its stay
	k.cbox(ms, F(Vector3(x, y - 0.12, z0 + 0.006)), Vector3(0.09, 0.32, 0.012), 0.003, mc)
	bar(k, ms, F(Vector3(x, y, z0)), F(Vector3(x, y, z0 + 0.92)), 0.014, mc, 8)
	bar(k, ms, F(Vector3(x, y - 0.25, z0 + 0.01)), F(Vector3(x, y - 0.006, z0 + 0.55)), 0.01, mc, 6)
	var sc := []
	for i in 9:
		var a := TAU * i / 8.0 * 0.9
		sc.append(F(Vector3(x, y - 0.1 + sin(a) * 0.06, z0 + 0.25 + cos(a) * 0.06 - i * 0.005)))
	k.tube(ms, sc, 0.007, mc, 5)
	k.blob(ms, F(Vector3(x, y, z0 + 0.935)), Vector3.ONE * 0.022, mc, 5, 10)
	var hooks := [z0 + 0.3, z0 + 0.82]
	var w := 0.68
	var h := 0.46
	var top := y - 0.2
	var bas := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)
	var piv := Vector3(x, top, hooks[0])
	var turn := Basis()
	if not hv:
		turn = Basis(Vector3.LEFT, -0.62)   # (hangs by its near chain, the far one broken)
	var P := func(v: Vector3) -> Vector3: return F(piv + turn * (v - piv))
	for i in 2:
		var hz: float = hooks[i]
		if hv or i == 0:
			var l0 := Vector3(x, y - 0.015, hz)
			for j in 3:
				var c := l0 + Vector3(0, -0.035 - 0.05 * j, 0)
				k.torus(ms, P.call(c) if j == 2 else F(c), Vector3.BACK if j % 2 == 0 else Vector3.UP, 0.02, 0.005, mc, 10, 4)
		else:   # the broken chain: two links left hanging off the bar
			for j in 2:
				k.torus(ms, F(Vector3(x, y - 0.035 - 0.05 * j, hz)), Vector3.BACK if j % 2 == 0 else Vector3.UP, 0.02, 0.005, mc, 10, 4)
	var bc := Vector3(x, top - h * 0.5, (hooks[0] + hooks[1]) * 0.5)
	var bd: SurfaceTool = k.st("paint") if hv else k.st("own_oak_hell")
	var col: Color = C["paint"] if hv else C["board"].darkened(0.3)
	k.board(bd, P.call(bc), Vector3(w, h, 0.03), col, turn * bas, 0.006)
	for sd: float in [-1.0, 1.0]:
		var face := Vector3(sd * 0.0225, 0, 0)   # (the board's faces at +-0.015: 7.5 mm off them)
		var nrm := turn * Vector3(sd, 0, 0)
		if hv:
			# a gilt frame round its edge (3.5 mm off the face) and a cedar of three tiers on a trunk
			for e: Array in [[h * 0.5 - 0.025, 0.0, w - 0.02, 0.02], [-h * 0.5 + 0.025, 0.0, w - 0.02, 0.02],
					[0.0, w * 0.5 - 0.025, 0.02, h - 0.07], [0.0, -w * 0.5 + 0.025, 0.02, h - 0.07]]:
				k.cbox(k.st("gilt"), P.call(bc + Vector3(sd * 0.0215, e[0], e[1])), Vector3(0.006, e[3], e[2]), 0.002, GOLD, turn)
			var g: SurfaceTool = k.st("gilt")
			var G := func(zz: float, yy: float) -> Vector3: return P.call(bc + face + Vector3(0, yy, zz))
			k.quad(g, G.call(-0.018, -0.17), G.call(0.018, -0.17), G.call(0.018, -0.08), G.call(-0.018, -0.08), GOLD, nrm)
			for t in 3:
				var yb := -0.1 + t * 0.085
				var hw := 0.2 - t * 0.05
				k.tri(g, G.call(-hw, yb), G.call(hw, yb), G.call(hw * 0.55, yb + 0.035), GOLD, nrm)
				k.tri(g, G.call(-hw, yb), G.call(hw * 0.55, yb + 0.035), G.call(-hw * 0.55, yb + 0.035), GOLD, nrm)
				k.tri(g, G.call(-hw * 0.6, yb + 0.03), G.call(hw * 0.6, yb + 0.03), G.call(0.0, yb + 0.1), GOLD, nrm)
		else:
			# a bone and a saw daubed on the board in dirty white and grey
			var pnt: SurfaceTool = k.st("paint")
			var D := func(zz: float, yy: float) -> Vector3: return P.call(bc + face + Vector3(0, yy, zz))
			var bone: Color = C["bone"].darkened(0.1)
			k.quad(pnt, D.call(-0.17 * sd, 0.07), D.call(0.17 * sd, 0.07), D.call(0.17 * sd, 0.11), D.call(-0.17 * sd, 0.11), bone, nrm)
			for e: float in [-0.19, 0.19]:
				for q: float in [0.06, 0.12]:
					var cc := Vector2(e, q)
					for j in 6:
						var a0 := TAU * j / 6.0
						var a1 := TAU * (j + 1) / 6.0
						k.tri(pnt, D.call(cc.x * sd, cc.y), D.call((cc.x + cos(a0) * 0.035) * sd, cc.y + sin(a0) * 0.035), D.call((cc.x + cos(a1) * 0.035) * sd, cc.y + sin(a1) * 0.035), bone, nrm)
			var steel := Color(0.42, 0.4, 0.38)
			k.quad(pnt, D.call(-0.2 * sd, -0.1), D.call(0.14 * sd, -0.1), D.call(0.14 * sd, -0.04), D.call(-0.2 * sd, -0.04), steel, nrm)
			for j in 7:
				var z := -0.2 + j * 0.048
				k.tri(pnt, D.call(z * sd, -0.1), D.call((z + 0.048) * sd, -0.1), D.call((z + 0.024) * sd, -0.135), steel, nrm)
			k.quad(pnt, D.call(0.14 * sd, -0.11), D.call(0.22 * sd, -0.11), D.call(0.22 * sd, -0.02), D.call(0.14 * sd, -0.02), C["board"].lightened(0.15), nrm)


# The young cedar of Lebanon in a round stone tub: a short trunk, level tiers of dark green foliage pads (the cedar's
# own layered shape), wider below.
static func _cedar_tub(k, c: Vector3, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("own_stone_holy")
	var stone := Color(0.93, 0.91, 0.87, 0.2)
	k.lathe(st, [[0.0, 0.0, stone], [0.27, 0.0], [0.3, 0.05, null, true], [0.29, 0.38], [0.33, 0.42, null, true], [0.33, 0.46], [0.27, 0.46, null, true], [0.262, 0.425], [0.0, 0.425]], 24, c)
	var pnt: SurfaceTool = k.st("paint")
	k.lathe(k.st("soil"), [[0.0, 0.0, C["soil"]], [0.265, 0.0], [0.0, 0.012]], 20, c + Vector3.UP * 0.43)
	var bark := Color(0.4, 0.26, 0.2)
	k.lathe(pnt, [[0.075, 0.0, bark], [0.058, 0.5], [0.034, 1.1], [0.0, 1.42]], 10, c + Vector3.UP * 0.42)
	# (a cedar of Lebanon: a few broad, flat, cloud-like shelves of foliage off a leaning trunk, wider below)
	var tiers := [[0.72, 0.62, 4], [0.98, 0.5, 4], [1.2, 0.36, 3], [1.36, 0.2, 2]]
	var blue := Color(0.2, 0.36, 0.27)
	for ti in tiers.size():
		var y: float = tiers[ti][0]
		var r: float = tiers[ti][1]
		var n: int = tiers[ti][2]
		for i in n:
			var a := TAU * i / n + rng.randf_range(-0.35, 0.35) + ti * 0.9
			var d := Vector3(cos(a), 0, sin(a))
			var root := c + Vector3.UP * (y + rng.randf_range(-0.04, 0.04))
			bar(k, pnt, root, root + d * r * 0.5 + Vector3.UP * 0.05, 0.016, bark, 6)
			var pc := root + d * r * 0.52 + Vector3.UP * 0.07
			var g: Color = blue.lightened(0.05 * (i % 2) + 0.04 * ti)
			k.blob(pnt, pc, Vector3(r * 0.52, 0.07, r * 0.42), g, 5, 12, 0.3)
			k.blob(pnt, pc + d * r * 0.18 + Vector3.UP * 0.035, Vector3(r * 0.3, 0.05, r * 0.26), g.lightened(0.07), 4, 10, 0.3)



# The sawn ends of every log in the yard. Heaven: cedar (a rose-red heart, growth rings, a cream ring of sapwood, the
# bark's edge). Hell: charred black, a grey ring of ash, dark checks split out from the heart.
static func _log_ends(k, C: Dictionary, rng: RandomNumberGenerator, hv: bool) -> void:
	var ends := []
	for l: Array in ZSTACK:
		ends.append([Vector3(l[0], l[1], l[2]), Vector3.BACK, ZSTACK_R])
		ends.append([Vector3(l[0], l[1], l[3]), Vector3.FORWARD, ZSTACK_R])
	for l: Array in XSTACK:
		ends.append([Vector3(l[2], l[1], l[0]), Vector3.LEFT, XSTACK_R])
		ends.append([Vector3(l[3], l[1], l[0]), Vector3.RIGHT, XSTACK_R])
	var logs := LOGS.duplicate()
	if hv:
		logs.append(CARRIAGE_LOG)
		logs.append(CRANE_LOG)
	for l: Array in logs:
		var a: Vector3 = l[0]
		var b: Vector3 = l[1]
		var ax := (b - a).normalized()
		ends.append([a, -ax, float(l[2])])
		ends.append([b, ax, float(l[2]) * 0.95])
	for e: Array in ends:
		log_end(k, F(e[0]), e[1], float(e[2]) * 0.9, C, rng, hv)


static func log_end(k, c: Vector3, n: Vector3, r: float, C: Dictionary, rng: RandomNumberGenerator, hv: bool) -> void:
	var st: SurfaceTool = k.st("paint")
	var bas := axis(n)
	var at := c + n * 0.006
	if hv:
		var heart: Color = C["heart"]
		var sap: Color = C["sap"]
		# (Dec 20: traced from the back: the rings face out of the log, no longer into it, and a flat back closes the disc)
		k.lathe(st, [[0.0, -0.004, sap.darkened(0.1)], [r, -0.004, sap, true], [r * 0.8, 0.0, heart.lightened(0.08)], [r * 0.62, 0.0, heart.darkened(0.06)], [r * 0.3, 0.0, heart.darkened(0.2)], [0.0, 0.0]], 16, at, Callable(), bas)
	else:
		var ch: Color = C["char"]
		k.lathe(st, [[0.0, -0.004, C["ash"]], [r, -0.004, C["ash"].darkened(0.25), true], [r * 0.85, 0.0, ch.lightened(0.04)], [r * 0.6, 0.0, ch], [0.0, 0.0]], 16, at, Callable(), bas)
		var u := bas.x
		var v := bas.z
		for i in 4:
			var a := rng.randf() * TAU
			var d := u * cos(a) + v * sin(a)
			var s := d.cross(n).normalized()
			var p0 := at + n * 0.002 + d * r * 0.08
			var p1 := at + n * 0.002 + d * r * rng.randf_range(0.55, 0.9)
			k.tri(st, p0 + s * 0.004, p1, p0 - s * 0.004, Color(0.02, 0.015, 0.015), n)
			k.tri(st, p0 - s * 0.004, p1, p0 + s * 0.004, Color(0.02, 0.015, 0.015), -n)   # (its back: a closed card)


# A wicker basket of rosy cedar shavings by the saw.
static func _shavings_basket(k, c: Vector3, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var wick := Color(0.74, 0.58, 0.36)
	k.lathe(st, [[0.0, 0.01, wick], [0.2, 0.01], [0.24, 0.05, null, true], [0.27, 0.32], [0.285, 0.34, null, true], [0.25, 0.345], [0.235, 0.33, null, true], [0.2, 0.05], [0.0, 0.05]], 22, c, func(a: float) -> float: return 1.0 + 0.015 * sin(a * 22.0))
	for i in 16:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(0.0, 0.2)
		var p := c + Vector3(cos(a) * rr, 0.33 + 0.06 * (1.0 - rr / 0.2) + rng.randf_range(0.0, 0.03), sin(a) * rr)
		k.torus(st, p, Vector3(rng.randf_range(-1, 1), 0.5, rng.randf_range(-1, 1)).normalized(), 0.032, 0.012, C["heart"].lightened(rng.randf_range(0.1, 0.35)), 10, 4)
	k.blob(st, c + Vector3.UP * 0.33, Vector3(0.22, 0.06, 0.22), C["heart"].lightened(0.3), 5, 14, 0.2)


# A dove weathervane on the ridge's middle: a gilt rod on a ball, the four quarters' arms, a dove with an olive twig.
static func _weathervane(k, C: Dictionary) -> void:
	var g: SurfaceTool = k.st("gilt")
	var b := F(Vector3(-1.1, YR + 0.07, ZR))
	k.lathe(g, [[0.0, 0.0, GOLD], [0.05, 0.0], [0.05, 0.04], [0.02, 0.08], [0.0, 0.08]], 14, b)
	bar(k, g, b, b + Vector3.UP * 1.0, 0.012, GOLD, 8)
	k.blob(g, b + Vector3.UP * 0.55, Vector3.ONE * 0.04, GOLD, 6, 12)
	for d: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		bar(k, g, b + Vector3.UP * 0.55 - d * 0.26, b + Vector3.UP * 0.55 + d * 0.26, 0.008, GOLD, 6)
		for s: float in [-1.0, 1.0]:
			k.lathe(g, [[0.018, 0.0, GOLD], [0.0, 0.05]], 6, b + Vector3.UP * 0.55 + d * s * 0.26, Callable(), axis(d * s))
	var bill := bird(k, b + Vector3.UP * 0.92, Vector3(1, 0, 0.35), 1.5, false, C, k.st("gilt"), GOLD)
	var across := bill.basis.x.normalized()   # (the twig, held across its bill)
	var tw := bill.origin - across * 0.045
	bar(k, g, tw, tw + across * 0.12, 0.004, GOLD, 4)
	for i in 3:
		leaf(k, g, tw + across * (0.075 + 0.02 * i), across * 0.6 + Vector3.UP * (-0.8 + 1.5 * (i % 2)), Vector3(0, 0, 1), 0.04, 0.014, GOLD)


# ================================================================ hell: the bone mill

static func _hell(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	# the bones: a giant's femur in the crane's dogs, another on the carriage into the blade, dust under the bench,
	# ribs leant against the lean-to
	femur(k, F(CRANE_LOG[0] + Vector3(-0.08, -0.04, 0)), F(CRANE_LOG[1] + Vector3(0.12, -0.04, 0)), 0.15, C, rng)
	femur(k, F(Vector3(BX, 1.3, -3.08)), F(Vector3(BX, 1.32, -1.97)), 0.135, C, rng)
	_bone_dust(k, C, rng)
	for i in 3:
		var z: float = [-3.13, -1.79, -0.45][i]
		var foot := Vector3(4.32, 0.0, z + [0.3, -0.25, -0.2][i])
		var lean := Vector3(3.91 + 0.07, 2.3 - 0.18 * i, z)
		rib(k, F(foot), F(lean), Vector3(1, 0.15, 0).normalized(), 0.062 - 0.005 * i, C)
	# charred log ends
	_log_ends(k, C, rng, false)
	# the windows: two boarded up, shutters hanging off one hinge or fallen, soot plumes over the top room's
	var ob: SurfaceTool = k.st("own_oak_hell")
	for key: String in ["g_left", "t_front"]:
		var o := _win(key)
		boarded(k, _board_T(o), o["ww"] + 0.26, o["head"] - o["sill"], C, rng)
	for e: Array in [["g_back", 1.0, -0.3], ["g_right", -1.0, -0.32], ["t_right", 1.0, 0.0], ["t_left", -1.0, -0.28], ["t_back", 1.0, -0.3]]:
		var o := _win(e[0])
		var sd: float = e[1]
		var ang: float = e[2]
		var hgt: float = o["head"] - o["sill"]
		var T := _shutter_T(o, sd)
		if absf(ang) > 0.01:
			T = T * Transform3D(Basis(), Vector3(0, hgt - 0.1, 0)) * Transform3D(Basis(Vector3.BACK, ang), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -(hgt - 0.15), 0))
		shutter(k, T, 0.24, hgt, C, false)
		if key_is_top(e[0]):
			var side_wall := absf((o["out"] as Vector3).x) > 0.5
			soot(k, F(o["c"] + o["out"] * 0.03 + Vector3.UP * (o["head"] - (o["c"] as Vector3).y + 0.08)), o["u"], o["out"], o["ww"] + 0.3, 0.62 if side_wall else 0.34, rng)
	soot(k, F(_win("t_front")["c"] + Vector3(0, 7.85 - 6.0, 0.03)), Vector3.RIGHT, Vector3.BACK, 0.95, 0.34, rng)
	soot(k, F(Vector3(-1.8, 3.1, Z1 + 0.03)), Vector3.RIGHT, Vector3.BACK, 1.1, 0.4, rng)
	fallen_shutter(k, F(Vector3(-2.85, 0.0, -1.35)), 0.4, 0.33, 1.0, C)
	# the gallery: a window box hanging off one hook with dead stalks, the rest gone but for their hooks
	var u := Vector3.RIGHT
	var T := Transform3D(Basis(u, Vector3.UP, Vector3.BACK), F(Vector3(0.1, 6.62, GZ1 + 0.02)))
	rail_hooks(k, T, 0.95, 0.33, -0.125, C["metal"], k.st("iron"), [1.0])
	var Th := T * Transform3D(Basis(), Vector3(0.35, 0.3, 0)) * Transform3D(Basis(Vector3.BACK, 0.62), Vector3.ZERO) * Transform3D(Basis(), Vector3(-0.35, -0.3, 0))
	planter(k, Th, 0.95, C, false, rng)
	rail_hooks(k, Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), F(Vector3(GX1 + 0.02, 6.62, -1.8))), 1.1, 0.33, -0.125, C["metal"], k.st("iron"))
	# the door: chained and padlocked, cobwebbed, the sickly lantern askew; the sign hanging by one chain
	_door_chain(k, C)
	for sg: float in [-1.0, 1.0]:
		web(k, F(Vector3(-1.8 + sg * 0.4, 3.038, Z1 + 0.012)), Vector3(-sg, 0, 0), Vector3.DOWN, 0.3, rng)
	lantern(k, Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), F(Vector3(-1.1, 2.95, Z1 + 0.02))), false, C)
	_sign(k, C, false, rng)
	# cobwebs in the drying loft's front bays (between post and plate)
	for e: Array in [[-2.41, 1.0], [-1.1, 1.0], [0.21, -1.0]]:
		web(k, F(Vector3(e[0] + e[1] * 0.09, 5.72, Z1 - 0.025)), Vector3(e[1], 0, 0), Vector3.DOWN, 0.5, rng)
	# the roof: a burnt hole in the front slope, slates slipped; the lean-to's shingles torn off over the bench
	_roof_hole(k, C, rng)
	for s: Array in [[-2.2, 0.5, 0.3, 1.0], [-0.2, 0.9, -0.4, 1.0], [-1.9, 1.3, 0.5, -1.0], [-0.6, 0.6, -0.2, -1.0], [0.0, 1.35, 0.7, -1.0]]:
		slate(k, _roof_pt(s[0], s[1], s[3], 0.016), _roof_basis(s[3], s[2]), C["slate"].darkened(rng.randf_range(0.2, 0.4)))
	_lean_to_hole(k, C, rng)
	# slates and rubble at the plinth's foot, dead brambles up the corners
	scatter_slates(k, F(Vector3(-1.1, 0, 0.05)), Vector2(1.3, 0.25), 7, C, rng)
	scatter_slates(k, F(Vector3(-1.2, 0, -3.62)), Vector2(1.2, 0.2), 6, C, rng)
	rubble(k, F(Vector3(0.42, 0.0, -3.5)), 0.3, C, rng, 12)
	rubble(k, F(Vector3(-2.85, 0.0, -0.1)), 0.22, C, rng, 8)
	for e: Array in [[Vector3(X1 + 0.32, 0, Z1 + 0.35), Vector3(0, 0, 1)], [Vector3(X1 + 0.3, 0, Z0 - 0.32), Vector3(0, 0, -1)], [Vector3(X0 - 0.3, 0, Z0 - 0.3), Vector3(-1, 0, -1)]]:
		bramble(k, F(e[0]), e[1], 4, C, rng)
	# ravens on the ridge and the crane's head; the skull on the chopping block by the axe
	bird(k, F(Vector3(-2.2, YR + 0.096, ZR)), Vector3(-0.6, 0, 0.8), 1.35, true, C)
	bird(k, F(Vector3(0.05, YR + 0.096, ZR)), Vector3(0.8, 0, 0.5), 1.3, true, C)
	bird(k, F(Vector3(-0.9, 9.862, 2.05)), Vector3(0.1, 0, 1.0), 1.35, true, C)
	CC._skull(k.st("own_skull"), F(Vector3(-2.425, 2.5, Z1 + 0.02)), Vector3.BACK, 0.7, C["bone"], 1)
	nail(k, k.st("iron"), F(Vector3(-2.425, 2.6, Z1 + 0.085)), Vector3.BACK, C["metal"])


static func key_is_top(key: String) -> bool:
	return key.begins_with("t_")


# The frame of a boarded window: origin at the opening's middle on the sill, x along, z out from the posts' faces.
static func _board_T(o: Dictionary) -> Transform3D:
	var c: Vector3 = o["c"]
	return Transform3D(Basis(o["u"], Vector3.UP, o["out"]), F(Vector3(c.x, o["sill"], c.z) + o["out"] * 0.024))


# Bone dust heaped under the blade's front, spilled out of the bench's slot; a few chips in it.
static func _bone_dust(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var dust := Color(0.78, 0.74, 0.66)
	k.blob(st, F(Vector3(BX, 0.0, 0.72)), Vector3(0.42, 0.16, 0.3), dust, 6, 16, 0.12)
	k.blob(st, F(Vector3(BX + 0.25, 0.0, 0.95)), Vector3(0.25, 0.08, 0.2), dust.darkened(0.05), 5, 12, 0.15)
	k.blob(st, F(Vector3(BX, 0.0, -2.95)), Vector3(0.3, 0.1, 0.22), dust.darkened(0.08), 5, 12, 0.15)
	for i in 9:
		var p := Vector3(BX + rng.randf_range(-0.45, 0.5), 0.0, rng.randf_range(0.45, 1.15))
		k.blob(st, F(p + Vector3.UP * rng.randf_range(0.02, 0.1)), Vector3(rng.randf_range(0.02, 0.045), 0.015, rng.randf_range(0.02, 0.04)), C["bone"].lightened(0.1), 4, 7, 0.3)


# The door chained shut: a heavy chain across it between two staples in the jamb posts, a padlock on it.
static func _door_chain(k, C: Dictionary) -> void:
	var ir: SurfaceTool = k.st("iron")
	var z := Z1 + 0.11
	var a := Vector3(-2.27, 2.05, z)
	var b := Vector3(-1.33, 2.05, z)
	for p: Vector3 in [a, b]:
		k.torus(ir, F(p + Vector3(0, 0, -0.035)), Vector3.UP, 0.03, 0.008, C["metal"], 10, 4)
	var pts := []
	for i in 13:
		var t := i / 12.0
		pts.append(F(a.lerp(b, t) + Vector3.DOWN * 0.16 * 4.0 * t * (1.0 - t)))
	chain(k, pts, 0.042, C["metal"])

	var lp := F(Vector3(-1.8, 1.82, z + 0.025))
	k.cbox(ir, lp, Vector3(0.1, 0.11, 0.045), 0.012, C["metal"].lightened(0.05))
	var arc := []
	for i in 9:
		var t := PI * i / 8.0
		arc.append(lp + Vector3(cos(t) * 0.032, 0.055 + sin(t) * 0.05, 0))
	k.tube(ir, arc, 0.007, C["metal"], 6)


# The burnt hole in the front slope: black charred edges round a dim inside, battens across it, broken slates round it.
static func _roof_pt(x: float, d: float, sz: float, h: float) -> Vector3:
	# x along the ridge; d metres up the slope from the eave; sz +1 front slope, -1 back; h off the slates
	var eave := Vector3(x, 7.95, ZR + sz * 1.7)
	var up := Vector3(0, 1.55, -sz * 1.7).normalized()
	var n := Vector3(0, 1.7, sz * 1.55).normalized()
	return F(eave + up * d + n * (h + 0.03))


static func _roof_basis(sz: float, ang: float) -> Basis:
	var n := Vector3(0, 1.7, sz * 1.55).normalized()
	var up := Vector3(0, 1.55, -sz * 1.7).normalized()
	return Basis(Vector3.RIGHT.rotated(n, ang), n, up.rotated(n, ang))


static func _roof_hole(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var x0 := -1.55
	var d0 := 1.05
	var n := 11
	var rim := []
	for i in n:
		var a := TAU * i / n
		rim.append(Vector2(sin(a) * 0.62, cos(a) * 0.42) * rng.randf_range(0.72, 1.0))
	var nrm := Vector3(0, 1.7, 1.55).normalized()
	var P := func(v: Vector2, h: float) -> Vector3: return _roof_pt(x0 + v.x, d0 + v.y, 1.0, h)
	var c: Vector3 = P.call(Vector2.ZERO, 0.004)
	k.grp(st)
	for i in n:
		var p: Vector2 = rim[i]
		var q: Vector2 = rim[(i + 1) % n]
		k.tri(st, c, P.call(p * 0.55, 0.004), P.call(q * 0.55, 0.004), Color(0.3, 0.07, 0.03), nrm)
		k.quad(st, P.call(p * 0.55, 0.004), P.call(p, 0.004), P.call(q, 0.004), P.call(q * 0.55, 0.004), Color(0.02, 0.015, 0.015), nrm)
	# (Dec 20: its back, a shallow cone on the same rim (its point 4 mm under) facing the slates, its own smoothing group: closed)
	k.grp(st)
	for i in n:
		k.tri(st, P.call(Vector2.ZERO, 0.0), P.call(rim[i], 0.004), P.call(rim[(i + 1) % n], 0.004), Color(0.02, 0.015, 0.015), -nrm)
	for dd: float in [-0.12, 0.11]:
		k.board(k.st("own_oak_hell"), P.call(Vector2(rng.randf_range(-0.03, 0.03), dd), 0.018), Vector3(0.82, 0.045, 0.022), Color(0.3, 0.22, 0.16), _roof_basis(1.0, rng.randf_range(-0.05, 0.05)) * Basis(Vector3.RIGHT, -PI * 0.5), 0.004)
	for i in 10:
		var a := TAU * i / 10.0 + rng.randf_range(-0.15, 0.15)
		var p := Vector2(sin(a) * 0.62, cos(a) * 0.42) * rng.randf_range(0.92, 1.08)
		slate(k, P.call(p, 0.012 + 0.003 * (i % 3)), _roof_basis(1.0, rng.randf_range(-0.6, 0.6)), C["slate"].darkened(rng.randf_range(0.1, 0.35)), 0.7)


# The lean-to's roof torn open over the saw: a dark gap between two rafters, the battens across it charred.
static func _lean_to_hole(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var slope := Vector3(4.05 - 0.3, 4.0 - 5.7, 0).normalized()   # down the lean-to
	var n := Vector3(1.7, 3.75, 0).normalized()
	var o := Vector3(2.55, 5.7 - (2.55 - 0.3) * 1.7 / 3.75, -1.25)
	var R := func(s: float, z: float, h: float) -> Vector3: return F(o + slope * s + Vector3(0, 0, z) + n * (h + 0.05))
	var pts := []
	for i in 10:
		var a := TAU * i / 10.0
		pts.append(Vector2(cos(a) * 0.55, sin(a) * 0.38) * rng.randf_range(0.7, 1.0))
	k.grp(st)
	for i in 10:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % 10]
		k.tri(st, R.call(0.0, 0.0, 0.004), R.call(p.x * 0.6, p.y * 0.6, 0.004), R.call(q.x * 0.6, q.y * 0.6, 0.004), Color(0.05, 0.035, 0.03), n)
		k.quad(st, R.call(p.x * 0.6, p.y * 0.6, 0.004), R.call(p.x, p.y, 0.004), R.call(q.x, q.y, 0.004), R.call(q.x * 0.6, q.y * 0.6, 0.004), Color(0.02, 0.015, 0.015), n)
	# (Dec 20: its back, a shallow cone on the same rim (its point 4 mm under) facing the shingles, its own smoothing group: closed)
	k.grp(st)
	for i in 10:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % 10]
		k.tri(st, R.call(0.0, 0.0, 0.0), R.call(p.x, p.y, 0.004), R.call(q.x, q.y, 0.004), Color(0.02, 0.015, 0.015), -n)
	for z: float in [-0.14, 0.16]:
		k.board(k.st("own_oak_hell"), R.call(rng.randf_range(-0.03, 0.03), z, 0.016), Vector3(0.045, 0.022, 0.8), Color(0.28, 0.2, 0.15), Basis(slope, n, slope.cross(n)), 0.004)


# ================================================================ THE MILLS' KIT (final space)

static var _own := {}
static func mat(bucket: String) -> Material:
	if _own.has(bucket):
		return _own[bucket]
	var RV: GDScript = load("res://scripts/refined_village_a.gd")
	var RMs: GDScript = load("res://scripts/refined_models.gd")
	var m: Material
	match bucket:
		"own_oak_hell":
			m = HH.cond_mat(RV._mat("oak"), 1.0)
		"own_oak_holy":
			m = HH.cond_mat(RV._mat("oak"), -1.0)
		"own_stone_hell":
			m = HH.cond_mat(RV._mat("stone"), 1.0)
		"own_stone_holy":
			m = HH.cond_mat(RV._mat("stone"), -1.0)
		"own_rag":
			m = HH.cond_mat(RV._mat("canvas"), 1.0)
		"own_glow_holy":
			m = RMs._glow(Color(1.0, 0.84, 0.58), 1.3)
		"own_glow_hell":
			m = RMs._glow(Color(0.6, 0.95, 0.28), 1.6)
		"own_cloud":
			m = load("res://scripts/cloud_houses.gd").material("cloud")
		"own_skull":
			m = HH._mat("bone")

		"own_soot", "own_water", "own_tar", "own_cloth":
			var s := StandardMaterial3D.new()
			s.vertex_color_use_as_albedo = true
			s.vertex_color_is_srgb = true
			s.albedo_color = Color.WHITE
			s.roughness = 1.0
			if bucket == "own_soot":
				s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				# (Dec 20: drawn both sides, like the water: a plume is a single sheet off the wall, and its open rim
				# let you look past it into the backs behind)
				s.cull_mode = BaseMaterial3D.CULL_DISABLED
			elif bucket == "own_water":
				s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				s.roughness = 0.04
				s.metallic_specular = 0.9
				s.emission_enabled = true
				s.emission = Color(0.55, 0.75, 0.9)
				s.emission_energy_multiplier = 0.25
				s.cull_mode = BaseMaterial3D.CULL_DISABLED
			elif bucket == "own_tar":
				s.roughness = 0.07
				s.metallic = 0.2
				s.metallic_specular = 0.9
				s.clearcoat_enabled = true
				s.clearcoat_roughness = 0.05
				# (Dec 20: drawn both sides, like the water: the trough's surface, the pours are single sheets, seen
				# from under through the trough's broken side and from behind the wheel)
				s.cull_mode = BaseMaterial3D.CULL_DISABLED
			else:
				s.roughness = 0.95
				s.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = s
		_:
			m = RMs._paint(Color.WHITE, 0.8, 0.0)
	_own[bucket] = m
	return m


static func pal(hv: bool, look: int) -> Dictionary:
	if hv:
		return {
			"paint": [Color(0.42, 0.61, 0.85), Color(0.36, 0.55, 0.8)][look],
			"white": Color(0.96, 0.96, 0.94),
			"petal": Color(0.99, 0.98, 0.95),
			"cream": Color(0.98, 0.93, 0.78),
			"leaf": Color(0.27, 0.5, 0.22),
			"leaf2": Color(0.34, 0.58, 0.27),
			"soil": Color(0.3, 0.21, 0.14),
			"straw": Color(0.86, 0.71, 0.4),
			"metal": GOLD,
			"heart": Color(0.72, 0.32, 0.24),
			"sap": Color(0.94, 0.82, 0.62),
			"bark": Color(0.42, 0.27, 0.21),
			"bird": Color(0.97, 0.97, 0.95),
		}
	return {
		"board": [Color(0.34, 0.29, 0.24), Color(0.38, 0.32, 0.27)][look],
		"rust": Color(0.3, 0.15, 0.08),
		"dead": Color(0.2, 0.14, 0.09),
		"dead2": Color(0.3, 0.2, 0.12),
		"bone": Color(0.78, 0.71, 0.56),
		"bird": Color(0.06, 0.06, 0.075),
		"slate": [Color(0.25, 0.21, 0.2), Color(0.42, 0.12, 0.09)][look],
		"stone": [Color(0.33, 0.28, 0.27, 0.2), Color(0.52, 0.2, 0.15, 0.2)][look],
		"char": Color(0.07, 0.055, 0.05),
		"ash": Color(0.52, 0.5, 0.47),
		"metal": Color(0.3, 0.15, 0.08),
		"rag": [Color(0.44, 0.4, 0.33), Color(0.4, 0.2, 0.15)][look],
	}


static func bar(k, st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, n := 8) -> void:
	k.bar(st, a, b, r, col, n)


# A Basis whose y is `ax` (for a lathe turned round ax).
static func axis(ax: Vector3) -> Basis:
	ax = ax.normalized()
	var x := ax.cross(Vector3.FORWARD if absf(ax.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, ax, x.cross(ax))


# A copy of a mesh with the triangles whose three corners all pass `drop` taken out, and every colour passed through
# `recol` (p, colour) -> colour (or Callable() to keep the colours).
static func recut(src: ArrayMesh, drop: Callable, recol := Callable()) -> ArrayMesh:
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arrays := src.surface_get_arrays(si)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx = arrays[Mesh.ARRAY_INDEX]
		if idx == null:
			idx = PackedInt32Array(range(verts.size()))
		var keep := PackedInt32Array()
		var gone := {}
		for i in verts.size():
			if drop.call(verts[i]):
				gone[i] = true
		for t in range(0, (idx as PackedInt32Array).size(), 3):
			var a: int = idx[t]
			var b: int = idx[t + 1]
			var c: int = idx[t + 2]
			if gone.has(a) and gone.has(b) and gone.has(c):
				continue
			keep.append_array([a, b, c])
		arrays[Mesh.ARRAY_INDEX] = keep
		if recol.is_valid() and arrays[Mesh.ARRAY_COLOR] != null:
			var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i in verts.size():
				cols[i] = recol.call(verts[i], cols[i])
			arrays[Mesh.ARRAY_COLOR] = cols
		var fmt := src.surface_get_format(si)
		var flags := 0
		for ch in 4:
			var sh := Mesh.ARRAY_FORMAT_CUSTOM_BASE + ch * Mesh.ARRAY_FORMAT_CUSTOM_BITS
			flags |= ((fmt >> sh) & Mesh.ARRAY_FORMAT_CUSTOM_MASK) << sh
		out.add_surface_from_arrays(src.surface_get_primitive_type(si), arrays, [], {}, flags)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
		out.surface_set_name(out.get_surface_count() - 1, src.surface_get_name(si))
	return out


# A nail head standing on a face (out = the face's normal).
static func nail(k, st: SurfaceTool, at: Vector3, out: Vector3, col: Color) -> void:
	var x := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
	k.lathe(st, [[0.0, -0.002, col], [0.008, -0.002], [0.008, 0.002], [0.0, 0.004]], 6, at, Callable(), Basis(x, out, x.cross(out)))


# A leaf: a pointed blade from root along dir, folded a little along its rib, drawn both sides. nrm: its face.
static func leaf(k, st: SurfaceTool, root: Vector3, dir: Vector3, nrm: Vector3, len: float, wid: float, col: Color) -> void:
	dir = dir.normalized()
	var w := nrm.cross(dir).normalized()
	nrm = dir.cross(w).normalized() * signf(dir.cross(w).dot(nrm))
	var tip := root + dir * len
	var a := root + dir * len * 0.38 + w * wid * 0.5 - nrm * wid * 0.12
	var b := root + dir * len * 0.38 - w * wid * 0.5 - nrm * wid * 0.12
	# (Dec 20: the back sheet on the front's own corners, each in its own smoothing group: a closed card,
	# no open rim to see past; an offset back let rays slip past its edge onto the front's back)
	k.grp(st)
	k.tri(st, root, a, tip, col, nrm)
	k.tri(st, root, tip, b, col, nrm)
	k.grp(st)
	k.tri(st, root, a, tip, col.darkened(0.15), -nrm)
	k.tri(st, root, tip, b, col.darkened(0.15), -nrm)


# A small white rose: a rumpled ball of petals with a cream heart.
static func bloom(k, c: Vector3, out: Vector3, r: float, C: Dictionary) -> void:
	var st: SurfaceTool = k.st("paint")
	k.blob(st, c, Vector3(r, r * 0.85, r), C["petal"], 4, 8, 0.22)
	k.blob(st, c + out * r * 0.6 + Vector3.UP * r * 0.15, Vector3.ONE * r * 0.5, C["cream"], 3, 6, 0.2)


# A white lily: a stem, three long blades, a six-petalled trumpet facing `face`, three stamens.
static func lily(k, base: Vector3, h: float, face: Vector3, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var top := base + Vector3.UP * h + face * h * 0.18
	k.tube(st, [base, base + Vector3.UP * h * 0.55 + face * h * 0.04, top], 0.0055, C["leaf"], 5)
	for i in 3:
		var a := (rng.randf() * 0.7 + i) * TAU / 3.0   # (Dec 22: each its own third: two the same way lay in one plane)
		var d := Vector3(cos(a), 0, sin(a))
		var w := Vector3(-d.z, 0, d.x)
		var dir := (d * 0.45 + Vector3.UP).normalized()
		leaf(k, st, base + Vector3.UP * 0.01, dir, dir.cross(w), h * rng.randf_range(0.55, 0.75), 0.028, C["leaf"])
	var dir := (face + Vector3.UP * 0.2).normalized()
	var b := axis(dir)
	var lobes := func(a: float) -> float: return absf(cos(a * 3.0))
	var p: Color = C["petal"]
	var prof := [[0.006, 0.0, p.darkened(0.08)], [0.011, 0.022], [0.02, 0.045, p], [0.036, 0.064, null, false, 0.35], [0.05, 0.072, null, false, 0.6]]
	# (Dec 20: one closed lathe, no longer an open outer and an open inner sheet with a gap at the lip: up the
	# outside from a point at the foot, over the lip, down the inside (its own smoothing group) to a point inside)
	var inner := []
	for i in range(prof.size() - 1, 0, -1):
		var q: Array = prof[i].duplicate()
		q[0] = float(q[0]) * 0.93
		q[1] = float(q[1]) + 0.002
		inner.append(q)
	inner[0] = [inner[0][0], inner[0][1], p.darkened(0.04), true, 0.6]
	var whole := [[0.0, 0.0, p.darkened(0.08)]]
	whole.append_array(prof.slice(1))
	whole.append_array(inner)
	whole.append([0.0, 0.002])
	k.lathe(st, whole, 9, top, lobes, b)
	for i in 3:
		var a := TAU * i / 3.0
		var tip := top + b * Vector3(cos(a) * 0.014, 0.068, sin(a) * 0.014)
		k.bar(st, top + dir * 0.012, tip, 0.0016, C["leaf2"], 3)
		k.blob(st, tip, Vector3(0.004, 0.006, 0.004), Color(0.82, 0.46, 0.16), 3, 5)


# A bed of lilies along a wall's foot: c its middle, half its half size (x, z), face the way they turn.
static func lily_bed(k, c: Vector3, half: Vector3, face: Vector3, n: int, C: Dictionary, rng: RandomNumberGenerator) -> void:
	k.blob(k.st("soil"), c, Vector3(half.x + 0.06, 0.03, half.z + 0.06), C["soil"], 4, 12, 0.1)
	for i in n:
		var t := (float(i) + 0.5) / n
		var p := c + Vector3(lerpf(-half.x, half.x, t), 0.02, lerpf(-half.z, half.z, t)) + Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03))
		lily(k, p, rng.randf_range(0.42, 0.6), (face + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))).normalized(), C, rng)


# A cane along a path: alive (a climbing white rose: green, leaves in pairs, blooms) or dead (a black bramble: thorns,
# a few dead leaves and hips). out: the side it faces; fill: how full.
static func cane(k, path: Array, rng: RandomNumberGenerator, out: Vector3, alive: bool, C: Dictionary, fill: float) -> void:
	var st: SurfaceTool = k.st("paint")
	var col: Color = Color(0.3, 0.42, 0.2) if alive else Color(0.25, 0.2, 0.16)
	k.tube(st, path, 0.011 if alive else 0.0095, col, 5)
	for j in range(1, path.size() - 1):
		var p: Vector3 = path[j]
		var t := ((path[j + 1] as Vector3) - (path[j - 1] as Vector3)).normalized()
		var side := t.cross(out).normalized()
		if alive:
			for sg: float in [-1.0, 1.0]:
				if rng.randf() < fill:
					leaf(k, st, p, (side * sg + out * 0.5 + t * 0.4).normalized(), out, 0.085, 0.045, C["leaf2"] if sg > 0 else C["leaf"])
			if rng.randf() < fill * 0.75:
				bloom(k, p + out * 0.035 + side * rng.randf_range(-0.04, 0.04), out, rng.randf_range(0.03, 0.042), C)
		else:
			for q in 2:
				var nrm := side.rotated(t, rng.randf() * TAU)
				if nrm.dot(out) < -0.2:
					nrm = -nrm
				k.lathe(st, [[0.0035, 0.0, col], [0.0, 0.016]], 4, p + t * 0.03 * q + nrm * 0.005, Callable(), axis(nrm + t * 0.4))
			if rng.randf() < fill * 0.5:
				leaf(k, st, p, Vector3(rng.randf_range(-0.6, 0.6), -1.0, 0.0).normalized() + out * 0.3, out, 0.06, 0.032, C["dead2"])
			if rng.randf() < fill * 0.35:
				k.blob(st, p + out * 0.015 + Vector3.DOWN * 0.02, Vector3(0.013, 0.017, 0.013), Color(0.24, 0.05, 0.04), 4, 7)


# A clump of dead bramble at root: n black canes arching out (within a radian of `out`) and down to the ground again.
static func bramble(k, root: Vector3, out: Vector3, n: int, C: Dictionary, rng: RandomNumberGenerator) -> void:
	out = out.normalized()
	var sd := Vector3(-out.z, 0, out.x)
	for j in n + 2:
		var ang := atan2(out.z, out.x) + rng.randf_range(-1.2, 1.2)
		var dir := Vector3(cos(ang), 0, sin(ang))
		var side := Vector3(-dir.z, 0, dir.x)
		var H := rng.randf_range(0.25, 0.95)
		var R := rng.randf_range(0.3, 0.9)
		var r0 := root + sd * rng.randf_range(-0.25, 0.25) + out * rng.randf_range(0.0, 0.15)
		var tip := rng.randf_range(0.75, 1.0)   # (some stop short: their tips hang in the air, bent over)
		var pts := []
		for i in 9:
			var t := float(i) / 8.0 * tip
			pts.append(r0 + dir * R * t + Vector3.UP * (H * pow(sin(PI * t), 0.6) + 0.01) + side * sin(t * 7.0 + j * 1.7) * 0.06)
		cane(k, pts, rng, dir, false, C, 0.2)


# A bird standing at feet, facing face: a dove (white, pink beak and legs) or a raven (black, heavy beak, ember eye).
static func bird(k, feet: Vector3, face: Vector3, sc: float, raven: bool, C: Dictionary, st_over: SurfaceTool = null, col_over := Color(0, 0, 0, 0)) -> Transform3D:
	if st_over != null:
		return BK.bird(k, feet, face, sc, raven, {"over": st_over, "col": col_over})
	return BK.bird(k, feet, face, sc, raven)


# A lantern on a wall bracket. T: origin on the wall's face where the bracket's plate sits, x along, y up, z out.
# Heaven: polished brass, a warm soft light. Hell: rusted, the arm bent down, hanging askew from three links, a sickly
# green light, one pane broken out.
static func lantern(k, T: Transform3D, hv: bool, _C: Dictionary) -> void:
	LK.wall(k, T * Vector3(0, 0.06, 0), T.basis.z.normalized(), "holy" if hv else "hell", true, 0.0 if hv else 0.09)


# A board-and-batten shutter flat on a wall. T: local x 0 at the hinge along the shutter's width w, y 0 at its foot up
# h, z out (its back on z 0). Heaven: painted, brass straps. Hell: grey rotten oak, rusted straps, one board short.
static func shutter(k, T: Transform3D, w: float, h: float, C: Dictionary, hv: bool) -> void:
	var st: SurfaceTool = k.st("paint") if hv else k.st("own_oak_hell")
	var col: Color = C["paint"] if hv else C["board"]
	var ms: SurfaceTool = k.st("gilt") if hv else k.st("iron")
	var bw := (w - 0.008) / 3.0
	for i in 3:
		var hh := h - (0.0 if hv else 0.06 * (i % 2))
		k.board(st, T * Vector3(bw * 0.5 + i * (bw + 0.004), hh * 0.5, 0.012), Vector3(bw, hh, 0.022), col.darkened(0.04 * (i % 2)), T.basis, 0.004)
	for yy: float in [0.15, h - 0.15]:
		k.board(st, T * Vector3(w * 0.5, yy, 0.03), Vector3(w - 0.04, 0.08, 0.018), col.darkened(0.06), T.basis, 0.004)
		k.cbox(ms, T * Vector3(w * 0.32, yy, 0.0415), Vector3(w * 0.6, 0.032, 0.005), 0.0015, C["metal"], T.basis)
		k.bar(ms, T * Vector3(-0.004, yy - 0.035, 0.016), T * Vector3(-0.004, yy + 0.035, 0.016), 0.009, C["metal"], 8)


# A shutter fallen in the grass (yaw about up).
static func fallen_shutter(k, at: Vector3, yaw: float, w: float, h: float, C: Dictionary) -> void:
	var T := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3(0, 0.006, 0))
	var st: SurfaceTool = k.st("own_oak_hell")
	var bw := (w - 0.008) / 3.0
	for i in 3:
		var hh := h - 0.06 * i
		k.board(st, T * Vector3(-w * 0.5 + bw * 0.5 + i * (bw + 0.004), -h * 0.5 + hh * 0.5, 0.011), Vector3(bw, hh, 0.022), C["board"].darkened(0.05 * i), T.basis, 0.004)
	for yy: float in [-h * 0.5 + 0.15, h * 0.5 - 0.15]:
		k.board(st, T * Vector3(0, yy, 0.029), Vector3(w - 0.04, 0.08, 0.018), C["board"].darkened(0.1), T.basis, 0.004)


# A window boarded over: two planks nailed level-ish across it and a third across them on the slant (in its own layer
# in front). T: origin on the opening's middle at the sill, on the face the planks lie on; x along, y up, z out.
static func boarded(k, T: Transform3D, w: float, h: float, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("own_oak_hell")
	var ir: SurfaceTool = k.st("iron")
	var out := T.basis.z.normalized()
	# (Dec 22: on a window under 60 cm high the two lay across each other in one plane, and flickered)
	for pl: Array in ([[0.24, 0.05], [h - 0.22, -0.06]] if h > 0.6 else [[h * 0.5 - 0.11, 0.05], [h * 0.5 + 0.11, -0.06]]):
		var yy: float = pl[0]
		var ang: float = pl[1]
		var c := Vector3(rng.randf_range(-0.03, 0.03), yy, 0.0125)
		var len := w + rng.randf_range(-0.04, 0.04)
		k.board(st, T * c, Vector3(len, 0.15, 0.025), C["board"].darkened(rng.randf_range(0.0, 0.15)), T.basis * Basis(Vector3.BACK, ang), 0.005)
		for e: float in [-1.0, 1.0]:
			for q: float in [-0.04, 0.04]:
				var lp := c + Vector3(cos(ang), sin(ang), 0) * e * (len * 0.5 - 0.06) + Vector3(-sin(ang), cos(ang), 0) * q
				nail(k, ir, T * Vector3(lp.x, lp.y, 0.025), out, C["metal"])
	var a := Vector2(-w * 0.5 + 0.08, 0.12)
	var b := Vector2(w * 0.5 - 0.08, h - 0.1)
	var mid := (a + b) * 0.5
	var d := (b - a).normalized()
	k.board(st, T * Vector3(mid.x, mid.y, 0.0425), Vector3(a.distance_to(b) + 0.12, 0.14, 0.025), C["board"].lightened(0.05), T.basis * Basis(Vector3.BACK, atan2(d.y, d.x)), 0.005)
	for e: float in [-1.0, 1.0]:
		var lp := mid + d * e * (a.distance_to(b) * 0.5)
		nail(k, ir, T * Vector3(lp.x, lp.y, 0.055), out, C["metal"])


# A planter box. T: origin at the middle of its back's foot, x along, y up, z out. Heaven: painted, white lilies at the
# back, little white roses and trailing leaves at the front. Hell: grey rotten boards, dead stalks.
static func planter(k, T: Transform3D, len: float, C: Dictionary, hv: bool, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint") if hv else k.st("own_oak_hell")
	var col: Color = C["paint"] if hv else C["board"]
	var g := not hv
	var bx := func(c: Vector3, sz: Vector3, cc: Color) -> void:
		if g:
			k.board(st, T * c, sz, cc, T.basis, 0.004)
		else:
			k.cbox(st, T * c, sz, 0.004, cc, T.basis)
	bx.call(Vector3(0, 0.09, 0.17), Vector3(len, 0.18, 0.02), col)
	bx.call(Vector3(0, 0.09, 0.01), Vector3(len, 0.18, 0.02), col)
	for e: float in [-1.0, 1.0]:
		bx.call(Vector3(e * (len * 0.5 - 0.01), 0.09, 0.09), Vector3(0.02, 0.18, 0.14), col)
	bx.call(Vector3(0, 0.01, 0.09), Vector3(len - 0.04, 0.02, 0.14), col.darkened(0.1))
	var out := T.basis.z.normalized()
	var up := T.basis.y.normalized()
	if hv:
		k.cbox(k.st("paint"), T * Vector3(0, 0.187, 0.181), Vector3(len + 0.02, 0.014, 0.012), 0.003, C["white"], T.basis)
		var s: SurfaceTool = k.st("paint")
		# (Dec 20: the soil a closed card: its underside on the same corners, its own smoothing group)
		var soil := [T * Vector3(-len * 0.5 + 0.02, 0.15, 0.02), T * Vector3(len * 0.5 - 0.02, 0.15, 0.02), T * Vector3(len * 0.5 - 0.02, 0.15, 0.16), T * Vector3(-len * 0.5 + 0.02, 0.15, 0.16)]
		var es: SurfaceTool = k.st("soil")
		k.grp(es)
		k.quad(es, soil[0], soil[1], soil[2], soil[3], C["soil"], up)
		k.grp(es)
		k.quad(es, soil[0], soil[1], soil[2], soil[3], C["soil"], -up)
		var n := int(len / 0.4) + 1
		for i in n:
			var x := lerpf(-len * 0.5 + 0.12, len * 0.5 - 0.12, (float(i) + 0.5) / n) + rng.randf_range(-0.03, 0.03)
			lily(k, T * Vector3(x, 0.15, 0.06), rng.randf_range(0.2, 0.3), (out + T.basis.x * rng.randf_range(-0.3, 0.3)).normalized(), C, rng)
		var m := int(len / 0.2)

		for i in m:
			var x := lerpf(-len * 0.5 + 0.08, len * 0.5 - 0.08, (float(i) + 0.5) / m)
			bloom(k, T * Vector3(x, 0.2 + rng.randf_range(0.0, 0.03), 0.13), out, 0.03, C)
			for j in 2:
				var d := (out * 0.6 - up * 0.8 + T.basis.x * rng.randf_range(-0.6, 0.6)).normalized()
				# (Dec 22: neighbors on four levels, a centimeter apart: two in one plane flickered)
				leaf(k, k.st("paint"), T * Vector3(x + rng.randf_range(-0.05, 0.05), 0.16, 0.18) + (out + up) * 0.008 * ((i * 2 + j) % 4), d, (out + up).normalized(), 0.1, 0.045, C["leaf2"])
	else:
		var s: SurfaceTool = k.st("paint")
		var n := int(len / 0.12)
		for i in n:
			var x := lerpf(-len * 0.5 + 0.06, len * 0.5 - 0.06, (float(i) + 0.5) / n) + rng.randf_range(-0.03, 0.03)
			var base := T * Vector3(x, 0.15, 0.09)
			var h := rng.randf_range(0.18, 0.32)
			var bend := rng.randf_range(0.4, 1.0)
			var pts := [base, base + up * h * 0.5 + out * 0.02, base + up * h * (1.0 - bend * 0.4) + out * h * bend * 0.5, base + up * h * (0.8 - bend * 0.9) + out * h * bend * 0.8]
			# (Dec 20: swept square, its frame held square to the box's length (the stalk bends in the up/out plane):
			# in the tilted box a four-sided k.tube's rings twisted at the sharp bend into inside-out faces)
			var r := 0.004
			k.sweep(s, [Vector2(r, 0), Vector2(0, r), Vector2(-r, 0), Vector2(0, -r)], pts, [T.basis.x.normalized(), T.basis.x.normalized(), T.basis.x.normalized(), T.basis.x.normalized()], C["dead"] if i % 2 == 0 else C["dead2"])
			if i % 3 == 0:
				k.blob(s, pts[-1], Vector3(0.018, 0.022, 0.018), Color(0.22, 0.06, 0.05), 4, 7, 0.3)
			else:
				leaf(k, s, pts[1], (out - up * 0.8).normalized(), T.basis.x.normalized(), 0.06, 0.03, C["dead2"])


# Hooks hanging a planter on a rail: flat straps from the box's back up, over the rail's top (top: its height in T)
# and down its far face (back: that face's z in T, negative). which: which ends.
static func rail_hooks(k, T: Transform3D, len: float, top: float, back: float, col: Color, ms: SurfaceTool, which := [-1.0, 1.0]) -> void:
	for e: float in which:
		var x := e * (len * 0.5 - 0.12)
		var zb := -0.0075
		k.cbox(ms, T * Vector3(x, (0.02 + top + 0.008) * 0.5, zb), Vector3(0.03, top + 0.008 - 0.02, 0.006), 0.0015, col, T.basis)
		k.cbox(ms, T * Vector3(x, top + 0.005, (zb + back - 0.009) * 0.5), Vector3(0.03, 0.006, zb - back + 0.015), 0.0015, col, T.basis)
		k.cbox(ms, T * Vector3(x, top - 0.025, back - 0.0055), Vector3(0.03, 0.06, 0.006), 0.0015, col, T.basis)


# A broom leaning from foot to top: a turned handle, a bound head of twigs.
static func broom(k, foot: Vector3, top: Vector3, C: Dictionary) -> void:
	var st: SurfaceTool = k.st("paint")
	var d := (top - foot).normalized()
	k.bar(st, foot + d * 0.32, top, 0.014, Color(0.62, 0.46, 0.3), 8)
	k.lathe(st, [[0.012, 0.0, C["straw"]], [0.05, 0.05], [0.075, 0.2], [0.09, 0.36], [0.0, 0.36]], 12, foot + d * 0.36, Callable(), axis(-d))
	k.torus(st, foot + d * 0.3, d, 0.035, 0.007, Color(0.5, 0.36, 0.22), 12, 4)


# A cobweb L long both ways (cobweb.gd). The three draws are the old web's: without them everything scattered after it
# (slates, rubble, birds) would land somewhere else.
static func web(k, corner: Vector3, ea: Vector3, eb: Vector3, L: float, rng: RandomNumberGenerator, out := Vector3.ZERO) -> void:
	for i in 3:
		rng.randf()
	CW.web(k, corner, ea, eb, L, L, out)


# A plume of soot up a wall over an opening: dark at the opening's head, thinning and widening as it rises, ragged at
# its edges (own_soot: alpha from the colour). c: the middle of its foot, 5 mm off the face; u along, out the face's.
static func soot(k, c: Vector3, u: Vector3, out: Vector3, w: float, h: float, rng: RandomNumberGenerator, up := Vector3.UP) -> void:
	var st: SurfaceTool = k.st("own_soot")
	var cols := 6
	var rows := 6
	var grid := []
	for j in rows + 1:
		var t := float(j) / rows
		var row := []
		for i in cols + 1:
			var s := float(i) / cols * 2.0 - 1.0
			var spread := w * 0.5 * (0.85 + 0.5 * t) + rng.randf_range(-0.04, 0.04)
			var lick := sin(s * 3.0 + t * 4.0 + rng.randf()) * 0.05 * t
			var p := c + u * (s * spread + lick) + up * h * t * (1.0 - 0.25 * s * s) + out * 0.002 * j
			var a := (1.0 - t) * (1.0 - t) * (1.0 - absf(s) * absf(s)) * 0.85
			row.append([p, Color(0.03, 0.025, 0.022, clampf(a, 0.0, 1.0))])
		grid.append(row)
	for j in rows:
		for i in cols:
			var a: Array = grid[j][i]
			var b: Array = grid[j][i + 1]
			var cc: Array = grid[j + 1][i + 1]
			var d: Array = grid[j + 1][i]
			_tri_c(st, a[0], b[0], cc[0], a[1], b[1], cc[1], out)
			_tri_c(st, a[0], cc[0], d[0], a[1], cc[1], d[1], out)


static func _tri_c(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
		var tc := cb
		cb = cc
		cc = tc
	for e: Array in [[a, ca], [b, cb], [c, cc]]:
		s.set_normal(out)
		s.set_color(e[1])
		s.set_uv(Vector2((e[0] as Vector3).x, (e[0] as Vector3).y))
		s.add_vertex(e[0])


# Gnawed bones in a heap: long bones with knobbed ends, a few curved ribs.
static func bones(k, c: Vector3, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var bn: SurfaceTool = k.st("bone")
	var col: Color = C["bone"]
	for i in 4:
		var yaw := rng.randf() * TAU
		var d := Vector3(cos(yaw), rng.randf_range(-0.05, 0.12), sin(yaw)).normalized()
		var L := rng.randf_range(0.22, 0.32)
		var m := c + Vector3(rng.randf_range(-0.12, 0.12), 0.022 + 0.022 * (i % 3), rng.randf_range(-0.08, 0.08))
		var a := m - d * L * 0.5
		var b := m + d * L * 0.5
		var cc := col.darkened(rng.randf_range(0.0, 0.15))
		k.bar(bn, a, b, 0.017, cc, 8)
		var side := d.cross(Vector3.UP).normalized()
		for e: Vector3 in [a, b]:
			k.blob(bn, e + side * 0.013, Vector3.ONE * 0.027, cc, 5, 8)
			k.blob(bn, e - side * 0.013, Vector3.ONE * 0.024, cc, 5, 8)


# A giant's femur from a (the head end) to b (the knee end): a shaft swelling to its ends, the ball of the head on its
# neck, the great trochanter, the two knuckles at the knee. Aged ivory, browner at the ends.
static func femur(k, a: Vector3, b: Vector3, r: float, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var bn: SurfaceTool = k.st("bone")
	var col: Color = C["bone"]
	var d := (b - a).normalized()
	var side := d.cross(Vector3.UP).normalized()
	var up := side.cross(d).normalized()
	var pts := []
	var n := 10
	for i in n + 1:
		var t := float(i) / n
		pts.append(a.lerp(b, t) + up * sin(t * PI) * r * 0.25)
	var prof := []
	for i in n + 1:
		var t := float(i) / n
		prof.append(r * (1.0 + 0.55 * pow(absf(t - 0.5) * 2.0, 3.0)))
	for i in n:
		k.bar(bn, pts[i], pts[i + 1], (prof[i] + prof[i + 1]) * 0.5, col.darkened(0.04 * (i % 2)), 16)
	# the head end: a neck turned up and out to the ball, the trochanter beside it
	var hc := a - d * r * 0.6 + up * r * 1.1 + side * r * 0.5
	k.bar(bn, a + up * r * 0.3, hc, r * 0.85, col.darkened(0.05), 14)
	k.blob(bn, hc, Vector3.ONE * r * 1.45, col.darkened(0.08), 10, 18)
	k.blob(bn, a - d * r * 0.3 - side * r * 0.65 + up * r * 0.4, Vector3(r * 1.0, r * 1.25, r * 1.0), col.darkened(0.1), 8, 14, 0.1)
	# the knee: two knuckles side by side, a groove between them
	for sg: float in [-1.0, 1.0]:
		k.blob(bn, b + d * r * 0.55 + side * sg * r * 0.78 - up * r * 0.25, Vector3(r * 1.05, r * 1.2, r * 1.15), col.darkened(0.1 + 0.03 * sg), 9, 16)
	k.blob(bn, b + d * r * 0.1, Vector3.ONE * r * 1.35, col.darkened(0.06), 8, 16)


# A giant's rib leant against something: from its foot on the ground up to lean (where it rests), bowed out along
# bow; flattened, its head knobbed.
static func rib(k, foot: Vector3, lean: Vector3, bow: Vector3, r: float, C: Dictionary) -> void:
	var bn: SurfaceTool = k.st("bone")
	var col: Color = C["bone"]
	var pts := []
	var n := 12
	for i in n + 1:
		var t := float(i) / n
		pts.append(foot.lerp(lean, t) + bow * sin(t * PI) * 0.32 + Vector3.UP * r)
	k.tube(bn, pts, r, col.darkened(0.05), 12)
	k.blob(bn, pts[n], Vector3.ONE * r * 1.6, col.darkened(0.12), 7, 12)
	k.blob(bn, pts[0], Vector3(r * 1.2, r * 1.0, r * 1.2), col.darkened(0.15), 6, 10)


# A heap of fallen stones (stone shader, a single dressed stone each) with a slate or two on it.
static func rubble(k, c: Vector3, r: float, C: Dictionary, rng: RandomNumberGenerator, n: int) -> void:
	var st: SurfaceTool = k.st("own_stone_hell")
	for i in n:
		var a := rng.randf() * TAU
		var dd := rng.randf_range(0.0, r)
		var s := rng.randf_range(0.07, 0.14) * (1.0 - dd / r * 0.4)
		var p := c + Vector3(cos(a) * dd, s * 0.45 + (r - dd) * 0.25, sin(a) * dd)
		k.blob(st, p, Vector3(s * 1.2, s * 0.8, s), C["stone"] * Color(rng.randf_range(0.8, 1.1), rng.randf_range(0.8, 1.1), rng.randf_range(0.8, 1.1), 1.0), 5, 9, 0.25)
	for i in 2:
		slate(k, c + Vector3(rng.randf_range(-0.1, 0.1), r * 0.55 + 0.03 * i, rng.randf_range(-0.1, 0.1)), Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, 0.4 + 0.3 * i), C["slate"])


# One slate (bas: its y = its face's normal).
static func slate(k, c: Vector3, bas: Basis, col: Color, sc := 1.0) -> void:
	k.cbox(k.st("paint"), c, Vector3(0.2, 0.012, 0.3) * sc, 0.002, col, bas)


# Slates fallen in the grass about c (half: the patch's half size in x and z), each a little higher than the last.
static func scatter_slates(k, c: Vector3, half: Vector2, n: int, C: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in n:
		var p := c + Vector3(rng.randf_range(-half.x, half.x), 0.012 + 0.004 * i, rng.randf_range(-half.y, half.y))
		var bas := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.06, 0.06))
		slate(k, p, bas, C["slate"].darkened(rng.randf_range(0.0, 0.2)), rng.randf_range(0.55, 1.0))


# A chain of round links along pts (spaced by `link`), each turned a quarter to the last.
static func chain(k, pts: Array, link: float, col: Color) -> void:
	var ir: SurfaceTool = k.st("iron")
	var acc := 0.0
	var idx := 0
	for i in pts.size() - 1:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var seg := p0.distance_to(p1)
		if seg < 0.0001:
			continue
		var dir := (p1 - p0) / seg
		while acc <= seg:
			var side := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
			k.torus(ir, p0 + dir * acc, side if idx % 2 == 0 else dir.cross(side), link * 0.62, link * 0.17, col.darkened(0.08 * (idx % 2)), 8, 4)
			idx += 1
			acc += link
		acc -= seg


# A torn rag of sailcloth hanging from a bar between a and b: it falls (down) from the bar, a little bellied out
# along out, its foot torn ragged, a slit or two up it; scorched darker toward its edges.
static func rag(k, a: Vector3, b: Vector3, L: float, out: Vector3, col: Color, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("own_rag")
	var cols := maxi(2, int(a.distance_to(b) / 0.12))
	var rows := maxi(3, int(L / 0.14))
	var lens := []
	for i in cols + 1:
		lens.append(L * rng.randf_range(0.45, 1.0) * (1.0 - 0.3 * absf(float(i) / cols - 0.5)))
	var slit := rng.randi_range(1, cols - 1)
	var P := func(i: int, j: int) -> Vector3:
		var s := float(i) / cols
		var t := float(j) / rows
		var top := a.lerp(b, s)
		var hang: float = lens[i] * t
		return top + Vector3.DOWN * hang + out * (sin(t * PI * 0.8) * 0.05 + sin(s * 7.0 + t * 3.0) * 0.012)
	for i in cols:
		for j in rows:
			var tear := i == slit and j > rows / 2
			var t := float(j) / rows
			var c0 := col.darkened(0.08 * float((i + j) % 2) + 0.4 * t * t)
			if tear:
				continue
			var A: Vector3 = P.call(i, j)
			var B: Vector3 = P.call(i + 1, j)
			var Cc: Vector3 = P.call(i + 1, j + 1)
			var D: Vector3 = P.call(i, j + 1)
			k.tri(st, A, B, Cc, c0, out)
			k.tri(st, A, Cc, D, c0, out)
