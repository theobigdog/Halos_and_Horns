# Heaven's garden (Ted, Dec 6: "divine flora: heavenly: glowing lilies, golden-leaved plants, cloud-blossoms..."):
# the angels' answer to the hell garden, grown with flora.gd's kit. Whites, golds and soft light: petals that give
# their own light (kind 22), leaves beaten from gold (21), feathers (23), cloud (26), heaven's gold (33), pale bark (34).
# All are structures (plants.gd, never a disguise), like the hell garden's.
#   divine_lilies         glowing lilies: white trumpets, gold in their throats
#   divine_gilded_bush    a bush of gold leaves, hung with pearls
#   divine_cloud_blossom  a little silver tree in blossom, its blossom in puffs of cloud
#   divine_halo_flowers   white flowers, each with a halo floating over it
#   divine_feather_fern   a fern whose fronds are angel feathers
#   divine_starbells      arching stems of hanging bells, five-pointed like stars
extends RefCounted

const Flora = preload("res://scripts/flora.gd")
const FloraGarden = preload("res://scripts/flora_garden.gd")
const Peepers = preload("res://scripts/peepers.gd")

const GROWING := {
	"divine_lilies": {"label": "Glowing lilies (heavenly)", "radius": 0.32, "height": 0.82, "walk": true},
	"divine_gilded_bush": {"label": "Gilded bush (golden leaves)", "radius": 0.55, "height": 1.0},
	"divine_cloud_blossom": {"label": "Cloud-blossom tree", "radius": 1.05, "height": 2.6, "hit": [0.12, 2.0]},
	"divine_halo_flowers": {"label": "Halo flowers", "radius": 0.3, "height": 0.7, "walk": true},
	"divine_feather_fern": {"label": "Angel-feather fern", "radius": 0.5, "height": 0.7, "walk": true},
	"divine_starbells": {"label": "Starbells", "radius": 0.35, "height": 0.6, "walk": true},
}

const GOLD := Color(1.0, 0.8, 0.32)
const WHITE := Color(0.98, 0.97, 0.94)
const STEM := Color(0.42, 0.55, 0.3)
const SILVER := Color(0.82, 0.83, 0.82)


static func make(kind: String, root: Node3D, look := 0) -> bool:
	if not GROWING.has(kind):
		return false
	var me: GDScript = load("res://scripts/flora_divine.gd")
	var mi := MeshInstance3D.new()
	mi.name = "Plant"
	var tint: Array = FloraGarden.FlowerColors.pick(kind, look)   # (Dec 27)
	mi.mesh = Flora.cached(FloraGarden.FlowerColors.key(kind, look), func(b: Flora.Bag) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(kind)
		if tint.is_empty():
			me.call("_" + kind.trim_prefix("divine_"), b, rng)
		else:
			me.call("_" + kind.trim_prefix("divine_"), b, rng, tint[0]))
	mi.material_override = Flora.material()
	root.add_child(mi)
	# (Ted, Dec 20: "occasionally flapping angel wings or halos or something for holy bushes": peepers.gd)
	if kind == "divine_gilded_bush":
		Peepers.add(root, kind, Peepers.round_bush(3, 0.5, 1.0, 0.26, [Peepers.WINGS, Peepers.HALO, Peepers.WINGS], 0.75, 0.6, 0.95))
	elif kind == "divine_cloud_blossom":
		var spots := Peepers.round_bush(4, 0.85, 2.3, 0.3, [Peepers.HALO, Peepers.WINGS], 0.8, 0.8, 0.98)
		Peepers.add(root, kind, spots)
	return true


static func _frame(face: Vector3) -> Array:
	face = face.normalized()
	var u := face.cross(Vector3.FORWARD if absf(face.z) < 0.9 else Vector3.RIGHT).normalized()
	return [face, u, face.cross(u)]


# A ring of heaven's gold, radius r, round `at`, its plane facing `up`.
static func halo(b: Flora.Bag, at: Vector3, up: Vector3, r: float, thick: float, n := 20) -> void:
	var f: Array = _frame(up)
	var pts := []
	var radii := []
	for k in n + 1:
		var a := TAU * k / n
		pts.append(at + (f[1] * cos(a) + f[2] * sin(a)) * r)
		radii.append(thick)
	b.tube(pts, radii, GOLD, 5, 33, Color(-1, 0, 0), false, false)


# A lily: six petals in a trumpet, their tips rolling back, gold at the throat; long stamens with gold anthers.
static func lily(b: Flora.Bag, at: Vector3, face: Vector3, s: float, col := WHITE) -> void:
	var f: Array = _frame(face)
	face = f[0]
	for i in 6:
		var a := TAU * i / 6.0 + (0.0 if i % 2 == 0 else 0.0)
		var d: Vector3 = f[1] * cos(a) + f[2] * sin(a)
		var along := (face * 0.82 + d * 0.57).normalized()
		b.leaf(at + d * s * 0.04, along, (face * 0.57 - d * 0.82).normalized(), s * (1.0 - 0.08 * (i % 2)), s * 0.34, 22, GOLD.lerp(col, 0.25), col, 4, -1.2, 0.35, 2)
	for i in 6:   # stamens
		var a := TAU * (i + 0.5) / 6.0
		var d: Vector3 = f[1] * cos(a) + f[2] * sin(a)
		var tip := at + face * s * 0.78 + d * s * 0.2
		b.tube([at, at + face * s * 0.4 + d * s * 0.06, tip], [0.0012, 0.001, 0.0009], Color(0.92, 0.95, 0.8), 3, 6)
		b.ball(tip, Vector3(s * 0.025, s * 0.025, s * 0.06), GOLD, 4, 3, 33, Color(-1, 0, 0), Basis(f[1], d, face))
	b.tube([at, at + face * s * 0.85], [0.0016, 0.0013], Color(0.9, 0.95, 0.85), 3, 6)   # the style
	b.ball(at + face * s * 0.86, Vector3.ONE * s * 0.03, Color(0.85, 0.95, 0.75), 5, 3, 6)


static func _lilies(b: Flora.Bag, rng: RandomNumberGenerator, col := WHITE) -> void:
	for i in 22:   # long narrow leaves, arching
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		b.sway = 0.4
		b.glow = 0.0
		b.leaf(d * 0.04 * sqrt(i / 22.0), (Vector3.UP * rng.randf_range(0.8, 1.6) + d).normalized(), d, rng.randf_range(0.2, 0.32), rng.randf_range(0.03, 0.04), 0, STEM.darkened(0.1), STEM.lightened(0.15), 3, rng.randf_range(0.5, 1.1), 0.3)
	for s_i in 5:
		var a := s_i * 2.4 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var base := d * 0.06 * sqrt((s_i + 0.5) / 5.0)
		var h := rng.randf_range(0.52, 0.74)
		var top := base + d * rng.randf_range(0.04, 0.12) + Vector3(0, h, 0)
		b.sway = 0.4
		b.glow = 0.0
		b.tube([base, base.lerp(top, 0.5) + Vector3(0, 0.02, 0), top], [0.0055, 0.005, 0.0042], STEM, 5, 6)
		for k in 5:   # leaves up the stem
			var q := base.lerp(top, 0.2 + 0.14 * k)
			var ld := Vector3(cos(a + k * 2.1), 0, sin(a + k * 2.1))
			b.leaf(q, (ld + Vector3.UP * 0.8).normalized(), ld, 0.09, 0.02, 0, STEM, STEM.lightened(0.15), 1, 0.4)
		var n := 2 + (s_i % 2)
		for k in n:
			var fa := a + TAU * k / n + 0.5
			var fd := Vector3(cos(fa), 0, sin(fa))
			var stalk := top + fd * 0.05 + Vector3(0, 0.02 - 0.03 * k, 0)
			b.sway = 0.6
			b.glow = 0.0
			b.tube([top - Vector3(0, 0.03 * k, 0), stalk], [0.003, 0.0026], STEM, 4, 6)
			b.glow = rng.randf_range(0.7, 1.0)
			lily(b, stalk, (fd * 0.9 + Vector3.UP * 0.35).normalized(), rng.randf_range(0.085, 0.1), col)
		if s_i % 2 == 0:   # a bud still closed
			b.glow = 0.4
			b.ball(top + Vector3(0, 0.03, 0) + d * 0.02, Vector3(0.012, 0.05, 0.012), col.lerp(STEM, 0.3), 6, 4, 6, Color(-1, 0, 0), Basis(Vector3.FORWARD, 0.4))
	b.glow = 0.0


# A bush of golden leaves on pale wood, hung with little clusters of pearls.
static func _gilded_bush(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	var tips := []
	for c in 11:
		var a := c * 2.4 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var h := rng.randf_range(0.62, 0.92)
		var out := rng.randf_range(0.25, 0.42)
		var pts := []
		var radii := []
		for k in 7:
			var t := k / 6.0
			pts.append(d * (0.03 + out * sin(t * PI * 0.5)) + Vector3(rng.randf_range(-0.02, 0.02) * t, h * t, rng.randf_range(-0.02, 0.02) * t))
			radii.append(lerpf(0.016, 0.004, t))
		b.sway = 0.0
		b.glow = 0.0
		b.tube(pts, radii, SILVER.darkened(0.1), 5, 34, SILVER)
		for k in range(2, 7):
			var q: Vector3 = pts[k]
			var t := k / 6.0
			for m in 2:   # twigs off it
				var td := (d * rng.randf_range(0.2, 0.9) + Vector3(rng.randf_range(-1, 1), rng.randf_range(0.2, 0.9), rng.randf_range(-1, 1))).normalized()
				var te := q + td * rng.randf_range(0.1, 0.2)
				b.sway = 0.2 * t
				b.tube([q, te], [radii[k] * 0.5, 0.0018], SILVER, 3, 34)
				tips.append([te, td])
	b.glow = 0.3
	for tip: Array in tips:   # gold leaves crowding every twig, in pairs and at the end
		var te: Vector3 = tip[0]
		var td: Vector3 = tip[1]
		b.sway = 0.6
		for k in 5:
			var q := te - td * 0.03 * k
			var side := td.cross(Vector3.UP).normalized().rotated(td, k * 1.3)
			var g := GOLD.lerp(Color(1.0, 0.9, 0.55), rng.randf() * 0.6).darkened(rng.randf_range(0.0, 0.2))
			b.leaf(q, (side + td * 0.4).normalized(), (Vector3.UP + side.cross(td) * 0.3).normalized(), rng.randf_range(0.045, 0.06), 0.03, 21, g.darkened(0.15), g, 2, 0.3, 0.2)
			b.leaf(q, (-side + td * 0.4).normalized(), (Vector3.UP - side.cross(td) * 0.3).normalized(), rng.randf_range(0.045, 0.06), 0.03, 21, g.darkened(0.15), g, 2, 0.3, 0.2)
		if rng.randf() < 0.3:
			for k in 4:   # pearls
				b.glow = 0.25
				b.ball(te + Vector3(cos(k * 2.4), -0.6 - 0.4 * k, sin(k * 2.4)) * 0.012, Vector3.ONE * 0.008, Color(0.96, 0.94, 0.9), 6, 4, 28)
		b.glow = 0.3


# A little silver tree in blossom: its blossom hangs in puffs of cloud, glowing petals caught in them.
static func _cloud_blossom(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	var trunk := [Vector3(0, 0, 0), Vector3(0.02, 0.4, 0.01), Vector3(-0.03, 0.85, 0.03), Vector3(0.02, 1.25, 0.0)]
	b.sway = 0.0
	b.tube(trunk, [0.085, 0.068, 0.058, 0.05], SILVER.darkened(0.12), 10, 34, SILVER)
	for k in 5:   # roots flaring into the ground
		var a := TAU * k / 5.0 + 0.4
		b.tube([Vector3(cos(a) * 0.03, 0.12, sin(a) * 0.03), Vector3(cos(a) * 0.12, 0.03, sin(a) * 0.12), Vector3(cos(a) * 0.2, -0.01, sin(a) * 0.2)], [0.04, 0.026, 0.012], SILVER.darkened(0.15), 6, 34)
	var puffs := []
	for l in 6:   # limbs up and out, each forking once
		var a := TAU * l / 6.0 + rng.randf_range(-0.25, 0.25)
		var d := Vector3(cos(a), 0, sin(a))
		var from: Vector3 = trunk[3] + Vector3(0, -0.1 * (l % 2), 0)
		var mid := from + d * rng.randf_range(0.35, 0.5) + Vector3(0, rng.randf_range(0.35, 0.5), 0)
		var end := mid + d * rng.randf_range(0.25, 0.4) + Vector3(0, rng.randf_range(0.2, 0.4), 0)
		b.sway = 0.0
		b.tube([from, from.lerp(mid, 0.5) + Vector3(0, 0.06, 0), mid, end], [0.045, 0.034, 0.026, 0.012], SILVER.darkened(0.08), 7, 34, SILVER)
		var side := d.rotated(Vector3.UP, rng.randf_range(0.6, 1.1) * (1.0 if l % 2 == 0 else -1.0))
		var fork := mid + side * rng.randf_range(0.3, 0.45) + Vector3(0, rng.randf_range(0.1, 0.3), 0)
		b.tube([mid, mid.lerp(fork, 0.5) + Vector3(0, 0.04, 0), fork], [0.022, 0.016, 0.009], SILVER, 5, 34)
		puffs.append([end, rng.randf_range(0.26, 0.34)])
		puffs.append([fork, rng.randf_range(0.2, 0.27)])
	puffs.append([Vector3(0, 2.05, 0), 0.33])
	for p: Array in puffs:   # each puff: layers of soft cloud cards round a faint core, glowing petals caught in it
		var c: Vector3 = p[0]
		var r: float = p[1]
		b.sway = 0.35
		b.glow = 0.3   # (the core, mostly hidden: only keeps the gaps from showing the sky straight through)
		b.ball(c, Vector3(r * 0.36, r * 0.3, r * 0.36), Color(0.97, 0.95, 0.96), 8, 5, 26)
		for k in 110:
			# a spot in the puff, more of them toward its skin; the deeper, the warmer and the more it glows
			var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1), rng.randf_range(-1, 1)).normalized()
			var deep := pow(rng.randf(), 0.6)
			var at := c + Vector3(dir.x, dir.y * 0.78, dir.z) * r * lerpf(0.25, 0.92, deep)
			var sz := r * lerpf(0.62, 0.36, deep) * rng.randf_range(0.85, 1.15)
			var col := Color(1.0, 0.92, 0.9).lerp(Color(0.99, 0.98, 1.0), smoothstep(0.2, 0.85, deep))
			b.glow = lerpf(0.5, 0.08, deep)
			var face := (dir + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))).normalized()
			var side := face.cross(Vector3.UP if absf(face.y) < 0.9 else Vector3.RIGHT).normalized().rotated(face, rng.randf() * TAU)
			for m in 2:   # two crossed cards, so no spot goes thin edge-on
				var along := side.rotated(face, PI * 0.5 * m)
				var out := face if m == 0 else face.cross(along).normalized()
				var from := b.v.size()
				b.leaf(at - along * sz * 0.5, along, out, sz, sz, 35, col)
				for i in range(from, b.v.size()):   # lit as the puff's round surface, not as a flat card
					var o: Vector3 = b.v[i] - c
					b.n[i] = (Vector3(o.x, o.y / 0.78, o.z).normalized() + Vector3.UP * 0.25).normalized()
		b.glow = 0.9
		for k in 14:
			var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 1), rng.randf_range(-1, 1)).normalized()
			var at := c + dir * r * rng.randf_range(0.62, 0.78)
			var pc := Color(1.0, 0.86, 0.9).lerp(GOLD.lightened(0.3), rng.randf() * 0.6)
			var tang := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized().rotated(dir, rng.randf() * TAU)
			for m in 5:   # a five-petalled blossom lying on the cloud
				var pd := tang.rotated(dir, TAU * m / 5.0)
				b.leaf(at, (pd + dir * 0.25).normalized(), dir, 0.035, 0.03, 22, pc.darkened(0.1), pc, 1, -0.2)
	b.glow = 0.0


# Halo flowers: slender stems, each topped by a white flower that lights itself, a little gold ring floating over it.
static func _halo_flowers(b: Flora.Bag, rng: RandomNumberGenerator, col := WHITE) -> void:
	for i in 18:   # a rosette of soft leaves
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		b.sway = 0.3
		b.glow = 0.0
		b.leaf(d * 0.03, (d + Vector3.UP * rng.randf_range(0.3, 0.9)).normalized(), Vector3.UP, rng.randf_range(0.1, 0.15), 0.04, 0, STEM.darkened(0.05), STEM.lightened(0.2), 2, 0.6, 0.2)
	for i in 7:
		var a := i * 2.4 + 0.6
		var d := Vector3(cos(a), 0, sin(a))
		var r := 0.16 * sqrt((i + 0.4) / 7.0)
		var top := d * r + Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(0.4, 0.58), rng.randf_range(-0.02, 0.02))
		b.sway = 0.6
		b.glow = 0.0
		b.tube([d * 0.02, d * r * 0.6 + Vector3(0, top.y * 0.55, 0), top], [0.003, 0.0026, 0.0022], STEM, 4, 6)
		var face := (Vector3.UP + d * 0.35).normalized()
		var f: Array = _frame(face)
		b.glow = 0.9
		for ring in 2:
			for k in 12:
				var ka := TAU * (k + 0.5 * ring) / 12.0
				var kd: Vector3 = f[1] * cos(ka) + f[2] * sin(ka)
				b.leaf(top + kd * 0.006 - face * 0.002 * ring, (kd + face * (0.25 - 0.15 * ring)).normalized(), face, rng.randf_range(0.034, 0.042), 0.014, 22, Color(1.0, 0.95, 0.82) if col == WHITE else col.darkened(0.06), col, 1, 0.2)
		b.glow = 0.0
		b.ball(top + face * 0.002, Vector3(0.011, 0.007, 0.011), Color.WHITE, 7, 3, 7, Color(-1, 0, 0), Basis(f[1], face, f[2]), 0.4, 1.0)
		b.glow = 1.2
		b.sway = 0.8
		halo(b, top + face * 0.06, face, 0.026, 0.0022, 16)
	b.glow = 0.0


# A fern whose fronds are feathers: a white quill for each frond, feathers down both sides of it, gold at their tips.
static func _feather_fern(b: Flora.Bag, rng: RandomNumberGenerator) -> void:
	for fr in 11:
		var a := TAU * fr / 11.0 + rng.randf_range(-0.15, 0.15)
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var len := rng.randf_range(0.42, 0.58)
		var rise := rng.randf_range(0.42, 0.6)
		var pts := []
		var radii := []
		for k in 9:
			var t := k / 8.0
			pts.append(d * (0.02 + len * t) + Vector3.UP * (rise * sin(t * PI * 0.7) - 0.06 * t * t + 0.01))
			radii.append(lerpf(0.005, 0.0012, t))
		b.sway = 0.6
		b.glow = 0.15
		b.tube(pts, radii, Color(0.95, 0.93, 0.85), 4, 6, GOLD)
		for k in range(1, 15):
			var t := k / 15.0
			var x := t * 8.0
			var p: Vector3 = (pts[int(x)] as Vector3).lerp(pts[mini(int(x) + 1, 8)], x - int(x))
			var dir: Vector3 = ((pts[mini(int(x) + 1, 8)] as Vector3) - (pts[int(x)] as Vector3)).normalized()
			var ll := 0.14 * pow(sin(PI * (0.12 + 0.85 * t)), 0.7) * (1.0 - t * 0.3)
			for s: float in [-1.0, 1.0]:
				b.glow = 0.35
				b.leaf(p, (side * s + dir * 0.7 - Vector3.UP * 0.1).normalized(), (Vector3.UP + d * 0.2).normalized(), ll, ll * 0.32 + 0.01, 23, WHITE, WHITE.lerp(GOLD, 0.55), 2, 0.25)
		b.leaf(pts[8], ((pts[8] as Vector3) - (pts[7] as Vector3)).normalized(), Vector3.UP, 0.07, 0.025, 23, WHITE, GOLD, 1)
	for k in 3:   # young fronds still curled: a coil of quill with a tuft of down
		var a := k * 2.1 + 0.5
		var c := Vector3(cos(a) * 0.04, 0.22 + 0.04 * k, sin(a) * 0.04)
		var line := [Vector3(cos(a) * 0.02, 0, sin(a) * 0.02), c - Vector3(0, 0.06, 0)]
		var rad := [0.004, 0.0038]
		for m in 12:
			var th := PI - m * 0.6
			var r := 0.03 * (1.0 - m / 13.0)
			line.append(c + Vector3(cos(a) * cos(th) * r, sin(th) * r, sin(a) * cos(th) * r))
			rad.append(lerpf(0.0038, 0.002, m / 11.0))
		b.sway = 0.2
		b.glow = 0.2
		b.tube(line, rad, Color(0.95, 0.92, 0.82), 5, 6, GOLD)
	b.glow = 0.0


# Starbells: arching stems with bells hanging along them, each a five-pointed star folded into a bell, glowing.
static func _starbells(b: Flora.Bag, rng: RandomNumberGenerator, bell := Color(0.82, 0.9, 1.0)) -> void:
	for i in 16:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		b.sway = 0.3
		b.glow = 0.0
		b.leaf(d * 0.02, (d * 0.5 + Vector3.UP).normalized(), d, rng.randf_range(0.18, 0.28), 0.022, 1, STEM.darkened(0.1), STEM.lightened(0.15), 3, rng.randf_range(0.4, 1.0))
	for s_i in 6:
		var a := s_i * 2.4 + 0.2
		var d := Vector3(cos(a), 0, sin(a))
		var pts := []
		for k in 9:
			var t := k / 8.0
			pts.append(d * (0.02 + 0.3 * t) + Vector3(0, 0.55 * sin(t * PI * 0.62) - 0.08 * t * t, 0))
		b.sway = 0.6
		b.glow = 0.0
		b.tube(pts, [0.004, 0.0037, 0.0034, 0.003, 0.0027, 0.0024, 0.002, 0.0017, 0.0014], STEM, 4, 6)
		for k in range(3, 9):
			var q: Vector3 = pts[k]
			var hang := q + Vector3(0, -0.025, 0) + d.cross(Vector3.UP) * 0.008 * (1 if k % 2 == 0 else -1)
			b.sway = 0.7
			b.glow = 0.0
			b.tube([q, hang], [0.0012, 0.001], STEM, 3, 6)
			var s := lerpf(0.032, 0.02, (k - 3) / 5.0)
			b.glow = 1.0
			for m in 5:   # five pointed petals, joined in a bell, their points turned out
				var ma := TAU * m / 5.0 + k
				var md := Vector3(cos(ma), 0, sin(ma))
				b.leaf(hang, (Vector3.DOWN + md * 0.45).normalized(), md, s, s * 0.6, 22, bell.darkened(0.05), Color(0.95, 0.97, 1.0) if bell == Color(0.82, 0.9, 1.0) else bell.lightened(0.12), 2, -0.7, 0.3)
			b.ball(hang - Vector3(0, s * 0.85, 0), Vector3.ONE * 0.0025, GOLD, 4, 2, 33)
	b.glow = 0.0
