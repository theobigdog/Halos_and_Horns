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
const Grain = preload("res://scripts/board_grain.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const K = preload("res://scripts/kitchen_food.gd")
const FK = preload("res://scripts/fine_kit.gd")
const FF = preload("res://scripts/fine_food.gd")
const FW = preload("res://scripts/fine_ware.gd")
const KW = preload("res://scripts/finish_kitchen_ware.gd")   # (Dec 23: the finish review, batch 1)

# The switch for the whole set. It stayed off until Ted had seen it next to the set it replaces (the graveyard
# rebuild went out unseen and came straight back); he said "Yes, switch it on" on Nov 28. Turn it off and the
# game is back on the KayKit kitchen (tools/contact_sheet.gd --kaykit shows that side by side).
static var live := true

const BUILDERS := {
	"restaurant/plate": "_ware", "restaurant/plate_small": "_ware", "restaurant/plate_dirty": "_ware",
	"restaurant/bowl": "_ware", "restaurant/bowl_small": "_ware", "restaurant/bowl_dirty": "_ware", "restaurant/food_stew": "_ware",
	"restaurant/cuttingboard": "_small", "restaurant/knife": "_ware", "restaurant/menu": "_small", "restaurant/papertowel": "_small",
	"restaurant/ketchup": "_small", "restaurant/mustard": "_small", "restaurant/dishrack": "_small", "restaurant/dishrack_plates": "_small",
	"restaurant/lid_A": "_ware", "restaurant/lid_B": "_ware", "restaurant/lid_large": "_ware",
	"restaurant/pot_A": "_ware", "restaurant/pot_A_stew": "_ware", "restaurant/pot_B": "_ware", "restaurant/pot_B_stew": "_ware",
	"restaurant/pot_large": "_ware", "restaurant/pan_A": "_ware", "restaurant/pan_B": "_ware", "restaurant/pan_006": "_ware",
	"restaurant/jar_A_large": "_jar", "restaurant/jar_A_medium": "_jar", "restaurant/jar_A_small": "_jar",
	"restaurant/jar_B_large": "_jar", "restaurant/jar_B_medium": "_jar", "restaurant/jar_B_small": "_jar",
	"restaurant/jar_C_large": "_jar", "restaurant/jar_C_medium": "_jar", "restaurant/jar_C_small": "_jar",
	"restaurant/jar_D_large": "_jar", "restaurant/jar_D_medium": "_jar", "restaurant/jar_D_small": "_jar",
	"restaurant/chair_A": "_fitting", "restaurant/chair_B": "_fitting", "restaurant/chair_stool": "_fitting", "restaurant/kitchentable_A": "_ware",
	"restaurant/kitchentable_A_large": "_ware", "restaurant/kitchentable_A_large_decorated": "_ware",
	"restaurant/kitchentable_B": "_ware", "restaurant/kitchentable_B_large": "_ware", "restaurant/kitchentable_sink": "_ware",
	"restaurant/kitchentable_sink_large": "_ware", "restaurant/kitchentable_sink_large_decorated": "_ware",
	"restaurant/table_round_A": "_fitting", "restaurant/table_round_A_decorated": "_fitting", "restaurant/table_round_A_small": "_fitting",
	"restaurant/table_round_A_small_decorated": "_fitting", "restaurant/table_round_B": "_fitting", "restaurant/fridge_A": "_ware",
	"restaurant/fridge_A_decorated": "_ware", "restaurant/fridge_B": "_ware", "restaurant/oven": "_ware", "restaurant/stove_multi": "_ware",
	"restaurant/stove_multi_decorated": "_ware", "restaurant/stove_single": "_ware", "restaurant/stove_multi_countertop": "_fitting",
	"restaurant/stove_single_countertop": "_fitting", "restaurant/extractorhood": "_fitting", "restaurant/kitchencabinet": "_fitting",
	"restaurant/kitchencabinet_corner": "_fitting", "restaurant/kitchencabinet_corner_half": "_fitting",
	"restaurant/kitchencabinet_half": "_fitting", "restaurant/kitchencounter_innercorner": "_fitting",
	"restaurant/kitchencounter_innercorner_backsplash": "_fitting", "restaurant/kitchencounter_outercorner": "_fitting",
	"restaurant/kitchencounter_outercorner_backsplash": "_fitting", "restaurant/kitchencounter_sink": "_fitting",
	"restaurant/kitchencounter_sink_backsplash": "_fitting", "restaurant/kitchencounter_straight_A": "_fitting",
	"restaurant/kitchencounter_straight_A_backsplash": "_fitting", "restaurant/kitchencounter_straight_A_decorated": "_fitting",
	"restaurant/kitchencounter_straight_B": "_fitting", "restaurant/kitchencounter_straight_B_backsplash": "_fitting",
	"restaurant/kitchencounter_straight_decorated": "_fitting", "restaurant/shelf_papertowel": "_fitting",
	"restaurant/shelf_papertowel_decorated": "_fitting", "restaurant/towelrail": "_fitting", "restaurant/crate_lid": "_fitting",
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
	"restaurant/wall": "_fitting", "restaurant/wall_decorated": "_fitting", "restaurant/wall_half": "_fitting", "restaurant/wall_doorway": "_fitting", "restaurant/wall_window_open": "_fitting", "restaurant/wall_window_closed": "_fitting", "restaurant/wall_orderwindow": "_fitting", "restaurant/wall_orderwindow_decorated": "_fitting",
	"restaurant/pillar_A": "_fitting", "restaurant/pillar_B": "_fitting", "restaurant/floor_kitchen": "_room_piece", "restaurant/floor_kitchen_small": "_room_piece", "restaurant/door_A": "_fitting", "restaurant/door_B": "_fitting",
}


# ---------------------------------------------------------------- the kit

# One SurfaceTool per material ("steel", "wood", ...); "china:Plate0" is a part of its own, a mesh named Plate0.
# k["@Plate0"] = where that part's own origin is (a door's hinge): build it round (0, 0, 0) and it is moved there.
static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = FK.begin() if FK.owns(m) else P.begin()
	return k[m]


static func _mat(m: String) -> Material:
	if FK.owns(m):
		return FK.material(m)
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
		"wood": return Grain.material(0.7)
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
		var named := {}
		for m: String in k:
			if m.begins_with("@"):
				continue
			var mesh := CP._end(k[m], true)
			if m.get_slice(":", 0) == "wood":
				mesh = Grain.lay(mesh)
			if mesh.get_surface_count() == 0:
				continue
			var part := m.get_slice(":", 1) if ":" in m else ""
			if part != "" and FK.owns(m):   # (a part of several materials, like a jar and its honey: one mesh, a surface each)
				mesh.surface_set_material(0, _mat(m))
				if named.has(part):
					var into: ArrayMesh = named[part]
					into.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(0))
					into.surface_set_material(into.get_surface_count() - 1, _mat(m))
					continue
				named[part] = mesh
			out.append([m, mesh, part, k.get("@" + part, Vector3.ZERO)])
		return out)
	for e in made:
		var own := FK.owns(str(e[0]))
		var mi := RM._put(root, e[1], null if own and e[2] != "" else _mat(e[0]))
		if own:
			FK.dress(mi, e[0] if e[2] == "" else "x_moist")
		# (every mesh has a name of its own that is the same on every copy: the E actions remember a model's
		# parts by the path to their mesh, prop_anims.gd islands())
		mi.name = e[2] if e[2] != "" else "m_" + str(e[0])
		mi.position = e[3]


# The pieces of the finish review, batch 1: built in finish_kitchen_ware.gd.
static func _ware(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		KW.build(k, id)
		if id.ends_with("kitchentable_A_large_decorated"):
			_prep_things(k, Vector3(0.0, 0.75, 0.0))
		if id.ends_with("kitchentable_sink_large_decorated"):
			_dirty_dishes(k, Vector3(0.0, 0.75, 0.0), 0.55))


# ---------------------------------------------------------------- tableware

static func _small(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		match id.get_slice("/", 1):
			"cuttingboard": P.cutting_board(_s(k, "wood"), Vector3.ZERO)
			"knife": P.knife(_s(k, "wood"), _s(k, "steel"), Vector3.ZERO)
			"menu": FW.menu(k)
			"papertowel": FW.paper_towel(k)
			"ketchup": FW.squeeze_bottle(k, "ketchup")
			"mustard": FW.squeeze_bottle(k, "mustard")
			"dishrack": P.dish_rack(_s(k, "steel"), Vector3.ZERO)
			"dishrack_plates":
				P.dish_rack(_s(k, "steel"), Vector3.ZERO)
				_racked_plates(k, Vector3.ZERO)
		pass)


# Four plates standing in a dish rack at `at`, each a part of its own (they hop when the rack is rattled).
static func _racked_plates(k: Dictionary, at: Vector3, name := "Plate") -> void:
	for i in 4:
		var z := -0.27 + 0.15 * i
		FK.into(_s(k, "x_ware_china:%s%d" % [name, i]), Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.14), at + Vector3(0.0, 0.42, z)),
				func(t: SurfaceTool): KW.plate(t, 1.0, 0.1 * i, P.CHINA))


# ---------------------------------------------------------------- pots, pans, lids

static func _jar(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var kind := id.get_slice("_", 1)
		var size := id.get_slice("_", 2)
		var r: float = 0.21 if size == "small" else 0.19
		var h: float = {"large": 0.56, "medium": 0.49, "small": 0.41}[size]
		FW.jar(k, kind, r, h))


# ---------------------------------------------------------------- food

static func _food(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		var name := id.get_slice("/", 1).trim_prefix("food_").trim_prefix("ingredient_")
		var put := func(xf: Transform3D, make: Callable) -> void: FK.place(k, xf, make)
		var at := func(p: Vector3, yaw := 0.0, scale := 1.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), p)
		match name:
			"burger", "vegetableburger":
				KW.plate(_s(k, "x_ware_china"))
				put.call(at.call(Vector3(0, 0.02, 0), 0.0, 1.1), func(kk: Dictionary) -> void: FF.burger(kk, name == "vegetableburger"))
			"dinner":
				# a roast dinner: a small joint, carrots, peas and a leaf of lettuce
				KW.plate(_s(k, "x_ware_china"), 1.08)
				put.call(at.call(Vector3(-0.02, 0.022, -0.06), 0.5, 0.62), func(kk: Dictionary) -> void: FF.ham(kk, "cooked"))
				put.call(at.call(Vector3(0.13, 0.022, 0.15), 0.4), func(kk: Dictionary) -> void: FF.lettuce_leaf(kk, 0.13, 0.6, 0.02))
				for i in 5:
					put.call(at.call(Vector3(-0.17 + 0.062 * i, 0.022 + 0.022 * (i % 2), 0.17 + 0.03 * (i % 2)), i * 1.3), func(kk: Dictionary) -> void: FF.carrot_coin(kk, 0.052, 0.026, 0.13 * i, 16))
				FF.peas(k, Vector3(0.22, 0.022, 0.05), 0.021, 14, 0.085)
			"bun":
				FF.bun_bottom(k, 0.26, 0.14)
				put.call(at.call(Vector3(0, 0.142, 0)), func(kk: Dictionary) -> void: FF.bun_top(kk, 0.265, 0.235))
			"bun_bottom": FF.bun_bottom(k)
			"bun_top": FF.bun_top(k)
			"burger_cooked": FF.patty(k, 0.265, 0.15, "cooked")
			"burger_trash": FF.patty(k, 0.265, 0.15, "trash")
			"burger_uncooked": FF.patty(k, 0.265, 0.15, "raw")
			"vegetableburger_cooked": FF.patty(k, 0.272, 0.16, "veg", true)
			"vegetableburger_uncooked": FF.patty(k, 0.272, 0.16, "veg", false)
			"carrot": FF.carrot(k, 0.72, 0.12)
			"carrot_chopped":
				# lying down, two coins cut from another leaning by it
				put.call(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.46, 0.13, -0.075)), func(kk: Dictionary) -> void: FF.carrot(kk, 0.66, 0.125))
				put.call(Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.24, 0.0, 0.14)), func(kk: Dictionary) -> void: FF.carrot_coin(kk, 0.11, 0.05, 0.3, 28))
				put.call(Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, 0.5), Vector3(0.13, 0.054, 0.15)), func(kk: Dictionary) -> void: FF.carrot_coin(kk, 0.108, 0.05, 0.6, 28))
			"carrot_pieces":
				for i in 3:
					put.call(Transform3D(Basis(Vector3.UP, i * 1.1), Vector3(-0.07 + 0.07 * i, 0.055 * i, -0.12 + 0.12 * i)), func(kk: Dictionary) -> void: FF.carrot_coin(kk, 0.13, 0.055, 0.2 + 0.27 * i, 30))
			"cheese": FF.cheese_wedge(k)
			"cheese_chopped":
				put.call(at.call(Vector3(-0.12, 0, 0)), func(kk: Dictionary) -> void: FF.cheese_wedge(kk, 0.5, 0.5, 0.36, 0.33))
				FF.cheese_cube(k, at.call(Vector3(0.27, 0, 0.1), 0.3), Vector3(0.22, 0.22, 0.24), 0.2)
				FF.cheese_cube(k, at.call(Vector3(0.25, 0, -0.16), -0.4), Vector3(0.18, 0.18, 0.18), 0.6)
			"cheese_slice": FF.cheese_slice(k, 0.62, 0.022, 0.4, 0.0, 0.2, 9)
			"ham", "ham_cooked", "ham_trash": FF.ham(k, {"ham": "raw", "ham_cooked": "cooked", "ham_trash": "trash"}[name])
			"lettuce": FF.lettuce(k)
			"lettuce_chopped":
				put.call(at.call(Vector3(-0.28, 0, 0)), func(kk: Dictionary) -> void: FF.lettuce(kk, 0.33, 0.58, 0.4))
				put.call(at.call(Vector3(0.36, 0.0, 0.1), 0.4), func(kk: Dictionary) -> void: FF.lettuce_leaf(kk, 0.28, 0.4, 0.05))
				put.call(at.call(Vector3(0.44, 0.03, -0.16), 2.0), func(kk: Dictionary) -> void: FF.lettuce_leaf(kk, 0.2, 0.8, 0.05))
			"lettuce_slice": FF.lettuce_leaf(k, 0.28, 0.1, 0.055, 16)
			"onion": FF.onion(k, 0.27, 0.62)
			"onion_chopped":
				put.call(at.call(Vector3(-0.2, 0, 0)), func(kk: Dictionary) -> void: FF.onion(kk, 0.25, 0.55, 0.55))
				put.call(Transform3D(Basis(Vector3.BACK, 1.1), Vector3(0.23, 0.155, 0.0)), func(kk: Dictionary) -> void: FF.onion_ring(kk, 0.17, 0.04))
				put.call(at.call(Vector3(0.3, 0.0, 0.1)), func(kk: Dictionary) -> void: FF.onion_ring(kk, 0.15, 0.04, 0.8))
			"onion_rings":
				put.call(at.call(Vector3(-0.1, 0.0, -0.08)), func(kk: Dictionary) -> void: FF.onion_ring(kk, 0.19, 0.045, 0.3))
				put.call(at.call(Vector3(-0.12, 0.0, -0.07)), func(kk: Dictionary) -> void: FF.onion_ring(kk, 0.105, 0.043, 0.6, 0.3))
				put.call(at.call(Vector3(0.1, 0.046, 0.1)), func(kk: Dictionary) -> void: FF.onion_ring(kk, 0.17, 0.035, 0.9))
			"potato": FF.potato(k)
			"potato_chopped":
				put.call(at.call(Vector3(-0.17, 0, 0)), func(kk: Dictionary) -> void: FF.potato(kk, Vector3(0.21, 0.22, 0.24), 2.0))
				FF.potato_chunk(k, Vector3(0.22, 0.1, 0.05), Vector3(0.2, 0.2, 0.22), Basis(Vector3.UP, 0.4), 0.2)
				FF.potato_chunk(k, Vector3(0.25, 0.07, -0.16), Vector3(0.15, 0.14, 0.15), Basis(Vector3.UP, -0.3), 0.7)
			"potato_mashed": FF.mash(k)
			"steak": FF.steak(k)
			"steak_pieces": FF.steak_cubes(k, 0.26, 10)
			"tomato": FF.tomato(k)
			"tomato_slice": FF.tomato_slice(k, 0.245, 0.06, 0.3, 40)
			"tomato_slices":
				for i in 3:
					put.call(Transform3D(Basis(Vector3.UP, i * 0.9), Vector3(-0.04 + 0.04 * i, 0.06 * i, 0.03 * (i % 2))), func(kk: Dictionary) -> void: FF.tomato_slice(kk, 0.24, 0.058, 0.2 + 0.31 * i, 40))
		pass)


# A crate, empty or full: what is in it is piled over a false floor, only the top layer real.
static func _crate(root: Node3D, id: String) -> void:
	_make(root, id, func(k: Dictionary) -> void:
		K.crate(_s(k, "wood"), Vector3.ZERO)
		var what := id.get_slice("/", 1).trim_prefix("crate").trim_prefix("_")
		if what == "":
			return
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
			var sd := fposmod(0.13 + 0.381 * i, 1.0)
			match what:
				"buns":
					FK.place(k, Transform3D(turn * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25)), at), func(kk: Dictionary) -> void:
						FF.bun_bottom(kk, 0.2, 0.1, sd, 1)
						FK.place(kk, Transform3D(Basis(), Vector3(0, 0.1, 0)), func(q: Dictionary) -> void: FF.bun_top(q, 0.205, 0.175, sd, 1)))
				"carrots":
					# (laid in rows across the crate, head to tail, two deep)
					var yaw := Basis(Vector3.UP, rng.randf_range(-0.12, 0.12) + PI * float(i % 2))
					var row := Vector3(rng.randf_range(-0.05, 0.05), 0.22 + 0.17 * float(i >= 6), -0.5 + 0.2 * (i % 6))
					FK.place(k, Transform3D(yaw * Basis(Vector3.BACK, PI * 0.5), row + yaw * Vector3(0.4, 0.0, 0.0)), func(kk: Dictionary) -> void: FF.carrot(kk, 0.6, 0.09, sd, 1))
				"cheese": FK.place(k, Transform3D(turn, at), func(kk: Dictionary) -> void: FF.cheese_wedge(kk, 0.5, 0.36, 0.24, sd, 1))
				"ham":
					var lay := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3) + PI * float(i % 2)).scaled(Vector3.ONE * 0.72), Vector3(-0.12 + 0.24 * float(i % 2), 0.13 + 0.16 * float(i >= 3), -0.42 + 0.42 * (i % 3) + 0.2 * float(i >= 3)))
					FK.place(k, lay, func(kk: Dictionary) -> void: FF.ham(kk, "raw", 1.04, 0.3, sd, 1))
				"lettuce":
					FK.place(k, Transform3D(turn, Vector3(-0.4 + 0.4 * (i % 3), 0.13 + 0.2 * float(i >= 6), -0.25 + 0.5 * float((i / 3) % 2))), func(kk: Dictionary) -> void: FF.lettuce(kk, 0.21, 0.4, sd, 1))
				"onions": FK.place(k, Transform3D(turn * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5)), at), func(kk: Dictionary) -> void: FF.onion(kk, 0.17, 0.36, sd, 1))
				"potatoes":
					FK.place(k, Transform3D(turn * Basis(Vector3.RIGHT, PI * 0.5 + rng.randf_range(-0.3, 0.3)), at + Vector3.UP * 0.14), func(kk: Dictionary) -> void:
						FK.place(kk, Transform3D(Basis(), Vector3(0, -0.19, 0)), func(q: Dictionary) -> void: FF.potato(q, Vector3(0.15, 0.2, 0.17), float(i), 1)))
				"steak":
					FK.place(k, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)) * Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)), Vector3(-0.3 + 0.6 * float(i % 2), 0.14 + 0.11 * (i / 2), -0.25 + 0.5 * float((i / 2) % 2) + 0.12 * (i % 2))),
							func(kk: Dictionary) -> void: FF.steak(kk, 0.66, 0.56, 0.1, sd, 1))
				"tomatoes": FK.place(k, Transform3D(turn * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), at), func(kk: Dictionary) -> void: FF.tomato(kk, 0.19, 0.32, sd, 1))
		pass)


# ---------------------------------------------------------------- things laid out on tables

# A café table laid: sauces and the menu on the small one; on the big one two burgers, a finished plate, the sauces.
static func _table_things(k: Dictionary, at: Vector3, small: bool) -> void:
	if small:
		FK.place(k, Transform3D(Basis(), at + Vector3(-0.2, 0, -0.05)), func(kk: Dictionary) -> void: FW.squeeze_bottle(kk, "ketchup"))
		FK.place(k, Transform3D(Basis(), at + Vector3(-0.02, 0, -0.2)), func(kk: Dictionary) -> void: FW.squeeze_bottle(kk, "mustard"))
		FK.place(k, Transform3D(Basis(Vector3.UP, -0.5), at + Vector3(0.16, 0, 0.12)), func(kk: Dictionary) -> void: FW.menu(kk))
		return
	var c := _s(k, "x_ware_china")
	for i in 2:
		var p := at + Vector3(-0.5 + 1.0 * i, 0.0, 0.42 - 0.84 * i)
		FK.into(c, Transform3D(Basis(), p), func(t: SurfaceTool): KW.plate(t, 1.0, 0.2 * i))
		FK.place(k, Transform3D(Basis(Vector3.UP, 0.7 * i), p + Vector3(0, 0.02, 0)), func(kk: Dictionary) -> void: FF.burger(kk, i == 1, 1))
	FK.into(c, Transform3D(Basis(), at + Vector3(0.52, 0.0, 0.5)), func(t: SurfaceTool): KW.plate(t))
	P.scraps(_s(k, "wet"), at + Vector3(0.52, 0.021, 0.5), 0.24, 6)
	FK.into(c, Transform3D(Basis(), at + Vector3(-0.55, 0.0, -0.45)), func(t: SurfaceTool): KW.plate(t, 0.79))
	FK.place(k, Transform3D(Basis(), at + Vector3(-0.1, 0, 0.0)), func(kk: Dictionary) -> void: FW.squeeze_bottle(kk, "ketchup"))
	FK.place(k, Transform3D(Basis(), at + Vector3(0.14, 0, -0.1)), func(kk: Dictionary) -> void: FW.squeeze_bottle(kk, "mustard"))


# A prep table in use (each thing a part of its own: E knocks them about).
static func _prep_things(k: Dictionary, at: Vector3) -> void:
	P.cutting_board(_s(k, "wood:Item0"), at + Vector3(-0.35, 0, 0.15), 0.95, 0.62)
	FK.place(k, Transform3D(Basis(), at + Vector3(-0.55, 0.07, 0.2)), func(kk: Dictionary) -> void: FF.tomato(kk, 0.2, 0.34), "Item1")
	FK.place(k, Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, PI * 0.5), at + Vector3(0.05, 0.17, 0.2)), func(kk: Dictionary) -> void: FF.carrot(kk, 0.6, 0.1, 0.2, 1), "Item2")
	FK.place(k, Transform3D(Basis(), at + Vector3(0.45, 0, -0.42)), func(kk: Dictionary) -> void: FW.jar(kk, "D", 0.19, 0.56), "Item3")
	FK.place(k, Transform3D(Basis(), at + Vector3(0.85, 0, -0.3)), func(kk: Dictionary) -> void: FW.jar(kk, "A", 0.19, 0.49), "Item4")
	FK.place(k, Transform3D(Basis(), at + Vector3(0.68, 0, 0.3)), func(kk: Dictionary) -> void: FF.lettuce(kk, 0.27, 0.42, 0.3, 1), "Item5")
	FK.place(k, Transform3D(Basis(), at + Vector3(-0.8, 0, -0.38)), func(kk: Dictionary) -> void: FF.onion(kk, 0.2, 0.46, 0.3, 1), "Item6")


# The washing-up waiting by a sink at x = sink_x (each dish a part of its own: E turns them filthy).
static func _dirty_dishes(k: Dictionary, at: Vector3, sink_x: float) -> void:
	# (Dec 15, Ted's wife: plates nest. Each sits 25 mm over the one under it, its foot ring in that one's well and
	# its rim just over the rim below: the bottom plate shows its full height, the others little more than a rim.)
	for i in 3:
		FK.into(_s(k, "x_ware_china:Dish%d" % i), Transform3D(Basis(Vector3.UP, 0.7 * i), at + Vector3(-0.62 + 0.004 * i, 0.012 + 0.025 * i, 0.12 - 0.003 * i)), func(t: SurfaceTool): KW.plate(t, 1.0, 0.1 * i, P.CHINA))
	FK.into(_s(k, "x_ware_china:Dish3"), Transform3D(Basis(), at + Vector3(-0.12, 0.012, -0.38)), func(t: SurfaceTool): KW.bowl(t, 0.7, 0.3, P.CHINA))
	FK.into(_s(k, "x_ware_china:Dish4"), Transform3D(Basis(), at + Vector3(-0.12, 0.06, -0.38)), func(t: SurfaceTool): KW.bowl(t, 0.7, 0.3, P.CHINA))
	# (Ted, Nov 29: the clean stack had scraps on it; and the dishes in the sink went through its sides and
	# through each other. The table's plates are 71 cm across and the basin 62: what is in the sink is a side
	# plate, leaning on the basin's left wall, and a small bowl on its floor beside it. The basin's floor is
	# 0.26 below `at`, 0.66 x 0.51, centred on (sink_x, 0.1).)
	FK.into(_s(k, "x_ware_china:Dish5"), Transform3D(Basis(Vector3.BACK, -0.5), at + Vector3(sink_x - 0.14, -0.148, 0.1)), func(t: SurfaceTool): FK.into(t, Transform3D(Basis(), Vector3(0, -0.03, 0)), func(q: SurfaceTool): KW.plate(q, 0.62, 0.4, P.CHINA)))
	FK.into(_s(k, "x_ware_china:Dish6"), Transform3D(Basis(), at + Vector3(sink_x + 0.2, -0.258, 0.1)), func(t: SurfaceTool): KW.bowl(t, 0.5, 0.6, P.CHINA))   # (a bowl is 0.71 k across at its rim)


# ---------------------------------------------------------------- walls, floors, pillars, doors

# (Ted, Nov 28: "start the kitchen walls after this too, since they need to be done too!") The room itself:
# glazed tiles to dado height in the set's teal, a rail, cream plaster above, a skirting at the floor. Openings
# are where the KayKit walls have them, to the centimetre (a doorway 1.2 x 2.1 clear, a window 1.2 x 1.2 with
# its sill at 0.9, the serving hatch 1.9 wide), so doors and maps built round them still fit. These are building
# blocks, laid by the dozen: each is one mesh in one material, about as many triangles as the piece it replaces.
const DADO := 1.2
const TILE := Color(0.2, 0.68, 0.6)
const GROUT := Color(0.82, 0.9, 0.87)
const SKIRT := Color(0.1, 0.36, 0.33)
const PLASTER := Color(0.95, 0.9, 0.79)
const FRAME := Color(0.78, 0.8, 0.82)


# Another piece of the set, built whole and stood somewhere in this one (the fitted-out wall).
static func _sub(root: Node3D, id: String, xf: Transform3D) -> void:
	var n := Node3D.new()
	n.name = "sub_" + id.get_slice("/", 1)
	root.add_child(n)
	var me: GDScript = load("res://scripts/refined_kitchen.gd")
	me.call(BUILDERS[id], n, id)
	n.transform = xf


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


# (Dec 23: the fittings rebuilt, finish_kitchen_fittings.gd)
static func _fitting(root: Node3D, id: String) -> void:
	(load("res://scripts/finish_kitchen_fittings.gd") as GDScript).build(root, id)
