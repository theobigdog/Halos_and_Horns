# Testing only (tests/test_skills_net.sh, --skills-probe): what the bots of that match do, by the round's own clock, and what each game sees of the others.
# Seconds into the hunt: Ben, a demon who joined, is Skin Swapped from 8, throws at 10, and runs on all fours from 18; Cal, an angel who joined, hovers
# from 23; the host's chains come up under Ben at 27, who runs for it from 28.
extends RefCounted

const HUNT := 33.0           # (as test_skills_net.sh starts it: a guest isn't told how long the hunt was to be)
const SPOTS := {"Abe": Vector3(8, 0, 12), "Ben": Vector3(8, 0, 1), "Cal": Vector3(14, 0, 8)}

var main
var _done := {}
var _next := 0.0


func _once(what: String, now: bool) -> bool:
	if not now or _done.has(what):
		return false
	_done[what] = true
	return true


func _aim(p, at: Vector3) -> void:
	var way: Vector3 = at - p.camera.global_position
	p.rotation.y = atan2(-way.x, -way.z)
	p.pivot.rotation.x = clampf(atan2(way.y, Vector2(way.x, way.z).length()), -1.4, 1.2)


func step(p) -> void:
	p.test_input = {}
	if main.state != main.State.HUNTING:
		return
	var t: float = HUNT - main.time_left
	if t > _next:
		_next = t + 0.2
		print("skills-seen %.2f me %s %s %.2f %.2f %.2f %s" % [t, main.my_name, main.role, p.global_position.x, p.global_position.y, p.global_position.z,
				"low" if p.hound_left > 0.0 else "guise" if p.guise_left > 0.0 else "-"])
		for r in main.net.remotes.values():
			print("skills-seen %.2f see %s %s %.2f %.2f %.2f %s %s" % [t, r._shown_name() if r._shown_name() != "" else "<hidden>", r.role, r.global_position.x,
					r.global_position.y, r.global_position.z, "low" if r._hounds > 0.0 else "guise" if r.guise_seen else "-", r.team if r.team != "" else "?"])
	var me: String = main.my_name
	if t > 3.5 and t < 7.0:
		var way: Vector3 = SPOTS[me] - p.global_position
		way.y = 0.0
		if way.length() > 0.3:
			p.rotation.y = atan2(-way.x, -way.z)
			p.test_input = {"dir": Vector2(0, -1), "run": way.length() > 3.0}
	match me:
		"Ben":
			if _once("guise", t > 8.0):
				print("skills-did guise %s" % p.use_skill(0))
			if t > 9.5 and t < 11.0:
				_aim(p, _of("Abe"))
				if _once("throw", t > 10.0):
					print("skills-did throw %s" % p.try_throw())
			if _once("hound", t > 18.0):
				print("skills-did hound %s" % p.use_skill(1))
			if t > 18.0 and t < 19.5:
				p.rotation.y = 0.0
				p.test_input = {"dir": Vector2(0, -1), "run": true}
			if t > 20.5 and t < 22.5 and p.global_position.z < SPOTS["Ben"].z - 0.3:
				p.rotation.y = PI
				p.test_input = {"dir": Vector2(0, -1), "run": true}
			if t > 28.0 and t < 30.0:
				p.rotation.y = -PI / 2
				p.test_input = {"dir": Vector2(0, -1), "run": true}
		"Cal":
			if _once("hover", t > 23.0):
				print("skills-did hover %s" % p.use_skill(0))
		"Abe":
			if t > 26.0 and t < 28.0:
				_aim(p, _of("Ben"))
				if _once("chains", t > 27.0):
					print("skills-did chains %s" % p.use_skill(0))


func _of(who: String) -> Vector3:
	for r in main.net.remotes.values():
		if r.player_name == who or (who == "Ben" and r.role == "demon"):
			return r.global_position
	return SPOTS[who]
