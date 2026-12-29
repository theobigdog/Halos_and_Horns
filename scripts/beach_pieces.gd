# Beach structures: parasol, jetty and its head, rowing boat, lifeguard tower, resort sign, surfboard rack (Dec 23 2026: the map The Last Resort, a
# resort heaven and hell run together: a halo here, a horn there). Drawn with beach_pieces_kit.gd in the two materials of beach_pieces_shaders.gd;
# the boat, tower, sign and rack are in beach_pieces_big.gd. One mesh a kind and look, made once.
# Where one stands: parasol: its canopy (2.06 at the rim to 2.55), jetties: the deck at 1.0 (0.76 clear below; the head's steps 0.25 apart), boat:
# its floor at 0.16, thwarts 0.43, foredeck; tower: steps 0.3 apart up to the platform at 1.5; its roof.
# Fronts: +z. Jetty lengths join end to end along z; the head joins them with its -z side, its steps go down on +x. The boat's bow is +z.
extends RefCounted

const Kit = preload("res://scripts/beach_pieces_kit.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")
const Big = preload("res://scripts/beach_pieces_big.gd")
const Fold = preload("res://scripts/umbrella_fold.gd")
const ParasolFold = preload("res://scripts/parasol_fold.gd")   # (E)

const KINDS := {"beach_parasol": "Beach parasol (big, striped)", "beach_jetty": "Wooden jetty (one length)", "beach_jetty_end": "Wooden jetty (its head, with a ladder)", "rowing_boat": "Rowing boat", "lifeguard_tower": "Lifeguard tower (climb up)", "resort_sign": "Resort sign (The Last Resort)", "surf_rack": "Surfboard rack"}
const SIZES := {"beach_parasol": Vector3(2.8, 2.7, 2.8), "beach_jetty": Vector3(2.4, 1.2, 4.0), "beach_jetty_end": Vector3(4.6, 2.0, 4.0), "rowing_boat": Vector3(1.5, 0.75, 3.6), "lifeguard_tower": Vector3(2.4, 4.2, 3.2), "resort_sign": Vector3(4.4, 3.4, 0.7), "surf_rack": Vector3(2.4, 2.3, 0.9)}   # x, y, z in metres; origin = bottom middle, front +z
const LOOKS := {"beach_parasol": ["Red-orange and white", "Turquoise and white", "Yellow and white", "Hellish: ember and soot"], "beach_jetty": ["Sun-bleached", "Tarred"], "beach_jetty_end": ["Sun-bleached", "Tarred"], "rowing_boat": ["White, red stripe", "Turquoise", "Varnished", "Hellish: charred"], "lifeguard_tower": ["Red and white", "Turquoise"], "resort_sign": ["Heaven side", "Hell side"], "surf_rack": ["Three boards", "Two boards (one missing)"]}

const RED := Color(0.91, 0.29, 0.13)
const WHITE := Color(0.95, 0.93, 0.87)
const TEAL := Color(0.10, 0.63, 0.64)
const YELLOW := Color(0.98, 0.76, 0.25)
const SOOT := Color(0.13, 0.11, 0.12)
const EMBER := Color(0.83, 0.23, 0.06)
const BLEACHED := Color(0.74, 0.65, 0.52)
const TARRED := Color(0.34, 0.27, 0.21)
const TEAK := Color(0.66, 0.44, 0.25)
const HEMP := Color(0.82, 0.70, 0.48)
const BRASS := Color(0.87, 0.66, 0.31)
const GOLD := Color(1.0, 0.80, 0.34)
const IRON := Color(0.27, 0.25, 0.25)
const HORN := Color(0.78, 0.13, 0.08)

static var _built := {}
static var _guard := Mutex.new()


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(_kind: String) -> Array:
	return ["Decorations", "Playground"]


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return [S.material(false), S.material(true)]


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, LOOKS[kind].size() - 1)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	var d := _data(kind, look)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = d[0]
	mi.set_meta("no_grime", true)   # (it is weathered by its own shader)
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	var canopy: StaticBody3D = null
	if d.size() > 2:   # (it folds: its canopy is a body of its own)
		canopy = StaticBody3D.new()
		canopy.collision_layer = 1
		ParasolFold.hang(root, mi, [d[0]] + d[2], canopy, LOW - 0.055, 2.55, RIM * cos(PI / 8.0), PI / 8.0)
	for i in d[1].size():
		var cs := CollisionShape3D.new()
		cs.shape = d[1][i][0]
		cs.transform = d[1][i][1]
		(canopy if canopy != null and i < CANOPY else body).add_child(cs)
	return root


static func _data(kind: String, look: int) -> Array:   # [mesh, solids, a parasol's: [furled, on its way there]]
	var key := "%s:%d" % [kind, look]
	_guard.lock()
	if not _built.has(key):
		var k := Kit.new()
		match kind:
			"beach_parasol": _parasol(k, look)
			"beach_jetty": _jetty(k, look)
			"beach_jetty_end": _jetty_end(k, look)
			_: Big.draw(k, kind, look)
		_built[key] = [k.mesh(), k.shapes] + ([_stages(k, look)] if kind == "beach_parasol" else [])
	var out: Array = _built[key]
	_guard.unlock()
	return out


# ---------------------------------------------------------------- the parasol

const RIM := 1.378      # from the pole to a rib's tip
const LOW := 2.06       # how high the tips are
const PEAK := 2.50
const CANOPY := 33      # its first so many solids are what one stands on
const STRAP := 0.100    # how thick it is where it is tied up...
const TIED := 0.62      # ...and how far down its canvas that is (one of the rows it is drawn in)


# How it folds (umbrella_fold.gd): drawn again at each stage; which corners make a face stays as it is when it is open.
static func _stages(k: Kit, look: int) -> Array:
	var drawn := Fold.stages_of("parasol of hell" if look == 3 else "parasol", func(i: int) -> Array:   # (its valance is flames, and it has horns)
		var at := Kit.new()
		_parasol(at, look, 1.0 - float(i) / Fold.KEYS)
		return [[at.solid.v, at.solid.n], [at.cloth.v, at.cloth.n]])
	var steps := [drawn.map(func(e: Array) -> Array: return e[0]), drawn.map(func(e: Array) -> Array: return e[1])]
	var tie := Kit.new()
	var y := _spoke(0.0).at(TIED).y
	var two: Color = [RED, TEAL, YELLOW, EMBER][look]
	tie.lathe(Vector3(0, y, 0), [[STRAP - 0.004, -0.019], [STRAP + 0.003, -0.017], [STRAP + 0.005, 0.0], [STRAP + 0.003, 0.017], [STRAP - 0.004, 0.019]], 24, two.darkened(0.3), S.GLOSS)
	tie.lathe(Vector3(0, y, 0), [[STRAP - 0.004, 0.019], [STRAP - 0.004, -0.019]], 24, two.darkened(0.45), S.GLOSS)   # (its inside)
	tie.egg(Vector3(STRAP + 0.006, y, 0), Vector3(0.006, 0.011, 0.011), 5, 8, IRON if look == 3 else BRASS, S.METAL)
	var out := Fold.meshes([k.solid.arrays(), k.cloth.arrays()], steps, {0: tie.solid.arrays()})
	for m: ArrayMesh in out:
		for i in 2:
			m.surface_set_material(i, S.material(i == 1))
	return out


static func _spoke(open: float) -> Fold.Rib:
	return Fold.Rib.new(func(rho: float) -> Vector2: return Vector2(RIM * rho, _rib(rho, 0.0).y), 0.05, open, TIED)


static func _rib(rho: float, an: float) -> Vector3:
	return Vector3(cos(an) * RIM * rho, lerpf(PEAK, LOW, rho) + 0.144 * rho * (1.0 - rho), sin(an) * RIM * rho)


# The canvas: rho 0 the crown to 1 the rim, s -1..1 across segment g; it sags between its ribs, and its edge is drawn in.
static func _canvas(g: int, rho: float, s: float, now: Fold.Rib = null) -> Vector3:
	var a0 := TAU * (g - 1) / 8.0
	var p := _rib(rho, a0).lerp(_rib(rho, a0 + TAU / 8.0), s * 0.5 + 0.5)
	var soft := 1.0 - s * s
	p.x *= 1.0 - 0.035 * soft * rho * rho
	p.z *= 1.0 - 0.035 * soft * rho * rho
	p.y -= 0.038 * soft * smoothstep(0.0, 0.6, rho)
	return p if now == null else Fold.cloth(now, 8, a0, s, rho, p, STRAP)


static func _parasol(k: Kit, look: int, open := 1.0) -> void:   # open: 1, or on its way to furled, 0
	var now := _spoke(open)
	var spoke := func(rho: float, an: float, off: float) -> Vector3:   # (what lies `off` over a rib)
		var p := now.over(rho, off)
		return Vector3(cos(an) * p.x, p.y, sin(an) * p.x)
	# the collar the struts stand on: down the pole it goes, not as far as the crank
	var run := 1.845
	if open < 1.0:
		var far := _rib(0.52, 0.0) - Vector3(0.052, 1.845 + 0.036, 0)
		var to := now.over(0.52, -0.036)
		run = maxf(to.y - sqrt(maxf(far.length_squared() - pow(to.x - 0.052, 2.0), 0.0)), 1.60)
	var hell := look == 3
	var two: Array = [[RED, WHITE], [TEAL, WHITE], [YELLOW, WHITE], [EMBER, SOOT]][look]
	var metal := IRON if hell else BRASS
	var wood := Color(0.17, 0.13, 0.12) if hell else TEAK
	var grain := S.CHAR if hell else S.VARNISH
	for g in 8:
		var c: Color = Kit.a((two[g % 2] as Color).darkened(0.03 * Kit.h(g)), 0.0)
		var low := Kit.a(c.darkened(0.42), 0.0) if hell else c
		var away := Vector3(cos(TAU * (g - 0.5) / 8.0), 0, sin(TAU * (g - 0.5) / 8.0))
		var faces := Vector3.UP * open + away * (1.0 - open)
		k.sheet(5, 6, func(i: int, j: int) -> Array:
			var rho := lerpf(0.05, 1.0, i / 5.0)
			var s := j / 3.0 - 1.0
			var wide := RIM * rho * sin(PI / 8.0)
			return [_canvas(g, rho, s, now), c.lerp(low, smoothstep(0.35, 1.0, rho)), Vector2(s * wide, rho * RIM), Vector2(wide * (1.0 - absf(s)), 1.0)], faces, 0, k.cloth)
		# the valance, sewn on just inside the rim: three scallops a segment (hell: tongues of flame)
		k.sheet(2, 18, func(i: int, j: int) -> Array:
			var s := j / 9.0 - 1.0
			var p := _canvas(g, 0.994, s, now) + Vector3.UP * 0.0025   # (its top a hair through the canvas, so no light gets between them)
			var u := fposmod(j / 6.0, 1.0)
			var deep := 0.085 + (0.110 * pow(1.0 - absf(u * 2.0 - 1.0), 1.5) * (0.75 + 0.35 * Kit.h(g * 3 + j / 6)) if hell else 0.072 * sqrt(sin(PI * u)))
			var t := i / 2.0
			var out := Vector3(p.x, 0, p.z).normalized()
			var wide := RIM * sin(PI / 8.0)
			p += out * (0.012 * sin(t * PI * 0.5) + 0.009 * t * sin(s * 11.0 + g * 2.3)) - Vector3.UP * deep * t
			return [p, Kit.a(low.lightened(0.0 if not hell else 0.08 * t), 0.0), Vector2(s * wide, 1.4 + deep * t), Vector2(wide * (1.0 - absf(s)), deep * (1.0 - t))], _canvas(g, 1.0, 0.0) * Vector3(1, 0, 1), 0, k.cloth)
		# the little cap over the crown, its colors the other way round
		var cc: Color = Kit.a(two[(g + 1) % 2], 0.0)
		k.sheet(2, 4, func(i: int, j: int) -> Array:
			var rho := 0.27 * i / 2.0
			var s := j / 2.0 - 1.0
			var p := _canvas(g, maxf(rho, 0.012), s)
			var over := lerpf(2.548, 2.476, i / 2.0) - 0.010 * (1.0 - s * s) * i / 2.0 - p.y
			p = _canvas(g, maxf(rho if i != 1 else lerpf(0.07, rho, open), 0.012), s, now) + Vector3.UP * over * (open if i > 0 else 1.0) + (Vector3(p.x, 0, p.z).normalized() * 0.014 * (1.0 - open) if i > 0 else Vector3.ZERO)
			var wide := RIM * rho * sin(PI / 8.0)
			return [p, cc, Vector2(s * wide, rho * RIM), Vector2(wide * (1.0 - absf(s)) + 0.0001, RIM * 0.27 * (1.0 - i / 2.0))], faces, 0, k.cloth)
		# what one stands on: each half segment in two rows
		for hs: Array in [[-1.0, 0.0], [0.0, 1.0]]:
			for r: Array in [[0.05, 0.5], [0.5, 1.0]]:
				var pts := []
				for q: Array in [[r[0], hs[0]], [r[0], hs[1]], [r[1], hs[0]], [r[1], hs[1]]]:
					var p := _canvas(g, q[0], q[1])
					pts.append(p)
					pts.append(p - Vector3.UP * 0.035)
				k.hull(pts)
		# a rib, its brass tip, and the strut that holds it up
		var an := TAU * g / 8.0
		var out := Vector3(cos(an), 0, sin(an))
		var pts := []
		for i in 5:
			pts.append(spoke.call(0.04 + 0.955 * i / 4.0, an, -0.0165))
		k.tube(pts, [Vector2(0.012, 0.013), Vector2(0.012, 0.013), Vector2(0.012, 0.013), Vector2(0.010, 0.011), Vector2(0.008, 0.009)], 6, wood, grain, 0, false, out.cross(Vector3.UP))
		k.egg(spoke.call(1.0, an, -0.012) + out * 0.006, Vector3.ONE * 0.017, 5, 8, metal, S.METAL)
		var knee: Vector3 = spoke.call(0.52, an, -0.036)
		var foot := out * 0.052 + Vector3.UP * run
		k.tube([foot, knee], 0.0085, 6, wood, grain, 2)
		var across := out.cross(Vector3.UP) * 0.019
		k.tube([knee - across, knee + across], 0.011, 6, metal, S.METAL)
	var cap := []
	for g in 8:
		var p := _canvas(g, 0.27, -1.0)
		cap.append(Vector3(p.x, 2.476, p.z))
		cap.append(Vector3(p.x, 2.44, p.z))
	cap.append(Vector3(0, 2.55, 0))
	k.hull(cap)
	k.lathe(Vector3.ZERO, [[0.0, 2.35], [0.030, 2.352], [0.062, 2.375], [0.070, 2.40], [0.070, 2.43], [0.050, 2.452], [0.0, 2.455]], 16, wood, grain)
	k.lathe(Vector3.UP * (run - 1.845), [[0.026, 1.76], [0.036, 1.768], [0.038, 1.79], [0.034, 1.80], [0.052, 1.815], [0.062, 1.83], [0.062, 1.86], [0.050, 1.875], [0.036, 1.885], [0.026, 1.89]], 16, metal, S.METAL)
	# the pole: turned, in two lengths
	k.lathe(Vector3.ZERO, [[0.031, 0.06], [0.031, 0.16], [0.040, 0.172], [0.040, 0.186], [0.030, 0.20], [0.037, 0.235], [0.030, 0.27], [0.040, 0.284], [0.040, 0.298], [0.030, 0.31], [0.029, 1.03]], 12, wood, grain)
	k.lathe(Vector3.ZERO, [[0.027, 1.14], [0.027, 1.22], [0.035, 1.232], [0.035, 1.246], [0.026, 1.26], [0.025, 2.37]], 12, wood, grain)
	k.lathe(Vector3.ZERO, [[0.029, 1.004], [0.040, 1.01], [0.043, 1.02], [0.040, 1.03], [0.035, 1.035], [0.035, 1.135], [0.040, 1.14], [0.043, 1.15], [0.040, 1.16], [0.027, 1.166]], 14, metal, S.METAL)
	k.tube([Vector3(0.03, 1.085, 0), Vector3(0.064, 1.085, 0)], 0.007, 6, metal, S.METAL, 0)
	k.egg(Vector3(0.076, 1.085, 0), Vector3(0.016, 0.019, 0.006), 5, 8, metal, S.METAL)
	# the crank, and the cord it winds
	k.lathe(Vector3(0, 1.43, 0), [[0.026, -0.055], [0.036, -0.05], [0.039, -0.035], [0.039, 0.035], [0.036, 0.05], [0.026, 0.055]], 14, metal, S.METAL)
	k.lathe(Vector3(0, 1.43, 0.03), [[0.026, 0.0], [0.026, 0.022], [0.020, 0.028], [0.0, 0.029]], 12, metal, S.METAL, Basis(Vector3.RIGHT, PI * 0.5))
	k.tube([Vector3(0, 1.43, 0.05), Vector3(0, 1.43, 0.072), Vector3(0.02, 1.415, 0.078), Vector3(0.082, 1.365, 0.078)], 0.0065, 6, metal, S.METAL)
	k.lathe(Vector3(0.078, 1.368, 0.079), [[0.006, 0.0], [0.013, 0.006], [0.016, 0.028], [0.012, 0.048], [0.0, 0.054]], 10, RED if look != 1 else TEAL, S.GLOSS, Basis(Vector3.RIGHT, PI * 0.5))
	k.tube([Vector3(0.034, 1.46, 0.012), Vector3(0.034, 1.78, 0.012)], 0.0035, 5, HEMP if not hell else IRON, S.ROPE, 0)
	# the foot: a teak round, a brass collar
	k.lathe(Vector3.ZERO, [[0.0, 0.0], [0.262, 0.0], [0.270, 0.012], [0.270, 0.034], [0.258, 0.047], [0.215, 0.050], [0.205, 0.056], [0.0, 0.058]], 24, wood.lerp(BLEACHED, 0.0 if hell else 0.35), S.CHAR if hell else S.WOOD)
	k.lathe(Vector3.ZERO, [[0.090, 0.056], [0.088, 0.066], [0.052, 0.074], [0.043, 0.09], [0.043, 0.122], [0.032, 0.128]], 16, metal, S.METAL)
	for i in 4:
		var an := PI * 0.25 + PI * 0.5 * i
		k.egg(Vector3(cos(an) * 0.072, 0.070, sin(an) * 0.072), Vector3(0.010, 0.007, 0.010), 4, 6, metal.darkened(0.2), S.METAL)
	k.cyl(Vector3(0, 1.22, 0), 0.036, 2.44)
	k.cyl(Vector3(0, 0.029, 0), 0.268, 0.058)
	# on top: a halo, or horns
	k.lathe(Vector3.ZERO, [[0.030, 2.542], [0.030, 2.552], [0.014, 2.558], [0.020, 2.572], [0.020, 2.584], [0.008, 2.594], [0.0, 2.596]], 12, metal, S.METAL)
	if hell:
		for sg: float in [-1.0, 1.0]:
			k.horn(Vector3(sg * 0.010, 2.572, 0), Vector3(sg, 0, 0), 0.128, 0.017, HORN)
	else:
		var tilt := Basis(Vector3(0.6, 0, 0.8), deg_to_rad(11))
		k.ring(Vector3(0, 2.665, 0), tilt, 0.088, 0.0115, 22, 7, Kit.a(GOLD, 0.8), S.GLOW)
		for i in 3:
			var an := TAU * i / 3.0
			k.tube([Vector3(0, 2.588, 0), Vector3(0, 2.665, 0) + tilt * Vector3(cos(an) * 0.082, -0.004, sin(an) * 0.082)], 0.0028, 4, metal, S.METAL, 0)


# ---------------------------------------------------------------- the jetty

static func _wood(look: int, i: int) -> Color:
	var c := TARRED if look == 1 else BLEACHED
	return c.lerp(Color(0.60, 0.57, 0.52) if look == 0 else Color(0.24, 0.20, 0.17), 0.7 * Kit.h(i, 1)).darkened(0.16 * Kit.h(i, 2))


static func nail(k: Kit, p: Vector3, up := Vector3.UP, r := 0.0075, col := Color(0.30, 0.25, 0.22)) -> void:
	var b := Kit.basis_y(up)
	var id := Vector2(S.METAL, 0.2)
	var mid := k.solid.add(k.at * (p + up * 0.0025), k.at.basis * up, Color(col, 0.0), Vector2.ZERO, id)
	var rim := []
	for i in 5:
		var d := b * Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0))
		rim.append(k.solid.add(k.at * (p + d * r - up * 0.001), (k.at.basis * (up * 0.8 + d * 0.6)).normalized(), Color(col, 0.0), Vector2.ZERO, id))
	for i in 5:
		k.solid.tri(mid, rim[i], rim[(i + 1) % 5])


# A post in the water: its foot dark and wet, barnacles on it; `lash`: rope under the beam.
static func _post(k: Kit, x: float, z: float, top: float, look: int, i: int, lash := true, shells := 4) -> void:
	var r := 0.08
	var c := _wood(look, i * 7 + 3)
	var wet := c.lerp(Color(0.24, 0.27, 0.20), 0.75)
	k.lathe(Vector3(x, 0, z), [[0.0, 0.0, wet], [r * 1.06, 0.0, wet], [r * 1.02, 0.30, wet], [r, 0.48, c.darkened(0.12)], [r * 0.98, top - 0.022, c], [r * 0.80, top - 0.002, c.lightened(0.08)], [0.0, top, c.lightened(0.05)]], 12, c, S.WOOD)
	if lash:
		k.wound(Vector3(x, 0, z), r, 0.655, 3, 0.0165, 11, HEMP if look == 0 else HEMP.darkened(0.3))
	for j in shells:
		var an := TAU * Kit.h(i, j + 5)
		var y := 0.05 + 0.28 * Kit.h(i, j + 11)
		var d := Vector3(cos(an), 0, sin(an))
		var s := 0.75 + 0.6 * Kit.h(i, j + 17)
		k.lathe(Vector3(x, y, z) + d * (r * 1.02 - 0.004), [[0.021 * s, 0.0], [0.016 * s, 0.012 * s], [0.009 * s, 0.020 * s], [0.006 * s, 0.013 * s, Color(0.3, 0.29, 0.28)]], 7, Color(0.80, 0.77, 0.70), S.ROUGH, Kit.basis_y(d))
	k.cyl(Vector3(x, top * 0.5, z), r, top)


static func _beam(k: Kit, z: float, x0: float, x1: float, look: int, i: int) -> void:   # a round beam from post to post, lashed at its ends
	var c := _wood(look, i * 5 + 1).darkened(0.08)
	k.lathe(Vector3(x0, 0.81, z), [[0.0, 0.0], [0.048, 0.0], [0.049, (x1 - x0) * 0.5], [0.048, x1 - x0], [0.0, x1 - x0]], 10, c, S.WOOD, Kit.basis_y(Vector3.RIGHT))
	for sg: float in [-1.0, 1.0]:
		k.wound(Vector3(x0 + 0.09 if sg < 0 else x1 - 0.09 - 0.062, 0.81, z), 0.049, 0.0, 2, 0.0165, 8, HEMP if look == 0 else HEMP.darkened(0.3), Kit.basis_y(Vector3.RIGHT))
	k.box(Vector3((x0 + x1) * 0.5, 0.81, z), Vector3(x1 - x0, 0.10, 0.10))


static func _jetty(k: Kit, look: int) -> void:
	for i in 20:
		var z := -1.9 + 0.2 * i
		var by_post := i == 4 or i == 5 or i == 14 or i == 15      # (cut short where a post comes up)
		var half := 1.025 if by_post else 1.13 + 0.03 * Kit.h(i, 4)
		var c := _wood(look, i)
		k.board(Vector3(0.012 * (Kit.h(i, 9) - 0.5), 0.98, z), Vector3(half * 2.0, 0.04, 0.188), Basis(), c, S.WOOD, 0.005, 0, c.lightened(0.06))
		for sx: float in [-0.86, 0.86]:
			for dz: float in [-0.052, 0.052]:
				nail(k, Vector3(sx + 0.03 * (Kit.h(i, 6) - 0.5), 1.0, z + dz))
	for sx: float in [-0.86, 0.0, 0.86]:
		k.board(Vector3(sx, 0.9105, 0), Vector3(4.0, 0.101, 0.085), Basis(Vector3.UP, PI * 0.5), _wood(look, int(sx * 9.0) + 40).darkened(0.12), S.WOOD, 0.004)
	for sz: float in [-1.0, 1.0]:
		_beam(k, sz, -1.06, 1.06, look, int(sz) + 3)
		for sx: float in [-1.0, 1.0]:
			_post(k, sx * 1.115, sz, 1.19, look, int(sx + sz * 2.0) + 9)
	k.box(Vector3(0, 0.93, 0), Vector3(2.3, 0.14, 4.0))


static func _jetty_end(k: Kit, look: int) -> void:
	var hemp := HEMP if look == 0 else HEMP.darkened(0.25)
	for i in 20:
		var z := -1.9 + 0.2 * i
		var by_post := i == 4 or i == 5 or i == 14 or i == 15
		var x0 := -2.10 if by_post else -2.25 - 0.03 * Kit.h(i, 4)
		var x1 := 2.10 if by_post else 2.25 + 0.03 * Kit.h(i, 5)
		var cut := i >= 8 and i <= 11                             # (the steps)
		if cut:
			x1 = 1.03
		var j := -0.7 if cut or i % 2 == 0 else 0.7
		for part: Array in ([[x0, x1]] if i % 4 == 3 and not cut else [[x0, j - 0.003], [j + 0.003, x1]]):
			var c := _wood(look, i * 2 + (1 if part[0] > -2 else 0) + 60)
			k.board(Vector3((part[0] + part[1]) * 0.5, 0.98, z), Vector3(part[1] - part[0], 0.04, 0.188), Basis(), c, S.WOOD, 0.005, 0, c.lightened(0.06))
			for x: float in ([-2.06, 2.06] if part[0] < -2 and part[1] > 2 else [-2.06] if part[0] < -2 else [2.06 if part[1] > 2 else 0.99]):
				for dz: float in [-0.052, 0.052]:
					nail(k, Vector3(x, 1.0, z + dz))
	for sx: float in [-2.06, -0.7, 0.7]:
		k.board(Vector3(sx, 0.9105, 0), Vector3(4.0, 0.101, 0.085), Basis(Vector3.UP, PI * 0.5), _wood(look, int(sx * 9.0) + 40).darkened(0.12), S.WOOD, 0.004, 0)
	for sz: float in [-1.0, 1.0]:
		k.board(Vector3(2.06, 0.9105, sz * 1.22), Vector3(1.55, 0.101, 0.085), Basis(Vector3.UP, PI * 0.5), _wood(look, 71).darkened(0.12), S.WOOD, 0.004, 0)
		_beam(k, sz, -2.14, 2.14, look, int(sz) + 5)
		for sx: float in [-1.0, 1.0]:
			_post(k, sx * 2.215, sz, 1.19, look, int(sx + sz * 2.0) + 29, true, 2)
		_post(k, 0.0, sz, 0.955, look, int(sz) + 37, false, 0)
	# the steps down to the water, on the +x side
	for i in 3:
		var c := _wood(look, 90 + i)
		k.board(Vector3(1.225 + 0.36 * i, 0.73 - 0.25 * i, 0), Vector3(0.70, 0.04, 0.375), Basis(Vector3.UP, PI * 0.5), c, S.WOOD, 0.006, 0, c.lightened(0.05))
		k.box(Vector3(1.225 + 0.36 * i, 0.73 - 0.25 * i, 0), Vector3(0.375, 0.04, 0.74))
		for sz: float in [-0.29, 0.29]:
			nail(k, Vector3(1.225 + 0.36 * i, 0.75 - 0.25 * i, sz))
	for sz: float in [-1.0, 1.0]:
		var dir := Vector3(1.10, -0.765, 0)
		var m := Vector3(1.60, 0.475, sz * 0.372)
		k.board(m, Vector3(1.26, 0.17, 0.042), Kit.basis_x(dir), _wood(look, 95 + int(sz)), S.WOOD, 0.006, 0, BLEACHED)
		k.box(m, Vector3(1.26, 0.17, 0.042), Kit.basis_x(dir))
	k.box(Vector3(-0.61, 0.93, 0), Vector3(3.3, 0.14, 4.0))
	for sz: float in [-1.0, 1.0]:
		k.box(Vector3(1.65, 0.93, sz * 1.2), Vector3(1.22, 0.14, 1.6))
	# mooring posts at the seaward corners: one side minds its halo, the other its horns
	for sx: float in [-1.0, 1.0]:
		var p := Vector3(sx * 1.90, 1.0, 1.72)
		var c := _wood(look, 100 + int(sx))
		var paint := WHITE if sx < 0 else RED
		k.lathe(p, [[0.105, -0.04, c], [0.102, 0.36, c], [0.104, 0.365, paint], [0.104, 0.50, paint], [0.112, 0.51, paint], [0.112, 0.545, paint], [0.095, 0.572, paint], [0.045, 0.588, paint], [0.0, 0.592, paint]], 14, c, S.PAINT)
		k.wound(p, 0.102, 0.15, 3, 0.021, 14, hemp)
		var end := []
		for i in 6:
			var t := i / 5.0
			end.append(p + Vector3(-sx * (0.10 + 0.05 * sin(t * PI) + 0.10 * t * t), 0.14 - 0.119 * minf(t * 1.35, 1.0), 0.05 + 0.16 * t))
		k.tube(end, 0.0195, 7, hemp, S.ROPE)
		k.cyl(p + Vector3(0, 0.29, 0), 0.112, 0.6)
		if sx < 0:
			k.ring(p + Vector3(0, 0.665, 0), Basis(Vector3(0.8, 0, 0.6), deg_to_rad(12)), 0.092, 0.012, 20, 6, Kit.a(GOLD, 0.8), S.GLOW)
			for i in 3:
				k.tube([p + Vector3(cos(i * 2.1) * 0.03, 0.575, sin(i * 2.1) * 0.03), p + Vector3(cos(i * 2.1) * 0.088, 0.658 + 0.012 * sin(i * 2.1 + 2.2), sin(i * 2.1) * 0.088)], 0.003, 4, BRASS, S.METAL, 0)
		else:
			for s2: float in [-1.0, 1.0]:
				k.horn(p + Vector3(s2 * 0.045, 0.565, 0), Vector3(s2, 0, 0), 0.17, 0.026, HORN)
	# the lamp at the end of the pier
	var q := Vector3(0, 1.0, 1.80)
	var lc := _wood(look, 110)
	k.lathe(q, [[0.0, -0.03, lc], [0.115, -0.02, lc], [0.115, 0.035, lc], [0.085, 0.055, lc], [0.062, 0.07, lc], [0.058, 0.40, lc], [0.070, 0.415, lc], [0.070, 0.44, lc], [0.056, 0.455, lc], [0.050, 0.545, lc]], 12, lc, S.WOOD)
	k.wound(q, 0.059, 0.26, 3, 0.012, 12, hemp)
	k.lathe(q, [[0.040, 0.52], [0.088, 0.535], [0.094, 0.55], [0.094, 0.575], [0.080, 0.592], [0.066, 0.596], [0.0, 0.597]], 14, BRASS, S.METAL)
	k.lathe(q, [[0.060, 0.594], [0.066, 0.63], [0.066, 0.72], [0.060, 0.756]], 14, Color(1.0, 0.86, 0.56, 0.75), S.GLOW)
	k.lathe(q, [[0.060, 0.752], [0.094, 0.756], [0.100, 0.768], [0.092, 0.782], [0.058, 0.815], [0.050, 0.822], [0.050, 0.845], [0.062, 0.852], [0.058, 0.866], [0.018, 0.884], [0.012, 0.90], [0.0, 0.904]], 14, BRASS, S.METAL)
	for i in 6:
		var d := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
		k.tube([q + d * 0.079 + Vector3(0, 0.585, 0), q + d * 0.083 + Vector3(0, 0.675, 0), q + d * 0.079 + Vector3(0, 0.762, 0)], 0.0048, 5, BRASS, S.METAL, 0)
	for y: float in [0.645, 0.705]:
		k.ring(q + Vector3(0, y, 0), Basis(), 0.083, 0.004, 14, 4, BRASS)
	k.ring(q + Vector3(0, 0.945, 0), Basis(Vector3.BACK, deg_to_rad(14)), 0.068, 0.0095, 18, 6, Kit.a(GOLD, 0.8), S.GLOW)
	k.tube([q + Vector3(0, 0.895, 0), q + Vector3(0.064, 0.957, 0)], 0.003, 4, BRASS, S.METAL, 0)
	k.tube([q + Vector3(0, 0.895, 0), q + Vector3(-0.064, 0.931, 0)], 0.003, 4, BRASS, S.METAL, 0)
	k.cyl(q + Vector3(0, 0.45, 0), 0.075, 0.9)
	k.cyl(q + Vector3(0, 0.02, 0), 0.112, 0.06)
	# a coil of rope; its loose end is somebody's tail
	var o := Vector3(-1.22, 1.0, 1.42)
	var coil := []
	for i in 52:
		var t := i / 51.0
		var an := t * TAU * 3.0
		var lay := floorf(t * 2.999)
		var r := lerpf(0.235, 0.165, t)
		coil.append(o + Vector3(cos(an) * r, 0.021 + 0.034 * lay + 0.034 * smoothstep(0.86, 1.0, fposmod(t * 2.999, 1.0)), sin(an) * r))
	k.tube(coil, 0.0205, 6, hemp, S.ROPE)
	var tail := []
	for i in 9:
		var t := i / 8.0
		tail.append(o + Vector3(0.235 + 0.30 * t, 0.018, 0.09 * sin(t * 5.2)))
	k.tube(tail, [0.0175, 0.0170, 0.0165, 0.015, 0.0135, 0.012, 0.011, 0.010, 0.009], 7, HORN, S.GLOSS)
	var tip: Vector3 = tail[8]
	k.plate(PackedVector2Array([Vector2(0.0, 0.012), Vector2(-0.012, 0.05), Vector2(0.03, 0.036), Vector2(0.105, 0.0), Vector2(0.03, -0.036), Vector2(-0.012, -0.05), Vector2(0.0, -0.012)]), 0.016, Transform3D(Basis(Vector3.UP, 0.75) * Basis(Vector3.RIGHT, -PI * 0.5), tip + Vector3(-0.006, 0, 0)), HORN, S.GLOSS)
	k.cyl(o + Vector3(0, 0.055, 0), 0.245, 0.11)
	# brass cleats along the edge
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * 0.95, 1.0, 1.88)
		k.lathe(c, [[0.036, 0.0], [0.034, 0.008], [0.018, 0.016], [0.015, 0.045]], 10, BRASS, S.METAL)
		k.tube([c + Vector3(-0.11, 0.068, 0), c + Vector3(-0.06, 0.054, 0), c + Vector3(0, 0.05, 0), c + Vector3(0.06, 0.054, 0), c + Vector3(0.11, 0.068, 0)], [0.007, 0.012, 0.015, 0.012, 0.007], 7, BRASS, S.METAL)
		k.box(c + Vector3(0, 0.035, 0), Vector3(0.23, 0.07, 0.04))
