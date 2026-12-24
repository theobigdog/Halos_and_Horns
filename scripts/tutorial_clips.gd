# The Tutorial's cards: which little stage plays each one (tutorial_stage.gd) and the words under it, which are also the
# caption and what the voice says. In character, and only what the key does: the rest is for the players to find out
# (Ted, Dec 24). No numbers in them, so a tuned skill or a Custom rule can't make one wrong.
#   Clips.lines("leap") -> ["With this, you jump sky high.", ...]
extends RefCounted

const Skills = preload("res://scripts/skills.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const SkillPictures = preload("res://scripts/skill_pictures.gd")

const VOICES := "res://assets/tutorial/voice/"

# "when": the small print beside the key.
const CLIPS := {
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
	# ---- demons ----
	"fly": {"when": "hold it",
		"lines": ["Hold the key, and rise on pure Hatred.", "Let go, and you fall. Don't worry, it never hurts."]},
	"minion": {"when": "hold it to steer",
		"lines": ["Make a copy of yourself, and let the angels chase it.", "Hold the key, and it walks where you look."]},
	"teleport": {"lines": ["Look at a spot, press the key, and you're there.", "It eats most of your Hatred, but what a view."]},
	"fire": {"lines": ["Throw a ball of hellfire, and watch it spread.", "Angels in the flames stumble about, half blind."]},
	"fear": {"lines": ["Let out a hellish shriek.", "Angels nearby lose their heads, and run."]},
	"pour": {"lines": ["Liquid fire pours out wherever you run.", "An angel who steps in it loses every drop of Blessing."]},
	"powder": {"lines": ["Leave a little cloud of sparkles behind.", "The next angel to walk in sees nothing but white."]},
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
}


# Every card of one team: its skills, then its power-ups.
static func of_team(which: String) -> Array:
	return Skills.for_team(which) + (PowerUps.ANGEL_KINDS if which == "angel" else ["fast_hatred", "fire_burst", "heal", "vanish"])


static func has(id: String) -> bool:
	return CLIPS.has(id)


static func is_skill(id: String) -> bool:
	return Skills.SKILLS.has(id)


static func team(id: String) -> String:
	if is_skill(id):
		return Skills.SKILLS[id]["team"]
	return "angel" if id in PowerUps.ANGEL_KINDS else "demon"


static func label(id: String) -> String:
	return Skills.label(id) if is_skill(id) else PowerUps.LABELS.get(id, id)


static func picture(home: Node, id: String) -> Texture2D:
	return SkillPictures.of(home, id)


# A clip's stage: scripts/tutorial_<id>.gd.
static func stage(id: String) -> Node3D:
	return load("res://scripts/tutorial_%s.gd" % id).new()


static func lines(id: String) -> Array:
	return CLIPS[id]["lines"]


static func when(id: String) -> String:
	var out := []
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
