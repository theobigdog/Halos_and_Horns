# Contemporary and medieval wall sconces (Ted, Dec 20: "Please add contemporary and medieval wall sconces as well"),
# beside the heavenly and hellish pair: holy_lights.gd's KINDS list them, and it makes, lights and sizes them like its
# own (one small steady OmniLight, a soft fill on the fixture, always burning). This file only shapes them. Their back is
# flat at z = 0, for a wall; they stand out toward +z; the origin is the bottom middle.
#   sconce_modern_updown     a black cylinder on a slim plate, a lens glowing in each end, two brass bands
#   sconce_modern_globes     mid-century: a brass arm through a round rose, an opal globe at each end
#   sconce_modern_shade      a library lamp: a jointed brass swing arm, a linen shade, a pull chain
#   sconce_medieval_torch    a wooden torch leaning out of an iron bracket, its head in a cage, burning
#   sconce_medieval_candles  wrought iron scrolls, three candles on pricket pans (the middle one highest)
#   sconce_medieval_mirror   one candle on a tray in front of a hammered, scalloped tin reflector
# Flames are the shared flame (flame_fx.gd). Nothing blinks; every glow is under the glow threshold.
extends RefCounted

const FT = preload("res://scripts/fountains.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")

const KINDS := {
	"sconce_modern_updown": "Contemporary wall sconce (up-and-down light)",
	"sconce_modern_globes": "Contemporary wall sconce (two glass globes)",
	"sconce_modern_shade": "Contemporary wall sconce (swing arm, linen shade)",
	"sconce_medieval_torch": "Medieval wall sconce (torch in an iron cage)",
	"sconce_medieval_candles": "Medieval wall sconce (three candles, wrought iron)",
	"sconce_medieval_mirror": "Medieval wall sconce (candle and tin reflector)",
}
const BUCKETS := ["opal", "satin", "tin", "torchwood", "pitch", "linen", "flame_candle", "flame_fire"]   # (drawn by material() here)

const BLACK := Color(0.09, 0.09, 0.1)
const BRASS := Color(0.86, 0.66, 0.34)
const IRON := Color(0.19, 0.18, 0.18)
const TIN := Color(0.74, 0.73, 0.68)
const WAX := Color(0.9, 0.8, 0.56)
const WARM := Color(1.0, 0.86, 0.66)
const FIRE := Color(1.0, 0.62, 0.28)

static var _own := {}


static func material(bucket: String) -> Material:
	match bucket:
		"satin": return RM._paint(Color.WHITE, 0.42, 0.3)
		"tin": return RM._paint(Color.WHITE, 0.34, 0.55)
		"torchwood": return CP._vmat("wood", 0.9)
		"pitch": return CP._vmat("cloth", 0.8)
		"flame_candle": return FlameFX.material("candle")
		"flame_fire": return FlameFX.material("fire")
	if not _own.has(bucket):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(OPAL if bucket == "opal" else LINEN)
		_own[bucket] = m
	return _own[bucket]


# Fill Kit k; returns the light: [where, colour, energy, range, the fill's reach].
static func build(kind: String, k) -> Array:
	match kind:
		"sconce_modern_updown": return _updown(k)
		"sconce_modern_globes": return _globes(k)
		"sconce_modern_shade": return _shade(k)
		"sconce_medieval_torch": return _torch(k)
		"sconce_medieval_candles": return _candles(k)
	return _mirror(k)


# ---------------------------------------------------------------- contemporary

static func _updown(k) -> Array:
	var s: SurfaceTool = k.st("satin")
	k.cbox(s, Vector3(0, 0.19, 0.008), Vector3(0.085, 0.2, 0.016), 0.004, BLACK)
	for y: float in [0.13, 0.25]:
		k.bar(s, Vector3(0, y, 0.01), Vector3(0, y, 0.06), 0.011, BLACK, 14)
	var c := Vector3(0, 0, 0.1)
	k.lathe(s, [[0.0, 0.045, BLACK], [0.055, 0.045, null, true], [0.058, 0.048, null, true], [0.058, 0.332, null, true], [0.055, 0.335, null, true], [0.0, 0.335]], 36, c)
	for y: float in [0.062, 0.306]:
		k.lathe(k.st("gold"), [[0.054, y, BRASS], [0.0605, y, null, true], [0.0605, y + 0.012, null, true], [0.054, y + 0.012]], 36, c)
	# opal glass standing out of each end, a thin black disc over it: the light spills up and down from under them
	k.lathe(k.st("opal"), [[0.0, 0.012, Color.WHITE], [0.047, 0.012, null, true], [0.047, 0.05, null, true], [0.0, 0.05]], 32, c)
	k.lathe(k.st("opal"), [[0.0, 0.33, Color.WHITE], [0.047, 0.33, null, true], [0.047, 0.368, null, true], [0.0, 0.368]], 32, c)
	for y: float in [0.004, 0.367]:
		k.lathe(s, [[0.0, y, BLACK], [0.055, y, null, true], [0.058, y + 0.003], [0.058, y + 0.006], [0.055, y + 0.009, null, true], [0.0, y + 0.009]], 36, c)
	k.box_shape(Vector3(0, 0.19, 0.08), Vector3(0.12, 0.38, 0.16))
	return [Vector3(0, 0.19, 0.2), WARM, 0.75, 4.5, 0.6]


static func _globes(k) -> Array:
	var g: SurfaceTool = k.st("gold")
	var turn := Basis(Vector3.RIGHT, PI * 0.5)
	var hub := Vector3(0, 0.19, 0)
	k.lathe(g, [[0.0, 0.0, BRASS], [0.066, 0.0, null, true], [0.066, 0.008], [0.058, 0.014, null, true], [0.03, 0.02], [0.018, 0.034], [0.0165, 0.085], [0.024, 0.092], [0.027, 0.102], [0.02, 0.113], [0.0, 0.118]], 36, hub, Callable(), turn)
	# a slim rod standing through the hub, a ball at each end
	k.bar(g, hub + Vector3(0, -0.13, 0.1), hub + Vector3(0, 0.15, 0.1), 0.006, BRASS, 12)
	for y: float in [-0.14, 0.16]:
		k.blob(g, hub + Vector3(0, y, 0.1), Vector3(0.014, 0.014, 0.014), BRASS, 7, 12)
	# the arm: one bow of tube, up at both ends into the cups
	var pts := []
	for i in 21:
		var t := -1.0 + 0.1 * i
		pts.append(hub + Vector3(0.145 * signf(t) * pow(absf(t), 0.92), 0.06 * pow(absf(t), 3.2), 0.1))
	k.tube(g, pts, 0.0075, BRASS, 12)
	for sx: float in [-1.0, 1.0]:
		var c := hub + Vector3(sx * 0.145, 0.055, 0.1)
		k.lathe(g, [[0.0, 0.0, BRASS], [0.012, 0.0, null, true], [0.014, 0.012], [0.032, 0.022], [0.036, 0.034, null, true], [0.031, 0.036], [0.0, 0.034]], 24, c)
		k.lathe(k.st("opal"), _ball(0.03, 0.094, 0.068), 28, c)
	k.box_shape(hub + Vector3(0, 0.07, 0.085), Vector3(0.42, 0.24, 0.17))
	return [hub + Vector3(0, 0.14, 0.16), WARM, 0.75, 4.5, 0.6]


# A globe's profile: its middle at y, r round, cut off flat at y0.
static func _ball(y0: float, y: float, r: float) -> Array:
	var out := [[0.0, y0, Color.WHITE]]
	var a0 := asin(clampf((y0 - y) / r, -1.0, 1.0))
	for i in 15:
		var a := lerpf(a0, PI * 0.5, i / 14.0)
		out.append([maxf(cos(a) * r, 0.0) if i < 14 else 0.0, y + sin(a) * r])
	return out


static func _shade(k) -> Array:
	var g: SurfaceTool = k.st("gold")
	k.cbox(g, Vector3(0, 0.15, 0.008), Vector3(0.1, 0.19, 0.016), 0.005, BRASS)
	for y: float in [0.075, 0.225]:
		k.blob(g, Vector3(0, y, 0.017), Vector3(0.007, 0.007, 0.004), BRASS, 4, 10)
	# the swing arm: two bars and three knuckles, folded half out
	var y := 0.15
	var a := Vector3(0, y, 0.045)
	var b := Vector3(0.12, y, 0.13)
	var c := Vector3(0, y, 0.225)
	k.cbox(g, Vector3(0, y, 0.03), Vector3(0.024, 0.05, 0.04), 0.004, BRASS)
	for e: Array in [[a, b, 0.011], [b, c, -0.011]]:
		var p: Vector3 = e[0] + Vector3(0, e[2], 0)
		var q: Vector3 = e[1] + Vector3(0, e[2], 0)
		k.bar(g, p, q, 0.0065, BRASS, 12)
	for p: Vector3 in [a, b, c]:
		k.lathe(g, [[0.0, -0.03, BRASS], [0.008, -0.029], [0.0135, -0.024, null, true], [0.0135, 0.024, null, true], [0.008, 0.029], [0.0, 0.03]], 18, p)
	# the socket, its stem and the shade's three-armed ring
	k.lathe(g, [[0.0, 0.02, BRASS], [0.007, 0.02, null, true], [0.007, 0.06], [0.017, 0.07, null, true], [0.018, 0.115, null, true], [0.0, 0.116]], 18, c)
	k.blob(k.st("opal"), c + Vector3(0, 0.15, 0), Vector3(0.027, 0.036, 0.027), Color.WHITE, 8, 14)
	k.lathe(k.st("linen"), [[0.112, 0.055, Color(0.93, 0.86, 0.72)], [0.078, 0.24, null, true], [0.0745, 0.24, null, true], [0.1085, 0.055, null, true], [0.112, 0.055]], 40, c)
	for e: Array in [[0.112, 0.0565], [0.078, 0.2385]]:   # (a brass band at the shade's foot and head)
		k.torus(g, c + Vector3(0, e[1], 0), Vector3.UP, float(e[0]) - 0.0015, 0.0032, BRASS, 40, 6)
	for i in 3:
		var an := TAU * i / 3.0 + 0.5
		var d := Vector3(cos(an), 0, sin(an))
		k.bar(g, c + Vector3(0, 0.108, 0) + d * 0.012, c + Vector3(0, 0.12, 0) + d * 0.098, 0.0022, BRASS, 6)
	# the pull chain: beads down to a little bob
	for i in 7:
		k.blob(g, c + Vector3(0.022, 0.045 - i * 0.0125, 0.0), Vector3(0.0034, 0.0052, 0.0034), BRASS, 4, 7)
	k.lathe(g, [[0.0, -0.062, BRASS], [0.006, -0.058], [0.0065, -0.05], [0.0, -0.034]], 10, c + Vector3(0.022, 0, 0))
	k.bar(g, c + Vector3(0.008, 0.05, 0), c + Vector3(0.023, 0.05, 0), 0.003, BRASS, 8)
	k.box_shape(Vector3(0, 0.15, 0.03), Vector3(0.1, 0.19, 0.06))
	k.cyl_shape(c + Vector3(0, 0.13, 0), 0.11, 0.26)
	return [c + Vector3(0, 0.15, 0), WARM, 0.75, 4.5, 0.7]


# ---------------------------------------------------------------- medieval

# A flat iron plate from an outline (x, y), standing on the wall.
static func _plate(k, s: SurfaceTool, pts: Array, t: float, col: Color) -> void:
	var poly := PackedVector2Array(pts)
	var idx := Geometry2D.triangulate_polygon(poly)
	k.grp(s)
	for i in range(0, idx.size(), 3):
		var v := []
		for e in 3:
			v.append(Vector3(poly[idx[i + e]].x, poly[idx[i + e]].y, t))
		k.tri(s, v[0], v[1], v[2], col, Vector3.BACK)
	k.grp(s)
	for i in range(0, idx.size(), 3):
		var v := []
		for e in 3:
			v.append(Vector3(poly[idx[i + e]].x, poly[idx[i + e]].y, 0))
		k.tri(s, v[0], v[1], v[2], col, Vector3.FORWARD)
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		k.grp(s)
		k.quad(s, Vector3(p.x, p.y, 0), Vector3(q.x, q.y, 0), Vector3(q.x, q.y, t), Vector3(p.x, p.y, t), col, Vector3(q.y - p.y, p.x - q.x, 0) * signf(area))


# A scroll of forged bar: from `at` running along `dir`, curling up `turns` times toward `side`, thinner as it curls.
static func _scroll(k, s: SurfaceTool, at: Vector3, dir: Vector3, side: Vector3, r: float, turns: float, bar: float) -> void:
	var c := at + side * r
	var pts := []
	var radii := []
	var n := int(turns * 14.0)
	for i in n + 1:
		var u := float(i) / n
		var a := u * turns * TAU
		var rr := r * (1.0 - 0.72 * u)
		pts.append(c + (-side * cos(a) + dir * sin(a)) * rr)
		radii.append(bar * (1.0 - 0.45 * u))
	FT._taper(k, s, pts, radii, IRON, 8)
	k.blob(s, pts[-1], Vector3.ONE * bar * 0.95, IRON, 5, 8)


static func _torch(k) -> Array:
	var i: SurfaceTool = k.st("iron")
	_plate(k, i, [Vector2(-0.045, 0.1), Vector2(0.0, 0.03), Vector2(0.045, 0.1), Vector2(0.045, 0.36), Vector2(0.07, 0.4), Vector2(0.035, 0.43), Vector2(0.0, 0.48), Vector2(-0.035, 0.43), Vector2(-0.07, 0.4), Vector2(-0.045, 0.36)], 0.012, IRON)
	for y: float in [0.1, 0.39]:
		k.blob(i, Vector3(0, y, 0.013), Vector3(0.013, 0.013, 0.009), IRON, 4, 10)
	# the torch: a rough pole leaning out
	var foot := Vector3(0, 0.0, 0.075)
	var lean := Vector3(0, 1, 0.24).normalized()
	var at := func(d: float) -> Vector3: return foot + lean * d
	FT._taper(k, k.st("torchwood"), [at.call(0.0), at.call(0.012), at.call(0.2), at.call(0.42)], [0.019, 0.023, 0.0245, 0.03], Color(0.4, 0.26, 0.15), 12)
	# two iron collars on arms, the lower one with a cup under the foot
	for e: Array in [[0.12, 0.031], [0.31, 0.034]]:
		var c: Vector3 = at.call(e[0])
		k.torus(i, c, lean, e[1], 0.0075, IRON, 24, 7)
		k.bar(i, Vector3(0, c.y, 0.006), c - Vector3(0, 0, float(e[1]) - 0.002), 0.0095, IRON, 10)
	# the head: cloth wound round and soaked, inside a cage of five bowed bars between two rings
	var hb := Basis(lean.cross(Vector3.BACK).normalized(), lean, Vector3.ZERO)
	hb.z = hb.x.cross(hb.y)
	var head: Vector3 = at.call(0.4)
	var wrap: SurfaceTool = k.st("pitch")
	k.lathe(wrap, [[0.0, 0.0, Color(0.13, 0.09, 0.07)], [0.034, 0.0], [0.044, 0.012], [0.041, 0.024], [0.049, 0.036], [0.045, 0.05], [0.05, 0.062], [0.045, 0.076], [0.046, 0.088], [0.034, 0.102], [0.0, 0.108]], 18, head, Callable(), hb)
	k.torus(i, head + lean * -0.004, lean, 0.036, 0.0065, IRON, 24, 6)
	k.torus(i, head + lean * 0.105, lean, 0.066, 0.0065, IRON, 28, 6)
	for j in 6:
		var a := TAU * j / 6.0
		var d := hb.x * cos(a) + hb.z * sin(a)
		FT._taper(k, i, [head + d * 0.036 - lean * 0.004, head + d * 0.058 + lean * 0.03, head + d * 0.066 + lean * 0.105, head + d * 0.074 + lean * 0.135, head + d * 0.09 + lean * 0.155], [0.006, 0.006, 0.006, 0.005, 0.0], IRON, 7)
	FlameFX.bed(k.st("flame_fire"), head + lean * 0.085, 0.045, 0.045, 0.25, 0.31, {"embers": 0.5})
	k.box_shape(Vector3(0, 0.25, 0.01), Vector3(0.12, 0.44, 0.02))
	k.box_shape(at.call(0.25), Vector3(0.07, 0.56, 0.07), hb)
	return [head + lean * 0.24 + Vector3(0, 0, 0.03), FIRE, 0.95, 5.0, 0.7]


# A pan for a candle: a wide shallow dish on a stem, a candle standing in it, its flame. `foot`: the pan's underside.
static func _pan(k, foot: Vector3, r: float, ch: float, cr: float, phase: float) -> void:
	var i: SurfaceTool = k.st("iron")
	k.lathe(i, [[0.0, 0.0, IRON], [0.012, 0.0], [0.014, 0.008], [r * 0.7, 0.012], [r, 0.022], [r * 1.05, 0.028, null, true], [r * 0.97, 0.0295], [r * 0.66, 0.02], [cr * 1.5, 0.0185, null, true], [cr * 1.45, 0.034, null, true], [0.0, 0.034]], 24, foot)
	var s: SurfaceTool = k.st("wax_white")
	var y := foot.y + 0.033
	var at := Vector3(foot.x, y, foot.z)
	k.lathe(s, [[0.0, 0.0, WAX], [cr, 0.0, null, true], [cr, ch - cr * 0.5], [cr * 0.86, ch - cr * 0.08], [cr * 0.6, ch, null, true], [cr * 0.3, ch - cr * 0.22], [0.0, ch - cr * 0.28]], 16, at)
	k.bar(k.st("pitch"), at + Vector3(0, ch - cr * 0.4, 0), at + Vector3(0, ch + cr * 0.45, 0), 0.0016, Color(0.1, 0.08, 0.07), 6)
	FlameFX.add(k.st("flame_candle"), at + Vector3(0, ch, 0), cr * 3.6, cr * 0.78, {"seed": phase})


static func _candles(k) -> Array:
	var i: SurfaceTool = k.st("iron")
	# the back: a spear-headed bar on the wall, a rivet high and low, two scrolls each side
	_plate(k, i, [Vector2(-0.016, 0.03), Vector2(0.0, 0.0), Vector2(0.016, 0.03), Vector2(0.016, 0.38), Vector2(0.034, 0.41), Vector2(0.0, 0.47), Vector2(-0.034, 0.41), Vector2(-0.016, 0.38)], 0.011, IRON)
	for y: float in [0.06, 0.35]:
		k.blob(i, Vector3(0, y, 0.012), Vector3(0.009, 0.009, 0.007), IRON, 4, 9)
	for sx: float in [-1.0, 1.0]:
		var X := Vector3(sx, 0, 0)
		_scroll(k, i, Vector3(sx * 0.012, 0.3, 0.016), Vector3.UP, X, 0.036, 1.35, 0.0075)
		_scroll(k, i, Vector3(sx * 0.012, 0.13, 0.016), Vector3.DOWN, X, 0.03, 1.3, 0.007)
		# the side arm: out, down and up to its pan, a scroll filling the bend
		var pts := []
		for q in 13:
			var t := q / 12.0
			pts.append(Vector3(sx * (0.012 + 0.153 * sin(t * PI * 0.5)), 0.2 - 0.055 * sin(t * PI) + 0.03 * t, 0.018 + 0.085 * t))
		k.tube(i, pts, 0.0078, IRON, 9)
		_pan(k, Vector3(sx * 0.165, 0.228, 0.103), 0.04, 0.1, 0.0155, 0.2 + sx * 0.13)
	# the middle arm, out and up, its pan higher
	var mid := []
	for q in 13:
		var t := q / 12.0
		mid.append(Vector3(0, 0.17 - 0.05 * sin(t * PI) + 0.09 * t * t, 0.01 + 0.135 * t))
	k.tube(i, mid, 0.0085, IRON, 9)
	k.bar(i, Vector3(0, 0.255, 0.145), Vector3(0, 0.283, 0.145), 0.0085, IRON, 9)
	_scroll(k, i, Vector3(0, 0.155, 0.02), Vector3.DOWN, Vector3.BACK, 0.034, 1.3, 0.007)
	_pan(k, Vector3(0, 0.28, 0.145), 0.044, 0.12, 0.0165, 0.61)
	k.box_shape(Vector3(0, 0.235, 0.015), Vector3(0.07, 0.47, 0.03))
	k.box_shape(Vector3(0, 0.27, 0.1), Vector3(0.42, 0.24, 0.17))
	return [Vector3(0, 0.42, 0.17), Color(1.0, 0.8, 0.52), 0.85, 4.5, 0.65]


static func _mirror(k) -> Array:
	var t: SurfaceTool = k.st("tin")
	var i: SurfaceTool = k.st("iron")
	var c := Vector3(0, 0.27, 0.002)
	var turn := Basis(Vector3.RIGHT, PI * 0.5)
	# a dish hammered into sixteen flutes, its rim scalloped and rolled
	var flute := func(a: float) -> float: return cos(a * 16.0)
	k.lathe(t, [[0.0, 0.0, TIN], [0.15, 0.0, null, true, 0.0], [0.168, 0.016, null, false, 0.03], [0.171, 0.021, null, true, 0.035], [0.163, 0.024, null, true, 0.035], [0.14, 0.014, null, false, 0.02], [0.095, 0.0085, null, false, 0.008], [0.07, 0.0075, null, true, 0.0],
			[0.066, 0.012], [0.06, 0.0125], [0.056, 0.008, null, true], [0.0, 0.0065]], 96, c, flute, turn)
	for j in 16:   # a raised dot in every flute
		var a := TAU * (j + 0.5) / 16.0
		k.blob(t, c + Vector3(cos(a) * 0.118, sin(a) * 0.118, 0.0095), Vector3(0.0075, 0.0075, 0.005), TIN, 4, 9)
	# an iron strap down its back to a tray, a ring to hang it by
	k.cbox(i, Vector3(0, 0.06, 0.009), Vector3(0.036, 0.115, 0.014), 0.003, IRON)
	k.torus(i, Vector3(0, 0.455, 0.008), Vector3.BACK, 0.019, 0.004, IRON, 22, 7)
	k.lathe(t, [[0.0, 0.0, TIN], [0.066, 0.0, null, true], [0.072, 0.004], [0.075, 0.022, null, true], [0.0775, 0.024], [0.0775, 0.0265], [0.073, 0.0265, null, true], [0.069, 0.007, null, true], [0.0, 0.006]], 36, Vector3(0, 0.055, 0.084))
	FT._taper(k, i, [Vector3(0, 0.02, 0.012), Vector3(0, 0.012, 0.045), Vector3(0, 0.03, 0.08), Vector3(0, 0.056, 0.09)], [0.009, 0.008, 0.0075, 0.007], IRON, 9)
	# a finger loop at the tray's side, and the candle in its socket
	var loop := []
	for j in 15:
		var a := lerpf(-2.2, 2.2, j / 14.0)
		loop.append(Vector3(0.095 + cos(a) * 0.023, 0.069 + sin(a) * 0.012, 0.084))
	k.tube(t, loop, 0.0036, TIN, 8)
	k.lathe(t, [[0.0, 0.005, TIN], [0.03, 0.005], [0.024, 0.01], [0.0235, 0.036, null, true], [0.0265, 0.038], [0.0265, 0.0405, null, true], [0.0, 0.0405]], 22, Vector3(0, 0.055, 0.084))
	var at := Vector3(0, 0.095, 0.084)
	var ch := 0.125
	var cr := 0.0195
	k.lathe(k.st("wax_white"), [[0.0, 0.0, WAX], [cr, 0.0, null, true], [cr, ch - cr * 0.5], [cr * 0.86, ch - cr * 0.08], [cr * 0.6, ch, null, true], [cr * 0.3, ch - cr * 0.22], [0.0, ch - cr * 0.28]], 18, at)
	k.bar(k.st("pitch"), at + Vector3(0, ch - cr * 0.4, 0), at + Vector3(0, ch + cr * 0.45, 0), 0.0017, Color(0.1, 0.08, 0.07), 6)
	FlameFX.add(k.st("flame_candle"), at + Vector3(0, ch, 0), 0.07, 0.0155, {"seed": 0.43})
	k.box_shape(Vector3(0, 0.23, 0.014), Vector3(0.33, 0.46, 0.028))
	k.box_shape(Vector3(0, 0.13, 0.084), Vector3(0.15, 0.2, 0.15))
	return [Vector3(0, 0.29, 0.16), Color(1.0, 0.82, 0.55), 0.8, 4.5, 0.5]


# Opal glass with a bulb behind it: warm white, a little deeper at its rim (0.9 linear at most: under the glow
# threshold), steady.
const OPAL := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(vec3(0.72, 0.52, 0.34), vec3(0.9, 0.8, 0.64), smoothstep(0.0, 0.75, f));
}
"""

# A linen shade lit from inside: a fine weave, brightest at the bulb's height, warmer toward its ends; under the glow
# threshold (0.7 at most), steady.
const LINEN := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
}
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	float round_ = UV.x * 260.0;
	float up = lp.y * 700.0;
	float w = max(fwidth(round_), fwidth(up));
	float weave = (0.5 + 0.5 * sin(round_ * 6.2832)) * (0.5 + 0.5 * sin(up * 1.0));
	weave = mix(weave, 0.35, clamp(w * 1.4, 0.0, 1.0));
	float h = (lp.y - 0.3) / 0.1;
	float lit = exp(-h * h * 0.75);
	ALBEDO = base * (0.75 + 0.3 * weave);
	EMISSION = base * mix(vec3(1.0, 0.62, 0.32), vec3(1.0, 0.86, 0.62), lit) * (0.22 + 0.42 * lit) * (0.85 + 0.25 * weave);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
"""
