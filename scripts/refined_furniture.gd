# The furniture set, refined (Sara, Nov 27: "refine all furniture to match the refinement level and style of the
# buildings"). Same sizes and footprints as the KayKit Furniture models they replace (refined_models.gd routes
# "furniture/..." here; Models._raw builds them). Real joinery in warm oak (plank tops, turned legs, aprons and
# stretchers), soft upholstery with tufted buttons and piping, made beds, brass knobs, terracotta pots, framed
# little paintings, braided and patterned rugs with fringes.
# Parts that the E animations move are their own named meshes (prop_animator.gd `_named_parts`): Pillow*,
# Blanket*, Seat*, LampShade, LampBulb, Picture.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const Potting = preload("res://scripts/potting.gd")
const RM = preload("res://scripts/refined_models.gd")

const BUILDERS := {
	"furniture/armchair": "_home", "furniture/armchair_pillows": "_home", "furniture/couch": "_home",
	"furniture/couch_pillows": "_home",
	"furniture/bed_double_A": "_home", "furniture/bed_double_B": "_home", "furniture/bed_single_A": "_home",
	"furniture/bed_single_B": "_home",
	"furniture/book_set": "_books", "furniture/book_single": "_books",
	"furniture/cabinet_medium": "_home", "furniture/cabinet_medium_decorated": "_home",
	"furniture/cabinet_small": "_home", "furniture/cabinet_small_decorated": "_home",
	"furniture/cactus_medium_A": "_cactus", "furniture/cactus_medium_B": "_cactus", "furniture/cactus_small_A": "_cactus",
	"furniture/cactus_small_B": "_cactus",
	"furniture/chair_A": "_home", "furniture/chair_A_wood": "_home", "furniture/chair_B": "_home",
	"furniture/chair_B_wood": "_home", "furniture/chair_C": "_home",
	"furniture/chair_stool": "_home", "furniture/chair_stool_wood": "_home",
	"furniture/lamp_standing": "_lamp", "furniture/lamp_table": "_lamp",
	"furniture/pictureframe_large_A": "_home", "furniture/pictureframe_large_B": "_home",
	"furniture/pictureframe_medium": "_home", "furniture/pictureframe_small_A": "_home",
	"furniture/pictureframe_small_B": "_home", "furniture/pictureframe_small_C": "_home",
	"furniture/pictureframe_standing_A": "_home", "furniture/pictureframe_standing_B": "_home",
	"furniture/pillow_A": "_home", "furniture/pillow_B": "_home",
	"furniture/rug_oval_A": "_home", "furniture/rug_oval_B": "_home", "furniture/rug_rectangle_A": "_home",
	"furniture/rug_rectangle_B": "_home", "furniture/rug_rectangle_stripes_A": "_home",
	"furniture/rug_rectangle_stripes_B": "_home",
	"furniture/shelf_A_big": "_home", "furniture/shelf_A_small": "_home", "furniture/shelf_B_large": "_home",
	"furniture/shelf_B_large_decorated": "_home", "furniture/shelf_B_small": "_home",
	"furniture/shelf_B_small_decorated": "_home",
	"furniture/table_low": "_home", "furniture/table_medium": "_home", "furniture/table_medium_long": "_home",
	"furniture/table_small": "_home",
}

const BLUE := Color("5f9bcd")
const CREAM := Color(0.95, 0.92, 0.85)
const BRASS := Color(0.86, 0.68, 0.32)
const TERRA := Color(0.78, 0.43, 0.26)


# ---------------------------------------------------------------- the kit

# One SurfaceTool per material ("wood", "cloth", ...); "cloth:Pillow0" is a part of its own, named Pillow0.
static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = CP._begin()
	return k[m]


static func _done(k: Dictionary) -> Array:
	var out := []
	for m in k:
		out.append([m, CP._end(k[m], true)])
	return out


static func _mat(m: String) -> Material:
	match m.get_slice(":", 0):
		"wood": return CP._vmat("wood", 0.7)
		"cloth": return CP._vmat("cloth", 0.95)
		"shade": return CP._vmat("cloth", 0.9, -1.0, true)
		"rug": return CP._vmat("cloth", 0.98)
		"paint": return RM._paint(Color.WHITE, 0.4, 0.0)
		"metal": return RM._paint(Color.WHITE, 0.35, 0.75)
		"clay", "soil": return Potting.material(m)
		"plant": return CP._vmat("plant", 0.55)
		"paper": return CP._vmat("", 0.9)
	return CP._vmat("", 0.8)


static func _put_all(root: Node3D, parts: Array) -> void:
	for p in parts:
		var key: String = p[0]
		var mi := RM._put(root, p[1], _mat(key))
		if ":" in key:
			mi.name = key.get_slice(":", 1)


static func _make(root: Node3D, id: String, build: Callable) -> void:
	_put_all(root, RM._cached("f_" + id, func() -> Array:
		var k := {}
		build.call(k)
		return _done(k)))


# Another piece of the set, standing on this one (decorated cabinets and shelves).
static func _sub(root: Node3D, id: String, at: Vector3, yaw := 0.0, k := 1.0) -> void:
	var n := Node3D.new()
	root.add_child(n)
	var me: GDScript = load("res://scripts/refined_furniture.gd")
	me.call(BUILDERS[id], n, id)
	n.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * k), at)


# Rebuilt at the finish of the crowns (Dec 23): finish_home.gd.
static func _home(root: Node3D, id: String) -> void:
	load("res://scripts/finish_home.gd").make(root, id)


# ---------------------------------------------------------------- cacti in terracotta pots

# (Dec 20, Ted: "the pots and dirt are weaker resolution": thrown pots with a foot, a rolled rim and a lime bloom, crumbly
# soil heaped round the stems (potting.gd); and the plants rounded to match, their spines standing in tufts on the ribs
# (they stood in the air round the thinner stems). Same sizes, same plants.)
static func _cactus(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var medium := "medium" in id
		var b := id.ends_with("_B")
		var pot := _s(k, "clay")
		var pl := _s(k, "plant")
		var R := 0.3 if medium else 0.17
		var h := 0.3 if medium else 0.2
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		var tc := Potting.TERRA
		var clay := func(c: Color, a: float) -> Color: return Color(c.r, c.g, c.b, a)
		var body: Color = clay.call(tc, 0.7)
		var rim: Color = clay.call(tc.lightened(0.05), 1.0)
		var inside: Color = clay.call(tc.darkened(0.22), 0.5)
		P.lathe(pot, [[0.0, 0.0, clay.call(tc.darkened(0.25), 0.0)], [R * 0.68, 0.0], [R * 0.72, h * 0.012, body], [R * 0.735, h * 0.05],
				[R * 0.725, h * 0.075], [R * 0.745, h * 0.13], [R * 0.8, h * 0.4], [R * 0.862, h * 0.7], [R * 0.872, h * 0.755],
				[R * 0.9, h * 0.768, rim], [R * 0.972, h * 0.783], [R * 0.997, h * 0.81], [R * 1.008, h * 0.86], [R * 1.01, h * 0.93], [R * 1.002, h * 0.975],
				[R * 0.98, h * 0.996], [R * 0.95, h], [R * 0.918, h * 0.985], [R * 0.905, h * 0.955, inside], [R * 0.9, h * 0.84], [0.0, h * 0.84]], Vector3.ZERO, 40 if medium else 32)
		var top := h * 0.93
		# the plants: [path of the stem, radius along it, ribs, the ribs' depth]
		var stems := []
		if medium and not b:
			stems = [_column(Vector3(0, top, 0), 0.085, 0.31), _arm(Vector3(0, top + 0.15, 0), 1.0, 0.05, 0.11, 0.1),
					_column(Vector3(-0.15, top, 0.06), 0.06, 0.19), _column(Vector3(0.12, top, -0.12), 0.055, 0.14)]
		elif medium:
			stems = [_round(Vector3(0, top, 0), 0.2, 0.29, 14), _round(Vector3(0.19, top, 0.1), 0.09, 0.12, 10)]
		elif not b:
			stems = [_column(Vector3(0, top, 0), 0.06, 0.2), _arm(Vector3(0, top + 0.1, 0), -1.0, 0.035, 0.08, 0.07)]
		else:
			stems = [_round(Vector3(0, top, 0), 0.12, 0.19, 12)]
		var feet := []
		for s: Array in stems:
			var foot: Vector3 = s[0][0]
			if foot.y <= top + 0.001:
				feet.append([Vector2(foot.x, foot.z), s[1][1]])
			_stem(pl, s, rng, 1.0 if medium else 0.72)
		Potting.soil(_s(k, "soil"), Vector3(0, h * 0.9, 0), R * 0.904, h * 0.045, Potting.SOIL, 3 if medium else 5, 40 if medium else 32, feet)
		if b:   # flowers on the crown: two rings of petals round a yellow heart
			var pink := Color(0.95, 0.4, 0.6)
			var fy := top + (0.29 if medium else 0.19)
			for f in 3 if medium else 1:
				var fa := TAU * f / 3.0 + 0.3
				var fp := Vector3(cos(fa) * 0.05, fy - 0.012, sin(fa) * 0.05) if medium else Vector3(0, fy - 0.006, 0)
				for ring in 2:
					for p in 8:
						var pa := TAU * (p + 0.5 * ring) / 8.0
						var d := Vector3(cos(pa), 0, sin(pa))
						var out := [0.021, 0.014][ring] as float
						P.into(pl, Transform3D(Basis(d.cross(Vector3.UP), [0.55, 1.0][ring]) * Basis(Vector3.UP, -pa), fp + d * out + Vector3(0, [0.011, 0.016][ring], 0)), func(t: SurfaceTool) -> void:
							P.blob(t, Vector3(0, -0.0025, 0), Vector3(0.021, 0.0028, 0.0078), pink.lightened(0.12 * ring), 0.0, 0.0, Color(-1, 0, 0), 4))
				P.blob(pl, fp + Vector3(0, 0.008, 0), Vector3(0.0095, 0.009, 0.0095), Color(1.0, 0.85, 0.3), 0.2, 1.0, Color(-1, 0, 0), 5))


# Stems for _stem: a column, a side arm (out, round the elbow, up), a globe, each domed over.
static func _column(at: Vector3, r: float, ch: float) -> Array:
	var pts := []
	var rad := []
	for i in 9:
		pts.append(at + Vector3(0, (ch - r) * i / 8.0, 0))
		rad.append(r * (0.93 + 0.07 * sin(PI * minf(1.0, i / 6.0))))
	return _domed(pts, rad, 8)


static func _arm(at: Vector3, side: float, r: float, out: float, up: float) -> Array:
	var pts := [at]
	var bend := minf(out * 0.68, r * 1.18)
	pts.append(at + Vector3(side * (out - bend) * 0.6, 0, 0))
	for i in 5:
		var a := PI * 0.5 * i / 4.0
		pts.append(at + Vector3(side * (out - bend + sin(a) * bend), (1.0 - cos(a)) * bend, 0))
	var y0: float = (pts[-1] as Vector3).y
	var y1 := maxf(at.y + r * 0.2 + up - r, y0 + r * 0.4)
	for i in 2:
		pts.append(Vector3(at.x + side * out, lerpf(y0, y1, (i + 1) / 2.0), at.z))
	var rad := []
	for i in pts.size():
		rad.append(r * lerpf(0.9, 1.0, minf(1.0, i / 6.0)))
	return _domed(pts, rad, 8)


static func _round(at: Vector3, r: float, ch: float, ribs: int) -> Array:
	var pts := []
	var rad := []
	for i in 16:
		var t := lerpf(0.24, 0.985, i / 15.0) * PI   # (its foot in the soil)
		pts.append(at + Vector3(0, ch * (0.5 - 0.5 * cos(t)) - ch * (0.5 - 0.5 * cos(0.24 * PI)) * (1.0 - i / 15.0), 0))
		rad.append(r * pow(sin(t), 0.85))
	return [pts, rad, ribs, 0.075]


static func _domed(pts: Array, rad: Array, ribs: int) -> Array:
	var last: Vector3 = pts[-1]
	var r: float = rad[-1]
	for i in range(1, 7):
		var a := PI * 0.5 * i / 6.4
		pts.append(last + Vector3(0, sin(a) * r, 0))
		rad.append(r * cos(a))
	return [pts, rad, ribs, 0.085]


# A ribbed stem along its path, darker in the grooves, fresher toward the tip; tufts of spines along every rib.
static func _stem(st: SurfaceTool, s: Array, rng: RandomNumberGenerator, k: float) -> void:
	var pts: Array = s[0]
	var rad: Array = s[1]
	var ribs: int = s[2]
	var deep: float = s[3]
	var sides := ribs * 5
	var n := pts.size()
	var green := Color(0.27, 0.55, 0.25)
	var y0: float = (pts[0] as Vector3).y
	var y1: float = (pts[-1] as Vector3).y
	var rings := []
	var cols := []
	var nrm := Vector3.BACK
	for i in n:
		var t := ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var bin := t.cross(nrm).normalized()   # (every path lies in a plane facing z)
		var ring := []
		var cring := []
		for j in sides:
			var a := TAU * j / sides
			var c := cos(a * ribs) * 0.5 + 0.5
			ring.append((pts[i] as Vector3) + (nrm * cos(a) + bin * sin(a)) * float(rad[i]) * (1.0 - deep * 2.0 * (1.0 - pow(c, 0.7))) * (1.0 + deep * 0.6))
			var g := green.lerp(Color(0.5, 0.74, 0.38), c * c * 0.75).darkened(0.24 * (1.0 - c))
			g = g.lerp(Color(0.52, 0.76, 0.36), 0.35 * smoothstep(0.7, 1.0, ((pts[i] as Vector3).y - y0) / (y1 - y0)))
			cring.append(g.lerp(Color(0.44, 0.42, 0.28), 0.5 * smoothstep(0.12, 0.0, ((pts[i] as Vector3).y - y0) / (y1 - y0))))
		rings.append(ring)
		cols.append(cring)
	P.grp(st)
	var KP: GDScript = load("res://scripts/keepsake_props.gd")
	for i in n - 1:
		for j in sides:
			var j1 := (j + 1) % sides
			var out: Vector3 = ((rings[i][j] as Vector3) - (pts[i] as Vector3)) + ((rings[i + 1][j1] as Vector3) - (pts[i + 1] as Vector3))
			KP._tv(st, rings[i][j], rings[i][j1], rings[i + 1][j1], cols[i][j], cols[i][j1], cols[i + 1][j1], out)
			KP._tv(st, rings[i][j], rings[i + 1][j1], rings[i + 1][j], cols[i][j], cols[i + 1][j1], cols[i + 1][j], out)
	for j in sides:
		KP._tv(st, rings[-1][j], rings[-1][(j + 1) % sides], pts[-1], cols[-1][j], cols[-1][(j + 1) % sides], cols[-1][j], Vector3.UP)
	# the tufts: a pale woolly spot on the rib's crest, three spines out of it
	P.grp(st)
	var gone := 0.0
	for i in range(1, n - 1):
		gone += (pts[i] as Vector3).distance_to(pts[i - 1])
		if gone < 0.03 * k or (pts[i] as Vector3).y < y0 + 0.03 * k:
			continue
		gone = 0.0
		for rb in ribs:
			var at: Vector3 = rings[i][rb * 5]
			var out := (at - (pts[i] as Vector3)).normalized()
			if float(rad[i]) < 0.02:
				continue
			var u := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
			var v := out.cross(u)
			for q in 3:
				var a := TAU * q / 3.0 + rng.randf()
				var d := (out + (u * cos(a) + v * sin(a)) * rng.randf_range(0.45, 0.8)).normalized()
				KP._spike(st, at - out * 0.001, d, rng.randf_range(0.013, 0.021) * k, 0.0011, Color(0.95, 0.92, 0.78).darkened(rng.randf_range(0.0, 0.15)))
	P.grp0(st)


# ---------------------------------------------------------------- lamps

static func _lamp(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var standing := id == "furniture/lamp_standing"
		var m := _s(k, "metal")
		var sh := _s(k, "shade:LampShade")
		var bulb := _s(k, "paint:LampBulb")
		var shade_lo := 1.38 if standing else 0.42
		var shade_hi := 1.89 if standing else 0.77
		if standing:
			CP._lathe(m, [[0.0, 0.0], [0.2, 0.0], [0.21, 0.015], [0.18, 0.04], [0.05, 0.06], [0.0, 0.062]], 24, func(_i, _a): return BRASS.darkened(0.1))
			CP._tube(m, [Vector3(0, 0.05, 0), Vector3(0, 0.8, 0), Vector3(0, 1.5, 0)], [0.016, 0.014, 0.013], BRASS, 8)
			CP._ring(m, Vector3(0, 0.8, 0), 0.02, 0.008, BRASS.darkened(0.15), 10, 4)
		else:   # a round glazed ceramic base
			var p := _s(k, "paint")
			CP._lathe(p, [[0.0, 0.0], [0.09, 0.0], [0.11, 0.02], [0.15, 0.1], [0.16, 0.17], [0.13, 0.25], [0.06, 0.3],
					[0.04, 0.32], [0.05, 0.34], [0.0, 0.345]], 24, func(i, _a): return BLUE.darkened(0.1) if i < 2 else BLUE)
			CP._tube(m, [Vector3(0, 0.34, 0), Vector3(0, shade_lo + 0.1, 0)], [0.012, 0.012], BRASS, 8)
		# the bulb in its socket, and the shade: cloth over a wire frame, trimmed top and bottom
		var bulb_y := shade_lo + (0.14 if standing else 0.09)
		CP._lathe(m, [[0.0, 0.0], [0.022, 0.0], [0.022, 0.04], [0.0, 0.04]], 10, func(_i, _a): return BRASS.darkened(0.2), Vector3(0, bulb_y - 0.07, 0))
		CP._lathe(bulb, [[0.0, -0.03], [0.02, -0.025], [0.045, 0.01], [0.04, 0.04], [0.0, 0.055]], 12, func(_i, _a): return Color(1.0, 0.97, 0.88), Vector3(0, bulb_y, 0))
		var rlo := 0.37
		var rhi := 0.22
		var sh_col := CREAM
		CP._lathe(sh, [[rlo, shade_lo], [rhi, shade_hi]], 32, func(_i, a): return sh_col.darkened(0.04 * absf(sin(a * 12.0))))
		CP._ring(m, Vector3(0, shade_lo, 0), rlo, 0.008, BRASS, 32, 4)
		CP._ring(m, Vector3(0, shade_hi, 0), rhi, 0.007, BRASS, 28, 4)
		for i in 3:
			var a := TAU * i / 3.0
			CP._tube(m, [Vector3(0, shade_hi - 0.01, 0), Vector3(cos(a) * rhi, shade_hi, sin(a) * rhi)], [0.004, 0.004], BRASS, 4)
		CP._tube(m, [Vector3(0, bulb_y - 0.05, 0), Vector3(0, shade_hi, 0)], [0.006, 0.006], BRASS, 4))


# ---------------------------------------------------------------- picture frames and their paintings

const FRAMES := {
	"furniture/pictureframe_large_A": [Vector2(0.76, 0.9), "angel"], "furniture/pictureframe_large_B": [Vector2(1.5, 0.9), "hills"],
	"furniture/pictureframe_medium": [Vector2(0.53, 0.68), "flowers"], "furniture/pictureframe_small_A": [Vector2(0.38, 0.45), "demon"],
	"furniture/pictureframe_small_B": [Vector2(0.53, 0.33), "sea"], "furniture/pictureframe_small_C": [Vector2(0.38, 0.38), "flowers"],
	"furniture/pictureframe_standing_A": [Vector2(0.36, 0.44), "angel"], "furniture/pictureframe_standing_B": [Vector2(0.53, 0.33), "hills"],
}


# ---------------------------------------------------------------- pillows, rugs

# Rug styles (Sara, Nov 28: "several options of patterns/colors that you preset... striped red and white, striped
# light and dark blue, striped rainbow"): name, the colours its stripes (or braided rings, or field and medallion)
# run through, the border, the pale trim. Creative's Style picks one; 0 is the rug as it comes.
const RUG_STYLES := [
	["As it comes"],
	["Red and white", [Color("b3261e"), Color("f4efe6")], Color("7a1712"), Color("f4efe6")],
	["Light and dark blue", [Color("8fc1ea"), Color("1f3f7a")], Color("16294f"), Color("eef3f8")],
	["Rainbow", [Color("d83a34"), Color("f08a2c"), Color("f2cf3a"), Color("4caa52"), Color("3a7fd0"), Color("7a4db8")], Color("3a3a44"), Color("f4efe6")],
	["Green and cream", [Color("3f7f4a"), Color("efe6cf")], Color("28502f"), Color("efe6cf")],
	["Black and white", [Color("1d1d20"), Color("f2f2f0")], Color("1d1d20"), Color("f2f2f0")],
	["Pink and white", [Color("e88bb0"), Color("fbf3f5")], Color("b9577e"), Color("fbf3f5")],
	["Purple and gold", [Color("5b2f86"), Color("d9b04a")], Color("3a1c58"), Color("f0e2b0")],
	["Autumn", [Color("c4621f"), Color("6b3d1e"), Color("d9a53a")], Color("4a2a14"), Color("f0e2c2")],
	["Teal and sand", [Color("1f8a8c"), Color("e3d2a8")], Color("135557"), Color("efe6cf")],
	["Gray and charcoal", [Color("a9acb2"), Color("3b3d43")], Color("2a2b30"), Color("e6e6e8")],
]


static func rug_style_names() -> Array:
	return RUG_STYLES.map(func(st): return st[0])


# ---------------------------------------------------------------- shelves and books

# The book set and the single book (Ted, Dec 6: the old ones clipped into each other): book_set.gd.
static func _books(root: Node3D, id: String) -> void:
	load("res://scripts/book_set.gd").make(root, id)
