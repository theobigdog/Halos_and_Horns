# The colors every flower comes in (Dec 27): natural ones, the color it always had first, so no map changes. The same plant, petal for
# petal: only the colors of its petals are others (flora_garden.gd, flora.gd, flora_divine.gd and ground_block.gd ask pick()).
#   plants (a "building" piece):       "look", its place in the list below (Creative's Appearance row)
#   flowers in a pot, vase or bucket:  "color", one of the list's, no other (a prop's "^rrggbb", prop_library.gd: whoever copies it is
#                                      the same color everywhere). Creative's "Flowers" row (rows)
#   the flowerbed (a ground piece):    "style"
# New colors at the END of a list. All of them are first guesses.
extends RefCounted

const RED := Color(0.74, 0.03, 0.09)
const PINK := Color(0.95, 0.52, 0.64)
const HOT := Color(0.88, 0.15, 0.42)
const WHITE := Color(0.97, 0.95, 0.90)
const CREAM := Color(0.97, 0.89, 0.70)
const YELLOW := Color(0.99, 0.80, 0.18)
const PEACH := Color(0.99, 0.68, 0.48)
const ORANGE := Color(0.96, 0.44, 0.10)
const CORAL := Color(0.95, 0.40, 0.34)
const LILAC := Color(0.70, 0.55, 0.82)
const PURPLE := Color(0.46, 0.20, 0.62)
const WINE := Color(0.40, 0.03, 0.10)
const BLUE := Color(0.30, 0.42, 0.90)

const ROSES := [["Red", [RED]], ["Pink", [PINK]], ["White", [WHITE]], ["Yellow", [YELLOW]], ["Peach", [PEACH]], ["Orange", [ORANGE]], ["Coral", [CORAL]],
	["Hot pink", [HOT]], ["Lavender", [LILAC]], ["Dark red", [WINE]]]
const TULIPS := [["Red", [Color(0.88, 0.08, 0.12)]], ["Yellow", [Color(0.98, 0.76, 0.10)]], ["Pink", [Color(0.94, 0.42, 0.60)]], ["White", [WHITE]], ["Orange", [ORANGE]],
	["Purple", [PURPLE]], ["Lilac", [LILAC]], ["Peach", [PEACH]], ["Nearly black", [Color(0.20, 0.04, 0.14)]]]

# kind -> [[name, its colors], ...]; what the colors are for is with each. The first one's: as it is made without any.
static var _lists := {}


static func _all() -> Dictionary:
	if _lists.is_empty():
		var made := {
			# props: the petals
			"flower_pot_geraniums": [["Red", []], ["Pink", [PINK]], ["Hot pink", [HOT]], ["White", [WHITE]], ["Salmon", [Color(0.97, 0.52, 0.42)]], ["Orange", [ORANGE]], ["Lilac", [LILAC]], ["Dark red", [WINE.lightened(0.06)]]],
			"flower_vase_roses": _own("Red", ROSES),
			"flower_bucket_tulips": _own("Red", TULIPS),
			# roses: the petals
			"flowers_roses_climbing": _own("Red", ROSES),
			"flowers_rose_bush": _own("Red", ROSES),
			"flowers_rose_arch": _own("Rose pink", ROSES),
			"flowers_roses_red": _own("Red", ROSES),
			"flowers_roses_pink": _own("Pink", ROSES),
			"flowers_roses_white": _own("White", ROSES),
			"flowers_roses_yellow": _own("Yellow", ROSES),
			"flowers_daisies": [["White", []], ["Yellow", [YELLOW]], ["Pink", [PINK]], ["Hot pink", [HOT]], ["Orange", [ORANGE]], ["Lilac", [LILAC]], ["Red", [Color(0.80, 0.10, 0.12)]], ["Blue", [Color(0.42, 0.52, 0.92)]]],
			# in turn, one flower after the other
			"flowers_tulips": [["Mixed", []]] + TULIPS + [["Red and white", [TULIPS[0][1][0], WHITE]], ["Yellow and orange", [YELLOW, ORANGE]], ["Pink and purple", [PINK, PURPLE]]],
			"flowers_hollyhocks": [["Mixed", []], ["Pink", [PINK]], ["White", [WHITE]], ["Dark red", [Color(0.45, 0.05, 0.16)]], ["Peach", [Color(0.98, 0.70, 0.50)]], ["Yellow", [Color(0.98, 0.88, 0.45)]],
				["Red", [Color(0.82, 0.10, 0.14)]], ["Lilac", [LILAC]], ["Pinks and white", [PINK, WHITE, HOT]]],
			# a floret's one end of the range and the other
			"flowers_lavender": [["Lavender", []], ["Deep violet", [Color(0.34, 0.22, 0.68), Color(0.44, 0.30, 0.78)]], ["Pale lilac", [Color(0.74, 0.66, 0.90), Color(0.80, 0.72, 0.94)]],
				["Pink", [Color(0.86, 0.56, 0.74), Color(0.93, 0.66, 0.80)]], ["White", [Color(0.90, 0.90, 0.88), Color(0.97, 0.96, 0.93)]], ["Blue", [Color(0.34, 0.40, 0.82), Color(0.44, 0.52, 0.92)]]],
			# a petal's one end of the range, the other, and how it is at its foot
			"flowers_sunflowers": [["Golden yellow", []], ["Lemon", [Color(0.98, 0.88, 0.30), Color(0.99, 0.93, 0.46), Color(0.92, 0.78, 0.16)]], ["Orange", [Color(0.96, 0.52, 0.06), Color(0.99, 0.62, 0.12), Color(0.80, 0.32, 0.03)]],
				["Rust red", [Color(0.56, 0.13, 0.05), Color(0.68, 0.19, 0.07), Color(0.30, 0.05, 0.03)]], ["Red, gold tips", [Color(0.98, 0.72, 0.10), Color(1.0, 0.80, 0.18), Color(0.58, 0.10, 0.04)]],
				["Cream", [Color(0.95, 0.90, 0.72), Color(0.98, 0.94, 0.80), Color(0.90, 0.76, 0.42)]]],
			# poppies, cornflowers from the foot to the tip, ox-eye daisies, buttercups
			"flowers_wild": [["Mixed", []], ["Reds and pinks", [Color(0.90, 0.12, 0.08), Color(0.78, 0.16, 0.42), Color(0.94, 0.40, 0.62), Color(0.98, 0.72, 0.80), Color(0.95, 0.42, 0.48)]],
				["Blues and white", [Color(0.36, 0.46, 0.92), Color(0.20, 0.32, 0.85), Color(0.35, 0.50, 1.0), WHITE, Color(0.72, 0.80, 0.98)]],
				["Yellows and white", [Color(0.99, 0.78, 0.14), Color(0.92, 0.64, 0.06), Color(1.0, 0.82, 0.24), WHITE, Color(1.0, 0.86, 0.10)]],
				["Purples", [Color(0.56, 0.24, 0.70), Color(0.34, 0.20, 0.70), Color(0.50, 0.36, 0.88), Color(0.86, 0.78, 0.96), Color(0.74, 0.46, 0.84)]],
				["Orange and gold", [Color(0.97, 0.48, 0.08), Color(0.90, 0.50, 0.06), Color(1.0, 0.68, 0.16), Color(0.99, 0.90, 0.66), Color(1.0, 0.80, 0.10)]],
				["White", [WHITE, Color(0.86, 0.88, 0.94), Color(0.97, 0.97, 1.0), WHITE, Color(0.98, 0.94, 0.76)]]],
			# the tulips in the middle, then the pansies, marigolds, bells, pansies, marigolds round them
			"flowers_bed_round": [["Mixed", []], ["Reds and gold", [Color(0.85, 0.08, 0.12), YELLOW, ORANGE, Color(0.90, 0.20, 0.16), Color(0.72, 0.08, 0.12), YELLOW]],
				["Pinks and white", [PINK, WHITE, HOT, Color(0.98, 0.76, 0.84), PINK, WHITE]], ["Purples and blues", [PURPLE, Color(0.62, 0.40, 0.90), LILAC, Color(0.42, 0.50, 0.96), Color(0.34, 0.26, 0.74), Color(0.78, 0.70, 0.96)]],
				["Yellows and white", [Color(0.98, 0.78, 0.12), WHITE, YELLOW, Color(0.99, 0.93, 0.62), YELLOW, WHITE]], ["White", [WHITE, WHITE, CREAM, Color(0.94, 0.95, 1.0), WHITE, WHITE]]],
			# three blossoms' colors
			"bush_flowering": [["Pink", []], ["White", [Color(1.0, 0.98, 0.95), Color(0.98, 0.96, 0.98), Color(1.0, 0.93, 0.90)]], ["Red", [Color(0.90, 0.12, 0.16), Color(0.78, 0.07, 0.13), Color(0.96, 0.28, 0.28)]],
				["Purple", [Color(0.60, 0.30, 0.78), Color(0.72, 0.45, 0.88), Color(0.48, 0.20, 0.66)]], ["Yellow", [Color(1.0, 0.84, 0.24), Color(1.0, 0.92, 0.52), Color(0.98, 0.74, 0.14)]],
				["Blue", [Color(0.44, 0.56, 0.95), Color(0.62, 0.70, 0.98), Color(0.52, 0.46, 0.90)]], ["Orange", [Color(1.0, 0.56, 0.20), Color(1.0, 0.70, 0.36), Color(0.96, 0.42, 0.14)]],
				["Coral", [Color(1.0, 0.52, 0.45), Color(1.0, 0.70, 0.60), Color(0.95, 0.38, 0.36)]]],
			# the heavenly ones, which glow: their petals
			"divine_lilies": [["White", []], ["Gold", [Color(1.0, 0.86, 0.50)]], ["Blush", [Color(1.0, 0.76, 0.80)]], ["Pale blue", [Color(0.72, 0.84, 1.0)]], ["Lilac", [Color(0.84, 0.74, 1.0)]]],
			"divine_halo_flowers": [["White", []], ["Gold", [Color(1.0, 0.86, 0.50)]], ["Blush", [Color(1.0, 0.76, 0.80)]], ["Pale blue", [Color(0.72, 0.84, 1.0)]], ["Lilac", [Color(0.84, 0.74, 1.0)]]],
			"divine_starbells": [["Pale blue", []], ["White", [Color(0.98, 0.97, 0.94)]], ["Gold", [Color(1.0, 0.86, 0.50)]], ["Blush", [Color(1.0, 0.76, 0.80)]], ["Lilac", [Color(0.84, 0.74, 1.0)]]],
			# the flowerbed's clumps, one each
			"flowerbed": [["Mixed flowers", []], ["Reds", [Color(0.90, 0.20, 0.25), Color(0.78, 0.08, 0.14), CORAL]], ["Pinks", [PINK, HOT, Color(0.98, 0.76, 0.84)]], ["Whites", [Color(0.96, 0.95, 1.0), WHITE, CREAM]],
				["Yellows", [YELLOW, Color(1.0, 0.90, 0.45), Color(0.98, 0.70, 0.10)]], ["Oranges", [ORANGE, Color(1.0, 0.62, 0.20), PEACH]], ["Purples", [Color(0.62, 0.40, 0.90), LILAC, PURPLE]],
				["Blues", [Color(0.42, 0.50, 0.96), Color(0.62, 0.70, 0.98), Color(0.30, 0.34, 0.82)]], ["Pink and white", [PINK, WHITE]], ["Purple and yellow", [Color(0.56, 0.32, 0.84), YELLOW]]],
		}
		_lists = made
	return _lists


# The color it has first, then those of `list` it isn't.
static func _own(first: String, list: Array) -> Array:
	return [[first, []]] + list.filter(func(e: Array) -> bool: return e[0] != first)


static func has(kind: String) -> bool:
	return _all().has(kind)


static func is_prop(type_name: String) -> bool:
	return type_name.begins_with("flower_") and has(type_name.get_slice("!", 0).get_slice("^", 0).get_slice("#", 0).get_slice("@", 0))


static func names(kind: String) -> Array:
	return _all()[kind].map(func(e: Array) -> String: return e[0]) if has(kind) else []


# Its colors ([]: as it always was).
static func pick(kind: String, look: int) -> Array:
	var l: Array = _all().get(kind, [])
	return l[look][1] if look > 0 and look < l.size() else []


# What its mesh is kept under.
static func key(kind: String, look: int) -> String:
	return kind if pick(kind, look).is_empty() else "%s=%d" % [kind, look]


# ---------------------------------------------------------------- the props

static func hex(kind: String, look: int) -> String:
	var c := pick(kind, look)
	return "" if c.is_empty() else "#" + (c[0] as Color).to_html(false)


# Which of its colors this is; 0 for any that isn't one of them.
static func look_of(kind: String, color: String) -> int:
	var want := color.trim_prefix("#").to_lower()
	for i in range(1, names(kind).size()):
		if hex(kind, i) == "#" + want:
			return i
	return 0


# A flower prop just made, in another color.
static func paint(node: Node, type_name: String, color: String) -> void:
	var kind := type_name.get_slice("!", 0).get_slice("^", 0).get_slice("#", 0).get_slice("@", 0)
	var mi := node.find_child("Plant", true, false) as MeshInstance3D
	if mi != null:
		mi.mesh = load("res://scripts/flora_garden.gd").mesh(kind, look_of(kind, color))


# ---------------------------------------------------------------- Creative's row for them

class Rows:
	var _ed: Object
	var _row: HBoxContainer
	var _pick: OptionButton
	var _for := ""

	func build(editor: Object, inspector: Control) -> void:
		_ed = editor
		_row = HBoxContainer.new()
		_row.name = "FlowerColor"
		var l := Label.new()
		l.text = "Flowers"
		_row.add_child(l)
		_pick = OptionButton.new()
		_pick.focus_mode = Control.FOCUS_NONE
		_pick.tooltip_text = "What color its flowers are"
		_pick.item_selected.connect(func(i: int) -> void: _ed.set_value(_ed.selected, "color", load("res://scripts/flower_colors.gd").hex(_for, i) if i > 0 else null))
		_row.add_child(_pick)
		_row.visible = false
		inspector.add_child(_row)

	func sync(p: Dictionary) -> void:
		var FC: GDScript = load("res://scripts/flower_colors.gd")
		var kind := str(p.get("prop", ""))
		_row.visible = p.get("type") == "prop" and FC.is_prop(kind)
		if not _row.visible:
			return
		if _for != kind:
			_for = kind
			_pick.clear()
			for n: String in FC.names(kind):
				_pick.add_item(n)
		_pick.select(FC.look_of(kind, str(p.get("color", ""))))
