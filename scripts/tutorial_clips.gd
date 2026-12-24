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
	"leap": {"when": "in the air",
		"lines": ["With this, you jump sky high.", "Press the key in the air, and heaven comes down with you, hard, on every demon below."]},
}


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
	var own: String = CLIPS[id].get("when", "")
	var out := []
	if own != "":
		out.append(own)
	if is_skill(id) and Skills.cooldown(id) > 0.0:
		out.append("ready again after %s s" % _plain(Skills.cooldown(id)))
	return "\n".join(out)


# 3.0 as "3", 2.5 as "2.5"
static func _plain(v: float) -> String:
	return str(roundi(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v
