# A tiki torch for the garden or the beach (Dec 24): a bamboo pole standing in a heap of rounded beach stones, its top
# split into slats and woven into a basket round a brass oil can, a skirt of raffia under the lashing, a snuffer on a cord.
# All our own shape: no face, no carving. E lights it and puts it out (prop_anims.gd "light"), the flame the game's own
# (flame_fx.gd), so a power link does too, and a disguise the same as the real thing.
# Something to be, like the other torches and lanterns; planted like a beach umbrella (yard_props.gd): nothing knocks it over.
# Meters, the ground at y = 0.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")

const WICK := 1.708                 # the top of the wick: where the flame stands
const SPLIT := 1.385                # where the pole is split into slats
const RIM := 1.645                  # ...and where they end
const SLATS := 12
const ROWS := 14                    # strips woven round them
const NODES := [0.115, 0.405, 0.7, 0.985, 1.245]   # the pole's joints

# id: [label, whatever its type says, its palette sections]
const SPECS := {
	"tiki_torch": ["Tiki torch", {"shape": "cylinder", "radius": 0.15, "height": 1.71, "fixed": true}, ["Lighting", "Plants/landscaping", "Decorations"]],
}

const CANE := Color(0.78, 0.65, 0.4, 1.0)       # bamboo's skin, dried in the sun
const SCAR := Color(0.36, 0.23, 0.12, 0.6)      # the ring a leaf left at each joint
const BLOOM := Color(0.9, 0.82, 0.62, 0.5)      # the pale dust under it
const PITH := Color(0.86, 0.75, 0.54, 0.0)      # split: its pale inside
const DYED := Color(0.36, 0.21, 0.125, 0.0)        # strips steeped dark
const BRASS := Color(0.72, 0.53, 0.25, 0.55)

static var _flame: ArrayMesh


static func has(t: String) -> bool:
	return SPECS.has(t)


static func cats(id: String) -> Array:
	return (SPECS[id][2] as Array).duplicate() if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var d: Dictionary = (SPECS[id][1] as Dictionary).duplicate()
		var wide: float = d["radius"] * 2.0
		var k := pow(wide * wide * float(d["height"]), 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		d.merge({"label": SPECS[id][0], "cat": "Lighting", "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)})
		out[id] = d
	return out


static func make(id: String) -> Node3D:
	var root := Node3D.new()
	FK.build(root, id, _shape)
	if _flame == null:
		var st := FlameFX.begin()
		FlameFX.add(st, Vector3(0, WICK - 0.016, 0), 0.25, 0.046, {"seed": 0.31, "embers": 0.55})
		FlameFX.add(st, Vector3(0.011, WICK - 0.014, 0.006), 0.15, 0.03, {"seed": 0.74, "cards": 1})
		FlameFX.add(st, Vector3(-0.01, WICK - 0.014, -0.007), 0.17, 0.03, {"seed": 0.08, "cards": 1})
		_flame = st.commit()
	var fire := MeshInstance3D.new()
	fire.name = "Flame"
	fire.mesh = _flame
	fire.material_override = FlameFX.material("fire")
	FlameFX.dress(fire)
	fire.set_meta("own_flame", true)
	fire.visible = false
	root.add_child(fire)
	root.set_meta("flame_spots", [Vector3(0, WICK + 0.03, 0)])
	return root


# ---------------------------------------------------------------- its parts

static func _shape(k: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1224
	_stones(FK.s(k, "x_stone"), rng)
	_pole(FK.s(k, "x_bamboo"))
	_basket(FK.s(k, "x_bamboo"), rng)
	_can(k)
	_lashing(FK.s(k, "x_rope"))
	_skirt(FK.s(k, "x_straw"), rng)
	_snuffer(k)


# A heap of rounded stones round the pole's foot: it stands on sand, grass or a floor alike.
static func _stones(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	const TONES := [Color(0.62, 0.6, 0.56, 0.4), Color(0.5, 0.5, 0.5, 0.4), Color(0.72, 0.67, 0.58, 0.4), Color(0.56, 0.5, 0.46, 0.4), Color(0.66, 0.66, 0.66, 0.4)]
	for i in 10:
		var low := i < 7
		var a := TAU * (float(i) / 7.0 if low else (float(i) - 6.6) / 3.0) + rng.randf_range(-0.09, 0.09)
		var r := Vector3(rng.randf_range(0.041, 0.05), rng.randf_range(0.025, 0.033), rng.randf_range(0.034, 0.041)) * (1.0 if low else 0.84)
		var out := 0.094 if low else 0.052
		var bas := Basis(Vector3.UP, -a + PI * 0.5 + rng.randf_range(-0.3, 0.3)) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12) if low else 0.32)
		var sd := rng.randf()
		var tone: Color = TONES[i % TONES.size()]
		var lump := func(d: Vector3) -> float: return 0.05 * sin(d.x * 3.1 + sd * 9.0) + 0.045 * sin(d.z * 4.0 + d.y * 2.0 + sd * 21.0)
		FK.into(st, Transform3D(bas, Vector3(cos(a) * out, r.y * 1.09 if low else 0.071, sin(a) * out)), func(t: SurfaceTool) -> void: FK.egg(t, r, tone, 8, 14, sd, lump))


# How far the pole's middle has bent from upright, at height y: grown, not turned. (Straight again where it is split.)
static func _bend(y: float) -> Vector3:
	var s := clampf(y / SPLIT, 0.0, 1.0)
	return Vector3(sin(s * PI) * 0.007, 0.0, sin(s * TAU) * 0.004)


static func _thick(y: float) -> float:
	return lerpf(0.0245, 0.0205, clampf(y / SPLIT, 0.0, 1.0))


static func _pole(st: SurfaceTool) -> void:
	var rings := [[0.004, 1.0, CANE]]   # [height, how many times as thick, color]
	for i in NODES.size():
		var y: float = NODES[i]
		if i > 0:
			rings.append([(y + float(NODES[i - 1])) * 0.5, 0.975, CANE.lerp(Color(0.68, 0.62, 0.36, 1.0), 0.4 + 0.12 * (i % 3))])
		rings.append_array([[y - 0.04, 0.985, CANE], [y - 0.014, 1.02, BLOOM.lerp(CANE, 0.35)], [y - 0.0045, 1.05, BLOOM], [y - 0.002, 1.15, SCAR], [y + 0.001, 1.15, SCAR],
				[y + 0.0035, 1.015, SCAR.lerp(CANE, 0.3)], [y + 0.009, 1.1, CANE.darkened(0.08)], [y + 0.018, 1.04, CANE], [y + 0.045, 0.985, CANE]])
	rings.append([SPLIT + 0.01, 1.0, CANE])
	const N := 12
	FK.sheet(st, rings.size() - 1, N, func(i: int, j: int) -> Array:
		var a := TAU * (j % N) / N
		var y: float = rings[i][0]
		var r := _thick(y) * float(rings[i][1])
		return [_bend(y) + Vector3(cos(a) * r, y, sin(a) * r), rings[i][2], Vector2(float(j) / N, y)], true, 0.2)
	FK.into(st, Transform3D(Basis(), _bend(SPLIT) + Vector3.UP * (SPLIT + 0.01)), func(t: SurfaceTool) -> void: FK.disc(t, _thick(SPLIT), 0.0, PITH.darkened(0.3), N))
	# a twig cut short at two of the joints
	for e: Array in [[1, 0.6], [3, 3.4]]:
		var y: float = NODES[e[0]] + 0.007
		var way := Vector3(cos(e[1]), 0, sin(e[1]))
		var at := _bend(y) + way * _thick(y) * 0.8 + Vector3.UP * y
		_loft(st, [at, at + way * 0.012 + Vector3.UP * 0.008, at + way * 0.019 + Vector3.UP * 0.024], [Vector3.UP, Vector3.UP, -way], [Vector2(0.0075, 0.0075), Vector2(0.0062, 0.0062), Vector2(0.0056, 0.0056)],
				[CANE.darkened(0.1), CANE, CANE], 8, 0.5, false, PITH)


# The basket's slope: how far out it is `s` (0..1) of the way up, and its middle line there.
static func _flare(s: float) -> float:
	return 0.0235 + 0.0665 * pow(s, 0.82) + 0.006 * sin(s * PI)


static func _on(s: float, a: float, more := 0.0) -> Vector3:
	var r := _flare(s) + more
	return Vector3(cos(a) * r, lerpf(SPLIT, RIM, s), sin(a) * r)


# Straight out of the basket's side at `s`.
static func _out(s: float, a: float) -> Vector3:
	var up := (_on(minf(s + 0.02, 1.0), 0.0) - _on(maxf(s - 0.02, 0.0), 0.0)).normalized()
	return Vector3(up.y * cos(a), -up.x, up.y * sin(a))


static func _basket(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	for i in SLATS:   # the pole's own slats, spread
		var a := TAU * i / SLATS
		var pts := []
		var outs := []
		var half := []
		var cols := []
		for j in 9:
			var s := lerpf(-0.03, 1.015, j / 8.0)
			pts.append(_on(s, a) if s > 0.0 else _on(0.0, a) + Vector3.UP * (s * (RIM - SPLIT)))
			outs.append(_out(clampf(s, 0.0, 1.0), a))
			half.append(Vector2(0.0016, lerpf(0.0064, 0.0092, clampf(s, 0.0, 1.0))))
			cols.append(CANE.darkened(0.06 + 0.1 * rng.randf()))
		_loft(st, pts, outs, half, cols, 4, rng.randf(), false, PITH)
	for r in ROWS:   # ...and the strips woven over one and under the next
		var s := lerpf(0.115, 0.925, r / float(ROWS - 1))
		var side := 1.0 if r % 2 == 0 else -1.0
		var dark := r in [4, 5, 9, 10]
		var col: Color = DYED if dark else PITH.darkened(0.04 + 0.13 * rng.randf())
		var pts := []
		var outs := []
		var half := []
		var cols := []
		const M := SLATS * 3
		for j in M:
			var a := TAU * j / M
			pts.append(_on(s, a) + _out(s, a) * (0.0031 * side * cos(a * SLATS * 0.5)))
			outs.append(_out(s, a))
			half.append(Vector2(0.0011, 0.0068))
			cols.append(col.darkened(0.09 * rng.randf()))
		_loft(st, pts, outs, half, cols, 4, rng.randf(), true)
	# the rim: a ring of cane inside and one outside, bound to the slats' ends
	for e: Array in [[0.0066, 0.0], [-0.0066, 0.004]]:
		var pts := []
		var outs := []
		var half := []
		var cols := []
		for j in 48:
			var a := TAU * j / 48.0
			pts.append(_on(1.0, a, e[0]) + Vector3.UP * float(e[1]))
			outs.append(Vector3(cos(a), 0, sin(a)))
			half.append(Vector2(0.0048, 0.0062))
			cols.append(CANE.darkened(0.12 + 0.06 * sin(a * 3.0)))
		_loft(st, pts, outs, half, cols, 6, 0.7, true)
	for i in SLATS:
		var a := TAU * (i + 0.5) / SLATS
		var along := Vector3(-sin(a), 0, cos(a))
		var out := Vector3(cos(a), 0, sin(a))
		var pts := []
		var outs := []
		var half := []
		var cols := []
		for j in 8:
			var b := TAU * j / 8.0
			var d := out * cos(b) + Vector3.UP * sin(b)
			pts.append(_on(1.0, a) + Vector3.UP * 0.002 + out * cos(b) * 0.0132 + Vector3.UP * sin(b) * 0.0092 + along * (0.004 * sin(b)))
			outs.append(d)
			half.append(Vector2(0.0009, 0.0032))
			cols.append(DYED.lightened(0.08))
		_loft(st, pts, outs, half, cols, 4, 0.3, true)


# The oil can in the basket: a brass funnel, its lid screwed down, a collar with the wick standing in it.
static func _can(k: Dictionary) -> void:
	var soot := Color(0.2, 0.15, 0.1, 0.2)
	FK.turn(FK.s(k, "x_gilt"), [[0.0, 1.5, BRASS.darkened(0.25)], [0.034, 1.5], [0.0735, 1.626, BRASS], [0.0765, 1.6285], [0.0775, 1.633], [0.0765, 1.6375], [0.0735, 1.6395, BRASS, true],
			[0.07, 1.6405], [0.066, 1.6385, BRASS.darkened(0.12)], [0.062, 1.6405, BRASS], [0.045, 1.6475, BRASS.darkened(0.05)], [0.029, 1.6525, BRASS.lerp(soot, 0.45)], [0.0205, 1.654, BRASS.lerp(soot, 0.65), true],
			[0.0195, 1.659], [0.0205, 1.661], [0.0205, 1.676, BRASS.lerp(soot, 0.55)], [0.0185, 1.679], [0.0145, 1.68, soot, true], [0.0135, 1.676], [0.0, 1.675]], 28, 0.4)
	for i in 3:   # (the lid's three grips)
		var a := TAU * i / 3.0 + 0.4
		FK.chunk(FK.s(k, "x_gilt"), Vector3(cos(a) * 0.0535, 1.6462, sin(a) * 0.0535), Vector3(0.017, 0.009, 0.0065), 0.0025, BRASS, Basis(Vector3.UP, -a), 0.1, 2)
	var cotton := Color(0.86, 0.8, 0.66, 0.13)
	_loft(FK.s(k, "x_rope"), [Vector3(0, 1.672, 0), Vector3(0, 1.689, 0), Vector3(0.0008, 1.699, 0), Vector3(0.0012, WICK, 0.0005)], [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT],
			[Vector2(0.0095, 0.0095), Vector2(0.0098, 0.0098), Vector2(0.0092, 0.0092), Vector2(0.0062, 0.0062)], [cotton, cotton.darkened(0.25), Color(0.16, 0.12, 0.1, 0.13), Color(0.09, 0.08, 0.08, 0.13)], 12, 0.6, false)


# Rope wound round where the pole splits, so it splits no further, and knotted.
static func _lashing(st: SurfaceTool) -> void:
	var hemp := Color(0.74, 0.6, 0.38, 0.09)
	var pts := []
	var outs := []
	var half := []
	var cols := []
	const TURNS := 5
	for j in TURNS * 14 + 1:
		var a := TAU * j / 14.0 + 1.2
		var y := lerpf(SPLIT - 0.037, SPLIT + 0.004, j / (TURNS * 14.0))
		var out := Vector3(cos(a), 0, sin(a))
		pts.append(_bend(y) + out * (_thick(y) + 0.0034 + 0.0022 * smoothstep(SPLIT - 0.006, SPLIT + 0.004, y)) + Vector3.UP * y)
		outs.append(out)
		half.append(Vector2(0.0044, 0.0044))
		cols.append(hemp.darkened(0.08 + 0.06 * sin(a * 0.7)))
	_loft(st, pts, outs, half, cols, 6, 0.1, false)
	var at := Vector3(cos(1.2), 0, sin(1.2))
	var across := Vector3(-at.z, 0, at.x)
	var knot := at * 0.0295 + Vector3.UP * (SPLIT - 0.017)
	FK.into(st, Transform3D(Basis(Vector3.UP, -1.2), knot), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.0085, 0.0095, 0.011), hemp.darkened(0.05), 6, 10, 0.8))
	for e: Array in [[1.0, 0.052], [-0.7, 0.038]]:   # its two tails
		var w: float = e[0]
		var l: float = e[1]
		_loft(st, [knot, knot + across * 0.011 * w + at * 0.004 - Vector3.UP * 0.006, knot + across * 0.017 * w + at * 0.008 - Vector3.UP * l * 0.6, knot + across * 0.016 * w + at * 0.009 - Vector3.UP * l],
				[at, at, at, at], [Vector2(0.004, 0.004), Vector2(0.0039, 0.0039), Vector2(0.0038, 0.0038), Vector2(0.005, 0.005)], [hemp, hemp, hemp, hemp.lightened(0.1)], 6, 0.4, false)


# Raffia hung under the lashing, two layers of it, every blade its own length.
static func _skirt(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	for i in 42:
		var under := i % 2 == 1
		var a := TAU * i / 42.0 + rng.randf_range(-0.05, 0.05)
		var long := rng.randf_range(0.115, 0.165) * (1.12 if under else 0.92)
		var wide := rng.randf_range(0.0042, 0.0062)
		var flare := rng.randf_range(0.02, 0.034) * (0.7 if under else 1.15)
		var twist := rng.randf_range(-0.5, 0.5)
		var drift := rng.randf_range(-0.16, 0.16)
		var col := Color(0.8, 0.66, 0.4).lerp(Color(0.62, 0.5, 0.28), rng.randf()).lerp(Color(0.56, 0.58, 0.3), 0.25 * rng.randf())
		var y0 := SPLIT - (0.043 if under else 0.036)
		FK.sheet(st, 5, 2, func(r: int, c: int) -> Array:
			var s := r / 5.0
			var aa := a + drift * s
			var out := Vector3(cos(aa), 0, sin(aa))
			var x := float(c) - 1.0
			var side := Vector3(-out.z, 0, out.x).rotated(Vector3.UP, twist * s)
			var w := wide * (0.75 + 0.5 * sin(PI * minf(s * 1.15, 1.0))) * (1.0 if r < 5 else 0.12)
			var p := out * (0.0262 + (0.0 if under else 0.0035) + flare * sin(s * PI * 0.62) + 0.0012 * (1.0 - absf(x))) + Vector3.UP * (y0 - long * (s - 0.06 * sin(s * PI)))
			return [_bend(p.y) + p + side * w * x, col.darkened(0.28 * (1.0 - s) * (1.0 if under else 0.6)), Vector2(s * long, x * wide)], false, rng.randf())


# The snuffer: a little brass cone hung from the rim, to put over the wick.
static func _snuffer(k: Dictionary) -> void:
	var at := Vector3(0, 0, _flare(1.0) + 0.0245)
	var top := RIM - 0.066
	var cord := Color(0.5, 0.37, 0.22, 0.045)
	var rope := FK.s(k, "x_rope")
	_loft(rope, [Vector3(0, RIM + 0.0085, _flare(1.0) + 0.0005), Vector3(0, RIM + 0.0125, _flare(1.0) + 0.009), Vector3(0, RIM + 0.0075, at.z - 0.003), Vector3(0, RIM - 0.006, at.z), Vector3(0, top + 0.004, at.z)],
			[Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT], [Vector2(0.0017, 0.0017), Vector2(0.0017, 0.0017), Vector2(0.0017, 0.0017), Vector2(0.0017, 0.0017), Vector2(0.0017, 0.0017)],
			[cord, cord, cord, cord, cord], 5, 0.9, false)
	var st := FK.s(k, "x_gilt")
	FK.into(st, Transform3D(Basis.IDENTITY, Vector3(0, top, at.z)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.0, -0.034, BRASS.darkened(0.6)], [0.0165, -0.045], [0.0178, -0.0465, BRASS], [0.0188, -0.045], [0.0188, -0.041], [0.0168, -0.039, BRASS, true], [0.0095, -0.016], [0.0045, -0.006], [0.0035, -0.004, BRASS, true],
				[0.0052, -0.002], [0.0052, 0.001], [0.0034, 0.003], [0.0, 0.0036]], 16, 0.6))


# A strip or a cord along pts: outs[i] the way its first side faces there, half[i] = (half as thick that way, half as wide
# across). Four sides make a flat strip, more a round one. UV u once round, v meters along. closed: a hoop; cap: what a cut end is colored.
static func _loft(st: SurfaceTool, pts: Array, outs: Array, half: Array, cols: Array, n: int, seed: float, closed: bool, cap := Color(-1, 0, 0)) -> void:
	var m := pts.size()
	var along := [0.0]
	for i in m if closed else m - 1:
		along.append(float(along[i]) + (pts[i] as Vector3).distance_to(pts[(i + 1) % m]))
	var ring := func(i: int, j: int) -> Array:
		var q := i % m
		var ahead: Vector3 = pts[(q + 1) % m] if closed or q < m - 1 else pts[q]
		var behind: Vector3 = pts[(q - 1 + m) % m] if closed or q > 0 else pts[q]
		var t := (ahead - behind).normalized()
		var o: Vector3 = outs[q]
		o = (o - t * o.dot(t)).normalized()
		var a := TAU * ((j % n) + (0.5 if n == 4 else 0.0)) / n
		var h: Vector2 = half[q] * (1.41421 if n == 4 else 1.0)
		return [(pts[q] as Vector3) + o * cos(a) * h.x + t.cross(o) * sin(a) * h.y, cols[q], Vector2(float(j) / n, along[i])]
	FK.sheet(st, m if closed else m - 1, n, ring, false, seed)
	if closed:
		return
	for e: int in [0, m - 1]:
		FK.grp(st, seed)
		var way := ((pts[e] as Vector3) - (pts[1 if e == 0 else m - 2] as Vector3)).normalized()
		var c: Color = cols[e] if cap.r < 0.0 else cap
		for j in n:
			var a: Array = ring.call(e, j)
			var b: Array = ring.call(e, j + 1)
			FK.tri(st, [pts[e], c, Vector2(0.5, along[e])], [a[0], c, Vector2(0.45, along[e])], [b[0], c, Vector2(0.55, along[e])], way)
