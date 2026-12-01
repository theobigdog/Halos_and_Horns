# The kitchen set, rebuilt (Ted, Nov 28: the kitchen and dungeon sets look "lower res, a little too cartoony" next
# to the crate, the hay bale and the furniture; side by side it was their chunky toy shapes and flat orange-red
# wood, not their resolution). The same sizes and footprints as the KayKit Restaurant models they replace
# (refined_models.gd routes "restaurant/..." here while `live` is on), in the furniture's style: stainless steel
# with rolled edges, enamel, turned wood, real joinery, proper tableware, food with some bite to it.
# kitchen_parts.gd has the shapes; this file puts them together, one builder per family.
#
# E actions (prop_anims.gd): these models are cut into loose islands like the KayKit ones (their colours come from
# the vertex colours), so most actions find their parts the way they always did. What each needs of its model:
#   fridge       its doors are meshes named "*door*", each hung on its hinge (the mesh's own origin)
#   oven         its door is a mesh named "oven_door", hung on its bottom edge
#   burners      each burner has a flat dark-red cap (the animator looks for that colour above 0.6 m)
#   hop / disarray / dirty: named parts (Plate*, Item*, Dish*), taken whole by prop_animator._named_parts
#   bite         food is strongly coloured; plates are not
#   scribble     the menu's page is pale and faces +z
# The walls, pillars, floors and doors came last (the end of this file): one mesh each, openings where KayKit's are.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const K = preload("res://scripts/kitchen_food.gd")

# The switch for the whole set. It stayed off until Ted had seen it next to the set it replaces (the graveyard
# rebuild went out unseen and came straight back); he said "Yes, switch it on" on Nov 28. Turn it off and the
# game is back on the KayKit kitchen (tools/contact_sheet.gd --kaykit shows that side by side).
static var live := true

const BUILDERS := {
	"restaurant/plate": "_plate", "restaurant/plate_small": "_plate", "restaurant/plate_dirty": "_plate",
	"restaurant/bowl": "_bowl", "restaurant/bowl_small": "_bowl", "restaurant/bowl_dirty": "_bowl", "restaurant/food_stew": "_bowl",
	"restaurant/cuttingboard": "_small", "restaurant/knife": "_small", "restaurant/menu": "_small", "restaurant/papertowel": "_small",
	"restaurant/ketchup": "_small", "restaurant/mustard": "_small", "restaurant/dishrack": "_small", "restaurant/dishrack_plates": "_small",
	"restaurant/lid_A": "_cookware", "restaurant/lid_B": "_cookware", "restaurant/lid_large": "_cookware",
	"restaurant/pot_A": "_cookware", "restaurant/pot_A_stew": "_cookware", "restaurant/pot_B": "_cookware", "restaurant/pot_B_stew": "_cookware",
	"restaurant/pot_large": "_cookware", "restaurant/pan_A": "_cookware", "restaurant/pan_B": "_cookware", "restaurant/pan_006": "_cookware",
	"restaurant/jar_A_large": "_jar", "restaurant/jar_A_medium": "_jar", "restaurant/jar_A_small": "_jar",
	"restaurant/jar_B_large": "_jar", "restaurant/jar_B_medium": "_jar", "restaurant/jar_B_small": "_jar",
	"restaurant/jar_C_large": "_jar", "restaurant/jar_C_medium": "_jar", "restaurant/jar_C_small": "_jar",
	"restaurant/jar_D_large": "_jar", "restaurant/jar_D_medium": "_jar", "restaurant/jar_D_small": "_jar",
	"restaurant/chair_A": "_chair", "restaurant/chair_B": "_chair", "restaurant/chair_stool": "_stool", "restaurant/kitchentable_A": "_prep_table",
	"restaurant/kitchentable_A_large": "_prep_table", "restaurant/kitchentable_A_large_decorated": "_prep_table",
	"restaurant/kitchentable_B": "_prep_table", "restaurant/kitchentable_B_large": "_prep_table", "restaurant/kitchentable_sink": "_prep_table",
	"restaurant/kitchentable_sink_large": "_prep_table", "restaurant/kitchentable_sink_large_decorated": "_prep_table",
	"restaurant/table_round_A": "_round_table", "restaurant/table_round_A_decorated": "_round_table", "restaurant/table_round_A_small": "_round_table",
	"restaurant/table_round_A_small_decorated": "_round_table", "restaurant/table_round_B": "_round_table", "restaurant/fridge_A": "_fridge",
	"restaurant/fridge_A_decorated": "_fridge", "restaurant/fridge_B": "_fridge", "restaurant/oven": "_oven", "restaurant/stove_multi": "_stove",
	"restaurant/stove_multi_decorated": "_stove", "restaurant/stove_single": "_stove", "restaurant/stove_multi_countertop": "_stove",
	"restaurant/stove_single_countertop": "_stove", "restaurant/extractorhood": "_hood", "restaurant/kitchencabinet": "_wall_cabinet",
	"restaurant/kitchencabinet_corner": "_wall_cabinet", "restaurant/kitchencabinet_corner_half": "_wall_cabinet",
	"restaurant/kitchencabinet_half": "_wall_cabinet", "restaurant/kitchencounter_innercorner": "_counter",
	"restaurant/kitchencounter_innercorner_backsplash": "_counter", "restaurant/kitchencounter_outercorner": "_counter",
	"restaurant/kitchencounter_outercorner_backsplash": "_counter", "restaurant/kitchencounter_sink": "_counter",
	"restaurant/kitchencounter_sink_backsplash": "_counter", "restaurant/kitchencounter_straight_A": "_counter",
	"restaurant/kitchencounter_straight_A_backsplash": "_counter", "restaurant/kitchencounter_straight_A_decorated": "_counter",
	"restaurant/kitchencounter_straight_B": "_counter", "restaurant/kitchencounter_straight_B_backsplash": "_counter",
	"restaurant/kitchencounter_straight_decorated": "_counter", "restaurant/shelf_papertowel": "_wall_fitting",
	"restaurant/shelf_papertowel_decorated": "_wall_fitting", "restaurant/towelrail": "_wall_fitting", "restaurant/crate_lid": "_wall_fitting",
	"restaurant/food_burger": "_food", "restaurant/food_vegetableburger": "_food", "restaurant/food_dinner": "_food",
	"restaurant/food_ingredient_bun": "_food", "restaurant/food_ingredient_bun_bottom": "_food", "restaurant/food_ingredient_bun_top": "_food",
	"restaurant/food_ingredient_burger_cooked": "_food", "restaurant/food_ingredient_burger_trash": "_food",
	"restaurant/food_ingredient_burger_uncooked": "_food", "restaurant/food_ingredient_vegetableburger_cooked": "_food",
	"restaurant/food_ingredient_vegetableburger_uncooked": "_food", "restaurant/food_ingredient_carrot": "_food",
	"restaurant/food_ingredient_carrot_chopped": "_food", "restaurant/food_ingredient_carrot_pieces": "_food",
	"restaurant/food_ingredient_cheese": "_food", "restaurant/food_ingredient_cheese_chopped": "_food",
	"restaurant/food_ingredient_cheese_slice": "_food", "restaurant/food_ingredient_ham": "_food", "restaurant/food_ingredient_ham_cooked": "_food",
	"restaurant/food_ingredient_ham_trash": "_food", "restaurant/food_ingredient_lettuce": "_food",
	"restaurant/food_ingredient_lettuce_chopped": "_food", "restaurant/food_ingredient_lettuce_slice": "_food",
	"restaurant/food_ingredient_onion": "_food", "restaurant/food_ingredient_onion_chopped": "_food", "restaurant/food_ingredient_onion_rings": "_food",
	"restaurant/food_ingredient_potato": "_food", "restaurant/food_ingredient_potato_chopped": "_food",
	"restaurant/food_ingredient_potato_mashed": "_food", "restaurant/food_ingredient_steak": "_food",
	"restaurant/food_ingredient_steak_pieces": "_food", "restaurant/food_ingredient_tomato": "_food",
	"restaurant/food_ingredient_tomato_slice": "_food", "restaurant/food_ingredient_tomato_slices": "_food", "restaurant/crate": "_crate",
	"restaurant/crate_buns": "_crate", "restaurant/crate_carrots": "_crate", "restaurant/crate_cheese": "_crate", "restaurant/crate_ham": "_crate",
	"restaurant/crate_lettuce": "_crate", "restaurant/crate_onions": "_crate", "restaurant/crate_potatoes": "_crate",
	"restaurant/crate_steak": "_crate", "restaurant/crate_tomatoes": "_crate",
	"restaurant/wall": "_wall", "restaurant/wall_decorated": "_wall", "restaurant/wall_half": "_wall", "restaurant/wall_doorway": "_wall", "restaurant/wall_window_open": "_wall", "restaurant/wall_window_closed": "_wall", "restaurant/wall_orderwindow": "_wall", "restaurant/wall_orderwindow_decorated": "_wall",
	"restaurant/pillar_A": "_room_piece", "restaurant/pillar_B": "_room_piece", "restaurant/floor_kitchen": "_room_piece", "restaurant/floor_kitchen_small": "_room_piece", "restaurant/door_A": "_room_piece", "restaurant/door_B": "_room_piece",
}

const DARK := Color(0.3, 0.31, 0.34)   # the dark pots and pans (anodised)


# ---------------------------------------------------------------- the kit

# One SurfaceTool per material ("steel", "wood", ...); "china:Plate0" is a part of its own, a mesh named Plate0.
# k["@Plate0"] = where that part's own origin is (a door's hinge): build it round (0, 0, 0) and it is moved there.
static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


static func _mat(m: String) -> Material:
	match m.get_slice(":", 0):
		"steel": return RM._paint(Color.WHITE, 0.3, 0.8)
		"iron": return RM._paint(Color.WHITE, 0.5, 0.55)
		"copper": return RM._paint(Color.WHITE, 0.28, 0.85)
		"enamel": return RM._paint(Color.WHITE, 0.2, 0.05)
		"paint": return RM._paint(Color.WHITE, 0.45, 0.0)
		"wall": return RM._paint(Color.WHITE, 0.5, 0.0)
		"china": return RM._paint(Color.WHITE, 0.14, 0.0)
		"glass": return RM._paint(Color.WHITE, 0.1, 0.1)
		"wet": return RM._paint(Color.WHITE, 0.22, 0.0)
		"moist": return RM._paint(Color.WHITE, 0.66, 0.0)   # (food out of a sauce: damp, not shiny)
		"wood": return CP._vmat("wood", 0.7)
		"cloth": return CP._vmat("cloth", 0.95)
		"plant": return CP._vmat("plant", 0.6)
		"paper": return CP._vmat("", 0.9)
		"food": return CP._vmat("", 0.72)
	return CP._vmat("", 0.6)


static func _make(root: Node3D, id: String, build: Callable) -> void:
	var made: Array = RM._cached("k_" + id, func() -> Array:
		var k := {}
		build.call(k)
		var out := []
		for m: String in k:
			if m.begins_with("@"):
				continue
			var mesh := CP._end(k[m], true)
			if mesh.get_surface_count() == 0:
				continue
			var part := m.get_slice(":", 1) if ":" in m else ""
			out.append([m, mesh, part, k.get("@" + part, Vector3.ZERO)])
		return out)
	for e in made:
		var mi := RM._put(root, e[1], _mat(e[0]))
		# (every mesh has a name of its own that is the same on every copy: the E actions remember a model's
		# parts by the path to their mesh, prop_anims.gd islands())
		mi.name = e[2] if e[2] != "" else "m_" + str(e[0])
		mi.position = e[3]


# ---------------------------------------------------------------- tableware

static func _plate(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		P.plate(_s(k, "china"), Vector3.ZERO, 0.79 if id.ends_with("_small") else 1.0)
		if id.ends_with("_dirty"):
			P.scraps(_s(k, "wet"), Vector3(0, 0.021, 0), 0.24, 5))


static func _bowl(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		P.bowl(_s(k, "china"), Vector3.ZERO, 0.79 if id.ends_with("_small") else 1.0)
		if id.ends_with("_dirty"):
			P.scraps(_s(k, "wet"), Vector3(0, 0.031, 0), 0.15, 9)
		if id.ends_with("food_stew"):
			P.stew(_s(k, "wet"), Vector3(0, 0.17, 0), 0.315, 3, _s(k, "moist")))


static func _small(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		match id.get_slice("/", 1):
			"cuttingboard": P.cutting_board(_s(k, "wood"), Vector3.ZERO)
			"knife": P.knife(_s(k, "wood"), _s(k, "steel"), Vector3.ZERO)
			"menu": P.menu(_s(k, "paper"), Vector3.ZERO)
			"papertowel": P.paper_towel(_s(k, "paper"), Vector3.ZERO)
			"ketchup": P.squeeze_bottle(_s(k, "enamel"), Vector3.ZERO, Color(0.8, 0.1, 0.06))
			"mustard": P.squeeze_bottle(_s(k, "enamel"), Vector3.ZERO, Color(0.95, 0.75, 0.1))
			"dishrack": P.dish_rack(_s(k, "steel"), Vector3.ZERO)
			"dishrack_plates":
				P.dish_rack(_s(k, "steel"), Vector3.ZERO)
				_racked_plates(k, Vector3.ZERO)
		pass)


# Four plates standing in a dish rack at `at`, each a part of its own (they hop when the rack is rattled).
static func _racked_plates(k: Dictionary, at: Vector3, name := "Plate") -> void:
	for i in 4:
		var z := -0.27 + 0.15 * i
		P.into(_s(k, "china:%s%d" % [name, i]), Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.14), at + Vector3(0.0, 0.42, z)),
				func(t: SurfaceTool): P.plate(t, Vector3.ZERO, 1.0, P.CHINA))


# ---------------------------------------------------------------- pots, pans, lids

static func _cookware(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		match id.get_slice("/", 1):
			"lid_A": P.lid(_s(k, "steel"), Vector3.ZERO, 0.375, 0.15, P.STEEL)
			"lid_B": P.lid(_s(k, "iron"), Vector3.ZERO, 0.375, 0.15, DARK)
			"lid_large": P.lid(_s(k, "copper"), Vector3.ZERO, 0.45, 0.23, P.COPPER, Vector2(1.24, 1.0))
			"pot_A": P.pot(_s(k, "steel"), Vector3.ZERO, 0.375, 0.38, P.STEEL)
			"pot_B": P.pot(_s(k, "iron"), Vector3.ZERO, 0.375, 0.38, DARK)
			"pot_A_stew":
				P.pot(_s(k, "steel"), Vector3.ZERO, 0.375, 0.38, P.STEEL)
				P.stew(_s(k, "wet"), Vector3(0, 0.28, 0), 0.355, 3, _s(k, "moist"))
			"pot_B_stew":
				P.pot(_s(k, "iron"), Vector3.ZERO, 0.375, 0.38, DARK)
				P.stew(_s(k, "wet"), Vector3(0, 0.28, 0), 0.355, 8, _s(k, "moist"))
			"pot_large": P.pot(_s(k, "copper"), Vector3.ZERO, 0.45, 0.56, P.COPPER)
			"pan_A": P.pan(_s(k, "steel"), Vector3.ZERO, 0.375, 0.13, 0.37, P.STEEL_D)
			"pan_B": P.pan(_s(k, "iron"), Vector3.ZERO, 0.375, 0.13, 0.37, P.IRON.lightened(0.08))
			"pan_006": P.pan(_s(k, "steel"), Vector3.ZERO, 0.28, 0.24, 0.4, P.STEEL)
		pass)


static func _jar(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var kind := id.get_slice("_", 1)
		var size := id.get_slice("_", 2)
		var r: float = 0.21 if size == "small" else 0.19
		var h: float = {"large": 0.56, "medium": 0.49, "small": 0.41}[size]
		P.jar(_s(k, "china" if kind in ["A", "C"] else "glass"), Vector3.ZERO, kind, r, h, size == "medium"))


# ---------------------------------------------------------------- chairs and tables

const TOP_WOOD := Color(0.8, 0.53, 0.29)     # the butcher-block tops (the set's orange, as oiled wood)
const WALNUT := Color(0.47, 0.29, 0.19)
const CARCASS := Color(0.82, 0.84, 0.85)     # the painted base cabinets
const CABINET := Color(0.95, 0.95, 0.93)     # the wall cabinets
const KICK := Color(0.22, 0.23, 0.25)


static func _chair(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var seat := 0.46
		var H := 0.91
		var fx := 0.22
		var fz := 0.22
		if id.ends_with("chair_A"):
			# a diner chair: a chrome tube frame, a padded vinyl seat and back
			var s := _s(k, "steel")
			var v := _s(k, "cloth")
			for sx: float in [-1.0, 1.0]:
				P.tube(s, [Vector3(sx * (fx + 0.03), 0.0, fz + 0.03), Vector3(sx * fx, seat - 0.05, fz - 0.02)], 0.014, P.STEEL, 8)
				P.tube(s, [Vector3(sx * (fx + 0.03), 0.0, -fz - 0.05), Vector3(sx * fx, seat - 0.05, -fz + 0.02), Vector3(sx * fx, H - 0.04, -fz - 0.03)], 0.014, P.STEEL, 8)
				P.tube(s, [Vector3(sx * fx, seat - 0.05, fz - 0.02), Vector3(sx * fx, seat - 0.05, -fz + 0.02)], 0.012, P.STEEL, 6)
				P.lathe(s, [[0.0, 0.0, P.IRON], [0.018, 0.0], [0.018, 0.012], [0.0, 0.014]], Vector3(sx * (fx + 0.03), 0.0, fz + 0.03), 8)
				P.lathe(s, [[0.0, 0.0, P.IRON], [0.018, 0.0], [0.018, 0.012], [0.0, 0.014]], Vector3(sx * (fx + 0.03), 0.0, -fz - 0.05), 8)
			P.tube(s, [Vector3(-fx, 0.2, fz + 0.01), Vector3(fx, 0.2, fz + 0.01)], 0.01, P.STEEL, 6)
			P.tube(s, [Vector3(-fx, 0.2, -fz - 0.03), Vector3(fx, 0.2, -fz - 0.03)], 0.01, P.STEEL, 6)
			P.sb(v, Vector3(0, seat, 0.0), Vector3(0.48, 0.08, 0.46), 0.03, P.VINYL, Basis(), 4)
			P.sb(v, Vector3(0, seat - 0.03, 0.0), Vector3(0.49, 0.014, 0.47), 0.006, P.VINYL.darkened(0.25), Basis(), 1)   # the piping
			var lean := Basis(Vector3.RIGHT, -0.1)
			P.sb(v, Vector3(0, H - 0.14, -fz - 0.02), Vector3(0.48, 0.26, 0.06), 0.028, P.VINYL, lean, 4)
		else:
			# a wooden café chair: turned front legs, back posts raked a little, a saddle seat, three curved slats
			var w := _s(k, "wood")
			var col := Color(0.6, 0.35, 0.22)
			var dark := col.darkened(0.18)
			for sx: float in [-1.0, 1.0]:
				P.lathe(w, [[0.0, 0.0, dark], [0.02, 0.0], [0.024, 0.03], [0.02, 0.07], [0.026, seat * 0.55], [0.03, seat * 0.75], [0.026, seat - 0.05], [0.0, seat - 0.05]],
						Vector3(sx * fx, 0.0, fz), 10)
				P.sb(w, Vector3(sx * fx, H * 0.5, -fz - 0.01), Vector3(0.042, H, 0.042), 0.012, dark, Basis(Vector3.RIGHT, -0.05), 2)
				P.tube(w, [Vector3(sx * fx, 0.17, -fz), Vector3(sx * fx, 0.17, fz)], 0.011, dark, 6)
			P.tube(w, [Vector3(-fx, 0.24, fz), Vector3(fx, 0.24, fz)], 0.011, dark, 6)
			P.sb(w, Vector3(0, seat - 0.05, 0.0), Vector3(fx * 2.0 + 0.04, 0.045, fz * 2.0 + 0.02), 0.01, dark, Basis(), 2)
			P.slab(w, P.round_rect(fx * 2.0 + 0.1, fz * 2.0 + 0.1, 0.06), seat - 0.028, seat, col, Vector3.ZERO)
			for i in 3:
				var y := seat + 0.14 + i * 0.125
				P.sb(w, Vector3(0, y, -fz - 0.03 - 0.012 * i), Vector3(fx * 2.0, 0.06 if i < 2 else 0.1, 0.022), 0.008, col, Basis(), 2)
		pass)


static func _stool(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var s := _s(k, "steel")
		var v := _s(k, "cloth")
		# a counter stool's little brother: a padded seat on a chrome column with a trumpet base
		P.lathe(s, [[0.0, 0.0, P.STEEL_D], [0.2, 0.0], [0.21, 0.01, P.STEEL], [0.19, 0.025], [0.08, 0.05], [0.045, 0.09], [0.04, 0.24], [0.1, 0.27], [0.24, 0.28], [0.24, 0.29], [0.0, 0.29]], Vector3.ZERO)
		P.lathe(v, [[0.25, 0.285, P.VINYL.darkened(0.25)], [0.275, 0.29], [0.28, 0.305, P.VINYL], [0.275, 0.35], [0.24, 0.375], [0.12, 0.382], [0.0, 0.384]], Vector3.ZERO)
		P.lathe(v, [[0.0, 0.384, P.VINYL.darkened(0.3)], [0.016, 0.384], [0.014, 0.39], [0.0, 0.391]], Vector3.ZERO, 8))


# A stainless prep table: w x d, 0.75 high, a rolled top, square legs on screw feet, a shelf underneath.
static func _steel_frame(s: SurfaceTool, w: float, d: float, top_y := 0.7) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var at := Vector3(sx * (w * 0.5 - 0.07), 0.0, sz * (d * 0.5 - 0.07))
			P.hbox(s, at + Vector3(0, top_y * 0.5 + 0.02, 0), Vector3(0.055, top_y - 0.04, 0.055), P.STEEL_D)
			P.lathe(s, [[0.0, 0.0, P.IRON], [0.03, 0.0], [0.032, 0.015], [0.015, 0.02], [0.015, 0.04], [0.0, 0.04]], at, 10)
		P.hbox(s, Vector3(sx * (w * 0.5 - 0.07), top_y - 0.05, 0.0), Vector3(0.03, 0.08, d - 0.19), P.STEEL_D.darkened(0.06))
	for sz: float in [-1.0, 1.0]:
		P.hbox(s, Vector3(0.0, top_y - 0.05, sz * (d * 0.5 - 0.07)), Vector3(w - 0.19, 0.08, 0.03), P.STEEL_D.darkened(0.06))
	P.sb(s, Vector3(0.0, 0.2, 0.0), Vector3(w - 0.12, 0.03, d - 0.12), 0.008, P.STEEL.darkened(0.08), Basis(), 2)


static func _prep_table(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var large := "_large" in id
		var w := 2.25 if large else 1.5
		var d := 1.5
		var s := _s(k, "steel")
		_steel_frame(s, w, d)
		var top := Vector3(0.0, 0.725, 0.0)
		if "sink" in id:
			# a sink let into the top (and a ribbed draining board on the big one), a mixer tap behind it
			var bw := 0.8 if large else 0.9
			var bx := 0.55 if large else 0.0
			P.holed_top(s, top, Vector3(w, 0.05, d), Vector2(bx, 0.1), Vector2(bw, 0.62), P.STEEL)
			P.basin(s, top + Vector3(bx, 0.025, 0.1), bw, 0.62, 0.26)
			P.faucet(s, top + Vector3(bx, 0.025, -0.45), 0.6, 0.34)
			if large:
				for i in 9:
					P.sb(s, top + Vector3(-0.95 + 0.11 * i, 0.027, 0.1), Vector3(0.05, 0.008, 0.62), 0.003, P.STEEL.lightened(0.05), Basis(), 1)
			P.hbox(s, top + Vector3(0.0, 0.06, -d * 0.5 + 0.015), Vector3(w, 0.12, 0.03), P.STEEL.darkened(0.04))   # an upstand at the back
			if id.ends_with("_decorated"):
				_dirty_dishes(k, top + Vector3(0.0, 0.025, 0.0), bx)
		else:
			var mint := "kitchentable_B" in id
			if mint:   # an enamelled top in the set's mint green, banded in steel
				P.sb(_s(k, "enamel"), top, Vector3(w - 0.012, 0.052, d - 0.012), 0.012, P.MINT, Basis(), 3)
				P.hbox(s, top - Vector3(0, 0.004, 0), Vector3(w, 0.036, d), P.STEEL)
			else:
				P.sb(s, top, Vector3(w, 0.05, d), 0.014, P.STEEL, Basis(), 3)
			if id.ends_with("_decorated"):
				_prep_things(k, top + Vector3(0.0, 0.025, 0.0))
		pass)


static func _round_table(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var small := "_small" in id
		var r := 0.56 if small else 1.125
		var wooden := "table_round_B" in id
		var w := _s(k, "wood")
		var col := WALNUT if wooden else TOP_WOOD
		# the top: boards with a bullnose edge
		P.lathe(w, [[0.0, 0.69, col.darkened(0.2)], [r - 0.03, 0.69], [r - 0.006, 0.7, col.darkened(0.08)], [r, 0.72], [r - 0.006, 0.745], [r - 0.02, 0.75, col], [0.0, 0.75]], Vector3.ZERO)
		var planks := int(roundf(r * 2.0 / 0.19))
		for i in range(1, planks):
			var x := -r + 2.0 * r * i / planks
			var half := sqrt(maxf(r * r - x * x, 0.0)) - 0.03
			if half > 0.05:
				P.hbox(w, Vector3(x, 0.7503, 0.0), Vector3(0.004, 0.0006, half * 2.0), col.darkened(0.22))
		if wooden:
			# a turned wooden pedestal on four curved feet
			P.lathe(w, [[0.0, 0.1, col.darkened(0.15)], [0.11, 0.1], [0.12, 0.14], [0.07, 0.24], [0.085, 0.42], [0.06, 0.56], [0.1, 0.64], [0.2, 0.69], [0.0, 0.69]], Vector3.ZERO, 20)
			for i in 4:
				var a := TAU * i / 4.0 + PI * 0.25
				var out := Vector3(cos(a), 0.0, sin(a))
				CP._tube(w, [out * 0.08 + Vector3.UP * 0.18, out * r * 0.3 + Vector3.UP * 0.13, out * r * 0.55 + Vector3.UP * 0.03], [0.045, 0.04, 0.03], col.darkened(0.15), 8)
				P.lathe(w, [[0.0, 0.0, col.darkened(0.3)], [0.035, 0.0], [0.035, 0.02], [0.0, 0.03]], out * r * 0.55, 10)
		else:
			# a café table: a steel column on a heavy round foot
			var s := _s(k, "steel")
			var foot := r * 0.5
			P.lathe(s, [[0.0, 0.0, P.STEEL_D], [foot, 0.0], [foot + 0.01, 0.012, P.STEEL], [foot - 0.01, 0.03], [0.12, 0.06], [0.06, 0.1], [0.05, 0.6], [0.09, 0.66], [0.3 * minf(r, 0.8), 0.69], [0.0, 0.69]], Vector3.ZERO)
		if id.ends_with("_decorated"):
			_table_things(k, Vector3(0.0, 0.75, 0.0), small)
		pass)


# ---------------------------------------------------------------- the fridge

static func _fridge(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var W := 1.5
		var H := 1.86
		var D := 1.38                       # the cabinet; the doors and handles stand in front of it
		var front := D * 0.5
		var e := _s(k, "enamel")
		var s := _s(k, "steel")
		# the cabinet (seen from behind and the sides), its lit inside with shelves, feet
		P.sb(e, Vector3(0.0, H * 0.5 + 0.03, 0.0), Vector3(W, H - 0.04, D), 0.09, P.MINT, Basis(), 5)
		P.hbox(_s(k, "china"), Vector3(0.0, H * 0.5 + 0.03, front - 0.004), Vector3(W - 0.14, H - 0.2, 0.012), Color(0.9, 0.92, 0.93))
		for y: float in [0.45, 0.8, 1.15, 1.5]:
			P.hbox(s, Vector3(0.0, y, front + 0.004), Vector3(W - 0.18, 0.016, 0.006), P.STEEL)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				P.lathe(s, [[0.0, 0.0, P.IRON], [0.04, 0.0], [0.045, 0.02], [0.03, 0.05], [0.0, 0.05]], Vector3(sx * (W * 0.5 - 0.14), 0.0, sz * (D * 0.5 - 0.14)), 10)
		# the doors: each hangs on its right-hand edge (its mesh's own origin is the hinge)
		var two := not id.ends_with("fridge_B")
		var doors := [["door_low", 0.1, 1.2 if two else 1.82]]
		if two:
			doors.append(["door_top", 1.24, 1.82])
		for dr: Array in doors:
			var name: String = dr[0]
			var y0: float = dr[1]
			var y1: float = dr[2]
			var hinge := Vector3(W * 0.5 - 0.03, 0.0, front + 0.006)
			k["@" + name] = hinge
			k["@" + name + "_trim"] = hinge
			var de := _s(k, "enamel:" + name)
			var ds := _s(k, "steel:" + name + "_trim")
			var dw := W - 0.06
			var mid := Vector3(-dw * 0.5, (y0 + y1) * 0.5, 0.065)
			P.sb(de, mid, Vector3(dw, y1 - y0, 0.13), 0.055, P.MINT, Basis(), 5)
			P.hbox(de, mid - Vector3(0, 0, 0.066), Vector3(dw - 0.1, y1 - y0 - 0.1, 0.004), Color(0.88, 0.9, 0.91))   # its inner lining
			# a long chrome pull handle near the opening edge, and a maker's badge
			var hx := -dw + 0.14
			var hy0 := lerpf(y0, y1, 0.28 if y1 - y0 > 0.9 else 0.2)
			var hy1 := lerpf(y0, y1, 0.72 if y1 - y0 > 0.9 else 0.8)
			P.bar_handle(ds, Vector3(hx, hy0, 0.125), Vector3(hx, hy1, 0.125), Vector3.BACK, 0.07, 0.018)
			for hy: float in [hy0, hy1]:
				P.lathe(ds, [[0.0, 0.0, P.STEEL_D], [0.03, 0.0], [0.03, 0.006], [0.0, 0.008]], Vector3(hx, hy, 0.129), 10)   # (covered by the handle's foot)
			if name == "door_low":
				P.sb(ds, Vector3(-dw * 0.5, y1 - 0.16, 0.131), Vector3(0.22, 0.045, 0.008), 0.004, P.STEEL, Basis(), 1)
				if id.ends_with("_decorated"):
					# notes and magnets on the door, and a couple of jars on top
					var notes := [[-0.5, 0.85, 0.2, 0.26, Color(0.98, 0.93, 0.6)], [-0.95, 0.62, 0.24, 0.18, P.PAPER], [-0.62, 0.45, 0.16, 0.2, Color(0.75, 0.88, 0.98)]]
					for nt: Array in notes:
						var tilt := Basis(Vector3.BACK, 0.08 * (float(nt[2]) * 10.0 - 2.0))
						P.hbox(de, Vector3(nt[0], nt[1], 0.1312), Vector3(nt[2], nt[3], 0.002), nt[4], tilt)
						P.lathe(de, [[0.0, 0.0, Color(0.85, 0.2, 0.15)], [0.022, 0.0], [0.022, 0.008], [0.0, 0.01]], Vector3(float(nt[0]), float(nt[1]) + float(nt[3]) * 0.38, 0.137), 10)
		pass)


# ---------------------------------------------------------------- the oven and the stoves

# A cooker's front: an oven door with a window and a bar handle, built round its bottom hinge (0, 0, 0).
static func _oven_door(st: SurfaceTool, w: float, h: float, col: Color) -> void:
	P.sb(st, Vector3(0.0, h * 0.5, 0.035), Vector3(w, h, 0.07), 0.018, col, Basis(), 3)
	P.sb(st, Vector3(0.0, h * 0.46, 0.0715), Vector3(w * 0.72, h * 0.5, 0.004), 0.001, Color(0.07, 0.08, 0.09), Basis(), 1)     # the glass
	P.hbox(st, Vector3(0.0, h * 0.46, 0.0745), Vector3(w * 0.66, h * 0.44, 0.001), Color(0.13, 0.15, 0.17))
	P.bar_handle(st, Vector3(-w * 0.4, h * 0.86, 0.068), Vector3(w * 0.4, h * 0.86, 0.068), Vector3.BACK, 0.07, 0.017)


static func _oven(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var W := 1.5
		var H := 1.5
		var D := 1.52
		var front := D * 0.5
		var e := _s(k, "enamel")
		var s := _s(k, "steel")
		P.sb(e, Vector3(0.0, H * 0.5 + 0.03, 0.0), Vector3(W, H - 0.06, D), 0.04, P.RED, Basis(), 4)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				P.lathe(s, [[0.0, 0.0, P.IRON], [0.045, 0.0], [0.05, 0.03], [0.0, 0.06]], Vector3(sx * (W * 0.5 - 0.14), 0.0, sz * (D * 0.5 - 0.14)), 10)
		# the steel fascia, the dark mouth of the oven behind its door, the controls down the right
		P.hbox(s, Vector3(0.0, H * 0.5 + 0.03, front + 0.006), Vector3(W - 0.1, H - 0.2, 0.012), P.STEEL)
		P.hbox(s, Vector3(-0.17, 0.75, front + 0.0125), Vector3(0.96, 0.96, 0.002), Color(0.09, 0.09, 0.1))
		for y: float in [0.55, 0.85]:
			P.hbox(s, Vector3(-0.17, y, front + 0.014), Vector3(0.9, 0.012, 0.002), P.STEEL_D)   # the racks, seen through the door
		P.hbox(s, Vector3(0.5, 1.2, front + 0.0125), Vector3(0.3, 0.14, 0.002), Color(0.05, 0.07, 0.06))   # a display
		P.hbox(s, Vector3(0.5, 1.2, front + 0.014), Vector3(0.18, 0.05, 0.001), Color(0.3, 0.85, 0.5))
		for i in 3:
			P.knob(s, Vector3(0.5, 0.95 - 0.24 * i, front + 0.012), Vector3.BACK, 0.055, P.STEEL_D, true)
		for i in 8:   # the vents along the top
			P.hbox(s, Vector3(-0.52 + 0.15 * i, H - 0.12, front + 0.0125), Vector3(0.1, 0.018, 0.002), Color(0.1, 0.1, 0.11))
		k["@oven_door"] = Vector3(-0.17, 0.25, front + 0.014)
		_oven_door(_s(k, "enamel:oven_door"), 1.0, 1.0, P.RED.darkened(0.05)))


# A range's body and hob: w x d, the hob at `top`. Returns nothing; the burners are put on by the caller.
static func _range(k: Dictionary, burners: Array) -> void:
	var W := 1.5
	var D := 1.5
	var front := D * 0.5
	var e := _s(k, "enamel")
	var s := _s(k, "steel")
	P.sb(e, Vector3(0.0, 0.45, 0.0), Vector3(W, 0.78, D), 0.03, P.RED, Basis(), 3)
	P.hbox(_s(k, "iron"), Vector3(0.0, 0.035, -0.02), Vector3(W - 0.08, 0.07, D - 0.12), KICK)
	P.sb(s, Vector3(0.0, 0.865, 0.0), Vector3(W, 0.05, D), 0.012, P.STEEL, Basis(), 2)                    # the hob
	P.hbox(s, Vector3(0.0, 0.905, -front + 0.03), Vector3(W, 0.07, 0.05), P.STEEL.darkened(0.05))        # its upstand
	P.hbox(s, Vector3(0.0, 0.76, front + 0.006), Vector3(W - 0.06, 0.13, 0.012), P.STEEL)                # the control strip
	for i in maxi(burners.size(), 1) + 1:
		P.knob(s, Vector3(lerpf(-0.55, 0.55, float(i) / maxf(burners.size(), 1)), 0.76, front + 0.012), Vector3.BACK, 0.045, Color(0.13, 0.13, 0.14), true)
	var door := _s(k, "enamel")
	P.into(door, Transform3D(Basis(), Vector3(0.0, 0.1, front)), func(t: SurfaceTool): _oven_door(t, W - 0.16, 0.58, P.RED.darkened(0.06)))
	for b: Array in burners:
		P.burner(_s(k, "enamel:cap%d" % burners.find(b)), _s(k, "iron"), Vector3(b[0], 0.89, b[1]), b[2])


const FOUR_RINGS := [[-0.38, -0.36, 0.2], [0.38, -0.36, 0.25], [-0.38, 0.34, 0.25], [0.38, 0.34, 0.2]]


static func _stove(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var name := id.get_slice("/", 1)
		if name.ends_with("_countertop"):
			# just the hob, to drop into a worktop: a steel plate with its knobs along the front edge
			var s := _s(k, "steel")
			P.sb(s, Vector3(0.0, 0.03, 0.0), Vector3(1.31, 0.06, 1.31), 0.014, P.STEEL, Basis(), 2)
			var rings: Array = [[0.0, -0.08, 0.4]] if "single" in name else [[-0.32, -0.34, 0.18], [0.32, -0.34, 0.22], [-0.32, 0.2, 0.22], [0.32, 0.2, 0.18]]
			for b: Array in rings:
				P.burner(_s(k, "enamel"), _s(k, "iron"), Vector3(b[0], 0.06, b[1]), b[2])
			for i in rings.size() + 1:
				P.knob(s, Vector3(lerpf(-0.4, 0.4, float(i) / rings.size()), 0.06, 0.55), Vector3.UP, 0.04, Color(0.13, 0.13, 0.14), true)
			return
		_range(k, [[0.0, 0.0, 0.42]] if "single" in name else FOUR_RINGS)
		if name.ends_with("_decorated"):
			# supper on the go: a pot of stew at the back, a pan of diced steak at the front
			P.pot(_s(k, "steel:PotOn"), Vector3(-0.38, 0.93, -0.36), 0.3, 0.3, P.STEEL)
			P.stew(_s(k, "wet"), Vector3(-0.38, 0.93 + 0.22, -0.36), 0.28, 4, _s(k, "moist"))
			P.into(_s(k, "iron"), Transform3D(Basis(Vector3.UP, -0.7), Vector3(0.38, 0.93, 0.34)), func(t: SurfaceTool): P.pan(t, Vector3.ZERO, 0.3, 0.1, 0.36, P.IRON.lightened(0.08)))
			K.steak_cubes(_s(k, "food"), Vector3(0.38, 0.95, 0.34), 0.2, 7)
		pass)


static func _hood(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var s := _s(k, "steel")
		# a canopy, a tapering chimney breast and the duct up to the ceiling; grease filters underneath
		P.sb(s, Vector3(0.0, 0.11, 0.0), Vector3(1.5, 0.22, 1.2), 0.012, P.STEEL, Basis(), 2)
		var lo := [Vector3(-0.75, 0.22, -0.6), Vector3(0.75, 0.22, -0.6), Vector3(0.75, 0.22, 0.6), Vector3(-0.75, 0.22, 0.6)]
		var hi := [Vector3(-0.3, 0.9, -0.6), Vector3(0.3, 0.9, -0.6), Vector3(0.3, 0.9, -0.05), Vector3(-0.3, 0.9, -0.05)]
		for i in 4:
			var out: Vector3 = (lo[i] + lo[(i + 1) % 4]) * 0.5
			out.y = 0.4
			P.grp(s)
			CP._quad(s, lo[i], lo[(i + 1) % 4], hi[(i + 1) % 4], hi[i], P.STEEL.darkened(0.03 * i + 0.02), out)
		P.grp0(s)
		P.hbox(s, Vector3(0.0, 1.2, -0.325), Vector3(0.6, 0.6, 0.55), P.STEEL.darkened(0.04))
		P.hbox(s, Vector3(0.0, 0.905, -0.325), Vector3(0.64, 0.03, 0.59), P.STEEL_D)
		for i in 3:
			P.hbox(_s(k, "iron"), Vector3(-0.47 + 0.47 * i, 0.004, 0.0), Vector3(0.42, 0.01, 0.95), Color(0.33, 0.35, 0.37))
			for j in 9:
				P.hbox(_s(k, "iron"), Vector3(-0.47 + 0.47 * i, -0.002, -0.4 + 0.1 * j), Vector3(0.4, 0.004, 0.03), Color(0.2, 0.21, 0.23))
		for sx: float in [-0.12, 0.12]:
			P.knob(s, Vector3(sx + 0.5, 0.11, 0.6), Vector3.BACK, 0.03, Color(0.13, 0.13, 0.14), true)
		P.hbox(s, Vector3(-0.3, 0.11, 0.601), Vector3(0.5, 0.05, 0.002), Color(0.95, 0.93, 0.8)))   # the lamp strip


# ---------------------------------------------------------------- cabinets and counters

# A cupboard carcass standing on `at` (its back to -z) with doors or drawers on its +z face. fronts: "doors",
# "drawers" or "" (a plain panel).
static func _carcass(k: Dictionary, at: Vector3, w: float, h: float, d: float, col: Color, fronts: String, turn := Basis(), knobs := Color(0.86, 0.5, 0.2)) -> void:
	var xf := Transform3D(turn, at)
	P.into(_s(k, "paint"), xf, func(t: SurfaceTool):
		P.hbox(t, Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d), col)
		var gap := 0.012
		match fronts:
			"doors":
				for sx: float in [-1.0, 1.0]:
					P.shaker(t, Vector3(sx * w * 0.25, h * 0.5, d * 0.5), w * 0.5 - gap * 1.5, h - gap * 2.0, col.lightened(0.02))
			"drawers":
				P.shaker(t, Vector3(0.0, h * 0.78, d * 0.5), w - gap * 2.0, h * 0.4 - gap, col.lightened(0.02))
				P.shaker(t, Vector3(0.0, h * 0.3, d * 0.5), w - gap * 2.0, h * 0.56 - gap, col.lightened(0.02))
			"":
				P.shaker(t, Vector3(0.0, h * 0.5, d * 0.5), w - gap * 2.0, h - gap * 2.0, col.lightened(0.02))
		pass)
	P.into(_s(k, "steel"), xf, func(t: SurfaceTool):
		match fronts:
			"doors":
				for sx: float in [-1.0, 1.0]:
					P.knob(t, Vector3(sx * 0.07, h * 0.5, d * 0.5 + 0.022), Vector3.BACK, 0.028, knobs)
			"drawers":
				for y: float in [h * 0.78, h * 0.3]:
					P.bar_handle(t, Vector3(-w * 0.16, y, d * 0.5 + 0.02), Vector3(w * 0.16, y, d * 0.5 + 0.02), Vector3.BACK, 0.04, 0.011, knobs)
		pass)


static func _wall_cabinet(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var h := 0.75 if id.ends_with("_half") else 1.5
		if "corner" in id:
			# two cupboards meeting in the corner: one along the back wall, one down the left
			_carcass(k, Vector3(0.0, 0.0, -0.39), 1.5, h, 0.72, CABINET, "doors")
			_carcass(k, Vector3(-0.39, 0.0, 0.36), 0.78, h, 0.72, CABINET, "", Basis(Vector3.UP, PI * 0.5))
		else:
			_carcass(k, Vector3.ZERO, 1.5, h, 0.74, CABINET, "doors")
		pass)


# A worktop: butcher block, the boards running along x, a rounded nosing on the +z edge. `c` its middle.
static func _worktop(w: SurfaceTool, c: Vector3, s: Vector3, hole := Vector2.ZERO, hole_c := Vector2.ZERO) -> void:
	if hole == Vector2.ZERO:
		P.sb(w, c, s, 0.014, TOP_WOOD, Basis(), 2)
	else:
		P.holed_top(w, c, s, hole_c, hole, TOP_WOOD)
	var n := int(roundf(s.z / 0.17))
	for i in range(1, n):
		var z := -s.z * 0.5 + s.z * i / n
		if hole != Vector2.ZERO and absf(z - hole_c.y) < hole.y * 0.5 + 0.01:
			continue
		P.hbox(w, c + Vector3(0.0, s.y * 0.5 + 0.0003, z), Vector3(s.x - 0.03, 0.0006, 0.004), TOP_WOOD.darkened(0.2))


static func _counter(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var name := id.get_slice("/", 1).trim_prefix("kitchencounter_")
		var w := _s(k, "wood")
		var splash := "backsplash" in name or "decorated" in name
		var top := Vector3(0.0, 0.725, 0.0)
		if "corner" in name:
			# a corner unit: plain panels on its two room-facing sides (+z and +x), the worktop over all of it
			P.hbox(_s(k, "iron"), Vector3(-0.04, 0.045, -0.04), Vector3(1.38, 0.09, 1.38), KICK)
			_carcass(k, Vector3(0.0, 0.09, -0.035), 1.5, 0.61, 1.39, CARCASS, "")
			_carcass(k, Vector3(-0.035, 0.09, 0.0), 1.5, 0.61, 1.39, CARCASS, "", Basis(Vector3.UP, PI * 0.5))
			if "outer" in name:
				P.slab(w, _corner_outline(1.5), 0.7, 0.75, TOP_WOOD, Vector3.ZERO, TOP_WOOD.darkened(0.1))
			else:
				_worktop(w, top, Vector3(1.5, 0.05, 1.5))
			if splash:
				P.hbox(_s(k, "china"), Vector3(0.0, 0.825, -0.725), Vector3(1.5, 0.15, 0.05), Color(0.93, 0.93, 0.9))
				if "inner" in name:
					P.hbox(_s(k, "china"), Vector3(-0.725, 0.825, 0.025), Vector3(0.05, 0.15, 1.45), Color(0.91, 0.91, 0.88))
			return
		var sink := "sink" in name
		P.hbox(_s(k, "iron"), Vector3(0.0, 0.045, -0.06), Vector3(1.46, 0.09, 1.3), KICK)
		_carcass(k, Vector3(0.0, 0.09, -0.02), 1.5, 0.61, 1.42, CARCASS, "drawers" if "straight_A" in name or name == "straight_decorated" else "doors")
		if sink:
			_worktop(w, top, Vector3(1.5, 0.05, 1.53), Vector2(0.95, 0.66), Vector2(0.0, 0.1))
			P.basin(_s(k, "steel"), top + Vector3(0.0, 0.025, 0.1), 0.95, 0.66, 0.28)
			P.faucet(_s(k, "steel"), top + Vector3(0.0, 0.025, -0.5), 0.58, 0.36)
		else:
			_worktop(w, top, Vector3(1.5, 0.05, 1.53))
		if splash:
			# a tiled upstand along the wall
			P.hbox(_s(k, "china"), Vector3(0.0, 0.825, -0.74), Vector3(1.5, 0.15, 0.05), Color(0.93, 0.93, 0.9))
			for i in range(1, 10):
				P.hbox(_s(k, "china"), Vector3(-0.75 + 0.15 * i, 0.825, -0.7145), Vector3(0.006, 0.15, 0.001), Color(0.7, 0.71, 0.7))
		match name:
			"straight_A_decorated":
				# washing-up: the rack full of plates, the paper towels, a tea towel over the drawer handle
				P.dish_rack(_s(k, "steel"), Vector3(0.22, 0.75, 0.05), 0.8, 0.8, 0.42, 5)
				for i in 4:
					P.into(_s(k, "china"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.14), Vector3(0.22, 0.75 + 0.4, -0.21 + 0.14 * i)), func(t: SurfaceTool): P.plate(t, Vector3.ZERO, 0.92, P.CHINA))
				P.paper_towel(_s(k, "paper"), Vector3(-0.5, 0.75, -0.4))
				P.hung_towel(_s(k, "cloth"), Vector3(0.0, 0.59, 0.75), 0.36, 0.34, Color(0.9, 0.9, 0.86))
			"straight_decorated":
				# prep: a board with the knife on it, two jars at the back
				P.cutting_board(w, Vector3(0.1, 0.75, 0.18), 0.95, 0.62)
				var lay := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, PI * 0.5), Vector3(-0.2, 0.83, 0.2))
				P.into(w, lay, func(t: SurfaceTool): P.knife(t, P.begin(), Vector3.ZERO, 0.7))
				P.into(_s(k, "steel"), lay, func(t: SurfaceTool): P.knife(P.begin(), t, Vector3.ZERO, 0.7))
				P.jar(_s(k, "china"), Vector3(-0.45, 0.75, -0.45), "A", 0.19, 0.56)
				P.jar(_s(k, "china"), Vector3(-0.02, 0.75, -0.48), "A", 0.19, 0.49, true)
				P.paper_towel(_s(k, "paper"), Vector3(0.48, 0.75, -0.45))
		pass)


# The outline of an outer corner's worktop: square at the back, a big round on the front corner.
static func _corner_outline(s: float) -> Array:
	var h := s * 0.5
	var r := 0.45
	var out := [Vector2(-h, -h), Vector2(h, -h)]
	for i in 9:
		var a := PI * 0.5 * i / 8.0
		out.append(Vector2(h - r + cos(a) * r, h - r + sin(a) * r))
	out.append(Vector2(-h, h))
	return out


static func _wall_fitting(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var name := id.get_slice("/", 1)
		if name == "towelrail":
			var s := _s(k, "steel")
			for sx: float in [-1.0, 1.0]:
				P.into(s, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sx * 0.55, 0.4, -0.17)), func(t: SurfaceTool):
					P.lathe(t, [[0.0, 0.0, P.STEEL_D], [0.045, 0.0], [0.045, 0.012], [0.022, 0.03], [0.018, 0.3], [0.0, 0.3]], Vector3.ZERO, 12))
			P.tube(s, [Vector3(-0.6, 0.4, 0.12), Vector3(0.6, 0.4, 0.12)], 0.014, P.STEEL, 8)
			P.hung_towel(_s(k, "cloth"), Vector3(0.18, 0.4, 0.12), 0.34, 0.38, Color(0.92, 0.92, 0.9))
			return
		if name == "crate_lid":
			var w := _s(k, "wood")
			P.boards(w, Vector3(0.0, 0.11, 0.0), 1.5, 0.035, 1.5, 6, K.CRATE)
			for z: float in [-0.5, 0.5]:
				P.sb(w, Vector3(0.0, 0.05, z), Vector3(1.4, 0.07, 0.11), 0.01, K.CRATE.darkened(0.15), Basis(), 1)
			return
		# the shelf: a board on two brackets, a roll of paper towel slung underneath
		var w := _s(k, "wood")
		P.sb(w, Vector3(0.0, 0.775, 0.0), Vector3(1.5, 0.05, 0.42), 0.012, WALNUT.lightened(0.08), Basis(), 2)
		_brackets(k)
		P.tube(_s(k, "steel"), [Vector3(-0.6, 0.52, 0.05), Vector3(0.6, 0.52, 0.05)], 0.014, P.STEEL, 8)
		P.into(_s(k, "paper"), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.34, 0.52, 0.05)), func(t: SurfaceTool):
			P.lathe(t, [[0.03, 0.0, P.PAPER.darkened(0.1)], [0.14, 0.0, P.PAPER], [0.14, 0.68], [0.03, 0.68, P.PAPER.darkened(0.1)], [0.03, 0.0]], Vector3.ZERO))
		P.hbox(_s(k, "paper"), Vector3(0.0, 0.33, 0.185), Vector3(0.66, 0.2, 0.004), P.PAPER.darkened(0.03))
		if name.ends_with("_decorated"):
			P.jar(_s(k, "glass"), Vector3(-0.52, 0.8, 0.0), "B", 0.19, 0.49, true)
			P.jar(_s(k, "china"), Vector3(-0.08, 0.8, 0.0), "C", 0.19, 0.41)
			P.jar(_s(k, "china"), Vector3(0.45, 0.8, 0.0), "A", 0.19, 0.49)
		pass)


static func _brackets(k: Dictionary) -> void:
	var w := _s(k, "wood")
	for sx: float in [-0.66, 0.66]:
		P.sb(w, Vector3(sx, 0.6, -0.18), Vector3(0.05, 0.3, 0.05), 0.01, WALNUT, Basis(), 1)
		P.sb(w, Vector3(sx, 0.725, 0.0), Vector3(0.05, 0.05, 0.38), 0.01, WALNUT, Basis(), 1)
		P.sb(w, Vector3(sx, 0.62, -0.03), Vector3(0.04, 0.04, 0.36), 0.01, WALNUT.darkened(0.1), Basis(Vector3.RIGHT, -0.75), 1)


# ---------------------------------------------------------------- food

static func _food(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var f := _s(k, "food")
		var name := id.get_slice("/", 1).trim_prefix("food_").trim_prefix("ingredient_")
		match name:
			"burger", "vegetableburger":
				P.plate(_s(k, "china"), Vector3.ZERO)
				K.burger(f, Vector3(0, 0.02, 0), name == "vegetableburger", 1.12)
			"dinner":
				# a roast dinner: a small joint, carrots, peas and a leaf of lettuce
				P.plate(_s(k, "china"), Vector3.ZERO, 1.08)
				var joint := Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3.ONE * 0.62), Vector3(-0.02, 0.022, -0.06))
				P.into(f, joint, func(t: SurfaceTool): K.ham(t, P.begin(), Vector3.ZERO, "cooked"))
				P.into(_s(k, "paper"), joint, func(t: SurfaceTool): K.ham(P.begin(), t, Vector3.ZERO, "cooked"))
				K.lettuce_leaf(_s(k, "plant"), Vector3(0.12, 0.022, 0.14), 0.15, 0.6)
				for i in 4:
					K.carrot_coin(f, Vector3(-0.14 + 0.075 * i, 0.022 + 0.012 * (i % 2), 0.19 - 0.02 * i), 0.055, 0.03)
				for i in 9:
					P.blob(f, Vector3(0.16 + 0.04 * (i % 3) - 0.02 * (i / 3), 0.03, 0.08 + 0.04 * (i / 3)), Vector3.ONE * 0.022, Color(0.3, 0.66, 0.2), 0.0, 0.0, Color(-1, 0, 0), 4)
			"bun":
				K.bun_bottom(f, Vector3.ZERO, 0.26, 0.14)
				K.bun_top(f, Vector3(0, 0.15, 0), 0.265, 0.23)
			"bun_bottom": K.bun_bottom(f, Vector3.ZERO)
			"bun_top": K.bun_top(f, Vector3.ZERO)
			"burger_cooked": K.patty(f, Vector3.ZERO, 0.265, 0.15, "cooked")
			"burger_trash": K.patty(f, Vector3.ZERO, 0.265, 0.15, "trash")
			"burger_uncooked": K.patty(f, Vector3.ZERO, 0.265, 0.15, "raw")
			"vegetableburger_cooked": K.patty(f, Vector3.ZERO, 0.272, 0.16, "veg", true)
			"vegetableburger_uncooked": K.patty(f, Vector3.ZERO, 0.272, 0.16, "veg", false)
			"carrot": K.carrot(f, Vector3.ZERO, 0.72, 0.12)
			"carrot_chopped":
				# lying down, its end cut into two coins
				P.into(f, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.2, 0.13, 0.0)), func(t: SurfaceTool): K.carrot(t, Vector3(0, -0.02, 0), 0.52, 0.13))
				for i in 2:
					P.into(f, Transform3D(Basis(Vector3.BACK, PI * 0.5 - 0.5 * i), Vector3(0.33 + 0.1 * i, 0.13 - 0.07 * i, 0.03 * i)), func(t: SurfaceTool): K.carrot_coin(t, Vector3.ZERO, 0.125, 0.06))
			"carrot_pieces":
				for i in 3:
					K.carrot_coin(f, Vector3(-0.07 + 0.07 * i, 0.055 * i, -0.12 + 0.12 * i), 0.13, 0.06)
			"cheese": K.cheese_wedge(f, Vector3.ZERO)
			"cheese_chopped":
				K.cheese_wedge(f, Vector3(-0.12, 0, 0), 0.5, 0.5, 0.36)
				P.hbox(f, Vector3(0.27, 0.11, 0.1), Vector3(0.22, 0.22, 0.24), K.CHEESE, Basis(Vector3.UP, 0.3))
				P.hbox(f, Vector3(0.25, 0.09, -0.16), Vector3(0.18, 0.18, 0.18), K.CHEESE.lightened(0.05), Basis(Vector3.UP, -0.4))
			"cheese_slice": K.cheese_slice(f, Vector3.ZERO, 0.62)
			"ham", "ham_cooked", "ham_trash":
				var kind: String = {"ham": "raw", "ham_cooked": "cooked", "ham_trash": "trash"}[name]
				K.ham(f, _s(k, "paper"), Vector3.ZERO, kind)
			"lettuce": K.lettuce(_s(k, "plant"), Vector3.ZERO, 0.34, 0.6)
			"lettuce_chopped":
				K.lettuce(_s(k, "plant"), Vector3(-0.28, 0, 0), 0.34, 0.58)
				K.lettuce_leaf(_s(k, "plant"), Vector3(0.36, 0.0, 0.1), 0.28, 0.4)
				K.lettuce_leaf(_s(k, "plant"), Vector3(0.44, 0.02, -0.16), 0.2, 2.0)
			"lettuce_slice": K.lettuce_leaf(_s(k, "plant"), Vector3.ZERO, 0.28, 1.0)
			"onion": K.onion(f, Vector3.ZERO, 0.27, 0.64)
			"onion_chopped":
				K.onion(f, Vector3(-0.2, 0, 0), 0.25, 0.56)
				P.into(f, Transform3D(Basis(Vector3.BACK, 1.1), Vector3(0.22, 0.15, 0.0)), func(t: SurfaceTool): K.onion_ring(t, Vector3.ZERO, 0.17, 0.04))
				K.onion_ring(f, Vector3(0.3, 0.0, 0.1), 0.15, 0.04)
			"onion_rings":
				K.onion_ring(f, Vector3(-0.1, 0.0, -0.08), 0.19, 0.045)
				K.onion_ring(f, Vector3(0.1, 0.045, 0.1), 0.17, 0.035)
			"potato": K.potato(f, Vector3.ZERO, Vector3(0.22, 0.29, 0.25))
			"potato_chopped":
				K.potato(f, Vector3(-0.17, 0, 0), Vector3(0.21, 0.22, 0.24), 2.0)
				P.sb(f, Vector3(0.22, 0.1, 0.05), Vector3(0.2, 0.2, 0.22), 0.03, K.POTATO.lightened(0.18), Basis(Vector3.UP, 0.4), 2)
				P.sb(f, Vector3(0.25, 0.07, -0.16), Vector3(0.15, 0.14, 0.15), 0.025, K.POTATO.lightened(0.2), Basis(Vector3.UP, -0.3), 2)
			"potato_mashed":
				P.blob(f, Vector3.ZERO, Vector3(0.22, 0.075, 0.235), Color(0.96, 0.9, 0.62), 0.08, 0.5, Color(0.99, 0.95, 0.72), 6)
				P.sb(_s(k, "wet"), Vector3(0.02, 0.15, 0.0), Vector3(0.09, 0.03, 0.08), 0.008, Color(0.99, 0.85, 0.3), Basis(Vector3.UP, 0.4), 1)
			"steak": K.steak(f, Vector3.ZERO)
			"steak_pieces": K.steak_cubes(f, Vector3.ZERO, 0.26, 10)
			"tomato": K.tomato(_s(k, "wet"), Vector3.ZERO)
			"tomato_slice": K.tomato_slice(_s(k, "wet"), Vector3.ZERO, 0.245, 0.06)
			"tomato_slices":
				for i in 3:
					K.tomato_slice(_s(k, "wet"), Vector3(-0.04 + 0.04 * i, 0.06 * i, 0.03 * (i % 2)), 0.24, 0.058)
		pass)


# A crate, empty or full: what is in it is piled over a false floor, only the top layer real.
static func _crate(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		K.crate(_s(k, "wood"), Vector3.ZERO)
		var what := id.get_slice("/", 1).trim_prefix("crate").trim_prefix("_")
		if what == "":
			return
		var f := _s(k, "plant" if what == "lettuce" else ("wet" if what == "tomatoes" else "food"))
		var bone := _s(k, "paper")
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(what)
		var spots := []   # a 3 x 3 layer, jostled, and two or three more on top
		for i in 9:
			spots.append(Vector3(-0.42 + 0.42 * (i % 3) + rng.randf_range(-0.04, 0.04), 0.13, -0.42 + 0.42 * (i / 3) + rng.randf_range(-0.04, 0.04)))
		for i in 3:
			spots.append(Vector3(-0.3 + 0.3 * i + rng.randf_range(-0.05, 0.05), 0.32, rng.randf_range(-0.2, 0.2)))
		var per: int = {"buns": 12, "carrots": 12, "cheese": 9, "ham": 5, "lettuce": 7, "onions": 12, "potatoes": 12, "steak": 6, "tomatoes": 12}[what]
		P.hbox(_s(k, "wood"), Vector3(0.0, 0.12, 0.0), Vector3(1.38, 0.02, 1.38), Color(0.2, 0.15, 0.1))
		for i in mini(per, spots.size()):
			var at: Vector3 = spots[i]
			var turn := Basis(Vector3.UP, rng.randf() * TAU)
			match what:
				"buns":
					P.into(f, Transform3D(turn * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25)), at), func(t: SurfaceTool):
						K.bun_bottom(t, Vector3.ZERO, 0.2, 0.1)
						K.bun_top(t, Vector3(0, 0.105, 0), 0.205, 0.17))
				"carrots":
					# (laid in rows across the crate, head to tail, two deep)
					var yaw := Basis(Vector3.UP, rng.randf_range(-0.12, 0.12) + PI * float(i % 2))
					var row := Vector3(rng.randf_range(-0.08, 0.08), 0.22 + 0.17 * float(i >= 6), -0.5 + 0.2 * (i % 6))
					P.into(f, Transform3D(yaw * Basis(Vector3.BACK, PI * 0.5), row + yaw * Vector3(0.36, 0.0, 0.0)), func(t: SurfaceTool):
						K.carrot(t, Vector3.ZERO, 0.6, 0.09))
				"cheese":
					P.into(f, Transform3D(turn, at), func(t: SurfaceTool): K.cheese_wedge(t, Vector3.ZERO, 0.5, 0.36, 0.24))
				"ham":
					var lay := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3) + PI * float(i % 2)).scaled(Vector3.ONE * 0.72), Vector3(-0.12 + 0.24 * float(i % 2), 0.13 + 0.16 * float(i >= 3), -0.42 + 0.42 * (i % 3) + 0.2 * float(i >= 3)))
					P.into(f, lay, func(t: SurfaceTool): K.ham(t, P.begin(), Vector3.ZERO, "raw"))
					P.into(bone, lay, func(t: SurfaceTool): K.ham(P.begin(), t, Vector3.ZERO, "raw"))
				"lettuce":
					P.into(f, Transform3D(turn, Vector3(-0.4 + 0.4 * (i % 3), 0.13 + 0.2 * float(i >= 6), -0.25 + 0.5 * float((i / 3) % 2))), func(t: SurfaceTool): K.lettuce(t, Vector3.ZERO, 0.21, 0.4))
				"onions":
					P.into(f, Transform3D(turn * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5)), at), func(t: SurfaceTool): K.onion(t, Vector3.ZERO, 0.17, 0.36))
				"potatoes":
					P.into(f, Transform3D(turn * Basis(Vector3.RIGHT, PI * 0.5 + rng.randf_range(-0.3, 0.3)), at + Vector3.UP * 0.14), func(t: SurfaceTool):
						K.potato(t, Vector3(0, -0.19, 0), Vector3(0.15, 0.2, 0.17), float(i)))
				"steak":
					P.into(f, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)) * Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)), Vector3(-0.3 + 0.6 * float(i % 2), 0.14 + 0.11 * (i / 2), -0.25 + 0.5 * float((i / 2) % 2) + 0.12 * (i % 2))),
							func(t: SurfaceTool): K.steak(t, Vector3.ZERO, 0.66, 0.56, 0.1))
				"tomatoes":
					P.into(f, Transform3D(turn * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), at), func(t: SurfaceTool): K.tomato(t, Vector3.ZERO, 0.19, 0.32))
		pass)


# ---------------------------------------------------------------- things laid out on tables

# A café table laid: sauces and the menu on the small one; on the big one two burgers, a finished plate, the sauces.
static func _table_things(k: Dictionary, at: Vector3, small: bool) -> void:
	var e := _s(k, "enamel")
	if small:
		P.squeeze_bottle(e, at + Vector3(-0.2, 0, -0.05), Color(0.8, 0.1, 0.06))
		P.squeeze_bottle(e, at + Vector3(-0.02, 0, -0.2), Color(0.95, 0.75, 0.1))
		P.into(_s(k, "paper"), Transform3D(Basis(Vector3.UP, -0.5), at + Vector3(0.16, 0, 0.12)), func(t: SurfaceTool): P.menu(t, Vector3.ZERO))
		return
	var c := _s(k, "china")
	for i in 2:
		var p := at + Vector3(-0.5 + 1.0 * i, 0.0, 0.42 - 0.84 * i)
		P.plate(c, p)
		K.burger(_s(k, "food"), p + Vector3(0, 0.02, 0), i == 1, 1.05)
	P.plate(c, at + Vector3(0.52, 0.0, 0.5))
	P.scraps(_s(k, "wet"), at + Vector3(0.52, 0.021, 0.5), 0.24, 6)
	P.plate(c, at + Vector3(-0.55, 0.0, -0.45), 0.79)
	P.squeeze_bottle(e, at + Vector3(-0.1, 0, 0.0), Color(0.8, 0.1, 0.06))
	P.squeeze_bottle(e, at + Vector3(0.14, 0, -0.1), Color(0.95, 0.75, 0.1))


# A prep table in use (each thing a part of its own: E knocks them about).
static func _prep_things(k: Dictionary, at: Vector3) -> void:
	P.cutting_board(_s(k, "wood:Item0"), at + Vector3(-0.35, 0, 0.15), 0.95, 0.62)
	K.tomato(_s(k, "wet:Item1"), at + Vector3(-0.55, 0.07, 0.2), 0.2, 0.34)
	P.into(_s(k, "food:Item2"), Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, PI * 0.5), at + Vector3(0.05, 0.17, 0.2)), func(t: SurfaceTool): K.carrot(t, Vector3.ZERO, 0.6, 0.1))
	P.jar(_s(k, "glass:Item3"), at + Vector3(0.45, 0, -0.42), "D", 0.19, 0.56)
	P.jar(_s(k, "china:Item4"), at + Vector3(0.85, 0, -0.3), "A", 0.19, 0.49, true)
	K.lettuce(_s(k, "plant:Item5"), at + Vector3(0.68, 0, 0.3), 0.3, 0.45)
	K.onion(_s(k, "food:Item6"), at + Vector3(-0.8, 0, -0.38), 0.2, 0.46)


# The washing-up waiting by a sink at x = sink_x (each dish a part of its own: E turns them filthy).
static func _dirty_dishes(k: Dictionary, at: Vector3, sink_x: float) -> void:
	for i in 3:
		P.plate(_s(k, "china:Dish%d" % i), at + Vector3(-0.62 + 0.012 * i, 0.012 + 0.03 * i, 0.12 - 0.01 * i), 1.0, P.CHINA)
	P.bowl(_s(k, "china:Dish3"), at + Vector3(-0.12, 0.012, -0.38), 0.7, P.CHINA)
	P.bowl(_s(k, "china:Dish4"), at + Vector3(-0.12, 0.06, -0.38), 0.7, P.CHINA)
	# (Ted, Nov 29: the clean stack had scraps on it; and the dishes in the sink went through its sides and
	# through each other. The table's plates are 71 cm across and the basin 62: what is in the sink is a side
	# plate, leaning on the basin's left wall, and a small bowl on its floor beside it. The basin's floor is
	# 0.26 below `at`, 0.66 x 0.51, centred on (sink_x, 0.1).)
	P.into(_s(k, "china:Dish5"), Transform3D(Basis(Vector3.BACK, -0.5), at + Vector3(sink_x - 0.14, -0.148, 0.1)), func(t: SurfaceTool): P.plate(t, Vector3(0, -0.03, 0), 0.62, P.CHINA))
	P.bowl(_s(k, "china:Dish6"), at + Vector3(sink_x + 0.2, -0.258, 0.1), 0.5, P.CHINA)   # (a bowl is 0.71 k across at its rim)


# ---------------------------------------------------------------- walls, floors, pillars, doors

# (Ted, Nov 28: "start the kitchen walls after this too, since they need to be done too!") The room itself:
# glazed tiles to dado height in the set's teal, a rail, cream plaster above, a skirting at the floor. Openings
# are where the KayKit walls have them, to the centimetre (a doorway 1.2 x 2.1 clear, a window 1.2 x 1.2 with
# its sill at 0.9, the serving hatch 1.9 wide), so doors and maps built round them still fit. These are building
# blocks, laid by the dozen: each is one mesh in one material, about as many triangles as the piece it replaces.
const WALL_T := 0.375
const DADO := 1.2
const TILE := Color(0.2, 0.68, 0.6)
const GROUT := Color(0.82, 0.9, 0.87)
const SKIRT := Color(0.1, 0.36, 0.33)
const PLASTER := Color(0.95, 0.9, 0.79)
const FRAME := Color(0.78, 0.8, 0.82)


# A stretch of wall from x0 to x1 and y0 to y1 (the wall stands on z = 0, WALL_T thick): tiles and their grout
# below the dado, plaster above, skirting if it reaches the floor, the rail if it crosses the dado.
static func _wall_panel(st: SurfaceTool, x0: float, x1: float, y0: float, y1: float) -> void:
	var cx := (x0 + x1) * 0.5
	var w := x1 - x0
	if y0 < DADO:
		var top := minf(y1, DADO)
		P.hbox(st, Vector3(cx, (y0 + top) * 0.5, 0.0), Vector3(w, top - y0, WALL_T), TILE)
		for sz: float in [-1.0, 1.0]:
			var z := sz * (WALL_T * 0.5 + 0.002)
			var gx := ceilf((x0 + 0.01) / 0.375) * 0.375
			while gx < x1 - 0.01:
				CP._quad(st, Vector3(gx - 0.006, maxf(y0, 0.12), z), Vector3(gx + 0.006, maxf(y0, 0.12), z), Vector3(gx + 0.006, top, z), Vector3(gx - 0.006, top, z), GROUT, Vector3(0, 0, sz))
				gx += 0.375
			for gy: float in [0.48, 0.84]:
				if gy > y0 + 0.02 and gy < top - 0.02:
					CP._quad(st, Vector3(x0, gy - 0.006, z), Vector3(x1, gy - 0.006, z), Vector3(x1, gy + 0.006, z), Vector3(x0, gy + 0.006, z), GROUT, Vector3(0, 0, sz))
		if y0 < 0.01:
			P.hbox(st, Vector3(cx, 0.06, 0.0), Vector3(w, 0.12, WALL_T + 0.03), SKIRT)
		if y1 > DADO:
			P.hbox(st, Vector3(cx, DADO + 0.02, 0.0), Vector3(w, 0.05, WALL_T + 0.03), SKIRT.lightened(0.08))
	if y1 > DADO:
		var bot := maxf(y0, DADO + 0.045)
		P.hbox(st, Vector3(cx, (bot + y1) * 0.5, 0.0), Vector3(w, y1 - bot, WALL_T), PLASTER)


# A wall `width` wide with a hole in it from hx0 to hx1 and hy0 to hy1, lined with a steel frame `f` thick
# (the clear opening is that much smaller all round; no sill piece if the hole starts at the floor).
static func _wall_with_hole(st: SurfaceTool, width: float, hx0: float, hx1: float, hy0: float, hy1: float, f := 0.15) -> void:
	var h := width * 0.5
	_wall_panel(st, -h, hx0, 0.0, 3.0)
	_wall_panel(st, hx1, h, 0.0, 3.0)
	_wall_panel(st, hx0, hx1, hy1, 3.0)
	if hy0 > 0.01:
		_wall_panel(st, hx0, hx1, 0.0, hy0)
	var depth := 0.24
	for x: float in [hx0 + f * 0.5, hx1 - f * 0.5]:
		P.hbox(st, Vector3(x, (hy0 + hy1) * 0.5, 0.0), Vector3(f, hy1 - hy0, depth), FRAME)
	P.hbox(st, Vector3((hx0 + hx1) * 0.5, hy1 - f * 0.5, 0.0), Vector3(hx1 - hx0 - f * 2.0, f, depth), FRAME.darkened(0.04))
	if hy0 > 0.01:
		P.hbox(st, Vector3((hx0 + hx1) * 0.5, hy0 + f * 0.5, 0.0), Vector3(hx1 - hx0 - f * 2.0, f, depth), FRAME.darkened(0.04))


# Another piece of the set, built whole and stood somewhere in this one (the fitted-out wall).
static func _sub(root: Node3D, id: String, xf: Transform3D) -> void:
	var n := Node3D.new()
	n.name = "sub_" + id.get_slice("/", 1)
	root.add_child(n)
	var me: GDScript = load("res://scripts/refined_kitchen.gd")
	me.call(BUILDERS[id], n, id)
	n.transform = xf


static func _wall(root: Node3D, id: String) -> void:
	var name := id.get_slice("/", 1)
	var back := -0.9 if name == "wall_decorated" else 0.0
	_make(root, id, func(k: Dictionary) -> void:
		var st := P.begin()
		match name:
			"wall", "wall_decorated": _wall_panel(st, -1.5, 1.5, 0.0, 3.0)
			"wall_half": _wall_panel(st, -0.75, 0.75, 0.0, 3.0)
			"wall_doorway": _wall_with_hole(st, 3.0, -0.75, 0.75, 0.0, 2.25)
			"wall_window_open", "wall_window_closed":
				_wall_with_hole(st, 3.0, -0.75, 0.75, 0.75, 2.25)
				if name.ends_with("_closed"):   # two panes and a glazing bar
					P.hbox(_s(k, "glass"), Vector3(0.0, 1.5, 0.0), Vector3(1.2, 1.2, 0.03), Color(0.55, 0.76, 0.9))
					P.hbox(st, Vector3(0.0, 1.5, 0.0), Vector3(0.05, 1.2, 0.06), FRAME)
					P.hbox(st, Vector3(0.0, 1.5, 0.0), Vector3(1.2, 0.05, 0.06), FRAME.darkened(0.04))
			"wall_orderwindow", "wall_orderwindow_decorated":
				# the serving hatch: a wide opening with a wooden ledge through it
				_wall_with_hole(st, 3.0, -1.1, 1.1, 0.75, 2.25)
				P.sb(_s(k, "wood"), Vector3(0.0, 0.93, 0.0), Vector3(2.16, 0.06, 0.68), 0.014, TOP_WOOD, Basis(), 1)
				if name.ends_with("_decorated"):
					P.squeeze_bottle(_s(k, "enamel"), Vector3(-0.7, 0.96, 0.2), Color(0.8, 0.1, 0.06))
					P.squeeze_bottle(_s(k, "enamel"), Vector3(-0.52, 0.96, 0.24), Color(0.95, 0.75, 0.1))
					P.into(_s(k, "paper"), Transform3D(Basis(Vector3.UP, -0.3), Vector3(0.62, 0.96, 0.2)), func(t: SurfaceTool): P.menu(t, Vector3.ZERO))
					# a counter bell
					P.lathe(_s(k, "steel"), [[0.0, 0.0, P.STEEL_D], [0.1, 0.0], [0.1, 0.012, P.STEEL], [0.09, 0.02], [0.085, 0.06], [0.05, 0.1], [0.012, 0.115], [0.012, 0.135], [0.0, 0.14]], Vector3(0.1, 0.96, 0.22))
		# (the whole wall is one bucket: put it where the piece wants it)
		P.into(_s(k, "wall"), Transform3D(Basis(), Vector3(0, 0, back)), func(t: SurfaceTool): _take(t, st)))
	if name == "wall_decorated":
		# a fitted corner of kitchen in front of it: the range under its hood, a worktop with cupboards over it
		_sub(root, "restaurant/stove_multi", Transform3D(Basis(), Vector3(-0.75, 0.0, back + WALL_T * 0.5 + 0.76)))
		_sub(root, "restaurant/extractorhood", Transform3D(Basis(), Vector3(-0.75, 1.5, back + WALL_T * 0.5 + 0.6)))
		_sub(root, "restaurant/kitchencounter_straight_decorated", Transform3D(Basis(), Vector3(0.75, 0.0, back + WALL_T * 0.5 + 0.77)))
		_sub(root, "restaurant/kitchencabinet_half", Transform3D(Basis(), Vector3(0.75, 2.05, back + WALL_T * 0.5 + 0.37)))


# Everything in `src` into `dst` as it is (a whole tool poured into a bucket).
static func _take(dst: SurfaceTool, src: SurfaceTool) -> void:
	var arr := src.commit_to_arrays()
	if arr[Mesh.ARRAY_VERTEX] == null:
		return
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var groups = arr[Mesh.ARRAY_TEX_UV2]
	for i in verts.size():
		var g := int(groups[i].x) if groups != null else 0
		dst.set_smooth_group(g)
		dst.set_uv2(Vector2(g, 0))
		dst.set_color(cols[i])
		dst.add_vertex(verts[i])
	P.grp0(dst)


static func _room_piece(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var name := id.get_slice("/", 1)
		var st := _s(k, "wall")
		match name:
			"pillar_A", "pillar_B":
				var w := 0.44 if name == "pillar_A" else 0.75
				P.hbox(st, Vector3(0, 0.6, 0), Vector3(w, DADO, w), TILE)
				P.hbox(st, Vector3(0, 0.06, 0), Vector3(w + 0.03, 0.12, w + 0.03), SKIRT)
				P.hbox(st, Vector3(0, DADO + 0.02, 0), Vector3(w + 0.03, 0.05, w + 0.03), SKIRT.lightened(0.08))
				P.hbox(st, Vector3(0, (DADO + 0.045 + 3.0) * 0.5, 0), Vector3(w, 3.0 - DADO - 0.045, w), PLASTER)
				P.hbox(st, Vector3(0, 3.035, 0), Vector3(w + 0.03, 0.07, w + 0.03), PLASTER.darkened(0.06))
				for f in 4:   # grout lines on each face
					var b := Basis(Vector3.UP, PI * 0.5 * f)
					var n: Vector3 = b * Vector3.BACK
					for gy: float in [0.48, 0.84]:
						CP._quad(st, b * Vector3(-w * 0.5, gy - 0.006, w * 0.5 + 0.002), b * Vector3(w * 0.5, gy - 0.006, w * 0.5 + 0.002), b * Vector3(w * 0.5, gy + 0.006, w * 0.5 + 0.002),
								b * Vector3(-w * 0.5, gy + 0.006, w * 0.5 + 0.002), GROUT, n)
					if name == "pillar_B":
						CP._quad(st, b * Vector3(-0.006, 0.12, w * 0.5 + 0.002), b * Vector3(0.006, 0.12, w * 0.5 + 0.002), b * Vector3(0.006, DADO, w * 0.5 + 0.002), b * Vector3(-0.006, DADO, w * 0.5 + 0.002), GROUT, n)
			"floor_kitchen", "floor_kitchen_small":
				# black and white quarry tiles, four to the metre and a half, in a bed of grout
				var s := 3.0 if name == "floor_kitchen" else 1.5
				var top := 0.375
				P.hbox(st, Vector3(0, top * 0.5 - 0.002, 0), Vector3(s, top - 0.004, s), Color(0.5, 0.5, 0.48))
				var n := int(roundf(s / 0.75))
				for i in n:
					for j in n:
						var c := Vector3(-s * 0.5 + 0.75 * (i + 0.5), top, -s * 0.5 + 0.75 * (j + 0.5))
						var col := Color(0.93, 0.93, 0.9) if (i + j) % 2 == 0 else Color(0.13, 0.13, 0.14)
						CP._quad(st, c + Vector3(-0.369, 0, -0.369), c + Vector3(0.369, 0, -0.369), c + Vector3(0.369, 0, 0.369), c + Vector3(-0.369, 0, 0.369), col, Vector3.UP)
			"door_A", "door_B":
				# a kitchen's swing door: a porthole of wired glass, a steel kick plate and a push bar each side
				var col := TILE.darkened(0.1) if name == "door_A" else Color(0.62, 0.36, 0.24)
				P.hbox(st, Vector3(0, 1.05, 0), Vector3(1.2, 2.1, 0.1), col)
				for sz: float in [-1.0, 1.0]:
					P.hbox(st, Vector3(0, 0.2, sz * 0.052), Vector3(1.16, 0.36, 0.006), FRAME)
					P.hbox(st, Vector3(0, 1.55, sz * 0.052), Vector3(0.52, 0.62, 0.008), FRAME.darkened(0.05))
					P.hbox(_s(k, "glass"), Vector3(0, 1.55, sz * 0.056), Vector3(0.44, 0.54, 0.004), Color(0.55, 0.76, 0.9))
					P.bar_handle(_s(k, "steel"), Vector3(-0.5, 1.02, sz * 0.05), Vector3(0.5, 1.02, sz * 0.05), Vector3(0, 0, sz), 0.2, 0.022)
					P.hbox(st, Vector3(0, 1.02, sz * 0.054), Vector3(1.12, 0.12, 0.008), FRAME.darkened(0.08))
		pass)
