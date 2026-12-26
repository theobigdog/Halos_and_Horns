# Two more grass looks for a grass ground block (a map builder's notes, Dec 13: "Can we have a messier grass option?"
# and "Can we have a grass option that is more like a grassy meadow (including some wild flowers)?"):
#   grass_messy    an unkempt lawn: the short tufts in uneven patches, longer clumps where it has got away, flopped
#                  blades, a few seed heads, dandelions and clover
#   grass_meadow   long meadow grass to the knee, seed heads above it, and wildflowers through it: poppies,
#                  cornflowers, ox-eye daisies, buttercups and cow parsley (the Wildflowers plant's own flowers)
# The block itself is drawn as plain grass (ground_block.gd); these are its extras, built here with flora.gd's kit:
# extras(kind, size, rng, q) gives what ground_block's _build_extras adds ([MultiMesh, material, shadow] each, in the
# block's own space, its top at size.y). Everything is placed from the block's own seeded rng, so the same block is
# the same on every screen. Low (q 0) has none, like the plain grass. 12 m x 12 m stays well under the 40,000
# triangles a ground block may have (test_models).
extends RefCounted

const Flora = preload("res://scripts/flora.gd")
const NatureLook = preload("res://scripts/nature_look.gd")

const KINDS := {"grass_messy": "Grass, messy (unkempt)", "grass_meadow": "Grass, wild meadow"}
const GRASS := Color(0.3, 0.48, 0.16)
const FLOWERS := ["poppy", "corn", "daisy", "butter", "parsley"]

static var _cache := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func extras(kind: String, sz: Vector3, rng: RandomNumberGenerator, q: int) -> Array:
	var out := []
	if q < 1 or not KINDS.has(kind):
		return out
	var top := sz.y
	var area := sz.x * sz.z
	var hi := q >= 2
	var no_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# patches: a cheap lumpy field over the block (seeded), so the long grass grows in drifts, not evenly
	var px := rng.randf() * 100.0
	var pz := rng.randf() * 100.0
	var patch := func(x: float, z: float) -> float:
		return 0.5 + 0.25 * sin(x * 0.9 + px) * sin(z * 0.77 + pz) + 0.25 * sin(x * 0.37 - z * 0.53 + px * 0.5)
	var spot := func() -> Vector3:
		return Vector3(rng.randf_range(-0.5, 0.5) * (sz.x - 0.1), top, rng.randf_range(-0.5, 0.5) * (sz.z - 0.1))
	if kind == "grass_messy":
		# the lawn's own short tufts, thicker than the plain grass and all sizes, some leaning, some gone yellow
		var n := clampi(int(area * (16.0 if hi else 6.0)), 0, 800 if hi else 300)
		var xf := []
		var cols := []
		for i in n:
			var p: Vector3 = spot.call()
			var g: float = patch.call(p.x, p.z)
			var s := rng.randf_range(0.6, 1.0) * lerpf(0.8, 1.9, g)
			var lean := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.35))
			xf.append(Transform3D(lean * Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.7, 1.25), s)), p))
			var sh := rng.randf_range(0.78, 1.15)
			var dry := rng.randf() * rng.randf() * 0.6
			cols.append(Color(sh * lerpf(1.0, 1.7, dry), sh * lerpf(1.0, 1.25, dry), sh * lerpf(0.92, 0.7, dry)))
		out.append([_multi(NatureLook._tuft(), xf, cols), _tuft_mat(), no_shadow])
		# where it has got away: longer floppy clumps in the thick patches
		_clumps(out, "messy", spot, patch, rng, clampi(int(area * (4.0 if hi else 1.4)), 0, 520 if hi else 180), 1.8, 0.45, 1.3)
		# seed heads, dandelions (a flat rosette and a yellow head or a clock), clover
		_heads(out, spot, rng, clampi(int(area * (0.35 if hi else 0.12)), 0, 50), 0.28, 0.45)
		_weeds(out, spot, rng, clampi(int(area * (0.4 if hi else 0.15)), 0, 56))
	else:
		# a carpet of short tufts under it all, then the long grass in drifts, seed heads over it, wildflowers
		var n := clampi(int(area * (9.0 if hi else 3.0)), 0, 300 if hi else 120)
		var xf := []
		var cols := []
		for i in n:
			var p: Vector3 = spot.call()
			var s := rng.randf_range(0.8, 1.3)
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.4), s)), p))
			var sh := rng.randf_range(0.82, 1.12)
			cols.append(Color(sh * rng.randf_range(0.95, 1.1), sh, sh * rng.randf_range(0.82, 0.98)))
		out.append([_multi(NatureLook._tuft(), xf, cols), _tuft_mat(), no_shadow])
		_clumps(out, "meadow", spot, patch, rng, clampi(int(area * (7.0 if hi else 2.4)), 0, 880 if hi else 300), 2.7, 0.25, 1.4)
		_heads(out, spot, rng, clampi(int(area * (0.8 if hi else 0.3)), 0, 70), 0.55, 0.85)
		var per := clampi(int(area * (0.25 if hi else 0.1)), 0, 30)
		for f: String in FLOWERS:
			var fxf := []
			var fcols := []
			for i in per:
				var p: Vector3 = spot.call()
				# (wildflowers come in little colonies: half of them near the one before)
				if i > 0 and rng.randf() < 0.5:
					var last: Vector3 = (fxf[i - 1] as Transform3D).origin
					p = Vector3(clampf(last.x + rng.randf_range(-0.6, 0.6), -sz.x * 0.5 + 0.05, sz.x * 0.5 - 0.05), top, clampf(last.z + rng.randf_range(-0.6, 0.6), -sz.z * 0.5 + 0.05, sz.z * 0.5 - 0.05))
				var s := rng.randf_range(1.15, 1.55)
				fxf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.85, 1.2), s)), p))
				var v := rng.randf_range(0.9, 1.08)
				fcols.append(Color(v, v, v))
			if per > 0:
				out.append([_multi(_flower(f), fxf, fcols), Flora.material(), no_shadow])
	return out


# Long grass: the plain grass's own tufts drawn long (`len` times as tall, `spread` as wide) and leaning up to `flop`
# radians, in drifts where patch() is high. (Flora's thin blades read as dark stalks here: the tufts keep the lawn's
# own greens, so the long grass and the short match.)
static func _clumps(out: Array, _key: String, spot: Callable, patch: Callable, rng: RandomNumberGenerator, n: int, len: float, flop: float, spread: float) -> void:
	var xf := []
	var cols := []
	for i in n * 3:
		if xf.size() >= n:
			break
		var p: Vector3 = spot.call()
		var g: float = patch.call(p.x, p.z)
		if rng.randf() > g * g * 1.6:
			continue
		var s := rng.randf_range(0.7, 1.1) * lerpf(0.75, 1.15, g)
		var lean := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, flop))
		xf.append(Transform3D(lean * Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * spread, s * len * rng.randf_range(0.7, 1.15), s * spread)), p))
		var sh := rng.randf_range(0.82, 1.12)
		var dry := rng.randf() * rng.randf() * 0.55
		cols.append(Color(sh * lerpf(1.0, 1.8, dry), sh * lerpf(1.0, 1.25, dry), sh * lerpf(1.0, 0.7, dry)))
	if not xf.is_empty():
		out.append([_multi(NatureLook._tuft(), xf, cols), _tuft_mat(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF])


static func _heads(out: Array, spot: Callable, rng: RandomNumberGenerator, n: int, h0: float, h1: float) -> void:
	if n <= 0:
		return
	var xf := []
	var cols := []
	for i in n:
		var s := rng.randf_range(h0, h1)
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), spot.call()))
		var v := rng.randf_range(0.85, 1.1)
		cols.append(Color(v, v, v * 0.95))
	out.append([_multi(_seed_heads(), xf, cols), Flora.material(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF])


static func _weeds(out: Array, spot: Callable, rng: RandomNumberGenerator, n: int) -> void:
	if n <= 0:
		return
	for w in 2:   # dandelions, clover
		var xf := []
		var cols := []
		for i in n / 2:
			var s := rng.randf_range(1.1, 1.6)
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), spot.call()))
			var v := rng.randf_range(0.88, 1.08)
			cols.append(Color(v, v, v))
		out.append([_multi(_dandelion() if w == 0 else _clover(), xf, cols), Flora.material(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF])


static func _multi(mesh: Mesh, xf: Array, cols: Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i])
	return mm


static func _tuft_mat() -> ShaderMaterial:
	if not _cache.has("tuft_mat"):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(NatureLook.TUFT_SHADER)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("base_col", Color(0.36, 0.6, 0.2))   # (the plain grass block's own tufts)
		_cache["tuft_mat"] = m
	return _cache["tuft_mat"]



# Grass going to seed: thin stalks with a spike of seed at the top, ~1 m tall (scaled per instance).
static func _seed_heads() -> ArrayMesh:
	return Flora.cached("meadow_seed_heads", func(b: Flora.Bag) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7713
		for i in 4:
			var a := i * 2.4 + 0.3
			var d := Vector3(cos(a), 0, sin(a))
			var top := d * rng.randf_range(0.05, 0.12) + Vector3(0, rng.randf_range(0.8, 1.0), 0)
			b.sway = 1.4
			b.tube([d * 0.01, d * 0.02 + Vector3(0, top.y * 0.5, 0), top], [0.003, 0.0025, 0.0016], Color(0.62, 0.66, 0.4), 3, 6)
			b.leaf(top - Vector3(0, 0.1, 0), (Vector3.UP + d * 0.25).normalized(), d, 0.13, 0.022, 24, Color(0.6, 0.58, 0.36), Color(0.78, 0.72, 0.48), 1, 0.25))


# A dandelion: a flat rosette of toothed leaves, and a yellow head or a seed clock on a bare stalk.
static func _dandelion() -> ArrayMesh:
	return Flora.cached("meadow_dandelion", func(b: Flora.Bag) -> void:
		var leaf := Color(0.24, 0.46, 0.14)
		b.sway = 0.2
		for i in 7:
			var a := TAU * i / 7.0
			var d := Vector3(cos(a), 0, sin(a))
			b.leaf(d * 0.01 + Vector3(0, 0.004, 0), (d + Vector3.UP * 0.18).normalized(), Vector3.UP, 0.13, 0.035, 5, leaf.darkened(0.15), leaf.lightened(0.1), 2, -0.2)
		var top := Vector3(0.01, 0.17, 0.0)
		b.sway = 0.8
		b.tube([Vector3.ZERO, Vector3(0.0, 0.09, 0.005), top], [0.0028, 0.0024, 0.002], Color(0.4, 0.5, 0.25), 3, 6)
		# the head: a domed tuft of florets (one ball) inside a ring of short rays
		for k in 10:
			var a := TAU * k / 10.0
			b.leaf(top, Vector3(cos(a), 0.35, sin(a)).normalized(), Vector3.UP, 0.016, 0.007, 3, Color(0.98, 0.78, 0.06), Color(1.0, 0.88, 0.2), 1)
		b.ball(top + Vector3(0, 0.002, 0), Vector3(0.011, 0.007, 0.011), Color(1.0, 0.8, 0.08), 7, 3, 6, Color(1.0, 0.86, 0.2), Basis(), 0.4, 1.0))


# Clover: three round leaflets on each of a few stalks, low to the ground, and a pale ball of a flower.
static func _clover() -> ArrayMesh:
	return Flora.cached("meadow_clover", func(b: Flora.Bag) -> void:
		var leaf := Color(0.22, 0.44, 0.16)
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for i in 6:
			var a := i * 2.4
			var d := Vector3(cos(a), 0, sin(a))
			var at := d * rng.randf_range(0.02, 0.07) + Vector3(0, rng.randf_range(0.03, 0.06), 0)
			b.sway = 0.4
			b.tube([d * 0.01, at], [0.0015, 0.0012], leaf, 3, 6)
			for k in 3:
				var ka := a + TAU * k / 3.0
				var kd := Vector3(cos(ka), 0.12, sin(ka)).normalized()
				b.leaf(at, kd, Vector3.UP, 0.022, 0.024, 2, leaf.darkened(0.1), leaf.lightened(0.08), 1)
		b.sway = 0.6
		b.tube([Vector3.ZERO, Vector3(0, 0.08, 0.01)], [0.0016, 0.0014], leaf, 3, 6)
		b.ball(Vector3(0, 0.09, 0.012), Vector3(0.011, 0.012, 0.011), Color(0.96, 0.92, 0.95), 6, 3, 2, Color(0.9, 0.75, 0.85)))


# One wildflower on its stalk, ~0.5 m (cow parsley a bit taller): the Wildflowers plant's own heads (flora_garden.gd).
static func _flower(f: String) -> ArrayMesh:
	return Flora.cached("meadow_flower_" + f, func(b: Flora.Bag) -> void:
		var FG: GDScript = load("res://scripts/flora_garden.gd")
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(f)
		var h := rng.randf_range(0.42, 0.55) * (1.2 if f == "parsley" else 1.0)
		var top := Vector3(rng.randf_range(-0.03, 0.03), h, rng.randf_range(-0.03, 0.03))
		b.sway = 0.9
		b.tube([Vector3.ZERO, Vector3(0, h * 0.5, 0.01), top], [0.0035, 0.003, 0.0026], GRASS.darkened(0.1), 3, 6)
		b.leaf(Vector3(0, h * 0.25, 0), Vector3(0.6, 1, 0).normalized(), Vector3.RIGHT, 0.08, 0.02, 0, GRASS.darkened(0.15), GRASS, 2, 0.5)
		var face := Vector3(0.15, 1, 0.1).normalized()
		match f:
			"poppy":
				FG.cup(b, top, face, 0.042, Color(0.92, 0.12, 0.06), Color(0.15, 0.04, 0.04), 4, 0.45)
			"corn":   # a ring of ragged blue florets round a darker heart
				var fr: Array = FG._frame(face)
				for k in 9:
					var ka := TAU * k / 9.0
					var kd: Vector3 = fr[1] * cos(ka) + fr[2] * sin(ka)
					b.leaf(top, (kd + face * 0.35).normalized(), face, 0.03, 0.017, 3, Color(0.2, 0.32, 0.85), Color(0.35, 0.5, 1.0), 1, 0.2)
				b.ball(top, Vector3(0.009, 0.007, 0.009), Color(0.18, 0.12, 0.45), 6, 3, 6)
			"daisy":   # an ox-eye daisy: one ring of white rays, a gold eye (Flora.daisy is two rings: too many here)
				var fd: Array = FG._frame(face)
				for k in 13:
					var ka := TAU * k / 13.0
					var kd: Vector3 = fd[1] * cos(ka) + fd[2] * sin(ka)
					b.leaf(top + kd * 0.004, (kd + face * 0.12).normalized(), face, 0.03, 0.009, 2, Color(0.95, 0.94, 0.9), Color(0.99, 0.98, 0.96), 1, 0.25)
				b.ball(top, Vector3(0.009, 0.006, 0.009), Color.WHITE, 7, 2, 7, Color(-1, 0, 0), Basis(fd[1], face, (fd[1] as Vector3).cross(face)), 0.4, 1.0)
			"butter":
				FG.cup(b, top, face, 0.019, Color(1.0, 0.86, 0.1), Color(0.95, 0.72, 0.05), 5, 0.5, Color(0.9, 0.75, 0.2))
			"parsley":   # an umbrella of little white heads
				var fr: Array = FG._frame(Vector3.UP)
				for k in 8:
					var ka := TAU * k / 8.0
					var tip: Vector3 = top + (fr[1] * cos(ka) + fr[2] * sin(ka)) * 0.06 + Vector3(0, 0.012, 0)
					b.tube([top, tip], [0.0012, 0.0011], GRASS, 3, 6)
					b.leaf(tip, Vector3.UP, Vector3.BACK, 0.016, 0.022, 2, Color(0.95, 0.95, 0.9), Color.WHITE, 1)
					b.leaf(tip, Vector3.UP, Vector3.RIGHT, 0.016, 0.022, 2, Color(0.95, 0.95, 0.9), Color.WHITE, 1)
		pass)
