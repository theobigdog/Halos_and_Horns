# Bookshelves and bookcases (Ted, Dec 20: "Can we add some bookshelves and book cases props, for angels, demons,
# neutrals, contemporary and medieval."): five styles, each a low bookshelf (bookshelf_low_<style>, two shelves, about
# 0.9 m) and a tall bookcase (bookcase_tall_<style>, four, about 2 m). Props: a demon can be one. The books are real ones
# (book_set.gd `shelved`: boards, spine, pages, gilt), each its own size and cloth, standing, leaning and lying in piles.
#   holy      ivory and gold: fluted columns with gilt capitals, a halo and wings on top; white, sky-blue and gold books.
#   hell      charred boards with jagged tops, fangs under every shelf, claw feet, horns and a skull; blood, soot and bone books.
#   plain     an honest oak bookcase: a moulded top, a bracket plinth, a boarded back; every colour of cloth.
#   modern    black steel and walnut, open at the back (low: a white cube unit on thin legs); paperbacks sorted by colour.
#   medieval  thick dark oak with pointed ends, iron straps, a carved arcade: a chained library, its big ribbed books on
#             iron rods and chains; rolls of parchment.
# E (prop_animator `_shelf_act`, pose() here): looks only, and everything goes back exactly where it was.
#   holy "flutter": a book slides out, turns over, and flies a little round on its covers.
#   hell "chomp": a book comes out, turns round and bites the air: teeth, a tongue.
#   plain "secret": one book tips out like a lever; its neighbours part, and two yellow eyes look out of the dark.
#   modern "topple": a row of paperbacks goes over like dominoes, then thinks better of it.
#   medieval "rattle": a chained book tries to get away.
# The moving books are nodes of their own ("Act_<name>", built the same on every copy); everything else is one mesh a
# material. Stands on its origin, centred, front +z. Fixed seeds: every copy, real or a disguise, is the same.
extends RefCounted

static var PG: GDScript:
	get:
		if PG == null:
			PG = load("res://scripts/playground.gd")
		return PG
static var FT: GDScript:
	get:
		if FT == null:
			FT = load("res://scripts/fountains.gd")
		return FT
static var HL: GDScript:
	get:
		if HL == null:
			HL = load("res://scripts/holy_lights.gd")
		return HL
static var DD: GDScript:
	get:
		if DD == null:
			DD = load("res://scripts/demon_den.gd")
		return DD
static var DS: GDScript:
	get:
		if DS == null:
			DS = load("res://scripts/den_skull.gd")
		return DS
const CP = preload("res://scripts/classic_props.gd")
const Grain = preload("res://scripts/board_grain.gd")
const RM = preload("res://scripts/refined_models.gd")
const Books = preload("res://scripts/book_set.gd")
# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var Finish: GDScript:
	get:
		if Finish == null:
			Finish = load("res://scripts/finish2_b17.gd")
		return Finish

const STYLES := ["holy", "hell", "plain", "modern", "medieval"]
const KINDS := {"holy": "flutter", "hell": "chomp", "plain": "secret", "modern": "topple", "medieval": "rattle"}   # (PropAnims)
# type -> [label, size]. The sizes are the models' own (tests/test_new_props.gd measures them).
const TYPES := {
	"bookshelf_low_plain": ["Bookshelf, low (oak)", Vector3(1.08, 0.9, 0.39)],
	"bookcase_tall_plain": ["Bookcase, tall (oak)", Vector3(1.08, 2.0, 0.39)],
	"bookshelf_low_modern": ["Contemporary bookshelf (white cubes)", Vector3(1.0, 0.92, 0.34)],
	"bookcase_tall_modern": ["Contemporary bookcase (steel and walnut)", Vector3(1.01, 1.96, 0.35)],
	"bookshelf_low_medieval": ["Medieval bookshelf (oak and iron)", Vector3(1.07, 1.03, 0.39)],
	"bookcase_tall_medieval": ["Medieval bookcase (chained library)", Vector3(1.07, 2.08, 0.39)],
	"bookshelf_low_holy": ["Heavenly bookshelf (ivory and gold)", Vector3(1.09, 1.036, 0.392)],
	"bookcase_tall_holy": ["Heavenly bookcase (columns, halo and wings)", Vector3(1.09, 2.29, 0.392)],
	"bookshelf_low_hell": ["Hellish bookshelf (charred, horned)", Vector3(1.09, 1.105, 0.362)],
	"bookcase_tall_hell": ["Hellish bookcase (horns, fangs and a skull)", Vector3(1.09, 2.22, 0.362)],
}

const OAK := Color(0.6, 0.39, 0.22)
const OAK_D := Color(0.47, 0.29, 0.16)
const WALNUT := Color(0.42, 0.26, 0.16)
const LACQUER := Color(0.93, 0.93, 0.91)
const STEEL := Color(0.1, 0.1, 0.11)
const DARK_OAK := Color(0.34, 0.21, 0.12)
const IRON := Color(0.2, 0.19, 0.19)
const IVORY := Color(0.95, 0.92, 0.85)
const IVORY_D := Color(0.86, 0.82, 0.74)
const GOLD := Color(0.96, 0.77, 0.36)
const CHAR := Color(0.15, 0.115, 0.105)
const CHAR_D := Color(0.095, 0.075, 0.07)
const HORN := Color(0.3, 0.22, 0.17)
const FANG := Color(0.88, 0.82, 0.66)
const PARCH := Color(0.86, 0.77, 0.58)

# How each style's books look: cloths, how thick and tall and deep they run, and shelved()'s labels, rules and cords.
const LIBRARY := {
	"plain": {"cols": [Color(0.55, 0.14, 0.12), Color(0.15, 0.27, 0.47), Color(0.17, 0.36, 0.22), Color(0.48, 0.29, 0.14), Color(0.36, 0.2, 0.42),
			Color(0.72, 0.55, 0.24), Color(0.2, 0.2, 0.23), Color(0.62, 0.33, 0.16), Color(0.3, 0.43, 0.45)],
			"labels": [Color(0.86, 0.79, 0.62), Color(0.13, 0.1, 0.09), Color(0.5, 0.1, 0.1)], "t": [0.034, 0.068], "h": [0.7, 0.98], "round": 0.3, "rules": 0.55, "cords": 0.15},
	"modern": {"cols": [], "labels": [Color(0.97, 0.97, 0.95), Color(0.1, 0.1, 0.12)], "t": [0.028, 0.052], "h": [0.72, 0.92], "round": 0.05, "rules": 0.0, "cords": 0.0},
	"medieval": {"cols": [Color(0.36, 0.2, 0.11), Color(0.27, 0.15, 0.09), Color(0.45, 0.29, 0.16), Color(0.34, 0.1, 0.08), Color(0.2, 0.22, 0.15), Color(0.62, 0.52, 0.37)],
			"labels": [Color(0.74, 0.65, 0.46)], "t": [0.055, 0.092], "h": [0.78, 0.98], "round": 0.34, "rules": 0.0, "cords": 1.0},
	"holy": {"cols": [Color(0.95, 0.94, 0.9), Color(0.62, 0.77, 0.9), Color(0.85, 0.68, 0.32), Color(0.9, 0.85, 0.72), Color(0.4, 0.58, 0.8), Color(0.92, 0.78, 0.78)],
			"labels": [Color(0.86, 0.68, 0.3), Color(0.98, 0.97, 0.94)], "t": [0.036, 0.066], "h": [0.72, 0.97], "round": 0.3, "rules": 0.8, "cords": 0.0},
	"hell": {"cols": [Color(0.4, 0.045, 0.05), Color(0.12, 0.09, 0.1), Color(0.27, 0.07, 0.06), Color(0.5, 0.17, 0.07), Color(0.72, 0.64, 0.47), Color(0.2, 0.12, 0.22)],
			"labels": [Color(0.08, 0.05, 0.05), Color(0.62, 0.12, 0.06)], "t": [0.038, 0.076], "h": [0.68, 0.98], "round": 0.34, "rules": 0.35, "cords": 0.5},
}
# The contemporary books, in the order they stand: a slow rainbow
const RAINBOW := [Color(0.82, 0.2, 0.17), Color(0.88, 0.4, 0.16), Color(0.93, 0.62, 0.18), Color(0.94, 0.8, 0.34), Color(0.6, 0.72, 0.32), Color(0.22, 0.55, 0.42),
		Color(0.17, 0.5, 0.6), Color(0.2, 0.36, 0.62), Color(0.42, 0.3, 0.58), Color(0.7, 0.32, 0.5), Color(0.92, 0.9, 0.86), Color(0.2, 0.2, 0.22)]

const ACT_TIME := {"flutter": 3.4, "chomp": 3.0, "secret": 3.5, "topple": 3.2, "rattle": 1.9}

static var _built := {}


static func has(type_name: String) -> bool:
	return TYPES.has(type_name)


static func types() -> Dictionary:
	var out := {}
	for t: String in TYPES:
		var tall := t.begins_with("bookcase")
		out[t] = {"shape": "box", "size": TYPES[t][1], "label": TYPES[t][0], "hp": 140 if tall else 105, "speed": 4.9 if tall else 5.7,
				"mass": 3.0 if tall else 2.0, "cat": "Furniture"}   # (first guesses: a crate is 110 / 5.5 / 2.0)
	return out


static func style(type_name: String) -> String:
	return type_name.get_slice("_", 2)


static func make(type_name: String) -> Node3D:
	if not _built.has(type_name):
		_built[type_name] = _build(type_name)
	var d: Dictionary = _built[type_name]
	var root := Node3D.new()
	for e: Array in d["parts"]:
		_put(root, e, d["shift"])
	Finish.shelf_back(root, type_name, d["shift"])   # (Dec 23: what it is like behind)
	for act: Dictionary in d["acts"]:
		var g := Node3D.new()
		g.name = "Act_" + str(act["name"])
		g.transform = (act["at"] as Transform3D).translated(d["shift"])
		g.set_meta("act", act["info"])
		g.visible = act["name"] != "Eyes"
		root.add_child(g)
		for sub: Dictionary in act["subs"]:
			var h := Node3D.new()
			h.name = sub["name"]
			h.position = sub["pivot"]
			g.add_child(h)
			for e: Array in sub["parts"]:
				_put(h, e)
	return root


static func _put(at: Node3D, e: Array, pos := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.name = str(e[0]).to_pascal_case()
	mi.mesh = e[1]
	mi.material_override = material(e[0])
	mi.position = pos
	at.add_child(mi)


# Every material they use (fx_warmup.gd).
static func materials() -> Array:
	var out := []
	for b in ["Cloth", "Cover", "Pages", "Gilt", "wood", "lacquer", "steel", "marble", "gold", "iron", "bone", "tooth", "fang", "tongue", "glow", "eyes"]:
		out.append(material(b))
	return out


static func material(bucket: String) -> Material:
	match bucket:
		"Cloth", "Pages", "Gilt": return Books._materials()[bucket]
		"Cloth2", "Gilt2": return Books._materials()[bucket.left(-1)]   # (a moving book's own: the same cloth)
		"eyes": return load("res://scripts/hell_gate.gd").material("sign")   # (its colours lit from inside, steady)
		"Cover": return RM._paint(Color.WHITE, 0.55, 0.0)
		"wood": return Grain.material(0.72)
		"lacquer": return RM._paint(Color.WHITE, 0.36, 0.0)
		"steel": return RM._paint(Color.WHITE, 0.5, 0.4)
		"fang": return HL.material("wax_white")   # (smooth ivory: the skulls' bone has growth lines, stripes on a thing this small)
		"tongue": return CP._vmat("glossy", 0.45)
		"marble": return FT.mat(1)
		"gold": return FT.mat(3)
		"iron": return FT.mat(4)
		"bone": return DD.part_material("bone", false)
		"tooth": return DD.part_material("tooth", false)
		"glow": return HL.material("glow")
	return CP._vmat("", 0.8)


static func _build(t: String) -> Dictionary:
	var k: RefCounted = PG.Kit.new()
	var b := {"Cloth": CP._begin(), "Pages": CP._begin(), "Gilt": CP._begin()}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(t)   # (a String's hash: the same on every computer)
	var c := {"k": k, "b": b, "rng": rng, "style": style(t), "acts": [], "tall": t.begins_with("bookcase")}
	match c["style"]:
		"holy": _holy(c)
		"hell": _hell(c)
		"modern": _modern_tall(c) if c["tall"] else _modern_low(c)
		"medieval": _medieval(c)
		_: _plain(c)
	var parts := []
	for e: Array in k.done()["parts"]:
		parts.append([e[0], Grain.lay(e[1]) if e[0] == "wood" else e[1]])   # (its grain along every board and shelf)
	if c["style"] == "modern":   # (paperbacks: smooth card, not cloth)
		b["Cover"] = b["Cloth"]
		b.erase("Cloth")
		for act: Dictionary in c["acts"]:
			for sub: Dictionary in act["subs"]:
				for e: Array in sub["parts"]:
					e[0] = "Cover" if e[0] == "Cloth" else e[0]
	for m: String in b:
		var mesh: ArrayMesh = (b[m] as SurfaceTool).commit()
		if mesh.get_surface_count() > 0:
			parts.append([m, mesh])
	# (the front overhangs more than the back: everything moved so its middle is the origin's, as its collision box is)
	var box: AABB = parts[0][1].get_aabb()
	for e: Array in parts:
		box = box.merge((e[1] as ArrayMesh).get_aabb())
	return {"parts": parts, "acts": c["acts"], "shift": Vector3(0, 0, -box.get_center().z)}


# ---------------------------------------------------------------- books on shelves

# A run of books from x0 to x1 standing on y, spines about at zf, none taller than `room`. o: "deep" how deep the shelf
# is; "stack" a pile of lying books at this share of the run (0..1, none if missing); "full" no leaning book at the end.
static func _row(c: Dictionary, x0: float, x1: float, y: float, room: float, zf: float, o := {}) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var L: Dictionary = LIBRARY[c["style"]]
	var deep: float = o.get("deep", 0.24)
	var x := x0 + 0.002
	var pile_at := INF
	if o.has("stack"):
		pile_at = lerpf(x0, x1 - 0.26, float(o["stack"]))
	var left := 0   # books left in this set (the same cloth, size and label)
	var spec := []
	var last_h := 0.0
	while true:
		if x >= pile_at:
			pile_at = INF
			x += _pile(c, x, y, room, zf, deep) + 0.004
			left = 0
			last_h = 0.0
			continue
		if left <= 0:
			spec = _pick(c, room, deep, (x - float(c.get("x0", x0))) / (float(c.get("x1", x1)) - float(c.get("x0", x0))))
			left = rng.randi_range(2, 4) if rng.randf() < 0.3 else 1
		var t: float = spec[0]
		if x + t > minf(x1, pile_at + 0.02):
			if pile_at < INF:
				x = pile_at
				continue
			break
		Books.shelved(c["b"], Transform3D(Basis(), Vector3(x + t * 0.5, y, zf - rng.randf_range(0.0, 0.01) - float(spec[2]) * 0.5)), t, spec[1], spec[2], spec[3], spec[4])
		x += t + 0.0025
		last_h = spec[1]
		left -= 1
	# one more leaning on the last, if there is a gap it fits
	if o.get("full", false) or last_h <= 0.0:
		return
	spec = _pick(c, room, deep, 1.0)
	var t: float = minf(spec[0], 0.042)
	var h: float = minf(spec[1], last_h - 0.01)
	for i in range(4, 26):
		var a := i * 0.02
		if h * sin(a) + t * cos(a) > x1 - x:
			if i > 4:
				a -= 0.02
				var bas := Basis(Vector3.BACK, a)   # (its foot out along the shelf, its head back on the last one)
				var px := x + h * sin(a) + 0.001
				Books.shelved(c["b"], Transform3D(bas, Vector3(px, y, zf - 0.006 - float(spec[2]) * 0.5) - bas * Vector3(-t * 0.5, 0, 0)), t, h, spec[2], spec[3], spec[4])
			return


# [thick, tall, deep, cloth, look] for one book.
static func _pick(c: Dictionary, room: float, deep: float, along: float) -> Array:
	var rng: RandomNumberGenerator = c["rng"]
	var L: Dictionary = LIBRARY[c["style"]]
	var t := rng.randf_range(L["t"][0], L["t"][1])
	var h := (room - 0.012) * rng.randf_range(L["h"][0], L["h"][1])
	var d := deep * rng.randf_range(0.82, 1.0)
	var look := {"round": L["round"], "at": rng.randf_range(0.5, 0.72), "tall": rng.randf_range(0.1, 0.2)}
	var col: Color
	if c["style"] == "modern":
		var u := clampf(along, 0.0, 0.999) * float(c.get("span", 1.0)) + float(c.get("from", 0.0))
		col = RAINBOW[int(u * RAINBOW.size()) % RAINBOW.size()]
	else:
		col = (L["cols"] as Array)[rng.randi() % (L["cols"] as Array).size()]
	col = col.lightened(rng.randf_range(0.0, 0.1)) if rng.randf() < 0.5 else col.darkened(rng.randf_range(0.0, 0.14))
	if rng.randf() < 0.62:
		look["label"] = (L["labels"] as Array)[rng.randi() % (L["labels"] as Array).size()]
	if rng.randf() < float(L["rules"]):
		look["rules"] = 1 if look.has("label") and rng.randf() < 0.5 else 2
		if c["style"] == "hell":
			look["metal"] = Color(0.75, 0.3, 0.14)
	elif rng.randf() < float(L["cords"]):
		look["cords"] = rng.randi_range(3, 4)
		look.erase("label")
	return [t, h, d, col, look]


# Two to four books lying in a pile, spines out, the biggest at the bottom. Returns how wide it is.
static func _pile(c: Dictionary, x: float, y: float, room: float, zf: float, deep: float) -> float:
	var rng: RandomNumberGenerator = c["rng"]
	var wide := minf(room * 0.9, 0.25)
	var at := y
	var lie := Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK)   # (its thickness up, its foot to the right, its spine still out)
	for i in 3:
		var s := _pick(c, room, deep, 0.3 + 0.2 * i)
		var h := wide * (1.0 - 0.1 * i) - rng.randf_range(0.0, 0.015)
		if at + float(s[0]) > y + room * 0.72:
			break
		var turn := Basis(Vector3.UP, rng.randf_range(-0.05, 0.05))
		Books.shelved(c["b"], Transform3D(turn * lie, Vector3(x + wide * 0.5, at + float(s[0]) * 0.5 + 0.0004, zf - 0.01 - deep * 0.5) + turn * Vector3(h * 0.5, 0, 0)), s[0], h, float(s[2]) * 0.97, s[3], s[4])
		at += float(s[0]) + 0.0008
	return wide


# ---------------------------------------------------------------- the books that move

# One part of an act: {"name", "pivot", "parts": [[material, mesh], ...]} from Kit buckets and book buckets.
static func _sub(nm: String, pivot: Vector3, k, b := {}) -> Dictionary:
	var parts := []
	if k != null:
		for e: Array in k.done()["parts"]:
			parts.append([e[0], Grain.lay(e[1]) if e[0] == "wood" else e[1]])
	for m in b:
		var mesh: ArrayMesh = (b[m] as SurfaceTool).commit()
		if mesh.get_surface_count() > 0:
			parts.append([m, mesh])
	return {"name": nm, "pivot": pivot, "parts": parts}


# A whole book as one act, its foot in the middle of its bottom at `at`.
static func _act_book(c: Dictionary, nm: String, at: Vector3, s: Array, info := {}) -> void:
	var b := {"Cloth": CP._begin(), "Pages": CP._begin(), "Gilt": CP._begin()}
	Books.shelved(b, Transform3D(), s[0], s[1], s[2], s[3], s[4], 6)
	info["t"] = s[0]
	info["h"] = s[1]
	info["d"] = s[2]
	c["acts"].append({"name": nm, "at": Transform3D(Basis(), at), "info": info, "subs": [_sub("Book", Vector3.ZERO, null, b)]})


# A book that opens: two covers, each with its half of the pages, hinged at the spine. teeth: fangs along the fore-edges
# and a tongue (all inside it while it is shut).
static func _act_opening(c: Dictionary, nm: String, at: Vector3, t: float, h: float, d: float, col: Color, metal: Color, teeth := false) -> void:
	var a := t * 0.5
	var bulge := minf(t * 0.3, 0.018)
	var zs := d * 0.5 - bulge
	var bd := 0.0055
	var subs := []
	for s: float in [-1.0, 1.0]:
		var pivot := Vector3(s * (a - bd * 0.5), 0, zs)
		var k: RefCounted = PG.Kit.new()
		k.cbox(k.st("Cloth2"), Vector3(s * (a - bd * 0.5), h * 0.5, (zs - d * 0.5) * 0.5) - pivot, Vector3(bd, h, zs + d * 0.5), 0.0012, col)
		# (a gilt frame on the cover: seen when it opens)
		for y: float in [0.07, 0.93]:
			k.cbox(k.st("Gilt2"), Vector3(s * a, h * y, (zs - d * 0.5) * 0.5) - pivot, Vector3(0.0012, 0.004, d * 0.74), 0.0003, metal)
		var b := {"Pages": CP._begin()}
		var x0 := 0.0004 * s
		var x1 := s * (a - bd - 0.0006)
		var ring := PackedVector2Array([Vector2(minf(x0, x1), -d * 0.5 + 0.005), Vector2(maxf(x0, x1), -d * 0.5 + 0.005), Vector2(maxf(x0, x1), zs - 0.0006), Vector2(minf(x0, x1), zs - 0.0006)])
		Books._block(b["Pages"], Transform3D(Basis(), -pivot), ring, 0.005, h - 0.005, a)
		if teeth:
			var n := 6
			for i in n:
				var y := h * (0.1 + 0.8 * (i + (0.25 if s > 0.0 else 0.75)) / n)
				var ln := t * (0.42 if i % 3 != 1 else 0.3)
				var root := Vector3(s * 0.002, y, -d * 0.5 + 0.017) - pivot
				FT._taper(k, k.st("fang"), [root, root + Vector3(-s * ln * 0.55, 0, -0.001), root + Vector3(-s * ln, 0, 0.002)], [0.0095, 0.007, 0.0], FANG, 7)
			if s > 0.0:
				k.blob(k.st("tongue"), Vector3(0.004, h * 0.5, -d * 0.12) - pivot, Vector3(t * 0.17, h * 0.17, d * 0.3), Color(0.66, 0.1, 0.12), 6, 12)
		subs.append(_sub("Left" if s < 0.0 else "Right", pivot, k, b))
	# the spine: a curved shell the covers hang from, two gilt rules
	var ks: RefCounted = PG.Kit.new()
	var st: SurfaceTool = ks.st("Cloth2")
	var n := 6
	var outer := []
	var inner := []
	for i in n + 1:
		var ang := PI - PI * i / n
		outer.append(Vector2(a * cos(ang), zs + bulge * sin(ang)))
		inner.append(Vector2((a - bd) * cos(ang), zs + (bulge - bd * 0.8) * sin(ang)))
	ks.grp(st)
	for i in n:
		var p: Vector2 = outer[i]
		var q: Vector2 = outer[i + 1]
		ks.quad(st, Vector3(p.x, 0, p.y), Vector3(q.x, 0, q.y), Vector3(q.x, h, q.y), Vector3(p.x, h, p.y), col, Vector3(p.x + q.x, 0, p.y + q.y - zs * 2.0))
	ks.grp(st)
	for i in n:
		var p: Vector2 = inner[i]
		var q: Vector2 = inner[i + 1]
		ks.quad(st, Vector3(p.x, 0, p.y), Vector3(q.x, 0, q.y), Vector3(q.x, h, q.y), Vector3(p.x, h, p.y), col, -Vector3(p.x + q.x, 0, p.y + q.y - zs * 2.0 + 0.001))
	for y: float in [0.0, h]:
		ks.grp(st)
		for i in n:
			ks.quad(st, Vector3(outer[i].x, y, outer[i].y), Vector3(outer[i + 1].x, y, outer[i + 1].y), Vector3(inner[i + 1].x, y, inner[i + 1].y), Vector3(inner[i].x, y, inner[i].y), col, Vector3(0, y - 0.001, 0))
	for e: int in [0, n]:
		ks.grp(st)
		ks.quad(st, Vector3(outer[e].x, 0, outer[e].y), Vector3(inner[e].x, 0, inner[e].y), Vector3(inner[e].x, h, inner[e].y), Vector3(outer[e].x, h, outer[e].y), col, Vector3.FORWARD)
	var bs := {"Gilt": CP._begin()}
	for y: float in [0.08, 0.56, 0.72, 0.92]:
		Books._shell(bs["Gilt"], Transform3D(), a, bulge, zs, h * y - 0.002, h * y + 0.002, 0.0014, metal, 6, 0.0006)
	subs.append(_sub("Spine", Vector3.ZERO, ks, bs))
	c["acts"].append({"name": nm, "at": Transform3D(Basis(), at), "info": {"t": t, "h": h, "d": d}, "subs": subs})


# ---------------------------------------------------------------- what E does

# Where everything is t seconds into the act. acts: {name: the "Act_" node}; "rest": its transform on the shelf (kept in
# a meta by the animator).
static func pose(kind: String, acts: Dictionary, t: float) -> void:
	var T: float = ACT_TIME[kind]
	var done := t >= T
	for nm: String in acts:
		var n: Node3D = acts[nm]
		n.transform = n.get_meta("rest")
		if nm == "Eyes":
			n.visible = false
		for h: String in ["Left", "Right"]:
			var hinge := n.get_node_or_null(h) as Node3D
			if hinge != null:
				hinge.rotation = Vector3.ZERO
	if done:
		return
	match kind:
		"flutter": _pose_flutter(acts["Book"], t)
		"chomp": _pose_chomp(acts["Book"], t)
		"secret": _pose_secret(acts, t)
		"topple": _pose_topple(acts, t)
		"rattle": _pose_rattle(acts, t)


# (0 before a, 1 after b, eased between)
static func _s(t: float, a: float, b: float) -> float:
	return smoothstep(a, b, t)


# Turned by `bas` about its own middle, moved by `off`.
static func _about(n: Node3D, bas: Basis, off: Vector3) -> void:
	var m := Vector3(0, float(n.get_meta("act")["h"]) * 0.5, 0)
	n.transform = (n.get_meta("rest") as Transform3D) * Transform3D(bas, m + off - bas * m)


static func _open(n: Node3D, a: float) -> void:
	(n.get_node("Left") as Node3D).rotation.y = a
	(n.get_node("Right") as Node3D).rotation.y = -a


static func _pose_flutter(n: Node3D, t: float) -> void:
	var out := _s(t, 0.0, 0.45) * (1.0 - _s(t, 2.9, 3.35))
	var fly := _s(t, 0.35, 0.8) * (1.0 - _s(t, 2.5, 2.95))
	var u := clampf((t - 0.6) / 2.1, 0.0, 1.0)
	var round_ := sin(u * TAU)
	var flap := 0.85 + 0.6 * sin(t * 15.0)
	_open(n, flap * fly)
	var bas := Basis(Vector3.UP, -0.5 * cos(u * TAU) * fly + 0.0) * Basis(Vector3.BACK, -0.35 * round_ * fly) * Basis(Vector3.RIGHT, PI * 0.5 * fly)
	_about(n, bas, Vector3(0.2 * round_ * fly, (0.14 + 0.07 * sin(u * PI) - 0.02 * sin(t * 15.0)) * fly, 0.31 * out + 0.12 * fly * sin(u * PI)))


static func _pose_chomp(n: Node3D, t: float) -> void:
	var out := _s(t, 0.0, 0.4) * (1.0 - _s(t, 2.55, 2.95))
	var turn := _s(t, 0.35, 0.8) * (1.0 - _s(t, 2.1, 2.55))
	var bite := 0.0
	var lunge := 0.0
	for i in 3:   # (three bites: slow open, quick shut)
		var at := 0.85 + i * 0.42
		bite = maxf(bite, _s(t, at, at + 0.22) * (1.0 - _s(t, at + 0.24, at + 0.31)))
		lunge += _s(t, at + 0.2, at + 0.3) * (1.0 - _s(t, at + 0.3, at + 0.42))
	_open(n, 0.62 * bite)
	var bas := Basis(Vector3.RIGHT, -0.12 * bite) * Basis(Vector3.BACK, PI * 0.5 * turn) * Basis(Vector3.UP, PI * turn)
	_about(n, bas, Vector3(0, 0.03 * turn, 0.3 * out + 0.06 * lunge))


static func _pose_secret(acts: Dictionary, t: float) -> void:
	var lever: Node3D = acts["Lever"]
	var tip := _s(t, 0.0, 0.3) * (1.0 - _s(t, 0.42, 0.62))   # (back up before its neighbours come out past it)
	var foot := Vector3(0, 0, float(lever.get_meta("act")["d"]) * 0.5)
	var bas := Basis(Vector3.RIGHT, 0.55 * tip)
	lever.transform = (lever.get_meta("rest") as Transform3D) * Transform3D(bas, foot - bas * foot)
	var part := _s(t, 0.6, 1.1) * (1.0 - _s(t, 2.85, 3.4))
	for s: String in ["CurtainL", "CurtainR"]:
		var n: Node3D = acts[s]
		var d: float = n.get_meta("act")["d"]
		var side := -1.0 if s.ends_with("L") else 1.0
		# out clear of the row first, then aside
		n.transform = Transform3D(Basis(), Vector3(side * float(n.get_meta("act")["t"]) * 0.92 * _s(part, 0.5, 1.0), 0, (d + 0.012) * _s(part, 0.0, 0.55))) * (n.get_meta("rest") as Transform3D)
	var eyes: Node3D = acts["Eyes"]
	eyes.visible = part > 0.55
	var look := (_s(t, 1.35, 1.5) - 2.0 * _s(t, 1.8, 2.0) + _s(t, 2.25, 2.4)) * -1.0
	var shut := 1.0 - (_s(t, 1.12, 1.18) * (1.0 - _s(t, 1.2, 1.28)) + _s(t, 2.1, 2.15) * (1.0 - _s(t, 2.17, 2.24)))
	eyes.transform = Transform3D(Basis.from_scale(Vector3(1, maxf(shut, 0.04), 1)), Vector3(0.012 * look, 0, 0)) * Transform3D()
	eyes.transform = Transform3D(Basis(), (eyes.get_meta("rest") as Transform3D).origin) * eyes.transform


# The paperbacks: all standing at the left of their run; they lean one after another until the last rests on the end.
static func _pose_topple(acts: Dictionary, t: float) -> void:
	var n := acts.size()
	for i in n:
		var b: Node3D = acts["B%d" % i]
		var info: Dictionary = b.get_meta("act")
		var go := 0.12 + i * 0.03
		var down := _s(t, go, go + 0.34)
		down += 0.05 * sin(clampf((t - go - 0.34) / 0.3, 0.0, 1.0) * PI)   # (a little bounce as it lands)
		down *= 1.0 - _s(t, 2.35 - i * 0.02, 2.95 - i * 0.02)
		var a: float = float(info["lean"]) * down
		var foot := Vector3(float(info["t"]) * 0.5, 0, 0)   # (it goes over on its right-hand bottom edge)
		var bas := Basis(Vector3.BACK, -a)
		b.transform = (b.get_meta("rest") as Transform3D) * Transform3D(bas, foot - bas * foot + Vector3(float(info["slide"]) * down, 0, 0))


static func _pose_rattle(acts: Dictionary, t: float) -> void:
	var b: Node3D = acts["Book"]
	var info: Dictionary = b.get_meta("act")
	var pull := _s(t, 0.0, 0.12) * (1.0 - _s(t, 1.55, 1.85))
	var shake := sin(t * 27.0) * exp(-pow((t - 0.75) / 0.55, 2.0))
	var foot := Vector3(0, 0, float(info["d"]) * 0.5)
	var bas := Basis(Vector3.UP, 0.05 * sin(t * 19.0) * pull) * Basis(Vector3.RIGHT, (0.27 + 0.13 * shake) * pull)
	b.transform = (b.get_meta("rest") as Transform3D) * Transform3D(bas, foot - bas * foot + Vector3(0, 0, 0.012 * pull))
	if acts.has("Chain"):
		(acts["Chain"] as Node3D).transform = (acts["Chain"].get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, 0.4 * sin(t * 23.0) * pull), Vector3.ZERO)


# [when, sound, dB] over the act.
static func sounds(kind: String) -> Array:
	match kind:
		"flutter": return [[0.05, "rustle", -12.0], [0.7, "rustle", -9.0], [1.3, "rustle", -9.0], [1.9, "rustle", -10.0], [3.2, "thump", -16.0]]
		"chomp": return [[0.1, "gnash_growl", -10.0], [1.07, "gnash_snap", -9.0], [1.49, "gnash_snap", -9.0], [1.91, "gnash_snap", -7.0], [2.85, "thump", -16.0]]
		"secret": return [[0.09, "book_tips", -5.0], [0.58, "books_part", -9.0], [1.1, "eyes_wake", -14.0], [2.8, "books_close", -9.0], [3.21, "book_home", -5.0]]
		"topple": return [[0.2, "clatter", -12.0], [0.75, "thump", -13.0], [2.5, "rustle", -14.0]]
	return [[0.02, "chain", -8.0], [0.35, "clatter", -14.0], [0.7, "chain", -9.0], [1.6, "thump", -15.0]]


# ---------------------------------------------------------------- the cases

static func _box(c: Dictionary, part: String, at: Vector3, sz: Vector3, col: Color, ch := 0.004, bas := Basis()) -> void:
	c["k"].cbox(c["k"].st(part), at, sz, ch, col, bas)


# A flat shape in the x-y plane (or turned by bas), t thick about its middle. Closed.
static func _slab(c: Dictionary, part: String, pts: Array, at: Vector3, t: float, col: Color, bas := Basis()) -> void:
	var k = c["k"]
	var s: SurfaceTool = k.st(part)
	var poly := PackedVector2Array(pts)
	var idx := Geometry2D.triangulate_polygon(poly)
	for f: float in [1.0, -1.0]:
		k.grp(s)
		for i in range(0, idx.size(), 3):
			var v := []
			for e in 3:
				v.append(at + bas * Vector3(poly[idx[i + e]].x, poly[idx[i + e]].y, f * t * 0.5))
			k.tri(s, v[0], v[1], v[2], col, bas.z * f)
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		var before := poly[(i + poly.size() - 1) % poly.size()]
		if absf((p - before).angle_to(q - p)) > 0.5:
			k.grp(s)
		k.quad(s, at + bas * Vector3(p.x, p.y, -t * 0.5), at + bas * Vector3(q.x, q.y, -t * 0.5), at + bas * Vector3(q.x, q.y, t * 0.5), at + bas * Vector3(p.x, p.y, t * 0.5),
				col, bas * Vector3(q.y - p.y, p.x - q.x, 0) * signf(area))


# The bottom edge of an apron, from x -w to w: feet at the ends, a curve between. Its top at y1.
static func _apron(w: float, y1: float, foot: float, rise: float) -> Array:
	var pts := [Vector2(-w, y1), Vector2(-w, 0.0), Vector2(-w + foot, 0.0)]
	for i in 7:
		var a := PI * 0.5 * i / 6.0
		pts.append(Vector2(-w + foot + 0.045 * sin(a), rise * (1.0 - cos(a))))
	for i in 7:
		var a := PI * 0.5 * (6 - i) / 6.0
		pts.append(Vector2(w - foot - 0.045 * sin(a), rise * (1.0 - cos(a))))
	pts.append_array([Vector2(w - foot, 0.0), Vector2(w, 0.0), Vector2(w, y1)])
	# (the first and last of each curve sit on the foot's corner already)
	pts.remove_at(3)
	pts.remove_at(pts.size() - 4)
	return pts


# ---- plain: oak

static func _plain(c: Dictionary) -> void:
	var tall: bool = c["tall"]
	var W := 0.5          # half its width, outside the sides
	var D := 0.33
	var top := 1.9 if tall else 0.84
	var st := 0.03
	var zf := D * 0.5
	for s: float in [-1.0, 1.0]:
		_box(c, "wood", Vector3(s * (W - st * 0.5), top * 0.5 + 0.02, 0), Vector3(st, top - 0.04, D), OAK)
		# a face frame stile, a bead down it
		_box(c, "wood", Vector3(s * (W - 0.024), (top + 0.1) * 0.5, zf + 0.006), Vector3(0.052, top - 0.1, 0.02), OAK.lightened(0.05), 0.003)
		c["k"].bar(c["k"].st("wood"), Vector3(s * (W - 0.024), 0.16, zf + 0.0165), Vector3(s * (W - 0.024), top - 0.09, zf + 0.0165), 0.0055, OAK_D, 8)
	# the back: upright boards with a dark joint between
	_box(c, "wood", Vector3(0, top * 0.5 + 0.03, -zf + 0.006), Vector3(W * 2.0 - 0.05, top - 0.08, 0.008), OAK_D.darkened(0.45), 0.001)
	for i in 7:
		var w := (W * 2.0 - 0.06) / 7.0
		_box(c, "wood", Vector3(-W + 0.03 + w * (i + 0.5), top * 0.5 + 0.03, -zf + 0.0125), Vector3(w - 0.005, top - 0.085, 0.009), OAK_D.lightened(0.06 * (i % 3)), 0.002)
	# the bracket plinth and the moulded top
	_slab(c, "wood", _apron(W + 0.018, 0.1, 0.09, 0.055), Vector3(0, 0, zf + 0.014), 0.022, OAK)
	for s: float in [-1.0, 1.0]:
		_box(c, "wood", Vector3(s * (W + 0.0075), 0.05, 0.002), Vector3(0.021, 0.1, D - 0.006), OAK, 0.003)
	_box(c, "wood", Vector3(0, top - 0.045, 0.006), Vector3(W * 2.0 + 0.012, 0.07, D + 0.034), OAK, 0.004)
	_box(c, "wood", Vector3(0, top - 0.002, 0.009), Vector3(W * 2.0 + 0.045, 0.022, D + 0.042), OAK.lightened(0.05), 0.008)
	_box(c, "wood", Vector3(0, top + 0.019, 0.011), Vector3(W * 2.0 + 0.08, 0.026, D + 0.06), OAK, 0.007)
	if tall:
		_box(c, "wood", Vector3(0, top + 0.046, 0.008), Vector3(W * 2.0 + 0.03, 0.03, D + 0.036), OAK.lightened(0.05), 0.008)
		_slab(c, "wood", [Vector2(-0.4, 0), Vector2(0.4, 0), Vector2(0.36, 0.012), Vector2(0.2, 0.017), Vector2(0.0, 0.039), Vector2(-0.2, 0.017), Vector2(-0.36, 0.012)], Vector3(0, top + 0.06, zf), 0.02, OAK)
	else:
		_box(c, "wood", Vector3(0, top + 0.045, 0.011), Vector3(W * 2.0 + 0.055, 0.03, D + 0.045), OAK.lightened(0.05), 0.008)
	var floors := [0.1, 0.56, 1.0, 1.42] if tall else [0.1, 0.47]
	var ends := [0.56, 1.0, 1.42, 1.79] if tall else [0.47, 0.76]
	for i in floors.size():
		var y: float = floors[i]
		_box(c, "wood", Vector3(0, y + 0.013, 0.006), Vector3(W * 2.0 - 0.055, 0.026, D - 0.014), OAK.lightened(0.03), 0.006)
		var room: float = ends[i] - y - 0.034
		var x0 := -W + 0.051
		var x1 := W - 0.051
		if i == (2 if tall else 1):
			_secret(c, x0, x1, y + 0.026, room, zf - 0.012)
		else:
			_row(c, x0, x1, y + 0.026, room, zf - 0.012, {"deep": 0.23} if i % 2 == 0 else {"deep": 0.23, "stack": 0.62})


# The shelf with the secret: a lever book, then two pairs that part like curtains, the eyes in the dark behind them.
static func _secret(c: Dictionary, x0: float, x1: float, y: float, room: float, zf: float) -> void:
	var mid := 0.06
	var h := room * 0.86
	var d := 0.21
	var cloth := Color(0.17, 0.32, 0.24)
	var look := {"round": 0.3, "at": 0.6, "tall": 0.14, "label": Color(0.86, 0.79, 0.62), "rules": 1}
	var t := 0.062
	for s: float in [-1.0, 1.0]:
		var b := {"Cloth": CP._begin(), "Pages": CP._begin(), "Gilt": CP._begin()}
		for i in 2:
			Books.shelved(b, Transform3D(Basis(), Vector3(s * (t + 0.0025) * (i + 0.5), 0, -d * 0.5)), t, h, d, cloth, look)
		c["acts"].append({"name": "CurtainL" if s < 0.0 else "CurtainR", "at": Transform3D(Basis(), Vector3(mid, y, zf)), "info": {"t": t * 2.0, "h": h, "d": d}, "subs": [_sub("Book", Vector3.ZERO, null, b)]})
	var gone := (t + 0.0025) * 2.0
	_act_book(c, "Lever", Vector3(mid - gone - 0.031, y, zf - 0.112), [0.055, room * 0.95, 0.22, Color(0.62, 0.1, 0.09), {"round": 0.3, "at": 0.6, "tall": 0.14, "rules": 2, "label": Color(0.14, 0.08, 0.08)}])
	var k: RefCounted = PG.Kit.new()
	for s: float in [-1.0, 1.0]:   # the eyes: yellow, a slit in each
		k.blob(k.st("eyes"), Vector3(s * 0.04, 0, 0), Vector3(0.029, 0.021, 0.013), Color(1.0, 0.78, 0.18), 8, 14)
		k.blob(k.st("eyes"), Vector3(s * 0.04, 0, 0.0105), Vector3(0.005, 0.0165, 0.0045), Color(0.03, 0.02, 0.02), 6, 8)
	c["acts"].append({"name": "Eyes", "at": Transform3D(Basis(), Vector3(mid, y + h * 0.58, zf - 0.1)), "info": {"h": 0.0, "t": 0.0, "d": 0.0}, "subs": [_sub("Look", Vector3.ZERO, k)]})
	c["x0"] = x0
	c["x1"] = x1
	_row(c, x0, mid - gone - 0.061, y, room, zf, {"deep": 0.23, "full": true})
	_row(c, mid + gone + 0.002, x1, y, room, zf, {"deep": 0.23})


# ---- modern: black steel and walnut; white cubes

static func _modern_tall(c: Dictionary) -> void:
	var W := 0.5
	var D := 0.34
	var tb := 0.024
	var H := 1.96
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(c, "steel", Vector3(sx * (W - tb * 0.5), H * 0.5, sz * (D * 0.5 - tb * 0.5)), Vector3(tb, H, tb), STEEL, 0.002)
			c["k"].lathe(c["k"].st("steel"), [[0.0, 0.0, STEEL.lightened(0.1)], [0.017, 0.0, null, true], [0.017, 0.008, null, true], [0.0, 0.008]], 14, Vector3(sx * (W - tb * 0.5), 0.0, sz * (D * 0.5 - tb * 0.5)))
		_box(c, "steel", Vector3(sx * (W - tb * 0.5), H - tb * 0.5, 0), Vector3(tb * 0.9, tb * 0.9, D - tb * 1.9), STEEL, 0.002)
	for sz: float in [-1.0, 1.0]:
		_box(c, "steel", Vector3(0, H - tb * 0.5, sz * (D * 0.5 - tb * 0.5)), Vector3(W * 2.0 - tb * 1.9, tb * 0.9, tb * 0.9), STEEL, 0.002)
	# the back brace: two thin crossed rods and a round plate where they meet
	var zb := -D * 0.5 + 0.006
	for s: float in [-1.0, 1.0]:
		c["k"].bar(c["k"].st("steel"), Vector3(-s * (W - 0.03), 0.16, zb + 0.003 + s * 0.003), Vector3(s * (W - 0.03), 1.86, zb + 0.003 + s * 0.003), 0.0045, STEEL, 8)
	c["k"].lathe(c["k"].st("steel"), [[0.0, -0.009, STEEL], [0.026, -0.009, null, true], [0.026, 0.009, null, true], [0.0, 0.009]], 20, Vector3(0, 1.01, zb + 0.004), Callable(), Basis(Vector3.RIGHT, PI * 0.5))
	var floors := [0.13, 0.575, 1.02, 1.465]
	for i in 5:
		var y: float = floors[i] if i < 4 else 1.905
		_box(c, "wood", Vector3(0, y + 0.014, 0), Vector3(W * 2.0 - tb * 2.0 - 0.004, 0.028, D - 0.012), WALNUT.lightened(0.04 * (i % 2)), 0.003)
		for sx: float in [-1.0, 1.0]:   # (the rails it lies on)
			_box(c, "steel", Vector3(sx * (W - tb * 0.5), y - 0.006, 0), Vector3(tb * 0.8, 0.014, D - tb * 1.9), STEEL, 0.002)
	var x0 := -W + tb + 0.004
	var x1 := W - tb - 0.004
	c["x0"] = x0
	c["x1"] = x1
	for i in 4:
		var y: float = floors[i] + 0.028
		var room := 0.445 - 0.034 - 0.028
		c["from"] = 0.25 * i
		c["span"] = 0.5
		if i == 2:
			_topple(c, x0, x1 - 0.004, y, room, D * 0.5 - 0.02)
		elif i == 1:
			_bookend(c, 0.27, y, 1.0)
			_row(c, x0, 0.268, y, room, D * 0.5 - 0.02, {"deep": 0.21, "full": true})
		else:
			_row(c, x0, x1, y, room, D * 0.5 - 0.02, {"deep": 0.21, "stack": 0.1 if i == 0 else 0.72})


# A bent steel bookend: a foot under the last books, an upright against them.
static func _bookend(c: Dictionary, x: float, y: float, s: float) -> void:
	_box(c, "steel", Vector3(x + s * 0.0022, y + 0.075, 0.03), Vector3(0.0035, 0.15, 0.11), Color(0.75, 0.33, 0.16), 0.0008)
	_box(c, "steel", Vector3(x + s * 0.045, y + 0.0018, 0.03), Vector3(0.085, 0.0034, 0.11), Color(0.75, 0.33, 0.16), 0.0008)


# The row that goes over: nine paperbacks standing at the left of their run, each an act of its own.
static func _topple(c: Dictionary, x0: float, x1: float, y: float, room: float, zf: float) -> void:
	var n := 9
	var t := 0.046
	var h := room * 0.8
	var half := x0 + 0.2   # (an ordinary run first)
	_row(c, x0, half, y, room, zf, {"deep": 0.21, "full": true})
	var from := half + 0.004
	# the lean at which n of them, each t thick, just fill the run with the last against its end
	var a := 0.0
	while a < 1.2 and n * t / cos(a) + h * sin(a) < x1 - from:
		a += 0.002
	for i in n:
		var spec := _pick(c, room, 0.2, 0.25 + 0.7 * i / n)
		spec[0] = t - 0.0015
		spec[1] = h
		spec[2] = 0.2
		var rest := from + t * (i + 0.5)
		var right := rest + (t - 0.0015) * 0.5
		var to := x1 - h * sin(a) - (n - 1 - i) * t / cos(a) - 0.001
		_act_book(c, "B%d" % i, Vector3(rest, y, zf - 0.1 - 0.002 * (i % 3)), spec, {"lean": a, "slide": to - right})


static func _modern_low(c: Dictionary) -> void:
	var W := 0.5
	var D := 0.34
	var y0 := 0.15
	var y1 := 0.92
	var t := 0.024
	var L := "lacquer"
	for s: float in [-1.0, 1.0]:
		_box(c, L, Vector3(s * (W - t * 0.5), (y0 + y1) * 0.5, 0), Vector3(t, y1 - y0, D), LACQUER, 0.003)
	for y: float in [y0 + t * 0.5, y1 - t * 0.5]:
		_box(c, L, Vector3(0, y, 0), Vector3(W * 2.0 - t * 2.0 + 0.001, t, D - 0.008), LACQUER, 0.0025)
	var ym := (y0 + y1) * 0.5
	_box(c, L, Vector3(0, ym, 0), Vector3(W * 2.0 - t * 2.0 + 0.001, t, D - 0.02), LACQUER, 0.0025)
	var split := [0.14, -0.14]   # (each row divided off its middle, the other way about)
	for r in 2:
		var lo := y0 + t if r == 0 else ym + t * 0.5
		var hi := ym - t * 0.5 if r == 0 else y1 - t
		_box(c, L, Vector3(split[r], (lo + hi) * 0.5, 0), Vector3(t, hi - lo + 0.001, D - 0.044), LACQUER, 0.0025)
	# coloured backs in two of the cubes, white in the others
	_box(c, L, Vector3(0, ym, -D * 0.5 + 0.0205), Vector3(W * 2.0 - 0.03, y1 - y0 - 0.03, 0.008), Color(0.86, 0.86, 0.84), 0.001)
	_box(c, L, Vector3((split[0] + W) * 0.5, (y0 + t + ym - t * 0.5) * 0.5, -D * 0.5 + 0.027), Vector3(W - split[0] - t * 1.5 - 0.001, ym - y0 - t * 1.5 - 0.001, 0.006), Color(0.93, 0.66, 0.2), 0.001)
	_box(c, L, Vector3((split[1] - W) * 0.5, (ym + t * 0.5 + y1 - t) * 0.5, -D * 0.5 + 0.027), Vector3(W + split[1] - t * 1.5 - 0.001, y1 - ym - t * 1.5 - 0.001, 0.006), Color(0.2, 0.5, 0.52), 0.001)
	# splayed steel legs on a frame
	for sx: float in [-1.0, 1.0]:
		_box(c, "steel", Vector3(sx * (W - 0.1), y0 - 0.006, 0), Vector3(0.02, 0.012, D - 0.06), STEEL, 0.002)
		for sz: float in [-1.0, 1.0]:
			FT._taper(c["k"], c["k"].st("steel"), [Vector3(sx * (W - 0.1), y0 - 0.008, sz * (D * 0.5 - 0.05)), Vector3(sx * (W - 0.055), 0.006, sz * (D * 0.5 - 0.02))], [0.0105, 0.0075], STEEL, 12)
			c["k"].lathe(c["k"].st("steel"), [[0.0, 0.0, STEEL], [0.012, 0.0, null, true], [0.012, 0.007, null, true], [0.0, 0.007]], 12, Vector3(sx * (W - 0.055), 0, sz * (D * 0.5 - 0.02)))
	var zf := D * 0.5 - 0.022
	c["x0"] = -W + t
	c["x1"] = W - t
	c["span"] = 0.6
	_row(c, -W + t, split[0] - t * 0.5, y0 + t, ym - y0 - t * 1.5, zf, {"deep": 0.21, "stack": 0.0})
	_row(c, split[0] + t * 0.5, W - t, y0 + t, ym - y0 - t * 1.5, zf, {"deep": 0.21})
	c["from"] = 0.5
	_row(c, -W + t, split[1] - t * 0.5, ym + t * 0.5, y1 - ym - t * 1.5, zf, {"deep": 0.21})
	# the paperbacks that go over have the wide cube at the top to themselves
	_topple_low(c, split[1] + t * 0.5 + 0.002, W - t - 0.002, ym + t * 0.5, y1 - ym - t * 1.5, zf)


static func _topple_low(c: Dictionary, x0: float, x1: float, y: float, room: float, zf: float) -> void:
	var n := 8
	var t := 0.045
	var h := room * 0.82
	var a := 0.0
	while a < 1.2 and n * t / cos(a) + h * sin(a) < x1 - x0:
		a += 0.002
	for i in n:
		var spec := _pick(c, room, 0.2, 0.35 + 0.6 * i / n)
		spec[0] = t - 0.0015
		spec[1] = h
		spec[2] = 0.2
		var rest := x0 + t * (i + 0.5)
		var to := x1 - h * sin(a) - (n - 1 - i) * t / cos(a) - 0.001
		_act_book(c, "B%d" % i, Vector3(rest, y, zf - 0.1 - 0.002 * (i % 3)), spec, {"lean": a, "slide": to - rest - (t - 0.0015) * 0.5})


# ---- medieval: a chained library

static func _medieval(c: Dictionary) -> void:
	var tall: bool = c["tall"]
	var k = c["k"]
	var W := 0.52
	var D := 0.36
	var H := 1.84 if tall else 0.84
	var st := 0.05
	# the ends: thick planks rising to a point, a foot cut out below
	var top := H + (0.22 if tall else 0.17)
	var side := [Vector2(-D * 0.5, 0), Vector2(-D * 0.5 + 0.09, 0), Vector2(-D * 0.5 + 0.12, 0.045), Vector2(D * 0.5 - 0.12, 0.045), Vector2(D * 0.5 - 0.09, 0), Vector2(D * 0.5, 0), Vector2(D * 0.5, H - 0.02)]
	for i in 7:   # (an ogee up to the point, and down the other side)
		var u := (i + 1) / 7.0
		side.append(Vector2(D * 0.5 * (1.0 - u), lerpf(H - 0.02, top, 0.35 * sin(u * PI * 0.5) + 0.65 * u * u)))
	for i in range(5, -1, -1):
		var u := (i + 1) / 7.0
		side.append(Vector2(-D * 0.5 * (1.0 - u), lerpf(H - 0.02, top, 0.35 * sin(u * PI * 0.5) + 0.65 * u * u)))
	side.append(Vector2(-D * 0.5, H - 0.02))
	var turn := Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0))
	for s: float in [-1.0, 1.0]:
		_slab(c, "wood", side, Vector3(s * (W - st * 0.5), 0, 0), st, DARK_OAK.lightened(0.04), turn)
		# iron straps round the ends, a stud at each corner
		for y: float in ([0.2, 0.95, 1.7] if tall else [0.17, 0.72]):
			_box(c, "iron", Vector3(s * (W - st * 0.5), y, 0), Vector3(st + 0.012, 0.036, D + 0.012), IRON, 0.003)
			for z: float in [-0.12, 0.0, 0.12]:
				k.blob(k.st("iron"), Vector3(s * (W + 0.006), y, z), Vector3(0.008, 0.011, 0.011), IRON.lightened(0.08), 3, 7)
			k.blob(k.st("iron"), Vector3(s * (W - st * 0.5), y, D * 0.5 + 0.006), Vector3(0.011, 0.011, 0.008), IRON.lightened(0.08), 4, 8)
		k.blob(k.st("wood"), Vector3(s * (W - st * 0.5), top + 0.004, 0), Vector3(0.024, 0.016, 0.024), DARK_OAK, 6, 12)
	# the back: four wide planks, up behind the top board
	var hb := H - 0.092
	for i in 4:
		_box(c, "wood", Vector3(0, 0.09 + hb * (i + 0.5) / 4.0, -D * 0.5 + 0.0155), Vector3(W * 2.0 - st * 2.0 + 0.002, hb / 4.0 - 0.005, 0.02), DARK_OAK.darkened(0.12 + 0.07 * (i % 2)), 0.004)
	_box(c, "wood", Vector3(0, H * 0.5 + 0.03, -D * 0.5 + 0.0135), Vector3(W * 2.0 - st * 2.0 + 0.004, H - 0.16, 0.006), DARK_OAK.darkened(0.55), 0.001)   # (behind the joints)
	# the carved front under the top: an arcade of pointed arches
	var n := 5
	var iw := W - st + 0.001
	var ya := H - 0.115
	var arc := [Vector2(-iw, H - 0.02), Vector2(-iw, ya)]
	for i in n:
		var x0 := -iw + iw * 2.0 * i / n + 0.012
		var x1 := -iw + iw * 2.0 * (i + 1) / n - 0.012
		for q in 9:
			var u := q / 8.0
			var p := absf(u - 0.5) * 2.0
			arc.append(Vector2(lerpf(x0, x1, u), ya + 0.066 * sqrt(maxf(1.0 - p * p, 0.0)) * (0.72 + 0.28 * (1.0 - p))))
	arc.append_array([Vector2(iw, ya), Vector2(iw, H - 0.02)])
	_slab(c, "wood", arc, Vector3(0, 0, D * 0.5 - 0.028), 0.022, DARK_OAK.lightened(0.07))
	_box(c, "wood", Vector3(0, H - 0.01, 0), Vector3(W * 2.0 - st * 2.0 + 0.002, 0.034, D - 0.05), DARK_OAK, 0.005)
	var floors := [0.07, 0.53, 0.97, 1.38] if tall else [0.07, 0.42]
	var ends := [0.53, 0.97, 1.38, 1.72] if tall else [0.42, 0.72]
	var zf := D * 0.5 - 0.045
	for i in floors.size():
		var y: float = floors[i]
		_box(c, "wood", Vector3(0, y + 0.018, -0.001), Vector3(W * 2.0 - st * 2.0 + 0.002, 0.036, D - 0.036), DARK_OAK.lightened(0.05), 0.006)
		# the rod its chains run on, along the front of the shelf, in three eyes (the bottom shelf has none: it is on the floor)
		var rod := Vector3(0, y + 0.004, D * 0.5 + 0.004)
		if i > 0:
			k.bar(k.st("iron"), rod - Vector3(iw, 0, 0), rod + Vector3(iw, 0, 0), 0.006, IRON, 10)
		for x: float in ([-iw + 0.06, 0.0, iw - 0.06] if i > 0 else []):
			k.torus(k.st("iron"), Vector3(x, rod.y, rod.z), Vector3.RIGHT, 0.0105, 0.0035, IRON.lightened(0.06), 10, 4)
			k.bar(k.st("iron"), Vector3(x, rod.y, D * 0.5 - 0.026), Vector3(x, rod.y, D * 0.5 - 0.004), 0.004, IRON, 6)
		var room: float = ends[i] - y - 0.042
		var yb := y + 0.036
		var x0 := -W + st + 0.004
		var x1 := W - st - 0.004
		if i == (2 if tall else 1):
			_chained(c, x0, x1, yb, room, zf, rod)
		elif i == 1:
			_scrolls(c, x0, x0 + 0.33, yb, room, zf)
			_row(c, x0 + 0.345, x1, yb, room, zf, {"deep": 0.25})
			_chain_at(c, 0.12, rod)
			_chain_at(c, 0.33, rod)
		else:
			_row(c, x0, x1, yb, room, zf, {"deep": 0.25} if i == 0 else {"deep": 0.25, "stack": 0.55})
			for x: float in ([] if i == 0 else [-0.36, -0.12, 0.31]):
				_chain_at(c, x, rod)


# A chain from the rod at x: a loop hanging in front of the shelf's edge and up to the foot of the book there.
static func _chain_at(c: Dictionary, x: float, rod: Vector3) -> void:
	_links(c["k"].sts, Vector3(x, rod.y, rod.z + 0.005), 0.062, 0.034)


static func _links(sts: Dictionary, at: Vector3, wide: float, up: float) -> void:
	var g: SurfaceTool = DD._st(sts, "iron")
	var n := 8
	for i in n:   # (a curve hanging from the rod, its far end up on the shelf's lip under the books)
		var u := (i + 0.5) / n
		var p := func(v: float) -> Vector3: return at + Vector3(wide * v, up * v * v - 0.075 * sin(v * PI), 0.004 - 0.022 * v * v)
		var dir: Vector3 = ((p.call(u + 0.05) as Vector3) - p.call(u - 0.05)).normalized()
		var side := Vector3.BACK if i % 2 == 0 else dir.cross(Vector3.BACK).normalized()
		DD._ring(g, p.call(u), dir, side, 0.0085, 0.0028, IRON.lightened(0.16), 6, 3, 0.0065)


# The shelf whose book pulls at its chain.
static func _chained(c: Dictionary, x0: float, x1: float, y: float, room: float, zf: float, rod: Vector3) -> void:
	var t := 0.088
	var at := -0.02
	_row(c, x0, at - t * 0.5 - 0.004, y, room, zf, {"deep": 0.25})
	_row(c, at + t * 0.5 + 0.004, x1, y, room, zf, {"deep": 0.25})
	_act_book(c, "Book", Vector3(at, y, zf - 0.128), [t, room * 0.9, 0.25, Color(0.42, 0.1, 0.07), {"round": 0.34, "cords": 4}])
	var sts := {}
	_links(sts, Vector3.ZERO, 0.055, 0.034)
	var k: RefCounted = PG.Kit.new()
	k.sts = sts
	c["acts"].append({"name": "Chain", "at": Transform3D(Basis(), Vector3(at - 0.03, rod.y, rod.z + 0.004)), "info": {"t": 0.0, "h": 0.0, "d": 0.0}, "subs": [_sub("Links", Vector3.ZERO, k)]})
	for x: float in [-0.33, 0.24]:
		_chain_at(c, x, rod)


# Rolls of parchment, stacked, their ends toward you, a ribbon round each.
static func _scrolls(c: Dictionary, x0: float, x1: float, y: float, room: float, zf: float) -> void:
	var rng: RandomNumberGenerator = c["rng"]
	var k = c["k"]
	var r := 0.034
	var turn := Basis(Vector3.RIGHT, PI * 0.5)
	var row := 0
	var n := int((x1 - x0) / (r * 2.0 + 0.001))
	while row < 4 and n - row > 0:
		var yy := y + r + row * r * 1.74
		if yy + r > y + room:
			break
		for i in n - row:
			var p := Vector3(x0 + r + row * (r + 0.0005) + i * (r * 2.0 + 0.001), yy, zf - 0.01 - rng.randf_range(0.0, 0.02))
			var col := PARCH.lightened(rng.randf_range(0.0, 0.16)).darkened(rng.randf_range(0.0, 0.1))
			var ln := 0.24
			# (its end: the outer turn, a dark gap, the inner roll standing out a little)
			k.lathe(k.st("lacquer"), [[0.0, -ln, col], [r * 0.99, -ln, null, true], [r * 0.99, 0.0, null, true], [r * 0.78, 0.0, Color(0.3, 0.22, 0.14), true], [r * 0.62, -0.005, col, true], [r * 0.6, 0.007, null, true],
					[r * 0.36, 0.007, Color(0.2, 0.14, 0.09), true], [0.0, -0.004]], 14, p, Callable(), turn)
			if (i + row) % 2 == 0:
				k.lathe(k.st("lacquer"), [[r * 0.97, -0.045, Color(0.5, 0.08, 0.07)], [r * 1.0, -0.045, null, true], [r * 1.0, -0.033, null, true], [r * 0.97, -0.033]], 14, p, Callable(), turn)
		row += 1


# ---- holy: ivory and gold

static func _holy(c: Dictionary) -> void:
	var tall: bool = c["tall"]
	var k = c["k"]
	var W := 0.5
	var D := 0.33
	var H := 1.8 if tall else 0.8
	var st := 0.026
	var g: SurfaceTool = k.st("gold")
	# a marble step, gilt feet under it
	_box(c, "marble", Vector3(0, 0.06, 0.004), Vector3(W * 2.0 + 0.09, 0.05, D + 0.062), Color(0.97, 0.96, 0.94), 0.01)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.blob(g, Vector3(sx * (W - 0.02), 0.0185, sz * (D * 0.5 - 0.02) + 0.004), Vector3(0.034, 0.0185, 0.034), GOLD, 5, 12)
	for s: float in [-1.0, 1.0]:
		_box(c, "lacquer", Vector3(s * (W - st * 0.5 - 0.012), (H + 0.085) * 0.5, -0.012), Vector3(st, H - 0.085, D - 0.05), IVORY, 0.004)
		# a fluted column at the front corner: base, shaft, a gilt capital
		var p := Vector3(s * (W - 0.018), 0.085, D * 0.5 - 0.022)
		var ch := H - 0.085
		k.lathe(g, [[0.0, 0.0, GOLD], [0.031, 0.0, null, true], [0.031, 0.01], [0.025, 0.016], [0.029, 0.024], [0.023, 0.034, null, true], [0.0, 0.034]], 16, p)
		k.lathe(k.st("lacquer"), [[0.0, 0.03, IVORY], [0.021, 0.03, null, true, 0.09], [0.019, ch - 0.05, null, false, 0.09], [0.0, ch - 0.05, null, true]], 40, p, func(a: float) -> float: return absf(sin(a * 5.0)) - 1.0)
		k.lathe(g, [[0.0, ch - 0.056, GOLD], [0.02, ch - 0.056], [0.0235, ch - 0.05], [0.02, ch - 0.044, null, true], [0.022, ch - 0.03], [0.032, ch - 0.01], [0.033, ch, null, true], [0.0, ch]], 16, p)
	# the back: one ivory panel (what it is like from behind: finish2_b17.gd `shelf_back`)
	_box(c, "lacquer", Vector3(0, (H + 0.085) * 0.5, -D * 0.5 + 0.0245), Vector3(W * 2.0 - 0.05, H - 0.086, 0.012), IVORY_D, 0.0)
	# the entablature: an ivory beam, gilt beads along it, a marble top
	_box(c, "lacquer", Vector3(0, H + 0.024, 0.0), Vector3(W * 2.0 + 0.03, 0.05, D + 0.014), IVORY, 0.006)
	for i in 15:
		k.blob(g, Vector3(-W + 0.02 + (W * 2.0 - 0.04) * i / 14.0, H + 0.024, D * 0.5 + 0.007), Vector3(0.008, 0.008, 0.005), GOLD, 3, 7)
	_box(c, "marble", Vector3(0, H + 0.06, 0.004), Vector3(W * 2.0 + 0.09, 0.028, D + 0.062), Color(0.97, 0.96, 0.94), 0.009)
	k.bar(g, Vector3(-W - 0.02, H + 0.0445, D * 0.5 + 0.009), Vector3(W + 0.02, H + 0.0445, D * 0.5 + 0.009), 0.0055, GOLD, 8)
	if tall:
		# a halo standing on the top between two wings, a star in it
		var hc := Vector3(0, H + 0.225, 0)
		k.torus(g, hc, Vector3.BACK, 0.115, 0.013, GOLD, 33, 7)
		HL._star(k, g, hc, Vector3.RIGHT, Vector3.UP, 0.078, GOLD)
		k.lathe(g, [[0.0, 0.0, GOLD], [0.06, 0.0, null, true], [0.055, 0.012], [0.026, 0.02], [0.018, 0.04], [0.0, 0.045]], 18, Vector3(0, H + 0.073, 0))
		for sx: float in [-1.0, 1.0]:
			HL._wing(k, g, hc + Vector3(sx * 0.115, -0.05, 0), Vector3(sx, 0.18, 0), Vector3.UP, 0.42, GOLD)
	else:
		# a low gilt gallery round the back of the top, a small halo in the middle
		for s: float in [-1.0, 1.0]:
			k.bar(g, Vector3(s * 0.075, H + 0.125, -D * 0.5 + 0.02), Vector3(s * (W + 0.02), H + 0.125, -D * 0.5 + 0.02), 0.006, GOLD, 8)
			for x: float in [0.2, 0.36, 0.52]:
				k.lathe(g, [[0.0, 0.0, GOLD], [0.009, 0.0], [0.005, 0.012], [0.008, 0.026], [0.005, 0.04], [0.007, 0.052], [0.0, 0.056]], 10, Vector3(s * x, H + 0.073, -D * 0.5 + 0.02))
			HL._wing(k, g, Vector3(s * 0.07, H + 0.118, -D * 0.5 + 0.022), Vector3(s, 0.25, 0), Vector3.UP, 0.15, GOLD)
		k.torus(g, Vector3(0, H + 0.125, -D * 0.5 + 0.02), Vector3.BACK, 0.046, 0.0065, GOLD, 32, 7)
	var floors := [0.085, 0.53, 0.96, 1.38] if tall else [0.085, 0.45]
	var ends := [0.53, 0.96, 1.38, H] if tall else [0.45, H]
	for i in floors.size():
		var y: float = floors[i]
		if i > 0:
			_box(c, "lacquer", Vector3(0, y + 0.011, -0.005), Vector3(W * 2.0 - 0.066, 0.022, D - 0.058), IVORY, 0.004)
			k.bar(g, Vector3(-W + 0.05, y + 0.011, D * 0.5 - 0.034), Vector3(W - 0.05, y + 0.011, D * 0.5 - 0.034), 0.0085, GOLD, 10)
		var yb := y + (0.022 if i > 0 else 0.0002)
		var room: float = ends[i] - yb - 0.006
		var x0 := -W + 0.048
		var x1 := W - 0.048
		var zf := D * 0.5 - 0.045
		if i == (2 if tall else 1):
			var t := 0.066
			var at := 0.1
			_row(c, x0, at - t * 0.5 - 0.002, yb, room, zf, {"deep": 0.22, "full": true})
			_row(c, at + t * 0.5 + 0.002, x1, yb, room, zf, {"deep": 0.22})
			_act_opening(c, "Book", Vector3(at, yb, zf - 0.112), t, room * 0.84, 0.22, Color(0.98, 0.97, 0.93), GOLD)
		else:
			_row(c, x0, x1, yb, room, zf, {"deep": 0.22, "stack": 0.66} if i == 1 or not tall else {"deep": 0.22})


# ---- hell: charred, horned

static func _hell(c: Dictionary) -> void:
	var tall: bool = c["tall"]
	var k = c["k"]
	var rng: RandomNumberGenerator = c["rng"]
	var W := 0.5
	var D := 0.34
	var H := 1.8 if tall else 0.78
	var st := 0.036
	# clawed iron feet
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var f := Vector3(sx * (W - 0.035), 0, sz * (D * 0.5 - 0.035))
			k.blob(k.st("iron"), f + Vector3(0, 0.045, 0), Vector3(0.03, 0.034, 0.03), IRON, 6, 10)
			for i in 3:
				var a := (i - 1) * 0.7 + (0.0 if sz > 0.0 else PI)
				var d := Vector3(sin(a), 0, cos(a))
				FT._taper(k, k.st("iron"), [f + Vector3(0, 0.05, 0) + d * 0.012, f + Vector3(0, 0.034, 0) + d * 0.034, f + Vector3(0, 0.001, 0) + d * 0.046], [0.014, 0.011, 0.0], IRON.lightened(0.05), 7)
	# the ends: each three charred boards, their tops broken off jagged
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var z0 := -D * 0.5 + D * i / 3.0 + 0.002
			var z1 := -D * 0.5 + D * (i + 1) / 3.0 - 0.002
			var pts := [Vector2(z0, 0.06), Vector2(z1, 0.06), Vector2(z1, H + rng.randf_range(0.01, 0.04))]
			for q in [0.72, 0.45, 0.2]:
				pts.append(Vector2(lerpf(z0, z1, q + rng.randf_range(-0.08, 0.08)), H + (rng.randf_range(0.055, 0.1) if q != 0.45 else rng.randf_range(0.0, 0.03))))
			pts.append(Vector2(z0, H + rng.randf_range(0.01, 0.04)))
			_slab(c, "wood", pts, Vector3(s * (W - st * 0.5 - 0.002 * i), 0, 0), st, CHAR.lightened(0.03 * i), Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)))
		for y: float in ([0.14, 0.95, 1.7] if tall else [0.14, 0.7]):   # iron straps, a spike on each
			_box(c, "iron", Vector3(s * (W - st * 0.5 - 0.002), y, 0), Vector3(st + 0.012, 0.034, D + 0.01), IRON, 0.003)
			FT._taper(k, k.st("iron"), [Vector3(s * (W + 0.002), y, 0), Vector3(s * (W + 0.012), y, 0), Vector3(s * (W + 0.045), y, 0)], [0.017, 0.013, 0.0], IRON.lightened(0.06), 8)
	# the back: seven narrow boards, uneven at the top
	for i in 7:
		var w := (W * 2.0 - st * 2.0) / 7.0
		var up := rng.randf_range(-0.01, 0.05) if tall else rng.randf_range(-0.01, 0.03)
		_box(c, "wood", Vector3(-W + st + w * (i + 0.5), 0.06 + (H - 0.06 + up) * 0.5, -D * 0.5 + 0.013 + 0.003 * (i % 2)), Vector3(w - 0.005, H - 0.06 + up, 0.018), CHAR_D.lightened(0.05 * (i % 3)), 0.003)
	_box(c, "wood", Vector3(0, H * 0.5 + 0.03, -D * 0.5 + 0.0145), Vector3(W * 2.0 - st * 2.0 + 0.004, H - 0.1, 0.006), CHAR_D.darkened(0.5), 0.001)   # (behind the joints)
	# the top: a thick board, a pair of horns, a skull between them (the low one: skull and horns on its front)
	_box(c, "wood", Vector3(0, H - 0.012, 0.0115), Vector3(W * 2.0 - st * 2.0 + 0.002, 0.04, 0.323), CHAR.lightened(0.04), 0.006)
	var sk := 1.3 if tall else 0.95
	var rest: float = -DS.on_surface(Vector3.DOWN, 0).y * sk
	var sx0 := Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(0, H + 0.007 + rest, 0.03 if tall else 0.0))
	DS.skull(k.sts, sx0, sk, 0)
	for h: float in [-1.0, 1.0]:
		_horn(c, sx0, [Vector3(h * 0.05, 0.06, 0.0), Vector3(h * 0.105, 0.09, 0.0), Vector3(h * 0.135, 0.15, 0.01), Vector3(h * 0.115, 0.215, 0.03)], 0.021 * sk)
		if tall:   # the great pair, out of the corners
			var r := Vector3(h * (W - 0.09), H + 0.0, 0)
			k.lathe(k.st("iron"), [[0.0, 0.0, IRON], [0.056, 0.0, null, true], [0.056, 0.02], [0.046, 0.032, null, true], [0.0, 0.032]], 18, r + Vector3(0, 0.006, 0))
			_horn(c, Transform3D(Basis(), r), [Vector3(0, 0.0, 0), Vector3(h * 0.045, 0.11, 0), Vector3(h * 0.09, 0.21, 0.01), Vector3(h * 0.06, 0.33, 0.03), Vector3(-h * 0.035, 0.42, 0.05)], 0.044, 11, 5)
	var floors := [0.07, 0.53, 0.96, 1.38] if tall else [0.07, 0.43]
	var ends := [0.53, 0.96, 1.38, H - 0.032] if tall else [0.43, H - 0.032]
	for i in floors.size() + 1:
		var y: float = floors[i] if i < floors.size() else H - 0.032
		if i < floors.size():
			_box(c, "wood", Vector3(0, y + 0.014, 0.007), Vector3(W * 2.0 - st * 2.0 + 0.002, 0.028, 0.314), CHAR.lightened(0.06), 0.005)
		if i > 0:   # fangs hanging from the shelf's front edge
			var n := 15
			for q in n:
				var ln := 0.05 if q % 7 == 3 else (0.03 if q % 2 == 0 else 0.021)
				var p := Vector3(-W + 0.075 + (W * 2.0 - 0.15) * q / (n - 1), y + 0.003, D * 0.5 - 0.014)
				FT._taper(k, k.st("fang"), [p, p + Vector3(0, -ln * 0.55, 0.004), p + Vector3(0, -ln, 0.001)], [0.0095, 0.0068, 0.0], FANG, 5)
		if i == floors.size():
			break
		var room: float = ends[i] - y - 0.034
		var yb := y + 0.028
		var x0 := -W + st + 0.004
		var x1 := W - st - 0.004
		var zf := D * 0.5 - 0.04
		if i == (2 if tall else 1):
			var t := 0.078
			var at := -0.12
			_row(c, x0, at - t * 0.5 - 0.002, yb, room, zf, {"deep": 0.23, "full": true})
			_row(c, at + t * 0.5 + 0.002, x1, yb, room, zf, {"deep": 0.23})
			_act_opening(c, "Book", Vector3(at, yb, zf - 0.117), t, room * 0.83, 0.23, Color(0.45, 0.05, 0.05), Color(0.75, 0.3, 0.14), true)
		else:
			_row(c, x0, x1, yb, room, zf, {"deep": 0.23, "stack": 0.15} if i == 1 else {"deep": 0.23})


# A ringed horn through pts (in xf's space), r thick at its root.
static func _horn(c: Dictionary, xf: Transform3D, pts: Array, r: float, sides := 8, per := 4) -> void:
	var path := []
	var radii := []
	var n := (pts.size() - 1) * per
	for i in n + 1:
		var j := mini(i / per, pts.size() - 2)
		var u := float(i - j * per) / per
		var p1: Vector3 = pts[j]
		var p2: Vector3 = pts[j + 1]
		path.append(xf * p1.cubic_interpolate(p2, pts[maxi(j - 1, 0)], pts[mini(j + 2, pts.size() - 1)], u))
		var f := float(i) / n
		radii.append(r * pow(1.0 - f, 0.75) * (1.0 + (0.1 if i % 2 == 1 and f < 0.88 else 0.0)))
	DD._sweep(DD._st(c["k"].sts, "bone"), path, radii, sides, HORN, {"col": func(u: float) -> Color: return HORN.lerp(Color(0.07, 0.05, 0.05), smoothstep(0.35, 1.0, u))})
