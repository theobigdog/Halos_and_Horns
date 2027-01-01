# Yard-sale structures, made for the map Everything Must Go (Dec 25 2026): an open garage, folding tables, lawn signs, a clothes rack, a banner over the
# street, a tree house, a trampoline and a tube man. Drawn with yard_sale_pen.gd (the beach pieces' two materials, shingles, nylon); the garage, tree
# house and tube man are in everything_must_go_big.gd. One mesh a kind and look, made once.
# Prices stand on tables, signs and racks only, never on a prop: a prop with a tag would give away the disguise that has none.
# Fronts: +z. Where one stands: garage floor 0.10, its workbench 0.94, its shelves; tables 0.775; tree house 2.4 up a stair; trampoline 0.70 (put a
# bouncy pad in its middle, 0.37 under its bed, out of sight: the pad does the bouncing).
extends RefCounted

const Pen = preload("res://scripts/yard_sale_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")
const Big = preload("res://scripts/everything_must_go_big.gd")

const KINDS := {"yard_garage": "Garage, open (walk through)", "folding_table": "Folding table (yard sale)", "sale_sign": "Lawn sign (yard sale)", "clothes_rack": "Clothes rack (yard sale)",
	"sale_banner": "Banner over a street (Everything Must Go)", "tree_house": "Tree house on stilts (climb up)", "trampoline": "Trampoline (put a bouncy pad in it)", "tube_man": "Dancing tube man"}
const SIZES := {"yard_garage": Vector3(6.2, 4.5, 6.9), "folding_table": Vector3(1.9, 0.8, 0.86), "sale_sign": Vector3(0.96, 1.25, 0.12), "clothes_rack": Vector3(2.1, 1.95, 0.7),
	"sale_banner": Vector3(10.2, 5.9, 0.6), "tree_house": Vector3(3.6, 5.2, 6.0), "trampoline": Vector3(3.4, 0.78, 3.4), "tube_man": Vector3(4.6, 7.0, 1.2)}   # x, y, z in metres; origin = bottom middle, front +z

const RED := Color(0.86, 0.20, 0.15)
const WHITE := Color(0.95, 0.94, 0.90)
const CREAM := Color(0.96, 0.90, 0.74)
const TEAL := Color(0.10, 0.60, 0.60)
const BLUE := Color(0.16, 0.38, 0.72)
const YELLOW := Color(0.99, 0.80, 0.22)
const PINK := Color(0.98, 0.45, 0.58)
const GREEN := Color(0.33, 0.66, 0.30)
const ORANGE := Color(0.97, 0.52, 0.14)
const INK := Color(0.10, 0.10, 0.14)
const CARD := Color(0.72, 0.55, 0.36)
const STEEL := Color(0.62, 0.64, 0.67)
const PINE := Color(0.80, 0.64, 0.42)
const HEMP := Color(0.82, 0.70, 0.48)
const GOLD := Color(1.0, 0.80, 0.34)

# folding tables: [name, cloth (0 none, 1 plain, 2 checked), its colors, the card's words, card, ink]
const TABLES := [["Bare: each $1", 0, WHITE, WHITE, "EACH $1", YELLOW, INK], ["Red check: each $5", 2, RED, WHITE, "EACH $5", WHITE, RED], ["Blue cloth: 2 for $3", 1, BLUE, WHITE, "2 FOR $3", YELLOW, INK],
	["Yellow check: all $10", 2, YELLOW, WHITE, "ALL $10", WHITE, BLUE], ["Black cloth: half off", 1, Color(0.13, 0.11, 0.14), RED, "HALF OFF", RED, CREAM], ["White cloth: pay what you like", 1, WHITE, GOLD, "PAY WHAT YOU LIKE", CREAM, BLUE],
	["Green check: 3 for $2", 2, GREEN, WHITE, "3 FOR $2", YELLOW, INK], ["Bare: sold", 0, WHITE, WHITE, "SOLD", RED, WHITE]]
# lawn signs: [name, lines, board, ink, second ink, arrow (0 none, 1 to the reader's right, -1 left)]
const SIGNS := [["Yard sale, arrow right", ["YARD", "SALE"], YELLOW, INK, RED, 1], ["Yard sale, arrow left", ["YARD", "SALE"], YELLOW, INK, RED, -1], ["Everything must go", ["EVERYTHING", "MUST GO"], WHITE, RED, INK, 0],
	["Sold", ["SOLD"], RED, WHITE, WHITE, 0], ["Free", ["FREE", "TAKE IT"], Color(0.62, 0.86, 0.38), INK, INK, 0], ["Toys $1", ["TOYS", "$1"], PINK, WHITE, YELLOW, 0], ["Books $2", ["BOOKS", "$2"], CREAM, BLUE, RED, 0],
	["Swords $20", ["SWORDS $20", "USED ONCE"], CARD, INK, Color(0.50, 0.09, 0.06), 0], ["Cakes $3", ["CAKES", "$3"], PINK, CREAM, WHITE, 0], ["Loud things $15", ["LOUD THINGS", "$15"], Color(0.20, 0.18, 0.28), YELLOW, PINK, 0],
	["Souls half off", ["SOULS", "HALF OFF"], Color(0.15, 0.12, 0.14), ORANGE, RED, 0], ["Hello neighbors", ["HELLO", "NEIGHBORS"], WHITE, RED, ORANGE, 0], ["Mine", ["MINE"], ORANGE, WHITE, WHITE, 0],
	["Also mine", ["ALSO MINE"], TEAL, WHITE, WHITE, 0], ["Haunted, no returns", ["HAUNTED", "NO RETURNS"], CARD, INK, INK, 0], ["Lemonade $1", ["LEMONADE", "$1"], YELLOW, Color(0.20, 0.45, 0.16), RED, 0],
	["No early birds", ["NO EARLY", "BIRDS"], Color(0.55, 0.80, 0.92), INK, RED, 0], ["Plants $4", ["PLANTS", "$4"], Color(0.24, 0.48, 0.26), CREAM, YELLOW, 0]]
const LOOKS := {"yard_garage": ["White, red door", "Slate blue, white door", "Barn red, cream door", "Yellow, teal door", "White, door stuck half way", "Slate blue, door stuck half way", "Barn red, door stuck half way", "Yellow, door stuck half way"],
	"clothes_rack": ["Summer things: $3", "Stage costumes: $8", "Robes and capes: $12"], "sale_banner": ["Red and white", "Blue and yellow"], "tree_house": ["Patched boards"] + Big.TreeHouses.NAMES, "trampoline": ["Blue pad", "Red pad"],
	"tube_man": ["Red, with horns", "White and gold, with a halo"]}
const BED := 0.70        # the trampoline's bed

static var _built := {}
static var _guard := Mutex.new()


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	match kind:
		"folding_table": return TABLES.map(func(t: Array) -> String: return t[0])
		"sale_sign": return SIGNS.map(func(t: Array) -> String: return t[0])
	return LOOKS.get(kind, [])


static func cats(kind: String) -> Array:
	match kind:
		"yard_garage": return ["Buildings"]
		"sale_sign", "sale_banner": return ["Signs", "Street/Road"]
		"tree_house", "trampoline": return ["Playground", "Buildings"] if kind == "tree_house" else ["Playground"]
	return ["Decorations", "Street/Road"]


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return [S.material(false), S.material(true), Pen.nylon_material()]


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, looks(kind).size() - 1)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	var d := _data(kind, look)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = d[0]
	mi.set_meta("no_grime", true)   # (it is weathered by its own shaders)
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in d[1]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	if kind == "sale_banner":
		root.add_child(load("res://scripts/cloth_give.gd").pick(Vector3(7.5, 1.05, 0.10), Vector3(0, 4.28, 0)))
	return root


static func _data(kind: String, look: int) -> Array:   # [mesh, solids]
	var low: bool = kind == "yard_garage" and load("res://scripts/graphics.gd").quality <= 0   # (its shingles have a plainer material on Low)
	var key := "%s:%d:%s" % [kind, look, low]
	_guard.lock()
	if not _built.has(key):
		var k := Pen.new()
		match kind:
			"folding_table": _table(k, TABLES[look])
			"sale_sign": _sign(k, SIGNS[look], look)
			"clothes_rack": _rack(k, look)
			"sale_banner": _banner(k, look)
			"trampoline": _trampoline(k, look)
			_: Big.draw(k, kind, look)
		_built[key] = [k.mesh(), k.shapes]
	var out: Array = _built[key]
	_guard.unlock()
	return out


# ---------------------------------------------------------------- the folding table

const TOP := 0.775

static func _round_rect(hx: float, hz: float, r: float, n := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in 4:
		var c := Vector2((hx - r) * (1 if q in [0, 3] else -1), (hz - r) * (1 if q < 2 else -1))
		for i in n + 1:
			out.append(c + Vector2.from_angle(PI * 0.5 * (q + float(i) / n)) * r)
	return out


# One patch of cloth with its own flat color: f(u, v) is the cloth's place there.
static func _patch(k: Pen, f: Callable, u0: float, u1: float, v0: float, v1: float, col: Color, hem: float, up: Vector3, sway := 0.0) -> void:
	var ids := []
	for q: Array in [[u0, v0], [u1, v0], [u1, v1], [u0, v1]]:
		var p: Vector3 = f.call(q[0], q[1])
		var du: Vector3 = (f.call(q[0] + 0.012, q[1]) as Vector3) - (f.call(q[0] - 0.012, q[1]) as Vector3)
		var dv: Vector3 = (f.call(q[0], q[1] + 0.012) as Vector3) - (f.call(q[0], q[1] - 0.012) as Vector3)
		var nn := du.cross(dv).normalized()
		var want := up if up != Vector3.ZERO else Vector3(p.x, 0, p.z)
		if nn.dot(want) < 0.0:
			nn = -nn
		ids.append(k.cloth.add(k.at * p, (k.at.basis * nn).normalized(), Pen.a(col, sway), Vector2(q[0], q[1]), Vector2(1.0, maxf(hem - q[1], 0.0) + 0.0001 if hem > 0.0 else 1.0)))
	k.cloth.quad(ids[0], ids[1], ids[2], ids[3])


static func _table(k: Pen, t: Array) -> void:
	var hx := 0.915
	var hz := 0.38
	# the top: molded plastic, speckled, with a rolled lip under its edge
	var flat := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, TOP - 0.019, 0))
	k.plate(_round_rect(hx, hz, 0.055), 0.038, flat, Color(0.87, 0.86, 0.82), S.GLOSS)
	var lip := []
	for q in _round_rect(hx - 0.014, hz - 0.014, 0.045, 4):
		lip.append(Vector3(q.x, TOP - 0.042, q.y))
	k.tube(lip, 0.011, 6, Color(0.78, 0.77, 0.73), S.GLOSS, 0, true)
	# steel legs that fold: a hoop at each end, a bar across, a stay to the middle
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.70
		var hoop := [Vector3(x, TOP - 0.045, -0.29), Vector3(x + sx * 0.035, 0.40, -0.31), Vector3(x + sx * 0.055, 0.10, -0.32), Vector3(x + sx * 0.058, 0.045, -0.305), Vector3(x + sx * 0.06, 0.028, -0.27),
				Vector3(x + sx * 0.06, 0.028, 0.27), Vector3(x + sx * 0.058, 0.045, 0.305), Vector3(x + sx * 0.055, 0.10, 0.32), Vector3(x + sx * 0.035, 0.40, 0.31), Vector3(x, TOP - 0.045, 0.29)]
		k.tube(hoop, 0.0135, 8, STEEL, S.METAL, 0)
		k.tube([Vector3(x + sx * 0.022, 0.52, -0.302), Vector3(x + sx * 0.022, 0.52, 0.302)], 0.009, 6, STEEL, S.METAL, 0)
		k.tube([Vector3(x + sx * 0.022, 0.52, 0.0), Vector3(sx * 0.26, TOP - 0.05, 0.0)], 0.009, 6, STEEL, S.METAL, 0)
		k.board(Vector3(sx * 0.26, TOP - 0.049, 0), Vector3(0.07, 0.022, 0.09), Basis(), STEEL.darkened(0.2), S.METAL, 0.003)
		for sz: float in [-1.0, 1.0]:
			k.lathe(Vector3(x + sx * 0.06, 0.0, sz * 0.20), [[0.0, 0.0], [0.020, 0.0], [0.021, 0.022], [0.0, 0.024]], 8, INK, S.GLOSS)
			k.lathe(Vector3(x, TOP - 0.062, sz * 0.29), [[0.0, 0.0], [0.024, 0.0], [0.024, 0.02], [0.0, 0.021]], 8, STEEL.darkened(0.25), S.METAL)
		k.box(Vector3(x + sx * 0.035, 0.36, 0), Vector3(0.09, 0.72, 0.65))
	var cloth: int = t[1]
	if cloth > 0:
		# the cloth: flat on top, then down all round in soft folds, its corners lower
		var c0: Color = t[2]
		var c1: Color = t[3]
		var cell := 0.1017 if cloth == 2 else 0.183
		var nx := roundi(hx * 2.0 / cell)
		var nz := roundi(hz * 2.0 / cell)
		var tint := func(i: int, j: int) -> Color:
			if cloth == 1:
				return c0
			var m := (i & 1) + (j & 1)
			return c1 if m == 0 else (c0 if m == 2 else c0.lerp(c1, 0.48))
		var over := func(u: float, v: float) -> Vector3: return Vector3(u, TOP + 0.003 + 0.0012 * sin(u * 9.0) * sin(v * 11.0), v)
		for i in nx:
			for j in nz:
				var x0 := -hx + hx * 2.0 * i / nx
				var z0 := -hz + hz * 2.0 * j / nz
				_patch(k, over, x0, x0 + hx * 2.0 / nx, z0, z0 + hz * 2.0 / nz, tint.call(i, j), 0.0, Vector3.UP)
		var ring := 2.0 * (nx + nz)
		var drop := 0.235
		var hang := func(u: float, v: float) -> Vector3:   # u: cells round the edge, v: metres down
			u = fposmod(u, ring)
			var p := Vector2.ZERO
			var out := Vector2.ZERO
			var lx := hx * 2.0 / nx
			var lz := hz * 2.0 / nz
			if u < nx: p = Vector2(-hx + u * lx, hz); out = Vector2(0, 1)
			elif u < nx + nz: p = Vector2(hx, hz - (u - nx) * lz); out = Vector2(1, 0)
			elif u < nx * 2 + nz: p = Vector2(hx - (u - nx - nz) * lx, -hz); out = Vector2(0, -1)
			else: p = Vector2(-hx, -hz + (u - nx * 2 - nz) * lz); out = Vector2(-1, 0)
			var near := 9.0
			for c: float in [0.0, nx, nx + nz, nx * 2 + nz, ring]:
				near = minf(near, absf(u - c))
			var corner := exp(-near * near * 0.35)
			out = out.lerp(Vector2(signf(p.x), signf(p.y)).normalized(), corner * 0.8).normalized()
			var s := v / drop
			var fold := (0.022 * sin(u * 1.55 + 0.6) + 0.012 * sin(u * 2.9 + 2.0)) * s + 0.030 * s + 0.05 * corner * s
			p += out * (0.0035 + maxf(fold, 0.004 * s))
			return Vector3(p.x, TOP + 0.003 - v * (1.0 + 0.32 * corner), p.y)
		var rows := 3 if cloth == 2 else 3
		for i in int(ring):
			for j in rows:
				var m := i if i < nx else i - nx
				_patch(k, hang, i, i + 1, drop * j / rows, drop * (j + 1) / rows, tint.call(m, j + 1) if cloth == 2 else (c0 if j < rows - 1 or c1 == c0 else c1), drop, Vector3.ZERO)
		k.box(Vector3(0, TOP - 0.128, 0), Vector3(1.86, 0.26, 0.79))
	else:
		k.box(Vector3(0, TOP - 0.028, 0), Vector3(1.83, 0.056, 0.76))
	# the price, on a card taped to the front
	var z := hz + (0.062 if cloth > 0 else 0.012)
	var wide: float = minf(0.30 + 0.062 * str(t[4]).length(), 1.15)
	var lean := Basis(Vector3.BACK, 0.028 * (1 if cloth else -1)) * Basis(Vector3.RIGHT, -0.09)
	var card := Transform3D(lean, Vector3(-0.22 if cloth else 0.18, TOP - 0.105, z))
	k.board(card.origin, Vector3(wide, 0.007, 0.185), lean * Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), t[5], S.GLOSS, 0.002)
	k.words(t[4], Pen.flat(card * Transform3D(Basis(), Vector3(0, -0.048, 0.0044))), 0.098, t[6], {"weight": 0.22, "gap": 0.24, "bounce": 0.4, "wide": 1.05, "fit": wide - 0.09})
	for sx: float in [-1.0, 1.0]:
		k.board(card * Vector3(sx * (wide * 0.5 - 0.05), 0.085, 0.002), Vector3(0.05, 0.010, 0.05), lean * Basis(Vector3.BACK, sx * 0.4) * Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Color(0.90, 0.86, 0.70), S.GLOSS, 0.001)


# ---------------------------------------------------------------- the lawn sign: painted by somebody in a hurry, the same on both sides

static func _sign(k: Pen, t: Array, look: int) -> void:
	var paper: Color = t[2]
	var kraft := paper == CARD
	for sx: float in [-1.0, 1.0]:
		var c := PINE.darkened(0.16 * Pen.h(look, int(sx) + 5))
		k.board(Vector3(sx * 0.27, 0.58, 0), Vector3(1.16, 0.030, 0.042), Basis(Vector3.BACK, PI * 0.5 + 0.012 * sx), c, S.WOOD, 0.004, 0, c.lightened(0.1))
	k.box(Vector3(0, 0.30, 0), Vector3(0.60, 0.60, 0.05))
	# two sheets of board, one on each side of the stakes, their edges ragged where a knife slipped
	var hx := 0.45
	var y0 := 0.60
	var y1 := 1.19
	for z: float in [1.0, -1.0]:
		var o := PackedVector2Array()
		for q: Array in [[-hx, y0], [-0.1, y0], [hx, y0], [hx, 0.9], [hx, y1], [0.12, y1], [-hx, y1], [-hx, 0.86]]:
			var i := o.size() + look * 9
			o.append(Vector2(q[0] + 0.012 * (Pen.h(i, 2) - 0.5), q[1] + 0.014 * (Pen.h(i, 4) - 0.5)))
		k.plate(o, 0.010, Transform3D(Basis(), Vector3(0, 0, z * 0.0215)), paper, S.ROUGH if kraft else S.PAINT)
		var f := Transform3D(Basis(Vector3.UP, 0.0 if z > 0 else PI), Vector3.ZERO)
		var on := func(y: float) -> Callable: return Pen.flat(f * Transform3D(Basis(), Vector3(0, y, 0.0272)))
		var lines: Array = t[1]
		var arrow: int = int(t[5])
		if lines.size() == 1:
			k.words(lines[0], on.call(0.775), 0.27, t[3], {"weight": 0.24, "gap": 0.26, "bounce": 0.6, "fit": 0.76})
		else:
			var first: bool = str(lines[0]).length() <= 6
			k.words(lines[0], on.call(0.94 if first else 0.965), 0.185 if first else 0.15, t[3], {"weight": 0.23, "gap": 0.25, "bounce": 0.6, "fit": 0.78})
			k.words(lines[1], on.call(0.69 if arrow == 0 else 0.755), 0.185 if arrow == 0 else 0.15, t[4], {"weight": 0.23, "gap": 0.25, "bounce": 0.6, "fit": 0.78})
		if arrow != 0:   # (the way it points is a place on the street, so it turns over on the back)
			var d := float(arrow) * z
			var ar := on.call(0.665) as Callable
			k._stroke(PackedVector2Array([Vector2(-0.30 * d, 0.0), Vector2(0.28 * d, 0.004)]), false, 0.030, 0.0, 0.0, ar, t[4], S.GLOSS)
			k._stroke(PackedVector2Array([Vector2(0.19 * d, 0.052), Vector2(0.30 * d, 0.004), Vector2(0.20 * d, -0.045)]), false, 0.030, 0.0, 0.0014, ar, t[4], S.GLOSS)
		else:   # a line dashed under it
			k._stroke(PackedVector2Array([Vector2(-0.30, 0.0), Vector2(-0.05, 0.010), Vector2(0.28, -0.003)]), false, 0.014, 0.0, 0.0, on.call(0.648 if lines.size() > 1 else 0.70), t[4], S.GLOSS)
	for sx: float in [-1.0, 1.0]:
		for y: float in [0.68, 1.11]:
			for z: float in [-1.0, 1.0]:
				k.lathe(Vector3(sx * 0.27, y, z * 0.0262), [[0.011, 0.0], [0.010, 0.003], [0.0, 0.0042]], 7, STEEL, S.METAL, Pen.basis_y(Vector3(0, 0, z)))
	k.box(Vector3(0, 0.895, 0), Vector3(0.90, 0.60, 0.056))


# ---------------------------------------------------------------- the clothes rack

# [what, color, second color]: 0 shirt, 1 dress, 2 coat, 3 robe or cape
const CLOTHES := [
	[[1, Color(0.95, 0.75, 0.28), WHITE], [0, Color(0.93, 0.93, 0.90), BLUE], [0, RED, WHITE], [1, TEAL, CREAM], [0, Color(0.55, 0.72, 0.86), WHITE], [1, PINK, WHITE], [0, GREEN, YELLOW], [2, Color(0.76, 0.62, 0.42), INK], [0, ORANGE, WHITE], [1, Color(0.42, 0.36, 0.66), WHITE]],
	[[2, INK, GOLD], [0, Color(0.72, 0.12, 0.45), GOLD], [2, Color(0.55, 0.10, 0.12), GOLD], [0, INK, PINK], [1, Color(0.80, 0.80, 0.86), INK], [2, Color(0.20, 0.22, 0.48), WHITE], [0, YELLOW, INK], [2, Color(0.30, 0.16, 0.36), PINK], [0, TEAL, GOLD], [2, INK, RED]],
	[[3, WHITE, GOLD], [3, Color(0.34, 0.30, 0.52), GOLD], [3, WHITE, Color(0.60, 0.76, 0.92)], [3, Color(0.46, 0.30, 0.20), HEMP], [3, Color(0.52, 0.08, 0.08), INK], [3, INK, RED], [3, Color(0.93, 0.86, 0.66), GOLD], [3, Color(0.20, 0.34, 0.26), GOLD], [3, INK, Color(0.52, 0.08, 0.08)]]]

static func _rack(k: Pen, look: int) -> void:
	var rail := 1.74
	for sx: float in [-1.0, 1.0]:
		k.tube([Vector3(sx * 0.93, 0.13, 0), Vector3(sx * 0.93, 1.70, 0), Vector3(sx * 0.93, 1.80, 0)], 0.016, 9, STEEL, S.METAL, 2)
		k.lathe(Vector3(sx * 0.93, 1.80, 0), [[0.017, 0.0], [0.024, 0.008], [0.024, 0.024], [0.012, 0.036], [0.0, 0.038]], 10, INK, S.GLOSS)
		k.lathe(Vector3(sx * 0.93, 0.98, 0), [[0.017, 0.0], [0.023, 0.004], [0.023, 0.05], [0.017, 0.054]], 10, INK, S.GLOSS)
		k.tube([Vector3(sx * 0.93, 0.13, -0.30), Vector3(sx * 0.93, 0.13, 0.30)], 0.016, 9, STEEL, S.METAL)
		k.tube([Vector3(sx * 0.93, 0.42, 0.0), Vector3(sx * 0.93, 0.13, 0.22)], 0.009, 6, STEEL, S.METAL, 0)
		k.tube([Vector3(sx * 0.93, 0.42, 0.0), Vector3(sx * 0.93, 0.13, -0.22)], 0.009, 6, STEEL, S.METAL, 0)
		for sz: float in [-1.0, 1.0]:   # a castor
			var c := Vector3(sx * 0.93, 0.0, sz * 0.27)
			k.lathe(c + Vector3(0, 0.09, 0), [[0.011, 0.0], [0.011, 0.03]], 7, STEEL.darkened(0.2), S.METAL)
			for s2: float in [-1.0, 1.0]:
				k.board(c + Vector3(0.018 * s2, 0.066, 0.008), Vector3(0.006, 0.07, 0.04), Basis(), STEEL.darkened(0.15), S.METAL, 0.002)
			k.lathe(c + Vector3(-0.012, 0.036, 0.014), [[0.0, 0.0], [0.034, 0.0], [0.036, 0.006], [0.036, 0.018], [0.034, 0.024], [0.0, 0.024]], 12, INK, S.GLOSS, Pen.basis_y(Vector3.RIGHT))
		k.box(Vector3(sx * 0.93, 0.95, 0), Vector3(0.05, 1.70, 0.05))
		k.box(Vector3(sx * 0.93, 0.075, 0), Vector3(0.06, 0.15, 0.62))
	k.tube([Vector3(-0.93, rail, 0), Vector3(0.93, rail, 0)], 0.0145, 9, STEEL, S.METAL, 0)
	k.tube([Vector3(-0.93, 0.15, 0), Vector3(0.93, 0.15, 0)], 0.0125, 8, STEEL, S.METAL, 0)
	var list: Array = CLOTHES[look]
	for i in list.size():
		_garment(k, Vector3(-0.72 + 1.40 * i / (list.size() - 1.0) + 0.03 * (Pen.h(i, 61) - 0.5), rail, 0), list[i], i + look * 20)
	k.box(Vector3(-0.02, 1.13, 0), Vector3(1.60, 1.14, 0.44))
	# the price on the end post, and one on the rail for whoever comes from the other side
	var say: String = ["$3", "$8", "$12"][look]
	k.tag(say, Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.93, 1.50, 0.028)), 0.24, YELLOW, INK, 0.0)
	k.tag(say, Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.1), Vector3(-0.966, 1.50, 0.0)), 0.24, YELLOW, INK, 0.0)


# One on its hanger: rows of rings round it, narrow across the rail's way (x) and wide in z, hung a little askew.
static func _garment(k: Pen, at: Vector3, g: Array, i: int) -> void:
	var what: int = g[0]
	var c: Color = g[1]
	var trim: Color = g[2]
	var was := k.at
	k.at = k.at * Transform3D(Basis(Vector3.UP, 0.22 * (Pen.h(i, 62) - 0.5)), at)
	k.tube([Vector3(0, 0.017, 0), Vector3(0.0, 0.008, 0.017), Vector3(0, -0.012, 0.020), Vector3(0, -0.035, 0.006), Vector3(0, -0.07, 0)], 0.0028, 4, STEEL, S.METAL, 0)
	var long: float = [0.62, 0.98, 0.98, 1.12][what] * (0.93 + 0.12 * Pen.h(i, 63))
	var rows := 9
	var n := 14
	var half := func(v: float) -> float:
		match what:
			0: return lerpf(0.185, 0.195, v) - 0.012 * sin(PI * v)
			1: return 0.165 - 0.055 * exp(-pow((v - 0.36) / 0.14, 2.0)) + 0.085 * smoothstep(0.4, 1.0, v)
			2: return 0.190 + 0.035 * smoothstep(0.35, 1.0, v)
		return 0.165 + 0.075 * v
	k.sheet(rows, n, func(a: int, b: int) -> Array:
		var v := a / float(rows)
		var an := TAU * b / n
		var w: float = half.call(v)
		var y := -0.085 - long * v
		if a == 0:   # the shoulders slope to the neck
			w *= 0.42
			y += 0.030
		elif a == 1:
			y += 0.055 + 0.0 * v
		var deep := 0.026 + 0.012 * v + 0.010 * absf(sin(an * 3.0 + i)) * smoothstep(0.2, 1.0, v)
		var col := c
		if what == 1 and a >= rows - 1: col = trim
		elif what == 0 and i % 3 == 1 and a % 2 == 0: col = trim
		elif what == 3 and (a >= rows - 1 or a == 0): col = trim
		elif what == 2 and absf(cos(an)) < 0.35 and sin(an) > 0.0 and a > 0 and b % 2 == 0: col = c
		return [Vector3(sin(an) * deep + 0.010 * sin(v * 5.0 + i), y, cos(an) * w), Pen.a(col, 0.05 * v * v), Vector2(cos(an) * w, v * long), Vector2(1.0, (1.0 - v) * long + 0.0001)], Vector3.ZERO, 0, k.cloth)
	# (a ring of cloth looks outward: `sheet` turned it by its middle)
	for sz: float in [-1.0, 1.0]:
		if what == 1:
			continue
		var arm: float = [0.24, 0.0, 0.56, 0.50][what]
		var s0 := Vector3(0, -0.085 - 0.012, sz * (0.165 if what != 3 else 0.150))
		var s1 := s0 + Vector3(0.008, -arm, sz * (0.055 if what != 0 else 0.075))
		var pts := []
		for q in 5:
			pts.append(s0.lerp(s1, q / 4.0) + Vector3(0.012 * sin(q * 1.3 + i), 0, sz * 0.012 * sin(PI * q / 4.0)))
		var fat := 0.050 if what != 3 else 0.062
		k.tube(pts, [Vector2(fat * 0.55, 0.022), Vector2(fat * 0.92, 0.026), Vector2(fat, 0.027), Vector2(fat, 0.027), Vector2(fat * (1.05 if what != 3 else 1.4), 0.028)], 9, [c, c, c, c, trim if what > 1 else c], S.ROUGH, 3, false, Vector3(0, 0, 1))
	if what == 2:   # buttons and a collar
		for q in 4:
			k.egg(Vector3(0.036, -0.28 - 0.13 * q, 0.0), Vector3(0.004, 0.010, 0.010), 4, 7, trim, S.GLOSS)
	k.at = was


# ---------------------------------------------------------------- the banner over the street

static func _banner(k: Pen, look: int) -> void:
	var cols: Array = [[RED, WHITE, YELLOW], [BLUE, YELLOW, WHITE]][look]
	for sx: float in [-1.0, 1.0]:
		var c := PINE.darkened(0.10 * Pen.h(int(sx) + 3, 71))
		k.lathe(Vector3(sx * 4.9, 0, 0), [[0.0, 0.0], [0.105, 0.0], [0.100, 1.5], [0.085, 5.42], [0.0, 5.43]], 14, c, S.WOOD)
		k.cyl(Vector3(sx * 4.9, 2.72, 0), 0.10, 5.44)
		k.wound(Vector3(sx * 4.9, 0, 0), 0.090, 4.98, 4, 0.016, 12, HEMP)
		k.wound(Vector3(sx * 4.9, 0, 0), 0.094, 3.62, 3, 0.016, 12, HEMP)
		# a tub of cement holds it up
		k.lathe(Vector3(sx * 4.9, 0, 0), [[0.0, 0.0], [0.225, 0.0], [0.255, 0.27], [0.268, 0.275], [0.268, 0.300], [0.240, 0.302], [0.236, 0.262], [0.09, 0.270]], 20, cols[0], S.PAINT)
		k.cyl(Vector3(sx * 4.9, 0.15, 0), 0.26, 0.30)
		if sx < 0.0:   # on top: a halo, or horns
			k.ring(Vector3(sx * 4.9, 5.66, 0), Basis(Vector3(0.6, 0, 0.8), 0.24), 0.17, 0.021, 24, 7, Pen.a(GOLD, 0.8), S.GLOW)
			for i in 3:
				var an := TAU * i / 3.0
				k.tube([Vector3(sx * 4.9, 5.42, 0), Vector3(sx * 4.9 + cos(an) * 0.16, 5.65, sin(an) * 0.16)], 0.005, 4, STEEL, S.METAL, 0)
		else:
			for s2: float in [-1.0, 1.0]:
				k.horn(Vector3(sx * 4.9 + s2 * 0.045, 5.40, 0), Vector3(s2, 0, 0), 0.34, 0.042, RED, 9)
	var hw := 3.75
	var sag := func(x: float) -> float: return 0.20 * (1.0 - x * x / 24.0)
	var wave := func(x: float, v: float) -> float: return 0.055 * sin(x * 1.35 + 0.6) * (0.35 + 0.65 * v) + 0.02 * sin(x * 3.1 + v * 2.0)
	var place := func(x: float, v: float) -> Vector3: return Vector3(x, 5.02 - sag.call(x) - 1.12 * v, wave.call(x, v))
	# the cloth, with a stripe along its top and foot
	for i in 30:
		var x0 := -hw + hw * 2.0 * i / 30.0
		var x1 := x0 + hw * 2.0 / 30.0
		for r: Array in [[0.0, 0.08, cols[0]], [0.08, 0.5, cols[1]], [0.5, 0.92, cols[1]], [0.92, 1.0, cols[0]]]:
			_patch(k, func(u: float, v: float) -> Vector3: return place.call(u, v / 1.12), x0, x1, r[0] * 1.12, r[1] * 1.12, r[2], 1.12, Vector3.BACK)
	for z: float in [1.0, -1.0]:
		var on := func(u: float, v: float, w: float) -> Array:
			var q: Vector3 = place.call(u * z, 1.0 - v / 1.12)
			return [q + Vector3(0, 0, z * (0.006 + w)), Vector3(0, 0, z)]
		k.printed("EVERYTHING MUST GO", func(u: float, v: float, w: float) -> Array: return on.call(u, v + 0.305, w), 0.54, cols[0], {"weight": 0.215, "gap": 0.30, "bounce": 0.4, "wide": 1.0, "fit": 7.0})
	# (the cloth isn't solid: what is thrown or flies goes through it, Jan 1. "Cloth" below is for Creative's clicks)
	# the ropes, and a string of flags below
	var top := []
	for i in 25:
		var x := -4.85 + 9.7 * i / 24.0
		top.append(Vector3(x, 5.03 - 0.20 * (1.0 - x * x / 24.0), wave.call(x, 0.0) if absf(x) < hw else 0.0))
	k.tube(top, 0.012, 6, HEMP, S.ROPE, 0)
	for sx: float in [-1.0, 1.0]:
		k.tube([Vector3(sx * 4.85, 3.66, 0), place.call(sx * hw, 1.0) + Vector3(0, 0.02, 0)], 0.010, 5, HEMP, S.ROPE, 3)
	var low := []
	var flags := 19
	var dip := func(x: float) -> float: return 3.66 - 0.36 * (1.0 - x * x / 23.5)
	for i in 21:
		var x := -4.85 + 9.7 * i / 20.0
		low.append(Vector3(x, dip.call(x), 0))
	k.tube(low, 0.008, 5, HEMP, S.ROPE, 0)
	for i in flags:
		var x := -4.4 + 8.8 * i / (flags - 1.0)
		var c: Color = [cols[0], cols[2], cols[1], TEAL][i % 4]
		var y: float = dip.call(x)
		k.sheet(4, 4, func(a: int, b: int) -> Array:
			var v := a / 4.0
			var u := (b / 4.0 - 0.5) * 0.32 * (1.0 - v)
			return [Vector3(x + u, y - 0.34 * v + 0.004, 0.02 * sin(v * 3.0 + i)), Pen.a(c, 0.55 * v), Vector2(u, v * 0.34), Vector2((1.0 - v) * 0.16 - absf(u) + 0.0001, 1.0)], Vector3.BACK, 0, k.cloth)


# ---------------------------------------------------------------- the trampoline

static func _trampoline(k: Pen, look: int) -> void:
	var pad: Color = [BLUE, RED][look]
	var big := 1.58
	k.ring(Vector3(0, BED - 0.03, 0), Basis(), big, 0.026, 40, 8, STEEL, S.METAL)
	for i in 4:   # legs: a W each, on a skid
		var an := PI * 0.25 + PI * 0.5 * i
		var out := Vector3(cos(an), 0, sin(an))
		var side := out.cross(Vector3.UP)
		var pts := []
		for q: Array in [[-0.52, BED - 0.05], [-0.50, 0.16], [-0.42, 0.04], [0.42, 0.04], [0.50, 0.16], [0.52, BED - 0.05]]:
			pts.append(out * (big - 0.03 if q[1] < 0.3 else sqrt(big * big - q[0] * q[0])) + side * float(q[0]) + Vector3.UP * float(q[1]))
		k.tube(pts, 0.022, 8, STEEL, S.METAL, 3)
		for s: float in [-1.0, 1.0]:
			k.box(out * (big - 0.02) + side * 0.51 * s + Vector3.UP * 0.33, Vector3(0.06, 0.66, 0.06))
	# the bed, woven black, with a target sewn on it
	var rings := [0.0, 0.3, 0.34, 0.62, 0.66, 1.0, 1.24]
	k.sheet(6, 40, func(a: int, b: int) -> Array:
		var r: float = rings[a]
		var an := TAU * b / 40.0
		return [Vector3(cos(an) * r, BED - 0.004, sin(an) * r), Pen.a(Color(0.10, 0.10, 0.12) if a in [0, 1, 4, 5, 6] else (Color(0.10, 0.10, 0.12) if a == 3 else WHITE.darkened(0.2)), 0.0), Vector2(cos(an) * r, sin(an) * r), Vector2(1.0, 1.0)], Vector3.UP, 0, k.cloth)
	for i in 36:   # springs
		var an := TAU * (i + 0.5) / 36.0
		var d := Vector3(cos(an), 0, sin(an))
		k.tube([d * 1.235 + Vector3.UP * (BED - 0.012), d * 1.555 + Vector3.UP * (BED - 0.028)], 0.009, 5, STEEL.lightened(0.15), S.METAL, 0)
	# the pad over them, in eight lengths, puffed between its seams
	for g in 8:
		var c := pad if g % 2 == 0 else pad.lerp(WHITE, 0.82)
		for up: float in [1.0, -1.0]:
			k.sheet(6, 8, func(a: int, b: int) -> Array:
				var v := a / 6.0
				var u := b / 8.0
				var an := TAU * (g + u) / 8.0
				var r := lerpf(1.20, 1.66, v)
				var puff := pow(sin(PI * v), 0.5) * (0.55 + 0.45 * pow(sin(PI * u), 0.4))
				return [Vector3(cos(an) * r, BED + 0.012 + (0.040 * puff if up > 0 else -0.006 * puff), sin(an) * r), Pen.a(c, 0.9), Vector2(u * 1.12, v * 0.46)], Vector3.UP * up, S.GLOSS)
	# what one stands on: the pad and the bed, a round in eight blocks
	for i in 8:
		var pts := []
		for y: float in [BED - 0.07, BED + 0.03]:
			for q: Array in [[0.0, 0.0], [1.66, 0.0], [1.66, 0.5], [1.66, 1.0]]:
				var an := TAU * (i + float(q[1])) / 8.0
				pts.append(Vector3(cos(an) * q[0], y - (0.03 if q[0] == 0.0 and y > BED else 0.0), sin(an) * q[0]))
		k.hull(pts)
