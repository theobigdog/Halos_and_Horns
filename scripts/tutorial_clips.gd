# The Tutorial's clips: which little stage plays each one (tutorial_stage.gd) and the words under it, which are also the
# caption and what the voice says. One or two plain sentences a clip. The numbers in them come from skills.gd, so a tuned
# skill or a Custom rule can't leave a wrong one behind. (Dec 23: a sample, one clip. All 24 go here.)
#   Clips.lines("leap") -> ["Jump sky high, ...", "Wait for the top..."]
extends RefCounted

const Skills = preload("res://scripts/skills.gd")

# "when": what is said beside the key. "voice": the recording, once there is one.
const CLIPS := {
	"leap": {"stage": "res://scripts/tutorial_leap.gd", "voice": "res://assets/tutorial/voice/leap.ogg",
		"when": "while you're in the air",
		"lines": ["Jump sky high, then press the key in mid-air. You slam down and hurt every demon around you, hidden or not.",
			"Wait for the top: from under {stomp_min} meters, nothing happens."]},
}


static func has(id: String) -> bool:
	return CLIPS.has(id)


static func stage(id: String) -> Node3D:
	return load(CLIPS[id]["stage"]).new()


static func lines(id: String) -> Array:
	return (CLIPS[id]["lines"] as Array).map(func(l): return str(l).format(_numbers()))


static func _numbers() -> Dictionary:
	return {"stomp_min": _plain(Skills.stomp_min_drop())}


# 3.0 as "3", 2.5 as "2.5"
static func _plain(v: float) -> String:
	return str(roundi(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v
