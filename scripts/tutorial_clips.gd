# The Tutorial's cards: which little stage plays each one (tutorial_stage.gd) and the words under it, which are also the
# caption and what the voice says. In character, and only what the key does: the rest is for the players to find out
# (Ted, Dec 24). No numbers in them, so a tuned skill or a Custom rule can't make one wrong.
#   Clips.lines("leap") -> ["With this, you jump sky high.", ...]
#   Clips.groups("angel") -> [["Your first round", ["round_angel"]], ["Skills", [...]], ["Power-ups", [...]], ["", ["rest_angel"]]]
#   Clips.icon("leap") -> a Control that draws the card's icon sharp at any size
# The two first-round pages have four lines with an icon each ("icons") and the keys to begin with ("keys": [keybinds.gd
# action, what it does]). Every word of theirs is true in the round's code: look again when that changes.
extends RefCounted

const Skills = preload("res://scripts/skills.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const SkillPictures = preload("res://scripts/skill_pictures.gd")
const PowerUpPictures = preload("res://scripts/powerup_pictures.gd")
const SkillIcon = preload("res://scripts/hud_skill_icon.gd")
const HudRelics = preload("res://scripts/hud_relics.gd")
const Relief = preload("res://scripts/hud_relief.gd")

const VOICES := "res://assets/tutorial/voice/"
const VOICE_TIMES := VOICES + "lines.json"          # {"leap": [0.0, 2.7], ...}: when each sentence starts (seconds)

# "when": the small print beside the key.
const CLIPS := {
	# ---- the first round ----
	"round_angel": {"label": "How to Exorcise", "icons": ["goal_angel", "blessing", "feather", "catch_angel"],
		"keys": [["shoot", "throw"], ["melee", "hit up close"], ["run", "run"]],
		"lines": ["Something here is lying to you. Find every last demon before the clock runs out.",
			"Every throw costs a little Blessing. Go easy on the pumpkins, and it comes back by itself.",
			"Running costs breath. Run dry, and you're walking until some of it comes back.",
			"Keep hitting a demon until its health is gone. Then it joins us, and hunts its old friends."]},
	"round_demon": {"label": "How to Hide", "icons": ["goal_demon", "horn", "tail", "catch_demon"],
		"keys": [["shoot", "become what you aim at"], ["run", "run"]],
		"lines": ["Become a thing, and sit very, very still. One demon left when the clock runs out, and we win.",
			"Hatred pays for our nastiest tricks. It creeps back by itself, and being naughty helps.",
			"Even a barrel gets winded. Run dry, and you're walking until some breath comes back.",
			"Every hit takes some of your health. Lose it all, and you wake up an angel. Disgusting."]},
	# ---- angels ----
	"dash": {"lines": ["Fist first, and off you fly, any way you point.", "Anything wicked in the way gets punched."]},
	"cherub": {"lines": ["Toss a cherub, and let the little one keep watch.", "When a demon creeps close, it blows its horn with all its might."]},
	"vacuum": {"lines": ["Throw the orb, and heaven takes a very deep breath.", "Everything gets dragged in, hiding demons most of all."]},
	"leap": {"when": "in the air",
		"lines": ["With this, you jump sky high.", "Press the key in the air, and heaven comes down with you, hard, on every demon below."]},
	"scripture": {"lines": ["Throw the book at them.", "It chases the nearest demon, and lands with a pillar of holy light."]},
	"word": {"lines": ["Shout one holy word at a flying demon.", "It drops like a stone."]},
	"kick": {"lines": ["Too close, little demon.", "One holy boot, and away it goes, prop and all."]},
	"neutralize": {"lines": ["A pulse of holy light washes the Hatred right out of a demon. All of it.", "Then you'll need a moment to catch your breath."]},
	"chains": {"lines": ["Throw it down, and chains of light come up out of the ground.", "Every demon near drags its feet for a while."]},
	"hover": {"lines": ["Jump, and flap like you mean it.", "Those little wings won't get you far, but what a view."]},
	# ---- demons ----
	"fly": {"when": "hold it",
		"lines": ["Hold the key, and rise on pure Hatred.", "Let go, and you fall. Don't worry, it never hurts."]},
	"minion": {"when": "hold it to steer",
		"lines": ["Send out a decoy, and let the angels chase it.", "Hold the key, and it walks where you look."]},
	"teleport": {"lines": ["Look at a spot, press the key, and you're there.", "It eats most of your Hatred, but what a view."]},
	"fire": {"lines": ["Throw a ball of hellfire, and watch it spread.", "Angels in the flames stumble about, half blind."]},
	"fear": {"lines": ["Let out a hellish shriek.", "Angels nearby lose their heads, and run."]},
	"pour": {"lines": ["Liquid fire pours out wherever you run.", "An angel who steps in it loses every drop of Blessing."]},
	"powder": {"lines": ["Leave a little cloud of sparkles behind.", "The next angel to walk in sees nothing but white."]},
	"hound": {"lines": ["Down on all fours, and run.", "Most of what they throw goes right over your head."]},
	"guise": {"lines": ["Borrow an angel's face, halo and all.", "Your blessings look lovely. They don't hurt a fly."]},
	"possess": {"lines": ["Why copy a barrel, when you can be the barrel?", "Aim at a prop, press the key, and climb in."]},
	# ---- the angels' power-ups ----
	"sense": {"lines": ["A cherub settles over your head.", "When a demon is near, it toots."]},
	"quick_throw": {"lines": ["Blessings, blessings, and more blessings.", "Hold the button, and don't let go."]},
	"quick_skills": {"lines": ["Both your skills are ready at once.", "And they keep coming back, much faster."]},
	"quick_run": {"lines": ["Run, little light, and keep running.", "Your breath won't give out."]},
	# ---- the demons' ----
	"fast_hatred": {"lines": ["Hatred pours back in faster than you can spend it.", "Fly, burn, shriek, do it all."]},
	"fire_burst": {"lines": ["Touch it, and you go off like a bonfire.", "Every angel around you burns."]},
	"heal": {"lines": ["Half your health back, in one foul gulp."]},
	"vanish": {"lines": ["Poof.", "For a few seconds, no angel can see a trace of you."]},
	# ---- the last card, with nothing else on it ----
	"rest_angel": {"label": "...", "lines": ["The rest is left for you to discover..."]},
	"rest_demon": {"label": "...", "lines": ["The rest is left for you to discover..."]},
}


# Every skill and power-up of one team.
static func of_team(which: String) -> Array:
	return Skills.for_team(which) + (PowerUps.ANGEL_KINDS if which == "angel" else ["fast_hatred", "fire_burst", "heal", "vanish"])


# All of one team's cards in the screen's order, each group under its heading.
static func groups(which: String) -> Array:
	var skills := Skills.for_team(which)
	return [["Your first round", ["round_" + which]], ["Skills", skills],
			["Power-ups", of_team(which).filter(func(id): return not id in skills)], ["", ["rest_" + which]]]


static func has(id: String) -> bool:
	return CLIPS.has(id)


static func is_round(id: String) -> bool:
	return id.begins_with("round_")


static func is_rest(id: String) -> bool:
	return id.begins_with("rest_")


static func is_skill(id: String) -> bool:
	return Skills.SKILLS.has(id)


static func team(id: String) -> String:
	if is_skill(id):
		return Skills.SKILLS[id]["team"]
	return "angel" if id in PowerUps.ANGEL_KINDS or id.ends_with("_angel") else "demon"


static func label(id: String) -> String:
	return Skills.label(id) if is_skill(id) else CLIPS.get(id, {}).get("label", PowerUps.LABELS.get(id, id))


# A skill's or a power-up's icon as a texture (null: none).
static func picture(home: Node, id: String) -> Texture2D:
	if is_skill(id):
		return SkillPictures.of(home, id)
	return PowerUpPictures.of(home, id) if PowerUps.LABELS.has(id) else null


# A clip's stage: scripts/tutorial_<id>.gd (the last card has none).
static func stage(id: String) -> Node3D:
	return null if is_rest(id) else load("res://scripts/tutorial_%s.gd" % id).new()


static func lines(id: String) -> Array:
	return CLIPS[id]["lines"]


# (a first-round page's: "icons" and "keys" above)
static func line_icons(id: String) -> Array:
	return CLIPS[id].get("icons", [])


static func first_keys(id: String) -> Array:
	return CLIPS[id].get("keys", [])


# The recording of a card's words (null: none), and when each of its lines starts in it.
static func voice(id: String) -> AudioStream:
	var path := VOICES + id + ".ogg"
	return load(path) if ResourceLoader.exists(path) else null


static func line_starts(id: String) -> Array:
	var all = load(VOICE_TIMES).data if ResourceLoader.exists(VOICE_TIMES) else {}
	var at = all.get(id, []) if all is Dictionary else []
	var said := lines(id)
	if not at is Array or at.size() <= said.size():
		return at if at is Array else []
	# (a start for every sentence, and some lines hold two: each line's first)
	var out := []
	var n := 0
	for l: String in said:
		out.append(at[mini(n, at.size() - 1)])
		n += maxi(1, l.replace("...", ".").count(".") + l.count("?") + l.count("!"))
	return out


static func when(id: String) -> String:
	var out := []
	if is_round(id) or is_rest(id):
		return ""
	if not is_skill(id):
		out.append("touch it to take it")
		if PowerUps.duration(id) > 0.0 or id == "vanish":
			out.append("lasts %s s" % _plain(PowerUps.vanish_time() if id == "vanish" else PowerUps.duration(id)))
		return "\n".join(out)
	if CLIPS[id].has("when"):
		out.append(CLIPS[id]["when"])
	if Skills.cooldown(id) > 0.0:
		out.append("ready again after %s s" % _plain(Skills.cooldown(id)))
	return "\n".join(out)


# 3.0 as "3", 2.5 as "2.5"
static func _plain(v: float) -> String:
	return str(roundi(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v


# ---------------------------------------------------------------- the icons

# A card's icon, or one of a first-round page's four ("icons"), drawn for the very size it is shown at.
static func icon(id: String) -> Control:
	if is_skill(id):
		var sk := SkillIcon.new()
		sk.set_skill(id)
		return _live(sk)
	if GAUGES.has(id):
		return _gauge(id)
	if PowerUps.LABELS.has(id):
		var gem := PowerUpPictures.Gem.new()
		gem.set_kind(id)
		return _live(gem)
	var g := Glyph.new()
	g.set_skill(id, team(id))
	return _live(g)


static func _live(r: Relief) -> Control:
	var live := Live.new()
	live.show_picture(r)
	return live


class Live extends "res://scripts/hud_picture.gd":
	func _process(_delta: float) -> void:
		tick(0.0)


# The play screen's own gauges, nearly full (hud_relics.gd), each in the middle of a square: how wide of it, how far turned.
const GAUGES := {"blessing": [0.98, 0.0], "horn": [0.92, 0.0], "feather": [1.22, -0.62], "tail": [1.2, -0.62]}


static func _gauge(which: String) -> Control:
	var hud := HudRelics.new()
	var r: Relief
	match which:
		"blessing":
			hud._build_vial()
			r = hud._vial
			r.set_level(hud._id["light"], 0.8)
			r.set_level(hud._id["halo"], 1.0)
		"horn":
			hud._build_horn([])
			r = hud._horn
			r.set_level(hud._id["lava"], HudRelics._horn_t(0.8))
		"feather":
			hud._feather = Relief.new()
			hud._build_feather(false)
			r = hud._feather
			r.view = Rect2(0, 0, 420, 96)
			r.set_level(hud._id["vane"], 1.0)
		_:
			hud._tail = Relief.new()
			hud._build_tail(false)
			r = hud._tail
			r.view = Rect2(0, 0, 420, 96)
			r.set_level(hud._id["tail"], 1.0)
			r.set_level(hud._id["tip"], 1.0)
	if r.get_parent() != null:
		r.get_parent().remove_child(r)
	hud.free()
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var live := _live(r)
	box.add_child(live)
	var spec: Array = GAUGES[which]
	box.resized.connect(func():
		live.size = Vector2(1.0, r.view.size.y / r.view.size.x) * box.size.x * spec[0]
		live.position = (box.size - live.size) / 2.0
		live.pivot_offset = live.size / 2.0
		live.rotation = spec[1])
	return box


# The Tutorial's own signs, in the skill icons' frames and manner ("team_angel" and "team_demon", the tabs', have no frame).
class Glyph extends "res://scripts/hud_skill_icon.gd":
	const HEART := "M50 80 C34 66 24 56 24 43 C24 32 34 27 41 29 C46 30 49 34 50 38 C51 34 54 30 59 29 C66 27 76 32 76 43 C76 56 66 66 50 80 Z"

	func _frame() -> void:
		if not id.begins_with("team_"):
			super()

	# A lens, and something with horns in it.
	func _g_round_angel() -> void:
		stroke("M62 63 L80 82", [5.0, 6.4], {"c1": GOLD, "c2": GOLD2, "mat": METAL, "line": 2.0}, 1)
		poly(ring(Vector2(45, 44), 26.0), {"c1": GOLD, "c2": GOLD2, "mat": METAL, "bevel": 4.0, "line": 2.0})
		poly(ring(Vector2(45, 44), 20.5), {"c1": Color(0.85, 0.94, 1.0), "c2": Color(0.45, 0.62, 0.86), "mat": GLASS, "bevel": 8.0, "line": 1.4})
		xf = Transform2D(0.0, Vector2(0.52, 0.52), 0.0, Vector2(19, 20))
		_ember(IMP, {"bevel": 9.0, "line": 2.6})
		_imp_face(Vector2(19, 20), 0.52, Color(1, 1, 0.85))
		xf = Transform2D.IDENTITY
		stroke("M31 38 C33 32 37 29 42 28", [0.6, 2.4, 0.6], {"c1": Color(1, 1, 1, 0.9), "mat": GLOW}, 6)

	# A pumpkin like any other, but for the horns and the eyes.
	func _g_round_demon() -> void:
		for m in [false, true]:
			xf = Transform2D(0, Vector2(-1 if m else 1, 1), 0, Vector2(100 if m else 0, 0))
			stroke("M39 43 C31 39 27 31 31 22", [5.6, 4.4, 0.8], {"c1": BONE_C, "c2": BONE2, "mat": BONE, "line": 1.6}, 7)
		xf = Transform2D.IDENTITY
		stroke("M50 44 C50 39 52 36 56 34", [3.4, 2.6], {"c1": Color(0.5, 0.62, 0.24), "c2": Color(0.24, 0.32, 0.1), "line": 1.5}, 5)
		var skin := {"c1": Color(1.0, 0.66, 0.2), "c2": Color(0.86, 0.32, 0.05), "bevel": 9.0, "line": 1.8}
		poly([ring(Vector2(34, 60), 13.0, 18.0, 26), ], skin)
		poly([ring(Vector2(66, 60), 13.0, 18.0, 26), ], skin)
		poly([ring(Vector2(50, 60), 16.0, 20.0, 30), ], skin)
		poly("M33 53 L46 59 C44 66 35 65 33 53 Z M67 53 L54 59 C56 66 65 65 67 53 Z", {"c1": Color(1.0, 1.0, 0.6), "c2": Color(1.0, 0.85, 0.2),
				"mat": GLOW, "bevel": 3.5, "line": 1.8, "reach": 5.0, "glow": Color(1.0, 0.9, 0.3, 0.8)}, 5)
		stroke("M41 71 Q50 76 59 71", [0.9, 2.2, 0.9], {"c1": PITCH}, 6)

	func _g_goal_angel() -> void:
		_hourglass(GOLD, GOLD2, Color(0.4, 0.56, 0.86), Color(0.12, 0.2, 0.46))

	func _g_goal_demon() -> void:
		_hourglass(BONE_C, BONE2, Color(0.5, 0.3, 0.34), Color(0.2, 0.07, 0.12))

	# Nearly run out.
	func _hourglass(wood: Color, wood2: Color, glass: Color, glass2: Color) -> void:
		poly("M33 26 L67 26 C67 42 55 45 55 51 C55 57 67 60 67 76 L33 76 C33 60 45 57 45 51 C45 45 33 42 33 26 Z",
				{"c1": glass, "c2": glass2, "mat": GLASS, "bevel": 9.0, "line": 2.2}, 9)
		poly("M42 38 L58 38 C56 43 53 45 50 50 C47 45 44 43 42 38 Z", {"c1": HOT, "c2": EMBER, "mat": GLOW, "bevel": 5.0}, 6)
		stroke("M50 48 L50 66", 1.5, {"c1": HOT, "mat": GLOW}, 1)
		poly("M36 74 C37 66 44 61 50 60 C56 61 63 66 64 74 Z", {"c1": Color(1.0, 0.8, 0.3), "c2": EMBER2, "mat": GLOW, "bevel": 7.0,
				"reach": 6.0, "glow": Color(1.0, 0.5, 0.1, 0.8)}, 7)
		stroke("M29 24 L71 24 M29 78 L71 78", 4.6, {"c1": wood, "c2": wood2, "line": 1.8}, 1)

	func _g_catch_angel() -> void:
		_caught()

	func _g_catch_demon() -> void:
		_caught()

	# A demon's heart, with a halo over it.
	func _caught() -> void:
		xf = Transform2D(0.0, Vector2(0.92, 0.92), 0.0, Vector2(4, 9))
		poly(HEART, {"c1": Color(1.0, 0.25, 0.32), "c2": Color(0.6, 0.0, 0.1), "mat": GLASS, "bevel": 12.0, "line": 2.2}, 9)
		stroke("M32 42 C33 37 36 35 40 35", [0.8, 2.8, 0.8], {"c1": Color(1, 0.92, 0.92, 0.85), "mat": GLOW}, 6)
		xf = Transform2D.IDENTITY
		stroke([ring(Vector2(50, 23), 18.0, 5.6, 32, 0.0, TAU - 0.001)], 2.9, {"c1": Color(1.0, 0.93, 0.6), "c2": GOLD, "mat": METAL,
				"line": 1.8, "reach": 7.0, "glow": Color(1.0, 0.85, 0.35, 0.8)})

	func _g_team_angel() -> void:
		_at(Vector2(57, 76), 1.2)
		_ivory(WING, {"pat": BARBS})
		_at(Vector2(43, 76), 1.2, 0.0, true)
		_ivory(WING, {"pat": BARBS})
		xf = Transform2D.IDENTITY
		stroke([ring(Vector2(50, 28), 25.0, 8.0, 40, 0.0, TAU - 0.001)], 4.2, {"c1": Color(1.0, 0.93, 0.6), "c2": GOLD2, "mat": METAL,
				"line": 2.0, "reach": 10.0, "glow": Color(1.0, 0.85, 0.35, 0.7)})

	func _g_team_demon() -> void:
		for m in [false, true]:
			xf = Transform2D(0, Vector2(-1 if m else 1, 1), 0, Vector2(100 if m else 0, 0))
			stroke("M42 82 C18 74 7 46 22 13", [11, 10, 7, 1], {"c1": BONE_C, "c2": BONE2, "mat": BONE, "pat": RIDGES, "wave": 7.0, "line": 2.4}, 12)
		xf = Transform2D.IDENTITY
		_ember("M50 36 C54 50 64 55 63 69 C62 80 56 86 50 87 C44 86 38 80 37 69 C37 60 44 58 44 50 C47 51 50 45 50 36 Z", {"bevel": 9.0,
				"mat": GLOW, "reach": 8.0, "glow": Color(1.0, 0.4, 0.08, 0.8)})
		poly("M50 60 C53 66 57 69 56 75 C55 80 52 83 50 83 C47 83 44 79 44 74 C44 70 49 67 50 60 Z", {"c1": HOT, "c2": Color(1.0, 0.75, 0.2),
				"mat": GLOW, "bevel": 6.0}, 6)
