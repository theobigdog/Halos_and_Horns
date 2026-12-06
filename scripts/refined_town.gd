# The town's bought-in odds and ends, rebuilt (Ted, Dec 6). Same catalog size and footprint as the KayKit models.
#   city/watertower   a rooftop water tank on a steel stand, three styles (`STYLES`, a map piece's "style"):
#                     0 cedar staves bound with steel hoops under a tarred cone; 1 a riveted steel tank with a domed
#                     lid; 2 the cedar one left to the weather (grey staves, rusted hoops, a few battens gone).
# Buckets: "wood" (boards, RM.lumber_mat: grain along each stave, sawn ends), "steel" (vertex-coloured paint),
# "tar" (the roof), "concrete" (the footings). One cached mesh per bucket per style.
extends RefCounted

const RM = preload("res://scripts/refined_models.gd")
const CP = preload("res://scripts/classic_props.gd")
const P = preload("res://scripts/kitchen_parts.gd")

const BUILDERS := {
	"city/watertower": "_watertower",
}

const STYLES := ["Cedar", "Steel", "Old cedar"]


static func style_names(id: String) -> Array:
	return STYLES if id == "city/watertower" else []


static func _mat(m: String) -> Material:
	match m:
		"wood": return RM.lumber_mat()
		"tar": return RM._paint(Color.WHITE, 0.85, 0.0)
		"concrete": return RM._paint(Color.WHITE, 0.95, 0.0)
		_: return RM._paint(Color.WHITE, 0.55, 0.45)


static func _put_all(root: Node3D, made: Array) -> void:
	for e: Array in made:
		var mi := RM._put(root, e[1], _mat(e[0]))
		mi.name = str(e[0]).capitalize()


static func _finish(k: Dictionary) -> Array:
	var out := []
	for m: String in k:
		var mesh: ArrayMesh = (k[m] as SurfaceTool).commit() if m == "wood" else CP._end(k[m], true)
		if mesh.get_surface_count() > 0:
			out.append([m, mesh])
	return out


# ---- the water tower ------------------------------------------------------------------------------------------
const R0 := 0.955      # a stave's middle, at the foot of the tank
const R1 := 0.915      # ... and at its top (a tank narrows a little, so the hoops can be driven down tight)
const Y0 := 0.86       # the staves' feet (the floor sits 5 cm up inside them: the chime)
const Y1 := 2.3        # their tops
const THICK := 0.055
const LEG_TOP := Vector2(0.66, 0.7)    # (x = z of a leg's top corner, its height)
const LEG_FOOT := 0.88
const LADDER_A := 0.0    # (the ladder and the roof hatch face +x, between two legs; the overflow -x)


static func _watertower(root: Node3D, _id: String) -> void:
	var s := clampi(RM.style, 0, STYLES.size() - 1)
	_put_all(root, RM._cached("watertower_%d" % s, func() -> Array:
		var k := {"wood": SurfaceTool.new(), "steel": P.begin(), "tar": P.begin(), "concrete": P.begin()}
		(k["wood"] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = 6120 + s
		_stand(k, s, rng)
		if s == 1:
			_steel_tank(k, rng)
		else:
			_cedar_tank(k, s == 2, rng)
		_ladder(k, s, rng)
		_pipes(k, s)
		return _finish(k)))


static func _steel_col(s: int, rng: RandomNumberGenerator) -> Color:
	if s == 2:   # rust through old paint
		return Color(0.36, 0.2, 0.13).lerp(Color(0.2, 0.19, 0.18), rng.randf_range(0.0, 0.6))
	return Color(0.2, 0.21, 0.22).lightened(rng.randf_range(0.0, 0.06))


# Four steel legs (an I in section), splayed a little, on concrete footings; a cross-braced frame of rods between
# them; two main beams and five joists under the tank's floor.
static func _stand(k: Dictionary, s: int, rng: RandomNumberGenerator) -> void:
	var steel: SurfaceTool = k["steel"]
	var tops := []
	var feet := []
	for c in 4:
		var sx := 1.0 if c == 0 or c == 3 else -1.0
		var sz := 1.0 if c < 2 else -1.0
		var top := Vector3(sx * LEG_TOP.x, LEG_TOP.y, sz * LEG_TOP.x)
		var foot := Vector3(sx * LEG_FOOT, 0.1, sz * LEG_FOOT)
		tops.append(top)
		feet.append(foot)
		P.hbox(k["concrete"], Vector3(foot.x, 0.05, foot.z), Vector3(0.34, 0.1, 0.34), Color(0.6, 0.59, 0.56).darkened(rng.randf_range(0.0, 0.1)))
		P.hbox(steel, Vector3(foot.x, 0.108, foot.z), Vector3(0.22, 0.016, 0.22), _steel_col(s, rng))   # base plate
		for b: Vector2 in [Vector2(0.075, 0.075), Vector2(-0.075, 0.075), Vector2(0.075, -0.075), Vector2(-0.075, -0.075)]:
			P.lathe(steel, [[0.014, 0.116, _steel_col(s, rng).darkened(0.2)], [0.014, 0.13], [0.0, 0.134]], Vector3(foot.x + b.x, 0, foot.z + b.y), 6)
		# the leg: flanges facing out along the diagonal, the web across it
		var up := (top - foot).normalized()
		var diag := Vector3(sx, 0, sz).normalized()
		var across := up.cross(diag).normalized()
		var out := across.cross(up).normalized()
		var mid := (top + foot) * 0.5
		var ln := (top - foot).length()
		var col := _steel_col(s, rng)
		var bas := Basis(across, up, out)
		P.hbox(steel, mid, Vector3(0.088, ln - 0.004, 0.012), col, bas)                      # web
		for f: float in [-1.0, 1.0]:
			P.hbox(steel, mid + across * f * 0.05, Vector3(0.012, ln, 0.11), col.darkened(0.04), bas)   # flanges
		P.hbox(steel, top + Vector3(0, 0.012, 0), Vector3(0.18, 0.024, 0.18), col.darkened(0.08))   # cap plate
	# rods between the legs, crossed on every side, with a turnbuckle where they meet; a ring of angle at half height
	for i in 4:
		var a: Vector3 = tops[i]
		var b: Vector3 = tops[(i + 1) % 4]
		var fa: Vector3 = feet[i]
		var fb: Vector3 = feet[(i + 1) % 4]
		var lo_a := fa.lerp(a, 0.12)
		var lo_b := fb.lerp(b, 0.12)
		var hi_a := fa.lerp(a, 0.92)
		var hi_b := fb.lerp(b, 0.92)
		var outward := ((a + b) * 0.5 * Vector3(1, 0, 1)).normalized() * 0.03
		for pr: Array in [[lo_a + outward, hi_b + outward], [lo_b + outward * 1.6, hi_a + outward * 1.6]]:
			P.tube(steel, [pr[0], pr[1]], 0.011, _steel_col(s, rng), 6)
			var m: Vector3 = (pr[0] + pr[1]) * 0.5
			var d: Vector3 = (pr[1] - pr[0]).normalized()
			P.tube(steel, [m - d * 0.07, m + d * 0.07], 0.02, _steel_col(s, rng).darkened(0.15), 6)
		var ma := fa.lerp(a, 0.5)
		var mb := fb.lerp(b, 0.5)
		var along := (mb - ma).normalized()
		P.hbox(steel, (ma + mb) * 0.5 + outward * 0.4, Vector3((mb - ma).length() - 0.1, 0.07, 0.07), _steel_col(s, rng), Basis(along, Vector3.UP, along.cross(Vector3.UP)))
	# two main beams along x, five joists across them
	for sz: float in [-1.0, 1.0]:
		P.hbox(steel, Vector3(0, LEG_TOP.y + 0.07, sz * LEG_TOP.x), Vector3(1.62, 0.12, 0.1), _steel_col(s, rng))
	for j in 5:
		var z := 0.0
		var x := lerpf(-0.72, 0.72, j / 4.0)
		var half := sqrt(maxf(R0 * R0 - x * x, 0.04)) - 0.05
		P.hbox(steel, Vector3(x, LEG_TOP.y + 0.17, z), Vector3(0.1, 0.08, half * 2.0), _steel_col(s, rng).darkened(0.05))


static func _r(y: float) -> float:
	return lerpf(R0, R1, clampf((y - Y0) / (Y1 - Y0), 0.0, 1.0))


# Hoop heights: closer together low down, where the water presses hardest.
const HOOPS := [0.97, 1.1, 1.25, 1.42, 1.62, 1.86, 2.15]


static func _cedar_tank(k: Dictionary, old: bool, rng: RandomNumberGenerator) -> void:
	var wood: SurfaceTool = k["wood"]
	var steel: SurfaceTool = k["steel"]
	var n := 30
	var tilt := atan((R0 - R1) / (Y1 - Y0))
	var cedar := Color(0.46, 0.35, 0.28) if not old else Color(0.5, 0.48, 0.45)   # (cypress / cedar a few years out: brown, not new-pine orange)
	for i in n:
		var a := TAU * (i + 0.5) / n
		var radial := Vector3(cos(a), 0, sin(a))
		var tangent := Vector3(sin(a), 0, -cos(a))
		var xa := Vector3.UP * cos(tilt) - radial * sin(tilt)
		var ya := radial * cos(tilt) + Vector3.UP * sin(tilt)
		var ym := (Y0 + Y1) * 0.5
		var c := radial * _r(ym) + Vector3.UP * ym
		var w := TAU * _r(ym) / n - 0.003
		var tone := cedar.darkened(rng.randf_range(-0.04, 0.12))
		if old:
			tone = tone.lerp(Color(0.32, 0.3, 0.27), rng.randf_range(0.0, 0.4))
		var trim := 0.007 * (i % 2)   # (neighbours' ends meet at their inner corners: every other stave a hair shorter, or they flicker)
		RM._board(wood, Transform3D(Basis(xa, ya, tangent), c), Y1 - Y0 - trim * 2.0, w, THICK, tone, rng.randf() * 50.0)
	# the floor (planks across, seen from under the tank) and the top of it, inside the chime
	var floor_y := Y0 + 0.075
	for j in 11:
		var z := lerpf(-R0 + 0.09, R0 - 0.09, j / 10.0)
		var half := sqrt(maxf(pow(R0 - THICK * 0.5, 2.0) - z * z, 0.01))
		RM._board(wood, Transform3D(Basis(), Vector3(0, floor_y, z)), half * 2.0, 2.0 * (R0 - 0.09) / 10.0 - 0.004, 0.05, cedar.darkened(0.2), rng.randf() * 50.0)
	# hoops: round rods, each with a lug where its two ends are drawn together (staggered round the tank)
	for h in HOOPS.size():
		var y: float = HOOPS[h]
		var rr := _r(y) + THICK * 0.5 + 0.014   # (its inside a few mm off the staves: hidden, but the flicker check counts it)
		var prof := []
		for q in 7:
			var t := -PI * 0.5 + TAU * q / 6.0
			prof.append([rr + cos(t) * 0.011, y + sin(t) * 0.011])
		prof[0].append(_steel_col(2 if old else 0, rng))
		P.lathe(steel, prof, Vector3.ZERO, 40)
		var la := 0.9 + h * 2.1
		var at := Vector3(cos(la), 0, sin(la)) * (rr + 0.017) + Vector3.UP * y
		var tg := Vector3(sin(la), 0, -cos(la))
		P.hbox(steel, at, Vector3(0.04, 0.035, 0.11), _steel_col(2 if old else 0, rng).darkened(0.1), Basis(Vector3(cos(la), 0, sin(la)), Vector3.UP, tg))
		for e: float in [-1.0, 1.0]:
			P.lathe(steel, [[0.013, -0.024, _steel_col(2 if old else 0, rng).darkened(0.2)], [0.013, 0.024], [0.0, 0.028]], at + tg * e * 0.066, 7)
	_cone_roof(k, old, rng)


# A cone of tarred boards on rafters, battens down every seam, a ventilator on top and a hatch for the ladder.
static func _cone_roof(k: Dictionary, old: bool, rng: RandomNumberGenerator) -> void:
	var tar: SurfaceTool = k["tar"]
	var wood: SurfaceTool = k["wood"]
	var top := Y1 + 0.55
	var eave := 1.09
	var base := Y1 + 0.02
	var t := Color(0.16, 0.16, 0.17) if not old else Color(0.26, 0.25, 0.23)
	P.lathe(tar, [[R1 - 0.04, base, t.darkened(0.3)], [eave, base]], Vector3.ZERO, 48)        # (the underside: outward, so it faces down)
	P.lathe(tar, [[eave, base, t], [eave, base + 0.045], [0.06, top - 0.02], [0.0, top]], Vector3.ZERO, 48)
	var slope := Vector2(eave - 0.06, top - 0.02 - base - 0.045)
	var ang := atan2(slope.y, slope.x)
	var ln := slope.length()
	for i in 24:
		if old and i in [5, 6, 17]:
			continue   # (blown off)
		var a := TAU * i / 24.0
		var radial := Vector3(cos(a), 0, sin(a))
		var tangent := Vector3(sin(a), 0, -cos(a))
		var down := (radial * cos(ang) - Vector3.UP * sin(ang)).normalized()
		var nrm := tangent.cross(down).normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		var mid := radial * (0.06 + slope.x * 0.5) + Vector3.UP * (base + 0.045 + slope.y * 0.5) + nrm * 0.005   # (half sunk: lying on the faceted cone they shared its planes)
		RM._board(wood, Transform3D(Basis(down, nrm, down.cross(nrm)), mid), ln * 0.96, 0.04, 0.022, t.lightened(0.12), rng.randf() * 50.0)
	# the ventilator: a little turned cap on a neck
	P.lathe(k["steel"], [[0.07, top - 0.03, Color(0.24, 0.24, 0.25)], [0.07, top + 0.05], [0.13, top + 0.06], [0.13, top + 0.08], [0.05, top + 0.14], [0.0, top + 0.15]], Vector3.ZERO, 16)
	_hatch(k, base, eave, top, ang, t)


static func _hatch(k: Dictionary, base: float, eave: float, top: float, ang: float, t: Color) -> void:
	var a := LADDER_A
	var radial := Vector3(cos(a), 0, sin(a))
	var tangent := Vector3(sin(a), 0, -cos(a))
	var down := (radial * cos(ang) - Vector3.UP * sin(ang)).normalized()
	var nrm := tangent.cross(down).normalized()
	if nrm.y < 0.0:
		nrm = -nrm
	var at := radial * 0.75 + Vector3.UP * (base + 0.045 + (top - 0.02 - base - 0.045) * (1.0 - (0.75 - 0.06) / (eave - 0.06))) + nrm * 0.025
	P.hbox(k["tar"], at, Vector3(0.36, 0.05, 0.4), t.lightened(0.08), Basis(down, nrm, down.cross(nrm)))
	P.tube(k["steel"], [at - tangent * 0.12 + nrm * 0.03 + down * 0.08, at - tangent * 0.12 + nrm * 0.07, at + tangent * 0.12 + nrm * 0.07, at + tangent * 0.12 + nrm * 0.03 + down * 0.08], 0.008, Color(0.3, 0.3, 0.31), 5)


# The steel tank: rolled plate in three courses (a lap and a row of rivets at each), a shallow domed lid.
static func _steel_tank(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var steel: SurfaceTool = k["steel"]
	var paint := Color(0.66, 0.68, 0.66)
	var r := R0 + 0.01
	var ys := [0.915, 1.36, 1.84, Y1]
	for c in 3:
		var y0: float = ys[c]
		var y1: float = ys[c + 1]
		var lap := 0.0 if c == 0 else 0.006
		var tone := paint.darkened(0.04 * c + rng.randf_range(0.0, 0.04))
		P.lathe(steel, [[r + lap, y0, tone], [r + lap, y1]], Vector3.ZERO, 56)
		if c > 0:   # the lap: the upper course's edge overhangs the lower one's
			P.lathe(steel, [[r, y0, tone.darkened(0.25)], [r + lap, y0]], Vector3.ZERO, 56)
	# rivets: a band of small domes at each lap and up the two seams
	for y: float in [ys[1] + 0.02, ys[2] + 0.02, Y1 - 0.03]:
		for i in 64:
			var a := TAU * i / 64.0
			_rivet(steel, Vector3(cos(a), 0, sin(a)), r + 0.006, y, paint.darkened(0.1))
	for sa: float in [0.4, 3.5]:
		for j in 18:
			var y := lerpf(Y0 + 0.08, Y1 - 0.06, j / 17.0)
			if absf(y - ys[1] - 0.02) < 0.03 or absf(y - ys[2] - 0.02) < 0.03:
				continue   # (the band's own rivets are there)
			_rivet(steel, Vector3(cos(sa), 0, sin(sa)), r + 0.006, y, paint.darkened(0.1))
	# the bottom (a flat plate, seen from under) and a rolled angle round the top edge
	P.lathe(steel, [[0.0, 0.915, paint.darkened(0.35)], [r, 0.915]], Vector3.ZERO, 56)
	P.lathe(steel, [[r, Y1, paint.darkened(0.1)], [r + 0.03, Y1], [r + 0.03, Y1 + 0.03], [r - 0.01, Y1 + 0.03]], Vector3.ZERO, 56)
	# the lid: a shallow dome, a manhole cover and a vent on top
	var prof := [[r - 0.01, Y1 + 0.03, paint.darkened(0.02)]]
	for q in range(1, 9):
		var t := q / 8.0
		prof.append([(r - 0.01) * cos(t * PI * 0.5), Y1 + 0.03 + 0.42 * sin(t * PI * 0.5)])
	P.lathe(steel, prof, Vector3.ZERO, 56)
	P.lathe(steel, [[0.07, Y1 + 0.43, Color(0.3, 0.31, 0.31)], [0.07, Y1 + 0.52], [0.14, Y1 + 0.53], [0.14, Y1 + 0.55], [0.0, Y1 + 0.6]], Vector3.ZERO, 16)
	var a := PI * 0.25
	var at := Vector3(cos(a), 0, sin(a)) * 0.6
	var hy := Y1 + 0.03 + 0.42 * sin(acos(0.6 / (r - 0.01)))
	P.lathe(steel, [[0.2, hy - 0.04, paint.darkened(0.15)], [0.2, hy + 0.04], [0.0, hy + 0.05]], at, 20)
	# painted letters would go here on a real one; instead a band of darker paint where the hoops would be
	P.lathe(steel, [[r + 0.007, 1.04, paint.darkened(0.3)], [r + 0.007, 1.07]], Vector3.ZERO, 56)


static func _rivet(st: SurfaceTool, dir: Vector3, r: float, y: float, col: Color) -> void:
	var c := dir * r + Vector3.UP * y
	var t := Vector3(dir.z, 0, -dir.x)
	var u := Vector3.UP
	var tip := c + dir * 0.008
	var ring := [c + t * 0.008, c + u * 0.008, c - t * 0.008, c - u * 0.008]
	for i in 4:
		CP._tri(st, ring[i], ring[(i + 1) % 4], tip, col, dir)


# A steel ladder up the side between two legs, from the ground to the roof's eave, held off the tank by brackets.
static func _ladder(k: Dictionary, s: int, rng: RandomNumberGenerator) -> void:
	var steel: SurfaceTool = k["steel"]
	var a := LADDER_A
	var radial := Vector3(cos(a), 0, sin(a))
	var tangent := Vector3(sin(a), 0, -cos(a))
	var off := 1.05
	var top := Y1 + (0.32 if s == 1 else 0.12)
	var col := _steel_col(s, rng)
	for e: float in [-1.0, 1.0]:
		var foot := radial * (off + 0.04) + tangent * e * 0.2
		var at_tank := radial * off + tangent * e * 0.2
		P.tube(steel, [foot + Vector3.UP * 0.0, at_tank + Vector3.UP * Y0, at_tank + Vector3.UP * top, at_tank + Vector3.UP * top - radial * 0.18 + Vector3.UP * 0.12], 0.016, col, 6)
		for by: float in [Y0 + 0.15, 1.6, Y1 - 0.1]:   # brackets back to the tank
			var p := at_tank + Vector3.UP * by
			P.tube(steel, [p, p - radial * (off - _r(by) - THICK * 0.5 - (0.01 if s == 1 else 0.022))], 0.01, col.darkened(0.1), 5)
	var y := 0.3
	while y < top - 0.05:
		var f := clampf(y / Y0, 0.0, 1.0)
		var o := lerpf(off + 0.04, off, f)
		P.tube(steel, [radial * o - tangent * 0.2 + Vector3.UP * y, radial * o + tangent * 0.2 + Vector3.UP * y], 0.012, col.lightened(0.04), 6)
		y += 0.3


# The down pipe from the middle of the tank's floor, with a gate valve, and the overflow running down beside a leg.
static func _pipes(k: Dictionary, s: int) -> void:
	var steel: SurfaceTool = k["steel"]
	var col := Color(0.28, 0.3, 0.3) if s != 2 else Color(0.33, 0.22, 0.16)
	var x := 0.18
	P.tube(steel, [Vector3(x, Y0 + 0.02, 0.18), Vector3(x, 0.55, 0.18), Vector3(x, 0.35, 0.3), Vector3(x, 0.0, 0.3)], 0.05, col, 12)
	for fy: float in [0.6, 0.645]:   # a flanged joint
		P.lathe(steel, [[0.05, fy, col.darkened(0.2)], [0.075, fy], [0.075, fy + 0.04], [0.05, fy + 0.04]], Vector3(x, 0, 0.18), 12)
	# the valve: a body, a spindle and a wheel
	P.tube(steel, [Vector3(x, 0.44, 0.22), Vector3(x + 0.18, 0.44, 0.22)], 0.012, col.lightened(0.1), 6)
	var wheel := []
	for q in 13:
		var t := TAU * q / 12.0
		wheel.append(Vector3(x + 0.18, 0.44 + cos(t) * 0.07, 0.22 + sin(t) * 0.07))
	P.tube(steel, wheel, 0.008, Color(0.5, 0.12, 0.1), 5)
	# overflow: out near the top, down the outside to the ground beside a leg
	var oa := LADDER_A + PI
	var od := Vector3(cos(oa), 0, sin(oa))
	var r0 := _r(Y1 - 0.15) + THICK * 0.5 + (0.03 if s == 1 else 0.0)
	P.tube(steel, [od * (r0 - 0.03) + Vector3.UP * (Y1 - 0.15), od * (r0 + 0.12) + Vector3.UP * (Y1 - 0.15), od * (r0 + 0.12) + Vector3.UP * (Y1 - 0.35), od * (R0 + 0.12) + Vector3.UP * 0.6, od * 0.98 + Vector3.UP * 0.02], 0.03, col, 10)
