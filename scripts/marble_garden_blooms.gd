# What grows on marble_garden.gd's pieces (Dec 23 2026): the blossom in the wall's trough and in the pier's urn, and the climbing
# roses on the wall's face. Light copies of flora.gd's flowers (a blossom 15 triangles, a rose about 90), written into one Bag, drawn
# with its material. Nothing here is solid. Every place comes from a fixed seed: the same flowers on every screen.
extends RefCounted

const Flora = preload("res://scripts/flora.gd")

const LEAF := Color(0.24, 0.42, 0.14)
const LEAF_LIT := Color(0.42, 0.56, 0.2)
const ROSE_LEAF := Color(0.17, 0.35, 0.14)
const CANE := Color(0.32, 0.33, 0.17)
const YELLOW := Color(1.0, 0.8, 0.14)
const AMBER := Color(0.98, 0.62, 0.08)
const WHITE := Color(0.99, 0.97, 0.91)
const CREAM := Color(0.95, 0.88, 0.66)


static func _frame(face: Vector3) -> Array:
	face = face.normalized()
	var u := face.cross(Vector3.FORWARD if absf(face.z) < 0.9 else Vector3.RIGHT).normalized()
	return [face, u, face.cross(u)]


# An open blossom: n broad petals and a domed gold eye. s = its radius.
static func bloom(b: Flora.Bag, at: Vector3, face: Vector3, s: float, col: Color, throat: Color, turn := 0.0, n := 5) -> void:
	var f := _frame(face)
	face = f[0]
	for i in n:
		var a := TAU * i / n + turn
		var d: Vector3 = f[1] * cos(a) + f[2] * sin(a)
		b.leaf(at + d * s * 0.05 + face * 0.002 * (i % 2), d + face * 0.42, face, s, s * 1.12, 2, throat, col)
	var ring := []
	for i in 5:
		var a := TAU * i / 5.0
		var d: Vector3 = f[1] * cos(a) + f[2] * sin(a)
		ring.append(b.put(at + d * s * 0.2 + face * s * 0.1, (d + face * 0.5).normalized(), Color.WHITE, Vector2(14.0 + 0.5 + 0.4 * cos(a), 0.5 + 0.5 * sin(a)), b.sway))
	var top := b.put(at + face * s * 0.27, face, Color.WHITE, Vector2(14.5, 0.5), b.sway)
	for i in 5:
		b.tri(ring[i], ring[(i + 1) % 5], top)


# A full rose: a tight heart, two rings of cupped petals rolling open.
static func rose(b: Flora.Bag, at: Vector3, face: Vector3, s: float, col: Color, heart: Color, turn := 0.0) -> void:
	var f := _frame(face)
	face = f[0]
	for r: Array in [[3, 0.12, 0.52, 0.5, 1], [5, 0.62, 0.8, 0.78, 2], [5, 1.12, 1.0, 0.95, 2]]:
		var n: int = r[0]
		for i in n:
			var a := TAU * i / n + turn + float(r[1]) * 1.7
			var d: Vector3 = f[1] * cos(a) + f[2] * sin(a)
			var op: float = r[1]
			b.leaf(at + d * s * 0.06 * op - face * s * 0.1, face * cos(op) + d * sin(op), face * sin(op) - d * cos(op), s * float(r[2]), s * float(r[3]), 2,
					heart.lerp(col, 0.45 * op), col, r[4], -0.2 + 0.5 * op, 0.75, 2)


static func bud(b: Flora.Bag, at: Vector3, face: Vector3, s: float, col: Color) -> void:
	var f := _frame(face)
	for i in 3:
		var a := TAU * i / 3.0
		var d: Vector3 = f[1] * cos(a) + f[2] * sin(a)
		b.leaf(at + d * s * 0.12, f[0] + d * 0.2, d, s, s * 0.75, 2, col.darkened(0.1), col, 1, 0.0, -0.5)
		b.leaf(at + d * s * 0.2, f[0] + d * 0.45, d, s * 0.7, s * 0.4, 0, ROSE_LEAF, LEAF, 1)


static func shoot(b: Flora.Bag, at: Vector3, dir: Vector3, out: Vector3, len: float, col: Color, rng: RandomNumberGenerator) -> void:
	var t := rng.randf_range(0.8, 1.2)
	b.leaf(at, dir, out, len, len * rng.randf_range(0.75, 0.95), 4, Color(col.r * t, col.g * t, col.b * t), LEAF_LIT * Color(t, t, t))


# Presses what hangs further out than z = from in toward the wall, so that nothing stands out past z = most.
static func tuck(b: Flora.Bag, from: float, most: float) -> void:
	var far := from
	for p: Vector3 in b.v:
		far = maxf(far, p.z)
	if far <= most:
		return
	for i in b.v.size():
		var p := b.v[i]
		if p.z > from:
			b.v[i] = Vector3(p.x, p.y, from + (p.z - from) * (most - from) / (far - from))


# How full the trough is along x: clumps, never bare.
static func _full(x: float) -> float:
	return clampf(0.55 + 0.35 * sin(x * 3.9 + 0.8) + 0.25 * sin(x * 7.7 + 2.0), 0.15, 1.0)


# The wall's trough, x0..x1 along it: soil, greens standing up and falling over the rim (z = rim, y = top), trails down the face, yellow
# and white blossom thickest in the clumps.
static func trough(b: Flora.Bag, half: float, z0: float, rim: float, top: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90417
	var soil := []
	for i in 13:
		var x := lerpf(-half, half, i / 12.0)
		soil.append([b.put(Vector3(x, top - 0.011, z0), Vector3.UP, Color(0.3, 0.22, 0.15), Vector2(64.1, x + 2.0)), b.put(Vector3(x, top - 0.011, rim - 0.055), Vector3.UP, Color(0.3, 0.22, 0.15), Vector2(64.9, x + 2.0))])
	for i in 12:
		b.tri(soil[i][0], soil[i][1], soil[i + 1][1])
		b.tri(soil[i][0], soil[i + 1][1], soil[i + 1][0])
	b.sway = 0.35
	for i in 112:   # standing
		var x := rng.randf_range(-half, half)
		var g := _full(x)
		var dir := Vector3(rng.randf_range(-0.7, 0.7), 1.0, rng.randf_range(-0.15, 0.8))
		shoot(b, Vector3(x, top - 0.02, rng.randf_range(z0 + 0.02, rim - 0.06)), dir, Vector3(rng.randf_range(-0.4, 0.4), 0.5, 1.0), lerpf(0.1, 0.19, g) * rng.randf_range(0.8, 1.15), LEAF, rng)
	for i in 112:   # over the rim
		var x := rng.randf_range(-half, half)
		var g := _full(x)
		var y := top + rng.randf_range(-0.02, 0.05)
		shoot(b, Vector3(x, y, rim - rng.randf_range(0.0, 0.05)), Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-1.2, 0.1), rng.randf_range(0.1, 0.5)), Vector3(rng.randf_range(-0.3, 0.3), 0.7, 1.0), lerpf(0.1, 0.17, g), LEAF, rng)
	var spots := []   # where a trail offers a place for a flower: [at, face]
	for t in 11:   # trails
		var x := lerpf(-half + 0.1, half - 0.1, (t + rng.randf_range(0.2, 0.8)) / 11.0)
		var g := _full(x)
		var long := lerpf(0.18, 0.72, g * g) * rng.randf_range(0.8, 1.1)
		var n := int(ceil(long / 0.05))
		var ph := rng.randf() * TAU
		for i in n:
			var u := float(i) / n
			var p := Vector3(x + 0.05 * sin(u * 5.0 + ph) * u, top - 0.03 - long * u, lerpf(rim + 0.015, rim - 0.055, u * u * long))
			b.sway = 0.4 + 0.5 * u
			for e: float in [-1.0, 1.0]:
				shoot(b, p, Vector3(e * rng.randf_range(0.25, 0.9), -1.0, rng.randf_range(0.0, 0.35)), Vector3(e * 0.3, 0.35, 1.0), lerpf(0.15, 0.095, u) * rng.randf_range(0.85, 1.15), LEAF, rng)
			if rng.randf() < 0.55:
				spots.append([p + Vector3(rng.randf_range(-0.05, 0.05), 0.0, 0.035), Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.1, 0.6), 1.0)])
	b.sway = 0.4
	for q: Array in spots:
		var white := rng.randf() < 0.35
		bloom(b, q[0], q[1], rng.randf_range(0.026, 0.038), WHITE if white else YELLOW, CREAM if white else AMBER, rng.randf() * TAU)
	var put := 0
	while put < 73:
		var x := rng.randf_range(-half, half)
		var g := _full(x)
		if rng.randf() > g + 0.12:
			continue
		put += 1
		var a := rng.randf_range(-0.55, 1.2)   # round the rim: from hanging in front to standing on top
		var r := rng.randf_range(0.07, 0.105) * lerpf(0.75, 1.12, g)
		var at := Vector3(x, top + 0.015 + sin(a) * r, rim - 0.05 + cos(a) * r)
		var white := sin(x * 5.3 + 1.0) > 0.45 or rng.randf() < 0.12
		bloom(b, at, Vector3(rng.randf_range(-0.45, 0.45), sin(a) + 0.2, cos(a) + 0.25), rng.randf_range(0.032, 0.05), WHITE if white else YELLOW, CREAM if white else AMBER, rng.randf() * TAU)
	for i in 11:   # the big ones: double yellow roses in the thick of it
		var x := lerpf(-half + 0.12, half - 0.12, (i + rng.randf_range(0.1, 0.9)) / 11.0)
		var a := rng.randf_range(0.0, 0.8)
		rose(b, Vector3(x, top + 0.03 + sin(a) * 0.11, rim - 0.05 + cos(a) * 0.105), Vector3(rng.randf_range(-0.4, 0.4), sin(a) + 0.15, cos(a) + 0.3), rng.randf_range(0.052, 0.066),
				WHITE if i % 4 == 1 else YELLOW, CREAM if i % 4 == 1 else AMBER, rng.randf() * TAU)


# White roses climbing the wall: canes out of the ground at its foot, fanning up over the panels to the coping, leaves all along them.
# face, foot, coping: how far out (z) the wall's face, its foot and its coping stand; top: the coping's height.
static func climbing(b: Flora.Bag, face: float, foot: float, coping: float, top: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 51283
	var spots := []
	# canes: [foot x, tip x, tip y, how far it bows, phase]
	for c: Array in [[-0.74, -1.12, 1.57, 0.1, 0.5], [-0.7, -0.62, 1.6, -0.16, 1.9], [-0.68, -0.08, 1.58, 0.12, 3.0], [-0.66, 0.02, 0.86, 0.2, 5.2], [0.5, 0.34, 1.6, 0.14, 0.2], [0.54, 1.0, 1.58, -0.14, 2.4], [0.57, 1.14, 0.98, -0.12, 4.1]]:
		var pts := []
		var radii := []
		var n := 11
		for i in n + 1:
			var u := float(i) / n
			var y := float(c[2]) * (u if float(c[2]) > 1.2 else sin(u * 1.45))
			var x := lerpf(c[0], c[1], pow(u, 1.2)) + float(c[3]) * sin(u * PI) + 0.045 * sin(u * 8.0 + float(c[4])) * u
			var z := face + 0.024 + 0.012 * sin(u * 9.0 + float(c[4]))
			z = lerpf(foot + 0.02, z, smoothstep(0.14, 0.27, y))
			z = lerpf(z, coping + 0.022, smoothstep(1.2, 1.35, y))
			pts.append(Vector3(x, y, z))
			radii.append(lerpf(0.013, 0.005, u))
		b.sway = 0.0
		b.tube(pts, radii, CANE.darkened(0.2), 3, 6, CANE, false, false)
		for i in range(1, n + 1):
			var p: Vector3 = pts[i]
			var u := float(i) / n
			b.sway = 0.3 * u
			var up: Vector3 = ((p - (pts[i - 1] as Vector3)).normalized())
			for j in 7:   # sprays of leaves either side, lying along the stone
				var q: Vector3 = p.lerp(pts[i - 1], rng.randf())
				var e := 1.0 if j % 2 == 0 else -1.0
				var dir := Vector3(e * rng.randf_range(0.5, 1.3), rng.randf_range(-0.5, 0.35), rng.randf_range(0.02, 0.3)) + up * rng.randf_range(0.0, 0.8)
				if q.y < 0.2:
					dir.y = absf(dir.y)
				shoot(b, q + Vector3(0, 0, 0.003 + 0.004 * j), dir, Vector3(e * 0.12, 0.35, 1.0), rng.randf_range(0.17, 0.27) * lerpf(1.0, 0.8, u), ROSE_LEAF, rng)
			if i >= 3:
				spots.append([p + Vector3(rng.randf_range(-0.13, 0.13), rng.randf_range(-0.05, 0.05), rng.randf_range(0.05, 0.08)), u])
		spots.append([(pts[n] as Vector3) + Vector3(0, 0.02, 0.035), 1.0])
	b.sway = 0.25
	var i := 0
	for q: Array in spots:
		i += 1
		var fc := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.0, 0.6), 1.0)
		if i % 4 != 0:
			bloom(b, q[0], fc, rng.randf_range(0.04, 0.052), WHITE, CREAM, rng.randf() * TAU)
			if i % 2 == 0:
				bloom(b, (q[0] as Vector3) + Vector3(0.075, 0.035, -0.012), fc + Vector3(0.4, 0.2, 0), 0.036, WHITE, CREAM, rng.randf() * TAU)
		else:
			rose(b, q[0], fc, rng.randf_range(0.068, 0.085), WHITE, Color(0.98, 0.84, 0.56), rng.randf() * TAU)


# A bouquet standing in an urn whose rim is a circle of radius r at height y.
static func urn(b: Flora.Bag, y: float, r: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77031
	b.sway = 0.4
	for i in 78:
		var a := i * 2.39996
		var t := sqrt((i + 0.5) / 78.0)
		var d := Vector3(cos(a), 0, sin(a))
		var turn := Vector3(-d.z, 0, d.x) * rng.randf_range(-0.9, 0.9)
		if t < 0.62:   # standing in the middle
			shoot(b, Vector3(0, y - 0.03, 0) + d * r * t * 0.9, d * t * 1.3 + Vector3.UP + turn * 0.3, d + Vector3.UP * 0.5, rng.randf_range(0.18, 0.26), LEAF, rng)
		else:          # tumbling over the rim, their faces outward
			shoot(b, Vector3(0, y + rng.randf_range(0.0, 0.07), 0) + d * (r + 0.02), d * rng.randf_range(0.25, 0.7) + turn + Vector3.UP * rng.randf_range(-1.0, 0.25), d + Vector3.UP * 0.7, rng.randf_range(0.13, 0.19), LEAF, rng)
	for i in 12:   # a few trails over the rim
		var a := i * 0.9 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		for j in 1 + i % 3:
			shoot(b, Vector3(0, y - 0.02 - 0.07 * j, 0) + d * (r + 0.035), Vector3(d.x * 0.3, -1.0, d.z * 0.3), d + Vector3.UP * 0.2, 0.13, LEAF, rng)
	for i in 32:
		var a := i * 2.39996 + 0.7
		var t := sqrt((i + 0.5) / 32.0)
		var d := Vector3(cos(a), 0, sin(a))
		var at := Vector3(0, y + 0.01, 0) + d * (r + 0.07) * sin(t * 1.5) + Vector3.UP * 0.2 * cos(t * 1.55)
		var face := d * t + Vector3.UP * (1.1 - 0.8 * t) + Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
		var white := i % 3 == 1
		if i % 8 == 0:
			rose(b, at + face.normalized() * 0.01, face, rng.randf_range(0.052, 0.062), WHITE if i % 16 == 8 else YELLOW, CREAM if i % 16 == 8 else AMBER, rng.randf() * TAU)
		else:
			bloom(b, at, face, rng.randf_range(0.034, 0.048), WHITE if white else YELLOW, CREAM if white else AMBER, rng.randf() * TAU)
