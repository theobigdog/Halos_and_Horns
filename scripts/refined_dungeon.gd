# The dungeon set's props and furnishings, rebuilt (Ted, Nov 28: the dungeon and kitchen sets look "a little too
# cartoony" next to the pieces already reworked; the kitchen went first, refined_kitchen.gd). The same sizes and
# footprints as the KayKit Dungeon models they replace: coopered barrels and kegs, iron-bound chests, trunks and
# crates, oak tables, chairs and beds, corked glass bottles, tallow candles, pewter, coin, keys, torches, shields
# and banners. Built with kitchen_parts.gd's kit (and its smoothing groups: read that file's header first).
#
# Each thing is a g_...(k, xf, ...) function: it writes itself into the buckets of `k` (one mesh per material),
# turned, scaled and moved by xf, so the decorated pieces are just several things put together.
#
# E actions (prop_anims.gd): the models are cut into loose islands like the KayKit ones. What each needs:
#   lid          chests and trunks: meshes named "*lid*", hung on the back edge (their own origin is the hinge)
#   light        candles and torches: meta "flame_spots" on the model (and "flame_size" for a torch's big flame)
#   cork         a bottle's cork is its own colour, at the very top
#   spill        every coin is an island of its own
#   hop / bed    named parts (Plate*, Pillow*, Blanket*), taken whole by prop_animator._named_parts
#   bite         the food is strongly coloured; pewter is not
#   drain        the keg's tap is a small island, the furthest thing forward
# Not rebuilt (still KayKit): the architecture (walls, floors, stairs, pillars, foundations, barriers, rubble).
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const K = preload("res://scripts/kitchen_food.gd")
const FK = preload("res://scripts/fine_kit.gd")
const FF = preload("res://scripts/fine_food.gd")
const FW = preload("res://scripts/fine_ware.gd")

# The switch for the whole set (Ted, Nov 28, while it was being built: "when those are finished, please go ahead
# and push a release"). Turn it off and the game is back on the KayKit dungeon props
# (tools/contact_sheet.gd --kaykit shows those).
static var live := true

const OAK := Color(0.45, 0.3, 0.18)
const OAK_L := Color(0.56, 0.39, 0.23)
const OAK_D := Color(0.33, 0.21, 0.13)
const GREY_WOOD := Color(0.4, 0.34, 0.3)
const IRON := Color(0.3, 0.31, 0.33)
const IRON_D := Color(0.2, 0.2, 0.22)
const PEWTER := Color(0.62, 0.62, 0.6)
const GOLD := Color(0.96, 0.76, 0.2)
const TALLOW := Color(0.94, 0.9, 0.78)
const CORK := Color(0.8, 0.65, 0.42)
const LINEN := Color("d6c7b8")     # (pillows: the bed's E action knows this colour on the KayKit model)
const WOOL := Color("8d837c")      # (blankets)
const GLASS := {"brown": Color(0.56, 0.3, 0.1), "green": Color(0.12, 0.5, 0.4)}
const CLOTH := {"blue": Color(0.23, 0.44, 0.74), "red": Color(0.74, 0.14, 0.12)}
const WHITE := Color(0.93, 0.91, 0.86)

const BUILDERS := {
	"dungeon/banner_blue": "_finished", "dungeon/banner_patternA_blue": "_finished", "dungeon/banner_patternA_red": "_finished",
	"dungeon/banner_patternB_blue": "_finished", "dungeon/banner_patternB_red": "_finished", "dungeon/banner_patternC_blue": "_finished",
	"dungeon/banner_patternC_red": "_finished", "dungeon/banner_red": "_finished", "dungeon/banner_shield_blue": "_finished",
	"dungeon/banner_shield_red": "_finished", "dungeon/banner_thin_blue": "_finished", "dungeon/banner_thin_red": "_finished",
	"dungeon/banner_triple_blue": "_finished", "dungeon/banner_triple_red": "_finished", "dungeon/barrel_large": "_piece",
	"dungeon/barrel_large_decorated": "_piece", "dungeon/barrel_small": "_piece", "dungeon/barrel_small_stack": "_piece",
	"dungeon/bed_decorated": "_piece", "dungeon/bed_floor": "_piece", "dungeon/bed_frame": "_piece", "dungeon/bottle_A_brown": "_piece",
	"dungeon/bottle_A_green": "_piece", "dungeon/bottle_A_labeled_brown": "_piece", "dungeon/bottle_A_labeled_green": "_piece",
	"dungeon/bottle_B_brown": "_piece", "dungeon/bottle_B_green": "_piece", "dungeon/bottle_C_brown": "_piece", "dungeon/bottle_C_green": "_piece",
	"dungeon/box_large": "_piece", "dungeon/box_small": "_piece", "dungeon/box_small_decorated": "_piece", "dungeon/box_stacked": "_piece",
	"dungeon/candle": "_piece", "dungeon/candle_lit": "_piece", "dungeon/candle_melted": "_piece", "dungeon/candle_thin": "_piece",
	"dungeon/candle_thin_lit": "_piece", "dungeon/candle_triple": "_piece", "dungeon/chair": "_piece", "dungeon/chest": "_piece",
	"dungeon/chest_gold": "_piece", "dungeon/coin": "_piece", "dungeon/coin_stack_large": "_piece", "dungeon/coin_stack_medium": "_piece",
	"dungeon/coin_stack_small": "_piece", "dungeon/crates_stacked": "_piece", "dungeon/keg": "_piece", "dungeon/keg_decorated": "_piece",
	"dungeon/key": "_piece", "dungeon/keyring": "_piece", "dungeon/keyring_hanging": "_piece", "dungeon/plate": "_piece",
	"dungeon/plate_food_A": "_piece", "dungeon/plate_food_B": "_piece", "dungeon/plate_small": "_piece", "dungeon/plate_stack": "_piece",
	"dungeon/shelf_large": "_piece", "dungeon/shelf_small": "_piece", "dungeon/shelf_small_candles": "_piece", "dungeon/shelves": "_piece",
	"dungeon/stool": "_piece", "dungeon/sword_shield": "_finished", "dungeon/sword_shield_broken": "_finished", "dungeon/sword_shield_gold": "_finished",
	"dungeon/table_long": "_piece", "dungeon/table_long_broken": "_piece", "dungeon/table_long_decorated_A": "_piece",
	"dungeon/table_long_decorated_C": "_piece", "dungeon/table_long_tablecloth": "_piece", "dungeon/table_long_tablecloth_decorated_A": "_piece",
	"dungeon/table_medium": "_piece", "dungeon/table_medium_broken": "_piece", "dungeon/table_medium_decorated_A": "_piece",
	"dungeon/table_medium_tablecloth": "_piece", "dungeon/table_medium_tablecloth_decorated_B": "_piece", "dungeon/table_small": "_piece",
	"dungeon/table_small_decorated_A": "_piece", "dungeon/table_small_decorated_B": "_piece", "dungeon/torch": "_piece", "dungeon/torch_lit": "_piece",
	"dungeon/torch_mounted": "_piece", "dungeon/trunk_large_A": "_piece", "dungeon/trunk_large_B": "_piece", "dungeon/trunk_large_C": "_piece",
	"dungeon/trunk_medium_A": "_piece", "dungeon/trunk_medium_B": "_piece", "dungeon/trunk_medium_C": "_piece", "dungeon/trunk_small_A": "_piece",
	"dungeon/trunk_small_B": "_piece", "dungeon/trunk_small_C": "_piece",
	# (Ted, Nov 29: the coin piles are scenery now, "and make some bigger pile options, in case we want a pile
	# of treasure somewhere": two of our own, not in KayKit's set)
	"dungeon/coin_heap": "_piece", "dungeon/coin_hoard": "_piece",
}


# ---------------------------------------------------------------- the kit

static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = FK.begin() if FK.owns(m) else P.begin()
	return k[m]


static func _in(k: Dictionary, bucket: String, xf: Transform3D, make: Callable) -> void:
	P.into(_s(k, bucket), xf, make)


static func _mat(m: String) -> Material:
	if FK.owns(m):
		return FK.material(m)
	match m.get_slice(":", 0):
		"wood": return CP._vmat("wood", 0.8)
		"iron": return RM._paint(Color.WHITE, 0.55, 0.6)
		"pewter": return RM._paint(Color.WHITE, 0.38, 0.75)
		"gold": return RM._paint(Color.WHITE, 0.32, 0.45)   # (more metal than this and it only mirrors the sky: coins went brown)
		"steel": return RM._paint(Color.WHITE, 0.3, 0.8)
		"glass": return RM._paint(Color.WHITE, 0.08, 0.15)
		"tallow": return RM._paint(Color.WHITE, 0.5, 0.0)
		"cloth": return CP._vmat("cloth", 0.95)
		"flag": return CP._vmat("cloth", 0.9, -1.0, true)
		"plant": return CP._vmat("plant", 0.6)
		"wet": return RM._paint(Color.WHITE, 0.25, 0.0)
		"paper": return CP._vmat("", 0.9)
		"food": return CP._vmat("", 0.72)
		"flame": return FlameFX.material("fire")
		"gem": return RM._paint(Color.WHITE, 0.12, 0.25)
	return CP._vmat("", 0.7)


# Like the kitchen's: every mesh is named after its bucket (the E actions remember parts by that path), a part
# named "x" sits at k["@x"], and k["flames"] (with k["flame_size"]) says where the model's flames go.
static func _make(root: Node3D, id: String, build: Callable) -> void:
	var made: Array = RM._cached("d_" + id, func() -> Array:
		var k := {}
		build.call(k)
		var out := []
		for m: String in k:
			if m.begins_with("@") or m == "flames" or m == "flame_size":
				continue
			var mesh := CP._end(k[m], true)
			if mesh.get_surface_count() == 0:
				continue
			var part := m.get_slice(":", 1) if ":" in m else ""
			out.append([m, mesh, part, k.get("@" + part, Vector3.ZERO)])
		out.append(["flames", k.get("flames", []), k.get("flame_size", 1.0)])
		return out)
	for e in made:
		if str(e[0]) == "flames":
			if not (e[1] as Array).is_empty():
				root.set_meta("flame_spots", (e[1] as Array).duplicate())
				root.set_meta("flame_size", e[2])
			continue
		var mi := RM._put(root, e[1], _mat(e[0]))
		mi.name = e[2] if e[2] != "" else "m_" + str(e[0])
		if FK.owns(str(e[0])):
			FK.dress(mi, e[0])
		if str(e[0]) == "flame":
			FlameFX.dress(mi)
		mi.position = e[3]
		if str(e[2]).begins_with("Loose"):
			mi.set_meta("no_collide", true)   # (a treasure heap's hundreds of coins: you stand on the mound under them)


static func _t(at: Vector3, yaw := 0.0, scale := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), at)


# A domed rivet head standing out of a face along `out`.
static func _rivet(st: SurfaceTool, at: Vector3, out: Vector3, r := 0.014, col := IRON_D) -> void:
	var b := Basis(Vector3.UP.cross(out).normalized(), Vector3.UP.angle_to(out)) if absf(out.dot(Vector3.UP)) < 0.99 else (Basis() if out.y > 0.0 else Basis(Vector3.RIGHT, PI))
	P.into(st, Transform3D(b, at), func(t: SurfaceTool): P.lathe(t, [[r, 0.0, col], [r * 0.8, r * 0.5], [0.0, r * 0.7]], Vector3.ZERO, 6))


# Flat caps on both ends of a classic_props _tube (which leaves them open): its end rings worked out the way it
# works them out, so the caps share its corners.
static func _tube_ends(st: SurfaceTool, pts: Array, radii: Array, col: Color, sides := 6) -> void:
	var n := pts.size()
	var side := Vector3.RIGHT
	for i in n:
		var t: Vector3
		if i == 0:
			t = (pts[1] - pts[0]).normalized()
		elif i == n - 1:
			t = (pts[i] - pts[i - 1]).normalized()
		else:
			t = (pts[i + 1] - pts[i - 1]).normalized()
		side = (side - t * side.dot(t))
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
		if i != 0 and i != n - 1:
			continue
		var up := t.cross(side)
		P.grp(st)
		for j in sides:
			var a0 := TAU * j / sides
			var a1 := TAU * (j + 1) / sides
			CP._tri(st, pts[i], pts[i] + (side * cos(a0) + up * sin(a0)) * float(radii[i]), pts[i] + (side * cos(a1) + up * sin(a1)) * float(radii[i]), col, -t if i == 0 else t)
	P.grp0(st)


# A panel of boards: n of them side by side across x (or across z if `across_z`), filling s round c.
static func _planks(st: SurfaceTool, c: Vector3, s: Vector3, n: int, col: Color, across_z := false, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + seed
	for i in n:
		var shade := col.darkened(rng.randf_range(0.0, 0.14)).lightened(rng.randf_range(0.0, 0.05))
		if across_z:
			var bw := s.z / n
			P.sb(st, c + Vector3(0.0, 0.0, -s.z * 0.5 + bw * (i + 0.5)), Vector3(s.x, s.y, bw - 0.008), minf(0.008, s.y * 0.3), shade, Basis(), 1)
		else:
			var bw := s.x / n
			P.sb(st, c + Vector3(-s.x * 0.5 + bw * (i + 0.5), 0.0, 0.0), Vector3(bw - 0.008, s.y, s.z), minf(0.008, s.y * 0.3), shade, Basis(), 1)


# A barrel vault: a half-oval roof over the rectangle w x d round c, `rise` high, the ridge along x.
# `floor`: shut underneath too (a lid seen from below, or lifted). `on`: the size of the lid (centred on x = 0 and
# c.z) a band strapped over it lies on: then only the band's feet past the lid are floored, and the caps' feet are
# split where the lid's edge meets them, so every corner is shared.
static func _vault(st: SurfaceTool, c: Vector3, w: float, d: float, rise: float, col: Color, caps := true, steps := 10, floor := false, on := Vector2.ZERO) -> void:
	P.grp(st)
	var pts := []
	for i in steps + 1:
		var a := PI * i / steps
		pts.append(Vector2(cos(a) * d * 0.5, sin(a) * rise))
	for i in steps:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var mid := (a + b) * 0.5
		CP._quad(st, c + Vector3(-w * 0.5, a.y, a.x), c + Vector3(w * 0.5, a.y, a.x), c + Vector3(w * 0.5, b.y, b.x), c + Vector3(-w * 0.5, b.y, b.x),
				col.darkened(0.06 * float(i % 2)), Vector3(0.0, mid.y / rise * d * 0.5, mid.x / (d * 0.5) * rise))
	var split := floor and on.y > 0.0 and on.y < d - 0.001
	if caps:
		for sx: float in [-1.0, 1.0]:
			P.grp(st)
			var cen := c + Vector3(sx * w * 0.5, 0.0, 0.0)
			for i in steps:
				var a := cen + Vector3(0.0, pts[i].y, pts[i].x)
				var b := cen + Vector3(0.0, pts[i + 1].y, pts[i + 1].x)
				if split and (i == 0 or i == steps - 1):
					var q := cen + Vector3(0.0, 0.0, on.y * 0.5 * (1.0 if i == 0 else -1.0))
					if i == 0:
						CP._tri(st, cen, q, b, col.darkened(0.1), Vector3(sx, 0, 0))
						CP._tri(st, q, a, b, col.darkened(0.1), Vector3(sx, 0, 0))
					else:
						CP._tri(st, cen, a, q, col.darkened(0.1), Vector3(sx, 0, 0))
						CP._tri(st, q, a, b, col.darkened(0.1), Vector3(sx, 0, 0))
				else:
					CP._tri(st, cen, a, b, col.darkened(0.1), Vector3(sx, 0, 0))
	if floor:
		P.grp(st)
		var under := col.darkened(0.3)
		var x0 := c.x - w * 0.5
		var x1 := c.x + w * 0.5
		var at := func(x: float, z: float) -> Vector3: return Vector3(x, c.y, z)
		if on == Vector2.ZERO:
			for sz: float in [-1.0, 1.0]:   # (split at the middle, where the caps' fans meet their feet)
				CP._quad(st, at.call(x0, c.z), at.call(x1, c.z), at.call(x1, c.z + sz * d * 0.5), at.call(x0, c.z + sz * d * 0.5), under, Vector3.DOWN)
		else:
			var ix0 := clampf(-on.x * 0.5, x0, x1)
			var ix1 := clampf(on.x * 0.5, x0, x1)
			for sz: float in [-1.0, 1.0]:
				# the foot past the lid's front (or back) edge: one fan, its outer edge whole like the vault's own
				var zo := c.z + sz * d * 0.5
				var zi := c.z + sz * on.y * 0.5
				var poly := [at.call(x0, zo), at.call(x0, zi)]
				if ix0 > x0 + 0.0005:
					poly.append(at.call(ix0, zi))
				if ix1 < x1 - 0.0005:
					poly.append(at.call(ix1, zi))
				poly.append_array([at.call(x1, zi), at.call(x1, zo)])
				for i in range(1, poly.size() - 1):
					CP._tri(st, poly[0], poly[i], poly[i + 1], under, Vector3.DOWN)
				# and alongside the lid's end, where the band runs past it
				if ix0 > x0 + 0.0005:
					CP._quad(st, at.call(x0, c.z), at.call(ix0, c.z), at.call(ix0, zi), at.call(x0, zi), under, Vector3.DOWN)
				if ix1 < x1 - 0.0005:
					CP._quad(st, at.call(ix1, c.z), at.call(x1, c.z), at.call(x1, zi), at.call(ix1, zi), under, Vector3.DOWN)
	P.grp0(st)


# ---------------------------------------------------------------- barrels and kegs

# A coopered barrel standing on xf: staves with a belly, four iron hoops, sunk heads, a bung in the top.
static func g_barrel(k: Dictionary, xf: Transform3D, r: float, h: float, col := OAK) -> void:
	var staves := 16
	var re := r * 0.84
	_in(k, "wood", xf, func(t: SurfaceTool):
		var prof := []
		for j in 9:
			var f := j / 8.0
			prof.append([lerpf(re, r, sin(PI * f)), h * f])
		CP._lathe(t, prof, staves * 4, func(_i: int, a: float) -> Color: return col.darkened(0.05 * float(int(floor(a / TAU * staves + 0.5)) % 3)), Vector3.ZERO,
				func(_i: int, a: float) -> float: return 1.0 - 0.018 * pow(absf(sin(a * staves * 0.5)), 30.0))
		# the heads, set in from the rim, and the rim's own end grain
		P.lathe(t, [[re, h, col.darkened(0.2)], [re * 0.93, h], [re * 0.93, h - 0.035, col.lightened(0.05)], [0.0, h - 0.035]], Vector3.ZERO, staves * 2)
		P.lathe(t, [[0.0, 0.035, col.darkened(0.25)], [re * 0.93, 0.035], [re * 0.93, 0.0], [re, 0.0]], Vector3.ZERO, staves * 2)
		for j in 3:   # the head's boards
			P.hbox(t, Vector3((j - 1) * re * 0.5, h - 0.0345, 0.0), Vector3(0.006, 0.001, re * 1.6 * (1.0 if j == 1 else 0.82)), col.darkened(0.35))
		P.lathe(t, [[0.045, h - 0.035, col.darkened(0.3)], [0.04, h - 0.02], [0.0, h - 0.018]], Vector3(re * 0.45, 0.0, 0.0), 8))
	_in(k, "iron", xf, func(t: SurfaceTool):
		for f: float in [0.07, 0.27, 0.73, 0.93]:
			var rr := lerpf(re, r, sin(PI * f)) * 1.004
			var hw := h * 0.028
			# (a closed ring: its inside sunk into the staves, or the gap over a stave's groove showed its back;
			# the inside its own colour, so its own smoothing group: the faces you see shade as before)
			var ri := rr * 0.96
			P.lathe(t, [[ri, h * f - hw, IRON], [rr + 0.008, h * f - hw], [rr + 0.008, h * f + hw], [ri, h * f + hw, IRON_D], [ri, h * f - hw]], Vector3.ZERO, staves * 2)
			_rivet(t, Vector3(0.0, h * f, rr + 0.008), Vector3.BACK, 0.012))


# A keg lying in its cradle (its ends at -z and +z), a brass tap low on the front head, a bung on top.
static func g_keg(k: Dictionary, xf: Transform3D, r := 0.6, len := 1.36) -> void:
	var lift := 0.3
	g_barrel(k, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, lift + r, -len * 0.5)), r, len)
	_in(k, "wood", xf, func(t: SurfaceTool):
		for sz: float in [-1.0, 1.0]:   # two cradle boards, each a plank with a scooped top, on a pair of feet
			var z := sz * len * 0.3
			var pts := [Vector2(-r * 0.95, 0.0), Vector2(r * 0.95, 0.0), Vector2(r * 0.95, lift + r * 0.42)]
			for j in 7:   # the scoop the barrel sits in
				var a := -PI * 0.5 + 0.9 - 1.8 * j / 6.0
				pts.append(Vector2(cos(a) * r * 0.99, lift + r + sin(a) * r * 0.99))
			pts.append(Vector2(-r * 0.95, lift + r * 0.42))
			# (the outline is in x and height: stand the slab up)
			P.into(t, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, z)), func(tt: SurfaceTool):
				var flat := []
				for q: Vector2 in pts:
					flat.append(Vector2(q.x, -q.y))
				P.slab(tt, flat, -0.05, 0.05, OAK_D, Vector3.ZERO, OAK_D.darkened(0.1)))
		for sx: float in [-1.0, 1.0]:
			P.sb(t, Vector3(sx * r * 0.7, 0.05, 0.0), Vector3(0.12, 0.1, len * 0.78), 0.015, OAK_D.darkened(0.1), Basis(), 1))
	_in(k, "gold", xf, func(t: SurfaceTool):
		# the tap: a spigot out of the head, a spout turned down, a T handle (one small island, furthest forward)
		var c := Vector3(0.0, lift + r * 0.42, len * 0.5 - 0.02)
		P.tube(t, [c, c + Vector3(0, 0, 0.14), c + Vector3(0, -0.07, 0.17)], 0.022, Color(0.75, 0.56, 0.22), 6)
		P.tube(t, [c + Vector3(-0.05, 0.07, 0.09), c + Vector3(0.05, 0.07, 0.09)], 0.012, Color(0.75, 0.56, 0.22), 5)
		P.tube(t, [c + Vector3(0, 0.0, 0.09), c + Vector3(0, 0.07, 0.09)], 0.012, Color(0.75, 0.56, 0.22), 5))


# ---------------------------------------------------------------- boxes, crates, trunks

# An iron-bound box, its bottom middle on xf: boards on every face, an iron angle along every edge, riveted.
static func g_box(k: Dictionary, xf: Transform3D, s: float, col := OAK_L) -> void:
	var e := maxf(s * 0.085, 0.045)   # how wide the edge irons are
	_in(k, "wood", xf, func(t: SurfaceTool):
		P.hbox(t, Vector3(0, s * 0.5, 0), Vector3(s - 0.03, s - 0.03, s - 0.03), col.darkened(0.25))
		var n := 4
		for face in 6:
			var b: Basis = [Basis(), Basis(Vector3.UP, PI * 0.5), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI * 0.5), Basis(Vector3.RIGHT, -PI * 0.5), Basis(Vector3.RIGHT, PI * 0.5)][face]
			for i in n:
				var bw := (s - e) / n
				var shade := col.darkened(0.05 * ((i + face) % 3))
				P.sb(t, Vector3(0, s * 0.5, 0) + b * Vector3(-(s - e) * 0.5 + bw * (i + 0.5), 0.0, s * 0.5 - 0.012), Vector3(bw - 0.008, s - e, 0.022), 0.006, shade, b, 1))
	_in(k, "iron", xf, func(t: SurfaceTool):
		var h := s * 0.5
		for a in 3:   # the twelve edges: four along each axis
			for u: float in [-1.0, 1.0]:
				for v: float in [-1.0, 1.0]:
					var c := Vector3.ZERO
					var size := Vector3(e, e, e)
					c[(a + 1) % 3] = u * (h - e * 0.5 + 0.004)
					c[(a + 2) % 3] = v * (h - e * 0.5 + 0.004)
					size[a] = s + 0.008
					P.hbox(t, c + Vector3(0, h, 0), size, IRON)
		for sx: float in [-1.0, 1.0]:   # rivets down the front and back edges
			for sz: float in [-1.0, 1.0]:
				for j in 3:
					_rivet(t, Vector3(sx * (h - e * 0.5), s * (0.2 + 0.3 * j), sz * (h + 0.008)), Vector3(0, 0, sz), 0.016))


# A chest or trunk on xf: a boarded box bound with iron straps, a lock plate, ring handles, and a barrel lid.
# With `lid` named, the lid is a part of its own hung on its back edge (the E action lifts it).
static func g_trunk(k: Dictionary, xf: Transform3D, w: float, h: float, d: float, col := OAK, straps := 2, metal := IRON, lid := "") -> void:
	var hb := h * 0.56
	var rise := h - hb
	var sx_at := []
	for i in straps:
		sx_at.append(lerpf(-w * 0.32, w * 0.32, float(i) / maxf(straps - 1, 1)) if straps > 1 else 0.0)
	var mb := "gold" if metal == GOLD else "iron"
	_in(k, "wood", xf, func(t: SurfaceTool):
		if lid == "":
			P.hbox(t, Vector3(0, hb * 0.5, 0), Vector3(w - 0.03, hb, d - 0.03), col.darkened(0.2))
		else:
			# (Sara, Dec 13: "When the chest prop opens there is no interior compartment. Please make it look like an
			# empty chest.") One that opens is hollow: a boarded floor on a backing, and boards lining all four sides
			# right behind the outside planks (their tops level with the planks', touching, never overlapping).
			var tw := 0.026   # (the lining's thickness)
			var fy := minf(0.06, hb * 0.18)   # (the floor's top)
			var inner := col.darkened(0.42)
			var xo := w * 0.5 - 0.024
			var zo := d * 0.5 - 0.024
			P.hbox(t, Vector3(0, 0.0125, 0), Vector3(w - 0.03, 0.025, d - 0.03), inner.darkened(0.3))
			_planks(t, Vector3(0, (0.025 + fy) * 0.5, 0), Vector3(xo * 2.0 - tw * 2.0, fy - 0.025, zo * 2.0 - tw * 2.0), 5, inner, false, 11)
			for sz: float in [-1.0, 1.0]:
				_planks(t, Vector3(0, (fy + hb) * 0.5, sz * (zo - tw * 0.5)), Vector3(xo * 2.0 - tw * 2.0, hb - fy, tw), 5, inner.lightened(0.04), false, int(sz) + 13)
			for sx: float in [-1.0, 1.0]:
				_planks(t, Vector3(sx * (xo - tw * 0.5), (fy + hb) * 0.5, 0), Vector3(tw, hb - fy, zo * 2.0), 4, inner.lightened(0.02), true, int(sx) + 17)
		for sz: float in [-1.0, 1.0]:
			_planks(t, Vector3(0, hb * 0.5, sz * (d * 0.5 - 0.012)), Vector3(w, hb, 0.024), 5, col, false, int(sz) + 3)
		for sx: float in [-1.0, 1.0]:
			_planks(t, Vector3(sx * (w * 0.5 - 0.012), hb * 0.5, 0), Vector3(0.024, hb, d - 0.03), 4, col, true, int(sx) + 7))
	_in(k, mb, xf, func(t: SurfaceTool):
		for x: float in sx_at:
			for sz: float in [-1.0, 1.0]:
				P.hbox(t, Vector3(x, hb * 0.5, sz * (d * 0.5 + 0.004)), Vector3(w * 0.085, hb, 0.01), metal)
				_rivet(t, Vector3(x, hb * 0.25, sz * (d * 0.5 + 0.009)), Vector3(0, 0, sz), w * 0.016, metal.darkened(0.3))
				_rivet(t, Vector3(x, hb * 0.75, sz * (d * 0.5 + 0.009)), Vector3(0, 0, sz), w * 0.016, metal.darkened(0.3))
		for sx: float in [-1.0, 1.0]:   # corner irons, and a drop handle on each end
			for sz: float in [-1.0, 1.0]:
				P.hbox(t, Vector3(sx * (w * 0.5 - w * 0.03 + 0.004), hb * 0.5, sz * (d * 0.5 - w * 0.03 + 0.004)), Vector3(w * 0.06, hb + 0.004, w * 0.06), metal.darkened(0.08))
			P.tube(t, P.arc(Vector3(sx * (w * 0.5 + 0.012), hb * 0.62, 0.0), Vector3(0, 0, 1), Vector3(0, -1, 0), d * 0.16, 0.0, PI, 6), w * 0.014, metal.darkened(0.15), 6)
		# the lock: a plate, a hasp coming down from the lid, a keyhole
		P.sb(t, Vector3(0.0, hb * 0.72, d * 0.5 + 0.012), Vector3(w * 0.15, hb * 0.34, 0.02), 0.008, metal.lightened(0.06), Basis(), 1)
		P.hbox(t, Vector3(0.0, hb * 0.68, d * 0.5 + 0.0225), Vector3(w * 0.03, hb * 0.1, 0.002), Color(0.05, 0.05, 0.06)))
	# the lid: built round its hinge (the back edge at the seam), so it can be a part of its own
	var hinge := Vector3(0.0, hb, -d * 0.5)
	var turn := Transform3D(xf.basis, Vector3.ZERO)
	var lid_xf := turn if lid != "" else xf * Transform3D(Basis(), hinge)
	if lid != "":
		k["@" + lid] = xf * hinge
		k["@" + lid + "_bands"] = xf * hinge
	_in(k, "wood" if lid == "" else "wood:" + lid, lid_xf, func(t: SurfaceTool):
		_vault(t, Vector3(0, 0.0, d * 0.5), w, d, rise, col, true, 10, true)
		for i in range(1, 10):   # the lid's staves
			var a := PI * i / 10.0
			P.hbox(t, Vector3(0, sin(a) * rise * 1.002, d * 0.5 + cos(a) * d * 0.5 * 1.002), Vector3(w - 0.02, 0.004, 0.004), col.darkened(0.4), Basis(Vector3.RIGHT, -(PI * 0.5 - a))))
	_in(k, mb if lid == "" else mb + ":" + lid + "_bands", lid_xf, func(t: SurfaceTool):
		for x: float in sx_at:
			_vault(t, Vector3(x, 0.0, d * 0.5), w * 0.085, d + 0.016, rise + 0.008, metal, true, 10, true, Vector2(w, d))
		for sx: float in [-1.0, 1.0]:
			_vault(t, Vector3(sx * (w * 0.5 - w * 0.02), 0.0, d * 0.5), w * 0.04 + 0.008, d + 0.01, rise + 0.005, metal.darkened(0.08), true, 10, true, Vector2(w, d))
		P.sb(t, Vector3(0.0, -hb * 0.02, d + 0.014), Vector3(w * 0.07, hb * 0.24, 0.016), 0.006, metal.lightened(0.04), Basis(), 1))


# A stack-of-slats crate (the kitchen's, in oak), its floor at xf.
static func g_crate(k: Dictionary, xf: Transform3D, w: float, h: float, d: float) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool): K.crate(t, Vector3.ZERO, w, d, h))


# ---------------------------------------------------------------- bottles, candles, plates, coins, keys

# A corked glass bottle on xf. shape "A": a tall wine bottle; "B": a round-shouldered flask; "C": a squat round
# one with a long neck. The cork is at the very top and its own colour (the E action pulls it).
static func g_bottle(k: Dictionary, xf: Transform3D, shape: String, tint: String, label := false) -> void:
	FK.place(k, xf, func(kk: Dictionary) -> void: FW.bottle(kk, shape, tint, label, fposmod(xf.origin.x * 3.7 + xf.origin.z * 2.3 + 0.2, 1.0)))


# A candle of poured wax standing on xf: r its radius, h its height; `melted`: burnt low, slumped over a spread foot.
# (No runs down it: Ted.) Returns where its flame goes.
static func g_candle(k: Dictionary, xf: Transform3D, r: float, h: float, melted := false) -> Vector3:
	var kk := {}
	var flame := FW.candle(kk, r, h, melted, fposmod(r * 7.0 + h * 3.0 + xf.origin.x, 1.0))
	FK.place(k, xf, func(q: Dictionary) -> void: q.merge(kk))
	return xf * flame


# A pewter plate on xf (0.73 across unscaled). Named: a part of its own (a stack's plates hop).
# Stacked, each plate sits STACK_STEP (x its scale) over the one under it: its foot in that one's well, its rim
# just clear of the rim below (the profile's tightest spot is the foot ring, 2 mm clear at 3 mm off-centre).
const STACK_STEP := 0.0275
const STACK_PLATES := 13
static func g_plate(k: Dictionary, xf: Transform3D, name := "", nested := false) -> void:
	FK.place(k, xf, func(kk: Dictionary) -> void: FW.plate(kk, "", fposmod(xf.origin.x * 5.3 + xf.origin.y * 11.0 + xf.origin.z * 3.1, 1.0), nested), name)


# One struck gold coin lying on xf (r its radius); fine: a milled edge and a smoother round (a coin on its own).
static func g_coin(k: Dictionary, xf: Transform3D, r := 0.105, h := 0.03, fine := false) -> void:
	FK.place(k, xf, func(kk: Dictionary) -> void: FW.coin(kk, r, h, fine, "", FW.GOLD, fposmod(xf.origin.y * 17.3 + xf.origin.x * 5.0, 1.0)))


# Piles of coin on xf: `stacks` = [[x, z, how many], ...], and `loose` more lying about. Every coin is askew, so
# each is a loose piece of its own (the E action spills them).
static func g_coins(k: Dictionary, xf: Transform3D, stacks: Array, loose := 0, seed := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60 + seed
	for s: Array in stacks:
		for j in int(s[2]):
			g_coin(k, xf * Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(float(s[0]) + rng.randf_range(-0.012, 0.012), 0.031 * j, float(s[1]) + rng.randf_range(-0.012, 0.012))))
	for j in loose:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.25, 0.5)
		g_coin(k, xf * Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(cos(a) * d, 0.0, sin(a) * d)))


# How high a treasure heap stands at t of the way out from its middle (1 at the top, 0 at the foot).
static func _heap_y(t: float) -> float:
	return pow(cos(clampf(t, 0.0, 1.0) * PI * 0.5), 1.25)


# A heap of treasure on xf: a mound of coin `r` across and `h` high with `n` coins lying on it the way they
# slid, a few on edge, more scattered round the foot, and `gems` cut stones among them. The mound is what you
# stand on; the coins on it are looks only (meshes named Loose*).
static func g_heap(k: Dictionary, xf: Transform3D, r: float, h: float, n: int, gems: int, seed := 1, sides := 12) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 400 + seed
	var prof := []
	var steps := 10
	for i in steps + 1:   # (traced inward, foot to top: a surface facing up)
		var t := 1.0 - float(i) / steps
		prof.append([r * t, h * _heap_y(t), GOLD.darkened(0.3)] if i == 0 else [r * t, h * _heap_y(t)])
	_in(k, "gold", xf, func(t: SurfaceTool): P.lathe(t, prof, Vector3.ZERO, 30, Vector2(1.0, 0.92)))
	var on_slope := func(t: float, a: float, lift: float) -> Transform3D:
		var out := Vector3(cos(a), 0.0, sin(a) * 0.92)
		var dy := (_heap_y(t + 0.01) - _heap_y(t - 0.01)) / 0.02 * h / r
		var normal := (Vector3.UP - out.normalized() * dy).normalized() if t < 1.0 else Vector3.UP
		var b := Basis(Vector3.UP.cross(normal).normalized(), Vector3.UP.angle_to(normal)) if normal.y < 0.9999 else Basis()
		return Transform3D(b, out * r * t + Vector3.UP * (h * _heap_y(t) if t < 1.0 else 0.0) + normal * lift)
	var cr := 0.105
	var ch := 0.03
	for j in n + n / 8:
		var foot := j >= n   # (the ones that rolled off)
		var t := rng.randf_range(1.02, 1.22) if foot else sqrt(rng.randf()) * 0.9
		var at: Transform3D = on_slope.call(t, rng.randf() * TAU, (0.012 if foot or t > 0.85 else 0.002) + rng.randf() * 0.02)
		var tip := rng.randf_range(0.9, 1.4) if j % 11 == 0 and not foot else rng.randf_range(-0.3, 0.3) * (0.2 if foot or t > 0.85 else 1.0)   # (one in eleven on edge)
		at.basis = at.basis * Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, tip)
		if tip > 0.8:
			at.origin += Vector3.UP * cr * 0.6
		var col := GOLD.darkened(rng.randf() * 0.16).lightened(rng.randf() * 0.1)
		_in(k, "gold:LooseCoins", xf * at, func(st: SurfaceTool):
			if sides >= 12:
				P.lathe(st, [[0.0, 0.0, col.darkened(0.15)], [cr, 0.0], [cr, ch, col], [cr * 0.82, ch], [0.0, ch * 1.06]], Vector3.ZERO, sides)
			else:
				P.lathe(st, [[0.0, -0.004, col.darkened(0.25)], [cr, -0.004, col.darkened(0.12)], [cr, ch, col], [0.0, ch * 1.06]], Vector3.ZERO, sides))
	var cuts := [Color(0.8, 0.08, 0.14), Color(0.08, 0.6, 0.3), Color(0.12, 0.3, 0.85), Color(0.6, 0.2, 0.75), Color(0.92, 0.95, 1.0)]
	for j in gems:
		var at: Transform3D = on_slope.call(sqrt(rng.randf()) * 0.8, rng.randf() * TAU, 0.045)
		at.basis = at.basis * Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.6, 0.6))
		var s := rng.randf_range(0.05, 0.085)
		var col: Color = cuts[j % cuts.size()]
		_in(k, "gem:LooseGems", xf * at, func(st: SurfaceTool):
			P.lathe(st, [[0.0, -s * 0.7, col.darkened(0.25)], [s, 0.0, col], [s * 0.62, s * 0.42, col.lightened(0.25)], [0.0, s * 0.42]], Vector3.ZERO, 6))


# A gold goblet standing on xf.
static func g_goblet(k: Dictionary, xf: Transform3D, bucket := "gold:LooseBits") -> void:
	_in(k, bucket, xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0, 0.0, GOLD.darkened(0.2)], [0.09, 0.0], [0.09, 0.014, GOLD], [0.022, 0.045], [0.02, 0.16], [0.045, 0.19, GOLD.lightened(0.06)],
				[0.1, 0.36], [0.088, 0.36, GOLD.darkened(0.3)], [0.04, 0.2], [0.0, 0.19]], Vector3.ZERO, 14))


# A crown lying on xf: a band, six points, a stone under each.
static func g_crown(k: Dictionary, xf: Transform3D, bucket := "gold:LooseBits") -> void:
	_in(k, bucket, xf, func(t: SurfaceTool):
		P.lathe(t, [[0.13, 0.0, GOLD.darkened(0.25)], [0.146, 0.0, GOLD], [0.146, 0.085], [0.13, 0.085, GOLD.darkened(0.3)], [0.13, 0.0]], Vector3.ZERO, 18)
		for j in 6:
			var a := TAU * j / 6.0
			P.lathe(t, [[0.0, 0.0, GOLD.darkened(0.2)], [0.03, 0.0, GOLD.lightened(0.05)], [0.0, 0.09]], Vector3(cos(a) * 0.138, 0.085, sin(a) * 0.138), 6))
	for j in 6:
		var a := TAU * j / 6.0
		var col := [Color(0.8, 0.08, 0.14), Color(0.12, 0.3, 0.85)][j % 2] as Color
		_in(k, "gem:LooseGems", xf * Transform3D(Basis(), Vector3(cos(a) * 0.15, 0.045, sin(a) * 0.15)), func(t: SurfaceTool):
			P.blob(t, Vector3.ZERO, Vector3.ONE * 0.02, col, 0.0, 0.0, Color(-1, 0, 0), 4))


# An iron key (or a brass one) lying flat on xf, its bow toward -x: `len` long.
static func g_key(k: Dictionary, xf: Transform3D, len := 0.62, gilt := false) -> void:
	FK.place(k, xf, func(kk: Dictionary) -> void: FW.key(kk, len, gilt, fposmod(xf.origin.x * 9.0 + 0.1, 1.0)))


# ---------------------------------------------------------------- furniture

# An oak table on xf: a thick boarded top on four square legs joined by rails; `runner`: a linen cloth down it.
static func g_table(k: Dictionary, xf: Transform3D, w: float, d: float, h := 0.75, runner := false, pegs := true) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		var tt := 0.07
		_planks(t, Vector3(0, h - tt * 0.5, 0), Vector3(w, tt, d), maxi(3, int(roundf(w / 0.3))), OAK_L, false, int(w * 10.0 + d))
		for sz: float in [-1.0, 1.0]:   # the battens under the boards' ends
			P.sb(t, Vector3(0, h - tt - 0.03, sz * (d * 0.5 - 0.12)), Vector3(w - 0.12, 0.06, 0.08), 0.01, OAK_D, Basis(), 1)
		var lx := w * 0.5 - 0.12
		var lz := d * 0.5 - 0.12
		var leg := 0.11
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				P.sb(t, Vector3(sx * lx, (h - tt) * 0.5, sz * lz), Vector3(leg, h - tt, leg), 0.014, OAK, Basis(), 1)
			P.sb(t, Vector3(sx * lx, 0.2, 0.0), Vector3(0.05, 0.09, lz * 2.0), 0.01, OAK_D, Basis(), 1)
		P.sb(t, Vector3(0.0, 0.2, 0.0), Vector3(lx * 2.0, 0.07, 0.05), 0.01, OAK_D, Basis(), 1)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				if pegs:   # (not under a pile of coin: whatever lies loose on that table top gets spilled by E)
					_rivet(t, Vector3(sx * lx, h + 0.0005, sz * lz), Vector3.UP, 0.016, OAK_D.darkened(0.3)))
	if runner:
		_in(k, "cloth", xf, func(t: SurfaceTool):
			var cw := w * 0.5
			P.sb(t, Vector3(0, h + 0.005, 0), Vector3(cw, 0.012, d + 0.01), 0.005, WHITE, Basis(), 2)
			for sz: float in [-1.0, 1.0]:
				P.sb(t, Vector3(0, h - 0.12, sz * (d * 0.5 + 0.008)), Vector3(cw, 0.26, 0.012), 0.005, WHITE.darkened(0.04), Basis(), 2)
				for j in 9:   # a fringe
					P.hbox(t, Vector3(-cw * 0.5 + cw * (j + 0.5) / 9.0, h - 0.27, sz * (d * 0.5 + 0.008)), Vector3(cw / 22.0, 0.05, 0.008), WHITE.darkened(0.12)))


# What is left of a table (w x d): its top split in two and fallen in, a leg or two still standing.
static func g_table_broken(k: Dictionary, xf: Transform3D, w: float, d: float) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		var tt := 0.07
		var half := d * 0.5
		for sz: float in [-1.0, 1.0]:
			var tilt := Basis(Vector3.RIGHT, sz * 0.5) * Basis(Vector3.UP, sz * 0.12)
			P.into(t, Transform3D(tilt, Vector3(sz * 0.06, 0.34, sz * half * 0.52)), func(tt2: SurfaceTool):
				_planks(tt2, Vector3.ZERO, Vector3(w, tt, half * 0.94), maxi(3, int(roundf(w / 0.3))), OAK_L, false, int(sz) + 5))
		var lx := w * 0.5 - 0.12
		var lz := d * 0.5 - 0.12
		P.sb(t, Vector3(-lx, 0.34, -lz), Vector3(0.11, 0.68, 0.11), 0.014, OAK, Basis(), 1)
		P.sb(t, Vector3(lx, 0.34, lz), Vector3(0.11, 0.68, 0.11), 0.014, OAK, Basis(Vector3.BACK, 0.12), 1)
		P.sb(t, Vector3(lx - 0.1, 0.055, -lz * 0.6), Vector3(0.11, 0.68, 0.11), 0.014, OAK, Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, 0.5), 1)
		P.sb(t, Vector3(-lx + 0.25, 0.055, lz * 0.5), Vector3(0.11, 0.6, 0.11), 0.014, OAK, Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, 0.3), 1)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(w * 100.0)
		for j in 9:   # splinters
			var a := rng.randf() * TAU
			var r := rng.randf_range(0.2, 0.5) * minf(w, d)
			P.sb(t, Vector3(cos(a) * r, 0.02, sin(a) * r), Vector3(rng.randf_range(0.08, 0.2), 0.03, 0.04), 0.008, OAK_L.darkened(rng.randf() * 0.2),
					Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2)), 1))


static func g_chair(k: Dictionary, xf: Transform3D) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		var seat := 0.45
		var H := 0.92
		var f := 0.21
		for sx: float in [-1.0, 1.0]:
			P.sb(t, Vector3(sx * f, seat * 0.5, f), Vector3(0.07, seat, 0.07), 0.012, OAK, Basis(), 1)
			P.sb(t, Vector3(sx * f, H * 0.5, -f), Vector3(0.07, H, 0.07), 0.012, OAK, Basis(), 1)
			P.sb(t, Vector3(sx * f, 0.16, 0.0), Vector3(0.04, 0.06, f * 2.0), 0.008, OAK_D, Basis(), 1)
			P.lathe(t, [[0.0, 0.0, OAK_D], [0.04, 0.0], [0.045, 0.03], [0.025, 0.05], [0.0, 0.06]], Vector3(sx * f, H, -f), 10)
		P.sb(t, Vector3(0.0, 0.2, f), Vector3(f * 2.0, 0.05, 0.04), 0.008, OAK_D, Basis(), 1)
		_planks(t, Vector3(0, seat, 0.01), Vector3(0.54, 0.05, 0.5), 3, OAK_L, false, 2)
		# a boarded back with a shaped top rail and a pierced heart of a hole
		_planks(t, Vector3(0, seat + 0.2, -f), Vector3(f * 2.0 - 0.07, 0.3, 0.035), 3, OAK_L, false, 4)
		P.sb(t, Vector3(0, H - 0.07, -f), Vector3(f * 2.0 + 0.02, 0.11, 0.045), 0.02, OAK, Basis(), 2)
		P.into(t, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, seat + 0.22, -f + 0.019)), func(tt: SurfaceTool):
			P.lathe(tt, [[0.035, 0.0, Color(0.1, 0.07, 0.05)], [0.0, 0.0005]], Vector3.ZERO, 10)))


static func g_stool(k: Dictionary, xf: Transform3D) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		var h := 0.38
		P.slab(t, P.round_rect(0.56, 0.52, 0.04), h - 0.05, h, OAK_L, Vector3.ZERO, OAK_L.darkened(0.12))
		for sx: float in [-1.0, 1.0]:
			# splayed slab ends with a notch cut out of the foot, pegged through the top
			var lean := Basis(Vector3.BACK, sx * 0.14)
			P.sb(t, Vector3(sx * 0.19, (h - 0.05) * 0.5, 0.0), Vector3(0.05, h - 0.04, 0.46), 0.01, OAK, lean, 1)
			_rivet(t, Vector3(sx * 0.17, h + 0.0005, 0.08), Vector3.UP, 0.014, OAK_D.darkened(0.3))
			_rivet(t, Vector3(sx * 0.17, h + 0.0005, -0.08), Vector3.UP, 0.014, OAK_D.darkened(0.3))
		P.sb(t, Vector3(0.0, 0.16, 0.0), Vector3(0.38, 0.07, 0.04), 0.008, OAK_D, Basis(), 1))


# A cot on xf (its head at -z): a pegged frame, a straw mattress, a pillow and a folded blanket. `on_floor`: no
# frame, just the bedding. The pillow and blanket are parts of their own (the E action rumples the bed).
static func g_bed(k: Dictionary, xf: Transform3D, on_floor := false, tag := "0") -> void:
	var W := 1.12
	var L := 2.25
	var top := 0.12 if on_floor else 0.5
	if not on_floor:
		_in(k, "wood", xf, func(t: SurfaceTool):
			for sx: float in [-1.0, 1.0]:
				P.sb(t, Vector3(sx * (W * 0.5 - 0.05), 0.4, -L * 0.5 + 0.05), Vector3(0.1, 0.8, 0.1), 0.014, OAK, Basis(), 1)
				P.sb(t, Vector3(sx * (W * 0.5 - 0.05), 0.28, L * 0.5 - 0.05), Vector3(0.1, 0.56, 0.1), 0.014, OAK, Basis(), 1)
				P.sb(t, Vector3(sx * (W * 0.5 - 0.05), 0.32, 0.0), Vector3(0.06, 0.16, L - 0.2), 0.012, OAK_D, Basis(), 1)
			_planks(t, Vector3(0, 0.55, -L * 0.5 + 0.05), Vector3(W - 0.2, 0.36, 0.05), 3, OAK_L, false, 6)
			P.sb(t, Vector3(0, 0.38, L * 0.5 - 0.05), Vector3(W - 0.2, 0.2, 0.05), 0.012, OAK_L, Basis(), 1)
			_planks(t, Vector3(0, 0.34, 0.0), Vector3(W - 0.14, 0.03, L - 0.2), 7, OAK_D, true, 8))
	_in(k, "cloth", xf, func(t: SurfaceTool):
		# the mattress: a striped tick stuffed with straw, lumpy, a wisp or two poking out
		P.sb(t, Vector3(0, top - 0.06 if not on_floor else 0.06, 0.0), Vector3(W - 0.16, 0.14 if not on_floor else 0.12, L - 0.22), 0.05, Color(0.83, 0.77, 0.6), Basis(), 4)
		for j in 6:
			P.hbox(t, Vector3(-0.4 + 0.16 * j, top + 0.0105, 0.0), Vector3(0.03, 0.001, L - 0.34), Color(0.5, 0.42, 0.35))
		for j in 5:
			CP._tube(t, [Vector3(0.44 - 0.2 * (j % 2) * 4.4, top - 0.04, -0.7 + 0.35 * j), Vector3(0.52 - 0.24 * (j % 2) * 4.4, top - 0.07 + 0.02 * j, -0.66 + 0.35 * j)], [0.006, 0.003], Color(0.86, 0.74, 0.34), 4))
	_in(k, "cloth:Pillow" + tag, xf, func(t: SurfaceTool):
		P.sb(t, Vector3(0, top + 0.07, -L * 0.5 + 0.38), Vector3(0.7, 0.15, 0.42), 0.07, LINEN, Basis(Vector3.UP, 0.06), 4))
	_in(k, "cloth:Blanket" + tag, xf, func(t: SurfaceTool):
		P.sb(t, Vector3(0, top + 0.035, 0.38), Vector3(W - 0.2, 0.06, 1.1), 0.028, WOOL, Basis(), 3)
		P.sb(t, Vector3(0, top + 0.075, -0.1), Vector3(W - 0.22, 0.05, 0.3), 0.024, WOOL.lightened(0.06), Basis(), 3)   # its turned-back top
		for j in 3:
			P.hbox(t, Vector3(0, top + 0.066, 0.6 + 0.12 * j), Vector3(W - 0.24, 0.001, 0.03), WOOL.darkened(0.25)))


# A wall shelf on xf (its back to -z): a board on two shaped brackets.
static func g_shelf(k: Dictionary, xf: Transform3D, w: float, d := 0.36) -> void:
	# Each bracket is an upright flat against the wall, an arm under the board, and a brace between them whose
	# ends are let into both (Ted, Dec 2: the old brace stopped short of the upright and the upright stood a
	# centimetre off the wall: "it doesn't actually support, it has gaps"). The board's back is at z = -d/2.
	var back := -d * 0.5
	_in(k, "wood", xf, func(t: SurfaceTool):
		P.sb(t, Vector3(0, 0.275, 0.0), Vector3(w, 0.05, d), 0.012, OAK_L, Basis(), 1)
		for sx: float in [-1.0, 1.0]:
			var x := sx * (w * 0.5 - 0.12)
			P.sb(t, Vector3(x, 0.14, back + 0.025), Vector3(0.05, 0.28, 0.05), 0.006, OAK, Basis(), 1)
			var arm0 := back + 0.03
			var arm1 := d * 0.5 - 0.035
			P.sb(t, Vector3(x, 0.231, (arm0 + arm1) * 0.5), Vector3(0.044, 0.042, arm1 - arm0), 0.006, OAK, Basis(), 1)
			var a := Vector3(x, 0.035, back + 0.034)
			var b := Vector3(x, 0.226, back + 0.05 + (d - 0.09) * 0.6)
			var dir := b - a
			var ln := dir.length() + 0.05   # (2.5 cm buried at each end)
			P.sb(t, (a + b) * 0.5, Vector3(0.038, 0.038, ln), 0.006, OAK_D, Basis(Vector3.RIGHT, atan2(-dir.y, dir.z)), 1))
	_in(k, "iron", xf, func(t: SurfaceTool):   # (a nail head in each upright, two through each arm into the board)
		for sx: float in [-1.0, 1.0]:
			var x := sx * (w * 0.5 - 0.12)
			for y: float in [0.06, 0.2]:
				P.hbox(t, Vector3(x, y, back + 0.0505), Vector3(0.012, 0.012, 0.003), IRON)
			for zz: float in [back + 0.11, d * 0.5 - 0.08]:
				P.hbox(t, Vector3(x, 0.2085, zz), Vector3(0.011, 0.003, 0.011), IRON))


# ---------------------------------------------------------------- torches, arms, banners

# A torch standing on xf: a turned shaft, an iron cresset, rags wound round and soaked in pitch.
# Returns where its flame goes.
static func g_torch(k: Dictionary, xf: Transform3D) -> Vector3:
	var kk := {}
	var flame := FW.torch(kk)
	FK.place(k, xf, func(q: Dictionary) -> void: q.merge(kk))
	return xf * flame


# A flame that is always there (wall torches and candles on shelves: scenery nobody can light or snuff). The
# shared flame (flame_fx.gd, Dec 14: the torch's was a solid yellow cone), written straight into the bucket: its
# cards turn to the camera in the shader, so never through `_in` / P.into.
static func g_flame(k: Dictionary, at: Vector3, s := 1.0) -> void:
	FlameFX.add(_s(k, "flame"), at + Vector3(0, -0.008 * s, 0), 0.12 * s, 0.024 * s,
			{"seed": fposmod(at.x * 3.1 + at.z * 1.7 + at.y, 1.0), "embers": 0.5 if s > 2.0 else 0.0})


# A sword hanging point down from xf (the cross-guard at xf, the blade below it, the grip above): len overall.
static func g_sword(k: Dictionary, xf: Transform3D, len := 1.2, metal := Color(0.75, 0.77, 0.8), fittings := IRON, broken := false) -> void:
	var blade := len * (0.4 if broken else 0.78)
	_in(k, "steel", xf, func(t: SurfaceTool):
		var pts := [Vector2(-0.045, 0.0), Vector2(0.045, 0.0), Vector2(0.036, blade * 0.86), Vector2(0.0, blade), Vector2(-0.036, blade * 0.86)]
		if broken:
			pts = [Vector2(-0.045, 0.0), Vector2(0.045, 0.0), Vector2(0.04, blade * 0.9), Vector2(0.01, blade), Vector2(-0.015, blade * 0.86), Vector2(-0.04, blade * 0.95)]
		# (the outline is across and along the blade: hang it point down, flat to the wall)
		P.into(t, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(tt: SurfaceTool):
			P.slab(tt, pts, -0.008, 0.008, metal, Vector3.ZERO, metal.darkened(0.2))
			P.hbox(tt, Vector3(0.0, 0.0085, blade * 0.4), Vector3(0.012, 0.001, blade * 0.75), metal.darkened(0.25))))   # the fuller
	_in(k, "gold" if fittings == GOLD else "iron", xf, func(t: SurfaceTool):
		P.sb(t, Vector3(0, 0.0, 0), Vector3(0.3, 0.04, 0.045), 0.014, fittings, Basis(), 2)
		P.lathe(t, [[0.0, 0.0, fittings], [0.045, 0.0], [0.055, 0.03], [0.045, 0.07], [0.0, 0.085]], Vector3(0, len * 0.2, 0), 10))
	_in(k, "cloth", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.022, 0.0, Color(0.28, 0.17, 0.1)], [0.026, 0.05], [0.022, 0.1], [0.026, 0.15], [0.02, len * 0.2]], Vector3(0, 0.02, 0), 8))


# A heater shield hung flat to the wall, its middle at xf, facing +z: boards under paint, an iron rim, a cross
# of straps and a boss.
static func g_shield(k: Dictionary, xf: Transform3D, w: float, h: float, field := Color(0.55, 0.33, 0.22), metal := IRON, split := false) -> void:
	var half := []   # the right-hand half of the outline (x >= 0), from the top middle round to the point
	half.append(Vector2(0.0, h * 0.5))
	half.append(Vector2(w * 0.46, h * 0.5))
	half.append(Vector2(w * 0.5, h * 0.44))
	for j in 9:
		var a := PI * 0.5 * j / 8.0
		half.append(Vector2(w * 0.5 * cos(a), h * 0.1 - h * 0.6 * sin(a)))
	var outline := half.duplicate()
	for j in range(half.size() - 2, 0, -1):
		outline.append(Vector2(-half[j].x, half[j].y))
	var mb := "gold" if metal == GOLD else "iron"
	var stand := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)   # (outline: x and height; +90 degrees stands a slab up facing +z)
	var flat := []
	for q: Vector2 in outline:
		flat.append(Vector2(q.x, -q.y))
	_in(k, "wood", xf * stand, func(t: SurfaceTool):
		P.slab(t, flat, 0.0, 0.05, field, Vector3.ZERO, OAK_D)
		for j in range(-2, 3):   # the boards it is made of
			if j != 0:
				P.hbox(t, Vector3(w * 0.17 * j, 0.0505, -h * 0.05), Vector3(0.006, 0.001, h * (0.8 - 0.12 * absf(j))), field.darkened(0.3))
		if split:   # hacked: a gash down from the top edge
			P.hbox(t, Vector3(w * 0.12, 0.051, -h * 0.28), Vector3(0.03, 0.002, h * 0.42), Color(0.12, 0.08, 0.06), Basis(Vector3.UP, 0.12)))
	_in(k, mb, xf * stand, func(t: SurfaceTool):
		for j in flat.size():
			var a: Vector2 = flat[j]
			var b: Vector2 = flat[(j + 1) % flat.size()]
			P.tube(t, [Vector3(a.x, 0.03, a.y), Vector3(b.x, 0.03, b.y)], 0.028, metal, 6)
		P.hbox(t, Vector3(0.0, 0.056, -h * 0.02), Vector3(w * 0.09, 0.012, h * 0.92), metal.darkened(0.05))
		P.hbox(t, Vector3(0.0, 0.056, -h * 0.2), Vector3(w * 0.94, 0.012, w * 0.09), metal.darkened(0.05))
		P.lathe(t, [[0.11, 0.06, metal.darkened(0.1)], [0.1, 0.075, metal.lightened(0.08)], [0.06, 0.11], [0.0, 0.125]], Vector3(0.0, 0.0, -h * 0.2), 14)
		for q: Vector2 in [Vector2(0, -0.42), Vector2(0, 0.22), Vector2(-0.4, -0.2), Vector2(0.4, -0.2)]:
			_rivet(t, Vector3(q.x * w, 0.062, q.y * h), Vector3.UP, 0.016, metal.darkened(0.3)))


# A banner hung from a rod, its bottom middle at xf, facing +z: w wide, h tall, heavy cloth that hangs in folds and
# ends in a swallow tail. pattern: "" plain, "A" quartered with white, "B" white over colour, "C" a coloured chief
# on white. The rod is `rod` wide (0: none, when several banners share one).
static func g_banner(k: Dictionary, xf: Transform3D, w: float, h: float, colour: String, pattern := "", rod := -1.0) -> void:
	var col: Color = CLOTH[colour]
	var top := h - 0.09
	var cols := 8
	var rows := 12
	_in(k, "flag", xf, func(t: SurfaceTool):
		var pt := func(i: int, j: int) -> Vector3:
			var u := float(i) / cols
			var v := float(j) / rows
			var bottom := 0.04 + 0.22 * (1.0 - absf(2.0 * u - 1.0))   # (a swallow tail: the middle is cut up into a V)
			return Vector3((u - 0.5) * w * (1.0 - 0.04 * v), lerpf(top, bottom, v), 0.03 + (0.035 * sin(u * TAU * 1.5 + v * 3.0) + 0.02 * sin(u * 9.0 - v * 5.0)) * (0.25 + 0.75 * v))
		for j in rows:
			for i in cols:
				var u := (i + 0.5) / cols
				var v := (j + 0.5) / rows
				var c := col
				match pattern:
					"A": c = col if (u < 0.5) == (v < 0.5) else WHITE
					"B": c = WHITE if v < 0.5 else col
					"C": c = col if v < 0.334 else WHITE
				if i == 0 or i == cols - 1:
					c = c.darkened(0.22)   # a woven border down each side
				CP._quad(t, pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1), c, Vector3.BACK)
		# the sleeve the rod goes through
		P.sb(t, Vector3(0, h - 0.06, 0.03), Vector3(w * 0.98, 0.09, 0.05), 0.02, col.darkened(0.12) if pattern != "B" else WHITE.darkened(0.1), Basis(), 2))
	if rod != 0.0:
		g_rod(k, xf * Transform3D(Basis(), Vector3(0, h - 0.06, 0.03)), w + 0.02 if rod < 0.0 else rod)


# A banner rod (along x, its middle at xf) with a turned finial each end, on two iron wall brackets.
static func g_rod(k: Dictionary, xf: Transform3D, len: float) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		# (the rod's ends are the finials' own floors)
		P.tube(t, [Vector3(-len * 0.5, 0, 0), Vector3(len * 0.5, 0, 0)], 0.022, OAK_D, 8, 0)
		for sx: float in [-1.0, 1.0]:
			P.into(t, Transform3D(Basis(Vector3.BACK, -PI * 0.5 * sx), Vector3(sx * len * 0.5, 0, 0)), func(tt: SurfaceTool):
				P.lathe(tt, [[0.0, 0.0, OAK_D.darkened(0.1)], [0.022, 0.0, OAK_D], [0.034, 0.008], [0.02, 0.02], [0.034, 0.036], [0.018, 0.052], [0.0, 0.06]], Vector3.ZERO, 10)))
	_in(k, "iron", xf, func(t: SurfaceTool):
		for sx: float in [-1.0, 1.0]:
			P.tube(t, [Vector3(sx * (len * 0.5 - 0.1), 0.0, -0.12), Vector3(sx * (len * 0.5 - 0.1), 0.0, 0.0)], 0.012, IRON, 6)
			P.sb(t, Vector3(sx * (len * 0.5 - 0.1), 0.0, -0.125), Vector3(0.06, 0.1, 0.012), 0.004, IRON_D, Basis(), 1)
			CP._ring(t, Vector3(sx * (len * 0.5 - 0.1), 0.0, 0.0), 0.03, 0.008, IRON, 10, 4))


# ---------------------------------------------------------------- every piece

# (banners, shields with swords: finish_banners.gd)
static func _finished(root: Node3D, id: String) -> void:
	var fin: GDScript = load("res://scripts/finish_banners.gd")
	if fin.live:
		fin.piece(root, id)
	else:
		_piece(root, id)


static func _piece(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void: _compose(k, id.get_slice("/", 1)))


# A plate of food on xf: a roast joint with mash and greens (rich), or the scraps of one.
static func g_meal(k: Dictionary, xf: Transform3D, rich: bool) -> void:
	g_plate(k, xf)
	FK.place(k, xf, func(kk: Dictionary) -> void:
		FK.place(kk, _t(Vector3(0.1 if rich else 0.02, 0.0215, 0.09 if rich else 0.02), 0.4, 0.72), func(q: Dictionary) -> void: FF.mash(q, 0.21 if rich else 0.17, 0.1 if rich else 0.055, 0.3, 1))
		FF.peas(kk, Vector3(-0.13, 0.0215, 0.13), 0.02, 12 if rich else 6, 0.075)
		if rich:
			FK.place(kk, Transform3D(Basis(Vector3.UP, 2.4) * Basis(Vector3.BACK, 0.5).scaled(Vector3.ONE * 0.62), Vector3(-0.06, 0.1, -0.08)), func(q: Dictionary) -> void: FF.ham(q, "cooked", 1.04, 0.3, 0.4, 1))
		else:   # a gnawed bone
			FF.shank(kk, Vector3(-0.05, 0.047, -0.115), Vector3(0.05, 0.047, -0.15), 0.018, FF.BONE, 0.2)
			FF.shank(kk, Vector3(-0.05, 0.047, -0.115), Vector3(-0.15, 0.047, -0.08), 0.018, FF.BONE, 0.3))


# Things laid along a table top (its surface at xf, `len` long along z): plates, a meal or two, bottles.
static func _table_spread(k: Dictionary, xf: Transform3D, len: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var places := int(roundf(len / 0.75))
	for i in places:
		var z := -len * 0.5 + len * (i + 0.5) / places
		var x := 0.28 * (1.0 if i % 2 == 0 else -1.0)
		match (i + seed) % 4:
			0: g_meal(k, xf * _t(Vector3(x, 0, z), rng.randf() * TAU, 0.82), true)
			1:
				for j in 3:
					g_plate(k, xf * _t(Vector3(x + 0.003 * j, STACK_STEP * 0.8 * j, z), rng.randf() * TAU, 0.8), "", j == 1)   # (nested: Dec 15)
			2: g_meal(k, xf * _t(Vector3(x, 0, z), rng.randf() * TAU, 0.8), false)
			3: g_plate(k, xf * _t(Vector3(x, 0, z), 0.0, 0.5))
		g_bottle(k, xf * _t(Vector3(-x * 0.9, 0, z + 0.12), rng.randf() * TAU, 0.75), ["A", "B", "C"][(i + seed) % 3], "green" if i % 2 == 0 else "brown")


static func _compose(k: Dictionary, name: String) -> void:
	var here := Transform3D.IDENTITY
	if name.begins_with("banner_"):
		var colour := name.get_slice("_", name.get_slice_count("_") - 1)
		if "triple" in name:
			g_rod(k, _t(Vector3(0, 2.34, 0.03)), 2.6)
			g_banner(k, _t(Vector3(-0.9, 0.5, 0)), 0.7, 1.9, colour, "", 0.0)
			g_banner(k, here, 0.9, 2.4, colour, "", 0.0)
			g_banner(k, _t(Vector3(0.9, 0.5, 0)), 0.7, 1.9, colour, "", 0.0)
		elif "thin" in name:
			g_banner(k, here, 0.6, 2.38, colour)
		elif "shield" in name:
			g_banner(k, here, 1.1, 2.4, colour)
			g_sword(k, Transform3D(Basis(Vector3.BACK, 0.75), Vector3(-0.45, 1.75, 0.1)), 1.5)
			g_sword(k, Transform3D(Basis(Vector3.BACK, -0.75), Vector3(0.45, 1.75, 0.1)), 1.5)
			g_shield(k, _t(Vector3(0, 1.35, 0.12)), 0.72, 0.9)
		else:
			var pattern := name.get_slice("_", 1).trim_prefix("pattern") if "pattern" in name else ""
			g_banner(k, here, 1.0, 2.4, colour, pattern)
		return
	if name.begins_with("bottle_"):
		g_bottle(k, here, name.get_slice("_", 1), name.get_slice("_", name.get_slice_count("_") - 1), "labeled" in name)
		return
	if name.begins_with("trunk_"):
		var sz: Vector3 = {"large": Vector3(1.12, 0.75, 0.97), "medium": Vector3(0.71, 0.55, 0.66), "small": Vector3(0.51, 0.36, 0.44)}[name.get_slice("_", 1)]
		var kind := name.get_slice("_", 2)
		g_trunk(k, here, sz.x, sz.y, sz.z, GREY_WOOD if kind == "B" else Color(0.55, 0.33, 0.21), 3 if kind == "C" else 2, IRON, "trunk_lid")
		return
	match name:
		"barrel_large": g_barrel(k, here, 0.675, 1.5)
		"barrel_small": g_barrel(k, here, 0.375, 0.76)
		"barrel_small_stack":
			var lie := Basis(Vector3.RIGHT, PI * 0.5)
			var r := 0.345
			for b: Vector3 in [Vector3(-r, r, 0), Vector3(r, r, 0), Vector3(0, r + r * 1.732, 0)]:
				g_barrel(k, Transform3D(lie * Basis(Vector3.UP, b.x * 2.0), b + Vector3(0, 0, -0.37)), r, 0.74)
			_in(k, "wood", here, func(t: SurfaceTool):
				for sx: float in [-1.0, 1.0]:
					P.sb(t, Vector3(sx * r * 1.86, 0.05, 0.0), Vector3(0.12, 0.1, 0.5), 0.01, OAK_D, Basis(Vector3.BACK, sx * 0.5), 1))
		"barrel_large_decorated":
			g_barrel(k, here, 0.675, 1.5)
			g_candle(k, _t(Vector3(-0.12, 1.465, 0.1)), 0.07, 0.4)
			g_candle(k, _t(Vector3(0.06, 1.465, 0.22)), 0.055, 0.28, true)
			g_bottle(k, _t(Vector3(0.12, 1.465, -0.16), 0.4, 0.75), "B", "brown")
			g_bottle(k, Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, 0.4), Vector3(0.9, 0.1, 0.25)).scaled_local(Vector3.ONE * 0.75), "A", "brown")
		"keg": g_keg(k, here)
		"keg_decorated":
			g_keg(k, _t(Vector3(-0.62, 0, 0)))
			g_table(k, _t(Vector3(0.9, 0, 0.1)), 0.75, 0.75, 0.6)
			g_bottle(k, _t(Vector3(0.75, 0.6, 0.0), 0.0, 0.8), "B", "green")
			g_bottle(k, _t(Vector3(1.05, 0.6, 0.22), 1.0, 0.8), "C", "green")
			g_plate(k, _t(Vector3(1.0, 0.6, -0.12), 0.0, 0.5))
		"box_large": g_box(k, here, 1.12)
		"box_small": g_box(k, here, 0.75)
		"box_small_decorated":
			g_box(k, _t(Vector3(-0.16, 0, -0.16)), 0.75)
			g_trunk(k, _t(Vector3(-0.2, 0.75, -0.2), 0.3), 0.51, 0.36, 0.44, Color(0.55, 0.33, 0.21))
			g_coins(k, _t(Vector3(0.1, 0.75, 0.02)), [[0.0, 0.0, 7]], 0, 2)
			g_coins(k, _t(Vector3(0.36, 0, 0.3)), [[0.0, 0.0, 9], [-0.2, 0.1, 5], [0.08, -0.24, 12]], 0, 3)
		"box_stacked":
			g_box(k, _t(Vector3(-0.7, 0, -0.75)), 1.12)
			g_box(k, _t(Vector3(-0.72, 1.12, -0.72), 0.2), 1.12)
			g_box(k, _t(Vector3(-0.85, 0, 0.5), -0.15), 0.75)
			g_barrel(k, _t(Vector3(0.6, 0, -0.55)), 0.62, 1.38)
			g_barrel(k, _t(Vector3(0.75, 0, 0.75)), 0.34, 0.7)
			g_trunk(k, _t(Vector3(-0.8, 0.75, 0.5), 0.4), 0.71, 0.55, 0.66, GREY_WOOD)
			g_bottle(k, _t(Vector3(0.05, 0, 0.95), 0.3), "C", "green")
			g_bottle(k, _t(Vector3(0.3, 0, 1.2), 1.3), "A", "green")
			g_bottle(k, _t(Vector3(0.6, 1.38, -0.5), 0.3, 0.8), "B", "brown")
		"crates_stacked":
			g_crate(k, _t(Vector3(-0.15, 0, -0.15)), 1.1, 0.5, 1.1)
			g_crate(k, _t(Vector3(-0.2, 0.5, -0.2), 0.35), 1.0, 0.5, 1.0)
			g_crate(k, _t(Vector3(-0.18, 1.0, -0.18), -0.2), 0.8, 0.4, 0.8)
			g_box(k, _t(Vector3(0.45, 0, 0.5), 0.2), 0.6)
			g_bottle(k, _t(Vector3(-0.1, 1.05, -0.15), 0.0, 0.8), "A", "brown")
			g_bottle(k, _t(Vector3(-0.42, 0, 0.6), 0.9), "C", "brown")
		"bed_frame": g_bed(k, here)
		"bed_floor": g_bed(k, here, true)
		"bed_decorated":
			g_bed(k, _t(Vector3(-0.42, 0, 0)))
			g_table(k, _t(Vector3(0.6, 0, -0.75)), 0.6, 0.6, 0.62)
			k["flames"] = [g_candle(k, _t(Vector3(0.52, 0.62, -0.82)), 0.06, 0.42)]
			g_bottle(k, _t(Vector3(0.72, 0.62, -0.66), 0.5, 0.7), "A", "brown")
			g_box(k, _t(Vector3(0.62, 0, 0.35), 0.1), 0.45)
			g_plate(k, _t(Vector3(0.62, 0.45, 0.35), 0.0, 0.55))
		"candle", "candle_lit": k["flames"] = [g_candle(k, here, 0.11, 0.6)]
		"candle_melted": k["flames"] = [g_candle(k, here, 0.07, 0.42, true)]
		"candle_thin": g_candle(k, here, 0.066, 0.6)   # (scenery since Dec 20: nothing for E to light)
		"candle_thin_lit": g_flame(k, g_candle(k, here, 0.066, 0.6), 1.3)
		"candle_triple":
			k["flames"] = [g_candle(k, _t(Vector3(-0.09, 0, 0.0)), 0.085, 0.6), g_candle(k, _t(Vector3(0.09, 0, -0.03)), 0.075, 0.44), g_candle(k, _t(Vector3(0.03, 0, 0.08)), 0.06, 0.3, true)]
		"chair": g_chair(k, here)
		"stool": g_stool(k, here)
		"chest": g_trunk(k, here, 1.27, 0.97, 1.08, OAK, 2, IRON, "chest_lid")
		"chest_gold": g_trunk(k, here, 1.27, 0.97, 1.08, Color(0.5, 0.2, 0.16), 2, GOLD, "chest_lid")
		"coin": g_coin(k, _t(Vector3.ZERO, 0.0, 1.28), 0.105, 0.03, true)
		"coin_stack_small": g_coins(k, here, [[-0.2, 0.12, 6], [0.16, -0.14, 9], [0.2, 0.17, 4]], 2, 1)
		"coin_stack_medium": g_coins(k, here, [[-0.18, 0.24, 8], [0.14, -0.24, 15], [0.2, 0.2, 6], [-0.16, -0.2, 10]], 0, 2)
		"coin_stack_large":
			g_coins(k, here, [[-0.36, 0.24, 14], [0.0, 0.0, 27], [0.36, -0.3, 18], [0.38, 0.26, 9], [-0.34, -0.32, 21], [0.02, 0.5, 7], [-0.04, -0.5, 11]], 0, 3)
		"coin_heap":
			g_heap(k, here, 1.15, 0.72, 230, 9, 1)
			g_goblet(k, Transform3D(Basis(Vector3.BACK, 0.5), Vector3(0.45, 0.5, 0.3)))
			g_crown(k, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(-0.3, 0.6, -0.2)))
		"coin_hoard":
			g_heap(k, here, 2.3, 1.45, 620, 22, 2, 8)
			g_trunk(k, Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.BACK, 0.12), Vector3(0.95, 0.55, 0.75)), 1.27, 0.97, 1.08, Color(0.5, 0.2, 0.16), 2, GOLD)
			g_trunk(k, Transform3D(Basis(Vector3.UP, -2.2) * Basis(Vector3.RIGHT, 0.4), Vector3(-1.15, 0.5, -0.7)), 0.95, 0.7, 0.75, OAK, 2, IRON)
			g_coins(k, Transform3D(Basis(), Vector3(0.0, 1.44, 0.0)), [[0.0, 0.0, 9], [0.22, 0.1, 5], [-0.14, 0.2, 7]], 0, 7)
			for j in 5:
				var a := 0.9 + 1.25 * j
				var t := 0.3 + 0.11 * j
				g_goblet(k, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.35 + 0.25 * (j % 3)), Vector3(cos(a) * 2.3 * t, 1.45 * _heap_y(t) + 0.02, sin(a) * 2.3 * t * 0.92)))
			g_crown(k, Transform3D(Basis(Vector3.BACK, -0.4), Vector3(-0.55, 1.2, 0.5)))
			g_crown(k, Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0.7, 0.9, -1.0)))
		"key": g_key(k, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.15, 0)))
		"keyring":
			FW.hoop(k, Vector3(-0.08, 0.025, -0.14), 0.26, 0.017)
			for j in 3:
				g_key(k, Transform3D(Basis(Vector3.UP, -0.9 - 0.42 * j), Vector3(0.08 + 0.05 * j, 0.03 * j, 0.14 + 0.07 * j)), 0.56)
		"keyring_hanging":
			_in(k, "iron", here, func(t: SurfaceTool):
				P.sb(t, Vector3(0, 0.86, -0.12), Vector3(0.1, 0.12, 0.02), 0.006, IRON_D, Basis(), 1)
				P.tube(t, [Vector3(0, 0.86, -0.11), Vector3(0, 0.86, 0.0), Vector3(0, 0.9, 0.03)], 0.014, IRON, 6))
			FW.hoop(k, Vector3(0, 0.68, 0.0), 0.17, 0.014, Basis(Vector3.RIGHT, PI * 0.5))
			for j in 3:
				var swing := Basis(Vector3.BACK, -PI * 0.5 + 0.22 * (j - 1)) * Basis(Vector3.RIGHT, PI * 0.5)
				g_key(k, Transform3D(swing, Vector3(0.06 * (j - 1), 0.28, 0.02 * (j - 1))), 0.5, j == 1)
		"plate": g_plate(k, here)
		"plate_small": g_plate(k, _t(Vector3.ZERO, 0.0, 0.5))
		"plate_stack":
			# (Dec 15, Ted's wife: plates are dished, so a stack nests: the bottom one shows its full height and each
			# one above barely more than its rim. A plate's foot sits in the well of the one under it, STACK_STEP up;
			# thirteen of them make the KayKit stack's height. The top four are parts of their own: they hop.)
			for j in STACK_PLATES:
				var top := j - (STACK_PLATES - 4)
				g_plate(k, _t(Vector3(0.003 * sin(j * 2.3), STACK_STEP * j, 0.003 * cos(j * 1.9)), 0.5 * j), "Plate%d" % top if top >= 0 else "", j > 0 and top < -1)
		"plate_food_A": g_meal(k, here, true)
		"plate_food_B": g_meal(k, here, false)
		"shelves":
			g_shelf(k, here, 1.5)
			g_shelf(k, _t(Vector3(0, 1.1, 0)), 1.5)
			_in(k, "wood", here, func(t: SurfaceTool):
				for sx: float in [-1.0, 1.0]:
					P.sb(t, Vector3(sx * 0.63, 0.7, -0.15), Vector3(0.05, 1.4, 0.05), 0.01, OAK, Basis(), 1))
		"shelf_large": g_shelf(k, here, 1.5)
		"shelf_small": g_shelf(k, here, 0.75)
		"shelf_small_candles":
			g_shelf(k, here, 0.75)
			for c: Array in [[-0.2, 0.02, 0.085, 0.42], [0.02, -0.04, 0.07, 0.3], [0.2, 0.04, 0.06, 0.2]]:
				g_flame(k, g_candle(k, _t(Vector3(c[0], 0.3, c[1])), c[2], c[3], c[3] < 0.25), 1.3)
		"table_medium": g_table(k, here, 1.5, 1.5)
		"table_medium_tablecloth": g_table(k, here, 1.5, 1.5, 0.75, true)
		"table_small": g_table(k, here, 0.75, 0.75)
		"table_long": g_table(k, here, 1.5, 3.0)
		"table_long_tablecloth": g_table(k, here, 1.5, 3.0, 0.75, true)
		"table_medium_broken": g_table_broken(k, here, 1.5, 1.5)
		"table_long_broken": g_table_broken(k, here, 1.5, 3.0)
		"table_medium_decorated_A":
			g_table(k, here, 1.5, 1.5)
			_table_spread(k, _t(Vector3(0, 0.75, 0)), 1.3, 1)
		"table_medium_tablecloth_decorated_B":
			g_table(k, here, 1.5, 1.5, 0.75, true)
			_table_spread(k, _t(Vector3(0, 0.762, 0)), 1.3, 2)
		"table_long_decorated_A":
			g_table(k, here, 1.5, 3.0)
			_table_spread(k, _t(Vector3(0, 0.75, 0)), 2.8, 3)
		"table_long_tablecloth_decorated_A":
			g_table(k, here, 1.5, 3.0, 0.75, true)
			_table_spread(k, _t(Vector3(0, 0.762, 0)), 2.8, 4)
		"table_long_decorated_C":
			# the cellarer's table: a small keg in its cradle, a barrel on end, bottles and plates
			g_table(k, here, 1.5, 3.0)
			g_keg(k, Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 0.72), Vector3(0.0, 0.75, -0.75)))
			g_barrel(k, _t(Vector3(0.2, 0.75, 0.55)), 0.3, 0.62)
			for j in 3:
				g_bottle(k, _t(Vector3(-0.42 + 0.14 * j, 0.75, 1.1 - 0.12 * j), 0.5 * j, 0.75), ["C", "B", "A"][j], "green")
			for j in 3:
				g_plate(k, _t(Vector3(-0.35, 0.75 + STACK_STEP * 0.7 * j, 0.2), 0.3 * j, 0.7), "", j == 1)   # (nested: Dec 15)
		"table_small_decorated_A":
			g_table(k, here, 0.75, 0.75)
			FW.hoop(k, Vector3(-0.05, 0.77, 0.05), 0.2, 0.015)
			for j in 3:
				g_key(k, Transform3D(Basis(Vector3.UP, -0.6 - 0.5 * j), Vector3(0.1 + 0.03 * j, 0.75 + 0.03 * j, 0.14 + 0.04 * j)), 0.42)
			k["flames"] = [g_candle(k, _t(Vector3(0.2, 0.75, -0.22)), 0.06, 0.4)]
		"table_small_decorated_B":
			g_table(k, here, 0.75, 0.75, 0.75, false, false)
			g_coins(k, _t(Vector3(0, 0.751, 0)), [[-0.14, -0.1, 20], [0.12, 0.04, 27], [-0.06, 0.18, 13], [0.18, -0.2, 8]], 0, 4)
		"torch", "torch_lit":
			k["flames"] = [g_torch(k, here)]
			k["flame_size"] = 2.6
		"torch_mounted":
			# held out from the wall in an iron sconce, burning
			var lean := Transform3D(Basis(Vector3.RIGHT, 0.32).scaled(Vector3.ONE * 0.86), Vector3(0, 0.0, -0.1))
			g_flame(k, g_torch(k, lean) + Vector3(0, -0.02, 0), 2.6)
			_in(k, "iron", here, func(t: SurfaceTool):
				P.sb(t, Vector3(0, 0.3, -0.21), Vector3(0.12, 0.3, 0.02), 0.006, IRON_D, Basis(), 1)
				CP._ring(t, lean * Vector3(0, 0.3, 0), 0.045, 0.012, IRON, 12, 5)
				P.tube(t, [Vector3(0, 0.3, -0.2), lean * Vector3(0, 0.3, -0.05)], 0.014, IRON, 6))
		"sword_shield", "sword_shield_gold", "sword_shield_broken":
			var gold := name.ends_with("_gold")
			var broken := name.ends_with("_broken")
			var metal := GOLD if gold else IRON
			g_sword(k, Transform3D(Basis(Vector3.BACK, 0.9 if not broken else 0.3), Vector3(-0.5 if not broken else -0.2, 0.92 if not broken else 1.25, 0.04)), 1.55, Color(0.75, 0.77, 0.8), metal, broken)
			if not broken:
				g_sword(k, Transform3D(Basis(Vector3.BACK, -0.9), Vector3(0.5, 0.92, 0.04)), 1.55, Color(0.75, 0.77, 0.8), metal)
			g_shield(k, _t(Vector3(0, 0.62, 0.08)), 0.9, 1.15, Color(0.7, 0.16, 0.12) if gold else Color(0.55, 0.33, 0.22), metal, broken)
