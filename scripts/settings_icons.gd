# The signs in the list of Settings & Controls (settings_screen.gd), drawn as the skill icons are (hud_skill_icon.gd), without
# their frames. The two teams' own are the Tutorial's.
#   add_child(SettingsIcons.make("graphics"))
extends "res://scripts/tutorial_clips.gd".Glyph

const STEEL := Color(0.62, 0.66, 0.78)
const STEEL2 := Color(0.24, 0.26, 0.36)
const Clips = preload("res://scripts/tutorial_clips.gd")


static func make(page: String) -> Control:
	if page in ["angel", "demon"]:
		return Clips.icon("team_" + page)
	var g := new()
	g.set_skill("page_" + page, "angel")
	var live := Clips.Live.new()
	live.show_picture(g)
	return live


func _frame() -> void:
	pass


# A screen with a sunrise on it.
func _g_page_graphics() -> void:
	_gold("M43 68 L57 68 L60 82 L40 82 Z")
	stroke("M30 84 L70 84", 4.0, {"c1": GOLD, "c2": GOLD2, "mat": METAL, "line": 2.0}, 1)
	poly("M10 18 L90 18 L90 70 L10 70 Z", {"c1": GOLD, "c2": GOLD2, "mat": METAL, "bevel": 5.0, "line": 2.4}, 1)
	poly("M17 25 L83 25 L83 63 L17 63 Z", {"c1": Color(0.3, 0.5, 0.9), "c2": Color(0.08, 0.13, 0.36), "mat": GLASS, "bevel": 5.0, "line": 1.8}, 1)
	poly(ring(Vector2(50, 50), 10.0, -1.0, 28), {"c1": HOT, "c2": EMBER, "mat": GLOW, "bevel": 6.0, "reach": 8.0, "glow": Color(1.0, 0.7, 0.2, 0.8)})
	poly("M17 63 L17 53 C32 46 42 58 56 54 C66 51 74 48 83 53 L83 63 Z", {"c1": Color(0.4, 0.62, 0.3), "c2": Color(0.14, 0.3, 0.16), "bevel": 5.0, "line": 1.4}, 7)


# A trumpet's worth of noise out of a speaker.
func _g_page_sound() -> void:
	poly("M12 38 L30 38 L54 16 L54 84 L30 62 L12 62 Z", {"c1": GOLD, "c2": GOLD2, "mat": METAL, "bevel": 7.0, "line": 2.4}, 1)
	stroke("M64 36 Q72 50 64 64 M75 26 Q89 50 75 74", [1.0, 4.0, 1.0], {"c1": IVORY, "c2": GOLD, "mat": GLOW, "line": 1.8}, 9)


# A big A and a small one.
func _g_page_text() -> void:
	for a in [[Vector2(3, 6), 1.0], [Vector2(60, 47), 0.5]]:
		xf = Transform2D(0.0, Vector2(a[1], a[1]), 0.0, a[0])
		stroke("M8 78 L32 8 L56 78", 6.5, {"c1": IVORY, "c2": IVORY2, "line": 2.4}, 1)
		stroke("M18 55 L46 55", 5.0, {"c1": IVORY, "c2": IVORY2, "line": 1.6}, 1)
	xf = Transform2D.IDENTITY


# A mouse, and where it can go.
func _g_page_moving() -> void:
	for turn in 4:
		xf = Transform2D(turn * PI / 2.0, Vector2.ONE, 0.0, Vector2(50, 50))
		poly("M0 -47 L10 -35 L-10 -35 Z", {"c1": GOLD, "c2": GOLD2, "mat": METAL, "bevel": 4.0, "line": 2.0}, 1)
	xf = Transform2D.IDENTITY
	poly("M50 21 C64 21 69 31 69 45 L69 56 C69 70 62 79 50 79 C38 79 31 70 31 56 L31 45 C31 31 36 21 50 21 Z",
			{"c1": IVORY, "c2": IVORY2, "bevel": 11.0, "line": 2.4}, 8)
	stroke("M33 47 L67 47 M50 22 L50 47", 0.9, {"c1": Color(0.36, 0.26, 0.24)}, 1)
	stroke("M50 31 L50 39", 3.2, {"c1": EMBER, "c2": EMBER2, "mat": GLOW, "line": 1.4}, 1)


# A door that stands open a little.
func _g_page_both() -> void:
	poly("M18 92 L18 40 C18 20 32 8 50 8 C68 8 82 20 82 40 L82 92 Z", {"c1": GOLD, "c2": GOLD2, "mat": METAL, "bevel": 5.0, "line": 2.4}, 1)
	poly("M27 92 L27 41 C27 26 37 17 50 17 C63 17 73 26 73 41 L73 92 Z", {"c1": Color(1.0, 0.72, 0.3), "c2": Color(0.62, 0.2, 0.08), "bevel": 3.0, "line": 1.6}, 1)
	poly("M27 92 L27 41 C27 27 36 19 47 17 C57 21 63 30 63 43 L63 96 Z", {"c1": Color(0.72, 0.45, 0.25), "c2": Color(0.36, 0.18, 0.1), "bevel": 5.0, "line": 2.0}, 1)
	stroke("M39 25 L39 90 M51 24 L51 92", 0.9, {"c1": Color(0.24, 0.12, 0.08)}, 1)
	poly(ring(Vector2(56, 60), 4.6, -1.0, 20), {"c1": GOLD, "c2": GOLD2, "mat": METAL, "bevel": 3.0, "line": 1.6})


# Two talking: one of each.
func _g_page_online() -> void:
	poly("M34 12 C52 12 62 22 62 35 C62 48 51 57 35 57 C31 57 28 56 25 55 L11 63 L15 49 C9 45 6 41 6 35 C6 22 17 12 34 12 Z",
			{"c1": IVORY, "c2": IVORY2, "bevel": 7.0, "line": 2.2}, 8)
	stroke([ring(Vector2(34, 34), 14.0, 5.0, 32, 0.0, TAU - 0.001)], 2.8, {"c1": GOLD, "c2": GOLD2, "mat": METAL, "line": 1.4})
	poly("M66 42 C83 42 94 51 94 64 C94 70 91 75 86 79 L90 92 L76 85 C73 86 70 86 66 86 C49 86 38 77 38 64 C38 51 49 42 66 42 Z",
			{"c1": Color(0.95, 0.4, 0.2), "c2": Color(0.5, 0.06, 0.06), "bevel": 7.0, "line": 2.2}, 8)
	for m in [false, true]:
		xf = Transform2D(0, Vector2(-1 if m else 1, 1), 0, Vector2(132 if m else 0, 0))
		stroke("M60 76 C52 72 50 62 55 53", [4.4, 3.4, 0.6], {"c1": BONE_C, "c2": BONE2, "mat": BONE, "line": 1.5}, 7)
	xf = Transform2D.IDENTITY


# A hammer over a block.
func _g_page_creative() -> void:
	poly("M14 62 L50 50 L86 62 L50 75 Z", {"c1": Color(0.62, 0.72, 0.5), "c2": Color(0.4, 0.52, 0.34), "bevel": 2.0, "line": 2.0}, 1)
	poly("M14 62 L50 75 L50 95 L14 82 Z", {"c1": STEEL, "c2": STEEL2, "bevel": 3.0, "line": 2.0}, 1)
	poly("M86 62 L50 75 L50 95 L86 82 Z", {"c1": Color(0.42, 0.45, 0.58), "c2": Color(0.16, 0.17, 0.26), "bevel": 3.0, "line": 2.0}, 1)
	_at(Vector2(53, 36), 0.96, 0.7)
	stroke("M0 -8 L0 34", 4.4, {"c1": Color(0.75, 0.48, 0.26), "c2": Color(0.4, 0.2, 0.1), "line": 2.0}, 1)
	poly("M-24 -23 L18 -23 C24 -23 27 -18 28 -10 L14 -10 L14 -6 L-24 -6 Z", {"c1": GOLD, "c2": GOLD2, "mat": METAL, "bevel": 5.0, "line": 2.2}, 6)
	xf = Transform2D.IDENTITY
