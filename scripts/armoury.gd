# The armoury (Ted, Nov 29: the weapon rack's "wooden parts look super flimsy, and the 'metal' parts don't look
# like they'd be able to cut butter... a better polished shine", "a few swords, a couple axes, maybe a longbow,
# a spear, a lance, a poleaxe, really anything you can think of", "larger silverware that could potentially be
# props", "a robust suite of firework rocket props", a target with "finer details" and a catapult shot that
# isn't "a gigantic spiked sphere").
#
# Built with the kitchen's kit (kitchen_parts.gd), like the dungeon set: every thing is a g_...(k, xf, ...)
# function writing into buckets of one material each through a transform, so the armed rack is a rack with
# the same weapons leant in it. Weapons are made standing (butt at the origin, point up, the flat of a blade
# facing +z) and laid down for a prop by LAY.
#
#   TYPES     the new props (prop_library.gd merges them in): weapon_*, cutlery_*, rocket_*
#   BUILDERS  the KayKit models this file replaces (refined_models.gd sends them here)
#   ROCKETS   what each rocket's burst looks like (main.gd's "firework" effect)
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")

const STEEL := Color(0.86, 0.88, 0.92)
const STEEL_D := Color(0.62, 0.64, 0.69)
const IRON := Color(0.3, 0.31, 0.33)
const IRON_D := Color(0.17, 0.17, 0.19)
const BRASS := Color(0.95, 0.74, 0.24)
const OAK := Color(0.47, 0.31, 0.18)
const OAK_D := Color(0.34, 0.22, 0.13)
const ASH := Color(0.74, 0.6, 0.42)
const DARKWOOD := Color(0.26, 0.16, 0.1)
const LEATHER := Color(0.3, 0.18, 0.1)
const SILVER := Color(0.92, 0.92, 0.94)
const STRAW := Color(0.86, 0.72, 0.4)
const Z := Vector3(0.0, 0.0, 1.0)

# Stood-up things laid down: their length (y) along x, their flat (z) facing up.
const LAY := Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3.ZERO)

# label, shape ("box" / "cylinder"), size as built (x, y, z; measured by tests/test_armoury.gd, which fails if a
# model outgrows its line here), palette section. Health, speed and weight come from the size, as a model
# prop's do.
const SPECS := {
	"weapon_sword": ["Arming sword", "box", Vector3(1, 0.08, 0.21), "Weapons"],
	"weapon_longsword": ["Longsword", "box", Vector3(1.3, 0.08, 0.25), "Weapons"],
	"weapon_greatsword": ["Greatsword", "box", Vector3(1.65, 0.08, 0.39), "Weapons"],
	"weapon_scimitar": ["Scimitar", "box", Vector3(0.94, 0.08, 0.24), "Weapons"],
	"weapon_dagger": ["Dagger", "box", Vector3(0.45, 0.08, 0.12), "Weapons"],
	"weapon_axe": ["Battle axe", "box", Vector3(1.18, 0.08, 0.4), "Weapons"],
	"weapon_hatchet": ["Hatchet", "box", Vector3(0.61, 0.08, 0.21), "Weapons"],
	"weapon_warhammer": ["War hammer", "box", Vector3(1, 0.08, 0.29), "Weapons"],
	"weapon_mace": ["Flanged mace", "box", Vector3(0.75, 0.17, 0.16), "Weapons"],
	"weapon_morningstar": ["Morning star", "box", Vector3(0.83, 0.24, 0.24), "Weapons"],
	"weapon_flail": ["Flail", "box", Vector3(1.05, 0.23, 0.22), "Weapons"],
	"weapon_club": ["Spiked club", "box", Vector3(0.85, 0.19, 0.19), "Weapons"],
	"weapon_spear": ["Spear", "box", Vector3(2.05, 0.08, 0.08), "Weapons"],
	"weapon_lance": ["Jousting lance", "box", Vector3(3.15, 0.32, 0.32), "Weapons"],
	"weapon_poleaxe": ["Poleaxe", "box", Vector3(1.9, 0.12, 0.3), "Weapons"],
	"weapon_halberd": ["Halberd", "box", Vector3(2.15, 0.08, 0.42), "Weapons"],
	"weapon_pitchfork": ["Demon's pitchfork", "box", Vector3(1.78, 0.08, 0.31), "Weapons"],
	"weapon_scythe": ["Scythe", "box", Vector3(1.68, 0.08, 0.79), "Weapons"],
	"weapon_longbow": ["Longbow", "box", Vector3(1.81, 0.08, 0.26), "Weapons"],
	"weapon_crossbow": ["Crossbow", "box", Vector3(0.85, 0.15, 0.93), "Weapons"],
	"weapon_quiver": ["Quiver of arrows", "cylinder", Vector3(0.46, 0.88, 0.46), "Weapons"],
	"weapon_shield_round": ["Round shield", "cylinder", Vector3(0.84, 0.16, 0.84), "Weapons"],
	"weapon_shield_heater": ["Knight's shield", "box", Vector3(0.71, 0.11, 0.91), "Weapons"],
	"cutlery_fork": ["Giant fork", "box", Vector3(1, 0.08, 0.14), "Kitchen"],
	"cutlery_spoon": ["Giant spoon", "box", Vector3(1, 0.08, 0.2), "Kitchen"],
	"cutlery_knife": ["Giant table knife", "box", Vector3(1.08, 0.08, 0.09), "Kitchen"],
	"cutlery_ladle": ["Giant ladle", "box", Vector3(1.02, 0.47, 0.35), "Kitchen"],
	"cutlery_spatula": ["Giant cake server", "box", Vector3(1, 0.08, 0.26), "Kitchen"],
	"rocket_classic": ["Rocket: classic red", "cylinder", Vector3(0.35, 0.95, 0.35), "Explosives"],
	"rocket_star": ["Rocket: star spangler", "cylinder", Vector3(0.33, 0.97, 0.33), "Explosives"],
	"rocket_willow": ["Rocket: golden willow", "cylinder", Vector3(0.31, 1.09, 0.31), "Explosives"],
	"rocket_crackle": ["Rocket: crackler", "cylinder", Vector3(0.39, 0.9, 0.39), "Explosives"],
	"rocket_ring": ["Rocket: ringed planet", "cylinder", Vector3(0.35, 0.92, 0.35), "Explosives"],
	"rocket_heart": ["Rocket: love heart", "cylinder", Vector3(0.35, 0.87, 0.35), "Explosives"],
	"rocket_halo": ["Rocket: halo", "cylinder", Vector3(0.33, 1.03, 0.33), "Explosives"],
	"rocket_horns": ["Rocket: horns", "cylinder", Vector3(0.36, 0.95, 0.36), "Explosives"],
	"rocket_palm": ["Rocket: palm tree", "cylinder", Vector3(0.35, 0.95, 0.35), "Explosives"],
	"rocket_spiral": ["Rocket: pinwheel", "cylinder", Vector3(0.35, 1.02, 0.35), "Explosives"],
	"rocket_big": ["Rocket: grand finale", "cylinder", Vector3(0.57, 1.63, 0.57), "Explosives"],
	"rocket_small": ["Rocket: little banger", "cylinder", Vector3(0.21, 0.52, 0.21), "Explosives"],
}

# A rocket's burst (map_fx.gd `burst`): its pattern (a place in MapFx.PATTERNS), colours, size, how many
# breaks one after another. Looks only.
const ROCKETS := {
	"rocket_classic": {"pattern": 0, "colors": ["#ff3b30", "#ffd24a"], "big": 1.0},
	"rocket_star": {"pattern": 9, "colors": ["#4a8dff", "#ffffff"], "big": 1.1},
	"rocket_willow": {"pattern": 3, "colors": ["#ffc64a", "#ff9d2e", "#fff3c4"], "big": 1.2},
	"rocket_crackle": {"pattern": 4, "colors": ["#fff3c4", "#ffc64a"], "big": 1.0},
	"rocket_ring": {"pattern": 6, "colors": ["#b04dff", "#3fe0ff"], "big": 1.0},
	"rocket_heart": {"pattern": 2, "colors": ["#ff3d7a", "#ffb3cf"], "big": 1.1},
	"rocket_halo": {"pattern": 7, "colors": ["#ffd75e", "#ffffff", "#ffffff"], "big": 1.1},
	"rocket_horns": {"pattern": 8, "colors": ["#ff2a12", "#ff9a3c"], "big": 1.1},
	"rocket_palm": {"pattern": 5, "colors": ["#ff8a1e", "#2ee6b0"], "big": 1.1},
	"rocket_spiral": {"pattern": 11, "colors": ["#3fe0ff", "#ff4fd8"], "big": 1.1},
	"rocket_big": {"pattern": 10, "colors": ["#ff3b30", "#ffffff", "#4a8dff"], "big": 1.7, "breaks": 3},
	"rocket_small": {"pattern": 1, "colors": ["#9dff2e", "#ffffff"], "big": 0.55},
}

const BUILDERS := {
	"medieval/weaponrack": "_model",
	"medieval/target": "_model",
	"medieval/projectile_catapult": "_model",
}

static var _types := {}


static func types() -> Dictionary:
	if _types.is_empty():
		for name: String in SPECS:
			var e: Array = SPECS[name]
			var s: Vector3 = e[2]
			var k := pow(maxf(s.x * s.y * s.z, 0.001), 1.0 / 3.0)
			var d := {"shape": e[1], "label": e[0], "cat": e[3],
					"hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
					"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1),
					"mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
			if e[1] == "box":
				d["size"] = s
			else:
				d["radius"] = s.x * 0.5
				d["height"] = s.y
			_types[name] = d
	return _types


static func has(type_name: String) -> bool:
	return SPECS.has(type_name)


static func is_rocket(type_name: String) -> bool:
	return ROCKETS.has(type_name)


static func make(type_name: String) -> Node3D:
	var root := Node3D.new()
	fill(root, type_name)
	return root


static func _model(root: Node3D, id: String) -> void:
	fill(root, id)


# ---------------------------------------------------------------- the kit

static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


static func _in(k: Dictionary, bucket: String, xf: Transform3D, make_it: Callable) -> void:
	P.into(_s(k, bucket), xf, make_it)


static func _mat(m: String) -> Material:
	match m.get_slice(":", 0):
		"wood": return CP._vmat("wood", 0.78)
		"iron": return RM._paint(Color.WHITE, 0.5, 0.65)
		"polish": return RM._paint(Color.WHITE, 0.2, 0.8)     # (a ground and polished blade)
		"silver": return RM._paint(Color.WHITE, 0.17, 0.82)
		"gold": return RM._paint(Color.WHITE, 0.3, 0.45)      # (more metal than this only mirrors the sky)
		"cloth": return CP._vmat("cloth", 0.95)
		"flat": return CP._vmat("cloth", 0.9, -1.0, true)     # (fletchings: seen from both sides)
		"paint": return RM._paint(Color.WHITE, 0.42, 0.0)
		"stone": return CP._vmat("stone", 0.95)
		"straw": return CP._vmat("cloth", 1.0)
	return CP._vmat("", 0.7)


# Build `id` into root: one mesh a bucket, stood on the ground and centred. A rocket's tail (where its
# flame comes out) is kept as the meta "tail".
static func fill(root: Node3D, id: String) -> void:
	var made: Array = RM._cached("arm_" + id, func() -> Array:
		var k := {}
		_compose(k, id)
		var out := []
		var box := AABB()
		var first := true
		for m: String in k:
			if m.begins_with("@"):
				continue
			var mesh := CP._end(k[m], true)
			if mesh.get_surface_count() == 0:
				continue
			box = mesh.get_aabb() if first else box.merge(mesh.get_aabb())
			first = false
			out.append([m, mesh])
		var shift := Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
		out.append(["@", shift, k.get("@tail", Vector3.ZERO)])
		return out)
	var shift: Vector3 = made[made.size() - 1][1]
	for e in made:
		if str(e[0]) == "@":
			continue
		var mi := RM._put(root, e[1], _mat(e[0]))
		mi.name = "m_" + str(e[0])
		mi.position = shift
	if ROCKETS.has(id):
		root.set_meta("tail", (made[made.size() - 1][2] as Vector3) + shift)


# Rings of points joined into a skin: each strip along it is its own flat-edged facet (a blade's bevels),
# smooth along its length. A ring of one point closes it to a tip.
static func _loft(st: SurfaceTool, rings: Array, col: Color, cap0 := false, cap1 := false) -> void:
	var n := 0
	var cen := []
	for r: Array in rings:
		n = maxi(n, r.size())
		var c := Vector3.ZERO
		for p: Vector3 in r:
			c += p
		cen.append(c / r.size())
	for j in n:
		P.grp(st)
		for i in rings.size() - 1:
			var r0: Array = rings[i]
			var r1: Array = rings[i + 1]
			var a: Vector3 = r0[j % r0.size()]
			var b: Vector3 = r0[(j + 1) % r0.size()]
			var c: Vector3 = r1[(j + 1) % r1.size()]
			var d: Vector3 = r1[j % r1.size()]
			var out: Vector3 = (a + b + c + d) * 0.25 - ((cen[i] as Vector3) + (cen[i + 1] as Vector3)) * 0.5
			if r0.size() == 1:
				if r1.size() > 1:
					CP._tri(st, a, d, c, col, out)
			elif r1.size() == 1:
				CP._tri(st, a, b, d, col, out)
			else:
				CP._quad(st, a, b, c, d, col, out)
	for e in [[cap0, 0, 1], [cap1, rings.size() - 1, rings.size() - 2]]:
		var r: Array = rings[e[1]]
		if e[0] and r.size() > 2:
			P.grp(st)
			for j in r.size():
				CP._tri(st, cen[e[1]], r[j], r[(j + 1) % r.size()], col.darkened(0.06), (cen[e[1]] as Vector3) - (cen[e[2]] as Vector3))
	P.grp0(st)


# A blade in the xy plane: stations [Vector2 place, half width, half thickness, fuller 0..1]. Each is a section
# with a ground bevel to both edges and a flat (or a fuller pressed into it) down the middle; a station of
# no width is the point.
static func _blade(st: SurfaceTool, sts: Array, col: Color, flat := 0.3) -> void:
	var rings := []
	for i in sts.size():
		var s: Array = sts[i]
		var p: Vector2 = s[0]
		var prev: Vector2 = sts[maxi(i - 1, 0)][0]
		var next: Vector2 = sts[mini(i + 1, sts.size() - 1)][0]
		var tg := (next - prev).normalized()
		var wd := Vector3(tg.y, -tg.x, 0.0)
		var c := Vector3(p.x, p.y, 0.0)
		var w: float = s[1]
		var t: float = s[2]
		var fu: float = s[3] if s.size() > 3 else 0.0
		if w <= 0.0001:
			rings.append([c])
			continue
		var f := w * flat
		rings.append([c - wd * w, c - wd * f + Z * t, c + Z * t * (1.0 - fu), c + wd * f + Z * t, c + wd * w,
				c + wd * f - Z * t, c - Z * t * (1.0 - fu), c - wd * f - Z * t])
	_loft(st, rings, col, (rings[0] as Array).size() > 1, (rings[rings.size() - 1] as Array).size() > 1)


# A bar with chamfered edges following stations [Vector3 place, half width, half thickness]; `side` is the
# way its width lies.
static func _bar(st: SurfaceTool, sts: Array, col: Color, side := Vector3.RIGHT) -> void:
	var rings := []
	for i in sts.size():
		var s: Array = sts[i]
		var c: Vector3 = s[0]
		var prev: Vector3 = sts[maxi(i - 1, 0)][0]
		var next: Vector3 = sts[mini(i + 1, sts.size() - 1)][0]
		var tg := (next - prev).normalized()
		var wd := (side - tg * side.dot(tg)).normalized()
		var td := wd.cross(tg)
		var w: float = s[1]
		var t: float = s[2]
		if w <= 0.0001:
			rings.append([c])
			continue
		rings.append([c - wd * w - td * t * 0.45, c - wd * w + td * t * 0.45, c - wd * w * 0.78 + td * t, c + wd * w * 0.78 + td * t,
				c + wd * w + td * t * 0.45, c + wd * w - td * t * 0.45, c + wd * w * 0.78 - td * t, c - wd * w * 0.78 - td * t])
	_loft(st, rings, col, (rings[0] as Array).size() > 1, (rings[rings.size() - 1] as Array).size() > 1)


# A plate cut to an outline in the xy plane, as thick at each corner as `th` says (0: a cutting edge) and
# `mid` thick in the middle: an axe's bit, a fin, a star.
static func _wedge(st: SurfaceTool, pts: Array, th: Array, col: Color, mid := -1.0) -> void:
	var c := Vector2.ZERO
	for p: Vector2 in pts:
		c += p
	c /= pts.size()
	if mid < 0.0:
		for t in th:
			mid = maxf(mid, float(t))
	var n := pts.size()
	for sg: float in [1.0, -1.0]:
		P.grp(st)
		for i in n:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % n]
			CP._tri(st, Vector3(c.x, c.y, mid * sg), Vector3(a.x, a.y, float(th[i]) * sg), Vector3(b.x, b.y, float(th[(i + 1) % n]) * sg),
					col if sg > 0.0 else col.darkened(0.03), Z * sg)
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var ta := float(th[i])
		var tb := float(th[(i + 1) % n])
		if ta > 0.0004 or tb > 0.0004:
			P.grp(st)
			var m := (a + b) * 0.5 - c
			CP._quad(st, Vector3(a.x, a.y, -ta), Vector3(b.x, b.y, -tb), Vector3(b.x, b.y, tb), Vector3(a.x, a.y, ta), col.darkened(0.1), Vector3(m.x, m.y, 0.0))
	P.grp0(st)


# Standing at `at` with its own up along `dir`.
static func _aim(dir: Vector3, at := Vector3.ZERO) -> Transform3D:
	var y := dir.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)


static func _spike(st: SurfaceTool, at: Vector3, dir: Vector3, r: float, h: float, col: Color) -> void:
	P.into(st, _aim(dir, at), func(t: SurfaceTool):
		P.lathe(t, [[r, 0.0, col], [r * 0.45, h * 0.55], [0.0, h]], Vector3.ZERO, 8))


# A turned wooden shaft from y0 to y1.
static func _haft(k: Dictionary, xf: Transform3D, y0: float, y1: float, r0: float, r1: float, col := ASH) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0, y0, col.darkened(0.15)], [r0 * 0.8, y0], [r0, y0 + 0.012, col], [lerpf(r0, r1, 0.5) * 1.03, (y0 + y1) * 0.5], [r1, y1 - 0.008],
				[r1 * 0.7, y1, col.darkened(0.15)], [0.0, y1]], Vector3.ZERO, 10))


# A grip bound in leather cord.
static func _grip(k: Dictionary, xf: Transform3D, y0: float, y1: float, r: float, col := LEATHER) -> void:
	_in(k, "cloth", xf, func(t: SurfaceTool):
		var prof := []
		var n := maxi(4, int((y1 - y0) / 0.012))
		for i in n + 1:
			prof.append([r + (0.0028 if i % 2 == 1 else 0.0), lerpf(y0, y1, float(i) / n), col])
		P.lathe(t, prof, Vector3.ZERO, 10))


# ---------------------------------------------------------------- weapons

# A straight sword, pommel at the origin: L overall, a grip `grip` long, the blade `hw` wide each side.
static func g_sword(k: Dictionary, xf: Transform3D, L := 1.0, grip := 0.15, hw := 0.03, guard := 0.21, fit := "iron", lugs := false) -> void:
	var fc := BRASS if fit == "gold" else IRON
	var y0 := 0.05 + grip + 0.028
	var bl := L - y0
	_in(k, "polish", xf, func(t: SurfaceTool):
		_blade(t, [[Vector2(0, y0 - 0.01), hw, 0.0085, 0.5], [Vector2(0, y0 + bl * 0.55), hw * 0.87, 0.0075, 0.5], [Vector2(0, y0 + bl * 0.6), hw * 0.84, 0.0072, 0.0],
				[Vector2(0, y0 + bl * 0.88), hw * 0.62, 0.0055, 0.0], [Vector2(0, L), 0.0, 0.0]], STEEL)
		if lugs:   # a greatsword's parrying hooks, a hand above the guard
			for sx: float in [-1.0, 1.0]:
				_wedge(t, [Vector2(sx * hw * 0.9, y0 + 0.14), Vector2(sx * (hw + 0.045), y0 + 0.17), Vector2(sx * hw * 0.9, y0 + 0.2)], [0.006, 0.0, 0.006], STEEL))
	_in(k, fit, xf, func(t: SurfaceTool):
		var gy := y0 - 0.014
		_bar(t, [[Vector3(-guard * 0.5, gy + (0.03 if lugs else 0.0), 0), 0.013, 0.011], [Vector3(-guard * 0.25, gy, 0), 0.011, 0.01], [Vector3(0, gy, 0), 0.02, 0.015],
				[Vector3(guard * 0.25, gy, 0), 0.011, 0.01], [Vector3(guard * 0.5, gy + (0.03 if lugs else 0.0), 0), 0.013, 0.011]], fc, Vector3.UP)
		P.lathe(t, [[0.0, 0.0, fc], [0.02, 0.004], [0.032, 0.02], [0.032, 0.032], [0.018, 0.05], [0.012, 0.052]], Vector3.ZERO, 12, Vector2(1.0, 0.6)))
	_grip(k, xf, 0.05, y0 - 0.026, 0.0145, Color(0.42, 0.12, 0.1) if fit == "gold" else LEATHER)


# A curved, single-edged sword that widens toward its clipped point.
static func g_scimitar(k: Dictionary, xf: Transform3D, L := 0.95) -> void:
	var y0 := 0.21
	var bl := L - y0
	_in(k, "polish", xf, func(t: SurfaceTool):
		var sts := []
		for u: float in [0.0, 0.15, 0.3, 0.45, 0.6, 0.72, 0.84, 0.93, 1.0]:
			var w := 0.028 * (1.0 + 0.75 * u) * (1.0 - smoothstep(0.8, 1.0, u))
			sts.append([Vector2(-0.2 * bl * u * u, y0 + bl * u * (1.0 - 0.05 * u)), w, 0.008 * (1.0 - 0.4 * u), 0.35 if u < 0.7 else 0.0])
		_blade(t, sts, STEEL))
	_in(k, "gold", xf, func(t: SurfaceTool):
		_bar(t, [[Vector3(-0.085, y0 - 0.012, 0), 0.012, 0.011], [Vector3(0, y0 - 0.012, 0), 0.018, 0.015], [Vector3(0.085, y0 - 0.012, 0), 0.012, 0.011]], BRASS, Vector3.UP)
		# the pommel hooks forward
		CP._tube(t, [Vector3(0, 0.05, 0), Vector3(0.0, 0.02, 0), Vector3(0.02, 0.0, 0), Vector3(0.045, 0.005, 0)], [0.016, 0.019, 0.02, 0.012], BRASS, 8))
	_grip(k, xf, 0.045, y0 - 0.024, 0.0145, Color(0.12, 0.25, 0.3))


# An axe: a bit on one side (or both), the haft through its eye.
static func g_axe(k: Dictionary, xf: Transform3D, L := 1.15, bit := 0.2, both := true, beard := 0.0) -> void:
	_haft(k, xf, 0.0, L, 0.021, 0.019, OAK)
	var hy := L - 0.1 - bit * 0.3
	_in(k, "polish", xf, func(t: SurfaceTool):
		for sx: float in ([1.0, -1.0] if both else [1.0]):
			var pts := [Vector2(0.0, 0.05), Vector2(sx * bit * 0.3, 0.045), Vector2(sx * bit * 0.78, bit * 0.66), Vector2(sx * bit * 0.95, bit * 0.36),
					Vector2(sx * bit, 0.0), Vector2(sx * bit * 0.95, -bit * (0.36 + beard * 0.5)), Vector2(sx * bit * 0.78, -bit * (0.66 + beard)),
					Vector2(sx * bit * 0.3, -0.045), Vector2(0.0, -0.05)]
			var moved := []
			for q: Vector2 in pts:
				moved.append(q + Vector2(0.0, hy))
			_wedge(t, moved, [0.02, 0.016, 0.0, 0.0, 0.0, 0.0, 0.0, 0.016, 0.02], STEEL, 0.011))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.sb(t, Vector3(0, hy, 0), Vector3(0.062, 0.12, 0.052), 0.012, IRON, Basis(), 2)
		if not both:
			P.sb(t, Vector3(-0.04, hy, 0), Vector3(0.03, 0.07, 0.04), 0.008, IRON, Basis(), 2)   # the poll
		P.lathe(t, [[0.024, 0.0, IRON_D], [0.026, 0.012], [0.0, 0.03]], Vector3(0, L - 0.004, 0), 10))
	_grip(k, xf, 0.04, 0.04 + L * 0.2, 0.0225)


static func g_warhammer(k: Dictionary, xf: Transform3D, L := 0.9) -> void:
	_haft(k, xf, 0.0, L - 0.02, 0.02, 0.018, OAK)
	var hy := L - 0.1
	_in(k, "polish", xf, func(t: SurfaceTool):
		# the hammer's face, four blunt teeth cut in it
		P.sb(t, Vector3(0.062, hy, 0), Vector3(0.07, 0.062, 0.062), 0.008, STEEL_D, Basis(), 2)
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_spike(t, Vector3(0.096, hy + q.x * 0.016, q.y * 0.016), Vector3.RIGHT, 0.014, 0.02, STEEL)
		# the beak behind it, and a spike on top
		_blade(t, [[Vector2(-0.03, hy), 0.02, 0.016], [Vector2(-0.1, hy - 0.012), 0.013, 0.01], [Vector2(-0.17, hy - 0.05), 0.0, 0.0]], STEEL, 0.05)
		_blade(t, [[Vector2(0, L - 0.05), 0.014, 0.014], [Vector2(0, L + 0.04), 0.009, 0.009], [Vector2(0, L + 0.1), 0.0, 0.0]], STEEL, 0.05))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.sb(t, Vector3(0, hy, 0), Vector3(0.06, 0.09, 0.056), 0.01, IRON, Basis(), 2)
		for sz: float in [-1.0, 1.0]:   # langets down the haft
			P.hbox(t, Vector3(0, hy - 0.16, sz * 0.02), Vector3(0.016, 0.24, 0.004), IRON))
	_grip(k, xf, 0.03, 0.22, 0.0215)


static func g_mace(k: Dictionary, xf: Transform3D, L := 0.75) -> void:
	_haft(k, xf, 0.0, L - 0.12, 0.019, 0.017, DARKWOOD)
	var hy := L - 0.1
	_in(k, "polish", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.018, hy - 0.11, STEEL_D], [0.03, hy - 0.1], [0.026, hy - 0.08], [0.03, hy + 0.07], [0.02, hy + 0.09], [0.0, hy + 0.1]], Vector3.ZERO, 12)
		for j in 7:   # seven flanges
			P.into(t, Transform3D(Basis(Vector3.UP, TAU * j / 7.0), Vector3.ZERO), func(tt: SurfaceTool):
				_wedge(tt, [Vector2(0.02, hy - 0.085), Vector2(0.062, hy - 0.05), Vector2(0.084, hy + 0.012), Vector2(0.056, hy + 0.06), Vector2(0.02, hy + 0.085)],
						[0.007, 0.004, 0.0015, 0.004, 0.007], STEEL, 0.006)))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0, 0.0, IRON], [0.024, 0.003], [0.027, 0.02], [0.02, 0.034]], Vector3.ZERO, 10))
	_grip(k, xf, 0.034, 0.2, 0.021)


# A ball of iron bristling with spikes, its middle at `at`.
static func _star_ball(k: Dictionary, xf: Transform3D, at: Vector3, r: float) -> void:
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.blob(t, at - Vector3(0, r, 0), Vector3(r, r, r), IRON_D, 0.0, 0.0, IRON, 9))
	_in(k, "polish", xf, func(t: SurfaceTool):
		_spike(t, at + Vector3(0, r * 0.93, 0), Vector3.UP, r * 0.3, r * 0.75, STEEL)
		for ring: Array in [[0.5, 6, 0.0], [-0.05, 7, 0.4], [-0.6, 5, 0.9]]:
			for j in int(ring[1]):
				var a := TAU * j / float(ring[1]) + float(ring[2])
				var d := Vector3(cos(a) * sqrt(1.0 - float(ring[0]) * float(ring[0])), ring[0], sin(a) * sqrt(1.0 - float(ring[0]) * float(ring[0])))
				_spike(t, at + d * r * 0.93, d, r * 0.3, r * 0.7, STEEL))


static func g_morningstar(k: Dictionary, xf: Transform3D, L := 0.8) -> void:
	_haft(k, xf, 0.0, L - 0.17, 0.02, 0.018, DARKWOOD)
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.022, L - 0.24, IRON], [0.026, L - 0.2], [0.022, L - 0.16]], Vector3.ZERO, 10)
		P.lathe(t, [[0.0, 0.0, IRON], [0.024, 0.003], [0.027, 0.02], [0.02, 0.034]], Vector3.ZERO, 10))
	_star_ball(k, xf, Vector3(0, L - 0.1, 0), 0.075)
	_grip(k, xf, 0.034, 0.22, 0.022)


static func g_flail(k: Dictionary, xf: Transform3D) -> void:
	_haft(k, xf, 0.0, 0.5, 0.021, 0.019, DARKWOOD)
	_grip(k, xf, 0.03, 0.2, 0.023)
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.023, 0.47, IRON], [0.027, 0.49], [0.02, 0.51], [0.0, 0.52]], Vector3.ZERO, 10)
		# the chain: links turned a quarter turn from each other, snaking off a little
		for i in 7:
			var c := Vector3(0.05 * sin(i * 0.9), 0.545 + i * 0.048, 0.0)
			var u := Vector3.RIGHT if i % 2 == 0 else Z
			var loop := P.arc(c, u * 0.62, Vector3.UP, 0.03, 0.0, TAU, 10)
			P.tube(t, loop, 0.0065, IRON, 6))
	_star_ball(k, xf, Vector3(0.05 * sin(6.3), 0.545 + 7 * 0.048 + 0.05, 0.0), 0.07)


static func g_club(k: Dictionary, xf: Transform3D, L := 0.85) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0, 0.0, OAK_D], [0.022, 0.0], [0.027, 0.02, OAK], [0.02, 0.06], [0.024, 0.3], [0.05, L * 0.62], [0.066, L * 0.86], [0.058, L * 0.97], [0.0, L, OAK_D]], Vector3.ZERO, 14))
	_in(k, "iron", xf, func(t: SurfaceTool):
		for i in 12:
			var y := L * (0.58 + 0.36 * CP._h(i * 3.1))
			var a := TAU * CP._h(i * 7.7) + i
			var r := lerpf(0.046, 0.064, clampf((y - L * 0.58) / (L * 0.3), 0.0, 1.0))
			var d := Vector3(cos(a), 0.1, sin(a)).normalized()
			_spike(t, Vector3(cos(a) * r * 0.9, y, sin(a) * r * 0.9), d, 0.012, 0.045, IRON))
	_grip(k, xf, 0.06, 0.26, 0.024)


# A pole: the shaft, a butt cap, and langets under the head.
static func _pole(k: Dictionary, xf: Transform3D, L: float, col := ASH, r := 0.018) -> void:
	_haft(k, xf, 0.02, L, r * 1.05, r, col)
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0, 0.0, IRON], [r * 0.7, 0.004], [r * 1.25, 0.03], [r * 1.25, 0.07]], Vector3.ZERO, 10)
		for sz: float in [-1.0, 1.0]:
			P.hbox(t, Vector3(0, L - 0.22, sz * (r + 0.001)), Vector3(0.014, 0.4, 0.004), IRON))


static func g_spear(k: Dictionary, xf: Transform3D, L := 2.05) -> void:
	var s := L - 0.36
	_pole(k, xf, s + 0.04, ASH, 0.016)
	_in(k, "polish", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.021, s - 0.02, STEEL_D], [0.02, s + 0.02], [0.012, s + 0.1]], Vector3.ZERO, 10)
		_blade(t, [[Vector2(0, s + 0.07), 0.012, 0.009], [Vector2(0, s + 0.15), 0.036, 0.007], [Vector2(0, s + 0.26), 0.022, 0.005], [Vector2(0, L), 0.0, 0.0]], STEEL, 0.06))


static func g_lance(k: Dictionary, xf: Transform3D, L := 3.15) -> void:
	_in(k, "paint", xf, func(t: SurfaceTool):
		var red := Color(0.72, 0.1, 0.1)
		var white := Color(0.93, 0.91, 0.85)
		var prof := [[0.0, 0.0, red], [0.03, 0.0], [0.042, 0.04], [0.05, 0.22], [0.026, 0.3, LEATHER], [0.024, 0.52]]
		var n := 10
		for i in n + 1:   # the painted shaft, in bands, tapering to the tip
			var y := lerpf(0.86, L - 0.12, float(i) / n)
			prof.append([lerpf(0.05, 0.017, float(i) / n), y, red if i % 2 == 0 else white])
		P.lathe(t, prof, Vector3.ZERO, 14))
	_in(k, "polish", xf, func(t: SurfaceTool):
		# the vamplate (a steel cone guarding the hand) and the blunted coronel at the tip
		P.lathe(t, [[0.03, 0.5, STEEL_D], [0.16, 0.58, STEEL], [0.15, 0.6], [0.052, 0.86], [0.03, 0.86, STEEL_D], [0.03, 0.56]], Vector3.ZERO, 22)
		P.lathe(t, [[0.019, L - 0.13, STEEL], [0.026, L - 0.06], [0.03, L - 0.03], [0.0, L - 0.035]], Vector3.ZERO, 10)
		for j in 3:
			var a := TAU * j / 3.0
			_spike(t, Vector3(cos(a) * 0.02, L - 0.035, sin(a) * 0.02), Vector3(cos(a) * 0.25, 1.0, sin(a) * 0.25), 0.009, 0.035, STEEL))


static func g_poleaxe(k: Dictionary, xf: Transform3D, L := 1.9) -> void:
	var s := L - 0.3
	_pole(k, xf, s + 0.05, OAK, 0.019)
	_in(k, "polish", xf, func(t: SurfaceTool):
		_wedge(t, [Vector2(0.0, s + 0.05), Vector2(0.06, s + 0.045), Vector2(0.15, s + 0.11), Vector2(0.18, s), Vector2(0.15, s - 0.11), Vector2(0.06, s - 0.045), Vector2(0.0, s - 0.05)],
				[0.018, 0.014, 0.0, 0.0, 0.0, 0.014, 0.018], STEEL, 0.01)
		P.sb(t, Vector3(-0.06, s, 0), Vector3(0.07, 0.06, 0.055), 0.008, STEEL_D, Basis(), 2)
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_spike(t, Vector3(-0.094, s + q.x * 0.015, q.y * 0.014), Vector3.LEFT, 0.013, 0.02, STEEL)
		_blade(t, [[Vector2(0, s + 0.04), 0.013, 0.013], [Vector2(0, s + 0.18), 0.01, 0.01], [Vector2(0, L), 0.0, 0.0]], STEEL, 0.05))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.sb(t, Vector3(0, s, 0), Vector3(0.062, 0.11, 0.054), 0.01, IRON, Basis(), 2)
		P.lathe(t, [[0.02, s - 0.5, IRON], [0.06, s - 0.495], [0.06, s - 0.485], [0.02, s - 0.48]], Vector3.ZERO, 14))   # the rondel


static func g_halberd(k: Dictionary, xf: Transform3D, L := 2.15) -> void:
	var s := L - 0.45
	_pole(k, xf, s + 0.06, ASH, 0.019)
	_in(k, "polish", xf, func(t: SurfaceTool):
		# a broad crescent blade, a hooked fluke behind it, a long spike above
		_wedge(t, [Vector2(0.0, s + 0.07), Vector2(0.07, s + 0.06), Vector2(0.17, s + 0.2), Vector2(0.23, s + 0.08), Vector2(0.245, s - 0.02), Vector2(0.22, s - 0.12),
				Vector2(0.15, s - 0.2), Vector2(0.07, s - 0.07), Vector2(0.0, s - 0.08)], [0.016, 0.013, 0.0, 0.0, 0.0, 0.0, 0.0, 0.013, 0.016], STEEL, 0.01)
		_blade(t, [[Vector2(-0.02, s + 0.02), 0.03, 0.012], [Vector2(-0.1, s + 0.0), 0.02, 0.008], [Vector2(-0.16, s - 0.05), 0.012, 0.006], [Vector2(-0.17, s - 0.12), 0.0, 0.0]], STEEL, 0.06)
		_blade(t, [[Vector2(0, s + 0.05), 0.018, 0.012], [Vector2(0, s + 0.2), 0.014, 0.009], [Vector2(0, L), 0.0, 0.0]], STEEL, 0.05))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.sb(t, Vector3(0, s, 0), Vector3(0.062, 0.17, 0.054), 0.01, IRON, Basis(), 2))


static func g_pitchfork(k: Dictionary, xf: Transform3D, L := 1.75) -> void:
	var s := L - 0.42
	_haft(k, xf, 0.0, s + 0.04, 0.02, 0.018, DARKWOOD)
	_in(k, "gold", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.021, s - 0.06, BRASS], [0.027, s - 0.04], [0.022, s - 0.02], [0.027, s], [0.021, s + 0.03]], Vector3.ZERO, 12)
		P.lathe(t, [[0.0, 0.0, BRASS], [0.02, 0.004], [0.026, 0.03], [0.02, 0.05]], Vector3.ZERO, 10))
	_in(k, "iron", xf, func(t: SurfaceTool):
		var red := Color(0.5, 0.06, 0.05)
		CP._tube(t, [Vector3(0, s + 0.02, 0), Vector3(0, s + 0.3, 0), Vector3(0, L - 0.07, 0)], [0.018, 0.014, 0.011], IRON_D, 8)
		for sx: float in [-1.0, 1.0]:
			CP._tube(t, [Vector3(0, s + 0.05, 0), Vector3(sx * 0.07, s + 0.085, 0), Vector3(sx * 0.125, s + 0.15, 0), Vector3(sx * 0.14, s + 0.26, 0), Vector3(sx * 0.13, L - 0.12, 0)],
					[0.016, 0.015, 0.014, 0.012, 0.01], IRON_D, 8)
			_spike(t, Vector3(sx * 0.13, L - 0.125, 0), Vector3(-sx * 0.05, 1, 0), 0.018, 0.09, red)
		_spike(t, Vector3(0, L - 0.075, 0), Vector3.UP, 0.02, 0.1, red))


static func g_scythe(k: Dictionary, xf: Transform3D, L := 1.65) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		var pts := []
		var radii := []
		for i in 11:
			var u := i / 10.0
			pts.append(Vector3(0.07 * sin(u * 5.0) * (1.0 - u), L * u, 0.0))
			radii.append(lerpf(0.021, 0.017, u))
		CP._tube(t, pts, radii, ASH, 10)
		for hy: float in [L * 0.36, L * 0.62]:   # the two handles
			var hx := 0.07 * sin(hy / L * 5.0) * (1.0 - hy / L)
			CP._tube(t, [Vector3(hx, hy, 0), Vector3(hx + 0.07, hy + 0.01, 0), Vector3(hx + 0.09, hy + 0.09, 0)], [0.015, 0.015, 0.017], OAK, 8))
	_in(k, "polish", xf, func(t: SurfaceTool):
		var sts := []
		for u: float in [0.0, 0.15, 0.35, 0.55, 0.75, 0.9, 1.0]:
			sts.append([Vector2(0.02 + 0.74 * u, L - 0.03 - 0.3 * u * u), 0.05 * (1.0 - 0.5 * u) * (1.0 - smoothstep(0.85, 1.0, u)), 0.006 * (1.0 - 0.5 * u)])
		_blade(t, sts, STEEL, 0.12))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.02, L - 0.09, IRON], [0.025, L - 0.07], [0.025, L - 0.01], [0.0, L]], Vector3.ZERO, 10))


static func g_longbow(k: Dictionary, xf: Transform3D, L := 1.8) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		var pts := []
		var radii := []
		for i in 21:
			var a := lerpf(-1.0, 1.0, i / 20.0)
			pts.append(Vector3(0.23 * (1.0 - a * a), L * 0.5 + a * L * 0.5, 0.0))
			radii.append(lerpf(0.017, 0.007, absf(a)))
		CP._tube(t, pts, radii, Color(0.62, 0.42, 0.22), 10))
	_in(k, "cloth", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.019, -0.075, LEATHER], [0.021, -0.07], [0.021, 0.07], [0.019, 0.075]], Vector3(0.23, L * 0.5, 0), 10)
		P.tube(t, [Vector3(0.004, 0.012, 0), Vector3(0.004, L - 0.012, 0)], 0.0028, Color(0.9, 0.86, 0.74), 6)   # the string
		for y: float in [0.012, L - 0.012]:
			P.lathe(t, [[0.009, -0.012, Color(0.2, 0.17, 0.14)], [0.011, 0.0], [0.006, 0.014]], Vector3(0.0035, y, 0), 8))   # horn nocks


# An arrow standing on its head: L long, fletched at the top.
static func g_arrow(k: Dictionary, xf: Transform3D, L := 0.7, col := Color(0.8, 0.15, 0.12)) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		P.tube(t, [Vector3(0, 0.03, 0), Vector3(0, L, 0)], 0.0055, ASH, 6))
	_in(k, "polish", xf, func(t: SurfaceTool):
		_blade(t, [[Vector2(0, 0.045), 0.011, 0.004], [Vector2(0, 0.03), 0.014, 0.005], [Vector2(0, 0.0), 0.0, 0.0]], STEEL, 0.05))
	_in(k, "flat", xf, func(t: SurfaceTool):
		for j in 3:
			P.into(t, Transform3D(Basis(Vector3.UP, TAU * j / 3.0), Vector3.ZERO), func(tt: SurfaceTool):
				var pts := [Vector3(0.005, L - 0.14, 0), Vector3(0.03, L - 0.12, 0), Vector3(0.03, L - 0.04, 0), Vector3(0.005, L - 0.015, 0)]
				P.grp(tt)
				CP._quad(tt, pts[0], pts[1], pts[2], pts[3], col if j == 0 else Color(0.93, 0.9, 0.82), Z)
				P.grp0(tt)))


# A crossbow as it lies: the tiller along z (the bow end at -z), the steel bow across.
static func g_crossbow(k: Dictionary, xf: Transform3D) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		_bar(t, [[Vector3(0, 0.085, 0.42), 0.03, 0.05], [Vector3(0, 0.09, 0.2), 0.026, 0.038], [Vector3(0, 0.1, -0.1), 0.024, 0.028], [Vector3(0, 0.105, -0.4), 0.022, 0.024]], OAK)
		P.sb(t, Vector3(0, 0.134, 0.06), Vector3(0.05, 0.02, 0.07), 0.006, Color(0.9, 0.86, 0.74), Basis(), 2))   # the bone nut
	_in(k, "polish", xf, func(t: SurfaceTool):
		var pts := []
		var radii := []
		for i in 13:
			var a := lerpf(-1.0, 1.0, i / 12.0)
			pts.append(Vector3(a * 0.42, 0.105, -0.39 + 0.12 * a * a))
			radii.append(lerpf(0.016, 0.008, absf(a)))
		CP._tube(t, pts, radii, STEEL_D, 8))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.tube(t, P.arc(Vector3(0, 0.105, -0.44), Vector3.RIGHT, Vector3(0, 0, -1), 0.055, 0.0, PI, 8), 0.007, IRON, 6)   # the stirrup
		_bar(t, [[Vector3(0, 0.05, 0.02), 0.006, 0.006], [Vector3(0, 0.02, 0.16), 0.006, 0.005], [Vector3(0, 0.018, 0.34), 0.005, 0.004]], IRON)   # the trigger
		P.hbox(t, Vector3(0, 0.106, -0.38), Vector3(0.07, 0.05, 0.03), IRON))
	_in(k, "cloth", xf, func(t: SurfaceTool):
		P.tube(t, [Vector3(-0.42, 0.108, -0.27), Vector3(0, 0.125, 0.045), Vector3(0.42, 0.108, -0.27)], 0.003, Color(0.9, 0.86, 0.74), 6))   # spanned
	g_arrow(k, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.135, -0.5)), 0.5)


static func g_quiver(k: Dictionary, xf: Transform3D) -> void:
	_in(k, "cloth", xf, func(t: SurfaceTool):
		var tan := Color(0.5, 0.3, 0.16)
		P.lathe(t, [[0.0, 0.0, tan.darkened(0.2)], [0.075, 0.0], [0.085, 0.015, tan], [0.092, 0.3], [0.1, 0.58], [0.105, 0.6, LEATHER], [0.105, 0.64], [0.095, 0.64], [0.09, 0.3, tan.darkened(0.4)], [0.0, 0.3]], Vector3.ZERO, 16)
		P.lathe(t, [[0.09, 0.1, LEATHER], [0.094, 0.105], [0.094, 0.14], [0.09, 0.145]], Vector3.ZERO, 16)
		P.tube(t, P.arc(Vector3(0.1, 0.36, 0), Vector3.UP, Vector3.RIGHT, 0.26, -0.95, 0.95, 8), 0.011, LEATHER, 6))   # the strap
	for i in 8:
		var a := TAU * i / 8.0 + 0.3
		var r := 0.05 if i % 2 == 0 else 0.022
		var lean := Vector3(cos(a) * 0.09, 1.0, sin(a) * 0.09)
		var at := Vector3(cos(a) * r, 0.14, sin(a) * r)
		var b := _aim(lean, at).basis * Basis(Vector3.UP, i * 1.3)
		g_arrow(k, xf * Transform3D(b, at), 0.7 + 0.04 * CP._h(i * 2.3), [Color(0.8, 0.15, 0.12), Color(0.15, 0.35, 0.7), Color(0.2, 0.5, 0.25)][i % 3])


# A round shield lying face up: painted boards, an iron rim and boss.
static func g_shield_round(k: Dictionary, xf: Transform3D, r := 0.42) -> void:
	_in(k, "paint", xf, func(t: SurfaceTool):
		var red := Color(0.62, 0.12, 0.1)
		var cream := Color(0.9, 0.85, 0.7)
		P.lathe(t, [[r * 0.97, 0.03, red], [r * 0.72, 0.06, cream], [r * 0.6, 0.072, red], [r * 0.28, 0.095]], Vector3.ZERO, 30))
	_in(k, "wood", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0, 0.03, OAK_D], [r * 0.2, 0.035], [r * 0.95, 0.0]], Vector3.ZERO, 30)
		for j in 5:   # the seams between its boards
			P.hbox(t, Vector3((j - 2) * r * 0.36 + 0.03, 0.062 - absf(j - 2) * 0.012, 0), Vector3(0.006, 0.003, r * (1.7 - 0.3 * absf(j - 2))), red_dark()))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.lathe(t, [[r * 0.95, 0.0, IRON], [r, 0.012], [r, 0.03], [r * 0.955, 0.038], [r * 0.94, 0.03]], Vector3.ZERO, 30)
		P.lathe(t, [[r * 0.3, 0.092, IRON], [r * 0.27, 0.105, IRON.lightened(0.1)], [r * 0.16, 0.14], [0.0, 0.152]], Vector3.ZERO, 16)
		for j in 10:
			var a := TAU * j / 10.0
			P.lathe(t, [[0.012, 0.0, IRON_D], [0.008, 0.008], [0.0, 0.011]], Vector3(cos(a) * r * 0.85, 0.045, sin(a) * r * 0.85), 6))


static func red_dark() -> Color:
	return Color(0.3, 0.07, 0.06)


# A knight's shield lying face up, its point toward +z: a curved face in two colours, a steel rim, a lion-less
# plain chevron (keep it nobody's arms).
static func g_shield_heater(k: Dictionary, xf: Transform3D, w := 0.66, h := 0.86) -> void:
	var outline := []
	var half := [Vector2(0.0, -h * 0.5), Vector2(w * 0.46, -h * 0.5), Vector2(w * 0.5, -h * 0.44)]
	for j in 9:
		var a := PI * 0.5 * j / 8.0
		half.append(Vector2(w * 0.5 * cos(a), -h * 0.1 + h * 0.6 * sin(a)))
	outline = half.duplicate()
	for j in range(half.size() - 2, 0, -1):
		outline.append(Vector2(-half[j].x, half[j].y))
	var flat := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.05, 0))   # (xy outline -> lying, its face up)
	_in(k, "paint", xf * flat, func(t: SurfaceTool):
		var th := []
		for q in outline:
			th.append(0.022)
		_wedge(t, outline, th, Color(0.16, 0.3, 0.62), 0.05)
		# a white chevron laid on it
		for sx: float in [-1.0, 1.0]:
			_bar(t, [[Vector3(sx * w * 0.44, -h * 0.02, -0.03), 0.04, 0.004], [Vector3(sx * w * 0.2, -h * 0.14, -0.043), 0.04, 0.004], [Vector3(0.0, -h * 0.25, -0.053), 0.04, 0.004]], Color(0.92, 0.9, 0.84), Vector3.UP))
	_in(k, "polish", xf * flat, func(t: SurfaceTool):
		for j in outline.size():
			var a: Vector2 = outline[j]
			var b: Vector2 = outline[(j + 1) % outline.size()]
			P.tube(t, [Vector3(a.x, a.y, 0.0), Vector3(b.x, b.y, 0.0)], 0.024, STEEL_D, 6))


# ---------------------------------------------------------------- the rack, the target, the catapult's shot

# A stout oak rack: two end frames on long feet, a pegged top rail to lean things against, a lipped shelf for
# their butts. 1.2 wide, 1.44 high, 0.76 deep (the KayKit rack's size).
static func g_rack(k: Dictionary, xf: Transform3D) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		for sx: float in [-1.0, 1.0]:
			var x := sx * 0.55
			P.sb(t, Vector3(x, 0.72, -0.26), Vector3(0.1, 1.44, 0.1), 0.014, OAK, Basis(), 2)
			P.sb(t, Vector3(x, 0.045, 0.0), Vector3(0.11, 0.09, 0.76), 0.016, OAK_D, Basis(), 2)
			P.sb(t, Vector3(x, 0.32, 0.28), Vector3(0.09, 0.48, 0.09), 0.012, OAK, Basis(), 2)
			_bar(t, [[Vector3(x, 0.52, 0.27), 0.036, 0.03], [Vector3(x, 1.06, -0.22), 0.036, 0.03]], OAK.lightened(0.05))
			P.sb(t, Vector3(x, 0.19, 0.01), Vector3(0.07, 0.07, 0.5), 0.01, OAK_D, Basis(), 2)
		P.sb(t, Vector3(0, 1.3, -0.26), Vector3(1.2, 0.11, 0.075), 0.014, OAK.lightened(0.04), Basis(), 2)
		P.sb(t, Vector3(0, 0.78, -0.26), Vector3(1.02, 0.08, 0.055), 0.012, OAK, Basis(), 2)
		P.sb(t, Vector3(0, 0.245, 0.03), Vector3(1.0, 0.045, 0.44), 0.01, OAK.lightened(0.06), Basis(), 2)
		P.sb(t, Vector3(0, 0.29, 0.245), Vector3(1.0, 0.07, 0.04), 0.01, OAK_D, Basis(), 2)
		for j in 6:   # pegs along the top rail: a weapon leans between each two
			P.tube(t, [Vector3(-0.5 + j * 0.2, 1.3, -0.24), Vector3(-0.5 + j * 0.2, 1.31, -0.13)], 0.016, OAK_D, 8))
	_in(k, "iron", xf, func(t: SurfaceTool):
		for sx: float in [-1.0, 1.0]:
			for y: float in [1.3, 0.78]:   # the nails that hold the rails
				P.into(t, _aim(Z, Vector3(sx * 0.55, y, -0.211)), func(tt: SurfaceTool):
					P.lathe(tt, [[0.016, 0.0, IRON_D], [0.011, 0.008], [0.0, 0.012]], Vector3.ZERO, 8))
			P.into(t, _aim(Z, Vector3(sx * 0.55, 0.3, 0.326)), func(tt: SurfaceTool):
				P.lathe(tt, [[0.016, 0.0, IRON_D], [0.011, 0.008], [0.0, 0.012]], Vector3.ZERO, 8)))


# The same rack with five weapons leant in it, butts on the shelf.
static func g_rack_armed(k: Dictionary, xf: Transform3D) -> void:
	g_rack(k, xf)
	var lean := Vector3(0.0, 1.03, -0.4)
	var slots := [-0.4, -0.2, 0.0, 0.2, 0.4]
	var at := func(i: int, turn: float) -> Transform3D:
		var b := _aim(lean, Vector3.ZERO).basis
		# (its flat faces forward: _aim's x is across the rack)
		b = Basis(Vector3.RIGHT, b.y, Vector3.RIGHT.cross(b.y)) * Basis(Vector3.UP, turn)
		return xf * Transform3D(b, Vector3(slots[i], 0.27, 0.19))
	g_sword(k, at.call(0, 0.0), 1.25, 0.2, 0.03, 0.24)
	g_axe(k, at.call(1, 0.25), 1.15, 0.17)
	g_spear(k, at.call(2, 0.0), 1.6)
	g_mace(k, at.call(3, 0.3), 1.12)
	g_sword(k, at.call(4, 0.0), 1.05, 0.15, 0.03, 0.2, "gold")


# A straw archery boss on a three-legged easel, its face painted in rings, three arrows in it.
static func g_target(k: Dictionary, xf: Transform3D) -> void:
	var tilt := 0.2
	var face := xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - tilt), Vector3(0, 1.02, 0.19))   # (the boss's own up: out of its face)
	_in(k, "straw", face, func(t: SurfaceTool):
		var prof := [[0.0, -0.11, STRAW.darkened(0.2)]]
		for j in 6:   # coils of rope-bound straw showing on the back, then round the rim
			prof.append([0.1 + j * 0.1, -0.11 - 0.012 * (j % 2), STRAW.darkened(0.12 + 0.05 * (j % 2))])
		for j in 6:
			prof.append([0.62 if j % 2 == 0 else 0.6, -0.1 + j * 0.04, STRAW.darkened(0.06 * (j % 2))])
		prof.append([0.6, 0.11])
		P.lathe(t, prof, Vector3.ZERO, 36))
	_in(k, "cloth", face, func(t: SurfaceTool):
		P.lathe(t, [[0.6, 0.11, Color(0.93, 0.91, 0.85)], [0.48, 0.112, Color(0.1, 0.1, 0.11)], [0.36, 0.114, Color(0.16, 0.4, 0.72)], [0.24, 0.116, Color(0.78, 0.13, 0.1)],
				[0.12, 0.118, Color(0.95, 0.78, 0.2)], [0.0, 0.12]], Vector3.ZERO, 36))
	_in(k, "wood", xf, func(t: SurfaceTool):
		for sx: float in [-1.0, 1.0]:
			P.tube(t, [Vector3(sx * 0.52, 0.0, 0.3), Vector3(sx * 0.07, 1.78, -0.08)], 0.03, OAK, 10)
			P.tube(t, [Vector3(sx * 0.4, 0.44, 0.19), Vector3(sx * 0.4, 0.4, 0.42)], 0.02, OAK_D, 8)   # the pegs it sits on
		P.tube(t, [Vector3(0, 0.0, -0.42), Vector3(0, 1.74, -0.1)], 0.03, OAK_D, 10)
		P.tube(t, [Vector3(-0.42, 0.36, 0.22), Vector3(0.42, 0.36, 0.22)], 0.022, OAK, 8))
	_in(k, "cloth", xf, func(t: SurfaceTool):
		for j in 4:   # the lashing at the top
			P.tube(t, P.arc(Vector3(0, 1.66 + j * 0.022, -0.09), Vector3.RIGHT, Z, 0.085 - j * 0.004, 0.0, TAU, 10), 0.009, Color(0.78, 0.7, 0.52), 5))
	for e: Array in [[Vector2(0.03, 0.02), Vector3(0.1, 1, 0.05)], [Vector2(-0.2, 0.17), Vector3(-0.12, 1, 0.1)], [Vector2(0.3, -0.26), Vector3(0.05, 1, -0.14)]]:
		var hit: Vector3 = face * Vector3((e[0] as Vector2).x, 0.1, (e[0] as Vector2).y)
		var dir: Vector3 = (face.basis * (e[1] as Vector3)).normalized()
		g_arrow(k, _aim(dir, hit), 0.5)


# A catapult's shot: a boulder knocked roughly round, its flats where the mason's hammer took pieces off.
static func g_boulder(k: Dictionary, xf: Transform3D, r := 0.64) -> void:
	_in(k, "stone", xf, func(t: SurfaceTool):
		var cuts := []
		for i in 16:
			cuts.append([CP._h(i * 1.7 + 0.2) * 2.0 - 1.0, CP._h(i * 5.3 + 1.1) * TAU, r * (0.86 + 0.1 * CP._h(i * 9.1))])
		var lat := 16
		var lon := 28
		var pt := func(i: int, j: int) -> Vector3:
			var th := PI * i / lat
			var a := TAU * (j % lon) / lon
			var d := Basis(Vector3.RIGHT, 2.0) * Vector3(sin(th) * cos(a), cos(th), sin(th) * sin(a))   # (its poles turned out of sight)
			var p := d * r * (1.0 + 0.05 * sin(a * 3.0 + th * 4.0) + 0.035 * sin(a * 7.0 - th * 5.0 + 1.3))
			for c: Array in cuts:
				var s := sqrt(1.0 - float(c[0]) * float(c[0]))
				var nn := Vector3(s * cos(float(c[1])), c[0], s * sin(float(c[1])))
				var over := p.dot(nn) - float(c[2])
				if over > 0.0:
					p -= nn * over
			return p + Vector3(0, r, 0)
		for i in lat:
			for j in lon:
				var v00: Vector3 = pt.call(i, j)
				var v01: Vector3 = pt.call(i, j + 1)
				var v10: Vector3 = pt.call(i + 1, j)
				var v11: Vector3 = pt.call(i + 1, j + 1)
				var tone := Color(0.56, 0.54, 0.5).lerp(Color(0.4, 0.39, 0.37), CP._h(i * 13.0 + j * 7.0) * 0.8)
				var out := (v00 + v11) * 0.5 - Vector3(0, r, 0)
				if i == 0:
					CP._tri(t, v00, v10, v11, tone, out)
				elif i == lat - 1:
					CP._tri(t, v00, v10, v01, tone, out)
				else:
					CP._quad(t, v00, v10, v11, v01, tone, out))


# ---------------------------------------------------------------- giant cutlery

# A table-knife sort of handle from y0 up to its neck at y1: flat, waisted, a rounded end.
static func _handle(t: SurfaceTool, y1: float, col := SILVER, w := 0.042) -> void:
	_bar(t, [[Vector3(0, 0.0, 0), 0.0, 0.0], [Vector3(0, 0.012, 0), w * 0.62, 0.008], [Vector3(0, 0.05, 0), w, 0.011], [Vector3(0, 0.16, 0), w * 0.92, 0.011],
			[Vector3(0, y1 * 0.7, 0), w * 0.48, 0.009], [Vector3(0, y1, 0), w * 0.36, 0.008]], col)
	# a pressed line round the fat end
	_bar(t, [[Vector3(0, 0.035, 0.0105), w * 0.7, 0.0015], [Vector3(0, 0.15, 0.0105), w * 0.62, 0.0015]], col.darkened(0.12))


static func g_fork(k: Dictionary, xf: Transform3D, L := 1.0) -> void:
	_in(k, "silver", xf, func(t: SurfaceTool):
		_handle(t, L * 0.56)
		_bar(t, [[Vector3(0, L * 0.56, 0), 0.015, 0.008], [Vector3(0, L * 0.64, 0.03), 0.02, 0.008], [Vector3(0, L * 0.7, 0.036), 0.062, 0.007], [Vector3(0, L * 0.76, 0.03), 0.066, 0.006]], SILVER)
		for j in 4:
			var x := (j - 1.5) * 0.037
			_bar(t, [[Vector3(x, L * 0.75, 0.031), 0.0125, 0.006], [Vector3(x, L * 0.9, 0.018), 0.011, 0.005], [Vector3(x, L * 0.985, 0.03), 0.006, 0.0035], [Vector3(x, L, 0.034), 0.0, 0.0]], SILVER))


static func g_spoon(k: Dictionary, xf: Transform3D, L := 1.0) -> void:
	_in(k, "silver", xf, func(t: SurfaceTool):
		_handle(t, L * 0.6)
		_bar(t, [[Vector3(0, L * 0.6, 0), 0.015, 0.008], [Vector3(0, L * 0.68, 0.028), 0.017, 0.007], [Vector3(0, L * 0.73, 0.04), 0.024, 0.006]], SILVER)
		# the bowl: a shell, hollow side up (+z)
		P.into(t, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, L * 0.86, 0.045)), func(tt: SurfaceTool):
			P.lathe(tt, [[0.0, -0.05, SILVER.darkened(0.06)], [0.05, -0.043], [0.086, -0.02], [0.098, 0.0], [0.094, 0.002, SILVER], [0.08, -0.016], [0.045, -0.036], [0.0, -0.042]],
					Vector3.ZERO, 22, Vector2(1.0, 1.42))))


static func g_table_knife(k: Dictionary, xf: Transform3D, L := 1.08) -> void:
	_in(k, "silver", xf, func(t: SurfaceTool):
		_handle(t, L * 0.44, SILVER, 0.036)
		P.lathe(t, [[0.016, L * 0.43, SILVER.darkened(0.08)], [0.022, L * 0.445], [0.016, L * 0.46]], Vector3.ZERO, 10, Vector2(1.0, 0.6))
		_blade(t, [[Vector2(0.004, L * 0.455), 0.03, 0.006], [Vector2(0.008, L * 0.7), 0.04, 0.005], [Vector2(0.006, L * 0.9), 0.04, 0.004], [Vector2(-0.004, L * 0.975), 0.026, 0.003],
				[Vector2(-0.016, L), 0.0, 0.0]], SILVER, 0.55))


static func g_spatula(k: Dictionary, xf: Transform3D, L := 1.0) -> void:
	_in(k, "silver", xf, func(t: SurfaceTool):
		_handle(t, L * 0.5)
		_bar(t, [[Vector3(0, L * 0.5, 0), 0.015, 0.008], [Vector3(0, L * 0.58, 0.04), 0.017, 0.007], [Vector3(0, L * 0.63, 0.05), 0.03, 0.006]], SILVER)
		# a pointed blade, one edge scalloped
		var pts := [Vector2(-0.03, L * 0.62), Vector2(0.03, L * 0.62), Vector2(0.12, L * 0.7)]
		var th := [0.005, 0.005, 0.003]
		for j in 7:
			pts.append(Vector2(0.13 - j * 0.02 + (0.008 if j % 2 == 0 else 0.0), L * 0.74 + j * L * 0.036))
			th.append(0.0015)
		pts.append(Vector2(0.0, L))
		th.append(0.0)
		pts.append(Vector2(-0.12, L * 0.72))
		th.append(0.003)
		P.into(t, Transform3D(Basis(), Vector3(0, 0, 0.05)), func(tt: SurfaceTool):
			_wedge(tt, pts, th, SILVER, 0.005)))


# A ladle as it lies: its bowl on the table, mouth up, the handle rising away along -x to a hooked end.
static func g_ladle(k: Dictionary, xf: Transform3D) -> void:
	_in(k, "silver", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0, 0.0, SILVER.darkened(0.06)], [0.09, 0.012], [0.15, 0.07], [0.17, 0.15], [0.175, 0.17], [0.165, 0.172, SILVER], [0.16, 0.15], [0.14, 0.075], [0.085, 0.022], [0.0, 0.012]], Vector3.ZERO, 30)
		var side := Vector3(0, 0, 1)
		_bar(t, [[Vector3(-0.16, 0.16, 0), 0.02, 0.007], [Vector3(-0.24, 0.24, 0), 0.016, 0.007], [Vector3(-0.5, 0.36, 0), 0.02, 0.008], [Vector3(-0.74, 0.44, 0), 0.03, 0.009],
				[Vector3(-0.8, 0.455, 0), 0.03, 0.008], [Vector3(-0.83, 0.43, 0), 0.022, 0.007], [Vector3(-0.82, 0.395, 0), 0.0, 0.0]], SILVER, side))


# ---------------------------------------------------------------- firework rockets

# A cardboard tube painted in a pattern: colour(u round it 0..1, v up it 0..1).
static func _painted(t: SurfaceTool, r: float, y0: float, y1: float, colour: Callable, rows := 24, n := 40) -> void:
	P.grp(t)
	for i in rows:
		for j in n:
			var a0 := TAU * j / n
			var a1 := TAU * (j + 1) / n
			var ya := lerpf(y0, y1, float(i) / rows)
			var yb := lerpf(y0, y1, float(i + 1) / rows)
			var col: Color = colour.call((j + 0.5) / n, (i + 0.5) / rows)
			CP._quad(t, Vector3(cos(a0) * r, ya, sin(a0) * r), Vector3(cos(a0) * r, yb, sin(a0) * r), Vector3(cos(a1) * r, yb, sin(a1) * r), Vector3(cos(a1) * r, ya, sin(a1) * r),
					col, Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5)))
	P.grp0(t)


# Something flat stuck on a tube of radius r at height y, facing out at angle a: outline in its own xy.
static func _sticker(t: SurfaceTool, r: float, y: float, a: float, pts: Array, col: Color) -> void:
	var out := Vector3(cos(a), 0, sin(a))
	var xfm := Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), out * (r + 0.0015) + Vector3(0, y, 0))
	var th := []
	for q in pts:
		th.append(0.002)
	P.into(t, xfm, func(tt: SurfaceTool):
		_wedge(tt, pts, th, col, 0.003))


static func _star_pts(r: float) -> Array:
	var out := []
	for i in 10:
		var a := TAU * i / 10.0
		out.append(Vector2(sin(a), cos(a)) * (r if i % 2 == 0 else r * 0.42))
	return out


static func _heart_pts(r: float) -> Array:
	var out := []
	for i in 18:
		var a := TAU * i / 18.0
		out.append(Vector2(pow(sin(a), 3.0), (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 16.0 + 0.1) * r)
	return out


# One rocket standing on its fins: a painted tube r across and h tall, a nose, a nozzle, a fuse, a stick up
# its side. spec: cols [a, b, trim], paint ("spiral", "bands", "checks", "zigzag", "flames", "plain"),
# nose ("cone", "ogive", "ball"), stuck-on shapes ("stars", "hearts"), fins (3 or 4), extra ("halo", "horns",
# "boosters").
static func g_rocket(k: Dictionary, xf: Transform3D, spec: Dictionary) -> void:
	var r: float = spec.get("r", 0.085)
	var h: float = spec.get("h", 0.55)
	var cols: Array = spec["cols"]
	var ca: Color = cols[0]
	var cb: Color = cols[1]
	var trim: Color = cols[2]
	var y0 := 0.14 * (r / 0.085)
	var y1 := y0 + h
	var paint: String = spec.get("paint", "spiral")
	_in(k, "paint", xf, func(t: SurfaceTool):
		_painted(t, r, y0, y1, func(u: float, v: float) -> Color:
			match paint:
				"spiral": return ca if fposmod(u * 4.0 + v * 2.0, 1.0) < 0.5 else cb
				"bands": return ca if fposmod(v * 4.0, 1.0) < 0.5 else cb
				"checks": return ca if (int(u * 8.0) + int(v * 7.0)) % 2 == 0 else cb
				"zigzag": return ca if fposmod(v * 4.0 + absf(fposmod(u * 6.0, 1.0) - 0.5) * 0.9, 1.0) < 0.5 else cb
				"flames": return cb if v < 0.34 + 0.2 * absf(sin(u * TAU * 3.0)) + 0.1 * sin(u * TAU * 7.0) else ca
			return ca)
		# a band top and bottom, the nose
		for y: float in [y0, y1 - 0.03]:
			P.lathe(t, [[r + 0.001, y, trim], [r + 0.005, y + 0.004], [r + 0.005, y + 0.026], [r + 0.001, y + 0.03]], Vector3.ZERO, 28)
		match str(spec.get("nose", "cone")):
			"ogive": P.lathe(t, [[r + 0.012, y1, trim], [r + 0.012, y1 + 0.015, cb], [r * 0.9, y1 + r * 1.2], [r * 0.6, y1 + r * 2.2], [r * 0.25, y1 + r * 2.9], [0.0, y1 + r * 3.2]], Vector3.ZERO, 28)
			"ball": P.lathe(t, [[r + 0.012, y1, trim], [r + 0.012, y1 + 0.015, cb], [r * 1.25, y1 + r * 0.5], [r * 1.4, y1 + r * 1.2], [r * 1.2, y1 + r * 2.0], [r * 0.7, y1 + r * 2.5], [0.0, y1 + r * 2.7]], Vector3.ZERO, 28)
			_: P.lathe(t, [[r + 0.02, y1, trim], [r + 0.02, y1 + 0.012, cb], [r * 0.5, y1 + r * 1.6], [0.0, y1 + r * 3.0]], Vector3.ZERO, 28)
		var shapes: String = spec.get("shapes", "")
		if shapes != "":
			for i in 9:
				var a := TAU * (i * 0.382 + 0.1)
				var y := lerpf(y0 + 0.07, y1 - 0.08, fposmod(i * 0.29 + 0.1, 1.0))
				_sticker(t, r, y, a, _star_pts(0.032) if shapes == "stars" else _heart_pts(0.034), trim)
		# fins
		var fins: int = spec.get("fins", 4)
		for j in fins:
			P.into(t, Transform3D(Basis(Vector3.UP, TAU * j / fins + 0.4), Vector3.ZERO), func(tt: SurfaceTool):
				_wedge(tt, [Vector2(r * 0.95, y0 + 0.2 * r / 0.085), Vector2(r + 0.1 * r / 0.085, y0 - 0.02), Vector2(r + 0.1 * r / 0.085, 0.0), Vector2(r + 0.05 * r / 0.085, 0.0), Vector2(r * 0.95, y0 + 0.03)],
						[0.007, 0.004, 0.004, 0.004, 0.007], trim, 0.007)))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0, y0 - 0.005, IRON_D], [r * 0.5, y0 - 0.005], [r * 0.62, y0 - 0.06], [r * 0.55, y0 - 0.065], [r * 0.4, y0 - 0.01, Color(0.05, 0.05, 0.05)], [0.0, y0 - 0.01]], Vector3.ZERO, 16))
	_in(k, "wood", xf, func(t: SurfaceTool):
		P.hbox(t, Vector3(-(r + 0.012), (y1 + 0.04) * 0.5 + 0.02, 0), Vector3(0.016, y1 - 0.04, 0.016), Color(0.8, 0.68, 0.48)))   # the stick
	_in(k, "cloth", xf, func(t: SurfaceTool):
		var pts := []
		for i in 9:
			var u := i / 8.0
			pts.append(Vector3(r * 0.5 + 0.1 * u, y0 - 0.06 - 0.05 * sin(u * PI) + 0.04 * u, 0.03 * sin(u * 7.0)))
		P.tube(t, pts, 0.005, Color(0.3, 0.24, 0.16), 5))
	k["@tail"] = Vector3(0, y0 - 0.06, 0)
	match str(spec.get("extra", "")):
		"halo":
			_in(k, "gold", xf, func(t: SurfaceTool):
				var top := y1 + r * 3.0
				P.tube(t, P.arc(Vector3(0, top + 0.07, 0), Vector3.RIGHT, Z, r * 1.15, 0.0, TAU, 20), 0.012, BRASS, 8)
				P.tube(t, [Vector3(0, top - 0.02, 0), Vector3(0.0, top + 0.03, -r * 0.6), Vector3(0, top + 0.07, -r * 1.15)], 0.004, BRASS, 5))
		"horns":
			_in(k, "paint", xf, func(t: SurfaceTool):
				for sx: float in [-1.0, 1.0]:
					var base := Vector3(sx * r * 0.75, y1 + r * 0.8, 0)
					CP._tube(t, [base, base + Vector3(sx * 0.06, 0.03, 0), base + Vector3(sx * 0.1, 0.1, 0), base + Vector3(sx * 0.085, 0.18, 0)], [0.026, 0.022, 0.014, 0.002], Color(0.93, 0.9, 0.8), 8))
		"boosters":
			for j in 4:
				var a := TAU * j / 4.0 + 0.4 + PI / 4.0
				var bx := Transform3D(Basis(), Vector3(cos(a) * (r + 0.05), 0.0, sin(a) * (r + 0.05)))
				_in(k, "paint", xf * bx, func(t: SurfaceTool):
					P.lathe(t, [[0.0, y0 - 0.03, IRON_D], [0.035, y0 - 0.03], [0.045, y0, cb], [0.045, y0 + h * 0.45, trim], [0.03, y0 + h * 0.45 + 0.05], [0.0, y0 + h * 0.45 + 0.12]], Vector3.ZERO, 14))


const RED := Color(0.8, 0.1, 0.08)
const WHITE := Color(0.95, 0.94, 0.9)
const GOLD_P := Color(0.96, 0.76, 0.2)
const ROCKET_SPECS := {
	"rocket_classic": {"cols": [RED, WHITE, GOLD_P], "paint": "spiral", "nose": "cone"},
	"rocket_star": {"cols": [Color(0.12, 0.25, 0.7), Color(0.12, 0.25, 0.7), Color(0.95, 0.95, 1.0)], "paint": "plain", "nose": "ogive", "shapes": "stars", "fins": 3},
	"rocket_willow": {"cols": [Color(0.1, 0.45, 0.25), GOLD_P, GOLD_P], "paint": "bands", "nose": "ogive", "h": 0.72, "r": 0.075},
	"rocket_crackle": {"cols": [Color(0.1, 0.1, 0.12), GOLD_P, Color(0.85, 0.85, 0.9)], "paint": "zigzag", "nose": "cone", "h": 0.45, "r": 0.095},
	"rocket_ring": {"cols": [Color(0.45, 0.15, 0.7), Color(0.2, 0.8, 0.9), Color(0.95, 0.95, 1.0)], "paint": "bands", "nose": "ball"},
	"rocket_heart": {"cols": [Color(1.0, 0.6, 0.75), Color(1.0, 0.6, 0.75), Color(0.85, 0.08, 0.2)], "paint": "plain", "nose": "ball", "shapes": "hearts", "h": 0.5},
	"rocket_halo": {"cols": [WHITE, Color(0.75, 0.88, 1.0), GOLD_P], "paint": "bands", "nose": "ogive", "extra": "halo", "fins": 3},
	"rocket_horns": {"cols": [Color(0.09, 0.08, 0.09), Color(0.85, 0.12, 0.05), Color(0.6, 0.06, 0.05)], "paint": "flames", "nose": "cone", "extra": "horns"},
	"rocket_palm": {"cols": [Color(1.0, 0.5, 0.1), Color(0.1, 0.65, 0.55), WHITE], "paint": "checks", "nose": "cone"},
	"rocket_spiral": {"cols": [Color(0.15, 0.8, 0.9), Color(0.95, 0.25, 0.75), Color(1.0, 0.9, 0.3)], "paint": "spiral", "nose": "ogive", "h": 0.6},
	"rocket_big": {"cols": [RED, WHITE, Color(0.12, 0.25, 0.7)], "paint": "spiral", "nose": "ogive", "h": 0.95, "r": 0.14, "extra": "boosters"},
	"rocket_small": {"cols": [Color(0.5, 0.85, 0.15), Color(0.95, 0.9, 0.2), RED], "paint": "bands", "nose": "cone", "h": 0.28, "r": 0.045, "fins": 3},
}


# ---------------------------------------------------------------- what each id is made of

static func _compose(k: Dictionary, id: String) -> void:
	var up := Transform3D.IDENTITY
	if ROCKET_SPECS.has(id):
		g_rocket(k, up, ROCKET_SPECS[id])
		return
	match id:
		"weapon_sword": g_sword(k, LAY)
		"weapon_longsword": g_sword(k, LAY, 1.3, 0.24, 0.031, 0.25)
		"weapon_greatsword": g_sword(k, LAY, 1.65, 0.36, 0.04, 0.38, "gold", true)
		"weapon_dagger": g_sword(k, LAY, 0.45, 0.1, 0.022, 0.12)
		"weapon_scimitar": g_scimitar(k, LAY)
		"weapon_axe": g_axe(k, LAY)
		"weapon_hatchet": g_axe(k, LAY, 0.58, 0.15, false, 0.5)
		"weapon_warhammer": g_warhammer(k, LAY)
		"weapon_mace": g_mace(k, LAY)
		"weapon_morningstar": g_morningstar(k, LAY)
		"weapon_flail": g_flail(k, LAY)
		"weapon_club": g_club(k, LAY)
		"weapon_spear": g_spear(k, LAY)
		"weapon_lance": g_lance(k, LAY)
		"weapon_poleaxe": g_poleaxe(k, LAY)
		"weapon_halberd": g_halberd(k, LAY)
		"weapon_pitchfork": g_pitchfork(k, LAY)
		"weapon_scythe": g_scythe(k, LAY)
		"weapon_longbow": g_longbow(k, LAY)
		"weapon_crossbow": g_crossbow(k, up)
		"weapon_quiver": g_quiver(k, up)
		"weapon_shield_round": g_shield_round(k, up)
		"weapon_shield_heater": g_shield_heater(k, up)
		"cutlery_fork": g_fork(k, LAY)
		"cutlery_spoon": g_spoon(k, LAY)
		"cutlery_knife": g_table_knife(k, LAY)
		"cutlery_spatula": g_spatula(k, LAY)
		"cutlery_ladle": g_ladle(k, up)
		"weaponrack_armed": g_rack_armed(k, up)
		"medieval/weaponrack": g_rack(k, up)
		"medieval/target": g_target(k, up)
		"medieval/projectile_catapult": g_boulder(k, up)
