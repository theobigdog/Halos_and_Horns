# The grass ground block's slider (a map builder's note, Dec 21: "Please make grass adjustable with a slider. It could go
# from moss only (no grassy sticky uppy bits) to a grass-filled field full of wildflowers. That could replace all three
# existing grass types."). A piece's key "grow", 0 to MOST:
#   0      moss only: painted, no blades at all (it had domes of moss standing on it until Dec 22: "bumpy", not wanted)
#   LAWN   the lawn as it always was (the key is left out: MapData.clean), drawn by ground_block.gd's own code
#   MESSY, MEADOW   about where the two older kinds stood; those still load, and look as they did, until the slider moves
#   MOST   a tall meadow full of wildflowers
#   KEMPT  a lawn kept short, like a golf course: dense, even, bright, nothing standing up out of it (Dec 22). It came after
#          the others, so its number is past the end; on the slider it sits just before the lawn (STOPS).
# In between everything grows from where it stands: each blade, clump and flower has its place, its size and the point
# on the slider where it comes up from the block's own seed, so moving the slider a step only makes them a bit bigger or
# smaller and brings up a few more. The surface under it is ground_block.gd's shader (`grow`, -1 moss .. 0 lawn .. 1).
#
# extras(grow, size, q) gives what ground_block's _build_extras adds, [MultiMesh, material, shadow, how far it is drawn].
# Every graphics setting rolls the same dice and draws fewer of the same things (SHARE); a lawn or lower has none on Low,
# as it always had none. No grass slows anybody or hides more than the older meadow did (knee high): brush.gd has none of it.
extends RefCounted

const Flora = preload("res://scripts/flora.gd")
const NatureLook = preload("res://scripts/nature_look.gd")
const Meadow = preload("res://scripts/flora_meadow.gd")

const MOST := 20
const LAWN := 6
const MESSY := 11
const MEADOW := 16
const KEMPT := 21
const STOPS := [0, 1, 2, 3, 4, 5, KEMPT, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20]   # the slider's places, left to right
const PRESET := "grass_kempt"            # the palette's own entry for KEMPT ("ground:grass_kempt": the one grass, set to it)
const SHARE := [0.14, 0.42, 1.0]         # of the tall grass and flowers, by quality
const CELL := 10.0                       # m: a bigger block's tall grass is cut into squares, so what is far off or behind isn't drawn
const FAR := [32.0, 55.0, 80.0]          # ...and drawn this far, by quality (the ground's own colour carries on past it)
const CLUMPS := 6.0                      # long tufts a square metre at the top of the slider
const CLUMPS_MOST := 870                 # ...thinning out past 12 x 12 m (a piece stays under the 40,000 triangles test_models allows)
const FLOWERS_M2 := 2.2                  # wildflowers a square metre at the top
const FLOWERS_MOST := 320
const KINDS := ["poppy", "corn", "daisy", "butter", "cosmos", "lupin", "parsley"]
const WORDS := ["Moss", "Moss", "Mossy lawn", "Mossy lawn", "Short lawn", "Short lawn", "Lawn", "Lawn", "Long lawn", "Long lawn",
		"Unkempt", "Unkempt", "Unkempt", "Long grass", "Long grass", "Meadow", "Meadow", "Meadow", "Wildflowers", "Wildflowers", "Full of wildflowers"]


static func words(g: int) -> String:
	return "Kempt lawn (golf course)" if g == KEMPT else WORDS[clampi(g, 0, MOST)]


# The slider's place for a stored number, and the other way.
static func stop_of(g: int) -> int:
	return maxi(STOPS.find(g), 0)


static func at_stop(i: int) -> int:
	return STOPS[clampi(i, 0, STOPS.size() - 1)]


static func stop_words(i: int) -> String:
	return words(at_stop(i))


# What ground_block's shader takes: -1 moss, 0 the lawn, 1 the ground under a full meadow, 1.2 the kempt lawn.
static func shade(g: int) -> float:
	if g == KEMPT:
		return 1.2
	return (float(g) - LAWN) / LAWN if g < LAWN else float(g - LAWN) / float(MOST - LAWN)


# How far something that comes up at `from` (0..1) and is full grown `over` later has got.
static func _up(t: float, from: float, over: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - from) / over, 0.0, 1.0))


static func _drawn(i: int, q: int) -> bool:
	return float((i * 37) % 100) < SHARE[clampi(q, 0, 2)] * 100.0


static func extras(g: int, sz: Vector3, q: int) -> Array:
	var out := []
	if g == KEMPT:   # (mown: nothing stands up out of it)
		return out
	var area := sz.x * sz.z
	var top := sz.y
	var no_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t := shade(g)
	var tag := "%.2f|%.2f|%.2f" % [sz.x, sz.y, sz.z]
	var tufts := []    # [Transform3D, Color]
	# ---- the lawn's own tufts and little flowers: the very same dice as ground_block.gd's "grass", smaller toward the
	# moss, bigger and in uneven patches toward the unkempt, giving way under the long grass ----
	var lawn := RandomNumberGenerator.new()
	lawn.seed = hash("grass|" + tag)
	var own := RandomNumberGenerator.new()
	own.seed = hash("growth|" + tag)
	var px := own.randf() * 100.0
	var pz := own.randf() * 100.0
	var patch := func(x: float, z: float) -> float:
		return 0.5 + 0.25 * sin(x * 0.9 + px) * sin(z * 0.77 + pz) + 0.25 * sin(x * 0.37 - z * 0.53 + px * 0.5)
	if q >= 1:
		var n := clampi(int(area * (15.0 if q >= 2 else 5.0)), 0, 900 if q >= 2 else 260)
		if n >= 2:
			for i in n:
				var pos := Vector3(lawn.randf_range(-0.5, 0.5) * (sz.x - 0.12), top, lawn.randf_range(-0.5, 0.5) * (sz.z - 0.12))
				var s := lawn.randf_range(0.6, 1.1)
				var turn := lawn.randf() * TAU
				var h := s * lawn.randf_range(0.6, 1.0)
				var sh := lawn.randf_range(0.8, 1.15)
				var col := Color(sh * lawn.randf_range(0.95, 1.08), sh, sh * lawn.randf_range(0.85, 1.0))
				var born := float((i * 61) % 100) / 100.0
				var tilt := 0.0
				if t < 0.0:
					var k := _up(1.0 + t, 0.1 + born * 0.5, 0.4)
					if k <= 0.03:
						continue
					s *= lerpf(0.4, 1.0, k)
					h *= k
				elif t > 0.0:
					var pa: float = patch.call(pos.x, pos.z)
					var m := _up(t, 0.0, 0.4)
					h *= lerpf(1.0, lerpf(0.9, 2.2, pa), m)
					s *= lerpf(1.0, lerpf(0.9, 1.3, pa), m)
					tilt = born * 0.3 * m
					# (the long grass closes over most of them: a third are left by the meadow, so it costs no more)
					var left := clampf((1.0 - 0.65 * _up(t, 0.1, 0.6) - born) / 0.1, 0.0, 1.0)
					if left <= 0.05:
						continue
					h *= left
					s *= lerpf(0.5, 1.0, left)
				var b := Basis(Vector3.UP, turn).scaled(Vector3(s, h, s))
				if tilt > 0.0:
					b = Basis(Vector3(cos(turn), 0, sin(turn)), tilt) * b
				tufts.append([Transform3D(b, pos), col])
		var fn := clampi(int(area * (1.2 if q >= 2 else 0.4)), 0, 80)
		var little := _up(1.0 + t, 0.55, 0.45) if t < 0.0 else 1.0 - 0.7 * _up(t, 0.4, 0.4)
		if fn >= 1 and little > 0.05:
			var fxf := []
			var fcols := []
			for i in fn:
				var pos := Vector3(lawn.randf_range(-0.5, 0.5) * (sz.x - 0.15), top + 0.06, lawn.randf_range(-0.5, 0.5) * (sz.z - 0.15))
				fxf.append(Transform3D(Basis().scaled(Vector3(1.0, 0.5, 1.0) * lawn.randf_range(0.018, 0.03) * little), pos - Vector3(0, lerpf(0.055, 0.035, little), 0)))
				fcols.append([Color(0.98, 0.97, 0.92), Color(0.98, 0.85, 0.2), Color(0.75, 0.55, 0.9)][lawn.randi() % 3])
			out.append([_multi(Flora.wild_flower(), fxf, fcols), Flora.material(), no_shadow])
	if t > 0.0:
		_long_grass(tufts, t, sz, q, tag, patch)
	_squares(out, tufts, sz, q)
	if t > 0.0:
		_flowers(out, t, sz, q, tag)
	return out


# The long grass: tufts up to 2.7 times the lawn's, flopping, thickest in drifts and closing up as the slider goes up.
static func _long_grass(tufts: Array, t: float, sz: Vector3, q: int, tag: String, patch: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("long|" + tag)
	var n := mini(int(sz.x * sz.z * CLUMPS), CLUMPS_MOST)
	for i in n:
		var pos := Vector3(rng.randf_range(-0.5, 0.5) * (sz.x - 0.1), sz.y, rng.randf_range(-0.5, 0.5) * (sz.z - 0.1))
		var pa: float = patch.call(pos.x, pos.z)
		var s := rng.randf_range(0.75, 1.1)
		var turn := rng.randf() * TAU
		var way := rng.randf() * TAU
		var flop := rng.randf_range(0.02, 0.3)
		var tall := rng.randf_range(0.75, 1.15) * lerpf(0.85, 1.1, pa)
		var dry := rng.randf() * rng.randf() * 0.55
		var sh := rng.randf_range(0.8, 1.12)
		var die := rng.randf()
		if not _drawn(i, q):
			continue
		var from := clampf(die * 0.75 + (0.5 - pa) * 0.35, 0.02, 0.8)   # (the drifts come up first)
		var k := _up(t, from, 0.2)
		if k <= 0.02:
			continue
		var len := 2.7 * lerpf(0.55, 1.0, _up(t, 0.1, 0.8)) * tall * s * k
		var wide := s * 1.25 * lerpf(0.4, 1.0, k)
		var b := Basis(Vector3(cos(way), 0, sin(way)), flop) * Basis(Vector3.UP, turn).scaled(Vector3(wide, len, wide))
		tufts.append([Transform3D(b, pos), Color(sh * lerpf(0.95, 1.75, dry), sh * lerpf(0.98, 1.2, dry), sh * lerpf(0.95, 0.65, dry))])


# Everything drawn with the one tuft, a batch a square on a big block.
static func _squares(out: Array, tufts: Array, sz: Vector3, q: int) -> void:
	if tufts.is_empty():
		return
	var nx := maxi(1, int(sz.x / CELL))
	var nz := maxi(1, int(sz.z / CELL))
	var cells := {}
	for e: Array in tufts:
		var o: Vector3 = (e[0] as Transform3D).origin
		var c := clampi(int((o.x / sz.x + 0.5) * nx), 0, nx - 1) + nx * clampi(int((o.z / sz.z + 0.5) * nz), 0, nz - 1)
		if not cells.has(c):
			cells[c] = [[], []]
		cells[c][0].append(e[0])
		cells[c][1].append(e[1])
	var keys := cells.keys()
	keys.sort()
	for c in keys:
		var part := [_multi(NatureLook._tuft(), cells[c][0], cells[c][1]), Meadow._tuft_mat(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF]
		if nx * nz > 1:
			part.append(FAR[clampi(q, 0, 2)])
		out.append(part)


# Seed heads, weeds and wildflowers. The flowers grow in drifts of a kind, each kind in its own part of the field, mixed
# at the borders.
static func _flowers(out: Array, t: float, sz: Vector3, q: int, tag: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("wild|" + tag)
	var area := sz.x * sz.z
	var no_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var got := {}   # name -> [[Transform3D], [Color]]
	var add := func(what: String, pos: Vector3, turn: float, s: Vector3, v: float) -> void:
		if not got.has(what):
			got[what] = [[], []]
		got[what][0].append(Transform3D(Basis(Vector3.UP, turn).scaled(s), pos))
		got[what][1].append(Color(v, v, v))
	var spot := func() -> Vector3:
		return Vector3(rng.randf_range(-0.5, 0.5) * (sz.x - 0.12), sz.y, rng.randf_range(-0.5, 0.5) * (sz.z - 0.12))
	for i in clampi(int(area * 0.5), 0, 60):    # grass gone to seed
		var pos: Vector3 = spot.call()
		var s := rng.randf_range(0.6, 0.95)
		var turn := rng.randf() * TAU
		var from := rng.randf_range(0.12, 0.7)
		var v := rng.randf_range(0.85, 1.1)
		var k := _up(t, from, 0.2)
		if k > 0.02 and _drawn(i, q):
			add.call("heads", pos, turn, Vector3.ONE * s * k * lerpf(0.55, 1.0, t), v)
	for i in clampi(int(area * 0.3), 0, 36):    # dandelions and clover, in the unkempt middle
		var pos: Vector3 = spot.call()
		var s := rng.randf_range(1.1, 1.6)
		var turn := rng.randf() * TAU
		var from := rng.randf_range(0.02, 0.35)
		var v := rng.randf_range(0.88, 1.08)
		var k := _up(t, from, 0.15) * (1.0 - _up(t, 0.55 + from * 0.5, 0.2))
		if k > 0.02 and _drawn(i, q):
			add.call("dandelion" if i % 2 == 0 else "clover", pos, turn, Vector3.ONE * s * k, v)
	# where each kind grows: two slow waves of its own
	var ph := []
	for f in KINDS.size():
		ph.append([rng.randf() * TAU, rng.randf() * TAU, rng.randf_range(0.25, 0.5), rng.randf_range(0.25, 0.5)])
	for i in clampi(int(area * FLOWERS_M2), 0, FLOWERS_MOST):
		var pos: Vector3 = spot.call()
		var die := rng.randf()
		var from := 0.22 + 0.62 * float(i) / maxf(1.0, minf(area * FLOWERS_M2, FLOWERS_MOST))
		var s := rng.randf_range(0.85, 1.2)
		var turn := rng.randf() * TAU
		var hi := rng.randf_range(0.85, 1.15)
		var v := rng.randf_range(0.9, 1.08)
		var k := _up(t, from, 0.16)
		if k <= 0.02 or not _drawn(i, q):
			continue
		var sum := 0.0
		var w := []
		for f in KINDS.size():
			var here := 0.5 + 0.5 * sin(pos.x * ph[f][2] + ph[f][0]) * sin(pos.z * ph[f][3] + ph[f][1])
			w.append(0.05 + pow(here, 4.0))
			sum += w[f]
		var pick := 0
		var at := die * sum
		while pick < KINDS.size() - 1 and at > w[pick]:
			at -= w[pick]
			pick += 1
		add.call(KINDS[pick], pos, turn, Vector3(s, s * hi, s) * k * lerpf(0.75, 1.0, t), v)
	var names := got.keys()
	names.sort()
	for what: String in names:
		var mesh: ArrayMesh
		match what:
			"heads": mesh = Meadow._seed_heads()
			"dandelion": mesh = Meadow._dandelion()
			"clover": mesh = Meadow._clover()
			_: mesh = _bloom(what)
		out.append([_multi(mesh, got[what][0], got[what][1]), Flora.material(), no_shadow])


# One wildflower on its stalk, 0.6 to 0.85 m, standing just over the long grass: the older meadow's kinds and two more,
# with far fewer triangles each (about 40), so a field can be full of them.
static func _bloom(f: String) -> ArrayMesh:
	return Flora.cached("growth_bloom_" + f, func(b: Flora.Bag) -> void:
		var FG: GDScript = load("res://scripts/flora_garden.gd")
		var h: float = {"poppy": 0.68, "corn": 0.72, "daisy": 0.66, "butter": 0.58, "cosmos": 0.76, "lupin": 0.62, "parsley": 0.82}[f]
		var top := Vector3(0.025, h, 0.015)
		var green := Meadow.GRASS.darkened(0.05)
		b.sway = 0.9
		b.tube([Vector3.ZERO, top], [0.0045, 0.003], green, 3, 6, Color(-1, 0, 0), false, false)
		b.sway0 = 0.27
		b.leaf(Vector3(0, h * 0.3, 0), Vector3(0.6, 1, 0.2).normalized(), Vector3.RIGHT, 0.12, 0.03, 0, green, green.lightened(0.1), 1)
		b.sway0 = 0.9   # (the head moves with the top of its stalk)
		b.sway = 0.0
		var face := Vector3(0.22, 1, 0.14).normalized()
		var fr: Array = FG._frame(face)
		var ring := func(n: int, len: float, wid: float, rise: float, base: Color, tip: Color, off := 0.0) -> void:
			for i in n:
				var a := TAU * i / n + off
				var d: Vector3 = fr[1] * cos(a) + fr[2] * sin(a)
				b.leaf(top + d * len * 0.04, (d + face * rise).normalized(), (face - d * rise).normalized(), len, wid, 2, base, tip, 1)
		var eye := func(r: float, col: Color) -> void:
			b.ball(top + face * r * 0.25, Vector3(r, r * 0.6, r), col, 5, 2, 6, col.lightened(0.15), Basis(fr[1], face, fr[2]), 0.45, 1.0)
		match f:
			"poppy":
				ring.call(5, 0.055, 0.06, 0.55, Color(0.55, 0.04, 0.03), Color(0.95, 0.13, 0.06))
				eye.call(0.014, Color(0.09, 0.05, 0.06))
			"corn":
				ring.call(8, 0.042, 0.022, 0.45, Color(0.16, 0.2, 0.7), Color(0.32, 0.46, 1.0))
				eye.call(0.012, Color(0.22, 0.12, 0.5))
			"daisy":
				ring.call(9, 0.043, 0.018, 0.12, Color(0.93, 0.92, 0.86), Color(1.0, 1.0, 0.98))
				eye.call(0.015, Color(0.98, 0.76, 0.1))
			"butter":
				ring.call(5, 0.032, 0.034, 0.6, Color(0.95, 0.68, 0.04), Color(1.0, 0.88, 0.12))
				eye.call(0.009, Color(0.85, 0.7, 0.15))
			"cosmos":
				ring.call(7, 0.052, 0.034, 0.2, Color(0.75, 0.2, 0.5), Color(1.0, 0.58, 0.8))
				eye.call(0.012, Color(0.98, 0.8, 0.2))
			"lupin":   # a spike of florets, violet paling to the tip
				for i in 14:
					var u := i / 13.0
					var a := i * 2.4
					var d := Vector3(cos(a), 0.55, sin(a)).normalized()
					var at := Vector3(0.025 * (0.65 + 0.5 * u), h * (0.68 + 0.4 * u), 0.012)
					b.leaf(at, d, Vector3.UP, lerpf(0.048, 0.018, u), lerpf(0.034, 0.014, u), 2, Color(0.4, 0.2, 0.75), Color(0.62, 0.42, 0.98).lerp(Color(0.85, 0.75, 1.0), u), 1)
			"parsley":   # an umbrella of small white heads
				for i in 7:
					var a := TAU * i / 6.0
					var r := 0.0 if i == 6 else 0.05
					var tip: Vector3 = top + Vector3(cos(a) * r, 0.02, sin(a) * r)
					b.leaf(tip - Vector3(0.02, 0, 0), Vector3.RIGHT, Vector3.UP, 0.042, 0.042, 2, Color(0.93, 0.94, 0.86), Color(1.0, 1.0, 0.97), 1)
					b.leaf(top - Vector3(0, 0.03, 0), (tip - top + Vector3(0, 0.03, 0)).normalized(), Vector3(-sin(a), 0, cos(a)), 0.07, 0.006, 0, green, green, 1)
		pass)


static func _multi(mesh: Mesh, xf: Array, cols: Array) -> MultiMesh:
	return Meadow._multi(mesh, xf, cols)
