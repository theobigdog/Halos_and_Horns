# Odds and ends from Sara's Dec 13 list, one prop each (registered in prop_library.gd like penguin_prop.gd):
#   plush_raccoon        "Add a raccoon plushie prop": a soft toy sitting up, our own design (a stubby round body, a big
#                        head with a black bandit mask, white brows and cheeks, a cream muzzle and a shiny button nose,
#                        bead eyes with a glint, rounded ears, dark paws, a fat ringed tail curled round to its side, an
#                        embroidered smile). Velvety (a soft rim on a matte plush material). ~4,600 triangles.
#   trash_bag_pile       "a prop that is a pile of full garbage bags": seven full black bin bags heaped up, some
#                        standing, some lying, the top ones leaning in (refined_city.gd's bag(), the bags Sara's photos
#                        asked for). ~8,500 triangles.
#   apron_bakers_stripe  "apron props to match the fake ones... on the walls of Quirky's Confections": the bakery's own
#   apron_bakers_gingham draped aprons (bakery.gd _apron and its "apron" shader: flour, frill, pocket, handprint), each
#                        hung by its neck strap from a point at its top (its back at -z, the cloth toward +z), so a hook
#                        or peg (hooks.gd) holds it: the hanging point is in its upper half. On the floor it lies down.
# Visuals stand on y = 0, centred on their collision box; meshes cached, no randomness at runtime (fixed seeds).
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const RM = preload("res://scripts/refined_models.gd")
const City = preload("res://scripts/refined_city.gd")

const PILE := Vector3(1.45, 0.95, 1.1)
const RACCOON := Vector3(0.4, 0.52, 0.36)
const APRON := Vector3(0.4, 1.04, 0.09)

const TYPES := {
	"plush_raccoon": {"shape": "box", "size": RACCOON, "label": "Raccoon plushie", "hp": 40, "speed": 7.6, "mass": 0.4},
	"trash_bag_pile": {"shape": "box", "size": PILE, "label": "Pile of rubbish bags", "hp": 140, "speed": 4.6, "mass": 2.6},
	"apron_bakers_stripe": {"shape": "box", "size": APRON, "label": "Baker's apron (striped)", "hp": 40, "speed": 7.5, "mass": 0.3},
	"apron_bakers_gingham": {"shape": "box", "size": APRON, "label": "Baker's apron (gingham)", "hp": 40, "speed": 7.5, "mass": 0.3},
}

static var _cache := {}


static func has(type_name: String) -> bool:
	return TYPES.has(type_name)


static func types() -> Dictionary:
	return TYPES.duplicate(true)


static func make(type_name: String) -> Node3D:
	var root := Node3D.new()
	match type_name:
		"plush_raccoon": _raccoon(root)
		"trash_bag_pile": _pile(root)
		"apron_bakers_stripe": _apron(root, false)
		"apron_bakers_gingham": _apron(root, true)
	return root


static func _cached(key: String, make_it: Callable) -> Array:
	if not _cache.has(key):
		_cache[key] = make_it.call()
	return _cache[key]


# ---------------------------------------------------------------- the raccoon plushie

const FUR := Color(0.55, 0.56, 0.58)
const FUR_D := Color(0.36, 0.36, 0.38)
const PALE := Color(0.93, 0.92, 0.89)
const MASK := Color(0.11, 0.11, 0.12)
const PAW := Color(0.2, 0.19, 0.19)
const BELLY := Color(0.82, 0.8, 0.76)


# An ellipsoid round c (radii r), turned by b.
static func _ell(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, b := Basis(), lat := 8, lump := 0.0) -> void:
	P.grp(st)
	P.into(st, Transform3D(b, c), func(t: SurfaceTool) -> void:
		P.blob(t, Vector3(0, -r.y, 0), r, col, lump, 0.7, col, lat))


static func _raccoon(root: Node3D) -> void:
	var made: Array = _cached("raccoon", func() -> Array:
		var fur := P.begin()
		var shiny := P.begin()
		_ell(fur, Vector3(0, 0.15, -0.01), Vector3(0.12, 0.14, 0.11), FUR, Basis(), 10, 0.03)          # the body
		_ell(fur, Vector3(0, 0.14, 0.072), Vector3(0.078, 0.095, 0.042), BELLY, Basis(), 8)               # its pale tummy
		for s: float in [-1.0, 1.0]:
			_ell(fur, Vector3(s * 0.07, 0.05, 0.07), Vector3(0.05, 0.045, 0.072), FUR, Basis(Vector3.UP, s * 0.3), 8)   # the legs, out in front
			_ell(fur, Vector3(s * 0.082, 0.052, 0.138), Vector3(0.036, 0.036, 0.013), PAW, Basis(Vector3.UP, s * 0.3), 6)   # foot pads
			_ell(fur, Vector3(s * 0.1, 0.18, 0.055), Vector3(0.036, 0.075, 0.036), FUR, Basis(Vector3.BACK, s * 0.45) * Basis(Vector3.RIGHT, -0.55), 8)   # arms
			_ell(fur, Vector3(s * 0.125, 0.122, 0.098), Vector3(0.032, 0.028, 0.032), PAW, Basis(), 6)    # dark paws
			_ell(fur, Vector3(s * 0.082, 0.345, 0.06), Vector3(0.052, 0.046, 0.042), PALE, Basis(), 7)    # white cheeks
			_ell(fur, Vector3(s * 0.052, 0.425, 0.092), Vector3(0.04, 0.017, 0.02), PALE, Basis(Vector3.BACK, -s * 0.2), 6)   # white brows
			_ell(fur, Vector3(s * 0.05, 0.385, 0.094), Vector3(0.047, 0.03, 0.03), MASK, Basis(Vector3.BACK, s * 0.35), 7)   # the mask round each eye
			# rounded ears: dark backs, pale fronts, set wide and tipped out
			var eb := Basis(Vector3.BACK, -s * 0.38)
			_ell(fur, Vector3(s * 0.088, 0.468, -0.012), Vector3(0.042, 0.046, 0.017), FUR_D, eb, 7)
			_ell(fur, Vector3(s * 0.09, 0.466, 0.0), Vector3(0.027, 0.031, 0.007), PALE, eb, 6)
			# bead eyes with a glint
			_ell(shiny, Vector3(s * 0.05, 0.388, 0.118), Vector3(0.017, 0.018, 0.012), Color(0.03, 0.03, 0.035), Basis(), 7)
			_ell(shiny, Vector3(s * 0.05 + 0.005, 0.395, 0.1295), Vector3(0.0045, 0.0045, 0.002), Color(1, 1, 1), Basis(), 4)
		_ell(fur, Vector3(0, 0.37, 0.0), Vector3(0.135, 0.115, 0.12), FUR, Basis(), 10, 0.02)              # the head
		_ell(fur, Vector3(0, 0.392, 0.112), Vector3(0.018, 0.022, 0.012), FUR_D, Basis(), 6)               # the dark bridge
		_ell(fur, Vector3(0, 0.345, 0.105), Vector3(0.046, 0.032, 0.046), PALE, Basis(), 8)                # the muzzle
		_ell(shiny, Vector3(0, 0.36, 0.148), Vector3(0.019, 0.013, 0.012), Color(0.05, 0.04, 0.045), Basis(), 6)   # button nose
		P.grp(fur)
		for s: float in [-1.0, 1.0]:   # the embroidered smile
			CP._tube(fur, [Vector3(0, 0.347, 0.15), Vector3(s * 0.012, 0.335, 0.148), Vector3(s * 0.024, 0.338, 0.142)], [0.0028, 0.0028, 0.0022], MASK, 5)
		CP._tube(fur, [Vector3(0, 0.348, 0.151), Vector3(0, 0.36, 0.153)], [0.0028, 0.0028], MASK, 5)
		# the tail: fat and ringed, from its back round to its right side, lying on the floor, the tip curling up
		var ctrl := [Vector3(0.0, 0.07, -0.1), Vector3(0.08, 0.05, -0.16), Vector3(0.17, 0.05, -0.12), Vector3(0.215, 0.055, -0.03),
				Vector3(0.205, 0.07, 0.05), Vector3(0.175, 0.105, 0.095)]
		var pts := []
		for i in ctrl.size() - 1:
			var p0: Vector3 = ctrl[maxi(i - 1, 0)]
			var p1: Vector3 = ctrl[i]
			var p2: Vector3 = ctrl[i + 1]
			var p3: Vector3 = ctrl[mini(i + 2, ctrl.size() - 1)]
			for k in 6:
				var u := k / 6.0
				pts.append(0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u * u * u))
		pts.append(ctrl[-1])
		_sweep(fur, pts, func(f: float) -> float: return 0.034 + 0.018 * sin(minf(f * 1.25, 1.0) * PI * 0.9) - 0.03 * smoothstep(0.88, 1.0, f),
				func(f: float) -> Color: return MASK if f > 0.9 or int(floor(f * 9.0)) % 2 == 1 else FUR.lightened(0.08))
		return [CP._end(fur, true), CP._end(shiny, true)])
	var plush: StandardMaterial3D = _cache.get("plush_mat")
	if plush == null:
		plush = CP._vmat("cloth", 1.0).duplicate()
		plush.rim_enabled = true
		plush.rim = 0.55
		plush.rim_tint = 0.65
		_cache["plush_mat"] = plush
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.name = "Plush" if i == 0 else "Buttons"
		mi.mesh = made[i]
		mi.material_override = plush if i == 0 else RM._paint(Color.WHITE, 0.08, 0.0)
		mi.position = Vector3(-0.045, 0.0, 0.0)   # (the tail sticks out to its right: centred on the box)
		root.add_child(mi)


# A tube along pts, radius by how far along (0..1), colour by how far along: a crisp edge where the colour changes.
static func _sweep(st: SurfaceTool, pts: Array, rad: Callable, col: Callable, sides := 12) -> void:
	var n := pts.size()
	var side := Vector3.UP
	var rings := []
	for i in n:
		var fwd: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		side = (side - fwd * side.dot(fwd)).normalized()
		var up := fwd.cross(side)
		var r: float = maxf(rad.call(float(i) / (n - 1)), 0.002)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((pts[i] as Vector3) + (side * cos(a) + up * sin(a)) * r)
		rings.append(ring)
	var last := Color(-1, 0, 0)
	for i in n - 1:
		var c: Color = col.call((i + 0.5) / (n - 1))
		if c != last:
			P.grp(st)
			last = c
		var mid: Vector3 = ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
		for j in sides:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i + 1][j]
			var d: Vector3 = rings[i + 1][(j + 1) % sides]
			var e: Vector3 = rings[i][(j + 1) % sides]
			CP._quad(st, a, b, d, e, c, (a + d) * 0.5 - mid)
	P.grp(st)   # (the end caps)
	for end in [0, n - 1]:
		var cc: Vector3 = pts[end]
		var out: Vector3 = (cc - (pts[1] as Vector3)) if end == 0 else (cc - (pts[n - 2] as Vector3))
		for j in sides:
			CP._tri(st, rings[end][j], rings[end][(j + 1) % sides], cc + out.normalized() * 0.006, col.call(0.0 if end == 0 else 1.0), out)
	P.grp0(st)


# ---------------------------------------------------------------- the pile of rubbish bags

static func _pile(root: Node3D) -> void:
	var fine: Array = _cached("pile_fine", func() -> Array: return [City._fit(City.Street.bag_pile(City.BAG_BLACK), PILE)])   # (rebuilt Dec 23; the first one is below)
	var mf := RM._put(root, fine[0], City.Street.material("s_bag"))
	mf.name = "Bags"
	mf.set_meta("clean", true)
	return
	var made: Array = _cached("pile", func() -> Array:
		var st := P.begin()
		var rng := RandomNumberGenerator.new()
		rng.seed = 13013
		# [where its bottom middle is, how big, how it is turned]
		var bags := [
			[Vector3(-0.36, 0.0, -0.22), 0.85, Basis(Vector3.BACK, 0.15) * Basis(Vector3.UP, 0.4)],                 # back left, standing
			[Vector3(0.38, 0.0, -0.2), 0.9, Basis(Vector3.BACK, -0.12) * Basis(Vector3.UP, 2.0)],                   # back right, the biggest
			[Vector3(0.22, 0.27, 0.28), 0.75, Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, 1.4)],                   # front, lying, knot to the left
			[Vector3(0.5, 0.0, 0.3), 0.72, Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.UP, 4.1)],                     # front right, standing
			[Vector3(-0.5, 0.0, 0.26), 0.62, Basis(Vector3.BACK, 0.35) * Basis(Vector3.UP, 1.3)],                   # front left, small, leaning out
			[Vector3(-0.02, 0.38, -0.08), 0.72, Basis(Vector3.RIGHT, -0.25) * Basis(Vector3.BACK, 0.2) * Basis(Vector3.UP, 1.1)],   # on top, leaning
			[Vector3(0.15, 0.62, 0.0), 0.6, Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, -1.2)],                    # on top, lying across
		]
		for b: Array in bags:
			var k: float = b[1]
			var col := City.BAG_BLACK.lightened(rng.randf_range(0.0, 0.05))
			City.bag(st, Transform3D((b[2] as Basis).scaled(Vector3.ONE * k), b[0]), col, false, rng, 16, 22)
		return [City._fit(CP._end(st, true), PILE)])
	var mi := RM._put(root, made[0], City.bag_material(false))
	mi.name = "Bags"


# ---------------------------------------------------------------- the bakery's aprons

static func _bakery() -> GDScript:
	return load("res://scripts/bakery.gd")   # (loaded when first wanted: the bakery is a big script)


static func _apron(root: Node3D, gingham: bool) -> void:
	var Bakery := _bakery()
	var made: Array = _cached("apron%s" % gingham, func() -> Array:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var fine = load("res://scripts/finish_banners.gd")
		if fine.live:
			fine.apron(st, Vector3.ZERO, Color(0.93, 0.55, 0.66) if gingham else Color(0.17, 0.23, 0.4), Color(0.97, 0.95, 0.9) if gingham else Color(0.93, 0.55, 0.66), 2 if gingham else 1, 2 if gingham else 1, 2.1 if gingham else 0.4)
		elif gingham:   # (pink gingham, a cream frill: the right-hand one on the bakery's peg rail)
			Bakery._apron(st, Vector3.ZERO, Color(0.93, 0.55, 0.66), Color(0.97, 0.95, 0.9), 2, 2, 2.1)
		else:         # (a baker's navy butcher stripe with a pink frill: the left-hand one)
			Bakery._apron(st, Vector3.ZERO, Color(0.17, 0.23, 0.4), Color(0.93, 0.55, 0.66), 1, 1, 0.4)
		st.index()
		st.generate_normals()
		return [st.commit()])
	var mi := MeshInstance3D.new()
	mi.name = "Apron"
	mi.mesh = made[0]
	mi.material_override = Bakery._mat("apron")
	# (drawn hanging off a peg at the origin, the wall facing +x: turned so the cloth faces +z, the strap's top at the
	# box's top, its back 4.5 cm behind the middle)
	mi.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.0, APRON.y - 0.012, -APRON.z * 0.5))
	root.add_child(mi)
