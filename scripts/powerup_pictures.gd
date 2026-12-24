# Every power-up's icon as a small texture (the Tutorial's cards), drawn once into one picture and never again, as
# skill_pictures.gd does the skills'. The same relief drawing and colors as theirs (hud_skill_icon.gd), but set in a cut
# gem, which is what a power-up is on the ground: the angels' sapphire in beaded gold, the demons' garnet in thorned iron.
# So one is never taken for a skill's round medal or horned shield. **A new power-up needs a `_p_<kind>` here.**
#   PowerUpPictures.of(some_node_in_the_game, "sense")   -> Texture2D
extends RefCounted

const PowerUps = preload("res://scripts/powerups.gd")
const KINDS := ["sense", "quick_throw", "quick_skills", "quick_run", "fast_hatred", "fire_burst", "heal", "vanish"]
const CELL := 128
const COLUMNS := 4

static var _view: SubViewport
static var _cut := {}        # kind -> its AtlasTexture


static func of(home: Node, kind: String) -> Texture2D:
	if not is_instance_valid(_view):
		_draw_all(home)
	return _cut.get(kind)


static func _draw_all(home: Node) -> void:
	_cut.clear()
	_view = SubViewport.new()
	_view.name = "PowerUpPictures"
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.gui_disable_input = true
	_view.size = Vector2i(COLUMNS, ceili(float(KINDS.size()) / COLUMNS)) * CELL
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	home.add_child(_view)
	for n in KINDS.size():
		var ic := Gem.new()
		_view.add_child(ic)
		var at := Vector2(n % COLUMNS, n / COLUMNS) * CELL
		ic.position = at + Vector2.ONE
		ic.size = Vector2(CELL - 2, CELL - 2)
		ic.set_kind(KINDS[n])
		var t := AtlasTexture.new()
		t.atlas = _view.get_texture()
		t.region = Rect2(at, Vector2(CELL, CELL))
		_cut[KINDS[n]] = t


class Gem extends "res://scripts/hud_skill_icon.gd":
	const MID := Vector2(50, 50)
	const LIME := Color(0.72, 1.0, 0.5)
	const LEAF := Color(0.12, 0.62, 0.24)
	const ICE := Color(0.95, 1.0, 1.0)
	const SKY := Color(0.4, 0.78, 1.0)

	func set_kind(kind: String) -> void:
		id = kind
		angel = PowerUps.team_of(kind) == "angel"
		clear()
		_setting()
		call("_p_" + kind)
		xf = Transform2D.IDENTITY

	static func hexagon(r: float) -> PackedVector2Array:
		return ring(MID, r, -1.0, 6, -PI / 2.0, TAU * 0.75)

	# The gem and what holds it: a table in the middle, for the glyph, and six facets round it that catch the light.
	func _setting() -> void:
		var stone := 40.0 if angel else 37.5
		if angel:
			poly(hexagon(47.5), {"c1": GOLD, "c2": GOLD2, "mat": METAL, "bevel": 5.0, "line": 2.0})
			poly(_round(func(a): return ring(MID + Vector2.from_angle(a) * 46.0, 4.6, -1.0, 10)),
					{"c1": Color(1.0, 0.93, 0.66), "c2": GOLD, "mat": METAL, "bevel": 4.6, "line": 1.6})
			poly(hexagon(stone), {"c1": Color(0.2, 0.42, 0.78), "c2": Color(0.05, 0.12, 0.34), "bevel": 3.0, "mat": GLASS, "line": 1.6})
		else:
			poly(_round(func(a): return Transform2D(a, MID) * PackedVector2Array([Vector2(36, -10), Vector2(44, -6), Vector2(52.5, 4),
					Vector2(43, 7), Vector2(36, 10)])), {"c1": Color(0.82, 0.68, 0.64), "c2": Color(0.42, 0.24, 0.24), "mat": METAL, "bevel": 4.0, "line": 1.8})
			poly(hexagon(44.5), {"c1": Color(0.6, 0.47, 0.47), "c2": Color(0.3, 0.14, 0.15), "mat": METAL, "bevel": 5.0, "line": 1.8})
			poly(hexagon(stone), {"c1": Color(0.42, 0.06, 0.08), "c2": Color(0.12, 0.015, 0.05), "bevel": 3.0, "mat": GLASS, "line": 1.6})
		var rim := hexagon(stone - 1.0)
		var table := hexagon(stone - 11.0)
		for i in 6:
			var j := (i + 1) % 6
			var facing := ((rim[i] + rim[j]) * 0.5 - MID).normalized().dot(Vector2(-0.57, -0.82))
			poly([PackedVector2Array([rim[i], rim[j], table[j], table[i]])], {"mat": FLAT, "c1": Color(0.75, 0.88, 1.0, 0.3 * facing) if facing > 0.0 and angel
					else (Color(1.0, 0.6, 0.5, 0.26 * facing) if facing > 0.0 else Color(0.0, 0.0, 0.02, -0.35 * facing))})

	static func _round(corner: Callable) -> Array:
		return range(6).map(func(i): return corner.call(-PI / 2.0 + TAU * i / 6.0))

	# ---- angels ----

	func _p_sense() -> void:   # (a winged halo, and the cherub's horn blaring under it)
		_at(Vector2(60, 51), 0.78)
		_ivory(WING, {"bevel": 3.0})
		_at(Vector2(40, 51), 0.78, 0.0, true)
		_ivory(WING, {"bevel": 3.0})
		xf = Transform2D.IDENTITY
		stroke([ring(Vector2(50, 36), 16.0, 7.0, 26, -0.1, TAU - 0.11)], 3.0, {"c1": Color(1.0, 0.95, 0.6), "c2": GOLD, "mat": GLOW, "line": 1.8})
		stroke("M28 67 L58 67", [2.6, 3.4], {"c1": GOLD, "c2": GOLD2, "mat": METAL, "line": 1.8}, 1)
		_gold("M54 63 C62 63 67 59 71 54 L71 80 C67 75 62 71 54 71 Z", {"bevel": 3.0})

	func _p_quick_throw() -> void:   # (one blessing after another)
		stroke("M20 60 L44 36 M27 79 L36 70 M48 74 L66 56", [0.2, 2.6], {"c1": Color(1.0, 0.9, 0.55), "mat": GLOW, "line": 1.2}, 1)
		for o in [[Vector2(29, 72), 6.5], [Vector2(43, 57), 10.0], [Vector2(62, 38), 14.5]]:
			poly(ring(o[0], o[1], -1.0, 22), {"c1": Color(1.0, 0.97, 0.75), "c2": Color(1.0, 0.75, 0.22), "mat": GLOW, "bevel": o[1], "line": 2.0,
					"reach": 5.0, "glow": Color(1.0, 0.85, 0.4, 0.6)})
		poly(star(Vector2(62, 38), 11.0, 4, 0.26), {"c1": Color.WHITE, "mat": GLOW, "bevel": 3.0})

	func _p_quick_skills() -> void:   # (a bolt, and the clock running round it)
		for turn in [0.0, PI]:
			xf = Transform2D(turn, MID)
			stroke([ring(Vector2.ZERO, 28.0, 28.0, 14, -1.0, 0.75)], [2.0, 4.2], {"c1": Color(1.0, 0.9, 0.55), "c2": GOLD, "mat": METAL, "line": 1.8})
			var tip := Vector2.from_angle(0.75) * 28.0
			var on := Vector2.from_angle(0.75 + PI / 2.0)
			var out := Vector2.from_angle(0.75)
			poly([PackedVector2Array([tip + on * 12.0, tip + out * 9.5 - on * 1.0, tip - out * 9.0 - on * 1.0])],
					{"c1": Color(1.0, 0.9, 0.55), "c2": GOLD, "mat": METAL, "bevel": 3.0, "line": 1.8})
		xf = Transform2D.IDENTITY
		poly("M58 17 L31 54 L47 54 L41 83 L69 44 L53 44 Z", {"c1": ICE, "c2": SKY, "mat": GLOW, "bevel": 6.0, "line": 2.2, "reach": 6.0,
				"glow": Color(0.5, 0.85, 1.0, 0.7)})

	func _p_quick_run() -> void:   # (a wing, and onward, onward)
		_at(Vector2(44, 62), 0.98, 0.0, true)
		_ivory(WING, {"bevel": 3.0})
		xf = Transform2D.IDENTITY
		for x in [0.0, 16.0]:
			stroke("M%f 31 L%f 50 L%f 69" % [49.0 + x, 62.0 + x, 49.0 + x], 5.0, {"c1": LIME, "c2": LEAF, "line": 2.0}, 1)

	# ---- demons ----

	func _p_fast_hatred() -> void:   # (horns, and the Hatred shooting up between them)
		for side in [false, true]:
			_at(Vector2(100, 0) if side else Vector2.ZERO, 1.0, 0.0, side)
			_bone("M35 76 C20 66 15 44 25 22 C28 38 34 46 45 54 C45 64 42 72 35 76 Z", {"bevel": 6.0})
		xf = Transform2D.IDENTITY
		_ember("M50 20 C54 32 66 42 66 58 C66 71 59 79 50 79 C41 79 34 71 34 58 C34 42 46 32 50 20 Z", {"c1": Color(1.0, 0.42, 0.16), "c2": Color(0.86, 0.06, 0.06),
				"mat": GLOW, "bevel": 12.0, "line": 2.2, "reach": 6.0, "glow": Color(1.0, 0.2, 0.08, 0.7)})
		stroke("M41 56 L50 45 L59 56 M41 70 L50 59 L59 70", 3.2, {"c1": HOT, "c2": EMBER, "mat": GLOW, "line": 1.4}, 1)

	func _p_fire_burst() -> void:   # (flames bursting out every way)
		for i in 10:
			_at(MID, 1.0 if i % 2 == 0 else 0.8, TAU * i / 10.0)
			poly("M-8 -9 C-10 -20 -3 -24 -2 -36 C5 -28 11 -21 8 -9 Z", {"c1": EMBER if i % 2 == 0 else Color(1.0, 0.5, 0.14), "c2": EMBER2, "mat": GLOW, "bevel": 7.0, "line": 1.8}, 5)
		xf = Transform2D.IDENTITY
		poly(star(MID, 21.0, 10, 0.66), {"c1": Color(1.0, 0.88, 0.35), "c2": Color(1.0, 0.62, 0.14), "mat": GLOW, "bevel": 9.0})
		poly(ring(MID, 10.0, -1.0, 18), {"c1": Color(1, 1, 0.88), "mat": GLOW, "bevel": 8.0})

	func _p_heal() -> void:   # (a wicked little heart, stitched up again)
		_bone("M34 34 C26 30 22 23 23 14 C30 17 38 21 43 29 Z M66 34 C74 30 78 23 77 14 C70 17 62 21 57 29 Z", {"bevel": 4.0})
		poly("M50 81 C35 69 20 57 20 42 C20 31 28 26 35 26 C42 26 47 30 50 36 C53 30 58 26 65 26 C72 26 80 31 80 42 C80 57 65 69 50 81 Z",
				{"c1": LIME, "c2": LEAF, "mat": GLASS, "bevel": 13.0, "line": 2.2, "reach": 6.0, "glow": Color(0.3, 1.0, 0.4, 0.6)})
		stroke("M61 35 L48 47 L56 56 L45 69", 1.7, {"c1": Color(0.02, 0.2, 0.08)}, 1)
		stroke("M50 36 L58 45 M45 53 L56 49 M48 63 L57 65", 1.5, {"c1": BONE_C, "line": 1.0}, 1)

	func _p_vanish() -> void:   # (an imp that is only an outline any more)
		var line: PackedVector2Array = trace(IMP, 6)[0]
		line.append(line[0])
		var dashes := []
		var dash := PackedVector2Array()
		var run := 0.0
		for i in line.size() - 1:
			var steps := maxi(ceili(line[i].distance_to(line[i + 1]) / 1.6), 1)
			for s in steps:
				var p := line[i].lerp(line[i + 1], float(s) / steps)
				if fmod(run, 10.4) < 5.6:
					dash.append(p)
				elif dash.size() > 1:
					dashes.append(PackedVector2Array([dash[0], dash[dash.size() / 2], dash[dash.size() - 1]]))
					dash = PackedVector2Array()
				run += line[i].distance_to(line[i + 1]) / steps
		xf = Transform2D(0.0, Vector2(1.12, 1.12), 0.0, Vector2(-6, -3))
		poly(IMP, {"c1": Color(0.6, 0.35, 0.95, 0.42), "c2": Color(0.35, 0.12, 0.6, 0.1), "mat": GLOW, "bevel": 10.0}, 6)
		stroke(dashes, 2.3, {"c1": Color(0.93, 0.82, 1.0), "c2": Color(0.7, 0.45, 1.0), "mat": GLOW, "line": 1.6})
		poly("M36 46 L47 53 C46 59 37 58 36 46 Z M64 46 L53 53 C54 59 63 58 64 46 Z", {"c1": Color.WHITE, "c2": Color(0.85, 0.6, 1.0), "mat": GLOW, "bevel": 3.0, "line": 1.2}, 5)
