# One skill's icon (Ted, Dec 20: "I'd rather identify an icon for each Skill for each team"), drawn by hud_relief.gd: an
# angel's sits in a scalloped gold medal on blue enamel, a demon's in a horned iron shield on dark red, so the team shows
# from the frame's shape alone. "melee" is the angels' F. **A new skill needs a `_g_<id>` here** (test_hud_relics says so).
#   var ic := SkillIcon.new(); ic.set_skill("dash", "angel"); ic.size = Vector2(72, 72)
#   ic.show_as(SkillIcon.COOLING, left, whole)   # or READY, POOR (Hatred, cost), LOCKED (seconds), OFF, ON
# On the play screen: hud_relics.gd. In the lobby's pickers and at the shrine, as textures: skill_pictures.gd.
extends "res://scripts/hud_relief.gd"

const FONT := preload("res://assets/fonts/Inter-SemiBold.otf")
const IVORY := Color(1.0, 0.97, 0.88)
const IVORY2 := Color(0.84, 0.76, 0.62)
const GOLD := Color(1.0, 0.83, 0.38)
const GOLD2 := Color(0.8, 0.5, 0.15)
const NAVY := Color(0.05, 0.09, 0.24)
const EMBER := Color(1.0, 0.76, 0.26)
const EMBER2 := Color(0.95, 0.24, 0.07)
const HOT := Color(1.0, 0.95, 0.6)
const BONE_C := Color(0.97, 0.9, 0.76)
const BONE2 := Color(0.72, 0.56, 0.42)
const PITCH := Color(0.1, 0.02, 0.04)
const VIOLET := Color(0.78, 0.5, 1.0)
enum { READY, COOLING, POOR, LOCKED, OFF, ON }
const SWEEP_STEPS := 180.0     # how finely the cooling-down shade moves (each step is one redraw)
const ANGELS := ["dash", "cherub", "vacuum", "leap", "scripture", "word", "kick", "neutralize", "hover", "chains", "stomp", "melee"]
const DEMONS := ["fly", "minion", "teleport", "fire", "fear", "pour", "powder", "hound", "guise", "possess"]
const SHIELD := "M9 3 C13 14 25 18 50 18 C75 18 87 14 91 3 C98 20 95 34 92 48 C88 72 70 89 50 99 C30 89 12 72 8 48 C5 34 2 20 9 3 Z"
const SHIELD_IN := "M15 20 C24 24 36 25 50 25 C64 25 76 24 85 20 C88 30 87 38 85 47 C81 68 67 82 50 91 C33 82 19 68 15 47 C13 38 12 30 15 20 Z"
const WING := "M0 0 C2 -15 14 -25 34 -27 C32 -23 30 -20 27 -18 C30 -17 32 -17 34 -17 C31 -11 27 -9 22 -8 C25 -7 26 -7 28 -7 C24 0 18 2 13 2 C8 5 2 5 0 0 Z"
const BATWING := "M0 0 C5 -16 17 -27 35 -31 C32 -23 34 -16 39 -8 C31 -11 25 -7 23 1 C18 -5 12 -3 8 7 C6 3 3 1 0 0 Z"
const CLOUD := "M24 76 C16 76 16 65 25 65 C26 56 38 55 41 61 C45 53 58 53 60 61 C64 55 74 58 74 65 C84 65 84 76 76 76 Z"

var id := ""
var angel := true
var _glyph_layers := 0
var _cool := -1
var _low := -1
var _lock_at := 0          # layers from here on are the Vacuum lock's: drawn only while it is on
var _as := ""
var _text := ""
var _cost := ""
var _over: Control


func _init() -> void:
	super()
	view = Rect2(-3, -3, 106, 106)
	_over = Control.new()
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	add_child(_over)


static func star(c: Vector2, r: float, points := 4, inner := 0.3, turn := 0.0) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in points * 2:
		var a := -PI / 2.0 + turn + PI * i / points
		o.append(c + Vector2.from_angle(a) * (r if i % 2 == 0 else r * inner))
	return o


func _at(pos: Vector2, scale := 1.0, turn := 0.0, mirror := false) -> void:
	xf = Transform2D(turn, Vector2(-scale if mirror else scale, scale), 0.0, pos)


# ("" is an empty slot of `team`: the frame alone, dimmed)
func set_skill(which: String, team := "") -> void:
	var for_angel: bool = team == "angel" if team != "" else not which in DEMONS
	if which == id and for_angel == angel and layer_count() > 0:
		return
	id = which
	angel = for_angel
	clear()
	_as = ""
	_frame()
	if which != "" and has_method("_g_" + which):
		call("_g_" + which)
	xf = Transform2D.IDENTITY
	_glyph_layers = layer_count()
	# On top: the cooling-down shade, the not-enough-Hatred shade, the Vacuum lock.
	var inside = ring(Vector2(50, 50), 39.5) if angel else SHIELD_IN
	_cool = poly(inside, {"c1": Color(0, 0, 0, 0), "l1": Color(0.015, 0.01, 0.035, 0.72), "fill": FILL_CLOCK, "bevel": 0.01, "mat": FLAT})
	_low = poly(inside, {"c1": Color(0.02, 0.0, 0.01, 0.6), "l1": Color(0, 0, 0, 0), "fill": FILL_UP, "bevel": 0.01, "mat": FLAT})
	_lock_at = layer_count()
	for arm in 3:
		var l := PackedVector2Array()
		for i in 16:
			var t := i / 15.0
			l.append(Vector2(50, 52) + Vector2.from_angle(arm * TAU / 3.0 + 0.5 + t * 2.7) * lerpf(37.0, 15.0, t))
		stroke([l], [0.4, 3.4, 1.0], {"c1": Color(0.93, 0.84, 1.0), "c2": Color(0.7, 0.42, 1.0), "mat": GLOW, "line": 1.5})
	stroke("M41 50 L41 43 C41 32 59 32 59 43 L59 50", 3.0, {"c1": Color(0.95, 0.9, 1.0), "c2": Color(0.7, 0.62, 0.85), "mat": METAL, "line": 1.8}, 8)
	poly("M35 49 L65 49 L65 71 L35 71 Z", {"c1": Color(0.88, 0.78, 1.0), "c2": Color(0.5, 0.3, 0.8), "mat": METAL, "bevel": 4.0, "line": 1.8})
	show_as(READY)


func _frame() -> void:
	if angel:
		var o := PackedVector2Array()
		for i in 112:
			var a := TAU * i / 112.0
			o.append(Vector2(50, 50) + Vector2.from_angle(a - PI / 2.0) * (46.0 + 2.2 * cos(a * 8.0)))
		poly([o], {"c1": GOLD, "c2": GOLD2, "mat": METAL, "bevel": 5.0, "line": 2.0})
		poly(ring(Vector2(50, 50), 39.5), {"c1": Color(0.2, 0.42, 0.78), "c2": Color(0.05, 0.12, 0.34), "bevel": 5.0, "mat": GLASS, "line": 1.6})
	else:
		poly(SHIELD, {"c1": Color(0.6, 0.47, 0.47), "c2": Color(0.3, 0.14, 0.15), "mat": METAL, "bevel": 6.0, "line": 2.0}, 7)
		poly(SHIELD_IN, {"c1": Color(0.42, 0.06, 0.08), "c2": Color(0.12, 0.015, 0.05), "bevel": 5.0, "mat": GLASS, "line": 1.8}, 7)


# ---- angels: ivory and gold ----

func _ivory(shape, o := {}) -> int:
	return poly(shape, {"c1": IVORY, "c2": IVORY2, "bevel": 4.0, "line": 1.8}.merged(o, true), 6)


func _gold(shape, o := {}) -> int:
	return poly(shape, {"c1": GOLD, "c2": GOLD2, "mat": METAL, "bevel": 4.0, "line": 1.8}.merged(o, true), 6)


func _g_dash() -> void:
	stroke("M14 41 L40 41 M11 53 L38 53 M17 65 L40 65", [0.2, 2.8], {"c1": GOLD, "line": 1.2, "mat": GLOW}, 1)
	_at(Vector2(40, 37), 0.92, 0.0, true)
	_ivory(WING, {"bevel": 3.0})
	xf = Transform2D.IDENTITY
	_ivory("M42 33 L62 33 L62 71 L42 71 Z", {"line": 1.6})
	for f in [[36.0, 70.0], [46.6, 73.5], [57.2, 72.5], [67.4, 68.0]]:
		stroke("M52 %f L%f %f" % [f[0], f[1], f[0]], 5.3, {"c1": IVORY, "c2": IVORY2, "line": 1.5}, 1)
	stroke("M46 67 Q56 66 62 53", [6.0, 4.8], {"c1": IVORY, "c2": Color(0.95, 0.86, 0.72), "line": 1.5}, 6)
	_gold("M34 31 L44 30 L44 74 L34 73 Z")


func _g_cherub() -> void:
	_at(Vector2(60, 54), 0.86)
	_ivory(WING, {"bevel": 3.0})
	_at(Vector2(40, 54), 0.86, 0.0, true)
	_ivory(WING, {"bevel": 3.0})
	xf = Transform2D.IDENTITY
	stroke([ring(Vector2(50, 22), 12.5, 4.0, 24), ], 2.2, {"c1": GOLD, "c2": GOLD, "mat": GLOW, "line": 1.4})
	stroke("M38 22 L38.2 23", 2.2, {"c1": GOLD, "mat": GLOW}, 1)
	poly(ring(Vector2(50, 47), 17.0, 16.0), {"c1": Color(1.0, 0.87, 0.74), "c2": Color(0.93, 0.66, 0.52), "bevel": 10.0, "line": 1.8})
	stroke("M35 42 C35 30 45 29 50 34 C55 28 66 31 65 42", [3.6, 4.6, 3.6], {"c1": GOLD, "c2": GOLD2, "line": 1.0}, 7)
	stroke("M40.5 47 Q43.5 44 46.5 47 M53.5 47 Q56.5 44 59.5 47", 1.5, {"c1": NAVY}, 4)
	poly([ring(Vector2(39.5, 52.5), 3.0, 2.2, 12), ring(Vector2(60.5, 52.5), 3.0, 2.2, 12)], {"c1": Color(1.0, 0.45, 0.4, 0.7), "mat": GLOW, "bevel": 9.0})
	stroke("M50 57 L68 73", [2.4, 3.4], {"c1": GOLD, "c2": GOLD2, "mat": METAL, "line": 1.7}, 1)
	_gold("M64 74 L70 67 C74 69 78 67 82 64 C81 73 75 82 65 85 C68 81 68 77 64 74 Z", {"bevel": 3.0})


func _g_vacuum() -> void:
	for arm in 3:
		var l := PackedVector2Array()
		for i in 22:
			var t := i / 21.0
			l.append(Vector2(50, 50) + Vector2.from_angle(arm * TAU / 3.0 + t * 4.6) * lerpf(35.0, 7.0, pow(t, 0.8)))
		stroke([l], [0.4, 4.6, 5.2, 2.4], {"c1": Color(0.95, 0.9, 1.0), "c2": Color(0.7, 0.52, 1.0), "line": 1.7})
	poly(ring(Vector2(50, 50), 8.5, -1, 18), {"c1": Color(0.8, 0.62, 1.0), "bevel": 7.0, "mat": GLOW, "line": 1.5, "reach": 8.0, "glow": Color(0.75, 0.5, 1.0, 0.8)})


func _g_leap() -> void:
	_at(Vector2(55, 62), 0.98, -0.28)
	_ivory(WING, {"bevel": 3.0})
	_at(Vector2(45, 62), 0.98, 0.28, true)
	_ivory(WING, {"bevel": 3.0})
	xf = Transform2D.IDENTITY
	_gold("M50 14 L65 33 L56 32 L55 62 L45 62 L44 32 L35 33 Z")
	xf = Transform2D(0.0, Vector2(0.92, 0.92), 0.0, Vector2(4, 11))
	_ivory(CLOUD, {"c1": Color(1, 1, 1), "c2": Color(0.7, 0.82, 0.98), "bevel": 7.0})


func _g_stomp() -> void:
	xf = Transform2D(0.0, Vector2(0.86, 0.86), 0.0, Vector2(7, -26))
	_ivory(CLOUD, {"c1": Color(1, 1, 1), "c2": Color(0.7, 0.82, 0.98), "bevel": 7.0})
	xf = Transform2D.IDENTITY
	_gold("M42 38 L58 38 L58 54 L69 53 L50 77 L31 53 L42 54 Z")
	stroke("M16 63 Q20 76 33 81 M84 63 Q80 76 67 81", [0.8, 3.0, 0.8], {"c1": IVORY, "line": 1.5, "mat": GLOW}, 6)
	stroke("M36 87 L64 87", [0.6, 2.8, 0.6], {"c1": IVORY, "line": 1.2, "mat": GLOW}, 6)


func _g_scripture() -> void:
	stroke("M50 41 L50 15 M43 41 L33 18 M57 41 L67 18 M37 43 L20 29 M63 43 L80 29", [3.6, 1.0], {"c1": GOLD, "mat": GLOW, "line": 1.3}, 1)
	_gold("M50 50 C41 42 28 41 15 44 L15 74 C28 71 41 73 50 80 C59 73 72 71 85 74 L85 44 C72 41 59 42 50 50 Z", {"bevel": 3.0})
	_ivory("M49 49 C41 41 30 39 20 41 L20 69 C30 67 41 69 49 75 Z", {"bevel": 5.0, "line": 1.0})
	_ivory("M51 49 C59 41 70 39 80 41 L80 69 C70 67 59 69 51 75 Z", {"bevel": 5.0, "line": 1.0})
	stroke("M26 48 Q36 47 43 52 M26 55 Q36 54 43 59 M26 62 Q36 61 43 66 M74 48 Q64 47 57 52 M74 55 Q64 54 57 59 M74 62 Q64 61 57 66", 1.2, {"c1": Color(0.42, 0.3, 0.2)}, 3)


func _g_word() -> void:
	_ivory("M50 17 C70 17 83 29 83 44 C83 59 70 70 53 70 C47 78 37 83 27 84 C32 78 34 73 34 67 C23 63 17 54 17 44 C17 29 30 17 50 17 Z", {"bevel": 7.0})
	stroke("M50 28 L50 47", [6.6, 2.8], {"c1": GOLD, "c2": GOLD2, "mat": METAL, "line": 2.0}, 1)
	poly(ring(Vector2(50, 58.5), 4.6, -1, 16), {"c1": GOLD, "c2": GOLD2, "mat": METAL, "line": 2.0})
	stroke("M35 36 Q30 44 35 52 M65 36 Q70 44 65 52", [1.0, 2.2, 1.0], {"c1": Color(0.2, 0.36, 0.68)}, 5)


func _g_kick() -> void:
	poly(star(Vector2(72, 38), 20.0, 8, 0.45, 0.2), {"c1": Color(1.0, 0.95, 0.65), "c2": GOLD, "mat": GLOW, "bevel": 10.0, "line": 1.7})
	_at(Vector2(4, 22), 0.94, -0.3)
	_ivory("M22 18 L44 16 C44 30 45 38 49 43 C58 46 70 48 75 55 C78 60 78 64 77 68 L24 68 C20 56 21 34 22 18 Z", {"bevel": 7.0})
	stroke("M24 70 L78 70", 3.6, {"c1": GOLD, "c2": GOLD2, "mat": METAL, "line": 1.6}, 1)
	stroke("M21 20 L46 18", 4.2, {"c1": GOLD, "c2": GOLD2, "mat": METAL, "line": 1.6}, 1)
	stroke("M48 47 L42 52 M55 50 L49 56 M62 52 L57 58", 1.5, {"c1": GOLD2}, 1)


func _g_neutralize() -> void:
	# (a great drop of holy water closing over a little horned flame)
	stroke("M20 40 Q15 54 22 67 M80 40 Q85 54 78 67", [0.6, 3.0, 0.6], {"c1": GOLD, "mat": GLOW, "line": 1.4}, 7)
	poly("M50 12 C56 29 74 41 74 60 C74 75 63 85 50 85 C37 85 26 75 26 60 C26 41 44 29 50 12 Z", {"c1": Color(0.9, 0.98, 1.0), "c2": Color(0.36, 0.68, 0.98), "bevel": 13.0, "mat": GLASS, "line": 2.0}, 9)
	poly("M50 78 C39 77 35 69 39 60 C40 55 38 49 33 44 C42 45 46 49 47 53 C49 50 50 46 50 41 C50 46 51 50 53 53 C54 49 58 45 67 44 C62 49 60 55 61 60 C65 69 61 77 50 78 Z", {"c1": Color(1.0, 0.45, 0.12), "c2": Color(0.8, 0.06, 0.08), "mat": GLOW, "bevel": 9.0, "line": 1.7}, 5)
	poly("M50 74 C45 73 44 68 50 60 C56 68 55 73 50 74 Z", {"c1": HOT, "c2": Color(1.0, 0.8, 0.3), "mat": GLOW, "bevel": 6.0}, 5)
	stroke("M35 53 Q32 60 35 68", [0.8, 2.4, 0.8], {"c1": Color(1, 1, 1, 0.9), "mat": GLOW}, 6)


# (two small wings beating hard over a pair of bare feet that have left the ground)
func _g_hover() -> void:
	_at(Vector2(57, 47), 0.9, -0.5)
	_ivory(WING, {"bevel": 3.0})
	_at(Vector2(43, 47), 0.9, 0.5, true)
	_ivory(WING, {"bevel": 3.0})
	xf = Transform2D.IDENTITY
	stroke("M14 43 Q11 54 17 63 M24 50 Q21 58 25 65 M86 43 Q89 54 83 63 M76 50 Q79 58 75 65", [0.8, 2.6, 0.8], {"c1": GOLD, "mat": GLOW, "line": 1.2}, 6)
	stroke([ring(Vector2(50, 20), 11.0, 3.6, 24), ], 2.2, {"c1": GOLD, "c2": GOLD, "mat": GLOW, "line": 1.4})
	_ivory("M40 34 C41 29 59 29 60 34 L64 62 C60 66 40 66 36 62 Z", {"bevel": 6.0})
	stroke("M44 64 L40 78 L33 81", [5.0, 4.6, 3.6], {"c1": Color(1.0, 0.87, 0.74), "c2": Color(0.93, 0.66, 0.52), "line": 1.5}, 3)
	stroke("M56 64 L61 74 L56 84", [5.0, 4.6, 3.6], {"c1": Color(1.0, 0.87, 0.74), "c2": Color(0.93, 0.66, 0.52), "line": 1.5}, 3)


# (three chains standing up out of a glowing crack in the ground, the middle one with its cuff open)
func _g_chains() -> void:
	stroke("M14 79 Q32 74 50 79 Q68 84 86 78", [1.0, 6.0, 1.0], {"c1": GOLD, "mat": GLOW, "line": 1.6}, 6)
	for way: Array in [[Vector2(28, 76), Vector2(20, 52), Vector2(34, 34), 5], [Vector2(72, 76), Vector2(80, 52), Vector2(66, 34), 5], [Vector2(50, 77), Vector2(46, 54), Vector2(50, 40), 4]]:
		for i in int(way[3]):
			var k := (i + 0.5) / int(way[3])
			var at: Vector2 = (way[0] as Vector2).bezier_interpolate(way[1], way[1], way[2], k)
			var on: Vector2 = (way[0] as Vector2).bezier_interpolate(way[1], way[1], way[2], k + 0.05) - at
			var turn := on.angle() + PI * 0.5
			var link := PackedVector2Array()
			for j in 17:
				link.append(at + Vector2(cos(TAU * j / 16.0) * (4.6 if i % 2 == 0 else 2.2), sin(TAU * j / 16.0) * 6.2).rotated(turn))
			stroke([link], 2.6, {"c1": GOLD, "c2": GOLD2, "mat": METAL, "line": 1.5})
	var cuff := PackedVector2Array()
	for j in 15:
		cuff.append(Vector2(50, 26) + Vector2.from_angle(PI * 0.5 + 0.5 + (TAU - 1.9) * j / 14.0) * 12.5)
	stroke([cuff], 5.0, {"c1": IVORY, "c2": GOLD2, "mat": METAL, "line": 1.8})


# (a fist from the front, in a burst: not the dash's, which flies sideways with a wing)
func _g_melee() -> void:
	poly(star(Vector2(50, 50), 37.0, 9, 0.62, 0.1), {"c1": Color(1.0, 0.95, 0.65), "c2": GOLD2, "mat": GLOW, "bevel": 12.0, "line": 1.8})
	_ivory("M31 42 C31 36 69 36 69 42 L70 60 C69 70 62 74 50 74 C38 74 31 70 30 60 Z", {"bevel": 9.0, "line": 2.2})
	for x in [35.0, 45.0, 55.0, 65.0]:
		stroke("M%f 38 L%f 51" % [x, x], 5.6, {"c1": IVORY, "c2": IVORY2, "line": 1.6}, 1)
	stroke("M33 61 Q46 66 61 59", [5.6, 4.6], {"c1": IVORY, "c2": Color(0.92, 0.83, 0.68), "line": 1.7}, 6)


# ---- demons: ember, bone and pitch ----

func _ember(shape, o := {}) -> int:
	return poly(shape, {"c1": EMBER, "c2": EMBER2, "bevel": 5.0, "line": 1.8}.merged(o, true), 6)


func _bone(shape, o := {}) -> int:
	return poly(shape, {"c1": BONE_C, "c2": BONE2, "bevel": 6.0, "line": 1.8}.merged(o, true), 6)


const IMP := "M50 74 C39 72 33 63 32 53 L21 47 L32 44 C33 36 31 28 25 21 C37 23 43 30 45 36 L55 36 C57 30 63 23 75 21 C69 28 67 36 68 44 L79 47 L68 53 C67 63 61 72 50 74 Z"


func _g_fly() -> void:
	stroke("M38 84 L38 70 M50 90 L50 72 M62 84 L62 70", [0.3, 3.4], {"c1": HOT, "c2": EMBER, "mat": GLOW, "line": 1.4}, 1)
	_at(Vector2(52, 54), 0.98)
	_ember(BATWING, {"bevel": 4.0})
	stroke("M2 -2 L33 -29 M4 -1 L35 -11 M4 0 L22 -1", [1.6, 0.8], {"c1": Color(0.45, 0.07, 0.04)}, 1)
	_at(Vector2(48, 54), 0.98, 0.0, true)
	_ember(BATWING, {"bevel": 4.0})
	stroke("M2 -2 L33 -29 M4 -1 L35 -11 M4 0 L22 -1", [1.6, 0.8], {"c1": Color(0.45, 0.07, 0.04)}, 1)
	xf = Transform2D(0.0, Vector2(0.44, 0.44), 0.0, Vector2(28, 28))
	_bone(IMP, {"bevel": 12.0})
	xf = Transform2D.IDENTITY


func _imp_face(o: Vector2, s: float, eyes: Color) -> void:
	xf = Transform2D(0.0, Vector2(s, s), 0.0, o)
	poly("M37 47 L47 53 C46 58 38 57 37 47 Z M63 47 L53 53 C54 58 62 57 63 47 Z", {"c1": eyes, "mat": GLOW, "bevel": 3.0, "line": 1.0}, 5)
	stroke("M41 63 Q50 69 59 63", [0.8, 2.0, 0.8], {"c1": PITCH}, 6)


func _g_minion() -> void:
	xf = Transform2D(0.0, Vector2(0.72, 0.72), 0.0, Vector2(26, 13))
	poly(IMP, {"c1": Color(0.75, 0.18, 0.12), "c2": Color(0.36, 0.05, 0.08), "bevel": 9.0, "line": 1.6}, 6)
	_imp_face(Vector2(26, 13), 0.72, Color(0.98, 0.55, 0.25))
	xf = Transform2D(0.0, Vector2(0.84, 0.84), 0.0, Vector2(-4, 18))
	_ember(IMP, {"bevel": 9.0, "line": 2.2})
	_imp_face(Vector2(-4, 18), 0.84, Color(1, 1, 0.85))
	xf = Transform2D.IDENTITY


func _g_teleport() -> void:
	var a := Vector2(33, 68)
	var b := Vector2(66, 39)
	poly(ring(a, 17, 8.5, 26), {"c1": PITCH, "bevel": 2.0, "mat": GLOW, "line": 4.5, "reach": 6.0, "glow": Color(0.9, 0.3, 1.0, 0.9)})
	stroke([ring(a, 17, 8.5, 26, -0.2, TAU - 0.21)], 2.8, {"c1": Color(0.96, 0.62, 1.0), "c2": Color(0.75, 0.25, 0.95), "mat": GLOW})
	stroke("M34 68 C30 50 40 47 45 54", [4.4, 3.0, 0.8], {"c1": EMBER, "c2": EMBER2, "line": 1.6}, 8)
	poly(ring(b, 17, 8.5, 26), {"c1": PITCH, "bevel": 2.0, "mat": GLOW, "line": 4.5, "reach": 6.0, "glow": Color(0.9, 0.3, 1.0, 0.9)})
	stroke([ring(b, 17, 8.5, 26, -0.2, TAU - 0.21)], 2.8, {"c1": Color(0.96, 0.62, 1.0), "c2": Color(0.75, 0.25, 0.95), "mat": GLOW})
	stroke("M66 40 L66 27", 3.8, {"c1": EMBER, "c2": EMBER2, "line": 1.6}, 8)
	_ember("M66 14 C70 21 77 24 80 32 C73 30 69 31 66 34 C63 31 59 30 52 32 C55 24 62 21 66 14 Z", {"bevel": 5.0})


func _g_fire() -> void:
	_ember("M21 62 C21 46 36 40 43 27 C45 34 48 37 52 35 C60 30 62 25 75 24 C70 31 70 36 72 41 C76 41 78 39 81 36 C78 52 68 57 65 67 C61 80 50 86 40 84 C28 83 21 73 21 62 Z", {"bevel": 12.0, "mat": GLOW, "c1": Color(1.0, 0.62, 0.16), "c2": Color(0.93, 0.18, 0.05), "line": 2.0})
	poly("M28 65 C28 54 41 49 46 41 C49 48 53 48 58 44 C58 54 56 60 55 68 C52 77 46 79 41 78 C33 78 28 72 28 65 Z", {"c1": Color(1.0, 0.86, 0.3), "c2": Color(1.0, 0.6, 0.12), "bevel": 10.0, "mat": GLOW}, 6)
	poly(ring(Vector2(40.5, 66), 8.0, -1, 18), {"c1": Color(1, 1, 0.85), "bevel": 6.0, "mat": GLOW})


func _g_fear() -> void:
	stroke("M22 36 Q16 50 22 64 M78 36 Q84 50 78 64", [0.8, 3.2, 0.8], {"c1": Color(0.86, 0.42, 1.0), "mat": GLOW, "line": 1.4}, 7)
	_bone("M40 36 C30 36 24 30 24 20 C31 26 40 26 46 32 Z M60 36 C70 36 76 30 76 20 C69 26 60 26 54 32 Z", {"bevel": 4.0, "c1": Color(0.95, 0.4, 0.2), "c2": Color(0.6, 0.12, 0.1)})
	_bone("M50 28 C65 28 73 36 71 49 C70 63 63 84 50 86 C37 84 30 63 29 49 C27 35 35 26 50 26 Z", {"bevel": 10.0})
	poly("M34 47 C37 38 46 41 46 50 C43 56 35 55 34 47 Z M66 47 C63 38 54 41 54 50 C57 56 65 55 66 47 Z", {"c1": Color(0.3, 0.03, 0.12), "c2": PITCH, "mat": GLOW, "bevel": 30.0}, 5)
	poly("M50 59 C57 58 60 64 58 71 C61 77 56 82 50 81 C44 82 39 77 42 71 C40 64 43 58 50 59 Z", {"c1": Color(0.3, 0.03, 0.12), "c2": PITCH, "mat": GLOW, "bevel": 30.0}, 6)
	stroke("M33 38 L43 34 M67 38 L57 34", [1.0, 2.2], {"c1": Color(0.4, 0.2, 0.18)}, 1)


# (an angel's smiling mask, its halo on a stick, held up before a horned head)
func _g_guise() -> void:
	_ember("M36 40 C27 34 24 24 28 12 C32 23 40 27 48 31 Z M70 36 C79 31 83 22 80 10 C75 20 68 24 60 28 Z", {"bevel": 4.0, "line": 1.6})
	poly("M36 34 C48 26 64 27 72 37 C79 47 76 66 66 76 C58 83 46 82 40 74 C31 62 29 44 36 34 Z", {"c1": Color(0.86, 0.24, 0.16), "c2": Color(0.42, 0.06, 0.08), "bevel": 9.0, "line": 1.8})
	poly(ring(Vector2(70, 46), 3.4, 2.4, 10), {"c1": HOT, "c2": EMBER2, "mat": GLOW, "line": 1.0}, 3)
	poly(ring(Vector2(40, 27), 20, 5.6, 26, 0.0), {"c1": Color(1.0, 0.95, 0.66), "c2": Color(0.93, 0.68, 0.2), "bevel": 3.0, "line": 1.6, "mat": GLOW})
	_bone("M22 42 C28 35 44 35 54 42 C58 54 54 71 45 80 C40 84 35 84 30 80 C22 71 18 55 22 42 Z", {"bevel": 8.0, "c1": Color(1.0, 0.97, 0.9), "c2": Color(0.9, 0.78, 0.62)})
	poly("M26 54 C29 50 34 51 36 55 C33 58 28 58 26 54 Z M42 55 C44 51 49 50 51 54 C49 58 45 58 42 55 Z", {"c1": PITCH, "c2": PITCH, "bevel": 1.0, "line": 0.0})
	stroke("M30 68 Q38 75 46 68", [1.2, 2.2, 1.2], {"c1": Color(0.62, 0.2, 0.16)}, 7)


# (a hound at full stretch, a mane of fire down its back, one horn)
func _g_hound() -> void:
	_ember("M30 46 C26 36 18 34 13 38 C17 30 27 29 32 34 C31 26 38 22 43 20 C41 26 45 30 49 31 C52 26 58 25 63 26 C59 30 60 35 63 38 L58 50 L34 54 Z", {"mat": GLOW, "c1": Color(1.0, 0.66, 0.18), "bevel": 5.0})
	var hide := {"c1": Color(0.66, 0.16, 0.11), "c2": Color(0.3, 0.04, 0.06), "line": 1.6}
	stroke("M33 58 L21 66 L13 76", [5.4, 3.6, 2.6], hide, 4)
	stroke("M37 59 L31 71 L20 80", [5.4, 3.8, 2.6], hide, 4)
	stroke("M27 54 C18 52 12 46 12 38", [3.6, 2.6, 1.6], {"c1": Color(0.62, 0.14, 0.1), "c2": Color(0.3, 0.04, 0.06), "line": 1.4}, 7)
	_bone("M25 53 C28 45 42 46 54 42 C61 40 65 33 71 31 L68 21 L77 29 L80 20 L83 31 L95 38 C97 41 95 45 91 45 L81 47 C78 54 70 61 61 61 C50 61 42 55 34 62 C28 65 23 60 25 53 Z", {"bevel": 6.0, "c1": Color(0.8, 0.22, 0.14), "c2": Color(0.36, 0.05, 0.07)})
	stroke("M66 57 L77 64 L88 62", [5.0, 3.6, 2.6], hide, 4)
	stroke("M61 59 L69 71 L80 74", [5.0, 3.6, 2.6], hide, 4)
	poly(ring(Vector2(79, 37), 2.4, 2.0, 10), {"c1": HOT, "c2": EMBER2, "mat": GLOW, "line": 1.0}, 3)
	stroke("M83 44 L93 42", 1.4, {"c1": PITCH}, 1)


func _g_pour() -> void:
	poly(ring(Vector2(50, 77), 27, 8.5, 28), {"c1": Color(1.0, 0.66, 0.18), "c2": EMBER2, "bevel": 6.0, "line": 1.8, "mat": GLOW})
	stroke([ring(Vector2(50, 77), 15, 4.0, 22, 0.0, TAU - 0.01)], 1.2, {"c1": HOT, "mat": GLOW})
	_ember("M22 27 L78 27 C79 38 76 47 71 47 C66 47 67 38 62 38 C56 38 60 63 50 63 C41 63 44 41 38 41 C33 41 35 53 29 53 C23 53 22 40 22 27 Z", {"bevel": 6.0, "c1": Color(1.0, 0.7, 0.2), "mat": GLOW})
	poly("M50 66 C53 70 54 72 53 75 C51 77 49 77 47 75 C46 72 47 70 50 66 Z", {"c1": HOT, "mat": GLOW, "bevel": 4.0, "line": 1.0}, 4)
	stroke("M29 32 L70 32", 1.6, {"c1": HOT, "mat": GLOW}, 1)


func _g_powder() -> void:
	xf = Transform2D(0.0, Vector2(1.0, 1.0), 0.0, Vector2(0, 6))
	_bone(CLOUD, {"c1": Color(1.0, 0.94, 0.86), "c2": Color(0.8, 0.5, 0.46), "bevel": 9.0})
	xf = Transform2D.IDENTITY
	_bone("M27 71 C20 58 32 47 42 51 C47 42 62 43 64 52 C75 49 82 61 74 71 Z", {"c1": Color(1.0, 0.97, 0.9), "c2": Color(0.88, 0.62, 0.55), "bevel": 9.0, "line": 0.0})
	stroke("M36 61 Q50 72 64 61", [1.4, 2.6, 1.4], {"c1": PITCH}, 7)
	stroke("M39 65 L35 71 M50 68.5 L50 76 M61 65 L65 71", [2.0, 1.0], {"c1": PITCH}, 1)
	for s in [[Vector2(33, 37), 10.0], [Vector2(55, 34), 7.0], [Vector2(70, 40), 9.0]]:
		poly(star(s[0], s[1], 4, 0.28), {"c1": Color(1.0, 0.95, 0.6), "c2": EMBER, "mat": GLOW, "bevel": 4.0, "line": 1.6})


func _g_possess() -> void:
	_bone("M33 40 C29 36 26 31 27 24 C34 26 40 32 42 40 Z M67 40 C71 36 74 31 73 24 C66 26 60 32 58 40 Z", {"bevel": 4.0})
	poly("M27 38 L73 38 L71 80 L29 80 Z", {"c1": Color(0.78, 0.45, 0.2), "c2": Color(0.45, 0.2, 0.1), "bevel": 3.0, "line": 2.0}, 1)
	stroke("M29.5 52 L70.5 52 M30 66 L70 66", 0.9, {"c1": Color(0.24, 0.08, 0.04)}, 1)
	stroke("M27.5 41 L72.5 41 M29.5 77.5 L70.5 77.5 M31 41 L32.5 78 M69 41 L67.5 78", 3.0, {"c1": Color(0.9, 0.58, 0.28), "c2": Color(0.58, 0.28, 0.13), "line": 1.0}, 1)
	poly("M37 50 L48 56 C47 62 38 61 37 50 Z M63 50 L52 56 C53 62 62 61 63 50 Z", {"c1": Color(1.0, 0.95, 0.5), "c2": Color(1.0, 0.7, 0.15), "mat": GLOW, "bevel": 3.5, "line": 1.6, "reach": 6.0, "glow": Color(1.0, 0.5, 0.1, 0.8)}, 4)
	poly("M39 67 L43 70 L46.5 67 L50 70 L53.5 67 L57 70 L61 67 C58 75 42 75 39 67 Z", {"c1": Color(1.0, 0.8, 0.3), "mat": GLOW, "bevel": 3.0, "line": 1.2}, 4)


# ---- states ----

#   COOLING left, whole   the shade runs off clockwise from the top and the whole seconds count over it (Ted named both)
#   POOR    Hatred, cost  not enough: grey, filling back up from the bottom as Hatred comes, with what it costs
#   LOCKED  seconds       caught by a Vacuum Orb: violet, the vortex's arms wound over it, a lock and the seconds left
#   OFF                   can't be used this moment (stunned)      ON   working right now (flying)
# Called every frame: does nothing unless what it shows would change.
func show_as(kind: int, a := 0.0, b := 0.0) -> void:
	var step := 0
	var words := ""
	match kind:
		COOLING:
			step = ceili(clampf(a / maxf(b, 0.01), 0.0, 1.0) * SWEEP_STEPS)
			words = "%d" % ceili(a) if b >= 1.0 else ""   # (a swing's 0.6 s: a flicker of a 1)
		POOR:
			step = int(clampf(a / maxf(b, 0.01), 0.0, 1.0) * 60.0)
			words = "%d" % roundi(b) if b >= 1.0 else ""
		LOCKED:
			words = "%d" % ceili(a)
	var now := "%d %d %s" % [kind, step, words]
	if now == _as:
		return
	_as = now
	set_level(_cool, step / SWEEP_STEPS if kind == COOLING else 0.0)
	set_level(_low, step / 60.0 if kind == POOR else 1.0)
	shown_layers = -1 if kind == LOCKED else _lock_at
	var over := _glyph_layers
	match kind:
		COOLING: set_state(0.35, 1.0, 0.0, Color(1, 1, 1, 0), over)
		POOR: set_state(0.92, 0.95, 0.0, Color(1, 1, 1, 0), over)
		LOCKED: set_state(1.0, 0.8, 0.0, Color(0.42, 0.22, 0.75, 0.8), over)
		OFF: set_state(0.8, 0.55, 0.0, Color(1, 1, 1, 0), over)
		ON: set_state(0.0, 1.3, 0.06, Color(1, 1, 1, 0), over)
		_: set_state(0.0 if id != "" else 0.5, 1.0 if id != "" else 0.55, 0.0, Color(1, 1, 1, 0), over)
	_touch()
	_say(words if kind == COOLING else "", words if kind == POOR else "", words if kind == LOCKED else "")


func shows() -> int:
	return int(_as.get_slice(" ", 0))


var _small := ""
func _say(big: String, cost: String, small := "") -> void:
	if big != _text or cost != _cost or small != _small:
		_text = big
		_cost = cost
		_small = small
		stale = true
		_over.queue_redraw()


func _draw_over() -> void:
	var s := size.x
	if _text != "":
		_center(_text, Vector2(s * 0.5, s * 0.5), int(s * 0.45), Color.WHITE)
	if _small != "":
		_center(_small, Vector2(s * 0.5, s * 0.595), int(s * 0.2), Color(0.14, 0.04, 0.3), 0)
	if _cost != "":
		var fs := int(maxf(s * 0.24, 12))
		var w := FONT.get_string_size(_cost, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + s * 0.2
		var r := Rect2(s * 0.5 - w * 0.5, s * 0.72, w, fs * 1.18)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.01, 0.02, 0.96)
		sb.border_color = Color(1.0, 0.5, 0.12)
		sb.set_border_width_all(int(maxf(1.0, s * 0.02)))
		sb.set_corner_radius_all(int(fs * 0.5))
		_over.draw_style_box(sb, r)
		_center(_cost, r.get_center(), fs, Color(1.0, 0.78, 0.4), 0)


func _center(t: String, at: Vector2, fs: int, c: Color, outline := -1) -> void:
	var w := FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := at + Vector2(-w * 0.5, FONT.get_ascent(fs) * 0.5 - FONT.get_descent(fs) * 0.5 + fs * 0.02)
	var o := int(maxf(3, fs * 0.22)) if outline < 0 else outline
	if o > 0:
		_over.draw_string_outline(FONT, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, o, Color(0.02, 0.01, 0.04, 0.95))
	_over.draw_string(FONT, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
