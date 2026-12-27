# A rider on the carousel (Sara, Dec 16: "the player appears to be running even when not moving"):
#   godot --headless -s res://tests/test_ride_gait.gd
# The deck carries a rider round (rides.gd carry()), which moves the body but not the legs. The animation rig
# (character_rig.gd) picks idle / walk / run from the movement RELATIVE to the deck, so a player standing still on a
# turning deck plays Idle, one walking on it plays the walk, and off the deck nothing changed. Both copies are tried:
# your own body (a CharacterBody3D, the rig reads its velocity) and everyone else's (a plain Node3D moved by the
# network positions, the rig works the movement out from where it is each frame).
extends SceneTree

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const Rides = preload("res://scripts/rides.gd")
const Carousel = preload("res://scripts/carousel.gd")

var failures := 0
var car: Node3D


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# A body in the tree: own = a CharacterBody3D (velocity is what the rig reads), else a plain Node3D (a remote copy).
func make_walker(own: bool, at: Vector3) -> Array:
	var holder: Node3D = CharacterBody3D.new() if own else Node3D.new()
	if own:
		# (a real body with a real floor under it, so is_on_floor() says what it does in a game)
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.3
		cap.height = 1.6
		cs.shape = cap
		cs.position.y = 0.8
		holder.add_child(cs)
	root.add_child(holder)
	holder.global_position = at
	var rig: Node3D = Bodies.make_now("angel", Characters.default_outfit("angel"))
	holder.add_child(rig)
	return [holder, rig]


# Moves the walker for `seconds`, as the game does each step: carried by the deck when it stands on it, then its own
# step on top. `orbit` is its own flat speed (m/s) walking round the deck's middle at the radius it stands (+ the way the
# deck turns, - against it), so it stays on the deck; `line` its own velocity in a straight line (off the deck).
# Returns the gaits seen over the last half of the time.
func drive(w: Array, orbit: float, seconds: float, on_deck: bool, line := Vector3.ZERO) -> Dictionary:
	var holder: Node3D = w[0]
	var rig: Node3D = w[1]
	var seen := {}
	var t_prev := Rides.host_now()
	var began := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - began) / 1000.0 < seconds:
		await process_frame
		var t := Rides.host_now()
		var dt := maxf(t - t_prev, 0.0)
		var p := holder.global_position
		var own_v := line
		if on_deck:
			var d := p - car.position
			d.y = 0.0
			own_v += Vector3(d.z, 0.0, -d.x).normalized() * orbit   # (the way the deck turns is +)
			p = car.carry(p, -1, t_prev, t)
		holder.global_position = p
		if holder is CharacterBody3D:
			var b := holder as CharacterBody3D
			b.velocity = own_v + Vector3.DOWN * 2.0
			b.move_and_slide()
		else:
			holder.global_position += own_v * dt
		t_prev = t
		if (Time.get_ticks_msec() - began) / 1000.0 > seconds * 0.5:
			var g := str(rig.get("_playing"))
			seen[g] = int(seen.get(g, 0)) + 1
	return seen


func gaits(seen: Dictionary) -> String:
	var out := []
	for k in seen:
		out.append("%s x%d" % [k, seen[k]])
	return ", ".join(out)


func _run() -> void:
	car = load("res://scripts/hollow_buildings.gd").make("carousel", 0)
	car.position = Vector3(300, 0, 300)
	root.add_child(car)
	await process_frame
	await process_frame
	var ground := StaticBody3D.new()   # (a floor beyond the ride, for your own body to stand on)
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(400, 1, 40)
	gs.shape = gb
	gs.position = car.position + Vector3(240, -0.5, 0)
	ground.add_child(gs)
	root.add_child(ground)
	var probe: Node3D = Bodies.make_now("angel", Characters.default_outfit("angel"))
	check(probe.get("_playing") != null and probe.get("anim") != null, "a body from Bodies has the animation rig")
	probe.free()

	# the outer lane: about 1.1 m/s of carry, well past anything that used to count as moving (0.4)
	var lane: Vector3 = car.position + Vector3(4.0, Carousel.DECK_TOP + 0.02, 0).rotated(Vector3.UP, 0.7)
	var carry: float = (car.carry(lane, -1, 0.0, 1.0) - lane).length()
	check(carry > 0.9, "the deck takes a rider on the outer lane round at %.2f m/s" % carry)
	var v: Vector3 = Rides.carried_velocity(self, lane)
	check(absf(v.length() - carry) < 0.05 and v.y == 0.0, "carried_velocity says so (%.2f m/s), flat" % v.length())
	check(Rides.carried_velocity(self, car.position + Vector3(30, 0, 0)).is_zero_approx(), "and nothing away from the ride")
	check(Rides.carried_velocity(self, lane + Vector3.UP * 9.0).is_zero_approx(), "nor high above it (more than a jump over the roof, which carries too)")

	for own in [true, false]:
		var who := "your own body" if own else "everyone else's copy"
		# 1. standing still on the turning deck
		var w := make_walker(own, lane)
		var seen := await drive(w, 0.0, 2.0, true)
		check(seen.size() == 1 and seen.has("Idle"), "%s: standing still on the turning deck plays Idle (%s)" % [who, gaits(seen)])
		var spd: float = w[1].get("_speed")
		check(spd < 0.2, "...its speed over the ground reads %.2f m/s, not the deck's %.2f" % [spd, carry])
		# 2. walking on the deck (their own 2 m/s, round the way the deck turns)
		await drive(w, 1.0, 1.0, true)   # (get them going first, so the walk is steady)
		var walk := await drive(w, 2.0, 1.5, true)
		check(walk.size() == 1 and walk.has("Walking_A"), "%s: walking on the deck plays the walk (%s)" % [who, gaits(walk)])
		# 3. walking the other way round, against the turn
		var against := await drive(w, -2.0, 1.5, true)
		check(against.size() == 1 and against.has("Walking_A"), "...the same walking against the turn (%s)" % gaits(against))
		# 4. stopping again: back to idle
		var again := await drive(w, 0.0, 2.0, true)
		check(again.size() == 1 and again.has("Idle"), "...and Idle again once they stop (%s)" % gaits(again))
		(w[0] as Node3D).queue_free()
		# 5. off the deck nothing changed: standing is idle, walking is walking, running is running
		var far: Vector3 = car.position + Vector3(40, 0, 0)
		var g := make_walker(own, far)
		var off_i := await drive(g, 0.0, 1.5, false)
		check(off_i.size() == 1 and off_i.has("Idle"), "%s: off the deck, standing is Idle (%s)" % [who, gaits(off_i)])
		var off_w := await drive(g, 0.0, 1.5, false, Vector3(2.0, 0, 0))
		check(off_w.size() == 1 and off_w.has("Walking_A"), "...walking is the walk (%s)" % gaits(off_w))
		var off_r := await drive(g, 0.0, 1.5, false, Vector3(9.0, 0, 0))
		check(off_r.size() == 1 and (off_r.has("Running_A") or off_r.has("Sprinting")), "...running is still running (%s)" % gaits(off_r))
		# (Dec 26: one hitch showed somebody who walks at about the speed a run starts at running till they slowed down)
		var after := await drive(g, 0.0, 2.4, false, Vector3(2.0, 0, 0))
		check(after.size() == 1 and after.has("Walking_A"), "...and a walk after it is the walk again (%s)" % gaits(after))
		(g[0] as Node3D).queue_free()
		await process_frame

	# a ride set still carries nobody, so it takes nothing off a body's own movement
	Rides.set_still(car, true)
	await create_timer(Rides.RAMP + 0.2).timeout   # (it runs down to a stop)
	check(Rides.carried_velocity(self, lane).is_zero_approx(), "a ride set still carries nobody")
	car.queue_free()

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
