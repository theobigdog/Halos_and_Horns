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
	"furniture/armchair": "_sofa", "furniture/armchair_pillows": "_sofa", "furniture/couch": "_sofa",
	"furniture/couch_pillows": "_sofa",
	"furniture/bed_double_A": "_bed", "furniture/bed_double_B": "_bed", "furniture/bed_single_A": "_bed",
	"furniture/bed_single_B": "_bed",
	"furniture/book_set": "_books", "furniture/book_single": "_books",
	"furniture/cabinet_medium": "_cabinet", "furniture/cabinet_medium_decorated": "_cabinet",
	"furniture/cabinet_small": "_cabinet", "furniture/cabinet_small_decorated": "_cabinet",
	"furniture/cactus_medium_A": "_cactus", "furniture/cactus_medium_B": "_cactus", "furniture/cactus_small_A": "_cactus",
	"furniture/cactus_small_B": "_cactus",
	"furniture/chair_A": "_home", "furniture/chair_A_wood": "_chair", "furniture/chair_B": "_chair",
	"furniture/chair_B_wood": "_chair", "furniture/chair_C": "_chair",
	"furniture/chair_stool": "_stool", "furniture/chair_stool_wood": "_stool",
	"furniture/lamp_standing": "_lamp", "furniture/lamp_table": "_lamp",
	"furniture/pictureframe_large_A": "_frame", "furniture/pictureframe_large_B": "_home",
	"furniture/pictureframe_medium": "_frame", "furniture/pictureframe_small_A": "_frame",
	"furniture/pictureframe_small_B": "_frame", "furniture/pictureframe_small_C": "_frame",
	"furniture/pictureframe_standing_A": "_frame", "furniture/pictureframe_standing_B": "_frame",
	"furniture/pillow_A": "_home", "furniture/pillow_B": "_home",
	"furniture/rug_oval_A": "_rug", "furniture/rug_oval_B": "_rug", "furniture/rug_rectangle_A": "_rug",
	"furniture/rug_rectangle_B": "_rug", "furniture/rug_rectangle_stripes_A": "_rug",
	"furniture/rug_rectangle_stripes_B": "_rug",
	"furniture/shelf_A_big": "_shelf", "furniture/shelf_A_small": "_shelf", "furniture/shelf_B_large": "_shelf",
	"furniture/shelf_B_large_decorated": "_shelf", "furniture/shelf_B_small": "_shelf",
	"furniture/shelf_B_small_decorated": "_shelf",
	"furniture/table_low": "_table", "furniture/table_medium": "_table", "furniture/table_medium_long": "_table",
	"furniture/table_small": "_table",
}

const OAK := Color(0.62, 0.4, 0.24)
const OAK_D := Color(0.48, 0.3, 0.17)
const BLUE := Color("5f9bcd")
const ORANGE := Color("f89f49")
const CREAM := Color(0.95, 0.92, 0.85)
const LINEN := Color("dee4e6")
const BRASS := Color(0.86, 0.68, 0.32)
const TERRA := Color(0.78, 0.43, 0.26)
const IRON := Color(0.16, 0.16, 0.17)

static var _veh: GDScript


# ---------------------------------------------------------------- the kit

static func _sb(st: SurfaceTool, c: Vector3, s: Vector3, r: float, col: Color, bas := Basis(), n := 4) -> void:
	if _veh == null:
		_veh = load("res://scripts/vehicles.gd")
	_veh.soft_box(st, c, s, r, col, bas, n)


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


# A turned leg standing at `at`: a foot, a long taper, a bead and a collar under the top.
static func _leg(st: SurfaceTool, at: Vector3, h: float, r: float, col: Color) -> void:
	CP._lathe(st, [[0.0, 0.0], [r * 0.75, 0.0], [r * 0.85, h * 0.04], [r * 0.7, h * 0.1], [r * 0.85, h * 0.5],
			[r * 1.05, h * 0.72], [r * 1.2, h * 0.76], [r * 0.95, h * 0.8], [r * 1.2, h * 0.84], [r * 1.25, h], [0.0, h]],
			12, func(_i, _a): return col, at)


static func _knob(st: SurfaceTool, at: Vector3, r := 0.022) -> void:
	CP._lathe(st, [[0.0, 0.0], [r * 0.45, 0.0], [r * 0.4, r * 0.7], [r, r * 1.2], [r * 0.9, r * 1.7], [0.0, r * 1.85]], 10,
			func(_i, _a): return BRASS, at, Callable())
	# (the lathe stands along y; knobs on a front face are turned to stick out along +z by the caller's basis)


# A knob sticking out of a front face (+z).
static func _front_knob(st: SurfaceTool, at: Vector3, r := 0.022) -> void:
	var tmp := CP._begin()
	_knob(tmp, Vector3.ZERO, r)
	var arr := tmp.commit_to_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var b := Basis(Vector3.RIGHT, PI * 0.5)
	for i in verts.size():
		st.set_color(cols[i])
		st.add_vertex(at + b * verts[i])


# A tufting button: a little dimpled stud on a cushion face (normal n).
static func _button(st: SurfaceTool, at: Vector3, n: Vector3, col: Color) -> void:
	var b := Basis(Vector3.UP.cross(n).normalized(), Vector3.UP.angle_to(n)) if absf(n.dot(Vector3.UP)) < 0.99 else Basis()
	var tmp := CP._begin()
	CP._lathe(tmp, [[0.0, -0.004], [0.016, -0.004], [0.018, 0.004], [0.01, 0.009], [0.0, 0.008]], 8, func(_i, _a): return col)
	var arr := tmp.commit_to_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i in verts.size():
		st.set_color(cols[i])
		st.add_vertex(at + b * verts[i])


# Rebuilt at the finish of the crowns (Dec 23): finish_home.gd.
static func _home(root: Node3D, id: String) -> void:
	load("res://scripts/finish_home.gd").make(root, id)


# ---------------------------------------------------------------- tables

static func _table(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var w := _s(k, "wood")
		var sz: Vector3 = {"furniture/table_low": Vector3(1.8, 0.38, 1.12), "furniture/table_medium": Vector3(1.5, 0.75, 1.5),
				"furniture/table_medium_long": Vector3(2.25, 0.75, 1.5), "furniture/table_small": Vector3(0.75, 0.75, 0.75)}[id]
		var low := id == "furniture/table_low"
		var tt := 0.05 if low else 0.06
		# the top: planks with rounded edges and a moulding underneath
		_sb(w, Vector3(0, sz.y - tt * 0.5, 0), Vector3(sz.x, tt, sz.z), 0.02, OAK, Basis(), 4)
		_sb(w, Vector3(0, sz.y - tt - 0.008, 0), Vector3(sz.x - 0.05, 0.018, sz.z - 0.05), 0.008, OAK_D, Basis(), 2)
		var planks := maxi(2, int(roundf(sz.z / 0.28)))
		for i in range(1, planks):
			_sb(w, Vector3(0, sz.y + 0.0004, -sz.z * 0.5 + sz.z * i / planks), Vector3(sz.x - 0.05, 0.002, 0.006), 0.001, OAK_D.darkened(0.3), Basis(), 1)
		var lx := sz.x * 0.5 - (0.1 if low else 0.08)
		var lz := sz.z * 0.5 - (0.1 if low else 0.08)
		var lh := sz.y - tt - 0.016
		for x: float in [-lx, lx]:
			for z: float in [-lz, lz]:
				_leg(w, Vector3(x, 0, z), lh, 0.045 if low else 0.036, OAK_D)
		if low:   # a coffee table: a lower shelf on the legs
			_sb(w, Vector3(0, 0.1, 0), Vector3(lx * 2.0 + 0.04, 0.03, lz * 2.0 + 0.04), 0.01, OAK, Basis(), 2)
		else:     # the apron rails between the legs, and stretchers low down
			_sb(w, Vector3(0, lh - 0.05, lz), Vector3(lx * 2.0, 0.09, 0.025), 0.008, OAK_D, Basis(), 2)
			_sb(w, Vector3(0, lh - 0.05, -lz), Vector3(lx * 2.0, 0.09, 0.025), 0.008, OAK_D, Basis(), 2)
			_sb(w, Vector3(lx, lh - 0.05, 0), Vector3(0.025, 0.09, lz * 2.0), 0.008, OAK_D, Basis(), 2)
			_sb(w, Vector3(-lx, lh - 0.05, 0), Vector3(0.025, 0.09, lz * 2.0), 0.008, OAK_D, Basis(), 2)
			for z: float in [-lz, lz]:
				CP._tube(w, [Vector3(-lx, 0.14, z), Vector3(lx, 0.14, z)], [0.014, 0.014], OAK_D, 8)
			CP._tube(w, [Vector3(0, 0.14, -lz), Vector3(0, 0.14, lz)], [0.014, 0.014], OAK_D, 8))


# ---------------------------------------------------------------- chairs and stools

static func _chair(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var w := _s(k, "wood")
		var wood_only := id.ends_with("_wood")
		var style := "C" if id == "furniture/chair_C" else ("B" if "chair_B" in id else "A")
		var D := 0.7 if style == "C" else 0.63
		var H := 0.9 if style == "C" else 0.94
		var seat := 0.44
		var fx := 0.23
		var fz := D * 0.5 - 0.05
		var bz := -D * 0.5 + 0.05
		for x: float in [-fx, fx]:
			_leg(w, Vector3(x, 0, fz), seat - 0.04, 0.026, OAK_D)
			# back posts: square, rounded, running up past the seat to the top of the back
			_sb(w, Vector3(x, H * 0.5, bz), Vector3(0.045, H, 0.045), 0.012, OAK_D, Basis(), 2)
			CP._lathe(w, [[0.0, 0.0], [0.03, 0.0], [0.028, 0.02], [0.0, 0.035]], 10, func(_i, _a): return OAK_D, Vector3(x, H, bz))
		# the seat: a rail frame and a board (a padded cushion on the upholstered ones)
		_sb(w, Vector3(0, seat - 0.035, 0), Vector3(fx * 2.0 + 0.06, 0.05, D - 0.04), 0.012, OAK, Basis(), 3)
		if wood_only:
			_sb(w, Vector3(0, seat - 0.004, 0.01), Vector3(fx * 2.0 + 0.04, 0.02, D - 0.06), 0.008, OAK, Basis(), 2)
		else:
			var cl := _s(k, "cloth")
			_sb(cl, Vector3(0, seat + 0.02, 0.01), Vector3(fx * 2.0 + 0.03, 0.07, D - 0.08), 0.03, BLUE, Basis(), 5)
			_sb(cl, Vector3(0, seat - 0.012, 0.01), Vector3(fx * 2.0 + 0.04, 0.012, D - 0.07), 0.006, BLUE.darkened(0.2), Basis(), 2)
			_button(cl, Vector3(0, seat + 0.055, 0.01), Vector3.UP, BLUE.darkened(0.25))
		# stretchers between the legs
		for x: float in [-fx, fx]:
			CP._tube(w, [Vector3(x, 0.16, bz), Vector3(x, 0.16, fz)], [0.012, 0.012], OAK_D, 6)
		CP._tube(w, [Vector3(-fx, 0.22, 0.0), Vector3(fx, 0.22, 0.0)], [0.012, 0.012], OAK_D, 6)
		# the back
		var top := H - 0.06
		match style:
			"A":   # a top rail and spindles (or a padded back)
				_sb(w, Vector3(0, top, bz), Vector3(fx * 2.0, 0.1, 0.035), 0.014, OAK, Basis(), 3)
				_sb(w, Vector3(0, seat + 0.1, bz), Vector3(fx * 2.0, 0.04, 0.03), 0.01, OAK, Basis(), 2)
				if wood_only:
					for x: float in [-0.12, -0.04, 0.04, 0.12]:
						CP._tube(w, [Vector3(x, seat + 0.12, bz), Vector3(x, top - 0.05, bz)], [0.011, 0.011], OAK, 6)
				else:
					var cl := _s(k, "cloth")
					_sb(cl, Vector3(0, (seat + 0.12 + top - 0.05) * 0.5, bz + 0.012), Vector3(fx * 2.0 - 0.04, top - seat - 0.17, 0.045), 0.02, BLUE, Basis(), 4)
					_button(cl, Vector3(0, (seat + top) * 0.5 + 0.02, bz + 0.036), Vector3.BACK, BLUE.darkened(0.25))
			"B":   # three wide horizontal slats, the top one shaped (padded on the cloth one)
				for i in 3:
					var y := seat + 0.14 + i * 0.13
					var sz := Vector3(fx * 2.0, 0.07 if i < 2 else 0.11, 0.03)
					_sb(w, Vector3(0, y if i < 2 else top - 0.01, bz), sz, 0.012, OAK, Basis(), 3)
				if not wood_only:
					var cl := _s(k, "cloth")
					_sb(cl, Vector3(0, top - 0.01, bz + 0.02), Vector3(fx * 2.0 - 0.02, 0.1, 0.03), 0.014, BLUE, Basis(), 3)
			"C":   # bentwood: a hooped back with a centre splat
				var hoop := []
				var rad := []
				for i in 13:
					var a := PI * i / 12.0
					hoop.append(Vector3(-cos(a) * fx, seat + 0.08 + sin(a) * (H - seat - 0.12), bz))
					rad.append(0.018)
				CP._tube(w, hoop, rad, OAK, 8)
				_sb(w, Vector3(0, (seat + H) * 0.5, bz), Vector3(0.12, H - seat - 0.16, 0.02), 0.008, OAK, Basis(), 2)
				_sb(w, Vector3(0, seat + 0.08, bz), Vector3(fx * 2.0, 0.035, 0.03), 0.01, OAK, Basis(), 2)
		pass)


static func _stool(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var w := _s(k, "wood")
		var h := 0.38
		CP._lathe(w, [[0.0, h - 0.045], [0.25, h - 0.045], [0.27, h - 0.035], [0.275, h - 0.015], [0.26, h], [0.0, h]], 28, func(_i, _a): return OAK)
		if not id.ends_with("_wood"):
			var cl := _s(k, "cloth")
			CP._lathe(cl, [[0.0, h - 0.005], [0.25, h - 0.005], [0.255, h + 0.01], [0.235, h + 0.035], [0.15, h + 0.048], [0.0, h + 0.05]], 28, func(_i, _a): return BLUE)
			_button(cl, Vector3(0, h + 0.048, 0), Vector3.UP, BLUE.darkened(0.25))
		for i in 4:
			var a := TAU * i / 4.0 + PI * 0.25
			var top := Vector3(cos(a) * 0.17, h - 0.045, sin(a) * 0.17)
			var foot := Vector3(cos(a) * 0.24, 0.0, sin(a) * 0.24)
			CP._tube(w, [foot, top], [0.022, 0.017], OAK_D, 8)
		# the foot ring
		CP._ring(w, Vector3(0, 0.13, 0), 0.215, 0.011, OAK_D, 24, 6))


# ---------------------------------------------------------------- armchair and couch

static func _sofa(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var couch := "couch" in id
		var W := 2.25 if couch else 1.35
		var D := 1.2
		var cl := _s(k, "cloth")
		var w := _s(k, "wood")
		var body := BLUE
		# little tapered feet
		for x: float in [-W * 0.5 + 0.1, W * 0.5 - 0.1]:
			for z: float in [-D * 0.5 + 0.1, D * 0.5 - 0.1]:
				CP._lathe(w, [[0.0, 0.0], [0.025, 0.0], [0.035, 0.08], [0.0, 0.08]], 10, func(_i, _a): return OAK_D, Vector3(x, 0, z))
		# the frame: a base, rolled arms and a high back
		_sb(cl, Vector3(0, 0.08 + 0.15, 0.02), Vector3(W - 0.02, 0.3, D - 0.04), 0.07, body, Basis(), 5)
		for s: float in [-1.0, 1.0]:
			_sb(cl, Vector3(s * (W * 0.5 - 0.11), 0.08 + 0.28, 0.0), Vector3(0.22, 0.56, D), 0.08, body, Basis(), 5)
			CP._tube(cl, [Vector3(s * (W * 0.5 - 0.11), 0.62, -D * 0.5 + 0.05), Vector3(s * (W * 0.5 - 0.11), 0.62, D * 0.5 - 0.02)], [0.12, 0.12], body, 14)
			# (the arm's round front: it was lying flat, out in front of the hole it should have closed)
			load("res://scripts/kitchen_parts.gd").into(cl, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * (W * 0.5 - 0.11), 0.62, D * 0.5 - 0.02)), func(t: SurfaceTool) -> void:
				CP._lathe(t, [[0.0, -0.005], [0.12, -0.005], [0.1, 0.02], [0.0, 0.025]], 14, func(_i, _a): return body.darkened(0.06)), false)
		_sb(cl, Vector3(0, 0.08 + 0.42, -D * 0.5 + 0.12), Vector3(W - 0.04, 0.84, 0.24), 0.1, body, Basis(), 5)
		# the cushions: seat cushions (named Seat*), and tufted back cushions leaning back
		var n := 2 if couch else 1
		var inner := W - 0.44
		for i in n:
			var cx := -inner * 0.5 + inner * (i + 0.5) / n
			var seat := _s(k, "cloth:Seat%d" % i)
			_sb(seat, Vector3(cx, 0.46, 0.08), Vector3(inner / n - 0.015, 0.16, D - 0.3), 0.06, body.lightened(0.04), Basis(), 5)
			_sb(seat, Vector3(cx, 0.46, 0.08), Vector3(inner / n - 0.005, 0.014, D - 0.29), 0.007, body.darkened(0.15), Basis(), 2)
			var tilt := Basis(Vector3.RIGHT, -0.16)
			var bc := Vector3(cx, 0.76, -D * 0.5 + 0.31)
			_sb(cl, bc, Vector3(inner / n - 0.015, 0.4, 0.16), 0.07, body.lightened(0.04), tilt, 5)
			for bx: float in [-0.18, 0.0, 0.18]:
				if absf(bx) < inner / n * 0.4:
					for by: float in [-0.07, 0.08]:
						_button(cl, bc + tilt * Vector3(bx + (0.09 if by > 0.0 else 0.0) * signf(bx + 0.001) * 0.0, by, 0.082), tilt * Vector3.BACK, body.darkened(0.3))
		# throw pillows in the corners
		if id.ends_with("_pillows"):
			var pc := _s(k, "cloth")
			for s: float in [-1.0, 1.0]:
				var b := Basis(Vector3.UP, -s * 0.35) * Basis(Vector3.RIGHT, -0.3) * Basis(Vector3.BACK, s * 0.12)
				var at := Vector3(s * (inner * 0.5 - 0.17), 0.7, -D * 0.5 + 0.47)
				_sb(pc, at, Vector3(0.36, 0.36, 0.12), 0.06, ORANGE, b, 5)
				_button(pc, at + b * Vector3(0, 0, 0.06), b * Vector3.BACK, ORANGE.darkened(0.25)))


# ---------------------------------------------------------------- beds

static func _bed(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var W := 2.33 if "double" in id else 1.2
		var L := 2.25
		var b := id.ends_with("_B")
		var w := _s(k, "wood")
		var head := -L * 0.5 + 0.05
		var foot := L * 0.5 - 0.05
		# posts, side rails, a headboard and a low footboard
		for x: float in [-W * 0.5 + 0.05, W * 0.5 - 0.05]:
			_sb(w, Vector3(x, 0.375, head), Vector3(0.1, 0.75, 0.1), 0.02, OAK_D, Basis(), 3)
			CP._lathe(w, [[0.0, 0.0], [0.045, 0.0], [0.05, 0.02], [0.03, 0.04], [0.0, 0.05]], 12, func(_i, _a): return OAK, Vector3(x, 0.75, head))
			_sb(w, Vector3(x, 0.24, foot), Vector3(0.09, 0.48, 0.09), 0.02, OAK_D, Basis(), 3)
			_sb(w, Vector3(x, 0.24, 0), Vector3(0.05, 0.16, L - 0.12), 0.012, OAK, Basis(), 2)
		var span := W - 0.12
		if b:   # a solid panel headboard with a raised inset and a capping rail
			_sb(w, Vector3(0, 0.5, head), Vector3(span, 0.4, 0.05), 0.012, OAK, Basis(), 2)
			_sb(w, Vector3(0, 0.5, head + 0.022), Vector3(span - 0.12, 0.28, 0.02), 0.01, OAK.lightened(0.05), Basis(), 2)
			_sb(w, Vector3(0, 0.72, head), Vector3(span + 0.04, 0.04, 0.08), 0.012, OAK_D, Basis(), 2)
		else:   # rails with turned spindles
			_sb(w, Vector3(0, 0.7, head), Vector3(span, 0.07, 0.06), 0.015, OAK, Basis(), 2)
			_sb(w, Vector3(0, 0.34, head), Vector3(span, 0.05, 0.05), 0.012, OAK, Basis(), 2)
			var nsp := int(span / 0.14)
			for i in nsp:
				var x := -span * 0.5 + span * (i + 0.5) / nsp
				CP._tube(w, [Vector3(x, 0.36, head), Vector3(x, 0.52, head), Vector3(x, 0.67, head)], [0.014, 0.019, 0.014], OAK, 6)
		_sb(w, Vector3(0, 0.33, foot), Vector3(span, 0.22, 0.04), 0.01, OAK, Basis(), 2)
		_sb(w, Vector3(0, 0.45, foot), Vector3(span + 0.03, 0.035, 0.06), 0.01, OAK_D, Basis(), 2)
		# the mattress
		var cl := _s(k, "cloth")
		_sb(cl, Vector3(0, 0.39, 0), Vector3(W - 0.14, 0.18, L - 0.16), 0.05, CREAM, Basis(), 5)
		# the blanket over the lower part (with a quilted pattern and sides hanging down), the sheet folded over it
		var quilt := BLUE if b else ORANGE
		var bl := _s(k, "cloth:Blanket0")
		var bz0 := -L * 0.5 + 0.62
		var bz1 := L * 0.5 - 0.07
		_sb(bl, Vector3(0, 0.495, (bz0 + bz1) * 0.5), Vector3(W - 0.1, 0.04, bz1 - bz0), 0.02, quilt, Basis(), 3)
		for s: float in [-1.0, 1.0]:
			_sb(bl, Vector3(s * (W * 0.5 - 0.05), 0.41, (bz0 + bz1) * 0.5), Vector3(0.025, 0.18, bz1 - bz0), 0.012, quilt.darkened(0.05), Basis(), 2)
		var nq := maxi(2, int((W - 0.1) / 0.3))
		for i in range(1, nq):
			_sb(bl, Vector3(-(W - 0.1) * 0.5 + (W - 0.1) * i / nq, 0.516, (bz0 + bz1) * 0.5), Vector3(0.012, 0.004, bz1 - bz0 - 0.04), 0.002, quilt.darkened(0.2), Basis(), 1)
		for i in range(1, 4):
			_sb(bl, Vector3(0, 0.516, bz0 + (bz1 - bz0) * i / 4.0), Vector3(W - 0.14, 0.004, 0.012), 0.002, quilt.darkened(0.2), Basis(), 1)
		var sh := _s(k, "cloth:Blanket1")
		_sb(sh, Vector3(0, 0.52, bz0 + 0.06), Vector3(W - 0.09, 0.05, 0.15), 0.022, LINEN, Basis(), 3)
		# pillows at the head
		var np := 2 if W > 2.0 else 1
		var pw := minf(0.7, (W - 0.3) / np)
		for i in np:
			var px := 0.0 if np == 1 else (-1.0 if i == 0 else 1.0) * (W * 0.25 - 0.02)
			var pil := _s(k, "cloth:Pillow%d" % i)
			_sb(pil, Vector3(px, 0.55, head + 0.27), Vector3(pw, 0.12, 0.34), 0.055, LINEN, Basis(Vector3.RIGHT, -0.18), 6))


# ---------------------------------------------------------------- cabinets (chests of drawers, a nightstand)

static func _cabinet(root: Node3D, id: String) -> void:
	var small := "small" in id
	_make(root, id.trim_suffix("_decorated"), func(k: Dictionary) -> void:
		var w := _s(k, "wood")
		var W := 0.75 if small else 1.5
		var D := 0.75
		var H := 0.75
		_sb(w, Vector3(0, 0.035, 0), Vector3(W - 0.06, 0.07, D - 0.08), 0.01, OAK_D, Basis(), 2)
		_sb(w, Vector3(0, (H - 0.05 + 0.07) * 0.5, -0.01), Vector3(W - 0.04, H - 0.12, D - 0.06), 0.015, OAK, Basis(), 3)
		_sb(w, Vector3(0, H - 0.025, 0), Vector3(W, 0.05, D), 0.018, OAK, Basis(), 4)
		var cols := 1 if small else 2
		var rows := 2
		var fw := (W - 0.1) / cols
		var fh := (H - 0.17) / rows
		var fz := D * 0.5 - 0.03
		var br := _s(k, "metal")
		for c in cols:
			for r in rows:
				var cx := -(W - 0.1) * 0.5 + fw * (c + 0.5)
				var cy := 0.09 + fh * (r + 0.5)
				_sb(w, Vector3(cx, cy, fz), Vector3(fw - 0.025, fh - 0.025, 0.03), 0.01, OAK.lightened(0.03), Basis(), 2)
				_sb(w, Vector3(cx, cy, fz + 0.016), Vector3(fw - 0.1, fh - 0.09, 0.008), 0.004, OAK_D, Basis(), 1)
				for kx: float in ([-fw * 0.25, fw * 0.25] if fw > 0.5 else [0.0]):
					_front_knob(br, Vector3(cx + kx, cy, fz + 0.02)))
	if id.ends_with("_decorated"):
		if small:
			_sub(root, "furniture/lamp_table", Vector3(0, 0.75, -0.05), 0.0, 0.6)
		else:
			_sub(root, "furniture/lamp_table", Vector3(-0.42, 0.75, -0.08), 0.0, 0.8)
			_sub(root, "furniture/cactus_small_B", Vector3(0.45, 0.75, 0.05))
			_sub(root, "furniture/book_set", Vector3(0.05, 0.75, -0.1), 0.15, 0.7)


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


# The little paintings, coloured per vertex on a fine grid (u: left to right, v: bottom to top).
static func _paint_at(scene: String, u: float, v: float) -> Color:
	var sky := Color(0.55, 0.75, 0.95).lerp(Color(0.95, 0.88, 0.75), clampf(1.0 - v, 0.0, 1.0) * 0.6)
	match scene:
		"hills":
			if Vector2(u - 0.75, (v - 0.78) * 0.6).length() < 0.07:
				return Color(1.0, 0.9, 0.45)
			var far := 0.48 + 0.07 * sin(u * 6.0 + 1.0)
			var near := 0.32 + 0.09 * sin(u * 4.5 - 0.5) + 0.03 * sin(u * 13.0)
			if v < near:
				return Color(0.35, 0.6, 0.28).lerp(Color(0.25, 0.45, 0.2), (near - v) * 2.0)
			if v < far:
				return Color(0.45, 0.6, 0.55)
			return sky
		"sea":
			var sea := 0.42
			var boat := Vector2(u - 0.4, v - sea)
			if boat.y > 0.0 and boat.y < 0.28 and absf(boat.x) < 0.12 * (1.0 - boat.y / 0.28) and boat.x > -0.02:
				return Color(0.97, 0.96, 0.92)   # the sail
			if boat.y > -0.05 and boat.y <= 0.0 and absf(boat.x) < 0.12 + boat.y:
				return Color(0.55, 0.3, 0.18)   # the hull
			if v < sea:
				return Color(0.15, 0.38, 0.6).lerp(Color(0.3, 0.55, 0.75), 0.5 + 0.5 * sin(u * 40.0 + v * 30.0))
			return sky
		"flowers":
			var bg := Color(0.2, 0.24, 0.22)
			if v < 0.38 and absf(u - 0.5) < 0.14 + 0.04 * sin(v * 8.0):
				return Color(0.6, 0.35, 0.2)   # the vase
			for f in [[0.38, 0.62, Color(0.9, 0.25, 0.25)], [0.6, 0.68, Color(0.98, 0.85, 0.3)], [0.5, 0.8, Color(0.95, 0.55, 0.7)],
					[0.3, 0.78, Color(0.98, 0.95, 0.9)], [0.68, 0.5, Color(0.6, 0.4, 0.85)]]:
				if Vector2(u - f[0], (v - f[1]) * 0.8).length() < 0.09:
					return f[2]
			if v < 0.75 and v > 0.36 and absf(u - 0.5 - (v - 0.36) * 0.3 * sin(u * 20.0)) < 0.2 and fmod(u * 30.0, 1.0) < 0.12:
				return Color(0.3, 0.5, 0.25)
			return bg
		"angel", "demon":   # a little portrait: a halo or horns, wings behind
			var angel := scene == "angel"
			var bg := Color(0.45, 0.55, 0.7) if angel else Color(0.35, 0.12, 0.1)
			var head := Vector2(u - 0.5, (v - 0.6) * 0.85)
			var skin := Color(0.96, 0.82, 0.7) if angel else Color(0.75, 0.25, 0.2)
			if angel and absf(Vector2(u - 0.5, (v - 0.86) * 3.0).length() - 0.13) < 0.025:
				return Color(1.0, 0.85, 0.35)
			if not angel:
				for s: float in [-1.0, 1.0]:
					var hp := Vector2(u - 0.5 - s * 0.1, v - 0.8)
					if hp.y > 0.0 and hp.y < 0.12 and absf(hp.x - s * hp.y * 0.4) < 0.035 * (1.0 - hp.y / 0.12):
						return Color(0.95, 0.9, 0.8)
			if head.length() < 0.15:
				if Vector2(absf(u - 0.5) - 0.05, v - 0.63).length() < 0.018:
					return Color(0.1, 0.1, 0.12) if angel else Color(1.0, 0.8, 0.1)
				return skin
			if v < 0.45 and absf(u - 0.5) < 0.12 + (0.45 - v) * 0.6:
				return Color(0.96, 0.95, 0.92) if angel else Color(0.12, 0.08, 0.08)
			if v < 0.6 and v > 0.15 and absf(u - 0.5) < 0.45 and absf(u - 0.5) > 0.15 + (0.6 - v) * 0.2:
				return (Color(1.0, 1.0, 1.0) if angel else Color(0.25, 0.05, 0.05)).darkened(0.08 * float(int(v * 20.0) % 2))
			return bg
	return sky


static func _frame(root: Node3D, id: String) -> void:
	var spec: Array = FRAMES[id]
	var sz: Vector2 = spec[0]
	var standing := "standing" in id
	_make(root, id, func(k: Dictionary) -> void:
		var w := _s(k, "wood")
		var g := _s(k, "metal")
		var fw := clampf(minf(sz.x, sz.y) * 0.11, 0.035, 0.08)
		var d := 0.05 if standing else 0.1
		var tilt := Basis(Vector3.RIGHT, -0.22) if standing else Basis()
		var base := Vector3(0, sz.y * 0.5 * cos(0.22) + 0.004, 0.03) if standing else Vector3(0, sz.y * 0.5, 0)
		var at := func(p: Vector3) -> Vector3: return base + tilt * p
		# the moulding: four bars, a gilt lip inside, a backboard
		for s: float in [-1.0, 1.0]:
			_sb(w, at.call(Vector3(0, s * (sz.y - fw) * 0.5, 0)), Vector3(sz.x, fw, d), fw * 0.3, OAK_D, tilt, 3)
			_sb(w, at.call(Vector3(s * (sz.x - fw) * 0.5, 0, 0)), Vector3(fw, sz.y - fw * 1.6, d), fw * 0.3, OAK_D, tilt, 3)
			_sb(g, at.call(Vector3(0, s * (sz.y * 0.5 - fw - 0.006), d * 0.3)), Vector3(sz.x - fw * 2.0, 0.012, d * 0.2), 0.004, BRASS, tilt, 1)
			_sb(g, at.call(Vector3(s * (sz.x * 0.5 - fw - 0.006), 0, d * 0.3)), Vector3(0.012, sz.y - fw * 2.0, d * 0.2), 0.004, BRASS, tilt, 1)
		_sb(w, at.call(Vector3(0, 0, -d * 0.5 + 0.006)), Vector3(sz.x - fw, sz.y - fw, 0.012), 0.004, OAK_D.darkened(0.3), tilt, 1)
		# a cream mat round the painting
		var pp := _s(k, "paper")
		var iw := sz.x - fw * 2.0
		var ih := sz.y - fw * 2.0
		var mat := minf(iw, ih) * 0.08
		_sb(pp, at.call(Vector3(0, 0, d * 0.5 - 0.03)), Vector3(iw, ih, 0.01), 0.002, CREAM, tilt, 1)
		# the painting itself (its own mesh: the E key swaps in heaven/hell pictures over it)
		var pic := _s(k, "paper:Picture")
		var pw := iw - mat * 2.0
		var ph := ih - mat * 2.0
		var nx := 24
		var ny := 20
		for i in nx:
			for j in ny:
				var u0 := float(i) / nx
				var u1 := float(i + 1) / nx
				var v0 := float(j) / ny
				var v1 := float(j + 1) / ny
				var corners := [[u0, v0], [u1, v0], [u1, v1], [u0, v1]]
				var pts := []
				for c in corners:
					pts.append(at.call(Vector3((c[0] - 0.5) * pw, (c[1] - 0.5) * ph, d * 0.5 - 0.024)))
				for t in [[0, 2, 1], [0, 3, 2]]:   # (clockwise from the front)
					for q: int in t:
						pic.set_uv(Vector2(corners[q][0], corners[q][1]))
						pic.set_color(_paint_at(spec[1], corners[q][0], corners[q][1]))
						pic.add_vertex(pts[q])
		# a stand behind the standing ones
		if standing:
			# (Ted, Nov 29: "their little support stands are backwards": the strut was turned the wrong way
			# about x, so it crossed through the frame and stuck out of the front)
			var top: Vector3 = at.call(Vector3(0, sz.y * 0.22, -d * 0.5 - 0.004))
			var foot := Vector3(0, 0.006, top.z - sz.y * 0.36)
			var dir := (top - foot)
			var lean := Basis(Vector3.RIGHT, atan2(dir.z, dir.y))
			_sb(w, (top + foot) * 0.5, Vector3(minf(0.07, sz.x * 0.2), dir.length(), 0.012), 0.004, OAK_D, lean, 1)
			_sb(g, top, Vector3(minf(0.09, sz.x * 0.26), 0.022, 0.016), 0.004, BRASS, tilt, 1))   # (its hinge)
	# (Ted, Nov 29: only one of the pictures moved, "could we make any of them animated maybe?" Every frame's own
	# painting is alive now: PAINTING draws the same picture the vertices are coloured with, moving. One material
	# a picture, put where RM._put puts every part's.)
	var canvas := root.find_child("Picture", true, false) as MeshInstance3D
	if canvas != null:
		canvas.material_override = painting_material(spec[1])


# A frame's own painting, moving: clouds drift over the hills and the grass blows, the boat rides the swell,
# the flowers nod and drop a petal, the angel's halo shimmers and its wings stir, the demon's eyes burn over
# flames. Painted in the colours _paint_at gives the vertices (what anything without the shader shows).
# UV: u left to right, v bottom to top. Colours are written as seen and turned to linear at the end.
const PAINTING := """
shader_type spatial;
uniform int scene = 0;
uniform sampler2D art : filter_linear_mipmap_anisotropic, repeat_disable;   // (the angel: painted by tools/make_angel_painting.gd)
float h(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * n2(p); p *= 2.03; a *= 0.5; } return v; }
void fragment() {
	vec2 uv = UV;
	float t = TIME;
	vec3 sky = mix(vec3(0.55, 0.75, 0.95), vec3(0.95, 0.88, 0.75), clamp(1.0 - uv.y, 0.0, 1.0) * 0.6);
	float cl = smoothstep(0.5, 0.72, fbm(vec2(uv.x * 3.0 - t * 0.035, uv.y * 6.0)) + (uv.y - 0.72) * 0.7);
	vec3 c = mix(sky, vec3(1.0, 0.98, 0.95), cl * 0.85);
	float glow = 0.0;
	if (scene == 0) {
		vec2 sd = vec2(uv.x - 0.75, (uv.y - 0.78) * 0.6);
		float sun = length(sd);
		float rays = 0.5 + 0.5 * sin(atan(sd.y, sd.x) * 14.0 + t * 0.35);
		c += vec3(1.0, 0.9, 0.5) * rays * 0.16 * smoothstep(0.45, 0.07, sun);
		c = mix(c, vec3(1.0, 0.9, 0.45), smoothstep(0.075, 0.065, sun));
		for (int i = 0; i < 2; i++) {
			float fi = float(i);
			vec2 bp = vec2(fract(t * 0.025 * (1.0 + fi * 0.4) + fi * 0.37) * 1.4 - 0.2, 0.7 + 0.1 * fi + 0.02 * sin(t * 0.7 + fi));
			vec2 q = uv - bp;
			float wing = abs(q.x);
			float d = abs(q.y - wing * (0.45 + 0.5 * sin(t * 6.0 + fi * 2.0)));
			c = mix(c, vec3(0.18, 0.18, 0.2), step(wing, 0.03) * smoothstep(0.009, 0.004, d));
		}
		float far = 0.48 + 0.07 * sin(uv.x * 6.0 + 1.0);
		float near = 0.32 + 0.09 * sin(uv.x * 4.5 - 0.5) + 0.03 * sin(uv.x * 13.0);
		if (uv.y < far) {
			c = vec3(0.45, 0.6, 0.55) * (0.9 + 0.15 * fbm(uv * 9.0));
		}
		if (uv.y < near) {
			float wind = 0.5 + 0.5 * sin(uv.x * 18.0 + uv.y * 30.0 - t * 1.6 + 3.0 * n2(uv * 5.0));
			c = mix(vec3(0.35, 0.6, 0.28), vec3(0.25, 0.45, 0.2), clamp((near - uv.y) * 2.0, 0.0, 1.0)) * (0.86 + 0.26 * wind);
		}
	} else if (scene == 1) {
		float sea = 0.42;
		vec2 b = vec2(uv.x - 0.4 - 0.02 * sin(t * 0.21), uv.y - sea - 0.012 * sin(t * 1.3));
		b.x += b.y * 0.07 * sin(t * 1.3 + 1.0);
		if (uv.y < sea) {
			float w = 0.5 + 0.5 * sin(uv.x * 40.0 + uv.y * 30.0 + t * 1.5 * (0.5 + uv.y));
			float w2 = n2(vec2(uv.x * 14.0 - t * 0.4, uv.y * 40.0));
			c = mix(vec3(0.15, 0.38, 0.6), vec3(0.3, 0.55, 0.75), w * 0.6 + w2 * 0.4);
			c += smoothstep(0.82, 0.95, n2(vec2(uv.x * 60.0 + t * 2.0, uv.y * 90.0))) * smoothstep(sea - 0.25, sea, uv.y) * 0.5;
		}
		if (b.y > 0.0 && b.y < 0.28 && abs(b.x) < 0.12 * (1.0 - b.y / 0.28) && b.x > -0.02) {
			c = vec3(0.97, 0.96, 0.92) * (0.9 + 0.1 * sin(b.y * 40.0 + t * 3.0));
		}
		if (b.y > -0.05 && b.y <= 0.0 && abs(b.x) < 0.12 + b.y) {
			c = vec3(0.55, 0.3, 0.18);
		}
	} else if (scene == 2) {
		c = vec3(0.2, 0.24, 0.22) * (0.8 + 0.4 * fbm(uv * 4.0));
		float sway = 0.014 * sin(t * 0.9 + uv.y * 3.0) * smoothstep(0.38, 0.9, uv.y);
		vec2 u2 = vec2(uv.x - sway, uv.y);
		if (u2.y < 0.75 && u2.y > 0.36 && abs(u2.x - 0.5 - (u2.y - 0.36) * 0.3 * sin(u2.x * 20.0)) < 0.2 && fract(u2.x * 30.0) < 0.12) {
			c = vec3(0.3, 0.5, 0.25);
		}
		for (int i = 0; i < 5; i++) {
			float fi = float(i);
			vec2 fc = i == 0 ? vec2(0.38, 0.62) : (i == 1 ? vec2(0.6, 0.68) : (i == 2 ? vec2(0.5, 0.8) : (i == 3 ? vec2(0.3, 0.78) : vec2(0.68, 0.5))));
			vec3 fcol = i == 0 ? vec3(0.9, 0.25, 0.25) : (i == 1 ? vec3(0.98, 0.85, 0.3) : (i == 2 ? vec3(0.95, 0.55, 0.7) : (i == 3 ? vec3(0.98, 0.95, 0.9) : vec3(0.6, 0.4, 0.85))));
			vec2 q = vec2(u2.x - fc.x - 0.008 * sin(t * 1.1 + fi * 1.7), (u2.y - fc.y - 0.006 * sin(t * 0.8 + fi)) * 0.8);
			float d = length(q);
			float r = 0.09 * (0.8 + 0.2 * cos(atan(q.y, q.x) * 6.0 + fi + 0.3 * sin(t * 0.6 + fi)));
			if (d < r) {
				c = fcol * (0.78 + 0.22 * smoothstep(0.0, r, d));
			}
			if (d < 0.022) {
				c = vec3(0.85, 0.6, 0.1);
			}
		}
		if (uv.y < 0.38 && abs(uv.x - 0.5) < 0.14 + 0.04 * sin(uv.y * 8.0)) {
			c = vec3(0.6, 0.35, 0.2) * (0.8 + 0.4 * smoothstep(0.12, -0.08, uv.x - 0.45));
		}
		float fall = fract(t * 0.06);   // a petal lets go and drifts down
		vec2 pp = uv - vec2(0.74 + 0.05 * sin(t * 0.9), 0.5 - fall * 0.5);
		float ca = cos(t * 1.4);
		float sa = sin(t * 1.4);
		pp = vec2(pp.x * ca - pp.y * sa, pp.x * sa + pp.y * ca);
		if (length(pp * vec2(1.0, 2.2)) < 0.022) {
			c = vec3(0.6, 0.4, 0.85);
		}
	} else if (scene == 3) {
		c = texture(art, vec2(uv.x, 1.0 - uv.y)).rgb;
		// (morning light moving over the canvas; her halo shimmers)
		float ray = n2(vec2(atan(uv.x - 0.5, uv.y - 0.8) * 5.0 + t * 0.12, t * 0.07));
		c *= 0.95 + 0.1 * ray;
		vec2 hv = vec2(uv.x - 0.5, (uv.y - 0.863) * 3.6);
		float hd = abs(length(hv) - 0.135);
		float shim = 0.5 + 0.5 * sin(t * 1.7 + atan(hv.y, hv.x) * 3.0);
		c += vec3(1.0, 0.86, 0.45) * 0.14 * smoothstep(0.16, 0.0, hd) * shim;
		glow = 0.45 * smoothstep(0.25, 0.5, c.r - c.b) * smoothstep(0.05, 0.02, hd) * (0.6 + 0.4 * shim);
	} else {
		bool angel = false;
		c = angel ? mix(vec3(0.45, 0.55, 0.7), vec3(0.72, 0.8, 0.95), fbm(vec2(uv.x * 3.0 + t * 0.04, uv.y * 3.0))) : vec3(0.35, 0.12, 0.1);
		if (!angel) {
			float f = fbm(vec2(uv.x * 6.0, uv.y * 3.0 - t * 0.6));
			float fl = step(uv.y, 0.16 + 0.34 * f);
			c = mix(c, mix(vec3(1.0, 0.35, 0.0), vec3(1.0, 0.85, 0.2), f), fl);
			glow = 0.45 * fl;
		}
		float ax = abs(uv.x - 0.5) / (1.0 + 0.06 * sin(t * 1.2));   // (the wings stir)
		if (uv.y < 0.6 && uv.y > 0.15 && ax < 0.45 && ax > 0.15 + (0.6 - uv.y) * 0.2) {
			c = (angel ? vec3(1.0) : vec3(0.25, 0.05, 0.05)) * (1.0 - 0.08 * mod(floor(uv.y * 20.0), 2.0));
			glow = 0.0;
		}
		if (uv.y < 0.45 && abs(uv.x - 0.5) < 0.12 + (0.45 - uv.y) * 0.6) {
			c = angel ? vec3(0.96, 0.95, 0.92) : vec3(0.12, 0.08, 0.08);
			glow = 0.0;
		}
		if (angel) {
			vec2 hv = vec2(uv.x - 0.5, (uv.y - 0.86) * 3.0);
			float hd = abs(length(hv) - 0.13);
			float shim = 0.75 + 0.25 * sin(t * 2.0 + atan(hv.y, hv.x) * 3.0);
			c += vec3(1.0, 0.9, 0.5) * 0.2 * smoothstep(0.14, 0.0, hd) * shim;
			if (hd < 0.025) {
				c = vec3(1.0, 0.85, 0.35) * (0.9 + 0.25 * shim);
				glow = 0.7 * shim;
			}
		} else {
			for (int i = 0; i < 2; i++) {
				float s = i == 0 ? -1.0 : 1.0;
				vec2 hp = vec2(uv.x - 0.5 - s * 0.1, uv.y - 0.8);
				if (hp.y > 0.0 && hp.y < 0.12 && abs(hp.x - s * hp.y * 0.4) < 0.035 * (1.0 - hp.y / 0.12)) {
					c = vec3(0.95, 0.9, 0.8);
					glow = 0.0;
				}
			}
		}
		if (length(vec2(uv.x - 0.5, (uv.y - 0.6) * 0.85)) < 0.15) {
			c = angel ? vec3(0.96, 0.82, 0.7) : vec3(0.75, 0.25, 0.2);
			glow = 0.0;
			float blink = step(0.965, fract(t * 0.23));
			if (length(vec2(abs(uv.x - 0.5) - 0.05, (uv.y - 0.63) * (1.0 + blink * 7.0))) < 0.018) {
				c = angel ? vec3(0.1, 0.1, 0.12) : vec3(1.0, 0.8, 0.1);
				glow = angel ? 0.0 : 0.9 * (0.7 + 0.3 * sin(t * 3.0));
			}
		}
	}
	c *= 0.93 + 0.07 * n2(uv * 170.0);   // the canvas's weave
	c = pow(max(c, vec3(0.0)), vec3(2.2));
	ALBEDO = c;
	EMISSION = c * glow;
	ROUGHNESS = 0.55;
}
"""
const PAINTING_SCENES := {"hills": 0, "sea": 1, "flowers": 2, "angel": 3, "demon": 4}

static var _painting_shader: Shader
static var _painting_mats := {}


static func painting_material(scene: String) -> ShaderMaterial:
	if not _painting_mats.has(scene):
		if _painting_shader == null:
			_painting_shader = Shader.new()
			_painting_shader.code = PAINTING
		var sm := ShaderMaterial.new()
		sm.shader = _painting_shader
		sm.set_shader_parameter("scene", PAINTING_SCENES.get(scene, 0))
		sm.set_shader_parameter("art", load("res://assets/textures/furniture/angel_portrait.png"))
		_painting_mats[scene] = sm
	return _painting_mats[scene]


# ---------------------------------------------------------------- pillows, rugs

static func _pillow(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var col := BLUE if id.ends_with("_A") else ORANGE
		var cl := _s(k, "cloth")
		_sb(cl, Vector3(0, 0.075, 0), Vector3(0.47, 0.15, 0.36), 0.07, col, Basis(), 6)
		_sb(cl, Vector3(0, 0.075, 0), Vector3(0.48, 0.012, 0.37), 0.006, col.darkened(0.2), Basis(), 2)   # the piping seam
		_button(cl, Vector3(0, 0.15, 0), Vector3.UP, col.darkened(0.3))
		for x: float in [-0.235, 0.235]:
			for z: float in [-0.175, 0.175]:
				CP._lathe(cl, [[0.0, -0.03], [0.012, -0.02], [0.006, 0.0], [0.0, 0.004]], 6, func(_i, _a): return col.darkened(0.15), Vector3(x, 0.06, z)))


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


static func _rug(root: Node3D, id: String) -> void:
	var style := clampi(RM.style, 0, RUG_STYLES.size() - 1)
	var with_fringe := RM.fringe
	_make(root, "%s#%d%s" % [id, style, "" if with_fringe else "-plain"], func(k: Dictionary) -> void:
		var oval := "oval" in id
		var stripes := "stripes" in id
		var a := id.ends_with("_A")
		var main := BLUE if a else ORANGE
		var deep := main.darkened(0.35)
		var light := main.lightened(0.45)
		var CREAM := Color(0.95, 0.92, 0.85)
		var run := []   # a preset style's colours, in order (none: the rug's own)
		if style > 0:
			run = RUG_STYLES[style][1]
			main = run[0]
			light = run[1]
			deep = RUG_STYLES[style][2]
			CREAM = RUG_STYLES[style][3]
		var r := _s(k, "rug")
		var t := 0.025
		if oval:   # a braided rug: rings of plaited bands round an oval
			var rx := 1.1
			var rz := 0.72
			var nr := 14
			var na := 64
			var ring_col := func(ri: int, ang: float) -> Color:
				var base: Color = [main, light, deep, main, CREAM][ri % 5]
				if not run.is_empty():
					base = run[ri % run.size()]
				return base.darkened(0.12 * (0.5 + 0.5 * sin(ang * 60.0 + ri * 1.7)))
			for ri in nr:
				var f0 := float(ri) / nr
				var f1 := float(ri + 1) / nr
				for j in na:
					var a0 := TAU * j / na
					var a1 := TAU * (j + 1) / na
					var hy := t + 0.004 * sin(PI * fmod((f0 + f1) * 0.5 * nr, 1.0))
					var p := [Vector3(cos(a0) * rx * f0, hy, sin(a0) * rz * f0), Vector3(cos(a1) * rx * f0, hy, sin(a1) * rz * f0),
							Vector3(cos(a1) * rx * f1, hy, sin(a1) * rz * f1), Vector3(cos(a0) * rx * f1, hy, sin(a0) * rz * f1)]
					CP._quad(r, p[0], p[1], p[2], p[3], ring_col.call(ri, a0), Vector3.UP)
			for j in na:   # the rounded rim
				var a0 := TAU * j / na
				var a1 := TAU * (j + 1) / na
				CP._quad(r, Vector3(cos(a0) * rx, t, sin(a0) * rz), Vector3(cos(a1) * rx, t, sin(a1) * rz),
						Vector3(cos(a1) * rx, 0.0, sin(a1) * rz), Vector3(cos(a0) * rx, 0.0, sin(a0) * rz), deep, Vector3(cos(a0), 0, sin(a0)))
			return
		# a woven rectangle: a border, a field (with a medallion, or stripes), fringes along the short ends
		var hx := 1.07
		var hz := 0.75
		var nx := 48
		var nz := 32
		var col := func(x: float, z: float) -> Color:
			var ex := hx - absf(x)
			var ez := hz - absf(z)
			var e := minf(ex, ez)
			if e < 0.1:
				return deep if e > 0.03 else main.darkened(0.15)
			if e < 0.13:
				return CREAM
			if stripes:
				var band := int(floorf((x + hx) / 0.18))
				if not run.is_empty():
					return run[band % run.size()]
				return [main, light, main, CREAM, deep][band % 5]
			var dm := absf(x) / 0.5 + absf(z) / 0.32
			if dm < 1.0:
				return deep if dm > 0.8 else (light if dm > 0.45 else CREAM)
			for cx: float in [-1.0, 1.0]:
				for cz: float in [-1.0, 1.0]:
					if absf(x - cx * (hx - 0.3)) + absf(z - cz * (hz - 0.27)) < 0.09:
						return deep
			return main
		for i in nx:
			for j in nz:
				var x0 := -hx + 2.0 * hx * i / nx
				var x1 := -hx + 2.0 * hx * (i + 1) / nx
				var z0 := -hz + 2.0 * hz * j / nz
				var z1 := -hz + 2.0 * hz * (j + 1) / nz
				var c: Color = col.call((x0 + x1) * 0.5, (z0 + z1) * 0.5)
				c = c.darkened(0.04 * float((i + j) % 2))   # the weave
				CP._quad(r, Vector3(x0, t, z0), Vector3(x1, t, z0), Vector3(x1, t, z1), Vector3(x0, t, z1), c, Vector3.UP)
		for s: float in [-1.0, 1.0]:
			CP._quad(r, Vector3(-hx, t, s * hz), Vector3(hx, t, s * hz), Vector3(hx, 0, s * hz), Vector3(-hx, 0, s * hz), deep, Vector3(0, 0, s))
			CP._quad(r, Vector3(s * hx, t, -hz), Vector3(s * hx, t, hz), Vector3(s * hx, 0, hz), Vector3(s * hx, 0, -hz), deep, Vector3(s, 0, 0))
			if not with_fringe:
				continue
			for f in 40:
				var z := -hz + 0.04 + (2.0 * hz - 0.08) * f / 39.0
				CP._box(r, Vector3(s * (hx + 0.028), 0.006, z), Vector3(0.056, 0.006, 0.012), CREAM.darkened(0.05 * float(f % 3)))
	)


# ---------------------------------------------------------------- shelves and books

static func _shelf(root: Node3D, id: String) -> void:
	var big := "big" in id or "large" in id
	var W := 1.5 if big else 0.75
	var a := "shelf_A" in id
	_make(root, id.trim_suffix("_decorated"), func(k: Dictionary) -> void:
		var w := _s(k, "wood")
		var D := 0.38
		if a:   # a plank on two iron brackets, for a wall
			_sb(w, Vector3(0, 0.3 - 0.0225, 0), Vector3(W, 0.045, D), 0.012, OAK, Basis(), 3)
			var m := _s(k, "metal")
			for x: float in [-W * 0.5 + 0.16, W * 0.5 - 0.16]:
				_sb(m, Vector3(x, 0.15, -D * 0.5 + 0.012), Vector3(0.03, 0.26, 0.024), 0.006, IRON, Basis(), 1)
				_sb(m, Vector3(x, 0.245, 0.0), Vector3(0.03, 0.02, D - 0.04), 0.006, IRON, Basis(), 1)
				var pts := []
				var rad := []
				for i in 9:   # a curled brace
					var ang := PI * 0.5 * i / 8.0
					pts.append(Vector3(x, 0.245 - 0.2 * sin(ang) * 0.9, -D * 0.5 + 0.02 + (D - 0.08) * (1.0 - cos(ang))))
					rad.append(0.008)
				CP._tube(m, pts, rad, IRON, 6)
				for y: float in [0.06, 0.2]:
					CP._lathe(m, [[0.0, 0.0], [0.009, 0.0], [0.007, 0.004], [0.0, 0.006]], 6, func(_i, _a): return IRON.lightened(0.2),
							Vector3(x, y, -D * 0.5 + 0.024))
		else:   # a ledge with shaped end boards
			_sb(w, Vector3(0, 0.0225, 0), Vector3(W, 0.045, D), 0.012, OAK, Basis(), 3)
			for s: float in [-1.0, 1.0]:
				_sb(w, Vector3(s * (W * 0.5 - 0.02), 0.15, 0), Vector3(0.04, 0.3, D), 0.012, OAK, Basis(), 3)
				CP._tube(w, [Vector3(s * (W * 0.5 - 0.02), 0.3, -D * 0.5 + 0.02), Vector3(s * (W * 0.5 - 0.02), 0.3, D * 0.5 - 0.02)], [0.024, 0.024], OAK_D, 8)
			_sb(w, Vector3(0, 0.08, -D * 0.5 + 0.015), Vector3(W - 0.06, 0.07, 0.03), 0.008, OAK_D, Basis(), 2))
	if id == "furniture/shelf_B_large_decorated":
		_sub(root, "furniture/book_set", Vector3(-0.38, 0.045, 0.0))
		_sub(root, "furniture/pictureframe_standing_A", Vector3(0.12, 0.045, -0.02), 0.0, 1.2)
		_sub(root, "furniture/cactus_small_A", Vector3(0.48, 0.045, 0.0))
	elif id == "furniture/shelf_B_small_decorated":
		_sub(root, "furniture/lamp_table", Vector3(-0.1, 0.045, 0.0), 0.0, 0.9)
		_sub(root, "furniture/book_single", Vector3(0.27, 0.045, 0.0), 0.0, 0.9)


# The book set and the single book (Ted, Dec 6: the old ones clipped into each other): book_set.gd.
static func _books(root: Node3D, id: String) -> void:
	load("res://scripts/book_set.gd").make(root, id)
