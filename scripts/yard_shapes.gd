# The shapes of the garden things (yard_props.gd: the list, and what E does). build(id, k) fills k: buckets as fine_kit.gd's,
# "x_steel:Part" for a part of its own at k["@Part"], k["!Part"] for one hidden till E. Metres, the ground at y = 0, the front +z.
# Boards and shingles are the outhouse's (outhouse.gd). All our own shapes.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const MS = preload("res://scripts/medieval_shapes.gd")
const TS = preload("res://scripts/tool_shapes.gd")
const OH = preload("res://scripts/outhouse.gd")
const YP = preload("res://scripts/yard_props.gd")


static func build(id: String, k: Dictionary) -> void:
	match id:
		"yard_birdhouse_cedar": _birdhouse(k, "cedar")
		"yard_birdhouse_barn": _birdhouse(k, "barn")
		"yard_birdhouse_cottage": _birdhouse(k, "cottage")
		_:
			if id.begins_with("yard_umbrella_"):
				YP.Umbrella.build(k, id.trim_prefix("yard_umbrella_"))
			elif id.begins_with("yard_chair_"):
				YP.Chair.build(k, id.trim_prefix("yard_chair_"))


static func _s(k: Dictionary, b: String, part := "") -> SurfaceTool:
	return MS._s(k, b, part)


static func _blob(st: SurfaceTool, at: Vector3, r: Vector3, c, bas := Basis(), lat := 8, lon := 12) -> void:
	FK.into(st, Transform3D(bas, at), func(t: SurfaceTool) -> void: FK.egg(t, r, c, lat, lon))


# ---------------------------------------------------------------- the birdhouses

const BH_FOOT := 1.1      # the house's floor over the ground
const BH_W := 0.32        # over its walls
const BH_D := 0.29
const BH_EAVE := 1.37
const BH_RIDGE := 1.545
const BH_HOLE := Vector2(0.0, 1.262)
const BH_HOLE_R := 0.062
const BH_TH := 0.016

# [walls, trim, shingles, post, inside], and the bird: [back and crown, face, breast, beak]
const BH_PAINT := {
	"cedar": [Color(0.6, 0.41, 0.24), Color(0.44, 0.29, 0.17), Color(0.4, 0.33, 0.27), Color(0.45, 0.33, 0.22), Color(0.2, 0.14, 0.09)],
	"barn": [Color(0.62, 0.12, 0.08), Color(0.9, 0.88, 0.82), Color(0.29, 0.29, 0.31), Color(0.88, 0.86, 0.8), Color(0.2, 0.14, 0.09)],
	"cottage": [Color(0.4, 0.62, 0.74), Color(0.93, 0.92, 0.87), Color(0.66, 0.42, 0.33), Color(0.9, 0.89, 0.84), Color(0.2, 0.15, 0.11)],
}
const BIRDS := {
	"cedar": [Color(0.12, 0.32, 0.76, 0.3), Color(0.16, 0.4, 0.84, 0.3), Color(0.86, 0.43, 0.16, 0.2), Color(0.16, 0.14, 0.14, 0.7)],
	"barn": [Color(0.08, 0.075, 0.07, 0.35), Color(0.97, 0.78, 0.08, 0.25), Color(0.98, 0.83, 0.16, 0.2), Color(0.95, 0.55, 0.16, 0.7)],
	"cottage": [Color(0.3, 0.25, 0.22, 0.3), Color(0.42, 0.33, 0.27, 0.3), Color(0.83, 0.3, 0.1, 0.2), Color(0.96, 0.72, 0.15, 0.7)],
}


static func _bh_roof(x: float) -> float:   # (the underside of the roof boards, x from the middle)
	return BH_RIDGE - (BH_RIDGE - BH_EAVE) * absf(x) / (BH_W * 0.5)


# A post on a cross of timbers, a little house of boards on top with a round door, shingled; and who lives in it.
static func _birdhouse(k: Dictionary, look: String) -> void:
	var p: Array = BH_PAINT[look]
	var wall: Color = p[0]
	var trim: Color = p[1]
	var post: Color = p[3]
	var inside: Color = p[4]
	# the foot: two timbers crossed, one let into the other, four braces up to the post
	MS._beam(k, Vector3(-0.21, 0.026, 0), Vector3(0.21, 0.026, 0), 0.052, 0.078, post.darkened(0.12), Vector3.UP, "", 0.008)
	MS._beam(k, Vector3(0, 0.0275, -0.21), Vector3(0, 0.0275, 0.21), 0.055, 0.074, post.darkened(0.16), Vector3.UP, "", 0.008)
	MS._beam(k, Vector3(0, 0.05, 0), Vector3(0, BH_FOOT - 0.012, 0), 0.07, 0.07, post, Vector3.RIGHT, "", 0.009)
	for i in 4:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * PI * 0.5)
		MS._beam(k, d * 0.155 + Vector3(0, 0.055, 0), d * 0.03 + Vector3(0, 0.215, 0), 0.034, 0.03, post.darkened(0.06), Vector3.UP.cross(d), "", 0.005)
		MS._beam(k, d * 0.03 + Vector3(0, BH_FOOT - 0.12, 0), d * 0.115 + Vector3(0, BH_FOOT - 0.018, 0), 0.032, 0.026, post.darkened(0.06), Vector3.UP.cross(d), "", 0.005)
	# its floor: a shelf a little wider than the house
	MS._slab(k, Vector3(0, BH_FOOT - 0.004, 0.008), Vector3(BH_W + 0.05, 0.02, BH_D + 0.075), trim, Basis(), "", 0.005, 0.4)
	# the walls
	var wood := _s(k, "x_wood")
	var y0 := BH_FOOT + 0.006
	var shade := func(r: float) -> Color: return wall.darkened(0.2 * (1.0 - r)) if look != "cedar" else wall.lerp(Color(0.72, 0.5, 0.3), 0.6 * r).darkened(0.22 * (1.0 - r))
	for sx: float in [-1.0, 1.0]:
		var face := Transform3D(Basis(Vector3.UP, sx * PI * 0.5), Vector3(sx * (BH_W - BH_TH) * 0.5, 0, 0))
		for i in 3:
			var r := MS._h(i + 10.0 * sx, 0.31)
			OH._plank(wood, face, BH_D * (i / 3.0 - 0.5) + 0.001, BH_D * ((i + 1) / 3.0 - 0.5) - 0.001, y0, BH_EAVE - 0.006, BH_EAVE - 0.006, BH_TH, shade.call(r), inside, r)
	var hx := BH_W * 0.5 - BH_TH - 0.0005
	var rear := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -(BH_D - BH_TH) * 0.5))
	var front := Transform3D(Basis(), Vector3(0, 0, (BH_D - BH_TH) * 0.5))
	for i in 4:
		var a := lerpf(-hx, hx, i / 4.0)
		var b := lerpf(-hx, hx, (i + 1) / 4.0)
		var r := MS._h(i, 0.83)
		OH._plank(wood, rear, a + 0.001, b - 0.001, y0, _bh_roof(a) - 0.008, _bh_roof(b) - 0.008, BH_TH, shade.call(r), inside, r)
		OH._plank(wood, front, a + 0.001, b - 0.001, BH_EAVE - 0.018, _bh_roof(a) - 0.008, _bh_roof(b) - 0.008, BH_TH, shade.call(1.0 - r), inside, r)
	# the front one is a single board, the round door sawn through it, a turned ring round that
	var hole := PackedVector2Array()
	for i in 28:
		hole.append(BH_HOLE + Vector2.from_angle(TAU * i / 28.0) * BH_HOLE_R)
	OH._holed(wood, front, Rect2(-hx, y0, hx * 2.0, BH_EAVE - 0.02 - y0), hole, BH_TH, shade.call(0.75), inside, 0.44)
	var fz := BH_D * 0.5
	var ring := trim if look != "cedar" else trim.lightened(0.12)
	MS._turn(wood, Transform3D(MS._to(Vector3.BACK), Vector3(BH_HOLE.x, BH_HOLE.y, fz - 0.002)), [[BH_HOLE_R + 0.021, 0.0, ring], [BH_HOLE_R + 0.021, 0.004], [BH_HOLE_R + 0.016, 0.0095], [BH_HOLE_R + 0.004, 0.0095], [BH_HOLE_R - 0.0005, 0.004, ring.darkened(0.2)], [BH_HOLE_R - 0.0005, -0.012, inside]], 28)
	# the perch
	FK.sweep(_s(k, "x_beam"), [Vector3(0, 1.166, fz - 0.004), Vector3(0, 1.166, fz + 0.056)], [0.0085, 0.0085], (p[2] as Color) if look == "cottage" else ring.darkened(0.1), 10)
	# a batten over the join under the gable, and corner boards
	var plank := _s(k, "x_plank")
	OH._plank(plank, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0, BH_EAVE - 0.016, fz + 0.0055)), -0.011, 0.011, -BH_W * 0.5 - 0.002, BH_W * 0.5 + 0.002, BH_W * 0.5 + 0.002, 0.011, trim, trim.darkened(0.3), 0.6, true)
	if look != "cedar":
		for sx: float in [-1.0, 1.0]:
			OH._plank(wood, Transform3D(Basis(), Vector3(sx * (BH_W * 0.5 - 0.011), 0, fz + 0.0045)), -0.0125, 0.0125, y0, BH_EAVE - 0.029, BH_EAVE - 0.029, 0.009, trim, trim.darkened(0.3), 0.3 + 0.2 * sx)
	match look:
		"barn":   # a barn door's cross under the hole, a hay door in the gable
			for sx: float in [-1.0, 1.0]:
				var a := Vector2(sx * 0.126, y0 + 0.004)
				var b := Vector2(sx * -0.126, y0 + 0.041)
				var way := (b - a).normalized()
				OH._plank(wood, Transform3D(Basis(Vector3(way.y, -way.x, 0), Vector3(way.x, way.y, 0), Vector3.BACK), Vector3(a.x, a.y, fz + 0.0025 + 0.001 * sx)), -0.0075, 0.0075, 0.0, a.distance_to(b), a.distance_to(b), 0.005, trim, trim.darkened(0.3), 0.5 + 0.2 * sx)
			for y: float in [y0 + 0.005, y0 + 0.045]:
				OH._plank(plank, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0, y, fz + 0.004)), -0.0075, 0.0075, -0.135, 0.135, 0.135, 0.0085, trim, trim.darkened(0.3), 0.7, true)
			OH._plank(wood, Transform3D(Basis(), Vector3(0, BH_EAVE + 0.012, fz + 0.002)), -0.026, 0.026, 0.0, 0.062, 0.062, 0.005, trim, trim, 0.2)
			OH._plank(wood, Transform3D(Basis(), Vector3(0, BH_EAVE + 0.018, fz + 0.0045)), -0.02, 0.02, 0.0, 0.05, 0.05, 0.004, wall.darkened(0.25), wall, 0.3)
		"cottage":   # a flower box, a heart in the gable, a chimney
			MS._slab(k, Vector3(0, y0 + 0.022, fz + 0.019), Vector3(0.24, 0.036, 0.034), trim, Basis(), "", 0.004, 0.7)
			_blob(_s(k, "x_moist"), Vector3(0, y0 + 0.041, fz + 0.019), Vector3(0.112, 0.006, 0.013), Color(0.2, 0.13, 0.08, 0.0), Basis(), 6, 14)
			for i in 9:
				var at := Vector3(lerpf(-0.1, 0.1, i / 8.0), y0 + 0.05 + 0.01 * MS._h(i, 0.3), fz + 0.017 + 0.012 * (MS._h(i, 0.6) - 0.5))
				var c: Color = [Color(0.95, 0.3, 0.42, 0.2), Color(0.98, 0.86, 0.3, 0.2), Color(0.97, 0.95, 0.95, 0.2)][i % 3]
				_blob(_s(k, "x_moist"), at - Vector3(0, 0.009, 0), Vector3(0.011, 0.012, 0.011), Color(0.2, 0.42, 0.16, 0.1), Basis(), 4, 7)
				for j in 5:
					var a := TAU * j / 5.0 + i
					_blob(_s(k, "x_moist"), at + Vector3(cos(a) * 0.0065, 0.004, sin(a) * 0.0065), Vector3(0.005, 0.003, 0.005), c, Basis(), 3, 6)
			for sx: float in [-1.0, 1.0]:   # (two leaning halves, one a hair in front of the other)
				_blob(_s(k, "x_enamel"), Vector3(sx * 0.0085, BH_EAVE + 0.045, fz + 0.001 + 0.0004 * sx), Vector3(0.0135, 0.0225, 0.005), Color(0.85, 0.2, 0.25, 0.3), Basis(Vector3.BACK, -0.62 * sx), 8, 16)
			MS._slab(k, Vector3(0.092, 1.525, -0.05), Vector3(0.05, 0.115, 0.05), Color(0.62, 0.33, 0.26), Basis(), "", 0.004, 0.3)
			MS._slab(k, Vector3(0.092, 1.584, -0.05), Vector3(0.064, 0.014, 0.064), trim, Basis(), "", 0.004, 0.3)
	_bh_shingles(k, p, look)
	_bird(k, BIRDS[look], look)


static func _bh_shingles(k: Dictionary, p: Array, look: String) -> void:
	var trim: Color = p[1]
	var hx := BH_W * 0.5 + 0.052
	var hz := BH_D * 0.5 + 0.062
	for sx: float in [-1.0, 1.0]:
		var foot := Vector3(sx * hx, _bh_roof(hx), 0)
		var up := Vector3(0, BH_RIDGE, 0) - foot
		var run := up.length()
		up /= run
		var out := Vector3(up.y * sx, absf(up.x), 0)
		var f := Basis(Vector3(0, 0, -sx), up, out)      # (x along the eaves, y up the slope, z out of it)
		var xf := Transform3D(f, foot)
		OH._plank(_s(k, "x_beam"), xf, -hz, hz, 0.0, run, run, 0.012, (p[4] as Color).lightened(0.12), p[4], 0.4 + 0.1 * sx)
		var rows := 5
		var ex := (run + 0.012) / rows
		var wide := 0.058
		for r in rows:
			var x := -hz - 0.006 - 0.5 * wide * float(r % 2)
			for i in 9:
				var h := MS._h(i + r * 17.0 + 40.0 * sx, 0.45)
				var a := maxf(x, -hz - 0.006)
				x += wide * lerpf(0.88, 1.12, h)
				var b := minf(x, hz + 0.006)
				if b - a < 0.01:
					continue
				var c: Color = (p[2] as Color).lightened(0.18 * h) if h > 0.4 else (p[2] as Color).darkened(0.55 * (0.4 - h))
				if look == "cedar":
					c = c.lerp(Color(0.3, 0.4, 0.17), 0.6 * smoothstep(0.5, 0.95, MS._h(i * 1.7 + r * 5.0, 0.21)) * (1.0 - 0.6 * float(r) / rows))
				var y := -0.014 + r * ex + 0.006 * (MS._h(i * 3.0 + r, 0.9) - 0.5)
				OH._shingle(_s(k, "x_wood"), xf * Transform3D(Basis(Vector3.BACK, 0.07 * (MS._h(i + r * 7.0, 0.77) - 0.5)), Vector3((a + b) * 0.5, y, 0.0065)), (b - a) * 0.5 - 0.001, minf(ex * 1.4, run - y - 0.002), 0.0085 + 0.003 * h, c, h, r * 2 + i % 2, a < -hz + 0.012 or b > hz - 0.012)
		# the barge boards; the cottage's are cut in scallops
		for sz: float in [-1.0, 1.0]:
			var way := -sx * sz
			var bx := Transform3D(Basis(up * way, out, Vector3(0, 0, sz)) * Basis(Vector3.BACK, -PI * 0.5), foot + Vector3(0, 0, sz * (hz + 0.0055)) - out * 0.013)
			var lo := -0.012 if way > 0.0 else -run
			var hi := run if way > 0.0 else 0.012
			OH._plank(_s(k, "x_plank"), bx, -0.018, 0.018, lo, hi, hi, 0.01 + 0.002 * float(sx > 0.0), trim, trim.darkened(0.3), 0.55 + 0.2 * way, true)
			if look == "cottage":
				for i in 6:
					var at := foot + up * run * (i + 0.5) / 6.4 + Vector3(0, 0, sz * (hz + 0.0055)) - out * 0.031
					MS._turn(_s(k, "x_beam"), Transform3D(MS._to(Vector3(0, 0, sz)), at), [[0.0145, -0.0045, trim], [0.0145, 0.003], [0.012, 0.0045], [0.0, 0.0045]], 12)
		var lap := 0.012 if sx > 0.0 else 0.002
		OH._plank(_s(k, "x_beam"), Transform3D(f, Vector3(0, BH_RIDGE, 0) + out * 0.0225), -hz - 0.012, hz + 0.012, -0.036, lap, lap, 0.01, trim.darkened(0.1), trim.darkened(0.35), 0.62)


# The bird, looking out +z, its chest's middle at the origin of "Bird" (which stands where it is when it is out), its head at the
# origin of "Head"; the jaw hinged. `c`: [back and crown, face, breast, beak].
static func _bird(k: Dictionary, c: Array, look: String) -> void:
	for part: String in ["Bird", "Head", "Jaw", "Lids"]:
		k["!" + part] = true
	k["@Bird"] = Vector3(BH_HOLE.x, BH_HOLE.y - 0.012, BH_D * 0.5 + 0.004)
	k["@Head"] = k["@Bird"]
	k["@Lids"] = k["@Bird"]
	var st := _s(k, "x_moist", "Bird")
	_blob(st, Vector3(0, -0.008, -0.045), Vector3(0.046, 0.046, 0.075), func(d: Vector3) -> Color:
		return (c[2] as Color).lerp(c[0], smoothstep(0.1, 0.45, d.y)), Basis(Vector3.RIGHT, -0.2), 10, 16)
	for sx: float in [-1.0, 1.0]:   # (its wings, folded)
		TS._loft(st, [[Vector3(sx * 0.03, 0.016, 0.0), 0.004, 0.004, c[0]], [Vector3(sx * 0.043, 0.004, -0.03), 0.024, 0.007], [Vector3(sx * 0.04, -0.004, -0.075), 0.022, 0.006, (c[0] as Color).darkened(0.25)], [Vector3(sx * 0.024, -0.004, -0.13), 0.004, 0.003]], Vector3.UP, c[0], 1.0, 2, 10)
	# the head: over the neck, its middle a little up and forward
	var hd := _s(k, "x_moist", "Head")
	var hc := Vector3(0, 0.017, 0.016)
	_blob(hd, hc, Vector3(0.0385, 0.037, 0.039), func(d: Vector3) -> Color:
		if look == "barn":   # (a black cap, pulled down on his brow)
			return (c[1] as Color).lerp(c[0], smoothstep(0.42, 0.5, d.y + 0.25 * d.z))
		return (c[2] as Color).lerp((c[1] as Color).lerp(c[0], smoothstep(0.2, 0.7, d.y)), smoothstep(-0.55, -0.25, d.y + 0.25 * absf(d.x))), Basis(), 12, 18)
	if look == "cedar":   # (a little crest)
		for i in 3:
			TS._loft(hd, [[hc + Vector3(0, 0.03, 0.002 - 0.01 * i), 0.006, 0.008, c[0]], [hc + Vector3(0, 0.0365, -0.012 - 0.011 * i), 0.004, 0.0055], [hc + Vector3(0, 0.0395 - 0.004 * i, -0.029 - 0.012 * i), 0.0008, 0.0008]], Vector3.RIGHT, c[0], 1.0, 2, 8)
	for sx: float in [-1.0, 1.0]:
		var e := hc + Vector3(sx * 0.0245, 0.008, 0.0215)
		var b := Basis(Vector3.UP, sx * 0.75)
		if look != "barn":
			_blob(hd, e - Vector3(sx * 0.001, 0, 0.001), Vector3(0.0125, 0.0135, 0.0085), Color(0.95, 0.93, 0.88, 0.3), b, 6, 12)
		_blob(hd, e + b.z * 0.0015, Vector3(0.0098, 0.011, 0.0085), Color(0.02, 0.018, 0.02, 1.0), b, 8, 12)
		_blob(hd, e + b.z * 0.0085 + Vector3(0.0025, 0.0045, 0.0), Vector3(0.0028, 0.003, 0.002), Color(1, 1, 1, 1), b, 4, 7)
		_blob(_s(k, "x_moist", "Lids"), e + b.z * 0.0015, Vector3(0.0126, 0.0136, 0.0102), (c[1] as Color).darkened(0.14), b, 7, 12)
	# the beak: the top half the head's, the lower half its own
	var beak: Color = c[3]
	TS._loft(hd, [[hc + Vector3(0, -0.0015, 0.0345), 0.0105, 0.0065, beak.darkened(0.1)], [hc + Vector3(0, -0.0015, 0.045), 0.0075, 0.0055, beak], [hc + Vector3(0, -0.0055, 0.061), 0.0012, 0.0012, beak.darkened(0.15)]], Vector3.RIGHT, beak, 1.0, 3, 10)
	k["@Jaw"] = Transform3D(Basis(), hc + Vector3(0, -0.0065, 0.034))
	TS._loft(_s(k, "x_moist", "Jaw"), [[Vector3(0, -0.0005, 0), 0.0088, 0.0042, beak.darkened(0.18)], [Vector3(0, -0.0005, 0.01), 0.0065, 0.0036, beak.darkened(0.08)], [Vector3(0, 0.001, 0.0235), 0.001, 0.001]], Vector3.RIGHT, beak, 1.0, 2, 10)
	_blob(_s(k, "x_moist", "Jaw"), Vector3(0, 0.0028, 0.007), Vector3(0.0045, 0.0016, 0.008), Color(0.85, 0.25, 0.28, 0.7), Basis(), 5, 8)
